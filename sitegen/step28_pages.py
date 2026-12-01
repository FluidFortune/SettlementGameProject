ROOT='/home/claude/projectsettlement'
import json, glob, re
V=json.load(open('/tmp/step28_vals.json'))
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T="Hay ricks, the Whitcombs' cattle, and hay in trade"
ALT="The Whitcombs' cabin in January 1827 under a foot of snow, with their haystack beside it"
SUM="Hay ricks for more room; the Whitcombs' cattle on hay they make themselves; hay in deals and loans; no premature warnings."
META="STEP 28 · VERSION 0.0.4 · 29 NOVEMBER 2026"
IMG="97_january_the_whitcombs_stack"
T27="The third family, the Whitcombs"
ALT27="A pop-up on 18 April 1826: another wagon has come up the valley, the Whitcombs, with a bull and two cows"
SUM27="Spring 1826: the Whitcombs come up the rough tracks under the first rule, with a bull for Bessie and cows to trade."
META27="STEP 27 · VERSION 0.0.4 · 29 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-27.html"><img src="shots/87_the_whitcombs_arrive.jpg" alt="{ALT27}" width="1280" height="720"><span><span class="step-no">Step 27 · latest</span><strong>{T27}</strong><span class="step-meta">{META27}</span><span class="step-sum">{SUM27}</span><span class="cta-text">Read step 27 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-28.html"><img src="shots/{IMG}.jpg" alt="{ALT}" width="1280" height="720"><span><span class="step-no">Step 28 · latest</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 28 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 27 · latest','Step 27'), NEW.replace('Step 28 · latest','Step 28'))
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step27"',f'<div class="step-grid"><a class="step-card" id="step28" href="log/step-28.html"><img src="shots/{IMG}.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 28</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a><a class="step-card" id="step27"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {V["total"]} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> The fourth family (leaning autumn 1826), leasing the old cabin</li>',
 '<li><span class="badge done">Done</span> Hay ricks, the Whitcombs\' cattle on hay, hay in trade</li><li><span class="badge next">Next</span> The fourth family in autumn 1826, leasing the old cabin at a rent the Hales set</li>')
s=open(f'{ROOT}/fieldnotes.html').read()
row='<tr><td><a href="log/step-27.html#field-notes">27</a></td>'
i=s.index(row); j=s.index('</tr>', i)+5
s=s[:j]+f'<tr><td><a href="log/step-28.html#field-notes">28</a></td><td>{T}</td><td>{V["fieldnotes_row"]}</td></tr>'+s[j:]
open(f'{ROOT}/fieldnotes.html','w').write(s)
s=open(f'{ROOT}/log/step-27.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-26.html">← Step 26: Claims as property</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2, s.count(old)
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-26.html">← Step 26: Claims as property</a><a href="step-28.html">Step 28: Hay →</a></nav>')
open(f'{ROOT}/log/step-27.html','w').write(s)
rep('roadmap.html','the third family (<a href="log/step-27.html">step 27</a>); deeds and registration later</small>',
 'the third family (<a href="log/step-27.html">step 27</a>); hay ricks and neighbors\' hay (<a href="log/step-28.html">step 28</a>); deeds and registration later</small>')
rep('roadmap.html','<tr><td>0.0.4: what remains</td>',
 '<tr><td>0.0.4, step 28: hay</td><td>Hay ricks for more room; the Whitcombs\' cattle graze and eat hay they make themselves; hay in deals and loans between households; hay warnings only for the winter in front of the cow (<a href="log/step-28.html">step 28</a>).</td><td><span class="badge done">Done</span></td></tr><tr><td>0.0.4: what remains</td>')
s=open(f'{ROOT}/roadmap.html').read()
s=re.sub(r'(<tr><td>0\.0\.4: what remains</td><td>).*?(</td>)', r'\1Done: the third family under the first agreement, claims and leases, the old cabin\'s first lease, the footbridge and the valley trail, founding households, hay (steps 22 to 28). Still to come: the fourth family in autumn 1826, leasing the old cabin at a rent the Hales set, from free to taking advantage of them (step 29); selling or trading part or all of a claim, with an easement to the second block in mind (step 30); traffic on the trail: travellers seen on it, a ford for wagons, light wear and shared upkeep (step 31). Deeds and a land office later.\2', s, count=1, flags=re.S)
open(f'{ROOT}/roadmap.html','w').write(s)
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 27<', r'\1 of 28<', s)
    if s2!=s: open(f,'w').write(s2)
print('pages ok')
