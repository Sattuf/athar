# Data model

Two databases, never mixed (ADR-0004):

| | Content pack | User DB |
| --- | --- | --- |
| What | Sīra content: events, items, refs, people, places, route, scenes, poems, lectures, search index | Profiles, progress, bookmarks, sessions, installed packs, settings |
| Source of truth | `content/**.json` in git | the device |
| Schema | `content/db/content_schema.sql` | `packages/athar_user_data/lib/src/tables.dart` |
| Written by | `tools/build_pack.py` (CI) | the app |
| On device | read-only, replaced whole | read-write, migrated, never wiped |
| Engine | `sqlite3` (Dart) | Drift |

## 1. ID policy (the most important rule)

- **Global, stable, human-readable** IDs: `hijra.2.3` (item), `hijra.scene.2` (scene), `person.abubakr`, `place.thawr-cave`, `poem.umm-maabad`, `poem.umm-maabad.3` (verse 3, 1-based).
- In the JSON source an item's id is local (`"2.3"`); the builder prefixes the event id. Scene ids are written as `scene.N` and prefixed the same way.
- **Never** rename, renumber, reuse or delete a released ID. To remove: set `status: rejected` (not shipped) and keep the ID reserved. To reorder: change `ord`, not the ID.
- Inserting a new item between `2.3` and `2.4`: give it the next free number in its section (`2.9`) and set its order. IDs carry no meaning about order.
- User DB rows referencing a missing content ID are kept and shown as "غير متوفر".

## 2. Content pack schema

See `content/db/content_schema.sql` (schema_version 2). Key tables:

- `meta` — pack_id, pack_version, schema_version, built_at, include_drafts, events (JSON array of the event ids in the pack — the app maps event → pack from this, never from the pack id).
- `events` (with `sort_key`: place in the Sīra, ascending — the app lists events by it across all packs), `sections`, `items` (text = our wording, quote = verbatim lafz, `layer`, `kids_allowed`, `status`).
- `refs` — `(owner_id, source_id, vol, page, url)`; many per item; also used by events and poems.
- `people`, `places` — built from the shared files `content/people/*.json` and `content/places/*.json` (ADR-0009); `item_people`, `item_places` from each item's `people` / `places` lists (task CNT-03).
- `route_stations` — ordered stations; `names` is a JSON array: first = primary, others = variants (فيه أقوال). Coordinates nullable with `coords_status`.
- `scenes` (v2 adds nullable `art`: the subject of the scene's picture, used for its prompt in IMAGES_NEEDED.md; `image_asset` is the picture's fixed path; kinds in `tools/validate_content.py` `ART_KINDS`; the reader treats a v1 pack's missing column as null), `scene_texts` (young/kids/teen), `scene_items`.
- `poems`, `verses` (`aqwal` flag, `sharh`).
- `lessons` + `lesson_items` — «الدروس المستفادة» (audience `adult`) and each kids story's moral (audience `kids`, id `<event>.moral`); our wording, each citing the items it comes from; shipped only when approved and all its items ship.
- `quiz` + `quiz_items` — the kids' quiz after a story: question, `choices` (JSON array), `answer` index.
- `lectures` — approved YouTube videos (ADR-0006): `provider_id`, title, channel, `audience` (adult|kids), duration, `thumbnail_url`, `views`. Meta `videos_fetched` tells "no key yet" from "none approved".
- `links` — approved external reading (`article|map|timeline|book`): title, publisher, https url, summary, licence.
- `search` — FTS5 **trigram** over normalized text.

### Release rule
Release packs contain only `status = 'approved'`. **An event that is not approved produces no release pack at all**: event approval covers its summary and route (ADR-0008), and every person and place it references must be approved in its own file (ADR-0009). Items and poems are gated one by one; a scene ships only if all its items are approved. `meta.include_drafts = 'true'` packs must never be bundled in a store build (CI fails the build — task DEV-03).

## 3. User DB schema (Drift, schemaVersion 1)

| Table | Key | Notes |
| --- | --- | --- |
| `profiles` | id (uuid) | display_name ≤ 40, level ∈ young/kids/teen/adult, archived |
| `progress` | (profile_id, content_id) | kind ∈ item/scene/station/poem/game, state ∈ started/completed, stars 0–3, cascade delete with profile |
| `bookmarks` | (profile_id, content_id) | |
| `sessions` | autoincrement | append-only; activity + duration for the parent dashboard |
| `installed_packs` | pack_id | version, schema_version, file, sha256, bytes, verified |
| `settings` | key | JSON string values |

All timestamps are UTC unix milliseconds. `PRAGMA foreign_keys = ON` on every open.

## 4. Migrations

- Content: the schema changes only with a `schema_version` bump; the builder writes it; the app refuses packs above `PackManifest.supportedSchemaVersion`. Additive changes first (new nullable columns/tables); a breaking change means the app ships support before packs use it.
- User DB: Drift `stepByStep` migrations; every released step is frozen; each step has a test that opens a dumped schema of the previous version (`drift_dev schema dump`) and migrates it with sample rows. **No migration may drop user rows.**

## 5. Search

- Normalization (identical in Python and Dart, shared vectors in `tools/tests/normalize_vectors.json`): remove tashkeel and tatweel; أ إ آ ٱ → ا; ى → ي; ة → ه; ؤ → و; ئ → ي; drop ﷺ and punctuation; collapse spaces.
- Index: FTS5 `trigram` (substring matching, so «غار» finds «الغار»، «غارًا»، «بغار» without a stemmer).
- Query: normalize; drop a leading «ال» from tokens longer than 4 letters; AND all tokens of ≥ 3 letters; tokens < 3 letters filter with `LIKE` on `norm`.
- Results group by kind (item, person, place, verse). Ranking v1: kind order then document order; BM25 tuning is task DB-06.
- A verse hit's `target_id` is the verse id; `SearchHit.parentId` is its poem (resolved from `verses`, not by parsing).
- Below the adult level, items with `kids_allowed = 0` are excluded from search too.

## 6. Pitfalls we have already hit or expect (read before touching data)

1. **Arabic search without normalization finds nothing.** Always normalize both sides with the shared function.
2. **Article/prefix problem** («الغار» vs «غار»): solved by trigram + article drop; don't switch tokenizers without re-running `tools/tests/test_pack.py`.
3. **ﷺ inside text breaks matching** — it is removed in normalization; never store a search key with it.
4. **Content update wiping progress** — impossible by design (two DBs). Don't "simplify" into one DB.
5. **Renumbered IDs orphan progress** — see ID policy.
6. **Drafts leaking to users** — builder default excludes drafts; CI checks store builds.
7. **Unverified downloads** — always verify size + sha256 before swapping (`PackManifest.verify`).
8. **Bidi in references** — render "1/485" with `TextDirection.ltr` inside RTL text.
9. **Kids exclusions** — items in `kids_rules.exclude_items_for_kids` get `kids_allowed = 0`; kids queries must filter on it (the repository does).
10. **Coordinates** — route stations have no verified coordinates yet; the map must render `coords_status != verified` as approximate.
