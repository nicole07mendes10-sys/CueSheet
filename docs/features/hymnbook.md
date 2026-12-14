# Hymnbook Index, Search, Reader & Admin Management (`hymnbook`)

## Purpose & User Flow

The Hymnbook feature is CueSheet's core offline-first hymnal directory, music-stand reader, and choir admin editor. It allows members to browse, search, and read hymns with toggleable chords and per-hymn reference audio clips, while choir admins can create or update hymns directly in the app.

### User Flow
1. **Compact Hymnbook Index (`AppShell` -> `HymnbookScreen`)**:
   - `AppShell` hosts 2 bottom tabs (`Hymnbook` and `Setlists`) plus an `Admin` toggle chip (`Key('admin_mode_toggle')`) and Light/Dark theme button (`Key('theme_toggle_button')`) in the `AppBar`.
   - `HymnbookScreen` renders a compact search bar (matching hymn number, page number, title, author, occasions, or lyrics) paired with a single **Filter** button (`Key('hymnbook_filter_button')`, displaying `Filter`, `Filter (1)`, or `Filter (2)`), an active-filter summary strip with removable `InputChip`s + `Clear` when active, a result count bar, and scannable hymn cards showing the hymn/page badge, up to 2-line `Asul` title, combined `#Number · p. Page` reference, Proper/occasion pills, beat/tempo summary, and `Chord ...` pill.
   - Tapping **Filter** opens a 2-section modal bottom sheet (`Key('hymnbook_filter_sheet')`, **"Filter Hymns"** with **Reset**, **Clear Filters**, and live **Show N Hymns** actions):
     1. **Propers (`HymnCategory`)**: `Entrance`, `Mass`, `Glory`, `Acclamation`, `Response`, `Offertory`, `Proclamation`, `Communion`, `Recessional`.
     2. **Occasions (`kHymnOccasions`)**: `Adoration`, `Advent & Christmas`, `Lent`, `Easter`, `Funeral`, `Mother Mary`, `Praise & Worship`, `Meditation & Post Communion`, `Wedding`.
     - Selecting only a Proper filters by Proper; selecting only an Occasion filters by Occasion; selecting both shows only the common hymns matching both Proper AND Occasion alongside the search query.
   - Long-pressing any hymn row opens a quick **Classify Proper & Occasions** modal sheet (`Key('occasion_picker_sheet')`) in Admin mode to assign its **Proper** and multi-select **Occasions** (with **Clear Occasions** and **Save**, persisting immediately via `HymnbookController.updateHymn` / `HymnRepository`), or shows a `"Turn on Admin mode to classify hymn events."` notice when Admin Mode is OFF.
   - When no hymns match, an empty-state card displays a `Clear Filters` button (`Key('empty_clear_filters_button')`).
2. **Reading a Hymn & Reference Audios (`HymnReaderScreen`)**:
   - Tapping any hymn opens `HymnReaderScreen`, driven reactively by `HymnbookController`.
   - The `AppBar` and compact metadata header display the combined hymn/page reference (`#101 · p. 14`, `#101`, or `p. 222`) and the 4 ordered keyboard Choir Cues pills: **Beats** (e.g., `Beat 045`), **Tempo** (`72 BPM`), **Count** (`4/4`, `4 Count`), and **Chord** (`Chord D`, live-updating during transposition).
   - A sleek **Reader Comfort Bar** below the header gives choir members and musicians **Font Size (`A-` / `A+`)** scaling (`85%`–`150%` in `10%` steps, scaling headings, lyrics, and inline chords proportionally in `ChordLyricLine` and persisted in `cuesheet_reader_prefs.json`) alongside the **Keep Screen Awake (Wakelock)** sun icon toggle (`Key('reader_wakelock_toggle_button')`, enabled automatically while the reader is open and always released on `dispose()`).
   - A pinned top-right floating circular **Auto-Scroll** handle (`Key('reader_autoscroll_menu_button')`) stays accessible at any scroll position and slides open a right-edge menu (`Key('reader_autoscroll_menu_panel')`) with **Start / Pause Scroll** (`Key('reader_autoscroll_toggle_button')`), 4 persisted speed presets (`Slow` `16`, `Med` `28`, `Fast` `44`, `Faster` `64` px/s), and a close button. Once turned ON, Auto-Scroll stays active until manually paused (or disposed), idles the ticker cleanly at the bottom, yields during manual drags (`ScrollStartNotification` with `dragDetails`), and automatically resumes downward once manual scrolling settles (`ScrollEndNotification`).
   - The **Show Chords** switch (`Key('show_chords_switch')`) defaults to Lyrics mode (`false`) for regular Users (Admin Mode defaults to `true`, and switching Admin OFF resets back to Lyrics mode), toggling between Musician view (`ChordLyricLine`) and Vocalist view (`stripInlineChords`). The non-destructive **Transpose** bar (`-`, active `Key` pill, `+`, and `Reset`, wrapping cleanly within `-6..+6` semitones) renders only when Chords mode is ON and live-shifts both the header `Chord` pill and every chord without modifying saved hymn data. When launched from a Setlist (`SetlistDetailScreen`), `HymnReaderScreen` starts at that entry's saved `transposeSemitones`, displays a **"Saved for Setlist"** badge when active, and lets Admins tap **Save Key** (`Key('reader_save_setlist_key_button')`) to save an independent transposition per setlist entry.
   - Tapping the live **Setlist History** button (`Key('reader_setlist_history_button')`, showing count badge `Key('reader_setlist_history_badge')` when used in 1+ setlists) in the `AppBar` opens `HymnSetlistHistorySheet` (`Key('hymn_setlist_history_sheet')`), listing every setlist and service date where the hymn was scheduled sorted newest-first (with slots, `2x` repeat pills, and custom transposed `Key` labels) and navigating straight to `SetlistDetailScreen` when tapped.
   - Below the verses, the **Reference Audios (`X / 5`)** card lists attached choir/part clips (label, file/clip name, and duration).
3. **Admin Mode: Adding, Scanning (OCR) & Editing Hymns (`HymnEditorScreen`)**:
   - Toggling **Admin** ON in `AppShell` highlights `Admin ON` in the `AppBar`, reveals an **Add Hymn** button (`Key('add_hymn_button')`) on `HymnbookScreen`, and reveals **Edit Hymn** (`Key('edit_hymn_button')`) plus reference audio management controls in `HymnReaderScreen`.
   - `HymnEditorScreen` separates **Hymn No. (Opt.)** and **Page No. (Opt.)** alongside the **Proper** dropdown (`HymnCategory`), Title/Author, and optional **Occasions (Opt.)** filter chips (`kHymnOccasions`), and arranges **`Choir Cues: Beats, Tempo, Count & Chord`** in keyboard-friendly order:
     1. **Beats (Opt.)**: Digits-only keyboard style/beat number (e.g., `045`, `112`).
     2. **Tempo (BPM)**: Numeric tempo (`20–260` BPM).
     3. **Count**: Addable dropdown (`1 Count`, `2 Count`, `3 Count`, `4 Count`, `2/4`, `3/4`, `4/4`, `6/8`) with **`+ Add Custom Count...`** persisted locally via `LocalJsonCountOptionsRepository` (`cuesheet_custom_counts.json`) and backward-compatible support for legacy `counts` values.
     4. **Chord**: Primary key/chord center (`musicalKey`) + multi-line `[Chord]` verse markup.
   - **Scan Lyrics from Photo** (`Key('scan_lyrics_button')`) opens a Camera / Gallery bottom sheet, runs offline ML Kit text recognition (`MlKitHymnOcrService` on iOS/Android with `NSCameraUsageDescription` & `NSPhotoLibraryUsageDescription` in `ios/Runner/Info.plist`, plus `-ObjC`/`-all_load` `OTHER_LDFLAGS` and bundled `ios/Runner/LatinOCRResources.bundle` for iOS SwiftPM), flattens `TextLine`s across blocks with tilt-tolerant margin merging (`reconstructTextWithLayoutBreaks`), extracts top Hymn No. & Title (converting all-caps titles to Title Case), subtitle / Author-or-Tune lines before the first marker, and bottom Page No. (`suggestedNumber`, `suggestedPageNumber`, `suggestedTitle`, `suggestedAuthorOrTune`), normalizes section markers (`Ch:`/`Chorus`/`Refrain`, `(a)`/`(b)`/`1.`/`V1:` -> sequential `Verse N:`, `(bridge)`/`Bridge:`/`Pre-Chorus:`/`Coda:`/`Ending:`, plus unlabeled blank-line paragraphs -> `Verse N:`) via `formatRecognizedHymnText` and `parseHymnSections`, pre-fills empty metadata/Lyrics fields (or prompts **Append to Lyrics** / **Replace Lyrics** for multi-page scans), and leaves everything editable for `[Chord]` markup. When lyrics already exist, **Scan Next Page** (`Key('scan_next_page_button')`) runs OCR for a continuation page and merges verses cleanly via `appendContinuationPageLyrics` without overwriting Page 1's Hymn No., Page No., Title, or Author/Tune.
   - **Multi-Page Hymnbook / PDF Import Parser (`hymnbook_page_parser.dart`)**: `parseMultiPageHymnbook(List<RawHymnbookPage>)` strips per-page footers, detects numbered or all-caps hymn titles anywhere on a page (top or mid-page), locks `number`/`pageNumber`/`title`/`authorOrTune` to the page where the hymn starts, merges unlabeled leading lines across page breaks into the open verse, keeps `(a)/(b)` -> `(c)` verse numbering continuous across pages, and emits `ParsedHymnDraft` records ready for future full-PDF hymnbook import.
   - **Edit Chords** (`Key('edit_chords_button')`) launches `ChordEditorScreen`, tokenizing lyrics and existing `[Chord]` annotations (including internal syllable chords like `won[D]derful`) into tappable words grouped by section. It includes a permanent **Transpose** strip (`-` / `+`) that shifts every chord and `Quick Picks in Key` cleanly using `transposeKeyName` / `transposeChordSymbol`, and tapping any word opens a chord picker sheet with **Key / Root** and **Chord Type** (`Major`, `Minor (m)`, `7`, `maj7`, `m7`, `sus2`, `sus4`, `7sus4`, `aug`, `dim`, `dim7`, `m7b5`, `add9`, `6`, `m6`, `9`, `m9`, `5`) dropdowns, an optional **Bass Note (Slash)** dropdown, **Quick Picks in Key**, a live preview pill, and **Apply Chord** / **Remove Chord**, returning `ChordEditorResult` (updated inline chords + `musicalKey`) back to `HymnEditorScreen` for saving on both user-created and built-in hymns.
   - Saving validates inputs, updates `HymnbookController`, and reflects changes live in both `HymnReaderScreen` and `HymnbookScreen`.
4. **Admin Mode & Member Playback: Per-Hymn Reference Audios (`X / 5`, Max 10 MB)**:
   - Inside `HymnReaderScreen`, `ReferenceAudiosCard` displays attached clips, scope badges (`On Device`, `Choir · Pending sync`, or `Sample`), file size, and total local audio storage used by that hymn (e.g., `2.4 MB on device`).
   - Both Members and Admins can play, pause, and seek playable tracks inline via `JustAudioPlayerService` (one active track at a time, automatically stopped on cue stepping or screen disposal); sample seed placeholders show a gentle SnackBar notice instead of crashing.
   - When Admin Mode is ON, tapping **Add Audio Track** (`Key('add_audio_track_button')`) opens `AddAudioTrackSheet`:
     1. **Voice Part / Label** (preset chips `Full Choir`, `Soprano`, `Alto`, `Tenor`, `Bass`, or custom text).
     2. **Upload Destination** (required choice): **This Device Only** (`localOnly`) or **Everyone in Choir** (`choirShared`, marked `Pending sync` until Stage 4).
     3. **Choose Audio File** via `file_picker` (`m4a`, `mp3`, `aac`, `ogg`, `wav`), rejecting files over **10 MB** with a compressed `.m4a`/`.mp3` recommendation, copying valid files into `<documents>/audio/`, and deleting unused files from disk if removed or cancelled.
   - Once 5 tracks are attached, **Add Audio Track** disables and displays `"Max 5 audio clips reached"`.

## Key Widgets, State, and Data Models

### Files
- `lib/features/hymnbook/domain/hymn.dart`
- `lib/features/hymnbook/domain/hymn_ocr_result.dart`
- `lib/core/services/screen_wake_service.dart`
- `lib/features/hymnbook/data/reader_preferences_repository.dart`
- `lib/features/hymnbook/data/sample_hymns.dart`
- `lib/features/hymnbook/data/count_options_repository.dart`
- `lib/features/hymnbook/data/hymn_repository.dart`
- `lib/features/hymnbook/data/hymn_audio_service.dart`
- `lib/features/hymnbook/data/hymn_ocr_service.dart`
- `lib/features/hymnbook/application/chord_word_editor.dart`
- `lib/features/hymnbook/application/hymnbook_controller.dart`
- `lib/features/hymnbook/application/hymn_ocr_formatter.dart`
- `lib/features/hymnbook/application/hymnbook_page_parser.dart`
- `lib/features/hymnbook/presentation/chord_editor_screen.dart`
- `lib/features/hymnbook/presentation/hymnbook_screen.dart`
- `lib/features/hymnbook/presentation/hymn_reader_screen.dart`
- `lib/features/hymnbook/presentation/hymn_editor_screen.dart`
- `lib/features/hymnbook/presentation/widgets/chord_lyric_line.dart`
- `lib/features/hymnbook/presentation/widgets/hymn_setlist_history_sheet.dart`
- `lib/features/hymnbook/presentation/widgets/reference_audios_card.dart`
- `lib/core/constants/json_parsing.dart`
- `lib/core/constants/local_json_list_store.dart`
- `lib/core/navigation/app_shell.dart`

### Data Models & State
- **`HymnAudioTrack`** (`@immutable final class`): Holds `id`, `label`, `fileNameOrUrl`, `durationLabel`, `scope` (`AudioTrackScope`), `syncStatus` (`AudioSyncStatus`), `localFilePath`, `remoteUrl`, `fileSizeBytes`, `isPlayable`, and `maxFileSizeBytes = 10 MB`, with strict `toJson()` / `fromJson(Map<String, Object?>)`.
- **`HymnVerse`** (`@immutable final class`): Holds `label`, `lines`, `isChorus`, and `plainLyrics` with strict `toJson()` / `fromJson()`.
- **`Hymn`** (`@immutable final class`): Holds `id`, numeric sort key `number`, optional `pageNumber`, optional alphanumeric `code` (`displayNumber` getter), `title`, `authorOrTune` (optional), `category` (the 9 Propers in `HymnCategory`, with legacy JSON names falling back safely to `HymnCategory.entrance`), `occasions` (`List<String>` strictly filtered against the 9 canonical `kHymnOccasions` on load so deprecated tags are cleaned out automatically), `musicalKey`, `tempoBpm`, `beats`, `counts`, `verses`, `audioTracks` (max `5`), and `totalLocalAudioBytes` with backward-compatible strict `toJson()` / `fromJson()`.
- **`HymnRepository` / `LocalJsonHymnRepository`**: Persists the full hymn catalog to `cuesheet_hymns.json` inside `getApplicationDocumentsDirectory()`, falling back cleanly to `sampleHymns` on first launch or corrupted JSON.
- **`HymnAudioPickerService` / `HymnAudioPlayerService`**: Handles `.m4a`/`.mp3`/`.aac`/`.ogg`/`.wav` selection, 10 MB cap validation, copying into `<documents>/audio/`, disk cleanup on delete/cancel, and single-track `just_audio` playback.
- **`HymnOcrResult` / `HymnScanSource` / `HymnOcrStatus`**: Strictly typed OCR result holding `status`, `rawText`, `formattedVersesText`, optional `suggestedTitle`, and `errorMessage`.
- **`HymnOcrService` / `MlKitHymnOcrService`**: Platform-guarded (`!kIsWeb && (Platform.isIOS || Platform.isAndroid)`) image picker + ML Kit Latin text recognizer abstraction.
- **`ScreenWakeService` / `WakelockPlusScreenWakeService`**: Strictly typed wakelock wrapper around `wakelock_plus` catching `MissingPluginException` / `PlatformException` safely for headless tests and unsupported platforms.
- **`ReaderPreferences` / `ReaderPreferencesRepository`**: Immutable music-stand settings (`fontScale` clamped `0.85..1.50`, `autoScrollSpeedLevel` `0..3` for `Slow`/`Med`/`Fast`/`Faster`) persisted in `cuesheet_reader_prefs.json` via `LocalJsonReaderPreferencesRepository` (with `InMemoryReaderPreferencesRepository` for tests).
- **`HymnbookController`** (`ChangeNotifier`): Owns the live, number-sorted catalog (`load`, `addHymn`, `updateHymn`, `findById`, `addAudioTrack`, `removeAudioTrack`), persists mutations through `HymnRepository`, enforces the 5-track limit, and deletes local audio files from disk when tracks are removed.
- **`AppShell`**: Owns the shared `HymnbookController` instance, 2-tab `NavigationBar` (`Hymnbook`, `Setlists`), and `_isAdminMode` toggle.
- **`HymnEditorScreen`**: Stateful `Form` supporting create/edit modes, `parseHymnVerses` / `formatHymnVerses` helpers, and `_openScanSourceSheet` OCR workflow.

## Edge Cases & Error Handling

- **OCR Cancellations, Empty Scans, Permissions & Desktop Guard**: Cancelling `ImagePicker` returns `null` silently; empty/noise-only images return `HymnOcrStatus.emptyText` with a `SnackBar`; denied camera/photo permissions map to `HymnOcrStatus.permissionDenied` with Settings guidance; desktop/web platforms return `HymnOcrStatus.unsupportedPlatform` cleanly instead of throwing missing-plugin exceptions.
- **Multi-Page Hymn Scanning**: When the lyrics box already contains text, `HymnEditorScreen` preserves existing verses and Title, prompting the admin to **Append to Lyrics** or **Replace Lyrics** rather than silently overwriting.
- **Optional Number & Author + Validation Feedback**: `HymnEditorScreen` accepts numeric and alphanumeric hymnal codes (`42`, `105A`, `H-12`), auto-assigns the next hymn number when `Number` is left blank, treats `Author or Tune` as optional so OCR-scanned hymns only require `Hymn Title` and `Lyrics`, guards against double-taps on `Save` / `Add Hymn`, and automatically scrolls to the first invalid field with a `SnackBar` message when validation fails.
- **Duplicate or Invalid Hymn Input**: `HymnEditorScreen` rejects blank titles, blank beats/counts/keys, empty lyrics, non-numeric or out-of-range tempos (`< 20` or `> 260` BPM), and duplicate hymn display numbers (excluding the currently edited hymn).
- **10 MB Lightweight Audio Cap & Disk Cleanup**: `LocalHymnAudioPickerService` rejects audio files exceeding `10 MB`, sanitizes copied filenames while preserving lowercase extensions (`.m4a`/`.mp3`/`.aac`/`.wav`/`.ogg`), stores portable relative paths (`audio/<safe_filename>`) instead of iOS UUID-bound absolute paths (`resolveAudioFilePath` resolves relative paths and automatically recovers legacy UUID-rotated absolute paths), deletes cancelled/replaced/removed files from disk, and `LocalJsonHymnRepository` recovers from unreadable/corrupted JSON by falling back to `sampleHymns`.
- **Strict 5-Clip Audio Limit**: Both `Hymn` (`assert(audioTracks.length <= 5)`), `HymnbookController.addAudioTrack` (returns `false` when full), and `ReferenceAudiosCard` (disables button and shows `"Max 5 audio clips reached"`) enforce the per-hymn cap. Removing a track immediately re-enables adding a new clip and deletes its copied local file.
- **Long Hymn Titles on Mobile**: `HymnbookScreen` uses compact `Asul` sizing (`16px`) and `maxLines: 2` so long titles such as *"All Creatures of Our God and King"* and *"Make Me a Channel of Your Peace"* stay readable on iPhone screens.
- **Keyboard Dismissal on Mobile**:
  - In `HymnbookScreen`, the search `TextField` unfocuses on search submission (`TextInputAction.search` / `onSubmitted`), on tapping outside (`onTapOutside` + translucent `GestureDetector` over empty header/chip areas), and on list drag (`ScrollViewKeyboardDismissBehavior.onDrag`).
  - In `HymnEditorScreen`, the scrollable form (`SingleChildScrollView`) uses `ScrollViewKeyboardDismissBehavior.onDrag` and a translucent tap-outside `GestureDetector` so admins can dismiss the keyboard while editing Tempo, Beats, Counts, or Chords without blocking taps between fields.
- **Mid-Word Chords & Vocalist Mode**: `ChordLyricLine` keeps mid-word chord changes inside one unbreakable `Row`, while `Show Chords = false` strips `[Chord]` annotations cleanly.

## Verification Checklist

- [x] `flutter analyze` passes with zero issues and no `dynamic` types.
- [x] `flutter test` passes (`test/widget_test.dart` and `test/hymnbook_test.dart` covering the 2-tab `AppShell`, Admin Mode toggle, adding a hymn, editing Tempo/Beats/Counts/Chords, OCR formatting & Camera/Gallery scan/append/replace/error flows, search & unified Propers/Occasions Filter sheet intersection + clear/reset flows, legacy category/occasion JSON sanitization, Admin-gated long-press Proper/Occasion classification, keyboard dismissal on search submit/tap-outside/scroll, `Show Chords` toggle, Setlist History badge/sheet/jump-to-setlist, Reader Comfort Pack wakelock/font scaling/persisted speed/auto-scroll/clean dispose, and enforcing the 5-audio clip cap).
- [ ] Visual check on iOS Simulator (Light & Dark modes): Compact `HymnbookScreen` rows, 2-tab `NavigationBar`, `Admin` header chip, `HymnEditorScreen` form scrolling, and `HymnReaderScreen` metadata + Reference Audios (`X / 5`) card.
