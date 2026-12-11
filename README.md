# CueSheet

A choir-friendly Flutter hymnbook, chord sheet, setlist, and per-hymn rehearsal audio app designed with a warm editorial aesthetic.

## Planning & Architecture Specs

All product, design, architecture, schema, and roadmap specifications live under [`docs/`](./docs/README.md):

- [`docs/PRD.md`](./docs/PRD.md) — Product requirements, roles, and core capabilities
- [`docs/DESIGN.md`](./docs/DESIGN.md) — Light/Dark editorial palette, typography, mobile density, and keyboard UX
- [`docs/TECH_STACK.md`](./docs/TECH_STACK.md) — Current and planned dependencies
- [`docs/TASKS.md`](./docs/TASKS.md) — Staged roadmap (Stages 0–1 Done; Stages 2–5 Planned)
- [`docs/ARCHITECTURE.md`](./docs/ARCHITECTURE.md) — Feature-first layers and controller ownership
- [`docs/DATABASE_SCHEMA.md`](./docs/DATABASE_SCHEMA.md) — Relational/local data model (including max 5 audio clips per hymn)
- [`docs/API_DOCUMENTATION.md`](./docs/API_DOCUMENTATION.md) — Repository and storage contracts
- [`docs/USER_FLOWS.md`](./docs/USER_FLOWS.md) — Choir Member, Admin, and Setlist user journeys
- [`docs/ACCEPTANCE_CRITERIA.md`](./docs/ACCEPTANCE_CRITERIA.md) — Definition of done for every stage

## Feature Documentation

Every core feature in CueSheet has living documentation under [`docs/features/`](./docs/features/) indexed in [`docs/README.md`](./docs/README.md):

| Feature | Documentation | Status |
| :--- | :--- | :--- |
| **Theme & Design System** | [`docs/features/theme.md`](./docs/features/theme.md) | Implemented |
| **Authentication** | `docs/features/auth.md` | Planned |
| **Hymnbook & Reference Audio** | [`docs/features/hymnbook.md`](./docs/features/hymnbook.md) | Implemented |
| **Chords** | `docs/features/chords.md` | Planned |
| **Setlists** | [`docs/features/setlists.md`](./docs/features/setlists.md) | Implemented |
| **Audio Playback** | `docs/features/audio.md` | Planned |

> Reference audio tracks live directly inside each hymn sheet (capped at 5 clips per hymn) rather than in a standalone bottom tab.

## Environment & Engineering Guidelines

- Copy [`.env.example`](./.env.example) to `.env` (gitignored) or pass `--dart-define-from-file=.env` for future backend/storage configuration.
- See [`.antigravityrules`](./.antigravityrules) and [`CONTRIBUTING.md`](./CONTRIBUTING.md) for architecture, design system, living documentation, commit, and secret-handling rules.
