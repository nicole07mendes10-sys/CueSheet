# CueSheet Documentation Index

Welcome to the living documentation for **CueSheet**. Consult the product-planning suite below before starting any new stage, and keep `TASKS.md` and `docs/features/<feature>.md` synchronized with code changes.

## Product & Engineering Planning Suite

| Document | Purpose |
| :--- | :--- |
| [`docs/PRD.md`](./PRD.md) | Product vision, target roles (Member vs. Admin), core features, and platform scope |
| [`docs/DESIGN.md`](./DESIGN.md) | Sanctuary Light & Rehearsal Dark color tokens, `Asul` / `Plus Jakarta Sans` scale, mobile density, and keyboard UX rules |
| [`docs/TECH_STACK.md`](./TECH_STACK.md) | Current Flutter/Dart stack and planned packages for persistence, audio, and cloud sync |
| [`docs/TASKS.md`](./TASKS.md) | Staged roadmap (Stages 0–1 Done; Stages 2–5 Planned) |
| [`docs/ARCHITECTURE.md`](./ARCHITECTURE.md) | Feature-first clean layers, `AppShell` controller sharing, and strict typing rules |
| [`docs/DATABASE_SCHEMA.md`](./DATABASE_SCHEMA.md) | Local/Postgres relational schema (`hymns`, `hymn_verses`, `hymn_audio_tracks` max 5, `setlists`, `setlist_entries`, `profiles`) |
| [`docs/API_DOCUMENTATION.md`](./API_DOCUMENTATION.md) | Typed repository contracts for hymns, audio storage, setlists, and auth |
| [`docs/USER_FLOWS.md`](./USER_FLOWS.md) | End-to-end Choir Member, Choir Admin, and Choir Leader journeys |
| [`docs/ACCEPTANCE_CRITERIA.md`](./ACCEPTANCE_CRITERIA.md) | Stage definition of done (`flutter analyze`, `flutter test`, zero `dynamic`, Simulator check, docs, clean commit) |

## Feature Documentation (`docs/features/`)

| Feature | Document | Scope | Status |
| :--- | :--- | :--- | :--- |
| **Theme & Design System** | [`docs/features/theme.md`](./features/theme.md) | Warm editorial Light/Dark themes (`Asul` & `Plus Jakarta Sans`) | Implemented |
| **Authentication** | `docs/features/auth.md` | Sign-in, session persistence, and secure config loading | Planned |
| **Hymnbook & Reference Audio** | [`docs/features/hymnbook.md`](./features/hymnbook.md) | Compact hymn index, search, reader, Admin Add/Edit (Tempo/Beats/Counts/Chords), and per-hymn reference audio slots (max 5) | Implemented |
| **Chords** | `docs/features/chords.md` | Chord parsing, inline alignment, and transposition | Planned |
| **Setlists** | [`docs/features/setlists.md`](./features/setlists.md) | Creating, ordering, and stepping through worship/rehearsal setlists | Implemented |
| **Audio Playback** | `docs/features/audio.md` | Local audio file upload & playback wired into each hymn's reference audio slots (up to 5 per hymn) | Planned |

> **Note:** Reference audio clips live directly inside each hymn in [`docs/features/hymnbook.md`](./features/hymnbook.md) rather than as a standalone bottom navigation tab. As each remaining feature is implemented under `lib/`, create its corresponding `docs/features/<feature>.md` file, update its link and status in this table and [`docs/TASKS.md`](./TASKS.md), and sync the overview in the root [`README.md`](../README.md).

## Feature Document Standard

Every file under `docs/features/<feature>.md` must include these four sections:

1. **Purpose & User Flow** — Step-by-step description of what the feature accomplishes and how a user interacts with it.
2. **Key Widgets, State, and Data Models** — Primary widgets, state management classes, and strictly typed data models (no `dynamic`).
3. **Edge Cases & Error Handling** — Failure modes, empty/loading states, offline behavior, and recovery paths.
4. **Verification Checklist** — Actionable checks (automated tests and Light/Dark theme UI checks) to verify the feature.

## Related Project Guides

- [Engineering Rules (`/.antigravityrules`)](../.antigravityrules)
- [Contributing Guide (`/CONTRIBUTING.md`)](../CONTRIBUTING.md)
- [Environment Template (`/.env.example`)](../.env.example)
