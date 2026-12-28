#!/usr/bin/env python3
"""Puts the food of B12's tables into two models, each drawn at once: tools/inferno/b12_feast.py

It takes the models in art/models/food_*, whose colors are in their points, and writes
art/models/inferno_b12_feast/a.glb and b.glb. The material is inferno_b12_food, which is wet. Needs numpy, scipy and fast_simplification.
"""
import json
import math
import struct
from pathlib import Path

import fast_simplification
import numpy as np
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
UP = .766
# name, x, height over the table, z, turn, scale
A = [("food_joint", -.62, .012, .02, 20, 1.75), ("food_fish", .60, .03, -.05, 8, 1.05), ("food_fish", .62, .04, .10, -8, .95), ("food_pie", 1.86, .012, 0, 40, 2.2), ("food_loaf", -1.86, .012, 0, 70, 1.0),
     ("food_grapes", .13, .53, .1, 30, 1.2), ("food_grapes", -.12, .53, -.1, 200, 1.2), ("food_grapes", .02, .70, .08, 80, 1.0), ("food_fruit", 0, .15, 0, 0, 1.25)]
B = [("food_ham_cut", -.66, .012, -.04, 10, 1.15), ("food_joint", .66, .012, 0, 200, 1.9), ("food_rib", 1.80, .02, .02, 60, 1.35), ("food_rib", 1.92, .05, -.02, 20, 1.3), ("food_pie_berry", -1.86, .012, 0, 40, 2.3),
     ("food_pumpkin", 0, .14, 0, 0, .95), ("food_grapes", .15, .53, -.08, 30, 1.2), ("food_grapes", -.10, .53, .12, 200, 1.2), ("food_grapes", 0, .70, .08, 80, 1.0)]
KINDS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read(name):
    """Points, normals, colors and corners of a model."""
    folder = ROOT / "art/models" / name
    data = json.loads((folder / f"{name}.gltf").read_text())
    blobs = [(folder / one["uri"]).read_bytes() for one in data["buffers"]]

    def take(i):
        one = data["accessors"][i]
        view = data["bufferViews"][one["bufferView"]]
        kind, n = KINDS[one["componentType"]], WIDE[one["type"]]
        start = view.get("byteOffset", 0) + one.get("byteOffset", 0)
        step = view.get("byteStride", 0) or n * kind().nbytes
        raw = np.frombuffer(blobs[view["buffer"]], np.uint8)
        rows = raw[start + np.arange(one["count"])[:, None] * step + np.arange(n * kind().nbytes)[None]]
        out = np.ascontiguousarray(rows).view(kind).reshape(one["count"], n).astype(np.float64)
        return out / np.iinfo(kind).max if one.get("normalized") else out
    found = []
    for node in data["nodes"]:
        if "mesh" not in node:
            continue
        turn = np.eye(3)
        if "rotation" in node:
            x, y, z, w = node["rotation"]
            turn = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
        size, move = np.array(node.get("scale", [1, 1, 1])), np.array(node.get("translation", [0, 0, 0]))
        for part in data["meshes"][node["mesh"]]["primitives"]:
            names = part["attributes"]
            points = take(names["POSITION"]) * size @ turn.T + move
            base = data["materials"][part["material"]].get("pbrMetallicRoughness", {}).get("baseColorFactor", [1, 1, 1, 1])[:3] if "material" in part else [1, 1, 1]
            color = take(names["COLOR_0"])[:, :3] * base if "COLOR_0" in names else np.tile(base, (len(points), 1))
            found.append((points, take(names["NORMAL"]) @ turn.T, color, take(part["indices"]).astype(int).reshape(-1, 3)))
    return found


def write(path, node, material, points, normals, color, faces):
    data = [points.astype(np.float32), normals.astype(np.float32), np.hstack([color, np.ones((len(color), 1))]).astype(np.float32), faces.astype(np.uint32).reshape(-1)]
    views, accessors, blob = [], [], b""
    for part, (kind, number, target) in zip(data, [("VEC3", 5126, 34962), ("VEC3", 5126, 34962), ("VEC4", 5126, 34962), ("SCALAR", 5125, 34963)]):
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": part.nbytes, "target": target})
        accessors.append({"bufferView": len(views) - 1, "componentType": number, "count": len(part), "type": kind})
        blob += part.tobytes()
    accessors[0] |= {"min": points.min(0).tolist(), "max": points.max(0).tolist()}
    head = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": node}], "meshes": [{"name": node, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3, "material": 0}]}],
            "materials": [{"name": material}], "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": accessors}
    text = json.dumps(head).encode()
    text += b" " * (-len(text) % 4)
    path.parent.mkdir(exist_ok=True)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)


def plainer(points, normals, color, faces, share=.45):
    """The same food with fewer triangles. Points take the color and normal of the nearest old one that faces their way."""
    whole, at = np.unique(points.round(5), axis=0, return_inverse=True)
    small, corners = fast_simplification.simplify(whole.astype(np.float32), at.reshape(-1)[faces].astype(np.int32), 1 - share)
    flat = np.cross(small[corners[:, 1]] - small[corners[:, 0]], small[corners[:, 2]] - small[corners[:, 0]])
    corners, flat = corners[(np.linalg.norm(flat, axis=1) > 1e-12)], flat[(np.linalg.norm(flat, axis=1) > 1e-12)]
    flat /= np.linalg.norm(flat, axis=1)[:, None]
    # Each corner looks for its old point by place and by the way its side faces.
    reach = np.hstack([points, normals * .01])
    found = cKDTree(reach).query(np.hstack([small[corners.reshape(-1)], np.repeat(flat, 3, axis=0) * .01]))[1]
    keys, back = np.unique(np.stack([corners.reshape(-1), found], 1), axis=0, return_inverse=True)
    return small[keys[:, 0]], normals[keys[:, 1]], color[keys[:, 1]], back.reshape(-1, 3)


if __name__ == "__main__":
    for name, things in (("a", A), ("b", B)):
        points, normals, colors, faces, count = [], [], [], [], 0
        for kind, x, y, z, turn, scale in things:
            c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
            way = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
            for p, n, color, f in read(kind):
                points.append(p @ way.T * scale + [x, UP + y, z])
                normals.append(n @ way.T)
                colors.append(color)
                faces.append(f + count)
                count += len(p)
        points, normals, colors, faces = plainer(*map(np.concatenate, (points, normals, colors, faces)))
        write(ROOT / f"art/models/inferno_b12_feast/{name}.glb", "Food", "inferno_b12_food", points, normals, colors, faces)
        print(name, len(faces), "triangles")
