import copy, json, os, shutil, sys, sqlite3, tempfile
import pytest
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
from build_pack import build, NotReleasable, verse_id
from arabic_normalize import fts_match
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, 'content/events/hijra/hijra.json')
with open(SRC, encoding='utf-8') as _f:
    BASE = json.load(_f)


def q(db, s): return {r[0] for r in db.execute('SELECT target_id FROM search WHERE search MATCH ?', (fts_match(s),))}


def write(d):
    f = tempfile.NamedTemporaryFile('w', suffix='.json', delete=False, encoding='utf-8')
    json.dump(d, f, ensure_ascii=False); f.close()
    return f.name


def approved(d, items=(), poems=()):
    """A copy with the event approved and only the given items / poems approved."""
    d = copy.deepcopy(d); d['event']['status'] = 'approved'
    for it in d['items']: it['status'] = 'approved' if it['id'] in items else 'draft'
    for po in d.get('poems', []): po['status'] = 'approved' if po['id'] in poems else 'draft'
    return d


def reviewed(edit=None, approve=True):
    """A temp content root with copies of the shared people/places, approved by default (ADR-0009)."""
    root = tempfile.mkdtemp()
    for kind in ('people', 'places'):
        shutil.copytree(os.path.join(ROOT, 'content', kind), os.path.join(root, kind))
        for name in os.listdir(os.path.join(root, kind)):
            path = os.path.join(root, kind, name)
            with open(path, encoding='utf-8') as f:
                e = json.load(f)
            if approve:
                e.update(status='approved', reviewed_by='test')
            if edit:
                edit(e)
            with open(path, 'w', encoding='utf-8') as f:
                json.dump(e, f, ensure_ascii=False)
    return root


def test_dev_pack_search():
    p, m = build(SRC, tempfile.mkdtemp(), '0.0.0-test', True)
    db = sqlite3.connect(p)
    assert 'hijra.2.1' in q(db, 'الغار')            # 'غارٍ' found from 'الغار'
    assert 'place.makkah' in q(db, 'مكة')
    assert 'hijra.1.1' in q(db, 'مكة')               # 'بمكة'
    assert 'hijra.2.7' in q(db, 'ذات النطاقين')
    assert db.execute("SELECT count(*) FROM items WHERE kids_allowed=0").fetchone()[0] == 4
    assert db.execute("PRAGMA foreign_key_check").fetchall() == []
    assert m['sha256'] and m['schema_version'] == 1


def test_release_of_unapproved_event_writes_nothing():
    out = tempfile.mkdtemp()
    assert BASE['event']['status'] != 'approved'
    with pytest.raises(NotReleasable):
        build(SRC, out, '1.0.0', False)
    assert os.listdir(out) == []                     # no pack, no manifest: the summary never leaks


def test_release_pack_ships_only_approved():
    first = BASE['items'][0]['id']
    p, m = build(write(approved(BASE, items={first})), tempfile.mkdtemp(), '1.0.0', False, content_root=reviewed())
    db = sqlite3.connect(p)
    assert db.execute("SELECT count(*) FROM items WHERE status!='approved'").fetchone()[0] == 0
    assert [r[0] for r in db.execute('SELECT id FROM items')] == [f'hijra.{first}']
    assert db.execute("SELECT count(*) FROM poems").fetchone()[0] == 0
    assert db.execute("SELECT count(*) FROM search WHERE kind='item'").fetchone()[0] == 1
    assert m['include_drafts'] is False


def test_manifest_and_meta_list_events():
    p, m = build(write(approved(BASE)), tempfile.mkdtemp(), '1.0.0', False, content_root=reviewed())
    db = sqlite3.connect(p)
    assert m['events'] == ['hijra']
    assert json.loads(db.execute("SELECT value FROM meta WHERE key='events'").fetchone()[0]) == ['hijra']
    assert db.execute("SELECT value FROM meta WHERE key='include_drafts'").fetchone()[0] == 'false'


def test_verse_hits_point_to_the_verse():
    poem = BASE['poems'][0]
    p, _ = build(write(approved(BASE, poems={poem['id']})), tempfile.mkdtemp(), '1.0.0', False, content_root=reviewed())
    db = sqlite3.connect(p)
    ids = [r[0] for r in db.execute("SELECT target_id FROM search WHERE kind='verse' ORDER BY rowid")]
    assert ids == [verse_id(poem['id'], n) for n in range(1, len(poem['verses']) + 1)]
    # every verse hit resolves to exactly one verse row without parsing the id
    for vid in ids:
        assert db.execute("SELECT count(*) FROM verses WHERE poem_id || '.' || ord = ?", (vid,)).fetchone()[0] == 1


def test_coords_are_written():
    d = approved(BASE)
    d['route']['stations'][0].update(coords={'lat': 21.37, 'lng': 39.85}, coords_status='approximate')
    d['route']['stations'][1].update(coords=[21.5, 39.9])
    place = d['places'][0]
    def edit(e):
        if e['id'] == place: e.update(coords={'lat': 21.42, 'lng': 39.83}, coords_status='verified', coords_source='test')
    p, _ = build(write(d), tempfile.mkdtemp(), '1.0.0', False, content_root=reviewed(edit))
    db = sqlite3.connect(p)
    assert db.execute('SELECT lat, lng, coords_status FROM route_stations WHERE ord=1').fetchone() == (21.37, 39.85, 'approximate')
    assert db.execute('SELECT lat, lng FROM route_stations WHERE ord=2').fetchone() == (21.5, 39.9)
    assert db.execute('SELECT lat, lng FROM route_stations WHERE ord=3').fetchone() == (None, None)
    assert db.execute('SELECT lat, lng, coords_status FROM places WHERE id=?', (place,)).fetchone() == (21.42, 39.83, 'verified')


@pytest.mark.parametrize('version', ['../1.0.0', '1.0', '1.0.0/x', ''])
def test_bad_version_is_refused(version):
    with pytest.raises(ValueError):
        build(SRC, tempfile.mkdtemp(), version, True)


def test_bad_event_id_is_refused():
    d = copy.deepcopy(BASE); d['event']['id'] = '../evil'
    with pytest.raises(ValueError):
        build(write(d), tempfile.mkdtemp(), '1.0.0', True)


def test_route_refs_are_shipped():
    p, _ = build(write(approved(BASE)), tempfile.mkdtemp(), '1.0.0', False, content_root=reviewed())
    db = sqlite3.connect(p)
    assert db.execute("SELECT count(*) FROM refs WHERE owner_id='hijra.route'").fetchone()[0] == len(BASE['route']['refs'])


def test_unreviewed_people_or_places_block_a_release():
    with pytest.raises(NotReleasable, match='people/places not approved'):
        build(write(approved(BASE)), tempfile.mkdtemp(), '1.0.0', False, content_root=reviewed(approve=False))
    p, _ = build(SRC, tempfile.mkdtemp(), '0.0.0-dev', True, content_root=reviewed(approve=False))  # drafts preview still builds
    assert sqlite3.connect(p).execute('SELECT count(*) FROM people').fetchone()[0] == len(BASE['people'])


def test_unknown_entity_is_refused():
    d = copy.deepcopy(BASE); d['people'].append('person.nobody')
    with pytest.raises(ValueError, match='person.nobody'):
        build(write(d), tempfile.mkdtemp(), '0.0.0-dev', True)


def test_item_links_ship_only_with_their_item():
    d = approved(BASE, items={BASE['items'][0]['id']})
    d['items'][0]['people'] = [BASE['people'][0]]
    d['items'][0]['places'] = [BASE['places'][0]]
    d['items'][1]['people'] = [BASE['people'][1]]          # item 1 is not approved: its link must not ship
    db = sqlite3.connect(build(write(d), tempfile.mkdtemp(), '1.0.0', False, content_root=reviewed())[0])
    assert db.execute('SELECT * FROM item_people').fetchall() == [(f"hijra.{BASE['items'][0]['id']}", BASE['people'][0])]
    assert db.execute('SELECT * FROM item_places').fetchall() == [(f"hijra.{BASE['items'][0]['id']}", BASE['places'][0])]
    assert db.execute('PRAGMA foreign_key_check').fetchall() == []


def test_aka_names_are_searchable():
    def edit(e):
        if e['id'] == 'person.abubakr': e['aka'] = ['عبد الله بن عثمان']
    db = sqlite3.connect(build(SRC, tempfile.mkdtemp(), '0.0.0-dev', True, content_root=reviewed(edit))[0])
    assert 'person.abubakr' in q(db, 'عثمان')
