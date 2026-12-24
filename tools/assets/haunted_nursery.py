#!/usr/bin/env python3
"""Paints the textures of the Merrow House's nursery, doll room and bathroom.

  tools/assets/haunted_nursery.py      Writes art/textures/haunted_nursery/

Faces are seen from straight ahead: x and y of HauntedDoll's head map to the
picture's width and height. Eyes are cut out of them, for the glass behind.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/haunted_nursery"
OUT.mkdir(parents=True, exist_ok=True)
S, BIG = 512, 1536
dice = np.random.default_rng(1889)


def p(x, y):
    """Head coordinates, from -0.5 to 0.5 with y up, to a place on the big picture."""
    return ((x + 0.5) * BIG, (0.5 - y) * BIG)


def soft(at, spread, amount):
    yy, xx = np.mgrid[0:BIG, 0:BIG]
    cx, cy = p(*at)
    return amount * np.exp(-(((xx - cx) / (spread[0] * BIG)) ** 2 + ((yy - cy) / (spread[1] * BIG)) ** 2))


def tint(base, mask, color):
    return base * (1 - mask[..., None]) + np.array(color, float) * mask[..., None]


def stroke(draw, points, widths, color):
    """A brush stroke through points that changes width."""
    fine = []
    for i in range(len(points) - 1):
        for t in np.linspace(0, 1, 24):
            fine.append([points[i][k] * (1 - t) + points[i + 1][k] * t for k in (0, 1)] + [widths[i] * (1 - t) + widths[i + 1] * t])
    for x, y, w in fine:
        cx, cy = p(x, y)
        r = w * BIG / 2
        draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=color)


EYE = (0.157, 0.03)
WIDE, TALL = 0.076, 0.058


def almond(side, grow=0.0):
    cx, cy = side * EYE[0], EYE[1]
    up, down = [], []
    for i in range(41):
        t = -1 + i / 20
        lift = (1 - abs(t) ** 2.3)
        up.append((cx + t * (WIDE + grow), cy + lift * (TALL + grow)))
        down.append((cx - t * (WIDE + grow), cy - (1 - abs(t) ** 2.0) * (TALL * 0.78 + grow)))
    return up, down


def face(name, skin=(236, 206, 188), lips=(172, 62, 62), brow=(92, 58, 38), blush=0.5, smile=0.0, cracks=0, freckles=False, jaw=False, moustache=False):
    img = np.ones((BIG, BIG, 3)) * np.array(skin, float)
    yy, xx = np.mgrid[0:BIG, 0:BIG]
    img += (np.asarray(Image.fromarray((dice.random((64, 64)) * 255).astype("uint8")).resize((BIG, BIG), Image.BICUBIC))[..., None] / 255 - 0.5) * 7
    for side in (-1, 1):
        img = tint(img, soft((side * 0.215, -0.125), (0.085, 0.07), blush), (222, 112, 104))
        img = tint(img, soft((side * EYE[0], 0.075), (0.09, 0.03), 0.3), (196, 138, 120))
    img = tint(img, soft((0, -0.42), (0.07, 0.035), blush * 0.5), (222, 130, 116))
    img = tint(img, soft((0, -0.155), (0.05, 0.012), 0.35), (190, 128, 112))
    paint = Image.fromarray(img.clip(0, 255).astype("uint8"))
    d = ImageDraw.Draw(paint, "RGBA")
    for side in (-1, 1):
        d.ellipse([p(side * 0.024, -0.128)[0] - 9, p(0, -0.128)[1] - 6, p(side * 0.024, -0.128)[0] + 9, p(0, -0.128)[1] + 6], fill=(150, 70, 62, 230))
        for i in range(34): # Brows, one hair at a time.
            t = i / 33
            x = side * (0.075 + 0.17 * t)
            y = 0.128 + 0.03 * math.sin(t * math.pi * 0.85) + dice.uniform(-0.004, 0.004)
            stroke(d, [(x, y - 0.008), (x + side * 0.022, y + 0.006 - 0.012 * t)], [0.0065 * (1 - 0.6 * t), 0.002], (*brow, 215))
        up, down = almond(side, 0.004)
        stroke(d, up, [0.006 + 0.007 * math.sin(math.pi * i / 40) for i in range(41)], (*[c // 3 for c in brow], 255))
        stroke(d, down, [0.0035] * 41, (*[c // 2 + 40 for c in brow], 200))
        for i in range(15):
            t = -0.95 + i * 1.9 / 14
            cx, cy = side * EYE[0] + t * WIDE, EYE[1] + (1 - abs(t) ** 2.3) * TALL + 0.006
            stroke(d, [(cx, cy), (cx + t * 0.022, cy + 0.03)], [0.0035, 0.0012], (*[c // 3 for c in brow], 235))
            cy = EYE[1] - (1 - t * t) * TALL * 0.78 - 0.006
            stroke(d, [(cx, cy), (cx + t * 0.014, cy - 0.019)], [0.0028, 0.001], (*[c // 3 for c in brow], 200))
        stroke(d, [(side * (EYE[0] - 0.06), 0.092), (side * EYE[0], 0.103), (side * (EYE[0] + 0.07), 0.085)], [0.002, 0.004, 0.002], (170, 104, 90, 130))
        d.ellipse([p(side * 0.087, 0.022)[0] - 8, p(0, 0.022)[1] - 8, p(side * 0.087, 0.022)[0] + 8, p(0, 0.022)[1] + 8], fill=(200, 84, 76, 220))
    # A small mouth with a cupid's bow, a little open.
    m, w = -0.235, 0.066 + 0.03 * smile
    lift = 0.016 * smile
    top = [(-w, m + lift), (-0.034, m + 0.02), (-0.014, m + 0.03), (0, m + 0.022), (0.014, m + 0.03), (0.034, m + 0.02), (w, m + lift)]
    low = [(w, m + lift), (0.038, m - 0.024), (0, m - 0.034), (-0.038, m - 0.024), (-w, m + lift)]
    def curve(points):
        out = []
        for i in range(len(points) - 1):
            a, b_, c, e = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]
            for t in np.linspace(0, 1, 14):
                out.append(tuple(0.5 * (2 * b_[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b_[k] + 4 * c[k] - e[k]) * t * t + (3 * b_[k] - a[k] - 3 * c[k] + e[k]) * t ** 3) for k in (0, 1)))
        return out
    d.polygon([p(*q) for q in curve(top) + curve(low)], fill=(*lips, 255))
    inner = [(-w * 0.72, m + lift * 0.8), (0, m + 0.007), (w * 0.72, m + lift * 0.8), (0, m - 0.009 - 0.012 * smile), (-w * 0.72, m + lift * 0.8)]
    d.polygon([p(*q) for q in inner], fill=(74, 18, 22, 255))
    if smile > 0.3:
        for i in range(4):
            x = -0.02 + i * 0.0135
            d.rounded_rectangle([p(x - 0.006, 0)[0], p(0, m + 0.005)[1], p(x + 0.006, 0)[0], p(0, m - 0.006)[1]], 5, fill=(240, 236, 224, 255))
    stroke(d, [(-0.02, m - 0.02), (0.02, m - 0.02)], [0.002, 0.002], (224, 130, 122, 150))
    if freckles:
        for i in range(46):
            x, y = dice.normal(0, 0.12), -0.085 + dice.normal(0, 0.025)
            r = dice.uniform(3, 6)
            d.ellipse([p(x, y)[0] - r, p(x, y)[1] - r, p(x, y)[0] + r, p(x, y)[1] + r], fill=(176, 104, 74, 120))
    if moustache:
        for side in (-1, 1):
            stroke(d, [(side * 0.008, m + 0.05), (side * 0.06, m + 0.052), (side * 0.105, m + 0.075)], [0.018, 0.013, 0.003], (30, 20, 16, 255))
    for i in range(cracks):
        x, y, angle = [(0.12, 0.33, -1.9), (0.26, 0.12, -2.2), (-0.2, 0.4, -1.2), (-0.27, -0.05, -1.0)][i % 4]
        def crack(x, y, angle, length, wide):
            points = [(x, y)]
            for _ in range(length):
                angle += dice.normal(0, 0.38)
                x, y = x + math.cos(angle) * 0.022, y + math.sin(angle) * 0.022
                points.append((x, y))
                if dice.random() < 0.22 and length > 5:
                    crack(x, y, angle + dice.choice([-0.9, 0.9]), length // 2, wide * 0.6)
            stroke(d, points, list(np.linspace(wide, 0.001, len(points))), (58, 38, 32, 235))
        crack(x, y, angle, 13, 0.0042)
    if jaw:
        for side in (-1, 1):
            stroke(d, [(side * 0.095, m + 0.012), (side * 0.088, -0.44)], [0.004, 0.004], (70, 40, 32, 230))
    hole = Image.new("L", (BIG, BIG), 255)
    h = ImageDraw.Draw(hole)
    for side in (-1, 1):
        up, down = almond(side)
        h.polygon([p(*q) for q in up + down], fill=0)
    paint = paint.filter(ImageFilter.GaussianBlur(1.6))
    if jaw: # A second picture holds only the jaw, and the face has a gap there.
        slot = [(-0.093, m + 0.002), (0.093, m + 0.002), (0.087, -0.46), (-0.087, -0.46)]
        only = Image.new("L", (BIG, BIG), 0)
        ImageDraw.Draw(only).polygon([p(*q) for q in slot], fill=255)
        piece = paint.copy()
        piece.putalpha(only)
        piece.resize((S, S), Image.LANCZOS).save(OUT / f"face_{name}_jaw.png", optimize=True)
        h.polygon([p(*q) for q in slot], fill=0)
    paint.putalpha(hole)
    paint.resize((S, S), Image.LANCZOS).save(OUT / f"face_{name}.png", optimize=True)


def eye(name, color):
    """A glass eye wrapped round a ball: the iris in the middle, a lid over the top."""
    w, h = 512, 256
    img = Image.new("RGB", (w * 2, h * 2), (238, 234, 226))
    d = ImageDraw.Draw(img)
    cx, cy, r = w, h, 88
    d.ellipse([cx - r - 5, cy - r - 5, cx + r + 5, cy + r + 5], fill=tuple(c // 5 for c in color))
    for i in range(720): # Threads in the glass.
        a = i * math.pi / 360
        k = dice.uniform(0.55, 1.35)
        shade = tuple(int(min(c * k + 26 * dice.random(), 255)) for c in color)
        d.line([cx + math.cos(a) * 32, cy + math.sin(a) * 32, cx + math.cos(a) * r, cy + math.sin(a) * r], fill=shade, width=3)
    d.ellipse([cx - 38, cy - 38, cx + 38, cy + 38], fill=(8, 7, 8))
    d.ellipse([cx - 42, cy - 52, cx - 16, cy - 26], fill=(255, 255, 255))
    d.rectangle([0, 0, w * 2, 130], fill=(226, 190, 170))
    d.rectangle([0, 126, w * 2, 138], fill=(40, 26, 20))
    img.filter(ImageFilter.GaussianBlur(1.4)).resize((w, h), Image.LANCZOS).save(OUT / f"eye_{name}.png", optimize=True)


def hair():
    x = dice.random((1, 256)) * 0.6 + np.repeat(dice.random((1, 64)), 4, axis=1) * 0.4
    img = np.repeat(x, 128, axis=0) * 90 + 150 + np.linspace(-14, 14, 128)[:, None] * np.sin(np.arange(256) / 9)
    img = np.repeat(img[..., None], 3, axis=2)
    Image.fromarray(img.clip(0, 255).astype("uint8")).save(OUT / "hair.png", optimize=True)


def prints():
    """Dress cloth. White is tinted by the material's color."""
    n = 256
    yy, xx = np.mgrid[0:n, 0:n]
    weave = 236 + 8 * ((xx // 2 + yy // 2) % 2) + dice.random((n, n)) * 8
    def out(name, img):
        Image.fromarray(img.clip(0, 255).astype("uint8")).save(OUT / f"print_{name}.png", optimize=True)
    plain = np.repeat(weave[..., None], 3, axis=2)
    out("plain", plain)
    stripe = plain.copy()
    stripe[(xx % 32) < 9] *= 0.52
    stripe[(xx % 32) == 16] *= 0.7
    out("stripe", stripe)
    check = plain.copy()
    check[(xx % 32) < 16] *= 0.68
    check[(yy % 32) < 16] *= 0.68
    out("check", check)
    big = Image.fromarray(np.repeat(np.repeat(plain, 3, 0), 3, 1).clip(0, 255).astype("uint8"))
    d = ImageDraw.Draw(big)
    for i in range(4):
        for j in range(4):
            cx, cy = (i + 0.5 * (j % 2) + 0.25) * 192, (j + 0.5) * 192
            d.line([cx, cy + 8, cx + 16, cy + 66], fill=(96, 104, 74), width=8)
            d.ellipse([cx + 8, cy + 30, cx + 36, cy + 46], fill=(96, 104, 74))
            for k in range(5):
                a = k * math.tau / 5
                d.ellipse([cx + math.cos(a) * 17 - 14, cy + math.sin(a) * 17 - 14, cx + math.cos(a) * 17 + 14, cy + math.sin(a) * 17 + 14], fill=(128, 52, 58))
            d.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], fill=(226, 180, 90))
    big.resize((n, n), Image.LANCZOS).save(OUT / "print_sprig.png", optimize=True)


def writing():
    """Words written in the steam on the bathroom mirror, white on black."""
    font = ImageFont.truetype(str(ROOT / "art/fonts/hand.ttf"), 150)
    for name, lines in {"find": ["COME AND", "FIND ME"], "cold": ["cold", "", "COLDER"], "again": ["again?"], "warm": ["she's not", "in the bath"], "who": ["who is that", "with you"]}.items():
        img = Image.new("L", (768, 768), 0)
        d = ImageDraw.Draw(img)
        y = 384 - len(lines) * 80
        for line in lines:
            wide = d.textlength(line, font=font)
            d.text((384 - wide / 2, y), line, font=font, fill=255, stroke_width=5, stroke_fill=255)
            for k in range(3): # Drips.
                x = 384 - wide / 2 + wide * dice.random()
                if line and k < 2:
                    d.line([x, y + 110, x, y + 130 + 90 * dice.random()], fill=170, width=5)
            y += 160
        img.filter(ImageFilter.GaussianBlur(3)).resize((512, 512), Image.LANCZOS).save(OUT / f"steam_{name}.png", optimize=True)


def feet():
    """The print of a small wet foot."""
    img = Image.new("L", (256, 512), 0)
    d = ImageDraw.Draw(img)
    d.ellipse([78, 330, 178, 470], fill=255)
    d.ellipse([112, 200, 176, 420], fill=255)
    d.ellipse([62, 120, 192, 270], fill=255)
    for x, y, r in ((84, 82, 27), (122, 62, 19), (151, 70, 16), (176, 88, 14), (196, 112, 12)):
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    img = img.filter(ImageFilter.GaussianBlur(7)).point(lambda v: min(255, max(0, (v - 80) * 3))).filter(ImageFilter.GaussianBlur(2)).resize((64, 128), Image.LANCZOS)
    white = Image.new("RGB", img.size, (255, 255, 255))
    white.putalpha(img)
    white.save(OUT / "foot.png", optimize=True)


def shadows():
    """The shapes the night light throws: six cut in its tin, and one more."""
    n = 768
    sheet = Image.new("L", (n * 7, n), 0)
    d = ImageDraw.Draw(sheet)
    def at(i, x, y): # x from -1 to 1, y from 0 at the foot to 2.
        return (i * n + n / 2 + x * n * 0.46, n * 0.97 - y * n * 0.46)
    def blob(i, points): d.polygon([at(i, *q) for q in points], fill=255)
    def disc(i, x, y, rx, ry=None):
        a, b = at(i, x - rx, y + (ry or rx)), at(i, x + rx, y - (ry or rx))
        d.ellipse([*a, *b], fill=255)
    def bar(i, points, wide): d.line([at(i, *q) for q in points], fill=255, width=int(wide * n * 0.46), joint="curve")
    # A rocking horse.
    disc(0, 0, 0.95, 0.42, 0.24)
    blob(0, [(0.2, 0.95), (0.42, 1.05), (0.66, 1.5), (0.5, 1.68), (0.32, 1.55), (0.1, 1.15)])
    blob(0, [(0.44, 1.68), (0.5, 1.8), (0.58, 1.66), (0.92, 1.38), (0.86, 1.26), (0.62, 1.36), (0.45, 1.4)])
    for a, b_ in ((-0.3, -0.62), (-0.24, -0.36), (0.28, 0.4), (0.32, 0.68)): bar(0, [(a, 0.9), ((a + b_) / 2, 0.55), (b_, 0.28)], 0.09)
    blob(0, [(-0.36, 1.05), (-0.62, 1.1), (-0.8, 0.7), (-0.6, 0.86), (-0.42, 0.9)])
    bar(0, [(-0.95 + 1.9 * k / 12, 0.12 + 0.3 * abs(-1 + 2 * k / 12) ** 2.2) for k in range(13)], 0.07)
    # A girl with a hoop.
    disc(1, -0.3, 1.55, 0.17)
    blob(1, [(-0.36, 1.42), (-0.2, 1.42), (-0.16, 1.1), (0.06, 0.55), (-0.66, 0.55), (-0.42, 1.1)])
    blob(1, [(-0.44, 1.7), (-0.66, 1.78), (-0.62, 1.58), (-0.4, 1.62)])
    for a, b_ in ((-0.42, -0.62), (-0.2, 0.0)): bar(1, [(a, 0.6), (b_, 0.3), (b_ + 0.03, 0.05)], 0.08)
    bar(1, [(-0.24, 1.3), (0.0, 1.12), (0.18, 1.02)], 0.07)
    d.ellipse([*at(1, 0.12, 1.0), *at(1, 0.98, 0.1)], outline=255, width=26)
    # A moth.
    for k in (-1, 1):
        blob(2, [(0, 1.3), (k * 0.35, 1.62), (k * 0.92, 1.6), (k * 0.8, 1.2), (k * 0.4, 1.0), (k * 0.62, 0.8), (k * 0.45, 0.5), (k * 0.18, 0.62), (0, 0.8)])
        bar(2, [(0, 1.4), (k * 0.14, 1.6), (k * 0.3, 1.72)], 0.025)
    disc(2, 0, 1.05, 0.08, 0.38)
    # The house.
    blob(3, [(-0.6, 0.05), (0.6, 0.05), (0.6, 0.95), (0.74, 0.95), (0.3, 1.4), (0.2, 1.4), (0.2, 1.6), (0, 1.95), (-0.2, 1.6), (-0.2, 1.4), (-0.3, 1.4), (-0.74, 0.95), (-0.6, 0.95)])
    for x, y in ((-0.36, 0.6), (0.36, 0.6), (-0.36, 0.2), (0.36, 0.2), (0, 0.65)):
        d.rectangle([*at(3, x - 0.09, y + 0.24), *at(3, x + 0.09, y)], fill=0)
    # A cat with its back up.
    bar(4, [(-0.5, 0.05), (-0.46, 0.7), (-0.2, 1.05), (0.15, 1.05), (0.36, 0.8), (0.4, 0.05)], 0.2)
    disc(4, 0.55, 0.98, 0.2)
    for k in (0.42, 0.66): blob(4, [(k - 0.08, 1.1), (k, 1.36), (k + 0.08, 1.1)])
    bar(4, [(-0.48, 0.75), (-0.74, 1.1), (-0.66, 1.5), (-0.8, 1.7)], 0.08)
    # A hare.
    disc(5, -0.05, 0.5, 0.42, 0.36)
    disc(5, 0.34, 0.95, 0.2, 0.17)
    for k in (0.2, 0.36): d.polygon([at(5, k - 0.05, 1.05), at(5, k - 0.16, 1.6), at(5, k - 0.05, 1.72), at(5, k + 0.06, 1.1)], fill=255)
    disc(5, -0.48, 0.45, 0.11)
    bar(5, [(0.2, 0.4), (0.36, 0.08), (0.52, 0.06)], 0.1)
    bar(5, [(-0.3, 0.22), (-0.1, 0.08), (0.12, 0.08)], 0.14)
    # Somebody tall.
    blob(6, [(-0.3, 0.02), (0.3, 0.02), (0.24, 0.9), (0.3, 1.42), (0.09, 1.52), (-0.09, 1.52), (-0.3, 1.42), (-0.24, 0.9)])
    disc(6, 0, 1.62, 0.11, 0.13)
    blob(6, [(-0.22, 1.69), (0.22, 1.69), (0.22, 1.73), (0.13, 1.73), (0.12, 1.99), (-0.12, 1.99), (-0.13, 1.73), (-0.22, 1.73)])
    bar(6, [(-0.27, 1.36), (-0.36, 0.95), (-0.34, 0.6)], 0.09)
    bar(6, [(0.27, 1.36), (0.36, 0.95), (0.34, 0.6)], 0.09)
    small = sheet.resize((256 * 7, 256), Image.LANCZOS)
    out = Image.new("RGB", small.size, (255, 255, 255))
    out.putalpha(small)
    out.save(OUT / "shadows.png", optimize=True)


if __name__ == "__main__":
    shadows()
    face("rose")
    face("pale", skin=(240, 224, 210), lips=(158, 50, 56), brow=(150, 110, 66), blush=0.34)
    face("crack", skin=(233, 208, 190), brow=(64, 42, 30), cracks=2)
    face("smile", smile=1.0, brow=(120, 72, 40), blush=0.62)
    face("boy", freckles=True, brow=(140, 78, 40), smile=0.4)
    face("dark", skin=(134, 88, 64), lips=(128, 40, 44), brow=(28, 20, 18), blush=0.25)
    face("dummy", skin=(226, 176, 146), lips=(168, 36, 34), brow=(30, 20, 16), blush=0.85, jaw=True, smile=0.8, moustache=True)
    for name, color in {"blue": (92, 140, 186), "brown": (120, 72, 34), "gray": (150, 160, 160), "green": (92, 134, 92)}.items():
        eye(name, color)
    hair()
    prints()
    writing()
    feet()
