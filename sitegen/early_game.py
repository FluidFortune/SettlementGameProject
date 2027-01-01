"""Early-Game Expansion (owner with Peter, 29 Nov 2026): parse the PDF and write the Design docs pages.

design/early-game.html (overview: objective, contents, revision note) and design/early-game-1..5.html
(the 27 sections in five parts, each ending with "Where the game stands").
"""
import html, re, os, sys
import pymupdf as fitz
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
ROOT = '/home/claude/projectsettlement'
OUT = f'{ROOT}/design'
PDF = '/mnt/user-data/uploads/d982f450-settlement_early_game_expansion1.pdf'
TITLE = 'Early-Game Expansion: from household survival to community development'
SHORT = 'Early-game expansion'
CREDIT = 'Written by the project owner with Peter (ChatGPT) · working design document, revised 29 November 2026 (owner\'s edits: Thomas eight at the start, founding 1 March)'

NAV = [('index.html', 'Home'), ('vision.html', 'Vision'), ('systems.html', 'Systems'), ('technical.html', 'Technical'),
       ('roadmap.html', 'Roadmap'), ('design.html', 'Design docs'), ('decisions.html', 'Decisions'),
       ('buildlog.html', 'Build log'), ('fieldnotes.html', 'Field notes')]


def page(title, desc, body, prefix='../', foot='Design documents'):
    nav = ''.join(f'<a href="{prefix}{h}"{" aria-current=\"true\"" if h == "design.html" else ""}>{t}</a>' for h, t in NAV)
    return (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<meta name="description" content="{html.escape(desc)}"><title>{html.escape(title)}</title><link rel="stylesheet" href="{prefix}style.css"></head>'
            f'<body><a class="skip" href="#main">Skip to content</a><header class="top"><a class="brand" href="{prefix}index.html"><span class="mark">◈</span> SETTLEMENT <small>DESIGN JOURNAL</small></a>'
            f'<button id="menu" aria-expanded="false" aria-controls="nav">Contents ☰</button><nav id="nav" aria-label="Contents">{nav}</nav></header>'
            f'<main id="main">{body}</main><footer><span>SETTLEMENT / {html.escape(foot)}</span><span>Design documents are plans and thinking, kept as written. What was actually built is in the <a href="{prefix}buildlog.html" style="color:#e6eadf">build log</a>.</span></footer>'
            f'<script src="{prefix}script.js" defer></script></body></html>')


# ---------------------------------------------------------------- parse
doc = fitz.open(PDF)


def is_chrome(s):
    return round(s['size'], 1) == 8.0 and s['color'] == 0x58665f


def inline(spans):
    out = ''
    for s in spans:
        t = s['text']
        core = html.escape(t.strip())
        if not core:
            out += t
            continue
        if 'Bold' in s['font']:
            core = f'<strong>{core}</strong>'
        elif 'Italic' in s['font']:
            core = f'<em>{core}</em>'
        out += ' ' * (len(t) - len(t.lstrip())) + core + ' ' * (len(t) - len(t.rstrip()))
    return out.replace('</strong><strong>', '').replace('</strong> <strong>', ' ')


lines = []  # (page, x0, y0, x1, kind, html, text)
for pno, p in enumerate(doc):
    if pno == 0:
        continue  # the cover: title, illustration (repeated in section 2) and a line of contents
    for b in p.get_text('dict')['blocks']:
        for l in b.get('lines', []):
            spans = [s for s in l['spans'] if s['text'].strip()]
            if not spans or is_chrome(spans[0]):
                continue
            s0 = spans[0]
            size = round(s0['size'], 1)
            bold = 'Bold' in s0['font']
            if size == 18.0:
                kind = 'h3'
            elif size in (12.0, 11.0) and bold:
                kind = 'h4'
            elif size == 10.0 and bold:
                kind = 'label'  # labels inside the illustration
            elif size == 9.1:
                kind = 'th' if s0['color'] == 0xffffff else 'td'
            elif size == 9.8 and bold:
                kind = 'node'
            elif size == 8.5:
                kind = 'nodesub'
            else:
                kind = 'body'
            x0, y0, x1, _ = l['bbox']
            lines.append((pno, x0, y0, x1, kind, inline(spans), ''.join(s['text'] for s in spans).strip()))

# The illustration (page 4, above "Long-term historical significance"), saved as an image.
p4 = doc[3]
top = min(l[2] for l in lines if l[0] == 3 and l[4] == 'label') - 30
bottom = next(l[2] for l in lines if l[0] == 3 and l[4] == 'h4') - 10
pix = p4.get_pixmap(clip=fitz.Rect(60, max(top, 40), 552, bottom), dpi=200)
os.makedirs(f'{OUT}/img', exist_ok=True)
pix.save('/tmp/eg_fig.png')
im = Image.open('/tmp/eg_fig.png').convert('RGB')
if im.width > 1400:
    im = im.resize((1400, round(im.height * 1400 / im.width)), Image.LANCZOS)
im.save(f'{OUT}/img/early-game-crossing.png', optimize=True)
FIG = (f'<figure class="dfig"><img src="img/early-game-crossing.png" alt="An illustration: a cabin on high ground above a creek, a footbridge across it, '
       f'and a dotted established path on to the timber on the far side" width="{im.width}" height="{im.height}" loading="lazy">'
       '<figcaption><strong>The homestead, the footbridge and the established path.</strong> Drawn for the document (it also appears on its cover). <span class="dfig-credit">Credit: the Early-Game Expansion document, by the project owner with Peter (ChatGPT).</span></figcaption></figure>')
COVER = FIG.replace(' (it also appears on its cover)', ', on its cover')

# ---------------------------------------------------------------- group into elements
els = []
i = 0
n = len(lines)
while i < n:
    pno, x0, y0, x1, kind, h, t = lines[i]
    if kind == 'h3':
        txt, hh = t, h
        j = i + 1
        while j < n and lines[j][4] == 'h3' and lines[j][0] == pno and lines[j][2] - lines[j - 1][2] < 30:
            txt += ' ' + lines[j][6]
            j += 1
        els.append({'kind': 'h3', 'text': txt})
        i = j
        continue
    if kind == 'h4':
        els.append({'kind': 'h4', 'text': t})
        i += 1
        continue
    if kind == 'label':
        j = i
        while j < n and lines[j][4] == 'label':
            j += 1
        els.append({'kind': 'raw', 'html': FIG})
        i = j
        continue
    if kind == 'body':
        para = h
        last_y = y0
        j = i + 1
        while j < n and lines[j][4] == 'body' and (
                (lines[j][0] == pno and lines[j][2] - last_y < 18) or
                (lines[j][0] != lines[j - 1][0] and not re.search(r'[.:)”"]$', lines[j - 1][6]))):
            pno = lines[j][0]
            para += ' ' + lines[j][5]
            last_y = lines[j][2]
            j += 1
        para = para.replace('</strong> <strong>', ' ')
        # A paragraph that carried over a page break into the next page's first line
        if els and els[-1]['kind'] == 'p' and els[-1].get('open'):
            els[-1]['html'] += ' ' + para
            els[-1]['open'] = not re.search(r'[.:)”"]$', t if j == i + 1 else lines[j - 1][6])
        else:
            els.append({'kind': 'p', 'html': para, 'open': not re.search(r'[.:)”"]$', lines[j - 1][6])})
        i = j
        continue
    if kind in ('th', 'td'):
        # header row, then rows; a row is the lines within 13 pt of its first line
        head = []
        rows = []
        j = i
        while j < n and lines[j][4] == 'th':
            head.append(lines[j][5])
            j += 1
        cols = sorted({round(l[1]) for l in lines[i:j]}) if head else []
        while j < n and lines[j][4] == 'td':
            row_y = lines[j][2]
            row = {}
            row_page = lines[j][0]
            while j < n and lines[j][4] == 'td' and lines[j][0] == row_page and lines[j][2] - row_y < 13:
                c = min(range(len(cols)), key=lambda k: abs(cols[k] - lines[j][1])) if cols else 0
                row[c] = (row.get(c, '') + ' ' + lines[j][5]).strip()
                j += 1
            rows.append([row.get(k, '') for k in range(max(len(cols), 1))])
        prev = els[-1] if els else None
        if prev and prev['kind'] == 'table' and prev['head'] == head:
            prev['rows'] += rows  # the same table, continued over a page
        else:
            els.append({'kind': 'table', 'head': head, 'rows': rows})
        i = j
        continue
    if kind in ('node', 'nodesub'):
        nodes = []
        j = i
        while j < n and lines[j][4] in ('node', 'nodesub') and lines[j][0] == pno:
            l = lines[j]
            cx = (l[1] + l[3]) / 2
            if l[4] == 'node':
                nodes.append({'y': l[2], 'cx': cx, 'title': l[5], 'sub': ''})
            else:
                owner = min((nd for nd in nodes if l[2] - nd['y'] < 30), key=lambda nd: abs(nd['cx'] - cx), default=None)
                if owner is not None:
                    owner['sub'] = l[5]
            j += 1
        rows = []
        for nd in sorted(nodes, key=lambda nd: (round(nd['y'] / 8), nd['cx'])):
            if rows and abs(rows[-1][0]['y'] - nd['y']) < 8:
                rows[-1].append(nd)
            else:
                rows.append([nd])
        els.append({'kind': 'diagram', 'rows': rows})
        i = j
        continue
    i += 1

# ---------------------------------------------------------------- the owner's edits (29 Nov, after first publication)
# "Make appropriate edits, 8 not 9. Otherwise the principle is the same." And the start moves to 1 March 1824.
EDITS = [
    ('Thomas Hale (age 9 at start)', 'Thomas Hale (age 8 at start)'),
    ('Thomas Hale is nine at the simulation start in 1824.', 'Thomas Hale is eight at the simulation start in 1824.'),
    ('April 1824: Thomas, age nine', 'March 1824: Thomas, age eight'),
    ("a nine-year-old&#x27;s observations", "an eight-year-old&#x27;s observations"),
    ('April 1824 - Founding', 'March 1824 - Founding'),
    ('Hales arrive; Thomas age nine; initial salt', 'Hales arrive; Thomas age eight; initial salt'),
    ('as a nine-year-old boy beside a creek', 'as an eight-year-old boy beside a creek'),
]
applied = 0
def _edit(h):
    global applied
    for a, b in EDITS:
        if a in h:
            h = h.replace(a, b)
            applied += 1
    return h
for e in els:
    if e['kind'] == 'p':
        e['html'] = _edit(e['html'])
    elif e['kind'] == 'table':
        e['rows'] = [[_edit(c) for c in r] for r in e['rows']]
    elif e['kind'] == 'diagram':
        for r in e['rows']:
            for nd in r:
                nd['title'] = _edit(nd['title'])
                nd['sub'] = _edit(nd['sub'])
assert applied == len(EDITS), f'edits applied {applied} of {len(EDITS)}'
EDIT_NOTE = ('<p class="dnote"><strong>Edited by the owner, 29 November 2026:</strong> Thomas is eight at the start, not nine '
             '("8 not 9. Otherwise the principle is the same."), and the founding moved from April to 1 March 1824. '
             'Seven places in the text were changed to match; nothing else.</p>')

# ---------------------------------------------------------------- sections
sections = []
intro = []
cur = None
for e in els:
    if e['kind'] == 'h3':
        m = re.match(r'(\d+)\.\s*(.*)', e['text'])
        cur = {'n': int(m.group(1)) if m else e['text'], 'title': m.group(2) if m else e['text'], 'els': []}
        sections.append(cur)
        continue
    (cur['els'] if cur else intro).append(e)
sec = {s['n']: s for s in sections}


def render(els):
    out = []
    for e in els:
        k = e['kind']
        if k == 'p':
            out.append(f'<p>{e["html"]}</p>')
        elif k == 'h4':
            out.append(f'<h4>{html.escape(e["text"])}</h4>')
        elif k == 'raw':
            out.append(e['html'])
        elif k == 'table':
            hd = ''.join(f'<th>{x}</th>' for x in e['head'])
            rows = ''.join('<tr>' + ''.join(f'<td>{c}</td>' for c in r) + '</tr>' for r in e['rows'])
            out.append(f'<div class="table-wrap"><table><thead><tr>{hd}</tr></thead><tbody>{rows}</tbody></table></div>')
        elif k == 'diagram':
            def node(nd):
                return f'<div class="dnode"><strong>{nd["title"]}</strong>{"<span>" + nd["sub"] + "</span>" if nd["sub"] else ""}</div>'
            if all(len(r) == 1 for r in e['rows']):
                out.append('<ol class="dflow">' + ''.join(f'<li>{node(r[0])}</li>' for r in e['rows']) + '</ol>')
            else:
                out.append('<div class="dbranch">' + ''.join(f'<div class="drow drow-{len(r)}">' + ''.join(node(nd) for nd in r) + '</div>' for r in e['rows']) + '</div>')
    return '\n'.join(out)


PARTS = [
    (1, 'The homestead and getting around it', range(1, 5)),
    (2, 'Food, waste and knowledge', range(5, 8)),
    (3, 'Exploring the valley, and the first visitors', range(8, 14)),
    (4, 'Household life and the second generation', range(14, 20)),
    (5, 'Toward a community', range(20, 28)),
]
ROMAN = {1: 'I', 2: 'II', 3: 'III', 4: 'IV', 5: 'V'}
L = lambda n: f'<a href="../log/step-{n:02d}.html">step {n}</a>'
D = '<a href="../decisions.html">decision tree</a>'

# Where the game stands against each part (29 Nov 2026, after step 21).
STANDS = {
    1: [('In the game', 'done', f'Several of the improvements already exist: woodshed, barn, chicken coop, root cellar, rain barrel, dug well, privy, garden plots with fences, the smokehouse ({L(20)}) and composting ({L(21)}); hay ricks that can be thatched ({L(33)}), and from 1828 a hay barrack; hay meadows of timothy and clover, cleared and sown on the creek flat ({L(48)}).'),
        ('In the game', 'done', f'Established paths: wear turns grass into trail, footpath and worn path, each faster to walk, and a well-used route gets a name ({L(6)}). As traffic up the valley grows, a wagon trail is cut in summer 1826 along the back of the Hales\' lot ({L(25)}). The player plots paths too: woods trails, footpaths, stone walks, lanes up to the houses and wagon trails, cut by the household and walked by everyone ({L(47)}).'),
        ('In the game', 'done', f'The original cabin by the creek stands empty since the move to the log cabin ({L(14)}). Buildings keep a history: built, by whom, what happened to them.'),
        ('In the game', 'done', f'The creek as a real barrier, and the footbridge ({L(22)}): people wade shallow water, children only the shallowest, nobody in a flood, a strong current or deep water, anyone on the ice. The player points at the creek and the footbridge turns itself square to the water; the way across goes over it, and a path wears in to it. A big flood can take it.'),
        ('In the game', 'done', f'The improved stove, once someone has shown the Hales how (Clark, or a carpenter in 1825): a quarter less firewood ({L(23)}).'),
        ('Not yet', 'todo', 'Workshop, shelving or loft, furniture, drainage, fishing improvements and tool maintenance. Fencing for livestock (the garden fence exists).')],
    2: [('In the game', 'done', f'Ezra Pratt brings smoke-curing; the smokehouse can\'t be built until someone has shown the Hales how ({L(20)}). Basic salting is the Hales\' own, from the sack they brought.'),
        ('In the game', 'done', f'Organic waste: spoiled food and kitchen scraps feed the pigs and hens first, and the rest goes to a compost heap that later improves a bed ({L(21)}). Spoiled meat isn\'t pig feed: it\'s buried ({L(23)}).'),
        ('In the game', 'part', f'Knowledge as a resource: the Hales\' knowledge is recorded (curing, {L(20)}), and skills grow by doing, the Pratts\' included ({L(19)}). Understand → practice → proficiency is roughly how it works now: a taught skill starts low and grows with use.'),
        ('In the game', 'done', f'Salt from visitors: the merchant twice a year ({L(23)}); from 1826 he takes coin too, from hay sold on the road ({L(35)}). Not yet: manure and garden residue as separate kinds of waste.'),
        ('In the game', 'done', f'Families learn from each other: a root cellar or rain barrel seen working next door is copied, and newcomers bring practices of their own, the Whitcombs a root cellar and the Ashbys a rain barrel ({L(34)}). In 1827 the Whitcombs, Fosses and Holbrooks bring the knowing of a sown hay meadow ({L(48)}). From step 50 they learn all year, from the day they come, from what they see: the Hales\' ways most when they think well of them, and each other\'s, faster when they\'re close ({L(50)}).')],
    3: [('Partly', 'part', f'Exploration and the levels of understanding (observed, identified, evaluated …). Since {L(62)} the country round the valley has places that are heard of, seen or measured, found at the valley\'s work, from travellers, or by sending somebody for a day. The valley itself is still visible and known from the start, and the land beyond it is open to the eye.'),
        ('In the game', 'done', f'Visitors before the Pratts ({L(23)}): Jonas Reed with salt in June and September, Eli Crane the trapper in October, travelers now and then, each pausing the game. Clark Beddows comes on the first morning on or after 4 November 1824 if the log cabin is built and lived in, the old cabin is empty and someone visited before him: his labor, a bull for Bessie (she calves the next summer) and the improved stove, until 10 March 1825. Turned away, or not met: a later neighbor\'s bull; the stove from a traveling carpenter in the autumn of 1825.'),
        ('In the game', 'done', f'Requests that come to the player and reputation from behavior: the Pratts\' requests and what they think of the Hales ({L(19)}), and the children watching what their father does ({L(20)}). In its first year a family with a thin larder and time to spare offers the Hales work for food; from the second, families learn from their own troubles ({L(34)}).')],
    4: [('In the game', 'part', f'Seasons shape the work: planting and lifting in season, haying, butchering when it\'s cold, firewood by temperature. The grass comes up in April and stands full from July; what\'s mown or grazed is gone until the next summer ({L(49)}). Winter crafts, maintenance and education are not modeled yet.'),
        ('In the game', 'part', f'Children: what they can do grows with age, and they learn by doing. Since step 20 they record what they see their father do with the neighbors, with a tally of the household\'s ways ({L(20)}). From 1826 it takes in the hay money too, and Thomas\'s card says what he\'s learning from it: sharing, keeping, fair trade, or a mix ({L(35)}). Nothing yet acts on it when he grows up. This document is the one the owner said he was writing about Thomas.'),
        ('Settled', 'done', 'Thomas\'s age: eight at the start (owner: "8 not 9. Otherwise the principle is the same."). The document has been edited to match. Born 21 June 1815, he is eight when the Hales arrive on 1 March 1824.'),
        ('Not yet', 'todo', 'Aspirations, tools and their upkeep, and the long historical journal (Thomas Hale Park). Life histories and the journal already record events as they happen, which is the groundwork the document asks for.')],
    5: [('In the game', 'done', f'The project queue ({L(24)}): everything staked out, worked on in the player\'s order once the day\'s needs are met; reorder, set aside, take up again; outside help goes to the top. Declaring a project creates nothing. Paths, lanes and trails are projects too, cut after the buildings ({L(47)}). Not yet: fencing, exploring the higher ground.'),
        ('In the game', 'done', f'The Pratts arrive on their own schedule, not when a checklist is met; a third family waits for the curing offer ({L(20)}). The first agreement and the exchange between households are the first political precedents ({L(18)}, {L(19)}).'),
        ('In the game', 'done', f'Opportunities can be missed and choices have consequences: the curing offer can be declined, and a family treated badly can leave ({L(21)}).'),
        ('Under way', 'part', f'0.0.4 follows the document\'s sequence: the creek and the footbridge ({L(22)}), then visitors, salt and Clark ({L(23)}), then the project queue and neighbors ready for winter ({L(24)}), then traffic and the wagon trail behind the Hales ({L(25)}), then claims as property with founding households and leases ({L(26)}), then the third family, the Whitcombs, with a bull and cows ({L(27)}), then hay: ricks, the Whitcombs\' cattle on hay, hay in trade ({L(28)}), then the fourth family, the Ashbys, leasing the old cabin at a rent the Hales set ({L(29)}), then land changing hands, strips and rights of way ({L(30)}), then traffic on the trail, the ford and shared mending ({L(31)}). The 0.0.4 plan is done. Since then: saves you can name and go back to ({L(32)}), thatched ricks and a square starting lot ({L(33)}), families that learn ({L(34)}), and hay for coin, the first money ({L(35)}). See the {D} and the roadmap.')],
}


def stands_box(p):
    lis = ''.join(f'<li><span class="badge {c}">{lab}</span> {t}</li>' for lab, c, t in STANDS[p])
    return ('<aside class="dstands" aria-labelledby="stands-h"><h3 id="stands-h">Where the game stands</h3>'
            '<p>Against this part of the document, as of step 53 (3 December 2026). The document guides the build; each idea is taken up, changed or set aside as play shows what works.</p>'
            f'<ul>{lis}</ul></aside>')


def pfile(p):
    return f'early-game-{p}.html'


def pager(p):
    prev = f'<a href="{pfile(p - 1)}">← Part {ROMAN[p - 1]}</a>' if p > 1 else '<a href="early-game.html">← Overview</a>'
    nxt = f'<a href="{pfile(p + 1)}">Part {ROMAN[p + 1]} →</a>' if p < 5 else '<a href="early-game.html#conclusion">Conclusion →</a>'
    return f'<nav class="pager" aria-label="Parts">{prev}{nxt}</nav>'


for p, title, rng in PARTS:
    body = (f'<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / <a href="early-game.html">{SHORT}</a> / Part {ROMAN[p]}</p>'
            f'{pager(p)}<h2>Part {ROMAN[p]}<br><span class="dpart-title">{html.escape(title)}</span></h2><p class="dcredit">{CREDIT}</p>'
            '<p class="dsections">' + ' · '.join(f'<a href="#s{n}">{n}. {html.escape(sec[n]["title"])}</a>' for n in rng) + '</p>')
    for k in rng:
        body += f'<article class="dsection" id="s{k}"><h3>{k}. {html.escape(sec[k]["title"])}</h3>{render(sec[k]["els"])}</article>'
    body += stands_box(p) + pager(p) + '</section>'
    open(f'{OUT}/{pfile(p)}', 'w').write(page(f'Settlement — {SHORT}, Part {ROMAN[p]}: {title}', f'{TITLE}. Part {ROMAN[p]}: {title}.', body))

contents = '<ol class="dparts">' + ''.join(
    f'<li><a href="{pfile(p)}"><strong>Part {ROMAN[p]}: {html.escape(t)}</strong></a><ol>' +
    ''.join(f'<li><a href="{pfile(p)}#s{k}">{k}. {html.escape(sec[k]["title"])}</a></li>' for k in rng) + '</ol></li>'
    for p, t, rng in PARTS) + '</ol>'
concl = sec['Conclusion']['els']
# The working revision note is the last heading inside the conclusion.
cut = next(k for k, e in enumerate(concl) if e['kind'] == 'h4' and e['text'].startswith('Working revision'))
objective = sec['Design objective']['els'] if 'Design objective' in sec else intro
overview = (f'<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / {SHORT}</p>'
            f'<h2>{html.escape(TITLE)}</h2><p class="dcredit">{CREDIT} · 27 sections in five parts</p>'
            '<p class="dnote">About its pictures: the document has one drawing (below, and in Part I) and a set of diagrams, rebuilt here as text and arrows so they read on any screen. It cites no outside sources and contains no photographs.</p>'
            '<p class="lead">What the Hales do between a secure homestead and the arrival of more families: improvements, the creek and a footbridge, paths, the old cabin put to use, salt and visitors, Clark “The Phantom” Beddows and the first winter, knowledge as something people carry, and Thomas Hale growing up watching his father.</p>'
            f'<div class="why"><strong>How this document is used.</strong> It guides the build; it doesn\'t dictate it. Each idea is taken up, changed or set aside depending on what works for the flow of the game, and each of those calls goes into the {D}. Each part ends with a box saying where the game stands against it. The text is kept as written, apart from the owner\'s edits (see the revision note); its tables and diagrams were rebuilt for the web.</div>'
            f'{COVER}'
            f'<article class="dsection" id="objective"><h3>Design objective</h3>{render(objective)}</article>'
            f'<h3 id="contents">Contents</h3>{contents}'
            f'<article class="dsection" id="conclusion"><h3>Conclusion</h3>{render(concl[:cut])}</article>'
            f'<aside class="dstands" id="revision"><h3>Working revision note</h3>{render(concl[cut + 1:])}{EDIT_NOTE}</aside>'
            f'<nav class="pager" aria-label="Parts"><a href="../design.html">← Design docs</a><a href="{pfile(1)}">Part I →</a></nav></section>')
open(f'{OUT}/early-game.html', 'w').write(page(f'Settlement — {TITLE}', f'{TITLE}: a working design document for Settlement by the owner with Peter (ChatGPT).', overview))

# Stats for a sanity check
print('sections', [s['n'] for s in sections])
print('tables', sum(1 for s in sections for e in s['els'] if e['kind'] == 'table'),
      'diagrams', sum(1 for s in sections for e in s['els'] if e['kind'] == 'diagram'),
      'paras', sum(1 for s in sections for e in s['els'] if e['kind'] == 'p'))
