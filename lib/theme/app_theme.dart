import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// The central Flutter theme. Fonts are bundled in assets/fonts.
class AppTheme {
  AppTheme._();

  /// Brand name and page titles only.
  static const titleFont = 'Berkshire Swash';

  /// Everything else (400, 500 and 600).
  static const bodyFont = 'Fredoka';

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      // Otherwise buttons and fields are 8 px smaller on a computer than on an iPad.
      visualDensity: VisualDensity.standard,
      fontFamily: bodyFont,
      colorScheme: const ColorScheme.light(
        primary: AppColors.olive,
        onPrimary: Colors.white,
        secondary: AppColors.darkGreen,
        onSecondary: Colors.white,
        surface: AppColors.card,
        onSurface: AppColors.text,
        onSurfaceVariant: AppColors.muted,
        outline: AppColors.muted,
        outlineVariant: AppColors.line,
        error: AppColors.red,
        onError: Colors.white,
      ),
      canvasColor: AppColors.card,
      scaffoldBackgroundColor: AppColors.paper,
    );

    const heading = TextStyle(fontWeight: FontWeight.w600, color: AppColors.darkGreen, height: 1.3, letterSpacing: 0);
    const title = TextStyle(fontFamily: titleFont, fontWeight: FontWeight.w400, color: AppColors.darkGreen, height: 1.2, letterSpacing: 0);
    const body = TextStyle(fontSize: 16, color: AppColors.text, height: 1.4, letterSpacing: 0);
    final text = TextTheme(
      headlineMedium: title.copyWith(fontSize: 32),
      headlineSmall: title.copyWith(fontSize: 26),
      titleLarge: heading.copyWith(fontSize: 22),
      titleMedium: heading.copyWith(fontSize: 18),
      titleSmall: heading.copyWith(fontSize: 18),
      bodyLarge: body,
      bodyMedium: body,
      bodySmall: body.copyWith(fontSize: 14, color: AppColors.muted),
      labelLarge: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0),
      labelMedium: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text, letterSpacing: 0),
      labelSmall: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.muted, letterSpacing: 0),
    );

    const button = TextStyle(fontFamily: bodyFont, fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0);
    final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusSm));
    const greenSide = BorderSide(color: AppColors.darkGreen, width: AppSpacing.border);
    const minSize = Size(AppSpacing.minTouch, 48);

    OutlineInputBorder input(Color color, [double width = AppSpacing.border]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          borderSide: BorderSide(color: color, width: width),
        );
    Color onOff(Set<WidgetState> s, Color on, Color off) => s.contains(WidgetState.selected) ? on : off;

    return base.copyWith(
      textTheme: base.textTheme.merge(text),
      dividerColor: AppColors.line,
      dividerTheme: const DividerThemeData(color: AppColors.line, space: 1, thickness: 1),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          side: greenSide,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radius), side: greenSide),
        titleTextStyle: heading.copyWith(fontFamily: bodyFont, fontSize: 22),
        contentTextStyle: body.copyWith(fontFamily: bodyFont),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.card,
        side: greenSide,
        shape: rounded,
        labelStyle: button.copyWith(fontSize: 15, color: AppColors.darkGreen),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.olive,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.text,
          elevation: 0,
          minimumSize: minSize,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          textStyle: button.copyWith(fontSize: 17),
          shape: rounded,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkGreen,
          backgroundColor: AppColors.card,
          disabledForegroundColor: AppColors.muted,
          minimumSize: minSize,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          side: greenSide,
          textStyle: button,
          shape: rounded,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.darkGreen,
          minimumSize: minSize,
          textStyle: button.copyWith(decoration: TextDecoration.underline),
          shape: rounded,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: const TextStyle(color: AppColors.muted),
        labelStyle: const TextStyle(color: AppColors.muted),
        floatingLabelStyle: const TextStyle(color: AppColors.darkGreen, fontWeight: FontWeight.w600),
        helperStyle: const TextStyle(fontSize: 14, color: AppColors.muted),
        counterStyle: const TextStyle(fontSize: 14, color: AppColors.muted),
        border: input(AppColors.muted),
        enabledBorder: input(AppColors.muted),
        disabledBorder: input(AppColors.line),
        focusedBorder: input(AppColors.darkGreen, 2.5),
        errorBorder: input(AppColors.red),
        focusedErrorBorder: input(AppColors.red, 2.5),
        errorStyle: const TextStyle(fontSize: 14, color: AppColors.red, fontWeight: FontWeight.w600),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => onOff(s, AppColors.darkGreen, AppColors.muted)),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => onOff(s, AppColors.darkGreen, Colors.transparent)),
        side: const BorderSide(color: AppColors.muted, width: AppSpacing.border),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => onOff(s, Colors.white, AppColors.muted)),
        trackColor: WidgetStateProperty.resolveWith((s) => onOff(s, AppColors.olive, AppColors.paper)),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) => onOff(s, AppColors.olive, AppColors.muted)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: rounded,
        backgroundColor: AppColors.darkGreen,
        actionTextColor: AppColors.yellow,
        contentTextStyle: body.copyWith(fontFamily: bodyFont, color: Colors.white),
      ),
      // Visible keyboard focus (accessibility).
      focusColor: AppColors.darkGreen.withValues(alpha: 0.16),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.darkGreen),
    );
  }
}
