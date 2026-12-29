import 'package:flutter/material.dart';

import '../../../components/feedback/error_state.dart';
import '../../../components/inputs/select_pill_row.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/product.dart';
import 'shop_product_grid.dart';
import 'shop_section.dart';

/// Catalogue filter -> whole-word keywords matched against the product's
/// category name and slug.
const shopCatalogFilterKeywords = <String, List<String>>{
  'Necklaces': [
    'necklace',
    'necklaces',
    'chain',
    'chains',
    'choker',
    'chokers',
    'haram',
    'harams',
    'mala',
  ],
  'Earrings': [
    'earring',
    'earrings',
    'stud',
    'studs',
    'jhumka',
    'jhumkas',
    'hoop',
    'hoops',
  ],
  'Rings': ['ring', 'rings', 'band', 'bands'],
  'Bangles': ['bangle', 'bangles', 'bracelet', 'bracelets', 'kada', 'kadas'],
};

/// Whether [product]'s category (name or slug) contains any [keywords] as a
/// whole word. "Earrings" does not match "rings".
bool productMatchesCatalogKeywords(Product product, List<String> keywords) {
  final category = product.category;
  if (category == null) return false;
  final words = '${category.name} ${category.slug ?? ''}'
      .toLowerCase()
      .split(RegExp('[^a-z0-9]+'))
      .where((w) => w.isNotEmpty)
      .toSet();
  return keywords.any(words.contains);
}

/// Primary shop catalogue — filters + product grid (hero of the Shop tab).
class ShopCatalogSection extends StatefulWidget {
  const ShopCatalogSection({
    super.key,
    required this.products,
    this.isLoading = false,
    this.hasError = false,
    this.onRetry,
  });

  final List<Product> products;
  final bool isLoading;
  final bool hasError;
  final VoidCallback? onRetry;

  static const filters = ['All', 'Necklaces', 'Earrings', 'Rings', 'Bangles'];

  @override
  State<ShopCatalogSection> createState() => _ShopCatalogSectionState();
}

class _ShopCatalogSectionState extends State<ShopCatalogSection> {
  var _activeFilter = 0;

  List<Product> get _filtered {
    final label = ShopCatalogSection.filters[_activeFilter];
    final keywords = shopCatalogFilterKeywords[label];
    if (keywords == null) return widget.products;
    return widget.products
        .where((product) => productMatchesCatalogKeywords(product, keywords))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final showCount = !widget.isLoading && !widget.hasError;

    return ShopSectionInset(
      bottom: 36,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'CATALOGUE',
                  style: AppTypography.uiMicro.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 1.8,
                  ),
                ),
              ),
              if (showCount)
                Text(
                  '${filtered.length} shown',
                  style: AppTypography.uiCaption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (var i = 0; i < ShopCatalogSection.filters.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  SelectPill(
                    label: ShopCatalogSection.filters[i],
                    isActive: i == _activeFilter,
                    onTap: () => setState(() => _activeFilter = i),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (widget.hasError)
            ErrorState(
              headline: 'We couldn\u2019t load the catalogue',
              body: 'Please check your connection and try again.',
              onRetry: widget.onRetry,
            )
          else
            ShopProductGrid(
              products: filtered,
              isLoading: widget.isLoading,
              emptyMessage: _activeFilter == 0
                  ? 'No pieces in this selection yet.'
                  : 'No ${ShopCatalogSection.filters[_activeFilter].toLowerCase()} in this selection yet.',
            ),
        ],
      ),
    );
  }
}
