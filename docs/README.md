# CueSheet Documentation Index

Welcome to the living documentation for **CueSheet**. Every working core feature has a dedicated Markdown specification under `docs/features/` that is updated alongside code changes.

## Feature Documentation

| Feature | Document | Scope | Status |
| :--- | :--- | :--- | :--- |
| **Theme & Design System** | [`docs/features/theme.md`](./features/theme.md) | Warm editorial Light/Dark themes (`Asul` & `Plus Jakarta Sans`) | Implemented |
| **Authentication** | `docs/features/auth.md` | Sign-in, session persistence, and secure config loading | Planned |
| **Hymnbook & Reference Audio** | [`docs/features/hymnbook.md`](./features/hymnbook.md) | Compact hymn index, search, reader, Admin Add/Edit (Tempo/Beats/Counts/Chords), and per-hymn reference audio slots (max 5) | Implemented |
| **Chords** | `docs/features/chords.md` | Chord parsing, inline alignment, and transposition | Planned |
| **Setlists** | `docs/features/setlists.md` | Creating, ordering, and presenting worship/rehearsal setlists | Planned |
| **Audio Playback** | `docs/features/audio.md` | Local audio file upload & playback wired into each hymn's reference audio slots (up to 5 per hymn) | Planned |

> **Note:** Reference audio clips live directly inside each hymn in [`docs/features/hymnbook.md`](./features/hymnbook.md) rather than as a standalone bottom navigation tab. As each remaining feature is implemented under `lib/`, create its corresponding `docs/features/<feature>.md` file, update its link and status in this table, and sync the overview in the root [`README.md`](../README.md).

## Feature Document Standard

Every file under `docs/features/<feature>.md` must include these four sections:

1. **Purpose & User Flow** — Step-by-step description of what the feature accomplishes and how a user interacts with it.
2. **Key Widgets, State, and Data Models** — Primary widgets, state management classes, and strictly typed data models (no `dynamic`).
3. **Edge Cases & Error Handling** — Failure modes, empty/loading states, offline behavior, and recovery paths.
4. **Verification Checklist** — Actionable checks (automated tests and Light/Dark theme UI checks) to verify the feature.

## Related Project Guides

- [Engineering Rules (`/.antigravityrules`)](../.antigravityrules)
- [Contributing Guide (`/CONTRIBUTING.md`)](../CONTRIBUTING.md)
