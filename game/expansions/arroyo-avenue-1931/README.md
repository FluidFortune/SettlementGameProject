# Arroyo Avenue, about 1931: a test

A small test of one question: can the engine that draws Los Angeles County as it is today draw a piece of it as it was?

The owner made an atlas of eight sheets (22 December 2026). Each sets a piece of the County Surveyor's map of Arroyo
Avenue (C.S. B-426, sheets 1 and 2; surveyed 1929–30, with later revisions) above today's map of about the same ground,
from Barranca Street in West Covina to Union Avenue in Pomona. He asked: "Try a small test of the 1931 corridor."

This is that test. It is not a survey and not yet a scenario.

    godot --path game res://expansions/arroyo-avenue-1931/arroyo.tscn
    godot --headless --path game -s res://expansions/arroyo-avenue-1931/check_arroyo.gd

It runs on the Los Angeles scenario's engine (`arroyo.gd` extends `la.gd`) and shares its origin and its squares, so a
place here is the same place in the county scenario: `shots_arroyo.gd` renders both from the same cameras
(`when=1931`, `when=today`).

The frame is 23 by 14 squares of 768 m (17.7 by 10.8 km): Covina and San Dimas to Walnut, West Covina to Pomona. The
data is about 5 MB and opens in under two seconds.

## What the sheets show, set against today's map

`tools/atlas/` places each sheet's panels on the ground and draws today's roads over the historic one (the overlaps).

- **Arroyo Avenue's surveyed line is under the San Bernardino Freeway.** The atlas's own marks on sheet 1 (A at Barranca
  Street, B at Oregon Avenue) fall 1.4 m and 3.0 m from the middle line between the freeway's two carriageways; its A on
  sheet 2, 7.6 m. On sheets 1 to 4 the freeway lies along the surveyed centre line from edge to edge.
- **The old road is still there, under other names.** Holt Avenue, which left the new line east of Barranca and wound
  over the hills as the Pomona and Covina Road, is today's East Holt Avenue and Covina Hills Road. Oregon Avenue is Grand
  Avenue. The Pomona and Covina Road into Pomona is Ridgeway Street. Bellevue Avenue north of Holt is Fairplex Drive.
  Roselawn Avenue began where Humane Way begins.
- **The printed distances still measure true**, within one part in a hundred. Sheet 8 prints 1,169.04 ft on Valley
  Boulevard between Roselawn and Bellevue: today's map makes it 1,173 ft (357.6 m). Holt from Bellevue to Union:
  1,311.67 ft printed, 1,320 ft today. Bellevue from Holt up to Arroyo Avenue: 1,119.22 ft printed, about 1,110 ft today.
- **The map of today remembers the old highway.** OpenStreetMap tags the freeway "US 99 Hist" from the frame's west
  edge as far as the Orange Freeway interchange and no further. The first survey's line east of the old San Dimas Avenue junction, laid
  out here from the bearing printed on sheets 6 and 7, meets the freeway's middle 42 m from where that tag ends.
- **The line was still moving in 1931.** At Kellogg Hill a straight line is marked "abandoned by County Surveyor January
  1931". East of the San Dimas Avenue junction the first line, straight on to Valley Boulevard, is marked "this location
  abandoned, for new location see alignment above"; a note along the line above it reads "abandoned by County Surveyor
  Sept 1932"; and the State's suit to condemn the land for its own line is dated July 1932. The Chino Valley Freeway now
  runs along that State realignment down to Holt Avenue.

Sheets 1, 2, 3, 4, 7 and 8 are placed well enough to draw over (how each was placed is printed under its overlap).
Sheets 5 and 6 are not: two drawings share each sheet, no junction on them survives to place them by, and the fits tried
disagreed with the surveyor's own north arrow. Their frames are taken from the atlas's modern panels instead.

## What is drawn, and where each thing comes from

| | from |
|---|---|
| Arroyo Avenue's line (Barranca to the San Dimas Avenue junction) | the middle of today's freeway, checked against the sheets as above |
| Open from Barranca to Oregon; "proposed" east of it | sheet 1 writes it so. The proposed part is drawn as a graded track 12 m wide that nothing drives on |
| The first survey's line east of the junction (1.4 km) | sheets 6 and 7: bearing S 75°55'45" E, and the curve onto Valley Boulevard (radius 1,500 ft through 15°55'15"), laid out from today's Ridgeway Street at Valley Boulevard. Good to about 40 m |
| The old road and the other roads the sheets draw | today's streets on the same lines, under the sheets' names (`SHEET_ROADS` in `tools/era_1931.py`) |
| La Puente Road (vacated), Roselawn Avenue, Bellevue Avenue south of Holt | read off sheets 7 and 8 (bearings where printed); nothing of today's is on their lines. Good to about 30 m |
| Every other street | **a rule**: kept if buildings of 1931 or before stand along it (three or more, at least one to 250 m). 931 kept, 8,305 left out |
| Buildings | today's map, those it dates to 1931 or before (`start_date`: Los Angeles County's are the assessor's year built). 9,521 of the frame's 117,476; today's names left off |
| The ground | the USGS survey of today's ground: the freeway's cuts and fills are still in it |
| Groves, open ground, yards | **a rule**, not a source (`region.json` "groves"): flat ground is planted in ten-acre lots, four in five of them; hills are left; a yard of bare earth round each building. The sheets do note orange, lemon and walnut groves along the line, and rows of walnut trees on Valley Boulevard |
| Railways | today's main lines, all older than 1931 (Southern Pacific, Union Pacific, Santa Fe); today's Metro left out |
| Places | towns that were there (Pomona, Covina, San Dimas, La Verne, Spadra, Charter Oak, Walnut), and three tracts the sheets name |

What it gets wrong, knowingly: anything pulled down since 1931 is missing (the map only knows what stands); the cars and
the yellow centre line are today's; Pomona's streets have no sidewalks (the switch is for the whole region); the Pacific
Electric's lines are not drawn; where a kept street crosses the freeway on a bridge today, it follows the ground instead.

## What the engine gained

In `los-angeles-today/` (used by this scenario only; the others are unchanged):

- `la.gd`: ground cover 20 (a planted grove, a tree on every point of the 8 m grid) and 21 (bare earth); switches
  `groves`, `sidewalks`, `street_lamps`, `signals_on`, `traffic_density`, `day0_unix` (a scenario set in another year).
- `tools/extract_region.py` keeps each building's year built (`yr`).
- `tools/build_region.py` and `city.py`: the `groves` rule.

## Tools

| | |
|---|---|
| `tools/region.json` | the frame, for `los-angeles-today/tools` (`CITY=`) |
| `tools/era_1931.py` | makes the 1931 sources from today's (`extract_region.py` on the frame), then `build_region.py` builds them |
| `tools/centre_line.py` | the middle line of a freeway from its two carriageways |
| `tools/sheet_frames.json` | where each sheet lies on the ground |
| `tools/atlas/` | the sheets' panels found (`panels.py`), the modern panels placed (`register.py`, `refine.py`), the A and B marks read (`marks.py`), the historic panels placed (`control.json`, `autofit.py`, `north.py`, `hist.py`), the overlaps drawn (`overlap.py`). They need the eight sheets (`ATLAS_SHEETS=`), which are not in the repository |
| `tools/dates/` | what today's map can say about other years, county-wide: buildings by year built, railways mapped as gone, roads still tagged with old route numbers (`scan_years.py`, `years_report.py`, `scan_old.py`, `scan_oldref.py`; what they found on 22 December is in `results.json`); see `docs/design-notes.md` |
| `tools/pairs.py` | sets each 1931 shot above the same camera's shot of today |

Map data © OpenStreetMap contributors (ODbL). Heights: USGS 3DEP.
