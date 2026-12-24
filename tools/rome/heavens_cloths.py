#!/usr/bin/env python3
"""Paints the stage cloths that hang in the Heavens, level 34, into art/textures/rome_heavens.

  tools/rome/heavens_cloths.py

Three cloths in distemper, as a scene painter would do them with a wide brush: Rome's roofs
at dusk, a sea for Cassius to swim in, and a wood for the walls.
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "art" / "textures" / "rome_heavens"
W, H = 1024, 676
dice = random.Random(44)
noise = np.random.default_rng(44)


def clouds(w, h, *sizes):
    out = np.zeros((h, w))
    for i, (sx, sy) in enumerate(sizes):
        small = Image.fromarray((noise.random((max(h // sy, 2), max(w // sx, 2))) * 255).astype("uint8"))
        out += np.asarray(small.resize((w, h), Image.BICUBIC)) / 255 / (1.6 ** i)
    return (out - out.min()) / (out.max() - out.min())


def wash(stops):
    """A sky from top to bottom: [(height, (r, g, b)), ...]."""
    y = np.linspace(0, 1, H)
    rows = np.stack([np.interp(y, [s[0] for s in stops], [s[1][c] for s in stops]) for c in range(3)], 1)
    return np.repeat(rows[:, None, :], W, 1)


def finish(picture, name):
    """Brush, weave, creases and dirt over the whole cloth."""
    a = np.asarray(picture.convert("RGB")).astype(float)
    a *= (0.88 + 0.2 * clouds(W, H, (60, 6), (9, 3)))[..., None]
    a *= (0.95 + 0.07 * noise.random((H, W)))[..., None]
    a = a * 0.93 + np.array([150, 132, 104]) * 0.07
    for x in (W // 3, 2 * W // 3): # Seams between the lengths.
        a[:, x:x + 2] *= 0.8
    a[-26:] *= np.linspace(1, 0.62, 26)[:, None, None]
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(a.clip(0, 255).astype("uint8")).save(OUT / f"{name}.jpg", quality=88)
    print(name)


def cloudy(base, strength, color, *sizes):
    c = np.clip((clouds(W, H, *sizes) - 0.45) * 2.6, 0, 1)[..., None] * strength
    return base * (1 - c) + np.array(color) * c


def temple(d, x, y, w, h, light, dark, n):
    """A front with columns, standing on y."""
    d.rectangle([x, y - h * 0.08, x + w, y], fill=light)
    d.rectangle([x + w * 0.05, y - h * 0.68, x + w * 0.95, y - h * 0.08], fill=dark)
    for i in range(n):
        cx = x + w * (0.08 + 0.84 * i / (n - 1))
        cw = w * 0.32 / n
        d.rectangle([cx - cw, y - h * 0.68, cx + cw, y - h * 0.08], fill=light)
        d.rectangle([cx + cw * 0.3, y - h * 0.68, cx + cw, y - h * 0.08], fill=tuple(int(v * 0.8) for v in light))
    d.rectangle([x - w * 0.02, y - h * 0.76, x + w * 1.02, y - h * 0.68], fill=light)
    d.polygon([(x - w * 0.04, y - h * 0.76), (x + w * 1.04, y - h * 0.76), (x + w / 2, y - h)], fill=light)
    d.polygon([(x + w * 0.1, y - h * 0.785), (x + w * 0.9, y - h * 0.785), (x + w / 2, y - h * 0.95)], fill=dark)


def skyline():
    base = wash([(0, (48, 58, 88)), (0.35, (92, 92, 112)), (0.6, (196, 134, 96)), (0.72, (226, 168, 104)), (1, (120, 84, 66))])
    base = cloudy(base, 0.75, (74, 74, 94), (260, 60), (90, 24), (30, 10))
    im = Image.fromarray(base.clip(0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    for color, y, tall in (((112, 98, 112), 430, 60), ((92, 80, 92), 460, 44)): # Hills.
        phase = dice.random() * 6
        d.polygon([(0, H)] + [(x, y - tall * (0.5 + 0.5 * math.sin(x / 150 + phase)) * (0.6 + 0.4 * math.sin(x / 57 + phase))) for x in range(0, W + 8, 8)] + [(W, H)], fill=color)
    temple(d, 610, 424, 170, 112, (206, 178, 146), (104, 78, 72), 6)
    d.rectangle([590, 422, 800, 470], fill=(146, 118, 100))
    for i in range(5): # An aqueduct.
        x = 30 + i * 64
        d.rectangle([x, 408, x + 64, 474], fill=(150, 122, 104))
        d.pieslice([x + 10, 420, x + 54, 464], 180, 360, fill=(96, 80, 86))
        d.rectangle([x + 10, 442, x + 54, 474], fill=(96, 80, 86))
    for row in range(5): # Roofs, nearer and nearer.
        y, size = 478 + row * 38, 46 + row * 17
        x = -dice.random() * size
        while x < W:
            w, h = size * dice.uniform(0.9, 1.8), size * dice.uniform(0.5, 0.95)
            wall = tuple(int(c * (1.05 - row * 0.12) * dice.uniform(0.88, 1.1)) for c in dice.choice([(172, 136, 104), (150, 98, 76), (186, 156, 122)]))
            roof = tuple(int(c * (1.0 - row * 0.1) * dice.uniform(0.85, 1.1)) for c in (134, 70, 48))
            d.rectangle([x, y - h, x + w, H], fill=wall)
            d.polygon([(x - 6, y - h), (x + w + 6, y - h), (x + w * 0.88, y - h - size * 0.32), (x + w * 0.12, y - h - size * 0.32)], fill=roof)
            for k in range(int(w // 9)):
                d.line([(x + k * 9 + 4, y - h), (x + w * 0.12 + (w * 0.76) * k / max(w // 9, 1), y - h - size * 0.32)], fill=tuple(int(c * 0.8) for c in roof), width=1)
            for k in range(int(w // 30)):
                lit = dice.random() < 0.3
                wx = x + 12 + k * 30
                d.rectangle([wx, y - h + size * 0.2, wx + size * 0.12, y - h + size * 0.42], fill=(246, 188, 96) if lit else (62, 44, 42))
            if dice.random() < 0.25: # And a chimney, because the play says so.
                d.rectangle([x + w * 0.6, y - h - size * 0.55, x + w * 0.6 + size * 0.13, y - h - size * 0.1], fill=wall)
            x += w + dice.uniform(0, 5)
    finish(im.filter(ImageFilter.GaussianBlur(0.9)), "skyline")


def sea():
    base = wash([(0, (40, 48, 62)), (0.4, (108, 116, 122)), (0.47, (168, 164, 146)), (0.48, (56, 78, 80)), (1, (22, 42, 48))])
    top = cloudy(base, 0.85, (52, 56, 70), (300, 60), (110, 26), (36, 12))
    base[: int(H * 0.47)] = top[: int(H * 0.47)]
    im = Image.fromarray(base.clip(0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    for row in range(11): # Waves like a row of scrolls, each bigger than the last.
        y, size = 326 + row * row * 2.6 + row * 6, 18 + row * 11
        x = -dice.random() * size * 2
        tone = 1.25 - row * 0.05
        while x < W + size:
            crest = [(x + size * 1.5 * t, y - size * 0.6 * math.sin(math.pi / 2 * t) ** 2.2) for t in [i / 14 for i in range(15)]]
            cx, cy = x + size * 1.5, y - size * 0.32
            curl = [(cx + math.sin(a) * size * 0.28 * (1 - a / 8), cy - math.cos(a) * size * 0.28 * (1 - a / 8)) for a in [i * 0.35 for i in range(15)]]
            body = tuple(int(c * tone) for c in (44, 76, 80))
            d.polygon(crest + curl[:9] + [(cx - size * 0.1, y + size * 0.1), (x + size * 2, y + size * 0.2), (x + size * 2, y + size * 1.4), (x, y + size * 1.4)], fill=body)
            for k in range(1, 4): # Strokes down its back.
                d.line([(px - k * size * 0.08, py + k * size * 0.15) for px, py in crest[3:13]], fill=tuple(int(c * (1.25 - 0.1 * k)) for c in body), width=max(1, row // 3))
            d.line(crest[4:] + curl, fill=(204, 210, 196), width=max(2, row // 2), joint="curve")
            x += size * 1.9
    finish(im.filter(ImageFilter.GaussianBlur(0.8)), "sea")


def wood():
    base = wash([(0, (46, 54, 50)), (0.5, (112, 112, 82)), (0.75, (142, 128, 84)), (1, (58, 50, 36))])
    im = Image.fromarray(cloudy(base, 0.7, (40, 56, 44), (120, 60), (40, 26)).clip(0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    for layer in range(3):
        shade = (88 - layer * 26, 82 - layer * 24, 62 - layer * 18)
        for i in range(9 - layer * 2):
            x, w, foot = dice.uniform(-20, W), 12 + layer * 15 + dice.random() * 8, 500 + layer * 60
            d.polygon([(x - w, foot + 20), (x - w * 0.5, foot - 60), (x - w * 0.35, 0), (x + w * 0.35, 0), (x + w * 0.5, foot - 60), (x + w, foot + 20)], fill=shade)
            d.line([(x - w * 0.3, foot - 60), (x - w * 0.2, 0)], fill=tuple(int(c * 1.5) for c in shade), width=3)
            for _ in range(3):
                y, side = dice.uniform(60, 260), dice.choice((-1, 1))
                d.line([(x, y), (x + side * 60, y - 40), (x + side * 120, y - 50)], fill=shade, width=int(4 + layer * 3))
        for _ in range(420):
            x, y = dice.uniform(0, W), abs(dice.gauss(0, 130 - layer * 20))
            r = dice.uniform(6, 20)
            g = dice.uniform(0.7, 1.3) * (1 - layer * 0.18)
            d.ellipse([x - r, y - r * 0.6, x + r, y + r * 0.6], fill=(int(74 * g), int(92 * g), int(52 * g)))
    finish(im.filter(ImageFilter.GaussianBlur(1.0)), "wood")


for make in (skyline, sea, wood):
    make()
