import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../components/brand/brand_monogram.dart';
import '../../../components/buttons/ghost_button.dart';
import '../../../components/buttons/primary_button.dart';
import '../../../core/animations/gold_pulse.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/motion.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/services/api_warmup.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/motion_preferences.dart';
import '../../auth/providers/auth_provider.dart';

/// Lightweight boot screen shown while the auth session is being restored.
///
/// This is the app's [initialLocation]. The router holds here until
/// [AuthController] resolves, then redirects to Home (signed in) or the login
/// flow (signed out). Keeping this as the first frame prevents the Home tab
/// shell from briefly painting before the auth state is known.
///
/// Motion: the monogram fades in while settling from 0.94 → 1.0 scale
/// ([AppMotion.cinematic]); a gold pulse then appears below it while the
/// session restores. Both are skipped when reduced motion is on.
///
/// Slow or failed restore: after [_slowAfter] a calm "Connecting…" line
/// appears under the pulse. If the restore fails transiently while tokens
/// exist, [sessionRestoreFailureProvider] is set and this screen shows a
/// retry state instead of the customer being signed out.
class BootScreen extends ConsumerStatefulWidget {
  const BootScreen({super.key});

  @override
  ConsumerState<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends ConsumerState<BootScreen>
    with SingleTickerProviderStateMixin {
  static const _slowAfter = Duration(seconds: 5);

  Timer? _slowTimer;
  bool _slow = false;

  void _startSlowTimer() {
    _slowTimer?.cancel();
    _slowTimer = Timer(_slowAfter, () {
      if (mounted) setState(() => _slow = true);
    });
  }

  void _retry() {
    setState(() => _slow = false);
    _startSlowTimer();
    ref.read(sessionRestoreFailureProvider.notifier).retry();
  }

  /// Way out when the server keeps failing: drop the saved session so the
  /// customer can sign in again instead of being stuck on this screen.
  Future<void> _signInAgain() async {
    await ref.read(storageServiceProvider).clearTokens();
    ref.read(sessionRestoreFailureProvider.notifier).retry();
  }

  late final AnimationController _reveal;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _loaderOpacity;

  @override
  void initState() {
    super.initState();
    unawaited(warmProductionApi());
    _startSlowTimer();

    _reveal = AnimationController(vsync: this, duration: AppMotion.cinematic);
    _logoOpacity = CurvedAnimation(
      parent: _reveal,
      curve: const Interval(0.0, 0.7, curve: AppMotion.standard),
    );
    _logoScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _reveal,
        curve: const Interval(0.0, 1.0, curve: AppMotion.emphasized),
      ),
    );
    _loaderOpacity = CurvedAnimation(
      parent: _reveal,
      curve: const Interval(0.6, 1.0, curve: AppMotion.standard),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reveal.isDismissed) {
      if (premiumMotionEnabled(context)) {
        _reveal.forward();
      } else {
        _reveal.value = 1.0;
      }
    }
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final failure = ref.watch(sessionRestoreFailureProvider);

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenPaddingLG,
              vertical: AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FadeTransition(
                  opacity: _logoOpacity,
                  child: ScaleTransition(
                    scale: _logoScale,
                    child: const BrandMonogram.hero(height: 96),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AnimatedSwitcher(
                  duration: AppMotion.contentTransition,
                  child: failure != null
                      ? _RetryState(
                          key: const ValueKey('retry'),
                          onRetry: _retry,
                          onSignInAgain: _signInAgain,
                        )
                      : _RestoringState(
                          key: const ValueKey('restoring'),
                          opacity: _loaderOpacity,
                          slow: _slow,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RestoringState extends StatelessWidget {
  const _RestoringState({super.key, required this.opacity, required this.slow});

  final Animation<double> opacity;
  final bool slow;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: opacity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 22, child: Center(child: GoldPulse(size: 10))),
          AnimatedOpacity(
            opacity: slow ? 1 : 0,
            duration: AppMotion.slow,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Semantics(
                liveRegion: slow,
                child: Text(
                  'Connecting to Moozhayil…',
                  textAlign: TextAlign.center,
                  style: AppTypography.uiBodyMD.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RetryState extends StatelessWidget {
  const _RetryState({
    super.key,
    required this.onRetry,
    required this.onSignInAgain,
  });

  final VoidCallback onRetry;
  final VoidCallback onSignInAgain;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            'We couldn’t reach Moozhayil',
            textAlign: TextAlign.center,
            style: AppTypography.headingSM.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'You’re still signed in. Check your connection and try again.',
          textAlign: TextAlign.center,
          style: AppTypography.uiBodyMD.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(label: 'Try again', onTap: onRetry),
        const SizedBox(height: AppSpacing.xs),
        GhostButton(label: 'Sign in again', onTap: onSignInAgain),
      ],
    );
  }
}
