#!/usr/bin/env python3
"""Makes what stands and turns on B13: weights, purses, chests, the scale, the steps and Fortune's wheel.

  tools/finale/b13_things.py          art/models/finale_rock/b13_things.glb, one node for each thing
  tools/finale/b13_things.py --treads Only the paving over the stair. The rest stays as it is in the file
  tools/finale/b13_things.py --chests Only the chests and what is in them
  tools/finale/b13_things.py --coins  Also art/textures/finale_coins/, the ground of trodden coins

The points' red is how open they are, and their alpha is 0 where they are gold.
On a chest their green is 1 where it is wood and 0 where it is iron.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
import trimesh

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "figures")]
from figures import shade
from rock import ROOT, noise, write
from b13 import _bag, _slab

PARTS = []


def add(name, mesh, faces=None, size=1.0, gold=None, lit=1.0):
    """Keeps a thing. `size` is how large it is compared with a person's belongings, for its shade."""
    if faces and len(mesh.faces) > faces:
        mesh = mesh.simplify_quadric_decimation(face_count=faces)
    small = trimesh.Trimesh(mesh.vertices / size, mesh.faces, process=False)
    tone = shade(small, [small])[:, 0]
    color = np.ones((len(mesh.vertices), 4))
    color[:, 0] = tone
    color[:, 1:3] = lit # For those that use the land's own material.
    if gold is not None:
        color[:, 3] = 1 - np.clip(gold(mesh.vertices, mesh.vertex_normals), 0, 1)
    PARTS.append((name, np.asarray(mesh.vertices), np.asarray(mesh.vertex_normals), color, np.asarray(mesh.faces)))


def boulder(seed, detail=5, flats=9):
    """A lump about 1 m in radius: rock broken flat on many sides and rolled round again."""
    ball = trimesh.creation.icosphere(detail, 1.0)
    p = ball.vertices.copy()
    ways = np.random.default_rng(seed).normal(size=(flats * 2, 3))
    ways /= np.linalg.norm(ways, axis=1, keepdims=True)
    r = np.ones(len(p)) * 1.04
    for i, way in enumerate(ways):
        r = np.minimum(r, (0.84 + 0.10 * (i % 3) / 2) / np.maximum(p @ way, 0.35))
    r = r * (1 + 0.05 * noise(p, 0.7, seed, 3) + 0.035 * (0.5 - np.abs(noise(p, 0.45, seed + 5, 3))))
    ball.vertices = p * r[:, None]
    return ball


def broken(seed, side):
    """Half of the pushed weight: a shell with gold inside."""
    from skimage.measure import marching_cubes
    n, reach = 72, 1.25
    grid = np.linspace(-reach, reach, n)
    p = np.stack(np.meshgrid(grid, grid, grid, indexing="ij"), -1).reshape(-1, 3)
    whole = boulder(seed, 5)
    tree = trimesh.proximity.ProximityQuery(whole)
    way = p / np.maximum(np.linalg.norm(p, axis=1, keepdims=True), 1e-6)
    from scipy.spatial import cKDTree
    unit = whole.vertices / np.linalg.norm(whole.vertices, axis=1, keepdims=True)
    outer = np.linalg.norm(whole.vertices, axis=1)[cKDTree(unit).query(way)[1]]
    far = np.linalg.norm(p, axis=1)
    d = far - outer
    d = np.maximum(d, 0.70 + 0.08 * noise(p, 0.35, 8, 2) - far)
    d = np.maximum(d, -side * p[:, 0] + 0.10 * noise(p, 0.5, 9, 3) + 0.05)
    points, faces, _, _ = marching_cubes(d.reshape(n, n, n), 0.0)
    mesh = trimesh.Trimesh(points * (grid[1] - grid[0]) - reach, faces[:, ::-1], process=False)
    if mesh.volume < 0:
        mesh.invert()
    return mesh


def lathe(outline, steps=48, axis="y", start=0.0, end=2 * np.pi):
    """Spins [out, up] round an axis."""
    outline = np.array(outline, float)
    k = len(outline)
    turns = np.linspace(start, end, steps, endpoint=False)
    p = np.stack([np.outer(np.sin(turns), outline[:, 0]), np.tile(outline[:, 1], (steps, 1)), np.outer(np.cos(turns), outline[:, 0])], -1).reshape(-1, 3)
    faces = []
    for i in range(steps):
        j = (i + 1) % steps
        for a in range(k - 1):
            faces += [[i * k + a, j * k + a, j * k + a + 1], [i * k + a, j * k + a + 1, i * k + a + 1]]
    if axis == "z":
        p = p[:, [0, 2, 1]] * [1, -1, 1]
    elif axis == "x":
        p = p[:, [1, 0, 2]] * [1, -1, 1]
    return trimesh.Trimesh(p, faces, process=False)


def creased(mesh):
    """Hard edges where the surface bends sharply."""
    return trimesh.graph.smooth_shade(mesh, angle=np.radians(35))


def ring(outline, steps):
    """Like lathe, about the z axis, of a closed outline [out, along z]."""
    return creased(lathe(outline + [outline[0]], steps, "z"))


def wheel():
    parts = [ring([(9.3, -0.4), (9.5, -0.55), (10.05, -0.55), (10.2, -0.75), (10.75, -0.75), (10.95, -0.55), (10.95, 0.55), (10.75, 0.75), (10.2, 0.75), (10.05, 0.55), (9.5, 0.55), (9.3, 0.4)], 144),
             ring([(4.7, -0.3), (4.9, -0.45), (5.4, -0.45), (5.6, -0.3), (5.6, 0.3), (5.4, 0.45), (4.9, 0.45), (4.7, 0.3)], 96),
             creased(lathe([(0, -1.0), (0.35, -0.98), (0.42, -0.8), (0.8, -0.72), (0.95, -0.55), (1.35, -0.5), (1.5, -0.35), (1.5, 0.35), (1.35, 0.5), (0.95, 0.55), (0.8, 0.72), (0.42, 0.8), (0.35, 0.98), (0, 1.0)], 48, "z"))]
    turned = [(out * 1.65, up) for out, up in [(0.24, 1.3), (0.24, 1.7), (0.34, 1.8), (0.34, 1.95), (0.18, 2.1), (0.14, 2.6), (0.2, 3.4), (0.26, 3.9), (0.16, 4.4), (0.3, 4.6), (0.3, 4.95), (0.34, 5.0), (0.34, 5.5), (0.3, 5.55), (0.3, 5.9), (0.16, 6.05), (0.13, 6.6), (0.18, 7.5), (0.27, 8.3),
              (0.17, 8.9), (0.33, 9.05), (0.33, 9.25), (0.22, 9.35), (0.22, 9.9)]]
    for i in range(8):
        a = i * np.pi / 4
        spoke = creased(lathe(turned, 14))
        spoke.apply_transform(trimesh.transformations.rotation_matrix(-a, (0, 0, 1)))
        parts.append(spoke)
    for i in range(48): # Bosses round the rim, like nails.
        a = (i + 0.5) * np.pi / 24
        for side in (-1, 1):
            knob = trimesh.creation.icosphere(1, 0.17 if i % 6 else 0.26)
            knob.vertices = knob.vertices * [1, 1, 0.7] + [np.sin(a) * 9.78, np.cos(a) * 9.78, side * 0.56]
            parts.append(knob)
    for i in range(16):
        a = (i + 0.5) * np.pi / 8
        leaf = trimesh.creation.icosphere(2, 0.3)
        leaf.vertices = leaf.vertices * [0.75, 1.5, 0.4]
        leaf.apply_transform(trimesh.transformations.rotation_matrix(-a, (0, 0, 1)))
        leaf.vertices += [np.sin(a) * 5.85, np.cos(a) * 5.85, 0]
        parts.append(leaf)
    return trimesh.util.concatenate(parts)


def tube(path, radius, sides=8):
    path = np.array(path, float)
    points, faces = [], []
    for i, at in enumerate(path):
        way = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
        way /= np.linalg.norm(way)
        side = np.cross(way, [0, 0, 1] if abs(way[2]) < 0.9 else [1, 0, 0])
        side /= np.linalg.norm(side)
        up = np.cross(side, way)
        for k in range(sides):
            a = 2 * np.pi * k / sides
            points.append(at + (side * np.cos(a) + up * np.sin(a)) * radius)
    for i in range(len(path) - 1):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            faces += [[a, b, b + sides], [a, b + sides, a + sides]]
    return trimesh.Trimesh(points, faces, process=False)


def chain(top, bottom, link=0.09):
    top, bottom = np.array(top, float), np.array(bottom, float)
    way = bottom - top
    far = np.linalg.norm(way)
    count = max(2, int(far / (link * 0.72)))
    parts = []
    for i in range(count):
        t = np.linspace(0, 2 * np.pi, 9)
        flat = np.column_stack([np.sin(t) * link * 0.32, np.cos(t) * link * 0.5, np.zeros(9)])
        if i % 2:
            flat = flat[:, [2, 1, 0]]
        piece = tube(flat, link * 0.1, 5)
        piece.apply_transform(trimesh.geometry.align_vectors([0, 1, 0], way / far))
        piece.vertices += top + way * (i + 0.5) / count
        parts.append(piece)
    return trimesh.util.concatenate(parts)


class Joinery:
    """Boards, iron and nails, each with its own way of the grain. Kept beside the points are where they lie in the
    picture of planks (art/textures/moby_timber) and whether they are wood (1) or iron (0)."""

    # The planks in that picture, from top to bottom, without the joints between them.
    ROWS = [(0.065, 0.155), (0.172, 0.262), (0.28, 0.37), (0.39, 0.485), (0.505, 0.605), (0.622, 0.715), (0.735, 0.82), (0.84, 0.935)]

    def __init__(self, longest=0.2):
        self.longest = longest
        self.made = []
        self.dice = np.random.default_rng(3)

    def add(self, v, n, uv, wood, f, longest=None):
        from rock import split_long
        # The normals and the rest are made so small that they don't count as length.
        row, f = split_long(np.column_stack([v, n * 1e-4, uv * 1e-4]).astype(np.float32), np.asarray(f, np.int32), longest or self.longest) if longest or self.longest else (np.column_stack([v, n * 1e-4, uv * 1e-4]), np.asarray(f))
        v, n, uv = row[:, :3].astype(float), row[:, 3:6].astype(float) * 1e4, row[:, 6:].astype(float) * 1e4
        self.made.append([v, n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9), uv, np.full(len(v), float(wood)), f])

    def board(self, low, high, grain=0, wood=True, soft=0.005, longest=None):
        """A block with its edges taken off. `grain` is the axis that the wood runs along."""
        low, high = np.array(low, float), np.array(high, float)
        middle, half = (low + high) / 2, (high - low) / 2
        soft = min(soft, half.min() * 0.6)
        v, n, ids = [], [], {}
        for corner in np.ndindex(2, 2, 2):
            way = np.array(corner) * 2 - 1
            for axis in range(3):
                ids[(*corner, axis)] = len(v)
                v.append(middle + way * (half - soft * (np.arange(3) != axis)))
                n.append(way * (np.arange(3) == axis))
        v, n = np.array(v), np.array(n, float)
        f = []
        for axis in range(3):
            b, c = (axis + 1) % 3, (axis + 2) % 3

            def at(which, **turned):
                corner = [0, 0, 0]
                corner[axis], corner[b], corner[c] = turned["a"], turned["b"], turned["c"]
                return ids[(*corner, which)]
            for a in (0, 1):
                f += self._square([at(axis, a=a, b=i, c=j) for i, j in ((0, 0), (1, 0), (1, 1), (0, 1))])
            for i in (0, 1): # The edges that run along this axis.
                for j in (0, 1):
                    f += self._square([at(b, a=0, b=i, c=j), at(b, a=1, b=i, c=j), at(c, a=1, b=i, c=j), at(c, a=0, b=i, c=j)])
        f += [[ids[(*corner, k)] for k in range(3)] for corner in np.ndindex(2, 2, 2)]
        f = np.array(f)
        q = v[f]
        wrong = (np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]) * (q.mean(1) - middle)).sum(1) < 0
        f[wrong] = f[wrong][:, ::-1]
        top, bottom = self.ROWS[self.dice.integers(len(self.ROWS))]
        start = self.dice.uniform()
        across = [k for k in range(3) if k != grain]
        wide = across[int(half[across[1]] > half[across[0]])]
        # On the narrow sides the grain goes on round the edge.
        other = across[0] if wide == across[1] else across[1]
        t = (v[:, wide] - low[wide] + np.where(np.abs(n[:, wide]) > 0.5, v[:, other] - middle[other], 0)) / (high[wide] - low[wide])
        self.add(v, n, np.column_stack([start + v[:, grain] / 1.5, top + (bottom - top) * np.clip(t, 0, 1)]), wood, f, longest)

    def _square(self, q):
        return [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]

    def nail(self, at, way, r=0.011):
        way = np.array(way, float)
        side = np.cross(way, (1, 0, 0) if abs(way[0]) < 0.8 else (0, 1, 0))
        up = np.cross(way, side)
        a = np.arange(6) * np.pi / 3
        ring_ = np.outer(np.cos(a), side) + np.outer(np.sin(a), up)
        v = np.concatenate([ring_ * r, ring_ * r * 0.7 + way * r * 0.45, [way * r * 0.62]]) + at
        n = np.concatenate([ring_ + way * 0.3, ring_ * 0.6 + way, [way]])
        f = []
        for i in range(6):
            j = (i + 1) % 6
            f += [[i, j, 6 + j], [i, 6 + j, 6 + i], [6 + i, 6 + j, 12]]
        self.add(v, n / np.linalg.norm(n, axis=1, keepdims=True), np.zeros((13, 2)), False, f)

    def bar(self, path, radius, sides=6):
        mesh = tube(path, radius, sides)
        if mesh.volume < 0:
            mesh.invert()
        self.add(np.array(mesh.vertices), np.array(mesh.vertex_normals), np.zeros((len(mesh.vertices), 2)), False, np.array(mesh.faces))

    def moved(self, move, since=0, turned=False):
        """Puts what was made since then elsewhere. `move` takes points and normals and gives both, and `turned` says that it mirrors."""
        for part in self.made[since:]:
            part[0], part[1] = move(part[0], part[1])
            if turned:
                part[4] = part[4][:, ::-1]

    def whole(self):
        at = np.cumsum([0] + [len(p[0]) for p in self.made])
        v, n, uv, wood = (np.concatenate([p[k] for p in self.made]) for k in range(4))
        return v, n, uv, wood, np.concatenate([p[4] + a for p, a in zip(self.made, at)])


WIDE, DEEP, TALL, THICK = 0.55, 0.32, 0.5, 0.036 # Half of a chest's width and depth, the height of its box, its boards.
ROUND = (DEEP + 0.004, 0.245) # Of the lid: half its depth, and how high it is.
BANDS = (-0.29, 0.29)


def chest_box(made):
    """Of oak boards and iron, open at the top."""
    rows = np.linspace(0, TALL, 4) # Three boards high.
    for low, high in zip(rows[:-1], rows[1:]):
        for side in (-1, 1):
            z = np.sort([side * DEEP, side * (DEEP - THICK)])
            made.board((-WIDE, low, z[0]), (WIDE, high, z[1]), 0)
            x = np.sort([side * WIDE, side * (WIDE - THICK)])
            made.board((x[0], low, -DEEP + THICK), (x[1], high, DEEP - THICK), 2)
    for low, high in zip(*(lambda k: (k[:-1], k[1:]))(np.linspace(-DEEP + THICK, DEEP - THICK, 4))):
        made.board((-WIDE + THICK, 0.03, low), (WIDE - THICK, 0.065, high), 0) # The bottom.
    out = 0.009
    for side in (-1, 1):
        face = np.sort([side * (DEEP - 0.003), side * (DEEP + out)])
        for x in BANDS:
            made.board((x - 0.036, 0.0, face[0]), (x + 0.036, TALL - 0.002, face[1]), 1, False, 0.003)
            for y in (0.05, 0.17, 0.29, 0.41):
                made.nail((x, y, side * (DEEP + out)), (0, 0, side))
        for end in (-1, 1): # Angle irons on the corners.
            x = np.sort([end * (WIDE + out), end * (WIDE - 0.06)])
            made.board((x[0], 0.0, face[0]), (x[1], TALL - 0.002, face[1]), 1, False, 0.003)
            x = np.sort([end * (WIDE - 0.003), end * (WIDE + out)])
            z = np.sort([side * (DEEP - 0.003), side * (DEEP - 0.06)])
            made.board((x[0], 0.0, z[0]), (x[1], TALL - 0.002, z[1]), 1, False, 0.003)
            for y in (0.05, 0.25, 0.45):
                made.nail((end * (WIDE - 0.026), y, side * (DEEP + out)), (0, 0, side))
                made.nail((end * (WIDE + out), y, side * (DEEP - 0.03)), (end, 0, 0))
    # The lock, with its keyhole, a drop handle on each end and the hinges.
    front = DEEP + 0.012
    made.board((-0.085, 0.3, DEEP - 0.003), (0.085, 0.47, front), 0, False, 0.004)
    for x, y in ((-0.066, 0.32), (0.066, 0.32), (-0.066, 0.45), (0.066, 0.45)):
        made.nail((x, y, front), (0, 0, 1), 0.008)
    for end in (-1, 1):
        x = end * WIDE
        for z in (-0.085, 0.085):
            made.board((min(x, x + end * 0.022), 0.31, z - 0.022), (max(x, x + end * 0.022), 0.36, z + 0.022), 1, False, 0.004)
        t = np.linspace(0, np.pi, 11)
        made.bar(np.column_stack([np.full(11, x + end * 0.02) + end * 0.014 * np.sin(t), 0.33 - 0.085 * np.sin(t) ** 0.7, -0.085 * np.cos(t)]), 0.0085)
    for x in BANDS:
        made.bar([(x - 0.045, TALL, -DEEP - 0.012), (x, TALL, -DEEP - 0.012), (x + 0.045, TALL, -DEEP - 0.012)], 0.013, 8)


def chest_lid(made):
    """A barrel of staves with a board at each end, hollow. The hinge is at its origin."""
    since = len(made.made)
    long = 1.0 # From the front over the top to the back, as the staves are laid out flat.
    staves = np.linspace(0, long, 8)
    for low, high in zip(staves[:-1], staves[1:]):
        made.board((-WIDE, -THICK * 0.8, low), (WIDE, 0.0, high), 0)
    for x, half in [(x, 0.036) for x in BANDS] + [(side * (WIDE - 0.026), 0.034) for side in (-1, 1)]:
        made.board((x - half, -0.003, 0.0), (x + half, 0.009, long), 2, False, 0.003, 0.16)
        for s in np.linspace(0.05, 0.95, 7):
            made.nail((x, 0.009, s), (0, 1, 0))

    def bend(p, n):
        a = np.pi * p[:, 2] / long
        z, y = np.cos(a) * ROUND[0], np.sin(a) * ROUND[1]
        out = np.column_stack([np.cos(a) * ROUND[1], np.sin(a) * ROUND[0]])
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        on = np.column_stack([-out[:, 1], out[:, 0]]) # Toward the back, as the flat z.
        moved = np.column_stack([p[:, 0], y + out[:, 1] * p[:, 1], z + out[:, 0] * p[:, 1]])
        return moved, np.column_stack([n[:, 0], out[:, 1] * n[:, 1] + on[:, 1] * n[:, 2], out[:, 0] * n[:, 1] + on[:, 0] * n[:, 2]])
    made.moved(bend, since, True)
    a = np.linspace(0, np.pi, 15)
    outline = np.column_stack([np.cos(a) * (ROUND[0] - 0.02), np.sin(a) * (ROUND[1] - 0.02)])
    for side in (-1, 1):
        for x, way in ((WIDE - 0.008, side), (WIDE - 0.008 - THICK, -side)):
            v = np.column_stack([np.full(16, x * side), np.append(outline[:, 1], 0.0), np.append(outline[:, 0], 0.0)])
            f = np.array([[15, i, i + 1] for i in range(14)])
            q = v[f]
            wrong = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])[:, 0] * way < 0
            f[wrong] = f[wrong][:, ::-1]
            row = Joinery.ROWS[2 if side > 0 else 5]
            made.add(v, np.tile((float(way), 0, 0), (16, 1)), np.column_stack([v[:, 2] / 1.5 + 0.4, row[0] + (row[1] - row[0]) * v[:, 1] / ROUND[1]]), True, f)
        edge = np.sort([side * (WIDE - 0.008), side * (WIDE - 0.008 - THICK)])
        v = np.array([(x, 0.0, z) for x in edge for z in (outline[0, 0], outline[-1, 0])])
        made.add(v, np.tile((0.0, -1.0, 0.0), (4, 1)), np.column_stack([v[:, 2] / 1.5, np.full(4, 0.2)]), True, [[0, 1, 2], [1, 3, 2]])
    # The hasp, which comes down over the lock.
    made.board((-0.032, -0.09, ROUND[0] + 0.012), (0.032, 0.05, ROUND[0] + 0.022), 1, False, 0.004)
    made.board((-0.032, 0.01, ROUND[0] - 0.02), (0.032, 0.05, ROUND[0] + 0.018), 1, False, 0.004)
    made.bar([(-0.012, -0.06, ROUND[0] + 0.02), (-0.012, -0.06, ROUND[0] + 0.036), (0.012, -0.06, ROUND[0] + 0.036), (0.012, -0.06, ROUND[0] + 0.02)], 0.005, 5)
    made.moved(lambda p, n: (p + [0, 0, DEEP], n), since)


def add_wood(name, made, hidden=None):
    """Keeps something of Joinery: the points' green is 1 where they are wood. `hidden` leaves out what nobody sees."""
    v, n, uv, wood, f = made.whole()
    mesh = trimesh.Trimesh(v, f, vertex_normals=n, process=False)
    tone = shade(mesh, [mesh])[:, 0]
    if hidden is not None:
        f = f[~hidden(v[f].mean(1), n[f].mean(1), tone[f].max(1))]
        used, back = np.unique(f, return_inverse=True)
        v, n, uv, wood, tone, f = v[used], n[used], uv[used], wood[used], tone[used], back.reshape(-1, 3)
    color = np.ones((len(v), 4))
    color[:, 0], color[:, 1] = tone, wood
    PARTS.append((name, v, n, color, f, uv))


def chests():
    """1.1 m wide. One to open, in two parts, and one that stays shut, without its inside."""
    made = Joinery()
    chest_box(made)
    add_wood("chest_base", made)
    made = Joinery(0.3)
    chest_lid(made)
    add_wood("chest_lid", made)
    made = Joinery(None)
    chest_lid(made)
    made.moved(lambda p, n: (p + [0, TALL, -DEEP], n))
    chest_box(made)
    inside = lambda p, n, tone: (np.abs(p[:, 0]) < WIDE - 0.02) & (np.abs(p[:, 2]) < DEEP - 0.02) & (p[:, 1] < TALL + 0.01) | (tone < 0.06) | (p[:, 1] < 0.01)
    add_wood("chest", made, inside)
    # What is in them: a heap up to the brim with loose coins on it, or a few on the boards.
    add("hoard", hoard(), lit=0.7, gold=lambda p, n: np.ones(len(p)))
    dice = np.random.default_rng(5)
    x, z = dice.uniform(-0.47, 0.47, 130), dice.uniform(-0.25, 0.25, 130)
    lay_coins("hoard_coins", x, hoard_height(x, z), z, dice, 0.35)
    x, z = np.concatenate([dice.normal(0.36, 0.09, 26), dice.uniform(-0.45, 0.45, 12)]), np.concatenate([dice.normal(-0.2, 0.07, 26), dice.uniform(-0.24, 0.24, 12)])
    keep = (np.abs(x) < 0.47) & (np.abs(z) < 0.25)
    x, z = x[keep], z[keep]
    # Those in the corner lie on one another.
    near = np.array([sum(np.hypot(x[i] - x[:i], z[i] - z[:i]) < 0.045) for i in range(len(x))])
    lay_coins("few_coins", x, 0.066 + near * 0.007, z, dice, 0.05 + 0.25 * (near > 0))


def lay_coins(name, x, y, z, dice, lean):
    """Coins of twelve sides, lying about as they fell."""
    a = np.arange(12) * np.pi / 6
    edge = np.column_stack([np.sin(a), np.zeros(12), np.cos(a)])
    r, thick = 0.029, 0.0032
    v = np.concatenate([edge * r + [0, thick, 0], edge * r * 0.86 + [0, thick * 1.35, 0], [[0, thick, 0]], edge * r - [0, thick, 0]])
    n = np.concatenate([edge * 0.7 + [0, 0.7, 0], edge * -0.35 + [0, 0.94, 0], [[0, 1, 0]], edge])
    f = []
    for i in range(12):
        j = (i + 1) % 12
        f += [[i, j, 12 + j], [i, 12 + j, 12 + i], [12 + i, 12 + j, 24], [25 + i, 25 + j, j], [25 + i, j, i]]
    points, normals, faces = [], [], []
    lean = np.broadcast_to(lean, len(x))
    for i in range(len(x)):
        turn = trimesh.transformations.euler_matrix(dice.normal() * lean[i], dice.uniform(0, 6.28), dice.normal() * lean[i])[:3, :3]
        size = dice.uniform(0.85, 1.1)
        faces.append(np.array(f) + len(v) * i)
        points.append(v @ turn.T * size + [x[i], y[i] + 0.003, z[i]])
        normals.append(n @ turn.T)
    points, normals = np.concatenate(points), np.concatenate(normals)
    color = np.ones((len(points), 4))
    color[:, 0] = np.tile(np.concatenate([np.full(12, 0.95), np.full(12, 0.75), [0.9], np.full(12, 0.35)]), len(x))
    PARTS.append((name, points, normals, color, np.concatenate(faces)))


def scale_parts():
    post = trimesh.util.concatenate([_slab((-0.62, 0, -0.62), (0.62, 0.2, 0.62), 0.04), _slab((-0.45, 0.18, -0.45), (0.45, 0.42, 0.45), 0.05),
                                     creased(lathe([(0.34, 0.4), (0.34, 0.5), (0.26, 0.58), (0.2, 0.7), (0.17, 1.2), (0.2, 1.7), (0.27, 1.95), (0.3, 2.05), (0.2, 2.15), (0.16, 2.3), (0.13, 3.0), (0.2, 3.3), (0.24, 3.4), (0.16, 3.5), (0.0, 3.62)], 20))])
    add("scale_post", post)
    beam = [tube([(x, 0.10 * np.cos(x * 1.05) - 0.02 + 0.05 * abs(x) ** 2 * 0.4, 0) for x in np.linspace(-1.75, 1.75, 23)], 0.075, 10)]
    for side in (-1, 1):
        t = np.linspace(0, 1.6 * np.pi, 12)
        beam.append(tube(np.column_stack([side * (1.75 + 0.13 * np.sin(t)), 0.19 + 0.13 * np.cos(t) - 0.13, np.zeros(12)]), 0.045, 7))
    hub = lathe([(0, -0.2), (0.17, -0.18), (0.2, 0), (0.17, 0.18), (0, 0.2)], 20, "z")
    needle = _slab((-0.03, 0.1, -0.03), (0.03, 0.75, 0.03), 0.02)
    add("scale_beam", trimesh.util.concatenate(beam + [creased(hub), needle]))
    pan = creased(lathe([(0, -0.16), (0.3, -0.13), (0.52, -0.05), (0.62, 0.05), (0.65, 0.06), (0.65, 0.09), (0.6, 0.09), (0.5, 0.0), (0.3, -0.08), (0, -0.11)], 36))
    pan.vertices += [0, -1.5, 0]
    chains = [chain((0, 0, 0), (np.sin(a) * 0.62, -1.42, np.cos(a) * 0.62), 0.12) for a in (0, 2.094, 4.189)]
    add("scale_pan", trimesh.util.concatenate([pan] + chains))


def coin():
    return creased(lathe([(0, -0.002), (0.0172, -0.003), (0.019, 0.0), (0.0172, 0.003), (0.015, 0.0016), (0, 0.0016)], 10))


def spill():
    """A fan of coins from the broken weight (at x = 3) to the edge of the stair (x = 1.8)."""
    n = 40
    u, v = np.meshgrid(np.linspace(1.72, 5.2, n), np.linspace(-2.6, 2.6, n), indexing="ij")
    high = 0.62 * np.exp(-((u - 2.9) ** 2 / 1.1 + v ** 2 / 1.5)) + 0.16 * np.exp(-((u - 1.9) ** 2 / 0.5 + v ** 2 / 2.4))
    p = np.column_stack([u.ravel(), np.zeros(n * n), v.ravel()])
    high = high.ravel() + 0.035 * noise(p, 0.4, 3, 3) - 0.045
    p[:, 1] = high
    ids = np.arange(n * n).reshape(n, n)
    a, b, c, d = ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]
    faces = np.concatenate([np.stack([a, c, b], -1).reshape(-1, 3), np.stack([a, d, c], -1).reshape(-1, 3)])
    mesh = trimesh.Trimesh(p, faces, process=False)
    if mesh.vertex_normals[:, 1].mean() < 0:
        mesh.invert()
    return mesh


def hoard_height(x, z):
    p = np.column_stack([x, np.zeros(len(x)), z])
    return 0.36 + 0.13 * np.cos(x * 2.8) * np.cos(z * 4.6) + 0.025 * noise(p, 0.12, 4, 2)


def hoard():
    """What a full chest holds."""
    n = 26
    u, v = np.meshgrid(np.linspace(-WIDE + 0.02, WIDE - 0.02, n), np.linspace(-DEEP + 0.02, DEEP - 0.02, n), indexing="ij")
    p = np.column_stack([u.ravel(), hoard_height(u.ravel(), v.ravel()), v.ravel()])
    ids = np.arange(n * n).reshape(n, n)
    a, b, c, d = ids[:-1, :-1].ravel(), ids[1:, :-1].ravel(), ids[1:, 1:].ravel(), ids[:-1, 1:].ravel()
    return trimesh.Trimesh(p, np.concatenate([np.stack([a, c, b], -1), np.stack([a, d, c], -1)]), process=False)


def step(seed):
    block = _slab((-1.79, -0.75, -0.179), (1.79, 0.0, 0.179), 0.03)
    p = block.vertices
    worn = 0.03 * np.exp(-(p[:, 0] / 0.7) ** 2) * (p[:, 1] > -0.05)
    p[:, 1] -= worn
    block.vertices = p + block.vertex_normals * (0.012 * noise(p + seed * 7, 0.3, seed, 3))[:, None]
    return block


def treads():
    """The paving over the stair, cut into a beam for each step. Closed, they are the ground itself: as level,
    with the same coins and light. Origins are in the middle of each, on the ground, and they are not turned."""
    from importlib.util import module_from_spec, spec_from_file_location
    spec = spec_from_file_location("b13_land", HERE / "land/b13.py")
    land = module_from_spec(spec)
    spec.loader.exec_module(land)
    count, wide, across, deep = 24, 1.96, 48, 0.75 # The ends are in the rock. `count` is STEPS in b13_weight.gd.
    pitch = (land.STAIR_TOP - land.STAIR_END) / count
    xs = np.linspace(-wide, wide, across + 1)
    made = []

    def joint(i): # They were broken off, not sawn. The first and the last reach under the rock.
        z = np.full(across + 1, land.STAIR_TOP - i * pitch + 0.14 * (i == 0) - 0.14 * (i == count))
        return z + 0.03 * noise(np.column_stack([xs, z * 0, z]), 0.45, 31 + i, 3)

    for i in range(count):
        z = np.linspace(joint(i), joint(i + 1), 5)
        x = np.tile(xs, (5, 1))
        p = np.column_stack([x.ravel(), np.zeros(x.size), z.ravel()])
        p[:, 1] = land.ground(p[:, 0], p[:, 2]) - 0.02 * np.clip((np.abs(p[:, 0]) - 1.7) / 0.1, 0, 1)
        up = np.tile((0.0, 1.0, 0.0), (len(p), 1))
        alpha = land.paint(p, up)
        ids = np.arange(len(p)).reshape(x.shape)
        a, b, c, d = ids[:-1, :-1].ravel(), ids[:-1, 1:].ravel(), ids[1:, 1:].ravel(), ids[1:, :-1].ravel()
        points, normals, paint, faces = [p], [up], [alpha], [np.stack([a, b, c], 1), np.stack([a, c, d], 1)]
        open_ = [np.full(len(p), 0.88)]
        for row, way in ((0, 1.0), (-1, -1.0)):
            top = p[ids[row]]
            side = np.concatenate([top, top - [0, 0.3, 0], top - [0, deep, 0]])
            n = across + 1
            k = np.arange(across)
            start = sum(map(len, points))
            for r in (0, n):
                quad = np.stack([k + r, k + r + 1, k + r + n + 1, k + r + n], 1) + start
                quad = quad if way > 0 else quad[:, ::-1]
                faces += [quad[:, [0, 2, 1]], quad[:, [0, 3, 2]]]
            points.append(side)
            normals.append(np.tile((0.0, 0.0, way), (len(side), 1)))
            paint.append(np.ones(len(side)))
            open_.append(np.repeat((0.85, 0.7, 0.45), n))
        points, normals, faces = np.concatenate(points) - [0, 0, land.STAIR_TOP - (i + 0.5) * pitch], np.concatenate(normals), np.concatenate(faces)
        # Turned the way their normals look.
        q = points[faces]
        wrong = (np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]) * normals[faces[:, 0]]).sum(1) < 0
        faces[wrong] = faces[wrong][:, ::-1]
        color = np.ones((len(points), 4))
        color[:, 0], color[:, 1], color[:, 3] = np.concatenate(open_), 0.67, np.concatenate(paint)
        made.append((f"tread_{i}", points, normals, color, faces))
    return made


def coins_texture():
    """Coins lying in layers, 0.8 m across, that repeats on all sides."""
    from PIL import Image
    n, meters = 1024, 0.8
    dice = np.random.default_rng(2)
    color = np.full((n, n, 3), (22.0, 17.0, 10.0))
    normal = np.zeros((n, n, 3))
    normal[..., 2] = 1
    count = 3000
    for k in range(count):
        layer = k / count
        r = dice.uniform(0.014, 0.021) / meters * n
        cx, cy = dice.uniform(0, n, 2)
        lean, way = dice.uniform(0, 0.5) * (1 - layer * 0.55), dice.uniform(0, 6.28)
        squash = np.cos(lean)
        reach = int(r + 3)
        yy, xx = np.mgrid[-reach:reach + 1, -reach:reach + 1]
        dx, dy = xx + (int(cx) - cx), yy + (int(cy) - cy)
        a = dx * np.cos(way) + dy * np.sin(way)
        b = -dx * np.sin(way) + dy * np.cos(way)
        far = np.hypot(a / squash, b) / r
        # A shadow under it, on the coins below.
        rows, columns = (int(cy) + yy) % n, (int(cx) + xx) % n
        dark = np.clip((1.22 - far) / 0.22, 0, 1) * 0.55
        color[rows, columns] *= (1 - dark)[..., None]
        on = far < 1
        # The stamp: a rim, a ring of letters, and a head or a cross.
        turn = np.arctan2(b, a / squash) + dice.uniform(0, 6)
        u, v = far * np.cos(turn), far * np.sin(turn)
        rim = np.clip(1 - np.abs(far - 0.93) / 0.06, 0, 1)
        letters = (np.abs(far - 0.76) < 0.07) * (np.sin(turn * 26) > dice.uniform(-0.5, 0.3)) * 0.6
        if k % 3 == 0:
            face = ((np.abs(u) < 0.1) | (np.abs(v) < 0.1)) & (far < 0.58)
        else:
            face = np.hypot((u - 0.05) / 0.3, (v - 0.08) / 0.38) < 1
            face = face | (np.hypot(u / 0.42, (v + 0.52) / 0.2) < 1)
        relief = np.clip(rim + letters + face * 0.7, 0, 1) * dice.uniform(0.4, 1.0)
        gy, gx = np.gradient(relief)
        slope = np.sin(lean)
        nx, ny = np.cos(way) * slope - gx * 1.3, np.sin(way) * slope - gy * 1.3
        edge = np.clip((far - 0.93) / 0.07, 0, 1) * 0.6
        nx, ny = nx + dx / r * edge, ny + dy / r * edge
        old = dice.uniform()
        base = np.array([196, 146, 62]) if old > 0.45 else np.array([128, 88, 42]) if old > 0.15 else np.array([82, 74, 54])
        base = base * dice.uniform(0.6, 1.12) * (0.42 + 0.58 * layer)
        tone = (0.66 + 0.5 * relief - 0.25 * np.clip((0.2 - relief) * 3, 0, 1) * dice.uniform(0, 1))[..., None]
        color[rows[on], columns[on]] = (base * tone)[on]
        stacked = np.dstack([nx, ny, np.ones_like(nx)])
        normal[rows[on], columns[on]] = stacked[on]
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    normal[..., 1] *= -1
    folder = ROOT / "art/textures/finale_coins"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.clip(color, 0, 255).astype(np.uint8)).save(folder / "color.jpg", quality=92)
    Image.fromarray(((normal * 0.5 + 0.5) * 255).astype(np.uint8)).save(folder / "normal.jpg", quality=94)


def kept(path, but):
    """The things in the file as they are, but for those whose names begin with one of these."""
    data = path.read_bytes()
    long = struct.unpack("<I", data[12:16])[0]
    head, start = json.loads(data[20:20 + long]), 28 + long

    def get(index):
        a = head["accessors"][index]
        kind, wide = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]], {"VEC2": 2, "VEC3": 3, "VEC4": 4, "SCALAR": 3}[a["type"]]
        return np.frombuffer(data, kind, a["count"] * (1 if a["type"] == "SCALAR" else wide), start + head["bufferViews"][a["bufferView"]]["byteOffset"]).reshape(-1, wide)

    for mesh in head["meshes"]:
        if not mesh["name"].startswith(but):
            part = mesh["primitives"][0]
            yield mesh["name"], get(part["attributes"]["POSITION"]), get(part["attributes"]["NORMAL"]), get(part["attributes"]["COLOR_0"]) / 65535, get(part["indices"]), *([get(part["attributes"]["TEXCOORD_0"])] if "TEXCOORD_0" in part["attributes"] else [])


if __name__ == "__main__":
    if "--treads" in sys.argv:
        everything = [*kept(ROOT / "art/models/finale_rock/b13_things.glb", "tread_"), *treads()]
        print(write("b13_things", everything) // 1024, "KB")
        sys.exit()
    if "--chests" in sys.argv:
        chests()
        print([(p[0], len(p[4])) for p in PARTS])
        everything = [*kept(ROOT / "art/models/finale_rock/b13_things.glb", ("chest", "hoard", "few_coins")), *PARTS]
        print(write("b13_things", everything) // 1024, "KB")
        sys.exit()
    if "--coins" in sys.argv:
        coins_texture()
    for i, name in enumerate("abc"):
        rock = boulder(20 + i, 4)
        rock.vertices += [0, 0.92, 0]
        add(f"boulder_{name}", rock, 2600, 2.0)
    purse = _bag(np.zeros(3), 1.0, 3)
    purse.vertices += [0, 0.62, 0]
    add("sack", purse, 2600, 2.0)
    add("weight", boulder(31, 5), 9000, 2.0)
    for side, name in ((1, "shell_a"), (-1, "shell_b")):
        add(name, broken(31, side), 5000, 2.0, lambda p, n: (np.linalg.norm(p, axis=1) < 0.80) * 1.0, lit=0.5)
    chests()
    scale_parts()
    add("coin", coin())
    add("coin_big", trimesh.Trimesh(coin().vertices * 1.6, coin().faces, process=False))
    for i in range(3):
        add(f"step_{'abc'[i]}", step(i), 900)
    PARTS += treads()
    add("spill", spill(), lit=0.4, gold=lambda p, n: np.ones(len(p)))
    add("wheel", wheel(), size=3.0)
    add("corbel", trimesh.util.concatenate([creased(lathe([(0, -2.2), (0.25, -2.1), (0.3, -1.8), (0.55, -1.5), (0.6, -1.2), (0.95, -0.8), (1.0, -0.5), (1.35, -0.25), (1.4, 0.0), (0, 0.0)], 16))]), size=3.0)
    add("hanger", trimesh.util.concatenate([creased(lathe([(0.62, 0.0), (0.7, 0.3), (0.5, 0.6), (0.34, 1.0), (0.3, 5.0), (0.44, 5.3), (0.44, 5.6), (0.3, 5.9), (0.34, 11.0), (0.44, 11.3), (0.44, 11.6), (0.3, 11.9), (0.3, 15.5)], 14))]), size=3.0)
    size = write("b13_things", PARTS)
    print([(p[0], len(p[4])) for p in PARTS], size // 1024, "KB")
