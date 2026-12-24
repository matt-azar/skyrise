"""Small mesh maker for the garage's cars: lofts, bars and boxes, written as .glb.

Each corner carries what the car shader needs instead of materials: color (alpha is
the paint slot), roughness and metal in UV, and which lamp it belongs to in UV2.
"""
import json
import struct

import numpy as np

SLOT = {"plain": 0.0, "second": 0.5, "paint": 1.0}


def lin(hex_):
    c = np.array([int(hex_[i:i + 2], 16) / 255 for i in (1, 3, 5)])
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def mat(color="#ffffff", rough=0.6, metal=0.0, lamp=0, slot="plain"):
    return (*lin(color), SLOT[slot], rough, metal, lamp / 8.0)


class Mesh:
    def __init__(self):
        self.parts = []
        self.bend = None # Applied to every corner as it is added.

    def add(self, tris, m, crease=38.0):
        tris = np.asarray(tris, float).reshape(-1, 3, 3)
        if self.bend:
            tris = self.bend(tris.reshape(-1, 3)).reshape(-1, 3, 3)
        cross = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
        area = np.linalg.norm(cross, axis=1)
        keep = area > 1e-8
        tris, cross, area = tris[keep], cross[keep], area[keep]
        if not len(tris):
            return
        flat = cross / area[:, None]
        corners = tris.reshape(-1, 3)
        face = np.repeat(np.arange(len(tris)), 3)
        _, where = np.unique(np.round(corners, 4), axis=0, return_inverse=True)
        where = where.ravel()
        groups = {}
        for i, w in enumerate(where):
            groups.setdefault(w, []).append(i)
        limit = np.cos(np.radians(crease))
        normals = np.zeros_like(corners)
        for ids in groups.values():
            f = face[ids]
            like = flat[f] @ flat[f].T > limit
            normals[ids] = like @ cross[f]
        normals /= np.linalg.norm(normals, axis=1)[:, None] + 1e-12
        self.parts.append((corners, normals, m))

    def grid(self, points, m, crease=38.0, turn=False):
        p = np.asarray(points, float)
        a, b, c, d = p[:-1, :-1], p[1:, :-1], p[1:, 1:], p[:-1, 1:]
        t = np.concatenate([np.stack([a, b, c], 2).reshape(-1, 3, 3), np.stack([a, c, d], 2).reshape(-1, 3, 3)])
        self.add(t[:, ::-1] if turn else t, m, crease)

    def quad(self, a, b, c, d, m, n=1):
        a, b, c, d = map(np.asarray, (a, b, c, d))
        s = np.linspace(0, 1, n + 1)
        self.grid([[(1 - v) * ((1 - u) * a + u * b) + v * ((1 - u) * d + u * c) for v in (0, 1)] for u in s], m)

    def box(self, size, at, m, bevel=0.0, turn=None):
        """A box, with cut edges if `bevel` is given. `turn` is a 3 by 3 matrix."""
        h = np.asarray(size, float) / 2
        bevel = min(bevel, h.min() * 0.95)
        if bevel <= 0:
            c = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * h
            faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
            t = [c[[f[0], f[i], f[i + 1]]] for f in faces for i in (1, 2)]
        else:
            t = []
            pts = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float)
            from itertools import product
            def at_(sign, axis): # The corner's point on the face of an axis.
                p = np.array(sign) * (h - bevel)
                p[axis] = sign[axis] * h[axis]
                return p
            for axis in range(3): # Faces
                u, v = (axis + 1) % 3, (axis + 2) % 3
                for s in (-1, 1):
                    ring = []
                    for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                        sign = [0, 0, 0]; sign[axis] = s; sign[u] = a; sign[v] = b
                        ring.append(at_(sign, axis))
                    if s < 0: ring.reverse()
                    t += [[ring[0], ring[1], ring[2]], [ring[0], ring[2], ring[3]]]
            for axis in range(3): # Edges
                u, v = (axis + 1) % 3, (axis + 2) % 3
                for a, b in product((-1, 1), (-1, 1)):
                    s0, s1 = [0, 0, 0], [0, 0, 0]
                    s0[axis], s1[axis] = -1, 1
                    for q in (s0, s1): q[u] = a; q[v] = b
                    ring = [at_(s0, u), at_(s1, u), at_(s1, v), at_(s0, v)]
                    if a * b < 0: ring.reverse()
                    t += [[ring[0], ring[1], ring[2]], [ring[0], ring[2], ring[3]]]
            for sign in product((-1, 1), repeat=3): # Corners
                ring = [at_(list(sign), k) for k in range(3)]
                if sign[0] * sign[1] * sign[2] < 0: ring.reverse()
                t.append(ring)
        t = np.asarray(t, float)
        if turn is not None:
            t = t @ np.asarray(turn).T
        self.add(t + np.asarray(at, float), m, 50.0 if bevel else 10.0)

    def tube(self, path, radius, m, sides=6, flat=1.0, caps=True, up=(0, 1, 0)):
        """A bar along a path. `flat` squeezes it along `up`."""
        p = np.asarray(path, float)
        rings = []
        for i in range(len(p)):
            along = p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]
            along /= np.linalg.norm(along) + 1e-12
            ref = np.asarray(up, float)
            if abs(along @ ref) > 0.95: ref = np.array([1.0, 0, 0])
            side = np.cross(along, ref); side /= np.linalg.norm(side)
            top = np.cross(side, along)
            a = np.arange(sides + 1) * 2 * np.pi / sides + np.pi / sides
            rings.append(p[i] + np.outer(np.cos(a), side) * radius + np.outer(np.sin(a), top) * radius * flat)
        self.grid(rings, m, 60.0)
        if caps:
            for ring in (rings[0], rings[-1]):
                self.add([[ring.mean(0), ring[j], ring[j + 1]] for j in range(sides)], m)

    def lathe(self, outline, at, m, axis="x", segments=20, side=1.0):
        """Spins [distance along the axis, radius] points."""
        o = np.asarray(outline, float)
        a = np.linspace(0, 2 * np.pi, segments + 1)
        i = "xyz".index(axis); u, v = (i + 1) % 3, (i + 2) % 3
        g = np.zeros((len(o), segments + 1, 3))
        g[:, :, i] = o[:, 0:1] * side
        g[:, :, u] = np.outer(o[:, 1], np.cos(a)); g[:, :, v] = np.outer(o[:, 1], np.sin(a))
        self.grid(g + np.asarray(at, float), m, 38.0)

    def count(self):
        return sum(len(p[0]) for p in self.parts) // 3


def write_glb(path, meshes):
    """meshes: {node name: Mesh}. Equal corners are shared."""
    blob, views, accessors, out, nodes = b"", [], [], [], []

    def put(data, kind, target, bounds=False):
        nonlocal blob
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        entry = {"bufferView": len(views) - 1, "componentType": {"uint32": 5125, "uint16": 5123}.get(data.dtype.name, 5126), "count": len(data), "type": kind}
        if data.dtype == np.uint16: entry["normalized"] = True
        if bounds:
            entry.update(min=[float(x) for x in data.min(0)], max=[float(x) for x in data.max(0)])
        accessors.append(entry)
        blob += raw + b"\0" * (-len(raw) % 4)
        return len(accessors) - 1

    whole = lambda x: np.round(np.clip(x, 0, 1) * 65535).astype(np.uint16)
    for name, mesh in meshes.items():
        rows = np.concatenate([np.hstack([c, n, np.tile(m, (len(c), 1))]) for c, n, m in mesh.parts])
        rows, index = np.unique(np.round(rows, 4), axis=0, return_inverse=True)
        rows = rows.astype(np.float32)
        a = {"POSITION": put(rows[:, 0:3], "VEC3", 34962, True), "NORMAL": put(rows[:, 3:6], "VEC3", 34962),
             "COLOR_0": put(whole(rows[:, 6:10]), "VEC4", 34962), "TEXCOORD_0": put(whole(rows[:, 10:12]), "VEC2", 34962),
             "TEXCOORD_1": put(whole(np.stack([rows[:, 12], rows[:, 12]], 1)), "VEC2", 34962)}
        # glTF winds the other way round from the normals above when they point out.
        out.append({"name": name, "primitives": [{"attributes": a, "indices": put(index.ravel().astype(np.uint32), "SCALAR", 34963)}]})
        nodes.append({"name": name, "mesh": len(out) - 1})
    head = {"asset": {"version": "2.0", "generator": "tools/garage"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
            "nodes": nodes, "meshes": out, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(head, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(text) + 8 + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text
                     + struct.pack("<II", len(blob), 0x004E4942) + blob)
