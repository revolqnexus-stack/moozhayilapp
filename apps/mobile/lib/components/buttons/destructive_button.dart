import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/typography.dart';
import 'primary_button.dart';

/// Destructive (outlined) button — 1px red outline, red label.
class DestructiveButton extends StatelessWidget {
  const DestructiveButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return AppButtonBody(
      onTap: isLoading ? null : onTap,
      busy: isLoading,
      semanticLabel: label,
      background: Colors.transparent,
      pressedBackground: AppColors.errorSurface,
      elevated: false,
      height: 48,
      border: Border.all(color: AppColors.error),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLoading) ...[
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.error),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Text(
            label,
            style: AppTypography.buttonLabel.copyWith(color: AppColors.error),
          ),
        ],
      ),
    );
  }
}
