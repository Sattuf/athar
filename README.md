<div dir="rtl">

# أثَر — السيرة النبوية موثّقة بمصادرها

تطبيق مفتوح المصدر يعلّم سيرة النبي ﷺ للصغار والكبار، ويعمل دون إنترنت، وكل خبر فيه يعود إلى صفحته في الكتاب. المرحلة الأولى: حدث الهجرة من سيرة ابن هشام.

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

### Tests

| What | Command |
| --- | --- |
| Content, quotes on their page, shared entities, pack builder, review report, event folders, author's helper, local witness | `python3 -m pytest tools/tests` (73) |
| Repositories, installer (ADR-0008), normalisation; the built packs together, if built | `dart test` in `packages/athar_content`, `athar_user_data`, `athar_core` |
| Contrast (WCAG AA) | `flutter test` in `packages/athar_design_system` |
| Every route at 360 px, RTL, light + dark; game rules; parent gate | `flutter test` in `apps/athar` (83) |

### What the demo contains

- **The whole Sīra, birth to death ﷺ, in 26 events** (`content/events/*`, ordered by `sort_key`): 395 narrations, each
  quote verbatim on its cited page of al-Saqqa's Ibn Hishām, 89 people/places. **All `draft`**: a release build ships none of
  it until the sharia reviewer approves (REV-03). Kids' stories exist for 11 events, routes for the Hijra and Badr, poems for the Hijra.

- **Adults:** home, timeline (sections), event page (details · people · places · narrations by layer · sources), schematic route map with
  21 stations, people, poems with hemistichs, local search (Ctrl+K), bookmarks, "about sources".
- **Kids (4–6 / 7–9 / 10–12):** home with the guide «سَهْم» and a story picker — 11 stories (the Hijra's 7 scenes, 4 each for 10 other
  events), each scene drawn as a place; journey, word highlight, order game, walk game (the Hijra and Badr routes), reward.
- **Parents:** word-arithmetic gate, weekly summary, level, settings (theme, text size, reduce motion, reading speed).
- Scene art is drawn in code: places, traces and light only — no human or animal figures (AGENTS.md §1).
- Everything is offline; no accounts, analytics or network calls.

See [`docs/RELEASE.md`](docs/RELEASE.md) before shipping anything.

Licences: see [`docs/LICENSING.md`](docs/LICENSING.md).
