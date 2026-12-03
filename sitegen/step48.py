"""Step 48 on the site (3 Dec 2026): hay for 1827 (the owner: "All options.") and the firewood gauge at the winter
burn. One-off: writes log/step-48.html, the build log and home cards, the home page's status list, the field-notes
row, step 47's next link, the step counts, and the roadmap rows. Reads the run's facts from /tmp/hay48.json (written
after looking at the render). Run once, then decisions.py, design.py, design_extra.py, early_game.py,
thinking_forward.py, paginate.py, footer.py and check_site.py. Safe to run again."""
import html, json, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
F = json.load(open('/tmp/hay48.json'))
SHOTS = [('hay_1_placing', '183_laying_down_a_hay_meadow'), ('hay_2_mowing', '184_mowing_the_meadow'),
         ('hay_4_firewood_gauge', '185_firewood_at_the_winter_burn'), ('hay_3_meadow_card', '186_the_meadow_mown_out'),
         ('hay_5_reeds_counter', '187_hay_at_reeds_counter'), ('hay_6_a_familys_meadow', '188_a_familys_meadow'),
         ('hay_7_journal', '189_hay_changing_hands')]
for src, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src}.png'):
        Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

Q1 = ('"All options. Why these folks wouldn\'t be working with hay in the 1820\'s with animals just seems weird. '
      'They aren\'t stupid."')
Q4 = '"Yes always show the winter burn rate so that I don\'t think I have 5 years of firewood."'

T48 = 'Hay for 1827: cows, meadows and a market'
M48 = 'STEP 48 · VERSION 0.0.4 EXTENDED · 3 DECEMBER 2026'
S48 = ("The families of 1827 bring cows and make hay. A family short of hay buys or borrows from one with spare before "
       "it comes to the Hales, Reed buys and sells it, and anyone with cattle can lay down a hay meadow. Firewood is "
       "counted in days at the winter burn.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


def shots_row(a, b):
    return f'<div class="shots">{a}{b}</div>'


e48 = f'''<article class="log-entry" id="step48"><span class="meta">{M48}</span><h3>{T48}</h3>
<p class="why"><strong>How we got here.</strong> One of the open questions the owner answered on 3 December was where the families of 1827 get their hay. Before this step the ten families came with no animals at all, every family short of hay came to the Hales, and Jonas Reed bought hay but never sold it. The owner: {html.escape(Q1, quote=False)} On the firewood gauge, which in summer counted days at the summer burn: {html.escape(Q4, quote=False)}</p>
<p class="planned">Planned: every family that keeps cattle makes hay and deals in it as its neighbors would, before it comes to the Hales; a sown meadow for anyone who wants more hay for the work; and a firewood count that means something in July.</p>
<ul>
<li><strong>The newcomers' cows.</strong> Seven of the ten families of 1827 come with a cow or two: the Whitlocks, Kembles, Dunnings, Lathams and Orcutts one each, the Fosses and Holbrooks two. The Pells (behind a hired yoke), the Merrows and the Tuttles come with none. They make hay for them through the summer as the Whitcombs do; the Lathams and Holbrooks, coming in September, are short their first winter.</li>
<li><strong>Hay between families.</strong> Once a week from mid-September through March, a family short of its winter's hay by more than 8% goes to the nearest family with hay to spare beyond its own winter. That family sells it for coin at Reed's buying price ($8 a ton) or, if the buyer has no coin, lends it against next summer's cutting, to be paid back on 20 September. Then Reed's stack, for coin or on his book. Only then do they come to the Hales, for what's still short.</li>
<li><strong>Reed's hay.</strong> On the first of each month Reed buys up to 40% of what a family has spare beyond 400 kg, as his coin and his stack allow (8 tons, open, weathering like any open stack), and sells at half again what he pays: to the families, and to the Hales at his counter, 200 kg at a time ("Buy hay").</li>
<li><strong>A hay meadow</strong>, under Build: a strip 20 m by 80 m of the creek flat, up to 250 m from the house, cleared of trees, brush and stones, harrowed and sown with hayseed from the barn floor, timothy and clover. 40 hours, and 4 more for each tree on it, felled as the work goes on, the wood to the woodpile; the placing shows how many. Haying there gets half as much again for the work as the wild grass, up to 640 kg a summer; laid down before the haying starts (15 June) it cuts that summer, else the next. The household mows it first, and it's drawn from April to October as standing grass and stubble, row by row as it's mown. Up to six.</li>
<li><strong>The families' meadows.</strong> Those with cows lay one down when they know how, 20 m by 50 m (400 kg a summer): the Whitcombs, Fosses and Holbrooks bring the knowing of it.</li>
<li><strong>Firewood at the winter burn.</strong> The gauge and the Stores count firewood in days at what a winter day burns (the three coldest months' mean temperature, less the stove's saving), all year. The Stores say both: "burns 8.8 lb a day now, 49 lb on a winter day". The warning when the pile is about to run out still goes by today's burn.</li>
</ul>
<p>{F['run_intro']}</p>
{shots_row(fig('183_laying_down_a_hay_meadow', 'Placing a hay meadow: a green strip across the creek flat, with the trees to fell and the hours shown', F['cap183']), fig('184_mowing_the_meadow', 'Two of the Hales mowing the meadow, the mown part pale behind them and the standing grass ahead', F['cap184']))}
{shots_row(fig('185_firewood_at_the_winter_burn', 'The Stores in June: firewood, 65 days, burns 8.8 lb a day now and 49 lb on a winter day', F['cap185']), fig('186_the_meadow_mown_out', 'The mown meadow from above, and its card', F['cap186']))}
{F['more_shots']}
<div class="result"><strong>Measured:</strong> Checks: 878 before, 900 with these 22, all passing. {F['measured']}</div>
<div class="why"><strong>Not done, and known:</strong> the wild grass never runs out. A stint of haying anywhere on the open ground brings the same, however much has been cut, so a household can put up more hay than its land could grow: in the owner's 1826 game the Hales had 14 tons up by 15 September, about 14 acres of mown grass at the 1820s' ton an acre. The owner, 3 December: "my concern about the 'hay mowing' here is that they might be hay-ing at a pace faster than what the grass grows/re-grows at." Grass that grows back each summer, and runs out when it's cut, is the next step; only the sown meadow is counted now. Also: the families don't yet learn a meadow by seeing one, from the Hales or from each other (the next step, on learning). The hay changes hands without anyone hauling it. A meadow doesn't wear out or need manuring, and there's no second cutting apart from the summer's total. Reed's prices don't move with how much hay there is.</div>
</article>'''

n48 = f'''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> hay for 1827 (22, new). 900 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>The 1827 families bring their cows (the Kembles one, the Fosses and Holbrooks two; the Pells and Tuttles none); the Whitcombs know a hay meadow and mean to lay one down.</li>
<li>The Ashbys come on 9 October 1826 with two cows and no hay. Short, they buy 1,700 kg from the Whitcombs, the nearest with spare, for coin, before they come to the Hales, and look again in a week, not every day. With no coin, the Whitcombs lend it, to be paid back from next summer's cutting.</li>
<li>Reed buys 1,050 kg the Whitcombs can spare; with nobody else to spare any, the Ashbys buy it at his stack. The Hales can buy there too: "Buy 200 kg of hay: $2.64", and it's in the barn.</li>
<li>A meadow laid down before the haying starts cuts that summer, after it the next. Haying goes to it first; a stint there brings 225 kg where the wild grass gives 150; it cuts 640 kg in a summer, then it's the wild grass again, and the next summer it has its hay again. A family's smaller meadow does the same, up to 400 kg.</li>
<li>A family lays down its own meadow and doesn't move into it. In July, 1,000 kg of firewood shows 40 days (at the winter burn), not 250. The Pratts, with no cattle, look for no hay.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li>A meadow 40 m by 50 m, as first planned, found almost nowhere to go: the creek flats here are narrow between the water and the bank, the slope is never level, and the open ground near the house is taken. It's a strip 20 m by 80 m now, allowed a fall of 6 m along it and up to 250 m from the house, and the trees on it are felled as it's laid down instead of keeping it off wooded ground.</li>
<li>"Too close to the the Pratts' cabin": a doubled word in the placing message.</li>
<li>The meadow's record said "Built by Abel and Martha" twice: two people finishing the last of a building in the same hour finished it twice. Now the second finds it done. The same could happen to any building.</li>
<li>The meadow's card gave its floor's height above the creek banks and a flood risk; a meadow has no floor. Gone.</li>
<li>The first render's journal had the Whitcombs "finished their cabin and moved in" twice: the second time was their hay meadow. A family's building job went down the house's path unless it was one of four kinds, so the family moved into its meadow. Anything but a house is now finished as what it is; a save from that build is put right on loading, a check covers it, and the long run looks for a family living in anything but a house.</li>
<li>With the stack full (2,500 kg, no rick), Abel spent six hours a day haying for 2 kg of room, all summer. No routine trip now goes for less room than a quarter of what it brings, and the hay warning says the stack is full instead of "raise Hay".</li>
<li>A long run found "No salt left" said twice after a load (the note that it had been said wasn't saved), and the render, answering every request with "decline", laid out the township "by decline" and was asked about irrigation again every day from the end of January 1827: neither offers a "decline". The note is saved now, and only an answer that's offered is taken.</li>
</ul></div></section>'''


def write_step(n, prev_title, title, entry, notes, desc, next_html):
    base = open(f'{ROOT}/log/step-47.html').read()
    a = base.index('<main id="main">') + len('<main id="main">')
    b = base.index('</main>')
    pager = f'<nav class="pager" aria-label="Steps"><a href="step-{n - 1}.html">← Step {n - 1}: {prev_title}</a>{next_html}</nav>'
    main = f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of 48</p>{pager}{entry}{notes}{pager}</section>'
    page = base[:a] + main + base[b:]
    page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step {n}: {html.escape(title)}</title>', page, count=1)
    page = re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{html.escape(desc)}">', page, count=1)
    page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', f'<footer><span>SETTLEMENT / Step {n}: {html.escape(title)}</span>', page, count=1)
    open(f'{ROOT}/log/step-{n}.html', 'w').write(page)


def go():
    write_step(48, 'Paths, lanes and trails you plot', T48, e48, n48,
               "Build log step 48: the families of 1827 bring cows and make hay; hay bought and lent between families, Reed's stack, hay meadows, and firewood counted at the winter burn. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 47</p>', 'of 48</p>')
        if f == 'step-47.html':
            t = t.replace('<span>This is the latest build.</span>', '<a href="step-48.html">Step 48: Hay for 1827: cows, meadows and a market →</a>')
        if t != s:
            open(p, 'w').write(t)
    img = 'shots/186_the_meadow_mown_out.jpg'
    alt = 'The Hales\' hay meadow mown out, a pale strip on the creek flat, and its card'
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step48"' not in s:
        latest = (f'<a class="latest-card" href="log/step-48.html"><img src="{img}" alt="{alt}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 48 · latest</span><strong>{T48}</strong><span class="step-meta">{M48}</span><span class="step-sum">{html.escape(S48, quote=False)}</span><span class="cta-text">Read step 48 →</span></span></a>')
        s = re.sub(r'<a class="latest-card".*?</a>(?=<h3>All steps)', lambda m: latest, s, count=1, flags=re.S)
        c48 = (f'<a class="step-card" id="step48" href="log/step-48.html"><img src="{img}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 48</span>'
               f'<strong>{T48}</strong><span class="step-meta">{M48}</span><span class="step-sum">{html.escape(S48, quote=False)}</span></a>')
        s = s.replace('<div class="step-grid">', '<div class="step-grid">' + c48, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-48.html' not in s:
        latest = (f'<a class="latest-card" href="log/step-48.html"><img src="{img}" alt="{alt}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 48</span><strong>{T48}</strong><span class="step-meta">{M48}</span><span class="step-sum">{html.escape(S48, quote=False)}</span><span class="cta-text">Read step 48 →</span></span></a>')
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: latest, s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> Hay for 1827: the newcomers\' cows, hay bought and lent between families, Reed\'s stack, hay meadows; firewood counted at the winter burn</li>'
               '<li><span class="badge next">Next</span> Families who do what they see and share what they know, and copy the Hales the more they think of them; carrying on as another family when the household dies; '
               'then what the first two years are missing: <a href="decisions/the-first-two-years.html">the owner\'s pick</a></li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-48.html' not in s:
        row = ('<tr><td><a href="log/step-48.html#field-notes">48</a></td><td>Hay for 1827: cows, meadows and a market</td><td>hay for 1827 (21, new); '
               'and outside the checks: a meadow laid down by clicks in a new world and the game played on to the autumn of 1827, and soaks with a player (four years of a new world, a year from the 1827 valley)</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + row + s[i:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-48' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' Hay for 1827 (<a href="log/step-48.html">step 48</a>): the newcomers\' cows, a market in hay between families and at Reed\'s, '
                     'hay meadows, and firewood counted at the winter burn; the owner, 3 December: "All options."') + s[j:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap-next.html'
    s = open(p).read()
    if 'step-48' not in s:
        anchor = '<tr><td>0.0.4 extended: more holes</td>'
        i = s.index(anchor)
        row = ('<tr><td>0.0.4 extended, step 48: hay for 1827</td><td>The owner, 3 December: "All options." Cows for the newcomers; hay bought and lent between families before the Hales are asked; '
               'Reed\'s stack; hay meadows; firewood at the winter burn (<a href="log/step-48.html">step 48</a>). Next: grass that grows back each summer and runs out when it\'s cut.</td><td><span class="badge done">Done</span></td></tr>')
        s = s[:i] + row + s[i:]
        open(p, 'w').write(s)
    print('step 48 written')


if __name__ == '__main__':
    go()
