# Build plan — phase 1 demo (Hijra)

This file records the scope and the decisions taken to turn the bootstrap into a runnable, reviewable app.
The product, data model, architecture and screen specs are **not** repeated here — they live in
`docs/PRODUCT.md`, `docs/DATA_MODEL.md`, `docs/ARCHITECTURE.md`, `docs/SCREENS.md` and the ADRs.

## Goal
A complete, runnable phase-1 app (adult, kids, parents) over the Hijra content pack, on Windows desktop and
Android, that a reviewer can open and walk through end to end — without breaking any rule in `AGENTS.md`.

## MVP (built now)
| Area | Screens / parts | Tasks covered |
| --- | --- | --- |
| Data | `PackInstaller` (bundled pack → app dir, sha256 + meta checks, `installed_packs`), user repositories (profiles, progress, bookmarks, sessions, settings) | DB-02, DB-03, DB-05 |
| Onboarding | Splash, Age (+ profile creation) | FE-01 |
| Adult | Home + bottom nav / desktop rail, Event + Source sheet, Timeline, Map (schematic), Person, Poem, Search, Bookmarks, More | FE-02 … FE-07 |
| Kids | Young, Home, Journey, Story (timed word highlight), Order game, Walk game, Reward | FE-09 … FE-13 (no certificate export) |
| Parents | Lock (word arithmetic), Dashboard, Settings | FE-08 |
| Quality | unit tests (core, content, user data, installer), widget tests for every screen at 360 px RTL light + dark, CI | DEV-02 |

## Decisions taken (defaults, no question needed)
1. **Content is still all `draft`.** The demo runs in **debug** with the dev pack (`--include-drafts`) and shows a
   permanent «نسخة معاينة — المحتوى لم يُراجَع بعد» banner. A **release** build refuses any pack whose
   `meta.include_drafts = true` (runtime guard, in addition to DEV-03) and shows «لا محتوى معتمد بعد».
   No public deployment (web/Pages/stores) until REV-01 approves content.
2. **Platforms verified:** Windows desktop and Android. Web stays out until ARC-02 (sqlite3 WASM) is decided.
3. **No audio yet (AUD-01).** Story word highlight follows a reading-pace timer; no TTS (rule 5: human narrator only).
4. **Scene art is drawn in code** (places, sky, light — never people), as placeholders until IMG-01.
5. **Fonts:** IBM Plex Sans Arabic, Amiri, Baloo Bhaijaan 2 bundled from the official Google Fonts repo (OFL).
   The Mushaf font is not bundled (LEG-02); Qur'an text falls back to Amiri.
6. **People ↔ items links are empty (CNT-03).** Person pages say so instead of guessing by text match.
7. **Pack update / download (DB-07) stays off** behind its flag; Settings shows it as «قريبًا».

## Out of scope (phase 1 demo)
Pack signing (DEV-07), downloads (DB-07), certificate PDF export, Widgetbook (DS-05), the 32-icon SVG set (DS-03 —
Material icons that do not depict people are used meanwhile), final images and audio, store releases.

## Risks
| Risk | Mitigation |
| --- | --- |
| Draft content shown as if approved | debug-only dev pack + banner + release guard + test |
| Golden images differ by OS | widget smoke tests run everywhere; pixel goldens are generated in CI only (follow-up) |
| Drift/sqlite native libs per platform | `sqlite3_flutter_libs`; Windows and Android built locally |

## Test plan
- **Python:** `pytest tools/tests` — builder gate, search, coords, ids, validator.
- **athar_core:** normalization vectors shared with Python.
- **athar_content:** repository contract over a fixture pack; installer (good pack, bad sha, bad meta, drafts in release).
- **athar_user_data:** repositories on an in-memory Drift DB; cascade on profile delete; settings round-trip.
- **apps/athar:** every route renders at 360×800, RTL, light + dark, with a fake content repository and an in-memory
  user DB, with no overflow and no exception; kids routes never receive a kids-excluded item; parental gate logic.
