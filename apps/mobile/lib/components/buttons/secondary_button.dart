import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import 'primary_button.dart';

/// Secondary (outlined) button: 1px maroon outline, maroon label.
///
/// Same state model as [PrimaryButton]: disabled dims to 40%, loading shows a
/// spinner next to the label.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isLoading = false,
    this.isDisabled = false,
    this.isFullWidth = false,
    this.iconLeft,
  });

  final String label;
  final VoidCallback? onTap;
  final bool isLoading;
  final bool isDisabled;
  final bool isFullWidth;
  final IconData? iconLeft;

  bool get _enabled => !isDisabled && !isLoading && onTap != null;

  @override
  Widget build(BuildContext context) {
    final button = AppButtonBody(
      onTap: _enabled ? onTap : null,
      dimmed: isDisabled && !isLoading,
      busy: isLoading,
      semanticLabel: label,
      background: Colors.transparent,
      pressedBackground: AppColors.pearl,
      elevated: false,
      height: 48,
      border: Border.all(color: AppColors.brandBurgundy),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLoading) ...[
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.brandBurgundy,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
          ] else if (iconLeft != null) ...[
            Icon(iconLeft, size: 18, color: AppColors.brandBurgundy),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.buttonLabel.copyWith(
                color: AppColors.brandBurgundy,
              ),
            ),
          ),
        ],
      ),
    );

    return isFullWidth
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}
