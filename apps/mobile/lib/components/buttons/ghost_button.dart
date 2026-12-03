import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';

/// Ghost (text-only) button for tertiary actions: maroon label, no underline,
/// no letter-spacing. Disabled dims to 40%.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isDisabled = false,
    this.showArrow = false,
    this.icon,
    this.color = AppColors.brandBurgundy,
  });

  final String label;
  final VoidCallback? onTap;
  final bool isDisabled;
  final bool showArrow;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final displayLabel = showArrow ? '$label →' : label;

    return Semantics(
      button: true,
      enabled: !isDisabled,
      child: Opacity(
        opacity: isDisabled ? 0.4 : 1,
        child: TextButton(
          onPressed: isDisabled ? null : onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            foregroundColor: color,
            disabledForegroundColor: color,
            overlayColor: AppColors.pearl,
            minimumSize: const Size(44, 44),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: color),
                const SizedBox(width: AppSpacing.xxs + 2),
              ],
              Text(
                displayLabel,
                style: AppTypography.buttonLabelSM.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
