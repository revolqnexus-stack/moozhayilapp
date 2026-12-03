/// Corner radius tokens.
///
/// The system uses ONE corner radius: 12. Every named token below resolves to
/// it so existing call sites stay consistent. [full] is reserved for true
/// circles (dots, avatars, count badges).
abstract final class AppRadius {
  static const double base = 12.0;

  static const double xs = base;
  static const double sm = base;
  static const double md = base;
  static const double lg = base;
  static const double xl = base;
  static const double full = 999.0;

  static const double card = base;
  static const double button = base;
  static const double chip = base;
  static const double input = base;
  static const double bottomSheet = base;
  static const double productImage = base;
  static const double showcaseCard = base;
  static const double thumbnail = base;
  static const double field = base;
}
