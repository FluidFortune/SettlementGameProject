# Roadmap — living copy

The design site (`website/`, section 06) has the original roadmap. This file tracks where the game actually is against it,
what we've added, and gaps found when checking it. Check here before each build; update after. Milestones are flexible —
"add mechanics when the community needs them" — so the point is to not miss things, not to follow the list blindly.

Current version: **0.0.4**, under way since step 22 (project.godot says 0.0.4). Plan, in the Early-Game Expansion
document's order: step 22 the creek as a barrier and the footbridge, with a 1 March start (done); step 23 visitors, salt by
barter, Clark Beddows, the bull and the improved stove, sloping sites on stone piers, a 7.5-acre starting lot, a side
panel that folds away (done; the owner started a new game after it); step 24 the project queue and neighbours ready for
winter (a woodshed, an autumn stockpile, then asking the Hales for firewood). Step 25 traffic and the wagon trail behind the Hales (summer 1826); step 26 claims as property (founding households, holdings, leases) and hay for the winter; step 27 the third family, the Whitcombs, in spring 1826, with a bull and cows; step 28 hay (ricks, the Whitcombs' cattle on hay, hay in trade, no premature warnings). Step 29 the fourth family, the Ashbys, in autumn 1826, leasing the old cabin at a rent the Hales set. Step 30 land changing hands (strips, rights of way, a leaving family's claim, renting an absent owner's cabin); step 31 traffic on the trail (passers between two towns, the ford, wear and shared mending); step 32 saves you can name and go back to (and the land saved the moment it changes); step 33 thatched ricks, the square 7.5-acre lot, the hay barrack from 1828; step 34 families learn; step 35 hay sold to travellers for coin, the first money. The 0.0.4 plan is done; deeds and a land office come later. **Next: 0.0.4 extended** (owner, 30 Nov): get through the winter of 1826; more families in spring 1827, a year of significant growth; one family brings a teacher; a schoolhouse by 1828; the beginning of town infrastructure; trade as a factor. The second block of land waits until after this. Later: what happens when a player stunts the growth path. The owner's long-range thinking is kept on the site under Thinking forward (roadmap.html).

Previously: **0.0.3** — the 0.0.3 milestone (second household and exchange) is complete as of 29 Nov: the Pratts
arrived (step 18) and the households trade goods and work (step 19). Next: 0.0.4 (paths, movement, land ownership).
Bump `config/version` in project.godot when a milestone is reached.

## Original milestones and status (as of 2026-11-29)

| Version | Original objective | Status |
|---|---|---|
| 0.0.1 | Terrain, creek, first house, persistent world | **Done** — real terrain and a living creek added 28 Nov; checklist 13/13 |
| 0.0.2 | Survival and resource management | **Done**: individual needs, health, death; priorities; spoilage; storage |
| 0.0.3 | Second household and exchange | **Done** 29 Nov: the Pratts (step 18); exchange of goods and work, ledger, debts, requests, regard (step 19); lending a hand with what neighbours are building, change work (step 46) |
| 0.0.4 | Paths, movement, land ownership | **Under way**: paths and informal claims (early), the creek and footbridge (step 22), visitors and Clark (step 23), the project queue (step 24), the wagon trail (step 25), claims as property (step 26), the third family (step 27), hay (step 28), the fourth family (step 29), land deals (step 30), traffic on the trail (step 31), saved states (step 32), ricks and the square lot (step 33), families learn (step 34), hay for coin (step 35); **0.0.4 extended** (30 Nov): Jonas Reed's trading post (step 36), the township and talk of irrigation (step 37), ten households in 1827 (step 38), the schoolhouse (step 39), Reed's store (step 40); holes plugged: families who come together and Reed's book (step 41), the schoolroom on the barn, the Pratts' field, Clark back (step 42); paths the player plots: footpaths, stone walks, lanes, woods trails, wagon trails (step 47) |
| 0.0.5 | Agriculture and occupations | Garden **done** early (crops, seasons, frost); livestock **done** early (cow, pigs, chickens, hay, butchering, hunting); fields, occupations not started |
| 0.1.0 | Functioning settlement | — |
| 0.2.0 | Commerce and communal buildings | — |
| 0.3.0 | Village and organized infrastructure | — |
| 0.4.0 | Population and governance | — |
| 0.5.0 | Technology and industry | — |
| 0.6.0 | Regional settlements and trade | Groundwork: regional coordinates and zones in records (done) |
| 0.7.0 | Advanced transport and utilities | — |
| 0.8.0 | Modern urban, suburban and rural development | — |
| 0.9.0 | Social simulation and street-level exploration | — |
| 1.0.0 | Mature settlement evolution simulation | — |

Note: our build notes called the garden work "0.0.2". By the original numbering, garden/farming belongs to 0.0.5. Going
forward, versions follow the original table above.

### Built that the roadmap didn't list
Weather and climate (only implied by "Environment: resources/weather" in the architecture); food spoilage and the root cellar;
rain barrel; construction by the household with real timber; skills; life histories; US/metric units.

## Gaps found when checking the roadmap

**Ahead of their place in the roadmap (needed sooner than listed):**
- ~~Real terrain (elevation)~~ — **done** 28 Nov (valley, floodplain, terrace, hills).
- ~~A living creek~~ — **done** 28 Nov (rain and snowmelt, floods, low water, ice; flood risk; families take refuge).
- **Irrigation and rudimentary flood control.** Ditches from the creek to gardens and fields; raised ground, banks and
  drainage. Comes with fields and the second household — earlier than "organized infrastructure" (0.3.0).
- **Water as a network with visible strain** — well before aqueducts. See design notes (Considering).
- **Sanitation and waste.** The roadmap only has "sanitation" in the electrification era; privies, contamination and disease
  matter from the second household on.

**Not on the roadmap at all:**
- Region and climate choice as scenarios (owner's idea; LA basin example).
- Watersheds, water rights and agreements between settlements; flood plains; drought.
- Fire: wooden buildings, chimney fires, wildfire. A classic early-settlement disaster and an early reason for cooperation.
- ~~Livestock~~ — **done** 28 Nov (cow, pigs, chickens; hay, butchering and salting, hunting; barn and coop). Still to come:
  oxen or a horse (draft and transport), breeding the cow, pasture as fenced land, manure.
- Salt and other things a homestead can't make (salt, iron, glass, powder and shot) — the first goods to trade.
- Where people come from: births, children growing up and marrying, settlers arriving. The second household has to come from somewhere.
- ~~Stone as a resource~~ — **done** 28 Nov (quarrying field rocks; root cellar needs stone).
- Save history / "time machine" (versioned snapshots, not just a versioned file format).
- Memory and performance budget as the playing field grows.
- Display settings: units (done), touch controls for tablets (deferred).

## Before neighbours (0.0.3) — the step list (agreed 28 Nov)
1. ~~Real terrain~~ — done.
2. ~~A living creek, floods, flood risk~~ — done.
3. ~~Stone~~ — done.
4. ~~Building a house~~ — **done** 29 Nov (log cabin in six stages; the raising needs two people; move in).
5. ~~Land~~ — **done** 29 Nov: claims as home lots (≤ 6 acres at first; 40 after 5b), marked bounds, redrawing, no overlaps; building outside
   your claim is allowed with a warning. Deeds and a land office come with governance.
5b. ~~A bigger valley~~ — **done** 29 Nov: 768 m (~146 acres), old valley untouched, claims up to 40 acres.
6. ~~Shared water~~ — **done** 29 Nov: waste and the creek (privy, animals, downstream only, dilution by flow), drinking
   water quality, the flux, fetching upstream, a dug well, a flooded privy, the creek leaving your land.
7. ~~Neighbours arrive (0.0.3)~~ — **done** 29 Nov: the Pratts arrive (26 Apr 1825), stake a claim against the Hales' line,
   camp, build a cabin; the first agreement (ways to the water) as a foregone conclusion with a pop-up. **Next: exchange
   between households** (the rest of 0.0.3).
   Settlers stake claims along the creek; the Hales set aside public ways to the creek between claims, so families on
   higher ground can reach the water (owner's design, 29 Nov). Whether the Hales do it as community-builders or to hold
   the reins before there's any government stays open and should emerge in play. Cabins for sale or rent (the Hales'
   first enterprise) come after the first neighbours have settled.

## Next set of features (after the first neighbours) — owner's list, 29 Nov
- **Order suggested by the design handoff (29 Nov, guidance):** exchange with careful bookkeeping → ownership records
  and labour accounting → a reusable decision engine → the farmland question (when its conditions hold). See the site's
  Design docs and design-notes.md.
- ~~**Exchange between households**~~ — **done** 29 Nov (step 19): food, firewood and work move between real stores
  (nothing made or lost); a ledger; debts that fall due, run late or default; the Pratts' requests (food when short,
  help at their raising) with the player's choice; deals the player proposes, judged by the neighbour's needs; what the
  Pratts think of the Hales, from what the Hales do. The Hales stay off other families' claims for timber, stone and
  firewood.
- **The Early-Game Expansion document (29 Nov)** sets an order for the early game: creek crossing restrictions and a
  footbridge, paths, a project queue, visitors and salt, the old cabin as guest cabin, Clark Beddows (Nov 1824, bull and
  stove), the first winter, then the Pratts. Its movement items belong to 0.0.4. The 1824 events (visitors, Clark) only
  play in new games or saves before November 1824.
- **0.0.4 next (paths, movement, land ownership):** the third family under the first agreement (one side of the creek,
  a public way to the water); claims as property records (lease, sell); the Hales' first cabin as the first lease; a
  ford or footbridge and a track down the valley road; founding households recorded.
- **Ezra Pratt's curing offer** — **done** 29 Nov (step 20): on 1 August 1825, with the salt gone, Ezra offers to teach
  smoke-curing for two pigs (a male and a female, to start a herd); a smokehouse goes up on the Hales' side of the line;
  from September Ezra can offer to smoke the Hales' meat for food. Accept, counter or decline. Hard cut-offs: no neighbour
  leaves and no new family arrives before it. The Pratts are now excellent farmers. The children watch how the Hales deal.
- **The owner's answers before 0.0.4** — **done** 29 Nov (step 21): the Pratts can leave (low regard first; hunger only
  after the curing offer); the young boars choice at six weeks and in the curing offer; Rose's cap at 350 lb; scraps and
  spoilage to the pigs and the compost heap; the Hales can ask the Pratts for food. Held: graphics (not yet), Thomas
  (a document coming), the Pratts' woodshed (play on), Bessie and salt (solutions coming), humour (later).
- **Meat salting and preserving** (owner: "something we were going to add after adding neighbors"). Smoke-curing came
  first (step 20). Still to come: salt as the first traded good (the Pratts or a trader bring it), brine and
  dry cures, lard rendering, sausage, and a butchering day with the neighbours swapping labour; hunted game and fish
  preserved too (jerky, smoked fish).
- **The Hales' first cabin by the creek** — empty since they moved up; how it's used (let to an early settler for money,
  goods or work) is an open design question (see design notes, Considering).
- **Owner decisions still open:** a hard second winter without a woodshed for the Pratts (punted: play on and see).
  Bessie's bull and salt as a traded good were answered by the Early-Game Expansion document and built in step 23.

Fire can come either side of neighbours. Livestock was pulled forward and built 28 Nov (the owner noticed there was no meat, and
cited Pink Floyd's "Another Brick in the Wall, Part 2" as the science).

**Possible conflict to resolve:** the site says settlements in a region "grow at different rates" (SimCity 4). With one shared
clock (decided for now), they still can — growth rate isn't time — but no settlement's calendar runs ahead of another's.

## 0.0.4 extended (owner, 30 Nov) — built as steps 36–40
The owner: "We're kind of in 0.0.4 extended here"; 1827 a year of growth; a schoolhouse by 1828; the beginning of town
infrastructure. Built 30 Nov: the trader and his post (36), the township plan and the first talk of irrigation (37), 8–12
households in 1827 (ten, 38), the schoolhouse (39), the store (40). Owner: "We'll plug holes once that's built."
Still open: a user who stunts the growth path; the second block of land (a meadow that becomes farmland); Jonas Reed's
family (may or may not happen, by game outcome); the ditch itself, if the families plan one.

## The code review (owner, 1 Dec) — step 43
"Review and improve all game code." Done with tools over every script and a long unattended run (`tools/soak.gd`); see
design notes. The game with sixteen households plays an hour in 8 ms where it took 68; a heifer no longer milks before
her first calf; the children are in the schoolroom in school hours. Known and left: the simulation still takes the
door's position from the scene.

## The side panel (owner, 1 Dec) — step 44
"The sidebar menu. It's getting too busy… Almost like The Clinician except for the game." Rebuilt: solid, twelve
sections in a grid with a line of summary each, one open at a time, gauges for the four stores always in view. The panel
now costs 2–5 ms a frame where it cost 12.5.

## The hungry winter (owner, 1 Dec) — step 45
The Hales died of thirst on 23 January 1826 in the owner's game: ten pigs had eaten the winter's food (the butchering
task waited from 15 November), and with seven trips of foraging he'd asked for waiting, no water was planned. Now a
store about to run out comes first (water before all), butchering comes in the morning, they hunt in winter, the
animals eat only what the family can spare, the family drinks first, and neighbors look in (and stop asking the dead).

## Hay for 1827 (owner, 3 Dec) — step 48
"All options." The newcomers bring their cows; families with spare sell or lend to those short, before they come to the
Hales; Reed buys and sells hay; hay meadows for the Hales and the families; the firewood gauge at the winter burn.
Known gap (owner, 3 Dec): the wild grass never runs out, so a household can hay faster than its land grows grass. Next:
grass that grows each summer, runs out as it's cut and comes back the next year (step 49).

## Grass that grows back (owner, 3 Dec) — step 49
"Are we re-growing grass every year?" Now the ground grows a summer's grass (the creek flats about a ton an acre, the
hillsides half that, little among the trees); haying takes the nearest standing grass on the family's own ground or
nobody's and stops when it's cut; ground cut early grows a light second crop; the cattle graze the same grass from
spring; it's all back the next summer. Open from it: fences; dry and wet years; the woods' browse running out.

## Learning from what they see (owner, 3 Dec) — step 50
"They should do what they see and hopefully come with knowledge which they also share." Families look around once a
week from the day they come; the best example they can see adds to their understanding; the better they think of the
Hales, the more they copy them; families who came together or worked and dealt together show each other how; what
they know and can do already helps; newcomers bring knowledge of their own. Open: the Hales learning from newcomers.

## A summer pasture on the high ground (owner, 3 Dec) — step 53
"On the hay issue...I think we'll set up a pasture in the highlands that gets grazed by the animals for 1827 as families
arrive." Built: from 25 April 1827 the families with cattle propose the high ground beyond the lots as common summer
pasture; the herd goes up on 15 May and comes down on 15 October, minded by turns until someone takes it on (who: the
owner's call); nobody mows it. Measured against the same games without it: in 1827 the grass by the houses stands
untouched and the families still make a little less hay (30.3 t against 31.9: those short of hay are short of hands);
in 1828 the 1827 valley makes 14.9 t against 17.2, the high ground being the herd's. The uplands can feed the herd or
give hay, not both.
Next: the adjacent land from about 1828 (pasture first, farmland later; where exploration and region building start).

## The valley so far (owner, 22 and 24 Dec) — step 54
Built 24 Dec ("Yes to both. Go."): a page that reads the valley's own record back in seven kinds (how it began, how it
decides, how it treats people, what it lives on, what it holds in common, what it has been through, what it knows and
from whom), each line with its date; and a count of every answer the household has given, kept with the save. The
valley reads as deciding together, each to its own, or by "the Hales' say": the last when the hard answers (refused,
hard terms) outnumber the open ones (shared, traded fairly) and there are three or more. That test is put to the
owner. **Known gaps:** nothing acts on the reading yet; dealing hard costs the Hales little (a family that thinks
badly of them leaves, the rest stay neutral); only the last 200 journal lines are kept.

## Memory, paths and a director (owner, 24 Dec) — the director and the link built (steps 55, 56); more paths next
**Built 24 Dec.** Step 55: the director, by rules (a look a week, one path at a time, paced), the household's marks,
the valley's chronicle, and two paths: a hand for the season, and a table for travellers. Step 56: the experimental
link to a language model through Ollama, off by default, checked against a stand-in and not yet against a model.
**Known gaps:** four of the plan's six openings wait for the owner; in his game the director brings one thing in a
year until there are more; the dated asks still come on their dates; the hard road isn't built; the link is untried
with a real model; no Modelfile yet. **His to answer** (plan, section 8): which openings; a valley meeting each
March; whether the model writes the words; the hard road. As first decided:

"Build deeper memory and options for the game. We need more paths that the family can take." And a small local
language model to give the game direction? Settled the same day: **the director is in the game, by rules; an
experimental option links it to Ollama and the language model of the owner's choice** ("a 4B model well-tuned would be
a good supplementary piece"). Memory is step 54. Next, in the order proposed (his to change): the director with the
first new openings; the link, off by default, its picks written into the save; then the country. The plan, for him to
strike from and add to: `docs/plan-the-director.md`. See design-notes, Considering.

## An opening screen, a choice of land, scenarios (owner, 24 Dec, evening) — the screen built (step 57); the first two scenarios built (step 58); a valley to start from and the hungry winter built (step 59); the rest not started
"An intro screen that gives you the game modes and load/save"; "real city terrain building option or play on a
computer-generated landscape"; scenarios as in the early SimCity games, from a city's own troubles (growth, waste,
traffic, new transport) to the worst (earthquakes, an eruption of Hood or Rainier, hurricanes, tornados, a strike).
**Built (step 57): the title screen.** The game opens on it, and Esc or the Game section's Menu brings it back: the
whole screen over the valley as it was left, the name, a list (Continue or Begin, New game with the ways to play,
Saved games, How to play, Units, Quit), the valley's record along the bottom. Made to the pattern of the other Game
Labs titles after the owner saw the first one, a card of buttons ("There has to be something like that for
Settlement"). One way to play is listed, because one exists. **Known gaps:** no sound (the game has none); the valley
behind the title stands still.
**Built (step 58): the first ways to play.** New game lists three: the valley from 1824 (no goal, as it was), the
flood year (to 1 November 1824: everyone alive, and living in a house the creek has not been into) and a summer of
frost (to 1 April 1825: everyone alive, and 200 kg brought in from the garden). A way changes only numbers the
simulation already uses; on its morning the household is looked at, the measure is told and kept, and the game goes
on. Each is not come through by the family itself and is by a player who does the one thing asked (a cabin on high
ground; hardy crops, and more of them). **Known gaps:** two, not three; both are the first year alone, so the
dealings and The valley so far say little in them; the same weather every time; the late start was tried and is no
test (the family comes through by itself, and nothing saves the cow).
**Built (step 59): a valley with families in it to start from, and the hungry winter.** A way can start from a
record, a game played forward and kept with the game's data (`data/scenarios/valley_1826.json`: 1 October 1826, the
Hales in their cabin, the Pratts, the Whitcombs and Jonas Reed below them, the Ashbys nine days off). New game lists
five: the two above, the valley from 1824 and from 1826 (no goal), and the hungry winter (to 1 April 1827: no deer,
no road and half the foraging from December to February; everyone alive, and every family in the valley whole). By
itself nine neighbours starve in February; answering the door is not enough; with the pigs killed for the valley
every family comes through, and no pig is left. A family with nothing left to eat is now said, the day it happens.
On the title screen what a way is, is said beside the list. **Known gaps:** no run has kept the valley and the sow
both; one record, one seed; the same weather every time; the Ashbys' cattle starve whatever is done; a fever is not
built (it needs a rule, not a number); laying out the township stalls the game for about 1.7 s, once.
**Built (step 60): a rule for sickness, with its switch** (owner: "a rule for sickness should be written", and "a
rule that can be turned on and off"). A sickness caught from somebody: abroad in the towns below some winters, it
comes up the road with people who stop, shows days later, passes in the house, at play, at work, in the schoolroom
and by a sickbed, and leaves those who come through it safe. One to begin with, the canker rash (scarlet fever).
Somebody of the house nurses; neighbours watch at night; the household may keep to itself; the school breaks up
when a quarter are down. The switch is in the Game section and saved with the game: on in a new game in the two
ways without a goal, off in older saves and in the three ways with a goal. Off, the game is as it was (measured).
A game a person starts has its own luck with it. **Known gaps:** one sickness; the numbers are estimates; no way to
play is built on it; neighbours watch only with the Hales; in an unattended game nothing is abroad before 1830.
**Built (step 61): the country round the valley** (the 1828 plan's first step; owner: "Yes make up the hills").
The region is nine squares now, the valley and eight of land round it, with a sketch of what lies beyond: the creek
from its head to the river, its watershed, the road's two ends, the places people speak of. The land is drawn
beyond the valley's edge: ground, woods, the creek and the road going on, and land as far as the haze past the nine
squares; the view moves out over it and draws back twice as far. A map in the Land section at two scales. A box to
not draw it, and a button to measure what drawing it costs. Inside the valley not a digit of the ground is changed
(measured). **Known gaps:** nothing can be done out there; travellers still appear at the valley's edge; the frame
time on the MacBook Air is the owner's to measure (the button); the creek, the river and the county have no names.
**Built (step 62): the sites in the country, and finding them** (the plan's next step; owner: "Yes."). Seven
sites in the land and the narrows beyond it, each true to the ground it sits on (the beaver meadow waits on the
owner). Heard of, seen, measured. Found by the way (minding the herd, hunting, mowing at the valley's edge), by
report (travellers who stop, newcomers), or on purpose (a grown person sent one way for a day: Land, The country).
Measured by a surveyor living in the valley, a day of his work owed back. The map shows what has been seen or heard
of and nothing else; a cairn stands in the view where somebody has stood. Finding by the way and by report changes
nothing else in the game (measured). **Known gaps:** the land itself is open to the eye from the first day; the
sites are not drawn as things; the required soak's old save is gone (see design-notes).
**Built (step 63): the valley of 1826 made again, and the meadows below** (owner, 1 Jan 2027: "yeah add the meadows
and I think we have to remake."). The record the peopled valley and the hungry winter start from now begins
knowing what its three years found of the country: two rumours, nothing seen. The meadows below are the first site
something is done with. Once somebody has stood in them, and the valley has reason to want hay ground, it is asked
whose they are to be: the families settle it, the household's voice among them, unless the household has the say
(the test of step 54), and then its word is how it is. In common (any household mows; the herd has the aftermath),
in shares (dealt each June), or first to stake (a piece a day's work; the families begin on the second morning).
One account a year, nothing worked hour by hour out there. With the meadows off, the game plays as it did
(measured). **Known gaps:** a household alone in the valley cannot use them; carting the hay home is not worked
out; no grazing of the aftermath under shares or staking; a piece has no shape on the ground and the map shows no
holding; letting a piece is not built; Clark Beddows's offer for the herd is not built.
**Proposed order for the rest:** the beaver meadow when the owner says; Clark Beddows's offer to take the herd, when
its terms are his; a made landscape (seeded, checked for what the simulation needs); real places; a city's
scenarios when there is a city; a way to play with a fever in it, now that there is a rule.
**Known gaps they would meet:** no fire, drought or storm in the simulation; nothing at the scale of a town. See
design-notes, "The title screen", "The first ways to play", "A valley with families in it to start from, and the
hungry winter", "A rule for sickness, with its switch", "The country round the valley", "The sites in the country,
and finding them", "The valley of 1826 made again, and the meadows below" and Considering.

## The region, and traits that emerge (owner, 22 Dec) — the traits built (step 54); the country drawn (step 61); its sites found (step 62); the meadows below settled and mown (step 63)
The main game stands at step 53 (3 Dec); the three weeks since went to the scenarios. Back on it, the owner: the
county map shows how far a development can be built out; settlements should take on traits as time passes; the
water sources, the canyons that become reservoirs and the creeks that become flood channels "exist in 1824" and "serve
multiple purposes"; gold in the Sierra grew San Francisco and Sacramento while Los Angeles grew to their south, "why
the regional element of the game is so important". Proposed for the 1828 land (not decided): the region first shows
there, the valley's place in its watershed with its sites, in an invented region whose frame real ground could fill
later. See design-notes, Considering. Also decided: the main game's sun is left as it is.
**The plan, for the owner to read: `docs/plan-1828-the-country.md`** (steps 54 to 58 as proposed: the country, sites
and finding them, the meadows below, the beaver meadow, traits). Not started. On the website with the design
documents since 24 Dec, with its questions on the decision tree.
**His answers so far (24 Dec):** the land round the valley is invented ("make up the hills"), and real terrain is a
future feature, the path shown by the county map (OpenStreetMap, with the USGS survey's ground); the meadows below
are for the families to decide, unless the Hales have turned out authoritarian (the test for that is open); the
beavers wait; Clark Beddows eventually takes over the herd from the families' turns (when, and on what terms, is
open). Traits first, and the seven kinds: "Yes to both. Go." (built, step 54). **Order now proposed** (his to change):
the director and the link (above), then the land, the sites, the meadows below with Clark's offer the same spring.
**Real terrain as a feature (owner, 24 Dec) — later.** A game begun on real ground, the region record filled from real
sources as the county map was. For a settlement the ground has to be read back to what it was before it was built on.

## Or a role: Jonas Reed's store (owner, 3 Dec) — step 52
"Taking over and playing from Reed's perspective is an option. Or another future merchant's role (someone who hasn't
entered the game yet...)." When the household dies, Jonas Reed is one of the choices once his post stands: the player
keeps his store from behind the counter (prices, credit, the order from Haldane; the till is the purse) while the valley
trades there as before. Later: a merchant who hasn't come yet. Next (step 53): the upland summer pasture for 1827, then
the adjacent land from about 1828.

## Carrying on as another family (owner, 3 Dec) — step 51
"No, not the end of the game. Select to take over another family. Or role." When the last of the household dies the
valley asks who the player follows: a family in a house of its own (they become the household: people, home, land,
stores, animals, dealings; the old household's place stays, with its graves), or nobody (watch the valley go on). Open:
"or role", and the later game that detaches from a family to follow the building of the place, with real history and
paths it didn't take (the owner's rail-centric Los Angeles).

## Building the settlement (owner, 2 Dec) — steps 46 and 47
"This is, after all, a city/world/settlement building sim." Two ideas, both built: lending neighbours a hand by
clicking what they're building (step 46: change work, the hours worked back, or a gift), and paths the player plots
(step 47: woods trails, footpaths, stone walks, lanes up to the houses, wagon trails; cut by the household, walked by
everyone). These belong to 0.0.4's "paths, movement" and to the exchange of 0.0.3. Open from them: ways growing over
and mending, travellers keeping to them, a network of ways for routing, neighbours asking for a hand and making
their own paths.

## The first two years, filled in (owner, 1 Dec) — proposed, not started
"Are there any gaps in the first two years' game play that we've missed that should be filled?" Proposed (design notes,
Considering, first item): a working year with no idle hands (the run showed adults under 4 hours of real work a day and
9 idle; children 11 hours "playing"), wood at its real scale, the first field and potash, children's chores, the work of
the house, births, sickness and accidents; then daylight, weather-driven frost, game that thins, pests, roaming stock
and fences, the mill, maple sugar, a day of rest, land title, letters. For the owner to choose and order.

## Hardware note
**The engine (owner, 24 Dec):** "I think I want to stay in GoDot for now." Asked what a move to Unreal would take: the
simulation written again (18,600 lines, with its 1,147 checks as the measure), a stronger machine than the Air, and a
license with terms. Godot stays; see design-notes, Considering.
The site lists a Fedora laptop and an M1 Mac Mini. The owner currently plays on a MacBook Air (lid closed, external display,
Logitech MX Master 3S). Treat the MacBook Air as the baseline machine for performance and memory.

**Expansion pack (owner, 4 Dec):** Larkin Hollow, 1955: a content kit in `game/expansions/larkin-hollow-1955/`, data only, to be integrated later. The nine-zone region is its first need and also the plan for the adjacent land (about 1828). See design-notes.

**Hill Valley Scenario (8 Dec):** audited (see the pack's AUDIT.md) and extended: roads at any angle with bends, ramps placed by hand, one traffic network with the freeway, the Kettle on the deck, zones that need a road to the town, and the monorail option with four kinds of station. Still an experiment ahead of the main game; tying it to 1827 is the pack README's integration list.

**Hill Valley Scenario (8 Dec, evening):** ramps meet the freeway in merge lanes (84 m, the deck striped as two lanes and a shoulder); cars keep their distance, give way and take turns, merge into timed gaps, and wait for the Kettle; one monorail line can run from a boulevard up onto a freeway; people ride it, counted at each station and seen on the platforms; a park-and-ride's lot fills and empties with the day. 114 checks; towns saved by the 5 Dec and 8 Dec builds still open. Known gaps: no lane changes or overtaking; the Kettle still passes through cars; pedestrians keep to the square.

**Los Angeles, today (8 Dec, night):** a third playable scenario, Hollywood to Downtown with the hills (Los Feliz, Silver Lake, Echo Park, Elysian Park, Chavez Ravine), 15 by 14 squares, built from OpenStreetMap and the USGS 3DEP survey at real scale; a car to drive and traffic on the freeways. Next there: building on the hills (grades, cuts, fill, viaducts). See the pack's README.

**Los Angeles, today (9 Dec):** the whole region, Santa Monica to Long Beach and Hollywood to Point Fermin (47 by 63 squares), cut into a file per square and drawn as it's needed; the sea from the coastline; the harbour bridges, the ports' cranes, the Queen Mary, Palos Verdes, the beach cities, LAX, Inglewood's stadiums, the campuses and the Westside's landmarks; the Wilshire Grand redrawn; the Metro's lines and trains; 1.36 million cars at the region's density, driven within a few kilometres of the camera. No building tools yet: next there. See the pack's README.

**Building tools (19 Dec):** Los Angeles gets a running clock and twelve crews: pick a building or an area, take it down, renovate it, rebuild on its lot (houses to a tower on a podium, or a park), or build on open ground; saved as changes over the map. Hill Valley gets taking down, renovating and rebuilding single buildings, and putting up a house, a shop or a warehouse. Next: roads and zones in Los Angeles, and building on its hills.

**Where we're going (19 Dec):** both scenarios go on the website, on a page of their own: a three-minute highlight of
driving around them recorded from the game, screenshots, concept art of where each is heading, and the road ahead from
the first house to the city.

**Your car among the traffic (19 Dec):** in Hill Valley and Los Angeles your car stops against another instead of
driving through it, the cars stop short of yours, and the demo tours brake for the cars ahead.

**Portland, today (19 Dec):** a fourth scenario on the Los Angeles engine, Hillsboro to Gresham and Vancouver to Oregon
City at real scale; the Willamette and the Columbia; thirteen bridges built as they are, at their real clearances; Union
Station, the White Stag sign, Pioneer Courthouse Square, the aerial tram, Willamette Falls; and the Cascades beyond, with
Hood, St. Helens, Adams, Jefferson and Rainier at their real size. Not on the website (owner's call). Next there: the
lift and bascule spans opening, more landmarks.

**Bridges mended in Los Angeles (19 Dec):** roads meet bridges at one height, with approach ramps of no more than 6%
(5,548 places where ways met metres apart, now 41 small ones); the Vincent Thomas Bridge's model and road agree; the
driving camera stays up with the car on high bridges; the Sixth Street Viaduct rebuilt (solid deck, ten pairs of arches,
Y-bents, lights), and every bridge's piers made bents.

**Los Angeles County (20 Dec):** the Los Angeles scenario is now the whole county: the Antelope Valley to Long Beach,
Malibu to Pomona, Mount Baldy, Catalina and San Clemente (159 by 294 squares; 22,073 inside the county line in detail,
3.06 million buildings, 3.6 million cars). The ground is held by square, the far ground made nearest first as you go,
the desert and the chaparral in their own colours. Portland goes south-west to Forest Grove, Hagg Lake and McMinnville,
with Douglas firs, fields and vineyards. Later (owner, open): a bridge to Catalina, tunnels to the Antelope Valley.
Next there: the mountains past the county line, Joshua trees.

**Another engine for the mission game? (22 Dec, a look test, open):** the owner has Unreal on his MacBook Pro and
thinks the Los Angeles mission game might look better there. Nothing ported. Downtown is written out of Kettle Driver
as glTF with a script to load it in Unreal (`KettleDriver/tools/unreal/`; not run in Unreal, there is none here), and
Kettle Driver has a Forward+ build with a "high" picture to set beside it. Waiting on his look. Mended on the way, in
the engine: the sun stood in the north; one outline in fourteen was wound backwards and got no sun; cars speckled in
Forward+. Larkin Hollow's sun has the same slip, not changed. See design-notes.

**Another year on the same ground (22 Dec, a test):** `expansions/arroyo-avenue-1931/`: the Arroyo Avenue corridor, West
Covina to Pomona, as it might have stood about 1931, made from the County Surveyor's sheets of 1929-30 (the owner's
atlas) and today's map: the freeway gone, Arroyo Avenue on its line, the old road over the hills, only buildings dated
1931 or before, groves by rule. On the Los Angeles engine and origin, so 1931 and today share a camera. A test, not a
scenario. Open (owner): take it further from the USGS sheets of 1928; a 1940 Los Angeles; or the idea brought into the
1827 game's roads. See design-notes.
