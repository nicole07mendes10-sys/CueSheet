# Theme & Editorial Design System (`theme`)

## Purpose & User Flow

CueSheet's design system provides a warm, print-inspired editorial aesthetic optimized for choir members reading hymn sheets in two contrasting environments: bright daylight sanctuaries (**Light Mode**) and dimly lit rehearsals (**Dark Mode**).

### User Flow
1. The app launches via `CueSheetApp` in Light Mode (`ThemeMode.light`) by default, rendering the warm parchment palette (`AppColors.light`), `Asul` headings/hymn titles, and `Plus Jakarta Sans` body/chord typography.
2. In the preview shell (`ThemePreviewScreen`), the user sees:
   - An editorial hymn card previewing `Asul` titles alongside `Plus Jakarta Sans` chords and lyrics.
   - Styled Material 3 `TextField`, `ElevatedButton`, and bottom `NavigationBar` controls.
   - A typography specimen section and semantic color swatch grid.
3. Tapping the theme toggle icon button (`Key('theme_toggle_button')`) in the `AppBar` calls `_CueSheetAppState._toggleTheme()`, switching `CueSheetApp` between `AppTheme.lightTheme` and `AppTheme.darkTheme`.
4. All surfaces, inks, dividers, inputs, buttons, and navigation items react immediately to the active `ThemeData`.

## Key Widgets, State, and Data Models

### Files
- `lib/core/theme/app_colors.dart`
- `lib/core/theme/app_typography.dart`
- `lib/core/theme/app_theme.dart`
- `lib/core/theme/theme_preview_screen.dart`
- `lib/main.dart`

### Data Models & Tokens
- **`AppColorPalette`** (`@immutable final class`): Strictly typed container holding semantic tokens (`brightness`, `background`, `surfaceCard`, `surfaceSubtle`, `surfaceElevated`, `inkPrimary`, `inkSecondary`, `primary`, `onPrimary`, `primaryContainer`, `onPrimaryContainer`, `secondary`, `onSecondary`, `secondaryContainer`, `onSecondaryContainer`, `divider`, `dividerSubtle`, `error`, `onError`, `errorContainer`, `onErrorContainer`) and `toColorScheme()` returning a Material 3 `ColorScheme`.
- **`AppColors`**:
  - `AppColors.light`: Parchment background (`#F8F4EC`), ivory cards (`#FFFDF9`), subtle sand surface (`#EFE8DA`), espresso ink (`#1F1916`), muted umber ink (`#5E524A`), burgundy/terracotta accent (`#8C3B2B`), warm brass secondary (`#9A6B2F`), sand divider (`#DED3C3`).
  - `AppColors.dark`: Deep slate/espresso background (`#161311`), elevated charcoal card (`#211C19`), subtle surface (`#2A231F`), soft cream ink (`#F5EFE6`), warm taupe ink (`#BFB3A6`), warm amber/rose accent (`#E5987B`), warm gold secondary (`#E0B26B`), charcoal-taupe divider (`#3C332D`).
- **`AppTypography`**:
  - `buildTextTheme(AppColorPalette)`: Configures `GoogleFonts.asulTextTheme()` for `display*`, `headline*`, and `titleLarge` (hymn titles), and `GoogleFonts.plusJakartaSansTextTheme()` for `titleMedium`, `titleSmall`, `body*`, and `label*`.
  - `chordStyle(Color)`: Bold `Plus Jakarta Sans` style calibrated for chord symbols and key badges.
- **`AppTheme`**:
  - Exposes `AppTheme.lightTheme` and `AppTheme.darkTheme` with `useMaterial3: true` and themed `AppBarThemeData`, `CardThemeData`, `DividerThemeData`, `InputDecorationThemeData`, `ElevatedButtonThemeData`, and `NavigationBarThemeData`.

### State & Widgets
- **`CueSheetApp`** (`StatefulWidget` in `lib/main.dart`): Holds `_themeMode` (`ThemeMode`) and toggles between Light and Dark themes.
- **`ThemePreviewScreen`** (`StatefulWidget` in `lib/core/theme/theme_preview_screen.dart`): Holds `_selectedNavIndex` (`int`) for testing `NavigationBar` states and displays the editorial hymn card, controls, typography specimen, and color swatches.

## Edge Cases & Error Handling

- **Offline Font Loading (`google_fonts`)**: When network access is unavailable or `GoogleFonts.config.allowRuntimeFetching` is `false` (such as offline rehearsals before font caching or automated widget tests), Flutter gracefully falls back to the platform default font without throwing uncaught layout exceptions. Future stages can bundle `.ttf` assets under `google_fonts/` for 100% offline first-launch guarantees.
- **Small / Narrow Viewports**: `ThemePreviewScreen` uses a scrollable `ListView`, `Wrap` for color swatches, and `Expanded` with `TextOverflow.ellipsis` inside swatch chips so labels never overflow on compact phone widths (e.g., iPhone SE) or larger dynamic text sizes.
- **High-Contrast Readability**: Both `AppColors.light` and `AppColors.dark` pair primary inks (`#1F1916` on `#F8F4EC` / `#FFFDF9`, and `#F5EFE6` on `#161311` / `#211C19`) with high luminance contrast for glare-heavy sanctuaries and dark rehearsal rooms.

## Verification Checklist

- [x] `flutter analyze` passes with zero issues and no `dynamic` types.
- [x] `flutter test` passes (`test/widget_test.dart` verifies Light/Dark brightness switching on tap).
- [ ] Visual check on iOS Simulator (Light Mode): Warm parchment background, ivory card borders, `Asul` hymn title, `Plus Jakarta Sans` chords/lyrics, focused `TextField` border, `ElevatedButton`, and `NavigationBar` indicator render cleanly.
- [ ] Visual check on iOS Simulator (Dark Mode): Tapping the `AppBar` moon/sun button switches cleanly to deep espresso background, charcoal cards, cream ink, and warm amber/rose accents without harsh pure-white glare.
