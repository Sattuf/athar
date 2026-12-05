# Media, lectures and poems — future scope with rules decided now

## Images (illustrations)
- Generated or drawn; prompts and the "no humans" suffix in `design/generation-prompts.md`.
- Every image passes the depiction checklist (`docs/QA_CHECKLIST.md §1`) and sharia review before it gets a path in a pack (`scenes.image_asset`).
- Delivered as WebP 1×/2×/3×; scene ≤ 300 KB at 2×. Stored in `content/assets/<event>/` with a `LICENSE.txt` stating origin (tool + plan, or artist).

## Audio
- Narrator: human recording (AI voice allowed only for prototypes, never shipped). One file per scene per level + a JSON cue file `[{"word":0,"start_ms":0,"end_ms":420}, …]` for word highlighting.
- SFX: natural sounds only; any melody/rhythm → rejected.

## Lectures (YouTube) — ADR-0006
- Curated list: `content/lectures/<collection>.json` — channel/playlist ids, speaker, linked event ids. Reviewed like any content.
- CI job `youtube-catalog.yml` (scheduled, off until the secret `YOUTUBE_API_KEY` exists) fetches metadata with the YouTube Data API v3 and builds a `lectures` pack.
- App: metadata browsable offline; playback via the official embedded player, internet required, clearly labelled. **No downloading, no caching of video, no key in the app.** Adult identity only in phase 2.

## Poems, including «البردة»
- «البردة» can mean two different poems — decide which before work starts:
  1. **«بانت سعاد» لكعب بن زهير رضي الله عنه** — inside Sīrat Ibn Hishām itself; fits our source method directly.
  2. **«الكواكب الدرية» (البردة) للبوصيري** — a later poem (7th c. AH), outside our main source. Some scholars object to certain verses; whether to include it, fully or partly, is a **sharia-reviewer decision recorded per verse** (`verses.status`, future column).
- Both are public domain as texts; recitation recordings and modern sharḥ are not — need permission.
- Each poem: verses, per-verse `aqwal`, sharḥ from a named source with refs, audience flag.

## More events
Pure content work (see `docs/CONTENT_PIPELINE.md`). Expect ~1 pack per event; search spans all installed packs.
