"""Step 44 on the site: the side panel rebuilt (1 Dec 2026). One-off: writes log/step-44.html, the build log and home
cards, the home page's status list, the field-notes row, the links from step 43, the step counts, and the roadmap rows.
Run once, then decisions.py, design.py, design_extra.py, paginate.py, footer.py and check_site.py. Safe to run again
(it rewrites the same things)."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('before_1_as_it_opens', '160_the_old_panel'), ('after_1_as_it_opens', '161_the_new_panel'),
         ('after_2b_a_family', '162_one_family_unfolded'), ('after_4_household_and_a_card', '163_household_and_thomas'),
         ('after_7_a_request', '164_a_trapper_at_the_door'), ('after_3_stores', '165_the_stores')]
for src, dst in SHOTS:
    Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

TITLE = 'A solid side panel, one section at a time'
META = 'STEP 44 · VERSION 0.0.4 EXTENDED · 1 DECEMBER 2026'
SUM = 'The side panel rebuilt after The Clinician: solid, twelve sections in a grid, and only the one you click opens. It costs 2 to 5 ms a frame where it cost 12.5.'


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


entry = f'''<article class="log-entry" id="step44"><span class="meta">{META}</span><h3>{TITLE}</h3>
<p class="why"><strong>How we got here.</strong> The owner, 1 December: "The sidebar menu. It's getting too busy. We need more permanent collapsable sections. Make it easier to open and close things. It's way too busy right now. And the transluscent nature of it actually doens't help reading things. I'm thinking something more solid, better graphics have to be possible. Almost like The Clinician except for the game." And, while it was being built: "More solid separation of sections. Maybe instead of a long scroll you click on a section and ONLY that section emerges, then you collapse, rather than having to scroll the whole way." The Clinician is the owner's analysis app: tabs along the top, solid panels, gold, cyan and green on near-black, small capitals for labels and a monospaced face for figures.</p>
<p class="planned">Planned: a panel you can read at a glance. Solid, not see-through. Only one section open at a time. Nothing in the simulation changes.</p>
<ul>
<li><strong>Solid.</strong> Near-black panels with ruled edges and raised tiles; nothing of the valley shows through. The person card and every window that asks something (requests, deals, trade, saves, land) look the same.</li>
<li><strong>Always in view.</strong> At the top: the time and date in large type, the season and weather, the creek and the crossing, the speed buttons with drawn icons, and Hide. Under them, four gauges: days of water, food, firewood and hay, each with a bar, red under a day and amber under half of what the household aims to keep.</li>
<li><strong>Twelve sections in a grid.</strong> Household, Neighbors, Animals; Land, Water, Stores; Priorities, Work, Build; Projects, Journal, Game. Each tile has an icon, a name and a line saying what's in it: "4 well", "15 households", "4 cows · 1 pig", "clean", "20 of 26 h left", "11 to choose". The line turns amber or red when something wants a look: a neighbor asking ("1 asking"), a store running low, someone sick, the claim's bounds not marked.</li>
<li><strong>One at a time.</strong> Click a tile and only that section opens, below the grid. Click the tile again, or the fold mark, and it closes, and the panel shrinks back to the clock, the gauges and the grid. The game remembers which section was open. Hide (or Tab) still folds the whole panel to the clock and the gauges. In Neighbors each family is a card of its own, and one is unfolded at a time.</li>
<li><strong>Easier to read.</strong> A name on one line and what they're doing underneath in small grey type, for the family, the neighbors and the animals, where both had been crowded onto one line and cut short. The Build list gives each building's hours and timber under its name. The Journal puts the date in grey before each line, newest first, and leaves out the everyday trips ("Abel brought back 16 gal of water"), which were most of it; a box brings them back.</li>
<li><strong>The look.</strong> The Clinician's colors: gold for what's selected, cyan for water, green for good, amber and red for trouble. IBM Plex type (Sans, Mono for figures, Sans Condensed for labels), under the Open Font Licence, bundled with the game. The icons are drawn by the game itself, with no image files.</li>
<li><strong>Small things the new panel showed.</strong> "A Drover With Cattle bought…" is now "A drover with cattle bought…"; "The corn in bed 4 are ready" is "is ready"; a cool day in June is "cold for the season", not "a cold snap".</li>
</ul>
<p>The shots are from the valley the town run saved on 15 October 1827, loaded with this build and played on to ten in the morning, 6 November. The first is the same moment with the build before this one.</p>
<div class="shots">{fig('160_the_old_panel', 'Before: the side panel see-through, every section open in one long scroll', 'Before: 6 November 1827, ten in the morning, with the panel as it was. The valley shows through, and every section is open in one long scroll.')}{fig('161_the_new_panel', 'After: a solid panel with the clock, the creek, four gauges and twelve section tiles', 'After: the same moment. The clock, the creek, the speed buttons and four gauges, then twelve sections, none of them open.')}</div>
<div class="shots">{fig('162_one_family_unfolded', 'Neighbors open, with the Pratts\' card unfolded', 'Neighbors open, and one family unfolded: the Pratts. The other fourteen households stay folded below.')}{fig('163_household_and_thomas', 'Household open, with Thomas Hale\'s card on the left', 'Household open, and Thomas\'s card: each name on one line, what they\'re doing underneath. Thomas and Ruth are at school.')}</div>
<div class="shots">{fig('164_a_trapper_at_the_door', 'A solid window: a trapper at the door with three answers', '27 October 1827, six in the morning: Eli Crane, a trapper down from the hills, at the door. The window is solid too.')}{fig('165_the_stores', 'Stores open: water, food, firewood and stone with their bars', 'Stores: each with a bar in its own color, what it holds, how many days that is, and what it\'s made of.')}</div>
<div class="result"><strong>Measured:</strong> Checks: 815 before, 818 now (three for the journal's wording), all passing. The panel brought up to date in the 1827 valley with sixteen households, forty times each, in the same build but for the panel: 12.5 ms before (12.8 with every section open, 12.45 with every section folded: the old panel rewrote every section, folded or not); 2.1 ms now with no section open, and 2.1 to 4.9 ms with one open (Land the most). It is still brought up to date once a frame, not once a game hour (step 43). Soak, from the 15 October 1827 save: a year, seed 3, with four saves loaded and played beside the original: no problems.</div>
<div class="why"><strong>Not done, and known:</strong> The panel has no checks of its own: the checks run with no screen. It was looked at in renders at 1280 by 720: every section, a family unfolded, the person card, a request and the panel hidden. The deal, trade, saves and land windows have the new look but were not each rendered. The panel is 372 pixels wide; on a narrow window it covers more of the valley. The owner's other question in the same message, what the first two years are missing, is answered on a page of open questions: <a href="../decisions/the-first-two-years.html">The first two years: what's missing</a>.</div>
</article>'''
notes = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the journal's wording (3, new). 818 in all. The panel itself is drawn, not simulated, so it was checked by rendering it.</p>
<p><strong>What they show</strong></p><ul>
<li>When the corn in a bed is ready the journal says "The corn in bed 1 is ready to harvest."; for beans, "are ready".</li>
<li>A drover buying hay is "A drover with cattle", not "A Drover With Cattle".</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li>The first run came up with no style at all: Godot refuses a style named after one of its own kinds of window ("Window"). Renamed "Dialog".</li>
<li>At start the panel tried to fill the person card before the card existed.</li>
<li>The Stores tile flagged the water in amber all the time. The household keeps two days of water and the flag was "under three days". Now a store is flagged under half of what the household aims to keep, or under a day.</li>
<li>Names and what they were doing were cut short on one line ("At school, with Mrs. Ashb…"), and so were the animals ("in the barn · milk 38% · …") and the Land tile ("7.5 acres · st…"). Two lines now; the Land tile says "not marked" while the bounds aren't.</li>
<li>The − and + beside the Priorities stretched to the height of the hay line's wrapped text.</li>
<li>Once the journal was easy to read, it was mostly water trips, and it said "A Drover With Cattle bought…". A two-year run made for the owner's other question showed "The corn in bed 4 are ready" and "a cold snap" on a mild June day.</li>
</ul></div></section>'''

s43 = open(f'{ROOT}/log/step-43.html').read()
a = s43.index('<main id="main">') + len('<main id="main">')
b = s43.index('</main>')
pager = '<nav class="pager" aria-label="Steps"><a href="step-43.html">← Step 43: The code review</a><span>This is the latest build.</span></nav>'
main = (f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step 44 of 44</p>{pager}{entry}{notes}{pager}</section>')
page = s43[:a] + main + s43[b:]
page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step 44: {html.escape(TITLE)}</title>', page, count=1)
page = re.sub(r'<meta name="description" content="[^"]*">', '<meta name="description" content="Build log step 44: the side panel rebuilt, solid and one section at a time. What was planned, built and measured, with screenshots from the game and field notes.">', page, count=1)
page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', '<footer><span>SETTLEMENT / Step 44: A solid side panel</span>', page, count=1)
open(f'{ROOT}/log/step-44.html', 'w').write(page)

# step 43 links on; every step page counts 44
for f in sorted(os.listdir(f'{ROOT}/log')):
    p = f'{ROOT}/log/{f}'
    s = open(p).read()
    t = s.replace('of 43</p>', 'of 44</p>')
    if f == 'step-43.html':
        t = t.replace('<span>This is the latest build.</span>', '<a href="step-44.html">Step 44: A solid side panel →</a>')
    if t != s:
        open(p, 'w').write(t)

LATEST_IMG = 'shots/161_the_new_panel.jpg'
LATEST_ALT = 'The new side panel: the clock, four gauges and twelve section tiles'
# the build log: latest card and a card at the head of the list
p = f'{ROOT}/buildlog.html'
s = open(p).read()
if 'id="step44"' not in s:
    latest = (f'<a class="latest-card" href="log/step-44.html"><img src="{LATEST_IMG}" alt="{LATEST_ALT}" width="1280" height="720">'
              f'<span><span class="step-no">Step 44 · latest</span><strong>{TITLE}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 44 →</span></span></a>')
    s = re.sub(r'<a class="latest-card".*?</a>(?=<h3>All steps)', lambda m: latest, s, count=1, flags=re.S)
    card = (f'<a class="step-card" id="step44" href="log/step-44.html"><img src="{LATEST_IMG}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 44</span>'
            f'<strong>{TITLE}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a>')
    s = s.replace('<div class="step-grid">', '<div class="step-grid">' + card, 1)
    open(p, 'w').write(s)
# the home page: latest card and the status list
p = f'{ROOT}/index.html'
s = open(p).read()
if 'log/step-44.html' not in s:
    latest = (f'<a class="latest-card" href="log/step-44.html"><img src="{LATEST_IMG}" alt="{LATEST_ALT}" width="1280" height="720">'
              f'<span><span class="step-no">Step 44</span><strong>{TITLE}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 44 →</span></span></a>')
    s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: latest, s, count=1, flags=re.S)
    assert s2 != s
    s = s2
old_next = '<li><span class="badge next">Next</span> More holes as play finds them, then the owner\'s call</li>'
if old_next in s:
    s = s.replace(old_next,
                  '<li><span class="badge done">Done</span> A code review: the 1827 valley plays an hour in 8 ms where it took 68; a solid side panel, one section at a time</li>'
                  '<li><span class="badge next">Next</span> What the first two years are missing (a working year, wood, the first field, chores, births, sickness): <a href="decisions/the-first-two-years.html">the owner\'s pick</a>; more holes as play finds them</li>')
s = s.replace('Where it stands · November 2026', 'Where it stands · December 2026')
open(p, 'w').write(s)
# field notes: a row
p = f'{ROOT}/fieldnotes.html'
s = open(p).read()
if 'log/step-44.html' not in s:
    row = ('<tr><td><a href="log/step-44.html#field-notes">44</a></td><td>A solid side panel</td><td>the journal\'s wording (3); '
           'and outside the checks: renders of every section, a family unfolded, the person card, a request and the panel hidden; the panel timed in the 1827 valley; a year\'s soak with round trips</td></tr>')
    i = s.rindex('</tbody>')
    s = s[:i] + row + s[i:]
    open(p, 'w').write(s)
# the roadmap's status page: what was built that the roadmap didn't list
p = f'{ROOT}/roadmap.html'
s = open(p).read()
if 'step-44' not in s:
    old = "<h3>Built that the roadmap didn't list</h3><p>"
    assert old in s
    i = s.index(old)
    j = s.index('</p>', i)
    s = s[:j] + ' A side panel rebuilt after The Clinician (<a href="log/step-44.html">step 44</a>): solid, twelve sections, one open at a time.' + s[j:]
    open(p, 'w').write(s)
# the next features: the first two years
p = f'{ROOT}/roadmap-next.html'
s = open(p).read()
if 'the-first-two-years' not in s:
    anchor = '<tr><td>0.0.4 extended: more holes</td>'
    i = s.index(anchor)
    j = s.index('</tr>', i) + len('</tr>')
    row = ('<tr><td>The first two years, filled in</td><td>The owner, 1 December: "are there any gaps in the first two years\' game play that we\'ve missed that should be filled?" '
           'Seventeen proposals from a two-year run in which the adults worked under four hours a day and the children played eleven: a working year with no idle hands, wood at its real scale, the first field and potash, '
           'children\'s chores, the work of the house, births, sickness, and subtler things down to letters from back east. '
           '<a href="decisions/the-first-two-years.html">Open questions</a>, for the owner to choose and order.</td><td><span class="badge next">Open</span></td></tr>')
    s = s[:j] + row + s[j:]
    open(p, 'w').write(s)
print('step 44 written')
