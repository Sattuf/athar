#!/usr/bin/env python3
"""Build a read-only SQLite content pack from content/events/<event>/<event>.json.
Usage: build_pack.py <event_json> <out_dir> [--version 1.0.0] [--include-drafts]
Release builds MUST NOT use --include-drafts: only status=approved ships (docs/CONTENT_PIPELINE.md)."""
import json, sqlite3, sys, os, hashlib, argparse, datetime
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arabic_normalize import normalize
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCHEMA_VERSION = 1

def build(src, out_dir, version, drafts):
    d = json.load(open(src, encoding='utf-8'))
    ev = d['event']; eid = ev['id']
    ok = (lambda s: True) if drafts else (lambda s: s == 'approved')
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, f'{eid}-{version}.db')
    if os.path.exists(path): os.remove(path)
    db = sqlite3.connect(path)
    db.executescript(open(os.path.join(ROOT, 'content/db/content_schema.sql')).read())
    meta = {'pack_id': eid, 'pack_version': version, 'schema_version': str(SCHEMA_VERSION),
            'built_at': datetime.datetime.now(datetime.timezone.utc).isoformat(timespec='seconds'), 'include_drafts': str(drafts).lower()}
    db.executemany('INSERT INTO meta VALUES (?,?)', meta.items())
    s = d['source']
    db.execute('INSERT INTO sources VALUES (?,?,?,?,?)', (s['id'], s['title'], s.get('edition'), s.get('editors'), None))
    db.execute('INSERT INTO events VALUES (?,?,?,?,?,?,?,?)', (eid, ev['title'], ev['summary'], ev['date'].get('hijri'), ev['date'].get('gregorian'), ev['date'].get('refers_to'), 0, ev['status']))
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
    for p in d['people']:
        db.execute('INSERT INTO people VALUES (?,?,?,?)', (p['id'], p['name'], p.get('honorific') if p.get('honorific') != 'to_review' else None, None))
        db.execute('INSERT INTO search VALUES (?,?,?)', (normalize(p['name']), 'person', p['id']))
    for p in d['places']:
        db.execute('INSERT INTO places(id,name) VALUES (?,?)', (p['id'], p['name']))
        db.execute('INSERT INTO search VALUES (?,?,?)', (normalize(p['name']), 'place', p['id']))
    for st in d.get('route', {}).get('stations', []):
        db.execute('INSERT INTO route_stations(event_id,ord,names,coords_status) VALUES (?,?,?,?)', (eid, st['order'], json.dumps(st['names'], ensure_ascii=False), st.get('coords_status', 'to_research')))
    for n, sc in enumerate(d.get('scenes', [])):
        if not all(x in shipped for x in sc['events']): continue   # a scene ships only when all its items are approved
        sid = f"{eid}.{sc['id']}"
        db.execute('INSERT INTO scenes VALUES (?,?,?,?,?,?,?)', (sid, eid, n, sc['title'], sc.get('draw'), None, None))
        for lvl, t in sc['text'].items(): db.execute('INSERT INTO scene_texts VALUES (?,?,?)', (sid, lvl, t))
        for x in sc['events']: db.execute('INSERT INTO scene_items VALUES (?,?)', (sid, f"{eid}.{x}"))
    for po in d.get('poems', []):
        if not ok(po['status']): continue
        db.execute('INSERT INTO poems VALUES (?,?,?,?,?,?)', (po['id'], eid, po['title'], po.get('audience', 'adult'), po.get('note'), po['status']))
        for n, v in enumerate(po['verses']):
            db.execute('INSERT INTO verses VALUES (?,?,?,?,?,?)', (po['id'], n + 1, v['sadr'], v['ajuz'], int(v.get('aqwal', False)), None))
            db.execute('INSERT INTO search VALUES (?,?,?)', (normalize(v['sadr'] + ' ' + v['ajuz']), 'verse', po['id']))
        for r in po.get('refs', []):
            db.execute('INSERT INTO refs(owner_id,source_id,vol,page,url) VALUES (?,?,?,?,?)', (po['id'], r['book'], r['vol'], r['page'], r.get('url')))
    db.commit(); db.execute('VACUUM'); db.close()
    sha = hashlib.sha256(open(path, 'rb').read()).hexdigest()
    manifest = {'pack_id': eid, 'version': version, 'schema_version': SCHEMA_VERSION, 'file': os.path.basename(path), 'sha256': sha, 'bytes': os.path.getsize(path), 'include_drafts': drafts}
    json.dump(manifest, open(os.path.join(out_dir, f'{eid}.manifest.json'), 'w'), indent=1)
    return path, manifest

if __name__ == '__main__':
    a = argparse.ArgumentParser(); a.add_argument('src'); a.add_argument('out'); a.add_argument('--version', default='0.0.0-dev'); a.add_argument('--include-drafts', action='store_true')
    x = a.parse_args(); p, m = build(x.src, x.out, x.version, x.include_drafts); print(json.dumps(m, indent=1))
