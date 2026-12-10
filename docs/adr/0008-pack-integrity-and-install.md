# ADR-0008: Pack integrity, release gate and on-device install

Status: Accepted · 2026-12 · Extends ADR-0002 (does not supersede it)

## Context
ADR-0002 says packs are "verified by sha256, swapped atomically". A review of the code before DB-03/DB-07 found that this is not enough:

- **sha256 proves integrity, not origin.** The hash comes from the same GitHub Release as the file. Anyone who can push a `content-v*` tag (or a leaked token with `contents: write`) can publish a pack that children will read, and it will pass verification.
- **Downgrade.** Nothing stops an older, valid pack (one with a since-corrected error) from being installed over a newer one.
- **Untrusted fields.** `manifest.file` is used as a file name (path traversal: `../`), `bytes` is not capped (disk fill), and nothing checks that the pack's own `meta` matches the manifest that described it.
- **Release gate leaks.** `build_pack.py` shipped the event row, people, places and route regardless of the event's `status`. With every item in `draft`, a release pack still contained the unreviewed summary.
- **Atomic swap on Windows.** A file that is open cannot be replaced; renaming over it fails.
- **Pack ≠ event.** The repository assumed `pack_id == event_id`, which breaks for lecture packs or packs with several events.

## Decision

### 1. Release gate (builder, enforced now)
- A release build (no `--include-drafts`) ships an event **only if `event.status == approved`**. Event approval is the reviewer's approval of the event's metadata, summary, people, places and route as a whole. Otherwise the builder writes **no pack** and says why.
- Items, poems and scenes keep their own per-row gate (approved only; a scene only when all its items ship).
- The pack records the events it contains in `meta.events` (JSON array) and the manifest lists them in `events`. Readers map event → pack from the pack's own `events` table, never from the pack id.
- `content-release` fails when there is nothing to release, and runs only for a tag whose commit is on `main`.

### 2. Signing (DEV-07)
- CI signs `index.json` with **Ed25519** (key in GitHub Actions secrets, environment `content-release` with required reviewers). `index.json` lists every pack's `pack_id`, `version`, `schema_version`, `file`, `sha256`, `bytes`, `events`.
- The **public key is compiled into the app**. The app verifies the signature on `index.json` before reading any field of it; then size + sha256 of each pack against the signed entry.
- Key rotation: the app carries a list of accepted public keys; a new key ships in an app release before it signs anything.

### 3. Install and update (DB-03, DB-07)
Packs live in `<app-support>/packs/<pack_id>/<pack_id>-<version>.db`. **File names are built by the app** from validated `pack_id` (`^[a-z0-9-]+$`) and `version` (semver); `manifest.file` is never used as a path.

```
download → temp/ (stream, abort past signed `bytes`, hard cap 50 MB)
  → verify signature (index) + size + sha256
  → reject if schema_version > supported, or version <= installed (no downgrade), or include_drafts
  → open read-only, PRAGMA trusted_schema=OFF, PRAGMA quick_check == ok
  → meta.pack_id / schema_version / include_drafts must equal the signed entry
  → move to packs/<id>/<id>-<version>.db (new name: no overwrite of an open file)
  → in ONE user-DB transaction: update installed_packs(version, file, sha256, verified=1)
  → reopen repository; delete the previous file on next start (it may still be open now)
any failure → delete temp, keep the installed pack, report a Failure (never throw)
```

Bundled packs (first run) follow the same path minus the download, with the signature checked against the bundled `index.json`.

### 4. CI hardening (DEV-08)
- Tag protection for `content-v*` (maintainers only).
- Third-party actions pinned to commit SHAs (Dependabot keeps them current).
- `content-release` runs `pytest tools/tests` before building.

## Consequences
+ A stolen tag-push right alone cannot reach children's screens; a stolen signing key needs the protected environment too.
+ No downgrade, no path traversal, no partially written pack, works on Windows.
+ Events, lecture collections and multi-event packs share one install path.
− One more secret to guard and rotate; the public-key list must be maintained in the app.
− Old pack files linger until the next start (bounded: one previous version per pack).

## Not decided here
- **Web.** `dart:io` files and `sqlite3.open(path)` do not exist on the web; Drift needs its WASM executor. Either sqlite3 WASM + OPFS, or drop web from phase 1. Needs its own ADR before ARC-01 claims web works.
- **Android auto-backup** of the user DB (children's data to the cloud). Needs a privacy decision under ADR-0007.
