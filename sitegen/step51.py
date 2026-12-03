"""Step 51 on the site (3 Dec 2026): carrying on as another family when the household dies (the owner's answer of
3 December). One-off: writes log/step-51.html, the build log and home cards, the home page's status list, the
field-notes row, step 50's next link, the step counts, and the roadmap rows. Reads the run's facts from
/tmp/carry51.json (written after looking at the render). Run once, then decisions.py, design.py, design_extra.py,
early_game.py, thinking_forward.py, paginate.py, footer.py and check_site.py. Safe to run again."""
import html, json, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
F = json.load(open('/tmp/carry51.json'))
SHOTS = [('carry_1_who_now', '199_who_do_you_follow_now'), ('carry_2_the_pratts_carry_on', '200_the_pratts_carry_on'),
         ('carry_3_the_household_now', '201_the_household_now'), ('carry_4_the_hales_place', '202_the_hales_graves'),
         ('carry_5_the_hales_card', '203_the_hales_all_gone'), ('carry_6_a_month_on', '204_a_month_on')]
for src, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src}.png'):
        Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

Q5 = '"No, not the end of the game. Select to take over another family. Or role."'
QL = ('"At some point the game will begin to detach from a feature family and focus more on building. Possibly utilizing one '
      'of the characters as the follow-point and having both game history and real historical progress influencing their '
      'decisions (as well as possibly the decision to NOT follow real historical progress and pave different paths, for example, '
      'building a rail-centric Los Angeles with evolved rails in the 1960\'s instead of focusing on building as many freeways...)"')

T51 = 'Carrying on as another family'
M51 = 'STEP 51 · VERSION 0.0.4 EXTENDED · 3 DECEMBER 2026'
S51 = ("When the last of the household dies, the valley asks who you follow now: a family in a house of its own, who "
       "become the household, or nobody, and you watch the valley go on. The dead keep their place and their graves.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e51 = f'''<article class="log-entry" id="step51"><span class="meta">{M51}</span><h3>{T51}</h3>
<p class="why"><strong>How we got here.</strong> In the owner\'s game the Hales died on 23 January 1826; the valley went on without them and he went back to a saved state ("Another reset point."). Asked whether that should be the end, he answered on 3 December: {html.escape(Q5, quote=False)} And further ahead: {html.escape(QL, quote=False)}</p>
<p class="planned">Planned: not an ending but a choice of who to follow; the family chosen to take the household\'s place in the game, whole; the dead to keep theirs.</p>
<ul>
<li><strong>The question.</strong> When the last of them dies the game pauses and the valley asks who you follow now: each family living in a house of its own, with a line about them (who they are, their home, their food and stock), or nobody, and you watch the valley go on. Families still camped while their cabins go up can\'t be followed yet; the valley asks again when one moves in. An older save with the household dead asks when it\'s loaded.</li>
<li><strong>Carrying on.</strong> The family becomes the household: their people, cabin and land, stores, coin and animals, their unfinished buildings as projects, and their dealings (what they were owed is owed to the household now). The families think of them as they thought of their neighbors; Jonas Reed the same.</li>
<li><strong>What the dead leave.</strong> Their place stays as they left it: their house and buildings, their graves by the house, their card among the neighbors ("all gone"), their claim abandoned, their coin. The family carrying on takes in their animals and their hay, food and firewood. What was agreed with them ends: what they owed or were owed, Reed\'s tenth of his takings, rent on what they leased out. A family come late can winter in their empty cabin, with nobody to ask rent.</li>
<li><strong>Said of the household now.</strong> What the game says of "the Hales" it says of whoever the household is ("the Pratts\' barn"); what happened before stays as it happened. Who speaks for the household is the eldest man living, else the eldest grown woman.</li>
</ul>
<p>{F['run_intro']}</p>
<div class="shots">{fig('199_who_do_you_follow_now', 'The Hales are gone: the valley asks who you follow now, with a line about each family', F['cap199'])}{fig('200_the_pratts_carry_on', 'The Pratts carry on', F['cap200'])}</div>
<div class="shots">{fig('201_the_household_now', 'The Household section: the Pratts', F['cap201'])}{fig('202_the_hales_graves', "The Hales' graves by their house", F['cap202'])}</div>
<div class="shots">{fig('203_the_hales_all_gone', "The Hales' card among the neighbors: all gone", F['cap203'])}{fig('204_a_month_on', 'Five weeks on with the Pratts', F['cap204'])}</div>
<div class="result"><strong>Measured:</strong> Checks: 937 before, 967 with these 30, all passing. {F['measured']}</div>
<div class="why"><strong>Not done, and known:</strong> "or role" (the owner hasn\'t said which: Reed\'s store, the school, the valley itself?); the game that leaves the family to follow the building of the place, with real history and paths it didn\'t take; what becomes of the dead family\'s land (heirs, the county, a sale); moving into their better house; choosing a family later after choosing to watch.</div>
</article>'''

n51 = f'''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> carrying on as another family (30, new). 967 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>While the families are still camped, there\'s nobody to follow yet; when the Pratts move into their cabin the valley asks again, and they can be followed.</li>
<li>The last of the Hales dies: the game pauses and the question comes, a choice for each family in a house of its own and one to watch, each with a line about them; only an answer offered is taken.</li>
<li>Carrying on as the Pratts: Ezra, Hannah, Samuel and Lydia are the household; their buildings are the household\'s and home is their cabin; they\'re not a neighbor any more, and they don\'t arrive in the valley a second time.</li>
<li>The Hales\' place stays as they left it, with their graves; their claim lies abandoned; their cows and hay come to the Pratts; the Pratts\' coin is the purse and the Hales\' stays theirs.</li>
<li>What the Hales owed or were owed ends with them; what a family owed the Pratts is owed to the household; Reed\'s tenth ends; the families think of the Pratts as they thought of their neighbors.</li>
<li>"The Hales" in what the game says is the Pratts now ("the Pratts\' barn", "warm toward the Pratts"), and "the Beddows household\'s barn" for a family named that way; Ezra speaks for them.</li>
<li>A family come late winters in the Hales\' empty cabin with nobody to ask rent; saved and loaded, all of it stays; with nobody followed the valley goes on; an older save with the household gone asks when it\'s loaded.</li>
<li>With the water barrel near full nobody goes for two litres; a store over-full takes nothing more from a trip and loses nothing.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn\'t</strong><ul>
{F['caught']}
</ul></div></section>'''


def write_step(n, prev_title, title, entry, notes, desc, next_html):
    base = open(f'{ROOT}/log/step-50.html').read()
    a = base.index('<main id="main">') + len('<main id="main">')
    b = base.index('</main>')
    pager = f'<nav class="pager" aria-label="Steps"><a href="step-{n - 1}.html">← Step {n - 1}: {prev_title}</a>{next_html}</nav>'
    main = f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of 51</p>{pager}{entry}{notes}{pager}</section>'
    page = base[:a] + main + base[b:]
    page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step {n}: {html.escape(title)}</title>', page, count=1)
    page = re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{html.escape(desc)}">', page, count=1)
    page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', f'<footer><span>SETTLEMENT / Step {n}: {html.escape(title)}</span>', page, count=1)
    open(f'{ROOT}/log/step-{n}.html', 'w').write(page)


def go():
    write_step(51, 'Learning from what they see', T51, e51, n51,
               "Build log step 51: when the last of the household dies, the valley asks who you follow now; the family you choose becomes the household, and the dead keep their place and their graves. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 50</p>', 'of 51</p>')
        if f == 'step-50.html':
            t = t.replace('<span>This is the latest build.</span>', '<a href="step-51.html">Step 51: Carrying on as another family →</a>')
        if t != s:
            open(p, 'w').write(t)
    img = 'shots/199_who_do_you_follow_now.jpg'
    alt = "The Hales are gone: the valley asks who you follow now, with a line about each family"
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step51"' not in s:
        latest = (f'<a class="latest-card" href="log/step-51.html"><img src="{img}" alt="{alt}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 51 · latest</span><strong>{T51}</strong><span class="step-meta">{M51}</span><span class="step-sum">{html.escape(S51, quote=False)}</span><span class="cta-text">Read step 51 →</span></span></a>')
        s = re.sub(r'<a class="latest-card".*?</a>(?=<h3>All steps)', lambda m: latest, s, count=1, flags=re.S)
        c51 = (f'<a class="step-card" id="step51" href="log/step-51.html"><img src="{img}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 51</span>'
               f'<strong>{T51}</strong><span class="step-meta">{M51}</span><span class="step-sum">{html.escape(S51, quote=False)}</span></a>')
        s = s.replace('<div class="step-grid">', '<div class="step-grid">' + c51, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-51.html' not in s:
        latest = (f'<a class="latest-card" href="log/step-51.html"><img src="{img}" alt="{alt}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 51</span><strong>{T51}</strong><span class="step-meta">{M51}</span><span class="step-sum">{html.escape(S51, quote=False)}</span><span class="cta-text">Read step 51 →</span></span></a>')
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: latest, s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> Carrying on as another family when the household dies, or watching the valley go on</li>'
               '<li><span class="badge next">Next</span> What the first two years are missing: <a href="decisions/the-first-two-years.html">the owner\'s pick</a>; '
               'and <a href="decisions/carrying-on.html">"or role"</a></li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-51.html' not in s:
        row = ('<tr><td><a href="log/step-51.html#field-notes">51</a></td><td>Carrying on as another family</td><td>carrying on as another family (30, new); '
               'and outside the checks: the 1827 valley played on as the Pratts from 1 November to 5 December 1827, and soaks with the household ending (carried on as a family, and watched)</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + row + s[i:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-51' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' Carrying on when the household dies (<a href="log/step-51.html">step 51</a>): the owner, 3 December, "No, not the end of the game. Select to take over another family. Or role."') + s[j:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap-forward.html'
    s = open(p).read()
    if 'leaves the family to follow the place' not in s:
        art = ('<article><h4>A game that leaves the family to follow the place</h4><p class="quote">' + html.escape(QL.strip('"'), quote=False).join(['\u201c', '\u201d']) + '</p>'
               '<p>Said on 3 December, answering whether the household dying should end the game. The first step toward it is built: '
               'when the household dies the player carries on as another family, or watches the valley go on (<a href="log/step-51.html">step 51</a>). '
               'Shaping the game now: what the game says of the household it says of whoever the household is, not of the Hales, and the place a family '
               'leaves keeps its own record, so a game that follows the place rather than a family has a history to work from.</p><p class="meta-line">Later</p></article>')
        k = s.rindex('</article>') + len('</article>')
        s = s[:k] + art + s[k:]
        open(p, 'w').write(s)
    print('step 51 written')


if __name__ == '__main__':
    go()
