"""What the models of the moon base's outside share. They are sculpted with tools/blender/kit.py and
drawn with one material, surface_paint.gdshader, so a whole yard is one thing to draw.

    from outside_kit import *
    file = File()
    file.put("Crate", [box((.8, .5, .5), (0, 0, 0), WHITE, r=.02)])
    file.put("Hull", [skin], "panel")            # With a texture, laid at the thing's own UVs or by its place
    file.save("art/models/moon_outside/crates.glb")

A paint is "#dfe2dc r0.45 m0.7 g1": color, roughness, metal and glow. The corners of each mesh carry
  COLOR   the paint, and in its alpha which texture lies on it (KINDS). Close to 0 is for what glows
  UV      roughness, and metal or a quarter of the glow
  UV2     where on the texture, in meters. Left out where nothing has one
"""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "blender"))
from kit import * # noqa: E402,F401,F403
import kit # noqa: E402
import bpy # noqa: E402
import bmesh # noqa: E402

KINDS = {"plain": 1.0, "glow": .04, "panel": .2, "quilt": .4, "foil": .6, "ribbed": .8}
SIZES = {"plain": 1.0, "panel": 2.0, "quilt": 1.2, "foil": .6, "ribbed": 1.0} # Meters a texture covers
WHITE, CREAM, GRAY = "#b9bcb6 r0.5", "#aeb3a6 r0.55", "#82888a r0.55 m0.3"
SAGE, SAGE_DARK, ORANGE = "#7c9080 r0.5", "#4f6256 r0.55", "#c4501c r0.5"
ALUMINUM, STEEL, DARK = "#b4b9bb r0.32 m0.9", "#83898c r0.38 m0.9", "#26292b r0.75"
GOLD, SILVER = "#d59a35 r0.24 m1", "#cfd2d4 r0.2 m1"
CLOTH, BLACK, RUBBER = "#b3aea0 r0.95", "#121314 r0.8", "#1d1f20 r0.7"
WORDS = json.loads(Path(__file__).with_name("outside_words.json").read_text()) if Path(__file__).with_name("outside_words.json").exists() else {}


def game_axes(a):
    """From Blender's axes to the game's."""
    return np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)


def srgb(c):
    return np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 1e-9, None) ** (1 / 2.4) - .055)


def _finish(made):
    """(roughness, metal or 1 + glow, own color or None) of one of the kit's materials."""
    shader = made.node_tree.nodes["Principled BSDF"].inputs
    rough, metal, glow = shader["Roughness"].default_value, shader["Metallic"].default_value, shader["Emission Strength"].default_value
    if made.get("own"):
        return rough, 1 + glow if glow > 0 else metal, list(shader["Base Color"].default_value)[:3]
    return rough, metal, None


def arrays(things, texture="plain", uv=None):
    """Corners of things from the kit, three to a triangle: place, normal, color and which texture, finish, UV2.
    `uv` gives [u, v] in meters for an array of places. Otherwise the thing's own map "Lay" is used, or the nearest of three sides."""
    parts = []
    for thing in things:
        mesh = thing.data
        mesh.calc_loop_triangles()
        count = len(mesh.loop_triangles)
        if count == 0:
            continue
        loops, slots = np.empty(count * 3, int), np.empty(count, int)
        mesh.loop_triangles.foreach_get("loops", loops); mesh.loop_triangles.foreach_get("material_index", slots)
        at, corner, out = np.empty(len(mesh.vertices) * 3), np.empty(len(mesh.loops), int), np.empty(len(mesh.loops) * 3)
        mesh.vertices.foreach_get("co", at); mesh.loops.foreach_get("vertex_index", corner); mesh.corner_normals.foreach_get("vector", out)
        turn = np.array(thing.matrix_world)
        at = at.reshape(-1, 3) @ turn[:3, :3].T + turn[:3, 3]
        out = out.reshape(-1, 3) @ np.linalg.inv(turn[:3, :3])
        at, out = game_axes(at[corner[loops]]), game_axes(out[loops])
        out /= np.maximum(np.linalg.norm(out, axis=1), 1e-9)[:, None]
        color = np.empty(len(mesh.loops) * 4)
        mesh.color_attributes["Color"].data.foreach_get("color", color)
        color = color.reshape(-1, 4)[loops, :3]
        finish = np.empty((count * 3, 2))
        for slot, made in enumerate(mesh.materials):
            rough, other, own = _finish(made)
            mine = np.repeat(slots == slot, 3)
            finish[mine] = rough, other
            if own is not None: color[mine] = own
        if uv is not None:
            laid = np.asarray(uv(at))
        elif "Lay" in mesh.uv_layers:
            laid = np.empty(len(mesh.loops) * 2)
            mesh.uv_layers["Lay"].data.foreach_get("uv", laid)
            laid = laid.reshape(-1, 2)[loops]
        else:
            face = np.repeat(np.abs(out.reshape(-1, 3, 3).mean(1)), 3, 0)
            most = face.argmax(1)
            laid = np.where((most == 1)[:, None], at[:, [0, 2]], np.where((most == 0)[:, None], np.stack([at[:, 2], -at[:, 1]], 1), np.stack([at[:, 0], -at[:, 1]], 1)))
        kind = np.full((len(at), 1), KINDS[texture])
        parts.append(np.hstack([at, out, srgb(np.clip(color, 0, 1)), kind, finish, laid / SIZES[texture]]))
        bpy.data.objects.remove(thing)
    return np.concatenate(parts) if parts else np.empty((0, 14))


def move(rows, at=(0, 0, 0), yaw=0.0, size=1.0, pitch=0.0, roll=0.0):
    """A copy of some corners, turned (degrees) and put elsewhere."""
    a, b, c = math.radians(yaw), math.radians(pitch), math.radians(roll)
    ry = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    rx = np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]])
    rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    turn = ry @ rx @ rz
    out = rows.copy()
    out[:, :3] = rows[:, :3] * size @ turn.T + np.asarray(at, float)
    out[:, 3:6] = rows[:, 3:6] @ turn.T
    return out


def aim(rows, at, way, up=(0, 1, 0)):
    """A copy with its +Z along `way`."""
    z = np.asarray(way, float); z /= np.linalg.norm(z)
    x = np.cross(up, z)
    x = x / np.linalg.norm(x) if np.linalg.norm(x) > 1e-6 else np.array([1., 0, 0])
    turn = np.stack([x, np.cross(z, x), z], 1)
    out = rows.copy()
    out[:, :3] = rows[:, :3] @ turn.T + np.asarray(at, float)
    out[:, 3:6] = rows[:, 3:6] @ turn.T
    return out


class File:
    def __init__(self):
        self.nodes = {}

    def put(self, node, things, texture="plain", uv=None):
        self.add(node, arrays(things, texture, uv))

    def add(self, node, *rows):
        self.nodes.setdefault(node, []).extend(r for r in rows if len(r))

    def shade(self, node, reach=.35, strength=.55, rays=20, skip=()):
        """Darkens corners that are shut in: seams, the inside of a hood, the back of a pipe."""
        rows = np.concatenate(self.nodes[node])
        self.nodes[node] = [darken(rows, reach, strength, rays)]

    def save(self, path, lods=True):
        blob, views, accessors, meshes = bytearray(), [], [], []

        def store(data, kind, target, limits=False):
            raw = data.tobytes()
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
            entry = {"bufferView": len(views) - 1, "componentType": {"uint32": 5125, "uint16": 5123, "uint8": 5121, "int8": 5120}.get(data.dtype.name, 5126), "count": len(data), "type": kind}
            if data.dtype == np.int8: views[-1]["byteStride"] = 4 # Three and one left empty, because corners lie on fours
            if data.dtype in (np.uint8, np.int8) or kind == "VEC2" and data.dtype == np.uint16: entry["normalized"] = True
            if limits: entry.update(min=[float(x) for x in data.min(0)], max=[float(x) for x in data.max(0)])
            accessors.append(entry)
            blob.extend(raw + b"\0" * (-len(raw) % 4))
            return len(accessors) - 1

        for name, parts in self.nodes.items():
            rows = np.concatenate(parts)
            tri = rows.reshape(-1, 3, 14)
            # Faces without area are of no use. The rest wind as their normals point.
            flat = np.cross(tri[:, 1, :3] - tri[:, 0, :3], tri[:, 2, :3] - tri[:, 0, :3])
            tri, flat = tri[np.linalg.norm(flat, axis=1) > 1e-9], flat[np.linalg.norm(flat, axis=1) > 1e-9]
            wrong = (flat * tri[:, :, 3:6].sum(1)).sum(1) < 0
            tri[wrong] = tri[wrong][:, ::-1]
            keys = np.round(tri.reshape(-1, 14) * ([2000] * 3 + [40] * 3 + [128] * 3 + [10] + [100] * 2 + [500 if ((tri[:, :, 9] < .9).any() or name == 'Words') else 0] * 2)).astype(np.int64)
            _, first, index = np.unique(keys, axis=0, return_index=True, return_inverse=True)
            rows = tri.reshape(-1, 14)[first]
            glows = rows[:, 11] > 1
            rows[glows, 9], rows[glows, 11] = KINDS["glow"], (rows[glows, 11] - 1) / 4
            f = rows.astype("<f4")
            use = {"POSITION": store(f[:, :3], "VEC3", 34962, True), "NORMAL": store(np.hstack([np.round(f[:, 3:6] / np.maximum(np.linalg.norm(f[:, 3:6], axis=1), 1e-6)[:, None] * 127), np.zeros((len(f), 1))]).astype(np.int8), "VEC3", 34962)}
            if name != "Solid": # Nobody sees it.
                use |= {"COLOR_0": store((np.clip(rows[:, 6:10], 0, 1) * 255 + .5).astype(np.uint8), "VEC4", 34962),
                        "TEXCOORD_0": store((np.clip(rows[:, 10:12], 0, 1) * 65535 + .5).astype("<u2"), "VEC2", 34962)}
            if name == "Words" or ((rows[:, 9] < .9) & (rows[:, 9] > .1)).any():
                use["TEXCOORD_1"] = store(f[:, 12:14], "VEC2", 34962)
            order = index.ravel()
            meshes.append({"name": name, "primitives": [{"attributes": use, "indices": store(order.astype("<u4" if len(rows) > 65535 else "<u2"), "SCALAR", 34963)}]})
            print(f"{Path(path).name}: {name} {len(order) // 3} triangles, {len(rows)} points")
        head = {"asset": {"version": "2.0", "generator": "tools/moon/models/outside_kit.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(meshes)))}],
                "nodes": [{"name": m["name"], "mesh": i} for i, m in enumerate(meshes)], "meshes": meshes, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
        text = json.dumps(head, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        target = ROOT / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(struct.pack("<4sIIII", b"glTF", 2, 28 + len(text) + len(blob), len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
        kit._import_file(target, [], False, lods)
        print(f"{Path(path).name}: {target.stat().st_size / 1e6:.2f} MB")


def darken(rows, reach, strength, rays, against=None):
    """As kit.shade, for corners that are already out of Blender."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    solid = rows if against is None else np.concatenate([rows, against])
    tree = BVHTree.FromPolygons([Vector(p) for p in solid[:, :3]], [(i, i + 1, i + 2) for i in range(0, len(solid), 3)])
    golden = math.pi * (3 - math.sqrt(5))
    ways = [Vector((math.cos(golden * i) * math.sqrt(1 - (z := (i + .5) / rays) ** 2), math.sin(golden * i) * math.sqrt(1 - z * z), z)) for i in range(rays)]
    known, out = {}, rows.copy()
    keys = np.round(np.hstack([rows[:, :3] * 200, rows[:, 3:6] * 3])).astype(int)
    for i, key in enumerate(map(tuple, keys)):
        if key not in known:
            n = Vector(rows[i, 3:6])
            face, at, hit = n.to_track_quat("Z", "Y"), Vector(rows[i, :3]) + n * .002, 0.0
            for way in ways:
                near = tree.ray_cast(at, face @ way, reach)[3]
                if near is not None: hit += 1 - near / reach
            known[key] = 1 - strength * min(1.0, hit / rays * 1.6)
        out[i, 6:9] *= known[key]
    return out


def word(text, at, high, way=(0, 0, 1), paint="#26302b", up=(0, 1, 0), wrap=None, parts=8, off=.004):
    """Painted words, for the node "Words" and its own material. `at` is their middle, `way` where they face.
    `wrap(points)` bends the places, such as onto a round tank."""
    u0, v0, u1, v1, long = WORDS[text]
    wide = high * long
    z = np.asarray(way, float); z /= np.linalg.norm(z)
    x = np.cross(up, z); x /= np.linalg.norm(x)
    y = np.cross(z, x)
    color = [int(paint[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    rows = []
    for i in range(parts):
        a, b = i / parts, (i + 1) / parts
        for s, t in ((a, 0), (b, 0), (b, 1), (a, 0), (b, 1), (a, 1)):
            p = np.asarray(at, float) + x * (s - .5) * wide + y * (t - .5) * high + z * off
            rows.append([*p, *z, *color, 1, .7, 0, u0 + (u1 - u0) * s, v1 + (v0 - v1) * t])
    rows = np.array(rows)
    if wrap is not None: rows[:, :3] = wrap(rows[:, :3])
    return rows


def rope(points, sag=.0, steps=8):
    """Places along a line that hangs between points."""
    out = []
    for a, b in zip(points, points[1:]):
        for i in range(steps):
            t = i / steps
            p = [a[k] * (1 - t) + b[k] * t for k in range(3)]
            p[1] -= sag * 4 * t * (1 - t)
            out.append(p)
    return out + [list(points[-1])]


def smooth(points, steps=6):
    """A soft line through points."""
    p = np.asarray(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        for k in range(steps):
            t = k / steps
            out.append(.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    return [list(q) for q in out] + [list(p[-2])]
