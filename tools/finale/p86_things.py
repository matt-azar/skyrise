#!/usr/bin/env python3
"""Makes what stands in the garden of 86: the griffin, the car, the four creatures, seven candlesticks,
the fountain, the arch at the rim, a bench and stones to step on.

  tools/finale/p86_things.py [NAME ...] [--look]

Writes art/models/finale_rock/p86_<name>.glb. All face +Z. The points' red is how open they are, and
their alpha is 1 where the second color of p86_enamel.gdshader belongs. The heads of the lion and the
ox are scans from Poly Haven that the building already has.
"""
import sys
from pathlib import Path

import numpy as np
import trimesh
from skimage.measure import marching_cubes

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "figures")]
import figures
from figures import shade
from p86 import feather, wing
from rock import ROOT, box, column, cut, join, noise, rough, sphere, tube, write


def carved(place, low, high, cell, faces):
    low, high = np.array(low, float), np.array(high, float)
    n = np.ceil((high - low) / cell).astype(int) + 1
    axes = [low[i] + np.arange(n[i]) * cell for i in range(3)]
    p = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
    field = np.concatenate([place(part) for part in np.array_split(p, max(1, len(p) // 400000))]).reshape(n)
    v, f, _, _ = marching_cubes(field, 0.0)
    mesh = trimesh.Trimesh(v * cell + low, f[:, ::-1], process=False)
    if mesh.volume < 0:
        mesh.invert()
    return mesh.simplify_quadric_decimation(face_count=faces) if len(mesh.faces) > faces else mesh


def lathe(outline, steps=32):
    outline = np.array(outline, float)
    turns = np.linspace(0, 2 * np.pi, steps, endpoint=False)
    k = len(outline)
    p = np.stack([np.outer(np.sin(turns), outline[:, 0]), np.tile(outline[:, 1], (steps, 1)), np.outer(np.cos(turns), outline[:, 0])], -1).reshape(-1, 3)
    faces = []
    for i in range(steps):
        j = (i + 1) % steps
        for a in range(k - 1):
            faces += [[i * k + a, j * k + a, j * k + a + 1], [i * k + a, j * k + a + 1, i * k + a + 1]]
    return trimesh.graph.smooth_shade(trimesh.Trimesh(p, faces, process=False), angle=np.radians(38))


def leaf(root, way, up, long, wide, bow=0.4):
    way, up = np.array(way, float) / np.linalg.norm(way), np.array(up, float)
    p, f = feather(np.array(root, float), way, np.cross(way, up), up, long, wide, bow)
    return trimesh.Trimesh(p, f, process=False)


def finish(name, parts, size=1.0, mesh_shade=True):
    """Parts are (mesh, second): how much of the second color they have, a number or one for each point."""
    meshes = [m for m, _ in parts]
    small = [trimesh.Trimesh(m.vertices / size, m.faces, process=False) for m in meshes]
    tone = np.concatenate([shade(m, small) for m in small])
    whole = trimesh.util.concatenate(meshes)
    color = np.ones((len(whole.vertices), 4))
    color[:, 0] = tone
    color[:, 3] = np.concatenate([np.broadcast_to(np.asarray(s, float), len(m.vertices)) for m, s in parts])
    write("p86_" + name, [("part_0", np.asarray(whole.vertices), np.asarray(whole.vertex_normals), color, np.asarray(whole.faces))])
    print(name, len(whole.faces), whole.bounds.round(2).tolist(), flush=True)
    if "--look" in sys.argv:
        figures.look("p86_" + name, whole, tone)


def beast(p, heavy=1.0, stride=0.12, talons=False, neck=True):
    """A four-footed body about 1.2 m at the shoulder, walking."""
    d = tube(p, [(0, 1.02, -0.78), (0, 1.03, -0.25), (0, 1.03, 0.35), (0, 1.1, 0.62)], [0.27 * heavy, 0.25 * heavy ** 1.5, 0.33 * heavy, 0.29 * heavy])
    for side in (-1, 1):
        s = side * stride
        q = [(side * 0.17, 0.98, -0.74), (side * 0.22, 0.60, -0.56 + s * 0.5), (side * 0.21, 0.33, -0.92 + s), (side * 0.21, 0.08, -0.84 + s * 1.5), (side * 0.21, 0.05, -0.68 + s * 1.5)]
        d = join(d, tube(p, q, [0.25, 0.145, 0.070, 0.062, 0.078]), k=0.09)
        q = [(side * 0.18, 1.02, 0.52), (side * 0.22, 0.62, 0.42 - s * 0.6), (side * 0.21, 0.34, 0.55 - s), (side * 0.21, 0.07, 0.50 - s * 1.3), (side * 0.21, 0.05, 0.66 - s * 1.3)]
        d = join(d, tube(p, q, [0.22, 0.125, 0.078, 0.066, 0.082]), k=0.09)
        if talons:
            for toe in (-0.09, 0.0, 0.09):
                at = 0.66 - s * 1.3
                d = join(d, tube(p, [(side * 0.21 + toe * 0.4, 0.07, at - 0.05), (side * 0.21 + toe, 0.075, at + 0.10), (side * 0.21 + toe * 1.25, 0.005, at + 0.20)], [0.045, 0.038, 0.008]), k=0.02)
    # Muscles over the ribs and haunches.
    x, y, z = p.T
    d = d + 0.012 * np.sin(z * 17 + y * 5) * np.exp(-((z - 0.05) / 0.3) ** 2) * (np.abs(d) < 0.1)
    return d + 0.010 * noise(p, 0.22, 4, 3) * (np.abs(d) < 0.1)


def eagle_head(p, at, size=1.0):
    q = (p - np.array(at)) / size
    d = join(sphere(q * [1.12, 1, 0.92], (0, 0, 0), 0.165), tube(q, [(0, -0.01, 0.10), (0, 0.0, 0.24), (0, -0.05, 0.345), (0, -0.14, 0.365)], [0.095, 0.075, 0.042, 0.006]), k=0.04)
    d = np.minimum(d, tube(q, [(0, -0.075, 0.12), (0, -0.095, 0.25)], [0.055, 0.02]))
    for side in (-1, 1):
        d = join(d, tube(q, [(side * 0.055, 0.075, 0.17), (side * 0.13, 0.085, 0.03)], [0.026, 0.02]), k=0.015)
        d = np.minimum(d, sphere(q, (side * 0.118, 0.035, 0.085), 0.030))
    return d * size


def plumage(mesh, where, count, long, seed, lift=0.35, way=(0, -1, -0.5)):
    """Feathers laid over a part of a body, like tiles."""
    dice = np.random.default_rng(seed)
    points, faces = trimesh.sample.sample_surface(mesh, count * 12, seed=seed)
    n = mesh.face_normals[faces]
    keep = where(points)
    points, n = points[keep][:count], n[keep][:count]
    result = []
    for p, m in zip(points, n):
        w = np.array(way, float) - m * (np.array(way) @ m)
        w = w / max(np.linalg.norm(w), 1e-3) + m * lift + dice.normal(0, 0.07, 3)
        size = long(p) * dice.uniform(0.8, 1.2)
        result.append(leaf(p - m * 0.01, w, m, size, size * 0.42, 0.15))
    return trimesh.util.concatenate(result)


def eyes(w, count, size, ribs=(13, 10)):
    """Eyes on the feathers, "the plumage full of eyes"."""
    result = []
    for i in range(count):
        for r in ribs[: 1 + i % 2]:
            at, n = w.vertices[i * 21 + r], w.vertex_normals[i * 21 + r]
            for side in (1, -1):
                ball = trimesh.creation.icosphere(0, size)
                ball.vertices = ball.vertices - np.outer(ball.vertices @ n, n) * 0.55 + at + n * side * size * 0.15
                result.append(ball)
                pupil = trimesh.creation.icosphere(0, size * 0.45)
                pupil.vertices = pupil.vertices + at + n * side * size * 0.42
                result.append(pupil)
    return trimesh.util.concatenate(result)


def six_wings(root, high, k=1.0):
    parts = []
    root = np.array(root, float)
    for out, up, long, spread, off, eyed in [((0.55, 0.0, -0.45), (0.1, 1, -0.2), 2.1, 0.75, (0.16, 0.1, 0), 15), ((1.0, 0.25, -0.55), (0, 1, 0.1), 1.65, 0.95, (0.2, 0.0, -0.12), 15), ((0.55, -0.1, -1.0), (0.45, 0.8, 0), 1.45, 0.25, (0.22, -0.08, -0.05), 13)]:
        for side in (1, -1):
            m = np.array([side, 1, 1])
            w = wing(root + np.array(off) * m, np.array(out) * m, np.array(up) * m, long * k, spread, front=np.cross(np.array(out) * m, np.array(up) * m) * -side)
            parts += [(w, 0.0), (eyes(w, eyed, 0.026 * k), 1.0)]
    return parts


def scan(name, faces, size, at, above=0.045, turn=0.0):
    whole = trimesh.load(ROOT / f"art/models/{name}/{name}.gltf", process=False).to_geometry()
    whole = trimesh.Trimesh(whole.vertices, whole.faces, process=True)
    whole.update_faces(whole.vertices[whole.faces][:, :, 1].min(1) > above)
    whole.remove_unreferenced_vertices()
    whole = whole.simplify_quadric_decimation(face_count=faces)
    whole.vertices = whole.vertices * size
    whole.apply_transform(trimesh.transformations.rotation_matrix(turn, (1, 0, 0)))
    whole.apply_translation(at)
    return whole


def tuft(end, way, seed, long=0.3):
    dice = np.random.default_rng(seed)
    return trimesh.util.concatenate([leaf(end, np.array(way) + dice.normal(0, 0.35, 3), dice.normal(0, 1, 3), long * dice.uniform(0.7, 1.1), 0.05, 0.3) for _ in range(18)])


def garland(at, wide, deep, seed, count=16):
    """A wreath of green leaves."""
    result = []
    for i in range(count):
        a = 2 * np.pi * i / count
        o = np.array([np.sin(a), 0, np.cos(a)])
        for k in (-1, 1):
            result.append(leaf(np.array(at) + o * [wide, 0, deep], np.cross([0, 1, 0], o) * 0.7 + o * 0.35 + np.array([0, 0.55 * k, 0]), o, 0.15, 0.06))
    return trimesh.util.concatenate(result)


def griffin():
    def place(p):
        d = beast(p, 1.0, 0.13, True)
        d = join(d, tube(p, [(0, 1.12, 0.55), (0, 1.42, 0.82), (0, 1.74, 0.98)], [0.30, 0.215, 0.15]), k=0.12)
        d = join(d, eagle_head(p, (0, 1.80, 1.02), 1.12), k=0.05)
        return join(d, tube(p, [(0, 1.08, -0.95), (0, 1.02, -1.25), (0, 0.72, -1.42), (0, 0.55, -1.72), (0, 0.72, -1.95)], [0.06, 0.042, 0.034, 0.03, 0.026]), k=0.05)
    body = carved(place, (-0.7, -0.05, -2.1), (0.7, 2.2, 1.6), 0.02, 18000)
    v = body.vertices
    gold = np.clip((v[:, 2] - 0.16 + 0.16 * (v[:, 1] - 1.0) + 0.09 * noise(v, 0.16, 3, 2)) / 0.05, 0, 1)
    feathers = plumage(body, lambda p: (p[:, 2] > 0.14) & (p[:, 1] > 0.72) & (p[:, 1] < 1.86) & (p[:, 2] < 1.08), 420, lambda p: 0.24 - 0.09 * (p[1] - 0.8), 5)
    crest = trimesh.util.concatenate([leaf((0.02 * k, 1.93 - 0.035 * i, 0.98 - 0.055 * i), (0.25 * k, 0.75, -1), (0, 1, 0.6), 0.26 - 0.015 * i, 0.06) for i in range(5) for k in (-1, 0, 1)])
    parts = [(body, gold), (feathers, 1.0), (crest, 1.0), (tuft((0, 0.7, -1.95), (0, 0.6, -1), 6, 0.32), 0.0)]
    for side in (1, -1):
        parts.append((wing(np.array([side * 0.2, 1.25, 0.28]), (side * 0.75, 0.62, -0.62), (0, 1, 0), 3.5, 0.85, rows=((19, 0.50), (22, 0.32), (24, 0.19), (26, 0.10)), front=(-side * 0.72, 0, -0.68)), 1.0))
    finish("griffin", parts, 1.4)


def lion():
    body = carved(lambda p: join(beast(p, 0.96), tube(p, [(0, 1.08, -0.95), (0, 0.95, -1.2), (0, 0.6, -1.3), (0, 0.42, -1.55), (0, 0.55, -1.78)], [0.055, 0.04, 0.032, 0.028, 0.026]), tube(p, [(0, 1.1, 0.5), (0, 1.35, 0.72)], [0.3, 0.27]), k=0.08), (-0.7, -0.05, -1.95), (0.7, 1.8, 1.2), 0.024, 8000)
    head = scan("lion_head", 7000, 2.35, (0, 0.72, 0.86), turn=0.08)
    mane = plumage(body, lambda p: (p[:, 2] > 0.25) & (p[:, 1] > 0.95), 150, lambda p: 0.34, 8, 0.5, (0, -0.8, -0.7))
    finish("lion", [(body, 0.0), (head, 0.0), (mane, 0.0), (tuft((0, 0.53, -1.78), (0, 0.5, -1), 7, 0.26), 0.0), (garland((0, 1.66, 0.86), 0.26, 0.24, 1), 0.5)] + six_wings((0, 1.28, 0.25), 1), 1.3)


def ox():
    body = carved(lambda p: join(beast(p, 1.16, 0.09), tube(p, [(0, 1.15, -0.98), (0, 0.8, -1.1), (0, 0.45, -1.12)], [0.05, 0.035, 0.03]), tube(p, [(0, 1.14, 0.5), (0, 1.3, 0.88)], [0.36, 0.25]), k=0.1), (-0.8, -0.05, -1.4), (0.8, 1.9, 1.4), 0.026, 8000)
    head = scan("bull_head", 7000, 2.45, (0, 0.92, 1.02), 0.05, 0.32)
    finish("ox", [(body, 0.0), (head, 0.0), (tuft((0, 0.45, -1.12), (0, -1, -0.1), 9, 0.3), 0.0), (garland((0, 1.80, 1.18), 0.20, 0.17, 2), 0.5)] + six_wings((0, 1.36, 0.25), 1), 1.3)


def eagle():
    def place(p):
        d = tube(p, [(0, 0.62, -0.42), (0, 0.95, -0.14), (0, 1.35, 0.06), (0, 1.72, 0.16)], [0.13, 0.31, 0.29, 0.15])
        for side in (-1, 1):
            d = join(d, tube(p, [(side * 0.17, 0.8, -0.05), (side * 0.2, 0.42, 0.06), (side * 0.2, 0.08, 0.02)], [0.18, 0.12, 0.05]), k=0.06)
            for toe in (-0.6, 0.0, 0.6):
                d = join(d, tube(p, [(side * 0.2, 0.07, 0.02), (side * 0.2 + 0.16 * np.sin(toe), 0.07, 0.02 + 0.18 * np.cos(toe)), (side * 0.2 + 0.24 * np.sin(toe), 0.0, 0.02 + 0.28 * np.cos(toe))], [0.045, 0.036, 0.007]), k=0.02)
        return join(d, eagle_head(p, (0, 1.88, 0.24), 1.15), k=0.05)
    body = carved(place, (-0.6, -0.04, -0.8), (0.6, 2.2, 0.8), 0.02, 6000)
    coat = plumage(body, lambda p: (p[:, 1] > 0.45) & (p[:, 1] < 1.82), 420, lambda p: 0.28 - 0.08 * (p[1] - 0.5), 4, 0.25, (0, -1, -0.35))
    tail = trimesh.util.concatenate([leaf((0.03 * i, 0.72, -0.42), (0.13 * i, -0.72, -0.75), (0, 0.7, -0.7), 0.85 - 0.03 * abs(i), 0.17, 0.05) for i in range(-4, 5)])
    finish("eagle", [(body, 0.0), (coat, 0.0), (tail, 0.0), (garland((0, 2.03, 0.22), 0.16, 0.17, 3, 12), 0.5)] + six_wings((0, 1.38, 0.0), 1, 1.12), 1.3)


def man_wings():
    finish("man_wings", six_wings((0, 1.5, -0.14), 1, 1.08), 1.3)


def car():
    """"Not only Rome with no such splendid car": two wheels, a high curved front, and a pole."""
    def body(p):
        x, y, z = p.T
        r = np.hypot(x / 0.82, (z + 0.05) / 0.78)
        back = np.clip((0.35 - z) / 0.9, 0, 1)
        top = 1.72 - 0.52 * back ** 1.5 + 0.05 * np.cos(np.arctan2(x, z) * 8)
        wall = np.maximum(np.abs(r - 1) * 0.78 - 0.035, np.maximum(y - top, 0.72 - y))
        wall = np.maximum(wall, -(z + 0.62))
        turn = np.arctan2(x, z + 0.05)
        relief = 0.022 * (np.abs(np.cos(turn * 6)) > 0.93) # Ribs, and a rosette in each panel between them.
        across = ((turn * 6 / np.pi) % 1 - 0.5) * np.pi / 6 * 0.8
        far = np.hypot(across, y - 1.24)
        petals = 0.105 + 0.03 * np.cos(np.arctan2(y - 1.24, across) * 8)
        relief = relief + 0.026 * np.clip((petals - far) / 0.03, 0, 1) * (0.55 + 0.45 * np.clip(np.abs(far - 0.035) / 0.02, 0, 1))
        wall = wall - np.where(np.abs(wall) < 0.1, relief, 0)
        rim = np.hypot((r - 1) * 0.78, y - top) - 0.055
        rim = np.maximum(rim, -(z + 0.66))
        band = np.maximum(np.hypot((r - 1) * 0.78, np.minimum(np.abs(y - 0.92), np.abs(y - 0.76))) - 0.045, -(z + 0.64))
        floor = np.maximum(np.maximum(r - 1, -(z + 0.66)) * 0.78, np.abs(y - 0.73) - 0.05)
        d = np.minimum(np.minimum(wall, rim), np.minimum(band, floor))
        for side in (-1, 1): # The front ends in scrolls.
            a, b = np.hypot(z + 0.64, y - 1.27), np.arctan2(y - 1.27, z + 0.64)
            scroll = np.hypot(np.minimum(np.abs((a - 0.05 - 0.022 * (b + np.pi)) % 0.14 - 0.07), 1), x - side * 0.52) - 0.028
            d = np.minimum(d, np.maximum(scroll, a - 0.2))
        d = np.minimum(d, tube(p, [(-1.12, 0.95, -0.1), (1.12, 0.95, -0.1)], 0.055))
        d = np.minimum(d, tube(p, [(0, 0.74, 0.6), (0, 0.9, 1.1), (0, 1.62, 1.95), (0, 2.06, 2.7), (0, 2.12, 3.9)], [0.085, 0.075, 0.06, 0.055, 0.05]))
        d = np.minimum(d, tube(p, [(-0.62, 1.86, 3.9), (-0.42, 2.12, 3.92), (0, 2.18, 3.94), (0.42, 2.12, 3.92), (0.62, 1.86, 3.9)], [0.035, 0.05, 0.06, 0.05, 0.035]))
        return d
    basket = carved(body, (-1.2, 0.6, -0.95), (1.2, 2.3, 4.05), 0.02, 16000)
    v = basket.vertices
    r = np.hypot(v[:, 0] / 0.82, (v[:, 2] + 0.05) / 0.78)
    turn = np.arctan2(v[:, 0], v[:, 2] + 0.05)
    across = ((turn * 6 / np.pi) % 1 - 0.5) * np.pi / 6 * 0.8
    panels = (v[:, 2] < 0.8) & (r > 0.98) & (np.abs(np.cos(turn * 6)) < 0.91) & (np.hypot(across, v[:, 1] - 1.24) > 0.12) & (v[:, 1] > 0.98) & (v[:, 1] < 1.62)
    parts = [(basket, 1.0 - 1.0 * panels)]
    for side in (-1, 1):
        rim = lathe([(0.80, -0.035), (0.84, -0.055), (0.90, -0.06), (0.955, -0.045), (0.965, 0.0), (0.955, 0.045), (0.90, 0.06), (0.84, 0.055), (0.80, 0.035), (0.80, -0.035)], 64)
        hub = lathe([(0.0, -0.16), (0.05, -0.16), (0.075, -0.12), (0.10, -0.07), (0.15, -0.055), (0.15, 0.055), (0.10, 0.07), (0.075, 0.12), (0.05, 0.16), (0.0, 0.16)], 24)
        spokes = []
        for i in range(12):
            spoke = lathe([(0.022, 0.12), (0.034, 0.2), (0.05, 0.27), (0.03, 0.34), (0.022, 0.5), (0.032, 0.66), (0.052, 0.72), (0.03, 0.78), (0.03, 0.82)], 8)
            spoke.apply_transform(trimesh.transformations.rotation_matrix(np.pi / 2, (1, 0, 0)))
            spoke.apply_transform(trimesh.transformations.rotation_matrix(i * np.pi / 6, (0, 1, 0)))
            spokes.append(spoke)
        beads = []
        for i in range(24):
            a = (i + 0.5) * np.pi / 12
            ball = trimesh.creation.icosphere(1, 0.024)
            ball.apply_translation([np.sin(a) * 0.88, side * 0.062, np.cos(a) * 0.88])
            beads.append(ball)
        wheel = trimesh.util.concatenate([rim, hub, *spokes, *beads])
        wheel.apply_transform(trimesh.transformations.rotation_matrix(-np.pi / 2, (0, 0, 1)))
        wheel.apply_translation([side * 1.02, 0.965, -0.1])
        parts.append((wheel, 1.0))
    finish("car", parts, 1.2)


def candlestick():
    """"Seven trees of gold": a stem that puts out leaves, and one light."""
    stem = lathe([(0.0, 0.0), (0.42, 0.0), (0.44, 0.05), (0.40, 0.09), (0.36, 0.10), (0.35, 0.17), (0.28, 0.21), (0.17, 0.27), (0.10, 0.36), (0.085, 0.5), (0.10, 0.62), (0.15, 0.68), (0.16, 0.74), (0.10, 0.80), (0.065, 0.9), (0.06, 1.35), (0.075, 1.5), (0.13, 1.56), (0.14, 1.63), (0.08, 1.7),
                  (0.055, 1.8), (0.052, 2.3), (0.07, 2.44), (0.12, 2.5), (0.13, 2.57), (0.075, 2.64), (0.05, 2.75), (0.046, 3.2), (0.06, 3.36), (0.10, 3.42), (0.06, 3.5), (0.05, 3.62), (0.08, 3.74), (0.17, 3.86), (0.235, 3.98), (0.25, 4.05), (0.23, 4.06), (0.12, 4.02), (0.0, 4.0)], 28)
    leaves = []
    for y, count, long, lean in [(0.30, 9, 0.30, 0.2), (0.82, 7, 0.34, 0.9), (1.72, 7, 0.44, 0.8), (1.60, 7, 0.28, -0.4), (2.66, 7, 0.40, 0.8), (2.55, 7, 0.24, -0.4), (3.52, 7, 0.34, 1.0), (3.80, 9, 0.30, 1.5)]:
        for i in range(count):
            a = 2 * np.pi * (i + 0.5 * (int(y * 10) % 2)) / count
            o = np.array([np.sin(a), 0, np.cos(a)])
            for k in (-0.35, 0, 0.35): # Each is in three, like an acanthus.
                side = np.cross([0, 1, 0], o)
                leaves.append(leaf(o * 0.06 + [0, y, 0], o * 0.85 + np.array([0, lean, 0]) + side * k * 1.1, np.array([0, 1, 0]) - o * 0.3, long * (1 if k == 0 else 0.66), long * 0.34, -0.6))
    feet = []
    for i in range(3):
        a = 2 * np.pi * i / 3
        ball = trimesh.creation.icosphere(2, 0.10)
        ball.vertices = ball.vertices * [1, 0.8, 1] + [np.sin(a) * 0.38, 0.05, np.cos(a) * 0.38]
        feet.append(ball)
    finish("candlestick", [(stem, 1.0), (trimesh.util.concatenate(leaves), 1.0), (trimesh.util.concatenate(feet), 1.0)], 1.0)


def fountain():
    """One spring for two rivers: a bowl on a stem of leaves, with a lip to either side."""
    basin = lathe([(0.0, -0.4), (1.62, -0.4), (1.62, 0.02), (1.70, 0.06), (1.70, 0.13), (1.60, 0.17), (1.54, 0.30), (1.60, 0.40), (1.68, 0.44), (1.68, 0.50), (1.52, 0.52), (1.42, 0.48), (1.36, 0.34), (1.30, 0.12), (0.0, 0.08)], 72)
    stem = lathe([(0.34, 0.08), (0.36, 0.22), (0.27, 0.30), (0.16, 0.42), (0.13, 0.6), (0.18, 0.78), (0.24, 0.84), (0.20, 0.92), (0.14, 1.0), (0.22, 1.10), (0.50, 1.20), (0.78, 1.32), (0.90, 1.44), (0.92, 1.50), (0.88, 1.52), (0.78, 1.46), (0.50, 1.36), (0.0, 1.33)], 56)
    leaves = [leaf(np.array([np.sin(a), 0, np.cos(a)]) * 0.14 + [0, y, 0], np.array([np.sin(a), lean, np.cos(a)]), (0, 1, 0), long, 0.14, -0.5) for y, long, lean in ((0.42, 0.34, 1.0), (1.02, 0.6, 0.55)) for a in np.arange(12) * np.pi / 6]
    pine = trimesh.creation.icosphere(3, 0.17)
    way = pine.vertices / 0.17
    turn = np.arctan2(way[:, 0], way[:, 2])
    pine.vertices = pine.vertices * [1, 1.6, 1] * (1 + 0.13 * np.abs(np.sin(turn * 5 + way[:, 1] * 6)) * np.abs(np.sin(-turn * 5 + way[:, 1] * 6)))[:, None] + [0, 1.62, 0]
    flutes = basin.vertices
    turn = np.arctan2(flutes[:, 0], flutes[:, 2])
    flutes[:, [0, 2]] *= (1 + 0.012 * np.cos(turn * 36) * ((flutes[:, 1] > 0.16) & (flutes[:, 1] < 0.4)))[:, None]
    finish("fountain", [(basin, 0.0), (stem, 0.0), (trimesh.util.concatenate(leaves), 1.0), (pine, 1.0)], 1.6)


def arch():
    """An open doorway at the rim, with nothing behind it but the sky."""
    def place(p):
        x, y, z = p.T
        hole = np.where(y > 2.5, np.hypot(x, y - 2.5), np.abs(x))
        d = np.maximum(np.maximum(np.abs(hole - 1.36) - 0.22, np.abs(z) - 0.26), -y)
        for out, front in ((1.17, 0.26), (1.36, 0.33), (1.56, 0.27)):
            bar = np.hypot(hole - out, np.abs(z) - front + 0.03) - 0.07
            along = np.where(y > 2.5, np.arctan2(y - 2.5, x) * out + 2.5, y)
            bar = bar - 0.014 * np.sin(np.arctan2(np.abs(z) - front, hole - out) * 3 + along * 17) * (out == 1.36)
            d = np.minimum(d, np.maximum(bar, -y))
        for side in (-1, 1):
            d = np.minimum(d, box(p, (side * 1.36 - 0.36, 0, -0.42), (side * 1.36 + 0.36, 0.34, 0.42), 0.03))
            d = np.minimum(d, box(p, (side * 1.36 - 0.33, 2.34, -0.38), (side * 1.36 + 0.33, 2.52, 0.38), 0.03))
        d = np.minimum(d, box(p, (-0.24, 3.98, -0.36), (0.24, 4.34, 0.36), 0.05))
        return d + 0.012 * noise(p, 0.6, 3, 3) * (np.abs(d) < 0.1)
    stone = carved(place, (-1.9, -0.02, -0.5), (1.9, 4.45, 0.5), 0.028, 14000)
    dice = np.random.default_rng(12)
    vine = []
    for i in range(330): # Ivy and roses climb it.
        t = dice.uniform(0, 1) ** 0.8
        side = 1 if dice.random() < 0.6 else -1
        if t < 0.55:
            at, out = np.array([side * (1.36 + np.clip(dice.normal(0, 0.12), -0.2, 0.2)), t / 0.55 * 2.5, 0]), np.array([side * 0.4, 0, 0])
        else:
            a = (t - 0.55) / 0.45 * np.pi / 2
            at, out = np.array([side * np.cos(a) * (1.4 + np.clip(dice.normal(0, 0.1), -0.2, 0.2)), 2.5 + np.sin(a) * (1.4 + np.clip(dice.normal(0, 0.1), -0.2, 0.2)), 0]), np.array([side * np.cos(a), np.sin(a), 0])
        face = dice.choice([-1, 1])
        at[2] = face * dice.uniform(0.27, 0.33)
        way = np.array([dice.normal(0, 0.6), dice.normal(-0.1, 0.7), face * 0.35]) + out * 0.2
        vine.append(leaf(at, way, (0, 0.2, face), dice.uniform(0.13, 0.22), 0.11, 0.4))
    finish("arch", [(stone, 0.0), (trimesh.util.concatenate(vine), 1.0)], 1.8)


def ruin(high, seed, whole=False):
    """What is left of a column: Dante says that those who sang of the golden age dreamed of this place.
    It is fluted, and broken off at a slant. A whole one keeps its capital."""
    def place(p):
        x, y, z = p.T
        r, turn = np.hypot(x, z), np.arctan2(x, z)
        wide = 0.40 - 0.018 * y + 0.05 * np.exp(-((y - 0.42) / 0.10) ** 2)
        d = r - wide + 0.028 * np.abs(np.cos(turn * 10)) ** 0.6 * np.clip((y - 0.55) / 0.1, 0, 1)
        top = high + 0.0 if whole else high + 0.45 * x + 0.25 * z + 0.55 * noise(p * [1, 0.3, 1], 0.5, seed, 3)
        d = np.maximum(d, (y - top) * 0.8)
        for at, out, thick in ((0.30, 0.50, 0.07), (0.44, 0.46, 0.045)):
            d = np.minimum(d, np.hypot(np.maximum(r - out + thick, 0), y - at) - thick)
        d = np.minimum(d, box(p, (-0.56, -0.3, -0.56), (0.56, 0.22, 0.56), 0.03))
        if whole:
            d = np.minimum(d, np.maximum(r - 0.36 - 0.16 * np.clip((y - high + 0.35) / 0.3, 0, 1) ** 2, np.abs(y - high + 0.15) - 0.2))
            d = np.minimum(d, box(p, (-0.56, high + 0.02, -0.56), (0.56, high + 0.18, 0.56), 0.03))
        crack = np.abs(noise(p, 0.9, seed + 5, 2)) # The weather has opened its veins.
        return np.maximum(d + 0.02 * np.exp(-(crack / 0.02) ** 2) + 0.012 * noise(p, 0.3, seed + 1, 3), -0.3 - y)
    stone = carved(place, (-0.7, -0.3, -0.7), (0.7, high + 0.7, 0.7), 0.03, 7000)
    dice = np.random.default_rng(seed)
    vine = []
    start = dice.uniform(0, 6.28)
    for i in range(int(95 * high)):
        y = dice.uniform(0, 1) ** 1.3 * (high - 0.1)
        a = start + y * 1.5 + dice.normal(0, 0.28 + 0.25 * np.exp(-y))
        out = np.array([np.sin(a), 0, np.cos(a)])
        vine.append(leaf(out * (0.40 - 0.018 * y) + [0, y, 0], out * 0.5 + [dice.normal(0, 0.5), dice.normal(-0.1, 0.6), dice.normal(0, 0.5)], out + [0, 0.2, 0], dice.uniform(0.12, 0.21), 0.10, 0.4))
    return stone, trimesh.util.concatenate(vine)


def columns():
    """Three that stand, and a drum that fell."""
    for name, high, seed, whole in (("column_0", 3.6, 41, True), ("column_1", 2.3, 47, False), ("column_2", 1.15, 53, False)):
        stone, vine = ruin(high, seed, whole)
        finish(name, [(stone, 0.0), (vine, 1.0)], high)

    def place(p):
        x, y, z = p.T
        r, turn = np.hypot(y - 0.33, z), np.arctan2(y - 0.33, z)
        d = np.maximum(r - 0.36 + 0.028 * np.abs(np.cos(turn * 10)) ** 0.6, np.abs(x) - 0.75 - 0.22 * noise(p, 0.5, 3, 2) * np.sign(x))
        return d + 0.012 * noise(p, 0.3, 8, 3)
    finish("drum", [(carved(place, (-1.2, -0.2, -0.6), (1.2, 0.9, 0.6), 0.03, 4000), 0.0)], 0.8)


def ledges():
    """The steps that go up to the arch from the garden, round it, and the worn floor under it."""
    import importlib.util
    spec = importlib.util.spec_from_file_location("land86", HERE / "land/p86.py")
    land = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(land)
    rise = land.MOUND / len(land.LEDGES)
    def place(p):
        x, y, z = p.T # +Z looks back at the garden.
        r, turn = np.hypot(x, z), np.arctan2(x, z)
        d = np.full(len(p), 9.0)
        for i, out in enumerate(land.LEDGES):
            joint = np.abs(((turn / (2 * np.pi) * (22 - 2 * i) + i * 0.37) % 1) - 0.5) * 2 * np.pi * out / (22 - 2 * i)
            step = np.maximum(r - out - 0.05 * noise(p * [1, 0, 1], 0.8, 20 + i, 2), y - (i + 1) * rise - 0.018 * noise(p * [1, 0, 1], 1.1, 30 + i, 2) - 0.02)
            step = np.where(r > out - 0.5, step + 0.03 * np.exp(-(joint / 0.022) ** 2), step)
            d = np.minimum(d, step)
        # Slabs lie on the last one.
        a, b = (x + 0.15 * np.sin(z)) / 0.95, z / 0.8
        b = b + 0.5 * (np.floor(a) % 2)
        gap = np.minimum(np.abs((a % 1) - 0.5) * -1 + 0.5, np.abs((b % 1) - 0.5) * -1 + 0.5) * 0.85
        d = np.where(r < land.LEDGES[-1] - 0.3, d + 0.025 * np.exp(-(gap / 0.025) ** 2), d)
        return np.maximum(np.maximum(d, -0.35 - y), -z - 2.6 + 0.3 * noise(p, 0.9, 40, 2))
    finish("ledges", [(carved(place, (-4.9, -0.4, -3.1), (4.9, 1.05, 4.9), 0.042, 26000), 0.0)], 5.0)


def bench():
    def place(p):
        x, y, z = p.T
        d = box(p, (-0.95, 0.40, -0.26), (0.95, 0.50, 0.26), 0.03)
        d = np.minimum(d, box(p, (-0.92, 0.35, -0.22), (0.92, 0.41, 0.22), 0.02))
        for side in (-1, 1):
            a, b = np.hypot(x - side * 0.62, (y - 0.2) * 0.9), z
            leg = np.maximum(np.maximum(np.abs(x - side * 0.62) - 0.11 - 0.07 * np.cos(y * 14), np.abs(z) - 0.2), np.maximum(y - 0.38, -y))
            d = np.minimum(d, leg)
        return d + 0.008 * noise(p, 0.4, 3, 3) * (np.abs(d) < 0.05)
    finish("bench", [(carved(place, (-1.05, -0.02, -0.35), (1.05, 0.55, 0.35), 0.018, 5000), 0.0)])


def steps():
    parts = []
    for i in range(5):
        dice = np.random.default_rng(i)
        ball = trimesh.creation.icosphere(4, 0.44)
        v = ball.vertices
        turn = np.arctan2(v[:, 0], v[:, 2])
        v[:, [0, 2]] *= (1 + 0.10 * np.sin(turn * 3 + i) + 0.05 * np.sin(turn * 5 + i * 2))[:, None]
        v[:, 1] = np.clip(v[:, 1] * 1.6, -0.45, 0.10) + 0.012 * noise(v, 0.25, i, 2)
        ball.vertices = v
        write(f"p86_step_{i}", [("part_0", np.asarray(ball.vertices), np.asarray(ball.vertex_normals), np.ones((len(v), 4)) * [0.9, 1, 1, 0], np.asarray(ball.faces))]) if i < 1 else None


def bird():
    def place(p):
        d = tube(p, [(0, 0.045, -0.05), (0, 0.055, 0.0), (0, 0.075, 0.04)], [0.016, 0.031, 0.020])
        d = join(d, sphere(p, (0, 0.092, 0.052), 0.020), k=0.01)
        d = np.minimum(d, tube(p, [(0, 0.09, 0.068), (0, 0.087, 0.090)], [0.007, 0.001]))
        return np.minimum(d, np.maximum(np.maximum(np.abs(p[:, 0]) - 0.012 - 0.1 * (-0.06 - p[:, 2]), np.abs(p[:, 1] - 0.045 + 0.2 * (p[:, 2] + 0.05)) - 0.003), np.maximum(p[:, 2] + 0.04, -0.125 - p[:, 2])))
    parts = [(carved(place, (-0.05, 0.01, -0.13), (0.05, 0.13, 0.1), 0.0045, 260), 0.0)]
    for side in (1, -1):
        w = leaf((side * 0.018, 0.072, 0.022), (side, 0.02, -0.42), (0, 1, 0), 0.15, 0.062, -0.1)
        parts.append((w, np.clip((np.abs(w.vertices[:, 0]) - 0.02) / 0.03, 0, 1)))
    finish("bird", parts)


MAKERS = {f.__name__: f for f in (griffin, lion, ox, eagle, man_wings, car, candlestick, fountain, arch, columns, ledges, bench, steps, bird)}

if __name__ == "__main__":
    for name in [a for a in sys.argv[1:] if not a.startswith("--")] or MAKERS:
        MAKERS[name]()
