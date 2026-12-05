# Design system

**Master:** the design canvas (link in `design/LINKS.md`) — pages «الدفعة 1» (direction, tokens, type), «الدفعة 2» (guide, icons, components with states), «الدفعة 3» (screens). `docs/screens/` is an export.

## Tokens
- Source: `design/tokens.json` — 2 identities (adult, kids) × 2 themes (light, dark), spacing, radii, sizes, fonts, motion.
- Generated: `packages/athar_design_system/lib/src/tokens/athar_tokens.dart` via `python3 tools/gen_flutter_tokens.py`. Never hand-edit.
- Contrast is a test: `packages/athar_design_system/test/contrast_test.dart`. Adding a text/background pair = adding it to the test.
- Known constraints: decorative gold #B08D57 is 2.75:1 → decoration only; `icon/gold` (3.56:1) for large icons; `text/gold` for text. **White text is banned on kids palm and sunset surfaces** (2.8 / 2.5:1).

## Themes
`AppTheme.adult(brightness)` and `AppTheme.kids(brightness, level:)`. Neutral screens use adult. Kids `young` level: touch 64, radius 28, no mandatory text (icon + audio on first tap, action on second).

## Components (build order, each with only the states it needs)
| Component | States | Board |
| --- | --- | --- |
| Buttons: primary/secondary/text/icon (adult) | default, hover (web/desktop), pressed, focus, disabled, loading | 08 |
| Buttons: kids puffy + icon | default, pressed (drops 6px, shadow 0), focus (4px ring), disabled (lock icon) | 09 |
| LayerBadge (طبقة الخبر) | 4 layers; dashed border for `aqwal` | 08 — reference implementation in code |
| SourceRef + SourceSheet | marker → sheet: book, vol, page, edition, verbatim quote, copy citation | 08, A-Source |
| Search field + filter chips | default, focus, filled, empty result | 08 |
| Cards: event, person (name in calligraphy, no image), place, poem | default, downloaded badge | 08 |
| Download row | not downloaded, downloading (progress), downloaded, update available | 08 |
| Timeline: event dot, period bar, selected | zoom days ↔ years | 08, A-Timeline |
| Map markers: city, well, mountain, cave, battle site, route | adult atlas / kids game | 07 |
| Audio player with word highlight | playing, paused, word tap = replay word | 09 |
| Question card + choices | default, selected, correct, try again (no red, no ✕) | 09 |
| Stars, badge, segmented progress | — | 09 |
| Parental gate | words-based arithmetic, changes each time | 09, P-Lock |
| Guide «سَهْم» | 6 moods × 4 poses (Lottie) | 06 |
| Empty / offline states | — | 08 |

## Icons
SVG on a 24 px grid, 1.5 px stroke (kids 2.25). Directional icons mirror in RTL (`matchTextDirection`); play, clock, digits, star never mirror. Source SVGs are drawn on board 07; export task DS-03.

## Fonts (bundle locally — offline)
IBM Plex Sans Arabic, Amiri, Amiri Quran (placeholder), Baloo Bhaijaan 2 — all SIL OFL. Mushaf font (KFGQPC Uthmanic Hafs): **check its licence terms before bundling** (task LEG-02).

## Motion
Adult 200–300 ms ease-out, no bounce. Kids 300–500 ms with light overshoot; celebrations ≤ 2 s. Reduce-motion = 150 ms fade. Lottie ≤ 150 KB.

## Catalog and goldens
Widgetbook app (`apps/widgetbook`, task DS-05) shows every component × state × identity × theme × RTL. Golden tests at 360 px for each.
