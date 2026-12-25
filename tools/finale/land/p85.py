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
    h = 0.34 * flat_noise(s, out, 9.0, 5) * level + 0.10 * level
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
    h -= 0.21 * np.clip(1 - (rill / 0.33) ** 4, 0, 1) * (np.hypot(s - RING[0], out - RING[1]) > RING_R + 0.2)
    return h


def cliff_face(s, y):
    """How far out the cliff stands at a height."""
    big = 1.5 * flat_noise(s, y * 0.25, 11.0, 21, 2)
    lean = -0.05 * y - 0.35 * np.clip(y - 6, 0, 30) * 0.12
    # Beds of marble that dip gently, each a little farther out or in than the next.
    q = y + 0.055 * s + 0.5 * flat_noise(s, y * 0.1, 14.0, 23, 2)
    thick = 2.1
    i = np.floor(q / thick)
    f = q / thick - i
    step = lambda k: (np.modf(np.abs(np.sin(k * 127.1 + 3.7)) * 43758.5)[0] - 0.5)
    ease = np.clip((f - 0.86) / 0.14, 0, 1)
    beds = step(i) * (1 - ease) + step(i + 1) * ease
    joint = -0.26 * np.exp(-((f - 0.93) / 0.06) ** 2)
    # Blocks between upright joints, some of them fallen out.
    wide = 2.6 + 1.4 * step(i * 3 + 1)
    c = s / wide + step(i * 5 + 2) * 3 + 0.12 * flat_noise(s, y, 1.5, 27, 2)
    j, g = np.floor(c), c - np.floor(c)
    here, beyond = step(j * 7 + i * 13), step((j + 1) * 7 + i * 13)
    turn = np.clip((g - 0.88) / 0.12, 0, 1)
    blocks = (here * (1 - turn) + beyond * turn) * 0.75
    blocks -= 0.9 * np.clip(-here - 0.42, 0, 0.08) / 0.08 * (1 - ease)
    crack = -0.20 * np.exp(-((g - 0.94) / 0.045) ** 2) * (1 - ease)
    return big + lean + beds * 1.0 + joint + blocks + crack


def land(p, fine=True):
    x, y, z = p.T
    s, out = back(x, z)
    q = np.column_stack([out, y, s]) # The ring, laid straight.
    cliff = (out - cliff_face(s, y)) * 0.8
    cliff = np.maximum(cliff, (y - 24 - 0.6 * np.sin(s * 0.3)) * 0.9)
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
    north = np.maximum(s + 30.2 + 2.0 * np.sin(out * 0.31 + 1) + 0.12 * y, out - 25.5 + 0.35 * np.maximum(y, 0))
    north = np.maximum(north, y - 13 + 0.42 * out)
    south = np.maximum(31.5 - s + 1.8 * np.sin(out * 0.27) + 0.13 * y, out - 26.0 + 0.4 * np.maximum(y, 0))
    south = np.maximum(south, y - 15 + 0.5 * out)
    cliff = join(cliff, north * 0.85, south * 0.85, k=1.2)
    d = rough(q, cliff, 0.34, 1.7, 31, 4, beds=0.7)
    # The terrace, and the drop beyond its edge.
    edge = EDGE + 1.1 * flat_noise(s, s * 0, 7.0, 41, 3)
    drop = out - edge - 0.18 * np.maximum(-y, 0) - 0.5 * flat_noise(s, y, 3.0, 43, 3)
    floor_ = np.maximum(y - ground(s, out), drop * 0.8)
    # A broken rim.
    high = 0.25 + 0.75 * np.clip(flat_noise(s, s * 0, 4.2, 47, 2) + 0.35, 0, 1)
    rim = np.maximum(np.abs(out - edge + 0.75) - 0.55, y - high)
    rim = rough(q, rim, 0.28, 1.3, 49, 3)
    d = np.minimum(np.minimum(d, floor_), np.maximum(rim, -0.8 - y))
    # Stones that fell long ago.
    for i, (a, o, r) in enumerate([(-22, 2.6, 0.9), (-9.5, 2.2, 0.8), (-7.6, 1.7, 1.1), (2.2, 2.0, 1.0), (10.2, 2.0, 0.8), (27.5, 5.0, 1.2), (29, 9.5, 1.4), (-28.2, 16.5, 1.1), (-27.2, 18.7, 0.8), (12.2, 21.6, 0.6)]):
        stone = (np.linalg.norm((q - [o, 0.12 * r, a]) / [1.2, 0.72, 0.95], axis=1) - r) * 0.72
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
    """The mountain itself: its flanks below and above, and the capes to either side."""
    x, y, z = p.T
    r, a = np.hypot(MIDDLE_X - x, z), np.arctan2(z, MIDDLE_X - x)
    capes = 58 * np.exp(-((a - 1.15) / 0.20) ** 2) + 46 * np.exp(-((a + 1.05) / 0.17) ** 2) + 30 * np.exp(-((a - 0.72) / 0.10) ** 2)
    rise = y + 5 * flat_noise(x, z, 60.0, 81, 2)
    level = np.floor((rise + 1.5) / 26.0)
    f = (rise + 1.5) / 26.0 - level
    # Terraces: a wall, then a step.
    wall = level + np.clip((f - 0.12) / 0.1, 0, 1) * 0.0
    out = 122 - wall * 21 - f * 6 + capes * (1 - np.clip(y / 170, 0, 1))
    d = (r - out) * 0.75
    d = rough(p, d, 6.5, 30.0, 83, 4, beds=9.0)
    # Hollow where the near models are.
    hole = np.maximum(np.maximum(np.abs(np.arctan2(z, MIDDLE_X - x)) * 104 - 37.5, 97 - 12 - r), np.maximum(-13.0 - y, y - 23.0))
    return np.maximum(d, -hole)


def far_paint(v, n):
    blot = noise(v, 14.0, 91, 3)
    return 1 - np.clip((n[:, 1] - 0.62 + blot * 0.35) / 0.2, 0, 1)


if __name__ == "__main__":
    wanted = sys.argv[1:] or ["ground", "cliff", "far"]
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
    keys = [Key(tuple(SUN), 60, 0.05, sun=True)]
    if "ground" in wanted:
        carve("p85_ground", lambda p: np.maximum(land(p), is_ground(p)), ((-17, -1.5, -31), (13, 1.1, 32)), cell=0.13, keys=keys, faces=110000, solid=60000, chunk=12, paint=paint, stands=crowns)
    if "cliff" in wanted:
        carve("p85_cliff", lambda p: np.maximum(land(p), -is_ground(p, -0.35)), ((-20, -16, -42), (24, 25, 42)), cell=0.24, keys=keys, faces=170000, solid=60000, chunk=20, paint=paint, stands=crowns)
    if "far" in wanted:
        carve("p85_far", far, ((-150, -206, -260), (125, 120, 260)), cell=3.6, keys=keys, faces=50000, solid=300, chunk=130, paint=far_paint)
