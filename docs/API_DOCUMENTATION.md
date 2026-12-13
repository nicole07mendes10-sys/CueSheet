# CueSheet — Repository Contracts & API Documentation

This specification defines the strictly typed Dart repository interfaces (zero `dynamic`) that decouple UI/application controllers from local persistence (Stage 3) and Supabase backend/storage sync (Stage 4).

## 1. Configuration Contract (Stage 4)
All environment secrets are injected via `--dart-define` or `.env` (never hardcoded in Dart):
- `BACKEND_URL`: Project REST/Auth base URL.
- `BACKEND_ANON_KEY`: Public client anonymous key.
- `AUDIO_STORAGE_BUCKET`: Storage bucket name (default `cuesheet-audio` in `.env.example`).

## 2. Hymnbook Repository Contract (`HymnRepository`)

Implemented locally via `LocalJsonHymnRepository` (`cuesheet_hymns.json`) and `InMemoryHymnRepository`, with remote sync planned for Stage 4:

| Method | Signature | Behavior & Guarantees |
| :--- | :--- | :--- |
| `loadAll` | `Future<List<Hymn>> loadAll()` | Loads persisted hymns via strictly typed `Hymn.fromJson(Map<String, Object?>)`; falls back to `sampleHymns` if missing or corrupted. |
| `saveAll` | `Future<void> saveAll(List<Hymn> hymns)` | Atomically writes the full catalog via `Hymn.toJson()` on every add, edit, OCR scan, or audio attach/remove. |

## 3. Audio Storage & Playback Contracts (Implemented — Stage 3; Remote Upload — Stage 4)

| Service / Method | Signature | Behavior |
| :--- | :--- | :--- |
| `HymnAudioPickerService.pickAudioForHymn` | `Future<AudioPickResult?> pickAudioForHymn(String hymnId)` | Uses `file_picker` (`m4a`, `mp3`, `aac`, `ogg`, `wav`), rejects files `> 10 MB` (`HymnAudioTrack.maxFileSizeBytes`), copies valid files to `<documents>/audio/`, probes duration, and returns `null` on cancel. |
| `HymnAudioPickerService.deleteLocalAudioFile` | `Future<void> deleteLocalAudioFile(String localFilePath)` | Deletes locally copied audio files from disk when a track is removed or an upload sheet is cancelled. |
| `HymnAudioPlayerService.togglePlayTrack` | `Future<void> togglePlayTrack(HymnAudioTrack track)` | Plays, pauses, or switches one active track at a time via `just_audio` (`AudioPlayer`), tracking `activeTrackId`, `isPlaying`, `isLoading`, `position`, `duration`, and `errorMessage`. |
| `uploadAudio` (Stage 4) | `Future<String> uploadAudio({required String hymnId, required String trackId, required String localPath})` | Uploads `choirShared` (`pendingSync`) tracks to `<AUDIO_STORAGE_BUCKET>/<hymnId>/<trackId>.<ext>` and updates `syncStatus` to `synced`. |

## 4. Setlists Repository Contract (`SetlistRepository`)

Implemented locally via `LocalJsonSetlistRepository` (`cuesheet_setlists.json`) and `InMemorySetlistRepository`:

| Method | Signature | Behavior |
| :--- | :--- | :--- |
| `loadAll` | `Future<List<ServiceSetlist>> loadAll()` | Loads persisted setlists via `ServiceSetlist.fromJson(Map<String, Object?>)`; falls back to `sampleSetlists` on first launch or corruption. |
| `saveAll` | `Future<void> saveAll(List<ServiceSetlist> setlists)` | Persists setlist creation, deletion, entry additions, removals, and drag-reorder updates. |

## 5. Authentication Contract (`AuthRepository`, Stage 4)

| Method | Signature | Behavior |
| :--- | :--- | :--- |
| `currentSession` | `Future<AuthSession?> currentSession()` | Restores persisted session and resolves `UserRole` (`member` or `admin`). |
| `signInWithEmail` | `Future<AuthSession> signInWithEmail({required String email, required String password})` | Authenticates user and loads `profiles.role`. |
| `signOut` | `Future<void> signOut()` | Clears session tokens and reverts UI to read-only Member capabilities while preserving offline hymn cache. |

## 6. Error Handling Rules
- All repository methods throw typed domain/storage exceptions (e.g., `AudioTrackLimitExceededException`, `DuplicateHymnNumberException`, `NetworkUnavailableException`), never raw untyped errors.
- Offline writes queue locally or surface an explicit non-blocking snackbar/banner without losing user form input.
