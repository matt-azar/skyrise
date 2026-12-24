"""Writes meshes to a .glb: a list of named meshes, each with points, normals, UVs, colors and triangles."""
import json
import struct

import numpy as np


class Mesh:
    """Collects parts. Normals are smooth inside a part and worked out from its triangles."""

    def __init__(self):
        self.p, self.n, self.uv, self.c, self.t, self.count = [], [], [], [], [], 0

    def add(self, points, triangles, uv=None, color=(1, 1, 1, 1), normals=None, weld=True):
        p = np.asarray(points, float).reshape(-1, 3)
        t = np.asarray(triangles, int).reshape(-1, 3)
        if normals is None:
            normals = smooth(p, t, weld)
        self.p.append(p)
        self.n.append(np.asarray(normals, float))
        self.uv.append(np.zeros((len(p), 2)) if uv is None else np.asarray(uv, float))
        c = np.asarray(color, float)
        self.c.append(np.tile(c, (len(p), 1)) if c.ndim == 1 else c)
        self.t.append(t + self.count)
        self.count += len(p)

    def arrays(self):
        return [np.concatenate(q) for q in (self.p, self.n, self.uv, self.c, self.t)]


def smooth(p, t, weld=True):
    face = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    if weld:  # Points in the same place share a normal, so seams don't show.
        _, same = np.unique(np.round(p, 4), axis=0, return_inverse=True)
        same = same.reshape(-1)
    else:
        same = np.arange(len(p))
    total = np.zeros((same.max() + 1, 3))
    for k in range(3):
        np.add.at(total, same[t[:, k]], face)
    n = total[same]
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def grid(rows, columns, closed=False, flip=False):
    """Triangles of a sheet of rows x columns points, facing out when columns run counterclockwise."""
    t = []
    for i in range(rows - 1):
        for j in range(columns if closed else columns - 1):
            a, b = i * columns + j, i * columns + (j + 1) % columns
            c, d = a + columns, b + columns
            t += [(a, c, b), (b, c, d)] if not flip else [(a, b, c), (b, d, c)]
    return np.array(t)


def turned(v, axis, degrees):
    a = np.radians(degrees)
    c, s = np.cos(a), np.sin(a)
    m = {"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis]
    return np.asarray(v, float) @ np.array(m).T


def tube(path, radius, sides=8, caps=True):
    """A bar along a path. `radius` may be one number or one for each point."""
    path = np.asarray(path, float)
    r = np.broadcast_to(np.asarray(radius, float), (len(path),))
    way = np.gradient(path, axis=0)
    way /= np.linalg.norm(way, axis=1, keepdims=True) + 1e-12
    side = np.cross(way[0], [0, 1, 0] if abs(way[0][1]) < 0.9 else [1, 0, 0])
    rows = []
    for i in range(len(path)):
        side = side - way[i] * np.dot(side, way[i])
        side /= np.linalg.norm(side) + 1e-12
        up = np.cross(side, way[i])
        a = np.linspace(0, 2 * np.pi, sides, endpoint=False)
        rows.append(path[i] + r[i] * (np.cos(a)[:, None] * side + np.sin(a)[:, None] * up))
    p, t = np.concatenate(rows), grid(len(path), sides, closed=True, flip=True)
    if caps:
        n = len(p)
        p = np.concatenate([p, path[:1], path[-1:]])
        last = (len(path) - 1) * sides
        t = np.concatenate([t, [(n, (j + 1) % sides, j) for j in range(sides)], [(n + 1, last + j, last + (j + 1) % sides) for j in range(sides)]])
    return p, t


def write(path, meshes):
    """`meshes` is {name: Mesh}. Each becomes a node with one surface."""
    blob, views, accessors, nodes, out = b"", [], [], [], []

    def store(a, kind, target, bounds=False):
        nonlocal blob
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target})
        blob += a.tobytes() + b"\0" * (-a.nbytes % 4)
        accessors.append({"bufferView": len(views) - 1, "componentType": {np.dtype("f4"): 5126, np.dtype("u4"): 5125, np.dtype("u1"): 5121}[a.dtype],
                          "count": len(a) if a.ndim > 1 else a.size, "type": kind,
                          **({"min": a.min(0).tolist(), "max": a.max(0).tolist()} if bounds else {}),
                          **({"normalized": True} if a.dtype == np.uint8 else {})})
        return len(accessors) - 1

    for name, mesh in meshes.items():
        p, n, uv, c, t = mesh.arrays()
        color = (np.clip(c, 0, 1) * 255 + 0.5).astype("u1")
        out.append({"name": name, "primitives": [{"attributes": {
            "POSITION": store(p.astype("f4"), "VEC3", 34962, True), "NORMAL": store(n.astype("f4"), "VEC3", 34962),
            "TEXCOORD_0": store(uv.astype("f4"), "VEC2", 34962), "COLOR_0": store(color, "VEC4", 34962)},
            "indices": store(t.astype("u4").reshape(-1), "SCALAR", 34963)}]})
        nodes.append({"name": name, "mesh": len(out) - 1})
        print(name, len(p), "points", len(t), "triangles")
    head = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": out,
                       "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    head += b" " * (-len(head) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(blob)) + struct.pack("<I4s", len(head), b"JSON") + head
                + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
