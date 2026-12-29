import 'package:flutter/foundation.dart';

import '../models/user.dart';

/// Debug-only helpers to browse the app without a working OTP / API.
///
/// On in debug builds unless the build passes `--dart-define=REAL_DATA=true`
/// (used for client demos on the iOS simulator, which only runs debug builds).
/// Never active in release/profile.
abstract final class DevPreview {
  static const _realData = bool.fromEnvironment('REAL_DATA');

  static bool get enabled => kDebugMode && !_realData;

  static const previewUser = User(
    id: 'usr_preview',
    phone: '+919876543210',
    name: 'Nikita Liby',
    kycStatus: 'not_started',
    kycDisplay: 'Complete KYC',
    memberSince: '2024',
  );
}
