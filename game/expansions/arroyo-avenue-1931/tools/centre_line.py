"""The middle line of a freeway from the map's two carriageways: for each point along the eastbound one, the point
half way to the nearest point of the westbound one. (Arroyo Avenue's line is under the San Bernardino Freeway: see
README.md.)"""
import math
import numpy as np


def chains(ways):
    """Joins ways end to end into lines (each way a list of [x, z]); returns the lines, longest first."""
    ways = [list(map(tuple, w)) for w in ways]
    by_start = {}
    for i, w in enumerate(ways): by_start.setdefault((round(w[0][0], 1), round(w[0][1], 1)), []).append(i)
    ends = {(round(w[-1][0], 1), round(w[-1][1], 1)) for w in ways}
    used = set(); out = []
    starts = [i for i, w in enumerate(ways) if (round(w[0][0], 1), round(w[0][1], 1)) not in ends] or list(range(len(ways)))
    for s in starts + list(range(len(ways))):
        if s in used: continue
        line = list(ways[s]); used.add(s)
        while True:
            nxt = [i for i in by_start.get((round(line[-1][0], 1), round(line[-1][1], 1)), []) if i not in used]
            if not nxt: break
            i = max(nxt, key=lambda i: len(ways[i])); used.add(i); line += ways[i][1:]
        out.append(line)
    return sorted(out, key=lambda l: -length(l))


def length(l): return sum(math.dist(a, b) for a, b in zip(l, l[1:]))


def resample(l, step):
    a = np.array(l, np.float64); d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(a, axis=0).T))])
    s = np.arange(0, d[-1], step)
    return np.stack([np.interp(s, d, a[:, 0]), np.interp(s, d, a[:, 1])], axis=1)


def middle(east, west, step=20.0, smooth=5):
    e = resample(east, step); w = resample(west, 5.0)
    out = []
    for p in e:
        d = np.hypot(w[:, 0] - p[0], w[:, 1] - p[1]); k = int(np.argmin(d))
        if d[k] < 120.0: out.append((p + w[k]) / 2)
    m = np.array(out)
    if smooth > 1 and len(m) > smooth:
        pad = smooth // 2
        mp = np.pad(m, ((pad, pad), (0, 0)), mode="edge")
        m = np.stack([np.convolve(mp[:, k], np.ones(smooth) / smooth, mode="valid") for k in (0, 1)], axis=1)
    return m
