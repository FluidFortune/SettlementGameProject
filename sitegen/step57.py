"""Step 57 on the site (24 Dec 2026): the title screen. From the owner's messages of that evening ("We should probably
have an intro screen that gives you the game modes and load/save."; and, of the first one built: "the games we have for
the GameLab have better intro screens. MurderHockey and Cascades for example. There has to be something like that for
Settlement."). Shown to the owner before it was published; he said yes. One-off: writes log/step-57.html, the build log
and home cards, the home page's status list, the field-notes row, step 56's next link, the step counts and the roadmap
line. Run once, then decisions.py, paginate.py, footer.py and check_site.py. Safe to run again."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('title_1_the_title_screen', '233_the_title_screen'), ('title_4_the_first_morning', '234_a_first_morning'),
         ('title_3_a_new_game', '235_a_new_game'), ('title_2_saved_games', '236_saved_games'),
         ('title_7_how_to_play', '237_how_to_play'), ('title_5_eleven_at_night', '238_eleven_at_night'),
         ('title_6_the_title_at_night', '239_the_title_at_night'), ('title_0_the_menu_button', '240_the_menu_button')]
for src, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src}.png'):
        Image.open(f'{SHOTS_IN}/{src}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

E = lambda t: html.escape(t, quote=False)
Q1 = '"We should probably have an intro screen that gives you the game modes and load/save."'
Q2 = ('"I mean the games we have for the GameLab have better intro screens. MurderHockey and Cascades for example. '
      'There has to be something like that for Settlement."')
TREE = '../decisions/the-title-screen.html#an-opening-screen-with-the-game-modes-and-load-and-save'

T56 = 'A link to a language model'
T57 = 'The title screen'
M57 = 'STEP 57 · VERSION 0.0.4 EXTENDED · 24 DECEMBER 2026'
S57 = ("The game opens on a title screen: the whole screen over the valley as it was left, the name, and a short list. "
       "Built twice. The first was a box of buttons, and the owner said the other Game Labs games do better.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e57 = f'''<article class="log-entry" id="step57"><span class="meta">{M57}</span><h3>{E(T57)}</h3>
<p class="why"><strong>How we got here.</strong> On the evening of 24 December the owner listed three ideas (<a href="{TREE}">in the decision tree</a>). The first: {E(Q1)} Asked whether to build it next, he said yes. Claude built a card of buttons over the dimmed game: Continue, New game, Load, the units, Quit. It worked, and every check of it passed. The owner looked at the pictures: {E(Q2)} Claude looked at the title screens shown on the <a href="https://fluidfortune.com/game-labs.html">Game Labs page</a> (Cascade Crash, Murder Curling and Timber Rumble; Murder Hockey's own and Cascades: World Wandering's are not pictured there) and built it again.</p>
<p class="planned">Planned: what those titles have, in Settlement's own hand. The whole screen. The game's own world behind it. The name, large. One line of what the game is. A list of what to do, with what each line holds beside it. The record along the bottom. And nothing listed that can't be played.</p>
<ul>
<li><strong>The valley behind it</strong> is the game on disk as it was left: its season, weather and snow, its buildings and animals. The camera turns slowly about the house the family lives in, once round in about five and a half minutes.</li>
<li><strong>The name</strong> is set in a fat-face, the display type of the 1810s and 1820s: cream, edged dark, with a gold shade thrown down and to the right, as a printer of the time shaded the top line of a bill. The typeface is Abril Fatface, by TypeTogether, under the SIL Open Font License. It is the one thing added to the game for this step; everything else is the panels' own type and colours.</li>
<li><strong>The list.</strong> <em>Continue</em> names the game it goes back to: the date, the family, how many are at home. Where no game has been played it is <em>Begin</em>. <em>New game</em> opens a page of the ways to play and begins the one chosen, with the game that was being played kept first among the saves. One way is listed, because one exists. <em>Saved games</em> keeps this moment under a name, or goes back to a saved one. <em>How to play</em> is five short paragraphs. <em>Units</em>. <em>Quit</em>, which saves first.</li>
<li><strong>Mouse or keys.</strong> The line under the mouse is the gold one, and the arrows and Enter do the same. Esc goes back a page, and from the list into the game.</li>
<li><strong>Along the bottom</strong>, the valley's record in a line, from <a href="step-54.html">The valley so far</a>.</li>
<li><strong>From the game</strong>, Esc brings it back, once whatever page or card was open is closed. So does a Menu button in the Game section. The game waits behind it and goes on at the speed it had. The camera glides to the title's view, and back to exactly where it was.</li>
<li><strong>The light is not the hour's.</strong> A new game begins at six in the morning, before sunrise, and the first picture of the first title was black. Behind the title the valley is under a low sun: eight in the morning before noon, four in the afternoon after it. The game's own sun is untouched, and is where it was the moment the title goes.</li>
<li><strong>A view and nothing more.</strong> The simulation knows nothing of it. Everything it does, the game could already do from the Game section.</li>
</ul>
<p>The first picture is over the owner's own game, saved on 11 December 1826 and played on to 15 October 1827. The second is a game that has not been played yet.</p>
<div class="shots">{fig('233_the_title_screen', "The title screen over the owner's valley: the name, five lines of what to do, and the valley's record along the bottom", "15 October 1827. The Hales' cabin and barn, the ricks, the garden plots, the cattle and the creek, with the title over them. Continue says which game it is.")}{fig('234_a_first_morning', 'The title screen with no game yet: Begin, and one house beside the creek', 'No game yet: the first line is Begin. 1 March 1824, one house beside the creek, in the light of eight in the morning.')}</div>
<div class="shots">{fig('235_a_new_game', 'New game: the ways to play, one so far', 'New game. One way to play is listed, because one exists. Others will be lines of this page as they are built.')}{fig('236_saved_games', 'Saved games: keep this moment under a name, or go back to one', 'Saved games. "Before the frost" was typed a moment before. The ones the game kept by itself are behind the line that shows them.')}</div>
<div class="shots">{fig('238_eleven_at_night', "The game at eleven at night: the valley dark", "Eleven at night in the game, 15 October 1827.")}{fig('239_the_title_at_night', 'The title screen brought up at eleven at night: the valley in afternoon light', 'The title brought up at that moment. The same valley, the same night, shown in the light of four in the afternoon.')}</div>
<div class="shots">{fig('237_how_to_play', 'How to play: five short paragraphs', 'How to play: what the family does by itself, what is the player\'s to decide, the panel, the mouse and the keys.')}{fig('240_the_menu_button', 'The Game section, with a Menu button beside Save, Saves and New world', 'In the game: the Menu button in the Game section. Esc does the same.')}</div>
<div class="result"><strong>Measured:</strong> The suite's 1,147 checks pass, unchanged: they are of the simulation, and this step doesn't touch it. The title has 32 checks of its own in a window and 30 without one: every line of the list pressed; the mouse and the keys themselves; Esc both ways; the camera given back exactly; a moment kept under a name and gone back to three days on; a new game begun with the old one kept; the light behind it by night. A real start was filmed: the title comes up out of black over the game on disk. Tried at 1024 by 768 and 1920 by 1080.</div>
<div class="why"><strong>Not done, and known:</strong> no sound. Settlement has none yet, and the other titles have music. The valley behind the title stands still, because the game waits; theirs have play going on. Claude has not seen Murder Hockey's own title screen or Cascades: World Wandering's. The typeface, the line under the name and the daylight behind the title are Claude's calls, put to the owner as his to overrule when he was shown the pictures; he had it published as it stood.</div>
</article>'''

n57 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> none new in the suite (1,147): the title screen is a view, and the suite checks the simulation. Its own are run with the tool that takes the pictures: 32 in a window, 30 without one in about ten seconds.</p>
<p><strong>What they show</strong></p><ul>
<li>A tool that makes the scene for itself starts straight in. The game itself, started, opens on the title (filmed).</li>
<li>Brought up over a running game: the game waits, the panels are away, and the camera turns about the house the family lives in.</li>
<li>Continue: the panels are back, the game goes on at the speed it had, and the camera is exactly where it was: place, distance, tilt, turn and lens.</li>
<li>Esc with someone's card open closes the card. With nothing open it brings the title. On the title it goes back into the game; from a page, back to the list.</li>
<li>The mouse itself: the line under it turns gold, and a click on Units changes them. The keys themselves: down and Enter open New game.</li>
<li>Keep this moment asks for a name, keeps the moment and lists it. Three days on, chosen from the list, it is that day again, and the game that was left is kept first.</li>
<li>New game lists one way and does nothing until it is chosen. Chosen: 1 March 1824, the old game kept first, and the camera at rest over the new game's house.</li>
<li>With no game yet the first line is Begin, and there is no New game.</li>
<li>At eleven at night the game's sun gives nothing. Behind the title it is full. The moment the title goes it gives nothing again.</li>
</ul>
<div class="why"><strong>What looking caught that the checks didn't</strong><ul>
<li><strong>The first one was wrong, and passed.</strong> Fourteen checks said the card of buttons worked: it stopped the game, continued, loaded, began. None could say it was a dialog box where a title screen belonged. The owner saw that in one look at the pictures.</li>
<li><strong>The title turned about the wrong house.</strong> In the owner's valley the family had moved up to the cabin, and the camera circled the first house by the creek. Seen in the render.</li>
<li><strong>The first morning was black.</strong> A new game begins before sunrise. Seen in the render, and the reason the valley behind the title is shown by day.</li>
<li><strong>Small letters looked hollow, and one line was off the screen.</strong> A see-through fill over its own dark edge; a line fixed to the bottom of a box that had no size yet. Both seen in the render.</li>
<li><strong>What can't be caught here.</strong> How it sits on the owner's own display, and whether the face of the name is the one he wants.</li>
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


ALT = "The title screen over the owner's valley in October 1827: the name, a list of what to do, and the valley's record"
IMG57 = 'shots/233_the_title_screen.jpg'


def go():
    write_step(57, 57, T56, T57, e57, n57,
               "Build log step 57: the title screen the game opens on, built to the pattern of the other Game Labs titles after the owner turned down the first one. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 56</p>', 'of 57</p>')
        if f == 'step-56.html':
            t = t.replace('<span>This is the latest build.</span>', f'<a href="step-57.html">Step 57: {E(T57)} →</a>')
        if t != s:
            open(p, 'w').write(t)
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step57"' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Steps)', lambda m: card(57, T57, M57, S57, IMG57, latest=True), s, count=1, flags=re.S)
        assert s2 != s
        assert '<div class="step-grid">' in s2
        s = s2.replace('<div class="step-grid">', '<div class="step-grid">' + card(57, T57, M57, S57, IMG57), 1)
        s = re.sub(r'· \d[\d,]* automated checks passing as of step \d+\.', '· 1,147 automated checks passing as of step 57.', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-57.html' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: card(57, T57, M57, S57, IMG57, latest=True, home=True), s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> A title screen: the game opens on the valley as it was left, with Continue, a new game, the saved ones and how to play</li>'
               '<li><span class="badge next">Next</span> <a href="decisions/ways-to-play.html#scenarios-as-in-the-early-simcity-games">The first scenarios on the valley</a>, of its own time: a hungry winter, a flood year, a summer of frost; '
               'then <a href="decisions/the-land-round-the-valley.html">the land round the valley</a>, from 1828 (<a href="design/plan-1828.html">a plan for it</a> is written); '
               'and <a href="decisions/memory-paths-and-a-director.html">more paths for the family</a>, as the owner strikes from and adds to the list</li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-57.html' not in s:
        rows = ('<tr><td><a href="log/step-57.html#field-notes">57</a></td><td>The title screen</td><td>none new in the suite (a view, not the simulation); 32 checks of its own in a window, '
                'the mouse and keys among them, and a real start filmed. The first one built passed its checks and was turned down on sight</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + rows + s[i:]
        s = re.sub(r'<span class="badge done">\d[\d,]* checks passing</span>&nbsp; as of step [^<]*</p>',
                   '<span class="badge done">1,147 checks passing</span>&nbsp; as of step 57 · 24 December 2026</p>', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-57' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' A title screen (<a href="log/step-57.html">step 57</a>): what the game opens on, with the ways to play, the saved games and how to play.') + s[j:]
        open(p, 'w').write(s)
    print('step 57 written')


if __name__ == '__main__':
    go()
