import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// WebOTP API (`navigator.credentials.get({otp: {transport: ['sms']}})`).
///
/// Chrome on Android resolves this when an SMS arrives whose last line is
/// `@<app-domain> #<code>`. Returns null when unsupported or dismissed.
Future<String?> readWebOtp() async {
  try {
    if (!globalContext.has('OTPCredential')) return null;
    final navigator = globalContext.getProperty<JSObject>('navigator'.toJS);
    final credentials = navigator.getProperty<JSObject?>('credentials'.toJS);
    if (credentials == null) return null;

    final otp = JSObject()..setProperty('transport'.toJS, ['sms'.toJS].toJS);
    final options = JSObject()..setProperty('otp'.toJS, otp);

    final credential = await credentials
        .callMethod<JSPromise<JSObject?>>('get'.toJS, options)
        .toDart;
    final code = credential?.getProperty<JSString?>('code'.toJS);
    return code?.toDart;
  } catch (_) {
    return null;
  }
}
