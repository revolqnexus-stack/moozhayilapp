import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/orders_provider.dart';

/// Re-reads an order a few times while its payment is being confirmed, then
/// stops so the screen can show calm "we'll SMS you" copy.
mixin OrderStatusPolling<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  static const _interval = Duration(seconds: 4);
  static const _maxPolls = 5;

  Timer? _pollTimer;
  int _polls = 0;

  /// True while refreshes are still scheduled.
  bool get isPolling => _pollTimer?.isActive ?? false;

  /// True once every scheduled refresh has run.
  bool get pollingExhausted => _polls >= _maxPolls;

  /// Starts polling unless it is running or already finished. Safe to call
  /// from build.
  void ensurePolling(String orderId) {
    if (_pollTimer != null || pollingExhausted) return;
    _pollTimer = Timer.periodic(_interval, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _polls++;
      ref.invalidate(orderDetailProvider(orderId));
      if (pollingExhausted) {
        timer.cancel();
        setState(() {});
      }
    });
  }

  /// Customer tapped "Refresh status": refresh now and poll again.
  void restartPolling(String orderId) {
    stopPolling();
    _pollTimer = null;
    _polls = 0;
    ref.invalidate(orderDetailProvider(orderId));
    ensurePolling(orderId);
    setState(() {});
  }

  void stopPolling() => _pollTimer?.cancel();

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}
