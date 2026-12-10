"""A second edition kept on the author's machine: quotes are looked up in it anywhere; misses are warnings only."""
import os, sys
import pytest
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
import source_text as st
import review_report as rr
from validate_content import check_witnesses

SEP = st.SEPARATOR
VOL1 = f'غلاف{SEP}قال ابن إسحاق: لا تعجل لعل الله يجعل لك صاحبا{SEP}فالله أعلم أي ذلك كان{SEP}ثم مضيا حتى{SEP}بلغا قباء'
VOL2 = f'فالله أعلم أي ذلك كان{SEP}جزى الله رب الناس خير جزائه رفيقين حلا خيمتي أم معبد'
PAGES = st.parse_ocr_pages([VOL1, VOL2])
ITEM = lambda i, q: {'id': i, 'quote': q, 'refs': [{'book': 'ibn-hisham', 'vol': 1, 'page': 1}]}


def test_page_n_is_the_nth_part():
    assert PAGES[(1, 1)] == 'غلاف' and 'تعجل' in PAGES[(1, 2)] and (2, 2) in PAGES


def test_find_all_counts_a_page_once_and_crosses_breaks():
    assert st.find_all('لا تَعْجَلْ', PAGES) == [(1, 2)]
    assert st.find_all('ثم مضيا حتى بلغا قباء', PAGES) == [(1, 4)]  # across the break, counted on its first page
    assert st.find_all('فالله أعلم أي ذلك كان', PAGES) == [(1, 3), (2, 1)]
    assert st.find_anywhere('شيء آخر', PAGES) is None


def test_witness_misses_are_warnings_with_counts():
    d = {'items': [ITEM('1.1', 'لا تعجل لعل الله'), ITEM('1.2', 'نص غير موجود')],
         'poems': [{'id': 'poem.x', 'refs': [], 'verses': [{'sadr': 'جزى الله رب الناس خير جزائه',
                                                            'ajuz': 'شطر لا يوجد'}]}]}
    warns, counts = check_witnesses(d, {'asriyya': PAGES})
    assert counts == {'asriyya': (1, 2)}
    assert any('1.2' in w for w in warns) and any('verse 1 ajuz' in w for w in warns)
    assert not any('1.1' in w or 'sadr' in w for w in warns)
    assert check_witnesses(d, {}) == ([], {})  # not imported (CI): nothing to say


def test_report_places_a_common_phrase_near_the_event():
    d = {'items': [ITEM('a', 'جزى الله رب الناس'), ITEM('b', 'فالله أعلم أي ذلك كان')]}
    hits, centre = rr.witness_hits(d, {'asriyya': PAGES})
    assert centre['asriyya'] == (2, 2)
    assert rr.nearest(hits['b']['asriyya'][1], centre['asriyya']) == (2, 1)


def test_import_copies_volumes_into_the_ignored_folder(tmp_path, monkeypatch):
    monkeypatch.setattr(st, 'IMPORT_DIR', str(tmp_path / '_import'))
    src = tmp_path / 'copy'
    src.mkdir()
    for n in range(1, 5):
        (src / f'0{n}_x.doc').write_text(VOL1 if n == 1 else VOL2, encoding='utf-8')
    out = st.import_witness('asriyya', str(src))
    assert sorted(os.listdir(out)) == ['v1.txt', 'v2.txt', 'v3.txt', 'v4.txt']
    assert st.load_witness('asriyya')[(1, 2)] == PAGES[(1, 2)]
    (src / '04_x.doc').unlink()
    with pytest.raises(SystemExit, match='expected 4'):
        st.import_witness('asriyya', str(src))
    (src / '04_x.doc').write_text('no separators here', encoding='utf-8')
    with pytest.raises(SystemExit, match='PAGE_SEPARATOR'):
        st.import_witness('asriyya', str(src))


def test_witness_text_stays_out_of_git():
    with open(os.path.join(st.ROOT, '.gitignore'), encoding='utf-8') as f:
        ignored = f.read()
    assert 'content/sources/_import/' in ignored
    assert st.witness_dir(st.witnesses()['asriyya']).startswith(st.IMPORT_DIR)
