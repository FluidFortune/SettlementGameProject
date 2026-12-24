"""Thinking Forward: Transportation & Historical Geography (owner, 30 Nov 2026): parse the PDF and write
the Design docs pages.

design/thinking-forward.html (overview, the owner's framing, what it means for the build, contents) and
design/thinking-forward-1..5.html (Parts I-IV, then the sources ledger and Appendix A notes). Narrative text is
taken from the PDF; the original Settlement figure plates are rendered from it. Third-party screenshots and
photographs are reproduced as they are, with their credits (owner, 30 Nov: "Publish as they are"). Appendix B (the
earlier Revision 4, kept in the document as a facsimile) is reproduced as page images.
"""
import html, re, os
import pymupdf as fitz

ROOT = '/home/claude/projectsettlement'
OUT = f'{ROOT}/design'
IMG = f'{ROOT}/design/img/tf'
os.makedirs(IMG, exist_ok=True)
PDF = '/mnt/user-data/uploads/a4590d5a-settlement_thinking_forward_transportation_illustrated.pdf'
TITLE = 'Thinking Forward: Transportation & Historical Geography'
SHORT = 'Thinking forward'
CREDIT = ('The project owner\'s research study: the consequences of urban planning across generations. '
          'Expanded archival edition, 30 November 2026, with the additions of 1 December.')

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


def fix(t):
    # On the figure plates the PDF's font had no glyph for two characters, which came out as "?":
    # the slash in "Sections 19/20" (owner, 30 Nov: "The ? should be a /") and the apostrophe in
    # "founder's". Only plate text goes through here; the narrative has no such gaps (and its
    # web addresses have real question marks).
    t = re.sub(r'(?<=[a-z])\?(?=s\b)', '’', t)
    t = re.sub(r'(?<=\d)\?(?=\d)', '/', t)
    return t


def patch_plate_glyphs(page):
    """Paints over each missing-glyph "?" on a figure plate and sets the right character in its place."""
    pix = page.get_pixmap(dpi=144)
    sx = pix.width / page.rect.width
    for b in page.get_text('rawdict')['blocks']:
        for l in b.get('lines', []):
            for s in l['spans']:
                chars = s['chars']
                for i, c in enumerate(chars):
                    if c['c'] != '?':
                        continue
                    before = chars[i - 1]['c'] if i > 0 else ''
                    after = chars[i + 1]['c'] if i + 1 < len(chars) else ''
                    if before.isdigit() and after.isdigit():
                        rep = '/'
                    elif before.isalpha() and after == 's':
                        rep = "'"
                    else:
                        continue  # a real question mark ("...or bypass?")
                    r = fitz.Rect(c['bbox'])
                    px = pix.pixel(min(int((r.x0 + 0.4) * sx), pix.width - 1), min(int((r.y0 + 1.0) * sx), pix.height - 1))
                    bg = tuple(v / 255 for v in px[:3])
                    page.draw_rect(fitz.Rect(r.x0 - 0.2, r.y0, r.x1 + 0.2, r.y1), color=None, fill=bg, overlay=True)
                    col = s['color']
                    rgb = (((col >> 16) & 255) / 255, ((col >> 8) & 255) / 255, (col & 255) / 255)
                    w = fitz.get_text_length(rep, fontname='helv', fontsize=s['size'])
                    x = r.x0 + (r.width - w) / 2
                    page.insert_text((x, c['origin'][1]), rep, fontname='helv', fontsize=s['size'], color=rgb, overlay=True)


doc = fitz.open(PDF)

# Photographs the document credits on its plates whose bytes it couldn't embed; tf_commons.json holds the
# Commons records (artist, date, licence) fetched for them on 30 Nov 2026, each matching the document's credit.
import json as _json
COMMONS = _json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tf_commons.json')))
COMMONS_FOR_PLATE = {   # (Commons file, what it shows, who made it and when)
    46: [("File:Waterfront Park, Portland.jpg", "Tom McCall Waterfront Park, Portland", "Photograph by brx0, 18 March 2008")],
    48: [("File:I-480 from Hyatt Regency ca 1988.jpg", "The Embarcadero Freeway, San Francisco", "Photograph by Dng2000, 1988"),
         ("File:San Francisco-Embarcadero Freeway demolition.jpg", "The Embarcadero Freeway being torn down in front of the Ferry Building", "Photograph by Octoferret, 9 May 1991")],
    55: [("File:Rays Hill Tunnel - Andrew Carnegie - 1880s-edit.jpg", "Rays Hill Tunnel under construction for the South Pennsylvania Railroad", "Photographer unknown, 1884"),
         ("File:Abandoned PA TPK EB at Rays Hill Tunnel.jpg", "The abandoned Pennsylvania Turnpike at the Rays Hill Tunnel eastbound entrance", "Photograph by Dough4872, 26 July 2023")],
    59: [("File:Ridge Route ca 1920 1.jpg", "The Ridge Route along the Sierra Pelona crest", "Photographer unknown, circa 1920; published in Ben Blow, California Highways (1920)")],
    64: [("File:Beale's Cut 1872.jpg", "Beale's Cut at Fremont Pass", "Photographer unknown, 1872; A. B. Perkins collection")],
}
PLATE_SKIP = {6}  # the navigation note

# ---------------------------------------------------------------- read the narrative and the plates in order
els = []  # dicts: kind = part | h | p | cap | fig | ledger | note


def add_par(text, y, pno, size_kind='p'):
    text = text.strip()
    if not text:
        return
    els.append({'kind': size_kind, 'text': text, 'page': pno})


def render_clip(pno, rect, name, alt, caption=''):
    pix = doc[pno - 1].get_pixmap(dpi=140, clip=rect)
    path = f'{IMG}/{name}.jpg'
    pix.save(path, jpg_quality=82)
    els.append({'kind': 'fig', 'src': f'img/tf/{name}.jpg', 'alt': alt, 'cap': caption, 'w': pix.width, 'h': pix.height, 'page': pno})


for pno in range(5, 83):
    p = doc[pno - 1]
    t = p.get_text()
    if 'FIGURE PLATE' in t:
        if pno in PLATE_SKIP:
            continue
        # The plate's title (23 pt) and subtitle (11 pt) make the alt text and caption.
        title, sub = [], []
        for b in p.get_text('dict')['blocks']:
            for l in b.get('lines', []):
                s = l['spans'][0]
                txt = ''.join(x['text'] for x in l['spans']).strip()
                if round(s['size']) >= 20:
                    title.append(txt)
                elif round(s['size']) == 11 and l['bbox'][1] < 160:
                    sub.append(txt)
        tt = fix(' '.join(title))
        patch_plate_glyphs(p)
        render_clip(pno, fitz.Rect(30, 48, 582, 742), f'plate-{pno:02d}', f'Figure plate: {tt}', fix(' '.join(sub)))
        els[-1]['title'] = tt
        # The photographs the plate names but the PDF couldn't embed ("Image not embedded:
        # download unavailable"), fetched from the Wikimedia Commons records it cites.
        for key, label, by in COMMONS_FOR_PLATE.get(pno, []):
            c = COMMONS[key]
            lic = f'<a href="{c["license_url"]}">{html.escape(c["license"])}</a>' if c.get('license_url') else html.escape(c['license'])
            els.append({'kind': 'fig', 'src': c['file'], 'w': c['w'], 'h': c['h'], 'page': pno, 'commons': True,
                        'alt': f'{label}. {by}.',
                        'credit': f'{html.escape(label)}. {html.escape(by)}. {lic}, via <a href="{c["page"]}">Wikimedia Commons</a>.'})
        continue
    if 'Narrative and research record' not in t:
        continue
    d = p.get_text('dict')
    prev_y = None
    cur = None  # (kind, text, last_y)
    table_box = None
    diag_box = None
    lines = []
    for b in d['blocks']:
        if b['type'] == 1:
            lines.append({'image': b, 'bbox': b['bbox']})  # a research screenshot or photograph, kept in place
            continue
        for l in b.get('lines', []):
            lines.append(l)
    lines.sort(key=lambda l: (round(l['bbox'][1]), l['bbox'][0]))
    nimg = 0
    for l in lines:
        if 'image' in l:
            if cur:
                els.append({'kind': cur[0], 'text': cur[1].strip(), 'page': pno})
                cur = None
            nimg += 1
            b = l['image']
            name = f'exhibit-{pno:02d}-{nimg}.{b.get("ext", "jpeg").replace("jpeg", "jpg")}'
            open(f'{IMG}/{name}', 'wb').write(b['image'])
            els.append({'kind': 'fig', 'src': f'img/tf/{name}', 'alt': 'Research image', 'cap': '', 'w': b['width'], 'h': b['height'], 'page': pno, 'exhibit': True})
            prev_y = l['bbox'][3]
            continue
        s = l['spans'][0]
        size = round(s['size'], 1)
        color = s['color']
        txt = ''.join(x['text'] for x in l['spans'])
        y0, y1 = l['bbox'][1], l['bbox'][3]
        if (size == 8.0 and color == 0x536473) or size == 7.5 or size in (8.7, 10.0):
            continue  # running heads, page numbers, contents
        if size == 8.5 and color in (0x0, 0xffffff):
            r = fitz.Rect(l['bbox'])
            table_box = r if table_box is None else table_box | r
            continue
        if size == 8.0 and color == 0x202b37:
            r = fitz.Rect(l['bbox'])
            diag_box = r if diag_box is None else diag_box | r
            continue
        kind = {19.0: 'part', 13.2: 'h', 10.3: 'p', 8.5: 'cap', 9.0: 'ledger'}.get(size, 'p')
        if kind == 'ledger':
            if cur:
                els.append({'kind': cur[0], 'text': cur[1].strip(), 'page': pno})
                cur = None
            if txt.startswith('['):
                els.append({'kind': 'ledger', 'id': txt.split(']')[0] + ']', 'text': txt, 'desc': '', 'url': '', 'page': pno})
            elif els and els[-1]['kind'] == 'ledger':
                if color == 0x1f5579:
                    els[-1]['url'] += txt.strip()
                else:
                    els[-1]['desc'] = (els[-1]['desc'] + ' ' + txt).strip()
            else:
                els.append({'kind': 'note', 'text': txt.strip(), 'page': pno})
            prev_y = y1
            continue
        # Inline reference markers in the blue link colour stay as text.
        if cur and cur[0] == kind and kind in ('p', 'cap', 'part', 'h') and prev_y is not None and y0 - prev_y < (9 if kind != 'part' else 14):
            joiner = '' if cur[1].endswith('-') and not cur[1].endswith(' -') else ' '
            if round(y0) == round(cur[2] - (y1 - y0)) or abs(y0 - (prev_y - (y1 - y0))) < 2:
                joiner = ' '
            cur[1] += joiner + txt.strip()
        else:
            if cur:
                els.append({'kind': cur[0], 'text': cur[1].strip(), 'page': pno})
            cur = [kind, txt.strip(), y1]
        cur[2] = y1
        prev_y = y1
    if cur:
        els.append({'kind': cur[0], 'text': cur[1].strip(), 'page': pno})
    if diag_box is not None:
        # An original Settlement relationship diagram drawn on the page (vector).
        r = fitz.Rect(36, max(diag_box.y0 - 12, 40), 576, diag_box.y1 + 14)
        render_clip(pno, r, f'diagram-{pno:02d}', 'Original Settlement relationship diagram: historical Covina–Pomona / Holt relationship (schematic), not to scale')
    if table_box is not None:
        r = fitz.Rect(36, table_box.y0 - 6, 576, table_box.y1 + 6)
        render_clip(pno, r, f'table-{pno:02d}', 'The corrected directional-movement matrix for the Hollywood Split: which of the twelve movements exist')

# ---------------------------------------------------------------- join paragraphs split across pages
merged = []
for e in els:
    if merged and e['kind'] == 'p' and merged[-1]['kind'] == 'p' and e['page'] != merged[-1]['page'] \
            and not re.search(r'[.:;?!"”’)\]]$', merged[-1]['text']) and e['text'][:1].islower():
        merged[-1]['text'] += ' ' + e['text']
        continue
    merged.append(e)
els = merged
# Ledger entries whose images are now on the pages (part 3 holds sections 41-60, part 1 sections 1-20D).
LEDGER_SHOWN = {'IMG1': 'thinking-forward-3.html#photo-commons-rays-hill-1884',
                'IMG2': 'thinking-forward-3.html#photo-commons-rays-hill-2023',
                'SG4': 'thinking-forward-1.html#photo-usgs-pomona-1894-detail'}
# [SG4] is the 1894 USGS Pomona sheet the document cites for the Covina–Spadra road ("download unavailable" in
# its ledger). It is a federal map (public domain); fetched from the USGS link in the ledger on 30 Nov 2026.
USGS_URL = 'https://prd-tnm.s3.amazonaws.com/StagedProducts/Maps/HistoricalTopo/PDF/CA/62500/CA_Pomona_298639_1894_62500_geo.pdf'
for k, e in enumerate(els):
    if e['kind'] == 'p' and '[SG4, SG5]' in e['text']:
        note = ('Cited in the document as [SG4]; its ledger says the download was unavailable, so it is shown here '
                'from the USGS file the ledger links.')
        by = (f'U.S. Geological Survey, Pomona quadrangle, 1:62,500, surveyed 1894. Public domain (U.S. federal work), '
              f'via the <a href="{USGS_URL}">USGS historical topographic map collection</a>.')
        els[k + 1:k + 1] = [
            {'kind': 'fig', 'commons': True, 'src': 'img/tf/usgs-pomona-1894-detail.jpg', 'w': 1280, 'h': 1013, 'page': e['page'],
             'alt': 'Detail of the 1894 USGS Pomona sheet: Covina, San Dimas, Pomona, Spadra and the San Jose Hills between them.',
             'credit': 'The country between Covina and Pomona in 1894: Covina, San Dimas, Lordsburg, Pomona, Spadra and the San Jose Hills, with the roads of the time. Detail. ' + by, 'note': note},
            {'kind': 'fig', 'commons': True, 'src': 'img/tf/usgs-pomona-1894.jpg', 'w': 1280, 'h': 1598, 'page': e['page'],
             'alt': 'The whole 1894 USGS Pomona quadrangle.',
             'credit': 'The whole Pomona sheet. ' + by, 'note': note}]
        break
for k, e in enumerate(els):
    if e.get('exhibit'):
        for f in els[k + 1:k + 4]:
            if f['kind'] in ('cap', 'h', 'p'):
                e['alt'] = f['text'][:240]
                break
for e in els:
    if e['kind'] == 'fig':
        for k in ('cap', 'alt'):
            if k in e and isinstance(e[k], str):
                e[k] = fix(e[k])

# ---------------------------------------------------------------- split into parts
PARTS = [  # number, file title, heading prefix that starts it
    (0, 'Overview', None),
    (1, 'Los Angeles as a historical case study', 'Part I '),
    (2, 'Translating historical geography into the simulation', 'Part II '),
    (3, 'Abandoned networks, infrastructure removal and adaptive reuse', 'Part III '),
    (4, 'The Ridge Route, Butterfield Overland Mail and the original wagon road', 'Part IV '),
    (5, 'Sources, image provenance and recovered research', 'Source and image'),
]
ROMAN = {1: 'I', 2: 'II', 3: 'III', 4: 'IV', 5: 'V'}
bucket = {i: [] for i, _, _ in PARTS}
cur = 0
for e in els:
    if e['kind'] in ('part', 'h'):
        for i, _, pref in PARTS:
            if pref and e['text'].startswith(pref):
                cur = i
    bucket[cur].append(e)


def slug(t):
    m = re.match(r'^(\d+[A-Z]?)\.', t)
    return 's' + m.group(1).lower() if m else 'x-' + re.sub(r'[^a-z0-9]+', '-', t.lower()).strip('-')[:40]


REF_RE = re.compile(r'\[((?:L|LA|N|R|IMG|SGV|P|B|S|C|A|D|E|F|G|H|M|U|T|W|X|Y|Z)[-A-Za-z0-9]*)\]')


EXHIBITS = {}  # IMG_7074 -> its Appendix A anchor on the sources page


def inline(t):
    t = html.escape(t)
    # Research screenshots named in the text (IMG_7074 ...) link to their Appendix A description:
    # the images themselves aren't reproduced on the site.
    t = re.sub(r'\b(IMG_\d+)(\.jpe?g)?\b', lambda m: (f'<a class="dref" href="thinking-forward-5.html#{EXHIBITS[m.group(1)]}" title="Research exhibit, described in Appendix A; the screenshot isn\'t reproduced on this site">{m.group(0)}</a>' if m.group(1) in EXHIBITS else m.group(0)), t)
    t = REF_RE.sub(lambda m: f'<a class="dref" href="thinking-forward-5.html#ref-{m.group(1).lower()}">[{m.group(1)}]</a>', t)
    t = re.sub(r'(https?://\S+)', lambda m: f'<a href="{m.group(1)}">{m.group(1)}</a>', t)
    return t


def render(items):
    out = []
    for e in items:
        k = e['kind']
        if k == 'part':
            continue
        if k == 'h':
            out.append(f'<h3 id="{slug(e["text"])}">{inline(e["text"])}</h3>')
        elif k == 'p':
            out.append(f'<p>{inline(e["text"])}</p>')
        elif k == 'cap':
            low = e['text'].lower()
            out.append(f'<p class="dnote"><small>{inline(e["text"])}</small></p>')
        elif k == 'fig' and e.get('commons'):
            fid = 'photo-' + os.path.splitext(os.path.basename(e['src']))[0]
            out.append(f'<figure class="dfig" id="{fid}"><a href="{e["src"]}"><img src="{e["src"]}" alt="{html.escape(e["alt"])}" width="{e["w"]}" height="{e["h"]}" loading="lazy"></a>'
                       f'<figcaption>{e["credit"]} <small>{e.get("note", "Named in the document; the PDF couldn\'t embed it, so it is shown here from the Commons record the document cites.")}</small></figcaption></figure>')
        elif k == 'fig':
            cap = e.get('cap') or ''
            out.append(f'<figure class="dfig"><a href="{e["src"]}"><img src="{e["src"]}" alt="{html.escape(e["alt"])}" width="{e["w"]}" height="{e["h"]}" loading="lazy"></a>'
                       f'<figcaption>{html.escape(e.get("title", ""))}{": " if e.get("title") and cap else ""}{inline(cap)} <small>{"Research image from the document; its credit is in the caption below." if e.get("exhibit") else "Original Settlement graphic from the document."}</small></figcaption></figure>')
        elif k == 'ledger':
            rid = e['id'].strip('[]')
            url = e['url']
            link = f'<br><a href="{html.escape(url)}">{html.escape(url)}</a>' if url else ''
            shown = LEDGER_SHOWN.get(rid)
            if shown:
                link += f'<br><em>Now shown with the text: <a href="{shown}">view it there</a>.</em>'
            out.append(f'<li id="ref-{rid.lower()}"><strong>{inline(e["text"])}</strong> <span>{inline(e["desc"])}</span>{link}</li>')
        elif k == 'note':
            out.append(f'<p class="dnote"><small>{inline(e["text"])}</small></p>')
    s = '\n'.join(out)
    s = re.sub(r'(<li id="ref-.*?</li>\n?)+', lambda m: '<ul class="dledger">' + m.group(0) + '</ul>', s, flags=re.S)
    return s


for e in bucket[5]:
    if e['kind'] == 'h':
        m = re.search(r'(IMG_\d+)', e['text'])
        if m:
            EXHIBITS[m.group(1)] = slug(e['text'])

# ---------------------------------------------------------------- where the game stands, part by part (as of step 31)
STANDS = {
    1: [('done', 'In the game', 'Geography before infrastructure: the valley has real terrain, a creek that floods and freezes, and slopes that cost work to build on. The footbridge is placed by the player and has a history (step 22).'),
        ('done', 'In the game', 'The valley trail follows the creek, where wagons can manage the grade, not the shortest line, and keeps outside the Hales\' claim (step 25).'),
        ('done', 'In the game', 'The player plots paths, lanes and trails, and the terrain decides where they can go: a lane manages about 1 in 6 and a wagon trail 1 in 8, so a lane down to the Hales\' house from the valley trail slants across the bank below it (step 47).'),
        ('part', 'Not yet', 'Directional movements at junctions (the Hollywood Split): there are no junctions yet to need them.')],
    2: [('done', 'In the game', 'Stable identifiers and dated records for every building, claim, road, right of way, lease and agreement, each with its own history; the founding agreement\'s public ways to the water; property and access rights (claims, parcels, easements, leases); a versioned save format; the simulation kept separate from the drawing (§37, §55).'),
        ('done', 'In the game', 'The wagon road\'s alignment, purpose (one stretch of the road between two towns), who cut it, its ford, its condition and every mending (steps 25 and 31).'),
        ('done', 'In the game', 'Every path, lane and trail the player plots is a record from the day it\'s staked: its line, what it joins ("The footpath from the house to the creek"), the trees felled for it, who cut it and when, and its history; one stopped halfway keeps the part that was cut (step 47).'),
        ('next', 'Gap', 'The corridor isn\'t yet separate from the physical road (§21): the trail record is both. Nor are crossings (the footbridge, the ford) records of their own.'),
        ('next', 'Gap', 'An unbuilt proposal is erased: a trail put off with "later" is deleted the next year. §28 says it should stay in the record.'),
        ('next', 'Gap', 'No dated geometry or historical map yet: a road\'s alignment is kept only as it is now (§36, §38).'),
        ('done', 'Agreed', 'Guardrails (§40): no forced urbanization, no technology before its time, terrain that matters, no erasing inconvenient history, a community may stay small.'),
        ('done', 'In the game', 'Terrain that matters, for the land\'s yield too: the creek flats grow about twice the grass of the hillsides, trees shade it, and haying and grazing take no more than a summer grows (step 49).')],
    3: [('done', 'In the game', 'A small case of physical persistence: a family that leaves keeps its claim and its empty cabin stands; a later family can rent it (step 30).'),
        ('part', 'Not yet', 'Abandonment, removal and reuse of infrastructure: nothing in the valley is old enough yet. The records kept now (§55) are what will make it possible.')],
    4: [('done', 'In the game', 'The original wagon road is recorded from the first proposal: who agreed to cut it and how, who cut it, the trees felled, its traffic, wear and mending, and the ford where the road crosses to the pass.'),
        ('done', 'Agreed', 'A substantial bridge around 1830; a road crew that becomes a highway department; a railroad and a depot, eventually (owner, 29 November).'),
        ('done', 'In the game', 'The road already brings trade: from 1826 travellers buy the Hales\' spare hay for coin, the valley\'s first money (step 35); Jonas Reed keeps a trading post on it from 1826 and a store from 1827 (steps 36 and 40); families short of food barter with travellers (step 42).'),
        ('part', 'A test', 'Historical geography beneath the modern landscape (§67), tried on real ground outside the 1827 game (22 December): a corridor of Los Angeles County drawn as of about 1931 from the County Surveyor\'s sheets of 1929–30 and today\'s map. The 1929–30 road\'s line lies under today\'s freeway, the road it replaced is still a street under another name, and three surveyed lines were abandoned before one was built. What it asks of the game: a route\'s line, its successive surfaces and its names kept as separate records. <a href="../decisions/the-scenarios.html#the-same-ground-in-another-year-try-it">In the decision tree</a>.'),
        ('next', 'Open', 'Early transport decisions §73 brings forward: improving the road to draw trade, a stagecoach station, Thomas Hale and a mail contract, a neighbouring settlement offering a better route.')],
    5: [('done', 'On this site', 'The research screenshots and photographs are reproduced as they are, with their credits (owner, 30 November). Appendix B, the earlier Revision 4, follows as page images.')],
}


def stands_box(p):
    lis = ''.join(f'<li><span class="badge {c}">{lab}</span> {t}</li>' for c, lab, t in STANDS[p])
    return ('<aside class="dstands" aria-labelledby="stands-h"><h3 id="stands-h">Where the game stands</h3>'
            '<p>Against this part of the document, as of step 53 (3 December 2026). The document guides the build; each idea is taken up, changed or set aside as play shows what works.</p>'
            f'<ul>{lis}</ul></aside>')


def pfile(p):
    return 'thinking-forward.html' if p == 0 else f'thinking-forward-{p}.html'


def pager(p):
    prev = f'<a href="{pfile(p - 1)}">← {"Overview" if p == 1 else "Part " + ROMAN[p - 1]}</a>'
    nxt = f'<a href="{pfile(p + 1)}">{"Sources" if p == 4 else "Part " + ROMAN[p + 1]} →</a>' if p < 5 else '<a href="thinking-forward-6.html">Appendix B →</a>'
    return f'<nav class="pager" aria-label="Parts">{prev}{nxt}</nav>'


def sections_of(items):
    return [e['text'] for e in items if e['kind'] == 'h']


for p, ptitle, _ in PARTS[1:]:
    items = bucket[p]
    heads = sections_of(items)
    label = f'Part {ROMAN[p]}' if p < 5 else 'Sources'
    body = (f'<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / <a href="thinking-forward.html">{SHORT}</a> / {label}</p>'
            f'{pager(p)}<h2>{label}<br><span class="dpart-title">{html.escape(ptitle)}</span></h2><p class="dcredit">{CREDIT}</p>'
            '<p class="dsections">' + ' · '.join(f'<a href="#{slug(h)}">{html.escape(h)}</a>' for h in heads) + '</p>'
            + render(items) + stands_box(p) + pager(p) + '</section>')
    open(f'{OUT}/{pfile(p)}', 'w').write(page(f'Settlement — {SHORT}: {label}', f'{TITLE}, {label}: {ptitle}.', body, foot=f'{SHORT} / {label}'))

# ---------------------------------------------------------------- the overview
front = render([e for e in bucket[0] if e['kind'] != 'fig'])
toc = ''
for p, ptitle, _ in PARTS[1:]:
    heads = sections_of(bucket[p])
    label = f'Part {ROMAN[p]}' if p < 5 else 'Sources and Appendix A'
    toc += (f'<li><a href="{pfile(p)}"><strong>{label}: {html.escape(ptitle)}</strong></a><br><small>'
            + ' · '.join(f'<a href="{pfile(p)}#{slug(h)}">{html.escape(h)}</a>' for h in heads) + '</small></li>')
toc += '<li><a href="thinking-forward-6.html"><strong>Appendix B: the earlier Revision 4, as kept in the document</strong></a></li>'
ov = f'''<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / {SHORT}</p>
<nav class="pager" aria-label="Parts"><a href="../design.html">← Design docs</a><a href="thinking-forward-1.html">Part I →</a></nav>
<h2>{html.escape(TITLE)}</h2><p class="dcredit">{CREDIT}</p>
<div class="why"><strong>Why this document is here.</strong> The owner, 30 November 2026: "There's a lot of philosophy involved in how the game is being sketched because the plan is obviously not to just have this be a build out for an American frontier or something." And: "We're not thinking about 1830. We're thinking about what an 1830 landscape may look like in 1880, 1930 … 2030." It isn't a design document in the usual sense. It's the study behind why the game is built the way it is: to record the first footpath, crossing and wagon road so that a player generations later can tell why a road curves, why a bridge crosses nothing, or why a park runs unusually straight through a city.</div>
<h3>What it means for the build now</h3>
<p>The document is clear that the early game shouldn't simulate freeways. It should keep the information that later eras will need (§37, §55), and keep the guardrails (§40). Against the game as of step 53:</p>
<ul>
<li><strong>Already recorded:</strong> stable identifiers and histories for every building, claim, road, right of way, lease and agreement; the founding agreement's public ways to the water; ownership and access rights; the wagon road's alignment, purpose, builders, ford, condition and mending; each path, lane and trail the player makes, with what it joins and who cut it; the creek's floods; a versioned save; the simulation separate from the drawing.</li>
<li><strong>Gaps it points out:</strong> a corridor kept separate from the road that serves it (§21); crossings as records of their own; unbuilt proposals kept rather than deleted (§28); dated geometry, so a historical map can be drawn (§36, §38); a project's lifecycle recorded stage by stage (§27).</li>
<li><strong>Real history, or a path it didn't take:</strong> the owner, 3 December, sees a later game that leaves the family to follow the building of the place, with the game's history and real history shaping its decisions, or not ("building a rail-centric Los Angeles with evolved rails in the 1960's instead of focusing on building as many freeways"). The first steps are in: when the household dies the player carries on as another family, and a family's place keeps its record when they're gone (<a href="../log/step-51.html">step 51</a>); or carries on as Jonas Reed, keeping his store (<a href="../log/step-52.html">step 52</a>).</li>
<li><strong>Guardrails (§40):</strong> don't force urbanization; don't bring in technologies before their time; terrain isn't cosmetic; don't erase inconvenient history; allow disagreement and more than one kind of success; a community may stay small.</li>
</ul>
<p>Those gaps are recorded as open in the <a href="../decisions.html">decision tree</a>. Each part of the document ends with where the game stands against it.</p>
{front}
<h3>Contents</h3>
<ol class="dtf-toc">{toc}</ol>
<p class="dnote"><small>On this website: the whole expanded archival edition, with its original Settlement figure plates and its research screenshots and photographs, credited as in the document. The Wikimedia Commons photographs it names were never in the PDF (it says "image not embedded" for each); they are shown here from the Commons records it cites, with their credits and licences. <a href="thinking-forward-6.html">Appendix B</a>, the complete earlier Revision 4, is reproduced as page images.</small></p>
<nav class="pager" aria-label="Parts"><a href="../design.html">← Design docs</a><a href="thinking-forward-1.html">Part I →</a></nav></section>'''
open(f'{OUT}/thinking-forward.html', 'w').write(page(f'Settlement — {TITLE}', 'The owner\'s study of how an urban landscape acquires its history, and why Settlement records what it does from the first footpath on.', ov, foot=SHORT))

print({p: (len(bucket[p]), len(sections_of(bucket[p]))) for p in bucket}, 'figs', sum(1 for e in els if e['kind'] == 'fig'))


# ---------------------------------------------------------------- Appendix B: the earlier Revision 4, as page images
figs = []
for pno in range(83, len(doc) + 1):
    pix = doc[pno - 1].get_pixmap(dpi=110)
    name = f'rev4-{pno:03d}.jpg'
    pix.save(f'{IMG}/{name}', jpg_quality=78)
    figs.append(f'<figure class="dfig"><a href="img/tf/{name}"><img src="img/tf/{name}" alt="Revision 4, page {pno - 82} of the facsimile" width="{pix.width}" height="{pix.height}" loading="lazy"></a><figcaption>Revision 4, facsimile page {pno - 82} (page {pno} of the archival edition).</figcaption></figure>')
pager6 = '<nav class="pager" aria-label="Parts"><a href="thinking-forward-5.html">← Sources</a><a href="thinking-forward.html">Overview →</a></nav>'
body6 = (f'<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / <a href="thinking-forward.html">{SHORT}</a> / Appendix B</p>'
         f'{pager6}<h2>Appendix B<br><span class="dpart-title">The earlier Revision 4, as kept in the document</span></h2><p class="dcredit">{CREDIT}</p>'
         '<p>The archival edition keeps the complete earlier Revision 4 at the back, as a facsimile, so nothing from it is lost. Its pages are reproduced here as they are. The narrative in Parts I to IV follows Revision 4\'s numbering.</p>'
         + ''.join(figs) + pager6 + '</section>')
open(f'{OUT}/thinking-forward-6.html', 'w').write(page(f'Settlement — {SHORT}: Appendix B', f'{TITLE}, Appendix B: the earlier Revision 4, as page images.', body6, foot=f'{SHORT} / Appendix B'))
print('appendix B pages', len(figs))


# The Early Routes Amendment (1 Dec): sections 67A-67B and sources E1-E10; then the expanded edition's new
# sections (1A-1E, 15A, 20E) and references G1-G11.
exec(open("/home/claude/sitegen/tf_early_routes.py").read())
exec(open("/home/claude/sitegen/tf_new_sections.py").read())
