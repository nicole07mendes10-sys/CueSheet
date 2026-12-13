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

## Key Widgets, State, and Data Models

### Files
- `lib/features/setlists/domain/setlist.dart`
- `lib/features/setlists/data/sample_setlists.dart`
- `lib/features/setlists/data/setlist_repository.dart`
- `lib/features/setlists/application/setlist_controller.dart`
- `lib/features/setlists/presentation/setlists_screen.dart`
- `lib/features/setlists/presentation/setlist_detail_screen.dart`
- `lib/features/setlists/presentation/widgets/setlist_entry_picker_sheet.dart`
- `lib/core/navigation/app_shell.dart`
- `lib/features/hymnbook/presentation/hymn_reader_screen.dart`

### Data Models & State
- **`LiturgicalSlot`** (`enum`): `entrance`, `penitential`, `gloria`, `psalm`, `offertory`, `communion`, `recessional`, `rehearsal`.
- **`SetlistEntry`** (`@immutable final class`): Holds `id`, `hymnId`, `slot` (`LiturgicalSlot`), optional `choirNote` (`String?`), and `transposeSemitones` (`-6..6`, defaulting safely to `0` for backward-compatible JSON). Also pairs with `resolveEffectiveKeyLabel(Hymn, int)` for formatted key pills (`C (-2)`, `F#m (+2)`, `+2 st`).
- **`ServiceSetlist`** (`@immutable final class`): Holds `id`, `title`, `serviceDate`, `subtitle`, and unmodifiable `entries` (`List<SetlistEntry>`).
- **`sampleSetlists`**: Offline seed setlists (`Sunday 9:00 AM Mass` and `Friday Evening Rehearsal`) referencing `sampleHymns`.
- **`SetlistController`** (`ChangeNotifier`): Owned by `_AppShellState` alongside `HymnbookController`; loads and persists setlists offline via `SetlistRepository` (`LocalJsonSetlistRepository` -> `cuesheet_setlists.json`, falling back to `sampleSetlists` on first launch or corruption) and exposes `load`, `createSetlist`, `deleteSetlist`, `addEntry`, `removeEntry`, `reorderEntry`, `updateEntryTranspose`, and `findById`.

## Edge Cases & Error Handling

- **Live Hymn Edits**: `SetlistDetailScreen` and `HymnReaderScreen` listen to `Listenable.merge([setlistController, hymnbookController])`, so editing a hymn's Tempo, Beats, Counts, Key, or Chords reflects immediately inside any setlist containing that hymn.
- **Missing Referenced Hymn**: If an entry's `hymnId` cannot be found in `HymnbookController`, `SetlistDetailScreen` renders a non-interactive `"Hymn unavailable (<id>)"` row and `HymnReaderScreen` shows a safe fallback while keeping the Prev/Next cue bar functional.
- **Empty Setlist / Deleted Setlist**: `SetlistDetailScreen` shows a dedicated empty-state prompt (with an `Add Hymn` button when Admin Mode is ON) and handles missing setlists gracefully.
- **Boundary Cue Navigation**: `Prev` disables at index `0`, `Next` disables at the final entry, and `_currentEntryIndex` clamps safely if entries are removed while reading.
- **Keyboard Dismissal**: `_NewSetlistSheet` and `SetlistEntryPickerSheet` dismiss focus on tap-outside (`GestureDetector(behavior: HitTestBehavior.translucent)` / `onTapOutside`), search submission, and list/sheet drag (`ScrollViewKeyboardDismissBehavior.onDrag`).

## Verification Checklist

- [x] `flutter analyze` passes with zero issues and no `dynamic` types.
- [x] `flutter test` passes (`test/setlists_test.dart`, `test/hymnbook_test.dart`, and `test/widget_test.dart` covering sample setlist display, Admin-gated create/reorder/delete vs. Member read-only view, adding via picker and `HymnReaderScreen`, live hymn edit propagation, and Next/Prev cue stepping).
- [ ] Visual check on iOS Simulator (Light & Dark modes): `SetlistsScreen` compact cards, `SetlistDetailScreen` drag reordering and choir note boxes, `SetlistEntryPickerSheet` keyboard dismissal, and `HymnReaderScreen` bottom cue bar (`1 of 4 · Entrance`).
