/// Spacing, radius and layout sizes used across the app.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Buttons, inputs and labels.
  static const double radiusSm = 10;

  /// Cards.
  static const double radius = 12;

  /// Border of cards, buttons and inputs.
  static const double border = 1.5;

  /// Minimum touch target size.
  static const double minTouch = 44;

  /// Maximum content width for customer pages (one column, also on desktop).
  static const double customerMaxWidth = 560;

  /// Maximum content width for admin pages.
  static const double adminMaxWidth = 1100;

  /// From this width the admin site shows the left sidebar.
  static const double sidebarFrom = 900;
  static const double sidebarWidth = 208;
}
