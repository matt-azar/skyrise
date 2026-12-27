#!/usr/bin/env python3
"""B16, violence: a river, a wood and a desert in rings round an abyss. See docs/divine_comedy.md.

  land/b16.py            The land, and where everybody stands (data/finale/b16.json)
  land/b16.py --people   Only where they stand
  land/b16.py --rough    Quickly, to try things

All rings are round MIDDLE, the middle of the abyss. `r` is the distance from it.
"""
import base64
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *
from rock import _hash, _march as march

MIDDLE = -108.0       # Its z. These are also in b16_plan.gd and b16_fire.gdshaderinc.
ABYSS = 46.0
SAND, WOOD, RIVER, SCREE = 98.0, 105.0, (119.0, 135.0), 137.5
TOP = 18.0            # Where the player comes in, and at which z.
IN_Z = 60.4
FORD = 1.0
SHELF = -128.0        # The landing below, and where its gate stands.
GATE_Z = -66.0
SHELF_X = -6.0
FOOT = ((-18.2, -151, -82), (6.2, -98.5, -56)) # The cliff and the landing round that gate.
END = -178.0          # Where the cliff ends, too far down to be seen past the edge of the landing.
PERCH = (4.7, 53.0, 17.1)
KEYS = [Key((0, 46, -112), 260, 0.16), Key((0, 3.0, 19), 46, 0.3)]
DEEP_KEYS = [Key((0, 60, -112), 330, 0.2), Key((0, -196, -112), 200, 0.35)]


def smooth(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def bend(z):
    """The dike and the brook beside it are not quite straight."""
    return 1.1 * np.sin((z + 10) * 0.085) * smooth(-z, 8, 20) * smooth(z, -64, -50)


def through(z):
    """Where one can walk between the trees."""
    return FORD - 3.6 * np.sin(np.pi * np.clip((11 - z) / 20, 0, 1)) ** 2


def down(z):
    """The way down the fallen rocks."""
    t = np.clip((IN_Z - 3 - z) / 30, 0, 1)
    return FORD * t - 4.6 * np.sin(2 * np.pi * t) * (1 - 0.35 * t)


def flat_noise(x, z, wide, seed, octaves=3):
    return noise(np.column_stack([x, np.zeros_like(x), z]), wide, seed, octaves)


def blocks(x, z, wide, seed, joint=0.09, deep=1.1):
    """Broken slabs: a height for each cell of an uneven net, tilted, from -1 to 1. A joint narrower than the carving's cell comes out in tatters."""
    best, second, height = np.full(len(x), 1e9), np.full(len(x), 1e9), np.zeros(len(x))
    ix, iz = np.floor(x / wide).astype(np.int64), np.floor(z / wide).astype(np.int64)
    for dx in (-1, 0, 1):
        for dz in (-1, 0, 1):
            c = np.column_stack([ix + dx, np.zeros_like(ix), iz + dz])
            a, b, h, t, s = (_hash(c, seed + k) for k in range(5))
            px, pz = x / wide - (c[:, 0] + a), z / wide - (c[:, 2] + b)
            far = np.hypot(px, pz)
            up = h * 2 - 1 + (px * (t - 0.5) + pz * (s - 0.5)) * 1.5
            near = far < best
            second = np.where(near, best, np.minimum(second, far))
            height = np.where(near, up, height)
            best = np.minimum(best, far)
    return height - deep * np.exp(-((second - best) / joint) ** 2)


def ground(x, z):
    r = np.hypot(x, z - MIDDLE)
    u = x - bend(z)
    # The sand, in drifts that run across the way.
    dunes = -2.2 + 0.62 * flat_noise(x + 0.5 * z, z * 1.6, 17, 3, 2) + 0.28 * np.abs(np.sin((z * 0.32 + x * 0.11) + 2.2 * flat_noise(x, z, 13, 8, 2))) + 0.05 * flat_noise(x, z, 1.7, 5, 2)
    trodden = -0.35 * np.exp(-((r - 72 - 4 * np.sin(x * 0.08)) / 1.6) ** 2) # Where they run, round and round.
    g = dunes + trodden
    # The stone margin of the abyss.
    rim = -1.55 + 0.16 * blocks(x, z, 2.3, 61)
    g = g + (rim - g) * (1 - smooth(r, ABYSS + 2.6, ABYSS + 5.2))
    # The wood.
    wood = 0.42 * flat_noise(x, z, 4.4, 21, 3) + 0.12 * flat_noise(x, z, 1.1, 22, 2)
    way = np.abs(x - through(z))
    wood = wood * (0.25 + 0.75 * smooth(way, 0.9, 2.6))
    g = g + (wood - g) * smooth(r, SAND, WOOD)
    # The river and its banks.
    bed = -2.05 + 0.2 * flat_noise(x, z, 3.5, 31, 2)
    bed = bed + (-0.98 + 0.07 * blocks(x, z, 1.3, 33) - bed) * (1 - smooth(np.abs(x - FORD), 1.9, 4.7))
    wander = 0.9 * flat_noise(x, z, 9, 35, 2)
    inside = np.minimum(r - RIVER[0] + wander, RIVER[1] - r + wander)
    g = np.where(r > WOOD, g + (bed - g) * smooth(inside, -1.3, 1.3), g)
    # The fallen rocks.
    t = np.clip((r - SCREE) / (IN_Z - 1.6 - MIDDLE - SCREE), 0, 1)
    side = np.abs(x - down(z))
    loose = (1.35 * blocks(x, z, 3.7, 41) + 0.55 * blocks(x, z, 1.5, 47)) * smooth(side, 1.3, 3.6) * smooth(r, SCREE - 1, SCREE + 5) + (0.035 + 0.07 * smooth(side, 0.9, 1.8)) * blocks(x, z, 0.9, 43)
    hill = 0.2 + (TOP - 0.2) * t + loose * (1 - 0.8 * smooth(t, 0.93, 1.0) * (side < 4)) + 5 * smooth(np.abs(x), 14, 40) * t
    g = np.where(r > RIVER[1] - 1, g + (hill - g) * smooth(r, SCREE - 2.0, SCREE + 0.6), g)
    # A block on which the Minotaur waits.
    spur = np.hypot((x - PERCH[0]) * 0.9, z - PERCH[1])
    g = np.where(r > SCREE, np.maximum(g, PERCH[2] + 0.12 * blocks(x, z, 1.1, 53) - 2.4 * np.maximum(spur + 0.35 * blocks(x + 3, z, 1.5, 54) - 1.75, 0) + 0.35 * blocks(x, z, 0.8, 55) * smooth(spur, 2.0, 2.8)), g)
    # The dikes, with the brook between them.
    run = (z < 14) & (r > ABYSS - 12)
    climb = np.max([np.exp(-((z - at) / 3.4) ** 4) for at in (-19, -36, -53)], axis=0)
    steep = 2.4 + (0.6 - 2.4) * climb
    out = np.maximum(-0.75 - u, np.maximum(u - 7.25, 0))
    dike = -0.3 - np.maximum(out, 0) * steep + 0.03 * blocks(x, z, 1.1, 51)
    here = run & (r < WOOD)
    g = np.where(here, np.maximum(g, dike), g)
    half = 0.95 + 0.3 * smooth(-z, 4, 10)
    brook = np.abs(u - 4.1) - half
    g = np.where(run, np.minimum(g, np.maximum(-1.35, -1.35 + 3.2 * brook)), g)
    return g, r, u


def tongue(p):
    """The last ledge: the dike goes on over the edge."""
    x, y, z = p.T
    end = MIDDLE + ABYSS - 4.35
    wide = 1.75 + 0.3 * np.sin(z * 1.7) - 0.65 * smooth(-z, -end - 3.4, -end)
    thick = -0.3 - y - 1.3 - 0.75 * np.maximum(z - end, 0)
    d = np.maximum(np.maximum(np.abs(x - 0.95) - wide, end - z), np.maximum(y + 0.3, thick))
    return np.maximum(d, z - (MIDDLE + ABYSS + 5))


def pipes(x, y, z):
    """Basalt, which stands in columns, each broken off at its own heights."""
    column_ = np.floor(x / 1.45 + 0.35 * np.sin(z * 0.9))
    tier = np.floor((y + 5.0 * _hash(np.column_stack([column_, 0 * x, 0 * x]).astype(np.int64), 5)) / 5.2)
    return blocks(x + 0.2 * np.sin(y * 0.21), tier * 23.7 + z * 0.4, 1.45, 63, 0.24, 0.6)


def at_foot(x, y, z):
    """1 where the cliff comes forward round the gate at its foot. All of it is inside FOOT, which is carved finer."""
    return (1 - smooth(np.abs(x - SHELF_X), 5.5, 11.5)) * smooth(-y, 100, 116) * (1 - smooth(-y, 138, 149)) * (z > MIDDLE)


def abyss(p):
    """How far inside the shaft a point is: positive in the open."""
    x, y, z = p.T
    r = np.hypot(x, z - MIDDLE)
    # Turned out of line with the net of the noise, which shows on a round wall.
    q = np.column_stack([x * 0.8 + z * 0.6, y * 0.06, z * 0.8 - x * 0.6])
    deep = smooth(-y, 2, 24)
    # Buttresses that go down into the dark, with clefts between them.
    ridge = 1 - np.abs(noise(q + [0, 0, 31], 13, 74, 2)) * 2.6
    cleft = np.abs(noise(q + [9, 0, 5], 21, 77, 2))
    # Beds of harder stone stand out, and each is broken off somewhere.
    level_ = (y + 0.22 * x + 9 * noise(q, 34, 75, 2)) / 19
    share = level_ - np.floor(level_)
    bed = share ** 3 * (1 - smooth(share, 0.93, 1.0)) * smooth(noise(np.column_stack([q[:, 0], np.floor(level_) * 40, q[:, 2]]), 15, 76, 2), -0.12, 0.10)
    wall = ABYSS + deep * (7.0 - 5.5 * np.clip(ridge, 0, 1) + 5.5 * (1 - smooth(cleft, 0.0, 0.12)) - 5.0 * bed + 1.6 * noise(q, 8, 71, 2)) + 0.5 * noise(q, 4.5, 72, 2)
    wall = wall + deep * 1.8 * np.exp(-((x - 4.2) / 3.4) ** 2) * (z > MIDDLE) # The gully behind the fall.
    foot = at_foot(x, y, z)
    near = 44.0 + 0.7 * noise(q, 6, 78, 3) - 1.7 * pipes(x, y, z) - 0.55 * smooth(np.abs(x - SHELF_X), 3.0, 8.0)
    wall = wall + (near - wall) * foot
    wall = np.maximum(wall, ABYSS - 3.2)
    return wall - r


def vault(p):
    x, y, z = p.T
    e = np.sqrt((x / 68) ** 2 + ((z + 46) / 116) ** 2)
    return (1 - e) * 68 + np.maximum(y - 6, 0) * 0.12


def place(p):
    x, y, z = p.T
    g, r, u = ground(x, z)
    d = np.maximum(y - g, rough(p, abyss(p), 0.9, 4.0, 81, 3, beds=2.2))
    d = np.minimum(d, rough(p, tongue(p), 0.12, 1.2, 83, 3))
    walls = rough(p, vault(p), 3.6, 11.0, 91, 4, beds=5.0)
    crown = 21 + 12 * flat_noise(x, z, 24, 93, 3)
    d = np.minimum(d, np.maximum(walls, (y - crown) * 0.6))
    d = gate_rock(p, d, (0, IN_Z), 180, TOP, wide=3.8, tall=6.4, deep=5, seed=2)
    # Flat where one comes in.
    d = np.where((np.abs(x) < 1.6) & (z > IN_Z - 2.2) & (z < IN_Z) & (y < TOP + 2.4) & (y > TOP - 1), np.minimum(np.maximum(d, y - TOP), y - TOP + 0.02 * noise(p, 0.8, 5, 2)), d)
    return d


def shelf(p):
    x, y, z = p.T
    x = x - SHELF_X
    wide = 7.6 + 0.5 * np.sin(z * 0.9)
    end = MIDDLE + ABYSS - 14.5 + 0.7 * np.sin(x * 0.8)
    under_ = SHELF - y - 2.2 - 1.15 * np.maximum(z - end, 0)
    d = rough(p, np.maximum(np.maximum(np.abs(x) - wide, end - z), np.maximum(y - SHELF, under_)), 0.7, 3.0, 85, 4, beds=1.6)
    flat = np.maximum(y - SHELF - 0.05 * noise(p, 1.2, 86, 2), np.maximum(np.abs(x) - wide + 0.8, end + 0.8 - z))
    return np.where(y > SHELF - 1, np.where((np.abs(x) < wide - 0.8) & (z > end + 0.8), y - SHELF - 0.05 * noise(p, 1.2, 86, 2), np.maximum(d, y - SHELF)), np.minimum(d, flat + 0.5))


def below(p):
    x, y, z = p.T
    turned_ = np.column_stack([x * 0.8 + z * 0.6, y * 0.94 + x * 0.34, z * 0.8 - x * 0.6])
    d = abyss(p)
    foot = at_foot(x, y, z)
    d = rough(turned_, d, 2.2, 7.0, 81, 4) * (1 - foot) + rough(turned_, d, 0.35, 1.7, 82, 3) * foot
    d = np.minimum(d, shelf(p))
    d = gate_rock(p, d, (SHELF_X, GATE_Z), 180, SHELF, wide=2.9, tall=4.6, deep=6, seed=7)
    d = np.maximum(d, -(y - END + 3 * noise(p * [1, 0, 1], 9, 88, 2)))
    return d


def paint(p, n):
    """0 where sand lies, 1 for rock."""
    x, y, z = p.T
    r = np.hypot(x, z - MIDDLE)
    u = x - bend(z)
    sand = (1 - smooth(r + 2.5 * flat_noise(x, z, 4, 95, 2), SAND - 1, SAND + 5)) * smooth(r, ABYSS + 2.4, ABYSS + 4.6) * smooth(n[:, 1], 0.55, 0.8) * (y < 1.5)
    stone = (u > -0.95) & (u < 7.4) & (y > -0.75) & (y < 0.3)
    drift = smooth(flat_noise(x, z, 2.1, 97, 3), 0.12, 0.4) * 0.8
    sand = np.where(stone, sand * drift, sand)
    return 1 - sand


def height(points, where=place, low=-3.4, high=24.0):
    x, z = np.array(points, float).T
    low, high = np.full(len(x), low), np.full(len(x), high)
    ground_ = ground(x, z)[0]
    low, high = np.maximum(low, ground_ - 1.5), np.minimum(high, ground_ + 1.5)
    for _ in range(16):
        middle = (low + high) / 2
        solid = where(np.column_stack([x, middle, z])) < 0
        low, high = np.where(solid, middle, low), np.where(solid, high, middle)
    return low


def lights(points):
    p = np.array(points, float)
    result = []
    for key in KEYS:
        way = np.array(key.at, float) - p
        far = np.linalg.norm(way, axis=1)
        result.append(march(place, p, way / far[:, None], np.minimum(far - 0.4, 110), key.size))
    return np.column_stack(result)


# Who is where: kind, x, z, yaw (0 looks south, 90 east), size. In the river also how far down they stand.
NEAR_WAY = 1.55
HAND_PLACED = {
    "minotaur": [(4.7, 52.8, -78, 1.25)],
    "centaur_bow": [(5.8, 9.9, -12, 1.0), (-13.5, 8.6, 62, 1.02), (24.0, 6.6, -60, 1.0)],
    "centaur_chiron": [(-4.9, 9.9, 28, 1.06)],
    "centaur_stand": [(12.0, 9.2, 30, 1.0), (-25.0, 6.0, 30, 1.0)],
    "brunetto": [(-2.55, -27.2, 78, 1.05)],
    "capaneus": [(-8.2, -40.5, 40, 1.25)],
    "usurer": [(-6.0, -58.6, 25, 1.06), (-7.9, -59.4, 5, 1.06), (-9.9, -59.4, -15, 1.06)],
    "wheel_a": [(12.6, -31.0, 160, 1.05)], "wheel_b": [(14.6, -33.2, 40, 1.05)], "wheel_c": [(11.7, -33.8, -80, 1.05)],
    "guide": [(2.35, -60.6, 200, 1.04)],
}
# The ground under these is uneven, so they sit a little lower than its middle, in meters.
LOWER = {"usurer": 0.14, "capaneus": 0.2}
# These step back from the water, so that their front hooves are on the bank. Moving them above would plant the whole wood anew.
BACK = {(5.8, 9.9): 0.6, (-4.9, 9.9): 0.6, (12.0, 9.2): 0.6}
TREES = [(-3.7, 6.3, 60, 0), (0.1, 0.5, -70, 1), (-5.4, -0.4, 80, 2), (1.2, 4.6, -30, 3), (-3.9, -5.6, 40, 1), (1.3, -5.0, -60, 2), (6.6, 4.4, -80, 0), (7.4, -3.0, -90, 3), (-6.8, 4.2, 70, 3)]


def scatter(dice, count, test, apart, low=(-60, -100), high=(60, 40), have=()):
    spots, tries = [tuple(s) for s in have], 0
    begin = len(spots)
    while len(spots) - begin < count and tries < count * 400:
        tries += 1
        x, z = dice.uniform(low, high)
        if not test(x, z) or any((x - a) ** 2 + (z - b) ** 2 < apart ** 2 for a, b in spots):
            continue
        spots.append((x, z))
    return spots[begin:]


def people():
    dice = np.random.default_rng(16)
    made = {}
    ring = lambda x, z: np.hypot(x, z - MIDDLE)
    inside = lambda x, z: vault(np.array([[x, 0.0, z]]))[0]

    def put(kind, x, z, yaw, size, sink=0.0):
        made.setdefault(kind, []).append([x, z, yaw, size, sink])

    for kind, rows in HAND_PLACED.items():
        for x, z, yaw, size in rows:
            back, a = BACK.get((x, z), 0.0), np.radians(yaw)
            put(kind, x - back * np.sin(a), z - back * np.cos(a), yaw, size)
    # Trees.
    for x, z, yaw, kind in TREES:
        put(f"tree_{kind}", x, z, yaw, dice.uniform(0.95, 1.08))
    have = [(x, z) for x, z, *_ in TREES] + [(x, z) for kind in ("centaur_bow", "centaur_chiron", "centaur_stand") for x, z, *_ in HAND_PLACED[kind]]
    grows = lambda x, z: 101.5 < ring(x, z) < 116.3 and inside(x, z) > 2 and abs(x - through(z)) > NEAR_WAY + 0.5 and abs(x - bend(z) - 4.1) > 2.0
    for i, (x, z) in enumerate(scatter(dice, 118, grows, 2.7, (-62, -90), (62, 11), have)):
        put(f"tree_{i % 4}", x, z, dice.uniform(0, 360), dice.uniform(0.85, 1.2))
    # In the river, deeper toward the middle: to the brows, the throat, the breast and the feet.
    boils = lambda x, z: 120.5 < ring(x, z) < 133.5 and abs(x - FORD) > 3.3 and inside(x, z) > 2
    for x, z in scatter(dice, 104, boils, 1.35, (-58, -20), (58, 28)):
        deep = min(ring(x, z) - 119, 135 - ring(x, z)) / 8
        put(f"boil_{'abcd'[dice.integers(4)]}", x, z, dice.uniform(0, 360) if abs(x) > 14 else np.degrees(np.arctan2(FORD - x, 24 - z)) + dice.uniform(-60, 60), dice.uniform(0.98, 1.12), 0.45 + 1.05 * min(deep * 1.15, 1) + dice.uniform(-0.12, 0.1))
    # On the sand.
    clear = lambda x, z: not -3.4 < x - bend(z) < 9.6
    taken = [(x, z) for kind in ("brunetto", "capaneus", "usurer", "wheel_a", "wheel_b", "wheel_c") for x, z, *_ in HAND_PLACED[kind]]
    dry = lambda x, z: 52 < ring(x, z) < 96 and clear(x, z) and inside(x, z) > 3
    runs = lambda x, z: abs(ring(x, z) - 72 - 4 * np.sin(x * 0.08)) < 3.0 and clear(x, z) and inside(x, z) > 3
    for i, (x, z) in enumerate(scatter(dice, 54, runs, 2.4, (-62, -120), (62, -12), taken)):
        put(f"run_{'abc'[i % 3]}", x, z, np.degrees(np.arctan2(x, z - MIDDLE)) + 90 + dice.uniform(-14, 14), dice.uniform(0.95, 1.08))
    lie = scatter(dice, 40, dry, 3.2, (-60, -120), (60, -12), taken)
    for i, (x, z) in enumerate(lie):
        put(f"lie_{'ab'[i % 2]}", x, z, dice.uniform(0, 360), dice.uniform(0.95, 1.08))
    for i, (x, z) in enumerate(scatter(dice, 46, dry, 2.6, (-60, -120), (60, -12), taken + lie)):
        put(f"sit_{'ab'[i % 2]}", x, z, dice.uniform(0, 360), dice.uniform(0.95, 1.08))
    rows = [(kind, *row) for kind, all_ in made.items() for row in all_]
    at = np.array([[r[1], r[2]] for r in rows])
    y = height(at)
    tall = np.array([{"lie": 0.35, "sit": 0.7, "tre": 2.2, "boi": 1.6, "cen": 1.6, "min": 0.8}.get(r[0][:3], 1.1) for r in rows])
    seen = lights(np.column_stack([at[:, 0], y + tall, at[:, 1]]))
    result = {}
    for (kind, x, z, yaw, size, sink), h, s in zip(rows, y, seen):
        if kind.startswith("boil"): # By the water, not by the bed.
            h = max(-0.72 - sink, h - 0.5)
        h -= LOWER.get(kind, 0.0)
        result.setdefault(kind, []).append([round(float(v), 3) for v in (x, h, z, yaw, size, *s)])
    return result


def loose():
    """Stones on the way down that move under whoever steps on them: x, y, z, how steep it is there, yaw, size."""
    z = np.array([50.6, 46.2, 41.0, 37.4, 33.2])
    x = down(z) + np.array([0.3, -0.35, 0.25, -0.3, 0.2])
    y = [height(np.column_stack([x + a, z + b])) for a, b in ((0, 0), (0, 0.4), (0, -0.4), (0.4, 0), (-0.4, 0))]
    steep = np.degrees(np.arctan2(y[1] - y[2], 0.8))
    across = np.degrees(np.arctan2(y[3] - y[4], 0.8))
    high = np.mean(y, axis=0)
    return [[round(float(v), 3) for v in row] for row in zip(x, high, z, steep, across, (20, 150, -60, 95, 200), (0.66, 0.55, 0.72, 0.52, 0.62))]


def turned(p, x, y, z, yaw, size):
    """A place on something that stands there."""
    a = np.radians(yaw)
    px, py, pz = np.array(p) * size
    return x + px * np.cos(a) + pz * np.sin(a), y + py, z - px * np.sin(a) + pz * np.cos(a)


def perched(crowds):
    """The harpies, on the arms of the trees nearest the way. Also the twig, on the one arm that can be reached."""
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
    import b16_beasts as beasts
    arms = []
    for how in beasts.TREES:
        at = beasts.person(how["pose"], 1.36, (0, 1.5, 0), **how["body"])[1]
        arms.append({side: (at[f"lowerarm01.{side}"], at[f"wrist.{side}"]) for side in "LR"})
    dice = np.random.default_rng(61)
    rows, near = [], []
    for kind in range(4):
        for row in crowds[f"tree_{kind}"]:
            x, y, z = row[:3]
            far = abs(x - through(z))
            if far < 17 and not (abs(x - 0.1) < 0.2 and abs(z - 0.5) < 0.2):
                near.append((far + dice.uniform(0, 9), kind, row))
    for i, (_, kind, row) in enumerate(sorted(near, key=lambda n: n[0])[:9]):
        a, b = max(arms[kind].values(), key=lambda arm: -abs(arm[1][1] - arm[0][1])) # The arm that is most level.
        t = 0.25
        x, y, z = turned(a * (1 - t) + b * t + [0, 0.1, 0], *row[:5])
        yaw = np.degrees(np.arctan2(through(z) - x, z + 3 - z)) + dice.uniform(-25, 25)
        rows.append((f"harpy_{'ab'[i % 3 == 1]}", x, y, z, yaw, dice.uniform(0.9, 1.05)))
    seen = lights([(x, y + 0.7, z) for _, x, y, z, *_ in rows])
    for (kind, *row), s in zip(rows, seen):
        crowds.setdefault(kind, []).append([round(float(v), 3) for v in (*row, *s)])
    own = next(r for r in crowds["tree_1"] if abs(r[0] - 0.1) < 0.01)
    elbow, wrist = arms[1]["R"]
    return [round(float(v), 3) for v in (*turned(wrist, *own[:5]), *turned(wrist * 2 - elbow, *own[:5]))]


def tip(p):
    x, y, z = p.T
    wide = 1.28 - 0.35 * smooth(-z, 0.6, 1.5) + 0.12 * np.sin(z * 3.1)
    d = np.maximum(np.maximum(np.abs(x) - wide, np.maximum(z, -1.5 + 0.35 * np.abs(x) - z)), np.maximum(y, -0.55 - y - 0.12 * z))
    return np.maximum(rough(p, d, 0.09, 0.8, 7, 3), y - 0.01)


def standing(crowds):
    """What shades the ground."""
    from scipy.spatial import cKDTree
    balls = []
    for kind, rows in crowds.items():
        for x, y, z, yaw, size, *_ in rows:
            a = np.radians(yaw)
            if kind.startswith("tree"):
                balls += [(x, y + h, z, 0.42 - 0.03 * h) for h in np.arange(0.1, 2.6, 0.3)] + [(x + np.cos(t) * q, y + 2.6 + 0.3 * q, z + np.sin(t) * q, 0.28) for t in np.arange(0, 6.28, 0.79) for q in (0.7, 1.4)]
            elif kind.startswith(("lie", "capaneus", "minotaur", "centaur")):
                long = 1.5 if kind.startswith(("min", "cen")) else 0.8
                up = 1.1 if kind.startswith("cen") else 0.2
                balls += [(x + np.sin(a) * q * size, y + up, z + np.cos(a) * q * size, 0.55 if long > 1 else 0.2) for q in np.linspace(-long, long, 7)]
                if up > 1:
                    balls += [(x + np.sin(a) * q, y + h, z + np.cos(a) * q, 0.16) for q in (-1.0, 0.8) for h in (0.15, 0.5)]
            elif not kind.startswith(("boil", "harpy")):
                balls += [(x, y + h * size, z, 0.2) for h in ((0.15, 0.4, 0.7) if kind.startswith(("sit", "usurer")) else (0.15, 0.45, 0.8, 1.15, 1.5))]
    balls = np.array(balls)
    tree = cKDTree(balls[:, :3])

    def far(p):
        d, i = tree.query(p, distance_upper_bound=6)
        ok = d < 6
        result = np.full(len(p), 5.0)
        result[ok] = d[ok] - balls[i[ok], 3]
        return result
    return far


def rings():
    """Malebolge from above, small and far down: ten ditches that slope to a well, and six rows of bridges. Its colors: red is how
    deep in a ditch a point is, green which ditch, blue 1 on the bridges."""
    vs, cs, fs, count = [], [], [], 0

    def sheet(x, y, z, c):
        nonlocal count
        n, m = x.shape
        ids = np.arange(n * m).reshape(n, m) + count
        q = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
        vs.append(np.column_stack([x.ravel(), y.ravel(), z.ravel()])), cs.append(c.reshape(-1, 4)), fs.append(np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]))
        count += n * m

    shares = np.array([0, 0.10, 0.20, 0.27, 0.34, 0.42, 0.58, 0.66, 0.73, 0.82])
    r = np.concatenate([[3.0, 13.5, 15.4], (16 + 10.5 * (np.arange(10)[:, None] + shares)).ravel(), [121, 128, 150]])
    a = np.linspace(0, 2 * np.pi, 181)
    rr, aa = np.meshgrid(r, a, indexing="ij")
    x, z = rr * np.sin(aa), rr * np.cos(aa)
    f = (rr - 16) / 10.5
    inside = np.where((f > 0) & (f < 10), smooth(0.5 - np.abs(f - np.floor(f) - 0.5), 0.13, 0.42), 0)
    base = 0.22 * np.maximum(rr - 16, 0)
    n = flat_noise(x.ravel(), z.ravel(), 7, 71, 3).reshape(x.shape)
    y = base - inside * 7.5 + n * 1.6 * (0.4 + inside) - 45 * smooth(16 - rr, 0.4, 2.0)
    wob = 1 + 0.012 * flat_noise(x.ravel(), z.ravel(), 24, 72, 2).reshape(x.shape)
    c = np.stack([inside, np.clip(np.floor(f), 0, 9) / 10 + 0.05, 0 * x, 1 - smooth(rr, 122, 148)], -1)
    sheet(x * wob, y, z * wob, c)
    along = np.linspace(17, 120, 100)
    for k in range(6):
        a0 = k * np.pi / 3 + 0.3 + 0.012 * np.sin(along * 0.24 + k)
        ff = (along - 16) / 10.5
        high = 0.22 * (along - 16) + 0.5 + 1.5 * np.sin(np.pi * (ff - np.floor(ff)))
        out, side = np.column_stack([np.sin(a0), 0 * a0, np.cos(a0)]), np.column_stack([np.cos(a0), 0 * a0, -np.sin(a0)])
        corners = [(-1.4, -1.3), (-1.4, 0.4), (1.4, 0.4), (1.4, -1.3), (-1.4, -1.3)]
        p = np.stack([out * along[:, None] + side * w + np.column_stack([0 * high, high + h, 0 * high]) for w, h in corners], 1)
        sheet(p[..., 0], p[..., 1], p[..., 2], np.tile([0.0, 0.5, 1.0, 1.0], (*p.shape[:2], 1)))
    v, c, f = np.concatenate(vs), np.concatenate(cs), np.concatenate(fs)
    import trimesh
    normals = trimesh.Trimesh(v, f, process=False).vertex_normals
    write("b16_rings", [("part_0", v, normals, c, f)])
    print("b16_rings:", len(f), "triangles")


def flakes_ground():
    """How high it is where the flakes land, each 1 m, from [-68, -164] on. Also where people may be put."""
    x, z = np.meshgrid(np.arange(-68, 69.0), np.arange(-164, 21.0))
    g, _, _ = ground(x.ravel(), z.ravel())
    return {"from": [-68, -164], "size": [x.shape[1], x.shape[0]], "heights": base64.b64encode(np.round((g + 4) * 6000).clip(0, 65535).astype("<u2").tobytes()).decode()}


if __name__ == "__main__":
    crowds = people()
    twig = perched(crowds)
    path = ROOT / "data/finale/b16.json"
    path.write_text(json.dumps({"crowds": crowds, "twig": twig, "loose": loose(), "ground": flakes_ground()}, separators=(",", ":")).replace(']],"', ']],\n"') + "\n")
    print({kind: len(rows) for kind, rows in crowds.items()})
    if "--people" not in sys.argv:
        rings()
        quick = 1.8 if "--rough" in sys.argv else 1.0
        stands = standing(crowds)
        if "--deep" not in sys.argv:
            carve("b16", place, ((-30, -7, -72), (30, 38, 67)), cell=0.27 * quick, keys=KEYS, faces=int(150000 / quick), solid=70000, paint=paint, stands=stands, chunk=20)
            if "--near" in sys.argv:
                sys.exit()
            for id_, low, high in (("west", -73, -29.4), ("east", 29.4, 73)):
                carve("b16_" + id_, place, ((low, -7, -168), (high, 38, 67)), cell=0.75 * quick, keys=KEYS, faces=34000, solid=12000, paint=paint, stands=stands, chunk=48)
            carve("b16_tip", tip, ((-1.7, -1.0, -1.9), (1.7, 0.4, 0.4)), cell=0.06, faces=5000, solid=10, chunk=1000)
            carve("b16_far", place, ((-30, -7, -168), (30, 38, -140)), cell=0.75 * quick, keys=KEYS, faces=12000, solid=4000, paint=paint, stands=stands, chunk=48)
        carve("b16_deep", below, ((-64, -183, -172), (64, -4.5, -44)), cell=0.8 * quick, keys=DEEP_KEYS, faces=110000, solid=30000, chunk=40, crumbs=400, without=tuple(np.array(FOOT) + [[1.2], [-1.2]]))
        carve("b16_shelf", below, FOOT, cell=0.22 * quick, keys=DEEP_KEYS, faces=66000, solid=16000, chunk=1000, crumbs=400)
