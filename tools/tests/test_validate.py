import json, os, sys, copy, tempfile
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
from validate_content import check, NO_SALAWAT
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BASE = json.load(open(os.path.join(ROOT, 'content/events/hijra/hijra.json'), encoding='utf-8'))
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
if __name__ == '__main__':
    for k, f in list(globals().items()):
        if k.startswith('test_'): f()
    print('validate: ok')
