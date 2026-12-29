import '../config/dev_preview.dart';
import 'sample_imagery.dart';

/// Resolves display imagery for catalogue and editorial surfaces.
///
/// Returns the real network URL when one exists. Stock sample photography is
/// only used in debug preview builds ([DevPreview.enabled]); release builds get
/// `null`, so callers show [ProductImagePlaceholder] or a non-photo surface.
abstract final class CatalogImagery {
  static bool isAssetPath(String path) =>
      path.startsWith('assets/') && !path.startsWith('http');

  static bool isNetworkUrl(String? url) =>
      url != null &&
      url.isNotEmpty &&
      (url.startsWith('http://') || url.startsWith('https://'));

  /// Product image for cards, PDP, and showcase carousels.
  static String? resolveProduct(
    String? networkUrl,
    Object fallbackKey, {
    int width = 800,
  }) {
    if (isNetworkUrl(networkUrl)) return networkUrl!;
    if (!DevPreview.enabled) return null;
    return SampleImagery.product(fallbackKey, width: width);
  }

  /// Editorial / hero / tile imagery (showroom, category, occasion, banners).
  static String? resolveEditorial(
    String? networkUrl,
    Object fallbackKey, {
    int width = 1200,
  }) {
    if (isNetworkUrl(networkUrl)) return networkUrl!;
    if (!DevPreview.enabled) return null;
    return SampleImagery.editorial(fallbackKey, width: width);
  }

  /// Editorial still-life imagery that prefers the product pool in preview.
  static String? resolveEditorialProduct(
    String? networkUrl,
    Object fallbackKey, {
    int width = 900,
  }) {
    if (isNetworkUrl(networkUrl)) return networkUrl!;
    if (!DevPreview.enabled) return null;
    return SampleImagery.product(fallbackKey, width: width);
  }
}
