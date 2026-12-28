#!/usr/bin/env python3
"""The three-headed hound of B12: a scan of a real stone hound, whose head is set on it twice more.

  tools/inferno/b12_hound.py [SCAN.glb]     Writes art/models/inferno_b12_hound/hound.glb

The scan is "The hound of Alcibiades" by danielpett, CC0, one of a pair at Ascott House, Bedfordshire
(https://sketchfab.com/3d-models/21cb14e2560048d1be5a26f2cfda7800). It is fetched from Objaverse
unless a file is given. The hound looks to +Z and stands on its own plinth, 2.5 m tall in all. The points'
red is how open a place is, for the polish and the dirt. Needs bpy, scipy, scikit-image and fast_simplification.
"""
import sys
import tempfile
import urllib.request
from pathlib import Path

import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
SCAN = "https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/000-079/21cb14e2560048d1be5a26f2cfda7800.glb"
CELL = 0.03 # In the scan's own units, of which 8.35 are its height.
TALL = 2.5
FACES = 46000


def scan(path):
    """The scan's points and triangles, with its plinth level and square to the axes."""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(path))
    points, faces, count = [], [], 0
    for thing in bpy.context.scene.objects:
        if thing.type != "MESH":
            continue
        mesh = thing.data
        mesh.calc_loop_triangles()
        v, f = np.empty(len(mesh.vertices) * 3), np.empty(len(mesh.loop_triangles) * 3, int)
        mesh.vertices.foreach_get("co", v)
        mesh.loop_triangles.foreach_get("vertices", f)
        to = np.array(thing.matrix_world)
        points.append(v.reshape(-1, 3) @ to[:3, :3].T + to[:3, 3])
        faces.append(f.reshape(-1, 3) + count)
        count += len(points[-1])
    v, f = np.concatenate(points)[:, [0, 2, 1]] * [1, 1, -1], np.concatenate(faces)
    _, first, same = np.unique(np.round(v, 4), axis=0, return_index=True, return_inverse=True)
    v, f = v[first], same.ravel()[f]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    # How it stood in the scan, found from the top and the sides of its plinth.
    up, middle, around = np.array([0.05591704, 0.99795203, 0.03106496]), None, np.radians(38.38388554820058)
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    area = np.linalg.norm(n, axis=1)
    n /= area[:, None] + 1e-12
    at = v[f].mean(1)
    axis, c = np.cross(up, [0, 1, 0]), up[1]
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    level = np.eye(3) + k + k @ k / (1 + c)
    cos, sin = np.cos(around), np.sin(around)
    v = v @ level.T @ np.array([[cos, 0, sin], [0, 1, 0], [-sin, 0, cos]]).T
    n = n @ level.T
    low = v[:, 1].min()
    top = (n[:, 1] > 0.97) & (v[f].mean(1)[:, 1] < low + 1.0) & (v[f].mean(1)[:, 1] > low + 0.3)
    v -= [(v[:, 0].min() + v[:, 0].max()) / 2, np.average(v[f].mean(1)[top, 1], weights=area[top]), 0]
    v[:, 2] -= (v[:, 2].min() + v[:, 2].max()) / 2 # The middle of its plinth.
    return v, f


def distances(v, f, low, count):
    """How far each point of a grid is from the surface, negative inside."""
    n = np.zeros_like(v)
    flat = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    for i in range(3):
        np.add.at(n, f[:, i], flat)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    grid = np.stack(np.meshgrid(*[low[i] + np.arange(count[i]) * CELL for i in range(3)], indexing="ij"), -1).astype(np.float32)
    seen = np.zeros(count, bool)
    seen[tuple(np.round((v - low) / CELL).astype(int).T)] = True
    near = distance_transform_edt(~seen) < 3.5
    q = grid[near]
    far, who = cKDTree(v).query(q, k=6, workers=-1)
    weight = 1 / (far + 0.004) ** 2
    d = (((q[:, None] - v[who]) * n[who]).sum(-1) * weight).sum(1) / weight.sum(1)
    # Farther off, a point is on the same side as the nearest one that was measured. The scan has holes, so it can't be filled.
    result = np.zeros(count, np.float32)
    result[near] = np.where(np.abs(d) < 2 * CELL, d, np.sign(d) * far[:, 0])
    away, nearest = distance_transform_edt(~near, return_indices=True)
    side = result[tuple(nearest)]
    result = np.where(near, result, side + np.sign(side) * away.astype(np.float32) * CELL)
    return result, grid


def turn(x, y, z):
    x, y, z = np.radians([x, y, z])
    a = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    b = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    c = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return b @ c @ a


def join(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k / 4


def main(path):
    from skimage.measure import marching_cubes
    import fast_simplification
    v, f = scan(path)
    low, high = v.min(0) - [1.6, 0.2, 0.3], v.max(0) + [1.6, 0.25, 0.3]
    count = np.ceil((high - low) / CELL).astype(int) + 1
    one, grid = distances(v, f, low, count)
    # The plinth is made whole again underneath.
    size = np.array([v[:, 0].max() - 0.06, 0.24, v[:, 2].max() - 0.1])
    q = np.abs(grid - [0, v[:, 1].min() + 0.26, 0]) - size
    one = np.minimum(one, np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0))
    beyond = np.maximum(np.abs(grid[..., 0]) - size[0] - 0.04, np.abs(grid[..., 2]) - size[2] - 0.08)
    one = np.where(grid[..., 1] < 0.02, np.maximum(one, beyond), one) # Crumbs of the ground it was scanned on.
    one = np.maximum(one, v[:, 1].min() + 0.12 - grid[..., 1])
    whole = one.copy()
    root = np.array([-0.87, 3.75, 0.75]) # Between the shoulders, where all three necks start.
    for side, how, forward, mirror in ((-1, turn(14, -8, 42), 0.25, False), (1, turn(20, 14, -44), 0.35, True)):
        # Back from where the new head is to where it is on the scan.
        p = (grid - root - [0, -0.05, forward]) @ how
        if mirror: # The middle of the neck stays where it is.
            p = p * np.array([-1, 1, 1], np.float32)
        p = p + root
        head = map_coordinates(one, ((p - low) / CELL).reshape(-1, 3).T, order=1, mode="constant", cval=3.0).reshape(count)
        head = head + 0.3 * np.clip(4.45 - p[..., 1], 0, None) ** 1.4 # Only neck and head. The neck grows thin where it goes into the shoulders.
        head = -join(-head, p[..., 1] - 3.45, 0.3)
        meet = np.clip(1 - np.maximum(np.abs(whole), np.abs(head)) / 0.3, 0, 1) # Where the two skins meet, they are run together.
        meet = np.clip(gaussian_filter(meet, 3) * 3.5, 0, 1) * np.clip((5.0 - grid[..., 1]) / 0.4, 0, 1)
        whole = join(whole, head, 0.4)
        whole = whole * (1 - meet) + gaussian_filter(whole, 3.5) * meet
    whole = np.where(np.abs(whole) < 4 * CELL, gaussian_filter(whole, 0.7), whole)
    v, f, _, _ = marching_cubes(whole, 0.0)
    v = v * CELL + low
    a, b, c = (v[f[:, i]] for i in range(3))
    parts = _biggest(v, f)
    f = parts
    field = lambda p: map_coordinates(whole, ((p - low) / CELL).T, order=1, mode="nearest")
    v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_reduction=1 - FACES / len(f), agg=3)
    n = np.column_stack([field(v + e) - field(v - e) for e in np.eye(3) * CELL * 0.8])
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    a, b, c = (v[f[:, i]] for i in range(3))
    if (np.cross(b - a, c - a) * n[f[:, 0]]).sum(1).mean() < 0:
        f = f[:, ::-1]
    open_ = np.ones(len(v))
    for far, amount in ((0.05, 0.22), (0.12, 0.24), (0.3, 0.24), (0.8, 0.24)):
        open_ -= amount * np.clip(1 - field(v + n * far) / far, 0, 1)
    scale = TALL / (v[:, 1].max() - v[:, 1].min())
    v = (v - [0, v[:, 1].min(), 0]) * scale
    np.savez("/tmp/b12_hound.npz", v=v, f=f)
    write(ROOT / "art/models/inferno_b12_hound/hound.glb", v, n, np.clip(open_, 0.03, 1), f)
    print(len(f), "triangles", v.min(0).round(2), v.max(0).round(2))


def _biggest(v, f):
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    links = coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (len(v), len(v)))
    _, which = connected_components(links, directed=False)
    size = np.bincount(which[f[:, 0]])
    return f[which[f[:, 0]] == size.argmax()]


def write(path, v, n, open_, f):
    import json
    import struct
    path.parent.mkdir(parents=True, exist_ok=True)
    color = np.ones((len(v), 4), np.float32)
    color[:, 0] = color[:, 1] = color[:, 2] = open_
    data = [v.astype(np.float32), n.astype(np.float32), color, f.astype(np.uint32).reshape(-1)]
    kinds = [("VEC3", 5126, 34962), ("VEC3", 5126, 34962), ("VEC4", 5126, 34962), ("SCALAR", 5125, 34963)]
    views, accessors, blob = [], [], b""
    for part, (kind, number, target) in zip(data, kinds):
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": part.nbytes, "target": target})
        accessors.append({"bufferView": len(views) - 1, "componentType": number, "count": len(part), "type": kind})
        blob += part.tobytes()
    accessors[0] |= {"min": v.min(0).tolist(), "max": v.max(0).tolist()}
    head = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "Hound"}],
            "meshes": [{"name": "Hound", "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3, "material": 0}]}],
            "materials": [{"name": "inferno_b12_hound", "pbrMetallicRoughness": {"baseColorFactor": [0.03, 0.03, 0.033, 1], "metallicFactor": 0.0, "roughnessFactor": 0.3}}],
            "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": accessors}
    text = json.dumps(head).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)


if __name__ == "__main__":
    if len(sys.argv) > 1:
        main(sys.argv[1])
    else:
        with tempfile.TemporaryDirectory() as folder:
            urllib.request.urlretrieve(SCAN, folder + "/scan.glb")
            main(folder + "/scan.glb")
