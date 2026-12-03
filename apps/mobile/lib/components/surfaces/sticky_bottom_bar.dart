import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/spacing.dart';

/// Bottom-pinned action bar that always sits ABOVE the system navigation
/// (Android 3-button bar, gesture pill, iOS home indicator).
///
/// It pads by the larger of the view padding and the view insets' bottom
/// safe area so buttons are never drawn behind the Android nav bar, on
/// 360dp devices with 3-button navigation included. Use it for every sticky
/// CTA ("Checkout", "Pay", "Save address", …).
class StickyBottomBar extends StatelessWidget {
  const StickyBottomBar({super.key, required this.child, this.top});

  final Widget child;

  /// Optional content above the main row (e.g. a disabled-reason line).
  final Widget? top;

  /// Bottom inset that sticky bars add; exposed so scroll views can reserve
  /// matching space beneath their last item.
  static double bottomInsetOf(BuildContext context) {
    final media = MediaQuery.of(context);
    return media.viewPadding.bottom > media.padding.bottom
        ? media.viewPadding.bottom
        : media.padding.bottom;
  }

  @override
  Widget build(BuildContext context) {
    final bottom = bottomInsetOf(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.bgWhite,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0F1F1A17),
            blurRadius: 12,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.sm + bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (top != null) ...[top!, const SizedBox(height: AppSpacing.xs)],
            child,
          ],
        ),
      ),
    );
  }
}
