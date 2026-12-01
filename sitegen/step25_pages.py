ROOT='/home/claude/projectsettlement'
import json, glob, re
V=json.load(open('/tmp/step25_vals.json'))
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T="Traffic, and the wagon trail behind the Hales"
ALT="The valley trail in September 1826: a wide earth track along the back of the Hales' lot, at the foot of the higher ground"
SUM="Traffic up the valley is counted; in summer 1826 a wagon trail is cut behind the Hales' lot, together or not."
META="STEP 25 · VERSION 0.0.4 · 29 NOVEMBER 2026"
T24="The project queue, and neighbors ready for winter"
ALT24="The side panel's Projects section on 3 March 1824: the log cabin first, then a garden and a woodshed, and a chicken coop set aside"
SUM24="A project queue to reorder and set aside; the side panel folds away; neighbors build a woodshed, lay in wood, then ask."
META24="STEP 24 · VERSION 0.0.4 · 29 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-24.html"><img src="shots/76_the_project_queue.jpg" alt="{ALT24}" width="1280" height="720"><span><span class="step-no">Step 24 · latest</span><strong>{T24}</strong><span class="step-meta">{META24}</span><span class="step-sum">{SUM24}</span><span class="cta-text">Read step 24 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-25.html"><img src="shots/84_the_valley_trail.jpg" alt="{ALT}" width="1280" height="720"><span><span class="step-no">Step 25 · latest</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 25 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 24 · latest','Step 24'), NEW.replace('Step 25 · latest','Step 25'))
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step24"',f'<div class="step-grid"><a class="step-card" id="step25" href="log/step-25.html"><img src="shots/84_the_valley_trail.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 25</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a><a class="step-card" id="step24"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {V["total"]} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> The rest of 0.0.4: the wagon trail behind the Hales (summer 1826), claims as property (the old cabin leased to later families), the third family in spring 1826</li>',
 '<li><span class="badge done">Done</span> Traffic up the valley, and a wagon trail behind the Hales in summer 1826</li><li><span class="badge next">Next</span> The rest of 0.0.4: claims as property (the old cabin leased to later families), the third family in spring 1826</li>')
s=open(f'{ROOT}/fieldnotes.html').read()
row24='<tr><td><a href="log/step-24.html#field-notes">24</a></td>'
i=s.index(row24); j=s.index('</tr>', i)+5
s=s[:j]+f'<tr><td><a href="log/step-25.html#field-notes">25</a></td><td>{T}</td><td>{V["fieldnotes_row"]}</td></tr>'+s[j:]
open(f'{ROOT}/fieldnotes.html','w').write(s)
s=open(f'{ROOT}/log/step-24.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-23.html">← Step 23: Visitors and Clark</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2, s.count(old)
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-23.html">← Step 23: Visitors and Clark</a><a href="step-25.html">Step 25: The wagon trail →</a></nav>')
open(f'{ROOT}/log/step-24.html','w').write(s)
rep('roadmap.html','the project queue (<a href="log/step-24.html">step 24</a>); the wagon trail, deeds and registration next</small>',
 'the project queue (<a href="log/step-24.html">step 24</a>); traffic and the wagon trail (<a href="log/step-25.html">step 25</a>); deeds and registration next</small>')
rep('roadmap.html','<tr><td>0.0.4: paths, movement, land ownership</td>',
 '<tr><td>0.0.4, step 25: traffic and the wagon trail</td><td>Every visitor and family wagon counts as traffic; in summer 1826 a wagon trail is cut along the back of the Hales\' lot, at the foot of the higher ground, the length of the valley: together with the Pratts, by the Hales, or left to the Pratts (<a href="log/step-25.html">step 25</a>).</td><td><span class="badge done">Done</span></td></tr><tr><td>0.0.4: paths, movement, land ownership</td>')
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 24<', r'\1 of 25<', s)
    if s2!=s: open(f,'w').write(s2)
print('pages ok')
