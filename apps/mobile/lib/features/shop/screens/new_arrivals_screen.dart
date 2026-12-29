import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../../core/utils/sample_catalog.dart';
import '../providers/products_provider.dart';
import '../widgets/shop_product_grid.dart';
import '../widgets/shop_section.dart';

/// New arrivals — catalogue-first layout matching the Shop tab.
class NewArrivalsScreen extends ConsumerWidget {
  const NewArrivalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(featuredProductsProvider);
    final products = editorialList(productsAsync, SampleCatalog.products);
    final isLoading = editorialIsLoading(productsAsync);
    final hasError = editorialHasError(productsAsync);

    final List<Widget> body;
    if (isLoading) {
      body = const [ShopProductSliverGridSkeleton()];
    } else if (hasError) {
      body = [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorState(
            body: CustomerErrorCopy.message(productsAsync.error!),
            onRetry: () => ref.invalidate(featuredProductsProvider),
          ),
        ),
      ];
    } else if (products.isEmpty) {
      body = [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: AppIcons.gem,
            headline: 'No new pieces right now',
            body: 'Browse the full catalogue meanwhile.',
            ctaLabel: 'Browse Shop',
            onCtaTap: () => context.go(AppRoutes.shop),
          ),
        ),
      ];
    } else {
      body = [
        SliverToBoxAdapter(
          child: ShopSectionInset(
            top: 0,
            bottom: 12,
            child: Text(
              '${products.length} ${products.length == 1 ? 'piece' : 'pieces'}',
              style: AppTypography.uiCaption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
        ShopProductSliverGrid(products: products),
      ];
    }

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'New arrivals'),
      body: RefreshIndicator(
        color: AppColors.brandBurgundy,
        onRefresh: () async {
          ref.invalidate(featuredProductsProvider);
          try {
            await ref.read(featuredProductsProvider.future);
          } catch (_) {
            // Error state renders in the list.
          }
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(
              child: ShopSectionInset(
                top: 12,
                bottom: 8,
                child: ShopSectionHeader(
                  title: 'Just in',
                  subtitle:
                      'Fresh from the atelier — limited runs, timeless craft.',
                ),
              ),
            ),
            ...body,
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.x3l)),
          ],
        ),
      ),
    );
  }
}
