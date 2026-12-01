import json
ROOT='/home/claude/projectsettlement'
V=json.load(open('/tmp/step29_vals.json'))
head=open(f'{ROOT}/log/step-28.html').read().split('<main id="main">')[0]
head=head.replace("Build log step 28: hay ricks, the Whitcombs' cattle, and hay in trade.","Build log step 29: the fourth family, and the rent the Hales set.").replace("Settlement — Step 28: Hay ricks, the Whitcombs' cattle, and hay in trade","Settlement — Step 29: The fourth family, and the rent the Hales set")
def fig(img, alt, cap): return f'<figure><img src="../shots/{img}.jpg" alt="{alt}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'
pager='<nav class="pager" aria-label="Steps"><a href="step-28.html">← Step 28: Hay</a><span>This is the latest build.</span></nav>'
T="The fourth family, and the rent the Hales set"
shots=''.join(f'<div class="shots">{"".join(fig(a,b,c) for a,b,c in pair)}</div>' for pair in V['shot_pairs'])
body=f'''<main id="main"><section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step 29 of 29</p>{pager}<article class="log-entry" id="step29"><span class="meta">STEP 29 · VERSION 0.0.4 · 29 NOVEMBER 2026</span><h3>{T}</h3>
<p class="why"><strong>How we got here.</strong> The old cabin's future had been settled earlier: not the third family, but a later one, leasing it while they build. Then the owner: "Yes, autumn 1826 for the fourth family. And we'll set rent for them, with several options from 'free' (probably not a good idea because of the resource use) to 'reasonable' (overall positive impact) to 'we're taking advantage of these people' (essentially a winter of practically slave labor and a huge chunk of their first harvest, this obviously creates an unfavorable position for them but they're not in much of a position to negotiate and the other two claimants are not in a position to take them in so this option should be offered although it would create serious negative reaction.)"</p>
<p class="planned">Planned: the fourth family in autumn 1826, too late to build, asking for the old cabin; every rent offered, with consequences that fit.</p>
<ul>
<li><strong>The Ashbys</strong> come up the valley on 9 October 1826: Josiah (31, a cooper back east), Sarah (27), Daniel (7) and Abigail (2). They have one small wagon, no animals, and about 240 kg of food. They stake a claim under the first agreement, like the Whitcombs.</li>
<li><strong>Josiah asks for the old cabin</strong> the morning they come, if it stands empty. If the Hales still live in it, or it's taken, the Ashbys winter in their wagon.</li>
<li><strong>The Hales set the rent:</strong>
<ul><li><em>Freely.</em> Nothing in return. They're grateful, and think warmly of the Hales. But they came with little, and what they need this winter they'll have to ask for.</li>
<li><em>A fair rent:</em> 6 hours of their work a week until their own cabin stands. Good for both households.</li>
<li><em>A tenth of their first harvest.</em> Nothing now; a tenth of their garden next year.</li>
<li><em>Hard terms:</em> 30 hours of their work a week through the winter, and a third of their first harvest. They're in no position to refuse, so they take it. They resent the Hales for it, and so does every other family in the valley, which hears of it. The children watching their father add a new mark to their tally: "exploited."</li>
<li><em>Turn them away.</em> They winter in their wagon on their claim. Below freezing, everyone in it loses health, the youngest fastest, and they burn half again as much wood.</li></ul></li>
<li><strong>Lodgers</strong> don't start their own cabin until April. However they feel about the Hales, they can't leave the valley in winter. If their discontent is high enough, they go in the spring. When their cabin stands they move out and the lease ends. Weekly rent is owed as work, like any debt. A harvest share is taken as their beds are lifted, in their first growing year.</li>
</ul>
<p>The shots are from the step 28 game, loaded at 12 April 1826 and played on with screenshots to June 1827. In this game the Hales asked a fair rent. The other choices are covered by the checks.</p>
{shots}
<div class="result"><strong>Measured in that game:</strong> {V['measured']}</div>
<div class="why"><strong>Open, found in this game:</strong> the Pratts had left in June 1826, and their cabin stood empty on an open claim when the Ashbys came. It isn't the Hales' to lease. Can a newcomer take it over, and on what terms? That's now an open question in the decision tree. <strong>Not yet:</strong> a lease on anything but the old cabin; selling or trading part or all of a claim (step 30, next).</div>
</article><section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> {V['fieldnotes_row']} · {V['total']} checks in all, every one passing</p>
<p><strong>What they show</strong></p><ul>
<li>On 9 October 1826 the Ashbys come, four of them, and Josiah asks for the old cabin with five choices, in order from freely to turning them away.</li>
<li>Hard terms: they move in; they think the Hales are resentful (−45); the Whitcombs think less of the Hales too; and the children see it. In two weeks they owe 60 hours of work. They don't start their own cabin in winter, they live at the old cabin's door, and however discontent they are they can't leave before spring. A third of their first harvest goes to the Hales. Their own cabin finished, they move out and the lease ends.</li>
<li>A fair rent: they move in and think well enough of the Hales. Freely: the warmest regard, and nothing paid. Turned away: they're in their wagon, and below freezing little Abigail loses health.</li></ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li>The Pratts' empty cabin (above). The checks always had the Pratts in the valley.</li>
<li>A family that arrives in October with 240 kg of food is short by December, whatever the rent. A fair rent didn't stop them needing help, as the owner expected of the free choice.</li>
<li>In this game the Hales, played hands-off, were short of food themselves. They had nothing to spare when the Ashbys and the Whitcombs asked in the spring, and the Whitcombs left the valley on 24 May 1827. That's the leaving rule (step 21) working as designed, not part of this step, but it shows how quickly a valley can empty when the founding family can't share.</li></ul></div></section>{pager}</section></main><footer><span>SETTLEMENT / Step 29: {T}</span><span>Screenshots are from the game. Illustrations are concept art.</span></footer><script src="../script.js" defer></script></body></html>'''
open(f'{ROOT}/log/step-29.html','w').write(head+body)
print('ok')
