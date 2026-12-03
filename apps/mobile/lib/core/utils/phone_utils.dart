/// Normalizes Indian phone numbers to E.164 (+91XXXXXXXXXX).
String normalizeIndianPhone(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';

  final digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return trimmed;

  if (trimmed.startsWith('+')) {
    return '+$digits';
  }
  if (digits.length == 10) {
    return '+91$digits';
  }
  if (digits.length == 12 && digits.startsWith('91')) {
    return '+$digits';
  }
  if (digits.startsWith('91') && digits.length > 10) {
    return '+$digits';
  }

  return trimmed.startsWith('+') ? trimmed : '+$digits';
}

bool isValidIndianPhone(String phone) {
  final normalized = normalizeIndianPhone(phone);
  return RegExp(r'^\+91[6-9]\d{9}$').hasMatch(normalized);
}

/// Last 10 digits for UI (handles pasted +91… numbers).
String indianMobileDigitsOnly(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.length <= 10) {
    return digits;
  }
  return digits.substring(digits.length - 10);
}

String formatIndianPhoneLabel(String raw) {
  final digits = indianMobileDigitsOnly(raw);
  return digits.isEmpty ? 'XXXXXXXXXX' : groupIndianMobile(digits);
}

/// "9876543210" → "98765 43210" (partial input is grouped as typed).
String groupIndianMobile(String digits) {
  final clean = digits.replaceAll(RegExp(r'\D'), '');
  if (clean.length <= 5) return clean;
  final head = clean.substring(0, 5);
  final tail = clean.substring(5, clean.length > 10 ? 10 : clean.length);
  return '$head $tail';
}

/// "+91 98765 43210" for display.
String displayIndianPhone(String raw) {
  final digits = indianMobileDigitsOnly(raw);
  return digits.isEmpty ? '+91' : '+91 ${groupIndianMobile(digits)}';
}

/// Live validation for a 10-digit Indian mobile number (without +91).
/// Returns null when valid OR when the input is still incomplete and has no
/// definite error yet; returns a message once it is definitely wrong.
String? indianMobileError(String digits, {bool complete = false}) {
  final clean = digits.replaceAll(RegExp(r'\D'), '');
  if (clean.isEmpty) return complete ? 'Enter your mobile number' : null;
  if (!RegExp(r'^[6-9]').hasMatch(clean)) {
    return 'Indian mobile numbers start with 6, 7, 8 or 9';
  }
  if (clean.length < 10) {
    return complete ? 'Enter all 10 digits' : null;
  }
  return null;
}

bool isValidIndianMobileDigits(String digits) =>
    RegExp(r'^[6-9]\d{9}$').hasMatch(digits.replaceAll(RegExp(r'\D'), ''));
