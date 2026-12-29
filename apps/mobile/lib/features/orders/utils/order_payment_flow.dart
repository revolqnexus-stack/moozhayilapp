import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/razorpay_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../cart/providers/cart_provider.dart';
import '../providers/order_payment_session_provider.dart';
import '../providers/orders_provider.dart';
import 'order_timeline_mapper.dart';

/// Result of trying to pay an existing order.
enum OrderPaymentResult {
  /// Server confirmed the payment (or the order was already paid).
  paid,

  /// Customer closed the sheet. Same order can be paid again.
  cancelled,

  /// Razorpay failure. Same order can be paid again.
  failed,

  /// Payment may have gone through; waiting on the bank / webhook.
  confirming,

  /// Order is no longer payable (cancelled or expired on the server).
  closed,
}

/// Opens Razorpay for an order that already exists on the server.
///
/// With [checkStatusFirst] the order is re-read first so an order that was
/// paid, cancelled or expired in the meantime is never charged again.
/// Throws when that status read fails; callers show the error inline.
Future<OrderPaymentResult> payForExistingOrder({
  required BuildContext context,
  required RazorpayCheckoutGateway gateway,
  required OrderPaymentSession session,
  String? preferredMethod,
  bool checkStatusFirst = false,
}) async {
  // The container outlives the calling widget, so it is safe after awaits.
  final container = ProviderScope.containerOf(context, listen: false);
  final sessions = container.read(orderPaymentSessionsProvider.notifier);

  void refreshOrder() {
    container.invalidate(ordersListProvider());
    container.invalidate(orderDetailProvider(session.orderId));
  }

  if (session.verifying) return OrderPaymentResult.confirming;

  if (checkStatusFirst) {
    final detail = await container
        .read(ordersRepositoryProvider)
        .detail(session.orderId);
    final status = detail.order.status;
    if (orderQualifiesForSuccessCelebration(status)) {
      sessions.remove(session.orderId);
      refreshOrder();
      return OrderPaymentResult.paid;
    }
    if (status != 'pending_payment') {
      sessions.remove(session.orderId);
      refreshOrder();
      return OrderPaymentResult.closed;
    }
  }

  if (!context.mounted) return OrderPaymentResult.cancelled;

  final outcome = await container
      .read(razorpayServiceProvider)
      .payWithOutcome(
        context: context,
        checkout: gateway,
        keyId: session.keyId,
        razorpayOrderId: session.razorpayOrderId,
        amountPaise: session.amountPaise,
        description: 'Order ${session.orderNumber}',
        userPhone: container.read(authControllerProvider).value?.user?.phone,
        preferredMethod: preferredMethod ?? session.preferredMethod,
      );

  switch (outcome) {
    case PaymentOutcome.captured:
      sessions.remove(session.orderId);
      refreshOrder();
      container.invalidate(cartSummaryProvider);
      return OrderPaymentResult.paid;
    case PaymentOutcome.cancelled:
      return OrderPaymentResult.cancelled;
    case PaymentOutcome.failed:
      return OrderPaymentResult.failed;
    case PaymentOutcome.verificationPending:
      sessions.markVerifying(session.orderId);
      refreshOrder();
      container.invalidate(cartSummaryProvider);
      return OrderPaymentResult.confirming;
  }
}
