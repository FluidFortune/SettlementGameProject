# "Thinking forward": the owner's long-range thinking, on the roadmap page, with a tile on the home page.
ROOT='/home/claude/projectsettlement'
import re, html
def esc(t): return html.escape(t, quote=False)
THREADS=[
 ("The second zone: farmland, and maybe suburbs later",
  "The second map (adjacent land) is where agriculture is going to grow. ... that agricultural plot may eventually give way to subdivisions post-World War I or World War II ... Or. It could be kept agricultural. Again. Choices.",
  "Access and maybe irrigation have to be worked out before that zone opens. Already shaping the game: the Hales' starting lot shrank from 30 acres to 7.5, so the middle of the valley stays open for growth (step 23).",
  "Later"),
 ("The 1826 wagon trail: Main Street, or an expressway?",
  "In 1826 they are not thinking about it, but this is the way road systems evolve and we have to think about it.",
  "As traffic grows, a trail is cut in summer 1826 along the back of the built half of the Hales' lot, between the creek-side lots and the higher ground. In the 1940s, does an expressway follow its line, or bypass it farther from the creek, maybe on an edge of the farmland? Does the trail become Main Street, or is the first town centre built elsewhere? The owner has his own ideas about where; other designers might disagree. Shaping the game now: the trail is a real record from the day it's cut (who, when, its line), like the footbridge, so later roads can follow it or not. Built in step 25.",
  "The trail: step 25. Its future: much later"),
 ("The landscape across generations",
  "We're not thinking about 1830. We're thinking about what an 1830 landscape may look like in 1880, 1930 … 2030.",
  "The study behind the game's approach (Thinking Forward, 30 November 2026): keep the first footpath, crossing and wagon road legible to later generations. Record now, simulate later: stable records with dates and histories, access agreements, ownership, the road's alignment and purpose. Not a freeway engine in the cabin years. Its gaps against the game (corridors apart from roads, crossings as records, unbuilt proposals kept, dated geometry) are open in the decision tree.",
  "Records: from now on. The systems that use them: later eras"),
 ("A ford, a bridge in 1830, a highway department, a railroad",
  "Yes, light wear, shared upkeep, with longer term there being a sort of version of a \"highway department.\" That eventually becomes the actual highway department. This is several years, possibly a couple of decades away.",
  "Wagons will cross the creek at a ford, unusable in high water, until there are enough people for a substantial bridge, targeted for 1830. The trail wears and the families share its upkeep, which in time becomes an informal road crew and, decades on, the real highway department. The valley's cut is one stretch of a longer improved trail that should connect two larger cities, so traffic grows once it's open. Not yet, but eventually: a railroad and a rail depot. Traffic on the trail, the ford and shared mending are built (step 31).",
  "The ford and upkeep: step 31. The bridge: about 1830. The highway department and the railroad: much later"),
 ("Access to the second block: an easement",
  "We may not use it yet but keep in mind that when the second block of land comes to be used we may need an easement to access it so getting a portion of or a full claim may come in handy.",
  "Selling or trading part or all of a claim, and rights of way across one, are built (step 30). One reason to have them: when the farmland next door opens, the way in may have to cross someone's lot, and owning a strip of it, or an easement over it, is how that's done.",
  "Land deals and rights of way: step 30. The second block: later"),
 ("The old cabin by the creek",
  "It may serve other purposes later, such as farmhands or a hired hand leasing it during later town expansion, but for now, not a single hired hand during early communal development.",
  "First the Hales' home, then Clark Beddows's winter quarters (step 23), then leased to later families while they build. The fourth family, the Ashbys, come in October 1826, too late to build before winter, so they lease it at a rent the Hales set: freely, a fair rent, a share of their first harvest, or a winter of near-forced labour and a third of that harvest, which they can't refuse and will resent (built in step 29). Travelers sleep there when it's empty. Every building keeps its history, so one day the cabin can be a landmark with a story behind it.",
  "Claims as property, 0.0.4"),
 ("Thomas Hale, and a park named for him in 1950",
  "Thomas Hale is 10. And he is observing. And learning lessons. The actions of the father will potentially have consequences on the son.",
  "From the Early-Game Expansion document (§17–19): what Thomas sees as a child may shape the man he becomes, and a Thomas Hale Park in 1950 would only exist because of things he actually did. Shaping the game now: each child's history is written down as things happen and never filled in afterwards (from step 20).",
  "The second generation"),
 ("Property lines that outlast their owners",
  "We'll need to figure some things out about access and potentially irrigation when we get to that point. But that's a ways off.",
  "Claims are recorded as shapes with histories, because lot lines and the first agreement's public way to the water are what later subdivisions, roads and rights of way will grow from (Early-Game Expansion §22: “property boundaries influence subdivisions”).",
  "Claims as property, 0.0.4"),
]
tiles=''.join(f'<article><h4>{esc(t)}</h4><p class="quote">“{esc(q)}”</p><p>{esc(now)}</p><p class="meta-line">{esc(when)}</p></article>' for t,q,now,when in THREADS)
SEC=f'''<section id="thinking-forward" class="section"><p class="eyebrow">Thinking forward</p><h2>Planning for what comes much later.</h2><p>The game is built a step at a time, but the owner keeps thinking decades ahead: roads that become highways, farmland that may become suburbs, a boy who may become a town's leader. None of it is built yet, and the game doesn't commit to any of it. It does change what gets built now: records are kept from the start, and choices are left open, so that later eras have something real to grow from. Each thread below gives the owner's own words, what that thinking means for the game today, and when it's due. The <a href="decisions.html">decision tree</a> has each one marked as later. The thinking behind all of it is set out in the owner's study <a href="design/thinking-forward.html">Thinking Forward: Transportation &amp; Historical Geography</a>: “We're not thinking about 1830. We're thinking about what an 1830 landscape may look like in 1880, 1930 … 2030.”</p><div class="tiles forward">{tiles}</div></section>'''
p=f'{ROOT}/roadmap.html'; s=open(p).read()
s=re.sub(r'<section id="thinking-forward".*?</section>', '', s, flags=re.S)
i=s.index('</main>')
s=s[:i]+SEC+s[i:]
open(p,'w').write(s)
# home page tile
p=f'{ROOT}/index.html'; s=open(p).read()
tile='<a class="find-tile" href="roadmap.html#thinking-forward"><strong>Thinking forward</strong><span>Long-range thinking that shapes what\'s built now: roads, farmland, the old cabin, Thomas.</span></a>'
if 'roadmap.html#thinking-forward' not in s:
    s=s.replace('<a class="find-tile" href="design.html">', tile+'<a class="find-tile" href="design.html">',1)
open(p,'w').write(s)
# styles for quotes in tiles (once)
p=f'{ROOT}/style.css'; s=open(p).read()
if '.tiles.forward' not in s:
    s+='\n.tiles.forward .quote{font-style:italic;color:#4d5a48}\n.tiles.forward .meta-line{font-size:.8rem;letter-spacing:.06em;text-transform:uppercase;color:#8a5a2b;margin-top:.5rem}\n'
    open(p,'w').write(s)
print('ok')
