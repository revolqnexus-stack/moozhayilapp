import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/primary_button.dart';
import '../../../components/buttons/secondary_button.dart';
import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/inputs/text_input.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../components/overlays/price_breakdown_card.dart';
import '../../../components/surfaces/sticky_bottom_bar.dart';
import '../../../core/constants/checkout_rules.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/kyc/kyc_gate_coordinator.dart';
import '../../../core/models/address.dart';
import '../../../core/models/cart.dart';
import '../../../core/models/gold_balance.dart';
import '../../../core/models/price_quote.dart';
import '../../../core/pricing/price_validity_guard.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/razorpay_service.dart';
import '../../../core/time/server_clock_provider.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../../core/utils/indian_format.dart';
import '../../../core/widgets/price_breakdown_sheet.dart';
import '../../../core/widgets/price_validity_banner.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart/providers/cart_provider.dart';
import '../../my_gold/providers/gold_balance_provider.dart';
import '../../profile/providers/addresses_provider.dart';
import '../../profile/providers/kyc_provider.dart';
import '../../profile/screens/addresses_screen.dart';
import '../providers/order_payment_session_provider.dart';
import '../providers/orders_provider.dart';
import '../utils/order_payment_flow.dart';
import '../widgets/aura_mc_waiver_banner.dart';
import '../widgets/checkout_parts.dart';

/// Payment methods offered at checkout. EMI is charged as a card payment
/// and opens Razorpay on its EMI tab.
enum CheckoutPayMethod { upi, card, netbanking, emi, cod }

extension on CheckoutPayMethod {
  String get apiValue => switch (this) {
    CheckoutPayMethod.upi => 'upi',
    CheckoutPayMethod.card => 'card',
    CheckoutPayMethod.netbanking => 'netbanking',
    CheckoutPayMethod.emi => 'card',
    CheckoutPayMethod.cod => 'cod',
  };

  String get razorpayMethod => switch (this) {
    CheckoutPayMethod.upi => 'upi',
    CheckoutPayMethod.card => 'card',
    CheckoutPayMethod.netbanking => 'netbanking',
    CheckoutPayMethod.emi => 'emi',
    CheckoutPayMethod.cod => 'cod',
  };
}

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, this.redeemWithGold = false});

  final bool redeemWithGold;

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen>
    with WidgetsBindingObserver {
  String? _selectedAddressId;
  CheckoutPayMethod? _method;
  bool _useGoldBalance = false;
  bool _isPlacing = false;
  bool _isRefreshingQuote = false;
  Object? _quoteError;
  PriceQuote? _quote;
  late final RazorpayCheckoutGateway _razorpayCheckout;

  // Inline PAN capture (orders above ₹2 lakh).
  final _pan = TextEditingController();
  final _panName = TextEditingController();
  bool _panVerifying = false;
  bool _panVerifiedNow = false;
  String? _panError;

  _PayIssue? _payIssue;
  final _scroll = ScrollController();
  final _paymentKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _useGoldBalance = widget.redeemWithGold;
    _razorpayCheckout = RazorpayCheckout();
    _panName.text = ref.read(authControllerProvider).value?.user?.name ?? '';
    final attempt = ref.read(checkoutAttemptProvider);
    if (attempt != null && attempt.awaitingPayment) {
      _quote = attempt.quote;
      final method = attempt.body['payment_method'];
      _method = CheckoutPayMethod.values
          .where((m) => m != CheckoutPayMethod.cod && m.apiValue == method)
          .firstOrNull;
      _useGoldBalance =
          method == 'gold_balance' ||
          attempt.body['use_gold_balance_grams'] != null;
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_ensureQuote());
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(serverClockProvider).markUnsyncedPendingResync();
      unawaited(_ensureQuote());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _razorpayCheckout.dispose();
    _pan.dispose();
    _panName.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ── Quote (rate lock) ──────────────────────────────────────────────────

  /// True while an order already exists on the server for this checkout and
  /// still needs payment. Its price is fixed, so quotes are left alone.
  bool get _awaitingPayment =>
      ref.read(checkoutAttemptProvider)?.awaitingPayment ?? false;

  /// Applies [quote]. When the total changed, asks the customer first and
  /// returns false if they did not accept.
  Future<bool> _applyQuote(
    PriceQuote quote, {
    String? previousTotalDisplay,
    bool continuesToPayment = false,
  }) async {
    final serverTime = DateTime.tryParse(quote.serverTime)?.toUtc();
    if (serverTime != null) {
      ref.read(serverClockProvider).syncFromServerInstant(serverTime);
    }
    if (previousTotalDisplay != null &&
        previousTotalDisplay != quote.totalDisplay &&
        mounted) {
      final confirmed = await PriceBreakdownSheet.show(
        context,
        oldTotalDisplay: previousTotalDisplay,
        newTotalDisplay: quote.totalDisplay,
        continuesToPayment: continuesToPayment,
      );
      if (confirmed != true) return false;
    }
    if (!mounted) return false;
    setState(() => _quote = quote);
    return true;
  }

  /// Fetches a fresh quote. Returns true when a quote was applied.
  Future<bool> _ensureQuote({
    bool forceRefresh = false,
    bool continuesToPayment = false,
  }) async {
    if (_isRefreshingQuote || _awaitingPayment) return false;
    final previous = _quote?.totalDisplay;
    setState(() {
      _isRefreshingQuote = true;
      _quoteError = null;
    });
    try {
      final quote = await ref
          .read(cartRepositoryProvider)
          .createQuoteFromCart();
      return await _applyQuote(
        quote,
        previousTotalDisplay: forceRefresh ? previous : null,
        continuesToPayment: continuesToPayment,
      );
    } catch (error) {
      if (mounted) setState(() => _quoteError = error);
      return false;
    } finally {
      if (mounted) setState(() => _isRefreshingQuote = false);
    }
  }

  PriceValidityGuard? _guardForQuote() {
    final quote = _quote;
    if (quote == null) return null;
    final validUntil = DateTime.tryParse(quote.priceValidUntil)?.toUtc();
    final serverTime = DateTime.tryParse(quote.serverTime)?.toUtc();
    if (validUntil == null || serverTime == null) return null;
    return PriceValidityGuard(
      validUntilUtc: validUntil,
      serverTimeAtIssueUtc: serverTime,
      clock: ref.read(serverClockProvider),
    );
  }

  // ── Derived state ──────────────────────────────────────────────────────

  int _orderTotal(CartSummary cart) => _quote?.totalPaise ?? cart.subtotalPaise;

  int _goldCredit(int total, GoldBalance? balance) {
    if (!_useGoldBalance ||
        _method == CheckoutPayMethod.cod ||
        balance == null) {
      return 0;
    }
    return balance.totalValuePaise.clamp(0, total);
  }

  bool _panOnFile() {
    if (_panVerifiedNow) return true;
    return ref.read(kycStatusProvider).value?.panVerified ?? false;
  }

  /// First unmet requirement, shown under the Pay button; null when ready.
  String? _blockedReason({
    required CartSummary cart,
    required UserAddress? address,
    required int amountDue,
  }) {
    final guard = _guardForQuote();
    if (_quote == null) {
      return _quoteError != null
          ? 'We couldn\u2019t lock today\u2019s price. Tap Retry above.'
          : 'Locking today\u2019s gold rate\u2026';
    }
    if (guard == null || guard.isExpired) return 'Update prices to continue';
    if (cart.items.any((i) => !i.isAvailable)) {
      return 'Remove unavailable pieces from your bag';
    }
    if (address == null) return 'Add a delivery address';
    final serviceable = ref
        .read(pincodeServiceabilityProvider(address.pincode))
        .value
        ?.serviceable;
    if (serviceable == false) {
      return 'We don\u2019t deliver to ${address.pincode} yet';
    }
    if (CheckoutRules.panRequired(_orderTotal(cart)) && !_panOnFile()) {
      return 'Verify your PAN to continue';
    }
    if (amountDue > 0 && _method == null) return 'Choose a payment method';
    if (_method == CheckoutPayMethod.cod &&
        CheckoutRules.codBlockedReason(_orderTotal(cart)) != null) {
      return 'Choose another payment method';
    }
    return null;
  }

  // ── Actions ────────────────────────────────────────────────────────────

  Future<void> _changeAddress(
    List<UserAddress> list,
    UserAddress? current,
  ) async {
    final picked = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.8,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            children: [
              Text('Deliver to', style: AppTypography.headingMD),
              const SizedBox(height: AppSpacing.sm),
              for (final a in list) ...[
                AddressCard(
                  address: a,
                  selected: a.id == current?.id,
                  onTap: () => Navigator.of(sheetContext).pop(a),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              SecondaryButton(
                label: 'Add new address',
                iconLeft: AppIcons.plus,
                isFullWidth: true,
                onTap: () => Navigator.of(sheetContext).pop('new'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (picked is UserAddress) {
      setState(() => _selectedAddressId = picked.id);
    } else if (picked == 'new') {
      await _addAddress();
    }
  }

  Future<void> _addAddress() async {
    final saved = await context.push<UserAddress>(AppRoutes.addressNew);
    if (saved != null && mounted) {
      setState(() => _selectedAddressId = saved.id);
    }
  }

  Future<void> _verifyPan() async {
    final pan = _pan.text.trim().toUpperCase();
    final name = _panName.text.trim();
    if (!CheckoutRules.panPattern.hasMatch(pan)) {
      setState(() => _panError = 'Enter a valid PAN, e.g. ABCDE1234F');
      return;
    }
    if (name.length < 2) {
      setState(() => _panError = 'Enter your name as printed on the PAN card');
      return;
    }
    setState(() {
      _panVerifying = true;
      _panError = null;
    });
    try {
      final result = await ref
          .read(kycFlowActionsProvider.notifier)
          .verifyPan(panNumber: pan, name: name);
      if (!mounted) return;
      if (result.valid && !result.nameMismatch) {
        AppHaptics.success();
        setState(() => _panVerifiedNow = true);
      } else {
        setState(
          () => _panError = result.nameMismatch
              ? 'The name doesn\u2019t match this PAN. Use the name printed on the card.'
              : (result.message.isNotEmpty
                    ? result.message
                    : 'We couldn\u2019t verify this PAN'),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _panError = CustomerErrorCopy.message(error));
    } finally {
      if (mounted) setState(() => _panVerifying = false);
    }
  }

  /// Pay button handler. `_isPlacing` is set before anything else so a
  /// double tap can never start two orders.
  Future<void> _onPayTap(
    CartSummary cart,
    UserAddress address,
    int? etaDays,
  ) async {
    if (_isPlacing) return;
    setState(() {
      _isPlacing = true;
      _payIssue = null;
    });
    try {
      await _placeOrder(cart, address, etaDays);
    } finally {
      if (mounted) setState(() => _isPlacing = false);
    }
  }

  Future<void> _placeOrder(
    CartSummary cart,
    UserAddress address,
    int? etaDays, {
    bool afterPriceUpdate = false,
  }) async {
    // An order already exists for this checkout: pay for that same order.
    final existing = ref.read(checkoutAttemptProvider);
    if (existing != null && existing.awaitingPayment) {
      await _retryPendingOrder(existing, address, etaDays);
      return;
    }

    final guard = _guardForQuote();
    if (_quote == null || guard == null) {
      await _ensureQuote();
      if (!mounted || _quote == null) return;
    } else if (guard.isExpired) {
      final accepted = await _ensureQuote(
        forceRefresh: true,
        continuesToPayment: true,
      );
      if (!mounted || !accepted || _guardForQuote()?.isExpired != false) {
        return;
      }
    }

    final quote = _quote!;
    final method = _method;
    final usesGold = _useGoldBalance && method != CheckoutPayMethod.cod;
    final kycGrossTotalPaise = quote.kycGrossTotalPaise ?? quote.totalPaise;
    final gateReason = checkoutKycReason(
      orderTotalPaise: kycGrossTotalPaise,
      usesGoldBalance: usesGold,
    );
    if (gateReason != null) {
      final allowed = await ensureKycAllowsAction(
        context: context,
        ref: ref,
        reason: gateReason,
        returnRoute: AppRoutes.checkout,
        orderTotalPaise: kycGrossTotalPaise,
        usesGoldBalance: usesGold,
      );
      if (!allowed || !mounted) return;
    }

    String? goldGrams;
    if (usesGold) {
      final balance = ref.read(goldBalanceProvider).value;
      if (balance != null && (double.tryParse(balance.totalGrams) ?? 0) > 0) {
        goldGrams = balance.totalGrams; // server caps at order value
      }
    }
    final items = [
      for (final item in cart.items)
        {'product_id': item.product.id, 'quantity': item.quantity},
    ];
    final paymentMethod = usesGold
        ? 'gold_balance'
        : (method ?? CheckoutPayMethod.upi).apiValue;
    final body = <String, Object?>{
      'quote_id': quote.quoteId,
      'items': items,
      'delivery_address_id': address.id,
      'payment_method': paymentMethod,
      'use_gold_balance_grams': goldGrams,
    };

    // Same quote + address + payment choice => same Idempotency-Key, so a
    // retry after a lost response returns the order the server already made.
    final attempts = ref.read(checkoutAttemptProvider.notifier);
    final sessions = ref.read(orderPaymentSessionsProvider.notifier);
    final attempt = attempts.begin(
      fingerprint: jsonEncode(body),
      body: body,
      cartSnapshot: cart,
      quote: quote,
    );

    try {
      final response = await ref
          .read(orderActionsProvider.notifier)
          .placeOrder(
            idempotencyKey: attempt.idempotencyKey,
            quoteId: quote.quoteId,
            items: items,
            deliveryAddressId: address.id,
            paymentMethod: paymentMethod,
            useGoldBalanceGrams: goldGrams,
          );

      if (!response.paymentRequired) {
        attempts.clear();
        if (mounted) _goToConfirmation(response.order.id, etaDays);
        return;
      }

      attempts.recordResponse(response);
      final session = OrderPaymentSession.fromResponse(
        response,
        preferredMethod: method?.razorpayMethod,
      );
      if (session == null) {
        if (mounted) {
          setState(
            () => _payIssue = _PayIssue(
              message: PaymentCopy.unavailable,
              orderId: response.order.id,
            ),
          );
        }
        return;
      }
      sessions.put(session);
      if (!mounted) return;
      await _payExistingOrder(session, etaDays, checkStatusFirst: false);
    } catch (error) {
      if (!mounted) return;

      if (gateReason != null &&
          await handleKycApiError(
            context: context,
            ref: ref,
            error: error,
            reason: gateReason,
            returnRoute: AppRoutes.checkout,
            orderTotalPaise: kycGrossTotalPaise,
            usesGoldBalance: usesGold,
          )) {
        return;
      }
      if (!mounted) return;

      if (error is ApiException && error.code == 'PRICE_EXPIRED') {
        final fresh = error.details?['fresh_quote'];
        final accepted = fresh is Map<String, dynamic>
            ? await _applyQuote(
                PriceQuote.fromJson(fresh),
                previousTotalDisplay: _quote?.totalDisplay,
                continuesToPayment: true,
              )
            : await _ensureQuote(forceRefresh: true, continuesToPayment: true);
        // "Confirm and pay" continues straight into placing the order.
        if (accepted && mounted && !afterPriceUpdate) {
          await _placeOrder(cart, address, etaDays, afterPriceUpdate: true);
        }
        return;
      }

      if (error is ApiException && error.code == 'PAN_REQUIRED') {
        setState(() => _panVerifiedNow = false);
        ref.invalidate(kycStatusProvider);
      }

      AppHaptics.error();
      setState(
        () => _payIssue = _PayIssue(
          message: CustomerErrorCopy.message(error),
          canRetry: true,
        ),
      );
    }
  }

  /// Pays for the order this checkout already created (retry after cancel
  /// or failure). The order's address and payment choice are fixed.
  Future<void> _retryPendingOrder(
    CheckoutAttempt attempt,
    UserAddress address,
    int? etaDays,
  ) async {
    final response = attempt.response!;
    final body = attempt.body;
    final orderUsedGold =
        body['payment_method'] == 'gold_balance' ||
        body['use_gold_balance_grams'] != null;
    final usesGoldNow = _useGoldBalance && _method != CheckoutPayMethod.cod;
    if (address.id != body['delivery_address_id'] ||
        _method == CheckoutPayMethod.cod ||
        orderUsedGold != usesGoldNow) {
      setState(
        () => _payIssue = _PayIssue(
          message:
              'Order ${response.order.orderNumber} is already waiting for payment '
              'with your earlier address and payment choice. Pay for it now, or '
              'cancel it from My Orders to change them.',
          orderId: response.order.id,
        ),
      );
      return;
    }

    final session =
        ref.read(orderPaymentSessionsProvider)[response.order.id] ??
        OrderPaymentSession.fromResponse(response);
    if (session == null) {
      setState(
        () => _payIssue = _PayIssue(
          message: PaymentCopy.unavailable,
          orderId: response.order.id,
        ),
      );
      return;
    }
    await _payExistingOrder(session, etaDays, checkStatusFirst: true);
  }

  Future<void> _payExistingOrder(
    OrderPaymentSession session,
    int? etaDays, {
    required bool checkStatusFirst,
  }) async {
    final attempts = ref.read(checkoutAttemptProvider.notifier);
    final OrderPaymentResult result;
    try {
      result = await payForExistingOrder(
        context: context,
        gateway: _razorpayCheckout,
        session: session,
        preferredMethod: _method?.razorpayMethod,
        checkStatusFirst: checkStatusFirst,
      );
    } catch (error) {
      if (mounted) {
        setState(
          () => _payIssue = _PayIssue(
            message: CustomerErrorCopy.message(error),
            canRetry: true,
          ),
        );
      }
      return;
    }

    switch (result) {
      case OrderPaymentResult.paid:
        attempts.clear();
        if (mounted) _goToConfirmation(session.orderId, etaDays);
      case OrderPaymentResult.cancelled:
        // Quiet: the customer closed the sheet and can pay again.
        break;
      case OrderPaymentResult.failed:
        if (!mounted) return;
        AppHaptics.error();
        setState(
          () => _payIssue = const _PayIssue(
            message: PaymentCopy.failed,
            canRetry: true,
            canChooseAnother: true,
          ),
        );
      case OrderPaymentResult.confirming:
        // Money may have left the account: never offer to pay this bag
        // again from Checkout. The order screen polls for the result.
        attempts.clear();
        if (mounted) context.go('/orders/${session.orderId}');
      case OrderPaymentResult.closed:
        attempts.clear();
        ref.invalidate(cartSummaryProvider);
        if (!mounted) return;
        showPremiumSnackBar(
          context,
          'Order ${session.orderNumber} was released because its payment '
          'wasn\u2019t completed in time. No money was taken for it.',
          haptic: false,
        );
        context.go('/orders/${session.orderId}');
    }
  }

  void _goToConfirmation(String orderId, int? etaDays) {
    ref.invalidate(cartSummaryProvider);
    context.go(
      Uri(
        path: '/orders/confirmation/$orderId',
        queryParameters: etaDays == null ? null : {'eta': '$etaDays'},
      ).toString(),
    );
  }

  void _chooseAnotherMethod() {
    setState(() {
      _payIssue = null;
      _method = null;
    });
    final target = _paymentKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        alignment: 0.1,
      );
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final cart = ref.watch(cartSummaryProvider);
    final addresses = ref.watch(userAddressesProvider);
    final attempt = ref.watch(checkoutAttemptProvider);

    Widget body;
    if (auth.isLoading) {
      body = const CheckoutSkeleton();
    } else if (auth.value?.step != AuthFlowStep.signedIn) {
      body = Center(
        child: EmptyState(
          icon: AppIcons.bag,
          headline: 'Sign in to check out',
          body: 'Your bag is saved to your account.',
          ctaLabel: 'Sign in',
          onCtaTap: () => context.push(
            Uri(
              path: AppRoutes.auth,
              queryParameters: {'from': AppRoutes.checkout},
            ).toString(),
          ),
        ),
      );
    } else {
      body = cart.when(
        loading: () => const CheckoutSkeleton(),
        error: (error, _) => Center(
          child: ErrorState(
            headline: 'We couldn\u2019t load your bag',
            body: CustomerErrorCopy.message(error),
            onRetry: () => ref.invalidate(cartSummaryProvider),
          ),
        ),
        data: (summary) {
          // The server empties the bag when it creates the order, so while
          // that order waits for payment, checkout shows the placed bag.
          final effective = (attempt?.awaitingPayment ?? false)
              ? attempt!.cartSnapshot
              : summary;
          if (effective.items.isEmpty) {
            return Center(
              child: EmptyState(
                icon: AppIcons.bag,
                headline: 'Your bag is empty',
                body: 'Add a piece to your bag to check out.',
                ctaLabel: 'Explore collections',
                onCtaTap: () => context.go(AppRoutes.shop),
              ),
            );
          }
          return addresses.when(
            loading: () => const CheckoutSkeleton(),
            error: (error, _) => Center(
              child: ErrorState(
                headline: 'We couldn\u2019t load your addresses',
                body: CustomerErrorCopy.message(error),
                onRetry: () => ref.invalidate(userAddressesProvider),
              ),
            ),
            data: (list) => _buildContent(effective, list, attempt),
          );
        },
      );
    }

    return PopScope(
      // Leaving mid-payment would orphan the Razorpay sheet / verification.
      canPop: !_isPlacing,
      child: Scaffold(
        backgroundColor: AppColors.paper,
        // AppTopBar's back button calls context.pop(), which skips PopScope,
        // so it is also blocked while an order is being placed.
        appBar: _blockWhilePlacing(AppTopBar.detail(title: 'Checkout')),
        body: body,
      ),
    );
  }

  Widget _buildContent(
    CartSummary cart,
    List<UserAddress> addressList,
    CheckoutAttempt? attempt,
  ) {
    final pendingOrder = (attempt?.awaitingPayment ?? false)
        ? attempt!.response
        : null;
    final locked = pendingOrder != null;
    final address = locked
        ? (addressList
                  .where((a) => a.id == attempt!.body['delivery_address_id'])
                  .firstOrNull ??
              preferredAddress(addressList, selectedId: _selectedAddressId))
        : preferredAddress(addressList, selectedId: _selectedAddressId);
    final guard = locked ? null : _guardForQuote();
    final total = _orderTotal(cart);
    final goldBalance = ref.watch(goldBalanceProvider);
    final kyc = ref.watch(kycStatusProvider);
    final balance = goldBalance.value;
    final credit = locked
        ? (total - pendingOrder.paymentAmountPaise).clamp(0, total)
        : _goldCredit(total, balance);
    final amountDue = locked ? pendingOrder.paymentAmountPaise : total - credit;
    final codReason = locked
        ? 'Not available for this order'
        : CheckoutRules.codBlockedReason(total);
    final panNeeded = CheckoutRules.panRequired(total);
    final panOk = _panVerifiedNow || (kyc.value?.panVerified ?? false);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    // If COD was picked and the total later crosses a limit, drop it.
    if (_method == CheckoutPayMethod.cod && codReason != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _method = null);
      });
    }

    final service = address == null
        ? null
        : ref.watch(pincodeServiceabilityProvider(address.pincode));
    final etaDays = service?.value?.estimatedDeliveryDays;

    final reason = locked
        ? (_method == null ? 'Choose a payment method' : null)
        : _blockedReason(cart: cart, address: address, amountDue: amountDue);
    final step = address == null ? 1 : 2;

    final isCod = _method == CheckoutPayMethod.cod;
    final payLabel = amountDue <= 0 || isCod ? 'Place order' : 'Pay securely';

    return Column(
      children: [
        if (guard != null)
          PriceValidityBanner(
            guard: guard,
            isRefreshing: _isRefreshingQuote,
            onRefresh: () => _ensureQuote(forceRefresh: true),
          )
        else if (_quoteError != null && !locked)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: Row(
              children: [
                const Icon(AppIcons.alert, size: 18, color: AppColors.error),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    CustomerErrorCopy.message(_quoteError),
                    style: AppTypography.uiBodySM.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
                TextButton(onPressed: _ensureQuote, child: const Text('Retry')),
              ],
            ),
          ),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              CheckoutSteps(current: step),
              const SizedBox(height: AppSpacing.lg),
              if (pendingOrder != null) ...[
                _PendingOrderNote(orderNumber: pendingOrder.order.orderNumber),
                const SizedBox(height: AppSpacing.lg),
              ],

              // ── Address ───────────────────────────────────────────────
              CheckoutSection(
                title: 'Deliver to',
                action: address == null || locked
                    ? null
                    : TextButton(
                        onPressed: () => _changeAddress(addressList, address),
                        child: Text(
                          'Change',
                          style: AppTypography.buttonLabelSM.copyWith(
                            color: AppColors.brandBurgundy,
                          ),
                        ),
                      ),
                child: address == null
                    ? _NoAddressCard(onAdd: _addAddress)
                    : AddressCard(
                        address: address,
                        trailing: _EtaLine(service: service),
                      ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Summary ───────────────────────────────────────────────
              CheckoutSection(
                title: 'Order summary',
                child: Container(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.bgWhite,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      for (final item in cart.items) CheckoutLine(item: item),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AuraMcWaiverBanner(
                usingGoldBalance:
                    _useGoldBalance && _method != CheckoutPayMethod.cod,
              ),
              PriceBreakdownCard(
                breakdown: PriceBreakdown.fromCart(cart, quote: _quote),
                initiallyExpanded: true,
                showShipping: true,
                totalLabel: 'Order total',
                extraRows: [
                  if (credit > 0)
                    (
                      'My Gold applied',
                      '\u2212${IndianFormat.formatInrPaise(credit, showPaise: true)}',
                      AppColors.success,
                    ),
                  if (credit > 0)
                    (
                      'Amount to pay',
                      IndianFormat.formatInrPaise(amountDue, showPaise: true),
                      null,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── PAN (compliance) ─────────────────────────────────────
              if (panNeeded && !locked) ...[
                CheckoutSection(
                  title: 'PAN details',
                  child: panOk
                      ? const _PanOnFile()
                      : _PanForm(
                          pan: _pan,
                          name: _panName,
                          error: _panError,
                          verifying: _panVerifying,
                          onVerify: _verifyPan,
                        ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],

              // ── Payment ───────────────────────────────────────────────
              CheckoutSection(
                key: _paymentKey,
                title: 'Payment',
                child: Column(
                  children: [
                    if (balance != null &&
                        (double.tryParse(balance.totalGrams) ?? 0) > 0) ...[
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.bgWhite,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: SwitchListTile.adaptive(
                          value:
                              _useGoldBalance &&
                              _method != CheckoutPayMethod.cod,
                          activeTrackColor: AppColors.brandBurgundy,
                          onChanged: _method == CheckoutPayMethod.cod || locked
                              ? null
                              : (v) => setState(() => _useGoldBalance = v),
                          title: Text(
                            'Use My Gold (${balance.totalGramsDisplay})',
                            style: AppTypography.uiBodyLG.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            'Worth ${IndianFormat.formatInrPaise(balance.totalValuePaise)} today',
                            style: AppTypography.uiBodySM,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (amountDue > 0) ...[
                      PaymentOptionCard(
                        icon: AppIcons.upi,
                        title: 'UPI',
                        subtitle: 'Pay with any UPI app',
                        badges: const ['GPay', 'PhonePe', 'Paytm'],
                        selected: _method == CheckoutPayMethod.upi,
                        onTap: () => _selectMethod(CheckoutPayMethod.upi),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      PaymentOptionCard(
                        icon: AppIcons.card,
                        title: 'Credit / Debit card',
                        subtitle: 'Visa, Mastercard, RuPay, Amex',
                        selected: _method == CheckoutPayMethod.card,
                        onTap: () => _selectMethod(CheckoutPayMethod.card),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      PaymentOptionCard(
                        icon: AppIcons.bank,
                        title: 'Net banking',
                        subtitle: 'All major Indian banks',
                        selected: _method == CheckoutPayMethod.netbanking,
                        onTap: () =>
                            _selectMethod(CheckoutPayMethod.netbanking),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      PaymentOptionCard(
                        icon: AppIcons.emi,
                        title: 'EMI',
                        subtitle: 'Card EMI from 3 to 12 months',
                        selected: _method == CheckoutPayMethod.emi,
                        onTap: () => _selectMethod(CheckoutPayMethod.emi),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      PaymentOptionCard(
                        icon: AppIcons.cash,
                        title: 'Cash on delivery',
                        selected: _method == CheckoutPayMethod.cod,
                        disabledReason: codReason,
                        onTap: () => setState(() {
                          _method = CheckoutPayMethod.cod;
                          _useGoldBalance = false;
                          _payIssue = null;
                        }),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          const Icon(
                            AppIcons.lock,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          Expanded(
                            child: Text(
                              'Payments are processed securely by Razorpay.',
                              style: AppTypography.uiCaption,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              const CheckoutPolicyNote(),
              const SizedBox(height: AppSpacing.lg),
              const TrustRow(),
            ],
          ),
        ),
        // Hidden while the keyboard is open (PAN form) so the fields stay
        // visible on small screens.
        if (!keyboardOpen) ...[
          if (_payIssue != null)
            _PayIssueCard(
              issue: _payIssue!,
              onRetry: _payIssue!.canRetry && address != null
                  ? () => _onPayTap(cart, address, etaDays)
                  : null,
              onChooseAnother: _payIssue!.canChooseAnother
                  ? _chooseAnotherMethod
                  : null,
              onViewOrder: _payIssue!.orderId == null
                  ? null
                  : () => context.go('/orders/${_payIssue!.orderId}'),
              onDismiss: () => setState(() => _payIssue = null),
            ),
          StickyBottomBar(
            top: reason == null
                ? null
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        AppIcons.info,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Flexible(
                        child: Text(
                          reason,
                          textAlign: TextAlign.center,
                          style: AppTypography.uiCaption.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          IndianFormat.formatInrPaise(
                            amountDue,
                            showPaise: true,
                          ),
                          maxLines: 1,
                          style: AppTypography.priceLG,
                        ),
                      ),
                      Text(
                        'Incl. GST',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.uiCaption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: PrimaryButton(
                    label: _isPlacing ? 'Processing' : payLabel,
                    iconLeft: amountDue > 0 && !isCod ? AppIcons.lock : null,
                    isFullWidth: true,
                    isLoading: _isPlacing,
                    isDisabled: reason != null || _isRefreshingQuote,
                    onTap: address == null
                        ? null
                        : () => _onPayTap(cart, address, etaDays),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  PreferredSizeWidget _blockWhilePlacing(PreferredSizeWidget bar) =>
      PreferredSize(
        preferredSize: bar.preferredSize,
        child: AbsorbPointer(absorbing: _isPlacing, child: bar),
      );

  void _selectMethod(CheckoutPayMethod method) => setState(() {
    _method = method;
    _payIssue = null;
  });
}

/// A blocking payment problem, shown inline above the Pay bar.
class _PayIssue {
  const _PayIssue({
    required this.message,
    this.canRetry = false,
    this.canChooseAnother = false,
    this.orderId,
  });

  final String message;
  final bool canRetry;
  final bool canChooseAnother;

  /// Set when the problem concerns an order that already exists.
  final String? orderId;
}

class _PayIssueCard extends StatelessWidget {
  const _PayIssueCard({
    required this.issue,
    required this.onDismiss,
    this.onRetry,
    this.onChooseAnother,
    this.onViewOrder,
  });

  final _PayIssue issue;
  final VoidCallback onDismiss;
  final VoidCallback? onRetry;
  final VoidCallback? onChooseAnother;
  final VoidCallback? onViewOrder;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xxs,
          AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.errorSurface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(AppIcons.alert, size: 18, color: AppColors.error),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    issue.message,
                    style: AppTypography.uiBodySM.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  onPressed: onDismiss,
                  icon: const Icon(
                    AppIcons.close,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                if (onRetry != null)
                  TextButton(
                    onPressed: onRetry,
                    child: Text(
                      'Try again',
                      style: AppTypography.buttonLabelSM.copyWith(
                        color: AppColors.brandBurgundy,
                      ),
                    ),
                  ),
                if (onChooseAnother != null)
                  TextButton(
                    onPressed: onChooseAnother,
                    child: Text(
                      'Choose another method',
                      style: AppTypography.buttonLabelSM.copyWith(
                        color: AppColors.brandBurgundy,
                      ),
                    ),
                  ),
                if (onViewOrder != null)
                  TextButton(
                    onPressed: onViewOrder,
                    child: Text(
                      'View order',
                      style: AppTypography.buttonLabelSM.copyWith(
                        color: AppColors.brandBurgundy,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown while this checkout's order exists and waits for payment.
class _PendingOrderNote extends StatelessWidget {
  const _PendingOrderNote({required this.orderNumber});

  final String orderNumber;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.pearl,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.borderGold),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(AppIcons.clock, size: 18, color: AppColors.goldText),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Order $orderNumber is saved and waiting for payment. '
              'We\u2019re holding your pieces for a few minutes.',
              style: AppTypography.uiBodySM.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoAddressCard extends StatelessWidget {
  const _NoAddressCard({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Where should we deliver?',
            style: AppTypography.uiBodyLG.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Add an address to see your delivery date.',
            style: AppTypography.uiBodySM,
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryButton(
            label: 'Add delivery address',
            iconLeft: AppIcons.plus,
            isFullWidth: true,
            onTap: onAdd,
          ),
        ],
      ),
    );
  }
}

class _EtaLine extends StatelessWidget {
  const _EtaLine({required this.service});

  final AsyncValue<PincodeValidation>? service;

  @override
  Widget build(BuildContext context) {
    final value = service;
    if (value == null) return const SizedBox.shrink();
    return value.when(
      loading: () =>
          Text('Checking delivery date\u2026', style: AppTypography.uiBodySM),
      error: (_, _) => Text(
        'Delivery date will be confirmed after payment',
        style: AppTypography.uiBodySM,
      ),
      data: (v) {
        if (!v.serviceable) {
          return Text(
            'We don\u2019t deliver to this pincode yet. Choose another address.',
            style: AppTypography.uiBodySM.copyWith(color: AppColors.error),
          );
        }
        final days = v.estimatedDeliveryDays;
        if (days == null) {
          return Row(
            children: [
              const Icon(AppIcons.truck, size: 16, color: AppColors.success),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'We\u2019ll confirm the delivery date by SMS \u00b7 Insured, free',
                  style: AppTypography.uiBodySM.copyWith(
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          );
        }
        final date = DateTime.now().add(Duration(days: days));
        return Row(
          children: [
            const Icon(AppIcons.truck, size: 16, color: AppColors.success),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'Delivery by ',
                  children: [
                    TextSpan(
                      text: shortDeliveryDate(date),
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const TextSpan(text: ' \u00b7 Insured, free'),
                  ],
                ),
                style: AppTypography.uiBodySM.copyWith(
                  color: AppColors.success,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PanOnFile extends StatelessWidget {
  const _PanOnFile();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.successSurface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          const Icon(AppIcons.shield, size: 20, color: AppColors.success),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'PAN verified. Required for jewellery purchases above \u20b92,00,000.',
              style: AppTypography.uiBodySM.copyWith(color: AppColors.success),
            ),
          ),
        ],
      ),
    );
  }
}

class _PanForm extends StatelessWidget {
  const _PanForm({
    required this.pan,
    required this.name,
    required this.error,
    required this.verifying,
    required this.onVerify,
  });

  final TextEditingController pan;
  final TextEditingController name;
  final String? error;
  final bool verifying;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Indian tax rules require your PAN for jewellery purchases above \u20b92,00,000.',
            style: AppTypography.uiBodySM,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextInput(
            controller: pan,
            label: 'PAN',
            placeholder: 'ABCDE1234F',
            value: pan.text,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
              LengthLimitingTextInputFormatter(10),
              _UpperCase(),
            ],
            errorText: error,
            onChanged: (_) {},
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextInput(
            controller: name,
            label: 'Name as on PAN card',
            placeholder: 'Anna Joseph',
            value: name.text,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) {},
          ),
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            label: verifying ? 'Verifying PAN' : 'Verify PAN',
            isLoading: verifying,
            isFullWidth: true,
            onTap: onVerify,
          ),
        ],
      ),
    );
  }
}

class _UpperCase extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
