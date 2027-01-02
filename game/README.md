# Settlement (the new game)

Godot 4.7 project. 0.0.1 (one house, one household, one creek, persistent) is complete; 0.0.2 adds the garden and the farming year.

## Open it
Godot Project Manager → Import → choose this folder's `project.godot` → Import & Edit. Press F5 (or ▶) to run.

## The title screen
The game opens on it: the valley of the game on disk as it was left, turning slowly, under the name. **Continue** goes
back into that game (or **Begin**, where none has been played). **New game** lists the ways to play (see below), says beside the list what the one on the gold line is, and begins the one chosen; the game you were playing is kept first, among the saves. **Saved games**
keeps this moment under a name, or goes back to a saved one. **How to play**, **Units**, **Quit** (saves first).
Click a line, or use the arrows and Enter. Esc goes back a page, and from the list into the game. In the game, Esc
(when nothing is being placed or drawn, and no page or card is open) or the Game section's **Menu** button brings it back; the game waits behind it.
Behind the title the valley is shown under a low sun whatever the hour (a new game begins before sunrise); the game's
own light is as it was the moment you go in. It lists nothing that can't be played. The name is set in Abril Fatface
(TypeTogether, SIL Open Font License: `assets/fonts/OFL-AbrilFatface.txt`).

## Ways to play
**New game** on the title screen lists them (`data/rules/scenarios.json`):
- **The valley, 1824.** One family on an empty claim, and everything after. No goal and no end: the game as it has been.
- **The flood year** (1 March to 1 November 1824). Deep snow has gone before and a wet spring follows; the house the
  Hales found stands by the creek. To come through: every Hale alive, and living in a house the creek has not been into.
- **A summer of frost** (1 March 1824 to 1 April 1825). A year such as 1816 was: cold from May to September, with a
  frost in June, July, August and September. To come through: every Hale alive, and 440 lb (200 kg) brought in from
  the garden.
- **The valley, 1826.** The same valley in its third autumn (1 October 1826), as one family's first years left it:
  the Hales in a cabin above the creek with a barn and two gardens, the Pratts and the Whitcombs on their claims,
  Jonas Reed at his trading post, and the Ashbys nine days down the road. No goal and no end.
- **The hungry winter** (1 October 1826 to 1 April 1827). That valley, and a winter in which from December to the
  end of February no deer are brought home, nobody passes on the road, and foraging gives half. The Hales have nine
  pigs. To come through: every Hale alive, and every family in the valley still in it, with nobody dead.

The two that begin in 1826 start from a record, a game played forward and kept with the game's data
(`data/scenarios/valley_1826.json`; made by `soak.gd -- years=3 seed=3 play=settle until=1826-10-01 record=valley_1826`,
the same file every time). Its journal is the years before.

The two without a goal begin with the rule for sickness on (below, "Sickness that passes from person to person");
the three with a goal begin with it off, because what they ask was measured without it. The Game section switches
it either way in any game.

A way with a goal says what it is the first morning, counts its days on the Game tile and at the head of the Game
section, and on its morning tells how it went (came through, in part, or not) with the measure: who is living, what
is in hand, the animals, the garden, the floods and frosts, and each family in the valley. Then the game goes on as
any other. The family feeds, warms and waters itself without being told, so a goal asks for something that is yours
to decide. In a valley with neighbours the day a family has nothing left to eat is said, in the journal and as a
notice; a family the last of whom has died has not left the valley: its place stands, its people buried by the house.

## Controls
Mouse (MX Master 3S): scroll wheel zooms · thumb wheel rotates · right-drag orbits · press-and-drag the scroll wheel to pan
Keyboard: WASD / arrows move · Q/E rotate · R/F tilt · Space pause · 1 slow · 2 normal · 3 fast · 4 fastest · Tab folds the side panel up to the date and speed (or use its Hide button; remembered) · Esc brings the title screen

## Playing 0.0.3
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
Whatever the standing orders say, a store about to run out (under a day of water or firewood in the cold, under three days of
the family's own food) comes before everything else, the trips you asked for included, and whoever can stand goes, sick or
tired. In winter, when food is below what they keep, one of them goes hunting each day (a deer is worth more than four hours
of winter foraging). The family drinks first; the animals have what's left in the barrel. The family keeps back a month's
food for itself: below that the pigs are turned out to root for what they can find and the hens get nothing from the store,
and a pig not kept for breeding is butchered; with the family's own food nearly gone, the boar and then the sow too.
Outside winter the family eats fresh food but gathers only a week of it ahead; what's in the store counts toward the
standing order. In the haying window (15 June to 15 September), while the stack is short for the winter or below the
standing order, haying comes before the routine foraging and woodcutting (on dry days). No trips are planned for a
store with no room left, and work owed to neighbours never holds back the household's own.

**Work.** The Work buttons ask for extra trips on top of the routine (up to eight jobs waiting; "Take back the trips asked for
and not started" clears the ones nobody has begun). "Butcher a pig" takes the heaviest pig not kept for breeding (the boar, then the sow, if there's no other; the button names it). Whoever is
free, able and best at it goes and does it —
Thomas usually fetches water, Abel chops wood, Martha forages. Work takes real game time and the goods arrive when
they come back. At night, jobs wait for morning. Each person has daily work hours by age; skills improve with practice.

**Building.** Pick a structure under Build, then choose where it goes: a see-through preview follows the mouse, green
where it fits and red (with the reason) where it doesn't — in the creek, on a tree or rock, against another building, or more
than 70 m from the house. Thumb wheel or Z / X rotates it, left-click places it, right-click or Esc cancels. The family then
builds it alongside their routine work: adults fell trees for timber (the trees become stumps, for good), then build.
- Garden plot (8 × 6 m): 40 h of work. Dug and fenced, with four 12 m² beds.
- Woodshed (4 × 3 m): 12 logs (2 trees) + 60 h of work. Raises firewood storage from 400 to 2,000 kg; the stack inside shows how full it is.
- Rain barrel (at the house, no placing): 8 h. Catches rain off the ~38 m² roof (10 mm of rain ≈ 300 L) and adds 200 L of
  water storage (200 → 400 L). The household water barrel by the door shows how full the water store is.
- Root cellar (3 × 4 m): 6 logs (1 tree) + 600 kg of stone + 50 h of digging and roofing. Food storage 300 → 900 kg; the cellar holds 600 kg
  of garden produce, which spoils at a third of the rate there, and roots in it don't freeze in winter.
Everything staked out and not yet built is listed under **Projects**, in the order the household will work on it once
the day's needs are met (step 24): ▲ ▼ reorder the queue, **Set aside** stops new work on one (what's gathered stays) and
**Take up again** puts it back, **Abandon** gives it up. Help from outside (Clark, a traveler's morning, the Pratts' work)
goes to the top of the queue. Click any building to see its record and history.

**Paths, lanes and trails (step 47).** Under Build, below the buildings: woods trail, footpath, stone walk, lane and wagon
trail. Choose one, then click its line on the ground point by point (the line follows the mouse, green where it can go
and red with the reason where it can't, with its length and the work it takes); click the last point again, press Enter
or use Finish to stake it out; Backspace or "Take back a point" undoes a point; Esc or "Stop plotting" stops. Right-drag
still turns the camera. A way can't cross the creek (end it at the water or a footbridge and plot on from the far side),
run through a building, or climb more than its kind manages (a lane about 1 in 7, a wagon trail 1 in 8, a little steeper
for a short pitch; slant across a slope). Lanes and wagon trails fell the trees in their line, so they can't cross
another family's land; the wood goes to the woodpile. A stone walk takes 40 kg of stone a metre from the heap (someone
quarries more when it runs short). The household cuts them from the first point to the last, after the day's needs and
the building projects; Projects lists them, with Show and Stop here (what's cut stays). Each is named for what it joins
("The footpath from the house to the creek") and keeps a record: who cut it, when, the trees felled; click one to see
it. People keep to a way when it's quicker than straight across (a footpath 4 km/h, a lane, wagon trail or stone walk
4.5, grass 3), and you see them walk along it. On a rainy day and the day after, the ground is mud and everyone goes a
fifth slower, except on a stone walk.

**Learning from what they see (step 50).** Families learn all year, from the day they come, from what they see:
once a week each family looks around, and the best example it can see of something it doesn't know adds to its
understanding, until it has learned it. Everyone sees what the Hales do (a root cellar, a rain barrel, a meadow, a
woodpile big by autumn, a full larder, hay to spare, a big garden); the better a family thinks of the Hales, the more
it copies them (nothing if it resents them; when it's warm toward them, the Hales show it how). Other families are
seen within 400 m, or if they're close: the families they came with, and the ones they've worked and dealt with (help
raising a cabin, food shared, hay sold or lent), who show them how. What they know and can do already helps (farmers
take up a field faster; a root cellar known helps keep food); in their first year they take things up at half the
pace. Newcomers come knowing things of their own (the Kembles a root cellar, the Pells a field, the Merrows and
Lathams to cut the winter's wood in August, ...) and others learn them from them. A family's card says what it came
knowing, what it has learned and from whom, what it's learning now and how far along, and who it's close to.

**Carrying on as another family (step 51).** When the last of the household dies the game pauses and the valley asks
who you follow now: one of the families living in a house of their own (each with a line about them: who they are,
their home, their food and stock), or nobody, and you watch the valley go on. Carry on as the Pratts, say, and they
are the household: their people, cabin, land, stores, animals and dealings; what they were owed is owed to the
household, what the old household owed or was owed ends with it, and the families think of them as they thought of
their neighbours the Pratts. They take in the old household's animals and the hay, food and firewood their stores can
hold (the coin stays with the dead); the old household's place stays as it was left, its claim abandoned, its graves
by the house, its card among the neighbours ("all gone"). What the game says of "the Hales" is said of the household
now ("the Pratts' barn"); what happened before stays as it happened. If the families are still camped while their
cabins go up, the valley asks again when one moves in. An old save with the household dead asks when it's loaded.

**Or a role: Jonas Reed's store (step 52).** Once Reed's post stands, the question also offers him: carry on as Jonas
Reed and the household is Jonas, at home in his post (and his store), with the old household's animals and stores
taken in. The store stays open to the valley as before: its record keeps the goods (flour, salt, the hay stack) and the
book, the families buy and sell there, travellers stop; its till is the household's purse. Behind the counter (Stores)
the player sets his standing orders: prices (low, fair, dear: dear brings more in and costs the families' good will),
credit (cash only, by each family's standing, or open-handed, twice as far) and the order from Haldane (half, the
usual, half again), paid from the till on the 1st. He keeps his own table from the store: the family's month and a
month more for himself and the animals, topped up from its food and flour whenever it runs within a week of that. If
Jonas dies, the store closes with him and the valley asks again.

**The director (step 55).** Once a game week the director looks for a path to put to the household: it gathers the
openings whose rules are met, weighs them, and sets one to come forward three days on, one at a time, four weeks
apart, five in a year, nothing new in the dead of winter or just after a death. It goes by rules alone, so the same
game plays the same (`scripts/simulation/director.gd`; numbers in `town.json`, `director`). Each answer leaves a
mark, shown on The valley so far, and the valley keeps a chronicle of the few lines a year that matter. Two paths so
far (`openings.gd`): **a hand for the season** (a neighbor's son or daughter works 12 hours a week for food or coin,
when the household has work waiting and a family is thin) and **a table for travellers** (each party that stops
takes food and an hour of somebody's day; for coin or asking nothing; asked again a year on). The Game section shows
the director's last looks and what the household is bound to.

**The link to a language model (step 56; experimental, off by default).** In the Game section, under The director:
tick *Ask a language model*, say where Ollama is (it answers on `http://localhost:11434`) and which model, press
*Find models* to test the link and *Try it now* to hear what the model would choose today without changing anything.
With the box ticked, each time the director looks the model is sent the valley so far, the household and the paths
the rules found; it answers with one of them and how it might be put to the family. Its choice is written into the
save; with no answer in twenty seconds, or a bad one, the rules choose. The link is outside the simulation
(`scripts/link/director_link.gd`). Check it with `python3 tools/ollama_stand_in.py --port 18434 &` and then
`godot --headless --path . -s res://tools/link_check.gd -- from=<a saved game>.json` (24 checks against a stand-in; it
has not been tried with a real model; a saved game to play on can be made with `soak.gd -- way=valley_1826 years=0.7
seed=3 save=<name>`).

**The valley so far (step 54).** A wide tile above the twelve sections says what the valley has become in a few words
("since 1824 · 16 households · decides together") and opens a page that reads the valley's own record back: how it
began, how it decides, how it treats people, what it lives on, what it holds in common, what it has been through, and
what it knows and from whom. Every line comes from a record the game already keeps, with its date; nothing is chosen
and nothing is a reward (`scripts/simulation/traits.gd` reads and never writes). The valley reads as deciding
together, each to its own, or by "the Hales' say". Every answer the household gives is now counted (shared, traded
fairly, kept, refused, hard terms; `sim.dealings`, saved; an older save takes the fullest tally a child of the house kept), and
"the Hales' say" is read when the hard answers outnumber the open ones and there are at least three (rules:
`town.json`, `valley_so_far`). Nothing acts on the reading yet: the meadows below will be the first.

**A summer pasture on the high ground (step 53).** From 25 April 1827 (each spring, once a family has cattle), the
families with cattle propose the high ground beyond the road's line as common summer pasture: the cells there clear of
every claim and lot (by the public-way gap), of buildings and of the road, on the side of the creek with the most open
grass, taken as one piece; a dashed line and stakes mark its edge, and lots and claims keep off it. The household says
whether its cattle go up (and can change its mind in the Animals section); the families' cattle go up either way. The
herd goes up on 15 May and comes down on 15 October: it eats the pasture's grass, the ground nearest the gate first,
and ranges the woods for what it can't find there; nobody mows the pasture (rules: summer_pasture.mowers_keep_off). The
cows in milk come down each evening to be milked. Until someone takes the herd on, the households with cattle up mind
it by turns: each day one sends its youngest hand of eight or older for three hours, by what its cattle eat; a turn the
household misses costs it the regard of the families with cattle up. Also: families reckon their haying by what their
next stint will bring (not 150 kg everywhere); the hay that's spare counts a calf on the way; a family's request for hay
gets no more than is spare when it's answered; saves keep every digit, so a loaded game plays on exactly.

**Grass that grows back (step 49).** The ground grows a summer's grass, counted as the hay it makes: about a ton an
acre on the creek flats, half that on the hillsides, little among the trees, none under a building, a garden or a
meadow. It comes up from April and stands full from July. Haying takes the standing grass nearest home first, on the
family's own claim or land nobody holds (the household within 400 m of the door, a family within 300 m), and walks
farther as the near ground is cut; a stint mows about 600 square metres, so thin grass gives less for the work. Ground
cut by mid-summer grows a light second crop by September; the next summer it's all back. When the grass in reach is
cut, haying stops and the journal says so. The cattle graze the same grass from spring to the fall, nearest the house
first, as much a day as they'd eat in hay; when it's eaten down they range the woods. Mown and grazed ground is drawn
from April to October, and the Stores say how much grass is still standing in reach.

**Hay for 1827 (step 48).** The families who come in 1827 bring their cows (most one or two; the Pells, Merrows and
Tuttles none) and make hay for them through the summer, as the Whitcombs do. A family short of hay for the winter looks
for it in the valley before it comes to you: a family with hay to spare, the nearest first, sells it for coin or lends
it against next summer's cutting; then Reed's stack. Reed buys hay from families with more than their winter needs and
from you, and sells it at half again what he pays, to them and to you ("Buy hay" at his counter). A **hay meadow**
(Build; a strip 20 m by 80 m of the creek flat, up to 250 m from the house, 40 h of work and 4 h more for each tree on
it, the wood to the woodpile; up to six) is sown with timothy and clover: haying there gets half as much again for the
work as the wild grass, up to 640 kg a summer; laid down before 15 June it cuts that summer, else the next, and the
household mows it first. Families who keep cattle lay down their own (20 m by 50 m, 400 kg; the Whitcombs, Fosses and
Holbrooks bring the knowing of it), and families short of hay buy or borrow from those with spare before they ask
you. The **firewood gauge** counts days at the winter burn all year, so a summer's slow
burn doesn't read as years of wood.

**Lending a hand (step 46).** Click a neighbour's building while it's going up: the card shows what it's waiting on and
Lend a hand: a morning (4 h), a day (8 h) or two days (16 h). Whoever's free and best at it goes once your own water,
food and animals are seen to, and works where the building is: felling trees on their claim while it waits on logs (a
log an hour), gathering stone, then building (on a cabin's upper walls, a Hale makes the second pair of hands). It's
change work: the family owes you the hours and works them back once their own cabin is up, and thinks the better of you
for it; tick "As a gift" and nothing is owed and the thanks are warmer. Hours you already owe that family are paid off
first.

**The garden and the farming year (0.0.2).** Click a garden to choose what each bed grows. With the Garden priority ticked,
the household sows each bed when its sowing time comes, weeds and waters weekly, and harvests when the crop is ready.
- Potatoes: sow 1 May–15 Jun, ~110 days, 2.5 kg/m². Frost-proof.
- Beans: sow 15 May–30 Jun, ~90 days, 1.2 kg/m² (dried). Killed by the first frost (10 Oct) if still in the ground.
- Corn: sow 15 May–15 Jun, ~110 days, 1.5 kg/m² (dried). Killed by the first frost.
- Turnips: sow 15 Jul–25 Aug, ~60 days, 2.0 kg/m². A late crop after an early harvest; frost-hardy.
Beds left untended lose condition; crops left too long after ripening rot; the ground freezes on 1 December.

**Food spoils.** Potatoes and turnips kept in the house freeze in winter and spoil three times faster — a root cellar
prevents that. Foraged food (berries, greens, fish) loses about 4% a day; potatoes, turnips, corn and beans keep for months.
The family eats whatever spoils fastest first, and outside winter it keeps itself in fresh food and leaves the garden stores
for winter. Winter foraging is poor, so stores matter: with the same routine, winter takes about 10 h of work a day with no
garden, 7 h with one, 5 h with two.

**Footpaths.** Every trip wears the ground between the door and the work: grass becomes a trail, then a footpath, then a
worn path, and grows back if it stops being used. Water and firewood come from the family's usual spots, so those routes
wear in first; foraging roams. When most of a route is footpath it's named in the journal and the homestead's history
("A path is worn to the creek"). Walking time comes out of each person's working day and is quicker on paths — at
homestead distances that's minutes (about 2 min a day, paths save ~20 s), but the mechanism is what longer routes will use.

**Weather.** A temperate climate (cold, snowy winters; warm summers; rain in every season — roughly 1820s New England), in
`data/rules/weather.json`. Each day's temperature wanders around the month's average, wet days come in spells, and wet days
below freezing bring snow, which lies on the ground, settles and melts. Weather shows as overcast skies, rain, snow, fog and
white ground, and in the panel ("Snow, -4°C"). It matters: firewood use follows the temperature (a cold snap burns more),
heavy rain and snow slow outdoor work, cold nights without a fire hurt, and rain fills the rain barrel. Notable weather
(heavy rain or snow, first snow, cold snaps) goes in the journal. Over a year of real weather, winter work is about 12 h/day
with no garden and about 8 h/day with a garden and root cellar. Frost dates for crops are still fixed calendar dates.

**The valley and the creek.** The land has shape now: the creek runs along the valley floor between banks about 1.3 m
high, a gently rising floodplain (where the homestead stands), a terrace step about 35 m out, then hillsides. The creek is
alive: rain on its catchment and snowmelt upstream raise it, dry summers lower it, hard cold freezes it over (fetching water
through ice is slower). When it tops its banks it spreads across the floodplain. Over ten weather years it topped its banks
in 8 and reached the Hales' floor in 2. Water over a floor does damage once per flood (food in the house, firewood in the
woodshed, food in the cellar, crops), recorded in the building's history. When the house floods the family goes up to high
ground until the water drops; work at flooded spots waits; in storms people shelter indoors. Building shows each spot's
flood risk; ground that's too steep is refused. Numbers in `data/rules/creek.json` and the zone's `terrain` in `region.json`.

**Stone.** Adults quarry the field rocks (about 150 kg per 4-hour trip). Rocks shrink as they're worked and are gone for good
when used up; the stone heap by the house shows what's on hand. The root cellar needs 600 kg of stone for its facing.

**Livestock (added 28 Nov — "these people are vegans").** The Hales came with Bessie the milk cow, Rose the sow (in pig),
Duke the boar, two young barrows (Grub and Tater), six hens and a rooster, 300 kg of hay and a 25 kg sack of salt. Click an animal (in the
world or in the Animals list) to see its card.
- **Daily tending** (the Animals priority): milking, eggs, feeding and watering — an hour a day, two when the animals are
  kept in. Bessie gives about 4 kg of milk a day in spring and summer, less in autumn and little in winter; miss milkings and
  she gives less until she's milked regularly again. Milk beyond a couple of kilos a day is made into cheese, which keeps.
  Hens lay well in spring and summer and hardly at all in winter.
- **The cow** grazes from late April to early November; the rest of the year she's kept in on about 12 kg of hay and 30 L
  of water a day, carried to her. Without hay she sickens and dies in about a month.
- **Hay** (the Hay priority, "keep 190 days at the winter rate"): adults cut and stack it between mid-June and mid-September,
  on dry days only. It's stacked by the house (you'll see the stack grow) and loses a little each day; in a barn it keeps.
- **Pigs** root in the woods from mid-April to mid-November (growing fast), then are kept in and fed from the food store.
  Rose farrows about five piglets on 20 April if she was put to the boar in late December (Duke serves her on 27 Dec);
  with no boar there's no litter. Young males kept for meat are castrated at six weeks; mark one Breed before then
  to raise him as a boar. Bessie milks for about seven months after calving, then tapers off and goes dry around
  eleven months; there's no bull yet, so she won't calve again until neighbours bring one. From mid-November, on a cold day, the household butchers pigs being
  fattened (the Butchering priority) — one a day, when there's room to keep the meat, or if the food won't see the family and
the pigs through to the spring, regardless (what won't fit goes to the neighbours, as fresh pork did) — then salts the pork into the
  barrel (1 kg of salt per 10 kg of meat). Salt pork keeps for months. When the salt runs out, fresh meat keeps only while
  it's freezing. On a pig's card: Fatten, Keep or Breed.
- **Chickens** peck round the yard; chicks hatch in mid-May, and by September the young cockerels go to the pot and the
  pullets join the hens. Without a coop a fox may take a hen at night.
- **Hunt** (Work): six hours in the woods for a chance at a deer (about 25 kg of venison), best in autumn. In winter the
  household also hunts on its own, one of them a day, while food is below what it keeps.
- **Neighbours look in.** If the Hales' water barrel or food store is empty at dawn, the nearest family on speaking terms
  that can spare some brings two days' water or three days' food. Nobody comes asking the Hales for food, firewood or hay
  they plainly haven't got to spare, and once the Hales are gone, nobody comes asking at all.
- **Barn** (8 × 6 m): 24 logs + 300 kg of stone + 90 h. Shelters the cow and pigs, and holds 3,000 kg more hay under a roof.
  **Hay rick** (4 × 4 m): 4 logs + 12 h. Another 2,500 kg of hay in the open (up to four).
  **Chicken coop** (2.5 × 2 m): 3 logs + 12 h. Keeps the foxes off.
Over a year of real weather with the default priorities: haying is about three weeks of two adults' work in late June; the
cow comes through the winter healthy on the hay; and there's salt pork in the barrel in January (the main winter food
without a garden). The salt runs out in early December — salt has to come from somewhere, which is a reason to trade.
Numbers in `data/rules/animals.json`.

**The log cabin (0.0.2, step 14).** Under Build: a 20 × 16 ft cabin of notched logs on a stone footing, with a stone
chimney, shake roof and plank floor — 60 logs (10 trees), 1,200 kg of stone and 420 hours of work. It goes up in stages:
footing, notching and laying the walls, raising the upper walls, rafters and roof shakes, chimney and chinking, door,
window and floor. The upper walls are heavy lifting: with only one adult on them they go at half pace. With two adults
and the default priorities it takes the Hales about five weeks in summer (more with haying and the garden). When hands are short, the household puts water, food,
firewood, the animals and the season's farm work (sowing, haying, harvest) ahead of building, so the cabin fills the
gaps. When it's
finished its card has **Move the household here**: the family's barrel, stone heap and haystack move with them, their
work spots follow, and the old house stays, empty, with room for another family. Building on higher ground is how you
get out of the flood risk.

**The valley** is 768 m square (about 146 acres): the creek runs its full length with wooded hillsides rising on both
sides, and the first homestead sits in the middle. (It was 256 m until 29 Nov; older saves keep everything where it was.)

**Land claims (step 15).** Each family has a claim: a rectangle of 1–12 acres around its house (the Hales start with a 7.5-acre square). New worlds
start the Hales with a 7.5-acre square (older saves get a claim fitted around all their buildings); 12 acres is the most. The Land section of the panel shows its size,
creek frontage, trees, rocks and buildings, and how much of the valley is still unclaimed.
- **Mark the bounds:** the claim starts out stepped out with stakes. Marking it means walking each side, blazing trees on
  the line and setting a stone at each corner (160 kg from the stone heap, or oak posts if there isn't enough). The four
  sides are separate jobs (about 1.5 h per 100 m), so several people can share them.
- **Redraw the claim:** click one corner, then the opposite corner; the thumb wheel or Z / X turns it. It must hold your
  house, stay within 1–12 acres and the valley, and not overlap another family's claim. Redrawn bounds need marking again.
- **Building:** you can build up to 100 m from the house; outside your claim the preview warns you, but it's allowed.
- **Show the bounds** draws the claim on the ground as a dashed line (yellow while stepped out, white once marked).

**Water and waste (step 6 before neighbours).** The creek is shared and it flows one way. Waste from the family, and
from the animals when they're kept in, seeps toward it. With no privy it's scattered round the house and rain washes it in;
with a **privy** (Build: 2 logs, 10 h) it all goes in one pit, so where you dig it matters: about 70% seeps in from a
few metres off the bank, almost nothing from 30 m back. What reaches the creek flows downstream only, fades with distance,
and is diluted by the flow, so a dry August concentrates it. Frozen ground holds it until the thaw. A flood over a low
privy washes the pit into the creek for a few days.
- The water in your barrel is a mix of what was fetched and clean rain. The **Water** section of the panel shows how
  clean your drinking water is, where it comes from, the creek leaving your land (what a family downstream will get), the
  flow, and how much your privy leaks.
- Fouled water brings **the flux** (dysentery): a few days to a week and a half off work and losing health, worst for
  small children. In test years: about 1–2 cases a year with no privy, under 1 with a privy dug well back, 3–4 with one
  on the bank (mostly late summer).
- When the usual water spot is fouled, the family fetches further upstream (and says so in the journal).
- **Sickness that passes from person to person** (step 60; `data/rules/sickness.json`). The flux comes from the
  water; this is caught from somebody. One to begin with: **the canker rash** (scarlet fever). Some winters it is
  about in the towns below, and word of it comes up the road; while it is, it may come into the valley with people
  who stop (a family come to settle, travellers at the table or the door, a passer a family trades with, a wagon at
  the trading post). It shows two to five days after it is taken, lasts seven to eleven, passes in the house, among
  the children at play, at a day's work in another house, in the schoolroom and by a sickbed, and leaves those who
  come through it safe from it. Somebody well of the house nurses the sick (three hours a day each, off their own
  work); a family with two down asks the Hales for somebody to watch at night; the household may keep to itself
  until it has passed (asked when it is first in the valley; the Game section at any time); the school breaks up
  when a quarter of the scholars are down. A person's card says what they are down with, who is nursing them, and
  what they have had. **The switch** is in the Game section ("Sickness passes from person to person") and is saved
  with the game; a game saved before step 60 loads with it off. Every game a person starts has its own luck with
  it; "Let it go about below" (Game section) brings word of it at once, to try the rule.
- **The country round the valley** (step 61; `data/world/region.json`, "country"). The valley is the middle one of
  nine squares, 2.3 km across in all; the eight round it are land, with nobody on it: the hills easing into
  uplands, the creek coming down from a flat above the valley and going out through a quick reach into wide
  meadows below, the road going on at both ends once the valley's own is cut. It is drawn, and past the nine
  squares the land goes on to the haze. The view moves out over it and draws back to 950 m. **Land → The country**
  has a map at two scales: the nine squares, and the country from the creek's head to the river, with the road's
  two ends and what lies beyond. Nothing can be done out there yet, and a save holds nothing of it. **Game → The
  view**: "Draw the land round the valley" turns it off (the view then keeps to the valley, as before), and
  "Measure the drawing" says what drawing it costs on this machine, in frames a second with and without.
- **The sites in the country, and finding them** (step 62; `region.json`, "country": sites and finding;
  `scripts/simulation/finding.gd`). In the land round the valley are places that are there from the first day,
  whether or not anyone has seen them: the mill seat and the meadows below down the creek, the spring and the pine
  stand in the east hills, the ledge and the sugar bush in the west, the ditch head up the creek, and further up
  the narrows. A place is **heard of** (a traveller at Reed's, at the table or the door, a family come to settle:
  a rumour with a direction), **seen** (somebody from the valley has stood there) or **measured** (only then has
  it figures). People come on them **by the way**: minding the herd on the high ground, hunting, mowing at the
  valley's edge. Or you send somebody **on purpose**: **Land → The country → Send someone to look**, one of four
  ways, a grown person for a whole day, and the work that day doesn't do. Once a surveyor lives in the valley
  (Ira Dunning, from 30 May 1827), a place that has been seen can be measured: a day of his work, and the household
  owes his family eight hours. The list under the map says what is known, by whom and since when, and never how
  much is left to find; the map shows a place seen as a mark, a rumour as a question mark in the square it is
  said to lie in, and nothing else. In the view a cairn stands where somebody has stood. The meadows below are the
  first site something is done with (next). (The ditch head is only an idea until the families have talked of a
  ditch.)
- **The meadows below** (step 63; `data/rules/town.json`, "meadows"; `scripts/simulation/meadows.gd`). Thirty-four
  acres of creek flats a mile down the road, a ton of hay to the acre. Once somebody from the valley has **stood
  in them**, there are at least two other families, and the herd has had a summer on the high ground (or a family
  has run short of hay), the valley is asked, between 1 March and 15 September: **whose are they to be?** The
  families settle it, each household one voice, yours among them; a family's voice comes from its cattle, its
  hands and whether it has run short, and a family with no firm reason that is friendly with you goes with you.
  If the household has the say (it has refused or set hard terms more often than it has shared or traded fairly:
  The valley so far, "How it decides"), nobody is called together: your word is how it is, or you put it to them.
  **In common:** any household mows there once haying opens, and when the hay is off the valley's herd is brought
  down to what is left. **In shares:** a share to every household, dealt again each June; each mows its own.
  **First to stake:** a piece is 4 acres and a day's work to mark; **Land → The country**, under the meadows:
  "Stake a piece for the household". The families begin on the second morning, one a morning. Households go down
  to mow when a stint there, less the walk, brings more than one by the house; the creek over its banks in hay
  season lays half of what stands flat. The same entry in the Land section says how they are held, how each
  household spoke, and the summer's account. While the meadows are only heard of, the families' talk of hay says
  so in the journal once a year, and nothing is asked.
- A **dug well** (Build: 400 kg of stone, 50 h) gives clean water by the house and doesn't freeze over, as long as the
  privy and the barn are well away from it; the family uses it when its water is clean. Placing a privy or a well shows
  how much will seep in, or how clean the water would be. Numbers in `data/rules/water.json`.

**Neighbors (0.0.3).** In late April of the second year the Pratts come up the valley road (a pop-up announces them):
Ezra and Hannah with Samuel and Lydia. They stake a claim along the creek right against the Hales' downstream line, camp
by their wagon, mark their bounds, plant a garden, fell trees on their own land and raise a log cabin over about six
weeks. Two weeks after they arrive, word comes that more families are on the way, and Abel Hale and Ezra Pratt make the
valley's first rule (another pop-up): every claim along the creek from now on must leave a public way to the water.
Their two claims stay as they are. Pop-ups pause the game until you click Continue. The Pratts are listed under
Neighbors in the panel; click any of them to see their card. They're simulated more simply than the Hales (a daily plan
of work, food, water and health) but they're real in the world: real trees and rocks, real paths, and being downstream,
they drink what comes past the Hales. Their arrival and plans are in `data/world/settlers.json`. A newcomer's first
claim is a home lot of about 6 acres, never larger than the Hales', and holds no more across the creek than the Hales
do; the first agreement also keeps later claims to one side of the creek. Their garden is a real potato patch: four
beds (potatoes and turnips) that grow by the same rules as the Hales' and are lifted when ripe. Click any of their
buildings (camp, cabin, garden) for a card: whose it is, how it's coming along, what's in each bed.

**Trading with the neighbors (0.0.3).** Food, firewood and work move between the households' real stores, and nothing is
made or lost on the way. The Pratts come to you when they need something: food when they're running short (lend it,
trade it for their work, give it, or decline), or a hand at their cabin raising (send help in return for theirs, as good
neighbors, or decline). Each request pauses the game. You can also propose a deal yourself: **Make a deal with the
Pratts…** under Neighbors. Set what the Hales give and get (food, firewood, hours of work) and the dialog says whether
they'd accept. They judge it by their own needs: they value what they're short of, keep a reserve, and give a little
more to people they think well of. Goods move at once; work becomes hours owed, done over the next weeks. Debts fall due,
run late, or default; you can forgive what they owe you. Under Neighbors you'll see what they think of the Hales (from
what the Hales have done), what's owed each way, and the latest trades. The Hales cut timber, quarry stone and gather
firewood only off other families' land. Rules and values are in `data/rules/exchange.json`.

**Curing meat: Ezra Pratt's offer (step 20).** On 1 August 1825, with the Hales' salt gone and meat spoiling in the heat,
Ezra Pratt comes to Abel: he knows how to cure meat in smoke and will show the Hales, and help raise a smokehouse on
their side of the property line, for two pigs, a male and a female, to start a herd. Accept, counter (a young sow now and
a boar piglet next spring), or decline; they remember either way. With the smokehouse up, fresh meat is smoked when
there's no salt (it burns firewood), and from September Ezra may offer to smoke your meat for food. The smokehouse can't
be built until someone has shown the Hales how. Before this day the Pratts never leave and no third family arrives. The
Hales' children watch how their father deals with the neighbours; it goes in their histories.

**Before 0.0.4: the owner's answers (step 21).** When a litter's young males are six weeks old you're asked about each
one: cut them all for pork, or keep one whole to raise as a boar (left a week, they're cut). Sows grow to 350 lb at
most. Spoiled food and kitchen scraps feed the pigs and hens first; the rest goes on a compost heap, which matures over
about four months and is dug into beds at planting for a fifth more yield (Stores shows the scraps and the heap). It's
mostly the Pratts who ask the Hales for food; if the Hales run short themselves (under ten days), **Ask the Pratts for
food…** appears under Neighbors and opens a deal for about two weeks of food, paid in your work. After the curing
offer, the Pratts can leave: if they think badly of the Hales for long enough (or go hungry), Ezra first says they're
thinking of moving on, and if nothing changes they pack up. Their cabin stays empty and their claim is open land.

**The creek is in the way (0.0.4, step 22).** The game starts on 1 March 1824. People wade the creek when it's shallow
(children only the shallowest), adults alone when it's deeper, and nobody in a flood or a strong current; on the ice
anyone crosses. When it can't be crossed, work on the far side waits and the household picks timber and firewood on
its own side. The top line of the panel says how the creek can be crossed today. Build a **Footbridge**: point at the
creek and it turns itself square to the water. Everyone crosses it whatever the creek is doing, and a path wears in to
it, until a big flood washes it out and half of it has to be rebuilt.

**Visitors, and Clark "The Phantom" Beddows (step 23).** Before the Pratts, the Hales aren't quite alone. A traveling
merchant comes in June and September with salt to trade for food; a trapper comes down from the hills in October with
venison; now and then a traveler asks for a meal and a bed (give it, ask a day's work for it, or send him on). Each
visitor pauses the game until you answer. If the log cabin is built and lived in by November 1824, and someone has
visited before, Clark Beddows, a cattle herder behind his schedule, asks to winter in the empty old cabin: his work
through the winter, his bull for Bessie (she calves the next summer and gives milk again), and the knowledge of an
improved stove that burns a quarter less wood. His bull eats your hay; the offer tells you how far it will go. He
leaves in March. Turn him away and Bessie waits for a neighbour's bull; the stove comes later with a traveling
carpenter. Spoiled meat is buried, not fed to the pigs. People walk over the footbridge.

**Neighbours ready for winter (step 24).** Once their cabin stands, the Pratts (and later families) build a woodshed
beside it before the winter and lay in about 45 days of firewood in the autumn. If they still run low in the cold months,
Ezra comes to ask the Hales for firewood: lend it, trade it for their work, give it, or decline.

**Traffic, and the valley trail (step 25).** Every visitor and every family's wagon counts as traffic up the valley (the
Land panel keeps the tally). In the summer of 1826, once eight or more parties have come, the ruts across the lower
ground lead to a proposal: a wagon trail along the back of the Hales' built ground, at the foot of the higher ground, the
length of the valley. With the Pratts there you choose: cut it together, cut it yourselves, or leave it to them. Alone,
cut it or put it off a year. It's cut outward from behind the house, trees in the way are felled, and the finished
trail is drawn as a wide earth track and kept in the records.

**Property (step 26).** The households that made the first agreement are recorded as the valley's founding
households, with when each came. The Land panel says what the Hales hold; a building's card says who holds it and its
leases. Clark's winter in the old cabin is its first lease. A family leasing a building owes its rent weekly (work or
food), like any debt.

**Hay for the winter.** The Hay priority goes past 90 days again (up to 210), and says how many days a winter the cow
is fed hay (about 166). From September, the Stores line for hay says whether the stack will last to the spring grass,
and a pop-up warns once each autumn if it won't.

**The third family (step 27).** On 18 April 1826 the Whitcombs come up the valley on the rough tracks: Caleb and
Mercy, Eben, Patience and Asa, with a bull and two cows. Their claim keeps the first agreement: one side of the creek, a
public way to the water between it and the next claim, no farther back than the trail's line. They build as the Pratts
did and share the trail. If Bessie isn't in calf, Caleb offers their bull (6 hours of work, or 12 kg of food); if the
Hales have no milk cow, he offers one of theirs (40 hours, or 120 kg).

**Hay: ricks, the Whitcombs' cattle, and hay in trade (step 28).** A **hay rick** (Build, 4 × 4 m: 4 logs + 12 h, up to
four) holds another 2,500 kg in the open; with ricks the Hay priority can aim past what the house stack holds, and what's
beyond the winter ahead can go in a deal. Hay goes in the barn loft first, then the stack by the house, then the ricks
(they stand empty until the loft is full, and the Stores panel says so). Past 365 days the Hay priority steps to a year
and a half, two years, then all there's room for, to make a surplus to trade; its line says how much is spare.
Hay keeps about 95% a year under a roof, 75% in an open stack or plain rick, 90% in a thatched rick: thatch a rick from
its card (a day's work, lasts three years, not in winter). From 1828 a hay barrack can be built (4,000 kg under a roof
that slides up its posts).
**Families learn (step 34).** The first year stays hard. Each 15 April a family that has wintered here takes lessons from
going hungry or cold, or asking the Hales for food, firewood or hay: a bigger food store and garden, the woodpile from
August, more hay. They copy a root cellar or rain barrel they've seen working next door (the Whitcombs bring a cellar,
the Ashbys a rain barrel). In their first year, a family with a thin larder and time to spare offers the Hales work for
food. The Neighbors panel lists what each has learned.
**Hay for coin (step 35).** From 1826 travellers on the road buy hay from what's spare beyond the winter, paid in coin;
the first asks, and your answer sets the price (going rate $8 a ton, dear, or not at all; change it in Stores). The
merchant takes coin for salt or flour, for the household or for a family that's short. Thomas watches where the money
goes; his card says what he's learning.
**Jonas Reed's post (step 36).** After the wagon trail is cut in 1826 (or by 1 October), Jonas Reed, the merchant, comes
to stay and asks for a spot across the road from your lot: give it freely (a better price at his counter), for $5, for a
barrel of flour, for a tenth of his takings paid monthly, or refuse (he builds farther up the road, and remembers). He
trades from his wagon while his post goes up, then from the post: he buys hay, food and firewood for coin and sells
flour and salt ("Trade at Reed's…" in Stores, or in Neighbors). Travellers stop at his post; families short of food buy
flour there if they have coin; families with plenty sell to him.
**The township (step 37).** On 1 December 1826 word comes of families wintering down the valley, and the families lay out
lots for them. Who leads is your choice: Abel with Thomas at his side, Thomas, or Abel now and Thomas the next round.
Four 4.5-acre farm lots on the low ground by the creek, four 2.5-acre small farms farther back, six village lots on the
road, a site for a school, and public ways between. Untaken lots are staked on the ground.
**Talk of irrigation (step 37).** Ten days after the Ashbys come (October 1826), the families talk about water: plan a
shared ditch along the back of the lots, each family to its own, or talk again in the spring.
**The Ashbys' winter.** While they lodge, they fell and haul their cabin timber, build a woodshed and break ground for
next year's garden; the walls go up in spring. Their cow and young bull run with your cattle, and an open Bessie may be
bred by their bull.
**1827 (step 38).** Ten households come up the road between late March and late September 1827 and take the lots in the
order they come: the first the farm lots by the creek, the last what's left farther back. Four are tradesmen (a
blacksmith, a surveyor, a carpenter, a cooper) and take village lots on the road.
**The schoolhouse (step 39).** On 1 May 1827 Sarah Ashby (Martha Hale if the Ashbys have gone) asks every family to give
labor to a schoolhouse on the township's school site: your share, or lead the raising. Whatever the families thought of
the Hales, it raises their good will, most where it was worst. School keeps from November to March, 9 to 1, for
children six to fourteen; they work less those mornings.
**Reed's store (step 40).** In 1827, once four newcomer families have come (or by 1 August), Jonas builds a store beside
his post and asks for hands: for credit at his counter, as neighbours, or not. The store sells tools (10% faster felling,
building and chopping) and keeps accounts for families who pay at harvest.
**Families who come together (step 41).** Four of the 1827 parties come up the road together: kin and companions who
take lots side by side (the Merrows share the Pells' lot), raise each other's cabins before asking the Hales, and share
food when one runs short. Newcomers bring little coin ($1.50-$6). **Reed's book:** flour on account when a family has no
coin, up to what Jonas trusts them for; settled each 1 October in coin or in kind; paying well raises a family's
standing, not paying closes the account. Neighbors shows each family's party, account and standing.
**The schoolroom on the barn, the Pratts' field, Clark back (step 42).** Sarah Ashby asks on 10 September 1827, after the
haying: a large room onto the Hales' barn (or on the school site), raised before the winter term. A hungry winter teaches
a family of farmers to clear a field with a crib beside the garden; from 1826 a family short of food trades travellers
work, hay or firewood for flour. In May 1827 Clark Beddows comes back with cattle to sell and settles a while.
Work owed to others always waits on the household's own water, food and animals.
The Whitcombs' cattle graze from late April and eat about 36 kg of hay a day in winter. Through the haying window they
reckon what the winter takes (counting what the open stack loses to the weather, plus a margin) and put people on haying
at the rate that gets it in by mid-September. If the hay runs out they cut browse (it feeds about half; the cattle lose
condition). After the window closes, a family short for the winter asks the Hales: lend (paid back from next summer's
cutting), trade for work, give, or decline. The deal window has hay both ways. Hay warnings count only the winter in
front of the cow: 1 April is 19 days from the grass, not a whole winter.

**The fourth family, and the rent you set (step 29).** On 9 October 1826 the Ashbys come up the valley: Josiah and
Sarah, with Daniel (7) and Abigail (2), one small wagon and a few weeks of food. It's too late to raise a cabin before
winter and the other families have no room, so Josiah asks to lease the old cabin. You set the rent: freely (they're
grateful, but what they need this winter they'll have to ask for); a fair rent of 6 hours of their work a week; a tenth
of their first harvest; hard terms, 30 hours a week all winter and a third of their first harvest, which they can't
refuse and which the whole valley hears about; or turn them away to winter in their wagon, where below freezing they
lose health and burn more wood. Lodgers stake a claim but don't start their own cabin until April; they can't leave the
valley in winter, whatever they think of you; when their cabin stands they move out and the lease ends. A third of a
first harvest is taken as the beds are lifted. The children see how their father treated them.

**Land changing hands (step 30).** Land → **Trade land with a neighbor…**: buy a strip of their claim, sell them a
strip of yours, buy a right of way across their claim, or grant one across yours. A strip runs along the back (away from
the creek) or across either end, as wide as you set it; it's drawn on the ground in green while you deal. You pay or are
paid in food, firewood, hay or work. An acre is valued at about 80 kg of food; a right of way at 0.15 kg a metre of its
length; whoever gives up land values it a quarter higher. Nobody sells a strip with their buildings on it, or leaves
themselves under 2 acres, or deals in land with a family they think badly of. A bought strip is a parcel you hold; a
right of way stays the holder's land and is drawn in violet. A family leaving the valley offers you its whole claim, cabin
and all, for food for the road (dearer if they're leaving because of you). If you don't buy it, it stays theirs, standing
empty: a later family can rent it from them by letter, and will have heard from them how you treated them. When such a
cabin stands empty, the Ashbys aren't trapped: offered hard terms, they refuse and rent it instead.

**Traffic on the trail (step 31).** Once the trail is cut it's part of the road between two towns (Haldane down the
valley, Carrow over the pass; the names are placeholders). Freight wagons, riders, drovers, peddlers and emigrant wagons
pass most days, more in summer and more each year; you see them on the road, and visitors and families walk or drive in
and out along it. The road leaves the valley at its upper end by a ford, marked with stones; in high water wagons wait
there for the creek to drop. Traffic and spring mud wear the trail; below 75 of 100, from April to October, all the
families share the mending (the valley's first common chore); below 50 it's badly rutted, slower, and fewer come. The
Land panel shows how many have passed, the trail's condition and the ford.

**Nights and the moon.** Nights are a little brighter than before, and the moon matters: it rises about 50 minutes later
each day and its phase is worked out from the date (the panel shows it at night). A full moon lights the valley and casts
faint shadows; a new moon is the darkest night; snow on the ground brightens moonlit nights; cloud hides the moon.

**The panel** is solid and shows one section at a time. Always in view at the top: the time and date, the weather, the
creek and the crossing, the speed buttons, and four gauges (days of water, food, firewood and hay; red under a day, amber
under half of what the household aims to keep). Under them, twelve tiles: Household, Neighbors, Animals, Land, Water,
Stores, Priorities, Work, Build, Projects, Journal, Game. Each tile says in a line what's in it, in amber or red when
something wants a look. Click a tile and only that section opens below; click it again (or the fold mark) to close it.
The game remembers which was open. Neighbors shows each family as a card, one unfolded at a time; the Journal hides the
everyday water, food and firewood trips unless you tick the box. Hide (or Tab) folds the panel to the clock and gauges.
The look follows The Clinician; the type is IBM Plex (Open Font Licence, `assets/fonts/`).

**Units.** Everything can be shown in US customary units (°F, lb, gal, yd, ft, in) or metric (°C, kg, L, m) — the toggle
is in the panel's Game section and the choice is remembered. The simulation itself works in metric; journal entries store
their quantities neutrally, so switching units changes old entries too.

Speeds (game day takes): 1 slow = 2 minutes · 2 normal = 24 seconds · 3 fast = 6 seconds · 4 fastest = about 1 second. Starts on normal.

## Saving
Autosaves every dawn, when you close the game window, and the moment the land changes (bounds redrawn or marked,
land traded). Save / Saves… / New world / Menu buttons are in the panel's Game section (Menu is the title screen, which
has the saved games and a new game too).
**Saves…** names the moment you're at (Save as) and lists saved moments to load: the game you load becomes the one you're
playing, and what you were playing is kept first ("Before loading…"). The game also keeps the 1st of each month (latest 48)
and the moment before each load or new world (latest 10); tick the box to see them. Named saves are never removed. A saved
moment upgrades to the current rules when loaded, so a stretch can be replayed after a change.
When run from the Godot editor, the save is `saves/settlement_save.json` in this folder (plain JSON you can read), and the
saved moments are in `saves/states/` with an index, `states.json`. Neither goes in the repository.

## Tuning
All numbers (schedule, consumption, needs and health, labor by age, storage, work, skills, default priorities) live in `data/rules/survival.json`.
The family lives in `data/world/household_000001.json`. Change them and re-run — no code changes needed.

## Tests
`godot --headless --path . -s res://tests/run_tests.gd` (1,351 checks, about three minutes: calendar, household, consumption, work, health and death, old-save upgrade, priorities incl. a full unattended year, construction, garden, frost, spoilage, root cellar, footpaths, weather, rain barrel, units, region and zones, stone, the creek and floods, livestock incl. a full year with the animals, breeding, the moon, the log cabin, land claims, water and waste, the first neighbors, exchange between households, the curing offer and the Pratts' pigs, scraps and compost, the young boars, the Pratts leaving, the creek crossing and the footbridge, visitors and Clark Beddows, sloping sites and stone piers, the project queue, neighbours ready for winter, traffic and the wagon trail, property and leases, hay for the winter, the third family and their cattle, hay dates, hay ricks, the Whitcombs' cattle and hay, the fourth family and the rent, land deals and rights of way, traffic on the trail, saved states, thatched ricks and the hay barrack, families learning, hay for coin, the journal's wording, winter needs first, lending a hand, paths, lanes and trails, hay for 1827, grass that grows back, learning from what they see, carrying on as another family, or as Jonas Reed at his store, the summer pasture, a calf on the way, families reckoning their haying, the ways to play each played both ways, the valley of 1826 and the hungry winter, the rule for sickness and its switch, the country round the valley, the sites and finding them, the meadows below, save/load).

After a change to the land round the valley as it is drawn (`scripts/world/country_view.gd`, the map, the view's
bounds): `godot --headless --path . -s res://tools/playthrough_shots.gd -- country dry` (17 checks: no gaps in the
far ground, the road on it, the woods, the view, the map) must end "0 failed"; `-- country` under xvfb with a screen
1280 by 960 for its pictures (the two of the map are taken in a taller window) and what the drawing costs.
After a change to the sites or how they are found (`finding.gd`, `region.json`'s sites and finding, the Land
section's list and buttons, the map's marks): `test_finding` in the checks above, and
`godot --headless --path . -s res://tools/playthrough_shots.gd -- sites dry` (11 checks) must end "0 failed";
`-- sites` under xvfb with a screen 1280 by 960 plays the valley of 1826 to June 1827, sends somebody each way and
has the mill seat measured, for its pictures.
After a change to the meadows below (`meadows.gd`, `town.json`'s meadows, the Land section's lines under their
entry): `test_meadows` in the checks above, and
`godot --headless --path . -s res://tools/playthrough_shots.gd -- meadows dry` (15 checks) must end "0 failed";
`-- meadows` under xvfb with a screen 1280 by 960 plays the valley of 1826 open-handedly to November 1828, with
somebody sent down the creek on the first fair morning, for its pictures (`answer=common|shares|stake|out` is the
household's voice); `-- meadows hard answer=stake stake=2 prefix=meadows_hard` plays a game from March 1824 in
which the household gives the hard answer wherever a request has one, to show the meadows settled by the household
alone, and staked.
After a change to the title screen: `godot --headless --path . -s res://tools/playthrough_shots.gd -- title dry` (39
checks, about ten seconds: every line of its list pressed, Esc both ways, the camera given back where it was, a new
game and a saved one, the light behind it by night); it must end "0 failed". It stands over a saved game
(`from=<name>.json`), or with none named over a game of its own, the valley of 1826 three days in. With a window (the
xvfb line below, and `-- title` without `dry`) it also tries the mouse itself and takes the pictures. To see it come up as the game starts:
`godot --path . --write-movie <dir>/start.png --fixed-fps 12 --quit-after 60`.

A long unattended run finds what the short checks can't (slow hours, growing saves, stores that go wrong, a save
that doesn't hold everything): `godot --headless --path . -s res://tools/soak.gd -- years=2 seed=7 roundtrip`, or
`from=<save in user://>` to start from a saved game, and `profile` to time each part of the hour. It answers every
request with a seeded random pick, checks the stores, debts and claims every midnight, and (with `roundtrip`) every 90
days loads a save into a second simulation and plays both for three days. It ends with "no problems" or a list.
`finding=off` sets the chances of coming on the country's sites and of hearing of them to nothing, and
`finding=rate:20` multiplies them; `look=up,down,east,west` sends somebody each of those ways for a day, one after
another, and `measure` asks the surveyor to measure each place seen (step 62). `meadows=off` keeps the question
of the meadows below from ever coming up; `meadow=common|shares|stake|out` is the household's voice when it does
(without it, open-handed ways say common and hard ways say stake), and `stake=3` has the household mark that many
pieces where they go to whoever stakes them (step 63). `label=<name>` keeps the parts of the
fingerprint, and `against=<name>` says which parts of this run's end differ from that run's: to show a change leaves
the valley playing as it did, run the same command at the commit before (a `git worktree`) with `label=`, and at the
commit after with `against=`.
`ways=open` or `ways=hard` answers every request the open-handed or the hard way where there is one (instead of
by the seeded pick), `ways=none` answers nothing (the family left to itself), and `save=<name>` keeps the game it
ends with in `user://`. `way=<id>` begins a way to play (`flood_year`, `summer_of_frost`, `valley_1826`,
`hungry_winter`) and ends by saying how it went; `play=cabin`, `play=hardy,turnips`, `play=feed` or `play=kill` does
the one thing a player who knew the way would do (a cabin on high ground on 20 March; a second garden and every bed
in potatoes, then turnips; in the hungry winter the spare boars marked for killing, or a pig killed by the button
whenever the larder runs low, and food sent to a family nearly out), to show it can be come through; `tell=word,word`
prints the journal's lines with those words in them; `startdate=1824-09-08` tries a way from another day;
`watch=N` prints every N days what each household has in hand and at the end how many days each went short;
`set=hunt:0.2,forage:0.4,road:0` tries a way with other numbers for the valley's living. For the rule for sickness:
`sick=on` or `off` (whatever the game or the way says), `sick=luck:9` (the game's own luck: another number, another
history of sickness; without it a run uses the world's seed, in which nothing is abroad before October 1830),
`sick=abroad:1826-11-01`, `sick=give:Ruth@1826-10-05`, `sick=rate:4`, `sick=trace` (every chance printed as it is
settled), several with commas; `door=shut` or `open` answers the card about keeping to ourselves. A run ends by
saying how often the road came into the valley and what came of it. To make a valley to start
from: `play=settle` (a root cellar, a cabin on high ground, a second garden and a barn, when a player would have
built them), `until=1826-10-01` (stops at five that morning) and `record=<name>` (kept in `data/scenarios/`).
The hungry winter is shown to be a test by `way=hungry_winter years=0.52 seed=3 ways=none roundtrip` (came through
in part) and `... ways=open play=kill roundtrip` (came through); both must end "no problems".
After a change to the rule for sickness, a game in which it comes: `way=valley_1826 years=2 seed=1 roundtrip
sick=luck:9` (two outbreaks, a round trip in the middle of the first) must end "no problems"; and with the rule
off a run must end at the fingerprint it had before (the three ways with a goal, and any game saved before step 60).

Screenshots for the build log come from a real playthrough: `xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . -s res://tools/playthrough_shots.gd`
(new default world; the only player actions are the ones listed in the script). Add `-- cabin` for the cabin and moon run, `-- land` for land claims, `-- valley` for the bigger valley, `-- water` for water and waste, `-- neighbors` for the first neighbors, `-- saves` for the Saves window (from the step 28 save), `-- lend` for lending the Pratts a hand, `-- paths` for paths, lanes and trails (from the 1827 town game), `-- hay` for the hay meadow and the hay market (from the lending run's save), `-- grass` for the grass mown and grazed through two summers and the 1827 valley (the same save), `-- looking` for families learning from what they see (from the hay run's save), `-- carry` for carrying on as the Pratts when the Hales die (from the 1827 town game), `-- reed` for carrying on as Jonas Reed at his store (the same), `-- barnyard` for the cows at the barn in winter (from `pasture_1827.json`), `-- pasture` for the summer pasture through 1827 (from a save named with `from=`, by default the owner's game of 11 December 1826, `owner_1826_12_11.json`), `-- sofar` for The valley so far, the tile and the page (from a save named with `from=`, by default `pasture_1827.json`; `from=new` for a new game; `prefix=` names the shots), `-- director` for the director's question, the journal, the Game section and the mark (from a save named with `from=`; `pick=` the answer; with `link=<address> model=<name>` the link is on for the run, against the stand-in), `-- title` for the title screen and its pages, with its checks (from a save named with `from=`, by default `pasture_1827.json`; `dry` for the checks alone, which then need no window), `-- ways` for the two ways to play that have a goal in 1824, each played twice (by the family itself, and with the one thing done that its goal asks), `-- hungry` for the hungry winter played twice in the valley of 1826 (by itself, nothing answered; and with the door answered and the pigs killed for the valley as they are wanted), `-- sickness luck=97` for the rule for sickness in a game with its own luck (the valley of 1826, where with that luck the canker rash comes in January 1827; the household carries on and sends Abel to watch; `dry` for its journal alone).

## Layout
- `scenes/` — Godot scenes (main.tscn builds the world from code)
- `scripts/simulation/terrain.gd` — the shape of the land (shared by simulation and world)
- `scripts/world/` — world construction (terrain_view.gd, water_view.gd; the land round the valley, country_view.gd), build mode, and how people (person_view.gd), buildings (building_view.gd) footpaths (path_view.gd) and rain and snow (weather_view.gd) appear
- `scripts/camera/` — camera rig
- `scripts/persistence/` — loading/saving world records
- `scripts/simulation/` — clock, household, simulation core (needs, actions, save/load); the ways to play (scenarios.gd); sickness that passes from person to person (sickness.gd); the country round the valley as the region record has it (country.gd), and what the valley knows of its sites (finding.gd); the meadows below, whose they are and the hay from them (meadows.gd)
- `scripts/ui/` — on-screen panel (hud.gd), the title screen (title_screen.gd: a view only), the map of the country (country_map.gd), and display units (units.gd)
- `scripts/link/` — the experimental link between the director and a language model (director_link.gd); outside the simulation
- `data/world/` — world records (JSON): the region, its nine zones and the country beyond them (`region.json`), the homestead and the Hale household
- `data/rules/` — simulation rules and numbers (`survival.json`), buildable structures (`structures.json`), crops, frost and food kinds (`crops.json`), climate and weather (`weather.json`), the creek (`creek.json`)
- `assets/`, `saves/`, `tests/`, `tools/`, `docs/`
- `expansions/` — scenarios of their own, not part of the 1827 game: the Hill Valley Scenario (`larkin-hollow-1955/`), Los
  Angeles today (`los-angeles-today/`, the whole county), Portland today (`portland-today/`, on Los Angeles' engine) and a
  test of another year on the same ground (`arroyo-avenue-1931/`: a corridor of Los Angeles County about 1931, from the
  County Surveyor's sheets and today's map); each has a README

## Principle
World state lives in data records, not in scenes. Godot presents the records.
Positions are metres in the region's frame; every record says which zone it's in (one zone so far, at the region's origin).

## Plans
- `docs/roadmap.md` — the original roadmap with status, plus gaps found when checking it. Check before each build.
- `docs/design-notes.md` — decisions so far, and a "Considering" section for things that should shape later builds.
- `docs/plan-1828-the-country.md` — a plan for the land round the valley from 1828 (Claude, 22 Dec 2026, for the owner to
  decide on; of it, the traits page is built, as step 54). It is on the website with the design documents, built from
  this file.
- `docs/plan-the-director.md` — a plan for the family's paths, the director that brings them forward, and the
  experimental link to a language model through Ollama (Claude, 24 Dec 2026, from the owner's messages of that day;
  for him to strike from and add to; the director, two of its six openings and the link are built, steps 55 and 56).
  It is on the website with the design documents, built from this file.

## 0.0.1 checklist
- [x] Godot project
- [x] Terrain (flat placeholder)
- [x] Creek
- [x] Trees and rocks
- [x] House (from data record)
- [x] Camera
- [x] Placement
- [x] Resources
- [x] Household
- [x] Clock
- [x] Collection and consumption
- [x] UI
- [x] Save / load
