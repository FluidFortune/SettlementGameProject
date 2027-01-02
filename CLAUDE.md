# Working rules for Claude on this project

## Scope (set by the owner, 2026-11-28)
- Work ONLY in this repository (FluidFortune/SettlementGameProject) and, on the owner's computer,
  in the `Settlement` folder on the Aries drive (`/Volumes/Aries/Settlement`).
- Also permitted (owner, 2026-11-28): FluidFortune/projectsettlement — the public website
  (settlementproject.fluidfortune.com) — for updating its pages only.
- Do not touch any other repository, or any other folder on Aries, unless the owner names that specific
  repository or folder. If this project later gains additional repositories, the owner will say so.

## The website is the clean record
- The site shows the plan (concept pages, concept art) and what was actually built (buildlog.html, with real
  screenshots). After each build: add a step to the build log (planned / built / measured, with screenshots from
  the game), add the step's field notes to fieldnotes.html (which checks cover it, what they show, what playing
  caught that the tests missed), update the roadmap status on index.html, and keep concept art labelled as concept art.
- Site layout (split 29 Nov; pages shortened 1 Dec): index.html (home: status, latest build, find-your-way), vision.html,
  systems.html, technical.html, roadmap.html (where the build stands) with roadmap-next.html (next features, design
  principles) and roadmap-forward.html (thinking forward), decisions.html (the index of the decision tree, with the
  open questions) and decisions/<group>.html (one page per group: add every new decision to its group in
  sitegen/decisions.py, with who raised it, why, and what it led to; mark open and later ones), buildlog.html (index of
  steps, newest first, one-line summary each, and the "Latest build" card) with buildlog-earlier.html (steps 1 to 30),
  log/step-NN.html (one page per step: the
  entry plus its field notes, with previous/next links), fieldnotes.html (overview and table linking to each step's
  notes) with fieldnotes-earlier.html (steps 1 to 30; both split 24 Dec by sitegen/split_logs.py). A new build adds a step page, updates the index cards and latest card on buildlog.html and index.html, the
  previous step's "next" link and every step page's "of NN", the field-notes table, the count of checks on buildlog.html
  and fieldnotes.html, the decisions and the roadmap.
- No page longer than about eight tablet screens (owner, 1 Dec: "pages are too long"). sitegen/paginate.py cuts each
  long part of a design document into a contents page (which keeps the "Where the game stands" box) and chapter pages,
  and points every link at the page that now holds its anchor; old addresses are sent on by the map each contents page
  carries (script.js). sitegen/check_site.py fails on any page over nine screens at 600 px. A page of the decision
  tree or of a plan that grows past it is split in its generator (step 62: the sites got a decisions page of their
  own, and section 5 of the plan for 1828 went to its first page; step 63: so did the meadows, and the plan went to
  three pages).
- Design docs (29 Nov): design.html (index of design documents plus the "Where each idea stands" tracker),
  design/handoff.html + design/handoff-1..6.html (the owner and Peter's design handoff, one page per part, each ending
  with "Where the game stands"), design/first-agreement.html (Peter's response to the first agreement), design/early-game.html +
  design/early-game-1..5.html (the owner and Peter's Early-Game Expansion document; sitegen/early_game.py builds it
  straight from the PDF, tables and diagrams rebuilt as HTML), design/thinking-forward*.html (the owner's
  transportation study; thinking_forward.py with tf_early_routes.py and tf_new_sections.py), design/water*.html (its
  companion volume on water; water.py), design/thomas-hale*.html, design/plan-1828.html + plan-1828-2.html + plan-1828-3.html (Claude's
  plan for 1828, put with the design documents at the owner's request, 24 Dec; plan_1828.py builds it from
  game/docs/plan-1828-the-country.md, so change the plan there and run it again), design/plan-the-director.html +
  plan-the-director-2.html (Claude's plan for memory, paths, the director and the link to a language model, put with
  the design documents at the owner's word, 24 Dec; plan_director.py builds it from game/docs/plan-the-director.md),
  and design-tracker.html + design-tracker-2.html (the idea
  tracker, on two pages since step 61, the ideas in their order, half on each; design_extra.py; each page is about
  five screens). The generators are in
  sitegen/ in this repo; the PDFs they read are not. Run order:
  the generators, then paginate.py, then footer.py, then check_site.py. Don't call the handoff "Volume II" (that's
  Peter's label; the original site was Volume I). Images by others stay in, credited with a source link (owner's call).
  After a build, update the tracker and the relevant "Where the game stands" boxes.
- Design documents guide the build; they don't dictate it. Each idea is accepted, modified or set aside depending on
  what works for the flow of the game (owner, 29 Nov). Record each call in decisions.html and the tracker, with why.
- Every page's footer credits the maker: "A FluidFortune Game Labs project", linking to https://fluidfortune.com
  (owner, 29 Nov). sitegen/footer.py adds it; run it after any generator that rewrites pages.
- Check the site before publishing: every page at desktop and tablet-portrait widths (534, 600, 800 px; the owner reads
  it on an 8.7-inch tablet in portrait): no sideways scrolling, pagers and footers laid out, balanced HTML tags
  (an unclosed tag leaks into everything after it), no broken images or links. sitegen/check_site.py does all of it.
- Screenshots: render them from a real playthrough (Xvfb + OpenGL), or capture the owner's own game with their
  permission. Never present staged or edited images as gameplay.
- The live site repo is the source of truth; `website/` in this repo is a mirror — keep it in sync.
- Write project files directly into the Aries folder with the device shell, not through the
  filesystem MCP server (it is being moved).

## The project
- Godot 4.7, GL Compatibility renderer. Godot project lives in `game/`; design journal site in `website/`.
- World state lives in data records (`game/data/`), not in scenes. Rules and numbers live in
  `game/data/rules/survival.json`; tune there before changing code.
- The simulation core (`game/scripts/simulation/`) knows nothing about meshes or UI.
- Tests: `godot --headless --path game -s res://tests/run_tests.gd` — run before every commit; all must pass.
- After a change to the simulation, also a long unattended run: `godot --headless --path game -s res://tools/soak.gd --
  from=<a saved game> years=1 seed=3 roundtrip` (and `profile` to see where the time goes). It must end "no problems".
  A saved game to start from can be made by the tool (`soak.gd -- way=valley_1826 years=0.7 seed=3 save=<name>`); saves
  are not in the repository, and the workspace does not keep them (the save the earlier steps' fingerprints came from,
  `pasture_1827.json`, was lost with a workspace on 31 Dec). To show that a change leaves the valley playing as it did,
  run the same command at the commit before it (`git worktree add /tmp/before <commit>`, `--import` there once, then
  `... label=before`) and at the commit after (`... against=before`): it says which parts of the two ends differ.
  The other tools that start from a saved game (`link_check.gd`; `playthrough_shots.gd -- sofar`, `director`, `barn`)
  take `from=<name>.json`; the title's run makes a game of its own when none is named.
- The scene and the side panel are brought up to date once a frame, not once a simulated hour (step 43). Keep it so:
  connect a view to `changed` through a flag, never straight to a redraw.
- Before each build, check `game/docs/roadmap.md` (the original roadmap with status and known gaps) and the
  "Considering" section of `game/docs/design-notes.md`, so nothing important is missed; update both after.
  The owner thinks about design ahead of the roadmap — double-check and add, don't follow it blindly.
- Record design decisions in `game/docs/design-notes.md`; keep `game/README.md` current.
- Positions in records are region coordinates (metres); every record carries its zone id.
- The director (owner, 24 Dec; plan in `game/docs/plan-the-director.md`): what comes forward next is decided by rules in
  the simulation. A language model is only ever an experimental link, off by default and outside the simulation core
  (Ollama on the same machine, the model the owner's choice): it picks among options the rules already allow, its pick
  is written into the save like a player's answer, and with no answer the rules pick. A saved game replays from the
  save, never from the model. Openings are in `scripts/simulation/openings.gd` (nothing in one happens unless the
  simulation has rules for it); the link is `scripts/link/director_link.gd`. After a change to the link:
  `python3 game/tools/ollama_stand_in.py --port 18434 &`, then `godot --headless --path game -s res://tools/link_check.gd`
  must end "0 failed". A stand-in is not a model: say so wherever its output is shown.
- The title screen (owner, 24 Dec, of the first one, a card of buttons: "the games we have for the GameLab have better
  intro screens ... There has to be something like that for Settlement") is `scripts/ui/title_screen.gd`: the whole
  screen over the valley, the name, a list with what each line holds, the record along the bottom, as the other Game
  Labs titles are made (fluidfortune.com/game-labs.html), in Settlement's own hand. It is a view only: the game waits
  behind it, and it lists nothing that can't be played (`WAYS`). After a change to it:
  `godot --headless --path game -s res://tools/playthrough_shots.gd -- title dry` must end "0 failed"; look at the
  pictures too (`-- title` under xvfb) before showing the owner. He judges it by eye: show him before publishing.
  On the New game page what a way is stands in a well beside the list (step 59: under it there was no room once
  there were five); a new way's words must fit there, and the check says if they don't.
- Ways to play (owner, 24 Dec: "I'm considering scenarios. These were fun things in the earlier SimCity games"):
  `data/rules/scenarios.json`, read by `scripts/simulation/scenarios.gd`. A way is where and when a game starts, what
  happens, a goal with a date, and a measure. Nothing happens in one that the simulation has no rules for: it changes
  numbers the simulation already uses and names a morning the household is looked at. The family comes through by
  itself (step 45), so a goal asks for what is the player's to decide; before listing a way, show by unattended runs
  that the family alone does not meet it and a player doing one plain thing does
  (`soak.gd -- way=<id> [play=...] roundtrip`, "no problems" both times). A way that is no test is not listed.
  A way may start in a valley already lived in (step 59): a record, made by playing the game forward
  (`soak.gd -- years=3 seed=3 play=settle until=1826-10-01 record=valley_1826`) and kept in `game/data/scenarios/`.
  It is world data made by a command, not a save; make it twice and compare before committing a new one. (Made
  again on 1 Jan, owner: "I think we have to remake": it carries what the valley's three years found of the country,
  two rumours, and nothing of the rule for sickness, which is each game's own; the writer leaves that out.) Among
  neighbours "the family alone" means nobody answers the door (`ways=none`). The neighbours feed themselves as the
  Hales do, so a goal about them is a test only where the way takes away what every household lives on and leaves
  the player something to give (the hungry winter: the Hales' pigs). `playthrough_shots.gd -- hungry` is its
  pictures' run.
- Sickness that passes from person to person (owner, 24 Dec: "a rule for sickness should be written", and "We should
  probably make sickness a rule that can be turned on and off"): `data/rules/sickness.json`, read by
  `scripts/simulation/sickness.gd`. The switch is in the Game section and saved with the game. **Off, the game must
  play exactly as it did before there was a rule**: after a change to it, a run with it off must end at the
  fingerprint it had (`soak.gd` leaves the rule's own record out of the fingerprint when it is off; the three ways with
  a goal start with it off, and so does any game saved before step 60). It never draws on the simulation's run of
  chances: who has had a sickness before they came goes by the world's seed, what happens by the game's luck, a number
  in the save (the world's seed in a tool's game, where nothing is abroad before October 1830; a game a person starts
  is given its own in `hud.gd`). To see it at work: `soak.gd -- way=valley_1826 years=2 seed=1 roundtrip sick=luck:9`
  ("no problems"; two outbreaks), and `playthrough_shots.gd -- sickness luck=97` for the pictures. A new sickness is
  a new entry in the rules file; nothing comes into the valley except with people who stop, while it is abroad.
- The country round the valley (owner, 24 Dec: "Yes make up the hills. However using real terrain should be a future
  feature"; plan in `game/docs/plan-1828-the-country.md`): `data/world/region.json` has nine zones (the valley, and
  eight of land round it) and a `country` entry (the land's shape, the woods, and a sketch beyond the nine squares:
  creek, watershed, river, road, places); `scripts/simulation/country.gd` reads it; `terrain.gd` carries the ground
  on beyond the zone's edge. **Inside the zone the ground must stay what it was to the last digit**, and the valley
  must play exactly as before until something out there is used: after a change to the land's shape or the region
  record, `test_country` must pass and the required soak must end at the fingerprint it had. Nothing is worked out
  hour by hour beyond the valley, and nothing of the country is in a save. It is drawn by
  `scripts/world/country_view.gd` (coarse squares, fine ones round the valley and along the creek, land to the haze
  beyond the nine) and mapped by `scripts/ui/country_map.gd` (Land section); after a change to either or to the
  view's bounds: `godot --headless --path game -s res://tools/playthrough_shots.gd -- country dry` must end
  "0 failed", and look at the pictures (`-- country` under xvfb, screen 1280x960). The frame time on the owner's
  MacBook Air is his to measure (Game section, "Measure the drawing"): numbers from the workspace's software
  drawing are no guide to it; say so wherever they are shown. The river and the county have no names
  yet, and Haldane and Carrow are placeholders: all the owner's to give; do not invent any. (The creek: the valley's
  own record in `region.json` has been named "Hale's Creek" since November and nothing shows it; whether that is the
  creek's name is his to say.)
- The sites in the country (owner, 31 Dec: "Yes." to the plan's next step; plan sections 4 and 5): `region.json`,
  `country.sites` and `country.finding`, read by `scripts/simulation/finding.gd`; what the valley knows of them is
  `sim.country_known` (in the save). Heard of, seen, measured; found by the way, by report, on purpose. **Finding by the
  way and by report must never draw on the simulation's own run of chances, and must change nothing but what is known
  and what is written of it** (the journal, the notices, a line in the life of one of the household): its chances go by
  the world's seed and the day. After a change to it, `test_finding` must pass, `playthrough_shots.gd -- sites dry`
  must end "0 failed", and a run with `finding=off` must differ from the same run at the commit before in
  `country_known` only (see the soak line above). Nothing is found for the player: the list never says how much is
  left, and the map shows nothing that no one has seen or heard of. A site is true to the ground it sits on (the
  checks hold each to it): change the land's shape and the sites' checks say what moved. The beaver meadow is not
  among the sites (owner, 24 Dec: "Beavers...wait a little longer."): do not add it until he says.
- The meadows below (owner, 24 Dec: "The meadows below should be a community decision unless the Hales turn out to be
  authoritarian."; 1 Jan: "yeah add the meadows"): `data/rules/town.json`, `meadows`, read by
  `scripts/simulation/meadows.gd`; what is settled and each year's account is `sim.meadows` (in the save). The valley
  is asked only once somebody has stood in them (nothing is found for the player), there are two other families, and
  it has reason to want hay ground. The families settle it, each household one voice, its reason kept and shown;
  where `Traits.rule()` says the household has the say, its word is how it is. In common, in shares, or first to
  stake. **Nothing is worked hour by hour out there**: the meadows keep one account a year. **With `meadows=off` the
  game must play as it did before there were any**: after a change to it, `test_meadows` must pass,
  `playthrough_shots.gd -- meadows dry` must end "0 failed", and a run with `meadows=off` must end as the same run
  did at the commit before (see the soak line above). Its pictures: `-- meadows` (the valley of 1826 played
  open-handedly; there the families hold them in common whatever the household says) and
  `-- meadows hard answer=stake stake=2 prefix=meadows_hard` (a game from 1824 in which the household gives the
  hard answer wherever a request has one, and so settles it alone). The numbers are mine and the owner's to change, in the rules file: friendly (15) to go with
  the household, a piece of 4 acres and a day to mark, the families' two days' grace, what it costs in regard.
  Clark Beddows's offer for the herd is not built: its terms are the owner's.
- The engine stays Godot for now (owner, 24 Dec: "I think I want to stay in GoDot for now"). Unreal is tried only for
  the look of the Los Angeles scenario, on his MacBook Pro; nothing of Settlement is ported.
- Never commit save files (`game/saves/*.json`) or the editor cache (`game/.godot/`).
- The owner plays on a MacBook Air (lid closed) with a Logitech MX Master 3S — no trackpad.
