# Portland, today (a fourth playable scenario, not part of the game)

Asked for by the owner on 19 Dec 2026: "Can you do the same build-out for Portland, OR and its suburbs? Probably about the
same footprint." And: "attention to detail on the bridge and famous landmarks." And: "And Mt. Adams. Don't forget Mt.
Adams." And on 20 Dec: "expand out more as well... more to the Southwest to include out to McMinnville down 99W... Cornelius
and Forest Grove and the SR 47 corridor connecting Forest Grove toward McMinnville and Hagg Lake Recreational Area just to
add some foresty shit." Like Los Angeles it is a scene of its own with its own save; the 1827 game never loads it. It isn't on the
website (owner's call to make).

## Playing it
In the Godot editor open `expansions/portland-today/portland.tscn` and press **Run Current Scene** (Cmd+R). It saves to
`user://portland_today.json`. Everything works as in Los Angeles (see its README): the keys, driving (V), the clock, the
building tools (B). **1–0** go to: downtown and the waterfront; the Willamette's bridges from the Eastside; the St. Johns
Bridge and Cathedral Park; the Fremont Bridge and the Pearl; OHSU, the aerial tram and South Waterfront; Washington Park
and Pittock Mansion; Forest Grove and Hagg Lake; McMinnville, at the end of 99W; Vancouver and the Interstate Bridge;
Oregon City and Willamette Falls.

## The region
Forest Grove, Hagg Lake and McMinnville to Gresham and Troutdale, Vancouver to Oregon City: 96 by 77 squares of 768 m
(73.7 by 59.1 km, 4,360 km²; until 20 Dec it ended at Hillsboro and Lake Oswego, 62 by 51), with Cornelius, Gaston and
Yamhill along SR 47, Sherwood, Newberg, Dundee and Lafayette along 99W, and the Coast Range's foothills round Hagg Lake.
214,000 streets and paths, 853,000 buildings, the MAX, the streetcar and the railways, 1.1 million cars at a weekday's
density. From OpenStreetMap (Geofabrik's Oregon and Washington extracts, cut to the region) and the USGS 3DEP survey,
built by the Los
Angeles scenario's tools with this city's settings (`tools/region.json`; `CITY=.../region.json python3
../los-angeles-today/tools/build_region.py <sources>`). It runs on the Los Angeles scenario's engine (`portland.gd`
extends `la.gd`); only what makes it Portland is here.

- *The rivers.* The Willamette and the Columbia are too big for the extract to carry as water, so they're found on the
  survey, which flattens a river's surface (4.0 m across the Willamette downtown, its banks 10 m): from each river's
  middle line, the flat ground at the river's height, joined to it. Willamette Falls, where the survey isn't flat, is
  filled by hand (`fill` in region.json).
- *The look.* Pitched roofs in asphalt shingle, painted-siding walls on houses (Los Angeles keeps its tile and stucco);
  no palm-lined streets; no Mayor Zora banners (Los Angeles only).
- *The country.* Woods are planted with Douglas firs where they're drawn in detail (about one every 16 m, some gaps, each
  its own height), fields are a winter's green, vineyards (the Dundee Hills, along 99W) the brown of bare vines, and
  ground the map leaves blank away from any building or street is field, not city. Lakes and reservoirs (Hagg Lake among
  them) lie a little below their shores, the ground under them let down below the water (the survey reads a lake's
  surface: till 20 Dec it hid them).

## The bridges (`tools/landmarks_portland.py`, `pdx_landmarks.gd`)
The map's bridge roads were laid straight between their own ends; where a bridge is cut into several ways, a way
between two piers lay on the water. Each bridge's deck is raised to its real clearance over its main span (falling away
at 4–5% along the approaches, then joined to the streets by `heights.py`), and its structure is built along the deck
with its real spans set over the channel, in its own colours:

| Bridge | Built as | Main span; clearance | Colour |
|---|---|---|---|
| St. Johns (1931) | suspension, Gothic towers 124 m, the cathedral arches of its approach over Cathedral Park | 368 m; 62 m | ODOT green |
| Fremont (1973) | tied arch over two decks, the arch 116 m over the river, two flags at the crown | 383 m; 53 m under the lower deck | white |
| Broadway (1913) | Rall bascule (top chords dipping to the middle, counterweights over the deck), Petit trusses | 85 m; 21 m | Golden Gate red |
| Steel (1912) | double-deck lift: the railroad through the trusses, the road and the MAX on top; two towers | 64 m; 8 m (lower deck) | black |
| Burnside (1926) | Strauss bascule on deck trusses; its two Italian Renaissance towers | 77 m; 20 m | grey |
| Morrison (1958) | Chicago bascule on deck trusses; control houses with canted windows | 87 m; 21 m | grey |
| Hawthorne (1910) | Parker trusses, the lift span between towers 50 m over the deck | 74 m; 15 m | green, red trim |
| Marquam (1966) | double-deck cantilever truss, deeper over its river piers | 134 m; 40 m | grey-green |
| Ross Island (1926) | cantilever deck truss, its lower chord an arch | 163 m; 36 m (est.) | deep blue-green |
| Tilikum Crossing (2015) | cable-stayed, white towers 55 m over the river, lights along the deck; trains, buses, people | 238 m; 24 m | white |
| Sellwood (2016) | three steel deck arches, two ribs each | 142 m; 23 m | grey |
| Interstate (1917, 1958) | twin Parker truss bridges, each with its lift span and towers; the hump south of them | 85 m; 12 m (22 m at the hump) | grey-green |
| Oregon City Arch (1922) | a steel arch cased in gunite, pylons at its ends | 110 m | gunite white |

Sources: Multnomah County (multco.us), ODOT, TriMet, HAER and the National Register nominations, and each bridge's own
records; the Ross Island's clearance is an estimate. The scene's own piers aren't drawn under these: each stands on its
own.

## The landmarks
Union Station's clock tower with its "GO BY TRAIN" and "UNION STATION" signs; the "Portland Oregon" sign on the White Stag
Building (in December its stag's nose glows red); Pioneer Courthouse Square, its brick steps and weather column, and in
December the city's Christmas tree; the Chinatown Gateway; USS Blueback moored at OMSI; the aerial tram (its tower and
stations, its two cars running between South Waterfront and OHSU, three minutes a trip); Willamette Falls, its 460 m
horseshoe; Big Pink, the Wells Fargo Center, the Portland Building and the Convention Center's glass spires in their
colours. (Portlandia isn't drawn: the sculptor keeps its likeness.)

## The mountains (`tools/build_far.py`, `far.gdshader`)
The land beyond the region, from the survey's tiles: coarse (about 800 m) over the Cascades, the Coast Range and the
Columbia's gorge round the region, fine (120 m) round the five volcanoes: Mount Hood (3,429 m, east-southeast of
downtown), Mount St. Helens (2,549 m, its crater open to the north), Mount Adams (3,743 m, north-east), Mount Jefferson
(3,199 m) and Mount Rainier (4,392 m). It's drawn in a world of its own by a camera that moves with the scene's, shown
behind the region (it's 50 to 165 km off, past where the scene draws), sunk by the Earth's curve as seen from the camera,
hazed with distance, lit by the scene's sun, snow down to about 1,300 m in December. L shows their names. They're at
their real size: from downtown Mount Hood stands about two degrees over the horizon, as it does.

## Checks
`godot --headless --path game -s res://expansions/portland-today/check_pdx.gd`: the region, its hills against the map's
heights, the rivers, every bridge's clearance against its records, its roads drivable (none steeper than 8.5%), no
scene piers in the channels, the St. Johns' towers and the Fremont's arch at their heights, a car on the St. Johns 62 m
over the river, the volcanoes' heights and bearings, the traffic and the MAX running.
Pictures: `shots_portland.gd` (Xvfb + OpenGL), to `user://shots/pdx_*.png`.

## Known gaps
The bridges' lift and bascule spans don't open yet. The aerial tram's tower stands where the line crosses Lair Hill
(placed, not surveyed). The falls are a white curtain along their crest, not moving water. Landmarks still to come:
Pittock Mansion's chateau roofs, the Japanese and Rose gardens, Lan Su, Mount Tabor's reservoirs, PDX's tower.
