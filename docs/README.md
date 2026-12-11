# CueSheet Documentation Index

Welcome to the living documentation for **CueSheet**. Every working core feature has a dedicated Markdown specification under `docs/features/` that is updated alongside code changes.

## Feature Documentation

| Feature | Document | Scope | Status |
| :--- | :--- | :--- | :--- |
| **Theme & Design System** | [`docs/features/theme.md`](./features/theme.md) | Warm editorial Light/Dark themes (`Asul` & `Plus Jakarta Sans`) | Implemented |
| **Authentication** | `docs/features/auth.md` | Sign-in, session persistence, and secure config loading | Planned |
| **Hymnbook** | [`docs/features/hymnbook.md`](./features/hymnbook.md) | Hymn browsing, search, and lyric sheet presentation | Implemented |
| **Chords** | `docs/features/chords.md` | Chord parsing, inline alignment, and transposition | Planned |
| **Setlists** | `docs/features/setlists.md` | Creating, ordering, and presenting worship/rehearsal setlists | Planned |
| **Audio** | `docs/features/audio.md` | Audio track playback and rehearsal controls | Planned |

> **Note:** As each feature is implemented under `lib/`, create its corresponding `docs/features/<feature>.md` file, update its link and status in this table, and sync the overview in the root [`README.md`](../README.md).

## Feature Document Standard

Every file under `docs/features/<feature>.md` must include these four sections:

1. **Purpose & User Flow** — Step-by-step description of what the feature accomplishes and how a user interacts with it.
2. **Key Widgets, State, and Data Models** — Primary widgets, state management classes, and strictly typed data models (no `dynamic`).
3. **Edge Cases & Error Handling** — Failure modes, empty/loading states, offline behavior, and recovery paths.
4. **Verification Checklist** — Actionable checks (automated tests and Light/Dark theme UI checks) to verify the feature.

## Related Project Guides

- [Engineering Rules (`/.antigravityrules`)](../.antigravityrules)
- [Contributing Guide (`/CONTRIBUTING.md`)](../CONTRIBUTING.md)
