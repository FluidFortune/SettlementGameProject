"""Step 59 on the site (24 Dec 2026): a valley with families in it to start from, and the hungry winter. From the owner's
"Yes." when asked whether to build the peopled valley and the hungry winter next. One-off: writes log/step-59.html, the
build log and home cards, the home page's status list, the field-notes row, step 58's next link, the step counts, the
counts of checks and the roadmap line. Run once, then decisions.py, paginate.py, footer.py and check_site.py. Safe to
run again.

The pictures are from `playthrough_shots.gd -- hungry` and `-- title`. The New game page of the title screen was laid
out again in this step and is not pictured here: the owner judges that screen by eye and is shown it first."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('hungry_1_the_valley_in_october', '251_the_valley_of_1826'), ('hungry_3_out_of_food', '252_out_of_food'),
         ('hungry_4_came_through_in_part', '253_the_winter_by_itself'), ('hungry_5_their_place_stands', '254_their_place_stands'),
         ('hungry_6_the_pigs', '255_a_boar_marked'), ('hungry_9_came_through', '256_every_family_whole')]
for src_name, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src_name}.png'):
        Image.open(f'{SHOTS_IN}/{src_name}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

E = lambda t: html.escape(t, quote=False)
TREE = '../decisions/ways-to-play.html#the-hungry-winter-and-a-fever'

T58 = 'The first ways to play'
T59 = 'A valley to start from, and the hungry winter'
M59 = 'STEP 59 · VERSION 0.0.4 EXTENDED · 24 DECEMBER 2026'
S59 = ("A new game can begin in the valley's third autumn, with neighbours already in it. The hungry winter begins there. "
       "Left to itself, nine of the neighbours starve. With the Hales' pigs killed for the valley, everyone lives and no pig is left.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e59 = f'''<article class="log-entry" id="step59"><span class="meta">{M59}</span><h3>{E(T59)}</h3>
<p class="why"><strong>How we got here.</strong> <a href="step-58.html">Step 58</a> ended with a way to play it could not build: a hungry winter is only a test where there are neighbours in want, and every game began with one family alone in 1824 (<a href="{TREE}">in the decision tree</a>). Asked whether to build the peopled valley and the hungry winter next, the owner: "Yes."</p>
<p class="planned">Planned: a way to play can start in a valley already lived in, kept as a record made by playing the game forward. On it, a hungry winter that asks for the whole valley. Listed only if the family left to itself does not meet it and a player doing one plain thing does.</p>
<ul>
<li><strong>A valley to start from.</strong> A way can now begin from a record: a game played forward by the unattended tool and kept with the game's data. This one is the valley at five in the morning of 1 October 1826. The four Hales are in a cabin on the high ground, with a barn, two gardens, a cow and nine pigs. The first homestead stands empty by the creek. The Pratts and the Whitcombs are on their claims, Jonas Reed is at his trading post, and the Ashbys are nine days down the road. It is one playthrough from 1 March 1824, with four things done that are a player's to do: a root cellar, the cabin, the second garden, the barn. Made twice, it is the same file twice.</li>
<li><strong>Two new ways on the list.</strong> <em>The valley, 1826</em>: that morning and everything after, with no goal. <em>The hungry winter</em>, 1 October 1826 to 1 April 1827.</li>
<li><strong>What the hungry winter changes.</strong> Three numbers the game already used, set by the month: the chance that a day's hunting brings a deer home, what a foraging trip gives, and the chance of a traveller on the road. In December, January and February there are no deer and nobody on the road, and foraging gives half. Those months are 3 degrees C colder. It is the same for every household, the Hales too. The autumn is left as it is.</li>
<li><strong>What it asks.</strong> Every Hale alive on 1 April, and every family in the valley still in it, with nobody dead. That includes the Ashbys, who come on 9 October, and the two families who come on 28 March. The first morning says so, and ends: "What the valley eats until spring is what it has laid by. The Hales have nine pigs."</li>
<li><strong>How the numbers were come to.</strong> The neighbours feed themselves, as the Hales do. With a third of the deer, every family came through with nobody answering the door. With no deer and no road from October on, 13 of the 14 neighbours died whatever was done. A winter here is lived on hunting, not on what was laid by. So the way leaves the autumn alone and takes three months.</li>
<li><strong>Hunger is said.</strong> The day a family has nothing left to eat, the journal says so and a notice comes up. Until now a neighbour's hunger was not said until someone died of it.</li>
<li><strong>A family that has died has not left.</strong> When the last of a neighbour family dies, its place stands, with its graves by the house. Before, such a family "packed its wagon" some weeks later (see the field notes).</li>
<li><strong>The title screen</strong> lists five ways. Its New game page was laid out again to hold them, and is not pictured here: the owner is shown a change to that screen before the site carries it.</li>
</ul>
<div class="shots">{fig('251_the_valley_of_1826', "The valley on 1 October 1826 from above: the creek, the first homestead beside it, the Hales' cabin and barn on higher ground, more roofs beyond; the panel lists the Pratts, the Whitcombs and Jonas Reed", "1 October 1826. The first homestead by the creek, empty now. The Hales' cabin and barn are above it, and the neighbours beyond. The panel lists who is in the valley.")}</div>
<p><strong>Played twice.</strong> First with nobody answering the door: nothing asked of the Hales is answered, and nothing is sent. Then with the door answered open-handedly and the pigs killed for the valley as they were wanted.</p>
<p><strong>By itself.</strong> On 9 October Josiah Ashby asks for the old cabin and gets no answer. The Ashbys camp on their claim and raise a cabin of their own by 22 November. In December he asks for food, and so does Caleb Whitcomb. On 3 February the Ashbys have nothing left to eat, on the 6th the Whitcombs, on the 17th the Pratts. Daniel Ashby, seven, and Abigail, three, die on 14 February, and Josiah and Sarah on the 19th. All five Whitcombs die on the 22nd. The Pratts live. On 1 April the Hales have 13 days of food and five of their nine pigs.</p>
<div class="shots">{fig('252_out_of_food', "A notice over the Ashbys' cabin in the snow, 3 February 1827: the Ashbys are out of food. The panel shows seven things asked and waiting", '3 February, by itself. The notice is new in this step. On the right, seven things asked of the Hales are still waiting, the oldest since 9 October.')}{fig('253_the_winter_by_itself', 'The notice of 1 April 1827: came through in part, with each family in the valley and who died', '1 April, by itself: the measure, family by family.')}{fig('254_their_place_stands', "The Ashbys' cabin in the snow on 1 April 1827, with four graves beside it", "The Ashbys' cabin on 1 April, with four graves by it.")}</div>
<p><strong>Answering the door is not enough.</strong> Played again with every ask answered the open-handed way and nothing else done, the same nine die. A family asks the Hales for food only when it can see they have some to spare, beyond three weeks for themselves. Through this winter the Hales by themselves keep a week or two in the larder and the rest on the hoof. One ask comes, on 17 December, and the Hales have 44 lb to spare. None comes after.</p>
<p><strong>With the pigs killed for the valley.</strong> The door is answered the open-handed way, and the Ashbys have the old cabin for a tenth of their first harvest. On the first morning the three younger boars are marked with the pigs being fattened, and the family kills all seven between 15 and 24 November. After that a pig is killed whenever the larder holds under 25 days: the boar on 14 December, the sow on the 24th. With food in the Hales' larder, it moves by rules the game already had. Josiah Ashby asks on 14 December and is given 209 lb, and Ezra Pratt asks on the 26th. The Hales keep Eben Whitcomb, fifteen, as a hand for the season until 12 January. On 28 January the Ashbys are out of food all the same, and on 1 February they and the Whitcombs each buy a barrel of flour at Reed's on credit. Nobody dies, and on 1 April none of the nine pigs is living.</p>
<div class="shots">{fig('255_a_boar_marked', "The card of the boar Clover on 1 October 1826, set to be fattened, with the Hales' cabin, barn and pigs behind", '1 October, played. One of the three younger boars, marked to be fattened with the others. The sow and one boar are kept for now.')}{fig('256_every_family_whole', 'The notice of 1 April 1827: came through, every family in the valley whole, none of the nine pigs living', '1 April, played: every family whole, and none of the nine pigs living.')}</div>
<p><strong>The valley or the pigs.</strong> A housed pig eats 3.3 lb of the family's food a day. A sow and a boar kept from December to February cost about 600 lb (270 kg), which is about what the Ashbys eat in those months. One run kept the pair, and the five Whitcombs died. No run has kept both.</p>
<div class="result"><strong>Measured:</strong> Checks: 1,166 before, 1,188 after, all passing. The hungry winter is played twice in the checks. It was played eight more times in unattended runs with a save loaded part-way: by itself, answered open-handedly, answered hard, with the pigs killed three ways, with the sow kept, and by itself played on a year past its end. All ended with no problems found. By itself and with open-handed answers alone: nine of fourteen neighbours dead, five pigs left. Answered hard: the Pratts and the Whitcombs leave, and the Ashbys die. With the pigs killed: nobody dead, no pig left. The pictures are from a further playing of each, through the game's own panel.</div>
<div class="why"><strong>Not done, and known:</strong> no run has kept the valley and the sow both, and whether a careful player can is not known. There is one record, and what its families think of the Hales is an accident of how that game went. The weather is the same every time, as in the other ways. The Ashbys' cow and bull starve on 4 January in every run: nobody in the valley has hay to spare by then. Laying out the township stalls the game for about 1.7 seconds, once. It always did, and was first measured here. A fever is not built: the only sickness the game has comes from the water, so a fever needs a rule written first.</div>
</article>'''

n59 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the valley of 1826 and the hungry winter (22, new); 1,188 in all. The title screen's own are now 44 in a window.</p>
<p><strong>What they show</strong></p><ul>
<li>The valley of 1826 begins on 1 October with the four Hales in their cabin, three households below them, the barn, two gardens and nine pigs. Begun twice, it is the same valley twice. On 9 October the Ashbys come up the road.</li>
<li>A new game begun after it starts in an empty valley, with nothing counted from the one before.</li>
<li>The hungry winter says the Hales have nine pigs, and they have. In October the woods and the road are as always. From December no deer are brought home, nobody passes, a foraging trip gives half, and it is 3 degrees colder. Saved and loaded in December, it is still the hungry winter.</li>
<li>By itself to 1 April: the four Hales living, nine neighbours dead in two families: came through in part. The family that came after the first morning is counted with the rest. The Hales still have five pigs.</li>
<li>The last of the Whitcombs died on 22 February. Their record is closed as a household that died. The measure and the valley's page say they died, not that they left.</li>
<li>The day each family had nothing left to eat was said, in the journal and as a notice.</li>
<li>Played again with the door answered and five pigs killed in the winter: every family whole on 1 April, no pig living.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li><strong>The dead packed their wagon.</strong> Played unattended, the Whitcombs died on 22 February and "left the valley" in March, offering the Hales their claim for sale. A family with nobody living had gone on being counted hungry every morning until it was counted as gone. It had done so since families could leave. Mended, and now checked.</li>
<li><strong>Every family feeds itself.</strong> The earlier versions of the hungry winter were no test. Left to itself, nobody starved with a third of the deer, or with a twentieth. With none at all and the road shut from October, nobody could be saved. Each was played before it was believed.</li>
<li><strong>Answering the door changed nothing.</strong> Expected to be the test, and it was not. A family asks only when the Hales have food to spare, and by themselves they have none.</li>
<li><strong>A new game counted the last game's floods.</strong> The record was made twice and the two files differed, in three numbers. A new game was taking stock of the valley before the valley had been emptied. Written in this step and caught in it.</li>
<li><strong>A crash in the pictures' run.</strong> When the people's figures were made again, the travellers' figures on the road were freed with them but still pointed at, and the pictures' run reached for one that was gone. In play the two happen a frame apart. Mended.</li>
<li><strong>A boar called a barrow.</strong> A pig's card called every male a barrow. Seen in the picture of Clover, under a line saying he was kept whole.</li>
<li><strong>Two faults in the tools.</strong> The unattended player went on acting while a loaded copy was being compared with its game, which was reported as a save that does not hold everything. And a title-screen check had been passing by the accident of which game was played before it.</li>
<li><strong>What can't be caught here.</strong> Whether it is any good to play, and whether the sow can be kept. Those are for the owner, after playing it.</li>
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


ALT = "The valley on 1 October 1826: the Hales' cabin and barn above the creek, and their neighbours' roofs beyond"
IMG59 = 'shots/251_the_valley_of_1826.jpg'


def go():
    write_step(59, 59, T58, T59, e59, n59,
               "Build log step 59: a valley with families in it to start a new game from, and the hungry winter, a way to play that asks for the whole valley. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 58</p>', 'of 59</p>')
        if f == 'step-58.html':
            t = t.replace('<span>This is the latest build.</span>', f'<a href="step-59.html">Step 59: {E(T59)} →</a>')
        if t != s:
            open(p, 'w').write(t)
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step59"' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Steps)', lambda m: card(59, T59, M59, S59, IMG59, latest=True), s, count=1, flags=re.S)
        assert s2 != s
        assert '<div class="step-grid">' in s2
        s = s2.replace('<div class="step-grid">', '<div class="step-grid">' + card(59, T59, M59, S59, IMG59), 1)
        s = re.sub(r'· \d[\d,]* automated checks passing as of step \d+\.', '· 1,188 automated checks passing as of step 59.', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-59.html' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: card(59, T59, M59, S59, IMG59, latest=True, home=True), s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> A valley with families in it to start a new game from, and the hungry winter: a way to play that asks for the whole valley</li>'
               '<li><span class="badge next">Next</span> <a href="decisions/the-land-round-the-valley.html">The land round the valley</a>, from 1828 (<a href="design/plan-1828.html">a plan for it</a> is written); '
               '<a href="decisions/memory-paths-and-a-director.html">more paths for the family</a>, as the owner strikes from and adds to the list; '
               'and <a href="decisions/ways-to-play.html#can-the-valley-and-the-sow-both-be-kept">the hungry winter played by a person</a></li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-59.html' not in s:
        rows = ('<tr><td><a href="log/step-59.html#field-notes">59</a></td><td>A valley to start from, and the hungry winter</td><td>the valley of 1826 and the hungry winter (22, new): the record begun twice, the winter played '
                'by itself and with the pigs killed; and ten unattended runs, a save loaded part-way. Earlier versions were played and were no test. Playing found the dead "leaving the valley"</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + rows + s[i:]
        s = re.sub(r'<span class="badge done">\d[\d,]* checks passing</span>&nbsp; as of step [^<]*</p>',
                   '<span class="badge done">1,188 checks passing</span>&nbsp; as of step 59 · 24 December 2026</p>', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-59' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' A valley with families in it to start from, and the hungry winter (<a href="log/step-59.html">step 59</a>): a way to play that asks for the whole valley.') + s[j:]
        open(p, 'w').write(s)
    print('step 59 written')


if __name__ == '__main__':
    go()
