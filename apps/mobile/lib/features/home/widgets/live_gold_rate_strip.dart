import 'package:flutter/material.dart';

import '../../../core/components/gold_rate_label.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/time/server_clock.dart';

/// Daily gold rate strip — slim premium information band.
class LiveGoldRateStrip extends StatefulWidget {
  const LiveGoldRateStrip({
    super.key,
    this.ratePaise,
    this.rateDisplay,
    this.rateUpdatedAtIso,
    this.serverIsStale,
    required this.clock,
    this.purityLabel = '22KT',
    this.isLoading = false,
    this.isRefreshing = false,
    this.isOffline = false,
    this.onRefreshRate,
  });

  final int? ratePaise;
  final String? rateDisplay;
  final String? rateUpdatedAtIso;
  final bool? serverIsStale;
  final ServerClock clock;
  final String purityLabel;
  final bool isLoading;
  final bool isRefreshing;
  final bool isOffline;
  final VoidCallback? onRefreshRate;

  @override
  State<LiveGoldRateStrip> createState() => _LiveGoldRateStripState();
}

class _LiveGoldRateStripState extends State<LiveGoldRateStrip> {
  int? _cachedRatePaise;
  String? _cachedRateDisplay;
  String? _cachedUpdatedAt;

  @override
  void didUpdateWidget(LiveGoldRateStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only remember a usable rate; zero means "unavailable".
    if (widget.ratePaise != null && widget.ratePaise! > 0) {
      _cachedRatePaise = widget.ratePaise;
    }
    if (widget.rateDisplay != null && widget.rateDisplay!.isNotEmpty) {
      _cachedRateDisplay = widget.rateDisplay;
    }
    if (widget.rateUpdatedAtIso != null &&
        widget.rateUpdatedAtIso!.isNotEmpty) {
      _cachedUpdatedAt = widget.rateUpdatedAtIso;
    }
  }

  bool get _showingCachedRate =>
      widget.isOffline &&
      (widget.ratePaise != null ||
          _cachedRatePaise != null ||
          widget.rateDisplay != null ||
          _cachedRateDisplay != null);

  @override
  Widget build(BuildContext context) {
    final ratePaise = widget.ratePaise ?? _cachedRatePaise;
    final rateDisplay = widget.rateDisplay ?? _cachedRateDisplay;
    final updatedAt = widget.rateUpdatedAtIso ?? _cachedUpdatedAt;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.pearl,
        border: Border(
          bottom: BorderSide(
            color: AppColors.border.withValues(alpha: 0.55),
            width: 0.35,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.homeScreenPadding,
          vertical: 10,
        ),
        child: GoldRateLabel(
          ratePaise: ratePaise,
          rateDisplayFallback: rateDisplay,
          rateUpdatedAtIso: updatedAt,
          serverIsStale: widget.serverIsStale,
          purityLabel: widget.purityLabel,
          clock: widget.clock,
          isLoading:
              widget.isLoading && ratePaise == null && rateDisplay == null,
          isRefreshing: widget.isRefreshing,
          isOffline: widget.isOffline,
          showingCachedRate: _showingCachedRate,
          compact: true,
          onStaleRefresh: widget.onRefreshRate,
        ),
      ),
    );
  }
}
