"""Step 52 on the site (3 Dec 2026): or a role, Jonas Reed's store (the owner's answer of 3 December). One-off: writes log/step-52.html, the build log and home cards, the home page's status list, the
field-notes row, step 51's next link, the step counts, and the roadmap rows. Reads the run's facts from
/tmp/reed52.json (written after looking at the render). Run once, then decisions.py, design.py, design_extra.py,
early_game.py, thinking_forward.py, paginate.py, footer.py and check_site.py. Safe to run again."""
import html, json, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
F = json.load(open('/tmp/reed52.json'))
SHOTS = [('reed_1_or_jonas_reed', '205_or_jonas_reed'), ('reed_2_jonas_carries_on', '206_jonas_reed_carries_on'),
         ('reed_3_behind_the_counter', '207_behind_the_counter'), ('reed_4_the_household_now', '208_jonas_at_his_post'),
         ('reed_5_the_winter_at_the_store', '209_the_winter_at_the_store'), ('reed_6_the_counter_in_february', '210_the_counter_in_february')]
for src, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src}.png'):
        Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

QR = ('"yeah that makes sense, taking over Reed\'s store. In other words if the Hales all die, taking over and playing from '
      'Reed\'s perspective is an option. Or another future merchant\'s role (someone who hasn\'t entered the game yet, potentially '
      'a role we have not yet created within the game.)"')

T52 = 'Or a role: Jonas Reed\'s store'
M52 = 'STEP 52 · VERSION 0.0.4 EXTENDED · 3 DECEMBER 2026'
S52 = ("When the Hales are gone, Jonas Reed is one of the choices: the player keeps his store from his side of the "
       "counter, with his prices, his credit and his order from Haldane, while the valley trades there as before.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e52 = f'''<article class="log-entry" id="step52"><span class="meta">{M52}</span><h3>{html.escape(T52, quote=False)}</h3>
<p class="why"><strong>How we got here.</strong> Step 51 carried on as a family when the household dies; the owner had also said "Or role." Asked which, he answered on 3 December: {html.escape(QR, quote=False)}</p>
<p class="planned">Planned: Jonas Reed among the choices; playing him means keeping his store, while the valley goes on trading there as it did.</p>
<ul>
<li><strong>The choice.</strong> Once his post stands (he needs somewhere to live), the question when the household dies offers Jonas Reed with the families, with a line about the store: the flour and salt on its shelves, what\'s in the till, who owes him at harvest.</li>
<li><strong>Behind the counter.</strong> In the Stores section, his standing orders: prices (low, fair or dear: dear brings more in and costs the families\' good will, low the other way), credit (cash only, by each family\'s standing as he kept it, or open-handed, twice as far), and the order from the wagon to Haldane (half, the usual, half again), with the store\'s goods, its takings and its book.</li>
<li><strong>The till is the purse.</strong> The valley buys and sells at the store as before, travellers stop, the wagon is paid on the 1st, and the coin goes in and out of the household\'s purse. He keeps his own table from the store: the family\'s month, and a month more for himself and the animals he took in, topped up from the store\'s food and flour whenever it runs within a week of that.</li>
<li><strong>The store and the man.</strong> If the store isn\'t built yet, it\'s his own project beside the post. If Jonas dies, the store closes that day and the valley asks again; its record keeps him, buried by his post.</li>
<li><strong>Found on the way.</strong> The valley\'s lines were drawn from the household\'s place: the trail behind its lot, its side of the creek for new claims, a newcomer\'s lot no bigger than its own. With Jonas the household, a saved and loaded game refitted the families\' claims to his little lot. They\'re drawn from the founders\' place now, the Hales\', whoever the household is.</li>
</ul>
<p>{F['run_intro']}</p>
<div class="shots">{fig('205_or_jonas_reed', 'The Hales are gone: Jonas Reed at his store among the choices', F['cap205'])}{fig('206_jonas_reed_carries_on', 'Jonas Reed carries on', F['cap206'])}</div>
<div class="shots">{fig('207_behind_the_counter', 'Behind the counter: the store and its standing orders', F['cap207'])}{fig('208_jonas_at_his_post', 'Jonas Reed at his post: the Household section', F['cap208'])}</div>
<div class="shots">{fig('209_the_winter_at_the_store', 'The winter at the store: the journal', F['cap209'])}{fig('210_the_counter_in_february', 'Behind the counter in February', F['cap210'])}</div>
<div class="result"><strong>Measured:</strong> Checks: 967 before, 987 with these 20, all passing. {F['measured']}</div>
<div class="why"><strong>Not done, and known:</strong> another merchant\'s role, someone who hasn\'t come yet (later); Jonas keeps the store\'s books and orders, but serving at the counter takes none of his hours; choosing a family later, after choosing to watch, unless the valley was waiting for a cabin. Next: the upland summer pasture for 1827.</div>
</article>'''

n52 = f'''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> carrying on as Jonas Reed (20, new); 987 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>While his post is going up he can\'t be followed; once it stands, he\'s one of the choices, with a line about the store.</li>
<li>Carrying on as Jonas: the household is Jonas, at home in his post; the store stays open, its record keeping the goods and the book; the till is the purse; the Hales\' cows come to him; there\'s no buying from himself; what the Pratts owed him is owed to the household; "the Hales" in what the game says is "the Reed household".</li>
<li>A family buys a barrel of flour at the store and the coin comes into the purse; at dear prices it brings more and they think the less of him; cash only puts nothing on the book; open-handed goes twice as far; each order is kept and noted in the journal.</li>
<li>The wagon from Haldane comes on the 1st, paid from the till. With the larder bared, the next morning he takes from the store enough for the family\'s month and a month more, and the pigs and hens are fed. Saved and loaded, it all stays.</li>
<li>When Jonas dies the store closes that day and the valley asks again, without him; when a family is followed, the closed store\'s record keeps him and his buildings, and no household is in the valley twice.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn\'t</strong><ul>
{F['caught']}
</ul></div></section>'''


def write_step(n, prev_title, title, entry, notes, desc, next_html):
    base = open(f'{ROOT}/log/step-51.html').read()
    a = base.index('<main id="main">') + len('<main id="main">')
    b = base.index('</main>')
    pager = f'<nav class="pager" aria-label="Steps"><a href="step-{n - 1}.html">← Step {n - 1}: {prev_title}</a>{next_html}</nav>'
    main = f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of 52</p>{pager}{entry}{notes}{pager}</section>'
    page = base[:a] + main + base[b:]
    page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step {n}: {html.escape(title)}</title>', page, count=1)
    page = re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{html.escape(desc)}">', page, count=1)
    page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', f'<footer><span>SETTLEMENT / Step {n}: {html.escape(title)}</span>', page, count=1)
    open(f'{ROOT}/log/step-{n}.html', 'w').write(page)


def go():
    write_step(52, 'Carrying on as another family', T52, e52, n52,
               "Build log step 52: when the Hales are gone, the player can carry on as Jonas Reed and keep his store from behind the counter. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 51</p>', 'of 52</p>')
        if f == 'step-51.html':
            t = t.replace('<span>This is the latest build.</span>', '<a href="step-52.html">Step 52: Or a role: Jonas Reed\'s store →</a>')
        if t != s:
            open(p, 'w').write(t)
    img = 'shots/207_behind_the_counter.jpg'
    alt = "Behind the counter: Jonas Reed's store, its goods, takings and book, and his standing orders"
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step52"' not in s:
        latest = (f'<a class="latest-card" href="log/step-52.html"><img src="{img}" alt="{html.escape(alt)}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 52 · latest</span><strong>{html.escape(T52, quote=False)}</strong><span class="step-meta">{M52}</span><span class="step-sum">{html.escape(S52, quote=False)}</span><span class="cta-text">Read step 52 →</span></span></a>')
        s = re.sub(r'<a class="latest-card".*?</a>(?=<h3>All steps)', lambda m: latest, s, count=1, flags=re.S)
        c52 = (f'<a class="step-card" id="step52" href="log/step-52.html"><img src="{img}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 52</span>'
               f'<strong>{html.escape(T52, quote=False)}</strong><span class="step-meta">{M52}</span><span class="step-sum">{html.escape(S52, quote=False)}</span></a>')
        s = s.replace('<div class="step-grid">', '<div class="step-grid">' + c52, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-52.html' not in s:
        latest = (f'<a class="latest-card" href="log/step-52.html"><img src="{img}" alt="{html.escape(alt)}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 52</span><strong>{html.escape(T52, quote=False)}</strong><span class="step-meta">{M52}</span><span class="step-sum">{html.escape(S52, quote=False)}</span><span class="cta-text">Read step 52 →</span></span></a>')
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: latest, s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> Or a role: carrying on as Jonas Reed at his store, from behind the counter</li>'
               '<li><span class="badge next">Next</span> A summer pasture in the uplands for 1827, the valley meadows left for hay; '
               'then <a href="decisions/the-land-and-the-water.html">the adjacent land</a> from about 1828</li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-52.html' not in s:
        row = ('<tr><td><a href="log/step-52.html#field-notes">52</a></td><td>Or a role: Jonas Reed\'s store</td><td>carrying on as Jonas Reed (20, new); '
               'and outside the checks: the 1827 valley played on as Jonas Reed from 1 November 1827 to February 1828, and soaks with the store kept by the player</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + row + s[i:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-52' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' Or a role (<a href="log/step-52.html">step 52</a>): carrying on as Jonas Reed, at his store, when the Hales are gone.') + s[j:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap-forward.html'
    s = open(p).read()
    if 'region building starts' not in s:
        old = "Already shaping the game: the Hales' starting lot shrank from 30 acres to 7.5, so the middle of the valley stays open for growth (step 23).</p>"
        assert old in s
        add = (old + '<p>The owner, 3 December: first a summer pasture of wild grass in the valley\'s uplands for 1827; then "maybe 1828 as it becomes clear '
               'that the uplands will not support long-term hay needs, that is where the adjacent land starts to come into play." And: "This could also be '
               'where further exploration starts to occur and region building starts."</p>')
        s = s.replace(old, add, 1)
        open(p, 'w').write(s)
    print('step 52 written')


if __name__ == '__main__':
    go()
