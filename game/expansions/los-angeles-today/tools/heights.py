"""Joining the heights of ways that meet (19 Dec 2026, after the owner saw roads leap up onto bridges in the video).

The survey's ground has no bridges in it, so a bridge's deck is laid between its ends and raised where it must clear
what it crosses (build_region.clear_bridges) or stand at its real height (the harbour bridges, landmarks_region). The ways
that lead onto it were left on the ground, so where one met a bridge's end the road could jump several metres, up to
twenty-five, from one point to the next.

join(ways) makes every point where ways meet one height, the highest of them, and carries the difference back along each
way at no more than `grade` (an approach ramp; on the ground it's an embankment, graded in by the caller), from way to way
across junctions, until it has run out. Nothing is lowered. Each way's own profile is kept under the ramp: on a hill the
approach still follows the hill, plus what's left of the lift.
"""
import heapq
import numpy as np


def join(ways, grade=0.06, skip=("steps",)):
    """ways: list of dicts with "p" (N x 2 positions), "y" (N heights) and "k" (kind). Changes "y" in place.
    Returns the indices of the ways whose heights changed and the largest step left between ways that meet."""
    use = [i for i, w in enumerate(ways) if w.get("k") not in skip and len(w["p"]) >= 2]
    sizes = np.array([len(ways[i]["p"]) for i in use])
    off = np.concatenate([[0], np.cumsum(sizes)])
    n = int(off[-1])
    P = np.concatenate([np.asarray(ways[i]["p"], np.float64) for i in use])
    F = np.concatenate([np.asarray(ways[i]["y"], np.float64) for i in use])
    way_of = np.repeat(np.arange(len(use)), sizes)
    # Step lengths to the next point of the same way (0 at a way's last point).
    step = np.zeros(n)
    d = np.hypot(*(P[1:] - P[:-1]).T)
    same = way_of[1:] == way_of[:-1]
    step[:-1] = np.where(same, d, 0.0)
    # Points at the same place (to half a metre, as the game joins road ends) are the same point: groups as runs of
    # `order` (gs[g]..ge[g]).
    key = np.round(P[:, 0] * 2).astype(np.int64) * 4_000_000 + np.round(P[:, 1] * 2).astype(np.int64)
    order = np.argsort(key, kind="stable")
    ks = key[order]
    starts = np.nonzero(np.concatenate([[True], ks[1:] != ks[:-1]]))[0]
    ends = np.concatenate([starts[1:], [n]])
    wo = way_of[order]
    lo = np.minimum.reduceat(wo, starts)
    hi = np.maximum.reduceat(wo, starts)
    keep = (ends - starts > 1) & (lo != hi)  # two or more ways meet there
    gs, ge = starts[keep], ends[keep]
    group = np.full(n, -1, np.int64)
    for g, (s0, s1) in enumerate(zip(gs, ge)):
        group[order[s0:s1]] = g
    # The lift each point needs, as a reach outward from the places where ways meet at different heights: from each
    # such place, what the lower ways lack, less `grade` for every metre along them and on across junctions. Done
    # as a search from the biggest lift down, so each point is settled the first time it's reached; then the places
    # where ways meet are made one height again and it's repeated, until nothing meets more than 5 cm apart.
    e = np.zeros(n)
    for _round in range(6):
        Yo = (F + e)[order]
        top = np.maximum.reduceat(Yo, starts)[keep]
        want = np.zeros(n)
        for g, (s0, s1) in enumerate(zip(gs, ge)):
            idx = order[s0:s1]
            want[idx] = np.maximum(want[idx], top[g] - F[idx])
        seed = np.nonzero(want > e + 0.05)[0]
        if not len(seed):
            break
        best = e.copy()
        best[seed] = want[seed]
        heap = [(-best[m], int(m)) for m in seed]
        heapq.heapify(heap)
        done = np.zeros(n, bool)
        while heap:
            neg, m = heapq.heappop(heap)
            if done[m]:
                continue
            done[m] = True
            v = -neg
            nxt = []
            if m + 1 < n and way_of[m + 1] == way_of[m]:
                nxt.append((m + 1, v - grade * step[m]))
            if m > 0 and way_of[m - 1] == way_of[m]:
                nxt.append((m - 1, v - grade * step[m - 1]))
            g = group[m]
            if g >= 0:
                # One height across a junction. A way there that sits higher keeps its own height (it's never pushed
                # up here, which keeps this search simple); one that sits lower is caught by the next round.
                for o in order[gs[g]:ge[g]]:
                    nxt.append((int(o), v + min(0.0, F[m] - F[o])))
            for o, nv in nxt:
                if nv > best[o] + 1e-3 and not done[o]:
                    best[o] = nv
                    heapq.heappush(heap, (-nv, o))
        e = np.maximum(e, best)
    Y = F + e
    changed = []
    for j, i in enumerate(use):
        a, b = off[j], off[j + 1]
        if (e[a:b] > 0.02).any():
            ways[i]["y"] = Y[a:b].astype(np.float32)
            changed.append(i)
    Yo = Y[order]
    worst = float((np.maximum.reduceat(Yo, starts) - np.minimum.reduceat(Yo, starts))[keep].max()) if keep.any() else 0.0
    return changed, worst


def ease(ways, grade=0.06, kinds=None):
    """A bridge's deck raised for part of its length (to clear what it crosses, or to a harbour bridge's real height
    along its line) can step up where the raising starts; a freeway on the survey's ground can dip where the survey
    has a hole (a culvert, a channel). Each point of such a way is made at least as high as the points either side of
    it, less `grade` for the distance between: a ramp instead of a step. Only raises. Bridges, and ways of `kinds`.
    Returns the indices of the ways changed."""
    n = []
    for i, w in enumerate(ways):
        if w.get("k") in ("footway", "path", "track", "steps") or len(w["p"]) < 2 or w.get("t"):
            continue
        if not (w.get("b") or (kinds and w.get("k") in kinds)):
            continue
        p = np.asarray(w["p"], np.float64)
        y = np.asarray(w["y"], np.float64).copy()
        d = np.hypot(*(p[1:] - p[:-1]).T)
        y0 = y.copy()
        for i in range(1, len(y)):
            y[i] = max(y[i], y[i - 1] - grade * d[i - 1])
        for i in range(len(y) - 2, -1, -1):
            y[i] = max(y[i], y[i + 1] - grade * d[i])
        if (y - y0).max() > 0.02:
            w["y"] = y.astype(np.float32)
            n.append(i)
    return n


def report(ways, skip=("steps",), drive=None):
    """How many places ways meet at different heights (over 0.8 m), and the biggest step."""
    use = [w for w in ways if w.get("k") not in skip and (not drive or w.get("k") in drive) and len(w["p"]) >= 2]
    P = np.concatenate([np.asarray(w["p"], np.float64) for w in use])
    Y = np.concatenate([np.asarray(w["y"], np.float64) for w in use])
    key = np.round(P[:, 0] * 2).astype(np.int64) * 4_000_000 + np.round(P[:, 1] * 2).astype(np.int64)
    order = np.argsort(key, kind="stable")
    ks = key[order]
    starts = np.nonzero(np.concatenate([[True], ks[1:] != ks[:-1]]))[0]
    Yo = Y[order]
    gap = np.maximum.reduceat(Yo, starts) - np.minimum.reduceat(Yo, starts)
    return int((gap > 0.8).sum()), float(gap.max())
