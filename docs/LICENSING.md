# Licensing (to confirm before the repo goes public — task LEG-01)

The repo mixes things that need **different** licences. Proposed:

| What | Proposed licence | Why |
| --- | --- | --- |
| Code (`apps/`, `packages/`, `tools/`) | Apache-2.0 | permissive, patent grant, good for contributors |
| Our original content (wording, kids texts, scene notes) in `content/` | CC BY-SA 4.0 | others may reuse and must share alike |
| Classical texts quoted verbatim (Ibn Hishām, poetry) | public domain as texts | we cite the edition page; we do not copy the editors' footnotes or apparatus |
| Design files, tokens, icons | CC BY-SA 4.0 | |
| Generated images / recorded audio | per-asset `LICENSE.txt` | depends on the tool's terms or the artist's contract |
| Base map `apps/athar/assets/maps/hejaz.jpg` | public domain (Natural Earth I with Shaded Relief, Water, and Drainages, v2.0.0) | cropped from naturalearthdata.com; box and source in `hejaz.json` |
| Place and station coordinates | Wikidata (CC0) | each `coords_source` names the Wikidata item |
| Fonts | their own licences (OFL for Amiri, IBM Plex, Baloo) | Mushaf font: verify terms |
| Name «أثَر» and the logo | trademark-style use policy | forks must rename |

Add the licence texts with GitHub's "Add licence" button (Apache-2.0 as `LICENSE`, CC BY-SA 4.0 as `content/LICENSE`) so the full official texts are used verbatim.
