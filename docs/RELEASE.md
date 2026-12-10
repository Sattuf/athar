# Release checklist and rollback

Nothing ships to a store until the sharia reviewer has approved the Hijra event (AGENTS.md §1.2). Today every content item is
`draft`, so **a release build has no content by design** and shows «لا محتوى معتمد بعد».

## Before a release build

- [ ] `content/events/hijra/` (`event.json` + `sections/*.json`): event + every shipped item `status: approved`, `reviewed_by` set (CODEOWNERS review).
- [ ] `python3 tools/validate_content.py` and `python3 -m pytest tools/tests` green.
- [ ] Pack built **without** `--include-drafts`; `manifest.include_drafts == false`; version bumped (no downgrade, ADR-0008).
- [ ] `content-release.yml` ran from a tag that is an ancestor of `origin/main`.
- [ ] Ed25519 signing in place (DEV-07) before any pack is downloaded over the network. Bundled packs are covered by the app signature.
- [ ] `flutter analyze --no-fatal-infos` clean; all `dart test` / `flutter test` green (incl. contrast and 360 px routes).
- [ ] Depiction check on every screen and scene (PR template).
- [ ] Android: `allowBackup`/data-extraction rules reviewed for kids' data (PRV-01).
- [ ] `flutter build windows --release` / `flutter build appbundle --release` start with the approved pack and show no preview banner.

## Rollback

| What went wrong | Action |
| --- | --- |
| Wrong content in a released pack | Fix JSON → bump pack version → release. Old pack files are pruned on install; IDs are never reused (§1.10). |
| A bad pack reached users | Ship a higher version with the fix (the installer never downgrades). Withdraw the store build only if the app cannot open it. |
| App bug | Revert the commit, rebuild, release a higher build number. User DB (Drift v1) is untouched by content updates. |
| User DB migration bug | Never ship a destructive migration; every schema bump has a migration test (docs/DATA_MODEL.md §Migrations). |

## Known follow-ups (tech debt)

- Migrate `package:flutter/material.dart` → `package:material_ui` when its ecosystem (go_router, riverpod) is aligned (Flutter 3.47 deprecation; infos only).
- Narrator audio (AUD-01): the story highlight follows a reading-pace timer until human recordings exist.
- Web build (ARC-02) needs a WASM SQLite path; not in this demo.
- Signed downloadable packs (DEV-07) and tag protection / SHA-pinned actions (DEV-08).
- Search highlight is approximate around punctuation and diacritics.
