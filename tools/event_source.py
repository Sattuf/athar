#!/usr/bin/env python3
"""An event on disk is a folder; every tool sees one assembled document (same shape as event.schema.json).

    content/events/<id>/event.json            event, source, sections (their order), route, scenes, poems,
                                              people, places, kids_rules: everything except the items
    content/events/<id>/sections/<sid>.json   {"items": [...]}: the items of section <sid>, in order, without a
                                              "section" field (the file name says it)

Items are assembled in the order of event.json's sections. A single assembled JSON file (no event.json) is still
accepted: tests use it, and so does the comparison with a base revision written before the split.

    python tools/event_source.py content/events/hijra      # print the assembled document"""
import glob, json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EVENT_FILE = 'event.json'
SECTIONS_DIR = 'sections'


def fs_reader(folder):
    def read(rel):
        p = os.path.join(folder, rel)
        if not os.path.exists(p):
            return None
        with open(p, encoding='utf-8') as f:
            return f.read()
    return read


def assemble(read, listing=()):
    """(doc, where, errors). read(rel) -> text or None, rel relative to the event folder. listing: the section files
    present, to catch stray ones. where[i] is the file item i came from."""
    errs, where = [], []
    head = read(EVENT_FILE)
    if head is None:
        return None, [], [f'missing {EVENT_FILE}']
    try:
        doc = json.loads(head)
    except ValueError as x:
        return None, [], [f'{EVENT_FILE}: {x}']
    if 'items' in doc:
        errs.append(f'{EVENT_FILE}: items belong in {SECTIONS_DIR}/<section>.json')
    items = []
    sids = [s.get('id') for s in doc.get('sections', [])]
    for sid in sids:
        rel = f'{SECTIONS_DIR}/{sid}.json'
        text = read(rel)
        if text is None:
            errs.append(f'section {sid}: missing {rel}')
            continue
        try:
            part = json.loads(text)
        except ValueError as x:
            errs.append(f'{rel}: {x}')
            continue
        if not isinstance(part, dict) or set(part) != {'items'} or not isinstance(part['items'], list):
            errs.append(f'{rel}: must be {{"items": [...]}}')
            continue
        for it in part['items']:
            if isinstance(it, dict) and 'section' in it:
                errs.append(f"{rel}: item {it.get('id')}: no \"section\" field here (the file name is the section)")
                continue
            if isinstance(it, dict):  # keep id first, then section, as in the schema's examples
                it = {'id': it.get('id'), 'section': sid, **{k: v for k, v in it.items() if k != 'id'}}
            items.append(it)
            where.append(rel)
    for rel in listing:
        if rel.removeprefix(f'{SECTIONS_DIR}/').removesuffix('.json') not in sids:
            errs.append(f'{rel}: no section with this id in {EVENT_FILE}')
    doc['items'] = items
    return doc, where, errs


def load(path):
    """(doc, where, errors) for an event folder, its event.json, or a single assembled JSON file."""
    if os.path.isdir(path) or os.path.basename(path) == EVENT_FILE:
        folder = path if os.path.isdir(path) else os.path.dirname(path)
        listing = sorted(os.path.relpath(p, folder).replace(os.sep, '/')
                         for p in glob.glob(os.path.join(folder, SECTIONS_DIR, '*.json')))
        doc, where, errs = assemble(fs_reader(folder), listing)
        rel = _display(folder)
        return doc, [f'{rel}/{w}' for w in where], errs
    try:
        with open(path, encoding='utf-8') as f:
            doc = json.load(f)
    except (OSError, ValueError) as x:
        return None, [], [str(x)]
    return doc, [os.path.basename(path)] * len(doc.get('items', [])), []


def _display(folder):
    """The folder relative to the repo when it is inside it (as authors see it), else as given."""
    a, r = os.path.abspath(folder), os.path.abspath(ROOT)
    inside = os.path.splitdrive(a)[0].lower() == os.path.splitdrive(r)[0].lower() and         os.path.commonpath([a, r]) == r
    return (os.path.relpath(a, r) if inside else a).replace(os.sep, '/')


def event_dirs(root=os.path.join(ROOT, 'content', 'events')):
    return sorted(os.path.dirname(p) for p in glob.glob(os.path.join(root, '*', EVENT_FILE)))


def split(doc):
    """{rel path: document} for writing an assembled document as a folder (the inverse of assemble)."""
    out = {EVENT_FILE: {k: v for k, v in doc.items() if k != 'items'}}
    for s in doc['sections']:
        out[f"{SECTIONS_DIR}/{s['id']}.json"] = {'items': [
            {k: v for k, v in it.items() if k != 'section'} for it in doc['items'] if it['section'] == s['id']]}
    return out


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    d, _, e = load(sys.argv[1])
    if e:
        raise SystemExit('\n'.join(e))
    sys.stdout.reconfigure(encoding='utf-8')
    print(json.dumps(d, ensure_ascii=False, indent=1))
