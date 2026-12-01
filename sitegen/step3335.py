import re, glob, json
ROOT='/home/claude/projectsettlement'
V=json.load(open('/tmp/s3335_vals.json'))
TOTAL=V['total']
base=open(f'{ROOT}/log/step-32.html').read().split('<main id="main">')[0]
def head(n, t):
    h=base.replace("Build log step 32: saves you can name and go back to.", f"Build log step {n}: {t[0].lower()+t[1:]}.").replace("Settlement — Step 32: Saves you can name and go back to", f"Settlement — Step {n}: {t}")
    assert h!=base
    return h
def fig(img, alt, cap): return f'<figure><img src="../shots/{img}.jpg" alt="{alt}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'
def shots(pairs): return ''.join(f'<div class="shots">{"".join(fig(a,b,c) for a,b,c in pair)}</div>' for pair in pairs)
FOOT='<span>Screenshots are from the game. Illustrations are concept art.</span></footer><script src="../script.js" defer></script></body></html>'
PLAY='<p>The shots for steps 33 to 35 are from one game: the step 28 game, loaded at 12 April 1826 and played on to May 1828, with requests answered the hands-off way the earlier steps used, except where a shot says otherwise. The square lot is from a new world.</p>'
T={33:"Thatched ricks, a square lot, and the hay barrack",34:"Families learn",35:"Hay for coin: the first money"}
SHORT={33:"Thatched ricks and a square lot",34:"Families learn",35:"Hay for coin"}
def pager(n):
    prev=f'<a href="step-{n-1:02d}.html">← Step {n-1}: {SHORT.get(n-1,"Saves you can name")}</a>'
    nxt=f'<a href="step-{n+1:02d}.html">Step {n+1}: {SHORT[n+1]} →</a>' if n<35 else '<span>This is the latest build.</span>'
    return f'<nav class="pager" aria-label="Steps">{prev}{nxt}</nav>'
def page(n, why, planned, items, shotpairs, measured, notyet, rows, checks, caught):
    p=pager(n)
    body=f'''<main id="main"><section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of 35</p>{p}<article class="log-entry" id="step{n}"><span class="meta">STEP {n} · VERSION 0.0.4 · 30 NOVEMBER 2026</span><h3>{T[n]}</h3>
<p class="why"><strong>How we got here.</strong> {why}</p>
<p class="planned">Planned: {planned}</p>
<ul>{''.join(f"<li>{i}</li>" for i in items)}</ul>
{PLAY}
{shots(shotpairs)}
<div class="result"><strong>Measured in that game:</strong> {measured}</div>
<div class="why"><strong>Not yet:</strong> {notyet}</div>
</article><section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> {rows} · {TOTAL} checks in all, every one passing</p>
<p><strong>What they show</strong></p><ul>{''.join(f"<li>{c}</li>" for c in checks)}</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>{''.join(f"<li>{c}</li>" for c in caught)}</ul></div></section>{p}</section></main><footer><span>SETTLEMENT / Step {n}: {T[n]}</span>{FOOT}'''
    open(f'{ROOT}/log/step-{n:02d}.html','w').write(head(n,T[n])+body)

ROW={33:'thatching, rot rates, thatched ricks filling first, worn thatch, not in winter (8); the hay barrack from 1828 (3)',
     34:'families learn: year 1 stays hard, the spring reckoning, copying, building what they copied, the bigger garden, work offered for food, practices newcomers bring (16)',
     35:'hay for coin: from 1826, the first ask, the price set, sales only from what\'s spare, not selling, the merchant\'s coin, Thomas watching, the purse saved (14)'}

page(33,
 'Building four ricks, the owner asked whether they were "just kind of there for decoration," then: "Can\'t the ricks be improved to minimize the rot? Or is that just not invented yet in 1825?" It had been: ricks were thatched and built on raised bases, and hay barracks (posts with a roof that slides up and down them) had been built in New York and New England since the 1700s. Claude also found its own rot rates too harsh. The owner: "Let\'s improve the ricks." For the barrack: "let\'s make that an addition available in 1828." On the starting lot, which had come out long along the creek: "Make the starting lot a 7.5 acre square. The player decides to change the size, potentially expand, and by how much, although I think a cap at 12 acres is reasonable."',
 'hay that keeps as it did in 1825; thatching; a hay barrack for later; a square starting lot with a 12-acre cap.',
 ['<strong>Rot, closer to the record.</strong> Under a roof hay loses about 5% a year; in an open stack or plain rick about 25%; in a thatched rick about 10%. Modern storage studies give about 4% inside, 26% outside on the ground, and 8% covered and raised. It had been 17% in the barn and 42% in the open.',
  '<strong>Thatch a rick</strong> from its card: a day\'s work cutting rushes and long grass for its top. It lasts about three years, then the card offers to rethatch it. It can\'t be done in winter, with the rushes under snow. Thatched ricks fill before plain ones. The card shows how much hay is in the rick and what it loses a year, thatched or not, and a cap is drawn on the rick.',
  '<strong>The hay barrack</strong>, from 1828: four tall posts with a roof that rides on pegs above the hay, raised as it\'s stacked in and lowered as it\'s fed out. It holds 4,000 kg under cover, keeping as well as the loft. It costs 10 logs and 36 hours, up to three. Before 1828 it isn\'t in the Build list.',
  '<strong>The starting lot</strong> is a 7.5-acre square, 174 m a side. The player can redraw it up to 12 acres (it had been 40). A save keeps the lot it has, so the owner\'s 10-acre lot, re-marked by hand, stays as it is.'],
 V['s33_pairs'], V['s33_measured'],
 'a rick that sags or burns; straw from grain for thatch, once there are fields; hay barracks for the neighbours.',
 ROW[33],
 ['A rick can be put down to be thatched, only once, and someone thatches it within a few days.',
  'The thatched rick fills before the plain one, and a day\'s loss from the ricks falls by more than half.',
  'The rates come to about 5% a year under a roof, 25% in the open and 10% thatched.',
  'After three years the thatch is worn and can be renewed; not in winter.',
  'A hay barrack can\'t be built before 1828; from 1828 it can, and it adds 4,000 kg under roof.'],
 ['The owner\'s four ricks stood empty and looked like decoration: the loft takes the first 5,500 kg (step 32 says so on the Stores panel).',
  'The first thatch button was at the bottom of a long card, out of sight. It\'s at the top now.',
  'The owner\'s lot had redrawn itself (step 32). The cause was the default lot\'s shape, now a square.'])

page(34,
 'The owner, watching the Pratts on 7 September 1825: "it looks like they don\'t do much work in their first summer... they have one cabin, one garden, and one woodshed....I get the sense that they are reliant on the Hales. Which is fine in Year 1. But I get the sense that they\'re going to need to learn lessons from that first winter and from the incoming families." Claude found their days were planned only from what was running out: on 8 September, two hours of work for four people. Then: "Year 1 should be intentionally hard on the Pratts (not harder than it is, but the shortcomings should stay, the learning comes Year 2. This makes them less likely to leave unless the Hales practically force them to freeze to death.)" And: "Yes, learn from each other." "Yes, put the spare hours to use."',
 'families that learn from their second year on: from their own troubles, from each other, and with their spare hours put to use.',
 ['<strong>Year 1 stays as it was.</strong> A family\'s troubles are counted from the day it comes: going hungry, going cold, asking the Hales for food, firewood or hay.',
  '<strong>The spring reckoning.</strong> On 15 April, a family that has wintered here takes its lessons. Hunger or asking for food teaches them to keep a bigger store (they forage before food falls below 35 days, not 14, and hunt in autumn and winter below 60, not 30) and to dig a garden half as big again. Cold or asking for wood teaches them to start the woodpile in August and lay in 100 days. Asking for hay teaches them to put up 30% more.',
  '<strong>From each other.</strong> A root cellar or rain barrel that\'s working next door is copied, if they think well enough of whoever has it. Newcomers bring practices: the Whitcombs dig a root cellar once they\'re settled, the Ashbys set out a rain barrel. A root cellar keeps their food three times longer; a rain barrel catches the rain.',
  '<strong>Spare hours.</strong> In the first year, a family with a thin larder (10 to 25 days of food) and hands to spare comes to offer the Hales work for food: food now, hours owed. Once they\'ve learned, their spare hours go to laying in wood and food ahead.',
  '<strong>The Neighbors panel</strong> lists what each family has learned and from what; their history records it.'],
 V['s34_pairs'], V['s34_measured'],
 'learning a trade or a skill from each other (the curing was the first); lessons from a death in the family; a family that forgets.',
 ROW[34],
 ['In their first summer the Pratts forage only below 14 days and haven\'t wintered here.',
  'With 18 days of food and time on their hands, Ezra offers the Hales work for food; taken, food goes to them and they owe the hours.',
  'No lessons before they\'ve wintered: year 1 stays hard.',
  'By April 1826 they have. From going short of food and a cold winter they learn to keep more food, dig a bigger garden and start the woodpile in August; and they copy the Hales\' root cellar.',
  'They forage before 35 days, lay in from August for 100 days, and the Neighbors panel and their history say so.',
  'They dig the root cellar, and their food spoils at a third of the rate. Their garden grows half as big again, once.',
  'The Whitcombs bring a root cellar with them.'],
 ['The owner\'s own game showed it: the Pratts idle through their first summer, then asking for food in July and August.',
  'The first version only grew the garden the spring after next: a lesson learned on 15 April came after that year\'s digging had been set. It now starts that spring if the garden isn\'t dug yet.',
  'A long hands-off run lost families that the Hales kept turning away when they couldn\'t spare food. Learning shortens the hungry spells; it doesn\'t rescue a family the Hales refuse, which is the owner\'s intent.'])

page(35,
 'The owner: "Starting in 1826, passers-by purchase hay. This could actually be the start of currency. This gives the Hales potential profit motive and gives young Thomas Hale a view of what his father does with gained wealth from surplus...does he distribute it to help others, or use it for his own prosperity only..or some mix of both?" The step before had let the Hay priority go past a year, to make hay to trade.',
 'travellers buying hay for coin from 1826; the coin kept and spent; Thomas watching what is done with it.',
 ['<strong>Travellers buy hay.</strong> From 1826, those on the valley road with animals to feed may stop: a teamster (60 to 120 kg), a drover (150 to 300), an emigrant family\'s wagon (80 to 160), a rider (10 to 25). They buy only from what the Hales have spare beyond the winter.',
  '<strong>The first one asks.</strong> The Hales\' answer sets the price for the rest: the going rate (about $8 a ton; hay went for about $6 to $12 a ton in New York then), dear ($12, and fewer stop), or not at all. The Stores panel shows the money and lets the price be changed.',
  '<strong>The merchant takes coin.</strong> Salt (9 cents a kilogram), a barrel of flour (88 kg, $5) for the household, or a barrel for a family that\'s short of food (under 20 days).',
  '<strong>Thomas watches.</strong> The first money; each month\'s takings; coin spent on the household or on others. His card says what he\'s seen of the family\'s ways (shared, traded, kept or refused) and what he\'s learning from it: that what you have is for sharing, or your own to keep, or that a fair trade is how neighbours get along, or a mix.'],
 V['s35_pairs'], V['s35_measured'],
 'what money can buy beyond the merchant\'s packs; prices that move with the season; neighbours with money of their own; Thomas\'s outlook shaping the man he grows into.',
 ROW[35],
 ['In 1825 nobody stops to buy hay. From 1826 the first one asks: going rate, dear, or don\'t sell. Only one asks; the answer sets the price for the rest.',
  'At the going rate, $1.01 for 115 kg. Thomas watched the first money in the valley.',
  'Some of those who pass stop and buy, while there\'s hay to spare; nothing is sold out of the hay the winter needs; set to don\'t sell, nobody buys.',
  'Coin spent on others and on the household is counted, as far as the purse goes, and Thomas sees both.',
  'His card says what he\'s learning; the Stores panel shows the money; the purse is saved and loaded.'],
 ['In the first render the money line showed a raw unit token, "[[kg:385.0]]". It\'s rendered now.',
  'The first buyer was "Riders pulls up". Each kind of traveller now has its own way in: "A rider pulls up".',
  'Thomas\'s first card said he was learning to keep what\'s his, when trading was what he\'d seen most. It now goes by whichever way clearly leads.'])

# index cards, buildlog, fieldnotes, roadmap
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T32="Saves you can name and go back to"
SUM32="Save as, with a name; a list of saved moments to load and play again; the land saves the moment it changes; hay past a year, to trade."
META32="STEP 32 · VERSION 0.0.4 · 30 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-32.html"><img src="shots/115_the_saves_window.jpg" alt="The Saves window: named moments of the game to go back to" width="1280" height="720"><span><span class="step-no">Step 32 · latest</span><strong>{T32}</strong><span class="step-meta">{META32}</span><span class="step-sum">{SUM32}</span><span class="cta-text">Read step 32 →</span></span></a>'
SUM={33:"Thatch a rick to keep hay better; rot closer to the record; the hay barrack from 1828; a square 7.5-acre lot, 12 at most.",
     34:"From their second year families learn from their troubles and from each other; in their first, they offer work for food.",
     35:"From 1826 travellers buy hay for coin; the merchant takes it; Thomas watches what's done with the money."}
IMG={33:"122_the_thatched_rick",34:"123_the_pratts_learned",35:"125_a_traveller_asks_to_buy_hay"}
META=lambda n: f"STEP {n} · VERSION 0.0.4 · 30 NOVEMBER 2026"
NEW=f'<a class="latest-card" href="log/step-35.html"><img src="shots/{IMG[35]}.jpg" alt="A traveller asks to buy hay, paying in coin" width="1280" height="720"><span><span class="step-no">Step 35 · latest</span><strong>{T[35]}</strong><span class="step-meta">{META(35)}</span><span class="step-sum">{SUM[35]}</span><span class="cta-text">Read step 35 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 32 · latest','Step 32'), NEW.replace('Step 35 · latest','Step 35'))
card=lambda n: f'<a class="step-card" id="step{n}" href="log/step-{n}.html"><img src="shots/{IMG[n]}.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step {n}</span><strong>{T[n]}</strong><span class="step-meta">{META(n)}</span><span class="step-sum">{SUM[n]}</span></a>'
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step32"','<div class="step-grid">'+card(35)+card(34)+card(33)+'<a class="step-card" id="step32"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {TOTAL} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> 0.0.4 is done; what comes next is the owner\'s call</li>',
 '<li><span class="badge done">Done</span> Thatched ricks, a square starting lot, the hay barrack from 1828</li><li><span class="badge done">Done</span> Families learn from their troubles and from each other</li><li><span class="badge done">Done</span> Hay for coin: the first money, and Thomas watching</li><li><span class="badge next">Next</span> What comes next is the owner\'s call</li>')
s=open(f'{ROOT}/fieldnotes.html').read()
row='<tr><td><a href="log/step-32.html#field-notes">32</a></td>'
i=s.index(row); j=s.index('</tr>', i)+5
s=s[:j]+''.join(f'<tr><td><a href="log/step-{n}.html#field-notes">{n}</a></td><td>{T[n]}</td><td>{ROW[n]}</td></tr>' for n in (33,34,35))+s[j:]
open(f'{ROOT}/fieldnotes.html','w').write(s)
s=open(f'{ROOT}/log/step-32.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-31.html">← Step 31: Traffic on the trail</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-31.html">← Step 31: Traffic on the trail</a><a href="step-33.html">Step 33: Thatched ricks and a square lot →</a></nav>')
open(f'{ROOT}/log/step-32.html','w').write(s)
rep('roadmap.html','<tr><td>0.0.4: where it stands</td>',
 '<tr><td>0.0.4, step 33: ricks and the lot</td><td>Thatched ricks and gentler rot; the hay barrack from 1828; a square 7.5-acre starting lot, 12 at most (<a href="log/step-33.html">step 33</a>).</td><td><span class="badge done">Done</span></td></tr>'
 '<tr><td>0.0.4, step 34: families learn</td><td>From their second year, from their own troubles and from each other; in the first year, work offered for food (<a href="log/step-34.html">step 34</a>).</td><td><span class="badge done">Done</span></td></tr>'
 '<tr><td>0.0.4, step 35: hay for coin</td><td>From 1826 travellers buy hay; the first money; the merchant takes coin; Thomas watches (<a href="log/step-35.html">step 35</a>). An early start on 0.2.0\'s commerce.</td><td><span class="badge done">Done</span></td></tr><tr><td>0.0.4: where it stands</td>')
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 32<', r'\1 of 35<', s)
    if s2!=s: open(f,'w').write(s2)
print('ok')
