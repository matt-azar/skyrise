#!/usr/bin/env python3
"""Makes the ground of the Moon around the base on level 69 (floor id moon_base).

  pip install numpy scipy pillow; tools/moon/terrain.py          Everything, about two minutes
  tools/moon/terrain.py --plan                                   Also a map with the places on it, out/moon_plan.png

It writes, for game/props/moon/ground.gd:
  data/moon/near.bin    heights every 0.6 m, 1025 by 1025, float32, zlib. The middle is the elevator
  data/moon/far.bin     heights every 24 m, 513 by 513, out to the horizon
  data/moon/rocks.json  every rock: [x, z, size, turn, kind]
  art/textures/moon/near.png, far.png   normal x, normal z, sunlight, paleness
  art/textures/moon/detail.png          small craters and grit that repeat: normal x, normal z, paleness

PLACES is where everything outdoors stands. What needs level ground is leveled here. After changing
it, run this again and look at the plan. Heights are from the base's floor, which is 0.
"""
import json
import math
import sys
import zlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

R = Path(__file__).resolve().parents[2]
N, CELL = 1025, 0.6
FN, FCELL = 513, 24.0
HALF = (N - 1) * CELL / 2 # 307.2
FHALF = (FN - 1) * FCELL / 2
PAD = -0.5 # The ground at the base, from its floor
SUN = np.array([-0.9487, 0.1908, -0.2520]) # Toward the sun: west, a little north, 11 degrees up
SUN /= np.linalg.norm(SUN)
WIDE = 1737400.0 # The Moon's radius

# What stands where: x, z, how wide the level ground is, height (None: as the land lies there), how far it eases out.
PLACES = {
    "base": (0, 0, 27, PAD, 16),
    "porch": (0, 14, 10, PAD, 12),
    "rover_park": (-14, 20, 8, PAD, 12),
    "home_pad": (-44, 34, 11, -0.9, 14),       # Where the lander stands
    "far_pad": (150, -125, 10, None, 16),
    "rim_pad": (-165, 150, 10, None, 16),
    "earth_set": (-118, -72, 11, None, 14),    # The film set
    "probe": (92, 38, 3.5, None, 5),           # Prospector 4
    "golf_tee": (30, -24, 4, PAD, 8),
    "array": (-31, -10, 8, PAD, 10),           # Solar panels
    "dish": (15, 24, 4, PAD, 8),
    "instruments": (-14, 62, 6, None, 9),      # Seismometer and its thumper
    "chairs": (34, 118, 5, 13.0, 34),          # The top of Supper Hill
    "house_rock": (70, -96, 5, None, 8),
    "well": (150, 72, 5, None, 3),             # The floor of the crater that is always dark
}
# Craters that matter: x, z, radius, depth.
CRATERS = {
    "well": (150, 72, 24, 10.5), "bowl": (-70, 122, 42, 9.0), "set": (-118, -72, 34, 5.5), "probe": (100, 44, 20, 3.6),
    "twin_a": (62, 14, 11, 2.2), "twin_b": (78, -8, 9, 1.8), "north": (-30, -140, 38, 7.0), "gate": (10, -84, 14, 2.6), "east": (228, -30, 46, 9.0),
}
# Where people walk and drive every day: how wide, and [x, z] along the way. The dust there is trodden dark.
# ROUNDS in game/props/moon/surface_trail.gd puts boot prints on the same ways.
TRODDEN = [
    (3.0, [(0, 13), (0, 17)]), (1.5, [(0, 14.6), (-3.5, 17.2), (-7.6, 17.4), (-10.6, 18.6)]), (1.6, [(.3, 14.8), (6, 16.6), (12, 16.5), (21, 16.5)]),
    (1.3, [(.5, 15.2), (6, 19.5), (12.6, 21.6), (14.6, 22.2)]), (1.1, [(16, 22.4), (18.5, 23.4), (22, 24.4), (28, 22.6)]), (1.4, [(-3.5, 16.4), (-14, 11.8), (-20.4, 8.4), (-20.2, 5.8)]),
    (1.2, [(-20.6, 7.8), (-24.5, 0), (-28, -7.4), (-29.6, -8.8)]), (1.1, [(-24.4, -4), (-23.4, -15.6), (-14, -18.4), (6, -18.6), (14, -17.8)]), (1.1, [(14.6, -17.9), (21.6, -13), (22, 2), (20.6, 12.4)]),
    (3.4, [(-14, 20), (-15, 20)]), (2.4, [(15, 21.8), (15.2, 21.8)]), (1.3, [(0, 16.5), (3.5, 30), (9, 48), (14, 66), (21, 84), (28, 99), (33, 110)]),
]


def grid(n, cell):
    a = (np.arange(n) - (n - 1) / 2) * cell
    return np.meshgrid(a, a) # x along columns, z along rows


def noise(n, wave, dice, octaves=4, gain=0.5):
    """Smooth noise about -1..1 whose largest wave is `wave` samples long."""
    out, amount, total = np.zeros((n, n), np.float32), 1.0, 0.0
    for _ in range(octaves):
        k = max(int(n / wave) + 4, 5)
        small = dice.standard_normal((k, k)).astype(np.float32)
        a = np.linspace(1, k - 3, n)
        out += amount * ndimage.map_coordinates(small, np.meshgrid(a, a, indexing="ij"), order=3)
        total += amount * 0.75
        amount, wave = amount * gain, wave / 2
    return out / total


def crater(h, X, Z, cell, x, z, r, depth, fresh=1.0):
    """A bowl with a raised rim and an apron, added in place."""
    n = h.shape[0]
    reach = r * 2.4
    i0, i1 = [int(np.clip((v + (n - 1) * cell / 2) / cell, 0, n)) for v in (z - reach, z + reach)]
    j0, j1 = [int(np.clip((v + (n - 1) * cell / 2) / cell, 0, n)) for v in (x - reach, x + reach)]
    if i1 <= i0 or j1 <= j0:
        return
    d = np.hypot(X[i0:i1, j0:j1] - x, Z[i0:i1, j0:j1] - z) / r
    rim = depth * 0.22 * fresh
    bowl = np.where(d < 1, -depth + (depth + rim) * np.clip(d, 0, 1) ** 2.4, rim * np.exp(-np.clip(d - 1, 0, None) * 3.6))
    h[i0:i1, j0:j1] += bowl * (1 - np.clip((d - 1.9) / 0.5, 0, 1)) - np.where(d < 0.25, 0, 0)


def ease(d, inner, outer):
    t = np.clip((d - inner) / outer, 0, 1)
    return t * t * (3 - 2 * t)


def far_land(dice):
    X, Z = grid(FN, FCELL)
    d = np.hypot(X, Z)
    h = noise(FN, 60, dice, 5, 0.48) * 45 * ease(d, 250, 2500)
    ridge = 1 - np.abs(noise(FN, 90, dice, 5, 0.52))
    # Highlands all round, lower to the south where the Earth stands.
    south = np.clip(Z / np.maximum(d, 1), 0, 1) ** 2
    h += np.clip(ridge, 0, None) ** 2 * 520 * ease(d, 1100, 3600) * (1 - 0.72 * south)
    for _ in range(420):
        a, away = dice.uniform(0, math.tau), dice.uniform(420, 5800)
        r = 40 * (1 - dice.random() * 0.97) ** -0.62
        crater(h, X, Z, FCELL, away * math.cos(a), away * math.sin(a), min(r, 700), min(r, 700) * 0.17, 0.8)
    calm = ease(d, 330, 900)
    h *= calm # Level around the base, whose own land is finer
    return h.astype(np.float32)


def near_land(dice):
    X, Z = grid(N, CELL)
    d = np.hypot(X, Z)
    h = noise(N, 260, dice, 3) * 3.4 + noise(N, 60, dice, 3) * 0.55
    # Supper Hill, a long low swell south of the base with the best view of the Earth.
    cx, cz, _, top, _ = PLACES["chairs"]
    u, v = (X - cx) * 0.95 + (Z - cz) * 0.3, (Z - cz) * 0.95 - (X - cx) * 0.3
    h += 14.5 * np.exp(-(u / 46) ** 2 - (v / 27) ** 2)
    # A rille winding across the north.
    way = -205 + 26 * np.sin(X / 58) + 9 * np.sin(X / 23 + 1)
    h -= 6.5 * np.exp(-((Z - way) / 11) ** 2)
    for x, z, r, deep in CRATERS.values():
        crater(h, X, Z, CELL, x, z, r, deep)
    keep = [(p[0], p[1], p[2]) for p in PLACES.values()]
    for _ in range(3600):
        r = min(1.5 * (1 - dice.random() * 0.9995) ** -0.46, 17)
        x, z = dice.uniform(-300, 300, 2)
        if any(math.hypot(x - a, z - b) < w + r * 1.3 for a, b, w in keep):
            continue
        crater(h, X, Z, CELL, x, z, r, r * dice.uniform(0.10, 0.24), dice.uniform(0.2, 1))
    h = ndimage.gaussian_filter(h, 0.6)
    at = lambda x, z: h[int(round(z / CELL)) + N // 2, int(round(x / CELL)) + N // 2]
    levels = {}
    for name, (x, z, w, y, soft) in PLACES.items():
        away = np.hypot(X - x, Z - z)
        level = y if y is not None else float(np.mean(h[away < w]))
        k = ease(away, w, soft)
        h = level * (1 - k) + h * k
        levels[name] = round(level, 3)
    edge = ease(d, 262, 44)
    return (h * (1 - edge)).astype(np.float32), levels


def scatter(dice, h):
    """Rocks, thicker around fresh craters, none where something stands or drives a lot."""
    rocks = []
    keep = [(x, z, w + 1.5) for x, z, w, _, _ in PLACES.values()]
    spots = [(x, z, r) for name, (x, z, r, _) in CRATERS.items() if name != "set"]
    while len(rocks) < 1500:
        if dice.random() < 0.55:
            cx, cz, r = spots[dice.integers(len(spots))]
            a, away = dice.uniform(0, math.tau), r * abs(dice.normal(1.05, 0.35))
            x, z = cx + away * math.cos(a), cz + away * math.sin(a)
        else:
            x, z = dice.uniform(-285, 285, 2)
        size = min(0.16 * (1 - dice.random() * 0.999) ** -0.44, 3.4)
        if math.hypot(x, z) > 285 or any(math.hypot(x - a, z - b) < w + size for a, b, w in keep):
            continue
        rocks.append([round(float(x), 2), round(float(z), 2), round(size, 2), int(dice.integers(360)), int(dice.integers(4))])
    rocks.sort(key=lambda q: -q[2])
    return rocks


def sunlight(h, cell, extra, reach, outside=None):
    """How much of the sun each point sees, 0 to 1."""
    n = h.shape[0]
    tall = h + extra
    flat = np.hypot(SUN[0], SUN[2])
    dx, dz, rise = SUN[0] / flat, SUN[2] / flat, SUN[1] / flat
    I, J = np.meshgrid(np.arange(n), np.arange(n), indexing="ij")
    clear = np.full((n, n), 9.0, np.float32)
    s = cell * 1.2
    while s < reach:
        seen = ndimage.map_coordinates(tall, [I + dz * s / cell, J + dx * s / cell], order=1, mode="nearest")
        clear = np.minimum(clear, (h + 0.03 + s * rise - seen) / s)
        s += max(cell * 0.8, s * 0.02)
    t = np.clip(clear / 0.022 + 0.5, 0, 1) # The sun is half a degree wide. This is a little softer.
    return t * t * (3 - 2 * t)


def picture(h, cell, light, pale, path):
    gz, gx = np.gradient(h, cell)
    up = 1 / np.sqrt(1 + gx * gx + gz * gz)
    out = np.stack([(-gx * up) * 0.5 + 0.5, (-gz * up) * 0.5 + 0.5, light, np.clip(pale, 0, 1)], -1)
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA").save(path)


def detail(dice):
    """Tiles with itself: 8 m of grit and small craters."""
    n, cell = 1024, 8 / 1024
    a = (np.arange(n) - n / 2) * cell
    X, Z = np.meshgrid(a, a)
    h = np.zeros((n, n), np.float32)
    for sigma, amount in ((1.2, 0.0016), (4, 0.005), (14, 0.012), (45, 0.02)):
        h += ndimage.gaussian_filter(dice.standard_normal((n, n)).astype(np.float32), sigma, mode="wrap") * sigma * 3.5 * amount
    for _ in range(900):
        r = min(0.025 * (1 - dice.random() * 0.999) ** -0.5, 0.55)
        x, z = dice.uniform(-4, 4, 2)
        k = int(r * 2.3 / cell) + 2
        i, j = int((z + 4) / cell), int((x + 4) / cell)
        ii, jj = np.arange(i - k, i + k), np.arange(j - k, j + k)
        d = np.hypot(*np.meshgrid((jj - j) * cell, (ii - i) * cell)) / r
        deep = r * dice.uniform(0.08, 0.2)
        h[np.ix_(ii % n, jj % n)] += np.where(d < 1, -deep + deep * 1.2 * np.clip(d, 0, 1) ** 2.2, deep * 0.2 * np.exp(-np.clip(d - 1, 0, None) * 4))
    for _ in range(1500): # Pebbles
        r = min(0.012 * (1 - dice.random() * 0.999) ** -0.4, 0.07)
        i, j = dice.integers(0, n, 2)
        k = int(r / cell) + 2
        ii, jj = np.arange(i - k, i + k), np.arange(j - k, j + k)
        d = np.hypot(*np.meshgrid((jj - j) * cell, (ii - i) * cell)) / r
        h[np.ix_(ii % n, jj % n)] += r * 0.7 * np.sqrt(np.clip(1 - d * d, 0, 1))
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * cell)
    gz = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * cell)
    up = 1 / np.sqrt(1 + gx * gx + gz * gz)
    pale = 0.5 + ndimage.gaussian_filter(dice.standard_normal((n, n)), 2.5, mode="wrap") * 0.55 + h * 2.2
    out = np.stack([-gx * up * 0.5 + 0.5, -gz * up * 0.5 + 0.5, np.clip(pale, 0, 1)], -1)
    Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(R / "art/textures/moon/detail.png")


def store(h, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(zlib.compress((np.round(h * 200) / 200).astype("<f4").tobytes(), 9))


def main():
    dice = np.random.default_rng(1969)
    far = far_land(dice)
    near, levels = near_land(dice)
    rocks = scatter(dice, near)
    store(near, R / "data/moon/near.bin")
    store(far, R / "data/moon/far.bin")
    spots = {k: [v[0], levels[k], v[1]] for k, v in PLACES.items()}
    rows = ",\n    ".join(json.dumps(q) for q in rocks)
    (R / "data/moon/rocks.json").write_text('{\n  "places": ' + json.dumps(spots) + ',\n  "rocks": [\n    ' + rows + "\n  ]\n}\n")
    # What casts a shadow that is painted on: rocks and the base itself.
    X, Z = grid(N, CELL)
    extra = np.zeros((N, N), np.float32)
    for x, z, size, _, _ in rocks:
        if size > 0.5:
            i, j, k = int(round(z / CELL)) + N // 2, int(round(x / CELL)) + N // 2, int(size / CELL) + 2
            d = np.hypot(X[i - k:i + k, j - k:j + k] - x, Z[i - k:i + k, j - k:j + k] - z) / (size * 0.5)
            extra[i - k:i + k, j - k:j + k] = np.maximum(extra[i - k:i + k, j - k:j + k], size * 0.62 * np.sqrt(np.clip(1 - d * d, 0, 1)))
    for w, n, e, s in ((-18, -11, 18, 7), (-6, -12, 6, 7), (-2, 7, 2, 10.6)):
        extra[(X > w) & (X < e) & (Z > n) & (Z < s)] = 3.6
    dark = sunlight(near, CELL, extra, 170)
    hollow = near - ndimage.gaussian_filter(near, 14)
    pale = 0.5 + noise(N, 120, dice, 4) * 0.13 + np.clip(hollow, -1, 1) * 0.16
    for x, z, r, _ in list(CRATERS.values()):
        pale += 0.10 * np.exp(-(np.hypot(X - x, Z - z) / r - 1) ** 2 * 4)
    luck = noise(N, 9, np.random.default_rng(70), 3)
    for wide, way in TRODDEN:
        away = np.full((N, N), 99.0)
        for (a, b), (c, e) in zip(way, way[1:]):
            t = np.clip(((X - a) * (c - a) + (Z - b) * (e - b)) / ((c - a) ** 2 + (e - b) ** 2), 0, 1)
            away = np.minimum(away, np.hypot(X - a - t * (c - a), Z - b - t * (e - b)))
        pale -= (0.24 + 0.08 * luck) * (1 - ease(away, wide * 0.4, wide * 0.9)) * np.clip((pale - 0.12) * 4, 0, 1)
    picture(near, CELL, dark, pale, R / "art/textures/moon/near.png")
    fpale = 0.5 + noise(FN, 40, dice, 4) * 0.22 + np.clip(far / 900, -0.1, 0.22)
    picture(far, FCELL, sunlight(far, FCELL, 0, 5000), fpale, R / "art/textures/moon/far.png")
    detail(dice)
    print("steepest near", round(float(np.degrees(np.arctan(np.max(np.hypot(*np.gradient(near, CELL)))))), 1), "degrees;", levels)
    if "--plan" in sys.argv:
        gz, gx = np.gradient(near, CELL)
        lit = np.clip((SUN[1] - gx * SUN[0] - gz * SUN[2]) / np.sqrt(1 + gx * gx + gz * gz), 0, 1) * dark
        img = Image.fromarray((np.clip(lit * 2.4, 0, 1) * 255).astype(np.uint8)).convert("RGB")
        pen = ImageDraw.Draw(img)
        for name, (x, z, w, _, _) in PLACES.items():
            px, pz = x / CELL + N // 2, z / CELL + N // 2
            pen.ellipse([px - w / CELL, pz - w / CELL, px + w / CELL, pz + w / CELL], outline=(255, 140, 40))
            pen.text((px, pz), f"{name} {levels[name]:.1f}", fill=(255, 210, 90))
        (R / "out").mkdir(exist_ok=True)
        img.save(R / "out/moon_plan.png")


if __name__ == "__main__":
    main()
