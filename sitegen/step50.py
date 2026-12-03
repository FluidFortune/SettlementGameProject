"""Step 50 on the site (3 Dec 2026): learning from what they see (the owner's answers of 3 December).
One-off: writes log/step-50.html, the build log and home cards, the home page's status list, the field-notes row,
step 49's next link, the step counts, and the roadmap rows. Reads the run's facts from /tmp/looking50.json (written
after looking at the render). Run once, then decisions.py, design.py, design_extra.py, early_game.py,
thinking_forward.py, paginate.py, footer.py and check_site.py. Safe to run again."""
import html, json, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
F = json.load(open('/tmp/looking50.json'))
SHOTS = [('looking_1_learning', '196_what_the_whitlocks_are_learning'), ('looking_2_journal', '197_learned_from_each_other'),
         ('looking_3_what_they_built', '198_the_whitlocks_meadow')]
for src, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src}.png'):
        Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

Q2 = '"They should do what they see and hopefully come with knowledge which they also share."'
Q3 = ('"The more \'well\' the others think of the Hales, the more likely they should be to copy things they do, although other '
      'pre-knowledge factors and community relationships can also deepen their learning and understanding."')

T50 = 'Learning from what they see'
M50 = 'STEP 50 · VERSION 0.0.4 EXTENDED · 3 DECEMBER 2026'
S50 = ("Families learn all year, from the day they come, from what they see: the Hales' ways most when they think well of them, "
       "each other's faster when they're close. Newcomers bring knowledge of their own, and the others learn it from them.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e50 = f'''<article class="log-entry" id="step50"><span class="meta">{M50}</span><h3>{T50}</h3>
<p class="why"><strong>How we got here.</strong> Two of the open questions the owner answered on 3 December. On newcomers: {html.escape(Q2, quote=False)} On copying the Hales: {html.escape(Q3, quote=False)} Until now a family copied a root cellar or a rain barrel only at the spring reckoning, after its first winter, with a flat chance if it thought well enough of whoever had one (<a href="step-34.html">step 34</a>).</p>
<p class="planned">Planned: learning that happens all year, from the day a family comes, from what it sees; faster the better it thinks of whoever shows the way, and the closer they are; helped by what it already knows; and knowledge that comes up the road with the newcomers and spreads.</p>
<ul>
<li><strong>Looking around.</strong> Once a week each family looks around. For each practice it doesn't know (a bigger store of food, a bigger garden, a field, the woodpile started in August, more hay than they think they'll need, a root cellar, a rain barrel, a meadow), the best example it can see adds to its understanding; when that's full, it has learned it, and the journal says from whom. A family's own troubles still teach it at the spring reckoning, after a winter.</li>
<li><strong>The Hales.</strong> Everyone sees what the Hales do: their root cellar, rain barrel or meadow, a woodpile big by autumn, a full larder, hay to spare in the fall, a garden bigger than theirs. How much a family takes from them follows how well it thinks of them: nothing if it resents them, about two-thirds as much as from a close neighbor when neutral, half as much again when warm, and then the Hales show them how. A family that learns from the Hales thinks a little the better of them.</li>
<li><strong>Each other.</strong> Other families are seen within 400 m, and the ones they came with or are close to wherever they are. Families who came together start close; helping raise each other's cabins, sharing food and dealing in hay bring them closer; close families show each other how, twice as fast.</li>
<li><strong>What they know already.</strong> Farmers take up farm work half as fast again, and cattle hands hay work; knowing something close to it (a root cellar and a full larder, a big garden and a field, a meadow and more hay) a quarter faster. In their first year they take things up at half the pace: the first year stays hard.</li>
<li><strong>What newcomers bring.</strong> The Whitlocks a big garden, the Kembles a root cellar, the Fosses a meadow and a full larder, the Pells a field, the Merrows and the Lathams the woodpile started in August, the Tuttles a rain barrel, the Orcutts a full larder, the Holbrooks a meadow and more hay, Clark Beddows more hay. They do it from the start, and the others learn it from them.</li>
<li><strong>On their card</strong> in the Neighbors section: what they came knowing, what they've learned and from whom, what they're learning now (a little, about half, nearly) and from whom, and who they're close to.</li>
</ul>
<p>{F['run_intro']}</p>
<div class="shots">{fig('196_what_the_whitlocks_are_learning', "The Whitlocks' entry in the Neighbors section: what they came knowing and what they're learning, from whom", F['cap196'])}{fig('197_learned_from_each_other', 'The Journal: families learning from each other', F['cap197'])}</div>
<div class="shots">{fig('198_the_whitlocks_meadow', "The Whitlocks' meadow, laid down in the spring, and its card", F['cap198'])}</div>
<div class="result"><strong>Measured:</strong> Checks: 922 before, 937 with these 15, all passing. {F['measured']}</div>
<div class="why"><strong>Not done, and known:</strong> the Hales learn nothing from the newcomers yet (a smith's or a carpenter's ways); knowledge doesn't leave with a family that goes; nobody teaches badly or learns it wrong. A family takes in everything it sees at once, a little of each, and every family looks around on the same day of the week, so the journal brings several at once.</div>
</article>'''

n50 = f'''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> learning from what they see (15, new); families learn (15, changed: the root cellar now seen week by week). 937 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>The Kembles come knowing a root cellar, the Fosses a hay meadow and a full larder, the Dunnings nothing; the Kembles' card says so, and the Fosses forage before their larder runs low from the start.</li>
<li>A family resentful of the Hales copies nothing of theirs; neutral, 0.73 as much; warm, 1.55. Thinking warmly of them, the Dunnings are shown how to set a rain barrel; resentful, they won't learn it from them.</li>
<li>What they know helps (the Whitlocks, who keep a big garden, take up a field faster than the Kembles), and so does skill; a root cellar known helps with keeping food, and in their first year they take things up at half the pace.</li>
<li>Shown by the Fosses they came with, the Whitlocks learn to lay down a meadow in 14 weeks; on the way their card says how far and from whom; the journal says so; and they mean to lay one down. A family that isn't close takes longer, or doesn't see it.</li>
<li>A hay deal brings two families closer, both ways; the families who came together start close. Saved and loaded, what they're learning and who they're close to stay.</li>
<li>The Pratts take up the Hales' root cellar, seen week by week (17 weeks), where they used to copy it at the spring reckoning.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
{F['caught']}
</ul></div></section>'''


def write_step(n, prev_title, title, entry, notes, desc, next_html):
    base = open(f'{ROOT}/log/step-49.html').read()
    a = base.index('<main id="main">') + len('<main id="main">')
    b = base.index('</main>')
    pager = f'<nav class="pager" aria-label="Steps"><a href="step-{n - 1}.html">← Step {n - 1}: {prev_title}</a>{next_html}</nav>'
    main = f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of 50</p>{pager}{entry}{notes}{pager}</section>'
    page = base[:a] + main + base[b:]
    page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step {n}: {html.escape(title)}</title>', page, count=1)
    page = re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{html.escape(desc)}">', page, count=1)
    page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', f'<footer><span>SETTLEMENT / Step {n}: {html.escape(title)}</span>', page, count=1)
    open(f'{ROOT}/log/step-{n}.html', 'w').write(page)


def go():
    write_step(50, 'Grass that grows back', T50, e50, n50,
               "Build log step 50: families learn all year from what they see, the Hales' ways most when they're well thought of, each other's faster when they're close; newcomers bring knowledge of their own. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 49</p>', 'of 50</p>')
        if f == 'step-49.html':
            t = t.replace('<span>This is the latest build.</span>', '<a href="step-50.html">Step 50: Learning from what they see →</a>')
        if t != s:
            open(p, 'w').write(t)
    img = 'shots/196_what_the_whitlocks_are_learning.jpg'
    alt = "The Whitlocks' entry in the Neighbors section: what they came knowing and what they're learning, from whom"
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step50"' not in s:
        latest = (f'<a class="latest-card" href="log/step-50.html"><img src="{img}" alt="{alt}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 50 · latest</span><strong>{T50}</strong><span class="step-meta">{M50}</span><span class="step-sum">{html.escape(S50, quote=False)}</span><span class="cta-text">Read step 50 →</span></span></a>')
        s = re.sub(r'<a class="latest-card".*?</a>(?=<h3>All steps)', lambda m: latest, s, count=1, flags=re.S)
        c50 = (f'<a class="step-card" id="step50" href="log/step-50.html"><img src="{img}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 50</span>'
               f'<strong>{T50}</strong><span class="step-meta">{M50}</span><span class="step-sum">{html.escape(S50, quote=False)}</span></a>')
        s = s.replace('<div class="step-grid">', '<div class="step-grid">' + c50, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-50.html' not in s:
        latest = (f'<a class="latest-card" href="log/step-50.html"><img src="{img}" alt="{alt}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 50</span><strong>{T50}</strong><span class="step-meta">{M50}</span><span class="step-sum">{html.escape(S50, quote=False)}</span><span class="cta-text">Read step 50 →</span></span></a>')
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: latest, s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> Learning from what they see: the Hales\' ways most when they\'re well thought of; newcomers\' knowledge shared</li>'
               '<li><span class="badge next">Next</span> Carrying on as another family when the household dies; '
               'then what the first two years are missing: <a href="decisions/the-first-two-years.html">the owner\'s pick</a></li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-50.html' not in s:
        row = ('<tr><td><a href="log/step-50.html#field-notes">50</a></td><td>Learning from what they see</td><td>learning from what they see (15, new), families learn (changed); '
               'and outside the checks: the 1827 valley played from November 1827 to July 1828, and soaks with a player (four years of a new world, a year from the 1827 valley)</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + row + s[i:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-50' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' Learning from what they see (<a href="log/step-50.html">step 50</a>): the owner, 3 December, "They should do what they see and hopefully come with knowledge which they also share."') + s[j:]
        open(p, 'w').write(s)
    print('step 50 written')


if __name__ == '__main__':
    go()
