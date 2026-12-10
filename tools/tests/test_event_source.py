"""An event folder (event.json + sections/<sid>.json) assembles into one document; mistakes name the file to fix."""
import json, os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
import event_source as es
from validate_content import check
import review_report as rr

HIJRA = os.path.join(es.ROOT, 'content', 'events', 'hijra')
DOC = es.load(HIJRA)[0]


def write(folder, parts):
    for rel, doc in parts.items():
        p = os.path.join(folder, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, 'w', encoding='utf-8') as f:
            json.dump(doc, f, ensure_ascii=False)
    return str(folder)


def test_real_event_assembles_in_section_order():
    doc, where, errs = es.load(HIJRA)
    assert errs == [] and len(where) == len(doc['items'])
    order = [s['id'] for s in doc['sections']]
    seen = [it['section'] for it in doc['items']]
    assert seen == sorted(seen, key=order.index)
    assert all(w.endswith(f"sections/{it['section']}.json") for w, it in zip(where, doc['items']))


def test_split_then_assemble_is_identity(tmp_path):
    assert es.load(write(tmp_path, es.split(DOC)))[0] == DOC


def test_event_dirs_finds_hijra():
    assert HIJRA in es.event_dirs()


def test_missing_section_file(tmp_path):
    parts = es.split(DOC)
    del parts['sections/cave.json']
    assert any('missing sections/cave.json' in e for e in es.load(write(tmp_path, parts))[2])


def test_stray_section_file(tmp_path):
    parts = es.split(DOC)
    parts['sections/nowhere.json'] = {'items': []}
    assert any('nowhere.json' in e for e in es.load(write(tmp_path, parts))[2])


def test_items_in_event_json_or_section_field_refused(tmp_path):
    parts = es.split(DOC)
    parts['sections/exit.json']['items'][0]['section'] = 'cave'
    parts['event.json']['items'] = []
    errs = es.load(write(tmp_path, parts))[2]
    assert any('no "section" field' in e for e in errs) and any('items belong in' in e for e in errs)


def test_schema_error_names_the_section_file(tmp_path):
    parts = es.split(DOC)
    parts['sections/road.json']['items'][0]['layer'] = 'sahih'
    errs = check(write(tmp_path, parts))
    assert errs and 'sections/road.json' in errs[0]


PRE_SPLIT = '3108b5a'  # last commit with the single content/events/hijra/hijra.json


def test_report_reads_a_base_written_before_the_split():
    try:
        subprocess.run(['git', 'cat-file', '-e', PRE_SPLIT], cwd=es.ROOT, capture_output=True, check=True)
    except (subprocess.CalledProcessError, OSError):
        return  # shallow clone or no git
    before = rr.event_at_base(PRE_SPLIT, 'content/events/hijra')
    assert before and len(before['items']) == 37 and before['event']['id'] == 'hijra'
    assert rr.event_at_base(PRE_SPLIT, 'content/events/no-such-event') is None  # new event: nothing to compare
