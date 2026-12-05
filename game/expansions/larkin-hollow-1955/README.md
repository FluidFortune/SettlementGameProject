# The Hill Valley Scenario — Larkin Hollow, 1955 (expansion pack, not yet part of the game)

Set aside by the owner on 4 Dec 2026 as an expansion pack, to be folded into the game later; titled "the Hill Valley
Scenario" on 5 Dec. **The 1827 game never loads any of it.** The prototype is a scene of its own with its own save, so the
1827 game, its saves and its tests are unaffected.

## Playing the prototype (5 Dec)
In the Godot editor: in the FileSystem panel open `expansions/larkin-hollow-1955/larkin.tscn`, then press **Run Current
Scene** (the clapperboard ▶ at the top right; Cmd+R on a Mac, F6 elsewhere). Don't use Play Project (that's the 1827 game).
From a terminal: `godot --path game res://expansions/larkin-hollow-1955/larkin.tscn`.

It saves to `user://larkin_1955.json` (every 30 s, on F5, and on closing) and never opens `saves/settlement_save.json`.
Delete that one file to start the town afresh.

| Keys | |
|---|---|
| Mouse | the same camera as the main game: scroll zoom, thumb wheel turn, right-drag orbit, wheel-press drag pan |
| W/A/S/D, Q/E, R/F, O | move, turn, tilt the camera; O for the whole town from above |
| V (or Enter, Tab, or the button) | drive the Kettle (W/↑ go, S/↓ brake and reverse, A/D or ←/→ steer); V again to park. The camera swings in behind it. (Tab alone didn't reach the game inside the Mac editor, 5 Dec.) |
| G | walk as Jonah, Dr. Finch follows (Shift to hurry); V beside the Kettle to drive again |
| Buttons | along the bottom: drive, walk, dial, pause, speeds, town from above |
| T | try the dial (stopped, in or by the Kettle): it answers warmer or colder to somewhere only the pair know |
| Space, 1–4 | pause; speed: 1 minute, 10 minutes, 1 hour or 6 hours a second |
| F5, H | save; hide the key list |

What's there: the nine squares; Founders' Square with the courthouse clock tower (stopped at 2:50), the Hale cabin by the
creek, the bandstand; Main Street and Hale Street shops; Westside and Eastside neighbourhoods; the high school and
stadium, the drive-in; the depot, grain elevator and a freight train; the highway strip; orchards, the water tower, the
reservoir and quarry, farms and the cemetery; autumn trees; traffic; pedestrians round the square; day and night.
**Cedar Heights builds itself out**: 140 lots, eight crews of four working weekdays 7 to 4, each lot going surveyed,
graded, foundation, framed, roofed, finished, then sold and lived in (about five working weeks a house); nothing appears
at once. The town is stored as records (roads, buildings, lots with their stage) so later builds can change it.

Checks: `godot --headless --path game -s res://expansions/larkin-hollow-1955/check_larkin.gd` (builds, traffic, driving,
twelve weeks of building out, no lot skips a stage, no Sunday work, saves and loads, the 1827 save untouched).
Screenshots: `shots_larkin.gd` (Xvfb + OpenGL), written to `user://shots/hill_valley_*.png`.

## Next: planning and building (owner, 5 Dec)
- **A freeway you route.** Plot it; see what it would take down; approve; then it is built over time in sections: the
  way cleared (what's in it removed cleanly, its families and shops moved), grading, structures and deck, paving, ramps,
  end pieces. An end that doesn't land on a ramp gets a **temporary roadway** down to the street grid.
- **Workers move in**, and the jobs bring demand for housing: more houses get built, never all at once.
- **Zones** placed near and along it, and streets laid by the player: backroads, neighbourhood roads, boulevards.
- **"The Disney Option"** (a futuristic extra, off unless chosen): monorails down the middle of freeways and boulevards,
  with stations of different kinds. Station entries at either side of the street, not in the middle; freeway-line
  stations reached from frontage roads or station parking lots with pedestrian bridges over the road.
- Rule for all of it: always time for construction; never "plop, it's built".

Inspired by the feel of a mid-century small town (a square with a clock tower, neighbourhoods, a new subdivision going up,
a lone old tree, a controlled pair with a secret errand). Names, designs, characters and the machine are original.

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
