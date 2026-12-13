# CueSheet — End-to-End User Flows

## Flow 1: Choir Member Searching & Reading a Hymn (Implemented — Stage 1)
1. **Launch:** User opens CueSheet and lands on the `Hymnbook` tab in `AppShell` (Member read-only mode by default; `Sanctuary View` Light Mode by default).
2. **Lighting Toggle:** If practicing in a dim room, user taps the moon icon (`Key('theme_toggle_button')`) in the `AppBar` to switch to `Dark Mode` (`Rehearsal View`).
3. **Search & Filter:**
   - User types a hymn number (`"104"`), title (`"Vision"`), or lyric phrase (`"wretch like me"`) into `Key('hymnbook_search_field')`.
   - Pressing the iOS **Search** key, tapping outside the input, or dragging the hymn list immediately dismisses the keyboard.
   - Optionally, user taps a category `FilterChip` (`Entrance`, `Offertory`, `Communion`, `Recessional`, `General`).
   - If zero hymns match, user taps **Clear filters** (`Key('empty_clear_filters_button')`).
4. **Read Hymn & Toggle Chords:**
   - User taps a hymn card to open `HymnReaderScreen`.
   - User reviews the metadata pills (`Key of G`, `3/4 Beats`, `76 BPM`, `3 counts`) and verses/chorus.
   - **Vocalist View:** User switches **Show Chords** (`Key('show_chords_switch')`) OFF to strip inline `[Chord]` markers and read clean lyrics.
   - **Musician View:** User switches **Show Chords** ON to view chords aligned above words/syllables (`ChordLyricLine`).
   - User scrolls down to review attached tracks under **Reference Audios (`X / 5`)**.

## Flow 2: Choir Admin Managing Hymns & Reference Audio Slots (Implemented — Stage 1)
1. **Enable Admin Mode:** Admin taps the `Admin` chip (`Key('admin_mode_toggle')`) in `AppShell`'s `AppBar`; the chip highlights as `Admin ON` and subtitle updates to `CueSheet · Admin Mode`.
2. **Add a New Hymn (Manual or Photo-to-Text OCR):**
   - Admin taps **Add Hymn** (`Key('add_hymn_button')`) on `HymnbookScreen` to open `HymnEditorScreen`.
   - Admin fills Metadata (`Number`, `Category`, `Title`, `Author or Tune`) and the 4 choir cues (**Tempo (BPM)**, **Beats**, **Counts**, **Musical Key**).
   - For lyrics, Admin can type directly or tap **Scan Lyrics from Photo** (`Key('scan_lyrics_button')`), pick **Take Photo (Camera)** or **Choose from Gallery**, and extract printed lyrics offline via on-device ML Kit.
   - If the lyrics box is empty, formatted verses populate directly (and an empty Title field auto-fills if a standalone title header is detected); if lyrics already exist (e.g., scanning page 2), Admin chooses **Append to Lyrics** or **Replace Lyrics**.
   - Admin tweaks any OCR typos, inserts inline `[G]` chord brackets, and taps **Save** (`Key('save_hymn_button')`) to insert the hymn into `HymnbookScreen` sorted by number.
3. **Edit Tempo, Beats, Counts & Chords:**
   - Admin opens any hymn in `HymnReaderScreen` and taps **Edit Hymn** (`Key('edit_hymn_button')`) in the `AppBar`.
   - Admin updates Tempo, Beats, Counts, Key, or `[Chord]` lyrics and saves.
   - `HymnReaderScreen` and `HymnbookScreen` reflect the changes immediately via `HymnbookController`.
4. **Manage Per-Hymn Reference Audios (`X / 5`):**
   - Inside `HymnReaderScreen`, Admin scrolls to **Reference Audios (`X / 5`)**.
   - Admin taps **Add Audio Track** (`Key('add_audio_track_button')`), enters track label (e.g., `Soprano`), clip name, and duration, and confirms.
   - Admin can remove a track via its trash icon (`Key('remove_audio_<id>')`).
   - Once 5 tracks are attached, **Add Audio Track** disables and displays `"Max 5 audio clips reached"`.

## Flow 3: Choir Leader Building & Stepping Through a Mass Setlist (Planned — Stage 2)
1. **Switch Tab:** Choir Leader taps **Setlists** in `AppShell`'s bottom `NavigationBar`.
2. **Create Setlist (Admin ON):** Leader creates a setlist (e.g., `Sunday Mass · Oct 18`) and assigns hymns from `HymnbookController` to liturgical slots (`Entrance`, `Offertory`, `Communion`, `Recessional`) with optional cue notes (e.g., `"Verses 1 & 3, 4-beat intro"`).
3. **Reorder & Save:** Leader drags/reorders entries and saves the setlist.
4. **Live Mass Cue Mode:** During Mass, choir members open the setlist and swipe or tap **Next Hymn** / **Previous Hymn** to step sequentially through each hymn sheet with `Show Chords`, `Counts`, `Beats`, `Tempo`, and reference audio ready.
