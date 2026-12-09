#!/usr/bin/env python3
"""Source texts for quote verification (no network unless you run `fetch`).

    python tools/source_text.py fetch      # download pinned texts into content/sources/_import/, verify sha256

The text itself is never committed (see content/sources/sources.json). Pages are keyed (vol, page) of the PRINTED
edition. OpenITI format: a `PageVxxPyyy` marker closes page yyy; `#`, `~~`, `###` are line markup; `msNNN` are milestones."""
import hashlib, json, os, re, sys, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arabic_normalize import normalize  # noqa: E402

REGISTRY = os.path.join(ROOT, 'content', 'sources', 'sources.json')
IMPORT_DIR = os.path.join(ROOT, 'content', 'sources', '_import')
_MARKER = re.compile(r'(PageV\d+P\d+)')
_LINE_MARKUP = re.compile(r'(?m)^(?:###\s*\|*|#|~~)\s*')
_MILESTONE = re.compile(r'\bms\d+\b')
ELLIPSIS = re.compile(r'…|\.\.\.')


def registry():
    with open(REGISTRY, encoding='utf-8') as f:
        return {s['id']: s for s in json.load(f)['sources']}


def local_path(src):
    return os.path.join(IMPORT_DIR, f"{src['id']}.{src['edition']}.txt")


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()


def fetch(src):
    os.makedirs(IMPORT_DIR, exist_ok=True)
    dest = local_path(src)
    if not (os.path.exists(dest) and sha256(dest) == src['sha256']):
        part = dest + '.part'
        urllib.request.urlretrieve(src['url'], part)
        got = sha256(part)
        if got != src['sha256']:
            os.remove(part)
            raise SystemExit(f"{src['id']}: sha256 mismatch ({got}); registry pins {src['sha256']}")
        os.replace(part, dest)
    return dest


def parse_openiti(text):
    """{(vol, page): normalized page text}."""
    body = text.split('#META#Header#End#', 1)[-1]
    pages, buf = {}, []
    for tok in _MARKER.split(body):
        m = re.fullmatch(r'PageV(\d+)P(\d+)', tok)
        if m:
            pages[(int(m[1]), int(m[2]))] = normalize(_MILESTONE.sub(' ', ' '.join(buf)))
            buf = []
        else:
            buf.append(_LINE_MARKUP.sub('', tok))
    return pages


def load(source_id):
    """Pages of a fetched source, or None when it has not been fetched (validator then skips quote checks)."""
    src = registry().get(source_id)
    if not src or not os.path.exists(local_path(src)):
        return None
    if sha256(local_path(src)) != src['sha256']:
        raise SystemExit(f"{local_path(src)} does not match the pinned sha256: run `python tools/source_text.py fetch`")
    with open(local_path(src), encoding='utf-8') as f:
        return parse_openiti(f.read())


def fragments(quote):
    """A quote with elisions («…») becomes ordered fragments."""
    return [f for f in (normalize(x) for x in ELLIPSIS.split(quote)) if f]


def _in_order(frags, txt):
    i = 0
    for f in frags:
        j = txt.find(f, i)
        if j < 0:
            return False
        i = j + len(f)
    return True


def locate(quote, pages, cited):
    """'ok' if the quote is on the cited page(s); 'spills' if it runs onto the page after; else 'missing'.
    Returns (verdict, pages where it was found when missing)."""
    frags = fragments(quote)
    if not frags:
        return 'missing', []
    vol = cited[0][0]
    text = ' '.join(pages.get(c, '') for c in cited)
    if _in_order(frags, text):
        return 'ok', []
    nxt = (vol, max(p for _, p in cited) + 1)
    if _in_order(frags, text + ' ' + pages.get(nxt, '')):
        return 'spills', [nxt]
    return 'missing', [k for k, t in pages.items() if _in_order(frags, t)][:3]


if __name__ == '__main__':
    if sys.argv[1:] != ['fetch']:
        raise SystemExit(__doc__)
    for s in registry().values():
        print('ok  ', os.path.relpath(fetch(s), ROOT))
