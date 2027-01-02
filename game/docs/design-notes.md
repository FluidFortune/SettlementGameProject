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
- **0.0.2: the farming year.** Gardens have four beds; the player plans each bed's crop, the household sows/tends/harvests (Garden priority). Crops: potatoes, beans, corn, turnips, with sowing windows, growing times, frost (10 Oct kills tender crops; 1 Dec freezes everything), neglect and over-ripening losses. All in `data/rules/crops.json`.
- **Food spoils, by kind.** Fresh forage ~4%/day; garden crops 0.05–0.4%/day. Food is held in lots by kind; people eat what spoils fastest first. Without this, a garden would be pointless (just forage a summer pile).
- **Household habit: save stores for winter.** Outside winter, the food priority counts only fresh food, so the family keeps foraging and leaves garden stores alone. Without that, harvests were eaten in autumn and gardens barely helped.
- **Winter foraging is poor** (1.5 kg per 4 h trip, before skill). Balance result over a year with default priorities: winter work ≈ 10.4 h/day with no garden, 7.1 h with one, 5.4 h with two; everyone survives in all three, so gardens are relief rather than a hard requirement. Food storage cap (300 kg) and the absence of a root cellar are the next pressure points.
- **Root cellar.** 3 × 4 m, 50 h + 6 logs. Food storage 300 → 900 kg; up to 600 kg of garden produce kept at 0.3× spoilage, and root crops (potatoes, turnips) kept in the house spoil 3× faster in winter (freezing). Year balance (winter work h/day): no garden 10.4; one garden 7.2 → 6.8 with cellar; two gardens 5.7 → 4.7 with cellar. Winter spoilage with two gardens 23 → 9 kg. The cellar is a modest gain on its own; its real value is room for bigger harvests. Worth revisiting once fields arrive.
- **Deferred: touch controls** (tablet play): touch camera gestures, tap-to-place build mode with on-screen rotate/place/cancel, bigger targets, no hover-only info. Owner chose to continue with the game first (2026-11-28).
- **Footpaths (first emergent infrastructure).** Ground wear on a 1 m grid along door→work routes; levels grass / trail (20) / footpath (60) / worn path (150), 2%/day regrowth. Habitual spots for water and firewood (nearest first, 85% of the time); foraging roams. Walking speed by surface (3.0 → 4.5 km/h, loaded), charged to the worker's daily labor. A route is named when 80% of it is footpath; recorded in the journal and the homestead history. Over a year: creek path by early May, garden path in August, woodlot path in December.
- **Honest scale note:** at homestead distances walking is ~2 min/day and paths save ~20 s/day. The value now is the land recording how people live; the speed effect is built for longer routes (fields, neighbours, a mill), where it will matter. Paths are the natural start for "dirt road" later.
- **Weather (temperate climate).** Daily weather from `data/rules/weather.json`: monthly mean temperatures with a persistent day-to-day wander; wet days in spells (about a third of days); heavy falls; snow below 0.5°C that lies, settles (8%/day) and melts. Effects: firewood use follows temperature (4 kg/day + 1 kg per °C below 15°C), bad weather slows outdoor work (heavy rain 0.6×, heavy snow 0.55×), cold nights without fire hurt in proportion to how cold it is, rain fills the rain barrel. Own saved random stream, so the main game's randomness is unaffected. Year balance across three weather seeds: winter work ~12 h/day with no garden, ~8 h/day with garden + cellar; all survive.
- **Water you can see:** the household's water barrel by the door shows the water store; the rain barrel (attached to the house, one per house) catches roof rain: 38 m² × mm × 0.8.
- **Screenshots for checking:** the game can be rendered off-screen (Xvfb + OpenGL) to check visuals, which caught the panel running off the screen and paths showing green on snow.

- **Units (owner prefers Fahrenheit).** Display toggle between US customary (°F, lb, gal, yd for distance, ft for building sizes, in for snow and rain) and metric; default US; remembered in `user://settings.cfg`. The simulation stays metric; text it writes carries quantities as tokens (`[[kg:60]]`) rendered at display time, so old journal entries follow the toggle.
- **Rain water offsets creek trips (owner's question).** Rain caught by the barrel goes into the same water store, and the water priority only sends someone to the creek when the store is low. Measured over three weather years: creek trips 156/yr → 19–34/yr with a rain barrel (78–88% fewer); the barrel catches ~7,500–8,500 L a year. Snow isn't caught, so winter still means the creek. This is strong; historically roof water was mostly for washing. If it feels too easy, split water into drinking and washing water (rain for washing; creek, spring or well for drinking) — which also sets up water quality and the privy question.

- **Real terrain (2026-11-28).** The valley from a shared terrain model (`scripts/simulation/terrain.gd`, parameters in the zone's `terrain` entry): channel, banks 1.3 m above the bed, floodplain rising 3 cm/m, a 2 m terrace step ~34 m out, hillsides, smooth noise away from the water; the bed falls 1 cm/m downstream. Buildings take their foundation height from the ground; placement refuses ground that falls more than 1 m across a footprint. The homestead's floor is 0.55 m above the banks (flood risk "moderate").
- **A living creek.** Daily flow = monthly baseflow + quick runoff from a 32 km² catchment (rain, plus snowmelt doubled for the hills upstream; wetter/frozen ground runs off more); stage from flow (width 3.5 m, exponent 0.6). Freezes after 4 days below −6 °C; thaws after 2 above 1.5 °C (fetching water through ice at 0.7×). Rare great storms (2.5% of wet days, ~65 mm) added to the weather. Balance over ten weather years: over the banks in 8 years (mostly March–April), at the homestead floor in 2 — roughly a one-in-five-year flood for the house.
- **Floods do damage once per event** (house: 35% of food outside the cellar and morale; woodshed: 30% of firewood; cellar: half its food; garden: crop condition −0.45), recorded in building histories; the valley keeps a flood history.
- **People respond to floods (owner's catch: the family was eating lunch standing in floodwater).** Water in the house → the family goes to the nearest high ground and camps there until it drops; work at flooded sites waits; with the creek over its banks they stay indoors; in storms, people not working shelter indoors.
- **Stone (0.0.1 checklist item).** Field rocks hold stone in proportion to their size; adults quarry ~150 kg per 4 h trip; rocks shrink and disappear (saved by zone); a stone heap by the house; construction takes stone from the heap first, then quarries the rest. Root cellar needs 600 kg.

- **Livestock (owner: "We have no meat. These people are fucking vegans." — backed up with the schoolmaster's famous line
  from Pink Floyd's "Another Brick in the Wall, Part 2").** A fair catch: an 1820s farm family brought animals. Pulled forward
  from 0.0.5 to before neighbours. A cow (milk → cheese; hay all winter), a sow and two barrows (forage in the woods,
  farrow in spring, butchered when the cold comes, salted down), six hens and a rooster (eggs; foxes without a coop), and
  hunting as a chancy extra. Animals are records in the household (`animals`), rules in `data/rules/animals.json`.
- **Why these numbers.** Milk 4 kg/day food-equivalent in season (a family cow, not a dairy cow); hay 12 kg/day housed
  (~2 t for a winter, historically 1.5–3 t); pigs gain ~0.35 kg/day foraging, 0.2 kg/day kept in, capped (sow 170 kg,
  others 150 kg); carcass 60% of live weight; salt 1 kg per 10 kg of pork. These make haying a real summer job and pork the
  backbone of winter food — which is what they were.
- **Butchering is paced** (one pig a day, only with room to store the meat). The first version butchered all seven pigs in
  four days and threw ~170 kg of pork away for lack of room, and the water ran out while everyone butchered — found in the
  playthrough journal, not the tests.
- **Fresh meat keeps while it's freezing** (spoilage ×0.1 below 0 °C): the old way to keep a winter pig without salt.
- **Salt runs out by design** (25 kg cures 250 kg). Salt is the classic thing a homestead can't make — a ready-made reason
  for exchange when neighbours arrive.
- **Not yet:** oxen or a horse (draft and transport), breeding the cow (calving, a bull from a neighbour), fencing and
  pasture as land, manure to the garden, animal disease. Animals don't walk the paths yet.

## 2026-11-29

- **Breeding needs a male (owner: "how is Rose having more litters without a male pig?").** Rose arrived in pig (bred
  around Christmas 1823), so the first litter stands. After that a sow is bred on 27 December only if there's a boar.
  The owner chose to start with **a boar and no bull**: Duke (born June 1823) came with the wagon. Males kept for meat
  are castrated at six weeks; mark one Breed before then to raise him as a boar. Older saves get Duke, and Rose is
  in pig if he'd already have served her.
- **Cows go dry without a bull.** Milk holds for ~200 days after calving, tapers, and stops at ~330. Bessie calved
  20 March 1824, so she's dry by mid-February 1825. A bull, calving, heifer calves to raise as the next milk cow, and
  oxen are for when neighbours arrive (sharing a bull is a classic early co-op).
- **Animal aging (owner's worry: what if Bessie gets too old to breed?).** Not modelled yet; animals don't age out or
  die of old age. A cow calved yearly to ~10–12 and could live to 15+, so Bessie (b. 1819) has ~6–8 breeding years.
  Add aging, declining fertility and death together with calving, so the herd can renew itself.
- **The log cabin (step 4 of the pre-neighbours list).** 60 logs, 1,200 kg of stone, 420 h, in six stages. The
  "raising the upper walls" stage needs two people (one alone gets half credit): historically the upper courses
  needed several hands with skids and ropes, which is why cabin raisings were community events — the first thing
  neighbours will change. Finished cabins have room for six and a Move-in button: the household's barrel, stone heap,
  haystack and work spots follow; the old house stays, empty. Rebuilding above the flood line is now a real choice.
- **Measured:** with two adults and no animals, from 1 June: finished in 33 days (only 6 h of the raising done alone).
  The full playthrough (animals, haying, from 3 April) is in the build log.
- **Food first (owner: "establishing food supply seems more important … it'll be up to the person playing").** The
  cabin can be started any time; that's the player's call. But when hands are short the household now works in order:
  what you asked for and water/food/firewood → the animals → the season's farm work (sowing, weeding, harvest, haying,
  butchering) → building. Building gets the gaps. (Tested: with the old first-come order the potatoes also went in on
  1 May in our run, so this is a safeguard, not a fix for an observed bug.) Later: a way for the player to say
  "rush this" for one building.
- **Moonlight (owner: nights too dark, no moon phases).** Phase from the date (days since the 6 Jan 2000 new moon,
  modulo 29.53); moon rises ~50 min later a day (new with the sun, full at sunset); moonlight = lit share × height ×
  cloud; snow brightens moonlit nights; the base night is a little brighter than before. Shown in the panel at night.
  Farmers planted and butchered by the moon; that could matter later, but it's light only for now.
- **The panel folds by section** (owner: "this scroll on the right is getting pretty long"). Headings fold their
  sections, remembered in settings. When neighbours arrive the panel will need to be about one household at a time
  (pick a household), with settlement-wide sections separate.
- **Version numbers follow the original roadmap (owner: "wouldn't it be 0.0.2 by now?").** 0.0.1 and 0.0.2 are done, so
  the game is 0.0.2; it becomes 0.0.3 when neighbours arrive. Work done early from later milestones (paths, the garden,
  livestock) doesn't bump the number. The version lives in project.godot and the panel reads it.

## Principle: free will, consequences, and luck (owner, 29 Nov)

"The player is supposed to have free will. They should WANT to follow the logical path, but the game should allow the
less logical path and have potential consequences … It doesn't make it the wrong decision but it can definitely have an
impact. At the same time the level of impact should be somewhat random."

- **Allow, don't forbid.** The game refuses only what's physically impossible (building in the creek, a barrow siring
  piglets). Unwise choices are allowed: a cabin before the garden, a house on the floodplain, no coop.
- **Make the sensible path attractive, not mandatory.** Defaults and the household's own judgement lean sensible (food
  first), and the player can override them. Next: a "rush this" choice for a building that puts it ahead of farm work,
  so the player can make the less logical call on purpose.
- **Consequences come through the systems, not penalties.** A late-sown garden meets the first frost; a floodplain
  house meets a flood; no coop meets a fox. Nothing is scripted as punishment.
- **Luck sets the size.** The same choice can turn out mildly or badly: the weather, the fox, a flood's height. That's
  already how floods, frost, foxes and hunting work. Keep the odds honest and visible (flood risk on placement; the
  card says "no coop: foxes may take a hen"), so a bad outcome reads as a gamble that didn't pay, not as unfair.
- **Record it.** Histories and the journal show what was chosen and what came of it.

## Land claims (29 Nov)

- **Informal claims first, deeds later.** The design site has "property boundaries" at the second-home stage and formal
  "property ownership" at the town stage, with property disputes as one road to governance. So: a claim is what a family
  stepped out and marked on the ground; recording it (a land office, a surveyor, a deed) comes with government.
- **Scale.** 1820s farms were 40–160 acres; our valley (one 256 m zone) is ~16 acres. A claim is a home lot of up to
  6 acres (the Hales start with ~4.5), leaving room for one or two more families (superseded the same day: see "The
  bigger valley" — now up to 40 acres in a 146-acre zone); fields and woodlots beyond it come
  with the regional map. Settings in `data/rules/land.json`.
- **A rectangle, like a footprint** (centre, width, depth, rotation) in region coordinates with its zone. Rectangles are
  easy to mark, test and overlap-check; irregular metes-and-bounds lines can come later.
- **Marking the bounds** is real work: four sides, ~1.5 h per 100 m, corner stones from the heap or oak posts. Marked
  bounds will matter in disputes when neighbours arrive.
- **Free will:** building outside your claim is allowed with a warning. The build reach went from 70 m to 100 m from the
  house, because a claim fills most of a 70 m circle and the rule would have made the claim meaningless.
- **Found in playtesting renders:** the first version made marking one 8-hour job, which nobody could start once the day
  had begun, so it waited until the next morning. Now each side is its own job.
- **Water and land meet:** the Hales' default claim straddles the creek, so they hold both banks. For the shared-water
  step: what does that mean for a family downstream, or one with no frontage at all? Water rights start here.

## The bigger valley (29 Nov)

- **Owner: "make the zone bigger … we don't want to make it too big."** The zone was 256 m (16 acres) — less than one
  real farm. It's now 768 m square (~146 acres), with the original valley exactly in the middle (zone origin −256,−256;
  the original area 0..256 is recorded in region.json). Room for the Hales and three or four more families on small farms.
- **Nothing in the old valley moved.** The valley's shape is now measured from a fixed anchor (creek meander, bed slope),
  not the zone's corner; tested point by point. The original 180 trees and 45 rocks keep their numbers (saves refer to
  them); 1,400 trees and 240 rocks were added with their own random sequence. The new trees are drawn in bulk
  (MultiMesh: 2 draw calls instead of ~2,800 nodes) for the MacBook Air.
- **A bug caught on the way:** tree and rock scattering avoided the *current* house. After moving into the cabin, a
  restart would have scattered the original trees differently and put saved stumps on the wrong trees. Scattering now
  uses the original homestead's spot from the world data.
- **Claims scale up:** 1–40 acres (a small farm); new worlds start the Hales with ~30 acres. Existing claims keep their
  size (the owner's stays 4.5 acres until redrawn). Building reach stays 100 m from the house; fields come later.
- Camera pulls back further (up to ~460 m); haze thinned a little for the longer views.

## Water and waste (29 Nov)

- **One system with the creek in the middle**, as the notes said from the start. Sources: the family (one pit if there's
  a privy, otherwise scattered round the house), animals when kept in (at the barn, or by the house), the hens, a cow at
  pasture wading in, and a flooded privy. Share reaching the creek = exp(−distance to the water / seep length) (privy
  10 m, surface 18 m) × how much rain or thaw washes it in (frozen ground: little until the thaw). It flows downstream
  only, fades over ~250 m, and is diluted by the flow (concentration = load / (flow m³/s × 86.4)). Settings in
  `data/rules/water.json`.
- **Drinking water** is the barrel's mix of fetched water and clean rain. The flux: daily chance 0.05 × (concentration −
  0.03) × vulnerability; 4–9 days; 0.25 health an hour (children and the old 1.5×); keeps people from work.
- **Calibration, measured.** First version: 13 cases a year and two deaths with no privy. The illness chance was 10× too
  high and the flux took 12 health a day from a child for up to 9 days, which made it a death sentence. After fixing both,
  and making frozen ground hold waste until the thaw, over four weather years: no privy ~1.5 cases a year, privy 30 m back
  ~0.5, privy on the bank ~3.5, mostly late summer, no flux deaths. A sensible family that fetches upstream mostly avoids
  it; the cost of a creekside privy then lands downstream.
- **The household is sensible, the player is free:** when the usual spot is fouled they fetch upstream; when a well is
  clean they use it. A privy can go anywhere (the preview says how much seeps in).
- **Bugs caught in playtesting renders:** the panel's water report called the same function that moves the family's
  water spot, so *looking* changed the game (and the random sequence). Reports are now read-only. Also: "The Hale have
  moved" — families are now plural ("the Hales").
- **Strain:** at this scale, withdrawals are nothing next to the creek's flow (a family draws ~100 L a day; the creek
  carries ~30 million). The first strain is quality, and low flow concentrating it. Withdrawals matter at village scale and
  with irrigation.
- **For neighbours:** the panel already shows "the creek leaving your land": what the next family downstream gets.
- **Found while measuring (not caused by this step): a hard second winter without a woodshed.** Without a woodshed the
  woodpile holds 400 kg (about two weeks in a cold snap). With animals kept in and water through ice, a family with no
  woodshed and no garden can run out of firewood by February; in one test run all four died of cold in February 1826.
  With woodsheds and gardens they come through. Free will says a family can skip the woodshed — but the household's own
  planning should see the winter coming (stockpile, or warn). To decide with the owner.

## The Hales and the first neighbours: public ways to the creek (owner, 29 Nov)

- **The first enterprise isn't yet.** The owner's first idea for an economic enterprise was the Hales building more log
  cabins (to sell or rent). Not yet: the first neighbours should arrive first and stake their own claims along the creek.
- **Public ways to the creek** (the owner called it eminent domain; strictly that's a government taking private land
  for public use, so here: public ways, rights-of-way to the water, or common landings). As neighbours stake claims along
  the creek, the Hales set aside strips *between* the claims as public access to the water, so families who settle on
  higher ground, away from the creek, can still reach it. In effect the Hales are setting rules for how claims are made,
  before there is any government.
- **Why the Hales do it is deliberately unknown.** Two possible reasons, both possible outcomes:
  1. to create a communal feel that makes a co-op possible;
  2. to establish political dominance before there is a formal political structure, by being the ones who set the rules
     about claims.
  What isn't decided — and won't be obvious until later — is whether the Hales are founding a community or are economic
  opportunists. Or a little of both. The game shouldn't decide this up front; it should emerge from what the family (and
  the player) does, and show up in how neighbours see them.
- **Design implications for the neighbours step (0.0.3):**
  - Claims along the creek, with public ways between them: strips running from the creek back to the high ground that no
    claim may cover; water spots on them; paths (and later roads) will wear in along them.
  - The Hales as rule-setters: the spacing and width of the ways, and whether any rules apply to their *own* claim (it
    straddles the creek with about 120 yd of bank: do they leave a way through it?) are signals of which kind of family
    they are. That's a choice for the player.
  - A neighbour's view of the Hales (generous / fair / grasping) as the first piece of reputation, built from actions:
    access left open or fenced, rules applied to themselves or only to others, later prices for cabins and goods.
  - This feeds the open question already in these notes: whether the farmland is a co-op or a landowner's.
  - Cabins for sale or rent come after neighbours have settled: the first economic enterprise.

## The first neighbours (29 Nov, version 0.0.3)

- **Owner's refinements:** charging higher-ground families for creek access (cash or barter, so they could negotiate with
  the Hales or others) was considered and rejected: it discourages development, and the Hales should encourage
  development; their reasons should become clear later. The first neighbour's claim has **no** right-of-way. The rule is
  made by the Hales and the first neighbours together, and it is **not a player decision but a foregone conclusion**: a
  realisation between Abel Hale and the first neighbours that more are coming and they need community rules before the
  community establishes itself. It gets a pop-up announcement in the game.
- **Built:** the Pratts (Ezra 34, Hannah 29, Samuel 11, Lydia 7; `data/world/settlers.json`) come up the valley road in
  late April of the second year (26 April 1825); a save already past that date sees them a few days after loading. Pop-up.
  They stake ~23 acres along the creek right against the Hales' downstream boundary (no gap), camp by their wagon, mark
  their bounds, dig and plant a garden, fell ten trees on their own claim, quarry their stone, and raise a log cabin
  (about six weeks); they hunt and forage when food runs low, and lift ~650 kg from their garden in late September.
- **The first agreement** comes 14 days after they arrive (10 May 1825): "word has come up the valley: more families are
  on their way". Abel Hale and Ezra Pratt agree that every claim along the creek staked from now on must leave a public way
  to the water (10 m) between it and the next; their own two claims stay as they are. Recorded as the valley's first
  rule (`agreements` in the save), in both men's histories, the journal, the Land section, and a pop-up.
  Enforcement applies to the next family's claim (not built yet: there's no third family).
- **Neighbours are simulated more simply** than the Hales: a daily plan (water, firewood, food first; then garden, bounds,
  cabin), jobs that deliver when they end, consumption and health at midnight, the flux from where they fetch water.
  They're real in the world: people walking to real sites, real trees felled and rocks quarried, paths worn, waste in the
  creek. Being downstream, they drink what passes the Hales.
- **Balance, measured:** the first version had them starve and then die of thirst in their first December (a 320 kg
  garden, no winter food, and nobody fit to fetch water once they weakened). Fixed with wagon provisions (flour, salt pork,
  seed: 400 kg), a 650 kg garden, a root store, hunting in autumn and winter, and someone always dragging a bucket up from
  the creek. Now all four come through the winter with ~50 kg of food left in April: a thin spring, which is where
  exchange with the Hales comes in next.
- **Version 0.0.3:** the second household has arrived. Exchange between households is the rest of the 0.0.3 milestone.
- **Noticed for next time:** the Hales' own woodcutting picks the nearest tree, which could now be on the Pratts' claim.
- **Claim size, changed after the owner played it (29 Nov):** the Pratts had staked 30 acres (404 × 300 m) beside the
  Hales' 7.4: "a family that seems to be trying to outdo the Hales". The owner offered two fixes (grow the Hales' claim
  and the map, or shrink the Pratts'); the Pratts' shrinks. **A newcomer's first claim is a home lot, not a farm: about
  6 acres (~110 m of creek bank), never larger than the founders' claim** (`claim_target_acres`, `claim_frontage_m` in
  settlers.json). **Across the creek a newcomer may hold no more than the Hales hold across from their own home**, and
  builds on the Hales' side. Older saves are refitted on load: the claim keeps the edge it shares with the Hales and
  everything the family uses on its land (camp, cabin, garden, water spot), with a note in the claim's history. In the
  owner's save: 30.0 → 6.0 acres (1.7 across the creek against the Hales' 3.6); their cabin is done 10 June 1825.
- **The first agreement gains a second clause (owner):** claims staked after it keep to one side of the creek, so a
  larger community can form along it ("less about giving the two families more power and more about allowing for a larger
  community to form"). Recorded in the rule (`one_side_of_creek`), the pop-up and both men's histories; enforced when the
  third family stakes a claim.
- **Timber and stone from the common woods:** a family cuts on its own claim first, then on unclaimed land, never on
  another family's claim. (Needed now that home lots are small.)
- **The Pratts' garden is real (owner, 29 Nov: "The garden doesn't appear to actually be growing anything").** It had
  been only a counter (dug, then a flat 650 kg on 30 September), so the view drew bare rows all summer. Now it is a
  potato patch of four 70 m² beds (three of potatoes, one of turnips), planted in each crop's season, growing by the same
  rules as the Hales' beds (condition falls if they stop weeding), and lifted when ripe: potatoes mid-August (~525 kg),
  turnips mid-September (~140 kg). Older saves get beds on load, with potatoes already in the ground from 1 May. The
  same garden is dug again each spring. The view now spaces plants ~0.8 m apart (as rows were planted), so big beds
  look planted; a lifted bed shows as dug soil.
- **Neighbours' buildings have cards (owner: "I can't query their build-out items"):** click the Pratts' camp, cabin or
  garden: who it belongs to, how the building is coming along (logs, stone, hours), each bed and how it's growing, and
  its history. Look, don't touch: no planning their beds, no moving in.
- **The Pratts learn by doing (owner, 29 Nov).** "Part of what makes this early go work is that they lack resources but
  can provide labor, although they need to develop skills… Working for the Hales in these trades gives them early skill
  building." Now true: every hour of a neighbour's work raises the skill it uses (same rate as the Hales), their own
  chores and the work they do for the Hales alike, and their work for the Hales is worth 0.75 + 0.5 × skill, as the
  Hales' own is. (Their own chores aren't scaled yet, to keep their survival balance; a later step can.)
- **Reputation: decisions have consequences (owner, 29 Nov).** "In the early going, the Hale family is the important one
  and decisions they make should not only shape the early city but also their reputation. Decisions should have
  consequences." (Not copying GTA, but reputation persists as a concept.) Whether the player stays with the Hales'
  perspective as the city grows is a decision for later. The Hales could, in principle, silently reject the Pratts
  after the land-rules agreement; the owner won't play that way, but it's a legitimate path, and its consequences should
  be real: development can stall, and a later, better-resourced family may be favoured. What exists: the Pratts' regard
  for the Hales, from their acts, nudging what deals they accept. What it should grow into (0.0.4 on): reputation that
  **travels** (a newcomer hears what the Pratts say before deciding to settle, and on what terms); **warmth that acts**
  (a warm neighbour helps unasked at haying or a raising, shares a deer); **resentment that acts** (slow repayment,
  refusing help, a family that gives up and leaves); and the **journal** telling the story of how the Hales came to be
  seen as they are.
- **The Hales are the default storyline (owner, 29 Nov).** "The Hales could be the default story line. The user can use
  that to develop their first settlement and learn the game mechanics. Then create their own worlds." Abel has no set
  character arc; he and his family drive the first settlement's story, and the player decides the arc and whether/how it
  continues. Later: custom storylines with the player's own characters and traits (a light touch, "not… the level of The
  Sims"), worth it because decisions have consequences. Much later, possibly online play. For now: development, and a
  loose, modifiable storyline. (Implication for the build: keep the Hales' starting family in data, as now, so another
  family could be a different file.)
- **Abel's line in the sample farmland card is out, for now (owner agreed):** households argue from their circumstances.
  "It might be appropriate later if he actually does turn out to be 'that guy.'"

## Exchange between households (29 Nov, step 19: completes 0.0.3)

- **Owner:** "Build the exchange." Built along the lines of the design handoff's bookkeeping rules (guidance, adapted):
  goods and work move between the households' real stores; a transfer moves only what the giver has and the receiver
  can store, so nothing is made or lost; every transfer goes in the **ledger**; promised work and goods lent are
  **debts** that fall due, run late, then **default** after a grace month, never pushing a store below zero.
- **Requests come to the player (SimCity 3000's petitioners, adapted):** a neighbour asks when circumstances make it
  real, never on a timer. The Pratts ask for food when they're under about 18 days' worth (they forage below 14, and hover just above it all summer) (not in the week before their
  harvest, at most once a month): lend (repaid after their harvest), trade for their work, give, or decline. At their
  cabin raising they ask for a hand: send 16 hours in return for 16 of theirs, send it freely, or decline. A request
  pauses the game, like an announcement.
- **Deals the player proposes** (Make a deal…): food, firewood and hours each way. The neighbour judges by its own
  needs: values what it's short of more (×1.6), keeps a reserve (two weeks of food, four days of firewood), values work
  more while its cabin is going up, won't owe more than 48 hours, and accepts a little less from people it thinks well
  of. The dialog says before you propose whether they'd accept, and why.
- **When they work off what they owe:** once their own cabin is up, or within a week of the due date. (The first render
  had them repaying the Hales' help at their raising in the middle of raising their own walls.)
- **Work lands where it's needed:** a Pratt working for the Hales goes on a building that has its materials, else
  haying in season, else firewood. A Hale helping the Pratts works on their cabin, else their garden in spring, else
  their firewood.
- **Regard (what the Pratts think of the Hales)** comes only from what the Hales do: lending, giving, trading fairly,
  helping, paying what they owe; declining when the Pratts are short, offering a poor bargain, defaulting. No hidden
  personality flag (Peter). Shown as words: warm, friendly, neutral, wary, resentful. Their **word** (debts paid, late,
  defaulted) is recorded the other way.
- **Values** (exchange.json) are in food-kg: an hour of work ≈ 2 kg of food, a day's firewood (45 kg) about the same.
  Salt pork and cheese are worth more per kg than potatoes. Tune there.
- **The Hales respect claims:** timber, stone and firewood only off other families' land (the owner: "Have the Hales
  respect the claim rights the Pratts just made"). Foraging and fishing along the creek stay open, as custom had it.
- **Not yet:** money; trades with more than one neighbour at once; the Hales asking for food (the Pratts have little to
  spare until a harvest); animals as goods (lending oxen, the bull); prices that move. Salt as the first traded good
  comes with meat preserving.

## Abel Hale: significant, but not a declared character arc (owner, 29 Nov)

- Abel Hale is becoming a significant figure in the early game, partly by being first and partly because of where the
  game is going (the first rules, the public ways, the question of who owns the farmland). It's *almost* a character
  story arc, but the owner stops short of saying it is one: the game has free will, and the player determines a lot,
  including how important Abel Hale turns out to be. That could change later.
- **For the build:** nothing is scripted around Abel. His importance should come out of systems: what he's party to
  (agreements, rules, trades), what he owns and lets, what neighbours think of him, what the journal records. If the
  player's choices make him the valley's leader, a landlord, or just a farmer, all three are legitimate.
- Peter (O.G. Pete) has written about Abel's early political importance and his ambiguous reasons; that material is
  coming with the design document.

## Ezra Pratt's curing offer, 1 August 1825 (owner, 29 Nov, step 20)

- **Owner:** "On August 1st the realization that preserving meat may be a problem should occur. This is when Ezra Pratt
  comes to Abel Hale to share the salting/curing thing." The Hales' 25 kg sack of salt is meant to run out; by August it
  has, and fresh meat in the heat spoils in days. Ezra knows **smoke-curing**.
- **The offer:** Ezra will show Abel how, and help raise a **smokehouse on the Hales' side of the property line**, in return
  for **two pigs, a male and a female** (owner: "This is strategic. They will continue to lean on the Hales over the first
  winter for food but now have pigs to build their own animal farm"). The Pratts choose: a young sow, and a young boar if
  one has been kept whole. The Hales castrate their young males at six weeks, so in practice there isn't one, and Ezra
  asks for **Duke, the Hales' boar**, a sow and a proven boar, so their herd starts that winter. The Hales can **accept**,
  **counter** (the sow now and a boar piglet from the spring litter, kept whole and handed over when weaned), or
  **decline**. If the Hales give Duke, Rose goes to the Pratts' boar at the turn of the year (if the Pratts are on decent
  terms with them).
- **Why by the line (owner):** "if this is accepted then Ezra will be able to exchange work curing meat for food going
  into the winter. Which... again, free will as to whether the Hales accept this labor or not." From September to March,
  when the Hales have fresh meat in hand, Ezra offers to smoke it for food (skilled work, a little better paid than
  hauling). Take him on or smoke it yourselves. Either way the smokehouse is the Hales'.
- **Smoking** (animals.json): 40 kg of fresh meat per 4-hour job, 0.8 kg of firewood per kg, the meat drying to 80% of its
  weight; smoked meat keeps nearly as well as salt pork. Salting still comes first while there's salt.
- **Decline:** what the Pratts think of the Hales drops (−10), no curing, no smokehouse (it can't be built without the
  knowledge; it doesn't appear in the build menu), and fresh meat spoils without salt. "Whether the Pratts stay or not can
  go down the pipeline from there": leaving isn't built yet; the guard is.
- **Hard cut-offs (owner):** "Regardless of relationship, the Pratts should never leave before this cut-off and a third
  family should never move in before it." Settlers.may_leave and may_arrive both wait until the curing offer has been
  answered.
- **The Pratts are excellent farmers** (owner: the size of the field the game gave them says so): planting, tending and
  lifting skills 0.8–0.9 for Ezra and Hannah. Old saves get the new skills as a floor on load.
- **The Pratts' pigs:** they root in the woods in season; in winter they eat from the Pratts' food (1.5 kg a day each),
  which adds to the Pratts' winter need. Bred on 27 December, the first litter comes on 20 April.

## The children are watching (owner, 29 Nov)

- **Owner:** "The question that is unanswered is whether, if all of this is accepted, the Hales ... are trying to set up a
  community based on communal living and co-op or if this is a means of dividing labor and effectively becoming the
  town's corporate overlords over time. Thomas Hale is 10. And he is observing. And learning lessons. The actions of the
  father will potentially have consequences on the son."
- **Left open, on purpose.** The game doesn't decide which the Hales are; the player's choices do, and the same act can be
  read either way (a smokehouse on the Hales' land that a neighbour works for food is a shared skill, or a first
  employer). This sits beside the farmland question (co-op or landowner) and should feed it.
- **Built now, as groundwork only:** every answer the Hales give a neighbour (requests, deals, forgiving a debt) goes into
  the history of each child aged 6–15 ("Watched his father (Abel) answer the Pratts: …"), and each child keeps a quiet
  tally of the household's ways: shared, traded, kept, refused. Nothing acts on it yet.
- **For later:** when Thomas grows up (he's 18 in 1833), what he saw shapes his traits: how he deals, what he expects of
  neighbours, whether he leans co-op or proprietor. That's the start of a second generation, and it fits the owner's
  "custom storylines" idea: the Hales' story passes to the son the player raised.

## The owner's answers before 0.0.4 (29 Nov, step 21)

Claude listed what was unresolved before 0.0.4; the owner answered each.
1. **Graphics: not yet.**
2. **The Pratts leaving: "Low regard should be the main driving factor. Hunger could come into play ... only AFTER the
   curing offer."** Built: discontent grows each day the Pratts think badly of the Hales (below −15), and when they're
   under three days of food (faster if they also think badly of the Hales); it eases when they're fed and regard is 0 or
   more. At 20 Ezra says they're thinking of moving on (a chance to mend things); at 40 they go. Their cabin and garden
   stay, empty; their claim is open land again; debts either way are closed; their pigs go with them; the children
   see them leave. Rules in exchange.json ("leaving").
3. **Thomas Hale: held** for a longer document the owner is writing with Peter. What's built (the children's histories
   and tally) stays as groundwork.
4. **The Pratts' woodshed: punted.** "We are not through their first winter yet ... a solution may occur organically."
5. **Rose's weight cap: 350.** Read as 350 lb (158.8 kg), since the game shows pounds; a sow over it slims to it at
   0.3 kg a day. Boars keep the 170 kg cap. (If the owner meant 350 kg, change "sow" in animals.json.)
6. **"Counter option for the young boar kept whole and a choice on each individual young boar. By default whatever boar
   is given to the Pratts (if one is given) should not be castrated."** Built: when a litter's young males reach six
   weeks, the household is asked: cut them all, or keep one (named) whole as a boar; unanswered for a week, they're
   cut as before. The curing offer lists each young boar kept whole as its own choice, plus Duke, plus the counter.
   Any boar given to the Pratts is kept whole and they never cut him.
7. **Bessie:** the owner has a solution coming. If she's still not in calf by then, new neighbours give a second path.
8. **"Spoilage to compost and give the pigs what is needed (spoilage/scraps)."** Built: spoiled food and kitchen
   scraps (8% of what the family eats) feed the pigs and hens first; beyond two days' feed, the rest goes on a compost
   heap (half its weight survives). The heap matures over about four months; 2 kg per square metre dug into a bed at
   planting raises its yield by a fifth. Rules in survival.json ("scraps_and_compost").
9. **Salt as a traded good: yes** (the owner has a possible solution coming). **The Hales asking the Pratts for food:**
   corrected by the owner mid-build: "that is backwards should largely be the Pratts asking the Hales for food unless the
   Hales plan poorly." So "Ask the Pratts for food…" appears only when the Hales are under ten days of food or going
   without, and opens the deal window filled in with about two weeks of food (or what the Pratts can spare) for the
   Hales' work. The usual direction stays the Pratts asking the Hales. More trading opportunities will come as the game grows.
10. **Humour: keep things plain at this stage.** "This era feels humorless." Later.

## The Early-Game Expansion document (owner with Peter, 29 Nov)

A working design document, "Early-Game Expansion: from household survival to community development" (27 sections),
now on the site under Design docs (design/early-game.html). It is the owner's answer to three held items: **salt**
(traveling visitors before the Pratts barter salt for surplus), **Bessie** (Clark "The Phantom" Beddows) and
**Thomas** (§13, §17–19). Guides, doesn't dictate; each idea taken up, changed or set aside as play shows.

**Established by the document (its revision note):** Clark's encounter in early November 1824, only if the log cabin is
built (and at least one visitor came before him); he winters in the old creek cabin; gives labor, a bull for Bessie and
the improved stove (not smoking: that stays Ezra's); leaves in March 1825, before the Pratts. Thomas's starting age;
the salt trade; Ezra's preservation role. **Open:** the bull's ownership or breeding arrangement, the stove's
requirements, how childhood influence is implemented.

**Its recommended order:** movement and infrastructure (creek crossing restrictions, the footbridge, paths) → household
development (a project queue, storage, organic waste, tools) → visitors and barter (salt) → building identity and use
(the guest cabin) → Clark → the first winter → the Pratts → community institutions.

**To reconcile with what's built:**
- **Thomas's age.** The document has him nine at the start. The game has him born 21 June 1815: eight on 1 April 1824,
  nine that June, ten in the owner's July 1825. A birth date before April 1815 satisfies both. Owner's call.
- **Dated events and saves already past them.** Clark (Nov 1824) and pre-Pratt visitors belong to 1824. The owner's
  game is in July 1825, so they can't happen there without inventing history (Peter's rule: never invent political
  history in an upgrade). In that game Bessie's path is a later neighbour's bull, as the owner said.
- **Already in the game:** woodshed, barn, root cellar, well, composting and pig feed from spoilage (step 21), the
  smokehouse through Ezra (step 20), worn paths (grass → trail → footpath → worn path), building histories, children
  recording what they see (step 20).
- **Fits 0.0.4 directly:** the original roadmap's 0.0.4 is "paths, movement, land ownership"; the document's first
  priorities (creek restrictions, footbridge, paths) are its movement half.

## 0.0.4 begins: a 1 March start, the creek as a barrier, the footbridge (29 Nov, step 22)

- **Owner:** "Make appropriate edits, 8 not 9. Otherwise the principle is the same." The Early-Game Expansion document
  was edited (seven places) to Thomas eight at the start and the founding in March; the game was already right.
- **Owner:** "We will restart the simulation with additional features and play from the beginning for Clark. Later
  neighbors become the fallback option if Clark doesn't come or if we decline him." The owner's July 1825 save is
  retired; nothing is back-filled into it.
- **Owner: "Starting date should be March 1."** The game now starts on 1 March 1824. The Hales bring 650 kg of hay
  (was 300) so Bessie reaches the grass on 20 April; Bessie calved on the journey (20 February). Abel turns 29 on 14 March.
- **Owner: visitors stop the clock while we decide.** Requests already pause the game; visitors will use them.
- **The creek is a real barrier** (document §2, its first priority). Each walk from the door to the work either stays
  on one side, wades, or goes by a footbridge. Wading: shallow water (≤ 0.45 m) a little extra time; up to 0.75 m adults
  only and slower; deeper, a flow over 3 m³/s, or a flood stops everyone; ice can be walked on. Children (12 and under)
  only up to 0.35 m. Wading in a cold month costs a little wellbeing. Work across the creek waits when nobody can get
  there, and the household chooses timber, stone and firewood on its own side when the creek is impassable.
- **The footbridge:** the player points at the creek; it snaps to the centre line and turns square to the water,
  spanning the channel and a metre and a quarter of each bank (about 6 m), its deck 0.3 m above the bank tops. 5 logs,
  24 hours. People take it when it's close (within 250 m of extra walking), even when they could wade, so a path wears
  in to it: the document's point that the first crossing shapes later roads. A flood 0.4 m above the banks washes it
  out, and half of it has to be rebuilt. Not yet: banks and widths that vary along the creek (the terrain's channel is
  uniform, so the choice of place is about routes, not engineering); the neighbours still cross freely.
- **0.0.4 plan (in the document's order):** step 22 creek and footbridge; step 23 visitors before the Pratts and
  barter for salt (they pause the game); step 24 Clark Beddows, the old cabin as guest cabin, the bull and the improved
  stove; then the project queue, paths to wagon tracks, claims as property records with founding households, the third
  family. The owner restarts after step 24.

## Visitors, salt and Clark "The Phantom" Beddows (29 Nov, step 23: steps 23 and 24 of the plan, together)

- **Owner:** "GO ahead and write the visitors and Clark into the code." And: "if anything else was left out from the
  pre-0.0.4 build along with the first 0.0.4 step, go ahead and write it in." The owner had restarted on step 22 and
  played to December 1824; Clark never came, because he wasn't built yet.
- **Visitors** (visitors.gd, data/world/visitors.json; Early-Game Expansion §5, §11, §13). Each comes as a request,
  which pauses the game (owner). One at a time. Deterministic per game (seeded by the day and the visitor, not by the
  simulation's random numbers).
  - *Jonas Reed, a traveling merchant*, once in each of two windows a year (8–26 June, 12–30 September): 12 kg of salt
    for 36 kg of food (salt is worth 3 kg of food a kg), or half that, if the Hales can spare it. In 1824 he mentions
    families talking of coming up in the spring.
    His offer says what the Hales have, what they keep in hand (three weeks' food), and how much food a full or half
    trade would need on hand. In June he says he'll be back in September (owner, 29 Nov: "it said '0 to spare' when we
    have 61 lbs. But having him come back later is an interesting twist, so keep that part just change the language").
  - *Eli Crane, a trapper*, 8–28 October: a 20 kg haunch of venison for 2 kg of salt or 8 kg of food, or a meal, or no.
  - *Travelers at the door*, April–October, from two months after the start, at most every 45 days (about 2.5% a
    day): a meal and a bed freely, a meal and a bed for a day's firewood, or send him on. He sleeps in the old cabin if
    it stands empty, else by the hearth.
  - *Reuben Ashby, a traveling carpenter*, autumn from 1825, only while nobody has taught the Hales the improved stove:
    the stove's other way in ("Missing the opportunity should not permanently prevent technological development").
  - The children watch these answers too: Exchange.witness_label covers strangers as well as neighbours.
- **Clark Beddows** (§12). Checked once, the first morning on or after 4 November 1824 and before 1 March 1825. He
  comes if the log cabin is built and lived in, the old cabin stands empty, and someone has visited before him (waived
  for a game started before visitors existed: the owner's December save gets him on the first morning after loading,
  "behind schedule"). The offer says what his bull costs in hay to the spring grass. Accept: he lodges in the old cabin
  until 10 March 1825; works 6 hours a day for the Hales (building, haying or firewood, as needed); his bull eats 12 kg
  of the Hales' hay a day; Bessie is put to the bull within three weeks and calves about 283 days later (milk again, and
  a calf: heifer or bull, named to match); the Hales learn the improved stove (Build: 250 kg of stone, 20 hours; the
  house burns a quarter less firewood). He leaves quietly, with his bull; the old cabin remembers him. Decline: he rides
  on, and Bessie waits for a later neighbour's bull (owner: "Later neighbors become the fallback").
  **When the hay runs short** (Claude's call, after the playthrough: the bull emptied the stack on 31 January and Bessie
  died on 6 March, and the owner's own save would have gone the same way): once the hay left would only just carry the
  Hales' own stock to the grass (with a fifth to spare, for hay that spoils in the stack), Clark stops feeding his bull from it and cuts browse for it
  himself, three hours a day, so he works three hours for the Hales instead of six. The offer says so when the hay
  won't last. A cattleman wouldn't let his host's cow starve for his bull. Easy to reverse in visitors.json.
  When the woodpile is full he breaks stone with the rest of his day instead of standing idle.
  Open, per the document: who owns a calf sired by a visitor's bull (it's the Hales' for now).
- **Left over from steps 21–22, now in:** spoiled meat isn't pig feed or compost; it's buried (§6: "not all spoiled food
  should automatically be considered safe livestock feed"). The Pratts respect the creek too (no timber, firewood or
  stone across water their grown-ups can't wade). People are drawn walking over the footbridge, on its deck, instead of
  through the water. Bull calves aren't given cows' names (owner: "probably better to not have transgendered cows. At
  least not in 1824.").
- **Still to come for the fallback:** a later neighbour with a bull (the third family). The Pratts have no cattle.

## Sloping sites and stone piers (29 Nov, step 23)

- **Owner:** "you made the land much less build-able on this round. ... The higher ground was not as gently sloped
  somehow I think." The terrain hadn't changed since the bigger valley (3fe2188). Measured within 100 m of the first
  cabin: 72% of spots on the high ground (more than 3 m above the banks) were level enough for a 6 × 5 m cabin, but only
  21 of 145 on the rise between the creek flat and the high ground. A site was refused if the ground fell more than 1 m
  across it.
- **Owner's choice:** allow up to 1.5 m, with stone piers. A timber-framed building (not a garden, not something
  attached to the house, not the footbridge) may go on ground falling up to 1.5 m, on stone piers under the low side:
  50 kg of stone and 1 hour for each square metre of footprint and each metre of fall past 1 m (a log cabin on 1.4 m of
  fall: about 600 kg and 12 hours more). The ghost says what the piers cost. Rules in land.json "slope".
  High ground within 100 m: 97% of spots now take a cabin; the rise: 34 of 145.

## The Hales' starting lot: 7.5 acres (29 Nov, after step 23)

- **Owner:** "The only problem with awarding lots that big is it takes a huge swath out of the center of the map and
  stifles growth around it. I've been drawing my lots at 7-8 acres." The default home lot was 300 × 400 m (29.7 acres)
  since the valley grew. Now 160 × 190 m (7.5 acres) around the first cabin, 190 m along the creek, in land.json. A
  newcomer's lot (about 6 acres, never bigger than the Hales') is unchanged. Saves keep the lot they have.

## The side panel folds away (29 Nov)

- **Owner:** "We should also make the right hand side scroll menu collapsable. It takes up a significant amount of screen
  real estate when trying to view the game." A Hide ▴ button at the end of the speed row (or Tab) folds the panel up to
  the date, weather, creek and speed buttons; Show ▾ (or Tab) opens it again. Remembered between games, like the
  folded sections.

## The owner's answers for the rest of 0.0.4 (29 Nov, before step 24)

- **A neighbour family heading into winter short of wood: "They plan, then ask."** In autumn they lay in firewood and,
  once their cabin stands, build a woodshed; if they still run short, they come and ask the Hales, as they do for food.
- **Bessie's calf by Clark's bull: the Hales' outright.** The winter's lodging paid for the bull.
- **The old cabin after Clark leaves:** "Not the third family, possibly a later one (possibly even multiple depending on
  timing) can lease it temporarily until they build their homesteads, but have the third family opt to not ask for it
  and build in a similar manner as the Pratts build. It may serve other purposes later, such as farmhands or a hired
  hand leasing it during later town expansion, but for now, not a single hired hand during early communal development.
  It may also be offered to visitors if there isn't a more permanent family or resident if there are people passing
  through." (Travelers already sleep there when it stands empty.)
- **The third family: spring 1826.** They build as the Pratts did, under the first agreement. Owner, after step 25: "The
  third family has to come BEFORE the wagon trail is built. They have to be following the unimproved tracks that others
  including the Hales have taken to reach the valley." So their arrival doesn't wait on the trail: they come in the
  spring, their wagon counts toward the traffic, and the trail is proposed from June, when they can share the cutting.
- **The fourth family (owner, leaning): autumn 1826**, "too late for them to reliably build before winter and they wind
  up leasing" the old cabin.
- **A wagon trail behind the Hales (owner):** "as traffic increases ... a wagon trail along the back of the built half
  of the Hale property that separates their property from higher ground (and future higher ground properties) gets
  built in the summer of 1826." For the wagon-tracks step: the trail runs along the uphill edge of the Hales' built
  ground, a line between the creek-side lots and the higher-ground lots to come, and is cut in summer 1826 once
  traffic (the third family, visitors, wagons) calls for it. "It is rudimentary but it represents increased traffic.
  Over time it will provide a more consistent regional connection." Down the road: in the 1940s, as big highways come,
  does an expressway go on the trail's line, or bypass it farther from the creek, maybe along an edge of the farmland?
  And does the trail become the town's Main Street, or is the first town centre built elsewhere? (The owner has ideas
  about where; others may not agree.) "In 1826 they are not thinking about it, but this is the way road systems evolve
  and we have to think about it." So the trail is a real record from the start (who cut it, when, where), like the
  footbridge, so later roads can follow it or not.
- **The Thomas question is closed:** the Early-Game Expansion document answered it (§17–19). How what the children see
  shapes them as adults is for when they grow up.

## The project queue, and neighbours ready for winter (29 Nov, step 24)

- **The project queue** (Early-Game Expansion §21: "players can prioritize, suspend or resume them. Declaring a project
  does not create resources."). Every building staked out and not yet finished is a project, listed under Projects in
  the side panel in the order the household will work on them, with its progress and where it stands (under way, next
  when hands are free, waiting for hands, set aside). ▲ ▼ reorder it; Set aside stops new work on it (what's gathered
  stays; a job already in hand is finished) and Take up again puts it back; Abandon stays. The household's construction
  planning, stone from the heap, and help from outside (Clark, a traveler's morning, the Pratts' work) all follow the
  queue. Found while building it: projects lower in the list were getting the same hands as the top one (the planner
  counted only survival jobs as waiting); now every waiting job counts, so the top project's work comes first.
  Saved with the game (project_order; "suspended" on the building).
- **A neighbour family ready for winter** (owner: "They plan, then ask"). Once their cabin stands, between June and
  November, they stake and build a woodshed beside it, away from the creek (12 logs from their own claim, 60 hours;
  their firewood store grows by 1,600 kg). From September to November they lay in 45 days of firewood (up to four loads
  a day). If they still get down to four days' wood between November and March, the head of the family comes to ask the
  Hales: lend it (cut back for you within 40 days), trade it for their work, give it, or decline. The children watch, as
  with every answer. Rules in exchange.json ("firewood_short", "neighbor_winter").

## Traffic, and the wagon trail behind the Hales (29 Nov, step 25)

- **Owner:** "as traffic increases ... a wagon trail along the back of the built half of the Hale property that separates
  their property from higher ground (and future higher ground properties) gets built in the summer of 1826." "It is
  rudimentary but it represents increased traffic. Over time it will provide a more consistent regional connection."
  Then: "Go ahead and write the next section."
- **Traffic** (roads.gd) is counted from the records: every visitor, and every family's wagon arriving or leaving. So
  older saves count too. The Land panel shows it.
- **The trail's line.** It follows the valley at the foot of the higher ground: on the side of the creek the Hales' house
  is on, at the distance from the creek of the far corner of their lot plus 4 m, from one end of the zone to the other
  (about 800 m in the first zone). Where the creek's bends would bring it inside the lot, it keeps just behind the lot's
  back edge. Kept as a record from the start: its points, length, who cut it and when (roads[] in the save), so later
  roads (Main Street? a 1940s expressway?) can follow it or not.
- **The proposal.** The first morning in June to August 1826 (or later) with at least 8 parties up the valley. If the
  Pratts are there, Ezra proposes it; the Hales choose blunt: cut it together (about half the hours each), the Hales cut
  it (all of it; it runs along their land), or leave it to the Pratts (it takes them longer, and they think less of the
  Hales for it). With no neighbours, the Hales decide alone: cut it, or not this year (it comes up again next summer).
  The children watch. About 0.4 hours a metre: clearing, felling, grubbing out stumps, filling holes (about 320 hours).
- **The cutting** starts behind the Hales' house and works outward both ways; the Hales' share is work in the queue's
  wake ("Cut the wagon trail", 4-hour jobs, two at a time, after the day's needs and the projects), the Pratts' share is
  in their own day's plan. Trees within 2.5 m of the line are felled (stumps). Finished, it's drawn as a wide earth
  track the length of the valley; the house and the lot record it, and a pop-up says who cut it.
- **Not yet:** wagons on it (the third family's, spring 1826, is the next step); traffic wearing it; a ford or bridge
  for wagons; travelers and visitors walking it.

## Claims as property: founding households, holdings, leases (29 Nov, step 26)

- **Owner:** "Okay write it in that order" (claims as property, then the third family).
- **Founding households** (property.gd): recorded on the day of the valley's first agreement — the households that made
  it (the Hales and the Pratts), with when each arrived. Their claims are marked as staked before it ("it stays as it
  is"). A save from before this gets them from the agreement already in it, on its own date: nothing invented
  (handoff Part V: "Record which households are founding households now, while it is true"). No privileges attach yet;
  the record is there for the day a dispute needs it.
- **Holdings.** The Land panel says what the Hales hold (their lot and their buildings, with any lease); a building's
  card says who holds it (and that they're a founding household) and its leases.
- **Leases.** A lease is a record: building, owner, tenant (a family, or a visitor), from, until, terms (work, food, a
  share of the first harvest, or freely), status, what's been paid. A family's rent falls due weekly as a debt, like
  any other (work owed or food owed); a lease ends on its day, or if the tenant leaves. Clark Beddows's winter is the
  old cabin's first lease ("for his work, 6 hours a day, his bull for Bessie, and showing Abel the improved stove"),
  in new games and, from his visit record, in saves where he's already come. The old cabin is to be leased to a later
  family while they build (the fourth, leaning autumn 1826), not the third; travelers sleep there when it's empty.
- **Not yet:** selling a claim or a building (no money yet); a land office and deeds; the fourth family's lease.

## Hay for the winter (29 Nov, during step 26)

- **Owner:** Bessie "has gone dry ... and has 1/100 health. What happened?" Then: "I wasn't able to increase the number
  beyond 90. It defaulted to a higher number but once adjusted it doesn't go back." A copy of his save showed it: the
  stack empty, Bessie dead of hunger on 22 March 1825 (her calf by Clark's bull with her), the Hay priority at 90 days.
  The cow is fed hay about 166 days a winter (5 November to 20 April), and the priority's steps stopped at 90, so once
  lowered it could never go back to the 190 it starts at. Clark's bull wasn't the cause: he cut browse for it from the
  day after he came.
- **Fixed:** the priority steps go on to 120, 150, 170, 190, 210, 270 and 365 days; the Hay priority line says how many days a
  winter the cow is fed hay; from September to the spring grass the Stores line for hay says whether the stack will
  last to the grass or how many days short it is, and once each autumn a pop-up (and a weekly journal line) says so,
  while there's still grass to cut.
- **Owner, playing April 1824:** "I am in April 1824 and already getting warnings about hay not lasting the winter ...
  why should I be worried about hay when I just started the game? That's silly." The family now brings 700 kg (not
  650), which lasts to the grass on 20 April with about 75 kg to spare, and there's no hay warning in a game's first
  spring.
- **Owner:** "have them bring cows as well. In case I am running a scenario in which Bessie dies and I need to replace her." The third family brings a bull (always) and a couple of cows. The owner restarted from 1 March 1824 to play with Bessie alive.

## The third family: the Whitcombs (29 Nov, step 27)

- **Owner:** the third family comes in spring 1826 under the first agreement, builds as the Pratts did, comes "BEFORE the
  wagon trail is built ... following the unimproved tracks", brings "the fallback bull anyway since Bessie is likely
  farrow without it", and "have them bring cows as well. In case I am running a scenario in which Bessie dies and I need
  to replace her." Not founding; not leasing the old cabin.
- **Who:** the Whitcombs, cattle people from down the valley: Caleb (36) and Mercy (31), Eben (15), Patience (10) and
  Asa (7), with a bull (Major) and two cows in milk (Molly and Pearl). They arrive on 18 April 1826 (a save already past
  it sees them a few days after loading), and only after the curing offer has been answered (the cut-off).
- **Their claim keeps the first rule** (the agreement's own record): on one side of the creek (the Hales' side), clear of
  the water all along it, with a public way to the water (10 m) between it and the next claim, and running back from
  the creek no farther than the valley trail's line (where the creek-side lots end and the higher ground begins), with
  as much bank as its acres need (target 6, never more than the founders'). The creek's bends make a rectangle on one
  side narrower than it is long, so it comes out smaller (about 4 acres in the checks). They build their cabin, garden
  and woodshed as the Pratts do, and share the trail when it's proposed in June (cut together: the hours split among all
  three families).
- **Their bull and cows** (exchange.gd, settlers.json "cattle_trade"): once they've been in the valley three days, if a
  Hales cow isn't in calf (and is 60 days past calving), Caleb offers to put her to Major: for 6 hours of the Hales'
  work, or 12 kg of food, or not now (he asks again after 60 days). If the Hales have no milk cow, he offers one of
  theirs (Pearl): for 40 hours of work over two months, or 120 kg of food, or not now (again after 90 days). Only while
  they think well enough of the Hales (regard above −15). Their cattle are kept and fed by them (not simulated in detail
  yet: no hay of their own to run short of).

## Hay: ricks, the Whitcombs' cattle, hay in trade (29 Nov, step 28)

Owner: "We probably should set the Whitcombs' cattle up to graze and need hay at some point although strategically the
Whitcombs need to plan accordingly." And: "we need a means of expanding hay capacity. Right now we're not in a position
to barter surplus hay, and our neighbors aren't in a position to give us hay if we're short."

- **Hay ricks** (structures.json `hay_rick`): 2,500 kg more each, open to the weather, up to four. Where the hay is
  (`hay_split`): the barn loft first (with a barn the house stack's share is in the loft too), then the stack by the house,
  then the ricks; the open part spoils at the outside rate. The Hay priority's label says when it's held to the room there is.
- **Neighbour cattle** (`cattle.gd`, animals.json `neighbor_cattle`): graze in Bessie's window; 12 kg a head housed.
  The family plans haying at the rate that gets the winter's hay in before 15 September (jobs needed ÷ dry days left),
  counting spoilage (the days until the cattle come in, plus half the feeding days) and a 10% margin. Out of hay: browse,
  half fed, condition lost. Their stack stands by their cabin.
- **Hay in exchange:** a value (0.08 food-kg per kg: a 6-hour haying day of 150 kg is worth about 12 kg of food, like six
  hours of work); spare hay is what's beyond the winter ahead (with spoilage and a 5% margin); hay in the deal window;
  `hay_short` request after 16 September (lend, paid back by 20 September next year; work; give; decline). The Hales'
  hay warning names any neighbour with hay to spare.
- **Premature warnings out (owner: "Premature warnings like that need to come out").** The grass date was found by month
  only, so on 1 April the game counted to the next year's grass and warned about a winter that hadn't begun. The outlook
  now counts only the winter in front of the cow, and says nothing from the grass to September.
- First render: the Whitcombs made more than they reckoned and still came up 200 kg short in February, because the open
  stack lost about a fifth to the weather. Their reckoning now counts it.

## The fourth family and the rent the Hales set (29 Nov, step 29)

Owner: "Yes, autumn 1826 for the fourth family. And we'll set rent for them, with several options from 'free' (probably
not a good idea because of the resource use) to 'reasonable' (overall positive impact) to 'we're taking advantage of
these people' (essentially a winter of practically slave labor and a huge chunk of their first harvest, this obviously
creates an unfavorable position for them but they're not in much of a position to negotiate and the other two claimants
are not in a position to take them in so this option should be offered although it would create serious negative
reaction.)"

- **The Ashbys** (settlers.json household_000004), 9 October 1826: Josiah (31, a cooper back east), Sarah (27), Daniel
  (7), Abigail (2). One wagon, no animals, about 240 kg of food. They stake a claim under the first agreement.
- **The ask** (property.gd `maybe_ask_lodging`, request `lease_lodging`): the morning they come, if the old cabin stands
  empty. If the Hales still live in it, or it's taken, they winter in their wagon.
- **The rents** (property.json `lodging.rents`): free (regard +12; nothing in return, so what they need they ask for);
  fair, 6 hours of work a week (+4); a tenth of the first harvest (+3); hard, 30 hours a week through the winter months
  and a third of the first harvest (−45, "resentful"; every other family −10; the children's tally gains "exploited");
  turn them away (−10; the wagon). The weekly hours are debts like any rent; the share is taken as the beds are lifted in
  the first growing year after the lease began.
- **Lodgers** don't start their own cabin until April, and can't leave the valley in the winter months, however they feel
  (discontent still builds; they go in spring if it's high enough). Their cabin done, they move out and the lease ends.
- **Exposure:** a family with no roof (camped, no lodging) below freezing loses 3 health a day (scaled by vulnerability)
  and burns half again as much firewood.
- Open: the Pratts' empty cabin, when the Pratts have left. It isn't the Hales' to lease; whether a newcomer can take it
  over, and on what terms, is a question for the owner.

## Land changing hands (29 Nov, step 30)

Owner: "Add in selling/trading a part or full claim. We may not use it yet but keep in mind that when the second block of
land comes to be used we may need an easement to access it so getting a portion of or a full claim may come in handy."
And, on the Pratts' empty cabin: "yes they can rent those claims from the owners, although it may create tensions between
them and the Hales if the reason the abandoned claim exists was a conflict between Hale and the previous owner."

- `land.gd`, property.json `land`. Strips are rectangles cut from one edge of a claim (back, north end, south end); the
  seller's claim shrinks and the strip becomes a parcel (a claim record with `parcel_of`). Rights of way are
  `sim.easements` records (saved), drawn in violet; the land stays the holder's.
- Values: 80 kg of food an acre, 0.15 kg a metre of a way's length, a quarter more to whoever gives it up; the usual
  fairness margin, eased by regard. Refused: a strip with the seller's buildings on it, leaving under 2 acres, regard
  below −15.
- A leaving family offers its whole claim, cabin and all, for food for the road: half its land value plus 60 kg for a
  cabin, half again if they're leaving over the Hales. Bought: the claim and its buildings are the Hales'. Declined: it
  stays theirs (status "abandoned" means no one is living there, not that it's open).
- An absent family's empty cabin can be rented from them by letter (`lodge_absentee`). Newcomers who rent from a family
  that left over the Hales arrive at −10. With such a cabin empty, the Ashbys' request says so; "turn them away" becomes
  "send them to the empty cabin", and hard terms are refused (−20).

## Traffic on the trail (29 Nov, step 31)

The owner's answers: travellers seen coming and going; a ford, closed in high water (a bridge once there are more
people, target 1830); light wear and shared upkeep (in time a "highway department", then the real one); more traffic,
because the cut is one stretch of a longer road between two larger cities.

- `traffic.gd`, roads.json `traffic`. Each morning after the cut: 0–2 parties pass (summer 40% each, winter 12%, +15% a
  year since the cut, 30% fewer when badly rutted); freight wagons, riders, drovers, peddlers, emigrant wagons, each with
  its time on the road and its wear. They count as traffic. The cities are placeholders: Haldane and Carrow.
- The ford: at the upper end (the creek bed falls with z), where the road crosses to the pass on the far side; stepping
  stones mark it. Closed to wagons in a flood or above 0.6 m; they wait and go on when it drops.
- Wear: each passer, plus 0.4 a wet day in March to May. Below 75, from April to October, mending is due: half an hour of
  work a point, shared by every family in the valley (the Hales get a task, the neighbours plan it like the cutting).
  Below 50: slower and fewer.
- Seen: passers on the road by the hour; visitors walk in from 7 to 10 and out from 16 to 19; families' wagons come in and
  leave along the way (`on_road`, drawn by `traveller_view.gd`).

## Saves you can name and go back to (30 Nov, step 32)

The owner's ~10-acre redraw vanished: the game saved only at dawn and on closing, and the session ended (Stop in the
editor, or the editor reloading after files changed on Aries) before either. Nothing changes a saved claim on load.
Now `Simulation.autosave` (on in the game, off in tests) saves the moment the land changes: `set_claim`, marking done,
land deals, buying a claim. Owner: "if there is a way to actually save and load different states that would be good…
go back to various points and re-play the simulation after edits… crucial for my beta testing later so I am not always
restarting from March 1824"; "save would also have a 'save as' so I could name the state and 'load' would let me see
other save states."
- `save_state(label, kind)` writes a whole game to `saves/states/` (`states_path` overrides it, for tests and the shot
  tool) and adds it to `states.json`: label, kind, game date and hour, `clock.total_hours`, real time saved.
- Kinds: named (never pruned), monthly (the 1st of each month at dawn, latest 48), before (before a load or new world,
  latest 10). `list_states` sorts by game time, then by when saved.
- `load_state` keeps a "before" first, loads, then writes the main save, so a restart comes back to the loaded game.
- The Saves… window: name + Save as; the list with Load and Delete (each asks once more); a box to show the kept ones.
- A loaded state runs through `from_dict`'s upgrades, so a stretch can be replayed under changed rules.
Hay ricks (owner: "do they visually fill up… or are they just kind of there for decoration?"): they fill, but only
past the loft's 5,500 kg (barn 3,000 + the stack's 2,500 under roof); his July 1825 game had 4,443 kg. The Stores panel
now says the ricks stand empty until the loft is full, and how much more it takes (`hay_split` gives the capacities).
Hay past a year (owner: "unless I order them to get more I have no way of taking it past 365 days of storage. No way to
automatically collect excess for selling/trading"): `priority_day_steps_hay` in survival.json adds 545, 730 and 100000
(`PRIORITY_FILL_DAYS`, shown as "all there's room for"); the target is still capped at capacity. The hay line wraps and
gives `hay_spare()` as spare to trade. Not changed: ricks lose 0.15%/day (~42% a year), so long-kept trade hay wastes;
no buyers come for hay yet (neighbours ask when short; the Hales can offer it in a deal); the meadow has no cap.

## Ricks, the starting lot and the hay barrack (30 Nov, step 33)

Owner: "Can't the ricks be improved to minimize the rot? Or is that just not invented yet in 1825?" It was: thatched
ricks on raised bases were standard, and hay barracks (posts with a roof that slides up and down) had been built in
New York and New England since the 1700s. Owner: "Let's improve the ricks." Rot was too harsh (barn ~17%/yr, open
~42%/yr). Now per day: barn 0.00014 (~5%/yr), open stack or plain rick 0.0008 (~25%), thatched rick 0.0003 (~10%),
from modern storage studies (~4% inside, ~26% outside on the ground, ~8% covered and raised). Thatching: the rick's card,
a day's work (`thatch_rick`, kind "thatch"), lasts three years, not Dec-Mar; thatched ricks fill first (`rick_loads`,
`hay_ricks`); a thatch cap is drawn. The hay barrack (owner: "an addition available in 1828"): 4,000 kg under roof,
10 logs, 36 h, up to three, `available_from_year` 1828 (hidden in Build until then).
The starting lot (owner: "Make the starting lot a 7.5 acre square. The player decides to change the size, potentially
expand, and by how much, although I think a cap at 12 acres is reasonable"): `default_claim` 174.2 x 174.2 m;
`max_acres` 12 (was 40). His own lot (10.04 acres, re-marked) is unchanged: a save keeps its lot.

## Families learn (30 Nov, step 34)

Owner, on the Pratts in September 1825 ("one cabin, one garden, and one woodshed... reliant on the Hales"): "Year 1
should be intentionally hard on the Pratts (not harder than it is, but the shortcomings should stay, the learning comes
Year 2. This makes them less likely to leave unless the Hales practically force them to freeze to death.)" Yes to
learning from each other and to putting spare hours to use. `learning.gd`:
- Troubles: going hungry or cold (counted daily), and asking the Hales for food, firewood or hay (read from the requests,
  so older saves have them too).
- The spring reckoning (15 April), only for a family that has wintered here: hunger or asking for food -> keep_food
  (forage below 35 days, not 14; hunt below 60 in autumn and winter, not 30) and bigger_garden (16 more hours of
  digging, beds half as big again, this spring if not yet dug); cold or asking for wood -> wood_early (stockpile from
  August, 100 days, up to 6 chops); asking for hay -> more_hay (the Whitcombs plan 30% more).
- From each other: a root cellar or rain barrel that's working next door is copied (70% a spring) if they think well
  enough of whoever has it (regard >= 0 for the Hales). Newcomers bring practices: the Whitcombs a root cellar, the
  Ashbys a rain barrel (`brings` in settlers.json). Root cellar: food spoils at 0.3x and +600 kg room; rain barrel: rain
  fills it.
- Spare hours: in the first year, a family with 10-25 days of food and hands to spare offers the Hales work for food
  ("work_offer": food now, hours owed); once they've learned, spare hours lay in wood and food ahead.
- The Neighbors panel lists what each family has learned; their history records it.
Hands-off runs still lose families (the Hales there decline whenever they can't spare food); learning shortens the
hungry spells but doesn't rescue a family the Hales keep turning away, which is the owner's intent.

## Hay for coin: the first money (30 Nov, step 35)

Owner: "Starting in 1826, passers-by purchase hay. This could actually be the start of currency. This gives the Hales
potential profit motive and gives young Thomas Hale a view of what his father does with gained wealth from surplus...
does he distribute it to help others, or use it for his own prosperity only... or some mix of both?" `money.gd`:
- From 1826, on the open trail, travellers with animals (wagons 60-120 kg, drovers 150-300, emigrants 80-160, riders
  10-25) may stop to buy hay, only from `hay_spare()`. The first asks: the going rate ($8 a ton; hay went for about
  $6-12 a ton in New York then), dear ($12, fewer stop), or don't sell. The answer sets the policy; the Stores panel
  can change it. Coin goes in `purse` (cents; saved).
- The merchant takes coin: salt (9 cents a kg), a barrel of flour (88 kg, $5) for the household, or flour for a family
  that's short (under 20 days of food).
- Thomas watches: the first money; each month's takings; coin spent on the household ("kept") or on others ("shared").
  His card says what he's seen and what he's learning (sharing, keeping, fair trade, or a mix).
Later: the second plot as a meadow that becomes farmland as it's cleared (owner: "a good later pivot point"; not decided
when); a meadow limit seems tough for now ("there is plenty of hay to make"). A standalone app: "eventually", not yet.

## Thinking Forward: the landscape across generations (30 Nov)

The owner's study *Thinking Forward: Transportation & Historical Geography* (on the site under Design docs). His framing:
"We're not thinking about 1830. We're thinking about what an 1830 landscape may look like in 1880, 1930 … 2030." Not a
design document in the usual sense; it's why the game records what it does.

- Record now, simulate later (§37, §55): stable ids, dates and histories on every record; access agreements; ownership;
  road and crossing alignments and purposes; the decisions that changed them. No freeway engine in the cabin years.
- Guardrails (§40): no forced urbanization; no technology before its time; terrain is never cosmetic; don't erase
  inconvenient history; allow disagreement and more than one kind of success; a community may stay small.
- Gaps against the game, open in the decision tree: a corridor kept apart from the road that serves it, with crossings
  (footbridge, ford) as their own records (§21, §38); unbuilt proposals kept, not deleted (§28; today `roads.gd` erases a
  deferred trail proposal the next year); dated geometry for historical maps (§36), later.

## 0.0.4 extended: Jonas Reed, the township, 1827, the schoolhouse, the store (30 Nov, steps 36-40)

Owner: "Jonas Reed has sort of been setting himself up for the role, solo wanderer. Jonas should be old enough to have
some maturity to start a business, but young enough that he may eventually start a family... Go ahead and build out all
5 steps of the plan into the game. We'll plug holes once that's built." Rules in `data/rules/town.json`.
- **The trader** (`trader.gd`). Jonas Reed, born September 1798 (27 in 1826), a household of one (`kind: trader`). He
  comes 10 days after the trail is cut, May-October 1826, or by 1 October. He asks the Hales for a spot across the road:
  free (regard +15; the Hales pay 10% less at his counter), $5, a barrel of flour, a tenth of his takings monthly, or
  refuse (regard -15, 25% dearer, and he builds a third of the road away). A small lot (40 by 45 m); the post is a
  log building 6 by 5 m with his room behind the counter, which he builds himself (the "cabin" for his household).
  He buys hay ($8 a ton), food (2.5 cents a kg) and firewood, and sells flour (6 cents a kg) and salt (9). Travellers
  stop at his post (10-80 cents, half of them; double with the store). On the 1st: his wagon from Haldane, families
  with over 75 days of food sell him a tenth, families under 15 days buy a barrel if they have coin.
- **The township** (`township.gd`). On 1 December 1826: who leads (Abel with Thomas, Thomas, or Abel with Thomas next
  time; in Thomas's history). Lots by tier, scored and fitted on an 8 m grid: the school site (1 acre) by the trail, then
  4 farms of 4.5 acres nearest the creek, 4 small farms of 2.5 acres, 6 village lots of 0.6 acres nearest the trail.
  Every lot one side of the creek, off the floodplain, not too steep, 10 m (a public way) from every claim and lot.
- **Irrigation** (owner: "discussion of irrigation needs to start in 1826 when the Ashbys come"). Ten days after the
  Ashbys come: a shared ditch planned (regard +2 with every family), each to its own, or again on 1 April 1827.
  The ditch itself is for later.
- **The Ashbys' winter** (owner: "they should stake their claim shortly after arrival and start building when
  reasonable... a garden, a wood shed"). Lodging, they fell the cabin's timber and haul its stone, build a woodshed and
  break up to 24 hours of ground for the garden in October-November (taken off the spring's 40); the walls wait for
  April. They bring a cow (Clover) and a young bull (Duke, born March 1825) and 300 kg of hay. While they lodge on the
  Hales' land, the cattle run together: an open cow of the Hales' is bred by Duke (5% a day once he's 15 months old).
- **1827** (`settlers.json`). Ten households, 28 March to 25 September, with more food and some coin ($15-42): the
  Whitlocks, Kembles (blacksmith), Fosses, Merrows, Pells, Dunnings (surveyor), Tuttles (carpenter), Lathams, Orcutts
  (cooper), Holbrooks. No first name repeats in the valley. They take lots in the order they come; tradesmen take
  village lots first.
- **The schoolhouse** (`school.gd`). 1 May 1827, Sarah Ashby (Martha Hale if the Ashbys have gone): every family gives a
  share of 480 hours; the Hales give theirs or lead (twice). Regard: +14 where they were despised (and discontent
  halved), +9 where cool, +4 where liked, +2 more if they lead, +3 when it's raised. Hales' share as tasks for the
  adults; families 4 hours a day until their share is in, and anyone after 21 days. Winter school November-March,
  9 to 1, ages 6-14: Hales' children aren't given work those mornings; neighbours' children work 4 hours less.
- **The store**. Once four newcomer families have come or by 1 August 1827: a frame store (8 by 6 m) beside the post.
  Jonas asks for 24 hours (for $1.50 of credit, or as neighbours, or not). It sells good tools ($6; felling, building
  and chopping 10% faster) and gives credit to families short of food and coin.
Holes to plug, the owner's call: no trader family yet; the store's accounts aren't collected; nothing stunts growth yet.

## Plugging the holes (1 Dec, steps 41-42)

The owner, 1 December, after the five steps: "You are right that the Hales can get stretched too thin."
- **Owed work waits** (found in the first playthrough of step 39: with hours owed to every family, all four Hales died of
  thirst on 7 May 1827). `task_rank`: help_neighbor and school_work rank with the season's farm work, after water, food
  and the animals. The schoolroom share is queued a day at a time.
- **Families who come together** ("more interdependent... arrive together and either share claims or stake claims next
  to one another deliberately to co-op their new lives"). `settlers.json` parties: the Whitlocks and Fosses (sisters,
  28 March), the Pells and Merrows (3 May; the Merrows share the Pells' lot, `share_lot`, their own cabin at least 28 m
  away), the Kembles and Tuttles (smith and carpenter, 18 June), the Lathams and Holbrooks (10 September). A party takes
  the free lot nearest its first lot (`Township.next_lot(near)`); members come to each other's raisings (`party_build`
  jobs, 4 hours a day, once the logs are in) and don't ask the Hales; food goes from one with more than 30 days to one
  under 12.
- **Reed's book** ("not so wealthy that they decide they can just live without developing the primitive version of a
  credit score"). Coin $1.50-$6 a family. `Trader.book`: flour (or a cow from Clark) on account when a family has no coin,
  up to $3 + 12 cents a point of standing (three-quarters of that before the store). 1 October: settled in coin, then food
  beyond 60 days, spare hay, firewood beyond 400 kg, at his prices; standing +15 paid in full, 0 most, -10 a little, -20
  nothing, -10 more for an account carried a year; under 25 he carries nothing.
- **The schoolroom on the barn** ("a large one room addition to the barn... a bit later in the season given that the
  winter is the time of most teaching"). Asked 10 September 1827. Onto the Hales' barn if they have one (240 hours, in the
  barn's frame against its end wall), else a schoolroom on the school site (320). A schoolhouse of its own later.
- **The Pratts learn to feed themselves** ("Aren't the Pratts supposed to learn stuff?... Developing more food
  production, possibly bartering with passers-by"). A lesson, `plant_field`: after a hungry winter, farmers (planting
  skill 0.7+) clear a field beside the garden (corn, potatoes, corn, beans, the garden's bed size; the plot twice as
  wide) and a crib (+700 kg of food storage); others the year after. Barter: from 1826 a family under 45 days of food
  may trade a passer 60 kg of hay, 50 kg of firewood or 2-4 hours of work for 15-40 kg of flour (a fifth of passers,
  once in six days at most).
- **Clark Beddows comes back** (`drover.gd`; "could always come back through in 1827 seeing a chance to thin his herd and
  settle down for a while"). 20 May 1827, with his bull, two cows in milk and two heifers. A township lot (lodging in
  the old cabin while he builds if it's empty and the Hales agree), or no room (he sells and rides on). Up to two cows
  sold to families with none ($8, coin or Reed's book); the Hales offered a heifer ($6 or 40 hours).
- **Graphics**: the current look stays (owner). Finer needs Forward+ and art more than another engine.
- **Thinking Forward, Early Routes Amendment** (§67A El Camino Viejo, §67B the Stockton–Los Angeles Road) on the site.
  Open questions it raises: an inherited route before the 1826 trail; the road, network and service as separate records.

## The code review (1 Dec, step 43)
The owner: "review and improve all game code." What was done, and what wasn't.

**How it was checked.** Tools over every script: functions nobody calls, constants nobody reads, repeated blocks,
leftovers; `tools/soak.gd` (years of unattended play from a new world and from the saved 1826 and 1827 games, answering
every request at random by seed, with checks every midnight); a stopwatch on each part of the hour; a save loaded into
a second simulation and played beside the first. Read line by line: what those pointed at (the work and site searches,
paths, the animals' day and the save in `simulation.gd`; the neighbors' planner, searches and deliveries in
`settlers.gd`; `school.gd`; the request routing in `exchange.gd`; the panel's refresh in `hud.gd`; the scene's syncing
in `main.gd`). Not read line by line: `visitors.gd`, `roads.gd`, `traffic.gd`, `property.gd`, `money.gd`, `trader.gd`,
`township.gd`, `drover.gd`, `cattle.gd`, `land.gd`, and the views. They came through the soak runs with no problems.

**Slow.** With sixteen households (October 1827) an hour of game time took 68 ms and some mornings froze for two
seconds. Why: the side panel was rewritten after every simulated hour (24 ms each time); every search for the nearest
tree or rock asked about every tree in the valley (is it felled: a walk down the list of stumps; is it on someone's
land: every claim, a Basis built for each; can we get there: every member of the household) before looking at the
distance; every neighbor's errand that ended redrew every building. Now: the panel and the scene are brought up to
date once a frame (the panel ten times a second at the two fast speeds); searches look at distance first and ask the
rest only of a candidate nearer than the best so far; `is_felled()` is a lookup; `in_claim()` is arithmetic; "can we
reach the far side today" is asked once. 8 ms an hour, the worst morning 0.2 s. The same seeds end in the same game,
part for part: the speed-ups changed no outcome.

**Wrong.**
- A heifer milked like a cow until the game was saved and loaded, and was then "dry", with a calving date of March
  1824, before she was born. `cow_lactation` treated "never calved" as "in full milk", and loading gave any cow with
  no calving date Bessie's. Now a heifer gives no milk until her first calf; only the wagon cow gets the old-save date;
  a save that already holds the mistake is mended on loading.
- Children were never in the schoolroom. `School.at_school` was written at step 39 and nothing called it: a child was
  counted as attending while a planned job had him somewhere else, and the Hale children's cards said "Playing near
  the house". Now, nine to one in the winter term, pupils and the teacher are in the schoolroom, their cards say so,
  and the neighbors' planner starts their other work at one (Claude's call; the owner, 1 Dec: "I...actually like
  that. Organized education time.").
- Pigs' weights were rounded to a tenth after a day's gain of 0.35 kg: a midpoint every day, falling up or down by
  the last bit of a float. To a hundredth now.
- Loading put Clark Beddows on the list of late arrivals (he comes by his own story), so a save changed just by
  being loaded.
- Worn ground at full precision was more than half of the save (555 of 955 KB in October 1827). Wear is kept to a
  thousandth; nothing reads it finer.
- A land deal of a kind or along an edge that doesn't exist is refused instead of guessed at.

**Left over, removed.** An `if true:` round the field code; three functions nothing called; creek constants in
`main.gd` from before the terrain moved into `region.json`.

**Known, not changed.**
- The simulation takes the position of the house door (`home_door`) and the work sites from the scene. A simulation
  with no scene (the tests) walks nowhere. It should work the door out itself; that changes many checks' numbers, so
  it wants a step of its own.
- A save is text, and a number read back can differ in its last digit, which now and then tips a rounding (a load of
  firewood 51.7 kg, not 51.8). The soak allows drift of that size and reports anything larger.
- The three "short of food / firewood / hay" answers in `exchange.gd` are the same code three times.
- The autosave each dawn takes about 40 ms with sixteen households.
- `n["brings"] = ["store"]` in `trader.gd` reuses the "things a family means to build" list to get the store built.

## The side panel rebuilt (1 Dec, step 44)

Owner, 1 Dec: "The sidebar menu. It's getting too busy. We need more permanent collapsable sections. Make it easier
to open and close things. It's way too busy right now. And the transluscent nature of it actually doens't help
reading things. I'm thinking something more solid, better graphics have to be possible. Almost like The Clinician
except for the game." Then: "More solid separation of sections. Maybe instead of a long scroll you click on a section
and ONLY that section emerges, then you collapse, rather than having to scroll the whole way."

- **Solid.** Opaque panels (`ui_theme.gd`): near-black, ruled edges, raised tiles. The person card, requests,
  announcements, deals, trade, saves and land windows use the same theme ("Dialog").
- **Always in view:** the clock and date, weather, the creek and the crossing, the speed buttons (drawn icons,
  `glyph.gd`), Hide; four gauges (days of water, food, firewood, hay), red under a day, amber under half of what the
  household aims to keep (`UiTheme.level_color`).
- **Twelve sections in a grid,** each tile a drawn icon, a name and a one-line summary that turns amber or red when
  something wants a look ("1 asking", a low store, someone sick, "not marked"). **One open at a time:** click a tile
  and only that section opens below; click it again (or the fold mark) and it closes. The open section is remembered
  (`settings.cfg`, panel/_open). Only the open section is brought up to date: 2–5 ms a frame against 12.5 for the old
  panel (1827 valley, sixteen households). Still once a frame, through the `changed` flag (step 43).
- **Neighbors:** each family a card of its own, one unfolded at a time. **Rows:** a name, and what they're doing
  underneath in small grey type (people, animals, the Build list), instead of both on one line cut short.
- **Journal:** date in grey, newest first; the routine "brought back" trips are hidden unless the box is ticked.
- **Look:** after The Clinician (the owner's analysis app): gold for what's selected, cyan for water, green for good,
  amber and red for trouble; IBM Plex Sans, Mono and Sans Condensed in `assets/fonts/` (SIL Open Font Licence,
  `OFL.txt`). Loaded with `FontFile.load_dynamic_font` when the files aren't imported (headless runs).
- `fold_section(title, folded)` still works (the tools use it): unfolding a section opens it alone.

Found while checking the renders and fixed: "A Drover With Cattle bought…" (`String.capitalize()` capitalizes every
word); "The corn in bed 4 are ready"; "A cold snap" for a cool June day (now "Cold for the season" May–September).

## The winter that killed the Hales (2 Dec, step 45)

Owner, 1 Dec (22:57): "food consumption doesn't seem to match how people would really consume food...maybe I'm wrong.
Pratts are somehow able to still forage and get water in the winter. The Hales...don't? ... They should have plenty.
They should slaughter pigs. They should do SOMETHING. Instead as food and water rations dwindle they do nothing and die.
... I don't think it was on account of generosity. There just wasn't enough food stored and they didn't work to
replenish as supply dwindled. The Pratts did. Also the Pratts continued to come ask for food after Abel Hale was dead."

What his save showed (the monthly states from 1 Oct 1825 to 1 Mar 1826, and the save of 8 Mar):
- **The pigs ate the winter's food.** Ten pigs (Rose, Duke, five of the 1824 litter at the 150 kg cap, three of 1825)
  were penned from 15 November and fed 1.5 kg a day each from the family's store: 15 kg a day, and the hens 1.1, against
  the family's own 3.2. The store fell from 881 kg on 1 December to 376 on 1 January (about 100 kg eaten by the family,
  400 by the animals) and was empty by the 28th. The family's ration (1 kg an adult, 0.6 a child) was not the problem.
- **No pig was butchered.** The butcher task queued on 15 November was still waiting when they died: a six-hour job at
  the garden's rank, it never fitted a day after the water and the foraging. The five full-grown pigs had been eating
  since the November before.
- **Nobody fetched water.** With the food falling, the owner asked for foraging until the queue was full (seven trips
  waiting). The planner counted waiting work against the people free to fetch water, so from 16 January no water was
  planned; on the 21st the owner's own "Fetch water" was refused ("Enough work is already waiting."). The barrel was
  empty on the 18th and 20th; all four fell ill on the 22nd and died of thirst on the 23rd. The animals followed.
- **The Pratts asked for food on 10 February**, eighteen days after the last Hale died.

Built:
- **Urgent needs first** (survival.json urgent_below_days: water 1 day, food 3 days of the family's own, firewood 1 day
  in the cold). Their work ranks ahead of everything, the player's trips included (water first); waiting work doesn't
  hold it back; the cap on waiting work doesn't refuse it; whoever can stand goes, sick or past their day's hours. This
  holds with a standing order off: a family about to run out of water fetches it.
- **Butchering at rank 0**, so it's done in the morning before the routine trips. In the season, the heaviest pig being
  fattened whose meat fits; if none fits and the food won't see the family and the pigs to the spring grass (15 April),
  the heaviest anyway, and the pork that won't fit goes to the neighbours, nearest first (a gift, in the ledger, kindly
  remembered). "Butcher a pig" can be asked for (the heaviest not kept for breeding).
- **Hunting in winter:** when food is below the standing order, there's room for a deer, and a day's hunting is worth more
  than a day's foraging (it is only in winter: 0.35 × 25 kg in six hours against 1.5 kg in four), one of them goes, once
  a day. Venison that won't fit is shared like the pork.
- **Feeding from the store has a floor:** below a month of the family's food (animals.json feeding), the pigs are turned
  out to root (they lose 0.3 kg a day, drink nothing from the barrel) and the hens get nothing (eggs fall to a third);
  a pig not kept for breeding is butchered; with the family's own food under three days, the boar and then the sow too.
  Only while the animals are kept in: in summer they feed themselves.
- **The family drinks first;** the animals have what's left (and are thirsty when that's short).
- **Neighbours:** nobody comes asking the Hales for food, firewood or hay they plainly haven't got to spare (they used to
  ask and be refused, and think less of the Hales for it); nobody comes asking once the Hales are gone (no requests,
  no debts falling due); and each morning, if the Hales' barrel or store is empty, the nearest family on speaking
  terms that can spare some brings two days' water or three days' food (exchange.json look_in).
- **The panel:** Stores says who the food and water go to ("the family 7 lb, the animals 36 lb"), and that the pigs are
  turned out; Work has "Take back the trips asked for and not started".
- **Meat in the frost:** while it's freezing, fresh meat is hung in the cold (the frozen rate) rather than kept down the
  cellar, where it kept three times worse.
- Small: "The hens have died", not "has"; no "the family drinks first" once there's no family; loading a game whose
  family has all died says "The Hale homestead is silent, as you left it."

Replayed from his 1 January 1826 state with this build, asking for foraging until the queue was full on 15 January as he
did: seven of the eight pigs not kept for breeding were butchered in the first week of January and the eighth on the
15th, one of them hunted on 40 of the 75 days (22 deer), the store (376 kg on 1 January) was 887 kg by the 8th and never
below 816 kg after, the barrel never below 250 L, and all four were well in mid-March. From his 1 December state: the same a
month earlier (butchered 1–8 December, 433 kg of pork shared with the Pratts), all four well at the end of March.
Hunting is planned only when there's room for a deer: the first version hunted with the larder full and gave most of
each deer away. And while it's freezing, fresh meat is hung in the cold rather than kept down the cellar (it kept three
times worse there: the January pork lost 20 kg a day).

## Hay, fresh food and pig names (2 Dec, after step 45)

Playing a new game the same night, the owner: "I've got the highest priority on the hay...and none is being added"
(26 July 1826: 2,032 kg, nothing made all July); "They keep gathering food even though they're above the threshold by
a couple hundred days"; "the Hales have two piglets named Piglet".
- **Food in summer:** outside winter the planner counts only the fresh (forage) lot against the food order, so with
  270 days ordered both adults foraged all day into a full store. Now it gathers a week of fresh food ahead at most
  (crops.json fresh_food_days), and no trips go to a store with no room.
- **Hay:** haying was ranked behind the routine work and, at six hours, never fitted the hours left after the
  morning's foraging; eight jobs owed to the Whitcombs, waiting, also counted against the people free for it. Now in
  the haying window, while the stack is short for the winter or below the standing order, haying comes after water
  and before food and firewood (rank 0), and work owed to neighbours doesn't hold back the household's own. From his
  save: 2,032 kg on 26 July to 14,013 kg by 15 September; the owed work done by mid-August; food from 461 days to 267.
- **A one-time hay infusion** (owner: "Let's fill the barn and ricks with a one-time infusion because the Ashbys also
  need hay. And our trader doesn't have hay to sell."): his save of 16 November 1826 had 3,006 kg; it was filled to
  15,500 kg, with a line in the journal. Not a rule. (A trader who sells hay: open.)
- **Names:** the twelve pig names ran out in the third spring. Eighteen more; then the name of a pig no longer living;
  then "Piglet 2". Two living pigs with one name in an older save: the second is renamed on loading.

## Lending a hand (2 Dec, step 46)

The owner: "as much as I love the building of the story and the plotting of primitive items, this is, after all, a
city/world/settlement building sim. Right now rudimentary coin amounts are available but labor and barter are the trade
economy for the most part as well as how a family sustains. We should make it so that when neighbors are doing projects
we can volunteer to help them with their work by clicking on what they are building."
- **Where:** the card of a neighbour's building while it's going up (cabins, woodsheds, root cellars, rain barrels, Reed's
  store): Lend a hand, a morning, a day or two days (4, 8, 16 hours), as a gift or not. Not the schoolhouse: every family
  already gives its share there, and the Hales' share is set when it's agreed.
- **Who and when:** stints of four hours, done by whoever's free and best at the work, ranked with the other work for
  neighbours (after the household's own water, food and animals; step 39). At most 32 hours waiting on one building.
- **What it does:** the hours go where the building is: logs while it waits on timber (a log an hour, as the families
  fell; a tree comes down for every six, on the family's claim and not one they've picked out for themselves), then
  stone (at the quarrying rate), then building; a stint runs on from one to the next. On a cabin's upper walls a Hale
  makes the second pair of hands: with one of the family building that day neither is slowed (alone, half as much).
  The work spot follows the building: the tree coming down next, a rock on their claim, or the stakes.
- **The reckoning (labour as currency):** change work, as frontier families did it. Hours the Hales owe that family are
  paid off first; the rest the family owes back ("Change work: the Hales lent them a hand", one running account, due in
  120 days, within the 48 hours a family can owe), and they work it off for the Hales once their own cabin is up, as
  they do any hours owed. Regard: +1 per four hours, +2.5 as a gift (nothing owed). The ledger and the person's history
  record it; the builders' list on the building includes the Hales by full name (the family's own fellers and stone
  gatherers are listed now too).
- Not yet: lending a hand with a neighbour's haying, garden or the wagon trail; neighbours asking for it.

## Paths, lanes and trails (2 Dec, step 47)

The owner: "Then there is the paths. We see paths being worn as they're walked. We should be able to create paths too.
Driveways of sorts up to the houses. Stone-lined walkways and trails. Walking paths into the wilderness. We should also
be able to cut additional wagon trails and plot them."
- **Kinds** (roads.json "ways"): woods trail (blazed, brush cut back; 0.03 h a metre; 3.5 km/h; goes round the trees),
  footpath (sod, roots and stones out; 0.08 h/m; 4 km/h), stone walk (edged and laid; 0.3 h/m and 40 kg of stone a metre
  from the heap; 4.5 km/h; dry in the wet), lane (cart-width, the trees within 1.6 m felled, stumps out; 0.2 h/m and 4 h
  a tree; 4.5 km/h for walkers), wagon trail (as the valley trail: 2.5 m either side cleared; 0.3 h/m and 4 h a tree).
  Grass is 3 km/h.
- **Plotting:** point by point on the ground, the line drawn green or red with the reason, its length and work as you
  go. Rules: inside the valley; not across the creek (to the water or a footbridge, and on from the far side); not
  through a building (the last 2.5 m at either end may come up to one); grades a kind manages, over 12 m (lane 1 in 7,
  wagon trail 1 in 8, stone walk 1 in 4, footpath 1 in 3, woods trail 1 in 1.7) and 1.6 times that for a 4 m pitch;
  lanes and wagon trails not across another family's land (they fell trees there). Terrain isn't cosmetic (Thinking
  Forward §40): the slope from the valley trail down to the Hales' house is about 1 in 7, and the terrace below it 1 in
  3, so a lane up to the house slants.
- **A record from the day it's staked** (Thinking Forward: a road keeps its purpose, alignment and history): its line,
  the names of what it joins ("The footpath from the house to the creek", "The lane from the valley trail up to the
  house", "The trail into the woods"), the trees in its line, who cut it and for how long, the stone laid, the firewood
  it gave, and its history; the house's history notes a way to it. Saved and loaded with the game.
- **Cutting:** after the day's needs, the building projects and the valley trail, a couple of four-hour jobs at a time on
  the first staked, from its first point to its last; the trees in a stretch come down as it's cut (120 kg of firewood
  each, as there's room). A stone walk waits for stone in the heap: someone quarries it first. Stop here: a way not begun
  is taken up; a way partly cut stays as far as it's cut.
- **Using them:** a trip goes by a made way when getting onto it, along it and off it is quicker than straight across
  (3% at least); the walking hours are reckoned along it and the figures walk it (the Hales and the neighbours). A
  cell's pace is the better of its wear and the way. Mud: on a day of rain (not snow, above freezing) and the day after,
  everyone goes at four-fifths of the pace, except on a stone walk.
- **Drawn:** the cut stretch as its kind (a lane wider and darker; a stone walk light gravel with edging stones), stakes
  every 5 m along what's still to cut.
- Not yet: made ways growing over without use, mending; travellers or carts keeping to them (the through road stays the
  valley trail); joining ways into a network for routing (a trip uses one way at most); neighbours making their own.

## Hay for 1827 (3 Dec, step 48)

The owner, 3 Dec, on the hay problem: "All options. Why these folks wouldn't be working with hay in the 1820's with
animals just seems weird. They aren't stupid." They weren't: every family with cattle already reckoned its winter's
hay and made it (step 28). The gaps were who had cattle and when they came: the Ashbys came in October 1826, after the
hay was in; the ten families of 1827 came with no animals at all; and Reed bought hay but never sold it.
- **The newcomers' cows** (settlers.json): Whitlocks 1, Kembles 1, Fosses 2, Dunnings 1, Lathams 1, Orcutts 1,
  Holbrooks 2; the Pells (behind a hired yoke), Merrows and Tuttles none. They make hay as the Whitcombs do; the
  Lathams and Holbrooks, coming in September, are short their first winter.
- **The market** (exchange.gd hay_market, before a family asks the Hales; once a week; from 16 September through March,
  when they're short of the winter's need by more than 8%): a family with spare (beyond its own winter with a margin),
  the nearest first, sells for coin at Reed's buying price ($8 a ton), or, if the buyer has none, lends it against next
  summer's cutting (repaid 20 September, as any lent goods); then Reed's stack, for coin or on his book. Only then the
  request to the Hales, for what's still short.
- **Reed's hay** (town.json trader.hay): on the first of the month he buys up to 40% of what a family has spare beyond
  400 kg, as his coin and his stack (8,000 kg, open, weathering as an open stack) allow; he sells at 1.5 times what he
  pays, to the families and to the Hales (200 kg at the counter). The Hales' "Sell hay" needs room in his stack.
- **Hay meadows** (structures.json hay_meadow): ground cleared, harrowed and sown with hayseed from the barn floor,
  timothy and clover. A strip 20 by 80 m along the creek flat (the flats here are narrow between the water and the
  bank; a 40 by 50 m block found almost nowhere to go near the house), up to 250 m from the house, not level (fall up to
  6 m); 40 hours and 4 more for each tree on it, felled as the work goes on, the wood to the woodpile; up to six.
  Haying on it gets 1.5 times the wild grass's kg for the same work, up to 0.4 kg a square metre a summer (about 4 t/ha
  over two cuttings, the 1820s' 1.5 to 2 tons an acre): 640 kg, a third of a cow's winter. Laid down before the haying
  starts (15 June) it cuts that summer; after, the next. The household mows it first (the site moves along it as it's
  cut); drawn April to October as standing grass and stubble, row by row. Families with cattle lay one down when they
  know how (20 by 50 m, 400 kg; trees on it felled): the Whitcombs, Fosses and Holbrooks bring it; saves from before
  read what families bring again from the data.
- **No salt, once.** A long run found the "No salt left" line could come twice after a load (the flag that it had been
  said wasn't saved); it's saved now, and cleared when salt comes in, so it can be said again the next time it runs
  out.
- **Found while playing it.** With the stack full (2,500 kg and no rick), Abel spent six hours a day haying for 2 kg
  of room, all summer: no routine trip now for less room than a quarter of what the trip brings, and the hay warning
  says the stack is full (a rick or a barn) instead of "raise Hay". Two people finishing a building in the same hour
  finished it twice ("Built by Abel and Martha" twice in its record); the second now finds it done. An answer a request
  didn't offer is refused (the render's "decline" laid out the township "by decline"). A family that finished its own
  hay meadow had it taken for a cabin and "moved into" it (the Whitcombs, 7 July 1826, in the render): a family's
  buildings other than its house are finished as what they are, and a save from that build is put right on loading.
- **The wild grass never runs out** (owner, 3 Dec: "they might be hay-ing at a pace faster than what the grass
  grows/re-grows at. Are we re-growing grass every year?"). Not yet: a stint brings the same anywhere, however much
  has been cut; only the sown meadow is counted. In his 1826 game the Hales had 14 t up by 15 September, about 14
  acres at the 1820s' ton an acre. Next: grass on the land that grows each summer, runs out as it's cut and comes back
  the next year.
- **The firewood gauge** (owner: "Yes always show the winter burn rate so that I don't think I have 5 years of
  firewood"): days at the winter burn (the coldest three months' mean temperature, less the stove's saving) in the
  gauge and the Stores; the warning in the tile still reads days at today's burn, since it's about running out.

## Grass that grows back (3 Dec, step 49)

The owner, 3 Dec: "my concern about the 'hay mowing' here is that they might be hay-ing at a pace faster than what
the grass grows/re-grows at. Are we re-growing grass every year?" No: a stint of haying brought 150 kg wherever it
was, however much had been cut, and nothing kept count. In his 1826 game the Hales had 14 t up by 15 September, about
14 acres of mown grass at the 1820s' ton an acre, nearly all of the first 256 m valley (16 acres), trees included. Built (grass.gd,
animals.json "grass"):
- **The ground** in 8 m cells over the zone. Each grows a summer's grass, counted as the hay it makes: 0.25 kg a square
  metre within 34 m of the creek (the flats below the terrace: wild meadow hay, about a ton an acre), 0.12 on the
  hillsides; each standing tree shades about a third of its cell; the creek and a metre of bank none (a cell it runs
  through grows on what's left); nothing under a building, a garden or a meadow, or anything staked (a sown meadow is
  counted on its own, step 48). Worked out from the trees, buildings and claims, and looked at again once a simulated
  hour (a tree felled opens its cell); only what's cut and grazed is saved.
- **The season**: nothing in March; 45% by mid-May, 90% by mid-June, all of it from 10 July to the end of October.
  The haying window (15 June to 15 September) is unchanged.
- **Mowing**: the household's haying goes to its meadow first (step 48), then to the nearest cell with grass
  standing, on its own claim or land nobody holds, within 400 m of the door (a family within 300 m of theirs), and
  that the household can get to today. A stint mows about 600 square metres (as much more or less as the stint's hay,
  with skill and weather) from the cells around the site, nearest first, within 40 m: 150 kg on the flats, about 70
  on the hillside, less where the trees stand. Cut cells are drawn as stubble from April to October.
- **Rowen**: a cell cut 30 days back regrows over the next 40, up to 30% of its summer, for a light second cut by
  September.
- **When it's cut**: no more haying is planned (for the household or a family) once nothing stands in reach, and the
  journal says so once a summer ("The grass within reach of the house is cut for this summer..."). The hay warning
  says the grass is cut rather than "raise Hay". More hay then comes from a meadow, a neighbor, or Reed's stack.
- **Grazing** (proposed with the plan; the owner didn't ask to leave it out): from the cows' grazing window (20 April
  to 5 November) the cattle eat as much grass a day as they'd eat hay, the nearest to the house first, on the
  household's own ground or nobody's, within 250 m (a family's within 200 m). What isn't there they find ranging the
  woods, as frontier cattle did: no hay is used and no harm comes of it yet. Grazed ground is drawn as short grass,
  and the cow's card says where she is. A cow eats about 2.4 t of grass a summer, so the pasture by the house is the
  first thing the mowers lose.
- **Next year** it's all back: the year's cutting and grazing start again on 1 January.
- **What the player sees**: the Stores (hay) say how much grass still stands in reach of the house and how much the
  household has made from it this year.
- **Walking to it**: the household now walks out to where it mows (the wild haying had no place before, so no walk);
  no path wears in from haying, since it's a different patch each day (with ten families it wore thousands of cells and
  the save grew by half).
- **Found while playing it**: a cell with a gram of grass left took a whole cell's ground from a stint, and whether it
  had a gram or none could differ in the last digit between a game and the same game saved and loaded (the long run
  caught the two mowing differently); a cell with less than 50 g isn't mown over now. A family's garden dug bigger in
  the spring wasn't seen by the grass until something else changed (the loaded game saw it at once); the land is
  looked at again when any footprint changes. Looking for the nearest grass from the start of the list took 2 ms a
  time: where today's look starts is kept (and saved). The year's cutting and grazing are kept in whole numbers
  (hundredths of a kilo), and the record starts again the first time anything is cut in a new year, not when it's
  looked at.
Not done: fences (the open question "Stock that roams, and fences?"); grass that grows less after a dry summer or more
after a wet one; ground grazed or mown hard growing less the next year; the woods' browse running out as the valley
fills.

## Learning from what they see (3 Dec, step 50)

The owner, 3 Dec, on newcomers: "They should do what they see and hopefully come with knowledge which they also
share." And: "The more 'well' the others think of the Hales, the more likely they should be to copy things they do,
although other pre-knowledge factors and community relationships can also deepen their learning and understanding."
Until now a family copied a root cellar or rain barrel it had seen only at the spring reckoning, after its first winter,
with a flat chance if it thought well enough of whoever had one. Built (learning.gd look_around; exchange.json
learning.looking):
- **Understanding**: once a week (every seventh day) each family looks around, from the day it comes. For each practice
  it doesn't know (a bigger food store, a bigger garden, a field, the woodpile started in August, more hay than they
  think they'll need, a root cellar, a rain barrel, a meadow), the best example it can see adds 0.05 x trust x
  readiness (x2 if they're shown how) to its understanding, kept in the save; at 1 it has learned it, with a line in
  the journal and in the family's history ("shown by the Fosses", "from what they saw at the Hales'").
- **The Hales** are seen by everyone. Trust in them follows regard: 0 at -40 (resentful), about 0.73 neutral, 1.55
  warm (to 1.6); at a regard of 40 the Hales show them how. A family learning from the Hales thinks a little the
  better of them (+1). What the Hales show: their root cellar, rain barrel or meadow once built; a woodpile of 60
  winter days from August to November; 45 days of food; hay to spare in the fall; a garden half as big again as the
  family's. They have no field to show.
- **Other families** are seen within 400 m, or when the tie is 10 or more; trust is 0.5 + tie/40 (to 2), and a tie of 30
  or more means they show them how. Ties: the families who came together start at 40; each stint of help raising a
  cabin +1, food shared +2, hay sold or lent +3 (both ways, to 100). A building is learned from once it's built; a way
  of doing things, once the family does it (knows it).
- **Readiness** (the owner's "pre-knowledge factors"): x1.5 for farmers (a garden skill of 0.6 or more) learning farm
  work, and for cattle hands learning hay; x1.25 if they know something close to it (a root cellar and a full larder;
  a meadow and more hay; a big garden and a field; a full larder and the August woodpile); x0.5 before their first
  winter, so the first year stays hard (owner, 30 Nov), but what they see they can start on.
- **Newcomers bring knowledge** (settlers.json, Claude's call): the Whitlocks a big garden, the Kembles a root cellar,
  the Fosses a meadow and a full larder, the Pells a field, the Merrows and Lathams the August woodpile, the Tuttles a
  rain barrel, the Orcutts a full larder, the Holbrooks a meadow and more hay, Clark Beddows more hay. They do it from
  the start, and others learn it from them.
- **The spring reckoning** stays for lessons from their own troubles (after a winter); the copying moved to looking
  around.
- **On the card**: what they came knowing, what they've learned and from whom, what they're learning ("a little",
  "about half", "nearly") and from whom, and who they're close to.
Not done: the Hales learning from the newcomers (a smith's or a carpenter's ways); knowledge that leaves with a person;
a family that teaches badly, or learns wrong.

## Carrying on as another family (3 Dec, step 51)

The owner, 3 Dec, asked whether the household dying should end the game: "No, not the end of the game. Select to take
over another family. Or role. At some point the game will begin to detach from a feature family and focus more on
building. Possibly utilizing one of the characters as the follow-point and having both game history and real historical
progress influencing their decisions (as well as possibly the decision to NOT follow real historical progress and pave
different paths, for example, building a rail-centric Los Angeles with evolved rails in the 1960's instead of focusing on
building as many freeways...)". Built (succession.gd):
- **The question**: when the last of the household dies the game pauses and the valley asks who the player follows
  now: each family living in a house of its own (not Reed's post), with a line about them, or nobody ("watch the
  valley go on"). Families still camped while their cabins go up can't be followed yet; then the valley asks again
  when one moves in. A save from before, the household dead, is asked when it's loaded.
- **Carrying on**: the family becomes the household: id, name (and its own plural, "the Beddows household"), people,
  buildings (home their cabin; their unfinished buildings are the household's projects), stores (their food as one
  lot), coin, animals. The player's party in the exchange stays "hales" (whoever they are): what the family owed or
  was owed is the household's; what the old household owed or was owed lapses. The families' regard for the household
  starts from how close they were to the family (half the tie, to 50), Reed's too.
- **What the dead leave**: their place stays as a neighbour record of its own (kind "gone"): their buildings, their
  people (drawn as graves by their house), the coin they had; their claim lies abandoned. The family carrying on takes
  in their living animals ("nobody leaves a cow to starve") and their hay, food and firewood, as much as its stores
  hold; the rest stays at the old place. What was agreed with the old household ends with it: Reed's tenth of his
  takings; rent on what it leased out (whoever lives there stays, rent-free, to the end of the lease).
- **Said of the household now**: lines written for the Hales say the household's name ("the Pratts' barn", "Jonas Reed
  asks the Pratts for leave..."); lines about what happened before stay as written (Clark "the drover the Hales turned
  away in the winter of 1824"); who speaks for them is the eldest man living, else the eldest grown woman (the
  township, the school, a family thinking of leaving). The township's choice of who leads becomes the head of the
  household, or the families together, when Abel and Thomas aren't there to lead it.
- **Found on the way**: a family that's become the household "arrived" again from the settlers' list (fixed: Settlers
  .here); the figures in the world were rebuilt over and over in one frame when an id came twice, until the run ran out
  of memory (fixed: compare ids, at most one rebuild a frame); "the cow needs" with three cows (now "the cows need").
Not done: "or role" (taking up a role rather than a family: the store, the school, the valley itself) and the later
game the owner describes, where the game detaches from a family and follows the building of the place, with real and
other histories; see Considering.

## Or a role: Jonas Reed's store (3 Dec, step 52)

The owner, asked what "or role" meant: "yeah that makes sense, taking over Reed's store. In other words if the Hales all
die, taking over and playing from Reed's perspective is an option. Or another future merchant's role (someone who
hasn't entered the game yet, potentially a role we have not yet created within the game.)" Built (succession.gd,
trader.gd):
- **The choice**: Jonas Reed is offered with the families once his post stands (he needs somewhere to live).
- **The data**: his record stays in the neighbours as the store's (kind "trader": its goods, its book, its ledger, its
  terms), so every place the valley deals with the store goes on as before; his people and his buildings become the
  household's (the household's id is his record's id, so his lot is the household's claim). The store's till is the
  household's purse (Trader.till / till_add); the Hales' counter (offers) closes, since he can't trade with himself.
- **Behind the counter**: standing orders kept on the store's record (policy): prices (low 0.85, fair, dear 1.25 of his
  usual prices, on flour, salt, hay and what travellers spend; a family that buys at dear or low prices thinks the less
  or the better of him), credit (cash only; by standing as he kept it; open-handed: twice the limit, refused only below
  10), the wagon from Haldane (half, the usual, half again). Tuned in town.json, trader.policy.
- **His own table**: the family's month kept back (below it the pigs are turned out and the hens go unfed, step 45), and
  above it a month for himself and the animals he took in, from the store's food (what the families sold him), then its
  flour, each morning it has come within a week of that (town.json, trader.policy table_days, table_low_days). Found
  while playing it: kept to a month of his own eating on the 1st, the Hales' pig and hens ate it down by mid-January,
  and the pigs were turned out and fed again day by day with 800 kg of flour on his shelves. And the wagon from Haldane
  said "0 kg of flour" in a month he had flour enough: it names only what it brought now.
- **His store, if not yet built**: when he's followed it's his own project beside the post; finishing it opens it.
- **When Jonas dies**: the store closes that day; when someone carries on, its record keeps him (buried by his post),
  his buildings and his coin. The soak checks that no household is ever in the valley twice.
Not done: another merchant's role, someone who hasn't come yet (later).

## A summer pasture on the high ground (3 Dec, step 53)

The owner, 3 Dec: "On the hay issue...I think we'll set up a pasture in the highlands that gets grazed by the animals for
1827 as families arrive. Perhaps too this could be where the second plot of land comes into play. Wild grass pasture
that eventually becomes agricultural land." Asked where and how: "We should start it in the uplands" and "Summer
pasture." Built (pasture.gd; rules in animals.json, summer_pasture):
- **The proposal**: from 25 April 1827 (each spring to the end of August, once a family has cattle) the head of the
  family with the most cattle and the others propose it. The household answers whether its cattle go up ("Put the
  Hales' cattle up with theirs" / "Keep ours by the house"; changeable in the Animals section); the families' cattle go
  up either way. A household with no cattle isn't asked.
- **Where**: the high ground beyond the road's line (12 m past it, 12 m clear of the road), on the side of the creek
  with the most open grass: the 8 m cells clear of every claim and lot by the public-way gap (10 m) and of buildings,
  the biggest piece that hangs together, at least 3 acres. The gate is the cell nearest the founders' house; the cells
  are kept nearest the gate first (saved, so the pasture doesn't move as claims change). A dashed rust line and stakes
  mark its edge. Lots laid out later and claims redrawn keep off it. The 1827 valley's: 40.2 acres east of the road,
  18.4 t of grass a summer; the owner's game: 31.7 acres, 14.5 t.
- **The season**: up on 15 May, down on 15 October (at dawn). The herd (the household's cattle if they're up, and
  every family's) eats the pasture's grass, the ground nearest the gate first, coming back through June to what has
  grown again; what it can't find there it finds ranging the woods beyond (no harm, as by the houses). Once a summer
  the journal says when it's eaten down; the summer's figures go in the journal when it comes down, and in the Land
  section. Nobody mows the pasture (mowers_keep_off: true): mowing and grazing near the houses keep off it, and a
  stint's spread stops at its edge. The cows in milk come down each evening to be milked (drawn so; milking as before).
- **Minding the herd**: who does it is the owner's call. The plan (repo only, not on the website): Clark Beddows takes
  the role. Until the owner decides, the households with cattle up mind it by turns: each day one sends its youngest
  hand of eight or older for three hours ("Minding the valley's herd on the high ground"); the turns fall by what each
  household's cattle eat (kept in thousandths of a turn, whole numbers). A household turn not taken by the end of the
  day costs a point of regard with each family with cattle up (once a turn), and the journal says so.
- **What the player sees**: the request; the Animals section (where the herd is, the grass standing there, whose turn it
  is, the household's turns, a button to put the cattle up or bring them home); the cow's card ("up on the summer
  pasture with the valley's herd; down each evening to be milked"); a family's card; the Land section; the journal;
  the herd on the high ground, the grazed ground, the edge.
- **Found while playing it**:
  - The families reckoned their haying at 150 kg a stint; on the hillside a stint brings about 70, so they started too
    slowly and stopped at the window with grass still standing. They reckon by the grass where they mow next now
    (Cattle.hay_jobs_today; neighbor_cattle.min_job_kg).
  - The hay that's spare didn't count a calf on the way (Jonas, step 52, sold the Hales' "spare" hay in November and was
    six days short after Bessie's January calf): hay_spare and the winter's outlook count the calves due before the grass.
  - Seven families asked the Hales for hay on 16 September 1827 (the owner's game), each offered the whole spare; lent to
    all, the Hales were left 24 days short. A request is now answered with no more than is spare when it's answered.
  - The long runs caught a loaded game playing on differently: a stint's last sliver of ground "cut" a cell by 0 g in one
    game and not in its loaded twin (a stint stops at its last 10 g now); a family's firewood at exactly nine-tenths of its
    pile tipped a choice differently after a load, because a save kept 15 digits of each figure. Saves keep every digit now
    (JSON full_precision), so a loaded game plays on exactly as the one that saved it.
  - Laying out the pasture took 0.6 s in one hour (each cell's grass looked up afresh); 0.1 to 0.3 s now. The profiled
    long run's copy of the hour had fallen behind (no succession since step 51); it's in step again.
  - Children 8 to 13 have three hours of work a day, so a turn is three hours. Families sent an adult at first (the one
    with the most hours left); light work like this goes to the youngest old enough now, as it does in the household.
- **Measured** (the same game played to 20 September with and without the pasture, every request answered with its
  first option): the owner's game, 1827 (the herd up to 22 head; the pasture eaten down on 29 July, giving the herd 44%
  of its summer): the families made 30.3 t of wild hay with it and 31.9 t without; the grass still standing in their reach
  on 20 September was several times more with it (the Whitcombs 3.6 t to 0.6, the Fosses 3.9 to 0.4, Clark Beddows 3.4
  to 0.4): the grass was there and nobody cut it. The families short of hay are short of hands (Clark alone with three
  head made 3.0 of the 9.4 t he wanted). The 1827 valley, 1828 (13 head, the pasture carrying them 93% of the summer):
  14.9 t with it, 17.2 t without: the high ground it takes is ground some families had been mowing. With the pasture
  mown too (mowers_keep_off false), 17.7 t. So the uplands can feed the herd in summer or give hay for the winter, not
  both: the owner's 1828.
Not done: who minds the herd (the owner's call; the plan is Clark Beddows); the woods' browse running out (the herd is
never short while the woods feed it at no cost); fences; driving the milk cows up and down as work; the adjacent land.

## The cows at the barn, side by side (owner, 4 Dec)

The owner, 4 Dec: "During the winter the cows became a hydra LMFAO! But seriously they were all standing on the same
square and looked like one cow with multiple heads next to the barn." Every housed cow was sent to one point in front
of the barn (or one point by the house without a barn). Now each has a place of her own (main.gd, _sync_animals): in
front of the barn in rows of five, 1.4 m apart, heads to the barn (AnimalView.rest_yaw: which way to stand once there);
without a barn, behind the house, clear of the haystack; a family's cattle behind their cabin, clear of their haystack
and garden, a step of drift by day; a visitor's animals each in a place of their own. Checked with a render
(playthrough_shots.gd -- barnyard): the Hales' four cows and the Whitcombs' three on 20 November 1827.

## The valley so far (24 Dec, step 54)

Owner, 22 Dec: "What I am thinking about is settlement traits that emerge as time passes." 24 Dec, to the plan for
1828: "Which traits?", and of the meadows below, "a community decision unless the Hales turn out to be authoritarian."
Asked whether to build the traits page first and the made-up hills after it: "Yes to both. Go."

- **A page, not a system.** `scripts/simulation/traits.gd` reads the records the game already keeps and writes
  nothing (a check compares the save before and after). `Traits.read(sim)` gives seven kinds in order, each a list of
  dated lines: how it began (founding, the first agreement, who came); how it decides (the trail, the ditch, the
  township, the summer pasture, the schoolroom, and a reading); how it treats people (what was asked and answered,
  leases, Reed's spot, Clark, raisings, strangers, what each family thinks, the count); what it lives on (the road
  and its traffic, the store, hay for coin, hay mown, cattle, trades); what it holds in common (the ways to the
  water, the trail and its mending, the ditch, the school site, the pasture, the schoolroom); what it has been
  through (sickness, floods, deaths, families that left, a household that died out); what it knows, and from whom.
- **Traits are not chosen and give no bonus.** Each line is the history with its date. A kind with nothing on record
  says "Nothing yet."
- **The reading** (`Traits.rule`): the valley decides together (more common matters settled together than apart),
  each to its own, or by "the Hales' say".
- **A count of the household's dealings** (`sim.dealings`, saved). Every answer the household gives is counted where
  the children's tally is written (`Exchange.witness_label`): shared, traded, kept, refused, exploited (hard terms),
  earned. Until now only a child of 6 to 15 kept it, so a household without one kept no record at all. An older save
  takes the fullest tally a child kept. At a succession the count stays with the estate and the next household
  starts its own.
- **"Authoritarian", the test** (rules: `town.json`, `valley_so_far.min_hard_turns`, 3): the hard answers (refused,
  or hard terms) outnumber the open ones (shared, or traded fairly), and there are at least three of them. Keeping to
  themselves counts neither way. Put to the owner with the step; his to change.
- **The first test failed, and why.** It went by the families' regard: more hard turns than good on their records,
  and more families thinking badly of the Hales than well. Played the hardest way to October 1827 (every request
  refused or on hard terms) it read good 28, hard 16, and nobody wary. A family whose regard falls below the floor
  grows discontent and leaves, so the families still here are neutral or better; and the school raising can't be
  declined, which gives every family good turns. Regard can't judge the Hales. The same run shows a gap: **dealing
  hard costs the Hales little today** (the Whitcombs left; the other thirteen families stayed neutral). One for the
  director's openings.
- **The panel.** A wide tile above the twelve ("since 1824 · 16 households · decides together"), its words read once
  a game day; it opens a page of its own, two columns where there's room, with the game paused. The first version, a
  section in the 372 px pane, was too cramped for forty lines.
- **Measured.** 41 lines in the owner's 1827 valley (sixteen households): 1.4 ms to read, 3.9 the first time; the
  tile's words 0.09 ms. Nothing is read per frame. 1,062 checks (47 new). Soaks, each "no problems": a new game
  played open-handed and played hard to October 1827 (`soak.gd -- ways=open|hard save=<name>`), and the 1827 valley
  to October 1828 with round trips.
- **Not done, and known.** Nothing acts on the reading yet (the meadows below will be the first). The journal keeps
  its last 200 lines, so what was only ever a journal line isn't on the page. An old save has no date for when its
  count began. A household that carries on after the Hales starts its count at nought.

## The director, and its first two paths (24 Dec, step 55)

Owner, 24 Dec: "Build deeper memory and options for the game. We need more paths that the family can take." And of a
model to give the game direction: "Something that actually handles how the game progresses." The plan:
`plan-the-director.md`.

- **The director is rules** (`scripts/simulation/director.gd`; numbers in `town.json`, `director`). Once a game week it
  gathers the openings whose rules are met, weighs each (need 3, how the valley reads 1.5, not seen lately 1) and sets
  the first to come forward three days on. One at a time; 28 days between two; five in a year; nothing new found in
  December to February unless the opening says so; nothing within 30 days of a death in the household. **Nothing is
  drawn by chance:** two that weigh the same are settled by the world's seed and the day.
- **An opening** (`openings.gd`) is three things: whether it stands today and what stands behind it; the question;
  what each answer leaves (its effect, the way of dealing for the count of step 54, a mark). It comes forward as a
  request of kind `opening`, so the panel, the saves and the unattended run treat it like any other.
- **Kept with the save** (`sim.director`): the log of its looks (what was open with its weight, what came forward, who
  chose and why; the last 80); the household's **marks**, each choice on a path with its date, shown on The valley
  so far under the kind it belongs to; its **arrangements**, what it is bound to. And `sim.chronicle`: deaths,
  families come and gone, floods, marks, arrangements ended (the last 400 lines), so they never fall off the end of
  the journal. When another household carries on, marks and arrangements stay with the estate; the log is the
  valley's.
- **A hand for the season.** Opens when the household has work waiting (a building with its materials in; hay short
  of the winter's need in haying time; the woodpile under 60 days from September to November), can pay four weeks
  ahead, and a family with three hands of 14 or more, its cabin up, has under 45 days of food (under 18 it asks for
  food outright, as before). 12 hours a week for 12 weeks; paid each week for the hours worked, 2 kg of food an hour
  (the valley's going rate) or 5 cents; or half his keep, which is hard terms. The hours are owed and worked off as
  any hours owed are, by the hand himself. Wages not met end it, and are remembered.
- **A table for travellers.** Opens when 20 have passed on the road in a year and the household has 100 kg of food
  beyond what it keeps by. For coin (12 cents a head: a shilling, what a country house asked) or asking nothing
  (more stop). Each party that stops is one to six; each cover takes 0.8 kg of food, and the party an hour of
  somebody's day (the action `keep_table`); a party nobody had an hour for goes on unfed. Counted with the
  household's dealings once a month. A year on, the director asks whether to keep it.
- **Why the table came second.** The hand never opens in the owner's game: the Hales have food for 469 days and
  hours to spare, so nothing is waiting for hands. A path has to fit the household that is there. The table fits one
  with a surplus and a road.
- **Found on the way.** (1) *A new world wasn't new.* The same unattended run came out two ways. A new world kept
  three things from the game played before it (the game on disk is loaded at start and the new world made over it):
  how foul the water was, and the days the animals were last tended and a pig last butchered. Reset; a check
  compares a new world made over a loaded game with a fresh one, record for record and twenty days on. New-game runs
  made before this (step 54's two among them) carried a trace of whatever was played before. (2) *The family sent
  whoever was free.* The journal had Mercy Whitcomb cutting the firewood Eben was hired to cut. A hand's hours are
  now his own to work (`"only"` on the job; `"hand"` on the debt). (3) *A family with something already asked isn't
  brought forward,* so an opening can fall away in its three days (the Whitcombs offered their bull that week). The
  look says so. (4) A director's record that lacks a key is filled in.
- **Measured.** 1,147 checks (81 for the director and its two paths, 4 for the new world). The owner's 1827 valley
  played on a year with round trips: no problems; the director looked on 16 October 1827 and the table came forward
  on the 19th; kept for coin it fed 227 in the year from 400 lb of food and took $27.24 (hay brought $14.27 in the
  year and a half before). The director takes 0.1% of the simulation's time. A new game played open-handed: on 28
  November 1826 two paths were open at once (the table 4.30, the hand 3.51) and the table came forward. Played hard:
  the hand came forward twice (Eben Whitcomb, 17 November 1826; Jonah Foss, 22 June 1827), for coin only, the
  household having no food to spare, and was declined both times.
- **Not done, and known.** Four of the plan's six openings wait for the owner to strike or add. The hand has no
  tenant-on-shares branch and the table no "leave it to Reed". In the owner's game the director brings one thing in
  a year: thin until there are more paths. The asks with dates of their own (trail, ditch, township) still come on
  their dates. The hard road (families turning to the Pratts) is not built. Seen and not looked into: the food gauge
  fell from 469 days to 125 in a week of November 1827 with the stores unchanged (pigs butchered and pork shared).

## The link to a language model (24 Dec, step 56)

Owner, 24 Dec: "So could we have the director in the game then give an experimental option to link to Ollama to have
it talk to the language model of our choice? I'm thinking a 4B model well-tuned would be a good supplementary piece."

- **Outside the simulation** (`scripts/link/director_link.gd`, a node main adds; the core knows nothing of it). Off
  unless turned on; settings in `settings.cfg` (`director_link`: enabled, address, model).
- **What is asked.** When the director has looked (`sim.director_looked`), the link sends `POST <address>/api/chat`:
  the model by name, `"stream": false`, a JSON schema in `"format"` whose `pick` is one of the ids that look found,
  and two messages. The first is standing instructions (choose only from the list; use only what is given; the words
  in the plain speech of the 1820s, no terms or prices). The second is the brief, about 5,000 characters, all from
  the save: The valley so far, the household and its stores, the last lines of the chronicle, the director's last
  choices, and what is open now with its reasons. The rules' own choice is not told, so the two can be compared.
- **What comes back** goes to `Director.advise()`: taken only if it is one of that look's openings and the opening
  hasn't come forward. Written on the look: who chose, the pick, taken / the same as the rules / too late / not one
  of the openings / no answer, and the milliseconds. The model's words are made plain (one line, no markup, 420
  characters) and shown above the game's own text, marked as a language model's; the terms under them are always the
  game's.
- **The game never waits.** Asked, an opening is held for the answer four days past its day at most
  (`Director.hold`); no answer in twenty seconds lets it go at once.
- **In the Game section:** the box, where Ollama is, the model's name, *Find models* (`GET /api/tags`: the test of
  the link), *Try it now* (asks about today's openings and applies nothing), what it last did, and how the advice
  has gone in this game.
- **Checked against a stand-in** (`tools/ollama_stand_in.py`, `tools/link_check.gd`: 24 checks): the question as
  Ollama wants it; a pick taken and in the save; its words made plain; too slow, a path not offered, not JSON, a
  model the server doesn't have, nothing listening; the hold's four days; off. **Not checked: any model.** I can't
  run Ollama where I work. Nothing here says how a real model chooses or writes, or how long a 4B model takes on the
  Air. The first real test is the owner's.
- **Found on the way.** Someone typing in a text box steered the camera (W, A, S, D are polled): not while a text
  box has the keyboard. The box showed unticked with the link on (seen in the render). A late answer said twice
  overwrote what had been taken.
- **Not done, and known.** The Modelfile for tuning (plan, section 6). At the fastest speeds a slow model's answer
  will often be late; the look says so. Whether the model should write the words or only choose is the owner's
  (plan, question 3).

## The title screen (24 Dec, step 57)

Owner, 24 Dec: "We should probably have an intro screen that gives you the game modes and load/save." Built first as
a card of buttons over the dimmed game. He looked at the pictures: "I mean the games we have for the GameLab have
better intro screens. MurderHockey and Cascades for example. There has to be something like that for Settlement."
Looked at what is public of those (fluidfortune.com/game-labs.html: the title screens of Cascade Crash, Murder
Curling and Timber Rumble; Murder Hockey's and Cascades: World Wandering's are not pictured there), and built again.

- **The pattern, in Settlement's hand.** Theirs: the whole screen; the game's own world behind it; the name large; a
  line of what the game is; a list, the chosen line lit, with what a line holds beside it; the record along the
  bottom. Theirs are arcade titles (thick outlined letters, bright colours). Settlement's is a title of the 1820s:
  the name in a fat-face (the display type of the 1810s and 20s), cream, edged dark, with a gold shade thrown down
  and to the right as a printer shaded the top line of a bill, and a thick-and-thin rule under it; everything else in
  the panels' own type, gold and ink. One thing is added to the game for it: Abril Fatface (TypeTogether, SIL Open
  Font License), `assets/fonts/AbrilFatface-Regular.ttf`, its licence beside it.
- **What is behind it.** The valley of the game on disk as it was left: its season, weather and snow, its buildings
  and animals. The camera turns slowly about the house the family lives in (once round in about five and a half
  minutes), on a long lens (44°) looking down 33°, so the edge of the valley stays out of the picture; the house sits
  to the right of the words. **The light is not the hour's.** A new game begins at six, before sunrise, and the first
  picture of that title was black. Behind the title the valley is under a low sun: eight in the morning before noon,
  four in the afternoon after it. (The owner's "leave the sun alone" was about the game's own sun. That is untouched:
  it is where it was the moment the title goes.) The claims' lines are put away with the panels.
- **The list.** *Continue* (the date, the family, how many at home), or *Begin* where no game has been played.
  *New game* opens a page of the ways to play, each with what it is; choosing one begins it, the game that was being
  played kept first. One way so far (`WAYS` in the script): nothing is listed that can't be played. *Saved games*
  opens a page: Keep this moment (a name typed), the named ones, and the ones the game kept behind a line that shows
  them; a click goes back to one, the game being played kept first as ever. *How to play*: five short paragraphs
  (what the family does by itself, what is the player's to decide, the panel, the mouse, the keys). *Units*. *Quit*
  (saves first). The line under the mouse or holding the keyboard is the gold one: the two are kept the same. Arrows
  and Enter work as well as the mouse; Esc goes back a page, and from the list into the game.
- **Along the bottom** the valley's record, as theirs show a season's: the line of The valley so far (since 1824 ·
  16 households · decides together).
- **When.** At the game's start, out of black. From the game with Esc (when nothing is being placed, drawn or marked
  out, which take Esc first; with a page or somebody's card open, Esc closes that) or the Game section's Menu button. The game waits
  behind it and goes on at the speed it had. The camera glides to the title's view and back to exactly where it was;
  after a new game, or a save whose house is somewhere else, it comes to rest over that house as at a game's start.
- **A view and nothing more.** `scripts/ui/title_screen.gd`, a layer over the panels, made by main. The simulation
  knows nothing of it and nothing in it changes a rule: what it does, the simulation already offered (`save_state`,
  `load_state`, `new_world`, `save_game`). A tool that makes the scene for itself (the unattended run, the
  screenshots) starts straight in: the title comes up only where main is the scene that was run.
- **Sized from the window.** Laid out for 1280 by 720 and scaled to the window, rebuilt when the window changes
  (tried at 1024 by 768 and 1920 by 1080).
- **Checked.** `tools/playthrough_shots.gd -- title`: 32 checks in a window (the mouse and the keys themselves among
  them), 30 without one (`--headless ... -- title dry`, nine seconds). A real start, filmed (`--write-movie`), shows it
  come up out of black over the game on disk.
- **Found on the way.** `homestead_position` is the house the family lives in *now*: the first title turned about
  the first house by the creek while the family lived in the cabin. A see-through fill over its own dark edge reads
  as hollow letters, so the small lines are solid. A line fixed to the bottom of a box that has no size yet lands
  off the screen. A page replaced in the breath it was put up left a call to a button already gone. And a low sun
  shows the lie of the land far better than ten in the morning does.
- **Not done, and known.** No sound: the game has none, and theirs have music. The valley behind the title stands
  still (the game waits); theirs have play going on. Not seen: Murder Hockey's and Cascades: World Wandering's own
  title screens, which aren't public; whatever those have that the three seen don't is not here. The face of the
  name is the owner's to say. The first version's card is gone, not kept as a choice.

## The first ways to play: the flood year, a summer of frost (24 Dec, step 58)

Owner, 24 Dec: "I'm considering scenarios. These were fun things in the earlier SimCity games." Shown the title
screen and asked whether to publish it: "Yes and build the next step." The next step in the order told him was the
first scenarios on the valley, of its own time, with what the simulation has.

- **What a way to play is.** A place and a year to start from, what happens there, a goal with a date, and a measure
  of how it went (`data/rules/scenarios.json`, read by `scripts/simulation/scenarios.gd`). The first on the list is
  the valley from 1824: no goal, no end, the game as it was. A game from before this step is that one.
- **The rule that keeps it honest.** Nothing happens in a way to play that the simulation has no rules for. A way
  changes numbers the simulation already uses (what the wagon carried, the snow lying, how much likelier a wet day
  is, the degrees a month is colder, the days of frost) and names a morning on which the household is looked at. It
  adds no event of its own. Its weather is its own only until that morning; then the valley's own again.
- **What a goal can ask.** The family feeds, warms and waters itself without being told, and comes through a hard
  winter by itself: that was built on purpose (step 45, "They should do SOMETHING"). So "everyone alive" is asked of
  every way, and is not the test. The test is something that is the player's to decide: where the family lives,
  what is planted and how much.
- **The flood year** (1 March to 1 November 1824). Eighteen inches (45 cm) of snow lying on the first morning; from
  March to July a wet day is up to 1.6 times likelier, a heavy one 2.2 times, a great storm 3 times. Goal: every Hale
  alive, and living in a house the creek has not been into. Played by the family itself: the creek bursts its banks
  five times (10 and 12 March, 11 April, 8 May, 25 May); on 25 May the water is in the house, the garden and the
  woodshed; came through in part. With a cabin staked on 20 March on the ground that stands 8.6 m above the banks,
  and the family moved in on 11 May: came through.
- **A summer of frost** (1 March 1824 to 1 April 1825). A year such as 1816 was: each month from March to November
  colder by 1 to 4.5 degrees C (June the most), and a frost on 7 June, 9 July, 21 August and 27 September, which
  takes what the first frost of autumn takes (the tender crops: beans and corn). Goal: every Hale alive, and 200 kg
  (440 lb) brought in from the garden. By itself, on the plan a garden comes with: the beans and corn are killed in
  June, planted again, and killed in July; 60 kg of potatoes; came through in part. With a second garden and every
  bed in potatoes: 240 kg, nothing lost to frost; came through. (Potatoes, then turnips in the same beds: 319 kg.)
- **The measure**, taken once on that morning and kept in the save: who is living of those who began and who died
  when; each thing asked, met or not; days of food, firewood and water in hand; of the animals they came with, which
  are living; what came in from the garden; frosts out of season and the beds they took; how often the creek burst
  its banks; any neighbours who came and how they fared; the count of dealings; and the line of The valley so far.
  Three words for how it went: came through, came through in part, did not come through. It is said in a notice,
  written in the journal and the chronicle, and stays in the Game section. Then the game goes on.
- **Where it shows.** New game on the title screen lists the ways, each with its dates, and under the list what it
  is and what it is to come through it; Continue names a way that has a goal. In the game: a notice the first
  morning; "This game" at the head of the Game section; the Game tile counts the days to go.
- **Tried and set aside: the late start** (the Hales reaching the claim in autumn, the Pratts three days behind).
  It plays well: no hay, the pigs butchered, the Pratts shooting deer all winter. But it is no test. From 1 October
  every Hale comes through by themselves and the cow starves on 28 December whatever is done (the grass is past
  cutting, and nobody has hay to sell in 1824). From 1 September the family makes enough hay by itself. From
  8 September it makes 1,038 kg and loses the cow; asked for two more loads every morning it makes 1,117 kg, loses
  the cow all the same, and eats all four pigs. Nothing the player decides changes how it ends. Not listed.
- **Not built, and why: the hungry winter.** In this valley a winter is only a test where there are neighbours in
  want: whom the Hales feed, and what the valley is by April. That needs a valley with families in it to start from
  (a start record, made by playing the game forward and kept as data), which is the next piece. A fever likewise
  wants a peopled valley.
- **Checked.** 19 new checks (1,166 in all): the list; the plain valley unchanged and unlooked at; each way played
  both ways, as above, to its morning; saved and loaded mid-way; looked at once only; the household dying ends it.
  Unattended runs with round trips, all "no problems": the owner's valley a year on from October 1827, and each way
  played both ways (`soak.gd -- way=<id> [play=cabin | play=hardy,turnips]`). The title screen's checks are now 36
  in a window, 34 without.
- **Found on the way.** A bed's plan set before the garden is dug is lost when it is dug (the beds come with the
  usual plan): the unattended player sets it every morning, and the check after the digging. A litter born during
  the year made "seven of four pigs": the measure counts only the animals that came. The creek bursts its banks in
  an ordinary year too (once or twice): what the flood year adds is the water reaching the house.
- **Not done, and known.** Two ways with a goal, not three. Both are the Hales' first year alone, so the dealings
  and the valley's record have little to say in them. The dates of the floods and frosts are the same every time
  (the weather has its own seed): a second playing knows 25 May is coming. No way yet changes who the family is or
  where the claim lies.

## A valley with families in it to start from, and the hungry winter (24 Dec, step 59)

Owner, 24 Dec, asked "Want me to build the peopled valley and the hungry winter next?": "Yes."

- **A valley to start from.** A way's start may name a record: a game played forward and kept as a file in
  `data/scenarios/`. `new_world` reads it as the world and begins the way in it. `valley_1826.json` is made by
  `soak.gd -- years=3 seed=3 play=settle until=1826-10-01 record=valley_1826`, and is the same file every time (made
  twice and compared, byte for byte). It is one unattended playthrough from 1 March 1824, the door answered by the
  tool's seeded pick, with four things done that are the player's and that the family never does by itself: a root
  cellar (June 1824), a cabin on the high ground (staked 20 March 1825, moved into 18 May; floor 8.6 m above the
  banks), a second garden (May 1825), a barn (April 1826). As it stands at five in the morning of 1 October 1826:
  the four Hales in the cabin, the first homestead empty by the creek; a cow, nine pigs (a sow, four boars, four
  being fattened), the hens; 247 kg of food and 2,486 kg of hay; the Pratts (4) and the Whitcombs (5) on their
  claims, neither thinking well or ill of the Hales, and Jonas Reed at his post; the Ashbys nine days down the road.
  371 KB. It is world data made by a command, not a save (saves are still never committed). Its journal and
  chronicle are the years before, to read.
- **The valley, 1826.** That morning and everything after: no goal, no end. The second way without one.
- **The hungry winter** (1 October 1826 to 1 April 1827). In December, January and February a day's hunting brings
  no deer home, nobody passes on the road, and a foraging trip gives half; those months are 3 degrees C colder and
  November and March 1. For every household alike, the Hales too. Three numbers the simulation already used (the
  chance of a deer, what foraging gives, the chance of a traveller), set by the month in the way's `living` block.
  Goal: every Hale alive, and every family in the valley still in it with nobody dead: those there on 1 October,
  and those who come after (the Ashbys on the 9th, the Whitlocks and the Fosses on 28 March).
- **How the numbers were come to.** The valley feeds itself, as the Hales do, and that was found the long way. With
  a third of the deer, a colder winter and half of every store rotted, every family came through with nobody
  answering the door. So they did with a twentieth of the deer and a fifth of the foraging: a family in want also
  trades firewood and work for flour with whoever passes, and hunts and forages only when its store is low. With no
  deer, no road and foraging at 15% from October on, nobody could be saved: 13 of the 14 neighbours died whatever
  was done, because there is not that much food in the valley. A winter here is lived on hunting (a deer one day in
  three, 25 kg), not on what was laid by. So the way leaves the autumn alone, and every family comes to December
  with what its own work gave it (the Pratts 143 kg, the Whitcombs 170, the Ashbys 107; the Hales 283 with five
  pigs); then for three months it takes away the three things a household lives on.
- **By itself** (nothing answered, nothing sent). The Ashbys are out of food on 3 February, the Whitcombs on the
  6th, the Pratts on the 17th. Daniel Ashby, seven, and Abigail, three, die on 14 February; Josiah and Sarah on the
  19th; all five Whitcombs on the 22nd. The Pratts live, thirteen days without and the weakest of them down to 22 of
  100. The Hales come to April with 13 days of food and five of their nine pigs. Came through in part.
- **Answering the door is not enough.** With every ask answered the open-handed way and nothing else done, the same
  nine die. A family asks the Hales for food only when it can see the Hales have some to spare beyond three weeks
  for themselves (step 45), and through this winter the Hales by themselves keep a week or two in the larder and
  the rest on the hoof. One ask comes, in December, and none after.
- **With the pigs killed for the valley** every family comes to 1 April whole, and none of the nine pigs is living.
  Played five ways, by four players written apart from one another (two in the unattended tool, the pictures' run
  through the panel, the check in the suite): the three younger boars marked on the first morning with the pigs
  being fattened, so that the family kills seven in November's cold (`play=feed`); a pig killed by the button
  whenever the larder is under 25 days in the three months (`play=kill`); the same with nothing answered at all
  (`ways=none play=kill`: the Pratts go thirteen days without, as they do by themselves); the pictures' run, which
  does both; and the check in the suite. The sow and the boar go in every one: by the player's button where the
  player's rule takes any pig, and where it spares them (`play=feed` with the door answered) by the family itself,
  once the Hales are under three days of food (step 45).
- **What carries the valley then** is not one thing, and none of it is new: with food in the Hales' larder the
  families ask and are given (in the pictures' run the Ashbys 95 kg on 14 December, the Pratts on the 26th); pork
  there is no room to keep goes to the neighbours the day a pig is killed; the Hales can keep a hand for the season
  (Eben Whitcomb, fifteen, from 24 November, a path from step 55, until on 12 January they can no longer feed
  him); and on 1 February the Ashbys and the Whitcombs each buy a barrel of flour at Reed's on credit. The margin
  is thin: in that run the Ashbys were out of food on 28 January all the same.
- **The valley or the pigs.** The pork on the hoof on 1 October is about 550 kg. A housed pig eats 1.5 kg of the
  family's food a day, so a sow and a boar kept from December to February cost 270 kg, about what the Ashbys eat in
  those months. One run kept the pair (the door unanswered, food sent by deals): the Whitcombs died. No run kept
  both. Whether a careful player can is not known, and is the question the way leaves open.
- **Hard-handed** (hard terms for the old cabin, asks refused): the Pratts and the Whitcombs leave the valley and
  the Ashbys die.
- **What the game says while it happens.** The day a family has nothing left to eat it is said: a line in the
  journal and a notice ("Word comes up the creek: the Ashbys have nothing left to eat."), once, and not again until
  they have been three days fed. Before this step a neighbour's hunger went unsaid until someone died of it; the
  Neighbors section did show "short of food" beside the family. The measure now tells each family ("The Whitcombs:
  none living (Caleb, Mercy, Eben, Patience, Asa died)."), those who came after the first morning too.
- **The title screen.** Five ways on the New game page. Under the list there was no room left for what a way is:
  the hungry winter's ran off the bottom of the screen, over the valley's record. It is now in a well beside the
  list, level with the first line: its dates, what it is, what it is to come through it. In a window too narrow to
  have anything beside the list it is under it, as before. This is a change to how the title screen looks, and the
  owner judges that by eye: he is shown the picture before the site carries one.
- **Found on the way.** (1) A neighbour family with nobody living went on being counted hungry and ill-disposed
  every morning, and in time "packed its wagon and left", abandoning its claim and offering it to the Hales for
  sale. The day the last of them dies its record is now closed as the Hales' own is when another family carries on
  (step 51): `died_out`, the claim with nobody on it, debts and asks lapsed, its people buried by their house; the
  valley's page and the measure say they died, not that they left; a newcomer lodging in their cabin pays rent to
  nobody. (2) A new game begun after another counted that game's floods, dealings and families as its own
  beginning: the stock is now taken once the world is made. Caught by making the record twice and comparing; it
  would have made a flood year begun from the title screen count floods that were never in it. (3) When the
  people's figures were made again, the travellers' on the road were freed with them but still pointed at; the
  pictures' run, which steps months between frames, crashed on it. (4) A pig's card called every male a barrow.
  (5) Two faults in the tools: the unattended player went on acting while a round trip was being played out (the
  loaded copy has no player, so the two games differed, and it was reported as a save that does not hold
  everything); and the title check for "no game yet" had been passing by the accident of which game was played
  just before it.
- **Checked.** 22 new checks, 1,188 in all: the record begun twice is the same valley twice; a new game after it
  takes nothing from it; the hungry winter's numbers by the month; saved and loaded in December; played by itself
  to 1 April (nine dead in two families, the family that came later counted with the rest, the dead not said to
  have left, the day each family ran out said in the journal and as a notice); and played with the door answered
  and five pigs killed in the winter (every family whole, no pig living). Unattended runs with round trips, all "no
  problems" (ten): the owner's valley a year on from October 1827; the hungry winter by itself, answered
  open-handedly, answered hard, with the pigs killed three ways, and with the sow kept; the valley of 1826 for a
  year; and the winter by itself played on to March 1828 with two families dead in it. The title screen: 44 checks in a window, 39 without. The
  pictures: `playthrough_shots.gd -- hungry`.
- **Not done, and known.** One record, and its families' regard for the Hales is an accident of seed 3. The same
  weather every time, as in the other ways. To kill a pig the player has one button, which takes them in the game's
  own order (the roles decide which are spared). The Ashbys' cow and bull starve on 4 January in every run, lodged
  or not: they bring 300 kg of hay and borrow 350, and nobody in the valley has hay to spare by then. Laying out
  the township takes about 1.7 seconds in one go, on the day the plan is answered, or on 28 March 1827 if it never
  was: a stall that was already there and was first measured here. A fever is not built.

## A rule for sickness, with its switch (24 Dec, step 60)

Owner, 24 Dec, asked "Want me to start on the land round the valley next?": "Yes. And a rule for sickness should be
written." And while it was being built: "We should probably make sickness a rule that can be turned on and off."

- **What there was.** One sickness, the flux, which comes from the water. Nobody could take anything from anybody.
  Step 59 left "a fever" unbuilt for that reason: it needed a rule, not a number.
- **The rule** (`data/rules/sickness.json`, `scripts/simulation/sickness.gd`). A sickness is caught from somebody.
  It never starts in the valley by itself. It shows some days after it is taken, and can be passed on from the day
  before it shows; it runs its days and takes a toll on health each day; and whoever comes through it is safe from
  it for good. The sicknesses are data, a list; the rule is the same for any of them.
- **One sickness to begin with: the canker rash**, which is what Vermont called scarlet fever. A sore throat, a
  fever, a red rash; a child's sickness mostly. It shows 2 to 5 days after it is taken and lasts 7 to 11. How hard
  it takes somebody is settled the morning it shows: lightly (45 in 100), plainly (38), badly (13), very badly (4),
  which is 20, 45, 80 or 125 of the 100 that health is counted in, for a child of three to nine who is nursed; a
  little more for the very young, less for the older, and a third as much again for anybody nobody is nursing. So
  of nursed children of three to nine in full health about one in twenty-five dies (those it takes very badly);
  the older and the grown come through even that if they are nursed and were well; and more die of the unnursed,
  the very young and the hungry. Gallup's Sketches of Epidemic Diseases in the State of Vermont (1815) gives a Dr. Bowen's count for
  Reading in 1803 and 1804: about two hundred cases, ten of them fatal. One in twenty.
- **Who has had it already.** Everybody in the valley either had it where they lived before or did not: settled once
  for each person by the age they were when they came (nobody under three; 4 in 100 at three to five, 12 at six to
  nine, a quarter at ten to fifteen, 4 in 10 of the grown, half of those over thirty). These shares are the game's
  estimate for hill towns where it came through at intervals of years. Of the Hales, Abel and Thomas have had it;
  Martha and Ruth have not. Of the fourteen people of the 1826 valley, six have.
- **The country below.** On the first of a month it may begin to go about in the towns below (4 in 100 in the cold
  months, down to 1 in 200 in summer: about one winter in four), for 60 to 150 days. Word comes up the road, as a
  notice that says who of the household has had it, and word again when it has burned out. Only while it is abroad
  can it come into the valley.
- **How it comes: with people who stop.** A family come to settle (1 in 5 has one of its own coming down with it);
  a party fed at the household's table, lodged, or met at the door; a passer a family trades with on the road; a
  party stopped at the trading post, and when that is an emigrant family's wagon, the children of the houses near
  the post are among its children. A party on the road carries it 12 times in 100 (an emigrant family's wagon 24),
  which is set high on purpose: it stands for all the valley's dealings with the towns below while the sickness is
  there, of which the parties on the road are the part the game counts. Then each person near them takes it or
  not, by the hours and by age.
- **How it passes.** In the house, 12 in 100 a day for a child who has not had it (a quarter of that for the grown).
  Anywhere people of different houses are together, 4 in 100 for each hour: the schoolroom (four hours, everybody
  in it); the children of houses within 300 m of each other, an hour and a half a day; a day's work at another
  house, either way; a night watching by a sickbed; the store's counter.
- **What can be done is what could be done then.**
  *Nursing.* Somebody well of the house, fourteen or older, the women first as it was: three hours a day for each of
  the sick, off their own working day (for a neighbour family too: their day's work is the less). The worst off are
  seen to first. Who is left over goes unnursed.
  *Watching.* Neighbours watched at night with each other's sick. A family with two down, or one badly, asks the
  household for a watcher: four nights of three hours, of Abel or of Martha, and the card says which of them has
  had it. Sent: the family thinks the better of the Hales (+4) and the watcher is three hours short the next day,
  and may take it if they have not had it. Declined: the less (-3). When the household's own are down, a family
  that thinks well of it (+5 or more) sends somebody unasked.
  *Keeping to ourselves.* When it is first in the valley and somebody of the household can still take it, the
  household is asked once: keep to ourselves until it has passed, or carry on. Kept to itself, its children stay
  from school, from the other children and from the wagons at the post; no travellers are fed at the table; work
  owed either way waits (and nobody is made late by the wait); nobody is sent to watch, and a family that would
  have asked thinks the less of the Hales (-2). It can be shut or opened at any time in the Game section while a
  sickness is abroad or in the valley, and opens by itself when it is neither.
  *The school* keeps through it, the sick at home, until a quarter of the scholars are down at once; then it is
  broken up until the valley is clear. It does not keep on a day the teacher is down.
- **The switch** (owner). In the Game section: "Sickness passes from person to person", with how it stands under it.
  Saved with each game. On in a new game in the two ways without a goal (the valley from 1824, and from 1826). Off
  in a game saved before this step, so a game being played goes on as it was until its player says otherwise; and
  off in the three ways with a goal, because what they ask was measured without it (`"sickness": "off"` in
  `scenarios.json`). Switched off in the middle of an outbreak: those down with it are well, nobody is coming down,
  the cards are put away, the school keeps; the dead stay dead. Off, the rule does nothing at all, and that was
  measured (below).
- **Luck, and who people are.** Nothing in the rule draws on the simulation's own run of chances, so switching it on
  moves nothing else. Who has had it before they came is settled by the world's seed: they are the same people in
  every game. What happens (when it is abroad, who carries it, who takes it, how hard) is settled by the day, the
  people and the game's luck, a number kept in the save. An unattended run uses the world's seed for it and plays
  the same every time; in that world nothing is abroad until October 1830. **A game a person starts is given its
  own luck**, so sickness comes differently from one game to the next, though the weather and the families do not.
  This is Claude's call and the owner's to overrule: it answers for sickness alone a question that is still open
  for the weather.
- **To try it.** Since it may be years before word comes, the Game section has a button, shown while nothing is
  about: "Let it go about below". Word comes up the road that day, as it would by itself; whether it comes into the
  valley is as it would be. SimCity's menu of disasters did the same for its fires and floods.
- **Measured: off, it is not there.** Three unattended runs that were made before the rule were made again with it
  off, and ended at the same fingerprint: the owner's valley a year on from October 1827, and the hungry winter by
  itself and with the pigs killed. The valley's record was made again with the rule off and is the committed file
  but for the rule's own empty entry. With the rule on and nobody sick, three weeks of October 1826 are the same
  three weeks as with it off (a check in the suite).
- **Measured: on.** *The tool's own game* (the world's seed for luck): the valley from March 1824 to October 1828,
  the road in the valley 798 times (432 parties at the post, 230 trades on the road, 108 at the table, 13 families,
  15 at the door or lodged): no word, no sickness, no problems. *Twelve games of two years from the valley of 1826,
  each with its own luck:* in seven no word ever came; in five it did, nine times in all; in four of those it came
  into the valley, five outbreaks, of 8, 15, 16, 22 and 24 people in 4 to 10 houses (the four that had ended by
  the last day lasted six to twelve weeks); one died, a boy of seven, in the outbreak of 24, which went through the
  school in its winter term (with 6 of the 21 scholars down it broke up on the sixth day). 1 of 85. *Twenty games chosen because it is abroad in their
  first winter*, played to May 1827, when the valley is four or five houses: it came in during that first season
  in eight, one to five people each time, and nobody died.
- **The pictures' game** (luck 97, the valley of 1826; one of the eight). Word comes on 1 December 1826. On 11
  January Lydia Pratt, nine, has it: an emigrant family's wagon had stopped at the post. The household carries on.
  On the 13th Ruth has it, and Martha nurses her; on the 17th Martha has it, lightly; Abel nurses them both, and
  Jonas Reed, who thinks well of the Hales, comes unasked to watch four nights. All three are over it by the 28th;
  on 6 February the valley is clear. In March a peddler trading with the Ashbys brings it again: Daniel and
  Abigail, then two of the Whitlocks, who had come on the 28th; each family asks for a watcher, and Abel, who has
  had it, goes both times. Seven took it in the two; nobody died.
- **Found on the way.** A game saved and loaded played on the same, but the same game saved twice was not the same
  text (a whole number written by the game and one read back from a file are written differently): the rule's
  counts are made whole again on loading, as the ways' are. The valley's page counted "Fell ill with the canker
  rash" as an illness named "Fell ill with the canker rash". A person watching at one house was offered again for
  the next.
- **Checked.** 48 new checks, 1,236 in all: where a game begins with the rule on and off; a game from before it;
  the same people whenever it is switched on; a game's own luck; on with nobody sick it moves nothing; none comes
  when none is abroad; word; a party carrying it; a family; the day before it shows; the morning it shows; the
  card; nursing and its hours; a day's toll, nursed and not; in the house; nobody to nurse; a neighbour who comes
  unasked; over it and safe; the valley clear and the record; play with the door shut and open; a day's work; a
  watcher asked for, sent, declined; the door shut on one who asks; the schoolroom, and its breaking up; saved and
  loaded in the middle of it; a death; switched off, and on again. Unattended, all "no problems": the three above
  with their fingerprints; the plain valley for 4.6 years with 19 round trips; a game with two outbreaks (luck 9)
  with 8 round trips, one of them in the middle of the first. The title screen: 39 checks, none failed. The
  pictures: `playthrough_shots.gd -- sickness luck=97`.
- **Not done, and known.** One sickness. The numbers are estimates, and the two that matter most (how often it is
  abroad, how often a party carries it) are set for the game, not from a source. Neighbour families do not watch
  with each other, only with the Hales and the Hales with them. Nothing is done for the sick but nursing: no
  doctor, no remedy. The schoolroom breaks up by a count, not by anybody's decision. A traveller is still let in at
  the door by the player's own answer while the household keeps to itself. The three ways with a goal start with it
  off; whether the hungry winter should have a fever in it is the owner's to say. In a tool's game (and so in the
  valley's record, the tests and the pictures of earlier steps) nothing is abroad before October 1830.
- **How often it comes: the owner's answer** (25 Dec, asked whether it is too seldom, about right or too often):
  "I think that's probably about right. Won't know without playing the scenario." So the numbers stand as built
  until he has played it; the question stays open on the tree with his answer.

## The country round the valley (25 Dec, step 61)

Owner, 24 Dec, asked "Want me to start on the land round the valley next, from the 1828 plan?": "Yes." The plan
(`docs/plan-1828-the-country.md`, section 9): "The country. The region record (nine zones and the sketch). The land
drawn beyond the valley's edge, plainly: ground and woods. A map in the side panel. Nothing to do out there yet."
And of the hills, the same day: "Yes make up the hills. However using real terrain should be a future feature and we
have shown the path with Open Street Maps."

- **What there was.** One zone, 768 m square, and the world ended at its edge: the view stopped there, and beyond
  the last hillside was sky. The creek had 32 km² of hills above it as a number; people came "up from the river
  towns" and wagons from Haldane, and none of it was anywhere.
- **The region record** (`data/world/region.json`). Nine zones now: the valley (`status: settled`) and eight of
  land round it (`unsettled`), each 768 m, with the ids the 1955 pack had already given them. And a new entry,
  `country`: the numbers of the land's shape, the woods, and a sketch of what lies beyond the nine squares in
  kilometres east and south of the valley's middle: the creek to its head (6 km north) and to the river (7 km
  south), the line of its watershed (the 32 km² `creek.json` has always turned into flow: the line encloses
  32.0), the river, the road's line to its two ends, and ten places the game already speaks of, each with a
  distance and a way to it. `scripts/simulation/country.gd` reads it (static functions on the simulation).
- **The land's shape** (`terrain.gd`, `setup_country`). Inside the zone nothing is used of it: the valley's ground is
  what it was to the last digit (a check compares 3,721 points with a terrain that has no country, the edges among
  them; the required soak ends at the fingerprint it had). Beyond the edge the same valley carries on, and over 150 m
  the country's own shape takes hold:
  - *The hills ease into uplands.* In the valley the hillsides climb at one slope for ever (9 in 100), which a
    kilometre out would be a wall 127 m high. Beyond the edge the slope eases off (it has run its course in about
    900 m) and broad hills and hollows come in over it (26 m either way), with the ground rising a little to the
    north. A kilometre west of the creek the land stands at 96 m. The nine squares run from -12 m to 121 m.
  - *The creek's general line bends*: 120 m east going north, 140 m west going south, each over the 768 m of a
    square. Its windings go on as in the valley, and its bed keeps the same fall (23 m across the nine squares).
    Far from the creek the land is measured from the general line, not from each winding (which in the valley
    leaves ribs up the hillsides that would grow with distance).
  - *The floor by the reach.* North of the valley a flat (the floor 78 m either side of the creek, against 34 in
    the valley) and then the floor closing in toward the narrows (20 m). South, a narrow quick reach, and then the
    meadows below: the floor 204 m either side, rising only 1 in 100, so that a hundred metres from the creek the
    ground is a metre above the banks. These are the places the plan's later steps are for (the beaver meadow and
    the ditch head above; the mill seat and the meadows below). Nothing is at any of them yet.
- **Drawn plainly** (`scripts/world/country_view.gd`): the ground of the eight squares in 16 m squares, with 2 m
  squares (the valley's own) in a ring round the valley, so the two meet with no gap, and along the creek, so its
  channel and banks are drawn (the first try drew the far creek as a row of puddles: a channel 3.5 m wide does not
  show on a 16 m grid). Where a fine square lies against a coarse one its edge is kept straight between the coarse
  square's corners. 9,520 trees stand on the hillsides (24 to the hectare, one in ten on the floor), none in the
  valley, which has its own, each one counted. The creek goes on above and below at the valley's level, frozen
  when it is frozen; the road goes on from the two ends of the valley's own once that is cut, keeping to the foot
  of the hill above the ground the creek floods, laid on the ground as it is drawn. Snow whitens it with the
  valley. It is built once when the game starts (1.1 s on the workspace's two slow cores).
- **And land beyond the nine squares, as far as the haze** (not in the plan). Drawing eight squares only moved the
  world's edge 768 m further off: drawn back, the view showed the country as a table with sky beyond its rim. So the
  ground goes on another 2.5 km each way in 64 m squares, with no trees (the hillsides a darker green for their
  woods). Nothing is ever done out there. It is so that the view never comes to an edge.
- **The view.** With the land drawn the view may move out over the eight squares and draw back to 950 m (460
  before). Up to the old furthest view fair-weather haze is exactly as it was; past it the haze thins as the view
  draws back, or the country would be lost in it. A box in the Game section, "Draw the land round the valley"
  (kept with the settings), turns it off: then the view keeps to the valley as before.
- **What it costs to draw.** 271,394 triangles and 5 draws more (108,144 of ground, nearly all the rest the trees). The plan
  says "the frame time on the MacBook Air is measured before and after the land beyond is drawn": that can only be
  done on the MacBook Air, so the Game section has a button, "Measure the drawing", which takes six seconds from
  where the view is (three with the land hidden, three with it drawn, the frame rate let run free) and says both.
  Here there is no graphics card: the workspace draws in software on two cores, half a second to a frame. Two
  runs gave, without the land and with it: from the house 503 and 555 ms a frame, then 566 and 658; drawn back as
  far as the view went before, 481 and 590, then 588 and 617; drawn back as far as it goes now, 281 and 413, then
  289 and 520. The two runs differ from each other by as much as the land costs. They are no guide to a real
  machine, and are not offered as one.
- **The map** (`scripts/ui/country_map.gd`, in the Land section under the claim's own lines and buttons). Two
  scales. *Round the valley*: the nine squares, the creek, the valley floor by the reach, the road, the houses
  (the Hales' in gold), with what lies up the creek and down it. *To the river*: the watershed's line, the creek
  from its head to the river, the road to Carrow and to Haldane (dashed until the valley's is cut), the nine squares
  small. Under it, in words: the squares; the creek, where it rises and comes out and what it drains; the places
  beyond the map. Nothing on it can be pressed yet.
- **Names.** The creek has no name in the game and the record gives it none ("the creek"). The river's and the
  county's are wanted too. Haldane and Carrow are still placeholders. All the owner's to give.
- **Nothing happens out there, and nothing is saved of it.** No record is in any square but the valley. A save
  holds nothing new: the country is in the region record, so a game saved before step 61 loads into it and plays
  on from where it was.
- **Checks.** 1,236 to 1,255 (`test_country`, 19). The required soak (from the 1827 save, a year, seed 3, round
  trips): "no problems", fingerprint `fcf80f092a6cc8310e729f69c4a3708c`, as before step 61. The hungry winter, run
  at the step 60 commit and again at this one, ends the same both ways: `way=hungry_winter years=0.52 seed=3
  ways=none roundtrip` at `95e31145e254b6890ea4efe96f5dc637`, and `... ways=open play=kill roundtrip` at
  `d0ce0acaa115d2005d6efb8e54c7c0d4`. And the drawing's own
  checks, which need the scene: `playthrough_shots.gd -- country dry` (17, "0 failed"): no place in the far ground
  has two heights; no fine edge hangs off a coarse one (the check fails when the straightening is taken out); the
  ring has the valley's heights along its edge; the road lies on the drawn ground; the woods keep out of the
  valley and the creek; the view's bounds with the land drawn and not; the map and the box.
- **What looking caught.** (1) The far creek as a row of puddles, above. (2) The far road and the far trees drawn
  inside out: the road could not be seen at all, and the trees were black. Wound the right way. (3) The far road
  under the drawn ground wherever a coarse square stood above the true ground: laid on the ground as drawn. (4) The
  edge of the nine squares, above. (5) Under snow at midday on a clear day the land is one white from the door to
  the skyline and the hills cannot be made out. That is the valley's own snow, carried on; left as it is, and the
  picture of the country under snow is taken at three in the afternoon. (6) The map did not fit the panel at the
  pictures' size (the open section has 200 px of room at 1280 by 720): it is under the claim's lines, and scrolled
  to; on a bigger window it is all there.
- **Left for later.** Travellers still come into being at the valley's edge and go out of being at the other:
  the road beyond is scenery. The far trees are not felled and nothing grows out there. The squares have names
  and nothing in them: the sites come next (the plan's next step). Real ground instead of made-up hills is a
  future feature (owner), and the region record made for these hills is the one real ground would fill.

## The sites in the country, and finding them (31 Dec, step 62)

Owner, 31 Dec, asked "Want me to go on to the next step of the plan, the sites in the land and how they're found?":
"Yes." The plan (`docs/plan-1828-the-country.md`, sections 4 and 5; its step "Sites, and finding them. The eight
sites in the land; the three levels of knowing; found by the way, by report and on purpose."). And from section 5:
"Nothing is found for you, and nothing is on the map that no one has seen or heard of."

- **The sites** (`data/world/region.json`, `country.sites`; read by `scripts/simulation/finding.gd`). Seven in the
  land and one beyond it: the mill seat and the meadows below (down the creek), the spring and the pine stand (the
  east hills), the ledge and the sugar bush (the west), the ditch head (up the creek), and beyond the nine squares
  the narrows. Each has how it is spoken of before anyone has stood there (a rumour), what it is once seen, and
  what it could become. **The plan's eighth in the land, the beaver meadow, is left out**: the owner, 24 Dec,
  "Beavers...wait a little longer." The flat it would lie on is there (step 61), with nothing said of it.
- **True to the ground.** The mill seat is the quick reach itself: the creek falls 3.0 m in its 300 m and the floor
  is no wider than in the valley. The meadows below are the flats the land already has: 33.9 acres lie within 2 m
  of the height of the banks (the plan: "thirty acres or so"). The spring stands 53 m above the first house. The
  ledge is the steepest ground on the west ridge (38 in 100). A check holds each to its ground.
- **The ditch head is not quite where the plan drew it for what it was to do.** The creek falls 1 in 100 and the
  houses stand 8 to 18 m above its banks, so a ditch falling 1 in 1,000 has to start a long way up. From the top
  of the next square up (where the site is put) it comes into the valley 8.4 m above the banks: it reaches the
  Hales' ground and not the higher houses; for the highest it would have to be taken off another 1.25 km up, which
  is at the narrows. So the measured ditch head gives what the plan asked of it, "a list of whose land it could
  reach", and the list is short. That is the land's answer, not a number chosen.
- **Three levels of knowing** (the plan's): heard of (a rumour with a direction), seen (somebody from the valley
  has stood there), measured (only a measured site has figures). **What is known is the valley's, not the
  household's**: a neighbour's child minding the herd who comes on the spring has found it for everybody. Claude's
  call; the plan says "somebody from the valley".
- **By the way.** Each time the work is done there is a chance of coming on a site within its reach: a turn
  minding the herd (the spring), a day's hunting (any of the hill sites, the meadows, the mill seat), mowing within
  320 m of the mill seat (the mill seat). One thing in a day. The households' own work and the neighbours' both
  count. **The first numbers were far too generous**: at 2 in 100 a hunt, every place in the land had been come on
  within fourteen months (162 hunts), and there was nothing left to send anybody for. They are about a seventh of
  that now. Three years in the valley of 1826 with nobody sent: the mowers see the mill seat the first July, the
  herd's minder the spring that August, hunters the pine stand, the meadows and the ledge in the winter after (November to February), and the
  sugar bush is still unseen (509 hunts, 471 turns with the herd, 1,325 mowings).
- **By report.** A traveller who stops may speak of the country he came through: at Reed's (4 in 100), at the
  household's table (15), taken in at the door (25), and a family come to settle (60). Who knows what: anybody
  going up the road has come past the meadows and the quick reach; a drover looks at grass; a trapper knows the
  hills; a party coming down from the pass knows nothing of the land below. The narrows is known of by report from
  the first day: "a place people know".
- **The ditch head is only an idea until the families have talked of a ditch.** From the day of that talk it is a
  place heard of ("somewhere up the creek, a place high enough to take the ditch off"), and a day up the creek
  finds it. Before the talk a day up the creek finds the narrows and no ditch head.
- **On purpose.** Land, The country: "Send someone to look", four ways (up the creek, down it, the east hills,
  the west). A grown member of the household, a whole day (ten hours: all of a grown person's day), and the work
  that day doesn't do. Whoever is free first thing goes; it can be called off until somebody has set out. A day
  that way finds everything that lies that way (Claude's call: the cost is the day). A wet day slows a walker as
  it slows all work. The one gone is out in the land, where he can be seen.
- **Measured.** Once a surveyor lives in the valley (Ira Dunning comes on 30 May 1827), a place that has been seen
  can be measured: asked one day, done toward evening the next, one place at a time, and the household owes his
  family eight hours of work (the debts the valley already keeps). The figures are worked out from the ground
  wherever the ground can say (the fall of the reach, the meadows' acres, the spring's height above the house,
  whose ground a ditch would reach) and are the record's where it can't (the ledge's face, the number of maples).
  If he has left the valley before the day, it is not done and nothing is owed.
- **Nothing is found for the player.** The list never says how many places there are, and ends "What else is out
  there nobody in the valley knows" even when everything has been seen. The map shows a place seen as a mark with
  its name, a measured one ringed, a rumour as a question mark in the middle of the square it is said to lie in,
  and nothing of a place nobody has heard of. In the view a cairn stands where somebody has stood, and a
  surveyor's stake beside it once it is measured.
- **The valley plays as it did.** Finding by the way and by report goes by the world's seed and the day (as
  visitors and sickness do), never by the simulation's own run of chances, and changes nothing but what is known
  and what is written of it (the journal, the notices, a line in the life of one of the household who saw
  something). Measured: four unattended games made at the commit before this step and again after it, with the
  chances at nothing, end the same in every part but the new record (the valley of 1826 for 1.2 years; a new
  world for 2; the hungry winter; a year from a save made before the step). With the chances on, the parts that
  differ are the new record, the notices and the journal or the household's own histories, and nothing else.
  Sending somebody is the player's own act and does change the day.
- **A game saved before this step** begins knowing from the day it is loaded (the plan: "from the day the step
  lands"): the narrows by report, and the ditch head the next morning if the families have talked.
- **The valley so far** gains its lines under "What it knows, and from whom": each place, the day it was heard of,
  first seen or measured.
- **Checks.** 1,255 to 1,295 (`test_finding`, 40). The Land section's own, which need the scene:
  `playthrough_shots.gd -- sites dry` (11, "0 failed"). `soak.gd` gains `finding=off|rate:N`, `look=up,down,east,west`,
  `measure`, `label=` and `against=` (which parts of two runs' ends differ).
- **The required soak's save is gone.** `pasture_1827.json` (the owner's game of 11 December 1826 played on to
  October 1827) was in the workspace that was replaced, and the fingerprint `fcf80f09...` cannot be made again.
  What replaces it can be made from the repository alone: the same command run at the commit before a change and
  at the commit after (`git worktree`), and the parts compared (`label=`, `against=`). CLAUDE.md says so now.
- **What looking caught.** (1) The pace, above. (2) The day the pictures' game first sent Abel out it rained hard:
  the looking ran into the next morning. True to the rules; the picture is of a fair day four days later. (3)
  The card said "just below the valley" twice over. (4) On the map the sites' names ran over the squares' names:
  they stand on a dark ground now. (5) The journal's first wording had a freight wagon speaking. (6) **A correction
  to step 61**: I wrote that the game had never named the creek. The valley's own record in `region.json` has
  been called "Hale's Creek" since November; nothing shows it. So there is a name on file, and it is the owner's
  to confirm or change.
- **Two checks that leaned on the lost save.** The title's check (`playthrough_shots.gd -- title dry`) started
  from `pasture_1827.json` and could not be run. With no saved game named it now makes a game of its own to stand
  behind the title (the valley of 1826, three days in). Run over another saved game it failed once, at the step
  before this one as well: it asked for a sun of 0.5 behind the title by night, and the title keeps the night's own
  weather, so a wet night gives 0.45. It now asks for as much daylight as that night's weather gives. The link's
  check (`link_check.gd`) passes over a save made by the soak tool (`from=`), 24 and none failed.
- **On the site.** `log/step-62.html`, with six pictures from `playthrough_shots.gd -- sites` (shots 271 to 276:
  the map by June with nobody sent; the map after four days of looking; Abel out in the land below the valley;
  the card when he is back; the list; the mill seat measured). The picture of Abel was taken again from another
  side: in the first a tree of the far land stood against the lens and leaned half across the frame (a near tree
  under a camera tipped down; the trees themselves stand straight). The decision tree's page for the land had
  grown to 10.7 tablet screens, so the sites have a page of their own (`decisions/the-sites-in-the-country.html`);
  the plan's second page had reached 9.0, so its section 5 went to the first. On the home page two lines that had
  stood twice since step 58 are single again. 195 pages, `check_site.py` 0 problems.
- **Left for later, or the owner's.** Nothing can be done with a site (the plan's next step: the meadows below).
  **The land itself is open to the eye from the first day**: a player can draw the view back and see the wide
  flats below before anybody in the valley has heard of them, and the map's green band shows the floor widening.
  Whether the land should be hidden until somebody has seen it is his to say. The valley of 1826's record begins
  knowing nothing of the country though three years were lived in it: it could be made again to carry what those
  years would have found. The sites are not drawn as things (the ledge is a steep hillside like any other; the
  pine stand is the same trees). A report never says who among the families heard it. Only the household can
  send somebody to look, and only the household can ask for measuring.

## The valley of 1826 made again, and the meadows below (1 Jan 2027, step 63)

Owner, 1 Jan, to the two questions left with step 62 and the offer to go on: "yeah add the meadows and I think we
have to remake." (And of the old road map of Los Angeles he had sent the night before: "the map is from 1931.")

- **The valley of 1826, made again.** Its record was made at step 59, before there were sites, so the two ways that
  start from it (the peopled valley, the hungry winter) began knowing only the narrows, though the valley had been
  lived in since 1824. Made again by the same command (`soak.gd -- years=3 seed=3 play=settle until=1826-10-01
  record=valley_1826`), twice, the two files the same byte for byte. **It differs from the old record in one part,
  what is known of the country**: the narrows from the first, word of the mill seat (Amos Whitlock, by the fire,
  5 May 1824) and of the meadows below (Silas Merrow, by the fire, 16 October 1824). Nobody has seen either. That is
  what three years found: two travellers taken in, and no hunter or mower who came on anything.
- **The record carries nothing of the rule for sickness.** The first run of the command also wrote the rule's own
  record and, on every person, what they had had before they came: the rule (step 60) is on in a tool's game. A way
  says for itself whether the rule is on, and settles who had what when it begins, so the record's writer now leaves
  both out, as the first record (made before there was a rule) had neither.
- **The two ways play as they did.** Six unattended runs from the old record and the same six from the new
  (the valley for fourteen months, the hungry winter with nobody answering the door and with the pigs killed and
  the door open; each with finding off and on, all with round trips): every one ends "no problems", and each
  differs from its twin in `country_known` and nothing else. The hungry winter is still a test: not met by the
  family alone, met by the player who kills the pigs and gives.
- **Two checks moved with it.** The check that finding changes nothing else (forty-five days played twice) found
  its two places by report in October 1826; the valley now knows those from the start, so both of its games begin
  from a valley that has heard of nothing. And the Land section's own check now expects three rumours at first.
  New: the valley of 1826 begins knowing what its three years found; its record carries that and nothing of the
  rule for sickness. 1,295 to 1,297.

### The meadows below

From the plan for 1828, section 6: "Mow or pasture the meadows below. This is the hay answer. Whose they are is your
first political question (29 Nov): common, shares, or first to stake." And the owner's answer of 24 Dec: "The meadows
below should be a community decision unless the Hales turn out to be authoritarian." The plan gave the step one
line ("Hay and pasture off the home zone, and whose they are"), so most of what follows is my reading, and his to
change. The rules and numbers are in `data/rules/town.json`, `meadows`; the code is `scripts/simulation/meadows.gd`.

- **When the question comes.** Once somebody from the valley has stood in the meadows (seen, not only heard of);
  there are at least two other families; and the valley has a reason to want hay ground: the herd has had a summer
  on the high ground (so the grass by the houses has to make all the hay), or a family has run short. Between
  1 March and 15 September, once. *Why seen:* nothing is found for the player (step 62). A question about ground
  nobody has stood in would find it for him. While the meadows are only heard of, the families' talk of hay says so
  in the journal, once a year, and ends "Nobody from the valley has stood in them."
- **Running short is not the same as knowing better.** The first run asked in May 1827, a year early, because
  Clark Beddows *brings* the lesson of laying in more hay from where he drove cattle. A family has run short when it
  has asked the household for hay, or learned that lesson "from running short of hay" here.
- **Who decides.** The families, each household one voice, the household's own among them, and most voices carry
  it. Unless the household has the say: the test is the one built with The valley so far (step 54) and put to the
  owner then, and the meadows are the first thing in the game to act on it. Then nobody is called together. The
  card says so ("here it is the Hales who say how such things go, and the families are waiting to hear it"), the
  household's word is how it is, and the fourth answer is to put it to the families after all.
- **Where a family's voice comes from.** Its circumstances, so that the count can be read and argued with.
  Cattle, and it has run short here or has more than two head to each pair of hands that can mow: shares, "a piece
  that is surely theirs". Cattle, and three or more who can mow (fourteen and up): first to stake, "they can mow
  what they mark". No cattle: in common, "they would keep it open". Otherwise the way the valley has settled its
  common matters so far. The first two are firm. Each voice is kept with its reason, and shown.
- **What the household's voice is worth.** One voice, and the families that think well of it: a family with no firm
  reason of its own that is "friendly" with the household or better (regard 15, the game's own line) goes with it.
  A family with no cattle is never talked into staking. *Why 15:* at the first number (4) every family without a
  firm reason went with the household, and its voice carried all three answers; that was a decision of the Hales'
  with a count written under it.
- **Standing even.** The household's voice carries it if it is among those even; else the way the valley has gone
  before; else shares.
- **What it does to how the families think of the household.** Spoke as a family did: +1. Where the household has
  the say: −3 with each family that would have had it otherwise, +1 with each that would have said the same, and
  +2 with every family if it puts the thing to them instead.
- **In common.** Nobody holds any part. Any household mows there once haying opens (15 June), and what it cuts is
  its own. When haying closes (15 September) the valley's herd is brought down to what is left, if the high ground
  no longer feeds it: what stands uncut, and a second growth of three tenths of what was cut before 1 August.
- **In shares.** A share to every household living in the valley, all the same size, dealt when it is settled and
  again each 1 June (so a family that comes later has one the next year). Each mows its own and no more.
- **First to stake.** A piece is 4 acres (16,000 m²) and a day's work for a grown person to mark. The household
  stakes when the player sends somebody (Land section, under the meadows: "Stake a piece for the household"). The
  families begin on the second morning, one family a morning, the one furthest short of what it wants first; a
  family wants two pieces to each pair of hands that can mow and none if it has no cattle. A family that leaves the
  valley leaves its piece open again.
- **The hay.** Nothing out there is worked hour by hour (the plan, section 10). The meadows keep one account a
  year: what has grown (a ton to the acre at the valley's own grass calendar), what each household has cut, what
  the herd has eaten, what the creek has spoiled. A stint of mowing there is the valley's own stint, and the walk
  comes off it: a household goes down when a stint there, less the walk, brings more than one on the nearest grass
  by its house. To compare the two honestly the near stint is reckoned as the mowing itself goes and nothing cut
  (`Grass.mow(..., reckon)`); a first version looked at one cell and sent everybody.
- **The creek.** Over its banks between 1 June and the end of haying, it lays half of what stands flat, once for
  each flood.
- **What is shown.** The Land section, under the meadows' entry: how they are held and who settled it, this
  summer's account, how the households spoke, the last lines of the record, and the button to stake. The valley so
  far: a line under how it decides, the meadows among what it holds in common, and their hay with what the valley
  lives on. In the land: a stake where each piece was marked. The Animals section and the cows' own lines say the
  herd is "down on the aftermath of the meadows below" once it is.
- **Numbers that are mine, and his to change:** friendly at 15 to go with the household; a piece of 4 acres, a day
  to mark, two pieces to a pair of hands; the families' two days' grace; the second growth at three tenths; a
  flood's half; the −3, +1 and +2.

**Measured.** Checks: the meadows below (54, new); 1,351 in all. The Land section's own, which need the scene: 15,
none failed.

- *The valley plays as it did.* Six unattended games at the build before the step, and the same six after it with
  the meadows switched off (`soak.gd -- meadows=off`): each ends the same in every part but the new, empty record.
  With the switch left alone, the four in which the question never comes still end so; the two that reach March
  1828 with the meadows seen go on differently from that morning, as they should.
- *The valley of 1826, played open-handedly, somebody sent down the creek on 2 October 1826.* Asked on 1 March
  1828. **Whatever the Hales say, the families hold them in common:** by 12 of 16 voices when the Hales say so;
  by 7, against 6 for shares and 3 for staking, when they speak for shares (four families went with them); by 9,
  against 6 and 1, when they speak for staking (two went with them); by 11 of 15 when they keep out of it. Nine of
  the fifteen families have no cattle. On 1 March four of the eleven families without a firm reason of their own
  were friendly with the Hales; by 14 June, in the game where the Hales spoke for a common, nine were. So it is
  close, and it turns on how the household has dealt with its neighbours and on when it is asked.
- *What a common did there in 1828.* The meadows gave 34.3 t, all that grew (the Whitcombs 9.2 t, the Fosses 6.4,
  the Hales 5.6, four more 3.3 each). The valley's own grass gave 4.4 t, against 32.5 t the year before. Nobody
  was short on 1 October; five families had been in 1827. The herd was brought down on 16 September and grazed
  4.3 t. On 14 June a stint in the meadows brought 133 kg, and one on the nearest grass by a house 48 to 88: the
  walk is 0.3 to 0.8 hours there and back.
- *A valley from 1824 in which the household gives the hard answer wherever a request has one (seed 1).* By March
  1828 it has the say. Its word for staking, and nobody sent: seven families marked eight pieces in eight days and
  2.2 acres were left. Sending somebody on the first three mornings: the Hales 11.9 acres, the Fosses 7.9, three
  families 4 each, the Kembles the 2.2 that were left, all gone by 8 March; two families that had a piece in the
  other game had none. The Hales mowed 2.6 t of the 12 their pieces grew. Its word for shares: fourteen shares of
  2.4 acres; seven households mowed theirs out, 2.4 t each, and the other seven left theirs standing (six of them
  have no cattle). Its word for a common: 28.2 t cut. Put to the families: in common, 6 of 13 voices.
- Every one of those games ends "no problems", saved and loaded along the way (9 round trips in the games of
  2.3 years, 19 in those of 4.7).

**Not done, and known.**

- Until the valley has settled whose they are, nobody mows there. A household alone in the valley cannot use them.
- The hay comes home with the mowers. Carting it a mile is not worked out; only the walk costs.
- Under shares and staking nothing grazes the aftermath.
- A piece has no shape on the ground: a stake stands where each was marked, and the map shows no holding.
- Letting a piece, or mowing another household's "on halves", is not built. Nor is Clark Beddows's offer to take the
  herd, whose terms are still the owner's.
- The land is open to the eye from the first day (step 62's question, still his).
- What can't be measured here: whether a player would rather have the say than ask.

**On the site, the same day.** Step 63's page (eight pictures from two games: the valley of 1826 played
open-handedly, and a game from 1824 played hard, since in the first the families hold the meadows in common whatever
the Hales say and staking could not be shown there). The meadows have a page of their own in the decision tree
(`decisions/the-meadows-below.html`): eight decided, two open (should one voice in sixteen be able to carry it;
should a household alone in the valley be able to mow there), three later (carting, letting a piece, farmland).
"Should the valley of 1826 begin knowing what three years would have found?" is decided there. The plan for 1828 is
on three pages now (`plan-1828-3.html` has sections 10 to 13 and the box of where the game stands): its second page
had passed nine screens, and the two things that grow with every step built, section 9 and the box, are on
different pages. The fieldnotes index is at 8.3 screens: the next step will need it split again.

## Considering (not built yet — shape later steps around these)

**The long view (owner, 3 Dec).** "At some point the game will begin to detach from a feature family and focus more on
building. Possibly utilizing one of the characters as the follow-point and having both game history and real historical
progress influencing their decisions (as well as possibly the decision to NOT follow real historical progress and pave
different paths, for example, building a rail-centric Los Angeles with evolved rails in the 1960's instead of focusing on
building as many freeways...)". Later.

**Expansion pack: Larkin Hollow, 1955 (owner, 4 Dec).** "I want to take a save all the way to 1955 and there should be 9 total
pieces of land (the original and 8 adjacent making a large square)... basically re-create Hill Valley from Back To The
Future... a teenaged kid and a wild-haired professor driving around town in a DeLorean with an objective only known to them."
Then: "Obviously it can't be exact. Use that as the inspiration," and "Give a 1955 content kit. We'll set this aside as an
'expansion pack' for now and integrate it into the game later." Decided: the game cannot be simulated to 1955 (it knows only the
1820s), so 1955 is a hand-built scenario, kept apart from the game. Built as data only in `game/expansions/larkin-hollow-1955/`
(region_3x3.json, town.json, buildings.json, vehicles.json, characters.json, README.md); nothing is loaded by the game, and
`test_expansion_1955` checks the files agree. Original names and designs (the pair, their machine "the Kettle", the town),
inspired by the feel of such a town, not copying any film. Streets carry the founding families' names. The 3 x 3 region is also
the plan for the adjacent land from about 1828. Not on the website yet; the owner will say when.
Then (5 Dec): "Go ahead and build the prototype now"; title it "the Hill Valley Scenario". Built as its own scene
(`larkin.tscn`, own save `user://larkin_1955.json`, run with Run Current Scene): the town generated from the pack and kept
as records, the Kettle to drive, the pair to walk, traffic, a train, day and night, a calendar with speeds, and Cedar
Heights building itself out lot by lot (eight crews, seven stages, weekdays 7 to 4; families buy finished houses).
Next, from the owner the same night: a player-routed freeway built in sections (clearing what's in its way, ramps, end
pieces, temporary roadways at loose ends), workers moving in and housing demand, zones and player-laid streets
(backroads, neighbourhood roads, boulevards), and "the Disney Option" monorail. "Always allow time for construction
build-out, never just PLOP! and it's built."
Built the same night (5 Dec, after the owner found "I can't figure out how to actually build anything" and that the
Kettle wouldn't drive: Tab is kept by the Mac editor, so V/Enter and on-screen buttons now). The build bar: roads,
boulevards, the freeway, zones; every plan shows what it takes down and is approved before work starts; crews build in
stages on weekdays; families displaced, crews arriving and new jobs make the demand that starts houses in zones. Checked
over 14 months of game time: nothing opens at once, nothing skips a stage in a day.
**Audit and the next pieces (owner, 8 Dec):** "Full code audit and add those things in. I know we're ahead of the current
game. Nothing says we can't experiment with a later phase. Then tie it together. So go for it." The audit is written up in
`game/expansions/larkin-hollow-1955/AUDIT.md`; its worst finds were that the key list had been drawn off the top of the
screen since the first build, that every road was lit from underneath (near-black), and that a save the build couldn't
read would have been written over. Added: routes through any number of points at any angle, with rounded bends and a
smallest bend per road class; a Ramp tool; one traffic network of streets, carriageways, ramps and end pieces; the Kettle
up on the deck; zones need a road to the town (decided here: it makes "build streets" matter, and the readout says when a
zone is cut off); and the monorail option, the owner's "Disney Option" (5 Dec): off unless switched on, lines down the
middle of boulevards and freeways, four kinds of station with ways up at the sides and footbridges, all built in stages.
The monorail's look is the game's own. A town saved by the 5 Dec build still opens (kept as a fixture and checked).
Still not on the website. Idea for tying it together: one of the 1827 families is the Pells, so Jonah Pell can be theirs.
**Merge lanes, cars that give way, one line across roads, riders (owner, 8 Dec, evening):** "Okay. So. Add those in."
(the three things the last report listed as not in yet), and, looking at the ramps: "they look like they don't actually
get on the freeway they're just adjacent to it like someone would drive up the ramp and just fall off. Where's the merge
zone?" He was right: a ramp ran beside the deck and stopped at its top with the deck's wall between them. Decided:
- *Merge lanes.* Beyond every ramp's top the deck is a lane wider for 36 m, then narrows into the carriageway over 48 m
  more (84 m in all), with the deck's wall opened along it, piers under it, the nose barred off and a broken line where
  traffic may cross. A ramp needs that much deck beyond its top and can't go on another ramp's lane. The freeway had
  been striped as three lanes each way with cars driving in two of them; it is now two lanes and a shoulder, which is
  what the cars do. Ramps in older saves get their lanes when the town is opened, and anything standing under one is
  taken down then, with a note saying so (a lane through a house would be worse than a house gone).
- *Cars mind each other.* They keep their distance; at a junction the smaller road gives way and equal roads take turns;
  freeways and boulevards have a slow lane and a fast one; where two lanes become one, whoever is ahead goes first. On
  a merge lane a car leaving slows there, not on the carriageway; a car joining gathers speed and moves over only into
  a gap it has timed against the cars coming, and those behind it hold back once it starts across. A fast-lane car with
  somebody beside it stays on rather than cut across to a way off. Measured rather than assumed: over 90 minutes of
  traffic no two cars touch anywhere on the deck (the first versions had cars stopping dead in the carriageway when
  somebody passed the end of their merge lane, and fast-lane cars cutting through the slow lane to reach a way off).
  Cars also wait for the Kettle at junctions when it's being driven along the bigger road.
- *One monorail line across roads.* A line is now a chain: stretches along boulevards and freeways, and stretches
  across between them on pylons of its own. Between street level and a freeway's deck it climbs 7 m, away from the
  freeway, so it is up at the deck's level before it is over a carriageway; there, frames carry it (no pylon may stand
  on a road, a ramp or a carriageway). The owner's rule for the freeway applies to the stretch across: what stands in
  its way comes down, cleanly, and the plan says what first. Stations go only where the line runs along a road.
- *Riders.* Each station counts who boards, from who lives and works within 450 m of each station on the line: mostly
  to work in the morning and home in the evening on weekdays, about four in ten as many at weekends. The counts are
  kept in game time and are exact at any speed. What is seen on the platforms is the same demand played at one
  game-minute a second, because the trains and cars already move in the scene's own time whatever speed the calendar
  runs at; at a day a second it is a sample. Riders don't draw more families by themselves: a station already does
  that when it opens.
A town saved by the 8 Dec build (a line on each of two roads, ramps without merge lanes) is kept as a second fixture
and checked: it opens, gets its merge lanes, and its lines are finished and ridden. 114 checks. Still not on the website.

**Los Angeles, today: a third playable (owner, 8 Dec).** "What about elevation? I'm thinking Los Angeles. Hollywood Hills.
Would you be able to create a scenario of modern day Los Angeles as a third playable? … that would give a good idea of
what that would look like and also make sure freeways are actually to scale." Asked how much: "Hollywood to Downtown. We
need some hilly areas included though. Echo Park. Silverlake. Los Feliz. Areas like that. Dodger Stadium built into the
hill." And the hill-building tools for "Los Angeles only for now". Decided: built from public data, not drawn by hand,
so its scale can be checked: OpenStreetMap (© OpenStreetMap contributors, ODbL) for streets, freeways, buildings and
water, and the USGS 3DEP survey (via the AWS Terrain Tiles) for the ground; 15 by 14 squares of 768 m, the 1827 game's
square. Freeway lanes are drawn at 3.66 m (12 ft); measured against the map's own carriageway lines where the 101 is four
lanes each way, the widths fill the space exactly (0.6 m to spare). The survey matches the heights the map records for
nine peaks within 6.5 m. Dodger Stadium's stands are drawn on the map's outline in a shape of the game's own (no logos,
no copied design). The city is drawn as it's needed (detail within about 2.3 km of the camera, towers everywhere). Its
own scene and save (`expansions/los-angeles-today/`), never loaded by the 1827 game. Next there: building on the hills,
with a real maximum grade, cuts, fill and viaducts. Not on the website.
Then (8 Dec, 21:40): "How true to life are the landmark buildings? How accurate is the stadium? Are the arenas in there?
Library Tower? Pershing Square? … Is Griffith Observatory on there? Build it all out." and the Hollywood Bowl, the Greek,
the Wiltern, City Hall. Decided: the map's own 3D detail is used wherever it exists (600-odd building parts with their
own heights and roof shapes: City Hall, the U.S. Bank Tower, the Crypto.com Arena), and the rest is built to the real
dimensions from the map's footprint: Dodger Stadium's field (330/395 ft, centre field 25° east of north) with its five
decks in their colours, the observatory's domes, the Bowl's shell, the amphitheatres' seats laid on the real hillsides.
Shapes only, no logos; the Hollywood Sign's panels plain (its lettering is a licensed trademark). Checked: every
landmark is there and as high as it is; Dodger Stadium's outfield is level and faces the right way.
Then (22:05): "As I drive through the city are buildings flat? Non-descript?" Yes, at the time. Asked for: more landmarks,
"for unknown spots give basic features", Tommy's at Beverly and Rampart, the business core, Broadway and its theatres,
L.A. Live, and "cars moving through the streets and some basic street lights and signals… We don't need full depth or
realism yet." Decided: walls are drawn by a shader from each building's kind (house, shopfronts, office glass, flats)
rather than textures, so all 127,000 get them for nothing; theatres get marquees and blade signs from one pattern; street
trees and lights by road class; signals where three or more street ends meet and one is a main street, one cycle for all;
cars follow the car ahead and stop at red. Business names appear only as a theatre's or a stand's own sign.
Then (22:23): "1,000 cars in a city of 4 million? We can do better than that. 100,000. At least have some traffic flow.
Streets all look like they're single lane each direction which isn't Los Angeles-like. Make sure sidewalks aren't
running halfway across streets." Measured first: GDScript moves 100,000 simple cars in about 15 ms, but nodes for each
would never do. Decided: cars live in flat arrays, chained lane by lane (each knows the car ahead), worked out a
sixteenth at a time (far ones less often), and carried on between times by the graphics card; drawn as multimeshes.
The map already had the lane counts (most arterials 4 to 7); what was missing were the lines, so the lanes are now
painted, centre turn lanes included, and cars use them. Sidewalks were drawn to the middle of every junction; now each
road's sidewalks stop at the kerb of the road it meets (from the points roads share on the map).
Then (22:51): "You should make Zora the Mayor of Los Angeles then." Done: Zora is the scenario's mayor (a character of
the game's, not the city's real mayor): her welcome when the city opens, "City of Los Angeles · Mayor Zora" in the
readout, and "Office of the Mayor" over City Hall. First name only. Then (22:54): "Create authoritarian banners throughout the city that say 'Hail
Mayor Zora' depicting a female figure with dirty blonde hair and a strong but also feminine cheekbone structure. And at
City Hall a banner that says 'ALL FOR ONE AND ONE FOR ZORA.'" Done as a poster in the old propaganda-poster style, drawn
by a script from shapes (so it is nobody's likeness or photograph): about 840 on buildings, one on every main-street
light, and the long one across City Hall's front facing Grand Park.
Then (9 Dec, 00:20): "The 6th Street/Whittier Blvd. Bridge is missing… it looks like we can expand the map dramatically.
Complete the map down to Long Beach and the ports of Los Angeles and Long Beach, the bridges at the ports, Palos Verdes,
the Friendship Bell, the Sunken City, Venice Beach, Santa Monica, Marina Del Rey, LAX… USC… UCLA… Loyola… Sofi Stadium,
the Forum, Intuit Dome. Also the building in L.A. that's taller than Library Tower, the top of it looks… weird and not
well-formed… Build it. Cut the data into tiles. Up the street numbers." And Terranea, the Palos Verdes mansions, Crenshaw
Boulevard's end and the landslide, Palos Verdes Drive, the Gaffey overpass; "Add more obvious landmarks", the Beverly
Center, the Grove, West Hollywood's venues, the Santa Monica Pier and the Promenade, "Subway stations… light rail
lines…". Decided:
- *The region*: 47 by 63 squares (36 by 48 km), Santa Monica to Long Beach, Hollywood to Point Fermin: 1.47 million
  buildings, 201,634 roads. Too much to hold at once, so the data is cut by square: each square's buildings in a file of
  its own (2,961), read when the square is drawn in detail; the road network kept flat and made into records only as
  needed; the far ground drawn coarsely in blocks that leave out the squares drawn in detail; freeways and towers
  everywhere. About 108 MB of data in the repository, no file over 36 MB.
- *The sea* from OpenStreetMap's coastline (everything on its sea side), not the survey's heights: the survey has the
  harbours' water at varying heights. Water areas opening onto it at sea level (Marina del Rey) join it.
- *Traffic*: "Up the street numbers" taken as density: half as many again as the first map's 100,000 came to, which
  fills the region's roads with 1.36 million cars. Only those within about 3.6 km of the camera are driven (60,000 to
  80,000 downtown); roads coming into that zone are filled and those leaving it let go. The readout says both numbers,
  so it doesn't claim more is moving than is.
- *The Metro*: the route relations' ways chained into tracks, trains running them and stopping at their stations; rails
  drawn where they're in the open. Subway trains run unseen underground.
- *Landmarks*: each found on the map by name (or, where it has no name there, by its coordinates: the Korean Bell, the
  Aquarium, Randy's Donuts, the LAX pylons) and built to its real dimensions; shapes only, no logos. The two harbour
  bridges' decks are laid at their real clearances (56 m and 62 m), since the survey's ground has no bridges in it.
- *The Wilshire Grand* was a thin sliver with boxes floating over it: the map has the block's outline and tower parts
  without heights. Now drawn whole from the real numbers: 73rd floor 253 m, the sail to 283 m, the spire 335.3 m.
- The Vincent Thomas Bridge's deck is mapped as being rebuilt (highway=construction); such roads are drawn as the road
  they're being built as.
- *How to play it* (asked the same night): it has no building tools yet; it's for looking and driving. Hill Valley's
  tools are the model for that, and building on the hills is still the next step there.

**Building tools in both scenarios (owner, 19 Dec): "Yeah, let's give building tools to both, just start building
out."** Following the question of 9 Dec, "how do I actually PLAY it? Like to add/subtract/renovate/rebuild?" Decided:
- *The same pattern in both*: a plan says what it takes down and what goes up (and about how many households and jobs,
  or families), and is approved; crews then work it in stages in working hours, seen as it goes. Nothing at once.
- *Los Angeles* (`la_build.gd`): a clock that runs (paused up to a day a second; work Monday to Friday, 7 to 3:30, the
  start day Monday 14 Dec 2026); pick a building by clicking it (the click is followed into the walls it hits) or
  drag across an area; take down, renovate (facade, floors added, use), rebuild (houses, apartments, shops with flats,
  offices, a tower on a podium, shops, a warehouse, a park), or build on open ground on a lot dragged out and lined up
  with the nearest street. Twelve crews. The map is never changed: what's done is kept in the save as changes laid
  over it, and each square is drawn with them. Households and jobs are estimates from floor area, not people; there's
  no money. Not across a street (the map's own streets are checked), not into the sea. Roads and zones in Los Angeles
  are next.
- *Hill Valley* (`larkin_works.gd`): it already had roads, zones, the freeway and the monorail; it gains taking down,
  renovating and rebuilding single buildings, and putting up a house, a shop or a warehouse beside a road. Wrecking
  and renovation crews (two each); families moved out look for homes, as when a freeway takes houses; what's rebuilt
  or put up becomes a lot for the town's builders, as a zone's lots are. The courthouse and the Hale cabin stay.
- Checked in both (`check_la.gd`, `check_larkin.gd`): plans, approval, crews, weekends, the work finishing, the squares
  or zones drawn again, saving and loading what was done. Neither is on the website (the owner's call).

**Where we're going: both scenarios on the website (owner, 19 Dec).** "Add a “where we're going” section with mock ups
of Hill Valley and Los Angeles along with our drivable path." Then: "Put it live to the website. Include screen shots and
a 3 minute highlight video of driving around the scenarios." So the two scenarios are no longer kept off the site.
- A page of its own, `where-were-going.html` (menu: after Roadmap), linked from the home page and the roadmap: the video,
  four screenshots of each scenario, concept art of where each is heading, and the road ahead.
- *The video* is recorded from the game with Godot's movie maker: `tour_larkin.gd` and `tour_la.gd` (each scenario's
  folder) drive the car along real roads in place of the keys (Hill Valley: a route through the traffic's own junctions;
  Los Angeles: a street followed by name from a starting point), print each clip's frames, and the site's
  `sitegen/highlight_video.py` cuts them together with title cards. To film on a software renderer Los Angeles draws
  squares in detail to 1300 m instead of 2300 (`la.gd` now has `detail_reach`, which only the tour lowers) and two shadow
  splits instead of four, and draws the traffic's car meshes only up to the highest slot used (the same picture). The
  caption says so.
- *The mock-ups* are concept art in the site's illustrated style (`sitegen/where_going_art.py`), marked as such on the
  picture: Hill Valley with the 1824 cabin kept in the 1955 square; Los Angeles with zones painted on the flats and roads
  cut into the hills (the zone card in it is a mock-up of a tool not yet built).
- *"Our drivable path"* is read as the road the game drives along: drawn as a road down the page, the paved stretch
  playable (1824 to 1827), the two towns built ahead as prototypes, the stretches between the plan (the adjacent land, a
  region of zones, an era layer, roads and zones in Los Angeles, building on the hills, the long game). The owner can
  redirect it.

**Bridges mended in Los Angeles (owner, 19 Dec):** "Yeah fix the bridge bugs I saw some in the video where there was a
sudden gain in elevation and no gradient." And: "if there's any way to make 6th Street Viaduct more....robust and not like
a bunch of white poles?"
- *Why roads leapt.* The survey's ground has no bridges in it, so each bridge's deck was laid between its ends and raised
  to clear what it crosses (6.4 m a layer) or to its real height (the harbour bridges); the roads leading onto it stayed
  on the ground. 5,548 places where ways meet were more than 0.8 m apart, most by about 6 m, the worst by 25 m: East 6th
  Street leapt 18 m onto the viaduct.
- *The fix, in the data* (`tools/heights.py`, run by `build_region.py`): every place ways meet is made one height, the
  highest there, and the lift is carried back along the approaches at no more than 6% (4% for rail), across junctions,
  until it runs out; the ground under a lifted road is graded up to it, as an embankment. A bridge deck raised for only
  part of its length, and a freeway on the ground where the survey dips (a culvert, a channel), is eased the same way so
  it ramps instead of stepping. Only raising, never lowering; hills keep their own slopes. Nothing drivable is left under
  the sea (the survey's harbour floor runs under some wharves). After: 41 places more than 0.8 m apart (none on the
  routes driven), every route in the video at 10% or less where 18 m and 25 m steps were.
- *The Vincent Thomas Bridge.* Its deck was raised to its real height only where the bridge's outline said, and the
  outline ran off to one side of the road, so the car drove under the model. Now a bridge's line comes from its own
  ways, and its deck profile from the main deck; the model and the road agree.
- *Its towers beside the road (owner, same evening): "the screens of the Vincent Thomas that you showed me look like the
  bridge is to the right and the deck is to the left."* So they were: the model was laid on a straight line from one
  end of the bridge to the other, and the approaches bend away, so over the main span the line ran beside the road and
  the towers stood off to one side. A harbour bridge's model is now laid on its main span's own line, through the
  middle of its two carriageways and along them, its deck as wide as they are (the Vincent Thomas's towers either side
  of the road, the Long Beach Gateway's pylons outside its two decks), and the spans that hang from cables (the
  Vincent Thomas between its anchorages, the Gateway between its towers) stand on no piers.
- *The camera.* While driving, the camera settled toward the ground under it, so on a high bridge it sank under the
  deck and showed the piers. It now settles at the car's height while driving.
- *The Sixth Street Viaduct* is rebuilt along the map's road as it bends: a solid deck 30 m wide with edge beams and
  parapets, ten pairs of white arches 3 m wide canted 9 degrees outward (9.1 m tall, 18.3 m for the two pairs by the
  river, 12.2 m by the 101 at Boyle Heights, as built), crossed cables from each arch to the deck, Y-shaped bents whose
  arms rise to the deck's edges, and lights along its edges and under its arches. The scene's own thin piers are left
  out along it. Every other bridge's piers are now bents: a cap beam across under the deck on concrete columns.
- The video's Sixth Street and Vincent Thomas Bridge clips were filmed again with the mended bridges; the bridge is back
  in the video.

**Toward a whole county (owner, 20 Dec): "What would a full county view of Los Angeles take up space-wise?" ... "Let's
do the full thing."** And for Portland: "expand out more as well... to the Southwest to include out to McMinnville down
99W... Cornelius and Forest Grove and the SR 47 corridor... and Hagg Lake Recreational Area just to add some foresty
shit." Estimated at about 350 MB for the county (buildings 3.3 million, about twice today's region's; the ground eight
times; 250 MB if the back country's ground is coarser). What stands in the way isn't the disk but holding it:
- *The ground by square (done).* The scene held the whole region's ground at once (82 MB for today's Los Angeles; 1.3 GB
  for the county). Now each square's ground is its own file, loaded when wanted, and a coarse grid (96 m) draws the far
  ground and places the labels. A region needn't be a rectangle: a square may have no ground (the sea between the
  mainland and Catalina).
- *The region tools for a county (done):* the survey's heights are made a band of rows at a time from only the tiles
  each needs (the county's tiles held at once would want 8 GB); a region past 120 million grid points keeps its grids on
  disk and grades the ground under its roads a band at a time (drawn with a margin so the bands join exactly: Los
  Angeles' ground comes out the same to the centimetre). A region can have an outline (Los Angeles County's, from
  OpenStreetMap): only the squares it touches, and one more round them, keep ground, roads and buildings.
- *The far ground by where you are:* its blocks are made within 42 km of where you're looking (further the higher you
  are) and let go beyond, so a county's 3,000 blocks aren't all made when it opens.
- *The data* came by way of the owner's computer (its VM reaches Geofabrik, the build machine doesn't; owner's OK,
  20 Dec): Southern California, Oregon and Washington, cut to each region.
- *Portland's south-west (done, 20 Dec):* to Forest Grove, Hagg Lake and McMinnville (96 by 77 squares). For the country:
  woods planted with Douglas firs, fields and vineyards (the Dundee Hills) in their own colours, and ground the map leaves
  blank away from buildings and streets drawn as field rather than city (`wild` in region.json; Los Angeles County's will
  be chaparral).
- *The county itself (done, 20 Dec):* 159 by 294 squares (122 by 226 km); the 22,073 the county line touches have
  ground, streets and buildings of their own (3.06 million buildings, 471,012 roads, 3.6 million cars at the busy
  afternoon's density), the rest of the rectangle (other counties, the open sea) only coarse ground. 406 MB of data;
  opens in about 9.5 s. Catalina and San Clemente are in it. The hills and mountains are chaparral where the map leaves
  them blank; the Antelope Valley desert (a `desert` outline in county.json), its open ground along the roads too. The
  far ground comes in nearest first, a few milliseconds a frame, so a jump (keys 1–0) fills the horizon from the middle
  out; O shows the whole county from 135 km up. Places on the keys now reach Malibu, Pasadena, Mount Wilson, the
  Antelope Valley and Avalon (LAX, USC, Venice, Palos Verdes and San Pedro came off them; all are still there).
  The HUD names a town, or the nearest peak or island, where there's no neighbourhood near. Checks changed with it:
  peaks (211 of 238 within 12 m; the map's own heights have slips) and the great summits within 3.4 m; the 101's
  carriageways overlap at 5 of 29 places, the new ones through Woodland Hills and Calabasas, where the map draws them
  closer than 12 ft lanes and full shoulders allow.
- *Lakes found under the ground (fixed, 20 Dec):* the survey reads a reservoir's surface, flattened, and the lake was
  drawn a little below its shore: Silver Lake, Castaic and Hagg Lake were dry flats. Now the ground under a lake is let
  down below its water (not under the sea or a river). In Los Angeles and Portland both.
- *Not yet:* the mountains past the county (San Bernardino's, the Santa Anas) aren't drawn: east of Mount Baldy the
  ground stops at the region's edge (Portland has a far ring for its volcanoes; the county could have one). Joshua
  trees in the desert. The county's network file is 97.7 MB, just under GitHub's 100 MB a file: it should be cut in two
  before the county's roads grow.
- *Later, open (owner):* a bridge to Catalina; tunnels to the Antelope Valley; "a few future design decisions that would
  potentially improve traffic flow".

**Kettle Driver (owner, 20 Dec): "Separate game, let's just call it 'Kettle Driver' where the entire game is literally
just driving around the maps."** Two editions, Los Angeles and Portland, free on itch.io, "as a presentation of the
build-out of a simulation game, name TBA, involving city building. This city was generated as a demo and we're inviting
people to drive around it"; "as a web-based game". The owner's calls: the older, smaller maps, not the county or the
expanded region ("For the two demos do the older city only maps"); "just regular Los Angeles" (no Mayor Zora); the car
is "driver's choice"; built on Aries for now, its own repository later. Done 20 Dec, in
`Aries/Settlement/KettleDriver` (outside this repo): the engine copied from here (`tools/sync_engine.py` there), a title
over the city, six cars, driving from the start, the number keys putting the car at a place, a pause menu, credits with
the licences. Builds for the web (single-threaded, within itch's limits: the largest file 108 MB) and for Windows, macOS
and Linux. Here, for it: la.gd takes `traffic_cap` and `traffic_zone` (a browser drives up to 40,000 cars within 1.9 km,
not 160,000 within 3.6), and la_traffic.gd's ZONE is a variable.

**A benchmark, and the engine beyond Settlement (owner and Peter, 21 Dec):** Peter: the engine is "a reusable,
geographically accurate urban simulation platform that can support multiple independent games"; he'd have a new game
made "without modifying the core engine", and wants benchmarks that "distinguish the total modeled vehicle population
from the number of vehicles actively simulated at any given moment, and establish performance on your lower-powered
hardware". Owner: "Let's start with the bench mark. I'll decide on the exact game later." Done 21 Dec:
`expansions/los-angeles-today/la_bench.gd` (F9 in Los Angeles or Portland; `tools/bench_city.gd` runs it and quits):
three views, 10 s each, frame rate uncapped; reports fps, the slowest 1%, cars MODELLED against cars DRIVEN, the
processor's time for a traffic step, squares in full, draw calls, triangles, memory; shown, saved, copied. The build
server has no graphics card, so its numbers say nothing: the owner's MacBook Air is where it's to be run. Next, on his
word: the engine as a package both games use unchanged; a Settlement save opened in Kettle Driver; then a second game
(not chosen).

**Kettle Driver's detective game (owner, 21 Dec):** forty cases a city, "based on actual Los Angeles and Portland lore.
Unsolved crimes. Making it to the airport at rush hour. The Black Dahlia obviously. Discovering hidden gems"; out of the
car on foot; puzzles and clues as obstacles; real cases of any era, with "suspects, and leave it to the player to give a
guess solve to". Done 21 Dec as Kettle Driver 0.2.0 (in `Aries/Settlement/KettleDriver`; nothing in this repo changed for
it): the game never names a culprit in an unsolved case, and cases about recent killings name no suspects. Next there
(owner): walkable landmarks (the Grotto, the Rose and Japanese gardens), boarding the trains, and a look at better
rendering.

**The same ground in another year: Arroyo Avenue, 1931 (owner, 22 Dec).** The owner made an atlas of eight sheets, each
setting a piece of the County Surveyor's map of Arroyo Avenue (C.S. B-426, surveyed 1929-30, with later revisions) above
today's map of the same ground, Barranca Street in West Covina to Union Avenue in Pomona: "an interesting example of a
historical map and how it stacks against a modern one. Applicable to how things change over time and routes evolve over
the span of about 100 years." Then: "Try a small test of the 1931 corridor. I'd be curious to do a Los Angeles in 1940ish
with the old routes in place, but I don't know if enough map data would be visible. But more to the point I think that a
discussion of this probably belongs in some of our other design documentation." This is that discussion; the test is
`expansions/arroyo-avenue-1931/` (its README has the detail), and the sheets and their overlaps are filed on Aries in
`Settlement/reference/arroyo-avenue-atlas/`.

- *What the sheets show when today's roads are laid over them* (the overlaps: each historic panel placed on the ground,
  today's roads drawn on it). Three generations of one route, each still readable in the next. The old road, Holt Avenue
  and the Pomona and Covina Road, winding over the hills: still streets, as East Holt Avenue and Covina Hills Road. The
  1929-30 road, Arroyo Avenue, straight across the tracts: the San Bernardino Freeway sits on its centre line (the atlas's
  own marks at Barranca and at Oregon Avenue, now Grand, fall 1.4 and 3.0 m from the middle of the freeway). And the
  freeway. The printed distances still measure true to one part in a hundred against today's map. The line was not
  settled in 1931: the sheets carry three alignments east of Kellogg Hill, each marked abandoned for the next, and the
  State's suit for its own is dated July 1932; the Chino Valley Freeway runs along that last one into Pomona.
- *The lesson for the game* is the one Thinking Forward section 67 argues ("historical geography beneath the modern
  landscape"), shown on real ground: a route outlives its road. The line is the durable thing; the surface on it is
  replaced (wagon road, county road, state highway, freeway), and what is bypassed is not erased but demoted, to a
  residential street with the old name or a new one. A game that keeps a route's line, its successive surfaces and its
  names as separate records can show a century of this; one that keeps "a road" cannot. The valley trail of 1826 is
  recorded that way already (who cut it, its traffic, its mending); what it lacks is the idea that a later road may take
  its line and leave it a lane. Also: surveys propose and abandon. A staked line that nothing drives on is a thing in the
  world for years, and three were drawn here before one was built.
- *The test.* The corridor (23 by 14 squares, 17.7 by 10.8 km) on the Los Angeles engine and on Los Angeles County's own
  origin, so 1931 and today are seen from the same spot. The freeway is gone. Arroyo Avenue is on the freeway's middle
  line, open from Barranca to Oregon and a graded track beyond, as sheet 1 writes it ("proposed"). The roads the sheets
  draw are today's streets on the same lines under the sheets' names. The first survey's line east of the San Dimas
  Avenue junction is laid out from its printed bearing and curve; it meets the freeway 42 m from where today's map stops
  calling the freeway "US 99 Hist". Buildings: only those the map dates to 1931 or before (9,521 of 117,476). By rule,
  and said so: every other street (kept if buildings of the time stand along it), and the land (flat ground planted
  in ten-acre lots, hills left). It opens in under two seconds; the data is 5 MB.
- *What it needed from the engine* (all switches, off for the other scenarios): each building's year kept through the
  build; two ground covers (a planted grove with its trees in rows, bare earth); no sidewalks, lamps or signals; a
  traffic density; a calendar that can start in another year. Nothing structural. That is the finding: another year is
  a different set of sources fed to the same build, not a different engine.
- *A Los Angeles of about 1940: is enough visible?* Measured over the county (`tools/dates/`). Buildings: yes. 92% of the
  county's 3.01 million carry a year built (the assessor's, by way of OpenStreetMap's 2016-17 import): 595,725 standing
  buildings date from 1931 or before, 809,697 from 1940 or before, 1,092,181 from 1947 or before. Streets: only by
  inference (94 of a million road segments carry a date), but the buildings date them, as in the test. The old routes:
  better than expected. 25,682 road segments in the county's box are tagged with the route number they once carried
  (US 99 4,332, US 66 3,031, US 6 2,790, US 101 1,645, US 70 1,166, US 60 656), so the pre-freeway highways can be put
  back on their streets from the map alone. Not visible: everything pulled down since (the map knows only survivors:
  Bunker Hill, Chavez Ravine and the strips the freeways took would be holes), and the red and yellow cars (465 km of
  abandoned and disused railway is mapped, three quarters of it unnamed; pieces of the Pacific Electric are among it,
  the West Santa Ana Branch and the Mount Lowe Railway, but nothing like the system, and 7.6 km in all is tagged tramway).
  Those need maps of the time. The USGS mapped the county at 1:24,000 from the 1920s to the early 1950s, and those
  sheets are in the public domain; they show roads, railways and buildings. So: a recognisable 1940 by rule, with holes
  where the city was demolished, and a real one only by reading old maps into it, sheet by sheet, as was done here for
  eight.
- *L.A. Noire's map as a start?* (Owner: "provides a close-to-accurate world map of 1947ish Los Angeles, but not exact.
  Their world map would be an interesting place to start. But licensing could be an issue.") It is Rockstar's own work
  (about eight square miles, drawn with some licence), so not ours to build on. What it was drawn from is open to
  anyone: by the Huntington's own account, WPA land-use maps of the mid-1930s in its collection, USGS topography, and
  aerial photographs from UCLA's Spence collection. Those are the place to start. (Not legal advice.) And on Kettle
  Driver's cases sitting "in the L.A. Noire crime genre": a genre is free to work in; their title, characters and
  cases written for the game are not, and ours use none of them.
- *What it gets wrong, knowingly.* Survivors only; today's ground, freeway cuts and all; today's cars and yellow centre
  line; the groves and the lesser streets are a rule's guess, not a record; sheets 5 and 6 could not be placed well
  enough to draw over, so Kellogg Hill rests on the freeway's line without that check.
- *Open (owner):* whether to take this further, and which way: the corridor made right from the USGS sheets of 1928; a
  1940 Los Angeles by rule; or the idea folded into the 1827 game's own roads (a later road taking an old line).

**Another engine for the Los Angeles mission game? The Unreal look test (owner, 22 Dec).** "I have downloaded Unreal
Engine on my MacBook Pro ... I'm thinking that Los Angeles mission game....better rendering on the MacBook pro in
Unreal." Asked whether to start with a look test before anything is ported, he said yes. So nothing is ported, and
nothing is decided. Two things were made, both in Kettle Driver (the game is not on the website, and neither is this).

*The kit* (`KettleDriver/tools/unreal/`; the files on Aries in `KettleDriver/unreal/`). `export_district.gd` runs the
game and writes out a district as the game draws it: the ground's heights and colours, each square's streets, every
building as the tile holds it, the trees' and lamps' places read back from their MultiMeshes, the landmarks, and beyond
the district the far ground, far towers and freeways. `build_glb.py` turns that into three glTF files. The district
is Downtown: 6 squares by 5 round Bunker Hill, 4.6 km by 3.8 km, 6,752 buildings, 338 towers, the eight landmarks,
14,892 street trees, 5,982 palms, 1,663 street lamps; 627 far towers; 2.7 million triangles, 157 MB (63 MB zipped).
How the look is carried, with nothing an importer may not understand:
- The game colours by vertex; importers differ on vertex colours. Every flat colour is a cell of one small texture.
- The game draws windows in a shader, from metres along the wall and metres above its foot. Here they are baked: a
  texture a kind of building in each of its colours, to the shader's own measurements, with roughness and metal as the
  game has them (walls 0.88; glass 0.25 and 0.2) and the lit windows as a faint glow that an engine's own exposure
  brings up at dusk.
- Same shapes, same colours, same shine: so what differs on screen is the engine's light. The wall shade the game fakes
  by the way a wall faces is left out.
- Buildings are meshes by 96 m block and each tower its own, the ground solid blocks of 384 m: an engine that works out
  bounce light per mesh (Lumen) wants pieces, with insides.
`kit/import_downtown.py` is run inside Unreal (Tools, Execute Python Script): a new level, the three files loaded with
the importer's own defaults, collision from the meshes so a car drives on them, the start where the game parks the car
(West 5th Street), three cameras where the game's own pictures are taken from, the sun where the game has it at three.
**It has not been run in Unreal: there is none here.** What was checked: the files pass the Khronos validator with no
errors and open and render in Blender (a path tracer: streets, windows, trees, the river and the viaduct all there);
walls face out on 62,323 of 62,325; the script's calls that do the work (the importer's, the level's, the actors',
collision, Nanite, the view) were each looked up in Epic's Python reference for 5.8, and its own logic runs start to
finish against a stand-in for Unreal's module. Each step can fail alone and the notes say what to do by
hand. Not in the kit: traffic, people, trains, missions, sound.

*The high picture* (Kettle Driver 0.3.2): the other half of a fair comparison is Godot at its best, and the game drew
with Godot's plainer renderer (Compatibility: it is what runs in a browser). A build exported with the feature
`high_picture` draws with Forward+ (`rendering_method.high_picture` in project.godot; the same game, the same data),
and its Picture setting has a third step, **high**: shade where things meet (SSAO), a little light passed between
neighbouring surfaces (SSIL), reflections (SSR), a bloom round what glows, softer shadow edges. The city keeps its
even daylight. Godot's own bounce light (SDFGI), the nearest thing it has to Unreal's Lumen, was tried and is **not
in the menu**: it takes the engine's strong blue sky as the only light in a shadow (navy streets, black palms), and
with the sky paled and the bounce turned up the city went bright and cyan. Five trials by stills on a software
renderer did not find the balance; it wants an afternoon with a real screen (`-- bounce` adds it to the menu).
Tested here on a software renderer only (lavapipe: seconds a frame), so the pictures are right and the frame rate on
the Pro is unknown. The benchmark in that build runs high, then enhanced, then standard.

*Found on the way, and mended in the engine (la.gd, car.gdshader), so Settlement's Los Angeles, Portland and Arroyo
Avenue have them too:*
- **The sun was in the north.** `_update_sun` turned the light 180 degrees too far: at noon it stood due north, it rose
  in the west-north-west and at three in the afternoon shone from the north-east. Now south at noon, south-west at
  three (bearing 226, 20 degrees up: Los Angeles in December). Every picture taken before 22 Dec has its shadows
  falling the wrong way, the 1931 pairs among them. **Larkin Hollow's sun has the same slip** (`200 - (h - 12) * 15`):
  left as it is until the owner says, since its look was settled by playing it.
- **One outline in fourteen was wound backwards** (499 of 7,090 in Downtown). Walls and roofs are wound by the
  outline's order, a face wound backwards is a back to the renderer, and it turns a back's normal about: those
  buildings got no sun on any side. Nobody saw it in the even daylight; with SSAO they stood black. `_draw_one` now
  takes every outline the same way round.
- **Cars speckled with the next paint down** in Forward+ (red with blue): the paint number reaches the pixel as
  4.9999995 and was cut down, not rounded.

*What a move would mean, as far as can be said before he has looked.* The data and the tools carry over whole: the
city is files, and this kit is the proof. The game does not: Kettle Driver is GDScript, and its traffic, trains, cases
and menus would be written again. The browser edition stays in Godot whatever happens (Unreal has no browser build to
speak of). So the question the look test answers is only the first one: is the picture better enough, on that
machine, to be worth a second engine. Open: his look; the Pro's chip and memory (asked, not yet given: Nanite wants an
M2 or later, so the script leaves it as imported).

**Your car among the traffic (owner, 19 Dec): "Also the Kettle literally drives THROUGH traffic in the demo."** So it
did, in Hill Valley and in Los Angeles: the cars stopped behind it, but nothing stopped it. Now, in both:
- *Your car stops against another.* Each car is taken as two circles along its length (yours too); a move that would put
  yours into one, or further into it, doesn't happen and you stop. Backing away or turning off it is free.
- *The cars stop short of yours.* In Los Angeles (and Portland) the traffic is told each frame which roads your car is on
  or across, where along each and how far from its middle; a car in a lane yours stands in brakes for it and waits,
  front to front 6 m (Hill Valley's cars already did).
- *The demo drives.* The highlight video's tours (`tour_la.gd`, `tour_larkin.gd`) drive the car along a route; they now
  look ahead along it and brake for a car in the way and wait behind it, as you would, so the next recording won't
  show it. Checks: driven up to the car in front, yours stops against it, never in it (Los Angeles and Hill Valley);
  standing in a lane, the car behind stops short of yours.

**Portland, today (owner, 19 Dec): "Can you do the same build-out for Portland, OR and its suburbs? Probably about the
same footprint." "And attention to detail on the bridge and famous landmarks." "And Mt. Adams. Don't forget Mt.
Adams."** A fourth scenario on the Los Angeles engine (`expansions/portland-today/`, its README has the detail):
- *The same tools, another city.* `build_region.py` and `extract_region.py` read their region from a file (`city.py`;
  Los Angeles by default, its data unchanged), Portland's in `portland-today/tools/region.json`; the scene is `la.gd`
  with Portland's settings (no Zora banners, no palms, its places, clearer air).
- *Rivers, not a coast.* The extract doesn't carry the Willamette's and the Columbia's water, so it's found on the survey,
  which flattens a river's surface: from the river's middle line, the flat ground at its height. Falls filled by hand.
- *Bridges at their real heights.* The map's bridge ways were laid between their own ends; where a bridge is cut into
  several ways, one between two piers lay on the water (the Hawthorne's, the Marquam's and the Interstate's main spans
  were at the waterline). Each named bridge is raised to its real clearance over its main span and joined to the
  streets at 4–5%; double decks a storey apart (Fremont, Marquam); every other bridge over the water clears it by 8 m
  (5 m for a path).
- *Thirteen bridges, each as built,* along its own deck, its real spans set over the channel and its colours: the St.
  Johns' Gothic towers and cathedral arches, the Fremont's arch and flags, the Broadway's red Rall bascule, the Steel's
  double lift, the Burnside's Renaissance towers, the Morrison's control houses, the Hawthorne's green trusses and red
  trim, the Marquam's double deck, the Ross Island's arched deck truss, Tilikum's white stays, the Sellwood's arches, the
  Interstate's twins, the Oregon City arch. The scene's own piers aren't put under them.
- *Landmarks:* Union Station's tower and signs, the White Stag sign, Pioneer Courthouse Square with its December tree,
  the Chinatown Gateway, USS Blueback, the aerial tram running, Willamette Falls, Big Pink and the downtown towers in
  their colours. Portlandia left out (its sculptor keeps its likeness).
- *The mountains,* Hood, St. Helens, Adams, Jefferson and Rainier, from the survey's tiles at their real size and
  bearing, drawn behind the region by a camera of their own (they're past where the scene draws), sunk by the Earth's
  curve, hazed, in December snow. Real size means small: Hood stands about two degrees over the horizon from downtown,
  as it does; no exaggeration.
- Not on the website (the owner's call).

**The region, and traits that emerge as time passes (owner, 22 Dec) — thinking; frames the 1828 land.** Back on the
main game after three weeks of scenarios: "Now the Los Angeles County map gives you a good idea of how far a development
could be built out. What I am thinking about is settlement traits that emerge as time passes. In Los Angeles County,
you have dams and aqueducts. That water comes from somewhere. Rainfall. Natural lakes. Rivers. For my own experience I
know Morris Dam and San Gabriel Dam are holders of water for flood control and possible drinking/bathing/agricultural
water. Same for Castaic, Pyramid, and others. The ruins of San Francisquito Dam show another water source that resulted
in a tremendous wall of water and a catastrophic flood of the Santa Clara River. This is where Settlement could become
a very involved game for people really wanting to expand the horizons of city development. Because those water sources,
those valleys and canyons that become reservoirs, those flood channels that were once creeks and streams and even
rivers….they exist in 1824. And they serve multiple purposes. Gold mining in the Sierra in 1848-180 [so typed] brought
large populations to California and made San Francisco and Sacramento into large cities while Los Angeles
simultaneously grew to their south. That is why the regional element of the game is so important."
What it adds to what is already decided (28 Nov: a region of zones, one clock, water as a regional network and early,
region and climate as a choice; and his water volume, sections 13 and 14):
- *The sites are there from the start.* What becomes a reservoir is a canyon in 1824; what becomes a flood channel is a
  creek or a wash. So a piece of the region should record what its ground offers before anyone comes (a narrows that
  could be dammed, a flat that floods, a spring, a pass, timber, gravel with gold in it), found by exploring.
- *One site, several purposes, over time.* The same canyon is water to drink, then a mill race, a ditch's intake, a
  reservoir for flood control and for supply, and a danger to whoever lives below it. Each use is somebody's decision
  and the land keeps the record (the volume's gap: the creek has no identity apart from how it looks today). The dam in
  San Francisquito Canyon, which failed in March 1928, is the trait with a price.
- *Traits emerge; they are not picked.* A place is a mill town, a ditch company's town, a town under a dam, because of
  what was built on which site and what happened after. (The volume's rule holds: large changes come from many small
  decisions; no "Drain Lake" button.)
- *Several places at once, and far things reach you.* Gold in the mountains fills a port and a river town two hundred
  miles off, and another town grows to their south in the same years. That wants the other zones running on their
  summaries on the one clock, and people, goods and news moving between them.
- *What built-out looks like, from our own county map* (`expansions/los-angeles-today/data/map.json.gz`): 341 named
  waters, among them 56 reservoirs, 46 debris basins and 24 spreading grounds, with Castaic Lake, Pyramid Lake, Morris
  and San Gabriel reservoirs drawn in their canyons. Every one stands on ground that was a canyon, a wash or a flat in
  1824. (The St. Francis dam's ruins are not in the map.)
**The plan he asked to see ("Yeah let's see how you interpreted that"): `docs/plan-1828-the-country.md`**, written
the same night; nothing in it is built, and it ends with four things for him to decide.
*On the website, 24 Dec* (owner: "Also add the "Plan for 1828" document into our planning documents for Settlement on
the website"): two pages with the design documents (`design/plan-1828.html`, `plan-1828-2.html`), built from the plan
file by `sitegen/plan_1828.py`, the sketch redrawn as a map, a "Where the game stands" box at the end. Its four
questions are on the decision tree, open, under "When does a second zone open?", with his words of 22 Dec; the sun
decision below is on the tree too (Time). Two corrections made to the plan on the way, and told to him: it said
"eight sites" over a table of nine (now: eight in the land, and the narrows beyond it, which is what step 55 always
said), and it left out the name the game already has for the road's upper end, Carrow (`roads.json`, step 31; Haldane
and Carrow are both placeholders, so the names are his). The idea tracker on the site was not given rows: that page
is at its length limit, and nothing in the plan is decided yet.
**Memory, paths and a director (owner, 24 Dec).** "Build deeper memory and options for the game. We need more paths
that the family can take. / I'm wondering if having some sort of small localized LLM model built into the game who's
sole purpose is to give the game direction would be good. Something that actually handles how the game progresses."
Claude: a director, yes, by rules, with the record as its memory. A model built in, no: a saved game has to play on
the same way, the tests have to be able to say what happens, a path exists only if the simulation has rules for what
follows it, and a model is gigabytes beside the game. A model advising the director is worth trying. Owner: "So could
we have the director in the game then give an experimental option to link to Ollama to have it talk to the language
model of our choice? I'm thinking a 4B model well-tuned would be a good supplementary piece." Yes: **decided.**
- *Three layers.* Memory (step 54: the record read back, and the count of dealings). Openings (the family's paths:
  each with rules for when it opens, what it asks, and what it leaves behind or closes). The director (which opening
  comes forward, and when).
- *The director is rules,* in the simulation, so a game with no model plays as it always has and the tests cover it.
- *The link is outside the simulation* (the core knows nothing of it): an experimental setting, off by default. It
  sends Ollama, on the same machine (`http://localhost:11434/api/chat`), the valley so far and the openings the rules
  allow. The reply is held to a fixed form (Ollama's `format`, a JSON schema in which the choice is one of the ids
  offered). The pick comes back like a player's answer and is written into the save; no answer in time, or a bad one,
  and the rules pick. A saved game replays from the save, never from the model.
- *The model is the owner's choice,* by name in the settings. A 4B model (Gemma 3 4B is 3.3 GB on disk) suits choosing
  among a few options and writing a paragraph; it is weak at arithmetic and at long records, so the rules keep the
  facts. "Well-tuned" can start as a Modelfile (standing instructions, a low temperature) on a base model; the
  save's log of what was offered, what was picked and what followed is the material for training later.
- *Order proposed* (his to change): step 54; the director with the first openings; the link; then the country. The
  plan, for him to strike from and add to: `docs/plan-the-director.md`.
- *Built the same day:* the director with two openings (step 55) and the link (step 56); see their sections above.
  Still his: the other four openings, the valley meeting, whether the model writes the words, the hard road.
- *On the website, 24 Dec.* Asked "Want me to add the director plan to the design documents on the website, as I did
  with the plan for 1828?", he said "Yes." `sitegen/plan_director.py` builds `design/plan-the-director.html` and
  `-2.html` from `docs/plan-the-director.md`, with a "Where the game stands" box; a tile on the design page; its
  questions linked from the decision tree.

**An opening screen, a choice of land, scenarios (owner, 24 Dec, evening).** "So here's the other ideas. 1.) We
should probably have an intro screen that gives you the game modes and load/save. 2.) Real city terrain building
option or play on a computer-generated landscape. 3.) I'm considering scenarios. These were fun things in the earlier
SimCity games. Adding decision making factors for cities everything from basic things (population growth,
waste/traffic management, implementation of new transport) to worst (earthquakes, Mt. Hood/Rainier eruption,
hurricanes, tornados, even post-missle/nuclear strike) would be interesting challenges." The first is built (step 57,
"The title screen", above); the other two are ideas, not yet a go. How they fit, as told him:
- *The opening screen is the frame for the other two.* **Built, step 57.** New game there lists the ways to play;
  a choice of land and each scenario become lines of that page as they are built. (The director's link stays in the
  Game section: it is an experiment, not a thing to meet at the door.)
- **The first two are built (step 58, "The first ways to play", above): the flood year and a summer of frost; and
  the third (step 59, above): the hungry winter, in a valley with families in it to start from.** What was said
  before them:
- *A scenario* is a place and a year to start from, what happens there, a goal with a date, and a measure. Built on
  24 Dec and ready to carry it: the director brings what happens (an opening can be an event with no good answer),
  and The valley so far with the count of dealings is a measure. A new world is new now (step 55), which a scenario
  that starts clean depends on. *Of the valley's own time, with what the simulation has* (floods, sickness, frost,
  hunger, thirst): a hungry winter (the owner's own of January 1826 is a saved game), a flood year, a fever, a
  summer of frost such as 1816 was. *A city's troubles* (growth, waste, traffic, new transport) and *the worst*
  (earthquake, an eruption of Hood or Rainier, hurricane, tornado, a strike) need a town or a city to happen to,
  and a real place each: later. Tone for the worst: what a place decides beforehand and how it recovers.
- *Land.* A made landscape first: it must give what the simulation needs (a creek with a ford, meadow near water,
  woods, stone, high ground, a line for the road), checked, and the same seed must make the same valley. Real
  terrain later (already so decided, 24 Dec): elevation and water from public surveys; the woods and grass of 1824
  by rule, since nobody mapped them; map data's terms (OpenStreetMap asks credit and share-alike) looked at before
  anything ships.
- *Order proposed:* the opening screen (done, step 57); the first scenarios on the valley (two done, step 58); a
  peopled valley to start from, and with it the hungry winter (done, step 59) and a fever (the rule is written,
  step 60: sickness that passes from person to person, with a switch; no way to play is built on it yet); the
  country; a made landscape; real places; the city's scenarios when there is a city. His to change.
- *Raised by step 59, for a later step:* a second look at the hungry winter once a careful player has tried to keep
  the sow; whether a way's start record should be one of several (other seeds, other histories: a valley that
  thinks ill of the Hales); a quicker laying out of the township (1.7 s in one go).
- *Raised by step 60, for a later step:* a way to play built on the rule (a winter the canker rash comes: a goal
  that is the player's to meet would have to be found first, as for the others); the hungry winter with a fever in
  it, if the owner wants one; other sicknesses, each a few lines of data (measles, the whooping cough; smallpox,
  and the kine pox given against it, which New England knew by then); neighbours watching with each
  other; the school broken up by the district's decision, not a count; whether sickness should come the same in
  every game, as the weather does, or the weather differently in each, as sickness now does.

**Unreal for Settlement? Not for now (owner, 24 Dec).** "Also what would be the requirements if we moved this to
Unreal Machine? I think I want to stay in GoDot for now. Licensing becomes more complicated once the game goes to
Unreal is my understanding." What a move would take, as told him: (1) *the rewrite*: the simulation is 18,615 lines of
GDScript in 25 files, the panel, views and camera 8,700, the checks 5,759 (1,147 of them) and the tools 5,184; all of
it written again in C++ or Blueprints, the checks first, since they are the measure of having got it right. The 12
rules files, the world records and the saves are JSON and carry over as they are, because the simulation is kept
apart from what draws it. (2) *the machine*: Epic's page for developing on a Mac asks for an M1 or M2 at the least
with 16 GB of memory, and recommends an M3 with 32 GB; the game is tuned for a MacBook Air. (3) *the license*: Unreal
is free to use, with a 5% royalty on a product's lifetime gross revenue past $1 million, and Epic to be told when a
product starts taking money; Godot is under the MIT license, which asks only that its notice be kept. Not legal
advice. So: Godot stays. Unreal is tried only for the look of the Los Angeles scenario.

**His answers to the plan (24 Dec): three decided, one put off, one asked back.** First, whole: "Invented country? /
The meadows below should be a community decision unless the Hales turn out to be authoritarian. / Beavers…wait a
little longer. / Which traits? / Clark Beddows minds the herd, doesn't he?" Then, answered: "Ah okay. Clark eventually
takes over I think." and "Yes make up the hills. However using real terrain should be a future feature and we have
shown the path with Open Street Maps."
- *Invented land: decided.* "Invented country?" he asked first; the plan's word meant the land round the valley, and
  the question is reworded wherever it is asked (plan §12, the tree). Told so, and advised to invent (the valley, its
  tests and his save stand on made-up ground): "Yes make up the hills." **Real terrain is a future feature**, "and we
  have shown the path with Open Street Maps": the Los Angeles County map, whose streets, water and buildings are from
  OpenStreetMap and whose ground is the USGS 3DEP survey's. So the region record made for the invented hills has to be
  one that real ground can fill (plan §11).
- *The country: built, 25 Dec (step 61).* The nine squares, the sketch beyond them, the land drawn, a map. See "The
  country round the valley" above. Still wanted from him: the creek's name (the valley's record has been called
  "Hale's Creek" since November, shown nowhere), the river's, the county's; and what the frame time is on the
  MacBook Air (the Game section's button says).
- *The sites, and finding them: built, 31 Dec (step 62).* Seven in the land and the narrows; heard of, seen,
  measured; by the way, by report, on purpose. See "The sites in the country, and finding them" above. Next in the
  plan's order: the meadows below (hay and pasture off the home zone, and whose they are: his answer of 24 Dec,
  "a community decision unless the Hales turn out to be authoritarian"). The beaver meadow still waits on him.
  New for him: should the land be hidden until somebody has seen it; should the valley of 1826 be made again
  knowing what three years would have found. (The second answered, 1 Jan: "I think we have to remake." Done, step
  63. The first is still his.)
- *The meadows below: built, 1 Jan 2027 (step 63).* On his "yeah add the meadows". See "The meadows below" above:
  asked once somebody has stood in them; settled by the families, or by the household alone where it has the say;
  in common, in shares or first to stake; hay from them, and the herd on the aftermath of a common. Left with him:
  the numbers (above); whether a household alone in the valley should be able to mow there before there is anybody
  to settle it with; and Clark Beddows's offer for the herd, still not built, its terms still his.
- *The meadows below: decided.* The families decide, the Hales' voice among them; if the Hales have turned out
  authoritarian, the Hales settle it alone. (29 Nov had it coming: each household's position from its circumstances,
  and Abel arguing for private ownership "may fit later if he turns out to be 'that guy'".) It would be the first thing
  to act on the children's tally (`Exchange.witness_label`: `saw` = shared, traded, kept, refused, exploited, earned,
  for each child of 6 to 15; today only `Money.outlook` reads it, for the child's card). **Open: the test for
  "authoritarian".** What the record has to judge by: every request with the Hales' answer (`requests`: kind and
  status), each family's regard with its reasons, the tally, `roads[0].share` (together, ourselves, neighbors),
  `township.irrigation.choice` (shared, each, later), `township.led_by`, the terms of each lease (free to
  exploitative), Reed's spot (free, coin, work, share).
- *The beavers: later.* Step 57 is out of this round; the square upstream is plain land until they come in.
- *"Which traits?"* Asked back. Claude's list, seven kinds, each read from a record already kept (plan §7): how the
  valley began; how it decides; how it treats people; what it lives on; what it holds in common; what it has been
  through; what it knows, and from whom. "How it decides" is the one the meadows need.
- *Clark Beddows eventually takes over the herd: decided.* Asked first as "Clark Beddows minds the herd, doesn't
  he?"; in the game he didn't (the turns of step 53 were the stopgap while it was open). Told so: "Clark eventually
  takes over I think." So the turns stay as the beginning. He comes back in May 1827, the month the herd goes up
  (`settlers.json` household_000016, `drover.gd`), and settles if the Hales find him a place (lodge, lot, or pass);
  turned away, the turns go on. **Open: when he takes over, and on what terms.** Proposed: he offers it himself in
  the spring of 1828, once he has built and the herd has had a season of turns, as Ezra Pratt offered his curing, and
  the families with cattle answer him.
- *His own game* (the save of 9 Dec, at 25 May 1827), read for this: Clark came back on 20 May, lodges in the old
  cabin for work, has cattle on the pasture and has taken a turn. Nine other households; nobody dead, no family gone.
  Every request for food, firewood and hay given (4, 3, 3); the Ashbys wintered in the old cabin free; the trail cut
  together; a shared ditch agreed; Reed's spot for coin; nine travellers put up. Thomas has seen shared 30, traded 42,
  the hay money 18 times, kept, refused or exploited 0. By any test these Hales are not authoritarian: in his game the
  meadows go to the families.
- *Order proposed, not decided:* the valley so far (traits) first, since the meadows need its reading of how the
  valley decides; then the land, the sites, and the meadows below, with Clark's offer in the same spring.
- *On the site the same day:* plan §7 (the list) and a new §13 (his answers); the map's beaver meadow marked put off;
  the plan's branch of the decision tree on a page of its own (`decisions/the-land-round-the-valley.html`), because
  the land-and-water page was nearing its length; "Who minds the herd?" decided, with when and on what terms open.
  The summer pasture's decisions moved off Food and animals, which had reached 8.8 screens, to a page of their own
  (`decisions/the-summer-pasture.html`); "Invented land" decided, with "Real terrain as a feature?" under it, later.
Proposed, not decided (put to the owner the same night): the 1828 adjacent land is where the region first shows, the
valley's place in its watershed with the sites that are there, not only more pasture; the Hales' valley, a made-up
place with snow and maple sugar, gets an invented region with sites of its own, in a frame that real ground (Los
Angeles County as it stood in 1824, say) could fill later. Open: invented or real ground; which traits; whether far
events are history given or worked out.
The same night, on the main game's sun (it rises on bearing 210, stands straight overhead at noon and sets on bearing
30; found while mending Los Angeles's): **"Yeah leave the sun alone."** It stays, and so does Larkin Hollow's. Only the
Los Angeles engine's was turned.

**The adjacent land, from about 1828 (owner, 3 Dec) — next.** The summer pasture is built (step 53). "I'm thinking maybe
1828 as it becomes clear that the uplands will not support long-term hay needs, that is where the adjacent land starts to
come into play." And: "This could also be where further exploration starts to occur and region building starts." So:
the second zone, pasture first and farmland later, and the start of exploration and region building. Step 53's
measurements support the timing: in 1828 the high ground can feed the herd or give hay, not both.
Who minds the herds: "much like how Reed has his store, perhaps a character could handle the pasture care. We've decided
Clark Beddows comes back at some point. Maybe he's the guy for this. Maybe someone else. Hold off on finalizing that for
this turn. Plan on Beddows taking on the role, but don't push that to the website yet. I want to think about it." So
the plan is Clark Beddows; the build keeps the minding generic (turns) until the owner decides, and the website says
only that who minds the herds is open.

**The first two years: what's missing (owner, 1 Dec: "are there any gaps in the first two years' game play that
we've missed that should be filled? Not just obvious things but subtle things that would make game play more
realistic.").** Proposed, not built; the owner to choose. From a new game played unattended, 1 March 1824 to 1 May
1826 (seeded; every request answered), and the code:
- *What the run showed.* The adults did under 4 hours of real work a day and spent about 9 "Tending the homestead"
  (the idle state). The children (8–10 and 5–7 then) were "Playing near the house" about 11 hours a day. The woodpile
  ran out on seven nights between 10 February and 3 March 1825 (on 1 March health stood at 94–98, nothing more); the household burns under three cords
  a year and keeps a week's wood. Nobody fell ill except from bad water (the flux is the only illness), nobody was
  hurt, nobody was born. The first frost came on 10 October both years (a fixed date). On heavy-rain days everyone sat
  indoors with nothing to do (about 290 hours each).
- *The big ones.* (1) A working year: the season's background work fills the hours survival leaves (winter: cutting
  and hauling next year's wood, rails, shingles, tool handles; March sugaring; spring clearing and planting; June
  hoeing; July haying; autumn harvest and husking; November butchering, lard, candles; wet days indoors: shelling corn,
  mending, spinning), so an hour given to a neighbour comes out of something. (2) Wood at its real scale and rhythm:
  an open-hearth New England household burned 30–40 cords a year (a stove far less); cut in winter, sledded on the
  snow, stacked to season; felled from the Hales' own land, so the woods recede and the clearing grows; a fireless
  night in February is dangerous. (3) The first field: trees deadened (girdled) the first spring, corn planted among
  them; log-rollings with the neighbours; the heaps burned and the ashes sold as potash, a new farm's first cash.
  (4) Children's chores by age around school hours (eggs, kindling, scaring birds off the corn at 6–8; water, wood,
  the cows, dropping seed, hoeing, gathering at 9–12; an axe and a gun after). (5) The work of the house: hearth
  cooking, baking, washing day, soap in spring, candles after butchering, butter, spinning and sewing (clothes wear
  out). (6) Births: Martha is 25 in 1824 and no child is born; a child every two years or so was usual; pregnancy and
  a baby change who can work, and childbirth was a danger. (7) Sickness and accidents: fever and ague on low wet
  ground in late summer (from western New York westward), axe cuts, a falling limb, winter colds; days lost at harvest.
- *Subtler.* (8) Daylight: about nine hours in late December, fifteen in June; the household wakes at six all year.
  (9) Frost from the weather, early and late (already listed under "Smaller follow-ups" below). (10) Game that thins
  near a growing settlement; hunting trips get longer. (11) Squirrels, raccoons and crows in the corn, deer in the
  garden, wolves at the pigs. (12) Hogs that roam the woods on mast, earmarked and registered; fences to keep stock
  out of the crops; a hog reeve and fence viewers when the township forms; mast years. (13) Going to mill: a hand
  mill or a mortar first, then a long trip and the miller's toll; a mill in the valley as a turning point. (14) Maple
  sugar: the game starts in sugaring season. (15) A day of rest, a circuit preacher, husking bees. (16) Land title:
  the claim is unrecorded and the 1826 township has no deeds; on federal land after the 1820 Land Act, cash only,
  $1.25 an acre, 80 acres the least ($100), so the hay money has something to be saved for; in northern New England
  or New York, a proprietor or land company, often on credit. (17) Letters, paid for by the one receiving them: up to
  25 cents a sheet from far away.

**A finer look (owner, 30 Nov: "Would it be possible to see what the game would look like with a higher quality
rendering").** A preview only, `scripts/world/fine_look.gd`, applied by `tools/playthrough_shots.gd -- look` to the same
moment as the plain look: varied ground colour (noise over metres and tens of metres, dry patches, rock on the steep),
three-tier conifers each with its own shade, MSAA, 4-split soft shadows to 420 m, filmic tone mapping, light glow, a
richer sky, a clearer creek. All in GL Compatibility. Forward+ runs (Vulkan, software) and adds SSAO and SSIL, but untuned
it looked flatter. Bigger gains would come from art (textures, models), not settings. The default look is unchanged.

**0.0.4 extended: 1827 and the schoolhouse (owner, 30 Nov). Built in steps 36-40 (above).** "There needs to be more development before we can get to
the second block of land. So I think we're kind of in 0.0.4 extended here.....trade could be a factor. I think by 1828 we
need to have a school house built. One of the families needs to bring a teacher. 1827 I think will be a year of significant
growth under the current path." Get through the winter of 1826; more families in spring 1827; a schoolhouse by 1828; the
beginning of town infrastructure. Owner, later the same evening: possibly rapid, "Could the map support 20 plots?" (measured
in the step 28 game, spring 1826: 143 acres in the zone, 119 gentle and off the creek, 109 of it unclaimed, 105 also more
than a metre above the banks; room for a mix of small farms and village lots, not 20 six-acre farms). "In the winter of
1826, realizing more are coming, Thomas Hale sees the development and starts planning with the others to set up more
established township" (Thomas is 11 that winter). A trading post in 1826: an individual, no full cabin or large claim, the
post and his quarters on the wagon trail, the spot negotiated across the trail from the Hale plot; in 1827 perhaps a store
run by him. The schoolhouse: "Mrs. Ashby commissions the school house. The families work together on it and each
contribute labor"; the Hales always take part, and it always raises good will toward them ("If they're despised, the
others become less wary and see another side of Abel Hale"). Owner's answers: 8-12 households over 1827; plots a split
between village lots and small farms, "early comers getting first access to the lower lands and larger plots and later
comers being forced further from the creek"; the trader negotiates with the Hales; who plans the township is an in-game
choice (Abel with Thomas at his side, the owner's pick; Thomas leading; or Thomas leading a later round). The teacher (owner): "I think the Ashby wife is the prime candidate to be a teacher and
establish the school" (Sarah Ashby, b. 1799). Later: "a user could completely stunt the growth path... a thought for later."

**Which way the default home lot lies: decided (step 33).** A 7.5-acre square; 12 acres the cap.

**The 6 m strip between the Hales' lot and the Pratts' (owner, 30 Nov).** Left by his re-marking. Keep it ("That may
be strategic later, although it shouldn't become the game's default state"): newcomers still stake with no gap.

**More between the Pratts and the Hales? (owner, 30 Nov: "Maybe.")** Partly answered in step 34: work offered for food, learning from the Hales' ways.

**Traffic on the wagon trail (owner, 29 Nov; built in step 31).** (1) Travellers are seen
coming and going along the trail (along the old tracks before it's cut). (2) Wagons cross at a ford, which can't be
used in high water; a more substantial bridge once there are more people, target 1830. (3) Light wear, shared upkeep;
in the longer term a sort of "highway department" that in time becomes the real one, years or decades off.
(4) More traffic once it's cut: the cut is part of a longer improved trail that should connect two larger cities.
Not yet, but eventually: a railroad and a rail depot (owner, 29 Nov).

**Hay for barter, and neighbours who can help (owner, 29 Nov).** "We're not in a position to barter surplus hay, and
our neighbors aren't in a position to give us hay if we're short." Step 28: hay ricks raise what the Hales can store;
the Whitcombs' cattle graze and eat hay and the Whitcombs make their own; hay goes in deals and loans both ways.
Later: the meadow itself isn't limited yet (only the hands, the weather and the haying window are); when the second
block of land opens, hay ground becomes something to clear and claim.

**Later on the road:** a substantial bridge (target 1830); an informal road crew, a "highway department", and in
time the real one; a railroad and a rail depot.

**The second zone: farmland, and later perhaps suburbs (owner, 29 Nov).** The adjacent zone is where agriculture
grows; the first zone stays the home lots and, in time, the village. Before it opens: how people and wagons reach it,
and perhaps irrigation. Much later (after the First or Second World War), the farmland may give way to subdivisions,
depending on how the town and suburbs grow, or be kept as farmland. A choice, not a script. Keeping the Hales' starting
lot small (7.5 acres) is part of leaving room for this.

**The Hales' first cabin by the creek (owner, 29 Nov).** Their first shelter, by the creek, was replaced in the first
year by the log cabin on higher ground once they saw how the creek floods. It now stands empty. It could be let to an
early settler, for money (scarce in 1825) or in exchange for goods and services. Open question: how exactly is it used?
Options to weigh:
1. **Lodging a newcomer family while they build** (a season, not years): paid in work (help at the Hales' haying or a
   cabin raising), a share of their first harvest, or a little cash. Closest to how it really went.
2. **A hired hand's quarters:** a single man who works for the Hales for board and the cabin (the start of wage labour).
3. **Rent in goods or cash** from a family who stays: the Hales as the valley's first landlord (feeds the co-op vs
   landowner question).
4. **Later, a common building:** a first store, a meeting place, a school — something the valley uses.
Whatever the use, **the flood risk is a signal**: do the Hales tell a tenant why they moved out? Charging full rent for
a house they left because it floods, or letting it cheaply with a warning, is exactly the kind of act that should shape
how neighbours see them, without the game saying which kind of family they are. Mechanically: a household (like the
Pratts) can live in a building it doesn't own; a lease record (who, what, terms in money/goods/work, start, end) in the
save; terms paid on a schedule; the tenant's own story (they may buy land and leave).

**Meat preserving (owner, 29 Nov: next set of features).** Smoke-curing came first, through the Pratts (step 20). Still
to come: salt as a traded good, brine and dry cures, lard, sausage, a shared butchering day. See the roadmap.

**Spoilage as compost (owner, 29 Nov) — built in step 21; manure and the heap's place on the land still to come.** The owner grew extra garden "in anticipation that more are coming", and
noted: "The issue may be spoilage but at the same time that can be used as compost." Today spoiled food simply
disappears. Shape for later: spoiled food (and manure from the barn, privy contents with care) goes to a **compost heap**
that matures over months; working compost into a bed raises its yield the next season (a soil-fertility value per bed,
which also falls if the same crop is grown year after year). Historically, scraps and spoiled potatoes went to **the
pigs** first, so spoilage could also feed them. Ties to the water model (a heap near the creek or the well leaches)
and to exchange (surplus or compost to trade with newcomers).

**Better graphics, more definition (owner, 29 Nov).** "While the focus should be on building out the simulation, I know
that we have to be able to render better graphics than this." Options in the Compatibility renderer: a terrain shader
(grass, dirt, rock and mud by slope and wetness, detail noise, snow), better trees (several species, layered crowns,
size and colour variation, a little wind), ground cover (grass tufts, shrubs, fallen logs), materials on buildings
(logs, bark, shingles, stone), softer shadows, antialiasing, a sky with a sun and tonemapping. Forward+ would add
ambient occlusion and better shadows, at a cost on a MacBook Air and on tablets.

**Design documents from the owner and Peter (ChatGPT, "O.G. Pete"), arrived 29 Nov.** Two documents, now on the site
under Design docs: the *design handoff* (36 sections, six parts: lessons from SimCity 2000/3000/4, Societies and
Cities: Skylines; politics before government; the farmland question; community character; Godot implementation; the
next milestone) and Peter's response to *the first community agreement*. (If the owner mentions Peter, that's who.)
They guide, not dictate (owner: "concepts accepted, modified, or rejected depending on what works best for the flow
of the game"). What we take from them so far:
- **Benchmarks:** SimCity 3000 for accessibility (understandable, few clicks, humour); Societies for social character,
  but character must come from behaviour, never from buildings as currencies; SimCity 4 for regions; avoid Skylines-style
  micromanagement. A bigger settlement should mean more important decisions, not more clicks: institutions take over
  work the player did by hand (water: fetch → reserves → communal well → water authority → regional rights).
- **Event types** (Peter): foundational event (the first agreement), player decision (the farmland question), emergent
  event (e.g. a dispute over founders' privileges), historical consequence. Useful for labelling decisions.
- **The farmland question** (cooperative / private / mixed / postpone), triggered by conditions, not dates: two
  established households, a real need for more food, farmland identified in a second zone, resources to start, no
  existing owner. Ownership and distribution are separate systems (a co-op can distribute unequally; a private farm can
  pay well). Not yet: it needs exchange with careful bookkeeping, then ownership records and labour accounting.
- **Bookkeeping rules** for exchange: nothing duplicated in a transfer; ownership separate from inventory; labour
  attributed to people and households; every change in wealth traceable; shortfalls become recorded obligations.
- **Decision engine:** reusable decision definitions (conditions, participants, options, effects, history), never
  re-presented once resolved. The first agreement (now fired on a date in settlers.json) should become its first entry.
- **Saves:** never invent political history in an upgrade. So record founding households now, while it's true
  (Peter: the Hales and Pratts grandfathered their own claims — a founders/newcomers distinction for later).
- **Pushback (Claude, waiting for the owner):** in the sample farmland card Abel argues for private ownership. To keep
  his motives open, each household's position should come from its circumstances or from what the player has had the
  Hales do, not from a scripted line.
- **Humour** is asked for and currently missing (plain journal and pop-ups): petitioners, a livelier journal, "the
  suspiciously wealthy relative" (a Call Cousin Vinnie successor).
- **Not yet, by design:** parties, elections, a full money economy, police, surveillance, thousands of agents.
- Schemas in the handoff are guides; keep the game's existing ids and records, extend rather than duplicate.

**The first political question: who owns the farmland? (owner, 29 Nov)** When claims fill up and a second zone (the
agricultural land) opens: is it a community co-op, owned in common, or does a dominant landowner take it? An early
political decision with long consequences (tenancy, labour, who holds power, how disputes are settled). Talk about the
second zone after some claims are taken.

**Beavers (owner, 29 Nov).** A beaver dam upstream as early natural flood control: the pond holds back flood peaks and
keeps water in dry spells. A real choice: trap them for pelts (money, a trade good) and lose the dam, or leave them. Their
pond floods some land, and a dam can fail in a big storm (a worse flood all at once). Fits the creek model (a store that
releases slowly). Possibly the first wildlife system.


**Improving and expanding houses (owner, 29 Nov: "an option to expand/improve the cabin after building … probably only
when others start to show up").** Houses as things you add to, not replace: a lean-to or second room, a loft, a plank
floor, a stone chimney in place of stick-and-mud, chinking, glass windows, later clapboard. Many depend on neighbours and
trade (a mason, a sawmill for planks, glass). Ties to house quality: warmth and firewood use, health in hard cold,
storage, morale, chimney-fire risk. The original homestead can be improved rather than made worse. Comes with
neighbours (0.0.3) and early trades.

**Co-ops and shared animals (owner, 29 Nov).** As settlers arrive with their own animals: borrowing a boar or a bull,
a shared bull, butter and cheese co-ops, butchering days with neighbours swapping labour, and salt (which a homestead
can't make) as an early trade good. Grows out of individual favours into organised institutions, like water.


**Water and waste are one system, with the creek in the middle.**
- Water storage grows by steps: barrel → rain barrel → cistern → well → pipes. Wells matter when the creek is far, dries up, or is fouled.
- Human waste: a privy, and where it goes matters. Too close to the water source → contamination → sickness (dysentery). The homestead record already has `"sewage": false` in its utilities.
- The creek should be modelled as shared and flowing once there is a second household: what an upstream household does reaches the household downstream. This is the kind of collective problem the design says government grows out of (who maintains the well, where privies may go).
- Not all waste is a problem: ashes, food scraps and manure → compost → garden fertility, which gives gardens a long-term upkeep need.

**Region and climate as a choice (owner's idea, 2026-11-28).** Choosing where to settle should change everything — it's a scenario selector. The climate is already data (`weather.json`), so new regions start as new climate files plus terrain and water.
- Example: the Los Angeles basin. Great for agriculture and with ample water for a small population; as it grows, water becomes the constraint (the William Mulholland story). Flood plains: a cheap, fertile, flat site that floods.
- Weather outside the region matters as the settlement grows. LA in 1824 lived on local water and local flooding; by 2000 it depended on water from elsewhere in California and on snowpack as far away as the Rocky Mountains, shared with other cities (Las Vegas, Phoenix) under water agreements made a century earlier.
- Implications for the design: model watersheds (where water comes from, not just where it falls), regional and long-range weather, water rights and agreements between settlements, flood risk by terrain, and drought. These belong with the regional layer (0.6.0+), but the water data model should be built so that a settlement's water can later come from outside it.

**Expanding the map: zones on a region, with fixes for SimCity 4's weak spots (2026-11-28).**
- One huge continuous map means everything loaded and simulated in full detail all the time: memory and CPU grow without
  limit, save files balloon, and past a few km Godot's 32-bit coordinates jitter (needs origin shifting or a double-precision
  build). Memory matters: the owner's baseline machine is a MacBook Air.
- So: a region made of zones (a few km each). The zone you're in runs in full detail; other settled zones run on summary
  models; regional systems (rivers and watersheds, roads, trade, migration, weather) sit above the zones so nothing stops at
  a zone edge. Inside a zone, the playable area grows (today's 256 m valley is a sample of a zone).
- Memory budget principles: only the active zone holds full detail (people, plants, path cells, meshes); other zones are a
  few numbers each; draw repeated things as instances (trees, paths, crops); stream or chunk terrain; keep save files lean
  (summaries for distant zones, history kept but compact). Set and check a memory target for the MacBook Air once terrain
  and zones exist.

**Decisions taken (owner, 2026-11-28):**
- **Regional coordinates — yes, done.** Positions in records are metres in the region's frame; every record carries its zone
  id. The first zone sits at the region's origin, so today's numbers didn't change.
- **One shared clock — yes for now, revisit.** Keeps history consistent (a neighbour can't be in 1950 while you're in 2010).
  Owner's concern: a shared clock means settlements you aren't watching carry on without you, which could feel like neglect.
  Idea to explore: a "time machine" — versioned save snapshots you can go back to (not just a versioned file format).
- **Water as a regional network — yes, and early,** well before anyone builds aqueducts. The player needs to *see* strain
  coming to make decisions about moving water between places, flood control and irrigation: creek flow through the year,
  how much is drawn and by whom, quality, how close to the limit. Signs of strain should appear while the settlement is
  still small, so the big decisions later are informed ones.
- **Every system summarizes itself — yes.** Households, food, labour, water, buildings: each can report totals, which is
  what distant zones run on and what strain indicators are built from.

**Water comes sooner than the roadmap says.** The Hales' house is ~11 m from a creek, and it rains and snows. The creek won't stay the same, and floods won't wait until 1905. Next steps, in order: real terrain with elevation (the valley is flat); a
living creek (rises with rain and spring snowmelt, low in dry summers, floods its banks, freezes); flood risk by ground height
(the house, garden, cellar); then irrigation ditches and rudimentary flood control (banks, raised ground, drainage) as more
settlers arrive. The roadmap check is in `docs/roadmap.md`.

**Smaller follow-ups:** frost dates driven by the actual weather (first night below freezing) instead of the calendar; drought (dry spells hurting crops unless watered); snow on roofs; the creek freezing over in hard winters.
