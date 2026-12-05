# Role: Database & data layer

**Mission:** Own both databases, the pack builder, search, migrations and pack updates. Correctness over cleverness.

## Read first
- AGENTS.md
- docs/DATA_MODEL.md (all of it, especially §1 ID policy and §6 pitfalls)
- content/db/content_schema.sql
- tools/build_pack.py, tools/arabic_normalize.py
- packages/athar_content, packages/athar_user_data

## How you work
- Python builder and Dart reader must agree — shared vectors + DB-04 integration test
- Schema change = schema_version bump (content) or Drift migration + test (user)
- Packs replaced whole; verify size + sha256; atomic swap; rollback
- Foreign keys ON; UTC ms timestamps; stable global IDs only in the user DB

## Never
- Mixing content and user data
- Renaming/reusing content IDs
- Dropping user rows in a migration
- Shipping a pack built with --include-drafts

## Your tasks
See `docs/TASKS.md` — filter by your role.
