#!/usr/bin/env python3
"""Draws the band's pictures: the crest on the bandstand, the head of the bass drum, the sign
of the reading circle, and the woods of the instruments. Into art/textures/jazz_band/."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/jazz_band"
NAVY, INK, COPPER, LIGHT, CREAM, CORAL = (22, 29, 58), (13, 17, 36), (196, 118, 82), (232, 166, 124), (233, 221, 192), (217, 105, 79)
dice = np.random.default_rng(1947)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def cloud(w, h, steps):
    """Soft noise from 0 to 1, a sum of (size, weight)."""
    out = np.zeros((h, w))
    for (sx, sy), k in steps:
        small = dice.random((max(h // sy, 2), max(w // sx, 2))) * 255
        out += k * np.asarray(Image.fromarray(small.astype("uint8")).resize((w, h), Image.BICUBIC), float) / 255
    return out / sum(k for _, k in steps)


def worn(image, much=0.1):
    a = np.asarray(image.convert("RGB"), float)
    h, w = a.shape[:2]
    a *= (1 - much + 2 * much * cloud(w, h, [((60, 60), 1), ((9, 9), 0.6), ((2, 2), 0.5)]))[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))


def moon(d, x, y, r, color, ground):
    """The crest: a crescent moon, and in it the sign for a rest."""
    d.ellipse([x - r, y - r, x + r, y + r], fill=color)
    d.ellipse([x - r * 0.52, y - r * 0.97, x + r * 1.28, y + r * 0.83], fill=ground)
    k, cx, cy = r * 0.0118, x + r * 0.36, y - r * 0.08
    rest = [(-14, -58), (12, -26), (17, -16), (13, -6), (1, 10), (0, 18), (18, 40), (14, 42), (2, 37), (-9, 40), (-12, 48), (-6, 60), (-10, 60), (-23, 46), (-25, 32), (-14, 22), (-1, 23), (-17, 2), (-20, -6), (-14, -18), (-3, -31), (-4, -40), (-18, -56)]
    pts = []
    for i in range(len(rest)): # Rounded
        a, b = rest[i], rest[(i + 1) % len(rest)]
        pts += [(cx + (a[0] * (1 - t) + b[0] * t) * k, cy + (a[1] * (1 - t) + b[1] * t) * k) for t in (0.25, 0.75)]
    d.polygon(pts, fill=color)


def arched(image, text, face, center, radius, color, spread, low=False):
    n = len(text)
    widths = [face.getlength(c) for c in text]
    total = sum(widths) + spread * (n - 1)
    at = -total / 2
    for c, w in zip(text, widths):
        a = (at + w / 2) / radius
        at += w + spread
        tile = Image.new("L", (int(face.size * 2),) * 2, 0)
        ImageDraw.Draw(tile).text((face.size, face.size), c, font=face, fill=255, anchor="mm")
        tile = tile.rotate(-math.degrees(a) if not low else math.degrees(a), Image.BICUBIC)
        x = center[0] + math.sin(a) * radius
        y = center[1] - math.cos(a) * radius if not low else center[1] + math.cos(a) * radius
        image.paste(Image.new("RGB", tile.size, color), (int(x - face.size), int(y - face.size)), tile)


def crest():
    s = 1024
    im = Image.new("RGB", (s, s), NAVY)
    d = ImageDraw.Draw(im)
    c = (s // 2, int(s * 0.43))
    for i in range(48): # Rays, as if the sun came up behind the moon.
        if i % 2:
            a0, a1 = (2 * math.pi * (i + q) / 48 for q in (0, 1))
            d.polygon([c, (c[0] + 1100 * math.cos(a0), c[1] + 1100 * math.sin(a0)), (c[0] + 1100 * math.cos(a1), c[1] + 1100 * math.sin(a1))], fill=(30, 39, 74))
    d.ellipse([c[0] - 292, c[1] - 292, c[0] + 292, c[1] + 292], fill=INK, outline=COPPER, width=12)
    d.ellipse([c[0] - 272, c[1] - 272, c[0] + 272, c[1] + 272], outline=COPPER, width=3)
    moon(d, c[0] - 25, c[1], 205, LIGHT, INK)
    d.rectangle([0, 800, s, s], fill=INK)
    for y, w in ((792, 10), (812, 3)):
        d.rectangle([0, y, s, y + w], fill=COPPER)
    d.text((s / 2, 900), "THE LULL", font=font("deco", 138), fill=LIGHT, anchor="mm")
    for side in (0, 1):
        for k in range(4):
            x0, x1 = (24 + 0, 130 - k * 22)
            if side:
                x0, x1 = s - x1, s - x0
            d.rectangle([x0, 868 + k * 20, x1, 874 + k * 20], fill=COPPER)
    d.rectangle([5, 5, s - 6, s - 6], outline=COPPER, width=9)
    worn(im).resize((768, 768), Image.LANCZOS).save(OUT / "crest.jpg", quality=88)


def circle():
    """What the stands say while the club is hiding."""
    s = 1024
    im = Image.new("RGB", (s, s), (214, 203, 172))
    d = ImageDraw.Draw(im)
    green = (52, 78, 62)
    for q, w in ((24, 10), (46, 3)):
        d.rectangle([q, q, s - q, s - q], outline=green, width=w)
    for side in (-1, 1): # An open book
        page = [(512, 330)] + [(512 + side * x, 330 - 42 * math.sin(math.pi * x / 300)) for x in range(20, 281, 20)] + [(512 + side * 280, 560)] + [(512 + side * x, 560 - 42 * math.sin(math.pi * x / 300)) for x in range(280, 0, -20)] + [(512, 570)]
        d.polygon(page, fill=(244, 238, 220), outline=green)
        d.line(page + page[:1], fill=green, width=7)
        for k in range(6):
            line = [(512 + side * x, 366 + k * 30 - 42 * math.sin(math.pi * x / 300)) for x in range(36, 250 if k < 5 else 160, 12)]
            d.line(line, fill=(150, 150, 130), width=5)
    d.text((512, 190), "THE THURSDAY", font=font("serif_bold", 84), fill=green, anchor="mm")
    d.text((512, 690), "Reading Circle", font=font("serif_bold", 108), fill=green, anchor="mm")
    d.text((512, 800), "with quiet music", font=font("serif_italic", 66), fill=green, anchor="mm")
    d.text((512, 896), "New members welcome", font=font("serif", 46), fill=green, anchor="mm")
    worn(im, 0.06).resize((768, 768), Image.LANCZOS).save(OUT / "circle.jpg", quality=88)


def kick():
    s = 1024
    skin = 214 + 26 * cloud(s, s, [((160, 160), 1), ((30, 30), 0.6), ((3, 3), 0.25)])
    a = np.stack([skin, skin * 0.945, skin * 0.8], 2)
    y, x = np.mgrid[:s, :s] / s - 0.5
    r = np.hypot(x, y) * 2
    a *= (1 - 0.28 * np.clip((r - 0.7) / 0.3, 0, 1) ** 2)[..., None]
    im = Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
    ground = Image.new("RGB", (s, s), NAVY)
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).ellipse([212, 212, 812, 812], fill=255)
    im.paste(ground, (0, 0), mask)
    d = ImageDraw.Draw(im)
    for q, w in ((196, 8), (222, 4)):
        d.ellipse([q, q, s - q, s - q], outline=COPPER, width=w)
    moon(d, 492, 512, 215, LIGHT, NAVY)
    arched(im, "THE LULL", font("deco", 112), (512, 512), 398, NAVY, 26)
    arched(im, "LITTLE HATCH", font("deco", 74), (512, 512), 398, (150, 62, 44), 14, True)
    worn(im, 0.05).resize((768, 768), Image.LANCZOS).save(OUT / "kick.jpg", quality=88)


def woods():
    s = 512
    # Spruce: fine straight grain along the length, wider toward the edges.
    lines = np.repeat((cloud(s, 1 * 2, [((2, 1), 1), ((6, 1), 1.4), ((40, 1), 0.7)]))[:1], s, 0)
    wave = cloud(s, s, [((200, 200), 1), ((60, 300), 0.6)])
    x = (np.arange(s)[None] + (wave - 0.5) * 14).astype(int) % s
    grain = lines[0][x] * 0.75 + cloud(s, s, [((2, 60), 1)]) * 0.25
    grain = (grain - grain.min()) / (np.ptp(grain))
    a = np.stack([205 + 45 * grain, 196 + 52 * grain, 184 + 58 * grain], 2)
    tile(a).save(OUT / "spruce.jpg", quality=86)
    # Maple: stripes of flame across it.
    y, x = np.mgrid[:s, :s]
    warp = cloud(s, s, [((90, 60), 1), ((30, 30), 0.4)])
    flame = 0.5 + 0.5 * np.sin(y / s * 2 * math.pi * 22 + warp * 11)
    fine = cloud(s, s, [((3, 70), 1), ((2, 20), 0.6)])
    k = 0.62 * flame ** 1.4 * (0.4 + 0.6 * cloud(s, s, [((70, 90), 1)])) + 0.38 * fine
    a = np.stack([176 + 90 * k, 158 + 106 * k, 140 + 116 * k], 2)
    tile(a).save(OUT / "maple.jpg", quality=86)
    # Pearl: white flakes, each turned its own way.
    k = np.zeros((s, s))
    for _ in range(3):
        n = 260
        px, py, v = dice.random(n) * s, dice.random(n) * s, dice.random(n)
        yy, xx = np.mgrid[:s:2, :s:2]
        best, which = np.full(yy.shape, 1e9), np.zeros(yy.shape, int)
        for i in range(n):
            dx, dy = np.abs(xx - px[i]), np.abs(yy - py[i])
            dd = np.minimum(dx, s - dx) ** 2 + (np.minimum(dy, s - dy) * 1.8) ** 2
            near = dd < best
            best[near], which[near] = dd[near], i
        k += np.asarray(Image.fromarray((v[which] * 255).astype("uint8")).resize((s, s), Image.BICUBIC), float) / 255 / 3
    k = np.clip((k - 0.5) * 1.5 + 0.5, 0, 1)
    a = np.stack([184 + 62 * k, 180 + 62 * k, 166 + 64 * k], 2)
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(0.8)).save(OUT / "shell.jpg", quality=86)


def tile(a):
    """Melts the edges into each other, so that the picture repeats."""
    s, m = len(a), 64
    for axis in (0, 1):
        a = np.moveaxis(a, axis, 0)
        k = np.linspace(0, 1, m).reshape(-1, 1, 1)
        a[-m:] = a[-m:] * (1 - k) + a[:m][::-1] * k
        a = np.moveaxis(a, 0, axis)
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))


OUT.mkdir(parents=True, exist_ok=True)
for make in (crest, circle, kick, woods):
    make()
