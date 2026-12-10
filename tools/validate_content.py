#!/usr/bin/env python3
"""Validate every content file. Run in CI on every PR touching content/.
Exit code 1 on any error. Rules marked [CONTENT-POLICY] come from docs/PRODUCT.md and are non-negotiable."""
import json, re, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import source_text  # noqa: E402
import entities as ents  # noqa: E402
import event_source
import media  # noqa: E402
try:
    import jsonschema
except ImportError:
    sys.exit("pip install jsonschema")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(ROOT, 'content/schema/event.schema.json'), encoding='utf-8') as _f:
    SCHEMA = json.load(_f)
# النبي / رسول الله in OUR wording must be followed by ﷺ (harakat allowed in between). Quotes from the book are exempt.
NO_SALAWAT = re.compile(r'(?:النبي|رسول الله)[ً-ْ]*(?!\s*ﷺ)(?=\s|$|[،.؛:!؟»)])')
# Places the app can paint for a scene until IMG-01 (apps/athar/lib/shared/scene_art.dart). Never a figure (rule 1).
ART_KINDS = {'door', 'cave', 'cave-bag', 'cave-light', 'coast', 'hooves', 'palm', 'arbour', 'kaaba', 'build', 'stone',
             'tents', 'cell', 'sea', 'hall', 'garden', 'roof', 'wells', 'trench', 'wind', 'ravine', 'sky', 'scroll', 'aqsa',
             'mountain', 'tree', 'fort', 'valley', 'plain'}
# Text that must never reach users: placeholders, unfinished work (checked over every string of an event).
PLACEHOLDER = re.compile(r'\b(?:TODO|TBD|FIXME|XXX|lorem|ipsum)\b|سيتم لاحق|نص تجريبي|نص مؤقت', re.IGNORECASE)


def _strings(o):
    if isinstance(o, str): yield o
    elif isinstance(o, dict):
        for v in o.values(): yield from _strings(v)
    elif isinstance(o, list):
        for v in o: yield from _strings(v)


def check_story_and_lessons(d, known):
    """Every event: a kids' story (>=4 scenes, a moral, >=3 quiz questions) and >=2 adult lessons, all tied to its items."""
    errs = []
    excluded = set(d.get('kids_rules', {}).get('exclude_items_for_kids', []))
    if len(d.get('scenes', [])) < 4: errs.append('kids story: needs at least 4 scenes (the order game needs 4)')
    ks = d.get('kids_story') or {}
    moral = ks.get('moral') or {}
    if not moral.get('text', '').strip(): errs.append('kids story: empty moral')
    quiz = ks.get('quiz', [])
    if len(quiz) < 3: errs.append('kids story: needs at least 3 quiz questions')
    for q in quiz:
        if len(q.get('choices', [])) < 2 or not 0 <= q.get('answer', -1) < len(q.get('choices', [])):
            errs.append(f"quiz {q.get('id')}: needs >=2 choices and a valid answer index")
        if len(set(q.get('choices', []))) != len(q.get('choices', [])): errs.append(f"quiz {q.get('id')}: duplicate choices")
        if not q.get('items'): errs.append(f"quiz {q.get('id')}: must cite the items it asks about")
        for x in q.get('items', []):
            if x not in known: errs.append(f"quiz {q.get('id')}: unknown item {x}")
            elif x in excluded: errs.append(f"quiz {q.get('id')}: item {x} is excluded for kids")
        for t in [q.get('question', ''), *q.get('choices', [])]:
            if NO_SALAWAT.search(t): errs.append(f"quiz {q.get('id')}: missing ﷺ [CONTENT-POLICY]")
    lessons = d.get('lessons', [])
    if len(lessons) < 2: errs.append('lessons: needs at least 2 adult lessons')
    for l in [*lessons, moral]:
        lid = l.get('id', 'moral')
        if not l.get('text', '').strip(): errs.append(f'{lid}: empty text')
        if NO_SALAWAT.search(l.get('text', '')): errs.append(f'{lid}: missing ﷺ [CONTENT-POLICY]')
        if not l.get('items'): errs.append(f'{lid}: must cite the items it is drawn from')
        for x in l.get('items', []):
            if x not in known: errs.append(f'{lid}: unknown item {x}')
        if l and l.get('status') not in ('draft', 'in_review', 'approved'): errs.append(f'{lid}: bad status')
    for t in _strings(d):
        if PLACEHOLDER.search(t): errs.append(f'placeholder or unfinished text: {t[:40]!r}')
    return errs

def check_quotes(d, pages_for):
    """[QUOTES] every item quote must be on its cited page; poem verses are checked too (warnings: variant readings).
    Returns (errors, warnings, counts). pages_for(book) -> {(vol, page): text} or None when the source is not fetched."""
    errs, warns, n = [], [], {'ok': 0, 'spills': 0, 'missing': 0, 'unchecked': 0}

    def cited(refs):
        by_book = {}
        for r in refs:
            by_book.setdefault(r['book'], []).append((r['vol'], r['page']))
        return by_book

    for it in d['items']:
        for book, pp in cited(it['refs']).items():
            pages = pages_for(book)
            if pages is None:
                n['unchecked'] += 1
                continue
            verdict, where = source_text.locate(it['quote'], pages, pp)
            n[verdict] += 1
            if verdict == 'spills':
                warns.append(f"item {it['id']}: quote continues on {where[0][0]}/{where[0][1]} — cite both pages")
            elif verdict == 'missing':
                hint = f" (found on {', '.join(f'{v}/{p}' for v, p in where)})" if where else ''
                errs.append(f"item {it['id']}: quote not found on {book} {', '.join(f'{v}/{p}' for v, p in pp)}{hint} [QUOTES]")
    for poem in d.get('poems', []):
        for book, pp in cited(poem['refs']).items():
            pages = pages_for(book)
            if pages is None:
                continue
            for i, v in enumerate(poem['verses'], 1):
                for half in ('sadr', 'ajuz'):
                    if source_text.locate(v[half], pages, pp)[0] == 'missing':
                        warns.append(f"{poem['id']} verse {i} {half}: not found verbatim on cited pages"
                                     + (' (marked aqwal)' if v.get('aqwal') else ''))
    return errs, warns, n


def check_witnesses(d, witness_pages):
    """[WITNESS] the same quotes in other editions the author keeps locally (sources.json "witnesses"). Warnings only:
    the witness is OCR and may misread, or the edition may have another reading. witness_pages: {edition: pages}
    for the witnesses this author imported. Returns (warnings, {edition: (found, checked)})."""
    warns, counts = [], {}
    books = {r['book'] for x in d['items'] + d.get('poems', []) for r in x['refs']}
    wit = source_text.witnesses()
    for ed, pages in witness_pages.items():
        if wit[ed]['id'] not in books:
            continue
        found = checked = 0
        for it in d['items']:
            if not any(r['book'] == wit[ed]['id'] for r in it['refs']):
                continue
            checked += 1
            if source_text.find_anywhere(it['quote'], pages):
                found += 1
            else:
                warns.append(f"item {it['id']}: quote not found in the {ed} edition (OCR misreading or another reading)")
        for poem in d.get('poems', []):
            for i, v in enumerate(poem['verses'], 1):
                for half in ('sadr', 'ajuz'):
                    if not source_text.find_anywhere(v[half], pages):
                        warns.append(f"{poem['id']} verse {i} {half}: not found in the {ed} edition")
        counts[ed] = (found, checked)
    return warns, counts


def check_lineage(entities, pages_for):
    """[QUOTES] a person's lineage is quoted verbatim from its cited page, like any item quote."""
    errs = []
    for eid, e in sorted(entities.items()):
        lin = e.get('lineage')
        if not lin: continue
        pages = pages_for(lin['ref']['book'])
        if pages is None: continue
        verdict, _ = source_text.locate(lin['quote'], pages, [(lin['ref']['vol'], lin['ref']['page'])])
        if verdict == 'missing':
            errs.append(f"{e['_file']}: lineage quote not found on {lin['ref']['vol']}/{lin['ref']['page']} [QUOTES]")
        if PLACEHOLDER.search(lin['quote'] + lin.get('note', '')):
            errs.append(f"{e['_file']}: placeholder text in lineage")
    return errs


def check_entity_refs(d, entities):
    """Event people/places resolve to shared entity files; item links stay inside the event's lists (ADR-0009)."""
    errs = []
    for kind in ('people', 'places'):
        for x in d[kind]:
            if x not in entities: errs.append(f"{kind}: unknown {x} (add content/{kind}/{x.split('.', 1)[1]}.json)")
        listed = set(d[kind])
        for it in d['items']:
            for x in it.get(kind, []):
                if x not in listed: errs.append(f"item {it['id']}: {x} is not in the event's {kind}")
    return errs


def check(path):
    return check_doc(path)[0]


def check_doc(path):
    """(errors, assembled document or None). path: an event folder (or a single assembled JSON file)."""
    d, where, errs = event_source.load(path)
    if errs or d is None:
        return errs, None
    v = jsonschema.Draft202012Validator(SCHEMA)
    for e in v.iter_errors(d):
        loc = list(e.path)
        if len(loc) >= 2 and loc[0] == 'items' and isinstance(loc[1], int) and loc[1] < len(where):
            it = d['items'][loc[1]]  # point at the file the author edits
            pre = f"{where[loc[1]]}: item {it.get('id') if isinstance(it, dict) else loc[1]}"
            errs.append(f"schema: {pre}: {'/'.join(map(str, loc[2:])) or '.'}: {e.message}")
        else:
            errs.append(f"schema: {'/'.join(map(str, loc))}: {e.message}")
    if errs:
        return errs, None
    ids = [i['id'] for i in d['items']]
    dup = {x for x in ids if ids.count(x) > 1}
    if dup: errs.append(f"duplicate item ids: {sorted(dup)}")
    sections = {s['id'] for s in d['sections']}
    for it in d['items']:
        if it['section'] not in sections: errs.append(f"item {it['id']}: unknown section {it['section']}")
        if it['status'] == 'approved' and not it.get('reviewed_by'):
            errs.append(f"item {it['id']}: approved without reviewed_by [CONTENT-POLICY]")
        if NO_SALAWAT.search(it['text']):
            errs.append(f"item {it['id']}: النبي/رسول الله without ﷺ in text [CONTENT-POLICY]")
    known = set(ids)
    for sc in d.get('scenes', []):
        if sc.get('art') not in ART_KINDS: errs.append(f"scene {sc['id']}: art must be one of {sorted(ART_KINDS)}")
        for ev in sc.get('events', []):
            if ev not in known: errs.append(f"scene {sc['id']}: unknown item {ev}")
        for lvl in ('young', 'kids', 'teen'):
            if lvl not in sc.get('text', {}): errs.append(f"scene {sc['id']}: missing text level {lvl}")
            elif NO_SALAWAT.search(sc['text'][lvl]): errs.append(f"scene {sc['id']}/{lvl}: missing ﷺ [CONTENT-POLICY]")
    errs += check_story_and_lessons(d, known)
    for x in d.get('kids_rules', {}).get('exclude_items_for_kids', []):
        if x not in known: errs.append(f"kids_rules: unknown item {x}")
    errs += check_entity_refs(d, ents.load()[0])
    if NO_SALAWAT.search(d['event']['summary']): errs.append("event summary: missing ﷺ [CONTENT-POLICY]")
    st = d.get('route', {}).get('stations', [])
    if st and [s['order'] for s in st] != list(range(1, len(st) + 1)):
        errs.append("route: station order must be 1..n without gaps")
    for s in st:
        has = s.get('coords') is not None
        if has and not s.get('coords_source'): errs.append(f"route station {s['order']}: coords without coords_source")
        if has == (s.get('coords_status', 'to_research') == 'to_research'):
            errs.append(f"route station {s['order']}: coords_status must be to_research exactly when coords is null")
    return errs, d

if __name__ == '__main__':
    args = sys.argv[1:]
    require = '--require-sources' in args
    files = [a for a in args if not a.startswith('--')] or event_source.event_dirs()
    cache = {}

    def pages_for(book):
        if book not in cache:
            cache[book] = source_text.load(book)
        return cache[book]

    witness_pages = {ed: p for ed in source_text.witnesses() if (p := source_text.load_witness(ed)) is not None}
    bad, keys = 0, {}
    entities, load_errs = ents.load()
    entity_errs = load_errs + ents.check(entities) + check_lineage(entities, pages_for)
    print(('FAIL ' if entity_errs else 'ok   ') + f"content/people + content/places ({len(entities)} entities)")
    for x in entity_errs: print('   - ' + x)
    bad += bool(entity_errs)
    for f in files:
        e, doc = check_doc(f)
        if not e:
            qe, qw, n = check_quotes(doc, pages_for)
            e += qe
            if n['unchecked'] and require:
                e.append(f"{n['unchecked']} quotes unchecked: source not fetched (python tools/source_text.py fetch)")
        print(('FAIL ' if e else 'ok   ') + os.path.relpath(f, ROOT))
        for x in e: print('   - ' + x)
        if not e:
            print(f"     quotes: {n['ok']} on page, {n['spills']} continue on next page, {n['missing']} not found"
                  + (f", {n['unchecked']} unchecked (source not fetched)" if n['unchecked'] else ''))
            for x in qw: print('   ~ ' + x)
            ww, wc = check_witnesses(doc, witness_pages)
            for ed, (found, checked) in wc.items():
                print(f"     {ed} edition (local witness): {found}/{checked} quotes found")
            for x in ww: print('   ~ ' + x)
        bad += bool(e)
        if doc is not None:
            keys.setdefault(doc['event'].get('sort_key'), []).append(doc['event']['id'])
    clash = {k: v for k, v in keys.items() if k is not None and len(v) > 1}
    for k, v in clash.items():
        print(f"FAIL events {', '.join(v)} share sort_key {k}: each event needs its own place in the Sira")
    unordered = keys.get(None, [])
    if len(files) > 1 and unordered:
        print(f"FAIL events without sort_key: {', '.join(unordered)} (needed once there is more than one event)")
    bad += bool(clash) + bool(len(files) > 1 and unordered)
    media_errs = media.check({ids for v in keys.values() for ids in v})
    print(('FAIL ' if media_errs else 'ok   ') + 'content/media/youtube + content/external (caches)')
    for x in media_errs: print('   - ' + x)
    bad += bool(media_errs)
    sys.exit(1 if bad else 0)
