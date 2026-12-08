#!/usr/bin/env python3
"""Validate every content file. Run in CI on every PR touching content/.
Exit code 1 on any error. Rules marked [CONTENT-POLICY] come from docs/PRODUCT.md and are non-negotiable."""
import json, re, sys, glob, os
try:
    import jsonschema
except ImportError:
    sys.exit("pip install jsonschema")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(ROOT, 'content/schema/event.schema.json'), encoding='utf-8') as _f:
    SCHEMA = json.load(_f)
# النبي / رسول الله in OUR wording must be followed by ﷺ (harakat allowed in between). Quotes from the book are exempt.
NO_SALAWAT = re.compile(r'(?:النبي|رسول الله)[ً-ْ]*(?!\s*ﷺ)(?=\s|$|[،.؛:!؟»)])')

def check(path):
    errs = []
    with open(path, encoding='utf-8') as f:
        d = json.load(f)
    v = jsonschema.Draft202012Validator(SCHEMA)
    for e in v.iter_errors(d):
        errs.append(f"schema: {'/'.join(map(str, e.path))}: {e.message}")
    if errs:
        return errs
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
        for ev in sc.get('events', []):
            if ev not in known: errs.append(f"scene {sc['id']}: unknown item {ev}")
        for lvl in ('young', 'kids', 'teen'):
            if lvl not in sc.get('text', {}): errs.append(f"scene {sc['id']}: missing text level {lvl}")
            elif NO_SALAWAT.search(sc['text'][lvl]): errs.append(f"scene {sc['id']}/{lvl}: missing ﷺ [CONTENT-POLICY]")
    for x in d.get('kids_rules', {}).get('exclude_items_for_kids', []):
        if x not in known: errs.append(f"kids_rules: unknown item {x}")
    pids = [p['id'] for p in d['people']] + [p['id'] for p in d['places']]
    if len(pids) != len(set(pids)): errs.append("duplicate person/place ids")
    if NO_SALAWAT.search(d['event']['summary']): errs.append("event summary: missing ﷺ [CONTENT-POLICY]")
    st = d.get('route', {}).get('stations', [])
    if st and [s['order'] for s in st] != list(range(1, len(st) + 1)):
        errs.append("route: station order must be 1..n without gaps")
    return errs

if __name__ == '__main__':
    files = sys.argv[1:] or sorted(glob.glob(os.path.join(ROOT, 'content/events/*/*.json')))
    bad = 0
    for f in files:
        e = check(f)
        print(('FAIL ' if e else 'ok   ') + os.path.relpath(f, ROOT))
        for x in e: print('   - ' + x)
        bad += bool(e)
    sys.exit(1 if bad else 0)
