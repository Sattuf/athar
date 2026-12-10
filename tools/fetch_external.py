#!/usr/bin/env python3
"""Fetch further reading for every event and cache it in content/external/<event>.json (drafts until reviewed):
  - the event's opening page in al-Saqqa's Ibn Hisham on Shamela (kind 'book', taken from the event's own refs), and
  - an Arabic Wikipedia article summary (kind 'article', CC BY-SA 4.0) from content/external/_sources.json.
Usage: python tools/fetch_external.py [--event badr] [--offline]
--offline writes only the book links (no network). The app shows these to adults only, marked as outside the book,
and never fetches anything itself."""
import argparse, datetime, json, os, sys, time, urllib.error, urllib.parse, urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import event_source, media

SOURCES = os.path.join(media.EXTERNAL_DIR, '_sources.json')
SUMMARY = 'https://ar.wikipedia.org/api/rest_v1/page/summary/'


PAUSE_S = 2.0   # be gentle with Wikimedia: one request every two seconds, and wait when told to (HTTP 429)


def http_get(url, tries=4):
    for n in range(tries):
        time.sleep(PAUSE_S)
        req = urllib.request.Request(url, headers={'User-Agent': 'athar-content-tools/1.0 (offline Sira app; maintainer script)', 'Accept': 'application/json'})
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.loads(r.read().decode('utf-8'))
        except urllib.error.HTTPError as e:
            if e.code != 429 or n == tries - 1: raise
            time.sleep(float(e.headers.get('Retry-After') or 0) or 10 * (n + 1))


def wikipedia(titles, get=http_get):
    """First candidate title that resolves to a normal article → link dict; None if none does."""
    for t in titles:
        try:
            d = get(SUMMARY + urllib.parse.quote(t.replace(' ', '_')))
        except (urllib.error.HTTPError, urllib.error.URLError, TimeoutError, ValueError):
            continue
        if d.get('type') != 'standard' or not d.get('extract'): continue
        url = (d.get('content_urls') or {}).get('desktop', {}).get('page')
        if not url: continue
        return {'id': 'wikipedia', 'kind': 'article', 'title': d.get('title', t), 'publisher': 'ويكيبيديا العربية', 'url': url,
                'summary': d['extract'].strip(), 'licence': 'CC BY-SA 4.0'}
    return None


def book_link(d):
    """The event's first cited page with a Shamela URL, as a 'book' link."""
    refs = d['event'].get('summary_refs', []) + [r for it in d['items'] for r in it['refs']]
    if not refs: return None
    r = next((x for x in refs if x.get('url')), refs[0])
    url = r.get('url') or f"https://shamela.ws/book/{d['source'].get('shamela_book', 23833)}"   # no page link known: the book itself
    return {'id': 'book', 'kind': 'book', 'title': f"{d['source']['title']} — الجزء {r['vol']}، ص {r['page']}",
            'publisher': 'المكتبة الشاملة', 'url': url, 'summary': None, 'licence': None}


def run(event_ids=None, offline=False, get=http_get, out_dir=None, now=None):
    out_dir = out_dir or media.EXTERNAL_DIR
    cands = json.load(open(SOURCES, encoding='utf-8'))['wikipedia']
    stamp = (now or datetime.datetime.now(datetime.timezone.utc)).isoformat(timespec='seconds')
    result = {}
    for folder in event_source.event_dirs():
        d = event_source.load(folder)[0]
        eid = d['event']['id']
        if event_ids and eid not in event_ids: continue
        links = [x for x in [book_link(d), None if offline else wikipedia(cands.get(eid, []), get)] if x]
        old = media.load_links(eid, out_dir)
        if offline:   # keep what was fetched before
            links += [x for x in old if x['id'] not in {y['id'] for y in links}]
        links = [x | {'fetched_at': stamp, 'status': 'draft'} for x in links]
        merged = media.merge_status(old, links)
        media.write_json(os.path.join(out_dir, f'{eid}.json'), {'event': eid, 'links': merged})
        result[eid] = merged
        print(f"{eid}: {', '.join(x['kind'] for x in merged) or 'nothing'}")
    return result


if __name__ == '__main__':
    a = argparse.ArgumentParser(); a.add_argument('--event', action='append'); a.add_argument('--offline', action='store_true')
    x = a.parse_args()
    run(x.event, x.offline)
