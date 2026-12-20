"""Which city the region tools build (19 Dec 2026, when Portland joined Los Angeles).

extract_region.py and build_region.py were written for Los Angeles. They read their region from here: Los Angeles by
default, or the city whose region file is named in the CITY environment variable, e.g.

    CITY=../../portland-today/tools/region.json python3 build_region.py <sources folder>

A region file (JSON) gives:
  name        the city
  bbox        [west, east, south, north], degrees: what the extract keeps
  origin      [lon, lat]: where x and z are measured from (metres east and south)
  squares     [nx, ny] of 768 m;  corner: [x0, z0], the region's north-west corner in metres
  out         the data folder written, relative to the region file
  dem         the terrain tiles' folder in the sources folder
  water       "coastline" (the sea, from OpenStreetMap's coastline: Los Angeles) or "rivers" (the rivers mapped as
              water areas, drawn on the ground at the survey's own water level: Portland)
  landmarks   the landmarks module (a .py file), relative to the region file
  slide       [[lon, lat], ...]: a landslide drawn as broken ground (Los Angeles' Portuguese Bend), or []
  roofs       optional: [[r, g, b], ...], the pitched roofs' colours where the map gives none (Los Angeles: two in three
              clay tile, the rest shingle)
  walls       optional: [[r, g, b], ...], low buildings' walls where the map gives none (Los Angeles: stucco and stone)
  fill        optional: [[x0, z0, x1, z1, below], ...]: boxes over falls and rapids, water wherever lower than `below` (m)
              near the river's middle line (Portland: Willamette Falls)
"""
import json
import math
import os

_here = os.path.dirname(os.path.abspath(__file__))
LA = {
    "name": "Los Angeles", "bbox": [-118.5056, -118.1143, 33.6985, 34.1361], "origin": [-118.285, 34.0875],
    "squares": [47, 63], "corner": [-20352.0, -5376.0], "out": os.path.join(_here, "..", "data"), "dem": "dem2", "water": "coastline",
    "landmarks": os.path.join(_here, "landmarks_region.py"),
    "slide": [[-118.3765, 33.7378], [-118.3740, 33.7445], [-118.3668, 33.7502], [-118.3560, 33.7535], [-118.3455, 33.7540],
              [-118.3378, 33.7500], [-118.3345, 33.7420], [-118.3395, 33.7385], [-118.3490, 33.7372], [-118.3580, 33.7350],
              [-118.3680, 33.7345]],
}


def load():
    path = os.environ.get("CITY", "")
    if not path:
        return dict(LA)
    with open(path) as f:
        c = json.load(f)
    base = os.path.dirname(os.path.abspath(path))
    c["out"] = os.path.normpath(os.path.join(base, c["out"]))
    c["landmarks"] = os.path.normpath(os.path.join(base, c["landmarks"]))
    return c


C = load()
NAME = C["name"]
W, E_, S, N = C["bbox"]
LON0, LAT0 = C["origin"]
KX = 111320.0 * math.cos(math.radians(LAT0))
KZ = 110574.0
NX, NZ = C["squares"]
X0, Z0 = C["corner"]
OUT = C["out"]
DEM = C["dem"]
WATER = C["water"]
LANDMARKS = C["landmarks"]
SLIDE_LONLAT = C.get("slide", [])
ROOFS = [tuple(c) for c in C.get("roofs", [])]
WALLS = [tuple(c) for c in C.get("walls", [])]
