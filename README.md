# Settlement (the new game)

A persistent settlement evolution simulator. It begins with one household and a single house beside a creek,
and grows (or doesn't) from there: homestead, settlement, village, town, region.

- `game/` — the Godot 4.7 project (version 0.0.1 in progress). See `game/README.md` to run it.
- `game/docs/design-notes.md` — running log of design decisions.
- `website/` — the design journal (static site: vision, systems, architecture, roadmap).

## Status
0.0.1 checklist complete: valley, creek, trees, rocks, the original homestead, the Hale household simulated as
individuals (needs, health, work, skills, life histories), household priorities, day/night, save/load, and
placement/construction (garden plot, woodshed; timber from real trees).
0.0.2 in progress: the garden and the farming year (crops, sowing windows, frost, harvest), food spoilage by kind.

## Run
Open `game/project.godot` in Godot 4.7 and press ⌘B / F5.
Tests: `godot --headless --path game -s res://tests/run_tests.gd`
