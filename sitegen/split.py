import re, os, html
ROOT='/home/claude/projectsettlement'
idx=open(f'{ROOT}/index.html').read()
bl=open(f'{ROOT}/buildlog.html').read()
fn=open(f'{ROOT}/fieldnotes.html').read()

NAV=[('index.html','Home'),('vision.html','Vision'),('systems.html','Systems'),('technical.html','Technical'),
     ('roadmap.html','Roadmap'),('decisions.html','Decisions'),('buildlog.html','Build log'),('fieldnotes.html','Field notes')]

def page(title, desc, body, current, depth=0, footer=''):
    pre='../'*depth
    nav=''.join(f'<a href="{pre}{h}"{" aria-current=\"true\"" if h==current else ""}>{t}</a>' for h,t in NAV)
    foot=footer or 'Screenshots are from the game. Illustrations are concept art.'
    return (f'<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<meta name="description" content="{html.escape(desc)}"><title>{html.escape(title)}</title><link rel="stylesheet" href="{pre}style.css"></head>'
            f'<body><a class="skip" href="#main">Skip to content</a><header class="top"><a class="brand" href="{pre}index.html"><span class="mark">◈</span> SETTLEMENT <small>DESIGN JOURNAL</small></a>'
            f'<button id="menu" aria-expanded="false" aria-controls="nav">Contents ☰</button><nav id="nav" aria-label="Contents">{nav}</nav></header>'
            f'<main id="main">{body}</main><footer><span>SETTLEMENT / {html.escape(title.split("— ")[-1])}</span><span>{foot}</span></footer>'
            f'<script src="{pre}script.js" defer></script></body></html>')

ANCH={'#home':'index.html','#vision':'vision.html','#evolution':'vision.html#evolution','#systems':'systems.html','#region':'systems.html#region',
      '#technical':'technical.html','#roadmap':'roadmap.html','index.html#vision':'vision.html','index.html#evolution':'vision.html#evolution',
      'index.html#systems':'systems.html','index.html#region':'systems.html#region','index.html#technical':'technical.html','index.html#roadmap':'roadmap.html'}
def fixlinks(s, depth=0):
    for k,v in sorted(ANCH.items(), key=lambda kv:-len(kv[0])):
        s=s.replace(f'href="{k}"', f'href="{"../"*depth}{v}"')
    return s

def section(name):
    m=re.search(r'<section id="%s"[^>]*>.*?</section>' % name, idx, re.S)
    return m.group(0)
hero=re.search(r'<section id="home".*?</section>', idx, re.S).group(0)
status=re.search(r'<section class="status-strip".*?</section>', idx, re.S).group(0)
closing=re.search(r'<section class="closing">.*?</section>', idx, re.S).group(0)

# --- Build-log steps ---------------------------------------------------------------
steps=[]
for m in re.finditer(r'<article class="log-entry" id="step(\d+)">(.*?)</article>', bl, re.S):
    n=int(m.group(1)); inner=m.group(2)
    title=re.search(r'<h3>(.*?)</h3>', inner).group(1)
    meta=re.search(r'<span class="meta">(.*?)</span>', inner).group(1)
    img=re.search(r'<img src="(shots/[^"]+)" alt="([^"]*)"', inner)
    # summary: first plain paragraph (not planned / why)
    paras=re.findall(r'<p>(.*?)</p>', inner, re.S)
    summ=re.sub('<[^>]+>','',paras[0]) if paras else ''
    summ=summ.split('. ')[0].rstrip('.')+'.'
    inner=re.sub(r'<p class="fn-link">.*?</p>','',inner, flags=re.S)
    steps.append({'n':n,'title':title,'meta':meta,'inner':inner,'img':img.group(1) if img else '','alt':img.group(2) if img else '','summary':summ})
fns={}
for m in re.finditer(r'<article class="log-entry" id="fn(\d+)">(.*?)</article>', fn, re.S):
    inner=m.group(2)
    inner=re.sub(r'<span class="meta">.*?</span>','',inner, count=1, flags=re.S)
    inner=re.sub(r'<h3>.*?</h3>','',inner, count=1, flags=re.S)
    fns[int(m.group(1))]=inner
N=len(steps)
os.makedirs(f'{ROOT}/log', exist_ok=True)
def stepfile(n): return f'step-{n:02d}.html'
for i,st in enumerate(steps):
    n=st['n']
    inner=st['inner'].replace('src="shots/','src="../shots/')
    inner=inner.replace('href="fieldnotes.html','href="../fieldnotes.html').replace('href="buildlog.html','href="../buildlog.html')
    inner=fixlinks(inner,1)
    prevl=f'<a href="{stepfile(steps[i-1]["n"])}">← Step {steps[i-1]["n"]}: {steps[i-1]["title"]}</a>' if i>0 else '<span></span>'
    nextl=f'<a href="{stepfile(steps[i+1]["n"])}">Step {steps[i+1]["n"]}: {steps[i+1]["title"]} →</a>' if i<N-1 else '<span>This is the latest build.</span>'
    pager=f'<nav class="pager" aria-label="Steps">{prevl}{nextl}</nav>'
    fnote=''
    if n in fns:
        fi=fns[n].replace('href="buildlog.html','href="../buildlog.html')
        fnote=f'<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES · HOW THIS STEP WAS CHECKED</span><h3>Field notes</h3>{fi}</section>'
    else:
        fnote=f'<section class="log-entry fieldnotes-box" id="field-notes"><span class="meta">FIELD NOTES</span><h3>Field notes</h3><p>See the <a href="../fieldnotes.html">field notes overview</a> for the checks that cover this step.</p></section>'
    body=(f'<section class="section narrow"><p class="eyebrow"><a href="../buildlog.html">Build log</a> / Step {n} of {N}</p>{pager}'
          f'<article class="log-entry" id="step{n}">{inner}</article>{fnote}{pager}</section>')
    open(f'{ROOT}/log/{stepfile(n)}','w').write(page(f'Settlement — Step {n}: {re.sub("<[^>]+>","",st["title"])}', f'Build log step {n}: {re.sub("<[^>]+>","",st["title"])}. What was planned, built and measured, with screenshots from the game and field notes.', body, 'buildlog.html', 1))

# --- Build-log index -----------------------------------------------------------------
intro=re.search(r'<p class="eyebrow">07 / Build log</p>(.*?)<h3>Steps</h3>', bl, re.S).group(1)
intro=intro.replace('<figure>','<figure class="lead-figure">')
cards=''
for st in reversed(steps):
    cards+=(f'<a class="step-card" id="step{st["n"]}" href="log/{stepfile(st["n"])}"><img src="{st["img"]}" alt="" loading="lazy" width="320" height="180">'
            f'<span class="step-no">Step {st["n"]}</span><strong>{st["title"]}</strong><span class="step-meta">{st["meta"]}</span><span class="step-sum">{st["summary"]}</span></a>')
latest=steps[-1]
body=(f'<section class="section"><p class="eyebrow">Build log</p>{intro}'
      f'<h3>Latest build</h3><a class="latest-card" href="log/{stepfile(latest["n"])}"><img src="{latest["img"]}" alt="{html.escape(latest["alt"])}" width="1280" height="720"><span><span class="step-no">Step {latest["n"]} · latest</span><strong>{latest["title"]}</strong><span class="step-meta">{latest["meta"]}</span><span class="step-sum">{latest["summary"]}</span><span class="cta-text">Read step {latest["n"]} →</span></span></a>'
      f'<h3>All steps, newest first</h3><div class="step-grid">{cards}</div></section>')
body=fixlinks(body)
blpage=page('Settlement — Build log','What has actually been built in Settlement, step by step, newest first, with screenshots from the game.', body, 'buildlog.html')
# Old links like buildlog.html#step7 land on the card; send them on to the step page.
blpage=blpage.replace('</body>','<script>(function(){var m=location.hash.match(/^#step(\\d+)$/);if(m){var n=("0"+m[1]).slice(-2);location.replace("log/step-"+n+".html");}})();</script></body>')
open(f'{ROOT}/buildlog.html','w').write(blpage)

# --- Field notes overview ------------------------------------------------------------
fintro=re.search(r'<section class="section"><p class="eyebrow">08 / Field notes</p>(.*?)</section>', fn, re.S).group(1)
fintro=re.sub(r'href="#fn(\d+)"', lambda m: f'href="log/{stepfile(int(m.group(1)))}#field-notes"', fintro)
body=f'<section class="section"><p class="eyebrow">Field notes</p>{fintro}<p>Each step\'s full field notes are on its page in the <a href="buildlog.html">build log</a>.</p></section>'
fnpage=page('Settlement — Field notes','How each Settlement build was checked: what the automated checks cover, what they show, and what playing caught that the tests missed.', body, 'fieldnotes.html')
fnpage=fnpage.replace('</body>','<script>(function(){var m=location.hash.match(/^#fn(\\d+)$/);if(m){var n=("0"+m[1]).slice(-2);location.replace("log/step-"+n+".html#field-notes");}})();</script></body>')
open(f'{ROOT}/fieldnotes.html','w').write(fnpage)

# --- Concept pages -------------------------------------------------------------------
open(f'{ROOT}/vision.html','w').write(page('Settlement — Vision','The vision for Settlement: a persistent world that grows from one house beside a creek, and how a settlement evolves.', fixlinks(section('vision')+section('evolution')), 'vision.html'))
open(f'{ROOT}/systems.html','w').write(page('Settlement — Systems','The simulation systems in Settlement and the regional layer: how a world of households, water, land and trade fits together.', fixlinks(section('systems')+section('region')), 'systems.html'))
open(f'{ROOT}/technical.html','w').write(page('Settlement — Godot & architecture','How Settlement is built in Godot: data records, a simulation core separate from the view, and the architecture.', fixlinks(section('technical')), 'technical.html'))
open(f'{ROOT}/roadmap.html','w').write(page('Settlement — Roadmap','The Settlement roadmap: original milestones with live status, the steps before neighbors, gaps found, and design principles.', fixlinks(section('roadmap')), 'roadmap.html'))

# --- Home ---------------------------------------------------------------------------
tiles=''.join(f'<a class="find-tile" href="{h}"><strong>{t}</strong><span>{d}</span></a>' for h,t,d in [
 ('vision.html','Vision','What the game is, and how a settlement grows from one house to a town.'),
 ('systems.html','Systems','The simulation layers, from households to regions.'),
 ('technical.html','Technical','Godot, data records, and the architecture.'),
 ('roadmap.html','Roadmap','The original milestones, live status, and what\'s next before neighbors.'),
 ('decisions.html','Decisions','Every decision so far as a tree: what was chosen, why, and what it led to.'),
 ('buildlog.html','Build log','Each step as built, with screenshots from the game. Newest first.'),
 ('fieldnotes.html','Field notes','How each build was checked, and what playing caught that the tests missed.')])
latest_box=(f'<section class="section"><p class="eyebrow">Latest build</p><a class="latest-card" href="log/{stepfile(latest["n"])}"><img src="{latest["img"]}" alt="{html.escape(latest["alt"])}" width="1280" height="720"><span><span class="step-no">Step {latest["n"]}</span><strong>{latest["title"]}</strong><span class="step-meta">{latest["meta"]}</span><span class="step-sum">{latest["summary"]}</span><span class="cta-text">Read step {latest["n"]} →</span></span></a>'
            f'<h3>Find your way</h3><div class="find-grid">{tiles}</div></section>')
home=fixlinks(hero.replace('href="#vision"','href="vision.html"')+status+latest_box+closing)
open(f'{ROOT}/index.html','w').write(page('Settlement — From a single house','A persistent settlement evolution simulator, beginning with a single house beside a creek: the design, the decisions, and a build log of the real game.', home, 'index.html',
  footer='Illustrations are original schematic concept art, not screenshots. Real screenshots are in the <a href="buildlog.html" style="color:#e6eadf">build log</a>.'))
print("steps", N, "field notes", len(fns))
