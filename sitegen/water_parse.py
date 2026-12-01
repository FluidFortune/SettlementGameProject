"""Read the owner's water volume (Water, Historical Geography and Economic Transformation, 1 Dec 2026).

Its narrative pages are set in Lato: 23 pt section headings, 14 pt sub-headings, 10.6 pt body with bold runs and
bullets, two- and three-column tables on striped row rectangles, original diagrams in tinted panels with an italic
"Figure N." caption, and 9 pt notes naming the outside images it could only link. Pages 18-21 are "plate" pages
(sections 9A-9C and the G references), read with plates.py.

elements(doc, img_dir) -> list of dicts in reading order:
  {'kind': 'h', 'text'}                     section heading ("01. The Central Valley ...")
  {'kind': 'h4', 'text'}                    sub-heading
  {'kind': 'p', 'html'}                     paragraph (bold runs kept)
  {'kind': 'ul', 'items': [html, ...]}      bullets
  {'kind': 'table', 'rows': [[cell, ...]]}  first row is the header
  {'kind': 'fig', 'src', 'w', 'h', 'title', 'labels', 'cap'}
  {'kind': 'note', 'html'}                  9 pt note
"""
import html, re
import pymupdf as fitz
import plates

PANEL = (0.96, 0.96, 0.94)
HEAD = (0.1, 0.22, 0.28)


def _near(a, b):
    return a is not None and all(abs(x - y) < 0.012 for x, y in zip(a, b))


def _lines(page):
    out = []
    for b in page.get_text('dict')['blocks']:
        if b['type'] != 0:
            continue
        for l in b['lines']:
            sp = [s for s in l['spans'] if s['text'].strip() or s['text'] == ' ']
            txt = ''.join(s['text'] for s in sp)
            if not txt.strip():
                continue
            out.append({'y': l['bbox'][1], 'y1': l['bbox'][3], 'x': l['bbox'][0], 'text': txt.strip(),
                        'spans': [(s['text'], 'Bold' in s['font'], 'Italic' in s['font']) for s in sp],
                        'font': sp[0]['font'], 'size': round(sp[0]['size'], 1)})
    out.sort(key=lambda l: (round(l['y']), l['x']))
    return out


def _span_html(spans):
    s = ''
    for t, bold, ital in spans:
        e = html.escape(t, quote=False)
        s += f'<strong>{e}</strong>' if bold and t.strip() else e
    return s


def _join(parts):
    """Join wrapped lines (already HTML). A line that ends in a hyphenated compound keeps the hyphen, no space."""
    s = ''
    for p in parts:
        p = p.strip()
        if re.search(r'[A-Za-z]-$', re.sub(r'<[^>]+>', '', s)) or s.endswith('/'):
            s += p
        else:
            s += (' ' if s else '') + p
    s = re.sub(r'\s+', ' ', s).replace('</strong> <strong>', ' ').replace('</strong><strong>', '')
    return s.strip()


def page_elements(doc, pno, img_dir=None):
    page = doc[pno - 1]
    lines = [l for l in _lines(page) if 40 < l['y'] < 745]
    draws = page.get_drawings()
    panels = [d['rect'] for d in draws if d['type'] == 'fs' and _near(d.get('fill'), PANEL) and d['rect'].width > 400 and d['rect'].height > 60]
    rows = sorted([d['rect'] for d in draws if d['type'] == 'f' and d['rect'].width > 400 and 15 < d['rect'].height < 120
                   and (_near(d.get('fill'), HEAD) or _near(d.get('fill'), PANEL) or _near(d.get('fill'), (1, 1, 1)))], key=lambda r: r.y0)
    # table rows are stacked rectangles that begin with the dark header
    tables = []
    for d in draws:
        if d['type'] == 'f' and _near(d.get('fill'), HEAD) and d['rect'].width > 400:
            t = [d['rect']]
            for r in rows:
                if abs(r.y0 - t[-1].y1) < 1.5 and r != t[0]:
                    t.append(r)
            tables.append(t)

    def in_panel(l):
        return any(p.y0 - 1 <= l['y'] <= p.y1 for p in panels)

    def in_table(l):
        return any(t[0].y0 - 1 <= l['y'] <= t[-1].y1 for t in tables)

    els = []
    # headings
    hl = [l for l in lines if l['size'] >= 22 and not in_panel(l)]
    grp = []
    for l in hl:  # a heading wraps onto a second line 27 pt below; a wider gap is another heading
        if grp and l['y'] - grp[-1][-1]['y'] < 32:
            grp[-1].append(l)
        else:
            grp.append([l])
    for g in grp:
        els.append({'kind': 'h', 'text': _join([html.escape(l['text'], quote=False) for l in g]), 'y': g[0]['y']})
    for l in lines:
        if l['size'] == 14.0 and 'Bold' in l['font'] and not in_panel(l):
            els.append({'kind': 'h4', 'text': l['text'], 'y': l['y']})
    # body: paragraphs and bullets
    body = [l for l in lines if l['size'] == 10.6 and not in_panel(l) and not in_table(l)]
    cur, last = None, None
    for l in body:
        bullet = l['text'].startswith('•')
        new = cur is None or bullet or l['y'] - last > 19
        if new:
            if cur:
                els.append(cur)
            cur = {'kind': 'li' if bullet else 'p', 'parts': [], 'y': l['y']}
        h = _span_html(l['spans'])
        if bullet:
            h = re.sub(r'^\s*•\s*', '', h)
        cur['parts'].append(h)
        last = l['y']
    if cur:
        els.append(cur)
    for e in els:
        if 'parts' in e:
            e['html'] = _join(e.pop('parts'))
    # notes (9 pt, upright) and captions (9 pt italic)
    small = [l for l in lines if l['size'] == 9.0 and not in_panel(l) and not in_table(l) and l['x'] < 60]
    caps, cur, last = [], None, None
    for l in small:
        ital = 'Italic' in l['font']
        kind = 'cap' if ital else 'note'
        if cur is None or cur['kind'] != kind or l['y'] - last > 16:
            cur = {'kind': kind, 'parts': [], 'y': l['y']}
            (caps if ital else els).append(cur)
        cur['parts'].append(_span_html(l['spans']))
        last = l['y']
    for e in els + caps:
        if 'parts' in e:
            e['html'] = _join(e.pop('parts'))
    # figures
    for k, p in enumerate(sorted(panels, key=lambda r: r.y0)):
        inside = [l for l in lines if p.y0 - 1 <= l['y'] <= p.y1]
        title = next((l['text'] for l in inside if l['size'] == 11.0 and 'Bold' in l['font']), '')
        labels = [l['text'] for l in inside if l['text'] != title]
        cap = next((c for c in caps if 0 < c['y'] - p.y1 < 30), None)
        fig = {'kind': 'fig', 'title': title, 'labels': labels, 'cap': cap['html'] if cap else '', 'y': p.y0, 'page': pno}
        m = re.match(r'Figure (\d+)\.', re.sub(r'<[^>]+>', '', fig['cap']))
        fig['n'] = int(m.group(1)) if m else None
        if img_dir:
            name = f'fig-{fig["n"]:02d}.png' if fig['n'] else f'panel-{pno:02d}-{k + 1}.png'
            pix = page.get_pixmap(dpi=170, clip=p)
            pix.save(f'{img_dir}/{name}')
            fig.update(src=name, w=pix.width, h=pix.height)
        els.append(fig)
    # tables
    for t in tables:
        cells = [l for l in lines if l['size'] == 9.5 and t[0].y0 - 1 <= l['y'] <= t[-1].y1]
        xs = sorted({round(l['x']) for l in cells})
        cols = []
        for x in xs:
            if not cols or x - cols[-1] > 20:
                cols.append(x)
        out = []
        for r in t:
            row = [[] for _ in cols]
            for l in cells:
                if r.y0 - 1 <= l['y'] < r.y1 - 1:
                    c = max(i for i, x in enumerate(cols) if round(l['x']) >= x - 2)
                    row[c].append(html.escape(l['text'], quote=False))
            out.append([_join(c) for c in row])
        els.append({'kind': 'table', 'rows': out, 'y': t[0].y0})
    els.sort(key=lambda e: e['y'])
    # bullets into lists
    merged = []
    for e in els:
        if e['kind'] == 'li':
            if merged and merged[-1]['kind'] == 'ul':
                merged[-1]['items'].append(e['html'])
            else:
                merged.append({'kind': 'ul', 'items': [e['html']], 'y': e['y']})
        else:
            merged.append(e)
    for e in merged:
        e['page'] = pno
    return merged


def plate_elements(doc, pno, img_dir, name):
    out = []
    for e in plates.parse(doc, pno, img_dir, name):
        if e['kind'] == 'h':
            out.append({'kind': 'h', 'text': html.escape(e['text'], quote=False), 'page': pno})
        elif e['kind'] == 'p':
            out.append({'kind': 'p', 'html': html.escape(e['text'], quote=False), 'page': pno})
        elif e['kind'] == 'fig':
            out.append({'kind': 'fig', 'title': '', 'labels': e['labels'], 'cap': html.escape(e['cap'], quote=False), 'src': e.get('src'),
                        'w': e.get('w'), 'h': e.get('h'), 'n': None, 'page': pno})
    return out


def elements(doc, img_dir=None):
    els = []
    for pno in list(range(3, 18)):
        els += page_elements(doc, pno, img_dir)
    for pno, name in ((18, 'plate-9a'), (19, 'plate-9b'), (20, 'plate-9c')):
        els += plate_elements(doc, pno, img_dir, name if img_dir else None)
    for pno in range(22, 29):
        els += page_elements(doc, pno, img_dir)
    # a paragraph that runs over a page break
    out = []
    for e in els:
        if out and e['kind'] == 'p' and out[-1]['kind'] == 'p' and e['page'] != out[-1]['page'] \
                and not re.search(r'[.:;?!"”’)\]>]$', out[-1]['html']) and re.sub(r'<[^>]+>', '', e['html'])[:1].islower():
            out[-1]['html'] += ' ' + e['html']
            continue
        out.append(e)
    return out


if __name__ == '__main__':
    import sys
    d = fitz.open(sys.argv[1])
    for e in elements(d):
        k = e['kind']
        if k in ('h', 'h4'):
            print(f'\n{"##" if k == "h" else "####"} {e["text"]}   (p{e["page"]})')
        elif k in ('p', 'note'):
            print(('   NOTE: ' if k == 'note' else '') + e['html'])
        elif k == 'ul':
            for i in e['items']:
                print('   •', i)
        elif k == 'table':
            for r in e['rows']:
                print('   |', ' | '.join(r))
        elif k == 'fig':
            print(f'   [FIG {e.get("n")}] {e["title"]} :: {e["cap"]} :: {e["labels"]}')
