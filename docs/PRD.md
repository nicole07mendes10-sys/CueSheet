# CueSheet — Product Requirements Document (PRD)

## 1. Product Vision
**CueSheet** is an offline-first hymnbook, chord sheet, rehearsal audio, and service setlist app built for church choirs, vocalists, accompanists, and worship leaders. It replaces scattered paper binders, screenshots, and voice memos with a calm, legible editorial experience suited for both bright sanctuaries and dimly lit evening rehearsals.

## 2. Target Platforms
- **Mobile:** iOS and Android (primary music-stand & handheld rehearsal targets).
- **Desktop:** Windows (choir admin preparation, hymn entry, and large-screen rehearsal).

## 3. Target User Roles

| Role | Current Access (Pre-Auth) | Target Capabilities |
| :--- | :--- | :--- |
| **Choir Member** | Default read-only mode (`Admin` chip off) | Browse & search hymns offline, filter by liturgical category, toggle chords on/off (`Show Chords`), view Tempo/Beats/Counts/Key cues, listen to per-hymn reference audio tracks, and follow shared Mass Setlists. |
| **Choir Admin / Worship Leader** | Enabled via `Admin` mode toggle in `AppShell` (`Key('admin_mode_toggle')`), to be replaced by role-based auth in Stage 4 | Add and edit hymns, modify the 4 core choir cues (**Tempo**, **Beats**, **Counts**, **Chords**), attach/remove up to **5 reference audio tracks per hymn**, and create/reorder/share Mass Setlists. |

## 4. Core Product Requirements

### 4.1 Offline-First Hymnbook & Reader (Implemented — Stage 1)
- Seeded offline catalog (`sampleHymns`) of 10 choir hymns across 5 liturgical categories: `Entrance`, `Offertory`, `Communion`, `Recessional`, and `General`.
- Instant search across hymn number, title, author/tune, and chord-stripped lyrics.
- Category `FilterChip` bar (`All` + 5 categories) and one-tap `Clear filters` empty state.
- Dedicated `HymnReaderScreen` displaying:
  - Compact metadata header (`Key of ...`, `Beats`, `Tempo BPM`, `Counts`).
  - Toggleable **Show Chords** switch (`Musician view` with inline `[Chord]` alignment above words/syllables vs. `Vocalist view` with chords stripped cleanly).

### 4.2 Four Editable Musical Cues & Offline Photo-to-Text OCR (Implemented — Stage 1 Admin)
Admins can create new hymns or edit existing hymns (`HymnEditorScreen`) to maintain:
1. **Tempo (`tempoBpm`)**: Integer beats per minute (`20–260 BPM`).
2. **Beats (`beats`)**: Time signature or beat grouping (e.g., `4/4`, `3/4`, `6/8`).
3. **Counts (`counts`)**: Choir entry or bar cue (e.g., `4-beat count-in`, `1-2-3-4`, `3 counts (pickup)`).
4. **Chords (`musicalKey` + `verses`)**: Musical key and multi-line verses using inline `[Chord]` bracket markup (e.g., `[G]Be Thou my [D/F#]Vision`).
- **Offline Photo-to-Text OCR (`Scan Lyrics from Photo`)**: Admins can photograph a printed hymnal page (Camera) or select an image (Gallery) on iOS/Android to extract and format lyrics offline via on-device ML Kit, append multi-page scans, and add `[Chord]` brackets before saving.

### 4.3 Per-Hymn Reference Audio Slots, Storage Hygiene & Playback (Implemented — Stage 3; Cloud Sync — Stage 4)
- Reference audio lives **inside each hymn** (`Reference Audios (X / 5)`) rather than in a standalone bottom navigation tab.
- Strict cap of **`Hymn.maxAudioTracks = 5`** clips per hymn (`Full Choir`, `Soprano`, `Alto`, `Tenor`, `Bass`, or custom) and **`HymnAudioTrack.maxFileSizeBytes = 10 MB`** per track so choir phones stay light on storage.
- When attaching an audio file (`.m4a`, `.mp3`, `.aac`, `.ogg`, `.wav`), Admins explicitly choose an upload destination:
  - **This Device Only** (`localOnly`) — saved only on the local phone; not shared with the choir.
  - **Everyone in Choir** (`choirShared`) — queued as `Pending sync` until Stage 4 cloud sync uploads it.
- Valid picked files are copied into `<documents>/audio/` and deleted from disk whenever a track is removed; both Members and Admins can play/pause/seek playable tracks inline, while non-playable seed placeholders show a gentle notice.
- All hymns, OCR-scanned edits, setlists, and attached track metadata persist offline in local JSON files (`cuesheet_hymns.json`, `cuesheet_setlists.json`).

### 4.4 Mass Setlists (Planned — Stage 2)
- Hosted under the `Setlists` tab in `AppShell`.
- Allows choir leaders to assemble ordered Mass/service cues (e.g., Entrance, Offertory, Communion, Recessional) linked to `Hymn` entries, reorder hymns, attach service-specific cue notes, and step sequentially through the service in a focused live-reading mode.

### 4.5 Sanctuary & Rehearsal Lighting Modes (Implemented — Stage 0)
- Persistent Light/Dark theme toggle accessible from the `AppBar`:
  - **Light Mode (`Sanctuary View`)**: Warm parchment paper (`#F8F4EC`) and ivory cards (`#FFFDF9`) to minimize glare in bright churches.
  - **Dark Mode (`Rehearsal View`)**: Deep warm espresso (`#161311`) and charcoal cards (`#211C19`) to avoid harsh screen glow in dim rooms.

## 5. Non-Functional Requirements
- **Strict Type Safety:** Zero `dynamic` across all Dart files.
- **Offline Resilience:** Hymn lookup, chord reading, and setlist navigation must work without network connectivity once synced/cached.
- **Living Documentation:** Every feature change updates `docs/features/<feature>.md`, `docs/TASKS.md`, `docs/README.md`, and `README.md` in the same task.
