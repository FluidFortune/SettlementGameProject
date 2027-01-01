"""Step 62 on the site (31 Dec 2026): the sites in the country, and finding them. From the owner's "Yes." (31 Dec, asked
"Want me to go on to the next step of the plan, the sites in the land and how they're found?"). One-off: writes
log/step-62.html, the build log and home cards, the home page's status list, the field-notes row, step 61's next link,
the step counts, the counts of checks, the roadmap lines and the early-game document's line on exploration. Run once,
then decisions.py, design_extra.py, plan_1828.py, paginate.py, footer.py and check_site.py. Safe to run again.

The pictures are from `playthrough_shots.gd -- sites`: the valley of 1826 played on to June 1827 with every request
answered open-handedly and nobody sent anywhere; then, the player's own acts, somebody sent down the creek on 19 June
and the other three ways on the mornings after, and Ira Dunning asked to measure the mill seat on the 23rd. Under
xvfb with a screen 1280 by 960: the pictures of the Land section are taken in a window 1280 by 960, the rest at
1280 by 720."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('sites_2_by_june_with_nobody_sent', '271_by_june_with_nobody_sent'), ('sites_5_the_map_with_what_was_found', '272_the_map_with_what_was_found'),
         ('sites_3_gone_down_the_creek', '273_gone_down_the_creek'), ('sites_4_back_from_down_the_creek', '274_back_from_down_the_creek'),
         ('sites_6_the_list', '275_the_list'), ('sites_8_the_mill_seat_measured', '276_the_mill_seat_measured')]
SIZE = {}
for src_name, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src_name}.png'):
        Image.open(f'{SHOTS_IN}/{src_name}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)
    SIZE[dst] = Image.open(f'{ROOT}/shots/{dst}.jpg').size

E = lambda t: html.escape(t, quote=False)
TREE = '../decisions/the-sites-in-the-country.html'

T61 = 'The country round the valley'
T62 = 'The sites in the country, and finding them'
M62 = 'STEP 62 · VERSION 0.0.4 EXTENDED · 31 DECEMBER 2026'
S62 = ("In the land round the valley there are places to find: a mill seat, wide meadows, a spring, stone, maples, pine. The valley "
       "hears of them from travellers, comes on them at its work, or sends somebody to look for a day.")


def fig(name, alt, cap):
    w, h = SIZE[name]
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="{w}" height="{h}" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e62 = f'''<article class="log-entry" id="step62"><span class="meta">{M62}</span><h3>{E(T62)}</h3>
<p class="why"><strong>How we got here.</strong> <a href="step-61.html">Step 61</a> drew the land round the valley and put nothing in it. The next step of <a href="../design/plan-1828.html">the plan for 1828</a> was the places in that land. Asked on 31 December whether to go on to it, the owner said "Yes." The plan is firm on one point: "Nothing is found for you, and nothing is on the map that no one has seen or heard of." See <a href="{TREE}">the decision tree</a>.</p>
<p class="planned">Planned, from the plan: "Sites, and finding them. The eight sites in the land; the three levels of knowing; found by the way, by report and on purpose." The valley must go on playing exactly as it did until somebody is sent out.</p>
<ul>
<li><strong>Seven places in the land, and the narrows beyond it.</strong> Down the creek, the mill seat and the meadows below. In the east hills, the spring and the pine stand. In the west, the ledge and the sugar bush. Up the creek, the ditch head, and further up the narrows. They are there from the first day, whether or not anyone has seen them. The plan's beaver meadow is left out: the owner said the beavers wait.</li>
<li><strong>Three levels of knowing.</strong> Heard of: a rumour with a direction. Seen: somebody from the valley has stood there. Measured: only then has a place figures.</li>
<li><strong>By the way.</strong> A hand minding the herd may come on the spring. A hunter may come on most of them. A mower at the valley's lower edge may see the creek run on quick below. It is the valley's knowledge: a neighbor's child finds the spring for everybody.</li>
<li><strong>By report.</strong> A freighter at Reed's, a drover at the table, a trapper taken in for the night, a family come to settle: each may speak of the country he came through, and only of that.</li>
<li><strong>On purpose.</strong> In the Land section, "Send someone to look", one of four ways. A grown person goes for a whole day, and the work of that day is not done.</li>
<li><strong>Measured.</strong> Once Ira Dunning lives in the valley, a place that has been seen can be measured. It takes him a day, and the household owes his family eight hours of work.</li>
<li><strong>The ditch head is only an idea</strong> until the families have talked of a ditch for the valley. From that day it is a place to look for.</li>
<li><strong>Nothing is found for you.</strong> The list says what is known, by whom and since when. It never says how much is left.</li>
</ul>
<div class="shots">{fig('271_by_june_with_nobody_sent', 'The Land section with the map of nine squares: the meadows below marked as seen, and question marks for the mill seat and the ditch head', 'Before anybody is sent: 14 June 1827, a wet morning, in the valley of 1826 played on. The Ashbys, coming up the road to settle, spoke of wide meadows. A rider at the table spoke of the quick reach. Martha, hunting in January, came on the meadows. The question marks are rumours. (The pictures of the Land section are taken in a taller window than the others, so that the map is in view.)')}{fig('272_the_map_with_what_was_found', 'The valley from far back, and the map of nine squares with seven named marks on it: the ditch head, the sugar bush, the spring, the ledge, the mill seat, the pine stand and the meadows below. The narrows is named in the line above the map', 'After four days of looking, one way each day: 23 June. Seven places in the land, and the narrows named above the map. Four days of one grown person\'s work went to it.')}</div>
<div class="shots">{fig('273_gone_down_the_creek', 'A small figure standing in open meadow, the road and a glint of the creek behind him and wooded hills beyond, and the household list saying Abel Hale has gone down the creek for the day', 'The first of those days: 19 June, midday, the first fair day. Abel has been sent down the creek. He is out in the land below the valley, and the household list says where he has gone.')}{fig('274_back_from_down_the_creek', 'A notice: Abel is back from down the creek. He went for the day and the work of that day was not done. He saw the mill seat, a narrow reach of the creek falling fast between firm banks', 'Four in the afternoon, and he is back. Martha had already seen the meadows, so what he brings home is the mill seat.')}</div>
<div class="shots">{fig('275_the_list', 'The list under the map: each place with what it is, what it could become, who saw it and when, and a button to ask Ira Dunning to measure it', 'The list under the map. A place that has been seen can be measured, now that a surveyor lives in the valley.')}{fig('276_the_mill_seat_measured', 'A notice: the mill seat, measured. The creek falls 9.8 feet in 328 yards; most water in April, least in August. The Hales owe the Dunnings 8 hours of work', '24 June. The figures are the ground\'s own: the fall is the creek\'s fall over that reach, and the water is the creek\'s by the month.')}</div>
<div class="result"><strong>Measured:</strong> Checks: 1,255 before, 1,295 after, all passing. <strong>The valley plays as it did.</strong> Four unattended games were made at the build before this step and again after it, with the chances of finding set to nothing: the valley of 1826 for fourteen months, a new world for two years, the hungry winter, and a year from a game saved before the step. Each ended the same in every part but the new record. With the chances on, what differs is what finding is meant to write: that record, the notices, the journal, and a line in the life of a Hale who sees something. <strong>How fast.</strong> Three years in the valley of 1826 with nobody sent: mowers saw the mill seat the first July, the herd's minder the spring that August, and hunters the pine stand, the meadows and the ledge in the winter after. All five were neighbors' finds. The sugar bush was still unseen at the end.</div>
<div class="why"><strong>Not done, and known:</strong> nothing can be done with a site. The meadows below come next. <strong>The land itself is open to the eye from the first day.</strong> A player can draw the view back and see the wide flats before anybody in the valley has heard of them. Whether the land should be hidden until somebody has seen it is the owner's to say. The valley of 1826 begins knowing nothing of the country, though three years were lived in it. The sites are not drawn as things: the ledge is a steep hillside like any other. <strong>The ditch head is not where it would do the most.</strong> By the land's own numbers a ditch from it reaches the Hales' ground and not the houses higher up. To water those it would have to be taken off at the narrows.</div>
</article>'''

n62 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the sites and finding them (40, new); 1,295 in all. The Land section's own, which need the scene: 11, none failed.</p>
<p><strong>What they show</strong></p><ul>
<li>Seven sites in the land, each in the square it says, and the narrows beyond the nine.</li>
<li>Each is true to its ground. The mill seat's reach falls 3 m in 300 m. 33.9 acres of the meadows lie within 2 m of the height of the banks. The spring stands above the house and well above the creek.</li>
<li>A new game knows of the narrows, by report, and nothing else.</li>
<li>A rumour is a line in the journal. A place seen is told to the household, and written in the life of the one who saw it if it was a Hale.</li>
<li>With the chances at nothing, two hundred turns with the herd and two hundred hunts find nothing.</li>
<li>A hunter brings home one thing in a day. Mowing in the middle of the valley shows nothing.</li>
<li>A freighter speaks of what lies below the valley and nothing in the hills. A party down from the pass has nothing to tell.</li>
<li>None of it draws on the simulation's own run of chances.</li>
<li>A day's looking takes all of a grown person's day: ten hours, and the walk.</li>
<li>Before the talk of a ditch, a day up the creek finds the narrows and no ditch head.</li>
<li>Measuring: one place at a time, done the next evening, eight hours owed. If the surveyor has left, nothing is owed.</li>
<li>A game saved before the step loads knowing only the narrows, from that day.</li>
<li>Forty-five days played twice, once with nothing found and once with three places found: the two games are otherwise the same.</li>
</ul>
<div class="why"><strong>What looking caught that the checks didn't</strong><ul>
<li><strong>It was all found in a year.</strong> With the first numbers, hunters had come on every place in the land within fourteen months. There was nothing left to send anybody for. The chances are about a seventh of that now.</li>
<li><strong>The first day out, it rained.</strong> Rain slows a walker as it slows all work, and Abel's day ran into the next morning. That is as the rules have it. The picture is of a fair day, four days later.</li>
<li><strong>A freight wagon was speaking.</strong> The journal now names who talks: a freighter, a rider, a drover.</li>
<li><strong>The names ran over each other.</strong> On the map the sites' names crossed the squares' names. They stand on a dark ground now.</li>
<li><strong>A correction to step 61.</strong> I wrote there that the game had never named the creek. The valley's own record has been called "Hale's Creek" since November. Nothing shows it. Whether that is the creek's name is the owner's to say.</li>
<li><strong>A check from earlier steps could not be made again.</strong> The saved game it started from was lost with the workspace. What replaces it can be made from the repository alone: the same run at the build before and the build after.</li>
<li><strong>The title's check would not run.</strong> It started from the saved game that was lost. It makes a game of its own now. Run over another saved game it failed once, and did the same at the build before: it wanted a bright sun behind the title by night, and the title keeps the night's own weather. It asks now for as much daylight as that weather gives.</li>
<li><strong>What can't be caught here.</strong> Whether the pace feels right to a person playing, and whether sending somebody out is a real choice in June and an easy one in January.</li>
</ul></div></section>'''


WATER = [('The floodplain floods, but no ground is recorded as wetland.',
          'The floodplain floods. Since step 62 the meadows below the valley are a place on record: low flats the creek floods most springs. No ground is recorded as wetland.'),
         ('A dug well, and talk of a ditch.',
          'A dug well, and talk of a ditch. Since step 62 the place a ditch would be taken off the creek, and the narrows where a dam could stand, are places that can be found and measured. Nothing is built at either.')]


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
        return (f'<a class="latest-card" href="log/step-{n}.html"><img src="{img}" alt="{html.escape(ALT)}" width="1280" height="960">'
                f'<span><span class="step-no">{no}</span><strong>{E(title)}</strong><span class="step-meta">{meta}</span><span class="step-sum">{E(summ)}</span><span class="cta-text">Read step {n} →</span></span></a>')
    return (f'<a class="step-card" id="step{n}" href="log/step-{n}.html"><img src="{img}" alt="" loading="lazy" width="320" height="240"><span class="step-no">Step {n}</span>'
            f'<strong>{E(title)}</strong><span class="step-meta">{meta}</span><span class="step-sum">{E(summ)}</span></a>')


ALT = "The valley seen from far back, and beside it a map of nine squares with seven named places marked on it"
IMG62 = 'shots/272_the_map_with_what_was_found.jpg'


def go():
    write_step(62, 62, T61, T62, e62, n62,
               "Build log step 62: the sites in the country, and finding them. Eight places in the land round the valley, heard of, seen or measured; found by the way, by report, or by sending somebody to look. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 61</p>', 'of 62</p>')
        if f == 'step-61.html':
            t = t.replace('<span>This is the latest build.</span>', f'<a href="step-62.html">Step 62: {E(T62)} →</a>')
        if t != s:
            open(p, 'w').write(t)
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step62"' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Steps)', lambda m: card(62, T62, M62, S62, IMG62, latest=True), s, count=1, flags=re.S)
        assert s2 != s
        assert '<div class="step-grid">' in s2
        s = s2.replace('<div class="step-grid">', '<div class="step-grid">' + card(62, T62, M62, S62, IMG62), 1)
        s = re.sub(r'· \d[\d,]* automated checks passing as of step \d+\.', '· 1,295 automated checks passing as of step 62.', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-62.html' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: card(62, T62, M62, S62, IMG62, latest=True, home=True), s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> The sites in the country, and finding them: seven places in the land and the narrows beyond it, heard of, seen or measured; found at the valley\'s work, from travellers, or by sending somebody to look</li>'
               '<li><span class="badge next">Next</span> <a href="decisions/the-land-round-the-valley.html#the-meadows-below-who-decides-whose-they-are">The meadows below</a>: hay and pasture off the home ground, and whose they are (the next step of <a href="design/plan-1828.html">the plan for 1828</a>); '
               '<a href="decisions/memory-paths-and-a-director.html">more paths for the family</a>, as the owner strikes from and adds to the list; '
               '<a href="decisions/ways-to-play.html#can-the-valley-and-the-sow-both-be-kept">the hungry winter played by a person</a>; '
               'and <a href="decisions/sickness.html#how-often-should-it-come">sickness played by a person</a>, to see whether it comes about as often as it should</li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-62.html' not in s:
        rows = ('<tr><td><a href="log/step-62.html#field-notes">62</a></td><td>The sites in the country, and finding them</td><td>the sites and finding them (40, new): each site true to its ground, the three levels of knowing, '
                'what each kind of work and each kind of traveller can find or tell, a day\'s looking, measuring and what is owed for it, and forty-five days played twice to show that finding changes nothing else; '
                'and the Land section\'s own 11, which need the scene. Looking found that with the first numbers the whole country was known within a year, and that a freight wagon was speaking</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + rows + s[i:]
        s = re.sub(r'<span class="badge done">\d[\d,]* checks passing</span>&nbsp; as of step [^<]*</p>',
                   '<span class="badge done">1,295 checks passing</span>&nbsp; as of step 62 · 31 December 2026</p>', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-62' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' The sites in that country, and finding them (<a href="log/step-62.html">step 62</a>): a mill seat, meadows, a spring, stone, maples, pine and a ditch head, heard of from travellers, come on at the valley\'s work, or found by sending somebody for a day. Nothing can be done with a site yet.') + s[j:]
        s = s.replace("and a map from the creek's head to the river. Nothing can be done out there yet. The sites in that country", "and a map from the creek's head to the river. The sites in that country", 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap-forward.html'
    s = open(p).read()
    if 'step-62' not in s:
        old = "Nothing can be done out there yet; the sites in it come next.</p>"
        assert s.count(old) == 1
        s = s.replace(old, old + ('<p>The sites are in it now (<a href="log/step-62.html">step 62</a>), and the meadows below are one of them: 33.9 acres of low flats that the creek floods, '
                                  'heard of from people coming up the road and seen by whoever goes down the creek. Nothing can be done with them yet.</p>'), 1)
        s = s.replace('<p class="meta-line">The land: step 61. Its use: from 1828</p>', '<p class="meta-line">The land: step 61. Its sites: step 62. Its use: from 1828</p>', 1)
        open(p, 'w').write(s)
    # The Early-Game Expansion document, part 3, "Where the game stands": exploration is partly built now.
    p = f'{ROOT}/design/early-game-3.html'
    s = open(p).read()
    old = '<span class="badge todo">Not yet</span> Exploration and the levels of understanding (observed, identified, evaluated …). The whole valley is visible and known from the start.'
    if old in s:
        s = s.replace(old, '<span class="badge part">Partly</span> Exploration and the levels of understanding (observed, identified, evaluated …). Since <a href="../log/step-62.html">step 62</a> the country round the valley has '
                           'places that are heard of, seen or measured, found at the valley\'s work, from travellers, or by sending somebody for a day. The valley itself is still visible and known from the start, and the land beyond it is open to the eye.', 1)
        open(p, 'w').write(s)
    # The water volume's table (section 14): two rows that the sites bear on.
    p = f'{ROOT}/design/water-7.html'
    s = open(p).read()
    for old, new in WATER:
        if old in s:
            s = s.replace(old, new, 1)
    open(p, 'w').write(s)
    print('step 62 written')


if __name__ == '__main__':
    go()
