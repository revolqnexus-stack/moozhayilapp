import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';

/// Editorial section header: a small uppercase eyebrow above a large serif
/// title, with an optional trailing text action (e.g. "View all").
///
/// Used to give catalog sections the calm, magazine-style hierarchy described
/// in the design philosophy (large type, generous spacing, restraint).
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? eyebrow;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: AppTypography.uiMicro.copyWith(
                    color: AppColors.goldText,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              Text(title, style: AppTypography.headingLG),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          SectionActionLink(label: actionLabel!, onTap: onAction!),
      ],
    );
  }
}

/// Trailing text action for section headers ("View all", "See all").
///
/// 12px Inter Medium with a 48dp minimum hit area.
class SectionActionLink extends StatelessWidget {
  const SectionActionLink({
    super.key,
    required this.label,
    required this.onTap,
    this.color = AppColors.textPrimary,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.xs),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.only(left: AppSpacing.sm),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: AppTypography.uiLabel.copyWith(
                  color: color,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.4,
                  decoration: TextDecoration.underline,
                  decorationColor: color.withValues(alpha: 0.4),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
