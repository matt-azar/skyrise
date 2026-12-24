#!/usr/bin/env python3
"""Makes the sleeping cat of the Julius Caesar floor's street, art/models/rome_street_cat.

It is curled up on y = 0, its nose toward +Z, with its tabby coat in the points' colors.
Rounded limbs melt into one skin, found from outside along rays to the middle.
Needs numpy, trimesh and fast-simplification.
"""
from pathlib import Path

import numpy as np
import trimesh

OUT = Path(__file__).resolve().parents[2] / "art/models/rome_street_cat/rome_street_cat.glb"


def turn(a, r, y):
    a = np.radians(a)
    return (np.sin(a) * r, y, np.cos(a) * r)


# Parts as (from, to, radius, radius): the back goes round from the rump to the shoulders.
BACK = [(turn(a, 0.085, 0.072), turn(a + 32, 0.085, 0.074), 0.074 + 0.006 * np.sin(np.radians(a)), 0.074) for a in range(75, 290, 32)]
TAIL = [(turn(a, 0.158 + (a - 40) * 0.0, 0.022), turn(a - 22, 0.156, 0.022), 0.019, 0.018) for a in range(95, -40, -22)]
HEAD = (-0.062, 0.078, 0.098)
PARTS = BACK + TAIL + [
    ((0, 0.05, 0), (0, 0.06, -0.02), 0.075, 0.075),
    (turn(80, 0.1, 0.06), turn(60, 0.1, 0.045), 0.066, 0.045), # Haunch
    (turn(-75, 0.09, 0.07), HEAD, 0.055, 0.045), # Neck
    (HEAD, (HEAD[0] + 0.012, HEAD[1] - 0.004, HEAD[2] + 0.012), 0.05, 0.047),
    ((HEAD[0] + 0.018, HEAD[1] - 0.017, HEAD[2] + 0.04), (HEAD[0] + 0.022, HEAD[1] - 0.02, HEAD[2] + 0.05), 0.022, 0.016), # Muzzle
    ((HEAD[0] - 0.034, HEAD[1] + 0.034, HEAD[2] - 0.002), (HEAD[0] - 0.045, HEAD[1] + 0.066, HEAD[2] - 0.004), 0.02, 0.004), # Ears
    ((HEAD[0] + 0.026, HEAD[1] + 0.036, HEAD[2] - 0.008), (HEAD[0] + 0.036, HEAD[1] + 0.068, HEAD[2] - 0.012), 0.02, 0.004),
    ((-0.03, 0.02, 0.09), (0.045, 0.02, 0.118), 0.02, 0.019), # A paw under the chin
]


def distance(p, k=60.0):
    total = np.zeros(len(p))
    for a, b, r, r2 in PARTS:
        a, b = np.array(a), np.array(b)
        ab = b - a
        t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
        total += np.exp(-k * np.minimum(np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (r + (r2 - r) * t), 3))
    return -np.log(np.maximum(total, 1e-30)) / k


ball = trimesh.creation.icosphere(subdivisions=6)
way, middle = ball.vertices, np.array([0, 0.055, 0.0])
reach = np.full(len(way), 0.34)
for _ in range(90):
    reach = np.maximum(reach - np.maximum(distance(middle + way * reach[:, None]), 0) * 0.7, 0.01)
points = middle + way * reach[:, None]
points[:, 1] = np.maximum(points[:, 1], 0)
mesh = trimesh.Trimesh(points, ball.faces).simplify_quadric_decimation(face_count=6500)
p = mesh.vertices
angle, out = np.degrees(np.arctan2(p[:, 0], p[:, 2])), np.hypot(p[:, 0], p[:, 2])
stripe = np.clip(np.sin(angle / 360 * 2 * np.pi * 15 + 2.2 * np.sin(p[:, 1] * 60)) * 2.2 - 0.5, 0, 1)
head = np.exp(-(np.linalg.norm(p - HEAD, axis=1) / 0.062) ** 4)
stripe = stripe * (1 - head) + head * np.clip(np.sin((p[:, 0] - HEAD[0]) * 330) * 2 - 0.4, 0, 1) * (p[:, 1] > HEAD[1] + 0.02)
fur, dark, pale = np.array([0.50, 0.33, 0.18]), np.array([0.13, 0.085, 0.055]), np.array([0.82, 0.74, 0.62])
color = fur + (dark - fur) * (stripe * 0.8)[:, None]
muzzle = np.exp(-(np.linalg.norm(p - [HEAD[0] + 0.022, HEAD[1] - 0.026, HEAD[2] + 0.05], axis=1) / 0.026) ** 2)[:, None]
belly = np.clip(1 - p[:, 1] / 0.03, 0, 1)[:, None] * 0.4
color = color + (pale - color) * np.maximum(muzzle, belly)
nose = np.exp(-(np.linalg.norm(p - [HEAD[0] + 0.026, HEAD[1] - 0.012, HEAD[2] + 0.066], axis=1) / 0.007) ** 2)[:, None]
color = color + (np.array([0.45, 0.2, 0.17]) - color) * nose
for side in (-1, 1): # Shut eyes: two dark curves.
    eye = np.array([HEAD[0] + 0.014 + side * 0.023, HEAD[1] + 0.006, HEAD[2] + 0.054])
    d = np.abs(p[:, 1] - eye[1] + 90 * (p[:, 0] - eye[0]) ** 2) / 0.004 + (np.abs(p[:, 0] - eye[0]) / 0.013) ** 4 + (p[:, 2] < HEAD[2] + 0.02) * 9
    color = color + (dark * 0.5 - color) * np.exp(-d ** 2)[:, None]
low = np.clip(distance(p * 1.0 + mesh.vertex_normals * 0.012) / 0.012, 0.35, 1)[:, None] # Darker in the folds.
color *= low
rgba = np.concatenate([np.clip(color, 0, 1), np.ones((len(p), 1))], 1)
OUT.parent.mkdir(parents=True, exist_ok=True)
mesh.visual = trimesh.visual.ColorVisuals(mesh, vertex_colors=(rgba * 255).astype(np.uint8))
mesh.vertex_normals
OUT.write_bytes(trimesh.exchange.gltf.export_glb(trimesh.Scene(mesh), include_normals=True))
print(len(mesh.faces), mesh.bounds)
