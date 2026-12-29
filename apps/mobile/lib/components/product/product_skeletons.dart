import 'package:flutter/material.dart';

import '../../core/constants/radii.dart';
import '../../core/constants/spacing.dart';
import '../feedback/loading_shimmer.dart';
import '../feedback/skeletons.dart';

/// Placeholder for one product card: photo block plus three text lines.
class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton({super.key, this.expandImage = false});

  /// Fill the available height with the photo (rails with a fixed height).
  final bool expandImage;

  @override
  Widget build(BuildContext context) {
    const image = LoadingShimmer(
      width: double.infinity,
      height: double.infinity,
      borderRadius: AppRadius.card,
    );
    const lines = Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SkeletonLine(width: 120, height: 14),
          SizedBox(height: AppSpacing.xs),
          SkeletonLine(width: 80, height: 10),
          SizedBox(height: AppSpacing.xs),
          SkeletonLine(width: 64, height: 12),
        ],
      ),
    );

    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: expandImage ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (expandImage)
            const Expanded(child: image)
          else
            const AspectRatio(aspectRatio: 3 / 4, child: image),
          lines,
        ],
      ),
    );
  }
}

/// Horizontal rail of [ProductCardSkeleton]s.
class ProductRailSkeleton extends StatelessWidget {
  const ProductRailSkeleton({
    super.key,
    required this.height,
    required this.itemWidth,
    this.count = 3,
  });

  final double height;
  final double itemWidth;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading pieces',
      child: SizedBox(
        height: height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
          itemBuilder: (_, _) => SizedBox(
            width: itemWidth,
            child: const ProductCardSkeleton(expandImage: true),
          ),
        ),
      ),
    );
  }
}

/// Two-column grid of [ProductCardSkeleton]s for non-sliver layouts.
class ProductGridSkeleton extends StatelessWidget {
  const ProductGridSkeleton({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) {
    final rows = (count / 2).ceil();
    return Semantics(
      label: 'Loading pieces',
      child: Column(
        children: [
          for (var r = 0; r < rows; r++) ...[
            if (r > 0) const SizedBox(height: AppSpacing.md),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: ProductCardSkeleton()),
                SizedBox(width: AppSpacing.md),
                Expanded(child: ProductCardSkeleton()),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
