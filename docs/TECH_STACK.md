# CueSheet — Technology Stack

## 1. Current Stack (Implemented in Stages 0–1)

| Layer | Choice | Details |
| :--- | :--- | :--- |
| **Framework & SDK** | Flutter `3.50.1` · Dart `^3.14.0` | Cross-platform UI targeting iOS, Android, and Windows (`material_ui: ^1.1.0`, `cupertino_icons: ^1.0.8`). |
| **Typography & Theme** | `google_fonts: ^9.0.0` | Material 3 (`useMaterial3: true`) Light & Dark themes pairing `Asul` and `Plus Jakarta Sans`. |
| **Photo Picking & Offline OCR** | `image_picker: ^1.2.4` · `google_mlkit_text_recognition: ^1.0.3` | Camera/gallery capture with iOS SwiftPM (`google-mlkit-swiftpm` `9.0.3`, `Info.plist` usage descriptions, `-ObjC`/`-all_load` `OTHER_LDFLAGS`, and `ios/Runner/LatinOCRResources.bundle`) and on-device Latin ML Kit OCR behind `HymnOcrService` (guarded on desktop/web). |
| **Local Persistence** | `path_provider: ^2.1.6` | Stores strictly typed JSON (`cuesheet_hymns.json`, `cuesheet_setlists.json`) and persistent `audio/` clips inside `getApplicationDocumentsDirectory()`. |
| **Audio File Picking & Playback** | `file_picker: ^13.6.1` · `just_audio: ^0.10.6` | Picks lightweight audio files (`<= 10 MB`, `.m4a`/`.mp3`/`.aac`/`.ogg`/`.wav`) and plays/seeks one track at a time inside `HymnReaderScreen`. |
| **State Management** | Flutter `ChangeNotifier` + `ListenableBuilder` | Lightweight, dependency-free reactive state (`HymnbookController`, `SetlistController`, `HymnAudioPlayerService`) with strict typing (zero `dynamic`). |
| **Static Analysis** | `flutter_lints: ^6.0.0` | Enforced via `analysis_options.yaml` and `flutter analyze`. |
| **Automated Testing** | `flutter_test` | Widget and controller unit tests across `test/` (with `GoogleFonts.config.allowRuntimeFetching = false`). |

## 2. Planned Stack (Stages 4–5)

| Capability | Planned Package / Technology | Target Stage | Notes |
| :--- | :--- | :--- | :--- |
| **Environment & Secrets** | `--dart-define` / `--dart-define-from-file` + `.env` | Stage 4 | Load `BACKEND_URL`, `BACKEND_ANON_KEY`, and `AUDIO_STORAGE_BUCKET` safely without hardcoding credentials in Dart files (see `.env.example`). |
| **Auth, Database & Storage** | Supabase (`supabase_flutter`: Postgres, Auth, Storage) | Stage 4 | Role-based Admin/Member authentication, real-time/offline-cached hymn & setlist sync, and cloud storage for `choirShared` reference audio files. |

## 3. Tooling & Engineering Guardrails
- **Strict Typing:** Never use `dynamic` in application, domain, data, or test code.
- **No Unapproved Commits:** All changes remain uncommitted until diff review passes.
- **Offline Font Readiness:** Future release hardening (Stage 5) should bundle `Asul` and `Plus Jakarta Sans` font files or pre-cache assets so first offline launch renders exact typography.
