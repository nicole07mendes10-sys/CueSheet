import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Editorial typography scale pairing `Asul` for headings/hymn titles
/// with `Plus Jakarta Sans` for body copy, chord labels, and UI controls.
abstract final class AppTypography {
  /// Builds the full Material [TextTheme] configured for [palette].
  static TextTheme buildTextTheme(AppColorPalette palette) {
    final TextTheme asulTheme = GoogleFonts.asulTextTheme();
    final TextTheme jakartaTheme = GoogleFonts.plusJakartaSansTextTheme();

    final Color primaryInk = palette.inkPrimary;
    final Color secondaryInk = palette.inkSecondary;

    return jakartaTheme.copyWith(
      displayLarge: asulTheme.displayLarge?.copyWith(
        color: primaryInk,
        fontSize: 34,
        fontWeight: FontWeight.w700,
        height: 1.15,
        letterSpacing: -0.4,
      ),
      displayMedium: asulTheme.displayMedium?.copyWith(
        color: primaryInk,
        fontSize: 26,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.25,
      ),
      displaySmall: asulTheme.displaySmall?.copyWith(
        color: primaryInk,
        fontSize: 23,
        fontWeight: FontWeight.w700,
        height: 1.22,
      ),
      headlineLarge: asulTheme.headlineLarge?.copyWith(
        color: primaryInk,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.24,
      ),
      headlineMedium: asulTheme.headlineMedium?.copyWith(
        color: primaryInk,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      headlineSmall: asulTheme.headlineSmall?.copyWith(
        color: primaryInk,
        fontSize: 17,
        fontWeight: FontWeight.w400,
        height: 1.28,
      ),
      titleLarge: asulTheme.titleLarge?.copyWith(
        color: primaryInk,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      titleMedium: jakartaTheme.titleMedium?.copyWith(
        color: primaryInk,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.35,
        letterSpacing: 0.1,
      ),
      titleSmall: jakartaTheme.titleSmall?.copyWith(
        color: secondaryInk,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        height: 1.32,
        letterSpacing: 0.1,
      ),
      bodyLarge: jakartaTheme.bodyLarge?.copyWith(
        color: primaryInk,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.55,
      ),
      bodyMedium: jakartaTheme.bodyMedium?.copyWith(
        color: primaryInk,
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodySmall: jakartaTheme.bodySmall?.copyWith(
        color: secondaryInk,
        fontSize: 11.5,
        fontWeight: FontWeight.w400,
        height: 1.35,
      ),
      labelLarge: jakartaTheme.labelLarge?.copyWith(
        color: primaryInk,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.2,
      ),
      labelMedium: jakartaTheme.labelMedium?.copyWith(
        color: secondaryInk,
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.3,
      ),
      labelSmall: jakartaTheme.labelSmall?.copyWith(
        color: secondaryInk,
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.35,
      ),
    );
  }

  /// Dedicated style for inline chord symbols and key badges.
  static TextStyle chordStyle(Color color) {
    return GoogleFonts.plusJakartaSans(
      color: color,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      height: 1.2,
      letterSpacing: 0.25,
    );
  }
}
