# ADR-0001: Clean Architecture, feature-first

Status: Accepted · 2026-12

## Context
The app will grow from one event to the whole Sīra plus lectures and poems, maintained by many contributors and AI agents. We need boundaries that let content, storage and UI change independently, and a structure a newcomer can navigate.

## Decision
- Feature-first folders; inside each: `domain/`, `data/`, `presentation/`. Dependencies point inward.
- Shared code lives in packages (`athar_core`, `athar_content`, `athar_user_data`, `athar_design_system`), never in another feature.
- **Pragmatic Clean Architecture:** use cases only where there is logic; no pass-through layers, no generic base classes; errors as `Result`.

## Consequences
+ Content source (packs today, maybe a server later) is swappable behind `ContentRepository`.
+ Features are testable with fake repositories.
− More files than a flat app. Accepted: the project is long-lived and open source.
− Risk of over-engineering; reviewers reject pass-through use cases.
