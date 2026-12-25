"""Draws a sheet of meshes with a plain depth buffer, to look at them without starting the game."""
import math

import numpy as np
from PIL import Image

SIDE = 300


def draw(meshes, path, across=5, yaws=(28,), pitch=14):
    tiles = []
    for m in meshes.values():
        for yaw in yaws:
            tiles.append(one(m, yaw, pitch))
    while len(tiles) % across:
        tiles.append(np.full((SIDE, SIDE, 3), 40, "uint8"))
    Image.fromarray(np.vstack([np.hstack(tiles[i:i + across]) for i in range(0, len(tiles), across)])).save(path)


def one(m, yaw, pitch):
    a, b = math.radians(yaw), math.radians(pitch)
    r = np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]]) @ np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    parts = [q for ps in m.parts.values() for q in ps]
    every = np.vstack([q[0] for q in parts]) @ r.T
    low, high = every.min(0), every.max(0)
    scale = SIDE * 0.9 / max(high[0] - low[0], high[1] - low[1])
    shift = SIDE / 2 - (low + high) / 2 * scale
    picture, depth = np.full((SIDE, SIDE), 40.0), np.full((SIDE, SIDE), -1e9)
    for p, n, _, t in parts:
        q, light = (p @ r.T) * scale + shift, np.clip((n @ r.T) @ np.array([-0.5, 0.6, 0.62]), 0, 1) * 190 + 45
        for tri in t:
            x, y, z = q[tri, 0], SIDE - q[tri, 1], q[tri, 2]
            area = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
            if area >= 0: # Its back. A sheet with holes shows triangles that face the wrong way.
                continue
            x0, x1, y0, y1 = int(max(x.min(), 0)), int(min(x.max() + 1, SIDE - 1)), int(max(y.min(), 0)), int(min(y.max() + 1, SIDE - 1))
            if x0 > x1 or y0 > y1:
                continue
            u, v = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
            w1 = ((u - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (v - y[0])) / area
            w2 = ((x[1] - x[0]) * (v - y[0]) - (u - x[0]) * (y[1] - y[0])) / area
            w0 = 1 - w1 - w2
            far = w0 * z[0] + w1 * z[1] + w2 * z[2]
            hit = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6) & (far > depth[y0:y1 + 1, x0:x1 + 1])
            depth[y0:y1 + 1, x0:x1 + 1][hit] = far[hit]
            picture[y0:y1 + 1, x0:x1 + 1][hit] = (w0 * light[tri[0]] + w1 * light[tri[1]] + w2 * light[tri[2]])[hit]
    return np.repeat(picture[..., None], 3, 2).astype("uint8")
