#!/usr/bin/env python3
"""The carvings of the first terrace: three stories in high relief along the wall, and the proud under foot.

  tools/finale/p80_relief.py wall    art/models/finale_rock/p80_frieze.glb and art/textures/finale_p80/wall_light.webp
  tools/finale/p80_relief.py floor   art/models/finale_rock/p80_floor.glb and floor_*.webp beside it
  --look                             also pictures of them in out/figures/

The pictures of the floor show the figures of commit bc59fd535. Those of today have other hair and folds, which hide
Saul's sword. To draw them again as they are, run this file from a copy of that commit's tools/finale and figures.

People come from art/models/finale_figures (tools/finale/figures.py p80_...), beasts and things from p80_things.py.
A scene is put together in the space of its panel: x to the right, y up, z out of the stone. Everything is pressed
flat toward the stone, more the farther back it is. What cannot be seen from the front or the sides is
thrown away, and the light is worked out over the whole and kept in the points: red is how open a place
is, green and blue how much of the sun and of the glow before it reach it.
"""
import sys
from pathlib import Path

import numba
import numpy as np
import trimesh
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import p80_plan as plan
from figure_file import read
from p80_things import bar, block, boulder, eagle, feather, feathers, horse, ox, rearing, spin, unit
from rock import ROOT, noise, write

OUT = ROOT / "art/textures/finale_p80"
STORE = {}


def person(name):
    """A figure, with the gray of its points as `tone`."""
    if name not in STORE:
        v, _, f, tone = read(name)
        STORE[name] = trimesh.Trimesh(v, f, process=False)
        STORE[name].metadata["tone"] = tone[:, 0]
    return STORE[name]


def beast(name):
    if name not in STORE:
        STORE[name] = {"horse_a": lambda: horse(0), "horse_b": lambda: horse(1), "ox_a": lambda: ox(0), "ox_b": lambda: ox(1), "rearing": rearing, "eagle": eagle}[name]()
    return STORE[name]


def spun(yaw=0.0, lean=0.0, roll=0.0):
    a, b, c = np.radians([yaw, lean, roll])
    ry = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    rx = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]])
    rz = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return rz @ rx @ ry # The last is a turn within the picture.


class Scene:
    def __init__(self):
        self.things = [] # points, normals, faces, tone, kind, weight

    def put(self, what, at, yaw=0.0, size=1.0, deep=0.5, lean=0.0, roll=0.0, faces=None, kind="stone", weight=None, mirror=False, back=None):
        """`at` is where its origin goes, with z the depth of its hindmost point. `deep` is how much of its depth is left."""
        mesh = person(what) if isinstance(what, str) and what.startswith("p80_") else beast(what) if isinstance(what, str) else what
        tone = np.ones(len(mesh.vertices))
        if isinstance(what, str) and what.startswith("p80_"):
            tone = mesh.metadata["tone"]
        v, f = np.asarray(mesh.vertices, float), np.asarray(mesh.faces)
        if faces and len(f) > faces:
            thin = trimesh.Trimesh(v, f, process=True).simplify_quadric_decimation(face_count=faces)
            if isinstance(what, str) and what.startswith("p80_"):
                from scipy.spatial import cKDTree
                tone = tone[cKDTree(v).query(thin.vertices)[1]]
            else:
                tone = np.ones(len(thin.vertices))
            v, f = np.asarray(thin.vertices), np.asarray(thin.faces)
        n = np.asarray(trimesh.Trimesh(v, f, process=False).vertex_normals)
        if mirror:
            v, n, f = v * [-1, 1, 1], n * [-1, 1, 1], f[:, ::-1]
        m = spun(yaw, lean, roll)
        v, n = v @ m.T * size, n @ m.T
        low = v[:, 2].min() if back is None else back * size
        v = np.column_stack([v[:, 0] + at[0], v[:, 1] + at[1], (v[:, 2] - low) * deep + at[2]])
        n = unit(n * [1, 1, 1 / max(deep, 0.02)])
        self.things.append([v, n, f, tone, kind, np.zeros(len(v)) if weight is None else weight(mesh, v)])
        return v

    def all(self):
        count, parts = 0, [[], [], [], [], [], []]
        for i, (v, n, f, tone, kind, weight) in enumerate(self.things):
            for store, value in zip(parts, (v, n, f + count, tone, np.full(len(f), {"stone": 0, "gold": 1, "stir": 2}[kind]), weight)):
                store.append(value)
            count += len(v)
        return [np.concatenate(p) for p in parts]


@numba.njit(cache=True)
def raster(v, extra, f, low_x, low_y, step, wide, tall, floor):
    """What is seen from +z: the depth, and other values of the points, over a grid."""
    z = np.full((tall, wide), floor)
    which = np.full((tall, wide), -1, np.int32)
    values = np.zeros((tall, wide, extra.shape[1]), np.float32)
    for t in range(len(f)):
        a, b, c = v[f[t, 0]], v[f[t, 1]], v[f[t, 2]]
        x0, x1 = min(a[0], b[0], c[0]), max(a[0], b[0], c[0])
        y0, y1 = min(a[1], b[1], c[1]), max(a[1], b[1], c[1])
        i0, i1 = max(int(np.ceil((x0 - low_x) / step - 0.5)), 0), min(int(np.floor((x1 - low_x) / step - 0.5)), wide - 1)
        j0, j1 = max(int(np.ceil((y0 - low_y) / step - 0.5)), 0), min(int(np.floor((y1 - low_y) / step - 0.5)), tall - 1)
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-12:
            continue
        for j in range(j0, j1 + 1):
            y = low_y + (j + 0.5) * step
            for i in range(i0, i1 + 1):
                x = low_x + (i + 0.5) * step
                w1 = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
                w2 = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
                if w1 < -1e-6 or w2 < -1e-6 or w1 + w2 > 1.000001:
                    continue
                w0 = 1 - w1 - w2
                h = a[2] * w0 + b[2] * w1 + c[2] * w2
                if h > z[j, i]:
                    z[j, i] = h
                    which[j, i] = t
                    for k in range(extra.shape[1]):
                        values[j, i, k] = extra[f[t, 0], k] * w0 + extra[f[t, 1], k] * w1 + extra[f[t, 2], k] * w2
    return z, which, values


def seen_faces(v, f):
    """Which triangles can be seen from the front, the sides, below or above."""
    keep = np.zeros(len(f), bool)
    none = np.zeros((len(v), 1), np.float32)
    for yaw, lean in ((0, 0), (38, 0), (-38, 0), (66, 0), (-66, 0), (0, -40), (0, 35), (45, -35), (-45, -35)):
        q = v @ spun(yaw, lean).T
        low, high = q.min(0), q.max(0)
        step = 0.008
        _, which, _ = raster(q, none, f, low[0], low[1], step, int((high[0] - low[0]) / step) + 2, int((high[1] - low[1]) / step) + 2, -1e9)
        keep[np.unique(which[which >= 0])] = True
    return keep


@numba.njit(cache=True, parallel=True)
def shine(h, step, low_x, low_y, points, normals, ways, sizes, reach, near=0.0):
    """For each point, how open it is and how much of each light it gets, over a field of heights.
    `near` is how far from the point it begins to look, for a field finer than its things should be: else its step."""
    near = near if near > 0.0 else step
    tall, wide = h.shape
    out = np.ones((len(points), 1 + len(ways)))

    def height(x, y):
        i = (x - low_x) / step - 0.5
        j = (y - low_y) / step - 0.5
        if i < 0 or j < 0 or i > wide - 1.001 or j > tall - 1.001:
            return -1e9
        i0, j0 = int(i), int(j)
        a, b = i - i0, j - j0
        return (h[j0, i0] * (1 - a) + h[j0, i0 + 1] * a) * (1 - b) + (h[j0 + 1, i0] * (1 - a) + h[j0 + 1, i0 + 1] * a) * b

    for n in numba.prange(len(points)):
        p = points[n] + normals[n] * near * 1.3
        total, weight = 0.0, 0.0
        for a in range(16):
            c, s = np.cos(a * np.pi / 8 + 0.1), np.sin(a * np.pi / 8 + 0.1)
            best = -0.2
            t = near * 1.5
            while t < reach:
                y = height(p[0] + c * t, p[1] + s * t)
                if y > -1e8:
                    slope = (y - p[2]) / t
                    slope = slope * (1 - 0.6 * t / reach)
                    if slope > best:
                        best = slope
                t *= 1.35
            sky = 1 - best / np.sqrt(1 + best * best) if best > 0 else 1.0
            facing = 0.5 + 0.5 * (normals[n][0] * c + normals[n][1] * s)
            w = 0.35 + facing
            total += sky * w
            weight += w
        out[n, 0] = total / weight
        for k in range(len(ways)):
            w = ways[k]
            seen = 1.0
            t = near * 1.5
            while t < 6.0 and seen > 0.0:
                z = p[2] + w[2] * t
                y = height(p[0] + w[0] * t, p[1] + w[1] * t)
                if y > -1e8:
                    free = (z - y) / (sizes[k] * t)
                    seen = min(seen, max(0.0, min(1.0, 0.5 + 0.5 * free)))
                if z > 2.5:
                    break
                t += max(near, t * 0.05)
            out[n, 1 + k] = seen * seen * (3 - 2 * seen)
    return out


# Parts of the scenery.

def column(high, r=0.17, flutes=14):
    a = np.linspace(0, 1, 9)
    made = [block((-r * 1.45, 0, -r * 1.45), (r * 1.45, 0.1, r * 1.45)), spin([(0, 0.1), (r * 1.35, 0.1), (r * 1.42, 0.14), (r * 1.3, 0.19), (r * 1.1, 0.21), (r * 1.18, 0.25), (r * 1.02, 0.29), (0, 0.29)], 40)]
    shaft = spin([(0, 0.27), *[(r * (1 - 0.13 * t ** 2), 0.27 + (high - 0.75) * t) for t in a], (0, high - 0.47)], flutes * 8)
    p = shaft.vertices
    turn = np.arctan2(p[:, 0], p[:, 2])
    dip = 1 - 0.1 * np.abs(np.sin(turn * flutes / 2)) ** 0.7 * (np.hypot(p[:, 0], p[:, 2]) > 0.01)
    shaft.vertices = p * np.column_stack([dip, np.ones(len(p)), dip])
    made.append(shaft)
    top = high - 0.48
    made.append(spin([(0, top), (r * 0.95, top), (r * 1.05, top + 0.03), (r * 0.9, top + 0.06), (r * 0.95, top + 0.2), (r * 1.5, top + 0.38), (0, top + 0.38)], 40))
    for ring, (n, y, long) in enumerate(((8, top + 0.05, 0.19), (8, top + 0.12, 0.27))):
        for k in range(n):
            t = 2 * np.pi * (k + ring * 0.5) / n
            w = np.array([np.sin(t), 0, np.cos(t)])
            leaf = trimesh.Trimesh(*feather(w * r * 0.92 + [0, y, 0], np.array([0, 1, 0]) + w * 0.25, long, r * 0.85, w, -0.45), process=False)
            made.append(leaf)
    made.append(block((-r * 1.6, high - 0.1, -r * 1.6), (r * 1.6, high, r * 1.6)))
    return trimesh.util.concatenate(made)


def arch(half, deep, thick=0.2, stones=13):
    """A round arch of cut stones, springing from y = 0."""
    parts = []
    for k in range(stones):
        a, b = np.pi * k / stones + 0.008, np.pi * (k + 1) / stones - 0.008
        out = thick * (1.25 if k == stones // 2 else 1.0)
        t = np.linspace(a, b, 5)
        ring = np.concatenate([np.stack([np.cos(t) * half, np.sin(t) * half], 1), np.stack([np.cos(t[::-1]) * (half + out), np.sin(t[::-1]) * (half + out)], 1)])
        parts.append(prism(ring, 0, deep + (0.03 if k == stones // 2 else 0)))
    return trimesh.util.concatenate(parts)


def prism(ring, low, high):
    """A convex outline in x and y, given depth."""
    ring = np.asarray(ring, float)
    n = len(ring)
    after = np.roll(ring, -1, 0)
    if (ring[:, 0] * after[:, 1] - ring[:, 1] * after[:, 0]).sum() < 0:
        ring = ring[::-1]
    p = np.concatenate([np.column_stack([ring, np.full(n, low)]), np.column_stack([ring, np.full(n, high)])])
    f = [[0, k + 1, k] for k in range(1, n - 1)] + [[n, n + k, n + k + 1] for k in range(1, n - 1)]
    for k in range(n):
        j = (k + 1) % n
        f += [[k, j, n + j], [k, n + j, n + k]]
    made = trimesh.Trimesh(p, f, process=False)
    made.unmerge_vertices()
    return made


def ashlar(low, high, deep, course=0.34, seed=1):
    """A wall of cut blocks, x and y from low to high."""
    rng = np.random.default_rng(seed)
    parts, y, row = [], low[1], 0
    while y < high[1] - 0.05:
        x = low[0] - (0.0 if row % 2 else 0.35)
        top = min(y + course, high[1])
        while x < high[0]:
            w = rng.uniform(0.55, 0.85)
            a, b = max(x, low[0]), min(x + w, high[0])
            if b - a > 0.03:
                parts.append(block((a + 0.006, y + 0.006, 0), (b - 0.006, top - 0.006, deep + rng.uniform(-0.008, 0.008)), 0.012, 1))
            x += w
        y, row = top, row + 1
    return trimesh.util.concatenate(parts)


def cypress(high, seed=0):
    parts = []
    rng = np.random.default_rng(seed)
    for i in range(130):
        t = rng.random() ** 0.8
        a = rng.uniform(0, 2 * np.pi)
        r = 0.17 * high / 2.4 * np.sin(np.pi * (0.12 + 0.88 * t) ** 0.7) ** 0.8 + 0.01
        w = np.array([np.sin(a), 0, np.cos(a)])
        parts.append(trimesh.Trimesh(*feather(w * r * 0.6 + [0, t * high * 0.93, 0], w * 0.35 + [0, 1, 0], 0.34 * (1 - 0.4 * t), 0.09, w, -0.15), process=False))
    return trimesh.util.concatenate(parts)


def tree(high, seed=0, wide=0.9):
    """A laurel: a bent trunk and heaps of leaves."""
    rng = np.random.default_rng(seed)
    t = np.linspace(0, 1, 9)
    trunk = np.stack([0.1 * np.sin(t * 5 + seed), t * high * 0.7, 0 * t], 1)
    parts = [bar(trunk, 0.09 - 0.05 * t, 10)]
    for k in range(6):
        root = trunk[4 + k % 5]
        end = np.array([rng.uniform(-1, 1) * wide * 0.7, high * rng.uniform(0.65, 0.95), rng.uniform(-0.2, 0.3)])
        parts.append(bar([root, (root + end) / 2 + [0, 0.1, 0], end], [0.045, 0.03, 0.012], 7))
        for i in range(60):
            at = end + rng.normal(0, 1, 3) * [wide * 0.24, high * 0.075, 0.13]
            w = unit(at - end + [0, 0.12, 0.05] + rng.normal(0, 0.1, 3))
            parts.append(trimesh.Trimesh(*feather(at, w, 0.17, 0.085, unit((rng.normal(0, 0.25), rng.normal(0, 0.25), 1)), 0.2), process=False))
    return trimesh.util.concatenate(parts)


def hill(points, deep, seed=0):
    """Ground with an outline: a list of (x, y) along its top, down to the first and last y."""
    x = np.array([p[0] for p in points], float)
    n = max(int((x[-1] - x[0]) / 0.07), 6)
    xs = np.linspace(x[0], x[-1], n)
    top = np.interp(xs, x, [p[1] for p in points]) + 0.03 * np.sin(xs * 9 + seed) + 0.02 * np.sin(xs * 23 + seed)
    rows = 9
    base = min(p[1] for p in points) - 0.4
    p = []
    for k in range(rows):
        t = k / (rows - 1)
        y = base + (top - base) * np.sin(t * np.pi / 2)
        z = deep * np.cos(t * np.pi / 2) ** 0.6 * (1 + 0.25 * np.sin(xs * 5 + t * 7 + seed) * t)
        p.append(np.column_stack([xs, y, z]))
    p = np.stack(p).reshape(-1, 3)
    f = [[r * n + i, r * n + i + 1, (r + 1) * n + i + 1] for r in range(rows - 1) for i in range(n - 1)] + [[r * n + i, (r + 1) * n + i + 1, (r + 1) * n + i] for r in range(rows - 1) for i in range(n - 1)]
    return trimesh.Trimesh(p, f, process=False)


def banner(wide, high, seed=0, tails=2):
    """A cloth that flies from a pole at x = 0 toward -x. The weight of its points is how far they are from it."""
    nx, ny = 34, 14
    u, w = np.meshgrid(np.linspace(0, 1, nx), np.linspace(0, 1, ny), indexing="ij")
    cut = 0.28 * np.abs(((w * tails) % 1) - 0.5) * 2 if tails else 0 * w
    x = -u * wide * (1 - cut * 0.8)
    z = 0.13 * u ** 0.7 * np.sin(u * 8.5 + w * 1.6 + seed) + 0.06 * np.sin(u * 17 + w * 4 + seed * 2) * u + 0.16
    y = -w * high * (1 - 0.12 * u) + 0.13 * np.sin(u * 5 + seed) * u - 0.1 * u
    p = np.stack([x, y, z], -1).reshape(-1, 3)
    back = p - [0, 0, 0.02]
    f = np.array([[i * ny + j, i * ny + j + 1, (i + 1) * ny + j + 1] for i in range(nx - 1) for j in range(ny - 1)] + [[i * ny + j, (i + 1) * ny + j + 1, (i + 1) * ny + j] for i in range(nx - 1) for j in range(ny - 1)])
    made = trimesh.Trimesh(p, f, process=False)
    if made.face_normals[:, 2].mean() < 0:
        made = trimesh.Trimesh(p, f[:, ::-1], process=False)
    return made


def far_from_pole(mesh, v):
    x = -np.asarray(mesh.vertices)[:, 0]
    return np.clip(x / max(x.max(), 1e-6), 0, 1) if len(x) == len(v) else np.zeros(len(v))


def cloud(wide, seed=0):
    """A bank of cloud as a carver makes one: scrolls that lean on each other."""
    rng = np.random.default_rng(seed)
    parts = []
    for k in range(int(wide / 0.17)):
        x = k * 0.17 + rng.uniform(-0.05, 0.05)
        r = rng.uniform(0.10, 0.24) * (0.5 + np.sin(np.pi * np.clip(x / wide, 0.04, 0.96)))
        s = np.linspace(0, 3.6 * np.pi, 40)
        side = rng.choice([-1, 1])
        curl = np.column_stack([side * np.sin(s), np.cos(s), 0 * s]) * (r * (1 - s / 12.2))[:, None]
        parts.append(bar(curl + [x, rng.uniform(-0.06, 0.12), 0.0], r * 0.2 * (1 - s / 14), 7, 0.7))
        t = np.linspace(0, 1, 14)
        parts.append(bar(np.column_stack([x - side * t * 0.6, r + 0.05 * np.sin(t * 5 + k) - 0.03 * t, 0 * t]), 0.03 * np.sin(np.pi * np.clip(t, 0.03, 0.97)), 6, 0.6))
    return trimesh.util.concatenate(parts)


def smoke(high, seed=0, drift=0.75):
    """Incense: a few thick threads that curl up and widen."""
    parts = []
    rng = np.random.default_rng(seed)
    for k in range(9):
        t = np.linspace(0, 1, 40)
        a = rng.uniform(0, 6)
        x = (-drift * t ** 2.2 + (0.10 + 0.30 * t) * np.sin(t * rng.uniform(5, 9) + a) * t ** 0.6) * high * 0.55 + (k - 4) * 0.012
        y = high * (t ** 0.7 + 0.04 * np.sin(t * 11 + a) * t)
        z = 0.12 + 0.05 * np.sin(t * 7 + a) + 0.02 * k
        parts.append(bar(np.column_stack([x, y, z]), 0.014 + 0.085 * t * (1 - t) ** 0.35 + 0.012 * np.sin(t * 14 + a) * t * (1 - t), 7, 0.5))
        end = np.column_stack([x, y, z])[-6]
        s = np.linspace(0, 3.4 * np.pi, 34)
        side = rng.choice([-1, 1])
        curl = np.column_stack([side * np.sin(s), np.cos(s), 0 * s]) * (0.16 * (1 - s / 11.5))[:, None]
        parts.append(bar(end + curl - curl[0], 0.03 * (1 - s / 13), 7, 0.6))
    return trimesh.util.concatenate(parts)


def rises(mesh, v):
    return np.clip((v[:, 1] - v[:, 1].min()) / 1.6, 0, 1)


def ark():
    """The holy ark: a chest with a gilded lid and two winged ones that look at each other."""
    chest = trimesh.util.concatenate([block((-0.62, 0, -0.36), (0.62, 0.62, 0.36), 0.02), block((-0.68, 0.0, -0.4), (0.68, 0.09, 0.4), 0.02), block((-0.68, 0.55, -0.4), (0.68, 0.66, 0.4), 0.02),
                                      *[block((x - 0.035, 0.08, 0.35), (x + 0.035, 0.56, 0.4), 0.01) for x in (-0.6, -0.2, 0.2, 0.6)]])
    gold = [bar([[-1.25, 0.2, 0.44], [1.25, 0.2, 0.44]], 0.035, 10)]
    for x in (-0.4, 0.0, 0.4):
        a = np.linspace(0, 2 * np.pi, 21)
        gold.append(bar(np.column_stack([x + 0.1 * np.sin(a), 0.33 + 0.13 * np.cos(a), 0.39 + 0 * a]), 0.014, 6))
        gold += [trimesh.Trimesh(*feather((x, 0.33, 0.385), (np.sin(k * np.pi / 3), np.cos(k * np.pi / 3), 0), 0.09, 0.04, (0, 0, 1), 0), process=False) for k in range(6)]
    return chest, trimesh.util.concatenate(gold)


def cart():
    wheels = []
    for z in (0.62,):
        a = np.linspace(0, 2 * np.pi, 41)
        for x in (-0.62, 0.62):
            c = np.array([x, 0.42, z])
            wheels.append(bar(c + np.column_stack([np.sin(a) * 0.38, np.cos(a) * 0.38, 0 * a]), 0.045, 8))
            wheels += [bar([c, c + [np.sin(k * np.pi / 5) * 0.37, np.cos(k * np.pi / 5) * 0.37, 0]], 0.022, 6) for k in range(10)]
            hub = trimesh.creation.icosphere(2, 0.085)
            hub.vertices += c + [0, 0, 0.03]
            wheels.append(hub)
    deck = [block((-1.1, 0.62, -0.5), (1.1, 0.78, 0.55), 0.02), block((-1.1, 0.78, 0.45), (1.1, 0.9, 0.53), 0.015), bar([[1.0, 0.7, 0.1], [2.0, 0.95, 0.1], [4.6, 1.3, 0.1]], 0.05, 9)]
    return trimesh.util.concatenate(wheels + deck)


def palace():
    """The palace of Michal: a tower of blocks with a wide arched window."""
    parts = [ashlar((0, 0), (0.52, 3.35), 0.34, seed=3), ashlar((2.08, 0), (2.6, 3.35), 0.34, seed=4), ashlar((0.52, 0), (2.08, 1.3), 0.34, seed=5)]
    ring = arch(0.78, 0.4, 0.2, 13)
    ring.vertices += [1.3, 2.35, 0]
    parts.append(ring)
    parts += [block((0.38, 1.22, 0), (2.22, 1.36, 0.52)), block((0.42, 1.1, 0), (2.18, 1.23, 0.44)), block((-0.08, 3.3, 0), (2.68, 3.45, 0.52)), block((-0.03, 3.18, 0), (2.63, 3.31, 0.42))]
    parts += [block((x, 3.45, 0), (x + 0.26, 3.72, 0.4)) for x in np.arange(-0.02, 2.6, 0.47)]
    # Balusters under the sill, and a frieze of rounds.
    parts += [_moved(spin([(0, 0), (0.05, 0), (0.055, 0.04), (0.03, 0.09), (0.062, 0.2), (0.032, 0.33), (0.05, 0.38), (0, 0.38)], 16), (x, 1.36, 0.44)) for x in np.linspace(0.6, 2.0, 9)]
    parts.append(block((0.42, 1.72, 0.36), (2.18, 1.8, 0.52)))
    for side in (0.56, 2.04):
        parts.append(_moved(column(1.05, 0.06, 8), (side, 1.36, 0.36)))
    parts.append(block((0.52, 3.12, 0), (2.08, 3.2, 0.2)))
    return trimesh.util.concatenate(parts)


def _moved(mesh, at, size=1.0, turn=None):
    made = mesh.copy()
    p = np.asarray(made.vertices) * size
    made.vertices = (p if turn is None else p @ turn.T) + np.asarray(at, float)
    return made


def chamber():
    """Mary's house: a loggia on columns, open to a garden, with a bed behind a curtain and her desk."""
    parts = []
    for x in (0.0, 2.1, 4.2):
        parts.append(_moved(column(2.35, 0.13), (x, 0.12, 0.3)))
    for x in (1.05, 3.15):
        ring = arch(0.86, 0.34, 0.19, 15)
        parts.append(_moved(ring, (x, 2.47, 0.08)))
    parts += [block((-0.3, 3.52, 0), (4.5, 3.66, 0.5)), block((-0.24, 3.4, 0), (4.44, 3.53, 0.4)), block((-0.35, 0, 0), (4.55, 0.12, 0.62))]
    # Coffers seen behind, and a round window with rays.
    for x in np.arange(0.35, 4.1, 0.42):
        parts.append(block((x, 2.2, 0.0), (x + 0.34, 2.34, 0.05), 0.01, 1))
    parts += [_moved(spin([(0, 0), (0.17, 0), (0.17, 0.05), (0.11, 0.05), (0.11, 0.02), (0, 0.02)], 28), (x, 3.12, 0.40), 1.0, spun(lean=90)) for x in (2.1,)]
    return trimesh.util.concatenate(parts)


def curtain(wide, high, seed=0):
    nx, ny = 60, 16
    u, w = np.meshgrid(np.linspace(0, 1, nx), np.linspace(0, 1, ny), indexing="ij")
    gather = 1 - 0.62 * np.exp(-((w - 0.6) / 0.22) ** 2)
    x = (u - 0.0) * wide * gather
    z = 0.12 + 0.05 * np.sin(u * 44 + seed) * (0.5 + 0.5 * w) + 0.02 * np.sin(u * 91 + w * 5)
    p = np.stack([x, -w * high, z], -1).reshape(-1, 3)
    f = np.array([[i * ny + j, (i + 1) * ny + j + 1, i * ny + j + 1] for i in range(nx - 1) for j in range(ny - 1)] + [[i * ny + j, (i + 1) * ny + j, (i + 1) * ny + j + 1] for i in range(nx - 1) for j in range(ny - 1)])
    made = trimesh.Trimesh(p, f, process=False)
    return made if made.face_normals[:, 2].mean() > 0 else trimesh.Trimesh(p, f[:, ::-1], process=False)


def lectern():
    book = [block((-0.24, 1.08, -0.05), (0.0, 1.12, 0.3), 0.012), block((0.0, 1.08, -0.05), (0.24, 1.12, 0.3), 0.012)]
    lifted = trimesh.util.concatenate(book)
    q = np.asarray(lifted.vertices)
    q[:, 1] += np.abs(q[:, 0]) * 0.25 - q[:, 2] * 0.35 + 0.12
    lifted.vertices = q
    return trimesh.util.concatenate([lifted, _moved(spin([(0, 0), (0.24, 0), (0.24, 0.07), (0.12, 0.12), (0.06, 0.2), (0.05, 0.55), (0.09, 0.62), (0.05, 0.7), (0.05, 0.98), (0.2, 1.06), (0, 1.06)], 28), (0, 0, 0.12)), block((-0.28, 1.0, -0.05), (0.28, 1.06, 0.3), 0.012)])


def rays(at, n, inner, outer, spread, turn):
    """Fine bars of light from one point."""
    parts = []
    for k in range(n):
        a = np.radians(turn + spread * (k / (n - 1) - 0.5))
        w = np.array([np.cos(a), np.sin(a), 0])
        long = outer * (1.0 if k % 2 else 0.78)
        parts.append(bar([np.array(at) + w * inner, np.array(at) + w * long], [0.016, 0.004], 5, 0.7))
    return trimesh.util.concatenate(parts)


def triumph():
    """The arch the riders come from, with a relief of its own."""
    parts = [ashlar((0, 0), (0.75, 2.2), 0.4, seed=7), ashlar((2.35, 0), (3.1, 2.2), 0.4, seed=8)]
    parts.append(_moved(arch(0.8, 0.46, 0.22, 15), (1.55, 2.2, 0)))
    parts += [block((-0.1, 3.18, 0), (3.2, 3.34, 0.62)), block((-0.05, 3.06, 0), (3.15, 3.19, 0.5)), block((0.05, 3.34, 0), (3.05, 3.8, 0.4)), block((-0.06, 2.1, 0), (0.82, 2.22, 0.5)), block((2.28, 2.1, 0), (3.16, 2.22, 0.5))]
    parts += [_moved(column(2.95, 0.12), (x, 0.1, 0.52)) for x in (0.12, 2.98)]
    # The corners over the arch.
    for side in (-1, 1):
        ring = [(side * 0.8, 0.0)] + [(side * np.cos(t) * 1.03, np.sin(t) * 1.03) for t in np.linspace(0.05, np.pi / 2, 9)] + [(0, 1.05)]
        parts.append(block((0.0 if side < 0 else 2.55, 2.2, 0), (0.55 if side < 0 else 3.1, 3.1, 0.36), 0.01, 1))
    return trimesh.util.concatenate(parts)


def trajan_column(high=3.4):
    """His column, with its band winding up it."""
    r = 0.27
    shaft = spin([(0, 0.5), (r, 0.5), *[(r * (1 - 0.1 * t), 0.5 + (high - 0.95) * t) for t in np.linspace(0, 1, 90)], (0, high - 0.45)], 72)
    p = np.asarray(shaft.vertices).copy()
    turn = np.arctan2(p[:, 0], p[:, 2])
    side = np.hypot(p[:, 0], p[:, 2]) > 0.05
    wind = (p[:, 1] / 0.27 - turn / (2 * np.pi)) % 1
    push = 0.022 * np.exp(-((wind - 0.5) / 0.07) ** 2) * 1.0 + 0.014 * np.sin(turn * 17 + np.floor(p[:, 1] / 0.27) * 2) * (np.abs(wind - 0.0) > 0.1) * np.sin(wind * np.pi)
    p[:, 0] *= 1 + side * push / r
    p[:, 2] *= 1 + side * push / r
    shaft.vertices = p
    return trimesh.util.concatenate([shaft, block((-0.4, 0, -0.4), (0.4, 0.36, 0.4)), block((-0.44, 0.34, -0.44), (0.44, 0.42, 0.44)), spin([(0, 0.4), (0.33, 0.4), (0.36, 0.46), (0.28, 0.52), (0, 0.52)], 40), block((-0.36, high - 0.46, -0.36), (0.36, high - 0.36, 0.36))])


# The three stories.

LEDGE, TOP = 0.95, 4.62 # Of the frieze, above the terrace.
BIG = 1.3               # Its people are larger than life.


def wall_scene():
    """x here is s, along the terrace."""
    q = Scene()
    g = LEDGE

    def people(name, x, z, yaw, size=1.0, deep=0.5, faces=9000, up=0.0, **more):
        return q.put(name, (x, g + up, z), yaw, BIG * size, deep, faces=faces, **more)

    # 1. The Annunciation, 3 to 13.4. A garden with a wall, the angel on one knee, and the house.
    q.put(hill([(3.0, 0.25), (4.0, 0.42), (5.2, 0.3), (6.6, 0.16), (8.6, 0.06)], 0.22, 1), (0, g, 0), deep=1.0)
    q.put(ashlar((3.0, 0.2), (8.1, 1.05), 0.10, 0.3, seed=11), (0, g, 0.02), deep=1)
    q.put(block((3.0, 1.03, 0), (8.15, 1.13, 0.16)), (0, g, 0.02), deep=1)
    for x, h, k in ((3.45, 3.0, 1), (4.15, 2.5, 2), (7.95, 2.7, 3)):
        q.put(cypress(h, k), (x, g + 0.5, 0.03), deep=0.5, faces=2600)
    q.put(tree(2.9, 4), (5.6, g + 0.45, 0.02), deep=0.45, faces=5200)
    q.put("p80_gabriel", (6.1, g + 0.02, 0.10), 68, BIG * 1.02, 0.46, faces=21000)
    q.put(chamber(), (8.9, g, 0.0), deep=0.95, faces=9000)
    q.put(curtain(1.0, 2.35, 1), (12.95, g + 2.45, 0.02), deep=1.1, mirror=True)
    q.put(block((11.6, 0.12, 0.0), (13.2, 0.75, 0.35)), (0, g, 0), deep=1)
    q.put(lectern(), (9.75, g + 0.12, 0.28), -62, 1.18, 0.6)
    people("p80_mary", 10.95, 0.14, -52, 1.0, 0.52, 17000, 0.12)
    q.put("eagle", (8.45, g + 3.3, 0.12), 0, 0.62, 0.8, roll=-118, faces=4500)
    q.put(rays((8.7, g + 2.9, 0.22), 13, 0.35, 2.2, 42, -27), (0, 0, 0.16), deep=0.6, kind="gold")
    for x, name in ((10.95, "p80_mary"),):
        a = np.linspace(0, 2 * np.pi, 41)
        q.put(bar(np.column_stack([np.sin(a) * 0.27, np.cos(a) * 0.27, 0 * a]), 0.016, 7), (x - 0.03, g + 2.18, 0.22), deep=0.6, kind="gold")

    # 2. David before the ark, 13.9 to 30.
    q.put(palace(), (14.0, g, 0.0), size=1.02, deep=1.0)
    people("p80_michal", 15.35, 0.10, 34, 0.82, 0.42, 9000, 1.42)
    q.put(hill([(16.6, 0.5), (18.5, 1.25), (20.5, 0.9), (23, 1.5), (25.5, 1.0), (28, 1.35), (30.2, 0.6)], 0.10, 5), (0, g, 0.0), deep=1.0)
    # The city on its hill.
    rng = np.random.default_rng(5)
    for i in range(15):
        x = 21.0 + i * 0.32
        h = rng.uniform(0.35, 1.0)
        q.put(block((x, 0.9, 0), (x + 0.3, 1.45 + h, 0.05 + 0.05 * (i % 3)), 0.01, 1), (0, g, 0), deep=1)
        q.put(block((x + 0.1, 1.2 + h * 0.6, 0), (x + 0.18, 1.35 + h * 0.6, 0.02), 0.004, 1), (0, g, 0.055 + 0.05 * (i % 3)), deep=0.5)
    for x, k in ((17.2, 6), (29.7, 7)):
        q.put(cypress(2.7, k), (x, g + 0.7, 0.03), deep=0.4, faces=2200)
    q.put(cart(), (18.75, g, 0.04), size=1.12, deep=0.55, faces=9000)
    chest, gilt = ark()
    q.put(chest, (18.75, g + 1.0, 0.10), size=1.2, deep=0.5)
    q.put(gilt, (18.75, g + 1.0, 0.42), size=1.2, deep=0.45, kind="gold")
    for side in (-1, 1):
        w = trimesh.util.concatenate([feathers([(side * 0.42, 0.42, 0.05), (side * 0.22, 0.72, 0.08), (side * 0.03, 0.78, 0.08)], [(side * 0.7, -0.75, 0), (side * 0.3, -1, 0), (0, -1, 0)], [0.42, 0.5, 0.42], (0, 0, 1), 0.075), _moved(person("p80_bent_c") if False else trimesh.creation.icosphere(3, 0.085), (side * 0.43, 0.6, 0.07)), bar([[side * 0.47, 0.0, 0.05], [side * 0.46, 0.25, 0.06], [side * 0.43, 0.5, 0.06]], [0.15, 0.12, 0.06], 12)])
        q.put(w, (18.75, g + 1.0 + 0.66 * 1.2, 0.14), size=1.2, deep=0.7, kind="gold", faces=5000)
    q.put("ox_b", (22.05, g, 0.02), 90, 1.2, 0.42, faces=9000)
    q.put("ox_a", (22.5, g - 0.03, 0.20), 90, 1.24, 0.42, faces=14000)
    people("p80_singer_d", 20.35, 0.06, 70, 0.95, 0.4, 8000)
    # The one with the censer, and its smoke.
    q.put(smoke(1.95, 3, 4.2), (24.45, g + 1.4, 0.02), deep=0.8, faces=13000, kind="stir", weight=rises)
    q.put(spin([(0, 0), (0.06, 0), (0.12, 0.07), (0.11, 0.13), (0.13, 0.15), (0.08, 0.24), (0.03, 0.27), (0.02, 0.33), (0, 0.33)], 20), (24.45, g + 1.12, 0.16), deep=0.7, kind="gold")
    people("p80_david", 25.45, 0.20, 62, 1.02, 0.5, 17000, 0.05)
    for name, x, z, yaw, size in (("p80_singer_c", 26.75, 0.02, 60, 0.96), ("p80_singer_a", 27.25, 0.2, 78, 1.0), ("p80_singer_d", 27.95, 0.02, 95, 1.0), ("p80_singer_b", 28.45, 0.17, 84, 1.0), ("p80_singer_c", 29.2, 0.02, 40, 1.0), ("p80_singer_a", 29.75, 0.16, 100, 0.98)):
        people(name, x, z, yaw, size, 0.42, 9500)
    # Farther choirs, low in the stone, row above row.
    for i in range(13):
        q.put("p80_singer_" + "acdb"[i % 4], (25.95 + i * 0.33, g + 0.72 + 0.10 * (i % 2), 0.01), 70 + 12 * np.sin(i * 2), BIG * 0.86, 0.13, faces=2600)

    for x, y, w, k in ((19.9, 2.55, 1.6, 1), (27.0, 3.18, 2.6, 2), (17.0, 3.2, 1.3, 5)):
        q.put(cloud(w, k), (x, g + y, 0.0), deep=0.6, faces=5000)

    # 3. Trajan and the widow, 30.6 to 44.
    q.put(triumph(), (30.75, g, 0.0), size=1.0, deep=0.85)
    q.put(hill([(33.6, 0.3), (36, 0.7), (38.5, 0.45), (41, 0.9), (44, 0.5)], 0.08, 9), (0, g, 0), deep=1.0)
    q.put(trajan_column(3.35), (42.55, g + 0.2, 0.0), size=1.0, deep=0.55)
    q.put(tree(2.6, 9, 0.8), (43.4, g + 0.3, 0.01), deep=0.35, faces=3600)
    for x, y, w, k in ((38.4, 3.15, 2.2, 3), (3.4, 3.2, 1.8, 4)):
        q.put(cloud(w, k), (x, g + y, 0.0), deep=0.6, faces=5000)
    # Riders in three depths.
    for x, z, size, k, faces in ((32.35, 0.10, 1.0, "horse_b", 6500), (34.0, 0.02, 0.98, "horse_a", 6000), (35.6, 0.01, 0.97, "horse_b", 6000)):
        q.put(k, (x, g + 0.1, z), 90, BIG * size, 0.3, faces=faces)
        q.put("p80_rider", (x - 0.1, g + 0.1 + (1.33 - 0.93) * BIG * size, z + 0.05), 84, BIG * size, 0.28, faces=7000)
    q.put("rearing", (34.35, g, 0.16), 80, 1.12, 0.42, faces=13000)
    q.put("p80_soldier", (33.2, g, 0.26), 78, BIG, 0.42, faces=11000)
    q.put("horse_a", (37.75, g, 0.17), 86, BIG * 1.1, 0.46, faces=20000)
    q.put("p80_trajan", (37.6, g + (1.25 - 0.93) * BIG * 1.1, 0.24), 82, BIG * 1.06, 0.46, faces=15000)
    q.put("p80_soldier", (36.1, g, 0.24), 80, BIG * 0.98, 0.4, faces=11000)
    people("p80_widow", 40.25, 0.2, -84, 1.06, 0.52, 17000)
    q.put("p80_soldier", (41.75, g, 0.04), -70, BIG * 0.96, 0.32, faces=8000)
    # The son for whom her heart is breaking.
    q.put("p80_child_a", (41.7, g + 0.14, 0.12), 0, 1.25, 0.45, lean=-78, roll=84, faces=6000)
    for x, y, seed, wide in ((33.05, 3.55, 1, 1.15), (35.05, 3.62, 2, 1.3), (36.75, 3.6, 3, 1.2), (41.55, 3.5, 4, 1.1)):
        q.put(banner(wide, 0.72, seed), (x, g + y - 0.12, 0.05), deep=1.0, kind="stir", weight=far_from_pole)
        q.put(bar([[x, g + 1.0, 0.1], [x, g + y - 0.05, 0.12]], 0.022, 8), (0, 0, 0.06), deep=1)
    for x, y in ((34.2, 2.72), (36.05, 2.8), (38.95, 2.62)):
        q.put("eagle", (x, g + y, 0.10), 12, 0.74, 0.7, faces=5200, kind="gold")
        q.put(bar([[x, g + 0.9, 0.12], [x, g + y - 0.08, 0.14]], 0.02, 8), (0, 0, 0.02), deep=1)
        a = np.linspace(0, 2 * np.pi, 33)
        q.put(bar(np.column_stack([x + np.sin(a) * 0.15, g + y - 0.33 + np.cos(a) * 0.15, 0 * a]), 0.03, 7), (0, 0, 0.1), deep=0.7, kind="gold")
    return q


def frame():
    """The border round the stories: a plinth, egg and dart, a cornice, pilasters between the stories."""
    parts = []
    s0, s1 = plan.FRIEZE
    n = int((s1 - s0) / 0.5)

    def strip(profile, low=s0 - 0.25, high=s1 + 0.25):
        """A molding all along: (y, z) from the bottom to the top."""
        xs = np.linspace(low, high, int((high - low) / 0.25) + 1)
        profile = np.array(profile, float)
        k = len(profile)
        p = np.array([[x, y, z] for x in xs for y, z in profile])
        f = [[i * k + j, (i + 1) * k + j, (i + 1) * k + j + 1] for i in range(len(xs) - 1) for j in range(k - 1)] + [[i * k + j, (i + 1) * k + j + 1, i * k + j + 1] for i in range(len(xs) - 1) for j in range(k - 1)]
        made = trimesh.Trimesh(p, f, process=False)
        if (made.face_normals[:, 2].mean() < 0):
            made.invert()
        # Hard edges, or the molding looks like soap.
        made.unmerge_vertices()
        return made

    b, t = LEDGE, TOP
    parts.append(strip([(-0.05, 0.62), (0.16, 0.62), (0.19, 0.57), (0.23, 0.55), (0.23, 0.48), (0.70, 0.48), (0.70, 0.55), (0.75, 0.60), (0.80, 0.62), (0.84, 0.62), (0.86, 0.66), (b - 0.01, 0.66), (b, 0.62), (b, 0.0)]))
    parts.append(strip([(t, 0.0), (t, 0.52), (t + 0.05, 0.55), (t + 0.05, 0.60), (t + 0.22, 0.62), (t + 0.24, 0.70), (t + 0.36, 0.74), (t + 0.40, 0.86), (t + 0.52, 0.90), (t + 0.56, 0.96), (t + 0.62, 0.96), (t + 0.70, 0.80), (t + 0.95, 0.35), (t + 1.2, 0.05)]))
    # Eggs between darts under the cornice, dentils over them, and a scroll of leaves along the plinth.
    egg = trimesh.creation.icosphere(2, 1.0)
    for x in np.arange(s0 - 0.1, s1 + 0.1, 0.19):
        e = egg.copy()
        e.vertices = e.vertices * [0.058, 0.085, 0.05] + [x, t + 0.135, 0.62]
        parts.append(e)
        parts.append(bar([[x + 0.095, t + 0.21, 0.63], [x + 0.095, t + 0.06, 0.635]], [0.016, 0.005], 5))
    for x in np.arange(s0 - 0.1, s1 + 0.1, 0.2):
        parts.append(block((x - 0.06, t + 0.25, 0.6), (x + 0.06, t + 0.36, 0.8), 0.008, 1))
    period = 1.05
    for i, x in enumerate(np.arange(s0 + 0.35, s1 - 0.2, period)):
        up = 1 if i % 2 else -1
        a = np.linspace(-0.2, 3.1 * np.pi, 40)
        r = 0.19 * (1 - a / 11.8)
        c = np.array([x, 0.465, 0.5])
        curl = c + np.column_stack([np.sin(a) * r * -1, up * np.cos(a) * r, 0 * a])
        parts.append(bar(curl, 0.03 * (1 - a / 13), 6, 0.8))
        parts.append(bar([curl[0], (curl[0] + c + [period, -up * 0.185, 0]) / 2, c + [period, -up * 0.185, 0]], 0.027, 6, 0.8))
        for k in range(7):
            w = np.array([np.sin(k * 0.9), np.cos(k * 0.9), 0.25])
            parts.append(trimesh.Trimesh(*feather(c + [0, 0, 0.01], w, 0.07, 0.05, (0, 0, 1), 0.3), process=False))
        for k in (3, 8, 13, 19):
            w = unit(curl[k] - c) + np.array([0.4, 0, 0])
            parts.append(trimesh.Trimesh(*feather(curl[k], w, 0.17, 0.085, (0, 0, 1), 0.35), process=False))
    # Pilasters.
    for x in (s0 - 0.12, 13.65, 30.42, s1 + 0.12):
        parts.append(block((x - 0.17, b, 0), (x + 0.17, t, 0.5), 0.02))
        parts.append(block((x - 0.11, b + 0.45, 0.4), (x + 0.11, t - 0.5, 0.485), 0.01, 1))
        parts += [block((x - 0.21, b, 0), (x + 0.21, b + 0.2, 0.56)), block((x - 0.21, t - 0.2, 0), (x + 0.21, t, 0.58)), block((x - 0.19, t - 0.3, 0), (x + 0.19, t - 0.2, 0.54))]
        for k in range(9):
            y = b + 0.62 + k * (t - b - 1.25) / 8
            for side in (-1, 1):
                parts.append(trimesh.Trimesh(*feather((x, y, 0.49), (side * 0.75, 0.8, 0.1), 0.2, 0.075, (0, 0, 1), 0.3), process=False))
            ball = trimesh.creation.icosphere(1, 0.028)
            ball.vertices += [x, y + 0.02, 0.51]
            parts.append(ball)
    # The ends, which are seen on coming and going.
    for x in (s0 - 0.32, s1 + 0.32):
        parts += [block((x - 0.12, -0.06, 0), (x + 0.12, b + 0.02, 0.70), 0.012), block((x - 0.12, b, 0), (x + 0.12, t, 0.44), 0.012), block((x - 0.14, t - 0.02, 0), (x + 0.14, t + 0.24, 0.72), 0.012), block((x - 0.17, t + 0.22, 0), (x + 0.17, t + 0.66, 1.0), 0.02), block((x - 0.13, t + 0.64, 0), (x + 0.13, t + 0.98, 0.42), 0.02)]
    return trimesh.util.concatenate(parts)


def bend(v, n, base=plan.HIGH):
    """From the wall's own space (s, up, out) into the world."""
    a = v[:, 0] / plan.RADIUS
    r = plan.RADIUS + v[:, 2]
    p = np.column_stack([plan.WALL_X - plan.RADIUS + r * np.cos(a), v[:, 1] + base, plan.WALL_Z - r * np.sin(a)])
    m = np.column_stack([-n[:, 0] * np.sin(a) + n[:, 2] * np.cos(a), n[:, 1], -n[:, 0] * np.cos(a) - n[:, 2] * np.sin(a)])
    return p, m


INTO = 0.62 # The stories lie this deep in the wall: its face at `out` 0 is the front of the frame.


def save(picture, name, **how):
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(picture).save(OUT / name, **how)


def make_wall(look):
    scene = wall_scene()
    v, n, f, tone, kind, weight = scene.all()
    keep = seen_faces(v, f)
    keep &= (v[f][:, :, 1] < TOP).all(1)
    print("stories:", len(f), "triangles,", keep.sum(), "seen")
    f, kind = f[keep], kind[keep]
    edge = frame()
    ev, en, ef = np.asarray(edge.vertices), np.asarray(edge.vertex_normals), np.asarray(edge.faces)[np.asarray(edge.face_normals)[:, 2] > -0.25]
    print("frame:", len(ef))
    v, n, tone, weight = np.concatenate([v, ev]), np.concatenate([n, en]), np.concatenate([tone, np.ones(len(ev))]), np.concatenate([weight, np.zeros(len(ev))])
    f, kind = np.concatenate([f, ef + len(v) - len(ev)]), np.concatenate([kind, np.zeros(len(ef), int)])
    s0, s1 = plan.FRIEZE
    low, step = (s0 - 0.4, -0.05), 0.011
    size = (int((s1 - s0 + 0.8) / step), int(5.9 / step))
    height, _, _ = raster(v, np.zeros((len(v), 1), np.float32), f, *low, step, *size, 0.0)
    color = np.ones((len(v), 4))
    back = np.stack(np.meshgrid(np.arange(size[0]), np.arange(size[1])), -1)
    light = np.zeros((size[1], size[0], 3))
    for a in np.arange(s0 - 0.4, s1 + 0.4, 4.0): # The way to the sun turns a little along the wall.
        ways = np.array([plan.local(plan.SUN, a + 2), plan.local(plan.GLOW, a + 2)])
        sizes = np.array([0.07, 0.6])
        mine = np.flatnonzero((v[:, 0] >= a) & (v[:, 0] < a + 4))
        if len(mine):
            color[mine, :3] = shine(height, step, *low, v[mine], n[mine], ways, sizes, 0.9)
        i0, i1 = int((a - low[0]) / step), min(int((a + 4 - low[0]) / step), size[0])
        if i1 > i0:
            gx, gy = np.meshgrid(np.arange(i0, i1), np.arange(size[1]))
            p = np.column_stack([low[0] + (gx.ravel() + 0.5) * step, low[1] + (gy.ravel() + 0.5) * step, np.zeros(gx.size)])
            light[:, i0:i1] = shine(height, step, *low, p, np.tile([0.0, 0, 1], (len(p), 1)), ways, sizes, 0.9).reshape(size[1], i1 - i0, 3)
    color[:, 0] *= tone ** 0.8
    picture = (np.clip(light[::-1], 0, 1) * 255).astype(np.uint8)
    save(np.asarray(Image.fromarray(picture).resize((4096, 576), Image.LANCZOS)), "wall_light.webp", quality=92)
    print("light map covers s", low[0], "to", low[0] + size[0] * step, "and y", low[1], "to", low[1] + size[1] * step)
    color[:, 3] = 1.0
    parts = []
    for k, id_ in enumerate(("stone", "gold", "stir")):
        for i, a in enumerate(np.arange(s0 - 1, s1 + 1, 7.0)):
            middle = v[f].mean(1)[:, 0]
            mine = f[(kind == k) & (middle >= a) & (middle < a + 7)]
            if len(mine) == 0:
                continue
            used, inverse = np.unique(mine, return_inverse=True)
            c = color[used].copy()
            if k == 2:
                c[:, 3] = 1 - weight[used]
            q = v[used].copy()
            q[:, 2] -= INTO
            p, m = bend(q, n[used])
            parts.append((f"{id_}_{i}", p, m, c, inverse.reshape(-1, 3)))
    # The stone behind the stories, coarse: its light is in the picture.
    xs, ys = np.linspace(s0 - 0.3, s1 + 0.3, 90), np.linspace(LEDGE - 0.05, TOP + 0.05, 8)
    g = np.array([[x, y, -INTO] for x in xs for y in ys])
    quads = np.array([[i * 8 + j, (i + 1) * 8 + j, (i + 1) * 8 + j + 1] for i in range(89) for j in range(7)] + [[i * 8 + j, (i + 1) * 8 + j + 1, i * 8 + j + 1] for i in range(89) for j in range(7)])
    p, m = bend(g, np.tile([0.0, 0, 1], (len(g), 1)))
    parts.append(("back", p, m, np.ones((len(g), 4)), quads))
    print("frieze:", sum(len(x[4]) for x in parts), "triangles,", write("p80_frieze", parts) // 1024, "KB")
    if look:
        shown = draw(v, n, color, f, kind, low, step, size)
        shown[(height <= 0)] = (light[(height <= 0)] @ [90, 120, 40]).clip(0, 255)[:, None]
        picture = Image.fromarray(shown[::-1])
        (ROOT / "out/figures").mkdir(parents=True, exist_ok=True)
        w = picture.width // 3
        sheet = Image.new("RGB", (w, picture.height * 3))
        for i in range(3):
            sheet.paste(picture.crop((i * w, 0, (i + 1) * w, picture.height)), (0, i * picture.height))
        sheet.save(ROOT / "out/figures/p80_wall.png")


def draw(v, n, color, f, kind, low, step, size):
    """As lit by the sun, to judge it without the game."""
    tint = np.ones((len(v), 1))
    z, which, got = raster(v, np.column_stack([n, color[:, :3]]).astype(np.float32), f, *low, step, *size, 0.0)
    way = plan.local(plan.SUN, 20.0)
    lit = np.clip(got[..., :3] @ way, 0, 1) * got[..., 4] * 190 + got[..., 3] ** 2 * 75
    shown = np.repeat(np.clip(lit, 0, 255)[..., None], 3, 2)
    gold = np.zeros(which.shape, bool)
    gold[which >= 0] = kind[which[which >= 0]] == 1
    shown[gold] *= [1.0, 0.8, 0.45]
    return shown.astype(np.uint8)


# The proud, under foot. x runs from the wall to the edge and y along the way.

WIDE, LONG = plan.FLOOR_OUT[1], plan.FLOOR[1]


def crack(points, wide, deep=0.03):
    return bar(np.column_stack([points, np.full(len(points), 0.0)]), wide, 6, deep / wide)


def flame(at, long, wide, seed=0):
    t = np.linspace(0, 1, 16)
    x = at[0] + 0.12 * long * np.sin(t * 7 + seed) * t
    return bar(np.column_stack([x, at[1] + long * t, 0 * t + 0.02]), wide * np.sin(np.pi * (0.18 + 0.82 * t) ** 0.8) + 0.004, 8, 0.5)


def floor_scenes():
    scenes = []
    mid = WIDE / 2

    # Lucifer, down from heaven, flaming with lightnings.
    q = Scene()
    for k in range(22):
        a = np.radians(8 + k * 164 / 21)
        w = np.array([np.cos(a), np.sin(a)])
        q.put(bar(np.column_stack([np.array([mid, 5.0]) - w * [[r] for r in (0.5, 2.2, 5.2)], [0.0, 0.0, 0.0]]), [0.05, 0.035, 0.01], 5, 0.5), (0, 0, 0), deep=0.5)
    for side, seed in ((-1, 0), (1, 1)):
        x = [mid + side * a for a in (1.5, 1.05, 1.55, 0.9, 1.35, 0.85)]
        q.put(bar(np.column_stack([x, [4.35, 3.4, 3.1, 2.0, 1.75, 0.35], [0.02] * 6]), [0.09, 0.07, 0.075, 0.05, 0.05, 0.008], 4, 0.5), (0, 0, 0.0), deep=1)
    q.put("p80_lucifer", (mid + 0.05, 3.32, 0.02), 0, 1.35, 0.3, roll=196)
    for x, y, r, s in ((0.55, 3.6, 150, 0.5), (3.95, 3.3, 215, 0.52), (3.75, 1.0, 170, 0.42)):
        q.put("p80_lucifer", (x, y, 0.0), 20, s, 0.22, roll=r, faces=5000)
    q.put(hill([(0, 0.35), (1.2, 0.55), (2.2, 0.2), (3.2, 0.5), (4.5, 0.3)], 0.07, 3), (0, 0, 0), deep=1)
    for i in range(9):
        q.put(flame((0.3 + i * 0.49, 0.3), 0.55 + 0.2 * (i % 3), 0.07, i), (0, 0, 0.0), deep=1)
    scenes.append(q)

    # Briareus, struck by the dart, heavy on the earth.
    q = Scene()
    q.put("p80_briareus", (mid - 0.55, 0.95, 0.02), 0, 1.36, 0.3, roll=-27)
    q.put(hill([(0, 0.25), (1.5, 0.35), (3, 0.2), (4.5, 0.4)], 0.06, 3), (0, 0, 0), deep=1)
    for i, (x, y, r) in enumerate(((0.55, 0.75, 0.32), (3.95, 0.8, 0.36), (0.5, 3.9, 0.4), (4.05, 3.7, 0.3), (1.35, 0.5, 0.22), (3.3, 4.1, 0.26))):
        q.put(boulder(i + 20, (x, y, 0), (r, r * 0.8, r * 0.6)), (0, 0, -0.03), deep=0.3)
    for k in range(5):
        q.put(crack([(0.1 + k, 4.4), (0.4 + k * 0.9, 3.6 - k * 0.1), (0.2 + k * 0.95, 3.0)], 0.018), (0, 0, 0), deep=1)
    scenes.append(q)

    # Nimrod at the foot of his great labor.
    q = Scene()
    steps = [(0, 0)]
    for k in range(7):
        r = 1.65 - k * 0.2
        steps += [(r, k * 0.42), (r, k * 0.42 + 0.34), (r - 0.05, k * 0.42 + 0.42)]
    tower = spin(steps + [(0, 2.95)], 64)
    q.put(tower, (mid + 0.35, 1.25, 0.0), deep=0.13, back=-1.65)
    for k in range(7):
        r = 1.65 - k * 0.2
        for a in np.arange(-80, 81, 180 / (15 - k)):
            x, z = np.sin(np.radians(a)) * r, np.cos(np.radians(a)) * r
            hole = arch(0.055 * max(np.cos(np.radians(a)), 0.25), 0.02, 0.03, 5)
            q.put(hole, (mid + 0.35 + x, 1.25 + k * 0.42 + 0.17, (z + 1.65) * 0.13), deep=1)
    q.put(hill([(0, 1.1), (1.3, 1.45), (3.1, 1.2), (4.5, 1.5)], 0.05, 6), (0, 0, 0.03), deep=1)
    q.put("p80_nimrod", (1.05, 1.2, 0.2), 14, 1.42, 0.3)
    for i, (x, y, s) in enumerate(((2.75, 0.5, 0.72), (3.35, 0.72, 0.68), (3.95, 0.5, 0.74), (0.45, 0.6, 0.7), (4.15, 1.4, 0.5), (3.6, 1.55, 0.46))):
        q.put("p80_singer_" + "dbca"[i % 4], (x, y, 0.2), (-60, 50, -100, 80, -50, 60)[i], s, 0.24, faces=5000)
    for i, (x, y) in enumerate(((2.2, 0.4), (1.75, 0.28), (2.5, 0.25), (0.9, 0.3), (3.0, 4.1), (3.35, 3.85))):
        q.put(block((-0.17, -0.1, 0), (0.17, 0.1, 0.09)), (x, y, 0.02), deep=0.8, roll=i * 31)
    scenes.append(q)

    # Niobe among her seven and seven.
    q = Scene()
    q.put(hill([(0, 0.3), (1.5, 0.2), (3.2, 0.35), (4.5, 0.2)], 0.05, 4), (0, 0, 0), deep=1)
    q.put("p80_niobe", (mid, 1.55, 0.03), 8, 1.5, 0.3)
    rng = np.random.default_rng(3)
    for i in range(14):
        a = 2 * np.pi * (i + 0.5) / 14
        x, y = mid + np.sin(a) * 1.5, 2.2 + np.cos(a) * 1.55
        q.put("p80_child_" + "ab"[i % 2], (x, y, 0.0), rng.uniform(-25, 25), 0.95, 0.24, roll=np.degrees(-a) + 90 + rng.uniform(-35, 35), faces=3800, mirror=i % 3 == 0)
    for i in range(9):
        a, r = rng.uniform(0, 6.28), rng.uniform(1.0, 1.9)
        p = np.array([mid + np.sin(a) * r, 2.2 + np.cos(a) * r, 0.10])
        w = np.array([0.35 + 0.2 * rng.random(), 0.9, 0])
        q.put(trimesh.util.concatenate([bar([p, p + w * 0.62], 0.012, 6), trimesh.Trimesh(*feather(p + w * 0.45, w + [0.4, 0, 0], 0.17, 0.05, (0, 0, 1)), process=False), trimesh.Trimesh(*feather(p + w * 0.45, w - [0.4, 0, 0], 0.17, 0.05, (0, 0, 1)), process=False)]), (0, 0, 0.09), deep=0.6)
    scenes.append(q)

    # Saul, on his own sword, in Gilboa.
    q = Scene()
    q.put(hill([(0, 2.6), (1.0, 3.6), (1.8, 2.9), (2.9, 3.95), (3.8, 3.1), (4.5, 3.5)], 0.045, 2), (0, 0, 0), deep=1)
    q.put(hill([(0, 2.0), (1.5, 2.5), (3.0, 2.1), (4.5, 2.6)], 0.05, 8), (0, 0, 0.02), deep=1)
    q.put(hill([(0, 0.75), (2.0, 0.85), (4.5, 0.7)], 0.05, 5), (0, 0, 0.05), deep=1)
    q.put("p80_saul", (mid - 0.15, 0.75, 0.09), 62, 2.1, 0.28)
    dead = [bar([[3.85, 0.7, 0.1], [3.75, 1.7, 0.1], [3.9, 2.6, 0.1], [3.7, 3.4, 0.1]], [0.12, 0.09, 0.06, 0.02], 8)]
    for a, b in (((3.77, 1.9), (3.1, 2.8)), ((3.88, 2.4), (4.35, 3.2)), ((3.4, 2.4), (3.0, 2.45)), ((3.85, 2.8), (3.45, 3.5)), ((4.1, 2.8), (4.4, 2.75))):
        dead.append(bar([[*a, 0.1], [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 0.1, 0.1], [*b, 0.1]], [0.05, 0.03, 0.008], 6))
    q.put(trimesh.util.concatenate(dead), (0, 0, 0.06), deep=0.5)
    ring = trimesh.creation.icosphere(4, 1.0)
    p = ring.vertices * [0.48, 0.48, 0.12]
    r = np.hypot(p[:, 0], p[:, 1])
    ring.vertices = p + np.column_stack([0 * r, 0 * r, 0.03 * np.exp(-((r - 0.4) / 0.03) ** 2) + 0.05 * np.exp(-(r / 0.08) ** 2)])
    q.put(ring, (0.75, 0.75, 0.08), deep=0.6)
    q.put(bar([[0.3, 0.35, 0], [2.6, 0.5, 0]], 0.025, 7), (0, 0, 0.1), deep=0.6)
    scenes.append(q)

    # Arachne, half spider, on the shreds of her work.
    q = Scene()
    c = np.array([mid, 2.25])
    for k in range(18):
        a = 2 * np.pi * k / 18 + 0.05
        q.put(bar([[*c, 0], [*(c + np.array([np.sin(a), np.cos(a)]) * 3.0), 0]], 0.013, 5), (0, 0, 0.0), deep=0.8)
        for ring in range(1, 11):
            b = a + 2 * np.pi / 18
            r = 0.24 * ring + 0.05 * np.sin(ring * 3)
            if (k * 7 + ring * 3) % 11 == 0:
                continue # Torn.
            p0, p1 = c + np.array([np.sin(a), np.cos(a)]) * r, c + np.array([np.sin(b), np.cos(b)]) * r
            q.put(bar([[*p0, 0], [*((p0 + p1) / 2 * 0.97 + c * 0.03), 0], [*p1, 0]], 0.0085, 4), (0, 0, 0.0), deep=0.8)
    q.put("p80_arachne", (mid, 1.5, 0.03), 0, 1.42, 0.26)
    cloth = curtain(2.2, 1.0, 4)
    q.put(cloth, (1.1, 1.0, 0.0), deep=0.35, roll=6)
    scenes.append(q)

    # Rehoboam, whom his chariot bears off when none pursues.
    q = Scene()
    q.put(hill([(0, 0.7), (1.5, 0.95), (3, 0.75), (4.5, 1.0)], 0.05, 2), (0, 0, 0), deep=1)
    for x, y, z, k in ((3.3, 1.02, 0.02, 1.06), (3.0, 0.72, 0.07, 1.12)):
        q.put("rearing", (x, y, z), 88, k, 0.2, roll=-14)
    a = np.linspace(0, 2 * np.pi, 49)
    for x, y, z in ((1.42, 1.15, 0.03), (1.15, 0.92, 0.11)):
        wheel = [bar(np.column_stack([np.sin(a) * 0.52, np.cos(a) * 0.52, 0 * a]), 0.055, 8)] + [bar([[0, 0, 0], [np.sin(b) * 0.5, np.cos(b) * 0.5, 0]], [0.04, 0.026], 6) for b in np.arange(8) * np.pi / 4]
        q.put(trimesh.util.concatenate(wheel), (x, y, z), deep=0.5)
    t = np.linspace(0, 1, 12)
    q.put(trimesh.util.concatenate([bar(np.column_stack([0.55 + 1.25 * t, 1.25 + 0.95 * np.sin(t * 1.9), 0 * t]), 0.05, 8), block((0.6, 1.2, -0.1), (1.85, 1.34, 0.12)), bar([[1.8, 1.3, 0], [2.6, 1.9, 0], [3.5, 2.35, 0]], 0.035, 7)]), (0, 0, 0.09), deep=0.5)
    panel = block((0, 0, 0), (0.95, 0.8, 0.1))
    q.put(panel, (0.75, 1.3, 0.05), deep=0.7)
    q.put("p80_rehoboam", (1.25, 1.42, 0.10), 78, 1.22, 0.24)
    for i in range(14):
        q.put(boulder(i + 50, (0.3 + (i * 0.71) % 1.5, 2.9 + (i * 0.37) % 1.3, 0), (0.09, 0.075, 0.07)), (0, 0, -0.01), deep=0.6)
    for k in range(5):
        q.put(bar([[0.05, 2.2 + k * 0.28, 0], [0.7 + 0.1 * k, 2.35 + k * 0.27, 0]], [0.004, 0.018], 5), (0, 0, 0), deep=0.7)
    scenes.append(q)

    # Troy, in ashes and in caverns.
    q = Scene()
    q.put(hill([(0, 0.6), (1.3, 0.9), (2.8, 0.7), (4.5, 1.0)], 0.06, 3), (0, 0, 0), deep=1)
    for i, (x, y, w, h, r) in enumerate(((0.35, 1.0, 0.8, 1.7, -4), (1.35, 1.1, 0.75, 1.15, 3), (3.3, 1.05, 0.95, 1.9, 5), (2.35, 1.3, 0.7, 0.8, -7))):
        tower = [ashlar((0, 0), (w, h), 0.1, 0.24, seed=30 + i)] + [block((k, h, 0), (k + 0.14, h + 0.16 + 0.1 * ((k * 10 + i) % 2), 0.12), 0.01, 1) for k in np.arange(0, w - 0.1, 0.25)]
        q.put(trimesh.util.concatenate(tower), (x, y, 0.02), deep=0.6, roll=r)
        q.put(arch(0.16, 0.05, 0.08, 7), (x + w / 2, y + 0.55, 0.06), deep=0.7, roll=r)
    for i, (x, y) in enumerate(((0.7, 2.7), (1.5, 2.3), (2.6, 2.1), (3.6, 2.95), (3.1, 2.6), (2.1, 2.4), (4.1, 2.7), (1.1, 2.7))):
        for k in range(3):
            q.put(flame((x + (k - 1) * 0.13, y), 0.9 + 0.35 * ((i + k) % 3), 0.085, i * 3 + k), (0, 0, 0.02 * k), deep=0.8)
    q.put("horse_b", (2.35, 0.78, 0.07), 90, 0.82, 0.2, faces=8000)
    q.put(block((-0.75, 0, 0), (0.75, 0.09, 0.2)), (2.35, 0.7, 0.07), deep=0.5)
    column_ = column(1.7, 0.14)
    q.put(column_, (0.4, 0.45, 0.05), deep=0.4, roll=-78)
    q.put("p80_child_a", (3.75, 0.62, 0.07), 0, 0.85, 0.3, roll=70, faces=4000)
    for i in range(16):
        q.put(block((-0.1, -0.07, 0), (0.1, 0.07, 0.1), 0.01, 1), (0.25 + (i * 0.83) % 4.0, 0.22 + (i * 0.31) % 0.5, 0.0), deep=0.7, roll=i * 47)
    scenes.append(q)
    return scenes


FINE = 1536 # Pixels of each picture.
RAISED = 0.115 # The most a carving stands up, in meters. The way there is felt and never trips.


def halved(picture):
    """Each four pixels as one, so that slanting edges are smooth."""
    return (picture[::2, ::2] + picture[1::2, ::2] + picture[::2, 1::2] + picture[1::2, 1::2]) / 4


def make_floor(look):
    from scipy.ndimage import gaussian_filter
    sheet, parts = [], []
    start, long, count = plan.FLOOR
    out0, wide = plan.FLOOR_OUT
    step = long / FINE
    edge = 0.17
    for i, scene in enumerate(floor_scenes()):
        v, n, f, tone, _, _ = scene.all()
        n = np.where(n[:, 2:] < 0, -n, n)
        # Drawn twice as large and halved in the end: edges of whole pixels look sawn on the ground.
        z, which, got = raster(v, np.column_stack([n, tone]).astype(np.float32), f, 0.0, 0.0, step / 2, FINE * 2, FINE * 2, 0.0)
        bare = which < 0
        normal = got[..., :3].astype(float)
        gx, gy = np.meshgrid((np.arange(FINE) + 0.5) * step, (np.arange(FINE) + 0.5) * step)
        # The ground of the picture has the marks of the chisel.
        flat = np.column_stack([gx.ravel(), gy.ravel(), np.zeros(gx.size)])
        marks = (noise(flat @ np.array([[0.8, 0.6, 0], [-0.6, 0.8, 0], [0, 0, 1]]) * [1.0, 0.16, 1.0], 0.03, i, 2) * 0.0026 + noise(flat, 0.5, i + 40, 3) * 0.006).reshape(FINE, FINE)
        ground = np.stack([-np.gradient(marks, step, axis=1), -np.gradient(marks, step, axis=0), np.ones_like(marks)], -1)
        marks, ground = (np.repeat(np.repeat(a, 2, 0), 2, 1) for a in (marks, ground))
        normal[bare] = ground[bare]
        normal[~bare] += ground[~bare] * [0.16, 0.16, 0]
        z = np.where(bare, marks, z)
        top = np.percentile(z, 99.9)
        z = halved(np.minimum(z, top) * (RAISED - 0.02) / max(top, 0.05))
        normal, tones = halved(unit(normal)), halved(np.where(bare, 1.0, got[..., 3]))
        # A raised border, with a string of beads in it.
        far = np.minimum(np.minimum(gx, wide - gx), np.minimum(gy, long - gy))
        rim = np.clip((edge - far) / 0.012, 0, 1) * 0.075
        along = np.where(np.minimum(gx, wide - gx) < np.minimum(gy, long - gy), gy, gx)
        bead = np.hypot(((along / 0.14) % 1 - 0.5) * 0.14, far - 0.095)
        rim += np.sqrt(np.clip(1 - (bead / 0.05) ** 2, 0, 1)) * 0.03 - 0.02 * (np.abs(far - 0.095) < 0.062)
        on_rim = far < edge
        z = np.where(on_rim, rim, z)
        round_ = np.stack([-np.gradient(rim, step, axis=1), -np.gradient(rim, step, axis=0), np.ones_like(rim)], -1)
        normal[on_rim] = round_[on_rim] * [0.8, 0.8, 1]
        normal = unit(normal)
        # Its x points out and its y along: the sun as the carving sees it.
        middle = start + long * (i + 0.5)
        ways = []
        for way in (plan.SUN, plan.GLOW):
            s, up, out = plan.local(way, middle)
            ways.append([out, s, max(up, 0.24)])
        p = np.column_stack([gx.ravel(), gy.ravel(), z.ravel()])
        light = shine(z, step, 0.0, 0.0, p, normal.reshape(-1, 3), unit(np.array(ways)), np.array([0.10, 0.6]), 0.4, step * 3).reshape(*z.shape, 3)
        light[..., 0] *= np.where(on_rim, 1.0, tones)
        light = halved(gaussian_filter(light, (1.2, 1.2, 0))) # Else a slanting edge of a shadow still shows its pixels.
        save((np.clip(light[::-1], 0, 1) * 255).astype(np.uint8), f"floor_{i}_light.webp", quality=90)
        # Red and green are the slope, as in any picture of normals, and blue the height.
        picture = np.dstack([normal[..., 0] * 0.5 + 0.5, normal[..., 1] * 0.5 + 0.5, np.clip(z / RAISED, 0, 1)])
        save((np.clip(picture[::-1], 0, 1) * 255).astype(np.uint8), f"floor_{i}.webp", quality=90)
        # The stone itself: a grid with the same heights.
        k = 91
        xs, ys = np.linspace(0, wide, k), np.linspace(0, long, k)
        jx, jy = np.minimum((xs / step).astype(int), FINE - 1), np.minimum((ys / step).astype(int), FINE - 1)
        soft = gaussian_filter(z, 13) * 0.75 # Lower than its picture, so that no edge looks sawn.
        g = np.array([[start + long * i + y, soft[b, a], out0 + x] for x, a in zip(xs, jx) for y, b in zip(ys, jy)])
        color = np.array([[x / wide, y / long, 0, 1] for x in xs for y in ys])
        quads = [[a * k + b, a * k + b + 1, (a + 1) * k + b + 1] for a in range(k - 1) for b in range(k - 1)] + [[a * k + b, (a + 1) * k + b + 1, (a + 1) * k + b] for a in range(k - 1) for b in range(k - 1)]
        p, m = bend(g, np.tile([0.0, 1, 0], (len(g), 1)), plan.HIGH + 0.0)
        quads = np.array(quads)
        a, b, c = p[quads[0]]
        if np.cross(b - a, c - a)[1] < 0:
            quads = quads[:, ::-1]
        parts.append((f"panel_{i}", p, m, color, quads))
        way = unit(np.array(ways))[0]
        big = np.asarray(Image.fromarray((np.clip(light, 0, 1) * 255).astype(np.uint8)).resize((FINE, FINE), Image.BILINEAR)) / 255.0
        lit = np.clip(normal @ way, 0, 1) * big[..., 1] * 230 + big[..., 0] ** 2 * 70
        sheet.append(np.clip(lit[::-1][::2, ::2], 0, 255).astype(np.uint8))
    print("floor:", write("p80_floor", parts) // 1024, "KB")
    if look:
        rows = [np.concatenate(sheet[k:k + 4], 1) for k in range(0, len(sheet), 4)]
        (ROOT / "out/figures").mkdir(parents=True, exist_ok=True)
        Image.fromarray(np.concatenate(rows, 0)).save(ROOT / "out/figures/p80_floor.png")


if __name__ == "__main__":
    asked = [a for a in sys.argv[1:] if not a.startswith("--")] or ["wall", "floor"]
    if "wall" in asked:
        make_wall("--look" in sys.argv)
    if "floor" in asked:
        make_floor("--look" in sys.argv)
