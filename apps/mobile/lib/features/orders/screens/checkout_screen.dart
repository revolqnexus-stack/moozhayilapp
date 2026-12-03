import 'dart:async';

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
import '../providers/orders_provider.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _useGoldBalance = widget.redeemWithGold;
    _razorpayCheckout = RazorpayCheckout();
    _panName.text = ref.read(authControllerProvider).value?.user?.name ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_ensureQuote());
    });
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
    super.dispose();
  }

  // ── Quote (rate lock) ──────────────────────────────────────────────────

  Future<void> _applyQuote(
    PriceQuote quote, {
    String? previousTotalDisplay,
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
      );
      if (confirmed != true) return;
    }
    if (mounted) setState(() => _quote = quote);
  }

  Future<void> _ensureQuote({bool forceRefresh = false}) async {
    if (_isRefreshingQuote) return;
    final previous = _quote?.totalDisplay;
    setState(() {
      _isRefreshingQuote = true;
      _quoteError = null;
    });
    try {
      final quote = await ref
          .read(cartRepositoryProvider)
          .createQuoteFromCart();
      await _applyQuote(
        quote,
        previousTotalDisplay: forceRefresh ? previous : null,
      );
    } catch (error) {
      if (mounted) setState(() => _quoteError = error);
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
                label: '+ Add new address',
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

  Future<void> _placeOrder(
    CartSummary cart,
    UserAddress address,
    int etaDays,
  ) async {
    final guard = _guardForQuote();
    if (_quote == null || guard == null) {
      await _ensureQuote();
      if (!mounted || _quote == null) return;
    } else if (guard.isExpired) {
      await _ensureQuote(forceRefresh: true);
      if (!mounted || _guardForQuote()?.isExpired == true) return;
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

    setState(() => _isPlacing = true);
    try {
      String? goldGrams;
      if (usesGold) {
        final balance = ref.read(goldBalanceProvider).value;
        if (balance != null && (double.tryParse(balance.totalGrams) ?? 0) > 0) {
          goldGrams = balance.totalGrams; // server caps at order value
        }
      }

      final response = await ref
          .read(orderActionsProvider.notifier)
          .placeOrder(
            quoteId: quote.quoteId,
            items: [
              for (final item in cart.items)
                {'product_id': item.product.id, 'quantity': item.quantity},
            ],
            deliveryAddressId: address.id,
            paymentMethod: usesGold
                ? 'gold_balance'
                : (method ?? CheckoutPayMethod.upi).apiValue,
            useGoldBalanceGrams: goldGrams,
          );
      if (!mounted) return;

      if (response.paymentRequired) {
        final keyId = response.razorpayKeyId;
        final rzpOrderId = response.razorpayOrderId;
        final sessionId = response.paymentSessionId;
        if (keyId == null || rzpOrderId == null || sessionId == null) {
          showPremiumSnackBar(
            context,
            'Payment is unavailable right now. Please try again shortly.',
            haptic: false,
          );
          return;
        }
        final captured = await ref
            .read(razorpayServiceProvider)
            .pay(
              context: context,
              checkout: _razorpayCheckout,
              keyId: keyId,
              razorpayOrderId: rzpOrderId,
              amountPaise: response.paymentAmountPaise,
              paymentSessionId: sessionId,
              description: 'Order ${response.order.orderNumber}',
              userPhone: ref.read(authControllerProvider).value?.user?.phone,
              preferredMethod: method?.razorpayMethod,
            );
        if (!mounted || !captured) return;
      }

      ref.invalidate(cartSummaryProvider);
      context.go(
        Uri(
          path: '/orders/confirmation/${response.order.id}',
          queryParameters: {'eta': '$etaDays'},
        ).toString(),
      );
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

      if (error is ApiException && error.code == 'PRICE_EXPIRED') {
        final fresh = error.details?['fresh_quote'];
        if (fresh is Map<String, dynamic>) {
          await _applyQuote(
            PriceQuote.fromJson(fresh),
            previousTotalDisplay: _quote?.totalDisplay,
          );
          return;
        }
        await _ensureQuote(forceRefresh: true);
        return;
      }

      if (error is ApiException && error.code == 'PAN_REQUIRED') {
        setState(() => _panVerifiedNow = false);
        ref.invalidate(kycStatusProvider);
      }

      if (mounted) {
        AppHaptics.error();
        showPremiumSnackBar(
          context,
          CustomerErrorCopy.message(error),
          haptic: false,
        );
      }
    } finally {
      if (mounted) setState(() => _isPlacing = false);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final cart = ref.watch(cartSummaryProvider);
    final addresses = ref.watch(userAddressesProvider);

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
          if (summary.items.isEmpty) {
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
            data: (list) => _buildContent(summary, list),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'Checkout'),
      body: body,
    );
  }

  Widget _buildContent(CartSummary cart, List<UserAddress> addressList) {
    final address = preferredAddress(
      addressList,
      selectedId: _selectedAddressId,
    );
    final guard = _guardForQuote();
    final total = _orderTotal(cart);
    final goldBalance = ref.watch(goldBalanceProvider);
    final kyc = ref.watch(kycStatusProvider);
    final balance = goldBalance.value;
    final credit = _goldCredit(total, balance);
    final amountDue = total - credit;
    final codReason = CheckoutRules.codBlockedReason(total);
    final panNeeded = CheckoutRules.panRequired(total);
    final panOk = _panVerifiedNow || (kyc.value?.panVerified ?? false);

    // If COD was picked and the total later crosses a limit, drop it.
    if (_method == CheckoutPayMethod.cod && codReason != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _method = null);
      });
    }

    final service = address == null
        ? null
        : ref.watch(pincodeServiceabilityProvider(address.pincode));
    final etaDays = service?.value?.estimatedDeliveryDays ?? 7;

    final reason = _blockedReason(
      cart: cart,
      address: address,
      amountDue: amountDue,
    );
    final step = address == null ? 1 : 2;

    final payLabel = amountDue <= 0
        ? 'Place order'
        : _method == CheckoutPayMethod.cod
        ? 'Place order \u00b7 ${IndianFormat.formatInrPaise(amountDue)}'
        : 'Pay ${IndianFormat.formatInrPaise(amountDue)}';

    return Column(
      children: [
        if (guard != null)
          PriceValidityBanner(
            guard: guard,
            isRefreshing: _isRefreshingQuote,
            onRefresh: () => _ensureQuote(forceRefresh: true),
          )
        else if (_quoteError != null)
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
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              CheckoutSteps(current: step),
              const SizedBox(height: AppSpacing.lg),

              // ── Address ───────────────────────────────────────────────
              CheckoutSection(
                title: 'Deliver to',
                action: address == null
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
                      '\u2212${IndianFormat.formatInrPaise(credit)}',
                      AppColors.success,
                    ),
                  if (credit > 0)
                    (
                      'Amount to pay',
                      IndianFormat.formatInrPaise(amountDue),
                      null,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── PAN (compliance) ─────────────────────────────────────
              if (panNeeded) ...[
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
                          onChanged: _method == CheckoutPayMethod.cod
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
                        onTap: () =>
                            setState(() => _method = CheckoutPayMethod.upi),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      PaymentOptionCard(
                        icon: AppIcons.card,
                        title: 'Credit / Debit card',
                        subtitle: 'Visa, Mastercard, RuPay, Amex',
                        selected: _method == CheckoutPayMethod.card,
                        onTap: () =>
                            setState(() => _method = CheckoutPayMethod.card),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      PaymentOptionCard(
                        icon: AppIcons.bank,
                        title: 'Net banking',
                        subtitle: 'All major Indian banks',
                        selected: _method == CheckoutPayMethod.netbanking,
                        onTap: () => setState(
                          () => _method = CheckoutPayMethod.netbanking,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      PaymentOptionCard(
                        icon: AppIcons.emi,
                        title: 'EMI',
                        subtitle: 'Card EMI from 3 to 12 months',
                        selected: _method == CheckoutPayMethod.emi,
                        onTap: () =>
                            setState(() => _method = CheckoutPayMethod.emi),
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
              const SizedBox(height: AppSpacing.lg),
              const TrustRow(),
            ],
          ),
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
          child: PrimaryButton(
            label: _isPlacing ? 'Processing' : payLabel,
            iconLeft: amountDue > 0 && _method != CheckoutPayMethod.cod
                ? AppIcons.lock
                : null,
            isFullWidth: true,
            isLoading: _isPlacing,
            isDisabled: reason != null || _isRefreshingQuote,
            onTap: address == null
                ? null
                : () => _placeOrder(cart, address, etaDays),
          ),
        ),
      ],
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
            label: '+ Add delivery address',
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
        final days = v.estimatedDeliveryDays ?? 7;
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
