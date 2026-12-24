#!/usr/bin/env python3
"""Makes game/props/pier/story_models.glb: Wendell's spare horse, the fortune teller, the jack
in the box and a bear nobody came for. All of it is our own arithmetic.

  tools/assets/pier_story_models.py

Each shape is a distance field, skinned and thinned. The horse comes in pieces, one for each
color of paint. Needs numpy, scikit-image and fast-simplification.
"""
import json
import struct
from pathlib import Path

import fast_simplification
import numpy as np
from skimage.measure import marching_cubes

OUT = Path(__file__).resolve().parents[2] / "game/props/pier/story_models.glb"
meshes = {}


def linear(color):
    c = np.array([int(color[i:i + 2], 16) for i in (1, 3, 5)]) / 255.0
    return np.where(c < 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def cut(a, b, k):
    """Takes b out of a, softly."""
    return -smin(-a, b, k)


def ball(p, at, size):
    size = np.broadcast_to(np.array(size, float), 3)
    q = (p - np.array(at)) / size
    n = np.linalg.norm(q, axis=-1)
    return n * (n - 1) / (np.linalg.norm(q / size, axis=-1) + 1e-9)


def bar(p, a, b, ra, rb, flat=(1, 1, 1)):
    a, b, s = np.array(a, float), np.array(b, float), 1 / np.array(flat, float)
    q, d = (p - a) * s, (b - a) * s
    h = np.clip(q @ d / (d @ d), 0, 1)
    return (np.linalg.norm(q - h[..., None] * d, axis=-1) - (ra + (rb - ra) * h)) * min(flat)


def chain(p, points, radii, k=0.02, flat=(1, 1, 1)):
    d = None
    for (a, b), (ra, rb) in zip(zip(points, points[1:]), zip(radii, radii[1:])):
        one = bar(p, a, b, ra, rb, flat)
        d = one if d is None else smin(d, one, k)
    return d


def bend(points, steps=5):
    """More points along a smooth line."""
    p, out = [np.array(q, float) for q in points], []
    for i in range(len(p) - 1):
        q = [p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]]
        for s in range(steps):
            t = s / steps
            out.append(0.5 * (2 * q[1] + (q[2] - q[0]) * t + (2 * q[0] - 5 * q[1] + 4 * q[2] - q[3]) * t ** 2 + (3 * q[1] - q[0] - 3 * q[2] + q[3]) * t ** 3))
    return out + [p[-1]]


def lock(p, points, radii, flat=(1, 1, 1)):
    path = bend(points)
    return chain(p, path, np.interp(np.linspace(0, 1, len(path)), np.linspace(0, 1, len(radii)), radii), 0.008, flat)


def skin(name, field, low, high, step, most, paint):
    axes = [np.arange(a, b + step, step) for a, b in zip(low, high)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    values = np.concatenate([field(part) for part in np.array_split(grid.reshape(-1, 3), 24)])
    p, i, _, _ = marching_cubes(values.reshape(grid.shape[:3]).astype(np.float32), 0.0)
    p = p * step + np.array(low)
    if len(i) > most:
        p, i = fast_simplification.simplify(p.astype(np.float32), i.astype(np.int32), 1 - most / len(i))
        p = p.astype(float)
    e = step * 0.6
    n = np.stack([field(p + e * np.eye(3)[k]) - field(p - e * np.eye(3)[k]) for k in range(3)], -1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    face = np.cross(p[i[:, 1]] - p[i[:, 0]], p[i[:, 2]] - p[i[:, 0]])
    wrong = np.sum(face * n[i[:, 0]], axis=1) < 0
    i = i.astype(np.uint32)
    i[wrong] = i[wrong][:, ::-1]
    hollow = np.clip(1 - field(p + n * 0.012) / 0.012, 0, 1) # Dust and shade gather in the folds.
    c = paint(p, n) if callable(paint) else np.tile(linear(paint), (len(p), 1))
    meshes[name] = (p, n, np.clip(c * (1 - 0.6 * hollow[:, None]), 0, 1), i)
    print(f"{name:14}{len(i):7} triangles")


def speckle(p, scale, seed=0):
    r = np.random.default_rng(seed)
    out = 0
    for _ in range(6):
        way = r.normal(size=3)
        out = out + np.sin(p @ (way / np.linalg.norm(way)) * scale * r.uniform(0.7, 1.6) + r.uniform(0, 6))
    return out / 3.5


# --- The horse. It leaps toward +x and is 1.5 m long, with the pole through 0, 0.

def horse():
    def barrel(p):
        d = bar(p, (-0.26, 0.0, 0), (0.24, -0.005, 0), 0.165, 0.17, (1, 1, 0.84))
        d = smin(d, ball(p, (-0.33, 0.035, 0), (0.2, 0.19, 0.16)), 0.06)
        for z in (-0.06, 0.06):
            d = smin(d, ball(p, (-0.35, 0.03, z), (0.16, 0.17, 0.11)), 0.04)
            d = smin(d, ball(p, (0.29, 0.0, z), (0.13, 0.17, 0.1)), 0.05)
        return smin(d, ball(p, (0.33, 0.02, 0), (0.13, 0.15, 0.13)), 0.05)

    def leg(p, points, radii, z):
        return chain(p, [(x, y, z * w) for x, y, w in points], radii, 0.03)

    fore = ([(0.31, -0.03, 1.0), (0.47, -0.15, 1.0), (0.44, -0.30, 0.95), (0.33, -0.40, 0.95), (0.30, -0.44, 0.95)], [0.09, 0.055, 0.034, 0.033, 0.036])
    fore_far = ([(0.31, -0.03, 1.0), (0.52, -0.09, 1.0), (0.62, -0.22, 0.95), (0.58, -0.35, 0.95), (0.56, -0.39, 0.95)], fore[1])
    hind = ([(-0.36, 0.0, 1.0), (-0.32, -0.16, 1.05), (-0.50, -0.29, 0.9), (-0.60, -0.45, 0.9), (-0.655, -0.50, 0.9)], [0.125, 0.085, 0.043, 0.034, 0.037])
    hind_far = ([(-0.36, 0.0, 1.0), (-0.36, -0.17, 1.05), (-0.57, -0.24, 0.9), (-0.71, -0.36, 0.9), (-0.765, -0.40, 0.9)], hind[1])

    def head(p):
        d = bar(p, (0.62, 0.55, 0), (0.795, 0.385, 0), 0.078, 0.047, (1, 1, 0.82))
        d = smin(d, ball(p, (0.655, 0.485, 0), (0.075, 0.085, 0.05)), 0.03) # Cheek
        d = smin(d, ball(p, (0.81, 0.365, 0), (0.048, 0.05, 0.043)), 0.02) # Muzzle
        for z in (-1, 1):
            d = cut(d, ball(p, (0.838, 0.385, z * 0.027), (0.014, 0.017, 0.012)), 0.008) # Nostril
            d = smin(d, ball(p, (0.695, 0.52, z * 0.05), (0.024, 0.018, 0.016)), 0.012) # Brow
            d = cut(d, bar(p, (0.72, 0.43, z * 0.055), (0.775, 0.40, z * 0.05), 0.012, 0.006), 0.02)
            ear = bar(p, (0.585, 0.605, z * 0.035), (0.575, 0.705, z * 0.045), 0.026, 0.005, (1, 1, 0.7))
            d = smin(d, cut(ear, bar(p, (0.605, 0.625, z * 0.046), (0.59, 0.69, z * 0.052), 0.012, 0.003), 0.006), 0.012)
        return cut(d, bar(p, (0.80, 0.335, -0.06), (0.80, 0.335, 0.06), 0.006, 0.006) + 0, 0.006) # A line of a mouth

    def coat(p):
        d = barrel(p)
        neck = chain(p, bend([(0.27, 0.05, 0), (0.43, 0.22, 0), (0.52, 0.42, 0), (0.61, 0.56, 0)], 3), np.linspace(0.155, 0.078, 10), 0.03, (1, 1, 0.74))
        d = smin(smin(d, neck, 0.05), head(p), 0.03)
        for way, z in ((fore, 0.105), (fore_far, -0.105), (hind, 0.105), (hind_far, -0.105)):
            d = smin(d, leg(p, *way, z), 0.035)
        for (points, _), z in ((fore, 0.105), (fore_far, -0.105), (hind, 0.105), (hind_far, -0.105)): # Knees and hocks
            x, y, w = points[2]
            d = smin(d, ball(p, (x, y, z * w), 0.042), 0.02)
        return d

    everywhere = ((-0.95, -0.6, -0.26), (0.95, 0.8, 0.26))
    skin("horse_coat", coat, *everywhere, 0.0085, 11000, lambda p, n: np.ones((len(p), 3)) * (0.94 + 0.05 * speckle(p, 60))[:, None])

    def hooves(p):
        d = None
        for (points, _), z in ((fore, 0.105), (fore_far, -0.105), (hind, 0.105), (hind_far, -0.105)):
            (x0, y0, w0), (x1, y1, w1) = points[-2], points[-1]
            way = np.array([x1 - x0, y1 - y0, 0]) / np.hypot(x1 - x0, y1 - y0)
            a = np.array([x1, y1, z * w1]) + way * 0.012
            one = bar(p, a, a + way * 0.04, 0.04, 0.05)
            one = np.maximum(one, (p - a - way * 0.052) @ way)
            d = one if d is None else np.minimum(d, one)
        return d
    skin("horse_hooves", hooves, *everywhere, 0.007, 1600, "#ffffff")

    def mane(p):
        d = None
        crest = bend([(0.33, 0.24, 0), (0.42, 0.37, 0), (0.49, 0.52, 0), (0.57, 0.645, 0)], 4)
        for k, at in enumerate(crest): # Heavy carved locks, tossed to both sides
            for side in (-1, 1):
                s = 0.8 + 0.25 * ((k * 7 + side) % 3) / 2
                path = [at + [0.02, 0.0, side * 0.012], at + [-0.055, 0.035 * s, side * 0.05], at + [-0.13 * s, -0.03, side * 0.072], at + [-0.17 * s, -0.115 * s, side * 0.075], at + [-0.235 * s, -0.135 * s, side * 0.07]]
                one = lock(p, path, [0.03, 0.034, 0.03, 0.02, 0.005])
                d = one if d is None else smin(d, one, 0.008)
        for side in (-1, 0, 1): # Forelock
            d = smin(d, lock(p, [(0.6, 0.655, side * 0.01), (0.66, 0.66, side * 0.026), (0.70, 0.60, side * 0.035), (0.735, 0.575, side * 0.03)], [0.02, 0.022, 0.015, 0.004]), 0.008)
        return d
    skin("horse_mane", mane, (0.0, 0.0, -0.2), (0.8, 0.8, 0.2), 0.0065, 7000, "#ffffff")

    def tail(p):
        d = None
        for k in range(7):
            z, r = (k - 3) * 0.019, 0.75 + 0.25 * np.cos(k * 1.7)
            path = [(-0.48, 0.13, z * 0.3), (-0.60, 0.20 - abs(z) * 0.4, z), (-0.73, 0.13, z * 1.7), (-0.79, -0.02, z * 2.1), (-0.765 - 0.03 * r, -0.17, z * 2.0), (-0.86 * r - 0.06, -0.30 * r - 0.02, z * 1.5)]
            one = lock(p, path, [0.022, 0.034, 0.036, 0.032, 0.022, 0.004])
            d = one if d is None else smin(d, one, 0.006)
        return d
    skin("horse_tail", tail, (-1.0, -0.45, -0.2), (-0.42, 0.32, 0.2), 0.007, 4500, "#ffffff")

    def blanket(p):
        x, y, z = p.T
        d = np.abs(barrel(p) - 0.009) - 0.0075
        low = -0.075 + 0.028 * np.cos(x * 2 * np.pi / 0.105) # A scalloped hem
        d = np.maximum(d, np.maximum(np.abs(x + 0.02) - 0.21, low - y))
        return d
    skin("horse_blanket", blanket, (-0.3, -0.2, -0.24), (0.3, 0.3, 0.24), 0.0065, 6000, "#ffffff")

    def saddle(p):
        x, y, z = p.T
        d = np.abs(barrel(p) - 0.024) - 0.014
        flap = np.maximum(np.hypot((x + 0.02) * 1.0, (y - 0.1) * 0.75) - 0.15, -y - 0.02)
        d = np.maximum(d, flap)
        d = smin(d, lock(p, [(-0.16, 0.13, -0.11), (-0.185, 0.235, -0.05), (-0.185, 0.25, 0), (-0.185, 0.235, 0.05), (-0.16, 0.13, 0.11)], [0.018, 0.026, 0.03, 0.026, 0.018]), 0.025) # Cantle
        d = smin(d, lock(p, [(0.12, 0.14, -0.08), (0.125, 0.21, -0.03), (0.125, 0.225, 0), (0.125, 0.21, 0.03), (0.12, 0.14, 0.08)], [0.014, 0.018, 0.021, 0.018, 0.014]), 0.02)
        return d
    skin("horse_saddle", saddle, (-0.3, -0.1, -0.24), (0.3, 0.34, 0.24), 0.0065, 6000, "#ffffff")

    def straps(p):
        x, y, z = p.T
        c = coat(p)
        shell = np.abs(c - 0.007) - 0.006
        band = lambda d, wide: np.maximum(shell, np.abs(d) - wide)
        body = np.where(x < 0.46, 0, 9.0)
        d = np.maximum(band(y - 0.02 - (x - 0.2) * 0.25, 0.017), np.maximum(0.17 - x, body)) # Breast strap
        d = np.minimum(d, np.maximum(band(y - 0.045 + (x + 0.24) * 0.35, 0.015), np.maximum(x + 0.22, -0.62 - x))) # Round the rump
        d = np.minimum(d, np.maximum(band(x + 0.02, 0.015), y - 0.02)) # Girth
        along = np.array([0.175, -0.165, 0]) / np.hypot(0.175, 0.165) # Down the face
        t = (p - np.array([0.62, 0.55, 0])) @ along
        top = np.where((y > 0.3) & (x > 0.5), 0, 9.0)
        d = np.minimum(d, np.maximum(band(t - 0.165, 0.009), top)) # Noseband
        d = np.minimum(d, np.maximum(band(t - 0.012, 0.009), top)) # Browband
        d = np.minimum(d, np.maximum(np.maximum(band((p - np.array([0.62, 0.52, 0])) @ np.array([0.67, 0.74, 0]) , 0.008), np.maximum(-t, t - 0.17)), top))
        for sz in (-1, 1): # Jewels
            for at in ((0.36, 0.06, 0.15), (0.29, 0.043, 0.165), (-0.42, 0.105, 0.155), (-0.33, 0.077, 0.165), (0.635, 0.545, 0.066)):
                d = np.minimum(d, ball(p, (at[0], at[1], at[2] * sz), 0.021))
            d = np.minimum(d, lock(p, [(0.77, 0.40, sz * 0.045), (0.60, 0.31, sz * 0.115), (0.40, 0.25, sz * 0.142), (0.13, 0.205, sz * 0.025)], [0.006, 0.006, 0.006, 0.006])) # Reins
        return d
    skin("horse_straps", straps, *everywhere, 0.0062, 9000, "#ffffff")

    def eyes(p):
        return np.minimum(ball(p, (0.70, 0.505, 0.054), (0.015, 0.013, 0.01)), ball(p, (0.70, 0.505, -0.054), (0.015, 0.013, 0.01)))
    skin("horse_eyes", eyes, (0.66, 0.47, -0.08), (0.74, 0.54, 0.08), 0.0032, 700, "#17110e")


# --- The fortune teller. Her neck is at the origin and she looks along +z.

def teller():
    wax, rouge, lip, shade = linear("#d9b48f"), linear("#b4553f"), linear("#8c2520"), linear("#5a3a34")

    def face(p):
        d = ball(p, (0, 0.135, -0.004), (0.072, 0.096, 0.086))
        d = smin(d, ball(p, (0, 0.078, 0.022), (0.05, 0.058, 0.055)), 0.03)
        d = smin(d, ball(p, (0, 0.032, 0.058), (0.021, 0.018, 0.018)), 0.02) # Chin
        for s in (-1, 1):
            d = smin(d, ball(p, (s * 0.036, 0.086, 0.052), (0.025, 0.024, 0.024)), 0.022) # Cheekbones
            d = cut(d, ball(p, (s * 0.029, 0.124, 0.092), (0.019, 0.0135, 0.02)), 0.012) # Sockets
            d = smin(d, chain(p, [(s * 0.012, 0.145, 0.082), (s * 0.03, 0.15, 0.076), (s * 0.05, 0.143, 0.058)], [0.005, 0.0055, 0.003], 0.006), 0.012) # Brows
            d = smin(d, ball(p, (s * 0.0095, 0.087, 0.088), (0.0075, 0.0065, 0.009)), 0.006) # Nostrils
        d = smin(d, chain(p, [(0, 0.138, 0.082), (0, 0.112, 0.094), (0, 0.091, 0.103)], [0.006, 0.0075, 0.0095], 0.008), 0.01) # Nose
        d = smin(d, chain(p, [(-0.02, 0.056, 0.069), (-0.006, 0.0615, 0.081), (0, 0.0595, 0.082), (0.006, 0.0615, 0.081), (0.02, 0.056, 0.069)], [0.002, 0.0055, 0.0045, 0.0055, 0.002], 0.003), 0.004) # Lips
        d = smin(d, chain(p, [(-0.017, 0.054, 0.07), (0, 0.0485, 0.079), (0.017, 0.054, 0.07)], [0.002, 0.0065, 0.002], 0.003), 0.004)
        d = cut(d, chain(p, [(-0.02, 0.0555, 0.073), (0, 0.0545, 0.089), (0.02, 0.0555, 0.073)], [0.0012] * 3, 0.002), 0.003)
        d = smin(d, bar(p, (0, 0.05, -0.012), (0, -0.04, -0.012), 0.034, 0.042), 0.02)
        return d

    def look(p, n):
        x, y, z = p.T
        c = np.tile(wax, (len(p), 1))
        def tint(color, much):
            nonlocal c
            c = c + (color - c) * np.clip(much, 0, 1)[:, None]
        for s in (-1, 1):
            tint(rouge, 0.62 * np.exp(-(((x - s * 0.04) / 0.02) ** 2 + ((y - 0.085) / 0.017) ** 2)) * (z > 0.02))
            tint(shade, 0.85 * np.exp(-(((x - s * 0.029) / 0.021) ** 2 + ((y - 0.131) / 0.013) ** 2) ** 2) * (z > 0.03)) # Painted lids
            line = np.interp(x * s, [0.01, 0.028, 0.052], [0.1445, 0.153, 0.143])
            tint(linear("#1c100e"), 1.0 * (np.abs(y - line) < 0.0034) * (x * s > 0.009) * (x * s < 0.053) * (z > 0.03))
        mouth = ((np.abs(y - 0.0555) < 0.0115 * np.sqrt(np.clip(1 - (x / 0.0225) ** 2, 0, 1))) & (z > 0.055))
        tint(lip, mouth * 0.95)
        tint(shade, 0.25 * np.clip(-n[:, 1], 0, 1))
        crack = np.abs(speckle(p, 105, 4)) < 0.012 # Crazing in the wax
        tint(shade, crack * 0.3)
        return c
    skin("teller_face", face, (-0.1, -0.07, -0.11), (0.1, 0.25, 0.13), 0.0024, 16000, look)

    def scarf(p):
        x, y, z = p.T
        skull = ball(p, (0, 0.137, -0.008), (0.084, 0.109, 0.097))
        skull = smin(skull, bar(p, (0, 0.13, -0.05), (0, -0.05, -0.075), 0.055, 0.04), 0.04) # It hangs down behind
        fold = 0.0022 * np.sin(y * 210 + z * 90 + 4 * np.sin(x * 30)) * np.clip(-z * 20 + 0.6, 0, 1)
        d = skull + fold
        opening = ball(p, (0, 0.085, 0.09), (0.068, 0.092, 0.095))
        d = cut(d, opening, 0.006)
        d = smin(d, chain(p, bend([(-0.079, 0.10, 0.012), (-0.066, 0.165, 0.045), (0, 0.193, 0.07), (0.066, 0.165, 0.045), (0.079, 0.10, 0.012)], 4), [0.009] * 17, 0.004), 0.006)
        for k in range(3): # The knot at one side, and its tails
            a = -0.5 + k * 0.45
            d = smin(d, lock(p, [(0.082, 0.085, 0.0), (0.105, 0.05, 0.012 * k), (0.1 + 0.012 * k, -0.02, 0.02 + a * 0.02), (0.098 + 0.02 * k, -0.095 - 0.02 * k, 0.03 + a * 0.03)], [0.013, 0.014, 0.015, 0.006], (1, 1, 0.6)), 0.006)
        return smin(d, ball(p, (0.086, 0.09, 0.002), (0.017, 0.019, 0.019)), 0.006)

    red, gold = linear("#8e2f2b"), linear("#b98a3a")
    def scarf_paint(p, n):
        c = np.where((ball(p, (0, 0.085, 0.09), (0.068, 0.092, 0.095)) < 0.0075)[:, None], gold, red) # A gilt hem
        return c * (0.85 + 0.15 * speckle(p, 50, 2))[:, None]
    skin("teller_scarf", scarf, (-0.14, -0.17, -0.15), (0.17, 0.27, 0.12), 0.0032, 11000, scarf_paint)

    def body(p):
        x, y, z = p.T
        d = ball(p, (0, -0.24, -0.02), (0.17, 0.26, 0.115))
        d = smin(d, bar(p, (-0.13, -0.09, -0.015), (0.13, -0.09, -0.015), 0.058, 0.058), 0.06)
        d = smin(d, bar(p, (0, 0.0, -0.012), (0, -0.09, -0.012), 0.05, 0.09), 0.04)
        for s in (-1, 1):
            d = smin(d, bar(p, (s * 0.155, -0.1, -0.01), (s * 0.215, -0.29, 0.045), 0.055, 0.056), 0.04)
            d = smin(d, ball(p, (s * 0.06, -0.19, 0.075), (0.06, 0.055, 0.05)), 0.05)
        v = np.maximum(np.abs(x) * 1.2 + (y + 0.13), 0.02 - z) # The shawl crosses in front
        d = d + 0.0045 * np.sin((x * 0.9 + y * 0.55) * 120 + 5 * np.sin(y * 14)) * (0.4 + 0.6 * np.clip(-y * 6, 0, 1))
        return cut(d, ball(p, (0, -0.03, 0.085), (0.045, 0.07, 0.05)), 0.01)

    teal, dark, cream = linear("#2b5f60"), linear("#1c2f3c"), linear("#b9a67e")
    def body_paint(p, n):
        x, y, z = p.T
        t = y + np.abs(x) * 0.55
        c = np.where((np.floor((t + 1) * 22) % 2 == 0)[:, None], teal, dark)
        c = np.where(((np.abs(x) < 0.05) & (y > -0.105) & (z > 0.0))[:, None], linear("#d2ab86"), c)
        return c * (0.85 + 0.15 * speckle(p, 40, 3))[:, None]
    skin("teller_body", body, (-0.31, -0.5, -0.2), (0.31, 0.05, 0.18), 0.0052, 12000, body_paint)

    def arm(p): # From the elbow, along +z to the fingertips
        d = bar(p, (0, 0, 0), (0, -0.005, 0.15), 0.05, 0.062)
        d = d + 0.003 * np.sin(p[:, 2] * 110 + 3 * p[:, 0] * 30)
        d = np.maximum(d, p[:, 2] - 0.165)
        d = cut(d, bar(p, (0, -0.004, 0.13), (0, -0.006, 0.2), 0.045, 0.052), 0.005)
        wrist = bar(p, (0, 0, 0.05), (0, 0.0, 0.2), 0.023, 0.018, (1, 0.8, 1))
        hand = smin(wrist, ball(p, (0, 0.002, 0.23), (0.031, 0.013, 0.036)), 0.015)
        for k, (x, long) in enumerate(((-0.024, 0.052), (-0.0085, 0.066), (0.0085, 0.063), (0.024, 0.049))):
            hand = smin(hand, chain(p, [(x, 0.004, 0.25), (x * 1.35, 0.006, 0.25 + long * 0.55), (x * 1.55, -0.012, 0.25 + long)], [0.0078, 0.007, 0.0045], 0.004), 0.005)
        hand = smin(hand, chain(p, [(-0.02, 0.0, 0.215), (-0.046, -0.002, 0.24), (-0.052, -0.012, 0.268)], [0.01, 0.008, 0.005], 0.005), 0.008)
        return np.minimum(d, hand)
    def arm_paint(p, n):
        x, y, z = p.T
        flesh = bar(p, (0, 0, 0.1), (0, 0, 0.3), 0.04, 0.06) < 0
        c = np.where((np.floor(z * 60) % 3 == 0)[:, None], gold, teal)
        c = np.where(((z > 0.168) | (flesh & (z > 0.14) & (np.hypot(x, y) < 0.034)))[:, None], wax, c)
        nails = (z > 0.297) & (n[:, 1] > 0.2)
        return np.where(nails[:, None], lip, c)
    skin("teller_arm", arm, (-0.08, -0.08, -0.07), (0.08, 0.08, 0.34), 0.0028, 9000, arm_paint)


# --- Toys

def jack():
    """A jester's head on a ruff. The spring hangs from the origin."""
    cream, coral, navy, gold = linear("#d9c39b"), linear("#a8503f"), linear("#2a3752"), linear("#b08b41")

    def ruff(p):
        x, y, z = p.T
        a, r = np.arctan2(z, x), np.hypot(x, z)
        wave = 0.011 * np.sin(a * 11)
        return np.maximum(np.abs(y - 0.012 - wave * np.clip(r / 0.07, 0, 1)) - 0.0042, r - 0.078 - 0.003 * np.sin(a * 22)) * 0.6

    def head(p):
        d = ball(p, (0, 0.085, 0), (0.056, 0.062, 0.055))
        d = smin(d, ball(p, (0, 0.045, 0.022), (0.03, 0.022, 0.026)), 0.02)
        for s in (-1, 1):
            d = smin(d, ball(p, (s * 0.03, 0.07, 0.035), (0.017, 0.016, 0.016)), 0.012)
        d = smin(d, ball(p, (0, 0.082, 0.062), 0.0125), 0.004)
        return cut(d, chain(p, [(-0.03, 0.062, 0.05), (0, 0.049, 0.064), (0.03, 0.062, 0.05)], [0.002, 0.005, 0.002], 0.003), 0.004)

    def hat(p):
        d = np.maximum(ball(p, (0, 0.092, -0.004), (0.063, 0.066, 0.062)), 0.105 - p[:, 1] - p[:, 2] * -0.25)
        for x, z in ((-0.105, 0.02), (0.105, 0.02), (0.0, -0.085)):
            d = smin(d, lock(p, [(x * 0.25, 0.135, z * 0.3), (x * 0.7, 0.178, z * 0.7), (x * 1.05, 0.16, z), (x * 1.18, 0.112, z * 1.15)], [0.034, 0.026, 0.017, 0.007]), 0.012)
        return d

    def bells(p):
        return np.minimum.reduce([ball(p, (x * 1.18, 0.102, z * 1.15), 0.0125) for x, z in ((-0.105, 0.02), (0.105, 0.02), (0.0, -0.085))])

    whole = lambda p: np.minimum(np.minimum(ruff(p), head(p)), np.minimum(hat(p), bells(p)))

    def paint(p, n):
        parts = np.stack([ruff(p), head(p), hat(p), bells(p)], 1).argmin(1)
        x, y, z = p.T
        c = np.where((x > 0)[:, None], coral, navy)
        c[parts == 0] = np.where((np.floor(np.arctan2(z, x) * 11 / np.pi) % 2 == 0)[:, None], cream, coral)[parts == 0]
        c[parts == 3] = gold
        f = np.tile(cream, (len(p), 1))
        def tint(color, on):
            f[on] = color
        for s in (-1, 1):
            tint(coral * 1.1, (np.hypot(x - s * 0.031, y - 0.07) < 0.011) & (z > 0))
            tint(navy, (np.hypot((x - s * 0.02) / 0.0065, (y - 0.099) / 0.0095) < 1) & (z > 0))
            tint(navy, (np.abs(y - 0.117 + np.abs(x - s * 0.021) * 0.4) < 0.0022) & (np.abs(x - s * 0.021) < 0.011) & (z > 0))
        tint(coral, ball(p, (0, 0.082, 0.062), 0.0145) < 0)
        tint(linear("#5e1f1a"), (np.abs(y - 0.049 - 14 * x ** 2) < 0.0055) & (np.abs(x) < 0.032) & (z > 0.02))
        c[parts == 1] = f[parts == 1]
        return c
    skin("jack", whole, (-0.15, -0.02, -0.13), (0.15, 0.21, 0.1), 0.0026, 12000, paint)


def bear():
    fur, pad, dark = linear("#8a6238"), linear("#b89868"), linear("#1c1410")

    def shape(p):
        d = ball(p, (0, 0.095, 0), (0.075, 0.09, 0.065))
        d = smin(d, ball(p, (0, 0.222, 0.008), (0.064, 0.058, 0.056)), 0.015)
        d = smin(d, ball(p, (0, 0.207, 0.06), (0.028, 0.023, 0.026)), 0.01)
        for s in (-1, 1):
            d = smin(d, cut(ball(p, (s * 0.05, 0.272, 0.0), (0.024, 0.024, 0.013)), ball(p, (s * 0.05, 0.272, 0.016), 0.015), 0.004), 0.008)
            d = smin(d, bar(p, (s * 0.07, 0.155, 0.01), (s * 0.115, 0.075, 0.05 if s > 0 else 0.03), 0.027, 0.024), 0.012)
            d = smin(d, bar(p, (s * 0.05, 0.035, 0.03), (s * 0.075, 0.034, 0.125), 0.034, 0.03), 0.012)
            d = smin(d, ball(p, (s * 0.077, 0.042, 0.142), (0.027, 0.036, 0.018)), 0.01)
        return d + 0.0011 * speckle(p, 420, 6)

    def paint(p, n):
        x, y, z = p.T
        c = np.tile(fur, (len(p), 1)) * (0.85 + 0.25 * speckle(p, 160, 8))[:, None]
        soles = (z > 0.148) & (y < 0.08)
        c[soles | (ball(p, (0, 0.205, 0.075), (0.026, 0.02, 0.02)) < 0)] = pad
        worn = (speckle(p, 34, 9) > 0.55) & (y < 0.19)
        c[worn] = pad * 0.8
        c[np.hypot(x, y - 0.219) + np.abs(z - 0.086) * 0.5 < 0.0105] = dark
        for s in (-1, 1): # One eye is only a thread now
            c[(np.hypot(x - s * 0.026, y - 0.236) < (0.0075 if s > 0 else 0.0028)) & (z > 0.03)] = dark
        c[(np.abs(x) < 0.0016) & (z > 0.03) & (y < 0.21)] = dark * 2
        return c
    skin("bear", shape, (-0.16, -0.01, -0.09), (0.16, 0.31, 0.18), 0.0032, 11000, paint)


def write():
    blob, views, accessors, nodes, shapes = b"", [], [], [], []

    def put(data, kind, component, target=34962, box=False, normal=False):
        nonlocal blob
        blob += b"\0" * (-len(blob) % 4)
        raw = data.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": target})
        blob += raw
        entry = {"bufferView": len(views) - 1, "componentType": component, "count": data.size if kind == "SCALAR" else len(data), "type": kind}
        if normal:
            entry["normalized"] = True
        if box:
            entry["min"], entry["max"] = data.min(0).tolist(), data.max(0).tolist()
        accessors.append(entry)
        return len(accessors) - 1

    for name, (p, n, c, i) in meshes.items():
        parts = {"POSITION": put(p.astype("<f4"), "VEC3", 5126, box=True), "NORMAL": put(n.astype("<f4"), "VEC3", 5126),
                 "COLOR_0": put((np.hstack([c, np.ones((len(c), 1))]) * 65535 + 0.5).astype("<u2"), "VEC4", 5123, normal=True)}
        shapes.append({"name": name, "primitives": [{"attributes": parts, "indices": put(i.reshape(-1).astype("<u4"), "SCALAR", 5125, 34963)}]})
        nodes.append({"name": name, "mesh": len(shapes) - 1})
    blob += b"\0" * (-len(blob) % 4)
    head = json.dumps({"asset": {"version": "2.0", "generator": "Skyrise"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}],
                       "nodes": nodes, "meshes": shapes, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    head += b" " * (-len(head) % 4)
    OUT.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(blob)) + struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


if __name__ == "__main__":
    horse()
    teller()
    jack()
    bear()
    write()
