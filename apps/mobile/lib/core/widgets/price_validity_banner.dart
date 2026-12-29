import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../constants/colors.dart';
import '../constants/customer_copy.dart';
import '../constants/motion.dart';
import '../constants/radii.dart';
import '../constants/spacing.dart';
import '../constants/typography.dart';
import '../pricing/price_validity_guard.dart';
import '../../components/icons/app_icons.dart';

/// Rate-lock banner: live "Gold rate locked for 14:32" countdown.
///
/// When the lock expires it turns amber with an explicit
/// "Prices may have changed · Update prices" prompt.
class PriceValidityBanner extends StatefulWidget {
  const PriceValidityBanner({
    super.key,
    required this.guard,
    this.onRefresh,
    this.isRefreshing = false,
    this.margin = const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.sm,
      AppSpacing.md,
      0,
    ),
  });

  final PriceValidityGuard guard;
  final VoidCallback? onRefresh;
  final bool isRefreshing;
  final EdgeInsets margin;

  @override
  State<PriceValidityBanner> createState() => _PriceValidityBannerState();
}

class _PriceValidityBannerState extends State<PriceValidityBanner> {
  Timer? _timer;
  String? _lastAnnounced;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      _maybeAnnounce();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _maybeAnnounce() {
    if (widget.guard.isExpired) return;
    final remaining = widget.guard.remaining;
    String? label;
    if (remaining.inSeconds == 60) {
      label = 'One minute left on your gold rate lock';
    }
    if (remaining.inSeconds == 180) {
      label = 'Three minutes left on your gold rate lock';
    }
    if (label != null && label != _lastAnnounced) {
      _lastAnnounced = label;
      if (MediaQuery.maybeSupportsAnnounceOf(context) ?? false) {
        SemanticsService.sendAnnouncement(
          View.of(context),
          label,
          Directionality.of(context),
        );
      }
    }
  }

  static String _mmss(Duration d) {
    final total = d.inSeconds;
    final h = total ~/ 3600;
    final m = (total % 3600) ~/ 60;
    final s = (total % 60).toString().padLeft(2, '0');
    if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$s';
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final expired = widget.guard.isExpired;
    final finalMinutes = widget.guard.isInFinalMinutes;
    final fg = expired
        ? AppColors.warning
        : finalMinutes
        ? AppColors.brandBurgundy
        : AppColors.success;
    final bg = expired ? AppColors.warningSurface : AppColors.bgWhite;

    final Widget text;
    if (widget.isRefreshing) {
      text = Text(
        'Updating to today\u2019s gold rate\u2026',
        style: AppTypography.uiBodySM.copyWith(color: AppColors.textPrimary),
      );
    } else if (expired) {
      text = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            CustomerCopy.priceLockExpired,
            style: AppTypography.uiBodyMD.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            'Prices may have changed. Update to see the current price.',
            style: AppTypography.uiCaption,
          ),
        ],
      );
    } else {
      text = Text.rich(
        TextSpan(
          text: 'Gold rate locked for ',
          children: [
            TextSpan(
              text: _mmss(widget.guard.remaining),
              style: AppTypography.uiBodyMD.copyWith(
                color: fg,
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        style: AppTypography.uiBodyMD.copyWith(color: AppColors.textPrimary),
      );
    }

    return AnimatedContainer(
      duration: AppMotion.normal,
      curve: AppMotion.standard,
      margin: widget.margin,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: expired
              ? AppColors.warning.withValues(alpha: 0.4)
              : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            expired ? AppIcons.refresh : AppIcons.timer,
            size: 20,
            color: fg,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: text),
          if (expired && widget.onRefresh != null)
            TextButton(
              onPressed: widget.isRefreshing ? null : widget.onRefresh,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.brandBurgundy,
              ),
              child: Text(
                CustomerCopy.priceLockRefresh,
                style: AppTypography.buttonLabelSM.copyWith(
                  color: AppColors.brandBurgundy,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
