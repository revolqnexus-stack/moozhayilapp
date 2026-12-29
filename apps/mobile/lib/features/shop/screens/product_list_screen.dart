import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/icons/app_icons.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../providers/catalog_browse_provider.dart';
import '../providers/products_provider.dart';
import '../utils/shop_browse_filters.dart';
import '../widgets/shop_browse_controls.dart';
import '../widgets/shop_product_grid.dart';
import '../widgets/shop_section.dart';

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({
    super.key,
    this.categoryId,
    this.collectionId,
    this.occasionId,
  });

  final String? categoryId;
  final String? collectionId;
  final String? occasionId;

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  ShopSortOption _sort = ShopSortOption.featured;
  ShopPurityFilter _purity = ShopPurityFilter.all;
  ShopStockFilter _stock = ShopStockFilter.all;

  CatalogBrowseKind? get _browseKind {
    if (widget.categoryId != null) return CatalogBrowseKind.category;
    if (widget.collectionId != null) return CatalogBrowseKind.collection;
    if (widget.occasionId != null) return CatalogBrowseKind.occasion;
    return null;
  }

  String? get _resourceId =>
      widget.categoryId ?? widget.collectionId ?? widget.occasionId;

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(
      filteredProductsProvider(
        categoryId: widget.categoryId,
        collectionId: widget.collectionId,
        occasionId: widget.occasionId,
      ),
    );

    final browseKind = _browseKind;
    final resourceId = _resourceId;
    final catalogRef = browseKind != null && resourceId != null
        ? ref.watch(
            catalogBrowseRefProvider((kind: browseKind, id: resourceId)),
          )
        : null;

    final title =
        catalogRef?.maybeWhen(data: (ref) => ref?.name, orElse: () => null) ??
        switch (browseKind) {
          CatalogBrowseKind.category => 'Category',
          CatalogBrowseKind.collection => 'Collection',
          CatalogBrowseKind.occasion => 'Occasion',
          null => 'Catalogue',
        };

    final eyebrow = browseKind != null
        ? catalogBrowseEyebrow(browseKind)
        : 'Shop';

    final provider = filteredProductsProvider(
      categoryId: widget.categoryId,
      collectionId: widget.collectionId,
      occasionId: widget.occasionId,
    );

    final header = SliverToBoxAdapter(
      child: ShopSectionInset(
        top: 12,
        bottom: 8,
        child: ShopSectionHeader(title: title, subtitle: eyebrow),
      ),
    );

    final List<Widget> body;
    if (products.hasValue) {
      final filtered = applyShopBrowseFilters(
        products.requireValue,
        sort: _sort,
        purity: _purity,
        stock: _stock,
      );
      body = [
        SliverToBoxAdapter(
          child: ShopSectionInset(
            top: 0,
            bottom: 12,
            child: ShopBrowseControls(
              sort: _sort,
              purity: _purity,
              stock: _stock,
              resultCount: filtered.length,
              onSortChanged: (value) => setState(() => _sort = value),
              onPurityChanged: (value) => setState(() => _purity = value),
              onStockChanged: (value) => setState(() => _stock = value),
              onClearFilters: _clearFilters,
            ),
          ),
        ),
        if (filtered.isEmpty)
          SliverToBoxAdapter(
            child: ShopSectionInset(
              top: 0,
              bottom: 24,
              child: products.requireValue.isEmpty
                  ? EmptyState(
                      icon: AppIcons.gem,
                      headline: 'No pieces here yet',
                      body:
                          'New pieces arrive often. Browse the full catalogue meanwhile.',
                      ctaLabel: 'Browse Shop',
                      onCtaTap: () => context.go(AppRoutes.shop),
                    )
                  : EmptyState(
                      icon: AppIcons.searchX,
                      headline: 'No pieces match',
                      body: 'Try a different filter.',
                      ctaLabel: 'Clear filters',
                      onCtaTap: _clearFilters,
                    ),
            ),
          )
        else
          ShopProductSliverGrid(products: filtered),
      ];
    } else if (products.hasError) {
      body = [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorState(
            body: CustomerErrorCopy.message(products.error!),
            onRetry: () => ref.invalidate(provider),
          ),
        ),
      ];
    } else {
      body = const [ShopProductSliverGridSkeleton()];
    }

    return ColoredBox(
      color: AppColors.paper,
      child: RefreshIndicator(
        color: AppColors.brandBurgundy,
        onRefresh: () async {
          ref.invalidate(provider);
          try {
            await ref.read(provider.future);
          } catch (_) {
            // Error state renders below.
          }
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            header,
            ...body,
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.x3l)),
          ],
        ),
      ),
    );
  }

  void _clearFilters() {
    setState(() {
      _sort = ShopSortOption.featured;
      _purity = ShopPurityFilter.all;
      _stock = ShopStockFilter.all;
    });
  }
}
