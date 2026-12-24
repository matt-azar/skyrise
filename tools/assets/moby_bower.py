#!/usr/bin/env python3
"""Paints the pictures of the bower, the nursery and the white room into art/textures/moby_bower/.

  tools/assets/moby_bower.py && tools/assets/compress.py art/textures/moby_bower

thicket  the leaves on the bower's walls, 8 by 5.5 m, repeating sideways
roof     the leaves overhead, 4 m square: red is the leaf's shade, green the open sky behind
dapple   the light that comes through them, 4 m square
carpet   the woven ground, 4 m square
annals   eight panels of invented carvings for the vertebrae
armada   the outer circles of whales, seen from the side, repeating
shadows  what the things in the white room throw instead of their own shadows
band     the words around the pool
Needs numpy, scipy and Pillow.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/moby_bower"
rng = np.random.default_rng(1851)


def leaf(kind, at, size, turn):
    """The outline of a leaf and its midrib."""
    if kind == "heart":
        t = np.linspace(0, 1, 9)
        w = 0.42 * np.sin(np.pi * t ** 0.62) * (1 - 0.35 * t)
    elif kind == "blade":
        t = np.linspace(0, 1, 7)
        w = 0.10 * np.sin(np.pi * t ** 0.7)
    else:
        t = np.linspace(0, 1, 10)
        w = 0.20 * np.sin(np.pi * t ** 0.75)
    bend = 0.18 * (t ** 2) * rng.uniform(-1, 1)
    pts = np.concatenate([np.stack([t, w + bend], -1), np.stack([t, -w + bend], -1)[::-1]])
    c, s = math.cos(turn), math.sin(turn)
    m = np.array([[c, -s], [s, c]])
    return (pts * size) @ m.T + at, (np.stack([t, bend], -1) * size) @ m.T + at


def scatter(draw, size, count, long, color, kinds, down=0.8, ribs=True, both=False, low=0, high=None):
    w, h = size
    for _ in range(count):
        at = np.array([rng.uniform(0, w), rng.uniform(low, high or h)])
        kind = kinds[rng.integers(len(kinds))]
        turn = rng.normal(math.pi / 2, down) if down < 3 else rng.uniform(0, 2 * math.pi)
        c = np.array(color) * rng.uniform(0.65, 1.35)
        body, rib = leaf(kind, at, long * rng.uniform(0.6, 1.3), turn)
        for dx in (-w, 0, w):
            for dy in (-h, 0, h) if both else (0,):
                move = np.array([dx, dy])
                q = body + move
                if q[:, 0].max() < 0 or q[:, 0].min() > w or q[:, 1].max() < 0 or q[:, 1].min() > h:
                    continue
                draw.polygon([tuple(p) for p in q], fill=tuple(int(min(255, v)) for v in c))
                half = len(q) // 2
                draw.polygon([tuple(p) for p in np.concatenate([rib + move, q[half:]])], fill=tuple(int(min(255, v * 0.8)) for v in c))
                if ribs:
                    draw.line([tuple(p) for p in rib + move], fill=tuple(int(min(255, v * 1.35)) for v in c), width=max(1, int(long / 40)))


def thicket():
    w, h = 2048, 1408
    im = Image.new("RGB", (w, h), (5, 9, 5))
    d = ImageDraw.Draw(im)
    for count, long, tone, blur in ((260, 210, (10, 19, 9), 5), (330, 190, (17, 32, 13), 3), (380, 170, (29, 50, 18), 1.6), (330, 150, (44, 72, 24), 0.8), (210, 130, (64, 98, 32), 0.4)):
        scatter(d, (w, h), count, long, tone, ["heart", "broad", "blade", "blade"], 0.75)
        im = im.filter(ImageFilter.GaussianBlur(blur))
        d = ImageDraw.Draw(im)
    a = np.asarray(im, float)
    y = np.linspace(0, 1, h)[:, None, None]
    a = a * (1.15 - 0.55 * y) # Darker near the ground
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).resize((1024, 704), Image.LANCZOS).save(OUT / "thicket.jpg", quality=88)


def roof():
    n = 2048
    im = Image.new("RGB", (n, n), (0, 255, 0))
    for count, long, tone, open_ in ((300, 300, 60, 0), (230, 260, 100, 0), (140, 230, 160, 0)):
        layer = Image.new("RGB", (n, n), (0, 255, 0))
        d = ImageDraw.Draw(layer)
        for _ in range(count // 5):
            at = np.array([rng.uniform(0, n), rng.uniform(0, n)])
            if math.hypot(at[0] % (n / 2) - n / 4, at[1] % (n / 2) - n / 4) < 150:
                continue
            spread = rng.uniform(0, 6.28)
            for k in range(9): # A frond: blades along a rib
                body, rib = leaf("blade", at, long * rng.uniform(0.9, 1.3), spread + k * 0.7)
                c = tone * rng.uniform(0.7, 1.3)
                for dx in (-n, 0, n):
                    for dy in (-n, 0, n):
                        q = body + (dx, dy)
                        d.polygon([tuple(p) for p in q], fill=(int(c), 0, 0))
        a, b = np.asarray(im).copy(), np.asarray(layer)
        on = b[..., 1] < 128
        a[on] = b[on]
        im = Image.fromarray(a).filter(ImageFilter.GaussianBlur(1.5))
    im.resize((1024, 1024), Image.LANCZOS).save(OUT / "roof.jpg", quality=88)


def wrap_noise(n, blur, seed):
    g = np.random.default_rng(seed)
    a = gaussian_filter(g.normal(size=(n, n)), blur, mode="wrap")
    return (a - a.mean()) / a.std()


def dapple():
    """Round spots, since each gap in the leaves throws a picture of the sun."""
    n = 512
    a = np.zeros((n, n))
    y, x = np.mgrid[0:n, 0:n]
    for _ in range(150):
        cx, cy, r = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(5, 19)
        dx, dy = (x - cx + n / 2) % n - n / 2, (y - cy + n / 2) % n - n / 2
        a = np.maximum(a, np.clip((r - np.hypot(dx, dy * 1.25)) / 5, 0, 1) * rng.uniform(0.35, 1))
    a = gaussian_filter(a, 1.6, mode="wrap")
    Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).save(OUT / "dapple.png")


def carpet():
    """Moss below, tendrils over and under each other above, and flowers for the figures."""
    n, cells = 2048, 32
    step = n // cells
    ground = wrap_noise(n, 3, 1) * 0.5 + wrap_noise(n, 14, 2) * 0.35 + wrap_noise(n, 60, 3) * 0.35
    base = np.stack([26 + 9 * ground, 40 + 13 * ground, 13 + 5 * ground], -1)
    out = base.copy()
    y, x = np.mgrid[0:n, 0:n]
    for way in (0, 1):
        u, v = (x, y) if way == 0 else (y, x)
        wander = 5.5 * np.sin(u * 2 * np.pi / n * 3 + (v // step) * 2.1) + 2.2 * np.sin(u * 2 * np.pi / n * 11 + (v // step) * 1.3)
        off = (v % step) - step / 2 + wander
        thick = step * 0.17
        r = np.abs(off) / thick
        over = ((u // step) + (v // step)) % 2 == way
        height = np.cos(((u % step) / step - 0.5) * np.pi)
        lit = np.sqrt(np.clip(1 - r * r, 0, 1)) * (0.62 + 0.38 * height) + 0.18 * (off < 0)
        tone = np.array([(70, 104, 32), (84, 112, 40), (58, 92, 34), (96, 104, 44)])[(v // step) % 4]
        on = (r < 1) & (over | (height < 0.5))
        out[on] = (tone * lit[..., None])[on]
        rim = (r >= 1) & (r < 1.5) & over
        out[rim] *= 0.6
    im = Image.fromarray(np.clip(out, 0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    figures = [ # Woven a flower at a time: a whale, a star, a shuttle and a wave
        ["......................", "...........####.......", "#..#...##########.....", "##.#.##############...", ".###################..", "..#################o#.", "...##################.", ".....###############..", "........##..#######...", ".............##......."],
        ["....#....", "....#....", "..#.#.#..", "...###...", "####o####", "...###...", "..#.#.#..", "....#....", "....#...."],
        ["...######...", ".####oo####.", "###o####o###", ".####oo####.", "...######..."],
    ]
    colors = [(178, 74, 48), (196, 142, 56), (140, 68, 118), (188, 108, 92)]

    def bloom(cx, cy, size, color):
        turn = rng.uniform(0, 6)
        for dx in (-n, 0, n):
            for dy in (-n, 0, n):
                if not (-40 < cx + dx < n + 40 and -40 < cy + dy < n + 40):
                    continue
                for k in range(5):
                    a = turn + k * 2 * math.pi / 5
                    px, py, r = cx + dx + math.cos(a) * size * 0.55, cy + dy + math.sin(a) * size * 0.55, size * 0.5
                    c = tuple(int(v * rng.uniform(0.75, 1.1)) for v in color)
                    d.ellipse([px - r, py - r, px + r, py + r], fill=c)
                r = size * 0.28
                d.ellipse([cx + dx - r, cy + dy - r, cx + dx + r, cy + dy + r], fill=(206, 166, 66))
    grain = 26
    for figure, x0, y0, color in ((figures[0], 330, 420, colors[0]), (figures[1], 1450, 380, colors[1]), (figures[2], 1300, 1010, colors[2]), (figures[1], 300, 1180, colors[3]), (figures[0], 1250, 1520, colors[1]), (figures[2], 560, 1640, colors[0])):
        for j, row in enumerate(figure):
            for i, mark in enumerate(row):
                if mark != ".":
                    bloom(x0 + i * grain, y0 + j * grain, 12.5 * rng.uniform(0.85, 1.15), color if mark == "#" else (214, 186, 110))
    for _ in range(120):
        bloom(rng.uniform(0, n), rng.uniform(0, n), rng.uniform(7, 13), colors[rng.integers(4)])
    scatter(d, (n, n), 420, 46, (62, 96, 32), ["heart", "blade"], 9, True, True)
    im.resize((1024, 1024), Image.LANCZOS).save(OUT / "carpet.jpg", quality=90)


def annals():
    """Carved signs of our own: waves, fish, canoes, stars, eyes, hands, spirals and people."""
    cell = 256
    im = Image.new("L", (cell * 4, cell * 2), 0)
    d = ImageDraw.Draw(im)

    def spiral(x, y, r):
        d.line([(x + r * t / 14 * math.cos(t), y + r * t / 14 * math.sin(t)) for t in np.linspace(1, 14, 50)], fill=255, width=5)

    def fish(x, y, r):
        d.line([(x + r * math.cos(t), y + r * 0.45 * math.sin(t)) for t in np.linspace(0, 6.3, 24)], fill=255, width=5)
        d.line([(x + r, y), (x + r * 1.5, y - r * 0.4), (x + r * 1.5, y + r * 0.4), (x + r, y)], fill=255, width=5)
        d.ellipse([x - r * 0.6 - 3, y - 5, x - r * 0.6 + 4, y + 2], fill=255)

    def wave(x, y, r):
        for k in range(2):
            d.line([(x - r + t, y + k * r * 0.5 + r * 0.22 * math.sin(t * 6.28 / r * 1.5)) for t in np.linspace(0, 2 * r, 40)], fill=255, width=5)

    def star(x, y, r):
        for k in range(4):
            a = k * math.pi / 4
            d.line([(x - r * math.cos(a), y - r * math.sin(a)), (x + r * math.cos(a), y + r * math.sin(a))], fill=255, width=5)

    def canoe(x, y, r):
        d.line([(x + r * t, y + r * 0.42 * (1 - t * t) - r * 0.2) for t in np.linspace(-1.1, 1.1, 20)], fill=255, width=6)
        for q in (-0.5, 0, 0.5):
            d.line([(x + q * r, y + r * 0.1), (x + q * r, y - r * 0.4)], fill=255, width=5)
            d.ellipse([x + q * r - 6, y - r * 0.62, x + q * r + 6, y - r * 0.4], fill=255)

    def eye(x, y, r):
        for s in (-1, 1):
            d.line([(x + r * t, y + s * r * 0.5 * (1 - t * t)) for t in np.linspace(-1, 1, 20)], fill=255, width=5)
        d.ellipse([x - r * 0.25, y - r * 0.25, x + r * 0.25, y + r * 0.25], outline=255, width=5)

    def whale(x, y, r):
        d.line([(x - r, y - r * 0.3), (x - r, y + r * 0.2), (x - r * 0.4, y + r * 0.35), (x + r * 0.7, y), (x + r * 1.1, y - r * 0.35), (x + r * 0.75, y - r * 0.2), (x, y - r * 0.32), (x - r, y - r * 0.3)], fill=255, width=6)
        d.line([(x - r, y - r * 0.4), (x - r * 1.2, y - r * 0.75)], fill=255, width=5)

    kinds = [spiral, fish, wave, star, canoe, eye, whale]
    for k in range(8):
        x0, y0 = (k % 4) * cell, (k // 4) * cell
        for j in range(3):
            for i in range(2):
                kinds[rng.integers(7)](x0 + 76 + i * 106, y0 + 48 + j * 80, rng.uniform(26, 33))
        for y in (8, 247):
            d.line([(x0 + 14, y0 + y), (x0 + cell - 14, y0 + y)], fill=200, width=4)
    im.filter(ImageFilter.GaussianBlur(1.1)).resize((768, 384), Image.LANCZOS).save(OUT / "annals.png")


def whale_side(d, x, y, long, up=0.0):
    pts = [(0.0, -0.06), (0.01, -0.085), (0.2, -0.095), (0.42, -0.098), (0.60, -0.083), (0.645, -0.095), (0.69, -0.072), (0.8, -0.05), (0.92, -0.022), (0.96, -0.05), (1.03, -0.075), (1.0, -0.02), (1.03, 0.02), (0.95, 0.0), (0.8, 0.018), (0.62, 0.06), (0.45, 0.09), (0.36, 0.085), (0.40, 0.125), (0.36, 0.14), (0.29, 0.085), (0.25, 0.072), (0.06, 0.058), (0.05, 0.045), (0.01, 0.05), (0.0, 0.0)]
    c, s = math.cos(up), math.sin(up)
    d.polygon([(x + long * (px * c - py * s), y + long * (px * s + py * c)) for px, py in pts], fill=255)


def armada():
    w, h = 2048, 512
    im = Image.new("L", (w * 3, h), 0)
    d = ImageDraw.Draw(im)
    for k in range(9): # Eight or ten in each pod
        x, y, long = k * w / 9 + rng.uniform(-30, 30), h * (0.5 + 0.25 * math.sin(k * 2.4)), rng.uniform(210, 285)
        for dx in (0, w, 2 * w):
            whale_side(d, x + dx, y, long, rng.uniform(-0.01, 0.01) if False else 0.05 * math.sin(k * 1.7))
    im = im.crop((w, 0, 2 * w, h)).filter(ImageFilter.GaussianBlur(4))
    im.resize((1024, 256), Image.LANCZOS).save(OUT / "armada.png")


def shadows():
    """Four by two: a horse, a full-rigged ship, a tall pale man, a whale's flukes, a bear that stands,
    a colt running, a hand, a whale."""
    c = 512
    im = Image.new("L", (c * 4, c * 2), 0)
    d = ImageDraw.Draw(im)

    def poly(cell, pts):
        x0, y0 = (cell % 4) * c, (cell // 4) * c
        d.polygon([(x0 + p[0] * c, y0 + p[1] * c) for p in pts], fill=255)

    def horse(cell, run):
        body = [(0.20, 0.42), (0.30, 0.38), (0.52, 0.40), (0.62, 0.36), (0.70, 0.22), (0.73, 0.13), (0.76, 0.18), (0.88, 0.29), (0.90, 0.34), (0.85, 0.36), (0.77, 0.31), (0.73, 0.42), (0.69, 0.52), (0.62, 0.58), (0.42, 0.57), (0.32, 0.60), (0.22, 0.54), (0.17, 0.62), (0.10, 0.74), (0.09, 0.62), (0.13, 0.48)]
        poly(cell, body)
        legs = [((0.24, 0.5), (0.13, 0.70), (0.17, 0.76), (0.06, 0.88)), ((0.30, 0.52), (0.36, 0.72), (0.27, 0.78), (0.30, 0.93)), ((0.62, 0.52), (0.80, 0.62), (0.77, 0.76)), ((0.66, 0.50), (0.88, 0.56), (0.93, 0.68))] if run else \
               [((0.24, 0.5), (0.22, 0.70), (0.26, 0.74), (0.24, 0.94)), ((0.31, 0.5), (0.33, 0.70), (0.34, 0.94)), ((0.60, 0.5), (0.60, 0.72), (0.59, 0.94)), ((0.67, 0.5), (0.69, 0.72), (0.70, 0.94))]
        x0, y0 = (cell % 4) * c, (cell // 4) * c
        for leg in legs:
            for (a, b), wide in zip(zip(leg, leg[1:]), (44, 26, 20)):
                d.line([(x0 + a[0] * c, y0 + a[1] * c), (x0 + b[0] * c, y0 + b[1] * c)], fill=255, width=wide)
    horse(0, False)
    poly(1, [(0.12, 0.74), (0.90, 0.72), (0.98, 0.66), (0.84, 0.88), (0.20, 0.88)])
    for x, high in ((0.27, 0.16), (0.50, 0.07), (0.72, 0.14)):
        d.line([(c + x * c, high * c), (c + x * c, 0.8 * c)], fill=255, width=9)
        for k, wide in enumerate((0.07, 0.10, 0.125)):
            y = high + 0.05 + k * 0.17
            poly(1, [(x - wide * 0.85, y), (x + wide * 0.85, y), (x + wide + 0.015, y + 0.14), (x + 0.01, y + 0.125), (x - wide + 0.015, y + 0.14)])
    poly(1, [(0.76, 0.20), (0.97, 0.66), (0.78, 0.66)])
    poly(2, [(0.46, 0.05), (0.54, 0.05), (0.56, 0.10), (0.54, 0.16), (0.60, 0.20), (0.64, 0.50), (0.61, 0.52), (0.58, 0.32), (0.58, 0.62), (0.56, 0.96), (0.51, 0.96), (0.50, 0.66), (0.49, 0.96), (0.44, 0.96), (0.42, 0.62), (0.42, 0.32), (0.39, 0.52), (0.36, 0.50), (0.40, 0.20), (0.46, 0.16), (0.44, 0.10)])
    poly(3, [(0.5, 0.95), (0.46, 0.62), (0.36, 0.44), (0.16, 0.30), (0.04, 0.26), (0.20, 0.17), (0.40, 0.22), (0.5, 0.31), (0.60, 0.22), (0.80, 0.17), (0.96, 0.26), (0.84, 0.30), (0.64, 0.44), (0.54, 0.62)])
    poly(4, [(0.42, 0.08), (0.45, 0.04), (0.49, 0.07), (0.56, 0.06), (0.60, 0.03), (0.62, 0.08), (0.70, 0.13), (0.70, 0.17), (0.62, 0.19), (0.66, 0.28), (0.80, 0.40), (0.78, 0.46), (0.68, 0.42), (0.71, 0.62), (0.70, 0.78), (0.74, 0.92), (0.60, 0.94), (0.56, 0.78), (0.50, 0.94), (0.34, 0.94), (0.36, 0.74), (0.32, 0.50), (0.24, 0.52), (0.22, 0.44), (0.34, 0.28), (0.42, 0.18)])
    horse(5, True)
    poly(6, [(0.40, 0.96), (0.38, 0.72), (0.22, 0.55), (0.17, 0.42), (0.23, 0.41), (0.36, 0.55), (0.34, 0.20), (0.39, 0.18), (0.43, 0.44), (0.46, 0.10), (0.52, 0.10), (0.52, 0.44), (0.58, 0.15), (0.63, 0.17), (0.60, 0.47), (0.69, 0.27), (0.73, 0.30), (0.66, 0.56), (0.61, 0.74), (0.60, 0.96)])
    whale_side(d, 3 * c + 0.06 * c, c + 0.5 * c, 0.86 * c)
    a = gaussian_filter(np.asarray(im, float), 9)
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).resize((1024, 512), Image.LANCZOS).save(OUT / "shadows.png")


def band():
    w, h = 4096, 108
    im = Image.new("RGB", (w, h), (74, 58, 38))
    a = np.asarray(im, float) * (1 + 0.10 * gaussian_filter(rng.normal(size=(h, w)), (1, 30), mode="wrap")[..., None] * 8)
    im = Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    font = ImageFont.truetype(str(ROOT / "art/fonts/serif.ttf"), 76)
    words = "deep down and deep inland there I still bathe me in eternal mildness of joy"
    gap = 60
    wide = d.textlength(words, font=font)
    spread = (w - wide - 2 * gap) / (len(words) - 1)
    x = gap
    for letter in words:
        for dx, dy, tone in ((2, 3, (112, 90, 60)), (0, 0, (22, 16, 10))):
            d.text((x + dx, h / 2 + dy), letter, font=font, fill=tone, anchor="lm")
        x += d.textlength(letter, font=font) + spread
    im.resize((2048, 54), Image.LANCZOS).save(OUT / "band.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for job in (thicket, roof, dapple, carpet, annals, armada, shadows, band):
        job()
        print(job.__name__)
