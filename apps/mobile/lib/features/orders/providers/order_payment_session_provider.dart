import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/cart.dart';
import '../../../core/models/order.dart';
import '../../../core/models/price_quote.dart';

// Plain Riverpod 3 providers (no codegen).

/// Random 128-bit key for `Idempotency-Key`.
String newIdempotencyKey() {
  final random = Random.secure();
  final buffer = StringBuffer('chk-');
  for (var i = 0; i < 16; i++) {
    buffer.write(random.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

/// One checkout attempt: the exact `POST /orders` body, the key sent with it,
/// and (once the server answered) the order it created.
///
/// Server contract (apps/api `withIdempotency`, scope `orders.create`): the
/// same key with an identical body within 24 h returns the stored response,
/// i.e. the same order and the same Razorpay order. A different body with the
/// same key is a 409, so the key is tied to [fingerprint].
class CheckoutAttempt {
  const CheckoutAttempt({
    required this.fingerprint,
    required this.idempotencyKey,
    required this.body,
    required this.cartSnapshot,
    required this.quote,
    this.response,
  });

  final String fingerprint;
  final String idempotencyKey;
  final Map<String, Object?> body;

  /// The bag as it was when the order was placed. The server empties the
  /// cart when it creates the order, so checkout keeps showing this snapshot
  /// while the customer retries payment for the same order.
  final CartSummary cartSnapshot;
  final PriceQuote quote;
  final CreateOrderResponse? response;

  /// An order exists on the server and still needs an online payment.
  bool get awaitingPayment => response?.paymentRequired ?? false;

  CheckoutAttempt withResponse(CreateOrderResponse value) => CheckoutAttempt(
    fingerprint: fingerprint,
    idempotencyKey: idempotencyKey,
    body: body,
    cartSnapshot: cartSnapshot,
    quote: quote,
    response: value,
  );
}

class CheckoutAttemptController extends Notifier<CheckoutAttempt?> {
  @override
  CheckoutAttempt? build() => null;

  /// Returns the current attempt when [fingerprint] matches (so retries reuse
  /// the key), otherwise starts a new one with a fresh key.
  CheckoutAttempt begin({
    required String fingerprint,
    required Map<String, Object?> body,
    required CartSummary cartSnapshot,
    required PriceQuote quote,
  }) {
    final current = state;
    if (current != null && current.fingerprint == fingerprint) return current;
    final next = CheckoutAttempt(
      fingerprint: fingerprint,
      idempotencyKey: newIdempotencyKey(),
      body: body,
      cartSnapshot: cartSnapshot,
      quote: quote,
    );
    state = next;
    return next;
  }

  void recordResponse(CreateOrderResponse response) {
    final current = state;
    if (current == null) return;
    state = current.withResponse(response);
  }

  void clear() => state = null;
}

final checkoutAttemptProvider =
    NotifierProvider<CheckoutAttemptController, CheckoutAttempt?>(
      CheckoutAttemptController.new,
    );

/// Razorpay details for an order created in this app session that is still
/// waiting for payment. The API has no endpoint to fetch these again for an
/// existing order, so they only live in memory.
class OrderPaymentSession {
  const OrderPaymentSession({
    required this.orderId,
    required this.orderNumber,
    required this.keyId,
    required this.razorpayOrderId,
    required this.amountPaise,
    this.preferredMethod,
    this.verifying = false,
  });

  final String orderId;
  final String orderNumber;
  final String keyId;
  final String razorpayOrderId;
  final int amountPaise;
  final String? preferredMethod;

  /// Razorpay reported success but the server has not confirmed it yet.
  /// While true the app never offers to pay again.
  final bool verifying;

  static OrderPaymentSession? fromResponse(
    CreateOrderResponse response, {
    String? preferredMethod,
  }) {
    final keyId = response.razorpayKeyId;
    final rzpOrderId = response.razorpayOrderId;
    if (!response.paymentRequired || keyId == null || rzpOrderId == null) {
      return null;
    }
    return OrderPaymentSession(
      orderId: response.order.id,
      orderNumber: response.order.orderNumber,
      keyId: keyId,
      razorpayOrderId: rzpOrderId,
      amountPaise: response.paymentAmountPaise,
      preferredMethod: preferredMethod,
    );
  }

  OrderPaymentSession copyWith({bool? verifying}) => OrderPaymentSession(
    orderId: orderId,
    orderNumber: orderNumber,
    keyId: keyId,
    razorpayOrderId: razorpayOrderId,
    amountPaise: amountPaise,
    preferredMethod: preferredMethod,
    verifying: verifying ?? this.verifying,
  );
}

class OrderPaymentSessions extends Notifier<Map<String, OrderPaymentSession>> {
  @override
  Map<String, OrderPaymentSession> build() => const {};

  void put(OrderPaymentSession session) =>
      state = {...state, session.orderId: session};

  void markVerifying(String orderId) {
    final session = state[orderId];
    if (session == null) return;
    put(session.copyWith(verifying: true));
  }

  void remove(String orderId) {
    if (!state.containsKey(orderId)) return;
    state = {...state}..remove(orderId);
  }
}

final orderPaymentSessionsProvider =
    NotifierProvider<OrderPaymentSessions, Map<String, OrderPaymentSession>>(
      OrderPaymentSessions.new,
    );
