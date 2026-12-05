# ADR-0003: GitHub is the content CMS and the review workflow

Status: Accepted · 2026-12

## Context
Phase 1 has no accounts and no server. Content needs authorship, review by a sharia reviewer, history, and public transparency.

## Decision
- Content lives as JSON in `content/`. Changes arrive as pull requests.
- CI runs `validate_content.py`. `CODEOWNERS` requires the sharia-review team on `content/**`.
- The reviewer sets `status: approved` + `reviewed_by` in the same PR. Tag `content-vX.Y.Z` → CI builds packs and a release.
- A simple web review UI can come later; it would still write to the same JSON via PRs.

## Consequences
+ Zero hosting cost; full audit trail; anyone can propose a correction (issue template "تصحيح محتوى").
− Reviewers must use GitHub. Mitigation: a short guide in `roles/sharia-reviewer.md`; reviewers can comment on rendered previews attached by CI.
