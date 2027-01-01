"""Step 61 on the site (25 Dec 2026): the country round the valley. From the owner's "Yes." (24 Dec, asked "Want me to
start on the land round the valley next, from the 1828 plan?") and "Yes make up the hills. However using real terrain
should be a future feature and we have shown the path with Open Street Maps." One-off: writes log/step-61.html, the
build log and home cards, the home page's status list, the field-notes row, step 60's next link, the step counts, the
counts of checks, the roadmap lines and the water volume's row on watershed boundaries. Run once, then decisions.py,
design_extra.py, plan_1828.py, paginate.py, footer.py and check_site.py. Safe to run again.

The pictures are from `playthrough_shots.gd -- country` (the valley of 1826 on a clear day, 2 October 1826, and the
same country on 20 January 1827), under xvfb with a screen 1280 by 960: the two of the map are taken in a window
1280 by 960, the rest at 1280 by 720."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('country_1_the_valley_alone', '263_the_valley_alone'), ('country_2_the_same_view', '264_the_same_view'),
         ('country_3_the_country', '265_the_country'), ('country_4_the_meadows_below', '266_the_meadows_below'),
         ('country_6_from_the_house', '267_from_the_house'), ('country_7_the_map', '268_the_map'),
         ('country_8_the_map_to_the_river', '269_the_map_to_the_river'), ('country_9_under_snow', '270_under_snow')]
SIZE = {}
for src_name, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src_name}.png'):
        Image.open(f'{SHOTS_IN}/{src_name}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)
    SIZE[dst] = Image.open(f'{ROOT}/shots/{dst}.jpg').size

E = lambda t: html.escape(t, quote=False)
TREE = '../decisions/the-land-round-the-valley.html'

T60 = 'A rule for sickness, with its switch'
T61 = 'The country round the valley'
M61 = 'STEP 61 · VERSION 0.0.4 EXTENDED · 25 DECEMBER 2026'
S61 = ("The valley is now the middle one of nine squares, and the land goes on past its edge: hills, woods, the creek and the "
       "road. A map shows the country from the creek's head to the river. Nothing can be done out there yet.")


def fig(name, alt, cap):
    w, h = SIZE[name]
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="{w}" height="{h}" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e61 = f'''<article class="log-entry" id="step61"><span class="meta">{M61}</span><h3>{E(T61)}</h3>
<p class="why"><strong>How we got here.</strong> The valley was the whole world: 768 m square, with sky past the last hillside. The creek had 32 km² of hills above it, as a number. Families came "up from the river towns" and wagons from Haldane, and none of it was anywhere. On 22 December the owner, from the Los Angeles County map: "those valleys and canyons that become reservoirs ... they exist in 1824." <a href="../design/plan-1828.html">A plan for 1828</a> was written from that. Asked on 24 December whether to start on its first step, he said "Yes." And of the hills: "Yes make up the hills. However using real terrain should be a future feature and we have shown the path with Open Street Maps." See <a href="{TREE}">the decision tree</a>.</p>
<p class="planned">Planned, from the plan: "The region record (nine zones and the sketch). The land drawn beyond the valley's edge, plainly: ground and woods. A map in the side panel. Nothing to do out there yet." The valley must play exactly as it did, and a saved game must play on from where it was.</p>
<ul>
<li><strong>Nine squares.</strong> The valley is the middle one, and the only one lived in. The eight round it are land: 2.3 km across in all. Each has a name on the map and nothing in it.</li>
<li><strong>The hills ease into uplands.</strong> Inside the valley the hillsides climb at one slope. Carried on, that would be a wall 127 m high a kilometre out. Beyond the edge the slope eases off into broad hills and hollows. A kilometre west of the creek the land stands at 96 m.</li>
<li><strong>The creek comes from somewhere and goes somewhere.</strong> Above the valley there is a flat, and then the floor closes in toward the narrows. Below it the creek runs through a narrow quick reach and out into wide, low meadows. These are the places the plan's later steps are for. Nothing is at any of them yet.</li>
<li><strong>The road goes on</strong> from both ends of the valley's own, once that is cut. It keeps to the foot of the hill, above the ground the creek floods.</li>
<li><strong>Beyond the nine squares, a sketch</strong>, kept as lines and places and not as ground: the creek from its head, 6 km north, to the river, 7 km south; the line of its watershed; the road to Carrow and to Haldane; the hill farms, the river towns, the county seat. Each place has a distance and a way to it.</li>
<li><strong>The view goes out over it.</strong> It moves across the eight squares and draws back to 950 m. Before, it stopped at 460. Past the nine squares the ground goes on to the haze, so the view never comes to an edge.</li>
<li><strong>A map</strong> in the Land section, at two scales: the nine squares, and the country from the creek's head to the river.</li>
<li><strong>It can be turned off.</strong> The Game section has a box, "Draw the land round the valley". Unticked, the view keeps to the valley as before.</li>
</ul>
<div class="shots">{fig('263_the_valley_alone', 'The valley from as far back as the view went before, with the land beyond not drawn: the ground stops at the valley edge and there is sky past it', '2 October 1826, the valley of 1826. As far back as the view went before, with the land beyond not drawn. This is what the game looked like until now.')}{fig('264_the_same_view', 'The same view with the land drawn: hills and woods carry on past the valley edge on every side, and the creek and the road go on to the north', 'The same view with the land drawn.')}</div>
<div class="shots">{fig('265_the_country', 'Drawn back to 950 m: the valley is a patch of fields in the middle of wooded hills, with the creek and the road running through it from top to bottom', 'Drawn back as far as the view now goes. The pale patches are the families\' fields and mown ground. Nobody lives outside them.')}{fig('266_the_meadows_below', 'Looking south down the creek below the valley: the creek winds out into a wide green floor with the road along the foot of the hill to the left', 'Below the valley, looking south: the creek comes out of its quick reach into the meadows, with the road at the foot of the hill.')}</div>
<p><strong>From the house.</strong> Most of the game is played close in. There the difference is the skyline: hills where the sky used to begin.</p>
<div class="shots">{fig('267_from_the_house', 'The Hales\' cabin and barn seen from close by, with wooded hills going on behind them to a hazy skyline', 'From the Hales\' house, as the game is played.')}{fig('270_under_snow', 'The country under snow on a January afternoon: white hills dotted with trees, the frozen creek and the road as faint lines', '20 January 1827, three in the afternoon. The snow lies on all of it, and the creek is frozen above and below the valley as it is in it.')}</div>
<p><strong>The map.</strong> "Round the valley" shows the nine squares to scale: the creek, the valley floor where it widens, the road, and the houses, the Hales' in gold. "To the river" shows the creek from its head to the river, the line of its watershed, and the road's two ends. Nothing on it can be pressed yet.</p>
<div class="shots">{fig('268_the_map', 'The Land section with a map of nine squares: the valley in the middle in gold, the creek in blue and the road in tan running north to south, the meadows below shown as a wider green band', 'The nine squares. These two pictures are taken in a taller window than the rest. At 1280 by 720 the map is there and is scrolled to.')}{fig('269_the_map_to_the_river', 'The Land section with a map of the country: the watershed as a dashed outline north of the valley, the creek running down to the river, the road going north-west to Carrow and south-east to Haldane', 'The country, from the creek\'s head to the river. The watershed\'s line encloses 32 km², the number the creek\'s flow has always been worked from.')}</div>
<div class="result"><strong>Measured:</strong> Checks: 1,236 before, 1,255 after, all passing. <strong>The valley is not changed.</strong> Its ground was compared at 3,721 points with a valley that has no country round it, and is the same at every one, to the last digit. Three unattended runs made before this step were made again after it, and each ended exactly as before: the owner's valley a year on, and the hungry winter both ways. A save holds nothing of the country, so an old game loads into it and plays on. <strong>What it adds to draw:</strong> 271,394 triangles and 5 draws: 108,144 of ground, and nearly all the rest 9,520 trees. It is made once when the game starts: 1.1 seconds here, on the workspace's two slow cores.</div>
<div class="why"><strong>Not done, and known:</strong> nothing can be done out there. The sites come next. <strong>The frame time on the owner's MacBook Air is not measured.</strong> The plan asks for it, and it can only be done on that machine. The Game section has a button, "Measure the drawing": six seconds from where the view is, with the land hidden and then drawn, and it says both. The workspace has no graphics card and draws in software, about half a second to a frame with the land or without, and two runs differed from each other by as much as the land costs. Those numbers are no guide to a real machine and are not given as one. Travellers still appear at the valley's edge and vanish at the other. The road beyond is only drawn. The creek, the river and the county have no names (for the creek, see the correction in the field notes below). Haldane and Carrow are placeholders. All of those are the owner's to give.</div>
</article>'''

n61 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the country round the valley (19, new); 1,255 in all. The drawing's own, which need the scene: 17, none failed. The title screen's own: 39, none failed.</p>
<p><strong>What they show</strong></p><ul>
<li>The region is nine squares of 768 m. One is lived in. They are the squares the 1955 pack had already named.</li>
<li>Inside the valley the ground, the creek's line and the distance to it are exactly what they are with no country.</li>
<li>Across the valley's edge the ground carries on with no step: two centimetres out it differs by 6 mm at the most.</li>
<li>The creek has its bed through all nine squares and falls 23 m across them.</li>
<li>Below the valley the floor is 204 m wide either side of the creek, against 34 in it. A hundred metres from the creek the meadow is a metre above the banks.</li>
<li>The watershed's line encloses 32.0 km². The road's two ends are the towns the road's own rules name.</li>
<li>Before the valley's road is cut, no road goes on beyond it. In the valley of 1826 it does, from both ends.</li>
<li>A save holds nothing of the country. Every house stands inside the valley.</li>
<li>As drawn: no place in the far ground has two heights. Where fine squares lie against coarse ones, nothing hangs open. That check fails when the fix is taken out.</li>
<li>The road lies on the ground as drawn. No far tree stands in the valley or in the creek.</li>
<li>With the land not drawn, the view is brought back inside the valley and keeps to it.</li>
</ul>
<div class="why"><strong>What looking caught that the checks didn't</strong><ul>
<li><strong>The creek was a row of puddles.</strong> Its channel is 3.5 m wide, and the far ground was drawn in 16 m squares. The channel showed only where a corner happened to fall in it. The squares the creek runs through are now drawn as finely as the valley.</li>
<li><strong>The road could not be seen at all, and the far trees were black.</strong> Both were drawn inside out.</li>
<li><strong>The road was under the ground.</strong> It was laid at the true height of the land, and the coarse squares stand above that in places. It is now laid on the ground as drawn.</li>
<li><strong>The world still had an edge.</strong> Eight squares only moved it 768 m further off. Drawn back, the country was a table with sky past its rim. The ground now goes on to the haze. This was not in the plan.</li>
<li><strong>The creek had been given a name.</strong> The first draft of the record called it Hale's Creek. The game has never named it, and naming it is the owner's. It is "the creek" again. <em>Corrected at <a href="step-62.html">step 62</a>: the valley's own record has carried the name "Hale's Creek" since November, though nothing in the game shows it. Whether it is the creek's name is the owner's to say.</em></li>
<li><strong>Snow at midday is one white.</strong> On a clear January noon the hills cannot be made out from the door to the skyline. That is the valley's own snow, carried on. It is left as it is, and the picture above is taken at three in the afternoon.</li>
<li><strong>The map does not fit the panel at the pictures' size.</strong> It is under the claim's lines and scrolled to. On a bigger window it is all there.</li>
<li><strong>What can't be caught here.</strong> How fast it draws on a real machine, and whether the country looks like the country the owner has in mind. Both are his.</li>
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


ALT = "The valley seen from far back: a patch of fields among wooded hills that go on to the haze, with the creek and the road running through"
IMG61 = 'shots/265_the_country.jpg'


def go():
    write_step(61, 61, T60, T61, e61, n61,
               "Build log step 61: the country round the valley. Nine squares, the land drawn past the valley's edge, and a map from the creek's head to the river. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 60</p>', 'of 61</p>')
        if f == 'step-60.html':
            t = t.replace('<span>This is the latest build.</span>', f'<a href="step-61.html">Step 61: {E(T61)} →</a>')
        if t != s:
            open(p, 'w').write(t)
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step61"' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Steps)', lambda m: card(61, T61, M61, S61, IMG61, latest=True), s, count=1, flags=re.S)
        assert s2 != s
        assert '<div class="step-grid">' in s2
        s = s2.replace('<div class="step-grid">', '<div class="step-grid">' + card(61, T61, M61, S61, IMG61), 1)
        s = re.sub(r'· \d[\d,]* automated checks passing as of step \d+\.', '· 1,255 automated checks passing as of step 61.', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-61.html' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: card(61, T61, M61, S61, IMG61, latest=True, home=True), s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> The country round the valley: nine squares, the land drawn past the valley\'s edge, and a map from the creek\'s head to the river</li>'
               '<li><span class="badge next">Next</span> <a href="decisions/the-land-round-the-valley.html#the-sites-in-the-land-and-finding-them">The sites in the land, and finding them</a> (the next step of <a href="design/plan-1828.html">the plan for 1828</a>); '
               '<a href="decisions/memory-paths-and-a-director.html">more paths for the family</a>, as the owner strikes from and adds to the list; '
               '<a href="decisions/ways-to-play.html#can-the-valley-and-the-sow-both-be-kept">the hungry winter played by a person</a>; '
               'and <a href="decisions/sickness.html#how-often-should-it-come">sickness played by a person</a>, to see whether it comes about as often as it should</li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-61.html' not in s:
        rows = ('<tr><td><a href="log/step-61.html#field-notes">61</a></td><td>The country round the valley</td><td>the country round the valley (19, new): the nine squares, the valley\'s ground the same at 3,721 points as with no country, '
                'no step at its edge, the creek and the floor by the reach, the watershed, the road; and the drawing\'s own 17, which need the scene: no gaps in the far ground, the road on it, the view\'s bounds. '
                'Looking found the far creek drawn as a row of puddles, the road and the far trees inside out, and the world still with an edge</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + rows + s[i:]
        s = re.sub(r'<span class="badge done">\d[\d,]* checks passing</span>&nbsp; as of step [^<]*</p>',
                   '<span class="badge done">1,255 checks passing</span>&nbsp; as of step 61 · 25 December 2026</p>', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-61' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' The country round the valley (<a href="log/step-61.html">step 61</a>): nine squares, the land drawn past the valley\'s edge, and a map from the creek\'s head to the river. Nothing can be done out there yet.') + s[j:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap-forward.html'
    s = open(p).read()
    if 'step-61' not in s:
        old = "The high ground can feed the herd in summer or give hay for the winter, but not both.</p>"
        assert s.count(old) == 1
        s = s.replace(old, old + ('<p>The adjacent land is there to look at (<a href="log/step-61.html">step 61</a>): the valley is the middle one of nine squares, with the land drawn round it and a map of the country '
                                  'from the creek\'s head to the river. Below the valley the creek comes out into wide, low meadows. Nothing can be done out there yet; the sites in it come next.</p>'), 1)
        s = s.replace('<p class="meta-line">Later</p></article><article><h4>The 1826 wagon trail', '<p class="meta-line">The land: step 61. Its use: from 1828</p></article><article><h4>The 1826 wagon trail', 1)
        open(p, 'w').write(s)
    # The water volume's table (section 14), the row on watershed boundaries: the line is in the record and on the map now.
    p = f'{ROOT}/design/water-7.html'
    s = open(p).read()
    old = 'The creek has a catchment (its area turns rain and snowmelt into flow). It isn&#x27;t on a map: the game is one valley.'
    if old in s:
        s = s.replace(old, 'The creek has a catchment (its area turns rain and snowmelt into flow), and since step 61 the line of it is in the region record and on the map: 32 km² above the valley. It is a line on a sketch; the ground inside it is not made.', 1)
        open(p, 'w').write(s)
    print('step 61 written')


if __name__ == '__main__':
    go()
