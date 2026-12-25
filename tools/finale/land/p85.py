#!/usr/bin/env python3
"""85, the orchard: a wide terrace between a marble cliff and the open sea. See docs/divine_comedy.md.

  tools/finale/land/p85.py [ground|cliff|far ...]

The terrace is a piece of a ring round the mountain. Places on it are given as `s`, meters along the way
(south, the way on, is positive), and `out`, meters from the cliff toward the sea. `on(s, out)` gives x and z.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import rock
from rock import *

SUN = np.array([-0.735, 0.30, 0.61]) / np.linalg.norm([-0.735, 0.30, 0.61])
MIDDLE_X, CLIFF_R, ALONG_R = 110.0, 97.0, 104.0 # The mountain's axis, the foot of the cliff, and where `s` is measured.
TREE = (-4.0, 11.0) # Dante's tree, in the middle of the way.
POOL_R = 2.75 # The water round its roots.
RING = (14.0, 6.8) # The open earth.
RING_R = 2.2
GATE_BACK = (-30.5, 9.5)
GATE_ON = (21.4, 1.4)
LEDGE_Y = 8.4
LEDGE_R = 2.9 # Its middle is 2 m before the doorway, toward the ring.
LIP = (7.2, 15.6) # Where the water goes back into the rock: out and height.
EDGE = 23.5
RILLS = [
    # From the pool to the ring, which it never quite reaches, and to the basins.
    [(-1.4, 9.0), (2.0, 7.6), (5.5, 7.9), (8.6, 6.9), (11.2, 6.8)],
    [(-3.0, 14.0), (0.5, 17.0), (4.5, 16.2), (8.5, 16.6), (13.0, 20.0), (17.0, 24.5)],
    [(-7.0, 12.0), (-11.0, 13.6), (-15.0, 12.4), (-19.5, 14.0), (-23.0, 20.0), (-24.0, 24.5)],
]


def on(s, out):
    a = np.asarray(s) / ALONG_R
    return MIDDLE_X - (CLIFF_R + out) * np.cos(a), (CLIFF_R + out) * np.sin(a)


def ledge():
    """The middle of the ledge before the doorway, and how the doorway is turned."""
    g, r = np.array(on(*GATE_ON)), np.array(on(*RING))
    way = (r - g) / np.linalg.norm(r - g)
    return g + way * 2.0, float(np.degrees(np.arctan2(way[0], way[1])) % 360)


def back(x, z):
    """`s` and `out` of a place."""
    return ALONG_R * np.arctan2(z, MIDDLE_X - x), np.hypot(MIDDLE_X - x, z) - CLIFF_R


def yaw_at(s, turn=0.0):
    """Degrees to face along the way on, and `turn` to the left of that, toward the cliff."""
    return np.degrees(s / ALONG_R) + turn


def flat_noise(a, b, wide, seed, octaves=2):
    return noise(np.column_stack([a, np.full(len(a), 0.5), b]), wide, seed, octaves)


def way(s):
    """How far out the middle of the path is."""
    return 11.0 + 1.6 * np.sin((s + 4) / 9.0) * np.clip(np.abs(s + 4) / 8, 0, 1)


def from_way(s, out):
    """Meters to the paved path, which parts round the pool. Negative on it."""
    straight = np.abs(out - way(s)) - 1.9
    round_ = np.abs(np.hypot(s - TREE[0], out - TREE[1]) - 4.6) - 1.5
    toward = seg(s, out, (9.0, 11.5), (15.0, 8.8)) - 1.1
    return np.minimum(np.minimum(straight, round_), toward)


def seg(s, out, a, b):
    a, b = np.array(a, float), np.array(b, float)
    ab = b - a
    t = np.clip(((s - a[0]) * ab[0] + (out - a[1]) * ab[1]) / (ab @ ab), 0, 1)
    return np.hypot(s - a[0] - t * ab[0], out - a[1] - t * ab[1])


def smooth(points, n=8):
    """A soft line through points."""
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    result = []
    for i in range(1, len(p) - 2):
        for t in np.arange(n) / n:
            result.append(0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t ** 2 + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return np.array(result + [p[-2]])


def from_rills(s, out):
    best = np.full(len(s), 1e3)
    for line in RILLS:
        soft = smooth(line, 5)
        for a, b in zip(soft[:-1], soft[1:]):
            best = np.minimum(best, seg(s, out, a, b))
    return best


def ground(s, out):
    """The height of the terrace."""
    path = from_way(s, out)
    level = np.clip(path / 2.5, 0, 1)
    h = (0.34 * flat_noise(s, out, 9.0, 5) + 0.10) * level * (1 - 0.75 * ease(14.0, 18.5, out))
    h += 0.16 * np.clip((1.8 - out) / 1.8, 0, 1) ** 2 * 3 # Rubble at the foot of the cliff.
    # Slabs of the pavement, a little higher and lower.
    slabs = flat_noise(np.floor(s / 1.7 + 0.35 * np.floor(out / 1.3)) * 5.3, np.floor(out / 1.3) * 3.7, 1.0, 9, 1)
    h += 0.018 * slabs * (1 - level)
    # Open earth, level.
    for (at, r) in ((RING, RING_R + 1.4), (TREE, POOL_R + 1.2)):
        near = np.clip(1.6 - np.hypot(s - at[0], out - at[1]) / r, 0, 1) ** 0.6
        near = np.clip(near * 1.3, 0, 1)
        h = h * (1 - near)
    rill = from_rills(s, out)
    h -= 1.15 * ease(15.5, EDGE - 0.5, out) # Toward the sea it falls away a little.
    h -= 0.21 * np.clip(1 - (rill / 0.33) ** 4, 0, 1) * (np.hypot(s - RING[0], out - RING[1]) > RING_R + 0.2)
    return h


def steps(high):
    """The same height in beds, each with a tread and a rounded brow."""
    b = high / BED
    return (np.floor(b) + ease(0.55, 1.0, b - np.floor(b))) * BED


def ease(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def stands_out(which, along, wide, seed):
    """From 0 to 1, how far each bed stands out, changing softly along it."""
    q = along / wide + which * 0.37
    i = np.floor(q)
    f = ease(0.25, 0.75, q - i)
    hash_ = lambda k: rock._hash(np.column_stack([which, k, np.zeros_like(k)]).astype(np.int64), seed)
    return hash_(i) * (1 - f) + hash_(i + 1) * f


BED = 1.45 # How thick the beds of the cliff are.


def bed(s, y):
    """Which layer of the marble a place is in. The beds slope gently, and swell. Also in p85_land.gdshader."""
    return y + 0.085 * s + 0.45 * flat_noise(s, y * 0.3, 10.0, 41, 2)


def cliff_face(s, y):
    """How far out the cliff stands at a height."""
    b = bed(s, y) / BED
    b = b + 0.30 * np.sin(b * 2.3 + 0.7) # Some beds are thick and some thin.
    which = np.floor(b)
    layer = b - which
    # Every bed is broken into blocks. They stand out by their own amounts, with a crack between two.
    q = s / (2.3 + 1.9 * rock._hash(np.column_stack([which, which * 0, which * 0]).astype(np.int64), 61)) + which * 0.37 + 0.10 * flat_noise(s, y, 1.6, 63, 2)
    i = np.floor(q)
    beside = np.minimum(q - i, i + 1 - q)
    block = rock._hash(np.column_stack([which, i, np.zeros_like(i)]).astype(np.int64), 62)
    each = 0.55 * stands_out(which, s, 6.5, 12) + 0.45 * block
    fallen = (block < 0.16) * ease(1.5, 3.0, y)
    # A bed is undercut below, flat before and worn at its brow, some more than others.
    worn = 0.10 + 0.22 * rock._hash(np.column_stack([which, i, np.ones_like(i)]).astype(np.int64), 64)
    ledge = 1.05 * each - 0.75 * fallen - 0.45 * ease(0.16, 0.03, layer) - 0.34 * ease(1 - worn, 1.0, layer) - 0.42 * ease(0.055, 0.0, beside)
    folds = 1.5 * np.abs(np.sin(s * 0.15 + 0.6 + 0.02 * y)) + 0.8 * np.abs(np.sin(s * 0.37 + 0.12 * y + 2.0)) + 0.5 * flat_noise(s, y, 4.0, 13, 3)
    folds = folds * (0.45 + 0.55 * ease(2.0, 6.0, y))
    # Two long ledges where things grow, and the cliff stands back above them.
    t = y + 0.05 * s + 0.6 * flat_noise(s, s * 0, 8.0, 15, 2)
    back = 0.13 * np.maximum(y, 0) + 1.5 * ease(5.6, 6.5, t) + 1.7 * ease(12.4, 13.5, t) + 1.6 * ease(18.6, 19.6, t)
    brow = 0.9 * ease(3.4, 5.0, t) * ease(6.2, 5.6, t) + 0.8 * ease(9.8, 11.8, t) * ease(13.0, 12.3, t)
    return -0.55 + ledge + folds * 0.62 - back + brow


def land(p, fine=True):
    x, y, z = p.T
    s, out = back(x, z)
    q = np.column_stack([out, y, s]) # The ring, laid straight.
    cliff = (out - cliff_face(s, y)) * 0.8
    cliff = np.maximum(cliff, (y - 24 - 0.9 * np.sin(s * 0.3) - 0.6 * flat_noise(s, out, 4.0, 17, 2)) * 0.9)
    # The rock that leans over the tree, and the mouth the water goes back into.
    beak = tube(q, [(-3, 14.5, TREE[0] - 0.5), (2.5, 17.0, TREE[0]), (LIP[0] + 0.6, 17.9, TREE[0])], [4.2, 3.6, 1.9])
    cliff = join(cliff, beak, k=1.6)
    mouth = tube(q, [(LIP[0] + 0.1, LIP[1] - 0.6, TREE[0]), (LIP[0] - 0.4, LIP[1] + 0.9, TREE[0]), (LIP[0] - 2.4, LIP[1] + 2.0, TREE[0])], [0.95, 0.75, 0.6])
    cliff = cut(cliff, mouth, k=0.25)
    # The buttress with the doorway, out of reach.
    gx, gz = on(*GATE_ON)
    (lx, lz), gate_yaw = ledge()
    a = np.arctan2(z - lz, x - lx)
    buttress = np.maximum(np.hypot(x - lx, z - lz) - LEDGE_R - 0.09 * (LEDGE_Y - y) - 0.16 * np.sin(a * 9 + y * 0.6) * np.clip((LEDGE_Y - y) / 2, 0, 1), y - LEDGE_Y)
    behind = np.maximum(np.maximum(out - 2.6, np.abs(s - GATE_ON[0] - 0.8) - 4.6 - 0.1 * (LEDGE_Y - y)), y - LEDGE_Y)
    buttress = np.minimum(buttress, behind)
    cliff = join(cliff, buttress * 0.9, k=0.5)
    # Spurs that end the terrace at both sides.
    north = np.maximum(s + 30.2 + 2.0 * np.sin(out * 0.31 + 1) + 0.12 * y, out - 21.5 + 0.35 * np.maximum(y, 0))
    north = np.maximum(north, y - steps(8.6 - 0.52 * out + 1.6 * flat_noise(s, out, 4.5, 18, 2)))
    north = north + 0.9 * (0.5 - stands_out(np.floor(bed(s, y) / BED), out, 5.0, 19)) * ease(0.5, 2.5, y)
    south = np.maximum(31.5 - s + 1.8 * np.sin(out * 0.27) + 0.13 * y, out - 20.0 + 0.4 * np.maximum(y, 0))
    south = np.maximum(south, y - steps(8.4 - 0.50 * out + 1.8 * flat_noise(s, out, 4.5, 22, 2)))
    south = south + 0.9 * (0.5 - stands_out(np.floor(bed(s, y) / BED), out, 5.0, 23)) * ease(0.5, 2.5, y)
    cliff = join(cliff, north * 0.85, south * 0.85, k=1.2)
    d = rough(q, cliff, 0.20, 1.1, 31, 4)
    # The terrace, and the drop beyond its edge.
    edge = EDGE + 1.1 * flat_noise(s, s * 0, 7.0, 41, 3)
    drop = out - edge - 0.18 * np.maximum(-y, 0) - 0.5 * flat_noise(s, y, 3.0, 43, 3)
    floor_ = np.maximum(y - ground(s, out), drop * 0.8)
    # What is left of a rim: low stones, and long open places where the sea shows.
    high = -1.2 + 1.05 * np.clip(flat_noise(s, s * 0, 3.4, 47, 2) * 1.6 + 0.35, 0, 1)
    rim = np.maximum(np.abs(out - edge + 0.75) - 0.55, y - high)
    rim = rough(q, rim, 0.28, 1.3, 49, 3)
    d = np.minimum(np.minimum(d, floor_), np.maximum(rim, -1.4 - y))
    # Stones that fell long ago.
    for i, (a, o, r) in enumerate([(-22, 2.6, 0.9), (-9.5, 2.2, 0.8), (-7.6, 1.7, 1.1), (2.2, 2.0, 1.0), (10.2, 2.0, 0.8), (27.5, 5.0, 1.2), (29, 9.5, 1.4), (-28.2, 16.5, 1.1), (-27.2, 18.7, 0.8), (12.2, 21.6, 0.6)]):
        low = ground(np.array([float(a)]), np.array([float(o)]))[0]
        stone = (np.linalg.norm((q - [o, low + 0.12 * r, a]) / [1.2, 0.72, 0.95], axis=1) - r) * 0.72
        d = np.minimum(d, rough(q, stone, 0.3, 1.4, 60 + i, 3))
    # Doorways.
    bx, bz = on(*GATE_BACK)
    d = gate_rock(p, d, (bx, bz), yaw_at(GATE_BACK[0]), 0.0, wide=3.4, tall=5.2, seed=3)
    d = gate_rock(p, d, (gx, gz), gate_yaw, LEDGE_Y, wide=3.5, tall=5.0, seed=7)
    near = np.hypot(x - lx, z - lz)
    flat = np.minimum(np.maximum(d, y - LEDGE_Y), np.maximum(near - LEDGE_R - 0.1, y - LEDGE_Y))
    d = np.where((np.abs(y - LEDGE_Y) < 1.0) & (near < LEDGE_R - 0.15), flat, d)
    return d


def is_ground(p, more=0.0):
    """Negative where the finer model of the terrace is."""
    s, out = back(p[:, 0], p[:, 2])
    return np.maximum(np.maximum(1.3 - more - out, out - 22.0 - more), np.maximum(np.maximum(-28.5 - more - s, s - 29.0 - more), np.maximum(p[:, 1] - 0.95 - more, -1.4 - more - p[:, 1])))


def crowns(p):
    """The shade under the trees, roughly."""
    from p85_places import TREES
    d = np.full(len(p), 1e3)
    for s, out, r, high in [(t["s"], t["out"], t["r"], t["high"]) for t in TREES]:
        x, z = on(s, out)
        d = np.minimum(d, np.linalg.norm((p - [x, high, z]) / [1, 0.7, 1], axis=1) - r * 0.8)
    return np.maximum(d, 0.35) # Leaves let light through.


def paint(v, n):
    """1 is bare marble, 0 is grass."""
    s, out = back(v[:, 0], v[:, 2])
    path = from_way(s, out)
    blot = flat_noise(s, out, 3.2, 71, 4)
    fine = flat_noise(s, out, 0.7, 73, 2)
    grass = np.clip((path + 0.55 + blot * 1.6 + fine * 0.5) / 0.9, 0, 1)
    # Tufts in the joints of the pavement.
    joint_s = np.abs((s / 1.7 + 0.35 * np.floor(out / 1.3)) % 1 - 0.5) > 0.44
    joint_o = np.abs((out / 1.3) % 1 - 0.5) > 0.44
    grass = np.maximum(grass, (joint_s | joint_o) * np.clip(0.55 + fine, 0, 0.8))
    grass *= np.clip((n[:, 1] - 0.72) / 0.18, 0, 1)
    grass *= np.where(np.abs(v[:, 1]) < 1.3, 1.0, np.clip(0.35 + blot * 1.4, 0, 1))
    grass *= np.clip(from_rills(s, out) / 0.35 - 0.7, 0, 1)
    ring = np.hypot(s - RING[0], out - RING[1]) - RING_R
    grass *= np.clip(ring / 0.5, 0, 1) * np.clip((np.hypot(s - TREE[0], out - TREE[1]) - POOL_R - 0.6) / 0.4, 0, 1)
    return 1 - grass


def far(p):
    """The mountain itself: terrace over terrace above and below, and the capes to either side, down into the sea."""
    x, y, z = p.T
    r, a = np.hypot(MIDDLE_X - x, z), np.arctan2(z, MIDDLE_X - x)
    s = a * ALONG_R
    capes = 50 * np.exp(-((a - 1.22) / 0.19) ** 2) + 44 * np.exp(-((a + 1.10) / 0.17) ** 2) + 17 * np.exp(-((a - 0.74) / 0.10) ** 2) + 12 * np.exp(-((a + 0.66) / 0.10) ** 2)
    t = y + 1.5 + ease(38, 60, np.abs(s)) * (3.5 * flat_noise(x, z, 55.0, 81, 2))
    level = np.floor(t / 26.0)
    f = t / 26.0 - level
    up = np.maximum(level + 1, 0)
    wall = 122 - up * 20 - np.where(level >= 0, f * 6, 0) + np.where(level < 0, (-1 - level) * 10 + (1 - f) * 7, 0)
    b = (y + 0.085 * s + 4 * noise(p, 45.0, 85, 2)) / 5.4
    which = np.floor(b)
    layer = b - which
    ledge = 3.4 * stands_out(which, s, 26.0, 87) - 1.5 * ease(0.22, 0.02, layer) - 1.0 * ease(0.7, 1.0, layer)
    gullies = 5.0 * np.abs(np.sin(a * 9 + 0.7 + y * 0.004)) ** 0.8 + 2.6 * np.abs(np.sin(a * 24 + y * 0.012)) - 4.5
    d = (r - (wall + ledge + gullies + capes * (1 - np.clip(y / 170, 0, 1)))) * 0.72
    d = rough(p, d, 2.4, 15.0, 83, 4)
    # Hollow where the near models are.
    hole = np.maximum(np.maximum(np.abs(s) - 35.0, 97 - 12 - r), np.maximum(-11.5 - y, y - 26.0))
    return np.maximum(d, -hole)


def far_paint(v, n):
    blot = noise(v, 14.0, 91, 3)
    return 1 - np.clip((n[:, 1] - 0.52 + blot * 0.35) / 0.25, 0, 1)


if __name__ == "__main__":
    wanted = sys.argv[1:] or ["ground", "cliff", "far"]
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
    keys = [Key(tuple(SUN), 60, 0.05, sun=True)]
    if "ground" in wanted:
        carve("p85_ground", lambda p: np.maximum(land(p), is_ground(p)), ((-17, -1.5, -31), (13, 1.1, 32)), cell=0.13, keys=keys, faces=60000, solid=60000, chunk=12, paint=paint, stands=crowns)
    if "cliff" in wanted:
        carve("p85_cliff", lambda p: np.maximum(land(p), -is_ground(p, -0.35)), ((-20, -16, -42), (24, 25, 42)), cell=0.17, keys=keys, faces=135000, solid=60000, chunk=20, paint=paint, stands=crowns)
    if "far" in wanted:
        carve("p85_far", far, ((-110, -62, -205), (125, 118, 205)), cell=2.4, keys=keys, faces=40000, solid=300, chunk=70, paint=far_paint)
        carve("p85_low", far, ((-220, -312, -330), (125, -54, 330)), cell=8.0, keys=keys, faces=6000, solid=300, chunk=200, paint=far_paint)
