# Tasks — phase 1 (Hijra)

Each task: ID · role · depends on · done when. Open one GitHub issue per task with the same ID. Work top to bottom inside a phase; phases can overlap where dependencies allow.

## Phase 0 — Foundation (week 1)

| ID | Role | Task | Depends | Done when |
| --- | --- | --- | --- | --- |
| DEV-01 | devops | Create the GitHub repo, push this tree, protect `main` (PR + CI + 1 review), enable CODEOWNERS | — | push to main blocked without review |
| DEV-02 | devops | Make CI green: `ci.yml` runs pytest, validator, `flutter analyze`, `flutter test` for all packages | DEV-01 | badge green on main |
| ARC-01 | architect | `cd apps/athar && flutter create --platforms=android,ios,web,windows,macos,linux --project-name athar .` (keep existing lib/), make the workspace resolve and compile | DEV-01 | app runs on Android + Windows + web showing the TODO router |
| DB-01 | database | `dart run build_runner build` for `athar_user_data`; first schema dump committed under `packages/athar_user_data/drift_schemas/` | ARC-01 | generated code compiles; dump exists |
| DS-01 | design-system | Contrast test runs in CI; fix anything it finds | DEV-02 | test green |
| LEG-01 | maintainer | Confirm licences (`docs/LICENSING.md`), add LICENSE files | — | files present |
| LEG-02 | maintainer | Verify Mushaf font licence; choose font accordingly | — | decision in DECISIONS (PRODUCT §6) |

## Phase 1 — Data layer (weeks 1–2)

| ID | Role | Task | Depends | Done when |
| --- | --- | --- | --- | --- |
| DB-02 | database | Bundle the dev pack: CI builds `hijra` pack and copies it to `apps/athar/assets/packs/` for debug builds only | DEV-02 | debug app opens the pack |
| DB-03 | database | `PackInstaller` per ADR-0008 §3: copy bundled pack on first run to `packs/<id>/<id>-<version>.db`, verify, record in `installed_packs`, open read-only | DB-01, DB-02 | survives reinstall/upgrade; unit tests incl. bad meta / path / size |
| DB-04 | database | Integration test: Dart `SqliteContentRepository.search` == Python `tools/tests/test_pack.py` results on the same pack | DB-02 | test green in CI |
| DB-05 | database | User repositories: profiles, progress, bookmarks, sessions, settings (interfaces in domain, Drift impl) | DB-01 | fakes for tests provided |
| DB-06 | database | Search ranking (kind order, then BM25 within kind); short-token LIKE path | DB-04 | ranking test with 10 queries |
| DB-07 | database | Pack update flow per ADR-0008 §3 (signed index, no downgrade, versioned files, rollback) behind a feature flag; adult/parent only | DB-03, DEV-07 | failure-injection tests, works on Windows with the old pack open |
| CNT-03 | content | Fill each item's `people` / `places` lists (builder and validator ready, ADR-0009) | — | every item linked |
| CNT-04 | sharia-reviewer | Review the 21 shared people/places (`content/people`, `content/places`): names, honorifics (2 are `to_review`) | — | all `approved` |
| CNT-05 | content | Research coordinates for places with a named source (`coords_source`) | — | no `to_research` left |

## Phase 2 — Design system (weeks 1–3, parallel)

| ID | Role | Task | Depends | Done when |
| --- | --- | --- | --- | --- |
| DS-02 | design-system | Add fonts (OFL) to assets; type scale widgets | LEG-02 | text renders offline |
| DS-03 | design-system | Export the 32 icons + 8 map markers (board 07) to SVG; `AtharIcon` widget with RTL mirroring list | — | icons replace Material placeholders |
| DS-04 | design-system | Components from `docs/DESIGN_SYSTEM.md` table, with all listed states | DS-02, DS-03 | each has golden tests |
| DS-05 | design-system | Widgetbook catalog app | DS-04 | every component × state × identity × theme |
| DS-06 | illustration | Guide «سَهْم»: final character + 6 moods (PNG) + 4 Lottie motions ≤150 KB | sharia OK | assets in `content/assets/guide/` |

## Phase 3 — Screens (weeks 3–6)

Build in this order; each = one PR with goldens + screenshot vs `docs/screens/`.

| ID | Screen(s) | Depends |
| --- | --- | --- |
| FE-01 | Splash, Age, profile creation | DS-04, DB-05 |
| FE-02 | A-Home, bottom nav, desktop side rail | DS-04 |
| FE-03 | A-Event + A-Source (2-tap rule) | DB-03, DS-04 |
| FE-04 | A-Timeline | FE-03 |
| FE-05 | A-Person, A-Poem | FE-03 |
| FE-06 | A-Search | DB-06 |
| FE-07 | A-Map (schematic first; real map after GEO-01) | FE-03 |
| FE-08 | P-Lock, P-Dashboard, P-Settings | DB-05 |
| FE-09 | K-Young, K-Home | DS-06, DB-05 |
| FE-10 | K-Journey, K-Story (audio + word highlight) | AUD-01 |
| FE-11 | K-Order game | FE-10 |
| FE-12 | K-Walk game | FE-10 |
| FE-13 | K-Reward + certificate (PDF/PNG export) | FE-12 |
| FE-14 | Responsive pass 600 / 1024 / 1440 + keyboard on desktop | all FE |

## Phase 4 — Content, media, review (parallel from week 1)

| ID | Role | Task |
| --- | --- | --- |
| REV-01 | sharia reviewer | Answer the 8 questions in the content doc; set statuses in `content/events/hijra/sections/*.json` via PR (use the **review-report** artifact of the PR's CI run) |
| REV-03 | sharia reviewer | Review the 25 events added from al-Saqqa (mawlid → wafat, 358 narrations, 68 new people/places, several `to_review` honorifics); approve per section via PR with the **review-report** artifact |
| CNT-06 | content | Scenes, routes and poems beyond the Hijra. Done as drafts: 4 scenes each for 10 events (mawlid, kafala, kaaba, mabath, habasha, taif, muakha, badr, khandaq, fath) and the Badr route (21 stations, 1/613–616). Left: poems with verses checked on their page, scenes for the remaining events, routes for other marches |
| REV-02 | sharia reviewer | Review/approve the drafted «الدروس» (57), kids' morals and quizzes (26 × 3) — all marked as our wording, each citing its narrations |
| CNT-01 | content | Sharḥ for the poem verses from a named source with refs |
| GEO-01 | content | Research coordinates for 21 route stations from كتب البلدان; mark `verified` / `approximate` with refs |
| IMG-01 | illustration | Produce the 133 pictures in `IMAGES_NEEDED.md` (26 heroes 1600×900, 107 scenes 1200×560, JPG at their fixed paths); depiction checklist |
| REV-05 | sharia reviewer | Fill `whitelist_channels` in `content/media/youtube_config.json`; review fetched videos (adult + kids: no depiction, no music) and external readings in `content/external/` |
| MED-01 | maintainer | Put `YOUTUBE_API_KEY` in `.env` (or the CI secret) and run `tools/youtube_search.py` |
| AUD-01 | audio | Record narrator for 7 scenes × 3 levels + cue files; 6 SFX |

## Phase 5 — Release (weeks 7–8)

| ID | Task |
| --- | --- |
| QA-01 | Full `docs/QA_CHECKLIST.md` pass on Android phone, iPad, Windows, web |
| QA-02 | Usability tests (5 kids, 5 adults, 5 parents) — record results in an issue |
| DEV-03 | Store build guard: CI fails if a bundled pack has `include_drafts = true` |
| DEV-04 | CI: editing an approved item resets status (diff against main) |
| DEV-05 | Content release workflow → app bundles latest approved packs |
| DEV-07 | Sign `index.json` with Ed25519 in `content-release` (protected environment); public key list in the app (ADR-0008 §2) |
| DEV-08 | Tag protection for `content-v*`; pin third-party actions to commit SHAs (ADR-0008 §4) |
| ARC-02 | ADR: web support for packs and Drift (sqlite3 WASM + OPFS) or drop web from phase 1 — before ARC-01 claims web works |
| PRV-01 | Decide Android auto-backup of the user DB under ADR-0007 (`allowBackup` / backup rules) |
| DEV-06 | Releases: Play Store (internal), TestFlight, GitHub Releases for Windows (MSIX) / macOS (dmg) / Linux (AppImage), web on GitHub Pages |
