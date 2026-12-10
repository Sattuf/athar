import json, os, sys, copy, tempfile
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
from validate_content import check, check_entity_refs, NO_SALAWAT
import entities as ents
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import event_source
BASE = event_source.load(os.path.join(ROOT, 'content/events/hijra'))[0]
def run(d):
    f = tempfile.NamedTemporaryFile('w', suffix='.json', delete=False, encoding='utf-8'); json.dump(d, f, ensure_ascii=False); f.close()
    return check(f.name)
def test_ok(): assert run(BASE) == []
def test_salawat_regex():
    assert NO_SALAWAT.search('قال النبي لأصحابه')
    assert NO_SALAWAT.search('خرج رسول الله، ثم')
    assert not NO_SALAWAT.search('فحمل النبيَّ ﷺ أوس')
    assert not NO_SALAWAT.search('قال رسول الله ﷺ')
    assert not NO_SALAWAT.search('أذن الله لنبيه ﷺ')
def test_missing_salawat_fails():
    d = copy.deepcopy(BASE); d['items'][0]['text'] = 'بقي النبي بمكة.'; assert any('ﷺ' in e for e in run(d))
def test_dup_ids():
    d = copy.deepcopy(BASE); d['items'][1]['id'] = d['items'][0]['id']; assert any('duplicate' in e for e in run(d))
def test_approved_needs_reviewer():
    d = copy.deepcopy(BASE); d['items'][0]['status'] = 'approved'; assert any('reviewed_by' in e for e in run(d))
def test_bad_layer():
    d = copy.deepcopy(BASE); d['items'][0]['layer'] = 'sahih'; assert run(d)
def test_scene_unknown_item():
    d = copy.deepcopy(BASE); d['scenes'][0]['events'].append('9.9'); assert any('unknown item' in e for e in run(d))
ENTS = ents.load()[0]
def test_entities_load_and_pass():
    loaded, errs = ents.load()
    used = set()
    for folder in event_source.event_dirs():
        d = event_source.load(folder)[0]
        used |= set(d['people']) | set(d['places'])
    assert errs == [] and set(loaded) == used  # every entity file is used by some event, and every use has a file
    assert ents.check(loaded) == []
def test_event_entity_must_exist():
    d = copy.deepcopy(BASE); d['places'].append('place.atlantis')
    assert any('place.atlantis' in e for e in check_entity_refs(d, ENTS))
def test_item_link_must_be_in_event_lists():
    d = copy.deepcopy(BASE); d['items'][0]['people'] = ['person.someone-else']
    assert any("not in the event's people" in e for e in check_entity_refs(d, ENTS))
    d['items'][0]['people'] = [BASE['people'][0]]
    assert check_entity_refs(d, ENTS) == []
def test_entity_rules():
    e = dict(ENTS['place.quba']); e.pop('coords_source', None); e.update(coords={'lat': 24.44, 'lng': 39.62}, coords_status='approximate')
    assert any('coords_source' in x for x in ents.check({e['id']: e}))
    e.update(coords_source='test'); assert ents.check({e['id']: e}) == []
    e.update(coords_status='to_research'); assert any('coords_status' in x for x in ents.check({e['id']: e}))
    pr = dict(ENTS['person.abubakr']); pr['status'] = 'approved'
    assert any('reviewed_by' in x for x in ents.check({pr['id']: pr}))
    pr = dict(ENTS['person.abubakr']); pr['honorific'] = 'صحابي'
    assert any('schema' in x for x in ents.check({pr['id']: pr}))
def test_file_name_must_match_id(tmp_path):
    (tmp_path / 'people').mkdir(); (tmp_path / 'places').mkdir()
    (tmp_path / 'people' / 'abu-bakr.json').write_text(json.dumps({'id': 'person.abubakr', 'name': 'x', 'honorific': None, 'status': 'draft'}), encoding='utf-8')
    (tmp_path / 'places' / 'quba.json').write_text(json.dumps({'id': 'person.quba', 'name': 'x'}), encoding='utf-8')
    loaded, errs = ents.load(str(tmp_path))
    assert loaded == {} and any('file name must be abubakr.json' in e for e in errs) and any("must start with 'place.'" in e for e in errs)
if __name__ == '__main__':
    for k, f in list(globals().items()):
        if k.startswith('test_'): f()
    print('validate: ok')
