import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/primary_button.dart';
import '../../../components/buttons/secondary_button.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/surfaces/sticky_bottom_bar.dart';
import '../../../core/animations/fade_slide_in.dart';
import '../../../core/animations/payment_success_animation.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/motion.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/order.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/razorpay_service.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/indian_format.dart';
import '../providers/orders_provider.dart';
import '../utils/order_status_polling.dart';
import '../utils/order_timeline_mapper.dart';
import '../widgets/checkout_parts.dart';

/// Order placed: animated seal + tick, order ID, delivery ETA,
/// "Track order" and "Continue shopping".
///
/// Celebrates only once the server says the order is confirmed; until then
/// it shows a calm "Payment being confirmed" state and re-checks a few times.
class OrderConfirmationScreen extends ConsumerStatefulWidget {
  const OrderConfirmationScreen({
    super.key,
    required this.orderId,
    this.etaDays,
  });

  final String orderId;

  /// Server delivery estimate for the address (pincode serviceability).
  final int? etaDays;

  @override
  ConsumerState<OrderConfirmationScreen> createState() =>
      _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState
    extends ConsumerState<OrderConfirmationScreen>
    with OrderStatusPolling {
  bool _celebrated = false;

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderDetailProvider(widget.orderId));

    return PopScope(
      // Back from the success screen goes home, not to a stale checkout.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AppRoutes.home);
      },
      child: Scaffold(
        backgroundColor: AppColors.paper,
        body: order.when(
          loading: () =>
              const SafeArea(child: SkeletonList(count: 2, showThumb: false)),
          error: (_, _) => Center(
            child: ErrorState(
              headline: 'Your order was placed',
              body:
                  'We couldn\u2019t load its details just now. You can find it in My Orders.',
              retryLabel: 'Retry',
              onRetry: () =>
                  ref.invalidate(orderDetailProvider(widget.orderId)),
            ),
          ),
          data: (response) {
            final data = response.order;
            final success = orderQualifiesForSuccessCelebration(data.status);
            if (success) {
              stopPolling();
              if (!_celebrated) {
                _celebrated = true;
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => AppHaptics.success(),
                );
              }
            } else if (data.status == 'pending_payment') {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) ensurePolling(widget.orderId);
              });
            }

            return Column(
              children: [
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.xxl,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      children: [
                        if (success)
                          const Center(
                            child: PaymentSuccessAnimation(size: 120),
                          )
                        else
                          const Center(child: _ConfirmingSeal()),
                        const SizedBox(height: AppSpacing.lg),
                        FadeSlideIn(
                          delay: success ? AppMotion.slow : Duration.zero,
                          child: Column(
                            children: [
                              _Headline(
                                status: data.status,
                                checking: !pollingExhausted,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              _DetailsCard(
                                order: data,
                                etaDays: widget.etaDays,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                success
                                    ? 'We\u2019ve sent the details by SMS. Status: ${data.statusDisplay}.'
                                    : 'Status: ${data.statusDisplay}.',
                                textAlign: TextAlign.center,
                                style: AppTypography.uiCaption,
                              ),
                              if (!success &&
                                  data.status == 'pending_payment' &&
                                  pollingExhausted) ...[
                                const SizedBox(height: AppSpacing.sm),
                                TextButton.icon(
                                  onPressed: () =>
                                      restartPolling(widget.orderId),
                                  icon: const Icon(
                                    AppIcons.refresh,
                                    size: 16,
                                    color: AppColors.brandBurgundy,
                                  ),
                                  label: Text(
                                    'Refresh status',
                                    style: AppTypography.buttonLabelSM.copyWith(
                                      color: AppColors.brandBurgundy,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                StickyBottomBar(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PrimaryButton(
                        label: success ? 'Track order' : 'View order',
                        isFullWidth: true,
                        onTap: () => context.go('/orders/${widget.orderId}'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SecondaryButton(
                        label: 'Continue shopping',
                        isFullWidth: true,
                        onTap: () => context.go(AppRoutes.shop),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Headline extends StatelessWidget {
  const _Headline({required this.status, required this.checking});

  final String status;
  final bool checking;

  @override
  Widget build(BuildContext context) {
    final (title, body) = switch (status) {
      _ when orderQualifiesForSuccessCelebration(status) => (
        'Order placed',
        'Thank you. We\u2019ll hallmark-check, pack and insure your piece before it ships.',
      ),
      'pending_payment' => (
        'Payment being confirmed',
        checking
            ? 'Checking with the bank\u2026 This usually takes a few seconds.'
            : PaymentCopy.confirmingBody,
      ),
      _ => (
        'Order not completed',
        'This order was not completed. If money left your account, it will be refunded automatically. You\u2019ll get an SMS.',
      ),
    };
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTypography.displayLG,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(body, textAlign: TextAlign.center, style: AppTypography.uiBodyMD),
      ],
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.order, required this.etaDays});

  final Order order;
  final int? etaDays;

  @override
  Widget build(BuildContext context) {
    // ETA counts from the order date (stable across visits), not from now.
    final orderedAt = DateTime.tryParse(order.orderedAt)?.toLocal();
    final eta = (etaDays != null && orderedAt != null)
        ? shortDeliveryDate(orderedAt.add(Duration(days: etaDays!)))
        : null;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _Row(
            icon: AppIcons.orders,
            label: 'Order ID',
            value: order.orderNumber,
          ),
          const Divider(height: AppSpacing.lg, color: AppColors.border),
          _Row(
            icon: AppIcons.truck,
            label: 'Estimated delivery',
            value: eta ?? 'Confirmed by SMS',
          ),
          const Divider(height: AppSpacing.lg, color: AppColors.border),
          _Row(
            icon: AppIcons.card,
            label: 'Amount',
            value: IndianFormat.formatInrPaise(
              order.totalPaise,
              showPaise: true,
            ),
          ),
          if (order.makingChargeWaiverDisplay != null) ...[
            const Divider(height: AppSpacing.lg, color: AppColors.border),
            _Row(
              icon: AppIcons.gem,
              label: 'Aura Plan making-charge savings',
              value: order.makingChargeWaiverDisplay!,
            ),
          ],
        ],
      ),
    );
  }
}

/// Neutral clock seal for the "being confirmed" state (no celebration).
class _ConfirmingSeal extends StatelessWidget {
  const _ConfirmingSeal();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        color: AppColors.pearl,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderGold),
      ),
      child: const Icon(AppIcons.clock, size: 48, color: AppColors.goldText),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.goldText),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(label, style: AppTypography.uiBodyMD)),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.priceTabular,
          ),
        ),
      ],
    );
  }
}
