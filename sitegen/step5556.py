"""Steps 55 and 56 on the site (24 Dec 2026): the director with its first two paths, and the experimental link to a
language model. From the owner's messages of that day ("Build deeper memory and options for the game. We need more
paths that the family can take."; "Something that actually handles how the game progresses."; "an experimental option
to link to Ollama"). One-off: writes log/step-55.html and log/step-56.html, the build log and home cards, the home
page's status list, the field-notes rows, step 54's next link, the step counts, the counts of checks and the roadmap
line. Run once, then decisions.py, plan_1828.py, design_extra.py, paginate.py, footer.py and check_site.py. Safe to
run again. The link's pictures were made against a stand-in for Ollama, and say so."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('director_1_the_question', '224_a_table_for_travellers'), ('director_2_the_journal', '225_the_table_kept'),
         ('director_3_the_game_section', '226_the_directors_hand'), ('director_4_the_valley_so_far', '227_the_mark'),
         ('hand_1_the_question', '228_a_hand_for_the_season'), ('hand_2_the_journal', '229_eben_at_work'),
         ('link_3_the_link', '230_the_link'), ('link_1_the_question', '231_the_words'), ('link_3_the_game_section', '232_what_it_last_did')]
for src, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src}.png'):
        Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

E = lambda t: html.escape(t, quote=False)
Q1 = '"Build deeper memory and options for the game. We need more paths that the family can take."'
Q2 = ('"I\'m wondering if having some sort of small localized LLM model built into the game who\'s sole purpose is to give the game direction '
      'would be good. Something that actually handles how the game progresses."')
Q3 = ('"So could we have the director in the game then give an experimental option to link to Ollama to have it talk to the language model of '
      'our choice? I\'m thinking a 4B model well-tuned would be a good supplementary piece."')
TREE = '../decisions/memory-paths-and-a-director.html'

T55 = 'The director, and its first two paths'
M55 = 'STEP 55 · VERSION 0.0.4 EXTENDED · 24 DECEMBER 2026'
S55 = ("Once a game week the director looks for a path to put to the household, and brings one forward at a time, by rules. "
       "Two paths so far: a hand for the season, and a table for travellers. Each answer leaves a mark.")
T56 = 'A link to a language model'
M56 = 'STEP 56 · VERSION 0.0.4 EXTENDED · 24 DECEMBER 2026'
S56 = ("Experimental, and off unless turned on: the director can ask a language model, through Ollama on the same computer, which of the "
       "open paths comes next and how to put it. Its choice is saved with the game. Checked against a stand-in, not yet a model.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e55 = f'''<article class="log-entry" id="step55"><span class="meta">{M55}</span><h3>{E(T55)}</h3>
<p class="why"><strong>How we got here.</strong> On 24 December, with <a href="step-54.html">The valley so far</a> half built, the owner wrote: {E(Q1)} And: {E(Q2)} Claude's answer was a director, yes, but one that goes by rules, with the valley's record as its memory; a model could advise it, as an experiment (<a href="step-56.html">step 56</a>). The questions this leaves for the owner are in <a href="{TREE}">the decision tree</a>.</p>
<p class="planned">Planned: something that decides what is put to the household next, and when, so that the game has a shape and not only a calendar. By rules, so that the same game plays the same. The first paths for it to bring. And a record of the choices made on them.</p>
<ul>
<li><strong>The director.</strong> Once a game week it gathers the paths whose rules are met, weighs them (how pressing; how the valley reads; what hasn't been seen lately), and sets the first to come forward three days on. One at a time. Four weeks between two. Five in a year. Nothing new found from December to February, nor within thirty days of a death in the household.</li>
<li><strong>No chance in it.</strong> Two paths that weigh the same are settled by the world's seed and the day. A game played again plays the same.</li>
<li><strong>A hand for the season.</strong> A family with hands to spare and a thin larder; a household with work waiting (a building with its timber and stone in, hay short of what the winter will take, a thin woodpile in autumn) and food or coin to pay with. Twelve hours a week for twelve weeks, paid each week for the hours worked: 4.4 lb of food an hour, the valley's going rate, or 5 cents. Or half that, which is hard terms, and remembered.</li>
<li><strong>A table for travellers.</strong> Once twenty have passed on the road in a year, a household with food to spare can feed them: for coin, a shilling a head, or asking nothing. Each party that stops takes food from the stores and an hour of somebody's day. A party nobody has an hour for goes on unfed. A year on, the director asks whether to keep it.</li>
<li><strong>Marks.</strong> Each answer on a path is kept with its date, and shown on The valley so far under the kind it belongs to. When another household carries on, the marks stay with the estate.</li>
<li><strong>A chronicle.</strong> The journal keeps its last 200 lines. The chronicle keeps the few a year that matter: a death, a family come or gone, a flood, a mark.</li>
<li><strong>Its hand, in the Game section.</strong> What was open at each look, what came forward, who chose and why; and what the household is bound to.</li>
</ul>
<p>The shots are from two games. The first four are the owner's own, saved on 11 December 1826 and played on through 1827. The last two are a new game played unattended to November 1826 with every request answered the hard way, then played on here.</p>
<div class="shots">{fig('224_a_table_for_travellers', 'The director puts a table for travellers to the household: three answers', "19 October 1827 in the owner's game. The director looked on the 16th, found one path open, and put it to the household three days on.")}{fig('225_the_table_kept', 'The journal a month on: riders ate at the table', 'Kept for coin, a month on: riders ate at the table on 21 November, two fed, for 24 cents. Abel had the hour.')}</div>
<div class="shots">{fig('226_the_directors_hand', "The Game section: the director's last look and what the household is bound to", "The Game section, scrolled to the director: what it found on 16 October and why, and what the household is bound to. In its first month the table fed 21 from 37 lb of food and took $2.52.")}{fig('227_the_mark', 'The valley so far, with the table marked under What it lives on', 'The mark, on The valley so far: 19 October 1827, under "What it lives on", top right.')}</div>
<div class="shots">{fig('228_a_hand_for_the_season', 'A hand for the season: Eben Whitcomb, for wages in coin, or not at all', "17 November 1826 in the game played hard. Caleb Whitcomb brings his son Eben, fifteen. The household has no food to spare, so only coin is offered.")}{fig('229_eben_at_work', 'The journal: Eben Whitcomb cutting firewood for the Hales', 'Taken on, a week later: Eben cutting firewood for the Hales, in a week the creek burst its banks.')}</div>
<div class="result"><strong>Measured:</strong> Checks: 1,062 before, 1,147 after steps 55 and 56, all passing (81 on the director and its two paths, 4 on a new world). The owner's 1827 valley was played on a year, a save loaded into a second game and both played on every ninety days: no problems. In it the table, kept for coin, fed 227 in the year from 400 lb of food and took $27.24; hay had brought $14.27 in the year and a half before. The director takes a thousandth of the simulation's time. In a new game played open-handed, two paths were open at once on 28 November 1826 and the table weighed more (4.30 against 3.51). Played hard, the hand came forward twice, for coin only, and was declined both times.</div>
<div class="why"><strong>Not done, and known:</strong> four of the six paths in Claude's plan wait for the owner to strike or add (the farm a leaving family sells; where Thomas learns; a share in Reed's store; a wagon bridge at the ford). In the owner's game the director brings one thing in a year, and will until there are more. The hand has no tenant-on-shares answer. What is asked on dates of its own (the trail, the ditch, the township) still comes on those dates. What happens when the Hales keep refusing is <a href="{TREE}#the-hard-road-do-the-families-turn-elsewhere-when-the-hales-">not built</a>.</div>
</article>'''

n55 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the director and its two paths (81, new; some are the game's side of the link in step 56), a new world (4, new); 1,147 in all.</p>
<p><strong>What they show</strong></p><ul>
<li>A new game looks from the first morning and, with one household alone, finds nothing.</li>
<li>With two stand-in paths open, the more pressing is first. Weighed twice the same day they weigh the same. The director looks the next morning, sets the first to come forward, and three days on it is in front of the household. While it waits for an answer nothing else comes.</li>
<li>The answer is counted with the household's dealings, leaves a mark, and the mark is on The valley so far with its date, and in the chronicle.</li>
<li>Two weeks on is too soon for another. Four weeks on it looks again, and what was just seen isn't offered. Five in a year is the most. Nothing just after a death. A path that keeps out of winter is back in April.</li>
<li>Saved and loaded, the record is as it was, whole numbers whole.</li>
<li>The hand: no family short, nothing opens; short, but the household unable to pay, nothing opens. Then it opens for Eben Whitcomb, fifteen, the youngest of theirs old enough. Taken on, twelve hours are owed from that day; a week on he has worked them and been paid 53 lb of food; it was Eben who worked, nobody else of his family. After the last week nothing is left owing. Declined, half pay, wages the household can't meet, wages in coin, a family that leaves: each as it should be.</li>
<li>The table: too few passing, nothing opens; no food to spare, nothing opens. Kept for coin, an emigrant family of six stops, is fed by the next morning from 10.6 lb of food, and pays 72 cents. A party nobody had an hour for has gone on. A year on the household is asked whether to keep it.</li>
<li>A new world made over a loaded game is the fresh one, record for record, and twenty days on.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li><strong>A new world wasn't new.</strong> The same unattended run came out two ways: in one the director looked on 31 October 1826, in the other not until 14 November. A new world kept three things from whatever game was played before it: how foul the water was, and the days the animals were last tended and a pig last butchered. All three are reset now. New-game runs made before this, the two in step 54 among them, carried a trace of the game before.</li>
<li><strong>The hand never opened in the owner's game.</strong> The Hales have food for 469 days and hours to spare, so nothing waits for hands. A path has to fit the household that is there. The table was built second because it fits one with a surplus and a road.</li>
<li><strong>The family sent whoever was free.</strong> The journal had Mercy Whitcomb cutting the firewood her son was hired to cut. A hand's hours are now his own to work.</li>
<li><strong>A path can fall away in its three days.</strong> The Whitcombs offered their bull the week the director meant to bring Eben, and a family with something already asked isn't brought forward. The look says it fell away.</li>
</ul></div></section>'''

e56 = f'''<article class="log-entry" id="step56"><span class="meta">{M56}</span><h3>{E(T56)}</h3>
<p class="why"><strong>How we got here.</strong> The owner had asked whether a small local language model could give the game direction (<a href="step-55.html">step 55</a>). Claude's answer: not a model running the game. A saved game has to play on the same way, the checks have to be able to say what happens, and a path exists only if the simulation has rules for what follows it. But a model advising a director that goes by rules is worth trying. The owner, the same afternoon: {E(Q3)}</p>
<p class="planned">Planned: an experimental option, off unless turned on, that lets a language model on the owner's own computer choose among the paths the rules have found and say how one is put to the family. Outside the simulation. Its choice saved with the game. The rules' choice whenever there is no answer.</p>
<ul>
<li><strong>How it connects.</strong> Ollama runs on the same computer and answers on a local address. The game sends it a question and reads the reply. There is no plugin and no model inside the game. The model is named in the settings, so another can be tried by changing one line.</li>
<li><strong>What the model is sent.</strong> Standing instructions; The valley so far, as text; the household and its stores; the last lines of the chronicle; the director's last choices; and the paths open now, each with its reason. About 5,000 characters, all of it from the save. It is not told which path the rules would choose, so the two can be compared.</li>
<li><strong>What it may answer.</strong> One of the paths offered, a sentence of why, and how the matter is put to the family. Ollama holds the reply to that form, and the game takes a pick only if it is one of the paths that look found.</li>
<li><strong>The save is the authority.</strong> The choice is written on the director's look, with who made it. A game loaded from the save plays on without asking again.</li>
<li><strong>The game never waits.</strong> No answer in twenty seconds and the rules' choice stands. Asked, a path is held for the answer four days past its day at most.</li>
<li><strong>Its words are marked.</strong> They are shown above the game's own text as a language model's, made plain: one line, no markup, a few sentences. The terms under them are always the game's own.</li>
<li><strong>In the Game section.</strong> The box; where Ollama is; the model's name; <em>Find models</em>, which is the test of the link; <em>Try it now</em>, which asks what the model would choose today and applies nothing; what it last did; and how the advice has gone in this game.</li>
</ul>
<p><strong>These pictures were made against a stand-in, not a model.</strong> Claude can't run Ollama where it works. The stand-in is a small program that answers the way Ollama does and always picks the last path on the list; its words are canned. The pictures show the link working, and nothing about how a real model chooses or writes.</p>
<div class="shots">{fig('230_the_link', 'The Game section: the link turned on, the address and the model', "The link in the Game section, turned on for this run and pointed at the stand-in (the address and the model's name are the stand-in's).")}{fig('231_the_words', "The hand for the season again, with the stand-in's words above the game's own", "The same question as in step 55, with words from outside above the game's own and marked as such. Here they are the stand-in's canned line.")}</div>
<div class="shots">{fig('232_what_it_last_did', 'The Game section: what the link last did, and how the advice has gone', 'After <em>Try it now</em>: what it would choose, how it would put it, and the count for this game. The seconds are the stand-in\'s, not a model\'s.')}</div>
<div class="result"><strong>Measured:</strong> 24 checks of the link against the stand-in, all passing, beside the 1,147 in the game's own suite: every question was put the way Ollama wants it; a pick that differed from the rules' was taken, written on the look and in the save; its words were made plain and came with the question three days on. And each way of getting no answer: too slow, a path that wasn't offered, a reply that isn't the form asked for, a model the server doesn't have, nothing listening at the address. After each, the rules' choice came forward and the look said why. Held and never answered, a path came forward on the fourth day past its own. <strong>Not measured: any model.</strong> How a model of four billion parameters chooses, what it writes, and how long it takes on the owner's MacBook Air are for the owner's first try.</div>
<div class="why"><strong>Not done, and known:</strong> not tried with Ollama or any model. At the game's fastest speeds a slow model will often answer too late, and the look will say so. The file of standing instructions for tuning a model of the owner's choice isn't written. Whether the model should write the words or only choose is <a href="{TREE}#what-may-the-model-do">the owner's to say</a>.</div>
</article>'''

n56 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the game's side of the link is in the suite's 1,147 (advice taken, the same, too late, not offered; a path held and let go). The link itself has 24 of its own, run against a stand-in for Ollama, because it speaks over the network and takes real seconds.</p>
<p><strong>What they show</strong></p><ul>
<li><em>Find models</em> lists what the server has, and says so when nothing is listening.</li>
<li>The question is not streamed, names the model, and carries a form whose pick is one of the paths offered. The stand-in checks each question as Ollama would want it and found nothing wrong in seven.</li>
<li>The model is told the valley so far, the household and what is open, in plain figures.</li>
<li>With three paths open (two of them the check's own, so that there was a choice) the rules chose one and the stand-in another: taken, written on the look with its name and its milliseconds, and in the save. Three days on that path was in front of the household with the stand-in's words, markup and line break taken out.</li>
<li><em>Try it now</em> answers and changes nothing.</li>
<li>Too slow; a path that wasn't offered; a reply that can't be read; a model the server doesn't have; nothing listening: each time the rules' choice stood, the path was no longer held, and the look said why.</li>
<li>Asked and never answered, a path waited three days past its own and came forward on the fourth, by the rules. The answer, when it came, changed nothing.</li>
<li>Turned off, the director looks and nobody is asked. The save counts how it went: seven asked, one taken, one late, one not offered, four with no answer.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li><strong>The box was unticked with the link on.</strong> Seen in the render: the link had been turned on from outside the panel, and the panel didn't know. It asks now.</li>
<li><strong>Typing steered the camera.</strong> The model's name has W, A, S and D in it more often than not, and the camera reads those keys. Not while a text box has the keyboard. The box for naming a save had the same fault.</li>
<li><strong>What can't be caught here.</strong> A stand-in that always picks the last path says nothing about a model. Whether one keeps to the 1820s, invents a neighbor, or takes twenty seconds on a MacBook Air is for the owner's first try.</li>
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


ALT = "The link to a language model in the Game section, turned on and pointed at a stand-in for Ollama"
IMG55 = 'shots/224_a_table_for_travellers.jpg'
IMG56 = 'shots/230_the_link.jpg'


def go():
    write_step(55, 56, 'The valley so far', T55, e55, n55,
               "Build log step 55: the director, which decides by rules what is put to the household next, and its first two paths, a hand for the season and a table for travellers. Planned, built and measured, with screenshots from the game and field notes.",
               f'<a href="step-56.html">Step 56: {E(T56)} →</a>')
    write_step(56, 56, T55, T56, e56, n56,
               "Build log step 56: an experimental link between the director and a language model through Ollama, off by default; checked against a stand-in, not yet a model. Planned, built and measured, with field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 54</p>', 'of 56</p>')
        if f == 'step-54.html':
            t = t.replace('<span>This is the latest build.</span>', f'<a href="step-55.html">Step 55: {E(T55)} →</a>')
        if t != s:
            open(p, 'w').write(t)
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step56"' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Steps)', lambda m: card(56, T56, M56, S56, IMG56, latest=True), s, count=1, flags=re.S)
        assert s2 != s
        assert '<div class="step-grid">' in s2
        s = s2.replace('<div class="step-grid">', '<div class="step-grid">' + card(56, T56, M56, S56, IMG56) + card(55, T55, M55, S55, IMG55), 1)
        s = re.sub(r'· \d[\d,]* automated checks passing as of step \d+\.', '· 1,147 automated checks passing as of step 56.', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-56.html' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: card(56, T56, M56, S56, IMG56, latest=True, home=True), s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> The director: what is put to the household next is decided by rules, one path at a time; two paths so far, a hand for the season and a table for travellers</li>'
               '<li><span class="badge done">Done</span> An experimental link from the director to a language model on the same computer, off by default; checked against a stand-in, not yet a model</li>'
               '<li><span class="badge next">Next</span> <a href="decisions/memory-paths-and-a-director.html">More paths for the family</a>, as the owner strikes from and adds to the list; '
               'and <a href="decisions/the-land-round-the-valley.html">the land round the valley</a>, from 1828 (<a href="design/plan-1828.html">a plan for it</a> is written)</li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-56.html' not in s:
        rows = ('<tr><td><a href="log/step-55.html#field-notes">55</a></td><td>The director, and its first two paths</td><td>the director and its two paths (81, new), a new world (4, new); '
                'and three games played on: the owner\'s through 1828, a new one open-handed and the same played hard</td></tr>'
                '<tr><td><a href="log/step-56.html#field-notes">56</a></td><td>A link to a language model</td><td>the game\'s side in the suite; the link itself by 24 checks of its own '
                'against a stand-in for Ollama. Not yet tried with a model</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + rows + s[i:]
        s = re.sub(r'<span class="badge done">\d[\d,]* checks passing</span>&nbsp; as of step [^<]*</p>',
                   '<span class="badge done">1,147 checks passing</span>&nbsp; as of step 56 · 24 December 2026</p>', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-55' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' The director (<a href="log/step-55.html">step 55</a>): what is put to the household next, decided by rules, with two paths so far. '
                     'An experimental link from it to a language model (<a href="log/step-56.html">step 56</a>).') + s[j:]
        open(p, 'w').write(s)
    print('steps 55 and 56 written')


if __name__ == '__main__':
    go()
