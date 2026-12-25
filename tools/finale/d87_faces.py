#!/usr/bin/env python3
"""Presses the veiled women of tools/finale/figures/d87.py into one sheet of reliefs for the Moon's shell,
art/textures/finale_faces/d87.png: normal in red and green, height in blue, and in alpha where the relief is.

  tools/finale/figures.py d87_piccarda ... && tools/finale/d87_faces.py

The big models are only needed for this and are deleted afterward, unless --keep is given.
"""
import sys
from pathlib import Path

import numba
import numpy as np
import trimesh
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, grey_closing

ROOT = Path(__file__).resolve().parents[2]
NAMES = ["d87_piccarda", "d87_constance", "d87_veiled_a", "d87_veiled_b", "d87_veiled_c", "d87_veiled_d"] # In rows of three. Also in d87_scene.gd.
SIZE, FINE, HIGH = 768, 2, 0.52 # Dots, how much finer it is drawn first, and how many meters are seen.


@numba.njit(cache=True)
def draw(points, normals, faces, size, depth, out):
    for f in range(len(faces)):
        a, b, c = points[faces[f, 0]], points[faces[f, 1]], points[faces[f, 2]]
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-9:
            continue
        for y in range(max(int(min(a[1], b[1], c[1])), 0), min(int(max(a[1], b[1], c[1])) + 2, size)):
            for x in range(max(int(min(a[0], b[0], c[0])), 0), min(int(max(a[0], b[0], c[0])) + 2, size)):
                u = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
                v = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
                if u < 0 or v < 0 or u + v > 1:
                    continue
                z = a[2] * (1 - u - v) + b[2] * u + c[2] * v
                if z > depth[y, x]:
                    depth[y, x] = z
                    for i in range(3):
                        out[y, x, i] = normals[faces[f, 0], i] * (1 - u - v) + normals[faces[f, 1], i] * u + normals[faces[f, 2], i] * v


def relief(name):
    mesh = trimesh.load(ROOT / f"art/models/finale_figures/{name}.glb", force="mesh", process=False)
    v, n = np.array(mesh.vertices), np.array(mesh.vertex_normals)
    size = SIZE * FINE
    head = v[v[:, 1] > v[:, 1].max() - 0.24]
    middle = (head[:, 0].min() + head[:, 0].max()) / 2
    scale = size / HIGH
    points = np.column_stack([size / 2 + (v[:, 0] - middle) * scale, (v[:, 1].max() + 0.05 - v[:, 1]) * scale, v[:, 2]])
    depth, out = np.full((size, size), -9.0), np.zeros((size, size, 3))
    draw(points, n, np.array(mesh.faces, np.int64), size, depth, out)
    out[out[:, :, 2] < 0] *= -1
    front = head[:, 2].max()
    back = front - 0.27
    there = depth > back - 0.02
    height = np.clip((depth - back) / (front - back), 0, 1)
    # Small gaps between the linen and the face are closed.
    inside = gaussian_filter(there.astype(float), 14) > 0.5
    near = distance_transform_edt(~there, return_distances=False, return_indices=True)
    height = np.where(there, height, np.where(inside, height[near[0], near[1]] * 0.75, 0))
    closed = grey_closing(height, 95)
    gap = (closed - height > 0.1) & inside
    height = np.where(gap, gaussian_filter(closed, 6) * 0.94, height)
    out = np.where((there & ~gap)[:, :, None], out, [0, 0, 1])
    out = np.stack([gaussian_filter(out[:, :, i], 1.6) for i in range(3)], -1)
    out /= np.maximum(np.linalg.norm(out, axis=2, keepdims=True), 1e-6)
    height = gaussian_filter(height, 2.0)
    # Past the outline it slopes away, so that only the mask ends the relief.
    far, near = distance_transform_edt(~(there | inside), return_indices=True)
    past = gaussian_filter(height[near[0], near[1]] * np.clip(1 - far / 420, 0, 1), 12)
    height = np.where(far > 0, past, height)
    mask = gaussian_filter((there | inside).astype(float), 9)
    y, x = np.mgrid[0:size, 0:size] / size
    fade = np.clip((1 - y) / 0.42, 0, 1) * np.clip(np.minimum(x, 1 - x) / 0.2, 0, 1) * np.clip(y / 0.04, 0, 1)
    fade = fade * fade * (3 - 2 * fade)
    sheet = np.dstack([out[:, :, 0] * 0.5 + 0.5, out[:, :, 1] * 0.5 + 0.5, height * fade, np.clip(mask * 1.6 - 0.45, 0, 1) * fade])
    return sheet.reshape(SIZE, FINE, SIZE, FINE, 4).mean((1, 3))


if __name__ == "__main__":
    tiles = [relief(name) for name in NAMES]
    sheet = np.vstack([np.hstack(tiles[:3]), np.hstack(tiles[3:])])
    path = ROOT / "art/textures/finale_faces/d87.png"
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.round(np.clip(sheet, 0, 1) * 255).astype(np.uint8), "RGBA").save(path)
    if "--keep" not in sys.argv:
        for name in NAMES:
            for file in (ROOT / "art/models/finale_figures").glob(name + ".glb*"):
                file.unlink()
    print(path, path.stat().st_size // 1024, "KB")
