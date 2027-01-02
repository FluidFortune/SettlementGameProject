"""Step 63 on the site (1 Jan 2027): the meadows below, and the valley of 1826 made again. From the owner's "yeah add
the meadows and I think we have to remake." (1 Jan, to the two questions left with step 62 and the offer to go on).
One-off: writes log/step-63.html, the build log and home cards, the home page's status list, the field-notes row,
step 62's next link, the step counts, the counts of checks, the roadmap lines and two lines of the design handoff.
Run once, then decisions.py, design_extra.py, plan_1828.py, paginate.py, footer.py and check_site.py. Safe to run
again.

The pictures are from two games. `playthrough_shots.gd -- meadows`: the valley of 1826 played on to November 1828
with every request answered open-handedly; the player's own acts are sending somebody down the creek on 2 October
1826 and speaking for a common when the valley is asked. `playthrough_shots.gd -- meadows hard answer=stake stake=2
prefix=meadows_hard`: a game from March 1824 in which the household gives the hard answer (refuses, or sets hard
terms) wherever a request has one; the player's own acts are sending somebody down the creek on 4 March 1824, saying "staked" on
1 March 1828, and sending somebody to mark a piece on the next two mornings (two of that game's pictures are used). Under xvfb with a screen 1280 by 960:
the pictures of the Land section are taken in a window 1280 by 960, the rest at 1280 by 720."""
import html, os, re
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
SHOTS = [('meadows_1_the_valley_is_asked', '277_the_valley_is_asked'), ('meadows_2_how_it_was_settled', '278_how_it_was_settled'),
         ('meadows_5_mowing_in_the_meadows', '279_mowing_in_the_meadows'), ('meadows_7_the_summer_s_account', '280_the_summer_s_account'),
         ('meadows_8_the_herd_on_the_aftermath', '281_the_herd_on_the_aftermath'), ('meadows_9_the_valley_so_far', '282_the_valley_so_far'),
         ('meadows_hard_2_how_it_was_settled', '283_nobody_was_asked'), ('meadows_hard_4_who_holds_what', '284_who_holds_what')]
SIZE = {}
for src_name, dst in SHOTS:
    if os.path.exists(f'{SHOTS_IN}/{src_name}.png'):
        Image.open(f'{SHOTS_IN}/{src_name}.png').convert('RGB').save(f'{ROOT}/shots/{dst}.jpg', quality=85)
    SIZE[dst] = Image.open(f'{ROOT}/shots/{dst}.jpg').size

E = lambda t: html.escape(t, quote=False)
TREE = '../decisions/the-meadows-below.html'

T62 = 'The sites in the country, and finding them'
T63 = 'The meadows below'
M63 = 'STEP 63 · VERSION 0.0.4 EXTENDED · 1 JANUARY 2027'
S63 = ("Thirty-four acres of hay ground a mile down the creek, and the valley's first question of whose. The families settle it by "
       "their voices, unless the Hales have the say. And the valley of 1826 made again, knowing what its three years found.")


def fig(name, alt, cap):
    w, h = SIZE[name]
    return f'<figure><img src="../shots/{name}.jpg" alt="{html.escape(alt)}" width="{w}" height="{h}" loading="lazy"><figcaption>{cap}</figcaption></figure>'


e63 = f'''<article class="log-entry" id="step63"><span class="meta">{M63}</span><h3>{E(T63)}</h3>
<p class="why"><strong>How we got here.</strong> <a href="step-62.html">Step 62</a> put places in the land round the valley, and nothing could be done with any of them. Asked whether to go on to the meadows, and whether the valley of 1826 should be made again, the owner answered on 1 January: "yeah add the meadows and I think we have to remake."</p>
<p class="planned">Planned, from <a href="../design/plan-1828.html">the plan for 1828</a>: "Mow or pasture the meadows below. This is the hay answer. Whose they are is your first political question (29 Nov): common, shares, or first to stake." And the owner, 24 December: "The meadows below should be a community decision unless the Hales turn out to be authoritarian." Until the question comes, the valley must play exactly as it did. How each part was decided is in <a href="{TREE}">the decision tree</a>.</p>
<ul>
<li><strong>The valley of 1826, made again.</strong> Its record was made before there were places to find. Made again by the same command, it begins with what its three years found: word of the mill seat (Amos Whitlock, by the fire, May 1824) and of the meadows (Silas Merrow, that October). Nobody from the valley had seen either.</li>
<li><strong>When the valley is asked.</strong> Once somebody from the valley has stood in the meadows, there are at least two other families, and there is reason to want hay ground: the herd has had a summer on the high ground, or a family has run short. Once, between 1 March and 15 September. While the meadows are only heard of, nothing is asked.</li>
<li><strong>The families settle it.</strong> Each household has one voice, the Hales' among them, and most voices carry it. A family's voice comes from its circumstances. Short of hay, or more cattle than its hands can mow for: shares. Cattle, and three who can mow: staking. No cattle: a common. The card gives every voice with its reason.</li>
<li><strong>What the Hales' voice is worth.</strong> One voice, and the families that think well of them: a family with no firm reason of its own that is friendly with the Hales goes with them.</li>
<li><strong>Unless the Hales have the say.</strong> Where the household has refused or set hard terms more often than it has shared or traded fairly, nobody is called together. Its word is how it is, and the families that would have had it otherwise think the worse of it. Or it puts the question to them after all.</li>
<li><strong>Three ways to hold them.</strong> In common: any household mows there, and when the hay is off the valley's herd has what is left. In shares: one to every household, dealt again each June. First to stake: a piece is 4 acres and a day's work to mark (Land section, "Stake a piece for the household"), and the families begin on the second morning.</li>
<li><strong>The hay.</strong> Nothing down there is worked hour by hour. The meadows keep one account a year: what grew, a ton to the acre; what each household cut; what the herd ate; what a flood spoiled. A household goes down when a stint there, less the walk, brings more than a stint by its house.</li>
</ul>
<div class="shots">{fig('277_the_valley_is_asked', 'A card over a grey, wet morning: The meadows below: whose are they to be? with four answers under it: hold them in common, divide them in shares, let them be staked, keep out of it', 'The valley of 1826, played open-handedly. Abel was sent down the creek on 2 October 1826. On 1 March 1828 the valley is asked.')}{fig('278_how_it_was_settled', 'A card: The meadows below are to be held in common, by 12 of 16 voices, with the households listed under in common, in shares and first to stake', 'The Hales spoke for a common. Twelve of sixteen voices.')}</div>
<div class="shots">{fig('279_mowing_in_the_meadows', 'Wide green flats with small figures mowing, a pile of stones in the foreground, wooded hills behind, and the household list saying Abel and Martha Hale are mowing in the meadows below', '8 July 1828. Abel and Martha mowing in the meadows, in the middle, and two of the six others who were mowing there that morning. The stones are the cairn where Abel first stood.')}{fig('280_the_summer_s_account', 'The valley from far back and the Land section beside it: held in common since 1 March 1828, this summer 74,957 lb grown so far and 35,230 lb cut, and how the households spoke', 'The Land section that morning, under the meadows: how they are held, the summer so far, and how each household spoke.')}</div>
<div class="shots">{fig('281_the_herd_on_the_aftermath', 'Fourteen cattle grazing on green flats beside the creek, and the Animals section saying the herd is down on the aftermath of the meadows below until 15 October', '21 September. The hay is off and the high ground is eaten down: the herd is on the aftermath, fourteen head.')}{fig('282_the_valley_so_far', 'The page The valley so far: under How it decides, the meadows below, the families settled it together; under What it lives on, hay mown in the valley and in the meadows below; under What it holds in common, the meadows below the valley, 33.9 acres', 'The valley so far, 2 November: the meadows under how the valley decides, what it lives on, and what it holds in common.')}</div>
<div class="shots">{fig('283_nobody_was_asked', 'A card in another game: The meadows below go to whoever stakes them first. The Hales said how it is to be, and nobody was asked. Left to themselves, eleven of the 13 other families would have had it otherwise', 'Another game, from March 1824, in which the Hales refused, or set hard terms, wherever they could. On 1 March 1828 nobody was called together, and they said staked.')}{fig('284_who_holds_what', 'The valley from far back and the Land section beside it: for whoever stakes them, settled by the Hales alone; staked so far, the Hales 7.9 acres, the Fosses 7.9 acres and five more; none is left unstaked; and what each family would have said', 'The Hales marked a piece on each of the next two mornings. By 10 March it was all staked: the Hales 7.9 acres, the Fosses 7.9, four families 4 each, the Orcutts the 2.2 left.')}</div>
<div class="result"><strong>Measured:</strong> Checks: 1,295 before, 1,351 after, all passing. <strong>The valley plays as it did:</strong> six unattended games made at the build before, and again after with the meadows switched off, end the same in every part but the new, empty record. <strong>The valley of 1826, played open-handedly:</strong> whatever the Hales said, the families held the meadows in common: by 12 of 16 voices, by 7 against 6 and 3 when the Hales spoke for shares, by 9 against 6 and 1 when they spoke for staking. That summer the meadows gave 34.3 tons, all that grew, and the valley's own grass 4.4, against 32.5 the year before. A stint in the meadows brought 133 kg; a stint by a house, 48 to 88. On 1 October nobody was short of hay; a year earlier five families were. <strong>Where the Hales have the say</strong> (unattended games from 1824, played hard): staked, with nobody sent, seven families took all but 2.2 acres in eight days. In shares, seven households mowed theirs out and seven left theirs standing. Every game ended "no problems".</div>
<div class="why"><strong>Not done, and known:</strong> until the valley has settled whose they are, nobody mows there, so a household alone in the valley cannot use them. The hay comes home with the mowers: carting it a mile is not worked out. Under shares and staking nothing grazes the aftermath. A piece has no shape on the ground, and the map shows no holding. <strong>For the owner:</strong> the numbers are Claude's (a family goes with the Hales once it is friendly; a piece is 4 acres; the families wait two days). In the valley of 1826 one voice in sixteen did not change the outcome: whether that is right for a player is his to say. Clark Beddows's offer to take the herd is still not built; its terms are his.</div>
</article>'''

n63 = '''<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> the meadows below (54, new); the sites and finding them (40 to 42, with the valley made again); 1,351 in all. The Land section's own, which need the scene: 15, none failed.</p>
<p><strong>What they show</strong></p><ul>
<li>Twenty days into the valley of 1826 nothing is said of the meadows. Heard of and never seen: one line in the journal that year, and nothing asked.</li>
<li>Not asked without a reason to want hay ground, before 1 March or after 15 September, or with only one other family. Asked once.</li>
<li>Each kind of family speaks as its circumstances have it. A friendly one with no firm reason goes with the household. No friendship talks a family with no cattle into staking.</li>
<li>Most voices carry it. Standing even, the household's voice does, if it is one of those even.</li>
<li>In July the whole summer's grass stands, 34.3 tons. The walk is 0.6 hours there and back, and is not worth it while a stint by the house brings as much.</li>
<li>In a common the aftermath is the herd's once haying has closed, and not before. A flood in July lays half of what stands flat, once.</li>
<li>In shares a household mows its own and no more. A family come since the dealing has none until June.</li>
<li>Staking: one piece at a time, eight hours; the families from the second morning; then none is left for anybody. A family gone from the valley leaves its piece open again.</li>
<li>Where the household has the say nobody calls a meeting, and The valley so far says nobody was asked.</li>
<li>All of it is kept in a save. The valley of 1826 begins knowing what its three years found.</li>
</ul>
<div class="why"><strong>What looking caught that the checks didn't</strong><ul>
<li><strong>The question came a year early.</strong> Clark Beddows brings the lesson of laying in more hay from where he drove cattle, and the rule took that for a family that had run short. It now asks whether a family has run short here.</li>
<li><strong>The Hales' voice carried everything.</strong> At the first number, every family without a firm reason went with the household, whichever way it spoke: the Hales deciding, with a count written under it. A family now goes with them only once it is friendly. Then the opposite showed: in this valley no voice of theirs changes the outcome. It is close (7 to 6 and 3), and it is what the count says.</li>
<li><strong>A family "went with them" where nobody had been asked.</strong> Where the Hales have the say, the card now gives what each family would have said left to itself.</li>
<li><strong>The herd was still "up on the high ground".</strong> In the picture of the herd on the aftermath, the Animals section said so. It now says where the herd is, and what is left for it there.</li>
<li><strong>The remade record carried a sickness.</strong> The command that makes it runs with the rule for sickness on, and wrote who had had what. The record's writer leaves that out now. The two ways that start from the record play as they did: twelve games, each the twin of one before.</li>
<li><strong>What can't be caught here.</strong> Whether a player would rather have the say than ask, and whether one voice in sixteen feels like a voice.</li>
</ul></div></section>'''

HANDOFF = [('design/handoff-4.html',
            'It may fit later if he turns out to be "that guy."',
            'It may fit later if he turns out to be "that guy." Since <a href="../log/step-63.html">step 63</a> the first such question is in the game, over the meadows below: each family\'s voice comes from its cattle, its hands and whether it has run short of hay, and where the Hales have refused and set hard terms more often than not, theirs is the only word.'),
           ('design/handoff-6.html',
            'No cooperative ownership yet.',
            'Since <a href="../log/step-63.html">step 63</a> the meadows below the valley may be held in common or divided in shares, as the families settle it. No cooperative ownership of farmland yet.')]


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


ALT = "A card in the game: The meadows below: whose are they to be? with four answers under it"
IMG63 = 'shots/277_the_valley_is_asked.jpg'


def card(n, title, meta, summ, img, latest=False, home=False):
    w, h = Image.open(f'{ROOT}/{img}').size
    if latest:
        no = f'Step {n}' + ('' if home else ' · latest')
        return (f'<a class="latest-card" href="log/step-{n}.html"><img src="{img}" alt="{html.escape(ALT)}" width="{w}" height="{h}">'
                f'<span><span class="step-no">{no}</span><strong>{E(title)}</strong><span class="step-meta">{meta}</span><span class="step-sum">{E(summ)}</span><span class="cta-text">Read step {n} →</span></span></a>')
    return (f'<a class="step-card" id="step{n}" href="log/step-{n}.html"><img src="{img}" alt="" loading="lazy" width="320" height="{round(320 * h / w)}"><span class="step-no">Step {n}</span>'
            f'<strong>{E(title)}</strong><span class="step-meta">{meta}</span><span class="step-sum">{E(summ)}</span></a>')


def go():
    write_step(63, 63, T62, T63, e63, n63,
               "Build log step 63: the meadows below. Thirty-four acres of hay ground a mile down the creek, and whose they are: settled by the families' voices, or by the Hales alone where they have the say. And the valley of 1826 made again. Planned, built and measured, with screenshots from the game and field notes.",
               '<span>This is the latest build.</span>')
    for f in sorted(os.listdir(f'{ROOT}/log')):
        p = f'{ROOT}/log/{f}'
        s = open(p).read()
        t = s.replace('of 62</p>', 'of 63</p>')
        if f == 'step-62.html':
            t = t.replace('<span>This is the latest build.</span>', f'<a href="step-63.html">Step 63: {E(T63)} →</a>')
        if t != s:
            open(p, 'w').write(t)
    p = f'{ROOT}/buildlog.html'
    s = open(p).read()
    if 'id="step63"' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Steps)', lambda m: card(63, T63, M63, S63, IMG63, latest=True), s, count=1, flags=re.S)
        assert s2 != s
        assert '<div class="step-grid">' in s2
        s = s2.replace('<div class="step-grid">', '<div class="step-grid">' + card(63, T63, M63, S63, IMG63), 1)
        s = re.sub(r'· \d[\d,]* automated checks passing as of step \d+\.', '· 1,351 automated checks passing as of step 63.', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/index.html'
    s = open(p).read()
    if 'log/step-63.html' not in s:
        s2 = re.sub(r'<a class="latest-card".*?</a>(?=<h3>Find your way)', lambda m: card(63, T63, M63, S63, IMG63, latest=True, home=True), s, count=1, flags=re.S)
        assert s2 != s
        s = s2
        old_next = re.search(r'<li><span class="badge next">Next</span>.*?</li>', s).group(0)
        new = ('<li><span class="badge done">Done</span> The meadows below: hay ground a mile down the creek, and whose it is, settled by the families\' voices or by the Hales alone where they have the say; and the valley of 1826 made again, knowing what its three years found</li>'
               '<li><span class="badge next">Next</span> The owner\'s to choose: <a href="decisions/the-summer-pasture.html#when-does-clark-take-over-and-on-what-terms">Clark Beddows\'s offer to take the herd</a>, whose terms are his to give; '
               '<a href="decisions/the-land-round-the-valley.html#the-beavers-in-for-1828">the beaver meadow</a>, when he says; '
               '<a href="decisions/memory-paths-and-a-director.html">more paths for the family</a>, as he strikes from and adds to the list; '
               '<a href="decisions/ways-to-play.html#can-the-valley-and-the-sow-both-be-kept">the hungry winter played by a person</a>; '
               'and <a href="decisions/sickness.html#how-often-should-it-come">sickness played by a person</a>, to see whether it comes about as often as it should</li>')
        s = s.replace(old_next, new, 1)
        open(p, 'w').write(s)
    p = f'{ROOT}/fieldnotes.html'
    s = open(p).read()
    if 'log/step-63.html' not in s:
        rows = ('<tr><td><a href="log/step-63.html#field-notes">63</a></td><td>The meadows below</td><td>the meadows below (54, new): when the valley is asked and when it is not, each family\'s voice from its circumstances, '
                'how the voices are counted, the hay and the walk, the herd on the aftermath, a flood, shares, staking, and the household that has the say; the Land section\'s own 15; '
                'and six unattended games before and after with the meadows off. Looking found that the question came a year early, and that the Hales\' voice at first carried everything</td></tr>')
        i = s.rindex('</tbody>')
        s = s[:i] + rows + s[i:]
        s = re.sub(r'<span class="badge done">\d[\d,]* checks passing</span>&nbsp; as of step [^<]*</p>',
                   '<span class="badge done">1,351 checks passing</span>&nbsp; as of step 63 · 1 January 2027</p>', s, count=1)
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap.html'
    s = open(p).read()
    if 'step-63' not in s:
        old = "<h3>Built that the roadmap didn't list</h3><p>"
        i = s.index(old)
        j = s.index('</p>', i)
        assert s[i:j].endswith('Nothing can be done with a site yet.'), s[j - 80:j]
        s = s[:j - len(' Nothing can be done with a site yet.')] + (' The meadows below, the first of those sites to be used (<a href="log/step-63.html">step 63</a>): whose they are is settled by the families\' voices, or by the Hales alone where they have the say; held in common, divided in shares, or staked; and hay from them that summer.') + s[j:]
        open(p, 'w').write(s)
    p = f'{ROOT}/roadmap-forward.html'
    s = open(p).read()
    if 'step-63' not in s:
        old = "heard of from people coming up the road and seen by whoever goes down the creek. Nothing can be done with them yet.</p>"
        assert s.count(old) == 1
        s = s.replace(old, "heard of from people coming up the road and seen by whoever goes down the creek.</p>"
                           '<p>And they are used (<a href="log/step-63.html">step 63</a>). Once somebody has stood in them the valley is asked whose they are to be, and the families settle it: in common, in shares, or first to stake. '
                           'In the valley of 1826 they held them in common, mowed 34 tons there in the summer of 1828, and nobody was short of hay that October. Farmland there is later.</p>', 1)
        s = s.replace('<p class="meta-line">The land: step 61. Its sites: step 62. Its use: from 1828</p>', '<p class="meta-line">The land: step 61. Its sites: step 62. The meadows: step 63</p>', 1)
        open(p, 'w').write(s)
    # The design handoff, "Where the game stands": two lines the meadows bear on.
    for f, old, new in HANDOFF:
        p = f'{ROOT}/{f}'
        s = open(p).read()
        if 'log/step-63.html' not in s:
            assert s.count(old) == 1, (f, s.count(old))
            open(p, 'w').write(s.replace(old, new, 1))
    print('step 63 written')


if __name__ == '__main__':
    go()
