# Architecture

**Style:** Clean Architecture, *feature-first*, offline-first, content-as-data. Pragmatic: layers exist to keep content, storage and UI replaceable — not to produce ceremony. Decisions and their reasons are in `docs/adr/`.

## 1. The big picture

```mermaid
flowchart LR
  subgraph GitHub["GitHub (open source)"]
    C[content/*.json<br/>source of truth] -->|PR + CI validate<br/>+ sharia review| M[main]
    M -->|tag content-vX| R[Release assets:<br/>packs *.db + manifests + index.json]
  end
  subgraph Device["Device (offline)"]
    B[Bundled packs<br/>in app assets] --> P[(Content packs<br/>read-only SQLite)]
    R -. optional download,<br/>sha256 verified .-> P
    U[(User DB<br/>Drift / SQLite)]
    P --> CR[ContentRepository]
    U --> UR[User repositories]
    CR --> F[Features<br/>domain → presentation]
    UR --> F
  end
```

- The app ships with the approved packs **inside its assets**, so the first run needs no network.
- When online (adult/parent screens only), it may fetch `index.json` from the latest content release, download newer packs, verify sha256, and swap atomically.
- Lectures (later) stream from YouTube's official embedded player — the only feature that needs a connection, and it says so.

## 2. Packages and the dependency rule

```
apps/athar ──► athar_design_system ──► (flutter only)
     │
     ├──► athar_content ──► athar_core
     └──► athar_user_data ──► athar_core
```

- `athar_core` — pure Dart. `Result<T>`, `Failure`, `normalizeArabic()`. No Flutter, no IO.
- `athar_content` — domain entities + `ContentRepository` interface (domain) and `SqliteContentRepository` (data). Knows SQL; exposes none of it.
- `athar_user_data` — Drift user database. Exposes repositories, never Drift classes, to features.
- `athar_design_system` — tokens, themes, shared widgets. Knows nothing about content.
- `apps/athar` — composition root (DI with Riverpod providers), router, and features.

**Arrows point inward only.** A package never imports the app. A feature never imports another feature (shared things move down into a package).

## 3. Inside a feature

```
features/event/
  domain/         entities that only this feature needs; use cases ONLY when there is logic
                  (e.g. "items visible for this reading level", "build source citation text")
  data/           adapters that call ContentRepository / user repositories and map results
  presentation/   screens, widgets, Riverpod Notifiers. Reads state, renders, sends intents.
```

Pragmatism rules:
- No use case that only forwards a call. Call the repository from the notifier.
- No generic `BaseRepository`, `BaseUseCase<T,P>` or mappers for identical shapes.
- Errors cross layers as `Result`/`Failure`, never as exceptions. The UI maps each `Failure` to Arabic copy (UX copy lives in `apps/athar/lib/l10n`).

## 4. State, routing, DI

| Concern | Choice | ADR |
| --- | --- | --- |
| State + DI | Riverpod 2 (`Notifier`/`AsyncNotifier`, providers as composition root) | 0005 |
| Routing | go_router; routes = `docs/SCREENS.md` | 0005 |
| Content storage | read-only SQLite packs via `sqlite3` | 0002, 0004 |
| User storage | Drift over SQLite, versioned migrations | 0004 |
| Audio | just_audio (word timings from a JSON cue file per scene) | — |
| Animation | Lottie ≤150 KB, all durations via `Motion.of(context)` | — |

## 5. Platforms and layout

One codebase: Android, iOS, Web, Windows, macOS, Linux.

| Width | Layout |
| --- | --- |
| < 600 | phone: bottom navigation (adult), full-screen kids |
| 600–1023 | tablet: two panes on event pages (content + sources) |
| ≥ 1024 | desktop/web: side navigation rail, content max-width 760 for reading, map and timeline full width |

Desktop adds keyboard shortcuts (search `Ctrl/Cmd+K`, back `Esc`) and hover states (already in the component specs). Kids identity on desktop keeps the phone layout centred — it is designed for touch.

## 6. Offline & updates — the rules that prevent data loss

1. Content packs are **replaced whole**, never patched in place: download to temp → verify size + sha256 → check `schema_version` ≤ supported → move into place → update `InstalledPacks` → reopen.
2. If anything fails, keep the old pack. Never leave the app with no pack.
3. User data refers to content only by **stable global IDs**. A missing ID (removed from a pack) is shown as "غير متوفر" — never crash, never delete the user row.

## 7. Search
Trigram FTS5 over normalized Arabic (`tools/arabic_normalize.py` == `athar_core` `normalizeArabic`). Shared test vectors guarantee both implementations agree. Details in `docs/DATA_MODEL.md §Search`.

## 8. Future-proofing (designed for, not built)
- **More events:** one more JSON file + pack. No code change.
- **Lectures (YouTube):** a `lectures` table already exists in the content schema; catalog built in CI (ADR-0006).
- **English:** all UI copy in ARB files from day one; content gets `text_en` columns in a future schema version.
- **Assistant (RAG):** reads only installed packs; must cite `refs` for every sentence; separate ADR when started.
