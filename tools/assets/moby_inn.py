#!/usr/bin/env python3
"""Paints the pictures of the Spouter-Inn: the besmoked oil painting of chapter 3, and what it
passes for on the way.

  tools/assets/moby_inn.py            Everything
  tools/assets/moby_inn.py oil heath  Only these

Every picture is our own arithmetic. A reference is built from shapes and noise, then painted over in strokes
from a wide brush to a narrow one. It writes art/textures/moby_inn/.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter, map_coordinates, zoom
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/moby_inn"
W, H = 1280, 800
yy, xx = np.mgrid[0:H, 0:W] / H # x runs to 1.6, y down to 1.


def rgb(text):
    return np.array([int(text[i:i + 2], 16) for i in (1, 3, 5)]) / 255.0


def fbm(seed, scale, octaves=5, stretch=(1, 1), shape=(H, W)):
    r, out, loud = np.random.default_rng(seed), np.zeros(shape), 1.0
    for _ in range(octaves):
        h, w = int(scale * stretch[1] * shape[0] / H) + 4, int(scale * stretch[0] * shape[1] / H) + 4
        grid = r.normal(size=(h, w))
        ys = np.linspace(1, h - 2.001, shape[0])[:, None] * np.ones(shape[1])
        xs = np.linspace(1, w - 2.001, shape[1])[None] * np.ones(shape[0])[:, None]
        out += loud * map_coordinates(grid, [ys, xs], order=3)
        loud *= 0.5
        scale *= 2
    return out / 1.4


def warped(field, dx, dy):
    return map_coordinates(field, [np.clip(yy * H + dy * H, 0, H - 1), np.clip(xx * H + dx * H, 0, W - 1)], order=1, mode="nearest")


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def over(base, color, mask):
    return base * (1 - mask[..., None]) + np.asarray(color) * mask[..., None]


def spline(points, n=200):
    p = [np.array(q, float) for q in points]
    out = []
    for i in range(len(p) - 1):
        a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
        for t in np.linspace(0, 1, n // (len(p) - 1), endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-1]])


def tube(points):
    """How far inside a tapering bar each dot is (1 on the line, 0 at the edge), and the way its skin faces."""
    line = spline(points)
    found, i = cKDTree(line[:, :2]).query(np.stack([xx, yy], -1).reshape(-1, 2))
    i = i.reshape(H, W)
    off = np.stack([xx - line[i, 0], yy - line[i, 1]], -1) / line[i, 2][..., None]
    return 1 - found.reshape(H, W) / line[i, 2], off, i / len(line)


BODY = [(0.40, 0.475, 0.098), (0.50, 0.405, 0.125), (0.64, 0.345, 0.135), (0.80, 0.325, 0.128), (0.96, 0.345, 0.104), (1.10, 0.375, 0.072), (1.22, 0.365, 0.042), (1.32, 0.305, 0.024), (1.385, 0.225, 0.017)]
MASTS = [(0.63, 0.505), (0.80, 0.47), (0.975, 0.465)]


def polygon(points, blur=1.0):
    image = Image.new("L", (W * 2, H * 2))
    ImageDraw.Draw(image).polygon([(x * H * 2, y * H * 2) for x, y in points], fill=255)
    return gaussian_filter(np.asarray(image.resize((W, H), Image.LANCZOS)) / 255.0, blur)


def lines(strokes, blur=0.6):
    image = Image.new("L", (W * 2, H * 2))
    draw = ImageDraw.Draw(image)
    for points, wide in strokes:
        draw.line([(x * H * 2, y * H * 2) for x, y in points], fill=255, width=max(1, int(wide * H * 2)), joint="curve")
    return gaussian_filter(np.asarray(image.resize((W, H), Image.LANCZOS)) / 255.0, blur)


def masts(blur=0.8):
    # Stouter below, each leaning a little its own way, and splintered at the top.
    low = [([(x + 0.030 - i * 0.004, 0.83), (x + 0.012, top + 0.17)], 0.0085) for i, (x, top) in enumerate(MASTS)]
    high = [([(x + 0.012, top + 0.17), (x + 0.001, top + 0.03)], 0.0058) for x, top in MASTS]
    tips = [([(x + 0.003, top + 0.05), (x + d, top + 0.004 + abs(d))], 0.0022) for x, top in MASTS for d in (-0.004, 0.0, 0.005)]
    return lines(low + high + tips, blur)


def painted(reference, seed=1, brushes=(46, 24, 12, 6, 3), way=None, wild=0.05, fine=None):
    """Paints a picture over in strokes. Returns it and how thick the paint lies."""
    r = np.random.default_rng(seed)
    base = Image.fromarray((np.clip(gaussian_filter(reference, (30, 30, 0)), 0, 1) * 255).astype(np.uint8))
    thick = Image.new("L", (W, H), 90)
    for n, brush in enumerate(brushes):
        soft = gaussian_filter(reference, (brush * 0.4, brush * 0.4, 0))
        gray = gaussian_filter(reference.mean(-1), brush * 0.8 + 1)
        gy, gx = np.gradient(gray)
        angle = np.arctan2(gx, -gy) if way is None else way + 0 * gx
        if way is not None: # Along edges where there are any, else the way the wind blows.
            sure = step(0.0006, 0.004, np.hypot(gx, gy))
            edge = np.arctan2(gx, -gy)
            angle = np.arctan2(np.sin(2 * edge) * sure + np.sin(2 * way) * (1 - sure), np.cos(2 * edge) * sure + np.cos(2 * way) * (1 - sure)) / 2
        now = np.asarray(base).astype(float) / 255
        wrong = gaussian_filter(np.abs(now - soft).sum(-1), brush * 0.5)
        gap = max(brush * 0.62, 2.2)
        spots = [(y, x) for y in np.arange(0, H, gap) for x in np.arange(0, W, gap)]
        r.shuffle(spots)
        draw, high = ImageDraw.Draw(base), ImageDraw.Draw(thick)
        for y, x in spots:
            y, x = y + r.normal() * gap * 0.4, x + r.normal() * gap * 0.4
            iy, ix = int(np.clip(y, 0, H - 1)), int(np.clip(x, 0, W - 1))
            if n and wrong[iy, ix] < (0.035 if fine is None or not fine[iy, ix] else 0.012):
                continue
            color = np.clip(soft[iy, ix] * (1 + r.normal() * wild) + r.normal(size=3) * wild * 0.25, 0, 1)
            path, px, py = [(x, y)], x, y
            last = None
            for _ in range(4 if n else 6):
                a = angle[int(np.clip(py, 0, H - 1)), int(np.clip(px, 0, W - 1))]
                if last is not None and np.cos(a - last) < 0:
                    a += np.pi
                last = a
                px, py = px + np.cos(a) * brush * 0.62, py + np.sin(a) * brush * 0.62
                path.append((px, py))
            tone = tuple(int(c * 255) for c in color)
            lift = int(np.clip(110 + r.normal() * 40, 20, 235))
            for draws, fill in ((draw, tone), (high, lift)):
                draws.line(path, fill=fill, width=max(1, int(brush * 0.8)), joint="curve")
            if brush >= 6: # Bristles
                for _ in range(3):
                    off = r.uniform(-0.36, 0.36) * brush
                    a = np.arctan2(path[1][1] - path[0][1], path[1][0] - path[0][0]) + np.pi / 2
                    bent = [(q[0] + np.cos(a) * off, q[1] + np.sin(a) * off) for q in path]
                    k = 1 + r.normal() * 0.09
                    draw.line(bent, fill=tuple(int(np.clip(c * k, 0, 1) * 255) for c in color), width=max(1, int(brush * 0.1)))
                    high.line(bent, fill=int(np.clip(lift + r.normal() * 45, 0, 255)), width=max(1, int(brush * 0.1)))
    return np.asarray(base).astype(float) / 255, np.asarray(thick).astype(float) / 255


def clouds(seed, low, high, light=None, at=(0.95, 0.2), wide=0.5):
    n = fbm(seed, 3, 6, (1, 1.6))
    n = warped(n, 0.12 * fbm(seed + 1, 2, 3), 0.08 * fbm(seed + 2, 2, 3))
    base = over(np.zeros((H, W, 3)) + rgb(low), rgb(high), step(-0.8, 1.3, n))
    if light:
        glow = np.exp(-(((xx - at[0]) / wide) ** 2 + ((yy - at[1]) / (wide * 0.45)) ** 2)) * step(-0.9, 0.9, n)
        base = over(base, rgb(light), np.clip(glow, 0, 1))
    return base


def sea(base, seed, deep, face, foam, top=0.62, rows=6, rough=0.05, froth=1.0):
    r = np.random.default_rng(seed)
    for k in range(rows):
        part = k / (rows - 1)
        x = xx[0]
        tall = rough * (0.5 + part * 1.3)
        ridge = top + (1.0 - top) * part * 0.86 - tall * 0.3
        curve = np.zeros(W)
        for _ in range(5):
            curve += np.abs(np.sin(x * r.uniform(2, 9) / (0.6 + part) + r.uniform(0, 6))) * r.uniform(0.2, 0.6)
        line = ridge - tall * (curve / 1.4 - 0.6)
        down = yy - line[None]
        inside = step(0, 0.004, down)
        n = warped(fbm(seed + k, 6, 5, (1, 2.4)), 0.02 * fbm(seed + k + 40, 5, 2), 0 * xx)
        shade = np.exp(-np.clip(down, 0, 1) / (0.03 + 0.06 * part)) * (0.55 + 0.45 * n)
        color = over(np.zeros((H, W, 3)) + rgb(deep), rgb(face), np.clip(shade, 0, 1))
        crest = np.clip(np.exp(-np.clip(down, 0, 1) / (0.010 + 0.022 * part)) * step(-0.3, 1.1, n) * 1.3, 0, 1) * froth
        streak = step(0.9, 1.7, warped(fbm(seed + k + 9, 14, 4, (0.5, 2.6)), 0.03 * n, 0.03 * n)) * 0.5 * froth * step(0, 0.02, down)
        color = over(color, rgb(foam), np.clip(crest + streak, 0, 1))
        base = over(base, color, inside)
    return base


def whale(base, deep="#07090a", mid="#1d2526", rim="#8f9a86", clear=1.0):
    inside, off, along = tube(BODY)
    # The head of a sperm whale is a block, so square off its front.
    brow = polygon([(0.318, 0.40), (0.395, 0.325), (0.52, 0.27), (0.60, 0.42), (0.46, 0.56), (0.375, 0.59), (0.322, 0.515)], 5)
    mask = np.maximum(step(-0.02, 0.06, inside), step(0.35, 0.6, brow))
    flukes = polygon([(1.378, 0.245), (1.36, 0.19), (1.30, 0.135), (1.225, 0.115), (1.30, 0.095), (1.372, 0.115), (1.408, 0.152), (1.45, 0.125), (1.52, 0.12), (1.575, 0.165), (1.51, 0.175), (1.45, 0.205), (1.402, 0.25)], 1.2)
    fin = polygon(spline([(0.655, 0.43), (0.665, 0.49), (0.70, 0.545), (0.745, 0.572), (0.765, 0.555), (0.755, 0.505), (0.725, 0.44)], 60), 1.6)
    hump = polygon(spline([(0.93, 0.26), (0.99, 0.236), (1.035, 0.262), (1.065, 0.284), (1.09, 0.290), (1.12, 0.312), (1.15, 0.33), (1.0, 0.34)], 80), 2)
    mask = np.clip(np.maximum.reduce([mask, flukes, hump]), 0, 1)
    up = np.clip(-off[..., 1], -1, 1)
    hide = fbm(77, 10, 5, (0.5, 2.6))
    creases = fbm(78, 26, 3, (0.35, 2.2)) * step(0.3, 0.75, along)
    light = step(0.25, 1.05, up + 0.22 * off[..., 0] + 0.10 * hide + 0.07 * creases)
    body = over(np.zeros((H, W, 3)) + rgb(deep), rgb(mid), np.clip(step(-0.7, 0.8, up + 0.22 * hide), 0, 1))
    body = over(body, rgb(rim), light * 0.85 * clear)
    # Old scars, as if the harpoons had missed on purpose.
    scars = lines([(spline(q, 40), w) for q, w in [([(0.40, 0.40), (0.45, 0.375), (0.51, 0.40), (0.54, 0.45)], 0.003), ([(0.44, 0.35), (0.52, 0.345), (0.58, 0.385)], 0.002), ([(0.70, 0.27), (0.75, 0.285), (0.78, 0.32), (0.785, 0.37)], 0.0022), ([(0.88, 0.27), (0.91, 0.30), (0.915, 0.34)], 0.0018)]], 1.2) * step(-0.8, 0.5, creases + hide)
    body = over(body, rgb("#76806f"), scars * 0.6 * clear)
    out = over(base, body, mask)
    out = over(out, rgb(rim) * 0.75, np.clip(flukes * step(0.2, -0.1, yy - 0.17 + 0.4 * (xx - 1.4) * np.sign(1.4 - xx)) * 0.55, 0, 1) * clear)
    # The mouth: a long thin jaw, let down, with its teeth.
    gape = polygon([(0.41, 0.56), (0.47, 0.545), (0.59, 0.475), (0.56, 0.51), (0.50, 0.585), (0.455, 0.615), (0.425, 0.615)], 2.5)
    out = over(out, over(np.zeros((H, W, 3)) + rgb("#0d0706"), rgb("#41211b"), step(0.45, 0.60, xx) * 0.8), gape * 0.95)
    jaw, joff, _ = tube([(0.61, 0.478, 0.020), (0.565, 0.535, 0.018), (0.515, 0.588, 0.0145), (0.46, 0.628, 0.010), (0.425, 0.640, 0.006)])
    out = over(out, over(np.zeros((H, W, 3)) + rgb(deep), rgb(rim), step(0.1, 0.9, -joff[..., 0] * 0.7 - joff[..., 1] * 0.6)), step(0, 0.12, jaw))
    teeth = []
    for i in range(12):
        t = i / 11
        x = 0.432 + 0.115 * t
        y = np.interp(x, [0.425, 0.46, 0.515, 0.565], [0.632, 0.617, 0.573, 0.519])
        teeth.append(([(x, y), (x - 0.007, y - 0.013 - 0.004 * np.sin(i * 2.3))], 0.0036))
    out = over(out, rgb("#cfc6a4"), lines(teeth, 0.5) * clear)
    out = over(out, over(np.zeros((H, W, 3)) + rgb(deep), rgb(mid) * 1.5, step(0.45, 0.62, 1 - yy + xx * 0.1)), fin)
    eye = np.exp(-(((xx - 0.566) / 0.0062) ** 2 + ((yy - 0.448) / 0.0046) ** 2))
    lid = np.exp(-(((xx - 0.566) / 0.022) ** 2 + ((yy - 0.446) / 0.016) ** 2))
    out = over(out, rgb("#5d6457"), lid * 0.5 * clear)
    out = over(out, rgb("#0a0705"), np.clip(eye * 1.7, 0, 1))
    out = over(out, rgb("#e8b766"), np.clip(np.exp(-(((xx - 0.5642) / 0.0021) ** 2 + ((yy - 0.4463) / 0.0019) ** 2)) * 1.2, 0, 1) * clear)
    return out, mask


def oil():
    base = clouds(3, "#0e1213", "#3a4038", "#b9a873", (1.02, 0.10), 0.62)
    base = over(base, rgb("#11161a"), step(0.55, 0.1, xx + 0.15 * fbm(5, 3, 3)) * 0.75)
    base = sea(base, 21, "#0a1413", "#31463f", "#aab09a", 0.66, 3, 0.055, 0.7)
    # The Cape-Horner, half foundered
    hull = polygon([(0.505, 0.755), (0.545, 0.792), (0.70, 0.812), (0.90, 0.812), (1.06, 0.788), (1.10, 0.765), (1.085, 0.845), (1.03, 0.90), (0.62, 0.90), (0.54, 0.86)], 1)
    base = over(base, rgb("#120d09"), hull)
    base = over(base, rgb("#6e6148"), lines([([(0.512, 0.762), (0.55, 0.797), (0.70, 0.817), (0.90, 0.817), (1.06, 0.793), (1.095, 0.772)], 0.004)], 0.8) * 0.8)
    base = over(base, rgb("#8b7f60"), lines([([(x, 0.832), (x + 0.011, 0.832)], 0.008) for x in np.arange(0.60, 1.04, 0.05)], 0.6) * 0.45)
    base = over(base, rgb("#463c2c"), lines([([(0.505, 0.757), (0.42, 0.70)], 0.007)], 0.7)) # Bowsprit
    rig = []
    for x, top in MASTS:
        for side in (-1, 1):
            rig.append(([(x + side * 0.05, 0.808), (x + 0.004, top + 0.10)], 0.0014))
            rig.append(([(x + side * 0.03, 0.812), (x + 0.004, top + 0.10)], 0.0012))
        rig.append(([(x - 0.045, top + 0.155), (x + 0.012, top + 0.135), (x + 0.028, top + 0.142)], 0.005)) # Broken yards
        rig.append(([(x + 0.03, top + 0.145), (x + 0.045, top + 0.21), (x + 0.036, top + 0.25)], 0.0018))
    base = over(base, rgb("#4a5a66"), lines(rig, 0.6) * 0.8)
    base, mask = whale(base)
    base = over(base, rgb("#4a6377"), masts(0.8) * 0.95)
    base = over(base, rgb("#8ba3b5"), np.roll(masts(0.8), -3, 1) * masts(0.8) ** 2 * 0.45)
    # Water pouring off him, and the sea he left
    n = fbm(60, 9, 5, (2.6, 0.7))
    fall = step(0.6, 1.5, n) * step(0.0, 0.12, yy - (0.40 + 0.10 * np.abs(xx - 0.9))) * step(0.36, 0.0, yy - 0.44) * step(0.62, 0.72, xx) * step(1.24, 1.05, xx)
    base = over(base, rgb("#b9c0ae"), fall * 0.42)
    spray = np.exp(-(((xx - 1.24) / 0.17) ** 2 + ((yy - 0.70) / 0.13) ** 2)) * step(-0.5, 1.2, fbm(61, 8, 6))
    base = over(base, rgb("#c6c8b2"), np.clip(spray * 0.95, 0, 1))
    swell = polygon([(0, 1), (0, 0.83)] + [tuple(q) for q in spline([(0.0, 0.83), (0.25, 0.86), (0.45, 0.80), (0.58, 0.79), (0.74, 0.845), (0.95, 0.86), (1.12, 0.80), (1.3, 0.765), (1.45, 0.80), (1.6, 0.78)], 160)] + [(1.6, 1)], 1)
    top = np.argmax(swell > 0.5, axis=0) / H
    down = yy - top[None]
    churn = warped(fbm(63, 9, 6, (1, 1.8)), 0.05 * fbm(64, 4, 3), 0.03 * fbm(65, 4, 3))
    water = over(np.zeros((H, W, 3)) + rgb("#07100f"), rgb("#2f4a42"), np.clip(np.exp(-np.clip(down, 0, 1) / 0.07) * (0.6 + 0.4 * churn), 0, 1))
    water = over(water, rgb("#c0c3ac"), np.clip(np.exp(-np.clip(down, 0, 1) / 0.022) * step(-0.8, 0.9, churn) + step(0.35, 1.4, churn) * 0.55, 0, 1))
    base = over(base, water, swell)
    front = sea(np.zeros((H, W, 3)) - 1, 33, "#050c0b", "#223731", "#a4a994", 0.90, 2, 0.06, 0.9)
    base = np.where(front < 0, base, front)
    base = np.clip(base * (1.08 - 0.32 * ((xx - 0.85) ** 2 + 1.3 * (yy - 0.48) ** 2))[..., None] * np.array([1.04, 1.0, 0.88]), 0, 1)
    wind = -0.35 + 0.8 * fbm(90, 2, 2) * 0.4
    fine = gaussian_filter(mask, 6) > 0.1
    done, thick = painted(base, 5, (44, 24, 13, 7, 3), wind, 0.075, fine)
    # The narrowest brush went back over what matters
    keep = np.clip(gaussian_filter(np.abs(base - gaussian_filter(base, (3, 3, 0))).sum(-1), 0.8) * 9, 0, 1) * 0.5
    save("oil", over(done, base, keep))
    weave = 0.5 + 0.5 * np.sin(xx * H * np.pi / 1.9) * np.sin(yy * H * np.pi / 1.9)
    high = gaussian_filter(thick, 0.7) + weave * 0.07
    gy, gx = np.gradient(high)
    up = np.stack([-gx * 3.2, gy * 3.2, np.ones_like(gx)], -1)
    up /= np.linalg.norm(up, axis=-1, keepdims=True)
    Image.fromarray(((up * 0.5 + 0.5) * 255).astype(np.uint8)).save(OUT / "oil_normal.jpg", quality=88)


def shape_mask(blur=9):
    """The one portentous something in the picture's midst, before anyone knows what it is."""
    inside, _, _ = tube(BODY)
    return gaussian_filter(step(-0.05, 0.1, inside), blur)


def gale():
    base = clouds(11, "#04060c", "#141d30", "#5f7698", (1.18, 0.14), 0.26)
    moon = np.exp(-(((xx - 1.2) ** 2 + (yy - 0.13) ** 2) / 0.0011))
    base = over(base, rgb("#cdd6dc"), np.clip(moon * 1.4, 0, 1) * step(-0.6, 0.7, fbm(12, 5, 4)))
    base = over(base, rgb("#070b16"), shape_mask(10) * 0.96) # A sea about to fall
    curl = lines([(spline([(0.31, 0.46), (0.40, 0.35), (0.62, 0.235), (0.85, 0.215), (1.10, 0.31), (1.35, 0.27)], 60)[:, :2], 0.012)], 4)
    base = over(base, rgb("#8fa3b8"), curl * step(-0.7, 0.8, fbm(13, 14, 4)) * 0.75)
    base = sea(base, 41, "#050912", "#1d3150", "#8b9fb8", 0.60, 6, 0.075, 0.8)
    base = over(base, rgb("#7d98b8"), masts(3) * 0.55 * step(-1.0, 0.6, fbm(14, 12, 3, (0.5, 3))))
    done, _ = painted(base, 6, (44, 22, 11, 6), -0.2)
    save("gale", done, 1024)


def elements():
    turn = np.arctan2(yy - 0.47, xx - 0.8)
    far = np.hypot(xx - 0.8, (yy - 0.47) * 1.2)
    swirl = turn + far * 3.4 + 0.5 * fbm(15, 3, 4)
    n = fbm(16, 5, 6)
    fire = step(0.2, 1.0, np.cos(swirl - np.pi)) * step(1.1, 0.35, xx + 0.1 * n)
    water = step(0.1, 1.0, np.cos(swirl)) * step(0.6, 1.1, xx + 0.1 * n)
    earth = step(0.55, 0.95, yy + 0.09 * n)
    air = step(0.45, 0.05, yy + 0.09 * n)
    base = np.zeros((H, W, 3)) + rgb("#1b1614")
    base = over(base, rgb("#8f8a78"), air * step(-0.6, 1, fbm(17, 6, 5, (0.6, 2))) * 0.8)
    base = over(base, rgb("#3f2a17"), earth * step(-1, 0.6, n))
    base = over(base, rgb("#7e2c10"), np.clip(fire * 1.1, 0, 1))
    base = over(base, rgb("#e0862c"), step(0.35, 1.3, fire + 0.5 * fbm(18, 9, 5, (2, 0.8)) - 0.25))
    base = over(base, rgb("#16413f"), np.clip(water, 0, 1))
    base = over(base, rgb("#8fb3a2"), step(0.5, 1.4, water + 0.5 * fbm(19, 10, 5, (0.8, 2)) - 0.2) * 0.8)
    base = over(base, rgb("#0b0908"), shape_mask(16) * 0.85)
    base = over(base, rgb("#8c9aa2"), masts(3.5) * 0.5)
    done, _ = painted(base, 7, (44, 24, 12, 6), swirl + np.pi / 2)
    save("elements", done, 1024)


def heath():
    base = clouds(23, "#1a1512", "#4a3b2c", "#a0522c", (0.75, 0.60), 0.75)
    ground = 0.67 + 0.03 * np.sin(xx[0] * 4 + 1) + 0.015 * np.sin(xx[0] * 11)
    n = fbm(24, 10, 5, (0.6, 2.4))
    moor = over(np.zeros((H, W, 3)) + rgb("#1c140d"), rgb("#57432a"), step(-0.8, 1.4, n) * step(0.5, 0.0, yy - ground[None]))
    base = over(base, moor, step(0, 0.006, yy - ground[None]))
    base = over(base, rgb("#0f0c0b"), shape_mask(15) * 0.88) # A cloud with a grudge
    r, wood = np.random.default_rng(3), []

    def branch(x, y, a, long, wide, left):
        x2, y2 = x + np.cos(a) * long, y - np.sin(a) * long
        wood.append(([(x, y), (x2, y2)], wide))
        if left:
            for _ in range(2 if left > 1 else 3):
                branch(x2, y2, a + r.uniform(-0.75, 0.75), long * r.uniform(0.5, 0.8), wide * 0.6, left - 1)
    for x, top in MASTS:
        branch(x + 0.012, 0.80, np.pi / 2 + 0.03, 0.17, 0.010, 0)
        branch(x + 0.007, 0.64, np.pi / 2 + r.uniform(-0.1, 0.1), 0.055, 0.007, 4)
    base = over(base, rgb("#0b0806"), lines(wood, 0.6))
    base = over(base, rgb("#8593a0"), masts(2) * 0.25)
    done, _ = painted(base, 8, (40, 22, 10, 5, 3), 0.1)
    save("heath", done, 1024)


def winter():
    base = clouds(31, "#3d4a55", "#8c9aa3", "#d9dcd6", (0.4, 0.12), 0.8)
    ground = 0.63 + 0.05 * np.sin(xx[0] * 2.4 + 2) + 0.012 * np.sin(xx[0] * 13)
    n = fbm(32, 6, 5, (0.6, 2.2))
    snow = over(np.zeros((H, W, 3)) + rgb("#7f8e9c"), rgb("#e4e5de"), step(-1.0, 0.9, n + 0.6))
    base = over(base, rgb("#28313a"), shape_mask(7) * 0.93) # A crag
    caps = np.clip(shape_mask(6) * step(0.10, 0.0, yy - 0.265 - 0.10 * np.abs(xx - 0.8) + 0.02 * n), 0, 1)
    base = over(base, rgb("#d5dadb"), caps * 0.8)
    base = over(base, snow, step(0, 0.012, yy - ground[None]))
    pines = np.zeros((H, W))
    for x, top in MASTS:
        for k in range(9):
            y = top + 0.03 + k * 0.034
            w = 0.010 + k * 0.0055
            pines = np.maximum(pines, polygon([(x - w, y + 0.03), (x, y - 0.02), (x + w, y + 0.034), (x, y + 0.022)], 0.8))
    base = over(base, rgb("#1b2a2c"), pines)
    base = over(base, rgb("#7f98ab"), masts(1.5) * 0.45)
    r = np.random.default_rng(4)
    base = over(base, rgb("#f2f2ea"), lines([([(x, y), (x + 0.004, y + 0.004)], 0.004) for x, y in r.uniform((0, 0), (1.6, 1), (500, 2))], 0.7) * 0.8)
    done, _ = painted(base, 9, (40, 22, 10, 5), 0.05)
    save("winter", done, 1024)


def stream():
    r = np.random.default_rng(12)
    lean = np.stack([xx + 0.25 * (1 - yy), yy], -1)
    seeds = r.uniform((-0.1, 0.35), (2.0, 1.1), (150, 2))
    look = lean + 0.02 * np.stack([fbm(43, 9, 4), fbm(44, 9, 4)], -1)
    far, i = cKDTree(seeds * [1, 1.7]).query((look * [1, 1.7]).reshape(-1, 2), k=2)
    edge = (far[:, 1] - far[:, 0]).reshape(H, W)
    which = r.uniform(0.7, 1.05, 150)[i[:, 0].reshape(H, W)]
    lane = shape_mask(20)
    gap = 0.014 + 0.11 * lane + 0.03 * fbm(45, 3, 3)
    floe = step(gap, gap + 0.008, edge)
    ice = over(np.zeros((H, W, 3)) + rgb("#7b9196"), rgb("#dcded0"), step(-0.8, 1.0, fbm(46, 7, 5) + 0.4)) * which[..., None]
    water = over(np.zeros((H, W, 3)) + rgb("#0a1416"), rgb("#2c4a4c"), step(0, 1.6, fbm(47, 9, 5, (0.5, 2.5))))
    base = over(water, ice, floe)
    base = over(base, rgb("#41565a"), floe * step(gap + 0.018, gap + 0.008, edge) * 0.8)
    sky = clouds(48, "#3a3b36", "#8d8568", "#d8c690", (0.5, 0.25), 0.5)
    base = over(base, sky, step(0.36, 0.30, yy + 0.03 * fbm(49, 4, 4)) * (1 - 0.6 * lane))
    base = over(base, rgb("#0a1012"), lane * 0.62)
    base = over(base, rgb("#88a0ac"), masts(2.5) * 0.5)
    done, _ = painted(base, 10, (40, 22, 10, 5), -0.15)
    save("stream", done, 1024)


def soot():
    """Red: where the smoke lies thick. Green: cracks in the varnish. Blue: drips and flyspecks."""
    n = warped(fbm(51, 3, 6), 0.1 * fbm(52, 3, 3), 0.1 * fbm(53, 3, 3))
    r = np.random.default_rng(6)
    spots = r.uniform((0, 0), (1.6, 1), (900, 2))
    far, _ = cKDTree(spots).query((np.stack([xx, yy], -1) + 0.008 * np.stack([fbm(54, 14, 3), fbm(55, 14, 3)], -1)).reshape(-1, 2), k=2)
    cracks = np.exp(-((far[:, 1] - far[:, 0]).reshape(H, W) / 0.0016) ** 2) * step(-0.6, 0.6, fbm(56, 4, 3))
    drips = step(0.9, 1.7, fbm(57, 9, 3, (3, 0.25))) * 0.6
    flies = lines([([(x, y), (x + 0.002, y)], 0.0035) for x, y in r.uniform((0, 0), (1.6, 1), (240, 2))], 0.5)
    out = np.stack([np.clip(0.5 + 0.32 * n, 0, 1), np.clip(cracks, 0, 1), np.clip(drips + flies, 0, 1)], -1)
    save("soot", out, 1024)


def save(name, picture, wide=W):
    image = Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8))
    if wide != image.width:
        image = image.resize((wide, wide * image.height // image.width), Image.LANCZOS)
    image.save(OUT / f"{name}.jpg", quality=88)
    print("painted", name)


# --- The other pictures of the house

def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def quilt():
    """The counterpane, "full of odd little parti-coloured squares and triangles". It repeats."""
    n, cell = 14, 72
    size = n * cell
    r = np.random.default_rng(1851)
    cloths = ["#2f3f5a", "#46566b", "#6d2f28", "#8a5145", "#5a4a34", "#8a7650", "#b7a682", "#c9bfa4", "#3f4d42", "#6b6f5a", "#2c2622", "#7d6a72", "#94672f", "#59606a"]
    v, u = np.mgrid[0:size, 0:size]
    thread = 1 + 0.05 * np.sin(u * np.pi / 1.5) * np.sin(v * np.pi / 1.5)

    def cloth():
        c, k = rgb(cloths[r.integers(len(cloths))]) * r.uniform(0.85, 1.1), r.integers(7)
        ink = rgb(cloths[r.integers(len(cloths))])
        w = r.integers(5, 10)
        if k == 0:
            m = (u // w) % 2 == 0
        elif k == 1:
            m = ((u // w) % 2 == 0) ^ ((v // w) % 2 == 0)
        elif k == 2:
            m = ((u % (w * 2) - w) ** 2 + (v % (w * 2) - w) ** 2) < w
        elif k == 3:
            m = ((u + v) % (w * 2)) < 2
        elif k == 4:
            m = (((u + (v // (w * 2)) * w) % (w * 2) - w) ** 2 * 0.4 + (v % (w * 2) - w) ** 2 * 1.4) < w * 0.8
        else:
            m = np.zeros((size, size), bool)
        return np.where(m[..., None], c * 0.45 + ink * 0.55, c)
    prints = [cloth() for _ in range(40)]
    out, seam = np.zeros((size, size, 3)), np.zeros((size, size))
    fu, fv = (u % cell) / cell, (v % cell) / cell
    border = np.minimum(np.minimum(fu, 1 - fu), np.minimum(fv, 1 - fv)) * cell
    for i in range(n):
        for j in range(n):
            here = (u // cell == i) & (v // cell == j)
            a, b, kind = prints[r.integers(40)], prints[r.integers(40)], r.integers(5)
            cuts = {0: fu + fv - 1, 1: fu - fv}.get(kind)
            if kind == 2: # Four small ones
                cuts = (fu - 0.5) * (fv - 0.5) * 2
            pick = here if cuts is None else here & (cuts > 0)
            out[here] = b[here]
            out[pick] = a[pick]
            if cuts is not None:
                edge = np.abs(cuts) * cell * (0.7 if kind < 2 else 1.0)
                if kind == 2:
                    edge = np.minimum(np.abs(fu - 0.5), np.abs(fv - 0.5)) * cell
                seam[here] = np.maximum(seam[here], np.exp(-(edge[here] / 1.6) ** 2))
    seam = np.maximum(seam, np.exp(-(border / 1.8) ** 2))
    puff = np.sqrt(np.clip(border / 14, 0, 1)) * (1 - 0.6 * seam)
    stitch = (np.exp(-((border - 6) / 0.8) ** 2)) * (((u + v) // 4) % 2)
    old = gaussian_filter(r.normal(size=(size, size)), 26, mode="wrap") * 26
    out = out * thread[..., None] * (0.62 + 0.38 * puff)[..., None]
    out = over(out, rgb("#cfc3a4"), stitch * 0.45)
    out = over(out, np.array([out.mean(-1)] * 3).transpose(1, 2, 0) * [1.1, 1.0, 0.85], np.full((size, size), 0.28)) * (0.86 + 0.10 * old[..., None])
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS).save(OUT / "quilt.jpg", quality=88)
    high = puff + 0.04 * thread
    gy, gx = np.gradient(high)
    up = np.stack([-gx * 3.5, gy * 3.5, np.ones_like(gx)], -1)
    up /= np.linalg.norm(up, axis=-1, keepdims=True)
    Image.fromarray(((up * 0.5 + 0.5) * 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS).save(OUT / "quilt_normal.jpg", quality=88)
    print("sewn quilt")


class Needle:
    """Scratches lines with a sail needle, and never quite straight."""
    def __init__(self, wide, high, seed=0, k=3):
        self.k, self.r = k, np.random.default_rng(seed)
        self.image = Image.new("L", (wide * k, high * k))
        self.draw = ImageDraw.Draw(self.image)
        self.size = (wide, high)

    def line(self, points, wide=1.3, shaky=0.7, smooth=True):
        p = spline(points, max(len(points) * 8, 16)) if smooth and len(points) > 2 else np.array(points, float)
        if len(p) == 2 and shaky:
            p = np.linspace(p[0], p[1], 7)
        p = p + self.r.normal(size=p.shape) * shaky * 0.35
        self.draw.line([tuple(q * self.k) for q in p], fill=255, width=max(1, int(wide * self.k)), joint="curve")

    def hatch(self, points, gap=4, angle=0.7, wide=0.8, dense=1.0):
        mask = Image.new("L", self.image.size)
        ImageDraw.Draw(mask).polygon([(x * self.k, y * self.k) for x, y in points], fill=255)
        marks = Image.new("L", self.image.size)
        draw, reach = ImageDraw.Draw(marks), max(self.size) * 1.5
        a = np.array([np.cos(angle), np.sin(angle)])
        b = np.array([-a[1], a[0]])
        middle = np.array(self.size) / 2
        for t in np.arange(-reach, reach, gap):
            if self.r.random() < dense:
                p = middle + b * (t + self.r.normal() * gap * 0.12)
                draw.line([tuple((p - a * reach) * self.k), tuple((p + a * reach) * self.k)], fill=230, width=max(1, int(wide * self.k)))
        self.image.paste(255, mask=Image.fromarray(np.minimum(np.asarray(mask), np.asarray(marks))))
        self.draw = ImageDraw.Draw(self.image)

    def text(self, words, x, y, size, name="serif", anchor="mm"):
        self.draw.text((x * self.k, y * self.k), words, font=font(name, size * self.k), fill=255, anchor=anchor)

    def done(self):
        return np.asarray(self.image.resize(self.size, Image.LANCZOS)) / 255.0


def a_ship(n, x, y, s, sails=True):
    at = lambda *q: [(x + a * s, y + b * s) for a, b in q]
    hull = at((-1.0, -0.08), (-0.9, 0.12), (-0.7, 0.22), (0.72, 0.22), (0.9, 0.02), (0.95, -0.14), (0.7, -0.03), (-0.6, 0.0))
    n.line(hull + hull[:1], smooth=False)
    n.hatch(hull, 3, 0.05, 1.0)
    n.line(at((-0.98, -0.07), (-1.4, -0.24)))
    for m, tall in ((-0.55, 1.25), (0.02, 1.4), (0.56, 1.1)):
        n.line(at((m, 0), (m, -tall)), 1.5)
        for k, (low, high, half) in enumerate(((0.12, 0.5, 0.30), (0.54, 0.85, 0.24), (0.88, 1.08, 0.17))):
            if high > tall:
                continue
            if sails:
                n.line(at((m - half, -low), (m - half * 0.82, -high), (m + half * 0.82, -high), (m + half, -low)), smooth=False)
                n.line(at((m - half, -low), (m, -low - 0.07), (m + half, -low)))
                n.hatch(at((m + half * 0.1, -low - 0.05), (m + half * 0.1, -high), (m + half * 0.8, -high), (m + half * 0.95, -low)), 5, 1.4, 0.7)
            else:
                n.line(at((m - half, -high), (m + half, -high)))
        n.line(at((m - 0.16, 0), (m, -tall * 0.75), (m + 0.16, 0)), 0.7, smooth=False)
        n.line(at((m, -tall), (m + 0.16, -tall + 0.03), (m + 0.2, -tall - 0.02)), 1.2)


def a_whale(n, x, y, s, flip=1, breach=0.0):
    c, d = np.cos(breach), np.sin(breach)
    at = lambda *q: [(x + (a * c - b * d) * s * flip, y + (a * d + b * c) * s) for a, b in q]
    back = at((-1.0, 0.12), (-1.03, -0.12), (-0.92, -0.27), (-0.5, -0.30), (0.0, -0.27), (0.32, -0.20), (0.42, -0.23), (0.55, -0.13), (0.82, -0.03), (0.95, -0.06))
    belly = at((0.95, 0.0), (0.7, 0.08), (0.3, 0.2), (-0.2, 0.25), (-0.5, 0.16), (-1.0, 0.12))
    n.line(back, 1.7)
    n.line(belly, 1.5)
    n.line(at((-0.45, 0.16), (-0.7, 0.24), (-0.98, 0.25), (-0.99, 0.21), (-0.7, 0.17)), 1.3)
    n.line(at((0.93, -0.05), (1.08, -0.2), (1.22, -0.24), (1.12, -0.07), (1.2, 0.09), (1.05, 0.06), (0.93, 0.0)), 1.5)
    n.hatch(back + belly, 3.2, breach * flip + 0.03, 0.9)
    n.hatch(at((-0.95, -0.25), (0.6, -0.12), (0.5, 0.0), (-0.95, -0.08)), 3.2, 1.0, 0.8)
    n.line(at((-0.36, 0.08), (-0.22, 0.24), (-0.08, 0.2), (-0.2, 0.08)), 1.2)


def waves(n, y, left, right, rows=4, gap=11):
    for k in range(rows):
        for x in np.arange(left + (k % 2) * 13, right - 10, 30):
            n.line([(x, y + k * gap), (x + 9, y + k * gap - 4), (x + 17, y + k * gap), (x + 24, y + k * gap + 1)], 1.0)


def scrimshaw():
    """Eight engraved teeth and bones, 384 dots square each, four to a row."""
    S = 384
    sheet = Image.new("RGB", (S * 4, S * 2))

    def ship(n):
        a_ship(n, 190, 235, 98)
        waves(n, 268, 20, 364, 4)
        n.text("GRAMPUS", 192, 335, 26, "serif_bold")

    def lady(n):
        n.line([(192, 92), (172, 100), (168, 122), (176, 142), (192, 148), (206, 140), (212, 120), (208, 100), (192, 92)], 1.6)
        n.hatch([(168, 120), (160, 96), (190, 78), (220, 96), (216, 125), (207, 100), (190, 96), (174, 104)], 2.4, 1.2, 1.1)
        n.line([(182, 118), (187, 117)], 1.8); n.line([(197, 117), (202, 118)], 1.8); n.line([(188, 134), (195, 136), (200, 133)], 1.1)
        n.line([(180, 148), (160, 164), (146, 214), (160, 224)], 1.5); n.line([(204, 148), (226, 164), (238, 206), (214, 226)], 1.5)
        n.line([(166, 178), (176, 220), (128, 318), (256, 318), (212, 220), (216, 178)], 1.6, smooth=False)
        for i in range(9):
            n.line([(178 + i * 4, 222), (134 + i * 14.5, 316)], 0.9)
        n.hatch([(168, 180), (176, 220), (212, 220), (216, 180)], 4, 0.5, 0.8)
        n.line([(160, 224), (140, 200), (124, 206), (122, 226), (160, 224)], 1.2)
        n.text("Sal", 192, 342, 34, "script")

    def boat(n):
        a_whale(n, 215, 130, 118, 1, -0.45)
        hull = [(40, 262), (60, 284), (150, 288), (196, 258), (150, 270), (70, 270)]
        n.line(hull + hull[:1], 1.5); n.hatch(hull, 3, 0.1, 1.0)
        for i in range(5):
            x = 66 + i * 21
            n.line([(x, 270), (x - 2, 250), (x + 5, 240)], 2.4)
            n.line([(x + 4, 256), (x + 24, 300)], 1.0)
        n.line([(176, 262), (174, 226), (180, 212)], 3); n.line([(174, 232), (206, 206), (238, 176)], 1.3)
        waves(n, 304, 16, 368, 4)

    def island(n):
        n.line([(30, 250), (90, 214), (150, 160), (196, 146), (240, 190), (300, 222), (356, 250)], 1.6)
        n.hatch([(196, 146), (240, 190), (300, 222), (356, 250), (200, 250)], 4, 1.1, 0.9)
        for x, y, h in ((96, 250, 74), (128, 256, 92), (268, 252, 66)):
            n.line([(x, y), (x + 5, y - h * 0.5), (x - 3, y - h)], 2.2)
            for a in np.linspace(0.2, 2.94, 7):
                n.line([(x - 3, y - h), (x - 3 + np.cos(a) * 20, y - h - np.sin(a) * 14), (x - 3 + np.cos(a) * 32, y - h - np.sin(a) * 8 + 9)], 1.1)
        waves(n, 262, 16, 368, 4)
        n.line([(210, 300), (228, 312), (286, 312), (304, 296)], 1.8); n.line([(262, 310), (262, 280)], 1.4)
        n.text("not down in any map", 192, 350, 25, "script")

    def star(n):
        for i in range(16):
            a, k = i * np.pi / 8, 128 if i % 4 == 0 else 92 if i % 2 == 0 else 62
            tip = (192 + np.sin(a) * k, 180 - np.cos(a) * k)
            left, right = [(192 + np.sin(a + e) * k * 0.24, 180 - np.cos(a + e) * k * 0.24) for e in (-0.39, 0.39)]
            n.line([left, tip, right], 1.2, smooth=False); n.hatch([(192, 180), left, tip], 2.6, a, 1.0)
        for k in (134, 142):
            n.line([(192 + np.sin(a) * k, 180 - np.cos(a) * k) for a in np.linspace(0, 2 * np.pi, 40)], 1.3)
        n.text("N", 192, 26, 28, "serif_bold"); n.text("3 yrs. out", 192, 350, 30, "script")

    def home(n):
        house = [(96, 236), (96, 160), (192, 104), (288, 160), (288, 236)]
        n.line(house + house[:1], 1.7, smooth=False); n.line([(82, 166), (192, 100), (302, 166)], 2.4, smooth=False)
        n.hatch([(96, 160), (192, 104), (288, 160)], 4, 0, 0.8)
        for x in (122, 162, 222, 262):
            n.line([(x - 10, 178), (x + 10, 178), (x + 10, 204), (x - 10, 204), (x - 10, 178)], 1.1, smooth=False); n.line([(x, 178), (x, 204)], 0.9)
        n.line([(182, 236), (182, 192), (202, 192), (202, 236)], 1.4, smooth=False); n.hatch([(182, 236), (182, 192), (202, 192), (202, 236)], 2.6, 1.5, 1)
        n.line([(240, 128), (240, 98), (256, 98), (256, 140)], 1.4, smooth=False); n.line([(248, 94), (262, 76), (250, 62), (268, 40), (262, 24)], 1.2)
        n.line([(20, 238), (364, 238)], 1.4); n.hatch([(20, 238), (364, 238), (364, 262), (20, 262)], 5, 0.2, 0.8)
        n.text("I shall know it", 192, 296, 30, "script"); n.text("by the smoke", 192, 332, 30, "script")

    def fan(n):
        for k in range(5):
            y = 40 + k * 74
            for i in range(3):
                x = 80 + i * 112
                for a in np.linspace(0, np.pi * 2, 7)[:-1]:
                    n.line([(x, y), (x + np.cos(a - 0.35) * 18, y + np.sin(a - 0.35) * 18), (x + np.cos(a) * 32, y + np.sin(a) * 32), (x + np.cos(a + 0.35) * 18, y + np.sin(a + 0.35) * 18), (x, y)], 1.1)
                n.line([(x + np.cos(a) * 36, y + np.sin(a) * 36) for a in np.linspace(0, np.pi * 2, 24)], 1.4)
        for x in (20, 364):
            for y in range(0, 384, 12):
                n.line([(x - 9, y), (x + 9, y + 6), (x - 9, y + 12)], 1.1, smooth=False)

    def white(n): # Nobody engraved this one. The ivory was left alone, and the sea put in around it.
        shape = [(60, 172), (58, 140), (84, 122), (150, 118), (230, 122), (290, 146), (330, 140), (352, 112), (372, 106), (362, 140), (374, 172), (342, 162), (290, 176), (220, 194), (140, 192), (84, 190)]
        n.hatch([(0, 60), (384, 60), (384, 300), (0, 300)], 3.4, 0.04, 1.0)
        n.hatch([(0, 180), (384, 180), (384, 300), (0, 300)], 3.4, 0.9, 0.9)
        p = [(x * n.k, y * n.k) for x, y in spline(shape + shape[:1], 200)]
        n.draw.polygon(p, fill=0)
        n.text("ask me no more", 192, 342, 30, "script")

    for i, make in enumerate((ship, lady, boat, island, star, home, fan, white)):
        n = Needle(S, S, i + 5)
        make(n)
        ink = n.done()
        r = np.random.default_rng(i)
        grain = zoom(r.normal(size=(S // 48 + 1, S // 3)), (S / (S // 48 + 1), 3), order=1)[:S, :S] * 0.5 + gaussian_filter(r.normal(size=(S, S)), 22) * 22
        ivory = rgb("#d9cba6") * (1 + 0.035 * grain)[..., None] * [1, 0.99, 0.95]
        art = over(ivory, rgb("#b39763"), np.clip(gaussian_filter(ink, 2.5) * 0.9, 0, 1) * 0.55)
        art = over(art, rgb("#1c1511"), np.clip(ink * 1.15, 0, 1) * 0.92)
        sheet.paste(Image.fromarray((np.clip(art, 0, 1) * 255).astype(np.uint8)), ((i % 4) * S, (i // 4) * S))
    sheet.save(OUT / "scrimshaw.jpg", quality=90)
    print("engraved scrimshaw")


def carving():
    """The back of the settle, "carved all over like a bench on the Battery"."""
    w, h = 1280, 640
    n, r = Needle(w, h, 4, 2), np.random.default_rng(8)
    a_ship(n, 640, 300, 170)
    for k in range(3):
        n.line([(420, 356 + k * 18), (500, 346 + k * 18), (590, 358 + k * 18), (690, 346 + k * 18), (790, 358 + k * 18), (870, 350 + k * 18)], 3)
    a_whale(n, 240, 470, 150); a_whale(n, 1070, 130, 110, -1)
    words = [("E. SWAIN", 190, 90, 46, "serif_bold"), ("1819", 380, 150, 40, "serif_bold"), ("T.H.", 90, 200, 54, "serif_bold"), ("Mary", 330, 260, 56, "script"), ("not coming back", 1010, 520, 34, "serif"), ("NOR I", 1190, 562, 38, "serif_bold"),
             ("B. 41", 930, 60, 50, "serif_bold"), ("O.K.", 60, 330, 36, "serif_bold"), ("J. TOBY", 1130, 300, 44, "serif_bold"), ("Tranque", 960, 420, 40, "serif"), ("home soon", 480, 590, 40, "script"), ("Cape Horn x3", 760, 580, 36, "serif"),
             ("P. COFFIN DO NOT CARVE", 640, 32, 28, "serif_bold"), ("W.R. his seat", 110, 600, 30, "serif"), ("1807", 1210, 410, 40, "serif_bold"), ("IVY", 855, 250, 26, "serif_bold")]
    for text, x, y, size, name in words:
        n.text(text, x, y, size, name)
    for x, y, s in ((440, 80, 34), (1180, 220, 26), (300, 360, 24)): # Hearts
        n.line([(x, y + s), (x - s, y), (x - s * 0.55, y - s * 0.6), (x, y - s * 0.15), (x + s * 0.55, y - s * 0.6), (x + s, y), (x, y + s)], 4)
    n.line([(404, 66), (478, 94)], 3)
    for x, y, s in ((820, 120, 44), (70, 460, 36), (1200, 480, 30)): # Anchors
        n.line([(x, y - s), (x, y + s)], 4, smooth=False); n.line([(x - s * 0.5, y - s * 0.6), (x + s * 0.5, y - s * 0.6)], 3.4, smooth=False)
        n.line([(x - s * 0.8, y + s * 0.3), (x - s * 0.5, y + s * 0.85), (x, y + s), (x + s * 0.5, y + s * 0.85), (x + s * 0.8, y + s * 0.3)], 4)
    for _ in range(90): # And the work of idle knives
        x, y, a = r.uniform(0, w), r.uniform(0, h), r.uniform(-0.6, 0.6)
        n.line([(x, y), (x + np.cos(a) * 30, y + np.sin(a) * 30)], r.uniform(0.6, 1.8))
    cut = n.done()
    wood = np.asarray(Image.open(ROOT / "art/textures/moby_timber/color.jpg").convert("RGB").resize((1280, 1280)))[:h].astype(float) / 255
    wood = wood * [0.82, 0.70, 0.56]
    touched = gaussian_filter(r.normal(size=(h, w)), 40) * 40
    out = wood * (1 + 0.14 * touched)[..., None]
    out = over(out, rgb("#120b07"), np.clip(gaussian_filter(cut, 1.0) * 0.95, 0, 1))
    out = over(out, wood * 1.55, np.clip(np.roll(cut, (2, 2), (0, 1)) - cut, 0, 1) * 0.8)
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(OUT / "carving.jpg", quality=88)
    gy, gx = np.gradient(-gaussian_filter(cut, 1.1))
    up = np.stack([-gx * 4, gy * 4, np.ones_like(gx)], -1)
    up /= np.linalg.norm(up, axis=-1, keepdims=True)
    Image.fromarray(((up * 0.5 + 0.5) * 255).astype(np.uint8)).save(OUT / "carving_normal.jpg", quality=88)
    print("carved carving")


def fireboard():
    """"A papered fireboard representing a man striking a whale"."""
    w, h = 900, 760
    k = 2
    image = Image.new("RGB", (w * k, h * k), "#a99a72")
    d = ImageDraw.Draw(image)
    P = lambda points: [(x * k, y * k) for x, y in points]
    for x in range(0, w + 60, 60): # Wallpaper: small sprigs
        for y in range(0, h + 60, 60):
            q = x + (30 if (y // 60) % 2 else 0)
            d.ellipse([(q - 4) * k, (y - 4) * k, (q + 4) * k, (y + 4) * k], fill="#7c4a38")
            for a in (0.6, 2.2, 3.9, 5.4):
                d.line(P([(q, y), (q + np.cos(a) * 14, y + np.sin(a) * 14)]), fill="#6c7252", width=3 * k)
    d.ellipse([70 * k, 60 * k, 830 * k, 690 * k], fill="#4a3322")
    d.ellipse([84 * k, 73 * k, 816 * k, 677 * k], fill="#9fb0a6")
    lay = Image.new("RGB", image.size, "#9fb0a6")
    e = ImageDraw.Draw(lay)
    e.rectangle([0, 0, w * k, 260 * k], fill="#b9bda2")
    e.polygon(P([(80, 262), (190, 210), (300, 262)]), fill="#7f8b78") # A far island
    e.rectangle([0, 262 * k, w * k, h * k], fill="#3f6266")
    whale_at = spline([(330, 520), (322, 420), (372, 352), (520, 330), (660, 352), (740, 402), (800, 372), (846, 300), (870, 316), (850, 380), (880, 440), (838, 440), (770, 452), (660, 500), (520, 540), (400, 544), (330, 520)], 200)
    e.polygon(P(whale_at), fill="#17191a")
    e.line(P([(336, 506), (420, 492), (500, 500)]), fill="#c9bfa0", width=5 * k)
    for i in range(11):
        e.polygon(P([(344 + i * 14, 503 - i * 0.6), (350 + i * 14, 503 - i * 0.6), (347 + i * 14, 515)]), fill="#e6dcc0")
    e.ellipse([478 * k, 452 * k, 492 * k, 464 * k], fill="#e6dcc0"); e.ellipse([483 * k, 455 * k, 489 * k, 461 * k], fill="#111111")
    for a in np.linspace(-0.6, 0.6, 7):
        e.line(P([tuple(q) for q in spline([(372, 350), (372 + a * 40, 262), (372 + a * 150, 236 + abs(a) * 90)], 12)]), fill="#e4e6da", width=6 * k)
    for y in range(300, 760, 34): # Combed waves, as a sign painter does them
        for x in range(-20 + (y // 34 % 2) * 35, w, 70):
            if not (330 < x + 30 < 860 and 330 < y < 540):
                e.arc([x * k, y * k, (x + 62) * k, (y + 26) * k], 190, 350, fill="#c9d3c4", width=4 * k)
    e.polygon(P([(118, 520), (150, 566), (352, 572), (408, 512), (350, 536), (170, 536)]), fill="#c2a05c")
    e.line(P([(118, 520), (170, 536), (350, 536), (408, 512)]), fill="#2a1c12", width=5 * k)
    for x in (178, 222, 266): # Oarsmen, who are all one man
        e.ellipse([(x - 13) * k, 470 * k, (x + 13) * k, 498 * k], fill="#8a5c40"); e.polygon(P([(x - 20, 538), (x - 15, 498), (x + 15, 498), (x + 20, 538)]), fill="#7d2d25"); e.line(P([(x + 12, 514), (x + 60, 600)]), fill="#2a1c12", width=5 * k)
    e.polygon(P([(322, 536), (326, 452), (366, 452), (370, 534)]), fill="#26364a"); e.ellipse([331 * k, 414 * k, 363 * k, 450 * k], fill="#8a5c40"); e.polygon(P([(326, 424), (368, 424), (362, 392), (332, 392)]), fill="#17191a")
    e.line(P([(330, 470), (392, 412), (452, 384)]), fill="#26364a", width=14 * k); e.line(P([(300, 452), (560, 356)]), fill="#5f4a2e", width=6 * k); e.polygon(P([(560, 344), (596, 342), (570, 366)]), fill="#c8c8bc")
    hole = Image.new("L", image.size)
    ImageDraw.Draw(hole).ellipse([84 * k, 73 * k, 816 * k, 677 * k], fill=255)
    image.paste(lay, mask=hole)
    out = np.asarray(image.resize((w, h), Image.LANCZOS)) / 255.0
    r = np.random.default_rng(2)
    stain = gaussian_filter(r.normal(size=(h, w)), 34) * 34
    grime = gaussian_filter(r.normal(size=(h, w)), 2) * 2
    v = np.mgrid[0:h, 0:w][0] / h
    out = out * (0.88 + 0.09 * stain + 0.06 * grime)[..., None] * [1, 0.94, 0.80]
    out = over(out, rgb("#1a130d"), np.clip(step(0.72, 1.05, v + 0.1 * stain) * 0.8, 0, 1)) # Smoke from below
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).resize((768, 648), Image.LANCZOS).save(OUT / "fireboard.jpg", quality=88)
    print("papered fireboard")


def sign():
    """"A white painting upon it, faintly representing a tall straight jet of misty spray"."""
    w, h = 640, 800
    v, u = np.mgrid[0:h, 0:w]
    wood = np.asarray(Image.open(ROOT / "art/textures/moby_timber/color.jpg").convert("RGB").resize((800, 800)).rotate(90))[:, :w].astype(float) / 255
    out = wood * [0.42, 0.40, 0.38]
    r = np.random.default_rng(3)
    mist = gaussian_filter(r.normal(size=(h, w)), 9) * 9 + gaussian_filter(r.normal(size=(h, w)), 3) * 2
    t = np.clip((540 - v) / 460, 0, 1)
    half = 12 + 78 * t ** 3.2
    jet = np.exp(-((u - 320 + 6 * np.sin(v / 60)) / half) ** 2) * (v < 545) * (v > 50) * step(0, 0.10, (v - 50) / 460)
    fall = np.exp(-((np.abs(u - 320) - 88 - 30 * np.sin(np.clip((v - 80) / 200, 0, 1.6))) / 17) ** 2) * step(80, 140, v) * step(420, 160, v) * 0.6
    sea_ = np.exp(-((v - 548 - 6 * np.sin(u / 23)) / 5) ** 2) * 0.8 + np.exp(-((v - 566 - 5 * np.sin(u / 19 + 1)) / 3.5) ** 2) * 0.5
    paint = np.clip((jet * 1.0 + fall + sea_) * (0.72 + 0.32 * mist), 0, 1)
    n = Needle(w, h, 1, 2)
    n.text("The Spouter Inn:\u2014", 320, 640, 66, "serif_bold")
    n.text("Peter Coffin.", 320, 716, 62, "serif_bold")
    flake = step(-1.5, -0.5, mist + 0.35 * r.normal(size=(h, w)))
    paint = np.maximum(paint, n.done() * 0.92) * flake
    out = over(out, rgb("#cfd0c4"), paint * 0.86)
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(OUT / "sign.jpg", quality=88)
    print("painted sign")


ALL = [oil, gale, elements, heath, winter, stream, soot, quilt, scrimshaw, carving, fireboard, sign]
def sand():
    """Sand strewn on boards and trodden about: grains with nothing between them."""
    r, n = np.random.default_rng(55), 512
    y, x = np.mgrid[0:n, 0:n] / n - 0.5
    lie = fbm(5, 60, shape=(n, n)); lie = (lie - lie.min()) / (lie.max() - lie.min())
    thick = np.clip(1.15 - 2.6 * np.hypot(x, y * 1.15), 0, 1) * np.clip(2.4 * lie - 0.55, 0, 1.2)
    grains = r.random((n, n)) < thick * 0.42
    alpha = np.clip(gaussian_filter(grains.astype(float), 0.6) * 0.8 + 0.08 * thick, 0, 0.75)
    tone = 0.75 + 0.25 * r.random((n, n))
    out = np.dstack([tone * 0.78, tone * 0.67, tone * 0.47, alpha])
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(OUT / "sand.png")
    print("painted sand")


ALL.append(sand)

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for make in ALL:
        if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
            make()
