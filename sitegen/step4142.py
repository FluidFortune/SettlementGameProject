import re, glob, json
ROOT='/home/claude/projectsettlement'
V=json.load(open('/tmp/s4142_vals.json'))
TOTAL=V['total']
base=open(f'{ROOT}/log/step-40.html').read().split('<main id="main">')[0]
def head(n, t):
    h=base.replace("Build log step 40: reed's store.", f"Build log step {n}: {t[0].lower()+t[1:]}.").replace("Settlement — Step 40: Reed's store", f"Settlement — Step {n}: {t}")
    assert h!=base
    return h
def fig(img, alt, cap): return f'<figure><img src="../shots/{img}.jpg" alt="{alt}" width="1280" height="720" loading="lazy"><figcaption>{cap}</figcaption></figure>'
def shots(pairs): return ''.join(f'<div class="shots">{"".join(fig(a,b,c) for a,b,c in pair)}</div>' for pair in pairs)
FOOT='<span>Screenshots are from the game. Illustrations are concept art.</span></footer><script src="../script.js" defer></script></body></html>'
PLAY=V['play']
LAST=42
T={41:"Families who come together, and Reed's book",42:"The schoolroom on the barn, the Pratts' field, Clark Beddows back"}
SHORT={40:"Reed's store",41:"Families who come together",42:"The schoolroom on the barn"}
def pager(n):
    prev=f'<a href="step-{n-1:02d}.html">← Step {n-1}: {SHORT[n-1]}</a>'
    nxt=f'<a href="step-{n+1:02d}.html">Step {n+1}: {SHORT[n+1]} →</a>' if n<LAST else '<span>This is the latest build.</span>'
    return f'<nav class="pager" aria-label="Steps">{prev}{nxt}</nav>'
def page(n, why, planned, items, shotpairs, measured, notyet, rows, checks, caught):
    p=pager(n)
    body=f'''<main id="main"><section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of {LAST}</p>{p}<article class="log-entry" id="step{n}"><span class="meta">STEP {n} · VERSION 0.0.4 EXTENDED · 1 DECEMBER 2026</span><h3>{T[n]}</h3>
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

for n in range(41, 43):
    P=V['pages'][str(n)]
    page(n, P['why'], P['planned'], P['items'], P['pairs'], P['measured'], P['notyet'], P['row'], P['checks'], P['caught'])

# index cards, buildlog, fieldnotes, roadmap
def rep(f, old, new):
    s=open(f'{ROOT}/{f}').read(); assert old in s, (f, old[:90]); s=s.replace(old,new,1); open(f'{ROOT}/{f}','w').write(s)
SUM={n: V['pages'][str(n)]['sum'] for n in range(41,43)}
IMG={n: V['pages'][str(n)]['img'] for n in range(41,43)}
META=lambda n: f"STEP {n} · VERSION 0.0.4 EXTENDED · 1 DECEMBER 2026"
T40="Reed's store"
P40=json.load(open('/tmp/s3640_vals.json'))['pages']['40']
OLD=f'<a class="latest-card" href="log/step-40.html"><img src="shots/{P40["img"]}.jpg" alt="{P40["alt"]}" width="1280" height="720"><span><span class="step-no">Step 40 · latest</span><strong>{T40}</strong><span class="step-meta">STEP 40 · VERSION 0.0.4 EXTENDED · 30 NOVEMBER 2026</span><span class="step-sum">{P40["sum"]}</span><span class="cta-text">Read step 40 →</span></span></a>'
NEW=f'<a class="latest-card" href="log/step-42.html"><img src="shots/{IMG[42]}.jpg" alt="{V["pages"]["42"]["alt"]}" width="1280" height="720"><span><span class="step-no">Step 42 · latest</span><strong>{T[42]}</strong><span class="step-meta">{META(42)}</span><span class="step-sum">{SUM[42]}</span><span class="cta-text">Read step 42 →</span></span></a>'
rep('buildlog.html', OLD, NEW)
rep('index.html', OLD.replace('Step 40 · latest','Step 40'), NEW.replace('Step 42 · latest','Step 42'))
card=lambda n: f'<a class="step-card" id="step{n}" href="log/step-{n}.html"><img src="shots/{IMG[n]}.jpg" alt="" loading="lazy" width="320" height="180"><span class="step-no">Step {n}</span><strong>{T[n]}</strong><span class="step-meta">{META(n)}</span><span class="step-sum">{SUM[n]}</span></a>'
rep('buildlog.html','<div class="step-grid"><a class="step-card" id="step40"','<div class="step-grid">'+card(42)+card(41)+'<a class="step-card" id="step40"')
s=open(f'{ROOT}/buildlog.html').read(); s=re.sub(r'· \d+ automated checks passing\.', f'· {TOTAL} automated checks passing.', s, count=1); open(f'{ROOT}/buildlog.html','w').write(s)
rep('index.html','<li><span class="badge next">Next</span> Plugging the holes in 0.0.4 extended, then the owner\'s call</li>',
 '<li><span class="badge done">Done</span> The first holes plugged: families who come together, Reed\'s book, the schoolroom on the barn, the Pratts\' field, Clark Beddows back</li><li><span class="badge next">Next</span> More holes as play finds them, then the owner\'s call</li>')
s=open(f'{ROOT}/fieldnotes.html').read()
row='<tr><td><a href="log/step-40.html#field-notes">40</a></td>'
i=s.index(row); j=s.index('</tr>', i)+5
s=s[:j]+''.join(f'<tr><td><a href="log/step-{n}.html#field-notes">{n}</a></td><td>{T[n]}</td><td>{V["pages"][str(n)]["row"]}</td></tr>' for n in range(41,43))+s[j:]
open(f'{ROOT}/fieldnotes.html','w').write(s)
s=open(f'{ROOT}/log/step-40.html').read()
old='<nav class="pager" aria-label="Steps"><a href="step-39.html">← Step 39: The schoolhouse</a><span>This is the latest build.</span></nav>'
assert s.count(old)==2
s=s.replace(old,'<nav class="pager" aria-label="Steps"><a href="step-39.html">← Step 39: The schoolhouse</a><a href="step-41.html">Step 41: Families who come together →</a></nav>')
open(f'{ROOT}/log/step-40.html','w').write(s)
s=open(f'{ROOT}/roadmap.html').read()
old_row_start='<tr><td>0.0.4 extended: holes to plug</td>'
i=s.index(old_row_start); j=s.index('</tr>', i)+5
newrows=('<tr><td>0.0.4 extended, step 41: families who come together</td><td>Parties of kin and companions take lots side by side, share a lot, raise each other\'s cabins and share food; little coin, and Reed\'s book: credit settled at harvest, and a family\'s standing with him (<a href="log/step-41.html">step 41</a>).</td><td><span class="badge done">Done</span></td></tr>'
 '<tr><td>0.0.4 extended, step 42: the schoolroom, the Pratts, Clark</td><td>The schoolroom onto the Hales\' barn in September, before the winter term; a field and a crib for families who went hungry; bartering with travellers; Clark Beddows back in May 1827 with cattle to sell (<a href="log/step-42.html">step 42</a>).</td><td><span class="badge done">Done</span></td></tr>'
 '<tr><td>0.0.4 extended: more holes</td><td>The owner, 30 November: "We\'ll plug holes once that\'s built." The first are plugged (steps 41 and 42). Next: what play finds. Later: a player who stunts the growth; the second block of land; an inherited route and the road kept apart from its services (Thinking Forward §67A–B).</td><td><span class="badge next">Next</span></td></tr>')
s=s[:i]+newrows+s[j:]
open(f'{ROOT}/roadmap.html','w').write(s)
for f in glob.glob(f'{ROOT}/log/step-*.html'):
    s=open(f).read(); s2=re.sub(r'(Step \d+) of 40<', r'\1 of 42<', s)
    if s2!=s: open(f,'w').write(s2)
print('ok')
