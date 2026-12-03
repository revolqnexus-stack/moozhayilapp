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
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/app_haptics.dart';
import '../providers/orders_provider.dart';
import '../widgets/checkout_parts.dart';

/// Order placed: animated seal + tick, order ID, delivery ETA,
/// "Track order" and "Continue shopping".
class OrderConfirmationScreen extends ConsumerStatefulWidget {
  const OrderConfirmationScreen({
    super.key,
    required this.orderId,
    this.etaDays,
  });

  final String orderId;
  final int? etaDays;

  @override
  ConsumerState<OrderConfirmationScreen> createState() =>
      _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState
    extends ConsumerState<OrderConfirmationScreen> {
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
            if (!_celebrated) {
              _celebrated = true;
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => AppHaptics.success(),
              );
            }
            final eta = DateTime.now().add(Duration(days: widget.etaDays ?? 7));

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
                        const Center(child: PaymentSuccessAnimation(size: 120)),
                        const SizedBox(height: AppSpacing.lg),
                        FadeSlideIn(
                          delay: AppMotion.slow,
                          child: Column(
                            children: [
                              Text(
                                'Order placed',
                                textAlign: TextAlign.center,
                                style: AppTypography.displayLG,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Thank you. We\u2019ll hallmark-check, pack and insure your piece before it ships.',
                                textAlign: TextAlign.center,
                                style: AppTypography.uiBodyMD,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: AppColors.bgWhite,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.card,
                                  ),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  children: [
                                    _Row(
                                      icon: AppIcons.orders,
                                      label: 'Order ID',
                                      value: data.orderNumber,
                                    ),
                                    const Divider(
                                      height: AppSpacing.lg,
                                      color: AppColors.border,
                                    ),
                                    _Row(
                                      icon: AppIcons.truck,
                                      label: 'Estimated delivery',
                                      value: shortDeliveryDate(eta),
                                    ),
                                    const Divider(
                                      height: AppSpacing.lg,
                                      color: AppColors.border,
                                    ),
                                    _Row(
                                      icon: AppIcons.card,
                                      label: 'Amount',
                                      value: data.totalDisplay,
                                    ),
                                    if (data.makingChargeWaiverDisplay !=
                                        null) ...[
                                      const Divider(
                                        height: AppSpacing.lg,
                                        color: AppColors.border,
                                      ),
                                      _Row(
                                        icon: AppIcons.gem,
                                        label:
                                            'Aura Plan making-charge savings',
                                        value: data.makingChargeWaiverDisplay!,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'We\u2019ve sent the details by SMS. Status: ${data.statusDisplay}.',
                                textAlign: TextAlign.center,
                                style: AppTypography.uiCaption,
                              ),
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
                        label: 'Track order',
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

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.goldText),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(label, style: AppTypography.uiBodyMD)),
        Text(value, style: AppTypography.priceTabular),
      ],
    );
  }
}
