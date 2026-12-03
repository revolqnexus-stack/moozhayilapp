import 'package:flutter/services.dart';

/// Centralized haptic feedback — toggle [enabled] when settings arrive.
abstract final class AppHaptics {
  static bool enabled = true;

  static void light() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
  }

  static void selection() {
    if (!enabled) return;
    HapticFeedback.selectionClick();
  }

  static void medium() {
    if (!enabled) return;
    HapticFeedback.mediumImpact();
  }

  /// Short tick for primary actions (Send OTP, Checkout, Pay, Save).
  static void primaryTick() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
  }

  /// Success pulse (order placed, plan started).
  static void success() {
    if (!enabled) return;
    HapticFeedback.mediumImpact();
  }

  /// Error buzz (wrong OTP, validation failure on submit).
  static void error() {
    if (!enabled) return;
    HapticFeedback.heavyImpact();
  }
}
