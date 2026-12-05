# ADR-0004: Two databases: read-only content (sqlite3) and user data (Drift)

Status: Accepted · 2026-12

## Context
Mixing content and user progress in one DB means every content update risks user data, and migrations become dangerous.

## Decision
- Content packs: plain `sqlite3` package, read-only, schema owned by `content/db/content_schema.sql`.
- User DB: Drift (typed tables, migrations, tests). References content only by stable global IDs.
- IDs: never renamed or reused; deprecate instead.

## Consequences
+ Content can be replaced at any time without touching user data.
+ Drift migrations are testable (schema dumps).
− No SQL joins across the two DBs; joins happen in repositories (small data, acceptable).
