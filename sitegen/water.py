"""Water, Historical Geography and Economic Transformation (owner, 1 Dec 2026): the companion volume to Thinking
Forward. Parses the PDF and writes the Design docs pages.

design/water.html              overview: why it's here, what it means for the build, contents
design/water-1..7.html         the fifteen sections and 9A-9C, two or three to a page (pages stay short)
design/water-8.html            sources [1]-[22], references G1-G11 as used here, the image ledger, revision record

Text, tables and the thirteen original figures come straight from the PDF (water_parse.py; 9A-9C through plates.py).
The outside images the document names but could only link ("linked, not embedded") are shown from their source
records with credit where the record is public domain or freely licensed (owner, 29-30 Nov: images by others stay
in, credited with a source link). The circa-1850 habitat reconstruction stays link-only: the document identifies
its copyright and no permission is established.

Images fetched 1 Dec 2026 into sitegen/water_img/ (kept in the repo so the generator can run again):
  map1873.jpg        Commons, File:Map of the San Joaquin, Sacramento and Tulare Valleys 1873 - Tulare Valley.jpg (PD)
  johnson1862.jpg, johnson1862-detail.jpg   Commons, 1862 Johnson Map ... Geographicus (PD)
  basin.png          Commons, File:Tularebasinmapnew-01.png (CC BY-SA 4.0, Shannon1)
  poland.jpg         Commons, File:Gwsanjoaquin.jpg (USGS, PD)
  tulare-2022.jpg, tulare-2023.jpg (+ -large)   NASA Earth Observatory, Return of Tulare Lake
"""
import html, os, re, shutil, sys
import pymupdf as fitz
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import water_parse, plates

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = '/home/claude/projectsettlement'
OUT = f'{ROOT}/design'
IMG = f'{OUT}/img/water'
SRC = f'{HERE}/water_img'
os.makedirs(IMG, exist_ok=True)
PDF = '/mnt/user-data/uploads/877ec963-settlement_water_historical_geography_r2.pdf'
TITLE = 'Water, Historical Geography and Economic Transformation'
SHORT = 'Water'
SUB = 'Tulare Lake, California’s engineered watershed, and the long-term consequences of resource development'
CREDIT = 'The project owner\'s research study, companion volume to Thinking Forward. Revision 1, 1 December 2026.'
STEP = 43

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


doc = fitz.open(PDF)
els = water_parse.elements(doc, IMG)

# ---------------------------------------------------------------- sections and chapters
sections = []  # {'key', 'title', 'items'}
for e in els:
    if e['kind'] == 'h':
        m = re.match(r'^(\d+[A-Z]?)\.', e['text'])
        key = 's' + m.group(1).lower() if m else 'opening'
        sections.append({'key': key, 'title': e['text'], 'items': []})
    else:
        sections[-1]['items'].append(e)
SEC = {s['key']: s for s in sections}

CHAPTERS = [  # file number, label, the sections on it
    (1, 'Opening premise and sections 01–02', ['opening', 's01', 's02']),
    (2, 'Sections 03–04', ['s03', 's04']),
    (3, 'Sections 05–06', ['s05', 's06']),
    (4, 'Sections 07–08', ['s07', 's08']),
    (5, 'Sections 09 and 9A–9C', ['s09', 's9a', 's9b', 's9c']),
    (6, 'Sections 10–12', ['s10', 's11', 's12']),
    (7, 'Sections 13–15', ['s13', 's14', 's15']),
]
assert sorted(k for _, _, ks in CHAPTERS for k in ks) == sorted(SEC), sorted(SEC)
WHERE = {k: n for n, _, ks in CHAPTERS for k in ks}
NSRC = 8


def cfile(n):
    return 'water.html' if n == 0 else f'water-{n}.html'


# ---------------------------------------------------------------- references
def refs(t):
    """[1], [6, 7], [11–13] -> links to the sources page; [G1, G3] likewise."""
    def one(m):
        inner = m.group(1)
        out = re.sub(r'G?\d+', lambda x: f'<a class="dref" href="{cfile(NSRC)}#ref-{x.group(0).lower()}">{x.group(0)}</a>', inner)
        return f'[{out}]'
    return re.sub(r'\[((?:G?\d+)(?:(?:, |–|-)G?\d+)*)\]', one, t)


# ---------------------------------------------------------------- outside images the document links but couldn't embed
def put(name, dst=None, width=None, quality=84):
    """Copy an image from sitegen/water_img into the site (scaled down if asked); returns (file, w, h)."""
    dst = dst or name
    im = Image.open(f'{SRC}/{name}')
    if width and im.width > width:
        im = im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)
    if dst.endswith('.jpg'):
        im.convert('RGB').save(f'{IMG}/{dst}', quality=quality)
    else:
        im.save(f'{IMG}/{dst}', optimize=True)
    return dst, im.width, im.height


def ofig(fid, file, w, h, alt, credit, note, big=None, cls='dfig'):
    return (f'<figure class="{cls}" id="{fid}"><a href="img/water/{big or file}"><img src="img/water/{file}" alt="{html.escape(alt)}" width="{w}" height="{h}" loading="lazy"></a>'
            f'<figcaption>{credit} <small>{note}</small></figcaption></figure>')


C = 'https://commons.wikimedia.org/wiki/'
NOT_EMBEDDED = 'Named in the document, which could only link it; shown here from the record it cites.'
OUTSIDE = {}
f, w, h = put('map1873.jpg', width=1600)
OUTSIDE['Historical map: Board of Commissioners'] = ofig(
    'img-1873-map', f, w, h,
    'The Tulare Valley sheet of the 1873 irrigation map: Tulare Lake, Buena Vista and Kern lakes, the rivers coming down from the Sierra Nevada, and the survey grid over the valley floor.',
    f'Board of Commissioners on Irrigation, <em>Map of the San Joaquin, Sacramento and Tulare Valleys, State of California</em>, 1873: the Tulare Valley sheet. Public domain; David Rumsey Map Collection, via <a href="{C}File:Map_of_the_San_Joaquin,_Sacramento_and_Tulare_Valleys_1873_-_Tulare_Valley.jpg">Wikimedia Commons</a>.',
    NOT_EMBEDDED)
OUTSIDE['Historical habitat reconstruction'] = ('<p class="dnote"><small>Not shown on this site: the document identifies the reconstruction\'s copyright '
                                                'and no permission is established, so it stays a link, in the sources.</small></p>')
f, w, h = put('johnson1862.jpg', width=1600)
f2, w2, h2 = put('johnson1862-detail.jpg')
JN = (f'Alvin Jewett Johnson, <em>Johnson\'s California, Territories of New Mexico and Utah</em>, Johnson and Ward, 1862. Public domain; '
      f'<a href="{C}File:1862_Johnson_Map_of_California,_Nevada,_Utah,_Colorado,_New_Mexico_and_Arizona_-_Geographicus_-_CANMUT-johnson-1862.jpg">Wikimedia Commons</a> (scan given by Geographicus Rare Antique Maps).')
JNOTE = ('The document cites Arizona State University Library\'s scan of this map and says the use conditions for that scan aren\'t established. '
         'This is another scan of the same published sheet, from a public-domain record.')
OUTSIDE['Alvin Jewett Johnson, 1862'] = (
    ofig('img-1862-johnson-detail', f2, w2, h2,
         'Detail of the 1862 Johnson map: Tulare Lake with the Kings, Tule, White and Kern rivers, Visalia to its east, Buena Vista and Kern lakes, and Tejon Pass to the south.',
         'The southern Central Valley on the 1862 map: Tulare Lake, Visalia on the eastern side, Buena Vista and Kern lakes, and Tejon Pass. Detail. ' + JN, JNOTE)
    + ofig('img-1862-johnson', f, w, h, 'The whole 1862 Johnson map of California with the territories of Utah, Nevada, Colorado, New Mexico and Arizona.', 'The whole sheet. ' + JN, JNOTE))
f, w, h = put('basin.png', dst='basin.jpg', quality=86)
OUTSIDE['Comparative source maps'] = (
    '<p class="dnote"><small>The 1873 sheet is shown with <a href="water-1.html#img-1873-map">section 01</a>.</small></p>'
    + ofig('img-modern-basin', f, w, h,
           'Modern map of the Tulare Basin: the Kings, Kaweah, Tule and Kern rivers, the Friant-Kern Canal and the California Aqueduct, the dry Tulare lakebed, and the cities of Fresno, Visalia and Bakersfield.',
           f'The Tulare Basin today: rivers, canals, the California Aqueduct and the dry lakebed. Map by Shannon1, 2016, <a href="https://creativecommons.org/licenses/by-sa/4.0/">CC BY-SA 4.0</a>, via <a href="{C}File:Tularebasinmapnew-01.png">Wikimedia Commons</a>.',
           'The document left this map as a link because it hadn\'t verified the licence; the Commons record gives it as CC BY-SA 4.0, so it is shown with that credit.'))
f, w, h = put('poland.jpg')
OUTSIDE['USGS Denver Library Photographic Collection'] = ofig(
    'img-poland-1977', f, w, h,
    'Joseph Poland of the USGS standing beside a utility pole southwest of Mendota; signs high on the pole mark where the land surface was in 1925 and 1955, and at his feet in 1977.',
    f'Joseph F. Poland beside the pole that marks the former land surface southwest of Mendota: 1925 at the top, 1955 below it, 1977 at the ground. U.S. Geological Survey photograph, about 1977. Public domain, via <a href="{C}File:Gwsanjoaquin.jpg">Wikimedia Commons</a>.',
    NOT_EMBEDDED + ' The Commons copy is small; the USGS page in the sources has the original.', cls='dfig dfig-narrow')
NASA = 'https://science.nasa.gov/earth/earth-observatory/return-of-tulare-lake-151174/'
NCRED = f'NASA Earth Observatory image by Lauren Dauphin, using Landsat data from the U.S. Geological Survey; from <a href="{NASA}">Return of Tulare Lake</a> (6 April 2023).'
a = put('tulare-2022.jpg'); a2 = put('tulare-2022-large.jpg')
b = put('tulare-2023.jpg'); b2 = put('tulare-2023-large.jpg')
OUTSIDE['NASA Earth Observatory, Return of Tulare Lake'] = (
    '<div class="shots">'
    + ofig('img-tulare-2022', a[0], a[1], a[2], 'Satellite view of the farmland around Corcoran on 18 March 2022: dry fields over the historic Tulare lakebed.',
           '18 March 2022: fields across the old lakebed. ' + NCRED, NOT_EMBEDDED, big=a2[0])
    + ofig('img-tulare-2023', b[0], b[1], b[2], 'The same view on 29 March 2023: dark flood water covers much of the land west and south of Corcoran.',
           '29 March 2023: water back on the lakebed, west and south of Corcoran. ' + NCRED, NOT_EMBEDDED, big=b2[0])
    + '</div>')


def outside_for(note_html):
    plain = re.sub(r'<[^>]+>', '', note_html)
    for key, block in OUTSIDE.items():
        if plain.startswith(key):
            return block
    return ''


# ---------------------------------------------------------------- render
def table(rows):
    head, body = rows[0], rows[1:]
    th = ''.join(f'<th>{refs(c)}</th>' for c in head)
    trs = ''.join('<tr>' + ''.join(f'<td data-label="{html.escape(re.sub(r"<[^>]+>", "", head[i]))}">{refs(c)}</td>' for i, c in enumerate(r)) + '</tr>' for r in body)
    # two columns read fine side by side on a tablet; wider tables stack
    cls = ' class="dstack"' if len(head) > 2 else ' class="dpair"'
    return f'<div class="table-wrap"><table{cls}><thead><tr>{th}</tr></thead><tbody>{trs}</tbody></table></div>'


FIG_NOTES = {5: ' <small>In the document\'s drawing the label "Upstream irrigator" sits under the title.</small>',
             6: ' <small>In the document\'s drawing the title is covered by the first box.</small>',
             11: ' <small>In the document\'s drawing two labels overlap at the top of the pole: "Southwest of Mendota, California" and "1925 baseline".</small>'}


def figure(e):
    plain_cap = re.sub(r'<[^>]+>', '', e['cap'])
    alt = (e['title'] + '. ' if e['title'] else '') + 'Diagram labels: ' + '; '.join(e['labels']) + '.'
    fid = f'fig-{e["n"]}' if e.get('n') else 'fig-' + os.path.splitext(e['src'])[0]
    cap = refs(e['cap'])
    if e.get('n'):
        cap = re.sub(r'^Figure (\d+)\.', r'<span class="dfig-no">Figure \1.</span>', cap)
    title = f'<strong>{html.escape(e["title"])}.</strong> ' if e['title'] else ''
    return (f'<figure class="dfig" id="{fid}"><a href="img/water/{e["src"]}"><img src="img/water/{e["src"]}" alt="{html.escape(alt)}" width="{e["w"]}" height="{e["h"]}" loading="lazy"></a>'
            f'<figcaption>{title}{cap}{"" if "Original" in plain_cap else " <small>Original Settlement graphic from the document.</small>"}{FIG_NOTES.get(e.get("n"), "")}</figcaption></figure>')


def render(items):
    out = []
    for e in items:
        k = e['kind']
        if k == 'h4':
            out.append(f'<h4 id="{re.sub(r"[^a-z0-9]+", "-", e["text"].lower()).strip("-")}">{html.escape(e["text"])}</h4>')
        elif k == 'p':
            t = refs(e['html'])
            cls = ''
            if re.match(r'^(Founder’s observation|The founder noted|The project’s founding observation)', re.sub(r'<[^>]+>', '', t)):
                cls = ' class="why"'
            elif re.match(r'^<strong>Approximately 30 feet\.</strong>', t):
                cls = ' class="dcallout"'
            out.append(f'<p{cls}>{t}</p>')
        elif k == 'ul':
            out.append('<ul>' + ''.join(f'<li>{refs(i)}</li>' for i in e['items']) + '</ul>')
        elif k == 'table':
            out.append(table(e['rows']))
        elif k == 'fig':
            out.append(figure(e))
        elif k == 'note':
            out.append(f'<p class="dnote"><small>{refs(e["html"])}</small></p>')
            out.append(outside_for(e['html']))
    return '\n'.join(x for x in out if x)


# ---------------------------------------------------------------- where the game stands (against step 42)
STANDS = {
    1: [('done', 'In the game', 'Geography comes first: the valley has real terrain, and the creek rises with rain and snowmelt, tops its banks, runs low in a dry August and freezes (first build of terrain and creek, 28 November).'),
        ('part', 'Not yet', 'The ground has no history below the surface (§02): no soils, drainage or groundwater layers. The dug well gives clean water with no water table behind it.')],
    2: [('done', 'In the game', 'Water shapes travel (§03): the creek is a barrier people wade, cross on the ice or bridge; the footbridge can be washed out; the wagon road follows the creek and its ford closes in high water (steps 22, 25 and 31).'),
        ('part', 'Not yet', 'Nothing a family does changes how much water the creek carries (§04). There is no ditch yet, so there is nothing to add up.'),
        ('done', 'Agreed in principle', 'No "Drain Lake" button (§04): a large change should come from many small decisions. It matches how the game already works: paths wear in from use, and the valley fills one claim at a time.')],
    3: [('done', 'In the game', 'The first agreement (the Hales and the Pratts): every claim along the creek leaves a public way to the water, kept as a dated record (step 18; §05, "The connection to the founding settlement").'),
        ('done', 'In the game', 'The creek flows one way: waste put in upstream reaches the families downstream, diluted by the flow (step 17).'),
        ('done', 'In the game', 'The first talk of irrigation, October 1826: plan a shared ditch along the back of the lots, each family to its own, or talk again in the spring. The answer is recorded (step 37).'),
        ('next', 'Gap', 'A way to the water isn\'t a right to take it (§05): no record of who draws how much, who came first, or what is owed downstream. Worth settling before the first ditch is dug.'),
        ('next', 'Gap', 'One network, not two (§06): the creek is the only water there is. A ditch would be the first engineered line, and it should be its own record beside the creek, not a change to it.')],
    4: [('part', 'Far off', 'Statewide conveyance, reservoirs and pumping (§07) are generations away from an 1827 valley.'),
        ('done', 'In the game', 'Growth through real links, not multipliers (§08), at the scale of ten households: spare hay sold to travellers is the valley\'s first coin (step 35); Jonas Reed\'s post and store follow the road (steps 36 and 40); families outfit on his book and settle each October (step 41).')],
    5: [('done', 'In the game', 'A crossing is where the two systems meet (§09): the ford on the wagon road and the Hales\' footbridge both answer to the creek.'),
        ('done', 'In the game', 'Lots follow the water and the road (§9C): the township\'s farm lots lie along the creek and its village lots along the road, with public ways between (step 37).'),
        ('next', 'Gap', 'Crossings aren\'t records of their own yet, and a road that a water work cuts (§9B) has nowhere to record the severance or what replaced it.')],
    6: [('done', 'In the game', 'The low ground stays low (§11): building shows each spot\'s flood risk, a flood over a floor is written into the building\'s history, and the family goes to high ground until the water drops.'),
        ('part', 'Not yet', 'The land keeps no memory of an earlier state (§10, §11): terrain is fixed, so there is no "original" and "current" elevation to compare.'),
        ('next', 'Open', 'Who was here before (§12): the game opens with the Hales in 1824 and says nothing of the people who already lived by and used this water. The document says that history, and other ways of valuing the same water, should not be lost.')],
    7: [],  # section 14 gets a table instead
}

S14 = [  # the document's "Persistent data" list against the game
    ('Original terrain elevation', 'part', 'Partly', 'One description of the valley in the zone record. Nothing changes it yet, so there is no separate original.'),
    ('Current terrain elevation', 'todo', 'Not yet', 'No earthworks, so no second surface.'),
    ('Natural watershed boundaries', 'part', 'Partly', 'The creek has a catchment (its area turns rain and snowmelt into flow), and since step 61 the line of it is in the region record and on the map: 32 km² above the valley. It is a line on a sketch; the ground inside it is not made.'),
    ('Original stream alignment', 'part', 'Partly', 'One alignment, fixed in the zone record.'),
    ('Modified stream alignment', 'todo', 'Not yet', 'Nothing straightens, moves or diverts the creek.'),
    ('Seasonal flow characteristics', 'done', 'In the game', 'Base flow by month, runoff, snowmelt, floods, low water and ice, from the weather.'),
    ('Soil and geological characteristics', 'todo', 'Not yet', 'A garden grows the same anywhere it fits.'),
    ('Water rights records', 'part', 'Partly', 'Public ways to the water are dated records. Rights to take or divert water are not.'),
    ('Historical wetlands', 'todo', 'Not yet', 'The floodplain floods. Since step 62 the meadows below the valley are a place on record: low flats the creek floods most springs. No ground is recorded as wetland.'),
    ('Diversion and storage infrastructure', 'todo', 'Not yet', 'A dug well, and talk of a ditch. Since step 62 the place a ditch would be taken off the creek, and the narrows where a dam could stand, are places that can be found and measured. Nothing is built at either.'),
    ('Water-use history', 'part', 'Partly', 'Where each family draws its drinking water and how clean it is; floods in each building\'s history. No record of quantities taken.'),
]


def stands_box(n):
    intro = (f'<p>Against these sections, as of step {STEP} (1 December 2026). The document guides the build; each idea is taken up, changed or set aside as play shows what works.</p>')
    if n == 7:
        rows = ''.join(f'<tr><td data-label="Persistent data (§14)">{html.escape(a)}</td><td data-label="Today"><span class="badge {c}">{lab}</span></td><td data-label="In the game">{html.escape(t)}</td></tr>' for a, c, lab, t in S14)
        return ('<aside class="dstands" aria-labelledby="stands-h"><h3 id="stands-h">Where the game stands</h3>' + intro
                + '<p>Section 14 lists what the world should keep so that water can have a history. Against the game today:</p>'
                + f'<div class="table-wrap"><table class="dstack"><thead><tr><th>Persistent data (§14)</th><th>Today</th><th>In the game</th></tr></thead><tbody>{rows}</tbody></table></div>'
                + '<p>§13\'s timeline puts the first irrigation ditch in 1835 and §15 imagines Abel Hale digging one in 1824. In the game the families first talk about a ditch in October 1826 (step 37); none is dug yet. '
                  'The document\'s closing advice is the one that matters now: don\'t build the world on the assumption that terrain, waterways and water supply stay as they are.</p></aside>')
    lis = ''.join(f'<li><span class="badge {c}">{lab}</span> {t}</li>' for c, lab, t in STANDS[n])
    return f'<aside class="dstands" aria-labelledby="stands-h"><h3 id="stands-h">Where the game stands</h3>{intro}<ul>{lis}</ul></aside>'


def pager(n):
    last = NSRC
    prev = '<a href="water.html">← Overview</a>' if n == 1 else f'<a href="{cfile(n - 1)}">← {CH_LABEL[n - 1]}</a>'
    if n < last:
        nxt = f'<a href="{cfile(n + 1)}">{CH_LABEL[n + 1]} →</a>'
    else:
        nxt = '<a href="water.html">Overview →</a>'
    return f'<nav class="pager" aria-label="Pages of this document">{prev}{nxt}</nav>'


CH_LABEL = {n: lab for n, lab, _ in CHAPTERS}
CH_LABEL[NSRC] = 'Sources'


def sec_html(s):
    return f'<h3 id="{s["key"]}">{s["title"]}</h3>\n' + render(s['items'])


for n, label, keys in CHAPTERS:
    secs = [SEC[k] for k in keys]
    body = (f'<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / <a href="water.html">{SHORT}</a> / {label}</p>'
            f'{pager(n)}<h2>{html.escape(TITLE)}<br><span class="dpart-title">{label}</span></h2><p class="dcredit">{CREDIT}</p>'
            '<p class="dsections">' + ' · '.join(f'<a href="#{s["key"]}">{s["title"]}</a>' for s in secs) + '</p>'
            + '\n'.join(sec_html(s) for s in secs) + stands_box(n) + pager(n) + '</section>')
    open(f'{OUT}/{cfile(n)}', 'w').write(page(f'Settlement — {SHORT}: {label}', f'{TITLE}: {label}.', body, foot=f'{SHORT} / {label}'))

# ---------------------------------------------------------------- sources page (PDF pages 29, 30 and the G references on 21)
p29 = doc[28]
links29 = [(l['from'], l['uri']) for l in p29.get_links() if l.get('uri')]
src_lines = [l for l in water_parse._lines(p29) if 40 < l['y'] < 745]
intro = water_parse._join([html.escape(l['text'], quote=False) for l in src_lines if l['size'] == 10.6])
entries = []
for l in src_lines:
    if l['size'] != 9.6:
        continue
    m = re.match(r'^\[(\d+)\]\s*(.*)$', l['text'])
    if m:
        entries.append({'id': m.group(1), 'text': m.group(2), 'y': l['y'], 'y1': l['y1'], 'url': ''})
    elif entries:
        entries[-1]['text'] += ' ' + l['text']
        entries[-1]['y1'] = l['y1']
for e in entries:
    for r, uri in links29:
        if e['y'] - 3 <= r.y0 <= e['y1'] + 3:
            e['url'] = uri
    e['text'] = re.sub(r'\s*Open\s+source\.?\s*$', '', e['text']).strip()
assert len(entries) == 22 and all(e['url'] for e in entries), [(e['id'], e['url']) for e in entries]
SHOWN = {'2': 'water-1.html#img-1873-map', '5': 'water-2.html#img-1862-johnson-detail', '10': 'water-3.html#img-modern-basin',
         '14': 'water-6.html#img-poland-1977', '16': 'water-6.html#img-tulare-2022'}
led = ''.join(f'<li id="ref-{e["id"]}"><strong>[{e["id"]}]</strong> {html.escape(e["text"])}<br><a href="{html.escape(e["url"])}">{html.escape(e["url"])}</a>'
              + (f'<br><em>Shown with the text: <a href="{SHOWN[e["id"]]}">view it there</a>.</em>' if e['id'] in SHOWN else '') + '</li>' for e in entries)
G, gnote, ghead = [], '', ''
for e in plates.parse(doc, 21):
    if e['kind'] == 'ledger':
        G.append(e)
    elif e['kind'] == 'note':
        gnote = e['text']
    elif e['kind'] == 'h':
        ghead = e['text']
gled = ''.join(f'<li id="ref-{e["id"].lower()}"><strong>[{e["id"]}]</strong> {html.escape(e["text"])}<br><a href="{html.escape(e["url"])}">{html.escape(e["url"])}</a></li>' for e in G)
# page 30: the image ledger and the revision record
p30 = [l for l in water_parse._lines(doc[29]) if 40 < l['y'] < 745]
links30 = [(l['from'], l['uri']) for l in doc[29].get_links() if l.get('uri')]


def group(lines, gap):
    out, cur, last = [], [], None
    for l in lines:
        if last is not None and l['y'] - last > gap:
            out.append(cur)
            cur = []
        cur.append(l)
        last = l['y']
    if cur:
        out.append(cur)
    return out


il_intro = water_parse._join([html.escape(l['text'], quote=False) for l in p30 if l['size'] == 10.6])
il = ''.join(f'<li>{refs(water_parse._join([html.escape(l["text"], quote=False) for l in g]))}</li>' for g in group([l for l in p30 if l['size'] == 9.6], 16))
rev = water_parse._join([html.escape(l['text'], quote=False) for l in p30 if l['size'] == 9.0])
body = (f'<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / <a href="water.html">{SHORT}</a> / Sources</p>'
        f'{pager(NSRC)}<h2>{html.escape(TITLE)}<br><span class="dpart-title">Sources and image provenance</span></h2><p class="dcredit">{CREDIT}</p>'
        '<p class="dsections"><a href="#sources">Sources [1]–[22]</a> · <a href="#g-references">References for 9A–9C</a> · <a href="#image-ledger">Photographic and archival image ledger</a> · <a href="#revision-record">Revision record</a></p>'
        f'<h3 id="sources">Sources and image provenance</h3><p>{intro}</p><ul class="dledger">{led}</ul>'
        f'<h3 id="g-references">{html.escape(ghead)}</h3><p class="dnote"><small>For sections 9A–9C. The numbers are those of the transportation volume\'s <a href="thinking-forward-5.html#new-research-references">new research references</a>, which also holds G7–G9.</small></p>'
        f'<ul class="dledger">{gled}</ul><p class="dnote"><small>{html.escape(gnote)}</small></p>'
        f'<h3 id="image-ledger">Photographic and archival image ledger</h3><p>{il_intro}</p><ul>{il}</ul>'
        '<p class="dnote"><small>On this website the 1873 map, the 1862 Johnson map, the modern basin map, the USGS photograph and the two NASA images are shown with the text, each from a public-domain or freely licensed record and credited there. '
        'The circa-1850 habitat reconstruction is not shown. No photographs were found or added for the portraits, system maps and facilities the ledger lists as suggestions.</small></p>'
        f'<h3 id="revision-record">Revision record</h3><p class="dnote">{rev}</p>'
        + pager(NSRC) + '</section>')
open(f'{OUT}/{cfile(NSRC)}', 'w').write(page(f'Settlement — {SHORT}: Sources', f'{TITLE}: sources, image provenance and revision record.', body, foot=f'{SHORT} / Sources'))

# ---------------------------------------------------------------- overview (PDF pages 1-2)
pix = doc[0].get_pixmap(dpi=170, clip=fitz.Rect(57, 234, 555, 534))
pix.save(f'{IMG}/cover.png')
p2 = [l for l in water_parse._lines(doc[1]) if 40 < l['y'] < 745]
contents_note = water_parse._join([html.escape(l['text'], quote=False) for l in p2 if l['size'] == 10.6])
ed_note = water_parse._join([html.escape(l['text'], quote=False) for l in p2 if l['size'] == 9.0])
cover_small = water_parse._join([html.escape(l['text'], quote=False) for l in water_parse._lines(doc[0]) if l['size'] == 9.0 and l['y'] > 540])
toc = ''
for n, label, keys in CHAPTERS:
    toc += (f'<li><a href="{cfile(n)}"><strong>{label}</strong></a><br><small>'
            + ' · '.join(f'<a href="{cfile(n)}#{k}">{SEC[k]["title"]}</a>' for k in keys) + '</small></li>')
toc += f'<li><a href="{cfile(NSRC)}"><strong>Sources and image provenance</strong></a><br><small>Sources [1]–[22] · references for 9A–9C · the image ledger · revision record</small></li>'
ov = f'''<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / {SHORT}</p>
<nav class="pager" aria-label="Pages of this document"><a href="../design.html">← Design docs</a><a href="water-1.html">{CH_LABEL[1]} →</a></nav>
<h2>{html.escape(TITLE)}</h2><p class="dsub">{html.escape(SUB)}</p><p class="dcredit">{CREDIT}</p>
<figure class="dfig"><img src="img/water/cover.png" alt="The cover illustration: mountains, a river running down onto the plain, a dashed line crossing it and a grid of fields, captioned A landscape rewritten by water." width="{pix.width}" height="{pix.height}"><figcaption>The cover: "A landscape rewritten by water". <small>Original Settlement graphic from the document.</small></figcaption></figure>
<div class="why"><strong>Why this document is here.</strong> {SEC["opening"]["items"][0]["html"]} It is a second volume of <a href="thinking-forward.html">Thinking Forward</a>. The transportation volume asks how roads answer to geography. This one asks what happens when people change the geography itself, and it begins, as the game does, with a family and a creek.</div>
<h3>What it means for the build now</h3>
<p>The document says plainly that no hydrology engine is needed yet (§14). What it asks is that the world not be built as if terrain, waterways and water supply will always stay as they are. Against the game as of step {STEP}:</p>
<ul>
<li><strong>Already there:</strong> a creek with seasons (rain, snowmelt, floods, low water, ice); flood risk on the ground; water that flows one way and carries what is put in it downstream; the first agreement's public ways to the water as dated records; the families' first talk of a shared ditch in October 1826.</li>
<li><strong>Gaps it points out:</strong> a way to the water isn't a right to take it (§05); the creek has no identity apart from how it looks today, so a ditch or a moved channel would have nowhere to keep the original (§06, §14); the ground has no soil, drainage or groundwater (§02); nothing records how much water anyone uses.</li>
<li><strong>A principle to keep (§04):</strong> large changes should come from many small decisions. There should be no "Drain Lake" button.</li>
<li><strong>A question it raises (§12):</strong> who lived by this water before the Hales, and how the game holds more than one idea of what the valley is worth.</li>
</ul>
<p>Those are recorded as open in the <a href="../decisions.html">decision tree</a>. <a href="water-7.html#stands-h">Sections 13–15</a> end with the document's list of what to record, checked against the game line by line.</p>
<h3>Contents</h3>
<p>{contents_note}</p>
<ol class="dtf-toc">{toc}</ol>
<h4>Editorial and visual note</h4>
<p class="dnote"><small>{ed_note}</small></p>
<p class="dnote"><small>{cover_small}</small></p>
<p class="dnote"><small>On this website: the whole volume as written, with its tables and its thirteen original figures, and the three diagrams of 9A–9C. The outside maps and photographs it could only link are shown beside the text where their source records allow it, each with its credit; see the note at the end of the <a href="{cfile(NSRC)}#image-ledger">image ledger</a>.</small></p>
<nav class="pager" aria-label="Pages of this document"><a href="../design.html">← Design docs</a><a href="water-1.html">{CH_LABEL[1]} →</a></nav></section>'''
open(f'{OUT}/water.html', 'w').write(page(f'Settlement — {TITLE}', 'The owner\'s study of Tulare Lake and California\'s engineered watershed, and what it means for a game that begins with a family and a creek.', ov, foot=SHORT))
print('water volume:', len(sections), 'sections;', sum(1 for e in els if e['kind'] == 'fig'), 'figures;', sum(1 for e in els if e['kind'] == 'table'), 'tables;', len(entries), 'sources;', len(G), 'G refs')
