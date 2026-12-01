ROOT='/home/claude/projectsettlement'
import json, glob, re
V=json.load(open('/tmp/step22_vals.json'))
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T="The creek in the way, and a footbridge"
ALT="A plank footbridge with a handrail across the creek, built 22 March 1824"
SUM="0.0.4 begins: a 1 March start; the creek is a barrier; a footbridge you place."
META="STEP 22 · VERSION 0.0.4 BEGINS · 29 NOVEMBER 2026"
T21="Before 0.0.4: the owner's answers"
ALT21="A pop-up on 21 August 1825: The Pratts may leave. Ezra Pratt tells Abel they are thinking of moving on; they don't feel welcome here"
SUM21="The Pratts can leave; a choice on each young boar; scraps to the pigs and compost; Rose at 350 lb."
META21="STEP 21 · VERSION 0.0.3 · 29 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-21.html"><img src="shots/63_thinking_of_leaving.jpg" alt="{ALT21}" width="1280" height="720"><span><span class="step-no">Step 21 · latest</span><strong>{T21}</strong><span class="step-meta">{META21}</span><span class="step-sum">{SUM21}</span><span class="cta-text">Read step 21 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-22.html"><img src="shots/69_the_footbridge.jpg" alt="{ALT}" width="1280" height="720"><span><span class="step-no">Step 22 · latest</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 22 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 21 · latest','Step 21'), NEW.replace('Step 22 · latest','Step 22'))
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step21"',f'<div class="step-grid"><a class="step-card" id="step22" href="log/step-22.html"><img src="shots/69_the_footbridge.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 22</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a><a class="step-card" id="step21"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {V["total"]} automated checks passing.', s, count=1); s=s.replace('Godot 4.7 prototype, version 0.0.3 ·','Godot 4.7 prototype, version 0.0.3, with 0.0.4 under way ·',1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> 0.0.4: a third family under the first agreement, land as property (a lease for the old creek cabin), a way across the creek</li>','<li><span class="badge done">Done</span> 0.0.4 begins: a 1 March 1824 start; the creek is a real barrier, and a footbridge you place</li><li><span class="badge next">Next</span> Visitors before the Pratts and salt by barter; then Clark “The Phantom” Beddows in the first winter. Then the owner starts a new game from 1 March 1824</li>')
rep('fieldnotes.html','<td>Scraps and compost (7) · asking for food and leaving (14) · the young boars and the sow cap (8) · two playthrough renders · the owner\'s save, loaded and run</td></tr>','<td>Scraps and compost (7) · asking for food and leaving (14) · the young boars and the sow cap (8) · two playthrough renders · the owner\'s save, loaded and run</td></tr><tr><td><a href="log/step-22.html#field-notes">22</a></td><td>The creek in the way, and a footbridge</td><td>The creek and the footbridge (23) · the start date (4 updated) · one playthrough render</td></tr>')
s=open(f'{ROOT}/log/step-21.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-20.html">← Step 20: Ezra Pratt\'s offer</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-20.html">← Step 20: Ezra Pratt\'s offer</a><a href="step-22.html">Step 22: The creek in the way →</a></nav>')
open(f'{ROOT}/log/step-21.html','w').write(s)
rep('roadmap.html','<td>0.0.4</td><td>Paths, movement, land ownership</td><td><span class="badge part">Partly</span> <small>Paths and informal land claims done; deeds and registration later</small></td>','<td>0.0.4</td><td>Paths, movement, land ownership</td><td><span class="badge part">Under way</span> <small>Paths and informal land claims done; the creek as a barrier and the footbridge (<a href="log/step-22.html">step 22</a>); visitors, Clark, deeds and registration next</small></td>')
rep('roadmap.html','<tr><td>The early game, by the Early-Game Expansion document</td><td>Creek crossing restrictions and a footbridge, paths, a project queue, visitors and salt, the old cabin as a guest cabin, Clark “The Phantom” Beddows in the first winter (a bull for Bessie, an improved stove). The movement items belong to 0.0.4. See the <a href="design/early-game.html">document</a>.</td><td><span class="badge next">Next</span></td></tr>',
 '<tr><td>0.0.4, step 22: the creek and the footbridge</td><td>A 1 March 1824 start; wading by depth, current and age; a footbridge the player places (<a href="log/step-22.html">step 22</a>).</td><td><span class="badge done">Done</span></td></tr><tr><td>0.0.4, steps 23 and 24: visitors, salt and Clark</td><td>Visitors before the Pratts and barter for salt; then Clark “The Phantom” Beddows in the first winter (a bull for Bessie, an improved stove), if the log cabin is built. Visitors pause the game. The owner starts a new game after step 24. From the <a href="design/early-game.html">Early-Game Expansion document</a>.</td><td><span class="badge next">Next</span></td></tr>')
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 21<', r'\1 of 22<', s)
    if s2!=s: open(f,'w').write(s2)
print('pages ok')
