# CueSheet

A choir-friendly Flutter hymnbook, chord sheet, setlist, and per-hymn rehearsal audio app designed with a warm editorial aesthetic.

## Feature Documentation

Every core feature in CueSheet has living documentation under [`docs/features/`](./docs/features/) indexed in [`docs/README.md`](./docs/README.md):

| Feature | Documentation | Status |
| :--- | :--- | :--- |
| **Theme & Design System** | [`docs/features/theme.md`](./docs/features/theme.md) | Implemented |
| **Authentication** | `docs/features/auth.md` | Planned |
| **Hymnbook & Reference Audio** | [`docs/features/hymnbook.md`](./docs/features/hymnbook.md) | Implemented |
| **Chords** | `docs/features/chords.md` | Planned |
| **Setlists** | `docs/features/setlists.md` | Planned |
| **Audio Playback** | `docs/features/audio.md` | Planned |

> Reference audio tracks live directly inside each hymn sheet (capped at 5 clips per hymn) rather than in a standalone bottom tab.

## Engineering Guidelines

See [`.antigravityrules`](./.antigravityrules) and [`CONTRIBUTING.md`](./CONTRIBUTING.md) for architecture, design system, living documentation, commit, and secret-handling rules.
