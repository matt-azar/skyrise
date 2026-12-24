"""Builds .glb models out of planks, ropes, lathed and lofted parts. moby_ship_meshes.py uses it.

Meters, +Y up. Colors are sRGB tints written "rrggbb" on pale textures (see MATERIALS), so a model needs
few materials and draws in few goes.
"""
import json
import math
import struct
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
# Surface: the material in art/materials it gets, as moby_ship_<name>.tres
MATERIALS = ("grain", "planks", "rope", "plain", "sail", "snow")


def tint_of(color):
    return np.array([int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def smooth(points, steps):
    """A curve through points."""
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    t = (np.arange(steps) / steps)[:, None]
    out = [0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in (p[i - 1:i + 3] for i in range(1, len(p) - 2))]
    return np.vstack(out + [p[-2:-1]])


def turn(x=0, y=0, z=0):
    """Rotation in degrees, about z first, then x, then y, as Godot does."""
    a, b, c = (math.radians(q) for q in (x, y, z))
    rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return ry @ rx @ rz


class Mesh:
    def __init__(self):
        self.parts = {m: [] for m in MATERIALS} # Each a tuple of points, normals, uvs, colors, triangles

    def add(self, material, points, triangles, uv, color, normals=None):
        points, triangles = np.asarray(points, float).reshape(-1, 3), np.asarray(triangles, int).reshape(-1, 3)
        if normals is None:
            a, b, c = (points[triangles[:, i]] for i in range(3))
            face = np.cross(b - a, c - a)
            normals = np.zeros_like(points)
            for i in range(3):
                np.add.at(normals, triangles[:, i], face)
            normals /= np.linalg.norm(normals, axis=1, keepdims=True) + 1e-12
        if isinstance(color, str):
            color = np.tile(tint_of(color), (len(points), 1))
        uv = np.asarray(uv, float).reshape(-1, 2)
        assert len(uv) == len(points), "Each point needs its place in the picture, or Godot can't read the model"
        self.parts[material].append((points, np.asarray(normals, float), uv, np.asarray(color, float).reshape(-1, 3), triangles))
        return self

    def triangles(self):
        return sum(len(p[4]) for ps in self.parts.values() for p in ps)

    def placed(self, other, at=(0, 0, 0), basis=None, scale=1.0):
        """Adds a copy of another mesh."""
        basis = np.eye(3) if basis is None else basis
        for m, ps in other.parts.items():
            for p, n, uv, c, t in ps:
                self.parts[m].append(((p * scale) @ basis.T + np.asarray(at, float), n @ basis.T, uv, c, t))
        return self

    # Shapes

    def grid(self, points, color, material="grain", uv=None, flip=False, closed=False, scale=(1.0, 2.0)):
        """A sheet through rows of points: points[i][j]. It faces the way (next i) x (next j) points."""
        p = np.asarray(points, float)
        if closed:
            p = np.concatenate([p, p[:, :1]], 1)
        n, m = p.shape[:2]
        if uv is None:
            along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=2).mean(1))]) * scale[0]
            around = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=1), axis=2).mean(0))]) * scale[1]
            uv = np.dstack(np.meshgrid(along, around, indexing="ij"))
        elif closed and np.shape(uv)[1] == m - 1:
            uv = np.concatenate([uv, uv[:, :1]], 1)
        i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing="ij")
        a = (i * m + j).ravel()
        b, c, d = a + m, a + m + 1, a + 1
        t = np.stack([a, b, c, a, c, d], 1).reshape(-1, 3)
        if flip:
            t = t[:, ::-1]
        flat = p.reshape(-1, 3)
        f = np.cross(flat[t[:, 1]] - flat[t[:, 0]], flat[t[:, 2]] - flat[t[:, 0]])
        t = t[np.linalg.norm(f, axis=1) > 1e-10]
        normals = np.zeros_like(flat)
        f = np.cross(flat[t[:, 1]] - flat[t[:, 0]], flat[t[:, 2]] - flat[t[:, 0]])
        for k in range(3):
            np.add.at(normals, t[:, k], f)
        if closed: # The seam's two edges share their normals.
            q = normals.reshape(n, m, 3)
            q[:, 0] = q[:, -1] = q[:, 0] + q[:, -1]
        normals /= np.linalg.norm(normals, axis=1, keepdims=True) + 1e-12
        if not isinstance(color, str) and np.ndim(color) == 3:
            color = np.asarray(color)
            if closed:
                color = np.concatenate([color, color[:, :1]], 1)
        return self.add(material, flat, t, uv, color, normals)

    def box(self, size, at, color, material="grain", basis=None, taper=1.0):
        """A plank or block, centered on `at`, with the grain along its longest side. taper narrows its top."""
        size = np.asarray(size, float)
        basis = np.eye(3) if basis is None else basis
        long = int(np.argmax(size))
        off = np.asarray(at, float).sum() * 1.37 % 1.0 # So neighbors differ.
        ps, ns, uvs, ts = [], [], [], []
        for axis in range(3):
            a, c = [q for q in range(3) if q != axis]
            if c == long:
                a, c = c, a
            for side in (1, -1):
                corners = []
                for s, u in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    q = np.zeros(3)
                    q[axis], q[a], q[c] = side * size[axis] / 2, s * size[a] / 2, u * size[c] / 2
                    uvs.append([q[a] + off, q[c] * 2 + off * 3 + axis * 0.3])
                    if taper != 1.0 and q[1] > 0:
                        q[0] *= taper
                        q[2] *= taper
                    corners.append(q)
                n = np.zeros(3)
                n[axis] = side
                k = len(ps)
                f = np.cross(corners[1] - corners[0], corners[2] - corners[0])
                ts += [[k, k + 1, k + 2], [k, k + 2, k + 3]] if f @ n > 0 else [[k, k + 2, k + 1], [k, k + 3, k + 2]]
                ps += corners
                ns += [n] * 4
        return self.add(material, np.array(ps) @ basis.T + np.asarray(at, float), ts, uvs, color, np.array(ns) @ basis.T)

    def bar(self, a, b, wide, thick, color, material="grain", up=(0, 1, 0), taper=1.0):
        """A squared timber from a to b."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        along = (b - a) / np.linalg.norm(b - a)
        across = np.cross(np.asarray(up, float), along)
        if np.linalg.norm(across) < 1e-3:
            across = np.cross((1.0, 0, 0), along)
        across /= np.linalg.norm(across)
        return self.box((wide, thick, np.linalg.norm(b - a)), (a + b) / 2, color, material, np.stack([across, np.cross(along, across), along], 1), taper)

    def tube(self, path, radius, color, material="grain", sides=8, caps=True, flat=1.0, twist=None):
        """A round bar along a path, with one radius or one for each point. Ropes get their lay."""
        p = np.asarray(path, float)
        r = np.broadcast_to(np.asarray(radius, float), (len(p),))
        along = np.gradient(p, axis=0)
        along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-12
        across = np.cross(along[0], (0, 1, 0) if abs(along[0][1]) < 0.9 else (1, 0, 0))
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        ps, ns, uvs = [], [], []
        off = p[0].sum() * 0.731 % 1.0
        for i in range(len(p)):
            across = across - along[i] * (across @ along[i])
            across /= np.linalg.norm(across)
            up = np.cross(across, along[i])
            for k in range(sides + 1):
                q = 2 * math.pi * k / sides
                n = across * math.cos(q) + up * math.sin(q) * flat
                ps.append(p[i] + n * r[i])
                ns.append(across * math.cos(q) * flat + up * math.sin(q))
                around = k / sides
                uvs.append([around, far[i] / max(r.max() * 22, 0.02)] if material == "rope" else [far[i] + off, around * max(1, round(2 * math.pi * r.max() * 2)) + off])
        i, k = np.meshgrid(np.arange(len(p) - 1), np.arange(sides), indexing="ij")
        a = (i * (sides + 1) + k).ravel()
        s = sides + 1
        t = np.stack([a, a + s, a + s + 1, a, a + s + 1, a + 1], 1).reshape(-1, 3)
        ps, ns = np.array(ps), np.array(ns)
        ns /= np.linalg.norm(ns, axis=1, keepdims=True)
        f = np.cross(ps[t[0, 1]] - ps[t[0, 0]], ps[t[0, 2]] - ps[t[0, 0]])
        if f @ ns[t[0, 0]] < 0:
            t = t[:, ::-1]
        tint = color if isinstance(color, str) else np.repeat(np.asarray(color, float), sides + 1, 0)
        self.add(material, ps, t, uvs, tint, ns)
        if caps:
            for end, step in ((0, 1), (-1, -2)):
                if r[end] < 0.004:
                    continue
                out = p[end] - p[step]
                out /= np.linalg.norm(out)
                ring = ps[:sides] if end == 0 else ps[-(sides + 1):-1]
                t = [[sides, k, (k + 1) % sides] for k in range(sides)]
                q = np.vstack([ring, p[end]])
                if np.cross(q[t[0][1]] - q[sides], q[t[0][2]] - q[sides]) @ out < 0:
                    t = [z[::-1] for z in t]
                one = color if isinstance(color, str) else np.tile(np.asarray(color, float)[end], (sides + 1, 1))
                self.add(material, q, t, (q[:, [0, 2]] + q[:, [1, 1]]) * 2 if material != "rope" else np.full((sides + 1, 2), 0.5), one, np.tile(out, (sides + 1, 1)))
        return self

    def rope(self, a, b, radius, color="6f5f45", sag=0.0, sides=5, steps=None):
        """A line between two points that hangs a little."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        steps = steps or (2 if sag == 0 else 9)
        t = np.linspace(0, 1, steps)[:, None]
        return self.tube(a + (b - a) * t - np.array([0, 1, 0]) * 4 * sag * t * (1 - t), radius, color, "rope", sides, caps=False)

    def lathe(self, outline, at, color, material="grain", sides=16, basis=None, sharp=35, scale=(1, 1, 1)):
        """Spins [radius, height] points, bottom to top on the outside, around the upright axis."""
        basis = np.eye(3) if basis is None else basis
        o = np.asarray(outline, float)
        runs, run = [], [o[0]]
        for i in range(1, len(o)):
            run.append(o[i])
            if i < len(o) - 1:
                u, v = o[i] - o[i - 1], o[i + 1] - o[i]
                if math.degrees(math.acos(np.clip(u @ v / (np.linalg.norm(u) * np.linalg.norm(v) + 1e-12), -1, 1))) > sharp:
                    runs.append(run)
                    run = [o[i]]
        runs.append(run)
        q = np.linspace(0, 2 * math.pi, sides + 1)[:-1]
        for run in runs:
            run = np.array(run)
            rows = np.array([[(r * math.sin(a) * scale[0], y * scale[1], r * math.cos(a) * scale[2]) for a in q] for r, y in run])
            far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(run, axis=0), axis=1))])
            around = max(1, round(2 * math.pi * run[:, 0].max()))
            uv = np.dstack(np.meshgrid(far, np.linspace(0, around, sides + 1), indexing="ij"))
            self.grid(rows @ basis.T + np.asarray(at, float), color, material, uv, flip=True, closed=True)
        return self

    def ball(self, radius, at, color, material="plain", sides=10):
        r = np.broadcast_to(np.asarray(radius, float), (3,))
        q = np.linspace(-math.pi / 2, math.pi / 2, max(4, sides // 2) + 1)
        return self.lathe(np.stack([np.cos(q), np.sin(q)], 1), at, color, material, sides, sharp=180, scale=r)

    def tooth(self, at, long, wide, lean=(0, 0), color="cfc3a4", sides=6):
        """A sperm whale's tooth standing on its root. lean moves its point."""
        t = np.linspace(0, 1, 5)
        path = np.stack([lean[0] * t ** 2, long * t, lean[1] * t ** 2], 1) + np.asarray(at, float)
        root, tip = tint_of("a48d62"), tint_of(color)
        tints = [root + (tip - root) * min(1.0, q * 1.7) for q in t]
        return self.tube(path, wide * np.array([0.86, 1.0, 0.86, 0.55, 0.05]), tints, "plain", sides, caps=False)


def write(folder, name, nodes, bake=2, texel=0.1):
    """Writes art/models/<folder>/<name>.glb and how Godot should import it. nodes is {name: mesh} or
    {name: (mesh, origin)}. bake: 2 takes a baked lightmap, 3 is lit by the floor's light probes."""
    out = ROOT / "art/models" / folder
    out.mkdir(parents=True, exist_ok=True)
    data, views, accessors = bytearray(), [], []

    def put(a, kind, target):
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": a.nbytes, "target": target})
        data.extend(a.tobytes() + b"\0" * (-a.nbytes % 4))
        accessors.append({"bufferView": len(views) - 1, "componentType": {"f4": 5126, "u4": 5125, "u1": 5121}[a.dtype.str[1:]], "count": len(a), "type": kind})
        if kind == "VEC4":
            accessors[-1]["normalized"] = True
        if kind == "VEC3" and target == 34962:
            accessors[-1].update(min=a.min(0).tolist(), max=a.max(0).tolist())
        return len(accessors) - 1

    used, meshes, out_nodes, count = [], [], [], 0
    for id, mesh in nodes.items():
        mesh, origin = mesh if isinstance(mesh, tuple) else (mesh, (0, 0, 0))
        surfaces = []
        for m in MATERIALS:
            ps = [p for p in mesh.parts[m] if len(p[4])]
            if not ps:
                continue
            start, ts = 0, []
            for p in ps:
                ts.append(p[4] + start)
                start += len(p[0])
            if m not in used:
                used.append(m)
            tint = np.vstack([p[3] for p in ps])
            tint = np.concatenate([tint, np.ones((len(tint), 1))], 1)
            surfaces.append({"attributes": {
                "POSITION": put((np.vstack([p[0] for p in ps]) - np.asarray(origin, float)).astype("<f4"), "VEC3", 34962),
                "NORMAL": put(np.vstack([p[1] for p in ps]).astype("<f4"), "VEC3", 34962),
                "TEXCOORD_0": put(np.vstack([p[2] for p in ps]).astype("<f4"), "VEC2", 34962),
                "COLOR_0": put((np.clip(tint, 0, 1) * 255 + 0.5).astype("u1"), "VEC4", 34962)},
                "indices": put(np.vstack(ts).astype("<u4").reshape(-1), "SCALAR", 34963), "material": used.index(m)})
        count += mesh.triangles()
        meshes.append({"name": id, "primitives": surfaces})
        out_nodes.append({"name": id, "mesh": len(meshes) - 1, "translation": [float(q) for q in origin]})
    head = {"asset": {"version": "2.0", "generator": "skyrise"}, "scene": 0, "scenes": [{"nodes": list(range(len(out_nodes)))}],
            "nodes": out_nodes, "meshes": meshes, "materials": [{"name": m} for m in used], "bufferViews": views, "accessors": accessors, "buffers": [{"byteLength": len(data)}]}
    text = json.dumps(head, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path = out / f"{name}.glb"
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(data), b"BIN\0") + bytes(data))
    note = path.with_suffix(".glb.import")
    links = ",\n".join(f'"{m}": {{\n"use_external/enabled": true,\n"use_external/fallback_path": "res://art/materials/moby_ship_{m}.tres",\n"use_external/path": "res://art/materials/moby_ship_{m}.tres"\n}}' for m in used)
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
meshes/ensure_tangents=true
meshes/generate_lods=true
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
    print(f"{folder}/{name}.glb: {count} triangles, {len(data) // 1024} KB, {', '.join(used)}")
