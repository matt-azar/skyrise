#!/usr/bin/env python3
"""Paradiso 88, Mercury: a round hall about a still pond. See docs/divine_comedy.md.

  tools/finale/land/d88.py [hall bay throne kneel island rings eagle frieze reeds people things]

Needs meshoptimizer besides what rock.py does.

Everything stands on circles about the middle. Places in the drum are told by the compass: 0 is north
(-Z), 90 east, so that whoever stands in the middle sees them run to the right. `at(turn, r, y)` gives the point.

The points' colors: red is how open a place is, green how much of the high light reaches it. Alpha 1 is
metal and 0 is stone. Blue chooses which: gold rather than silver, and lapis rather than the pale stone.
game/props/finale/paradiso/d88_stone.gdshader reads them.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from rock import *
from rock import _march

WATER = -0.5 # These are also in d88_pond.gd.
SHORE = 17.75 # Where the water ends.
WALL = 26.35 # The columns before the wall.
KEY = (0.0, 27.0, 0.0)
STONE, LAPIS, SILVER, GOLD = (0.0, 0.0), (0.0, 1.0), (1.0, 0.0), (1.0, 1.0) # Alpha and blue.


def at(turn, r, y=0.0):
    a = np.radians(turn)
    return np.stack(np.broadcast_arrays(np.sin(a) * r, y, -np.cos(a) * r), -1)


def color(open_, seen, kind):
    c = np.ones((len(open_), 4))
    kind = np.broadcast_to(np.asarray(kind, float), (len(open_), 2))
    c[:, 0], c[:, 1], c[:, 2], c[:, 3] = np.clip(open_, 0.03, 1), seen, kind[:, 1], kind[:, 0]
    return c


def fewer(v, f, want):
    """The same with about `want` triangles. meshoptimizer keeps thin cloth, legs and feathers whole, where fast_simplification tears them."""
    import meshoptimizer
    if len(f) <= want:
        return np.asarray(v, np.float32), np.asarray(f, np.int32)
    v, f = np.ascontiguousarray(v, np.float32), np.ascontiguousarray(f, np.uint32).ravel()
    kept = np.zeros_like(f)
    kept = kept[:meshoptimizer.simplify(kept, f, v, target_index_count=int(want) * 3, target_error=1.0)]
    used, back = np.unique(kept, return_inverse=True)
    return v[used], back.reshape(-1, 3).astype(np.int32)


def light_of(place, v, n, off, key=KEY):
    """How open points are, and how much of the high light they get, among what `place` describes."""
    open_ = np.ones(len(v))
    for reach, amount in ((0.08, 0.18), (0.25, 0.22), (0.7, 0.24), (1.8, 0.2)):
        open_ -= amount * np.clip(1 - place(v + n * reach) / reach, 0, 1)
    way = np.array(key) - v
    far = np.linalg.norm(way, axis=1)
    way /= far[:, None]
    seen = np.zeros(len(v))
    near = (n * way).sum(1) > -0.2
    seen[near] = _march(place, v[near] + n[near] * off, way[near], np.minimum(far[near] - 0.3, 14), 0.12)
    return open_, seen


def shape(place, low, high, cell, faces, paint, key=KEY, keep=None, thin_to=()):
    """Carves like rock.carve, but gives the parts back: a list of (points, normals, colors, triangles), one for each count of faces."""
    from skimage.measure import marching_cubes
    low, high = np.array(low, float), np.array(high, float)
    count = np.ceil((high - low) / cell).astype(int) + 1
    axes = [low[i] + np.arange(count[i]) * cell for i in range(3)]
    flat = np.stack(np.meshgrid(axes[1], axes[2], indexing="ij"), -1).reshape(-1, 2)
    field = np.stack([place(np.column_stack([np.full(len(flat), x), flat])).reshape(count[1], count[2]).astype(np.float32) for x in axes[0]])
    points, tris, _, _ = marching_cubes(field, 0.0)
    points = (points * cell + low).astype(np.float32)
    a, b, c = (points[tris[:, i]] for i in range(3))
    middle, normal = (a + b + c) / 3, np.cross(b - a, c - a)
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)
    some = np.random.default_rng(1).choice(len(tris), min(4000, len(tris)), replace=False)
    if (place(middle[some] + normal[some] * cell * 0.4) < place(middle[some] - normal[some] * cell * 0.4)).mean() > 0.5:
        tris = tris[:, ::-1]
    if keep is not None:
        tris = tris[keep(points[tris].mean(1))]
        used, back = np.unique(tris, return_inverse=True)
        points, tris = points[used], back.reshape(-1, 3)
    made = []
    for want in (faces, *thin_to):
        v, f = fewer(points, tris, want)
        e = cell * 0.7
        n = np.column_stack([place(v + e * np.eye(3)[i]) - place(v - e * np.eye(3)[i]) for i in range(3)])
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        open_, seen = light_of(place, v, n, cell * 0.6, key)
        made.append((v, n, color(open_, seen, paint(v, n)), f))
    return made


class Pile:
    """Meshes of several kinds, put together into one part. `openness` looks at all of them."""

    def __init__(self):
        self.parts = []

    def add(self, mesh, kind, open_=None):
        self.parts.append((mesh, kind, open_))
        return self

    def thinner(self, most):
        """The same with fewer triangles, about `most` in all, taken from the large pieces first."""
        made = Pile()
        own = sum(len(m.metadata["far"].faces) for m, _, _ in self.parts if "far" in m.metadata)
        share = min(1.0, max(most - own, 800) / max(1, sum(len(m.faces) for m, _, _ in self.parts if "far" not in m.metadata)))
        for m, kind, open_ in self.parts:
            if "far" in m.metadata: # People and birds have a plainer one of their own.
                made.add(m.metadata["far"], kind, open_)
                continue
            want = max(int(len(m.faces) * share), 40)
            if len(m.faces) > want + 40 and len(m.vertices) < 2 * len(m.faces): # Those with hard edges stay as they are.
                v, f = fewer(m.vertices, m.faces, want)
                m = mesh(v, f) if len(f) else m
            made.add(m, kind, open_)
        return made

    def done(self, reaches=((0.02, 0.2), (0.06, 0.28), (0.15, 0.27), (0.35, 0.2)), seen=1.0):
        cloud, tree = np.concatenate([np.concatenate([m.vertices, m.triangles_center]) for m, _, _ in self.parts]), None
        tree = cKDTree(cloud)
        v, n, c, f, start = [], [], [], [], 0
        for mesh, kind, given in self.parts:
            p, q = np.asarray(mesh.vertices), np.asarray(mesh.vertex_normals)
            open_ = np.ones(len(p)) if given is None else np.full(len(p), float(given))
            if given is None:
                for reach, amount in reaches:
                    open_ -= amount * np.clip(1 - tree.query(p + q * reach)[0] / reach, 0, 1) * 1.2
            v.append(p)
            n.append(q)
            c.append(color(np.clip(open_, 0.12, 1), seen * np.clip(open_ * 1.3, 0, 1), kind))
            f.append(np.asarray(mesh.faces) + start)
            start += len(p)
        return np.concatenate(v), np.concatenate(n), np.concatenate(c), np.concatenate(f)


def mesh(points, faces):
    return trimesh.Trimesh(np.asarray(points, float), np.asarray(faces, int), process=False)


def grid(rows, closed=False, flip=False):
    """A sheet through rows of points, (rows, columns, 3)."""
    rows = np.asarray(rows, float)
    m, n, _ = rows.shape
    i, k = np.meshgrid(np.arange(m - 1), np.arange(n if closed else n - 1), indexing="ij")
    a, b = i * n + k, i * n + (k + 1) % n
    f = np.concatenate([np.stack([a, b, b + n], -1).reshape(-1, 3), np.stack([a, b + n, a + n], -1).reshape(-1, 3)])
    return mesh(rows.reshape(-1, 3), f[:, ::-1] if flip else f)


def spin(rows, turns=40, first=0.0, last=360.0, middle=(0, 0, 0)):
    """An outline of [r, y], bottom to top on the outside, spun about y."""
    whole = last - first >= 360
    a = np.linspace(first, last, turns, endpoint=not whole)
    p = np.array([at(a, r, y) for r, y in rows]) + middle
    return grid(p, whole, flip=True)


def bar(path, r, sides=8, closed=False):
    path = np.asarray(path, float)
    r = np.broadcast_to(np.asarray(r, float), len(path))
    way = np.gradient(path, axis=0) if not closed else np.roll(path, -1, 0) - np.roll(path, 1, 0)
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
    # The first cut is carried along the path, so that it never turns over. A ring that closes stands level with its own plane.
    side = np.zeros_like(path)
    across = np.cross(way[0], [0.013, 1, 0.02]) if abs(way[0][1]) < 0.95 else np.cross(way[0], [1, 0, 0])
    if closed:
        across = np.linalg.svd(path - path.mean(0), full_matrices=False)[2][2]
    for i in range(len(path)):
        across = across - way[i] * (across @ way[i])
        across /= max(np.linalg.norm(across), 1e-9)
        side[i] = across
    over = np.cross(side, way)
    a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    rows = path[:, None] + r[:, None, None] * (np.cos(a)[None, :, None] * side[:, None] + np.sin(a)[None, :, None] * over[:, None])
    if closed:
        rows = np.concatenate([rows, rows[:1]])
    return grid(rows, True, flip=True)


def ball(where, r, fine=2):
    b = trimesh.creation.icosphere(fine, 1.0)
    return mesh(b.vertices * r + where, b.faces)


def block(low, high, cut=0.0, fine=0):
    low, high = np.array(low, float), np.array(high, float)
    b = trimesh.creation.box(high - low)
    for _ in range(fine):
        b = b.subdivide()
    b.unmerge_vertices()
    return mesh(b.vertices + (low + high) / 2, b.faces)


def double(m):
    """Seen from both sides."""
    return trimesh.util.concatenate([m, mesh(m.vertices, m.faces[:, ::-1])])


# The hall ------------------------------------------------------------------

def lathe_part(rows, turns, first=0.0, last=360.0):
    """rows are lists of [r, y, open], each list one smooth strip with its kind. Sharp edges lie between strips."""
    v, n, c, f, start = [], [], [], [], 0
    whole = last - first >= 360
    a = np.linspace(first, last, turns + 1)
    for kind, strip in rows:
        s = np.array(strip, float)
        way = np.gradient(s[:, :2], axis=0)
        flat = np.stack([-way[:, 1], way[:, 0]], 1) # To the inside of the hall, for outlines that run outward and up.
        flat /= np.linalg.norm(flat, axis=1, keepdims=True)
        p = np.stack([at(a, r, y) for r, y, _ in s])
        q = np.stack([at(a, nr, ny) for nr, ny in flat])
        g = grid(p)
        tri = np.asarray(g.faces)
        one = p.reshape(-1, 3)[tri[0]]
        if np.cross(one[1] - one[0], one[2] - one[0]) @ q.reshape(-1, 3)[tri[0][0]] < 0:
            tri = tri[:, ::-1]
        v.append(p.reshape(-1, 3))
        n.append(q.reshape(-1, 3))
        o = np.repeat(s[:, 2], len(a))
        c.append(color(o, np.clip(o * 1.4 - 0.2, 0, 1), kind))
        f.append(tri + start)
        start += len(v[-1])
    return np.concatenate(v), np.concatenate(n), np.concatenate(c), np.concatenate(f)


def curve(r0, y0, r1, y1, o0, o1, bulge, steps=6):
    """A round molding from one point to another."""
    t = np.linspace(0, 1, steps + 1)
    d = np.array([r1 - r0, y1 - y0])
    side = np.array([-d[1], d[0]])
    return [[r0 + d[0] * q + side[0] * bulge * np.sin(np.pi * q), y0 + d[1] * q + side[1] * bulge * np.sin(np.pi * q), o0 + (o1 - o0) * q] for q in t]


def hall():
    """The shore and its steps, the moldings of the drum and the ground of the frieze."""
    shore = [(STONE, [[17.75, WATER - 0.01, 0.6], [17.75, WATER + 0.10, 0.9]]), (GOLD, curve(17.75, WATER + 0.10, 17.93, WATER + 0.16, 0.95, 1, 0.28)),
             (STONE, [[17.93, WATER + 0.16, 1], [18.3, WATER + 0.16, 1], [18.55, WATER + 0.16, 0.72]]), (LAPIS, [[18.55, WATER + 0.16, 0.8], [18.55, WATER + 0.30, 1]]), (GOLD, [[18.55, WATER + 0.30, 1], [18.55, WATER + 0.33, 1], [18.59, WATER + 0.331, 1]]),
             (STONE, [[18.55, WATER + 0.33, 1], [18.95, WATER + 0.33, 1], [19.2, WATER + 0.33, 0.72]]), (LAPIS, [[19.2, WATER + 0.33, 0.8], [19.2, -0.03, 1]]), (GOLD, [[19.2, -0.03, 1], [19.2, 0.0, 1], [19.24, 0.001, 1]]),
             (STONE, [[19.2, 0, 1], [21, 0, 1], [23, 0, 1], [25, 0, 0.95], [25.7, 0, 0.8], [26.02, 0, 0.5], [26.5, 0, 0.3]])]
    # What stands above the water is drawn once more below it, so nothing of the shore goes deeper.
    bench = ([(STONE, [[25.98, 0, 0.45], [25.98, 0.36, 0.9]]), (GOLD, curve(25.98, 0.36, 25.98, 0.5, 0.9, 1, 0.45)), (STONE, [[25.98, 0.5, 0.95], [26.25, 0.5, 0.8], [26.5, 0.5, 0.5]])], 60, 0.0, 360.0)
    low = ([(GOLD, curve(26.52, 5.08, 26.12, 5.32, 0.55, 0.95, -0.2)), (STONE, [[26.12, 5.32, 0.95], [26.12, 5.42, 1]]), (GOLD, curve(26.12, 5.42, 26.2, 5.5, 1, 1, 0.5)), (STONE, [[26.2, 5.5, 1], [26.75, 5.5, 0.6]]),
                       (LAPIS, [[26.75, 5.5, 0.62], [26.75, 5.75, 0.9], [26.75, 6.6, 1], [26.75, 7.55, 0.95], [26.75, 7.9, 0.75]])], 55, 11.25, 348.75)
    high = ([(SILVER, curve(26.75, 7.9, 26.42, 8.05, 0.7, 0.9, -0.25)), (GOLD, curve(26.42, 8.05, 26.42, 8.2, 0.95, 1, 0.5)), (STONE, [[26.42, 8.2, 1], [26.3, 8.36, 1]]), (GOLD, curve(26.3, 8.36, 26.36, 8.46, 1, 1, 0.5)),
                        (STONE, [[26.36, 8.46, 1], [27.6, 8.46, 0.8]])], 60, 0.0, 360.0)
    # What the player stands on: ramps rather than steps, and a shallow bottom under the whole pond.
    rows = [(27.6, 0), (19.2, 0), (17.9, WATER + 0.16), (15.9, WATER - 0.42), (0, WATER - 0.42)]
    a = np.linspace(0, 360, 97)[:-1]
    ground = grid(np.stack([at(a, r, y) for r, y in rows]), True)
    if ground.face_normals[:, 1].mean() < 0:
        ground = mesh(ground.vertices, ground.faces[:, ::-1])
    drum = grid(np.stack([at(a, 25.95, y) for y in (-1.0, 9.0)]), True)
    solid = trimesh.util.concatenate([ground, double(drum)])
    # In quarters, so that only those in view are drawn.
    def quarters(name, rows, turns, first, last):
        a = np.linspace(first, last, 5)
        return [(f"{name}_{i}", *lathe_part(rows, turns, a[i], a[i + 1])) for i in range(4)]
    write("d88_shore", [*quarters("shore", shore, 72, 0.0, 360.0), ("solid", solid.vertices, None, None, solid.faces)])
    write("d88_drum", [*quarters("bench", *bench), *quarters("low", *low), *quarters("high", *high)])
    print("hall")


def bay():
    import d88_cut
    d88_cut.bay()


def throne():
    import d88_cut
    d88_cut.throne()


def kneel():
    import d88_cut
    d88_cut.kneel()


def island():
    """Three round steps in the middle of the pond, with the gate on them."""
    y = WATER
    rows = [(LAPIS, [[4.3, y - 0.01, 1.0], [4.3, y + 0.07, 1.0]]), (GOLD, curve(4.3, y + 0.07, 4.3, y + 0.1, 1, 1, -0.5)), (GOLD, curve(4.3, y + 0.1, 4.14, y + 0.15, 0.95, 1, -0.3)), (STONE, [[4.14, y + 0.15, 1], [3.95, y + 0.15, 0.95], [3.75, y + 0.15, 0.65]]),
            (LAPIS, [[3.75, y + 0.15, 0.8], [3.75, y + 0.26, 1]]), (GOLD, [[3.75, y + 0.26, 1], [3.75, y + 0.29, 1], [3.72, y + 0.291, 1]]), (STONE, [[3.75, y + 0.29, 1], [3.55, y + 0.29, 0.95], [3.35, y + 0.29, 0.65]]), (LAPIS, [[3.35, y + 0.29, 0.8], [3.35, y + 0.4, 1]]),
            (GOLD, curve(3.35, y + 0.4, 3.27, y + 0.44, 1, 1, -0.3)), (STONE, [[3.27, y + 0.44, 1], [2.4, y + 0.44, 1], [1.2, y + 0.44, 1], [0.01, y + 0.44, 1]])]
    v, n, c, f = lathe_part(rows, 120)
    # Built to face the hall's middle, so turned outward here.
    out = np.where((n[:, 1:2] < -0.01) | ((np.abs(n[:, 1:2]) < 0.99) & ((n * v * [1, 0, 1]).sum(1, keepdims=True) < 0)), -1.0, 1.0)
    n = n * out
    a = v[f]
    wrong = (np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]) * n[f].mean(1)).sum(1) < 0
    f = np.where(wrong[:, None], f[:, ::-1], f)
    turns = np.linspace(0, 360, 49)[:-1]
    solid = grid(np.stack([at(turns, 0.05, y + 0.44), at(turns, 3.2, y + 0.44), at(turns, 4.3, y + 0.14), at(turns, 6.2, y - 0.43)]), True)
    solid = double(solid)
    write("d88_island", [("part_0", v, n, c, f), ("solid", solid.vertices, None, None, solid.faces)])
    print("island", len(f))


# The rings and the eagle -----------------------------------------------------

def hoop(r, wide, thick, kind, pile, turns=160):
    """A flat band standing upright, facing south."""
    a = np.linspace(0, 2 * np.pi, turns, endpoint=False)
    rows = []
    for o, z in ((r - wide / 2, thick / 2), (r + wide / 2, thick / 2), (r + wide / 2, -thick / 2), (r - wide / 2, -thick / 2)):
        rows.append(np.stack([np.sin(a) * o, np.cos(a) * o, np.full(turns, z)], 1))
    for i in range(4):
        g = grid(np.stack([rows[i], rows[(i + 1) % 4]]), True)
        if (g.face_normals[0] @ (np.array([[0, 0, 1], [np.sin(a[0]), np.cos(a[0]), 0], [0, 0, -1], [-np.sin(a[0]), -np.cos(a[0]), 0]])[i])) < 0:
            g = mesh(g.vertices, g.faces[:, ::-1])
        pile.add(g, kind, 1.0)
    for o in (r - wide / 2, r + wide / 2):
        pile.add(bar(np.stack([np.sin(a) * o, np.cos(a) * o, np.zeros(turns)], 1), thick * 0.75, 6, True), kind, 1.0)


def star(where, r, points=8, deep=0.05, waist=0.4):
    """A star with ridges, both sides."""
    a = np.arange(points * 2) * np.pi / points
    q = np.where(np.arange(points * 2) % 2 == 0, r, r * waist)
    rim = np.stack([np.sin(a) * q, np.cos(a) * q, np.zeros(points * 2)], 1)
    p, f = np.concatenate([rim, [[0, 0, deep], [0, 0, -deep]]]), []
    k = points * 2
    for i in range(k):
        f += [[(i + 1) % k, i, k], [i, (i + 1) % k, k + 1]]
    m = mesh(p + where, f)
    m.unmerge_vertices()
    return mesh(m.vertices, m.faces)


def rings():
    parts = []
    near = Pile() # The eagle's perch, with twelve stars.
    hoop(4.4, 0.3, 0.05, GOLD, near)
    for i in range(24):
        a = 2 * np.pi * (i + 0.5) / 24
        near.add(star([np.sin(a) * 4.4, np.cos(a) * 4.4, 0.0], 0.12, 8, 0.07), SILVER, 1.0)
    parts.append(("ring_a", *near.done()))
    second = Pile()
    hoop(6.0, 0.12, 0.04, SILVER, second)
    for i in range(72):
        a = 2 * np.pi * i / 72
        way = np.array([np.sin(a), np.cos(a), 0])
        second.add(bar([way * 6.06, way * (6.3 if i % 6 else 6.52)], 0.014, 5), GOLD, 1.0)
    parts.append(("ring_b", *second.done()))
    third = Pile() # The deferent, with the epicycle on it.
    hoop(7.8, 0.2, 0.05, GOLD, third, 200)
    for i in range(48):
        a = 2 * np.pi * i / 48
        third.add(ball([np.sin(a) * 7.8, np.cos(a) * 7.8, 0], 0.055, 1), SILVER, 1.0)
    parts.append(("ring_c", *third.done()))
    small = Pile()
    hoop(1.35, 0.1, 0.04, GOLD, small, 90)
    hoop(0.95, 0.03, 0.03, SILVER, small, 72)
    for i in range(8):
        a = np.pi * i / 4
        w = np.array([np.sin(a), np.cos(a), 0])
        small.add(bar([w * 0.16, w * 1.32], 0.012, 5), GOLD, 1.0)
    small.add(star([0, 0, 0], 0.26, 12, 0.08), GOLD, 1.0)
    parts.append(("epicycle", *small.done()))
    planet = Pile().add(ball([0, 0, 0], 0.26, 4), SILVER, 1.0)
    hoop(0.38, 0.03, 0.02, GOLD, planet, 60)
    parts.append(("mercury", *planet.done()))
    last = Pile()
    hoop(10.0, 0.09, 0.05, SILVER, last, 220)
    hoop(9.72, 0.04, 0.04, GOLD, last, 220)
    for i in range(96): # Flames and rays, as a painter's sun has them.
        a = 2 * np.pi * i / 96
        w, s = np.array([np.sin(a), np.cos(a), 0]), np.array([np.cos(a), -np.sin(a), 0])
        long_ = 1.15 if i % 4 == 0 else 0.7 if i % 2 == 0 else 0.4
        t = np.linspace(0, 1, 9)
        bend = 0.07 * np.sin(t * np.pi * 2.5) * (i % 2 == 0)
        path = (10.05 + t * long_)[:, None] * w + bend[:, None] * s
        last.add(bar(path, 0.045 * (1 - t) + 0.004, 5), GOLD, 1.0)
    parts.append(("ring_d", *last.done()))
    write("d88_rings", parts)
    print("rings", sum(len(p[4]) for p in parts))


def feather_shapes(root, way, long_, wide, thick, p, curl=0.0, barbs=1.0):
    """How far points are from one feather: flat, with a ridge and a round end."""
    way = np.array(way, float) / np.linalg.norm(way)
    side = np.array([-way[1], way[0], 0.0])
    q = p - np.array(root, float)
    t = q @ way / long_
    s = q @ side - curl * np.clip(t, 0, 1) ** 2 * long_
    half = wide * (0.62 + 0.5 * np.clip(t, 0, 1)) * np.sqrt(np.clip(1 - np.clip((t - 0.72) / 0.28, 0, 1) ** 2, 0, 1))
    barb = 0.006 * barbs * np.cos((np.abs(s) * 1.1 + t * long_) * 95)
    h = q[:, 2] - thick * (1.0 - 0.75 * np.clip(np.abs(s) / np.maximum(half, 0.01), 0, 1) ** 1.5) - barb * (np.abs(s) > 0.018)
    ridge = np.hypot(s, q[:, 2] - thick) - 0.013
    d = np.maximum(np.maximum(np.abs(s) - half, np.maximum(-t, t - 1) * long_), np.maximum(h, -q[:, 2] - 0.02))
    return np.minimum(d, np.maximum(ridge, np.maximum(-t, t - 0.94) * long_)) * 0.75


def eagle_wing(p, lift, spread, barbs=1.0):
    """The left wing, from the shoulder at (0.28, 0.35). `lift` raises it, in degrees, and `spread` opens its feathers."""
    d = np.full(len(p), 9.0)
    a = np.radians(lift)
    arm = np.array([[0.22, 0.3], [0.75 * np.cos(a) + 0.2, 0.3 + 0.85 * np.sin(a)], [1.35 * np.cos(a * 0.9) + 0.35, 0.34 + 1.25 * np.sin(a * 0.9)]])
    def along(t):
        t = t * 2
        return arm[0] + (arm[1] - arm[0]) * t if t < 1 else arm[1] + (arm[2] - arm[1]) * (t - 1)
    n = 15
    for i in range(n): # Long ones first, then two rows over them.
        t = i / (n - 1)
        r = along(t)
        turn = np.radians(-97 + spread * t ** 1.25 + lift * 0.3 * t)
        d = np.minimum(d, feather_shapes([r[0], r[1], 0.0 + 0.012 * (i % 2)], [np.cos(turn), np.sin(turn), 0], 0.95 + 0.85 * np.sin(np.clip(t * 1.1, 0, 1) * np.pi * 0.62), 0.095, 0.035, p, 0.05, barbs))
    for row, (count, long_, z) in enumerate(((13, 0.62, 0.05), (11, 0.34, 0.09))):
        for i in range(count):
            t = i / (count - 1)
            r = along(t)
            turn = np.radians(-95 + spread * 0.92 * t ** 1.25 + lift * 0.3 * t)
            d = np.minimum(d, feather_shapes([r[0], r[1], z + 0.01 * (i % 2)], [np.cos(turn), np.sin(turn), 0], long_ * (0.85 + 0.3 * t), 0.085, 0.035, p, 0.0, barbs))
    flat = np.column_stack([p[:, 0], p[:, 1], p[:, 2] * 0.8])
    return join(d, tube(flat, [[*arm[0], 0.06], [*arm[1], 0.09], [*arm[2], 0.08]], [0.14, 0.13, 0.05]), k=0.03)


def eagle_place(p):
    """As on a standard: breast forward, wings open, the head turned to its right."""
    x, y, z = p.T
    m = np.column_stack([np.abs(x), y, z])
    d = eagle_wing(m, 34, 78)
    for i in range(5): # The tail.
        turn = np.radians(-90 + (i - 0) * 8.5)
        d = np.minimum(d, feather_shapes([0.03 * i, -0.62, -0.04 - 0.012 * i], [np.cos(turn), np.sin(turn), 0], 0.95 - 0.05 * i, 0.1, 0.035, m))
    scale = 0.016 * np.cos(m[:, 0] * 30) * np.cos(y * 24 + np.round(m[:, 0] * 30 / np.pi) * np.pi)
    body = np.sqrt((x / 0.36) ** 2 + ((y - 0.02) / 0.72) ** 2 + ((z - 0.08) / 0.3) ** 2)
    d = join(d, (body - 1) * 0.3 - scale, k=0.05)
    # Neck, head, brow and beak.
    d = join(d, tube(p, [[0, 0.45, 0.12], [0.02, 0.78, 0.16], [-0.03, 0.98, 0.19]], [0.22, 0.145, 0.13]) - scale * 0.7, k=0.08)
    d = join(d, sphere(p, (-0.07, 1.05, 0.2), 0.135), k=0.05)
    d = join(d, tube(p, [[-0.02, 1.14, 0.23], [-0.2, 1.1, 0.25]], [0.05, 0.035]), k=0.02)
    d = np.minimum(d, tube(p, [[-0.15, 1.05, 0.21], [-0.3, 1.04, 0.22], [-0.37, 0.96, 0.22], [-0.36, 0.9, 0.22]], [0.075, 0.055, 0.033, 0.006]))
    d = np.maximum(d, -sphere(p, (-0.135, 1.075, 0.315), 0.028))
    d = np.minimum(d, sphere(p, (-0.128, 1.075, 0.3), 0.024))
    # Legs with their feathers, and the claws round the ring.
    d = join(d, tube(m, [[0.2, -0.4, 0.1], [0.36, -0.72, 0.13], [0.37, -0.95, 0.1]], [0.17, 0.12, 0.05]) - scale * 0.6, k=0.05)
    for off in (-0.1, 0.0, 0.1):
        d = np.minimum(d, tube(m, [[0.37, -0.95, 0.1], [0.37 + off, -1.0, 0.2], [0.37 + off * 1.25, -1.1, 0.235], [0.37 + off * 1.25, -1.2, 0.17]], [0.045, 0.042, 0.032, 0.007]))
    return np.minimum(d, tube(m, [[0.37, -0.95, 0.1], [0.37, -1.02, -0.09], [0.37, -1.15, -0.1]], [0.04, 0.032, 0.008]))


def flying_place(p, near=(155, 0.9), far=(38, 0.7)):
    """In flight from left to right, seen from its side, for the frieze: +X is the way it goes."""
    x, y, z = p.T
    q = p.copy()
    # The near wing goes up and back, the far one is seen behind it.
    def wing(origin, lean, wide, depth):
        a = np.radians(lean)
        u = (x - origin[0]) * np.cos(a) + (y - origin[1]) * np.sin(a)
        v = -(x - origin[0]) * np.sin(a) + (y - origin[1]) * np.cos(a)
        return eagle_wing(np.column_stack([u / wide + 0.22, -v / wide + 0.3, z - depth]), 12, 84, 0.0) * min(wide, 1)
    d = np.minimum(wing((0.12, 0.12), *near, 0.06), wing((0.28, 0.12), *far, -0.05))
    for i in range(5):
        turn = np.radians(172 + i * 7)
        d = np.minimum(d, feather_shapes([-0.55, 0.02 - 0.02 * i, 0.01 * i], [np.cos(turn), np.sin(turn), 0], 0.8, 0.09, 0.03, p, 0.0, 0.0))
    body = np.sqrt((x / 0.72) ** 2 + ((y - 0.02) / 0.25) ** 2 + ((z - 0.03) / 0.22) ** 2)
    d = join(d, (body - 1) * 0.22, k=0.05)
    d = join(d, tube(p, [[0.5, 0.08, 0.05], [0.78, 0.16, 0.08], [0.95, 0.17, 0.09]], [0.17, 0.12, 0.115]), k=0.07)
    d = np.minimum(d, tube(p, [[1.0, 0.18, 0.09], [1.14, 0.16, 0.09], [1.2, 0.09, 0.09]], [0.065, 0.045, 0.006]))
    d = np.maximum(d, -sphere(p, (1.02, 0.2, 0.2), 0.024))
    return join(d, tube(p, [[0.0, -0.15, 0.08], [-0.3, -0.32, 0.1], [-0.52, -0.3, 0.1]], [0.1, 0.05, 0.02]), k=0.04)


def eagle():
    gold = lambda v, n: np.tile(GOLD, (len(v), 1))
    fine, plain = shape(eagle_place, (-2.9, -1.75, -0.35), (2.9, 2.6, 0.6), 0.02, 32000, gold, key=(0, 24, 8), thin_to=(9000,))
    fly, turned = shape(flying_place, (-2.8, -1.1, -0.4), (2.4, 2.2, 0.5), 0.024, 4500, gold, key=(0, 24, 20), thin_to=(1500,))
    write("d88_eagle", [("fine", *fine), ("plain", *plain), ("flying", *fly), ("flying_far", *turned)])
    print("eagle", fine[0].min(0).round(2), fine[0].max(0).round(2), fly[0].min(0).round(2), fly[0].max(0).round(2))


# The frieze: the eagle's flight from Troy to Justinian ------------------------

_kept = {}


def person(name, faces=1700):
    """One of the sculpted figures, thinned once, and thinner still for far away."""
    if (name, faces) not in _kept:
        where = ROOT / "art/models" / (name if "/" in name else f"finale_figures/{name}.glb")
        scene = trimesh.load(where)
        m = scene.to_mesh() if hasattr(scene, "to_mesh") else scene
        if name.startswith("horse"): # Without the stand that it comes on.
            m = trimesh.Trimesh(m.vertices - [0, 0.021, 0], m.faces[m.triangles_center[:, 1] > 0.023], process=False)
        _kept[name, faces] = thinned(m, faces)
    return _kept[name, faces]


def thinned(m, faces, far=600):
    """Its points are joined first, or the edges between its parts would tear open."""
    m = trimesh.Trimesh(m.vertices, m.faces, process=False)
    m.merge_vertices(merge_norm=True, merge_tex=True)
    made = [mesh(*fewer(m.vertices, m.faces, want)) for want in (faces, far)]
    made[0].metadata["far"] = made[1]
    return made[0]


def elephant_place(p):
    """Walking, seen from its side: +X is the way it goes, and it is 1.2 m high at the shoulder."""
    x, y, z = p.T
    d = (np.sqrt(((x + 0.02) / 0.6) ** 2 + ((y - 0.8) / 0.37) ** 2 + (z / 0.3) ** 2) - 1) * 0.32
    d = join(d, sphere(p, (0.4, 0.88, 0), 0.3), sphere(p, (-0.36, 0.78, 0), 0.29), k=0.12)
    d = join(d, sphere(p, (0.68, 1.02, 0), 0.2), sphere(p, (0.66, 1.12, 0.05), 0.14), k=0.08)
    d = join(d, tube(p, [[0.8, 0.98, 0], [0.93, 0.78, 0.01], [0.97, 0.5, 0.02], [0.98, 0.26, 0.03], [1.06, 0.14, 0.04], [1.14, 0.18, 0.04]], [0.13, 0.1, 0.075, 0.055, 0.045, 0.035]), k=0.06)
    for hip, knee, foot, side in (((0.42, 0.7), (0.5, 0.36), (0.56, 0.07), 0.15), ((0.34, 0.7), (0.3, 0.36), (0.2, 0.07), -0.14), ((-0.42, 0.7), (-0.36, 0.38), (-0.5, 0.07), 0.15), ((-0.36, 0.7), (-0.24, 0.38), (-0.2, 0.07), -0.14)):
        d = join(d, tube(p, [[*hip, side], [*knee, side], [*foot, side]], [0.17, 0.105, 0.1]), k=0.05)
        d = np.minimum(d, box(p, (foot[0] - 0.09, 0.0, side - 0.09), (foot[0] + 0.12, 0.09, side + 0.09), 0.04))
    ear = np.sqrt(((x - 0.5 + 0.25 * (y - 1.0)) / 0.2) ** 2 + ((y - 0.98) / 0.29) ** 2) - 1
    d = join(d, np.maximum(ear * 0.2, np.abs(z - 0.22 - 0.25 * np.clip(0.55 - x, 0, 0.3)) - 0.025), k=0.02)
    return join(d, tube(p, [[-0.6, 0.95, 0], [-0.7, 0.7, 0.03], [-0.68, 0.45, 0.04]], [0.035, 0.022, 0.03]), k=0.02)


def elephant():
    if "elephant" not in _kept:
        near, far = shape(elephant_place, (-0.85, -0.05, -0.45), (1.3, 1.45, 0.45), 0.03, 1900, lambda v, n: np.tile(SILVER, (len(v), 1)), thin_to=(600,))
        _kept["elephant"] = mesh(near[0], near[3])
        _kept["elephant"].metadata["far"] = mesh(far[0], far[3])
    return _kept["elephant"]


class Scene(Pile):
    """A stretch of the frieze: x along it, y up from its ground line, z out of the wall. `person` stands on the ground."""
    WIDE = 10.2

    def put(self, m, kind, x, y=0.0, scale=1.0, turn=0.0, z=0.0, flat=0.42, lean=0.0, flip=False, low=None):
        """`low` is where its back lies, for what belongs to another thing."""
        a, b = np.radians(turn), np.radians(lean)
        turned = np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]]) @ np.array([[np.cos(b), np.sin(b), 0], [-np.sin(b), np.cos(b), 0], [0, 0, 1]])
        made = []
        for one in (m, m.metadata.get("far")):
            if one is None:
                continue
            v, f = np.asarray(one.vertices, float) * scale @ turned, np.asarray(one.faces)
            if flip:
                v, f = v * [-1, 1, 1], f[:, ::-1]
            v = v * [1, 1, flat]
            v[:, 2] += z - (v[:, 2].min() if low is None else low * scale * flat) - 0.03
            made.append(mesh(v + [x, y, 0], f))
        if len(made) > 1:
            made[0].metadata["far"] = made[1]
        return self.add(made[0], kind)

    def people(self, *rows, scale=0.95, faces=1700):
        for name, x, turn, *more in rows:
            self.put(person(name, max(faces, 2600) if name in ("d88_emperor", "d88_justinian") and faces == 1700 else faces), SILVER, x, 0.1, scale, turn, **(more[0] if more else {}))
        return self

    def eagle(self, x, y, scale=0.62, lean=0.0, back=False):
        """It keeps below the cornice, which begins at 2.4."""
        part, scale = _eagle_part("flying"), scale * 0.78
        b = np.radians(lean)
        top = (np.asarray(part.vertices) @ [np.sin(b), np.cos(b), 0]).max() * scale
        return self.put(part, GOLD, x, min(y, 2.3 - top), scale, 0, 0.02, 0.6, lean, back)

    def ground(self, heights=None, kind=STONE, deep=0.3):
        x = np.linspace(-self.WIDE / 2, self.WIDE / 2, 81)
        h = np.full(81, 0.1) if heights is None else heights(x)
        rows = [np.stack([x, h * 0, np.full(81, deep)], 1), np.stack([x, h, np.full(81, deep)], 1), np.stack([x, h + 0.02, np.full(81, -0.05)], 1)]
        g1, g2 = grid(np.stack(rows[:2])), grid(np.stack(rows[1:]))
        for g in (g1, g2):
            if g.face_normals[:, 1:].sum() < 0:
                g = mesh(g.vertices, g.faces[:, ::-1])
            self.add(g, kind)
        return self

    def hills(self, height, seed, kind=STONE, deep=0.12, rough_=1.0, count=61):
        """A far ridge, cut like steps of rock, as painters of the time drew mountains."""
        dice = np.random.default_rng(seed)
        x = np.linspace(-self.WIDE / 2, self.WIDE / 2, count)
        h = height(x) + dice.uniform(-0.05, 0.05, count) * rough_
        rows = [np.stack([x, h * t + 0.02 * np.sin(x * 9 + t * 11) * rough_, 0.05 + deep * (1 - t) ** 0.6 + 0.02 * np.cos(x * 7 + t * 23) * min(rough_, 1.5)], 1) for t in np.linspace(0, 1, 7)]
        g = grid(np.stack(rows))
        if g.face_normals[:, 2].mean() < 0:
            g = mesh(g.vertices, g.faces[:, ::-1])
        g.unmerge_vertices()
        return self.add(mesh(g.vertices, g.faces), kind)

    def waves(self, low=0.05, rows=4, first=-5.1, last=5.1, kind=SILVER, step=0.13, z=0.05):
        """Lines of water with curled heads, one above another."""
        long_ = 0.74
        u = np.linspace(first, last, int((last - first) / long_ * 9) + 1)
        for i in range(rows):
            a = 2 * np.pi * (u / long_ + i * 0.37)
            x = np.clip(u - 0.085 * np.sin(a + 0.5), first, last)
            self.add(bar(np.stack([x, low + i * step + 0.05 + 0.045 * np.cos(a), np.full(len(x), z + 0.03 * (rows - i))], 1), 0.024 + 0.008 * np.cos(a), 4), kind)
        return self

    def tower(self, x, wide, high, kind=STONE, z=0.12, roof=None, y=0.1):
        self.add(block((x - wide / 2, y, -0.02), (x + wide / 2, y + high, z)), kind)
        n = max(2, int(round(wide / 0.14)))
        if roof:
            self.add(spin([(wide * 0.62, 0), (wide * 0.62, 0.03), (0.0, wide * 0.95)], 12, middle=(x, y + high, z * 0.3)), roof)
        else:
            for i in range(n):
                a = x - wide / 2 + wide * (i + 0.25) / n
                self.add(block((a, y + high, -0.02), (a + wide * 0.5 / n, y + high + 0.08, z)), kind)
        for i in range(max(1, int(wide / 0.3))):
            a = x - wide / 2 + wide * (i + 0.5) / max(1, int(wide / 0.3))
            self.add(block((a - 0.035, y + high * 0.62, z), (a + 0.035, y + high * 0.62 + 0.16, z + 0.012)), GOLD, 0.6)
        return self

    def temple(self, x, wide, high, y=0.1, z=0.16, columns=6, shut=False):
        for i, o in enumerate((0.16, 0.08)):
            self.add(block((x - wide / 2 - o, y + 0.05 * i, -0.02), (x + wide / 2 + o, y + 0.05 * (i + 1), z + 0.1 - 0.04 * i)), STONE)
        self.add(block((x - wide / 2, y + 0.1, -0.02), (x + wide / 2, y + high, 0.03)), LAPIS)
        for i in range(columns):
            a = x - wide / 2 + wide * (i + 0.5) / columns
            self.add(spin([(0.055, 0), (0.045, 0.05), (0.04, high * 0.5), (0.036, high - 0.2), (0.065, high - 0.1)], 9, middle=(a, y + 0.1, z * 0.6)), SILVER)
        self.add(block((x - wide / 2 - 0.05, y + high, -0.02), (x + wide / 2 + 0.05, y + high + 0.1, z + 0.03)), STONE)
        top = y + high + 0.1
        t = mesh([[x - wide / 2 - 0.1, top, z], [x + wide / 2 + 0.1, top, z], [x, top + wide * 0.2, z], [x - wide / 2 - 0.1, top, -0.05], [x + wide / 2 + 0.1, top, -0.05], [x, top + wide * 0.2, -0.05]],
                 [[0, 1, 2], [1, 4, 5], [1, 5, 2], [3, 0, 2], [3, 2, 5]])
        t.unmerge_vertices()
        self.add(mesh(t.vertices, t.faces), STONE).add(star([x, top + wide * 0.07, z + 0.01], 0.07, 8, 0.02), GOLD, 1.0)
        if shut:
            for side in (-1, 1):
                self.add(block((x + side * 0.12 - 0.1, y + 0.1, 0.02), (x + side * 0.12 + 0.1, y + high - 0.12, 0.07)), GOLD)
        return self

    def ship(self, x, y, scale=1.0, way=1, sail=GOLD):
        n = 21
        t = np.linspace(-1, 1, n)
        rail, keel = 0.34 + 0.42 * np.abs(t) ** 3.2, 0.12 * t ** 2 + 0.3 * np.abs(t) ** 6
        rows = [np.stack([t * (1.12 + 0.12 * k), keel + (rail - keel) * k, 0.02 + 0.17 * np.sqrt(np.clip(1 - t ** 2, 0, 1)) * np.sin(0.5 + k * 1.2)], 1) for k in np.linspace(0, 1, 6)]
        hull = grid(np.stack(rows))
        if hull.face_normals[:, 2].mean() < 0:
            hull = mesh(hull.vertices, hull.faces[:, ::-1])
        belly = grid(np.stack([np.stack([np.linspace(-0.62, 0.62, 13) * (0.8 + 0.2 * k) + 0.1, np.full(13, 0.62 + 0.92 * k), 0.05 + 0.2 * np.sin(np.linspace(0, np.pi, 13)) ** 0.7 * np.sin(np.pi * (0.15 + 0.7 * k))], 1) for k in np.linspace(0, 1, 9)]))
        if belly.face_normals[:, 2].mean() < 0:
            belly = mesh(belly.vertices, belly.faces[:, ::-1])
        things = [(hull, STONE), (belly, sail), (bar([[0.08, 0.3, 0.06], [0.08, 1.75, 0.06]], 0.025), SILVER), (bar([[-0.55, 1.56, 0.08], [0.75, 1.56, 0.08]], 0.02), SILVER)]
        things += [(bar([[a, 0.3, 0.18], [a - 0.16, -0.02, 0.24]], 0.014, 5), SILVER) for a in np.linspace(-0.7, 0.7, 9)]
        for m, kind in things:
            self.put(m, kind, x, y, scale, 0, 0.03, 1.0, 0, way < 0)
        return self

    def palm(self, x, high, y=0.1):
        path = np.stack([x + 0.07 * np.sin(np.linspace(0, 1.6, 8)), y + np.linspace(0, high, 8), np.full(8, 0.06)], 1)
        self.add(bar(path, np.linspace(0.05, 0.03, 8), 7), STONE)
        for i in range(9):
            a = np.pi * i / 8
            t = np.linspace(0, 1, 7)
            self.add(bar(path[-1] + np.stack([np.cos(a) * 0.42 * t, np.sin(a) * 0.3 * t - 0.26 * t ** 2, 0.03 + 0.04 * np.sin(t * 3)], 1), 0.032 * (1 - t) ** 0.6 + 0.004, 5), GOLD)
        return self

    def flames(self, x, y, wide, seed=0):
        dice = np.random.default_rng(seed)
        for _ in range(int(wide * 14)):
            a, h = x + dice.uniform(-0.5, 0.5) * wide, dice.uniform(0.2, 0.55)
            t = np.linspace(0, 1, 7)
            self.add(bar(np.stack([a + 0.05 * np.sin(t * 6 + a * 9), y + h * t, np.full(7, 0.05 + dice.uniform(0, 0.05))], 1), 0.05 * np.sin(np.pi * (0.25 + 0.75 * t)) + 0.003, 5), GOLD)
        return self

    def rays(self, x, y, first, last, count, long_=0.6, near=0.25):
        for i in range(count):
            a = np.radians(first + (last - first) * i / max(1, count - 1))
            w = np.array([np.sin(a), np.cos(a), 0])
            end = near + long_ * (1 if i % 2 else 0.6)
            end = min(end, (2.32 - y) / w[1] if w[1] > 0.01 else (0.14 - y) / w[1] if w[1] < -0.01 else end) # Between the ground and the cornice.
            if end > near + 0.05:
                self.add(bar([w * near + [x, y, 0.02], w * end + [x, y, 0.02]], [0.016, 0.004], 5), GOLD, 1.0)
        return self

    def spears(self, x0, x1, count, high=1.75, lean=0.06):
        for a in np.linspace(x0, x1, count):
            self.add(bar([[a, 0.1, 0.03], [a + lean * high, high, 0.03]], 0.013, 5), GOLD)
            self.add(ball([a + lean * high, high + 0.04, 0.03], [0.022, 0.07, 0.015], 1), SILVER)
        return self


def _eagle_part(name):
    if name not in _kept:
        _kept[name] = thinned(trimesh.load(ROOT / "art/models/finale_rock/d88_eagle.glb").geometry[name], 4500, 1400)
    return _kept[name]


def scenes():
    """The fifteen stretches, from beside Justinian round to him again. The eagle flies to the right, with the
    heaven, until Constantine turns it."""
    F, C, S, B, K, N, L, E, Q = "d88_fighter", "d88_captain", "d88_soldier", "d88_bearer", "kneeling", "b13_king", "d88_lawgiver", "d88_emperor", "d88_queen"
    made = []

    def new():
        made.append(Scene())
        return made[-1]

    # Troy burns, and its people leave.
    s = new().ground()
    for x, w, h in ((-4.6, 0.7, 1.25), (-3.9, 0.8, 0.85), (-3.2, 0.55, 1.5), (-2.55, 0.8, 0.85), (-1.95, 0.45, 1.2)):
        s.tower(x, w, h)
    s.flames(-3.95, 0.9, 1.0, 1).flames(-2.6, 0.9, 1.0, 2).people((B, 0.2, 70), ("d88_lady", -0.9, 60), ("standing_hooded", 1.25, 80), (C, 2.5, -10), ("d88_lady", 3.6, 95)).eagle(3.4, 1.5, 0.6, 10)
    # Over the sea with Aeneas.
    new().waves(0.03, 5).ship(-2.6, 0.32, 0.95).ship(0.9, 0.4, 0.85, sail=SILVER).ship(3.4, 0.34, 0.7).eagle(-0.6, 1.55, 0.58)
    # Pallas dies to give it sovereignty.
    new().ground().hills(lambda x: 0.6 + 0.35 * np.sin(x * 0.9), 3).spears(-4.4, -2.2, 6).people((S, -3.9, 40), (S, -3.1, 50), (K, -1.9, 85), ("d88_fallen", -0.5, 90), (K, 0.9, -80), (L, 1.9, -50), (F, 3.4, 80)).eagle(0.4, 1.6, 0.68, 4)
    # Three hundred years in Alba.
    s = new().hills(lambda x: 1.0 * np.exp(-((x + 0.4) / 2.2) ** 2) + 0.15, 5, deep=0.3).ground()
    for x, w, h, y in ((-1.7, 0.5, 0.5, 0.72), (-1.1, 0.45, 0.75, 0.85), (-0.5, 0.6, 0.5, 0.95), (0.2, 0.45, 0.9, 0.95), (0.8, 0.5, 0.5, 0.8)):
        s.tower(x, w, h, STONE, 0.14, GOLD if h > 0.6 else None, y)
    s.people((N, -3.6, 30), (L, -4.6, 40), (S, -2.7, 20), (C, 2.4, 20), ("b10_poet_b", 3.4, -30), ("d88_lady", 4.3, -40)).eagle(3.0, 1.75, 0.5, 8)
    # The three fight the three.
    new().ground().hills(lambda x: 0.35 + 0.1 * np.sin(x * 2), 7).people((F, -4.1, 70), (F, -2.8, 80), (F, -1.4, 85), (F, 1.4, -85), (F, 2.8, -80), (F, 4.1, -70)).eagle(0.1, 1.45, 0.72, 12)
    # Seven kings, and Lucretia's sorrow.
    s = new().ground()
    for i in range(7):
        x = -4.55 + i * 0.98
        a = np.linspace(-np.pi / 2, np.pi / 2, 15)
        s.add(bar(np.stack([x + np.sin(a) * 0.42, 1.55 + np.cos(a) * 0.42, np.full(15, 0.06)], 1), 0.028, 6), GOLD)
        s.add(bar([[x + 0.49, 0.1, 0.06], [x + 0.49, 1.55, 0.06]], 0.032, 7), STONE)
        s.people((E if i % 2 else N, x, 0), scale=0.76 if i % 2 else 0.86, faces=2100 if i % 2 else 1300)
    s.people(("d88_fallen", 3.3, 90), (K, 4.4, -80)).eagle(3.5, 1.5, 0.55, -8)
    # Hannibal's elephants pass the Alps.
    s = new().hills(lambda x: 1.35 * np.abs(((x * 0.42 + 0.3) % 1) - 0.5) * 2 + 0.35, 11, deep=0.2, rough_=2).ground(lambda x: 0.12 + 0.12 * np.sin(x * 0.8))
    q, t = np.radians(np.linspace(-22, 80, 9)), np.linspace(-0.36, 0.2, 7)
    hang = lambda t, q: np.stack(np.broadcast_arrays(t, 0.81 + np.sin(q) * 0.41, np.cos(q) * 0.35), -1)
    cloth = grid(hang(t[None], q[:, None]))
    if cloth.face_normals[:, 2].mean() < 0:
        cloth = mesh(cloth.vertices, cloth.faces[:, ::-1])
    hem = trimesh.util.concatenate([bar(hang(t, q[0]), 0.018, 5), bar(hang(t[0], q), 0.014, 5), bar(hang(t[-1], q), 0.014, 5)])
    tusk = bar([[0.78, 0.9, 0.15], [0.94, 0.74, 0.2], [1.12, 0.74, 0.21], [1.24, 0.84, 0.2]], [0.034, 0.03, 0.02, 0.004], 6)
    for x, k in ((-3.9, 1.0), (-1.75, 1.1), (0.55, 0.92)):
        low = np.asarray(elephant().vertices)[:, 2].min()
        for part, kind in ((elephant(), SILVER), (cloth, LAPIS), (hem, GOLD), (tusk, GOLD)):
            s.put(part, kind, x, 0.14, k, 0, 0.12, 0.6, low=low)
        s.put(person(S, 900), SILVER, x - 0.1 * k, 0.14 + 1.08 * k, 0.44 * k, 60, 0.18)
        s.add(block((x - 0.36 * k, 0.14 + 1.1 * k, 0.1), (x + 0.2 * k, 0.14 + 1.4 * k, 0.36)), STONE).add(block((x - 0.4 * k, 0.14 + 1.36 * k, 0.09), (x + 0.24 * k, 0.14 + 1.42 * k, 0.375)), GOLD)
    s.people((S, -2.75, 70), (S, -0.55, 70), (F, 2.7, -80), (S, 3.7, -60), (S, 4.4, -60)).eagle(3.0, 1.85, 0.62, -14)
    # Caesar at the Rubicon.
    s = new().ground().waves(0.05, 5, -0.6, 1.5).spears(-4.8, -2.6, 9).people((S, -4.5, 70), (S, -3.8, 75), (S, -3.1, 70))
    s.put(person("horse_statue_01/horse_statue_01.gltf", 2600), SILVER, -1.2, 0.1, 8.6, 180).people((C, 2.3, 200), (S, 3.3, 80), (S, 4.1, 80)).eagle(0.7, 1.5, 0.72, 8)
    # The Nile, and Cleopatra.
    s = new().ground().waves(0.05, 3, -5.1, -1.6)
    for x, w in ((-3.6, 1.5), (-2.3, 1.0)):
        y0, h = 0.35, w * 0.72
        t = mesh([[x - w / 2, y0, 0.03], [x + w * 0.15, y0, 0.16], [x + w / 2, y0, 0.02], [x, y0 + h, 0.02]], [[0, 1, 3], [1, 2, 3]])
        t.unmerge_vertices()
        s.add(mesh(t.vertices, t.faces), STONE)
    s.palm(-0.9, 1.35).palm(-0.35, 1.0).people((Q, 1.3, 20), ("d88_lady", 0.4, 60), (K, 2.5, -80)).ship(3.9, 0.12, 0.72, 1, SILVER).eagle(3.0, 1.62, 0.6, -4)
    a = np.linspace(0, 1, 24)
    s.add(bar(np.stack([1.55 + 0.1 * np.sin(a * 11), 0.75 + a * 0.45, 0.36 + 0.03 * np.cos(a * 11)], 1), 0.02 * (1 - a) + 0.008, 6), GOLD)
    # The world at peace, and the temple of Janus shut.
    s = new().ground().temple(0.0, 2.6, 1.25, columns=6, shut=True).people((E, -2.2, 40), (L, -3.1, 50), ("d88_lady", -4.1, 60), (N, 2.4, -20), ("b10_poet_b", 3.4, -50), ("d88_lady", 4.3, -50)).eagle(-2.4, 1.72, 0.5, 6)
    # In the hand of the third Caesar.
    s = new().hills(lambda x: 0.15 + 0.62 * np.exp(-((x) / 1.7) ** 2), 13, deep=0.3).ground()
    for x, h, w in ((-1.25, 0.95, 0.27), (0.0, 1.35, 0.4), (1.25, 0.95, 0.27)):
        y0 = 0.62 if x == 0 else 0.48
        kind = GOLD if x == 0 else STONE
        s.add(block((x - 0.04, y0, 0.03), (x + 0.04, y0 + h, 0.11)), kind).add(block((x - w, y0 + h * 0.7, 0.03), (x + w, y0 + h * 0.7 + 0.08, 0.11)), kind)
    s.rays(0.0, 1.6, 0, 360, 25, 0.5, 0.45).people((K, -2.4, 80), ("standing_hooded", -3.2, 70), (S, -4.3, 60), ("d88_lady", 2.4, -70), (K, 3.3, -80), (S, 4.4, -60)).eagle(-3.0, 1.8, 0.45)
    # Titus carries the lamp of Jerusalem away.
    s = new().ground().tower(-4.2, 1.1, 1.3).tower(-3.3, 0.6, 0.8)
    s.people((B, -1.9, 85), (B, -0.7, 85), (B, 0.5, 85), (S, 1.7, 85), (C, 2.8, 170))
    s.add(bar([[-2.3, 1.62, 0.2], [1.0, 1.62, 0.2]], 0.03), GOLD).add(bar([[-0.7, 1.62, 0.2], [-0.7, 2.18, 0.2]], 0.026), GOLD)
    for r in (0.13, 0.26, 0.39):
        q = np.linspace(-np.pi, 0, 16)
        s.add(bar(np.stack([-0.7 + np.cos(q) * r, 2.18 + np.sin(q) * r, np.full(16, 0.2)], 1), 0.022, 6), GOLD)
    q = np.linspace(0, np.pi, 21)
    s.add(bar(np.stack([4.3 + np.cos(q) * 0.5, 1.2 + np.sin(q) * 0.5, np.full(21, 0.08)], 1), 0.05, 7), STONE).tower(3.7, 0.22, 1.2).tower(4.9, 0.22, 1.2).eagle(2.0, 1.75, 0.55, 6)
    # Constantine turns it against the course of heaven.
    new().waves(0.03, 5).ship(2.9, 0.34, 0.9, -1).ship(-0.2, 0.4, 1.05, -1, SILVER).ship(-3.4, 0.32, 0.75, -1).eagle(1.35, 1.6, 0.66, 6, True)
    # Justinian's people: the church with its dome, the laws, and Belisarius with the arms.
    s = new().ground()
    s.add(spin([(0.95, 0), (0.93, 0.2), (0.82, 0.45), (0.6, 0.66), (0.3, 0.78), (0.0, 0.82)], 28, middle=(0, 1.25, -0.55)), GOLD).tower(0.0, 2.3, 1.12, STONE, 0.14).tower(-1.4, 0.4, 0.85, STONE, 0.2, GOLD).tower(1.4, 0.4, 0.85, STONE, 0.2, GOLD)
    s.people((L, -2.3, 40), ("d88_justinian", -3.5, 25), (L, -4.6, 50), (S, 2.4, -60), (K, 3.3, -80), (S, 4.3, -60)).eagle(3.4, 1.78, 0.5, 0)
    # It alights on his hand, among lights.
    s = new().ground().rays(2.6, 1.35, 0, 360, 41, 1.0, 0.7).eagle(2.4, 1.3, 0.9, 5).people((K, -0.6, 85), (K, -1.7, 85), ("d88_lady", -2.7, 80), (L, -3.6, 80), ("standing_robed", -4.5, 80), (K, 4.3, -80))
    dice = np.random.default_rng(5)
    for _ in range(26):
        x, y = dice.uniform(-4.9, 0.8), dice.uniform(1.7, 2.3)
        s.add(star([x, y, 0.02], dice.uniform(0.05, 0.1), 8, 0.03), GOLD, 1.0)
    return made


def bend(v, n, c, f, i):
    """Lays a stretch along the wall."""
    r = 26.75
    a = np.radians(11.25 + 22.5 * (i + 0.5)) + v[:, 0] / r
    far = r - v[:, 2]
    p = np.stack([np.sin(a) * far, v[:, 1] + 5.5, -np.cos(a) * far], 1)
    return p, np.stack([n[:, 0] * np.cos(a) - n[:, 2] * np.sin(a), n[:, 1], n[:, 0] * np.sin(a) + n[:, 2] * np.cos(a)], 1), c, f


def frieze():
    parts, count = [], 0
    for i, s in enumerate(scenes()):
        # A gilded post between one stretch and the next.
        for x in (-5.24,) + ((5.24,) if i == 14 else ()):
            s.add(block((x - 0.09, 0, -0.02), (x + 0.09, 2.4, 0.2)), GOLD).add(bar([[x, 0, 0.2], [x, 2.4, 0.2]], 0.06, 8), SILVER)
        for name, most in (("part", 0), ("far", 6000)):
            v, n, c, f = bend(*(s if name == "part" else s.thinner(most)).done(), i)
            parts.append((f"{name}_{i}", v, n, c, f))
            count += len(f)
    size = write("d88_frieze", parts)
    print("frieze", count, size // 1024, "KB")


# What grows and what lies there ------------------------------------------------

def blade(root, way, long_, wide, bend, twist=0.0, steps=13):
    t = np.linspace(0, 1, steps)
    out = np.array([np.cos(way), 0, np.sin(way)])
    side = np.array([-np.sin(way + twist), 0, np.cos(way + twist)])
    middle = np.array(root, float) + np.outer(t ** 2.2 * bend, out) + np.outer(long_ * (t - 0.12 * bend * t ** 3), [0, 1, 0])
    half = wide * np.sin(np.pi * np.clip(0.18 + 0.82 * t, 0, 1)) ** 0.7 + 0.0006
    rows = np.stack([middle - half[:, None] * side, middle + out * 0.012 * np.sin(np.pi * t)[:, None], middle + half[:, None] * side], 1)
    return double(grid(rows))


def flower(where, size, open_=1.0):
    """A water lily: three rings of petals round a gold heart."""
    made = []
    for ring_, (count, long_, rise) in enumerate(((8, 1.0, 0.35), (8, 0.85, 0.75), (6, 0.6, 1.15))):
        for i in range(count):
            a = 2 * np.pi * (i + 0.5 * (ring_ % 2)) / count
            t = np.linspace(0, 1, 8)
            up = rise / max(open_, 0.2)
            path = np.stack([np.cos(up) * t, np.sin(up) * t + 0.12 * t ** 2], 1) * long_ * size
            half = 0.21 * size * np.sin(np.pi * t ** 0.75) ** 0.8 + 0.002
            w, s = np.array([np.cos(a), 0, np.sin(a)]), np.array([-np.sin(a), 0, np.cos(a)])
            middle = path[:, :1] * w + path[:, 1:] * [0, 1, 0] + where
            made.append(double(grid(np.stack([middle - half[:, None] * s + [0, 0.03 * size, 0], middle, middle + half[:, None] * s + [0, 0.03 * size, 0]], 1))))
    return trimesh.util.concatenate(made)


def pad(where, r, turn):
    """A leaf that lies on the water, cut to its middle, with a rim that turns up."""
    a = np.linspace(0.22, 2 * np.pi - 0.22, 41) + turn
    rows = [np.stack([where[0] + np.cos(a) * r * q, np.full(41, where[1] + h) + 0.004 * np.cos(a * 9) * q, where[2] + np.sin(a) * r * q], 1) for q, h in ((0.02, 0.012), (0.5, 0.016), (0.92, 0.018), (1.0, 0.04), (1.0, 0.0))]
    return double(grid(np.stack(rows)))


def reeds():
    parts = []
    for name, seed in (("reeds_a", 1), ("reeds_b", 2)):
        dice, p = np.random.default_rng(seed), Pile()
        for i in range(17):
            root = [dice.normal(0, 0.2), -0.005, dice.normal(0, 0.13)] # They end on the water, as their copies do.
            p.add(blade(root, dice.uniform(0, 6.3), dice.uniform(0.7, 1.75), 0.018, dice.uniform(0.1, 0.55), dice.uniform(-0.5, 0.5)), SILVER if i % 3 else GOLD, 0.95)
        for i in range(4):
            x, z, h, b = dice.normal(0, 0.15), dice.normal(0, 0.1), dice.uniform(1.3, 1.9), dice.uniform(-0.12, 0.12)
            t = np.linspace(0, 1, 7)
            p.add(bar(np.stack([x + b * t ** 2, -0.005 + (h - 0.09) * t, np.full(7, z)], 1), 0.007, 5), SILVER, 0.95)
            q = np.linspace(0, np.pi, 11)
            p.add(bar(np.stack([np.full(11, x + b), h - 0.12 * np.cos(q), np.full(11, z)], 1), 0.024 * np.sin(q) ** 0.45 + 0.003, 9), GOLD, 1.0)
            p.add(bar([[x + b, h + 0.1, z], [x + b, h + 0.26, z]], [0.005, 0.001], 5), GOLD, 1.0)
        parts.append((name, *p.done()))
    for name, seed in (("lily_a", 3), ("lily_b", 4)):
        dice, p = np.random.default_rng(seed), Pile()
        spots = [(0.0, 0.0)]
        for i in range(8 if seed == 3 else 6):
            for _ in range(40):
                q = dice.uniform(-0.95, 0.95, 2)
                if all(np.hypot(*(q - s)) > 0.36 for s in spots):
                    spots.append(tuple(q))
                    break
        for i, (x, z) in enumerate(spots):
            p.add(pad([x, 0, z], dice.uniform(0.17, 0.27), dice.uniform(0, 6.3)), STONE if i % 3 else SILVER, 1.0)
        for i, size in enumerate((0.3, 0.2)):
            x, z = spots[i * 2]
            p.add(flower([x + 0.04, 0.03, z], size, 1.0 - 0.35 * i), LAPIS, 1.0)
            p.add(ball([x + 0.04, 0.05, z], [size * 0.28, size * 0.3, size * 0.28], 2), GOLD, 1.0)
        parts.append((name, *p.done()))
    write("d88_reeds", parts)
    print("reeds", [len(q[4]) for q in parts])


def people():
    """The statues as the pond shows them, with fewer triangles."""
    parts = []
    for name, faces in (("emperor", 3000), ("lawgiver", 3000), ("soldier", 3500), ("lady", 3000), ("justinian", 5000), ("romeo", 3500)):
        m = trimesh.load(ROOT / f"art/models/finale_figures/d88_{name}.glb", process=False).to_mesh()
        c = np.asarray(m.visual.vertex_attributes["color"]) / 255.0
        _, first, same = np.unique(np.round(np.asarray(m.vertices), 5), axis=0, return_index=True, return_inverse=True)
        n = np.zeros((len(first), 3))
        np.add.at(n, same.ravel(), np.asarray(m.vertex_normals))
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        joined = np.hstack([np.asarray(m.vertices)[first], n, c[first]])
        v, f = fewer(joined[:, :3], same.ravel()[np.asarray(m.faces)], faces)
        at_ = cKDTree(joined[:, :3]).query(v)[1]
        parts.append((name, v, n[at_], c[first][at_], f))
    write("d88_people", parts)
    print("people", [len(q[4]) for q in parts])


def stand(high, top, pile):
    """A slender foot for something small."""
    pile.add(spin([(0.24, 0.0), (0.24, 0.05), (0.2, 0.08), (0.12, 0.11), (0.06, 0.2), (0.045, high * 0.4)], 32), STONE)
    pile.add(spin([(0.045, high * 0.4), (0.075, high * 0.4 + 0.02), (0.085, high * 0.4 + 0.05), (0.075, high * 0.4 + 0.08), (0.045, high * 0.4 + 0.1)], 28), GOLD)
    pile.add(spin([(0.045, high * 0.4 + 0.1), (0.035, high * 0.7), (0.05, high * 0.88), (top, high - 0.02)], 32), STONE)
    pile.add(spin([(top, high - 0.02), (top + 0.012, high - 0.01), (top, high), (0.0, high)], 32), GOLD)


def things():
    parts = []
    p = Pile() # The bowl, and what it stands on.
    stand(0.86, 0.13, p)
    parts.append(("bowl_foot", *p.done()))
    p = Pile()
    outside = [(0.0, 0.0), (0.09, 0.0), (0.1, 0.015), (0.075, 0.03), (0.13, 0.05), (0.21, 0.1), (0.265, 0.17), (0.285, 0.235)]
    p.add(spin(outside, 64), SILVER).add(spin([(0.285, 0.235), (0.292, 0.242), (0.283, 0.249), (0.272, 0.242)], 64), GOLD, 1.0)
    p.add(spin([(0.272, 0.242), (0.25, 0.17), (0.2, 0.11), (0.12, 0.07), (0.0, 0.055)], 64), SILVER, 0.85)
    for i in range(24):
        a = 2 * np.pi * i / 24
        p.add(ball([np.cos(a) * 0.243, 0.14, np.sin(a) * 0.243], 0.011, 1), GOLD, 1.0)
    parts.append(("bowl", *p.done()))
    # The armillary of Mercury: a foot, a horizon, and rings that turn inside one another.
    p = Pile()
    stand(0.78, 0.1, p)
    a = np.linspace(-np.pi * 0.95, -np.pi * 0.05, 30)
    p.add(bar(np.stack([np.cos(a) * 0.52, 1.36 + np.sin(a) * 0.52, np.zeros(30)], 1), 0.016, 8), GOLD)
    for q in (0, -1):
        p.add(ball([np.cos(a[q]) * 0.52, 1.36 + np.sin(a[q]) * 0.52, 0], 0.027, 2), GOLD, 1.0)
    b = np.linspace(0, 2 * np.pi, 80, endpoint=False)
    level_ = lambda r, y: np.stack([np.cos(b) * r, np.full(80, y), np.sin(b) * r], 1)
    p.add(bar(level_(0.52, 1.36), 0.012, 8, True), SILVER).add(bar(level_(0.56, 1.36), 0.008, 6, True), GOLD)
    for i in range(36):
        w = np.array([np.cos(i * np.pi / 18), 0, np.sin(i * np.pi / 18)])
        p.add(bar([w * 0.52 + [0, 1.36, 0], w * 0.56 + [0, 1.36, 0]], 0.004, 4), GOLD, 1.0)
    parts.append(("armillary_foot", *p.done()))
    up = lambda r, n=80: np.stack([np.cos(b) * r, np.sin(b) * r, np.zeros(80)], 1)
    p = Pile().add(bar(up(0.47), 0.012, 8, True), GOLD).add(bar(np.stack([np.zeros(80), np.cos(b) * 0.47, np.sin(b) * 0.47], 1), 0.009, 8, True), SILVER)
    for lat in (-0.4, 0.0, 0.4):
        p.add(bar(level_(0.47 * np.cos(lat), 0.47 * np.sin(lat)), 0.007 if lat else 0.012, 6, True), SILVER if lat else GOLD)
    parts.append(("armillary_outer", *p.done()))
    p = Pile().add(bar(up(0.36), 0.01, 8, True), GOLD).add(bar([[0, -0.44, 0], [0, 0.44, 0]], 0.005, 6), SILVER)
    for i in range(12):
        w = np.array([np.sin(i * np.pi / 6), np.cos(i * np.pi / 6), 0]) * 0.36
        p.add(star(w, 0.028, 8, 0.02), SILVER, 1.0)
    p.add(bar(np.stack([0.27 + np.cos(b) * 0.09, np.sin(b) * 0.09, np.zeros(80)], 1), 0.005, 6, True), GOLD).add(ball([0.36, 0, 0], 0.03, 3), SILVER, 1.0)
    p.add(ball([0, 0, 0], 0.06, 3), GOLD, 1.0)
    parts.append(("armillary_inner", *p.done()))
    # The desk for the laws, one cover of the book, and its block of leaves.
    p = Pile()
    stand(0.95, 0.09, p)
    lean = lambda q: q @ np.array([[1, 0, 0], [0, np.cos(0.6), np.sin(0.6)], [0, -np.sin(0.6), np.cos(0.6)]]) + [0, 1.02, 0]
    for low, high, kind in (((-0.5, -0.03, -0.32), (0.5, 0.0, 0.32), STONE), ((-0.52, -0.035, 0.3), (0.52, 0.045, 0.335), GOLD), ((-0.52, -0.035, -0.335), (0.52, 0.005, -0.3), GOLD)):
        m = block(low, high, fine=2)
        p.add(mesh(lean(m.vertices), m.faces), kind)
    parts.append(("desk", *p.done()))
    p = Pile().add(block((0, 0, -0.27), (0.42, 0.014, 0.27), fine=2), LAPIS)
    for x0, z0, x1, z1 in ((0.03, -0.25, 0.4, -0.25), (0.03, 0.25, 0.4, 0.25), (0.03, -0.25, 0.03, 0.25), (0.4, -0.25, 0.4, 0.25)):
        p.add(bar([[x0, 0.014, z0], [x1, 0.014, z1]], 0.006, 6), GOLD, 1.0)
    for r in (0.13, 0.09, 0.045):
        p.add(bar(np.stack([0.215 + np.cos(b) * r, np.full(80, 0.014), np.sin(b) * r], 1), 0.004, 5, True), GOLD, 1.0)
    s = star([0, 0, 0], 0.04, 8, 0.012)
    p.add(mesh(s.vertices[:, [0, 2, 1]] * [1, 1, -1] + [0.215, 0.016, 0], s.faces), SILVER, 1.0)
    for x0 in (0.045, 0.385):
        for z0 in (-0.235, 0.235):
            p.add(ball([x0, 0.014, z0], [0.016, 0.01, 0.016], 2), SILVER, 1.0)
    parts.append(("cover", *p.done()))
    # A feather, lying along x.
    p = Pile()
    t = np.linspace(0, 1, 26)
    quill = np.stack([t * 0.42 - 0.21, 0.035 * np.sin(np.pi * t), 0.02 * np.sin(t * 2.4)], 1)
    p.add(bar(quill, 0.0028 * (1 - t) + 0.0008, 6), GOLD, 1.0)
    for side in (-1, 1):
        half = 0.036 * np.sin(np.pi * np.clip((t - 0.16) / 0.84, 0, 1) ** 0.7) ** 0.75 * (1 + 0.12 * np.cos(t * 60))
        edge = quill + np.stack([half * 0.5, -half * 0.25, side * half], 1)
        p.add(double(grid(np.stack([quill, (quill + edge) / 2 + [0, 0.003, 0], edge]))), SILVER, 1.0)
    parts.append(("feather", *p.done()))
    p = Pile()
    stand(1.02, 0.17, p)
    parts.append(("feather_foot", *p.done()))
    write("d88_things", parts)
    print("things", [(q[0], len(q[4])) for q in parts])


if __name__ == "__main__":
    asked = sys.argv[1:] or ["hall", "bay", "throne", "kneel", "island", "rings", "eagle", "frieze", "reeds", "people", "things"]
    for name in asked:
        globals()[name]()
