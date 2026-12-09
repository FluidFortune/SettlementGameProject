# Los Angeles, today (a third playable scenario, not part of the game)

Asked for by the owner on 8 Dec 2026: "a scenario of modern day Los Angeles as a third playable… that would give a good
idea of what that would look like and also make sure freeways are actually to scale", from Hollywood to Downtown, with
the hilly areas: "Echo Park. Silverlake. Los Feliz… Dodger Stadium built into the hill." Like the Hill Valley Scenario
it is a scene of its own with its own save; the 1827 game never loads it.

## Playing it
In the Godot editor open `expansions/los-angeles-today/la.tscn` and press **Run Current Scene** (Cmd+R). It saves to
`user://la_today.json` (F5, and on closing). Keys are listed on screen (H hides them):
mouse as in the main game; W/A/S/D, Q/E, R/F the camera; **V** drive a car (W/S go and brake, A/D steer, V again to get
out); **T** time of day; **L** labels; **O** the whole map.

**The mayor** (owner, 8 Dec): Zora. A character of this scenario, not the city's real mayor. She welcomes you when the
city opens; her name is in the readout and over City Hall. Her banners hang all over the city (owner, 8 Dec: "authoritarian banners
throughout the city that say 'Hail Mayor Zora'"): a poster in the old propaganda style, her heroic profile against red
sunburst rays (dirty blonde hair, a strong cheekbone; drawn from shapes by `tools/make_banners.py`, nobody's photograph),
"HAIL / MAYOR ZORA" below. About 840 drop banners on buildings (more downtown and in Hollywood) and one on every street
light along the main streets. Across the front of City Hall, facing Grand Park: "ALL FOR ONE AND ONE FOR ZORA", 70 m
long, between two medallions of her.

## What's there
- **15 by 14 squares of 768 m** (11.5 by 10.75 km): from La Brea Avenue to the river, from Mount Lee down to South Park.
  Hollywood, the Hollywood Hills and the Cahuenga Pass, Griffith Park, Los Feliz, Silver Lake and its reservoir, Echo
  Park and its lake, Elysian Park, Chavez Ravine and Dodger Stadium, Chinatown, Downtown.
- **The ground** from the USGS 3DEP survey on an 8 m grid, 36 m by the river to 523 m on Mount Lee. Nothing is shaped
  by hand: Chavez Ravine, the stadium's terraced lots, the 101's trench through Hollywood all come from the survey. The
  checks hold it to the heights the map records for nine peaks (all within 6.5 m).
- **Every street and freeway** from OpenStreetMap, at its real width: freeway lanes 3.66 m (12 ft) with a 2.4 m shoulder
  outside and a 0.6 m one by the barrier; streets 3.3 m a lane with parking along the kerb, sidewalks. Bridges carry
  their decks on piers; tunnels are left out. Lane lines on the freeways, centre lines on two-way streets. The ground is
  graded flat under every road, as a road is.
- **126,721 buildings** on their real footprints; heights where the map has them (downtown's towers: the Wilshire Grand
  at 335 m, the U.S. Bank Tower at 310 m), otherwise by size. Towers over 40 m are always drawn, so the skyline is seen
  from the hills; everything else is drawn in detail within about 2.3 km of where you're looking.
- Water (Silver Lake and Ivanhoe reservoirs, Echo Park Lake, Hollywood Reservoir, the LA River), parks, the chaparral
  on the unbuilt hillsides, Metro and rail lines, neighbourhood and landmark names, freeway numbers.
- **Landmarks** (8 Dec, owner: "Make sure city landmarks actually reflect city landmarks as best you can"). Each
  stands on the map's own footprint at its real height; where the map has only an outline, the recognisable shape is
  built to the real dimensions (`la_landmarks.gd`):
  - *Dodger Stadium*: field level and set into Chavez Ravine (the hill rises 28 m within 150 m), centre field 25°
    east of north, 330 ft down the lines and 395 ft to centre, the five decks in their seat colours, foul poles; the
    outfield pavilions are the map's.
  - *Griffith Observatory*: white, 35.9 m to the top of the copper planetarium dome, a telescope dome each end, 338 m
    up on Mount Hollywood's shoulder. *The Greek Theatre*: its seats up the canyon; the stage house is the map's.
  - *The Hollywood Bowl*: the white concentric arches of the shell, the stage, and seats climbing 30 m up the hill.
  - *Downtown*: City Hall (from the map's five parts: 138.4 m, the stepped top and pyramid), the U.S. Bank Tower
    (the Library Tower, 310 m, from its thirteen parts: the setbacks and the glass crown), the Wilshire Grand (roof at
    284 m, sail and spire to 335.3 m), Central Library's tower and tiled pyramid with its torch, the Bonaventure's
    five glass cylinders, the Disney Hall's steel sails, the Crypto.com Arena's oval and domed roof, Union Station's
    halls and clock tower, Pershing Square's purple bell tower.
  - *Hollywood*: the Capitol Records tower (its fins and the needle), the TCL Chinese Theatre's red columns and bronze
    roofs over the forecourt, the Wiltern's tower at Wilshire and Western, the Hollywood Sign's nine panels on Mount
    Lee (plain: the lettering is a licensed trademark).
  - *Theatres* (25): a lit marquee over the door and a blade sign with the name up the front, facing the street.
    Broadway's are all there (the Million Dollar, Los Angeles, Palace, State, Globe, Tower, Rialto, Orpheum, United
    Artists, Arcade, Cameo, Roxie, Olympic), and Hollywood's (the Pantages, El Capitan, Egyptian, Palladium, Fonda,
    Montalban, Fox), the Wiltern, the Vista, the El Rey. The Eastern Columbia's turquoise clock tower; the Bradbury's brick.
  - *The Cinerama Dome*'s geodesic dome; *Original Tommy's* at Beverly and Rampart, the stand and its sign on a pole;
    *L.A. Live*'s video screens round its plaza (the Ritz-Carlton tower, the Peacock, the Regal are the map's).
  - Roof shapes and colours the map gives (domes, pyramids, building colours, parts with their own heights) are drawn
    for every building, not just these.
- **A car to drive** on the roads and bridges at their real heights; **360 cars** on the freeways and bigger streets,
  each keeping its lane.

## To scale: what was measured
The map draws each of a freeway's two carriageways as its own line. Where the 101 is four lanes each way, the two lines
are 17 to 18 m apart; four lanes at 12 ft with their shoulders is 17.6 m. Drawn that way, the carriageways meet with a
median of 0.6 m to spare (18 places checked). Near interchanges, where the map counts merge lanes, its lines sit closer
than their lane counts allow, and the carriageways overlap there by up to a few metres: the map's mistake, left as is.

## Not in yet
- **Building on the hills** (the owner, 8 Dec: for Los Angeles only): roads and freeways held to a real maximum grade,
  cut into hillsides, built on fill or carried on viaducts, each staged like Hill Valley's. Next.
- Cars don't give way to each other or change lanes; nobody walks.
- Flyovers in the four-level interchange are as high as the map's ends of them make them, which is often too low.
- **Every building has walls that say what it is** (`building.gdshader`): rows of windows on flats and hotels, glass
  curtain walls on offices and towers, shopfronts at street level along the main streets, windows on houses. At night a
  share of the windows are lit. No textures: drawn from each building's kind and height.
- **Along the streets**: street trees (palms on a quarter of the streets and many main ones), street lights on the main
  streets (lit at night), and signals at 1,492 junctions where main streets meet, cycling red and green.
- **100,000 cars** (`la_traffic.gd`, `car.gdshader`), on every road at densities by kind: about 18,000 on the freeways,
  27,000 on the major arterials, 25,000 on the secondary streets, 16,000 on residential streets. Each is in one lane of
  one road and keeps behind the car ahead; at the end of the road it waits for a green where there is a signal and for
  room in the lane it's turning into, then carries on (mostly straight on). Queues back up from red lights and from full
  lanes. Cars leave by the roads off the map and come in by the roads onto it. To keep this fast: a sixteenth of the
  cars are worked out each frame (those out of sight, a fifth as often), and in between the graphics card carries each
  on along its heading at its speed, no further than it was free to go; all of them are drawn as sixteen multimeshes.
  About 10 ms a frame on the build server.
- **Lanes as mapped**: most streets carry their lane count from the map (Sunset, Vermont, Western: five to seven), drawn
  with broken white lines between the lanes, a double yellow line, or a centre turn lane between yellow lines on streets
  with an odd number of lanes. Cars drive in those lanes.
- **Sidewalks stop at junctions**, at the kerb of the road they meet, and stand a kerb's height above the road. The
  same for the painted lines and the street trees.
- The landmarks are simplified massing, recognisable by their shapes, not detailed models. Cars don't change lanes,
  turn across each other's paths without looking, or have lights at night; nobody walks.
- Not modelled as landmarks yet (they are on the map as plain buildings): the Pantages, El Capitan, the Cinerama Dome,
  the Hollywood Palladium, the Music Center's other halls, the Bradbury Building.

## Files
| File | |
|---|---|
| `la.gd`, `la.tscn` | the scene |
| `la_landmarks.gd` | the landmarks |
| `la_traffic.gd`, `car.gdshader` | the 100,000 cars |
| `building.gdshader` | windows, glass and shopfronts on the buildings' walls |
| `check_la.gd` | headless checks: `godot --headless --path game -s res://expansions/los-angeles-today/check_la.gd` |
| `shots_la.gd` | renders (Xvfb + OpenGL) to `user://shots/la_*.png` |
| `data/` | made by `tools/build_data.py` from the sources it names (the OpenStreetMap extract and the terrain tiles, not committed) |
| `tools/` | `extract.py`, `extract_rel.py` (from the .pbf), `build_data.py` (everything else) |

Map data © OpenStreetMap contributors, under the Open Database Licence. Heights: USGS 3DEP, via the AWS Terrain Tiles.
