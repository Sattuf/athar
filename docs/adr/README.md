# Architecture Decision Records

One file per decision. To change a decision, add a new ADR that supersedes the old one — never edit an accepted ADR's decision.

- [0001 — Clean Architecture, feature-first](0001-clean-architecture-feature-first.md)
- [0002 — Offline-first, content as versioned read-only SQLite packs](0002-offline-first-content-packs.md)
- [0003 — GitHub is the content CMS and the review workflow](0003-github-as-content-cms.md)
- [0004 — Two databases: read-only content (sqlite3) and user data (Drift)](0004-storage-sqlite-drift.md)
- [0005 — Riverpod for state/DI, go_router for navigation](0005-riverpod-go-router.md)
- [0006 — Lectures from YouTube: catalog in CI, playback via the official player](0006-youtube-lectures.md)
- [0007 — No accounts, no analytics in phase 1](0007-no-accounts-privacy.md)
- [0008 — Pack integrity, release gate and on-device install](0008-pack-integrity-and-install.md) (extends 0002)
- [0009 — People and places are shared entities with their own review](0009-shared-people-and-places.md) (extends 0003, 0008)
- [0010 — An event is a folder: one file per section](0010-event-folder-one-file-per-section.md) (extends 0003, 0009)
