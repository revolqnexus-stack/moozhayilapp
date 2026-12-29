/// Canonical route paths for the Moozhayil app.
///
/// Source of truth: docs/14-final-architecture.md §4.2
abstract final class AppRoutes {
  /// Initial boot route shown while the auth session is being restored, so the
  /// Home tab shell never flashes before the user's signed-in state is known.
  static const splash = '/splash';

  static const onboarding = '/onboarding';
  static const onboardingCarousel = '/onboarding/carousel';
  static const onboardingIntent = '/onboarding/intent';
  static const onboardingName = '/onboarding/name';
  static const onboardingKycIntro = '/onboarding/kyc-intro';

  static const auth = '/auth';
  static const authOtp = '/auth/otp';

  static const home = '/home';
  static const shop = '/shop';
  static const shopSearch = '/shop/search';
  static const shopCategory = '/shop/category/:categoryId';
  static const shopOccasion = '/shop/occasion/:occasionId';
  static const shopCollection = '/shop/collection/:collectionId';
  static const shopProduct = '/shop/product/:productId';

  static const dreamVault = '/dream-vault';
  static const wishlist = '/wishlist';

  static const newArrivals = '/new';

  /// Golden Wish tab and purchase-plan hub (backend: Goal + scheme_type).
  static const goldenWish = '/golden-wish';
  static String goldenWishPlanDetail(String planSlug) =>
      '/golden-wish/plans/$planSlug';
  static const myPlans = '/my-plans';

  static const goals = '/goals';
  static const goalDetail = '/goals/:goalId';
  static const goalContribute = '/goals/:goalId/contribute';

  static String goalContributeFirstPayment({
    required String goalId,
    required int amountPaise,
  }) => Uri(
    path: '/goals/$goalId/contribute',
    queryParameters: {'firstPayment': '1', 'amountPaise': '$amountPaise'},
  ).toString();

  /// Pays a scheduled instalment. The amount is fixed by the plan schedule.
  static String goalContributeInstalment({
    required String goalId,
    required int amountPaise,
  }) => Uri(
    path: '/goals/$goalId/contribute',
    queryParameters: {'amountPaise': '$amountPaise'},
  ).toString();
  static const goalsCreate = '/goals/create';
  static const goalsCreateMoment = '/goals/create/moment';
  static const goalsCreatePiece = '/goals/create/piece';
  static const goalsCreateAmount = '/goals/create/amount';
  static const goalsCreatePayment = '/goals/create/payment';
  static const goalsCreateConfirmation = '/goals/create/confirmation';

  static const myGold = '/my-gold';
  static const myGoldRedeem = '/my-gold/redeem';

  static const profile = '/profile';
  static const profileKyc = '/profile/kyc';
  static const profileKycPan = '/profile/kyc/pan';
  static const profileKycNominee = '/profile/kyc/nominee';
  static const profileKycPending = '/profile/kyc/pending';

  /// A KYC route that remembers where the customer started ([returnRoute]),
  /// so the flow can send them back there once verification is submitted.
  static String kycStep(String path, {String? returnRoute}) =>
      returnRoute == null || returnRoute.isEmpty
      ? path
      : Uri(path: path, queryParameters: {'from': returnRoute}).toString();
  static const profileAddresses = '/profile/addresses';

  /// Full-screen address form (top-level, so Checkout can open it too).
  /// Pops with the saved UserAddress.
  static const addressNew = '/address/new';
  static String addressEdit(String id) => '/address/$id/edit';
  static const profilePaymentMethods = '/profile/payment-methods';

  static const orders = '/orders';
  static const orderDetail = '/orders/:orderId';
  static const orderConfirmation = '/orders/confirmation/:orderId';

  static const checkout = '/checkout';
  static const cart = '/cart';
  static const notifications = '/notifications';
  static const storeLocator = '/store-locator';
  static const referrals = '/referrals';

  /// Debug-only screen gallery (kDebugMode).
  static const devScreens = '/dev/screens';
}
