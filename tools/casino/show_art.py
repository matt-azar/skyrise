#!/usr/bin/env python3
"""Paints the two backdrops of the Perihelion Room's stage, in the manner of a 1962 scene shop.

  python3 tools/casino/show_art.py && tools/assets/compress.py art/textures/casino_show
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "art/textures/casino_show"
W, H = 1280, 704
dice = np.random.default_rng(1962)


def rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (1, 3, 5))


def wash(stops):
    """A sky from top to bottom, with the brush marks left in."""
    y = np.linspace(0, 1, H)
    cols = np.stack([np.interp(y, [s[0] for s in stops], [rgb(s[1])[c] for s in stops]) for c in range(3)], 1)
    marks = np.asarray(Image.fromarray(dice.uniform(0, 255, (H // 3, W // 40)).astype(np.uint8)).resize((W, H), Image.BICUBIC), float) / 255 - 0.5
    shift = np.clip(np.arange(H)[:, None] + marks * 46, 0, H - 1).astype(int)
    return Image.fromarray(np.clip(cols[shift] + marks[..., None] * 9, 0, 255).astype(np.uint8))


def canvas(picture):
    """Cloth, and paint that is thicker in some places."""
    a = np.asarray(picture, float)
    weave = (np.indices((H, W)).sum(0) % 2) * 3.0 + dice.normal(0, 3.2, (H, W))
    thick = np.asarray(Image.fromarray(dice.uniform(0, 255, (22, 40)).astype(np.uint8)).resize((W, H), Image.BICUBIC), float) / 255 - 0.5
    return Image.fromarray(np.clip(a + weave[..., None] + thick[..., None] * 16, 0, 255).astype(np.uint8))


def star(draw, x, y, r, color, points=8, waist=0.15, long=0.56):
    shape = []
    for i in range(points * 2):
        q = r * ((1 if i % 4 == 0 else long) if i % 2 == 0 else waist)
        a = math.pi * i / points - math.pi / 2
        shape.append((x + q * math.cos(a), y + q * math.sin(a)))
    draw.polygon(shape, fill=color)


def small_stars(draw, count, low, color="#f4e3b8"):
    for _ in range(count):
        x, y, r = dice.uniform(0, W), dice.uniform(0, low) ** 1.0, dice.choice([1, 1, 1.6, 2.4])
        draw.ellipse((x - r, y - r, x + r, y + r), fill=color)


def big(draw_on, scale=2):
    """Draws at twice the size and shrinks, for clean edges. draw_on(draw) uses final sizes times 2."""
    sheet = Image.new("RGBA", (W * scale, H * scale), (0, 0, 0, 0))
    draw_on(ImageDraw.Draw(sheet))
    return sheet.resize((W, H), Image.LANCZOS)


def comet(picture, x, y, r, angle, length):
    """A head with a fan of tail in flat bands, as posters had it."""
    def paint(d):
        for spread, long, color in ((0.24, 1.0, "#e0603c"), (0.17, 0.92, "#f08a3c"), (0.105, 0.82, "#f8bd5a"), (0.045, 0.66, "#fff0c4")):
            tip = [(x * 2 + math.cos(angle + s) * length * 2 * long, y * 2 + math.sin(angle + s) * length * 2 * long) for s in np.linspace(-spread, spread, 9)]
            tip = [p if i % 2 == 0 else (x * 2 + (p[0] - x * 2) * 0.82, y * 2 + (p[1] - y * 2) * 0.82) for i, p in enumerate(tip)]
            side = angle + math.pi / 2
            d.polygon([(x * 2 + math.cos(side) * r * 1.6, y * 2 + math.sin(side) * r * 1.6), *reversed(tip), (x * 2 - math.cos(side) * r * 1.6, y * 2 - math.sin(side) * r * 1.6)], fill=color)
        star(d, x * 2, y * 2, r * 5.2, "#ffe9b0")
        d.ellipse((x * 2 - r * 2, y * 2 - r * 2, x * 2 + r * 2, y * 2 + r * 2), fill="#fffbe8")
    picture.alpha_composite(big(paint))


def mesa(d, x, top, base, wide, slope, color):
    pts = [(x - wide / 2 - slope, base), (x - wide / 2 - slope * 0.35, top + (base - top) * 0.45), (x - wide / 2, top + 6)]
    n = 7
    pts += [(x - wide / 2 + wide * i / n, top + dice.uniform(0, 9)) for i in range(n + 1)]
    pts += [(x + wide / 2 + slope * 0.35, top + (base - top) * 0.45), (x + wide / 2 + slope, base)]
    d.polygon([(a * 2, b * 2) for a, b in pts], fill=color)


def saguaro(d, x, base, h, color):
    w = h * 0.085
    def bar(x0, y0, x1, y1):
        d.line((x0 * 2, y0 * 2, x1 * 2, y1 * 2), fill=color, width=int(w * 4))
        for a, b in ((x0, y0), (x1, y1)):
            d.ellipse(((a - w) * 2, (b - w) * 2, (a + w) * 2, (b + w) * 2), fill=color)
    bar(x, base, x, base - h)
    bar(x, base - h * 0.4, x - h * 0.24, base - h * 0.44)
    bar(x - h * 0.24, base - h * 0.44, x - h * 0.24, base - h * 0.76)
    bar(x, base - h * 0.52, x + h * 0.22, base - h * 0.55)
    bar(x + h * 0.22, base - h * 0.55, x + h * 0.22, base - h * 0.92)


def desert():
    sky = wash([(0, "#0b1232"), (0.35, "#26245c"), (0.55, "#7a3560"), (0.68, "#d85f4a"), (0.76, "#f5a45a"), (1, "#f5a45a")]).convert("RGBA")
    d = ImageDraw.Draw(sky)
    small_stars(d, 260, H * 0.5)
    comet(sky, 455, 190, 21, math.radians(-19), 660)
    def land(d):
        d.ellipse((150 * 2, 336 * 2, 262 * 2, 448 * 2), fill="#ffe2a6")
        for x, top, wide, slope, color in ((160, 440, 190, 90, "#a8486a"), (720, 424, 250, 110, "#a8486a"), (1160, 446, 200, 90, "#a8486a"), (430, 462, 150, 80, "#7d2f58"), (985, 448, 130, 100, "#7d2f58")):
            mesa(d, x, top, 545, wide, slope, color)
        d.rectangle((0, 528 * 2, W * 2, H * 2), fill="#5a2350")
        for base, height, wave, color, turn in ((556, 22, 420, "#7a2c4e", 0), (596, 26, 560, "#4b1c47", 2), (642, 24, 480, "#2b123a", 4)):
            d.polygon([(0, H * 2)] + [(x * 2, (base - height * math.sin(x / wave * 2 * math.pi + turn)) * 2) for x in range(0, W + 1, 8)] + [(W * 2, H * 2)], fill=color)
        for x, base, h, color in ((250, 600, 112, "#2b123a"), (1052, 620, 168, "#1a0b2a"), (600, 598, 62, "#3a173f"), (90, 662, 196, "#14081f"), (1210, 640, 88, "#1a0b2a")):
            saguaro(d, x, base, h, color)
    sky.alpha_composite(big(land))
    return canvas(sky.convert("RGB"))


def heavens():
    sky = wash([(0, "#0a1030"), (0.5, "#142a5c"), (1, "#0f5564")]).convert("RGBA")
    d = ImageDraw.Draw(sky)
    small_stars(d, 420, H)
    def shapes(d):
        def planet(x, y, r, color, shade, ring=None):
            d.ellipse(((x - r) * 2, (y - r) * 2, (x + r) * 2, (y + r) * 2), fill=color)
            for i, k in enumerate((-0.45, 0.05, 0.5)):
                half = math.sqrt(1 - k * k) * r * 0.985
                d.rounded_rectangle(((x - half) * 2, (y + k * r) * 2, (x + half) * 2, (y + k * r + r * 0.17) * 2), r * 0.17, fill=shade)
            if ring:
                for wide, color_ in ((1.95, ring), (1.72, "#142a5c")):
                    pass
                pts = [(x + math.cos(a) * r * 1.95 , y + math.sin(a) * r * 0.42 - math.cos(a) * r * 0.5) for a in np.linspace(-0.42, math.pi + 0.42, 60)]
                d.line([(a * 2, b * 2) for a, b in pts], fill=ring, width=int(r * 0.3), joint="curve")
        planet(250, 210, 92, "#e2714a", "#c4502f", "#f3d38c")
        planet(1040, 470, 118, "#2fa39b", "#1d7f7c")
        planet(690, 610, 40, "#ecdcb6", "#d5bd86")
        planet(880, 120, 30, "#d9a441", "#b9842c")
        for x, y, r, color in ((560, 180, 118, "#f3d38c"), (1130, 170, 84, "#f0ead2"), (400, 520, 96, "#f0ead2"), (760, 370, 66, "#e2714a"), (90, 480, 62, "#f3d38c"), (120, 70, 44, "#8fe0da"), (1220, 330, 40, "#f3d38c"), (610, 420, 38, "#8fe0da"), (930, 280, 34, "#f0ead2"), (300, 390, 28, "#e2714a"), (860, 640, 42, "#f3d38c"), (190, 640, 48, "#8fe0da")):
            star(d, x * 2, y * 2, r * 2, color, waist=0.09, long=0.5)
        for x, y, r, turn in ((470, 330, 66, 0.4), (960, 590, 54, 2.2), (740, 70, 46, 3.6)): # Atoms
            for k in range(3):
                pts = [(x + math.cos(turn + k * math.pi / 3) * r * math.cos(a) - math.sin(turn + k * math.pi / 3) * r * 0.34 * math.sin(a), y + math.sin(turn + k * math.pi / 3) * r * math.cos(a) + math.cos(turn + k * math.pi / 3) * r * 0.34 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 60)]
                d.line([(a * 2, b * 2) for a, b in pts], fill="#d9a441", width=5)
            d.ellipse(((x - 9) * 2, (y - 9) * 2, (x + 9) * 2, (y + 9) * 2), fill="#ffe9b0")
    sky.alpha_composite(big(shapes))
    return canvas(sky.convert("RGB"))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    desert().save(OUT / "desert.jpg", quality=90)
    heavens().save(OUT / "heavens.jpg", quality=90)
