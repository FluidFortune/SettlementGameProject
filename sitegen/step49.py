"""Step 49 on the site (3 Dec 2026): grass that grows back (the owner: "Are we re-growing grass every year?").
One-off: writes log/step-49.html, the build log and home cards, the home page's status list, the field-notes row,
step 48's next link, the step counts, and the roadmap rows. Reads the run's facts from /tmp/grass49.json (written
after looking at the render). Run once, then decisions.py, design.py, design_extra.py, early_game.py,
thinking_forward.py, paginate.py, footer.py and check_site.py. Safe to run again."""
import html, json, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
F = json.load(open('/tmp/grass49.json'))
SHOTS = [('grass_1_mowing', '190_mowing_the_wild_grass'), ('grass_2_stores', '191_grass_in_reach'),
         ('grass_3_late_summer', '192_late_summer_mown_and_grazed'), ('grass_4_the_cow', '193_bessie_at_pasture'),
         ('grass_5_next_june', '194_the_next_june'), ('grass_6_the_valley_1827', '195_the_valley_in_august_1827')]
for src, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src}.png'):
        Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

Q = ('"Before I get to decisions, my concern about the \'hay mowing\' here is that they might be hay-ing at a pace '
     'faster than what the grass grows/re-grows at. Are we re-growing grass every year?"')

T49 = 'Grass that grows back'
M49 = 'STEP 49 · VERSION 0.0.4 EXTENDED · 3 DECEMBER 2026'
S49 = ("The land grows a summer's grass: the creek flats the most, the hillsides half that, little among the trees. "
       "Haying takes the nearest standing grass and stops when it's cut; the cattle graze the same grass; it's all back the next summer.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e49 = f'''<article class="log-entry" id="step49"><span class="meta">{M49}</span><h3>{T49}</h3>
<p class="why"><strong>How we got here.</strong> The owner, 3 December: {html.escape(Q, quote=False)} No: a stint of haying brought 150 kg wherever it was, however much had been cut, and nothing kept count. In his 1826 game the Hales had 14 tons up by 15 September, about 14 acres of mown grass at the 1820s' ton an acre: nearly all of the first 256 m valley (16 acres), trees and all. Only the sown meadow of <a href="step-48.html">step 48</a> was counted.</p>
<p class="planned">Planned: the land grows a summer's grass, and haying and grazing can take no more than that; what's cut stays cut until the next summer, and the player can see where it's gone.</p>
<ul>
<li><strong>What the ground grows.</strong> The valley in 8 m cells. On the creek flats, below the terrace, a summer grows about a ton of hay an acre (0.25 kg a square metre), the wild meadow hay of the 1820s; on the hillsides about half that. Each standing tree takes about a third of its cell; the creek, buildings, gardens and meadows grow none (a sown meadow is counted on its own, as before). A tree felled opens its cell. The grass comes up from April, is nine-tenths grown by mid-June and full from July to the end of October.</li>
<li><strong>Mowing.</strong> Haying goes to a meadow first, then to the nearest cell with grass standing, on the household's own claim or land nobody holds, within 400 m of the door (a family's within 300 m of theirs), and that they can get to today. A stint mows about 600 square metres around the spot, nearest first: 150 kg on the flats, about 70 on the hillside, less among the trees. Mown ground is drawn as stubble until the fall.</li>
<li><strong>A second crop.</strong> Ground cut by mid-summer grows back up to 30% by September (the rowen), a light second cut.</li>
<li><strong>When it's cut.</strong> With nothing standing in reach, no more haying is planned, for the household or a family, and the journal says so once a summer. The hay warning says the grass is cut, not "raise Hay": more must come from a meadow, a neighbor or Reed.</li>
<li><strong>Grazing.</strong> From 20 April to 5 November the cattle eat as much grass a day as they'd eat in hay, the nearest to the house first, within 250 m (a family's within 200 m). When the near ground is eaten down they range the woods, as frontier cattle did. Grazed ground is drawn as short grass, and the cow's card says where she is. A cow eats about 2.4 tons of grass a summer, so the pasture by the house is the first ground the mowers lose.</li>
<li><strong>The Stores</strong> say how much grass still stands in reach of the house, and how much hay the household has made from it this year.</li>
</ul>
<p>{F['run_intro']}</p>
<div class="shots">{fig('190_mowing_the_wild_grass', 'One of the Hales mowing the wild grass by the creek, the mown ground pale around the house', F['cap190'])}{fig('191_grass_in_reach', 'The Stores: hay, and the grass in reach of the house', F['cap191'])}</div>
<div class="shots">{fig('192_late_summer_mown_and_grazed', 'The homestead from above in late August: mown and grazed ground around it', F['cap192'])}{fig('193_bessie_at_pasture', "Bessie's card: out at pasture near the house", F['cap193'])}</div>
<div class="shots">{fig('194_the_next_june', 'The homestead from above the next June: the grass back, the ground by the house grazed', F['cap194'])}{fig('195_the_valley_in_august_1827', 'The valley from above in August 1827, each farm with its mown and grazed ground', F['cap195'])}</div>
<div class="result"><strong>Measured:</strong> Checks: 900 before, 922 with these 22, all passing. {F['measured']}</div>
<div class="why"><strong>Not done, and known:</strong> every summer grows the same, wet or dry; ground mown or grazed hard grows back in full; the woods feed any number of cattle, so no family's cows go short at grass; there are no fences, so mowing and grazing share the same ground near the house (the open question "Stock that roams, and fences?"). The 400 m around the Hales' door grows about 55 tons a summer in 1825: it's their hands and their stack that limit them, until the valley fills.</div>
</article>'''

n49 = f'''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> grass that grows back (22, new). 922 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>A summer on the creek flat grows 16 kg of hay in a cell, on the hillside 8, where the creek runs through 11; a tree shades its cell (5 kg under one, 8 once it's felled).</li>
<li>In March there's no grass to mow; by July the summer's grass is standing. A day at grass the cow eats 12 kg of it by the house; with only the ground by the door, she finds 24 kg of the 400 there and ranges the woods for the rest.</li>
<li>Haying goes to the nearest standing grass, 12 m from the door; a stint mows it and the cell is cut, drawn as stubble; the next stint goes to grass still standing. A stint on the creek flat brings 114 kg, on the hillside 68. Saved and loaded, the mown ground is still mown.</li>
<li>Cut in July, a cell grows a light second crop by September (2.3 kg of 11). The Hales don't mow on another family's claim.</li>
<li>Within 40 m of the door the grass is all cut after 2 stints; then nobody is sent haying, and the journal says so. The next summer the grass is back.</li>
<li>The Whitcombs mow the nearest standing grass on their own claim; their stint is counted as theirs; with the grass within 30 m of their door cut, they plan no more haying.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
{F['caught']}
</ul></div></section>'''


def write_step(n, prev_title, title, entry, notes, desc, next_html):
    base = open(f'{ROOT}/log/step-48.html').read()
    a = base.index('<main id="main">') + len('<main id="main">')
    b = base.index('</main>')
    pager = f'<nav class="pager" aria-label="Steps"><a href="step-{n - 1}.html">← Step {n - 1}: {prev_title}</a>{next_html}</nav>'
    main = f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of 49</p>{pager}{entry}{notes}{pager}</section>'
    page = base[:a] + main + base[b:]
    page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step {n}: {html.escape(title)}</title>', page, count=1)
    page = re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{html.escape(desc)}">', page, count=1)
    page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', f'<footer><span>SETTLEMENT / Step {n}: {html.escape(title)}</span>', page, count=1)
    open(f'{ROOT}/log/step-{n}.html', 'w').write(page)


def go():
    write_step(49, 'Hay for 1827: cows, meadows and a market', T49, e49, n49,
               "Build log step 49: the land grows a summer's grass, haying and grazing take no more than that, and it's all back the next summer. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 48</p>', 'of 49</p>')
        if f == 'step-48.html':
            t = t.replace('<span>This is the latest build.</span>', '<a href="step-49.html">Step 49: Grass that grows back →</a>')
        if t != s:
            open(p, 'w').write(t)
    img = 'shots/192_late_summer_mown_and_grazed.jpg'
    alt = 'The Hales\' homestead from above in late August 1825, with its mown and grazed ground'
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step49"' not in s:
        latest = (f'<a class="latest-card" href="log/step-49.html"><img src="{img}" alt="{alt}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 49 · latest</span><strong>{T49}</strong><span class="step-meta">{M49}</span><span class="step-sum">{html.escape(S49, quote=False)}</span><span class="cta-text">Read step 49 →</span></span></a>')
        s = re.sub(r'<a class="latest-card".*?</a>(?=<h3>All steps)', lambda m: latest, s, count=1, flags=re.S)
        c49 = (f'<a class="step-card" id="step49" href="log/step-49.html"><img src="{img}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 49</span>'
               f'<strong>{T49}</strong><span class="step-meta">{M49}</span><span class="step-sum">{html.escape(S49, quote=False)}</span></a>')
        s = s.replace('<div class="step-grid">', '<div class="step-grid">' + c49, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-49.html' not in s:
        latest = (f'<a class="latest-card" href="log/step-49.html"><img src="{img}" alt="{alt}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 49</span><strong>{T49}</strong><span class="step-meta">{M49}</span><span class="step-sum">{html.escape(S49, quote=False)}</span><span class="cta-text">Read step 49 →</span></span></a>')
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: latest, s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        nxt = '<li><span class="badge next">Next</span>'
        assert nxt in s
        s = s.replace(nxt, '<li><span class="badge done">Done</span> Grass that grows back: haying and grazing no more than the land grows each summer</li>' + nxt, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-49.html' not in s:
        row = ('<tr><td><a href="log/step-49.html#field-notes">49</a></td><td>Grass that grows back</td><td>grass that grows back (22, new); '
               'and outside the checks: a new world played from June 1825 to August 1827, and soaks with a player (four years of a new world, a year from the 1827 valley)</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + row + s[i:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-49' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' Grass that grows back (<a href="log/step-49.html">step 49</a>): the owner, 3 December, "Are we re-growing grass every year?"') + s[j:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap-next.html'
    s = open(p).read()
    if 'step-49' not in s:
        a = '<tr><td>0.0.4 extended, step 48: hay for 1827</td>'
        b = 'Next: grass that grows back each summer and runs out when it\'s cut.</td>'
        assert a in s and b in s
        s = s.replace(a, '<tr><td>0.0.4 extended, steps 48–49: hay for 1827, and the grass</td>', 1)
        s = s.replace(b, 'Then the grass itself: mown and grazed no more than a summer grows, and back the next (<a href="log/step-49.html">step 49</a>).</td>', 1)
        open(p, 'w').write(s)
    print('step 49 written')


if __name__ == '__main__':
    go()
