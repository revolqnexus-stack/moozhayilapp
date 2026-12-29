import 'package:flutter/material.dart';

import '../../core/animations/premium_pressable.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/iconography.dart';
import '../../core/constants/motion.dart';
import '../../core/constants/shadows.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';

class TabItem {
  const TabItem({
    required this.label,
    required this.branchIndex,
    required this.icon,
  });

  final String label;
  final int branchIndex;
  final IconData icon;
}

/// Home · Shop · Schemes · Profile.
///
/// Active tab: maroon icon + maroon label + a small maroon dot under the
/// label. Inactive: grey icon and label (AA contrast). The bar pads by the
/// bottom safe-area inset, so it sits above gesture and 3-button navigation.
class AppBottomTabBar extends StatelessWidget {
  const AppBottomTabBar({
    super.key,
    required this.currentBranchIndex,
    required this.onSelect,
  });

  final int currentBranchIndex;
  final void Function(int branchIndex) onSelect;

  static const List<TabItem> tabs = [
    TabItem(label: 'Home', branchIndex: 0, icon: AppIcons.home),
    TabItem(label: 'Shop', branchIndex: 1, icon: AppIcons.shop),
    TabItem(label: 'Schemes', branchIndex: 2, icon: AppIcons.schemes),
    TabItem(label: 'Profile', branchIndex: 3, icon: AppIcons.profile),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.bgWhite,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [AppShadows.top],
      ),
      child: SafeArea(
        top: false,
        // Min height (not fixed) so labels can grow with text scaling.
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.shellBottomNavHeight,
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final tab in tabs)
                  Expanded(
                    child: _Tab(
                      item: tab,
                      isActive: tab.branchIndex == currentBranchIndex,
                      onTap: () => onSelect(tab.branchIndex),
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

class _Tab extends StatelessWidget {
  const _Tab({required this.item, required this.isActive, required this.onTap});

  final TabItem item;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.brandBurgundy : AppIconography.inactive;

    return Semantics(
      button: true,
      label: item.label,
      selected: isActive,
      child: PremiumPressable(
        // Haptic is emitted once by NavigationShell when the branch changes.
        onTap: onTap,
        scaleEnd: 0.94,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(item.icon, size: AppIconography.sizeMd, color: color),
            const SizedBox(height: AppSpacing.xxs),
            AnimatedDefaultTextStyle(
              duration: AppMotion.navIndicator,
              curve: AppMotion.standard,
              style: AppTypography.uiLabel.copyWith(
                fontSize: 11,
                letterSpacing: 0.2,
                color: color,
              ),
              child: Text(item.label, maxLines: 1),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: AppMotion.navIndicator,
              curve: AppMotion.standard,
              width: isActive ? 4 : 0,
              height: 4,
              decoration: const BoxDecoration(
                color: AppColors.brandBurgundy,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
