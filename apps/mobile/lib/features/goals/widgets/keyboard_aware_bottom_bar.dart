import 'package:flutter/material.dart';

import '../../../components/surfaces/sticky_bottom_bar.dart';

/// [StickyBottomBar] for a Scaffold's `bottomNavigationBar` that rises with
/// the keyboard, so the CTA never hides behind it on small screens.
///
/// Scaffold sizes the body above this bar, so scrollable content stays
/// reachable while the keyboard is open.
class KeyboardAwareBottomBar extends StatelessWidget {
  const KeyboardAwareBottomBar({super.key, required this.child, this.top});

  final Widget child;
  final Widget? top;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: keyboard),
      child: StickyBottomBar(top: top, child: child),
    );
  }
}
