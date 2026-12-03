import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/radii.dart';
import '../../core/utils/catalog_imagery.dart';
import '../editorial/editorial_image.dart';

/// Square product photo for bag lines, checkout summary and order rows.
///
/// Always shows a photograph: the product's own image, else the catalogue
/// fallback for that product id. A shimmer covers the download.
class ProductThumb extends StatelessWidget {
  const ProductThumb({
    super.key,
    required this.imageUrl,
    required this.productId,
    this.size = 88,
  });

  final String? imageUrl;
  final String productId;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        width: size,
        height: size,
        color: AppColors.pearl,
        child: EditorialImage(
          url: CatalogImagery.resolveProduct(
            imageUrl,
            productId,
            width: (size * 3).round(),
          ),
        ),
      ),
    );
  }
}
