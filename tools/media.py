"""Caches that sit beside the book's content: YouTube search results and external reading.
Both are written by maintainer tools (youtube_search.py, fetch_external.py), committed as JSON, reviewed like any
content (every entry has a status) and bundled into packs by build_pack.py. The app itself never calls these services."""
import json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
YOUTUBE_DIR = os.path.join(ROOT, 'content', 'media', 'youtube')
EXTERNAL_DIR = os.path.join(ROOT, 'content', 'external')
STATUSES = ('draft', 'in_review', 'approved', 'rejected')


def _read(path):
    if not os.path.exists(path): return None
    with open(path, encoding='utf-8') as f:
        return json.load(f)


def write_json(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(json.dumps(data, ensure_ascii=False, indent=1) + '\n')


def videos_fetched(folder=None):
    """True once tools/youtube_search.py has run with a key (content/media/youtube/_status.json)."""
    return bool((_read(os.path.join(folder or YOUTUBE_DIR, '_status.json')) or {}).get('key_present'))


def load_videos(event_id, folder=None):
    d = _read(os.path.join(folder or YOUTUBE_DIR, f'{event_id}.json'))
    return (d or {}).get('videos', [])


def load_links(event_id, folder=None):
    d = _read(os.path.join(folder or EXTERNAL_DIR, f'{event_id}.json'))
    return (d or {}).get('links', [])


def merge_status(old, new, key='id'):
    """Keep a reviewer's decision when a list is fetched again: entries already reviewed keep their status."""
    seen = {x[key]: x for x in old}
    out = []
    for x in new:
        prev = seen.get(x[key])
        out.append({**x, 'status': prev['status']} if prev else x)
    # an approved or rejected entry the search no longer returns is kept, so a decision is never lost
    out += [x for x in old if x[key] not in {y[key] for y in new} and x['status'] in ('approved', 'rejected')]
    return out


def check(event_ids):
    """Errors in the caches: unknown event files, bad statuses, missing fields."""
    errs = []
    for folder, key, fields in ((YOUTUBE_DIR, 'videos', ('id', 'title', 'channel', 'audience', 'status')),
                                (EXTERNAL_DIR, 'links', ('id', 'kind', 'title', 'publisher', 'url', 'status'))):
        if not os.path.isdir(folder): continue
        for name in sorted(os.listdir(folder)):
            if not name.endswith('.json') or name.startswith('_'): continue
            eid = name[:-5]
            if eid not in event_ids: errs.append(f'{folder}: {name} names no event'); continue
            for x in (_read(os.path.join(folder, name)) or {}).get(key, []):
                miss = [f for f in fields if not x.get(f)]
                if miss: errs.append(f'{name}: {x.get("id")} missing {miss}')
                if x.get('status') not in STATUSES: errs.append(f'{name}: {x.get("id")} bad status {x.get("status")!r}')
                if key == 'videos' and x.get('audience') not in ('adult', 'kids'): errs.append(f'{name}: {x.get("id")} bad audience')
                if key == 'links' and not str(x.get('url', '')).startswith('https://'): errs.append(f'{name}: {x.get("id")} url must be https')
    return errs
