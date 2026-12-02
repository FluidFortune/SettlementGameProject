"""Step 45 on the site: a family that acts when the food and water run short (2 Dec 2026), after the Hales died of
thirst in the owner's winter of 1825-26. One-off: writes log/step-45.html, the build log and home cards, the home
page's status list, the field-notes row, the links from step 44, the step counts, and the roadmap rows. Run once, then
decisions.py, design.py, design_extra.py, paginate.py, footer.py and check_site.py. Safe to run again."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('winter_1_his_journal', '166_his_winter_journal'), ('winter_1b_his_household', '167_his_household'),
         ('winter_2_stores', '168_the_stores_after'), ('winter_3_journal', '169_the_journal_after'),
         ('winter_4_animals', '170_the_animals_after'), ('winter_5_work', '171_the_work_after')]
for src, dst in SHOTS:
    Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

TITLE = 'A family that acts when the food and water run short'
META = 'STEP 45 · VERSION 0.0.4 EXTENDED · 2 DECEMBER 2026'
SUM = ("In the owner's winter of 1825–26 ten pigs ate the Hales' food, and the family died of thirst with foraging waiting. "
       "Now a store about to run out comes first, the pigs are butchered, they hunt in winter, and the neighbors look in.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


entry = f'''<article class="log-entry" id="step45"><span class="meta">{META}</span><h3>{TITLE}</h3>
<p class="why"><strong>How we got here.</strong> The owner, 1 December, after playing the winter of 1825–26: "Okay first food consumption doesn't seem to match how people would really consume food...maybe I'm wrong. Pratts are somehow able to still forage and get water in the winter. The Hales...don't? ... They should have plenty. They should slaughter pigs. They should do SOMETHING. Instead as food and water rations dwindle they do nothing and die. Another reset point. I don't think it was on account of generosity. There just wasn't enough food stored and they didn't work to replenish as supply dwindled. The Pratts did. Also the Pratts continued to come ask for food after Abel Hale was dead. Awkward."</p>
<p><strong>What his saves showed.</strong> His game keeps a state on the first of each month; from those of 1 October 1825 to 1 March 1826 and his save of 8 March:</p>
<ul>
<li><strong>The pigs ate the winter's food.</strong> Ten pigs were penned from 15 November and fed from the family's store, 1.5 kg a day each, and the hens 1.1 kg: 16 kg a day, against the family's own 3.2. The store fell from 881 kg on 1 December to 376 kg on 1 January (about 100 kg of it eaten by the family) and was empty on the 28th. The family's own ration was not the problem.</li>
<li><strong>No pig was butchered.</strong> The task was queued on 15 November and was still waiting when they died. Six hours of work, ranked with the garden, it never fitted a day after the water and the foraging. Five of the pigs had been full grown since the November before.</li>
<li><strong>Nobody fetched water.</strong> With the food falling, the owner asked for foraging until the queue was full: seven trips waiting. The planner counted waiting work against the people free to fetch water, so from 16 January no water was planned, and on the 21st the owner's own "Fetch water" was refused: "Enough work is already waiting." The barrel was empty on the 18th. All four fell ill on the 22nd and died of thirst on the 23rd.</li>
<li><strong>On 10 February Ezra Pratt came asking for food</strong>, eighteen days after the last of the Hales had died.</li>
</ul>
<p class="planned">Planned: a family running short does what a family would. It puts water first, butchers pigs and hunts. It feeds the animals only what it can spare, and neighbors behave like neighbors. What already worked stays as it was.</p>
<ul>
<li><strong>A store about to run out comes first.</strong> Under a day's water, under three days of the family's own food, or under a day's firewood in the cold, that store's work goes before everything else. That includes the trips the player asked for, and water goes first of all. Work already waiting doesn't hold it back, and the cap on waiting work doesn't refuse it. Whoever can stand goes, sick or past their day's hours. This holds even with a standing order turned off.</li>
<li><strong>Butchering gets done.</strong> It now comes first thing in the morning, before the routine trips. In the season the household butchers the heaviest pig being fattened whose meat fits the store. If none fits and the food won't see the family and the pigs through to the spring grass, it butchers the heaviest anyway, and the pork that won't fit goes to the neighbors, nearest first. That gift goes in the ledger, and they remember it.</li>
<li><strong>Hunting in winter.</strong> When food is below the standing order and there's room in the store for a deer, one of them goes hunting each day. This happens only in winter, the one season when a day's hunting pays better than a day's foraging: a deer is 25 kg and comes about one hunt in three, while winter foraging finds 1.5 kg in four hours.</li>
<li><strong>The animals eat what the family can spare.</strong> The family keeps back a month's food for itself. Below that the pigs are turned out to root for what they can find, the hens get nothing from the store, and a pig not kept for breeding is butchered. With the family's own food under three days, the boar and then the sow go too. This applies only while the animals are kept in; in summer they feed themselves.</li>
<li><strong>The family drinks first.</strong> The animals have what's left in the barrel, and are the first to suffer when it runs low. Two cows and ten pigs had been drinking 123 L a day from the same barrel as the family's 26.</li>
<li><strong>Neighbors behave like neighbors.</strong> Nobody comes asking the Hales for food, firewood or hay they plainly haven't got to spare. Before, the Hales were asked anyway, and thought less of for refusing. Nobody comes asking once the Hales are gone. And each morning, if the Hales' barrel or store is empty, the nearest family on speaking terms that can spare some brings two days' water or three days' food.</li>
<li><strong>In the panel.</strong> Stores says who the food and water go to ("the family 7.1 lb, the animals 9.0 lb"), and when the pigs have been turned out. Work has "Butcher a pig", with the pig's name on the button, and "Take back the trips asked for and not started".</li>
<li><strong>Small things found on the way.</strong> While it's freezing, fresh meat is hung in the cold, not put down the cellar, where it kept three times worse. "The hens have died", not "has". Loading a game whose family has all died no longer says "The Hale family is as you left them."</li>
</ul>
<p>The first shot is the owner's own game: his state of 1 February 1826, a week after the Hales died, shown in this build's panel (the "Welcome back" line is this build's, written on loading). The rest are his state of 1 January 1826, played on with this build to 10 January, and then to 15 January, when foraging was asked for until the queue was full, as he did.</p>
<div class="shots">{fig('166_his_winter_journal', 'The owner\'s journal on 1 February 1826: the food store empty, the Hales dead of thirst', 'His game, 1 February 1826: the journal, newest first. The food store empty on the 28th; on the 23rd, "The Hale homestead falls silent." In the Household section all four are buried in the family plot.')}{fig('168_the_stores_after', 'Stores on 10 January 1826 with this build: food for 117 days, and who it goes to', 'This build, from his 1 January state: 10 January. Food for 117 days, the family\'s 7.1 lb a day and the animals\' 9.0 lb set out apart. Bessie, Rose (in pig), Duke, the hens and Ned winter over.')}</div>
<div class="shots">{fig('169_the_journal_after', 'The journal on 10 January 1826: pigs butchered, deer shot, hunting most days', 'The journal, newest first: Martha butchering a pig a day, and Abel or Martha out hunting each day.')}{fig('171_the_work_after', 'Work on 15 January 1826: water and hunting under way, four foraging trips waiting, and the button to take them back', '15 January, foraging asked for until the queue is full: Abel still goes for water and Martha hunts. The four trips wait, and can be taken back.')}</div>
<div class="result"><strong>Measured:</strong> Checks: 818 before, 837 now (18 for winter needs, and one more for butchering without room), all passing. Replayed from his 1 January 1826 state, with foraging asked for until the queue was full on 15 January as he did: seven of the eight pigs not kept for breeding were butchered in the first week of January and the eighth on the 15th, and one of them went hunting on 40 of the 75 days (22 deer). The store (376 kg on 1 January) was 887 kg by the 8th and never below 816 kg after; the barrel never fell below 250 L; all four were well in the middle of March. From his 1 December state the same happened a month earlier (the eight pigs butchered between 1 and 8 December, 433 kg of pork shared with the Pratts), and all four were well at the end of March. Soaks, a year each, seed 3, with round trips: from his 1 December 1825 state, no problems and all four Hales alive at the end; from the 1827 valley, no problems. A new world, two years: no problems.</div>
<div class="why"><strong>Not done, and known:</strong> When the whole household dies, the valley goes on without them and the owner starts again from a saved state. An ending, or another family to follow, is an open question. The Hales still work about four hours a day outside these winter jobs (the working year is the first of the <a href="../decisions/the-first-two-years.html">open questions on the first two years</a>). Game doesn't thin however much they hunt.</div>
</article>'''
notes = '''<section class="log-entry" id="later"><span class="meta">LATER THE SAME NIGHT · 2 DECEMBER 2026</span><h3>Hay, fresh food and pig names</h3>
<p class="why">The owner started a new game with this build and played into 1826: "I\'ve got the highest priority on the hay...and none is being added." "They keep gathering food even though they\'re above the threshold by a couple hundred days." "Year 3: the Hales have two piglets named Piglet."</p>
<ul>
<li><strong>Hay.</strong> Nothing had been made all July 1826. Haying was ranked behind the routine work, and a six-hour job never fitted the hours left after the morning\'s foraging; eight jobs owed to the Whitcombs, waiting, also counted against the people free for it. Now, in the haying window, while the stack is short for the winter or below the standing order, haying comes after water and before food and firewood, and work owed to neighbors never holds back the household\'s own.</li>
<li><strong>Food in summer.</strong> Outside winter only the fresh food was counted against the food order, so with 270 days ordered both adults foraged all day into a full store. Now they gather a week of fresh food ahead at most, and no trips go to a store with no room.</li>
<li><strong>Names.</strong> The twelve pig names ran out in the third spring. Eighteen more; then the name of a pig no longer living; then "Piglet 2". In his save the second Piglet is now Bonny.</li>
</ul>
<div class="result"><strong>Measured:</strong> From his save of 26 July 1826, played on: hay 2,032 kg to 14,013 kg by 15 September, the owed work done by mid-August, food from 461 days to 267 (his order is 270). Checks: 839, all passing. Soaks from his save, from the 1827 valley and a new world: no problems.</div>
</section>'''
notes += '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> winter needs come first (18, new); butchering without room (one changed, one new). Two older checks of running out of water now turn the new rule off, "as if no one could go", since a family about to run out now fetches water whatever the standing orders say. 837 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>With the queue full of foraging and half a day's water left, a trip for water can still be asked for. Someone goes, and the barrel is a day's worth again by evening. The trips asked for and not started can be taken back.</li>
<li>All four sick, standing orders off, and someone still drags a bucket up from the creek.</li>
<li>With the day's routine work going, a fattened pig is butchered within two days of the cold coming.</li>
<li>With ten days' food for the family in January, the pigs are turned out and the hens unfed, the journal says so, and a pig not kept for breeding is butchered; the breeding pair is kept.</li>
<li>Short of food in January, one of them goes hunting; in July, they forage instead.</li>
<li>With little water left, the family isn't short and the animals are.</li>
<li>"Butcher a pig" takes the heaviest pig not kept for breeding.</li>
<li>The Pratts don't come asking for food the Hales haven't got, and bring water when the Hales' barrel is empty. Once the Hales are gone, nobody comes asking.</li>
<li>Without room for the meat, a fattened pig waits while the food will last to the spring; in November, with the winter ahead, he's butchered anyway.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li>All of it began in the owner's own game, set out above: the pigs, the butchering that never came, the water nobody fetched, and the request after the deaths. His monthly states made it possible to play his winter again, the old way and the new.</li>
<li>Replaying it: the eight pigs butchered in January lost about 20 kg of pork a day down the cellar, where fresh meat keeps three times worse than hung in the frost. Meat is now hung in the cold while it's freezing.</li>
<li>The first version turned the pigs out and butchered young ones in July: the store is low in summer because the family eats fresh. It now applies only while the animals are kept in.</li>
<li>Neighbors kept a week's water back before sharing, so they never had any to bring; water, fetched again within the day, keeps a day back.</li>
<li>The first version went hunting every day with the larder full, and gave most of each deer to the Pratts. Hunting now waits for room for a deer.</li>
<li>After the deaths, "the family drinks first" was still written for the animals; "The hens has died"; and loading his save said "The Hale family is as you left them."</li>
</ul></div></section>'''

s44 = open(f'{ROOT}/log/step-44.html').read()
a = s44.index('<main id="main">') + len('<main id="main">')
b = s44.index('</main>')
pager = '<nav class="pager" aria-label="Steps"><a href="step-44.html">← Step 44: A solid side panel</a><span>This is the latest build.</span></nav>'
main = (f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step 45 of 45</p>{pager}{entry}{notes}{pager}</section>')
page = s44[:a] + main + s44[b:]
page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step 45: {html.escape(TITLE)}</title>', page, count=1)
page = re.sub(r'<meta name="description" content="[^"]*">', '<meta name="description" content="Build log step 45: after the Hales died of thirst in the owner\'s winter of 1825–26, a family that puts water first, butchers its pigs and hunts in winter. Planned, built and measured, with screenshots from the game and field notes.">', page, count=1)
page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', '<footer><span>SETTLEMENT / Step 45: A family that acts when the food and water run short</span>', page, count=1)
open(f'{ROOT}/log/step-45.html', 'w').write(page)

for f in sorted(os.listdir(f'{ROOT}/log')):
    p = f'{ROOT}/log/{f}'
    s = open(p).read()
    t = s.replace('of 44</p>', 'of 45</p>')
    if f == 'step-44.html':
        t = t.replace('<span>This is the latest build.</span>', '<a href="step-45.html">Step 45: When the food and water run short →</a>')
    if t != s:
        open(p, 'w').write(t)

LATEST_IMG = 'shots/168_the_stores_after.jpg'
LATEST_ALT = 'Stores on 10 January 1826 with this build: food for 117 days'
p = f'{ROOT}/buildlog.html'
s = open(p).read()
if 'id="step45"' not in s:
    latest = (f'<a class="latest-card" href="log/step-45.html"><img src="{LATEST_IMG}" alt="{LATEST_ALT}" width="1280" height="720">'
              f'<span><span class="step-no">Step 45 · latest</span><strong>{TITLE}</strong><span class="step-meta">{META}</span><span class="step-sum">{html.escape(SUM, quote=False)}</span><span class="cta-text">Read step 45 →</span></span></a>')
    s = re.sub(r'<a class="latest-card".*?</a>(?=<h3>All steps)', lambda m: latest, s, count=1, flags=re.S)
    card = (f'<a class="step-card" id="step45" href="log/step-45.html"><img src="{LATEST_IMG}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 45</span>'
            f'<strong>{TITLE}</strong><span class="step-meta">{META}</span><span class="step-sum">{html.escape(SUM, quote=False)}</span></a>')
    s = s.replace('<div class="step-grid">', '<div class="step-grid">' + card, 1)
    open(p, 'w').write(s)
p = f'{ROOT}/index.html'
s = open(p).read()
if 'log/step-45.html' not in s:
    latest = (f'<a class="latest-card" href="log/step-45.html"><img src="{LATEST_IMG}" alt="{LATEST_ALT}" width="1280" height="720">'
              f'<span><span class="step-no">Step 45</span><strong>{TITLE}</strong><span class="step-meta">{META}</span><span class="step-sum">{html.escape(SUM, quote=False)}</span><span class="cta-text">Read step 45 →</span></span></a>')
    s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: latest, s, count=1, flags=re.S)
    assert s2 != s
    s = s2
    nxt = '<li><span class="badge next">Next</span> What the first two years are missing'
    assert nxt in s
    s = s.replace(nxt, '<li><span class="badge done">Done</span> A family that acts when the food and water run short: water first, butchering, hunting in winter, neighbors who look in</li>' + nxt, 1)
    open(p, 'w').write(s)
p = f'{ROOT}/fieldnotes.html'
s = open(p).read()
if 'log/step-45.html' not in s:
    row = ('<tr><td><a href="log/step-45.html#field-notes">45</a></td><td>When the food and water run short</td><td>winter needs come first (18); butchering without room (1 changed, 1 new); '
           'and outside the checks: the owner\'s own winter of 1825–26 played again from his saves, the old way and the new; a year\'s soak from his 1 December state, one from the 1827 valley, and two years of a new world</td></tr>')
    i = s.rindex('</tbody>')
    s = s[:i] + row + s[i:]
    open(p, 'w').write(s)
p = f'{ROOT}/roadmap.html'
s = open(p).read()
if 'step-45' not in s:
    old = "<h3>Built that the roadmap didn't list</h3><p>"
    i = s.index(old)
    j = s.index('</p>', i)
    s = s[:j] + ' A family that acts when the food and water run short (<a href="log/step-45.html">step 45</a>), after the Hales died of thirst in the owner\'s winter of 1825–26.' + s[j:]
    open(p, 'w').write(s)
p = f'{ROOT}/roadmap-next.html'
s = open(p).read()
if 'step-45' not in s:
    anchor = '<tr><td>0.0.4 extended: more holes</td>'
    i = s.index(anchor)
    row = ('<tr><td>0.0.4 extended, step 45: the hungry winter</td><td>The Hales died of thirst in the owner\'s winter of 1825–26, with ten pigs eating their food and foraging waiting. '
           'A store about to run out now comes first, the pigs are butchered, they hunt in winter, and the neighbors look in (<a href="log/step-45.html">step 45</a>).</td><td><span class="badge done">Done</span></td></tr>')
    s = s[:i] + row + s[i:]
    open(p, 'w').write(s)
print('step 45 written')
