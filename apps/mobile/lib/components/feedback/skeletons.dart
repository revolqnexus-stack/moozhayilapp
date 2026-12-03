import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/radii.dart';
import '../../core/constants/spacing.dart';
import 'loading_shimmer.dart';

/// Skeleton layouts that mirror the real screens, so no data screen ever
/// shows a blank page while loading.

/// A single shimmering line of text.
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({
    super.key,
    this.width = double.infinity,
    this.height = 12,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) =>
      LoadingShimmer(width: width, height: height, borderRadius: AppRadius.sm);
}

/// White card container used by skeleton rows.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

/// Thumbnail + three lines — bag lines, order rows, address cards.
class SkeletonListRow extends StatelessWidget {
  const SkeletonListRow({
    super.key,
    this.thumbSize = 88,
    this.showThumb = true,
  });

  final double thumbSize;
  final bool showThumb;

  @override
  Widget build(BuildContext context) {
    return SkeletonCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showThumb) ...[
            LoadingShimmer(width: thumbSize, height: thumbSize),
            const SizedBox(width: AppSpacing.md),
          ],
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonLine(width: 160, height: 16),
                SizedBox(height: AppSpacing.sm),
                SkeletonLine(width: 120),
                SizedBox(height: AppSpacing.sm),
                SkeletonLine(width: 80, height: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A vertical list of [SkeletonListRow]s.
class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    this.count = 3,
    this.showThumb = true,
    this.header,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final int count;
  final bool showThumb;
  final Widget? header;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      children: [
        if (header != null) ...[header!, const SizedBox(height: AppSpacing.md)],
        for (var i = 0; i < count; i++) ...[
          SkeletonListRow(showThumb: showThumb),
          if (i < count - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

/// Profile: header card + grouped menu rows.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        const SkeletonCard(
          child: Row(
            children: [
              LoadingShimmer(
                width: 56,
                height: 56,
                borderRadius: AppRadius.full,
              ),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLine(width: 140, height: 18),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonLine(width: 110),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SkeletonCard(
          child: Column(
            children: [
              for (var i = 0; i < 8; i++) ...[
                const Row(
                  children: [
                    LoadingShimmer(
                      width: 24,
                      height: 24,
                      borderRadius: AppRadius.sm,
                    ),
                    SizedBox(width: AppSpacing.md),
                    Expanded(child: SkeletonLine(height: 14)),
                  ],
                ),
                if (i < 7) const SizedBox(height: AppSpacing.lg),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Checkout: steps + address card + summary + payment cards.
class CheckoutSkeleton extends StatelessWidget {
  const CheckoutSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: const [
        SkeletonLine(height: 24),
        SizedBox(height: AppSpacing.lg),
        SkeletonCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonLine(width: 120, height: 14),
              SizedBox(height: AppSpacing.sm),
              SkeletonLine(),
              SizedBox(height: AppSpacing.xs),
              SkeletonLine(width: 200),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.md),
        SkeletonListRow(thumbSize: 64),
        SizedBox(height: AppSpacing.md),
        SkeletonCard(child: SkeletonLine(height: 120)),
      ],
    );
  }
}
