import 'kyc_thresholds.dart';

/// Checkout compliance rules (paise). Mirrors apps/api config.
abstract final class CheckoutRules {
  /// Sec. 269ST, Income Tax Act: no cash receipt of ₹2,00,000 or more in a
  /// single transaction. Cash on delivery is disabled at or above this.
  static const int cashReceiptLimitPaise = 20000000;

  /// Operational COD ceiling enforced by the API (COD_MAX_ORDER_PAISE).
  static const int codMaxOrderPaise = 2500000;

  /// Rule 114B: PAN required for jewellery purchases above ₹2,00,000.
  static const int panRequiredAbovePaise = KycThresholds.panRequiredPaise;

  /// Why COD is unavailable for [totalPaise], or null when it is allowed.
  static String? codBlockedReason(int totalPaise) {
    if (totalPaise >= cashReceiptLimitPaise) {
      return 'Not available for orders of \u20b92,00,000 or more. Indian tax law '
          '(Sec. 269ST) does not allow cash payments of \u20b92 lakh or more '
          'in one transaction.';
    }
    if (totalPaise > codMaxOrderPaise) {
      return 'Available for orders up to \u20b925,000.';
    }
    return null;
  }

  static bool panRequired(int totalPaise) => totalPaise > panRequiredAbovePaise;

  static final panPattern = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');
}
