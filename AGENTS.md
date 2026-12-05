# AGENTS.md — اقرأ هذا أولًا / Read this first

You are working on **أثَر (Athar)**: an open-source, offline-first app that teaches the Sīra of the Prophet ﷺ to children (4–12) and adults, where **every piece of information is traceable to its page in the source**. Phase 1 is one event: the Hijra. Everything is built so the next hundred events, lectures and poems are *content*, not code.

This file is the contract for every agent (human or AI). If a task conflicts with it, stop and ask in the PR — do not improvise.

## 1. Non-negotiable rules (break one = PR rejected)

1. **No depiction — ever.** No image, icon, illustration, animation, shadow, silhouette, hand, foot, voice-acting or 3D model of the Prophet ﷺ, any prophet, companion or member of the Prophet's household — and **no human figures at all inside the time of the events** (no crowds, no distant figures). Stories are told through places, traces, light, calligraphy and a contemporary narrator's voice. Generic UI icons that show a person are banned too (use the name-tag icon). See `docs/PRODUCT.md §2`.
2. **No unsourced content.** Every narrated item carries `layer` + `refs` (book, vol, page). Nothing reaches users unless `status: approved` with `reviewed_by` set by the sharia reviewer. Release builds never use `--include-drafts`.
3. **No hadith-style grading.** We do not label narrations صحيح/ضعيف. We show the narration **layer** from Ibn Hishām's book: `ishaq` (قال ابن إسحاق), `hisham` (قال ابن هشام), `poetry` (شعر), `aqwal` (فيه أقوال). Never present `aqwal` as an error or danger (no red).
4. **Writing rules:** ﷺ after the Prophet's name/title in *our* wording (single glyph U+FDFA, never an image) — enforced by `tools/validate_content.py`. رضي الله عنه/عنها after a companion's first mention per screen. Qur'an in the Mushaf font between ﴿ ﴾ with sūra + āya. Hijri date first, Gregorian smaller. **Western digits 123.**
5. **No music, no rhythm.** Only a human narrator, natural sound effects, and a non-musical success sound.
6. **Children's privacy.** No accounts, no analytics SDKs, no ads, no network calls from kids' screens. Everything personal stays on the device.
7. **Accessibility is a requirement, not a polish task:** WCAG AA contrast (tested in CI), touch ≥ 44 / 56 / 64 px (adult / kids / young), RTL everywhere, works at 360 px, reduce-motion honoured.
8. **Design tokens only.** No hard-coded colours, sizes, radii or durations in widgets. Change `design/tokens.json` → run `python3 tools/gen_flutter_tokens.py`.
9. **Content and user data never mix.** Content = replaceable read-only packs. User data = the user's DB, never wiped by a content update. See `docs/DATA_MODEL.md`.
10. **IDs are forever.** A content ID, once released, is never renamed, reused or deleted — only deprecated.

## 2. Repository map

| Path | What | Owner role |
| --- | --- | --- |
| `apps/athar/` | Flutter app (Android, iOS, Web, Windows, macOS, Linux) | frontend |
| `packages/athar_core/` | Pure Dart: `Result`, failures, Arabic normalization | architect |
| `packages/athar_design_system/` | Tokens (generated), themes, shared widgets | design-system |
| `packages/athar_content/` | Content entities, `ContentRepository`, SQLite pack reader | database |
| `packages/athar_user_data/` | User DB (Drift): profiles, progress, bookmarks, settings | database |
| `content/` | **Source of truth for all content** (JSON) + schema + SQL | content / sharia-reviewer |
| `tools/` | Python: validate content, build packs, generate tokens + tests | database / devops |
| `design/` | `tokens.json`, image/audio generation prompts, design links | design-system |
| `docs/` | Product, architecture, ADRs, data model, screens, tasks | architect |
| `roles/` | One brief per agent role | — |
| `.github/` | CI, content release, templates, CODEOWNERS | devops |

## 3. Before you start any task

1. Read `docs/PRODUCT.md` (10 min) and your role file in `roles/`.
2. Find your task in `docs/TASKS.md`. Do only that task; note follow-ups as new issues.
3. Check the screen in `docs/screens/*.png` and its spec in `docs/SCREENS.md`. The design canvas (link in `design/LINKS.md`) is the master; screenshots are its export.
4. Check the relevant ADR in `docs/adr/`. If you need to break an ADR, write a new ADR in the PR — never silently.

## 4. Definition of done (every PR)

- [ ] `python3 tools/validate_content.py` and `python3 -m pytest tools/tests` pass
- [ ] `flutter analyze` clean; `flutter test` passes (incl. contrast test)
- [ ] New screen/widget: golden test at 360 px RTL, light + dark; screenshot attached to the PR
- [ ] No hard-coded design values; no new dependency without a line in the PR explaining why
- [ ] DB schema change → version bump + migration + migration test (`docs/DATA_MODEL.md §Migrations`)
- [ ] PR template checklist completed (includes the depiction check)

## 5. Never

- Never commit API keys (YouTube etc.). Keys live in GitHub Actions secrets, used only in CI.
- Never download/cache YouTube video files (YouTube ToS). Lectures stream in the official embedded player.
- Never put content text into the user DB, or user data into a content pack.
- Never edit `athar_tokens.dart` or `*.g.dart` by hand.
- Never merge content without the sharia reviewer's approval (CODEOWNERS enforces it).
