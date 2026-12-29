import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moozhayil/features/home/widgets/our_works_showcase_carousel.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('Our Works showcase renders title with real items', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const OurWorksShowcaseCarousel(
          items: [
            OurWorkItem(
              title: 'Kasu mala',
              category: 'Necklaces',
              productId: 'prod_1',
              imageUrl: null,
            ),
          ],
        ),
      ),
    );

    expect(find.text('Our Works'), findsOneWidget);
    expect(
      find.text('Signature pieces, crafted moments, and Moozhayil favourites.'),
      findsOneWidget,
    );
  });

  testWidgets('Our Works hides itself when there are no products', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(OurWorksShowcaseCarousel(items: ourWorksFromProducts(const []))),
    );

    expect(find.text('Our Works'), findsNothing);
  });
}
