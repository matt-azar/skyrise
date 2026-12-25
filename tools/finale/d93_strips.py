#!/usr/bin/env python3
"""Draws the carved bands of Saturn: twelve friezes, each of which repeats along its length.

  tools/finale/d93_strips.py [--look]

They lie in one picture, art/textures/finale_d93/strips.png, 2048 x 512 for each, one under the other, and
Godot reads them as the layers of a texture array. Red and green are the slope of the relief, blue is how open a
place is, and alpha is how much of it is gold leaf. The first seven are the spheres in their order. They are the
bands of the floor, and the great rings outside are made of the same ones.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter, grey_closing, map_coordinates

ROOT = Path(__file__).resolve().parents[2]
W, H = 4096, 1024 # Drawn twice as large.
X, Y = np.meshgrid((np.arange(W) + 0.5) / H, (np.arange(H) + 0.5) / H) # In heights: 4 long, 1 high. Y = 0 is the inner edge.
TAU = 2 * np.pi


def smooth(x, low, high):
    t = np.clip((x - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def wrap(dx):
    return (dx + 2) % 4 - 2


class Strip:
    """A frieze that grows from layers of relief. Heights are in units of the band's width."""

    def __init__(self):
        self.high = np.zeros((H, W), np.float32)
        self.gold = np.zeros((H, W), np.float32)

    def lay(self, mask, high=0.03, round_=0.03, gold=1.0, over=True):
        """Raises what the mask covers, rounded at its edge."""
        mask = mask > 0.5
        wide = np.concatenate([mask[:, -400:], mask, mask[:, :400]], 1)
        far = distance_transform_edt(wide)[:, 400:-400] / H
        t = np.clip(far / round_, 0, 1)
        up = np.sqrt(np.maximum(1 - (1 - t) ** 2, 0)) * high
        self.high = np.where(mask, (self.high if over else 0) + up, self.high)
        self.gold = np.where(mask, gold, self.gold)
        return self

    def cut(self, mask, deep=0.012, soft=2.0, gold=None):
        m = gaussian_filter(mask.astype(np.float32), soft, mode="wrap")
        self.high = self.high - m * deep
        if gold is not None:
            self.gold = self.gold * (1 - m) + gold * m
        return self

    def edge(self):
        """The two fillets of every band, with a row of beads."""
        self.lay(np.minimum(Y, 1 - Y) < 0.028, 0.028, 0.012)
        n = 96
        bx = (X / 4 * n) % 1 - 0.5
        for y0 in (0.052, 0.948):
            self.lay(np.hypot(bx * 4 / n, Y - y0) < 0.0155, 0.022, 0.015)
        return self


def drawing():
    made = Image.new("L", (W * 3, H), 0) # Three lengths, so that what crosses the seam comes back.
    return made, ImageDraw.Draw(made)


def folded(made):
    a = np.asarray(made, np.float32) / 255
    return np.maximum(np.maximum(a[:, :W], a[:, W:2 * W]), a[:, 2 * W:])


def shapes(*polygons):
    made, pen = drawing()
    for points in polygons:
        pen.polygon([((x + 4) * H, y * H) for x, y in points], fill=255)
    return folded(made)


def lines(paths, width):
    made, pen = drawing()
    for path in paths:
        pts = [((x + 4) * H, y * H) for x, y in path]
        pen.line(pts, fill=255, width=max(1, int(width * H)), joint="curve")
        r = width * H / 2
        for x, y in (pts[0], pts[-1]):
            pen.ellipse((x - r, y - r, x + r, y + r), fill=255)
    return folded(made)


def leaf(x, y, long, wide, turn, lobes=0, n=26):
    t = np.linspace(0, 1, n)
    half = wide * np.sin(t ** 0.8 * np.pi) * (1 - 0.22 * lobes * np.abs(np.sin(t * np.pi * 3.5)))
    a = np.concatenate([np.stack([t * long, half], 1), np.stack([t * long, -half], 1)[::-1]])
    c, s = np.cos(turn), np.sin(turn)
    return [(x + p * c - q * s, y + p * s + q * c) for p, q in a]


def star(x, y, r, points=8, inner=0.42, turn=0.0):
    k = np.arange(points * 2)
    a = k * np.pi / points + turn
    q = np.where(k % 2 == 0, r, r * inner)
    return [(x + u * np.sin(b), y + u * np.cos(b)) for u, b in zip(q, a)]


def disc(x, y, r):
    return np.hypot(wrap(X - x), Y - y) < r


def ring(x, y, r, wide):
    return np.abs(np.hypot(wrap(X - x), Y - y) - r) < wide / 2


def moon():
    s = Strip()
    s.lay(np.abs(((Y + 0.018 * np.sin(X * TAU * 4)) / 0.055) % 1 - 0.5) < 0.22, 0.007, 0.006, 0.0) # Shallow water.
    for i in range(8):
        x = 0.25 + i * 0.5
        s.high = np.where(disc(x, 0.5, 0.222), 0, s.high)
        s.lay(ring(x, 0.5, 0.228, 0.026), 0.026, 0.013)
        s.lay(disc(x, 0.5, 0.165), 0.05, 0.16, 0.0)
        lit = np.cos(i / 8 * TAU)
        q, v = wrap(X - x), Y - 0.5
        edge = np.sqrt(np.maximum(0.165 ** 2 - v ** 2, 0))
        side = 1 if i < 4 else -1
        s.gold = np.where(disc(x, 0.5, 0.165) & (q * side > edge * lit), 1, s.gold)
        s.lay(shapes(star(x + 0.25, 0.27, 0.05), star(x + 0.25, 0.73, 0.05), star(x + 0.25, 0.5, 0.035, 4)), 0.02, 0.02)
    return s.edge()


def mercury():
    s = Strip()
    n = 5
    for k in range(3):
        phase = X / 4 * TAU * n + k * TAU / 3
        path = Y - 0.5 - 0.27 * np.sin(phase)
        slope = np.sqrt(1 + (0.27 * np.cos(phase) * TAU * n / 4) ** 2)
        above = 0.5 + 0.5 * np.cos(phase * 1.5 + k) # They pass over and under one another.
        far = np.abs(path) / slope
        t = np.clip(1 - far / 0.040, 0, 1)
        rope = np.sqrt(1 - (1 - t) ** 2) * (0.026 + 0.018 * above)
        s.gold = np.where((rope > s.high), 1, s.gold)
        s.high = np.maximum(s.high, np.where(far < 0.040, rope - 0.008 * (np.abs(far - 0.018) < 0.004), 0))
    for i in range(n * 6):
        x = (i + 0.5) / (n * 6) * 4
        for y in (0.16, 0.84):
            if np.abs(np.abs(0.27 * np.sin(np.arange(3) * TAU / 3 + x / 4 * TAU * n)) - 0.34).min() > 0.09:
                s.lay(disc(x, y, 0.026), 0.03, 0.026)
    return s.edge()


def scroll(s, turns, flower, thick=0.021):
    """A vine that rolls into a curl by turns above and below, with a flower in every curl."""
    step = 4 / turns
    x = np.linspace(0, 4, 500)
    paths = [list(zip(x, 0.5 + 0.17 * np.sin(x / (2 * step) * TAU)))]
    leaves_ = []
    for i in range(turns):
        side = 1 if i % 2 else -1
        cx, cy = (i + 0.5) * step, 0.5 - side * 0.045
        a = np.linspace(0, 1.45 * TAU, 90)
        r = 0.295 * (1 - a / a[-1]) ** 0.75 + 0.075
        way = np.pi / 2 * side
        paths.append([(cx + q * np.cos(way + side * b) * min(1, step / 0.62), cy + q * np.sin(way + side * b)) for q, b in zip(r, a)])
        for k in range(9):
            b = way + side * k * 0.72
            q = np.interp(k * 0.72, a, r)
            leaves_.append(leaf(cx + q * np.cos(b), cy + q * np.sin(b), 0.10, 0.028, b + side * 0.9, 1))
        for q in (-1, 1):
            leaves_.append(leaf(cx + q * step * 0.36, 0.5 + side * 0.33, 0.15, 0.04, side * (0.6 if q > 0 else np.pi - 0.6) * -1, 1))
    s.lay(lines(paths, thick), 0.028, 0.012)
    s.lay(shapes(*leaves_), 0.022, 0.022)
    for i in range(turns):
        flower(s, (i + 0.5) * step, 0.5 - (1 if i % 2 else -1) * 0.045)


def rose(s, x, y):
    for r, n, turn in ((0.105, 5, 0.0), (0.066, 5, 0.6), (0.034, 5, 0.2)):
        petals = [leaf(x, y, r, r * 0.42, k * TAU / n + turn) for k in range(n)]
        s.lay(shapes(*petals), 0.022, 0.03)
    s.lay(disc(x, y, 0.018), 0.016, 0.018)


def venus():
    s = Strip()
    scroll(s, 6, rose)
    return s.edge()


def sun():
    """Twenty-four lamps in a day's length, and flames between."""
    s = Strip()
    for i in range(6):
        x = (i + 0.5) / 6 * 4
        rays = []
        for k in range(24):
            a, long = k * TAU / 24, 0.34 if k % 2 == 0 else 0.25
            t = np.linspace(0, 1, 16)
            sway = 0.016 * np.sin(t * TAU) * (k % 2)
            half = 0.021 * (1 - t) ** 0.8
            c, d = np.sin(a), np.cos(a)
            out = 0.13 + t * (long - 0.02)
            rays.append([(x + o * c * 0.93 + (h + w) * d, 0.5 + o * d - (h + w) * c) for o, h, w in zip(out, half, sway)] + [(x + o * c * 0.93 + (-h + w) * d, 0.5 + o * d - (-h + w) * c) for o, h, w in zip(out[::-1], half[::-1], sway[::-1])])
        s.lay(shapes(*rays), 0.026, 0.016)
        s.lay(disc(x, 0.5, 0.125), 0.045, 0.1)
        s.cut(ring(x, 0.5, 0.088, 0.008), 0.01)
        around = np.arctan2(Y - 0.5, wrap(X - x))
        s.cut((np.abs((around / TAU * 16) % 1 - 0.5) < 0.09) & (np.hypot(wrap(X - x), Y - 0.5) < 0.08) & (np.hypot(wrap(X - x), Y - 0.5) > 0.03), 0.008, 1.5)
        s.lay(shapes(leaf(x + 1 / 3, 0.36, 0.28, 0.05, np.pi / 2), leaf(x + 1 / 3, 0.20, 0.10, 0.024, np.pi / 2), leaf(x + 1 / 3, 0.70, 0.10, 0.024, np.pi / 2)), 0.03, 0.03)
    return s.edge()


def mars():
    s = Strip()
    dice = np.random.default_rng(5)
    sparks = [star(x, 0.5 + dice.normal(0, 0.13), dice.uniform(0.010, 0.026), 4, 0.3) for x in dice.uniform(0, 4, 150)]
    s.lay(shapes(*sparks), 0.014, 0.012)
    for i in range(6):
        x = (i + 0.5) / 6 * 4
        q, v = np.abs(wrap(X - x)), np.abs(Y - 0.5)
        inside = np.hypot(np.maximum(np.minimum(q, v) * 0 + q - 0.17, 0), v) < 0.17
        four = (np.hypot(q - 0.12, v) < 0.185) | (np.hypot(q, v - 0.12) < 0.185)
        grown = distance_transform_edt(~four) / H
        s.high = np.where(four, 0, s.high)
        s.gold = np.where(four, 0, s.gold)
        s.lay((grown > 0) & (grown < 0.024), 0.03, 0.012)
        arm = lambda a, b: (b < 0.030 + 0.085 * smooth(a, 0.10, 0.25) ** 1.6) & (a < 0.25)
        s.lay((arm(q, v) | arm(v, q)), 0.034, 0.03)
        s.lay(disc(x, 0.5, 0.048), 0.022, 0.03)
        s.cut(((v < 0.004) | (q < 0.004)) & (np.hypot(q, v) < 0.22) & (np.hypot(q, v) > 0.06), 0.014, 1.5)
    return s.edge()


def jupiter():
    """"Diligite justitiam, qui judicatis terram", as the lights spelled it, between rows of eagle feathers."""
    s = Strip()
    rows = 26
    for y0, way in ((0.075, 1), (0.925, -1)):
        for k in (1, 0):
            feathers = [leaf((i + 0.5 * k) / (rows * 2) * 4, y0 + way * k * 0.05, 0.15 - 0.02 * k, 0.034, way * np.pi / 2) for i in range(rows * 2)]
            s.lay(shapes(*feathers), 0.016, 0.02, over=False)
            s.cut(lines([[((i + 0.5 * k) / (rows * 2) * 4, y0 + way * (k * 0.05 + 0.01)), ((i + 0.5 * k) / (rows * 2) * 4, y0 + way * (k * 0.05 + 0.12))] for i in range(rows * 2)], 0.004), 0.006, 1.0)
    text = "DILIGITE · IVSTITIAM · QVI · IVDICATIS · TERRAM · "
    font = ImageFont.truetype(str(ROOT / "art/fonts/garamond.ttf"), 430)
    long = font.getlength(text)
    made = Image.new("L", (int(long), 640), 0)
    ImageDraw.Draw(made).text((0, 40), text, fill=255, font=font)
    box = made.getbbox()
    made = made.crop((0, box[1], int(long), box[3])).resize((W, int(0.40 * H)), Image.LANCZOS)
    letters = np.zeros((H, W))
    top = int(0.30 * H)
    letters[top:top + made.height] = np.asarray(made) / 255
    s.lay(letters, 0.03, 0.013)
    return s.edge()


def pressed(pose, tall):
    """A sculpted monk pressed flat, as relief: how high each point is, 0 to 1, and where there is anything."""
    import trimesh
    body = trimesh.load(ROOT / f"art/models/finale_figures/d93_{pose}.glb", force="mesh")
    points, _ = trimesh.sample.sample_surface(body, 1_500_000, seed=7)
    size = tall * H / np.ptp(points[:, 1])
    points[:, 1] -= points[:, 1].min()
    wide = int(np.abs(points[:, 0]).max() * size) + 6
    column, row = (points[:, 0] * size + wide).astype(int), (points[:, 1] * size).astype(int) + 4
    deep = np.full((int(tall * H) + 10, wide * 2), -9.0, np.float32)
    np.maximum.at(deep, (row, column), points[:, 2])
    deep = grey_closing(deep, 5)
    there = deep > -8
    high = np.where(there, (deep - np.percentile(points[:, 2], 4)) / np.ptp(points[:, 2]), 0).clip(0, 1)
    whole = gaussian_filter(high, 16) / np.maximum(gaussian_filter(there.astype(np.float32), 16), 0.05)
    return np.where(there, whole * 0.55 + (high - whole) * 1.7, 0), there # The folds stand out more than the body does.


def saturn():
    """The contemplatives, each in a cell of their own. The feet are toward the inner edge."""
    s = Strip()
    n = 12
    one = 4 / n
    q = (X / one) % 1 - 0.5
    across = q * one
    arch = np.where(Y > 0.665, np.hypot(across, Y - 0.665) < 0.135, (np.abs(across) < 0.135) & (Y > 0.13))
    s.lay(~arch & (Y > 0.09) & (Y < 0.91), 0.035, 0.012, 0.0, over=False)
    s.lay((Y > 0.665) & (np.abs(np.hypot(across, Y - 0.665) - 0.144) < 0.0085), 0.016, 0.008)
    s.lay((Y > 0.665) & (np.abs(np.hypot(across, Y - 0.665) - 0.124) < 0.0035), 0.008, 0.004)
    side = np.abs(np.abs(across) - one / 2)
    s.lay((side < 0.013) & (Y > 0.13) & (Y < 0.665), 0.024, 0.013)
    s.cut((side < 0.013) & (np.abs(((Y * 26 + across * 30) % 1) - 0.5) < 0.12) & (Y > 0.18) & (Y < 0.63), 0.007, 1.5)
    s.lay((side < 0.026) & ((np.abs(Y - 0.665) < 0.015) | (np.abs(Y - 0.145) < 0.015)), 0.022, 0.012)
    s.lay((side < 0.019) & (np.abs(Y - 0.640) < 0.008), 0.020, 0.008)
    reliefs = [pressed(pose, 0.52 if pose in ("prayer", "hermit") else 0.60) for pose in ("silent", "reader", "crossed", "lifted", "prayer", "still", "hermit")]
    for i in range(n):
        relief, there = reliefs[(i * 3 + i // 7) % len(reliefs)]
        x = (i + 0.5) * one
        head = np.nonzero(there.any(1))[0].max() / H + 0.150 - 0.045
        middle = np.nonzero(there[int((head - 0.150) * H)])[0].mean() / H - there.shape[1] / 2 / H
        halo = np.hypot(wrap(X - x - middle), Y - head)
        s.lay(halo < 0.062, 0.010, 0.006)
        s.cut(np.abs(halo - 0.053) < 0.0022, 0.006, 1.0)
        rows, columns = np.nonzero(there)
        on = columns + int(x * H) - there.shape[1] // 2
        rows_, on = rows + int(0.150 * H), on % W
        keep = np.abs(on / H - x) < 0.145
        field = np.zeros((H, W), bool)
        field[rows_[keep], on[keep]] = True
        height = np.zeros((H, W), np.float32)
        height[rows_[keep], on[keep]] = relief[rows[keep], columns[keep]]
        rim = np.clip(distance_transform_edt(field) / H / 0.007, 0, 1) ** 0.5
        s.high = np.where(field, 0.012 + rim * (0.014 + 0.075 * height), s.high)
        s.gold = np.where(field, 1, s.gold)
    s.lay(shapes(*[star(i * one, 0.835, 0.034, 8) for i in range(n)]), 0.014, 0.014)
    s.lay(shapes(*[star(i * one + side_ * 0.058, 0.875, 0.013, 4) for i in range(n) for side_ in (-1, 1)]), 0.010, 0.010)
    return s.edge()


def bird(x, y, size, turn, flap):
    """A jackdaw in flight, from above."""
    body = leaf(-0.45, 0, 0.95, 0.10, 0.0)
    parts = [body, [(-0.42, 0.0), (-0.72, 0.13), (-0.66, 0.0), (-0.72, -0.13)], [(0.46, 0.035), (0.60, 0.0), (0.46, -0.035)]]
    wing = [(0.22, 0.03), (0.33, 0.30), (0.20, 0.66), (-0.08, 1.02), (-0.17, 0.90), (-0.07, 0.80), (-0.22, 0.74), (-0.10, 0.64), (-0.25, 0.57), (-0.12, 0.49), (-0.25, 0.40), (-0.15, 0.32), (-0.22, 0.20), (-0.20, 0.03)]
    for side in (-1, 1):
        beat = 1.0 - 0.3 * (flap if side > 0 else 1 - flap)
        parts.append([(a + 0.10 * b * (1 - beat), b * side * beat) for a, b in wing])
    c, d = np.cos(turn), np.sin(turn)
    return [[(x + (a * c - b * d) * size, y + (a * d + b * c) * size) for a, b in part] for part in parts]


def jackdaws():
    s = Strip()
    dice = np.random.default_rng(22)
    s.lay(np.abs(((Y + 0.05 * np.sin(X * TAU * 0.5) + 0.02 * np.sin(X * TAU * 1.75)) / 0.09) % 1 - 0.5) < 0.05, 0.006, 0.004, 0.6) # Lines of wind.
    places, tries = [], 0
    while len(places) < 34 and tries < 4000:
        tries += 1
        x, y, size = dice.uniform(0, 4), dice.uniform(0.17, 0.83), dice.uniform(0.085, 0.15)
        if all(np.hypot(wrap(x - a), y - b) > (size + c) * 0.92 for a, b, c in places):
            places.append((x, y, size))
    for x, y, size in places:
        turn = 0.35 * np.sin(x * TAU * 0.5) + dice.uniform(-0.25, 0.25)
        s.high = np.where(gaussian_filter(shapes(*bird(x, y, size * 1.08, turn, 0.4)), 3, mode="wrap") > 0.2, 0, s.high)
        s.lay(shapes(*bird(x, y, size, turn, dice.uniform(0, 1))), 0.026, 0.02)
    return s.edge()


def scale_():
    """The limb of an astrolabe: degrees, their numbers, and the signs' names."""
    s = Strip()
    ticks = []
    for i in range(120):
        x = i / 30
        ticks.append([(x, 0.10), (x, 0.30 if i % 10 == 0 else 0.22 if i % 5 == 0 else 0.17)])
        if i % 2 == 0:
            ticks.append([(x, 0.90), (x, 0.84)])
    s.lay(lines(ticks, 0.007), 0.014, 0.004)
    s.lay((np.abs(Y - 0.31) < 0.007) | (np.abs(Y - 0.80) < 0.007) | (np.abs(Y - 0.775) < 0.004), 0.014, 0.004)
    font = ImageFont.truetype(str(ROOT / "art/fonts/garamond.ttf"), int(0.30 * H))
    small = ImageFont.truetype(str(ROOT / "art/fonts/garamond.ttf"), int(0.12 * H))
    made, pen = drawing()
    for i, word in enumerate(("LVNA", "MERCVRIVS", "VENVS", "SOL", "MARS", "IVPPITER", "SATVRNVS", "STELLÆ")):
        x = (i + 0.5) / 8 * 4 + 4
        size = ImageFont.truetype(str(ROOT / "art/fonts/garamond.ttf"), int(min(0.30, 0.40 / (font.getlength(word) / font.size) ) * H))
        pen.text((x * H, 0.62 * H), word, fill=255, font=size, anchor="mm")
        pen.text(((i / 8 * 4 + 4) * H, 0.375 * H), "XXX", fill=255, font=small, anchor="mm")
    s.lay(folded(made), 0.016, 0.008)
    s.lay(shapes(*[star(i / 2, 0.62, 0.05, 8) for i in range(8)]), 0.018, 0.02)
    return s.edge()


def tiles():
    """Round tiles, for the roof. They lap toward the inner edge."""
    s = Strip()
    n, rows = 24, 6
    for row in range(-1, rows + 1): # The higher ones lie over the lower.
        y0 = row / rows
        q = ((X / 4 * n + 0.5 * (row % 2)) % 1 - 0.5) * 4 / n
        long = 1 / rows * 1.9
        inside = np.where(Y - y0 > 0.083, (np.abs(q) < 0.081) & (Y < y0 + long), np.hypot(q, Y - y0 - 0.083) < 0.081)
        lift = 0.055 * np.clip(1 - (Y - y0) / long, 0, 1) + 0.028 * np.sqrt(np.maximum(1 - (q / 0.083) ** 2, 0))
        s.high = np.where(inside, lift, s.high)
        s.gold = np.where(inside, 1, s.gold)
    return s


def heaven():
    """Gold stars on lapis, with fine rays from the inner edge."""
    s = Strip()
    dice = np.random.default_rng(3)
    places = []
    while len(places) < 70:
        x, y, r = dice.uniform(0, 4), dice.uniform(0.09, 0.91), dice.choice([0.05, 0.036, 0.024], p=[0.2, 0.35, 0.45])
        if all(np.hypot(wrap(x - a), y - b) > (r + c) * 1.55 for a, b, c in places):
            places.append((x, y, r))
    s.lay(shapes(*[star(x, y, r, 8 if r > 0.03 else 6, 0.36) for x, y, r in places]), 0.016, 0.02)
    dots = [(dice.uniform(0, 4), dice.uniform(0.04, 0.96)) for _ in range(260)]
    s.lay(shapes(*[star(x, y, 0.007, 4, 0.8) for x, y in dots]), 0.006, 0.006)
    return s


def lace():
    """Fine rings that cross, as a watchmaker cuts them."""
    s = Strip()
    for k in range(10):
        wave = 0.5 + 0.36 * np.sin(X / 4 * TAU * 6 + k * TAU / 10)
        slope = np.sqrt(1 + (0.36 * TAU * 6 / 4 * np.cos(X / 4 * TAU * 6 + k * TAU / 10)) ** 2)
        s.lay(np.abs(Y - wave) / slope < 0.0075, 0.010, 0.0075, over=False)
    for i in range(12):
        x = (i + 0.5) / 12 * 4
        s.lay(disc(x, 0.5, 0.03), 0.03, 0.03)
    return s.edge()


LAYERS = [moon, mercury, venus, sun, mars, jupiter, saturn, jackdaws, scale_, tiles, heaven, lace]


def finished(s):
    dice = np.random.default_rng(1)
    high = s.high + gaussian_filter(dice.normal(0, 1, (H, W)), 9, mode="wrap") * 0.010 + gaussian_filter(dice.normal(0, 1, (H, W)), 2.2, mode="wrap") * 0.0009 # The hand that cut it.
    high = gaussian_filter(high, 1.0, mode=("nearest", "wrap"))
    dx = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) * H / 2
    dy = np.gradient(high, axis=0) * H
    wide = np.pad(high, ((64, 64), (0, 0)), mode="edge")
    round_ = gaussian_filter(wide, 26, mode=("nearest", "wrap"))[64:-64] * 0.6 + gaussian_filter(wide, 8, mode=("nearest", "wrap"))[64:-64] * 0.4
    open_ = np.clip(0.80 + (high - round_) * 16, 0.12, 1)
    out = np.stack([np.clip(0.5 - dx * 0.30, 0, 1), np.clip(0.5 - dy * 0.30, 0, 1), open_, gaussian_filter(s.gold, 0.8, mode=("nearest", "wrap"))], -1)
    out = out.reshape(H // 2, 2, W // 2, 2, 4).mean((1, 3))
    return np.round(out * 255).astype(np.uint8)


if __name__ == "__main__":
    folder = ROOT / "art/textures/finale_d93"
    folder.mkdir(parents=True, exist_ok=True)
    rows = [finished(make()) for make in LAYERS]
    Image.fromarray(np.concatenate(rows)).save(folder / "strips.png", optimize=True)
    if "--look" in sys.argv:
        sheet = []
        for row in rows:
            a = row / 255.0
            n = np.stack([(a[..., 0] - 0.5) / 0.3, (a[..., 1] - 0.5) / 0.3, np.ones(a.shape[:2])], -1)
            n /= np.linalg.norm(n, axis=-1, keepdims=True)
            lit = np.clip(n @ (np.array([-0.5, -0.5, 0.7]) / 0.995), 0, 1) * a[..., 2]
            color = np.where(a[..., 3:] > 0.5, [255, 205, 110], [150, 160, 215]) * lit[..., None] * 1.1
            sheet.append(np.clip(color, 0, 255))
        (ROOT / "out").mkdir(exist_ok=True)
        Image.fromarray(np.concatenate(sheet).astype(np.uint8)).save(ROOT / "out/d93_strips.png")
