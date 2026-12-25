"""Step 60 on the site (25 Dec 2026): a rule for sickness, with its switch. From the owner's "Yes. And a rule for
sickness should be written." (24 Dec, asked whether to start on the land round the valley) and "We should probably
make sickness a rule that can be turned on and off." One-off: writes log/step-60.html, the build log and home cards,
the home page's status list, the field-notes row, step 59's next link, the step counts, the counts of checks and the
roadmap line. Run once, then decisions.py, paginate.py, footer.py and check_site.py. Safe to run again.

The pictures are from `playthrough_shots.gd -- sickness luck=97 until=1827-04-28 many=3`: a game in the valley of 1826
with its own luck, one of those in which the canker rash came the first winter. The page says so."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('sickness_1_the_switch', '257_the_switch'), ('sickness_2_word_comes_up_the_road', '258_word_comes_up_the_road'),
         ('sickness_4_keep_to_ourselves', '259_keep_to_ourselves'), ('sickness_5_down_with_it', '260_ruth_down_with_it'),
         ('sickness_6_a_watcher_asked_for', '261_a_watcher_asked_for'), ('sickness_8_gone_from_the_valley', '262_gone_from_the_valley')]
for src_name, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src_name}.png'):
        Image.open(f'{SHOTS_IN}/{src_name}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)

E = lambda t: html.escape(t, quote=False)
TREE = '../decisions/sickness.html'

T59 = 'A valley to start from, and the hungry winter'
T60 = 'A rule for sickness, with its switch'
M60 = 'STEP 60 · VERSION 0.0.4 EXTENDED · 25 DECEMBER 2026'
S60 = ("Sickness can now pass from one person to another: the canker rash, which some winters comes up the road. A household can "
       "nurse, watch with its neighbours, or keep to itself. Switched off, the game is exactly as it was.")


def fig(name, alt, cap):
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e60 = f'''<article class="log-entry" id="step60"><span class="meta">{M60}</span><h3>{E(T60)}</h3>
<p class="why"><strong>How we got here.</strong> <a href="step-59.html">Step 59</a> left a fever unbuilt. The valley had one sickness, the flux, and it comes from bad water. Nobody could take anything from anybody. Asked whether to start on the land round the valley, the owner said: "Yes. And a rule for sickness should be written." And while it was being built: "We should probably make sickness a rule that can be turned on and off." The decisions are on <a href="{TREE}">their page of the tree</a>.</p>
<p class="planned">Planned: a rule for a sickness that is caught from somebody, with one sickness to begin with. A switch for it, saved with each game. With the switch off, the game must play exactly as it did before.</p>
<ul>
<li><strong>The rule.</strong> A sickness is caught from somebody. It never starts in the valley by itself. It shows some days after it is taken, and can be passed on from the day before it shows. It runs its days and takes a toll on health each day. Whoever comes through it cannot take it again.</li>
<li><strong>One sickness to begin with: the canker rash</strong>, which is what Vermont called scarlet fever. A child's sickness, mostly. It shows two to five days after it is taken and lasts seven to eleven. It takes somebody lightly, plainly, badly or very badly. Of nursed children of three to nine in full health, about one in twenty-five dies.</li>
<li><strong>Who has had it already.</strong> Some people had it where they lived before. Of the Hales, Abel and Thomas have. Martha and Ruth have not. That is the same in every game.</li>
<li><strong>Where it comes from.</strong> Some winters it is about in the towns below, and word of it comes up the road. While it is, it may come into the valley with people who stop: a family come to settle, travellers at the table, a passer a family trades with, a wagon at the trading post.</li>
<li><strong>How it passes.</strong> In the house. Among the children of houses near each other. In the schoolroom. At a day's work in another house. By a sickbed.</li>
<li><strong>What can be done</strong> is what could be done in 1826. Somebody well of the house nurses the sick, three hours a day each, off their own work. A family with two down asks the Hales for somebody to watch at night. The household can keep to itself until it has passed. The school breaks up when a quarter of the scholars are down.</li>
<li><strong>The switch</strong> is in the Game section, and is saved with each game. It is on in a new game in the two ways to play that have no goal. It is off in a game saved before this step, and in the three ways that have a goal, which were measured without it.</li>
<li><strong>Each game has its own luck with it.</strong> When it is abroad, and who takes it, differ from one game to the next. A saved game plays on the same. The weather and the families still come the same every time.</li>
</ul>
<div class="shots">{fig('257_the_switch', 'The Game section on 1 October 1826: a ticked box, Sickness passes from person to person, and under it: On. No sickness in the valley, and no word of any in the towns below', '1 October 1826. The switch, in the Game section, and how things stand.')}{fig('258_word_comes_up_the_road', 'A notice on 1 December 1826: the canker rash is abroad. It says Abel and Thomas have had it, and Martha and Ruth have not', '1 December. Word comes up the road. The notice says who of the household has had it.')}</div>
<p><strong>One game, played.</strong> A new game in the valley of 1826, with its own luck, as every game a person starts has. This is one of the games in which it came the first winter; most have none that soon (see Measured). The household carried on, and sent Abel when a watcher was asked for.</p>
<p>On 11 January 1827 Lydia Pratt, nine, has it. An emigrant family's wagon had stopped at the trading post. The Hales are asked whether to keep to themselves, and carry on. On the 13th Ruth has it, and Martha nurses her. On the 17th Martha has it too, lightly. Abel nurses them both. Jonas Reed, who thinks well of the Hales, comes unasked to watch four nights. All three are over it by the 28th.</p>
<div class="shots">{fig('259_keep_to_ourselves', 'A card on 11 January 1827: the canker rash is in the valley. Two answers: keep to ourselves until it has passed, or carry on as we are, each with what it costs', '11 January. Asked once, when it is first in the valley. Each answer says what it costs.')}{fig('260_ruth_down_with_it', "Ruth Hale's card on 13 January 1827: sick, down with the canker rash since that day, Martha is nursing her; the Hales' cabin and barn in the snow behind", "13 January. Ruth's card says what she has and who is nursing her.")}</div>
<p>In March a peddler trading with the Ashbys brings it again. Daniel and Abigail Ashby take it, and then two of the Whitlocks, who had come to the valley on 28 March. Each family asks for a watcher. Abel, who has had it, goes both times. Seven took it in the two outbreaks. Nobody died.</p>
<div class="shots">{fig('261_a_watcher_asked_for', 'A card on 16 March 1827: the Ashbys ask for a watcher. Send Abel, who has had it; send Martha, who has had it now; or we cannot spare anyone', '16 March. The card says who has had it, and so who is safe by the bed.')}{fig('262_gone_from_the_valley', 'A notice on 6 February 1827: the canker rash has gone from the valley; three took it, in two houses; nobody died of it. The Game section beside it keeps the record', '6 February. Ten days after the last of it. The Game section keeps the record.')}</div>
<p><strong>To try it.</strong> It may be years before word comes. While nothing is about, the Game section has a button, "Let it go about below". Word comes that day. Whether it comes into the valley is as it would be.</p>
<div class="result"><strong>Measured:</strong> Checks: 1,188 before, 1,236 after, all passing. <strong>Off, it is not there.</strong> Three unattended runs made before the rule were made again with it off, and each ended exactly as before: the owner's valley a year on, and the hungry winter both ways. The valley's start record, made again with it off, is the same file but for the rule's own empty entry. <strong>On.</strong> Twelve games of two years in the valley of 1826, each with its own luck. In seven, no word of it ever came. In five it did. In four it came into the valley: four outbreaks of 15 to 24 people, and one of 8 still going when the two years ended. One child died, of 85 who took it. In its first winter the valley is four or five houses, and it comes in less often and takes fewer: of twenty games with word that winter, it came in during eight, and took one to five people.</div>
<div class="why"><strong>Not done, and known:</strong> there is one sickness. The numbers are estimates; the two that matter most, how often it is abroad and how often a party on the road carries it, are set for the game and not taken from a source. Neighbour families watch only with the Hales, not with each other. Nothing is done for the sick but nursing. No way to play is built on it, and the hungry winter starts with it off. How often it should come is <a href="{TREE}#how-often-should-it-come">a question for the owner</a>.</div>
</article>'''

n60 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the rule for sickness and its switch (48, new); 1,236 in all. The title screen's own: 39, none failed.</p>
<p><strong>What they show</strong></p><ul>
<li>The hungry winter begins with the rule off. The valley of 1826 begins with it on. A game saved before the rule loads with it off.</li>
<li>Switched on in an old game, the same people have had it as in a new one. A game given its own luck has another history to come, and the same people.</li>
<li>With the rule on and nobody sick, three weeks of October 1826 are the same three weeks as with it off.</li>
<li>With none abroad, a party at the table brings nothing. Abroad, a party carrying it gives it to one who can take it, and not to one who has had it.</li>
<li>A case from start to end: nothing shows for some days; the day before it shows it can be passed on; it shows; Martha nurses, three hours of her day; a day takes what the rule says, and a third more unnursed; it is over, and cannot be taken again.</li>
<li>With both the others down and Abel ill of the flux, nobody in the house can nurse. Jonas Reed's night by the bed tends one of the two.</li>
<li>With the door shut, Thomas does not take it at play from the Pratts' child. With it open he does. A child 364 m off does not.</li>
<li>A watcher asked for and sent: the family thinks better of the Hales. Declined: worse. A person already watching is not offered again.</li>
<li>In term the sick stay from school, and the Hales' children if the door is shut. With three of seven scholars down, the school breaks up.</li>
<li>Saved in the middle of it and loaded, the two games are the same five days on. Switched off in the middle of it, the sick are well and the dead stay dead.</li>
</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li><strong>Nobody would ever have seen it.</strong> As first built, every chance went by the valley's own seed. In that valley nothing is abroad before October 1830. So every game a person starts now has its own luck.</li>
<li><strong>It came up the road and nobody took it.</strong> The first version had every party on the road a small risk all the year round. In four and a half years, sixteen parties carried it into the valley and not one person took it. It now goes about in the towns below some winters, with word of it first, and comes in more often than not while it does.</li>
<li><strong>It went through the school.</strong> In an early game it came in the winter term, and twenty-seven took it in six weeks. The school now breaks up when a quarter of the scholars are down.</li>
<li><strong>A girl of fourteen died of a rounding.</strong> For her age the worst case took exactly all her health, so the last digit decided it. It now takes three quarters: nursed and well before, she lives.</li>
<li><strong>Abel was sent to two houses at once.</strong> A person already out watching was offered again to the next family.</li>
<li><strong>The same game saved twice was not the same text.</strong> A count written by the game and one read back from a file are written differently. The rule's counts are made whole again on loading.</li>
<li><strong>The valley's page</strong> called the sickness "Fell ill with the canker rash".</li>
<li><strong>What can't be caught here.</strong> Whether it comes too seldom, or too often, and whether it is any good to play. Those are for the owner.</li>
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


ALT = "A card in the snow, 11 January 1827: the canker rash is in the valley. Keep to ourselves until it has passed, or carry on as we are"
IMG60 = 'shots/259_keep_to_ourselves.jpg'


def go():
    write_step(60, 60, T59, T60, e60, n60,
               "Build log step 60: a rule for sickness that passes from person to person, the canker rash, and a switch for it. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 59</p>', 'of 60</p>')
        if f == 'step-59.html':
            t = t.replace('<span>This is the latest build.</span>', f'<a href="step-60.html">Step 60: {E(T60)} →</a>')
        if t != s:
            open(p, 'w').write(t)
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step60"' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Steps)', lambda m: card(60, T60, M60, S60, IMG60, latest=True), s, count=1, flags=re.S)
        assert s2 != s
        assert '<div class="step-grid">' in s2
        s = s2.replace('<div class="step-grid">', '<div class="step-grid">' + card(60, T60, M60, S60, IMG60), 1)
        s = re.sub(r'· \d[\d,]* automated checks passing as of step \d+\.', '· 1,236 automated checks passing as of step 60.', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-60.html' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: card(60, T60, M60, S60, IMG60, latest=True, home=True), s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> A rule for sickness that passes from person to person (the canker rash), with a switch to turn it on and off</li>'
               '<li><span class="badge next">Next</span> <a href="decisions/the-land-round-the-valley.html">The land round the valley</a>, from 1828 (<a href="design/plan-1828.html">a plan for it</a> is written); '
               '<a href="decisions/memory-paths-and-a-director.html">more paths for the family</a>, as the owner strikes from and adds to the list; '
               '<a href="decisions/ways-to-play.html#can-the-valley-and-the-sow-both-be-kept">the hungry winter played by a person</a>; '
               'and <a href="decisions/sickness.html#how-often-should-it-come">how often sickness should come</a></li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-60.html' not in s:
        rows = ('<tr><td><a href="log/step-60.html#field-notes">60</a></td><td>A rule for sickness, with its switch</td><td>the rule for sickness and its switch (48, new): a case from the morning it shows to the day it is over, nursing, '
                'watching, the door, the schoolroom, a save in the middle of it; three earlier runs made again with it off, ending the same; and 32 games each with its own luck. Playing found that, as first built, nobody would ever have seen it</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + rows + s[i:]
        s = re.sub(r'<span class="badge done">\d[\d,]* checks passing</span>&nbsp; as of step [^<]*</p>',
                   '<span class="badge done">1,236 checks passing</span>&nbsp; as of step 60 · 25 December 2026</p>', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-60' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        s = s[:j] + (' A rule for sickness that passes from person to person, with a switch (<a href="log/step-60.html">step 60</a>): the canker rash, which some winters comes up the road.') + s[j:]
        open(p, 'w').write(s)
    print('step 60 written')


if __name__ == '__main__':
    go()
