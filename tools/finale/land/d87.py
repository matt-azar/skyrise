#!/usr/bin/env python3
"""87, the Moon: the last piece of the garden, inside a leaning pearl with a gallery round its opening.
See docs/divine_comedy.md.

  d87.py [ledge] [pearl] [gallery]    All of them, or only these

The pearl's shape is also in d87_moon.gd and d87_pearl.gdshaderinc. `ledge` also writes data/finale/d87.json,
where everything grows.
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *

LOW, MIDDLE, HALF, WIDE, OPENING = -32.0, 5.0, 37.0, 22.5, 40.5
GALLERY, HOLE = 26.0, 11.0
KEYS = [Key((0, 40, 25), 90, 0.12), Key((2.6, 8.5, 15.5), 24, 0.1)]
STREAM = np.array([(2.55, 0.9), (2.75, 2.4), (2.1, 4.0), (2.3, 5.4), (3.0, 6.7), (3.75, 7.7), (4.3, 8.5)])
TREE = np.array((-3.5, 0.1, 4.3))
PATH = np.array([(0.0, 6.0), (-0.4, 8.6), (0.35, 11.0), (1.3, 13.0)]) # The tongue, winding out over the well.


# The pearl.

def axis(y):
    return 15 + 0.25 * y


def radius(y):
    return WIDE * np.sqrt(np.clip(1 - ((y - MIDDLE) / HALF) ** 2, 0, 1))


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def pearl(a, y):
    """The point of the shell at an angle (0 is south, 90 degrees east) and a height. Broad lips of growth
    lap over one another below, and above the gallery it is fluted like a scallop."""
    s = (y + 2.0 * np.sin(a + 0.5) + 0.7 * np.sin(3 * a + 1) + 0.35 * np.sin(5 * a + 0.5)) / 5.2
    f = s - np.floor(s)
    lip = np.where(f < 0.92, (f / 0.92) ** 2, 1 - step(0.92, 1.0, f)) * 0.4 * (1 - step(22, 25, y)) * step(-31, -27, y)
    flute = (1 - np.abs(np.sin(12 * a))) ** 2 * 0.75 * step(29.5, 36, y)
    r = radius(y) - lip - flute
    return np.stack([np.sin(a) * r, y, axis(y) + np.cos(a) * r], -1)


def grid_faces(rows, columns):
    i, j = np.meshgrid(np.arange(rows - 1), np.arange(columns), indexing="ij")
    a, b = i * columns + j, i * columns + (j + 1) % columns
    c, d = a + columns, b + columns
    return np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([b, d, c], -1).reshape(-1, 3)])


def smooth_normals(v, f):
    n = np.zeros_like(v)
    face = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for i in range(3):
        np.add.at(n, f[:, i], face)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def inward(v, f, middle):
    """Turns the triangles so that their fronts look at the middle. Godot's fronts are the other way round in the
    file's order, and glTF's are counterclockwise, as here."""
    n = smooth_normals(v, f)
    if ((middle - v) * n).sum(1).mean() < 0:
        f = f[:, ::-1]
        n = -n
    return f, n


def make_pearl():
    parts = []
    for name, ys, columns in (("low", np.concatenate([[LOW + 0.02], np.linspace(LOW + 0.3, 25.6, 200)]), 208), ("high", np.linspace(25.4, OPENING, 54), 384)):
        a = np.arange(columns) / columns * 2 * np.pi
        A, Y = np.meshgrid(a, ys)
        v = pearl(A, Y).reshape(-1, 3)
        f = grid_faces(len(ys), columns)
        f, n = inward(v, f, np.stack([v[:, 0] * 0, v[:, 1] * 0 + 5, axis(v[:, 1])], 1))
        parts.append((f"part_{name}", v, n, np.ones((len(v), 4)), f))
    parts.append(("solid", parts[0][1][:3], None, None, np.array([[0, 1, 2]])))
    print("pearl", sum(len(p[4]) for p in parts), write("d87_pearl", parts) // 1024, "KB")


def make_gallery():
    columns = 288
    a = np.arange(columns) / columns * 2 * np.pi
    middle = axis(GALLERY)

    def ring(r, y, z=middle):
        return np.stack([np.sin(a) * r, np.full(columns, 1.0) * y, z + np.cos(a) * r], 1)

    wall_ = pearl(a, np.full(columns, GALLERY))
    out = np.hypot(wall_[:, 0], wall_[:, 2] - middle) + 0.6
    foot_y = 21.8
    foot = pearl(a, np.full(columns, foot_y))
    foot[:, [0, 2]] += (foot[:, [0, 2]] - [0, axis(foot_y)]) * 0.03
    rows = [ring(out * t + (HOLE + 0.42) * (1 - t), GALLERY) for t in np.linspace(1, 0, 14)]
    # A rounded lip, then moldings down the inner face.
    rows += [ring(HOLE + r, GALLERY + y) for r, y in ((0.40, 0.05), (0.34, 0.07), (0.12, 0.07), (0.03, 0.04), (0.0, -0.02), (0.0, -0.1), (0.1, -0.13), (0.1, -0.2), (0.05, -0.22), (0.05, -0.62),
                                                       (0.1, -0.64), (0.1, -0.7), (-0.06, -0.74), (-0.1, -0.82), (-0.06, -0.9), (0.06, -0.94))]
    start = ring(HOLE + 0.06, GALLERY - 0.94)
    for t in np.linspace(0, 1, 18)[1:]:
        u = t * np.pi / 2
        flat = np.sin(u)
        drop = 1 - (1 - flat) ** 2.0 # Deep enough to hide the gate's slab when it has sunk.
        p = start.copy()
        p[:, [0, 2]] += (foot[:, [0, 2]] - start[:, [0, 2]]) * flat
        p[:, 1] += (foot[:, 1] - start[:, 1]) * drop
        rows.append(p)
    v = np.concatenate(rows)
    f = grid_faces(len(rows), columns)
    n = smooth_normals(v, f)
    if n[columns * 5, 1] < 0:
        f, n = f[:, ::-1], -n
    color = np.ones((len(v), 4))
    wall_dark = np.linspace(0, 1, 14)
    for i in range(14):
        color[i * columns:(i + 1) * columns, 0] = 0.45 + 0.55 * step(0, 0.2, wall_dark[i])
    # Nobody walks out through the shell.
    fence = np.concatenate([pearl(a, np.full(columns, y)) * [0.985, 1, 1] - [0, 0, 0] for y in (GALLERY - 0.5, GALLERY + 1.5, GALLERY + 3.2)])
    fence[:, [0, 2]] = (fence[:, [0, 2]] - [0, 21.9]) * 0.982 + [0, 21.9]
    fence_f, _ = inward(fence, grid_faces(3, columns), np.array([0, 28, 22]))
    write("d87_gallery", [("part_ring", v, n, color, f), ("solid", np.concatenate([v, fence]), None, None, np.concatenate([f, fence_f + len(v)]))])
    print("gallery", len(f))


# The ledge.

def flat_line(p, path, r):
    x, best, along = p[:, [0, 2]], np.full(len(p), 1e9), np.zeros(len(p))
    r = np.broadcast_to(np.array(r, float), len(path))
    for i, (a, b) in enumerate(zip(path[:-1], path[1:])):
        ab = b - a
        t = np.clip((x - a) @ ab / (ab @ ab), 0, 1)
        d = np.linalg.norm(x - a - t[:, None] * ab, axis=1) - (r[i] + (r[i + 1] - r[i]) * t)
        along = np.where(d < best, i + t, along)
        best = np.minimum(best, d)
    return best, along


def outline(p):
    """How far a point is from the edge of the turf, seen from above. Negative on it."""
    x, z = p[:, 0], p[:, 2]
    body = (np.sqrt((x / 6.4) ** 2 + ((z - 2.4) / 6.0) ** 2) - 1) * 5.6
    flat = np.column_stack([x, 0 * x, z])
    body = body + noise(flat, 3.2, 5, 3) * 1.1
    # Two bays, so that the well shows on both sides of the tongue.
    for bay_x, bay_z, r in ((-3.0, 8.4, 2.3), (2.0, 8.7, 1.35)):
        body = np.maximum(body, r - np.hypot(x - bay_x, z - bay_z))
    tongue, _ = flat_line(p, PATH, [1.7, 1.0, 0.82, 0.72])
    return join(body, tongue + noise(flat, 1.1, 8, 2) * 0.16, k=0.8)


def stream(p):
    return flat_line(p, STREAM, 0.0)


def top(p):
    """The height of the turf."""
    x, z = p[:, 0], p[:, 2]
    flat = np.column_stack([x, 0 * x, z])
    way = np.minimum(np.abs(x) / 1.6, 1) ** 2 * step(1.0, 3.0, np.abs(x) + np.maximum(z - 9, 0)) # Level before the elevator and along the middle.
    swell = 0.22 + 0.3 * noise(flat, 3.6, 12, 2) + 0.3 * step(2.5, 5.5, np.abs(x))
    y = np.maximum(swell, 0.0) * way
    y = y + 0.5 * step(7.0, 13.0, z) * step(3.0, 1.5, np.abs(x - 0.4)) # The tongue lifts, so that it is seen from the doors.
    far, _ = stream(p)
    return y - 0.17 * np.exp(-(far / 0.3) ** 2)


def place(p):
    x, y, z = p.T
    d2, high = outline(p), top(p)
    into = np.maximum(-d2, 0)
    deep = 0.35 + 1.15 * into ** 0.75 + 0.5 * np.maximum(noise(np.column_stack([x, 0 * x, z]), 2.0, 3, 3), 0) * np.minimum(into, 2)
    earth = np.maximum(np.maximum(d2 * 0.8, y - high), (high - deep - y) * 0.6)
    broken = rough(p, earth, 0.38, 1.6, 21, 4)
    # The turf stays smooth where it is walked on, and a sod hangs over the rock.
    calm = step(0.35, 0.05, high - y) * step(0.0, -0.35, d2)
    d = broken * (1 - calm) + earth * calm
    # White rock grown round the elevator.
    lean = np.column_stack([x * (1 + 0.05 * np.maximum(y, 0)), y, z * (1 + 0.05 * np.maximum(y, 0))])
    mass = box(lean, (-3.0, -1.0, -2.75), (3.0, 4.75, 2.05), 0.8)
    mass = join(mass, box(lean, (1.7, -1, -0.6), (3.5, 1.5, 1.35), 0.6), sphere(p, (-3.0, 0.2, 1.1), 1.1), sphere(p, (0.6, 4.6, -0.4), 1.5), k=0.7)
    mass = rough(p, mass, 0.55, 2.1, 33, 4)
    arch = np.maximum(np.where(y > 1.75, np.hypot(x / 1.0, y - 1.75), np.abs(x)) - 0.86 - 0.35 * np.maximum(z - 1.5, 0), 1.2 - z)
    mass = np.maximum(mass, -arch)
    d = join(d, mass, k=0.12)
    d = np.maximum(d, -box(p, (-1.97, -0.12, -1.48), (1.97, 3.3, 1.38)))
    # Nothing on the ground before the doors.
    clear = np.maximum(np.abs(x) - 0.95, np.maximum(1.2 - z, z - 3.4))
    d = np.where((clear < 0) & (y < 1.2) & (y > -0.3), np.maximum(np.minimum(d, 9), y - np.maximum(high, 0) * 0), d)
    return d


def paint(p, n):
    """1 is bare rock and 0 is turf."""
    d2 = outline(p)
    turf = step(0.62, 0.8, n[:, 1]) * step(0.9, 0.45, p[:, 1]) * step(-0.9, -0.5, p[:, 1])
    turf = np.maximum(turf, step(0.45, 0.2, top(p) - p[:, 1]) * step(0.3, -0.05, d2) * (p[:, 1] < 0.9) * step(-0.1, 0.5, n[:, 1]))
    far, _ = stream(p)
    near_core = np.maximum(np.abs(p[:, 0]) - 2.5, p[:, 2] - 1.7)
    return 1 - turf * step(0.16, 0.34, far + 0.05 * noise(p, 0.4, 2, 2)) * step(-0.5, 0.1, near_core)


def normal(p, e=0.05):
    n = np.column_stack([place(p + np.eye(3)[i] * e) - place(p - np.eye(3)[i] * e) for i in range(3)])
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def onto(p, off=0.0):
    """Moves points to the surface."""
    for _ in range(5):
        p = p - normal(p) * (place(p) - off)[:, None] * 0.8
    return p


def tube_mesh(path, r, sides=6):
    path = np.array(path, float)
    r = np.broadcast_to(np.array(r, float), len(path))
    way = np.gradient(path, axis=0)
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
    side = np.cross(way, [0.13, 0.31, 0.94])
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    up = np.cross(side, way)
    a = np.arange(sides) / sides * 2 * np.pi
    round_ = np.cos(a)[None, :, None] * side[:, None] + np.sin(a)[None, :, None] * up[:, None]
    v = (path[:, None] + round_ * r[:, None, None]).reshape(-1, 3)
    f = grid_faces(len(path), sides)
    n = round_.reshape(-1, 3)
    face = np.cross(v[f[0, 1]] - v[f[0, 0]], v[f[0, 2]] - v[f[0, 0]])
    return v, n, f if face @ n[f[0, 0]] > 0 else f[:, ::-1]


def grow_vines(own):
    """Stems over the white rock, and tendrils over the brink which climb the air."""
    stems, leaves, blooms = [], [], []
    for i in range(17):
        a = own.uniform(0, 2 * np.pi)
        side = i % 4
        p = np.array([[own.uniform(1.1, 2.6) * (1 if side < 2 else -1), 0.1, 2.1], [2.9, 0.1, own.uniform(-1.8, 1)], [-2.9, 0.1, own.uniform(-1.8, 1)], [own.uniform(-2, 2), 0.1, -2.6]][side if side else 0])
        way, path = np.array([own.normal(0, 0.4), 1.0, own.normal(0, 0.2)]), []
        for _ in range(own.integers(34, 62)):
            p = onto(p[None], 0.025)[0]
            path.append(p)
            n = normal(p[None])[0]
            way = way * 0.86 + np.array([own.normal(0, 0.55) - p[0] * 0.07, 0.42, own.normal(0, 0.45) + (0.1 if p[1] > 3 else 0)]) * 0.3
            way -= n * (way @ n)
            way /= np.linalg.norm(way)
            if abs(p[0]) < 1.35 and p[1] < 2.95 and p[2] > 1.3:
                way[0] += np.sign(p[0] or 1) * 0.8 # Not across the door.
            p = p + way * 0.13
        stems.append((path, np.linspace(0.024, 0.006, len(path)), None))
    edge = []
    while len(edge) < 15:
        q = np.array([[own.uniform(-7, 7), 0.0, own.uniform(-4, 13)]])
        g = np.array([(outline(q + [[0.1, 0, 0]]) - outline(q - [[0.1, 0, 0]]))[0], 0, (outline(q + [[0, 0, 0.1]]) - outline(q - [[0, 0, 0.1]]))[0]]) / 0.2
        if abs(outline(q)[0] + 0.25) < 0.1 and q[0, 2] > -1.5 and not (abs(q[0, 0]) < 3.0 and q[0, 2] > 5):
            edge.append((q[0] + [0, top(q)[0], 0], g / np.linalg.norm(g)))
    for p, out in edge:
        path, size = [], own.uniform(0.7, 1.9)
        turn_ = own.uniform(-1, 1)
        for t in np.linspace(0, 1, 44):
            aside = np.cross(out, [0, 1, 0]) * np.sin(t * 4 + turn_ * 3) * 0.22 * t * size
            path.append(p + out * (0.75 * np.sin(t * 2.0)) * size * 0.8 + np.array([0, 1, 0]) * (1.35 * t ** 2 - 0.4 * np.sin(t * 3.1)) * size + aside
                        + (out * np.sin(t ** 2 * 11) + np.array([0, 1, 0]) * (1 - np.cos(t ** 2 * 11))) * 0.17 * np.clip(t * 2 - 1, 0, 1) * size)
        stems.append((path, np.linspace(0.016, 0.003, len(path)), out))
    for path, _, out in stems:
        path = np.array(path)
        for i in range(2, len(path) - 1):
            for _ in range(2 if out is None else 1):
                n = normal(path[i][None])[0] if out is None else own.normal(0, 1, 3) + out * 0.5
                along = path[i + 1] - path[i - 1]
                tip = along / np.linalg.norm(along) * 0.6 + own.normal(0, 0.6, 3) + n * 0.45
                leaves.append((path[i] + n / np.linalg.norm(n) * 0.02, tip, n + own.normal(0, 0.25, 3), own.uniform(0.07, 0.125) * (1 if out is None else 0.8)))
            if own.random() < (0.13 if out is None else 0.1):
                n = normal(path[i][None])[0] if out is None else own.normal(0, 1, 3) + [0, 1, 0]
                blooms.append((path[i] + n / np.linalg.norm(n) * 0.05, n + [0, 0.35, 0], own.uniform(0.8, 1.25)))
    return stems, leaves, blooms


def grow_laurel(own):
    """A slender laurel whose boughs all go upward, like those di Paolo paints."""
    stems, leaves, blooms = [], [], []

    def bough(p, way, long, r, depth):
        path, n = [p], max(int(long / 0.13), 4)
        for i in range(n):
            way = way + own.normal(0, 0.11, 3) + [0, 0.13, 0]
            way /= np.linalg.norm(way)
            p = p + way * long / n
            path.append(p)
        ends = np.linspace(r, r * (0.45 if depth else 0.3), len(path))
        stems.append((path, ends, None))
        if depth < 3:
            for i in range([9, 5, 4][depth]):
                t = own.uniform([0.36, 0.3, 0.25][depth], 1)
                k = min(int(t * n), n - 1)
                aside = own.normal(0, 1, 3)
                aside -= way * (aside @ way)
                aside /= np.linalg.norm(aside)
                bough(path[k], way * 0.7 + aside * [0.62, 0.7, 0.8][depth] + [0, 0.1, 0], long * [0.46, 0.5, 0.5][depth] * (1.15 - 0.5 * t), ends[k] * 0.6, depth + 1)
        if depth >= 2:
            for i in range(1, len(path)):
                for _ in range(6):
                    tip = way * 0.7 + own.normal(0, 0.55, 3) + [0, 0.35, 0]
                    leaves.append((path[i], tip, own.normal(0, 1, 3) + [0, 0.6, 0], own.uniform(0.09, 0.15)))
            if own.random() < 0.3:
                blooms.append((path[-1], way + own.normal(0, 0.3, 3), own.uniform(0.6, 0.9)))

    bough(TREE + [0, -0.15, 0], np.array([-0.12, 1, 0.1]), 3.6, 0.085, 0)
    return stems, leaves, blooms


def on_turf(p):
    """The height of the carved ground under each place, and whether there is ground a hand's breadth around it.
    The outline alone is not enough: the brink is broken, and the model is simpler than the shape it was made from."""
    import trimesh
    scene = trimesh.load(ROOT / "art/models/finale_rock/d87.glb", force="scene", process=False)
    ground = trimesh.util.concatenate([trimesh.Trimesh(m.vertices, m.faces, process=False) for name, m in scene.geometry.items() if "solid" not in name])
    a, b, c = (ground.vertices[ground.faces[:, i]] for i in range(3))
    flat = np.cross(b - a, c - a)
    up = (np.abs(flat[:, 1]) > 0.5 * np.linalg.norm(flat, axis=1)) & (np.maximum(np.maximum(a, b), c)[:, 1] < 1.6) & (np.minimum(np.minimum(a, b), c)[:, 1] > -0.7)
    a, b, c = a[up][:, [0, 2]], b[up][:, [0, 2]], c[up][:, [0, 2]]
    highs = ground.vertices[ground.faces[up]][:, :, 1]
    # The heights drawn from above on a grid of 1 cm.
    low, size = np.array([-8.0, -5.0]), 0.01
    field = np.full((1600, 2000), -9.0)
    for A, B, C, h in zip(a, b, c, highs):
        i0, j0 = np.maximum(np.floor((np.minimum(np.minimum(A, B), C) - low) / size).astype(int), 0)
        i1, j1 = np.minimum(np.ceil((np.maximum(np.maximum(A, B), C) - low) / size).astype(int) + 1, field.shape)
        if i1 <= i0 or j1 <= j0:
            continue
        x, z = np.meshgrid(low[0] + np.arange(i0, i1) * size, low[1] + np.arange(j0, j1) * size, indexing="ij")
        whole = (B[1] - C[1]) * (A[0] - C[0]) + (C[0] - B[0]) * (A[1] - C[1])
        if abs(whole) < 1e-12:
            continue
        u = ((B[1] - C[1]) * (x - C[0]) + (C[0] - B[0]) * (z - C[1])) / whole
        v = ((C[1] - A[1]) * (x - C[0]) + (A[0] - C[0]) * (z - C[1])) / whole
        inside = (u >= -0.001) & (v >= -0.001) & (u + v <= 1.001)
        field[i0:i1, j0:j1] = np.where(inside, np.maximum(field[i0:i1, j0:j1], u * h[0] + v * h[1] + (1 - u - v) * h[2]), field[i0:i1, j0:j1])
    read = lambda q: field[tuple(np.clip(np.round((q[:, [0, 2]] - low) / size).astype(int), 0, np.array(field.shape) - 1).T)]
    high = read(p)
    ok = np.abs(high - top(p)) < 0.3
    for turn_ in np.arange(10) / 10 * 2 * np.pi:
        ok &= np.abs(read(p + np.array([np.sin(turn_), 0, np.cos(turn_)]) * 0.075) - high) < 0.1
    return high, ok


def scatter(own):
    """Grass and flowers on the turf, thick at the brink and short where people walk."""
    p = np.column_stack([own.uniform(-7.5, 7.5, 60000), np.zeros(60000), own.uniform(-4.5, 14, 60000)])
    d2, (far, _) = outline(p), stream(p)
    core = np.maximum(np.abs(p[:, 0]) - 3.0, np.maximum(p[:, 2] - 2.0, -2.8 - p[:, 2]))
    bank = np.maximum(np.maximum(1.8 - p[:, 0], p[:, 0] - 3.6), p[:, 2] - 1.8)
    ok = (d2 < -0.05) & (far > 0.24) & (core > 0.1) & (bank > 0) & ~((np.abs(p[:, 0]) < 0.75) & (p[:, 2] < 2.2))
    high, held = on_turf(p)
    ok &= held
    p, d2, far = p[ok], d2[ok], far[ok]
    p[:, 1] = high[ok] - 0.015
    path = np.abs(p[:, 0] - np.interp(p[:, 2], [2, *PATH[:, 1]], [0, *PATH[:, 0]]))
    tongue = step(6.6, 7.8, p[:, 2]) * step(2.0, 1.5, path)
    size = np.clip(0.27 + 0.45 * step(0.45, 1.5, path) - 0.12 * step(-1.4, -0.3, d2) + 0.25 * noise(p, 1.3, 4, 2), 0.3, 1.5)
    size = np.where(far < 0.6, size * 1.2, size) * (1 - step(5.0, 7.0, p[:, 2]) * step(3.2, 2.0, path) * 0.35)
    size = size * (1 - tongue) + (0.26 + 0.1 * step(0.3, 0.7, path)) * tongue
    take = own.random(len(p)) < 0.14 + 0.24 * step(0.3, 0.8, path)
    grass = np.column_stack([p, size])[take][:6800]
    patch = noise(p, 1.7, 44, 2)
    likely = np.clip(0.05 + 0.4 * step(0.0, 0.35, patch) + 0.35 * step(1.5, 0.8, path) + 0.3 * step(-0.8, -0.15, d2) + 0.5 * tongue, 0, 1) * step(0.22, 0.6, path + 0.6 * step(12.0, 12.8, p[:, 2]))
    take = own.random(len(p)) < likely * (0.36 + 0.2 * tongue)
    flowers = np.column_stack([p, size * 0.8 + 0.25 - 0.06 * tongue, (noise(p, 2.3, 61, 1) + own.normal(0, 0.25, len(p)) > 0.1).astype(float)])[take]
    return grass, flowers


def make_ledge():
    carve("d87", place, ((-9, -8.5, -5.5), (9, 5.6, 15.5)), cell=0.11, keys=KEYS, faces=72000, solid=16000, paint=paint, chunk=1000)
    own = np.random.default_rng(87)
    stems, leaves, blooms = grow_vines(own)
    more = grow_laurel(own)
    parts, start = [], 0
    points, normals, faces, tone = [], [], [], []
    for group, kind in ((stems, 0.0), (more[0], 1.0)):
        for path, r, _ in group:
            v, n, f = tube_mesh(path, r, 8 if np.max(r) > 0.05 else 5)
            points.append(v), normals.append(n), faces.append(f + start), tone.append(np.full(len(v), kind))
            start += len(v)
    v, n, f, tone = np.concatenate(points), np.concatenate(normals), np.concatenate(faces), np.concatenate(tone)
    write("d87_stems", [("part_stems", v, n, np.column_stack([np.ones(len(v)), np.ones(len(v)), np.ones(len(v)), tone]), f)])
    grass, flowers = scatter(own)
    flat = lambda rows: [round(float(c), 3) for row in rows for c in row]
    unit = lambda q: np.asarray(q, float) / np.linalg.norm(q)
    # Where a ribbon is tied: a bough at the height of a hand, on the side of whoever comes.
    boughs = np.concatenate([np.array(path)[2:] for path, r, _ in more[0] if 0.018 < np.max(r) < 0.08])
    tie = boughs[(np.abs(boughs[:, 1] - 1.75) * 2 - 0.3 * boughs[:, 0] - 0.4 * boughs[:, 2]).argmin()]
    all_leaves = [(leaves, 0.0), (more[1], 1.0)]
    made = {"grass": flat(grass), "flowers": flat(flowers),
            "leaves": [flat([(*p, *unit(tip), *unit(n), s) for p, tip, n, s in group]) for group, _ in all_leaves],
            "blooms": flat([(*p, *unit(n), s) for p, n, s in blooms + more[2]]),
            "tie": [round(float(c), 3) for c in tie], "stream": flat([(x, float(top(np.array([[x, 0, z]]))[0]), z) for x, z in STREAM])}
    (ROOT / "data/finale/d87.json").write_text(json.dumps(made, separators=(",", ":")) + "\n")
    print("stems", len(f), "grass", len(grass), "flowers", len(flowers), "leaves", len(leaves), len(more[1]), "blooms", len(blooms) + len(more[2]))


if __name__ == "__main__":
    if "plants" in sys.argv: # What grows, without carving again.
        carve = lambda *_, **__: None
        make_ledge()
        sys.exit()
    asked = sys.argv[1:]
    for name, make in (("ledge", make_ledge), ("pearl", make_pearl), ("gallery", make_gallery)):
        if not asked or name in asked:
            make()
