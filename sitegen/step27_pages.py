ROOT='/home/claude/projectsettlement'
import json, glob, re
V=json.load(open('/tmp/step27_vals.json'))
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T="The third family, the Whitcombs"
ALT="A pop-up on 18 April 1826: another wagon has come up the valley, the Whitcombs, with a bull and two cows"
SUM="Spring 1826: the Whitcombs come up the rough tracks under the first rule, with a bull for Bessie and cows to trade."
META="STEP 27 · VERSION 0.0.4 · 29 NOVEMBER 2026"
T26="Claims as property, and hay for the winter"
ALT26="The Original Homestead's card: held by the Hales, a founding household; leased to Clark Beddows over the winter of 1824 to 1825"
SUM26="Founding households recorded with the first agreement; holdings and leases; the Hay priority past 90 days, and a winter warning."
META26="STEP 26 · VERSION 0.0.4 · 29 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-26.html"><img src="shots/86_the_old_cabins_lease.jpg" alt="{ALT26}" width="1280" height="720"><span><span class="step-no">Step 26 · latest</span><strong>{T26}</strong><span class="step-meta">{META26}</span><span class="step-sum">{SUM26}</span><span class="cta-text">Read step 26 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-27.html"><img src="shots/87_the_whitcombs_arrive.jpg" alt="{ALT}" width="1280" height="720"><span><span class="step-no">Step 27 · latest</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 27 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 26 · latest','Step 26'), NEW.replace('Step 27 · latest','Step 27'))
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step26"',f'<div class="step-grid"><a class="step-card" id="step27" href="log/step-27.html"><img src="shots/87_the_whitcombs_arrive.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 27</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a><a class="step-card" id="step26"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {V["total"]} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> The third family in spring 1826, with a bull, up the unimproved tracks before the trail</li>',
 '<li><span class="badge done">Done</span> The third family, the Whitcombs, in spring 1826, with a bull and cows</li><li><span class="badge next">Next</span> The fourth family (leaning autumn 1826), leasing the old cabin</li>')
s=open(f'{ROOT}/fieldnotes.html').read()
row='<tr><td><a href="log/step-26.html#field-notes">26</a></td>'
i=s.index(row); j=s.index('</tr>', i)+5
s=s[:j]+f'<tr><td><a href="log/step-27.html#field-notes">27</a></td><td>{T}</td><td>{V["fieldnotes_row"]}</td></tr>'+s[j:]
open(f'{ROOT}/fieldnotes.html','w').write(s)
s=open(f'{ROOT}/log/step-26.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-25.html">← Step 25: The wagon trail</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2, s.count(old)
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-25.html">← Step 25: The wagon trail</a><a href="step-27.html">Step 27: The third family →</a></nav>')
open(f'{ROOT}/log/step-26.html','w').write(s)
rep('roadmap.html','claims as property, founding households and leases (<a href="log/step-26.html">step 26</a>); deeds and registration later</small>',
 'claims as property, founding households and leases (<a href="log/step-26.html">step 26</a>); the third family (<a href="log/step-27.html">step 27</a>); deeds and registration later</small>')
rep('roadmap.html','<tr><td>0.0.4: paths, movement, land ownership</td>',
 '<tr><td>0.0.4, step 27: the third family</td><td>The Whitcombs, 18 April 1826, up the rough tracks before the trail; their claim under the first rule; a bull for Bessie and cows to trade (<a href="log/step-27.html">step 27</a>).</td><td><span class="badge done">Done</span></td></tr><tr><td>0.0.4: paths, movement, land ownership</td>')
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 26<', r'\1 of 27<', s)
    if s2!=s: open(f,'w').write(s2)
print('pages ok')
