#!/usr/bin/env python3
"""86, the fire and the garden: a terrace at night, a stair in a cleft, and the top of the mountain.

  tools/finale/land/p86.py [crags] [terrace] [stair] [garden] [skirts] [hall]

What stands in the garden comes from tools/finale/p86_garden.py. See docs/divine_comedy.md.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import rock
from rock import *

# The terrace is an arc round (0, -100). East is +x, and the player walks east with the cliff on the left.
MIDDLE, TURN = np.array([0.0, -100.0]), 120.0
HALF = 3.3 # Of its width.
START = np.radians(-20) # Where the way back stands.
FIRE = (-5.6, 5.6) # Where the wall of fire begins and ends, in x.
STAIR = np.array([(8.5, 0.0, 19.4), (15.5, 2.2, 19.0), (22.5, 5.6, 14.4), (29.0, 9.1, 7.6), (35.0, 12.0, 1.6)])
TOP = 12.0
SUN = np.array([0.952, 0.245, 0.18]) / np.linalg.norm([0.952, 0.245, 0.18])
FLAME = (-4.0, 4.6, 19.2)
KEYS = [Key(FLAME, 48, 0.3), Key(tuple(SUN), 90, 0.05, sun=True)]
GLOW = (64.0, 16.5, 3.0) # The seven flames, which take over from the fire up in the garden.
JETS = [(-19.5, 1.0, 0.7), (-16.2, 3.4, 0.9), (-13.6, 0.9, 1.0), (-11.0, 4.6, 1.2), (-9.2, 1.6, 1.3), (-7.4, 5.6, 1.5)] # Cracks in the cliff that burn: x, height, size.
BOULDERS = [(-33.0, -2.6, 0.9), (-31.4, -2.2, 0.5), (-24.5, -2.7, 1.0), (-22.8, -2.0, 0.45), (-15.0, -2.6, 0.55), (-27.0, 2.6, 0.55), (-18.0, 2.75, 0.45), (-36.5, 2.5, 0.6), (9.0, -2.7, 0.7), (-9.8, 2.9, 0.4)] # x, how far out from the middle, size.

# The garden.
BED, WATER = 0.62, TOP - 0.24 # How deep the streams are cut, and how high the water stands.
LETHE = np.array([(112.5, 11.5), (106, 15.5), (97, 15.2), (87, 13.6), (77, 15.0), (68, 14.2), (60.5, 14.6), (54.8, 11.5), (51.6, 5.5), (51.0, -2), (49.0, -10), (50.5, -19), (48.5, -29), (47, -46)])
EUNOE = np.array([(112.5, 11.5), (117.5, 15.0), (122, 17.6), (126.5, 22.5), (134, 27)])
STEPS = [(101.6, 17.6), (101.9, 16.7), (101.6, 15.8), (102.0, 14.9), (101.7, 14.0)] # Stones to cross by, x and z.
WAY = np.array([(35, 1.6), (39.5, 0.2), (44, 0.4), (48.2, 1.6), (48.3, 6.5), (50.6, 12.8), (55.6, 17.6), (62, 18.3), (70, 17.6), (78, 18.6), (88, 17.6), (96, 19), (101.6, 18.8), (101.8, 12.6), (106, 8.6), (112, 6.0), (118, 1.0), (124, -1)]) # Trodden grass.
ACROSS_THERE = np.array([(48.2, 1.6), (51.0, 1.2), (55, 1.6), (60, 2.6), (62.5, 3)])
# What stands in the garden: x, z, the way it looks (0 is south, 90 east), and how much room it needs.
SPOTS = {
    "matelda": (53.9, -1.2, 268, 1.6), "chariot": (95.0, 3.0, 270, 3.6), "griffin": (90.6, 3.0, 270, 2.6), "tree": (110.0, -2.6, 0, 3.4), "fountain": (112.5, 11.5, 0, 2.6),
    "canto_28": (46.4, 6.6, 190, 1.8), "canto_29": (61.0, 20.8, 186, 1.8), "canto_30": (84.0, 20.9, 174, 1.8), "canto_31": (99.0, -6.4, 11, 1.8), "canto_32": (105.6, 4.4, 315, 1.8), "canto_33": (116.4, 7.6, 262, 1.8),
    "bench": (73.0, 20.7, 180, 1.8), "arch": (124.0, -1.0, 270, 4.0),
}
CANDLES = [(61.0 + 0.5 * abs(i - 3) ** 1.3, 3.0 + 1.62 * (i - 3)) for i in range(7)]
ELDERS = [(65.8 + 1.72 * row, 3.0 + side * (1.05 + 0.08 * (row % 3)), row, side) for row in range(12) for side in (-1, 1)]
BEASTS = {"man": (87.6, -1.7), "lion": (87.6, 7.7), "ox": (99.2, 7.9), "eagle": (99.2, -2.0)}
ROUND = [(95.4, -4.4, 1.25, 3), (94.8, 9.9, 1.45, 4)] # Those who dance: the middle of each ring, how wide it is and how many.
LAST = [(102.0, 1.6), (102.0, 3.4), (104.0, 0.9), (104.0, 2.3), (105.4, 0.4), (105.6, 1.8), (107.4, 1.6)]

# The garden breaks off toward the sun. What the bays bit out of its edge: x, z and how wide.
BAYS = [(131.0, 9.6, 9.0), (131.0, -15.5, 12.5)]
MOUND = 0.9 # How far the ground rises to the arch, under steps that stand round it.
LEDGES = [4.6, 4.15, 3.7, 3.25, 2.8, 2.35] # Their edges, from the arch.
# Needles of rock that the garden has lost, with grass still on them: x, z, height, width.
CRAGS = [(130.8, -11.5, 11.4, 2.7), (137.6, -8.0, 7.6, 2.0), (133.4, 8.4, 10.6, 2.3), (141.0, 4.6, 5.2, 2.6), (126.0, -20.0, 10.2, 2.9), (144.0, -15.0, 3.0, 3.0)]
OUTLINE = (81.0, -3.0, 47.0, 41.0) # Its middle and half its size.


def arc(x):
    """The middle of the terrace at an x."""
    return MIDDLE[1] + np.sqrt(TURN ** 2 - x ** 2)


def along(points, p):
    """The nearest place on a line of points, seen from above: how far away, and its own height if it has one."""
    q = p[:, [0, 2]]
    flat = points[:, [0, 2]] if points.shape[1] == 3 else points
    best, high, went = np.full(len(q), 1e9), np.zeros(len(q)), np.zeros(len(q))
    past = 0.0
    for i in range(len(flat) - 1):
        ab = flat[i + 1] - flat[i]
        size = np.hypot(*ab)
        t = np.clip((q - flat[i]) @ ab / size ** 2, 0, 1)
        far = np.linalg.norm(q - flat[i] - t[:, None] * ab, axis=1)
        near = far < best
        best = np.where(near, far, best)
        if points.shape[1] == 3:
            high = np.where(near, points[i, 1] + t * (points[i + 1, 1] - points[i, 1]), high)
        went = np.where(near, past + t * size, went)
        past += size
    return best, high, went


def smooth(points, step=0.6):
    """A line with its corners rounded."""
    p = np.concatenate([[2 * points[0] - points[1]], points, [2 * points[-1] - points[-2]]])
    made = []
    for i in range(1, len(p) - 2):
        n = max(2, int(np.linalg.norm(p[i + 1] - p[i]) / step))
        for t in np.linspace(0, 1, n, endpoint=False):
            made.append(0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t ** 2 + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return np.array(made + [points[-1]])


STAIR_LINE, LETHE_LINE, EUNOE_LINE = smooth(STAIR), smooth(LETHE), smooth(EUNOE)


def tilted(p):
    """The beds of the rock slope a little."""
    q = p.copy()
    q[:, 1] += 0.10 * p[:, 0] - 0.05 * p[:, 2]
    return q


def broken(p, d, seed, much=1.0):
    """Marble as it breaks: great blocks between upright joints, set back at each bed, and rougher where it is thin."""
    near = np.abs(d) < 3.6 * much
    if not near.any():
        return d
    q = tilted(p[near])
    # Every bed stands forward or back by its own amount, and so does every block in it.
    bed = q[:, 1] / 2.35 + 0.35 * noise(q * [1, 0, 1], 9, seed, 1)
    row = np.floor(bed)
    in_bed = bed - row
    across = (q[:, 0] * 0.93 + q[:, 2] * 0.37) / 3.1 + row * 0.413 + 0.25 * noise(q, 4, seed + 1, 1)
    block = np.floor(across)
    of = np.modf(np.abs(np.sin(row * 12.9 + block * 78.2 + seed) * 43758.5))[0]
    joint = np.minimum(in_bed, 1 - in_bed) * 2.35
    crack = np.minimum(across - block, 1 - across + block) * 3.1
    deep = 0.75 * of + 0.55 * np.exp(-(joint / 0.16) ** 2) + 0.45 * np.exp(-(crack / 0.16) ** 2)
    deep += 0.55 * noise(q * [1, 0.55, 1], 3.6, seed + 2, 4) + 0.35 * (0.5 - np.abs(noise(q, 1.5, seed + 3, 3)))
    d = d.copy()
    d[near] += deep * much
    return d


RAMP = [0.3] # The rock lies this far under the steps. For whoever climbs, it is a ramp along their edges.


def terrace(p):
    x, y, z = p.T
    r = np.hypot(x - MIDDLE[0], z - MIDDLE[1]) - TURN # 0 on the middle of the path.
    wave = 0.5 * np.sin(x * 0.31) + 0.35 * np.sin(x * 0.83 + 1)
    # The cliff leans back in great steps.
    lean = 0.10 * np.maximum(y, 0) + 0.85 * np.clip((y - 6.2 + wave) / 0.5, 0, 1) + 1.2 * np.clip((y - 11.5 - wave) / 0.6, 0, 1)
    cliff = r + HALF + 0.35 * wave + lean
    # Seen from the garden the mountain ends here in a broken crest, lower toward the garden.
    crest = 17.5 + 1.5 * np.sin(x * 0.21) - 4.2 * np.clip((x - 13) / 13, 0, 1) - 0.62 * np.maximum(-(r + HALF) - 4.5, 0) + 2.0 * noise(p * [1, 0.1, 1], 5.0, 7, 3)
    far, high, went = along(STAIR_LINE, p)
    crest = np.maximum(crest, high + 2.3 + 0.5 * np.sin(went * 1.3) - 0.9 * np.maximum(far - 2.7, 0))
    ledge = np.maximum((y - 0.0) * 0.95, r - HALF - 0.25 * np.sin(x * 1.3) - 0.3 * np.sin(x * 0.47 + 2) + 0.22 * np.minimum(y, 0))
    # Past the fire a shoulder of the mountain closes the view, with the stair cut into it.
    shoulder = np.maximum(np.maximum(r - HALF - 1.5 + 0.10 * y, 13.4 - 0.12 * y - x), y - (14.6 + 0.9 * np.sin(x * 0.7) - 0.9 * np.maximum(x - 29, 0)))
    mass = broken(p, np.maximum(join(cliff, shoulder, k=1.0), (y - np.maximum(crest, 7.0)) * 0.8), 3)
    wide = 1.75 + 0.10 * np.maximum(y - high, 0) + 0.25 * np.sin(went * 0.7)
    cleft = -broken(p, -np.maximum(far - wide, high - RAMP[0] - y), 13, 0.55)
    cleft = np.maximum(cleft, high - RAMP[0] - y)
    # Where the garden lies, this rock stays under it.
    mass = np.where(x > 31, np.maximum(mass, y - (TOP - 0.35 + 2.6 * np.clip((far - 2.2) / 1.5, 0, 1) * np.clip((37 - x) / 4, 0, 1))), mass)
    d = np.maximum(mass, -cleft)
    slope = y - (high - RAMP[0])
    d = np.minimum(d, np.maximum(np.maximum(slope * 0.9, far - 2.4), high - 2.5 - y))
    floor = rough(p, ledge, 0.5, 2.6, 21, 3, beds=1.1)
    flat = (np.abs(r) < HALF - 0.45) & (np.abs(y) < 0.7)
    floor = np.where(flat, y - 0.05 * noise(p, 2.4, 25, 2), floor)
    d = np.minimum(d, floor)
    # A broken rim, and stones that came down.
    edge = HALF - 0.42 + 0.2 * np.sin(x * 1.1)
    rim = np.maximum(np.abs(r - edge) - 0.26, np.abs(y) - 0.34 - 0.55 * noise(p * [1, 0.2, 1], 1.7, 31, 2))
    rim = np.maximum(rim, np.maximum(-43 - x, x - 12))
    d = np.minimum(d, rough(p, rim, 0.16, 0.8, 41, 3))
    for i, (at, out, size) in enumerate(BOULDERS):
        a = np.arcsin(at / TURN)
        middle = (MIDDLE[0] + np.sin(a) * (TURN + out), size * 0.35, MIDDLE[1] + np.cos(a) * (TURN + out))
        near = np.linalg.norm(p - middle, axis=1) < size * 2.5
        if near.any():
            q = p[near]
            d[near] = np.minimum(d[near], rough(q, box(q, np.array(middle) - size * 0.8, np.array(middle) + size * np.array([0.8, 0.55, 0.7]), size * 0.35), size * 0.45, size * 1.6, 50 + i, 3))
    # The cracks that burn.
    for i, (at, high_, size) in enumerate(JETS):
        a = np.arcsin(at / TURN)
        out = np.array([np.sin(a), 0, np.cos(a)])
        mouth = np.array([MIDDLE[0], high_, MIDDLE[1]]) + out * (TURN - HALF - 0.2 - 0.1 * high_)
        q = p - mouth
        side = q @ np.array([out[2], 0, -out[0]])
        deep = q @ out
        crack = np.maximum(np.hypot(side * 1.0, (q[:, 1] - side * 0.5) * 0.45) - 0.42 * size * np.clip(1 + deep * 0.25, 0.2, 1.2), np.abs(deep) - 1.7)
        d = np.maximum(d, -crack)
    a = START
    at = (MIDDLE[0] + np.sin(a) * TURN, MIDDLE[1] + np.cos(a) * TURN)
    spur = np.maximum(np.abs(r) - 4.6, (p[:, [0, 2]] - at) @ [np.cos(a), -np.sin(a)] + 0.9 + 0.08 * y)
    d = np.minimum(d, broken(p, np.maximum(spur, y - 9.5 - 1.5 * np.sin(z)), 61, 0.8))
    return gate_rock(p, d, at, 90 + np.degrees(a), 0.0, wide=3.4, tall=5.2, seed=8)


def outline(p, whole=False):
    """How far a place is beyond the rim of the garden, or beyond the one it had before the bays."""
    x, _, z = p.T
    mx, mz, a, b = OUTLINE
    u, v = np.abs(x - mx) / a, np.abs(z - mz) / b
    turn = np.arctan2(z - mz, x - mx)
    far = (u ** 2.6 + v ** 2.6) ** (1 / 2.6) - 1 - 0.035 * np.sin(turn * 7 + 1) - 0.025 * np.sin(turn * 13)
    # A tongue of rock runs out toward the sun.
    tongue = np.maximum(np.abs(z + 1.0) - 3.2 + 0.25 * np.maximum(x - 127, 0), np.maximum(120 - x, x - 131.5))
    far = far * min(a, b)
    if not whole:
        tongue = np.maximum(np.hypot((x - 125.5) / 1.25, z + 1.0) - 4.6 - 0.5 * np.sin(turn * 90), 118 - x)
        for bx, bz, wide in BAYS:
            far = np.maximum(far, wide + 0.9 * np.sin(np.arctan2(z - bz, x - bx) * 5) + 0.4 * np.sin(np.arctan2(z - bz, x - bx) * 11) - np.hypot(x - bx, z - bz))
    return np.minimum(far, tongue)


def ground(p):
    """How high the grass stands."""
    x, _, z = p.T
    flat = np.column_stack([x, np.zeros(len(x)), z])
    way = np.minimum(along(LETHE_LINE, flat)[0], along(EUNOE_LINE, flat)[0])
    rise = 0.55 * noise(flat, 17, 71, 2) + 0.12 * noise(flat, 5, 72, 2)
    rise += 1.9 * np.exp(-((x - 74) / 20) ** 2 - ((z + 34) / 11) ** 2) + 1.5 * np.exp(-((x - 92) / 18) ** 2 - ((z - 34) / 9) ** 2)
    level_ = np.clip((way - 2.6) / 6, 0, 1) * np.clip((np.hypot(x - 35, z - 1.6) - 3) / 8, 0, 1) * np.clip((np.hypot(x - 125, z + 1) - 4) / 7, 0, 1)
    rise = np.maximum(rise, -0.04) * level_ * level_ * (3 - 2 * level_) # Lower than this it would be the bed of a stream.
    cut_ = np.where(way < 1.95, BED * (0.5 + 0.5 * np.cos(np.pi * np.clip(way / 1.95, 0, 1))) ** 0.8, 0)
    basin = np.hypot(x - 112.5, z - 11.5)
    rise += MOUND * np.clip((LEDGES[0] + 0.25 - np.hypot(x - 124, z + 1)) / (LEDGES[0] - LEDGES[-1]), 0, 1) - 0.17 * (np.hypot(x - 124, z + 1) < 4.5)
    return TOP + rise - cut_ - 0.1 * np.exp(-(basin / 2.5) ** 2)


def garden(p):
    x, y, z = p.T
    beyond = outline(p)
    d = np.maximum((y - ground(p)) * 0.9, (beyond + 0.35 * np.minimum(y - TOP, 0)) * 0.8)
    edge = np.abs(beyond) < 5
    if edge.any():
        q = p[edge]
        # Rock comes through the grass along the rim.
        rocks = np.maximum(np.abs(beyond[edge] + 0.9) - 0.8, q[:, 1] - TOP - 0.15 - 1.1 * noise(q * [1, 0.15, 1], 4.0, 81, 2))
        gap = np.minimum(np.abs(q[:, 2] + 1) - 3.6, 9.0) * np.where(q[:, 0] > 104, 0, 1) + np.where(q[:, 0] > 104, 0, 9)
        gap = np.minimum(gap, np.hypot(q[:, 0] - 35, q[:, 2] - 1.6) - 3.2)
        rocks = np.maximum(rocks, -gap)
        side = np.where(q[:, 1] < TOP - 0.25, rough(tilted(q), d[edge], 0.8, 3.0, 83, beds=1.4), d[edge])
        d[edge] = np.minimum(side, rough(q, rocks, 0.35, 1.6, 85, 3))
    return np.where(x < 34.2, np.maximum(d, 34.2 - x), d)


def crags(p):
    """What has already broken away stands before the rim, each piece a little lower and farther out."""
    x, y, z = p.T
    d = np.full(len(p), 9.0)
    for i, (cx, cz, high, wide) in enumerate(CRAGS):
        down = np.maximum(high - y, 0)
        lean = 0.04 * down
        near = np.maximum(np.maximum(np.abs(x - cx + lean) * 0.9 + np.abs(z - cz) * 0.35, np.abs(z - cz) * 0.95) - wide * (0.80 + 0.09 * down ** 0.8), (y - high - 0.12 * (x - cx) - 0.25 * noise(p, 1.6, 90 + i, 2)) * 0.9)
        d = np.minimum(d, near)
    return broken(p, d, 97, 0.62) - 0.25


def solid(name, place, bounds, cell, faces):
    """Only what the player stands on."""
    import fast_simplification
    from skimage.measure import marching_cubes
    low, high = np.array(bounds[0], float), np.array(bounds[1], float)
    count = np.ceil((high - low) / cell).astype(int) + 1
    axes = [low[i] + np.arange(count[i]) * cell for i in range(3)]
    flat = np.stack(np.meshgrid(axes[1], axes[2], indexing="ij"), -1).reshape(-1, 2)
    field = np.stack([place(np.column_stack([np.full(len(flat), x), flat])).reshape(count[1], count[2]).astype(np.float32) for x in axes[0]])
    points, tris, _, _ = marching_cubes(field, 0.0)
    points, tris = (points * cell + low).astype(np.float32), tris.astype(np.int32)
    if len(tris) > faces:
        points, tris = fast_simplification.simplify(points, tris, target_reduction=1 - faces / len(tris), agg=4)
    return points, tris


def stair():
    """The steps, each a worn slab, lit like the land."""
    steps, high = 62, TOP / 62
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(STAIR_LINE[:, [0, 2]], axis=0), axis=1))])
    rises = np.interp(np.arange(steps + 1) * high, STAIR_LINE[:, 1], far)
    points, faces = [], []
    for i in range(steps):
        a, b = rises[i], rises[i + 1] + 0.12 if i < steps - 1 else rises[i + 1]
        nu, base = 15, sum(len(p) for p in points)
        rows = []
        for j, (t, down) in enumerate([(0.0, 0.30), (0.0, 0.05), (0.03, 0.012), (0.12, 0.0), (1.0, 0.0)]):
            at = a - 0.04 + (b - a) * t
            middle = np.array([np.interp(at, far, STAIR_LINE[:, k]) for k in range(3)])
            ahead = np.array([np.interp(at + 0.3, far, STAIR_LINE[:, k]) - np.interp(at - 0.3, far, STAIR_LINE[:, k]) for k in (0, 2)])
            ahead /= np.linalg.norm(ahead)
            s = np.linspace(-2.05, 2.05, nu)
            worn = 0.045 * np.exp(-(s / 0.8) ** 2) * (down < 0.2)
            chip = 0.035 * noise(np.column_stack([s * 3, np.full(nu, i * 1.7), np.full(nu, t)]), 1.0, 5, 2)
            y = (i + 1) * high - down - worn + 0.4 * chip * (down < 0.2)
            back = chip - 0.05 * np.exp(-(s / 0.9) ** 2) * (t < 0.1)
            rows.append(np.column_stack([middle[0] - ahead[1] * s - ahead[0] * back, y, middle[2] + ahead[0] * s - ahead[1] * back]))
        points.append(np.concatenate(rows))
        for j in range(4):
            for k in range(nu - 1):
                q = [base + j * nu + k, base + j * nu + k + 1, base + (j + 1) * nu + k + 1, base + (j + 1) * nu + k]
                faces += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
    import trimesh
    mesh = trimesh.Trimesh(np.concatenate(points), faces, process=False)
    if mesh.face_normals[:, 1].mean() < 0:
        mesh.invert()
    mesh = trimesh.graph.smooth_shade(mesh, angle=np.radians(40))
    return lit(mesh, terrace)


def lit(mesh, place, keys=None, lift=0.15):
    v, n = np.asarray(mesh.vertices), np.asarray(mesh.vertex_normals)
    open_ = np.ones(len(v))
    for reach, amount in ((0.12, 0.2), (0.7, 0.26), (1.8, 0.28), (4.5, 0.24)):
        open_ -= amount * np.clip(1 - place(v + n * reach) / reach, 0, 1)
    color = np.ones((len(v), 4))
    color[:, 0] = np.clip(open_, 0.05, 1)
    for i, key in enumerate(keys or KEYS):
        at = np.array(key.at, float)
        way = np.broadcast_to(at, v.shape) if key.sun else at - v
        far = np.full(len(v), key.reach) if key.sun else np.linalg.norm(way, axis=1)
        way = way if key.sun else way / far[:, None]
        color[:, 1 + i] = rock._march(place, v + n * lift + [0, lift, 0], way, far - 0.3, key.size) * ((n * way).sum(1) > -0.25)
    return v, n, color, np.asarray(mesh.faces)


def skirt(name, edge, top, turns, light, steps=110):
    """The mountain below, down to the sea."""
    import trimesh
    deep = [0, 5, 13, 26, 45, 70, 105, 150, 200, 262]
    out = [0, 1.2, 4, 10, 19, 34, 58, 92, 135, 190]
    angles = np.linspace(*np.radians(turns), steps)
    points = []
    for d, o in zip(deep, out):
        flat = np.array([edge(a, o) for a in angles])
        p = np.column_stack([flat[:, 0], np.full(steps, top - d), flat[:, 1]])
        ridge = (0.5 - np.abs(noise(p, 46, 91, 3))) * 2
        p[:, [0, 2]] += (flat - np.array([edge(a, o - 1) for a in angles])) * (ridge * d * 0.16)[:, None]
        p[:, 1] += noise(p, 21, 93, 2) * min(d, 40) * 0.12
        points.append(p)
    faces = []
    for j in range(len(deep) - 1):
        for i in range(steps - 1):
            a, b, c, d_ = j * steps + i, j * steps + i + 1, (j + 1) * steps + i + 1, (j + 1) * steps + i
            faces += [[a, b, c], [a, c, d_]]
    mesh = trimesh.Trimesh(np.concatenate(points), faces, process=False)
    if mesh.face_normals[:, 1].mean() < 0:
        mesh.invert()
    v, n = np.asarray(mesh.vertices), np.asarray(mesh.vertex_normals)
    color = np.ones((len(v), 4))
    color[:, 0] = np.clip(0.75 + noise(v, 30, 95, 2) * 0.5, 0.3, 1)
    color[:, 1], color[:, 2] = light[0], np.clip(n @ SUN * 3, 0, 1) * light[1]
    write(name, [("part_0", v, n, color, np.asarray(mesh.faces))])


def hall(p):
    """The still flame inside the fire: a long room of glass, with folds that rise and join."""
    x, y, z = p.T
    line = arc(x)
    q = z - line
    turn = np.arctan2(y - 0.2, q)
    fold = 0.32 * np.abs(np.sin(turn * 5.5 + 0.9 * np.sin(x * 0.8) + 0.35 * y)) + 0.16 * np.abs(np.sin(turn * 11 + 1.3 * np.sin(x * 1.7 + 1) - 0.5 * y))
    wide = 2.7 + 0.35 * np.sin(x * 1.1) - 0.05 * y
    room = np.maximum(np.hypot(q / wide, np.maximum(y - 1.2, 0) / 5.6) - 1, -9) * 2.4
    pinch = 0.8 * np.clip((np.abs(x) - 3.6) / 2.4, 0, 1)
    return -(room + fold * np.clip(y / 0.8, 0, 1) + pinch)


def hall_solid(p):
    d = hall(p)
    return np.minimum(d, p[:, 1])


if __name__ == "__main__":
    asked = sys.argv[1:] or ["crags", "terrace", "stair", "garden", "skirts", "hall"]
    T, G = ((-52, -11, -8), (39, 19.5, 33)), ((33.6, 3, -50), (137, 17, 46))
    if "terrace" in asked:
        carve("p86_terrace", terrace, T, cell=0.27, keys=KEYS, faces=110000, solid=100, paint=lambda p, n: np.clip(1.2 - n[:, 1] * 0.75 + 0.5 * noise(p, 2.2, 5, 3), 0, 1))
        RAMP[0] = 0.02
        v, f = solid("p86_terrace", terrace, T, 0.35, 36000)
        RAMP[0] = 0.3
        write("p86_terrace_solid", [("solid", v, None, None, f)])
    if "crags" in asked:
        carve("p86_crags", crags, ((117, -12, -26), (149, 13.5, 17)), cell=0.36, keys=[Key(GLOW, 34, 0.2), KEYS[1]], faces=15000, solid=200, chunk=1000, paint=lambda p, n: np.clip((n[:, 1] - 0.6) * 5 + 0.5 * noise(p, 1.4, 8, 2), 0, 1) * (p[:, 1] > 2))
    if "stair" in asked:
        v, n, c, f = stair()
        write("p86_stair", [("part_0", v, n, c, f)])
        print("stair", len(f))
    if "garden" in asked:
        light = [Key(GLOW, 34, 0.2), KEYS[1]]
        carve("p86_garden", garden, G, cell=0.42, keys=light, faces=70000, solid=26000, chunk=20, paint=lambda p, n: np.clip((n[:, 1] - 0.72) * 6 + 0.6 * noise(p, 1.5, 6, 2), 0, 1) * (p[:, 1] > TOP - 0.7))
    if "skirts" in asked:
        round_ = lambda a, o: (MIDDLE[0] + np.sin(a) * (TURN + HALF + 0.6 + o), MIDDLE[1] + np.cos(a) * (TURN + HALF + 0.6 + o))
        skirt("p86_skirt_night", round_, -8.5, (-75, 75), (0.35, 0.5))
        mx, mz, a_, b_ = OUTLINE
        oval = lambda a, o: (mx + np.sign(np.cos(a)) * np.abs(np.cos(a)) ** 0.77 * (a_ - 1.0 + o), mz + np.sign(np.sin(a)) * np.abs(np.sin(a)) ** 0.77 * (b_ - 1.0 + o))
        ways = np.linspace(-np.pi, np.pi, 1441)
        flat = np.array([oval(a, 0) for a in ways])
        flat = flat - [mx, mz]
        reach = []
        for (dx, dz), long in zip(flat, np.hypot(*flat.T)): # Below the bays the mountain steps back as well.
            t = np.linspace(0.6, 1.3, 260)
            out_ = outline(np.column_stack([mx + dx * t, np.zeros(260), mz + dz * t]))
            reach.append(long * t[np.argmax(out_ > 0)] - 1.6)
        ways_ = np.arctan2(flat[:, 1], flat[:, 0])
        order = np.argsort(ways_)
        def edge(a, o):
            far = np.interp(np.arctan2(np.sin(a), np.cos(a)), ways_[order], np.array(reach)[order]) + o
            return mx + np.cos(a) * far, mz + np.sin(a) * far
        skirt("p86_skirt_day", edge, 6.0, (-180, 180), (0.0, 1.0), 220)
    if "hall" in asked:
        carve("p86_hall", hall, ((-6.6, 0, 13.5), (6.6, 8.6, 26)), cell=0.13, keys=[], faces=26000, solid=200, chunk=1000)
