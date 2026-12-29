import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/editorial/editorial_brand_surface.dart';
import '../../../components/editorial/editorial_image.dart';
import '../../../components/feedback/loading_shimmer.dart';
import '../../../core/animations/premium_pressable.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/product.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/catalog_imagery.dart';
import '../../../core/utils/sample_catalog.dart';
import '../../shop/providers/products_provider.dart';
import 'home_section_inset.dart';

/// Short supporting line for well-known category names.
String? homeCategorySubtitle(String name) {
  final n = name.toLowerCase();
  bool has(String word) => RegExp('\\b$word').hasMatch(n);
  if (has('pendant')) return 'Everyday & gifting';
  if (has('necklace')) return 'Temple, bridal & daily wear';
  if (has('bangle')) return 'Classic gold bangles';
  if (has('earring')) return 'Studs, hoops & jhumkas';
  if (has('ring')) return 'Bands & solitaires';
  if (has('bridal')) return 'Wedding collections';
  if (has('diamond')) return 'Certified stones';
  if (has('silver')) return 'Silver & fusion';
  return null;
}

/// Shop-by-category carousel with a center-pop scale effect.
///
/// Built from the live categories API; tiles open the real category route.
/// Hidden when there are no categories or the request fails.
class CategoryPopCarousel extends ConsumerStatefulWidget {
  const CategoryPopCarousel({super.key});

  @override
  ConsumerState<CategoryPopCarousel> createState() =>
      _CategoryPopCarouselState();
}

class _CategoryPopCarouselState extends ConsumerState<CategoryPopCarousel> {
  static const _viewportFraction = 0.66;

  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: _viewportFraction);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(categoriesProvider);
    final categories = editorialList(async, SampleCatalog.categories);
    final isLoading = editorialIsLoading(async);
    if (categories.isEmpty && !isLoading) return const SizedBox.shrink();

    final height = AppSpacing.x3l * 2 + AppSpacing.lg;

    return HomeSectionInset(
      top: 8,
      bottom: 48,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionHeader(
            title: 'Shop by Category',
            actionLabel: 'View all',
            onAction: () => context.go(AppRoutes.shop),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: height,
            child: isLoading
                ? const _CategorySkeleton()
                : PageView.builder(
                    controller: _controller,
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      final card = _CategoryCard(
                        category: category,
                        onTap: () => context.push(
                          AppRoutes.shopCategory.replaceFirst(
                            ':categoryId',
                            category.id,
                          ),
                        ),
                      );
                      // Only this page rebuilds per scroll frame.
                      return AnimatedBuilder(
                        animation: _controller,
                        child: card,
                        builder: (context, child) {
                          final page =
                              _controller.hasClients &&
                                  _controller.position.haveDimensions
                              ? (_controller.page ??
                                    _controller.initialPage.toDouble())
                              : _controller.initialPage.toDouble();
                          final delta = (page - index).abs();
                          final focus = 1 - delta.clamp(0.0, 1.0);
                          final scale = 0.94 + (focus * 0.06);
                          final lift = (1 - focus) * 5;
                          return Transform.translate(
                            offset: Offset(0, lift),
                            child: Transform.scale(scale: scale, child: child),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategorySkeleton extends StatelessWidget {
  const _CategorySkeleton();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth * 0.66 - 8;
        return Semantics(
          label: 'Loading categories',
          child: Row(
            children: [
              SizedBox(
                width: width,
                child: LoadingShimmer(
                  width: width,
                  height: constraints.maxHeight,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LoadingShimmer(
                  width: double.infinity,
                  height: constraints.maxHeight,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.onTap});

  final CatalogRef category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final imageUrl = CatalogImagery.resolveEditorialProduct(
      category.coverImage ?? category.imageUrl ?? category.bgImageUrl,
      category.id,
      width: 600,
    );
    final subtitle = homeCategorySubtitle(category.name);

    return Semantics(
      button: true,
      label: 'Shop ${category.name}',
      child: PremiumPressable(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Stack(
              fit: StackFit.expand,
              children: [
                EditorialImage(
                  url: imageUrl,
                  placeholder: const EditorialBrandSurface(),
                ),
                if (imageUrl != null)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.brandBurgundy.withValues(alpha: 0.58),
                          AppColors.brandBurgundy.withValues(alpha: 0.80),
                        ],
                        stops: const [0.45, 0.80, 1.0],
                      ),
                    ),
                  ),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.name,
                          style: AppTypography.headingSM.copyWith(
                            color: AppColors.ivory,
                            fontSize: 20,
                            height: 1.15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: AppTypography.uiCaption.copyWith(
                              color: AppColors.cream.withValues(alpha: 0.85),
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
