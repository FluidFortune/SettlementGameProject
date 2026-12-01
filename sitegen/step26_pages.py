ROOT='/home/claude/projectsettlement'
import json, glob, re
V=json.load(open('/tmp/step26_vals.json'))
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T="Claims as property, and hay for the winter"
ALT="The Original Homestead's card: held by the Hales, a founding household; leased to Clark Beddows over the winter of 1824 to 1825"
SUM="Founding households recorded with the first agreement; holdings and leases; the Hay priority past 90 days, and a winter warning."
META="STEP 26 · VERSION 0.0.4 · 29 NOVEMBER 2026"
T25="Traffic, and the wagon trail behind the Hales"
ALT25="The valley trail in September 1826: a wide earth track along the back of the Hales' lot, at the foot of the higher ground"
SUM25="Traffic up the valley is counted; in summer 1826 a wagon trail is cut behind the Hales' lot, together or not."
META25="STEP 25 · VERSION 0.0.4 · 29 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-25.html"><img src="shots/84_the_valley_trail.jpg" alt="{ALT25}" width="1280" height="720"><span><span class="step-no">Step 25 · latest</span><strong>{T25}</strong><span class="step-meta">{META25}</span><span class="step-sum">{SUM25}</span><span class="cta-text">Read step 25 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-26.html"><img src="shots/86_the_old_cabins_lease.jpg" alt="{ALT}" width="1280" height="720"><span><span class="step-no">Step 26 · latest</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 26 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 25 · latest','Step 25'), NEW.replace('Step 26 · latest','Step 26'))
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step25"',f'<div class="step-grid"><a class="step-card" id="step26" href="log/step-26.html"><img src="shots/86_the_old_cabins_lease.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 26</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a><a class="step-card" id="step25"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {V["total"]} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> The rest of 0.0.4: claims as property (the old cabin leased to later families), the third family in spring 1826</li>',
 '<li><span class="badge done">Done</span> Claims as property: founding households, holdings, leases; hay for the winter</li><li><span class="badge next">Next</span> The third family in spring 1826, with a bull, up the unimproved tracks before the trail</li>')
s=open(f'{ROOT}/fieldnotes.html').read()
row='<tr><td><a href="log/step-25.html#field-notes">25</a></td>'
i=s.index(row); j=s.index('</tr>', i)+5
s=s[:j]+f'<tr><td><a href="log/step-26.html#field-notes">26</a></td><td>{T}</td><td>{V["fieldnotes_row"]}</td></tr>'+s[j:]
open(f'{ROOT}/fieldnotes.html','w').write(s)
s=open(f'{ROOT}/log/step-25.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-24.html">← Step 24: The project queue</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2, s.count(old)
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-24.html">← Step 24: The project queue</a><a href="step-26.html">Step 26: Claims as property →</a></nav>')
open(f'{ROOT}/log/step-25.html','w').write(s)
rep('roadmap.html','traffic and the wagon trail (<a href="log/step-25.html">step 25</a>); deeds and registration next</small>',
 'traffic and the wagon trail (<a href="log/step-25.html">step 25</a>); claims as property, founding households and leases (<a href="log/step-26.html">step 26</a>); deeds and registration later</small>')
rep('roadmap.html','<tr><td>0.0.4: paths, movement, land ownership</td>',
 '<tr><td>0.0.4, step 26: claims as property</td><td>Founding households recorded with the first agreement; holdings on the Land panel and building cards; leases with weekly rent, Clark\'s winter as the old cabin\'s first. Also hay for the winter (<a href="log/step-26.html">step 26</a>).</td><td><span class="badge done">Done</span></td></tr><tr><td>0.0.4: paths, movement, land ownership</td>')
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 25<', r'\1 of 26<', s)
    if s2!=s: open(f,'w').write(s2)
print('pages ok')
