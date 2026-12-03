import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/colors.dart';

/// Last-resort fallback when a product photo fails to load (network error).
/// Loading states use the shimmer in [EditorialImage]; this is not shown
/// while an image is still downloading.
class ProductImagePlaceholder extends StatelessWidget {
  const ProductImagePlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(color: AppColors.pearl),
      child: Center(
        child: Icon(LucideIcons.gem, size: 24, color: AppColors.gold),
      ),
    );
  }
}
