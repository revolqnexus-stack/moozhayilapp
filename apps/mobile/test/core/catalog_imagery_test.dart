import 'package:flutter_test/flutter_test.dart';
import 'package:moozhayil/core/config/dev_preview.dart';
import 'package:moozhayil/core/utils/catalog_imagery.dart';

void main() {
  group('CatalogImagery', () {
    test('prefers network URL when valid', () {
      const url = 'https://cdn.example.com/ring.jpg';
      expect(CatalogImagery.resolveProduct(url, 'luna'), url);
    });

    test('uses sample imagery only in dev preview, never in release', () {
      final resolved = CatalogImagery.resolveProduct(null, 'luna');
      if (DevPreview.enabled) {
        expect(resolved, isNotNull);
        expect(resolved!.startsWith('https://'), isTrue);
      } else {
        expect(resolved, isNull);
      }
    });

    test('detects asset paths', () {
      expect(
        CatalogImagery.isAssetPath('assets/images/products/luna.jpg'),
        isTrue,
      );
      expect(CatalogImagery.isAssetPath('https://x.com/a.jpg'), isFalse);
    });
  });
}
