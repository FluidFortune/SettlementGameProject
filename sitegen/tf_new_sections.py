"""Thinking Forward, the expanded edition of 1 December 2026: the sections it adds to the transportation volume.

  1A-1E  Southern California: rivers before streets; incompatible grids; San Vicente; the rail network inside the
         boulevards; Venice Boulevard                        -> Part I, after section 1
  15A    Marina del Rey before the harbor                    -> Part I, after section 15
  20E    Rancho Del Monico                                   -> Part I, after 20D
  67B contextual amendment: inherited waterways and local access (from the expanded Early Routes extract)
                                                             -> Part IV, after 67B
  G1-G11 the new research references                         -> Sources

Text and diagrams come straight from the PDFs (plates.py). Run after thinking_forward.py and tf_early_routes.py
(thinking_forward.py calls both); idempotent.
"""
import html, re, sys
import pymupdf as fitz
sys.path.insert(0, '/home/claude/sitegen')
import plates

ROOT = '/home/claude/projectsettlement'
D = f'{ROOT}/design'
IMG = f'{D}/img/tf'
TPDF = '/mnt/user-data/uploads/ea0fbae2-settlement_transportation_geography_expanded.pdf'
EPDF = '/mnt/user-data/uploads/74cf290f-settlement_early_routes_expanded.pdf'
MARK2 = '<!-- expanded-edition-1-dec -->'


def ref2(t):
    t = html.escape(t, quote=False)

    def one(m):
        ids = re.findall(r'[A-Z]+\d+', m.group(0))
        sep = '–' if '–' in m.group(0) else ', '
        return '[' + sep.join(f'<a class="dref" href="thinking-forward-5.html#ref-{x.lower()}">{x}</a>' for x in ids) + ']'
    return re.sub(r'\[[EG]\d+(?:(?:, |–)[EG]\d+)*\]', one, t)


def slug2(t):
    m = re.match(r'^(\d+[A-Z]?)\.', t)
    return 's' + m.group(1).lower() if m else 'x-' + re.sub(r'[^a-z0-9]+', '-', t.lower()).strip('-')[:40]


def section(doc, pno, img, hid=None):
    out = []
    for e in plates.parse(doc, pno, IMG, img):
        if e['kind'] == 'h':
            out.append(f'<h3 id="{hid or slug2(e["text"])}">{html.escape(e["text"])}</h3>')
        elif e['kind'] == 'p':
            cls = ' class="why"' if e['text'].startswith(('Founder’s observation', 'The founder noted')) else ''
            out.append(f'<p{cls}>{ref2(e["text"])}</p>')
        elif e['kind'] == 'fig':
            alt = 'Diagram: ' + '; '.join(e['labels'])
            out.append(f'<figure class="dfig"><a href="img/tf/{e["src"]}"><img src="img/tf/{e["src"]}" alt="{html.escape(alt)}" width="{e["w"]}" height="{e["h"]}" loading="lazy"></a>'
                       f'<figcaption>{html.escape(e["cap"])} <small>Original Settlement graphic from the document.</small></figcaption></figure>')
    return '\n'.join(out)


tdoc = fitz.open(TPDF)
edoc = fitz.open(EPDF)
S1 = '\n'.join(section(tdoc, p, n) for p, n in [(8, 'new-1a-rivers'), (9, 'new-1b-grids'), (10, 'new-1c-san-vicente'), (11, 'new-1d-rail-boulevards'), (12, 'new-1e-venice')])
S15 = section(tdoc, 25, 'new-15a-marina')
S20 = section(tdoc, 38, None)
S67 = section(edoc, 6, 'new-67b-inherited', hid='s67b-context')

# The G ledger: G1-G4, G7-G9 (page 13) and G5, G6, G10, G11 (page 26), in number order.
G = {}
note = ''
for p in (13, 26):
    for e in plates.parse(tdoc, p):
        if e['kind'] == 'ledger':
            G[e['id']] = e
        elif e['kind'] == 'note':
            note = e['text']
gl = ''.join(f'<li id="ref-{k.lower()}"><strong>[{k}] {html.escape(G[k]["text"])}</strong>'
             + (f'<br><a href="{html.escape(G[k]["url"])}">{html.escape(G[k]["url"])}</a>' if G[k]['url'] else '') + '</li>'
             for k in sorted(G, key=lambda x: int(x[1:])))
GLEDGER = (f'{MARK2}<h3 id="new-research-references">New research references (sections 1A–1E, 15A and the 67B amendment)</h3>'
           f'<ul class="dledger">{gl}</ul><p class="dnote"><small>{html.escape(note)}</small></p>')

NEW_TOC = [('s1', [('s1a', '1A. Southern California: rivers before streets'), ('s1b', '1B. Incompatible grids: Downtown, Mid-City and the Westside'),
                   ('s1c', '1C. San Vicente: a railway disguised as a boulevard'), ('s1d', '1D. The rail network hiding inside the boulevards'),
                   ('s1e', '1E. Venice Boulevard and the orientation of neighborhoods')]),
           ('s15', [('s15a', '15A. Marina del Rey before the harbor: the missing street network')]),
           ('s20d', [('s20e', '20E. Rancho Del Monico and the road that survives in parcel geometry')])]


def toc_add(s, prefix):
    """Add the new sections to a contents line, each after the section it follows."""
    for after, items in NEW_TOC:
        m = re.search(rf'<a href="{re.escape(prefix)}#{after}">[^<]*</a>', s)
        assert m, after
        s = s[:m.end()] + ''.join(f' · <a href="{prefix}#{i}">{html.escape(t)}</a>' for i, t in items) + s[m.end():]
    return s


# ---- Part I
p1 = f'{D}/thinking-forward-1.html'
s = open(p1).read()
if MARK2 not in s:
    for marker, block in [('<h3 id="s2">', S1), ('<h3 id="s16">', S15), ('<aside class="dstands"', S20)]:
        i = s.index(marker)
        s = s[:i] + MARK2 + block + '\n' + s[i:]
    s = toc_add(s, '')
    s = s.replace('<li><span class="badge part">Not yet</span> Directional movements',
                  '<li><span class="badge part">Partly</span> Inherited geometry (§1A–1E, §20E): every claim and township lot is a dated record with its holder and its history, and the lots were laid out along the creek and the road as the ground allowed (steps 15, 26 and 37). Not yet: a survey basis and orientation of its own for each district, or the old line kept on the map when a claim is redrawn.</li>'
                  '<li><span class="badge done">In the game</span> Water interrupts travel (§15A), in a small way: the road\'s ford closes when the creek runs high, and wagons wait (step 31).</li>'
                  '<li><span class="badge part">Not yet</span> Directional movements', 1)
    open(p1, 'w').write(s)
# ---- Part IV: the contextual amendment after 67B (before the note that closes the amendment)
p4 = f'{D}/thinking-forward-4.html'
s = open(p4).read()
if MARK2 not in s:
    i = s.index('<p class="dnote"><small>Sections 67A and 67B are the Early Routes Amendment')
    s = s[:i] + MARK2 + S67 + '\n' + s[i:]
    s = s.replace('<a href="#s67b">67B. The Stockton–Los Angeles Road</a>',
                  '<a href="#s67b">67B. The Stockton–Los Angeles Road</a> · <a href="#s67b-context">67B, contextual amendment: inherited waterways and local access</a>', 1)
    open(p4, 'w').write(s)
# ---- Sources
p5 = f'{D}/thinking-forward-5.html'
s = open(p5).read()
if MARK2 not in s:
    i = s.index('<aside class="dstands"')
    s = s[:i] + GLEDGER + s[i:]
    s = s.replace('<p class="dsections">', '<p class="dsections"><a href="#new-research-references">New research references (G1–G11)</a> · ', 1)
    open(p5, 'w').write(s)
# ---- Overview
p0 = f'{D}/thinking-forward.html'
s = open(p0).read()
if MARK2 not in s:
    s = toc_add(s, 'thinking-forward-1.html')
    s = s.replace('<a href="thinking-forward-4.html#s67b">67B. The Stockton–Los Angeles Road</a>',
                  '<a href="thinking-forward-4.html#s67b">67B. The Stockton–Los Angeles Road</a> · <a href="thinking-forward-4.html#s67b-context">67B, contextual amendment</a>', 1)
    s = s.replace('<h3>Contents</h3>', MARK2 + '<p class="dnote"><small>1 December 2026, the expanded edition: sections 1A–1E (Southern California\'s rivers, grids and railway boulevards), 15A (Marina del Rey before the harbor) and 20E (Rancho Del Monico) are added to Part I, a contextual amendment to 67B in Part IV, and references G1–G11. A companion volume, <a href="water.html">Water, Historical Geography and Economic Transformation</a>, begins alongside.</small></p><h3>Contents</h3>', 1)
    open(p0, 'w').write(s)
print('expanded edition sections in:', len(G), 'G references')
