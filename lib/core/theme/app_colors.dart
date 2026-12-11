import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for a CueSheet brightness mode.
@immutable
final class AppColorPalette {
  /// Creates an immutable palette for either Light or Dark mode.
  const AppColorPalette({
    required this.brightness,
    required this.background,
    required this.surfaceCard,
    required this.surfaceSubtle,
    required this.surfaceElevated,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.divider,
    required this.dividerSubtle,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
  });

  /// Theme brightness associated with this palette.
  final Brightness brightness;

  /// Primary scaffold / reading sheet background.
  final Color background;

  /// Elevated card and sheet surface.
  final Color surfaceCard;

  /// Subtle recessed surface for inputs, chips, and containers.
  final Color surfaceSubtle;

  /// Highest-emphasis container surface (navigation bar, active controls).
  final Color surfaceElevated;

  /// Primary high-contrast reading ink.
  final Color inkPrimary;

  /// Secondary muted ink for metadata, captions, and hints.
  final Color inkSecondary;

  /// Primary editorial accent (burgundy/terracotta in light, warm amber/rose in dark).
  final Color primary;

  /// Foreground color rendered on top of [primary].
  final Color onPrimary;

  /// Soft container fill tinted with [primary].
  final Color primaryContainer;

  /// Foreground color rendered on top of [primaryContainer].
  final Color onPrimaryContainer;

  /// Secondary warm accent for chord badges and highlights.
  final Color secondary;

  /// Foreground color rendered on top of [secondary].
  final Color onSecondary;

  /// Soft container fill tinted with [secondary].
  final Color secondaryContainer;

  /// Foreground color rendered on top of [secondaryContainer].
  final Color onSecondaryContainer;

  /// Standard hairline border and divider color.
  final Color divider;

  /// Ultra-subtle separator for dense editorial lists.
  final Color dividerSubtle;

  /// Error status color.
  final Color error;

  /// Foreground color rendered on top of [error].
  final Color onError;

  /// Soft error container background.
  final Color errorContainer;

  /// Foreground color rendered on top of [errorContainer].
  final Color onErrorContainer;

  /// Converts this palette into a Material 3 [ColorScheme].
  ColorScheme toColorScheme() {
    return ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: primaryContainer,
      onPrimaryContainer: onPrimaryContainer,
      secondary: secondary,
      onSecondary: onSecondary,
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: onSecondaryContainer,
      tertiary: secondary,
      onTertiary: onSecondary,
      tertiaryContainer: secondaryContainer,
      onTertiaryContainer: onSecondaryContainer,
      error: error,
      onError: onError,
      errorContainer: errorContainer,
      onErrorContainer: onErrorContainer,
      surface: background,
      onSurface: inkPrimary,
      onSurfaceVariant: inkSecondary,
      outline: divider,
      outlineVariant: dividerSubtle,
      surfaceContainerLowest: surfaceCard,
      surfaceContainerLow: surfaceCard,
      surfaceContainer: surfaceSubtle,
      surfaceContainerHigh: surfaceElevated,
      surfaceContainerHighest: surfaceElevated,
      shadow: const Color(0xFF140F0C),
      scrim: const Color(0xFF0E0B09),
      inverseSurface: inkPrimary,
      onInverseSurface: background,
      inversePrimary: primaryContainer,
    );
  }
}

/// CueSheet warm editorial color palettes for bright sanctuaries and dim rehearsals.
abstract final class AppColors {
  /// Light mode palette: warm parchment paper, ivory cards, deep espresso ink,
  /// and burgundy/terracotta accents.
  static const AppColorPalette light = AppColorPalette(
    brightness: Brightness.light,
    background: Color(0xFFF8F4EC),
    surfaceCard: Color(0xFFFFFDF9),
    surfaceSubtle: Color(0xFFEFE8DA),
    surfaceElevated: Color(0xFFFFFCF7),
    inkPrimary: Color(0xFF1F1916),
    inkSecondary: Color(0xFF5E524A),
    primary: Color(0xFF8C3B2B),
    onPrimary: Color(0xFFFFFBF7),
    primaryContainer: Color(0xFFF3DDD7),
    onPrimaryContainer: Color(0xFF592016),
    secondary: Color(0xFF9A6B2F),
    onSecondary: Color(0xFFFFFDF9),
    secondaryContainer: Color(0xFFF3E6D0),
    onSecondaryContainer: Color(0xFF4C3312),
    divider: Color(0xFFDED3C3),
    dividerSubtle: Color(0xFFEAE1D3),
    error: Color(0xFFB33A3A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFF9E1DF),
    onErrorContainer: Color(0xFF691919),
  );

  /// Dark mode palette: deep warm slate/espresso, elevated charcoal surfaces,
  /// soft cream ink, and warm amber/rose accents.
  static const AppColorPalette dark = AppColorPalette(
    brightness: Brightness.dark,
    background: Color(0xFF161311),
    surfaceCard: Color(0xFF211C19),
    surfaceSubtle: Color(0xFF2A231F),
    surfaceElevated: Color(0xFF26201C),
    inkPrimary: Color(0xFFF5EFE6),
    inkSecondary: Color(0xFFBFB3A6),
    primary: Color(0xFFE5987B),
    onPrimary: Color(0xFF2C120B),
    primaryContainer: Color(0xFF5C281C),
    onPrimaryContainer: Color(0xFFFADFD7),
    secondary: Color(0xFFE0B26B),
    onSecondary: Color(0xFF2A1D08),
    secondaryContainer: Color(0xFF4B381B),
    onSecondaryContainer: Color(0xFFF7E5C6),
    divider: Color(0xFF3C332D),
    dividerSubtle: Color(0xFF2E2722),
    error: Color(0xFFF28B82),
    onError: Color(0xFF3B0B08),
    errorContainer: Color(0xFF631F1A),
    onErrorContainer: Color(0xFFFCDAD7),
  );
}
