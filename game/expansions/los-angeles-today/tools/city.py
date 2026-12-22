"""Which city the region tools build (19 Dec 2026, when Portland joined Los Angeles).

extract_region.py and build_region.py were written for Los Angeles. They read their region from here: Los Angeles County
by default (county.json), or the city whose region file is named in the CITY environment variable, e.g.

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
  wild        optional: what covers unmapped ground away from buildings and streets ("farm" in Portland's country,
              "scrub" in Los Angeles County's hills); without it, unmapped ground is the city's
  desert      optional: [[lon, lat], ...]: where that ground, and mapped scrub, is desert (the Antelope Valley)
  groves      optional: {"slope": 0.10, "yard": 30, "lot": 201.168, "planted": 0.8, "over": 72, "verge": 9, "fallow": "scrub",
              "bare": "earth"}: ground the map leaves bare, outside the yards round buildings (`yard` metres), is planted grove
              where it lies flatter than `slope` (judged over `over` metres), in lots `lot` metres square of which
              `planted` are grove and the rest left open (`fallow`: "farm" if not given); steeper ground is `wild`; the
              trees stand `verge` metres back from the roads; yards and roadsides are `bare` (the city's ground if not
              given). A rule for a region drawn as it once was (the Arroyo Avenue corridor, 1931), not a survey of anything
  outline     optional: a file of the region's outline (JSON {"rings": [[[lon, lat], ...], ...]}, Los Angeles County's):
              only the squares it touches (and outline_margin more round them, default 1) are kept
  fill        optional: [[x0, z0, x1, z1, below], ...]: boxes over falls and rapids, water wherever lower than `below` (m)
              near the river's middle line (Portland: Willamette Falls)
"""
import json
import math
import os

_here = os.path.dirname(os.path.abspath(__file__))
# Los Angeles is the whole county (20 Dec 2026): county.json. (Till then the region was Santa Monica to Long Beach:
# bbox [-118.5056, -118.1143, 33.6985, 34.1361], 47 by 63 squares from corner [-20352, -5376], terrain tiles in "dem2".)
LA = os.path.join(_here, "county.json")


def load():
    path = os.environ.get("CITY", "") or LA
    with open(path) as f:
        c = json.load(f)
    base = os.path.dirname(os.path.abspath(path))
    c["out"] = os.path.normpath(os.path.join(base, c["out"]))
    c["landmarks"] = os.path.normpath(os.path.join(base, c["landmarks"]))
    if "outline" in c:
        c["outline"] = os.path.normpath(os.path.join(base, c["outline"]))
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
WILD = C.get("wild")  # cover for unmapped ground away from buildings and streets ("farm", "scrub"), or none (all city)
WALLS = [tuple(c) for c in C.get("walls", [])]
DESERT = C.get("desert", [])  # [[lon, lat], ...]: where the country's own ground is desert (the Antelope Valley)
GROVES = C.get("groves")  # a rule for a valley of groves (see build_region.py make_cover), or none


def _has():
    """The squares the region keeps (its outline, as Los Angeles County's, and `outline_margin` squares round it), or None
    for every square. The others have no ground of their own (the far ground still shows them), roads or buildings."""
    if "outline" not in C or not os.path.exists(C["outline"]):
        return None
    import numpy as np
    from PIL import Image, ImageDraw
    F = 8  # 96 m a pixel
    img = Image.new("L", (NX * F, NZ * F), 0); d = ImageDraw.Draw(img)
    with open(C["outline"]) as f:
        rings = json.load(f)["rings"]
    for ring in rings:
        d.polygon([(((lon - LON0) * KX - X0) / 768.0 * F, (-(lat - LAT0) * KZ - Z0) / 768.0 * F) for lon, lat in ring], fill=1)
    a = np.asarray(img).reshape(NZ, F, NX, F).max(axis=(1, 3)) > 0
    m = int(C.get("outline_margin", 1))
    if m > 0:
        from scipy import ndimage
        a = ndimage.binary_dilation(a, iterations=m)
    return a


HAS = _has()


def kept(x, z):
    """Whether region metres x, z lie in a square the region keeps."""
    if HAS is None:
        return True
    i = int((x - X0) // 768.0); j = int((z - Z0) // 768.0)
    return 0 <= i < NX and 0 <= j < NZ and bool(HAS[j, i])
