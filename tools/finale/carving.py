#!/usr/bin/env python3
"""Draws the marks on carved figures, into art/textures/finale_carving/. figure_stone.gdshader reads them.

  tools/finale/carving.py [--look]

tool.png    the slope of chisel and rasp marks (r, g), how deep they are (b) and stains (a)
worn.png    the slope of pores, pits and cracks (r, g), how deep they are (b) and veins (a)

Both repeat. Then run tools/assets/compress.py art/textures/finale_carving.
"""
import sys
from pathlib import Path

import numba
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
N = 1024
dice = np.random.default_rng(5)


def cloud(low, high, steep=1.0, seed=0):
    """Noise that repeats, of waves between two sizes, from 0 to 1 evenly."""
    d = np.random.default_rng(seed)
    f = np.hypot(np.fft.fftfreq(N)[:, None], np.fft.fftfreq(N)[None]) * N
    wave = np.fft.fft2(d.normal(size=(N, N))) * ((f >= low) & (f <= high)) / np.maximum(f, 1) ** steep
    v = np.fft.ifft2(wave).real
    rank = np.empty(N * N)
    rank[np.argsort(v.ravel())] = np.linspace(0, 1, N * N)
    return rank.reshape(N, N)


@numba.njit(cache=True)
def strokes(high, rows):
    """Each stroke of a claw chisel leaves a few grooves side by side, and cuts away what was there."""
    for x, y, a, long, wide, teeth, deep in rows:
        c, s = np.cos(a), np.sin(a)
        r = int(long + wide) + 2
        for j in range(-r, r + 1):
            for i in range(-r, r + 1):
                u, v = i * c + j * s, -i * s + j * c
                if abs(u) >= long or abs(v) >= wide:
                    continue
                end = 1 - (u / long) ** 2 # Shallow where the tool comes and goes.
                side = 1 - (v / wide) ** 6
                groove = 0.55 + 0.45 * abs(np.cos((v / wide + 1) * 0.5 * np.pi * teeth))
                cut = -deep * min(1.0, end * 1.8) * side * (1.15 - groove * 0.8)
                py, px = (int(y) + j) % N, (int(x) + i) % N
                t = min(1.0, end * 3) * side
                high[py, px] = high[py, px] * (1 - t) + cut * t


@numba.njit(cache=True)
def dents(high, rows):
    for x, y, r, deep, flat in rows:
        k = int(r) + 1
        for j in range(-k, k + 1):
            for i in range(-k, k + 1):
                d = (i * i + (j * flat) ** 2) / (r * r)
                if d < 1:
                    py, px = (int(y) + j) % N, (int(x) + i) % N
                    high[py, px] = min(high[py, px], -deep * (1 - d) ** 0.7)


def slope(high, strong):
    x = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) * strong
    y = (np.roll(high, -1, 0) - np.roll(high, 1, 0)) * strong
    return np.clip(0.5 - x * 0.5, 0, 1), np.clip(0.5 - y * 0.5, 0, 1)


def blur(v, size):
    from scipy.ndimage import gaussian_filter
    return gaussian_filter(v, size, mode="wrap")


def tool():
    high = np.zeros((N, N))
    way = cloud(1, 3, 1, 1) * 3.2
    rows = []
    for _ in range(5200):
        x, y = dice.uniform(0, N, 2)
        big = dice.random() < 0.7
        a = way[int(y), int(x)] + dice.normal(0, 0.16) + (1.2 if dice.random() < 0.12 else 0)
        rows.append((x, y, a, dice.uniform(26, 62) if big else dice.uniform(12, 30), dice.uniform(11, 17) if big else dice.uniform(3, 5), dice.integers(3, 6) if big else 1, dice.uniform(0.5, 1.0) * (1 if big else 0.8)))
    strokes(high, np.array(rows, float))
    # Fine scratches of the rasp, all one way for a hand's breadth.
    fine = cloud(120, 380, 0, 3)
    a = cloud(1, 4, 1, 4) * np.pi
    drawn = np.zeros((N, N))
    y, x = np.mgrid[:N, :N]
    for k in range(-9, 10):
        drawn += fine[(y + np.round(k * np.sin(a)).astype(int)) % N, (x + np.round(k * np.cos(a)).astype(int)) % N]
    drawn = (drawn - drawn.mean()) / drawn.std()
    high = blur(high, 0.9) + drawn * 0.05
    r, g = slope(high, 2.4)
    stain = 0.6 * cloud(2, 14, 1.2, 8) + 0.4 * cloud(10, 160, 1.1, 9)
    return np.stack([r, g, np.clip(1 + high, 0, 1), stain], -1)


def worn():
    high = np.zeros((N, N))
    thick = cloud(2, 9, 1, 11)
    rows = []
    for _ in range(9000):
        x, y = dice.uniform(0, N, 2)
        if dice.random() < thick[int(y), int(x)] ** 2:
            r = min(1.2 + dice.pareto(2.6) * 1.3, 8)
            rows.append((x, y, r, dice.uniform(0.4, 1.0) * min(1, 0.35 + r / 9), dice.uniform(0.7, 1.4)))
    dents(high, np.array(rows, float))
    high += (cloud(60, 420, 0.4, 12) - 0.5) * 0.10
    # Cracks: the borders of two clouds, open only here and there.
    bent = cloud(2, 60, 1.3, 13)
    crack = np.clip(1 - np.abs(bent - 0.5) / 0.0042, 0, 1) * (cloud(1, 6, 1, 14) > 0.55)
    second = cloud(2, 90, 1.25, 15)
    crack = np.maximum(crack, np.clip(1 - np.abs(second - 0.44) / 0.003, 0, 1) * (cloud(1, 6, 1, 16) > 0.7) * 0.7)
    high = np.minimum(high, -blur(crack, 0.7) * 1.1)
    r, g = slope(blur(high, 0.6), 1.7)
    # Veins, some wide and faded and some like threads.
    vein = np.zeros((N, N))
    for seed, wide, at, dim in ((21, 0.05, 0.5, 0.55), (22, 0.012, 0.42, 1.0), (23, 0.008, 0.6, 0.8), (24, 0.10, 0.35, 0.3)):
        v = cloud(1, 40, 1.55, seed)
        vein = np.maximum(vein, np.exp(-(np.abs(v - at) / wide)) * dim * (0.25 + 0.75 * cloud(1, 8, 1, seed + 30)))
    return np.stack([r, g, np.clip(1 + high, 0, 1), vein], -1)


if __name__ == "__main__":
    folder = ROOT / "art/textures/finale_carving"
    folder.mkdir(parents=True, exist_ok=True)
    for name, made in (("tool", tool()), ("worn", worn())):
        picture = Image.fromarray((made * 255).round().astype(np.uint8), "RGBA")
        picture.save(folder / f"{name}.png", optimize=True)
        if "--look" in sys.argv:
            parts = [Image.fromarray((made[:, :, i] * 255).astype(np.uint8)) for i in range(4)]
            sheet = Image.new("L", (2048, 2048))
            for i, part in enumerate(parts):
                sheet.paste(part, (i % 2 * 1024, i // 2 * 1024))
            (ROOT / "out/figures").mkdir(parents=True, exist_ok=True)
            sheet.resize((1024, 1024)).save(ROOT / f"out/figures/carving_{name}.png")
