"""Step 43 on the site: the code review (1 Dec 2026). One-off: writes log/step-43.html, the build log and home
cards, the field-notes row, the links from step 42, and the step counts. Run once, then decisions.py,
design_extra.py, paginate.py and footer.py. Safe to run again (it rewrites the same things)."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
for n in ['156_a_school_morning', '157_the_schoolroom_at_ten', '158_after_school_at_two', '159_the_valley_november_1827']:
    Image.open(f'{SHOTS_IN}/{n}.png').convert('RGB').save(f'{ROOT}/shots/{n}.jpg', quality=85)

TITLE = 'The code review: a quicker valley, a heifer, and children in school'
META = 'STEP 43 · VERSION 0.0.4 EXTENDED · 1 DECEMBER 2026'
SUM = 'Every script checked: an hour of the 1827 valley plays in 8 ms where it took 68; a heifer gives no milk before her first calf; the children are in the schoolroom.'


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


entry = f'''<article class="log-entry" id="step43"><span class="meta">{META}</span><h3>{TITLE}</h3>
<p class="why"><strong>How we got here.</strong> The owner, 1 December: "review and improve all game code."</p>
<p class="planned">Planned: check every script, fix what is slow, wrong or left over, and keep every check passing. No new features.</p>
<ul>
<li><strong>A long unattended run.</strong> A new tool, <code>tools/soak.gd</code>, plays the game for years with nobody at it. It answers every request with one of its options, picked by a seeded random number, so different seeds take the valley different ways. Every midnight it checks what must always hold (no store below nothing, food lots that add up, no two buildings with one name, no debt of less than nothing). It can time each part of the hour, and it can save the game, load the save into a second simulation and play the two side by side for three days.</li>
<li><strong>Slow.</strong> With sixteen households, in October 1827, an hour of game time took 68 ms and some mornings stopped for two seconds. Three causes. The side panel was rewritten after every hour the simulation played (24 ms each time), even at the speeds where it plays several hours between two drawn frames. Every search for the nearest tree or rock asked three things of every tree in the valley (is it felled, is it on someone's land, can we get to it) before it looked at how far away it was. And every neighbor's errand that ended redrew every building. Now the panel and the scene are brought up to date once a frame; searches look at distance first; "can we reach the far side of the creek today" is asked once, not once a tree.</li>
<li><strong>A heifer in milk.</strong> Clark Beddows sells the Hales a two-year-old heifer "to bring into milk when she calves" (step 42). She gave milk like a cow from the day she came, until the game was saved and loaded. Then she was dry, with a calving date of March 1824, a year before she was born. Now a heifer gives no milk until her first calf, before a save and after it, and a save that already holds the mistake is put right when it loads.</li>
<li><strong>Children in the schoolroom.</strong> The check for "is this child at school this hour" was written at step 39 and nothing ever called it. Children were counted as attending while a planned job had them somewhere else, and Thomas's card said "Playing near the house". Now, from nine to one in the winter term, the children and Mrs. Ashby are in the schoolroom, their cards say so, and their other work starts at one.</li>
<li><strong>Smaller things.</strong> Pigs' weights were rounded to a tenth after a day's gain of 0.35 kg, a midpoint every day, so a pig gained 0.3 or 0.4 by the last bit of a number: to a hundredth now. Loading a game put Clark Beddows on the list of late arrivals. Worn ground was more than half of every save (555 of 955 KB): wear is kept to a thousandth. A land deal of a kind that doesn't exist is refused, not guessed at.</li>
<li><strong>Left over, removed.</strong> An <code>if true:</code> round the field code, three functions nothing called, and creek constants in the scene from before the terrain moved into data.</li>
</ul>
<p>The shots are from the valley the town run saved on 15 October 1827 (steps 41 and 42), loaded with this build and played on to a school morning, 6 November.</p>
<div class="shots">{fig('156_a_school_morning', "Thomas Hale's card at ten on a school morning: At school, with Mrs. Ashby", "6 November 1827, ten o'clock: Thomas's card says where he is. In the list on the right, Samuel and Lydia Pratt are at school too.")}{fig('159_the_valley_november_1827', 'The valley from above in November 1827, with the neighbors panel open', 'The valley that afternoon: sixteen households. This is the game that took 68 ms an hour.')}</div>
<div class="shots">{fig('157_the_schoolroom_at_ten', 'The schoolroom on the Hales\' barn at ten: nobody outside but Abel', 'Ten o\'clock: the schoolroom on the barn. Twenty children and Mrs. Ashby are inside; Abel is in the yard by the hens.')}{fig('158_after_school_at_two', 'The same place at two: Ruth is outside', 'Two o\'clock: school is out, and Ruth is in the yard.')}</div>
<div class="result"><strong>Measured:</strong> Checks: 790 before, 815 now, all passing; the whole run takes 46 seconds where it took 82. The 1827 valley, sixteen households, October to January: 68 ms for an hour of game time before, 8 ms now; the slowest hour 2.3 s before, 0.15 s now. A new game's first year: 25 ms an hour before, 0.7 ms now. The panel's own rewrite: 24 ms before, 14 ms now, and once a frame instead of once an hour. The neighbors' morning plans: 95 ms before, 7 ms now. Two games played from the same seeds before and after the speed-ups (1824 to 1825, and 1826 to 1827) ended the same in every part of the save. Soak, with the fixes in: four runs, seven game years, seeds 7, 5, 3 and 11, twenty-eight saves loaded and played beside the original: no problems.</div>
<div class="why"><strong>Not done, and known:</strong> Not every line was read. The tools went over every script; the parts read line by line are the ones they pointed at (work and site searches, paths, the animals' day and the save; the neighbors' planner and deliveries; the school; request routing; the panel and the scene). The visitors, roads, traffic, property, money, trader, township and drover scripts were not read line by line; they came through the soak with no problems. The simulation still takes the house door's position from the scene, so a simulation with no scene walks nowhere. A loaded game can differ from the one it was saved from by a rounding (a load of firewood 51.7 kg, not 51.8), because a save is text. The answers to "short of food", "short of firewood" and "short of hay" are the same code three times. The autosave each dawn takes about 40 ms with sixteen households.</div>
</article>'''
notes = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the quicker ways of asking give the old answers (16: a point inside a claim, 4,000 cases at any rotation; stumps; reaching a place, the nearest tree and the nearest rock with the creek wadeable, in flood, and in flood with a footbridge; the neighbors' nearest tree; which path cells are drawn; a land deal that doesn't exist); the school morning (4, within step 39's); the heifer (5, within step 42's). 815 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>A point is inside a claim by plain arithmetic exactly when the old way says so, for 4,000 claims and points.</li>
<li>With every fourth tree felled and every third rock worked out, the nearest tree and rock the Hales may use are the ones the slow search finds, whatever the creek is doing.</li>
<li>At eleven on 6 November 1827 Thomas and Daniel Ashby are in the schoolroom and Mrs. Ashby is keeping school; by three they aren't.</li>
<li>The heifer gives no milk, before a save and after it; nobody says she has "gone dry"; a save with the 1824 calving date is mended; Bessie's own date is left alone.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li>All 790 checks passed with every one of these in the game. The checks for Clark's heifer asked whether she was bought, not what she gave. The checks for the school counted days attended, not where the children were.</li>
<li>The slowness never showed in the checks: their valleys are small and have no panel. It showed in the first soak run from the saved 1827 game, with a stopwatch on each part of the hour.</li>
<li>The heifer, the pigs' weights and Clark on the arrivals list all came from one test the checks didn't have: load a save into a second game and play both. The first time, the two games had drifted apart in three days.</li>
<li>That test also found something that is not a fault to fix here: numbers written to a save as text can come back different in the last digit. The soak allows for that and reports anything larger.</li>
<li>Rendering the school morning showed the children's cards and the empty yard; the checks only see the records.</li>
</ul></div></section>'''

s42 = open(f'{ROOT}/log/step-42.html').read()
a = s42.index('<main id="main">') + len('<main id="main">')
b = s42.index('</main>')
pager = '<nav class="pager" aria-label="Steps"><a href="step-42.html">← Step 42: The schoolroom on the barn</a><span>This is the latest build.</span></nav>'
main = (f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step 43 of 43</p>{pager}{entry}{notes}{pager}</section>')
page = s42[:a] + main + s42[b:]
page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step 43: {html.escape(TITLE)}</title>', page, count=1)
page = re.sub(r'<meta name="description" content="[^"]*">', '<meta name="description" content="Build log step 43: the code review. What was planned, built and measured, with screenshots from the game and field notes.">', page, count=1)
page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', '<footer><span>SETTLEMENT / Step 43: The code review</span>', page, count=1)
open(f'{ROOT}/log/step-43.html', 'w').write(page)

# step 42 links on; every step page counts 43
for f in sorted(os.listdir(f'{ROOT}/log')):
    p = f'{ROOT}/log/{f}'
    s = open(p).read()
    t = s.replace('of 42</p>', 'of 43</p>')
    if f == 'step-42.html':
        t = t.replace('<span>This is the latest build.</span>', '<a href="step-43.html">Step 43: The code review →</a>')
    if t != s:
        open(p, 'w').write(t)

# the build log: latest card and a card at the head of the list
p = f'{ROOT}/buildlog.html'
s = open(p).read()
if 'id="step43"' not in s:
    latest = (f'<a class="latest-card" href="log/step-43.html"><img src="shots/156_a_school_morning.jpg" alt="Thomas Hale\'s card on a school morning" width="1280" height="720">'
              f'<span><span class="step-no">Step 43 · latest</span><strong>{TITLE}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 43 →</span></span></a>')
    s = re.sub(r'<a class="latest-card".*?</a>(?=<h3>All steps)', lambda m: latest, s, count=1, flags=re.S)
    card = (f'<a class="step-card" id="step43" href="log/step-43.html"><img src="shots/156_a_school_morning.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 43</span>'
            f'<strong>{TITLE}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a>')
    s = s.replace('<div class="step-grid">', '<div class="step-grid">' + card, 1)
    open(p, 'w').write(s)
# the home page's latest card
p = f'{ROOT}/index.html'
s = open(p).read()
if 'log/step-43.html' not in s:
    latest = (f'<a class="latest-card" href="log/step-43.html"><img src="shots/156_a_school_morning.jpg" alt="Thomas Hale\'s card on a school morning" width="1280" height="720">'
              f'<span><span class="step-no">Step 43</span><strong>{TITLE}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 43 →</span></span></a>')
    s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: latest, s, count=1, flags=re.S)
    assert s2 != s
    open(p, 'w').write(s2)
# field notes: a row
p = f'{ROOT}/fieldnotes.html'
s = open(p).read()
if 'log/step-43.html' not in s:
    row = ('<tr><td><a href="log/step-43.html#field-notes">43</a></td><td>The code review</td><td>the quicker searches give the old answers (16); a school morning (4, within step 39\'s); the heifer (5, within step 42\'s); '
           'and outside the checks: four soak runs, seven game years, 28 saves loaded and played beside the original</td></tr>')
    i = s.rindex('</tbody>')
    s = s[:i] + row + s[i:]
    open(p, 'w').write(s)
# the roadmap's status page: what was built that the roadmap didn't list
p = f'{ROOT}/roadmap.html'
s = open(p).read()
if 'step-43' not in s:
    old = "<h3>Built that the roadmap didn't list</h3><p>"
    assert old in s
    i = s.index(old)
    j = s.index('</p>', i)
    s = s[:j] + ' A code review (<a href="log/step-43.html">step 43</a>): a tool that plays the game unattended for years and checks it, an hour of the 1827 valley in 8 ms where it took 68, and the faults the review found put right.' + s[j:]
    open(p, 'w').write(s)
print('step 43 written')
