import 'package:flutter/material.dart';
import '../../../core/utils/customer_error_copy.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/inputs/select_pill_row.dart';
import '../../../core/animations/section_reveal.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../providers/search_provider.dart';
import '../utils/shop_browse_filters.dart';
import '../widgets/shop_browse_controls.dart';
import '../widgets/shop_product_grid.dart';
import '../widgets/shop_search_field.dart';
import '../widgets/shop_section.dart';

/// Curated starter queries for luxury catalogue discovery.
const _suggestedQueries = [
  'Temple necklace',
  'Bridal bangles',
  'Daily wear earrings',
  'Antique haram',
];

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  ShopSortOption _sort = ShopSortOption.featured;
  ShopPurityFilter _purity = ShopPurityFilter.all;
  ShopStockFilter _stock = ShopStockFilter.all;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(searchQueryProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _applyQuery(String value) {
    ref.read(searchQueryProvider.notifier).update(value);
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  void _submitQuery(String value) {
    final trimmed = value.trim();
    if (trimmed.length >= 2) {
      ref.read(recentSearchesProvider.notifier).add(trimmed);
    }
  }

  void _clearFilters() {
    setState(() {
      _sort = ShopSortOption.featured;
      _purity = ShopPurityFilter.all;
      _stock = ShopStockFilter.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    final results = ref.watch(productSearchProvider(query));
    final recent = ref.watch(recentSearchesProvider);

    return ColoredBox(
      color: AppColors.paper,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionReveal(
            index: 0,
            child: ShopSectionInset(
              top: 12,
              bottom: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShopSectionHeader(
                    title: 'Search',
                    subtitle: 'Discover hallmarked pieces across our catalogue',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ShopSearchField(
                    controller: _controller,
                    autofocus: true,
                    onChanged: ref.read(searchQueryProvider.notifier).update,
                    onSubmitted: _submitQuery,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: query.trim().length < 2
                ? _DiscoveryPanel(recent: recent, onQuerySelected: _applyQuery)
                : results.when(
                    data: (result) {
                      if (result.products.isEmpty) {
                        return ListView(
                          padding: const EdgeInsets.all(
                            AppSpacing.homeScreenPadding,
                          ),
                          children: const [
                            EmptyState(
                              icon: AppIcons.searchX,
                              headline: 'No pieces matched',
                              body: 'Try a shorter or different search phrase.',
                            ),
                          ],
                        );
                      }

                      final filtered = applyShopBrowseFilters(
                        result.products,
                        sort: _sort,
                        purity: _purity,
                        stock: _stock,
                      );
                      final count = filtered.length;

                      return CustomScrollView(
                        slivers: [
                          SliverToBoxAdapter(
                            child: ShopSectionInset(
                              top: 0,
                              bottom: 12,
                              child: ShopBrowseControls(
                                sort: _sort,
                                purity: _purity,
                                stock: _stock,
                                resultLabel:
                                    '$count ${count == 1 ? 'result' : 'results'} for \u201c${query.trim()}\u201d',
                                onSortChanged: (value) =>
                                    setState(() => _sort = value),
                                onPurityChanged: (value) =>
                                    setState(() => _purity = value),
                                onStockChanged: (value) =>
                                    setState(() => _stock = value),
                                onClearFilters: _clearFilters,
                              ),
                            ),
                          ),
                          if (filtered.isEmpty)
                            SliverToBoxAdapter(
                              child: ShopSectionInset(
                                top: 0,
                                child: EmptyState(
                                  icon: AppIcons.searchX,
                                  headline: 'No pieces match these filters',
                                  body:
                                      '${result.products.length} pieces matched your search before filtering.',
                                  ctaLabel: 'Clear filters',
                                  onCtaTap: _clearFilters,
                                ),
                              ),
                            )
                          else
                            ShopProductSliverGrid(products: filtered),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: AppSpacing.x3l),
                          ),
                        ],
                      );
                    },
                    loading: () => const SkeletonList(),
                    error: (error, _) => ErrorState(
                      body: CustomerErrorCopy.message(error),
                      onRetry: () =>
                          ref.invalidate(productSearchProvider(query)),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DiscoveryPanel extends ConsumerWidget {
  const _DiscoveryPanel({required this.recent, required this.onQuerySelected});

  final AsyncValue<List<String>> recent;
  final ValueChanged<String> onQuerySelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.x3l),
      children: [
        SectionReveal(
          index: 1,
          child: ShopSectionInset(
            top: 0,
            bottom: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Suggested',
                  style: AppTypography.uiMicro.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 1.8,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                _FilterPills(
                  labels: _suggestedQueries,
                  onSelected: (index) =>
                      onQuerySelected(_suggestedQueries[index]),
                ),
              ],
            ),
          ),
        ),
        recent.when(
          data: (items) {
            if (items.isEmpty) {
              return const ShopSectionInset(
                child: EmptyState(
                  icon: AppIcons.search,
                  headline: 'Search our catalogue',
                  body:
                      'Find necklaces, bangles, bridal sets, and everyday gold — priced from today\u2019s rate.',
                ),
              );
            }

            return SectionReveal(
              index: 2,
              child: ShopSectionInset(
                top: 0,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent',
                      style: AppTypography.uiMicro.copyWith(
                        color: AppColors.textSecondary,
                        letterSpacing: 1.8,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    _FilterPills(
                      labels: items,
                      onSelected: (index) => onQuerySelected(items[index]),
                    ),
                  ],
                ),
              ),
            );
          },
          loading: () => const SkeletonList(),
          error: (error, _) => ErrorState(
            body: CustomerErrorCopy.message(error),
            onRetry: () => ref.invalidate(recentSearchesProvider),
          ),
        ),
      ],
    );
  }
}

class _FilterPills extends StatelessWidget {
  const _FilterPills({required this.labels, required this.onSelected});

  final List<String> labels;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      children: [
        for (var i = 0; i < labels.length; i++)
          SelectPill(
            label: labels[i],
            uppercase: false,
            onTap: () => onSelected(i),
          ),
      ],
    );
  }
}
