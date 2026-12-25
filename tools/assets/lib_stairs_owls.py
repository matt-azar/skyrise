#!/usr/bin/env python3
"""Carves the two stone owls at the foot of the Lanthorn Library's great stair, into
art/grand_library/stairs/owls.glb. All of it is our own arithmetic.

  tools/assets/lib_stairs_owls.py [preview.png]

Each is a distance field, skinned and thinned, with the shade in its hollows kept in the points'
colors. The head is a mesh of its own, because one of them turns. Uses pier_story_models.py, and
needs what that needs. An owl faces +Z, stands on y = 0 and is 1.4 m tall.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np

import pier_story_models as kit
from pier_story_models import ball, bar, bend, chain, cut, linear, skin, smin, speckle

OUT = Path(__file__).resolve().parents[2] / "art/grand_library/stairs/owls.glb"
NECK = np.array([0, 0.93, 0.0]) # The head turns around this.


def mirror(p):
    return np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], -1)


def box(p, at, half, r, turn=0.0, tip=0.0):
    q = p - np.array(at, float)
    c, s = np.cos(turn), np.sin(turn)
    q = np.stack([c * q[:, 0] - s * q[:, 2], q[:, 1], s * q[:, 0] + c * q[:, 2]], -1)
    c, s = np.cos(tip), np.sin(tip)
    q = np.stack([q[:, 0], c * q[:, 1] - s * q[:, 2], s * q[:, 1] + c * q[:, 2]], -1)
    q = np.abs(q) - (np.array(half, float) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r


def scales(u, v, tip=0.55):
    """Feathers laid like shingles, each over the row below it. `v` counts rows upward. Gives 0 at a
    feather's root and 1 at its tip, with a groove down its shaft."""
    out = np.zeros_like(u)
    done = np.zeros(len(u), bool)
    base = np.floor(v)
    for k in (2, 1, 0): # The highest row that still reaches this point lies on top.
        row = base + k
        shift = np.where(np.mod(row, 2) == 0, 0.0, 0.5)
        across = np.mod(u + shift, 1.0) - 0.5
        down = row - v
        reach = 1.0 + tip * np.sqrt(np.maximum(1 - (2 * across) ** 2, 0))
        here = (~done) & (down <= reach) & (down >= 0)
        t = (down / reach)[here]
        out[here] = t * np.minimum(1, (1 - t) / 0.13) - 0.3 * np.exp(-(across[here] / 0.08) ** 2) * t
        done |= here
    return out


def blend(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def body(p):
    m = mirror(p)
    y = p[:, 1]
    d = ball(p, (0, 0.60, 0.0), (0.275, 0.42, 0.245))
    d = smin(d, ball(p, (0, 0.72, 0.035), (0.25, 0.28, 0.235)), 0.08) # The chest
    d = smin(d, ball(p, (0, 0.93, -0.01), (0.2, 0.17, 0.18)), 0.09) # The neck
    d = smin(d, ball(m, (0.12, 0.27, 0.09), (0.13, 0.2, 0.15)), 0.06) # Feathered thighs
    theta = np.arctan2(p[:, 0], p[:, 2] + 0.02)
    breast = scales(theta / (2 * np.pi) * 18, y / 0.082)
    d = d - 0.019 * breast * blend(y, 0.14, 0.22)
    # Wings, folded: coverts like shingles above, long quills below, drawn back and down to the tail
    q = m - np.array([0.225, 0.62, -0.045])
    c, s = np.cos(0.13), np.sin(0.13)
    w = np.stack([c * q[:, 0] + s * q[:, 1], -s * q[:, 0] + c * q[:, 1], q[:, 2]], -1)
    c, s = np.cos(-0.22), np.sin(-0.22) # The wing leans back.
    w = np.stack([w[:, 0], c * w[:, 1] - s * w[:, 2], s * w[:, 1] + c * w[:, 2]], -1)
    wing = ball(w, (0, 0, 0), (0.088, 0.43, 0.185))
    along, high = w[:, 2], w[:, 1]
    coverts = scales(along / 0.095, high / 0.105)
    quills = np.mod((along + 0.05 * high) / 0.052, 1.0)
    quills = quills * np.minimum(1, (1 - quills) / 0.2)
    mix = blend(high, -0.06, 0.02)
    wing = wing - 0.022 * (coverts * mix + quills * (1 - mix)) - 0.012 * np.exp(-((high + 0.045) / 0.02) ** 2)
    d = smin(d, wing, 0.016)
    # The tail, down behind
    tail = box(p, (0, 0.29, -0.215), (0.13, 0.28, 0.04), 0.03, tip=0.12)
    d = smin(d, ball(p, (0, 0.33, -0.1), (0.17, 0.3, 0.15)), 0.07)
    d = smin(d, tail - 0.012 * np.abs(np.mod(p[:, 0] / 0.054 + 0.5, 1.0) - 0.5) * 2, 0.06)
    # Feet: a feathered shank and four toes each. The right one holds a book down.
    for side in (-1, 1):
        lift = 0.088 if side > 0 else 0.0
        x, z = side * 0.125, 0.185
        d = smin(d, bar(p, (x, 0.24, 0.13), (x, 0.085 + lift, z), 0.075, 0.05), 0.03)
        for angle, long in ((-0.42, 0.135), (0.0, 0.155), (0.42, 0.135)):
            way = np.array([np.sin(angle), 0, np.cos(angle)])
            a = np.array([x, 0.072 + lift, z])
            pts = [a, a + way * long * 0.45 + [0, 0.018, 0], a + way * long * 0.85 + [0, -0.012, 0]]
            d = smin(d, chain(p, bend(pts, 3), np.linspace(0.036, 0.026, 7), 0.012), 0.012)
            for t in (0.4, 0.75): # Knuckles
                d = smin(d, ball(p, a + way * long * t + [0, 0.02 - 0.02 * t, 0], 0.031), 0.012)
            claw = bend([pts[2], pts[2] + way * 0.045 + [0, 0.004, 0], pts[2] + way * 0.066 + [0, -0.046, 0]], 4)
            d = np.minimum(d, chain(p, claw, np.linspace(0.02, 0.004, 9), 0.006))
    # The book: boards, a hollow for the leaves and a rounded back
    at, turn = np.array([0.145, 0.085, 0.235]), 0.16
    whole = box(p, at, (0.15, 0.046, 0.115), 0.008, turn)
    leaves = box(p, at + [0.012, 0, 0.012], (0.158, 0.033, 0.122), 0.004, turn)
    inner = box(p, at, (0.139, 0.034, 0.104), 0.003, turn) + 0.0016 * np.sin(p[:, 1] * 900)
    d = np.minimum(d, np.minimum(np.maximum(whole, -leaves), inner))
    # What they stand on
    d = np.minimum(d, box(p, (0, 0.02, 0.0), (0.33, 0.026, 0.36), 0.008))
    return np.maximum(d, -y)


def head(p):
    """In the head's own frame: its pivot is the origin."""
    m = mirror(p)
    d = ball(p, (0, 0.13, 0.005), (0.232, 0.188, 0.2))
    d = smin(d, ball(p, (0, 0.03, 0.0), (0.225, 0.12, 0.2)), 0.05) # A ruff around the neck
    d = smin(d, ball(m, (0.115, 0.13, 0.07), (0.115, 0.125, 0.12)), 0.03)
    theta = np.arctan2(p[:, 0], p[:, 2])
    feathers = scales(theta / (2 * np.pi) * 24, (p[:, 1] + 0.35 * np.minimum(p[:, 2], 0)) / 0.058)
    # The face: two dishes with a raised rim, turned a little outward
    c, s = np.cos(0.36), np.sin(0.36)
    q = m - np.array([0.098, 0.125, 0.165])
    f = np.stack([c * q[:, 0] - s * q[:, 2], q[:, 1], s * q[:, 0] + c * q[:, 2]], -1)
    r = np.hypot(f[:, 0] / 0.98, f[:, 1] / 1.08)
    phi = np.arctan2(f[:, 1], f[:, 0])
    face = (r < 0.125) & (p[:, 2] > 0)
    d = d - 0.0125 * feathers * np.where(face, 0, 1)
    dish = np.linalg.norm(f * [1, 0.93, 1] - np.array([0, 0, 0.105]), axis=-1) - 0.143
    d = cut(d, dish, 0.012)
    d = d - 0.0035 * np.cos(phi * 26) * blend(r, 0.045, 0.07) * (1 - blend(r, 0.1, 0.115)) * (p[:, 2] > 0)
    rim = np.hypot(r - 0.112, f[:, 2] - 0.0) - 0.0135 - 0.003 * np.cos(phi * 30)
    d = smin(d, np.where(p[:, 2] > 0, rim, 1.0), 0.014)
    # Eyes with heavy lids. The pupils are drilled, as the old carvers did.
    eye = ball(f, (0, 0, -0.012), (0.053, 0.053, 0.05))
    d = np.minimum(d, eye)
    d = np.minimum(d, np.hypot(np.hypot(f[:, 0], f[:, 1]) - 0.053, f[:, 2] - 0.014) - 0.0075)
    d = cut(d, bar(f, (0, 0, 0.022), (0, 0, 0.07), 0.021, 0.021), 0.004)
    ring = np.hypot(np.hypot(f[:, 0], f[:, 1]) - 0.036, f[:, 2] - 0.03) - 0.0035
    d = cut(d, ring, 0.003)
    # The frown: from the beak up over the eyes and out along the horns
    brow = bend([(0.012, 0.15, 0.232), (0.06, 0.207, 0.222), (0.125, 0.245, 0.165), (0.17, 0.285, 0.085)], 6)
    d = smin(d, chain(m, brow, np.interp(np.linspace(0, 1, len(brow)), [0, 0.4, 1], [0.016, 0.03, 0.026]), 0.012), 0.014)
    for k, (tip, start) in enumerate((((0.232, 0.462, -0.005), 0.15), ((0.262, 0.41, -0.02), 0.175), ((0.198, 0.425, 0.018), 0.125))):
        tuft = bend([(start, 0.235, 0.07), (start + 0.045, 0.33, 0.045), tip], 6)
        d = smin(d, chain(m, tuft, np.interp(np.linspace(0, 1, len(tuft)), [0, 0.45, 1], [0.045, 0.034, 0.005]), 0.008, (1, 1, 0.62)), 0.008)
    horn = blend(p[:, 1], 0.25, 0.31)
    d = d - 0.006 * horn * np.sin((m[:, 0] - 0.35 * p[:, 1]) * 210)
    # The beak, and whiskers either side of it
    beak = bend([(0, 0.142, 0.205), (0, 0.105, 0.258), (0, 0.055, 0.262), (0, 0.026, 0.236)], 5)
    d = smin(d, chain(p, beak, np.interp(np.linspace(0, 1, len(beak)), [0, 0.35, 1], [0.03, 0.034, 0.006]), 0.008, (0.8, 1, 1)), 0.007)
    for k in range(5):
        a = -0.35 + k * 0.33
        way = np.array([np.sin(a) * 0.55 + 0.25, -np.cos(a), 0.12])
        start = np.array([0.02, 0.075, 0.225])
        d = smin(d, chain(m, bend([start, start + way * 0.05 + [0, 0, 0.012], start + way * 0.1 + [0, 0, -0.02]], 3), np.linspace(0.014, 0.004, 7), 0.004), 0.005)
    return d


def stone(p, n):
    c = linear("#cbbf9f") * (0.93 + 0.05 * speckle(p, 45, 3) + 0.03 * speckle(p, 160, 5))[:, None]
    up = np.clip(n[:, 1], 0, 1)[:, None] # Soot lies on what faces up, and hands and rain clean the rest.
    return np.clip(c * (1 - 0.13 * up * (0.7 + 0.3 * speckle(p, 14, 9))[:, None]), 0, 1)


def write(names):
    raw, views, accessors, made, nodes = b"", [], [], [], []

    def put(a, kind, target, code):
        nonlocal raw
        raw += b"\0" * (-len(raw) % 4)
        views.append({"buffer": 0, "byteOffset": len(raw), "byteLength": a.nbytes, "target": target})
        raw += a.tobytes()
        item = {"bufferView": len(views) - 1, "componentType": code, "count": a.size if kind == "SCALAR" else len(a), "type": kind}
        if kind == "VEC3":
            item |= {"min": a.min(0).tolist(), "max": a.max(0).tolist()}
        accessors.append(item)
        return len(accessors) - 1

    for name in names:
        p, n, c, i = kit.meshes[name]
        c = np.concatenate([np.clip(c, 0, 1), np.ones((len(c), 1))], 1)
        parts = {"POSITION": put(p.astype("<f4"), "VEC3", 34962, 5126), "NORMAL": put(n.astype("<f4"), "VEC3", 34962, 5126),
                 "COLOR_0": put(c.astype("<f4"), "VEC4", 34962, 5126)}
        made.append({"name": name, "primitives": [{"attributes": parts, "indices": put(i.astype("<u4").reshape(-1), "SCALAR", 34963, 5125), "material": 0}]})
        nodes.append({"mesh": len(made) - 1, "name": name})
    data = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": made,
            "materials": [{"name": "owl_stone", "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.88}}],
            "buffers": [{"byteLength": len(raw)}], "bufferViews": views, "accessors": accessors}
    text = json.dumps(data, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    raw += b"\0" * (-len(raw) % 4)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(raw)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(raw), b"BIN\0") + raw)
    print(OUT, OUT.stat().st_size // 1024, "KB")


def preview(path):
    """The owl from in front, half turned and behind, without a game."""
    from PIL import Image
    size, sheet = 620, []
    for turn in (0.0, 0.7, 1.57, 3.14):
        image, depth = np.full((size, size, 3), 40.0), np.full((size, size), -9.0)
        for name, lift in (("body", 0), ("head", NECK)):
            p, n, c, i = kit.meshes[name]
            p = p + lift
            r = np.array([[np.cos(turn), 0, np.sin(turn)], [0, 1, 0], [-np.sin(turn), 0, np.cos(turn)]])
            q, m = p @ r.T, n @ r.T
            for t in range(0, len(i), 1):
                a, b, k = i[t]
                tri = q[[a, b, k]]
                xy = np.stack([size / 2 + tri[:, 0] * 420, size - 12 - tri[:, 1] * 420], -1)
                x0, y0 = np.floor(xy.min(0)).astype(int)
                x1, y1 = np.ceil(xy.max(0)).astype(int) + 1
                gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, size)), np.arange(max(y0, 0), min(y1, size)))
                e = (xy[1, 0] - xy[0, 0]) * (xy[2, 1] - xy[0, 1]) - (xy[2, 0] - xy[0, 0]) * (xy[1, 1] - xy[0, 1])
                if abs(e) < 1e-9 or not gx.size:
                    continue
                u = ((gx - xy[0, 0]) * (xy[2, 1] - xy[0, 1]) - (xy[2, 0] - xy[0, 0]) * (gy - xy[0, 1])) / e
                v = ((xy[1, 0] - xy[0, 0]) * (gy - xy[0, 1]) - (gx - xy[0, 0]) * (xy[1, 1] - xy[0, 1])) / e
                z = tri[0, 2] + u * (tri[1, 2] - tri[0, 2]) + v * (tri[2, 2] - tri[0, 2])
                ok = (u >= -0.01) & (v >= -0.01) & (u + v <= 1.01) & (z > depth[gy, gx])
                if ok.any():
                    normal = m[[a, b, k]].mean(0)
                    light = 0.22 + 0.85 * max(0, normal @ np.array([-0.48, 0.62, 0.62]))
                    image[gy[ok], gx[ok]] = 255 * np.clip(c[[a, b, k]].mean(0) * light, 0, 1) ** (1 / 2.2)
                    depth[gy[ok], gx[ok]] = z[ok]
        sheet.append(image)
    Image.fromarray(np.concatenate(sheet, 1).astype(np.uint8)).save(path)


if __name__ == "__main__":
    skin("body", body, (-0.40, -0.01, -0.42), (0.40, 1.10, 0.44), 0.0066, 42000, stone)
    skin("head", head, (-0.32, -0.12, -0.24), (0.32, 0.50, 0.30), 0.0052, 28000, stone)
    p, n, c, i = kit.meshes["body"] # The other one keeps its book under the other claw.
    kit.meshes["body_left"] = (p * [-1, 1, 1], n * [-1, 1, 1], c, i[:, ::-1])
    write(["body", "body_left", "head"])
    if len(sys.argv) > 1:
        preview(sys.argv[1])
