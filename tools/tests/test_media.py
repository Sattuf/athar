"""YouTube search, external reading and their local caches — with no network: every HTTP call is a fake."""
import json, os, sqlite3, sys, tempfile, urllib.error
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
import media, youtube_search as yt, fetch_external as fx
from build_pack import build
from test_pack import approved, reviewed, write, BASE

CFG = {'max_results_per_query': 25, 'keep_per_track': 2, 'region_code': 'SA', 'whitelist_channels': [{'id': 'UCgood', 'name': 'موثوقة'}],
       'only_whitelisted': False, 'query_overrides': {},
       'tracks': {'adult': {'queries': ['{title} محاضرة'], 'safe_search': 'moderate', 'min_duration_s': 300, 'max_duration_s': 10800, 'min_views': 100},
                  'kids': {'queries': ['قصة {title} للأطفال'], 'safe_search': 'strict', 'min_duration_s': 60, 'max_duration_s': 1800, 'min_views': 10}}}


def video(vid, title='درس في السيرة', ch='UCx', dur='PT20M', views=5000, lang='ar'):
    return {'id': vid, 'snippet': {'title': title, 'channelTitle': 'قناة ' + vid, 'channelId': ch, 'defaultAudioLanguage': lang,
                                   'thumbnails': {'high': {'url': f'https://i.ytimg.com/vi/{vid}/hq.jpg'}}},
            'contentDetails': {'duration': dur}, 'statistics': {'viewCount': str(views)}}


class FakeYouTube:
    def __init__(self, videos): self.videos, self.calls = videos, []
    def __call__(self, url):
        self.calls.append(url)
        if '/search?' in url: return {'items': [{'id': {'videoId': v['id']}} for v in self.videos]}
        return {'items': self.videos}


def test_key_from_env_then_dotenv_and_never_empty():
    d = tempfile.mkdtemp(); p = os.path.join(d, '.env')
    assert yt.api_key({'YOUTUBE_API_KEY': ' abc '}, p) == 'abc'
    assert yt.api_key({}, p) is None
    open(p, 'w').write('# comment\nYOUTUBE_API_KEY="from-file"\n')
    assert yt.api_key({}, p) == 'from-file'
    open(p, 'w').write('YOUTUBE_API_KEY=\n')
    assert yt.api_key({'YOUTUBE_API_KEY': ''}, p) is None


def test_iso_durations():
    assert yt.duration_s('PT1H2M3S') == 3723 and yt.duration_s('PT45S') == 45 and yt.duration_s('P1DT1M') == 86460 and yt.duration_s('bad') is None


def test_rank_filters_language_duration_views_and_puts_whitelist_first():
    cands = [{'id': i, 'title': t, 'channel': 'c', 'channel_id': ch, 'lang': lang, 'thumbnail': None, 'duration_s': d, 'views': v}
             for i, t, ch, lang, d, v in [('en', 'English talk', 'UCx', 'en', 900, 10**6), ('short', 'قصير', 'UCx', 'ar', 60, 10**5),
                                          ('few', 'قليل', 'UCx', 'ar', 900, 5), ('big', 'كبير', 'UCx', 'ar', 900, 10**6),
                                          ('white', 'موثوق', 'UCgood', 'ar', 900, 200), ('notag', 'بلا لغة', 'UCx', '', 900, 1000)]]
    assert [v['id'] for v in yt.rank(cands, 'adult', CFG)] == ['white', 'big']
    only = dict(CFG, only_whitelisted=True)
    assert [v['id'] for v in yt.rank(cands, 'adult', only)] == ['white']


def test_kids_track_asks_for_strict_safe_search_and_embeddable_arabic():
    fake = FakeYouTube([video('k1', dur='PT5M')])
    out = yt.search('KEY', 'قصة الهجرة للأطفال', 'strict', CFG, fake)
    assert out[0]['id'] == 'k1' and out[0]['duration_s'] == 300
    s = fake.calls[0]
    assert 'safeSearch=strict' in s and 'videoEmbeddable=true' in s and 'relevanceLanguage=ar' in s and 'type=video' in s


def test_run_writes_cache_per_event_keeps_reviewer_decisions_and_never_downloads(tmp_path):
    out = str(tmp_path)
    media.write_json(os.path.join(out, 'badr.json'), {'event': 'badr', 'videos': [
        {'id': 'old', 'title': 'قديم', 'channel': 'c', 'audience': 'adult', 'status': 'approved'},
        {'id': 'v1', 'title': 'درس', 'channel': 'c', 'audience': 'adult', 'status': 'rejected'}]})
    fake = FakeYouTube([video('v1', dur='PT40M'), video('v2', dur='PT40M', views=900)])
    found = yt.run(['badr'], get=fake, key='KEY', cfg=CFG, out_dir=out)
    vids = {v['id']: v for v in found['badr']}
    assert vids['v1']['status'] == 'rejected' and vids['v2']['status'] == 'draft' and vids['old']['status'] == 'approved'
    assert {v['audience'] for v in found['badr']} == {'adult'}       # 40 min is too long for the kids track
    cached = json.load(open(os.path.join(out, 'badr.json'), encoding='utf-8'))
    assert set(cached['videos'][0]) >= {'id', 'title', 'channel', 'thumbnail', 'duration_s', 'views', 'audience', 'status'}
    assert all('googleapis.com/youtube/v3/' in c for c in fake.calls)  # API only: no video file is ever fetched
    assert media.videos_fetched(out)


def test_run_without_key_writes_status_and_nothing_else(tmp_path, capsys):
    assert yt.run(get=lambda u: (_ for _ in ()).throw(AssertionError('no call without a key')), key='', cfg=CFG, out_dir=str(tmp_path)) == {}
    assert os.listdir(tmp_path) == ['_status.json'] and not media.videos_fetched(str(tmp_path))
    assert 'YOUTUBE_API_KEY' in capsys.readouterr().out


def test_wikipedia_takes_first_existing_article_and_skips_errors():
    def get(url):
        if 'missing' in url: raise urllib.error.HTTPError(url, 404, 'nf', {}, None)
        if 'dis' in url: return {'type': 'disambiguation', 'extract': 'x'}
        return {'type': 'standard', 'title': 'غزوة بدر', 'extract': ' ملخص ', 'content_urls': {'desktop': {'page': 'https://ar.wikipedia.org/wiki/x'}}}
    link = fx.wikipedia(['missing', 'dis', 'ok'], get)
    assert link['url'].startswith('https://ar.wikipedia.org/') and link['summary'] == 'ملخص' and link['licence'] == 'CC BY-SA 4.0'
    assert fx.wikipedia(['missing'], get) is None


def test_external_offline_keeps_book_link_and_previous_fetch(tmp_path):
    out = str(tmp_path)
    media.write_json(os.path.join(out, 'hijra.json'), {'event': 'hijra', 'links': [
        {'id': 'wikipedia', 'kind': 'article', 'title': 'م', 'publisher': 'ويكيبيديا العربية', 'url': 'https://ar.wikipedia.org/wiki/x', 'status': 'approved'}]})
    res = fx.run(['hijra'], offline=True, out_dir=out)['hijra']
    by = {x['id']: x for x in res}
    assert by['book']['url'].startswith('https://shamela.ws/') and by['wikipedia']['status'] == 'approved'


def test_cache_check_catches_bad_entries(tmp_path, monkeypatch):
    yd, ed = tmp_path / 'y', tmp_path / 'e'
    monkeypatch.setattr(media, 'YOUTUBE_DIR', str(yd)); monkeypatch.setattr(media, 'EXTERNAL_DIR', str(ed))
    media.write_json(str(yd / 'nope.json'), {'videos': []})
    media.write_json(str(yd / 'badr.json'), {'videos': [{'id': 'a', 'title': 't', 'channel': 'c', 'audience': 'teens', 'status': 'ok'}]})
    media.write_json(str(ed / 'badr.json'), {'links': [{'id': 'l', 'kind': 'article', 'title': 't', 'publisher': 'p', 'url': 'http://x', 'status': 'draft'}]})
    errs = ' '.join(media.check({'badr'}))
    assert 'names no event' in errs and 'bad status' in errs and 'bad audience' in errs and 'https' in errs


def test_pack_ships_only_approved_videos_links_lessons_and_quiz(tmp_path, monkeypatch):
    yd, ed = tmp_path / 'y', tmp_path / 'e'
    monkeypatch.setattr(media, 'YOUTUBE_DIR', str(yd)); monkeypatch.setattr(media, 'EXTERNAL_DIR', str(ed))
    media.write_json(str(yd / 'hijra.json'), {'videos': [
        {'id': 'ok', 'title': 't', 'channel': 'c', 'audience': 'kids', 'status': 'approved', 'duration_s': 300, 'views': 9},
        {'id': 'no', 'title': 't', 'channel': 'c', 'audience': 'adult', 'status': 'draft'}]})
    media.write_json(str(ed / 'hijra.json'), {'links': [
        {'id': 'w', 'kind': 'article', 'title': 't', 'publisher': 'p', 'url': 'https://ar.wikipedia.org/wiki/x', 'status': 'approved'},
        {'id': 'd', 'kind': 'article', 'title': 't', 'publisher': 'p', 'url': 'https://ar.wikipedia.org/wiki/y', 'status': 'draft'}]})
    items = [i['id'] for i in BASE['items']]
    d = approved(BASE, items=items)
    d['lessons'][0]['status'] = 'approved'
    d['kids_story']['quiz'][0]['status'] = 'approved'
    p, _ = build(write(d), str(tmp_path / 'out'), '1.0.0', False, content_root=reviewed())
    db = sqlite3.connect(p)
    assert [r[0] for r in db.execute('SELECT provider_id FROM lectures')] == ['ok']
    assert [r[0] for r in db.execute('SELECT id FROM links')] == ['hijra.link.w']
    assert [r[0] for r in db.execute('SELECT id FROM lessons')] == ['hijra.lesson.1']   # the moral is still a draft
    assert [r[0] for r in db.execute('SELECT id FROM quiz')] == ['hijra.q.1']
