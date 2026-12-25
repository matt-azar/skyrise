#!/usr/bin/env python3
"""83, the track round the mountain. See docs/divine_comedy.md.

  tools/finale/land/p83.py [rock | far | track | frieze | solid ...]

A place is an angle in degrees, counterclockwise from the east as seen from above, and a distance from the middle.
The lap runs that way from START to FINISH. The sun and moon stand where they are when a runner comes past, so each
place has its shadows from its own hour. The hours are in HOURS, and P83Lap reads all of this from data/finale/p83_plan.json.
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import rock
from rock import *

START, FINISH, LAP = 324.0, 296.0, 332.0
WALL, FRONT, EDGE = 31.7, 32.35, 40.0 # The back of the frieze, where the cornice comes to, and the outer rim.
FRIEZE_TOP, CORNICE_TOP = 3.05, 4.0
GATE_ON, GATE_BACK = 303.0, 316.0
CLEFT, NICHE = 22.5, 193.0
COLUMNS = [118 + 4 * i for i in range(13)] # Also in p83_light.gdshaderinc.
COLUMN_AT, COLUMN_WIDE, COLUMN_TALL = 39.3, 0.31, 5.6
STEPS = ((44.0, 54.0), (64.0, 74.0), 7, 0.15) # Up, down, how many and how high each is.


def hour_of(a):
    """How far round the lap a place is, from 0 to 1. Between finish and start it is morning for the sun."""
    s = (np.asarray(a, float) - START) % 360
    return np.where(s <= LAP, s / LAP, 0.0)


# The sun goes from east over north to west, as it does on Dante's side of the world. The moon runs the other way.
SUN = ([0, 0.11, 0.28, 0.38, 0.52, 0.65, 0.70, 1.0], [34, 48, 88, 112, 150, 182, 186, 190], [60, 56, 45, 36, 21, 6, -2, -14])
MOON = ([0, 0.66, 0.80, 0.90, 1.0], [250, 250, 298, 332, 360], [-6, -3, 2.5, 5.5, 9.0])


def way_to(what, p):
    around, up = np.radians(np.interp(p, what[0], what[1])), np.radians(np.interp(p, what[0], what[2]))
    return np.stack([np.cos(around) * np.cos(up), np.sin(up), -np.sin(around) * np.cos(up)], -1)


def degrees(p):
    return np.degrees(np.arctan2(-p[:, 2], p[:, 0])) % 360


def between(a, low, high, soft):
    """1 from low to high, falling to 0 over `soft` degrees outside."""
    middle, half = (low + high) / 2, (high - low) / 2
    off = np.abs((np.asarray(a, float) - middle + 180) % 360 - 180) - half
    k = np.clip(1 - off / soft, 0, 1)
    return k * k * (3 - 2 * k)


def smooth(low, high, x):
    k = np.clip((x - low) / (high - low), 0, 1)
    return k * k * (3 - 2 * k)


def height(a, stairs=False):
    """How high the track is. With `stairs` as it is seen, and otherwise the slope that is walked on."""
    a = np.asarray(a, float) % 360
    (up, up_end), (down, down_end), many, each = STEPS
    rise = np.clip((a - up) / (up_end - up), 0, 1) - np.clip((a - down) / (down_end - down), 0, 1)
    if stairs:
        rise = np.floor(np.clip((a - up) / (up_end - up), 0, 1) * many + 0.5) / many - np.floor(np.clip((a - down) / (down_end - down), 0, 1) * many + 0.5) / many
    hump = np.clip(1 - np.abs((a - CLEFT + 180) % 360 - 180) / 9.5, 0, 1)
    return rise * many * each + 0.42 * hump * hump * (3 - 2 * hump)


def outer(a):
    """The rim. It bulges into a balcony at the start and finish, and into a green verge at the pines."""
    return EDGE + 4.6 * between(a, 299, 324, 11) + 1.9 * between(a, 82, 106, 8) - 0.7 * between(a, 17.5, 27.5, 3)


def inner(a):
    """Where the pavement ends toward the mountain: at the bridge there is a gap for the water."""
    return FRONT - 0.65 + 2.0 * between(a, 18.7, 26.3, 0.6)


def has_frieze(a):
    a = np.asarray(a, float) % 360
    return ~((a > 297.6) & (a < 321.4)) & ~(np.abs(a - CLEFT) < 5.4) & ~(np.abs(a - NICHE) < 2.35)


def face(a, y, p):
    """How far out the cliff comes above the frieze."""
    over = between(a, 208, 238, 9)
    lean = 32.3 - 0.20 * np.maximum(y - 4, 0) - 1.6 * smooth(8.6, 9.6, y + 1.5 * np.sin(np.radians(a) * 5)) - 1.5 * smooth(14.0, 15.0, y + np.sin(np.radians(a) * 3))
    lip = 32.3 + 6.6 * smooth(4.0, 8.2, y) - 0.55 * np.maximum(y - 9.2, 0)
    return lean * (1 - over) + lip * over + 0.7 * noise(p * [1, 0.5, 1], 6.0, 77, 2)


def blocks(p, a):
    """How far each block of the cliff stands out: beds that broke along upright cracks."""
    y = p[:, 1] + 0.7 * noise(p, 7.0, 51, 2) + 0.04 * p[:, 0]
    layer = np.floor(y / 1.55)
    chance = lambda i, j, k: np.modf(np.abs(np.sin(i * 127.1 + j * 311.7 + k * 74.7) * 43758.5453))[0]
    along = np.radians(a) * 32 / (2.1 + 1.8 * chance(layer, 3.0, 1)) + chance(layer, 1.0, 2) * 7 + 0.18 * noise(p, 1.6, 52, 2)
    column = np.floor(along)
    into, up = np.abs(along - column - 0.5) * 2, np.abs(y / 1.55 - layer - 0.5) * 2
    crack = 0.28 * smooth(0.86, 1.0, into) + 0.22 * smooth(0.88, 1.0, up)
    return 1.0 * (chance(layer, column, 3) - 0.5) + 0.5 * (chance(layer, 5.0, 4) - 0.5) - crack


def place(p):
    y = p[:, 1]
    r, a = np.hypot(p[:, 0], p[:, 2]), degrees(p)
    h, rim = height(a), outer(a)
    top = 17.5 + 2.5 * np.sin(np.radians(a) * 4 + 1) + 1.2 * np.sin(np.radians(a) * 9)
    cliff = np.maximum(r - face(a, y, p) - blocks(p, a) * smooth(4.0, 5.2, y) - np.minimum(blocks(p, a), 0.05) * (1 - smooth(4.0, 5.2, y)) * ~has_frieze(a), y - top) * 0.92
    off = (a - CLEFT + 180) % 360 - 180
    aside = np.abs(off) * np.pi / 180 * r
    split = aside - (2.75 + 0.35 * np.sin(y * 0.8) - 0.10 * np.maximum(y - 3, 0) + 0.12 * np.maximum(r - 34, 0))
    split = np.maximum(split, 29.6 - 0.12 * np.maximum(-y, 0) - r)
    flank = np.maximum(y - (h - 0.32), r - (rim + 0.35 + 0.17 * np.maximum(-y - 0.8, 0) + 0.8 * noise(p * [1, 0.6, 1], 5.0, 41, 2)))
    d = np.maximum(np.minimum(cliff, flank), -split)
    d = rough(p, d, 0.5, 2.6, 3, 5)
    # Everything built stands clear of the rock.
    built = has_frieze(a)
    room = np.where(built, np.maximum(np.maximum(WALL - 0.12 - r, y - CORNICE_TOP + 0.10), h - 0.12 - y), 9.0)
    open_ = np.maximum(np.maximum(FRONT - 0.15 - r, r - rim + 0.05), np.maximum(h - 0.12 - y, y - 4.6))
    d = np.maximum(d, -np.minimum(room, open_))
    # Broken stones along the rim, outside of what is built.
    crest = np.maximum(np.abs(r - rim - 0.55) - 0.42, y - h - 0.12 - 0.55 * noise(p, 2.2, 31, 2))
    crest = np.maximum(np.maximum(crest, h - 1.4 - y), -split)
    d = np.minimum(d, np.maximum(rough(p, crest, 0.28, 1.1, 41, 3), rim + 0.06 - r))
    # The siren's shell is set into a hollow.
    c = np.radians(NICHE)
    d = np.maximum(d, -sphere(p * [1, 0.72, 1], (np.cos(c) * 32.0, 1.35, -np.sin(c) * 32.0), 1.42))
    for at in (GATE_ON, GATE_BACK):
        c = np.radians(at)
        d = gate_rock(p, d, (np.cos(c) * 32.75, -np.sin(c) * 32.75), at + 90, 0, wide=2.7, tall=5.4, deep=3.0, seed=int(at))
    return d


def built(p):
    """What is built, plainly, for its shade."""
    y = p[:, 1]
    r, a = np.hypot(p[:, 0], p[:, 2]), degrees(p)
    h, rim = height(a), outer(a)
    there = has_frieze(a)
    wall = np.where(there, np.maximum(r - WALL, y - CORNICE_TOP), 9.0)
    cornice = np.where(there, np.maximum(np.maximum(r - FRONT, WALL - 0.3 - r), np.maximum(FRIEZE_TOP - y, y - CORNICE_TOP)), 9.0)
    pavement = np.maximum(np.maximum(y - h, h - 0.7 - y), np.maximum(r - rim, inner(a) - r))
    parapet = np.maximum(np.maximum(np.abs(r - rim + 0.18) - 0.13, y - h - 0.46), h - 0.3 - y)
    return np.minimum(np.minimum(wall, cornice), np.minimum(pavement, parapet))


def pines():
    """Where the needles of the pines are, for their shade."""
    path = Path(__file__).resolve().parents[3] / "data/finale/p83_growth.json"
    if not path.exists():
        return None
    from scipy.spatial import cKDTree
    data, every = json.loads(path.read_text()), []
    for model, angle, out, turned, size in data["pines"]:
        q = np.array(data["needles"][model])[::2, :3] * size
        a, b = np.radians(angle), np.radians(angle + 180 + turned)
        every.append(np.stack([np.cos(a) * out + q[:, 0] * np.cos(b) + q[:, 2] * np.sin(b), q[:, 1] + height(angle), -np.sin(a) * out - q[:, 0] * np.sin(b) + q[:, 2] * np.cos(b)], 1))
    return cKDTree(np.concatenate(every))


def whole(p, crowns=[]):
    if not crowns:
        crowns.append(pines())
    d = np.minimum(place(p), built(p))
    a = degrees(p)
    near = (a > 60) & (a < 128) & (np.hypot(p[:, 0], p[:, 2]) > 31)
    if crowns[0] is not None and near.any():
        d[near] = np.minimum(d[near], crowns[0].query(p[near])[0] - 0.13)
    return d


def paint(v, n):
    """Grass on ledges and in the verge."""
    a, r = degrees(v), np.hypot(v[:, 0], v[:, 2])
    flat = smooth(0.62, 0.86, n[:, 1])
    lush = 0.35 + 0.65 * smooth(-0.3, 0.3, noise(v, 3.0, 13, 3)) + 0.5 * between(a, 78, 110, 8)
    return 1 - np.clip(flat * lush * np.where(r < 33, 1.1, 0.9), 0, 1)


KEYS = [Key(lambda v: way_to(SUN, hour_of(degrees(v))), 60, 0.03, True), Key(lambda v: way_to(MOON, np.where(hour_of(degrees(v)) < 0.72, 1.0, hour_of(degrees(v)))), 60, 0.05, True)]


# What is built has straight edges, so it is swept round instead of carved.

def sweep(rows, angles, hard=0.5):
    """Skin over outlines, one for each angle: rows (angles, points, [r, y]). Edges sharper than `hard` stay sharp."""
    rows = np.asarray(rows, float)
    a = np.radians(angles)[:, None]
    v = np.stack([np.cos(a) * rows[..., 0], rows[..., 1], -np.sin(a) * rows[..., 0]], -1)
    n, m = rows.shape[:2]
    i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing="ij")
    ids = lambda di, dj: ((i + di) * m + j + dj).ravel()
    f = np.concatenate([np.stack([ids(0, 0), ids(1, 0), ids(1, 1)], 1), np.stack([ids(0, 0), ids(1, 1), ids(0, 1)], 1)])
    return split_edges(v.reshape(-1, 3), f, hard)


def split_edges(v, f, hard=0.5):
    """Points of their own for faces that meet at an edge, with smooth normals elsewhere."""
    t = v[f]
    face = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    size = np.linalg.norm(face, axis=1, keepdims=True)
    keep = size[:, 0] > 1e-9
    f, face, size = f[keep], face[keep], size[keep]
    unit = face / size
    # Corners of a point whose faces look nearly the same way share a normal.
    key = np.round(unit * 1.2).astype(int)
    corner = np.column_stack([f.ravel(), np.repeat(key, 3, 0)])
    many, back = np.unique(corner, axis=0, return_inverse=True)
    back = back.ravel()
    n = np.zeros((len(many), 3))
    np.add.at(n, back, np.repeat(face, 3, 0))
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    return v[many[:, 0]], n, back.reshape(-1, 3)


def merge(*meshes):
    v, n, f, base = [], [], [], 0
    for a, b, c in meshes:
        v.append(a), n.append(b), f.append(c + base)
        base += len(a)
    return np.concatenate(v), np.concatenate(n), np.concatenate(f)


def fine(low, high, step):
    return np.linspace(low, high, max(2, int(np.ceil((high - low) / step)) + 1))


def outward(mesh, toward):
    """Turns the faces so that they look along `toward(points)`."""
    v, n, f = mesh
    t = v[f]
    face = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    if (face * toward(t.mean(1))).sum() < 0:
        return v, -n, f[:, ::-1]
    return mesh


def lit(v, n, alpha=None, field=whole, near=0.03):
    """The same painted light as `carve` gives. Steps are missing in `field`, which has a slope, so their risers count from just above it."""
    a, r = degrees(v), np.hypot(v[:, 0], v[:, 2])
    stair = (r < outer(a) - 0.44) & (((a > 43.5) & (a < 54.5)) | ((a > 63.5) & (a < 74.5))) & (v[:, 1] < height(a) + 0.12)
    v = np.where(stair[:, None], np.stack([v[:, 0], height(a) + 0.10, v[:, 2]], 1), v)
    
    open_ = np.ones(len(v))
    for reach, amount in ((0.12, 0.10), (0.4, 0.24), (1.2, 0.30), (3.5, 0.30)):
        open_ -= amount * np.clip(1 - field(v + n * reach) / reach, 0, 1)
    color = np.ones((len(v), 4))
    color[:, 0] = 0.22 + 0.78 * np.clip(open_, 0, 1)
    for i, key in enumerate(KEYS):
        way = key.at(v)
        go = (n * way).sum(1) > -0.2
        seen = np.zeros(len(v))
        seen[go] = rock._march(field, v[go] + n[go] * 0.12, way[go], np.full(go.sum(), key.reach), key.size)
        color[:, 1 + i] = seen
    if alpha is not None:
        color[:, 3] = alpha
    return color


def parted(v, n, color, f, chunk=14.0):
    where = np.floor(v[f].mean(1)[:, [0, 2]] / chunk).astype(int)
    parts = []
    for spot in np.unique(where, axis=0):
        mine = f[(where == spot).all(1)]
        used, back = np.unique(mine, return_inverse=True)
        parts.append((f"part_{spot[0]}_{spot[1]}".replace("-", "m"), v[used], n[used], color[used], back.reshape(-1, 3)))
    return parts


def out_of(name, mesh, alpha=None):
    v, n, f = mesh
    print(name, len(f), "triangles", write(name, parted(v, n, lit(v, n, alpha), f)) // 1024, "KB")


def track():
    """The pavement and the parapet. The steps are cut into it."""
    meshes = []
    edges = sorted({*np.arange(0, 360, 0.55).tolist(), *[STEPS[0][0] + (i + 0.5) * 10 / 7 for i in range(7)], *[STEPS[1][0] + (i + 0.5) * 10 / 7 for i in range(7)]})
    angles = []
    for e in edges: # A step's edge needs two outlines at one place.
        step = any(abs(e - x) < 1e-6 for lift in STEPS[:2] for x in [lift[0] + (i + 0.5) * 10 / 7 for i in range(7)])
        angles += [e - 1e-4, e + 1e-4] if step else [e]
    angles = np.array(angles + [360.0])
    h, low, high = height(angles, True), inner(angles), outer(angles) - 0.42
    share = np.linspace(0, 1, 19)
    top = np.stack([low[:, None] + (high - low)[:, None] * share, np.repeat(h[:, None], 19, 1)], -1)
    meshes.append(outward(sweep(top, angles), lambda p: np.array([0, 1.0, 0])))
    # The inside edge of the bridge.
    b = fine(16.5, 28.5, 0.5)
    side = np.stack([np.stack([inner(b), height(b)], -1), np.stack([inner(b), height(b) - 0.75], -1)], 1)
    meshes.append(outward(sweep(side, b), lambda p: -p * [1, 0, 1]))
    under = np.stack([np.stack([inner(b), height(b) - 0.75], -1), np.stack([outer(b), height(b) - 0.75], -1)], 1)
    meshes.append(outward(sweep(under, b), lambda p: np.array([0, -1.0, 0])))
    # The parapet, with a foot and a coping. Here and there a length of it has fallen.
    gaps = [(7, 9.5), (58, 60), (84, 101), (178, 184), (262, 264.5)]
    shape = np.array([[-0.42, 0], [-0.42, 0.07], [-0.36, 0.10], [-0.36, 0.38], [-0.44, 0.42], [-0.44, 0.50], [-0.40, 0.53], [0.02, 0.53], [0.06, 0.50], [0.06, 0.42], [-0.02, 0.38], [-0.02, -0.75]])
    runs, at = [], 101.0
    for low_, high_ in [(178, 184), (262, 264.5), (367, 369.5), (418, 420), (444, 461)]:
        runs.append((at, low_))
        at = high_
    for low_, high_ in runs:
        t = fine(low_, high_, 1.0)
        rows = np.stack([np.stack([outer(x) + shape[:, 0], height(x) + shape[:, 1]], -1) for x in t])
        meshes.append(outward(sweep(rows, t), lambda p: np.array([0, 1.0, 0]) - p * [1, 0, 1] * 0.0))
        for end in (0, -1): # Its ends are closed.
            ring_ = np.radians(t[end])
            points = np.stack([np.cos(ring_) * rows[end][:, 0], rows[end][:, 1], -np.sin(ring_) * rows[end][:, 0]], -1)
            f = np.array([[0, i, i + 1] for i in range(1, len(points) - 1)])
            along = np.array([-np.sin(ring_), 0, -np.cos(ring_)]) * (-1 if end == 0 else 1)
            meshes.append(outward(split_edges(points, f), lambda p, along=along: along))
    # The bridge has one on its inside too.
    t = fine(18.4, 26.6, 0.5)
    rows = np.stack([np.stack([inner(x) - shape[:, 0] - 0.44, height(x) + shape[:, 1]], -1) for x in t])
    meshes.append(outward(sweep(rows, t), lambda p: np.array([0, 1.0, 0])))
    v, n, f = merge(*meshes)
    a, r = degrees(v), np.hypot(v[:, 0], v[:, 2])
    alpha = np.where((n[:, 1] > 0.9) & (np.abs(v[:, 1] - height(a, True)) < 0.02), 0.0, 1.0) # 0 is pavement.
    out_of("p83_track", (v, n, f), alpha)


def frieze():
    """The wall that the runners are in, the cornice with its words, and the columns."""
    meshes = []
    shape = [[WALL + 0.20, -0.05], [WALL + 0.20, 0.10], [WALL + 0.12, 0.16], [WALL, 0.20]] + [[WALL, y] for y in np.linspace(0.20, 2.80, 10)[1:]] + \
        [[WALL + 0.08, 2.90], [WALL + 0.20, 2.98], [WALL + 0.30, 3.00], [WALL + 0.30, 3.08], [FRONT - 0.16, 3.10], [FRONT - 0.16, 3.80], [FRONT - 0.02, 3.86], [FRONT + 0.06, 3.94], [FRONT + 0.06, 4.02], [FRONT - 0.10, 4.06], [WALL - 0.3, 4.12]]
    shape = np.array(shape)
    runs = [(NICHE + 2.35, 297.6), (321.4, 360 + CLEFT - 5.4), (CLEFT + 5.4, NICHE - 2.35)]
    for low, high in runs:
        t = fine(low, high, 0.6)
        rows = np.stack([np.stack([shape[:, 0], height(x) * np.clip((3 - shape[:, 1]) / 3, 0, 1) + shape[:, 1]], -1) for x in t])
        meshes.append(outward(sweep(rows, t), lambda p: p * [1, 0, 1]))
        for end in (0, -1):
            a = np.radians(t[end])
            points = np.stack([np.cos(a) * rows[end][:, 0], rows[end][:, 1], -np.sin(a) * rows[end][:, 0]], -1)
            back = np.array([[np.cos(a) * (WALL - 0.6), y, -np.sin(a) * (WALL - 0.6)] for y in (4.12, -0.05)])
            points = np.concatenate([points, back])
            poly = np.concatenate([rows[end], [[WALL - 0.6, 4.12], [WALL - 0.6, -0.05]]])
            f = np.array(ears(poly))
            along = np.array([-np.sin(a), 0, -np.cos(a)]) * (-1 if end == 0 else 1)
            meshes.append(outward(split_edges(points, f), lambda p, along=along: along))
    for c in COLUMNS:
        meshes.append(column_at(c))
    for c in COLUMNS: # A beam from each to the wall, with its end cut to a scroll.
        meshes.append(beam(c))
    low, high = COLUMNS[0] - 1.6, COLUMNS[-1] + 1.6
    t = fine(low, high, 0.8)
    y = COLUMN_TALL
    shape = np.array([[-0.34, 0], [-0.34, 0.24], [-0.38, 0.26], [-0.38, 0.52], [-0.46, 0.58], [-0.52, 0.70], [-0.52, 0.78], [0.52, 0.78], [0.52, 0.70], [0.46, 0.58], [0.38, 0.52], [0.38, 0.26], [0.34, 0.24], [0.34, 0], [-0.34, 0]])
    rows = np.stack([np.stack([COLUMN_AT + shape[:, 0], y + shape[:, 1]], -1) for _ in t])
    middle = COLUMN_AT
    def away(p):
        r = np.hypot(p[:, 0], p[:, 2])[:, None]
        return p * [1, 0, 1] / r * (r - middle) + np.array([0, 1.0, 0]) * (p[:, 1:2] - y - 0.4)
    meshes.append(outward(sweep(rows, t), away))
    v, n, f = merge(*meshes)
    a, r = degrees(v), np.hypot(v[:, 0], v[:, 2])
    out_of("p83_frieze", (v, n, f), np.where((r < WALL + 0.01) & (v[:, 1] < 3.2), 0.0, 1.0)) # 0 is the ground of the relief.


def ears(poly):
    """Cuts a plain outline into triangles."""
    ids, result = list(range(len(poly))), []
    cross = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    sign = np.sign(sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly))))
    while len(ids) > 3:
        for k in range(len(ids)):
            i, j, l = ids[k - 1], ids[k], ids[(k + 1) % len(ids)]
            if cross(poly[i], poly[j], poly[l]) * sign <= 0:
                continue
            if any(all(cross(poly[x], poly[y], poly[q]) * sign > 0 for x, y in ((i, j), (j, l), (l, i))) for q in ids if q not in (i, j, l)):
                continue
            result.append([i, j, l])
            ids.pop(k)
            break
        else:
            break
    return result + [ids[:3]]


def column_at(c, sides=40):
    """Fluted, a little thinner at the top, with a plain round capital."""
    turn_ = np.linspace(0, 2 * np.pi, sides * 2 + 1)
    y = np.array([0, 0.10, 0.12, 0.20, 0.26, 0.32, 0.36, 1.4, 2.6, 3.8, 5.0, 5.10, 5.14, 5.20, 5.32, 5.40, 5.40, COLUMN_TALL])
    r = np.array([1.42, 1.42, 1.34, 1.38, 1.22, 1.24, 1.04, 1.02, 0.99, 0.95, 0.89, 0.90, 0.98, 0.94, 1.18, 1.36, 1.42, 1.42]) * COLUMN_WIDE
    flute = ((y > 0.33) & (y < 5.05))[:, None] * (0.055 * np.abs(np.sin(turn_ * 10)) ** 0.7)
    out = r[:, None] * (1 - 0.06 * ((y > 0.33) & (y < 5.05))[:, None] + flute)
    square = (y[:, None] < 0.105) | (y[:, None] > 5.39)
    box_ = np.minimum(1.0 / np.maximum(np.maximum(np.abs(np.cos(turn_)), np.abs(np.sin(turn_))), 0.01), 1.41)
    out = np.where(square, r[:, None] * box_, out)
    a = np.radians(c)
    turned = turn_ + a
    v = np.stack([np.cos(a) * COLUMN_AT + np.cos(turned) * out, np.repeat(y[:, None], len(turn_), 1), -np.sin(a) * COLUMN_AT - np.sin(turned) * out], -1)
    n, m = v.shape[:2]
    i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing="ij")
    ids = lambda di, dj: ((i + di) * m + j + dj).ravel()
    f = np.concatenate([np.stack([ids(0, 0), ids(1, 0), ids(1, 1)], 1), np.stack([ids(0, 0), ids(1, 1), ids(0, 1)], 1)])
    at = np.array([np.cos(a) * COLUMN_AT, 0, -np.sin(a) * COLUMN_AT])
    return outward(split_edges(v.reshape(-1, 3), f), lambda p: (p - at) * [1, 0, 1])


def beam(c):
    a = np.radians(c)
    side, way = np.array([-np.sin(a), 0, -np.cos(a)]), np.array([np.cos(a), 0, -np.sin(a)])
    outline = np.array([[31.9, 5.72], [31.9, 6.12], [40.5, 6.12], [40.62, 6.02], [40.5, 5.86], [40.3, 5.72]]) + [0, 0.30]
    outline = np.concatenate([outline[:2], [[36, 6.42]], outline[2:], [[36, 6.02]]])
    points, faces = [], []
    f = np.array(ears(outline))
    meshes = []
    for s_ in (-1, 1):
        q = way * outline[:, :1] + np.array([0, 1.0, 0]) * outline[:, 1:] + side * 0.13 * s_
        meshes.append(outward(split_edges(q, f), lambda p, s_=s_: side * s_))
    n = len(outline)
    q = np.concatenate([way * outline[:, :1] + np.array([0, 1.0, 0]) * outline[:, 1:] + side * 0.13 * s_ for s_ in (-1, 1)])
    band = np.array([[i, (i + 1) % n, n + (i + 1) % n] for i in range(n)] + [[i, n + (i + 1) % n, n + i] for i in range(n)])
    middle = way * 36.2 + np.array([0, 6.22, 0])
    meshes.append(outward(split_edges(q, band), lambda p: (p - middle) * [0.02, 1, 0.02]))
    return merge(*meshes)


def solid():
    """What the player walks on and against: smooth, so that running over the steps does not shake."""
    t = fine(0, 360, 1.0)
    rows = np.stack([np.full(len(t), 30.5), height(t)], -1), np.stack([outer(t) + 0.6, height(t)], -1)
    cut_ = np.abs(t - CLEFT) < 4.6
    rows[0][cut_, 0] = inner(t[cut_])
    meshes = [outward(sweep(np.stack(rows, 1), t), lambda p: np.array([0, 1.0, 0]))]

    def fence(r, low, high, toward, tall=3.6):
        x = fine(low, high, 1.0)
        far = r(x) if callable(r) else np.full(len(x), r)
        meshes.append(outward(sweep(np.stack([np.stack([far, height(x) - 0.6], -1), np.stack([far, height(x) + tall], -1)], 1), x), lambda p: p * [1, 0, 1] * toward))
    wide = np.degrees(1.0 / 32.5)
    fence(FRONT + 0.05, GATE_BACK + wide, 360 + 17.6, 1), fence(FRONT + 0.05, 27.4, GATE_ON - wide, 1), fence(FRONT + 0.05, GATE_ON + wide, GATE_BACK - wide, 1)
    fence(lambda x: inner(x) + 0.42, 17.2, 27.8, 1)
    fence(lambda x: outer(x) - 0.40, 0, 360, -1)
    for c in COLUMNS:
        a = np.radians(c)
        ring_ = np.linspace(0, 2 * np.pi, 9)
        v = np.concatenate([np.stack([np.cos(a) * COLUMN_AT + np.cos(ring_) * 0.42, np.full(9, y), -np.sin(a) * COLUMN_AT + np.sin(ring_) * 0.42], -1) for y in (-0.2, 3.0)])
        f = np.array([[i, i + 1, i + 10] for i in range(8)] + [[i, i + 10, i + 9] for i in range(8)])
        at = np.array([np.cos(a) * COLUMN_AT, 0, -np.sin(a) * COLUMN_AT])
        meshes.append(outward(split_edges(v, f), lambda p, at=at: (p - at) * [1, 0, 1]))
    v, n, f = merge(*meshes)
    write("p83_solid", [("solid", v.astype(np.float32), None, None, f.astype(np.int32))])
    print("p83_solid", len(f))


def slope(p):
    """The mountain below, down to the sea, with the terraces that the player has come from."""
    y = p[:, 1]
    r, a = np.hypot(p[:, 0], p[:, 2]), degrees(p)
    out = np.interp(y, [-196, -181, -178, -122, -121, -119.5, -62, -61, -59.5, -9], [150, 128, 108, 94, 92, 80, 69, 67, 56, 42])
    out = out + (5 * noise(p, 40, 5, 3) + 2.5 * np.sin(np.radians(a) * 7 + y * 0.02)) * smooth(-12, -40, y)
    return rough(p, (r - out) * 0.8, 5.0, 26.0, 9, 4, beds=9.0)


def plan():
    """What the scripts need to know of the land."""
    every = np.arange(0, 361)
    path = Path(__file__).resolve().parents[3] / "data/finale/p83_plan.json"
    path.write_text(json.dumps({"start": START, "finish": FINISH, "lap": LAP, "wall": WALL, "front": FRONT, "sun": SUN, "moon": MOON, "columns": COLUMNS, "column_at": COLUMN_AT,
                                "height": height(every).round(4).tolist(), "outer": outer(every).round(3).tolist(), "inner": np.maximum(inner(every), FRONT).round(3).tolist(),
                                "frieze": has_frieze(every).astype(int).tolist(), "words": WORDS_AT}) + "\n")


# Lines cut into the cornice, by canto, line and the angle in degrees where they begin.
WORDS_AT = [[18, 97, 326], [18, 98, 345.5], [18, 100, 32], [18, 101, 56], [18, 102, 78], [18, 103, 101], [18, 104, 128], [18, 105, 152], [18, 115, 199], [18, 116, 221], [18, 88, 243], [18, 89, 264]]


if __name__ == "__main__":
    asked = sys.argv[1:] or ["plan", "rock", "far", "track", "frieze", "solid"]
    if "plan" in asked:
        plan()
    if "rock" in asked:
        carve("p83", place, ((-49, -15, -49), (49, 21, 49)), cell=0.32, keys=KEYS, faces=170000, solid=100, paint=paint, stands=built)
    if "far" in asked:
        carve("p83_far", slope, ((-168, -192, -168), (168, -9, 168)), cell=2.6, keys=KEYS, faces=42000, solid=100, chunk=80, paint=lambda v, n: 1 - 0.8 * smooth(0.55, 0.8, n[:, 1]))
    for name in ("track", "frieze", "solid"):
        if name in asked:
            globals()[name]()
