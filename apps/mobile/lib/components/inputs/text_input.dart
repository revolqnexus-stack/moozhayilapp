import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/radii.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../icons/app_icons.dart';

/// Input variant: boxed (default) or underline (legacy single-field screens).
enum InputVariant { boxed, underline }

/// Shared field chrome so every input in the app looks the same:
/// - 1px visible border, 1.5px gold border on focus, red on error
/// - white fill, 52px tall
/// - placeholder lighter than the value and prefixed with "e.g." when it is an
///   example value (never looks like a pre-filled value)
abstract final class AppInputStyle {
  static String hint(String placeholder, {required bool isExample}) {
    if (!isExample || placeholder.isEmpty) return placeholder;
    if (placeholder.toLowerCase().startsWith('e.g.')) return placeholder;
    return 'e.g. $placeholder';
  }

  static TextStyle get valueStyle =>
      AppTypography.uiBodyLG.copyWith(color: AppColors.textPrimary);

  static TextStyle get hintStyle =>
      AppTypography.uiBodyLG.copyWith(color: AppColors.disabledText);

  static OutlineInputBorder _border(Color color, double width) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
        borderSide: BorderSide(color: color, width: width),
      );

  static InputDecoration decoration({
    required String hintText,
    bool hasError = false,
    Widget? prefix,
    Widget? suffix,
    bool enabled = true,
  }) {
    final idle = hasError ? AppColors.error : AppColors.controlBorder;
    return InputDecoration(
      hintText: hintText,
      hintStyle: hintStyle,
      filled: true,
      fillColor: enabled ? AppColors.bgWhite : AppColors.pearl,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 15,
      ),
      prefixIcon: prefix,
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      suffixIcon: suffix,
      suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      border: _border(idle, 1),
      enabledBorder: _border(idle, 1),
      disabledBorder: _border(AppColors.border, 1),
      focusedBorder: _border(hasError ? AppColors.error : AppColors.gold, 1.5),
      errorBorder: _border(AppColors.error, 1),
      focusedErrorBorder: _border(AppColors.error, 1.5),
      counterText: '',
      // Errors are rendered by the field widget (below, red) so Material's
      // own error line is suppressed.
      errorStyle: const TextStyle(height: 0, fontSize: 0),
    );
  }

  static Widget label(String text, {bool optional = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text.rich(
        TextSpan(
          text: text,
          children: [
            if (optional)
              TextSpan(
                text: ' (optional)',
                style: AppTypography.uiCaption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        style: AppTypography.uiLabel.copyWith(color: AppColors.textPrimary),
      ),
    );
  }

  static Widget error(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(AppIcons.alertCircle, size: 14, color: AppColors.error),
          ),
          const SizedBox(width: AppSpacing.xxs),
          Expanded(
            child: Text(
              text,
              style: AppTypography.uiCaption.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  static Widget helper(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Text(
        text,
        style: AppTypography.uiCaption.copyWith(color: AppColors.textSecondary),
      ),
    );
  }
}

/// Styled text input field (label above, error below).
class AppTextInput extends StatefulWidget {
  const AppTextInput({
    super.key,
    required this.placeholder,
    required this.value,
    required this.onChanged,
    this.label,
    this.optional = false,
    this.onSubmit,
    this.errorText,
    this.helperText,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.maxLength,
    this.variant = InputVariant.boxed,
    this.autofocus = false,
    this.textInputAction,
    this.controller,
    this.focusNode,
    this.inputFormatters,
    this.placeholderIsExample = true,
    this.prefix,
    this.suffix,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.enabled = true,
    this.readOnly = false,
    this.onTap,
  });

  final String placeholder;
  final String value;
  final ValueChanged<String> onChanged;
  final String? label;
  final bool optional;
  final ValueChanged<String>? onSubmit;
  final String? errorText;
  final String? helperText;
  final bool isPassword;
  final TextInputType keyboardType;
  final int? maxLength;
  final InputVariant variant;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? inputFormatters;

  /// When true (default) the placeholder is shown as "e.g. …".
  /// Set false for instructional placeholders ("Enter mobile number").
  final bool placeholderIsExample;
  final Widget? prefix;
  final Widget? suffix;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final bool enabled;
  final bool readOnly;
  final VoidCallback? onTap;

  @override
  State<AppTextInput> createState() => _AppTextInputState();
}

class _AppTextInputState extends State<AppTextInput> {
  TextEditingController? _ownedController;

  TextEditingController get _controller =>
      widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _ownedController = TextEditingController(text: widget.value);
    }
  }

  @override
  void didUpdateWidget(covariant AppTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the visible text in sync when the parent resets the value.
    if (widget.controller == null &&
        widget.value != oldWidget.value &&
        widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null)
          AppInputStyle.label(widget.label!, optional: widget.optional),
        TextField(
          controller: _controller,
          focusNode: widget.focusNode,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmit,
          onTap: widget.onTap,
          obscureText: widget.isPassword,
          keyboardType: widget.keyboardType,
          maxLength: widget.maxLength,
          autofocus: widget.autofocus,
          textInputAction: widget.textInputAction,
          inputFormatters: widget.inputFormatters,
          autofillHints: widget.autofillHints,
          textCapitalization: widget.textCapitalization,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          cursorColor: AppColors.brandBurgundy,
          style: AppInputStyle.valueStyle,
          decoration: AppInputStyle.decoration(
            hintText: AppInputStyle.hint(
              widget.placeholder,
              isExample: widget.placeholderIsExample,
            ),
            hasError: hasError,
            prefix: widget.prefix,
            suffix: widget.suffix,
            enabled: widget.enabled,
          ),
        ),
        if (hasError)
          AppInputStyle.error(widget.errorText!)
        else if (widget.helperText != null)
          AppInputStyle.helper(widget.helperText!),
      ],
    );
  }
}
