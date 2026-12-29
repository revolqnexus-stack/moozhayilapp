import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/ghost_button.dart';
import '../../../components/buttons/primary_button.dart';
import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../components/overlays/price_breakdown_card.dart';
import '../../../components/product/product_thumb.dart';
import '../../../components/surfaces/sticky_bottom_bar.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/customer_copy.dart';
import '../../../core/constants/motion.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/cart.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../../core/utils/indian_format.dart';
import '../../auth/providers/auth_provider.dart';
import '../../orders/widgets/checkout_parts.dart';
import '../../vault/providers/vault_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/cart_summary_display.dart';
import '../widgets/cart_price_lock_banner.dart';

/// Bag: rate-lock countdown, product lines (photo, purity, weight, price,
/// quantity, move to wishlist, remove), collapsible price breakdown, and a
/// sticky "total · Checkout" bar above the safe area.
class CartScreen extends ConsumerWidget {
  const CartScreen({super.key, this.inTabShell = false});

  /// When true, omits the nested [Scaffold] — the tab shell provides chrome.
  final bool inTabShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final cart = ref.watch(cartDisplaySummaryProvider);

    final body = auth.when(
      loading: () => const SkeletonList(count: 2),
      error: (error, _) => Center(
        child: ErrorState(
          body: CustomerErrorCopy.message(error),
          onRetry: () => ref.invalidate(authControllerProvider),
        ),
      ),
      data: (state) {
        if (state.step != AuthFlowStep.signedIn) {
          return Center(
            child: EmptyState(
              illustration: const _EmptyBagIllustration(),
              headline: CustomerCopy.bagEmptyHeadline,
              body: 'Sign in to add pieces and see today\u2019s prices.',
              ctaLabel: 'Sign in',
              onCtaTap: () => context.push(
                Uri(
                  path: AppRoutes.auth,
                  queryParameters: {'from': AppRoutes.cart},
                ).toString(),
              ),
            ),
          );
        }

        return cart.when(
          loading: () => const SkeletonList(count: 2),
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
                  illustration: const _EmptyBagIllustration(),
                  headline: CustomerCopy.bagEmptyHeadline,
                  body: CustomerCopy.bagEmptyBody,
                  ctaLabel: CustomerCopy.bagEmptyCta,
                  onCtaTap: () => context.go(AppRoutes.shop),
                ),
              );
            }
            return _BagContent(summary: summary);
          },
        );
      },
    );

    if (inTabShell) {
      return ColoredBox(color: AppColors.paper, child: body);
    }

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'Bag'),
      body: body,
    );
  }
}

class _BagContent extends ConsumerWidget {
  const _BagContent({required this.summary});

  final CartSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasUnavailable = summary.items.any((item) => !item.isAvailable);
    final breakdown = PriceBreakdown.fromCart(summary);
    final totalPaise = summary.subtotalPaise;

    return Column(
      children: [
        CartPriceLockBanner(summary: summary),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.brandBurgundy,
            onRefresh: () async {
              ref.invalidate(cartSummaryProvider);
              await ref
                  .read(cartSummaryProvider.future)
                  .catchError((_) => summary);
            },
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Text(
                  '${summary.itemCount} ${summary.itemCount == 1 ? 'piece' : 'pieces'}',
                  style: AppTypography.uiBodyMD,
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final item in summary.items) ...[
                  _BagLine(item: item),
                  const SizedBox(height: AppSpacing.sm),
                ],
                const SizedBox(height: AppSpacing.xs),
                PriceBreakdownCard(breakdown: breakdown, showShipping: true),
                const SizedBox(height: AppSpacing.md),
                const _BagAssurances(),
              ],
            ),
          ),
        ),
        StickyBottomBar(
          top: hasUnavailable
              ? Text(
                  'Remove unavailable pieces to continue',
                  textAlign: TextAlign.center,
                  style: AppTypography.uiCaption.copyWith(
                    color: AppColors.error,
                  ),
                )
              : null,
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
                          totalPaise,
                          showPaise: true,
                        ),
                        maxLines: 1,
                        style: AppTypography.priceLG,
                      ),
                    ),
                    Text(
                      'Incl. GST \u00b7 Free insured delivery',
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
                  label: 'Checkout',
                  iconRight: AppIcons.arrowRight,
                  isFullWidth: true,
                  isDisabled: hasUnavailable || summary.itemCount == 0,
                  onTap: () => context.push(AppRoutes.checkout),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BagLine extends ConsumerStatefulWidget {
  const _BagLine({required this.item});

  final CartLineItem item;

  @override
  ConsumerState<_BagLine> createState() => _BagLineState();
}

class _BagLineState extends ConsumerState<_BagLine> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && success != null) showPremiumSnackBar(context, success);
    } catch (error) {
      if (mounted) {
        showPremiumSnackBar(
          context,
          CustomerErrorCopy.message(error),
          haptic: false,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final product = item.product;
    final maxQty = (product.stockQuantityAvailable ?? 5).clamp(1, 5);
    final cart = ref.read(cartActionsProvider.notifier);
    final linePaise = product.price.totalPaise * item.quantity;

    return AnimatedOpacity(
      duration: AppMotion.fast,
      opacity: _busy ? 0.6 : 1,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.bgWhite,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(
            color: item.isAvailable ? AppColors.border : AppColors.error,
          ),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () =>
                      context.push('${AppRoutes.shop}/product/${product.id}'),
                  child: ProductThumb(
                    imageUrl: product.primaryImage,
                    productId: product.id,
                    size: 96,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: AppTypography.productName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Wrap(
                        spacing: AppSpacing.xxs,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          _Spec(product.purityDisplay),
                          _Spec(product.weightDisplay),
                          if (product.category?.name != null)
                            _Spec(product.category!.name),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        IndianFormat.formatInrPaise(linePaise),
                        style: AppTypography.priceMD,
                      ),
                      if (item.quantity > 1)
                        Text(
                          '${product.price.totalDisplay} each',
                          style: AppTypography.uiCaption,
                        ),
                      if (!item.isAvailable)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xxs),
                          child: Text(
                            item.unavailableReason ?? 'Unavailable',
                            style: AppTypography.uiCaption.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.xxs),
            LayoutBuilder(
              builder: (context, constraints) {
                Future<void> moveToWishlist() => _run(() async {
                  await ref
                      .read(vaultActionsProvider.notifier)
                      .saveProduct(product.id);
                  await cart.removeProduct(product.id);
                }, success: 'Moved to wishlist');
                // Stepper (~126) + labelled wishlist (~110) + remove (48)
                // does not fit at 320dp or with large text: go icon-only.
                final textScale = MediaQuery.textScalerOf(context).scale(1);
                final narrow = constraints.maxWidth < 300 * textScale;
                return Row(
                  children: [
                    _QuantityStepper(
                      quantity: item.quantity,
                      max: maxQty,
                      enabled: item.isAvailable && !_busy,
                      onChanged: (q) => _run(
                        () => cart.setQuantity(product.id, q).then((_) {}),
                      ),
                    ),
                    const Spacer(),
                    if (narrow)
                      IconButton(
                        tooltip: 'Move to wishlist',
                        onPressed: _busy ? null : moveToWishlist,
                        icon: const Icon(
                          AppIcons.heart,
                          size: 20,
                          color: AppColors.brandBurgundy,
                        ),
                      )
                    else
                      GhostButton(
                        label: 'Wishlist',
                        icon: AppIcons.heart,
                        isDisabled: _busy,
                        onTap: moveToWishlist,
                      ),
                    Semantics(
                      label: 'Remove ${product.name}',
                      button: true,
                      child: IconButton(
                        tooltip: 'Remove',
                        onPressed: _busy
                            ? null
                            : () => _run(
                                () =>
                                    cart.removeProduct(product.id).then((_) {}),
                                success: 'Removed from bag',
                              ),
                        icon: const Icon(
                          AppIcons.trash,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Spec extends StatelessWidget {
  const _Spec(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.pearl,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        text,
        style: AppTypography.uiLabel.copyWith(color: AppColors.textPrimary),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.max,
    required this.enabled,
    required this.onChanged,
  });

  final int quantity;
  final int max;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget button(IconData icon, String label, VoidCallback? onTap) {
      final active = enabled && onTap != null;
      return Semantics(
        button: true,
        label: label,
        enabled: active,
        child: InkWell(
          onTap: active ? onTap : null,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              icon,
              size: 18,
              color: active ? AppColors.brandBurgundy : AppColors.disabledText,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            AppIcons.minus,
            'Decrease quantity',
            quantity > 1 ? () => onChanged(quantity - 1) : null,
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: AppTypography.priceTabular,
            ),
          ),
          button(
            AppIcons.plus,
            'Increase quantity',
            quantity < max ? () => onChanged(quantity + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _BagAssurances extends StatelessWidget {
  const _BagAssurances();

  @override
  Widget build(BuildContext context) {
    const items = [
      (AppIcons.award, 'BIS hallmarked', false),
      (AppIcons.truck, 'Insured delivery', false),
      (AppIcons.refresh, 'Easy exchange', true),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (icon, label, opensPolicy) in items)
          Expanded(
            child: TrustItem(
              icon: icon,
              label: label,
              iconSize: 20,
              onTap: opensPolicy ? openReturnsPolicy : null,
              semanticsHint: opensPolicy
                  ? 'Opens exchange and returns policy'
                  : null,
            ),
          ),
      ],
    );
  }
}

/// Soft layered discs with a bag and a gold sparkle.
class _EmptyBagIllustration extends StatelessWidget {
  const _EmptyBagIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      height: 140,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 140,
            height: 140,
            decoration: const BoxDecoration(
              color: AppColors.pearl,
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppColors.bgWhite,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderGold),
            ),
          ),
          const Icon(AppIcons.bag, size: 40, color: AppColors.brandBurgundy),
          const Positioned(
            top: 22,
            right: 26,
            child: Icon(AppIcons.gem, size: 20, color: AppColors.gold),
          ),
        ],
      ),
    );
  }
}
