"""The land beyond Portland's region, seen from it: the Cascades and their volcanoes (Mount Hood, Mount St. Helens,
Mount Adams, Mount Jefferson, Mount Rainier), the Coast Range, the Columbia's gorge. From the terrain tiles of the USGS
3DEP survey (Mapzen/AWS terrarium tiles): coarse (zoom 9) over the whole country round the region, fine (zoom 12, about
26 m) round each volcano. Writes data/far.bin.gz for portland.gd, which draws it behind the region.

    python3 build_far.py <folder with the tiles: 9_x_y.png, 12_x_y.png>

far.bin.gz: "FAR1", patch count (int32); per patch x0, z0, step (float32, metres in the region's frame), nx, nz (int32),
then nx*nz heights (int16, metres; -32768 where the patch has nothing: the region itself, or under a finer patch).
"""
import gzip, io, math, os, struct, sys, json
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REG = json.load(open(os.path.join(HERE, "region.json")))
LON0, LAT0 = REG["origin"]
KX = 111320.0 * math.cos(math.radians(LAT0)); KZ = 110574.0
RW, RE, RS, RN = REG["bbox"]
SRC = sys.argv[1]

VOLCANOES = [("Mount Hood", -121.6959, 45.3736), ("Mount St. Helens", -122.1944, 46.1912), ("Mount Adams", -121.4909, 46.2024),
             ("Mount Jefferson", -121.7995, 44.6743), ("Mount Rainier", -121.7603, 46.8523)]
FINE_HALF = 9000.0  # metres either side of each summit drawn fine
FINE_STEP = 120.0
COARSE = (-123.45, -121.15, 44.55, 46.98)
COARSE_STEP = 800.0


def tile_xy(lon, lat, z):
    n = 2 ** z
    return (lon + 180) / 360 * n, (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n


_cache = {}
def tile_img(z, x, y):
    k = (z, x, y)
    if k not in _cache:
        p = os.path.join(SRC, "%d_%d_%d.png" % k)
        if not os.path.exists(p):
            _cache[k] = None
        else:
            a = np.asarray(Image.open(p).convert("RGB"), np.float64)
            _cache[k] = a[:, :, 0] * 256 + a[:, :, 1] + a[:, :, 2] / 256 - 32768
    return _cache[k]


def height(lon, lat, z):
    fx, fy = tile_xy(lon, lat, z)
    px, py = fx * 256 - 0.5, fy * 256 - 0.5
    x0, y0 = int(math.floor(px)), int(math.floor(py))
    out = 0.0
    for dx, dy, w in ((0, 0, (1 - (px - x0)) * (1 - (py - y0))), (1, 0, (px - x0) * (1 - (py - y0))),
                      (0, 1, (1 - (px - x0)) * (py - y0)), (1, 1, (px - x0) * (py - y0))):
        gx, gy = x0 + dx, y0 + dy
        img = tile_img(z, gx // 256, gy // 256)
        if img is None: return None
        out += w * img[gy % 256, gx % 256]
    return out


def lonlat(x, z):
    return LON0 + x / KX, LAT0 - z / KZ


def patch(x0, z0, step, nx, nz, zoom, hole, sink=lambda x, z: False):
    h = np.full((nz, nx), -32768, np.int16)
    for j in range(nz):
        for i in range(nx):
            x, z = x0 + i * step, z0 + j * step
            if hole(x, z): continue
            lon, lat = lonlat(x, z)
            v = height(lon, lat, zoom)
            if v is not None: h[j, i] = int(round(max(-50.0, v - (120.0 if sink(x, z) else 0.0))))
    return h


def main():
    fine = []
    for name, lon, lat in VOLCANOES:
        cx, cz = (lon - LON0) * KX, -(lat - LAT0) * KZ
        n = int(2 * FINE_HALF / FINE_STEP) + 1
        fine.append((name, cx - FINE_HALF, cz - FINE_HALF, n))
    rx0, rz0 = (RW - LON0) * KX + 400, -(RN - LAT0) * KZ + 400
    rx1, rz1 = (RE - LON0) * KX - 400, -(RS - LAT0) * KZ - 400
    def in_region(x, z): return rx0 < x < rx1 and rz0 < z < rz1
    def under_fine(x, z):
        return any(f[1] + COARSE_STEP * 0.5 < x < f[1] + (f[3] - 1) * FINE_STEP - COARSE_STEP * 0.5 and
                   f[2] + COARSE_STEP * 0.5 < z < f[2] + (f[3] - 1) * FINE_STEP - COARSE_STEP * 0.5 for f in fine)
    cx0, cz0 = (COARSE[0] - LON0) * KX, -(COARSE[3] - LAT0) * KZ
    cnx = int(((COARSE[1] - LON0) * KX - cx0) / COARSE_STEP) + 1
    cnz = int((-(COARSE[2] - LAT0) * KZ - cz0) / COARSE_STEP) + 1
    patches = [(cx0, cz0, COARSE_STEP, cnx, cnz, patch(cx0, cz0, COARSE_STEP, cnx, cnz, 9, in_region, under_fine))]
    # (under each volcano's fine patch the coarse ground is sunk out of sight, rather than cut away, so they meet)
    print("coarse", cnx, "x", cnz)
    for name, x0, z0, n in fine:
        h = patch(x0, z0, FINE_STEP, n, n, 12, lambda x, z: False)
        print(name, n, "x", n, "highest", int(h.max()), "m")
        patches.append((x0, z0, FINE_STEP, n, n, h))
    buf = io.BytesIO()
    buf.write(b"FAR1"); buf.write(struct.pack("<i", len(patches)))
    for x0, z0, step, nx, nz, h in patches:
        buf.write(struct.pack("<fffii", x0, z0, step, nx, nz))
        buf.write(h.astype("<i2").tobytes())
    out = os.path.join(HERE, "..", "data", "far.bin.gz")
    with gzip.GzipFile(out, "wb", mtime=0) as f:
        f.write(buf.getvalue())
    print("written", os.path.getsize(out) // 1024, "KB")


main()
