import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/destructive_button.dart';
import '../../../components/buttons/primary_button.dart';
import '../../../components/buttons/secondary_button.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../components/product/product_thumb.dart';
import '../../../core/animations/order_timeline_animation.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/order.dart';
import '../../../core/services/razorpay_service.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../../core/utils/indian_format.dart';
import '../providers/order_payment_session_provider.dart';
import '../providers/orders_provider.dart';
import '../utils/order_payment_flow.dart';
import '../utils/order_status_polling.dart';
import '../utils/order_timeline_mapper.dart';
import '../widgets/checkout_parts.dart';

/// Order detail: status + tracking, items, payment, cancel, and for unpaid
/// orders either "Complete payment" or a calm "Confirming your payment" card.
///
/// Shows only what `GET /orders/:id` returns. The API does not return the
/// delivery address, per-item HUID, GST breakdown or an ETA for orders.
class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen>
    with OrderStatusPolling {
  RazorpayCheckoutGateway? _gateway;
  bool _paying = false;
  bool _cancelling = false;
  String? _actionError;

  RazorpayCheckoutGateway get _checkout => _gateway ??= RazorpayCheckout();

  @override
  void dispose() {
    _gateway?.dispose();
    super.dispose();
  }

  Future<void> _completePayment(OrderPaymentSession session) async {
    if (_paying) return;
    setState(() {
      _paying = true;
      _actionError = null;
    });
    try {
      final result = await payForExistingOrder(
        context: context,
        gateway: _checkout,
        session: session,
        checkStatusFirst: true,
      );
      if (!mounted) return;
      switch (result) {
        case OrderPaymentResult.paid:
          context.go('/orders/confirmation/${widget.orderId}');
        case OrderPaymentResult.cancelled:
          break;
        case OrderPaymentResult.failed:
          setState(() => _actionError = PaymentCopy.failed);
        case OrderPaymentResult.confirming:
          restartPolling(widget.orderId);
        case OrderPaymentResult.closed:
          setState(
            () => _actionError =
                'This order was released because its payment wasn\u2019t completed in time. No money was taken for it.',
          );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _actionError = CustomerErrorCopy.message(error));
      }
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  Future<void> _cancel() async {
    if (_cancelling) return;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      builder: (sheetContext) => const _CancelSheet(),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _cancelling = true;
      _actionError = null;
    });
    try {
      final result = await ref
          .read(orderActionsProvider.notifier)
          .cancelOrder(widget.orderId, 'Cancelled by customer');
      ref.read(orderPaymentSessionsProvider.notifier).remove(widget.orderId);
      if (!mounted) return;
      showPremiumSnackBar(
        context,
        result.refundInitiated
            ? 'Order cancelled. Your refund has been started.'
            : 'Order cancelled',
      );
    } catch (error) {
      if (mounted) {
        setState(() => _actionError = CustomerErrorCopy.message(error));
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderDetailProvider(widget.orderId));
    final session = ref.watch(
      orderPaymentSessionsProvider.select((s) => s[widget.orderId]),
    );

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'Order details'),
      body: order.when(
        data: (response) {
          final data = response.order;
          final pending = data.status == 'pending_payment';
          final canPayAgain = pending && session != null && !session.verifying;
          final confirming = pending && !canPayAgain;
          if (confirming) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) ensurePolling(widget.orderId);
            });
          } else {
            stopPolling();
          }
          if (!pending && session != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref
                  .read(orderPaymentSessionsProvider.notifier)
                  .remove(widget.orderId);
            });
          }
          final canCancel = data.status == 'confirmed' || pending;

          return RefreshIndicator(
            color: AppColors.brandBurgundy,
            onRefresh: () async {
              ref.invalidate(orderDetailProvider(widget.orderId));
              await ref
                  .read(orderDetailProvider(widget.orderId).future)
                  .catchError((_) => response);
            },
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                _Header(order: data),
                if (confirming) ...[
                  const SizedBox(height: AppSpacing.md),
                  _ConfirmingCard(
                    knownPaymentAttempt: session?.verifying ?? false,
                    checking: !pollingExhausted,
                    onRefresh: () => restartPolling(widget.orderId),
                  ),
                ],
                if (canPayAgain) ...[
                  const SizedBox(height: AppSpacing.md),
                  _CompletePaymentCard(
                    amountPaise: session.amountPaise,
                    isLoading: _paying,
                    onPay: () => _completePayment(session),
                  ),
                ],
                if (_actionError != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _InlineError(message: _actionError!),
                ],
                if (data.status != 'cancelled') ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text('Tracking', style: AppTypography.headingSM),
                  const SizedBox(height: AppSpacing.md),
                  OrderTimelineAnimation(
                    steps: defaultOrderTimelineSteps(),
                    currentStep: orderTimelineCurrentStep(data.status),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text('Items', style: AppTypography.headingSM),
                const SizedBox(height: AppSpacing.sm),
                for (final item in data.items) _ItemRow(item: item),
                const SizedBox(height: AppSpacing.lg),
                Text('Payment', style: AppTypography.headingSM),
                const SizedBox(height: AppSpacing.sm),
                _PaymentCard(order: data, breakdown: response.paymentBreakdown),
                if (canCancel) ...[
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    width: double.infinity,
                    child: DestructiveButton(
                      label: _cancelling ? 'Cancelling' : 'Cancel order',
                      isLoading: _cancelling,
                      onTap: _cancelling || _paying ? null : _cancel,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          );
        },
        loading: () => const SkeletonList(),
        error: (error, _) => ErrorState(
          body: CustomerErrorCopy.message(error),
          onRetry: () => ref.invalidate(orderDetailProvider(widget.orderId)),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final orderedAt = DateTime.tryParse(order.orderedAt)?.toLocal();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(order.orderNumber, style: AppTypography.headingSM),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          [
            order.statusDisplay,
            if (orderedAt != null) 'Placed ${longDate(orderedAt)}',
          ].join(' \u00b7 '),
          style: AppTypography.uiBodyMD,
        ),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    final linePaise = item.unitPricePaise * item.quantity;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProductThumb(
            imageUrl: item.productImage,
            productId: item.productId,
            size: 64,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName,
                  style: AppTypography.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  item.quantity > 1
                      ? 'Qty ${item.quantity} \u00b7 ${IndianFormat.formatInrPaise(item.unitPricePaise, showPaise: true)} each'
                      : 'Qty 1',
                  style: AppTypography.uiBodySM,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  IndianFormat.formatInrPaise(linePaise, showPaise: true),
                  style: AppTypography.priceTabular,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.order, required this.breakdown});

  final Order order;
  final PaymentBreakdown breakdown;

  static String _methodLabel(String method) => switch (method) {
    'upi' => 'UPI',
    'card' => 'Card',
    'netbanking' => 'Net banking',
    'cod' => 'Cash on delivery',
    'gold_balance' => 'My Gold',
    _ => method,
  };

  static String _paymentStatus(Order order) => switch (order.status) {
    'pending_payment' => 'Awaiting payment',
    'cancelled' => 'Cancelled',
    _ when order.paymentMethod == 'cod' => 'Pay on delivery',
    _ => 'Paid',
  };

  @override
  Widget build(BuildContext context) {
    String inr(int paise) =>
        IndianFormat.formatInrPaise(paise, showPaise: true);
    final pending = order.status == 'pending_payment';
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _SummaryRow(
            label: 'Method',
            value: _methodLabel(order.paymentMethod),
          ),
          _SummaryRow(label: 'Status', value: _paymentStatus(order)),
          const Divider(height: AppSpacing.lg, color: AppColors.border),
          if (order.makingChargeWaiverPaise > 0)
            _SummaryRow(
              label: 'Making-charge benefit',
              value: '\u2212${inr(order.makingChargeWaiverPaise)}',
              valueColor: AppColors.success,
            ),
          if (breakdown.goldAppliedPaise > 0)
            _SummaryRow(
              label: 'My Gold applied',
              value: '\u2212${inr(breakdown.goldAppliedPaise)}',
              valueColor: AppColors.success,
            ),
          if (breakdown.cashPaidPaise > 0 && order.status != 'cancelled')
            _SummaryRow(
              label: pending
                  ? 'Amount to pay'
                  : order.paymentMethod == 'cod'
                  ? 'Due on delivery'
                  : 'Amount paid',
              value: inr(breakdown.cashPaidPaise),
            ),
          _SummaryRow(
            label: 'Order total',
            value: inr(order.totalPaise),
            emphasis: true,
          ),
        ],
      ),
    );
  }
}

class _CompletePaymentCard extends StatelessWidget {
  const _CompletePaymentCard({
    required this.amountPaise,
    required this.isLoading,
    required this.onPay,
  });

  final int amountPaise;
  final bool isLoading;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.pearl,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.borderGold),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Payment not completed', style: AppTypography.headingSM),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Your pieces are held for a short while. Pay '
            '${IndianFormat.formatInrPaise(amountPaise, showPaise: true)} to confirm this order.',
            style: AppTypography.uiBodySM.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: isLoading ? 'Processing' : 'Complete payment',
            iconLeft: AppIcons.lock,
            isFullWidth: true,
            isLoading: isLoading,
            onTap: onPay,
          ),
        ],
      ),
    );
  }
}

class _ConfirmingCard extends StatelessWidget {
  const _ConfirmingCard({
    required this.knownPaymentAttempt,
    required this.checking,
    required this.onRefresh,
  });

  /// True when this app saw Razorpay report a payment for this order.
  final bool knownPaymentAttempt;
  final bool checking;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final title = knownPaymentAttempt
        ? PaymentCopy.confirmingTitle
        : 'Waiting for payment';
    final body = checking
        ? 'Checking with the bank\u2026 This usually takes a few seconds.'
        : knownPaymentAttempt
        ? PaymentCopy.confirmingBody
        : 'We haven\u2019t received payment for this order yet. If money left your account, it will be confirmed or refunded automatically. Unpaid orders are released after a short while.';
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.pearl,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.borderGold),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(AppIcons.clock, size: 18, color: AppColors.goldText),
                const SizedBox(width: AppSpacing.xs),
                Expanded(child: Text(title, style: AppTypography.headingSM)),
                if (checking)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.brandBurgundy,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              body,
              style: AppTypography.uiBodySM.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            if (!checking) ...[
              const SizedBox(height: AppSpacing.sm),
              SecondaryButton(
                label: 'Refresh status',
                iconLeft: AppIcons.refresh,
                isFullWidth: true,
                onTap: onRefresh,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.errorSurface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(AppIcons.alert, size: 18, color: AppColors.error),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: AppTypography.uiBodySM.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CancelSheet extends StatelessWidget {
  const _CancelSheet();

  @override
  Widget build(BuildContext context) {
    Widget point(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              AppIcons.info,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text(text, style: AppTypography.uiBodyMD)),
        ],
      ),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Cancel this order?', style: AppTypography.headingMD),
            const SizedBox(height: AppSpacing.md),
            point('The pieces held for you will be released.'),
            point(
              'If you\u2019ve paid, the full amount is refunded to your original payment method.',
            ),
            point('Any My Gold used goes back to your balance.'),
            point('This can\u2019t be undone.'),
            const SizedBox(height: AppSpacing.md),
            DestructiveButton(
              label: 'Cancel order',
              onTap: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: AppSpacing.sm),
            SecondaryButton(
              label: 'Keep order',
              isFullWidth: true,
              onTap: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasis = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: emphasis
                  ? AppTypography.uiBodyLG.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    )
                  : AppTypography.uiBodyMD,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style:
                  (emphasis
                          ? AppTypography.priceMD
                          : AppTypography.priceTabular)
                      .copyWith(color: valueColor ?? AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
