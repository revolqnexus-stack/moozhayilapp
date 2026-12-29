import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../buttons/secondary_button.dart';
import '../icons/app_icons.dart';

/// Error state with an explicit Retry action.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    this.headline = 'Something went wrong',
    this.body,
    this.onRetry,
    this.retryLabel = 'Retry',
  });

  final String headline;
  final String? body;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.errorSurface,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              AppIcons.alertCircle,
              size: 24,
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            headline,
            style: AppTypography.headingSM,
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
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.lg),
            SecondaryButton(
              label: retryLabel,
              iconLeft: AppIcons.refresh,
              onTap: onRetry,
            ),
          ],
        ],
      ),
    );
  }
}
