#!/usr/bin/env python3
"""B18, Cocytus: the well where the giants stand, the cavern round the lake, the broken ice about Lucifer, and the cave at his feet.
See docs/divine_comedy.md.

  tools/finale/land/b18.py [well hall rim cave things]

The bodies come from tools/finale/b18_titans.py, which must have been run before. `things` writes data/finale/b18.json, where
the traitors are.
"""
import json
import sys
from pathlib import Path

import numpy as np
import trimesh
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from b18_places import *
from rock import *

LAKE = [Key(KEY_A, 260, 0.07), Key(KEY_B, 240, 0.09)]
CAVE = [Key(CAVE_A, 62, 0.07), Key(CAVE_B, 30, 0.2)]


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def crags(p, d, high, wide, seed, tall=1.7):
    """Rock that breaks into upright blocks, as Dore cuts it."""
    q = p * [1, 1 / tall, 1]
    return rough(q, d, high, wide, seed, 5)


def shore_height(x, z):
    """The ground from the gate down under the ice."""
    edge = SHORE + 5 * np.sin(x * 0.13 + 1) + 2.0 * np.sin(x * 0.37) + 0.012 * x * x * np.sign(-1)
    return 1.2 - 1.15 * step(-z, 124, 146) - 7.0 * step(edge - z, -1.5, 9)


def cavern(p):
    """The open air of it, as a distance that is negative in the open."""
    x, y, z = p.T
    bowl = (np.sqrt((x / 100) ** 2 + (y / 80) ** 2 + ((z + 225) / 104) ** 2) - 1) * 85
    well = np.maximum(np.hypot(x * 0.92, z + 142) - 30 - 2.0 * np.sin(np.arctan2(z + 142, x) * 5 + y * 0.05) + np.maximum(y - 40, 0) * 0.25, y - 72)
    return np.minimum(bowl, well)


def hall(p):
    x, y, z = p.T
    d = -cavern(p) + 5.0 * noise(p * [1, 0.45, 1], 26, 3, 3)
    d = crags(p, d, 4.5, 15, 7, 2.2)
    # Fangs of ice and stone from the ceiling.
    fang = noise(p * [1, 0.10, 1], 9, 12, 2)
    return d - 3.5 * np.clip(fang - 0.25, 0, 1) * step(y, 20, 50) * 3


def gate_side(p, d):
    return gate_rock(p, d, (GATE[0], GATE[2]), 180, GATE[1], wide=3.6, tall=5.2, deep=5, seed=18)


def well(p):
    x, y, z = p.T
    d = -cavern(p) + 1.6 * noise(p * [1, 0.45, 1], 9, 3, 3)
    d = crags(p, d, 1.5, 4.2, 8, 2.0)
    base = shore_height(x, z)
    path = np.abs(x - way_x(z))
    land = y - base
    lumps = 0.25 + 0.75 * step(path, 1.8, 5)
    land = land - lumps * (0.55 * noise(p, 2.6, 5, 4) + 0.35 * (0.5 - np.abs(noise(p, 1.3, 6, 3)))) + 0.15 * (1 - lumps)
    # Broken rock heaped about the giants' hips.
    for name, (at, yaw) in GIANTS.items():
        r = np.hypot(x - at[0], z - at[2])
        ring = 1.7 * np.exp(-((r - 5.2) / 1.5) ** 2) * (1 + 0.9 * noise(p * [1, 0, 1], 2.2, 14, 2)) * step(path, 1.5, 3.5)
        land = land - ring
    d = np.minimum(d, crags(p, land, 0.35, 1.5, 15, 1.2) * 0.8 + land * 0.2)
    return gate_side(p, d)


SHADES = None


def shades(p):
    """The giants and Lucifer, roughly, for their shadows."""
    d = np.full(len(p), 99.0)
    for name, (at, yaw) in GIANTS.items():
        a = np.radians(yaw)
        way = np.array([np.sin(a), 0, np.cos(a)])
        at = np.array(at)
        if name == "antaeus":
            d = np.minimum(d, tube(p, [at, at + [0, 4, 0] + way * 5, at + way * 11 + [0, 6.5, 0]], (3.6, 3.6, 2.3)))
        else:
            d = np.minimum(d, tube(p, [at, at + [0, 9, 0], at + [0, 11, 0], at + [0, 14.5, 0]], (3.6, 3.9, 2.2, 1.9)))
            d = np.minimum(d, tube(p, [at + [-5, 7.5, 0], at + [5, 7.5, 0]], 1.6))
    return d


BODY = None


def _outline():
    """The place on the ice that each part of Lucifer takes."""
    global BODY
    if BODY is None:
        v = trimesh.load(ROOT / "art/models/finale_rock/b18_lucifer_body.glb").geometry["part"].vertices
        v = v[(v[:, 1] > -1.0) & (v[:, 1] < 1.2)]
        BODY = cKDTree(np.array(v[:, [0, 2]]) + [LUCIFER[0], LUCIFER[2]])
    return BODY


def mouth_at(p, at, yaw, y=0.0):
    """A place seen from a mouth of the shaft: x along the hide, and z toward it."""
    a = np.radians(yaw)
    w = np.array([np.sin(a), np.cos(a)]) # Out from the body.
    qx, qz = p[:, 0] - at[0], p[:, 2] - at[2]
    return qx * -w[1] + qz * w[0], p[:, 1] - at[1], -(qx * w[0] + qz * w[1])


def bore(p, at, yaw):
    x, y, z = mouth_at(p, at, yaw)
    return (np.hypot(x / 1.72, (z + 0.42) / 1.5) - 1) * 1.5


def rim(p):
    """Ice that broke and froze again about him."""
    x, y, z = p.T
    flat = p[:, [0, 2]]
    far = _outline().query(flat, distance_upper_bound=12)[0]
    far = np.minimum(far, 12)
    hole = bore(p, MOUTH_AT, MOUTH_YAW)
    path = np.abs(x - way_x(z)) + 9 * (z < -243.5)
    clear = step(path, 1.0, 2.8) * step(hole, 0.7, 2.6)
    near = np.exp(-(far / 2.6) ** 2) + 0.35 * np.exp(-(far / 7) ** 2)
    # Slabs, each at its own height and lean.
    q = p * [1, 0, 1] + 0.5 * np.column_stack([noise(p, 2, 31, 2), 0 * x, noise(p, 2, 32, 2)])
    cell = 1.9
    i0 = np.floor(q[:, [0, 2]] / cell)
    best, second, tilt = np.full(len(p), 9.0), np.full(len(p), 9.0), np.zeros(len(p))
    from rock import _hash
    for dx in (-1, 0, 1):
        for dz in (-1, 0, 1):
            i = np.column_stack([i0[:, 0] + dx, 0 * x, i0[:, 1] + dz]).astype(np.int64)
            c = (i[:, [0, 2]] + 0.15 + 0.7 * np.column_stack([_hash(i, 1), _hash(i, 2)])) * cell
            off = q[:, [0, 2]] - c
            r = np.hypot(*off.T)
            lean = (_hash(i, 3) - 0.5) * off[:, 0] * 1.5 + (_hash(i, 4) - 0.5) * off[:, 1] * 1.5 + _hash(i, 5) * 1.3
            closer = r < best
            second = np.where(closer, best, np.minimum(second, r))
            tilt = np.where(closer, lean, tilt)
            best = np.where(closer, r, best)
    high = -0.35 + near * clear * (0.55 + tilt * 1.6) + 0.14 * np.exp(-(np.maximum(hole, 0) / 0.5) ** 2) * 2.6 * (0.55 + 0.45 * noise(p, 0.7, 6, 2))
    high = high - 0.5 * np.clip(1 - (second - best) / 0.22, 0, 1) * near * clear
    d = (y - high) * 0.6
    d = np.maximum(d, -2.6 - y)
    d = rough(p, d, 0.07, 0.6, 9, 3)
    return np.maximum(d, -hole)


# The cave at his feet.

def cab(p):
    return np.minimum(box(p, (-2.05, -0.05, -1.55), (2.05, 3.0, 1.36)), box(p, (-0.95, 0.0, 1.0), (0.95, 2.62, 5), 0.0))


def brook_at(p):
    """How far from the middle of the brook."""
    return np.minimum(tube(p * [1, 0, 1], [(x, 0, z) for x, z in BROOK], 0.0), np.hypot(p[:, 0] - POOL[0], p[:, 2] - POOL[1]) - POOL[2] + 0.9)


def cave(p):
    x, y, z = p.T
    # Broad below, and drawn together upward round the opening, which leans to the north.
    t = np.clip(y / 47, 0, 1.2)
    cx, cz = 3.0 * t ** 1.2, 17 - 8.0 * t ** 1.4
    r = np.interp(y, [-3, 0, 6, 14, 26, 36, 43, 48, 60], [19.5, 20.5, 21.5, 20, 15.5, 9.5, 4.6, 3.1, 3.4])
    a = np.arctan2(z - cz, x - cx)
    open_ = r + 1.3 * np.sin(a * 3 + 1 + y * 0.06) * step(-y, -40, -20) + 0.7 * np.sin(a * 7 + y * 0.12) * step(-y, -40, -20) - np.hypot((x - cx) * 1.02, (z - cz) * 0.88)
    d = crags(p, open_ * 0.9, 1.9, 6.5, 41, 2.6)
    # Ribs that run up to the light.
    d = d - 0.8 * np.clip(0.5 - np.abs(noise(p * [1, 0.12, 1], 5, 44, 3)) * 2.2, 0, 1) * step(-y, -44, -30)
    # The rock about the elevator.
    front = 2.35 + 0.25 * noise(p, 1.5, 4, 2)
    mass = np.maximum(np.maximum(np.abs(x) - 3.6 - 0.5 * noise(p, 2, 5, 2) + 0.18 * y, z - front + 0.10 * y), y - 8.5 - 2.5 * noise(p * [1, 0, 1], 2.2, 6, 3) + 0.5 * np.abs(x))
    for half, back in ((1.38, 1.95), (1.0, 0.0)):
        arch = np.where(y > 1.7, np.hypot(x, y - 1.7), np.abs(x)) - half
        mass = np.maximum(mass, -np.maximum(arch, back - z))
    d = np.minimum(d, crags(p, mass, 0.34, 1.6, 47, 1.8))
    # A smooth place over the arch, for the last line of the canto.
    d = np.maximum(np.minimum(d, rough(p, box(p, (-2.0, 3.1, 0.0), (2.0, 4.2, 2.3), 0.06), 0.04, 0.8, 49, 3)), -box(p, (-1.85, 3.2, 2.18), (1.85, 4.1, 5.0)))
    # The ground, with the bed of the brook in it, and a crack about his thighs.
    path = np.minimum(tube(p * [1, 0, 1], [(0, 0, 3), (0.5, 0, 12), (0, 0, 22), (-0.5, 0, 29)], 0.0), 9)
    brook = brook_at(p)
    ground = 0.02 + step(path, 1.4, 5) * (0.35 * noise(p * [1, 0, 1], 3.5, 48, 4) + 0.18) - 0.62 * np.exp(-(np.maximum(brook, 0) / 0.95) ** 2) * (0.45 + 0.55 * step(path, 0.5, 2.0))
    ground = ground + 0.6 * step(open_, 3.0, 0.0)
    lx, lz = x - LEGS_AT[0], z - LEGS_AT[2]
    legs = np.hypot(lx / 5.0, lz / 2.4) - 1
    hole = bore(p, OUT_AT, 180)
    ground = ground + 1.1 * np.exp(-((legs - 0.42) / 0.22) ** 2) * (0.7 + noise(p, 1.6, 51, 3)) * step(hole, 0.4, 2.2) * step(path, 1.0, 2.4)
    land = y - ground
    d = np.minimum(d, rough(p, land, 0.12, 0.9, 52, 4) * step(path, 0.8, 2.0) + (land - 0.03 * noise(p, 0.8, 53, 3)) * (1 - step(path, 0.8, 2.0)))
    # Fallen blocks.
    for i, (bx, bz, s) in enumerate(((8.5, 8.0, 1.5), (-7, 17.5, 1.7), (11, 27, 2.2), (-13, 24, 2.6), (6.2, 26.5, 0.9), (-4.6, 5.6, 0.8), (14.5, 13, 1.8), (-9.5, 11.8, 0.7))):
        q = (p - [bx, 0.1 * s, bz]) @ np.array([[np.cos(i), 0.2, np.sin(i)], [0, 1, 0.25], [-np.sin(i), 0.1, np.cos(i)]])
        d = np.minimum(d, crags(p, box(q, (-s, -s, -s * 0.8), (s, s * 0.8, s * 0.7), 0.25), 0.25 * s ** 0.5, 1.1, 60 + i, 1.2))
    d = np.maximum(d, -np.maximum(legs * 2.4, y - 26))
    d = np.maximum(d, -np.maximum(hole, y - 6))
    return np.maximum(d, -cab(p))


def legs_shade(p):
    at = np.array(LEGS_AT)
    return np.minimum(tube(p, [at + [-1.8, 0, 0], at + [-6, 12.5, -2.2], at + [-6.5, 23, 2.2], at + [-7, 24, -2]], (2.3, 1.7, 0.8, 0.7)), tube(p, [at + [1.8, 0, 0], at + [5.7, 13, -0.2], at + [7.3, 23, 5], at + [8.5, 25, 0]], (2.3, 1.7, 0.8, 0.7)))


def snow(p, n):
    """0 where snow lies: level places, and drifts against the foot of the walls."""
    return 1 - step(n[:, 1] + 0.22 * noise(p, 2.4, 71, 3), 0.62, 0.86)


def things():
    """Who is in the ice: [figure, x, y, z, yaw, size] each, and those that are only seen through it."""
    dice = np.random.default_rng(32)
    out, sunk = [], []
    taken = [(p[0], p[2]) for p in (MOUTH_AT,)]
    outline = _outline()

    def room(x, z, apart):
        return all(np.hypot(x - a, z - b) > apart for a, b in taken) and outline.query([x, z])[0] > 3.0

    set_ = {"brothers": (-3.4, -171.5), "bocca": (3.6, -183.5), "ugolino": (-3.3, -196.0), "alberigo": (3.1, -211.5)}
    taken += list(set_.values())
    for _ in range(6000):
        z = dice.uniform(-222, -156)
        wide = 30
        x = dice.normal(0, 11) + way_x(z)
        off = abs(x - way_x(z))
        if off < 1.7 or abs(x) > wide or not room(x, z, 2.3) or len(out) > 105 or np.hypot(x - 1, z + 160) < 7 or np.hypot(x + 9, z + 150) < 6:
            continue
        if z > -181:
            kind = ["b18_bent", "b18_bent", "b18_turned"][dice.integers(3)]
        elif z > -201:
            kind = ["b18_turned", "b18_bocca", "b18_bent"][dice.integers(3)]
        else:
            kind = "b18_reversed"
        taken.append((x, z))
        out.append([kind, round(x, 2), round(float(dice.uniform(-0.09, 0.03)), 3), round(z, 2), round(float(dice.uniform(0, 360)), 1), round(float(dice.uniform(0.95, 1.12)), 3)])
    under = []
    for _ in range(30000):
        z = dice.uniform(-238, -153)
        x = dice.normal(0, 17) + way_x(z)
        deep = 0.25 + dice.exponential(1.3)
        if abs(x) > 48 or deep > 6 or len(sunk) >= 620 or outline.query([x, z])[0] < 2.2 or np.hypot(x - MOUTH_AT[0], z - MOUTH_AT[2]) < 4 or shore_height(np.array([x]), np.array([z]))[0] > -3.5:
            continue
        if any((x - a) ** 2 + (z - b) ** 2 + 2.0 * (deep - c) ** 2 < 2.6 for a, b, c in under):
            continue
        flat = ["b18_prone", "b18_supine", "b18_curled", "b18_bow"]
        tall = ["b18_erect", "b18_headlong", "b18_under"]
        kind = (flat if dice.random() < 0.58 else tall)[0]
        kind = dice.choice(flat if dice.random() < 0.58 else tall)
        height = {"b18_prone": 0.35, "b18_supine": 0.75, "b18_curled": 1.1, "b18_bow": 1.1, "b18_erect": 1.8, "b18_headlong": 1.85, "b18_under": 2.05}[str(kind)]
        if kind == "b18_under":
            deep = 0.08 + deep * 0.3
        under.append((x, z, deep))
        size = dice.uniform(0.95, 1.2)
        sunk.append([str(kind), round(x, 2), round(-deep - height * size, 2), round(z, 2), round(float(dice.uniform(0, 360)), 1), round(float(size), 3)])
    path = ROOT / "data/finale/b18.json"
    path.write_text(json.dumps({"out": out, "sunk": sunk, "set": set_, "far_giants": FAR_GIANTS, "giants": {k: [*at, yaw] for k, (at, yaw) in GIANTS.items()},
                                "lucifer": LUCIFER, "legs": LEGS_AT, "mouth": [*MOUTH_AT, MOUTH_YAW], "out_at": OUT_AT, "deep": DEEP, "brook": BROOK, "pool": POOL,
                                "gate": GATE, "way": WAY, "opening": CAVE_A}, separators=(",", ":")) + "\n")
    print(f"b18.json: {len(out)} above, {len(sunk)} below")


MAKE = {
    "well": lambda: carve("b18_well", lambda p: np.maximum(well(p), p[:, 1] - 26), ((-38, -4, -170), (38, 26, -112)), cell=0.4, keys=LAKE, faces=130000, paint=snow, stands=shades, chunk=22),
    "hall": lambda: carve("b18_hall", lambda p: np.minimum(hall(p), 99) + np.where((p[:, 2] > -163) & (np.abs(p[:, 0]) < 36) & (p[:, 1] < 24), 6, 0), ((-112, -3, -338), (112, 88, -100)), cell=1.25, keys=LAKE, faces=90000, solid=9000, paint=snow, chunk=60),
    "rim": lambda: carve("b18_rim", rim, ((-27, -2.4, -262), (27, 3.4, -217)), cell=0.17, keys=LAKE, faces=90000, chunk=18),
    "cave": lambda: carve("b18_cave", cave, ((-26, -3.0, -9), (27, 52, 46)), cell=0.3, keys=CAVE, faces=150000, solid=40000, stands=legs_shade, chunk=18),
    "things": things,
}

if __name__ == "__main__":
    for name in sys.argv[1:] or MAKE:
        MAKE[name]()
