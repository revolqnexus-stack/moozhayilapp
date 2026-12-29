import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../components/buttons/ghost_button.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/icons/app_icons.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/legal_urls.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';

/// Opens the scheme terms in the in-app browser; tells the customer if it
/// could not open.
Future<void> openSchemeTerms(BuildContext context) async {
  var ok = false;
  try {
    ok = await launchUrl(
      Uri.parse(LegalUrls.terms),
      mode: LaunchMode.inAppBrowserView,
    );
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) {
    showPremiumSnackBar(
      context,
      'Could not open the terms. Please try again.',
      haptic: false,
    );
  }
}

/// "Read the {Scheme} terms" link button.
class SchemeTermsLink extends StatelessWidget {
  const SchemeTermsLink({super.key, required this.schemeName});

  final String schemeName;

  @override
  Widget build(BuildContext context) {
    return GhostButton(
      label: 'Read the $schemeName terms',
      icon: AppIcons.fileText,
      onTap: () => openSchemeTerms(context),
    );
  }
}

/// Required "I agree to the {Scheme} terms" checkbox, with a link to read them.
class SchemeTermsConsent extends StatelessWidget {
  const SchemeTermsConsent({
    super.key,
    required this.schemeName,
    required this.value,
    required this.onChanged,
    this.showError = false,
  });

  final String schemeName;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// Shows a hint when the customer tries to continue without agreeing.
  final bool showError;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MergeSemantics(
          child: InkWell(
            onTap: () => onChanged(!value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Checkbox(
                    value: value,
                    activeColor: AppColors.brandBurgundy,
                    onChanged: (checked) => onChanged(checked ?? false),
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Expanded(
                    child: Text(
                      'I agree to the $schemeName terms',
                      style: AppTypography.uiBodySM.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: SchemeTermsLink(schemeName: schemeName),
        ),
        if (showError && !value)
          Text(
            'Please agree to the terms to continue.',
            style: AppTypography.uiBodySM.copyWith(color: AppColors.error),
          ),
      ],
    );
  }
}
