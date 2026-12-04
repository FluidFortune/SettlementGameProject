"""Generate the Design documents section of the site from the parsed handoff PDF."""
import json, re, html, os
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SRC = '/home/claude/design_src'
OUT = f'{ROOT}/design'
os.makedirs(f'{OUT}/img', exist_ok=True)

NAV = [('index.html', 'Home'), ('vision.html', 'Vision'), ('systems.html', 'Systems'), ('technical.html', 'Technical'),
       ('roadmap.html', 'Roadmap'), ('design.html', 'Design docs'), ('design/thomas-hale.html', 'Thomas Hale'), ('decisions.html', 'Decisions'),
       ('buildlog.html', 'Build log'), ('fieldnotes.html', 'Field notes')]

H_TITLE = 'Design handoff: history, playability, politics and emerging institutions'
H_SHORT = 'Design handoff'
CREDIT = 'Written by the project owner with Peter (ChatGPT) · 29 November 2026'


def page(title, desc, body, prefix='../', foot='Design documents', scripts=''):
    cur = 'design/thomas-hale.html' if 'Thomas Hale' in foot else 'design.html'
    nav = ''.join(f'<a href="{prefix}{h}"{" aria-current=\"true\"" if h == cur else ""}>{t}</a>' for h, t in NAV)
    return (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<meta name="description" content="{html.escape(desc)}"><title>{html.escape(title)}</title><link rel="stylesheet" href="{prefix}style.css"></head>'
            f'<body><a class="skip" href="#main">Skip to content</a><header class="top"><a class="brand" href="{prefix}index.html"><span class="mark">◈</span> SETTLEMENT <small>DESIGN JOURNAL</small></a>'
            f'<button id="menu" aria-expanded="false" aria-controls="nav">Contents ☰</button><nav id="nav" aria-label="Contents">{nav}</nav></header>'
            f'<main id="main">{body}</main><footer><span>SETTLEMENT / {html.escape(foot)}</span><span>Design documents are plans and thinking, kept as written. What was actually built is in the <a href="{prefix}buildlog.html" style="color:#e6eadf">build log</a>.</span></footer>'
            f'<script src="{prefix}script.js" defer></script>{scripts}</body></html>')


# ---------------------------------------------------------------- images
def save_img(src, name, diagram):
    im = Image.open(src)
    if im.mode in ('RGBA', 'P', 'LA'):
        bg = Image.new('RGB', im.size, 'white')
        bg.paste(im.convert('RGBA'), mask=im.convert('RGBA').split()[-1])
        im = bg
    im = im.convert('RGB')
    maxw = 1600 if diagram else 1400
    if im.width > maxw:
        im = im.resize((maxw, round(im.height * maxw / im.width)), Image.LANCZOS)
    if diagram:
        out = f'{name}.png'
        im.quantize(colors=128, method=Image.Quantize.MEDIANCUT).save(f'{OUT}/img/{out}', optimize=True)
    else:
        out = f'{name}.jpg'
        im.save(f'{OUT}/img/{out}', quality=84, optimize=True, progressive=True)
    return out, im.width, im.height


data = json.load(open(f'{SRC}/elements.json'))
img_files = {int(re.search(r'p(\d+)', f).group(1)): f'{SRC}/img/{f}' for f in os.listdir(f'{SRC}/img')}
figs = {}
for e in data['main'] + data['plates']:
    if e['kind'] != 'figure':
        continue
    m = re.search(r'FIGURE (\d+)', e['label'])
    num = int(m.group(1))
    diagram = 'REDRAWN' in e['label'] or 'STATIC' in e['label']
    fn, w, h = save_img(img_files[e['page']], f'fig{num:02d}', diagram)
    e.update(num=num, file=fn, w=w, h=h, diagram=diagram)
    figs[num] = e


def credit_html(e):
    c = e['credit'].strip()
    if not c:
        return 'Diagram drawn for the design handoff.'
    c = c.replace('>Source<', '>source<')
    return 'Credit: ' + c


def figure_html(e, prefix='', cls=''):
    title = html.escape(e['title'].strip())
    desc = e['desc'].strip()
    alt = html.escape(re.sub('<[^>]+>', '', desc) or e['title'])
    return (f'<figure class="dfig{cls}" id="figure-{e["num"]}"><img src="{prefix}img/{e["file"]}" alt="{alt}" width="{e["w"]}" height="{e["h"]}" loading="lazy">'
            f'<figcaption><span class="dfig-no">Figure {e["num"]}</span> <strong>{title}</strong>. {desc} <span class="dfig-credit">{credit_html(e)}</span></figcaption></figure>')


# ---------------------------------------------------------------- split into sections
main = data['main']
sections = []  # (num, title, [elements])
cur = None
for e in main:
    if e['kind'] == 'h3':
        m = re.match(r'(\d+)\.\s*(.*)', e['text'])
        if m:
            cur = [int(m.group(1)), m.group(2), []]
        else:
            cur = [e['text'], e['text'], []]
        sections.append(cur)
        continue
    if cur is not None:
        cur[2].append(e)
sec = {s[0]: s for s in sections}
refs = sec['Historical references'][2]


def find(els, pred, start=0):
    for i in range(start, len(els)):
        if pred(els[i]):
            return i
    raise KeyError


def text_of(e):
    return re.sub('<[^>]+>', '', e.get('html', e.get('text', '')))


# --- section 6: the six values as a definition list
els = sec[6][2]
a = find(els, lambda e: text_of(e).startswith('SimCity Societies organized'))
b = find(els, lambda e: text_of(e).startswith('Buildings produced'))
pairs = els[a + 1:b]
dl = '<dl class="dvalues">' + ''.join(f'<div><dt>{text_of(pairs[k])}</dt><dd>{text_of(pairs[k + 1])}</dd></div>' for k in range(0, len(pairs), 2)) + '</dl>'
els[a + 1:b] = [{'kind': 'raw', 'html': dl}]

# --- section 14: interactive simulator replaces the flattened text and the static figure
els = sec[14][2]
a = find(els, lambda e: e['kind'] == 'h4' and 'first agricultural economy' in e['text'])
b = find(els, lambda e: 'This simplified model' in text_of(e))
tail = text_of(els[b])
tail = tail[tail.find('This simplified model'):]
els[a:b + 1] = [{'kind': 'widget', 'name': 'sim', 'fallback': 11}, {'kind': 'p', 'html': html.escape(tail)}]
els[:] = [e for e in els if not (e['kind'] == 'figure' and e['num'] == 11)]

# --- section 16: community profile
els = sec[16][2]
a = find(els, lambda e: e['kind'] == 'h4' and 'character of a community' in e['text'])
b = find(els, lambda e: text_of(e).startswith('Conceptual visualization'))
note = text_of(els[b])
els[a:b + 1] = [{'kind': 'widget', 'name': 'profile', 'fallback': 12}, {'kind': 'raw', 'html': f'<p class="dnote">{html.escape(note)}</p>'}]
els[:] = [e for e in els if not (e['kind'] == 'figure' and e['num'] == 12)]

# --- section 21: image plates gallery at the end of the section
els = sec[21][2]
els[:] = [e for e in els if not text_of(e).startswith('Image plates')]
plates = [e for e in data['plates'] if e['kind'] == 'figure']
els.append({'kind': 'raw', 'html': '<h4 id="image-plates">Image plates</h4><p class="dnote">The images that accompanied this section.</p><div class="dgallery">' + ''.join(figure_html(p) for p in plates) + '</div>'})

# --- section 22: the farmland question card
els = sec[22][2]
a = find(els, lambda e: text_of(e).startswith('Illustrative in-game decision'))
b = find(els, lambda e: text_of(e).startswith('Interface prototype only'))
fig23 = figs[23]
note = text_of(els[b])
els[a:b + 1] = [{'kind': 'figure', **fig23}, {'kind': 'widget', 'name': 'farmland', 'fallback': 24},
                {'kind': 'raw', 'html': f'<p class="dnote">{html.escape(note)}</p>'}]
# drop the original figure-23 entry (now re-added) and the stray domain line, and the static fig 24
seen = False
clean = []
for e in els:
    if e['kind'] == 'figure' and e.get('num') == 23:
        if seen:
            continue
        seen = True
    if e['kind'] == 'figure' and e.get('num') == 24:
        continue
    if text_of(e).strip() == 'shelburnemuseum.org' or (e['kind'] == 'h4' and e['text'] == 'The Farmland Question'):
        continue
    clean.append(e)
els[:] = clean
# the heading 'Proposed event presentation' stays; the figure moves under it
i = find(els, lambda e: e['kind'] == 'h4' and 'Proposed event' in e['text'])

# --- section 23: timeline
els = sec[23][2]
a = find(els, lambda e: re.match(r'18\d\d —', text_of(e)))
items = []
k = a
while k < len(els) and re.match(r'18\d\d —', text_of(els[k])):
    yr, title = text_of(els[k]).split(' — ', 1)
    items.append((yr, title, text_of(els[k + 1])))
    k += 2
tl = '<ol class="dtimeline">' + ''.join(f'<li><span class="dyear">{y}</span><div><strong>{html.escape(t)}</strong><p>{html.escape(d)}</p></div></li>' for y, t, d in items) + '</ol>'
els[a:k] = [{'kind': 'raw', 'html': tl}]

# --- section 35: standing instructions as a list of principles
els = sec[35][2]
els[1:] = [{'kind': 'raw', 'html': '<ul class="dprinciples">' + ''.join(f'<li>{e["html"].replace("</strong> <strong>", " ")}</li>' for e in els[1:]) + '</ul>'}]


# ---------------------------------------------------------------- render elements
def render(els, prefix=''):
    out = []
    lst = None
    for e in els:
        k = e['kind']
        lk = {'bullet': 'ul', 'check': 'ul class="dcheck"', 'num': 'ol'}.get(k)
        if lst and lk != lst:
            out.append('</' + lst.split()[0] + '>')
            lst = None
        if lk:
            if not lst:
                out.append('<' + lk + '>')
                lst = lk
            out.append(f'<li>{e["html"].replace("</strong> <strong>", " ").replace("</em> <em>", " ")}</li>')
            continue
        if k == 'p':
            h = e['html'].replace('</strong> <strong>', ' ').replace('</em> <em>', ' ')
            if re.fullmatch(r'<strong>.*</strong>', h.strip()) and len(text_of(e)) > 40:
                out.append(f'<p class="dcallout">{h[8:-9]}</p>')
            elif text_of(e).strip() == '0/13':
                continue
            else:
                out.append(f'<p>{h}</p>')
        elif k == 'h4':
            out.append(f'<h4>{html.escape(e["text"])}</h4>')
        elif k == 'table':
            head = ''.join(f'<th>{html.escape(x)}</th>' for x in e['head'])
            rows = ''.join('<tr>' + ''.join(f'<td>{c}</td>' for c in r) + '</tr>' for r in e['rows'])
            out.append(f'<div class="table-wrap"><table><thead><tr>{head}</tr></thead><tbody>{rows}</tbody></table></div>')
        elif k == 'code':
            out.append(f'<pre class="dcode"><code>{html.escape(e["text"])}</code></pre>')
        elif k == 'figure':
            out.append(figure_html(e, prefix))
        elif k == 'raw':
            out.append(e['html'])
        elif k == 'widget':
            fb = figs[e['fallback']]
            out.append(f'<div class="dwidget" data-widget="{e["name"]}"><noscript>{figure_html(fb, prefix)}</noscript></div>')
        elif k == 'other':
            if text_of(e).strip() in ('JSON',):
                continue
            out.append(f'<p class="dnote">{e["html"]}</p>')
    if lst:
        out.append('</' + lst.split()[0] + '>')
    return '\n'.join(out)


PARTS = [
    (1, 'Historical influences and lessons from previous simulation games', range(2, 9)),
    (2, 'Political and socioeconomic simulation', range(9, 15)),
    (3, 'The emergence of social identity', range(15, 22)),
    (4, 'Decision points as a gameplay system', range(22, 25)),
    (5, 'Technical implementation in Godot', range(25, 32)),
    (6, 'Immediate development handoff', range(32, 37)),
]
ROMAN = {1: 'I', 2: 'II', 3: 'III', 4: 'IV', 5: 'V', 6: 'VI'}


def part_file(p):
    return f'handoff-{p}.html'


# Where the game stands, per part (3 Dec 2026, after step 52). Links are relative to design/.
L = lambda n: f'<a href="../log/step-{n:02d}.html">step {n}</a>'
STANDS = {
    1: [('In the game', 'done', f'Terrain and disasters already shape decisions: the creek floods, and the Hales moved their home to higher ground ({L(11)}, {L(14)}).'),
        ('In the game', 'done', f'No population shortcuts: the Pratts survive their first winter only on real food, water, firewood and shelter ({L(18)}); families arrive on their own schedule and can leave ({L(21)}), and from their second year they learn ({L(34)}). In 1827 ten households come, a year of growth ({L(38)}), some together as parties of kin and companions who lean on each other ({L(41)}).'),
        ('In the game', 'done', f'Accessibility over clicking: standing household orders instead of clicking every trip ({L(4)}), with a store about to run out put before everything ({L(45)}), and a side panel that opens one section at a time, solid and easy to read ({L(14)}, {L(44)}).'),
        ('Groundwork', 'part', f'Regional architecture: region coordinates and zone ids in every record ({L(10)}); one zone so far.'),
        ('Later', 'todo', 'Humor and personality. The owner, before 0.0.4: "At this stage keep things plain. Humor later. This era feels humorless." Petitioners, advisors and the suspiciously wealthy relative wait for a later era.')],
    2: [('In the game', 'done', f'Politics before government: the first agreement between Abel Hale and Ezra Pratt (public ways to the water) is a founding event, not a player choice ({L(18)}).'),
        ('In the game', 'done', f'Exchange between households, with careful bookkeeping: nothing made or lost in a transfer, every transfer in a ledger, debts that fall due ({L(19)}). The groundwork for everything in this part.'),
        ('Open', 'next', f'The farmland question itself: cooperative, private, mixed or postponed. The owner, 30 November: a second plot used as a meadow that becomes farmland as it\'s cleared is "a good later pivot point"; when is still open. Three more families have taken claims ({L(27)}, {L(29)}), and land can change hands ({L(30)}). The township, laid out in the winter of 1826, gives the 1827 families lots by tier: farms by the creek, small farms farther back, village lots on the road ({L(37)}, {L(38)}).'),
        ('In the game', 'done', f'A first case of labor for pay: with a smokehouse on the Hales\' land by the line, Ezra Pratt can cure the Hales\' meat for food going into winter, and the Hales choose whether to take him on ({L(20)}). Whether that is shared work or the start of the Hales as employers is left open.'),
        ('In the game', 'done', f'Money begins from the road: from 1826 travellers pay coin for the Hales\' spare hay, and the merchant takes it ({L(35)}). Families in their first year offer the Hales work for food ({L(34)}). Jonas Reed keeps a trading post on the road from 1826 ({L(36)}) and a store in 1827, with tools and accounts kept for families who pay at harvest ({L(40)}). Newcomers bring little coin; Reed\'s book gives credit and keeps each family\'s standing, settled at harvest ({L(41)}).'),
        ('In the game', 'done', f'Shared work for a shared building: every family gives labor to the schoolroom Sarah Ashby commissions, onto the Hales\' barn since step 42, and it raises good will toward the Hales however they stood ({L(39)}, {L(42)}). Families who came together raise each other\'s cabins and share food ({L(41)}). The first talk of a shared ditch for irrigation, October 1826 ({L(37)}).'),
        ('In the game', 'done', f'Tenancy: the Hales\' first cabin by the creek is leased, to Clark Beddows for his work ({L(26)}) and to the Ashbys on terms the Hales set, from free to exploitative ({L(29)}).'),
        ('In the game', 'done', f'Labor as currency between families: the Hales lend a hand with what a neighbor is building, and the family works the hours back for them once their own cabin is up, or takes it as a gift ({L(46)}).'),
        ('In the game', 'done', f'A market between families: a family short of hay buys it from a family with spare, for coin, or borrows it against next summer\'s cutting, before it goes to Jonas Reed, who buys hay and sells it, or to the Hales ({L(48)}).')],
    3: [('Agreed', 'done', 'No hidden personality flag: whether the Hales are community-builders or opportunists comes from what they do. Abel Hale is significant but not a declared character arc.'),
        ('In the game', 'done', f'Two decision points from the table are already answered in play: creek access (public ways between later claims, which keep to one side of the creek) and newcomers taking land (a home lot no bigger than the founders\', {L(15)} and {L(18)}).'),
        ('Groundwork', 'part', f'The Hales\' children watch: each answer Abel gives a neighbor goes into the histories of the children aged 6 to 15, with a tally of the household\'s ways ({L(20)}). Thomas\'s card now says what he\'s learning from it, including where the hay money goes ({L(35)}); when he grows up it could shape him. Who leads the township plan in the winter of 1826 (Abel with Thomas, Thomas, or Abel) is the player\'s choice and goes into his history ({L(37)}); from 1827 he goes to winter school ({L(39)}).'),
        ('Later', 'todo', 'Community dimensions, preferences, governance and legitimacy. Nothing yet; they come when there are competing interests to model.')],
    4: [('In the game', 'done', f'Decisions as events with a pop-up that pauses the game, recorded in the journal, the Land section and both men\'s life histories ({L(18)}).'),
        ('Proposed', 'part', 'Today the first agreement fires on a date (14 days after the first family arrives). A reusable decision engine would trigger it from conditions instead, and the first agreement would become its first entry.'),
        ('Agreed', 'done', 'In the sample farmland pop-up Abel argues for private ownership. Not at this stage: each household\'s position comes from its circumstances (labor, land, food), or from what the player has had the Hales do. It may fit later if he turns out to be "that guy."'),
        ('In the game', 'done', f'The player\'s role at the homestead stage: household priorities and standing orders ({L(4)}).'),
        ('In the game', 'done', f'The player isn\'t tied to the Hales: when the household dies the valley asks who the player follows, and the family chosen becomes the household ({L(51)}); or a role, Jonas Reed at his store, kept from behind the counter ({L(52)}); or nobody, and the player watches the valley go on.'),
        ('In the game', 'done', f'A second decision on a date: Ezra Pratt\'s curing offer on 1 August 1825, accept, counter or decline, with hard cut-offs around it ({L(20)}). Like the first agreement it would move into a decision engine later.')],
    5: [('In the game', 'done', f'The simulation core knows nothing about drawing: world state lives in data records, so another engine could draw the same world ({L(1)}).'),
        ('In the game', 'done', f'Saves are versioned and older saves upgrade ({L(3)}). New events wait for their conditions: an older save sees the Pratts arrive a few days after loading ({L(18)}).'),
        ('In the game', 'done', 'The simulation steps by game hours, not by frames; the checks run it with no screen at all.'),
        ('Adapted', 'part', 'The handoff\'s schemas are guides. The game keeps its existing ids (household_000001, person_000101) and adds fields to existing records rather than duplicating them.'),
        ('In the game', 'done', f'Founding households recorded while it was true: the Hales and the Pratts, with the first agreement ({L(26)}).'),
        ('In the game', 'done', f'Saves you can name and go back to, so a stretch of history can be replayed under changed rules ({L(32)}).')],
    6: None,  # checklist with status, below
}
CHECK = [  # as of step 53 (3 Dec 2026)
    ('Done', 'done', 'Read on 29 November 2026 against the roadmap and design notes.'),
    ('Partly', 'part', f'Claims are property, with founding households, holdings and leases ({L(26)}), parcels bought and sold and rights of way ({L(30)}). The farmland itself waits for the second zone.'),
    ('Done', 'done', f'Households with their own stores: the Pratts ({L(18)}), the Whitcombs with their cattle and hay ({L(27)}, {L(28)}), the Ashbys ({L(29)}), Jonas Reed ({L(36)}) and ten more in 1827 ({L(38)}).'),
    ('Done', 'done', f'Hours of work between households are in the ledger, by person and household ({L(19)}); each family\'s share of cutting and mending the trail ({L(25)}, {L(31)}); work offered for food ({L(34)}); each family\'s share of the schoolhouse ({L(39)}).'),
    ('Groundwork', 'part', f'A summer pasture of wild grass on the valley\'s high ground from 1827 ({L(53)}). The owner, 3 December: from about 1828, when the uplands won\'t carry the hay, the adjacent land, pasture first and farmland later.'),
    ('Partly', 'part', f'Private claims, land sales and leases on terms the Hales set ({L(29)}, {L(30)}); shared upkeep of the trail ({L(31)}). No cooperative ownership yet.'),
    ('Partly', 'part', f'Stores, spoilage and what\'s spare beyond the winter ({L(28)}, {L(32)}); surplus hay sold for coin, the first money ({L(35)}); a trading post and store that buy surplus for coin ({L(36)}, {L(40)}); hay sold and lent between families, and bought and sold by Reed ({L(48)}).'),
    ('Not started', 'todo', 'Waits for the second zone.'),
    ('Not started', 'todo', f'Waits for the farmland question. A first kind of terms is in: the rent the Hales set for the old cabin, from free to exploitative ({L(29)}).'),
    ('Ready', 'part', 'The journal, life histories and the decisions log record events as they happen.'),
    ('Every step', 'done', 'The original Hale world has upgraded through all 53 builds so far.'),
    ('Partly', 'part', f'Transfers make and lose nothing ({L(19)}); land deals and leases are checked ({L(29)}, {L(30)}), and so are coin and hay sales ({L(35)}) and trade at Reed\'s ({L(36)}); families now differ by what they\'ve learned ({L(34)}). Farmland ownership comes later.'),
    ('Ongoing', 'part', 'This section of the site, the build log, field notes and decisions.'),
]


def stands_box(p):
    if p == 6:
        sec32 = sec[32][2]
        checks = [e for e in sec32 if e['kind'] == 'check']
        rows = ''.join(f'<tr><td data-label="Item">{c["html"]}</td><td data-label="Status"><span class="badge {CHECK[i][1]}">{CHECK[i][0]}</span>{" <small>" + CHECK[i][2] + "</small>" if CHECK[i][2] else ""}</td></tr>' for i, c in enumerate(checks))
        return ('<aside class="dstands" aria-labelledby="stands-h"><h3 id="stands-h">Where the game stands</h3>'
                '<p>The handoff\'s checklist, against the game as of step 53 (3 December 2026).</p>'
                f'<div class="table-wrap"><table class="dstack"><thead><tr><th>Checklist item</th><th>Status</th></tr></thead><tbody>{rows}</tbody></table></div>'
                '<p>Exchange between households, ownership records and the first money are in. The farmland decision waits for the second zone, which is the owner\'s call (see the <a href="../roadmap.html">roadmap</a>).</p></aside>')
    lis = ''.join(f'<li><span class="badge {cls}">{lab}</span> {txt}</li>' for lab, cls, txt in STANDS[p])
    return (f'<aside class="dstands" aria-labelledby="stands-h"><h3 id="stands-h">Where the game stands</h3>'
            f'<p>Against this part of the handoff, as of step 53 (3 December 2026). Ideas here guide the build; each is taken up, changed or set aside as play shows what works.</p><ul>{lis}</ul></aside>')


def sec_title(n):
    return sec[n][1]


def contents_html(link_prefix=''):
    out = '<ol class="dparts">'
    out += f'<li><a href="{link_prefix}handoff.html#s1">1. {html.escape(sec_title(1))}</a></li>'
    for p, title, rng in PARTS:
        out += f'<li><a href="{link_prefix}{part_file(p)}"><strong>Part {ROMAN[p]}: {html.escape(title)}</strong></a><ol>'
        for n in rng:
            out += f'<li><a href="{link_prefix}{part_file(p)}#s{n}">{n}. {html.escape(sec_title(n))}</a></li>'
        out += '</ol></li>'
    return out + '</ol>'


def pager(p):
    prev = f'<a href="{part_file(p - 1)}">← Part {ROMAN[p - 1]}</a>' if p > 1 else '<a href="handoff.html">← Overview</a>'
    nxt = f'<a href="{part_file(p + 1)}">Part {ROMAN[p + 1]} →</a>' if p < 6 else '<a href="handoff.html#references">References →</a>'
    return f'<nav class="pager" aria-label="Parts">{prev}{nxt}</nav>'


SCRIPTS = '<script src="design.js" defer></script>'
for p, title, rng in PARTS:
    body = (f'<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / <a href="handoff.html">{H_SHORT}</a> / Part {ROMAN[p]}</p>'
            f'{pager(p)}<h2>Part {ROMAN[p]}<br><span class="dpart-title">{html.escape(title)}</span></h2><p class="dcredit">{CREDIT}</p>'
            '<p class="dsections">' + ' · '.join(f'<a href="#s{n}">{n}. {html.escape(sec_title(n))}</a>' for n in rng) + '</p>')
    for n in rng:
        body += f'<article class="dsection" id="s{n}"><h3>{n}. {html.escape(sec_title(n))}</h3>{render(sec[n][2])}</article>'
    body += stands_box(p) + pager(p) + '</section>'
    open(f'{OUT}/{part_file(p)}', 'w').write(page(f'Settlement — {H_SHORT}, Part {ROMAN[p]}: {title}', f'{H_TITLE}. Part {ROMAN[p]}: {title}.', body, scripts=SCRIPTS if p in (2, 3, 4) else ''))

# ---------------------------------------------------------------- overview page
ref_items = [e for e in refs if e['kind'] == 'bullet']
ref_intro = next(e for e in refs if e['kind'] == 'p')
handoff_note = next(e for e in refs if e['kind'] == 'p' and text_of(e).startswith('Handoff note'))
overview = (f'<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / {H_SHORT}</p>'
            f'<h2>{html.escape(H_TITLE)}</h2><p class="dcredit">{CREDIT} · 36 sections in six parts</p>'
            '<p class="lead">A design handoff for the next stages of the game: what to learn from earlier city-building games, how politics and property can arise before any government, how a community\'s character should come from play, and how to build it in Godot.</p>'
            '<div class="why"><strong>How this document is used.</strong> It guides the build; it doesn\'t dictate it. Each idea is taken up, changed or set aside depending on what works for the flow of the game, and each of those calls goes into the <a href="../decisions.html">decision tree</a>. Each part ends with a box saying where the game stands against it. The text is kept as written. The interactive examples were rebuilt for the web.</div>'
            f'<article class="dsection" id="s1"><h3>1. {html.escape(sec_title(1))}</h3>{render(sec[1][2])}</article>'
            f'<h3 id="contents">Contents</h3>{contents_html()}'
            f'<h3 id="references">Historical references</h3><p>{ref_intro["html"]}</p><ul>' + ''.join(f'<li>{e["html"]}</li>' for e in ref_items) + '</ul>'
            f'<p class="dnote">{handoff_note["html"].replace("</strong> <strong>", " ")}</p>'
            '<h3 id="images">About the images</h3><p>Screenshots of other games, paintings, photographs and renderings are reproduced for non-commercial design reference, each credited with a link to its source. Rights remain with their owners. Diagrams were drawn for the handoff; the agricultural simulator, the community profiles and the farmland card were interactive in the original and have been rebuilt here.</p>'
            f'<nav class="pager" aria-label="Parts"><a href="../design.html">← Design docs</a><a href="{part_file(1)}">Part I →</a></nav></section>')
open(f'{OUT}/handoff.html', 'w').write(page(f'Settlement — {H_TITLE}', f'{H_TITLE}: the design handoff for Settlement, by the owner with Peter (ChatGPT).', overview))
print('parts written; figures', sorted(figs))
