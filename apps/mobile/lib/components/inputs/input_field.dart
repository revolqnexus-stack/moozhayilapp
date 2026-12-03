import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/colors.dart';
import 'text_input.dart';

/// A [FormField]-backed text input so it participates in [Form] validation.
///
/// Same chrome as [AppTextInput] (label above, 1px border, gold focus, red
/// error below). The [validator] runs through [Form.validate] and, once the
/// user has interacted, on every change.
class InputField extends FormField<String> {
  InputField({
    super.key,
    required TextEditingController controller,
    required String placeholder,
    String? label,
    bool optional = false,
    bool placeholderIsExample = true,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    super.validator,
    bool autofocus = false,
    TextInputAction? textInputAction,
    List<TextInputFormatter>? inputFormatters,
    Iterable<String>? autofillHints,
    Widget? prefix,
    Widget? suffix,
    int? maxLength,
    ValueChanged<String>? onChanged,
    super.autovalidateMode = AutovalidateMode.onUserInteraction,
  }) : super(
         initialValue: controller.text,
         builder: (field) {
           final hasError = field.hasError;
           return Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             mainAxisSize: MainAxisSize.min,
             children: [
               if (label != null)
                 AppInputStyle.label(label, optional: optional),
               TextField(
                 controller: controller,
                 onChanged: (value) {
                   field.didChange(value);
                   onChanged?.call(value);
                 },
                 keyboardType: keyboardType,
                 textCapitalization: textCapitalization,
                 autofocus: autofocus,
                 textInputAction: textInputAction,
                 inputFormatters: inputFormatters,
                 autofillHints: autofillHints,
                 maxLength: maxLength,
                 cursorColor: AppColors.brandBurgundy,
                 style: AppInputStyle.valueStyle,
                 decoration: AppInputStyle.decoration(
                   hintText: AppInputStyle.hint(
                     placeholder,
                     isExample: placeholderIsExample,
                   ),
                   hasError: hasError,
                   prefix: prefix,
                   suffix: suffix,
                 ),
               ),
               if (hasError) AppInputStyle.error(field.errorText!),
             ],
           );
         },
       );
}
