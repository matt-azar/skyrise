"""What moby_bower_models.py shapes things with: distance fields that are skinned, thinned and
colored, sheets and bars made point by point, and a writer for glb files.

Needs numpy, scikit-image and fast-simplification. +x is east, y up, z south, in meters.
"""
import json
import struct

import fast_simplification
import numpy as np
from skimage.measure import marching_cubes

from pier_story_models import ball, bar, bend, chain, cut, linear, smin, speckle


def tint(color):
    return linear(color)


def skin(field, low, high, step, most, paint, shade=0.04, dark=0.65):
    """Turns a distance field into (points, normals, colors, uv, triangles)."""
    axes = [np.arange(a, b + step, step) for a, b in zip(low, high)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    flat = grid.reshape(-1, 3)
    values = np.concatenate([field(part) for part in np.array_split(flat, max(1, len(flat) // 60000))])
    p, i, _, _ = marching_cubes(values.reshape(grid.shape[:3]).astype(np.float32), 0.0)
    p = p * step + np.array(low)
    if len(i) > most:
        p, i = fast_simplification.simplify(p.astype(np.float32), i.astype(np.int32), 1 - most / len(i))
        p = p.astype(float)
    e = step * 0.5
    n = np.stack([field(p + e * np.eye(3)[k]) - field(p - e * np.eye(3)[k]) for k in range(3)], -1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    face = np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]])
    i = i.astype(np.uint32)
    wrong = np.sum(face * n[i[:, 0]], axis=1) < 0
    i[wrong] = i[wrong][:, ::-1]
    hollow = np.clip(1 - field(p + n * shade) / shade, 0, 1)
    c = paint(p, n) if callable(paint) else np.tile(linear(paint), (len(p), 1))
    return p, n, np.clip(c * (1 - dark * hollow[:, None]), 0, 1), np.zeros((len(p), 2)), i


def grid_sheet(points, color, uv=None, closed=False, flip=False):
    """A sheet from an array of points [rows, columns, 3]. Normals come from its neighbors."""
    p = np.asarray(points, float)
    r, c = p.shape[:2]
    du = np.gradient(p, axis=0) if r > 1 else np.zeros_like(p)
    dv = (np.roll(p, -1, 1) - np.roll(p, 1, 1)) if closed else np.gradient(p, axis=1)
    n = np.cross(dv, du)
    n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-12
    if flip:
        n = -n
    tris = []
    for i in range(r - 1):
        for j in range(c if closed else c - 1):
            a, b, d, e = i * c + j, i * c + (j + 1) % c, (i + 1) * c + (j + 1) % c, (i + 1) * c + j
            tris += [[a, b, d], [a, d, e]]
    tris = np.array(tris, np.uint32)
    flat, m = p.reshape(-1, 3), n.reshape(-1, 3)
    face = np.cross(flat[tris[:, 1]] - flat[tris[:, 0]], flat[tris[:, 2]] - flat[tris[:, 0]])
    wrong = np.sum(face * (m[tris[:, 0]] + m[tris[:, 1]] + m[tris[:, 2]]), axis=1) < 0
    tris[wrong] = tris[wrong][:, ::-1]
    col = np.asarray(color, float)
    col = np.tile(col, (len(flat), 1)) if col.ndim == 1 else col.reshape(-1, 3)
    return flat, m, col, np.zeros((len(flat), 2)) if uv is None else np.asarray(uv, float).reshape(-1, 2), tris


def rod(path, radius, color, sides=8, flat=1.0, up=(0, 1, 0), cap=True):
    """A bar along a path with a radius for each point. `flat` squeezes it along `up`."""
    path = np.asarray(path, float)
    radius = np.broadcast_to(np.asarray(radius, float), len(path)).copy()
    if cap:
        path = np.vstack([path[:1] , path, path[-1:]])
        radius = np.concatenate([[1e-4], radius, [1e-4]])
    along = np.gradient(path, axis=0)
    along[0], along[-1] = along[1] if cap else along[0], along[-2] if cap else along[-1]
    along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-12
    rows, normals, last = [], [], None
    for k in range(len(path)):
        ref = np.array(up, float) if last is None else last
        v = ref - along[k] * (ref @ along[k])
        if np.linalg.norm(v) < 1e-3:
            v = np.cross(along[k], [1, 0.2, 0.1])
        v /= np.linalg.norm(v)
        last = v
        u = np.cross(along[k], v)
        a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
        ring = np.outer(np.cos(a), u) + np.outer(np.sin(a), v) * flat
        rows.append(path[k] + ring * radius[k])
        normals.append((np.outer(np.cos(a), u) + np.outer(np.sin(a), v) / flat))
    made = grid_sheet(np.array(rows), color, closed=True)
    n = np.array(normals).reshape(-1, 3)
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    p, _, c, uv, t = made
    face = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    wrong = np.sum(face * (n[t[:, 0]] + n[t[:, 1]] + n[t[:, 2]]), axis=1) < 0
    t = t.copy()
    t[wrong] = t[wrong][:, ::-1]
    good = np.linalg.norm(face, axis=1) > 1e-10
    return p, n, c, uv, t[good]


def turned(outline, color, sides=24, at=(0, 0, 0)):
    """Spins (radius, height) points about the upright axis. Points given twice make a sharp edge."""
    a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
    pts = np.array([[[r * np.cos(q), y, r * np.sin(q)] for q in a] for r, y in outline], float) + np.array(at)
    o = np.array(outline, float)
    d = np.zeros_like(o)
    for k in range(len(o)):
        near = [j for j in (k - 1, k + 1) if 0 <= j < len(o) and np.linalg.norm(o[j] - o[k]) > 1e-9]
        for j in near:
            s = (o[k] - o[j]) if j < k else (o[j] - o[k])
            s = s / np.linalg.norm(s)
            d[k] += [s[1], -s[0]]
    d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
    n = np.array([[[m[0] * np.cos(q), m[1], m[0] * np.sin(q)] for q in a] for m in d]).reshape(-1, 3)
    p, _, c, uv, t = grid_sheet(pts, color, closed=True)
    face = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    wrong = np.sum(face * (n[t[:, 0]] + n[t[:, 1]] + n[t[:, 2]]), axis=1) < 0
    t = t.copy()
    t[wrong] = t[wrong][:, ::-1]
    return p, n, c, uv, t[np.linalg.norm(face, axis=1) > 1e-10]


def block(size, at, color, turn=0.0):
    """A plain box, its middle at `at`, turned about the upright axis in degrees."""
    s = np.array(size, float) / 2
    p, n, t = [], [], []
    for axis in range(3):
        for side in (-1, 1):
            u, v = (axis + 1) % 3, (axis + 2) % 3
            first = len(p)
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                q = np.zeros(3)
                q[axis], q[u], q[v] = side * s[axis], a * s[u], b * s[v]
                p.append(q)
                m = np.zeros(3)
                m[axis] = side
                n.append(m)
            t += [[first, first + 1, first + 2], [first, first + 2, first + 3]] if side > 0 else [[first, first + 2, first + 1], [first, first + 3, first + 2]]
    p, n = np.array(p), np.array(n)
    c, w = np.cos(np.radians(turn)), np.sin(np.radians(turn))
    m = np.array([[c, 0, w], [0, 1, 0], [-w, 0, c]])
    return p @ m.T + np.array(at, float), n @ m.T, np.tile(np.asarray(color, float), (len(p), 1)), np.zeros((len(p), 2)), np.array(t, np.uint32)


def join(parts):
    ps, ns, cs, us, ts, first = [], [], [], [], [], 0
    for p, n, c, u, t in parts:
        ps.append(p); ns.append(n); cs.append(c); us.append(u); ts.append(t.astype(np.uint32) + first)
        first += len(p)
    return np.vstack(ps), np.vstack(ns), np.vstack(cs), np.vstack(us), np.vstack(ts)


def moved(shape, turn=None, at=(0, 0, 0), scale=1.0):
    """`turn` is a 3 by 3 matrix whose columns are the new axes. `scale` may be three numbers."""
    p, n, c, u, t = shape
    s = np.broadcast_to(np.asarray(scale, float), 3)
    m = np.eye(3) if turn is None else np.asarray(turn, float)
    q = n / s
    q /= np.linalg.norm(q, axis=1, keepdims=True) + 1e-12
    return (p * s) @ m.T + np.asarray(at, float), q @ m.T, c, u, t


def spin(x=0.0, y=0.0, z=0.0):
    """A turn about x, then y, then z, in degrees."""
    out = np.eye(3)
    for (a, b), angle in zip(((1, 2), (2, 0), (0, 1)), (x, y, z)):
        c, s, m = np.cos(np.radians(angle)), np.sin(np.radians(angle)), np.eye(3)
        m[a, a], m[a, b], m[b, a], m[b, b] = c, -s, s, c
        out = m @ out
    return out


def write(path, meshes, uses_uv=()):
    blob, views, accessors, nodes, shapes = bytearray(), [], [], [], []

    def put(data, kind, component, target=34962, box=False, normal=False):
        blob.extend(b"\0" * (-len(blob) % 4))
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        blob.extend(raw)
        entry = {"bufferView": len(views) - 1, "componentType": component, "count": data.size if kind == "SCALAR" else len(data), "type": kind}
        if normal:
            entry["normalized"] = True
        if box:
            entry["min"], entry["max"] = data.min(0).tolist(), data.max(0).tolist()
        accessors.append(entry)
        return len(accessors) - 1

    for name, (p, n, c, u, i) in meshes.items():
        c = np.hstack([c, np.ones((len(c), 1))]) if c.shape[1] == 3 else c
        parts = {"POSITION": put(p.astype("<f4"), "VEC3", 5126, box=True), "NORMAL": put(n.astype("<f4"), "VEC3", 5126),
                 "COLOR_0": put((np.clip(c, 0, 1) * 65535 + 0.5).astype("<u2"), "VEC4", 5123, normal=True)}
        if name in uses_uv:
            parts["TEXCOORD_0"] = put(u.astype("<f4"), "VEC2", 5126)
        small = len(p) < 65536
        shapes.append({"name": name, "primitives": [{"attributes": parts, "indices": put(i.reshape(-1).astype("<u2" if small else "<u4"), "SCALAR", 5123 if small else 5125, 34963)}]})
        nodes.append({"name": name, "mesh": len(shapes) - 1})
        print(f"  {name:16}{len(i):7} triangles")
    blob.extend(b"\0" * (-len(blob) % 4))
    head = json.dumps({"asset": {"version": "2.0", "generator": "Skyrise"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
                       "nodes": nodes, "meshes": shapes, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    head += b" " * (-len(head) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(blob)) + struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
    print(f"{path.name}: {path.stat().st_size / 1e6:.2f} MB")
