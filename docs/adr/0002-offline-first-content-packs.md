# ADR-0002: Offline-first, content as versioned read-only SQLite packs

Status: Accepted · 2026-12

## Context
Children use the app without internet; parents must trust that what they see is reviewed. Content will grow to thousands of items and must be searchable offline.

## Decision
- One read-only SQLite file per pack (per event, later per lecture collection), built by `tools/build_pack.py` from `content/` JSON.
- Approved packs are bundled in the app; newer packs may be downloaded from GitHub Releases, verified by sha256, swapped atomically.
- Packs carry `schema_version`; the app ignores packs newer than it supports.

## Consequences
+ Fast queries and FTS search offline; small (~200 KB for the Hijra).
+ Content updates without an app release.
− Two languages (Python builder, Dart reader) must agree — mitigated by shared test vectors and an integration test.
