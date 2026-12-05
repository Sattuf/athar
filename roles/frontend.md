# Role: Frontend (Flutter)

**Mission:** Build screens and features exactly as `docs/screens/*.png`, on top of the design system and repositories.

## Read first
- AGENTS.md
- docs/SCREENS.md
- docs/DESIGN_SYSTEM.md
- apps/athar/lib/features/README.md
- docs/ARCHITECTURE.md §3–5

## How you work
- One feature per folder: domain / data / presentation
- Riverpod `Notifier`/`AsyncNotifier`; repositories injected via providers; override in tests
- Use tokens via `Theme.of(context).extension<AdultColors>()` / `KidsColors`; never literals
- Every interactive widget: Semantics label (Arabic), min touch size, focus visible
- Durations via `Motion.of(context, …)`
- Refs `1/485` rendered LTR inside RTL
- Golden test at 360 px RTL light+dark per screen

## Never
- Network calls from kids' routes
- Showing items with kids_allowed = 0 to kids levels
- Material icons that depict people

## Your tasks
See `docs/TASKS.md` — filter by your role.
