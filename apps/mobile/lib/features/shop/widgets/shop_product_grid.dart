import 'package:flutter/material.dart';

import '../../../components/product/product_skeletons.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/product.dart';
import '../../vault/widgets/vault_aware_product_card.dart';

const _gridSpacing = 12.0;

/// Grid delegate whose row height follows the real card content: a 3:4
/// photo across the cell width plus the text block scaled by the user's text
/// size, so cards never overflow at 320dp or large text.
SliverGridDelegate shopProductGridDelegate(
  BuildContext context,
  double crossAxisExtent,
) {
  final cellWidth = (crossAxisExtent - _gridSpacing) / 2;
  final textScale = MediaQuery.textScalerOf(context).scale(1);
  // Name (2 lines · 16px · 1.3) + caption (12px · 1.4) + price (15px · 1.2)
  // ≈ 84px at 1.0, plus 8px gaps and 24px vertical padding, plus slack.
  final textBlock = 32 + 88 * textScale;
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    crossAxisSpacing: _gridSpacing,
    mainAxisSpacing: _gridSpacing,
    mainAxisExtent: cellWidth * 4 / 3 + textBlock,
  );
}

/// Shop-standard product grid for non-scrolling parents (Shop root column).
///
/// Prefer [ShopProductSliverGrid] inside scroll views.
class ShopProductGrid extends StatelessWidget {
  const ShopProductGrid({
    super.key,
    required this.products,
    this.isLoading = false,
    this.emptyMessage = 'No pieces in this selection yet.',
  });

  final List<Product> products;
  final bool isLoading;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (isLoading && products.isEmpty) {
      return const ProductGridSkeleton();
    }

    if (products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Text(
          emptyMessage,
          style: AppTypography.editorialNote.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) => GridView.builder(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: shopProductGridDelegate(context, constraints.maxWidth),
        itemCount: products.length,
        itemBuilder: (context, index) =>
            VaultAwareProductCard(product: products[index]),
      ),
    );
  }
}

/// Sliver version of the Shop product grid for [CustomScrollView]s.
class ShopProductSliverGrid extends StatelessWidget {
  const ShopProductSliverGrid({
    super.key,
    required this.products,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.homeScreenPadding,
    ),
  });

  final List<Product> products;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: padding,
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) => SliverGrid(
          gridDelegate: shopProductGridDelegate(
            context,
            constraints.crossAxisExtent,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => VaultAwareProductCard(product: products[index]),
            childCount: products.length,
          ),
        ),
      ),
    );
  }
}

/// Sliver skeleton matching [ShopProductSliverGrid].
class ShopProductSliverGridSkeleton extends StatelessWidget {
  const ShopProductSliverGridSkeleton({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.homeScreenPadding,
      ),
      sliver: SliverToBoxAdapter(child: ProductGridSkeleton(count: count)),
    );
  }
}
