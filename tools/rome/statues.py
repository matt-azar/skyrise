#!/usr/bin/env python3
"""Drapes cloth over simple figures to make the veiled statues of the Julius Caesar floor.

  tools/rome/statues.py            All of them, into art/models/rome_<name>/
  tools/rome/statues.py orator     Only one

Needs numpy, trimesh and fast-simplification. Every figure stands on y = 0, faces +Z and is
life size. The folds are darkened in the points' colors, so no texture is needed.
"""
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
import trimesh
from scipy.interpolate import LinearNDInterpolator, NearestNDInterpolator
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
MARBLE, CRIMSON = (0.50, 0.465, 0.41), (0.25, 0.02, 0.025)


def capsule(a, b, r, r2=None):
    return np.array(a, float), np.array(b, float), r, r if r2 is None else r2


HEAD = lambda x=0.0, y=1.62, z=0.0: capsule((x, y - 0.03, z), (x, y + 0.06, z + 0.015), 0.085, 0.1)
NOSE = lambda x=0.0, y=1.62, z=0.0: capsule((x, y + 0.03, z + 0.1), (x, y - 0.02, z + 0.125), 0.012, 0.018)
CHIN = lambda x=0.0, y=1.62, z=0.0: capsule((x, y - 0.075, z + 0.07), (x, y - 0.075, z + 0.075), 0.03)
TRUNK = [capsule((-0.13, 1.4, 0), (0.13, 1.4, 0), 0.085), capsule((0, 1.3, 0.02), (0, 1.0, 0.01), 0.16, 0.13), capsule((-0.06, 0.92, 0), (0.06, 0.92, 0), 0.14),
         capsule((0, 1.42, 0), (0, 1.55, 0.01), 0.055)]
LEGS = [capsule((-0.09, 0.85, 0), (-0.11, 0.05, -0.02), 0.09, 0.055), capsule((0.09, 0.85, 0), (0.13, 0.5, 0.1), 0.09, 0.07), capsule((0.13, 0.5, 0.1), (0.15, 0.05, 0.02), 0.07, 0.05)]
FACE = [HEAD(), NOSE(), CHIN()]
ARM = lambda s, e, w: [capsule((0.18 * s, 1.4, 0), e, 0.055, 0.045), capsule(e, w, 0.045, 0.035), capsule(w, tuple(np.array(w) + (np.array(w) - np.array(e)) / np.linalg.norm(np.array(w) - np.array(e)) * 0.14), 0.035, 0.02)]
SEAT = [capsule((-0.11, 0.52, 0.0), (-0.14, 0.52, 0.42), 0.09, 0.07), capsule((0.11, 0.52, 0.0), (0.16, 0.52, 0.42), 0.09, 0.07),
        capsule((-0.14, 0.5, 0.44), (-0.14, 0.05, 0.4), 0.065, 0.05), capsule((0.16, 0.5, 0.44), (0.2, 0.05, 0.5), 0.065, 0.05)]
DOWN = lambda parts, d: [(a - [0, d, 0], b - [0, d, 0], r, q) for a, b, r, q in parts]

# name: parts under the cloth, cloth shape ("disc" radius or "sheet" width and length), its middle, color, triangles
FIGURES = {
    "standing": (TRUNK + LEGS + FACE + ARM(-1, (-0.27, 1.12, 0.02), (-0.16, 1.02, 0.24)) + ARM(1, (0.28, 1.12, -0.02), (0.27, 0.87, 0.08)), ("disc", 1.72), (0, 0), MARBLE, 9000),
    "orator": (TRUNK + LEGS + FACE + ARM(-1, (-0.27, 1.12, 0.02), (-0.14, 1.05, 0.22)) + ARM(1, (0.42, 1.36, 0.16), (0.62, 1.52, 0.34)), ("disc", 1.78), (0.08, 0.04), MARBLE, 10000),
    "grieving": (TRUNK + LEGS + [HEAD(0, 1.58, 0.1), NOSE(0, 1.56, 0.1)] + ARM(-1, (-0.25, 1.16, 0.18), (-0.05, 1.42, 0.27)) + ARM(1, (0.25, 1.16, 0.18), (0.05, 1.42, 0.27)), ("disc", 1.7), (0, 0.04), MARBLE, 9000),
    "seated": (DOWN(TRUNK, 0.36) + DOWN(FACE, 0.36) + SEAT + [capsule((-0.19, 1.04, 0), (-0.29, 0.78, 0.08), 0.055, 0.045), capsule((-0.29, 0.78, 0.08), (-0.24, 0.66, 0.36), 0.045, 0.035),
                capsule((0.19, 1.04, 0), (0.31, 0.8, 0.1), 0.055, 0.045), capsule((0.31, 0.8, 0.1), (0.28, 0.68, 0.4), 0.045, 0.035)], ("disc", 1.62), (0, 0.1), MARBLE, 9000),
    "bust": (DOWN(TRUNK[:2] + TRUNK[3:], 1.18) + DOWN(FACE, 1.18), ("disc", 0.66), (0, 0), MARBLE, 5000),
    # Caesar on the bier: on his back, head at -Z, one hand slipped over the edge.
    "bier": ([capsule((0, 0.1, -0.86), (0, 0.11, -0.78), 0.095, 0.085), capsule((0, 0.205, -0.82), (0, 0.2, -0.79), 0.014, 0.018), capsule((-0.13, 0.1, -0.52), (0.13, 0.1, -0.52), 0.085), capsule((0, 0.11, -0.4), (0, 0.1, 0), 0.15, 0.12),
              capsule((-0.08, 0.09, 0.05), (-0.1, 0.07, 0.8), 0.09, 0.05), capsule((0.08, 0.09, 0.05), (0.1, 0.07, 0.8), 0.09, 0.05), capsule((-0.1, 0.12, 0.84), (-0.1, 0.2, 0.86), 0.04), capsule((0.1, 0.12, 0.84), (0.1, 0.2, 0.86), 0.04),
              capsule((-0.2, 0.1, -0.5), (-0.26, 0.09, -0.2), 0.05), capsule((-0.26, 0.09, -0.2), (-0.1, 0.2, 0.0), 0.045), capsule((0.2, 0.1, -0.5), (0.27, 0.09, -0.2), 0.05), capsule((0.27, 0.09, -0.2), (0.1, 0.2, -0.02), 0.045)],
             ("sheet", 1.5, 2.3), (0, 0), CRIMSON, 9000),
}


def distance(p, parts):
    """How far points are from the body, rounded where its parts meet, and the way out."""
    total, way = np.zeros(len(p)), np.zeros_like(p)
    k = 45.0
    near = np.full(len(p), 9.0)
    found = []
    for a, b, r, r2 in parts:
        ab = b - a
        t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-9), 0, 1)
        d = p - (a + t[:, None] * ab)
        length = np.sqrt((d * d).sum(1)) + 1e-9
        gap = length - (r + (r2 - r) * t)
        found.append((gap, d / length[:, None]))
        near = np.minimum(near, gap)
    for gap, out in found:
        w = np.exp(-k * np.minimum(gap - near, 1.0))
        total += w
        way += w[:, None] * out
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
    return near - np.log(total) / k, way


def settle(name, across, steps, rounds, before=None):
    """Lets a cloth `across` points wide fall. It starts from a coarser one, if there is one: a fine
    cloth on its own stretches like rubber, because every point only feels the ones beside it."""
    parts, cloth, middle, _color, _faces = FIGURES[name]
    size = (cloth[1] * 2, cloth[1] * 2) if cloth[0] == "disc" else cloth[1:]
    step = max(size) / across
    nx, nz = (round(s / step) + 1 for s in size)
    gx, gz = np.meshgrid(np.arange(nx) * step - size[0] / 2, np.arange(nz) * step - size[1] / 2, indexing="ij")
    keep = (np.hypot(gx, gz) <= cloth[1]) if cloth[0] == "disc" else np.ones_like(gx, bool)
    ids = -np.ones((nx, nz), int)
    ids[keep] = np.arange(keep.sum())
    flat = np.stack([gx[keep], gz[keep]], 1)
    if before is None:
        top = max(max(a[1] + r, b[1] + q) for a, b, r, q in parts)
        p = np.stack([flat[:, 0] + middle[0], np.full(len(flat), top + 0.03), flat[:, 1] + middle[1]], 1)
        p[:, 1] += 0.03 * np.sin(np.arctan2(flat[:, 1], flat[:, 0]) * 9 + 1.3) * np.hypot(*flat.T)
    else:
        p = LinearNDInterpolator(before[0], before[1])(flat)
        gone = np.isnan(p[:, 0])
        p[gone] = NearestNDInterpolator(before[0], before[1])(flat[gone])
        p += np.random.default_rng(len(name)).normal(0, 0.0006, p.shape)
    links = []
    for dx, dz, stiff in ((1, 0, 1), (0, 1, 1), (1, 1, 0.5), (1, -1, 0.5), (2, 0, 0.1), (0, 2, 0.1)):
        i, j = np.meshgrid(np.arange(nx), np.arange(nz), indexing="ij")
        ok = (i + dx < nx) & (j + dz < nz) & (j + dz >= 0)
        i, j = i[ok], j[ok]
        ok = (ids[i, j] >= 0) & (ids[i + dx, j + dz] >= 0)
        i, j = i[ok], j[ok]
        turn = (i // dx if dx else j // dz) % 2
        for half in (0, 1):
            m = turn == half
            links.append((ids[i[m], j[m]], ids[i[m] + dx, j[m] + dz], step * np.hypot(dx, dz), stiff))
    old, pull = p.copy(), 9.8 / 160 ** 2
    held = np.hypot(*flat.T) < (0.075 if cloth[0] == "disc" else 0) # The crown of the head keeps its cloth.
    if before is None and held.any():
        p[~held, 1] -= (np.hypot(*flat[~held].T) - 0.075) * 0.35
    crown = p[held].copy()
    for n in range(steps):
        move = (p - old) * (0.955 if before is None else 0.9)
        old = p.copy()
        p = p + move
        p[:, 1] -= pull
        for turn in range(rounds):
            for i, j, rest, stiff in links:
                d = p[j] - p[i]
                length = np.sqrt((d * d).sum(1)) + 1e-9
                push = (0.5 * stiff * (length - rest) / length)[:, None] * d
                p[i] += push
                p[j] -= push
            if turn % 3 == 2: # The body holds the cloth up while it pulls itself straight.
                gap, out = distance(p, parts)
                inside = gap < 0.008
                p[inside] += out[inside] * (0.008 - gap[inside])[:, None]
                p[held] = crown
        old[inside] += (p[inside] - old[inside]) * 0.8 # And grips it.
        low = p[:, 1] < 0.004
        p[low, 1] = 0.004
        old[low] = p[low]
    return flat, p, ids


def drape(name):
    color, faces = FIGURES[name][3:]
    coarse = settle(name, 56, 700, 15)
    finer = settle(name, 112, 160, 15, coarse)
    _, p, ids = settle(name, 200, 110, 12, finer)
    quads = np.stack([ids[:-1, :-1], ids[1:, :-1], ids[1:, 1:], ids[:-1, 1:]], -1).reshape(-1, 4)
    quads = quads[(quads >= 0).all(1)]
    mesh = trimesh.Trimesh(p, np.concatenate([quads[:, [0, 2, 1]], quads[:, [0, 3, 2]]]), process=False)
    mesh.remove_unreferenced_vertices()
    trimesh.smoothing.filter_taubin(mesh, iterations=6)
    # Folds: how far a point lies behind the smoothed surface.
    smooth = mesh.copy()
    trimesh.smoothing.filter_laplacian(smooth, iterations=14)
    depth = ((smooth.vertices - mesh.vertices) * mesh.vertex_normals).sum(1)
    shade = np.clip(1 - depth * 55, 0.42, 1.12)
    shade *= np.clip(0.72 + mesh.vertices[:, 1] / mesh.vertices[:, 1].max() * 0.4, 0, 1.05)
    thin = mesh.simplify_quadric_decimation(face_count=faces)
    shade = shade[cKDTree(mesh.vertices).query(thin.vertices)[1]]
    save(name, thin, np.clip(shade[:, None] * np.array(color), 0, 1))
    return name, len(thin.faces), thin.bounds.round(2).tolist()


def save(name, mesh, colors):
    """A plain .glb with points, normals and colors, two-sided because cloth is."""
    import json, struct
    v, n, f = mesh.vertices.astype("<f4"), mesh.vertex_normals.astype("<f4"), mesh.faces.astype("<u4")
    c = np.concatenate([colors, np.ones((len(colors), 1))], 1).astype("<f4")
    blob, views, accessors = b"", [], []
    for data, kind, target in ((v, "VEC3", 34962), (n, "VEC3", 34962), (c, "VEC4", 34962), (f.reshape(-1), "SCALAR", 34963)):
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        accessors.append({"bufferView": len(views) - 1, "componentType": 5125 if kind == "SCALAR" else 5126, "count": len(data), "type": kind})
        blob += raw
    accessors[0].update(min=v.min(0).tolist(), max=v.max(0).tolist())
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "rome_" + name}],
                       "meshes": [{"name": "rome_" + name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3, "material": 0}]}],
                       "materials": [{"name": "rome_" + name, "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.62}}],
                       "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    folder = ROOT / "art" / "models" / ("rome_" + name)
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"rome_{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


if __name__ == "__main__":
    with Pool(3) as pool:
        for made in pool.imap_unordered(drape, sys.argv[1:] or list(FIGURES)):
            print(*made, flush=True)
