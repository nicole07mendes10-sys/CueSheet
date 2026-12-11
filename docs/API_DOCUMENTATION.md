# CueSheet — Repository Contracts & API Documentation

This specification defines the strictly typed Dart repository interfaces (zero `dynamic`) that decouple UI/application controllers from local persistence (Stage 3) and Supabase backend/storage sync (Stage 4).

## 1. Configuration Contract (Stage 4)
All environment secrets are injected via `--dart-define` or `.env` (never hardcoded in Dart):
- `BACKEND_URL`: Project REST/Auth base URL.
- `BACKEND_ANON_KEY`: Public client anonymous key.
- `AUDIO_STORAGE_BUCKET`: Storage bucket name (default `cuesheet-audio` in `.env.example`).

## 2. Hymnbook Repository Contract (`HymnRepository`)

| Method | Signature | Behavior & Guarantees |
| :--- | :--- | :--- |
| `fetchAll` | `Future<List<Hymn>> fetchAll()` | Returns cached/local hymns immediately; syncs updates from remote when online. |
| `upsertHymn` | `Future<Hymn> upsertHymn(Hymn hymn)` | Validates number uniqueness, tempo (`20–260`), and non-empty cues; persists locally and remotely (Admin only). |
| `deleteHymn` | `Future<void> deleteHymn(String hymnId)` | Removes a hymn if not referenced by protected setlists (Admin only). |
| `attachAudioTrack` | `Future<HymnAudioTrack> attachAudioTrack(String hymnId, HymnAudioTrackDraft draft)` | Enforces `audioTracks.length < Hymn.maxAudioTracks` (`5`), uploads audio file to storage bucket, and stores track metadata. |
| `removeAudioTrack` | `Future<void> removeAudioTrack(String hymnId, String trackId)` | Removes track row and deletes orphaned storage object (Admin only). |

## 3. Audio Storage & Playback Contract (`AudioRepository`, Stage 3–4)

| Method | Signature | Behavior |
| :--- | :--- | :--- |
| `pickLocalAudioFile` | `Future<PickedAudioFile?> pickLocalAudioFile()` | Uses `file_picker` for `.m4a`, `.mp3`, `.wav` files; returns `null` if cancelled. |
| `uploadAudio` | `Future<String> uploadAudio({required String hymnId, required String trackId, required String localPath})` | Uploads to `<AUDIO_STORAGE_BUCKET>/<hymnId>/<trackId>.<ext>` and returns storage path/URL. |
| `resolvePlayableSource` | `Future<AudioSourceRef> resolvePlayableSource(HymnAudioTrack track)` | Prefers local cached file when offline; falls back to signed/public remote URL when online. |

## 4. Setlists Repository Contract (`SetlistRepository`, Stage 2–4)

| Method | Signature | Behavior |
| :--- | :--- | :--- |
| `fetchSetlists` | `Future<List<Setlist>> fetchSetlists()` | Loads saved Mass and rehearsal setlists ordered by `serviceDate`. |
| `saveSetlist` | `Future<Setlist> saveSetlist(Setlist setlist)` | Creates or updates a setlist and its ordered `SetlistEntry` list (Admin only). |
| `deleteSetlist` | `Future<void> deleteSetlist(String setlistId)` | Deletes a setlist and cascades its entries (Admin only). |

## 5. Authentication Contract (`AuthRepository`, Stage 4)

| Method | Signature | Behavior |
| :--- | :--- | :--- |
| `currentSession` | `Future<AuthSession?> currentSession()` | Restores persisted session and resolves `UserRole` (`member` or `admin`). |
| `signInWithEmail` | `Future<AuthSession> signInWithEmail({required String email, required String password})` | Authenticates user and loads `profiles.role`. |
| `signOut` | `Future<void> signOut()` | Clears session tokens and reverts UI to read-only Member capabilities while preserving offline hymn cache. |

## 6. Error Handling Rules
- All repository methods throw typed domain/storage exceptions (e.g., `AudioTrackLimitExceededException`, `DuplicateHymnNumberException`, `NetworkUnavailableException`), never raw untyped errors.
- Offline writes queue locally or surface an explicit non-blocking snackbar/banner without losing user form input.
