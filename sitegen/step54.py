"""Step 54 on the site (24 Dec 2026): The valley so far. The owner's traits that emerge as time passes (22 Dec), built
first of the plan for 1828 on his "Yes to both. Go." (24 Dec): a page that reads the valley's own record back, and a
count of every answer the household has given. One-off: writes log/step-54.html, the build log and home cards, the home
page's status list, the field-notes row, step 53's next link, the step counts and the roadmap line.
Run once, then decisions.py, plan_1828.py, design.py, design_extra.py, paginate.py, footer.py and check_site.py.
Safe to run again."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('sofar_1_the_tile', '219_the_valley_so_far'), ('sofar_2_the_page', '220_the_page'),
         ('sofar_3_further_down', '221_further_down'), ('sofar_hard_3_further_down', '222_the_hales_say'),
         ('sofar_new_2_the_page', '223_the_first_morning')]
for src, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src}.png'):
        Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

Q1 = '"What I am thinking about is settlement traits that emerge as time passes."'
Q2 = '"Which traits?"'
Q3 = '"The meadows below should be a community decision unless the Hales turn out to be authoritarian."'
Q4 = '"Yes to both. Go."'
Q5 = '"Build deeper memory and options for the game."'

T54 = 'The valley so far'
M54 = 'STEP 54 · VERSION 0.0.4 EXTENDED · 24 DECEMBER 2026'
S54 = ("A page that reads the valley's own record back, each line with its date: how it began, how it decides, how it "
       "treats people, what it lives on, what it holds in common, what it has been through, what it knows. And a count of "
       "every answer the household has given.")
E = lambda t: html.escape(t, quote=False)


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e54 = f'''<article class="log-entry" id="step54"><span class="meta">{M54}</span><h3>{E(T54)}</h3>
<p class="why"><strong>How we got here.</strong> Back on the main game after three weeks, the owner wrote on 22 December: {E(Q1)} Claude's <a href="../design/plan-1828.html">plan for 1828</a> put a page of traits last of its five steps, noting that it needed nothing new and could come first. On 24 December he answered the plan. Of the traits he asked {E(Q2)}, and of the meadows below he said: {E(Q3)} Asked whether to build the traits page first and the made-up hills after it: {E(Q4)} The same afternoon he asked for more: {E(Q5)} This step is the first piece of that.</p>
<p class="planned">Planned: one page that says what the valley has become, in seven kinds, every line read from a record the game already keeps, with its date. Nothing chosen, nothing given as a reward, nothing new simulated. And a way to tell, from the record, a valley that decides together from one where the Hales have the say.</p>
<ul>
<li><strong>The page.</strong> A wide tile above the twelve sections says it in a few words ("since 1824 · 16 households · decides together"). It opens a page of its own, in two columns where there is room, and the game waits while it is open.</li>
<li><strong>Seven kinds.</strong> How it began: the founding households, the first agreement, who came under it. How it decides: the trail, the ditch, the township, the summer pasture, the schoolroom. How it treats people: what was asked of the household and what it answered, the terms on the old cabin, Reed's spot, Clark, raisings, strangers at the door, what each family thinks. What it lives on: the road and who has passed, the store, hay for coin, hay mown, cattle, the trades among the families. What it holds in common: the ways to the water, the trail and its mending, the ditch, the school site, the pasture, the schoolroom. What it has been through: sickness, floods, deaths, families that left. What it knows, and from whom.</li>
<li><strong>The reading.</strong> "How it decides" ends with one: the valley settles its common matters together, each family sees to its own, or the Hales have the say.</li>
<li><strong>A count of the household's answers.</strong> Until now only a child of six to fifteen kept a tally of how the household dealt with people, so a household without one kept no record at all. The valley now counts every answer itself: shared, traded fairly, kept to themselves, refused, hard terms. It is kept with the save. A save from before this step takes the fullest tally a child of the house kept. When another household carries on, the count stays with the estate and the new household starts its own.</li>
<li><strong>The test for "authoritarian".</strong> The valley reads as the Hales' say when their hard answers (refused, or hard terms) outnumber the open ones (shared, or traded fairly), and there are at least three. Keeping to themselves counts neither way. It is a number in the rules, and it is the owner's to change: see <a href="../decisions/the-land-round-the-valley.html#how-does-the-game-tell-that-the-hales-have-turned-out-author">the decision tree</a>.</li>
<li><strong>Found on the way.</strong> Asking the store for its book writes an empty one into a record that has none. The page reads the records themselves and changes nothing; a check compares the whole save before a read and after.</li>
</ul>
<p>The shots are from three games: the owner's own, saved on 11 December 1826 and played on through 1827 in step 53; a new game played unattended to October 1827 with every request answered the hard way where there was one; and the first morning of a new game.</p>
<div class="shots">{fig('219_the_valley_so_far', 'The side panel with the new tile, The valley so far, above the twelve sections', "15 October 1827 in the owner's game: the new tile above the twelve sections. Sixteen households, and a valley that decides together.")}{fig('220_the_page', 'The valley so far, the page: how it began, how it decides, what it lives on, what it holds in common', 'The page it opens. Every line has its date. In gold at the foot of "How it decides", the reading: the trail, the ditch, the summer pasture and the schoolroom were all settled together.')}</div>
<div class="shots">{fig('221_further_down', 'Further down the page: how it treats people, what it has been through, what it knows and from whom', 'Further down: how the valley treats people, ending with the count (shared 24, traded fairly 63, nothing refused) and what Thomas, twelve, is learning from it. Then what it has been through, and what it knows and from whom.')}{fig('222_the_hales_say', 'The same page in a valley where the household refused nearly everything: the Hales have the say', "18 October 1827 in the game played hard: refused 25 times, gave or traded fairly twice, and the valley reads as the Hales' say. The Whitcombs left in August. The thirteen families still there are all neutral.")}</div>
<div class="shots">{fig('223_the_first_morning', 'The valley so far on 1 March 1824: one household and one line', '1 March 1824, the first morning of a new game. One line under "How it began", and "Nothing yet" five times.')}</div>
<div class="result"><strong>Measured:</strong> Checks: 1,015 before, 1,062 with these 47, all passing. In the owner's 1827 valley the page is 41 lines and takes 1.4 ms to read (3.9 the first time); the tile's words take 0.09 ms and are read once a game day, so nothing is added to a frame. Unattended runs, each ending with no problems: a new game to 18 October 1827 played open-handed, and the same played hard; the owner's 1827 valley on to 14 October 1828, with a save loaded into a second game and both played on every ninety days. Played open-handed the household shared 29 times and traded fairly 14, and six families are friendly. Played hard it refused 25 times, and the page says so.</div>
<div class="why"><strong>Not done, and known:</strong> nothing acts on the reading yet (the meadows below will be the first thing to); dealing hard costs the Hales little, as the hard game shows; the journal keeps its last 200 lines, so what was only ever a journal line is not on the page; a save from before this step has no date for when its count began; a household that carries on after the Hales starts its count at nought. Next, from the owner's messages of 24 December: <a href="../decisions/memory-paths-and-a-director.html">more paths for the family, and a director</a> that brings them forward.</div>
</article>'''

n54 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the valley so far (47, new); 1,062 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>The seven kinds come in their order. A new game has one line, the day the Hales settled, and reads nothing into a valley of one household.</li>
<li>Reading the page changes nothing: the save is the same, character for character, before and after.</li>
<li>In a valley played to December 1826 the page has the first agreement with its date and who made it, the founding households each with its day, Reed's spot on the road and what he gave for it, the township and who laid it out, the ways to the water and the school site. Lines with a date come in order of date.</li>
<li>The reading follows the record: together when more common matters were settled together than apart, each to its own when not.</li>
<li>The test for the Hales' say: four hard answers against three open ones reads it; four against five does not; a household that only kept to itself does not; two hard answers in all are too few.</li>
<li>Every answer is counted, with a child in the house to watch or without one. Saved and loaded, the count stays. A save from before the step takes Thomas's tally.</li>
<li>A family that left is on the page with the day and the reason, and is no longer among the families asked what they think. A death is there with its day and its cause. The old cabin is there with the terms it was let on.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li><strong>The first test was wrong.</strong> It went by what the families think of the Hales: more hard turns than good on their records, and more families thinking badly than well. Its checks passed, on records made up for them. Then the game was played the hardest way to October 1827, and it read good turns 28, hard turns 16, and nobody wary. A family that comes to think badly of the Hales leaves the valley, so the families still there are neutral or better; and the school raising can't be declined, which gives every family good turns. The test now goes by the household's own answers.</li>
<li><strong>Dealing hard costs little.</strong> The same game: 25 refusals, one family gone, thirteen neutral, and the Hales no worse off. Nobody stays and remembers. It is on the list for the paths to come.</li>
<li><strong>The section was too small.</strong> The page was first a thirteenth section in the side panel. Forty lines in a pane 372 pixels wide could not be read at 1280 by 720, so it became a page of its own.</li>
</ul></div></section>'''


def write_step(n, prev_title, title, entry, notes, desc, next_html):
    base = open(f'{ROOT}/log/step-53.html').read()
    a = base.index('<main id="main">') + len('<main id="main">')
    b = base.index('</main>')
    pager = f'<nav class="pager" aria-label="Steps"><a href="step-{n - 1}.html">← Step {n - 1}: {prev_title}</a>{next_html}</nav>'
    main = f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of 54</p>{pager}{entry}{notes}{pager}</section>'
    page = base[:a] + main + base[b:]
    page = re.sub(r'<title>.*?</title>', f'<title>Settlement — Step {n}: {html.escape(title)}</title>', page, count=1)
    page = re.sub(r'<meta name="description" content="[^"]*">', f'<meta name="description" content="{html.escape(desc)}">', page, count=1)
    page = re.sub(r'<footer><span>SETTLEMENT / [^<]*</span>', f'<footer><span>SETTLEMENT / Step {n}: {html.escape(title)}</span>', page, count=1)
    open(f'{ROOT}/log/step-{n}.html', 'w').write(page)


def go():
    write_step(54, 'A summer pasture on the high ground', T54, e54, n54,
               "Build log step 54: The valley so far, a page that reads the valley's own record back in seven kinds, and a count of every answer the household has given. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 53</p>', 'of 54</p>')
        if f == 'step-53.html':
            t = t.replace('<span>This is the latest build.</span>', '<a href="step-54.html">Step 54: The valley so far →</a>')
        if t != s:
            open(p, 'w').write(t)
    img = 'shots/220_the_page.jpg'
    alt = "The valley so far: the page that reads the valley's record back, in the owner's game in October 1827"
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step54"' not in s:
        latest = (f'<a class="latest-card" href="log/step-54.html"><img src="{img}" alt="{html.escape(alt)}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 54 · latest</span><strong>{E(T54)}</strong><span class="step-meta">{M54}</span><span class="step-sum">{E(S54)}</span><span class="cta-text">Read step 54 →</span></span></a>')
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>All steps)', lambda m: latest, s, count=1, flags=re.S)
        assert s2 != s
        c54 = (f'<a class="step-card" id="step54" href="log/step-54.html"><img src="{img}" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 54</span>'
               f'<strong>{E(T54)}</strong><span class="step-meta">{M54}</span><span class="step-sum">{E(S54)}</span></a>')
        assert '<div class="step-grid">' in s2
        s = s2.replace('<div class="step-grid">', '<div class="step-grid">' + c54, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-54.html' not in s:
        latest = (f'<a class="latest-card" href="log/step-54.html"><img src="{img}" alt="{html.escape(alt)}" width="1280" height="720">'
                  f'<span><span class="step-no">Step 54</span><strong>{E(T54)}</strong><span class="step-meta">{M54}</span><span class="step-sum">{E(S54)}</span><span class="cta-text">Read step 54 →</span></span></a>')
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: latest, s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> The valley so far: the valley\'s own record read back in seven kinds, and a count of every answer the household has given</li>'
               '<li><span class="badge next">Next</span> <a href="decisions/memory-paths-and-a-director.html">More paths for the family, and a director</a> that brings them forward '
               '(decided 24 December); and <a href="decisions/the-land-round-the-valley.html">the land round the valley</a>, from 1828 '
               '(<a href="design/plan-1828.html">a plan for it</a> is written, and its first piece is this step)</li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-54.html' not in s:
        row = ('<tr><td><a href="log/step-54.html#field-notes">54</a></td><td>The valley so far</td><td>the valley so far (47, new); and three games read: '
               'the owner\'s through 1827, a new one played open-handed and the same played hard</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + row + s[i:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-54' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' The valley so far (<a href="log/step-54.html">step 54</a>): the valley\'s record read back, and a count of every answer the household has given.') + s[j:]
        open(p, 'w').write(s)
    print('step 54 written')


if __name__ == '__main__':
    go()
