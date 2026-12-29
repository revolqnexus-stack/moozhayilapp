/// Shared Hero tag between a product card image and the first PDP gallery
/// image.
///
/// Only one widget per route may use a given tag, so screens that show the
/// same product twice (e.g. a rail and a grid) should pass `heroEnabled: false`
/// on the duplicate card.
String productHeroTag(String productId) => 'product-$productId';
