#!/usr/bin/env python3
"""Paints the desert behind the Oasis Deck and the comet on the bottom of its pool. Needs Pillow and numpy.

  tools/casino/pool_art.py && tools/assets/compress.py art/textures/casino_pool

desert.webp  28 m of low hills and saguaros at dusk, which repeats, with the sky left open
comet.png    Colors of the pool's tiles. casino_pool_tile.gdshader sets them one by one
sky.png      Stars, and the painted comet, on black
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "art/textures/casino_pool"
W, H = 4096, 448 # 28 m by 3.06 m
DOTS = W / 28.0
FINE = 2
dice = random.Random(1962)


def ridge(seed, waves):
    """Heights along the picture that meet at its ends: [(times across, height), ...]."""
    luck = random.Random(seed)
    x = np.linspace(0, math.tau, W * FINE, endpoint=False)
    out = np.zeros_like(x)
    for times, high in waves:
        for k in (times, times + 1, times + 3):
            out += np.sin(x * k + luck.uniform(0, 6)) * high * luck.uniform(0.4, 1)
    return out


def layer(base, height, low, high, mist):
    """One range of hills. `height` in meters; colors fade from `high` at the crest to `low` at the foot."""
    top = np.clip(height, 0.02, 3.0) * DOTS * FINE
    rows = np.arange(H * FINE)[::-1, None]
    inside = np.clip(top[None, :] - rows, 0, 1)
    share = np.clip(rows / np.maximum(top[None, :], 1), 0, 1)[..., None] ** mist
    slope = np.gradient(height) * DOTS * FINE * 0.0022 # The last light comes from one side.
    grain = np.clip(1 + slope[None, :, None] * 0.8, 0.8, 1.35)
    color = (np.array(low) * (1 - share) + np.array(high) * share) * grain
    base[..., :3] = base[..., :3] * (1 - inside[..., None]) + color * inside[..., None]
    base[..., 3] = np.maximum(base[..., 3], inside * 255)


def mesa(seed, count, tall):
    """Flat-topped rocks far away."""
    luck = random.Random(seed)
    x = np.arange(W * FINE) / (DOTS * FINE)
    out = np.zeros_like(x)
    for i in range(count):
        at, wide, high = luck.uniform(0, 28), luck.uniform(0.7, 2.0), luck.uniform(0.5, 1) * tall
        away = np.abs((x - at + 14) % 28 - 14)
        steps = np.clip((wide - away) / 0.16, 0, 1) * 0.55 + np.clip((wide * 0.72 - away) / 0.05, 0, 1) * 0.45
        out = np.maximum(out, steps * high)
    return out


def saguaro(draw, x, y, tall, color):
    wide = tall * 0.085

    def limb(points, w):
        for dx in (-W * FINE, 0, W * FINE):
            line = [(a + dx, b) for a, b in points]
            draw.line(line, fill=color, width=int(w * 2), joint="curve")
            for a, b in line:
                draw.ellipse((a - w, b - w, a + w, b + w), fill=color)
    limb([(x, y), (x, y - tall)], wide)
    for side in dice.sample((-1, 1), dice.choice((1, 2, 2))):
        at, out, up = tall * dice.uniform(0.35, 0.6), tall * dice.uniform(0.17, 0.26), tall * dice.uniform(0.2, 0.42)
        bend = out * 0.5
        limb([(x, y - at), (x + side * (out - bend), y - at), (x + side * (out - bend * 0.3), y - at - bend * 0.3), (x + side * out, y - at - bend), (x + side * out, y - at - bend - up)], wide * 0.72)


def joshua(draw, x, y, tall, color):
    """A Joshua tree: forked limbs that each end in a ball of spikes."""
    def grow(a, b, way, long, w, left):
        c, d = a + math.cos(way) * long, b - math.sin(way) * long
        draw.line((a, b, c, d), fill=color, width=max(int(w), 2))
        if left == 0:
            for i in range(26):
                t = way + dice.uniform(-2.0, 2.0)
                r = tall * dice.uniform(0.09, 0.15)
                draw.line((c, d, c + math.cos(t) * r, d - math.sin(t) * r), fill=color, width=3)
            return
        for side in (-1, 1):
            grow(c, d, way + side * dice.uniform(0.3, 0.75), long * dice.uniform(0.55, 0.8), w * 0.72, left - 1)
    grow(x, y, math.pi / 2 + dice.uniform(-0.1, 0.1), tall * 0.42, tall * 0.075, 2)
    grow(x, y - tall * 0.25, math.pi / 2 + dice.choice((-0.8, 0.8)), tall * 0.25, tall * 0.05, 1)


def agave(draw, x, y, tall, color):
    for i in range(15):
        t = math.pi * (0.06 + 0.88 * i / 14)
        r = tall * dice.uniform(0.75, 1)
        tip = (x + math.cos(t) * r, y - math.sin(t) * r)
        draw.polygon([(x - tall * 0.09, y), tip, (x + tall * 0.09, y)], fill=color)


def desert():
    base = np.zeros((H * FINE, W * FINE, 4))
    far = np.maximum(1.05 + ridge(3, [(3, 0.12), (11, 0.05), (37, 0.012)]), 0.8 + mesa(5, 7, 1.25))
    layer(base, far, (196, 104, 110), (112, 70, 122), 0.8)
    layer(base, 0.98 + ridge(8, [(4, 0.17), (13, 0.07), (45, 0.018), (150, 0.005)]), (132, 72, 104), (70, 48, 98), 0.8)
    layer(base, 0.70 + ridge(21, [(5, 0.13), (17, 0.05), (60, 0.014), (210, 0.005)]), (72, 46, 84), (38, 34, 74), 0.7)
    picture = Image.fromarray(np.clip(base, 0, 255).astype("uint8"), "RGBA")
    draw = ImageDraw.Draw(picture)
    foot = H * FINE
    for i in range(44): # Small ones on the far slope
        saguaro(draw, dice.uniform(0, W * FINE), foot - DOTS * FINE * dice.uniform(0.42, 0.62), DOTS * FINE * dice.uniform(0.14, 0.3), (34, 30, 64, 255))
    base = np.array(picture).astype(float)
    ground = 0.42 + ridge(34, [(4, 0.07), (15, 0.03), (70, 0.01), (260, 0.006)])
    layer(base, ground, (17, 20, 40), (26, 28, 56), 0.8)
    picture = Image.fromarray(np.clip(base, 0, 255).astype("uint8"), "RGBA")
    # A road with one lit window and a sign, a long way off
    glow = Image.new("RGBA", picture.size)
    lights = ImageDraw.Draw(glow)
    for x, c, r in ((19.35, (255, 196, 110, 255), 7), (19.55, (255, 190, 100, 255), 6), (19.95, (255, 92, 70, 255), 9), (3.1, (255, 210, 150, 255), 4), (3.16, (255, 210, 150, 255), 4)):
        a, b = x * DOTS * FINE, foot - 0.52 * DOTS * FINE
        lights.ellipse((a - r, b - r, a + r, b + r), fill=c)
    picture.alpha_composite(glow.filter(ImageFilter.GaussianBlur(9)))
    picture.alpha_composite(glow.filter(ImageFilter.GaussianBlur(1.5)))
    draw = ImageDraw.Draw(picture)
    near = (13, 15, 31, 255)
    x = 0.4
    while x < 28:
        deep = foot - DOTS * FINE * 0.28
        kind = dice.random()
        if kind < 0.42:
            saguaro(draw, x * DOTS * FINE, deep, DOTS * FINE * dice.uniform(0.7, 1.75), near)
        elif kind < 0.72:
            joshua(draw, x * DOTS * FINE, deep, DOTS * FINE * dice.uniform(0.9, 1.5), near)
        agave(draw, (x + 0.5) * DOTS * FINE, deep + 6, DOTS * FINE * dice.uniform(0.14, 0.32), near)
        x += dice.uniform(0.8, 1.9)
    base = np.array(picture).astype(float)
    layer(base, 0.25 + ridge(55, [(5, 0.04), (19, 0.02), (90, 0.008), (300, 0.006)]), (9, 11, 24), (13, 15, 31), 1.0)
    picture = Image.fromarray(np.clip(base, 0, 255).astype("uint8"), "RGBA").resize((W, H), Image.LANCZOS)
    picture.save(OUT / "desert.webp", quality=88, method=6)


def comet():
    """The pool's bottom, 5.6 m by 9.6 m, one dot for each 1.4 cm."""
    w, h = 400, 686
    fine = 4
    picture = Image.new("RGB", (w * fine, h * fine), "#1f9a9c")
    draw = ImageDraw.Draw(picture)
    m = w * fine / 5.6
    for i in range(9): # Paler toward the shallow end, in waves
        y = (0.2 + i * 0.36) * m
        line = [(x, y + math.sin(x / m * 2.2 + i) * 0.13 * m) for x in range(0, w * fine + 1, 20)]
        draw.polygon(line + [(w * fine, 0), (0, 0)][:2], fill=None, outline=None)
        draw.line(line, fill=("#54c4bd", "#2fafab")[i % 2], width=int(0.06 * m))
    head = (2.05 * m, 6.9 * m)
    tail = [(3.3, 2.0), (3.9, 2.35), (2.7, 1.75), (4.2, 2.9), (3.55, 1.45), (2.35, 2.2), (3.0, 1.2)]
    colors = ["#ecdcb6", "#d9a441", "#dd7a2c", "#c8452f", "#ecdcb6", "#d9a441", "#dd7a2c"]
    for (x, y), color in sorted(zip(tail, colors), key=lambda q: -abs(q[0][0] - 3.2)):
        left, right = [], []
        for i in range(41):
            t = i / 40
            bx = head[0] + (x * m - head[0]) * t + math.sin(t * math.pi) * 0.5 * m * (0.6 if x > 3.2 else 0.25)
            by = head[1] + (y * m - head[1]) * t
            wide = 0.30 * m * (1 - t) ** 0.8 * (0.35 + 0.65 * (1 - t))
            left.append((bx - wide, by)), right.append((bx + wide, by))
        draw.polygon(left + right[::-1], fill=color)

    def star(x, y, r, color, points=8, waist=0.17):
        draw.polygon([(x + math.sin(math.pi * i / points) * s, y - math.cos(math.pi * i / points) * s) for i in range(points * 2)
                      for s in [r * (1 if i % 4 == 0 else 0.6) if i % 2 == 0 else r * waist]], fill=color)
    star(*head, 1.12 * m, "#d9a441")
    star(*head, 0.86 * m, "#ecdcb6")
    for r, color in ((0.40, "#c8452f"), (0.31, "#f3c55c"), (0.2, "#fff3d6")):
        draw.ellipse((head[0] - r * m, head[1] - r * m, head[0] + r * m, head[1] + r * m), fill=color)
    for x, y, r in ((0.9, 4.2, 0.3), (4.5, 5.2, 0.34), (3.9, 7.7, 0.26), (0.75, 8.6, 0.2), (1.5, 2.9, 0.2), (4.8, 3.9, 0.17), (3.2, 8.9, 0.18), (3.7, 6.3, 0.16)):
        star(x * m, y * m, r * m, "#ecdcb6")
    picture.resize((w, h), Image.BOX).save(OUT / "comet.png", optimize=True)


def sky():
    """8 m of night by 8 m, which repeats: red is small stars, green large ones, blue a soft cloud of light."""
    size = 1024
    big = np.zeros((size, size, 3))
    luck = np.random.default_rng(12)
    for channel, count, low, high in ((0, 620, 0.5, 0.9), (1, 46, 0.9, 1.7)):
        for x, y, r, p in zip(luck.uniform(0, size, count), luck.uniform(0, size, count), luck.uniform(low, high, count), luck.uniform(0.25, 1, count) ** 1.6):
            reach = int(r * 5) + 2
            for i in range(int(x) - reach, int(x) + reach + 1):
                for j in range(int(y) - reach, int(y) + reach + 1):
                    d = (i - x) ** 2 + (j - y) ** 2
                    big[j % size, i % size, channel] = min(1, big[j % size, i % size, channel] + p * math.exp(-d / (r * r)))
    cloud = np.zeros((size, size))
    y, x = np.mgrid[0:size, 0:size] / size * math.tau
    for k in range(1, 9):
        for _ in range(4):
            a, b = luck.integers(-k, k + 1, 2)
            cloud += np.cos(x * a + y * b + luck.uniform(0, 6)) / k
    cloud = (cloud - cloud.min()) / (cloud.max() - cloud.min())
    big[..., 2] = cloud
    Image.fromarray((big * 255).astype("uint8")).save(OUT / "sky.png", optimize=True)


desert(), comet(), sky()
