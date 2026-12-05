# Content pipeline — from a page in the book to a child's screen

```mermaid
flowchart LR
  A[Author: research in the source<br/>edit content/events/x/x.json] --> B[Pull request]
  B --> C{CI: validate_content.py<br/>+ pytest tools/tests}
  C -- fail --> A
  C -- pass --> D[CI attaches a dev pack<br/>+ preview]
  D --> E{Sharia reviewer<br/>CODEOWNERS on content/**}
  E -- changes requested --> A
  E -- approves: sets status approved<br/>+ reviewed_by --> F[Merge to main]
  F --> G[Maintainer tags content-vX.Y.Z]
  G --> H[CI: build release packs<br/>approved only + manifests + index.json]
  H --> I[GitHub Release assets]
  I --> J[App: bundled in next build<br/>or downloaded when online]
```

## Status lifecycle
`draft` → `in_review` (PR open, reviewer assigned) → `approved` (reviewer only) or `rejected`. Editing an approved item's `text`, `quote`, `layer` or `refs` resets it to `in_review` — CI enforces this by comparing with `main` (task DEV-04).

## Who edits what
| Field | Author | Reviewer |
| --- | --- | --- |
| `text` (our wording), scene texts | ✓ | approves |
| `quote`, `refs`, `layer` | ✓ copied from the source page | verifies against the page |
| `status: approved`, `reviewed_by` | ✗ | ✓ |
| `kids_rules` | proposes | decides |

## Adding a new event (no code change)
1. Copy `content/events/hijra/` to `content/events/<id>/`; keep the schema.
2. Research in the source (Shamela edition 23833 for Ibn Hishām); every item: our wording + verbatim quote + vol/page + layer.
3. Write the three kids levels for each scene; propose `kids_rules`.
4. Open the PR with the "محتوى جديد" template. CI validates; reviewer reviews.
5. Bundle the pack id in `apps/athar/assets/packs/` (task DEV-05 automates this from the release).

## Corrections from the public
Anyone can open an issue with the «تصحيح محتوى» template (item id, what is wrong, source + page). A maintainer turns it into a PR; the same review applies.

## Release versioning
Content packs: semver per pack. Patch = wording fixes; minor = new items; major = schema change or removal. App releases and content releases are independent.
