# CueSheet — Technology Stack

## 1. Current Stack (Implemented in Stages 0–1)

| Layer | Choice | Details |
| :--- | :--- | :--- |
| **Framework & SDK** | Flutter `3.50.1` · Dart `^3.14.0` | Cross-platform UI targeting iOS, Android, and Windows (`material_ui: ^1.1.0`, `cupertino_icons: ^1.0.8`). |
| **Typography & Theme** | `google_fonts: ^9.0.0` | Material 3 (`useMaterial3: true`) Light & Dark themes pairing `Asul` and `Plus Jakarta Sans`. |
| **Photo Picking & Offline OCR** | `image_picker: ^1.2.4` · `google_mlkit_text_recognition: ^1.0.3` | Camera/gallery capture with iOS SwiftPM (`Info.plist` usage descriptions) and on-device Latin ML Kit OCR behind `HymnOcrService` (guarded on desktop/web). |
| **State Management** | Flutter `ChangeNotifier` + `ListenableBuilder` | Lightweight, dependency-free reactive state (`HymnbookController`, `SetlistController`) with strict typing (zero `dynamic`). |
| **Static Analysis** | `flutter_lints: ^6.0.0` | Enforced via `analysis_options.yaml` and `flutter analyze`. |
| **Automated Testing** | `flutter_test` | Widget and controller unit tests in `test/widget_test.dart` and `test/hymnbook_test.dart` (with `GoogleFonts.config.allowRuntimeFetching = false`). |

## 2. Planned Stack (Stages 2–5)

| Capability | Planned Package / Technology | Target Stage | Notes |
| :--- | :--- | :--- | :--- |
| **Local Persistence** | `shared_preferences` or local JSON/SQLite (`sqflite` / `drift` or `path_provider`) | Stage 3 | Persist user-added/edited hymns, setlists, theme preference, and local audio metadata offline. |
| **Audio File Picking** | `file_picker` | Stage 3 | Allow admins on iOS, Android, and Windows to attach local audio files (`.m4a`, `.mp3`, `.wav`) into each hymn's 5 reference audio slots. |
| **Audio Playback** | `just_audio` (with `audio_session`) | Stage 3 | Play, pause, scrub, and switch between up to 5 choir part tracks per hymn. |
| **Environment & Secrets** | `--dart-define` / `--dart-define-from-file` + `.env` | Stage 4 | Load `BACKEND_URL`, `BACKEND_ANON_KEY`, and `AUDIO_STORAGE_BUCKET` safely without hardcoding credentials in Dart files (see `.env.example`). |
| **Auth, Database & Storage** | Supabase (`supabase_flutter`: Postgres, Auth, Storage) | Stage 4 | Role-based Admin/Member authentication, real-time/offline-cached hymn & setlist sync, and cloud storage for reference audio files. |

## 3. Tooling & Engineering Guardrails
- **Strict Typing:** Never use `dynamic` in application, domain, data, or test code.
- **No Unapproved Commits:** All changes remain uncommitted until diff review passes.
- **Offline Font Readiness:** Future release hardening (Stage 5) should bundle `Asul` and `Plus Jakarta Sans` font files or pre-cache assets so first offline launch renders exact typography.
