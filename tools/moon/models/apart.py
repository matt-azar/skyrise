#!/usr/bin/env python3
"""Moves parts of the moon base's models that lie in one plane a hair apart, or they flicker.

  python3 tools/moon/models/apart.py [FILE.glb...]

Where two loose parts of different materials overlap in one plane and face the same way, the smaller one moves
out by APART. Run it after the scripts beside it and after lighter.py. Needs numpy.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[3]
APART = 0.0008  # Meters.
SAME = 0.0003
CELL = 0.006
LEAST = 6  # Cells.


def loose_parts(faces: np.ndarray, points: np.ndarray) -> np.ndarray:
    """The number of the loose part that each point belongs to. Points at one place are one."""
    _, one = np.unique(np.round(points / 1e-5).astype(np.int64), axis=0, return_inverse=True)
    one = one.ravel()
    parent = np.arange(one.max() + 1)
    corners = one[faces]
    while True:
        low = np.minimum(np.minimum(parent[corners[:, 0]], parent[corners[:, 1]]), parent[corners[:, 2]])
        new = parent.copy()
        for k in range(3):
            np.minimum.at(new, corners[:, k], low)
        new = new[new]
        if (new == parent).all():
            return parent[one]
        parent = new


def spread(path: Path) -> int:
    data = bytearray(path.read_bytes())
    size = struct.unpack("<I", data[12:16])[0]
    gltf = json.loads(data[20:20 + size])
    start = 28 + size

    def look(index: int) -> np.ndarray:
        accessor = gltf["accessors"][index]
        view = gltf["bufferViews"][accessor["bufferView"]]
        kind = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[accessor["componentType"]]
        wide = {"SCALAR": 1, "VEC3": 3}[accessor["type"]]
        step = view.get("byteStride", np.dtype(kind).itemsize * wide)
        return np.ndarray((accessor["count"], wide), kind, data, start + view.get("byteOffset", 0) + accessor.get("byteOffset", 0), (step, np.dtype(kind).itemsize))

    moved = 0
    for mesh in gltf["meshes"]:
        if mesh.get("name") == "Paints":
            continue
        surfaces, seen = [], set()
        for p in mesh["primitives"]:
            where = p["attributes"]["POSITION"]
            if "indices" not in p or where in seen or gltf["accessors"][where]["componentType"] != 5126:
                continue
            seen.add(where)
            points = look(where)
            faces = look(p["indices"]).astype(np.int64).reshape(-1, 3)
            surfaces.append((where, points, faces, loose_parts(faces, points)))
        for _ in range(3):
            shifts = overlaps(surfaces)
            for (s, part), normal in shifts.items():
                _, points, _, parts = surfaces[s]
                points[parts == part] += (normal * APART).astype(np.float32)
            moved += len(shifts)
            if not shifts:
                break
        for where, points, _, _ in surfaces:
            gltf["accessors"][where]["min"] = [float(q) for q in points.min(axis=0)]
            gltf["accessors"][where]["max"] = [float(q) for q in points.max(axis=0)]
    if moved:
        plan = json.dumps(gltf, separators=(",", ":")).encode()
        plan += b" " * (-len(plan) % 4)
        body = bytes(data[20 + size:])
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 20 + len(plan) + len(body)) + struct.pack("<I4s", len(plan), b"JSON") + plan + body)
    return moved


def overlaps(surfaces: list) -> dict:
    """The loose parts to move, with the direction."""
    corners, owner = [], []
    room = {}
    for s, (_, points, faces, parts) in enumerate(surfaces):
        corners.append(points[faces].astype(np.float64))
        owner.append(np.column_stack([np.full(len(faces), s), parts[faces[:, 0]]]))
    corners, owner = np.concatenate(corners), np.concatenate(owner)
    normal = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    size = np.linalg.norm(normal, axis=1)
    _, which = np.unique(owner, axis=0, return_inverse=True)
    which = which.ravel()
    area = np.bincount(which, size)
    keep = size > 0.00006
    corners, owner, which, normal = corners[keep], owner[keep], which[keep], normal[keep] / size[keep, None]
    away = np.einsum("ij,ij->i", normal, corners[:, 0])
    for shift in (0, 0.5):
        key = np.column_stack([np.round(normal * 200).astype(np.int64), np.floor(away / (SAME * 2) + shift).astype(np.int64)])
        _, group = np.unique(key, axis=0, return_inverse=True)
        order = np.argsort(group.ravel(), kind="stable")
        for run in np.split(order, np.flatnonzero(np.diff(group.ravel()[order])) + 1):
            if len(run) < 2 or (owner[run, 0] == owner[run[0], 0]).all():
                continue
            up = normal[run[0]]
            side = np.cross(up, [0, 1, 0] if abs(up[1]) < 0.9 else [1, 0, 0])
            side /= np.linalg.norm(side)
            flat = np.stack([corners[run] @ side, corners[run] @ np.cross(side, up)], axis=-1)
            painted, count = {}, {}
            for i, (a, b, c) in zip(run, flat):
                low, high = np.floor(np.min((a, b, c), axis=0) / CELL).astype(int), np.ceil(np.max((a, b, c), axis=0) / CELL).astype(int)
                u, v = np.meshgrid(np.arange(low[0], high[0]), np.arange(low[1], high[1]), indexing="ij")
                u, v = u.ravel(), v.ravel()
                x, y = (u + 0.5) * CELL, (v + 0.5) * CELL
                sides = [(q[0] - p[0]) * (y - p[1]) - (q[1] - p[1]) * (x - p[0]) for p, q in ((a, b), (b, c), (c, a))]
                inside = np.logical_and.reduce([s > 1e-9 for s in sides]) | np.logical_and.reduce([s < -1e-9 for s in sides])
                for cell in zip(u[inside].tolist(), v[inside].tolist()):
                    other = painted.setdefault(cell, i)
                    if owner[other, 0] != owner[i, 0]:
                        pair = (other, i) if area[which[other]] < area[which[i]] else (i, other)
                        name = (which[pair[0]], which[pair[1]])
                        count[name] = count.get(name, 0) + 1
                        if count[name] == LEAST:
                            room[tuple(owner[pair[0]].tolist())] = up
    return room


def main() -> None:
    files = [Path(name).resolve() for name in sys.argv[1:]] or sorted((ROOT / "art/models").glob("moon_*/*.glb"))
    for path in files:
        moved = spread(path)
        if moved:
            print(f"{path.relative_to(ROOT)}: moved {moved} parts")


main()
