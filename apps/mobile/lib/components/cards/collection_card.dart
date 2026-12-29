import 'package:flutter/material.dart';

import '../../core/animations/premium_pressable.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/radii.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../../core/models/product.dart';
import '../../core/utils/catalog_imagery.dart';
import '../editorial/editorial_brand_surface.dart';
import '../editorial/editorial_image.dart';

class CollectionCard extends StatelessWidget {
  const CollectionCard({super.key, required this.collection, this.onTap});

  final CatalogRef collection;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final imageUrl = CatalogImagery.resolveEditorial(
      collection.coverImage ?? collection.imageUrl ?? collection.bgImageUrl,
      collection.id,
    );

    return Semantics(
      button: true,
      label: '${collection.name} collection',
      excludeSemantics: true,
      child: PremiumPressable(
        onTap: onTap,
        scaleEnd: 0.99,
        child: SizedBox(
          width: AppSpacing.x3l * 4,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Stack(
              fit: StackFit.expand,
              children: [
                EditorialImage(
                  url: imageUrl,
                  placeholder: const EditorialBrandSurface(
                    tone: EditorialBrandSurfaceTone.ink,
                  ),
                ),
                if (imageUrl != null)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.ink.withValues(alpha: 0.7),
                        ],
                        stops: const [0.45, 1.0],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      collection.name,
                      style: AppTypography.headingMD.copyWith(
                        color: AppColors.cream,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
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
