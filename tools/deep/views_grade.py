#!/usr/bin/env python3
"""Turns the raw renders of views.py into the game's pictures, art/pictures/deep_views/YEAR_LAYER.webp.

  ~/.cache/skyrise-tools/blender/bin/python tools/deep/views_grade.py 1609 [--look]

--look also lays the layers over each other in ~/.cache/skyrise-tools/deep_views/YEAR.png. Then run tools/assets/compress.py.
"""
import sys
from pathlib import Path

import bpy
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom

ROOT = Path(__file__).resolve().parents[2]
CACHE = Path.home() / ".cache/skyrise-tools/deep_views"
RAW, OUT = CACHE / "out", ROOT / "art/pictures/deep_views"
# How bright each year is, how strong its colors are, a tone for its shadows,
# and how much they are lifted.
GRADE = {"1609": (.76, 1.2, (1.06, .98, .91), .86), "1664": (.85, 1.05, (1, 1, 1)), "1791": (.85, 1.1, (1, 1, 1)), "1846": (.40, 1.12, (1.02, .97, 1.0), .9), "1931": (.34, 1.05, (.98, .96, 1.05), .85), "2091": (.36, .85, (.94, 1.0, 1.04), .52)}
QUALITY = {"mover": 85, "near": 80, "middle": 80, "far": 82}


def read(path):
    image = bpy.data.images.load(str(path)); image.colorspace_settings.name = "Non-Color"; w, h = image.size
    a = np.empty(w * h * 4, np.float32); image.pixels.foreach_get(a); return a.reshape(h, w, 4)[::-1].copy()


def grade(rgb, how):
    light, full, tone, *lift = how
    x = np.maximum(rgb, 0) * light * np.array(tone, np.float32)
    if lift: x = x * (np.maximum(x.max(2, keepdims=True), 1e-5) / .3) ** (lift[0] - 1)
    x = x * .8; x = (x * (2.51 * x + .03)) / (x * (2.43 * x + .59) + .14)  # A film's curve.
    gray = (x * (.21, .72, .07)).sum(2, keepdims=True); x = np.clip(gray + (x - gray) * full, 0, 1)
    return np.where(x < .0031308, x * 12.92, 1.055 * np.maximum(x, 1e-6) ** (1 / 2.4) - .055)


def spread(rgb, alpha):
    """Carries colors out into what is clear, so that edges don't darken."""
    sum_, weight = rgb * alpha[..., None], alpha.copy(); out = rgb.copy(); left = 1 - np.clip(alpha * 4, 0, 1)
    for s in (2, 8, 40):
        w = gaussian_filter(weight, s) + 1e-5; c = np.stack([gaussian_filter(sum_[..., i], s) for i in range(3)], -1) / w[..., None]
        k = (left * (w > .002))[..., None]; out = out * (1 - k) + c * k; left = left * (w <= .02)
    return out


def carry_on(rgb, alpha, slope, down):
    """Draws the ground on for `down` rows below its near edge, in the colors it has there."""
    h, w = alpha.shape; line = np.interp(np.linspace(0, 1, w), np.linspace(0, 1, len(slope)), slope); row = np.clip(((.66 + line) / .96 * h).astype(int) - 2, 3, h - 2)
    x = np.arange(w); edge = np.mean([rgb[row - k, x] for k in (0, 1, 2)], 0); edge = np.stack([gaussian_filter(edge[:, i], 9) for i in range(3)], -1)
    y = np.arange(h)[:, None]; below = y - row[None, :]; keep = np.clip((down - below) / 12, 0, 1) * (below > 0)
    streak = 1 + .10 * (gaussian_filter(np.random.default_rng(3).normal(size=(h, w)), (.8, 3)) * 5).clip(-1, 1)
    new = edge[None] * streak[..., None]; k = keep[..., None]
    if alpha.min() >= 1: return rgb * (1 - k) + new * k, alpha
    return np.where(below[..., None] > 0, new, rgb), np.where(below > 0, keep, alpha)


if __name__ == "__main__":
    year = sys.argv[1]; OUT.mkdir(parents=True, exist_ok=True); whole = None
    for layer in ("far", "middle", "near", "mover"):
        if not (RAW / f"{year}_{layer}.exr").exists(): continue
        a = read(RAW / f"{year}_{layer}.exr"); alpha = np.clip(a[..., 3], 0, 1); rgb = a[..., :3]
        if layer != "far":
            rgb = rgb / np.maximum(alpha, 1e-3)[..., None]; rgb = grade(rgb, GRADE[year]); rgb = spread(rgb, alpha)
        else: rgb = grade(rgb, GRADE[year]); alpha[:] = 1
        rgb = np.nan_to_num(rgb)
        if layer == "middle":  # Walls that stood against a nearer house got no light at all.
            dull = np.average(rgb.reshape(-1, 3), axis=0, weights=alpha.ravel()) * .62; dark = gaussian_filter(np.clip(1 - rgb.max(2) / .10, 0, 1), 1.0)[..., None]; rgb = rgb + (dull - rgb) * dark
        if layer in ("far", "middle"): rgb, alpha = carry_on(rgb, alpha, np.load(RAW / f"{year}_edges.npy")[0 if layer == "middle" else 1], round(rgb.shape[0] * (.09 if layer == "middle" else .05)))
        seen = alpha.copy() if layer != "mover" else 0
        if layer != "mover": whole = rgb if whole is None else whole * (1 - seen[..., None]) + rgb * seen[..., None]
        eight = np.uint8(np.clip(np.dstack([rgb, alpha]) * 255 + .5, 0, 255))
        if layer == "far":  # Its alpha says where there is water.
            w = read(RAW / f"{year}_water.exr")[..., 0]; eight[..., 3] = np.uint8(np.clip(zoom(w, (eight.shape[0] / w.shape[0], eight.shape[1] / w.shape[1]), order=1), 0, 1) * 215 + 40)
        path = OUT / f"{year}_{layer}.webp"; Image.fromarray(eight).save(path, exact=True, quality=QUALITY[layer], method=6, alpha_quality=90); print(path.name, path.stat().st_size // 1024, "KB")
    if "--look" in sys.argv: Image.fromarray(np.uint8(np.clip(whole, 0, 1) * 255)).save(CACHE / f"{year}.png")
