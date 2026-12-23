#!/usr/bin/env python3
"""Sculpts the soft animals' bodies: distance fields, turned into light meshes.

  tools/aquarium/soft_shapes.py          Make all of them
  tools/aquarium/soft_shapes.py angler   Make one again

Needs numpy, scipy, scikit-image and fast-simplification. Writes
game/props/aquarium/soft_<name>.obj. Each point's color tells the shader what
it is: red is the part, green is how far it moves with the jaw or the fins.
"""
import sys
from pathlib import Path

import numpy as np
from fast_simplification import simplify
from scipy.ndimage import map_coordinates
from skimage.measure import marching_cubes

OUT = Path(__file__).resolve().parents[2] / "game/props/aquarium"


def ellipsoid(p, at, radii, turn=0.0):
    """`turn` tips it about x, in radians."""
    q = p - np.array(at)
    if turn:
        c, s = np.cos(turn), np.sin(turn)
        q = np.stack([q[..., 0], q[..., 1] * c - q[..., 2] * s, q[..., 1] * s + q[..., 2] * c], -1)
    r = np.array(radii)
    k0 = np.linalg.norm(q / r, axis=-1)
    k1 = np.linalg.norm(q / r ** 2, axis=-1)
    return k0 * (k0 - 1.0) / (k1 + 1e-9)


def bar(p, points, radii):
    """A round bar along a path, as thick as `radii` says at each point."""
    best = None
    for a, b, ra, rb in zip(points, points[1:], radii, radii[1:]):
        a, b = np.array(a), np.array(b)
        along = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        d = np.linalg.norm(p - (a + along[..., None] * (b - a)), axis=-1) - (ra + (rb - ra) * along)
        best = d if best is None else np.minimum(best, d)
    return best


def join(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def cut(a, b, k):
    return -join(-a, b, k)


def lumps(p, size, seed=0):
    rng = np.random.default_rng(seed)
    out = 0
    for _ in range(7):
        way = rng.normal(size=3)
        way /= np.linalg.norm(way)
        out = out + np.sin(p @ way * size * rng.uniform(0.7, 1.5) + rng.uniform(0, 6))
    return out / 7


def grid(low, high, step):
    axes = [np.arange(l, h + step, step) for l, h in zip(low, high)]
    return np.stack(np.meshgrid(*axes, indexing="ij"), -1).astype(np.float32)


def mesh(field, low, step, triangles):
    points, faces, _, _ = marching_cubes(field, 0.0)
    points, faces = simplify(points.astype(np.float32), faces.astype(np.int32), target_count=triangles)
    slope = np.gradient(field)
    normals = np.stack([map_coordinates(g, points.T, order=1, mode="nearest") for g in slope], -1)
    normals /= np.linalg.norm(normals, axis=1, keepdims=True) + 1e-9
    return points * step + np.array(low), normals, faces


def spikes(roots, ways, lengths, wide, sides=5):
    points, normals, faces = [], [], []
    for root, way, long in zip(roots, ways, lengths):
        way = np.array(way) / np.linalg.norm(way)
        a = np.cross(way, [0.3, 0.9, 0.2])
        a /= np.linalg.norm(a)
        b = np.cross(way, a)
        first = len(points)
        for i in range(sides):
            out = a * np.cos(2 * np.pi * i / sides) + b * np.sin(2 * np.pi * i / sides)
            points.append(np.array(root) + out * wide * (0.5 + long * 14))
            normals.append(out)
        points.append(np.array(root) + way * long)
        normals.append(way)
        for i in range(sides):
            faces.append([first + i, first + (i + 1) % sides, first + sides])
    return np.array(points), np.array(normals), np.array(faces)


def write(name, parts):
    """`parts` are (points, normals, faces, colors)."""
    lines = [f"# Made by tools/aquarium/soft_shapes.py\no {name}"]
    lines += [f"v {p[0]:.4f} {p[1]:.4f} {p[2]:.4f} {c[0]:.2f} {c[1]:.2f} {c[2]:.2f}" for q in parts for p, c in zip(q[0], q[3])]
    lines += [f"vn {n[0]:.2f} {n[1]:.2f} {n[2]:.2f}" for q in parts for n in q[1]]
    start = 1
    count = 0
    for points, normals, faces, _ in parts:
        corner = points[faces]
        out = np.cross(corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0])
        flip = np.einsum("ij,ij->i", out, normals[faces].sum(1)) < 0
        faces = np.where(flip[:, None], faces[:, ::-1], faces) + start
        lines += [f"f {a}//{a} {b}//{b} {c}//{c}" for a, b, c in faces]
        start += len(points)
        count += len(faces)
    (OUT / f"soft_{name}.obj").write_text("\n".join(lines) + "\n")
    print("made", name, count, "triangles")


def octopus():
    """The mouth is at the origin facing down; she looks along +z."""
    low, high, step = (-0.24, -0.09, -0.64), (0.24, 0.42, 0.2), 0.0085
    p = grid(low, high, step)
    d = ellipsoid(p, (0, 0.215, -0.29), (0.165, 0.135, 0.255), -0.22)
    d = join(d, ellipsoid(p, (0, 0.2, -0.47), (0.115, 0.095, 0.11)), 0.08)
    d = join(d, ellipsoid(p, (0, 0.135, -0.045), (0.098, 0.105, 0.115)), 0.045)
    d = join(d, ellipsoid(p, (0, 0.03, 0.0), (0.115, 0.06, 0.115)), 0.05)
    for side in (-1, 1):
        d = join(d, ellipsoid(p, (side * 0.088, 0.185, -0.012), (0.05, 0.056, 0.062)), 0.03)  # The eyes' mounds.
        d = join(d, bar(p, [(side * 0.075, 0.245, -0.03), (side * 0.088, 0.268, -0.045)], [0.016, 0.004]), 0.014)
        d = cut(d, ellipsoid(p, (side * 0.155, 0.188, 0.004), (0.036, 0.034, 0.038)), 0.012)
        d = cut(d, ellipsoid(p, (side * 0.13, 0.10, -0.15), (0.02, 0.055, 0.018), 0.5), 0.02)  # Gills.
    d = join(d, bar(p, [(0.05, 0.075, -0.13), (0.105, 0.05, -0.1), (0.125, 0.045, -0.045)], [0.032, 0.026, 0.022]), 0.02)  # Siphon.
    d = d + lumps(p, 46) * 0.0035
    points, normals, faces = mesh(d, low, step, 5200)
    write("octopus", [(points, normals, faces, np.zeros((len(points), 3)))])


def angler():
    """Looks along +z. Red: 0 skin, 0.5 inside the mouth, 1 teeth. Green: jaw."""
    low, high, step = (-0.2, -0.22, -0.32), (0.2, 0.27, 0.27), 0.0066
    p = grid(low, high, step)
    d = ellipsoid(p, (0, 0.0, -0.02), (0.125, 0.15, 0.165), 0.1)
    d = join(d, bar(p, [(0, 0.0, -0.12), (0, 0.005, -0.21), (0, 0.01, -0.25)], [0.085, 0.04, 0.028]), 0.05)
    fan = np.maximum(ellipsoid(p, (0, 0.015, -0.27), (0.03, 0.095, 0.05)), np.abs(p[..., 0]) - 0.004)
    d = join(d, fan, 0.012)
    back = np.maximum(ellipsoid(p, (0, 0.13, -0.13), (0.03, 0.075, 0.07)), np.abs(p[..., 0]) - 0.004)
    d = join(d, back, 0.012)
    under = np.maximum(ellipsoid(p, (0, -0.11, -0.16), (0.03, 0.06, 0.045)), np.abs(p[..., 0]) - 0.004)
    d = join(d, under, 0.012)
    for side in (-1, 1):
        fin = np.maximum(ellipsoid(p, (side * 0.145, -0.03, -0.05), (0.05, 0.045, 0.03)), np.abs(p[..., 2] + 0.05 + 0.3 * (np.abs(p[..., 0]) - 0.11)) - 0.004)
        d = join(d, fin, 0.012)
    d = cut(d, ellipsoid(p, (0, 0.035, 0.125), (0.098, 0.085, 0.13), -0.5), 0.015)
    lip = lambda t: (0.112 * np.sin(t), 0.095 + 0.03 * np.cos(t), 0.02 + 0.118 * np.cos(t))
    jaw = lambda t: (0.12 * np.sin(t), -0.045 + 0.012 * np.cos(t), 0.035 + 0.165 * np.cos(t))
    turns = np.linspace(-1.5, 1.5, 15)
    d = join(d, bar(p, [lip(t) for t in turns], [0.018] * 15), 0.02)
    lower = bar(p, [jaw(t) for t in turns], [0.022] * 15)
    pouch = np.abs(ellipsoid(p, (0, -0.03, 0.03), (0.125, 0.105, 0.17))) - 0.008
    lower = join(lower, np.maximum(pouch, p[..., 1] + 0.035), 0.02)
    d = join(d, lower, 0.018)
    d = join(d, bar(p, [(0, 0.14, 0.03), (0, 0.175, 0.055)], [0.022, 0.008]), 0.02)  # Where the lure grows.
    for side in (-1, 1):
        d = join(d, ellipsoid(p, (side * 0.072, 0.125, 0.045), (0.022, 0.022, 0.022)), 0.015)
    d = d + lumps(p, 75, 3) * 0.003 + lumps(p, 160, 4) * 0.0012
    points, normals, faces = mesh(d, low, step, 6500)
    weight = np.clip((0.02 - points[:, 1]) / 0.05, 0, 1) * np.clip((points[:, 2] + 0.03) / 0.08, 0, 1)
    mouth = ellipsoid(points, (0, 0.03, 0.09), (0.103, 0.092, 0.13), -0.5) < 0.004
    colors = np.stack([mouth * 0.5, weight, points[:, 0] * 0], -1)
    rng = np.random.default_rng(5)
    roots, ways, lengths, jaws = [], [], [], []
    for path, up, many in [(lip, -1, 17), (jaw, 1, 19)]:
        for i, t in enumerate(np.linspace(-1.25, 1.25, many)):
            t += rng.uniform(-0.04, 0.04)
            at = np.array(path(t)) + [0, up * 0.01, 0]
            roots.append(at)
            ways.append((-0.32 * np.sin(t), up, -0.38 * np.cos(t)))
            lengths.append((0.03 + 0.045 * rng.random() ** 1.5) * (1.15 if i % 3 == 0 else 0.7))
            jaws.append(1.0 if up > 0 else 0.0)
    tp, tn, tf = spikes(roots, ways, lengths, 0.0042)
    tc = np.stack([np.ones(len(tp)), np.repeat(jaws, 6), np.zeros(len(tp))], -1)
    write("angler", [(points, normals, faces, colors), (tp, tn, tf, tc)])


def vampire():
    """Mantle and head, arms toward +z. Green: how far a point moves with the fins."""
    low, high, step = (-0.2, -0.13, -0.24), (0.2, 0.13, 0.08), 0.0062
    p = grid(low, high, step)
    d = ellipsoid(p, (0, 0, -0.105), (0.078, 0.072, 0.115))
    d = join(d, ellipsoid(p, (0, 0, 0.0), (0.07, 0.066, 0.06)), 0.04)
    for side in (-1, 1):
        d = join(d, ellipsoid(p, (side * 0.055, 0.012, 0.008), (0.03, 0.032, 0.03)), 0.015)
        d = cut(d, ellipsoid(p, (side * 0.098, 0.014, 0.014), (0.024, 0.024, 0.024)), 0.006)
        fin = np.maximum(ellipsoid(p, (side * 0.115, 0.012, -0.135), (0.065, 0.05, 0.042)), np.abs(p[..., 1] - 0.012) - 0.0055)
        d = join(d, fin, 0.014)
    points, normals, faces = mesh(d, low, step, 2600)
    weight = np.clip((np.abs(points[:, 0]) - 0.075) / 0.09, 0, 1) * (points[:, 2] < -0.07)
    write("vampire", [(points, normals, faces, np.stack([weight * 0, weight, weight * 0], -1))])


if __name__ == "__main__":
    for made in (octopus, angler, vampire):
        if len(sys.argv) < 2 or made.__name__ in sys.argv[1:]:
            made()
