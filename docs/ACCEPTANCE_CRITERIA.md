# CueSheet — Acceptance Criteria (Definition of Done)

Every stage, feature, or bugfix in CueSheet is complete only when **all** criteria below are satisfied.

## 1. Code Quality & Static Analysis
- [ ] `flutter analyze` passes with **zero** errors, warnings, or lint issues.
- [ ] Zero occurrences of `dynamic` across `lib/` and `test/` (verified via search/lint).
- [ ] Files follow the feature-first clean layout (`domain/`, `data/`, `application/`, `presentation/`) and stay small and modular.
- [ ] Both Light (`AppTheme.lightTheme`) and Dark (`AppTheme.darkTheme`) themes are respected with semantic `ColorScheme` / `Theme.of(context)` tokens (no hardcoded UI colors).

## 2. Automated Testing
- [ ] `flutter test` passes **100%** of existing and new unit/widget tests without skipped or relaxed assertions.
- [ ] All newly added user flows, edge cases (empty states, validation errors, track limits, keyboard dismissal), and state mutations have automated test coverage.

## 3. Security & Secrets Hygiene
- [ ] No Supabase URLs, keys, or API secrets are hardcoded anywhere in Dart files or committed configs.
- [ ] Runtime secrets use `--dart-define` or `.env`, `.env.example` stays updated with placeholder keys, and `.env` remains ignored in `.gitignore`.

## 4. Living Documentation
- [ ] Relevant planning specs (`docs/TASKS.md`, `docs/ARCHITECTURE.md`, `docs/DATABASE_SCHEMA.md`, etc.) are consulted before coding and updated if contracts change.
- [ ] The feature's `docs/features/<feature>.md` is created or updated in the same task with:
  1. Purpose & User Flow
  2. Key Widgets, State, and Data Models
  3. Edge Cases & Error Handling
  4. Verification Checklist
- [ ] `docs/README.md`, `docs/TASKS.md`, and root `README.md` reflect accurate statuses and links.

## 5. Device Verification & Git Discipline
- [ ] Visual behavior is verified on the **iOS Simulator** (Light Mode, Dark Mode, narrow screen text wrapping, and keyboard dismissal) and, for Stage 5, Android & Windows.
- [ ] Changes are reviewed via `git diff` / `git status` **before** committing.
- [ ] Every commit uses Conventional Commits (`type(scope): concise summary`) as a single clean commit per reviewed unit of work.
