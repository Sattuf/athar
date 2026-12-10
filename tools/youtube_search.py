#!/usr/bin/env python3
"""Find YouTube videos for every event, in two tracks (adults: lessons and lectures; kids: stories, safeSearch=strict),
rank them and cache id/title/channel/thumbnail/duration/views in content/media/youtube/<event>.json as drafts.

Usage: python tools/youtube_search.py [--event badr] [--dry-run]
The key comes from the environment variable YOUTUBE_API_KEY or from a .env file at the repository root (never committed;
see .env.example). Without a key the tool writes nothing, says so, and exits 0: the app then shows that the videos
need the key. Videos are never downloaded: the app plays them in YouTube's embedded player (AGENTS.md §5)."""
import argparse, datetime, json, math, os, re, sys, urllib.parse, urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import event_source, media

API = 'https://www.googleapis.com/youtube/v3'
CONFIG = os.path.join(media.ROOT, 'content', 'media', 'youtube_config.json')
ARABIC = re.compile(r'[؀-ۿ]')
ISO_DURATION = re.compile(r'^P(?:(\d+)D)?T?(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$')


def api_key(env=None, dotenv_path=None):
    """YOUTUBE_API_KEY from the environment, else from .env; None when absent or empty."""
    env = os.environ if env is None else env
    if env.get('YOUTUBE_API_KEY', '').strip(): return env['YOUTUBE_API_KEY'].strip()
    path = dotenv_path or os.path.join(media.ROOT, '.env')
    if os.path.exists(path):
        with open(path, encoding='utf-8') as f:
            for line in f:
                k, _, v = line.strip().partition('=')
                if k.strip() == 'YOUTUBE_API_KEY' and v.strip().strip('"\''): return v.strip().strip('"\'')
    return None


def duration_s(iso):
    m = ISO_DURATION.match(iso or '')
    if not m: return None
    d, h, mi, s = (int(x or 0) for x in m.groups())
    return ((d * 24 + h) * 60 + mi) * 60 + s


def http_get(url):
    req = urllib.request.Request(url, headers={'User-Agent': 'athar-content-tools'})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode('utf-8'))


def search(key, query, safe, cfg, get=http_get):
    """search.list → ids, then videos.list for duration, views and language. Returns raw candidate dicts."""
    q = {'part': 'snippet', 'type': 'video', 'q': query, 'maxResults': cfg['max_results_per_query'], 'relevanceLanguage': 'ar',
         'regionCode': cfg.get('region_code', 'SA'), 'safeSearch': safe, 'videoEmbeddable': 'true', 'key': key}
    ids = [x['id']['videoId'] for x in get(f'{API}/search?{urllib.parse.urlencode(q)}').get('items', []) if x.get('id', {}).get('videoId')]
    if not ids: return []
    v = {'part': 'snippet,contentDetails,statistics', 'id': ','.join(ids), 'key': key}
    out = []
    for x in get(f'{API}/videos?{urllib.parse.urlencode(v)}').get('items', []):
        sn, cd, st = x.get('snippet', {}), x.get('contentDetails', {}), x.get('statistics', {})
        thumbs = sn.get('thumbnails', {})
        out.append({'id': x['id'], 'title': sn.get('title', ''), 'channel': sn.get('channelTitle', ''), 'channel_id': sn.get('channelId', ''),
                    'lang': sn.get('defaultAudioLanguage') or sn.get('defaultLanguage') or '',
                    'thumbnail': (thumbs.get('high') or thumbs.get('medium') or thumbs.get('default') or {}).get('url'),
                    'duration_s': duration_s(cd.get('duration')), 'views': int(st.get('viewCount', 0) or 0)})
    return out


def is_arabic(v):
    return v['lang'].startswith('ar') or (not v['lang'] and bool(ARABIC.search(v['title'])))


def rank(cands, track, cfg):
    """Filter (Arabic, duration, views, whitelist) and order: whitelisted channels first, then by views (log)."""
    t = cfg['tracks'][track]
    white = {c['id'] for c in cfg.get('whitelist_channels', [])}
    keep, seen = [], set()
    for v in cands:
        if v['id'] in seen: continue
        seen.add(v['id'])
        if not is_arabic(v): continue
        if v['duration_s'] is None or not t['min_duration_s'] <= v['duration_s'] <= t['max_duration_s']: continue
        if v['views'] < t['min_views']: continue
        if cfg.get('only_whitelisted') and v['channel_id'] not in white: continue
        keep.append(v)
    keep.sort(key=lambda v: (v['channel_id'] not in white, -math.log10(v['views'] + 1), v['id']))
    return keep[:cfg['keep_per_track']]


def queries(event, track, cfg):
    over = cfg.get('query_overrides', {}).get(event['id'], {}).get(track)
    return over or [q.format(title=event['title']) for q in cfg['tracks'][track]['queries']]


def run(event_ids=None, dry=False, get=http_get, key=None, cfg=None, out_dir=None, now=None):
    cfg = cfg or json.load(open(CONFIG, encoding='utf-8'))
    out_dir = out_dir or media.YOUTUBE_DIR
    key = key if key is not None else api_key()
    stamp = (now or datetime.datetime.now(datetime.timezone.utc)).isoformat(timespec='seconds')
    if not key:
        media.write_json(os.path.join(out_dir, '_status.json'), {'key_present': False, 'checked_at': stamp,
                         'message': 'YOUTUBE_API_KEY is missing: put it in .env (see .env.example) and run tools/youtube_search.py'})
        print('YOUTUBE_API_KEY is missing: nothing fetched. Put the key in .env (see .env.example).')
        return {}
    found = {}
    for folder in event_source.event_dirs():
        ev = event_source.load(folder)[0]['event']
        if event_ids and ev['id'] not in event_ids: continue
        videos = []
        for track in ('adult', 'kids'):
            cands = []
            for q in queries(ev, track, cfg):
                cands += search(key, q, cfg['tracks'][track]['safe_search'], cfg, get)
            for v in rank(cands, track, cfg):
                videos.append({k: v[k] for k in ('id', 'title', 'channel', 'channel_id', 'thumbnail', 'duration_s', 'views')} | {'audience': track, 'status': 'draft'})
        old = media.load_videos(ev['id'], out_dir)
        merged = media.merge_status(old, videos)
        found[ev['id']] = merged
        if not dry:
            media.write_json(os.path.join(out_dir, f"{ev['id']}.json"), {'event': ev['id'], 'fetched_at': stamp, 'videos': merged})
        print(f"{ev['id']}: {sum(v['audience'] == 'adult' for v in merged)} adult, {sum(v['audience'] == 'kids' for v in merged)} kids")
    if not dry:
        media.write_json(os.path.join(out_dir, '_status.json'), {'key_present': True, 'checked_at': stamp})
    return found


if __name__ == '__main__':
    a = argparse.ArgumentParser(); a.add_argument('--event', action='append'); a.add_argument('--dry-run', action='store_true')
    x = a.parse_args()
    run(x.event, x.dry_run)
