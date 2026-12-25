"""Reads back a figure that tools/finale/figures.py wrote, for tools that build something from it."""
import json
import struct
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
KINDS = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read(name):
    """Its points, normals, faces, and what each point knows of the light: five numbers as in figures.shade(),
    or only the first for a figure of the older kind."""
    raw = (ROOT / f"art/models/finale_figures/{name}.glb").read_bytes()
    size = struct.unpack("<I", raw[12:16])[0]
    said = json.loads(raw[20:20 + size])

    def values(i):
        accessor = said["accessors"][i]
        kind = KINDS[accessor["componentType"]]
        found = np.frombuffer(raw, kind, accessor["count"] * WIDE[accessor["type"]], 28 + size + said["bufferViews"][accessor["bufferView"]]["byteOffset"]).astype(float)
        return (found / np.iinfo(kind).max if accessor.get("normalized") else found).reshape(accessor["count"], -1)

    part = said["meshes"][0]["primitives"][0]
    has = part["attributes"]
    tone = values(has["COLOR_0"])[:, :1]
    if "TEXCOORD_2" in has:
        flat = values(has["TEXCOORD_1"]) * 2 - 1
        r = np.linalg.norm(flat, axis=1)
        side = flat / np.maximum(r, 1e-6)[:, None] * np.sin(r * np.pi)[:, None]
        tone = np.column_stack([tone, side[:, 0], np.cos(r * np.pi), side[:, 1], values(has["TEXCOORD_2"])[:, 0] * 2 - 1])
    return values(has["POSITION"]), values(has["NORMAL"]), values(part["indices"]).astype(int).reshape(-1, 3), tone
