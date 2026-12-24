#!/usr/bin/env python3
"""Makes the sleeping cat of the Julius Caesar floor's street, art/models/rome_street_cat.

It is curled up on y = 0, its nose toward +Z, with its tabby coat in the points' colors.
Rounded limbs melt into one skin.
Needs numpy, scipy, trimesh and fast-simplification.
"""
from pathlib import Path

import numpy as np
import trimesh

OUT = Path(__file__).resolve().parents[2] / "art/models/rome_street_cat/rome_street_cat.glb"


def turn(a, r, y):
    a = np.radians(a)
    return (np.sin(a) * r, y, np.cos(a) * r)


# Parts as (from, to, radius, radius). The back goes round from the rump to the shoulders,
# with the head laid over the hind feet and the tail drawn round the front.
def round_(a, c, r, y, fat):
    """A bent limb of short pieces, round the middle from angle `a` to `c`."""
    at = np.linspace(a, c, 9)
    f = lambda v, i: np.interp(i, np.linspace(0, 8, len(v)), v)
    return [(turn(at[i], f(r, i), f(y, i)), turn(at[i + 1], f(r, i + 1), f(y, i + 1)), f(fat, i), f(fat, i + 1)) for i in range(8)]


HEAD = np.array([-0.045, 0.082, 0.112])
FACE = np.array([0.34, -0.12, 0.93]) # The way the nose points.
FACE = FACE / np.linalg.norm(FACE)
SIDE = np.cross([0, 1, 0], FACE)
SIDE = SIDE / np.linalg.norm(SIDE)
CROWN = np.cross(FACE, SIDE)


def on_head(x, y, z):
    return tuple(HEAD + SIDE * x + CROWN * y + FACE * z)


BODY = round_(70, 305, [0.1, 0.105, 0.1], [0.068, 0.078, 0.07], [0.066, 0.076, 0.062]) + [
    (turn(92, 0.115, 0.06), turn(48, 0.125, 0.04), 0.062, 0.04), # Haunch
    (turn(40, 0.13, 0.022), turn(12, 0.13, 0.02), 0.021, 0.018), # Hind foot
    ((0, 0.03, 0), (0, 0.035, 0.03), 0.06, 0.05),
    (turn(-62, 0.105, 0.075), on_head(-0.004, -0.006, -0.03), 0.052, 0.042), # Neck
]
TAIL = round_(98, -52, [0.17, 0.184, 0.18], [0.03, 0.02, 0.018], [0.021, 0.019, 0.013])
SKULL = [
    (on_head(-0.012, 0, 0), on_head(0.012, 0, 0), 0.047, 0.047),
    (on_head(-0.012, -0.018, 0.03), on_head(0.012, -0.018, 0.03), 0.027, 0.027), # Cheeks
    (on_head(0, -0.014, 0.046), on_head(0, -0.016, 0.052), 0.019, 0.015), # Muzzle
] + [part for side in (-1, 1) for part in [ # Ears, wide at the root
    (on_head(side * 0.036, 0.022, -0.004), on_head(side * 0.047, 0.074, -0.008), 0.019, 0.003),
    (on_head(side * 0.02, 0.03, -0.004), on_head(side * 0.047, 0.074, -0.008), 0.016, 0.003)]]
PARTS = BODY + TAIL + SKULL


def distance(p, parts=PARTS, k=150.0):
    total = np.zeros(len(p))
    for a, b, r, r2 in parts:
        a, b = np.array(a), np.array(b)
        ab = b - a
        t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
        total += np.exp(-k * np.minimum(np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (r + (r2 - r) * t), 0.3))
    return -np.log(np.maximum(total, 1e-30)) / k


def skin(cell=0.0035):
    """The surface where the distance is nothing: one point in each cell it passes through."""
    low, count = np.array([-0.23, -0.02, -0.21]), np.ceil(np.array([0.45, 0.21, 0.44]) / cell).astype(int)
    grid = low + np.stack(np.meshgrid(*[np.arange(n) for n in count], indexing="ij"), -1) * cell
    d = np.maximum(distance(grid.reshape(-1, 3)).reshape(count), -grid[..., 1]) # Flat where it lies.
    corners = np.stack([d[i:count[0] - 1 + i, j:count[1] - 1 + j, k:count[2] - 1 + k] for i in (0, 1) for j in (0, 1) for k in (0, 1)], -1)
    name = np.full(count - 1, -1)
    crossed = (corners.min(-1) < 0) & (corners.max(-1) >= 0)
    name[crossed] = np.arange(crossed.sum())
    c, places = corners[crossed], np.array([(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)], float)
    points, many = np.zeros((len(c), 3)), np.zeros(len(c))
    for a in range(8):
        for b in range(a + 1, 8):
            if np.abs(places[a] - places[b]).sum() == 1:
                on = (c[:, a] < 0) != (c[:, b] < 0)
                t = c[on, a] / (c[on, a] - c[on, b])
                points[on] += places[a] + (places[b] - places[a]) * t[:, None]
                many[on] += 1
    points = low + (np.argwhere(crossed) + points / many[:, None]) * cell
    faces = []
    for axis in range(3):
        u, v = np.roll(np.arange(3), -axis)[1:]
        inside = np.moveaxis(d, axis, 0) < 0
        for flip in (False, True):
            on = (inside[:-1] & ~inside[1:]) if not flip else (~inside[:-1] & inside[1:])
            at = np.argwhere(on)
            e = np.empty_like(at)
            others = [x for x in range(3) if x != axis]
            e[:, axis], e[:, others[0]], e[:, others[1]] = at[:, 0], at[:, 1], at[:, 2]
            step = np.eye(3, dtype=int)
            q = [name[tuple((e - s).T)] for s in (step[u] * 0, step[u], step[u] + step[v], step[v])]
            q = q[::-1] if flip else q
            faces += [np.stack([q[0], q[1], q[2]], 1), np.stack([q[0], q[2], q[3]], 1)]
    return trimesh.Trimesh(points, np.concatenate(faces))


mesh = skin()
if mesh.volume < 0:
    mesh.invert()
trimesh.smoothing.filter_taubin(mesh, iterations=6)
mesh = mesh.simplify_quadric_decimation(face_count=9000)
mesh.fix_normals()
p = mesh.vertices
angle, out = np.degrees(np.arctan2(p[:, 0], p[:, 2])), np.hypot(p[:, 0], p[:, 2])
near = lambda parts: distance(p, parts)
head, tail = near(SKULL) < np.minimum(near(BODY), near(TAIL)), near(TAIL) < np.minimum(near(BODY), near(SKULL))
wave = lambda x: np.clip(np.sin(x) * 1.6 - 0.55, 0, 1)
stripe = wave(np.radians(angle) * 19 + 1.3 * np.sin(p[:, 1] * 55) + 0.8 * np.sin(angle * 0.09)) * np.clip((out - 0.045) / 0.05, 0, 1) * (0.65 + 0.35 * np.sin(angle * 0.21 + p[:, 1] * 40))
stripe = np.where(tail, wave(np.radians(angle) * 24), stripe)
on = (p - HEAD) @ np.stack([SIDE, CROWN, FACE], 1)
stripe = np.where(head, wave(on[:, 0] * 420 + 1.6) * (on[:, 1] > 0.02) * (on[:, 1] < 0.05) * 0.9, stripe)
fur, dark, pale = np.array([0.47, 0.37, 0.27]), np.array([0.16, 0.12, 0.09]), np.array([0.85, 0.79, 0.70])
color = fur + (dark - fur) * (stripe * 0.85)[:, None]
color = np.where((tail & (angle < -38))[:, None], dark, color)
muzzle = (head * np.exp(-(np.linalg.norm(on - [0, -0.022, 0.056], axis=1) / 0.027) ** 2))[:, None]
belly = np.clip(1 - p[:, 1] / 0.035, 0, 1)[:, None] * 0.45
color = color + (pale - color) * np.maximum(muzzle, belly * ~tail[:, None])
color = color + (np.array([0.55, 0.25, 0.22]) - color) * (head * np.exp(-(np.linalg.norm(on - [0, -0.006, 0.068], axis=1) / 0.0075) ** 2))[:, None]
ear = head * np.clip((on[:, 1] - 0.036) / 0.01, 0, 1) * (mesh.vertex_normals @ FACE > 0.3)
color = color + (np.array([0.62, 0.42, 0.36]) - color) * (ear * 0.7)[:, None]
for side in (-1, 1): # Shut eyes: two dark curves.
    d = np.abs(on[:, 1] - 0.004 - 14 * (on[:, 0] - side * 0.023) ** 2) / 0.0035 + (np.abs(on[:, 0] - side * 0.023) / 0.013) ** 4 + (on[:, 2] < 0.02) * 9
    color = color + (dark * 0.45 - color) * (head * np.exp(-d ** 2))[:, None]
color *= np.clip(distance(p + mesh.vertex_normals * 0.012) / 0.012, 0.35, 1)[:, None] # Darker in the folds.
rgba = np.concatenate([np.clip(color, 0, 1), np.ones((len(p), 1))], 1)
OUT.parent.mkdir(parents=True, exist_ok=True)
mesh.visual = trimesh.visual.ColorVisuals(mesh, vertex_colors=(rgba * 255).astype(np.uint8))
mesh.vertex_normals
OUT.write_bytes(trimesh.exchange.gltf.export_glb(trimesh.Scene(mesh), include_normals=True))
print(len(mesh.faces), mesh.bounds)
