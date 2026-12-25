#!/usr/bin/env python3
"""84, the terrace of the avaricious: a shelf of marble dust under a cliff, at dusk. See docs/divine_comedy.md.

The player comes out of the west on a balcony of rock, goes down a stair along the cliff to the north and has the sea to the south.
The tower drawn in the dust lies along x with its foot to the west (p84_tower.gd). The way on is up a stair in the east.
The dust is a model of its own, finer than the rock. Its heights and the people who lie in it go into data/finale/p84_ground.json.
"""
import base64
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import rock
from rock import *

SUN, MOON = (-0.80, 0.20, 0.57), (0.88, 0.30, 0.36) # The way to each. Also in tools/floors/purgatorio_84.py.
KEYS = [Key(SUN, 70, 0.16, sun=True), Key(MOON, 70, 0.07, sun=True)]
WEST, EAST, NORTH, SOUTH, STEP = -22.0, 38.0, -13.0, 15.0, 0.2 # What the heights cover.
BALCONY = (-18.4, 6.5) # Where it ends, and how high it is.
GATE_BACK, GATE_ON = (-21.8, -1.0), (32.6, -6.6)
HIGH = 4.7 # The way on.
STAIR_DOWN = (-18.6, -5.6, -8.3) # Where it starts, where it ends, and its middle.
STAIR_UP = (20.4, 29.0, -6.6)
PANELS = [2.4, 8.6, 14.8] # The reliefs in the cliff, each 3.8 m wide.
PANEL_Z = -11.6
CANTOS = [(-2.6, -9.9), (18.0, -9.5)] # Two of the three stones. Also in tools/floors/purgatorio_84.py.
CYPRESSES = [(-12.4, -12.7, 0.8), (-11.0, -12.9, 1.05), (3.0, -12.8, 0.7), (4.3, -12.9, 1.1), (5.4, -12.7, 0.85), (13.4, -12.9, 1.15), (14.9, -12.8, 0.75), (23.2, -12.8, 0.9), (24.6, -12.9, 1.1),
             (28.4, 5.6, 0.95), (30.3, 3.4, 0.7), (-16.0, 8.7, 0.8)] # x, z and size. All but the last three stand on the ledge over the reliefs.


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def flat(x, z):
    return np.column_stack([x, np.zeros_like(x), z])


def rim(x):
    """How far south the shelf reaches."""
    return 12.6 - 9.0 * smooth(26, 38, x) - 5.5 * smooth(-17, -27, x) + 0.7 * np.sin(x * 0.45) + 0.35 * np.sin(x * 1.3 + 1)


# Who lies near the way, with all their detail: pose, x, z, and which way the head points (0 south, 90 east).
NEAR = [("p84_adrian", 0.4, -6.4, 262), ("p84_stretched", -11.4, -6.0, 140), ("p84_bound", -14.6, 5.0, 60), ("p84_veiled", -9.8, 6.6, 205), ("p84_cross", -4.2, 7.4, 330), ("p84_bound_old", 1.6, 5.6, 95),
        ("p84_folded", 5.6, 6.9, 235), ("p84_covered", 6.4, -6.6, 80), ("p84_bound", 10.2, 5.9, 290), ("p84_stretched", 11.4, -5.9, 285), ("p84_folded", 16.4, -6.4, 320), ("p84_veiled", 14.6, 6.8, 20),
        ("p84_bound_old", 19.0, -2.2, 200), ("p84_stretched", 18.6, 3.6, 150), ("p84_cross", 22.8, 0.2, 60), ("p84_covered", -5.4, 4.9, 170), ("p84_bound", 24.8, -3.6, 250), ("p84_folded", -16.6, -4.2, 120),
        # Beside the drawing, where the player walks. Some have turned their faces to the side.
        ("p84_turned", -14.2, 2.9, 150), ("p84_bound", -15.9, -1.9, 35), ("p84_turned", -8.2, -5.3, 100), ("p84_stretched", -7.6, 4.6, 20), ("p84_turned", -1.7, 4.4, 300), ("p84_bound", 5.6, 4.2, 75), ("p84_turned", 8.0, 4.4, 250),
        ("p84_bound_old", 3.6, -4.2, 110), ("p84_turned", 8.9, -4.5, 60), ("p84_stretched", 12.6, 4.1, 200), ("p84_turned", 13.9, -4.3, 310), ("p84_folded", -11.8, 6.0, 200), ("p84_covered", -15.2, 1.6, 100), ("p84_turned", 17.2, 1.4, 215)]
GREAT = 1.3 # How much larger the pope lies there than the others. Also in p84_people.gd.
DRIFTED = {1, 3, 6, 9, 13, 16, 19, 22, 25, 28} # Of these, who is half buried on the side away from the wind.
STATIUS = 12 # Of these, who rises at the end. Also in p84_people.gd.
FAR = ["p84_bound", "p84_bound_old", "p84_stretched", "p84_veiled", "p84_cross", "p84_folded", "p84_covered", "p84_turned"]
SINK = {"p84_adrian": 0.03, "p84_veiled": 0.05, "p84_folded": 0.07, "p84_covered": 0.05}
FREE = [(-1.4, -6.3, 1.5), (0.9, -6.4, 2.2), (16.9, -4.0, 0.9), (18.3, -5.3, 1.2), (-4.6, -5.5, 1.4), (-5.0, -8.3, 2.2), (2.4, -9.8, 1.8), (8.6, -9.8, 1.8), (14.8, -9.8, 1.8), (20.2, -6.6, 2.6), (-2.6, -9.3, 1.6), (18.0, -8.8, 1.7), (-1.6, 9.6, 1.0), (12.4, 9.4, 1.0)]


def people():
    dice = np.random.default_rng(84)
    made = [[pose, x, z, np.radians(yaw), True] for pose, x, z, yaw in NEAR]
    for _ in range(9000):
        if len(made) >= 112:
            break
        x, z = dice.uniform(-17.5, 32), dice.uniform(-10.4, 12.2)
        if z > rim(x) - 1.5 or (abs(z) < (4.9 if x < -9 else 3.7) and x < 19.5) or (z < -4 and x > 17):
            continue
        if any(np.hypot(x - a, z - b) < r + 0.9 for a, b, r in FREE) or any(np.hypot(x - m[1], z - m[2]) < (2.5 if m[4] else 2.05) for m in made):
            continue
        made.append([FAR[dice.integers(8)], x, z, dice.uniform(0, 2 * np.pi), False])
    return made


PEOPLE = people()


def bones(m):
    """The bulk of one who lies there, as a line and a half width, for drifts and shade."""
    pose, x, z, yaw, _ = m
    way = np.array([np.sin(yaw), np.cos(yaw)])
    if pose == "p84_folded":
        return np.array([x, z]) - way * 0.1, np.array([x, z]) + way * 0.55, 0.34, 0.42
    return np.array([x, z]) - way * 0.95, np.array([x, z]) + way * 0.62, 0.27, 0.27


LINES = [bones(m) for m in PEOPLE]


def cope(x, z):
    """How far outside the hem of the pope's cope a place is, and how far to the lee of him."""
    _, ax, az, yaw, _ = PEOPLE[0]
    along = ((x - ax) * np.sin(yaw) + (z - az) * np.cos(yaw)) / GREAT
    aside = np.abs((x - ax) * np.cos(yaw) - (z - az) * np.sin(yaw)) / GREAT
    s = np.clip((0.5 - along) / 2.0, 0, 1)
    half = 0.17 + 0.33 * np.clip(s / 0.1, 0, 1) ** 0.6 + 0.36 * s ** 1.5
    off = np.maximum(aside - half, np.maximum(-1.45 - along, along - 0.75)) * GREAT
    return off, np.clip(((x - ax) * 0.81 - (z - az) * 0.58) / 1.6, -1, 1)


def beside(x, z, line):
    a, b, _, _ = line
    p = np.column_stack([x, z])
    ab = b - a
    t = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
    return p - a - t[:, None] * ab


def ground(x, z):
    """How high the dust lies."""
    p = flat(x, z)
    calm = 1 - smooth(3.6 + (x < -8.6) * 1.0, 5.2 + (x < -8.6) * 0.8, np.abs(z)) * 1.0 # Where the tower is drawn it is level.
    calm = np.where((x < -14.5) | (x > 17.5), 0, calm)
    h = 0.13 * noise(p, 5.5, 1, 2) + 0.05 * noise(p, 1.3, 2, 3)
    # The wind comes from the south-west and has left ripples.
    along = x * 0.55 - z * 0.83 + 0.5 * noise(p, 2.6, 5, 2)
    h += 0.012 * np.sin(along * 13) * smooth(-0.2, 0.5, noise(p, 4.0, 6, 2))
    h *= 1 - calm * 0.93
    far = z + 11.3
    h += 1.0 * smooth(2.6, 0.2, far) * (0.7 + 0.5 * noise(p, 3.0, 7, 2)) * smooth(-7, -3, x)
    h += 0.35 * smooth(3.0, 0.6, rim(x) - z)
    h += 0.9 * smooth(-15.6, -18.6, x) * smooth(-6.4, -4.5, z) + 0.8 * smooth(29.5, 33, x)
    # Before each relief, the stones and the stairs it is trodden level.
    for a in PANELS:
        t = smooth(2.6, 1.5, np.abs(x - a)) * smooth(-12.6, -11.4, z)
        h = h * (1 - t) + 0.12 * t
    for a, b in CANTOS:
        t = smooth(2.2, 1.1, np.hypot(x - a, z - b))
        h = h * (1 - t) + 0.05 * t
    for a, b in ((STAIR_DOWN[1] + 0.8, STAIR_DOWN[2]), (STAIR_UP[0] - 0.9, STAIR_UP[2])):
        t = smooth(3.2, 1.4, np.hypot(x - a, z - b))
        h = h * (1 - t)
    # Drifts, longer on the side away from the wind.
    off, lee = cope(x, z)
    t = smooth(2.2, 0.2, off)
    h = h * (1 - t) + 0.10 * t
    h = h + (0.05 + 0.15 * smooth(-0.1, 0.9, lee)) * smooth(-0.10, 0.42, off - 0.10 * noise(p, 0.6, 14, 2)) * np.exp(-(np.maximum(off - 0.2, 0) / 0.8) ** 2)
    for i, (m, line) in enumerate(zip(PEOPLE, LINES)):
        if i == 0:
            continue
        near = np.hypot(x - m[1], z - m[2]) < 3.0
        if near.any():
            q = beside(x[near], z[near], line)
            off = np.linalg.norm(q, axis=1)
            lee = (q @ np.array([0.81, -0.58])) / np.maximum(off, 1e-6)
            wide = 0.26 + 0.38 * np.clip(lee, 0, 1)
            h[near] += (0.29 if i in DRIFTED else 0.17) * smooth(-0.02 if i in DRIFTED else 0.02, 0.24, off) * (0.55 + 0.45 * lee) * np.exp(-(np.maximum(off - line[2] * 0.75, 0) / wide) ** 2)
    return h


def dust(p):
    # It ends where the drop begins, so that the sea shows behind the stones of the rim.
    over = p[:, 2] - rim(p[:, 0]) + 0.35 + 0.35 * noise(p, 1.4, 9, 3)
    return np.maximum((p[:, 1] - ground(p[:, 0], p[:, 2])) * 0.85, over * 0.75)


def bed(p):
    """Which layer of the rock a point is in. The beds slope gently."""
    return p[:, 1] + 0.10 * p[:, 0] + 0.06 * p[:, 2] + 0.5 * noise(p, 9.0, 41, 2)


def cliff(p):
    x, y, z = p.T
    b = bed(p) / 1.55
    layer = b - np.floor(b)
    each = rock._hash(np.column_stack([np.floor(b), np.floor(x / 7 + np.floor(b) * 0.37), np.zeros_like(b)]).astype(np.int64), 12)
    # Each bed stands out by its own amount and is undercut below.
    ledge = 1.05 * each + 0.42 * smooth(0.16, 0.02, layer) * -1 + 0.22 * smooth(0.75, 1.0, layer)
    folds = 1.7 * np.abs(np.sin(x * 0.13 + 0.6)) + 0.9 * np.abs(np.sin(x * 0.31 + 0.15 * y + 2.0)) + 0.5 * noise(p, 4.0, 13, 3)
    folds = folds * (1 - 0.8 * smooth(5.5, 3.5, y) * smooth(-1.5, 1, x) * smooth(18.5, 16.5, x)) # Calmer behind the reliefs.
    back = 0.20 * np.maximum(y, 0) + 2.7 * smooth(8.6, 10.4, y) + 2.7 * smooth(19.4, 21.4, y) - 2.2 * smooth(26, 34, y)
    face = -11.55 + ledge * 0.9 + folds * 0.62 - back
    face = face + 1.1 * smooth(3.4, 5.4, y) * smooth(8.8, 7.0, y) * (0.5 + 0.5 * np.sin(x * 0.5 + 1)) # A brow over the shelf.
    d = (z - face) * 0.72
    # The masses that close the shelf in the west and the east.
    west = np.maximum(x - (-22.0 - 0.22 * np.maximum(y - 6.5, 0) + ledge * 0.8 + 1.1 * np.sin(z * 0.5 + 1)), z - (5.2 - 0.16 * y + ledge * 0.8))
    east = np.maximum((33.4 + 0.26 * np.maximum(y - 5, 0) - ledge * 0.8 + 1.0 * np.sin(z * 0.6)) - x, z - (-1.0 - 0.24 * y + ledge * 0.8))
    d = join(d, west * 0.72, east * 0.72, k=1.6)
    return d


def place(p):
    x, y, z = p.T
    d = cliff(p)
    # Below the shelf the mountain goes on down, a little farther out at every bed.
    edge = rim(x) + 0.55 * np.maximum(-y, 0) + 0.7 * np.abs(np.sin(x * 0.4 + y * 0.2)) * smooth(0, -4, y)
    below = np.maximum((z - edge) * 0.8, y + 0.32)
    d = join(d, below, k=0.4)
    out, tall = BALCONY
    balcony = box(p + np.column_stack([0.3 * noise(p, 2.2, 61, 3), 0 * y, 0.3 * noise(p, 2.0, 62, 3) - 0.05 * (tall - y)]), (-30, -3, -9.4), (out, tall, 4.6), 0.25)
    d = join(d, balcony, k=0.3)
    d = rough(p, d, 0.62, 3.2, 3, 4, beds=1.55)
    # The carved stairs, with a low curb. The dust has blown over the lowest steps.
    a, b, m = STAIR_DOWN
    clear = box(p, (a - 1.0, -0.5, m - 1.42), (b + 1.5, tall + 5.0, m + 1.35))
    slope = tall * (1 - np.clip((x - a) / (b - a), 0, 1))
    under = 0.13 * smooth(a, a + 0.25, x)
    d = np.maximum(d, -np.maximum(clear, slope - under - y))
    # The steps themselves are in p84_things.py, and lie on this ramp.
    tread = slope - under
    d = np.minimum(d, np.maximum(np.maximum(y - tread, np.abs(z - m + 0.05) - 1.45), np.maximum(a - 0.2 - x, x - b)))
    a, b, m = STAIR_UP
    rise = np.clip((x - a) / (b - a), 0, 1)
    clear = np.maximum(box(p, (a - 1, -0.5, m - 2.1), (GATE_ON[0], HIGH + 6, m + 2.1)), np.where(x > b, HIGH, HIGH * rise - 0.13) - y)
    d = np.maximum(d, -clear)
    tread = np.where(x > b, HIGH, HIGH * rise - 0.13)
    under_ = np.maximum(np.maximum(y - tread, np.abs(z - m) - 2.3), np.maximum(a - x, x - GATE_ON[0] - 1))
    d = np.minimum(d, under_)
    for side in (-1, 1):
        # Under the curb it is rock, not a wall.
        foot = np.maximum(np.maximum(np.abs(z - m) - 2.4 - 0.5 * (HIGH * rise - y) - 0.5 * np.abs(noise(p, 1.8, 82, 3)), y - HIGH * rise - 0.1), a + 0.8 - x)
        d = np.minimum(d, rough(p, np.maximum(foot, np.abs(z - m) * -1 + 2.0) * 0.8, 0.25, 1.6, 83, 3))
    # The walks before both gates are level.
    level = np.maximum(np.maximum(-21.9 - x, x - out + 0.3), np.maximum(-7.0 - z, z - 3.4))
    d = np.where((level < 0) & (np.abs(y - tall) < 0.8), y - tall - 0.02 * noise(p, 1.0, 91, 2), d)
    for at in PANELS: # Where the carved slabs are let in.
        d = np.maximum(d, -box(p, (at - 2.02, 0.35, PANEL_Z - 0.14), (at + 2.02, 3.3, -8.0)))
        d = np.minimum(d, box(p, (at - 2.6, -0.5, PANEL_Z - 3.0), (at + 2.6, 3.9, PANEL_Z - 0.1)))
    d = gate_rock(p, d, GATE_BACK, 90, tall, wide=3.4, seed=5)
    d = gate_rock(p, d, GATE_ON, 270, HIGH, wide=3.4, tall=5.4, seed=6)
    return d


def _rim_stones():
    """Broken blocks along the drop to the sea, close enough to stop a foot."""
    dice = np.random.default_rng(31)
    x, made = -20.0, []
    while x < 35.5:
        size = dice.uniform(0.36, 0.78) * (1.35 if dice.random() < 0.18 else 1.0)
        made.append((x, dice.uniform(0.05, 0.2), float(rim(np.array([x]))[0]) - 0.7 + dice.uniform(-0.22, 0.22), size, dice.uniform(0, 360), dice.uniform(-0.3, 0.3)))
        x += size * dice.uniform(1.15, 1.5)
    return made


BLOCKS = _rim_stones() + [(x, y, z, s, x * 40, 0.2) for x, y, z, s in (
    (-14.4, 0.2, 9.2, 0.9), (-13.2, 0.1, 10.4, 0.55), (27.6, 0.3, 4.6, 1.1), (29.4, 0.2, 2.6, 0.7), (21.4, 0.1, 10.2, 0.6), (-0.6, 0.2, -10.9, 0.6), (5.5, 0.3, -10.7, 0.55), (11.7, 0.2, -10.6, 0.6), (-16.6, 0.4, 1.6, 0.8),
    (7.4, 0.15, 11.0, 0.7), (-17.2, 0.3, 3.4, 0.5), (-15.9, 0.15, -1.2, 0.35), (30.8, 0.3, 0.9, 0.55), (18.9, 0.3, -10.6, 0.7), (-16.9, 0.2, 6.6, 1.0))]


def stones(p):
    """What lies loose or is cut finer than the cliff: blocks, the curbs of the stairs, and the sills of the reliefs."""
    x, y, z = p.T
    d = np.full(len(p), 9.0)
    for i, (bx, by, bz, s, turned, lean) in enumerate(BLOCKS):
        near = np.hypot(x - bx, z - bz) < s * 1.6 + 0.8
        if not near.any():
            continue
        q = p[near] - [bx, by, bz]
        a = np.radians(turned)
        q = np.column_stack([q[:, 0] * np.cos(a) - q[:, 2] * np.sin(a), q[:, 1] + q[:, 0] * lean, q[:, 0] * np.sin(a) + q[:, 2] * np.cos(a)])
        block = box(q, (-s, -s * 0.9, -s * 0.72), (s, s * 0.72, s * 0.72), 0.05)
        for k in range(3): # Corners broken off.
            way = np.random.default_rng(i * 7 + k).normal(size=3)
            way /= np.linalg.norm(way)
            block = np.maximum(block, q @ way - s * 0.92)
        d[near] = np.minimum(d[near], rough(q + i * 3.1, block, 0.075, 0.6, i + 500, 4, beds=0.33))
    a, b, m = STAIR_DOWN
    tall = BALCONY[1]
    slope = tall * (1 - np.clip((x - a) / (b - a), 0, 1))
    curb = np.maximum(np.maximum(np.abs(z - m - 1.68) - 0.24 - 0.04 * noise(p, 0.8, 73, 2), y - slope - 0.42 - 0.12 * noise(p, 1.6, 71, 2)), np.maximum(np.maximum(a + 0.3 - x, x - b - 0.2), slope - 0.9 - y))
    curb = np.maximum(curb, 0.03 - np.abs((x + 0.03 * noise(p, 0.5, 74, 2)) / 1.62 % 1 - 0.5) * 1.62) # Laid in lengths.
    d = np.minimum(d, rough(p, curb, 0.05, 0.6, 72, 4))
    a, b, m = STAIR_UP
    for side in (-1, 1):
        curb = np.maximum(np.maximum(np.abs(z - m - side * 2.3) - 0.3, y - HIGH * np.clip((x - a + 0.5) / (b - a), 0, 1) - 0.40), np.maximum(np.maximum(a - 0.6 - x, x - 31.4), HIGH * np.clip((x - a - 1.2) / (b - a), 0, 1) - 0.8 - y))
        curb = np.maximum(curb, 0.02 - np.abs(x / 1.4 % 1 - 0.5) * 1.4)
        d = np.minimum(d, rough(p, curb, 0.03, 0.5, 81, 4))
    for at in PANELS:
        d = np.minimum(d, rough(p, box(p, (at - 2.15, -0.4, PANEL_Z - 1.0), (at + 2.15, 0.36, PANEL_Z + 0.55), 0.03), 0.02, 0.5, 95, 3))
    return d


def bodies(p):
    """Those who lie there, as the light meets them."""
    d = np.full(len(p), 9.0)
    low = p[:, 1] < 1.6
    for line in LINES:
        near = low & (np.hypot(p[:, 0] - line[0][0], p[:, 2] - line[0][1]) < 6)
        if near.any():
            q = beside(p[near, 0], p[near, 2], line)
            d[near] = np.minimum(d[near], np.hypot(np.linalg.norm(q, axis=1), (p[near, 1] - 0.05) * line[2] / line[3]) - line[2])
    return d


def far_mountain(p):
    """The mountain under the shelf, down to the sea 240 m below, and what stands above the cliff."""
    x, y, z = p.T
    r = np.hypot(x * 0.9 - 4, z + 95)
    wide = 105 + 0.34 * np.maximum(-y, 0) + 16 * smooth(-160, -240, y) - 0.62 * np.maximum(y, 0) - 26 * smooth(-3, 4, y)
    shelf = 6.5 * (((y + 30) / 31) % 1.0) * (y < -4)
    around = np.arctan2(z + 95, x)
    ribs = 3.5 * np.abs(np.sin(around * 14)) + 2.0 * np.abs(np.sin(around * 31 + y * 0.05))
    return rough(p, (r - wide - shelf + ribs) * 0.8, 3.0, 17.0, 23, 4, beds=9.0)


def top(x, z):
    """How high a cypress stands at a place."""
    if z > -9:
        return float(ground(np.array([x]), np.array([z]))[0]) - 0.1
    up = np.arange(12, 6, -0.05)
    return float(up[np.argmax(place(np.column_stack([np.full(len(up), x), up, np.full(len(up), z)])) < 0)]) - 0.2


def growing():
    """Where grass, thyme and broom stand: in the cracks of the beds, along the foot of the cliff and by the rim."""
    import trimesh
    dice = np.random.default_rng(3)
    made = {"grass": [], "thyme": [], "broom": []}
    for name in ("p84", "p84_dust"):
        scene = trimesh.load(ROOT / f"art/models/finale_rock/{name}.glb", process=False)
        for part, mesh in scene.geometry.items():
            if part == "solid":
                continue
            v, f = mesh.vertices, mesh.faces
            c = np.asarray(mesh.visual.vertex_attributes["color"] if "color" in getattr(mesh.visual, "vertex_attributes", {}) else mesh.visual.vertex_colors, float)
            c = c / (65535.0 if c.max() > 255 else 255.0 if c.max() > 1 else 1.0)
            n = mesh.face_normals
            middle, light = v[f].mean(1), c[f].mean(1)
            x, y, z = middle.T
            size = mesh.area_faces
            ok = (n[:, 1] > 0.72) & (y > -2.5) & (y < 27) & (z < rim(x) + 1.5) & ~((x < -17) & (y > 6) & (y < 7.1) & (z > -7)) & (np.abs(z - STAIR_UP[2]) > 2.0 + (x < 19) * -9)
            if name == "p84_dust":
                ok &= (light[:, 0] < 0.80) & (np.abs(z) > 4.0) & (x < 36)
                for a in PANELS:
                    ok &= ~((np.abs(x - a) < 1.9) & (z < -8.6))
            ok &= ~((np.abs(z - STAIR_DOWN[2]) < 1.5) & (x < -4.0) & (x > -19))
            if name == "p84":
                ok &= y > ground(x, z) * ((z > -13) & (z < rim(x)) & (x > -18) & (x < 34)) - 9 * ~((z > -13) & (z < rim(x)) & (x > -18) & (x < 34)) + 0.06
            for a in PANELS:
                ok &= ~((np.abs(x - a) < 2.7) & (z < -8.6) & (y < 4.6))
            for m in PEOPLE:
                if m[4]:
                    ok &= np.hypot(x - m[1], z - m[2]) > (3.0 if m[0] == "p84_adrian" else 1.2)
            patch = noise(middle, 2.6, 51, 3)
            for kind, share, high in (("grass", 1.1, 14), ("thyme", 0.12, 12), ("broom", 0.055, 27)):
                want = ok & (y < high) & (patch > {"grass": -0.12, "thyme": 0.05, "broom": 0.0}[kind])
                if name == "p84_dust":
                    share = share * {"grass": 0.5, "thyme": 0.0, "broom": 0.12}[kind]
                share = share * np.where(y < 5, 1.6, 0.6)
                for i in np.flatnonzero(want & (dice.random(len(f)) < size * share)):
                    made[kind].append([round(float(a), 2) for a in middle[i] - n[i] * 0.02] + [round(float(dice.uniform(0.7, 1.35)), 2), round(float(light[i, 1]), 2), round(float(light[i, 2]), 2)])
    print({k: len(m) for k, m in made.items()})
    return made


def seen(at, way, size, whole):
    way = np.array(way) / np.linalg.norm(way)
    return rock._march(whole, at, np.broadcast_to(way, at.shape), np.full(len(at), 70.0), size)


if __name__ == "__main__":
    still = lambda p: np.minimum(np.minimum(place(p), stones(p)), dust(p))
    whole = lambda p: np.minimum(still(p), bodies(p))
    only = [a for a in sys.argv[1:]]
    march = rock._march
    # What is grown over or lies under dust gets the second material.
    lying = lambda v, n: 1 - smooth(0.72, 0.93, n[:, 1] + 0.12 * noise(v, 1.2, 77, 3)) * np.where(v[:, 1] < 0.9, 0.95, 0.62)
    if not only or "rock" in only:
        rock._march = lambda _, start, way, far, size: march(whole, start, way, far, size)
        carve("p84", place, ((-46, -16, -34), (52, 42, 21)), cell=0.31, keys=KEYS, faces=180000, solid=42000, chunk=20.0, paint=lying, stands=lambda p: np.minimum(dust(p), stones(p)))
        rock._march = march
    if not only or "dust" in only:
        carve("p84_dust", dust, ((WEST, -0.6, NORTH), (EAST, 2.3, SOUTH)), cell=0.13, keys=KEYS, faces=120000, solid=22000, chunk=14.0, stands=lambda p: np.minimum(np.minimum(place(p), stones(p)), bodies(p)))
    if not only or "near" in only:
        rock._march = lambda _, start, way, far, size: march(whole, start, way, far, size)
        carve("p84_near", stones, ((-23, -1.0, -13.5), (37.5, 7.4, 14.6)), cell=0.105, keys=KEYS, faces=90000, solid=16000, chunk=14.0, stands=lambda p: np.minimum(dust(p), place(p)))
        rock._march = march
    if not only or "far" in only:
        carve("p84_far", far_mountain, ((-235, -252, -200), (240, -7, 112)), cell=3.9, keys=KEYS, faces=34000, solid=40, chunk=120.0)
    if not only or "people" in only:
        xs, zs = np.arange(WEST, EAST + 0.01, STEP), np.arange(NORTH, SOUTH + 0.01, STEP)
        gx, gz = np.meshgrid(xs, zs)
        high = np.clip((ground(gx.ravel(), gz.ravel()) + 1) * 1000, 0, 65535).astype("<u2")
        out = []
        for pose, x, z, yaw, near in PEOPLE:
            back = np.array([[x, 0.75, z]])
            light = [float(seen(back, key.at, key.size, still)[0]) for key in KEYS]
            y = float(ground(np.array([x + 0.6 * np.cos(yaw), x - 0.6 * np.cos(yaw)]), np.array([z - 0.6 * np.sin(yaw), z + 0.6 * np.sin(yaw)])).mean()) - SINK.get(pose, 0.09) - 0.05
            if pose == "p84_adrian":
                y = 0.12
            out.append([pose + ("" if near else "_far"), round(x, 3), round(y, 3), round(z, 3), round(yaw, 3), round(light[0], 2), round(light[1], 2)])
        (ROOT / "data/finale/p84_ground.json").write_text(json.dumps({"west": WEST, "north": NORTH, "step": STEP, "wide": len(xs), "deep": len(zs), "heights": base64.b64encode(high.tobytes()).decode(),
                                                                      "people": out, "cypresses": [[x, round(top(x, z), 2), z, size] for x, z, size in CYPRESSES], "growing": growing()}))
        print(len(out), "people")
