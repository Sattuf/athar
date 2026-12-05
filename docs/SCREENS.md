# Screens (phase 1 — Hijra)

Exported from the design canvas page «الدفعة 3». 360 px wide, RTL, 2× PNG. Artwork in these screens is **placeholder** — final images come from the generation pipeline (`design/generation-prompts.md`) after review.

Acceptance for every screen: matches the PNG within tokens; works at 360 / 600 / 1024 / 1440; RTL; light + dark; screen-reader labels on every interactive element; golden test.

| Screen | Route · identity | Spec |
| --- | --- | --- |
| ![Splash](screens/Splash.png) | **Splash**<br>`/` · adult | Logo, tagline, «ابدأ». First run works offline. |
| ![Age](screens/Age.png) | **Age**<br>`/age` · adult | 4 cards (young/kids/teen/adult) + parent entry. Choice saved to the active profile. |
| ![A-Home](screens/A-Home.png) | **A-Home**<br>`/adult` · adult | Continue-reading card with progress; 4 explore tiles; «أحداث أخرى قريبًا»; bottom nav (5 tabs). |
| ![A-Event](screens/A-Event.png) | **A-Event**<br>`/adult/event/:id` · adult | Scene header, date (hijri first), 3-line summary with ref, tabs: details/people/places/narrations/lessons/sources. Each item: text + SourceRef + LayerBadge. Lessons only after review. |
| ![A-Source](screens/A-Source.png) | **A-Source**<br>`sheet` · adult | Second tap. Book, vol, page, editors, verbatim quote, copy citation («ابن هشام، السيرة النبوية، ت. السقا وآخرين، 1/ 485»). |
| ![A-Timeline](screens/A-Timeline.png) | **A-Timeline**<br>`/adult/timeline` · adult | Vertical on phone, horizontal ≥1024. Dot = event, bar = period, big dot = selected. No date not stated by the source. |
| ![A-Map](screens/A-Map.png) | **A-Map**<br>`/adult/map` · adult | Atlas style. Route per Ibn Isḥāq, 21 stations; approximate positions marked; bottom sheet with source + «فيه أقوال». Schematic until GEO tasks are done. |
| ![A-Person](screens/A-Person.png) | **A-Person**<br>`/adult/person/:id` · adult | Name in Amiri (no image), honorific, role, relations diagram, «ورد في» list with refs. |
| ![A-Poem](screens/A-Poem.png) | **A-Poem**<br>`/adult/poem/:id` · adult | Verses as two hemistichs (stack <400 px), aqwal badge per verse, sharh after review, Ibn Hishām's note. |
| ![A-Search](screens/A-Search.png) | **A-Search**<br>`/adult/search` · adult | Local search only (stated). Filters by kind, highlighted match, layer + ref per hit. |
| ![K-Young](screens/K-Young.png) | **K-Young**<br>`/kids (young)` · kids | No mandatory text: listen (story), journey, play. Each button speaks its name on first tap, acts on second. Parent lock icon. |
| ![K-Home](screens/K-Home.png) | **K-Home**<br>`/kids` · kids | Guide greeting, journey card with 7-segment progress, «تابع القصة», 2 games, parent entry. |
| ![K-Journey](screens/K-Journey.png) | **K-Journey**<br>`/kids/journey` · kids | 7 stations on a winding path: done (palm + check + stars), current (bigger, halo, guide pointing), locked (lock). |
| ![K-Story](screens/K-Story.png) | **K-Story**<br>`/kids/story/:scene` · kids dark | Scene image (generated, no humans), narrated text with current-word highlight, prev / pause / next, 7 dots. |
| ![K-Order](screens/K-Order.png) | **K-Order**<br>`/kids/game/order` · kids | Drag 4 picture cards into slots 1–4. Wrong = gentle «حاول مرة أخرى». |
| ![K-Walk](screens/K-Walk.png) | **K-Walk**<br>`/kids/game/walk` · kids | Tap the glowing star; the guide flies to the next station and its name is revealed + spoken. |
| ![K-Reward](screens/K-Reward.png) | **K-Reward**<br>`/kids/reward` · kids | Guide celebrate (≤2 s), stars, badge, certificate, home. |
| ![P-Lock](screens/P-Lock.png) | **P-Lock**<br>`gate` · adult | Word-arithmetic question, numeric input. Changes every time. |
| ![P-Dashboard](screens/P-Dashboard.png) | **P-Dashboard**<br>`/parents` · adult | Child chips; 5-second summary card (stations, minutes, games, stars); station list; level and sound shortcuts. |
| ![P-Settings](screens/P-Settings.png) | **P-Settings**<br>`/parents/settings` · adult | Level, narrator, speed, reduce motion, theme, text size, downloads, about sources. |
