"""Cut the long design-document pages into chapter pages (owner, 1 Dec 2026: "pages are too long").

Run after the generators that write the long pages and before footer.py:

    python3 sitegen/paginate.py            (needs the local server on :8765 to measure heights)

For each page in PAGES the part page becomes a short contents page (its heading, the chapter pages with the
sections on each, the "Where the game stands" box) and the sections move to PART-1.html, PART-2.html, ... in
groups of about seven tablet screens. A page is measured in a 600 px wide browser, so the grouping follows what
the owner sees on his tablet. Nothing is rewritten: the HTML of every section is moved as it is.

Old links keep working. Every link on the site to an anchor that moved is pointed at its new page, and each contents
page carries a small map (script#moved) that script.js uses to send an old bookmark like part.html#s15 on to the
chapter that now holds it.

Safe to run again: a page that is already a contents page is left alone, and the link pass is repeated (generators
that run again write the old addresses again).
"""
import asyncio, glob, html, json, os, re, sys
from html.parser import HTMLParser

ROOT = '/home/claude/projectsettlement'
SERVER = 'http://localhost:8765'
TARGET = 6500     # px of sections on a chapter page (about 7 screens of 960 px with the page's own header)
MARK = '<!-- paginated -->'

# file, how its sections start, and optional fixed breaks: {first block id: label}
PAGES = [
    ('design/thinking-forward-1.html', 'h3', None),
    ('design/thinking-forward-2.html', 'h3', None),
    ('design/thinking-forward-3.html', 'h3', None),
    ('design/thinking-forward-4.html', 'h3', None),
    ('design/thinking-forward-5.html', 'h3', {'': 'The source ledger', 'x-research-exhibit-a1-img-7090-jpeg': 'Appendix A: research exhibits A1–A4',
                                              'x-research-exhibit-a5-img-6627-jpeg': 'Appendix A: research exhibits A5–A7',
                                              'early-routes-sources': 'Sources for the additions of 1 December'}),
    ('design/thinking-forward-6.html', 'figure', None),
    ('design/handoff-1.html', 'article', None),
    ('design/handoff-2.html', 'article', None),
    ('design/handoff-3.html', 'article', None),
    ('design/handoff-5.html', 'article', None),
    ('design/handoff-6.html', 'article', None, 2),   # its sections fit one page, but with its long checklist it ran to nine screens
    ('design/early-game-3.html', 'article', None),
    ('design/early-game-4.html', 'article', None),
    ('design/early-game-5.html', 'article', None),
]

VOID = {'img', 'br', 'hr', 'meta', 'link', 'input', 'source', 'col', 'wbr'}


class Kids(HTMLParser):
    """Offsets of the direct children of the first <section> inside <main>."""

    def __init__(self, text):
        super().__init__(convert_charrefs=False)
        self.text = text
        self.starts = [0]
        for m in re.finditer('\n', text):
            self.starts.append(m.end())
        self.depth = None       # depth inside the section; None before it
        self.kids = []          # [start, end, tag, attrs]
        self.inner = None       # (start, end) of the section's contents
        self.done = False
        self.feed(text)

    def off(self):
        line, col = self.getpos()
        return self.starts[line - 1] + col

    def handle_starttag(self, tag, attrs):
        if self.done:
            return
        o = self.off()
        end = self.text.index('>', o) + 1
        if self.depth is None:
            if tag == 'section':
                self.depth = 0
                self.inner = [end, None]
            return
        if self.depth == 0:
            self.kids.append([o, end if tag in VOID else None, tag, dict(attrs)])
        if tag not in VOID:
            self.depth += 1

    def handle_endtag(self, tag):
        if self.done or self.depth is None or tag in VOID:
            return
        o = self.off()
        if self.depth == 0:
            self.inner[1] = o
            self.done = True
            return
        self.depth -= 1
        if self.depth == 0:
            self.kids[-1][1] = self.text.index('>', o) + 1

    def handle_comment(self, data):
        if not self.done and self.depth == 0:
            o = self.off()
            self.kids.append([o, o + len(data) + 7, '!', {}])


def plain(s):
    return html.unescape(re.sub(r'<[^>]+>', '', s)).strip()


def measure(files):
    """Top of every direct child of the page's section, in a 600 px wide window."""
    from playwright.async_api import async_playwright
    js = """() => [...document.querySelector('main section').children].map(e => Math.round(e.getBoundingClientRect().top + window.scrollY))"""

    async def go():
        out = {}
        async with async_playwright() as p:
            b = await p.chromium.launch(executable_path='/usr/bin/google-chrome')
            pg = await b.new_page(viewport={'width': 600, 'height': 960})
            for f in files:
                await pg.goto(f'{SERVER}/{f}')
                await pg.wait_for_load_state('load')
                out[f] = await pg.evaluate(js)
            await b.close()
        return out
    return asyncio.run(go())


def label_for(blocks, k, n, mode):
    """A neutral name for a chapter: its section numbers when it has them."""
    nums = [m.group(1) for b in blocks for m in [re.match(r'^(\d+[A-Z]?)[.—\s]', b['title'])] if m]
    if mode == 'figure':
        pages = [m.group(1) for b in blocks for m in [re.search(r'facsimile page (\d+)', b['html'])] if m]
        return f'Facsimile pages {pages[0]}–{pages[-1]}' if len(pages) > 1 else f'Facsimile page {pages[0]}'
    if nums and len(nums) >= len(blocks) - 1:
        return f'Sections {nums[0]}–{nums[-1]}' if nums[0] != nums[-1] else f'Section {nums[0]}'
    return f'Page {k} of {n}'


def partition(hs, n):
    """Cut the list into n runs so that the tallest run is as short as it can be; returns lists of indexes."""
    m = len(hs)
    n = min(n, m)
    pre = [0]
    for h in hs:
        pre.append(pre[-1] + h)
    INF = float('inf')
    best = [[INF] * (m + 1) for _ in range(n + 1)]
    cut = [[0] * (m + 1) for _ in range(n + 1)]
    best[0][0] = 0
    for k in range(1, n + 1):
        for i in range(k, m + 1):
            for j in range(k - 1, i):
                v = max(best[k - 1][j], pre[i] - pre[j])
                if v < best[k][i]:
                    best[k][i] = v
                    cut[k][i] = j
    out, i = [], m
    for k in range(n, 0, -1):
        j = cut[k][i]
        out.append(list(range(j, i)))
        i = j
    return out[::-1]


def split(f, mode, fixed, tops, min_pages=1):
    path = f'{ROOT}/{f}'
    s = open(path).read()
    if MARK in s:
        return None
    base = os.path.basename(f)[:-5]
    d = os.path.dirname(f)
    for old in glob.glob(f'{ROOT}/{d}/{base}-[0-9]*.html'):
        if re.fullmatch(rf'{re.escape(base)}-\d+\.html', os.path.basename(old)):
            os.remove(old)
    k = Kids(s)
    kids = [c for c in k.kids]
    real = [c for c in kids if c[2] != '!']
    assert len(real) == len(tops), (f, len(real), len(tops))
    for c, t in zip(real, tops):
        c.append(t)
    for c in kids:
        if c[2] == '!':
            c.append(None)

    def is_head(c):
        cls = c[3].get('class', '')
        return (c[2] == 'p' and cls in ('eyebrow', 'dcredit', 'dsections')) or c[2] == 'h2' or (c[2] == 'nav' and 'pager' in cls)

    def is_start(c):
        if mode == 'h3':
            return c[2] == 'h3' and c[3].get('id')
        if mode == 'article':
            return c[2] == 'article'
        return c[2] == 'figure'

    # the head (eyebrow, pager, heading, credit, contents line), the sections, the tail (stands box, pager)
    i = 0
    while i < len(kids) and (kids[i][2] == '!' or is_head(kids[i])):
        i += 1
    while i > 0 and kids[i - 1][2] == '!':
        i -= 1
    j = next(n for n, c in enumerate(kids) if c[2] == 'aside' and 'dstands' in c[3].get('class', '')) if any(c[2] == 'aside' for c in kids) else \
        max(n for n, c in enumerate(kids) if c[2] == 'nav')
    head, mid, tail = kids[:i], kids[i:j], kids[j:]
    head_html = {('nav' if c[2] == 'nav' else c[3].get('class', c[2])): s[c[0]:c[1]] for c in head if c[2] != '!'}
    stands = ''.join(s[c[0]:c[1]] for c in tail if c[2] == 'aside')
    end_top = next(c[4] for c in tail if c[2] != '!')
    # blocks
    blocks = []
    for n, c in enumerate(mid):
        if is_start(c) or not blocks:
            title = ''
            if is_start(c):
                seg = s[c[0]:c[1]]
                m = re.search(r'<h3[^>]*>(.*?)</h3>', seg, re.S)
                title = plain(m.group(1)) if m else ''
            blocks.append({'id': c[3].get('id', '') if is_start(c) else '', 'title': title, 'from': c[0], 'top': c[4], 'start': bool(is_start(c))})
        if blocks[-1]['top'] is None:
            blocks[-1]['top'] = c[4]
    # a comment that sits just before a section start belongs with that section
    for n, b in enumerate(blocks):
        b['to'] = blocks[n + 1]['from'] if n + 1 < len(blocks) else (tail[0][0] if tail else k.inner[1])
    for n in range(len(blocks) - 1):
        a, b = blocks[n], blocks[n + 1]
        m = re.search(r'(?:\s*<!--[^>]*-->\s*)+$', s[a['from']:a['to']])
        if m and m.group(0).strip():
            cut = a['from'] + m.start()
            a['to'] = cut
            b['from'] = cut
    for n, b in enumerate(blocks):
        b['html'] = s[b['from']:b['to']]
        b['h'] = (blocks[n + 1]['top'] if n + 1 < len(blocks) else end_top) - b['top']
    if not blocks[0]['start'] and not plain(blocks[0]['html']):
        blocks[1]['html'] = blocks[0]['html'] + blocks[1]['html']
        blocks.pop(0)
    # group
    groups = []
    if fixed:
        for b in blocks:
            if b['id'] in fixed and (b['start'] or b['id'] == ''):
                groups.append([b])
            else:
                groups[-1].append(b)
    else:
        # as few pages as keep each under TARGET, then the cut that makes them most even
        n = 1
        run = 0
        for b in blocks:
            if run and run + b['h'] > TARGET:
                n += 1
                run = 0
            run += b['h']
        groups = [[blocks[i] for i in g] for g in partition([b['h'] for b in blocks], max(n, min_pages))]
    if len(groups) < 2:
        return None
    n = len(groups)
    names = [f'{base}-{i + 1}.html' for i in range(n)]
    labels = [fixed[g[0]['id']] if fixed else label_for(g, i + 1, n, mode) for i, g in enumerate(groups)]
    # the original pager's two links
    pg = re.findall(r'<a href="([^"]+)">(.*?)</a>', head_html.get('nav', ''))
    prev_part = pg[0] if pg else None
    next_part = pg[-1] if len(pg) > 1 else None
    eyebrow = head_html.get('eyebrow', '')
    crumb = re.sub(r'\s*/\s*([^/<]+)</p>$', lambda m: f' / <a href="{base}.html">{m.group(1).strip()}</a></p>', eyebrow)   # the last crumb becomes a link
    h2 = head_html.get('h2', '')
    credit = head_html.get('dcredit', '')
    part_name = plain(re.sub(r'<br>.*', '', h2, flags=re.S)) or 'Contents'
    moved = {}
    pre, post = s[:k.inner[0]], s[k.inner[1]:]
    aria = re.search(r'aria-label="([^"]*)"', head_html.get('nav', ''))
    aria = aria.group(1) if aria else 'Pages'
    for i, g in enumerate(groups):
        body = ''.join(b['html'] for b in g)
        for m in re.finditer(r'\bid="([^"]+)"', body):
            moved[m.group(1)] = names[i]
        left = f'<a href="{names[i - 1]}">← {labels[i - 1]}</a>' if i else f'<a href="{base}.html">← {part_name}: contents</a>'
        if i + 1 < n:
            right = f'<a href="{names[i + 1]}">{labels[i + 1]} →</a>'
        elif next_part:
            right = f'<a href="{next_part[0]}">{next_part[1]}</a>'
        else:
            right = f'<a href="{base}.html">{part_name}: contents →</a>'
        pager = f'<nav class="pager" aria-label="{aria}">{left}{right}</nav>'
        heads = [b for b in g if b['title']]
        line = ('<p class="dsections">' + ' · '.join(f'<a href="#{b["id"]}">{html.escape(b["title"])}</a>' for b in heads) + '</p>') if len(heads) > 1 and mode != 'figure' else ''
        where = (f'<p class="dnote"><small>{labels[i]}, page {i + 1} of {n} of {part_name}.'
                 + (f' Where the game stands against this part is on <a href="{base}.html#stands-h">its contents page</a>.' if stands else '') + '</small></p>')
        page = (pre + crumb.replace('</p>', f' / {labels[i]}</p>', 1) if crumb else pre)
        page += (pager + h2.replace('</h2>', f' <span class="dpage-no">{labels[i]}</span></h2>', 1) + credit + line + body + where + pager + post)
        page = re.sub(r'<title>(.*?)</title>', lambda m: f'<title>{m.group(1)}: {html.escape(labels[i])}</title>', page, count=1)
        open(f'{ROOT}/{d}/{names[i]}', 'w').write(page)
    # the contents page
    lis = ''
    for i, g in enumerate(groups):
        heads = [b for b in g if b['title']]
        small = ('<br><small>' + ' · '.join(f'<a href="{names[i]}#{b["id"]}">{html.escape(b["title"])}</a>' for b in heads) + '</small>') if heads and mode != 'figure' else ''
        lis += f'<li><a href="{names[i]}"><strong>{labels[i]}</strong></a>{small}</li>'
    left = f'<a href="{prev_part[0]}">{prev_part[1]}</a>' if prev_part else ''
    pager = f'<nav class="pager" aria-label="{aria}">{left}<a href="{names[0]}">Start: {labels[0]} →</a></nav>'
    nxt = f'<p class="dnote"><small>After this part: <a href="{next_part[0]}">{re.sub(r"\s*→\s*$", "", next_part[1])}</a>.</small></p>' if next_part and next_part != prev_part else ''
    index = (pre + MARK + eyebrow + pager + h2 + credit
             + f'<p>This part is on {n} pages, so that none of them is long.</p><ol class="dtf-toc dpages">{lis}</ol>'
             + stands + nxt + pager
             + f'<script type="application/json" id="moved">{json.dumps(moved, separators=(",", ":"))}</script>' + post)
    open(path, 'w').write(index)
    return n, [(labels[i], round(sum(b['h'] for b in g) / 960, 1)) for i, g in enumerate(groups)]


def relink():
    """Point every link at an anchor that moved to the page that now holds it."""
    maps = {}
    for f in glob.glob(f'{ROOT}/**/*.html', recursive=True):
        s = open(f).read()
        m = re.search(r'<script type="application/json" id="moved">(.*?)</script>', s, re.S)
        if m:
            maps[os.path.relpath(f, ROOT)] = json.loads(m.group(1))
    changed = 0
    for f in glob.glob(f'{ROOT}/**/*.html', recursive=True):
        rel = os.path.relpath(f, ROOT)
        here = os.path.dirname(rel)
        s = open(f).read()

        def fix(m):
            href = m.group(2)
            if href.startswith(('http:', 'https:', 'mailto:')) or '#' not in href:
                return m.group(0)
            path, frag = href.split('#', 1)
            target = os.path.normpath(os.path.join(here, path)) if path else rel
            # a chapter page's own "#id" links may point at a section that now lives on a sister page
            if not path:
                mm = re.fullmatch(r'(.*)-\d+\.html', rel)
                target = mm.group(1) + '.html' if mm and (mm.group(1) + '.html') in maps else rel
                if target == rel and rel not in maps:
                    return m.group(0)
            mp = maps.get(target)
            if not mp or frag not in mp:
                return m.group(0)
            new_file = os.path.join(os.path.dirname(target), mp[frag])
            if new_file == rel:
                return f'{m.group(1)}"#{frag}"'
            new = os.path.relpath(new_file, here or '.')
            return f'{m.group(1)}"{new}#{frag}"'
        t = re.sub(r'(href=)"([^"]+)"', fix, s)
        if t != s:
            open(f, 'w').write(t)
            changed += 1
    return changed, maps


if __name__ == '__main__':
    todo = [p for p in PAGES if os.path.exists(f'{ROOT}/{p[0]}') and MARK not in open(f'{ROOT}/{p[0]}').read()]
    tops = measure([p[0] for p in todo]) if todo else {}
    for p in todo:
        f, mode, fixed = p[:3]
        r = split(f, mode, fixed, tops[f], p[3] if len(p) > 3 else 1)
        print(f, '->', r if r else 'left whole')
    n, maps = relink()
    print('links repointed in', n, 'files;', sum(len(v) for v in maps.values()), 'anchors on', len(maps), 'contents pages')
