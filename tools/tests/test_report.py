"""Review report: the reviewer sees the quote highlighted on the printed page, with the same verdict as the validator."""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
import source_text
import review_report as rr
from arabic_normalize import normalize
from test_quotes import SAMPLE

RAW = source_text.parse_openiti_raw(SAMPLE)
EVENT = os.path.join(rr.ROOT, 'content', 'events', 'hijra', 'hijra.json')


def marked(html):
    return normalize(' '.join(re.findall(r'<mark>(.*?)</mark>', html)))


def test_normalize_map_equals_normalize_and_points_into_raw():
    for raw in list(RAW.values()) + ['ـمُحَمَّدٌ ﷺ،  «قال»\n', '']:
        norm, idx = source_text.normalize_map(raw)
        assert norm == normalize(raw)
        assert len(idx) == len(norm) and all(0 <= i < len(raw) for i in idx)


def test_ok_highlights_the_quote_on_the_printed_page():
    v, html, _ = rr.excerpt('لَا تَعْجَلْ لَعَلَّ اللَّهَ يَجْعَلُ لَكَ صَاحِبًا', RAW, [(1, 481)])
    assert v == 'ok'
    assert marked(html) == normalize('لا تعجل لعل الله يجعل لك صاحبا')
    assert 'ص 481' in html


def test_elided_quote_marks_each_fragment():
    v, html, _ = rr.excerpt('وَأَقَامَ رَسُولُ اللَّهِ… بِمَكَّةَ', RAW, [(1, 480)])
    assert v == 'ok' and html.count('<mark>') == 2


def test_spill_shows_where_the_next_page_starts():
    v, html, where = rr.excerpt('فطمع أبو بكر أن يكون هو', RAW, [(1, 481)])
    assert v == 'spills' and where == [(1, 482)] and 'ص 482' in html


def test_missing_gives_no_excerpt_but_says_where_it_is():
    v, html, where = rr.excerpt('لا تعجل', RAW, [(1, 482)])
    assert (v, html, where) == ('missing', '', [(1, 481)])


def test_unfetched_source_is_unchecked():
    assert rr.excerpt('أي شيء', None, [(1, 481)])[0] == 'unchecked'


def test_source_text_is_escaped():
    raw = {(1, 1): 'قال <script>x</script> لا تعجل'}
    _, html, _ = rr.excerpt('لا تعجل', raw, [(1, 1)])
    assert '<script>' not in html and '&lt;script&gt;' in html


def test_changes_against_base():
    now = {'items': [{'id': 'a', 'text': '1'}, {'id': 'b', 'text': '2'}, {'id': 'c', 'text': '3'}]}
    before = {'items': [{'id': 'a', 'text': '1'}, {'id': 'b', 'text': 'old'}]}
    assert rr.changes(now, before) == {'b': 'edited', 'c': 'new'}
    assert rr.changes(now, None) is None  # no base: nothing is flagged


def test_real_event_renders_every_item_and_summary():
    entities, _ = rr.ents.load()
    page, s = rr.render_event(EVENT, lambda book: None, entities)
    assert page.startswith('<!DOCTYPE html>') and 'dir="rtl"' in page
    assert s['counts']['unchecked'] == s['items'] and page.count('class="item') >= s['items']
    assert '| الهجرة إلى المدينة |' in rr.summary_md([s])
    assert 'صحيح' not in page and 'ضعيف' not in page  # layers, never grading


def test_real_source_all_quotes_on_page():
    raw = source_text.load_raw('ibn-hisham')
    if raw is None:
        return  # source not fetched locally; CI fetches it
    entities, _ = rr.ents.load()
    _, s = rr.render_event(EVENT, lambda book: raw, entities)
    assert s['counts']['missing'] == 0 and s['counts']['ok'] == s['items']
