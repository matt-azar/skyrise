#!/usr/bin/env python3
"""Draws what is painted or bent in the alley: the neon sign's tubes, its light on wet ground,
the canvas skyline and the old advertisement on the bricks.

  tools/jazz_club/alley_art.py

Writes data/jazz_club/alley_sign.json and pictures in art/textures/jazz_alley/.
"""
import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/jazz_alley"
FONTS = ROOT / "art/fonts"
WIDE, HIGH = 3.7, 1.75 # The sign, in meters.
CORAL, BLUE, CREAM = "coral", "blue", "cream"


def arc(cx, cy, r, a, c, n=9):
    return [[cx + r * math.cos(math.radians(a + (c - a) * i / n)), cy + r * math.sin(math.radians(a + (c - a) * i / n))] for i in range(n + 1)]


def big_l(x, y, w=0.44, h=0.92):
    """Three nested tubes, square-shouldered, as signs had them."""
    return [[[x + d, y + h - d * 0], [x + d, y + d + 0.09]] + arc(x + d + 0.09, y + d + 0.09, 0.09, 180, 270, 5) + [[x + w, y + d]] for d in (0, 0.075)]


def big_u(x, y, w=0.5, h=0.92):
    return [[[x + d, y + h]] + arc(x + w / 2, y + w / 2, w / 2 - d, 180, 360, 14) + [[x + w - d, y + h]] for d in (0, 0.075)]


def sign():
    y, top = 0.2, 1.28
    moon = [arc(-1.28, 0.9, 0.56, 62, 298, 26) + arc(-1.0, 0.9, 0.497, 262, 98, 20)[0:] + [arc(-1.28, 0.9, 0.56, 62, 298, 26)[0]], arc(-1.28, 0.9, 0.47, 82, 262, 20)]
    star = [[[-0.93 + r * math.cos(math.radians(90 + 36 * i)), 1.08 + r * math.sin(math.radians(90 + 36 * i))] for i, r in enumerate([0.085, 0.036] * 5 + [0.085])]]
    small = 0.29
    circuits = [
        ("t", CREAM, [[[-0.5, top + small], [-0.26, top + small]], [[-0.38, top + small], [-0.38, top]]]),
        ("h", CREAM, [[[-0.17, top], [-0.17, top + small]], [[0.03, top], [0.03, top + small]], [[-0.17, top + small / 2], [0.03, top + small / 2]]]),
        ("e", CREAM, [[[0.32, top + small], [0.13, top + small], [0.13, top], [0.32, top]], [[0.13, top + small / 2], [0.27, top + small / 2]]]),
        ("l1", CORAL, big_l(-0.52, y)), ("u", CORAL, big_u(0.06, y)), ("l2", CORAL, big_l(0.72, y)), ("l3", CORAL, big_l(1.28, y)),
        ("moon", BLUE, moon + star),
    ]
    return [{"id": i, "color": c, "tubes": [[[round(a, 4) for a in p] for p in t] for t in tubes]} for i, c, tubes in circuits]


def on_wet(circuits):
    """Red: every letter that works. Green: the moon. Blue: the one that doesn't."""
    w, h = 512, 256
    layers = []
    for wanted in (lambda c: c["id"] not in ("moon", "l3"), lambda c: c["id"] == "moon", lambda c: c["id"] == "l3"):
        image = Image.new("L", (w, h))
        draw = ImageDraw.Draw(image)
        for c in circuits:
            if wanted(c):
                for t in c["tubes"]:
                    draw.line([((x + WIDE / 2) / WIDE * w, h - 1 - y / HIGH * h) for x, y in t], fill=255, width=5, joint="curve")
        a = np.asarray(image.filter(ImageFilter.GaussianBlur(1.2)), float) + 1.6 * np.asarray(image.filter(ImageFilter.GaussianBlur(9)), float)
        layers.append(a.clip(0, 255))
    Image.fromarray(np.stack(layers, -1).astype("u1")).save(OUT / "on_wet.png")


def skyline():
    """A backdrop: roofs, water tanks and somebody's lit window, painted flat on canvas."""
    r = random.Random(44)
    w, h = 1536, 512
    image = Image.new("RGB", (w, h), (12, 16, 32))
    draw = ImageDraw.Draw(image, "RGBA")
    for y in range(h):
        t = y / h
        draw.line([(0, y), (w, y)], fill=(int(12 + 34 * t), int(16 + 26 * t), int(32 + 30 * t)))
    for _ in range(420):
        x, y = r.randrange(w), r.randrange(int(h * 0.6))
        draw.point((x, y), fill=(230, 225, 200, r.randrange(60, 200)))
    for far, shade in ((0, (26, 31, 52)), (1, (17, 20, 36)), (2, (8, 9, 17))):
        x = -30
        while x < w:
            wide, top = r.randrange(70, 190), int(h * (0.30 + 0.2 * far)) + r.randrange(-60, 90)
            draw.rectangle([x, top, x + wide, h], fill=shade)
            draw.rectangle([x - 4, top, x + wide + 4, top + 7], fill=tuple(int(c * 1.35) for c in shade))
            if r.random() < 0.45: # A water tank on legs.
                cx, tw = x + r.randrange(24, max(wide - 24, 25)), 17 + 5 * far
                for leg in (-0.8, 0.8):
                    draw.line([(cx + leg * tw, top), (cx + leg * tw * 0.8, top - 24)], fill=shade, width=3)
                draw.rectangle([cx - tw, top - 60 - 6 * far, cx + tw, top - 22], fill=shade)
                draw.polygon([(cx - tw - 3, top - 60 - 6 * far), (cx, top - 82 - 8 * far), (cx + tw + 3, top - 60 - 6 * far)], fill=tuple(int(c * 1.25) for c in shade))
            for wy in range(top + 20, h, 26):
                for wx in range(x + 10, x + wide - 12, 20):
                    lit = r.random()
                    if lit < 0.16 - 0.03 * far:
                        draw.rectangle([wx, wy, wx + 9, wy + 14], fill=(230, 180, 96, r.randrange(90, 230)))
                    elif lit < 0.6:
                        draw.rectangle([wx, wy, wx + 9, wy + 14], fill=(4, 5, 10, 120))
            x += wide + r.randrange(-6, 14)
    draw.ellipse([1130, 40, 1206, 116], fill=(226, 214, 178))
    draw.ellipse([1112, 30, 1186, 104], fill=(15, 20, 38))
    a = np.asarray(image, float)
    g = np.random.default_rng(3)
    weave = 1 + 0.05 * np.sin(np.arange(w) * 2.1)[None, :, None] * np.sin(np.arange(h) * 2.1)[:, None, None]
    broad = np.asarray(Image.fromarray(g.integers(0, 255, (16, 48)).astype("u1")).resize((w, h), Image.BICUBIC), float)[..., None] / 255
    a = a * weave * (0.85 + 0.3 * broad) + g.normal(0, 2.0, a.shape)
    Image.fromarray(a.clip(0, 255).astype("u1")).save(OUT / "skyline.webp", quality=84)


def on_bricks():
    """Lettering painted on a wall long ago. The bricks show through where it has worn."""
    w, h = 1024, 512
    image = Image.new("L", (w, h))
    paint = Image.new("RGB", (w, h), (226, 212, 176))
    draw, over = ImageDraw.Draw(image), ImageDraw.Draw(paint)
    font = lambda name, size: ImageFont.truetype(str(FONTS / f"{name}.ttf"), size)
    draw.rectangle([0, 0, w, h], fill=60)
    over.rectangle([0, 0, w, h], fill=(38, 66, 74))
    draw.rectangle([14, 14, w - 14, h - 14], outline=230, width=8)
    over.rectangle([14, 14, w - 14, h - 14], outline=(226, 212, 176), width=8)
    for text, name, size, y, tint in (("MIRABOLT", "deco", 168, 130, (232, 216, 176)), ("COUGH DROPS", "deco", 104, 270, (214, 120, 84)), ("Good Night, Throat", "script", 92, 390, (232, 216, 176)), ("5¢ THE TIN", "sign", 40, 468, (232, 216, 176))):
        draw.text((w / 2, y), text, font=font(name, size), fill=240, anchor="mm")
        over.text((w / 2, y), text, font=font(name, size), fill=tint, anchor="mm")
    a = np.asarray(image, float) / 255
    g = np.random.default_rng(11)
    cloud = sum(np.asarray(Image.fromarray(g.integers(0, 255, (int(h / s), int(w / s))).astype("u1")).resize((w, h), Image.BICUBIC), float) / 255 * k for s, k in ((90, .5), (24, .3), (6, .2)))
    yy, xx = np.mgrid[0:h, 0:w]
    row = yy // 19
    joint = np.maximum(np.exp(-((yy % 19 - 1) / 1.6) ** 2), np.exp(-(((xx + (row % 2) * 28) % 56 - 1) / 1.6) ** 2))
    a = a * np.clip((cloud - 0.30) * 2.6, 0, 1) * (1 - 0.75 * joint) * 0.9
    Image.merge("RGBA", (*paint.split(), Image.fromarray((a * 255).clip(0, 255).astype("u1")))).save(OUT / "on_bricks.webp", quality=84)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    made = sign()
    path = ROOT / "data/jazz_club/alley_sign.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text('{\n  "size": [%s, %s],\n  "circuits": [\n%s\n  ]\n}\n' % (WIDE, HIGH, ",\n".join("    " + json.dumps(c) for c in made)))
    on_wet(made)
    skyline()
    on_bricks()
