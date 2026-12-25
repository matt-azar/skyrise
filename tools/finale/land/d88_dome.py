#!/usr/bin/env python3
"""Draws what is engraved in the dome of Paradiso 88: the path of Mercury as seen from the earth, which is a
circle carried round on another circle, and the circles that Ptolemy explained it with.

It writes art/pictures/paradiso/d88_engraved.png: the dome from straight below. Red is how far a point is from the
nearest line (0.5 is on it, 1.2 m to black or white), green how far along the path that is, blue a soft cloud.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[3]
DOTS, QUARTER = 2048, 28.75 * np.pi / 2 # From the crown to the water, in meters.
LOOPS, YEARS = 22, 7 # It comes back to where it was after seven years, nearly.

if __name__ == "__main__":
    t = np.linspace(0, 2 * np.pi * YEARS, 60000)
    fast = 1 + LOOPS / YEARS
    path = np.stack([np.cos(t) + 0.387 * np.cos(fast * t), np.sin(t) + 0.387 * np.sin(fast * t)], 1) * 0.50
    y, x = np.meshgrid(np.linspace(-1, 1, DOTS), np.linspace(-1, 1, DOTS), indexing="ij")
    p = np.stack([x.ravel(), y.ravel()], 1)
    far, which = cKDTree(path).query(p)
    far *= QUARTER
    along = which / len(path)
    r = np.hypot(*p.T)
    # The deferent, thin, and eleven of the small circles it carries.
    thin = np.abs(r - 0.50) * QUARTER + 0.02
    for i in range(11):
        a = 2 * np.pi * i / 11
        thin = np.minimum(thin, np.abs(np.hypot(p[:, 0] - np.cos(a) * 0.5, p[:, 1] - np.sin(a) * 0.5) - 0.387 * 0.5) * QUARTER + 0.022)
    side = thin < far
    along[side] = 0.96
    d = np.minimum(far, thin) - 0.02
    cloud = np.random.default_rng(4).normal(size=(DOTS, DOTS))
    cloud = gaussian_filter(cloud, 9, mode="wrap") * 9 + gaussian_filter(cloud, 40, mode="wrap") * 40
    cloud = np.clip(0.5 + cloud * 0.55, 0, 1)
    whole = np.stack([np.clip(0.5 + d / 2.4, 0, 1), along, cloud.ravel()], 1).reshape(DOTS, DOTS, 3)
    out = ROOT / "art/pictures/paradiso/d88_engraved.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((whole * 255).round().astype(np.uint8)).save(out, optimize=True)
    print(out.stat().st_size // 1024, "KB")
