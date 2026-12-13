# CueSheet — Architecture Specification

## 1. Feature-First Clean Structure
CueSheet separates shared infrastructure (`lib/core/`) from self-contained domain features (`lib/features/`):

```text
lib/
├── main.dart                                   # CueSheetApp (ThemeMode state + MaterialApp)
├── core/
│   ├── constants/
│   │   ├── json_parsing.dart                   # Strict Object? JSON decoding & byte-size formatting
│   │   └── local_json_list_store.dart          # Shared offline JSON list file store (fallback-safe)
│   ├── navigation/
│   │   └── app_shell.dart                      # 2-tab NavigationBar, Admin toggle, loads shared controllers
│   └── theme/
│       ├── app_colors.dart                     # AppColorPalette, AppColors.light & AppColors.dark
│       ├── app_typography.dart                 # Asul + Plus Jakarta Sans TextTheme & chordStyle
│       ├── app_theme.dart                      # AppTheme.lightTheme & AppTheme.darkTheme
│       └── theme_preview_screen.dart           # Visual token specimen screen
└── features/
    ├── hymnbook/                               # (Stages 1 & 3 — Implemented)
    │   ├── domain/                             # Hymn, HymnAudioTrack (10 MB cap), HymnOcrResult
    │   ├── data/                               # sample_hymns, LocalJsonHymnRepository, MlKitHymnOcrService, HymnAudioService
    │   ├── application/                        # HymnbookController, hymn_ocr_formatter
    │   └── presentation/
    │       ├── hymnbook_screen.dart            # Search, category chips, compact hymn rows
    │       ├── hymn_reader_screen.dart         # Metadata, Show Chords, Reference Audios, Cue bar
    │       ├── hymn_editor_screen.dart         # Admin Create/Edit + Scan Lyrics from Photo (OCR)
    │       └── widgets/                        # ChordLyricLine, ReferenceAudiosCard, AddAudioTrackSheet
    ├── setlists/                               # (Stages 2 & 3 — Implemented)
    │   ├── domain/setlist.dart                 # ServiceSetlist, SetlistEntry, LiturgicalSlot
    │   ├── data/                               # sample_setlists, LocalJsonSetlistRepository
    │   ├── application/setlist_controller.dart # ChangeNotifier managing setlists + persistence
    │   └── presentation/                       # SetlistsScreen, SetlistDetailScreen, SetlistEntryPickerSheet
    └── auth/                                   # (Stage 4 — Planned: login & Admin/Member roles)
```

## 2. Layer Responsibilities Inside Each Feature
- **`domain/`**: Immutable (`@immutable final class`) entities, enums, and pure domain helpers (`matchesQuery`, `stripInlineChords`, validation rules). Zero Flutter widget dependencies beyond `@immutable`.
- **`data/`**: Seed catalogs, local storage adapters (Stage 3), and remote repository implementations (Stage 4). Strictly typed mapping (`Map<String, Object?>` -> domain models, **zero `dynamic`**).
- **`application/`**: `ChangeNotifier` state controllers (`HymnbookController`, and future `SetlistController`, `AudioController`, `AuthController`). Enforces business invariants such as `Hymn.maxAudioTracks = 5`.
- **`presentation/`**: Stateless/stateful screens and small private/widget helpers listening reactively via `ListenableBuilder`.

## 3. Unidirectional State Flow & Cross-Feature Sharing
1. **Owner at Shell Root (`AppShell`)**: `_AppShellState` owns long-lived feature controllers (currently `_hymnbookController`), keeping state alive across tab switches (`IndexedStack`) and pushed detail routes (`HymnReaderScreen`, `HymnEditorScreen`).
2. **Downward Injection**: `AppShell` passes `controller` and `isAdminMode` explicitly into `HymnbookScreen`, which forwards them to `HymnReaderScreen` and `HymnEditorScreen`. In Stage 2, `SetlistsController` will resolve hymn details by `hymnId` from the shared `HymnbookController`.
3. **Reactive UI Updates**: Screens wrap reactive sections in `ListenableBuilder(listenable: controller, ...)` so edits to Tempo, Beats, Counts, Chords, or audio clips in `HymnEditorScreen` / `HymnReaderScreen` update both the reader and the index immediately.

## 4. Strict Typing Policy
- **`dynamic` is forbidden** across `lib/` and `test/`.
- Use `Object?` with explicit pattern matching (`switch` / `is`) when decoding JSON payloads in future local/remote persistence layers.
- Collections use explicit generic arguments (`<Hymn>[]`, `<String, Object?>{}`) and immutable exports (`List<Hymn>.unmodifiable(...)`).
