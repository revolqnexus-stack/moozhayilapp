import 'package:flutter/material.dart';

import '../../../components/editorial/section_header.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/inputs/select_pill_row.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../utils/shop_browse_filters.dart';

/// Sort and filter controls for shop browse surfaces.
class ShopBrowseControls extends StatelessWidget {
  const ShopBrowseControls({
    super.key,
    required this.sort,
    required this.purity,
    required this.stock,
    required this.onSortChanged,
    required this.onPurityChanged,
    required this.onStockChanged,
    this.resultCount,
    this.resultLabel,
    this.onClearFilters,
  });

  final ShopSortOption sort;
  final ShopPurityFilter purity;
  final ShopStockFilter stock;
  final ValueChanged<ShopSortOption> onSortChanged;
  final ValueChanged<ShopPurityFilter> onPurityChanged;
  final ValueChanged<ShopStockFilter> onStockChanged;
  final int? resultCount;

  /// Overrides the default "N pieces" line (e.g. search results copy).
  final String? resultLabel;

  /// Shown as "Clear filters" when any filter differs from its default.
  final VoidCallback? onClearFilters;

  bool get _hasActiveFilters =>
      sort != ShopSortOption.featured ||
      purity != ShopPurityFilter.all ||
      stock != ShopStockFilter.all;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (resultLabel != null || resultCount != null)
          Text(
            resultLabel ??
                '$resultCount ${resultCount == 1 ? 'piece' : 'pieces'}',
            style: AppTypography.uiCaption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        Wrap(
          spacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SelectPill(
              label: sort.label,
              uppercase: false,
              trailingIcon: AppIcons.chevronDown,
              onTap: () => _pickSort(context),
            ),
            SelectPill(
              label: purity.label,
              uppercase: false,
              isActive: purity != ShopPurityFilter.all,
              trailingIcon: AppIcons.chevronDown,
              onTap: () => _pickPurity(context),
            ),
            SelectPill(
              label: stock.label,
              uppercase: false,
              isActive: stock != ShopStockFilter.all,
              trailingIcon: AppIcons.chevronDown,
              onTap: () => _pickStock(context),
            ),
            if (onClearFilters != null && _hasActiveFilters)
              SectionActionLink(
                label: 'Clear filters',
                onTap: onClearFilters!,
                color: AppColors.brandBurgundy,
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickSort(BuildContext context) async {
    final picked = await showModalBottomSheet<ShopSortOption>(
      context: context,
      backgroundColor: AppColors.bgWhite,
      builder: (context) => _OptionSheet<ShopSortOption>(
        title: 'Sort by',
        options: ShopSortOption.values,
        selected: sort,
        label: (option) => option.label,
      ),
    );
    if (picked != null) onSortChanged(picked);
  }

  Future<void> _pickPurity(BuildContext context) async {
    final picked = await showModalBottomSheet<ShopPurityFilter>(
      context: context,
      backgroundColor: AppColors.bgWhite,
      builder: (context) => _OptionSheet<ShopPurityFilter>(
        title: 'Purity',
        options: ShopPurityFilter.values,
        selected: purity,
        label: (option) => option.label,
      ),
    );
    if (picked != null) onPurityChanged(picked);
  }

  Future<void> _pickStock(BuildContext context) async {
    final picked = await showModalBottomSheet<ShopStockFilter>(
      context: context,
      backgroundColor: AppColors.bgWhite,
      builder: (context) => _OptionSheet<ShopStockFilter>(
        title: 'Availability',
        options: ShopStockFilter.values,
        selected: stock,
        label: (option) => option.label,
      ),
    );
    if (picked != null) onStockChanged(picked);
  }
}

class _OptionSheet<T> extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.selected,
    required this.label,
  });

  final String title;
  final List<T> options;
  final T selected;
  final String Function(T) label;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTypography.headingSM),
            const SizedBox(height: AppSpacing.md),
            for (final option in options)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(label(option)),
                trailing: option == selected
                    ? const Icon(
                        AppIcons.check,
                        color: AppColors.goldText,
                        size: 18,
                      )
                    : null,
                onTap: () => Navigator.of(context).pop(option),
              ),
          ],
        ),
      ),
    );
  }
}
