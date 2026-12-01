import json
ROOT='/home/claude/projectsettlement'
V=json.load(open('/tmp/step3031_vals.json'))
base=open(f'{ROOT}/log/step-29.html').read().split('<main id="main">')[0]
def fig(img, alt, cap): return f'<figure><img src="../shots/{img}.jpg" alt="{alt}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'
def shots(pairs): return ''.join(f'<div class="shots">{"".join(fig(a,b,c) for a,b,c in pair)}</div>' for pair in pairs)
def head(n, t):
    return base.replace("Build log step 29: the fourth family, and the rent the Hales set.", f"Build log step {n}: {t[0].lower()+t[1:]}.").replace("Settlement — Step 29: The fourth family, and the rent the Hales set", f"Settlement — Step {n}: {t}")
FOOT='<span>Screenshots are from the game. Illustrations are concept art.</span></footer><script src="../script.js" defer></script></body></html>'
PLAY='<p>The shots for steps 30 and 31 are from one game: the step 28 game, loaded at 12 April 1826 and played on with screenshots to May 1827. Answers were the hands-off ones the earlier steps used, except where a shot says otherwise.</p>'

T30="Land changing hands"
pager30='<nav class="pager" aria-label="Steps"><a href="step-29.html">← Step 29: The fourth family</a><a href="step-31.html">Step 31: Traffic on the trail →</a></nav>'
b30=f'''<main id="main"><section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step 30 of 31</p>{pager30}<article class="log-entry" id="step30"><span class="meta">STEP 30 · VERSION 0.0.4 · 30 NOVEMBER 2026</span><h3>{T30}</h3>
<p class="why"><strong>How we got here.</strong> The owner: "Add in selling/trading a part or full claim. We may not use it yet but keep in mind that when the second block of land comes to be used we may need an easement to access it so getting a portion of or a full claim may come in handy." Step 29 had left a question open: the Pratts' empty cabin. The owner answered while this was being built: "yes they can rent those claims from the owners, although it may create tensions between them and the Hales if the reason the abandoned claim exists was a conflict between Hale and the previous owner."</p>
<p class="planned">Planned: land and rights of way changing hands for goods or work; a leaving family's whole claim; an absent owner's cabin to rent.</p>
<ul>
<li><strong>Trade land with a neighbor</strong> (on the Land panel). You can buy a strip of their claim, sell them a strip of yours, buy a right of way across their claim, or grant one across yours. A strip runs along the back of a claim, away from the creek, or across either end, as wide as you set it. While you deal, it's drawn on the ground in green. Payment is in food, firewood, hay or work, since there's no money yet.</li>
<li><strong>What it's worth.</strong> An acre is valued at about 80 kg of food, roughly 40 hours of work. A right of way is valued at 0.15 kg of food a metre of its length. Whoever gives the land up values it a quarter higher. Nobody sells a strip with their own buildings on it, leaves themselves less than 2 acres, or deals in land at all with a family they think badly of.</li>
<li><strong>What's recorded.</strong> A bought strip becomes a parcel the buyer holds, and the seller's claim shrinks. A right of way leaves the land with its holder; it's drawn on the ground in violet. Both are written into the claims' histories, so a later road to the second block of land has an easement to run on.</li>
<li><strong>A family leaving offers its claim.</strong> They offer the whole claim, cabin and all, for food for the road. If they're leaving because of the Hales, the price goes up by half. If the Hales don't buy, the claim stays theirs, with no one on it.</li>
<li><strong>An absent owner's cabin can be rented.</strong> A later family can rent it from its owners by letter. If the owners left because of the Hales, the newcomers hear it from them and come to the Hales warily (−10). With such a cabin empty, the Ashbys aren't trapped. Josiah's request says so, "Turn them away" becomes "Send them to the empty cabin," and hard terms are refused (−20).</li>
</ul>
{PLAY}
{shots(V['s30_pairs'])}
<div class="result"><strong>Measured in that game:</strong> {V['s30_measured']}</div>
<div class="why"><strong>Not yet:</strong> a strip that isn't a full-width rectangle, or one cut from the creek side; buying land from a family that has already gone; deeds and a land office; the second block of land itself.</div>
</article><section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> {V['s30_row']} · {V['total']} checks in all, every one passing</p>
<p><strong>What they show</strong></p><ul>
<li>A 20 m strip along the back of the Hales' lot is on the side away from the creek, and the strip and the rest add up to the lot.</li>
<li>A 10 m strip of the Pratts' claim for 5 kg of food is refused, with the price they'd want. For 30 kg they sell it. Their claim shrinks, the Hales hold the strip, and the Land panel lists it.</li>
<li>A strip with the Hales' woodshed on it can't be sold. A right of way across the north end of the Pratts' claim, for 20 hours of work, leaves the land theirs. It's listed on the Land panel and kept when the game is saved and loaded.</li>
<li>A family that thinks badly of the Hales won't deal in land at all.</li>
<li>Leaving over the Hales, Ezra offers the claim at a higher price. Bought, the claim and the cabin are the Hales'.</li>
<li>With the Pratts' cabin empty, Josiah's request says so. Offered hard terms, the Ashbys refuse and rent the Pratts' cabin by letter, and they've heard how the Pratts were treated.</li></ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li>The Pratts' empty cabin in step 29's game raised the question the owner answered here.</li>
<li>The deal window first gave a right of way's value "a metre" next to lengths shown in yards. It now gives the total it's worth.</li></ul></div></section>{pager30}</section></main><footer><span>SETTLEMENT / Step 30: {T30}</span>{FOOT}'''
open(f'{ROOT}/log/step-30.html','w').write(head(30,T30)+b30)

T31="Traffic on the trail"
pager31='<nav class="pager" aria-label="Steps"><a href="step-30.html">← Step 30: Land changing hands</a><span>This is the latest build.</span></nav>'
b31=f'''<main id="main"><section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step 31 of 31</p>{pager31}<article class="log-entry" id="step31"><span class="meta">STEP 31 · VERSION 0.0.4 · 30 NOVEMBER 2026</span><h3>{T31}</h3>
<p class="why"><strong>How we got here.</strong> The owner: "There's already traffic coming, obviously on foot paths and rudimentary tracks. What do you need to know about traffic on the trail exactly?" Claude asked four questions, and the owner answered: "Default (yes)" to seeing travellers on the road; "Ford. We'll build a more substantial bridge once there are more members in the community. Target for more substantial bridge build: 1830"; "Yes, light wear, shared upkeep, with longer term there being a sort of version of a 'highway department.' That eventually becomes the actual highway department"; and "Absolutely, the new cut will be part of a longer improved trail. It should probably connect two larger cities." Then: "Also, not yet but eventually: railroad and rail depot."</p>
<p class="planned">Planned: the trail used and seen; a ford for wagons; wear and shared upkeep; traffic that grows because the valley is on a road between two towns.</p>
<ul>
<li><strong>A road between two towns.</strong> Once the trail is cut, it's one stretch of the road between Haldane down the valley and Carrow over the pass (both names are placeholders). Most days someone passes: freight wagons, riders, a drover with cattle, a peddler, an emigrant family bound west. There are more in summer, fewer in winter, and more each year the road is open. Each one counts as traffic.</li>
<li><strong>Seen on the road.</strong> Passers are on the road by the hour, drawn as wagons with their oxen, riders, cattle or a walker with a pack. Visitors walk in along the way in the morning and out in the late afternoon. Families' wagons come in and leave by it.</li>
<li><strong>The ford.</strong> The road leaves the valley at its upper end by a ford, marked with stepping stones, and climbs to the pass on the far side. It's placed where the way down to the water crosses nobody's claim. In this game that's the public way between the Hales' lot and the Whitcombs', the one the first agreement set aside. In high water or a flood, wagons wait at the ford and go on when the creek drops. A substantial bridge comes later, once there are more people; the target is 1830.</li>
<li><strong>Wear and mending.</strong> Every passer wears the trail a little, and wet days in spring wear it more. Below 75 of 100, between April and October, the trail needs mending. Every family in the valley shares it, the valley's first common chore. Each family plans its own share, and after a week anyone finishes what's left. Below 50 the trail is badly rutted, wagons are slower, and fewer come. In time this becomes a road crew, a sort of highway department, and then the real one.</li>
<li><strong>The Land panel</strong> shows how many have passed this year and since the cut, the trail's condition, whether the ford is open, and how the mending is going.</li>
</ul>
{PLAY}
{shots(V['s31_pairs'])}
<div class="result"><strong>Measured in that game:</strong> {V['s31_measured']}</div>
<div class="why"><strong>Not yet:</strong> the bridge (about 1830); the road crew; any trade from the passers stopping (a later step: an inn, a smithy, the merchant calling more often); the railroad and a depot, much later.</div>
</article><section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> {V['s31_row']} · {V['total']} checks in all, every one passing</p>
<p><strong>What they show</strong></p><ul>
<li>The ford is at the valley's upper end, and the way down to it crosses nobody's claim.</li>
<li>In twenty summer days, travellers pass between the two towns, and they're on the road while they pass, to be seen. The Land panel says where the road goes and how many have passed.</li>
<li>In high water the ford is closed to wagons; a wagon waits, and goes on when the creek drops.</li>
<li>Worn to 70 of 100, the trail needs about 16 hours of mending, shared by all three families. It's mended in a few days, with more than one family doing its share.</li>
<li>A traveler on his way to the door at eight in the morning is on the road.</li></ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li>The first ford was placed by distance alone, and the way down to it ran straight across the Whitcombs' claim. It now goes where it crosses nobody's land, which in this game is the public way between claims.</li>
<li>In the first render the Hales did all the mending themselves in two days, before the neighbours' turn came round. Each family now plans its own share.</li>
<li>A wagon waiting at the ford was drawn up on the trail, a hundred metres off. It now waits on the bank.</li>
<li>The first wagon shot caught a wagon at the very edge of the map. Shots now pick one well along the road.</li></ul></div></section>{pager31}</section></main><footer><span>SETTLEMENT / Step 31: {T31}</span>{FOOT}'''
open(f'{ROOT}/log/step-31.html','w').write(head(31,T31)+b31)
print('ok')
