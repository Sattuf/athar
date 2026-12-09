"""Quote verification against the printed page. Uses a tiny synthetic OpenITI text: the real one is not committed."""
import copy, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
import source_text
from validate_content import check_quotes

SAMPLE = """######OpenITI#
#META# 020.BookTITLE :: test
#META#Header#End#
### | باب
# قال ابن إسحاق: وأقام رسول الله صلى الله عليه وسلم بمكة بعد أصحابه
~~ينتظر أن يؤذن له في الهجرة PageV01P480
# فقال له: لا تعجل لعل الله ms12 يجعل لك صاحبا، فطمع أبو بكر PageV01P481
~~أن يكون هو. PageV01P482
"""
PAGES = source_text.parse_openiti(SAMPLE)
REF = lambda p: {'book': 'ibn-hisham', 'edition': 'al-saqqa', 'vol': 1, 'page': p}


def item(quote, *pages):
    return {'id': 'x', 'quote': quote, 'refs': [REF(p) for p in pages]}


def run(items, poems=()):
    return check_quotes({'items': items, 'poems': list(poems)}, lambda book: PAGES)


def test_parse_pages_markers_close_their_page():
    assert set(PAGES) == {(1, 480), (1, 481), (1, 482)}
    assert 'ينتظر' in PAGES[(1, 480)] and 'تعجل' in PAGES[(1, 481)]
    assert 'ms12' not in PAGES[(1, 481)]  # milestones stripped


def test_vocalized_quote_matches_plain_text():
    e, w, n = run([item('لَا تَعْجَلْ لَعَلَّ اللَّهَ يَجْعَلُ لَكَ صَاحِبًا', 481)])
    assert e == [] and n['ok'] == 1


def test_ellipsis_fragments_in_order():
    assert run([item('وَأَقَامَ رَسُولُ اللَّهِ… بِمَكَّةَ', 480)])[2]['ok'] == 1
    assert run([item('بِمَكَّةَ… وَأَقَامَ', 480)])[0]  # wrong order fails


def test_wrong_page_is_an_error_with_a_hint():
    e, _, _ = run([item('لا تعجل', 482)])
    assert e and 'not found' in e[0] and '1/481' in e[0]


def test_altered_quote_is_an_error():
    assert run([item('لا تحزن لعل الله يجعل لك صاحبا', 481)])[0]


def test_spill_onto_next_page_is_a_warning():
    e, w, n = run([item('فطمع أبو بكر أن يكون هو', 481)])
    assert e == [] and n['spills'] == 1 and 'cite both pages' in w[0]
    assert run([item('فطمع أبو بكر أن يكون هو', 481, 482)])[2]['ok'] == 1


def test_unfetched_source_is_counted_not_failed():
    e, _, n = check_quotes({'items': [item('أي شيء', 481)], 'poems': []}, lambda book: None)
    assert e == [] and n['unchecked'] == 1


def test_poem_mismatch_is_a_warning_only():
    poem = {'id': 'poem.t', 'refs': [REF(481)], 'verses': [{'sadr': 'لا تعجل', 'ajuz': 'بيت غير موجود', 'aqwal': True}]}
    e, w, _ = run([], [poem])
    assert e == [] and len(w) == 1 and 'ajuz' in w[0] and 'aqwal' in w[0]


def test_real_source_when_fetched():
    """Runs against the pinned edition when it has been fetched (CI fetches it)."""
    pages = source_text.load('ibn-hisham')
    if pages is None:
        return
    assert len(pages) == 1385
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    with open(os.path.join(root, 'content/events/hijra/hijra.json'), encoding='utf-8') as f:
        d = json.load(f)
    e, _, n = check_quotes(d, lambda book: pages)
    assert e == [] and n['missing'] == 0
    bad = copy.deepcopy(d)
    bad['items'][0]['refs'][0]['page'] += 40
    assert check_quotes(bad, lambda book: pages)[0]
