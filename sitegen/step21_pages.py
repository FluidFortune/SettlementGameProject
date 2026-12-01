ROOT='/home/claude/projectsettlement'
import json, glob, re
V=json.load(open('/tmp/step21_vals.json'))
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
T="Before 0.0.4: the owner's answers"
ALT="A pop-up on 21 August 1825: The Pratts may leave. Ezra Pratt tells Abel they are thinking of moving on; they don't feel welcome here"
SUM="The Pratts can leave; a choice on each young boar; scraps to the pigs and compost; Rose at 350 lb."
META="STEP 21 · VERSION 0.0.3 · 29 NOVEMBER 2026"
ALT20="A pop-up on 1 August 1825: Ezra Pratt's offer, curing meat, with three choices: accept Mud and Duke, counter, or decline"
SUM20="Ezra Pratt offers to teach smoke-curing for two pigs; a smokehouse by the line, or a refusal remembered."
META20="STEP 20 · VERSION 0.0.3 · 29 NOVEMBER 2026"
TITLE20="Ezra Pratt's offer: curing meat"
OLD_BL=f'<a class="latest-card" href="log/step-20.html"><img src="shots/54_ezras_offer.jpg" alt="{ALT20}" width="1280" height="720"><span><span class="step-no">Step 20 · latest</span><strong>{TITLE20}</strong><span class="step-meta">{META20}</span><span class="step-sum">{SUM20}</span><span class="cta-text">Read step 20 →</span></span></a>'
NEW_BL=f'<a class="latest-card" href="log/step-21.html"><img src="shots/63_thinking_of_leaving.jpg" alt="{ALT}" width="1280" height="720"><span><span class="step-no">Step 21 · latest</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span><span class="cta-text">Read step 21 →</span></span></a>'
rep('buildlog.html', OLD_BL, NEW_BL)
rep('index.html', OLD_BL.replace('Step 20 · latest','Step 20'), NEW_BL.replace('Step 21 · latest','Step 21'))
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step20"',f'<div class="step-grid"><a class="step-card" id="step21" href="log/step-21.html"><img src="shots/63_thinking_of_leaving.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step 21</span><strong>{T}</strong><span class="step-meta">{META}</span><span class="step-sum">{SUM}</span></a><a class="step-card" id="step20"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {V["total"]} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> 0.0.4:','<li><span class="badge done">Done</span> Before 0.0.4: the Pratts can leave if they\'re treated badly; a choice on each young boar; scraps and spoilage to the pigs and the compost heap</li><li><span class="badge next">Next</span> 0.0.4:')
rep('fieldnotes.html','<td>Curing (35) · two playthrough renders (accept, decline) · the owner\'s save, run both ways</td></tr>','<td>Curing (35) · two playthrough renders (accept, decline) · the owner\'s save, run both ways</td></tr><tr><td><a href="log/step-21.html#field-notes">21</a></td><td>Before 0.0.4: the owner\'s answers</td><td>Scraps and compost (7) · asking for food and leaving (14) · the young boars and the sow cap (8) · two playthrough renders · the owner\'s save, loaded and run</td></tr>')
s=open(f'{ROOT}/log/step-20.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-19.html">← Step 19: Trading with the neighbors</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-19.html">← Step 19: Trading with the neighbors</a><a href="step-21.html">Step 21: Before 0.0.4 →</a></nav>')
open(f'{ROOT}/log/step-20.html','w').write(s)
rep('roadmap.html','<tr><td>More meat preserving</td>','<tr><td>Before 0.0.4: the owner\'s answers</td><td>The Pratts can leave (low regard first; hunger only after the curing offer); a choice on each young boar; Rose at 350 lb; scraps and spoilage to the pigs and the compost heap; the Hales can ask the Pratts for food when they run short (<a href="log/step-21.html">step 21</a>). Held: graphics, Thomas, the Pratts\' woodshed, Bessie, salt, humor.</td><td><span class="badge done">Done</span></td></tr><tr><td>More meat preserving</td>')
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 20<', r'\1 of 21<', s)
    if s2!=s: open(f,'w').write(s2)
print('pages ok')
