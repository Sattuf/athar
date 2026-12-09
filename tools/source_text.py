#!/usr/bin/env python3
"""Source texts for quote verification (no network unless you run `fetch`).

    python tools/source_text.py fetch      # download pinned texts into content/sources/_import/, verify sha256
    python tools/source_text.py import-witness asriyya <folder>   # copy your own copy of another edition (local only)

The text itself is never committed (see content/sources/sources.json). Pages are keyed (vol, page) of the PRINTED
edition. OpenITI format: a `PageVxxPyyy` marker closes page yyy; `#`, `~~`, `###` are line markup; `msNNN` are milestones."""
import hashlib, json, os, re, sys, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arabic_normalize as _AN  # noqa: E402
from arabic_normalize import normalize  # noqa: E402

REGISTRY = os.path.join(ROOT, 'content', 'sources', 'sources.json')
IMPORT_DIR = os.path.join(ROOT, 'content', 'sources', '_import')
_MARKER = re.compile(r'(PageV\d+P\d+)')
_LINE_MARKUP = re.compile(r'(?m)^(?:###\s*\|*|#|~~)\s*')
_MILESTONE = re.compile(r'\bms\d+\b')
ELLIPSIS = re.compile(r'…|\.\.\.')
SEPARATOR = 'PAGE_SEPARATOR'


def registry():
    with open(REGISTRY, encoding='utf-8') as f:
        return {s['id']: s for s in json.load(f)['sources']}


def witnesses():
    """Other editions used as a second witness for quotes: {edition: entry}. Local only (see sources.json)."""
    with open(REGISTRY, encoding='utf-8') as f:
        return {w['edition']: w for w in json.load(f).get('witnesses', [])}


def witness_dir(w):
    return os.path.join(IMPORT_DIR, f"{w['id']}.{w['edition']}")


def import_witness(edition, folder):
    """Copy an author's own copy of a witness edition: the volume files in folder, sorted by name, become
    v1.txt … vN.txt in content/sources/_import/ (git-ignored)."""
    w = witnesses().get(edition)
    if not w:
        raise SystemExit(f"unknown witness {edition!r}: {', '.join(witnesses())}")
    files = sorted(p for p in (os.path.join(folder, n) for n in os.listdir(folder))
                   if os.path.isfile(p) and p.lower().endswith(('.doc', '.txt')))
    if len(files) != w['vols']:
        raise SystemExit(f"expected {w['vols']} volume files (.doc/.txt with {SEPARATOR}) in {folder}, found {len(files)}")
    out = witness_dir(w)
    os.makedirs(out, exist_ok=True)
    for n, path in enumerate(files, 1):
        with open(path, encoding='utf-8', errors='replace') as f:
            text = f.read()
        if SEPARATOR not in text:
            raise SystemExit(f'{path}: no {SEPARATOR}: not the expected OCR text')
        with open(os.path.join(out, f'v{n}.txt'), 'w', encoding='utf-8', newline='\n') as f:
            f.write(text)
    return out


def parse_ocr_pages(volumes):
    """{(vol, page): normalized text} from [volume text]; page n is the n-th part between separators."""
    return {(v, n): normalize(part) for v, text in enumerate(volumes, 1)
            for n, part in enumerate(text.split(SEPARATOR), 1)}


def load_witness(edition):
    """Pages of an imported witness, or None when this author has not imported it."""
    w = witnesses().get(edition)
    if not w:
        return None
    paths = [os.path.join(witness_dir(w), f'v{n}.txt') for n in range(1, w['vols'] + 1)]
    if not all(os.path.exists(p) for p in paths):
        return None
    vols = []
    for p in paths:
        with open(p, encoding='utf-8') as f:
            vols.append(f.read())
    return parse_ocr_pages(vols)


def find_all(quote, pages, limit=20):
    """[(vol, page)] where the quote is in pages (a match across a page break counts on its first page)."""
    frags = fragments(quote)
    if not frags:
        return []
    keys, out = sorted(pages), []
    for i, k in enumerate(keys):
        nxt = keys[i + 1] if i + 1 < len(keys) and keys[i + 1] == (k[0], k[1] + 1) else None
        if _in_order(frags, pages[k]) or (  # across the break only when it is on neither page alone
                nxt and not _in_order(frags, pages[nxt])
                and _in_order(frags, pages[k] + ' ' + pages[nxt])):
            out.append(k)
            if len(out) >= limit:
                break
    return out


def find_anywhere(quote, pages):
    """(vol, page) of the first place the quote is in pages, or None."""
    hits = find_all(quote, pages, limit=1)
    return hits[0] if hits else None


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


def parse_openiti_raw(text):
    """{(vol, page): page text as printed (with harakat), markup and milestones removed}."""
    body = text.split('#META#Header#End#', 1)[-1]
    pages, buf = {}, []
    for tok in _MARKER.split(body):
        m = re.fullmatch(r'PageV(\d+)P(\d+)', tok)
        if m:
            pages[(int(m[1]), int(m[2]))] = _MILESTONE.sub(' ', ' '.join(buf))
            buf = []
        else:
            buf.append(_LINE_MARKUP.sub('', tok))
    return pages


def parse_openiti(text):
    """{(vol, page): normalized page text}."""
    return {k: normalize(v) for k, v in parse_openiti_raw(text).items()}


def normalize_map(raw):
    """(normalize(raw), idx) where idx[i] is the position in raw of normalized char i, so a match found in the
    normalized text can be highlighted in the printed one. Must stay equal to normalize() (tested)."""
    out, idx = [], []
    for i, ch in enumerate(raw):
        if _AN._TASHKEEL.match(ch) or ch == _AN._TATWEEL:
            continue
        ch = ch.translate(_AN._MAP)
        if ch == 'ﷺ' or _AN._PUNCT.match(ch) or _AN._SPACES.match(ch):
            ch = ' '
        for c in ch.lower():
            if c == ' ' and (not out or out[-1] == ' '):
                continue
            out.append(c)
            idx.append(i)
    if out and out[-1] == ' ':
        out.pop()
        idx.pop()
    return ''.join(out), idx


def _read(source_id):
    src = registry().get(source_id)
    if not src or not os.path.exists(local_path(src)):
        return None
    if sha256(local_path(src)) != src['sha256']:
        raise SystemExit(f"{local_path(src)} does not match the pinned sha256: run `python tools/source_text.py fetch`")
    with open(local_path(src), encoding='utf-8') as f:
        return f.read()


def load(source_id):
    """Pages of a fetched source, or None when it has not been fetched (validator then skips quote checks)."""
    text = _read(source_id)
    return None if text is None else parse_openiti(text)


def load_raw(source_id):
    """Printed pages of a fetched source (for the review report), or None."""
    text = _read(source_id)
    return None if text is None else parse_openiti_raw(text)


def fragments(quote):
    """A quote with elisions («…») becomes ordered fragments."""
    return [f for f in (normalize(x) for x in ELLIPSIS.split(quote)) if f]


def spans(frags, txt):
    """Positions [(start, end)] of the fragments found in order in txt, or None."""
    out, i = [], 0
    for f in frags:
        j = txt.find(f, i)
        if j < 0:
            return None
        out.append((j, j + len(f)))
        i = j + len(f)
    return out


def _in_order(frags, txt):
    return spans(frags, txt) is not None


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
    args = sys.argv[1:]
    if args[:1] == ['import-witness'] and len(args) == 3:
        print('ok  ', os.path.relpath(import_witness(args[1], args[2]), ROOT))
    elif args == ['fetch']:
        for s in registry().values():
            print('ok  ', os.path.relpath(fetch(s), ROOT))
    else:
        raise SystemExit(__doc__)
