#!/usr/bin/env python3
"""Build a read-only SQLite content pack from an event folder content/events/<event>/ (event.json + sections/).
Usage: build_pack.py <event_dir> <out_dir> [--version 1.0.0] [--include-drafts]
Release builds MUST NOT use --include-drafts: only status=approved ships (docs/CONTENT_PIPELINE.md, ADR-0008).
A release build of an event whose own status is not approved writes NO pack (exit 0, prints 'skip')."""
import json, sqlite3, sys, os, re, hashlib, argparse, datetime
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arabic_normalize import normalize
import entities as ents
import event_source
import media
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCHEMA_VERSION = 2
PACK_ID = re.compile(r'^[a-z0-9-]+$')
SEMVER = re.compile(r'^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$')


class NotReleasable(Exception):
    """The event is not approved, so a release build must not produce a pack for it."""


def scene_image(event_id, n):
    """Fixed path of scene n's picture (1-based). The app shows the file once it exists; IMAGES_NEEDED.md lists them."""
    return f'assets/images/scenes/{event_id}-{n}.jpg'


def event_image(event_id):
    return f'assets/images/events/{event_id}.jpg'


def verse_id(poem_id, n):
    """Global id of verse n (1-based) of a poem, e.g. 'poem.umm-maabad.3'. Stable forever."""
    return f'{poem_id}.{n}'


def _coords(obj):
    """(lat, lng) from {'lat','lng'} or [lat, lng]; (None, None) when absent."""
    c = obj.get('coords')
    if isinstance(c, dict): return c.get('lat'), c.get('lng')
    if isinstance(c, (list, tuple)) and len(c) == 2: return c[0], c[1]
    return None, None


def build(src, out_dir, version, drafts, content_root=None):
    """content_root: folder holding people/ and places/ (default: the repo's content/)."""
    d, _, errs = event_source.load(src)
    if errs: raise ValueError('; '.join(errs))
    shared, load_errs = ents.load(content_root or ents.CONTENT)
    if load_errs: raise ValueError('; '.join(load_errs))
    missing = [x for x in d['people'] + d['places'] if x not in shared]
    if missing: raise ValueError(f'unknown people/places: {missing}')
    ev = d['event']; eid = ev['id']
    if not PACK_ID.match(eid): raise ValueError(f'event id {eid!r} must match {PACK_ID.pattern} (it becomes a file name)')
    if not SEMVER.match(version): raise ValueError(f'version {version!r} is not semver')
    if not drafts and ev['status'] != 'approved':
        raise NotReleasable(f"event {eid}: status is {ev['status']!r}, not 'approved' - no release pack")
    # ADR-0009: shared people/places carry their own review; an approved event cannot ship with unreviewed ones.
    unreviewed = [x for x in d['people'] + d['places'] if shared[x]['status'] != 'approved']
    if not drafts and unreviewed:
        raise NotReleasable(f"event {eid}: people/places not approved yet: {unreviewed} - no release pack")
    ok = (lambda s: True) if drafts else (lambda s: s == 'approved')
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, f'{eid}-{version}.db')
    if os.path.exists(path): os.remove(path)
    db = sqlite3.connect(path)
    with open(os.path.join(ROOT, 'content/db/content_schema.sql'), encoding='utf-8') as f:
        db.executescript(f.read())
    meta = {'pack_id': eid, 'pack_version': version, 'schema_version': str(SCHEMA_VERSION),
            'built_at': datetime.datetime.now(datetime.timezone.utc).isoformat(timespec='seconds'),
            'include_drafts': str(drafts).lower(), 'events': json.dumps([eid]),
            'videos_fetched': str(media.videos_fetched()).lower()}   # false: tools/youtube_search.py has not run with a key
    db.executemany('INSERT INTO meta VALUES (?,?)', meta.items())
    s = d['source']
    db.execute('INSERT INTO sources VALUES (?,?,?,?,?)', (s['id'], s['title'], s.get('edition'), s.get('editors'), None))
    # Event approval covers its metadata, summary and route (ADR-0008 §1); people/places have their own (ADR-0009).
    date = ev.get('date') or {}
    db.execute('INSERT INTO events VALUES (?,?,?,?,?,?,?,?)', (eid, ev['title'], ev['summary'], date.get('hijri'), date.get('gregorian'), date.get('refers_to'), ev.get('sort_key', 0), ev['status']))
    for r in ev.get('summary_refs', []):
        db.execute('INSERT INTO refs(owner_id,source_id,vol,page,url) VALUES (?,?,?,?,?)', (eid, r['book'], r['vol'], r['page'], r.get('url')))
    for n, sec in enumerate(d['sections']):
        db.execute('INSERT INTO sections VALUES (?,?,?,?)', (f"{eid}.{sec['id']}", eid, sec['title'], n))
    excluded = set(d.get('kids_rules', {}).get('exclude_items_for_kids', []))
    shipped = set()
    for n, it in enumerate(d['items']):
        if not ok(it['status']): continue
        gid = f"{eid}.{it['id']}"; shipped.add(it['id'])
        db.execute('INSERT INTO items VALUES (?,?,?,?,?,?,?,?,?)', (gid, eid, f"{eid}.{it['section']}", n, it['text'], it['quote'], it['layer'], int(it['id'] not in excluded), it['status']))
        for r in it['refs']:
            db.execute('INSERT INTO refs(owner_id,source_id,vol,page,url) VALUES (?,?,?,?,?)', (gid, r['book'], r['vol'], r['page'], r.get('url')))
        db.execute('INSERT INTO search VALUES (?,?,?)', (normalize(it['text'] + ' ' + it['quote']), 'item', gid))
    for p in (shared[x] for x in d['people']):
        db.execute('INSERT INTO people VALUES (?,?,?,?)', (p['id'], p['name'], p.get('honorific') if p.get('honorific') != 'to_review' else None, None))
        db.execute('INSERT INTO search VALUES (?,?,?)', (normalize(' '.join([p['name'], *p.get('aka', [])])), 'person', p['id']))
        if (lin := p.get('lineage')):
            r = lin['ref']
            db.execute('INSERT INTO person_lineage VALUES (?,?,?,?,?,?,?,?)', (p['id'], lin['kind'], lin['quote'], lin['layer'], r['book'], r['vol'], r['page'], lin.get('note')))
    for p in (shared[x] for x in d['places']):
        lat, lng = _coords(p)
        db.execute('INSERT INTO places(id,name,lat,lng,coords_status) VALUES (?,?,?,?,?)', (p['id'], p['name'], lat, lng, p.get('coords_status', 'to_research')))
        db.execute('INSERT INTO search VALUES (?,?,?)', (normalize(' '.join([p['name'], *p.get('aka', [])])), 'place', p['id']))
    for it in d['items']:   # CNT-03 links, only for shipped items
        if it['id'] not in shipped: continue
        for x in it.get('people', []): db.execute('INSERT INTO item_people VALUES (?,?)', (f"{eid}.{it['id']}", x))
        for x in it.get('places', []): db.execute('INSERT INTO item_places VALUES (?,?)', (f"{eid}.{it['id']}", x))
    for r in d.get('route', {}).get('refs', []):   # the route's citation, owner '<event>.route'
        db.execute('INSERT INTO refs(owner_id,source_id,vol,page,url) VALUES (?,?,?,?,?)', (f'{eid}.route', r['book'], r['vol'], r['page'], r.get('url')))
    for st in d.get('route', {}).get('stations', []):
        lat, lng = _coords(st)
        db.execute('INSERT INTO route_stations(event_id,ord,names,lat,lng,coords_status) VALUES (?,?,?,?,?,?)', (eid, st['order'], json.dumps(st['names'], ensure_ascii=False), lat, lng, st.get('coords_status', 'to_research')))
    for n, sc in enumerate(d.get('scenes', [])):
        if not all(x in shipped for x in sc['events']): continue   # a scene ships only when all its items are approved
        sid = f"{eid}.{sc['id']}"
        db.execute('INSERT INTO scenes VALUES (?,?,?,?,?,?,?,?)', (sid, eid, n, sc['title'], sc.get('draw'), scene_image(eid, n + 1), None, sc.get('art')))
        for lvl, t in sc['text'].items(): db.execute('INSERT INTO scene_texts VALUES (?,?,?)', (sid, lvl, t))
        for x in sc['events']: db.execute('INSERT INTO scene_items VALUES (?,?)', (sid, f"{eid}.{x}"))
    # Lessons, the moral and the quiz are our wording: each ships when approved itself AND all the items it cites ship.
    def lesson_ok(x): return ok(x.get('status', 'draft')) and all(i in shipped for i in x.get('items', []))
    story = d.get('kids_story') or {}
    rows = [('kids', 0, story['moral'])] if story.get('moral') else []
    rows += [('adult', n, l) for n, l in enumerate(d.get('lessons', []), start=1)]
    for audience, n, l in rows:
        if not lesson_ok(l): continue
        lid = f"{eid}.{l.get('id', 'moral')}"
        db.execute('INSERT INTO lessons VALUES (?,?,?,?,?,?)', (lid, eid, audience, n, l['text'], l.get('status', 'draft')))
        for x in l['items']: db.execute('INSERT INTO lesson_items VALUES (?,?)', (lid, f'{eid}.{x}'))
    for n, q in enumerate(story.get('quiz', [])):
        if not lesson_ok(q): continue
        qid = f"{eid}.{q['id']}"
        db.execute('INSERT INTO quiz VALUES (?,?,?,?,?,?,?)', (qid, eid, n, q['question'], json.dumps(q['choices'], ensure_ascii=False), q['answer'], q['status']))
        for x in q['items']: db.execute('INSERT INTO quiz_items VALUES (?,?)', (qid, f'{eid}.{x}'))
    for v in media.load_videos(eid):   # content/media/youtube/<event>.json, written by tools/youtube_search.py
        if not ok(v['status']): continue
        db.execute('INSERT INTO lectures VALUES (?,?,?,?,?,?,?,?,?,?,?,?)', (f"{eid}.yt.{v['id']}", eid, v['title'], v['channel'], 'youtube', v['id'],
                   v.get('duration_s'), None, v['status'], v['audience'], v.get('thumbnail'), v.get('views')))
    for x in media.load_links(eid):    # content/external/<event>.json, written by tools/fetch_external.py
        if not ok(x['status']): continue
        db.execute('INSERT INTO links VALUES (?,?,?,?,?,?,?,?,?,?)', (f"{eid}.link.{x['id']}", eid, x['kind'], x['title'], x['publisher'], x['url'],
                   x.get('summary'), x.get('licence'), x.get('fetched_at'), x['status']))
    for po in d.get('poems', []):
        if not ok(po['status']): continue
        db.execute('INSERT INTO poems VALUES (?,?,?,?,?,?)', (po['id'], eid, po['title'], po.get('audience', 'adult'), po.get('note'), po['status']))
        for n, v in enumerate(po['verses'], start=1):
            db.execute('INSERT INTO verses VALUES (?,?,?,?,?,?)', (po['id'], n, v['sadr'], v['ajuz'], int(v.get('aqwal', False)), None))
            db.execute('INSERT INTO search VALUES (?,?,?)', (normalize(v['sadr'] + ' ' + v['ajuz']), 'verse', verse_id(po['id'], n)))
        for r in po.get('refs', []):
            db.execute('INSERT INTO refs(owner_id,source_id,vol,page,url) VALUES (?,?,?,?,?)', (po['id'], r['book'], r['vol'], r['page'], r.get('url')))
    db.commit(); db.execute('VACUUM'); db.close()
    with open(path, 'rb') as f:
        sha = hashlib.sha256(f.read()).hexdigest()
    manifest = {'pack_id': eid, 'version': version, 'schema_version': SCHEMA_VERSION, 'file': os.path.basename(path),
                'sha256': sha, 'bytes': os.path.getsize(path), 'include_drafts': drafts, 'events': [eid]}
    with open(os.path.join(out_dir, f'{eid}.manifest.json'), 'w', encoding='utf-8') as f:
        json.dump(manifest, f, indent=1)
    return path, manifest


if __name__ == '__main__':
    a = argparse.ArgumentParser(); a.add_argument('src'); a.add_argument('out'); a.add_argument('--version', default='0.0.0-dev'); a.add_argument('--include-drafts', action='store_true')
    x = a.parse_args()
    try:
        p, m = build(x.src, x.out, x.version, x.include_drafts)
    except NotReleasable as e:
        print(f'skip: {e}'); sys.exit(0)
    print(json.dumps(m, indent=1))
