#!/usr/bin/env python3
"""B17, Malebolge: ditches round a well, each lower than the last, and the bridges over them. See docs/divine_comedy.md.

  land/b17.py            The land, and where everybody stands (data/finale/b17.json)
  land/b17.py --people   Only where they stand

The well is in the middle. Angles are degrees round it from the south, where the player comes in,
positive to the east. The first crag goes straight in from the south as far as the sixth ditch, where
its bridge is broken. The next crag is at 72 degrees, and there the way goes on.
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *
from rock import _hash, _march as march

KEYS = [Key((-26, 72, -58), 230, 0.10), Key((30, 6, 30), 46, 0.10)]
CLIFF = 103.0
# Each ditch: its name, the inner and outer rim, how high its floor is, its light, how strong, and how high that reaches.
DITCHES = [("whips", 87.5, 97.0, -6.0, "#d08a48", 2.3, 3.6), ("filth", 77.5, 84.0, -8.2, "#8f8a4e", 1.3, 2.6), ("holes", 66.0, 74.0, -10.8, "#f08a3c", 2.3, 3.4), ("turned", 55.5, 62.5, -13.8, "#8fa3b4", 2.3, 3.8),
           ("pitch", 41.0, 52.0, -17.2, "#a4502a", 1.2, 3.4), ("cloaks", 29.5, 37.0, -18.5, "#e2a850", 0.9, 3.2), ("snakes", 21.5, 27.0, -25.0, "#7e8a80", 1.0, 3.0), ("flames", 13.5, 19.5, -28.0, "#ff8a34", 4.0, 6.0)]
BANKS = [(97.0, 104.0, 0.0), (84.0, 87.5, -2.4), (74.0, 77.5, -4.8), (62.5, 66.0, -7.8), (52.0, 55.5, -10.8), (37.0, 41.0, -13.6), (27.0, 29.5, -17.7), (19.5, 21.5, -20.6), (10.0, 13.5, -23.2)]
WELL = 10.0
SPOKES = 5
SECOND = 72.0 # Degrees: the crag that is whole to the end.
ROAD = 32.0 # How far out the monks go. These are also in b17_cloak.gd.
ROAD_Y = -18.5
LEDGE = -21.0, 14.0 # Where the player comes in: degrees and height.
GATE_ON = 8.3
CLOAK = (16.5, 35.0) # Degrees and how far out.
THROAT = 22.0
FALLEN = ((-9.0, 5.0), (84.0, 4.5)) # Bridges that lie across the road. The monks go through under them.


def on(degrees, out):
    a = np.radians(degrees)
    return np.sin(a) * out, np.cos(a) * out


def smooth(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


# The section through the pit, out from the middle. It is turned round the well.

def _section():
    from scipy.ndimage import distance_transform_edt
    step = 0.1
    r, y = np.arange(0, 126, step), np.arange(-64, 66, step)
    line = [(0, -63), (WELL - 1.2, -63), (WELL - 0.9, -40), (WELL - 0.2, -26), (WELL, BANKS[-1][2])]
    for (name, inner, outer, floor, *_), bank in zip(reversed(DITCHES), reversed(BANKS[:-1])):
        low = next(b for b in BANKS if abs(b[1] - inner) < 0.01)
        high, wide = low[2] - floor, outer - inner
        lean = min(0.13 * wide, 1.1)
        line += [(inner, low[2]), (inner + lean * 0.55, floor + high * 0.45), (inner + lean * 0.8, floor + high * 0.38), (inner + lean, floor), (outer - lean * 1.15, floor),
                 (outer - lean * 0.7, floor + (bank[2] - floor) * 0.42), (outer - lean * 0.45, floor + (bank[2] - floor) * 0.5), (outer, bank[2])]
    line += [(CLIFF, 0.0), (CLIFF + 0.8, 9.0), (CLIFF + 2.4, 21.0), (CLIFF + 3.2, 23.0), (CLIFF + 6.0, 40.0), (CLIFF + 12.0, 65.0), (140, 65.0)]
    rs, ys = np.array(line, float).T
    high = np.interp(r, np.maximum.accumulate(rs + np.arange(len(rs)) * 1e-6), ys)
    solid = y[None, :] < high[:, None]
    return r, y, step, (distance_transform_edt(~solid) - distance_transform_edt(solid)).astype(np.float32) * step


_R, _Y, _STEP, _FIELD = _section()


def section(r, y):
    from scipy.ndimage import map_coordinates
    return map_coordinates(_FIELD, [np.clip(r / _STEP, 0, len(_R) - 1), np.clip((y - _Y[0]) / _STEP, 0, len(_Y) - 1)], order=1)


def bank(r):
    """How high the way is, straight in along a crag, without the arches."""
    points = []
    for inner, outer, y in reversed(BANKS):
        points += [(inner + 0.4, y), (outer - 0.4, y)]
    rs, ys = np.array(points).T
    return np.interp(r, rs, ys)


def ribbon(p, path, half):
    """A way along a path: how far to the side, how high it is there, and how far along from 0 to 1."""
    path = np.array(path, float)
    flat, best = p[:, [0, 2]], np.full(len(p), 1e9)
    high, along = np.zeros(len(p)), np.zeros(len(p))
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path[:, [0, 2]], axis=0), axis=1))])
    for i, (a, b) in enumerate(zip(path[:-1], path[1:])):
        ab = (b - a)[[0, 2]]
        t = np.clip((flat - a[[0, 2]]) @ ab / (ab @ ab), 0, 1)
        far = np.linalg.norm(flat - a[[0, 2]] - t[:, None] * ab, axis=1)
        near = far < best
        best = np.where(near, far, best)
        high = np.where(near, a[1] + (b[1] - a[1]) * t, high)
        along = np.where(near, (long[i] + t * (long[i + 1] - long[i])) / long[-1], along)
    return best - half, high, along


def bent(points, steps=8):
    """A path through points given as (degrees, out, y)."""
    points = np.array(points, float)
    t = np.linspace(0, len(points) - 1, (len(points) - 1) * steps + 1)
    d, r, y = (np.interp(t, np.arange(len(points)), c) for c in points.T)
    x, z = on(d, r)
    return np.column_stack([x, y, z])


RAMP = bent([(-18.6, 100.9, 14.0), (-17.2, 101.0, 13.2), (-3.0, 101.0, 0.7), (-1.4, 100.6, 0.0)], 10)
SLIDE = bent([(0.6, 38.6, -13.6), (4.0, 36.9, -14.7), (9.0, 35.2, -16.6), (14.0, 33.6, -18.45)], 8)
RUIN = bent([(64.0, 32.2, -18.5), (67.0, 31.0, -17.9), (70.6, 29.6, -16.85), (72.0, 29.25, -16.85)], 8)

_dice = np.random.default_rng(17)


def _heap(count, degrees, out, up, size, keep=None):
    """Broken blocks: where, how large and how they lie."""
    made = []
    while len(made) < count:
        d, r = _dice.uniform(*degrees), _dice.uniform(*out)
        if keep is not None and not keep(d, r):
            continue
        x, z = on(d, r)
        half = _dice.uniform(size[0], size[1]) * np.array([1.0, _dice.uniform(0.45, 0.8), _dice.uniform(0.6, 1.0)])
        a, b, c = _dice.uniform(-0.55, 0.55), _dice.uniform(0, 6.3), _dice.uniform(-0.55, 0.55)
        rx = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
        ry = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
        rz = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
        made.append((np.array([x, up(d, r) + half[1] * _dice.uniform(0.1, 0.7), z]), half, ry @ rx @ rz))
    return made


def _off_slide(d, r):
    x, z = on(d, r)
    return ribbon(np.array([[x, 0, z]]), SLIDE, 1.5)[0][0] > 0.35 and np.hypot(*(np.array(on(*CLOAK)) - (x, z))) > 2.0


def _off_ruin(d, r):
    x, z = on(d, r)
    return ribbon(np.array([[x, 0, z]]), RUIN, 1.4)[0][0] > 0.35


# The fallen bridge of the first crag, beside the slide, and the narrow place after it.
BLOCKS = _heap(16, (-3.5, 9.5), (34.3, 37.3), lambda d, r: ROAD_Y + 0.4 + (r - 34) * 1.0 + 1.2 * (d < 5), (0.5, 1.25), _off_slide)
BLOCKS += _heap(7, (THROAT - 2.2, THROAT + 2.2), (34.7, 36.8), lambda d, r: ROAD_Y + (r - 34) * 0.75, (0.7, 1.15))
BLOCKS += _heap(3, (THROAT - 1.5, THROAT + 1.5), (29.2, 29.7), lambda d, r: ROAD_Y + 0.2, (0.45, 0.6))
BLOCKS += _heap(18, (63.5, 82.0), (27.6, 31.8), lambda d, r: ROAD_Y + 0.2 + 1.7 * smooth(32 - r, 0, 4) * smooth(d, 63, 70), (0.4, 1.0), lambda d, r: _off_ruin(d, r) and not (62 < d < 80 and r > 30.6))
BLOCKS += _heap(9, (68, 80), (35.2, 37), lambda d, r: ROAD_Y + (r - 35) * 1.1, (0.6, 1.2))
for _k in range(2, SPOKES): # The same ditch has no whole bridge anywhere.
    BLOCKS += _heap(9, (72 * _k - 6, 72 * _k + 6), (34.2, 37), lambda d, r: ROAD_Y + (r - 34) * 0.9, (0.7, 1.4))

HOLES = [] # Round, all of one size. Filled in by people().


def _blocks(p, d):
    low, high = p.min(0) - 2.4, p.max(0) + 2.4
    for i, (at, half, turned) in enumerate(BLOCKS):
        if (at < low).any() or (at > high).any():
            continue
        near = np.flatnonzero(np.abs(p - at).max(1) < 2.6)
        if not len(near):
            continue
        q = (p[near] - at) @ turned
        e = np.abs(q) - half + 0.12
        far = np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0) - 0.12
        d[near] = np.minimum(d[near], far + 0.13 * noise(q, 0.8, 50 + i, 3))
    return d


def _holes(p, d):
    for x, y, z in HOLES:
        near = np.flatnonzero((np.abs(p[:, 0] - x) < 1.6) & (np.abs(p[:, 2] - z) < 1.6) & (np.abs(p[:, 1] - y) < 1.8))
        if not len(near):
            continue
        q = p[near]
        r = np.hypot(q[:, 0] - x, q[:, 2] - z)
        lip = np.maximum(np.abs(r - 0.66) - 0.13, np.abs(q[:, 1] - y - 0.03) - 0.09)
        d[near] = np.maximum(np.minimum(d[near], lip), -np.maximum(r - 0.55, y - 1.2 - q[:, 1]))
    return d


def place(p):
    x, y, z = p.T
    r, turn = np.hypot(x, z), np.degrees(np.arctan2(x, z))
    # How far to the side of the nearest crag, in meters.
    step = 360.0 / SPOKES
    spoke = np.round(turn / step)
    off = np.radians(turn - spoke * step)
    side, out = np.sin(off) * r, np.cos(off) * r
    number = spoke.astype(int) % SPOKES
    away = smooth(np.abs(side), 3.0, 9.0)
    way_in = 1 - smooth(np.abs(turn + 11.5), 12.5, 15.5) # The ledge and the ramp need an even cliff.
    ring_ = np.column_stack([x, y * 0.3, z])
    wander = noise(ring_, 13.0, 3, 2) * 1.0 + noise(ring_, 5.0, 4, 2) * 0.5
    d = section(r + wander * away * smooth(r, 12, 30) * np.where(r > 98.5, 1 - way_in, 1), y)
    if r.max() > 99: # Buttresses and clefts in the cliff, wider than a house.
        ribs = (0.5 - np.abs(noise(p * [1, 0.16, 1], 11.0, 8, 3))) * 7.0 + noise(p * [1, 0.3, 1], 5.0, 9, 2) * 1.6
        d = d - (ribs - 1.2) * smooth(r, 100, 104) * smooth(y, 1.0, 7.0) * (1 - 0.85 * way_in)
    # Crags that stand up from the banks.
    if y.max() > -24:
        spire = noise(ring_ * [1, 0, 1], 4.2, 12, 2)
        for inner, outer, high in BANKS[1:-2]:
            mid = (inner + outer) / 2 + 0.6 * noise(ring_, 6.0, 13, 1)
            tall = 2.9 * smooth(spire, 0.12, 0.62) * smooth(np.abs(side), 5.0, 11.0)
            d = np.minimum(d, np.where(tall > 0.05, np.maximum(np.abs(r - mid) + (y - high) * 0.55 - tall * 0.55, high - 0.5 - y) * 0.85, 9.0))
    near = np.abs(d) < 4.0
    # Broken rock on the walls. The banks and floors are worn.
    if near.any():
        q, e = p[near], d[near]
        level_ = np.zeros(len(q))
        for inner, outer, high in BANKS:
            rim = np.where(np.abs(side[near]) < 4.5, 1.0, smooth(np.minimum(r[near] - inner, outer - r[near]), 0.2, 0.9))
            level_ = np.maximum(level_, smooth(0.9 - np.abs(q[:, 1] - high), 0, 0.5) * rim * ((r[near] > inner - 0.6) & (r[near] < outer + 0.6) & (r[near] < CLIFF - 0.5)))
        for _, inner, outer, floor, *_ in DITCHES:
            level_ = np.maximum(level_, smooth(0.8 - np.abs(q[:, 1] - floor), 0, 0.5) * ((r[near] > inner) & (r[near] < outer)))
        lump = noise(q * [1, 0.45, 1], 3.6, 5, 4) * 0.4 + (0.5 - np.abs(noise(q * [1, 0.4, 1], 2.6, 6, 4))) * 0.9
        beds = (q[:, 1] + noise(q, 7.0, 7, 2) * 1.1) / 1.25
        lump += (np.abs(beds - np.floor(beds) - 0.5) * 2 - 0.5) * 0.42
        # Joints: it breaks in blocks, some of which have fallen out.
        turned = np.column_stack([np.degrees(np.arctan2(q[:, 0], q[:, 2])) * np.maximum(r[near], 1) * 0.01745, q[:, 1], r[near]]) + np.column_stack([noise(q, 2.7, 14 + i, 2) for i in range(3)]) * 0.55
        lump += (_hash(np.floor(turned / [2.1, 1.05, 1.9]).astype(np.int64), 15) - 0.5) * 0.55 + (_hash(np.floor(turned / [0.95, 0.5, 0.9]).astype(np.int64), 16) - 0.5) * 0.22
        strong = 1.2 * (1 - level_) + 0.13 * level_
        strong = np.where(r[near] > CLIFF - 1.5, np.where(q[:, 1] > 3, 1.9, 1.0), strong)
        strong = strong * (1 - 0.6 * way_in[near] * (r[near] > 99))
        d = d.copy()
        d[near] = e + (lump - 0.25 * (1 - level_)) * strong
    # The way in: a ledge on the cliff and a ramp down along it.
    if r.max() > 95:
        a, high = LEDGE
        gone, wide = np.radians(turn - a) * r, 4.6
        ledge = np.maximum(np.maximum(np.abs(gone) - wide - 0.4 * noise(p, 2.0, 70, 2), 98.5 + 0.25 * np.sin(turn * 9) + 0.04 * np.maximum(high - y, 0) ** 1.6 - r), np.maximum(y - high, high - 7 - y))
        ledge = rough(p, ledge, 0.5, 2.0, 71, 3)
        ledge = np.where(np.abs(y - high) < 0.7, np.maximum(ledge, y - high - 0.03 * noise(p, 0.8, 72, 2)), ledge)
        lip = np.maximum(np.maximum(np.abs(r - 98.95) - 0.25, np.abs(gone) - wide), np.abs(y - high) - 0.2 - 0.3 * noise(p, 1.3, 73, 2))
        across, up, _ = ribbon(p, RAMP, 1.55)
        ramp = np.maximum(across + 0.25 * noise(p, 1.4, 74, 3), np.maximum(y - up, up - 3.0 - 9 * smooth(r, 100, 103.5) - y))
        rim = np.maximum(np.maximum(np.abs(across + 0.22) - 0.2, 100 - r - 0 * r), np.maximum(y - up - 0.35 - 0.25 * noise(p, 1.1, 75, 2), up - 1 - y))
        rim = np.where((r < 100.4) & (turn < -3.4), np.maximum(np.maximum(np.abs(across + 0.22) - 0.2, y - up - 0.38 - 0.25 * noise(p, 1.1, 75, 2)), up - 1 - y), 9.0)
        air = np.maximum(np.maximum(across - 0.2, up - y), y - up - 3.0)
        air = np.minimum(air, np.maximum(np.maximum(np.maximum(np.abs(gone) - wide + 0.3, 99.2 - r), r - 102.4), np.maximum(high - y, y - high - 4.5)))
        d = np.maximum(d, -air)
        for part in (ledge, rough(p, lip, 0.12, 0.7, 76, 2), ramp, np.where(turn > -19.5, rough(p, rim, 0.1, 0.7, 77, 2), 9.0)):
            d = np.minimum(d, part)
        gx, gz = on(a, 101.6)
        d = gate_rock(p, d, (gx, gz), a + 180, high, wide=3.4, tall=6.0, deep=3.0, seed=2)
    # The crags. A slab that arches over each ditch, thick where it stands and thin in the middle.
    if np.abs(side).min() < 9:
        for i, (name, inner, outer, floor, *_) in enumerate(DITCHES):
            if out.max() < inner - 4 or out.min() > outer + 4:
                continue
            u = np.clip((out - inner) / (outer - inner), 0, 1)
            wide = outer - inner
            top = bank(out)
            if name == "snakes": # The foot of this one is the ruin.
                top = np.interp(out, [19.9, 20.6, 27.7, 29.0], [-20.6, -20.5, -16.9, -16.8])
            hump = {"snakes": 0.0, "flames": 0.5}.get(name, 0.12 * wide)
            top = top + hump * np.sin(np.pi * u) ** 1.0
            under = top - (0.75 + 2.6 * np.abs(2 * u - 1) ** 2.2)
            half = 1.42 + 0.9 * np.abs(2 * u - 1) ** 3 + 0.14 * np.maximum(top - y, 0)
            slab = np.maximum(np.maximum(np.abs(side) - half, y - top - 0.0), np.maximum(under - y, np.maximum(inner - 1.9 - out, out - outer - 1.9)))
            if name == "cloaks": # Broken everywhere: two stumps.
                torn = 1.15 + 0.6 * noise(p, 1.3, 31, 3)
                slab = np.maximum(slab, np.minimum(outer - torn - out, out - inner - 0.5 * torn))
            broken = rough(p, slab, 0.5, 1.9, 32 + i, 4, beds=0.8)
            walk = (np.abs(side) < 1.15) & (np.abs(y - top) < 0.9)
            broken = np.where(walk, np.maximum(slab, y - top - 0.035 * noise(p, 0.7, 60, 2)), np.maximum(broken, y - top - 0.05))
            d = np.minimum(d, broken)
            # Low walls beside the way, with teeth out of them.
            high = 0.36 + 0.24 * np.sign(noise(p * [1, 0, 1], 1.25, 61 + i, 1)) + 0.12 * noise(p, 0.6, 62, 2)
            wall = np.maximum(np.maximum(np.abs(np.abs(side) - 1.33) - 0.17, y - top - high), np.maximum(top - 0.6 - y, np.maximum(inner - 0.3 - out, out - outer - 0.3)))
            if name == "cloaks":
                wall = np.maximum(wall, np.minimum(outer - 0.7 - out, out - inner - 0.2))
            d = np.minimum(d, rough(p, wall, 0.07, 0.5, 63, 3))
    # The hypocrites' road: a low wall on the side of the next ditch, and the slides at its two ends.
    if r.min() < 42 and r.max() > 24:
        low = ROAD_Y + 0.62 + 0.42 * noise(p * [1, 0, 1], 1.7, 80, 2) - 0.25 * smooth(np.sin(np.radians(turn * 11)), 0.3, 0.9)
        shelf = np.maximum(np.maximum(np.abs(r - 29.0) - 1.0, y - low), ROAD_Y - 3 - y)
        d = np.maximum(d, -np.maximum(np.maximum(np.abs(r - 28.4) - 1.7, 2.6 - np.abs(side)), np.maximum(low - y, y - ROAD_Y - 4))) # Lower than the section has it.
        d = np.minimum(d, rough(p, shelf, 0.16, 0.9, 81, 3))
        for path, half, thick, seed in ((SLIDE, 1.5, 6, 82), (RUIN, 1.4, 6, 83)):
            across, up, _ = ribbon(p, path, half)
            if across.min() > 6:
                continue
            d = np.maximum(d, -np.maximum(np.maximum(across + 0.05, up - y), y - up - 2.8))
            mound = np.maximum(across * 0.75 + (y - up) * 0.55, np.maximum(y - up, ROAD_Y - 1 - y))
            mound = np.where(across < -0.25, np.maximum(mound, y - up - 0.05 * noise(p, 0.6, seed, 2)), rough(p, mound, 0.35, 1.0, seed, 3))
            d = np.minimum(d, mound)
        for degrees, thick in FALLEN:
            along = np.radians(turn - degrees) * ROAD
            if np.abs(along).min() > 8:
                continue
            mass = np.maximum(np.maximum(np.abs(along) - thick / 2, np.abs(r - 33) - 5.0), np.maximum(y - ROAD_Y - 4.4 - 0.12 * along - 0.25 * (r - 33), ROAD_Y - 1 - y))
            mass = rough(p, mass, 0.6, 1.8, 84, 4, beds=0.9)
            hole = np.maximum(np.where(y > ROAD_Y + 1.5, np.hypot((r - ROAD) / 1.15, y - ROAD_Y - 1.5), np.abs(r - ROAD) / 1.15) - 1.5, -(y - ROAD_Y))
            d = np.minimum(d, np.maximum(mass, -rough(p, hole, 0.1, 0.8, 85, 2)))
        d = np.where((np.abs(r - 32.3) < 2.3) & (np.abs(y - ROAD_Y) < 1.2) & (d > -0.5) & (ribbon(p, RUIN, 1.7)[0] > 0) & (ribbon(p, SLIDE, 1.7)[0] > 0) if np.abs(y - ROAD_Y).min() < 2 else False, np.minimum(np.maximum(d, y - ROAD_Y - 9), y - ROAD_Y - 0.03 * noise(p, 0.9, 86, 2)), d)
        clear = np.minimum(*(np.maximum(across - 0.1, np.maximum(up - y + 0.02, y - up - 2.4)) for across, up, _ in (ribbon(p, SLIDE, 1.1), ribbon(p, RUIN, 1.1))))
        d = np.maximum(_blocks(p, d), -clear)
    # The last gate stands on a tongue of rock over the well.
    if r.min() < 14:
        a = np.radians(SECOND)
        along, across = x * np.sin(a) + z * np.cos(a), x * np.cos(a) - z * np.sin(a)
        high = BANKS[-1][2]
        tongue = np.maximum(np.maximum(np.abs(across) - 3.0 - 0.25 * (along - 6), 4.4 - along), np.maximum(along - 12, np.maximum(y - high, high - 2.2 - 0.8 * np.maximum(along - 4, 0) ** 1.3 - y)))
        d = np.minimum(d, np.where(np.abs(y - high) < 0.5, np.maximum(tongue, y - high - 0.03 * noise(p, 0.8, 90, 2)), rough(p, tongue, 0.5, 1.8, 91, 4)))
        d = gate_rock(p, d, on(SECOND, GATE_ON), SECOND, high, wide=2.35, tall=3.75, deep=2.4, seed=5)
    if HOLES and r.max() > 65 and r.min() < 75:
        d = _holes(p, d.copy())
    return d


def paint(p, n):
    """0 where there is gilding: worn off the cloaks along the monks' road, and in veins on the crags."""
    x, y, z = p.T
    r = np.hypot(x, z)
    vein = smooth(0.07 - np.abs(noise(p, 4.6, 101, 3)), 0, 0.05) * smooth(noise(p, 9.0, 102, 2), -0.05, 0.3)
    road = ((r > 28) & (r < 38)) * smooth(ROAD_Y + 2.3 - y, 0, 1.4)
    rubbed = road * smooth(noise(p, 1.3, 103, 3), 0.02, 0.38) * np.where(n[:, 1] > 0.6, 0.75, 1.0)
    edge = np.zeros(len(p))
    for inner, outer, high in BANKS:
        edge = np.maximum(edge, (np.abs(y - high) < 0.5) * smooth(0.55 - np.minimum(np.abs(r - inner), np.abs(r - outer)), 0, 0.3))
    edge = edge * smooth(noise(p, 2.4, 104, 3), 0.1, 0.4) * 0.7
    turn = np.degrees(np.arctan2(x, z))
    crag = np.minimum(np.abs(np.sin(np.radians(turn))), np.abs(np.sin(np.radians(turn - SECOND)))) * r
    near = (z > 0) * smooth(crag, 9.0, 3.0) * (r < 98)
    return 1 - np.maximum(np.maximum(vein * 0.7 * near, rubbed), edge * 0.8 * near)


FINE = {"b17_cliff": ((-49, -8, 79), (15, 30, 111)), "b17_bridges": ((-14, -19.5, 38), (14, 3, 80)), "b17_road": ((-14, -31, -6), (41, -9, 39))}

SEAMS = (((-12.8, -6.8, 77), (12.8, 90, 82)), ((-12.8, -18.3, 36), (12.8, 90, 41))) # Where one of those meets the next.


def far(p):
    """The rest of the pit. It has a hole where the finer land is, whose sides are under the ground."""
    d = place(p)
    for low, high in FINE.values():
        d = np.maximum(d, -box(p, np.array(low, float) + 1.2, np.array(high, float) - [1.2, -60, 1.2]))
    for low, high in SEAMS:
        d = np.maximum(d, -box(p, np.array(low, float), np.array(high, float)))
    return d


# Those who are there.

def height(points, high=6.0, low=-32.0):
    """The ground under some [x, z], looked for from `high` down."""
    points = np.array(points, float).reshape(-1, 2)
    x, z = points.T
    y = np.broadcast_to(np.array(high, float), len(x)).copy()
    going = np.ones(len(x), bool)
    for _ in range(160):
        d = place(np.column_stack([x, y, z]))
        going &= (d > 0.015) & (y > low)
        if not going.any():
            break
        y[going] -= np.clip(d[going] * 0.7, 0.012, 1.5)
    return y


def lights(points):
    p = np.array(points, float)
    result = []
    for key in KEYS:
        way = np.array(key.at, float) - p
        far_ = np.linalg.norm(way, axis=1)
        result.append(march(place, p, way / far_[:, None], far_ - 0.4, key.size))
    return np.column_stack(result)


def people():
    dice = np.random.default_rng(18)
    ditch = {name: (inner, outer, floor) for name, inner, outer, floor, *_ in DITCHES}
    made = {}

    def put(kind, degrees, out, yaw, size, y=None):
        x, z = on(degrees, out)
        made.setdefault(kind, []).append([x, y, z, yaw, size, out])

    def round_(name, spacing, crowd=1.0):
        """Angles all round a ditch, closer together near the crag that the player walks."""
        inner, outer, _ = ditch[name]
        middle, a, all_ = (inner + outer) / 2, -180.0, []
        while a < 180:
            near = 1.0 if abs(a) * np.pi / 180 * middle < 32 else 2.2
            a += np.degrees(spacing * near / middle) * dice.uniform(0.7, 1.3)
            all_.append(a)
        return all_

    # Two streams, one toward the player and one with them, "but with greater steps".
    for lane, way, spacing in ((0.30, -1, 1.55), (0.67, 1, 1.75)):
        inner, outer, _ = ditch["whips"]
        for a in round_("whips", spacing):
            r = inner + (outer - inner) * (lane + dice.uniform(-0.09, 0.09))
            put("b17_driven_" + "abc"[dice.integers(3)], a, r, a + 90 * way + dice.uniform(-14, 14), dice.uniform(0.94, 1.08))
    for a in (-19, -11.5, -4.2, 5.5, 12.5, 21, 34, 50, 70, 95, 120, 150, 180, -35, -52, -75, -100, -130, -155):
        lane, way = (0.14, -1) if dice.random() < 0.5 else (0.84, 1)
        put("b17_demon_whip", a, 87.5 + 9.5 * lane, a + 90 * way + (35 if lane > 0.5 else 35) * (1 if way < 0 else -1) * -1, dice.uniform(1.15, 1.3))
    for a in round_("filth", 2.1):
        put("b17_mired_" + "ab"[dice.integers(2)], a, dice.uniform(79.2, 82.4), dice.uniform(0, 360), dice.uniform(0.95, 1.1), y=ditch["filth"][2] + 0.42)
    # Upside down in the floor, some on the slopes.
    spots = []
    for a in round_("holes", 1.05):
        r = dice.uniform(67.7, 72.2)
        x, z = on(a, r)
        if all((x - u) ** 2 + (z - v) ** 2 > 1.6 ** 2 for u, v in spots[-18:]):
            spots.append((x, z))
            put("b17_buried_" + "ab"[dice.integers(2)], a, r, dice.uniform(0, 360), dice.uniform(1.0, 1.12), y=ditch["holes"][2])
    for a in round_("turned", 1.75):
        put("b17_turned_" + "aabbc"[dice.integers(5)], a, dice.uniform(57.2, 60.8), a + 90 + dice.uniform(-16, 16), dice.uniform(0.95, 1.06))
    level_ = ditch["pitch"][2]
    for a in round_("pitch", 2.3):
        put("b17_boiled_" + "aabc"[dice.integers(4)], a, dice.uniform(43.4, 49.8), dice.uniform(0, 360), dice.uniform(1.0, 1.12), y=level_)
    for a in round_("snakes", 1.9):
        put("b17_thief_" + "aab"[dice.integers(3)], a, dice.uniform(23.0, 25.6), a + (90 if dice.random() < 0.6 else -90) + dice.uniform(-30, 30), dice.uniform(0.98, 1.08))
    for i in range(70):
        put(f"serpent_{i % 3}", dice.uniform(-180, 180) if i % 2 else dice.uniform(-10, 95), dice.uniform(22.8, 25.8), dice.uniform(0, 360), dice.uniform(1.0, 1.9))
    result = {}
    for kind, rows in made.items():
        rows = [list(r) for r in rows]
        found = height([(r[0], r[2]) for r in rows if r[3] is not None and r[1] is None], [bank(np.array([r[5]]))[0] - 1.6 for r in rows if r[1] is None]) if any(r[1] is None for r in rows) else []
        found = iter(found)
        for r in rows:
            r[1] = float(next(found)) if r[1] is None else r[1]
        seen = lights([(r[0], r[1] + 1.2, r[2]) for r in rows])
        result[kind] = [[round(float(v), 3) for v in (*r[:5], *s)] for r, s in zip(rows, seen)]
    return result


def soles():
    """Where the feet are of those who are buried head down."""
    sys.path.insert(0, str(ROOT / "tools/finale"))
    from body import Body, triangles
    from figures import figures
    made = {}
    for name in ("b17_buried_a", "b17_buried_b"):
        how = figures()[name]
        body = Body(**how["body"])
        posed = body.pose(how["pose"])
        low = posed[np.unique(triangles("body"))][:, 1].min() + how["sink"]
        made[name] = [[round(float(v), 3) for v in (body.at[f"foot.{side}"] * 0.4 + body.at[f"toe2-1.{side}"] * 0.6) - [0, low, 0]] for side in "LR"]
    return made


def crowd_far(result):
    """What shades the ground: a bar for everybody who stands near the player's way."""
    from scipy.spatial import cKDTree
    feet = np.array([r[:3] for kind, rows in result.items() if "mired" not in kind and "boiled" not in kind and "buried" not in kind for r in rows])
    tree = cKDTree(feet[:, [0, 2]])

    def stands(p):
        far_, i = tree.query(p[:, [0, 2]], distance_upper_bound=6.0)
        there = np.isfinite(far_)
        d = np.full(len(p), 6.0)
        y = p[there, 1] - feet[i[there], 1]
        d[there] = np.maximum(np.hypot(np.maximum(far_[there] - 0.26, 0), np.maximum(y - 1.6, 0)), -y - 0.3)
        return np.maximum(d, 0.0) + 0.02
    return stands


if __name__ == "__main__":
    crowds = people()
    HOLES += [tuple(r[:3]) for kind in ("b17_buried_a", "b17_buried_b") for r in crowds.get(kind, []) if abs(r[0]) < 14 and r[2] > 0]
    where = lambda d, r, high: float(height([on(d, r)], high)[0])
    spots = {"cloak": [*on(*CLOAK), where(*CLOAK, ROAD_Y + 3)]}
    data = {"ditches": [list(d) for d in DITCHES], "crowds": crowds, "road": [round(where(a, ROAD, ROAD_Y + 1.4), 3) for a in range(0, 360, 4)],
            "road_light": [[round(float(v), 3) for v in s] for s in lights([(on(a, ROAD)[0], ROAD_Y + 1.3, on(a, ROAD)[1]) for a in range(0, 360, 4)])], "spots": spots, "soles": soles()}
    path = ROOT / "data/finale/b17.json"
    path.write_text(json.dumps(data, separators=(",", ":")).replace('],"', '],\n"') + "\n")
    print({k: len(v) for k, v in crowds.items()})
    if "--people" not in sys.argv:
        asked = [a for a in sys.argv[1:] if not a.startswith("--")]
        stands = crowd_far(crowds)
        sizes = {"b17_cliff": (0.3, 95000, 32000), "b17_bridges": (0.24, 130000, 42000), "b17_road": (0.24, 130000, 60000)}
        for name, bounds in FINE.items():
            if not asked or name in asked:
                cell, faces, solid = sizes[name]
                carve(name, place, bounds, cell=cell, keys=KEYS, faces=faces, solid=solid, paint=paint, stands=stands)
        if not asked or "b17_far" in asked:
            carve("b17_far", far, ((-118, -44, -118), (118, 56, 118)), cell=0.85, keys=KEYS, faces=120000, solid=40000, paint=paint, chunk=40.0)
