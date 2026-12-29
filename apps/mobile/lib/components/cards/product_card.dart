import 'package:flutter/material.dart';

import '../../../components/cards/premium_card.dart';
import '../../../components/product/vault_icon_button.dart';
import '../../core/animations/fade_slide_in.dart';
import '../../core/animations/premium_pressable.dart';

import '../../core/constants/motion.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/radii.dart';
import '../../core/constants/spacing.dart';

import '../../core/constants/typography.dart';

import '../../core/models/product.dart';

import '../../core/utils/catalog_imagery.dart';

import '../editorial/editorial_image.dart';
import '../product/product_hero.dart';

enum ProductCardVariant { grid, list, horizontal }

/// Image-first catalogue card with purity, weight, and optional Dream Vault heart.
///
/// Wrapped in [PremiumCard] for soft corners, a warm border, and a faint
/// gold glow on press. Each card accepts an optional [staggerDelay] so
/// grids can reveal one card after the next.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    this.product,
    this.isLoading = false,
    this.variant = ProductCardVariant.grid,
    this.onTap,
    this.onVaultTap,
    this.staggerDelay = Duration.zero,
    this.heroEnabled = true,
  });

  final Product? product;

  final bool isLoading;

  final ProductCardVariant variant;

  final VoidCallback? onTap;

  final VoidCallback? onVaultTap;

  /// Delay before the card fades/slides in — used for staggered grid reveals.
  final Duration staggerDelay;

  /// Shared-element transition into the product page. Disable on duplicate
  /// cards for the same product within one screen.
  final bool heroEnabled;

  @override
  Widget build(BuildContext context) {
    if (isLoading || product == null) {
      return const SizedBox.shrink();
    }

    final item = product!;

    return Semantics(
      button: true,
      label: item.name,
      child: FadeSlideIn(
        delay: staggerDelay,
        duration: AppMotion.cardReveal,
        offsetY: 16,
        curve: Curves.easeOutCubic,
        child: PremiumCard(
          onTap: onTap,
          borderColor: AppColors.borderGold.withValues(alpha: 0.5),
          // Grid and rail cards run the photo edge-to-edge; list rows keep
          // an inner inset around the thumbnail.
          padding: variant == ProductCardVariant.list
              ? AppSpacing.cardPaddingSM
              : 0,
          child: PremiumPressable(
            onTap: onTap,
            child: variant == ProductCardVariant.list
                ? _ListProductContent(
                    product: item,
                    onVaultTap: onVaultTap,
                    heroEnabled: heroEnabled,
                  )
                : _StackedProductContent(
                    product: item,
                    variant: variant,
                    onVaultTap: onVaultTap,
                    heroEnabled: heroEnabled,
                  ),
          ),
        ),
      ),
    );
  }
}

class _StackedProductContent extends StatelessWidget {
  const _StackedProductContent({
    required this.product,
    required this.variant,
    required this.heroEnabled,
    this.onVaultTap,
  });

  final Product product;
  final ProductCardVariant variant;
  final VoidCallback? onVaultTap;
  final bool heroEnabled;

  static const _textPadding = EdgeInsets.fromLTRB(
    AppSpacing.sm,
    AppSpacing.sm,
    AppSpacing.sm,
    AppSpacing.sm,
  );

  @override
  Widget build(BuildContext context) {
    final image = ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.card),
      ),
      child: _ProductImage(
        product: product,
        onVaultTap: onVaultTap,
        heroEnabled: heroEnabled,
      ),
    );

    if (variant == ProductCardVariant.horizontal) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: image),
          Padding(
            padding: _textPadding,
            child: _ProductText(product: product),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(aspectRatio: 3 / 4, child: image),
        Padding(
          padding: _textPadding,
          child: _ProductText(product: product),
        ),
      ],
    );
  }
}

class _ListProductContent extends StatelessWidget {
  const _ListProductContent({
    required this.product,
    required this.heroEnabled,
    this.onVaultTap,
  });

  final Product product;
  final VoidCallback? onVaultTap;
  final bool heroEnabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: AppSpacing.x3l + AppSpacing.xl,
          height: AppSpacing.x3l + AppSpacing.xl,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.thumbnail),
            child: _ProductImage(
              product: product,
              onVaultTap: onVaultTap,
              heroEnabled: heroEnabled,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: _ProductText(product: product)),
      ],
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({
    required this.product,
    this.onVaultTap,
    this.heroEnabled = true,
  });

  final Product product;
  final VoidCallback? onVaultTap;
  final bool heroEnabled;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.pearl,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (heroEnabled)
            Hero(
              tag: productHeroTag(product.id),
              child: EditorialImage(
                url: CatalogImagery.resolveProduct(
                  product.primaryImage,
                  product.id,
                ),
              ),
            )
          else
            EditorialImage(
              url: CatalogImagery.resolveProduct(
                product.primaryImage,
                product.id,
              ),
            ),
          if (!product.stockAvailable)
            ColoredBox(
              color: AppColors.ink.withValues(alpha: 0.35),
              child: Center(
                child: Text(
                  'Out of stock',
                  style: AppTypography.uiLabel.copyWith(color: AppColors.paper),
                ),
              ),
            ),
          if (product.badges.contains('new'))
            Positioned(
              left: AppSpacing.xs,
              top: AppSpacing.xs,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.paper,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  border: Border.all(color: AppColors.borderGold, width: 0.5),
                ),
                child: Text(
                  'NEW',
                  style: AppTypography.uiMicro.copyWith(
                    color: AppColors.goldText,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          if (onVaultTap != null)
            Positioned(
              right: 0,
              top: 0,
              child: VaultIconButton(
                isInVault: product.isInVault,
                onTap: onVaultTap,
                size: 18,
                backdrop: true,
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductText extends StatelessWidget {
  const _ProductText({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          product.name,
          style: AppTypography.productName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          '${product.purityDisplay} · ${product.weightDisplay}',
          style: AppTypography.uiCaption.copyWith(
            color: AppColors.textSecondary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          product.price.totalDisplay,
          style: AppTypography.priceMD.copyWith(color: AppColors.textPrimary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
