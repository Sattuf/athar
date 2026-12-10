#!/usr/bin/env python3
"""Author's helper: paste a quote from the book, get its page, a suggested layer and a draft item.

    python tools/author.py find "لا تعجل لعل الله يجعل لك صاحبا"
    python tools/author.py add hijra exit "<quote>" --text "<our wording>" [--layer ishaq] [--page 1/481] [--write]
    python tools/author.py check hijra

find  every place the quote is in the edition (vol/page, both pages when it runs over), and for each a suggested
      layer: the last «قال ابن إسحاق» / «قال ابن هشام» before it, or poetry when it is a verse.
add   a draft item for a section: next free id, refs with the Shamela link, suggested layer, people/places named in
      the text or quote. Prints it; --write appends it to content/events/<event>/sections/<section>.json.
check items whose layer differs from the nearest marker before their quote (aqwal excluded): questions for the
      reviewer, not errors; the marker can be right and the item wrong, or the passage more subtle than a marker.

Everything it suggests is a suggestion: the layer is read from the nearest marker and the author confirms it
against the page; `aqwal` (several opinions) is never guessed, the author decides it. The item is always
status draft: only the sharia reviewer approves (AGENTS.md rule 2). Needs the source: python tools/source_text.py fetch"""
import argparse, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import source_text  # noqa: E402
import entities as ents  # noqa: E402
import event_source  # noqa: E402
from arabic_normalize import normalize  # noqa: E402
from validate_content import NO_SALAWAT  # noqa: E402

ROOT = event_source.ROOT
BOOK = 'ibn-hisham'
MARKERS = {'ishaq': ('قال ابن اسحاق', 'قال ابن اسحق'), 'hisham': ('قال ابن هشام',)}
LOOKBACK = 3  # pages searched backwards for the narrator's marker
VERSE = '...'  # OpenITI separates the two halves of a verse with " ... "
LAYER_AR = {'ishaq': 'قال ابن إسحاق', 'hisham': 'قال ابن هشام', 'poetry': 'شعر', 'aqwal': 'فيه أقوال', None: 'غير معروفة'}


class Book:
    """The fetched edition: printed pages (raw) and their normalized text, in page order."""

    def __init__(self, raw):
        self.raw = raw
        self.keys = sorted(raw)
        self.norm = {k: normalize(v) for k, v in raw.items()}

    @classmethod
    def load(cls, book=BOOK):
        raw = source_text.load_raw(book)
        if raw is None:
            raise SystemExit('source not fetched: python tools/source_text.py fetch')
        return cls(raw)

    def find(self, quote, limit=30):
        """[(vol, first page, last page)] where the quote is, a page or two consecutive pages."""
        frags = source_text.fragments(quote)
        if not frags:
            return []
        out = []
        for i, k in enumerate(self.keys):
            if source_text.spans(frags, self.norm[k]):
                out.append((k[0], k[1], k[1]))
            elif i + 1 < len(self.keys) and self.keys[i + 1] == (k[0], k[1] + 1):
                nxt = self.keys[i + 1]
                if source_text.spans(frags, self.norm[k] + ' ' + self.norm[nxt]) and \
                        not source_text.spans(frags, self.norm[nxt]):
                    out.append((k[0], k[1], nxt[1]))
            if len(out) >= limit:
                break
        return out

    def layer(self, quote, at):
        """Suggested layer for the quote found at (vol, first, last): poetry when it is a verse, else the narrator of
        the last marker before it (searching LOOKBACK pages back), else None."""
        vol, first, last = at
        keys = [(vol, p) for p in range(first - LOOKBACK, last + 1) if (vol, p) in self.raw]
        raw = ' '.join(self.raw[k] for k in keys)
        norm, idx = source_text.normalize_map(raw)
        lead = len(normalize(' '.join(self.raw[k] for k in keys if k[1] < first)))
        pos, found = lead, []
        for frag in source_text.fragments(quote):  # in order, starting on the quote's first page
            j = norm.find(frag, pos)
            if j < 0:
                return None
            found.append((j, j + len(frag)))
            pos = j + len(frag)
        start, end = found[0][0], found[-1][1]
        a, b = idx[start], idx[end - 1] + 1
        if VERSE in raw[max(a - 6, 0):b + 6]:  # a verse, or one half of it
            return 'poetry'
        best, layer = -1, None
        for name, marks in MARKERS.items():
            for m in marks:
                j = norm.rfind(m, 0, start + 1)
                while j >= 0 and not _opens(raw, idx[j + len(m) - 1] + 1):
                    j = norm.rfind(m, 0, j)
                if j > best:
                    best, layer = j, name
        return layer


def _opens(raw, end):
    """A narrator marker opens a passage when a colon or comma follows it («قال ابن هشام: …»); an aside such as
    «فيما قال ابن هشام» inside the other narrator's text does not."""
    rest = raw[end:end + 3].lstrip()
    return rest[:1] in (':', '،', ',')


def shamela_url(vol, page, refs):
    """Link for a page, when the existing refs of this book give one consistent page offset for the volume."""
    offs = {int(r['url'].rsplit('/', 1)[1]) - r['page'] for r in refs
            if r.get('url') and r['vol'] == vol and r['book'] == BOOK and r['url'].rsplit('/', 1)[1].isdigit()}
    if len(offs) != 1:
        return None
    base = next(r['url'].rsplit('/', 1)[0] for r in refs if r.get('url') and r['vol'] == vol)
    return f'{base}/{page + offs.pop()}'


def all_refs(doc):
    return [r for x in doc['items'] + doc.get('poems', []) for r in x['refs']] + doc['event'].get('summary_refs', [])


def next_id(doc, section):
    """Next free id: continue the numbering of the section's last item (5.10 → 5.11); a new section gets the next
    whole number. Never reuses an id present in the event (IDs are forever, AGENTS.md rule 10)."""
    ids = {it['id'] for it in doc['items']}
    mine = [it['id'] for it in doc['items'] if it['section'] == section]
    nums = lambda i: tuple(int(x) for x in i.split('.')) if re.fullmatch(r'\d+(\.\d+)*', i) else None
    if mine and nums(mine[-1]):
        head = mine[-1].rsplit('.', 1)[0]
        n = max(nums(i)[-1] for i in ids if nums(i) and i.rsplit('.', 1)[0] == head) + 1
        new = f'{head}.{n}'
    else:
        top = max((nums(i)[0] for i in ids if nums(i)), default=0) + 1
        new = f'{top}.1'
    assert new not in ids
    return new


_KUNYA = re.compile(r'(?<!\S)(?:ابي|ابا)(?=\s)')  # أبو / أبي / أبا are one word in three grammatical cases
_PATRONYM = ('بن', 'ابن', 'بنت', 'بيت')
_CLITICS = 'وفبلك'  # one attached letter: و ف ب ل ك


def _key(text):
    return f" {_KUNYA.sub('ابو', normalize(text))} "


def name_keys(e):
    """How an entity is written in running text: its name and other names; the kunya alone («أبو بكر»); the first
    name of «X بن Y» when it is long enough not to be a common word (علي = على after normalisation)."""
    keys = set()
    for n in [e['name']] + e.get('aka', []):
        for part in n.split('،'):
            k = _key(part).strip()
            if not k:
                continue
            keys.add(k)
            w = k.split()
            if len(w) >= 2 and w[0] in ('ابو', 'ام'):
                keys.add(' '.join(w[:2]))
            if len(w) >= 3 and w[1] in ('بن', 'بنت') and len(w[0]) >= 4:
                keys.add(w[0])
            if e['id'].startswith('place.') and len(w) >= 4:  # «بيت أبي بكر وخوخته» is written «بيت أبي بكر»
                keys.add(' '.join(w[:3]))
    return keys


def named(text, ids, entities):
    """Entity ids (from the event's list) whose name appears in the text. A kunya preceded by بن / بنت / بيت is part
    of someone else's name or a place («أسماء بنت أبي بكر»), so it does not count."""
    t = _key(text)
    bare = ' ' + ' '.join(w[1:] if len(w) >= 4 and w[0] in _CLITICS else w for w in t.split()) + ' '  # «بقباء»
    out = []
    for x in ids:
        e = entities.get(x)
        if not e:
            continue
        for k in name_keys(e):
            hits = []
            for txt in (t, bare):
                found = [m.start() for m in re.finditer(re.escape(f' {k} '), txt)]
                if k.startswith(('ابو ', 'ام ')):
                    found = [h for h in found if txt[:h].split()[-1:] not in [[p] for p in _PATRONYM]]
                hits += found
            if hits:
                out.append(x)
                break
    return out


def draft(doc, section, quote, text, at, layer, entities):
    vol, first, last = at
    refs = []
    for p in range(first, last + 1):
        r = {'book': BOOK, 'edition': doc['source']['edition'], 'vol': vol, 'page': p}
        url = shamela_url(vol, p, all_refs(doc))
        if url:
            r['url'] = url
        refs.append(r)
    it = {'id': next_id(doc, section), 'text': text, 'quote': quote, 'layer': layer, 'refs': refs, 'status': 'draft'}
    for kind in ('people', 'places'):
        found = named(text + ' ' + quote, doc[kind], entities)
        if found:
            it[kind] = found
    return it


def warnings(it):
    out = []
    if NO_SALAWAT.search(it['text']):
        out.append('نصّنا: بعد «النبي» أو «رسول الله» يلزم ﷺ')
    if not it['layer']:
        out.append('لم أجد «قال ابن إسحاق» أو «قال ابن هشام» قبل الاقتباس: حدّد الطبقة بـ --layer')
    return out


def layer_diffs(doc, book):
    """[(item id, layer in the file, suggested layer, where)] for items whose layer differs from the suggestion."""
    out = []
    for it in doc['items']:
        if it['layer'] == 'aqwal':
            continue
        cited = {(r['vol'], r['page']) for r in it['refs'] if r['book'] == BOOK}
        at = next((h for h in book.find(it['quote']) if (h[0], h[1]) in cited), None)
        guess = book.layer(it['quote'], at) if at else None
        if at and guess != it['layer']:
            out.append((it['id'], it['layer'], guess, at))
    return out


def where_text(at):
    vol, a, b = at
    return f'ج{vol} ص{a}' + (f'–{b}' if b != a else '')


def main(argv, book=None, out=sys.stdout, events_root=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = ap.add_subparsers(dest='cmd', required=True)
    f = sub.add_parser('find')
    f.add_argument('quote')
    a = sub.add_parser('add')
    a.add_argument('event')
    a.add_argument('section')
    a.add_argument('quote')
    a.add_argument('--text', required=True, help='our wording (ﷺ after the Prophet)')
    a.add_argument('--layer', choices=['ishaq', 'hisham', 'poetry', 'aqwal'])
    a.add_argument('--page', help='vol/page when the quote is in more than one place, e.g. 1/481')
    a.add_argument('--write', action='store_true')
    c = sub.add_parser('check')
    c.add_argument('event')
    x = ap.parse_args(argv)
    book = book or Book.load()
    if x.cmd == 'check':
        doc, _, errs = event_source.load(os.path.join(events_root or os.path.join(ROOT, 'content', 'events'), x.event))
        if errs:
            raise SystemExit('\n'.join(errs))
        diffs = layer_diffs(doc, book)
        for iid, have, guess, at in diffs:
            print(f'{iid}\t{where_text(at)}\tفي الملف: {LAYER_AR[have]}\tأقرب علامة: {LAYER_AR[guess]}', file=out)
        print(f'{len(diffs)} اختلاف', file=out)
        return 0
    hits = book.find(x.quote)

    if x.cmd == 'find':
        if not hits:
            print('غير موجود في الكتاب (بعد التطبيع). راجع النص حرفًا حرفًا، واستعمل «…» لما حذفته.', file=out)
            return 1
        for h in hits:
            print(f'{where_text(h)}\tالطبقة المقترحة: {LAYER_AR[book.layer(x.quote, h)]}', file=out)
        return 0

    folder = os.path.join(events_root or os.path.join(ROOT, 'content', 'events'), x.event)
    doc, _, errs = event_source.load(folder)
    if errs:
        raise SystemExit('\n'.join(errs))
    if x.section not in {s['id'] for s in doc['sections']}:
        raise SystemExit(f"unknown section {x.section}: {', '.join(s['id'] for s in doc['sections'])}")
    if x.page:
        v, p = (int(n) for n in x.page.split('/'))
        hits = [h for h in hits if h[0] == v and h[1] <= p <= h[2]]
    if not hits:
        raise SystemExit('the quote is not in the book' + (f' on {x.page}' if x.page else ''))
    if len(hits) > 1:
        raise SystemExit('the quote is in several places; choose one with --page: '
                         + ', '.join(f'{h[0]}/{h[1]}' for h in hits))
    entities, _ = ents.load()
    it = draft(doc, x.section, x.quote, x.text, hits[0], x.layer or book.layer(x.quote, hits[0]), entities)
    print(json.dumps(it, ensure_ascii=False, indent=1), file=out)
    for w in warnings(it):
        print('تنبيه: ' + w, file=out)
    if x.write:
        if not it['layer']:
            raise SystemExit('not written: no layer (pass --layer)')
        path = os.path.join(folder, event_source.SECTIONS_DIR, f'{x.section}.json')
        with open(path, encoding='utf-8') as fh:
            part = json.load(fh)
        part['items'].append(it)
        with open(path, 'w', encoding='utf-8', newline='\n') as fh:
            fh.write(json.dumps(part, ensure_ascii=False, indent=1) + '\n')
        print(f'أُضيفت {it["id"]} إلى {event_source._display(path)}، ثم: python tools/validate_content.py', file=out)
    return 0


if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    sys.exit(main(sys.argv[1:]))
