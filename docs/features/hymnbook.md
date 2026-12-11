# Hymnbook Index, Search & Reader (`hymnbook`)

## Purpose & User Flow

The Hymnbook feature is CueSheet's core offline-first hymnal directory and music-stand reader. It allows choir members and worship musicians to quickly locate hymns by number, title, lyrics, or liturgical category, then read verses and choruses with toggleable inline chords.

### User Flow
1. **Launch into Hymnbook (`AppShell` -> `HymnbookScreen`)**:
   - The app opens on the `Hymnbook` tab of `AppShell` (with `Setlists` and `Audio` tabs in the bottom `NavigationBar`, and the Light/Dark theme toggle in the `AppBar`).
   - Users see a search bar, horizontal category chips (`All`, `Entrance`, `Offertory`, `Communion`, `Recessional`, `General`), result count, and a scannable list of hymns displaying each hymn's number badge, `Asul` title, category/attribution subtitle, and `Key of ...` pill.
2. **Instant Search & Category Filtering**:
   - Typing in the search field (`Key('hymnbook_search_field')`) filters hymns in real time by hymn number, title, author/tune, or plain lyrics (ignoring `[Chord]` markers).
   - Tapping a category `FilterChip` narrows results to that category (tapping `All` or re-tapping the active chip resets to all categories).
   - When no hymns match, an empty-state card appears with a `Clear filters` button (`Key('empty_clear_filters_button')`) that resets both the search input and category selection.
3. **Reading a Hymn (`HymnReaderScreen`)**:
   - Tapping any hymn row navigates to `HymnReaderScreen`.
   - The metadata header displays the category, `Asul` hymn title, author/tune, and pills for `Hymn #`, `Key of ...`, time signature, and `BPM`.
   - Below the header, the **Show Chords** switch (`Key('show_chords_switch')`) toggles between:
     - **On (Musician View)**: Renders `[Chord]` annotations aligned directly above their corresponding words or syllables via `ChordLyricLine`.
     - **Off (Vocalist View)**: Strips bracketed chords cleanly via `stripInlineChords` for distraction-free lyric reading.

## Key Widgets, State, and Data Models

### Files
- `lib/features/hymnbook/domain/hymn.dart`
- `lib/features/hymnbook/data/sample_hymns.dart`
- `lib/features/hymnbook/presentation/hymnbook_screen.dart`
- `lib/features/hymnbook/presentation/hymn_reader_screen.dart`
- `lib/features/hymnbook/presentation/widgets/chord_lyric_line.dart`
- `lib/core/navigation/app_shell.dart`

### Data Models
- **`HymnCategory`** (`enum`): `entrance`, `offertory`, `communion`, `recessional`, `general`, each with a `label` string.
- **`HymnVerse`** (`@immutable final class`): Holds `label` (e.g. `'Verse 1'`, `'Chorus'`), `lines` (`List<String>` containing optional `[Chord]` markers), `isChorus` (`bool`), and `plainLyrics` getter for chord-stripped search matching.
- **`Hymn`** (`@immutable final class`): Holds `id`, `number`, `title`, `authorOrTune`, `musicalKey`, `tempoBpm`, `timeSignature`, `category`, `verses`, and `matchesQuery(String query)`.
- **`sampleHymns`** (`const List<Hymn>`): 10 curated offline hymns spanning all five categories (`Holy, Holy, Holy`, `All Creatures of Our God and King`, `Be Thou My Vision`, `Here I Am, Lord`, `Make Me a Channel of Your Peace`, `Bless the Lord, My Soul`, `One Bread, One Body`, `Go Make of All Disciples`, `Amazing Grace`, and `How Great Thou Art`).
- **`ChordPiece` / `ChordWord` & `parseChordLyricWords(String line)`**: Splits bracketed chord lines into unbreakable word groups so chords align over mid-word syllables (e.g. `Con[A]sider`) without mid-word line breaks.

### Widgets & State
- **`AppShell`** (`StatefulWidget`): Manages `_selectedIndex` (`int`) across `Hymnbook`, `Setlists`, and `Audio` tabs using `IndexedStack` to preserve Hymnbook search/scroll state when switching tabs.
- **`HymnbookScreen`** (`StatefulWidget`): Manages `_searchController`, `_searchQuery` (`String`), and `_selectedCategory` (`HymnCategory?`).
- **`HymnReaderScreen`** (`StatefulWidget`): Manages `_showChords` (`bool`, defaulting to `true`).
- **`ChordLyricLine`** (`StatelessWidget`): Renders either aligned `Wrap` chord-over-lyric columns or stripped vocalist lyric text.

## Edge Cases & Error Handling

- **Mid-Word and Adjacent Chords**: `parseChordLyricWords` keeps all `ChordPiece` syllables belonging to one whitespace-delimited word inside a single `Row(mainAxisSize: MainAxisSize.min)` so line wrapping never splits a word across two lines, and chord labels widen their own column so adjacent chords never overlap.
- **Lines Without Chords**: When a line contains no `[Chord]` markers (or when `showChords` is `false`), `ChordLyricLine` renders plain `Text` without reserving blank chord rows, keeping stanza spacing compact and natural.
- **Searching Across Chorded Lyrics**: `HymnVerse.plainLyrics` strips `[Chord]` tokens before matching, so searching `"wretch like me"` matches `That [G]saved a wretch like [D]me.` seamlessly.
- **Empty Search / Filter Combination**: Shows a dedicated empty-state message with a one-tap `Clear filters` button instead of a blank list.

## Verification Checklist

- [x] `flutter analyze` passes with zero issues and no `dynamic` types.
- [x] `flutter test` passes (`test/widget_test.dart` and `test/hymnbook_test.dart` verifying number/title/lyric search, empty-state clear action, category chip filtering, `HymnReaderScreen` metadata, and `Show Chords` toggle).
- [ ] Visual check on iOS Simulator (Light & Dark modes): Search bar, category chips, scannable hymn rows (`Asul` title + `Key of ...` pill), `HymnReaderScreen` chord alignment on narrow screens, and bottom `NavigationBar` tabs render cleanly.
