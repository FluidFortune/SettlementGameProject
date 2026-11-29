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
- Site layout (split 29 Nov): index.html (home: status, latest build, find-your-way), vision.html, systems.html,
  technical.html, roadmap.html, decisions.html (the decision tree: add every new decision, with who raised it, why, and
  what it led to; mark open and later ones), buildlog.html (index of steps, newest first, one-line summary each, and the
  "Latest build" card), log/step-NN.html (one page per step: the entry plus its field notes, with previous/next links),
  fieldnotes.html (overview and table linking to each step's notes). A new build adds a step page, updates the index
  cards and latest card on buildlog.html and index.html, the previous step's "next" link, the field-notes table,
  decisions.html and roadmap.html.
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
- Before each build, check `game/docs/roadmap.md` (the original roadmap with status and known gaps) and the
  "Considering" section of `game/docs/design-notes.md`, so nothing important is missed; update both after.
  The owner thinks about design ahead of the roadmap — double-check and add, don't follow it blindly.
- Record design decisions in `game/docs/design-notes.md`; keep `game/README.md` current.
- Positions in records are region coordinates (metres); every record carries its zone id.
- Never commit save files (`game/saves/*.json`) or the editor cache (`game/.godot/`).
- The owner plays on a MacBook Air (lid closed) with a Logitech MX Master 3S — no trackpad.
