#!/usr/bin/env python3
"""Makes the instruments of the band at the Lull, into art/models/jazz_band_<name>/<name>.glb.

  tools/jazz_club/band_models.py             All of them
  tools/jazz_club/band_models.py trumpet     Only some

Meters. Horns lie along -Z, the way they point when played, with the mouthpiece at +Z. The
bass, the guitar and the saxophone stand along Y with their fronts toward +Z. Parts that
move are nodes of their own. The woods take their look from art/materials, the rest is paint.
"""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
# name: (color as light, metal, roughness, a file in art/materials to use instead)
PAINTS = {
    "lacquer": ((0.62, 0.36, 0.09), 1.0, 0.2, None), "dull": ((0.42, 0.25, 0.08), 1.0, 0.42, None), "silver": ((0.75, 0.74, 0.7), 1.0, 0.18, None), "steel": ((0.45, 0.45, 0.46), 1.0, 0.3, None),
    "black": ((0.012, 0.011, 0.012), 0.0, 0.25, None), "ebony": ((0.02, 0.015, 0.012), 0.0, 0.4, None), "iron": ((0.03, 0.03, 0.033), 0.5, 0.5, None), "pearl": ((0.75, 0.72, 0.64), 0.0, 0.2, None),
    "ivory": ((0.68, 0.6, 0.44), 0.0, 0.5, None), "skin": ((0.72, 0.66, 0.54), 0.0, 0.75, None), "felt": ((0.24, 0.05, 0.04), 0.0, 0.95, None), "rubber": ((0.015, 0.015, 0.015), 0.0, 0.85, None),
    "cymbal": ((0.55, 0.36, 0.11), 1.0, 0.3, None), "hickory": ((0.5, 0.31, 0.14), 0.0, 0.5, None), "inside": ((0.03, 0.016, 0.006), 0.6, 0.6, None), "cork": ((0.3, 0.18, 0.09), 0.0, 0.9, None),
    "sheet": ((0.62, 0.58, 0.48), 0.0, 0.95, None),
    "spruce": ((1, 1, 1), 0.0, 0.3, "jazz_band_spruce"), "maple": ((1, 1, 1), 0.0, 0.3, "jazz_band_maple"), "shell": ((1, 1, 1), 0.0, 0.25, "jazz_band_shell"),
}
V = lambda *a: np.array(a, float)


def unit(v):
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)


def turn(x=0.0, y=0.0, z=0.0):
    a, b, c = (math.radians(q) for q in (x, y, z))
    rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return ry @ rx @ rz


def aim(way):
    """Turns up into `way`."""
    way = unit(V(*way))
    side = unit(np.cross(V(0, 0, 1) if abs(way[2]) < 0.9 else V(1, 0, 0), way))
    return np.stack([side, way, np.cross(side, way)], 1)


def smooth(points, steps=6):
    """A curve through points of any number of values."""
    p = [np.array(q, float) for q in points]
    out = []
    for k in range(len(p) - 1):
        a, b, c, d = p[max(k - 1, 0)], p[k], p[k + 1], p[min(k + 2, len(p) - 1)]
        for s in range(steps):
            t = s / steps
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [p[-1]]


def bend(middle, start, end, steps=10):
    """Half a circle from start to end round their middle, bulging toward `middle`."""
    a, b, m = V(*start), V(*end), V(*middle)
    c = (a + b) / 2
    r = np.linalg.norm(a - c)
    u, v = (a - c) / r, unit(m - c)
    return [c + u * r * math.cos(math.pi * i / steps) + v * r * math.sin(math.pi * i / steps) for i in range(steps + 1)]


class Mesh:
    def __init__(self):
        self.parts = {}
        self.at, self.m = V(0, 0, 0), np.eye(3)

    def place(self, at=(0, 0, 0), m=None):
        """Where whatever is added next goes."""
        self.at, self.m = V(*at), np.eye(3) if m is None else m
        return self

    def add(self, paint, p, n, f, uv=None, color=None):
        part = self.parts.setdefault(paint, [[], [], [], [], [], 0])
        p, n, f = np.array(p, float), unit(np.array(n, float)), np.array(f, int)
        flat = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
        wrong = (flat * n[f].sum(1)).sum(1) < 0
        f[wrong] = f[wrong][:, [0, 2, 1]]
        f = f[np.linalg.norm(flat, axis=1) > 1e-13]
        part[0].append(p @ self.m.T + self.at)
        part[1].append(n @ self.m.T)
        part[2].append(np.zeros((len(p), 2)) if uv is None else np.array(uv, float))
        part[3].append(np.ones((len(p), 3)) if color is None else np.broadcast_to(np.array(color, float), (len(p), 3)))
        part[4].append(f + part[5])
        part[5] += len(p)
        return self

    def rings(self, paint, rows, normals, closed=True, **k):
        """A skin over rows of points, each row as long as the others."""
        rows, normals = np.array(rows), np.array(normals)
        h, w = rows.shape[:2]
        f = []
        for i in range(h - 1):
            for j in range(w if closed else w - 1):
                a, b, c, d = i * w + j, i * w + (j + 1) % w, (i + 1) * w + (j + 1) % w, (i + 1) * w + j
                f += [(a, b, c), (a, c, d)]
        return self.add(paint, rows.reshape(-1, 3), normals.reshape(-1, 3), f, **k)

    def lathe(self, paint, outline, at=(0, 0, 0), way=(0, 1, 0), sides=20, stretch=1.0, color=None):
        """[radius, height] spun round `way`. The outline's outside is on its right as it runs."""
        m = aim(way)
        o = [V(*q) for q in outline]
        rows, normals = [], []
        # Sharp corners get two rows, so that the light breaks there.
        pieces = []
        for i in range(len(o) - 1):
            d = o[i + 1] - o[i]
            if np.linalg.norm(d) > 1e-7:
                pieces.append((o[i], o[i + 1], unit(V(d[1], -d[0]))))
        for i, (a, b, n) in enumerate(pieces):
            before, after = pieces[i - 1][2] if i else n, pieces[i + 1][2] if i + 1 < len(pieces) else n
            first = unit(n + before) if n @ before > 0.8 else n
            last = unit(n + after) if n @ after > 0.8 else n
            w = np.arange(sides) * 2 * math.pi / sides
            ring = lambda q, v: (np.stack([np.sin(w) * q[0], np.full(sides, q[1]), np.cos(w) * q[0] * stretch], 1), np.stack([np.sin(w) * v[0], np.full(sides, v[1]), np.cos(w) * v[0]], 1))
            (p0, n0), (p1, n1) = ring(a, first), ring(b, last)
            self.rings(paint, np.array([p0, p1]) @ m.T + V(*at), np.array([n0, n1]) @ m.T, color=color)
        return self

    def rod(self, paint, a, b, r, sides=8, r2=None, caps=True):
        a, b = V(*a), V(*b)
        long = np.linalg.norm(b - a)
        r2 = r if r2 is None else r2
        return self.lathe(paint, ([(0, 0)] if caps else []) + [(r, 0), (r2, long)] + ([(0, long)] if caps else []), a, b - a, sides)

    def tube(self, paint, path, radii, sides=10, caps=True, inside=None, color=None):
        """A tube along a path, as wide as `radii` says at each point, or one number."""
        path = np.array([V(*p[:3]) for p in path])
        radii = np.full(len(path), radii) if np.isscalar(radii) else np.array(radii, float)
        rows, normals, across = [], [], None
        grow = np.gradient(radii) / (np.linalg.norm(np.gradient(path, axis=0), axis=1) + 1e-9)
        for i, p in enumerate(path):
            along = unit(path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
            if across is None:
                across = np.cross(along, V(0, 1, 0) if abs(along[1]) < 0.9 else V(1, 0, 0))
            across = unit(across - along * (along @ across))
            up = np.cross(across, along)
            w = np.arange(sides)[:, None] * 2 * math.pi / sides
            v = across * np.cos(w) + up * np.sin(w)
            rows.append(p + v * radii[i])
            normals.append(unit(v - along * grow[i]))
            if caps and i in (0, len(path) - 1) and inside is None:
                n = -along if i == 0 else along
                self.add(paint, np.vstack([p, rows[-1]]), np.tile(n, (sides + 1, 1)), [(0, 1 + k, 1 + (k + 1) % sides) for k in range(sides)], color=color)
        self.rings(paint, rows, normals, color=color)
        if inside is not None: # The bore, seen from the open end: as deep as `inside` rows.
            back = [r - (n * 0.0012) for r, n in zip(rows[-inside:], normals[-inside:])]
            self.rings(paint, back, [-n for n in normals[-inside:]])
            self.rings(paint, [rows[-1], back[-1]], [np.tile(along, (sides, 1))] * 2)
            self.add("inside", np.vstack([path[-inside], back[0]]), np.tile(along, (sides + 1, 1)), [(0, 1 + k, 1 + (k + 1) % sides) for k in range(sides)])
        return self

    def ball(self, paint, at, r, sides=10, squash=1.0, way=(0, 1, 0)):
        n = max(sides // 2, 4)
        return self.lathe(paint, [(r * math.sin(math.pi * i / n), -r * squash * math.cos(math.pi * i / n)) for i in range(n + 1)], at, way, sides)

    def ring(self, paint, at, r, thick, way=(0, 0, 1), sides=16, start=0, end=360):
        m = aim(way)
        steps = max(int(sides * (end - start) / 360), 4)
        path = [m @ V(r * math.cos(math.radians(start + (end - start) * i / steps)), 0, r * math.sin(math.radians(start + (end - start) * i / steps))) + V(*at) for i in range(steps + 1)]
        return self.tube(paint, path, thick, 6, caps=end - start < 360)

    def box(self, paint, size, at, m=None, edge=0.0, color=None, uv=None):
        """`at` is its middle. `edge` cuts the corners off."""
        m = np.eye(3) if m is None else m
        h = V(*size) / 2
        for axis in range(3):
            for side in (-1, 1):
                u, v = (axis + 1) % 3, (axis + 2) % 3
                pts = []
                for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    q = np.zeros(3)
                    q[axis], q[u], q[v] = side * h[axis], a * (h[u] - edge), b * (h[v] - edge)
                    pts.append(m @ q + V(*at))
                n = np.zeros(3)
                n[axis] = side
                self.add(paint, pts, [m @ n] * 4, [(0, 1, 2), (0, 2, 3)], color=color, uv=uv if uv is not None else [(p[0], p[1]) for p in pts])
        if edge:
            for axis in range(3):
                u, v = (axis + 1) % 3, (axis + 2) % 3
                for a in (-1, 1):
                    for b in (-1, 1):
                        pts = []
                        for e, (p, q) in ((-1, (0, 1)), (1, (0, 1)), (1, (1, 0)), (-1, (1, 0))):
                            c = np.zeros(3)
                            c[axis], c[u], c[v] = e * (h[axis] - edge), a * (h[u] - edge * p), b * (h[v] - edge * q)
                            pts.append(m @ c + V(*at))
                        n = np.zeros(3)
                        n[u], n[v] = a, b
                        self.add(paint, pts, [m @ n] * 4, [(0, 1, 2), (0, 2, 3)], color=color)
        return self

    def slab(self, paint, outline, thick, m=None, at=(0, 0, 0), color=None):
        """A flat shape [x, y], `thick` in z, for outlines that a fan from their middle covers."""
        o = np.array(outline, float)
        if np.sum(o[:, 0] * np.roll(o[:, 1], -1) - o[:, 1] * np.roll(o[:, 0], -1)) < 0:
            o = o[::-1]
        m, at, n = np.eye(3) if m is None else m, V(*at), len(o)
        c = o.mean(0)
        for z in (-thick / 2, thick / 2):
            p = np.vstack([[*c, z], np.column_stack([o, np.full(n, z)])]) @ m.T + at
            self.add(paint, p, [m @ V(0, 0, z)] * (n + 1), [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)], color=color, uv=np.vstack([c, o]))
        for k in range(n):
            a, b = o[k], o[(k + 1) % n]
            if np.linalg.norm(b - a) > 1e-9:
                side = m @ V(b[1] - a[1], a[0] - b[0], 0)
                self.add(paint, np.array([[*a, -thick / 2], [*b, -thick / 2], [*b, thick / 2], [*a, thick / 2]]) @ m.T + at, [side] * 4, [(0, 1, 2), (0, 2, 3)], color=color)
        return self

    def count(self):
        return sum(len(f) for part in self.parts.values() for f in part[4])


def save(name, meshes):
    """One .glb with a node for each mesh. A mesh may come with the place its origin stands at."""
    blob, views, accessors, nodes, shapes, used = b"", [], [], [], [], []
    low, high, total = V(9, 9, 9), V(-9, -9, -9), 0
    for id, mesh in meshes.items():
        mesh, at = mesh if isinstance(mesh, tuple) else (mesh, (0, 0, 0))
        primitives = []
        for paint, (p, n, uv, c, f, _) in mesh.parts.items():
            p, n, uv, c, f = np.vstack(p), np.vstack(n), np.vstack(uv), np.vstack(c), np.vstack(f)
            low, high, total = np.minimum(low, p.min(0) + V(*at)), np.maximum(high, p.max(0) + V(*at)), total + len(f)
            if paint not in used:
                used.append(paint)
            first = len(accessors)
            data = [("POSITION", p, "VEC3"), ("NORMAL", n, "VEC3"), ("TEXCOORD_0", uv, "VEC2")] + ([("COLOR_0", np.column_stack([c, np.ones(len(c))]), "VEC4")] if PAINTS[paint][3] else [])
            for _name, values, kind in data + [("", f, "SCALAR")]:
                raw = (f.astype("<u4").reshape(-1) if not _name else values.astype("<f4")).tobytes()
                views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": 34962 if _name else 34963})
                accessors.append({"bufferView": len(views) - 1, "componentType": 5126 if _name else 5125, "count": len(values) if _name else f.size, "type": kind})
                blob += raw
            accessors[first].update(min=p.min(0).tolist(), max=p.max(0).tolist())
            primitives.append({"attributes": {q[0]: first + i for i, q in enumerate(data)}, "indices": first + len(data), "material": used.index(paint)})
        shapes.append({"name": id, "primitives": primitives})
        nodes.append({"mesh": len(shapes) - 1, "name": id, "translation": [float(q) for q in at]})
    print(f"{name}: {total} triangles, from {low.round(3).tolist()} to {high.round(3).tolist()}, {len(used)} paints")
    materials = [{"name": PAINTS[q][3] or q, "pbrMetallicRoughness": {"baseColorFactor": [*PAINTS[q][0], 1], "metallicFactor": PAINTS[q][1], "roughnessFactor": PAINTS[q][2]}} for q in used]
    text = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": shapes, "materials": materials,
                       "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    text += b" " * (-len(text) % 4)
    folder = ROOT / "art/models" / f"jazz_band_{name}"
    folder.mkdir(parents=True, exist_ok=True)
    (folder / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    settings = folder / f"{name}.glb.import"
    if not settings.exists():
        ours = [PAINTS[q][3] for q in used if PAINTS[q][3]]
        sub = "{}" if not ours else '{\n"materials": {\n' + ",\n".join('"%s": {\n"use_external/enabled": true,\n"use_external/fallback_path": "res://art/materials/%s.tres",\n"use_external/path": "res://art/materials/%s.tres"\n}' % (q, q, q) for q in ours) + "\n}\n}"
        settings.write_text(f'[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[deps]\n\nsource_file="res://art/models/jazz_band_{name}/{name}.glb"\n\n[params]\n\nmeshes/light_baking=1\n_subresources={sub}\n')


# --- Horns

def cup(m, paint, z, r=0.0135, back=0.0, y=0.0, x=0.0):
    """A brass mouthpiece whose shank goes in at z, toward -Z."""
    m.lathe(paint, [(0.0045, 0), (0.0055, 0.03), (0.0075, 0.046), (r * 0.85, 0.056), (r, 0.064), (r * 1.04, 0.07), (r, 0.074), (r * 0.72, 0.0735), (r * 0.6, 0.066), (0.002, 0.058)], (x, y, z), (0, 0, 1), 20)


def trumpet():
    m, valves = Mesh(), []
    L = "lacquer"
    front, back = -0.028, 0.028 # The third valve is in front.
    y0, y1, side = -0.036, 0.034, 0.02
    m.tube(L, [(-side, y1, 0.235), (-side, y1, -0.15)], 0.0058, 12)
    m.tube("silver", [(-side, y1, 0.262), (-side, y1, 0.225)], 0.0072, 12)
    cup(m, "silver", 0.25, y=y1, x=-side)
    m.tube("silver", [(-side, y1, -0.1), (-side, y1, -0.155), *bend((-side, 0, -0.3), (-side, y1, -0.165), (-side, y0, -0.165), 12), (-side, y0, -0.155), (-side, y0, -0.1)], 0.0068, 12)
    m.tube(L, [(-side, y0, -0.11), (-side, y0, -0.04), (-side * 0.6, y0, -0.03), (0, y0, front)], 0.0058, 12)
    for y in (y1, y0): # Ferrules
        m.lathe("silver", [(0.0058, 0), (0.0082, 0.001), (0.0082, 0.009), (0.0058, 0.01)], (-side, y, -0.1), (0, 0, 1), 12)
    m.rod(L, (-side, y1, -0.13), (-side, y0, -0.13), 0.0022)
    m.tube(L, smooth([(-side, y0 - 0.006, -0.186), (-side, y0 - 0.013, -0.18), (-side + 0.004, y0 - 0.013, -0.16)]), 0.0016, 6)
    # The bell: out of the back valve, round behind it, and forward over everything.
    path = [(0, y0, back), (side * 0.6, y0, back + 0.006), (side, y0, back + 0.02), (side, y0, 0.13), *bend((side, 0, 0.3), (side, y0, 0.15), (side, y1, 0.15), 14)]
    r = [0.0058] * len(path)
    for i in range(1, 27):
        t = i / 26
        path.append((side, y1, 0.15 - 0.385 * t))
        r.append(0.0058 + 0.006 * t + 0.0085 * t ** 5 + 0.0405 * max(0, (t - 0.55) / 0.45) ** 3.6)
    m.tube(L, path, r, 28, inside=12)
    m.ring(L, (side, y1, -0.235), r[-1], 0.0016, sides=36)
    m.rod(L, (-side, y1, 0.09), (side, y1, 0.09), 0.002)
    m.rod(L, (-side, y1, -0.07), (side, y1, -0.07), 0.002)
    for z in (0.09, -0.07):
        for x in (-side, side):
            m.lathe(L, [(0.0062, 0), (0.0075, 0.003), (0.0062, 0.006)], (x, y1, z - 0.003), (0, 0, 1), 10)
    for k, z in enumerate((back, 0, front)):
        m.lathe(L, [(0, -0.074), (0.004, -0.0735), (0.006, -0.069), (0.0118, -0.067), (0.0118, -0.058), (0.0104, -0.057), (0.0104, 0.05), (0.0118, 0.051), (0.0118, 0.06), (0.007, 0.0625), (0.0045, 0.0635), (0, 0.0635)], (0, 0, z), sides=18)
        for y in (-0.062, 0.0545):
            m.lathe("silver", [(0.0118, 0), (0.0124, 0.001), (0.0118, 0.002)], (0, y, z), sides=18)
        v = Mesh()
        v.rod("silver", (0, 0.06, 0), (0, 0.084, 0), 0.0024, 10).lathe(L, [(0, 0.083), (0.0085, 0.084), (0.0088, 0.0862), (0, 0.0862)], sides=16).lathe("pearl", [(0.0068, 0.0858), (0.0062, 0.0874), (0, 0.088)], sides=16)
        valves.append((v, (0, 0, z)))
    for a, b in ((back, 0), (0, front)):
        for y in (-0.02, 0.012):
            m.rod(L, (0.003, y, a), (0.003, y + 0.012, b), 0.0052, 10)
    # Tuning slides of the three valves, with a ring and a hook for the fingers.
    m.tube(L, [(-0.008, 0.012, back), (-0.03, 0.012, back + 0.01), (-0.03, 0.012, back + 0.05), *bend((-0.03, 0, 0.2), (-0.03, 0.012, back + 0.055), (-0.03, -0.012, back + 0.055), 8), (-0.03, -0.012, back + 0.01), (-0.008, -0.012, back)], 0.0054, 10)
    m.tube(L, [(0.008, 0.01, 0), (0.03, 0.01, 0), *bend((0.06, 0, 0), (0.034, 0.01, 0), (0.034, -0.01, 0), 8), (0.03, -0.01, 0), (0.008, -0.01, 0)], 0.0052, 10)
    m.tube(L, [(-0.008, -0.006, front), (-0.031, -0.006, front - 0.008), (-0.031, -0.006, front - 0.085), *bend((-0.031, -0.02, -0.4), (-0.031, -0.006, front - 0.09), (-0.031, -0.03, front - 0.09), 8), (-0.031, -0.03, front - 0.008), (-0.008, -0.03, front)], 0.0054, 10)
    m.ring(L, (-0.031, 0.012, front - 0.045), 0.0125, 0.0018, (1, 0, 0), 18)
    m.tube(L, smooth([(side, y1 + 0.006, -0.05), (side, y1 + 0.016, -0.056), (side - 0.002, y1 + 0.022, -0.045), (side - 0.004, y1 + 0.016, -0.03)]), 0.0018, 6)
    save("trumpet", {"horn": m, "valve1": valves[0], "valve2": valves[1], "valve3": valves[2]})


def trombone():
    m, slide, L = Mesh(), Mesh(), "lacquer"
    x0, x1, top = -0.045, 0.045, 0.115
    cup(m, "silver", 0.262, 0.0195, x=x0)
    m.tube("silver", [(x0, 0, 0.27), (x0, 0, 0.18)], 0.0088, 12)
    m.tube("silver", [(x0, 0, 0.2), (x0, 0, -0.5)], 0.0064, 12)
    m.tube("silver", [(x1, 0, 0.2), (x1, 0, -0.5)], 0.0064, 12)
    m.box(L, (x1 - x0, 0.012, 0.004), (0, 0, 0.165)).rod(L, (x0, 0, 0.165), (x1, 0, 0.165), 0.0045, 10)
    m.rod(L, (x0 + 0.02, 0, 0.165), (x0 + 0.02, 0, 0.2), 0.003)
    for x in (x0, x1):
        m.lathe(L, [(0.0064, -0.01), (0.011, -0.008), (0.011, 0.034), (0.0085, 0.036)], (x, 0, 0.145), (0, 0, 1), 14)
    # The slide's outer tubes, the bow and the brace the hand holds.
    s = slide
    s.tube(L, [(x0, 0, 0.12), (x0, 0, -0.5), *bend((0, 0, -1), (x0, 0, -0.52), (x1, 0, -0.52), 14), (x1, 0, -0.5), (x1, 0, 0.12)], 0.0078, 12)
    for x in (x0, x1):
        s.lathe("silver", [(0.0078, 0), (0.0098, 0.001), (0.0098, 0.05), (0.0078, 0.052)], (x, 0, 0.07), (0, 0, 1), 14)
    s.rod(L, (x0, 0, 0.085), (x1, 0, 0.085), 0.0042, 10)
    s.ball("rubber", (0, 0, -0.576), 0.0075)
    s.tube(L, smooth([(x0 - 0.006, 0.004, -0.53), (x0 - 0.008, 0.012, -0.55), (x0 + 0.01, 0.012, -0.56)]), 0.0017, 6)
    # The bell section goes back from the joint, up, and forward.
    path = [(x1, 0, 0.16), (x1, 0, 0.42), *bend((x1, top / 2, 1), (x1, 0, 0.45), (x1, top, 0.45), 16)]
    r = [0.0072 + 0.0028 * i / len(path) for i in range(len(path))]
    for i in range(1, 31):
        t = i / 30
        path.append((x1, top, 0.45 - 0.74 * t))
        r.append(0.01 + 0.012 * t + 0.02 * t ** 5 + 0.059 * max(0, (t - 0.62) / 0.38) ** 3.0)
    m.tube(L, path, r, 32, inside=12)
    m.ring(L, (x1, top, -0.29), r[-1], 0.0022, sides=44)
    for z, a in ((0.3, 0), (0.42, 0)):
        m.rod(L, (x1, a, z), (x1, top, z), 0.004, 10)
        for y in (0, top):
            m.lathe(L, [(0.0105, -0.007), (0.0135, 0), (0.0105, 0.007)], (x1, y, z), (0, 0, 1), 14)
    for y in (0, top):
        m.lathe("silver", [(0.0095, 0), (0.0125, 0.001), (0.0125, 0.016), (0.0095, 0.018)], (x1, y, 0.415), (0, 0, 1), 14)
    m.lathe(L, [(0, 0.505), (0.012, 0.505), (0.021, 0.515), (0.021, 0.545), (0.0, 0.55)], (x1, top / 2, 0), (0, 0, 1), 18) # The balance weight.
    save("trombone", {"horn": m, "slide": slide})


def tenor():
    m, L = Mesh(), "lacquer"
    # Down the body, round the bow, up the bell. y is up, the bell stands on +Z.
    path = [(0, 0.66 - 0.56 * i / 16, 0) for i in range(17)]
    r = [0.0125 + 0.0165 * i / 16 for i in range(17)]
    turned = bend((0, -1, 0.05), (0, 0.095, 0), (0, 0.095, 0.105), 14)
    path += [tuple(q) for q in turned]
    r += [0.0295 + 0.012 * i / 14 for i in range(15)]
    for i in range(1, 19):
        t = i / 18
        path.append((0, 0.095 + 0.315 * t, 0.105 + 0.025 * t ** 2))
        r.append(0.0415 + 0.012 * t + 0.0235 * max(0, (t - 0.5) / 0.5) ** 2.6)
    m.tube(L, path, r, 30, inside=12)
    m.ring(L, (0, 0.41, 0.13), r[-1], 0.0022, (0, 1, 0.12), 40)
    for y, rr in ((0.105, 0.0305), (0.64, 0.0145)):
        m.lathe(L, [(rr - 0.002, 0), (rr + 0.002, 0.002), (rr + 0.002, 0.012), (rr - 0.002, 0.014)], (0, y, 0), sides=24)
    m.lathe(L, [(0.041, 0), (0.0445, 0.002), (0.0445, 0.011), (0.042, 0.013)], (0, 0.1, 0.105), sides=28)
    neck = smooth([(0, 0.655, 0, 0.0125), (0, 0.7, -0.004, 0.012), (0, 0.735, -0.032, 0.0112), (0, 0.742, -0.075, 0.0098), (0, 0.726, -0.125, 0.0085)], 6)
    m.tube(L, neck, [q[3] for q in neck], 16)
    m.lathe("silver", [(0.013, 0), (0.0165, 0.001), (0.0165, 0.013), (0.013, 0.015)], (0, 0.652, 0), sides=18)
    way = unit(V(0, -0.016, -0.05))
    m.lathe("cork", [(0.009, 0), (0.0095, 0.03)], neck[-1][:3] - way * 0.012, way, 14)
    m.lathe("ebony", [(0.0105, 0), (0.0125, 0.002), (0.0125, 0.012), (0.0115, 0.014), (0.0118, 0.05), (0.0095, 0.075), (0.005, 0.098), (0, 0.099)], neck[-1][:3] + way * 0.008, way, 18, 0.8)
    m.lathe(L, [(0.0123, 0), (0.0128, 0.001), (0.0126, 0.026), (0.012, 0.027)], neck[-1][:3] + way * 0.03, way, 18, 0.84)
    m.tube(L, smooth([(0, 0.72, 0.012), (0, 0.756, -0.03), (0, 0.762, -0.075)]), 0.0022, 6)
    m.lathe(L, [(0, 0), (0.0075, 0), (0.0075, 0.004), (0, 0.005)], (0, 0.748, -0.07), (0, 1, -0.1), 14)

    def pad(angle, y, size, on="body"):
        """A key cup over its hole, with a rounded top."""
        if on == "body":
            base, out = 0.0125 + 0.0165 * (0.66 - y) / 0.56, unit(V(math.sin(angle), 0, math.cos(angle)))
            c = V(0, y, 0)
        else:
            t = (y - 0.095) / 0.315
            base, c, out = 0.0415 + 0.012 * t, V(0, y, 0.105 + 0.025 * t * t), unit(V(math.sin(angle), 0, math.cos(angle)))
        at = c + out * base
        m.lathe(L, [(size * 0.86, -0.003), (size * 0.86, 0.004)], at, out, 18)
        m.lathe("ivory", [(size * 0.9, 0.005), (size * 0.92, 0.0085)], at, out, 18)
        m.lathe(L, [(size, 0.0065), (size * 1.03, 0.009), (size * 0.98, 0.0115), (size * 0.5, 0.0135), (size * 0.28, 0.0125), (0, 0.0125)], at, out, 18)
        return at + out * 0.011

    right, rods = math.radians(75), []
    for i, (y, size, a) in enumerate(((0.6, 0.0085, 30), (0.565, 0.009, 20), (0.53, 0.0105, 30), (0.49, 0.012, 24), (0.45, 0.0135, 30), (0.405, 0.0145, 24), (0.35, 0.0155, 30), (0.3, 0.0165, 24), (0.247, 0.0175, 30), (0.19, 0.0185, 26))):
        at = pad(math.radians(a + 150), y, size)
        spine = V(math.sin(math.radians(a + 205)), 0, math.cos(math.radians(a + 205))) * (0.0125 + 0.0165 * (0.66 - y) / 0.56 + 0.011) + V(0, y, 0)
        m.rod(L, spine, at, 0.0024, 6)
        rods.append(spine)
    for k, (a, b) in enumerate(((0, 4), (3, 6), (6, 9))):
        m.rod("silver", rods[a] + V(0, 0.014, 0), rods[b] - V(0, 0.014, 0), 0.0025, 8)
    for p in rods[::2]:
        m.rod(L, p * V(0.62, 1, 0.62), p, 0.002, 6)
        m.ball(L, p, 0.0038, 8)
    for y, size, a in ((0.585, 0.0095, 95), (0.54, 0.0095, 88), (0.5, 0.0095, 100), (0.43, 0.011, 92), (0.28, 0.014, 95)):
        at = pad(math.radians(a), y, size)
        m.tube(L, smooth([at, at + V(0.006, -0.03, -0.004), V(0.036, y - 0.09, -0.012)]), 0.0021, 6)
    for i in range(3): # Pearls for the fingers, and the side keys of the palm.
        m.lathe(L, [(0, 0), (0.0085, 0), (0.0085, 0.003), (0.007, 0.004)], (-0.012, 0.545 - i * 0.032, -0.031), (0, 0.1, -1), 14).ball("pearl", (-0.012, 0.545 - i * 0.032, -0.0345), 0.0068, 12, 0.35, (0, 0, 1))
        m.lathe(L, [(0, 0), (0.0095, 0), (0.0095, 0.003), (0.008, 0.004)], (-0.008, 0.335 - i * 0.034, -0.04), (0, 0.1, -1), 14).ball("pearl", (-0.008, 0.335 - i * 0.034, -0.0435), 0.0078, 12, 0.35, (0, 0, 1))
        m.box(L, (0.007, 0.032, 0.005), (0.041, 0.4 - i * 0.038, -0.012), edge=0.002)
    for y, size, a in ((0.16, 0.0245, -12), (0.225, 0.0255, 14), (0.29, 0.0265, -8)): # The big cups on the bell, with their guards.
        at = pad(math.radians(a + 90 if a > 0 else a - 78), y, size, "bell")
        out = unit((at - V(0, y, at[2] * 0.0 + 0.11)) * V(1, 0, 1))
        across = np.cross(out, V(0, 1, 0))
        for s in (-1, 1):
            feet = at + across * s * size * 1.2 - out * 0.012
            m.tube(L, smooth([feet, feet + out * 0.02, at + out * 0.017]), 0.0022, 6)
        m.lathe("felt", [(0, 0), (0.005, 0), (0.005, 0.008), (0, 0.008)], at + out * 0.003, out, 10)
    m.tube(L, smooth([(0.03, 0.12, 0.02), (0.045, 0.2, 0.05), (0.04, 0.3, 0.055), (0.024, 0.36, 0.02)]), 0.0025, 6)
    m.rod(L, (0, 0.3, 0.02), (0, 0.3, 0.075), 0.0035).ring(L, (0, 0.3, 0.045), 0.012, 0.002, (0, 1, 0))
    m.ring(L, (0, 0.44, -0.034), 0.009, 0.0022, (1, 0, 0)) # For the strap.
    m.tube(L, smooth([(0, 0.24, -0.026), (0, 0.232, -0.046), (0, 0.246, -0.054)]), 0.0032, 8)
    for x in (-1, 1): # Key guard at the foot.
        m.tube(L, smooth([(x * 0.03, 0.1, 0.02), (x * 0.047, 0.055, 0.052), (x * 0.036, 0.1, 0.09)]), 0.0024, 6)
    save("tenor", {"horn": m})


def clarinet():
    m, B, S = Mesh(), "black", "silver"
    out = [(0.0145, 0.068), (0.0145, 0.13), (0.0118, 0.132), (0.0125, 0.36), (0.0132, 0.365), (0.0132, 0.372), (0.0128, 0.376), (0.0138, 0.56), (0.0152, 0.575), (0.018, 0.61), (0.026, 0.65), (0.0295, 0.664)]
    # Along -Z from the mouthpiece at +Z.
    m.lathe(B, [(0, 0), (0.0055, 0.001), (0.0085, 0.035), (0.011, 0.052), (0.0112, 0.068), *out, (0.027, 0.664), (0.013, 0.6), (0.008, 0.58), (0, 0.58)], (0, 0, 0.33), (0, 0, -1), 24)
    m.lathe(S, [(0.0105, 0.03), (0.0122, 0.031), (0.0125, 0.056), (0.0114, 0.057)], (0, 0, 0.33), (0, 0, -1), 20)
    for z in (0.036, 0.05):
        m.rod(S, (-0.006, -0.0135, 0.33 - z), (0.012, -0.0135, 0.33 - z), 0.0016, 6).ball(S, (0.013, -0.0135, 0.33 - z), 0.0032, 8)
    m.box("hickory", (0.0105, 0.0015, 0.06), (0, -0.0092, 0.3), turn(-4)) # The reed.
    for z in (0.069, 0.13, 0.136, 0.36, 0.376, 0.56, 0.662):
        r = float(np.interp(z, [q[1] for q in out], [q[0] for q in out]))
        m.lathe(S, [(r - 0.001, -0.004), (r + 0.0011, -0.003), (r + 0.0011, 0.003), (r - 0.001, 0.004)], (0, 0, 0.33 - z), (0, 0, -1), 24)
    top = lambda z: float(np.interp(z, [q[1] for q in out], [q[0] for q in out]))
    for z in (0.215, 0.245, 0.277, 0.41, 0.44, 0.47): # Finger holes with rings
        y = top(z)
        m.lathe(S, [(0.0052, 0), (0.0052, 0.003), (0.007, 0.0032), (0.007, 0.0012)], (0, y - 0.0004, 0.33 - z), (0, 1, 0), 16)
        m.lathe("rubber", [(0.0046, 0), (0, 0)], (0, y + 0.0008, 0.33 - z), (0, 1, 0), 12)
    for z, a, size in ((0.165, 40, 0.0055), (0.185, -35, 0.0052), (0.2, 75, 0.005), (0.262, 65, 0.005), (0.3, -60, 0.0065), (0.335, 55, 0.0068), (0.425, 62, 0.006), (0.5, 30, 0.0085), (0.53, -32, 0.0092), (0.553, 38, 0.0095)):
        way = V(math.sin(math.radians(a)), math.cos(math.radians(a)), 0)
        at = way * top(z) + V(0, 0, 0.33 - z)
        m.lathe(S, [(size * 0.8, 0), (size * 0.8, 0.003), (size, 0.0032), (size, 0.0055), (size * 0.6, 0.007), (0, 0.0072)], at, way, 16)
        arm = way * (top(z) + 0.006)
        side = V(way[1], -way[0], 0) * (0.008 if a < 0 else -0.008)
        m.tube(S, smooth([arm + V(0, 0, 0.33 - z), arm + side * 0.6 + V(0, 0, 0.33 - z + 0.012), arm + side + V(0, 0, 0.33 - z + 0.034)]), 0.0015, 6)
    for z0, z1, a in ((0.15, 0.29, 88), (0.16, 0.34, -85), (0.39, 0.55, 88), (0.4, 0.545, -82)): # Rods on posts
        way = V(math.sin(math.radians(a)), math.cos(math.radians(a)), 0) * 0.0185
        m.rod(S, way + V(0, 0, 0.33 - z0), way + V(0, 0, 0.33 - z1), 0.0017, 8)
        for z in (z0, (z0 + z1) / 2, z1):
            m.rod(S, way * 0.65 + V(0, 0, 0.33 - z), way + V(0, 0, 0.33 - z), 0.0013, 6).ball(S, way + V(0, 0, 0.33 - z), 0.0029, 8)
    for i in range(4): # The levers for the little fingers
        m.box(S, (0.007, 0.0022, 0.021), (-0.019 + i * 0.0085, 0.016, 0.33 - 0.392 - (i % 2) * 0.006), turn(0, 8 * (i - 1.5), 20 - i * 14), edge=0.0008)
    m.box(S, (0.009, 0.004, 0.02), (0, -0.0155, 0.33 - 0.44), edge=0.001)
    save("clarinet", {"horn": m})


# --- Strings

def body(m, half, y0, y1, depth, arch_top, arch_back, burst, rows=64, across=15, inlay="ivory"):
    """A carved body with its front on +Z. half(y) is half its width there."""
    ys = [y0 + (y1 - y0) * (0.5 - 0.5 * math.cos(math.pi * i / rows)) for i in range(rows + 1)]
    ws = [max(half(y), 0.0) for y in ys]
    us = np.sin(np.linspace(-1, 1, across) * math.pi / 2)
    edge = lambda y, u, w: min(w * (1 - abs(u)), (y - y0), (y1 - y)) # About how far in from the outline.
    for side, arch, paint in ((1, arch_top, "spruce"), (-1, arch_back, "maple")):
        grid = np.zeros((rows + 1, across, 3))
        color = np.zeros((rows + 1, across, 3))
        for i, (y, w) in enumerate(zip(ys, ws)):
            for j, u in enumerate(us):
                e = edge(y, u, w)
                rise = arch * (1 - math.exp(-max(e, 0) / (0.35 * arch + 0.02) * 0.55)) - 0.12 * arch * math.exp(-((e - 0.02) / 0.012) ** 2)
                grid[i, j] = (u * w, y, side * (depth / 2 + rise))
                k = min(max((e - 0.01) / burst[2], 0), 1) ** 0.8
                color[i, j] = np.array(burst[0]) * (1 - k) + np.array(burst[1]) * k
        dy, dx = np.gradient(grid, axis=0), np.gradient(grid, axis=1)
        normal = np.cross(dx, dy) * side
        weak = np.linalg.norm(normal, axis=2) < 1e-9
        normal[weak] = (0, 0, side)
        uv = np.stack([grid[..., 0] * 1.6 + 0.5, grid[..., 1] * 1.6], 2)
        m.rings(paint, grid, normal, False, uv=uv.reshape(-1, 2), color=color.reshape(-1, 3))
    ring = [(w, y) for y, w in zip(ys, ws)] + [(-w, y) for y, w in zip(ys[::-1], ws[::-1])]
    ring = np.array([q for i, q in enumerate(ring) if i == 0 or np.hypot(q[0] - ring[i - 1][0], q[1] - ring[i - 1][1]) > 1e-6])
    n = np.array([unit(V(b[1] - a[1], a[0] - b[0], 0)) for a, b in zip(np.roll(ring, 1, 0), np.roll(ring, -1, 0))])
    around = np.cumsum(np.hypot(*(ring - np.roll(ring, 1, 0)).T))
    rows_ = [np.column_stack([ring - n[:, :2] * 0.0015, np.full(len(ring), z)]) for z in (-depth / 2, depth / 2)]
    m.rings("maple", rows_, [n, n], uv=np.vstack([np.column_stack([np.full(len(ring), z), around]) * 1.6 for z in (0, depth)]), color=burst[0] if len(burst) < 4 else burst[3])
    for z in (-depth / 2, depth / 2): # Binding
        path = [V(q[0], q[1], z) for q in ring]
        m.tube(inlay, path + path[:1], burst[4] if len(burst) > 4 else 0.0028, 6, caps=False)


def surface(half, y0, y1, depth, arch):
    def at(x, y):
        e = min(half(y) - abs(x), y - y0, y1 - y)
        return depth / 2 + arch * (1 - math.exp(-max(e, 0) / (0.35 * arch + 0.02) * 0.55))
    return at


def f_holes(m, at, x, y, tall, thick):
    for s in (-1, 1):
        line = [(0.24, 0.47, 0.35), (0.1, 0.5, 0.55), (0.0, 0.42, 0.9), (0.03, 0.2, 1.0), (0.07, 0.0, 1.15), (0.11, -0.2, 1.0), (0.14, -0.42, 0.9), (0.04, -0.5, 0.55), (-0.1, -0.47, 0.35)]
        path = [(s * (x + (px - 0.07) * tall * 0.62), y + py * tall, r) for px, py, r in line]
        path = smooth(path, 5)
        rows = [(q[0], q[1], at(q[0], q[1]) + 0.0008) for q in path]
        m.tube("inside", rows, [q[2] * thick for q in path], 6)
        for q in (path[0], path[-1]):
            m.lathe("inside", [(thick * 1.9, 0), (0, 0.0012)], (q[0], q[1], at(q[0], q[1]) + 0.0004), (0, 0, 1), 12)
        m.box("inside", (thick * 5.5, thick * 0.7, 0.002), (s * x, y, at(x, y) + 0.0004))


def spline(points):
    ys, ws = zip(*points)
    from scipy.interpolate import PchipInterpolator
    curve = PchipInterpolator(ys, ws)
    return lambda y: float(curve(min(max(y, ys[0]), ys[-1])))


def rounded_ends(half, y0, y1, r):
    """Closes a body's outline with round ends."""
    def at(y):
        w = half(y)
        for d in (y - y0, y1 - y):
            if d < r:
                w = min(w, half(y0 + r if d == y - y0 else y1 - r) * math.sqrt(max(1 - (1 - max(d, 0) / r) ** 2.4, 0)))
        return w
    return at


def bass():
    m = Mesh()
    y0, y1 = 0.22, 1.33
    half = rounded_ends(spline([(0.22, 0.33), (0.36, 0.337), (0.52, 0.322), (0.66, 0.272), (0.7, 0.275), (0.715, 0.24), (0.8, 0.19), (0.87, 0.186), (0.94, 0.215), (0.96, 0.244), (1.0, 0.243), (1.1, 0.25), (1.18, 0.232), (1.25, 0.16), (1.3, 0.088), (1.33, 0.05)]), y0, y1, 0.13)
    depth, arch = 0.19, 0.034
    dark, warm = (0.13, 0.035, 0.012), (0.6, 0.27, 0.08)
    body(m, half, y0, y1, depth, arch, 0.022, (dark, warm, 0.11, (0.24, 0.075, 0.022), 0.0045), 96, 21, "maple")
    at = surface(half, y0, y1, depth, arch)
    f_holes(m, at, 0.115, 0.79, 0.2, 0.0052)
    # Neck, board and scroll. The board leans up from the body toward the bridge.
    m.tube("maple", smooth([(0, 1.3, 0.07, 0.03), (0, 1.36, 0.088, 0.025), (0, 1.5, 0.092, 0.022), (0, 1.7, 0.088, 0.0205), (0, 1.75, 0.082, 0.021)]), [q[3] for q in smooth([(0, 1.3, 0.07, 0.03), (0, 1.36, 0.088, 0.025), (0, 1.5, 0.092, 0.022), (0, 1.7, 0.088, 0.0205), (0, 1.75, 0.082, 0.021)])], 14, color=dark)
    rows, normals = [], []
    top, foot = (1.745, 0.106, 0.0215), (0.92, 0.178, 0.043)
    for i in range(9):
        t = i / 8
        y, z, w = (top[k] + (foot[k] - top[k]) * t for k in range(3))
        ws = np.linspace(-1, 1, 9)
        rows.append(np.vstack([[(u * w, y, z + (1 - u * u) * w * 0.3) for u in ws], [(u * w, y, z - 0.012) for u in ws[::-1]]]))
        normals.append(np.vstack([[(u * 0.6, 0.05, 1) for u in ws], [(0, 0, -1)] * 9]))
    m.rings("ebony", rows, normals)
    for r in (rows[0], rows[-1]):
        m.add("ebony", r, [(0, 1 if r is rows[0] else -1, 0)] * 18, [(k, k + 1, 17 - k) for k in range(8)] + [(k + 1, 16 - k, 17 - k) for k in range(8)])
    m.box("ivory", (0.044, 0.008, 0.014), (0, 1.75, 0.11), edge=0.002)
    for s in (-1, 1): # The peg box, its cheeks and the scroll.
        m.slab("maple", [(-0.02, 1.75), (0.026, 1.75), (0.03, 1.85), (0.024, 1.95), (-0.004, 1.965), (-0.018, 1.9), (-0.024, 1.8)], 0.012, turn(0, -90), (s * 0.019, 0, 0.082), dark)
        spiral = [(0.0, 1.965 + 0.03 * math.sin(a) * (1 - a / 11), 0.078 - 0.03 * math.cos(a) * (1 - a / 11)) for a in np.linspace(0, 9.4, 40)]
        m.tube("maple", [(s * (0.012 + 0.012 * i / 39), *q[1:]) for i, q in enumerate(spiral)], [0.011 - 0.007 * i / 39 for i in range(40)], 8, color=dark)
    m.box("maple", (0.03, 0.19, 0.008), (0, 1.85, 0.062), color=dark)
    m.lathe("maple", [(0, -0.024), (0.02, -0.023), (0.02, 0.023), (0, 0.024)], (0, 1.965, 0.078), (1, 0, 0), 20, color=dark)
    strings, bridge = [], (0.735, at(0, 0.735) + 0.152)
    for i in range(4):
        x = (i - 1.5)
        y = 1.79 + 0.042 * [0, 2, 3, 1][i]
        s = -1 if i < 2 else 1
        m.rod("dull", (s * 0.03, y, 0.085), (-s * 0.022, y, 0.085), 0.0048, 10)
        m.rod("dull", (s * 0.034, y, 0.085), (s * 0.062, y, 0.085), 0.0032, 8).slab("dull", [(0.011 * math.cos(a) * (1.35 if abs(math.sin(a)) > 0.4 else 0.75), 0.016 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 20, endpoint=False)], 0.004, turn(0, 0), (s * 0.07, y, 0.085))
        m.lathe("dull", [(0, 0), (0.009, 0), (0.009, 0.004), (0, 0.005)], (s * 0.033, y, 0.085), (s, 0, 0), 12)
        thick = (0.0017, 0.0014, 0.0011, 0.0009)[i]
        over = bridge[1] + (1 - (x / 1.5) ** 2) * 0.012
        m.tube("steel", [(x * 0.006, y, 0.087), (x * 0.0095, 1.752, 0.119), (x * 0.029, bridge[0], over)], thick, 6)
        strings.append((x, over, thick))
    outline = [(-0.075, 0), (-0.05, 0), (-0.045, 0.02), (-0.025, 0.03), (0.025, 0.03), (0.045, 0.02), (0.05, 0), (0.075, 0), (0.07, 0.03), (0.048, 0.055), (0.058, 0.09), (0.048, 0.14), (0.022, 0.156), (-0.022, 0.156), (-0.048, 0.14), (-0.058, 0.09), (-0.048, 0.055), (-0.07, 0.03)]
    lie = np.array([[1, 0, 0], [0, 0, 1], [0, 1, 0]], float)
    foot_z = at(0.06, bridge[0]) - 0.004
    m.slab("hickory", outline[8:], 0.013, lie, (0, bridge[0], foot_z))
    for s in (-1, 1):
        m.box("hickory", (0.034, 0.015, 0.05), (s * 0.055, bridge[0], foot_z + 0.024), edge=0.003)
        m.lathe("inside", [(0.011, 0), (0, 0)], (s * 0.03, bridge[0] - 0.0072, foot_z + 0.09), (0, -1, 0), 14).lathe("inside", [(0.011, 0), (0, 0)], (s * 0.03, bridge[0] + 0.0072, foot_z + 0.09), (0, 1, 0), 14)
    # Tailpiece, down to the end pin.
    tail_top, tail_foot = V(0, 0.5, at(0, 0.5) + 0.085), V(0, 0.255, at(0, 0.27) + 0.028)
    lean = math.degrees(math.atan2(tail_top[2] - tail_foot[2], tail_top[1] - tail_foot[1]))
    m.slab("ebony", [(-0.05, 0.125), (-0.028, -0.125), (0.028, -0.125), (0.05, 0.125), (0.03, 0.133), (-0.03, 0.133)], 0.012, turn(lean), (tail_top + tail_foot) / 2)
    for x, over, thick in strings:
        m.tube("steel", [(x * 0.029, bridge[0], over), (x * 0.026, 0.498, tail_top[2] + 0.004)], thick, 6)
        m.ball("steel", (x * 0.026, 0.49, tail_top[2] + 0.006), 0.004, 8)
    m.tube("steel", smooth([tail_foot, V(0, 0.225, 0.1), V(0, 0.205, 0.04), V(0, 0.2, 0)]), 0.0025, 6)
    m.lathe("ebony", [(0, 0.165), (0.012, 0.17), (0.02, 0.19), (0.02, 0.21), (0.012, 0.225)], sides=16)
    m.lathe("steel", [(0, 0), (0.003, 0.02), (0.0055, 0.03), (0.0055, 0.17)], sides=10)
    m.lathe("rubber", [(0, -0.002), (0.012, 0), (0.012, 0.02), (0.007, 0.028)], sides=12)
    save("bass", {"bass": m})


def guitar():
    m = Mesh()
    y0, y1 = 0.0, 0.525
    half = rounded_ends(spline([(0.0, 0.205), (0.09, 0.213), (0.17, 0.207), (0.27, 0.142), (0.32, 0.127), (0.37, 0.133), (0.45, 0.152), (0.5, 0.148), (0.525, 0.145)]), y0, y1, 0.115)
    depth, arch = 0.082, 0.02
    dark, warm = (0.055, 0.012, 0.004), (0.95, 0.42, 0.06)
    body(m, half, y0, y1, depth, arch, 0.016, (dark, warm, 0.085, (0.1, 0.025, 0.008), 0.0026), 72, 19)
    at = surface(half, y0, y1, depth, arch)
    f_holes(m, at, 0.095, 0.215, 0.15, 0.0042)
    # Neck and board, bound in ivory.
    joint, nut = 0.5, 0.96
    neck = smooth([(0, joint - 0.02, 0.04, 0.026), (0, joint + 0.04, 0.05, 0.0225), (0, 0.75, 0.05, 0.021), (0, nut, 0.047, 0.0205)])
    m.tube("maple", neck, [q[3] for q in neck], 14, color=dark)
    m.box("maple", (0.046, 0.022, 0.075), (0, joint + 0.029, 0.004), edge=0.006, color=dark)
    lean = lambda y: 0.0655 + (joint - y) * 0.028
    end, w0, w1 = 0.39, 0.0275, 0.0215
    for paint, grow, up in (("ivory", 0.0016, -0.0012), ("ebony", 0, 0)):
        m.add(paint, [(s * (w + grow), y, lean(y) + z) for y, w in ((end, w0), (nut, w1)) for z in (0, 0.006 + up) for s in (-1, 1)], [(0, 0, 1)] * 8, [(2, 3, 7), (2, 7, 6)])
        for s in (-1, 1):
            m.add(paint, [(s * (w + grow), y, lean(y) + z) for y, w in ((end, w0), (nut, w1)) for z in (-0.004, 0.006 + up)], [(s, 0, 0)] * 4, [(0, 1, 3), (0, 3, 2)])
        m.add(paint, [(s * (w0 + grow), end, lean(end) + z) for z in (-0.004, 0.006 + up) for s in (-1, 1)], [(0, -1, 0)] * 4, [(0, 1, 3), (0, 3, 2)])
    scale = nut - 0.215 + 0.0 # The nut to the bridge
    frets = [nut - scale * (1 - 2 ** (-n / 12)) for n in range(1, 21)]
    wide = lambda y: w1 + (w0 - w1) * (nut - y) / (nut - end)
    for y in frets:
        if y > end + 0.004:
            m.rod("silver", (-wide(y), y, lean(y) + 0.0062), (wide(y), y, lean(y) + 0.0062), 0.0011, 5, caps=False)
    for n in (3, 5, 7, 9, 12, 15):
        y = (frets[n - 1] + frets[n - 2]) / 2
        w = wide(y) * 0.62
        m.box("pearl", (w * 2, 0.012, 0.0006), (0, y, lean(y) + 0.0062))
    m.box("ivory", (0.044, 0.005, 0.01), (0, nut + 0.002, lean(nut) + 0.005))
    head = V(0, nut, 0.056)
    tilt = turn(-14)
    outline = [(-0.024, 0), (0.024, 0), (0.036, 0.03), (0.034, 0.1), (0.045, 0.155), (0.02, 0.165), (0, 0.182), (-0.02, 0.165), (-0.045, 0.155), (-0.034, 0.1), (-0.036, 0.03)]
    m.slab("ivory", [(x * 1.05, y * 1.01) for x, y in outline], 0.013, tilt, head - tilt @ V(0, 0, 0.001))
    m.slab("black", outline, 0.0145, tilt, head)
    m.slab("pearl", [(0.0075 * math.sin(a) * (1 if k % 2 else 0.4), 0.02 * math.cos(a) * (1 if k % 2 else 0.4)) for k, a in enumerate(np.linspace(0, 2 * math.pi, 8, endpoint=False))], 0.001, tilt, head + tilt @ V(0, 0.125, 0.0076))
    for i in range(6):
        x = i - 2.5
        s, k = (-1, i) if i < 3 else (1, 5 - i)
        post = head + tilt @ V(s * 0.023, 0.034 + k * 0.045, 0.007)
        m.rod("silver", post, post + tilt @ V(0, 0, 0.012), 0.0032, 10)
        m.rod("silver", post - tilt @ V(s * -0.008, 0, 0.012), post - tilt @ V(s * -0.026, 0, 0.012), 0.002, 8)
        m.ball("pearl", post - tilt @ V(s * -0.033, 0, 0.012), 0.0085, 10, 0.45, tilt @ V(0, 0, 1))
        thick = (0.0008, 0.0007, 0.0006, 0.0005, 0.00035, 0.0003)[i]
        top = at(0, 0.215) + 0.026
        m.tube("steel", [post + tilt @ V(0, 0, 0.008), (x * 0.0068, nut + 0.003, lean(nut) + 0.0105), (x * 0.0104, 0.215, top), (x * 0.0095, 0.115, at(0, 0.115) + 0.014)], thick, 5)
    m.box("ebony", (0.13, 0.011, 0.016), (0, 0.215, at(0.04, 0.215) + 0.009), edge=0.003).box("ebony", (0.074, 0.009, 0.011), (0, 0.215, at(0, 0.215) + 0.0195), edge=0.003)
    for s in (-1, 1):
        m.lathe("silver", [(0, -0.002), (0.008, -0.002), (0.008, 0.002), (0, 0.002)], (s * 0.044, 0.215, at(0.04, 0.215) + 0.018), sides=14)
    for i in range(7): # A tailpiece like a harp
        x = (i - 3) * 0.0105
        m.tube("lacquer", smooth([(x * 0.7, 0.0, 0.018 + depth * 0.2), (x * 0.8, 0.012, depth / 2 + 0.013), (x, 0.112, at(0, 0.112) + 0.012)]), 0.0018, 6)
    m.box("lacquer", (0.076, 0.011, 0.006), (0, 0.114, at(0, 0.114) + 0.012), edge=0.002).box("lacquer", (0.05, 0.01, 0.006), (0, 0.045, at(0, 0.045) + 0.011), edge=0.002)
    m.slab("ebony", [(0.03, 0.4), (0.063, 0.38), (0.075, 0.3), (0.062, 0.2), (0.042, 0.2), (0.032, 0.3)], 0.003, None, (0, 0, at(0.05, 0.3) + 0.012)) # The pick guard.
    m.box("steel", (0.062, 0.022, 0.016), (0, 0.372, lean(end) - 0.002), edge=0.003) # A pickup hung at the end of the board.
    for i in range(6):
        m.rod("silver", ((i - 2.5) * 0.0098, 0.372, lean(end) + 0.006), ((i - 2.5) * 0.0098, 0.372, lean(end) + 0.0075), 0.0022, 8)
    for y in (0.09, 0.14):
        m.lathe("ivory", [(0.011, 0), (0.0115, 0.004), (0.009, 0.013), (0, 0.014)], (0.135, y, at(0.135, y)), (0.1, 0, 1), 16)
    m.lathe("silver", [(0, 0), (0.006, 0.001), (0.004, 0.008), (0.008, 0.014), (0, 0.017)], (0, 0.003, 0), (0, -1, 0), 12)
    save("guitar", {"guitar": m})


# --- Drums

def shell(m, at, way, r, long, sides=40, lugs=8, heads=("skin", "skin")):
    m.at, m.m = V(*at), aim(way)
    w = np.arange(sides + 1) * 2 * math.pi / sides
    ring = np.stack([np.sin(w), np.zeros(sides + 1), np.cos(w)], 1)
    rows = [ring * r + V(0, y, 0) for y in (0.012, long - 0.012)]
    m.rings("shell", rows, [ring, ring], False, uv=np.vstack([np.column_stack([w * r * 4, np.full(sides + 1, y * 4)]) for y in (0, long)]), color=(1, 1, 1))
    for y, s, head in ((0, -1, heads[0]), (long, 1, heads[1])):
        if head:
            m.lathe(head, [(r * 0.985, 0), (r * 0.8, 0.0012), (0, 0.0015)] if s > 0 else [(0, -0.0015), (r * 0.8, -0.0012), (r * 0.985, 0)], (0, y, 0), sides=sides)
        m.lathe("steel", [(r * 0.985, -0.006), (r + 0.008, -0.006), (r + 0.009, 0.0), (r + 0.009, 0.016), (r + 0.003, 0.018), (r * 0.985, 0.006)] if s < 0 else [(r * 0.985, -0.006), (r + 0.003, -0.018), (r + 0.009, -0.016), (r + 0.009, 0), (r + 0.008, 0.006), (r * 0.985, 0.006)], (0, y, 0), sides=sides)
    for k in range(lugs):
        a = 2 * math.pi * (k + 0.5) / lugs
        d = V(math.sin(a), 0, math.cos(a))
        m.rod("steel", d * (r + 0.013) + V(0, -0.004, 0), d * (r + 0.013) + V(0, long + 0.004, 0), 0.0028, 6)
        m.lathe("steel", [(0, 0), (0.007, 0.003), (0.0085, 0.02), (0.0085, min(0.06, long * 0.6) - 0.02), (0.007, min(0.06, long * 0.6) - 0.003), (0, min(0.06, long * 0.6))], d * (r + 0.006) + V(0, long / 2 - min(0.06, long * 0.6) / 2, 0), sides=10)
        for y in (-0.008, long + 0.004):
            m.box("steel", (0.009, 0.006, 0.009), d * (r + 0.013) + V(0, y, 0))
    m.place()


def cymbal(m, at, r, lean=0.0, y_turn=0.0):
    t = turn(lean, y_turn)
    way = t @ V(0, 1, 0)
    rows = [(0.004, 0.0), (r * 0.09, -0.002), (r * 0.17, -0.012), (r * 0.2, -0.0185)]
    rows += [(r * (0.2 + 0.8 * i / 9), -0.0185 - 0.024 * (i / 9) ** 1.4 + (0.0004 if i % 2 else -0.0004)) for i in range(1, 10)]
    m.lathe("cymbal", rows[::-1], at, way, 44)
    m.lathe("cymbal", [(q[0], q[1] - 0.0014) for q in rows], at, way, 44)
    m.lathe("felt", [(0, 0), (0.014, 0), (0.014, 0.008), (0, 0.01)], V(*at) + way * 0.0, way, 12)
    m.lathe("steel", [(0.003, 0), (0.003, 0.03), (0, 0.031)], V(*at) + way * 0.008, way, 8).box("steel", (0.028, 0.004, 0.006), V(*at) + way * 0.024, t)
    return way


def tripod(m, x, z, top, spread=0.23, height=0.2, r=0.0095, spin=0.0):
    m.rod("steel", (x, 0.09, z), (x, min(0.55, top), z), r, 12)
    if top > 0.55:
        m.rod("steel", (x, 0.5, z), (x, top, z), r * 0.68, 10).lathe("steel", [(r, 0), (r + 0.005, 0.002), (r + 0.005, 0.03), (r, 0.032)], (x, 0.53, z), sides=12).box("steel", (0.03, 0.012, 0.005), (x + 0.022, 0.546, z))
    m.lathe("steel", [(r, 0), (r + 0.006, 0.002), (r + 0.006, 0.026), (r, 0.028)], (x, height + 0.03, z), sides=12)
    for k in range(3):
        a = math.radians(spin + 120 * k)
        d = V(math.sin(a), 0, math.cos(a))
        foot = V(x, 0.008, z) + d * spread
        m.rod("steel", V(x, height + 0.04, z) + d * r, foot + d * 0.01, 0.0055, 8).rod("steel", V(x, 0.1, z) + d * r, V(x, 0.0, z) + d * spread * 0.55 + V(0, (height + 0.04) * 0.45, 0), 0.004, 6)
        m.ball("rubber", foot + V(0, 0.003, 0) + d * 0.012, 0.0115, 10)


def drums():
    """Seen from the front, the audience is at +Z and the drummer sits at -Z."""
    m = Mesh()
    R = 0.305 # A 24-inch bass drum
    shell(m, (0, R + 0.03, 0.02), (0, 0, 1), R, 0.36, 56, 10, ("skin", "skin"))
    for s in (-1, 1): # Spurs
        m.rod("steel", (s * (R - 0.03), 0.2, 0.3), (s * (R + 0.09), 0.004, 0.36), 0.0055, 8).ball("rubber", (s * (R + 0.09), 0.008, 0.36), 0.012, 8)
    # Pedal
    m.box("dull", (0.085, 0.009, 0.25), (0.0, 0.05, -0.16), turn(12), edge=0.002).box("steel", (0.1, 0.008, 0.06), (0, 0.006, -0.27), edge=0.002).box("steel", (0.1, 0.006, 0.05), (0, 0.004, -0.035))
    for s in (-1, 1):
        m.rod("steel", (s * 0.055, 0, -0.035), (s * 0.055, 0.22, -0.035), 0.0065, 10)
    m.rod("steel", (-0.06, 0.215, -0.035), (0.06, 0.215, -0.035), 0.005, 10).rod("steel", (0.012, 0.215, -0.035), (0.012, 0.39, -0.06), 0.0032, 8).ball("felt", (0.012, 0.395, -0.06), 0.03, 14, 0.8, (0, 0, 1)).rod("rubber", (0, 0.1, -0.05), (0, 0.215, -0.05), 0.004, 6)
    # Toms: one on the bass drum, one on the floor.
    tom = turn(-20, 12)
    shell(m, (0.12, 0.7, 0.03), tom @ V(0, 1, 0), 0.165, 0.2, 40, 6)
    m.rod("steel", (0.1, 0.6, 0.14), (0.11, 0.78, 0.13), 0.008, 10).box("steel", (0.07, 0.03, 0.045), (0.1, 0.655, 0.14), edge=0.006)
    shell(m, (-0.45, 0.2, -0.32), (0, 1, 0), 0.205, 0.4, 44, 8)
    for k in range(3):
        a = math.radians(20 + 120 * k)
        d = V(math.sin(a), 0, math.cos(a)) * 0.222
        m.rod("steel", V(-0.45, 0.008, -0.32) + d, V(-0.45, 0.42, -0.32) + d, 0.0055, 8).ball("rubber", V(-0.45, 0.01, -0.32) + d, 0.0125, 10).box("steel", (0.028, 0.045, 0.028), V(-0.45, 0.34, -0.32) + d, edge=0.004)
    # Snare on its stand, strainer and wires.
    snare = turn(-5, 0)
    tripod(m, 0.3, -0.36, 0.47, 0.19, 0.17, spin=30)
    for k in range(3):
        a = math.radians(30 + 120 * k)
        d = V(math.sin(a), 0, math.cos(a))
        m.tube("steel", smooth([V(0.3, 0.45, -0.36), V(0.3, 0.485, -0.36) + d * 0.1, V(0.3, 0.505, -0.36) + d * 0.18, V(0.3, 0.535, -0.36) + d * 0.186]), 0.005, 6)
    shell(m, (0.3, 0.52, -0.36), snare @ V(0, 1, 0), 0.178, 0.14, 44, 8)
    m.box("steel", (0.03, 0.09, 0.014), (0.3 + 0.15, 0.59, -0.36 - 0.115), turn(0, 127), edge=0.004)
    # Cymbals
    tripod(m, -0.36, 0.22, 1.04, 0.25)
    ride = V(-0.36, 1.06, 0.18)
    m.rod("steel", (-0.36, 1.02, 0.22), ride, 0.0065, 8).ball("steel", (-0.36, 1.03, 0.216), 0.013, 10)
    cymbal(m, ride + V(0, 0.012, 0), 0.25, -16, -20)
    tripod(m, 0.46, 0.2, 1.2, 0.25, spin=40)
    m.ball("steel", (0.46, 1.2, 0.2), 0.013, 10)
    cymbal(m, (0.46, 1.222, 0.19), 0.2, -18, 24)
    # Hi-hat
    tripod(m, 0.6, -0.42, 0.79, 0.2, spin=60)
    m.rod("steel", (0.6, 0.75, -0.42), (0.6, 1.0, -0.42), 0.0032, 8)
    cymbal(m, (0.6, 0.872, -0.42), 0.178)
    m.lathe("cymbal", [(0.004, 0), (0.03, 0.002), (0.036, 0.0155), (0.178, 0.034), (0.178, 0.0355), (0.036, 0.018), (0.004, 0.002)], (0.6, 0.79, -0.42), sides=40)
    m.box("dull", (0.08, 0.008, 0.24), (0.6, 0.045, -0.56), turn(10, 0), edge=0.002).box("steel", (0.09, 0.006, 0.05), (0.6, 0.004, -0.68))
    # The stool
    stool = Mesh()
    tripod(stool, 0.02, -0.86, 0.46, 0.22, spin=60)
    stool.lathe("felt", [(0, 0.455), (0.155, 0.455), (0.17, 0.47), (0.172, 0.5), (0.155, 0.52), (0, 0.528)], (0.02, 0, -0.86), sides=32).lathe("steel", [(0.165, 0.448), (0.174, 0.45), (0.174, 0.466), (0.165, 0.468)], (0.02, 0, -0.86), sides=32)
    stick = Mesh().lathe("hickory", [(0, 0), (0.006, 0.002), (0.0072, 0.012), (0.0072, 0.26), (0.0036, 0.375), (0.003, 0.382), (0.005, 0.39), (0.005, 0.397), (0, 0.402)], (0, 0, 0.08), (0, 0, -1), 12)
    save("drums", {"kit": m, "stool": stool, "stick": stick})


# --- What holds them, and the singer's microphone

def stands():
    trumpet_ = Mesh()
    t = trumpet_
    t.lathe("iron", [(0, 0), (0.035, 0), (0.036, 0.006), (0.012, 0.012), (0.008, 0.02), (0.0065, 0.16), (0.013, 0.2), (0.016, 0.23), (0, 0.235)], sides=20)
    for k in range(5):
        a = 2 * math.pi * k / 5
        d = V(math.sin(a), 0, math.cos(a))
        t.tube("iron", smooth([V(0, 0.014, 0), d * 0.05 + V(0, 0.02, 0), d * 0.105 + V(0, 0.005, 0)]), 0.0055, 6).ball("rubber", d * 0.107 + V(0, 0.006, 0), 0.008, 8)
    t.lathe("felt", [(0.0145, 0.2), (0.0175, 0.215), (0.0165, 0.236), (0, 0.243)], sides=16)
    clarinet_ = Mesh()
    c = clarinet_
    c.lathe("iron", [(0, 0), (0.03, 0), (0.03, 0.006), (0.009, 0.012), (0.0075, 0.05), (0.009, 0.1), (0, 0.112)], sides=18)
    for k in range(5):
        a = 2 * math.pi * k / 5
        d = V(math.sin(a), 0, math.cos(a))
        c.tube("iron", smooth([V(0, 0.012, 0), d * 0.045 + V(0, 0.016, 0), d * 0.09 + V(0, 0.005, 0)]), 0.005, 6).ball("rubber", d * 0.092 + V(0, 0.005, 0), 0.007, 8)
    trombone_ = Mesh()
    b = trombone_
    tripod(b, 0, 0, 0.78, 0.23, 0.16, 0.008)
    b.lathe("iron", [(0.006, 0.76), (0.03, 0.78), (0.052, 0.81), (0.054, 0.822), (0.02, 0.83), (0, 0.832)], sides=20).lathe("felt", [(0.05, 0.815), (0.055, 0.822), (0.046, 0.829), (0.02, 0.832)], sides=20)
    tenor_ = Mesh()
    s = tenor_
    for k in (-1, 1):
        s.tube("iron", smooth([(k * 0.16, 0.012, 0.16), (k * 0.085, 0.13, 0.1), (k * 0.06, 0.3, 0.03), (k * 0.045, 0.52, -0.06)]), 0.007, 8).ball("rubber", (k * 0.161, 0.012, 0.162), 0.012, 8)
        s.tube("rubber", smooth([(k * 0.045, 0.52, -0.06), (k * 0.043, 0.54, -0.03), (k * 0.036, 0.548, -0.004)]), 0.009, 8)
        s.tube("rubber", smooth([(k * 0.071, 0.21, 0.065), (k * 0.055, 0.17, 0.11), (k * 0.05, 0.19, 0.185)]), 0.009, 8)
    s.tube("iron", smooth([(0, 0.3, 0.02), (0, 0.16, -0.05), (0, 0.012, -0.2)]), 0.007, 8).ball("rubber", (0, 0.012, -0.201), 0.012, 8)
    s.rod("iron", (-0.06, 0.3, 0.03), (0.06, 0.3, 0.03), 0.006).rod("iron", (-0.046, 0.52, -0.06), (0.046, 0.52, -0.06), 0.006)
    guitar_ = Mesh()
    g = guitar_
    for k in (-1, 1):
        g.tube("iron", smooth([(k * 0.2, 0.01, 0.13), (k * 0.1, 0.16, 0.03), (k * 0.03, 0.42, -0.07), (0, 0.5, -0.09)]), 0.007, 8).ball("rubber", (k * 0.201, 0.012, 0.131), 0.012, 8)
        g.tube("rubber", smooth([(k * 0.085, 0.2, 0.015), (k * 0.085, 0.19, 0.07), (k * 0.085, 0.215, 0.12)]), 0.009, 8)
        g.tube("rubber", smooth([(k * 0.03, 0.42, -0.075), (k * 0.09, 0.44, -0.045), (k * 0.12, 0.44, -0.03)]), 0.009, 8)
    g.tube("iron", smooth([(0, 0.5, -0.09), (0, 0.3, -0.17), (0, 0.01, -0.27)]), 0.007, 8).ball("rubber", (0, 0.012, -0.271), 0.012, 8).rod("iron", (-0.085, 0.2, 0.012), (0.085, 0.2, 0.012), 0.006)
    bass_ = Mesh()
    h = bass_
    for k in (-1, 1): # A low cradle: the bass stands on its pin and leans into the arms.
        h.tube("iron", smooth([(k * 0.36, 0.012, 0.1), (k * 0.3, 0.16, -0.08), (k * 0.2, 0.5, -0.17), (0, 0.9, -0.2)]), 0.011, 10).ball("rubber", (k * 0.361, 0.014, 0.103), 0.018, 8)
        h.tube("rubber", smooth([(k * 0.2, 0.5, -0.17), (k * 0.36, 0.52, -0.12), (k * 0.375, 0.52, 0.0), (k * 0.36, 0.52, 0.04)]), 0.013, 8)
    h.tube("iron", smooth([(0, 0.9, -0.2), (0, 0.5, -0.29), (0, 0.012, -0.4)]), 0.011, 10).ball("rubber", (0, 0.014, -0.401), 0.018, 8).tube("rubber", smooth([(-0.12, 1.0, -0.13), (0, 0.98, -0.16), (0.12, 1.0, -0.13)]), 0.013, 8).rod("iron", (0, 0.9, -0.2), (0, 0.98, -0.165), 0.01)
    save("stands", {"trumpet": trumpet_, "clarinet": clarinet_, "trombone": trombone_, "tenor": tenor_, "guitar": guitar_, "bass": bass_})


def microphone():
    """A ribbon microphone on a round-footed stand. The singer is at -Z."""
    m = Mesh()
    m.lathe("iron", [(0, 0), (0.148, 0), (0.15, 0.008), (0.142, 0.018), (0.1, 0.03), (0.05, 0.036), (0.022, 0.05), (0.0125, 0.062), (0.0125, 0.92), (0.017, 0.925), (0.0175, 0.965), (0.012, 0.972), (0.0082, 0.974)], sides=36)
    for y in (0.02, 0.034):
        m.lathe("steel", [(0.144 if y < 0.03 else 0.052, 0), (0.146 if y < 0.03 else 0.054, 0.002), (0.143 if y < 0.03 else 0.05, 0.005)], (0, y - 0.003, 0), sides=36)
    m.lathe("steel", [(0.0082, 0.97), (0.0082, 1.245), (0.013, 1.25), (0.013, 1.275), (0, 1.277)], sides=14)
    lean = turn(8)
    m.place((0, 1.36, 0), lean)
    for s in (-1, 1): # The yoke
        m.tube("steel", smooth([(0, -0.087, 0), (s * 0.03, -0.085, 0), (s * 0.062, -0.062, 0), (s * 0.0665, 0.0, 0)]), 0.0045, 8).lathe("steel", [(0, 0), (0.009, 0), (0.009, 0.005), (0.005, 0.009), (0, 0.009)], (s * 0.062, 0, 0), (s, 0, 0), 14)
    m.rod("steel", (0, -0.093, 0), (0, -0.08, 0), 0.009, 12)
    o = 0.056
    outline = [(-o, -0.05), (-0.03, -0.077), (0.03, -0.077), (o, -0.05), (o, 0.085), (0.034, 0.112), (-0.034, 0.112), (-o, 0.085)]
    m.slab("iron", [(x * 0.9, y * 0.94) for x, y in outline], 0.05) # Dark behind the slots
    for i in range(20): # The grille: a cage of bars, bright on the edges
        y = -0.046 + i * 0.0072
        half = o if y < 0.085 else np.interp(y, [0.085, 0.112], [o, 0.034])
        for s in (-1, 1):
            m.tube("steel", [(-half, y, s * 0.021), (-half + 0.008, y, s * 0.0285), (half - 0.008, y, s * 0.0285), (half, y, s * 0.021)], 0.0013, 5)
    for s in (-1, 1):
        m.box("steel", (0.005, 0.148, 0.05), (s * (o - 0.0005), 0.017, 0), edge=0.0015)
        m.box("lacquer", (0.05, 0.015, 0.002), (0, -0.058, s * 0.0262)).box("steel", (0.008, 0.115, 0.004), (0, 0.022, s * 0.029), edge=0.001)
        m.box("steel", (0.036, 0.005, 0.05), (s * 0.044, 0.0985, 0), turn(0, 0, -s * 50), edge=0.001).box("steel", (0.036, 0.005, 0.05), (s * 0.044, -0.0635, 0), turn(0, 0, s * 46), edge=0.001)
    m.box("steel", (0.07, 0.005, 0.05), (0, 0.112, 0), edge=0.001).box("steel", (0.062, 0.005, 0.05), (0, -0.077, 0), edge=0.001)
    m.place()
    cable = smooth([(0.01, 1.27, 0.012), (0.03, 1.2, 0.02), (0.018, 0.95, 0.016), (0.024, 0.5, 0.012), (0.03, 0.12, 0.03), (0.12, 0.03, 0.11), (0.26, 0.007, 0.13), (0.36, 0.006, 0.05), (0.42, 0.006, -0.12)], 5)
    m.tube("rubber", cable, 0.0038, 6)
    save("microphone", {"microphone": m})


def cover():
    """A dust sheet over the drums, for when there is no band here."""
    m = Mesh()
    bumps = [(0, 0.1, 0.33, 0.7), (0.12, 0.03, 0.2, 0.9), (-0.36, 0.18, 0.24, 1.06), (0.46, 0.19, 0.2, 1.17), (0.6, -0.42, 0.17, 0.98), (0.3, -0.36, 0.18, 0.7), (-0.45, -0.32, 0.22, 0.64), (0.02, 0.04, 0.13, 1.0)]

    def height(x, z):
        return max(max(h - 1.6 * max(math.hypot(x - bx, z - bz) - r, 0) for bx, bz, r, h in bumps), 0.0)

    ring = lambda a: V(0.03 + math.cos(a) * 0.86 * (1 + 0.05 * math.sin(3 * a)), 0, -0.05 + math.sin(a) * 0.66 * (1 + 0.05 * math.cos(2 * a)))
    n, rows = 120, []
    for i in range(20): # From the middle out to the edge
        t = i / 19
        row = []
        for k in range(n):
            a = 2 * math.pi * k / n
            p = V(0.03, 0, -0.05) + (ring(a) - V(0.03, 0, -0.05)) * t * 0.93
            row.append(V(p[0], height(p[0], p[2]) + 0.012, p[2]))
        rows.append(row)
    rows = np.array(rows)
    for _ in range(5): # Cloth bridges the hollows.
        soft = (np.roll(rows[:, :, 1], 1, 1) + np.roll(rows[:, :, 1], -1, 1) + np.vstack([rows[:1, :, 1], rows[:-1, :, 1]]) + np.vstack([rows[1:, :, 1], rows[-1:, :, 1]])) / 4
        rows[:, :, 1] = np.maximum(soft, rows[:, :, 1] - 0.012)
    rows[0, :, 1] = rows[0, :, 1].mean()
    edge = rows[-1]
    skirt = []
    for i in range(1, 9): # It falls in folds.
        t, row = i / 8, []
        for k in range(n):
            a = 2 * math.pi * k / n
            fold = (0.035 * math.sin(a * 17 + math.sin(a * 5)) + 0.015 * math.sin(a * 31)) * t
            p = edge[k] + unit(ring(a) - V(0.03, 0, -0.05)) * (0.05 * math.sin(t * 1.6) + fold)
            row.append(V(p[0], edge[k][1] * (1 - t) + 0.012 + 0.008 * math.sin(a * 9) ** 2, p[2]))
        skirt.append(row)
    rows = np.concatenate([rows, np.array(skirt)])
    dy, dx = np.gradient(rows, axis=0), np.roll(rows, -1, 1) - np.roll(rows, 1, 1)
    normal = np.cross(dx, dy)
    normal[0] = (0, 1, 0)
    out = normal[..., 1:2] * 1.0 + ((rows - V(0.03, 0.3, -0.05)) * normal).sum(2, keepdims=True)
    normal = np.where(out < 0, -normal, normal)
    m.rings("sheet", rows, normal)
    save("cover", {"cover": m})


ALL = [cover, trumpet, trombone, tenor, clarinet, bass, guitar, drums, stands, microphone]
if __name__ == "__main__":
    for make in ALL:
        if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
            make()
