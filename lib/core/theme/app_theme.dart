import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Material 3 theme factory exposing CueSheet's Light and Dark editorial themes.
abstract final class AppTheme {
  static const double _cardRadius = 16;
  static const double _controlRadius = 12;

  /// Warm parchment editorial theme for bright sanctuaries and daylight use.
  static ThemeData get lightTheme => _buildTheme(AppColors.light);

  /// Deep espresso/slate theme for dimly lit rehearsals and evening services.
  static ThemeData get darkTheme => _buildTheme(AppColors.dark);

  static ThemeData _buildTheme(AppColorPalette palette) {
    final ColorScheme colorScheme = palette.toColorScheme();
    final TextTheme textTheme = AppTypography.buildTextTheme(palette);

    final OutlineInputBorder baseInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_controlRadius),
      borderSide: BorderSide(color: palette.divider, width: 1),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: palette.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      cardColor: palette.surfaceCard,
      dividerColor: palette.divider,
      textTheme: textTheme,
      appBarTheme: AppBarThemeData(
        backgroundColor: palette.background,
        foregroundColor: palette.inkPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: palette.inkPrimary),
      ),
      cardTheme: CardThemeData(
        color: palette.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_cardRadius),
          side: BorderSide(color: palette.dividerSubtle, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.dividerSubtle,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: palette.surfaceSubtle,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: palette.inkSecondary),
        labelStyle: textTheme.labelMedium?.copyWith(color: palette.inkSecondary),
        border: baseInputBorder,
        enabledBorder: baseInputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
          borderSide: BorderSide(color: palette.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
          borderSide: BorderSide(color: palette.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_controlRadius),
          borderSide: BorderSide(color: palette.error, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          disabledBackgroundColor: palette.surfaceSubtle,
          disabledForegroundColor: palette.inkSecondary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          minimumSize: const Size(0, 48),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_controlRadius),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 64,
        indicatorColor: palette.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((
          Set<WidgetState> states,
        ) {
          final bool isSelected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            color: isSelected ? palette.primary : palette.inkSecondary,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((
          Set<WidgetState> states,
        ) {
          final bool isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? palette.primary : palette.inkSecondary,
            size: 24,
          );
        }),
      ),
    );
  }
}
