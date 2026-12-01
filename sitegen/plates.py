"""Read the owner's documents' "plate" pages (the DejaVu-set pages headed "Geography and inherited networks"):
a section heading, body paragraphs, one original diagram in a tinted panel, a caption, and sometimes a reference
ledger whose "Open source" words carry the link. Used by tf_additions.py (the transportation volume's new sections)
and water.py (9A-9C of the water volume).

parse(doc, pno, img_dir, img_name) -> list of elements:
  {'kind': 'h', 'text'}            section heading
  {'kind': 'p', 'text'}            paragraph
  {'kind': 'fig', 'src', 'w', 'h', 'alt', 'cap'}   the diagram, rendered from the page
  {'kind': 'ledger', 'id', 'text', 'url'}
  {'kind': 'note', 'text'}         small print under a ledger
"""
import re
import pymupdf as fitz

PANEL = (0.937, 0.945, 0.914)


def _lines(page):
    out = []
    for b in page.get_text('dict')['blocks']:
        if b['type'] != 0:
            continue
        for l in b['lines']:
            sp = l['spans']
            txt = ''.join(x['text'] for x in sp).strip()
            if not txt:
                continue
            out.append({'y': l['bbox'][1], 'y1': l['bbox'][3], 'x': l['bbox'][0], 'x1': l['bbox'][2], 'text': txt,
                        'font': sp[0]['font'], 'size': round(sp[0]['size'], 1)})
    out.sort(key=lambda l: (round(l['y']), l['x']))
    return out


def _panel(page):
    for d in page.get_drawings():
        f = d.get('fill')
        r = d['rect']
        if d['type'] == 'f' and f and all(abs(a - b) < 0.01 for a, b in zip(f, PANEL)) and r.width > 300 and r.height > 40:
            return r
    return None


def _join(parts):
    """Join wrapped lines; a line ending in a hyphenated compound keeps its hyphen without a space."""
    s = ''
    for p in parts:
        if s.endswith('-') and re.search(r'[A-Za-z]-$', s):
            s += p
        elif s.endswith('/'):
            s += p
        else:
            s += (' ' if s else '') + p
    return re.sub(r'\s+', ' ', s).strip()


def parse(doc, pno, img_dir=None, img_name=None, dpi=170):
    page = doc[pno - 1]
    lines = [l for l in _lines(page) if 40 < l['y'] < 745]
    panel = _panel(page)
    links = [(l['from'], l['uri']) for l in page.get_links() if l.get('uri')]
    els = []
    head = [l['text'] for l in lines if l['size'] >= 19]
    if head:
        els.append({'kind': 'h', 'text': _join(head)})
    # body paragraphs: 10.3 pt, a gap of more than a line between them
    para, last_y = [], None
    body = [l for l in lines if 10.0 <= l['size'] <= 10.6 and not (panel and panel.y0 <= l['y'] <= panel.y1)]
    for l in body:
        if last_y is not None and l['y'] - last_y > 19:
            els.append({'kind': 'p', 'text': _join(para), 'y': para_y})
            para = []
        if not para:
            para_y = l['y']
        para.append(l['text'])
        last_y = l['y']
    if para:
        els.append({'kind': 'p', 'text': _join(para), 'y': para_y})
    small = [l for l in lines if l['size'] <= 8.3 and not (panel and panel.y0 <= l['y'] <= panel.y1)]
    if panel:
        labels = [l['text'] for l in lines if panel.y0 <= l['y'] <= panel.y1]
        cap = _join([l['text'] for l in small if l['y'] > panel.y1 and l['y'] < panel.y1 + 40])
        fig = {'kind': 'fig', 'labels': labels, 'cap': cap, 'y': panel.y0, 'rect': panel}
        if img_dir and img_name:
            pix = page.get_pixmap(dpi=dpi, clip=panel)
            pix.save(f'{img_dir}/{img_name}.png')
            fig.update(src=f'{img_name}.png', w=pix.width, h=pix.height)
        # in reading order: the diagram sits where it is on the page
        els.append(fig)
        small = [l for l in small if not (panel.y1 < l['y'] < panel.y1 + 40)]
    # ledger entries and the note under them
    entry, note = None, []
    for l in small:
        m = re.match(r'^\[([A-Z]+\d+)\]\s*(.*)$', l['text'])
        if m:
            if entry:
                els.append(entry)
            entry = {'kind': 'ledger', 'id': m.group(1), 'text': m.group(2), 'y': l['y'], 'y1': l['y1'], 'url': ''}
        elif entry and l['y'] - entry['y1'] < 4 and not note:
            entry['text'] += ' ' + l['text']
            entry['y1'] = l['y1']
        else:
            if entry:
                els.append(entry)
                entry = None
            note.append(l['text'])
    if entry:
        els.append(entry)
    for e in els:
        if e['kind'] == 'ledger':
            for r, uri in links:
                if e['y'] - 3 <= r.y0 <= e['y1'] + 3:
                    e['url'] = uri
            e['text'] = re.sub(r'\s*Open source(?: and associated historical imagery| / archive record)?\.?\s*$', '', e['text']).strip()
    if note:
        els.append({'kind': 'note', 'text': _join(note), 'y': 9999})
    order = {'h': 0}
    els.sort(key=lambda e: (0 if e['kind'] == 'h' else 1, e.get('y', 0)))
    return els


if __name__ == '__main__':
    import sys
    d = fitz.open(sys.argv[1])
    for pn in map(int, sys.argv[2:]):
        print('=== page', pn)
        for e in parse(d, pn):
            print('  ', e['kind'], '|', (e.get('text') or e.get('cap') or '')[:110], '|', e.get('url', ''), e.get('labels', ''))
