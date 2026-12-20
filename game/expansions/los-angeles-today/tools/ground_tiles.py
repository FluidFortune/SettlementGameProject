"""The ground, cut by square (so a region can be as big as a county: the scene loads only the squares near you).

    ground.bin.gz    "GRD2"; gx, gz (int32: the 8 m grid's size); x0, z0, cell, square (float32); nx, nz (int32: squares);
                     cstep, cgx, cgz (int32: the coarse grid, every cstep-th point); then nx*nz bytes (1 where the square
                     has ground of its own); then the coarse grid's heights (int16, decimetres) and its cover (uint8).
    ground/g<k>.bin.gz  one per square (k = i + j*nx): its (per+1) by (per+1) points, the last row and column shared
                     with the next square: heights (int16, decimetres), then cover (uint8).

The far ground is drawn from the coarse grid (every 12th point, 96 m), the near ground from the squares' own files.
Used by build_region.py, and by itself to convert a region written whole:  python3 ground_tiles.py <data folder>
"""
import gzip, io, os, struct, sys
import numpy as np

CSTEP = 12


def put_gz(path, data):
    """Write gzip with no timestamp, and only if it changed (so a rebuild leaves unchanged files alone)."""
    buf = io.BytesIO()
    with gzip.GzipFile(fileobj=buf, mode="wb", mtime=0) as f:
        f.write(data)
    b = buf.getvalue()
    if os.path.exists(path):
        with open(path, "rb") as f:
            if f.read() == b:
                return False
    with open(path, "wb") as f:
        f.write(b)
    return True


def write(out, Gdm, cv, X0, Z0, CELL, SQ, NX, NZ, has=None):
    """Gdm: (GZ, GX) int16 decimetres; cv: (GZ, GX) uint8; has: (NZ, NX) bool, the squares with ground (default all)."""
    GZ, GX = Gdm.shape
    PER = int(round(SQ / CELL))
    if has is None:
        has = np.ones((NZ, NX), bool)
    ci = np.minimum(np.arange(0, GX + CSTEP - 1, CSTEP), GX - 1)
    cj = np.minimum(np.arange(0, GZ + CSTEP - 1, CSTEP), GZ - 1)
    ci = ci[:int(np.ceil((GX - 1) / CSTEP)) + 1]; cj = cj[:int(np.ceil((GZ - 1) / CSTEP)) + 1]
    ch = Gdm[np.ix_(cj, ci)].astype("<i2"); cc = cv[np.ix_(cj, ci)].astype(np.uint8)
    head = b"GRD2" + struct.pack("<iiffffiiiii", GX, GZ, X0, Z0, CELL, SQ, NX, NZ, CSTEP, len(ci), len(cj))
    put_gz(os.path.join(out, "ground.bin.gz"), head + has.astype(np.uint8).tobytes() + ch.tobytes() + cc.tobytes())
    folder = os.path.join(out, "ground"); os.makedirs(folder, exist_ok=True)
    changed = 0
    keep = set()
    for j in range(NZ):
        for i in range(NX):
            if not has[j, i]: continue
            rows = np.minimum(np.arange(j * PER, j * PER + PER + 1), GZ - 1)
            cols = np.minimum(np.arange(i * PER, i * PER + PER + 1), GX - 1)
            h = Gdm[np.ix_(rows, cols)].astype("<i2"); c = cv[np.ix_(rows, cols)].astype(np.uint8)
            name = "g%d.bin.gz" % (i + j * NX); keep.add(name)
            changed += put_gz(os.path.join(folder, name), h.tobytes() + c.tobytes())
    for name in os.listdir(folder):
        if name not in keep: os.remove(os.path.join(folder, name))
    return changed


if __name__ == "__main__":
    data = sys.argv[1]
    raw = gzip.open(os.path.join(data, "ground.bin.gz")).read()
    if raw[:4] == b"GRD2":
        print("already in squares"); sys.exit(0)
    GX, GZ, X0, Z0, CELL, SQ, NX, NZ = struct.unpack("<iiffffii", raw[:32])
    n = GX * GZ
    Gdm = np.frombuffer(raw[32:32 + n * 2], "<i2").reshape(GZ, GX)
    cv = np.frombuffer(raw[32 + n * 2:32 + n * 3], np.uint8).reshape(GZ, GX)
    print("ground", GX, "x", GZ, "->", NX * NZ, "squares;", write(data, Gdm, cv, X0, Z0, CELL, SQ, NX, NZ), "files written")
