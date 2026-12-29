import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/motion.dart';
import '../../core/constants/radii.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../../core/utils/app_haptics.dart';
import '../../core/utils/motion_preferences.dart';

/// Six rounded-square OTP boxes that show the actual digits (not masked).
///
/// One real [TextField] sits invisibly over the boxes, so:
/// - tapping any box focuses input; long-press offers Paste, and a pasted
///   6-digit code fills all boxes from box 1;
/// - iOS keyboard / Android autofill / web `autocomplete="one-time-code"`
///   suggestions work through [AutofillHints.oneTimeCode];
/// - a code set programmatically via [value] (SMS reader) is shown at once.
///
/// [errorTick] increments on every rejected code: the row shakes once.
class OtpBoxField extends StatefulWidget {
  const OtpBoxField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.focusNode,
    this.length = 6,
    this.onCompleted,
    this.hasError = false,
    this.errorTick = 0,
    this.enabled = true,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final FocusNode focusNode;
  final int length;
  final ValueChanged<String>? onCompleted;
  final bool hasError;
  final int errorTick;
  final bool enabled;

  @override
  State<OtpBoxField> createState() => _OtpBoxFieldState();
}

class _OtpBoxFieldState extends State<OtpBoxField>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _controller;
  late final AnimationController _shake;
  late final Animation<double> _shakeOffset;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    widget.focusNode.addListener(_onFocus);
    _shake = AnimationController(vsync: this, duration: AppMotion.errorShake);
    _shakeOffset = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -10), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -10, end: 10), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 10, end: -6), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -6, end: 0), weight: 1),
    ]).animate(CurvedAnimation(parent: _shake, curve: AppMotion.decelerate));
  }

  void _onFocus() => setState(() {});

  @override
  void didUpdateWidget(covariant OtpBoxField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
    if (widget.errorTick != oldWidget.errorTick) {
      AppHaptics.error();
      if (premiumMotionEnabled(context)) _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocus);
    _controller.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _handleChanged(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final clipped = digits.length > widget.length
        ? digits.substring(digits.length - widget.length)
        : digits;
    if (clipped != _controller.text) {
      _controller.value = TextEditingValue(
        text: clipped,
        selection: TextSelection.collapsed(offset: clipped.length),
      );
    }
    widget.onChanged(clipped);
    if (clipped.length == widget.length) {
      widget.onCompleted?.call(clipped);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.xs;
        final boxWidth =
            ((constraints.maxWidth - gap * (widget.length - 1)) / widget.length)
                .clamp(40.0, 56.0);
        final boxHeight = boxWidth * 1.15;
        final focused = widget.focusNode.hasFocus;

        return AnimatedBuilder(
          animation: _shakeOffset,
          builder: (context, child) => Transform.translate(
            offset: Offset(_shakeOffset.value, 0),
            child: child,
          ),
          child: SizedBox(
            height: boxHeight,
            child: Stack(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < widget.length; i++) ...[
                      if (i > 0) const SizedBox(width: gap),
                      _OtpBox(
                        width: boxWidth,
                        height: boxHeight,
                        digit: i < widget.value.length ? widget.value[i] : null,
                        active:
                            focused &&
                            (i == widget.value.length ||
                                (i == widget.length - 1 &&
                                    widget.value.length == widget.length)),
                        hasError: widget.hasError,
                      ),
                    ],
                  ],
                ),
                // Invisible input on top of the boxes (tap/paste target).
                Positioned.fill(
                  child: Semantics(
                    label: 'One-time code, ${widget.length} digits',
                    textField: true,
                    child: Opacity(
                      opacity: 0.011,
                      child: TextField(
                        controller: _controller,
                        focusNode: widget.focusNode,
                        enabled: widget.enabled,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(),
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        enableSuggestions: false,
                        autocorrect: false,
                        showCursor: false,
                        enableInteractiveSelection: true,
                        maxLength: widget.length + 4,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          counterText: '',
                          contentPadding: EdgeInsets.zero,
                        ),
                        style: const TextStyle(
                          fontSize: 1,
                          color: Colors.transparent,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: _handleChanged,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OtpBox extends StatelessWidget {
  const _OtpBox({
    required this.width,
    required this.height,
    required this.digit,
    required this.active,
    required this.hasError,
  });

  final double width;
  final double height;
  final String? digit;
  final bool active;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final Color borderColor;
    final double borderWidth;
    if (hasError) {
      borderColor = AppColors.error;
      borderWidth = 1.5;
    } else if (active) {
      borderColor = AppColors.gold;
      borderWidth = 2;
    } else if (digit != null) {
      borderColor = AppColors.textPrimary.withValues(alpha: 0.5);
      borderWidth = 1;
    } else {
      borderColor = AppColors.controlBorder;
      borderWidth = 1;
    }

    return AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.standard,
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: hasError ? AppColors.errorSurface : AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: digit != null
          ? Text(
              digit!,
              style: AppTypography.priceLG.copyWith(
                fontSize: 24,
                color: hasError ? AppColors.error : AppColors.textPrimary,
              ),
            )
          : active
          ? Container(width: 2, height: 24, color: AppColors.brandBurgundy)
          : null,
    );
  }
}
