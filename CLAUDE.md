# Working rules for Claude on this project

## Scope (set by the owner, 2026-11-28)
- Work ONLY in this repository (FluidFortune/SettlementGameProject) and, on the owner's computer,
  in the `Settlement` folder on the Aries drive (`/Volumes/Aries/Settlement`).
- Do not touch any other repository — including FluidFortune/projectsettlement (the public concept
  website) — or any other folder on Aries, unless the owner names that specific repository or folder.
  If this project later gains additional repositories, the owner will say so.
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
