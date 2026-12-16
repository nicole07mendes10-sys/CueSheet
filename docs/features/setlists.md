# Mass Setlists & Service Lineups (`setlists`)

## Purpose & User Flow

The Setlists feature organizes hymns into ordered liturgical and rehearsal lineups (such as Sunday Mass or Friday SATB practice) and lets choir members step sequentially through an entire service inside `HymnReaderScreen` without returning to the list.

### User Flow
1. **Browse Service Lineups (`SetlistsScreen`)**:
   - Tapping the **Setlists** tab in `AppShell`'s bottom `NavigationBar` displays compact cards showing each setlist's service date pill, hymn count, `Asul` title (up to 2 lines), and occasion/choir subtitle.
   - In **Member mode** (default), the view is read-only.
2. **Admin Setlist Management (`SetlistsScreen` & `SetlistDetailScreen`)**:
   - Toggling **Admin** ON in `AppShell` reveals **New Setlist** (`Key('new_setlist_button')`) and delete actions (`Key('delete_setlist_<id>')`, with confirmation dialog) on `SetlistsScreen`.
   - The streamlined **New Setlist** sheet asks only for **Setlist Title** (`Key('new_setlist_title_field')`) and a tap-to-pick **Service Date** field (`Key('setlist_date_picker_field')` opening a warm-themed `showDatePicker(...)` calendar defaulting to the upcoming Sunday and formatting e.g. `Sun, Dec 20, 2026`). Legacy `subtitle` data stays backward-compatible when present.
   - Opening a setlist shows its ordered hymn entries resolved live from `HymnbookController` (order badge, `LiturgicalSlot` pill, `#Number · p. Page` reference, saved transposed key badge `Key: <EffectiveKey>` when `transposeSemitones != 0`, `Asul` title, `Beat · Tempo · Count · Chord` summary, and optional `choirNote`).
   - When Admin Mode is ON inside `SetlistDetailScreen`, admins can drag-to-reorder rows (`ReorderableListView.builder`), remove entries, and tap **Add Hymn** (`Key('setlist_add_hymn_button')`) to open `SetlistEntryPickerSheet` (with `LiturgicalSlot` chips, optional choir note, and live searchable hymn list).
   - Admins browsing a hymn directly from the Hymnbook can also tap **Add to Setlist** (`Key('add_to_setlist_button')`) in `HymnReaderScreen`'s `AppBar` to append the current hymn into any existing setlist.
3. **Live Mass Cue Stepping & Per-Setlist Saved Key (`HymnReaderScreen`)**:
   - Tapping any entry in `SetlistDetailScreen` opens `HymnReaderScreen` initialized at that entry's saved `transposeSemitones` (without changing the master hymn in Hymnbook), with:
     - A highlighted choir note banner (`_SetlistChoirNoteBanner`) when `choirNote` is present.
     - A bottom service cue bar (`_SetlistCueBar`) showing `X of N · <Slot>` with **Prev** (`Key('cue_prev_button')`) and **Next** (`Key('cue_next_button')`) controls that load each cue's own saved key as you step.
     - A **Save Key** button (`Key('reader_save_setlist_key_button')`, Admin Mode) inside `_TransposeControlBar` whenever the active transpose differs from the setlist entry's saved offset, switching to a **"Saved for Setlist"** badge (`Key('reader_saved_setlist_key_badge')`) once saved.
4. **In-App PDF Preview, 1-Tap Forward, and Print (All Roles)**:
   - Tapping **Download PDF** (`Key('setlist_export_pdf_button')`) in `SetlistDetailScreen`'s `AppBar` (available to both Member and Admin modes) opens `_SetlistPdfExportSheet` (`Key('setlist_pdf_export_sheet')`).
   - Users select **Lyrics Only** (`Key('pdf_version_lyrics_only')`) or **Chords & Lyrics** (`Key('pdf_version_chords_and_lyrics')`, default, using each entry's saved transposition), toggle **Include Musical Cues** (`Key('pdf_include_cues_switch')`, default ON for Beat, Tempo, Count, Key & choir note), and tap **Download & Preview PDF** (`Key('pdf_download_confirm_button')`).
   - `SetlistPdfGenerator` outputs a print-friendly A4 PDF (banner, Order of Service summary, Proper headers, aligned chord-over-lyric wraps, Latin-1 safe Helvetica fonts, and `Page X of Y` footers) saved via `LocalPdfExportService` into `<documents>/CueSheet_PDFs/<Title>_Chords.pdf` or `_Lyrics.pdf` (surfaced in iOS Files via `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` in `ios/Runner/Info.plist`), then immediately pushes `SetlistPdfPreviewScreen` (`Key('setlist_pdf_preview_screen')`).
   - `SetlistPdfPreviewScreen` renders a saved confirmation strip (`Key('pdf_preview_saved_banner')`), an in-app A4 `PdfPreview` viewer (`package:printing`), and `AppBar` **Forward** (`Key('pdf_preview_share_button')` -> `Printing.sharePdf`) and **Print** (`Key('pdf_preview_print_button')` -> `Printing.layoutPdf`) buttons backed by `PdfPreviewActionService`.
5. **Hymn Setlist History (`HymnReaderScreen` -> `SetlistDetailScreen`)**:
   - Inside `HymnReaderScreen`, the `AppBar` displays `Key('reader_setlist_history_button')` (with a live count badge `Key('reader_setlist_history_badge')` when 1+ setlists contain the hymn, backed by `buildHymnUsageHistory`).
   - Tapping the icon opens `HymnSetlistHistorySheet` (`Key('hymn_setlist_history_sheet')`), showing a clean empty state when unused or chronologically sorted setlist cards (`Key('hymn_history_item_<setlistId>')`, newest `serviceDate` first, breaking equal/null ties by recency) with calendar badge, service date, slot pills, `2x` count for duplicate placements, and transposed `Key` labels when `transposeSemitones != 0`. Tapping any card pops the sheet and pushes `SetlistDetailScreen`.

## Key Widgets, State, and Data Models

### Files
- `lib/features/setlists/domain/hymn_usage_history.dart`
- `lib/features/setlists/domain/setlist.dart`
- `lib/features/setlists/domain/setlist_pdf_generator.dart`
- `lib/features/setlists/data/setlist_repository.dart`
- `lib/features/setlists/application/setlist_controller.dart`
- `lib/features/setlists/presentation/setlists_screen.dart`
- `lib/features/setlists/presentation/setlist_detail_screen.dart`
- `lib/features/setlists/presentation/setlist_pdf_preview_screen.dart`
- `lib/features/setlists/presentation/widgets/setlist_entry_picker_sheet.dart`
- `lib/core/services/pdf_export_service.dart`
- `lib/core/services/pdf_preview_action_service.dart`
- `lib/core/navigation/app_shell.dart`
- `lib/features/hymnbook/presentation/hymn_reader_screen.dart`

### Data Models & State
- **`LiturgicalSlot`** (`enum`): `entrance`, `penitential`, `gloria`, `psalm`, `offertory`, `communion`, `recessional`, `rehearsal`.
- **`SetlistEntry`** (`@immutable final class`): Holds `id`, `hymnId`, `slot` (`LiturgicalSlot`), optional `choirNote` (`String?`), and `transposeSemitones` (`-6..6`, defaulting safely to `0` for backward-compatible JSON). Also pairs with `resolveEffectiveKeyLabel(Hymn, int)` for formatted key pills (`C (-2)`, `F#m (+2)`, `+2 st`).
- **`ServiceSetlist`** (`@immutable final class`): Holds `id`, `title`, `serviceDate`, `subtitle`, and unmodifiable `entries` (`List<SetlistEntry>`).
- **`SetlistController`** (`ChangeNotifier`): Owned by `_AppShellState` alongside `HymnbookController`; starts empty on fresh installs (never seeding hardcoded placeholder setlists), loads and persists user setlists offline via `SetlistRepository` (`LocalJsonSetlistRepository` -> `cuesheet_setlists.json`, running `cleanLegacySampleSetlists` on load to remove uncustomized legacy default setlists and strip stale `legacySampleHymnIds` entry references while strictly preserving all user-created setlists), and exposes `load`, `createSetlist`, `deleteSetlist`, `addEntry`, `removeEntry`, `reorderEntry`, `updateEntryTranspose`, and `findById`.
- **`PdfPreviewActionService` / `PrintingPdfPreviewActionService` & `SetlistPdfPreviewScreen`**: Abstracts `Printing.sharePdf` (Forward) and `Printing.layoutPdf` (Print) behind an injectable interface, catches `MissingPluginException` / `PlatformException` safely with `SnackBar` feedback, and displays a warm-themed A4 `PdfPreview` inside the app.
- **`HymnUsageRecord` / `buildHymnUsageHistory` / `parseSetlistServiceDate`**: Pure Dart history resolver grouping matching `SetlistEntry` slots per setlist, parsing standard (`Sun, Dec 20, 2026`), legacy (`Sun, Dec 13`), and ISO dates without external packages, and sorting newest service dates first (falling back to setlist list order for equal/unparseable dates).

## Edge Cases & Error Handling

- **Live Hymn Edits**: `SetlistDetailScreen` and `HymnReaderScreen` listen to `Listenable.merge([setlistController, hymnbookController])`, so editing a hymn's Tempo, Beats, Counts, Key, or Chords reflects immediately inside any setlist containing that hymn.
- **Missing Referenced Hymn**: If an entry's `hymnId` cannot be found in `HymnbookController`, `SetlistDetailScreen` renders a non-interactive `"Hymn unavailable (<id>)"` row and `HymnReaderScreen` shows a safe fallback while keeping the Prev/Next cue bar functional.
- **Empty Setlist / Deleted Setlist**: `SetlistDetailScreen` shows a dedicated empty-state prompt (with an `Add Hymn` button when Admin Mode is ON) and handles missing setlists gracefully.
- **Boundary Cue Navigation**: `Prev` disables at index `0`, `Next` disables at the final entry, and `_currentEntryIndex` clamps safely if entries are removed while reading.
- **Missing Share/Print Plugin / Platform Errors**: `SetlistPdfPreviewScreen` guards concurrent action taps and catches `MissingPluginException`, `PlatformException`, and unexpected errors cleanly with non-fatal floating `SnackBar` notices.
- **Keyboard Dismissal**: `_NewSetlistSheet` and `SetlistEntryPickerSheet` dismiss focus on tap-outside (`GestureDetector(behavior: HitTestBehavior.translucent)` / `onTapOutside`), search submission, and list/sheet drag (`ScrollViewKeyboardDismissBehavior.onDrag`).

## Verification Checklist

- [x] `flutter analyze` passes with zero issues and no `dynamic` types.
- [x] `flutter test` passes (`test/setlists_test.dart`, `test/hymnbook_test.dart`, and `test/widget_test.dart` covering sample setlist display, Admin-gated create/reorder/delete vs. Member read-only view, adding via picker and `HymnReaderScreen`, live hymn edit propagation, Next/Prev cue stepping, per-setlist saved key transposition, downloadable Setlist PDF generation/storage, in-app `SetlistPdfPreviewScreen` with Forward & Print actions and safe error handling, and Hymn Setlist History parsing, sorting, badge count, empty/populated sheet, and `SetlistDetailScreen` navigation).
- [ ] Visual check on iOS Simulator (Light & Dark modes): `SetlistsScreen` compact cards, `SetlistDetailScreen` drag reordering and choir note boxes, `SetlistEntryPickerSheet` keyboard dismissal, and `HymnReaderScreen` bottom cue bar (`1 of 4 · Entrance`).
