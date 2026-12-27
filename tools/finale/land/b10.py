#!/usr/bin/env python3
"""B10, Limbo: the dark wood, the gate, the near shore, the ferry, and the castle with its lawn.
See docs/divine_comedy.md.

  tools/finale/land/b10.py [wood gate shore boat land walls keep ...]

The way runs along +z from the elevator at [0, 0]. The numbers in capitals are also in
tools/floors/inferno_b10.py, which reads them from here, and in b10_ferry.gd.
"""
import sys
from pathlib import Path

import numba
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import rock
from rock import *

# The first two light the near shore, the others the far one. The ferry changes them on the way over.
# On the river the light comes in low from one side, through a breach in the rock.
WOODS = [Key((5, 27, 33), 62, 0.09), Key((0, 6, 63), 46, 0.12)]
NEAR = [WOODS[0], Key((33, 8.5, 67), 92, 0.045)]
FAR = [Key((-46, 46, 112), 210, 0.07), Key((0, 10, 186), 72, 0.1)]
WATER = -4.0
GATE = 43.0          # The front of the great gate, and the floor in it.
GATE_FLOOR = -2.0
LANDING = 66.0       # Where the near jetty ends, and the far one begins.
FAR_LANDING = 116.5
JETTY = -3.45
STREAM = 133.0
WALLS = [141.0 + 5.5 * i for i in range(7)]
HOUSE = (17.0, 211.0) # Where the penthouse's [0, 0] lies here.
LAWN = (0.0, 206.0)
ON = 238.0           # The way on.
WAY = np.array([(0, 1.3), (0.4, 6), (-1.6, 12), (-2.2, 18), (1.2, 25), (2.0, 32), (0.3, 39), (0, 46), (0, 60)], float)


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


@numba.njit(cache=True)
def bars(p, segs, k):
    """Many tapering bars, melted together. Each is ax ay az ra bx by bz rb."""
    out = np.full(len(p), 9.0)
    for n in range(len(segs)):
        s = segs[n]
        bx, by, bz = s[4] - s[0], s[5] - s[1], s[6] - s[2]
        whole = bx * bx + by * by + bz * bz + 1e-9
        reach = 1.6
        lx, hx = min(s[0], s[4]) - s[3] - reach, max(s[0], s[4]) + s[3] + reach
        ly, hy = min(s[1], s[5]) - s[3] - reach, max(s[1], s[5]) + s[3] + reach
        lz, hz = min(s[2], s[6]) - s[3] - reach, max(s[2], s[6]) + s[3] + reach
        for i in range(len(p)):
            x, y, z = p[i, 0], p[i, 1], p[i, 2]
            if x < lx or x > hx or z < lz or z > hz or y < ly or y > hy:
                continue
            px, py, pz = x - s[0], y - s[1], z - s[2]
            t = min(max((px * bx + py * by + pz * bz) / whole, 0.0), 1.0)
            dx, dy, dz = px - bx * t, py - by * t, pz - bz * t
            d = np.sqrt(dx * dx + dy * dy + dz * dz) - (s[3] + (s[7] - s[3]) * t)
            o = out[i]
            h = min(max(0.5 + 0.5 * (o - d) / k, 0.0), 1.0)
            out[i] = o + (d - o) * h - k * h * (1 - h)
    return out


def way_at(z):
    return np.interp(z, WAY[:, 1], WAY[:, 0])


def wood_ground(x, z):
    """The height of the ground in the wood, before its roots and lumps."""
    base = -2.0 * step(z, 8, 40) - 0.25 * step(z, GATE - 1.6, GATE - 0.6) # Under the floor of the gate.
    off = np.abs(x - way_at(z))
    bank = 0.55 * step(off, 1.6, 5) + 2.6 * step(off, 7, 15) + 9 * step(np.abs(x), 17, 24) + 9 * step(-z, 5, 12)
    return base + bank


# TREES: x, z, girth, height, seed. Those beside the way are the largest.
def trees():
    dice = np.random.default_rng(1300)
    made = [(-4.6, 7.4, 1.15, 13, 1), (4.7, 8.6, 1.25, 14, 2), (2.7, 14.6, 0.95, 12, 3), (-6.4, 14.4, 1.35, 15, 4), (-5.4, 21.2, 1.1, 14, 5), (5.6, 19.6, 1.4, 15, 6),
            (-2.9, 27.4, 1.2, 13, 7), (6.6, 28.2, 1.2, 14, 8), (-6.8, 33.6, 1.3, 14, 9), (6.4, 35.6, 1.0, 12, 10), (-4.4, -4.6, 1.2, 12, 11), (5.0, -3.4, 1.1, 12, 12), (-9.5, 2.0, 1.2, 14, 13), (9.6, 2.6, 1.3, 14, 14)]
    for _ in range(4000):
        x, z = dice.uniform(-21, 21), dice.uniform(-9, 38)
        if abs(x - np.interp(z, WAY[:, 1], WAY[:, 0])) > 7.0 and all(np.hypot(x - t[0], z - t[1]) > 3.9 for t in made) and np.hypot(x, z) > 7:
            made.append((x, z, dice.uniform(0.55, 1.05), dice.uniform(11, 15), len(made) + 20))
    return made


TREES = trees()


def tree_bars(tree):
    """A trunk that twists, boughs that bend and fork, and roots that grip the ground."""
    x, z, girth, tall, seed = tree
    dice = np.random.default_rng(int(seed) * 77)
    y = float(wood_ground(np.array([x]), np.array([z]))[0])
    segs, trunk = [], []
    lean, phase = dice.uniform(-0.09, 0.09, 2), dice.uniform(0, 6.3)
    for i in range(9):
        h = i / 8 * tall * 0.72
        sway = 0.5 * girth * np.sin(h * 0.55 + phase), 0.5 * girth * np.cos(h * 0.43 + phase * 2)
        trunk.append(np.array([x + lean[0] * h + sway[0] * min(h / 3, 1), y - 0.3 + h, z + lean[1] * h + sway[1] * min(h / 3, 1), girth * (1.0 - 0.62 * i / 8) * (1.28 if i == 0 else 1)]))
    segs += list(zip(trunk[:-1], trunk[1:]))

    def bough(at, way, r, long, deep):
        points, way = [at], way / np.linalg.norm(way)
        for i in range(4):
            way = way + dice.normal(0, 0.34, 3) + [0, 0.10 if i < 2 else -0.05, 0]
            way /= np.linalg.norm(way)
            q = points[-1][:3] + way * long / 4
            points.append(np.append(q, r * (1 - 0.8 * (i + 1) / 4) + 0.055))
        segs.extend(zip(points[:-1], points[1:]))
        if deep:
            for i in (1, 2, 3):
                bough(points[i], way + dice.normal(0, 0.8, 3) + [0, 0.25, 0], points[i][3] * 0.75, long * 0.55, deep - 1)

    a = phase
    for i in range(dice.integers(5, 8)):
        a += 2.4 + dice.uniform(-0.4, 0.4)
        k = dice.uniform(3.1, 8)
        at = np.array(trunk[int(k)])
        # The low ones reach over the way.
        bough(at, np.array([np.cos(a), dice.uniform(0.1, 0.7), np.sin(a)]), at[3] * 0.62, dice.uniform(4.0, 6.5) * (0.7 + 0.3 * girth), 1)
    for i in range(7):
        a = phase + i * 0.9 + dice.uniform(-0.2, 0.2)
        points = [np.array([x, y + 0.55 * girth, z, girth * 0.5])]
        for j, out in enumerate((1.15, 1.9, 2.8, 3.8)):
            b = a + 0.35 * np.sin(j * 1.7 + seed + i)
            qx, qz = x + np.cos(b) * out * girth, z + np.sin(b) * out * girth
            points.append(np.array([qx, float(wood_ground(np.array([qx]), np.array([qz]))[0]) + (0.16, 0.08, 0.02, -0.12)[j] * girth, qz, girth * (0.34, 0.24, 0.17, 0.08)[j]]))
        segs += list(zip(points[:-1], points[1:]))
    return np.array([np.concatenate([a, b]) for a, b in segs])


WOOD = None


def chance(*what):
    """A number from 0 to 1 for each row, always the same for the same whole numbers."""
    a = np.sin(sum(w * k for w, k in zip(what, (127.1, 311.7, 74.7)))) * 43758.5453
    return a - np.floor(a)


def crags(p, d, high, bed, seed=0):
    """Breaks a cliff into ledges and blocks, each set in or out by its own amount."""
    near = np.abs(d) < high * 3 + 1
    if not near.any():
        return d
    q = p[near]
    level = (q[:, 1] + 3.4 * noise(q * [1, 0.3, 1], 13.0, seed, 2) + 0.5 * noise(q, 3.0, seed + 1, 2)) / bed
    level = level + 0.24 * np.sin(level * 2.3 + seed) + 0.17 * np.sin(level * 5.1) # Thick beds and thin ones.
    row = np.floor(level)
    up = level - row
    lump = 0
    for wide, share in ((bed * 1.9, 0.62), (bed * 0.8, 0.3)):
        along = (q[:, 0] + q[:, 2] * 0.8 + 0.7 * noise(q, 4.0, seed + 2, 2)) / (wide * (0.5 + 1.3 * chance(row, row * 0 + seed + 1))) + chance(row, row * 0 + seed) * 3 + (chance(row, row * 0 + seed + 2) - 0.5) * 0.7 * up
        block = np.floor(along)
        side = np.minimum(along - block, 1 - along + block)
        lump = lump + share * (chance(row, block, block * 0 + seed) - 0.5 + 0.55 * (1 - step(side, 0.0, 0.09)))
    lump = lump + 0.5 * (up - 0.5) + 0.45 * (1 - step(np.minimum(up, 1 - up), 0.0, 0.08)) # Each bed overhangs the one below.
    lump = lump * (0.45 + 0.75 * step(noise(q, 8.0, seed + 6, 2), -0.35, 0.25)) + 0.7 * (0.5 - np.abs(noise(q, 3.0, seed + 4, 4)))
    d = d.copy()
    d[near] += lump * high
    return d


def wood(p):
    global WOOD
    if WOOD is None:
        WOOD = np.concatenate([tree_bars(t) for t in TREES])
    x, y, z = p.T
    ground = y - wood_ground(x, z)
    lumps = 0.16 * noise(p, 2.2, 3, 4) * step(np.abs(x - way_at(z)), 0.4, 2.2)
    d = ground * 0.8 - lumps
    # Banks of rock shut the wood in.
    d = rough(p, d, 0.9, 4.0, 13, 3) * step(np.abs(x), 12, 18) + d * (1 - step(np.abs(x), 12, 18))
    grown = bars(p, WOOD, 0.22)
    near = grown < 1.0
    q = p[near]
    # Bark: long ridges that wind up the stem.
    s = q * [1, 0.2, 1] + 0.25 * np.column_stack([np.sin(q[:, 1] * 0.8), 0 * q[:, 1], np.cos(q[:, 1] * 0.8)])
    grown[near] -= (0.13 * (0.42 - np.abs(noise(s, 0.55, 5, 3))) + 0.10 * noise(q, 1.3, 6, 2)) * np.clip((q[:, 1] + 4) / 3, 0, 1)
    d = join(d, grown, k=0.35)
    d = np.minimum(d, tower(p))
    return np.maximum(d, -cab(p))


def cab(p):
    """The elevator and its doorway, which nothing may stand in."""
    return np.minimum(box(p, (-2.05, -0.05, -1.55), (2.05, 3.0, 1.36)), box(p, (-0.95, 0.0, 1.0), (0.95, 2.62, 5), 0.0))


def tower(p):
    """A ruined watchtower round the elevator."""
    x, y, z = p.T
    r = np.hypot(x, z + 0.6)
    top = 7.0 + 2.2 * np.sin(np.arctan2(z, x) * 2 + 1) + 0.9 * noise(p * [1, 0, 1], 1.1, 8, 2)
    body = np.maximum(r - 3.0 - 0.35 * step(-y, -1.4, -0.2), y - top)
    body = np.maximum(body, -np.maximum(r - 2.1, 3.6 - y))
    # The arch over the door, in two steps.
    for half, front in ((1.32, 2.35), (1.0, 0.0)):
        hole = np.where(y > 1.75, np.hypot(x, y - 1.75), np.abs(x)) - half
        body = np.maximum(body, -np.maximum(hole, front - z))
    return rough(p, body, 0.12, 0.8, 9, 3)


def cliff(p):
    """The rock that the great gate stands in, seen from both sides."""
    x, y, z = p.T
    lean = 0.12 * np.maximum(y - 12, 0) + 1.6 * step(np.abs(x), 9, 20) * -1
    wall = np.maximum(GATE + lean * 0.6 - z, z - 51.0 - 0.06 * (y + 2))
    wall = np.maximum(wall, y - 16.5 - 0.12 * np.maximum(np.abs(x) - 6, 0) - 2.5 * noise(p * [1, 0, 1], 5.0, 23, 3))
    wall = crags(p, wall + 0.4 * noise(p, 7.0, 21, 3), 1.25, 2.9, 21)
    # Smooth where the words and the arch are cut.
    face = box(p, (-7.0, -3, GATE + 0.1), (7.0, 12.8, 48), 0.3)
    wall = np.minimum(wall, rough(p, face, 0.12, 1.1, 22, 3))
    hole = np.where(y - GATE_FLOOR > 4.4, np.hypot(x, y - GATE_FLOOR - 4.4), np.abs(x)) - 2.05
    return np.maximum(wall, -np.maximum(hole, GATE_FLOOR - y))


def cliff_front(p):
    """The cliff on both sides of the gate. The gate itself is cut finer, and lies before this."""
    x, y, z = p.T
    return np.minimum(cliff(p) + 0.7 * (1 - step(np.maximum(np.abs(x) - 7.5, y - 15), 0, 1.2)), y + 2.6 - 3 * step(np.abs(x), 8, 12) + 4 * step(z, 50.4, 51.6))


def portal(p, scale):
    from land_gates import portal as small
    q = np.column_stack([p[:, 0], p[:, 1] - GATE_FLOOR, -(p[:, 2] - GATE)]) / scale
    return small(q, 0.02, 1) * scale


def gate(p):
    x, y, z = p.T
    d = cliff(p)
    near = (np.abs(x) < 5) & (y < 9)
    if near.any():
        d = d.copy()
        q = p[near]
        # The rock is cut back for the arch, so that its orders stand out.
        back = np.maximum(np.where(q[:, 1] - GATE_FLOOR > 4.42, np.hypot(q[:, 0], q[:, 1] - GATE_FLOOR - 4.42), np.abs(q[:, 0])) - 3.5, q[:, 2] - GATE - 2.4)
        d[near] = np.minimum(np.maximum(d[near], -back), portal(q, 2.6))
    # Room in front of the words, and the frame round them.
    d = np.maximum(d, -box(p, (-5.3, 7.0, GATE - 4), (5.3, 12.1, GATE + 0.06)))
    ox, oy = np.abs(x) - 5.15, np.abs(y - 9.55) - 2.5
    frame = np.maximum(ox, oy)
    d = np.minimum(d, np.maximum(np.abs(frame) - 0.17, np.abs(z - GATE + 0.05) - 0.24))
    d = np.minimum(d, np.maximum(np.abs(np.maximum(ox - 0.32, oy - 0.32)) - 0.1, np.abs(z - GATE + 0.05) - 0.4))
    d = np.minimum(d, box(p, (-6.0, 12.3, GATE - 0.75), (6.0, 12.75, GATE + 1), 0.08))
    d = np.minimum(d, y - GATE_FLOOR + 3 * step(z, 50.4, 51.6) - 0.05 * noise(p, 1.5, 4, 3)) # Past it lies the shore.
    return rough(p, d, 0.05, 0.7, 6, 3)


def shore_ground(x, z):
    slope = GATE_FLOOR + (WATER - 0.7 - GATE_FLOOR) * step(z, 51, 62)
    return slope + 1.6 * step(np.abs(x), 8, 30) * (1 - step(z, 53, 64)) + 0.25 * np.sin(x * 0.35 + z * 0.2)


def jetty(p, at, way):
    """Worn blocks that reach into the water."""
    x, y, z = p.T
    along = (z - at) * way # Positive over the water.
    slab = box(np.column_stack([x, y, along]), (-1.5, WATER - 2, -10.0), (1.5, JETTY, 0.0), 0.06)
    joint = np.abs(((along / 1.25) % 1) - 0.5) * 1.25
    return rough(p, slab + 0.05 * np.clip(1 - (0.625 - joint) / 0.06, 0, 1), 0.07, 0.6, 7, 3)


def shore(p):
    x, y, z = p.T
    d = rough(p, (y - shore_ground(x, z)) * 0.85, 0.3, 3.0, 31, 4)
    d = d * step(np.abs(x), 1.2, 3.5) + (y - shore_ground(x, z)) * (1 - step(np.abs(x), 1.2, 3.5))
    d = np.minimum(d, cliff(p) + 0.7 * (1 - step(np.maximum(np.abs(x) - 7.5, y - 15), 0, 1.2)))
    # The hollow over the river. It comes down to a low mouth, and past that is open air.
    mouth = 9.5 - 0.021 * (x - 2.5) ** 2 + 2.0 * noise(p * [1, 0, 1], 6.0, 35, 2)
    close = step(z, 72, 87)
    hollow = (21 - 0.012 * x * x) * (1 - close) + mouth * close - y
    hollow = np.minimum(hollow * 0.8, 43 - np.abs(x))
    hollow = np.maximum(rough(p, hollow, 2.4, 6.0, 32, 4), z - 89.5 - 2.2 * noise(p, 5.0, 36, 3) + 0.1 * np.maximum(y, 0))
    # The breach that the light comes through.
    breach = np.maximum(np.hypot(y - 8.5, (z - 67) * 0.75) - 4.6 - 0.16 * np.maximum(x - 24, 0), 17 - x)
    d = np.minimum(d, np.maximum(hollow, -rough(p, breach, 1.2, 3.0, 37, 3)))
    # Over the cliff the rock goes on up to the roof.
    d = np.minimum(d, rough(p, np.maximum(np.abs(z - 51.0) - 1.3, 13.5 - y), 1.1, 3.0, 38, 4))
    dice = np.random.default_rng(5)
    for _ in range(26):
        a, b, r = dice.uniform(-34, 34), dice.uniform(56, 86), dice.uniform(0.7, 1.8)
        long = dice.uniform(4, 11)
        if b > 74 and abs(a - 2.7) < 7 or a > 14 and b > 64:
            continue
        d = np.minimum(d, rough(p, np.maximum((np.hypot(x - a, z - b) - r * np.clip((y - (21 - long)) / long, 0, 1.6)) * 0.8, 21 - long - y), 0.4, 1.5, 33, 2))
    # Rocks that stand in the water.
    for a, b, r, h in ((-11, 66, 1.7, 2.4), (-14, 71, 1.1, 1.6), (12, 68, 2.1, 3.0), (17, 74, 1.4, 1.5), (-23, 69, 2.6, 4.5), (25, 66, 2.8, 5), (-8.2, 59.4, 1.7, 2.5), (10.2, 58.8, 1.9, 2.9), (-17.5, 57.0, 2.4, 3.6)):
        d = np.minimum(d, rough(p, (np.hypot(np.hypot(x - a, z - b), (y - WATER) * r / h) - r) * 0.7, 0.5, 1.6, 34, 3))
    return np.minimum(d, jetty(p, LANDING, 1) + 0.16)


def pier(p):
    """A jetty as it is seen: great worn blocks between piles, with a post to tie up to. Its end is at z = 0."""
    x, y, z = p.T
    row = np.floor((JETTY - y) / 0.62)
    shift = np.where(row % 2 == 0, 0.0, 0.7)
    joint = np.abs(((z + shift) / 1.4) % 1 - 0.5) * 1.4
    course = np.abs(((JETTY - y) / 0.62) % 1 - 0.5) * 0.62
    slab = box(p, (-1.42, WATER - 1.6, -9.9), (1.42, JETTY, -0.1), 0.05)
    edge = np.maximum(np.clip((joint - 0.66) / 0.04, 0, 1), np.where(y > JETTY - 0.05, 0, np.clip((course - 0.28) / 0.03, 0, 1)))
    middle = np.where(y > JETTY - 0.1, np.clip((0.035 - np.abs(x + 0.2 * np.sin(np.floor(z / 1.4) * 5))) / 0.03, 0, 1), 0)
    d = slab + 0.07 * np.maximum(edge, middle) + 0.05 * noise(np.column_stack([np.floor(z / 1.4), row, np.sign(x)]) * 7.7, 1.0, 3, 1)
    d = rough(p, d, 0.05, 0.5, 7, 4)
    for a, b, tall in ((-1.5, -0.35, 0.95), (1.5, -4.9, 0.15), (-1.5, -4.9, 0.2), (1.5, -9.0, 0.25), (-1.5, -9.0, 0.6), (1.5, -0.35, 0.3)):
        pile = np.maximum(np.hypot(x - a, z - b) - 0.17 + 0.03 * noise(p * [3, 0.3, 3], 0.5, 9, 2), y - JETTY - tall)
        d = np.minimum(d, np.maximum(pile, WATER - 1.6 - y))
    for turn in range(4): # Rope round the tall one.
        d = np.minimum(d, np.hypot(np.hypot(x + 1.5, z + 0.35) - 0.19, y - JETTY - 0.5 - turn * 0.065 - 0.02 * np.sin(np.arctan2(z, x) * 1)) - 0.034)
    return d


# The far side.

def far_ground(x, z):
    """From the far beach up through the walls to the level lawn."""
    beach = WATER - 0.8 + (-2.7 - WATER + 0.8) * step(z, 117, 130)
    rise = 2.7 * step(z, 137, 174)
    side = 2.2 * step(np.abs(x), 8, 30) * (1 - step(z, 170, 180))
    bed = -1.1 * (1 - step(np.abs(z - STREAM - 1.2 * np.sin(x * 0.16)), 1.4, 2.9))
    return beach + rise + side * step(z, 118, 132) + bed


def lawn_edge(x, z):
    """How far inside the hollow of the lawn a place is, as a rounded box."""
    dx, dz = np.maximum(np.abs(x - 13) - 27, 0), np.maximum(np.abs(z - 208) - 18, 0)
    return 14 - np.hypot(dx, dz)


CYPRESSES = [ # x, z, how high. Black trees in groups: on the beach, by the path, round the house and at the way on.
    (-9.6, 129.2, 9.5), (-11.6, 128.2, 7.0), (-13.4, 129.4, 10.5), (-5.4, 129.5, 9.0), (6.0, 129.2, 10.0), (-23.5, 128.4, 9.0), (-26.0, 129.6, 11.0), (10.6, 129.0, 8.5), (12.6, 128.0, 11.0), (15.0, 129.0, 7.5), (25.5, 128.4, 10.0), (28.5, 129.8, 8.0),
    (-8.8, 183.5, 9.0), (-10.8, 185.5, 11.5), (-11.4, 189.0, 8.0), (-12.8, 199.0, 10.0), (-13.2, 211.5, 9.0), (-11.0, 214.0, 12.0), (-12.6, 217.0, 8.5), (10.5, 186.0, 10.5), (13.0, 187.5, 8.0), (26.5, 187.0, 11.0), (29.5, 188.0, 8.5),
    (-4.8, 232.6, 9.5), (4.9, 232.9, 10.0), (-7.2, 234.0, 12.0), (7.5, 234.2, 11.5), (-10.0, 232.0, 8.5), (11.6, 236.0, 9.0), (15.5, 235.5, 11.0), (22.0, 235.5, 8.5), (30.0, 233.5, 10.5)]


def bow(x):
    """The walls curve round the lawn."""
    return x * x / 110.0


def town_wall(p, i, fine):
    x, y, z = p.T
    at, tall = WALLS[i], 6.4 + 1.95 * i
    ground = far_ground(np.zeros_like(z), np.full_like(z, at))
    h, s = y - ground, z - at - bow(x)
    top = tall - 0.75 * ((np.abs(x) / 1.5 + 0.25) % 1 > 0.5)
    d = np.maximum(np.abs(s) - 0.8 - 0.25 * step(-h, -1.0, -0.2), h - top)
    d = np.maximum(d, -np.maximum(np.abs(s) - 0.42, tall - 1.45 - h)) # A walk along the top.
    d = np.minimum(d, np.maximum(np.abs(s) - 1.0, np.abs(h - tall + 1.75) - 0.14))
    if i % 2 == 0: # Two round towers beside every second gate.
        for side in (-1, 1):
            r = np.hypot(x - side * (4.4 + 0.22 * i), z - at - 0.2)
            round_ = np.arctan2(z - at, x - side * (4.4 + 0.22 * i))
            crown = tall + 2.4 - 0.75 * ((round_ / np.pi * 4) % 1 > 0.5)
            t = np.maximum(r - 1.55 - 0.2 * step(-h, -1.2, -0.2), h - crown)
            t = np.minimum(t, np.maximum(r - 1.85, np.abs(h - tall - 1.2) - 0.16))
            slit = np.maximum(np.maximum(np.abs(x - side * (4.4 + 0.22 * i)) - 0.1, np.abs(h - tall * 0.62) - 0.7), z - at)
            d = np.minimum(d, np.maximum(t, -slit))
    # The gateway: a pointed arch in three steps, higher in each wall.
    spring, half = 2.7 + 0.22 * i, 1.55
    c = 1.3
    arch = np.where(h > spring, np.hypot(np.abs(x) + c, h - spring) - c, np.abs(x))
    if fine:
        d = np.minimum(d, np.maximum(np.maximum(arch - half - 0.75, np.abs(s) - 1.12), h - spring - 3.4))
        d = np.minimum(d, np.maximum(np.abs(arch - half - 0.68) - 0.11, np.abs(s) - 1.25))
        for more, front in ((0.42, 0.98), (0.2, 0.74)):
            d = np.maximum(d, -np.maximum(arch - half - more, front - np.abs(s)))
            d = np.minimum(d, np.maximum(np.hypot(arch - half - more + 0.09, np.abs(s) - front - 0.07) - 0.075, -h))
    return np.maximum(d, -np.maximum(arch - half, -h))


def rampart(p, n):
    """The first or the last wall, all the way to the cliffs, with towers along it."""
    x, y, z = p.T
    d = town_wall(p, n, False)
    tall = 6.4 + 1.95 * n
    ground = far_ground(np.zeros_like(z), np.full_like(z, WALLS[n]))
    h = y - ground
    for at in (-29, -19.5, 19.5, 29):
        back = z - WALLS[n] - bow(at)
        r = np.hypot(x - at, back)
        crown = tall + 1.6 - 0.75 * ((np.arctan2(back, x - at) / np.pi * 4) % 1 > 0.5)
        t = np.maximum(r - 1.8 - 0.25 * step(-h, -1.2, -0.2), h - crown)
        t = np.minimum(t, np.maximum(r - 2.1, np.abs(h - tall - 0.4) - 0.16))
        slit = np.maximum(np.maximum(np.abs(x - at) - 0.12, np.abs(h - tall * 0.6) - 0.75), np.abs(np.abs(back) - 1.8) - 0.5)
        d = np.minimum(d, np.maximum(t, -slit))
    return np.maximum(rough(p, d, 0.08, 1.0, 43, 3), 7.7 - np.abs(x))


def walls(p):
    x, y, z = p.T
    ground = far_ground(x, z)
    d = (y - ground) - 0.05 * noise(p, 1.0, 41, 3)
    i = np.clip(np.round((z - bow(x) - WALLS[0]) / 5.5), 0, 6).astype(int)
    for n in range(7):
        near = np.abs(z - WALLS[n]) < 4.2
        if near.any():
            w = np.full(len(p), 9.0)
            w[near] = town_wall(p[near], n, True)
            d = np.minimum(d, w)
    return rough(p, d, 0.05, 0.9, 42, 3)


def land(p):
    x, y, z = p.T
    ground = far_ground(x, z)
    outside = lawn_edge(x, z)
    path = step(np.abs(x), 1.2, 3.0)
    d = (y - ground) - 0.18 * noise(p, 3.0, 51, 4) * path * (1 - step(z, 168, 180)) - 0.12 * noise(p, 6.0, 52, 2) * step(z, 176, 184) * path
    # The lawn lies in a hollow of cliffs, open at the walls.
    inside = np.minimum(outside, z - 172)
    front = np.minimum(34 + 0.1 * np.maximum(140 - z, 0) - np.abs(x), 183 - z) # The bay before the walls.
    open_ = np.maximum(inside, front)
    crag = open_ + 0.22 * np.maximum(y - 9, 0) + 2.6 * noise(p * [1, 0.35, 1], 13, 56, 2)
    crag = crags(p, crag + 1.5 * noise(p, 9.0, 53, 3), 2.0, 3.6, 53)
    d = np.minimum(d, np.maximum(crag, (y - 21 - 7 * noise(p * [1, 0, 1], 16, 57, 3)) * 0.8)) # Their broken tops.
    # A spur round the way on, which stands in a hollow of it.
    front = ON + 0.6 - 1.7 * step(np.maximum(np.abs(x) - 2.7, y - 4.1), 0, 1.6) + 0.2 * np.maximum(y - 6, 0)
    spur = np.maximum(front - z, (np.abs(x) * 0.75 + y * 0.6 - 7.4) * 0.8) * 0.8
    d = np.minimum(d, crags(p, spur, 0.9, 1.9, 54))
    for n in range(1, 6): # The first and the last are seen from outside, and cut finer.
        w = town_wall(p, n, False)
        d = np.minimum(d, w + 0.5 * (1 - step(np.abs(x), 7.4, 8.6)))
    # Under the fine walls' ground, and the house, it lies a little lower.
    d = d + 0.25 * (1 - step(np.abs(x), 7.6, 8.4)) * step(z, 136.5, 138) * (1 - step(z, 177, 178.5)) * (y < 1.5)
    hx, hz = HOUSE
    under = box(p, (hx - 8.6, -3, hz - 15.6), (hx + 20.6, 3.0, hz + 15.6))
    d = np.maximum(d, -np.maximum(under, -0.35 - y))
    d = np.minimum(d, jetty(p, FAR_LANDING, -1) + 0.16)
    return gate_rock(p, d, (0, ON), 180, 0, wide=3.7, tall=4.6, deep=5.5, seed=4)


# The house in the castle. Its rooms are laid out by tools/floors/inferno_b10.py, and this is the stone round them.

def keep(p):
    q = p - [HOUSE[0], 0, HOUSE[1]]
    x, y, z = q.T
    merlon = lambda along: 0.7 * ((along / 1.5) % 1 > 0.5)
    along = np.where(np.abs(np.abs(x - 6) - 14) < np.abs(np.abs(z) - 15), z, x)
    low = np.maximum(box(q, (-8.75, -1, -15.75), (20.75, 30, 15.75), 0.05), y - 5.4 + merlon(along))
    high = np.maximum(box(q, (-8.75, -1, 3.6), (8.75, 30, 15.75), 0.05), y - 9.6 + merlon(along))
    body = np.minimum(low, high)
    # Hollow roofs behind the battlements.
    body = np.maximum(body, -box(q, (-8.2, 4.6, -15.2), (20.2, 30, 3.0)))
    body = np.maximum(body, -box(q, (9.3, 4.6, -15.2), (20.2, 30, 15.2)))
    body = np.maximum(body, -box(q, (-8.2, 8.8, 4.2), (8.2, 30, 15.2)))
    d = body
    # Bands round it, and buttresses between the windows.
    for h in (0.45, 4.55):
        d = np.minimum(d, np.maximum(box(q, (-8.95, -1, -15.95), (20.95, 30, 15.95)), np.abs(y - h) - 0.13))
    d = np.minimum(d, np.maximum(box(q, (-8.95, -1, 3.4), (8.95, 30, 15.95)), np.abs(y - 8.7) - 0.15))
    # Towers at the corners, of different heights.
    for a, b, r, h in ((-8.4, -15.4, 2.5, 13.5), (20.6, -15.4, 2.2, 10.0), (20.6, 15.4, 2.4, 12.0), (-8.9, 4.2, 1.5, 15.5)):
        far = np.hypot(x - a, z - b)
        turn = np.arctan2(z - b, x - a)
        t = np.maximum(far - r - 0.2 * step(-y, -1, -0.2), y - h + merlon(turn / (2 * np.pi) * 12))
        t = np.minimum(t, np.maximum(far - r - 0.28, np.abs(y - h + 1.25) - 0.18))
        t = np.maximum(t, -np.maximum(far - r + 0.5, h - 0.9 - y))
        d = np.minimum(d, t)
    # Room for the rooms.
    d = np.maximum(d, -box(q, (-8.16, -1.5, -15.16), (20.16, 3.86, 15.16)))
    d = np.maximum(d, -box(q, (-8.16, -1.5, 4.1), (8.16, 7.9, 15.16)))

    def window(middle, sill, half, spring, side): # A pointed opening through the outer stone.
        a = x if side in "ns" else z
        s = {"n": z + 15.4, "s": z - 15.4, "e": x - 20.4, "w": x + 8.4}[side]
        c = half * 0.8
        arch = np.where(y > spring, np.hypot(np.abs(a - middle) + c, y - spring) - c, np.abs(a - middle)) - half
        outward = -s if side in "nw" else s
        outer = np.maximum(np.abs(arch - 0.22) - 0.12, np.abs(outward - 0.21) - 0.31) # Not so deep that it comes through the glass.
        return np.maximum(np.maximum(arch, sill - y), np.abs(s) - 1.4), np.maximum(outer, sill - 0.2 - y)
    holes = []
    for a, b, side in ((-4.5, 7.5, "n"), (7.5, 20, "n"), (8, 20, "s"), (-15, -5, "e"), (0, 15, "e")):
        count = int((b - a - 0.4) // 3.0)
        start = (b - a - (count - 1) * 3.0) / 2
        holes += [(a + start + i * 3.0, 0.3, 1.24, 2.05, side) for i in range(count)]
    holes += [(-8 + a, 0.3, 1.5, 5.3, "s") for a in (2.6, 6.2, 9.8, 13.4)]
    holes += [(-1.85, -0.3, 1.25, 1.75, "w")]
    for hole in holes:
        cut_, mould = window(*hole)
        d = np.maximum(np.minimum(d, mould), -cut_)
    d = np.minimum(d, box(q, (-9.1, -1, -3.2), (-8.0, -0.01, -0.5), 0.02)) # The step at the door.
    return rough(p, d, 0.05, 0.9, 61, 3)


def boat(p):
    """Seven meters of black oak, high at both ends. Its bow is +z."""
    x, y, z = p.T
    t = np.clip(z / 3.7, -1, 1)
    half = 0.98 * np.sqrt(np.clip(1 - np.abs(t) ** 2.6, 0, 1)) + 0.03
    sheer = 0.52 + 0.75 * np.abs(t) ** 3 + 0.55 * np.clip(t, 0, 1) ** 5
    keel = -0.22 + 0.55 * np.abs(t) ** 4
    f = np.clip((y - keel) / (sheer - keel), 0, 1.2)
    wide = half * (0.62 + 0.38 * np.sqrt(np.clip(f, 0, 1)))
    hull = np.maximum(np.maximum(np.abs(x) - wide, keel - y), y - sheer) * 0.7
    strake = 0.022 * (((f * 5.0) % 1)) # Planks that overlap.
    hull = hull + strake - 0.012
    inner = np.maximum(np.maximum(np.abs(x) - wide + 0.1, keel + 0.14 - y), np.abs(z) - 3.45) * 0.7
    d = np.maximum(hull, -inner)
    rail = np.hypot(np.abs(x) - wide + 0.02, y - sheer) - 0.055
    d = np.minimum(d, np.maximum(rail, np.abs(z) - 3.6))
    for at in np.arange(-2.9, 3.0, 0.58): # Ribs.
        d = np.minimum(d, np.maximum(np.maximum(np.abs(z - at) - 0.04, hull + 0.02), -(inner + 0.07)))
    for at, high in ((-1.35, 0.3), (0.5, 0.3), (1.9, 0.36)): # Thwarts.
        d = np.minimum(d, np.maximum(np.maximum(np.abs(z - at) - 0.14, np.abs(y - high) - 0.03), np.abs(x) - wide + 0.05))
    d = np.minimum(d, np.maximum(np.maximum(np.abs(y - 0.0) - 0.05, np.abs(x) - wide + 0.06), np.abs(z) - 3.2) + 0.03 * (np.abs((x / 0.19) % 1 - 0.5) > 0.45))
    # Stem and stern posts, the bow one carved into a coil.
    for side in (-1, 1):
        post = tube(p, [(0, -0.15, side * 3.35), (0, 0.5, side * 3.72), (0, 1.35, side * 3.86), (0, 1.9 if side > 0 else 1.5, side * (3.74 if side > 0 else 3.8))], [0.1, 0.09, 0.075, 0.06])
        d = np.minimum(d, post)
    a = np.arctan2(y - 1.85, z - 3.5)
    r = np.hypot(y - 1.85, z - 3.5)
    d = np.minimum(d, np.hypot(np.abs(r - 0.16 + 0.03 * a / np.pi) , x) - 0.055)
    grain = noise(p * [6, 6, 0.7], 0.5, 3, 3)
    return d - 0.007 * grain


def stack(p):
    """A rock that stands in the river, split upright and leaning."""
    x, y, z = p.T
    d = np.full(len(p), 9.0)
    for a, b, r, h, lean in ((0, 0, 1.25, 5.0, 0.12), (0.9, 0.5, 0.95, 3.3, 0.2), (-0.8, -0.3, 0.9, 2.5, -0.15), (1.9, -0.4, 0.7, 1.4, 0.1)):
        u, w = x - a - lean * y, z - b + 0.07 * y
        side = np.max([u * np.cos(t + r * 9) + w * np.sin(t + r * 9) for t in np.arange(5) * 2 * np.pi / 5], axis=0) # Five flat sides.
        d = np.minimum(d, np.maximum(side + 0.19 * y - r, y - h - 0.7 * u) * 0.8)
    return rough(p, d, 0.24, 1.1, 71, 4)


def leaf(p):
    """One leaf of the great gate, off its bolts for good: planks, straps and nails. It hangs at x = 0."""
    x, y, z = p.T
    top = 4.42 + np.sqrt(np.clip(1.82 ** 2 - (1.82 - x) ** 2, 0, None))
    d = np.maximum(np.maximum(-x, x - 1.78), np.maximum(-y, (y - top) * 0.7))
    plank = np.abs((x / 0.3) % 1 - 0.5)
    face = np.abs(z) - 0.07 + 0.02 * (plank > 0.46)
    d = np.maximum(d, face)
    for h in (0.5, 2.0, 3.5, 4.75):
        strap = np.maximum(np.maximum(np.abs(y - h) - 0.11 * (1.15 - 0.35 * x / 1.7), np.abs(z) - 0.1), np.abs(x - 0.8) - 0.8)
        curl = np.maximum(np.abs(np.hypot(x - 1.5, np.abs(y - h) - 0.14) - 0.14) - 0.035, np.abs(z) - 0.1)
        nail = np.sqrt(((x / 0.3) % 1 * 0.3 - 0.15) ** 2 + (y - h) ** 2 + (np.abs(z) - 0.1) ** 2) - 0.045
        d = np.minimum(np.minimum(d, strap), np.minimum(curl, np.maximum(nail, np.abs(x - 0.85) - 0.8)))
    ring = np.hypot(np.hypot(x - 1.45, y - 1.35) - 0.17, np.abs(z) - 0.12) - 0.03
    gone = np.hypot(x - 1.9, y - 0.1) - 0.45 - 0.2 * noise(p, 0.4, 3, 2) # Rotted away at the foot.
    return np.maximum(np.minimum(d, ring), -gone) - 0.006 * noise(p * [5, 0.5, 5], 0.5, 6, 3)


def twigs():
    """A spray of bare branches, for the crowns of the trees: light, and drawn many times."""
    dice = np.random.default_rng(9)
    points, faces = [], []

    def limb(a, way, r, long, deep):
        b = a + way * long
        side = np.cross(way, [0.3, 1, 0.2])
        side /= np.linalg.norm(side)
        other = np.cross(way, side)
        n, sides = len(points), 6 if deep > 2 else 3 # The thick ones hang low enough to see that they are round.
        for q, w in ((a - way * r * 0.5, r), (b, r * 0.62)):
            for t in np.arange(sides) * 2 * np.pi / sides:
                points.append(q + (side * np.cos(t) + other * np.sin(t)) * w)
        for t in range(sides):
            u = (t + 1) % sides
            faces.extend([(n + t, n + u, n + sides + t), (n + u, n + sides + u, n + sides + t)])
        if deep:
            for _ in range(2):
                w = way + dice.normal(0, 0.52, 3)
                limb(b, w / np.linalg.norm(w), r * 0.62, long * dice.uniform(0.6, 0.95), deep - 1)

    for _ in range(3):
        w = np.array([dice.normal(0, 0.5), dice.uniform(0.1, 0.8), 1.0])
        limb(np.zeros(3), w / np.linalg.norm(w), 0.07, 1.0, 4)
    v, f = np.array(points), np.array(faces)[:, ::-1]
    nrm = np.zeros_like(v)
    face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for i in range(3):
        np.add.at(nrm, f[:, i], face)
    nrm /= np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-9)
    print("b10_twigs", len(f), write("b10_twigs", [("part_0", v, nrm, np.ones((len(v), 4)), f), ("solid", v[:3], None, None, np.array([[0, 1, 2]]))]))


def foot(place, x, z, low, high):
    """How high the ground is at each place, seen from below."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    found, open_ = np.full(len(x), np.nan), np.zeros(len(x), bool)
    for y in np.arange(low, high, 0.04):
        now = place(np.column_stack([x, np.full(len(x), y), z])) > 0
        first = now & ~open_ & np.isnan(found)
        found[first] = y - 0.02
        open_ |= now
    return found


STONE = (3.7, 55.0) # The stone with the third canto. It is kept free, and so is the way to it, which is toward `READER`.
READER = (1.4, 54.0)
TRAIN = (-6.4, 55.4) # Where the one with the banner runs.


def by_the_stone(x, z):
    a, b = np.array(READER), np.array(STONE)
    t = np.clip((np.array([x, z]) - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
    return np.hypot(*(np.array([x, z]) - a - t * (b - a))) < 1.3


ROUND = [(r * np.cos(way), r * np.sin(way)) for r in (0.16, 0.3) for way in np.linspace(0, 2 * np.pi, 8, endpoint=False)]
UNEVEN = 0.42 # Meters between the highest and lowest ground under someone's hem.


def settle():
    """Sets those who wait and run on the shore as it was carved, which is plainer than what `places` measured."""
    import struct
    path = ROOT / "data/finale/b10.json"
    lines = path.read_text().split("\n")
    raw = (ROOT / "art/models/finale_rock/b10_shore.glb").read_bytes()
    size = struct.unpack("<I", raw[12:16])[0]
    head, blob = json.loads(raw[20:20 + size]), raw[28 + size:]
    corners = []
    for node in head["nodes"]:
        if not node.get("name", "").startswith("part_"):
            continue
        for made in head["meshes"][node["mesh"]]["primitives"]:
            read = []
            for id_, wide in ((made["attributes"]["POSITION"], 3), (made["indices"], 1)):
                entry = head["accessors"][id_]
                view = head["bufferViews"][entry["bufferView"]]
                read.append(np.frombuffer(blob, {5126: "<f4", 5125: "<u4", 5123: "<u2"}[entry["componentType"]], entry["count"] * wide, view["byteOffset"] + entry.get("byteOffset", 0)))
            corners.append((read[0].reshape(-1, 3).astype(float) + node.get("translation", [0, 0, 0]))[read[1].reshape(-1, 3).astype(int)])
    a, b, c = np.moveaxis(np.concatenate(corners), 1, 0)
    whole = (b[:, 0] - a[:, 0]) * (c[:, 2] - a[:, 2]) - (b[:, 2] - a[:, 2]) * (c[:, 0] - a[:, 0])
    whole[np.abs(whole) < 1e-9] = np.inf

    def ground(x, y, z, none=None): # `none` where there is nothing near that height.
        u = ((x - a[:, 0]) * (c[:, 2] - a[:, 2]) - (z - a[:, 2]) * (c[:, 0] - a[:, 0])) / whole
        w = ((b[:, 0] - a[:, 0]) * (z - a[:, 2]) - (b[:, 2] - a[:, 2]) * (x - a[:, 0])) / whole
        hit = (u >= 0) & (w >= 0) & (u + w <= 1) & np.isfinite(whole)
        up = (a[:, 1] + u * (b[:, 1] - a[:, 1]) + w * (c[:, 1] - a[:, 1]))[hit]
        return up[np.abs(up - y).argmin()] if len(up) and np.abs(up - y).min() < 1.2 else y if none is None else none

    for n, line in enumerate(lines):
        key = line.split(":")[0].strip('"')
        if key in ("waiting", "running"):
            rows, moved, left = json.loads(line.rstrip(",").split(":", 1)[1]), [], []
            for row in rows:
                flat = lambda x, z: float(np.ptp([ground(x + i, row[2], z + k, 99.0) for i, k in ROUND] + [ground(x, row[2], z, -99.0)])) # A gap in the ground counts as very uneven.
                if key == "waiting" and flat(row[1], row[3]) > UNEVEN: # A hem hangs beside a boulder's edge.
                    near = [(flat(x, z), x, z) for x, z in ((row[1] + far * np.cos(way), row[3] + far * np.sin(way)) for far in (0.3, 0.5, 0.7, 0.9) for way in np.linspace(0, 2 * np.pi, 12, endpoint=False))
                            if all(other is row or np.hypot(x - other[1], z - other[3]) > 0.62 for other in rows)]
                    best = next((spot for spot in near if spot[0] < UNEVEN * 0.7), None)
                    if best is None:
                        print("no even ground for", row[0], row[1:4])
                        continue
                    print("moved", row[0], row[1:4], "to", np.round(best[1:], 2))
                    row[1], row[3] = round(float(best[1]), 2), round(float(best[2]), 2)
                under = [ground(row[1] + i, row[2], row[3] + k) for i, k in ((0, 0), (0.13, 0), (-0.13, 0), (0, 0.13), (0, -0.13))]
                y = round(float(max(min(under), under[0] - 0.14)) - 0.02, 2) # On a slope the lower foot stands, and the other sinks in.
                moved.append(abs(y - row[2]))
                row[2] = y
                left.append(row)
            rows = left
            lines[n] = f'"{key}": {json.dumps(rows, separators=(",", ":"))}' + ("," if line.endswith(",") else "")
            print("settle", key, len(rows), "moved by up to", round(max(moved), 2))
    path.write_text("\n".join(lines))


def standing(who):
    """The people as posts, for the shade they give. Each is x, y, z and how tall."""
    from scipy.spatial import cKDTree
    who = np.asarray(who, float)
    tree = cKDTree(who[:, [0, 2]])

    def far(p):
        off, i = tree.query(p[:, [0, 2]], k=min(4, len(who)))
        d = np.full(len(p), 99.0)
        for n in range(off.shape[1]):
            w = who[i[:, n]]
            up = (p[:, 1] - w[:, 1]) / w[:, 3]
            d = np.minimum(d, np.maximum(off[:, n] - 0.27 + 0.1 * np.clip(up, 0, 1), (up - 1) * w[:, 3]))
        return d
    return far


def crowds(*names):
    data = json.loads((ROOT / "data/finale/b10.json").read_text())
    return standing([[q[1], q[2], q[3], 1.6 * q[5]] for name in names for q in data[name]])


def places():
    """Where the scripts put what is drawn many times: twigs, people, grass and flowers."""
    dice = np.random.default_rng(34)
    ends = []
    for t in TREES:
        for s in tree_bars(t):
            if s[7] < 0.12 and s[5] > 3:
                way = s[4:7] - s[0:3]
                ends.append([*s[4:7], *(way / np.linalg.norm(way))])
    ends = np.array(ends)
    ends = ends[dice.permutation(len(ends))[:430]]

    def crowd(place, spots, toward, low, high, kinds, near, keys, spread=22):
        """`toward` gives where each of them looks, `near` who is seen from close by, and `kinds` the poses with how
        many of each. A row is the pose, x, y, z, turn, size, and how much of the light there is: of the first key, of the
        second at the feet and at the head, and of what is around, at the feet."""
        x, z = np.array(spots).T
        y = foot(place, x, z, low, high)
        ok = ~np.isnan(y)
        x, y, z = x[ok], y[ok], z[ok]
        size = dice.uniform(0.92, 1.08, len(x))
        names, share = list(kinds), np.array(list(kinds.values()), float)
        pose = dice.choice(len(names), len(x), p=share / share.sum())
        # Those far off are the ones that are drawn with the fewest triangles.
        plain = np.array([{"b10_reach": 0, "b10_hood": 0.3, "b10_beg": 0.2, "b10_wait_c": 0.4, "b10_wait_a": 2, "b10_tear": 2, "b10_runner_a": 0, "b10_runner_b": 2}.get(n, 1) for n in names]) * share
        away = dice.choice(len(names), len(x), p=plain / plain.sum())
        pose = np.array([p if near(a, c) else q for p, q, a, c in zip(pose, away, x, z)])
        tall = np.array([0.8 if "sunk" in names[k] else 1.35 if "beg" in names[k] else 1.65 for k in pose]) * size
        whole = lambda p: np.minimum(place(p), standing(np.column_stack([x, y, z, tall]))(p))
        light = []
        for key, up in ((keys[0], 0.75), (keys[1], 0.3), (keys[1], 0.95)):
            at = np.column_stack([x, y + tall * up, z])
            way = np.array(key.at) - at
            far = np.linalg.norm(way, axis=1)
            way /= far[:, None]
            light.append(rock._march(whole, at + way * 0.5, way, far - 1.5, key.size))
        close = [np.clip(1 - 0.13 * ((np.hypot(x - a, z - c) < 1.3).sum() - 1), 0.25, 1) for a, c in zip(x, z)]
        rows = []
        for i, (a, b, c) in enumerate(zip(x, y, z)):
            tx, tz = toward(a, c)
            rows.append([names[pose[i]] + ("" if near(a, c) else "_far"), round(a, 2), round(b - 0.04, 2), round(c, 2), round(float(np.degrees(np.arctan2(tx - a, tz - c)) + dice.normal(0, spread)), 1), round(size[i], 2),
                         *(round(float(l[i]), 2) for l in light), round(float(close[i]), 2)])
        return rows

    def knots(groups, keep):
        """People in close groups, each (x, z, how many, how wide, how deep), and some who stand alone."""
        made = []
        for a, c, count, wide, deep in groups:
            some = 0
            for _ in range(count * 40):
                x, z = dice.normal(a, wide), dice.normal(c, deep)
                if keep(x, z) and all(np.hypot(x - u, z - w) > 0.52 for u, w in made):
                    made.append((x, z))
                    some += 1
                    if some == count:
                        break
        return made

    def scatter(count, west, east, north, south, apart, keep):
        made = []
        for _ in range(count * 60):
            x, z = dice.uniform(west, east), dice.uniform(north, south)
            if keep(x, z) and all(np.hypot(x - a, z - b) > apart for a, b in made):
                made.append((x, z))
                if len(made) == count:
                    break
        return made

    dry = lambda x, z: abs(x) > 2.4 + max(0, 55 - z) and 53.2 + abs(x) * 0.1 < z < 61.2 - 0.02 * abs(x)
    waiting = knots([(-4.6, 59.2, 15, 1.1, 0.9), (-7.6, 59.4, 5, 0.5, 0.6), (-12.0, 59.3, 22, 1.9, 0.8), (-19, 58.8, 22, 2.4, 1.0), (4.4, 59.6, 12, 0.9, 0.7), (8.4, 57.6, 20, 1.6, 1.1), (10.1, 58.8, 3, 0.4, 0.3), (14.6, 58.4, 22, 2.0, 1.0),
                     (4.0, 55.2, 3, 0.7, 0.5), (-28, 58.5, 14, 3.0, 1.0)], dry)
    train = []
    for i in range(84): # A long train that winds away along the cliff behind its banner.
        t = i / 84
        train.append((TRAIN[0] - 2.2 - 30 * t + dice.normal(0, 0.3), TRAIN[1] + 1.5 * np.sin(t * 6.5) * t ** 0.3 + dice.normal(0, 0.42)))
    running = crowd(shore, train, lambda x, z: (x + 5, z - 1.4 * np.cos((x + 9) / -30 * 6.5)), -4.5, 2, {"b10_runner_a": 1, "b10_runner_b": 1, "b10_runner_c": 1.3}, lambda x, z: x > TRAIN[0] - 6, NEAR, 10)
    beach = lambda x, z: abs(x) > 2.6 and 120.5 < z < 139 and abs(z - STREAM - 1.2 * np.sin(x * 0.16)) > 3.2
    ghosts = knots([(-5.4, 123.6, 14, 1.2, 1.0), (6.4, 124.4, 12, 1.3, 1.0), (-12, 125, 24, 2.4, 1.4), (13, 126, 24, 2.6, 1.6), (-22, 124.5, 20, 3.0, 1.6), (22, 125, 18, 3.0, 1.6), (-6, 137.8, 8, 1.6, 0.5), (7, 138, 8, 1.6, 0.4), (-16, 138, 16, 3.0, 0.6), (17, 138, 16, 3.0, 0.6)], beach)
    house = lambda x, z: HOUSE[0] - 11 < x < HOUSE[0] + 23 and abs(z - HOUSE[1]) < 18
    grass = [q for q in np.column_stack([dice.uniform(-17, 30, 16000), dice.uniform(178, 240, 16000)]) if abs(q[0]) > 1.3 and not house(*q) and dice.uniform() < 1.1 - 0.02 * abs(q[0])]
    flowers = [q for q in np.column_stack([dice.normal(0, 9, 2200), dice.uniform(178, 238, 2200)]) if abs(q[0]) > 1.6 and not house(*q) and noise(np.array([[q[0], 0, q[1]]]), 5.0, 70, 2)[0] > 0.05]

    # Thin on the far beach and along the stream.
    bank = lambda x, z: abs(x) > 1.8 and 0.9 < abs(z - STREAM - 1.2 * np.sin(x * 0.16)) - 1.6
    sparse = [q for q in np.column_stack([dice.normal(0, 13, 5200), dice.uniform(121, 139, 5200)]) if bank(*q) and noise(np.array([[q[0], 0, q[1]]]), 3.0, 71, 2)[0] > -0.05]
    early = [q for q in np.column_stack([dice.normal(0, 8, 900), dice.uniform(122, 139, 900)]) if bank(*q) and noise(np.array([[q[0], 0, q[1]]]), 4.0, 72, 2)[0] > 0.08]

    def grow(spots, low=-0.6, high=0.8):
        x, z = np.array(spots).T
        y = foot(land, x, z, low, high)
        ok = ~np.isnan(y) & (y < high - 0.1)
        return [[round(a, 2), round(b, 2), round(c, 2)] for a, b, c in zip(x[ok], y[ok], z[ok])]

    rags = {"b10_wait_a": 2, "b10_wait_b": 3, "b10_wait_c": 2.5, "b10_hood": 3, "b10_weep": 2.4, "b10_curse": 0.9, "b10_reach": 2, "b10_beg": 1.2, "b10_sunk": 0.8, "b10_tear": 1}
    quiet = {"b10_wait_a": 2, "b10_wait_b": 4, "b10_hood": 4, "b10_weep": 1.5, "b10_wait_c": 1, "b10_sunk": 1}
    stands = knots([(-3.4, 94, 3, 0.9, 1.2), (8.4, 96.5, 3, 0.9, 1.0), (-2.6, 101, 4, 1.0, 1.4), (8.8, 103.5, 4, 1.0, 1.3), (-7, 98, 7, 2.2, 3.0), (13, 100, 7, 2.2, 3.0), (-9, 107, 6, 2.0, 2.0), (14, 108, 6, 2.0, 2.0)], lambda x, z: abs(x - 2.7) > 3.6)
    river = [[str(dice.choice(["b10_wait_b", "b10_hood", "b10_weep", "b10_wait_c", "b10_reach"])) + ("" if abs(x - 2.7) < 7 else "_far"), round(x, 2), round(WATER - dice.uniform(0.55, 1.15), 2), round(z, 2), round(dice.normal(0, 16), 1), round(dice.uniform(0.95, 1.1), 2)] for x, z in stands]
    made = {"way": [[float(a), float(b)] for a, b in WAY], "water": WATER, "gate": GATE, "gate_floor": GATE_FLOOR, "jetty": JETTY, "landing": LANDING, "far_landing": FAR_LANDING, "stream": STREAM, "walls": WALLS, "house": HOUSE, "on": ON,
            "twigs": ends.round(2).tolist(), "train": [round(TRAIN[0], 2), round(float(foot(shore, [TRAIN[0]], [TRAIN[1]], -4.5, 2)[0]) - 0.14, 2), TRAIN[1]],
            "waiting": crowd(shore, waiting, lambda x, z: (2.7, 66 + abs(x) * 0.2), -4.6, 1.5, rags, lambda x, z: np.hypot(x, z - 60) < 9.2, NEAR), "running": running, "river": river,
            "ghosts": crowd(land, ghosts, lambda x, z: (0, z - 7), -4, 1, quiet, lambda x, z: abs(x) < 8, FAR, 40), "grass": grow(grass) + grow(sparse, -4, -1.5), "flowers": grow(flowers) + grow(early, -4, -1.5),
            "cypresses": [[x, round(float(foot(land, [x], [z], -4, 1.5)[0]), 2), z, high] for x, z, high in CYPRESSES]}
    made["waiting"] = [q for q in made["waiting"] if not by_the_stone(q[1], q[3])]
    path = ROOT / "data/finale/b10.json"
    path.write_text("{\n" + ",\n".join(f'"{k}": {json.dumps(v, separators=(",", ":"))}' for k, v in made.items()) + "\n}\n")
    print("places", {k: len(v) for k, v in made.items() if isinstance(v, list)}, path.stat().st_size // 1024, "KB")


IVY = [ # Where it grows: the stone, a point before it, the way along it, the way to it, how wide, how far, how many stems and how long they are.
    (keep, (5.5, 0, 202.4), (0, 1), (1, 0), 5.4, 3.1, 11, 5.0), (keep, (5.5, 0, 210.6), (0, 1), (1, 0), 5.8, 3.1, 12, 7.0), (keep, (4.6, 0, 193.4), (0, 1), (1, 0), 4.6, 4.2, 11, 9.0), (keep, (6.4, 0, 191.4), (1, 0), (0, 1), 13, 4.4, 16, 5.0),
    (keep, (8.6, 0, 229.4), (1, 0), (0, -1), 5, 3.0, 8, 7.5), (keep, (15.6, 0, 229.4), (1, 0), (0, -1), 11, 3.0, 12, 7.0),
    (walls, (-7.6, -2.7, 137.6), (1, 0), (0, 1), 5.0, 4.4, 9, 6.5), (walls, (2.6, -2.7, 137.6), (1, 0), (0, 1), 5.0, 4.4, 6, 5.0), (lambda p: rampart(p, 0), (-20, -2.7, 137.8), (1, 0), (0, 1), 12, 6.2, 16, 5.0), (lambda p: rampart(p, 0), (8, -2.7, 137.8), (1, 0), (0, 1), 12, 6.2, 16, 5.5),
    (walls, (-7.6, 0, 179.4), (1, 0), (0, -1), 5.0, 5.2, 10, 13.0), (walls, (2.6, 0, 179.4), (1, 0), (0, -1), 5.0, 5.2, 7, 9.0), (lambda p: rampart(p, 6), (-17, 0, 181.6), (1, 0), (0, -1), 9, 6.6, 12, 12.0), (lambda p: rampart(p, 6), (8, 0, 181.6), (1, 0), (0, -1), 9, 6.6, 9, 10.0)]


def ivy():
    """Every leaf cluster as x, y, z, the way it faces and its size, along stems that climb the walls."""
    dice, made = np.random.default_rng(77), []
    for stone, start, along, to, wide, far, stems, long in IVY:
        spots = []
        for _ in range(stems):
            s, h, way = dice.uniform(0, wide), 0.0, dice.normal(0, 0.35)
            reach = long * dice.uniform(0.35, 1.0) ** 0.8
            for i in range(int(reach / 0.11)):
                way = 0.93 * way + dice.normal(0, 0.16)
                s, h = s + 0.11 * np.sin(way), h + 0.11 * np.cos(way)
                left = 1 - i * 0.11 / reach
                for _ in range(1 + (dice.uniform() < 0.9 * left) + (dice.uniform() < 0.8 * left)):
                    spots.append((s + dice.normal(0, 0.09 + 0.2 * left), h + dice.normal(0, 0.09), dice.uniform(0.7, 1.25) * (0.6 + 0.5 * left)))
        s, h, size = np.array(spots).T
        h, u, v = np.abs(h), np.array([along[0], 0, along[1]]), np.array([to[0], 0, to[1]])
        p = np.array(start) + s[:, None] * u + h[:, None] * [0, 1, 0]
        hit = np.full(len(p), np.nan)
        for t in np.arange(0, far, 0.05):
            open_ = np.isnan(hit)
            if not open_.any():
                break
            at = np.where(open_)[0]
            hit[at[stone(p[at] + t * v) < 0]] = t
        ok = ~np.isnan(hit) & (hit > 0.05)
        p = (p + (hit[:, None] - 0.03) * v)[ok]
        n = np.column_stack([stone(p + e) - stone(p - e) for e in np.eye(3) * 0.12])
        n /= np.linalg.norm(n, axis=1)[:, None] + 1e-6
        made += [[round(float(a), 2) for a in (*q, *m, k)] for q, m, k in zip(p, n, size[ok]) if m @ v < 0.1]
        print("ivy", start, len(spots), int(ok.sum()))
    (ROOT / "data/finale/b10_ivy.json").write_text('{"leaves": ' + json.dumps(made, separators=(",", ":")) + "}\n")


def wood_paint(p, n): # Fallen leaves and earth on what is level.
    off = np.abs(p[:, 0] - way_at(p[:, 2])) + 0.7 * noise(p, 1.5, 2, 2)
    grown = bars(p, WOOD, 0.22)
    low = 1 - step(p[:, 1] - wood_ground(p[:, 0], p[:, 2]), 0.25, 0.8)
    return 1 - np.maximum(step(n[:, 1], 0.62, 0.88) * step(grown, -0.03, 0.08), step(n[:, 1], 0.5, 0.75) * low) * (0.85 + 0.15 * (off > 1.0))


def land_paint(p, n): # Grass inside the walls, and thin on the way there.
    x, _, z = p.T
    level = step(n[:, 1], 0.7, 0.9)
    off = np.abs(x) + 0.5 * noise(p, 1.4, 2, 3)
    grass = step(z, 174, 180) * step(off, 1.3, 2.0) + 0.75 * step(z, 137, 150) * step(off, 2.2, 4)
    return 1 - level * np.clip(grass, 0, 1) * (z < 245)


def without_crumbs(name, parts, *more):
    """Leaves out bits of rock that hang in the air, cut off from the rest."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    made = []
    for some in ([q for q in parts if q[0] != "solid"], [q for q in parts if q[0] == "solid"]):
        spots = np.concatenate([q[1] for q in some])
        _, same = np.unique(np.round(spots, 4), axis=0, return_inverse=True)
        starts = np.cumsum([0] + [len(q[1]) for q in some])
        tris = same.reshape(-1)[np.concatenate([q[4] + a for q, a in zip(some, starts)])]
        count = same.max() + 1
        links = coo_matrix((np.ones(len(tris) * 2), (np.r_[tris[:, 0], tris[:, 1]], np.r_[tris[:, 1], tris[:, 2]])), (count, count))
        _, group = connected_components(links, False)
        big = np.bincount(group[tris[:, 0]], minlength=group.max() + 1) > 0.015 * len(tris)
        for q, a in zip(some, starts):
            kept = big[group[same.reshape(-1)[q[4][:, 0] + a]]]
            if kept.any():
                made.append((*q[:4], q[4][kept]))
    return write(name, made, *more)


if __name__ == "__main__":
    import importlib.util
    spec = importlib.util.spec_from_file_location("land_gates", Path(__file__).parent / "gates.py")
    sys.modules["land_gates"] = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(sys.modules["land_gates"])
    ALL = {
        "places": places, # Before the ground that they stand on, which has their shade.
        "ivy": ivy,
        "wood": lambda: carve("b10_wood", wood, ((-25, -4.5, -13), (25, 21, 50)), cell=0.19, keys=WOODS, faces=170000, solid=38000, chunk=10, paint=wood_paint),
        "cliff": lambda: carve("b10_cliff", cliff_front, ((-26, -4.5, 39.5), (26, 23, 54)), cell=0.2, keys=NEAR, faces=50000, solid=9000, chunk=18),
        "pier": lambda: carve("b10_pier", pier, ((-1.9, WATER - 1.5, -10.2), (1.9, -2.3, 0.2)), cell=0.045, faces=30000, solid=300, chunk=1000),
        "gate": lambda: carve("b10_gate", gate, ((-8.2, -2.4, 41.6), (8.2, 13.6, 52.5)), cell=0.085, keys=NEAR, faces=110000, solid=16000, chunk=40),
        "shore": lambda: carve("b10_shore", shore, ((-46, -6.5, 47), (46, 25, 94)), cell=0.34, keys=NEAR, faces=80000, solid=24000, chunk=16, stands=crowds("waiting", "running")),
        "settle": settle, # After `places` and the shore.
        "boat": lambda: carve("b10_boat", boat, ((-1.2, -0.4, -4.1), (1.2, 2.3, 4.1)), cell=0.028, faces=16000, solid=300, chunk=1000),
        "leaf": lambda: carve("b10_leaf", leaf, ((-0.15, -0.15, -0.2), (1.9, 6.4, 0.2)), cell=0.028, faces=9000, solid=300, chunk=1000),
        "stack": lambda: carve("b10_stack", stack, ((-2.6, -1.4, -2.4), (3.4, 5.8, 2.6)), cell=0.07, faces=5000, solid=100, chunk=1000),
        "twigs": twigs,
        "land": lambda: carve("b10_land", land, ((-42, -7, 111), (60, 30, 248)), cell=0.42, keys=FAR, faces=130000, solid=50000, chunk=18, paint=land_paint, stands=crowds("ghosts")),
        "outer": lambda: carve("b10_outer", lambda p: rampart(p, 0), ((-36, -4.5, 138.5), (36, 8, 156)), cell=0.2, keys=FAR, faces=45000, solid=6000, chunk=18),
        "inner": lambda: carve("b10_inner", lambda p: rampart(p, 6), ((-36, -1.5, 171.5), (36, 22, 187)), cell=0.2, keys=FAR, faces=45000, solid=6000, chunk=18),
        "walls": lambda: carve("b10_walls", walls, ((-8.4, -4, 137), (8.4, 22, 177)), cell=0.12, keys=FAR, faces=190000, solid=30000, chunk=9),
        "keep": lambda: carve("b10_keep", keep, ((HOUSE[0] - 12.5, -0.6, HOUSE[1] - 19), (HOUSE[0] + 24.5, 17, HOUSE[1] + 19)), cell=0.14, keys=FAR, faces=130000, solid=26000, chunk=12),
    }
    write = rock.write
    for name in sys.argv[1:] or ALL:
        rock.write = without_crumbs if name in ("land", "cliff") else write
        ALL[name]()
