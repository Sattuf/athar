# ADR-0009 — People and places are shared entities with their own review

- Status: accepted
- Date: 2026-12-09
- Extends: ADR-0003 (GitHub as content CMS), ADR-0008 §1 (release gate)

## Context
Each event file carried its own `people` and `places` objects. With a hundred events, أبو بكر رضي الله عنه would be
defined a hundred times, in a hundred spellings, and a person's page could not gather every event they appear in.
Their names and honorifics were approved only indirectly, as part of an event.

## Decision
1. **One file per entity:** `content/people/<slug>.json`, `content/places/<slug>.json`. The file name is the id without
   its prefix (`person.abubakr` → `people/abubakr.json`); the validator refuses a mismatch. IDs are forever (DATA_MODEL §1).
2. **Events reference ids only:** `"people": ["person.abubakr", …]`, `"places": [...]`. Items may list the people and
   places they name (`"people"`, `"places"`, task CNT-03); every link must be in the event's own lists.
3. **Each entity has its own `status` / `reviewed_by`** (`content/schema/entity.schema.json`). Honorifics are a closed
   list plus `null` and `to_review`. A place with `coords` must say `coords_source`; `coords_status` is `to_research`
   exactly when there are no coordinates.
4. **Release gate:** an approved event ships only when every person and place it references is approved; otherwise the
   builder writes no pack and names the entities still waiting. Drafts previews (`--include-drafts`) are unchanged.
5. **Packs are unchanged:** same tables, same rows. `aka` (other names) is added to the search text.

## Consequences
- An entity is reviewed once and reused by every event; corrections land in one place.
- The 21 migrated entities start as `draft`: the reviewer approves them once (before, they rode on the event's approval).
- Migration proof: the Hijra dev pack is identical, table by table, before and after (only `built_at` differs).
- Phase-2 events add or reuse entities without touching the app.
