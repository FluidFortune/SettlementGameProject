# Larkin Hollow, 1955 — expansion pack (not yet part of the game)

Set aside by the owner on 4 Dec 2026 as an expansion pack, to be folded into the game later. **Nothing here is loaded by
the game.** It is data and notes only, so the 1827 game, its saves and its tests are unaffected.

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
