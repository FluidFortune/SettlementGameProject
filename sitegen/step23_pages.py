ROOT='/home/claude/projectsettlement'
import json, glob, re
V=json.load(open('/tmp/step23_vals.json'))
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T="Visitors, salt and Clark “The Phantom” Beddows"
ALT="A pop-up on 4 November 1824: Clark Beddows asks to winter in the old cabin, with the hay forecast"
SUM="Visitors pause the game; salt by barter; Clark winters in the old cabin; sloping sites on stone piers."
META="STEP 23 · VERSION 0.0.4 · 29 NOVEMBER 2026"
T22="The creek in the way, and a footbridge"
ALT22="A plank footbridge with a handrail across the creek, built 22 March 1824"
SUM22="0.0.4 begins: a 1 March start; the creek is a barrier; a footbridge you place."
META22="STEP 22 · VERSION 0.0.4 BEGINS · 29 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-22.html"><img src="shots/69_the_footbridge.jpg" alt="{ALT22}" width="1280" height="720"><span><span class="step-no">Step 22 · latest</span><strong>{T22}</strong><span class="step-meta">{META22}</span><span class="step-sum">{SUM22}</span><span class="cta-text">Read step 22 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-23.html"><img src="shots/73_clark_beddows.jpg" alt="{ALT}" width="1280" height="720"><span><span class="step-no">Step 23 · latest</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 23 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 22 · latest','Step 22'), NEW.replace('Step 23 · latest','Step 23'))
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step22"',f'<div class="step-grid"><a class="step-card" id="step23" href="log/step-23.html"><img src="shots/73_clark_beddows.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 23</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a><a class="step-card" id="step22"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {V["total"]} automated checks passing.', s, count=1); s=s.replace('Godot 4.7 prototype, version 0.0.3, with 0.0.4 under way ·','Godot 4.7 prototype, version 0.0.4 under way ·',1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> Visitors before the Pratts and salt by barter; then Clark “The Phantom” Beddows in the first winter. Then the owner starts a new game from 1 March 1824</li>','<li><span class="badge done">Done</span> Visitors before the Pratts and salt by barter; Clark “The Phantom” Beddows in the first winter; sloping sites on stone piers. The owner starts a new game from 1 March 1824</li><li><span class="badge next">Next</span> The rest of 0.0.4: a project queue, wagon tracks, claims as property, the third family (and a later bull if Clark is turned away)</li>')
rep('fieldnotes.html','<td>The creek and the footbridge (23) · the start date (4 updated) · one playthrough render</td></tr>','<td>The creek and the footbridge (23) · the start date (4 updated) · one playthrough render</td></tr><tr><td><a href="log/step-23.html#field-notes">23</a></td><td>Visitors, salt and Clark Beddows</td><td>Visitors (12) · Clark Beddows and the carpenter (23) · neighbors and spoiled meat (2) · sloping sites (5) · one playthrough render · the owner\'s save, loaded and run</td></tr>')
s=open(f'{ROOT}/log/step-22.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-21.html">← Step 21: Before 0.0.4</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2, s.count(old)
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-21.html">← Step 21: Before 0.0.4</a><a href="step-23.html">Step 23: Visitors and Clark →</a></nav>')
open(f'{ROOT}/log/step-22.html','w').write(s)
rep('roadmap.html','the creek as a barrier and the footbridge (<a href="log/step-22.html">step 22</a>); visitors, Clark, deeds and registration next</small>','the creek as a barrier and the footbridge (<a href="log/step-22.html">step 22</a>); visitors, Clark and sloping sites (<a href="log/step-23.html">step 23</a>); deeds and registration next</small>')
rep('roadmap.html','<tr><td>0.0.4, steps 23 and 24: visitors, salt and Clark</td><td>Visitors before the Pratts and barter for salt; then Clark “The Phantom” Beddows in the first winter (a bull for Bessie, an improved stove), if the log cabin is built. Visitors pause the game. The owner starts a new game after step 24. From the <a href="design/early-game.html">Early-Game Expansion document</a>.</td><td><span class="badge next">Next</span></td></tr>',
 '<tr><td>0.0.4, step 23: visitors, salt and Clark</td><td>A merchant, a trapper and travelers (they pause the game); salt by barter; Clark “The Phantom” Beddows in the first winter (a bull for Bessie, an improved stove), if the log cabin is built; a carpenter with the stove in 1825 if nobody taught it; sloping sites on stone piers (<a href="log/step-23.html">step 23</a>). From the <a href="design/early-game.html">Early-Game Expansion document</a>.</td><td><span class="badge done">Done</span></td></tr>')
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 22<', r'\1 of 23<', s)
    if s2!=s: open(f,'w').write(s2)
print('pages ok')
