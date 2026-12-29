import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/radii.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../icons/app_icons.dart';
import '../../core/utils/phone_utils.dart';
import 'text_input.dart';

/// Formats digits as "98765 43210" while typing; max 10 digits.
class IndianMobileInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    // Pasted "+91 98765 43210" or "919876543210" → keep the last 10 digits.
    if (digits.length > 10 && digits.startsWith('91')) {
      digits = digits.substring(digits.length - 10);
    }
    if (digits.length > 10) digits = digits.substring(0, 10);
    final formatted = groupIndianMobile(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Fixed "+91" chip prefix + 10-digit numeric keypad (not the phone pad
/// with * and #) + telephone autofill + live "98765 43210" formatting.
///
/// [onChanged] receives digits only.
class IndianPhoneField extends StatefulWidget {
  const IndianPhoneField({
    super.key,
    required this.initialDigits,
    required this.onChanged,
    this.label = 'Mobile number',
    this.placeholder = 'Enter mobile number',
    this.autofocus = false,
    this.onSubmitted,
    this.errorText,
    this.helperText,
    this.textInputAction = TextInputAction.done,
  });

  final String initialDigits;
  final ValueChanged<String> onChanged;
  final String? label;
  final String placeholder;
  final bool autofocus;
  final VoidCallback? onSubmitted;

  /// Overrides the built-in live validation message.
  final String? errorText;
  final String? helperText;
  final TextInputAction textInputAction;

  @override
  State<IndianPhoneField> createState() => _IndianPhoneFieldState();
}

class _IndianPhoneFieldState extends State<IndianPhoneField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: groupIndianMobile(widget.initialDigits),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _digits => _controller.text.replaceAll(RegExp(r'\D'), '');

  @override
  Widget build(BuildContext context) {
    final liveError = widget.errorText ?? indianMobileError(_digits);
    final hasError = liveError != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) AppInputStyle.label(widget.label!),
        TextField(
          controller: _controller,
          autofocus: widget.autofocus,
          // Numeric keypad (inputmode="numeric" on web), not TextInputType.phone.
          keyboardType: const TextInputType.numberWithOptions(),
          textInputAction: widget.textInputAction,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          inputFormatters: [IndianMobileInputFormatter()],
          cursorColor: AppColors.brandBurgundy,
          style: AppInputStyle.valueStyle.copyWith(
            letterSpacing: 0.6,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          onChanged: (_) {
            setState(() {});
            widget.onChanged(_digits);
          },
          onSubmitted: (_) => widget.onSubmitted?.call(),
          decoration: AppInputStyle.decoration(
            hintText: widget.placeholder,
            hasError: hasError,
            prefix: const _CountryChip(),
            suffix: isValidIndianMobileDigits(_digits)
                ? const Icon(
                    AppIcons.checkCircle,
                    size: 20,
                    color: AppColors.success,
                  )
                : null,
          ),
        ),
        if (hasError)
          AppInputStyle.error(liveError)
        else if (widget.helperText != null)
          AppInputStyle.helper(widget.helperText!),
      ],
    );
  }
}

class _CountryChip extends StatelessWidget {
  const _CountryChip();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.xs, right: AppSpacing.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: AppColors.pearl,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          '+91',
          style: AppTypography.uiBodyLG.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
