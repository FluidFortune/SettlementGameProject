"""The director: memory, paths, and a link to a language model (Claude for the owner, 24 Dec 2026; put with the design
documents at the owner's word the same day: asked "Want me to add the director plan to the design documents on the
website, as I did with the plan for 1828?", he said "Yes.").

Writes design/plan-the-director.html (part 1, sections 1 to 4) and design/plan-the-director-2.html (part 2, sections
5 to 9, and the "Where the game stands" box), straight from the plan as it stands in the game's docs:

    game/docs/plan-the-director.md

The text is not reworded: paragraphs, lists and the table of openings are set as they are, and a few phrases are made
links. The source is in this repository, so this can be run again in any session; when the plan changes, change it
there and run this. Its styles are the ones plan_1828.py put in style.css (.dplan).

    python3 sitegen/plan_director.py        then footer.py, then check_site.py
"""
import html, re, sys

sys.path.insert(0, '/home/claude/sitegen')
ROOT = '/home/claude/projectsettlement'
SRC = '/home/claude/settlementgameproject/game/docs/plan-the-director.md'
src = open('/home/claude/sitegen/design.py').read()
ns = {}
exec(src[:src.index('# ---------------------------------------------------------------- images')], ns)
page = ns['page']
L = lambda n: f'<a href="../log/step-{n:02d}.html">step {n}</a>'

SHORT = 'A plan for the director'
CREDIT = 'Written by Claude for the owner · 24 December 2026 · a plan: the director, two of its six paths and the link are built (steps 55 and 56)'
TREE = '../decisions/memory-paths-and-a-director.html'     # the plan's own page of the decision tree
LAST = 9                                                   # the last section: where it stands
PARTS = [('plan-the-director.html', 'memory, and the family\'s paths', range(1, 5)),
         ('plan-the-director-2.html', 'the director, the link, and what is built', range(5, LAST + 1))]
# Phrases made into links: (section, the words as they stand in the document, where they go)
LINKS = [
    (2, 'step 54', '../log/step-54.html'),
    (4, 'the sites of 1828', 'plan-1828.html#s4'),
    (7, 'the plan for 1828', 'plan-1828.html'),
    (9, 'step 55', '../log/step-55.html'),
    (9, 'step 56', '../log/step-56.html'),
]


def inline(t):
    t = html.escape(t, quote=False)
    t = re.sub(r'\*\*(.+?)\*\*', r'<strong>\1</strong>', t)
    return re.sub(r'`([^`]+)`', r'<code>\1</code>', t)


def blocks(lines):
    """Paragraphs, lists and the table, in order."""
    out, i = [], 0
    item = re.compile(r'(- |\d+\. )')
    while i < len(lines):
        ln = lines[i]
        if not ln.strip():
            i += 1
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
            while i < len(lines) and lines[i].strip() and not re.match(r'(- |\d+\. |\||#)', lines[i]):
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
        h += '<tr>' + ''.join(f'<td data-label="{html.escape(head[k])}">{inline(c)}</td>' for k, c in enumerate(r)) + '</tr>'
    return h + '</tbody></table></div>'


def render(n, blks):
    h = ''
    for kind, v in blks:
        if kind == 'p':
            h += f'<p>{inline(v)}</p>'
        elif kind in ('ul', 'ol'):
            h += f'<{kind}>' + ''.join(f'<li>{inline(x)}</li>' for x in v) + f'</{kind}>'
        else:
            h += table(v)
    for sec_no, words, href in LINKS:
        if sec_no == n:
            w = inline(words)
            assert h.count(w) == 1, (n, words, h.count(w))
            h = h.replace(w, f'<a href="{href}">{w}</a>')
    return h


lines = open(SRC).read().split('\n')
assert lines[0].startswith('# '), lines[0]
doc_title = lines[0][2:].strip()                                   # The director: memory, paths, and a link to a language model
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
assert kinds.count('table') == 1 and kinds.count('ol') == 2, kinds


def slug(t):
    """As decisions.py names its anchors."""
    return re.sub(r'[^a-z0-9]+', '-', t.lower()).strip('-')[:60]


Q = lambda words, question: f'<a href="{TREE}#{slug(question)}">{words}</a>'
STANDS = (f'<aside class="dstands" aria-labelledby="stands-h"><h3 id="stands-h">Where the game stands</h3>'
          f'<p>Against this plan, as of step 56 (24 December 2026), the latest build. The plan was written that afternoon and most of its first two steps were built by the evening. This is what is in the game, what is not, and what waits for the owner.</p><ul>'
          f'<li><span class="badge done">In the game</span> The first piece of memory: The valley so far, the valley\'s own record read back, and a count of every answer the household has given ({L(54)}).</li>'
          f'<li><span class="badge done">Built</span> The director, by rules: a look a week, one path at a time, weeks apart, a handful in a year, and a log of its hand kept with the save ({L(55)}).</li>'
          f'<li><span class="badge done">Built</span> Two of the six openings: a hand for the season, and a table for travellers. The table came second because the hand never opens in the owner\'s own game, where nothing waits for hands ({L(55)}).</li>'
          f'<li><span class="badge done">Built</span> Marks, shown on The valley so far, and the valley\'s chronicle ({L(55)}).</li>'
          f'<li><span class="badge done">Built</span> The link to a language model through Ollama: experimental, off unless turned on, its choice saved with the game ({L(56)}). '
          f'Checked against a stand-in for Ollama. {Q("Not yet tried with a model", "Does it work with a real model?")}.</li>'
          f'<li><span class="badge todo">Not built</span> The other four openings: the farm a leaving family sells, where Thomas learns, a share in Reed\'s store, a wagon bridge at the ford. '
          f'The valley meeting. What the families remember, read by the director. The file of standing instructions for tuning a model.</li>'
          f'<li><span class="badge next">Open</span> {Q("Which openings", "Which openings first?")}; {Q("a valley meeting each March", "A valley meeting each March?")}; '
          f'{Q("whether the model writes the words or only chooses", "What may the model do?")}; '
          f'{Q("what happens when the Hales keep refusing", "The hard road: do the families turn elsewhere when the Hales keep refusing?")}; '
          f'{Q("which model, and how it is tuned", "Which model, and how is it tuned?")}.</li>'
          '</ul></aside>')

for p, (fname, what, rng) in enumerate(PARTS, 1):
    other = PARTS[2 - p]
    if p == 1:
        crumb = SHORT
        pager = f'<nav class="pager" aria-label="Parts"><a href="../design.html">← Design docs</a><a href="{other[0]}">Part 2: {other[1]} →</a></nav>'
    else:
        crumb = f'<a href="{PARTS[0][0]}">{SHORT}</a> / Part 2'
        pager = (f'<nav class="pager" aria-label="Parts"><a href="{other[0]}">← Part 1: {other[1]}</a>'
                 f'<a href="{TREE}">Its questions, in the decision tree →</a></nav>')
    body = (f'<section class="section narrow dhandoff dplan"><p class="eyebrow"><a href="../design.html">Design docs</a> / {crumb}</p>{pager}'
            f'<h2>{html.escape(name)}<br><span class="dpart-title">{html.escape(sub.strip().capitalize())} · part {p} of 2: {what}</span></h2>'
            f'<p class="dcredit">{CREDIT}</p>')
    if p == 1:
        body += (f'<p class="lead">{inline(intro[0][1])}</p>'
                 '<div class="why"><strong>How this document is used.</strong> Claude wrote it on the afternoon of 24 December, from what the owner said that day about '
                 'memory, paths for the family, and a small language model to give the game direction. The owner had it put here with the design documents the same '
                 'evening. "You" in it is the owner. It is a plan: each part is his to take, change or set aside. The director, two of its six openings and the link '
                 f'were built the day it was written (<a href="{PARTS[1][0]}#s{LAST}">section {LAST}</a>); the rest waits for his answers, which are asked for in '
                 f'<a href="{PARTS[1][0]}#s8">section 8</a> and in the <a href="{TREE}">decision tree</a>. The text is the plan as it stands in the project.</div>')
    body += '<p class="dsections">' + ' · '.join(f'<a href="#s{n}">{n}. {html.escape(sec[n][0])}</a>' for n in rng) + '</p>'
    for n in rng:
        body += f'<article class="dsection" id="s{n}"><h3>{n}. {html.escape(sec[n][0])}</h3>{render(n, sec[n][1])}</article>'
    if p == 2:
        body += STANDS
    body += pager + '</section>'
    title = f'Settlement — {SHORT}: {sub.strip()}' + ('' if p == 1 else ', part 2')
    desc = (f'{SHORT}, part {p} of 2: {what}. Claude\'s plan, from the owner\'s messages of 24 December 2026, for deeper memory, more paths for the family, '
            'a director that goes by rules, and an experimental link to a language model.')
    open(f'{ROOT}/design/{fname}', 'w').write(page(title, desc, body, foot=SHORT))

print('plan for the director:', ', '.join(f'{f} (sections {r[0]} to {r[-1]})' for f, _, r in PARTS))
