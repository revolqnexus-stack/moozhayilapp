import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/colors.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';

/// A [FormField]-backed text input so it participates in [Form] validation.
///
/// Mirrors [AppTextInput]'s boxed styling while accepting an external
/// [TextEditingController] (the owning screen reads the controller's text
/// directly on submit). The [validator] runs through [Form.validate].
class InputField extends FormField<String> {
  InputField({
    super.key,
    required TextEditingController controller,
    required String placeholder,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    FormFieldValidator<String>? validator,
    bool autofocus = false,
    TextInputAction? textInputAction,
    List<TextInputFormatter>? inputFormatters,
  }) : super(
          validator: validator,
          initialValue: controller.text,
          autovalidateMode: AutovalidateMode.disabled,
          builder: (field) {
            final hasError = field.hasError;
            final borderColor = hasError
                ? AppColors.blushClay
                : AppColors.border;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  onChanged: (value) => field.didChange(value),
                  keyboardType: keyboardType,
                  textCapitalization: textCapitalization,
                  autofocus: autofocus,
                  textInputAction: textInputAction,
                  inputFormatters: inputFormatters,
                  style: AppTypography.uiBodyMD.copyWith(color: AppColors.obsidian),
                  decoration: InputDecoration(
                    hintText: placeholder,
                    hintStyle:
                        AppTypography.uiBodyMD.copyWith(color: AppColors.slateMist),
                    filled: true,
                    fillColor: AppColors.warmIvory.withValues(alpha: 0.5),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.md,
                    ),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: borderColor),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: borderColor),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: AppColors.textPrimary),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: AppColors.blushClay),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: AppColors.blushClay),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    errorText: field.errorText,
                    errorStyle: AppTypography.uiCaption.copyWith(
                      color: AppColors.blushClay,
                    ),
                    errorMaxLines: 2,
                  ),
                ),
                if (hasError) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    field.errorText!,
                    style:
                        AppTypography.uiCaption.copyWith(color: AppColors.blushClay),
                  ),
                ],
              ],
            );
          },
        );
}
