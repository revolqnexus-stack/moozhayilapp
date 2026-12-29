import 'dart:async';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/auth_models.dart';
import '../../../core/config/dev_preview.dart';
import '../../../core/models/user.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/push_registration_service.dart';
import '../../../core/utils/phone_utils.dart';

part 'auth_provider.freezed.dart';
part 'auth_provider.g.dart';

enum AuthFlowStep { signedOut, otpSent, signedIn }

@freezed
abstract class AuthState with _$AuthState {
  const factory AuthState({
    @Default(AuthFlowStep.signedOut) AuthFlowStep step,
    User? user,
    OtpChallenge? otpChallenge,
    @Default('') String phone,
    @Default('') String otp,
    @Default(false) bool otpSendInProgress,
    Object? sendOtpError,
    @Default(false) bool otpVerifyInProgress,
    Object? verifyOtpError,
  }) = _AuthState;
}

/// The signed-in user's id, or null when signed out / still restoring.
///
/// Data providers should watch this instead of the whole
/// [authControllerProvider]: they then refetch only on sign-in, sign-out or an
/// account switch, not on every auth state change (OTP typing, profile
/// refresh), which used to refetch every user screen at once.
String? watchSignedInUserId(Ref ref) {
  return ref.watch(
    authControllerProvider.select((auth) {
      final state = auth.value;
      if (state?.step != AuthFlowStep.signedIn) {
        return null;
      }
      return state?.user?.id ?? '';
    }),
  );
}

/// Last transient session-restore failure, or null while restoring normally.
///
/// Non-null means the saved session could not be checked (network, timeout,
/// 5xx). The boot screen shows a retry state; [SessionRestoreFailureNotifier.retry]
/// resumes the restore. Hand-written (no codegen) so [AuthState] is unchanged.
final sessionRestoreFailureProvider =
    NotifierProvider<SessionRestoreFailureNotifier, SessionRestoreException?>(
      SessionRestoreFailureNotifier.new,
    );

class SessionRestoreFailureNotifier extends Notifier<SessionRestoreException?> {
  Completer<void>? _retry;

  @override
  SessionRestoreException? build() => null;

  /// Retries the session restore after a transient failure.
  void retry() => _resolve();

  Future<void> _waitForRetry(SessionRestoreException failure) {
    state = failure;
    return (_retry ??= Completer<void>()).future;
  }

  void _resolve() {
    if (state != null) {
      state = null;
    }
    final pending = _retry;
    _retry = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete();
    }
  }
}

@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  @override
  Future<AuthState> build() async {
    // In debug/dev-preview mode skip the network call entirely so the emulator
    // never blocks on a missing backend during development.
    if (DevPreview.enabled) {
      unawaited(
        ref.read(pushRegistrationServiceProvider).registerDeviceIfNeeded(),
      );
      return AuthState(
        step: AuthFlowStep.signedIn,
        user: DevPreview.previewUser,
        phone: DevPreview.previewUser.phone,
      );
    }

    final user = await _restoreSessionWithRetry();
    if (!ref.mounted) {
      return const AuthState();
    }

    // Keep an OTP flow that is still in progress. A signed-in state is never
    // "in flight": returning it here would hand back a stale user (e.g. the
    // name-less user from right after OTP), which looped new users through
    // onboarding until the app was restarted.
    final inFlight = state.value;
    if (inFlight != null &&
        inFlight.step != AuthFlowStep.signedIn &&
        (inFlight.otpSendInProgress ||
            inFlight.otpChallenge != null ||
            inFlight.step == AuthFlowStep.otpSent)) {
      return inFlight;
    }

    if (user != null) {
      unawaited(
        ref.read(pushRegistrationServiceProvider).registerDeviceIfNeeded(),
      );
      return AuthState(
        step: AuthFlowStep.signedIn,
        user: user,
        phone: user.phone,
      );
    }

    return const AuthState();
  }

  /// Restores the saved session. On a transient failure (offline, timeout,
  /// 5xx) the tokens are kept and this waits for the customer to tap
  /// "Try again" on the boot screen, so the provider stays loading and the
  /// router holds on boot instead of dropping a signed-in customer at Sign in.
  Future<User?> _restoreSessionWithRetry() async {
    final restoreStatus = ref.read(sessionRestoreFailureProvider.notifier);
    while (true) {
      try {
        final user = await ref.read(authServiceProvider).restoreSession();
        restoreStatus._resolve();
        return user;
      } on SessionRestoreException catch (failure) {
        if (!ref.mounted) {
          return null;
        }
        await restoreStatus._waitForRetry(failure);
        if (!ref.mounted) {
          return null;
        }
      }
    }
  }

  void setPhone(String phone) {
    final current = state.value ?? const AuthState();
    state = AsyncData(
      current.copyWith(
        phone: indianMobileDigitsOnly(phone),
        sendOtpError: null,
      ),
    );
  }

  void setOtp(String otp) {
    final current = state.value ?? const AuthState();
    state = AsyncData(current.copyWith(otp: otp, verifyOtpError: null));
  }

  /// Clears the entered digits after a rejected code but keeps the error so
  /// the OTP screen can show it (the boxes reset, focus stays in the field).
  void clearOtpKeepingError() {
    final current = state.value ?? const AuthState();
    state = AsyncData(current.copyWith(otp: ''));
  }

  Future<void> sendOtp() async {
    final previous = state.value ?? const AuthState();
    if (previous.otpSendInProgress) {
      return;
    }

    final phone = normalizeIndianPhone(previous.phone);
    if (!isValidIndianPhone(phone)) {
      return;
    }

    state = AsyncData(
      previous.copyWith(
        otpSendInProgress: true,
        sendOtpError: null,
        verifyOtpError: null,
      ),
    );

    try {
      final challenge = await ref.read(authServiceProvider).sendOtp(phone);
      state = AsyncData(
        previous.copyWith(
          otpSendInProgress: false,
          sendOtpError: null,
          verifyOtpError: null,
          step: AuthFlowStep.otpSent,
          phone: indianMobileDigitsOnly(phone),
          otpChallenge: challenge,
          otp: '',
        ),
      );
    } catch (error) {
      state = AsyncData(
        previous.copyWith(otpSendInProgress: false, sendOtpError: error),
      );
    }
  }

  /// Verifies the entered OTP.
  ///
  /// Returns the signed-in [User] on success, or `null` on failure. Unlike a
  /// raw [AsyncValue.guard], this preserves the existing [AuthState] (phone,
  /// entered code) while verifying so the OTP screen never blanks mid-request.
  Future<User?> verifyOtp() async {
    final previous = state.value ?? const AuthState();
    if (previous.otpVerifyInProgress) {
      return null;
    }

    final challenge = previous.otpChallenge;
    if (challenge == null) {
      state = AsyncData(
        previous.copyWith(verifyOtpError: StateError('OTP session is missing')),
      );
      return null;
    }

    state = AsyncData(
      previous.copyWith(otpVerifyInProgress: true, verifyOtpError: null),
    );

    try {
      final result = await ref
          .read(authServiceProvider)
          .verifyOtp(otpSessionId: challenge.otpSessionId, otp: previous.otp);
      state = AsyncData(
        previous.copyWith(
          step: AuthFlowStep.signedIn,
          user: result.user,
          // The OTP session is used up. Keeping it made later rebuilds of this
          // provider treat the session as an OTP flow still in progress.
          otpChallenge: null,
          otp: '',
          otpVerifyInProgress: false,
          verifyOtpError: null,
        ),
      );
      unawaited(
        ref.read(pushRegistrationServiceProvider).registerDeviceIfNeeded(),
      );
      return result.user;
    } catch (error) {
      state = AsyncData(
        previous.copyWith(otpVerifyInProgress: false, verifyOtpError: error),
      );
      return null;
    }
  }

  /// Replaces the signed-in user with one the server just returned (e.g. the
  /// response of PATCH /user/me), without a loading state. A loading state
  /// sends the router back to the boot screen mid-flow.
  void setUser(User user) {
    final current = state.value ?? const AuthState();
    state = AsyncData(
      current.copyWith(step: AuthFlowStep.signedIn, user: user),
    );
  }

  /// Re-reads the signed-in user after a profile/KYC change.
  ///
  /// Best-effort: on failure the current session is kept. Putting this
  /// keep-alive state into AsyncError would make the router treat the user as
  /// signed out and every user-scoped provider fall back to empty data.
  Future<void> refreshMe() async {
    try {
      final user = await ref.read(authServiceProvider).me();
      final current = state.value ?? const AuthState();
      state = AsyncData(
        current.copyWith(step: AuthFlowStep.signedIn, user: user),
      );
    } catch (_) {
      // Keep the existing session; callers refresh their own data separately.
    }
  }

  Future<void> logout() async {
    final previous = state.value ?? const AuthState();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).logout();
      return AuthState(phone: previous.phone);
    });
  }
}
