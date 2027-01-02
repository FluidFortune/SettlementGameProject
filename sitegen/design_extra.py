"""Design docs index, Peter's first-agreement page, interactive script, styles, and the nav link on every page."""
import re, glob, html, sys
sys.path.insert(0, '/home/claude/sitegen')
ROOT = '/home/claude/projectsettlement'
import importlib.util
spec = importlib.util.spec_from_file_location('d', '/home/claude/sitegen/design.py')
# reuse page() without re-running the whole generator
src = open('/home/claude/sitegen/design.py').read()
ns = {}
exec(src[:src.index('# ---------------------------------------------------------------- images')], ns)
page = ns['page']
L = lambda n, pre='': f'<a href="{pre}log/step-{n:02d}.html">step {n}</a>'

# ---------------------------------------------------------------- the first community agreement (Peter)
ag = f'''<section class="section narrow dhandoff"><p class="eyebrow"><a href="../design.html">Design docs</a> / The first community agreement</p>
<h2>The first community agreement</h2><p class="dcredit">Peter (ChatGPT), responding to the owner · 29 November 2026</p>
<p class="lead">Peter's response to the valley's first rule: the agreement between Abel Hale and Ezra Pratt that later claims leave public ways to the water. It's kept as written.</p>
<article class="dsection">
<p>And there it is. <strong>The first political institution in Settlement isn't a government. It's an agreement between two families about the use of land.</strong></p>
<p>What I particularly like is that you've deliberately left the Hales' motivations unresolved. Encouraging settlement can be simultaneously an act of generosity and an economically advantageous strategy.</p>
<p>If Abel eventually becomes a successful builder, farmer or merchant, every additional household represents a potential customer. Providing free access to water encourages population growth, which creates a larger market for his future enterprises.</p>
<p>Public infrastructure and private economic ambition are not necessarily contradictory.</p>
<h3>The first community agreement</h3>
<p>You've effectively established several foundational principles before the community even has a name:</p>
<ul><li>Recognition of individual land claims.</li><li>Reservation of public access to essential natural resources.</li><li>Anticipation of future population growth.</li><li>Recognition that unrestricted private ownership can impede development.</li><li>Joint decision-making between established households.</li><li>Different treatment of existing and future property claims.</li></ul>
<p>That last one is particularly fascinating.</p>
<p>The Hales and the Pratts are effectively <strong>grandfathering their own property claims</strong> while establishing regulations for subsequent settlers.</p>
<p>That isn't necessarily malicious. It may be a perfectly pragmatic decision. But it creates a distinction between founding families and newcomers that could have consequences generations later.</p>
<h3>The physical geography becomes political history</h3>
<figure class="dfig"><img src="img/agreement_land.png" alt="Diagram: the Hale and Pratt claims side by side on the creek, marked original; two future claims further along, with public access lanes between them running from the creek up to the high ground" width="1400" height="1081" loading="lazy"><figcaption>Conceptual land allocation following the founding agreement. Not an actual map of the current game world. <span class="dfig-credit">Diagram by Peter.</span></figcaption></figure>
<p>Imagine that 200 years later, those original public access lanes have become municipal streets, while the original Hale and Pratt properties have been subdivided into commercial or residential districts.</p>
<p>A modern street network could retain irregularities because of an agreement made between two frontier families in the 1820s.</p>
<p>That's how real communities acquire their distinctive physical character.</p>
<h3>The emergence of political power</h3>
<p>There's another subtlety here: Abel Hale has no formal authority to regulate future land claims.</p>
<p>Yet he is doing so anyway, with the agreement of the Pratts.</p>
<p>Where does that authority come from?</p>
<ul><li>Seniority as a founding resident.</li><li>Practical knowledge of the surrounding land.</li><li>Established relationships.</li><li>Control of existing resources.</li><li>Recognition of his leadership by others.</li></ul>
<p>You're establishing <strong>de facto political authority before de jure political authority exists.</strong></p>
<p>Eventually, newcomers might question why the founding families possess the right to establish rules. That could become the impetus for a community council, a written charter, equal representation or some other governance arrangement.</p>
<h3>Not everything needs to be a player decision</h3>
<p>I also agree with your correction to Claude. Making this a predetermined founding event rather than a selectable policy is a useful narrative distinction.</p>
<div class="table-wrap"><table><thead><tr><th>Event type</th><th>Purpose</th></tr></thead><tbody>
<tr><td>Foundational event</td><td>Establishes the world's initial historical circumstances</td></tr>
<tr><td>Player decision</td><td>Determines how the community responds to competing interests</td></tr>
<tr><td>Emergent event</td><td>Results from interacting simulation systems</td></tr>
<tr><td>Historical consequence</td><td>Reflects decisions made earlier in the community's development</td></tr></tbody></table></div>
<p>The public-access agreement is a foundational event. The agricultural ownership question becomes a player decision. A subsequent dispute over the privileges of founding families could become an emergent event.</p>
<p>This gives Settlement some narrative structure without predetermining the community's ultimate political character.</p>
<p>And importantly, <strong>don't resolve whether the Hales are altruists or opportunists through a hidden personality flag.</strong> Let their subsequent actions establish their reputation.</p>
<p>They could become respected community founders, wealthy benefactors, exploitative landowners or some complicated combination of all three.</p>
<p>The player might not even know which direction they're taking them until they've made several generations' worth of decisions.</p>
<p>We've gone from Abel chopping firewood to the philosophical origins of property rights, public infrastructure, political legitimacy and inherited privilege.</p>
<p>And the Pratts haven't even unpacked their wagon yet. 🤣</p>
</article>
<aside class="dstands" aria-labelledby="stands-h"><h3 id="stands-h">Where the game stands</h3><p>As of step 18 (29 November 2026).</p><ul>
<li><span class="badge done">In the game</span> The agreement is a founding event with a pop-up, not a player choice. It applies to claims staked after it; the Hale and Pratt claims stay as they are ({L(18, '../')}).</li>
<li><span class="badge done">Agreed</span> No hidden personality flag. Abel Hale is significant but not a declared character arc; his reputation comes from what happens in play.</li>
<li><span class="badge part">Proposed</span> Record which households are founding households now, so a later dispute over founders' privileges has the facts to work from, and a save upgrade never has to invent them.</li>
<li><span class="badge todo">Later</span> The ways to the water as the valley's first streets: paths already wear in where people walk ({L(8, '../')}); the first road, a wagon trail behind the Hales, is cut in summer 1826 ({L(25, '../')}).</li>
<li><span class="badge next">Open</span> The four event types are a useful way to label the <a href="../decisions.html">decision tree</a>.</li></ul></aside>
<nav class="pager" aria-label="Design docs"><a href="../design.html">← Design docs</a><a href="handoff.html">Design handoff →</a></nav></section>'''
open(f'{ROOT}/design/first-agreement.html', 'w').write(page('Settlement — The first community agreement', "Peter's response to the valley's first rule: the agreement between Abel Hale and Ezra Pratt about public ways to the water.", ag, foot='The first community agreement'))

# ---------------------------------------------------------------- index: design.html
TRACK = [
    ('Politics before government: the first agreement as a founding event', 'In the game', 'done', f'The ways-to-the-water agreement ({L(18)}).', 'Agreement letter; handoff §9'),
    ('No hidden personality flag for the Hales', 'Agreed', 'done', 'The owner: Abel Hale is significant but not a declared character arc.', 'Agreement letter; handoff §29'),
    ('Simulation separate from the drawing (another engine stays possible)', 'In the game', 'done', f'Since {L(1)}.', 'Handoff §25, §31'),
    ('The original world is never restarted; saves upgrade', 'In the game', 'done', f'Since {L(3)}; the Pratts arrive in older saves after loading.', 'Handoff §30'),
    ('Detailed households, simpler neighbors', 'In the game', 'done', f'The Pratts run on a daily plan ({L(18)}).', 'Handoff §5, §31'),
    ('Exchange between households, with careful bookkeeping', 'In the game', 'done', f'Goods and work between real stores, a ledger, debts, requests and deals ({L(19)}).', 'Handoff §4, §27'),
    ('Ownership records and labor accounting per household', 'In the game', 'done', f'Work between households is in the ledger by person and household ({L(19)}); founding households, holdings and leases are recorded ({L(26)}).', 'Handoff §26, §27'),
    ('A reusable decision engine; the first agreement as its first entry', 'Groundwork', 'part', f'Triggered by conditions, not dates. A director now decides by rules what comes forward next, from openings the simulation already has rules for; two are built ({L(55)}). An experimental link, off by default, lets a language model pick among what the rules allow ({L(56)}).', 'Handoff §28'),
    ('Households argue from their circumstances, not scripted lines', 'In the game', 'done', f'Over the meadows below each family\'s voice comes from its cattle, its hands and whether it has run short of hay, and is shown with its reason ({L(63)}). Abel\'s pro-private-ownership line in the sample farmland card is out; where the Hales have refused and set hard terms more often than not, theirs is the only word, which is the owner\'s "that guy."', 'Handoff §22'),
    ('Record founding households now', 'In the game', 'done', f'The Hales and the Pratts, recorded with the first agreement, for a later dispute over founders\' privileges ({L(26)}).', 'Agreement letter; handoff §30'),
    ('The farmland question: cooperative, private, mixed or postpone', 'Open', 'next', f'The owner, 3 December: first a summer pasture of wild grass on the valley\'s high ground from 1827 (built: {L(53)}); from about 1828, when the uplands plainly won\'t carry the hay, the adjacent land, pasture first and farmland later, and where exploration and the region begin. The meadows it begins with are in the land and can be found ({L(62)}). Once somebody has stood in them the valley is asked whose they are, and the families settle it: in common, in shares, or first to stake ({L(63)}). That is hay ground and fall pasture. Ploughland, and whose it is, is still open.', 'Handoff §10–14'),
    ('Event types: foundational, player decision, emergent, consequence', 'In the game', 'done', f'Ezra Pratt\'s curing offer is a player decision fixed to a date, with consequences that run on: pigs, a smokehouse, paid work, regard ({L(20)}).', 'Agreement letter'),
    ('Humor: petitioners, a livelier journal, the suspiciously wealthy relative', 'Later', 'todo', f'Petitioners exist now (the Pratts\' requests, {L(19)}). The owner, before 0.0.4: "At this stage keep things plain. Humor later. This era feels humorless."', 'Handoff §4'),
    ('A family that leaves when it is treated badly', 'In the game', 'done', f'The Pratts leave when they think badly of the Hales for long enough; hunger counts only after the curing offer. A warning first, a chance to mend ({L(21)}).', 'Owner; handoff §15–17'),
    ('Community character from behavior (cohesion, trust, autonomy…)', 'Groundwork', 'part', f'The Hales\' children now watch how their father deals with the neighbors, and each child keeps a tally (shared, traded, kept, refused) ({L(20)}); from 1826 it takes in the hay money too, and Thomas\'s card says what he\'s learning from it ({L(35)}). Whether the Hales build a co-op or become the valley\'s proprietors is left to the player. A page, The valley so far, now reads the record and says what the place has become, each line with its date, and every answer the household gives a neighbor is counted ({L(54)}).', 'Handoff §15–17, §29'),
    ('The creek as a real barrier; a footbridge the player places', 'In the game', 'done', f'Wading by depth, current and age; ice; floods stop everyone. The footbridge snaps square to the creek, a path wears in to it, and a big flood can take it ({L(22)}).', 'Early game §2, §25'),
    ('Paths to wagon tracks, as traffic grows', 'In the game', 'done', f'Traffic up the valley is counted; in summer 1826 a wagon trail is cut behind the Hales\' lot, together or not ({L(25)}). The player cuts more ({L(47)}).', 'Early game §3; owner'),
    ('A project queue with priorities, suspend and resume', 'In the game', 'done', f'Projects in the player\'s order, set aside and taken up again; outside help goes to the top ({L(24)}).', 'Early game §21'),
    ('The original cabin put to use (guests, storage, workshop, rental)', 'In the game', 'done', f'Leased: to Clark Beddows for his work ({L(26)}), and to the Ashbys on terms the Hales set ({L(29)}).', 'Early game §4; handoff §26'),
    ('Visitors before the Pratts, and salt by barter', 'In the game', 'done', f'A merchant with salt in June and September, a trapper in October, travelers now and then; each pauses the game ({L(23)}). From 1826 the merchant takes coin as well ({L(35)}).', 'Early game §5, §11'),
    ('Clark "The Phantom" Beddows: winter 1824–25, if the log cabin is built', 'In the game', 'done', f'Labor, a bull for Bessie (she calves the next summer) and the improved stove, for the old cabin; gone in March 1825. Fallback: a later neighbor\'s bull; the stove from a carpenter in 1825 ({L(23)}).', 'Early game §12'),
    ('The old cabin put to use: leased to a later family while they build', 'In the game', 'done', f'Clark\'s winter was its first lease ({L(26)}). The Ashbys come on 9 October 1826, too late to build, and lease it at a rent the Hales set: free, fair, a share, or taking advantage of them ({L(29)}).', 'Early game, the old cabin'),
    ('Record now, simulate later: keep what later eras need to explain themselves', 'Agreed', 'done', f'Stable records with dates and histories for buildings, claims, roads, rights of way, leases and agreements; the wagon road\'s alignment, purpose, builders, ford, condition and mending (steps 22 to 31). No freeway engine in the cabin years.', 'Thinking Forward §37, §55'),
    ('A corridor kept apart from the roads that serve it; crossings as records', 'Open', 'next', 'Today the valley trail\'s record is both corridor and road; the footbridge and ford aren\'t records of their own.', 'Thinking Forward §21, §38'),
    ('Unbuilt and cancelled proposals kept in the record', 'Open', 'next', 'Today a trail put off with "later" is deleted the next year.', 'Thinking Forward §28'),
    ('Historical maps and a planning archive', 'Later', 'todo', 'Needs dated geometry; nothing is old enough to need it yet.', 'Thinking Forward §36, §56'),
    ('Guardrails: no forced urbanization, no technology before its time, terrain that matters, history kept', 'Agreed', 'done', 'How the build has gone so far; now written down.', 'Thinking Forward §40'),
    ('Knowledge held by people, passed on by teaching and practice', 'In the game', 'part', f'Curing from Ezra ({L(20)}); skills grow by doing; families copy what they see working and newcomers bring practices ({L(34)}); from step 50 all year, from the day they come, the Hales\' ways most when they\'re well thought of ({L(50)}). A place in the country is heard of, seen or measured, and the record says by whom ({L(62)}). Not yet: knowledge that leaves with a person.', 'Early game §7, §9'),
    ('Spoilage to the pigs, the rest to compost', 'In the game', 'done', f'({L(21)}); spoiled meat buried, not fed ({L(23)}).', 'Early game §6'),
    ('Exploration without a completion mechanic', 'In the game', 'part', f'Discovery through ordinary work and limited, chosen trips; no map percentages. The land round the valley is drawn and mapped ({L(61)}), and the places in it are heard of from travellers, come on at the valley\'s work, or found by sending somebody for a day; the list never says how much is left ({L(62)}). Not yet: the land itself is open to the eye from the first day, and so is the valley.', 'Early game §8–10'),
    ('Thomas Hale: records kept from childhood, no ideology assigned', 'Groundwork', 'part', f'Children record what they see ({L(20)}); Thomas\'s card now says what he\'s learning from where the hay money goes ({L(35)}). Thomas is eight at the start (owner; the document was edited to match).', 'Early game §17–19'),
    ('Household aspirations and quality of life', 'Later', 'todo', 'See also <a href="design/thomas-hale.html">The Many Lives of Thomas Hale</a>: nine ways the second generation could turn out.', 'Early game §14'),
    ('Governance, legitimacy, political preferences', 'Groundwork', 'part', f'A first shared plan: the township laid out in the winter of 1826, led by Abel with Thomas, by Thomas, or by Abel; and the first talk of a shared ditch ({L(37)}). The first thing settled by a count of the households\' voices, each with its reason, or by the Hales alone where they have the say: the meadows below ({L(63)}). No office, no meeting that recurs, no rule for how the next thing is settled.', 'Handoff §19–20'),
    ('A trading post on the road, then a store', 'In the game', 'done', f'Jonas Reed, from 1826, on a spot across the road whose terms the Hales set ({L(36)}); his store in 1827 ({L(40)}).', 'Owner, 30 Nov'),
    ('A school by 1828, by every family\'s labor', 'Modified', 'done', f'A schoolroom onto the Hales\' barn, asked for in September 1827 and raised before the winter term ({L(42)}); first built as a schoolhouse in May ({L(39)}). The children are in it from nine to one in the winter term ({L(43)}). A schoolhouse of its own later.', 'Owner, 30 Nov and 1 Dec'),
    ('Families who come together and lean on each other', 'In the game', 'done', f'Parties take lots side by side or share one, raise each other\'s cabins, share food ({L(41)}). Neighbors look in on the Hales when their barrel or store is empty; fresh pork the Hales can\'t keep goes to them ({L(45)}).', 'Owner, 1 Dec'),
    ('Credit: a family\'s standing with the storekeeper', 'In the game', 'done', f'Reed\'s book: flour or a cow on account, settled at harvest; standing rises and falls ({L(41)}).', 'Owner, 1 Dec'),
    ('A side panel like The Clinician: solid, one section at a time', 'In the game', 'done', f'Twelve sections in a grid, a line of summary each; only the one clicked opens ({L(44)}).', 'Owner, 1 Dec'),
    ('A family running short acts: water first, butchering, hunting in winter, the animals fed only from what the family can spare', 'In the game', 'done', f'After the Hales died of thirst in the owner\'s winter of 1825–26 ({L(45)}).', 'Owner, 1 Dec'),
    ('Lending a neighbour a hand with what they\'re building; work as currency', 'In the game', 'done', f'Click a neighbour\'s building going up: a morning, a day or two days, as change work they pay back in hours, or as a gift ({L(46)}).', 'Owner, 2 Dec'),
    ('Paths, lanes and trails the player plots, each a record of what it joins and who cut it', 'In the game', 'done', f'Woods trails, footpaths, stone walks, lanes up to the houses, wagon trails; the terrain decides where they go, people walk them ({L(47)}). Not yet: growing over, mending, travellers keeping to them.', 'Owner, 2 Dec; Thinking Forward §21, §40'),
    ('Hay for every family with cattle: their own meadows, hay bought and lent between families, Reed\'s stack', 'In the game', 'done', f'The families of 1827 bring cows and make hay; a family short buys or borrows from one with spare before it asks the Hales; Reed buys and sells; hay meadows of timothy and clover for the Hales and the families who know how ({L(48)}). The firewood gauge counts days at the winter burn.', 'Owner, 3 Dec'),
    ('Grass that grows back: haying and grazing no more than the land grows each summer', 'In the game', 'done', f'The creek flats about a ton an acre, the hillsides half that; mown nearest home first, on the family\'s own ground or nobody\'s; a light second crop; the cattle graze the same grass; all back the next summer ({L(49)}). Not yet: dry and wet years, fences.', 'Owner, 3 Dec'),
    ('A summer pasture on the high ground: the valley\'s herd up from May to October', 'In the game', 'done', f'The families with cattle set aside the high ground beyond the lots in April 1827; the herd goes up on 15 May and comes down on 15 October, minded by turns until someone takes it on (who is open); nobody mows it. It leaves the grass by the houses standing, but in 1828 the high ground can feed the herd or give hay, not both ({L(53)}).', 'Owner, 3 Dec'),
    ('Families learn from what they see, the Hales\' ways most when they\'re well thought of', 'In the game', 'done', f'Once a week each family looks around, from the day it comes; the better it thinks of the Hales, the more it copies them; families who came together or deal together show each other how; what they know already helps; newcomers bring knowledge of their own ({L(50)}).', 'Owner, 3 Dec'),
    ('When the household dies: carry on as another family, as Jonas Reed at his store, or watch the valley go on', 'In the game', 'done', f'The valley asks who you follow; the family you choose is the household, with its people, home, land, stores, animals and dealings; the dead keep their place and their graves ({L(51)}). Or Jonas Reed: the player keeps his store from behind the counter, prices, credit and the order from Haldane ({L(52)}). Not yet: another merchant\'s role; a game that leaves the family to follow the building of the place, with real history and paths it didn\'t take.', 'Owner, 3 Dec'),
    ('The first two years, filled in: a working year, wood, the first field, chores, the work of the house, births, sickness', 'Proposed', 'part', 'From a two-year run in which the adults worked under four hours a day and the children played eleven; seventeen proposals, <a href="decisions/the-first-two-years.html">open for the owner</a>. Of them, sickness that passes from person to person is built, with a switch ({L(60)}).', 'Owner, 1 Dec'),
    ('An inherited route; the road kept apart from its services', 'Open', 'next', 'From Thinking Forward §67A–B (the Early Routes Amendment).', 'Thinking Forward §67A–B'),
    ('Irrigation talked over from 1826', 'In the game', 'part', f'The talk, with the Ashbys, October 1826: a shared ditch, each family to its own, or later ({L(37)}). The place a ditch would be taken off the creek can be found and measured ({L(62)}). The ditch itself is later.', 'Owner, 30 Nov'),
    ('Inherited geometry: each district keeps the survey line and direction it was laid out on', 'Later', 'todo', f'Claims and township lots are dated records ({L(15)}, {L(26)}, {L(37)}); none keeps a survey basis yet.', 'Thinking Forward §1A–1E, §20E'),
    ('No "Drain Lake" button: large changes come from many small decisions', 'Agreed', 'done', 'It is how the game already works: paths wear in from use, and the valley fills one claim at a time.', 'Water §04'),
    ('A way to the water is not a right to take it', 'Open', 'next', f'The first agreement ({L(18)}) gives every family a way to the creek. It sets no amounts, no priority and no duty to those downstream.', 'Water §05'),
    ('The creek kept as a record apart from its present course; natural and engineered water as two networks', 'Open', 'next', 'Nothing taps or moves the creek yet. Worth settling before the first ditch is dug.', 'Water §06, §14'),
    ('Growth through real links, not multipliers', 'In the game', 'done', f'At the scale of ten households: hay for coin ({L(35)}), the post and the store ({L(36)}, {L(40)}), families on Reed\'s book ({L(41)}).', 'Water §08'),
    ('Soil, drainage and groundwater under the land', 'Later', 'todo', 'A garden grows the same anywhere it fits; the well has no water table behind it.', 'Water §02, §10'),
    ('Who was in the valley before the Hales; more than one idea of what it is worth', 'Open', 'next', 'The game opens in 1824 and says nothing of it.', 'Water §12'),
    ('Regional settlements', 'Groundwork', 'part', f'The region is nine squares now, the valley and eight of land round it, and the country beyond them is sketched: the creek to its head and to the river, the road\'s two ends, the places people speak of, each with a distance ({L(61)}). Seven places in that land can be found, and the narrows beyond it ({L(62)}). The first of them is used: the valley mows the meadows below and brings the hay home ({L(63)}). Nobody lives out there.', 'Handoff §5'),
    ('Parties, elections, money economy, police, surveillance', 'Not yet, by design', 'todo', f'Until the community needs them. Money has begun, from the road: travellers pay coin for hay from 1826 ({L(35)}), and Jonas Reed buys and sells for coin at his post and store ({L(36)}, {L(40)}); no wider economy runs on it yet.', 'Handoff §34'),
]
STEP = 63
ORDER = ['In the game', 'Agreed', 'Modified', 'Groundwork', 'Proposed', 'Open', 'Later', 'Not yet, by design']
tally = {k: sum(1 for t in TRACK if t[1] == k) for k in ORDER}
assert sum(tally.values()) == len(TRACK), [t[1] for t in TRACK if t[1] not in ORDER]
CLS = {t[1]: t[2] for t in TRACK}
counts = ' &nbsp; '.join(f'<span class="badge {CLS[k]}">{k}</span> {tally[k]}' for k in ORDER if tally[k])
rows = ''.join(f'<li><p class="dt-idea"><span class="badge {cls}">{s}</span> <strong>{c}</strong></p><p class="dt-note">{note} <small>{src}</small></p></li>' for c, s, cls, note, src in TRACK)
idx = f'''<section class="section"><p class="eyebrow">Design docs</p><h2>The thinking behind the game.</h2>
<p class="lead">Design documents, kept as written. They guide the build; they don't dictate it. Each idea is taken up, changed or set aside depending on what works for the flow of the game, and those calls go into the <a href="decisions.html">decision tree</a>.</p>
<div class="find-grid ddocs">
<a class="find-tile" href="vision.html"><strong>The original concept</strong><span>The first version of this website: the vision, the simulation layers, the technical approach and the roadmap. The Vision, Systems, Technical and Roadmap pages grew from it; the original is preserved in an archive. By the owner, 28 November 2026.</span></a>
<a class="find-tile" href="design/handoff.html"><strong>Design handoff: history, playability, politics and emerging institutions</strong><span>What to learn from SimCity and Cities: Skylines, politics before government, the farmland question, community character, and how to build it in Godot. 36 sections in six parts. By the owner with Peter (ChatGPT), 29 November 2026.</span></a>
<a class="find-tile" href="design/first-agreement.html"><strong>The first community agreement</strong><span>Peter on the valley's first rule: grandfathered claims, authority before government, and why not everything is a player decision. 29 November 2026.</span></a>
<a class="find-tile" href="design/early-game.html"><strong>Early-Game Expansion: from household survival to community development</strong><span>What the Hales do between a secure homestead and more families: the creek and a footbridge, the old cabin put to use, salt and visitors, Clark "The Phantom" Beddows and the first winter, knowledge as something people carry, and Thomas Hale growing up. 27 sections in five parts. By the owner with Peter (ChatGPT), 29 November 2026.</span></a>
<a class="find-tile" href="design/thomas-hale.html"><strong>The Many Lives of Thomas Hale</strong><span>Nine possible histories of the second generation: a park bench in present-day Haleton, eight Thomas Hales his father and mother might have raised (prosperous, philanthropist, cooperative, ruthless, and four more), and Prattville, where the Hales turned the Pratts away and Thomas is a footnote. Written by Claude at the owner's request, 30 November 2026.</span></a>
<a class="find-tile" href="design/thinking-forward.html"><strong>Thinking Forward: Transportation &amp; Historical Geography</strong><span>Why the game records what it does from the first footpath on: how an urban landscape acquires its history, from Los Angeles freeways that were never finished to the Ridge Route and the Butterfield mail, and what Settlement should keep now so that later eras can explain themselves. Four parts, each on a few short pages. The owner's study, 30 November 2026, with the additions of 1 December: Southern California's rivers, grids and railway boulevards, Marina del Rey before the harbor, and the early inland routes.</span></a>
<a class="find-tile" href="design/water.html"><strong>Water, Historical Geography and Economic Transformation</strong><span>The companion volume to Thinking Forward: Tulare Lake, California's engineered watershed, water rights, sinking ground and the lake's return in 2023, and what a game that begins with a family and a creek should keep so that water can have a history. Fifteen sections on seven short pages. The owner's study, 1 December 2026.</span></a>
<a class="find-tile" href="design/plan-1828.html"><strong>A plan for 1828: the country round the valley</strong><span>Claude's reading of the owner's thinking on the region, and on traits that emerge as time passes: the land round the valley, the sites that are in it before anyone comes (a beaver meadow, a mill seat, the meadows below, a spring), how they are found, what can be done with them in 1828, and five steps to build. A plan, on three short pages: of it, the page of traits (step 54), the country (step 61), the sites in it (step 62) and the meadows below (step 63) are built. The owner's answers so far (24 December) are at its end. Written by Claude for the owner, 22 December 2026.</span></a>
<a class="find-tile" href="design/plan-the-director.html"><strong>A plan for the director: memory, paths, and a link to a language model</strong><span>From the owner's messages of 24 December: deeper memory, more paths for the family, and something that decides what is put to the household next. A director that goes by rules; six openings to strike from and add to; an experimental link to a language model on the owner's own computer; four questions for the owner. A plan, on two short pages: the director, two of the openings and the link are built (steps 55 and 56). Written by Claude for the owner, 24 December 2026.</span></a>
</div>
<h3 id="tracker">Where each idea stands</h3>
<p>The main ideas from these documents, against the game as of step {STEP}: {len(TRACK)} ideas. {counts}</p>
<p><a class="cta" href="design-tracker.html">See where each idea stands →</a></p>
<script type="application/json" id="moved">{{"tracker":"design-tracker.html"}}</script>
</section>'''
open(f'{ROOT}/design.html', 'w').write(page('Settlement — Design docs', 'The design documents behind Settlement, kept as written, and where each idea stands in the game.', idx, prefix='', foot='Design docs'))
# The tracker, on two pages since step 61 (it was full: 58 ideas at nine screens). The ideas keep their order; the
# first page holds the first half, the second the rest. Each page carries the key and the counts for all of them.
ROW = lambda t: f'<li><p class="dt-idea"><span class="badge {t[2]}">{t[1]}</span> <strong>{t[0]}</strong></p><p class="dt-note">{t[3]} <small>{t[4]}</small></p></li>'
HALF = (len(TRACK) + 1) // 2
KEY = (f'<p>The main ideas from the <a href="design.html">design documents</a>, against the game as of step {STEP}. <span class="badge done">In the game</span> already works that way. '
       '<span class="badge done">Agreed</span> the owner has decided. <span class="badge part">Proposed</span> Claude\'s suggestion, waiting for the owner. <span class="badge next">Open</span> still to be decided. '
       'Ideas that are changed or set aside are marked so, with the reason, as play shows what works.</p>')
for part, (fname, chunk) in enumerate([('design-tracker.html', TRACK[:HALF]), ('design-tracker-2.html', TRACK[HALF:])], 1):
    if part == 1:
        pager = '<nav class="pager" aria-label="Design docs"><a href="design.html">← Design docs</a><a href="design-tracker-2.html">The rest of the ideas →</a></nav>'
    else:
        pager = '<nav class="pager" aria-label="Design docs"><a href="design-tracker.html">← The first ideas</a><a href="decisions.html">The decision tree →</a></nav>'
    first = 1 if part == 1 else HALF + 1
    trk = (f'<section class="section narrow"><p class="eyebrow"><a href="design.html">Design docs</a> / Where each idea stands{"" if part == 1 else " / Part 2"}</p>{pager}'
           f'<h2 id="tracker">Where each idea stands{"" if part == 1 else ", part 2"}</h2>{KEY}'
           f'<p>{len(TRACK)} ideas, on two pages; these are {first} to {first + len(chunk) - 1}. {counts}</p>'
           f'<ul class="dtrack">{"".join(ROW(t) for t in chunk)}</ul>{pager}</section>')
    open(f'{ROOT}/{fname}', 'w').write(page('Settlement — Where each idea stands' + ('' if part == 1 else ', part 2'),
                                            'The main ideas from Settlement\'s design documents, against the game as it is built: in the game, agreed, open or later.'
                                            + ('' if part == 1 else ' The second half of the list.'), trk, prefix='', foot='Design docs / Where each idea stands'))

# ---------------------------------------------------------------- nav link on every existing page
for f in glob.glob(f'{ROOT}/*.html') + glob.glob(f'{ROOT}/log/*.html'):
    s = open(f).read()
    if '>Design docs</a>' in s:
        continue
    s2 = re.sub(r'(<a href="((?:\.\./)?)roadmap\.html"[^>]*>Roadmap</a>)', r'\1<a href="\2design.html">Design docs</a>', s, count=1)
    if s2 != s:
        open(f, 'w').write(s2)
d = open('/home/claude/sitegen/decisions.py').read()
if "'design.html'" not in d:
    d = d.replace("('roadmap.html','Roadmap'),", "('roadmap.html','Roadmap'),('design.html','Design docs'),")
    open('/home/claude/sitegen/decisions.py', 'w').write(d)
print('ok')
