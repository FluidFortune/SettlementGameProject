"""Step 53 on the site (3 Dec 2026): a summer pasture on the high ground (the owner's words of 3 December). One-off: writes
log/step-53.html, the build log and home cards, the home page's status list, the field-notes row, step 52's next link, the
step counts, and the roadmap rows. Reads the run's facts from /tmp/pasture53.json (written after looking at the render).
Run once, then decisions.py, design.py, design_extra.py, early_game.py, thinking_forward.py, paginate.py, footer.py and
check_site.py. Safe to run again. Who minds the herd stays open here: the owner is thinking about it."""
import html, json, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
F = json.load(open('/tmp/pasture53.json'))
SHOTS = [('pasture_1_the_proposal', '211_the_proposal'), ('pasture_2_the_high_ground', '212_the_high_ground'),
         ('pasture_3_the_herd_up', '213_the_herd_goes_up'), ('pasture_4_minding_the_herd', '214_minding_the_herd'),
         ('pasture_5_july', '215_july_on_the_high_ground'), ('pasture_6_the_hay_in', '216_the_hay_in'),
         ('pasture_7_the_herd_comes_down', '217_the_herd_comes_down')]
for src, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src}.png'):
        Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

Q1 = ('"On the hay issue...I think we\'ll set up a pasture in the highlands that gets grazed by the animals for 1827 as families '
      'arrive. Perhaps too this could be where the second plot of land comes into play. Wild grass pasture that eventually becomes '
      'agricultural land."')
Q2 = '"We should start it in the uplands"'
Q3 = '"Summer pasture."'

T53 = 'A summer pasture on the high ground'
M53 = 'STEP 53 · VERSION 0.0.4 EXTENDED · 3 DECEMBER 2026'
S53 = ("The families with cattle set aside the high ground beyond the lots as common summer pasture: the valley's herd goes up "
       "in May and comes down in October, minded by turns, and the grass by the houses is left standing.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e53 = f'''<article class="log-entry" id="step53"><span class="meta">{M53}</span><h3>{html.escape(T53, quote=False)}</h3>
<p class="why"><strong>How we got here.</strong> Step 49 made the grass a limit: haying and grazing take no more than a summer grows, and the cattle eat the grass nearest the house first. On 3 December the owner wrote: {html.escape(Q1, quote=False)} Asked where and how: {html.escape(Q2, quote=False)} and {html.escape(Q3, quote=False)} Who minds the herd up there is still open: the owner is thinking about it.</p>
<p class="planned">Planned: from 1827, as the families come with their cattle, a summer pasture of wild grass on the valley\'s high ground, the herd up in May and down in October, so the grass by the houses is left for hay.</p>
<ul>
<li><strong>The proposal.</strong> On 25 April 1827 (each spring to the end of August, once a family has cattle), the head of the family with the most cattle and the others propose it. The household says whether its cattle go up; the families\' go up either way. The player can change that later in the Animals section.</li>
<li><strong>Where.</strong> The high ground beyond the road\'s line, on the side of the creek with the most open grass: every 8 m patch of ground there that is clear of claims and lots (by the public-way gap), of buildings and of the road, taken as one piece. Its edge is marked with a dashed line and stakes. Lots laid out later, and claims redrawn, keep off it.</li>
<li><strong>The season.</strong> The herd goes up on 15 May and comes down on 15 October. Up there the cattle eat its grass, the ground nearest the gate first, and come back in June to what has grown again. Once it\'s eaten down they range the woods beyond it, as they did by the houses. Nobody mows the pasture: a pasture is grazed. The cows in milk come down each evening to be milked.</li>
<li><strong>Minding the herd.</strong> Until someone takes the herd on, the households with cattle up mind it by turns. Each day one sends its youngest hand of eight or older for three hours, and the turns fall by how much each household\'s cattle eat. A turn the household misses, the families with cattle up remember.</li>
<li><strong>What the player sees.</strong> The proposal; the Animals section (where the herd is, the grass standing, whose turn it is, the household\'s turns); the cow\'s card and a family\'s card; the Land section (the pasture and each summer\'s figures); the journal when the herd goes up, when the grass is eaten down, and when the herd comes down with the summer\'s figures; the herd on the high ground and the grass it has eaten down.</li>
<li><strong>Found on the way.</strong> The families reckoned their haying at 150 kg a stint everywhere; on the hillside a stint brings about 70, so they started too slowly. They now reckon by what their next stint will bring. The hay that\'s spare now counts a calf on the way (step 52). And a save now keeps every digit, so a loaded game plays on exactly as the one that saved it.</li>
</ul>
<p>{F['run_intro']}</p>
<div class="shots">{fig('211_the_proposal', 'The proposal: a summer pasture on the high ground', F['cap211'])}{fig('212_the_high_ground', 'The high ground staked out, with the Animals section', F['cap212'])}</div>
<div class="shots">{fig('213_the_herd_goes_up', 'The valley\'s herd up on the high ground in May', F['cap213'])}{fig('214_minding_the_herd', 'Ruth Hale minding the herd on the household\'s turn', F['cap214'])}</div>
<div class="shots">{fig('215_july_on_the_high_ground', 'The high ground in July, grazed', F['cap215'])}{fig('216_the_hay_in', 'The hay in on 1 October: the Stores', F['cap216'])}</div>
<div class="shots">{fig('217_the_herd_comes_down', 'The herd comes down on 15 October: the journal', F['cap217'])}</div>
<div class="result"><strong>Measured:</strong> Checks: 987 before, 1,008 with these 21, all passing. {F['measured']}</div>
<div class="why"><strong>Not done, and known:</strong> who minds the herd for the valley (open: the owner is thinking about it); the woods still feed whatever the pasture can\'t, at no cost, so the herd is never short; fences; driving the milk cows up and down as work. Next: the adjacent land, from about 1828, when it\'s plain the uplands won\'t carry the valley\'s hay: pasture first, farmland later, and where exploration and region building start.</div>
</article>'''

n53 = f'''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the summer pasture (19, new), a calf on the way (1, new), families reckoning their haying (1, new); 1,008 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>On 25 April 1827 the families with cattle propose it and ask about the Hales\' cattle. Every patch is beyond the road\'s line, on one side of the creek, and clear of every claim and lot. A proposer is named, stakes mark the edge, and nobody mows it.</li>
<li>On 15 May the valley\'s cattle go up. While the Hales haven\'t answered, theirs graze by the house; a family\'s card says its cattle are up on the summer pasture. Once the Hales answer, theirs go up too.</li>
<li>Ten days on, the herd has grazed the pasture and no grass by the houses, and it stands where it grazed that day. The turns go round by what each household\'s cattle eat, and the Hales\' turn goes to their youngest old enough (Ruth, nine). When a turn is missed, the families with cattle up think the less of the Hales.</li>
<li>When the pasture is eaten down, the herd finds next to nothing there and ranges the woods for the rest. Saved and loaded, it all stays. On 15 October the herd comes down with the summer\'s figures, and the cows graze by the house again until they come in for the winter. A claim staked on the pasture is refused, and the Land section names it.</li>
<li>A calf due in 40 days eats hay before the grass comes, so the hay that\'s spare drops by that much. A family whose next stint brings 69 kg plans three stints a day where reckoning 150 kg a stint planned one.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn\'t</strong><ul>
{F['caught']}
</ul></div></section>'''


def write_step(n, prev_title, title, entry, notes, desc, next_html):
    base = open(f'{ROOT}/log/step-52.html').read()
    a = base.index('<main id="main">') + len('<main id="main">')
    b = base.index('</main>')
    pager = f'<nav class="pager" aria-label="Steps"><a href="step-{n - 1}.html">← Step {n - 1}: {prev_title}</a>{next_html}</nav>'
    main = f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of 53</p>{pager}{entry}{notes}{pager}</section>'
    page = base[:a] + main + base[b:]
    page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step {n}: {html.escape(title)}</title>', page, count=1)
    page = re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{html.escape(desc)}">', page, count=1)
    page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', f'<footer><span>SETTLEMENT / Step {n}: {html.escape(title)}</span>', page, count=1)
    open(f'{ROOT}/log/step-{n}.html', 'w').write(page)


def go():
    write_step(53, 'Or a role: Jonas Reed\'s store', T53, e53, n53,
               "Build log step 53: a summer pasture of wild grass on the valley's high ground, the herd up from May to October, minded by turns. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 52</p>', 'of 53</p>')
        if f == 'step-52.html':
            t = t.replace('<span>This is the latest build.</span>', '<a href="step-53.html">Step 53: A summer pasture on the high ground →</a>')
        if t != s:
            open(p, 'w').write(t)
    img = 'shots/213_the_herd_goes_up.jpg'
    alt = "The valley's herd up on the summer pasture on the high ground in May 1827"
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step53"' not in s:
        latest = (f'<a class="latest-card" href="log/step-53.html"><img src="{img}" alt="{html.escape(alt)}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 53 · latest</span><strong>{html.escape(T53, quote=False)}</strong><span class="step-meta">{M53}</span><span class="step-sum">{html.escape(S53, quote=False)}</span><span class="cta-text">Read step 53 →</span></span></a>')
        s = re.sub(r'<a class="latest-card".*?</a>(?=<h3>All steps)', lambda m: latest, s, count=1, flags=re.S)
        c53 = (f'<a class="step-card" id="step53" href="log/step-53.html"><img src="{img}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 53</span>'
               f'<strong>{html.escape(T53, quote=False)}</strong><span class="step-meta">{M53}</span><span class="step-sum">{html.escape(S53, quote=False)}</span></a>')
        s = s.replace('<div class="step-grid">', '<div class="step-grid">' + c53, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-53.html' not in s:
        latest = (f'<a class="latest-card" href="log/step-53.html"><img src="{img}" alt="{html.escape(alt)}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 53</span><strong>{html.escape(T53, quote=False)}</strong><span class="step-meta">{M53}</span><span class="step-sum">{html.escape(S53, quote=False)}</span><span class="cta-text">Read step 53 →</span></span></a>')
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: latest, s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> A summer pasture on the high ground: the valley\'s herd up from May to October, minded by turns</li>'
               '<li><span class="badge next">Next</span> <a href="decisions/the-land-and-the-water.html">The adjacent land</a>, from about 1828: '
               'pasture first, farmland later, and where exploration starts</li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-53.html' not in s:
        row = ('<tr><td><a href="log/step-53.html#field-notes">53</a></td><td>A summer pasture on the high ground</td><td>the summer pasture (19), '
               'a calf on the way (1), reckoning the haying (1), all new; and the owner\'s game played through 1827, with and without the pasture</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + row + s[i:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-53' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' A summer pasture on the high ground (<a href="log/step-53.html">step 53</a>): the valley\'s herd up from May to October, minded by turns.') + s[j:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap-forward.html'
    s = open(p).read()
    if 'step-53' not in s:
        old = 'where further exploration starts to occur and region building starts."</p>'
        assert old in s
        s = s.replace(old, old + F['forward'], 1)
        open(p, 'w').write(s)
    print('step 53 written')


if __name__ == '__main__':
    go()
