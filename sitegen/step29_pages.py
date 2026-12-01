ROOT='/home/claude/projectsettlement'
import json, glob, re
V=json.load(open('/tmp/step29_vals.json'))
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T="The fourth family, and the rent the Hales set"
ALT="Josiah Ashby asks to lease the old cabin; the Hales choose the rent, from freely to hard terms, or turn them away"
SUM="Autumn 1826: the Ashbys come too late to build and lease the old cabin, at a rent the Hales set, from free to exploitative."
META="STEP 29 · VERSION 0.0.4 · 29 NOVEMBER 2026"
IMG="99_josiah_asks_for_the_old_cabin"
T27="Hay ricks, the Whitcombs' cattle, and hay in trade"
ALT27="The Whitcombs' cabin in January 1827 under a foot of snow, with their haystack beside it"
SUM27="Hay ricks for more room; the Whitcombs' cattle on hay they make themselves; hay in deals and loans; no premature warnings."
META27="STEP 28 · VERSION 0.0.4 · 29 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-28.html"><img src="shots/97_january_the_whitcombs_stack.jpg" alt="{ALT27}" width="1280" height="720"><span><span class="step-no">Step 28 · latest</span><strong>{T27}</strong><span class="step-meta">{META27}</span><span class="step-sum">{SUM27}</span><span class="cta-text">Read step 28 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-29.html"><img src="shots/{IMG}.jpg" alt="{ALT}" width="1280" height="720"><span><span class="step-no">Step 29 · latest</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 29 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 28 · latest','Step 28'), NEW.replace('Step 29 · latest','Step 29'))
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step28"',f'<div class="step-grid"><a class="step-card" id="step29" href="log/step-29.html"><img src="shots/{IMG}.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 29</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a><a class="step-card" id="step28"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {V["total"]} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> The fourth family in autumn 1826, leasing the old cabin at a rent the Hales set</li>',
 '<li><span class="badge done">Done</span> The fourth family, the Ashbys, leasing the old cabin at a rent the Hales set</li><li><span class="badge next">Next</span> Selling or trading part or all of a claim</li>')
s=open(f'{ROOT}/fieldnotes.html').read()
row='<tr><td><a href="log/step-28.html#field-notes">28</a></td>'
i=s.index(row); j=s.index('</tr>', i)+5
s=s[:j]+f'<tr><td><a href="log/step-29.html#field-notes">29</a></td><td>{T}</td><td>{V["fieldnotes_row"]}</td></tr>'+s[j:]
open(f'{ROOT}/fieldnotes.html','w').write(s)
s=open(f'{ROOT}/log/step-28.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-27.html">← Step 27: The third family</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2, s.count(old)
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-27.html">← Step 27: The third family</a><a href="step-29.html">Step 29: The fourth family →</a></nav>')
open(f'{ROOT}/log/step-28.html','w').write(s)
rep('roadmap.html','hay ricks and neighbors\' hay (<a href="log/step-28.html">step 28</a>); deeds and registration later</small>',
 'hay ricks and neighbors\' hay (<a href="log/step-28.html">step 28</a>); the fourth family leasing the old cabin (<a href="log/step-29.html">step 29</a>); deeds and registration later</small>')
rep('roadmap.html','<tr><td>0.0.4: what remains</td>',
 '<tr><td>0.0.4, step 29: the fourth family</td><td>The Ashbys, 9 October 1826, too late to build, lease the old cabin at a rent the Hales set: freely, a fair rent, a share of their first harvest, hard terms, or turned away to their wagon (<a href="log/step-29.html">step 29</a>).</td><td><span class="badge done">Done</span></td></tr><tr><td>0.0.4: what remains</td>')
s=open(f'{ROOT}/roadmap.html').read()
s=re.sub(r'(<tr><td>0\.0\.4: what remains</td><td>).*?(</td>)', r'\1Done: the third family under the first agreement, claims and leases, the old cabin\'s first lease, the footbridge and the valley trail, founding households, hay, the fourth family leasing the old cabin (steps 22 to 29). Still to come: selling or trading part or all of a claim, with an easement to the second block in mind (step 30); traffic on the trail: travellers seen on it, a ford for wagons, light wear and shared upkeep (step 31). Deeds and a land office later.\2', s, count=1, flags=re.S)
open(f'{ROOT}/roadmap.html','w').write(s)
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 28<', r'\1 of 29<', s)
    if s2!=s: open(f,'w').write(s2)
print('pages ok')
