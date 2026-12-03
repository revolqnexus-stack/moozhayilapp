import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../buttons/primary_button.dart';

/// Empty state: soft illustration disc, serif headline, body, optional CTA.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.headline,
    this.icon,
    this.body,
    this.ctaLabel,
    this.onCtaTap,
    this.illustration,
  });

  final IconData? icon;
  final String headline;
  final String? body;
  final String? ctaLabel;
  final VoidCallback? onCtaTap;

  /// Custom illustration; replaces the icon disc when provided.
  final Widget? illustration;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xxl,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (illustration != null) ...[
            illustration!,
            const SizedBox(height: AppSpacing.lg),
          ] else if (icon != null) ...[
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.pearl,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderGold),
              ),
              child: Icon(icon, size: 28, color: AppColors.goldText),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            headline,
            style: AppTypography.headingMD,
            textAlign: TextAlign.center,
          ),
          if (body != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              body!,
              style: AppTypography.uiBodyMD,
              textAlign: TextAlign.center,
            ),
          ],
          if (ctaLabel != null && onCtaTap != null) ...[
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(label: ctaLabel!, onTap: onCtaTap),
          ],
        ],
      ),
    );
  }
}
