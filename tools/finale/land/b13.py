#!/usr/bin/env python3
"""B13, greed: a ring-shaped hall of black rock under Fortune's wheel. See docs/divine_comedy.md.

  land/b13.py            The land, and where everybody stands (data/finale/b13.json)
  land/b13.py --people   Only where they stand

Angles are degrees round the hall from the south, where the player comes in, positive to the east.
"""
import json
import sys
from pathlib import Path

import numpy as np
import trimesh
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *
from rock import _march as march

KEYS = [Key((0, 44, -16), 78, 0.05), Key((0, -2.4, -30.2), 34, 0.2)]
WALL = 28.5
GROOVE = 21.0       # These are also in b13_weight.gd.
STAIR_TOP, STAIR_END, STAIR_DEEP, STAIR_WIDE = -19.8, -28.5, 4.9, 1.8
LEDGE = 2.2
KING_SILL, KING_DEEP = 0.95, 4.6 # The niche of Plutus, who is large.
PILLARS = [side * a for a in (42, 78, 108, 142) for side in (1, -1)] # Wide apart in the south, so that the wheel is seen whole.
PILLAR_OUT = 15.0
HOLE = (0.0, -8.5, 11.5) # Of the shaft. It is seen from the entrance, behind the one on top.
# Things to find, placed by tools/floors/inferno_b13.py: x, z and which way they face.
SPOTS = {"scale": (1.7, 5.6, 0), "chest_full": (-7.2, 3.2, 30), "chest_bare": (4.7, 26.3, 205), "chest_middle": (3.6, -9.6, 200),
         "heap_door": (-5.6, 25.6, 0), "heap_middle": (-4.0, 6.4, 0), "heap_east": (*np.round((np.sin(np.radians(33)) * 27.0, np.cos(np.radians(33)) * 27.0), 2).tolist(), 0), "heap_north": (5.0, -23.0, 0)}


def on(degrees, out):
    a = np.radians(degrees)
    return np.sin(a) * out, np.cos(a) * out


def smooth(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


# Drifts of coin: x, z, how wide, how high.
DRIFTS = [(-4.5, 5.5, 3.4, 1.25), (5.8, -2.0, 3.8, 1.5), (-6.0, -5.0, 4.0, 1.1), (1.0, -8.0, 2.8, 0.8), (8.6, 7.6, 2.4, 0.9),
          (*on(33, 28.6), 2.6, 1.5), (*on(62, 28.8), 3.0, 1.9), (*on(91, 28.6), 2.6, 1.3), (*on(120, 28.8), 3.2, 2.0), (*on(148, 28.6), 2.6, 1.5),
          (*on(-48, 28.8), 2.2, 1.1), (*on(-76, 28.8), 2.4, 1.2), (*on(-105, 28.8), 2.2, 1.0), (*on(-140, 28.8), 2.8, 1.4), (*on(17, 27.9), 2.0, 1.0), (*on(-18, 27.9), 2.0, 1.1),
          *[(*on(a + 6, 15.2), 2.3, 0.75) for a in PILLARS]]


def drift(x, z):
    """How high the coins lie."""
    high = np.zeros_like(x)
    for cx, cz, wide, up in DRIFTS:
        high = np.maximum(high, up * np.exp(-((x - cx) ** 2 + (z - cz) ** 2) / (wide * wide) * 1.6))
    r, turn = np.hypot(x, z), np.degrees(np.arctan2(x, z))
    keep = 1 - smooth(1.7 - np.abs(r - GROOVE), 0, 0.5) # Not in the groove, nor on the ways to it.
    high = np.minimum(high, 3.0 - 2.15 * smooth(r, WALL - 1.6, WALL - 0.5)) # Below the ledges of the niches.
    keep *= smooth(np.hypot(x, z - 24.0), 3.0, 5.0) * np.where(z < -17, smooth(np.abs(x), 2.4, 4.0), 1)
    return high * keep, r, turn


FOOTINGS = [] # x, z and how wide, of all that stands on the floor. `people()` fills it.


def ground(x, z):
    """The floor, level under whatever stands on it, or a side of it would hang in the air."""
    high = bare_ground(x, z)
    if not FOOTINGS:
        return high
    spots = np.array(FOOTINGS)
    tree = cKDTree(spots[:, :2])
    far, which = tree.query(np.column_stack([x, z]), k=4)
    past = far - spots[which, 2]
    nearest = past.argmin(1)
    past, which = past[np.arange(len(x)), nearest], which[np.arange(len(x)), nearest]
    near = past < 0.45
    level = bare_ground(spots[:, 0], spots[:, 1])
    amount = 1 - smooth(past[near], 0.05, 0.45)
    result = high.copy()
    result[near] = high[near] * (1 - amount) + level[which[near]] * amount
    return result


def footing(x, z):
    """1 where something stands."""
    if not FOOTINGS:
        return np.zeros(len(x))
    spots = np.array(FOOTINGS)
    far, which = cKDTree(spots[:, :2]).query(np.column_stack([x, z]), k=4)
    return 1 - smooth((far - spots[which, 2]).min(1), 0.05, 0.45)


def bare_ground(x, z):
    high, r, turn = drift(x, z)
    trough = 0.2 * smooth(1.32 - np.abs(r - GROOVE), 0, 0.55) * (1 - smooth(np.abs(turn), 170, 174))
    lip = 0.07 * np.exp(-((np.abs(r - GROOVE) - 1.6) / 0.25) ** 2) * (1 - smooth(np.abs(turn), 168, 172)) * smooth(np.abs(turn), 6, 9)
    ramp = LEDGE * np.clip((z - 23.6) / 3.9, 0, 1) - 0.06
    ramp = np.where((np.abs(x) < 2.6) & (z > 23.6), ramp, -9)
    return np.maximum(high - trough + lip, ramp)


def cavity(p):
    """The hall as an open space: a drum, a dome over it, and the shaft that the light comes down."""
    x, y, z = p.T
    r = np.hypot(x, z)
    drum = np.maximum(r - WALL, y - 11.2)
    q = np.column_stack([x / WALL, (y - 11) / 25.0, z / WALL])
    k0 = np.maximum(np.linalg.norm(q, axis=1), 1e-6)
    k1 = np.maximum(np.linalg.norm(q / np.array([WALL, 25.0, WALL]), axis=1), 1e-6)
    dome = np.maximum(k0 * (k0 - 1) / k1, 10.8 - y)
    # Coffers cut into the dome, smaller toward the top.
    turn = np.degrees(np.arctan2(x, z))
    tilt = np.degrees(np.arctan2(np.maximum(y - 11, 0) / 25, r / WALL))
    across = np.abs((turn / 11.25) % 1 - 0.5) * 2 # 32 round.
    along = np.abs(((tilt - 3) / 13.5) % 1 - 0.5) * 2
    wide = np.radians(11.25) * np.maximum(r, 1) / 2
    inside = np.minimum((0.80 - across) * wide, (0.80 - along) * 2.9) * 1.0
    deep = 1.1 * smooth(inside, 0, 0.3) + 0.8 * smooth(inside, 0.75, 1.0)
    deep = np.where((y > 12.2) & (tilt < 57), deep, 0)
    dome = dome - deep
    shaft = np.maximum(np.hypot(x - HOLE[0], z - HOLE[1]) - HOLE[2] - 0.5 * np.sin(y * 0.9), 26 - y)
    return np.minimum(np.minimum(drum, dome), shaft)


def sill(p, degrees, top, wide, deep, out=0.42):
    """A level plinth at the foot of a niche, for what stands in it: how far from it, and from the space over it."""
    x, y, z = p.T
    a = np.radians(degrees)
    along, away = np.abs(x * np.cos(a) - z * np.sin(a)), x * np.sin(a) + z * np.cos(a) - WALL
    block = np.maximum(np.maximum(along - wide, y - top), np.maximum(-0.6 - y, np.maximum(-out - away, away - deep - 0.6)))
    space = np.maximum(np.maximum(along - wide + 0.15, away - deep), np.maximum(top - y, y - top - 1.6))
    return block, np.maximum(space, -0.2 - away)


def niche(p, degrees, sill, wide, tall, deep):
    x, y, z = p.T
    a = np.radians(degrees)
    along, out = x * np.cos(a) - z * np.sin(a), x * np.sin(a) + z * np.cos(a)
    arch = np.where(y > sill + tall - wide, np.hypot(along, y - sill - tall + wide), np.abs(along)) - wide
    return np.maximum(np.maximum(arch, sill - y), np.maximum(WALL - 1.5 - out, out - WALL - deep))


NICHES = [a for a in range(-172, 180, 15) if abs(a) > 14 and abs(a) < 164]


def place(p):
    x, y, z = p.T
    r = np.hypot(x, z)
    open_ = cavity(p)
    for a in NICHES:
        open_ = np.minimum(open_, niche(p, a, 0.9, 1.25, 3.9, 1.25))
        open_ = np.minimum(open_, niche(p, a + 7.5, 6.3, 0.9, 2.9, 1.0))
    open_ = np.minimum(open_, niche(p, 180, KING_SILL, 2.7, 8.2, KING_DEEP)) # For Plutus, over the way down.
    # Mouldings: one over the niches, and a heavier one where the dome begins.
    for at, high, out in ((5.55, 0.28, 0.35), (10.3, 0.55, 0.75), (0.45, 0.4, 0.25)):
        if at > 1:
            open_ = np.maximum(open_, np.minimum(np.minimum(high - np.abs(y - at), r - WALL + out), 0.6))
    # The way in from the south, and the way down to the north.
    entry = np.maximum(np.where(y > 6.2, np.hypot(x, (y - 6.2) * 1.2), np.abs(x)) - 3.1, np.maximum(z - 33.2, 22 - z))
    open_ = np.minimum(open_, np.maximum(entry, -0.5 - y))
    ramp = -STAIR_DEEP * np.clip((STAIR_TOP - z) / (STAIR_TOP - STAIR_END), 0, 1)
    d = rough(p, -open_, 0.42, 3.4, 5, 4) if len(p) else open_
    d = np.where(y > 11, rough(p, -open_, 0.13, 1.8, 6, 3), d)
    d = -d
    # Eight pillars, cut out of the rock. Eight sides, a foot, bands, and wider toward the top.
    for i, a in enumerate(PILLARS):
        cx, cz = on(a, PILLAR_OUT)
        near = np.hypot(x - cx, z - cz)
        if near.min() > 9:
            continue
        spin = np.arctan2(x - cx, z - cz) + np.radians(a)
        eight = near * np.cos((spin + np.pi / 8) % (np.pi / 4) - np.pi / 8)
        shaft = 1.35 + 0.35 * smooth(-y, -1.5, 0.2) + 0.012 * np.maximum(y - 18, 0) ** 2 + 0.12 * (np.abs((y - 1.9) % 5.5 - 0.25) < 0.25) * (y < 20) + 0.22 * (y < 0.75)
        flutes = 0.07 * np.abs(np.sin(spin * 12)) * (y > 2.3) * (y < 21)
        d = np.maximum(d, -rough(p, eight - shaft + flutes, 0.14, 1.1, 40 + i, 3))
    d = -d
    # The ground.
    floor = y - ground(x, z) - 0.05 * noise(p, 1.6, 77, 3) * (np.abs(r - GROOVE) > 1.3) * (1 - footing(x, z))
    floor = np.where((np.abs(x) < 3.1) & (z > 27.3), np.minimum(floor, y - LEDGE - 0.03 * noise(p, 0.9, 78, 2)), floor)
    d = np.minimum(d, floor)
    # Ledges in the niches, level for what stands on them.
    for a, top, wide, deep, out in [(a, 0.9, 1.42, 1.25, 0.45) for a in NICHES] + [(180, KING_SILL, 2.5, KING_DEEP, 0.6)]:
        block, space = sill(p, a, top, wide, deep, out)
        d = np.minimum(np.maximum(d, -space), block)
    # The well of the stair and the passage to the gate.
    vault = np.where(z < STAIR_END + 0.3, ramp + 3.6, 0.6)
    well = np.maximum(np.maximum(np.abs(x) - STAIR_WIDE, z - STAIR_TOP), np.maximum(-34.0 - z, y - vault))
    well = np.where(z < STAIR_END + 0.4, np.maximum(np.where(y > ramp + 1.9, np.hypot(x, y - ramp - 1.9), np.abs(x)) - STAIR_WIDE, -34.0 - z), well)
    well = np.maximum(well, ramp - 0.55 * (z > STAIR_END) - y)
    d = np.maximum(d, -rough(p, well, 0.05, 0.9, 91, 3))
    d = gate_rock(p, d, (0, 31.6), 180, LEDGE, wide=3.4, tall=6, deep=2.6, seed=2)
    d = gate_rock(p, d, (0, -32.4), 0, -STAIR_DEEP, wide=2.4, tall=4.4, deep=2.6, seed=3)
    return d


def paint(p, n):
    """0 where coins lie or gold leaf is left, 1 for rock."""
    x, y, z = p.T
    high, r, turn = drift(x, z)
    low = (y < 3) & (n[:, 1] > 0.45)
    patch = noise(p * [1, 0, 1], 3.2, 55, 3)
    coins = smooth(high, 0.05, 0.3) + 0.9 * smooth(1.35 - np.abs(r - GROOVE), 0, 0.3) * (np.abs(turn) < 172) + smooth(patch, 0.05, 0.35)
    coins = coins * (1 - 0.8 * smooth(np.abs(turn) + 5 * noise(p, 1.5, 58, 2), 168, 174) * (np.abs(r - GROOVE) < 2)) + (np.abs(x) < 9) * (z < -17) * (z > -28.5) * smooth(noise(p, 1.9, 57, 3), -0.1, 0.35)
    coins = coins * (1 - smooth(np.hypot(x, z - 29) * (np.abs(x) < 3.2) + 9 * (np.abs(x) >= 3.2), 7, 4) * 0.75)
    gold = np.where(low, coins, 0)
    # The beds of the coffers were gilded once.
    tilt = np.degrees(np.arctan2(np.maximum(y - 11, 0) / 25, r / WALL))
    across, along = np.abs((turn / 11.25) % 1 - 0.5) * 2, np.abs(((tilt - 3) / 13.5) % 1 - 0.5) * 2
    leaf = ((across < 0.42) & (along < 0.42) & (y > 12.4) & (tilt < 57)) * smooth(noise(p, 4.0, 66, 3), -0.45, 0.1)
    leaf = np.maximum(leaf, (np.abs(y - 10.3) < 0.5) * (r > WALL - 1.4) * smooth(noise(p, 2.5, 67, 3), -0.2, 0.2) * 0.9)
    return 1 - np.maximum(gold, leaf)


# Who pushes what. (angle, how far out, what, its size, who). A size is the radius of the weight.
# On the west side they push away from the south too, so that all of them meet in the north.
EAST = [(25, 25.2, "boulder_a", 1.25, "chest shoulder"), (39, 24.8, "sack", 1.3, "high back"), (54, 25.4, "boulder_c", 1.4, "back chest fallen"), (68, 25.0, "boulder_b", 1.15, "shoulder"), (82, 25.3, "sack", 1.4, "chest high"),
        (97, 24.9, "boulder_a", 1.35, "high shoulder"), (111, 25.4, "boulder_b", 1.3, "fallen chest"), (126, 25.0, "sack", 1.25, "back"), (140, 25.2, "boulder_c", 1.4, "chest shoulder high"), (153, 25.0, "boulder_a", 1.2, "chest"),
        (60, 17.9, "boulder_b", 1.0, "chest"), (93, 17.8, "sack", 1.0, "high"), (125, 17.9, "boulder_a", 1.0, "back"), (20, 11.6, "sack", 1.1, "shoulder high"), (100, 10.8, "boulder_c", 1.2, "chest fallen")]
WEST = [(-25, 25.2, "sack", 1.35, "clerk chest"), (-38, 24.8, "boulder_c", 1.2, "clerk"), (-67, 25.4, "boulder_a", 1.4, "shoulder clerk"), (-81, 25.0, "sack", 1.3, "clerk back"), (-95, 25.3, "boulder_b", 1.35, "chest clerk"),
        (-110, 25.0, "sack", 1.2, "clerk"), (-124, 25.3, "boulder_a", 1.35, "fallen clerk shoulder"), (-139, 25.0, "sack", 1.4, "chest clerk"), (-153, 25.1, "boulder_c", 1.2, "back"), (-53, 25.2, "sack", 1.1, "fallen"),
        (-60, 17.9, "sack", 1.0, "clerk"), (-93, 17.9, "boulder_a", 1.0, "chest"), (-125, 17.8, "boulder_b", 1.0, "shoulder"), (-24, 11.4, "boulder_a", 1.15, "chest clerk"), (-95, 10.6, "sack", 1.2, "clerk high")]
REACH = {"chest": 0.62, "shoulder": 0.58, "back": 0.5, "clerk": 0.72, "high": 0.6, "fallen": 0.68}
# Alone: (who, x, z, facing in degrees, size). 0 looks south, 90 east.
ALONE = [("b13_clerk", *on(-15.5, 25.6), 145, 1.08), ("b13_waster", *on(15.5, 25.6), 220, 1.08), ("b13_keeper", -7.6, 9.2, 20, 1.1), ("b13_keeper", *on(-58, 13.0), 80, 1.05), ("b13_waster", 7.4, 1.4, 70, 1.05),
         ("b13_waster", *on(125, 12.2), 150, 1.0), ("b13_keeper", *on(-125, 12.4), -90, 1.1), ("b13_clerk", *on(-167, 24.4), 60, 1.05), ("b13_waster", *on(166, 25.0), -60, 1.05), ("b13_keeper", *on(-165, 14.5), 20, 1.05), ("b13_waster", -3.4, -11.5, 0, 1.0)]


def height(points):
    """The ground under some [x, z], as it was carved."""
    x, z = np.array(points, float).T
    low, high = np.full(len(x), -1.0), np.full(len(x), 3.4)
    for _ in range(18):
        middle = (low + high) / 2
        solid = place(np.column_stack([x, middle, z])) < 0
        low, high = np.where(solid, middle, low), np.where(solid, high, middle)
    return low


def lights(points):
    p = np.array(points, float)
    result = []
    for key in KEYS:
        way = np.array(key.at, float) - p
        far = np.linalg.norm(way, axis=1)
        result.append(march(place, p, way / far[:, None], far - 0.4, key.size))
    return np.column_stack(result)


def people():
    made = {}

    def put(kind, x, z, yaw, size, up=0.0, tall=1.2):
        made.setdefault(kind, []).append([x, up, z, yaw, size, tall])

    dice = np.random.default_rng(13)
    for degrees, out, what, size, who in EAST + WEST:
        x, z = on(degrees, out)
        side = np.sign(degrees)
        way = degrees + 90 * side # Which way it is pushed.
        put(what, x, z, dice.uniform(0, 360), size, tall=size)
        who = who.split()
        for i, name in enumerate(who):
            round_ = way + 180 + (i - (len(who) - 1) / 2) * (52 if size < 1.3 else 46) + dice.uniform(-6, 6)
            far = size + REACH[name] * 1.06
            a = np.radians(round_)
            put("b13_push_" + name, x + np.sin(a) * far, z + np.cos(a) * far, round_ + (0 if name == "back" else 180), 1.06 * dice.uniform(0.96, 1.05))
    for who, x, z, yaw, size in ALONE:
        put(who, x, z, yaw, size)
    put("b13_keeper", 0, -31.6, 0, 3.1, KING_SILL, tall=2.4)
    # In the niches, by turns: a figure, a chest, a heap of purses.
    for i, a in enumerate(NICHES):
        x, z = on(a, WALL + (0.42 if i % 3 == 1 and a > 0 else 0.55 if i % 3 != 1 else 0.3))
        kind = ("b13_clerk" if a < 0 else "b13_waster") if i % 3 == 1 else ["chest", "", "sack"][i % 3]
        put(kind, x, z, a + 180, {"chest": 1.15, "sack": 0.62}.get(kind, 1.12), 0.9, tall=1.0)
        if kind == "sack":
            for off, more in ((-2.0, 0.42), (1.75, 0.45)):
                put(kind, *on(a + off, WALL + 0.25), a * 3 + 90, more, 0.9, tall=0.6)
    for x, z, yaw, size in ((-9.3, -2.85, 110, 1.2), (*on(-33, 27.0), 150, 1.1), (*on(-88, 27.3), 95, 1.1), (*on(-118, 27.2), 60, 1.2), (*on(104, 27.2), -75, 1.0)):
        put("chest", x, z, yaw, size, tall=0.9)
    for degrees, out, size in ((-29.2, 27.2, 0.5), (-35.5, 27.5, 0.62), (-57, 27.4, 0.6), (-60, 27.8, 0.5), (-83, 27.6, 0.66), (-114, 27.6, 0.6), (-146, 27.3, 0.62), (-148, 26.8, 0.45), (30, 27.4, 0.5), (75, 27.5, 0.55), (-20, 16.8, 0.5), (-66, 16.6, 0.55), (-64, 17.3, 0.42)):
        put("sack", *on(degrees, out), degrees * 7, size, tall=size)
    FOOTINGS.clear()
    for kind, all_ in made.items():
        for x, up, z, yaw, size, _ in all_:
            if up == 0:
                FOOTINGS.append(foot(kind, x, z, yaw, size))
    FOOTINGS.extend([foot(name.split("_")[0], x, z, yaw, 1.0) for name, (x, z, yaw) in SPOTS.items() if not name.startswith("heap")])
    result = {}
    for kind, all_ in made.items():
        rows = np.array(all_)
        on_ground = rows[:, 1] == 0
        y = np.where(on_ground, height(rows[:, [0, 2]]), rows[:, 1])
        seen = lights(np.column_stack([rows[:, 0], y + rows[:, 5], rows[:, 2]]))
        result[kind] = [[round(float(v), 3) for v in (r[0], h, r[2], r[3], r[4], *s)] for r, h, s in zip(rows, y, seen)]
    meetings(result)
    return result


# What each touches the ground with: how far before its middle, and how wide.
FEET = {"b13_push_back": (0.5, 0.35), "b13_push_clerk": (-0.05, 0.6), "b13_clerk": (0.12, 0.6), "b13_keeper": (0.36, 0.95), "sack": (0, 0.9), "chest": (0, 0.68), "scale": (0, 0.88), "b13": (-0.1, 0.45), "boulder": (0, 0.6)}


def foot(kind, x, z, yaw, size):
    ahead, wide = next(FEET[k] for k in (kind, kind.split("_")[0]) if k in FEET)
    a = np.radians(yaw)
    return x + np.sin(a) * ahead * size, z + np.cos(a) * ahead * size, wide * size


def settle(rows, kind, land):
    """Sets things down on the land as it came out, so low that no side of them hangs."""
    for row in rows:
        x, z, wide = foot(kind, row[0], row[2], row[3], row[4])
        a = np.arange(12) * np.pi / 6
        reach = 0.4 if kind.startswith("b13") and kind not in FEET or kind.startswith("boulder") else 0.75
        q = np.concatenate([[(x, z)], *(np.column_stack([x + np.sin(a) * wide * k, z + np.cos(a) * wide * k]) for k in (reach * 0.6, reach))])
        near = land[(np.abs(land[:, :, 0] - x).min(1) < 1.5 + wide) & (np.abs(land[:, :, 2] - z).min(1) < 1.5 + wide)]
        A, B, C = near[:, 0], near[:, 1], near[:, 2]
        d = (B[:, 2] - C[:, 2]) * (A[:, 0] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (A[:, 2] - C[:, 2])
        with np.errstate(all="ignore"):
            u = ((B[:, 2] - C[:, 2]) * (q[:, :1] - C[:, 0]) + (C[:, 0] - B[:, 0]) * (q[:, 1:] - C[:, 2])) / d
            v = ((C[:, 2] - A[:, 2]) * (q[:, :1] - C[:, 0]) + (A[:, 0] - C[:, 0]) * (q[:, 1:] - C[:, 2])) / d
            high = u * A[:, 1] + v * B[:, 1] + (1 - u - v) * C[:, 1]
        high = np.where((u >= 0) & (v >= 0) & (u + v <= 1) & (high < row[1] + 0.3), high, -9).max(1)
        low = high.min()
        if row[1] - low > 0.12:
            print(f"{kind} at {row[0]:.2f}, {row[2]:.2f} stands over a drop of {row[1] - low:.2f} m")
        row[1] = round(float(max(low, row[1] - 0.12)) - 0.006 - (0.08 * row[4] if kind == "boulder_b" else 0), 3)


def meetings(crowds):
    """Says which things run into each other. Those who push touch their weights."""
    balls, bars = [], []
    for kind, rows in crowds.items():
        for x, y, z, yaw, size, *_ in rows:
            if kind == "chest" or kind == "b13_keeper":
                continue
            (bars if kind.startswith("b13") else balls).append((kind, x, z, 0.3 * size if kind.startswith("b13") else size * 0.95))
    boxes = [("chest", r[0], r[2], r[3], r[4]) for r in crowds["chest"]] + [(name, x, z, yaw, 1.0) for name, (x, z, yaw) in SPOTS.items() if name.startswith("chest")]
    boxes += [("keeper", r[0] + np.sin(np.radians(r[3])) * 0.36 * r[4], r[2] + np.cos(np.radians(r[3])) * 0.36 * r[4], r[3], r[4] * 1.2) for r in crowds["b13_keeper"]]
    for i, a in enumerate(balls):
        for b in balls[i + 1:] + [c for c in bars if "push" not in c[0]]:
            gap = np.hypot(a[1] - b[1], a[2] - b[2]) - a[3] - b[3]
            if gap < -0.03:
                print(f"{a[0]} and {b[0]} at {a[1]:.2f}, {a[2]:.2f}: {gap:.2f}")
    for name, x, z, yaw, size in boxes:
        for b in balls + bars + [(c[0], c[1], c[2], 0.35) for c in boxes if c[1] != x]:
            a = np.radians(yaw)
            u, v = (b[1] - x) * np.cos(a) - (b[2] - z) * np.sin(a), (b[1] - x) * np.sin(a) + (b[2] - z) * np.cos(a)
            gap = np.hypot(max(abs(u) - 0.58 * size, 0), max(abs(v) - (0.34 if name != "keeper" else 0.6) * size, 0)) - b[3]
            if gap < -0.03:
                print(f"{name} at {x:.2f}, {z:.2f} and {b[0]} at {b[1]:.2f}, {b[2]:.2f}: {gap:.2f}")


def standing(crowds):
    """What shades the ground: weights as balls, people as leaning bars."""
    balls, bars = [], []
    for kind, rows in crowds.items():
        for x, y, z, yaw, size, *_ in rows:
            if size > 2:
                balls.append((x, y + 1.6, z, 1.7))
            elif kind.startswith("b13"):
                a, lean = np.radians(yaw), {"b13_push": 0.45}.get(kind[:8], 0.05) * (-1 if kind.endswith("back") else 1)
                wide = 0.33 if kind in ("b13_clerk", "b13_push_clerk", "b13_keeper") else 0.2
                bars.append(((x - np.sin(a) * lean * 0.6, y + 0.1, z - np.cos(a) * lean * 0.6), (x + np.sin(a) * lean * 0.8, y + 1.45 * size, z + np.cos(a) * lean * 0.8), wide))
            elif kind == "chest":
                balls.append((x, y + 0.35, z, 0.55 * size))
            else:
                balls.append((x, y + size * 0.92, z, size * 0.97))
    balls = np.array(balls)
    bars = [(np.array(a), np.array(b), r) for a, b, r in bars]

    def far(p):
        d = np.full(len(p), 9.0)
        low = np.flatnonzero(p[:, 1] < 5.5)
        q = p[low]
        near = d[low]
        for x, y, z, r in balls:
            near = np.minimum(near, np.sqrt((q[:, 0] - x) ** 2 + (q[:, 1] - y) ** 2 + (q[:, 2] - z) ** 2) - r)
        for a, b, r in bars:
            ab = b - a
            t = np.clip((q - a) @ ab / (ab @ ab), 0, 1)
            near = np.minimum(near, np.linalg.norm(q - a - t[:, None] * ab, axis=1) - r)
        d[low] = near
        return np.where(p[:, 1] < 5.5, d, p[:, 1] - 4.0)

    return far


def coins(count=3400):
    """Loose coins: x, y, z, turn, lean."""
    dice = np.random.default_rng(4)
    spots = []
    while len(spots) < count:
        x, z = dice.uniform(-28, 28, 2)
        high, r, turn = (float(v[0]) for v in drift(np.array([x]), np.array([z])))
        chance = 0.10 + min(high, 0.8) + (0.9 if 1.0 < abs(r - GROOVE) < 1.9 else 0)
        if r > 28 or dice.uniform() > chance or (abs(x) < 2.0 and z < -19):
            continue
        spots.append((x, z))
    y = height(spots)
    return [[round(float(v), 3) for v in (x, h + 0.012, z, dice.uniform(0, 6.28), dice.uniform(0, 0.5) ** 1.5 * 2)] for (x, z), h in zip(spots, y)]


if __name__ == "__main__":
    crowds = people()
    if "--people" not in sys.argv:
        stands = standing(crowds)
        carve("b13", place, ((-31.5, -6.5, -36), (31.5, 5.0, 36)), cell=0.22, keys=KEYS, faces=170000, solid=60000, paint=paint, stands=stands)
        carve("b13_high", place, ((-31, 4.8, -36), (31, 46, 36)), cell=0.36, keys=KEYS, faces=100000, solid=3000, paint=paint, stands=stands)
    model = trimesh.load(ROOT / "art/models/finale_rock/b13.glb", force="scene")
    land = np.concatenate([m.triangles for name, m in model.geometry.items() if name != "solid"])
    for kind, rows in crowds.items():
        settle(rows, kind, land)
    spots = {name: [x, float(height([(x, z)])[0]), z, yaw, 1.0] for name, (x, z, yaw) in SPOTS.items()}
    for name, row in spots.items():
        if not name.startswith("heap"):
            settle([row], name.split("_")[0], land)
    groove = lights([(*on(a, GROOVE)[:1], 1.4, on(a, GROOVE)[1]) for a in range(-180, 181, 3)])
    path = ROOT / "data/finale/b13.json"
    path.write_text(json.dumps({"crowds": crowds, "coins": coins(), "spots": {name: [*(round(v, 3) for v in row[:3]), row[3]] for name, row in spots.items()}, "groove": [round(float(v), 3) for v in groove[:, 0]]}, separators=(",", ":")).replace('],"', '],\n"') + "\n")
