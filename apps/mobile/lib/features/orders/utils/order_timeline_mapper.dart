import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/animations/order_timeline_animation.dart';

/// Maps backend [Order.status] values to timeline step index (0-based).
///
/// Only uses statuses present in the API schema — no invented fulfilment steps.
int orderTimelineCurrentStep(String status) {
  switch (status) {
    case 'pending_payment':
      return 0;
    case 'confirmed':
      return 1;
    case 'shipped':
      return 2;
    case 'delivered':
      return 3;
    case 'cancelled':
      return 0;
    default:
      return 1;
  }
}

List<OrderTimelineStep> defaultOrderTimelineSteps() {
  return const [
    OrderTimelineStep(
      title: 'Order placed',
      subtitle: 'We received your order',
      icon: LucideIcons.receiptText,
    ),
    OrderTimelineStep(
      title: 'Confirmed',
      subtitle: 'Payment confirmed — preparing your piece',
      icon: LucideIcons.badgeCheck,
    ),
    OrderTimelineStep(
      title: 'Shipped',
      subtitle: 'On its way with insured delivery',
      icon: LucideIcons.truck,
    ),
    OrderTimelineStep(
      title: 'Delivered',
      subtitle: 'Enjoy your Moozhayil piece',
      icon: LucideIcons.circleCheck,
    ),
  ];
}

bool orderQualifiesForSuccessCelebration(String status) {
  return status == 'confirmed' || status == 'shipped' || status == 'delivered';
}
