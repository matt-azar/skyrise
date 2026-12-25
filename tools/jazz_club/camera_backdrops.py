#!/usr/bin/env python3
"""Paints the three backdrops of the camera girl's studio into art/textures/jazz_camera/.

  tools/jazz_club/camera_backdrops.py

They are scene painter's work for black and white portraits: few colors, big soft shapes, visible
brushwork, and cracks where the cloth has been rolled.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates

OUT = Path(__file__).resolve().parents[2] / "art/textures/jazz_camera"
W, H, S = 1088, 1024, 2
dice = np.random.default_rng(1947)


def noise(scale, w=W, h=H, stretch=1.0):
    n = gaussian_filter(dice.standard_normal((h, w)), (scale, scale * stretch), mode="wrap")
    return n / np.abs(n).max()


def clouds(octaves=(90, 40, 18, 8), stretch=2.0):
    total = sum(noise(s, stretch=stretch) * 0.55 ** i for i, s in enumerate(octaves))
    return total / np.abs(total).max()


def col(text):
    return np.array([int(text[i:i + 2], 16) for i in (0, 2, 4)], float)


def blend(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]


def gradient(stops):
    y = np.linspace(0, 1, H)
    c = np.stack([np.interp(y, [s[0] for s in stops], [col(s[1])[i] for s in stops]) for i in range(3)], 1)
    return np.repeat(c[:, None], W, 1)


def layer(draw):
    """A mask from drawing white on black at twice the size."""
    im = Image.new("L", (W * S, H * S), 0)
    draw(ImageDraw.Draw(im), S)
    return np.asarray(im.resize((W, H), Image.LANCZOS), float) / 255


def paint(im):
    """Brushwork, uneven edges and the wear of the roller."""
    y, x = np.mgrid[0:H, 0:W].astype(float)
    wobble = [y + noise(6) * 2.6 + noise(2) * 1.2, x + noise(6) * 2.6 + noise(2) * 1.2]
    im = np.stack([map_coordinates(im[..., i], wobble, order=1, mode="nearest") for i in range(3)], -1)
    strokes = gaussian_filter(dice.standard_normal((H, W)), (1.1, 13)) * 26 + gaussian_filter(dice.standard_normal((H, W)), (9, 1.4)) * 14
    weave = np.sin(x * 2.2) * np.sin(y * 2.2) * 1.6
    im = im + strokes[..., None] + weave[..., None]
    for _ in range(26): # Cracks across, where it was rolled.
        at = dice.integers(20, H - 20)
        line = np.exp(-((y - at - noise(30, stretch=3) * 5) / 0.8) ** 2) * (noise(14, stretch=5) > 0.12)
        im = im + (line * 26)[..., None]
    edge = np.clip(np.minimum(np.minimum(x, W - x) / 90, np.minimum(y + 40, H - y) / 90), 0, 1)
    im = im * (0.8 + 0.2 * edge[..., None])
    return np.clip(im, 0, 255)


def save(name, im):
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(paint(im).astype("u1")).save(OUT / f"backdrop_{name}.jpg", quality=88)


def bank(im, base, height, light, dark, seed_scale=60):
    """A bank of round clouds that stands on the bottom edge."""
    x = np.arange(W)
    top = np.zeros(W)
    puffs = [(dice.uniform(-60, W + 60), dice.uniform(0.35, 1.0)) for _ in range(30)]
    y, xx = np.mgrid[0:H, 0:W].astype(float)
    puffs.sort(key=lambda p: -p[1])
    for cx, size in puffs:
        r = 55 + 85 * size
        cy = base - height * size + r * 0.2
        d = np.hypot((xx - cx) / 1.25, y - cy) / r
        inside = np.clip((1 - d) / 0.05, 0, 1) + (y > cy) * np.clip((1.0 - np.abs(xx - cx) / (r * 1.25)) / 0.05, 0, 1)
        inside = np.clip(inside, 0, 1)
        shade = np.clip(1.1 - np.hypot((xx - cx + r * 0.35) / 1.25, y - cy + r * 0.45) / (r * 1.5), 0, 1)
        im = blend(im, dark * (1 - shade[..., None]) + light * shade[..., None], inside * 0.92)
    return im


def moon():
    im = gradient([(0, "141c3c"), (0.45, "2b3a66"), (0.8, "5d6c92"), (1, "8a93a8")])
    im = im + (clouds()[..., None] * 16)
    y, x = np.mgrid[0:H, 0:W].astype(float)
    for _ in range(130):
        sx, sy, r = dice.uniform(0, W), dice.uniform(0, H * 0.62), dice.uniform(0.8, 2.3)
        g = np.exp(-(((x - sx) / r) ** 2 + ((y - sy) / r) ** 2))
        im = im + g[..., None] * np.array([190, 180, 150])
    for sx, sy, r in ((190, 170, 26), (860, 120, 34), (930, 400, 22), (380, 90, 20), (640, 250, 17)): # Big painted stars.
        def star(d, k):
            pts = []
            for i in range(8):
                a, q = np.pi * i / 4 - np.pi / 2, r if i % 2 == 0 else r * 0.24
                pts.append(((sx + np.cos(a) * q) * k, (sy + np.sin(a) * q) * k))
            d.polygon(pts, fill=255)
        im = blend(im, col("efe3bd"), layer(star))
        im = im + (np.exp(-(((x - sx) ** 2 + (y - sy) ** 2) / (r * 1.6) ** 2)) * 38)[..., None]
    im = bank(im, 900, 210, col("8f9bbb"), col("4a5880"))
    im = bank(im, 1010, 190, col("d5d3cf"), col("6f7ca0"))
    im = bank(im, 1110, 170, col("f0e9da"), col("98a0b6"))
    save("moon", im)


def skyline():
    im = gradient([(0, "10162e"), (0.4, "28325a"), (0.7, "7a5f78"), (0.86, "c98a70"), (1, "d9a585")])
    im = im + (clouds(stretch=4)[..., None] * np.array([26, 20, 18]))
    y, x = np.mgrid[0:H, 0:W].astype(float)
    disc = np.clip((62 - np.hypot(x - 800, y - 210)) / 1.5, 0, 1)
    im = im + (np.exp(-((x - 800) ** 2 + (y - 210) ** 2) / 170 ** 2) * 42)[..., None]
    im = blend(im, col("efe0b8") + noise(20)[..., None] * 14, disc)
    for depth, (tint, low, n, tall) in enumerate((("5c5674", 800, 26, 300), ("333a62", 860, 20, 380), ("161c38", 930, 15, 330))):
        blocks, lights = [], []
        at = -30.0
        while at < W + 20:
            w = dice.uniform(38, 92) * (1 + 0.2 * depth)
            h = tall * dice.uniform(0.35, 1.0)
            blocks.append((at, w, h))
            at += w * dice.uniform(0.8, 1.05)
        def towers(d, k):
            for a, w, h in blocks:
                steps = [(1.0, 0.72), (0.74, 0.88), (0.46, 1.0)] if h > tall * 0.62 else [(1.0, 1.0)]
                for wide, up in steps:
                    d.rectangle([(a + w * (1 - wide) / 2) * k, (low - h * up) * k, (a + w * (1 + wide) / 2) * k, H * k], fill=255)
                if h > tall * 0.8: # A spire.
                    d.polygon([((a + w * 0.36) * k, (low - h) * k), ((a + w * 0.64) * k, (low - h) * k), ((a + w * 0.5) * k, (low - h * 1.22) * k)], fill=255)
                elif h < tall * 0.55 and depth == 2: # A water tank.
                    d.rectangle([(a + w * 0.3) * k, (low - h - 34) * k, (a + w * 0.62) * k, (low - h - 12) * k], fill=255)
                    d.polygon([((a + w * 0.27) * k, (low - h - 34) * k), ((a + w * 0.65) * k, (low - h - 34) * k), ((a + w * 0.46) * k, (low - h - 50) * k)], fill=255)
                    for leg in (0.33, 0.58):
                        d.line([(a + w * leg) * k, (low - h - 12) * k, (a + w * leg) * k, (low - h) * k], fill=255, width=2 * k)
        im = blend(im, col(tint) + noise(40)[..., None] * 10, layer(towers))
        for a, w, h in blocks:
            for row in np.arange(low - h * 0.7 + 12, H - 10, 15 + depth * 2):
                for c in np.arange(a + w * 0.2, a + w * 0.82, 10 + depth * 2):
                    if dice.random() < 0.2 + 0.05 * depth and 2 < c < W - 8:
                        lights.append((c, row))
        def windows(d, k):
            for c, r in lights:
                d.rectangle([c * k, r * k, (c + 3.6 + depth) * k, (r + 6 + depth) * k], fill=int(dice.uniform(110, 255)))
        im = blend(im, col(("c99f7c", "e2b87c", "f3d592")[depth]), layer(windows))
    def wall(d, k): # A terrace to lean on.
        d.rectangle([0, 965 * k, W * k, H * k], fill=255)
        for i in range(30):
            d.rectangle([(i * 38 + 8) * k, 905 * k, (i * 38 + 22) * k, 966 * k], fill=255)
        d.rectangle([0, 886 * k, W * k, 908 * k], fill=255)
    im = blend(im, col("cbbd9c") * np.linspace(1.1, 0.6, H)[:, None, None] + noise(25)[..., None] * 12, layer(wall))
    save("skyline", im)


def palms():
    im = gradient([(0, "2a4258"), (0.4, "577a84"), (0.62, "b8b79a"), (0.7, "d8c3a0"), (0.705, "4a7480"), (0.82, "6f979a"), (1, "9fb0a4")])
    im = im + clouds(stretch=5)[..., None] * 15
    y, x = np.mgrid[0:H, 0:W].astype(float)
    im = im + (np.exp(-((x - 330) ** 2 / 180 ** 2 + (y - 640) ** 2 / 90 ** 2)) * 46)[..., None]
    glitter = np.exp(-((x - 330) / (30 + np.clip(y - 720, 0, 999) * 0.35)) ** 2) * (noise(2.2, stretch=7) > 0.12) * (y > 722) * (y < 850)
    im = im + (gaussian_filter(glitter, 0.8) * 85)[..., None]
    def hills(d, k):
        pts = [(0, 722)] + [(px, 722 - 46 * max(0, np.sin(px / 210 + 0.4)) - 24 * max(0, np.sin(px / 90))) for px in range(0, W + 20, 16)] + [(W, 722)]
        d.polygon([(a * k, c * k) for a, c in pts], fill=255)
    im = blend(im, col("6f8a8c"), layer(hills) * 0.85)
    for bx, by, tx, ty, size, tone in ((900, 1000, 800, 250, 1.15, "1f3634"), (1010, 1000, 1010, 380, 0.95, "2c4a44"), (120, 1000, 190, 420, 1.0, "2a4640")):
        def trunk(d, k):
            for i in range(120):
                t = i / 119
                px = bx + (tx - bx) * t ** 1.6
                py = by + (ty - by) * t
                r = (13 - 6 * t) * size * (1 + 0.12 * ((i // 4) % 2))
                d.ellipse([(px - r) * k, (py - r * 0.6) * k, (px + r) * k, (py + r * 0.6) * k], fill=255)
        im = blend(im, col("6b5a48") * 0.8 + noise(8)[..., None] * 14, layer(trunk))
        for f in range(13):
            a = -np.pi / 2 + (f - 6) * 0.37 + dice.uniform(-0.1, 0.1)
            def frond(d, k):
                for i in range(64):
                    t = i / 63
                    long = 215 * size
                    px = tx + np.cos(a) * long * t
                    py = ty + np.sin(a) * long * t * 0.8 + 190 * size * t ** 2.1
                    for side in (-1, 1):
                        reach = 62 * size * np.sin(np.pi * min(t * 0.92 + 0.06, 1)) ** 0.7
                        slope = a + side * (1.05 - 0.35 * t)
                        ex, ey = px + np.cos(slope) * reach, py + np.sin(slope) * reach * 0.8 + reach * 0.62
                        d.line([px * k, py * k, ex * k, ey * k], fill=255, width=max(int(3.2 * k * size), 1))
            shade = 0.85 + 0.75 * (f % 3) / 2
            im = blend(im, col(tone) * shade, layer(frond))
    def terrace(d, k): # A balustrade and a stone floor.
        d.rectangle([0, 958 * k, W * k, H * k], fill=255)
        d.rectangle([0, 846 * k, W * k, 866 * k], fill=255)
        for i in range(20):
            c = i * 58 + 14
            for t in range(24):
                r = 6 + 9 * np.sin(np.pi * min(max(t / 23 * 1.25 - 0.2, 0), 1)) ** 1.5
                yy = 866 + t * 4
                d.ellipse([(c - r) * k, (yy - 3) * k, (c + r) * k, (yy + 4) * k], fill=255)
    m = layer(terrace)
    im = blend(im, col("d9cfb4") * (0.72 + 0.35 * np.clip(np.sin(x / 58 * 2 * np.pi - 1.2), 0, 1) * (y < 958) * (y > 866) + 0.2 * (y <= 866))[..., None], m)
    im = blend(im, col("b5a88a") * 0.7, layer(lambda d, k: [d.line([(W / 2 + (i - 12) * 60) * k, 958 * k, (W / 2 + (i - 12) * 150) * k, H * k], fill=160, width=2 * k) for i in range(25)]))
    save("palms", im)


moon()
skyline()
palms()
