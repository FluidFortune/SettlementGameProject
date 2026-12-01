ROOT='/home/claude/projectsettlement'
import json
V=json.load(open('/tmp/step20_vals.json'))
def rep(f, old, new, count=1):
    s=open(f'{ROOT}/{f}').read()
    assert old in s, (f, old[:80])
    s=s.replace(old,new,count); open(f'{ROOT}/{f}','w').write(s)
ALT="A pop-up on 1 August 1825: Ezra Pratt's offer, curing meat, with three choices: accept Mud and Duke, counter, or decline"
SUM="Ezra Pratt offers to teach smoke-curing for two pigs; a smokehouse by the line, or a refusal remembered."
META="STEP 20 · VERSION 0.0.3 · 29 NOVEMBER 2026"
TITLE="Ezra Pratt's offer: curing meat"
OLD_LATEST_BL='<a class="latest-card" href="log/step-19.html"><img src="shots/46_a_raising_request.jpg" alt="A pop-up: A cabin raising at the Pratts\', 24 May 1825, with three choices: send help in return for theirs, send help as good neighbors, or decline" width="1280" height="720"><span><span class="step-no">Step 19 · latest</span><strong>Trading with the neighbors</strong><span class="step-meta">STEP 19 · VERSION 0.0.3 COMPLETE · 29 NOVEMBER 2026</span><span class="step-sum">Food, firewood and work between households: requests, deals, debts and regard.</span><span class="cta-text">Read step 19 →</span></span></a>'
NEW_LATEST_BL=f'<a class="latest-card" href="log/step-20.html"><img src="shots/54_ezras_offer.jpg" alt="{ALT}" width="1280" height="720"><span><span class="step-no">Step 20 · latest</span><strong>{TITLE}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 20 →</span></span></a>'
rep('buildlog.html', OLD_LATEST_BL, NEW_LATEST_BL)
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step19"',f'<div class="step-grid"><a class="step-card" id="step20" href="log/step-20.html"><img src="shots/54_ezras_offer.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 20</span><strong>{TITLE}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a><a class="step-card" id="step19"')
rep('buildlog.html','trading food and work · one creek','trading food and work, curing meat, pigs changing hands · one creek')
rep('buildlog.html','· 378 automated checks passing.',f'· {V["total"]} automated checks passing.')
OLD_LATEST_IX=OLD_LATEST_BL.replace('Step 19 · latest','Step 19')
rep('index.html', OLD_LATEST_IX, NEW_LATEST_BL.replace('Step 20 · latest','Step 20'))
rep('index.html','<li><span class="badge next">Next</span> 0.0.4:','<li><span class="badge done">Done</span> Ezra Pratt\'s curing offer, 1 August 1825: a smokehouse by the line for two pigs, or a refusal they remember; the Pratts start a herd</li><li><span class="badge next">Next</span> 0.0.4:')
rep('fieldnotes.html','<td>Exchange between households (28) · the Pratts\' garden and skills · three playthrough renders</td></tr>',f'<td>Exchange between households (28) · the Pratts\' garden and skills · three playthrough renders</td></tr><tr><td><a href="log/step-20.html#field-notes">20</a></td><td>Ezra Pratt\'s offer: curing meat</td><td>Curing (35) · two playthrough renders (accept, decline) · the owner\'s save, run both ways</td></tr>')
for old in ['<nav class="pager" aria-label="Steps"><a href="step-18.html">← Step 18: The first neighbors</a><span>This is the latest build.</span></nav>']:
    s=open(f'{ROOT}/log/step-19.html').read()
    n=s.count(old); assert n==2, n
    s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-18.html">← Step 18: The first neighbors</a><a href="step-20.html">Step 20: Ezra Pratt\'s offer →</a></nav>')
    s=s.replace('Step 19 of 19','Step 19 of 20')
    open(f'{ROOT}/log/step-19.html','w').write(s)
rep('roadmap.html','<tr><td>Meat salting and preserving</td><td>Planned for after neighbors. The basics exist: salt pork from a sack that runs out, and meat that keeps while it freezes. Still to come: salt as the first traded good, a smokehouse for hams and bacon, cures, lard, sausage, a butchering day with the neighbors, and game and fish preserved too.</td><td><span class="badge todo">Planned</span></td></tr>',
 '<tr><td>Ezra Pratt\'s curing offer</td><td>1 August 1825: smoke-curing for two pigs, a smokehouse on the Hales\' side of the line, Ezra\'s paid work at it; or a refusal they remember. Hard cut-offs for leaving and arriving (<a href="log/step-20.html">step 20</a>).</td><td><span class="badge done">Done</span></td></tr><tr><td>More meat preserving</td><td>The basics exist: salt pork from a sack that runs out, meat that keeps while it freezes, and now smoking. Still to come: salt as a traded good, brine and dry cures, lard, sausage, a butchering day with the neighbors, and game and fish preserved too.</td><td><span class="badge todo">Planned</span></td></tr>')
print('pages ok')
import glob, re
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 19<', r'\1 of 20<', s)
    if s2!=s: open(f,'w').write(s2)
print('of-20 ok')
