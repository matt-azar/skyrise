#!/usr/bin/env python3
"""Packs scanned sculpture into three light model files for the cathedral's roof, attic and masons' lodge.

  python3 tools/cathedral/roof_finds.py [KIT ...] [--look FILE]

`cathedral_roof_saints` is limestone for the roof walk, `cathedral_roof_casts` plaster for the lodge, and
`cathedral_roof_store` painted wood for the attic, in its own colors. All are CC0 scans by museums and
heritage groups, found by tools/assets/find_model.py. tools/rome/finds.py does the work: it thins each one out and
draws the set's colors into one picture. Here a scan can also be cropped to the shares `low` to `high` of its height.
Rows for docs/assets.csv are printed, not written.
"""
import csv
import json
import os
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from scipy.ndimage import median_filter

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "tools/rome"), str(ROOT / "tools/cathedral")]
import finds

STONE, PLASTER = (0.80, 0.745, 0.645), (0.88, 0.85, 0.79)
# name: (id in Objaverse, longest side in meters, triangles, more)
KITS = {
    "cathedral_roof_saints": (3, STONE, {
        "peter": ("9e6b4da152f64fa1b4b0613a57318751", 1.42, 4200, {"turn": [0, -90, 0]}),
        "paul": ("2195c3c0b9a140628e938ddb146d00ca", 1.42, 4200, {}),
        "bishop": ("7060550e6640460aa1b525f411acee7e", 1.45, 4200, {}),
        "benedict": ("96eadf67a4244051a3115c04149d5951", 1.42, 4200, {}),
        "angel": ("35da9b9d876d4db584ee9b1c472ab5a8", 0.86, 4600, {"low": 0.275}),
        "lion": ("46eea1a922bd433a935351e7c2eff652", 0.8, 4000, {"turn": [0, -55, 0]}),
        "lion_old": ("7b10b7a75d654f9693f68769585b5881", 0.72, 3200, {"turn": [0, 90, 0]}),
        "lion_head": ("19f2b4025f6c4c4db47214ce0605b866", 0.62, 3600, {"front": 130}),
    }),
    "cathedral_roof_casts": (4, PLASTER, {
        "capital_heart": ("0cadda3714d647939769cd222e53542f", 0.34, 2600, {}),
        "capital_rose": ("489d18a58e0a47d7b17f5d6be2e3ea53", 0.34, 2600, {}),
        "capital_knot": ("f6091e541dc742d19b2c6401b39fa7bd", 0.34, 2600, {}),
        "capital_tall": ("1b61fd199e744afa9bdb8f46cf843e31", 0.44, 3600, {}),
        "head_john": ("7e47e2cff08f48ef95dd36bde2f1d812", 0.46, 3200, {}),
        "putto": ("61", 0.4, 2200, {"turn": [0, -40, 0]}),
        "madonna": ("1b19a613767b4cfbb72f1c1b8f2bb32e", 0.78, 3400, {}),
        "david": ("Sculpture “King David”?", 1.25, 3600, {"turn": [0, -65, 0]}),
        "leaves": ("Relief with a Floral Decoration, c. 1700", 0.62, 2400, {}),
        "lady": ("e428ca260d614a04b295c50b0d43fee3", 1.5, 3800, {}),
        "cross_head": ("8a0a8a57c2214b10afc1868c1275cd01", 1.0, 3600, {"turn": [0, 180, 0]}),
    }),
    "cathedral_roof_store": (3, None, {
        "nicholas": ("064ebb4ccf0a4a22b09a63c93ce9925d", 1.25, 4200, {}),
        "sorrows": ("e601c914626e422c83ca161bb300b0f0", 1.05, 3400, {}),
        "risen": ("f12646e4e84c4647b9da2b04a4dd931f", 1.05, 3400, {}),
        "float": ("Procession float", 1.0, 3400, {}),
        "candlestick": ("Candlestick for five candles", 0.5, 2600, {}),
        "chest": ("Furriers' guild chest in Myślenice", 0.95, 2200, {}),
    }),
}
THUMB = {"61": "Putto head"} # Several share a name: which of them, in the order they are listed
ORDER = {"61": 0}


def known():
    return json.loads((Path.home() / ".cache/skyrise-models/objaverse_cc0.json").read_text())


def about(key, every):
    if key in THUMB:
        return [m for m in every if m["name"] == THUMB[key]][ORDER[key]]
    return next(m for m in every if m["id"] == "ov:" + key or m["name"].strip() == key)


_sampled = finds.sampled


def sampled(source, more):
    mesh, points, ways, colors = _sampled(source, more)
    if "front" in more: # A relief on a slab: only what is seen from the front, as heights on a grid of so many steps
        n, (low, high) = more["front"], (points.min(0), points.max(0))
        spot = np.clip((points[:, :2] - low[:2]) / (high - low)[:2] * (n - 1), 0, n - 1).round().astype(int)
        height = np.full((n, n), -np.inf)
        np.maximum.at(height, (spot[:, 1], spot[:, 0]), points[:, 2])
        height = median_filter(np.where(np.isfinite(height), height, low[2]), 3)
        height[[0, -1]] = height[:, [0, -1]] = low[2]
        x, y = np.meshgrid(np.linspace(low[0], high[0], n), np.linspace(low[1], high[1], n))
        i = (np.arange(n - 1)[:, None] * n + np.arange(n - 1)).ravel()
        mesh = finds.trimesh.Trimesh(np.stack([x, y, height], -1).reshape(-1, 3), np.concatenate([np.stack([i, i + 1, i + n], 1), np.stack([i + 1, i + n + 1, i + n], 1)]), process=False)
    if "low" in more or "high" in more:
        bottom, top = mesh.bounds[:, 1]
        a, b = bottom + (top - bottom) * more.get("low", 0), bottom + (top - bottom) * more.get("high", 1)
        y = mesh.triangles_center[:, 1]
        mesh.update_faces((y > a) & (y < b))
        mesh.remove_unreferenced_vertices()
        keep = (points[:, 1] > a) & (points[:, 1] < b)
        points, ways, colors = points[keep], ways[keep], colors[keep]
    return mesh, points, ways, colors


finds.sampled = sampled


def make(job):
    paint, name, source, size, count, more = job
    name, spots, normal, uv, faces, picture = finds.make((name, (source, size, count, more)))
    if paint is not None: # One stone for all of them. What was dark in the scan stays a little darker.
        gray = picture.mean(-1).astype(float)
        low, middle, high = np.percentile(gray, (4, 50, 97))
        level = np.clip((gray - middle) / max(high - low, 24), -0.75, 0.5)
        picture = (np.clip(np.array(paint) * (1 + 0.42 * level[..., None]) + np.array([0.012, 0, -0.018]) * level[..., None], 0, 1) * 255).astype(np.uint8)
    return name, spots, normal, uv, faces, picture


def look(everything, path):
    from PIL import Image
    side, tiles = 300, []
    for name, spots, _, uv, faces, picture in everything:
        for yaw in (20, 200):
            a, p = np.radians(yaw), np.radians(8)
            r = np.array([[1, 0, 0], [0, np.cos(p), -np.sin(p)], [0, np.sin(p), np.cos(p)]]) @ np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
            q = spots @ r.T
            scale = side * .94 / (q.max(0) - q.min(0))[:2].max()
            q = (q - (q.max(0) + q.min(0)) / 2) * scale
            canvas, depth = np.full((side, side, 3), 45.0), np.full((side, side), -1e9)
            for t in faces:
                x, y, z = q[t, 0] + side / 2, side / 2 - q[t, 1], q[t, 2]
                n = np.cross(q[t[1]] - q[t[0]], q[t[2]] - q[t[0]])
                if n[2] <= 0:
                    continue
                n /= np.linalg.norm(n)
                x0, x1, y0, y1 = max(int(x.min()), 0), min(int(x.max()) + 1, side - 1), max(int(y.min()), 0), min(int(y.max()) + 1, side - 1)
                gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
                d = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])
                if abs(d) < 1e-6:
                    continue
                w1 = ((gx - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (gy - y[0])) / d
                w2 = ((x[1] - x[0]) * (gy - y[0]) - (gx - x[0]) * (y[1] - y[0])) / d
                far = z[0] + w1 * (z[1] - z[0]) + w2 * (z[2] - z[0])
                hit = (w1 >= -.01) & (w2 >= -.01) & (w1 + w2 <= 1.01) & (far > depth[y0:y1 + 1, x0:x1 + 1])
                u = uv[t[0]][None, None] + w1[..., None] * (uv[t[1]] - uv[t[0]]) + w2[..., None] * (uv[t[2]] - uv[t[0]])
                h = picture.shape[0]
                color = picture[(u[..., 1] * h).astype(int).clip(0, h - 1), (u[..., 0] * h).astype(int).clip(0, h - 1)] * (0.35 + 0.8 * max(0, n @ np.array([-.45, .55, .7])))
                depth[y0:y1 + 1, x0:x1 + 1][hit] = far[hit]
                canvas[y0:y1 + 1, x0:x1 + 1][hit] = color[hit]
            tiles.append(np.clip(canvas, 0, 255).astype(np.uint8))
    while len(tiles) % 6:
        tiles.append(np.zeros((side, side, 3), np.uint8))
    Image.fromarray(np.vstack([np.hstack(tiles[i:i + 6]) for i in range(0, len(tiles), 6)])).save(path, quality=88)


if __name__ == "__main__":
    args = sys.argv[1:]
    sheet = args.pop(args.index("--look") + 1) if "--look" in args else None
    every, rows = known(), []
    for kit in [a for a in args if a != "--look"] or KITS:
        across, paint, things = KITS[kit]
        jobs = []
        for name, (key, size, count, more) in things.items():
            m = about(key, every)
            jobs.append((paint, name, m["path"].removeprefix("glbs/").removesuffix(".glb"), size, count, more))
            rows.append([f"art/models/{kit}/#{name}", m["name"], "https://sketchfab.com/3d-models/" + m["id"][3:], m["author"], "CC0"])
        with Pool(3) as pool:
            made = pool.map(make, jobs, chunksize=1)
        finds.write(kit, across, made)
        if sheet:
            look(made, sheet.replace(".jpg", f"_{kit.split('_')[-1]}.jpg"))
    csv.writer(sys.stdout, lineterminator="\n").writerows(rows)
