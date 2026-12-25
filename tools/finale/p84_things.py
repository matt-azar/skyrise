#!/usr/bin/env python3
"""Makes what stands and lies on 84: three reliefs, the pope's crown and keys, a purse, coins, lamps, cypresses, broom and grass.

  tools/finale/p84_things.py          art/models/finale_rock/p84_things.glb, one node for each thing
  tools/finale/p84_things.py --quick  The same with the reliefs of the last time

The points' red is how open they are. On plants green is how far up a leaf is, and blue is 1 on flowers.
"""
import pickle
import sys
from pathlib import Path

import numpy as np
import trimesh

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "figures")]
import figures
from b13 import _bag, _slab
from figures import shade
from rock import noise, write

import importlib.util
spec = importlib.util.spec_from_file_location("p84_people", HERE / "figures/p84.py")
people = importlib.util.module_from_spec(spec)
spec.loader.exec_module(people)
figures.write = lambda *_: None # They are only wanted as shapes.
PARTS = []


def add(name, mesh, faces=None, size=1.0, color=None):
    if faces and len(mesh.faces) > faces:
        mesh = mesh.simplify_quadric_decimation(face_count=faces)
    if color is None:
        small = trimesh.Trimesh(mesh.vertices / size, mesh.faces, process=False)
        color = np.ones((len(mesh.vertices), 4))
        color[:, :3] = shade(small, [small])[:, None]
    PARTS.append((name, np.asarray(mesh.vertices), np.asarray(mesh.vertex_normals), color, np.asarray(mesh.faces)))
    print(name, len(mesh.faces))


def lathe(outline, steps=40, at=(0, 0, 0)):
    outline = np.array(outline, float)
    k, turns = len(outline), np.linspace(0, 2 * np.pi, steps, endpoint=False)
    p = np.stack([np.outer(np.sin(turns), outline[:, 0]), np.tile(outline[:, 1], (steps, 1)), np.outer(np.cos(turns), outline[:, 0])], -1).reshape(-1, 3)
    f = []
    for i in range(steps):
        j = (i + 1) % steps
        for a in range(k - 1):
            f += [[i * k + a, j * k + a, j * k + a + 1], [i * k + a, j * k + a + 1, i * k + a + 1]]
    return trimesh.graph.smooth_shade(trimesh.Trimesh(p + at, f, process=False), angle=np.radians(38))


def rod(a, b, r, sections=10):
    return trimesh.creation.cylinder(r, segment=[a, b], sections=sections)


def ball(at, size, fine=2):
    b = trimesh.creation.icosphere(fine, 1.0)
    return trimesh.Trimesh(b.vertices * np.broadcast_to(size, 3) + at, b.faces, process=False)


# The reliefs. Each is 3.7 m wide and 2.8 m tall, and faces +Z.

def pressed(name, x, facing, y=0.3, size=1.12, z=0.05, depth=0.54, spin=0.42):
    """A figure turned to the side (1 is to the right) and pressed almost flat."""
    *_, mesh, _ = figures.make(name, {**people.RELIEF[name], "faces": 26000, "cloth": {**people.RELIEF[name]["cloth"], "fine": 230, "folds": 15}})
    a = facing * np.pi / 2 - spin
    v = mesh.vertices @ np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]).T * size
    v[:, 2] = v[:, 2] * depth + z + 0.045
    v[:, 0] += x
    v[:, 1] += y
    return trimesh.Trimesh(v, mesh.faces, process=False)


def frame():
    parts = [_slab((-1.86, 0.0, -0.1), (1.86, 2.8, 0.03), 0.01)]
    for low, high in (((-1.9, -0.02, -0.1), (1.9, 0.2, 0.2)), ((-1.9, 2.62, -0.1), (1.9, 2.84, 0.2)), ((-1.9, 0.15, -0.1), (-1.72, 2.7, 0.17)), ((1.72, 0.15, -0.1), (1.9, 2.7, 0.17))):
        parts.append(_slab(low, high, 0.02))
    for low, high in (((-1.72, 0.2, 0), (1.72, 0.26, 0.1)), ((-1.72, 2.55, 0), (1.72, 2.62, 0.1)), ((-1.73, 0.2, 0), (-1.66, 2.6, 0.1)), ((1.66, 0.2, 0), (1.73, 2.6, 0.1))):
        parts.append(_slab(low, high, 0.02))
    for i in range(46): # Beads.
        x = (i - 22.5) * 0.08
        parts += [ball((x, 0.1, 0.2), (0.031, 0.045, 0.026), 1), ball((x, 2.73, 0.2), (0.031, 0.045, 0.026), 1)]
    return parts


def dish(x, y, r, heap):
    parts = [lathe([(0, 0), (r * 0.5, 0.01), (r * 0.6, 0.05), (r, 0.09), (r * 1.02, 0.11), (r * 0.9, 0.1), (0, 0.09)], 24, (0, 0, 0))]
    for i in range(heap):
        a = i * 2.4
        parts.append(ball((np.cos(a) * r * 0.55, 0.13 + 0.045 * (i % 3), np.sin(a) * r * 0.5), 0.055, 2))
    whole = trimesh.util.concatenate(parts)
    return trimesh.Trimesh(whole.vertices * [1, 1, 0.45] + [x, y, 0.13], whole.faces, process=False)


def pillar(x, low, high, r=0.12):
    whole = lathe([(0, 0), (r * 1.5, 0), (r * 1.5, 0.06), (r * 1.15, 0.1), (r * 1.3, 0.13), (r, 0.17), (r * 0.9, high - low - 0.2), (r * 1.1, high - low - 0.17), (r * 1.5, high - low - 0.06), (r * 1.6, high - low), (0, high - low)], 28)
    a = np.arctan2(whole.vertices[:, 0], whole.vertices[:, 2])
    return trimesh.Trimesh(whole.vertices * [1, 1, 0.5] + [x, low, 0.02], whole.faces, process=False)


def curtain(x0, x1, low, high, seed):
    """Hanging cloth, gathered above."""
    n, m = 70, 26
    u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing="ij")
    sag = 0.16 * np.sin(u * np.pi) * (1 - v)
    x = x0 + (x1 - x0) * u
    y = high - (high - low) * v - sag
    z = 0.06 + 0.035 * np.sin(u * 34 + seed + np.sin(v * 3 + u * 6) * 1.2) + 0.02 * np.sin(u * 71 + v * 4)
    p = np.stack([x, y, z], -1).reshape(-1, 3)
    i = (np.arange(n - 1)[:, None] * m + np.arange(m - 1)[None]).reshape(-1)
    return trimesh.Trimesh(p, np.concatenate([np.stack([i, i + 1, i + m], 1), np.stack([i + m, i + 1, i + m + 1], 1)]), process=False)


def midas():
    table = [_slab((-0.42, 1.0, 0.02), (0.75, 1.07, 0.26), 0.015), _slab((-0.3, 0.26, 0.04), (-0.2, 1.0, 0.2), 0.02), _slab((0.52, 0.26, 0.04), (0.62, 1.0, 0.2), 0.02)]
    food = [dish(-0.12, 1.07, 0.15, 6), dish(0.34, 1.07, 0.18, 9), lathe([(0, 0), (0.05, 0), (0.015, 0.03), (0.012, 0.1), (0.05, 0.14), (0.055, 0.22), (0.045, 0.22), (0, 0.15)], 20, (0.62, 1.07, 0.16))]
    cloth = curtain(-0.36, 0.70, 0.52, 1.02, 9) # It hangs from the table.
    cloth.vertices += [0, 0, 0.14]
    return [cloth, pressed("p84_midas", -0.95, 1), pressed("p84_daughter", 1.2, -1, size=1.05), *table, *food, pillar(-1.5, 0.26, 2.55), pillar(1.52, 0.26, 2.55), curtain(-1.35, 0.1, 1.95, 2.52, 1), curtain(0.1, 1.38, 1.95, 2.52, 4), _slab((-1.68, 0.2, 0), (1.68, 0.3, 0.24), 0.02)]


def crassus():
    parts = [pressed("p84_crassus", -0.42, 1, size=1.15), pressed("p84_pourer", 0.92, -1, size=1.1, y=0.42), _slab((0.5, 0.2, 0), (1.35, 0.43, 0.26), 0.02), _slab((-1.68, 0.2, 0), (1.68, 0.3, 0.2), 0.02), curtain(-1.65, -0.5, 1.75, 2.5, 2), curtain(-0.5, 1.65, 2.1, 2.52, 7)]
    for i, x in enumerate((-1.5, -1.32, -1.12, 1.36, 1.52)): # Spears of the Parthians.
        top = 2.32 + 0.12 * (i % 2)
        parts.append(rod((x, 0.3, 0.07), (x + 0.04, top, 0.07), 0.016))
        point = trimesh.creation.cone(0.035, 0.16, sections=8)
        point.apply_transform(trimesh.transformations.rotation_matrix(-np.pi / 2, (1, 0, 0)))
        point.vertices = point.vertices * [1, 1, 0.5] + [x + 0.04, top, 0.07]
        parts.append(point)
    for x, y in ((-1.4, 0.82), (-1.18, 0.7)):
        shield = lathe([(0, 0.06), (0.05, 0.055), (0.06, 0.03), (0.26, 0.015), (0.29, 0.03), (0.31, 0.0), (0.3, -0.04), (0, -0.04)], 32)
        shield.vertices = shield.vertices[:, [0, 2, 1]] * [1, -1, 1] + [x, y, 0.13]
        shield.faces = shield.faces
        parts.append(shield)
    # A brazier under the pot of gold.
    parts += [dish(1.45, 0.62, 0.17, 7), rod((1.36, 0.3, 0.12), (1.45, 0.64, 0.12), 0.015), rod((1.54, 0.3, 0.12), (1.45, 0.64, 0.12), 0.015)]
    return parts


def nicholas():
    wall = [_slab((-0.5, 0.26, 0), (-0.28, 1.45, 0.24), 0.015), _slab((-0.5, 2.1, 0), (-0.28, 2.56, 0.24), 0.015), _slab((-0.58, 1.4, 0), (-0.2, 1.48, 0.28), 0.015), _slab((-0.56, 2.06, 0), (-0.22, 2.14, 0.27), 0.015)]
    for row in range(7): # Courses of the house wall, seen from its end.
        wall.append(_slab((-0.52, 0.32 + row * 0.16, 0), (-0.26, 0.45 + row * 0.16, 0.255), 0.012))
    parts = [pressed("p84_nicholas", -1.05, 1, size=1.12), *wall, _slab((-1.68, 0.2, 0), (1.68, 0.3, 0.22), 0.02), _slab((-0.28, 2.38, 0), (1.68, 2.5, 0.16), 0.02)]
    for x, z, s in ((0.32, 0.12, 1.0), (0.84, 0.06, 1.06), (1.3, 0.0, 1.12)):
        parts.append(pressed("p84_maiden", x, -1, size=s, z=z, depth=0.42))
    for i in range(6):
        parts.append(_slab((-0.2 + i * 0.32, 2.3, 0), (-0.1 + i * 0.32, 2.4, 0.12), 0.01))
    # A tree over the lane, and the moon.
    parts.append(ball((-1.32, 2.2, 0.03), (0.13, 0.13, 0.05), 3))
    return parts


# Small things.

def tiara():
    """The white cap of a pope, and apart from it its three golden crowns."""
    cap = lathe([(0.082, 0.0), (0.09, 0.0), (0.105, 0.09), (0.112, 0.17), (0.1, 0.25), (0.07, 0.31), (0.025, 0.345), (0.0, 0.35)], 40)
    parts = []
    for y in (0.02, 0.12, 0.205):
        under, over = np.interp([y, y + 0.02], [0, 0.09, 0.17, 0.25], [0.09, 0.105, 0.112, 0.1])
        parts.append(lathe([(under - 0.002, 0.0), (under + 0.006, 0.002), (over + 0.006, 0.018), (over - 0.002, 0.02)], 40, (0, y, 0)))
        for i in range(8):
            a = 2 * np.pi * i / 8 + y * 3
            for turn, up, size in ((0, 0.030, (0.008, 0.012, 0.004)), (0, 0.047, (0.0055, 0.008, 0.004)), (-0.09, 0.034, (0.008, 0.005, 0.004)), (0.09, 0.034, (0.008, 0.005, 0.004)), (np.pi / 8, 0.023, (0.005, 0.007, 0.004))):
                leaf = ball((0, 0, 0), size, 1)
                leaf.apply_transform(trimesh.transformations.rotation_matrix(a + turn, (0, 1, 0)))
                wide = np.interp(y + up, [0, 0.09, 0.17, 0.25, 0.31], [0.09, 0.105, 0.112, 0.1, 0.07]) + 0.002
                leaf.vertices += np.array([np.sin(a + turn) * wide, y + up, np.cos(a + turn) * wide])
                parts.append(leaf)
    parts += [ball((0, 0.355, 0), 0.013, 2), _slab((-0.004, 0.365, -0.004), (0.004, 0.41, 0.004), 0.001), _slab((-0.015, 0.386, -0.004), (0.015, 0.394, 0.004), 0.001)]
    gold = trimesh.util.concatenate(parts)
    turn = trimesh.transformations.euler_matrix(np.radians(64), 0, np.radians(12))
    low = trimesh.transform_points(cap.vertices, turn)[:, 1].min() + 0.012
    for mesh in (cap, gold):
        mesh.apply_transform(turn)
        mesh.vertices[:, 1] -= low
    return cap, gold


def key(turned):
    ring = trimesh.creation.torus(0.034, 0.0065, major_sections=28, minor_sections=8)
    parts = [ring, rod((0.03, 0, 0), (0.30, 0, 0), 0.0075), ball((0.04, 0, 0), 0.013), ball((0.075, 0, 0), 0.011), _slab((0.235, -0.062, -0.004), (0.298, 0.0, 0.004), 0.001)]
    for a in (90, 210, 330):
        parts.append(ball((np.cos(np.radians(a + 90)) * 0.052 - 0.0, np.sin(np.radians(a + 90)) * 0.052, 0), (0.014, 0.014, 0.007), 1))
    whole = trimesh.util.concatenate(parts)
    whole.vertices = whole.vertices[:, [0, 2, 1]] + [-0.02, 0.012, 0]
    whole.apply_transform(trimesh.transformations.rotation_matrix(turned, (0, 1, 0)))
    return whole


def keys():
    cord = people.rope([(np.cos(a) * 0.05 * (1 + 0.5 * np.sin(2 * a)) - 0.06, 0.012 + 0.012 * np.sin(a * 3), np.sin(a) * 0.1) for a in np.linspace(0, 2 * np.pi, 40, endpoint=False)], 0.004, 40)
    other = key(-0.42)
    other.vertices += [0, 0.016, 0]
    whole = trimesh.util.concatenate([key(0.42), other, cord])
    whole.invert()
    return whole


def empty_purse():
    full = _bag(np.zeros(3), 0.13, 4)
    p = full.vertices
    p[:, 1] = p[:, 1] * 0.32 + 0.012 * np.sin(p[:, 0] * 60) + 0.01 * np.sin(p[:, 2] * 75 + p[:, 0] * 30)
    full.vertices = p * [1.15, 1, 1.05]
    return full


def coin():
    return trimesh.util.concatenate([lathe([(0, 0.0012), (0.0105, 0.0012), (0.0115, 0.0024), (0.0135, 0.0024), (0.014, 0.0012), (0.014, -0.0012), (0.0135, -0.0024), (0.0115, -0.0024), (0.0105, -0.0012), (0, -0.0012)], 28),
                                     ball((0, 0.001, 0), (0.0055, 0.0022, 0.0075), 2), ball((0, -0.001, 0), (0.0075, 0.002, 0.0035), 2)])


def flight(run, high, count, half, seed):
    """Worn marble steps, from the origin up along +X. The middle of each is trodden hollow."""
    parts = []
    dice = np.random.default_rng(seed)
    rise, deep = high / count, run / count
    for i in range(count):
        x0 = 0.0
        for j, wide in enumerate(dice.dirichlet([9, 9, 9]) * half * 2): # Each step is three slabs.
            z0 = -half + x0
            x0 += wide
            block = trimesh.creation.box((1, 1, 1))
            for _ in range(3):
                block = block.subdivide()
            low = np.array([i * deep - 0.035 + dice.uniform(-0.012, 0.012), (i - 0.6) * rise, z0 + 0.006])
            top = np.array([(i + 1) * deep + 0.04, (i + 1) * rise + dice.uniform(-0.008, 0.008), z0 + wide - 0.006])
            size = (top - low) / 2
            p = block.vertices * 2 * size
            inner = np.clip(p, -(size - 0.022), size - 0.022)
            way = p - inner
            far = np.linalg.norm(way, axis=1, keepdims=True)
            p = inner + way / np.maximum(far, 1e-9) * np.minimum(far, 0.022) + (low + top) / 2
            p[:, 1] -= 0.03 * np.exp(-(p[:, 2] / (half * 0.5)) ** 2) * (p[:, 1] > low[1] + rise)
            p += (noise(p + seed, 0.22, seed, 3) * 0.013)[:, None] * [1, 0.6, 0]
            parts.append(trimesh.Trimesh(p, block.faces, process=False))
    whole = trimesh.util.concatenate(parts)
    return whole


def lamp(size=1.0):
    """A shell of marble on a short foot, which holds a flame."""
    n, m = 72, 14
    v, f = [], []
    for i in range(n):
        a = 2 * np.pi * i / n
        rib = 1 + 0.055 * np.cos(a * 12)
        for r, y in [(0.0, 0.2), (0.07, 0.2), (0.075, 0.235), (0.14, 0.26), (0.215, 0.32), (0.25, 0.385), (0.262, 0.39), (0.24, 0.375), (0.18, 0.325), (0.09, 0.29), (0.0, 0.283)]:
            g = rib if r > 0.1 else 1
            v.append([np.sin(a) * r * g, y + (0.012 * np.cos(a * 12) if r > 0.2 else 0), np.cos(a) * r * g])
    k = 11
    for i in range(n):
        j = (i + 1) % n
        for a in range(k - 1):
            f += [[i * k + a, j * k + a, j * k + a + 1], [i * k + a, j * k + a + 1, i * k + a + 1]]
    foot = lathe([(0, 0), (0.15, 0), (0.15, 0.035), (0.12, 0.05), (0.13, 0.07), (0.075, 0.1), (0.055, 0.14), (0.085, 0.165), (0.07, 0.19), (0.07, 0.21), (0, 0.21)], 36)
    whole = trimesh.util.concatenate([trimesh.Trimesh(v, f, process=False), foot])
    whole.vertices *= size
    return whole


# What grows here.

def leaves(count, place, faces_each=2, seed=1):
    """Blades: each has a root, a way, a length and a width. Returns points, colors and faces."""
    dice = np.random.default_rng(seed)
    v, n, c, f = [], [], [], []
    for i in range(count):
        root, way, long, wide, bend, tone = place(dice, i)
        way = way / np.linalg.norm(way)
        side = np.cross(way, [0, 1, 0.01])
        side = side / np.linalg.norm(side)
        a = dice.uniform(0, 2 * np.pi)
        side = side * np.cos(a) + np.cross(way, side) * np.sin(a)
        k = len(v)
        for t in np.linspace(0, 1, faces_each + 1):
            at = root + way * long * t + np.array([0, -bend * t * t, 0])
            w = wide * (1 - t) ** 0.7 * 0.5
            for s in (-1, 1):
                v.append(at + side * s * w)
                n.append(np.cross(side, way))
                c.append([tone, t, 0, 1])
        for j in range(faces_each):
            b = k + j * 2
            f += [[b, b + 1, b + 3], [b, b + 3, b + 2]]
    return np.array(v), np.array(n), np.array(c, float), np.array(f)


def grain(at, size):
    seed = trimesh.creation.octahedron() if hasattr(trimesh.creation, "octahedron") else trimesh.Trimesh([[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]], [[2, 4, 0], [2, 1, 4], [2, 5, 1], [2, 0, 5], [3, 0, 4], [3, 4, 1], [3, 1, 5], [3, 5, 0]], process=False)
    return trimesh.Trimesh(seed.vertices * np.broadcast_to(size, 3) + at, seed.faces, process=False)


def grass():
    def place(dice, _):
        a, r = dice.uniform(0, 2 * np.pi), 0.07 * np.sqrt(dice.random())
        lean = dice.uniform(0.1, 0.75)
        return np.array([np.cos(a) * r, -0.02, np.sin(a) * r]), np.array([np.cos(a) * lean, 1, np.sin(a) * lean]), dice.uniform(0.14, 0.42), 0.0075, dice.uniform(0.0, 0.14), dice.uniform(0.55, 1)
    v, n, c, f = leaves(20, place, 2, 3)
    # A few ears.
    ears = [grain(v[i * 6 + 4] + [0, -0.01, 0], (0.006, 0.026, 0.006)) for i in range(0, 20, 5)]
    whole = trimesh.util.concatenate(ears)
    e = np.tile([1.0, 1.0, 0.0, 1.0], (len(whole.vertices), 1))
    PARTS.append(("grass", np.vstack([v, whole.vertices]), np.vstack([n, whole.vertex_normals]), np.vstack([c, e]), np.vstack([f, whole.faces + len(v)])))


def broom():
    """Broom, which grows where nothing else does: green rods with small yellow flowers."""
    dice = np.random.default_rng(9)
    tips = []

    def place(d, i):
        a, lean = d.uniform(0, 2 * np.pi), d.uniform(0.05, 0.7)
        way = np.array([np.cos(a) * lean, 1, np.sin(a) * lean])
        long = d.uniform(0.6, 1.15)
        root = np.array([np.cos(a) * 0.08, -0.05, np.sin(a) * 0.08]) * d.uniform(0.3, 1)
        bend = d.uniform(0.0, 0.25)
        tips.append((root, way / np.linalg.norm(way), long, bend))
        return root, way, long, 0.014, bend, d.uniform(0.5, 0.95)
    v, n, c, f = leaves(64, place, 3, 5)
    flowers = []
    for root, way, long, bend in tips:
        for _ in range(2):
            t = dice.uniform(0.45, 1.0)
            flowers.append(ball(root + way * long * t + [0, -bend * t * t, 0] + dice.normal(0, 0.014, 3), (0.013, 0.017, 0.013), 0))
    whole = trimesh.util.concatenate(flowers)
    e = np.tile([1.0, 1.0, 1.0, 1.0], (len(whole.vertices), 1))
    PARTS.append(("broom", np.vstack([v, whole.vertices]), np.vstack([n, whole.vertex_normals]), np.vstack([c, e]), np.vstack([f, whole.faces + len(v)])))


def thyme():
    dice = np.random.default_rng(4)
    mound = trimesh.creation.icosphere(2, 1.0)
    p = mound.vertices * [0.24, 0.1, 0.2]
    p = p * (1 + 0.35 * noise(mound.vertices, 0.35, 5, 3))[:, None]
    p[:, 1] = np.maximum(p[:, 1], -0.03)
    mound.vertices = p
    many = np.flatnonzero(p[:, 1] > 0.02)
    dots = [grain(p[i] * 1.06 + dice.normal(0, 0.016, 3), 0.011) for i in dice.choice(many, 60)]
    whole = trimesh.util.concatenate(dots)
    c = np.column_stack([0.6 + 0.4 * np.clip(noise(mound.vertices, 0.03, 8, 2) * 0.8 + 0.5, 0, 1), np.full(len(p), 0.4), np.zeros(len(p)), np.ones(len(p))])
    e = np.tile([1.0, 1.0, 0.7, 1.0], (len(whole.vertices), 1))
    PARTS.append(("thyme", np.vstack([p, whole.vertices]), np.vstack([mound.vertex_normals, whole.vertex_normals]), np.vstack([c, e]), np.vstack([mound.faces, whole.faces + len(p)])))


def cypress():
    """A dark flame 6 m tall: a core, and sprays that lie along it."""
    dice = np.random.default_rng(12)

    def girth(t):
        return 0.62 * np.sin(np.clip(t, 0, 1) ** 0.62 * np.pi) ** 0.8 * (1 - 0.35 * t) + 0.02
    core = lathe([(girth(t) * 0.8, 0.35 + t * 5.6) for t in np.linspace(0, 1, 30)], 22)
    core.vertices += core.vertex_normals * (noise(core.vertices * [1, 0.4, 1], 0.4, 3, 3) * 0.12)[:, None]
    v, n, c, f = [core.vertices], [core.vertex_normals], [np.tile([0.18, 0.4, 0, 1], (len(core.vertices), 1))], [core.faces]
    k = len(core.vertices)
    for _ in range(1500):
        t, a = dice.beta(1.2, 1.25), dice.uniform(0, 2 * np.pi)
        r = girth(t) * dice.uniform(0.78, 1.05) * (1 + 0.16 * np.sin(a * 5 + t * 14))
        out = np.array([np.cos(a), 0, np.sin(a)])
        at = out * r + [0, 0.35 + t * 5.6 - 0.12, 0]
        way = out * dice.uniform(0.15, 0.45) + [0, 1, 0] + dice.normal(0, 0.1, 3)
        long, wide = dice.uniform(0.25, 0.5), dice.uniform(0.05, 0.1)
        side = np.cross(way, out)
        side /= np.linalg.norm(side)
        v.append(np.array([at - side * wide * 0.4, at + side * wide * 0.4, at + way * long * 0.45 + side * wide, at + way * long * 0.45 - side * wide, at + way * long]))
        n.append(np.tile(out * 0.9 + [0, 0.35, 0], (5, 1)))
        shade_ = dice.uniform(0.4, 1.0)
        c.append(np.array([[shade_ * 0.35, 0.2, 0, 1]] * 2 + [[shade_ * 0.8, 0.6, 0, 1]] * 2 + [[shade_, 1, 0, 1]]))
        f.append(np.array([[0, 1, 2], [0, 2, 3], [3, 2, 4]]) + k)
        k += 5
    trunk = lathe([(0.11, -0.4), (0.09, 0.3), (0.06, 1.0)], 10)
    v.append(trunk.vertices), n.append(trunk.vertex_normals), c.append(np.tile([0.5, 0.0, 0, 1], (len(trunk.vertices), 1))), f.append(trunk.faces + k)
    n = np.vstack(n)
    PARTS.append(("cypress", np.vstack(v), n / np.linalg.norm(n, axis=1, keepdims=True), np.vstack(c), np.vstack(f)))


def hand():
    """The player's right hand, a little cupped. The wrist is at the origin, the fingers point to -Z and the palm is down.
    Its blue and alpha say where on the back of the hand a point is, for the marks."""
    from body import _WEIGHTS, Body, triangles
    body = Body(muscle=0.2)
    posed = body.pose({"arm_r": ((-0.1, -0.3, 1), (0.0, 0.0, 1)), "hand_r": (0.0, -0.16, 1), "curl_r": 0.3})
    share = np.zeros(len(posed))
    for bone, rows in _WEIGHTS.items():
        if bone.endswith(".R") and bone.startswith(("lowerarm", "wrist", "finger", "metacarpal")):
            for i, w in rows:
                share[int(i)] += w
    f = triangles("body")
    whole = trimesh.Trimesh(posed, f[(share[f] > 0.55).all(1)], process=False)
    whole.remove_unreferenced_vertices()
    whole = trimesh.Trimesh(*trimesh.remesh.subdivide_loop(whole.vertices, whole.faces, iterations=1), process=False)
    wrist, middle = body.at["wrist.R"], body.at["finger3-1.R"]
    ahead = (middle - wrist) / np.linalg.norm(middle - wrist)
    side = body.at["finger2-1.R"] - body.at["finger5-1.R"] # Toward the thumb, which is to the left.
    side = side - ahead * (side @ ahead)
    side /= np.linalg.norm(side)
    turned = np.stack([-side, np.cross(ahead, -side) * 1.0, -ahead]) # x to the right, z backward.
    turned[1] = np.cross(turned[2], turned[0])
    whole.vertices = (whole.vertices - wrist) @ turned.T
    if whole.volume < 0:
        whole.invert()
    v = whole.vertices
    c = np.ones((len(v), 4))
    c[:, 0] = shade(trimesh.Trimesh(v * 2.0, whole.faces, process=False), [trimesh.Trimesh(v * 2.0, whole.faces, process=False)])
    c[:, 1] = np.clip(-v[:, 2] / 0.2, 0, 1) * -0.8 + 1 # The fingers let more light through.
    c[:, 2], c[:, 3] = np.clip(v[:, 0] / 0.4 + 0.5, 0, 1), np.clip(-v[:, 2] / 0.4 + 0.5, 0, 1)
    PARTS.append(("hand", v, whole.vertex_normals, c, whole.faces))
    print("hand", len(whole.faces), whole.bounds.round(3).tolist())


if __name__ == "__main__":
    kept = HERE.parents[1] / "out/p84_reliefs.pickle" # They take a minute, the rest a few seconds.
    if "--quick" in sys.argv and kept.exists():
        PARTS += pickle.loads(kept.read_bytes())
    else:
        for name, made in (("relief_midas", midas), ("relief_crassus", crassus), ("relief_nicholas", nicholas)):
            add(name, trimesh.util.concatenate(made() + frame()), 90000)
        kept.write_bytes(pickle.dumps(PARTS))
    cap, gold = tiara()
    add("tiara", cap, None, 0.3)
    add("tiara_gold", gold, 9000, 0.3)
    add("keys", keys(), 9000, 0.3)
    add("purse", _bag(np.array([0, 0.08, 0]), 0.13, 4), 4000, 0.4)
    add("purse_empty", empty_purse(), 4000, 0.4)
    add("coin", coin(), None, 0.1)
    add("steps_down", flight(13.0, 6.5, 34, 1.42, 7), 16000, 1.5)
    add("steps_up", flight(8.6, 4.7, 26, 2.05, 8), 13000, 1.5)
    add("lamp", lamp(), None, 0.6)
    add("lamp_great", lamp(2.1), None, 1.2)
    grass(), broom(), thyme(), cypress(), hand()
    print(write("p84_things", PARTS) // 1024, "KB")
