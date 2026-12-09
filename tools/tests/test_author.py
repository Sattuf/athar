"""Author's helper: finds the page, suggests the layer from the narrator's marker, drafts an item that validates."""
import io, json, os, shutil, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
import author as A
import entities as E
import event_source as es
from validate_content import check

PAGES = {
    (1, 10): 'قال ابن إسحاق: وأقام رسول الله صلى الله عليه وسلم بمكة ينتظر الإذن.',
    (1, 11): 'قال ابن هشام: ويقال الغائر، فيما قال ابن هشام- ثم سار حتى نزل بقباء على كلثوم بن هدم',
    (1, 12): 'قال ابن إسحاق: وقال قائلهم:\nجزى الله رب الناس خير جزائه ... رفيقين حلا خيمتي أم معبد\nثم مضيا فطمع',
    (1, 13): 'أبو بكر أن يكون صاحبه. فالله أعلم أي ذلك كان',
    (1, 14): 'فالله أعلم أي ذلك كان',
}
BOOK = A.Book(PAGES)
HIJRA = os.path.join(es.ROOT, 'content', 'events', 'hijra')
DOC = es.load(HIJRA)[0]
ENTS = E.load()[0]


def test_find_page_spill_several_none():
    assert BOOK.find('وأقام رسول الله… ينتظر الإذن') == [(1, 10, 10)]
    assert BOOK.find('فطمع أبو بكر أن يكون صاحبه') == [(1, 12, 13)]
    assert BOOK.find('فَاللَّهُ أَعْلَمُ أَيُّ ذَلِكَ كَانَ') == [(1, 13, 13), (1, 14, 14)]
    assert BOOK.find('لا يوجد هذا') == []


def test_layer_from_the_last_marker():
    assert BOOK.layer('ينتظر الإذن', (1, 10, 10)) == 'ishaq'
    assert BOOK.layer('فطمع أبو بكر', (1, 12, 13)) == 'ishaq'


def test_aside_is_not_a_change_of_narrator():
    """«قال ابن هشام:» opens his passage; «فيما قال ابن هشام-» inside it does not open a new one, and neither
    would it inside Ibn Ishaq's: only a marker followed by a colon or comma counts."""
    assert BOOK.layer('نزل بقباء', (1, 11, 11)) == 'hisham'
    book = A.Book({(1, 1): 'قال ابن إسحاق: سار في ثنية الغائر، فيما قال ابن هشام- حتى نزل بقباء'})
    assert book.layer('حتى نزل بقباء', (1, 1, 1)) == 'ishaq'


def test_verse_is_poetry_even_one_half():
    assert BOOK.layer('جزى الله رب الناس خير جزائه', (1, 12, 12)) == 'poetry'
    assert BOOK.layer('رفيقين حلا خيمتي أم معبد', (1, 12, 12)) == 'poetry'


def test_no_marker_no_guess():
    assert A.Book({(2, 5): 'كلام بلا علامة راو'}).layer('بلا علامة', (2, 5, 5)) is None


def test_next_id_continues_the_section_and_never_reuses():
    assert A.next_id(DOC, 'exit') == '1.10'
    assert A.next_id(DOC, 'madinah') == '5.11' == A.next_id(DOC, 'quba')  # quba and madinah share 5.x
    empty = {**DOC, 'sections': DOC['sections'] + [{'id': 'new', 'title': 'جديد'}]}
    assert A.next_id(empty, 'new') == '6.1'


def test_shamela_link_only_from_a_consistent_offset():
    refs = [{'book': 'ibn-hisham', 'vol': 1, 'page': 480, 'url': 'https://shamela.ws/book/23833/503'}]
    assert A.shamela_url(1, 500, refs) == 'https://shamela.ws/book/23833/523'
    assert A.shamela_url(2, 10, refs) is None
    odd = refs + [{'book': 'ibn-hisham', 'vol': 1, 'page': 490, 'url': 'https://shamela.ws/book/23833/600'}]
    assert A.shamela_url(1, 500, odd) is None


def test_people_and_places_named_in_any_case():
    people = lambda t: A.named(t, DOC['people'], ENTS)
    places = lambda t: A.named(t, DOC['places'], ENTS)
    assert people('خرج النبي ﷺ مع أبي بكر') == ['person.abubakr']
    assert people('جاءت أسماء بنت أبي بكر') == ['person.asma']  # not Abu Bakr himself
    assert people('وكان على فراشه') == []  # علي/على are one word after normalisation: never guessed
    assert places('من بيت أبي بكر إلى غار ثور') == ['place.abubakr-house', 'place.thawr-cave']


def test_add_writes_a_draft_that_validates(tmp_path):
    root = tmp_path / 'events'
    shutil.copytree(HIJRA, root / 'hijra')
    out = io.StringIO()
    rc = A.main(['add', 'hijra', 'quba', 'ثم سار حتى نزل بقباء على كلثوم بن هدم',
                 '--text', 'نزل النبي ﷺ بقباء على كلثوم بن هدم.', '--write'], book=BOOK, out=out,
                events_root=str(root))
    assert rc == 0
    doc, _, errs = es.load(str(root / 'hijra'))
    it = doc['items'][-1] if doc['items'][-1]['section'] == 'quba' else \
        [i for i in doc['items'] if i['section'] == 'quba'][-1]
    assert errs == [] and it['id'] == '5.11' and it['status'] == 'draft' and it['layer'] == 'hisham'
    assert it['refs'][0]['page'] == 11 and it['people'] == ['person.kulthum-ibn-hidm'] and it['places'] == ['place.quba']
    assert check(str(root / 'hijra')) == []


def test_add_refuses_ambiguous_quote_and_warns_on_salawat():
    try:
        A.main(['add', 'hijra', 'exit', 'فالله أعلم أي ذلك كان', '--text', 'x'], book=BOOK, out=io.StringIO())
        assert False, 'should ask for --page'
    except SystemExit as e:
        assert '--page' in str(e)
    out = io.StringIO()
    A.main(['add', 'hijra', 'exit', 'فالله أعلم أي ذلك كان', '--page', '1/14', '--text', 'قال النبي ذلك'],
           book=BOOK, out=out)
    assert 'ﷺ' in out.getvalue() and json.loads(out.getvalue().split('\nتنبيه')[0])['status'] == 'draft'


def test_real_source_suggests_the_layer_of_most_items():
    raw = A.source_text.load_raw('ibn-hisham')
    if raw is None:
        return  # CI fetches the source
    book = A.Book(raw)
    checked = [i for i in DOC['items'] if i['layer'] != 'aqwal']
    assert len(A.layer_diffs(DOC, book)) <= len(checked) // 10  # 32 of 33 today; the one left is a reviewer question
