import re, glob, json
ROOT='/home/claude/projectsettlement'
V=json.load(open('/tmp/s3640_vals.json'))
TOTAL=V['total']
base=open(f'{ROOT}/log/step-35.html').read().split('<main id="main">')[0]
def head(n, t):
    h=base.replace("Build log step 35: hay for coin: the first money.", f"Build log step {n}: {t[0].lower()+t[1:]}.").replace("Settlement — Step 35: Hay for coin: the first money", f"Settlement — Step {n}: {t}")
    assert h!=base
    return h
def fig(img, alt, cap): return f'<figure><img src="../shots/{img}.jpg" alt="{alt}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'
def shots(pairs): return ''.join(f'<div class="shots">{"".join(fig(a,b,c) for a,b,c in pair)}</div>' for pair in pairs)
FOOT='<span>Screenshots are from the game. Illustrations are concept art.</span></footer><script src="../script.js" defer></script></body></html>'
PLAY=V['play']
LAST=40
T={36:"Jonas Reed's trading post",37:"The township, the Ashbys' winter and talk of irrigation",38:"1827: ten households take up the lots",39:"The schoolhouse",40:"Reed's store"}
SHORT={35:"Hay for coin",36:"Jonas Reed's trading post",37:"The township",38:"1827: ten households",39:"The schoolhouse",40:"Reed's store"}
def pager(n):
    prev=f'<a href="step-{n-1:02d}.html">← Step {n-1}: {SHORT[n-1]}</a>'
    nxt=f'<a href="step-{n+1:02d}.html">Step {n+1}: {SHORT[n+1]} →</a>' if n<LAST else '<span>This is the latest build.</span>'
    return f'<nav class="pager" aria-label="Steps">{prev}{nxt}</nav>'
def page(n, why, planned, items, shotpairs, measured, notyet, rows, checks, caught):
    p=pager(n)
    body=f'''<main id="main"><section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of {LAST}</p>{p}<article class="log-entry" id="step{n}"><span class="meta">STEP {n} · VERSION 0.0.4 EXTENDED · 30 NOVEMBER 2026</span><h3>{T[n]}</h3>
<p class="why"><strong>How we got here.</strong> {why}</p>
<p class="planned">Planned: {planned}</p>
<ul>{''.join(f"<li>{i}</li>" for i in items)}</ul>
{PLAY}
{shots(shotpairs)}
<div class="result"><strong>Measured in that game:</strong> {measured}</div>
<div class="why"><strong>Not yet:</strong> {notyet}</div>
</article><section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>
<p class="planned"><strong>Checks:</strong> {rows} · {TOTAL} checks in all, every one passing</p>
<p><strong>What they show</strong></p><ul>{''.join(f"<li>{c}</li>" for c in checks)}</ul>
<div class="why"><strong>What playing caught that the checks didn't</strong><ul>{''.join(f"<li>{c}</li>" for c in caught)}</ul></div></section>{p}</section></main><footer><span>SETTLEMENT / Step {n}: {T[n]}</span>{FOOT}'''
    open(f'{ROOT}/log/step-{n:02d}.html','w').write(head(n,T[n])+body)

for n in range(36, 41):
    P=V['pages'][str(n)]
    page(n, P['why'], P['planned'], P['items'], P['pairs'], P['measured'], P['notyet'], P['row'], P['checks'], P['caught'])

# index cards, buildlog, fieldnotes, roadmap
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
SUM={n: V['pages'][str(n)]['sum'] for n in range(36,41)}
IMG={n: V['pages'][str(n)]['img'] for n in range(36,41)}
META=lambda n: f"STEP {n} · VERSION 0.0.4 EXTENDED · 30 NOVEMBER 2026"
T35="Hay for coin: the first money"
SUM35="From 1826 travellers buy hay for coin; the merchant takes it; Thomas watches what's done with the money."
META35="STEP 35 · VERSION 0.0.4 · 30 NOVEMBER 2026"
OLD=f'<a class="latest-card" href="log/step-35.html"><img src="shots/125_a_traveller_asks_to_buy_hay.jpg" alt="A traveller asks to buy hay, paying in coin" width="1280" height="720"><span><span class="step-no">Step 35 · latest</span><strong>{T35}</strong><span class="step-meta">{META35}</span><span class="step-sum">{SUM35}</span><span class="cta-text">Read step 35 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-40.html"><img src="shots/{IMG[40]}.jpg" alt="{V["pages"]["40"]["alt"]}" width="1280" height="720"><span><span class="step-no">Step 40 · latest</span><strong>{T[40]}</strong><span class="step-meta">{META(40)}</span><span class="step-sum">{SUM[40]}</span><span class="cta-text">Read step 40 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 35 · latest','Step 35'), NEW.replace('Step 40 · latest','Step 40'))
card=lambda n: f'<a class="step-card" id="step{n}" href="log/step-{n}.html"><img src="shots/{IMG[n]}.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step {n}</span><strong>{T[n]}</strong><span class="step-meta">{META(n)}</span><span class="step-sum">{SUM[n]}</span></a>'
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step35"','<div class="step-grid">'+''.join(card(n) for n in (40,39,38,37,36))+'<a class="step-card" id="step35"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {TOTAL} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> 0.0.4 extended: more families in spring 1827, one bringing a teacher; a schoolhouse by 1828; the first town infrastructure</li>',
 '<li><span class="badge done">Done</span> 0.0.4 extended: Jonas Reed\'s trading post; the township and the first talk of irrigation; ten households in 1827; the schoolhouse; Reed\'s store</li><li><span class="badge next">Next</span> Plugging the holes in 0.0.4 extended, then the owner\'s call</li>')
s=open(f'{ROOT}/fieldnotes.html').read()
row='<tr><td><a href="log/step-35.html#field-notes">35</a></td>'
i=s.index(row); j=s.index('</tr>', i)+5
s=s[:j]+''.join(f'<tr><td><a href="log/step-{n}.html#field-notes">{n}</a></td><td>{T[n]}</td><td>{V["pages"][str(n)]["row"]}</td></tr>' for n in range(36,41))+s[j:]
open(f'{ROOT}/fieldnotes.html','w').write(s)
s=open(f'{ROOT}/log/step-35.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-34.html">← Step 34: Families learn</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-34.html">← Step 34: Families learn</a><a href="step-36.html">Step 36: Jonas Reed\'s trading post →</a></nav>')
open(f'{ROOT}/log/step-35.html','w').write(s)
old_row_start='<tr><td>0.0.4 extended: 1827, a year of growth</td>'
s=open(f'{ROOT}/roadmap.html').read()
i=s.index(old_row_start); j=s.index('</tr>', i)+5
newrows=('<tr><td>0.0.4 extended, step 36: the trading post</td><td>Jonas Reed settles on the road in 1826 on terms the Hales set, and buys and sells for coin (<a href="log/step-36.html">step 36</a>).</td><td><span class="badge done">Done</span></td></tr>'
 '<tr><td>0.0.4 extended, step 37: the township</td><td>Lots laid out in the winter of 1826, led as the player chooses; the Ashbys\' winter work; the first talk of irrigation (<a href="log/step-37.html">step 37</a>).</td><td><span class="badge done">Done</span></td></tr>'
 '<tr><td>0.0.4 extended, step 38: 1827</td><td>Ten households take the lots in the order they come; four tradesmen (<a href="log/step-38.html">step 38</a>).</td><td><span class="badge done">Done</span></td></tr>'
 '<tr><td>0.0.4 extended, step 39: the schoolhouse</td><td>Sarah Ashby commissions it; every family gives labor; good will toward the Hales; winter school (<a href="log/step-39.html">step 39</a>).</td><td><span class="badge done">Done</span></td></tr>'
 '<tr><td>0.0.4 extended, step 40: the store</td><td>Reed\'s store beside his post: tools, and accounts for families who pay at harvest (<a href="log/step-40.html">step 40</a>).</td><td><span class="badge done">Done</span></td></tr>'
 '<tr><td>0.0.4 extended: holes to plug</td><td>The owner, 30 November 2026: "Go ahead and build out all 5 steps of the plan into the game. We\'ll plug holes once that\'s built." The five are built (steps 36 to 40). Next: the holes he finds in play. Later: a player who stunts the growth; the second block of land.</td><td><span class="badge next">Next</span></td></tr>')
s=s[:i]+newrows+s[j:]
open(f'{ROOT}/roadmap.html','w').write(s)
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 35<', r'\1 of 40<', s)
    if s2!=s: open(f,'w').write(s2)
print('ok')
