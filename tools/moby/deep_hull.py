#!/usr/bin/env python3
"""Sculpts the Pequod's bottom as a diver on level 53 sees it, from her keel up to the waterline, and
the pile that carries a camera down there. Writes game/props/moby/deep_hull.glb.

  tools/moby/deep_hull.py

At the waterline she is exactly as wide as the ship on level 55 (tools/assets/moby_ship_meshes.py). Most
of her is higher than the room's ceiling: deep_through.gdshaderinc draws that part as if there were
none. It prints her width at a few heights below the ceiling for BOTTOM in deep_hull.gd, which makes her solid.
Plan coordinates are the floor's: +x east, +z south, the sand at y = 0.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "assets")]
import moby_ship_meshes as ship
from deep_shapes import *

ROOT = HERE.parents[1]
MID, WATER, BOTTOM, KEEL = 9.4, 9.2, 4.86, 4.60 # The line of the keel on the plan, and heights
DARK_WOOD, IRON, WEED, SHELL = "#7d705a", "#6a5238", "#4a5a34", "#a59b86"
AROUND = 22 # Rows from the keel to the water


def half(x, v):
    """Her starboard side at the ship's stations x, and at v from 0 at the keel to 1 at the water."""
    top = ship.side(x, 1, ship.tilt(ship.SEA), ship.SEA)
    fore, aft = np.clip((x - 6.5) / (ship.BOW - 6.5), 0, 1), np.clip((-7.5 - x) / (-7.5 - ship.STERN), 0, 1)
    full = 3.3 - 1.7 * fore ** 1.3 - 1.9 * aft ** 1.2 # Boxy amidships, and like a V at her ends
    a = v * np.pi / 2
    out, up = np.sin(a) ** (2 / full), 1 - np.cos(a) ** (2 / full)
    y = BOTTOM + (WATER - BOTTOM) * up + 0.10 * (fore ** 3 + aft ** 3) * (1 - v)
    deep = 1 - (y - BOTTOM) / (WATER - BOTTOM)
    z = top[:, 2] * out
    z = z * (1 - 0.72 * fore ** 2 * deep ** 0.8) * (1 - aft ** 1.5 * np.clip(deep / 0.42, 0, 1) ** 0.75 * 0.955)
    px = top[:, 0] - 1.9 * fore ** 3 * deep ** 1.7 - 0.12 * aft ** 4 * deep
    return px, y, np.maximum(z, 0.07)


def stations():
    return np.unique(np.concatenate([ship.stations(), np.linspace(ship.SQUARE, ship.TURN, 40)]).round(3))


def rows():
    x = stations()
    vs = np.linspace(0, 1, AROUND + 1) ** 1.25
    return x, np.array([np.stack(half(x, v), -1) for v in vs]) # [row, station, 3]


def hull(p):
    girth = np.concatenate([np.zeros((1, p.shape[1])), np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=2), 0)])
    parts, laid = [], []
    for s in (-1, 1):
        q = p.copy()
        q[..., 2] = MID + s * q[..., 2]
        one = sheet(q, "#ffffff")
        if (one.n[:, 2] * s).mean() < 0:
            one.n, one.f = -one.n, one.f[:, ::-1]
        parts.append(one)
        laid.append(np.stack([q[..., 0], girth * s + (0.18 if s > 0 else 0)], -1).reshape(-1, 2))
    # The counter: from side to side across her stern, where the run comes in to the sternpost.
    end = p[:, 0]
    across = np.linspace(-1, 1, 9)
    q = np.array([[(e[0] - 0.10 * (1 - k * k), e[1], MID + e[2] * k) for k in across] for e in end])
    one = sheet(q, "#ffffff")
    if one.n[:, 0].mean() > 0:
        one.n, one.f = -one.n, one.f[:, ::-1]
    parts.append(one)
    laid.append(np.stack([q[..., 2], q[..., 1]], -1).reshape(-1, 2))
    made = join(parts)
    made.uv = np.concatenate(laid)
    # Darker where she turns under, and along the garboards
    made.c[:, :3] = (0.72 + 0.28 * np.clip((made.p[:, 1] - BOTTOM) / 1.2, 0, 1))[:, None]
    return made


def crusted(s, seed, tint="#7f8b78", amount=0.35, scale=2.0):
    x, y, z = s.p.T
    k = np.clip(rough(x * scale, y * scale, z * scale, seed) * 2.2 - 1 + amount * 1.6, 0, 1)[:, None] * 0.75
    s.c[:, :3] = s.c[:, :3] * (1 - k) + linear(tint)[:3] * k
    return s.shade(lambda p, n: 0.8 + 0.3 * noise(x * 9, y * 9, z * 9, seed + 5) + 0.15 * n[:, 1])


def long_beam(a, b, w, h, up=(0, 1, 0), pieces=1):
    """A timber in lengths, so that its color can change along it."""
    a, b = np.array(a, float), np.array(b, float)
    cuts = [a + (b - a) * t for t in np.linspace(0, 1, pieces + 1)]
    return join([beam(c, d, w, h, DARK_WOOD, 0.004, up) for c, d in zip(cuts, cuts[1:])])


def timbers(p):
    """Keel, stem, sternpost and rudder."""
    stem, post = p[:, -1], p[:, 0]
    parts = [long_beam((post[0][0] - 0.25, (KEEL + BOTTOM) / 2 + 0.03, MID), (stem[0][0] - 0.1, (KEEL + BOTTOM) / 2 + 0.03, MID), 0.32, BOTTOM - KEEL + 0.06, pieces=26)]
    path = np.concatenate([[[stem[0][0] - 0.9, KEEL + 0.15, MID]], np.stack([stem[:, 0] + 0.05, stem[:, 1] - 0.02, np.full(len(stem), MID)], -1)])
    path[1] = [stem[0][0] - 0.25, KEEL + 0.2, MID]
    # The forefoot and stem follow her bow all the way up.
    way = np.gradient(path, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    out = np.stack([way[:, 1], -way[:, 0], 0 * way[:, 0]], -1)
    ring = np.array([[path[i] + out[i] * o + np.array([0, 0, w]) for o, w in ((-0.25, -0.15), (0.13, -0.13), (0.13, 0.13), (-0.25, 0.15), (-0.25, -0.15))] for i in range(len(path))])
    wrap = [flat(ring[:, k:k + 2].reshape(-1, 3), DARK_WOOD, [q for i in range(len(path) - 1) for q in ([2 * i, 2 * i + 1, 2 * i + 2], [2 * i + 1, 2 * i + 3, 2 * i + 2])]) for k in range(3)]
    middle = path.mean(0) - np.array([2.0, 0, 0])
    for one, want in zip(wrap, ((0, 0, -1), (1, -0.6, 0), (0, 0, 1))):
        if (one.n @ np.array(want, float)).mean() < 0:
            one.n, one.f = -one.n, one.f[:, ::-1]
    parts += wrap
    x = post[0][0] - 0.12
    parts.append(long_beam((x, KEEL, MID), (x - 0.02, WATER + 0.25, MID), 0.26, 0.34, (1, 0, 0), 9))
    # The rudder, broad below, of four planks bolted together
    blade = lambda y: np.interp(y, [KEEL + 0.05, KEEL + 0.5, 6.4, 7.6, WATER + 0.3], [1.12, 1.22, 1.02, 0.66, 0.52])
    ys = np.linspace(KEEL + 0.06, WATER + 0.25, 12)
    hinge = x - 0.23
    for k in range(4):
        for low, high in zip(ys, ys[1:]):
            a, b = [hinge - blade(y) * k / 4 for y in (low, high)], [hinge - blade(y) * (k + 1) / 4 + 0.012 for y in (low, high)]
            w = 0.10 - 0.012 * k
            q = np.array([[a[0], low, -w], [b[0], low, -w], [b[1], high, -w], [a[1], high, -w], [a[0], low, w], [b[0], low, w], [b[1], high, w], [a[1], high, w]]) + [0, 0, MID]
            parts.append(outward(flat(q, DARK_WOOD, [[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7], [0, 1, 5], [0, 5, 4], [1, 2, 6], [1, 6, 5], [2, 3, 7], [2, 7, 6], [3, 0, 4], [3, 4, 7]])))
    made = crusted(join(parts), 22)
    straps = [] # The pintles' straps, on the rudder and forward onto her
    for y in (5.05, 6.1, 7.15, 8.2):
        straps += [box(blade(y) * 0.8, 0.075, 0.235, IRON).move(hinge - blade(y) * 0.4, y, MID), box(0.7, 0.075, 0.30, IRON).move(x + 0.22, y - 0.1, MID),
            sweep([[hinge + 0.03, y - 0.09, MID], [hinge + 0.03, y + 0.14, MID]], 0.05, IRON, 8)]
    return made + crusted(join(straps), 26, "#7a5a44", 0.2)


def weed(p):
    """What grows on her: strands that sway (their looseness is in alpha), thick along the keel and the turn of
    her bilge, and clusters of goose barnacles."""
    rows_, count = p.shape[:2]
    parts = []

    def spot(low, high):
        i, j, s = rng.integers(low, high), rng.integers(2, count - 2), rng.choice((-1, 1))
        t = rng.uniform(0, 1)
        a = p[i, j] * (1 - t) + p[i, j + 1] * t
        return np.array([a[0], a[1], MID + s * a[2]]), s

    for i in range(230):
        at, s = spot(0, 9) if i % 3 else spot(7, 17)
        if i % 5 == 0:
            at = np.array([rng.uniform(-15.4, 11.4), KEEL + 0.02, MID + rng.uniform(-0.13, 0.13)])
        room = at[1] - 4.12 # Nothing hangs lower than a diver's lifted hand can take.
        long = min(rng.uniform(0.18, 0.75), max(room, 0.2))
        steps = 4
        lean = rng.uniform(-0.25, 0.25, 2)
        path = [[at[0] + lean[0] * long * t * t, at[1] + 0.03 - long * t, at[2] + lean[1] * long * t * t + s * 0.03 * t] for t in np.linspace(0, 1, steps + 1)]
        wide = rng.uniform(0.012, 0.03)
        one = sweep(path, [wide * 0.5, wide, wide * 0.9, wide * 0.6, 0.002], WEED if i % 4 else "#5a4a2c", 4, 0.3, close=False)
        parts.append(one.alpha(lambda q: np.clip((at[1] - q[:, 1]) / 0.75, 0, 1) ** 1.3))
    for i in range(46):
        at, s = spot(0, 14)
        for k in range(rng.integers(5, 10)):
            off = rng.normal(0, 0.05, 3) * (1, 0.2, 1)
            long = rng.uniform(0.05, 0.12)
            a = at + off
            way = np.array([rng.uniform(-0.3, 0.3), -1, rng.uniform(-0.3, 0.3)])
            parts.append(sweep([a + way * long * t for t in (-0.1, 0.55, 0.8, 1)], [0.008, 0.009, 0.019, 0.004], SHELL, 5, close=False).alpha(0.0))
    made = join(parts)
    return made.shade(lambda q, n: 0.7 + 0.6 * _pick(np.floor(q[:, 0] * 9) + np.floor(q[:, 2] * 9) * 31))


def _pick(n):
    q = np.sin(n * 12.9898) * 43758.5453
    return q - np.floor(q)


def sword():
    """A swordfish's sword, a meter long, blunt at the broken end, which is at the origin. It points up +y."""
    y = np.linspace(0, 1, 11)
    wide = np.interp(y, [0, 0.1, 0.8, 1], [0.040, 0.036, 0.018, 0.003])
    s = sweep(np.stack([0.012 * np.sin(y * 2.2), y * 0.95, 0 * y], -1), wide, "#b0a487", 10, 0.42)
    s.shade(lambda p, n: (0.75 + 0.35 * noise(p[:, 0] * 60, p[:, 1] * 14, p[:, 2] * 60, 4)) * np.where(p[:, 1] < 0.02, 0.6, 1))
    return s


def pile():
    """An oak pile from an old wharf, driven into the sand, with iron bands and a plank bracket. A camera hangs from
    it, 3 m up on the +z side."""
    def f(x, y, z):
        a = np.arctan2(x, z)
        r = 0.17 - 0.012 * y + 0.014 * np.sin(a * 7 + y * 0.6) * (0.6 + 0.4 * np.sin(y * 2.1)) + 0.02 * rough(x * 5, y * 2.0, z * 5, 7)
        r = r - 0.05 * np.clip(rough(a * 1.2, y * 1.7, 0 * x, 12) * 2 - 0.5, 0, 1) # Eaten away here and there
        top = 3.42 + 0.10 * noise(x * 14, 0 * x, z * 14, 3) + 0.35 * x
        return np.maximum((np.hypot(x, z) - r) * 0.8, np.maximum(y - top, -0.2 - y))
    s = thin(net(f, [-0.27, -0.25, -0.27], [0.27, 3.7, 0.27], 0.04, "#5a4c3a"), 0.34)
    s = crusted(s, 31, "#7f8b78", 0.4, 3)
    bands = []
    for y in (0.9, 2.62):
        a = np.linspace(0, 2 * np.pi, 19)
        bands.append(sweep(np.stack([(0.178 - 0.014 * y) * np.sin(a), y + 0 * a, (0.178 - 0.014 * y) * np.cos(a)], -1), 0.022, IRON, 6, 0.5, close=False))
    bracket = [box(0.16, 0.30, 0.05, IRON).move(0, 2.86, 0.165), box(0.13, 0.035, 0.13, IRON).move(0, 3.045, 0.215)]
    more = []
    for i in range(16): # Mussels and weed about its foot and its head
        a, y = rng.uniform(0, 2 * np.pi), rng.choice((rng.uniform(0.05, 0.8), rng.uniform(1.4, 2.5)))
        at = np.array([0.17 * np.sin(a), y, 0.17 * np.cos(a)])
        more.append(sweep([at, at * (1.25, 1, 1.25) + (0, -0.05, 0), at * (1.4, 1, 1.4) + (0, -0.2 - rng.uniform(0, 0.2), 0)], [0.012, 0.02, 0.004], WEED, 4, 0.4, close=False))
    return s + crusted(join(bands + bracket), 33, "#7a5a44", 0.25) + join(more)


if __name__ == "__main__":
    x, p = rows()
    made = {"hull": hull(p), "timbers": timbers(p), "weed": weed(p), "sword": sword(), "pile": pile()}
    target = ROOT / "game/props/moby/deep_hull.glb"
    save(target, made)
    for name, s in made.items():
        print(f"{name:12} {len(s.f):6} triangles, from {s.p.min(0).round(2)} to {s.p.max(0).round(2)}")
    print(target.stat().st_size // 1024, "KB. Her half width at", HEIGHTS := (4.95, 5.15, 5.4, 5.62), "above the sand:")
    at = [0, 3, 8, 14, 20, 28, 40, 46, 52, 56, 60, 64, len(x) - 3, len(x) - 1]
    for i in np.unique(np.interp(np.linspace(0, 1, 15), np.linspace(0, 1, len(x)), np.arange(len(x))).round().astype(int)):
        q = p[:, i]
        print("\t[%.2f, %s]," % (np.interp(5.3, q[:, 1], q[:, 0]), ", ".join("%.2f" % np.interp(h, q[:, 1], q[:, 2]) for h in HEIGHTS)))
