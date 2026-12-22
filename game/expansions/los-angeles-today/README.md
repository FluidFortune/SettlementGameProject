# Los Angeles, today (a third playable scenario, not part of the game)

Asked for by the owner on 8 Dec 2026: "a scenario of modern day Los Angeles as a third playable… that would give a good
idea of what that would look like and also make sure freeways are actually to scale". It began as Hollywood to Downtown
with the hills; on 9 Dec the owner asked for the rest: "Complete the map down to Long Beach and the ports of Los Angeles
and Long Beach, the bridges at the ports, Palos Verdes, the Friendship Bell, the Sunken City, Venice Beach, Santa Monica,
Marina Del Rey, LAX… Build it. Cut the data into tiles. Up the street numbers." On 20 Dec, the whole county: "Let's do
the full thing." Like the Hill Valley Scenario it is a scene of its own with its own save; the 1827 game never loads it.

## Playing it
In the Godot editor open `expansions/los-angeles-today/la.tscn` and press **Run Current Scene** (Cmd+R). It saves to
`user://la_today.json` (F5, and on closing). Keys are listed on screen (H hides them):
mouse as in the main game; W/A/S/D, Q/E, R/F the camera; **1–0** go to a place (**G** lists them: Hollywood, Downtown,
the Santa Monica Pier, Malibu and Point Dume, Inglewood, Long Beach, Pasadena and the Rose Bowl, Mount Wilson and the San
Gabriels, Lancaster and the Antelope Valley, Avalon on Catalina); **O** the whole county from above (135 km up); **V** drive a car (W/S go and brake, A/D steer, V again to get out);
**B** build (below); **P** pause the clock, **−/+** slower and faster (a minute a second up to a day a second), **T**
three hours on; **L** labels.

### Building (B)
The owner, 9 Dec: "how do I actually PLAY it? Like to add/subtract/renovate/rebuild?" and, 19 Dec, "let's give building
tools to both, just start building out." With the bar open (`la_build.gd`):
- **Select**: click a building to see what it is (houses, flats, shops, offices; floors, height, footprint, the street
  and neighbourhood, about how many households live there or how many work there). Shift-click adds one; drag across
  an area to pick everything in it (up to 2,500 buildings). Then:
  - **Take down** (or Delete): fenced off, taken down, hauled away. A bare lot is left, fenced.
  - **Renovate…**: a new facade (twelve to choose from), up to six floors added, a change of use (flats, shops,
    offices, a house, sheds). Scaffolding goes up, the work goes on under green netting, the scaffolding comes down.
  - **Rebuild…**: what goes up on the lot: houses (laid out in a row on it), apartments (3–12 floors), shops with flats
    above, offices (3–24), a tower on a four-floor podium (20–80 floors), shops, a warehouse, or a park. The lot is
    the building's footprint, or (for several) the outline round them. It's taken down first, then built.
- **Build on open ground**: drag out a lot (it lines up with the nearest street); anything standing on it comes down first.
- **Projects** lists what's under way and how long each has left.
Nothing changes at once: each plan says what it takes down and what goes up, with about how many households and jobs,
and how many working days it takes; **Approve** (Enter) or drop it (Esc). Twelve crews work, Monday to Friday, 7 am to
3:30 pm; more projects than that wait their turn. Building goes: dug out, foundations, going up (a bare concrete frame,
a tower crane over anything above four floors), finished. A lot may not cross a street (except where the map draws one
under the buildings being rebuilt), go into the sea, or run off the map. A park is graded and planted with trees.
What's done is kept in the save as changes laid over the map; the map's own data is never changed. A tower changed or
built over 40 m joins the skyline seen from everywhere.

**The mayor** (owner, 8 Dec): Zora. A character of this scenario, not the city's real mayor. She welcomes you when the
city opens; her name is in the readout and over City Hall. Her banners hang all over the city (owner, 8 Dec:
"authoritarian banners throughout the city that say 'Hail Mayor Zora'"): a poster in the old propaganda style, her
heroic profile against red sunburst rays (dirty blonde hair, a strong cheekbone; drawn from shapes by
`tools/make_banners.py`, nobody's photograph), "HAIL / MAYOR ZORA" below; drop banners on buildings in every square
drawn in detail (more downtown and in Hollywood) and one on every street light along the main streets. Across the front
of City Hall, facing Grand Park: "ALL FOR ONE AND ONE FOR ZORA", 70 m long.

## What's there
- **The whole of Los Angeles County** (20 Dec): 159 by 294 squares of 768 m (122 by 226 km), of which the 22,073 that
  the county line touches (and one more round them) have ground, streets and buildings of their own: the Antelope
  Valley (Lancaster, Palmdale), the Santa Clarita Valley, the San Gabriel Mountains to Mount Baldy, the San Fernando and
  San Gabriel Valleys, Pasadena, the city from the Valley to San Pedro, Malibu and the Santa Monica Mountains, the beach
  cities, Long Beach and the ports, the Gateway Cities, Pomona, and the islands of Santa Catalina and San Clemente.
  Beyond the line (Ventura, Kern, San Bernardino and Orange Counties) the ground goes on coarsely, without streets or
  buildings, to the edge of the region's rectangle. (Till 20 Dec the region was 47 by 63 squares, Santa Monica to Long
  Beach and Hollywood to Point Fermin.)
- **The ground** from the USGS 3DEP survey on an 8 m grid: the sea to 3,062 m on Mount San Antonio (Mount Baldy), on the
  county line. The checks hold it to the heights the map records: 211 of its 238 peaks within 12 m, and Mount Baldy,
  Baden-Powell, Islip, Wilson, Lukens, San Pedro Hill, Catalina's Mount Orizaba and San Clemente's Mount Thirst all
  within 3.4 m. (Most of the rest are the map's own slips: Old Mount Emma at 1 m; Sunset Peak at 1,723 m, where the
  survey has 1,765.)
- **The country**: ground the map leaves blank, away from buildings and streets, is chaparral (the hills, the
  mountains' slopes); in the Antelope Valley, the Mojave's edge, it's desert, and so is the open ground along the
  valley's roads away from buildings. Woods are planted with trees.
- **The sea** is everything on the sea's side of OpenStreetMap's coastline, which runs into the harbours along the
  wharves (taken by `tools/coast.py` from the whole Southern California extract: the county's own cut leaves out the
  Orange County shore, and the sea ran in through the gap). Water mapped as an area that opens onto it at sea level (Marina del Rey's basins, the
  channels) is the sea too. The land within two cells of it is kept at least 1.5 m above it (the survey's sea floor
  runs under the wharves).
- **Every street and freeway** from OpenStreetMap, at its real width: freeway lanes 3.66 m (12 ft) with a 2.4 m shoulder
  outside and a 0.6 m one by the barrier; streets 3.3 m a lane with parking along the kerb, sidewalks that stop at the
  kerb of the road they meet; lane lines, centre lines, centre turn lanes as mapped. Bridges carry their decks on piers,
  and clear what they cross: a bridge is raised where it passes over a road or a line on a lower layer (6.4 m a layer),
  easing back down at no more than 6%. The roads the map marks as being rebuilt (the Vincent Thomas Bridge's deck among
  them) are drawn as they're being built. 471,012 roads.
- **3.06 million buildings** on their real footprints; heights where the map has them, otherwise by size. Houses without
  a mapped roof get a hipped one, tile or shingle. USC and UCLA are brick and tile, LMU and the Palos Verdes hills white
  stucco and tile, the Getty travertine. Each building's walls say what it is (rows of windows, office glass,
  shopfronts on the main streets; `building.gdshader`), and some windows are lit at night. Buildings on piers stand on
  the deck.
- **Pools**, lakes and reservoirs (3,004; each flat at a little below its shore, the ground under it let down below its
  water: the survey reads a lake's surface, and till 20 Dec hid Silver Lake and Castaic under it), piers (the Santa Monica Pier's deck on its piles), breakwaters, the
  runways and taxiways at LAX with their markings, beaches, the landslide's broken ground.
- **The Metro** (`la_metro.gd`): every rail line in the open, ballast and two rails at standard gauge, on viaducts where
  it's raised; platforms with canopies; M signs at the subway's entrances; the stations named. Trains run the A, B, C, D,
  E and K lines (and the Waterfront Red Car, the Getty's tram, Angels Flight): 143 of them, light-rail trains of three
  27 m cars, subway trains of six; up to 25 m/s, 25 s at each station. The A Line stops at 50 stations, Long Beach to
  Pomona.
  Subway trains run underground, unseen.
- **Traffic** (`la_traffic.gd`): the roads are filled at a busy weekday afternoon's density, half as many again as the
  first map's 100,000 cars came to (owner, 9 Dec: "Up the street numbers"): 3.6 million cars across the county's
  roads. Those within about 3.6 km of where you're looking are driven car by car (60,000 to 80,000 round Downtown,
  fewer at the beach); as you go, the roads ahead fill and those behind are let go. Each car keeps its lane and its
  distance, waits at red lights (22,750 signalled junctions) and for room in the lane it's turning into. 20 to 26 ms
  a frame on the build server with 80,000 cars.
- **Along the streets**: street trees (palms on many), street lights on the main streets, signals cycling red and green.

### Landmarks
Each stands on the map's own footprint at its real height; where the map has only an outline, the recognisable shape is
built to the real thing's dimensions (`la_landmarks.gd`, placed by `tools/landmarks_region.py`). Shapes only: no logos.
- *Hollywood to Downtown* (8 Dec): Dodger Stadium in Chavez Ravine, Griffith Observatory, the Hollywood Bowl, the Greek,
  City Hall, the U.S. Bank Tower, Central Library, the Bonaventure, Disney Hall, the Crypto.com Arena, Union Station,
  Pershing Square's bell tower, the Capitol Records tower, the Chinese Theatre, the Wiltern, the Cinerama Dome, Original
  Tommy's, L.A. Live, the Eastern Columbia, the Hollywood Sign (plain panels: its lettering is a licensed trademark),
  and 30 theatres' and venues' marquees and blade signs, Broadway's and West Hollywood's among them.
- *The Wilshire Grand*, redrawn (owner, 9 Dec: "the top of it looks… weird and not well-formed"): the map has the block's
  outline and a few parts of the tower without heights, so it was a thin sliver with boxes floating over it. Now the
  podium over the block, the tower (the slab along Wilshire at the Figueroa end) in glass to its 73rd floor at 253 m,
  the sail-shaped crown rising 30 m toward that end (to 283 m), and the spire up the sail's high edge to 335.3 m.
- *The harbour*: the Vincent Thomas Bridge (green, its 457 m main span 56 m over the Main Channel, towers 111 m, blue
  lights on its cables); the Long Beach International Gateway (two towers of two white pylons, 157 m, stays fanning to
  the deck, 62 m clear); the container cranes along the terminals (50, where the map has them, each facing the water);
  the Queen Mary (black hull, white decks, three red funnels); the USS Iowa; the Aquarium of the Pacific's wave roof;
  Angels Gate Lighthouse at the end of the breakwater; boats moored along the marinas' docks (6,900).
- *San Pedro and Palos Verdes*: the Korean Bell of Friendship's pavilion in Angels Gate Park; Point Fermin Lighthouse;
  Sunken City's broken slabs at the foot of the cliff; Point Vicente Lighthouse; Terranea and the peninsula's hills of
  stucco houses with tile roofs and pools; Crenshaw Boulevard's end, a barrier and the trail on into the Portuguese Bend
  Reserve; the Portuguese Bend landslide (its broken ground, and Palos Verdes Drive South across it patched and
  re-patched); Palos Verdes Drive's segments named; the Gaffey Street overpass.
- *The coast*: the Santa Monica Pier with the Pacific Wheel (lit at night) and the West Coaster; the Third Street
  Promenade's ivy dinosaurs; the VENICE sign over Windward Avenue; Marina del Rey's basins and boats.
- *LAX*: the Theme Building's crossed arches and its lifted restaurant; the control tower; the gateway's fifteen glass
  pylons (lit) and LAX.
- *Campuses*: USC's brick and tile, Tommy Trojan, the Coliseum's bowl and its Peristyle with the Olympic torch; UCLA's
  Royce Hall (twin towers facing Powell) and Powell Library (its octagonal dome); LMU's Sacred Heart Chapel.
- *Inglewood*: SoFi Stadium under its canopy; the Kia Forum's ring of eighty white columns; Intuit Dome; Randy's Donuts'
  giant donut.
- *The Westside*: the Beverly Center (and its escalator tubes), the Grove's fountain and trolley, the Farmers Market
  clock tower, the Academy Museum's sphere, LACMA's neighbours the Petersen (red, wrapped in steel ribbons) and the La
  Brea Tar Pits (the Lake Pit and its mammoths); West Hollywood's venues with marquees: the Whisky a Go Go, the Roxy, the
  Troubadour, the Comedy Store, the Viper Room; Chateau Marmont, the Pacific Design Center; the Sunset Strip's
  billboards (plain, lit).

## How it's drawn: tiles
The region is too big to draw or even hold at once, so the data is cut into the squares (`tools/build_region.py`):
- `data/tiles/t<k>.bin.gz`: one file per square inside the county line (22,073) with its buildings and pools, read when
  the square is wanted. A square with no file has nothing built on it (past the line, or out at sea).
- `data/ground.bin.gz` and `data/ground/g<k>.bin.gz`: the ground on its 8 m grid and what covers it (heights in
  decimetres), a file per square (loaded when a square is first wanted, let go when long unused), and a coarse grid of
  the whole region (every 12th point, 96 m) for the far ground and the labels. Cut by square on 20 Dec so a region can
  grow to a county without the whole ground held at once (`tools/ground_tiles.py`; it also converts a region written
  whole). Opening is a little quicker for it: 6 s where it was 7.5 (Portland, on the build machine).
- `data/network.bin.gz`: every road's line and heights, kind, width, lanes, which squares it runs through, where road
  ends meet, the signals. Kept flat in the scene; a road is made into a record only when something needs it.
- `data/towers.bin.gz`: the buildings over 40 m (1,134), always drawn.
- `data/map.json.gz`, `data/metro.json.gz`, `data/names.json.gz`: landmarks, lakes, places, piers, runways; rail.

Within about 2.3 km of where you're looking (more as you rise), each square is drawn in detail: its ground, roads,
buildings, pools, rails, trees, lights, signals and banners. Beyond, the ground is drawn coarsely (96 m) in blocks of
4 by 4 squares, each leaving out the squares drawn in detail; the freeways and the towers are drawn everywhere. The
far ground's blocks are made within 42 km of where you're looking (further the higher you are), nearest first, a few
milliseconds' worth each frame, and let go beyond; so the county's 2,964 blocks aren't all made when it opens (it opens
in about 9.5 s on the build machine). The haze thins as you rise, so the whole county can be seen from high up.

**The benchmark** (`la_bench.gd`): **F9** in the scene, or `godot --path game -s res://tools/bench_city.gd -- city=la`
(or `pdx`), in a window. Three views (the whole region from above; street level downtown; moving through the city at
90 km/h), each settled and then measured for 10 s with the frame rate uncapped. It reports frames a second and the
slowest 1%, the cars the region models against the cars driven round you, the processor's time for a traffic step, the
squares drawn in full, draw calls, triangles and memory; the report is shown, copied to the clipboard and saved to
`user://bench_<time>.txt`.

**Building the county** (`tools/county.json`, the default region): Geofabrik's Southern California extract, cut to
boxes round the county with whole ways kept (`tools/cut.py`: `lacounty.osm.pbf`, 372 MB); its outline
(`tools/county_outline.py`); `extract_region.py` on the cut; `coast.py` for the whole coastline; then `build_region.py`
(about 35 minutes, and 6 GB held at most, on the build machine: the grids are kept on disk). The terrain tiles: 27,798
of them at zoom 15.

### The engine in another year (22 Dec)

`../arroyo-avenue-1931/` runs a corridor of the county as it might have stood about 1931 on this engine, to see what
another year needs. What it added here is all switches, off for Los Angeles and Portland: `extract_region.py` keeps each
building's year built (`yr`, from `start_date`; the county's are the assessor's); `build_region.py` has a `groves` rule
(`city.py`) and two ground covers, 20 a planted grove and 21 bare earth; `la.gd` draws a grove's trees on every point of
the 8 m grid (`_groves`, where `groves` is set) and has `sidewalks`, `street_lamps`, `signals_on`, `traffic_density` and
`day0_unix`.

## To scale: what was measured
The map draws each of a freeway's two carriageways as its own line. Where the 101 is four lanes each way, the two lines
are 17 to 18 m apart; four lanes at 12 ft with their shoulders is 17.6 m. Drawn that way, the carriageways meet with a
median gap of 0.3 m (14 places checked). Every freeway carriageway in the region (3,117) is its lanes at 3.66 m and
its shoulders.

## Not in yet
- **Roads and zones**: new streets and freeways, and zoning, aren't in Los Angeles yet (Hill Valley has them). Nor is
  building on the hills (the owner, 8 Dec): roads held to a real maximum grade, cut into hillsides, built on fill or
  carried on viaducts. Nobody lives in or moves out of the buildings: the households and jobs are estimates, not people.
- The landmarks can't be picked (they're drawn whole, not from the map's buildings); a building the map draws in parts
  (City Hall, the U.S. Bank Tower) is picked a part at a time, or all at once by dragging across it.
- Cars don't change lanes, turn across each other's paths without looking, or have lights at night; nobody walks.
  (Since 19 Dec they stop short of your car in their lane, and your car stops against theirs instead of passing
  through.)
  Cars aren't driven beyond about 3.6 km of where you're looking (they're counted there, not moved).
- Flyovers in the big interchanges are as high as the map's ends of them make them, which is sometimes too low. Where
  ways meet they meet at one height, the approaches ramped at up to 6% (`tools/heights.py`); some lesser roads on hills
  still have steps where the survey does.
- The landmarks are simplified massing, recognisable by their shapes, not detailed models.
- A square takes about 85 ms to draw in detail, so moving far (the number keys) brings the city in over a second or two.
- The map's peaks: Ridgecrest Hill is 11.8 m lower in the survey than the map records.

## Files
| File | |
|---|---|
| `la.gd`, `la.tscn` | the scene: reading the data, drawing squares as they're wanted, driving, the readout |
| `la_landmarks.gd` | the landmarks |
| `la_traffic.gd`, `car.gdshader` | the traffic |
| `la_metro.gd` | rail lines, stations, trains |
| `la_build.gd` | the clock; picking buildings; taking down, renovating, rebuilding, building on open ground; crews and sites |
| `building.gdshader` | windows, glass and shopfronts on the buildings' walls |
| `check_la.gd` | headless checks: `godot --headless --path game -s res://expansions/los-angeles-today/check_la.gd` |
| `shots_la.gd` | renders (Xvfb + OpenGL) to `user://shots/la_*.png` |
| `tour_la.gd` | the drive for the highlight video: Godot's movie maker, the car steered along streets by name; prints each clip's frames |
| `data/` | made by `tools/build_region.py` from the sources it names (the OpenStreetMap extract and the terrain tiles, not committed) |
| `tools/` | `extract_region.py` and `extract_construction.py` (from the .pbf), `build_region.py` with `landmarks_region.py` and `heights.py` (everything else), `make_banners.py`; `extract.py`, `extract_rel.py`, `build_data.py` built the first, smaller map |

Map data © OpenStreetMap contributors, under the Open Database Licence. Heights: USGS 3DEP, via the AWS Terrain Tiles.
