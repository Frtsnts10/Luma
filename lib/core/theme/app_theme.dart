import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const fontFamily = 'PlusJakartaSans';

  /// Use for every percentage / numeric readout so digits don't jitter.
  static const tabular = [FontFeature.tabularFigures()];

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      surface: AppColors.background,
      primary: AppColors.textPrimary,
      onPrimary: AppColors.background,
      secondary: AppColors.textSecondary,
      surfaceContainerHighest: AppColors.surfaceElevated,
      error: AppColors.offline,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: const ['SF Pro Display', 'Roboto'],
      scaffoldBackgroundColor: AppColors.background,
      splashFactory: InkSparkle.splashFactory,
    );

    final text = base.textTheme.apply(bodyColor: AppColors.textPrimary, displayColor: AppColors.textPrimary);

    return base.copyWith(
      textTheme: text.copyWith(
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.4),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.2),
        labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceElevated,
        modalBackgroundColor: AppColors.surfaceElevated,
        showDragHandle: true,
        dragHandleColor: Color(0x33FFFFFF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: TextStyle(color: AppColors.textPrimary, fontFamily: fontFamily),
        shape: StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusTile),
          borderSide: BorderSide.none,
        ),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.connected : const Color(0xFF3A3A42),
        ),
        thumbColor: WidgetStateProperty.all(Colors.white),
      ),

      dividerColor: AppColors.borderSubtle,
    );
  }
}
