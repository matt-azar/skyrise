#!/usr/bin/env python3
"""Pictures of the Empyrean's figures that keep their relief, for the thousands that are too far off to be meshes.

  tools/finale/d95_sprites.py     Needs tools/finale/figures.py d95_... first

Writes art/textures/d95/host.png, four across and two down: red and green are which way the surface faces, blue
is how open it is, from 0 to 0.5 for bodies and 0.5 to 1 for wings, alpha is where there is something. It prints
where each head is, for D95Rose.
"""
import json
import struct
from pathlib import Path

import numba
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SIZE, MORE = 512, 3
# Name, meters across a picture, degrees turned.
KINDS = [("d95_seat_pray", 1.7, 0), ("d95_seat_breast", 1.7, 10), ("d95_seat_open", 1.7, 0), ("d95_seat_veil", 1.7, -8),
         ("d95_seraph_pray", 0, 0), ("d95_seraph_arms", 0, 0), ("d95_child", 1.3, 0), ("d95_angel", 0, 0)]


def read(name):
    raw = (ROOT / f"art/models/finale_figures/{name}.glb").read_bytes()
    size = struct.unpack("<I", raw[12:16])[0]
    head, blob = json.loads(raw[20:20 + size]), raw[28 + size:]

    def take(i):
        a = head["accessors"][i]
        kind = {5126: "<f4", 5121: "u1", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
        width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        data = np.frombuffer(blob, kind, a["count"] * width, head["bufferViews"][a["bufferView"]]["byteOffset"]).reshape(-1, width)
        return data / np.iinfo(kind).max if a.get("normalized") else data
    mesh = head["meshes"][0]["primitives"][0]
    at = mesh["attributes"]
    return take(at["POSITION"]).astype(float), take(at["NORMAL"]).astype(float), take(at["COLOR_0"])[:, 0].astype(float), take(mesh["indices"]).reshape(-1, 3).astype(np.int64)


@numba.njit(cache=True)
def draw(p, n, tone, wing, f, size):
    out, deep = np.zeros((size, size, 5)), np.full((size, size), -1e9)
    for t in range(len(f)):
        a, b, c = f[t]
        area = (p[b, 0] - p[a, 0]) * (p[c, 1] - p[a, 1]) - (p[c, 0] - p[a, 0]) * (p[b, 1] - p[a, 1])
        if abs(area) < 1e-9:
            continue
        for y in range(max(0, int(min(p[a, 1], p[b, 1], p[c, 1]))), min(size, int(max(p[a, 1], p[b, 1], p[c, 1])) + 2)):
            for x in range(max(0, int(min(p[a, 0], p[b, 0], p[c, 0]))), min(size, int(max(p[a, 0], p[b, 0], p[c, 0])) + 2)):
                w0 = ((p[b, 0] - x) * (p[c, 1] - y) - (p[c, 0] - x) * (p[b, 1] - y)) / area
                w1 = ((p[c, 0] - x) * (p[a, 1] - y) - (p[a, 0] - x) * (p[c, 1] - y)) / area
                w2 = 1 - w0 - w1
                if w0 < 0 or w1 < 0 or w2 < 0:
                    continue
                z = w0 * p[a, 2] + w1 * p[b, 2] + w2 * p[c, 2]
                if z <= deep[y, x]:
                    continue
                deep[y, x] = z
                way = w0 * n[a] + w1 * n[b] + w2 * n[c]
                way /= np.sqrt((way ** 2).sum()) + 1e-9
                if way[2] < 0:
                    way = -way
                out[y, x, 0], out[y, x, 1] = way[0], way[1]
                out[y, x, 2] = w0 * tone[a] + w1 * tone[b] + w2 * tone[c]
                out[y, x, 3] = wing[t]
                out[y, x, 4] = 1
    return out


def picture(name, wide, degrees):
    points, normals, tone, faces = read(name)
    a = np.radians(degrees)
    spin = np.array([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]])
    size = SIZE * MORE
    # Wings are the parts behind the shoulders, to the side and over the head.
    middle = points[faces].mean(1)
    has_wings = "seraph" in name or "angel" in name
    side, high = np.abs(middle[:, 0]), middle[:, 1]
    wing = (((middle[:, 2] < -0.02) & (side > 0.24)) | (side > 0.5) | ((middle[:, 2] < -0.08) & (high > 1.35))).astype(float) * has_wings
    if not has_wings: # Cloth that lies on the ground would be a thin sliver to either side of the hem.
        faces = faces[(points[faces][:, :, 1] > 0.03).any(1)]
        wing = np.zeros(len(faces))
    p, n = points @ spin.T, normals @ spin.T
    crown = points[(np.abs(points[:, 0]) < 0.06) & (points[:, 2] > -0.06)]
    head = crown[crown[:, 1].argmax()] - [0, 0.12, 0]
    head = head @ spin.T
    low, high = p.min(0), p.max(0)
    wide = wide or max(high[1] - low[1], 2 * np.abs(p[:, 0]).max()) * 1.02
    shift = np.array([0, -(low[1] + high[1]) / 2 + wide / 2 if has_wings else 0.05, 0])
    q = np.column_stack([(p[:, 0] + shift[0]) / wide * size + size / 2, size - (p[:, 1] + shift[1]) / wide * size, p[:, 2]])
    made = draw(q, n, tone, wing, faces, size)
    small = made.reshape(SIZE, MORE, SIZE, MORE, 5)
    cover = small[..., 4].sum((1, 3))
    mean = small[..., :4].sum((1, 3)) / np.maximum(cover, 1)[..., None]
    # The colors run on beyond the edge, so that nothing dark bleeds in from there.
    from scipy.ndimage import distance_transform_edt
    near = distance_transform_edt(cover == 0, return_distances=False, return_indices=True)
    mean = mean[near[0], near[1]]
    blue = np.clip(mean[..., 2], 0, 0.96) * 0.5 + np.where(mean[..., 3] > 0.5, 0.52, 0)
    image = np.stack([mean[..., 0] * 0.5 + 0.5, mean[..., 1] * 0.5 + 0.5, blue, cover / MORE ** 2], -1)
    place = ((head[0] + shift[0]) / wide + 0.5, 1 - (head[1] + shift[1]) / wide)
    print(name, "Vector2(%.3f, %.3f)" % place, "%.2f m" % wide, len(faces))
    return (np.clip(image, 0, 1) * 255 + 0.5).astype(np.uint8)


if __name__ == "__main__":
    pictures = [picture(*kind) for kind in KINDS]
    sheet = np.concatenate([np.concatenate(pictures[:4], 1), np.concatenate(pictures[4:], 1)])
    folder = ROOT / "art/textures/d95"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet).save(folder / "host.png")
    Image.fromarray(picture("d95_witness", 1.9, 180)).save(folder / "witness.png") # From behind.
