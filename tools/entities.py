"""Shared entities (ADR-0009): one person per content/people/<slug>.json, one place per content/places/<slug>.json.
Events reference them by id; the id never changes and the file name is the id without its prefix."""
import glob, json, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTENT = os.path.join(ROOT, 'content')
KINDS = {'people': 'person.', 'places': 'place.'}

with open(os.path.join(CONTENT, 'schema', 'entity.schema.json'), encoding='utf-8') as _f:
    SCHEMA = json.load(_f)


def load(content_root=CONTENT):
    """({id: entity}, [errors]). Errors: unreadable file, wrong folder, file name that does not match the id."""
    out, errs = {}, []
    for kind, prefix in KINDS.items():
        for path in sorted(glob.glob(os.path.join(content_root, kind, '*.json'))):
            rel = os.path.relpath(path, content_root).replace(os.sep, '/')
            try:
                with open(path, encoding='utf-8') as f:
                    e = json.load(f)
            except (OSError, ValueError) as x:
                errs.append(f'{rel}: {x}')
                continue
            eid = e.get('id', '')
            if not eid.startswith(prefix):
                errs.append(f'{rel}: id {eid!r} must start with {prefix!r} in {kind}/')
                continue
            if os.path.basename(path) != eid[len(prefix):] + '.json':
                errs.append(f'{rel}: file name must be {eid[len(prefix):]}.json (the id never changes)')
                continue
            e['_file'] = rel
            out[eid] = e
    return out, errs


def check(entities):
    """Content rules for entity files (schema + rules the schema cannot say)."""
    import jsonschema
    v = jsonschema.Draft202012Validator(SCHEMA)
    errs = []
    for eid, e in sorted(entities.items()):
        body = {k: x for k, x in e.items() if k != '_file'}
        for x in v.iter_errors(body):
            errs.append(f"{e['_file']}: schema: {x.message}")
        if e.get('status') == 'approved' and not e.get('reviewed_by'):
            errs.append(f"{e['_file']}: approved without reviewed_by [CONTENT-POLICY]")
        if eid.startswith('place.'):
            has = e.get('coords') is not None
            if has and not e.get('coords_source'):
                errs.append(f"{e['_file']}: coords without coords_source")
            if has == (e.get('coords_status') == 'to_research'):
                errs.append(f"{e['_file']}: coords_status must be to_research exactly when coords is null")
    return errs
