"""Every chapter of the Sira is complete: an adult version (sourced narrations, lessons) and a kids' version (story,
moral, quiz), nothing empty, nothing unsourced, no placeholder text anywhere in the content."""
import os, sys
import pytest
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
import event_source
from validate_content import PLACEHOLDER, _strings, check_story_and_lessons

EVENTS = [event_source.load(f)[0] for f in event_source.event_dirs()]


def test_the_whole_sira_is_there():
    assert len(EVENTS) >= 26
    keys = [d['event']['sort_key'] for d in EVENTS]
    assert len(set(keys)) == len(keys)
    ids = {d['event']['id'] for d in EVENTS}
    assert {'mawlid', 'mabath', 'hijra', 'badr', 'fath', 'wada', 'wafat'} <= ids   # birth, revelation, hijra, battles, conquest, farewell, death


@pytest.mark.parametrize('d', EVENTS, ids=lambda d: d['event']['id'])
def test_adult_version_complete_and_sourced(d):
    assert d['event']['title'].strip() and d['event']['summary'].strip()
    assert d['items'], 'no narrations'
    for it in d['items']:
        assert it['text'].strip() and it['quote'].strip(), it['id']
        assert it['refs'] and all(r['book'] and r['vol'] and r['page'] for r in it['refs']), f"{it['id']}: no reference"
        assert it['layer'] in ('ishaq', 'hisham', 'poetry', 'aqwal')
    assert len(d['lessons']) >= 2 and all(l['text'].strip() and l['items'] for l in d['lessons'])


@pytest.mark.parametrize('d', EVENTS, ids=lambda d: d['event']['id'])
def test_kids_version_complete(d):
    assert len(d['scenes']) >= 4
    for sc in d['scenes']:
        assert all(sc['text'][lvl].strip() for lvl in ('young', 'kids', 'teen')), sc['id']
        assert sc['events'], f"{sc['id']}: a scene must point at its narrations"
    ks = d['kids_story']
    assert ks['moral']['text'].strip()
    assert len(ks['quiz']) >= 3
    assert check_story_and_lessons(d, {i['id'] for i in d['items']}) == []


@pytest.mark.parametrize('d', EVENTS, ids=lambda d: d['event']['id'])
def test_no_placeholder_text(d):
    assert [t for t in _strings(d) if PLACEHOLDER.search(t)] == []


def test_placeholder_rule_catches_the_usual_suspects():
    for bad in ['TODO: write', 'Lorem ipsum dolor', 'نص تجريبي', 'سيتم لاحقًا', 'tbd']:
        assert PLACEHOLDER.search(bad), bad
    assert not PLACEHOLDER.search('خرج رسول الله ﷺ إلى الطائف')


def test_every_picture_has_a_prompt_and_images_needed_is_current():
    import images_needed
    from validate_content import ART_KINDS
    assert ART_KINDS <= set(images_needed.ART)
    assert {d['event']['id'] for d in EVENTS} <= set(images_needed.HERO)
    import re
    for prompt in [*images_needed.ART.values(), *images_needed.HERO.values()]:
        positive = re.sub(r'\b(?:without|no) \w+', '', prompt.lower())   # "camels without riders" names a ban, not a figure
        assert not any(w in positive for w in ('man ', 'woman', 'person', 'people', 'rider', 'prophet', 'face')), prompt
    assert images_needed.main(['--check']) == 0


def test_every_person_has_a_lineage_quoted_on_its_page():
    import copy, entities, source_text
    from validate_content import check_lineage
    people, _ = entities.load()
    people = {k: v for k, v in people.items() if k.startswith('person.')}
    assert people and all(p.get('lineage') for p in people.values()), [k for k, p in people.items() if not p.get('lineage')]
    pages = source_text.load('ibn-hisham')
    if pages is None:
        pytest.skip('source not fetched')
    assert check_lineage(people, lambda b: pages) == []
    wrong = copy.deepcopy(people['person.abubakr']); wrong['lineage']['ref']['page'] = 10
    assert 'not found on 1/10' in ' '.join(check_lineage({'person.abubakr': wrong}, lambda b: pages))


def test_lineage_reaches_the_pack(tmp_path):
    import sqlite3
    from build_pack import build
    p, _ = build(os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), 'content/events/hijra'),
                 str(tmp_path), '0.0.0-test', True)
    db = sqlite3.connect(p)
    kind, quote, vol, page = db.execute("SELECT kind, quote, vol, page FROM person_lineage WHERE person_id='person.abubakr'").fetchone()
    assert kind == 'nasab' and quote.startswith('أبو بكر بن أبي قحافة') and (vol, page) == (1, 249)
