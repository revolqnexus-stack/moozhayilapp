import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/motion.dart';
import '../../core/utils/catalog_imagery.dart';
import '../product/product_image_placeholder.dart';

/// Network or bundled asset photography with a static pearl fill while
/// loading and a fade-in reveal.
///
/// When [url] is null or empty, [placeholder] is shown (defaults to the
/// neutral [ProductImagePlaceholder]).
class EditorialImage extends StatefulWidget {
  const EditorialImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.placeholder,
  });

  final String? url;
  final BoxFit fit;
  final Alignment alignment;
  final Widget? placeholder;

  @override
  State<EditorialImage> createState() => _EditorialImageState();
}

class _EditorialImageState extends State<EditorialImage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _opacity;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: AppMotion.normal,
    );
    _opacity = CurvedAnimation(
      parent: _fadeController,
      curve: AppMotion.entrance,
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _onImageReady() {
    if (_loaded) return;
    _loaded = true;
    _fadeController.forward();
  }

  Widget get _fallback => widget.placeholder ?? const ProductImagePlaceholder();

  /// Decode width in physical pixels, bucketed so small layout changes reuse
  /// the same cache entry.
  static int? _cacheWidth(double logicalWidth, double dpr) {
    if (!logicalWidth.isFinite || logicalWidth <= 0) return null;
    final px = logicalWidth * dpr;
    const bucket = 100;
    return ((px / bucket).ceil() * bucket).clamp(bucket, 2400);
  }

  @override
  Widget build(BuildContext context) {
    final src = widget.url;
    if (src == null || src.isEmpty) {
      return _fallback;
    }

    final dpr = MediaQuery.devicePixelRatioOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final cacheWidth = _cacheWidth(constraints.maxWidth, dpr);

        if (CatalogImagery.isAssetPath(src)) {
          return FadeTransition(
            opacity: _opacity,
            child: Image.asset(
              src,
              fit: widget.fit,
              alignment: widget.alignment,
              cacheWidth: cacheWidth,
              errorBuilder: (_, _, _) => _fallback,
              frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                if (wasSynchronouslyLoaded || frame != null) {
                  _onImageReady();
                }
                return child;
              },
            ),
          );
        }

        return CachedNetworkImage(
          imageUrl: src,
          fit: widget.fit,
          alignment: widget.alignment,
          memCacheWidth: cacheWidth,
          placeholder: (_, _) => const ColoredBox(color: AppColors.pearl),
          imageBuilder: (context, imageProvider) {
            _onImageReady();
            return ColoredBox(
              color: AppColors.pearl,
              child: FadeTransition(
                opacity: _opacity,
                child: Image(
                  image: imageProvider,
                  fit: widget.fit,
                  alignment: widget.alignment,
                ),
              ),
            );
          },
          errorWidget: (_, _, _) => _fallback,
        );
      },
    );
  }
}
