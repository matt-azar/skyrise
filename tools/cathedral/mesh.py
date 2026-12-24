"""Builds .glb models for the cathedral: cut stone, moldings swept along arches, turned and lofted parts.

  sys.path.insert(0, "tools/cathedral"); from mesh import *
  m = Mesh()
  m.slab(polygon, depth, "cathedral_ashlar")          a shapely outline with holes in x and y, given depth along z
  m.sweep(path, profile, "cathedral_carved")          a molding along a path
  m.lathe(outline, (0, 0, 0), "cathedral_carved")     [radius, height] points, bottom to top on the outside
  write("piers", {"pier": m})                         art/models/cathedral/piers.glb and how Godot imports it

Meters, +Y up. A material is the name of a file in art/materials. Those that are triplanar need no uv.
Needs numpy, shapely and mapbox_earcut.
"""
import json
import math
import struct
from pathlib import Path

import mapbox_earcut
import numpy as np
from shapely.geometry import MultiPolygon, Point, Polygon, box as rect
from shapely.geometry.polygon import orient
from shapely.ops import unary_union

ROOT = Path(__file__).resolve().parents[2]


def pointed(half, rise, steps=12):
    """The right half of a pointed arch as [x, y] from its springing (half, 0) to its point (0, rise). Round if they are equal."""
    if rise <= half:
        t = np.linspace(0, math.pi / 2, steps + 1)
        return np.stack([half * np.cos(t), rise * np.sin(t)], 1)
    c = (rise * rise - half * half) / (2 * half)
    r = half + c
    t = np.linspace(0, math.atan2(rise, c), steps + 1)
    return np.stack([r * np.cos(t) - c, r * np.sin(t)], 1)


def arch(half, rise, at=(0.0, 0.0), steps=12):
    """A whole arch, from its right springing over the top to the left one."""
    right = pointed(half, rise, steps)
    left = right[::-1][1:] * [-1, 1]
    return np.vstack([right, left]) + np.asarray(at, float)


def opening(half, spring, rise, sill=0.0, at=0.0, steps=12):
    """An arched hole as a shapely polygon: from the sill up to `spring`, then an arch."""
    return Polygon([(at + half, sill), *arch(half, rise, (at, spring), steps), (at - half, sill)])


def foil(x, y, r, lobes=4, turn=0.0, steps=10):
    """A round of `lobes` petals, for tracery."""
    d = r * (0.5 if lobes > 3 else 0.46)
    return unary_union([Point(x + d * math.cos(turn + 2 * math.pi * i / lobes), y + d * math.sin(turn + 2 * math.pi * i / lobes)).buffer(r - d, steps) for i in range(lobes)] + [Point(x, y).buffer(d * 0.8, steps)])


def turn(x=0, y=0, z=0):
    """Rotation in degrees, about z first, then x, then y, as Godot does."""
    a, b, c = (math.radians(q) for q in (x, y, z))
    rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return ry @ rx @ rz


class Mesh:
    def __init__(self):
        self.parts = {} # Lists of (points, normals, uvs, triangles) by material

    def add(self, material, points, triangles, normals=None, uv=None):
        p, t = np.asarray(points, float).reshape(-1, 3), np.asarray(triangles, int).reshape(-1, 3)
        f = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
        t, f = t[np.linalg.norm(f, axis=1) > 1e-9], f[np.linalg.norm(f, axis=1) > 1e-9]
        if normals is None:
            normals = np.zeros_like(p)
            for i in range(3):
                np.add.at(normals, t[:, i], f)
        n = np.asarray(normals, float).reshape(-1, 3)
        n = n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)
        self.parts.setdefault(material, []).append((p, n, np.zeros((len(p), 2)) if uv is None else np.asarray(uv, float).reshape(-1, 2), t))
        return self

    def triangles(self):
        return sum(len(q[3]) for ps in self.parts.values() for q in ps)

    def placed(self, other, at=(0, 0, 0), basis=None, scale=1.0):
        """Adds a copy of another mesh. A basis with a mirror in it is fine."""
        basis = np.eye(3) if basis is None else np.asarray(basis, float)
        flip = np.linalg.det(basis) < 0
        for m, ps in other.parts.items():
            for p, n, uv, t in ps:
                self.parts.setdefault(m, []).append(((p * scale) @ basis.T + np.asarray(at, float), n @ basis.T, uv, t[:, ::-1] if flip else t))
        return self

    def grid(self, points, material, flip=False, closed=False, uv=None):
        """A smooth sheet through rows of points[i][j]. It faces the way (next i) x (next j) points."""
        p = np.asarray(points, float)
        if closed:
            p = np.concatenate([p, p[:, :1]], 1)
        n, m = p.shape[:2]
        i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing="ij")
        a = (i * m + j).ravel()
        t = np.stack([a, a + m, a + m + 1, a, a + m + 1, a + 1], 1).reshape(-1, 3)
        flat = p.reshape(-1, 3)
        f = np.cross(flat[t[:, 1]] - flat[t[:, 0]], flat[t[:, 2]] - flat[t[:, 0]])
        normals = np.zeros_like(flat)
        for k in range(3):
            np.add.at(normals, t[:, k], f)
        if closed:
            q = normals.reshape(n, m, 3)
            q[:, 0] = q[:, -1] = q[:, 0] + q[:, -1]
        return self.add(material, flat, t[:, ::-1] if flip else t, -normals if flip else normals, uv)

    def slab(self, shape, depth, material, z=0.0, edge=None, faces="both", at=(0, 0, 0), basis=None):
        """A flat outline with holes, centered on z. `edge` gives its cut sides another material, and
        `faces` can be "both", "front" (+z), "back" or "none"."""
        own = Mesh()
        shapes = [q for q in (shape.geoms if isinstance(shape, MultiPolygon) or hasattr(shape, "geoms") else [shape]) if isinstance(q, Polygon) and q.area > 1e-7]
        for one in shapes:
            one = orient(one)
            rings = [np.array(one.exterior.coords)[:-1]] + [np.array(q.coords)[:-1] for q in one.interiors]
            flat = np.vstack(rings)
            t = mapbox_earcut.triangulate_float64(flat, np.cumsum([len(q) for q in rings]).astype("uint32")).reshape(-1, 3).astype(int)
            u, v = flat[t[:, 1]] - flat[t[:, 0]], flat[t[:, 2]] - flat[t[:, 0]]
            back = u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0] < 0
            t[back] = t[back][:, ::-1]
            for side in (1, -1):
                if faces == "both" or faces == ("front" if side > 0 else "back"):
                    p = np.column_stack([flat, np.full(len(flat), z + side * depth / 2)])
                    own.add(material, p, t if side > 0 else t[:, ::-1], np.tile([0, 0, side], (len(p), 1)))
            for ring in rings:
                self._sides(own, ring, z, depth, edge or material)
        return self.placed(own, at, basis)

    @staticmethod
    def _sides(own, ring, z, depth, material):
        """The cut edge around a ring that runs counter-clockwise outside, clockwise in holes. Gentle corners are smooth."""
        n = len(ring)
        along = np.roll(ring, -1, 0) - ring
        out = np.column_stack([along[:, 1], -along[:, 0]])
        out /= np.linalg.norm(out, axis=1, keepdims=True) + 1e-12
        ps, ns, ts = [], [], []
        for i in range(n):
            j = (i + 1) % n
            before, after = out[i - 1], out[j]
            a = out[i] + before if out[i] @ before > 0.85 else out[i]
            b = out[i] + after if out[i] @ after > 0.85 else out[i]
            k = len(ps)
            for q, m, side in ((ring[i], a, -1), (ring[j], b, -1), (ring[j], b, 1), (ring[i], a, 1)):
                ps.append((q[0], q[1], z + side * depth / 2))
                ns.append((m[0], m[1], 0))
            ts += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
        own.add(material, ps, ts, ns)

    def sweep(self, path, profile, material, up=(0, 1, 0), closed=False, caps=False, sharp=35):
        """A molding along a path of [x, y, z]. `profile` is a closed outline of [side, out]: side is
        along path x up, out is along up, as near to it as the path allows. Corners sharper than `sharp` stay sharp."""
        p = np.asarray(path, float)
        n = len(p)
        nexts, lasts = (np.roll(p, -1, 0), np.roll(p, 1, 0)) if closed else (np.vstack([p[1:], 2 * p[-1:] - p[-2:-1]]), np.vstack([2 * p[:1] - p[1:2], p[:-1]]))
        ahead, behind = nexts - p, p - lasts
        ahead /= np.linalg.norm(ahead, axis=1, keepdims=True)
        behind /= np.linalg.norm(behind, axis=1, keepdims=True)
        along = ahead + behind
        along /= np.linalg.norm(along, axis=1, keepdims=True)
        up = np.broadcast_to(np.asarray(up, float), p.shape)
        side = np.cross(along, up)
        side /= np.linalg.norm(side, axis=1, keepdims=True) + 1e-12
        out = np.cross(side, along)
        miter = 1 / np.clip((along * ahead).sum(1), 0.35, 1) # Corners keep their width, in the plane they turn in.
        bend = ahead - behind
        level = np.abs((bend * side).sum(1)) > np.abs((bend * out).sum(1))
        q = np.asarray(profile, float)
        area = np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1])
        if area < 0:
            q = q[::-1]
        m = len(q)
        rows = p[:, None] + side[:, None] * (q[None, :, :1] * np.where(level, miter, 1)[:, None, None]) + out[:, None] * (q[None, :, 1:] * np.where(level, 1, miter)[:, None, None])
        if closed:
            rows = np.concatenate([rows, rows[:1]])
        edges = np.roll(q, -1, 0) - q
        edges /= np.linalg.norm(edges, axis=1, keepdims=True) + 1e-12
        smooth = [edges[i - 1] @ edges[i] > math.cos(math.radians(sharp)) for i in range(m)]
        first = next((i for i in range(m) if not smooth[i]), 0)
        run = [first]
        for k in range(1, m + 1):
            i = (first + k) % m
            run.append(i)
            if k == m or not smooth[i]:
                self.grid(rows[:, run], material, flip=True)
                run = [i]
        if caps and not closed:
            shape = orient(Polygon(q))
            flat = np.array(shape.exterior.coords)[:-1]
            t = mapbox_earcut.triangulate_float64(flat, np.array([len(flat)], "uint32")).reshape(-1, 3).astype(int)
            for i, way in ((0, -1), (n - 1, 1)):
                ring = p[i] + flat[:, :1] * side[i] + flat[:, 1:] * out[i]
                f = np.cross(ring[t[0][1]] - ring[t[0][0]], ring[t[0][2]] - ring[t[0][0]])
                self.add(material, ring, t if f @ along[i] * way > 0 else t[:, ::-1], np.tile(along[i] * way, (len(ring), 1)))
        return self

    def tube(self, path, radius, material, sides=8, caps=True):
        """A round bar along a path, with one radius or one for each point."""
        p = np.asarray(path, float)
        r = np.broadcast_to(np.asarray(radius, float), (len(p),))
        along = np.gradient(p, axis=0)
        along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-12
        across = np.cross(along[0], (0, 1, 0) if abs(along[0][1]) < 0.9 else (1, 0, 0))
        rows = []
        for i in range(len(p)):
            across = across - along[i] * (across @ along[i])
            across /= np.linalg.norm(across)
            up = np.cross(across, along[i])
            a = 2 * math.pi * np.arange(sides) / sides
            rows.append(p[i] + (np.cos(a)[:, None] * across + np.sin(a)[:, None] * up) * r[i])
        self.grid(rows, material, closed=True)
        if caps:
            for i, way in ((0, -1), (-1, 1)):
                if r[i] > 1e-4:
                    ring = np.vstack([rows[i], p[i]])
                    t = np.array([[sides, k, (k + 1) % sides] for k in range(sides)])
                    f = np.cross(ring[0] - p[i], ring[1] - p[i])
                    self.add(material, ring, t if f @ along[i] * way > 0 else t[:, ::-1], np.tile(along[i] * way, (sides + 1, 1)))
        return self

    def lathe(self, outline, at, material, sides=16, basis=None, sharp=35, scale=(1, 1, 1), turned=0.0):
        """Spins [radius, height] points, bottom to top on the outside. Few `sides` make a prism, such as 8, with flat faces."""
        o = np.asarray(outline, float)
        runs, run = [], [o[0]]
        for i in range(1, len(o)):
            run.append(o[i])
            if i < len(o) - 1:
                u, v = o[i] - o[i - 1], o[i + 1] - o[i]
                if u @ v < math.cos(math.radians(sharp)) * np.linalg.norm(u) * np.linalg.norm(v):
                    runs.append(run)
                    run = [o[i]]
        runs.append(run)
        basis = np.eye(3) if basis is None else basis
        a = 2 * math.pi * np.arange(sides) / sides + math.radians(turned)
        for run in runs:
            rows = np.array([[(r * math.sin(q) * scale[0], y * scale[1], r * math.cos(q) * scale[2]) for q in a] for r, y in run]) @ basis.T + np.asarray(at, float)
            if sides > 9:
                self.grid(rows, material, flip=True, closed=True)
            else:
                for k in range(sides):
                    self.grid(rows[:, [k, (k + 1) % sides]], material, flip=True)
        return self

    def box(self, size, at, material, basis=None):
        """A block, centered on `at`."""
        w, h, d = np.asarray(size, float)
        return self.slab(rect(-w / 2, -h / 2, w / 2, h / 2), d, material, at=at, basis=basis)

    def ball(self, radius, at, material, sides=12):
        r = np.broadcast_to(np.asarray(radius, float), (3,))
        q = np.linspace(-math.pi / 2, math.pi / 2, max(4, sides // 2) + 1)
        return self.lathe(np.stack([np.cos(q), np.sin(q)], 1), at, material, sides, sharp=180, scale=r)


def write(name, nodes, bake=2, texel=0.2, folder="cathedral", lods=True):
    """Writes art/models/<folder>/<name>.glb and how Godot should import it. nodes is {name: mesh}.
    bake: 2 takes a baked lightmap, 3 is lit by the floor's light probes, for small or moving things."""
    out = ROOT / "art/models" / folder
    out.mkdir(parents=True, exist_ok=True)
    data, views, accessors, used, meshes = bytearray(), [], [], [], []

    def put(a, kind, target):
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": a.nbytes, "target": target})
        data.extend(a.tobytes() + b"\0" * (-a.nbytes % 4))
        accessors.append({"bufferView": len(views) - 1, "componentType": {"f4": 5126, "u4": 5125}[a.dtype.str[1:]], "count": len(a), "type": kind})
        if kind == "VEC3":
            accessors[-1].update(min=a.min(0).tolist(), max=a.max(0).tolist())
        return len(accessors) - 1

    for id, mesh in nodes.items():
        surfaces = []
        for m, ps in mesh.parts.items():
            starts = np.cumsum([0] + [len(p[0]) for p in ps])
            rows = np.hstack([np.vstack([p[k] for p in ps]) for k in range(3)]).astype("<f4").round(5)
            rows, back = np.unique(rows, axis=0, return_inverse=True)
            t = back.reshape(-1)[np.vstack([p[3] + s for p, s in zip(ps, starts)])]
            if m not in used:
                used.append(m)
            surfaces.append({"attributes": {"POSITION": put(rows[:, :3].copy(), "VEC3", 34962), "NORMAL": put(rows[:, 3:6].copy(), "VEC3", 34962), "TEXCOORD_0": put(rows[:, 6:].copy(), "VEC2", 34962)},
                             "indices": put(t.astype("<u4").reshape(-1), "SCALAR", 34963), "material": used.index(m)})
        meshes.append({"name": id, "primitives": surfaces})
    head = {"asset": {"version": "2.0", "generator": "skyrise"}, "scene": 0, "scenes": [{"nodes": list(range(len(meshes)))}], "nodes": [{"name": m["name"], "mesh": i} for i, m in enumerate(meshes)],
            "meshes": meshes, "materials": [{"name": m} for m in used], "bufferViews": views, "accessors": accessors, "buffers": [{"byteLength": len(data)}]}
    text = json.dumps(head, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path = out / f"{name}.glb"
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(data), b"BIN\0") + bytes(data))
    note = path.with_suffix(".glb.import")
    links = ",\n".join(f'"{m}": {{\n"use_external/enabled": true,\n"use_external/fallback_path": "res://art/materials/{m}.tres",\n"use_external/path": "res://art/materials/{m}.tres"\n}}' for m in used)
    kept = note.read_text().split("[params]")[0] if note.exists() else '[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n'
    note.write_text(kept + f"""[params]

nodes/root_type=""
nodes/root_name=""
nodes/root_script=null
mesh_library/use_node_names_as_mesh_names=false
array_mesh/deduplicate_surfaces=true
nodes/apply_root_scale=true
nodes/root_scale=1.0
nodes/import_as_skeleton_bones=false
nodes/use_name_suffixes=true
nodes/use_node_type_suffixes=true
meshes/ensure_tangents=false
meshes/generate_lods={'true' if lods else 'false'}
meshes/create_shadow_meshes=true
meshes/light_baking={bake}
meshes/lightmap_texel_size={texel}
meshes/force_disable_compression=false
skins/use_named_skins=true
animation/import=true
animation/fps=30
animation/trimming=false
animation/remove_immutable_tracks=true
animation/import_rest_as_RESET=false
import_script/path=""
materials/extract=0
materials/extract_format=0
materials/extract_path=""
_subresources={{
"materials": {{
{links}
}}
}}
gltf/naming_version=2
gltf/embedded_image_handling=1
gltf/texture_map_mode=1
""")
    print(f"{folder}/{name}.glb: {sum(q.triangles() for q in nodes.values())} triangles, {len(data) // 1024} KB, {', '.join(used)}")
