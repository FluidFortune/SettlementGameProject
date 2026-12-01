"""One-time split of roadmap.html (1 Dec 2026: it ran to 16 tablet screens) into three pages:

  roadmap.html          where the build stands: the first prototype, the version milestones and status, what was
                        built that the roadmap didn't list, the gaps found
  roadmap-next.html     before neighbors (0.0.3), the next set of features, the design principles
  roadmap-forward.html  "Thinking forward": the owner's long-range thinking

The three are hand-kept pages from here on: a build that changes the status table edits roadmap.html, one that
changes the feature list edits roadmap-next.html. Safe to run again (it does nothing once the split is made).
"""
import json, re
ROOT = '/home/claude/projectsettlement'
MARK = '<!-- roadmap-split -->'
s = open(f'{ROOT}/roadmap.html').read()
if MARK in s:
    print('roadmap already split')
    raise SystemExit
a = s.index('<main id="main">') + len('<main id="main">')
b = s.index('</main>')
pre, main, post = s[:a], s[a:b], s[b:]
i_next = main.index('<h3>Before neighbors arrive (0.0.3)</h3>')
i_end = main.index('</section>', i_next)
i_fwd = main.index('<section id="thinking-forward"')
first = main[:i_next]
nxt = main[i_next:i_end]
fwd = main[i_fwd:]


def pager(prev, nxt_):
    f = lambda x: f'<a href="{x[0]}">{x[1]}</a>' if x else '<span></span>'
    return f'<nav class="pager" aria-label="Roadmap pages">{f(prev)}{f(nxt_)}</nav>'


P1 = ('roadmap.html', 'Where the build stands')
P2 = ('roadmap-next.html', 'Next features and principles')
P3 = ('roadmap-forward.html', 'Thinking forward')
moved = {'thinking-forward': 'roadmap-forward.html'}
page1 = (pre + MARK + first
         + '<p class="dtoc"><a href="roadmap-next.html">Before neighbors, the next set of features and the design principles →</a><a href="roadmap-forward.html">Thinking forward: what comes much later →</a></p>'
         + pager(None, (P2[0], P2[1] + ' →'))
         + f'<script type="application/json" id="moved">{json.dumps(moved, separators=(",", ":"))}</script></section>' + post)
page2 = (pre + '<section id="next" class="section"><p class="eyebrow"><a href="roadmap.html">Roadmap</a> / Next features and principles</p>'
         + pager((P1[0], '← ' + P1[1]), (P3[0], P3[1] + ' →')) + '<h2>What comes next, and the rules for building it.</h2>'
         + nxt + pager((P1[0], '← ' + P1[1]), (P3[0], P3[1] + ' →')) + '</section>' + post)
fwd2 = fwd.replace('<p class="eyebrow">Thinking forward</p>', '<p class="eyebrow"><a href="roadmap.html">Roadmap</a> / Thinking forward</p>' + pager((P2[0], '← ' + P2[1]), (P1[0], P1[1] + ' →')), 1)
assert fwd2 != fwd
fwd2 = fwd2[:fwd2.rindex('</section>')] + pager((P2[0], '← ' + P2[1]), (P1[0], P1[1] + ' →')) + '</section>'
page3 = pre + fwd2 + post


def retitle(p, t, d):
    p = re.sub(r'<title>.*?</title>', f'<title>{t}</title>', p, count=1)
    return re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{d}">', p, count=1)


open(f'{ROOT}/roadmap.html', 'w').write(page1)
open(f'{ROOT}/roadmap-next.html', 'w').write(retitle(page2, 'Settlement — Roadmap: next features and principles', 'Settlement roadmap: what was needed before neighbors, the next set of features, and the design principles.'))
open(f'{ROOT}/roadmap-forward.html', 'w').write(retitle(page3, 'Settlement — Roadmap: thinking forward', 'Settlement roadmap: the owner\'s long-range thinking, from the second zone and the wagon trail to Thomas Hale and a park named for him.'))
print('roadmap split into three pages')
