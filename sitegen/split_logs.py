"""The build log and the field notes, each on two pages (24 Dec 2026). With step 54 both passed nine tablet screens
(check_site.py). The newer steps stay on buildlog.html and fieldnotes.html, where a new step's card and row are still
added; steps 1 to 30 move to buildlog-earlier.html and fieldnotes-earlier.html. Also brings the two stale counts of
checks on those pages up to date. One-off, and safe to run again (it moves only what is still on the first page).
Then footer.py and check_site.py."""
import html, os, re

ROOT = '/home/claude/projectsettlement'
CUT = 30            # steps 1 to CUT are the earlier ones
CHECKS, STEP, DAY = '1,147', 56, '24 December 2026'


def shell(src, title, desc, foot, main):
    a = src.index('<main id="main">') + len('<main id="main">')
    b = src.index('</main>')
    page = src[:a] + main + src[b:]
    page = re.sub(r'<title>.*?</title>', f'<title>{html.escape(title)}</title>', page, count=1)
    page = re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{html.escape(desc)}">', page, count=1)
    return re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', f'<footer><span>SETTLEMENT / {html.escape(foot)}</span>', page, count=1)


# ---------------------------------------------------------------- the build log
p = f'{ROOT}/buildlog.html'
s = open(p).read()
cards = re.findall(r'<a class="step-card" id="step(\d+)".*?</a>', s, flags=re.S)
old = [m.group(0) for m in re.finditer(r'<a class="step-card" id="step(\d+)".*?</a>', s, flags=re.S) if int(m.group(1)) <= CUT]
more = f'<p class="more-steps"><a class="cta-text" href="buildlog-earlier.html">Steps 1 to {CUT}: the first three days →</a></p>'
if old:
    for c in old:
        s = s.replace(c, '', 1)
    assert '</div></section>' in s
    if 'buildlog-earlier.html' not in s:
        i = s.index('</div></section>', s.index('<div class="step-grid">')) + len('</div>')
        s = s[:i] + more + s[i:]
    s = s.replace('<h3>All steps, newest first</h3>', f'<h3>Steps {CUT + 1} on, newest first</h3>', 1)
    main = (f'<section class="section"><p class="eyebrow"><a href="buildlog.html">Build log</a> / Steps 1 to {CUT}</p><h2>The first thirty steps.</h2>'
            f'<p class="lead">Steps 1 to {CUT} of the <a href="buildlog.html">build log</a>, 28 to 30 November 2026: from an empty valley to the first neighbors, '
            'trade between households, and land changing hands. Newest first. Each card opens the step, with its screenshots and field notes.</p>'
            f'<div class="step-grid">{"".join(old)}</div>'
            f'<p class="more-steps"><a class="cta-text" href="buildlog.html">← Steps {CUT + 1} on, and the latest build</a></p></section>')
    open(f'{ROOT}/buildlog-earlier.html', 'w').write(shell(
        s, f'Settlement — Build log, steps 1 to {CUT}',
        f'The build log of Settlement, steps 1 to {CUT} (28 to 30 November 2026): each step as it was built, with screenshots from the game and field notes.',
        f'Build log, steps 1 to {CUT}', main))
s = re.sub(r'· \d[\d,]* automated checks passing\.', f'· {CHECKS} automated checks passing as of step {STEP}.', s, count=1)
open(p, 'w').write(s)

# ---------------------------------------------------------------- the field notes
p = f'{ROOT}/fieldnotes.html'
s = open(p).read()
a = s.index('<tbody>') + len('<tbody>')
b = s.index('</tbody>')
rows = re.findall(r'<tr>.*?</tr>', s[a:b], flags=re.S)
num = lambda r: int(re.search(r'<td>(?:<a [^>]*>)?(\d+)', r).group(1))
old = [r for r in rows if num(r) <= CUT]
if old:
    head = re.search(r'<thead>.*?</thead>', s, flags=re.S).group(0)
    keep = [r for r in rows if num(r) > CUT]
    s = s[:a] + ''.join(keep) + s[b:]
    if 'fieldnotes-earlier.html' not in s:
        i = s.index('</table></div>') + len('</table></div>')
        s = s[:i] + f'<p class="more-steps"><a class="cta-text" href="fieldnotes-earlier.html">Steps 1 to {CUT} →</a></p>' + s[i:]
    main = (f'<section class="section"><p class="eyebrow"><a href="fieldnotes.html">Field notes</a> / Steps 1 to {CUT}</p><h2>How the first thirty steps were checked.</h2>'
            f'<p class="lead">The checks behind steps 1 to {CUT} of the <a href="buildlog-earlier.html">build log</a>. Each step\'s full field notes are on its own page.</p>'
            f'<div class="table-wrap"><table>{head}<tbody>{"".join(old)}</tbody></table></div>'
            f'<p class="more-steps"><a class="cta-text" href="fieldnotes.html">← Steps {CUT + 1} on</a></p></section>')
    open(f'{ROOT}/fieldnotes-earlier.html', 'w').write(shell(
        s, f'Settlement — Field notes, steps 1 to {CUT}',
        f'Field notes for steps 1 to {CUT} of Settlement: which automated checks cover each step.',
        f'Field notes, steps 1 to {CUT}', main))
s = re.sub(r'<span class="badge done">\d[\d,]* checks passing</span>&nbsp; as of step [^<]*</p>',
           f'<span class="badge done">{CHECKS} checks passing</span>&nbsp; as of step {STEP} · {DAY}</p>', s, count=1)
open(p, 'w').write(s)

# ---------------------------------------------------------------- links to a card that moved
n = 0
for d, _, fs in os.walk(ROOT):
    if '.git' in d:
        continue
    for f in fs:
        if not f.endswith('.html'):
            continue
        q = os.path.join(d, f)
        t = open(q).read()
        u = re.sub(r'buildlog\.html#step(\d+)\b', lambda m: (f'buildlog-earlier.html#step{m.group(1)}' if int(m.group(1)) <= CUT else m.group(0)), t)
        if u != t:
            open(q, 'w').write(u)
            n += 1
st = open(f'{ROOT}/style.css').read()
if '.more-steps' not in st:
    open(f'{ROOT}/style.css', 'w').write(st + '\n/* the build log and field notes on two pages (24 Dec 2026) */\n.more-steps{margin:4px 0 26px;font-weight:600}\n')
print(f'build log: {len(cards)} cards, {len(old)} rows moved this run; links repointed in {n} files')
