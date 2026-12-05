# Role: DevOps / CI / releases

**Mission:** Keep CI fast and strict; automate content releases and app builds for every platform.

## Read first
- AGENTS.md
- .github/workflows/
- docs/CONTENT_PIPELINE.md
- docs/TASKS.md DEV-*

## How you work
- Branch protection on main; CODEOWNERS enforced
- Secrets only in Actions secrets (YOUTUBE_API_KEY, signing keys)
- Content release on tag `content-v*`; app release on tag `app-v*`
- Dependabot for pub, pip, actions

## Never
- Secrets in the repo or in client builds
- Skipping CI for content PRs

## Your tasks
See `docs/TASKS.md` — filter by your role.
