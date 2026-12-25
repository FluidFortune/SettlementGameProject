"""Step 58 on the site (24 Dec 2026): the first ways to play, the flood year and a summer of frost. From the owner's
messages of that evening ("I'm considering scenarios. These were fun things in the earlier SimCity games."; and, shown
the title screen: "Yes and build the next step."). One-off: writes log/step-58.html, the build log and home cards, the
home page's status list, the field-notes row, step 57's next link, the step counts, the counts of checks and the
roadmap line. Run once, then decisions.py, paginate.py, footer.py and check_site.py. Safe to run again."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('title_8_a_way_with_a_goal', '241_the_ways_to_play'), ('title_9_its_first_morning', '242_its_first_morning'),
         ('ways_1_the_creek_in_the_house', '243_the_creek_in_the_house'), ('ways_2_came_through_in_part', '244_came_through_in_part'),
         ('ways_3_from_the_cabin', '245_from_the_cabin'), ('ways_4_came_through', '246_came_through'),
         ('ways_5_a_frost_in_june', '247_a_frost_in_june'), ('ways_6_the_harvest_fell_short', '248_the_harvest_fell_short'),
         ('ways_7_potatoes', '249_potatoes'), ('ways_8_came_through', '250_the_harvest_brought_in')]
for src_name, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src_name}.png'):
        Image.open(f'{SHOTS_IN}/{src_name}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

E = lambda t: html.escape(t, quote=False)
Q1 = '"I\'m considering scenarios. These were fun things in the earlier SimCity games."'
Q2 = '"Yes and build the next step."'
TREE = '../decisions/ways-to-play.html#scenarios-as-in-the-early-simcity-games'

T57 = 'The title screen'
T58 = 'The first ways to play'
M58 = 'STEP 58 · VERSION 0.0.4 EXTENDED · 24 DECEMBER 2026'
S58 = ("New game lists three ways to play: the valley as it was, the flood year, and a summer of frost. The two new ones have a goal "
       "and a morning on which the household is looked at. Each asks for something the family won't do by itself.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e58 = f'''<article class="log-entry" id="step58"><span class="meta">{M58}</span><h3>{E(T58)}</h3>
<p class="why"><strong>How we got here.</strong> The third of the owner's ideas of 24 December (<a href="{TREE}">in the decision tree</a>): {E(Q1)} Shown the title screen (<a href="step-57.html">step 57</a>) and asked whether to publish it, he wrote: {E(Q2)} The next step, in the order Claude had put to him, was the first scenarios on the valley: of its own time, from what the simulation already has.</p>
<p class="planned">Planned: a way to play is a place and a year to start from, what happens there, a goal with a date, and a measure of how it went. Two or three of them, listed under New game. Nothing in one that the simulation has no rules for.</p>
<ul>
<li><strong>Three ways are listed.</strong> <em>The valley, 1824</em>: no goal and no end, the game as it was. <em>The flood year.</em> <em>A summer of frost.</em></li>
<li><strong>What a way changes.</strong> Only numbers the simulation already uses: the snow lying on the first morning, how much likelier a wet day is, how much colder a month is, the days of frost. It adds no event of its own. Its weather is its own until its morning, and then the valley's again.</li>
<li><strong>What a goal asks.</strong> The family feeds, warms and waters itself without being told, and gets through a hard winter by itself. That was built on purpose, after the winter that killed the Hales (<a href="step-45.html">step 45</a>). So every way asks that everyone be alive, and that is not the test. The test is something that is the player's to decide.</li>
<li><strong>The flood year</strong>, 1 March to 1 November 1824. Eighteen inches of snow lie on the first morning, and through the spring wet days, heavy rain and great storms are likelier. To come through: every Hale alive, and living in a house the creek has not been into.</li>
<li><strong>A summer of frost</strong>, 1 March 1824 to 1 April 1825. A year such as 1816 was in New England: every month from March to November colder, June by 4.5 degrees C, with a frost on 7 June, 9 July, 21 August and 27 September. A frost out of season takes what the first frost of autumn takes, the beans and the corn. To come through: every Hale alive, and 440 lb (200 kg) brought in from the garden.</li>
<li><strong>The morning it is looked at.</strong> The measure is taken once and kept with the game: who is living of those who began; each thing asked, met or not; food, firewood and water in hand; the animals they came with; what came in from the garden; the floods and the frosts; any neighbours who came; the count of dealings; the line of <a href="step-54.html">The valley so far</a>. It is told in a notice, in one of three ways: came through, came through in part, did not come through. Then the game goes on.</li>
<li><strong>Where it shows.</strong> On the title screen, New game lists the ways with their dates and says under the list what each is and what it is to come through it. In the game: a notice the first morning, "This game" at the head of the Game section, and the days to go on the Game tile.</li>
</ul>
<p>1816 is remembered in New England for snow on 6 June and for a frost on 21 August that killed the beans and the corn (<a href="https://www.nps.gov/articles/000/1816-the-year-without-summer.htm">the National Park Service's account</a>; <a href="https://en.wikipedia.org/wiki/Year_Without_a_Summer">Wikipedia's</a>). The frosts of July and September here stand for a year in which frost came in every month.</p>
<div class="shots">{fig('241_the_ways_to_play', 'New game on the title screen: three ways to play, the flood year chosen, with what it is under the list', 'New game. Under the list, what the flood year is and what it is to come through it.')}{fig('242_its_first_morning', 'The first morning of the flood year: a notice saying what it is and what it is to come through it', '1 March 1824, six in the morning, eighteen inches of snow on the ground. Said once.')}</div>
<p><strong>The flood year, played twice.</strong> First as the family plays it by itself, then with one thing done: a cabin staked on 20 March on the highest ground near the house, and the family moved into it on 11 May.</p>
<div class="shots">{fig('243_the_creek_in_the_house', 'The house and the woodshed standing in the flood, 25 May 1824', "25 May, by itself. The creek is 6.6 feet deep and over its banks for the fifth time: water in the house, the garden and the woodshed. The Hales have gone up to high ground.")}{fig('244_came_through_in_part', 'The notice of 1 November 1824: came through in part', '1 November. All four living, and still living where the creek comes in: came through in part.')}</div>
<div class="shots">{fig('245_from_the_cabin', 'The old house in the flood, seen from up the slope, with nobody living there', 'The same 25 May, with the cabin built. The old house is in the water, and nobody is living there.')}{fig('246_came_through', 'The notice of 1 November 1824: came through', '1 November. Living in a house the creek has not been into: came through.')}</div>
<p><strong>A summer of frost, played twice.</strong> First by itself, on the plan a garden comes with (two beds of potatoes, one of beans, one of corn). Then with a second garden, and every bed in potatoes.</p>
<div class="shots">{fig('247_a_frost_in_june', 'The garden on 7 June 1824: a frost has killed the beans and the corn', '7 June, by itself. The frost killed the beans and the corn. They were planted again that day, and killed again on 9 July.')}{fig('248_the_harvest_fell_short', 'The notice of 1 April 1825: came through in part, the harvest fell short', '1 April 1825. 132 lb from the garden where 440 were asked: came through in part.')}</div>
<div class="shots">{fig('249_potatoes', 'Two gardens of potatoes beside the house, 19 August 1824', '19 August, two gardens, every bed in potatoes and ready to lift. The frosts took nothing.')}{fig('250_the_harvest_brought_in', 'The notice of 1 April 1825: came through, the harvest brought in', '1 April 1825. 529 lb from the garden: came through.')}</div>
<div class="result"><strong>Measured:</strong> Checks: 1,147 before, 1,166 after, all passing. Each way is played twice in the checks, and twice again in unattended runs in which a save is loaded part-way and the two games compared. The flood year by itself: the creek burst its banks five times, and on 25 May the water was in the house; came through in part. With the cabin, its floor 28 feet (8.6 m) above the banks: came through. A summer of frost by itself: 132 lb (60 kg) of potatoes, four beds lost to frost; came through in part. With two gardens of potatoes: 529 lb (240 kg), nothing lost; came through.</div>
<div class="why"><strong>Not done, and known:</strong> two ways with a goal, not three. A third was built and is not listed: the late start, the Hales reaching the claim in autumn. The family comes through it by itself, and nothing the player can do saves the cow, so it is no test. The hungry winter needs neighbours in want, which needs a valley with families in it to start from: that is next. Both ways here are the Hales' first year alone, so the count of dealings and The valley so far have little to say in them. And a way's weather is the same every time: a second playing knows 25 May is coming.</div>
</article>'''

n58 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the ways to play (19, new); 1,166 in all. The title screen's own are now 36 in a window.</p>
<p><strong>What they show</strong></p><ul>
<li>Three ways are listed, the valley from 1824 first. It has no goal, nothing is said of it, and its weather is the valley's own.</li>
<li>Every way with a goal says what it is, names its morning, and asks only for what the game knows how to look at.</li>
<li>The flood year begins on 1 March 1824 with deep snow lying. What it is and what it is to come through it are said once.</li>
<li>By 26 May the creek has burst its banks five times and been into the house. Saved and loaded there, the game is still the flood year.</li>
<li>1 November: all four living, still in that house: came through in part. Said that morning with the measure, kept in the chronicle, and looked at once only. After it the weather is the valley's own again.</li>
<li>Played again with a cabin staked on 20 March and moved into before the water comes: came through.</li>
<li>A summer of frost: June is 4.5 degrees colder, and the frost of 7 June takes two beds. On 1 April, four frosts and 60 kg: in part. Played again with two gardens of potatoes: 240 kg, nothing lost: came through.</li>
<li>All four dead on 10 March: it is over the next morning, and said so.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li><strong>The late start was no test.</strong> Played unattended from three days. From 1 October every Hale comes through and the cow starves on 28 December, whatever is done: the grass is past cutting, and nobody has hay to sell in 1824. From 1 September the family makes enough hay by itself. From 8 September it makes 2,288 lb and loses the cow; asked for two more loads every morning it makes 2,463 lb, loses the cow all the same, and eats all four pigs. Nothing the player decides changes the end, so it is not listed.</li>
<li><strong>Seven of four pigs.</strong> A litter was born in the year. The measure now counts only the animals that came.</li>
<li><strong>A plan set too soon is lost.</strong> A bed's plan set before the garden is dug is replaced when it is dug, with the plan every garden comes with. Seen when two gardens "of potatoes" brought in 120 kg, not 240.</li>
<li><strong>The creek floods in an ordinary year too.</strong> It bursts its banks once or twice in any first year. What the flood year adds is the water reaching the house.</li>
<li><strong>What can't be caught here.</strong> Whether either is any good to play. That is for the owner, after playing one.</li>
</ul></div></section>'''


def write_step(n, total, prev_title, title, entry, notes, desc, next_html):
    base = open(f'{ROOT}/log/step-54.html').read()
    a = base.index('<main id="main">') + len('<main id="main">')
    b = base.index('</main>')
    pager = f'<nav class="pager" aria-label="Steps"><a href="step-{n - 1}.html">← Step {n - 1}: {prev_title}</a>{next_html}</nav>'
    main = f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of {total}</p>{pager}{entry}{notes}{pager}</section>'
    page = base[:a] + main + base[b:]
    page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step {n}: {html.escape(title)}</title>', page, count=1)
    page = re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{html.escape(desc)}">', page, count=1)
    page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', f'<footer><span>SETTLEMENT / Step {n}: {html.escape(title)}</span>', page, count=1)
    open(f'{ROOT}/log/step-{n}.html', 'w').write(page)


def card(n, title, meta, summ, img, latest=False, home=False):
    if latest:
        no = f'Step {n}' + ('' if home else ' · latest')
        return (f'<a class="latest-card" href="log/step-{n}.html"><img src="{img}" alt="{html.escape(ALT)}" width="1280" height="720">'
                f'<span><span class="step-no">{no}</span><strong>{E(title)}</strong><span class="step-meta">{meta}</span><span class="step-sum">{E(summ)}</span><span class="cta-text">Read step {n} →</span></span></a>')
    return (f'<a class="step-card" id="step{n}" href="log/step-{n}.html"><img src="{img}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step {n}</span>'
            f'<strong>{E(title)}</strong><span class="step-meta">{meta}</span><span class="step-sum">{E(summ)}</span></a>')


ALT = "New game on the title screen: three ways to play, with the flood year chosen"
IMG58 = 'shots/243_the_creek_in_the_house.jpg'


def go():
    write_step(58, 58, T57, T58, e58, n58,
               "Build log step 58: the first ways to play, the flood year and a summer of frost, each with a goal, a morning it is looked at, and a measure. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 57</p>', 'of 58</p>')
        if f == 'step-57.html':
            t = t.replace('<span>This is the latest build.</span>', f'<a href="step-58.html">Step 58: {E(T58)} →</a>')
        if t != s:
            open(p, 'w').write(t)
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step58"' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Steps)', lambda m: card(58, T58, M58, S58, IMG58, latest=True), s, count=1, flags=re.S)
        assert s2 != s
        assert '<div class="step-grid">' in s2
        s = s2.replace('<div class="step-grid">', '<div class="step-grid">' + card(58, T58, M58, S58, IMG58), 1)
        s = re.sub(r'· \d[\d,]* automated checks passing as of step \d+\.', '· 1,166 automated checks passing as of step 58.', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-58.html' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: card(58, T58, M58, S58, IMG58, latest=True, home=True), s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> The first ways to play: the flood year and a summer of frost, each with a goal, a morning it is looked at, and a measure of how it went</li>'
               '<li><span class="badge next">Next</span> <a href="decisions/ways-to-play.html#the-hungry-winter-and-a-fever">A valley with families in it to start from</a>, and with it the hungry winter; '
               'then <a href="decisions/the-land-round-the-valley.html">the land round the valley</a>, from 1828 (<a href="design/plan-1828.html">a plan for it</a> is written); '
               'and <a href="decisions/memory-paths-and-a-director.html">more paths for the family</a>, as the owner strikes from and adds to the list</li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-58.html' not in s:
        rows = ('<tr><td><a href="log/step-58.html#field-notes">58</a></td><td>The first ways to play</td><td>the ways to play (19, new): each played twice to its morning, by the family itself and with the one thing done; '
                'and unattended runs of each, a save loaded part-way. A third way was played and not listed</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + rows + s[i:]
        s = re.sub(r'<span class="badge done">\d[\d,]* checks passing</span>&nbsp; as of step [^<]*</p>',
                   '<span class="badge done">1,166 checks passing</span>&nbsp; as of step 58 · 24 December 2026</p>', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-58' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' The first ways to play (<a href="log/step-58.html">step 58</a>): the flood year and a summer of frost, each with a goal and a measure.') + s[j:]
        open(p, 'w').write(s)
    print('step 58 written')


if __name__ == '__main__':
    go()
