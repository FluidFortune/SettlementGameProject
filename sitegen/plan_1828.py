"""A plan for 1828: the country round the valley (Claude for the owner, 22 Dec 2026; put with the design documents at
the owner's request, 24 Dec).

Writes design/plan-1828.html (part 1, sections 1 to 5), design/plan-1828-2.html (part 2, sections 6 to 9) and
design/plan-1828-3.html (part 3, sections 10 to 13: the last is the owner's answers so far; and the "Where the game
stands" box), straight from the plan as it stands in the game's docs:

    game/docs/plan-1828-the-country.md

The text is not reworded: paragraphs, lists and the table of sites are set as they are, a few phrases are made links,
and the sketch map (a block of text in the document) is redrawn as a diagram. Unlike the owner's PDFs the source is in
this repository, so this can be run again in any session; when the plan changes, change it there and run this.

    python3 sitegen/plan_1828.py        then footer.py, then check_site.py
"""
import html, json, re, sys
sys.path.insert(0, '/home/claude/sitegen')
ROOT = '/home/claude/projectsettlement'
SRC = '/home/claude/settlementgameproject/game/docs/plan-1828-the-country.md'
src = open('/home/claude/sitegen/design.py').read()
ns = {}
exec(src[:src.index('# ---------------------------------------------------------------- images')], ns)
page = ns['page']
L = lambda n: f'<a href="../log/step-{n:02d}.html">step {n}</a>'

SHORT = 'A plan for 1828'
CREDIT = 'Written by Claude for the owner · 22 December 2026 · a plan: of it, the page of traits (step 54), the country (step 61), the sites (step 62) and the meadows below (step 63) are built'
TREE = '../decisions/the-land-round-the-valley.html'       # the plan's own page of the decision tree
LAST = 13                                                  # the last section: the owner's answers so far
# The pages: (file, what the part is called, its sections)
# (Section 5 went to the first page at step 62: the second, with the box of where the game stands, had reached nine
# tablet screens, and the sites and the finding of them are one step's work. At step 63 the second passed nine
# again, and the two things on it that grow with every step built, section 9 and the box, were put on pages of their
# own: three pages. Each page carries a map of the sections that are on another, for links made before.)
PARTS = [('plan-1828.html', 'the country, its sites, and finding them', range(1, 6)),
         ('plan-1828-2.html', 'using the sites, traits, and the steps', range(6, 10)),
         ('plan-1828-3.html', 'what it must not break, and your answers', range(10, LAST + 1))]
PAGE_OF = {n: f for f, _, r in PARTS for n in r}
# Phrases made into links: (section, the words as they stand in the document, where they go)
LINKS = [
    (2, 'talked of since October 1826', '../log/step-37.html'),
    (2, 'Step 53', '../log/step-53.html'),
    (2, 'Your water volume, section 14', 'water-7.html#s14'),
    (2, 'Your beavers (29 Nov)', '../decisions/the-land-and-the-water.html#beavers'),
    (6, 'your first political question (29 Nov)', '../decisions/building-and-land.html#who-owns-the-farmland-a-co-op-or-a-dominant-landowner'),
    (11, 'The county map', '../where-were-going.html'),
    (13, 'step 20', '../log/step-20.html'),
    (13, 'step 53', '../log/step-53.html'),
]

# ---------------------------------------------------------------- the sketch map, redrawn
ZONES = ''.join(f'<rect x="{70 + 140 * c}" y="{150 + 140 * r}" width="140" height="140" class="pm-zone"/>'
                for r in range(3) for c in range(3) if (r, c) != (1, 1))
MAP = ('<figure class="dfig dplan-map" id="plan-map"><svg viewBox="0 0 560 664" role="img" aria-label="Sketch map of the plan. '
       'Nine squares in three rows of three, with the valley in the middle one. A creek comes down from hills in the north, '
       'through a narrows, down the middle column and out to a river in the south. In the square north of the valley are a '
       'beaver meadow, marked as put off for now, and, just above the valley, the head of a ditch. In the north-east square is a spring. The square east '
       'of the valley is high ground. In the square south of the valley are a mill seat and, below it, the meadows. A road '
       'comes up from Haldane on the river, runs through the valley, crosses the creek at its upper end and goes on to the '
       'north-west, to Carrow over the pass.">'
       f'{ZONES}<rect x="210" y="290" width="140" height="140" class="pm-valley"/>'
       '<ellipse cx="274" cy="200" rx="27" ry="18" class="pm-meadow"/><ellipse cx="273" cy="520" rx="36" ry="24" class="pm-meadow"/>'
       # the river, the creek (dashed beyond the nine), the road (the same)
       '<path d="M22,622 C90,606 150,632 220,618 S340,604 400,618 S500,630 540,612" fill="none" class="pm-river"/>'
       '<path d="M286,58 C282,76 280,96 278,112 C276,128 277,140 276,150" fill="none" class="pm-creek pm-dash"/>'
       '<path d="M276,150 C275,168 272,182 274,196 C276,222 278,244 276,262 C275,272 276,282 276,290 C276,306 268,316 270,330 '
       'C272,346 284,354 282,370 C280,392 278,412 278,430 C278,442 277,452 276,462 C274,484 270,500 272,520 C273,540 275,556 274,570" fill="none" class="pm-creek"/>'
       '<path d="M274,570 C273,586 275,598 276,612" fill="none" class="pm-creek pm-dash"/>'
       '<path d="M334,612 C332,598 329,584 326,570" fill="none" class="pm-road pm-dash"/>'
       '<path d="M326,570 C324,540 322,500 320,470 C318,452 318,440 316,430 C314,410 312,390 310,370 C308,350 304,330 298,318 '
       'C290,304 272,300 262,290 C254,270 246,250 240,236 C232,212 222,180 208,150" fill="none" class="pm-road"/>'
       '<path d="M208,150 C194,122 172,100 150,84 C132,72 118,64 104,58" fill="none" class="pm-road pm-dash"/>'
       '<path d="M97,54 L109,53 L104,64 Z" class="pm-roadfill"/>'
       # the sites
       '<path d="M267,103 V121 M289,103 V121" fill="none" class="pm-rock"/>'
       '<ellipse cx="274" cy="194" rx="13" ry="8" class="pm-pond"/><path d="M263,203 Q274,208 285,203" fill="none" class="pm-dam"/>'
       '<rect x="271" y="257" width="10" height="10" class="pm-mark"/>'
       '<circle cx="420" cy="220" r="5" class="pm-pond"/>'
       '<circle cx="276" cy="462" r="6.5" class="pm-mark"/><path d="M269.5,462 H282.5 M276,455.5 V468.5" fill="none" class="pm-line"/>'
       '<rect x="329" y="606" width="10" height="10" class="pm-ink"/>'
       # the scale, and north
       '<path d="M70,556 H210 M70,551 V561 M210,551 V561" fill="none" class="pm-line"/>'
       '<path d="M530,70 V42" fill="none" class="pm-line"/><path d="M530,32 L525,44 L535,44 Z" class="pm-ink"/>'
       # the words
       '<text x="530" y="24" text-anchor="middle">N</text>'
       '<text x="24" y="26">to Carrow,</text><text x="24" y="42" class="pm-s">over the pass</text>'
       '<text x="300" y="26" text-anchor="middle">the creek\'s head</text>'
       '<text x="300" y="42" text-anchor="middle" class="pm-s">hills and deeper snow, about 6 km north</text>'
       '<text x="302" y="116">the narrows</text>'
       '<text x="308" y="198">beaver meadow</text><text x="308" y="213" class="pm-s">put off for now</text>'
       '<text x="292" y="266">ditch head</text>'
       '<text x="420" y="243" text-anchor="middle">the spring</text>'
       '<text x="420" y="366" text-anchor="middle" class="pm-i">high ground</text>'
       '<rect x="222" y="380" width="116" height="40" rx="4" class="pm-plate"/>'
       '<text x="280" y="397" text-anchor="middle" class="pm-b pm-v">THE VALLEY</text>'
       '<text x="280" y="413" text-anchor="middle" class="pm-s pm-v">the game today</text>'
       '<text x="262" y="466" text-anchor="end">mill seat</text>'
       '<text x="230" y="524" text-anchor="end">the meadows below</text>'
       '<text x="140" y="546" text-anchor="middle" class="pm-s">768 m</text>'
       '<text x="350" y="600">Haldane</text>'
       '<text x="280" y="650" text-anchor="middle" class="pm-i">the river, and the river towns downstream</text>'
       '</svg><figcaption><span class="dfig-no">Sketch</span> <strong>The country as the plan has it.</strong> North is at the top. Blue is water, and '
       'the brown line is the road. Each square is 768 m across, the size of the valley, and the nine together are 2.3 km square. Solid lines lie in those '
       'nine; dashed lines are the sketch beyond them, and are not to scale. The ledge, the sugar bush and the pine stand have '
       'no places yet, and the beaver meadow is put off (section 13). <span class="dfig-credit">A diagram of a plan, drawn by Claude from the sketch in the document. Only the '
       'middle square is in the game.</span></figcaption></figure>')

CSS = '''
/* A plan for 1828 (24 Dec 2026): the sketch map and the table of sites */
.dplan-map svg{display:block;width:100%;max-width:620px;height:auto;margin:0 auto;background:var(--white);border:1px solid var(--line);border-radius:8px}
.dplan-map text{font-size:14.5px;font-weight:600;fill:var(--ink);paint-order:stroke;stroke:var(--white);stroke-width:3.5px;stroke-linejoin:round}
.dplan-map .pm-s{font-size:12.5px;font-weight:400;fill:var(--muted)}
.dplan-map .pm-i{font-style:italic;font-weight:400;fill:var(--muted)}
.dplan-map .pm-b{font-weight:800;letter-spacing:.06em}
.dplan-map .pm-v{stroke:#fbf1dc}
.dplan-map .pm-plate{fill:#fbf1dc}
.dplan-map .pm-zone{fill:#eef3ea;stroke:#b9c6b2;stroke-width:1.5}
.dplan-map .pm-valley{fill:#fbf1dc;stroke:var(--accent);stroke-width:2.5}
.dplan-map .pm-meadow{fill:#d5e4c6}
.dplan-map .pm-creek{stroke:#2f6a78;stroke-width:3;stroke-linecap:round}
.dplan-map .pm-river{stroke:#2f6a78;stroke-width:8;stroke-linecap:round;opacity:.8}
.dplan-map .pm-road{stroke:#92502f;stroke-width:2.2;stroke-linecap:round}
.dplan-map .pm-dash{stroke-dasharray:6 6}
.dplan-map .pm-pond{fill:#bcd6dc;stroke:#2f6a78;stroke-width:1.5}
.dplan-map .pm-mark{fill:var(--white);stroke:#2f6a78;stroke-width:2}
.dplan-map .pm-line{stroke:var(--ink);stroke-width:1.5}
.dplan-map .pm-rock{stroke:var(--muted);stroke-width:3.5;stroke-linecap:round}
.dplan-map .pm-dam{stroke:#6b4a2b;stroke-width:3;stroke-linecap:round}
.dplan-map .pm-ink{fill:var(--ink)}
.dplan-map .pm-roadfill{fill:#92502f}
.dplan table.dstack td:first-child small{display:block;font-weight:400;color:var(--muted)}
.dplan .dsection code{font-size:.92em;background:#f1f3ec;border-radius:4px;padding:1px 5px}
/* end: a plan for 1828 */
'''


# ---------------------------------------------------------------- the document
def inline(t):
    t = html.escape(t, quote=False)
    t = re.sub(r'\*\*(.+?)\*\*', r'<strong>\1</strong>', t)
    return re.sub(r'`([^`]+)`', r'<code>\1</code>', t)


def blocks(lines):
    """Paragraphs, lists, the table and the sketch, in order."""
    out, i = [], 0
    item = re.compile(r'(- |\d+\. )')
    while i < len(lines):
        ln = lines[i]
        if not ln.strip():
            i += 1
        elif ln.startswith('```'):
            j = i + 1
            while not lines[j].startswith('```'):
                j += 1
            out.append(('sketch', lines[i + 1:j]))
            i = j + 1
        elif ln.startswith('|'):
            j = i
            while j < len(lines) and lines[j].startswith('|'):
                j += 1
            out.append(('table', lines[i:j]))
            i = j
        elif item.match(ln):
            kind, items = ('ul' if ln.startswith('- ') else 'ol'), []
            while i < len(lines) and lines[i].strip():
                if item.match(lines[i]):
                    items.append(item.sub('', lines[i], count=1).strip())
                elif lines[i].startswith('  '):
                    items[-1] += ' ' + lines[i].strip()
                else:
                    break
                i += 1
            out.append((kind, items))
        else:
            para = []
            while i < len(lines) and lines[i].strip() and not re.match(r'(- |\d+\. |\||```|#)', lines[i]):
                para.append(lines[i].strip())
                i += 1
            out.append(('p', ' '.join(para)))
    return out


def table(rows):
    cells = lambda r: [c.strip() for c in r.strip().strip('|').split('|')]
    head, body = cells(rows[0]), [cells(r) for r in rows[2:]]
    assert all(len(r) == len(head) for r in body), rows
    h = '<div class="table-wrap"><table class="dstack"><thead><tr>' + ''.join(f'<th>{inline(c)}</th>' for c in head) + '</tr></thead><tbody>'
    for r in body:
        m = re.fullmatch(r'\*\*(.+?)\*\*(?:\s*(\(.+\)))?', r[0])     # the site, and where it is
        first = f'<strong>{inline(m.group(1))}</strong>' + (f' <small>{inline(m.group(2))}</small>' if m.group(2) else '')
        h += '<tr>' + f'<td data-label="{html.escape(head[0])}">{first}</td>' + ''.join(
            f'<td data-label="{html.escape(head[k])}">{inline(c)}</td>' for k, c in enumerate(r) if k) + '</tr>'
    return h + '</tbody></table></div>'


def render(n, blks):
    h = ''
    for kind, v in blks:
        if kind == 'p':
            h += f'<p>{inline(v)}</p>'
        elif kind in ('ul', 'ol'):
            h += f'<{kind}>' + ''.join(f'<li>{inline(x)}</li>' for x in v) + f'</{kind}>'
        elif kind == 'table':
            h += table(v)
        else:
            h += MAP
    for sec, words, href in LINKS:
        if sec == n:
            w = inline(words)
            assert h.count(w) == 1, (n, words, h.count(w))
            h = h.replace(w, f'<a href="{href}">{w}</a>')
    return h


lines = open(SRC).read().split('\n')
assert lines[0].startswith('# '), lines[0]
doc_title = lines[0][2:].strip()                                   # The country round the valley: a plan for 1828
name, _, sub = doc_title.partition(':')
starts = [i for i, l in enumerate(lines) if l.startswith('## ')]
intro = blocks(lines[1:starts[0]])
assert [k for k, _ in intro] == ['p'], intro
sec = {}
for a, b in zip(starts, starts[1:] + [len(lines)]):
    m = re.fullmatch(r'## (\d+)\. (.+)', lines[a])
    sec[int(m.group(1))] = (m.group(2).strip(), blocks(lines[a + 1:b]))
assert sorted(sec) == list(range(1, LAST + 1)), sorted(sec)
kinds = [k for _, bl in sec.values() for k, _ in bl]
assert kinds.count('table') == 1 and kinds.count('sketch') == 1 and kinds.count('ol') == 2, kinds

def slug(t):
    """As decisions.py names its anchors."""
    return re.sub(r'[^a-z0-9]+', '-', t.lower()).strip('-')[:60]


Q = lambda words, question: f'<a href="{TREE}#{slug(question)}">{words}</a>'
SITES = '../decisions/the-sites-in-the-country.html'        # the sites' own page of the decision tree
QS = lambda words, question: f'<a href="{SITES}#{slug(question)}">{words}</a>'
MEADOWS = '../decisions/the-meadows-below.html'             # and the meadows'
Q_VOICE = "Where does a family's voice come from?"
QM = lambda words, question: f'<a href="{MEADOWS}#{slug(question)}">{words}</a>'
STANDS = (f'<aside class="dstands" aria-labelledby="stands-h"><h3 id="stands-h">Where the game stands</h3>'
          f'<p>Against this plan, as of step 63 (1 January 2027), the latest build, and the owner\'s answers of 24 December. Of the plan, the page of traits, the country, the sites in it and the meadows below are built. This is what the rest would start from, what is agreed, and what is waiting.</p><ul>'
          f'<li><span class="badge done">Built</span> {Q("The country", "What is the land round the valley?")}, as section 3 has it: nine squares in the region record, the valley and eight of land round it; the land drawn past the valley\'s edge, with the creek and the road going on; a map at two scales ({L(61)}). {Q("The valley itself is not changed", "Does the valley itself change?")}, as section 10 asks.</li>'
          f'<li><span class="badge done">Built</span> {QS("The sites and the finding of them", "The sites in the land, and finding them?")}, as sections 4 and 5 have them: seven places in the land and the narrows beyond it, {QS("heard of, seen or measured", "How many levels of knowing?")}; found {QS("at the valley\'s work and from travellers", "What is found with nobody sent?")}, or {QS("by sending somebody for a day", "What does a day\'s looking find?")} ({L(62)}). The beaver meadow is left out. The valley of 1826 was {QS("made again", "Should the valley of 1826 begin knowing what three years would have found?")}, and begins knowing what its three years found ({L(63)}).</li>'
          f'<li><span class="badge done">Built</span> {QM("The meadows below", "The meadows below: how is it built?")}, the first of section 6: the valley is {QM("asked whose they are", "When is the valley asked?")} once somebody has stood in them; the families settle it, {QM("each voice from its circumstances", Q_VOICE)}, or {QM("the Hales alone where they have the say", "What if the Hales have the say?")}; {QM("in common, in shares, or first to stake", "What does each way of holding them mean?")}; and {QM("hay from them", "How is the hay worked out?")} that summer ({L(63)}).</li>'
          f'<li><span class="badge done">In the game</span> The creek\'s watershed: 32 km² of hills that turn rain and snowmelt into its flow, its floods and its low water ({L(11)}). Its line is in the region record and on the map now ({L(61)}); the ground inside it is not made.</li>'
          f'<li><span class="badge done">In the game</span> The reason for 1828: with the herd on the summer pasture, the valley of 1827 makes 14.9 tons of wild hay in 1828 against 17.2 without it ({L(53)}).</li>'
          f'<li><span class="badge done">In the game</span> The world outside: Haldane down the valley and Carrow over the pass, both placeholder names ({L(31)}); Jonas Reed\'s wagon up from Haldane each month ({L(36)}); the first talk of a ditch ({L(37)}). The places people speak of now have a distance and a way to them, and stand under the map ({L(61)}).</li>'
          f'<li><span class="badge done">In the game</span> The record of the Hales\' ways: every answer they have given a neighbor, what each family thinks of them for it, and the tally the children watch ({L(20)}). The meadows are the first thing to act on it ({L(63)}).</li>'
          f'<li><span class="badge done">Built</span> {Q("The page of traits", "Traits first?")}, The valley so far, with {Q("the seven kinds", "Which traits?")} of section 7, each line read from the record with its date; and a count of every answer the household has given ({L(54)}).</li>'
          f'<li><span class="badge done">Agreed</span> {Q("The land round the valley is invented", "Invented land, or real ground from the start?")}: "make up the hills" (owner, 24 December). {Q("Real terrain", "Real terrain as a feature?")} is a feature for later.</li>'
          f'<li><span class="badge done">Agreed</span> {Q("The meadows below are for the families to decide", "The meadows below: who decides whose they are?")}, unless the Hales have turned out authoritarian (owner, 24 December). Built so.</li>'
          f'<li><span class="badge done">Agreed</span> <a href="../decisions/the-summer-pasture.html#who-minds-the-herd">Clark Beddows eventually takes over the herd</a> (owner, 24 December). Until then the families take turns, as they do today ({L(53)}).</li>'
          f'<li><span class="badge todo">Later</span> {Q("The beavers", "The beavers: in for 1828?")}: "wait a little longer" (owner, 24 December).</li>'
          f'<li><span class="badge todo">Not built</span> The rest of section 6: nothing is done yet with the mill seat, the spring or any other site, and the beaver meadow waits. Built in between the plan\'s steps, from the owner\'s messages: <a href="../decisions/memory-paths-and-a-director.html">a director, and the first two paths for the family</a> ({L(55)}, {L(56)}), a title screen, ways to play, and a rule for sickness ({L(57)} to {L(60)}).</li>'
          f'<li><span class="badge next">Open</span> {Q("How the game tells that the Hales have turned out authoritarian", "How does the game tell that the Hales have turned out authoritarian?")}: a test is built and put to the owner ({L(54)}); '
          f'<a href="../decisions/the-summer-pasture.html#when-does-clark-take-over-and-on-what-terms">when Clark takes over, and on what terms</a>; {Q("what the far land costs to draw on the MacBook Air", "What does it cost to draw on the MacBook Air?")}; {QS("whether the land should be hidden until somebody has seen it", "Should the land be hidden until somebody has seen it?")}; {QM("whether one voice in sixteen should be able to carry the meadows", "Should one voice in sixteen be able to carry it?")}; {QM("whether a household alone in the valley should be able to mow there", "Should a household alone in the valley be able to mow there?")}. And {Q("names are wanted", "What are the creek, the river and the county called?")} for the river and the county; the creek has "Hale\'s Creek" on file, his to confirm or change.</li>'
          '</ul></aside>')

N = len(PARTS)
for p, (fname, what, rng) in enumerate(PARTS, 1):
    before = PARTS[p - 2] if p > 1 else None
    after = PARTS[p] if p < N else None
    left = f'<a href="{before[0]}">← Part {p - 1}: {before[1]}</a>' if before else '<a href="../design.html">← Design docs</a>'
    right = f'<a href="{after[0]}">Part {p + 1}: {after[1]} →</a>' if after else f'<a href="{TREE}">Its questions, in the decision tree →</a>'
    pager = f'<nav class="pager" aria-label="Parts">{left}{right}</nav>'
    crumb = SHORT if p == 1 else f'<a href="{PARTS[0][0]}">{SHORT}</a> / Part {p}'
    body = (f'<section class="section narrow dhandoff dplan"><p class="eyebrow"><a href="../design.html">Design docs</a> / {crumb}</p>{pager}'
            f'<h2>{html.escape(name)}<br><span class="dpart-title">{html.escape(sub.strip().capitalize())} · part {p} of {N}: {what}</span></h2>'
            f'<p class="dcredit">{CREDIT}</p>')
    if p == 1:
        body += (f'<p class="lead">{inline(intro[0][1])}</p>'
                 '<div class="why"><strong>How this document is used.</strong> Claude wrote it on 22 December, from what the owner said that night about the '
                 'region and about traits that emerge as time passes, and the owner asked for it to be kept here with the design documents. "You" in it is '
                 'the owner. It is a plan: of it the page of traits (step 54), the country (step 61), the sites (step 62) and the meadows below (step 63) are built, and each part is his to take, change or set aside. Its questions for him are in the '
                 f'<a href="{TREE}">decision tree</a>, and his answers so far are in <a href="{PAGE_OF[LAST]}#s{LAST}">section {LAST}</a>. The text is the '
                 'plan as it stands in the project; the map was redrawn for the web from the sketch in it.</div>')
    body += '<p class="dsections">' + ' · '.join(f'<a href="#s{n}">{n}. {html.escape(sec[n][0])}</a>' for n in rng) + '</p>'
    for n in rng:
        body += f'<article class="dsection" id="s{n}"><h3>{n}. {html.escape(sec[n][0])}</h3>{render(n, sec[n][1])}</article>'
    if p == N:
        body += STANDS
    # Sections that are on another page, for a link made when they were on this one (script.js sends it on).
    moved = {f's{n}': PAGE_OF[n] for n in sorted(PAGE_OF) if PAGE_OF[n] != fname}
    if p != N:
        moved['stands-h'] = PARTS[-1][0]
    body += pager + f'<script type="application/json" id="moved">{json.dumps(moved, separators=(",", ":"))}</script></section>'
    title = f'Settlement — {SHORT}: {name.lower()}' + ('' if p == 1 else f', part {p}')
    desc = (f'{SHORT}, part {p} of {N}: {what}. Claude\'s reading of the owner\'s thinking on the region and on traits that emerge as time passes. A plan: of it, the page of traits, the country, the sites and the meadows below are built.')
    open(f'{ROOT}/design/{fname}', 'w').write(page(title, desc, body, foot=SHORT))

# its block in style.css: put in at the end the first time, replaced in place after that
st = open(f'{ROOT}/style.css').read()
old = re.search(r'\n/\* A plan for 1828 .*?/\* end: a plan for 1828 \*/\n', st, re.S)
open(f'{ROOT}/style.css', 'w').write(st[:old.start()] + CSS + st[old.end():] if old else st + CSS)
print('plan for 1828:', ', '.join(f'{f} (sections {r[0]} to {r[-1]})' for f, _, r in PARTS))
