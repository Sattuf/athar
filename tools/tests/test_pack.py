import os, sys, sqlite3, tempfile
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
from build_pack import build
from arabic_normalize import fts_match
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, 'content/events/hijra/hijra.json')
def q(db, s): return {r[0] for r in db.execute('SELECT target_id FROM search WHERE search MATCH ?', (fts_match(s),))}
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
def test_release_pack_ships_only_approved():
    p, m = build(SRC, tempfile.mkdtemp(), '1.0.0', False)
    db = sqlite3.connect(p)
    assert db.execute("SELECT count(*) FROM items WHERE status!='approved'").fetchone()[0] == 0
    assert m['include_drafts'] is False
if __name__ == '__main__':
    test_dev_pack_search(); test_release_pack_ships_only_approved(); print('pack: ok')
