# Content pipeline — from a page in the book to a child's screen

```mermaid
flowchart LR
  A[Author: research in the source<br/>edit content/events/x/sections/*.json] --> B[Pull request]
  B --> C{CI: validate_content.py<br/>+ pytest tools/tests}
  C -- fail --> A
  C -- pass --> D[CI attaches a dev pack<br/>+ review report]
  D --> E{Sharia reviewer<br/>CODEOWNERS on content/**}
  E -- changes requested --> A
  E -- approves: sets status approved<br/>+ reviewed_by --> F[Merge to main]
  F --> G[Maintainer tags content-vX.Y.Z]
  G --> H[CI: build release packs<br/>approved only + manifests + index.json]
  H --> I[GitHub Release assets]
  I --> J[App: bundled in next build<br/>or downloaded when online]
```

## Quote verification (automatic)
Every `quote` is checked against the **printed page** it cites. The text of the edition (Ibn Hishām, al-Saqqā,
al-Ḥalabī 1955 = Shamela 23833) comes from the OpenITI corpus, pinned to a commit and a sha256 in
`content/sources/sources.json`. It is fetched, never committed (`content/sources/_import/` is git-ignored until the
licence is confirmed, LEG-01):

```bash
python tools/source_text.py fetch
python tools/validate_content.py --require-sources
```

| Result | Meaning |
| --- | --- |
| on page | every fragment of the quote (split at «…») is on the cited page(s), in order, after Arabic normalisation |
| continues on next page | warning: add the next page to `refs` |
| not found | **error**: wrong page or altered quote; the validator names the page where it actually is, if any |
| poem verse not found | warning only: verses may have variant readings (`aqwal`) |

## Second edition (local witness)
An author who owns another edition can check every quote against it too. Registered in
`content/sources/sources.json` → `witnesses`: today the ʿAṣriyya edition (Beirut 2001, Qutb & Baltah, 4 vols).
Its text is the publisher's copyright: it is **never committed, never shipped and never used in CI**; each author
imports their own copy (the OCR text files, one per volume, pages separated by `PAGE_SEPARATOR`):

```bash
python tools/source_text.py import-witness asriyya "<folder with the 4 volume files>"
python tools/validate_content.py        # adds: asriyya edition (local witness): 36/37 quotes found
python tools/review_report.py           # each item shows «ط العصرية: ج2 ص117» or «ليس في ط العصرية»
```

The quote is looked up anywhere in the witness (its pages differ from al-Saqqa's). A miss is a **warning**, never an
error: the text is OCR and may misread (Qur'an in the Mushaf font usually does), or the edition has another reading,
which is worth the reviewer's look, for poems especially. A phrase found in several places is shown at the place
nearest the event's other quotes.

## Author's helper
Paste the quote as it is in the book; the helper finds the page, suggests the layer and drafts the item:

```bash
python tools/author.py find "لا تعجل لعل الله يجعل لك صاحبا"          # ج1 ص480  الطبقة المقترحة: قال ابن إسحاق
python tools/author.py add hijra exit "<quote>" --text "<our wording>"   # prints the draft item
python tools/author.py add hijra exit "<quote>" --text "…" --write       # appends it to sections/exit.json
python tools/author.py check hijra                                       # items whose layer differs from the marker
```

- **Page:** every place the quote is (after normalisation, «…» for elisions); two pages when it runs over. A quote
  found in several places needs `--page vol/page`.
- **Layer:** the last «قال ابن إسحاق:» / «قال ابن هشام:» before the quote (a marker followed by a colon or comma;
  an aside such as «فيما قال ابن هشام» does not count), or `poetry` when the quote is a verse or half a verse.
  `aqwal` is never guessed. On the Hijra it agrees with 32 of the 33 items written by hand; the remaining one is
  review question 9.
- **Item:** next free id in the section (never reuses one), refs with the Shamela link when the volume's existing
  links give one page offset, `people`/`places` named in the text (أبو/أبي/أبا, attached و ف ب ل ك; short
  ambiguous names such as «علي» are left to the author), `status: draft`. It warns when ﷺ is missing.

Everything is a suggestion to check against the page; the validator and the reviewer still decide.

## Review report (for the sharia reviewer)
Every CI run on a pull request writes a summary table on the run's page and attaches the **review-report** artifact
(kept 14 days): one HTML page per event, offline, RTL, light and dark. For each narration it shows our wording and
the quote on one side and, on the other, the printed text around the quote with the quote highlighted (whole page one
click away on Shamela), its layer, status and verdict. What the pull request added or edited is marked and listed at
the top, so the reviewer starts there. Poems show each verse half; the people/places table shows honorifics, status
and which items link to them.

```bash
python tools/review_report.py --base origin/main      # → build/review/<event>.html + summary.md
```

The excerpt is a window around the quote (300 characters each side), not the whole page, until the edition's
licence is confirmed (LEG-01).

## Status lifecycle
`draft` → `in_review` (PR open, reviewer assigned) → `approved` (reviewer only) or `rejected`. Editing an approved item's `text`, `quote`, `layer` or `refs` resets it to `in_review` — CI enforces this by comparing with `main` (task DEV-04).

## Who edits what
| Field | Author | Reviewer |
| --- | --- | --- |
| `text` (our wording), scene texts | ✓ | approves |
| `quote`, `refs`, `layer` | ✓ copied from the source page | verifies against the page |
| `status: approved`, `reviewed_by` | ✗ | ✓ |
| `kids_rules` | proposes | decides |

## Where things live (ADR-0010)
```
content/events/<id>/event.json            event, source, sections (order), route, scenes, poems, people, places, kids_rules
content/events/<id>/sections/<sid>.json   {"items": [...]} — the narrations of one section, in order, no "section" field
content/people/<slug>.json, content/places/<slug>.json   shared entities (ADR-0009)
```
To see the whole event as one document: `python tools/event_source.py content/events/hijra`.

## Adding a new event (no code change)
1. Copy `content/events/hijra/` to `content/events/<id>/`; keep the schema. A new section = a line in `event.json`'s
   `sections` + a file `sections/<sid>.json`.
2. Research in the source (Shamela edition 23833 for Ibn Hishām); every item: our wording + verbatim quote + vol/page + layer.
3. People and places: reuse the existing `content/people/*.json` / `content/places/*.json` by id, or add one file per new entity (ADR-0009); list each item's `people` / `places`.
4. Write the three kids levels for each scene; propose `kids_rules`.
5. Open the PR with the "محتوى جديد" template. CI validates; reviewer reviews.
6. Bundle the pack id in `apps/athar/assets/packs/` (task DEV-05 automates this from the release).

## Corrections from the public
Anyone can open an issue with the «تصحيح محتوى» template (item id, what is wrong, source + page). A maintainer turns it into a PR; the same review applies.

## Release versioning
Content packs: semver per pack. Patch = wording fixes; minor = new items; major = schema change or removal. App releases and content releases are independent.
