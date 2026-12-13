# CueSheet — Staged Development Roadmap (`TASKS.md`)

## Completed Stages

### Stage 0 — Project Governance & Editorial Design System (Done)
- [x] Engineering rules (`.antigravityrules`), `CONTRIBUTING.md`, `.gitignore` `.env` rules, and `docs/README.md`.
- [x] `google_fonts` integration (`Asul` + `Plus Jakarta Sans`).
- [x] `lib/core/theme/app_colors.dart`, `app_typography.dart`, `app_theme.dart` (`AppTheme.lightTheme` & `AppTheme.darkTheme`).
- [x] `ThemePreviewScreen` showcase and `docs/features/theme.md`.

### Stage 1 — Hymnbook Index, Search, Reader & Admin Management (Done)
- [x] `Hymn`, `HymnVerse`, `HymnCategory`, and `HymnAudioTrack` domain models (`Hymn.maxAudioTracks = 5`) with 4 choir cues (`tempoBpm`, `beats`, `counts`, `musicalKey`/`verses`).
- [x] Curated offline seed catalog (`sampleHymns`, 10 hymns) and `HymnbookController` (`ChangeNotifier`).
- [x] Compact mobile `HymnbookScreen` (search by number/title/lyrics, category `FilterChip`s, 2-line title rendering, empty-state `Clear filters`).
- [x] `HymnReaderScreen` with `Key`/`Beats`/`Tempo`/`Counts` metadata, `Show Chords` toggle, `ChordLyricLine` inline alignment, and **Reference Audios (`X / 5`)** slot management.
- [x] `AppShell` 2-tab bottom `NavigationBar` (`Hymnbook`, `Setlists`) + `Admin` mode toggle + Light/Dark theme toggle.
- [x] `HymnEditorScreen` for creating and editing hymns (Metadata, Tempo, Beats, Counts, Key, `[Chord]` verses) with validation.
- [x] Offline Photo-to-Text OCR hymn scanning (`HymnOcrService` / `MlKitHymnOcrService`, `formatRecognizedHymnText`, iOS Camera/Photo permissions, Camera/Gallery sheet, and Append/Replace multi-page support).
- [x] Keyboard dismissal UX fixes (`TextInputAction.search`, `onSubmitted`, `onTapOutside`, `ScrollViewKeyboardDismissBehavior.onDrag`, translucent `GestureDetector`).
- [x] Widget/unit tests (`test/widget_test.dart`, `test/hymnbook_test.dart`) and `docs/features/hymnbook.md`.

---

## Upcoming Stages

### Stage 2 — Mass Setlists & Cue Presentation (Done)
- [x] Create `lib/features/setlists/` (`domain/`, `data/`, `application/`, `presentation/`).
- [x] Build `ServiceSetlist`, `SetlistEntry`, and `LiturgicalSlot` models plus `sampleSetlists` offline seed data and `SetlistController`.
- [x] Replace the `Setlists` placeholder tab in `AppShell` with `SetlistsScreen` and `SetlistDetailScreen` (Admin-gated creation, deletion, drag-to-reorder, and searchable `SetlistEntryPickerSheet`).
- [x] Wire cross-feature `HymnReaderScreen` `Add to Setlist` action and bottom Next/Prev service cue bar (`X of N · Slot`) plus live `HymnbookController` sync.
- [x] Add `docs/features/setlists.md`, update indexes, and write unit/widget tests in `test/setlists_test.dart`.

### Stage 3 — Offline Local Persistence & Storage-Smart Audio Upload/Playback (Done)
- [x] Add `path_provider`, `file_picker`, and `just_audio` dependencies.
- [x] Extend `HymnAudioTrack` with `AudioTrackScope` (`localOnly` / `choirShared`), `AudioSyncStatus` (`localOnly` / `pendingSync` / `synced`), `localFilePath`, `remoteUrl`, `fileSizeBytes`, `isPlayable`, and strict `10 MB` cap (`maxFileSizeBytes`).
- [x] Add strictly typed `toJson()` / `fromJson(Map<String, Object?>)` serialization on `Hymn`, `HymnVerse`, `HymnAudioTrack`, `ServiceSetlist`, and `SetlistEntry` (zero `dynamic`).
- [x] Implement `LocalJsonHymnRepository` & `LocalJsonSetlistRepository` (via `LocalJsonListStore`) with corrupted-file fallback and startup loading in `AppShell`.
- [x] Implement `LocalHymnAudioPickerService` (copying valid clips into `<documents>/audio/`, rejecting `> 10 MB`, cleaning up files on delete/cancel) and `JustAudioPlayerService` (single-track play/pause/seek/dispose).
- [x] Update `HymnReaderScreen` / `ReferenceAudiosCard` / `AddAudioTrackSheet` with voice part presets, required `This Device Only` vs. `Everyone in Choir` scope choice, per-hymn device storage summary, and inline playback controls.
- [x] Update planning/feature docs and add persistence + audio unit/widget tests in `test/stage3_persistence_audio_test.dart`.

### Stage 4 — Authentication, Roles & Cloud Sync (Planned)
- [ ] Create `lib/core/constants/` config loader reading `BACKEND_URL`, `BACKEND_ANON_KEY`, and `AUDIO_STORAGE_BUCKET` via `--dart-define` or `.env`.
- [ ] Create `lib/features/auth/` (`SignIn`, session persistence, `ChoirAdmin` vs `ChoirMember` role resolution replacing the temporary `Admin` toggle).
- [ ] Implement remote repositories and storage sync for `hymns`, `hymn_verses`, `hymn_audio_tracks`, `setlists`, and `setlist_entries` with offline cache fallback.
- [ ] Add `docs/features/auth.md`, update feature docs, and write auth/sync tests.

### Stage 5 — Chord Transposition, UI Polish & Cross-Platform Verification (Planned)
- [ ] Optional chord transposition controls (`-1` / `+1` semitone) inside `HymnReaderScreen` + `docs/features/chords.md`.
- [ ] Bundle/pre-cache `Asul` and `Plus Jakarta Sans` font assets for zero-network first launch.
- [ ] Full visual, accessibility, and layout verification across **iOS**, **Android**, and **Windows** (desktop keyboard shortcuts & responsive widths).
