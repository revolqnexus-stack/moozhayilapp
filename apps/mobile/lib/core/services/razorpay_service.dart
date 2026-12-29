import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../components/feedback/premium_snackbar.dart';
import '../animations/payment_verifying_overlay.dart';
import 'api_service.dart';

final razorpayServiceProvider = Provider<RazorpayService>((ref) {
  return RazorpayService(ref.watch(apiServiceProvider));
});

/// Result returned once the Razorpay checkout sheet closes.
sealed class RazorpayResult {
  const RazorpayResult();
}

final class RazorpaySuccess extends RazorpayResult {
  const RazorpaySuccess({
    required this.paymentId,
    required this.orderId,
    required this.signature,
  });

  final String paymentId;
  final String orderId;
  final String signature;
}

final class RazorpayFailure extends RazorpayResult {
  const RazorpayFailure({required this.message, required this.code});

  /// Raw SDK text. For logs only; never shown to customers.
  final String message;
  final int code;
}

final class RazorpayCancelled extends RazorpayResult {
  const RazorpayCancelled();
}

/// Customer picked an external wallet; it settles asynchronously.
final class RazorpayExternalWallet extends RazorpayResult {
  const RazorpayExternalWallet();
}

/// Test seam — screens hold a gateway; tests inject a fake that records opens.
abstract interface class RazorpayCheckoutGateway {
  Future<RazorpayResult> open({
    required String keyId,
    required String razorpayOrderId,
    required int amountPaise,
    required String description,
    String? userPhone,
    String? preferredMethod,
  });

  void dispose();
}

/// Opens the Razorpay checkout sheet and resolves via a [Completer].
/// Create one per screen; call [dispose] in the screen's [dispose] method.
class RazorpayCheckout implements RazorpayCheckoutGateway {
  RazorpayCheckout() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
  }

  late final Razorpay _razorpay;
  Completer<RazorpayResult>? _completer;

  /// Opens the sheet and returns a Future that resolves when the user
  /// completes, cancels, or encounters an error.
  @override
  Future<RazorpayResult> open({
    required String keyId,
    required String razorpayOrderId,
    required int amountPaise,
    required String description,
    String? userPhone,
    String? preferredMethod,
  }) {
    final completer = Completer<RazorpayResult>();
    _completer = completer;
    final options = <String, dynamic>{
      'key': keyId,
      'order_id': razorpayOrderId,
      'amount': amountPaise,
      'name': 'Moozhayil Gold',
      'description': description,
      'prefill': {'contact': ?userPhone, 'method': ?preferredMethod},
      'theme': {'color': '#6B1020'},
    };
    _razorpay.open(options);
    return completer.future;
  }

  @override
  void dispose() => _razorpay.clear();

  void _onSuccess(PaymentSuccessResponse response) => _complete(
    RazorpaySuccess(
      paymentId: response.paymentId ?? '',
      orderId: response.orderId ?? '',
      signature: response.signature ?? '',
    ),
  );

  // Both the Android and iOS plugins translate the native "user closed the
  // sheet" code to [Razorpay.PAYMENT_CANCELLED]. Every other code is a real
  // failure; its raw message is kept for logs only.
  void _onError(PaymentFailureResponse response) => _complete(
    response.code == Razorpay.PAYMENT_CANCELLED
        ? const RazorpayCancelled()
        : RazorpayFailure(
            message: response.message ?? '',
            code: response.code ?? Razorpay.UNKNOWN_ERROR,
          ),
  );

  // External wallets complete asynchronously via webhook. Money may already
  // be on its way, so this is treated as "confirming", never as cancelled.
  void _onExternalWallet(ExternalWalletResponse _) =>
      _complete(const RazorpayExternalWallet());

  void _complete(RazorpayResult result) {
    final completer = _completer;
    if (completer == null || completer.isCompleted) return;
    completer.complete(result);
  }
}

/// What happened to a payment, from the customer's point of view.
enum PaymentOutcome {
  /// Server verified the signature and captured the payment.
  captured,

  /// Customer closed the Razorpay sheet. Nothing was charged.
  cancelled,

  /// Razorpay reported a failure. Nothing was charged.
  failed,

  /// Razorpay reported success (or an external wallet) but server
  /// verification failed or timed out. Money may have left the account; the
  /// webhook / reconciliation job confirms or refunds it.
  verificationPending,
}

/// Fixed customer copy for payment outcomes. Raw SDK text is never shown.
abstract final class PaymentCopy {
  static const failed =
      'Payment didn\u2019t go through. No money was taken. Try again or choose another method.';
  static const confirmingTitle = 'Confirming your payment';
  static const confirmingBody =
      'We\u2019re confirming your payment with the bank. If money left your account, it will be confirmed or refunded automatically. You\u2019ll get an SMS.';
  static const unavailable =
      'Payment is unavailable right now. Please try again shortly.';
}

/// High-level helper used by screens. Opens Razorpay and calls
/// `POST /v1/payments/verify-razorpay` to verify the signature server-side.
class RazorpayService {
  const RazorpayService(this._apiService);

  final ApiService _apiService;

  static const _verifyTimeout = Duration(seconds: 25);

  /// Opens Razorpay and verifies the result. Shows no UI except the
  /// verifying overlay; callers decide how to present each outcome.
  Future<PaymentOutcome> payWithOutcome({
    required BuildContext context,
    required RazorpayCheckoutGateway checkout,
    required String keyId,
    required String razorpayOrderId,
    required int amountPaise,
    required String description,
    String? userPhone,
    String? preferredMethod,
  }) async {
    final result = await checkout.open(
      keyId: keyId,
      razorpayOrderId: razorpayOrderId,
      amountPaise: amountPaise,
      description: description,
      userPhone: userPhone,
      preferredMethod: preferredMethod,
    );

    switch (result) {
      case RazorpaySuccess(:final paymentId, :final orderId, :final signature):
        if (!context.mounted) return PaymentOutcome.verificationPending;
        try {
          await withPaymentVerifyingOverlay(context, () async {
            await _apiService.client
                .post<void>(
                  '/payments/verify-razorpay',
                  data: {
                    'razorpay_payment_id': paymentId,
                    'razorpay_order_id': orderId.isEmpty
                        ? razorpayOrderId
                        : orderId,
                    'razorpay_signature': signature,
                  },
                )
                .timeout(_verifyTimeout);
          });
          return PaymentOutcome.captured;
        } on Object catch (error) {
          // DioException, TimeoutException, … The payment may be captured;
          // the server confirms it via webhook.
          debugPrint('Razorpay verification pending: $error');
          return PaymentOutcome.verificationPending;
        }

      case RazorpayFailure(:final code, :final message):
        debugPrint('Razorpay failure code=$code message=$message');
        return PaymentOutcome.failed;

      case RazorpayExternalWallet():
        return PaymentOutcome.verificationPending;

      case RazorpayCancelled():
        return PaymentOutcome.cancelled;
    }
  }

  /// Returns `true` when payment was captured successfully on the server.
  /// Shows fixed customer copy for failures; cancel is quiet.
  Future<bool> pay({
    required BuildContext context,
    required RazorpayCheckoutGateway checkout,
    required String keyId,
    required String razorpayOrderId,
    required int amountPaise,
    required String paymentSessionId,
    required String description,
    String? userPhone,
    String? preferredMethod,
  }) async {
    final outcome = await payWithOutcome(
      context: context,
      checkout: checkout,
      keyId: keyId,
      razorpayOrderId: razorpayOrderId,
      amountPaise: amountPaise,
      description: description,
      userPhone: userPhone,
      preferredMethod: preferredMethod,
    );
    if (!context.mounted) return outcome == PaymentOutcome.captured;
    switch (outcome) {
      case PaymentOutcome.captured:
        return true;
      case PaymentOutcome.cancelled:
        return false;
      case PaymentOutcome.failed:
        showPremiumSnackBar(context, PaymentCopy.failed, haptic: false);
        return false;
      case PaymentOutcome.verificationPending:
        showPremiumSnackBar(context, PaymentCopy.confirmingBody, haptic: false);
        return false;
    }
  }
}
