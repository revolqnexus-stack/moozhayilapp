import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moozhayil/core/models/auth_models.dart';
import 'package:moozhayil/core/models/user.dart';
import 'package:moozhayil/core/services/api_service.dart';
import 'package:moozhayil/core/services/auth_service.dart';
import 'package:moozhayil/core/services/push_registration_service.dart';
import 'package:moozhayil/features/auth/providers/auth_provider.dart';
import 'package:moozhayil/features/onboarding/providers/onboarding_provider.dart';

// Regression tests for the onboarding loop: after saving a name, new users
// were sent back to "What brings you here?" until they restarted the app.

class FakeAuthService implements AuthService {
  Object? updateMeError;

  @override
  Future<User> updateMe({String? name, String? email, String? city}) async {
    if (updateMeError != null) throw updateMeError!;
    return User(
      id: 'usr_new',
      phone: '+919876543210',
      name: name,
      kycStatus: 'pending',
    );
  }

  @override
  Future<OtpChallenge> sendOtp(String phone) async => const OtpChallenge(
    otpSessionId: 'otp_1',
    expiresInSeconds: 300,
    resendAllowedAfterSeconds: 30,
  );

  @override
  Future<VerifyOtpResult> verifyOtp({
    required String otpSessionId,
    required String otp,
  }) async => const VerifyOtpResult(
    accessToken: 'a',
    refreshToken: 'r',
    expiresIn: 3600,
    user: User(id: 'usr_new', phone: '+919876543210', kycStatus: 'pending'),
  );

  @override
  Future<void> logout() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class NoopPush implements PushRegistrationService {
  @override
  Future<void> registerDeviceIfNeeded() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late ProviderContainer container;
  late FakeAuthService auth;

  setUp(() {
    auth = FakeAuthService();
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        pushRegistrationServiceProvider.overrideWithValue(NoopPush()),
      ],
    );
  });

  tearDown(() => container.dispose());

  test('verifying the OTP clears the used OTP session', () async {
    await container.read(authControllerProvider.future);
    final controller = container.read(authControllerProvider.notifier);
    await controller.logout();
    controller.setPhone('9876543210');
    await controller.sendOtp();
    expect(
      container.read(authControllerProvider).value!.otpChallenge,
      isNotNull,
    );

    controller.setOtp('123456');
    await controller.verifyOtp();

    final after = container.read(authControllerProvider).value!;
    expect(after.step, AuthFlowStep.signedIn);
    expect(after.otpChallenge, isNull);
    expect(after.otp, isEmpty);
  });

  test(
    'saving the name updates the session user without a loading state',
    () async {
      await container.read(authControllerProvider.future);
      final sub = container.listen(onboardingControllerProvider, (_, _) {});
      await container.read(onboardingControllerProvider.future);

      final authStates = <AsyncValue<AuthState>>[];
      container.listen(
        authControllerProvider,
        (_, next) => authStates.add(next),
      );

      container
          .read(onboardingControllerProvider.notifier)
          .setName('jomal joseph');
      final saved = await container
          .read(onboardingControllerProvider.notifier)
          .saveName();

      expect(saved?.name, 'jomal joseph');
      // The router reads this: it must see the name immediately.
      final auth = container.read(authControllerProvider);
      expect(auth.isLoading, isFalse);
      expect(auth.value!.user!.name, 'jomal joseph');
      // A loading state here is what bounced users to the boot screen.
      expect(authStates.any((s) => s.isLoading), isFalse);
      sub.close();
    },
  );

  test('a failed name save keeps the session and reports the error', () async {
    final before = await container.read(authControllerProvider.future);
    final sub = container.listen(onboardingControllerProvider, (_, _) {});
    await container.read(onboardingControllerProvider.future);

    auth.updateMeError = const ApiException('Server error', code: 'INTERNAL');
    container.read(onboardingControllerProvider.notifier).setName('jomal');
    final saved = await container
        .read(onboardingControllerProvider.notifier)
        .saveName();

    expect(saved, isNull);
    expect(container.read(onboardingControllerProvider).hasError, isTrue);
    expect(container.read(authControllerProvider).value!.user, before.user);
    sub.close();
  });
}
