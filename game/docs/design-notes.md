# Design notes — decisions so far

Running log of design decisions for Settlement ("the new game"). Newest at the bottom.

## 2026-11-28

- **Working name:** Settlement. Project folder: `/Volumes/Aries/Settlement` (`game/` = Godot project, `website/` = design journal).
- **Starting family:** the Hales (Abel, Martha, Thomas, Ruth), 1 April 1824. "Hale" is fine for prototyping.
- **Speeds:** pause, slow (1 day = 2 min), normal (24 s), fast (6 s), fastest (~1 s). Keep a slow option for people who want it.
- **People, not puppets:** you can see and query the family, but you don't directly control them (not The Sims). The player acts at household level now and at settlement level later.
- **Decisions affect people, but lightly at this stage.** The hard consequences are basic survival: without water or food, people sicken and can die.
- **Manual labor is a starting-phase mechanic.** Clicking to fetch water and chop wood is fine for 0.0.x, but it may already be too labor-intensive. As the settlement grows, the player's role should move up: household priorities first, then specialization and institutions, and eventually little or no hand-managed gathering. Revisit the labor amount later.
- **People are simulated individually (0.0.1).** Each person has water, food and health; deprivation leads to sickness and death (thirst in days, hunger in weeks, cold nights in cold seasons; young and old more vulnerable). Mild effects otherwise: thirsty/hungry/sick people work slower; sick people rest.
- **Work is done by people over time,** not instantly. The player asks for work; the household decides who does it (free, able, most skilled). Work only happens in daytime. Skills grow with practice.
- **Save format v2.** Older saves are upgraded automatically.
- **Household priorities.** The player sets standing orders (keep N days of water/food/firewood); the household plans routine work itself. Manual work buttons remain for extra trips. Defaults: water 2 days, food 7, firewood 7 (planned at the winter rate during autumn). This is step 2 of moving the player's role up from chores.
- **Observation: survival alone is light work.** With priorities on, the Hales spend about 2–3 h/day on water, food and firewood (5 h in winter) out of 23 h available. The feeling of "too much labor" came from clicking every trip, not from the simulation. Real 1820s homestead days were full; the gap gets filled by farming, building, repairs, crafts and so on, which arrive with later versions. Skill growth (0.005/h) may be fast: Abel maxed woodcutting within a year. Revisit.
- **Placement and construction (completes the 0.0.1 checklist).** The player chooses where a structure goes; the household builds it with routine labor after survival work. Timber comes from real trees, which become stumps permanently (felled trees are saved). Every structure is a building record with a history (staked out, timber gathered, built by whom); builders' life histories note it too. First structures: garden plot (groundwork for 0.0.2 farming) and woodshed (firewood storage 400 → 2,000 kg).
- **Placement rules:** not in the creek, not on standing trees or rocks, 1.5 m clear of other buildings, within 70 m of the house.
