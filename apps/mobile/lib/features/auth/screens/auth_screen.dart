import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../components/brand/brand_monogram.dart';
import '../../../components/buttons/primary_button.dart';
import '../../../components/editorial/monogram_pattern.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/inputs/phone_field.dart';
import '../../../core/config/staging_config.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/legal_urls.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/api_warmup.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../../core/utils/phone_utils.dart';
import '../providers/auth_provider.dart';

/// Sign-in: brand panel (logo on a maroon monogram pattern) + mobile number.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.from});

  final String? from;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()..onTap = () => _open(LegalUrls.terms);
    _privacyTap = TapGestureRecognizer()
      ..onTap = () => _open(LegalUrls.privacy);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(warmProductionApi());
    });
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  Future<void> _open(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final state = auth.value ?? const AuthState();
    final phoneReady = isValidIndianMobileDigits(state.phone);
    final sendingOtp = state.otpSendInProgress;
    final sendOtpError = state.sendOtpError;
    final media = MediaQuery.of(context);
    final keyboardOpen = media.viewInsets.bottom > 0;

    return Scaffold(
      backgroundColor: AppColors.paper,
      resizeToAvoidBottomInset: true,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BrandPanel(
              compact: keyboardOpen,
              topInset: media.padding.top,
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg + media.padding.bottom,
              ),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sign in', style: AppTypography.headingXL),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Enter your mobile number. We\u2019ll text you a 6-digit code.',
                      style: AppTypography.uiBodyMD,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    IndianPhoneField(
                      initialDigits: state.phone,
                      autofocus: !keyboardOpen,
                      onChanged: ref
                          .read(authControllerProvider.notifier)
                          .setPhone,
                      onSubmitted: phoneReady ? () => _sendOtp(context) : null,
                    ),
                    if (stagingOtpHint.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        stagingOtpHint,
                        style: AppTypography.uiCaption.copyWith(
                          color: AppColors.goldText,
                        ),
                      ),
                    ],
                    if (sendOtpError != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      ErrorState(
                        headline: _sendErrorHeadline(sendOtpError),
                        body: CustomerErrorCopy.message(sendOtpError),
                        onRetry: () => _sendOtp(context),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    PrimaryButton(
                      label: sendingOtp ? 'Sending code' : 'Send OTP',
                      isFullWidth: true,
                      isLoading: sendingOtp,
                      isDisabled: !phoneReady,
                      onTap: () => _sendOtp(context),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text.rich(
                      TextSpan(
                        text: 'By continuing you agree to our ',
                        children: [
                          TextSpan(
                            text: 'Terms',
                            style: const TextStyle(
                              color: AppColors.brandBurgundy,
                              fontWeight: FontWeight.w500,
                            ),
                            recognizer: _termsTap,
                          ),
                          const TextSpan(text: ' & '),
                          TextSpan(
                            text: 'Privacy Policy',
                            style: const TextStyle(
                              color: AppColors.brandBurgundy,
                              fontWeight: FontWeight.w500,
                            ),
                            recognizer: _privacyTap,
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: AppTypography.uiCaption,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _sendOtp(BuildContext context) {
    final before = ref.read(authControllerProvider).value ?? const AuthState();
    if (before.otpSendInProgress) return;
    if (!isValidIndianMobileDigits(before.phone)) return;

    TextInput.finishAutofillContext();

    // Fire the request without blocking: the OTP screen shows "Sending…" and
    // switches to "Code sent to …" when the request completes.
    unawaited(ref.read(authControllerProvider.notifier).sendOtp());

    context.go(
      Uri(
        path: AppRoutes.authOtp,
        queryParameters: widget.from == null ? null : {'from': widget.from},
      ).toString(),
    );
  }

  String _sendErrorHeadline(Object? error) {
    if (error is ApiException && error.code == 'PROVIDER_UNAVAILABLE') {
      return 'We couldn\u2019t send a code';
    }
    if (error is ApiException && error.code == 'RATE_LIMITED') {
      return 'Too many attempts';
    }
    return 'We could not send the OTP';
  }
}

/// Maroon brand panel: subtle monogram pattern, the Moozhayil logo, and a
/// brand line. Collapses while the keyboard is open so the field stays in view
/// on 360dp screens.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel({required this.compact, required this.topInset});

  final bool compact;
  final double topInset;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      height: topInset + (compact ? 120 : 300),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.brandBurgundy, AppColors.burgundyDark],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const MonogramPattern(opacity: 0.06),
          Padding(
            padding: EdgeInsets.only(top: topInset),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  width: compact ? 56 : 104,
                  height: compact ? 56 : 104,
                  padding: EdgeInsets.all(compact ? 8 : 14),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.goldLight, width: 1.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const BrandMonogram.hero(height: 80),
                ),
                if (!compact) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'MOOZHAYIL',
                    style: AppTypography.brandWordmark.copyWith(
                      color: AppColors.cream,
                      fontSize: 24,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'GOLD & DIAMONDS \u00b7 PALA, KERALA',
                    style: AppTypography.uiMicro.copyWith(
                      color: AppColors.goldLight,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'BIS-hallmarked 22K jewellery, since 1969',
                    style: AppTypography.uiBodySM.copyWith(
                      color: AppColors.cream.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
