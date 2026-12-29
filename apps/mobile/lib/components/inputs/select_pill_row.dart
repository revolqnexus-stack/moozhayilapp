import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/radii.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';

/// Single-select pill row — Shop/Schemes editorial pattern.
class SelectPillRow extends StatelessWidget {
  const SelectPillRow({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<({String value, String label})> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      children: options
          .map(
            (option) => SelectPill(
              label: option.label,
              isActive: option.value == selected,
              onTap: () => onSelected(option.value),
            ),
          )
          .toList(growable: false),
    );
  }
}

/// One selectable pill: 36dp visual height inside a 48dp hit area,
/// [AppRadius.chip] corners, 11px+ uppercase label.
class SelectPill extends StatelessWidget {
  const SelectPill({
    super.key,
    required this.label,
    required this.onTap,
    this.isActive = false,
    this.uppercase = true,
    this.trailingIcon,
  });

  final String label;
  final VoidCallback onTap;
  final bool isActive;
  final bool uppercase;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final fg = isActive ? AppColors.cream : AppColors.textPrimary;
    return Semantics(
      button: true,
      selected: isActive,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: isActive ? AppColors.brandBurgundy : AppColors.bgWhite,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                border: Border.all(
                  color: isActive ? AppColors.brandBurgundy : AppColors.border,
                  width: 0.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    uppercase ? label.toUpperCase() : label,
                    style: uppercase
                        ? AppTypography.uiMicro.copyWith(
                            color: fg,
                            letterSpacing: 1.2,
                          )
                        : AppTypography.uiLabel.copyWith(color: fg),
                  ),
                  if (trailingIcon != null) ...[
                    const SizedBox(width: AppSpacing.xxs),
                    Icon(trailingIcon, size: 14, color: fg),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
