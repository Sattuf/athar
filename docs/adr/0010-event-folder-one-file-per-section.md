# ADR-0010 — An event is a folder: one file per section

- Status: accepted
- Date: 2026-12-09
- Extends: ADR-0003 (GitHub is the CMS), ADR-0009

## Context
`content/events/hijra/hijra.json` held everything about the event in one 2,300-line file: the event, sections,
37 items, route, scenes, poems, people and places lists, kids rules. The next events will have hundreds of items.
One file means every pull request touches the same file (merge conflicts between authors), diffs are hard to
review, and the sharia reviewer cannot see at a glance which part of the story a change is about.

## Decision
An event is a folder:

```
content/events/<id>/event.json            everything except the items; sections (and their order) live here
content/events/<id>/sections/<sid>.json   {"items": [...]}: the items of one section, in order
```

- The section file name is the section id; items in it carry no `section` field (one place says it).
- `tools/event_source.py` assembles the folder into **one document of exactly the old shape**, so the schema
  (`event.schema.json`), the validator, the pack builder and the review report check and build the same thing.
  Items come out in the order of `event.json`'s sections.
- Missing section files, files for unknown sections, `items` in `event.json` and a `section` field inside a section
  file are errors naming the file. Schema errors on an item name its section file.
- A single assembled JSON file is still accepted by the tools (tests, and comparing with a revision written before
  the split).
- IDs are unchanged (AGENTS.md rule 10); the migration moved text only. The dev pack built before and after the split
  is identical row for row (only `built_at` differs).

## Consequences
- Two authors can work on two sections without conflicts; a PR's file list says which sections it touches.
- Route, scenes and poems stay in `event.json` for now; they are small. They can move to their own files later the
  same way, without changing the assembled shape.
- The app is not affected: it only reads packs.
