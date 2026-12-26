#!/usr/bin/env python3
"""Makes what stands and turns on B13: weights, purses, chests, the scale, the steps and Fortune's wheel.

  tools/finale/b13_things.py          art/models/finale_rock/b13_things.glb, one node for each thing
  tools/finale/b13_things.py --treads Only the paving over the stair. The rest stays as it is in the file
  tools/finale/b13_things.py --coins  Also art/textures/finale_coins/, the ground of trodden coins

The points' red is how open they are, and their alpha is 0 where they are gold.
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


def chest(parts=("base", "lid")):
    """1.1 m wide, with a round lid whose hinge is at the origin of the lid."""
    made = []
    if "base" in parts:
        walls = [_slab((-0.55, 0.0, -0.32), (0.55, 0.07, 0.32), 0.02), _slab((-0.55, 0.05, 0.25), (0.55, 0.5, 0.32), 0.02), _slab((-0.55, 0.05, -0.32), (0.55, 0.5, -0.25), 0.02),
                 _slab((-0.55, 0.05, -0.32), (-0.48, 0.5, 0.32), 0.02), _slab((0.48, 0.05, -0.32), (0.55, 0.5, 0.32), 0.02)]
        for x in (-0.36, 0.0, 0.36):
            walls.append(_slab((x - 0.045, -0.01, 0.3), (x + 0.045, 0.5, 0.345), 0.012))
        walls += [_slab((-0.57, 0.0, -0.34), (0.57, 0.06, 0.345), 0.015), _slab((-0.09, 0.32, 0.31), (0.09, 0.5, 0.37), 0.015)]
        made += walls
    if "lid" in parts:
        t = np.linspace(0, np.pi, 17)
        arc = np.column_stack([np.cos(t) * 0.33, np.sin(t) * 0.24])
        for low, high, more in ((-0.55, 0.55, 0.0), (-0.41, -0.31, 0.025), (-0.05, 0.05, 0.025), (0.31, 0.41, 0.025), (-0.575, -0.5, 0.02), (0.5, 0.575, 0.02)):
            outer, inner = arc * (1 + more * 3), arc * 0.82
            loop = np.concatenate([outer, inner[::-1]])
            k = len(loop)
            p = np.concatenate([np.column_stack([np.full(k, x), loop[:, 1], loop[:, 0]]) for x in (low, high)])
            faces = []
            for i in range(k):
                j = (i + 1) % k
                faces += [[i, j, k + j], [i, k + j, k + i]]
            for i in range(16):
                a, b, c, d = i, i + 1, k - 2 - i, k - 1 - i
                faces += [[a, c, b], [a, d, c], [k + a, k + b, k + c], [k + a, k + c, k + d]]
            made.append(creased(trimesh.Trimesh(p, faces, process=False)))
        for x in (-0.53, 0.53): # The ends of the barrel.
            n = 16
            p = np.concatenate([[[x, 0, 0]], np.column_stack([np.full(17, x), arc[:, 1] * 0.95, arc[:, 0] * 0.95])])
            faces = [[0, i + 1, i + 2] for i in range(n)] + [[0, i + 2, i + 1] for i in range(n)]
            made.append(trimesh.Trimesh(p, faces, process=False))
        made.append(_slab((-0.08, -0.1, 0.32), (0.08, 0.1, 0.39), 0.02))
        for m in made[-(9):]:
            m.vertices = m.vertices + [0, 0, 0.32]
        if "base" in parts:
            for m in made[-9:]:
                m.vertices = m.vertices + [0, 0.5, -0.32]
    return trimesh.util.concatenate(made)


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


def hoard():
    """What a full chest holds."""
    n = 26
    u, v = np.meshgrid(np.linspace(-0.5, 0.5, n), np.linspace(-0.27, 0.27, n), indexing="ij")
    p = np.column_stack([u.ravel(), np.zeros(n * n), v.ravel()])
    p[:, 1] = 0.40 + 0.16 * np.cos(u.ravel() * 2.8) * np.cos(v.ravel() * 4.6) + 0.02 * noise(p, 0.12, 4, 2)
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


def kept(path):
    """The things in the file as they are, but for the treads."""
    data = path.read_bytes()
    long = struct.unpack("<I", data[12:16])[0]
    head, start = json.loads(data[20:20 + long]), 28 + long

    def get(index):
        a = head["accessors"][index]
        kind, wide = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]], {"VEC3": 3, "VEC4": 4, "SCALAR": 3}[a["type"]]
        return np.frombuffer(data, kind, a["count"] * (1 if a["type"] == "SCALAR" else wide), start + head["bufferViews"][a["bufferView"]]["byteOffset"]).reshape(-1, wide)

    for mesh in head["meshes"]:
        if not mesh["name"].startswith("tread_"):
            part = mesh["primitives"][0]
            yield mesh["name"], get(part["attributes"]["POSITION"]), get(part["attributes"]["NORMAL"]), get(part["attributes"]["COLOR_0"]) / 65535, get(part["indices"])


if __name__ == "__main__":
    if "--treads" in sys.argv:
        everything = [*kept(ROOT / "art/models/finale_rock/b13_things.glb"), *treads()]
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
    add("chest", chest(), 2400)
    add("chest_base", chest(("base",)), 3600)
    add("chest_lid", chest(("lid",)))
    scale_parts()
    add("coin", coin())
    add("coin_big", trimesh.Trimesh(coin().vertices * 1.6, coin().faces, process=False))
    for i in range(3):
        add(f"step_{'abc'[i]}", step(i), 900)
    PARTS += treads()
    add("spill", spill(), lit=0.4, gold=lambda p, n: np.ones(len(p)))
    add("hoard", hoard(), lit=0.7, gold=lambda p, n: np.ones(len(p)))
    add("wheel", wheel(), size=3.0)
    add("corbel", trimesh.util.concatenate([creased(lathe([(0, -2.2), (0.25, -2.1), (0.3, -1.8), (0.55, -1.5), (0.6, -1.2), (0.95, -0.8), (1.0, -0.5), (1.35, -0.25), (1.4, 0.0), (0, 0.0)], 16))]), size=3.0)
    add("hanger", trimesh.util.concatenate([creased(lathe([(0.62, 0.0), (0.7, 0.3), (0.5, 0.6), (0.34, 1.0), (0.3, 5.0), (0.44, 5.3), (0.44, 5.6), (0.3, 5.9), (0.34, 11.0), (0.44, 11.3), (0.44, 11.6), (0.3, 11.9), (0.3, 15.5)], 14))]), size=3.0)
    size = write("b13_things", PARTS)
    print([(p[0], len(p[4])) for p in PARTS], size // 1024, "KB")
