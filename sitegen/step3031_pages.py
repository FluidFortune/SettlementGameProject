ROOT='/home/claude/projectsettlement'
import json, glob, re
V=json.load(open('/tmp/step3031_vals.json'))
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T29="The fourth family, and the rent the Hales set"
ALT29="Josiah Ashby asks to lease the old cabin; the Hales choose the rent, from freely to hard terms, or turn them away"
SUM29="Autumn 1826: the Ashbys come too late to build and lease the old cabin, at a rent the Hales set, from free to exploitative."
META29="STEP 29 · VERSION 0.0.4 · 29 NOVEMBER 2026"
T30="Land changing hands"; IMG30="106_a_right_of_way_across_the_whitcombs_claim"
SUM30="Strips of claims and rights of way for goods or work; a leaving family's claim; an absent owner's cabin to rent."
META30="STEP 30 · VERSION 0.0.4 · 30 NOVEMBER 2026"
T31="Traffic on the trail"; IMG31="109_a_wagon_on_the_valley_trail"
ALT31="A freight wagon with its oxen on the valley road"
SUM31="The trail is a road between two towns: passers seen on it, a ford at the upper end, wear, and mending shared by every family."
META31="STEP 31 · VERSION 0.0.4 · 30 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-29.html"><img src="shots/99_josiah_asks_for_the_old_cabin.jpg" alt="{ALT29}" width="1280" height="720"><span><span class="step-no">Step 29 · latest</span><strong>{T29}</strong><span class="step-meta">{META29}</span><span class="step-sum">{SUM29}</span><span class="cta-text">Read step 29 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-31.html"><img src="shots/{IMG31}.jpg" alt="{ALT31}" width="1280" height="720"><span><span class="step-no">Step 31 · latest</span><strong>{T31}</strong><span class="step-meta">{META31}</span><span class="step-sum">{SUM31}</span><span class="cta-text">Read step 31 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 29 · latest','Step 29'), NEW.replace('Step 31 · latest','Step 31'))
card=lambda n,img,t,meta,sm: f'<a class="step-card" id="step{n}" href="log/step-{n}.html"><img src="shots/{img}.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step {n}</span><strong>{t}</strong><span class="step-meta">{meta}</span><span class="step-sum">{sm}</span></a>'
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step29"','<div class="step-grid">'+card(31,IMG31,T31,META31,SUM31)+card(30,IMG30,T30,META30,SUM30)+'<a class="step-card" id="step29"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {V["total"]} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> Selling or trading part or all of a claim</li>',
 '<li><span class="badge done">Done</span> Land changing hands: strips, rights of way, a leaving family\'s claim</li><li><span class="badge done">Done</span> Traffic on the trail: a road between two towns, the ford, shared mending</li><li><span class="badge next">Next</span> 0.0.4 is done; what comes next is the owner\'s call</li>')
s=open(f'{ROOT}/fieldnotes.html').read()
row='<tr><td><a href="log/step-29.html#field-notes">29</a></td>'
i=s.index(row); j=s.index('</tr>', i)+5
s=s[:j]+f'<tr><td><a href="log/step-30.html#field-notes">30</a></td><td>{T30}</td><td>{V["s30_row"]}</td></tr><tr><td><a href="log/step-31.html#field-notes">31</a></td><td>{T31}</td><td>{V["s31_row"]}</td></tr>'+s[j:]
open(f'{ROOT}/fieldnotes.html','w').write(s)
s=open(f'{ROOT}/log/step-29.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-28.html">← Step 28: Hay</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2, s.count(old)
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-28.html">← Step 28: Hay</a><a href="step-30.html">Step 30: Land changing hands →</a></nav>')
open(f'{ROOT}/log/step-29.html','w').write(s)
rep('roadmap.html','the fourth family leasing the old cabin (<a href="log/step-29.html">step 29</a>); deeds and registration later</small>',
 'the fourth family leasing the old cabin (<a href="log/step-29.html">step 29</a>); land changing hands (<a href="log/step-30.html">step 30</a>); traffic on the trail (<a href="log/step-31.html">step 31</a>); deeds and registration later</small>')
rep('roadmap.html','<tr><td>0.0.4: what remains</td>',
 '<tr><td>0.0.4, step 30: land changing hands</td><td>Strips of claims and rights of way for goods or work; a leaving family offers its claim; an absent owner\'s cabin rented by letter (<a href="log/step-30.html">step 30</a>).</td><td><span class="badge done">Done</span></td></tr><tr><td>0.0.4, step 31: traffic on the trail</td><td>A road between two towns: passers seen on it, a ford at the upper end, wear and mending shared by every family (<a href="log/step-31.html">step 31</a>).</td><td><span class="badge done">Done</span></td></tr><tr><td>0.0.4: what remains</td>')
s=open(f'{ROOT}/roadmap.html').read()
s=re.sub(r'(<tr><td>0\.0\.4: what remains</td><td>).*?(</td><td>)<span class="badge next">Next</span>', r'\1The plan for 0.0.4 is done (steps 22 to 31): the creek and the footbridge, visitors and Clark, the project queue, the valley trail and its traffic, claims as property and leases, the third and fourth families, hay, land changing hands. Later: deeds and a land office, the 1830 bridge, the road crew. What comes next is the owner\'s call.\2<span class="badge done">Done</span>', s, count=1, flags=re.S)
s=s.replace('<tr><td>0.0.4: what remains</td>','<tr><td>0.0.4: where it stands</td>',1)
open(f'{ROOT}/roadmap.html','w').write(s)
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 29<', r'\1 of 31<', s)
    if s2!=s: open(f,'w').write(s2)
print('pages ok')
rep('roadmap.html','<tr><td>0.0.4</td><td>Paths, movement, land ownership</td><td><span class="badge part">Under way</span>','<tr><td>0.0.4</td><td>Paths, movement, land ownership</td><td><span class="badge done">Plan done</span>')
print('roadmap status ok')
