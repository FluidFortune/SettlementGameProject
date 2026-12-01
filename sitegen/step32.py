import re, glob
ROOT='/home/claude/projectsettlement'
TOTAL=650
base=open(f'{ROOT}/log/step-31.html').read().split('<main id="main">')[0]
T="Saves you can name and go back to"
head=base.replace("Build log step 31: traffic on the trail.", "Build log step 32: saves you can name and go back to.").replace("Settlement — Step 31: Traffic on the trail", f"Settlement — Step 32: {T}")
assert head != base
def fig(img, alt, cap): return f'<figure><img src="../shots/{img}.jpg" alt="{alt}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'
FOOT='<span>Screenshots are from the game. Illustrations are concept art.</span></footer><script src="../script.js" defer></script></body></html>'
pager='<nav class="pager" aria-label="Steps"><a href="step-31.html">← Step 31: Traffic on the trail</a><span>This is the latest build.</span></nav>'
ROW='saved states: save as, the list, load, keeping what was being played, deleting, keeping only so many automatic ones (12); hay ricks: empty until the loft is full (1)'
body=f'''<main id="main"><section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step 32 of 32</p>{pager}<article class="log-entry" id="step32"><span class="meta">STEP 32 · VERSION 0.0.4 · 30 NOVEMBER 2026</span><h3>{T}</h3>
<p class="why"><strong>How we got here.</strong> The owner's lot redrew itself: "My starting lot was like 10 when I re-drew it. It got redrawn again after my last save when you made edits." Nothing in the game changes a lot that's in a save. The save showed the earlier redraw had never reached it: the game saved only at dawn and on closing, so a redraw made after the last dawn was lost when the game was stopped. Claude offered to save the moment the land changes. The owner: "Saves would be good. Actually right now… if there is a way to actually save and load different states that would be good. That way I can go back to various points and re-play the simulation after edits to see how it alters things. This especially becomes crucial for my beta testing later so I am not always restarting from March 1824." And: "save would also have a 'save as' so I could name the state and 'load' would let me see other save states."</p>
<p class="planned">Planned: never lose a change to the land; save a moment under a name; a list of saved moments to go back to, so a stretch of the game can be played again after a change to the rules.</p>
<ul>
<li><strong>The land saves at once.</strong> When the bounds are redrawn or marked, or land changes hands, the game saves then and there, without waiting for dawn.</li>
<li><strong>Saves…</strong> (beside Save and New world). Name the moment and press <em>Save as</em>. The list shows each saved moment with its name, the game date and hour, and when it was saved, latest game date first.</li>
<li><strong>Load</strong> asks once more ("Sure? Load"). The loaded moment becomes the game you're playing, and play saves itself from there. What you were playing is kept first, as "Before loading…", so going back costs nothing. <em>Delete</em> asks once more too.</li>
<li><strong>Kept automatically.</strong> The game also keeps the 1st of each month (the latest 48 months), and the moment before each load or new world (the latest 10). They're hidden unless you tick the box, so the list stays yours. Your named saves are never removed.</li>
<li><strong>Older saves load into newer rules.</strong> A saved moment is a whole game, upgraded on loading like any save. So after a change to the rules, the same stretch of the game can be played again from the same point to see what the change does.</li>
<li><strong>Where they live.</strong> Played from the editor, in <code>game/saves/states/</code>, next to the main save. They're kept out of the repository, like the main save.</li>
</ul>
<p>Also in this step, the owner asked: "As for the hay ricks, I built all four but they appear empty… do they visually fill up as hay is stored, or are they just kind of there for decoration?" They fill: a stack rises inside each rick with the hay in it. But hay goes under the barn roof first, where it keeps better. The loft (with the stack's share) holds 5,500 kg, and the ricks only take what's over that. His game had 4,443 kg in July 1825, so all of it was in the loft. The Stores panel now says so when the ricks are empty.</p>
<p>The shots are from a real game: the step 28 game, loaded at 12 April 1826, named, played on to 22 May, named again, then taken back to April.</p>
<div class="shots">{fig("115_the_saves_window","The Saves window: a name being typed, and four saved moments with Load and Delete","The Saves window in May 1826, showing the kept ones too: two named moments and the 1st of May, kept by the game.")}{fig("116_sure_load","Load asks once more: Sure? Load","Load asks once more before it replaces the game being played.")}</div>
<div class="shots">{fig("117_after_loading","Back at 12 April 1826, with a Before loading save at the top of the list","Back at 12 April 1826. The May game is kept at the top of the list, as &quot;Before loading…&quot;.")}{fig("118_the_ricks_wait_for_the_loft","The Stores panel: hay in the barn loft, the ricks empty until the loft is full","The Stores panel: the hay is all in the loft, and the ricks stand empty until it's full.")}</div>
<div class="result"><strong>Measured in that game:</strong> saving a moment takes no noticeable time (a whole game is about 230 KB). Loading the April moment from May put the game back at 12 April 1826, 00:00, with the May game kept as "Before loading 'Spring 1826, before the hay is cut'". The 1st of May was kept on its own at dawn.</div>
<div class="why"><strong>Not yet:</strong> saves for the exported game are in the player's app data, not shown in a folder; no preview picture of each moment; no comparing two runs side by side.</div>
</article><section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> {ROW} · {TOTAL} checks in all, every one passing</p>
<p><strong>What they show</strong></p><ul>
<li>Save as writes a moment under its own name. A second, ten days on, lists first, and each carries its game date.</li>
<li>Loading the first puts the game back at its date, and what was being played is kept as "Before loading…". Loading that brings the later game back as it was, down to the firewood.</li>
<li>Deleting removes a moment from the list and the disk. Of 52 monthly moments, only the latest 48 are kept, and named saves are never pruned.</li>
<li>The checks never save over the player's game: they keep their states elsewhere, and the save-at-once is off for them.</li>
<li>With 4,443 kg of hay and a barn, the ricks stand empty and the loft has room for 1,057 kg more.</li></ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>
<li>The owner's redraw that vanished: the checks proved saves round-trip, but not that a change is saved before the game stops.</li>
<li>Four empty ricks looked like decoration. The rule (loft first) was right, but nothing said so.</li>
<li>The first render's list showed the 1st of May twice, because the shot tool kept it as well as the game. The tool now leaves it to the game.</li></ul></div></section>{pager}</section></main><footer><span>SETTLEMENT / Step 32: {T}</span>{FOOT}'''
open(f'{ROOT}/log/step-32.html','w').write(head+body)

def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T31="Traffic on the trail"; ALT31="A freight wagon with its oxen on the valley road"
SUM31="The trail is a road between two towns: passers seen on it, a ford at the upper end, wear, and mending shared by every family."
META31="STEP 31 · VERSION 0.0.4 · 30 NOVEMBER 2026"
IMG32="115_the_saves_window"; ALT32="The Saves window: named moments of the game to go back to"
SUM32="Save as, with a name; a list of saved moments to load and play again; the land saves the moment it changes."
META32="STEP 32 · VERSION 0.0.4 · 30 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-31.html"><img src="shots/109_a_wagon_on_the_valley_trail.jpg" alt="{ALT31}" width="1280" height="720"><span><span class="step-no">Step 31 · latest</span><strong>{T31}</strong><span class="step-meta">{META31}</span><span class="step-sum">{SUM31}</span><span class="cta-text">Read step 31 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-32.html"><img src="shots/{IMG32}.jpg" alt="{ALT32}" width="1280" height="720"><span><span class="step-no">Step 32 · latest</span><strong>{T}</strong><span class="step-meta">{META32}</span><span class="step-sum">{SUM32}</span><span class="cta-text">Read step 32 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 31 · latest','Step 31'), NEW.replace('Step 32 · latest','Step 32'))
card=f'<a class="step-card" id="step32" href="log/step-32.html"><img src="shots/{IMG32}.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 32</span><strong>{T}</strong><span class="step-meta">{META32}</span><span class="step-sum">{SUM32}</span></a>'
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step31"','<div class="step-grid">'+card+'<a class="step-card" id="step31"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {TOTAL} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> 0.0.4 is done; what comes next is the owner\'s call</li>',
 '<li><span class="badge done">Done</span> Saves you can name and go back to, for replaying after a change</li><li><span class="badge next">Next</span> 0.0.4 is done; what comes next is the owner\'s call</li>')
s=open(f'{ROOT}/fieldnotes.html').read()
row='<tr><td><a href="log/step-31.html#field-notes">31</a></td>'
i=s.index(row); j=s.index('</tr>', i)+5
s=s[:j]+f'<tr><td><a href="log/step-32.html#field-notes">32</a></td><td>{T}</td><td>{ROW}</td></tr>'+s[j:]
open(f'{ROOT}/fieldnotes.html','w').write(s)
s=open(f'{ROOT}/log/step-31.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-30.html">← Step 30: Land changing hands</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-30.html">← Step 30: Land changing hands</a><a href="step-32.html">Step 32: Saves you can name →</a></nav>')
open(f'{ROOT}/log/step-31.html','w').write(s)
rep('roadmap.html','<tr><td>0.0.4: where it stands</td>',
 f'<tr><td>0.0.4, step 32: saves you can name</td><td>Save as, with a name; a list of saved moments to load and play again after a change to the rules; the 1st of each month kept automatically; the land saved the moment it changes (<a href="log/step-32.html">step 32</a>).</td><td><span class="badge done">Done</span></td></tr><tr><td>0.0.4: where it stands</td>')
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 31<', r'\1 of 32<', s)
    if s2!=s: open(f,'w').write(s2)
print('ok')
