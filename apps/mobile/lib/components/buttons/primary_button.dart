import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/motion.dart';
import '../../core/constants/radii.dart';
import '../../core/constants/shadows.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../../core/utils/app_haptics.dart';
import '../../core/utils/motion_preferences.dart';

/// Primary call-to-action: solid maroon, ivory label.
///
/// States
/// - enabled:  maroon fill, ivory label, light haptic tick on tap.
/// - pressed:  deeper maroon, 0.98 scale.
/// - disabled: same shape at 40% opacity, no shadow, not tappable. It never
///   looks like the enabled button.
/// - loading:  spinner + the label (never a blank button); not tappable.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isLoading = false,
    this.isDisabled = false,
    this.isFullWidth = false,
    this.iconLeft,
    this.iconRight,
    this.haptic = true,
  });

  final String label;
  final VoidCallback? onTap;
  final bool isLoading;
  final bool isDisabled;
  final bool isFullWidth;
  final IconData? iconLeft;
  final IconData? iconRight;

  /// Emit [AppHaptics.primaryTick] on tap.
  final bool haptic;

  bool get _enabled => !isDisabled && !isLoading && onTap != null;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.cream),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ] else if (iconLeft != null) ...[
          Icon(iconLeft, size: 18, color: AppColors.cream),
          const SizedBox(width: AppSpacing.xs),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.buttonLabel.copyWith(color: AppColors.cream),
          ),
        ),
        if (!isLoading && iconRight != null) ...[
          const SizedBox(width: AppSpacing.xs),
          Icon(iconRight, size: 18, color: AppColors.cream),
        ],
      ],
    );

    final button = AppButtonBody(
      onTap: _enabled
          ? () {
              if (haptic) AppHaptics.primaryTick();
              onTap!();
            }
          : null,
      // Loading keeps full colour (it is an active state); disabled dims.
      dimmed: isDisabled && !isLoading,
      busy: isLoading,
      semanticLabel: label,
      background: AppColors.brandBurgundy,
      pressedBackground: AppColors.burgundyDeep,
      child: content,
    );

    return isFullWidth
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}

/// Shared button scaffold (shape, press animation, disabled dimming).
class AppButtonBody extends StatefulWidget {
  const AppButtonBody({
    super.key,
    required this.onTap,
    required this.child,
    required this.background,
    required this.pressedBackground,
    required this.semanticLabel,
    this.dimmed = false,
    this.busy = false,
    this.border,
    this.height = AppSpacing.buttonHeight,
    this.elevated = true,
  });

  final VoidCallback? onTap;
  final Widget child;
  final Color background;
  final Color pressedBackground;
  final String semanticLabel;
  final bool dimmed;
  final bool busy;
  final BoxBorder? border;
  final double height;
  final bool elevated;

  @override
  State<AppButtonBody> createState() => _AppButtonBodyState();
}

class _AppButtonBodyState extends State<AppButtonBody> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null) return;
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null;
    final animate = premiumMotionEnabled(context);
    final bg = _pressed ? widget.pressedBackground : widget.background;

    return Semantics(
      button: true,
      enabled: interactive,
      label: widget.busy ? '${widget.semanticLabel}, in progress' : null,
      child: AnimatedOpacity(
        duration: AppMotion.buttonStateChange,
        curve: AppMotion.standard,
        opacity: widget.dimmed ? 0.4 : 1,
        child: AnimatedScale(
          scale: _pressed && animate ? 0.98 : 1,
          duration: AppMotion.buttonPress,
          curve: AppMotion.press,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: AppMotion.buttonStateChange,
              curve: AppMotion.standard,
              // Min height so the label can grow with large text settings.
              constraints: BoxConstraints(minHeight: widget.height),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(AppRadius.button),
                border: widget.border,
                boxShadow: interactive && widget.elevated && !widget.dimmed
                    ? const [AppShadows.button]
                    : null,
              ),
              // heightFactor 1: never stretch to a tall parent; width still
              // fills like the previous centred layout.
              child: Align(heightFactor: 1, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}
