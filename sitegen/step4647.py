"""Steps 46 and 47 on the site (2 Dec 2026): lending the neighbors a hand with what they're building, and paths,
lanes and trails the player plots (the owner's two ideas of 2 December: "this is, after all, a city/world/settlement
building sim"). One-off: writes log/step-46.html and log/step-47.html, the build log and home cards, the home page's
status list, the field-notes rows, the links from step 45, the step counts, and the roadmap rows. Run once, then
decisions.py, design.py, design_extra.py, early_game.py, thinking_forward.py, paginate.py, footer.py and
check_site.py. Safe to run again."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('lend_1_the_card', '172_lend_a_hand_card'), ('lend_3_at_work', '173_martha_at_the_pratts_tree'),
         ('lend_4_after', '174_the_pratts_cabin_after'), ('lend_5_the_reckoning', '175_they_owe_you_16_hours'),
         ('lend_6_worked_back', '176_ezra_works_it_back'),
         ('paths_1_plotting', '177_plotting_a_lane'), ('paths_2_staked', '178_the_lane_staked'),
         ('paths_4_cutting', '179_cutting_the_lane'), ('paths_5_the_lane', '180_the_lane_and_its_record'),
         ('paths_6_stone_walk', '181_the_stone_walk'), ('paths_8_out_along_them', '182_out_along_the_trail')]
for src, dst in SHOTS:
    Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

QUOTE = ('"Okay. Two ideas. Because as much as I love the building of the story and the plotting of primitive items, this '
         'is, after all, a city/world/settlement building sim. Right now rudimentary coin amounts are available but labor and '
         'barter are the trade economy for the most part as well as how a family sustains. We should make it so that when '
         'neighbors are doing projects we can volunteer to help them with their work by clicking on what they are building. '
         'Then there is the paths. We see paths being worn as they\'re walked. We should be able to create paths too. '
         'Driveways of sorts up to the houses. Stone-lined walkways and trails. Walking paths into the wilderness. We should '
         'also be able to cut additional wagon trails and plot them."')

T46 = 'Lending the neighbors a hand'
M46 = 'STEP 46 · VERSION 0.0.4 EXTENDED · 2 DECEMBER 2026'
S46 = ("Click a neighbor's building while it's going up and lend a hand: a morning, a day or two days. The Hales fell, "
       "gather stone and build where the work is, and the family works the hours back, or takes them as a gift.")
T47 = 'Paths, lanes and trails you plot'
M47 = 'STEP 47 · VERSION 0.0.4 EXTENDED · 2 DECEMBER 2026'
S47 = ("Plot a woods trail, a footpath, a stone walk, a lane or a wagon trail point by point on the ground. The household "
       "cuts it after the day's needs, people walk it when it's quicker, and each keeps a record of what it joins and who cut it.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e46 = f'''<article class="log-entry" id="step46"><span class="meta">{M46}</span><h3>{T46}</h3>
<p class="why"><strong>How we got here.</strong> The owner, 2 December: {html.escape(QUOTE, quote=False)} Two steps: this one, the help; <a href="step-47.html">step 47</a>, the paths.</p>
<p class="planned">Planned: click what a neighbor is building and offer the family's work, with the work done where the building needs it and paid back the way frontier families paid labor, in labor.</p>
<ul>
<li><strong>Lend a hand.</strong> A neighbor's building going up (a cabin, a woodshed, a root cellar, a rain barrel, Reed's store) opens a card with Lend a hand at the top: a morning (4 hours), a day (8) or two days (16), and a box for "As a gift". The card says what's on the way, what the family owes the Hales already, and who's worked on it so far.</li>
<li><strong>Where the work goes.</strong> To what the building is waiting on, at the family's own rates: logs felled on their claim while it waits on timber (a log an hour, a tree for every six, never one they've picked out for themselves), then stone at the quarrying rate, then the building; a stint runs on from one to the next. The Hale works where the work is: at the tree that comes down next, at a rock, at the stakes. On a cabin's upper walls a Hale is the second pair of hands, so neither is slowed.</li>
<li><strong>Who goes.</strong> Whoever's free and best at the work, in stints of four hours, once the household's own water, food and animals are seen to, like any work owed to neighbors. The Work list says "Lending the Pratts a hand with their cabin".</li>
<li><strong>Change work.</strong> Hours the Hales already owe that family are paid off first. The rest the family owes back, one running account, due in 120 days, and they work it off for the Hales once their own cabin is up, as they do any hours they owe. They think the better of the Hales for it. As a gift, nothing is owed and the thanks are warmer. The ledger and the person's history keep each stint.</li>
</ul>
<p>From a new world, the player's usual first moves; on 28 April 1825, two days after the Pratts came, the player clicks their cabin and lends two days.</p>
<div class="shots">{fig('172_lend_a_hand_card', "The Pratts' cabin card on 28 April 1825, with Lend a hand at the top", "28 April 1825, 9 in the morning: the Pratts' cabin, staked two days before, has 12 of its 60 logs. Its card opens with Lend a hand.")}{fig('173_martha_at_the_pratts_tree', 'Martha Hale at a tree on the Pratts\' claim, their wagon and logs behind', "Two days lent: by 11 Martha is at the tree that comes down next for it, on the Pratts' claim.")}</div>
<div class="shots">{fig('175_they_owe_you_16_hours', 'The Pratts in the Neighbors section: they owe the Hales 16 hours of work', 'The evening of the 29th: "They owe you 16 hours of work (by 26 August 1825)", and each stint in their dealings.')}{fig('176_ezra_works_it_back', 'Ezra Pratt at the Hales\' cabin, working for the Hales: cutting firewood', "8 June, the day after the Pratts moved into their cabin: Ezra is at the Hales', working the hours back.")}</div>
<div class="result"><strong>Measured:</strong> Checks: 839 before, 852 with these 13, all passing (878 with step 47's). In the run: Abel and Martha each did two four-hour stints on the 28th and 29th, 16 logs and two trees down; by six on the 29th the cabin had 40 of its 60 logs, with Ezra, Hannah, Abel Hale and Martha Hale its builders so far. The Pratts owed the Hales 16 hours, due 26 August, and thought the Hales neutral (+4) for it. They raised their cabin on 23 May, moved in on 7 June, and on 8 June Ezra was at the Hales' cutting firewood. Soaks with a player who lends a hand and plots a way now and then: three years of a new world (16 hands lent), no problems; a year from the 1827 valley, no problems; and a year from the 1827 valley as before, no problems.</div>
<div class="why"><strong>Not done, and known:</strong> a hand with a neighbor's haying, garden or the trail; neighbors asking for one. The schoolhouse has no Lend a hand: every family gives its share there already, set when it's agreed. How fast a family pays its hours back depends on when its cabin is up.</div>
</article>'''

n46 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> lending a hand (13, new). 852 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>A neighbor's building under way can be helped with; a day lent is two stints of four hours, and while the building waits on logs each goes to a tree on the family's claim.</li>
<li>The hours go to felling for it, then building, running on from one to the other: 6 logs and 2 hours of building from a day.</li>
<li>A tree on their claim comes down for it; the family thinks the better of the Hales; they owe the Hales the 8 hours.</li>
<li>A second day, as a gift: the root cellar is finished with the Hales among its builders, nothing more is owed, and the thanks are warmer. Once it's built there's nothing to help with.</li>
<li>With their cabin up, the family plans to work the hours back.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li>In the first render the Hale stood at the log pile by the stakes while the trees came down elsewhere. The work spot now follows the work: the tree coming down next, a rock, the stakes.</li>
<li>The builders' list named only the Hales: the family's own felling and stone gathering didn't count. They do now.</li>
<li>The journal read "felling for it (4 logs), on the Pratts' cabin". Now: "Abel lent the Pratts a hand: 4 logs felled for the Pratts' cabin".</li>
<li>The first check found a day's last two hours lost: a stint that finished the logs didn't go on to the building. The hours run on now.</li>
<li>Two days lent filled the Work list, and nothing else could be asked for. Work lent or owed to others no longer counts against it.</li>
</ul></div></section>'''

e47 = f'''<article class="log-entry" id="step47"><span class="meta">{M47}</span><h3>{T47}</h3>
<p class="why"><strong>How we got here.</strong> The owner's second idea of 2 December (the whole of it is on <a href="step-46.html">step 46</a>): "We see paths being worn as they're walked. We should be able to create paths too. Driveways of sorts up to the houses. Stone-lined walkways and trails. Walking paths into the wilderness. We should also be able to cut additional wagon trails and plot them."</p>
<p class="planned">Planned: the player plots a way on the ground, point by point; the household cuts it; people use it; and, as the owner's Thinking Forward study asks, each way is a record of its line, what it joins and who cut it, so a later generation can tell why it runs where it does.</p>
<ul>
<li><strong>Five kinds</strong>, under Build: a woods trail (blazes and the brush cut back; 0.03 hours a metre; it winds round the trees), a footpath (sod, roots and stones out; 0.08 h/m), a stone walk (edged and laid, 0.3 h/m and 40 kg of stone a metre from the heap), a lane (cart-width, the trees in its line felled and the stumps grubbed out; 0.2 h/m and 4 hours a tree) and a wagon trail (as the valley trail was cut, 0.3 h/m and 4 hours a tree). Each felled tree gives 120 kg of firewood.</li>
<li><strong>Plotting.</strong> Choose one, then click its line on the ground point by point. The line follows the mouse, green where it can go and red with the reason where it can't, with its length and the work it takes. Click the last point again, press Enter or use Finish; Backspace or "Take back a point" undoes one; right-drag still turns the camera.</li>
<li><strong>Where they can go.</strong> Not across the creek (to the water or a footbridge, then on from the far side), not through a building, and no steeper than the kind manages, taken over 12 m: a farm lane about 1 in 6, a wagon road 1 in 8, a short pitch a little more; people on foot much steeper. Lanes and wagon trails fell trees, so they keep off another family's land. The terrain decides: the bank below the valley trail falls 1 in 3 to the Hales' house, so a lane down to it slants.</li>
<li><strong>The work.</strong> After the day's needs, the building projects and the valley trail, a couple of four-hour jobs at a time, from the first point to the last; the trees in a stretch come down as it's cut. A stone walk waits for stone in the heap, and someone quarries more. Projects lists each way with Show and Stop here (what's cut stays).</li>
<li><strong>A record.</strong> Each is named for what it joins ("The footpath from the house to the creek", "The lane from the valley trail up to the house") and keeps its line, the trees felled, who cut it and when, and its history. Click one to see it.</li>
<li><strong>Walking them.</strong> A trip goes onto a way, along it and off it when that beats straight across, and you see people walk it. A footpath goes at 4 km/h; a lane, wagon trail or stone walk 4.5; grass 3. On a day of rain and the day after, the ground is mud and everyone goes a fifth slower, except on a stone walk.</li>
</ul>
<p>From the 1827 valley (15 October 1827): the player plots five ways by the Build buttons and clicks on the ground, and the household cuts them.</p>
<div class="shots">{fig('177_plotting_a_lane', 'Plotting a lane from the valley trail to the house: a green line with one bend, and the Finish buttons', 'Plotting the lane: down from the valley trail with one bend, about 19 hours. Straight down was too steep.')}{fig('178_the_lane_staked', 'The lane staked out: stakes and a chalked line across the grass', 'Staked: stakes every 5 m and a chalked line between them, until it\'s cut.')}</div>
<div class="shots">{fig('179_cutting_the_lane', 'Abel Hale cutting the lane near the house, his card open', '16 October: Abel "Cutting a lane: felling, stumps out, holes filled".')}{fig('180_the_lane_and_its_record', "The finished lane down the slope to the house, and its card", "The lane, cut by Abel and Martha on the 16th, and its record: what it joins, who cut it, its pace.")}</div>
<div class="shots">{fig('181_the_stone_walk', 'The stone walk from the house to the garden, edged with stones', 'The stone walk from the house to the garden: 340 kg of stone from the heap.')}{fig('182_out_along_the_trail', 'A figure walking along a made path in the morning', 'WALKCAP')}</div>
<div class="result"><strong>Measured:</strong> Checks: 852 before, 878 with these 26, all passing. In the run: the lane from the valley trail up to the house (91 m, 19 hours), the stone walk from the house to the garden (8.6 m, 340 kg of stone), the footpath from the house to the creek (46 m, 4 hours), the trail from the house into the woods (159 m, 5 hours) and a wagon trail from the valley trail into the woods (46 m, two trees, 22 hours), all plotted by clicks on the ground. CUTLINE In the checks, a trip to the far end of a lane, round its corner, took 1.1 minutes there and back against 1.7 across the grass. Soaks with a player who plots a way now and then: three years of a new world (41 ways, all cut but the last), no problems; a year from the 1827 valley, no problems.</div>
<div class="why"><strong>Not done, and known:</strong> made ways don't grow over or need mending yet; travellers and carts keep to the valley trail; a trip uses one way at most, not a network of them; neighbors don't make their own. A plotted way can't be redrawn, only stopped.</div>
</article>'''

n47 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> paths, lanes and trails (26, new). 878 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>One point isn't a path; a path can't be plotted across the creek; a lane can't be cut across the Pratts' land.</li>
<li>A footpath from the door to the water is named "The footpath from the house to the creek", costs about an hour for every 12 m and goes round the trees; staked, it shows stakes and a chalked line; the household cuts it around the day's needs, and it's drawn as a footpath.</li>
<li>A lane through the trees counts them in its hours, fells them as it's cut, and puts their wood on the woodpile; a trip to its far end goes by it and is quicker.</li>
<li>A stone walk takes its stone from the heap: with none, someone quarries first; it has edging stones along both sides and stays dry on a rainy day.</li>
<li>Called off before it's begun, a way is gone; stopped halfway, it stays as far as it's cut. Ways are saved and loaded.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li>Plotting a lane straight down to the Hales' house was "too steep": the bank below the valley trail falls 1 in 3. The first rule looked only at 4 m, so bumps in the ground tripped it too. Now a kind is held to its grade over 12 m, with a steeper short pitch allowed, and a farm lane to 1 in 6 (a wagon road 1 in 8). The lane slants.</li>
<li>"The stone walk from the house to Garden plot"; and a footpath to the water by the house was named "to the house". Now: the garden; and at the water's edge it's the creek.</li>
<li>A 5-hour trail got 7.7 hours of work: a job under way was counted by what was left of it, so another was queued. A job under way counts in full now.</li>
<li>The Projects tile said "none" with five ways staked; staked ways couldn't be seen from above (now the chalked line); on the slope the lane was a staircase of flat patches (now they lie on the slope); the Finish buttons covered the last line of the hint; and the first shot of someone walking a path was taken before dawn.</li>
</ul></div></section>'''


def write_step(n, prev_title, title, entry, notes, desc, prev_link, next_html):
    base = open(f'{ROOT}/log/step-45.html').read()
    a = base.index('<main id="main">') + len('<main id="main">')
    b = base.index('</main>')
    pager = f'<nav class="pager" aria-label="Steps"><a href="step-{n - 1}.html">← Step {n - 1}: {prev_title}</a>{next_html}</nav>'
    main = f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of 47</p>{pager}{entry}{notes}{pager}</section>'
    page = base[:a] + main + base[b:]
    page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step {n}: {html.escape(title)}</title>', page, count=1)
    page = re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{html.escape(desc)}">', page, count=1)
    page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', f'<footer><span>SETTLEMENT / Step {n}: {html.escape(title)}</span>', page, count=1)
    open(f'{ROOT}/log/step-{n}.html', 'w').write(page)


def go():
    walkcap = open('/tmp/walkcap.txt').read().strip()
    cutline = open('/tmp/cutline.txt').read().strip()
    e = e47.replace('WALKCAP', walkcap).replace('CUTLINE', cutline)
    write_step(46, 'When the food and water run short', T46, e46, n46,
               "Build log step 46: click a neighbor's building while it's going up and lend a hand; the family works the hours back. Planned, built and measured, with screenshots from the game and field notes.",
               None, '<a href="step-47.html">Step 47: Paths, lanes and trails you plot →</a>')
    write_step(47, 'Lending the neighbors a hand', T47, e, n47,
               "Build log step 47: woods trails, footpaths, stone walks, lanes and wagon trails the player plots, cut by the household and walked by everyone. Planned, built and measured, with screenshots from the game and field notes.",
               None, '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 45</p>', 'of 47</p>')
        if f == 'step-45.html':
            t = t.replace('<span>This is the latest build.</span>', '<a href="step-46.html">Step 46: Lending the neighbors a hand →</a>')
        if t != s:
            open(p, 'w').write(t)
    img47 = 'shots/180_the_lane_and_its_record.jpg'
    alt47 = 'The finished lane down the slope to the Hales\' house, and its card'
    img46 = 'shots/172_lend_a_hand_card.jpg'
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step47"' not in s:
        latest = (f'<a class="latest-card" href="log/step-47.html"><img src="{img47}" alt="{alt47}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 47 · latest</span><strong>{T47}</strong><span class="step-meta">{M47}</span><span class="step-sum">{html.escape(S47, quote=False)}</span><span class="cta-text">Read step 47 →</span></span></a>')
        s = re.sub(r'<a class="latest-card".*?</a>(?=<h3>All steps)', lambda m: latest, s, count=1, flags=re.S)
        c46 = (f'<a class="step-card" id="step46" href="log/step-46.html"><img src="{img46}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 46</span>'
               f'<strong>{T46}</strong><span class="step-meta">{M46}</span><span class="step-sum">{html.escape(S46, quote=False)}</span></a>')
        c47 = (f'<a class="step-card" id="step47" href="log/step-47.html"><img src="{img47}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 47</span>'
               f'<strong>{T47}</strong><span class="step-meta">{M47}</span><span class="step-sum">{html.escape(S47, quote=False)}</span></a>')
        s = s.replace('<div class="step-grid">', '<div class="step-grid">' + c47 + c46, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-47.html' not in s:
        latest = (f'<a class="latest-card" href="log/step-47.html"><img src="{img47}" alt="{alt47}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 47</span><strong>{T47}</strong><span class="step-meta">{M47}</span><span class="step-sum">{html.escape(S47, quote=False)}</span><span class="cta-text">Read step 47 →</span></span></a>')
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: latest, s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        nxt = '<li><span class="badge next">Next</span> What the first two years are missing'
        assert nxt in s
        s = s.replace(nxt, '<li><span class="badge done">Done</span> Building the settlement: lending the neighbors a hand with what they\'re building; paths, lanes and trails you plot</li>' + nxt, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-46.html' not in s:
        rows = ('<tr><td><a href="log/step-46.html#field-notes">46</a></td><td>Lending the neighbors a hand</td><td>lending a hand (13, new); '
                'and outside the checks: a new world played to the Pratts\' first cabin with two days lent, and soaks with a player who lends a hand now and then (a year from the 1827 valley, three years of a new world)</td></tr>'
                '<tr><td><a href="log/step-47.html#field-notes">47</a></td><td>Paths, lanes and trails you plot</td><td>paths, lanes and trails (26, new); '
                'and outside the checks: five ways plotted by clicks on the ground in the 1827 valley and cut by the household, and the same soaks with a player who plots a way now and then</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + rows + s[i:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-47' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' Lending the neighbors a hand with what they\'re building (<a href="log/step-46.html">step 46</a>), and paths, lanes and trails the player plots '
                     '(<a href="log/step-47.html">step 47</a>): the owner, 2 December, "this is, after all, a city/world/settlement building sim."') + s[j:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap-next.html'
    s = open(p).read()
    if 'step-47' not in s:
        anchor = '<tr><td>0.0.4 extended: more holes</td>'
        i = s.index(anchor)
        row = ('<tr><td>0.0.4 extended, steps 46–47: building the settlement</td><td>The owner, 2 December: "this is, after all, a city/world/settlement building sim." '
               'Click what a neighbor is building and lend a hand, paid back in hours (<a href="log/step-46.html">step 46</a>); plot woods trails, footpaths, stone walks, lanes up to the houses and wagon trails, '
               'cut by the household and walked by everyone (<a href="log/step-47.html">step 47</a>). Next from them: ways that grow over and need mending, travellers keeping to them, neighbors making their own.</td><td><span class="badge done">Done</span></td></tr>')
        s = s[:i] + row + s[i:]
        open(p, 'w').write(s)
    print('steps 46 and 47 written')


if __name__ == '__main__':
    go()
