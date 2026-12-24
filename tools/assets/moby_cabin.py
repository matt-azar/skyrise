#!/usr/bin/env python3
"""Makes the small pictures of the captain's cabin: the log's whale stamps, the tooled leather of the
transom cushions and the painted floorcloth. moby_cabin_chart.py draws the chart.

  tools/assets/moby_cabin.py        Then scripts/generate and compress.py art/textures/moby_cabin
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter

OUT = Path(__file__).resolve().parents[2] / "art/textures/moby_cabin"
dice = np.random.default_rng(54)


def soft(size, s, wrap=True):
    x = gaussian_filter(dice.normal(size=size), s, mode="wrap" if wrap else "nearest")
    return (x - x.mean()) / x.std()


def spline(points, closed=True, n=14):
    p = np.array(points, dtype=float)
    p = np.vstack([p[-1], p, p[:2]]) if closed else np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    t = np.linspace(0, 1, n, endpoint=False)[:, None]
    return np.vstack([0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t ** 2
                             + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3) for i in range(1, len(p) - 2)])


# --- Stamps, cut from wood and inked by thumb. Each is drawn in x from -1 to 1, y down.
CELL, K = 256, 4
TAIL = [(0.74, -0.02), (0.88, -0.2), (1.02, -0.27), (0.985, -0.1), (1.0, 0.1), (0.88, 0.07), (0.74, 0.08)]


class Stamp:
    def __init__(self, scale=0.43, middle=(0.5, 0.56)):
        self.sheet = Image.new("L", (CELL * K, CELL * K), 0)
        self.draw = ImageDraw.Draw(self.sheet)
        self.scale, self.middle = scale * CELL * K, (middle[0] * CELL * K, middle[1] * CELL * K)

    def to(self, points): return [(self.middle[0] + x * self.scale, self.middle[1] + y * self.scale) for x, y in points]
    def fill(self, points, ink=255, smooth=True): self.draw.polygon(self.to(spline(points) if smooth else points), fill=ink)

    def cut(self, points, wide=0.02, ink=0, smooth=True):
        self.draw.line(self.to(spline(points, False) if smooth and len(points) > 2 else points), fill=ink, width=max(1, round(wide * self.scale)), joint="curve")

    def eye(self, x, y, r=0.018): self.draw.ellipse(self.to([(x - r, y - r)]) + self.to([(x + r, y + r)]), fill=0)

    def spout(self, x, y, lean=-1.0, high=0.3):
        for k in (-0.5, 0.0, 0.5, 1.0):
            self.cut([(x + lean * (0.04 + 0.11 * k + 0.1) * f, y - high * math.sin(f * 2.3)) for f in np.linspace(0, 1, 8)], 0.02, 255)


def sperm(s, white=False):
    body = [(-0.99, 0.06), (-1.0, -0.14), (-0.93, -0.25), (-0.6, -0.28), (-0.38, -0.245), (0.0, -0.25), (0.2, -0.29), (0.3, -0.22), (0.45, -0.17), (0.74, -0.05), (0.74, 0.05), (0.45, 0.1), (0.1, 0.17), (-0.3, 0.2), (-0.62, 0.165), (-0.86, 0.1)]
    s.fill(body)
    s.fill(TAIL)
    s.cut([(-0.97, 0.075), (-0.8, 0.055), (-0.55, 0.09)], 0.022)
    s.cut([(-0.9, 0.125), (-0.78, 0.145), (-0.52, 0.13)], 0.03, 255)
    s.fill([(-0.36, 0.1), (-0.2, 0.13), (-0.14, 0.27), (-0.3, 0.24)])
    s.cut([(-0.36, 0.11), (-0.2, 0.13), (-0.14, 0.27)], 0.014)
    s.eye(-0.52, 0.01)
    for k in range(5):
        s.cut([(0.0 + 0.12 * k, -0.17 + 0.02 * k), (0.06 + 0.12 * k, -0.13 + 0.02 * k), (0.13 + 0.12 * k, -0.135 + 0.025 * k)], 0.011)
    if white: # Only his outline is inked, with his wrinkled brow and the irons he carries
        whole = Image.new("L", s.sheet.size, 0)
        draw = ImageDraw.Draw(whole)
        for part in (body, TAIL, [(-0.36, 0.1), (-0.2, 0.13), (-0.14, 0.27), (-0.3, 0.24)]):
            draw.polygon(s.to(spline(part)), fill=255)
        s.sheet.paste(ImageChops.subtract(whole, whole.filter(ImageFilter.MinFilter(17))))
        s.cut([(-0.97, 0.075), (-0.8, 0.055), (-0.55, 0.09)], 0.022, 255)
        s.draw.ellipse(s.to([(-0.54, -0.01)]) + s.to([(-0.505, 0.025)]), fill=255)
        for k in range(5):
            s.cut([(-0.94 + 0.05 * k, -0.15 + 0.03 * k), (-0.84 + 0.05 * k, -0.18 + 0.03 * k), (-0.72 + 0.04 * k, -0.15 + 0.035 * k)], 0.012, 255)
        for x, lean in ((0.02, 0.1), (0.1, 0.02), (0.16, 0.13)):
            s.cut([(x, -0.2), (x + lean, -0.4)], 0.016, 255)
    s.spout(-0.93, -0.25)


def right(s):
    s.fill([(-0.96, 0.1), (-0.93, -0.12), (-0.7, -0.27), (-0.35, -0.25), (0.05, -0.31), (0.4, -0.22), (0.74, -0.05), (0.74, 0.05), (0.4, 0.17), (0.0, 0.27), (-0.5, 0.27), (-0.85, 0.22)])
    s.fill(TAIL)
    s.cut([(-0.97, 0.02), (-0.8, -0.13), (-0.6, -0.06), (-0.5, 0.12)], 0.035) # The bowed mouth
    for k in range(6):
        s.cut([(-0.88 + k * 0.06, -0.06 + 0.02 * abs(k - 3)), (-0.86 + k * 0.06, 0.1)], 0.012)
    s.eye(-0.44, 0.1)
    s.fill([(-0.3, 0.17), (-0.1, 0.2), (-0.04, 0.38), (-0.24, 0.34)])
    s.cut([(-0.3, 0.17), (-0.1, 0.2), (-0.04, 0.38)], 0.014)
    s.spout(-0.6, -0.27, -0.6)
    s.spout(-0.58, -0.27, 0.9)


def humpback(s):
    s.fill([(-0.97, 0.02), (-0.75, -0.13), (-0.35, -0.2), (0.0, -0.27), (0.16, -0.34), (0.26, -0.25), (0.5, -0.14), (0.74, -0.05), (0.74, 0.05), (0.4, 0.1), (0.0, 0.22), (-0.4, 0.25), (-0.8, 0.15)])
    s.fill(TAIL)
    for k in range(6):
        s.cut([(-0.86 + 0.02 * k, 0.09 + 0.022 * k), (-0.5, 0.115 + 0.026 * k), (-0.12, 0.1 + 0.022 * k)], 0.01)
    s.cut([(-0.95, 0.03), (-0.6, 0.03), (-0.46, 0.07)], 0.018)
    s.eye(-0.44, 0.02)
    s.fill([(-0.34, 0.1), (-0.1, 0.18), (0.13, 0.46), (0.02, 0.45), (-0.2, 0.32)]) # The long arm
    s.cut([(-0.34, 0.1), (-0.1, 0.18), (0.13, 0.46)], 0.014)
    s.spout(-0.42, -0.19, -0.4)


def finback(s):
    s.fill([(-1.0, 0.0), (-0.8, -0.09), (-0.4, -0.14), (0.1, -0.14), (0.36, -0.12), (0.44, -0.24), (0.5, -0.1), (0.76, -0.03), (0.76, 0.04), (0.3, 0.09), (-0.3, 0.13), (-0.8, 0.08)])
    s.fill(TAIL)
    for k in range(4):
        s.cut([(-0.9 + 0.03 * k, 0.035 + 0.02 * k), (-0.5, 0.05 + 0.022 * k), (-0.1, 0.045 + 0.018 * k)], 0.009)
    s.eye(-0.58, -0.02, 0.014)
    s.fill([(-0.42, 0.08), (-0.28, 0.1), (-0.2, 0.2), (-0.34, 0.17)])
    s.spout(-0.55, -0.13, -0.15, 0.42)


def narwhal(s):
    s.fill([(-0.56, 0.02), (-0.52, -0.12), (-0.36, -0.2), (0.0, -0.21), (0.4, -0.15), (0.74, -0.04), (0.74, 0.05), (0.4, 0.13), (0.0, 0.19), (-0.4, 0.15)])
    s.fill(TAIL)
    s.cut([(-0.54, -0.01), (-1.06, -0.2)], 0.034, 255)
    for k in range(9):
        x = -0.6 - k * 0.05
        s.cut([(x, 0.005 - (k + 1) * 0.0183), (x - 0.02, -0.045 - (k + 1) * 0.0183)], 0.009)
    for _ in range(60):
        a, r = dice.uniform(-0.35, 0.65), dice.uniform(-0.13, 0.05)
        s.eye(a, r, dice.uniform(0.006, 0.014))
    s.eye(-0.42, 0.0, 0.02)
    s.fill([(-0.24, 0.11), (-0.12, 0.13), (-0.08, 0.24), (-0.2, 0.22)])


def small_ones(s):
    base = [(-0.5, 0.03), (-0.5, -0.09), (-0.42, -0.16), (-0.2, -0.15), (-0.04, -0.15), (0.03, -0.29), (0.1, -0.13), (0.34, -0.04), (0.34, 0.03), (0.1, 0.07), (-0.2, 0.1), (-0.42, 0.08)]
    for dx, dy, k in ((-0.42, -0.16, 1.0), (0.5, 0.02, 1.0), (-0.25, 0.32, 0.9)):
        s.fill([(x * k + dx, y * k + dy) for x, y in base])
        s.fill([((x - 0.74) * 0.75 * k + 0.33 * k + dx, y * 0.75 * k + dy) for x, y in TAIL])
        s.eye(-0.4 * k + dx, -0.03 * k + dy, 0.012)
        s.cut([(-0.49 * k + dx, 0.03 * k + dy), (-0.38 * k + dx, 0.035 * k + dy)], 0.012)


def flukes(s):
    half = [(0.0, 0.42), (0.075, 0.4), (0.06, 0.1), (0.1, -0.1), (0.24, -0.24), (0.5, -0.36), (0.86, -0.42), (0.7, -0.52), (0.4, -0.55), (0.14, -0.49), (0.03, -0.4), (0.0, -0.36)]
    s.fill(half + [(-x, y) for x, y in half[::-1]], smooth=False)
    for side in (-1, 1):
        s.cut([(side * 0.03, -0.1), (side * 0.12, -0.3), (side * 0.36, -0.42)], 0.014)
        s.cut([(side * 0.05, 0.0), (side * 0.2, -0.27), (side * 0.52, -0.42)], 0.01)
    for k in range(3): # The water he left by
        w = 0.62 + 0.18 * k
        s.cut([(-w, 0.44 + 0.08 * k), (-w / 2, 0.4 + 0.08 * k), (0, 0.45 + 0.08 * k), (w / 2, 0.4 + 0.08 * k), (w, 0.44 + 0.08 * k)], 0.022, 255)


def bones(s):
    s.fill([(-1.0, -0.02), (-0.84, -0.06), (-0.62, -0.22), (-0.44, -0.24), (-0.4, -0.05), (-0.5, 0.0), (-0.8, 0.01)])
    s.cut([(-0.98, 0.06), (-0.7, 0.09), (-0.44, 0.02)], 0.03, 255)
    s.eye(-0.5, -0.07, 0.03)
    for k in range(11):
        s.cut([(-0.95 + k * 0.04, 0.055), (-0.95 + k * 0.04, 0.02)], 0.012, 255)
    for k in range(26):
        x = -0.36 + k * 0.05
        size = 0.03 * (1 - k / 34)
        s.fill([(x - 0.017, -0.12 - size), (x + 0.017, -0.12 - size), (x + 0.017, -0.12 + size), (x - 0.017, -0.12 + size)], smooth=False)
        s.cut([(x, -0.13), (x + 0.02, -0.13 - 0.1 * (1 - k / 30))], 0.014, 255)
    for k in range(10):
        x = -0.32 + k * 0.066
        deep = 0.34 * math.sin(0.65 + k * 0.23)
        s.cut([(x, -0.1), (x - 0.05, 0.02), (x + 0.01, -0.1 + deep), (x + 0.05, -0.08 + deep)], 0.018, 255)
    s.cut([(-0.33, 0.02), (-0.3, 0.16), (-0.2, 0.28)], 0.03, 255)


def cod(s):
    s.fill([(-0.86, 0.02), (-0.6, -0.17), (-0.2, -0.23), (0.3, -0.1), (0.62, -0.03), (0.62, 0.05), (0.3, 0.11), (-0.2, 0.21), (-0.62, 0.18)])
    s.fill([(0.58, 0.0), (0.86, -0.21), (0.8, 0.01), (0.86, 0.23)], smooth=False)
    for points in ([(-0.42, -0.19), (-0.24, -0.37), (-0.1, -0.21)], [(-0.04, -0.2), (0.14, -0.32), (0.24, -0.11)], [(0.3, -0.12), (0.46, -0.2), (0.54, -0.03)], [(0.0, 0.17), (0.12, 0.29), (0.22, 0.1)], [(-0.5, 0.16), (-0.42, 0.32), (-0.3, 0.18)]):
        s.fill(points, smooth=False)
    s.cut([(-0.48, -0.15), (-0.42, 0.0), (-0.5, 0.15)], 0.022)
    s.cut([(-0.42, -0.06), (-0.1, -0.11), (0.6, 0.01)], 0.014)
    s.cut([(-0.76, 0.12), (-0.79, 0.23)], 0.022, 255)
    s.eye(-0.64, -0.04, 0.026)
    for _ in range(40):
        s.eye(dice.uniform(-0.38, 0.35), dice.uniform(-0.1, 0.1), 0.007)


def stamps():
    cells = [sperm, right, humpback, finback, narwhal, small_ones, flukes, bones, cod, lambda s: sperm(s, True)]
    ink = np.zeros((CELL * 2, CELL * 5), dtype=np.float32)
    for i, cut in enumerate(cells):
        s = Stamp()
        cut(s)
        cell = np.asarray(s.sheet.resize((CELL, CELL), Image.LANCZOS), dtype=np.float32) / 255
        ragged = gaussian_filter(cell, 0.8) + 0.1 * soft((CELL, CELL), 1.2)
        cell = np.clip((ragged - 0.42) * 5, 0, 1)
        thin = 0.86 + 0.13 * soft((CELL, CELL), 9) - 0.75 * (soft((CELL, CELL), 1.1) > 2.0) # Where the ink didn't take
        ink[i // 5 * CELL:(i // 5 + 1) * CELL, i % 5 * CELL:(i % 5 + 1) * CELL] = cell * np.clip(thin, 0.1, 1)
    out = np.zeros((*ink.shape, 4), dtype=np.uint8)
    out[..., :3] = 255 # Tinted where it is drawn
    out[..., 3] = np.clip(ink * 255, 0, 255)
    Image.fromarray(out).save(OUT / "stamps.png")


def normal(rise, deep):
    dx = (np.roll(rise, -1, 1) - np.roll(rise, 1, 1)) * deep
    dy = (np.roll(rise, -1, 0) - np.roll(rise, 1, 0)) * deep
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    return ((n / np.linalg.norm(n, axis=-1, keepdims=True) * 0.5 + 0.5) * 255).astype(np.uint8)


def leather():
    """Dark red leather with ropework diamonds, and in each an anchor or a fluke, pressed in by hand."""
    n = 512
    big = Image.new("L", (n * 3, n * 3), 0)
    draw = ImageDraw.Draw(big)
    step = 256
    for i in range(-1, 7):
        for j in range(-1, 14):
            cx, cy = i * step + (step / 2 if j % 2 else 0), j * step / 2
            for a, b in (((0, -1), (1, 0)), ((1, 0), (0, 1))):
                for off, dark in ((0, 255), (9, 150)):
                    p = [(cx + a[0] * (step / 2 - off), cy + a[1] * (step / 2 - off)), (cx + b[0] * (step / 2 - off), cy + b[1] * (step / 2 - off))]
                    draw.line(p, fill=dark, width=4 if off == 0 else 2)
            draw.ellipse([cx - 9, cy - step / 2 - 9, cx + 9, cy - step / 2 + 9], outline=255, width=3)
            if j % 2:
                tail = [(0, 34), (6, 10), (22, -10), (52, -26), (40, -36), (12, -32), (0, -22), (-12, -32), (-40, -36), (-52, -26), (-22, -10), (-6, 10)]
                draw.polygon([(cx + x, cy + y) for x, y in tail], fill=205)
            else:
                draw.line([(cx, cy - 32), (cx, cy + 32)], fill=230, width=6)
                draw.line([(cx - 17, cy - 18), (cx + 17, cy - 18)], fill=230, width=5)
                draw.ellipse([cx - 8, cy - 46, cx + 8, cy - 30], outline=230, width=4)
                draw.arc([cx - 30, cy - 26, cx + 30, cy + 34], 20, 160, fill=230, width=6)
    press = np.asarray(big, dtype=np.float32)[n:2 * n, n:2 * n] / 255
    press = gaussian_filter(press, 1.3, mode="wrap")
    grain = 0.5 * soft((n, n), 1.0) + 0.5 * soft((n, n), 2.4)
    wear = np.clip(0.4 + 0.16 * soft((n, n), 40) + 0.1 * soft((n, n), 12), 0, 1)
    color = np.array([74, 34, 26], dtype=np.float32) * (1 + 0.05 * grain[..., None]) * (0.78 + 0.5 * wear[..., None])
    color = color + wear[..., None] ** 2 * np.array([30, 20, 12])
    color *= (1 - 0.62 * press)[..., None]
    Image.fromarray(np.clip(color, 0, 255).astype(np.uint8)).save(OUT / "leather_color.jpg", quality=88)
    Image.fromarray(normal(-press * 3 + grain * 0.16, 0.8)).save(OUT / "leather_normal.jpg", quality=90)


def floorcloth():
    """Sailcloth painted in squares, black and bone, walked nearly back to sailcloth."""
    n = 1024
    y, x = np.mgrid[0:n, 0:n]
    u, v = (x + y) % 512, (x - y) % 512
    dark = ((u < 256) ^ (v < 256)).astype(np.float32)
    dark = gaussian_filter(dark, 1.5, mode="wrap")
    weave = 0.5 + 0.25 * (np.sin(x * math.pi / 2.0) + np.sin(y * math.pi / 2.0))
    worn = np.clip(0.36 + 0.3 * soft((n, n), 60) + 0.14 * soft((n, n), 9) + 0.1 * soft((n, n), 1.5), 0, 1)
    crazing = np.clip(1 - np.abs(soft((n, n), 7)) * 22, 0, 1) * 0.35
    paint = dark[..., None] * np.array([43, 40, 38]) + (1 - dark)[..., None] * np.array([176, 163, 132])
    cloth = np.array([139, 122, 92]) * (0.86 + 0.2 * weave[..., None])
    keep = np.clip(1.25 - worn - crazing, 0, 1)[..., None]
    color = (paint * keep + cloth * (1 - keep)) * (1 + 0.05 * soft((n, n), 25)[..., None])
    Image.fromarray(np.clip(color, 0, 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(OUT / "floorcloth.jpg", quality=86)


OUT.mkdir(parents=True, exist_ok=True)
stamps()
leather()
floorcloth()
