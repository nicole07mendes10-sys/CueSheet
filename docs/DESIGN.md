# CueSheet — Design System & UX Specification

CueSheet uses a warm, print-inspired editorial aesthetic implemented in [`lib/core/theme/`](../lib/core/theme/). Every screen and component must support both Light and Dark themes through `Theme.of(context)` / `ColorScheme` tokens—never hardcoded colors.

## 1. Color Tokens (`app_colors.dart`)

### Light Mode — Sanctuary View (`AppColors.light`)
| Token | Hex | Role |
| :--- | :--- | :--- |
| `background` | `#F8F4EC` | Warm parchment paper scaffold background |
| `surfaceCard` | `#FFFDF9` | Crisp ivory card and sheet surface |
| `surfaceSubtle` | `#EFE8DA` | Recessed sand surface for inputs and badges |
| `surfaceElevated` | `#FFFCF7` | Bottom navigation bar & elevated surfaces |
| `inkPrimary` | `#1F1916` | Deep espresso/charcoal primary ink |
| `inkSecondary` | `#5E524A` | Warm umber metadata, captions, and hints |
| `primary` | `#8C3B2B` | Warm burgundy/terracotta accent & inline chords |
| `onPrimary` | `#FFFBF7` | Foreground on primary buttons |
| `primaryContainer` | `#F3DDD7` | Active filter chip / nav indicator fill |
| `onPrimaryContainer` | `#592016` | Foreground on primary container |
| `secondary` | `#9A6B2F` | Warm brass accent |
| `onSecondary` | `#FFFDF9` | Foreground on secondary |
| `secondaryContainer` | `#F3E6D0` | `Key of ...` pill background |
| `onSecondaryContainer` | `#4C3312` | `Key of ...` pill text |
| `divider` | `#DED3C3` | Input and card outline |
| `dividerSubtle` | `#EAE1D3` | Hairline card/list divider |
| `error` | `#B33A3A` | Validation & destructive error state |
| `onError` | `#FFFFFF` | Foreground on error |
| `errorContainer` | `#F9E1DF` | Soft error container |
| `onErrorContainer` | `#691919` | Foreground on error container |

### Dark Mode — Rehearsal View (`AppColors.dark`)
| Token | Hex | Role |
| :--- | :--- | :--- |
| `background` | `#161311` | Deep warm espresso/slate scaffold background |
| `surfaceCard` | `#211C19` | Elevated charcoal card surface |
| `surfaceSubtle` | `#2A231F` | Recessed charcoal surface for inputs and badges |
| `surfaceElevated` | `#26201C` | Bottom navigation bar & elevated surfaces |
| `inkPrimary` | `#F5EFE6` | Soft cream reading ink |
| `inkSecondary` | `#BFB3A6` | Warm taupe metadata and secondary labels |
| `primary` | `#E5987B` | Warm amber/rose primary accent & inline chords |
| `onPrimary` | `#2C120B` | Foreground on primary buttons |
| `primaryContainer` | `#5C281C` | Active filter chip / nav indicator fill |
| `onPrimaryContainer` | `#FADFD7` | Foreground on primary container |
| `secondary` | `#E0B26B` | Warm gold accent |
| `onSecondary` | `#2A1D08` | Foreground on secondary |
| `secondaryContainer` | `#4B381B` | `Key of ...` pill background |
| `onSecondaryContainer` | `#F7E5C6` | `Key of ...` pill text |
| `divider` | `#3C332D` | Input and card outline |
| `dividerSubtle` | `#2E2722` | Hairline card/list divider |
| `error` | `#F28B82` | Validation & destructive error state |
| `onError` | `#3B0B08` | Foreground on error |
| `errorContainer` | `#631F1A` | Soft error container |
| `onErrorContainer` | `#FCDAD7` | Foreground on error container |

## 2. Typography (`app_typography.dart`)
Powered by `google_fonts`:
- **`Asul`** (`GoogleFonts.asulTextTheme()`): Display, headings, and hymn titles (`displayLarge` 34px, `displayMedium` 26px, `displaySmall` 23px, `headlineLarge` 22px, `headlineMedium` 19px, `headlineSmall` 17px, `titleLarge` 17px).
- **`Plus Jakarta Sans`** (`GoogleFonts.plusJakartaSansTextTheme()`): Body copy, metadata, UI controls, and chord badges (`titleMedium` 15px, `titleSmall` 13.5px, `bodyLarge` 15px / 1.55 line height, `bodyMedium` 13.5px, `bodySmall` 11.5px, `labelLarge` 13.5px, `labelMedium` 11.5px, `labelSmall` 10.5px).
- **`AppTypography.chordStyle(Color)`**: `Plus Jakarta Sans` 12px `w700` (`height: 1.2`, `letterSpacing: 0.25`) for inline `[Chord]` markers and `Key of ...` pills.

## 3. Compact Mobile Layout & Density Rules
- **AppBar & Navigation:** Material 3 (`useMaterial3: true`), `NavigationBarThemeData` height `64`, 2 bottom tabs (`Hymnbook`, `Setlists`) in `AppShell`.
- **Search & Filter Row:** Dense `InputDecoration` (`isDense: true`, vertical padding `9–11`), horizontal chip strip height `36` with `VisualDensity.compact` `FilterChip`s.
- **Hymn Index Cards:** `16px` rounded `Card`s (`12px` horizontal, `11px` vertical padding), `40×40` hymn number badge, compact `Key of X` pill, `8px` spacing between cards.

## 4. No-Truncation Hymn Title Rules
- Hymn titles in `HymnbookScreen` use `16px` `Asul` (`height: 1.22`) with `maxLines: 2` and `TextOverflow.ellipsis` so longer titles (e.g., *"All Creatures of Our God and King"*, *"Make Me a Channel of Your Peace"*) wrap cleanly across two lines instead of clipping on the first line.
- Inside `HymnReaderScreen`, hymn titles render at `displayMedium` (`26px`) with unlimited lines so full titles are always readable.

## 5. Keyboard Dismissal UX Rules
- **Search Inputs:** Configure `textInputAction: TextInputAction.search`, `onSubmitted` unfocus, and `onTapOutside` unfocus, plus a `GestureDetector(behavior: HitTestBehavior.translucent)` wrapper on the screen body so tapping empty areas dismisses the keyboard without blocking chip or row taps.
- **Scrollable Lists & Forms:** Every scrollable hymn list (`ListView.separated`) and multi-field form (`SingleChildScrollView`) must set `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag`.
- **Multi-Field Forms:** Prefer wrapping the form `Scaffold` in a translucent `GestureDetector` rather than unconditional `onTapOutside` on individual fields so focus transitions smoothly between adjacent `TextFormField`s.
