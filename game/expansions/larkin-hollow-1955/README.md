# The Hill Valley Scenario — Larkin Hollow, 1955 (expansion pack, not yet part of the game)

Set aside by the owner on 4 Dec 2026 as an expansion pack, to be folded into the game later; titled "the Hill Valley
Scenario" on 5 Dec. **The 1827 game never loads any of it.** The prototype is a scene of its own with its own save, so the
1827 game, its saves and its tests are unaffected.

## Playing the prototype
In the Godot editor: in the FileSystem panel open `expansions/larkin-hollow-1955/larkin.tscn`, then press **Run Current
Scene** (the clapperboard ▶ at the top right; Cmd+R on a Mac, F6 elsewhere). Don't use Play Project (that's the 1827 game).
From a terminal: `godot --path game res://expansions/larkin-hollow-1955/larkin.tscn`.

It saves to `user://larkin_1955.json` (every 30 s, on F5, and on closing) and never opens `saves/settlement_save.json`.
Delete that one file to start the town afresh. A town saved by an earlier build still opens. If a build ever can't read
the file, it is kept under another name (`larkin_1955.unreadable-….json`), never written over.

The keys are listed at the foot of the screen when the town opens (H, or the Keys button, hides them).

| Keys | |
|---|---|
| Mouse | the same camera as the main game: scroll zoom, thumb wheel turn, right-drag orbit, wheel-press drag pan |
| W/A/S/D, Q/E, R/F, O | move, turn, tilt the camera; O for the whole town from above |
| V (or Enter, Tab, or the button) | drive the Kettle (W/↑ go, S/↓ brake and reverse, A/D or ←/→ steer); V again to park. The camera swings in behind it. (Tab alone didn't reach the game inside the Mac editor.) |
| G | walk as Jonah, Dr. Finch follows (Shift to hurry); V beside the Kettle to drive again |
| T | try the dial (stopped, in or by the Kettle): it answers warmer or colder to somewhere only the pair know |
| B | the build bar (below). With it open: Enter finishes a route or approves a plan, Esc drops the plan (again: the tool), Backspace takes a point back, C switches bends between sweeping and tight |
| Space, 1–5 | pause (and back to the speed you were at); 1 minute, 10 minutes, 1 hour, 6 hours or 1 day a second |
| F5, H | save; hide the key list |

What's there: the nine squares; Founders' Square with the courthouse clock tower (stopped at 2:50), the Hale cabin by the
creek, the bandstand; Main Street and Hale Street shops; Westside and Eastside neighbourhoods; the high school and
stadium, the drive-in; the depot, grain elevator and a freight train; the highway strip; orchards, the water tower, the
reservoir and quarry, farms and the cemetery; autumn trees; traffic; pedestrians round the square; day and night.
**Cedar Heights builds itself out**: 140 lots, eight crews of four working weekdays 7 to 4, each lot going surveyed,
graded, foundation, framed, roofed, finished, then sold and lived in (about five working weeks a house).

## Building (B)
Pick a tool, click on the ground. A panel shows what the plan would take down (in red, with how many families) and how
long it will take; **Approve and build** or **Drop it**. Nothing appears at once, ever: everything goes in stages,
weekdays 7 to 4, and what's being worked on is drawn as it goes up. Speed 5 (a day a second) helps.

- **Backroad, Neighbourhood road, Boulevard.** Click along the way it should go: two clicks for a straight one, more
  for one with bends. It can run at any angle; a click that's nearly north–south, east–west or diagonal is squared up,
  and an end near an existing road joins it. Bends are rounded: **sweeping** (the default) or **tight** (C). A bend
  too sharp for the road's width is refused and shown in red. Crews survey, grade and pave; then it opens to traffic.
- **Freeway.** Click along the route (bends are long curves; too sharp is refused). It can't run through the courthouse
  or the Hale cabin. Raised 7 m on piers, built in sections of up to 96 m, starting from the end clicked first: cleared
  (what's in the way comes down; families moved out need homes), graded, piers, deck, paved, open. Where it crosses a
  main road it gets four ramps, unless "Freeway ramps at main roads" is switched to no. Each end gets an end piece down
  to the ground; if that doesn't land on a road, a **temporary roadway** (gravel, striped barrels) runs to the nearest.
  The deck is striped as two lanes each way with a shoulder outside them.
- **Ramp.** Click on a freeway (planned, being built or open) where the ramp should join it, then where it should come
  down. The side you click decides the carriageway; whether its foot is ahead or behind decides if it's a way off or a
  way on, and the plan says which. Its foot joins a road within 25 m; elsewhere, build a road to it or nothing can use it.
  **Every ramp meets the freeway in a merge lane**: beyond the ramp's top the deck is a lane wider for 36 m and then
  narrows into the carriageway over another 48 m, the deck's wall open along it, the nose where ramp and carriageway
  part barred off, a broken line where traffic may cross. So a ramp needs 84 m of deck beyond its top, can't be put on
  another ramp's lane, and clears the ground under its lane as well as its own. Ramps from older saves get theirs.
- **Zones** (residential, commercial, industrial): click two corners. Streets go in first; then builders put up the
  lots: houses only while families are looking for homes, shops and warehouses as the town grows. **A zone has to be
  joined to the town's roads** before anything is built in it; the readout says when one is cut off.
- **Housing demand.** Road crews and builders coming to town, families moved out of a freeway's way, new shops and
  warehouses, each finished freeway section and each monorail station bring families looking for homes.
- **Traffic.** Streets, both carriageways, ramps, end pieces and temporary roadways are one network. Cars go up the
  ramps, along the freeway and down again; nothing drives up a ramp it couldn't come down from. An open freeway brings
  more cars. **Cars mind each other**: they keep their distance and queue; at a junction the smaller road gives way to
  the bigger and equal roads take turns; freeways and boulevards have a slow lane and a fast one; where two lanes
  become one they take turns. Leaving the freeway a car eases out along the merge lane and slows there; joining, it
  gathers speed along the lane and moves over only into a gap it has timed, and the cars behind it hold back. A car in
  the fast lane with somebody alongside stays on rather than cut across to a way off.
- **Cars and the Kettle.** They stop behind it wherever it's parked or dawdling, and on a side road they wait for it
  when it's being driven along the main one.
- **The Kettle on the freeway.** Drive up an end piece or a ramp and along the deck. It won't go off the edge, and
  nobody gets out up there.
- **Take down** (19 Dec): click a building (shift-click for more). The plan says who lives or works there; families
  moved out look for new homes in town. A wrecking crew (there are two) empties it, takes it down and clears the
  ground, a fence round it and a machine at it; the lot is left open. The courthouse and the Hale cabin can't be taken
  down, renovated or rebuilt.
- **Renovate**: click a house, a shop or a business; choose new paint for the walls and the roof, and whether it gets
  another storey. A renovation crew (two) puts up scaffolding, works under green netting, takes the scaffolding down;
  the family stays in, the shop stays open.
- **Rebuild**: click a building and choose what goes in its place: one of the house types (ranch house, split-level,
  Cape Cod, bungalow, farmhouse), a shop or a warehouse. It's taken down first; then the town's builders put up the new
  one as they do a zone's lots (a house once a family is waiting for one). One that won't fit its lot is refused.
- **Put up a house, a shop or a warehouse**: click on open ground near a road; it's placed beside the road, its front
  to it, if there's room, and the builders put it up.

### The monorail option (the owner's "Disney Option")
Off until **Monorail option** is switched on in the build bar; then five more tools appear. What's built stays if it's
switched off again. The designs are this game's own.
- **Monorail line.** Click on an open boulevard or freeway where the line should start, then further along it; Enter
  or a double-click finishes, Backspace takes a click back. A beam on pylons down the middle, 7.4 m over the road or
  the deck, built in pieces: footings, pylons, beam. **One line can change roads**: click on another boulevard or
  freeway and the line swings across to it on pylons of its own, climbing (or coming down) the 7 m between street
  level and a freeway's deck. It needs 40 to 400 m to cross, 140 m if it changes level, and room to turn; it has to be
  up at the deck's level before it's over a carriageway, where frames carry it across (a leg in the freeway's middle,
  one beyond its edge) because no pylon may stand on a road, a ramp or a carriageway. What stands in the way of the
  stretch across comes down like anything else, and the plan says what. It can't pass under a freeway.
- **Stations**, placed on a line afterwards (at least 90 m apart), built foundations, structure, fitting out:
  - *Street stop* (boulevard): a way up at **each side of the street**, a footbridge from each over the traffic.
  - *Main station* (boulevard): the same, with a station hall on the side you click.
  - *Frontage-road station* (freeway): a 150 m frontage road each side, a tower on each, footbridges over the carriageways.
  - *Park-and-ride* (freeway): a parking lot for about 45 cars on the side you click, a tower, a footbridge over the road.
  Stations go where the line runs along a road (not on a stretch across), each kind on its own kind of road.
- A train runs once the whole line is open, from 5.30 in the morning to 11.30 at night, nose up on the climbs, and
  waits at the stations that are open.
- **People ride it.** Each station is named for its district and counts who boards there (its board shows the day's
  count; the readout shows the line's, and yesterday's). The numbers come from who lives and works within 450 m of each
  station: on weekdays most ride to work around a quarter to eight and home around a quarter past five, with a trickle
  through the day; at weekends about four in ten as many, and later. A park-and-ride adds its lot's drivers. A line
  needs two open stations before anyone rides. What's seen is the same demand played out in front of you: people come
  up from the street, cross the footbridge, wait, and step aboard when the train calls; those getting off walk away;
  a park-and-ride's lot fills in the morning and empties in the evening.

## The files
| File | What it does |
|---|---|
| `larkin.gd`, `larkin.tscn` | the scene: the town from the kit, drawing, the Kettle and the pair, the clock, the screen, saving |
| `larkin_build.gd` | planning and building: roads, the freeway, ramps, zones, crews, the works as they go up |
| `larkin_traffic.gd` | the one network everything drives on, the cars, and how they give way |
| `larkin_monorail.gd` | the monorail option: lines, stations, trains, and who rides |
| `larkin_works.gd` | single buildings: taking down, renovating, rebuilding, putting up a house, a shop or a warehouse |
| `larkin_path.gd` | the sums on lines (lengths, bends, crossings); `larkin_batch.gd` draws with simple shapes; `larkin_rig.gd` the chase camera |
| `check_larkin.gd` | 126 headless checks over game-years: `godot --headless --path game -s res://expansions/larkin-hollow-1955/check_larkin.gd` |
| `shots_larkin.gd` | renders (Xvfb + OpenGL) to `user://shots/hill_valley_*.png`; built by the game's own crews, never posed |
| `tour_larkin.gd` | the drive for the highlight video: the town grown as for the renders, then the Kettle driven through the traffic's junctions under Godot's movie maker; prints each clip's frames |
| `fixtures/town_5dec_build.json.gz`, `town_8dec_build.json.gz` | towns saved by the 5 Dec build (freeway half built) and the 8 Dec build (a monorail line on each of two roads, part built; ramps without merge lanes), so later builds are checked against opening them and carrying on. Test files, not anyone's game. |
| `AUDIT.md` | the code audit of 8 Dec: what was found and fixed |

## Still to come
- Cars keep the lane they were given: nobody changes lane along a road or overtakes. (Since 19 Dec the Kettle stops
  against a car instead of driving through it, and the tour brakes for the cars ahead.)
- What's seen on the platforms is played at one game-minute a second whatever speed the game is at, so at a day a
  second it's a sample, not the count; the counts on the boards are the real ones.
- An end piece that comes down onto a road at a slant overlaps that road for its last few metres.
- Apart from the monorail's riders, pedestrians keep to the square.
- The town's own neighbourhoods have a few dead-end streets where one block stops short of the next.
- Tying it to the 1827 game: see "What integrating it needs" below.

## What is in the kit
| File | What it holds |
|---|---|
| `region_3x3.json` | The region as nine 768 m zones in a 3 x 3 square (2,304 m, about 1.4 miles), Hale's Creek in the middle. The terrain formula is in region coordinates, so the land joins without seams. |
| `town.json` | Larkin Hollow: what each zone is, the streets (named for the founding families), landmarks, the Cedar Heights construction plan. |
| `buildings.json` | 26 civic and commercial buildings, 6 house types, and the construction stages. |
| `vehicles.json` | 12 vehicles, the Kettle (the pair's machine), props, ground surfaces. |
| `characters.json` | The controlled pair, their hidden shared goal, and a seed cast. |

## The nine squares
```
 Orchard Rise      Cedar Heights Estates     The Foothills
 (orchards, tower) (under construction)      (reservoir, ranch)

 Westside          FOUNDERS' SQUARE          Eastside
 (bungalows)       (courthouse, Hale cabin)  (ranch houses, drive-in)

 The Depot         Lower Creek               Fairgrounds
 (rail, elevator)  (highway, garage, diner)  and Farms
```

## What integrating it needs (not done)
1. **Zones that can be settled and simulated.** The base game simulates only the active zone. The 3 x 3 region is also the
   plan for the adjacent land from about 1828, so build it once for both. Terrain drawing for the outer ring can be coarse.
2. **An era layer.** A year-based set of rules and building kits, so 1827 keeps cabins and hay and 1955 uses this kit.
   Building types, props and vehicles come from data files like these, not code.
3. **Roads and vehicles.** Paved streets, kerbs, parking, lanes of cars; the wagon and traffic code is the starting point.
4. **Construction stages at scale.** Cedar Heights lots advancing through the stages over the game.
5. **Services that did not exist in 1827.** Electric light, telephone poles, the water tower, radio, the clock.
6. **The pair.** Following them the way succession lets the player follow another family; the hidden goal stays hidden
   and is revealed by what they do.
7. **A way to reach it.** Either a scenario save loaded from the named-save list (a hand-built world, as a first prototype),
   or the long game's own growth. A scenario save is a separate file, so the 1827 pick-up point is never touched.

## Content guard
Keep it original: no real car marques, brand names or film-specific designs, and no copying of any film's town plan or
character looks. Rename the town, the streets or the pair whenever you like; ids are used only inside this pack.
