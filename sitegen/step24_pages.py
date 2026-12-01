ROOT='/home/claude/projectsettlement'
import json, glob, re
V=json.load(open('/tmp/step24_vals.json'))
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T="The project queue, and neighbors ready for winter"
ALT="The side panel's Projects section on 3 March 1824: the log cabin first, then a garden and a woodshed, and a chicken coop set aside"
SUM="A project queue to reorder and set aside; the side panel folds away; neighbors build a woodshed, lay in wood, then ask."
META="STEP 24 · VERSION 0.0.4 · 29 NOVEMBER 2026"
T23="Visitors, salt and Clark “The Phantom” Beddows"
ALT23="A pop-up on 4 November 1824: Clark Beddows asks to winter in the old cabin, with the hay forecast"
SUM23="Visitors pause the game; salt by barter; Clark winters in the old cabin; sloping sites on stone piers."
META23="STEP 23 · VERSION 0.0.4 · 29 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-23.html"><img src="shots/73_clark_beddows.jpg" alt="{ALT23}" width="1280" height="720"><span><span class="step-no">Step 23 · latest</span><strong>{T23}</strong><span class="step-meta">{META23}</span><span class="step-sum">{SUM23}</span><span class="cta-text">Read step 23 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-24.html"><img src="shots/76_the_project_queue.jpg" alt="{ALT}" width="1280" height="720"><span><span class="step-no">Step 24 · latest</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 24 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 23 · latest','Step 23'), NEW.replace('Step 24 · latest','Step 24'))
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step23"',f'<div class="step-grid"><a class="step-card" id="step24" href="log/step-24.html"><img src="shots/76_the_project_queue.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 24</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a><a class="step-card" id="step23"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {V["total"]} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> The rest of 0.0.4: a project queue, wagon tracks, claims as property, the third family (and a later bull if Clark is turned away)</li>',
 '<li><span class="badge done">Done</span> A project queue; a side panel that folds away; neighbors who plan for winter, then ask</li><li><span class="badge next">Next</span> The rest of 0.0.4: the wagon trail behind the Hales (summer 1826), claims as property (the old cabin leased to later families), the third family in spring 1826</li>')
rep('fieldnotes.html',"<td>Visitors (12) · Clark Beddows and the carpenter (23) · neighbors and spoiled meat (2) · sloping sites (5) · one playthrough render · the owner's save, loaded and run</td></tr>",
 "<td>Visitors (12) · Clark Beddows and the carpenter (23) · neighbors and spoiled meat (2) · sloping sites (5) · one playthrough render · the owner's save, loaded and run</td></tr>" + f'<tr><td><a href="log/step-24.html#field-notes">24</a></td><td>{T}</td><td>{V["fieldnotes_row"]}</td></tr>')
s=open(f'{ROOT}/log/step-23.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-22.html">← Step 22: The creek in the way</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2, s.count(old)
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-22.html">← Step 22: The creek in the way</a><a href="step-24.html">Step 24: The project queue →</a></nav>')
open(f'{ROOT}/log/step-23.html','w').write(s)
rep('roadmap.html','visitors, Clark and sloping sites (<a href="log/step-23.html">step 23</a>); deeds and registration next</small>',
 'visitors, Clark and sloping sites (<a href="log/step-23.html">step 23</a>); the project queue (<a href="log/step-24.html">step 24</a>); the wagon trail, deeds and registration next</small>')
rep('roadmap.html','<tr><td>0.0.4: paths, movement, land ownership</td>',
 '<tr><td>0.0.4, step 24: the project queue</td><td>Everything staked out, in the order the household works on it: reorder, set aside, take up again. A side panel that folds away. Neighbors build a woodshed and lay in wood before winter, then ask the Hales if still short (<a href="log/step-24.html">step 24</a>).</td><td><span class="badge done">Done</span></td></tr><tr><td>0.0.4: paths, movement, land ownership</td>')
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 23<', r'\1 of 24<', s)
    if s2!=s: open(f,'w').write(s2)
print('pages ok')
