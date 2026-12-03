import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'web_otp_stub.dart' if (dart.library.js_interop) 'web_otp_web.dart';

/// Reads the OTP from the incoming SMS without the customer copying it.
///
/// - Android: SMS User Consent API (system sheet "Allow Moozhayil to read
///   this message?"), implemented in MainActivity.kt. Needs no SMS template
///   change and no READ_SMS permission.
/// - Web: WebOTP. Requires the SMS last line to be `@<domain> #<code>`.
/// - iOS: handled by the keyboard's one-time-code suggestion
///   (`AutofillHints.oneTimeCode` on the field); this returns null.
abstract final class SmsOtpReader {
  static const _channel = MethodChannel('moozhayil/sms_consent');

  /// Completes with the 6-digit code, or null if unavailable/dismissed.
  static Future<String?> listen() async {
    if (kIsWeb) return readWebOtp();
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final code = await _channel.invokeMethod<String>('start');
      if (code == null || !RegExp(r'^\d{6}$').hasMatch(code)) return null;
      return code;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<void> stop() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('stop');
    } on PlatformException {
      // Nothing to stop.
    } on MissingPluginException {
      // Running in tests.
    }
  }
}
