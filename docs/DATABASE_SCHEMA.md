# CueSheet — Database Schema (Local & Cloud Sync)

This document defines the relational schema (for Stage 4 Supabase Postgres and Stage 3 local persistence mirror) aligned with CueSheet's Dart domain models.

## 1. Entity-Relationship Overview
```text
profiles (1) ────< setlists (N) ────< setlist_entries (N) >──── (1) hymns
                                                                      │
                                                ┌─────────────────────┴─────────────────────┐
                                                ▼                                           ▼
                                          hymn_verses (N)                         hymn_audio_tracks (0..5)
```

## 2. Tables & Constraints

### `profiles`
Stores authenticated choir accounts and authorization roles (replacing the pre-auth `Admin` toggle in Stage 4).
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `uuid` | `PRIMARY KEY` (references `auth.users`) | User account ID |
| `display_name` | `text` | `NOT NULL` | Choir member or director name |
| `role` | `text` | `NOT NULL CHECK (role IN ('member', 'admin')) DEFAULT 'member'` | Controls write access |
| `created_at` | `timestamptz` | `NOT NULL DEFAULT now()` | Creation timestamp |

### `hymns`
Core hymnal metadata and the 4 modifiable choir cues (`tempo_bpm`, `beats`, `counts`, `musical_key`).
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `text` / `uuid` | `PRIMARY KEY` | Matches `Hymn.id` (e.g. `hymn-104`) |
| `number` | `integer` | `NOT NULL UNIQUE CHECK (number > 0)` | Traditional hymnal number |
| `title` | `text` | `NOT NULL CHECK (length(trim(title)) > 0)` | Hymn title |
| `author_or_tune` | `text` | `NOT NULL` | Author and tune attribution |
| `musical_key` | `text` | `NOT NULL` | Musical key (e.g. `G`, `D`, `Eb`) |
| `tempo_bpm` | `integer` | `NOT NULL CHECK (tempo_bpm BETWEEN 20 AND 260)` | Tempo in BPM |
| `beats` | `text` | `NOT NULL` | Time signature / pattern (`4/4`, `3/4`, `6/8`) |
| `counts` | `text` | `NOT NULL` | Entry count cue (`4-beat count-in`, `3 counts`) |
| `category` | `text` | `NOT NULL CHECK (category IN ('entrance','offertory','communion','recessional','general'))` | `HymnCategory` |
| `updated_at` | `timestamptz` | `NOT NULL DEFAULT now()` | Sync timestamp |

### `hymn_verses`
Ordered stanzas and choruses containing inline `[Chord]` bracketed lyrics.
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `uuid` | `PRIMARY KEY` | Verse ID |
| `hymn_id` | `text` / `uuid` | `NOT NULL REFERENCES hymns(id) ON DELETE CASCADE` | Parent hymn |
| `position` | `integer` | `NOT NULL CHECK (position >= 0)` | Stanza order |
| `label` | `text` | `NOT NULL` | e.g. `Verse 1`, `Chorus` |
| `is_chorus` | `boolean` | `NOT NULL DEFAULT false` | Highlights refrain |
| `lines` | `jsonb` / `text[]` | `NOT NULL` | Ordered lyric lines with `[Chord]` tokens |

### `hymn_audio_tracks` (Strict Max 5 per Hymn)
Per-hymn reference audio clips (`HymnAudioTrack`).
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `text` / `uuid` | `PRIMARY KEY` | Track ID |
| `hymn_id` | `text` / `uuid` | `NOT NULL REFERENCES hymns(id) ON DELETE CASCADE` | Parent hymn |
| `slot_index` | `smallint` | `NOT NULL CHECK (slot_index BETWEEN 1 AND 5)` | Enforces 5-slot ceiling per hymn (`UNIQUE (hymn_id, slot_index)`) |
| `label` | `text` | `NOT NULL` | e.g. `Full Choir`, `Soprano`, `Alto`, `Tenor`, `Bass` |
| `file_name_or_url` | `text` | `NOT NULL` | Local filename or Storage object path |
| `duration_label` | `text` | `NOT NULL` | Formatted duration (`3:18`) |
| `scope` | `text` | `NOT NULL CHECK (scope IN ('localOnly', 'choirShared')) DEFAULT 'localOnly'` | `AudioTrackScope` (`This Device Only` vs. `Everyone in Choir`) |
| `sync_status` | `text` | `NOT NULL CHECK (sync_status IN ('localOnly', 'pendingSync', 'synced')) DEFAULT 'localOnly'` | `AudioSyncStatus` |
| `local_file_path` | `text` | `NULL` | App-managed path under `<documents>/audio/` |
| `remote_url` | `text` | `NULL` | Remote audio URL once synced in Stage 4 |
| `file_size_bytes` | `integer` | `NULL CHECK (file_size_bytes <= 10485760)` | Enforces 10 MB per-track lightweight cap |

> **Local JSON Storage (Stage 3):** Offline persistence stores `Hymn` (including nested `verses` and `audioTracks`) and `ServiceSetlist` arrays in `cuesheet_hymns.json` and `cuesheet_setlists.json` inside `getApplicationDocumentsDirectory()`, falling back cleanly to `sampleHymns` / `sampleSetlists` on first launch or JSON corruption.
> **Database-Level Max 5 Enforcement:** `UNIQUE (hymn_id, slot_index)` with `CHECK (slot_index BETWEEN 1 AND 5)` plus an optional `BEFORE INSERT` trigger checking `COUNT(*) < 5` guarantees the `Hymn.maxAudioTracks = 5` invariant at both the Dart domain/controller layer and the database layer.

### `setlists` (Stage 2 & Stage 4)
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `uuid` | `PRIMARY KEY` | Setlist ID |
| `title` | `text` | `NOT NULL` | e.g. `Sunday Mass · Oct 18` |
| `service_date` | `date` | `NULL` | Scheduled liturgy or rehearsal date |
| `notes` | `text` | `NOT NULL DEFAULT ''` | General choir rehearsal notes |
| `created_by` | `uuid` | `REFERENCES profiles(id)` | Author admin |
| `updated_at` | `timestamptz` | `NOT NULL DEFAULT now()` | Sync timestamp |

### `setlist_entries` (Stage 2 & Stage 4)
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `uuid` | `PRIMARY KEY` | Entry ID |
| `setlist_id` | `uuid` | `NOT NULL REFERENCES setlists(id) ON DELETE CASCADE` | Parent setlist |
| `hymn_id` | `text` / `uuid` | `NOT NULL REFERENCES hymns(id) ON DELETE RESTRICT` | Referenced hymn |
| `position` | `integer` | `NOT NULL CHECK (position >= 0)` | Cue order in Mass |
| `liturgical_slot` | `text` | `NOT NULL` | e.g. `Entrance`, `Offertory`, `Communion`, `Recessional` |
| `cue_note` | `text` | `NOT NULL DEFAULT ''` | Service-specific note (e.g. `Verses 1 & 3 only`) |
