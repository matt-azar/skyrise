#!/usr/bin/env python3
"""What the sun sees of 85: how near to it the first thing is along each ray, as a picture.

  tools/finale/p85_sun.py [all|grown]      out/p85/sun.bin and sun_grown.bin, for tools/finale/p85_pack.gd

The shaders ask it whether something stands between a point and the sun (p85_sun.gdshaderinc), so that leaves,
people and rock all throw their shadows on one another without a live lamp. The grown tree has a picture of its own.
"""
import json
import sys
from pathlib import Path

import numba
import numpy as np
import trimesh
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE / "land")]
import p85 as land
from p85_trees import MODELS, RAW

ROOT = HERE.parents[1]
S = land.SUN
U = np.cross([0, 1, 0], S)
U /= np.linalg.norm(U)
V = np.cross(S, U)
TEXEL = 0.018
BOX = (-37.0, -9.0, 4096, 2560) # The least u and v, and how many dots.
# As in p85_leaf.gdshaderinc.
CELLS = [[0.1836, 0.1973, 0.8164, 1.0], [0.1777, 0.125, 0.8223, 1.0], [0.1816, 0.1777, 0.8184, 1.0], [0.1465, 0.502, 0.8535, 1.0], [0.1836, 0.123, 0.8164, 1.0], [0.1406, 0.1523, 0.8594, 1.0], [0.1953, 0.1191, 0.8047, 1.0], [0.1816, 0.3203, 0.8184, 1.0],
         [0.2188, 0.0176, 0.7812, 1.0], [0.2051, 0.0645, 0.7949, 1.0], [0.2246, 0.084, 0.7754, 1.0], [0.2363, 0.2109, 0.7637, 1.0], [0.0801, 0.1641, 0.9199, 1.0], [0.0, 0.0586, 1.0, 1.0], [0.1602, 0.2168, 0.8398, 1.0], [0.1543, 0.1211, 0.8457, 1.0]]


@numba.njit(cache=True)
def fill(depth, tris, uv, alpha, u0, v0, texel):
    high, wide = depth.shape
    for i in range(len(tris)):
        a, b, c = tris[i, 0], tris[i, 1], tris[i, 2]
        ax, ay, bx, by, cx, cy = (a[0] - u0) / texel, (a[1] - v0) / texel, (b[0] - u0) / texel, (b[1] - v0) / texel, (c[0] - u0) / texel, (c[1] - v0) / texel
        area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
        if abs(area) < 1e-9:
            continue
        x0, x1 = max(0, int(np.floor(min(ax, bx, cx) - 0.5))), min(wide - 1, int(np.ceil(max(ax, bx, cx))))
        y0, y1 = max(0, int(np.floor(min(ay, by, cy) - 0.5))), min(high - 1, int(np.ceil(max(ay, by, cy))))
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                px, py = x + 0.5, y + 0.5
                w1 = ((px - ax) * (cy - ay) - (py - ay) * (cx - ax)) / area
                w2 = ((bx - ax) * (py - ay) - (by - ay) * (px - ax)) / area
                w0 = 1 - w1 - w2
                if w0 < -1e-6 or w1 < -1e-6 or w2 < -1e-6:
                    continue
                d = w0 * a[2] + w1 * b[2] + w2 * c[2]
                if d <= depth[y, x]:
                    continue
                if len(uv):
                    s, t = w0 * uv[i, 0, 0] + w1 * uv[i, 1, 0] + w2 * uv[i, 2, 0], w0 * uv[i, 0, 1] + w1 * uv[i, 1, 1] + w2 * uv[i, 2, 1]
                    if alpha[min(int(t * alpha.shape[0]), alpha.shape[0] - 1), min(int(s * alpha.shape[1]), alpha.shape[1] - 1)] < 0.45:
                        continue
                depth[y, x] = d


def seen(p):
    return np.stack([p @ U, p @ V, p @ S], -1).astype("<f4")


NONE = np.zeros((0, 3, 2), "<f4")


def model(path, skip=("solid", "rail")):
    scene = trimesh.load(path)
    return np.concatenate([g.triangles for n, g in scene.geometry.items() if not n.startswith(skip)])


def placed(tris, x, y, z, yaw, size=1.0):
    a = np.radians(yaw)
    turn = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    return (tris * size) @ turn.T + [x, y, z]


def cards(name, at=(0, 0, 0, 0, 1.0)):
    """The triangles of a cloud of sprays, and their pictures."""
    raw = np.fromfile(RAW / f"{name}.bin", "<f4").reshape(-1, 16)
    card = trimesh.load(MODELS / "spray.glb").geometry["near"]
    v, uv = np.asarray(card.vertices), np.asarray(card.visual.uv) # trimesh turns v over.
    uv = np.stack([uv[:, 0], 1 - uv[:, 1]], 1)
    m = raw[:, :12].reshape(-1, 3, 4)
    box = np.array(CELLS)[raw[:, 12].astype(int)]
    wide, tall = box[:, 2] - box[:, 0], box[:, 3] - box[:, 1]
    q = v[None] * np.stack([wide, tall, tall], 1)[:, None]
    p = np.einsum("nij,nkj->nki", m[:, :, :3], q) + m[:, None, :, 3]
    cell = raw[:, 12].astype(int)
    t = np.stack([(cell % 4)[:, None] + box[:, 0:1] + uv[None, :, 0] * wide[:, None], (cell // 4)[:, None] + box[:, 1:2] + uv[None, :, 1] * tall[:, None]], -1) / 4
    f = np.asarray(card.faces)
    return placed(p[:, f].reshape(-1, 3, 3), *at), t[:, f].reshape(-1, 3, 2).astype("<f4")


def main():
    data = json.loads((ROOT / "data/finale/p85.json").read_text())
    alpha = np.asarray(Image.open(ROOT / "art/textures/finale_p85_leaves/color.png"))[:, :, 3].astype("<f4") / 255
    wanted = sys.argv[1:] or ["all", "grown"]
    if "all" in wanted:
        depth = np.full((BOX[3], BOX[2]), -200.0, "<f4")
        def solid(tris):
            fill(depth, seen(tris), NONE, alpha, BOX[0], BOX[1], TEXEL)
        def leafy(name, *at):
            tris, uv = cards(name, *at)
            fill(depth, seen(tris), uv, alpha, BOX[0], BOX[1], TEXEL)
        for name in ("p85_ground", "p85_cliff"):
            solid(model(ROOT / f"art/models/finale_rock/{name}.glb"))
        for kind, x, y, z, yaw, size in data["trees"]:
            solid(placed(model(MODELS / f"{kind}.glb"), x, y, z, yaw, size))
            leafy(f"{kind}_leaves", (x, y, z, yaw, size))
            if kind == "old":
                solid(placed(model(MODELS / "hollow.glb"), x, y, z, yaw, size))
        x, y, z = data["tree"]
        solid(placed(model(MODELS / "dante.glb"), x, y, z, 0))
        leafy("dante_leaves", (x, y, z, 0, 1.0))
        leafy("herbs_leaves")
        solid(placed(model(MODELS / "pool.glb"), x, y, z, 0))
        solid(placed(model(MODELS / "ring.glb"), *data["ring"], 0))
        for name, places in (("basin", data["basins"]), ("dial", [data["dial"]]), ("bench", [data["bench"]])):
            for at in places:
                solid(placed(model(MODELS / f"{name}.glb"), *at))
        figures = lambda name: model(ROOT / f"art/models/finale_figures/{name}.glb")
        for who, *at in data["begging"] + data["crowd"]:
            solid(placed(figures(who), *at))
        solid(placed(figures("p85_forese"), *data["forese"]))
        for number, *at in data["cantos"]:
            solid(placed(model(ROOT / "art/models/finale_rock/canto_purgatorio.glb"), *at))
        for at in (data["gate_on"], data["gate_back"]):
            solid(placed(model(ROOT / "art/models/finale_rock/gate_purgatorio.glb"), *at))
            a = np.radians(at[3])
            for side in (-1, 1):
                solid(placed(figures("standing_robed"), at[0] + np.cos(a) * side * 1.95 + np.sin(a) * 0.1, at[1], at[2] - np.sin(a) * side * 1.95 + np.cos(a) * 0.1, at[3] - side * 20))
        depth.astype("<f2").tofile(RAW / "sun.bin")
        print("the sun sees", round(float((depth > -199).mean()) * 100), "% of", BOX[2:])
        look = depth[::-1]
        ok = look > -199
        Image.fromarray((np.clip((look - look[ok].min()) / np.ptp(look[ok]), 0, 1) * 255).astype(np.uint8)).resize((2048, 1280)).save(ROOT / "out/p85/sun.png")
    if "grown" in wanted:
        at = (*data["ring"], 0, 1.0)
        parts = [(placed(model(MODELS / "grown.glb"), *at), NONE), cards("grown_leaves", at), cards("grown_blossom", at)]
        every = np.concatenate([seen(p[0]).reshape(-1, 3) for p in parts])
        low = np.floor(every[:, :2].min(0) * 10) / 10
        size = np.ceil((every[:, :2].max(0) - low) / TEXEL / 64).astype(int) * 64
        depth = np.full((size[1], size[0]), -200.0, "<f4")
        for tris, uv in parts:
            fill(depth, seen(tris), uv, alpha, low[0], low[1], TEXEL)
        depth.astype("<f2").tofile(RAW / "sun_grown.bin")
        data["sun_grown"] = [float(low[0]), float(low[1]), int(size[0]), int(size[1])]
    data["sun_u"], data["sun_v"] = [round(float(c), 6) for c in U], [round(float(c), 6) for c in V]
    data["sun_map"], data["texel"] = list(BOX), TEXEL
    (ROOT / "data/finale/p85.json").write_text(json.dumps(data) + "\n")


if __name__ == "__main__":
    main()
