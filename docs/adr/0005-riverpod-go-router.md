# ADR-0005: Riverpod for state/DI, go_router for navigation

Status: Accepted · 2026-12

## Context
We need compile-safe DI that doubles as the composition root, testable state, and URL-based routing that works on web and desktop.

## Decision
Riverpod 2 (`Notifier`/`AsyncNotifier`); providers override repositories in tests. go_router with routes listed in `docs/SCREENS.md`.

## Consequences
+ Same patterns across features; easy fakes.
− Contributors must learn Riverpod; `roles/frontend.md` has the house patterns.
