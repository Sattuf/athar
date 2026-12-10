<div dir="rtl">

# أثَر — السيرة النبوية موثّقة بمصادرها

تطبيق مفتوح المصدر يعلّم سيرة النبي ﷺ للصغار والكبار، ويعمل دون إنترنت، وكل خبر فيه يعود إلى صفحته في الكتاب. السيرة كاملة في 26 فصلًا من سيرة ابن هشام، لكلٍّ منها نسخة للكبار ونسخة قصصية للأطفال مع عبرة واختبار.

- **بلا تجسيد:** القصة تُروى بالمكان والأثر والضوء والخط وصوت الراوي.
- **موثّق:** كل خبر مع طبقته في الكتاب (قال ابن إسحاق، قال ابن هشام، شعر، فيه أقوال) والجزء والصفحة.
- **للعائلة:** ثلاثة مستويات للأطفال، ولوحة للوالدين، ولا حسابات ولا إعلانات ولا تتبّع.
- **كل المنصات:** أندرويد، iOS، الويب، Windows، macOS، Linux — بـ Flutter.

</div>

# Athar — the Sīra, sourced

Open-source, offline-first Flutter app teaching the life of the Prophet ﷺ to children and adults. Every item links to its page in the source. No depiction of any person. No accounts, ads or tracking.

| Start here | |
| --- | --- |
| Contributors & AI agents | [`AGENTS.md`](AGENTS.md) → your file in [`roles/`](roles/) |
| What we build and why | [`docs/PRODUCT.md`](docs/PRODUCT.md) |
| How it is built | [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md), [`docs/adr/`](docs/adr/) |
| Data & search | [`docs/DATA_MODEL.md`](docs/DATA_MODEL.md) |
| Screens | [`docs/SCREENS.md`](docs/SCREENS.md) |
| Work to do | [`docs/TASKS.md`](docs/TASKS.md) |
| Fix a content mistake | open an issue «تصحيح محتوى» |

## Quick start

Needs Flutter 3.47+ (stable), Python 3.10+, and on Windows "Desktop development with C++" (Visual Studio 2022).

```bash
pip install -r tools/requirements.txt
python3 tools/source_text.py fetch          # source text for quote checks (not committed)
python3 -m pytest tools/tests && python3 tools/validate_content.py --require-sources

# Dev pack → bundled into the app. --include-drafts is for local preview only:
# a release build refuses draft packs and shows a gold «نسخة معاينة» banner in debug/profile.
for d in content/events/*/; do python3 tools/build_pack.py "$d" apps/athar/assets/packs --version 0.2.0-dev --include-drafts; done

flutter pub get                                                   # workspace root
(cd packages/athar_user_data && dart run build_runner build -d)  # Drift code
cd apps/athar && flutter run -d windows                           # or: -d android, -d chrome is not supported yet (ARC-02)
```

Built packs are never committed (`apps/athar/assets/packs/` is ignored); they are rebuilt from `content/`.

### Videos, external reading, pictures (maintainer tools — the app itself never goes online)

```bash
cp .env.example .env          # then put your key: YOUTUBE_API_KEY=...   (.env is git-ignored; never commit a key)
python3 tools/youtube_search.py                # all events; or: --event badr   --dry-run (print queries)
python3 tools/fetch_external.py                # Ibn Hishām page on Shamela + Arabic Wikipedia summary, per event
python3 tools/images_needed.py                 # regenerate IMAGES_NEEDED.md from content
```

- Results are cached as JSON in `content/media/youtube/` and `content/external/`, reviewed (`status: approved`), then bundled into the
  packs on the next build. Settings and the trusted-channel whitelist: `content/media/youtube_config.json`.
- Without a key the tool writes `_status.json` and the app's «فيديو» tab says the key is required.
- Pictures: drop a JPG at its path from [`IMAGES_NEEDED.md`](IMAGES_NEEDED.md) and rebuild — it shows with no code change.
- Decisions taken while building this: [`DECISIONS.md`](DECISIONS.md).

### Tests

| What | Command |
| --- | --- |
| Content, quotes on their page, shared entities, pack builder, review report, event folders, author's helper, local witness | `python3 -m pytest tools/tests` (164) — incl. YouTube search & ranking, external reading, caches (no network), and the integrity of every chapter (adult + kids versions, refs, no placeholder text) |
| Repositories, installer (ADR-0008), normalisation; the built packs together, if built | `dart test` in `packages/athar_content`, `athar_user_data`, `athar_core` |
| Contrast (WCAG AA) | `flutter test` in `packages/athar_design_system` |
| Every route at 360 px, RTL, light + dark; lessons, videos, external reading, kids quiz; pictures appear once bundled; game rules; parent gate | `flutter test` in `apps/athar` (97) |

### What the demo contains

- **The whole Sīra, birth to death ﷺ, in 26 events** (`content/events/*`, ordered by `sort_key`): 395 narrations, each
  quote verbatim on its cited page of al-Saqqa's Ibn Hishām, 89 people/places. **All `draft`**: a release build ships none of
  it until the sharia reviewer approves (REV-03). Every event has a kids' story (107 scenes in 3 levels),
  a moral and a 3-question quiz, and 2–3 adult lessons (57) citing their narrations; routes for the Hijra and Badr; poems for the Hijra;
  51 external readings.

- **Adults:** home, timeline (sections), event page (details · people · places · narrations by layer · lessons · videos · external reading · sources), schematic route map with
  21 stations, people, poems with hemistichs, local search (Ctrl+K), bookmarks, "about sources".
- **Kids (4–6 / 7–9 / 10–12):** home with the guide «سَهْم» and a story picker — 26 stories; journey, word highlight,
  the moral and a quiz at the end of each story, order game, walk game (the Hijra and Badr routes), reward.
- **Parents:** word-arithmetic gate, weekly summary, level, kids' videos (watched with a parent, never on kids' screens), settings (theme, text size, reduce motion, reading speed).
- Pictures are files at fixed paths (places and objects only — AGENTS.md §1); until a file exists a plain placeholder shows. Nothing is drawn in code.
- Everything is offline; no accounts or analytics. The only links that leave the app (a video's embedded player, an article) are on adult and parents' screens.

See [`docs/RELEASE.md`](docs/RELEASE.md) before shipping anything.

Licences: see [`docs/LICENSING.md`](docs/LICENSING.md).
