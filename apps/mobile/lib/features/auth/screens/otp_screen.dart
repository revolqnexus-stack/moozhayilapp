import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/ghost_button.dart';
import '../../../components/buttons/primary_button.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/inputs/otp_box_field.dart';
import '../../../core/config/staging_config.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/motion.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/platform/sms_otp_reader.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../../core/utils/phone_utils.dart';
import '../../vault/providers/vault_provider.dart';
import '../providers/auth_provider.dart';

/// OTP verification.
///
/// Status line is a single state: "Sending code to …" → "Code sent to …"
/// (full number + Edit). Six boxes show the digits; the 6th digit submits.
/// Android reads the SMS through the User Consent sheet; web uses WebOTP;
/// iOS offers the code above the keyboard. Resend appears only after the
/// 30-second countdown.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, this.from});

  final String? from;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const _minResendSeconds = 30;

  final _focusNode = FocusNode();
  Timer? _resendTimer;
  int _resendSeconds = 0;
  String? _countdownForSessionId;
  int _errorTick = 0;
  String? _verifyErrorText;
  bool _resent = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final challenge = ref.read(authControllerProvider).value?.otpChallenge;
      if (challenge != null) {
        _startResendCountdown(
          challenge.otpSessionId,
          challenge.resendAllowedAfterSeconds,
        );
      }
      _listenForSms();
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _focusNode.dispose();
    unawaited(SmsOtpReader.stop());
    super.dispose();
  }

  Future<void> _listenForSms() async {
    final code = await SmsOtpReader.listen();
    if (!mounted || code == null) return;
    ref.read(authControllerProvider.notifier).setOtp(code);
    setState(() => _verifyErrorText = null);
    await _verify();
  }

  void _startResendCountdown(String sessionId, int seconds) {
    _resendTimer?.cancel();
    _countdownForSessionId = sessionId;
    final total = seconds < _minResendSeconds ? _minResendSeconds : seconds;
    setState(() => _resendSeconds = total);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _resendSeconds -= 1;
        if (_resendSeconds <= 0) {
          _resendSeconds = 0;
          timer.cancel();
        }
      });
    });
  }

  String get _countdownLabel {
    final m = _resendSeconds ~/ 60;
    final s = (_resendSeconds % 60).toString().padLeft(2, '0');
    return 'Resend code in $m:$s';
  }

  void _editNumber() {
    unawaited(SmsOtpReader.stop());
    context.go(
      Uri(
        path: AppRoutes.auth,
        queryParameters: widget.from == null ? null : {'from': widget.from},
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Restart the cooldown whenever a *new* challenge arrives (first send or
    // a resend).
    ref.listen(authControllerProvider, (previous, next) {
      final challenge = next.value?.otpChallenge;
      if (challenge != null &&
          challenge.otpSessionId != _countdownForSessionId) {
        _startResendCountdown(
          challenge.otpSessionId,
          challenge.resendAllowedAfterSeconds,
        );
      }
    });

    final state = ref.watch(authControllerProvider).value ?? const AuthState();
    final phoneLabel = displayIndianPhone(state.phone);
    final isSending = state.otpSendInProgress;
    final codeSent = state.otpChallenge != null && !isSending;
    final isVerifying = state.otpVerifyInProgress;
    final sendError = state.sendOtpError;
    final hasVerifyError = _verifyErrorText != null;

    // This screen is opened with go(), so there is nothing to pop: system back
    // would exit the app. Route it to "edit number" like the back arrow.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _editNumber();
      },
      child: Scaffold(
        backgroundColor: AppColors.paper,
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          backgroundColor: AppColors.paper,
          elevation: 0,
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(AppIcons.back, color: AppColors.textPrimary),
            onPressed: _editNumber,
          ),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Verify your number', style: AppTypography.headingXL),
                const SizedBox(height: AppSpacing.sm),
                AnimatedSwitcher(
                  duration: AppMotion.normal,
                  child: _StatusLine(
                    key: ValueKey(
                      sendError != null
                          ? 'error'
                          : isSending
                          ? 'sending'
                          : 'sent',
                    ),
                    phoneLabel: phoneLabel,
                    isSending: isSending,
                    sendError: sendError,
                    resent: _resent,
                    onEdit: _editNumber,
                  ),
                ),
                if (stagingOtpHint.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    stagingOtpHint,
                    style: AppTypography.uiCaption.copyWith(
                      color: AppColors.goldText,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                OtpBoxField(
                  value: state.otp,
                  focusNode: _focusNode,
                  hasError: hasVerifyError,
                  errorTick: _errorTick,
                  enabled: !isVerifying,
                  onChanged: (value) {
                    if (_verifyErrorText != null) {
                      setState(() => _verifyErrorText = null);
                    }
                    ref.read(authControllerProvider.notifier).setOtp(value);
                  },
                  onCompleted: (_) => _verify(),
                ),
                AnimatedSize(
                  duration: AppMotion.normal,
                  curve: AppMotion.standard,
                  child: hasVerifyError
                      ? Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(
                                  AppIcons.alertCircle,
                                  size: 16,
                                  color: AppColors.error,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xxs + 2),
                              Expanded(
                                child: Text(
                                  _verifyErrorText!,
                                  style: AppTypography.uiBodySM.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: isVerifying ? 'Verifying' : 'Verify and continue',
                  isFullWidth: true,
                  isLoading: isVerifying,
                  isDisabled: state.otp.length != 6 || isSending,
                  onTap: _verify,
                ),
                const SizedBox(height: AppSpacing.md),
                if (codeSent || sendError != null)
                  Center(
                    child: AnimatedSwitcher(
                      duration: AppMotion.normal,
                      child: _resendSeconds > 0 && sendError == null
                          ? Padding(
                              key: const ValueKey('countdown'),
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.sm,
                              ),
                              child: Text(
                                _countdownLabel,
                                style: AppTypography.uiBodyMD.copyWith(
                                  color: AppColors.textSecondary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            )
                          : GhostButton(
                              key: const ValueKey('resend'),
                              label: 'Resend code',
                              icon: AppIcons.refresh,
                              isDisabled: isVerifying || isSending,
                              onTap: _resend,
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _verifyErrorMessage(Object? error) {
    if (error is ApiException) {
      switch (error.code) {
        case 'PROVIDER_UNAVAILABLE':
        case 'RATE_LIMITED':
          return CustomerErrorCopy.message(error);
        case 'OTP_EXPIRED':
          return 'This code has expired. Tap \u201cResend code\u201d for a new one.';
      }
      if (error.isTransient) return CustomerErrorCopy.message(error);
    }
    return 'That code is incorrect. Check the SMS and try again.';
  }

  Future<void> _resend() async {
    if (_resendSeconds > 0) return;
    setState(() => _verifyErrorText = null);
    ref.read(authControllerProvider.notifier).clearOtpKeepingError();
    await ref.read(authControllerProvider.notifier).sendOtp();
    if (!mounted) return;
    final failed = ref.read(authControllerProvider).value?.sendOtpError != null;
    if (!failed) {
      setState(() => _resent = true);
      _focusNode.requestFocus();
      unawaited(_listenForSms());
    }
  }

  Future<void> _verify() async {
    final current = ref.read(authControllerProvider).value;
    if (current == null ||
        current.otp.length != 6 ||
        current.otpVerifyInProgress ||
        current.otpSendInProgress) {
      return;
    }

    final user = await ref.read(authControllerProvider.notifier).verifyOtp();
    if (!mounted) return;

    if (user == null) {
      final error = ref.read(authControllerProvider).value?.verifyOtpError;
      if (error == null) return;
      setState(() {
        _verifyErrorText = _verifyErrorMessage(error);
        _errorTick += 1;
      });
      // Clear the boxes but keep focus so the customer can retype at once.
      ref.read(authControllerProvider.notifier).clearOtpKeepingError();
      _focusNode.requestFocus();
      return;
    }

    AppHaptics.success();
    unawaited(SmsOtpReader.stop());

    // Navigate first; sync the guest vault in the background.
    unawaited(
      ref.read(vaultActionsProvider.notifier).syncGuestVaultAfterAuth(),
    );

    if (user.name == null || user.name!.isEmpty) {
      context.go(AppRoutes.onboardingIntent);
      return;
    }

    context.go(widget.from ?? AppRoutes.home);
  }
}

/// Exactly one of: "Sending code to …", "Code sent to … · Edit", or the send
/// error. Never two at once.
class _StatusLine extends StatelessWidget {
  const _StatusLine({
    super.key,
    required this.phoneLabel,
    required this.isSending,
    required this.sendError,
    required this.resent,
    required this.onEdit,
  });

  final String phoneLabel;
  final bool isSending;
  final Object? sendError;
  final bool resent;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final bodyStyle = AppTypography.uiBodyMD.copyWith(
      color: AppColors.textSecondary,
    );
    final phoneStyle = AppTypography.uiBodyMD.copyWith(
      color: AppColors.textPrimary,
      fontWeight: FontWeight.w500,
    );

    final editLink = Semantics(
      button: true,
      label: 'Edit number',
      excludeSemantics: true,
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(AppRadius.base),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                'Edit',
                style: AppTypography.uiBodyMD.copyWith(
                  color: AppColors.brandBurgundy,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (sendError != null) {
      return Row(
        children: [
          const Icon(AppIcons.alertCircle, size: 16, color: AppColors.error),
          const SizedBox(width: AppSpacing.xxs + 2),
          Expanded(
            child: Text(
              CustomerErrorCopy.message(sendError),
              style: bodyStyle.copyWith(color: AppColors.error),
            ),
          ),
          editLink,
        ],
      );
    }

    if (isSending) {
      return Row(
        children: [
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text.rich(
              TextSpan(
                text: 'Sending code to ',
                children: [
                  TextSpan(text: phoneLabel, style: phoneStyle),
                  const TextSpan(text: '\u2026'),
                ],
              ),
              style: bodyStyle,
            ),
          ),
        ],
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text.rich(
          TextSpan(
            text: resent ? 'New code sent to ' : 'Code sent to ',
            children: [TextSpan(text: phoneLabel, style: phoneStyle)],
          ),
          style: bodyStyle,
        ),
        editLink,
      ],
    );
  }
}
