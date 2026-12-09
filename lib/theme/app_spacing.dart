/// Spacing, radius and layout sizes used across the app.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const double radiusSm = 6;
  static const double radius = 10;
  static const double radiusLg = 14;

  /// Minimum touch target size (WCAG / Material guidance: 44–48 px).
  static const double minTouch = 44;

  /// Maximum content width for customer pages (keeps mobile feel on desktop).
  static const double customerMaxWidth = 720;

  /// Maximum content width for admin pages.
  static const double adminMaxWidth = 1100;
}
