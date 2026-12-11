# Contributing to CueSheet

Welcome to CueSheet! To keep the codebase consistent, maintainable, and safe, all contributions must follow the standards below (mirrored in [`.antigravityrules`](./.antigravityrules)).

## 1. Project Architecture

CueSheet uses a **feature-first clean structure** under `lib/`:

```text
lib/
├── core/
│   ├── constants/        # App constants, config keys, shared definitions
│   └── theme/            # Warm editorial Light & Dark themes and typography
└── features/
    ├── auth/             # Sign-in, sign-up, session & profile state
    ├── hymnbook/         # Hymn catalog, lyrics, and chord sheets
    ├── setlists/         # Service/rehearsal setlists and ordering
    └── audio/            # Audio playback and rehearsal controls
```

### Coding Standards
- **Small & modular files:** Keep widgets, models, repositories, and state controllers focused on a single responsibility.
- **Strict typing (no `dynamic`):** Avoid `dynamic` in parameters, return types, JSON parsing helpers, and collections. Use explicit types, typed models, or `Object?` with explicit narrowing.
- **Static analysis:** Run `flutter analyze` and `flutter test` before submitting changes.

## 2. Design System

CueSheet follows a **warm editorial aesthetic** built with `google_fonts`:
- **Headings & Hymn Titles:** `Asul`
- **Body, Chords & UI:** `Plus Jakarta Sans`
- **Themes:** Both **Light** and **Dark** themes must be supported across all screens and widgets using theme tokens (`Theme.of(context)` / `ColorScheme` / custom `ThemeExtension`s) rather than hardcoded colors.

## 3. Living Feature Documentation (`docs/`)

Documentation is part of the definition of done. Every working core feature must have its own dedicated Markdown document under `docs/features/`, indexed in [`docs/README.md`](./docs/README.md) and the root [`README.md`](./README.md).

Core feature docs:
- `docs/features/theme.md`
- `docs/features/auth.md`
- `docs/features/hymnbook.md`
- `docs/features/chords.md`
- `docs/features/setlists.md`
- `docs/features/audio.md`

### Required Sections per Feature Doc
Whenever you create or update a feature, update its `docs/features/<feature>.md` in the **same task/PR** with:
1. **Purpose & User Flow** — Step-by-step walkthrough from the user's perspective.
2. **Key Widgets, State, and Data Models** — Exact widget names, state holders, and strictly typed models.
3. **Edge Cases & Error Handling** — Empty states, offline/network errors, validation, and recovery behavior.
4. **Verification Checklist** — Concrete manual and automated checks to confirm the feature works in Light & Dark modes.

## 4. Git & Commit Guidelines

All commits must use **Conventional Commits**:

```text
<type>(<scope>): <concise summary>
```

Common types: `feat`, `fix`, `docs`, `refactor`, `style`, `test`, `chore`.

Examples:
- `docs(rules): add project rules and feature doc conventions`
- `feat(theme): add Asul and Plus Jakarta Sans editorial theme`
- `docs(theme): document light and dark design system flows`

> **Review Policy:** Never commit directly without user review of the diff (`git diff` / `git status`).

## 5. Secrets & Configuration Safety

- **Never hardcode Supabase URLs, keys, API tokens, or secrets** in Dart source files.
- Load environment configuration via `--dart-define` / `--dart-define-from-file` or a local `.env` file.
- Verify `.env` is ignored in [`.gitignore`](./.gitignore) before staging files.
