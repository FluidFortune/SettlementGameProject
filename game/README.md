# Settlement (the new game)

Godot 4.7 project. Target: version 0.0.1 — one house, one household, one creek, persistent.

## Open it
Godot Project Manager → Import → choose this folder's `project.godot` → Import & Edit. Press F5 (or ▶) to run.

## Controls
Mouse (MX Master 3S): scroll wheel zooms · thumb wheel rotates · right-drag orbits · press-and-drag the scroll wheel to pan
Keyboard: WASD / arrows move · Q/E rotate · R/F tilt · Space pause · 1 slow · 2 normal · 3 fast · 4 fastest

## Playing 0.0.1
The Hale family (Abel 29, Martha 25, Thomas 8, Ruth 5) starts at the homestead on 1 April 1824 with a little water, food and firewood.

**People.** Each person has their own water, food and health. If the household runs out of water, people go thirsty, fall ill
and can die within a few days; hunger takes weeks; a cold night without firewood hurts in the colder seasons.
The young (under 8) and old (60+) are hit harder. With supplies back, the living recover. The dead are buried behind the house.

**Daily life.** Up at 06:00, meals at 07, 12 and 18, work until 20:00, asleep at 21:00 (they go indoors).
Children play near the house. Click anyone (in the world or in the Household list) to see their card:
what they're doing, health, water, food, skills and life history. "Follow" makes the camera follow them.

**Household priorities.** Standing orders such as "keep 2 days of water", "keep 7 days of food", "keep 7 days of firewood".
The family plans routine trips itself to stay at those levels (in autumn it stocks firewood for winter). Use − / + to change
how much to keep on hand, or untick a resource to handle it yourself. With the defaults the family survives a year unattended.

**Work.** The Work buttons ask for extra trips on top of the routine. Whoever is free, able and best at it goes and does it —
Thomas usually fetches water, Abel chops wood, Martha forages. Work takes real game time and the goods arrive when
they come back. At night, jobs wait for morning. Each person has daily work hours by age; skills improve with practice.

Speeds (game day takes): 1 slow = 2 minutes · 2 normal = 24 seconds · 3 fast = 6 seconds · 4 fastest = about 1 second. Starts on normal.

## Saving
Autosaves every dawn and when you close the game window. Save / Load / New world buttons are at the bottom of the panel.
When run from the Godot editor, the save is `saves/settlement_save.json` in this folder (plain JSON you can read).

## Tuning
All numbers (schedule, consumption, needs and health, labor by age, storage, work, skills, default priorities) live in `data/rules/survival.json`.
The family lives in `data/world/household_000001.json`. Change them and re-run — no code changes needed.

## Tests
`godot --headless --path . -s res://tests/run_tests.gd` (72 checks: calendar, household, consumption, work, health and death, old-save upgrade, priorities incl. a full unattended year, save/load).

## Layout
- `scenes/` — Godot scenes (main.tscn builds the world from code)
- `scripts/world/` — world construction, and how people appear (person_view.gd)
- `scripts/camera/` — camera rig
- `scripts/persistence/` — loading/saving world records
- `scripts/simulation/` — clock, household, simulation core (needs, actions, save/load)
- `scripts/ui/` — on-screen panel
- `data/world/` — world records (JSON): the homestead and the Hale household
- `data/rules/` — simulation rules and numbers
- `assets/`, `saves/`, `tests/`, `tools/`, `docs/`

## Principle
World state lives in data records, not in scenes. Godot presents the records.

## 0.0.1 checklist
- [x] Godot project
- [x] Terrain (flat placeholder)
- [x] Creek
- [x] Trees and rocks
- [x] House (from data record)
- [x] Camera
- [ ] Placement
- [x] Resources
- [x] Household
- [x] Clock
- [x] Collection and consumption
- [x] UI
- [x] Save / load
