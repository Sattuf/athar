#!/usr/bin/env python3
"""Review report for the sharia reviewer: each narration next to its source page, the quote highlighted on it.

    python tools/review_report.py [content/events/<id> ...] [--out build/review] [--base origin/main]

Writes <out>/<event-id>.html (open in any browser, works offline) and <out>/summary.md (CI puts it on the PR's
check page). --base marks what this change added or edited, so the reviewer starts there.
The page excerpt is a window around the quote, not the whole page; the full page is one click away on Shamela."""
import html, json, os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import source_text  # noqa: E402
import entities as ents  # noqa: E402
import event_source  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CONTEXT = 300  # printed characters shown before and after the quote
PAGE_BREAK = ' '
LAYERS = {'ishaq': 'قال ابن إسحاق', 'hisham': 'قال ابن هشام', 'poetry': 'شعر', 'aqwal': 'فيه أقوال'}
VERDICTS = {'ok': 'في الصفحة المذكورة', 'spills': 'يكمل في الصفحة التالية', 'missing': 'غير موجود في الصفحة',
            'unchecked': 'لم يُتحقق (المصدر غير محمّل)'}
STATUS = {'approved': 'معتمد', 'draft': 'مسودة', 'deprecated': 'متروك'}
E = html.escape


# ---------- matching ----------

def excerpt(quote, raw_pages, cited):
    """(verdict, html excerpt, pages where found when missing). Same verdict as validate_content.check_quotes."""
    if raw_pages is None:
        return 'unchecked', '', []
    vol = cited[0][0]
    nxt = (vol, max(p for _, p in cited) + 1)
    frags = source_text.fragments(quote)
    for keys, verdict in ((list(cited), 'ok'), (list(cited) + [nxt], 'spills')):
        raw = PAGE_BREAK.join(raw_pages.get(k, '') for k in keys)
        norm, idx = source_text.normalize_map(raw)
        found = source_text.spans(frags, norm) if frags else None
        if found:
            marks = [(idx[a], idx[b - 1] + 1) for a, b in found]
            return verdict, _render(raw, keys, marks), ([nxt] if verdict == 'spills' else [])
    where = source_text.locate(quote, {k: source_text.normalize(v) for k, v in raw_pages.items()}, cited)[1]
    return 'missing', '', where


def _render(raw, keys, marks):
    """HTML for the printed text from CONTEXT chars before the first mark to CONTEXT after the last."""
    lo, hi = max(0, marks[0][0] - CONTEXT), min(len(raw), marks[-1][1] + CONTEXT)
    while 0 < lo < marks[0][0] and not raw[lo - 1].isspace():  # whole words only
        lo += 1
    while marks[-1][1] < hi < len(raw) and not raw[hi].isspace():
        hi -= 1
    page_i = raw.count(PAGE_BREAK, 0, lo)
    out = [f'<span class="pg">ص {keys[page_i][1]}</span> ']
    if lo > 0 and raw[lo - 1] != PAGE_BREAK:
        out.append('… ')
    cuts = sorted({lo, hi} | {x for m in marks for x in m if lo <= x <= hi})
    inside = lambda a: any(s <= a < e for s, e in marks)
    for a, b in zip(cuts, cuts[1:]):
        seg = []
        for ch in raw[a:b]:
            if ch == PAGE_BREAK:
                page_i += 1
                seg.append(f' <span class="pg">ص {keys[page_i][1]}</span> ')
            else:
                seg.append(E(ch))
        seg = ''.join(seg)
        out.append(f'<mark>{seg}</mark>' if inside(a) else seg)
    if hi < len(raw):
        out.append(' …')
    return ''.join(out)


# ---------- what changed ----------

def git_text(base, rel):
    """Text of a file at the base revision, or None (new file / no git / no base)."""
    if not base:
        return None
    try:
        out = subprocess.run(['git', 'show', f'{base}:{rel}'], cwd=ROOT, capture_output=True, check=True)
        return out.stdout.decode('utf-8')
    except (subprocess.CalledProcessError, OSError, UnicodeDecodeError):
        return None


def at_base(base, rel):
    """JSON of a file at the base revision, or None."""
    text = git_text(base, rel)
    try:
        return None if text is None else json.loads(text)
    except ValueError:
        return None


def event_at_base(base, folder):
    """The assembled event at the base revision: an event folder, or the single <id>/<id>.json written before
    the split. None when the event is new (or there is no base)."""
    if not base:
        return None
    doc, _, errs = event_source.assemble(lambda rel: git_text(base, f'{folder}/{rel}'))
    if doc is not None and not errs:
        return doc
    return at_base(base, f'{folder}/{folder.rsplit("/", 1)[-1]}.json')


def changes(now, before):
    """{id: 'new'|'edited'} for the items/poems of an event compared with its base version."""
    if before is None:
        return None
    old = {x['id']: x for k in ('items', 'poems') for x in before.get(k, [])}
    out = {}
    for k in ('items', 'poems'):
        for x in now.get(k, []):
            if x['id'] not in old:
                out[x['id']] = 'new'
            elif x != old[x['id']]:
                out[x['id']] = 'edited'
    return out


# ---------- page ----------

CSS = """
:root{--bg:#FBF8F2;--card:#fff;--ink:#2B2620;--muted:#6B6358;--line:#E4DCCB;--accent:#1F5F5B;
--ok:#1E6B3A;--okbg:#E5F2E8;--warn:#7A5300;--warnbg:#FBF0D9;--bad:#9B1C1C;--badbg:#FBE4E4;--mark:#FFE79A}
@media (prefers-color-scheme:dark){:root{--bg:#171512;--card:#211E1A;--ink:#EDE6D8;--muted:#B3AA9A;--line:#3A342C;
--accent:#7CC4BD;--ok:#8FD3A4;--okbg:#1C3324;--warn:#F0C66B;--warnbg:#3A2E14;--bad:#F2A0A0;--badbg:#3D1C1C;--mark:#6B5A12}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.9 "Noto Naskh Arabic",
"Amiri","Segoe UI","Tahoma",sans-serif}main{max-width:1100px;margin:auto;padding:16px}
h1{font-size:26px;margin:8px 0}h2{font-size:21px;margin:32px 0 8px;border-bottom:2px solid var(--line)}
a{color:var(--accent)}.muted{color:var(--muted);font-size:14px}
table{border-collapse:collapse;width:100%;background:var(--card)}td,th{border:1px solid var(--line);padding:4px 8px;
text-align:start;vertical-align:top}th{font-size:14px;color:var(--muted)}
.item{background:var(--card);border:1px solid var(--line);border-radius:10px;margin:12px 0;overflow:hidden}
.item.changed{border-inline-start:6px solid var(--accent)}
.head{display:flex;flex-wrap:wrap;gap:8px;align-items:center;padding:8px 12px;border-bottom:1px solid var(--line);
font-size:14px}.head b{font-size:16px}
.cols{display:grid;grid-template-columns:1fr 1fr}@media (max-width:760px){.cols{grid-template-columns:1fr}}
.cols>div{padding:10px 14px}.cols>div+div{border-inline-start:1px solid var(--line)}
@media (max-width:760px){.cols>div+div{border-inline-start:0;border-top:1px solid var(--line)}}
.label{font-size:13px;color:var(--muted);display:block}.quote{font-size:18px}
.chip{border:1px solid var(--line);border-radius:999px;padding:0 10px;white-space:nowrap}
.v-ok{color:var(--ok);background:var(--okbg)}.v-spills{color:var(--warn);background:var(--warnbg)}
.v-missing{color:var(--bad);background:var(--badbg)}.v-unchecked{color:var(--muted)}
.new,.edited{background:var(--accent);color:var(--bg);border-color:var(--accent)}
mark{background:var(--mark);color:inherit;padding:0 2px;border-radius:3px}
.pg{font-size:12px;color:var(--muted);border:1px solid var(--line);border-radius:4px;padding:0 4px}
.src{font-size:17px}.verse{display:grid;grid-template-columns:1fr 1fr;gap:4px 24px}
"""


def chip(cls, text):
    return f'<span class="chip {cls}">{E(text)}</span>'


def refs_html(refs):
    return ' · '.join(f'<a href="{E(r["url"])}" target="_blank" rel="noopener">ج{r["vol"]} ص{r["page"]}</a>'
                      if r.get('url') else f'ج{r["vol"]} ص{r["page"]}' for r in refs)


def names(ids, entities):
    return '، '.join(E(entities[x]['name']) if x in entities else E(x) for x in ids)


def cited(refs):
    by = {}
    for r in refs:
        by.setdefault(r['book'], []).append((r['vol'], r['page']))
    return by


def layers(v):
    return ' + '.join(LAYERS.get(x, x) for x in (v if isinstance(v, list) else [v]))


def status_html(x):
    s = STATUS.get(x['status'], x['status'])
    return chip('', s + (f' — {x["reviewed_by"]}' if x.get('reviewed_by') else ''))


def witness_hits(d, witness_pages):
    """({item id: {edition: (label, [(vol, page)])}}, {edition: (vol, page) where the event's unambiguous quotes
    are}). A common phrase can be in many places: the report shows the one nearest that centre."""
    wit, hits, centre = source_text.witnesses(), {}, {}
    for ed, pages in witness_pages.items():
        label, single = wit[ed].get('label', ed), []
        for it in d['items']:
            if any(r['book'] == wit[ed]['id'] for r in it['refs']):
                h = source_text.find_all(it['quote'], pages)
                hits.setdefault(it['id'], {})[ed] = (label, h)
                if len(h) == 1:
                    single.append(h[0])
        single.sort()
        centre[ed] = single[len(single) // 2] if single else None
    return hits, centre


def nearest(hits, centre):
    if not hits:
        return None
    if centre is None:
        return hits[0]
    return min(hits, key=lambda k: (k[0] != centre[0], abs(k[1] - centre[1])))


def render_event(path, raw_for, entities, base=None, changed_entities=(), witness_pages=None):
    """witness_pages: {edition: pages} of other editions this author imported (local only; never in CI)."""
    d, _, errs = event_source.load(path)
    if errs:
        raise SystemExit(f'{path}: ' + '; '.join(errs))
    rel = os.path.relpath(path, ROOT).replace(os.sep, '/')
    ch = changes(d, event_at_base(base, rel if os.path.isdir(path) else os.path.dirname(rel)))
    counts = dict.fromkeys(VERDICTS, 0)
    wit_hits, wit_centre = witness_hits(d, witness_pages or {})
    secs = {s['id']: s['title'] for s in d['sections']}
    body, problems = [], []

    for sid, title in secs.items():
        body.append(f'<h2 id="s-{E(sid)}">{E(title)}</h2>')
        for it in (i for i in d['items'] if i['section'] == sid):
            cells, verdicts = [], []
            for book, pp in cited(it['refs']).items():
                v, ex, where = excerpt(it['quote'], raw_for(book), pp)
                counts[v] += 1
                verdicts.append(v)
                if v == 'missing':
                    hint = ('وُجد في: ' + '، '.join(f'ج{a} ص{b}' for a, b in where)) if where else 'لم يوجد في الكتاب'
                    cells.append(f'<p>{E(hint)}</p>')
                    problems.append((it['id'], VERDICTS[v]))
                elif v == 'spills':
                    problems.append((it['id'], VERDICTS[v]))
                cells.append(f'<div class="src">{ex}</div>' if ex else '')
            for ed, (label, hits) in wit_hits.get(it['id'], {}).items():
                loc = nearest(hits, wit_centre[ed])
                text = f'{label}: ج{loc[0]} ص{loc[1]}' + (f' (و{len(hits) - 1} مواضع أخرى)' if len(hits) > 1 else '')                     if loc else ''
                cells.append(f'<p class="muted">{chip("", text) if loc else chip("v-spills", "ليس في " + label)}</p>')
            tag = ch.get(it['id']) if ch else None
            links = ''.join(f'<p><span class="label">{lbl}</span>{names(it[k], entities)}</p>'
                            for k, lbl in (('people', 'الأعلام'), ('places', 'الأماكن')) if it.get(k))
            body.append(
                f'<section class="item{" changed" if tag else ""}" id="i-{E(it["id"])}"><div class="head">'
                f'<b>{E(it["id"])}</b>' + (chip(tag, 'جديد' if tag == 'new' else 'مُعدَّل') if tag else '')
                + chip('', layers(it['layer'])) + status_html(it)
                + ''.join(chip('v-' + v, VERDICTS[v]) for v in verdicts)
                + f'<span class="muted">{refs_html(it["refs"])}</span></div><div class="cols">'
                f'<div><span class="label">نصّنا</span><p>{E(it["text"])}</p>'
                f'<span class="label">الاقتباس</span><p class="quote">«{E(it["quote"])}»</p>{links}</div>'
                f'<div><span class="label">في المصدر</span>{"".join(cells)}</div></div></section>')

    if d.get('poems'):
        body.append('<h2 id="poems">الشعر</h2>')
    for poem in d.get('poems', []):
        rows = []
        for i, v in enumerate(poem['verses'], 1):
            halves = []
            for half in ('sadr', 'ajuz'):
                vs = [excerpt(v[half], raw_for(b), pp)[0] for b, pp in cited(poem['refs']).items()]
                bad = [x for x in vs if x != 'ok']
                halves.append(f'<span>{E(v[half])} '
                              + (chip('v-' + bad[0], 'ليس حرفيًّا في الصفحة') if bad else '') + '</span>')
            rows.append(f'<div class="verse">{"".join(halves)}</div>'
                        + (f'<p class="muted">{chip("", LAYERS["aqwal"])}</p>' if v.get('aqwal') else ''))
        tag = ch.get(poem['id']) if ch else None
        body.append(f'<section class="item{" changed" if tag else ""}" id="i-{E(poem["id"])}"><div class="head">'
                    f'<b>{E(poem["title"])}</b>' + (chip(tag, 'جديد' if tag == 'new' else 'مُعدَّل') if tag else '')
                    + chip('', layers(poem['layer'])) + (status_html(poem) if 'status' in poem else '')
                    + f'<span class="muted">{refs_html(poem["refs"])}</span></div>'
                    f'<div style="padding:10px 14px">{"".join(rows)}<p class="muted">الأبيات غير المطابقة حرفيًّا '
                    'قد تكون اختلاف رواية؛ تُراجَع ولا تُعدّ خطأً تلقائيًّا.</p></div></section>')

    ent_rows = []
    for kind in ('people', 'places'):
        for x in d[kind]:
            e = entities.get(x)
            if not e:
                ent_rows.append(f'<tr><td>{E(x)}</td><td colspan="4">{chip("v-missing", "لا يوجد ملف")}</td></tr>')
                continue
            used = [i['id'] for i in d['items'] if x in i.get(kind, [])]
            extra = (e.get('honorific') or '—') if kind == 'people' else \
                {'to_research': 'الإحداثيات: للبحث', 'approximate': 'تقريبية', 'verified': 'موثّقة'}[e['coords_status']]
            if extra == 'to_review':
                extra = chip('v-spills', 'الترضي: يقرّره المراجع')
            else:
                extra = E(extra)
            ent_rows.append(
                f'<tr><td>{E(e["name"])}' + (chip('edited', 'مُعدَّل') if x in changed_entities else '')
                + (f'<br><span class="muted">{E("، ".join(e["aka"]))}</span>' if e.get('aka') else '')
                + f'</td><td>{extra}</td><td>{status_html(e)}</td><td class="muted">{E(e["_file"])}</td>'
                f'<td class="muted">{E(" ".join(used)) or "—"}</td></tr>')

    to_review = [i['id'] for i in d['items'] if i['status'] != 'approved']
    changed_list = [f'<a href="#i-{E(k)}">{E(k)}</a> ({"جديد" if v == "new" else "مُعدَّل"})'
                    for k, v in (ch or {}).items()]
    head = (
        f'<h1>{E(d["event"]["title"])} — تقرير المراجعة</h1>'
        f'<p class="muted">{E(rel)} · المصدر: {E(d["source"]["title"])} ({E(d["source"]["editors"])})'
        + (f' · مقارنةً بـ {E(base)}' if base else '') + '</p>'
        '<table><tr><th>الحكم على الاقتباسات</th><th>العدد</th></tr>'
        + ''.join(f'<tr><td>{chip("v-" + k, v)}</td><td>{counts[k]}</td></tr>' for k, v in VERDICTS.items())
        + f'</table><p>روايات تنتظر الاعتماد: <b>{len(to_review)}</b> من {len(d["items"])}</p>'
        + (f'<p>ما غيّره هذا الطلب: {"، ".join(changed_list)}</p>' if changed_list else
           ('<p>لم يغيّر هذا الطلب أي رواية.</p>' if ch is not None else ''))
        + (('<p>' + chip('v-missing', 'تحتاج نظرًا') + ' ' + '، '.join(
            f'<a href="#i-{E(i)}">{E(i)}</a>' for i, _ in problems) + '</p>') if problems else '')
        + '<p class="muted">طبقة الرواية من كتاب ابن هشام، وليست حكمًا على صحتها. '
        'المقتطف نافذة حول الاقتباس؛ الصفحة كاملة في الرابط.</p>'
        '<nav>' + ' · '.join(f'<a href="#s-{E(s)}">{E(t)}</a>' for s, t in secs.items())
        + (' · <a href="#poems">الشعر</a>' if d.get('poems') else '') + ' · <a href="#entities">الأعلام والأماكن</a></nav>')
    ents_html = ('<h2 id="entities">الأعلام والأماكن</h2><table><tr><th>الاسم</th><th>الترضي / الإحداثيات</th>'
                 '<th>الحالة</th><th>الملف</th><th>روايات مرتبطة</th></tr>' + ''.join(ent_rows) + '</table>')
    page = (f'<!DOCTYPE html><html lang="ar" dir="rtl"><head><meta charset="utf-8">'
            f'<meta name="viewport" content="width=device-width,initial-scale=1"><title>مراجعة: {E(d["event"]["title"])}'
            f'</title><style>{CSS}</style></head><body><main>{head}{"".join(body)}{ents_html}</main></body></html>')
    summary = {'event': d['event']['id'], 'title': d['event']['title'], 'counts': counts,
               'to_review': len(to_review), 'items': len(d['items']), 'changed': ch, 'problems': problems}
    return page, summary


def summary_md(summaries):
    lines = ['## تقرير المراجعة', '',
             '| الحدث | في الصفحة | يكمل بعدها | غير موجود | لم يُتحقق | تنتظر الاعتماد | غيّرها الطلب |',
             '|---|---|---|---|---|---|---|']
    for s in summaries:
        c = s['counts']
        changed = '—' if s['changed'] is None else (', '.join(s['changed']) or 'لا شيء')
        lines.append(f"| {s['title']} | {c['ok']} | {c['spills']} | {c['missing']} | {c['unchecked']} | "
                     f"{s['to_review']}/{s['items']} | {changed} |")
    lines += ['', 'التقرير الكامل (الرواية بجانب صفحتها): artifact **review-report** في أسفل صفحة هذا التشغيل.']
    return '\n'.join(lines) + '\n'


def changed_entity_ids(base, entities):
    if not base:
        return set()
    return {eid for eid, e in entities.items()
            if at_base(base, 'content/' + e['_file']) != {k: v for k, v in e.items() if k != '_file'}}


def main(argv):
    out, base, files = os.path.join(ROOT, 'build', 'review'), None, []
    it = iter(argv)
    for a in it:
        if a == '--out':
            out = next(it)
        elif a == '--base':
            base = next(it)
        else:
            files.append(a)
    files = files or event_source.event_dirs()
    cache = {}

    def raw_for(book):
        if book not in cache:
            cache[book] = source_text.load_raw(book)
        return cache[book]

    entities, _ = ents.load()
    changed = changed_entity_ids(base, entities)
    witness_pages = {ed: p for ed in source_text.witnesses() if (p := source_text.load_witness(ed)) is not None}
    os.makedirs(out, exist_ok=True)
    summaries = []
    for f in files:
        page, s = render_event(f, raw_for, entities, base, changed, witness_pages)
        with open(os.path.join(out, s['event'] + '.html'), 'w', encoding='utf-8') as fh:
            fh.write(page)
        summaries.append(s)
        print(f"ok   {os.path.relpath(os.path.join(out, s['event'] + '.html'), ROOT)}")
    with open(os.path.join(out, 'summary.md'), 'w', encoding='utf-8') as fh:
        fh.write(summary_md(summaries))


if __name__ == '__main__':
    main(sys.argv[1:])
