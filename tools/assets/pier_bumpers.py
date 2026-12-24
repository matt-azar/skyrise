#!/usr/bin/env python3
"""Draws the bumper cars' steel floor and numbers, and the Tea Party's china, into art/textures/pier_bumpers/.

  tools/assets/pier_bumpers.py [NAME ...]    then an import, and tools/assets/compress.py art/textures/pier_bumpers
"""
import sys
from math import cos, pi, sin
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2] / "art"
OUT = ROOT / "textures/pier_bumpers"
rng = np.random.default_rng(44)


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def hexed(code):
    return tuple(int(code[i:i + 2], 16) for i in (0, 2, 4))


def noise(size, across, down):
    """Soft noise that repeats, with this many cells each way over size = (width, height)."""
    small = np.tile((rng.random((down, across)) * 255).astype(np.uint8), (3, 3))
    big = np.asarray(Image.fromarray(small).resize((size[0] * 3, size[1] * 3), Image.BICUBIC), np.float32) / 255
    return big[size[1]:2 * size[1], size[0]:2 * size[0]]


def save(name, picture, **how):
    OUT.mkdir(parents=True, exist_ok=True)
    if not isinstance(picture, Image.Image):
        picture = Image.fromarray((np.clip(picture, 0, 1) * 255).astype(np.uint8))
    picture.save(OUT / name, **(how or ({"quality": 84} if name.endswith("jpg") else {})))


def floor():
    """The whole steel floor of the bumper cars, 12.6 by 6.3 m: plates, rivets, sixty years of skids and a painted bolt."""
    W, H = 4096, 2048
    m = W / 12.6
    steel = rgb("77756f") * (0.78 + 0.2 * noise((W, H), 9, 5) + 0.14 * noise((W, H), 60, 30) + 0.14 * noise((W, H), 900, 40))[..., None]
    # The painted star, mostly worn off where the cars go.
    big = Image.new("RGBA", (W, H))
    pen = ImageDraw.Draw(big)
    cx, cy = W / 2, H / 2
    pen.ellipse([cx - 2.15 * m, cy - 2.15 * m, cx + 2.15 * m, cy + 2.15 * m], fill=(*hexed("4b7f79"), 255))
    pen.ellipse([cx - 1.95 * m, cy - 1.95 * m, cx + 1.95 * m, cy + 1.95 * m], fill=(*hexed("cfc0a0"), 255))
    pen.polygon([(cx + cos(-pi / 2 + k * pi / 8) * m * (1.85 if k % 2 == 0 else 1.0), cy + sin(-pi / 2 + k * pi / 8) * m * (1.85 if k % 2 == 0 else 1.0)) for k in range(16)], fill=(*hexed("a8503f"), 255))
    bolt = [(0.35, -1.15), (-0.62, 0.18), (-0.06, 0.18), (-0.38, 1.2), (0.66, -0.22), (0.1, -0.22)]
    pen.polygon([(cx + x * m, cy + y * m) for x, y in bolt], fill=(*hexed("d9b468"), 255))
    for side in (-1, 1): # Faded lanes at both ends.
        for k in range(5):
            x = cx + side * (3.2 + k * 0.62) * m
            pen.polygon([(x, cy - 1.5 * m), (x + 0.3 * m * side, cy - 1.5 * m), (x + 1.0 * m * side, cy), (x + 0.3 * m * side, cy + 1.5 * m), (x, cy + 1.5 * m), (x + 0.7 * m * side, cy)], fill=(*hexed("c9a05a" if k % 2 else "cfc0a0"), 255))
    paint = np.asarray(big, np.float32) / 255
    worn = noise((W, H), 14, 7) * 0.45 + noise((W, H), 90, 45) * 0.3 + noise((W, H), 420, 210) * 0.25
    keep = np.clip((0.53 - worn) * 11, 0, 1) * paint[..., 3]
    out = steel * (1 - keep[..., None] * 0.8) + paint[..., :3] * 0.8 * keep[..., None] * 0.8
    # Skids: black arcs, and bright ones where a wheel spun.
    dark = Image.new("L", (W, H))
    light = Image.new("L", (W, H))
    for i in range(330):
        pen = ImageDraw.Draw(dark if i % 3 else light)
        x, y, r = rng.uniform(0, W), rng.uniform(0, H), rng.uniform(0.5, 3.2) * m
        a = rng.uniform(0, 360)
        for lane in (0, rng.uniform(0.05, 0.6) * m):
            pen.arc([x - r - lane, y - r - lane, x + r + lane, y + r + lane], a, a + rng.uniform(15, 75), fill=int(rng.uniform(50, 170)), width=int(rng.uniform(4, 20)))
    streak = 0.45 + 0.55 * noise((W, H), 500, 250)
    out *= 1 - 0.5 * (np.asarray(dark.filter(ImageFilter.GaussianBlur(2.5)), np.float32) / 255 * streak)[..., None]
    out += 0.2 * (np.asarray(light.filter(ImageFilter.GaussianBlur(1.5)), np.float32) / 255 * streak)[..., None]
    # Plates of 1.26 by 1.05 m with a lap joint and rivets.
    seams = Image.new("L", (W, H))
    shine = Image.new("L", (W, H))
    pen, glint = ImageDraw.Draw(seams), ImageDraw.Draw(shine)
    pw, ph = W / 10, H / 6
    for i in range(1, 10):
        pen.line([(i * pw, 0), (i * pw, H)], fill=230, width=5)
    for j in range(1, 6):
        pen.line([(0, j * ph), (W, j * ph)], fill=230, width=5)
    for i in range(11):
        for j in range(60):
            for side in (-16, 16):
                x, y = i * pw + side, (j + 0.5) * H / 60
                pen.ellipse([x - 5, y - 5, x + 5, y + 5], fill=150)
                glint.ellipse([x - 3, y - 4, x + 2, y + 1], fill=170)
    out *= 1 - 0.75 * (np.asarray(seams.filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255)[..., None]
    out += 0.3 * (np.asarray(shine, np.float32) / 255)[..., None]
    # Rust creeping out of the edges, seams and one long puddle from the ceiling.
    Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
    edge = np.minimum(np.minimum(X, W - X), np.minimum(Y, H - Y)) / m
    seam = np.minimum(np.abs((X + pw / 2) % pw - pw / 2), np.abs((Y + ph / 2) % ph - ph / 2)) / m
    pool = np.hypot((X - W * 0.83) / m / 1.5, (Y - H * 0.3) / m / 0.9)
    want = 0.5 - 0.35 * np.exp(-edge * 3.2) - 0.14 * np.exp(-seam * 22) - 0.3 * np.exp(-pool * 1.4)
    field = noise((W, H), 22, 11) * 0.4 + noise((W, H), 130, 65) * 0.35 + noise((W, H), 700, 350) * 0.25
    rust = np.clip((field - want - 0.17) * 4, 0, 1)[..., None] * 0.8
    brown = rgb("54382a") * (0.7 + 0.7 * noise((W, H), 260, 130))[..., None]
    save("floor.jpg", out * (1 - rust) + brown * rust, quality=80)


NUMBERS = [3, 7, 12, 19, 23, 31, 58, 44]


def numbers():
    """The cars' numbers in a circle each, in the order the cars come."""
    size = 256
    sheet = Image.new("RGB", (size * 4, size * 2), hexed("cdbf9f"))
    pen = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(str(ROOT / "fonts/sign.ttf"), 168)
    for i, number in enumerate(NUMBERS):
        x, y = (i % 4 + 0.5) * size, (i // 4 + 0.5) * size
        pen.ellipse([x - 118, y - 118, x + 118, y + 118], outline=hexed("2b2622"), width=9)
        pen.text((x, y + 2), str(number), font=font, fill=hexed("2b2622"), anchor="mm")
    a = np.asarray(sheet, np.float32) / 255
    wear = noise((1024, 512), 40, 20) * 0.5 + noise((1024, 512), 160, 80) * 0.5
    a = a + (rgb("b8a988") - a) * np.clip((wear - 0.55) * 7, 0, 0.8)[..., None]
    save("numbers.png", a)


def wire():
    """Chicken wire, clear between the strands. One tile is two hexagons across and one down."""
    W, H = 512, 296
    big = Image.new("L", (W * 3, H * 3))
    pen = ImageDraw.Draw(big)
    r = H / 3 ** 0.5
    for i in range(-1, 14):
        for j in range(-1, 5):
            cx, cy = i * W / 2 * 0.75 / 0.75, j * H + (H / 2 if i % 2 else 0)
            pts = [(cx + cos(k * pi / 3) * r, cy + sin(k * pi / 3) * r) for k in range(7)]
            pen.line(pts, fill=255, width=17, joint="curve")
            pen.line(pts[1:3], fill=255, width=28)
    mask = np.asarray(big.crop((W, H, 2 * W, 2 * H)), np.float32) / 255
    tone = 0.75 + 0.5 * noise((W, H), 24, 14)[..., None]
    color = np.clip(rgb("75614f") * tone, 0, 1)
    save("wire.png", np.concatenate([color, mask[..., None]], -1))


# China. Every pattern is one row of a sheet: it repeats sideways four times round a cup, with the foot at the bottom.
ROW = 512
WIDE = 1024
CREAM = "e6dcc4"


class Row:
    """Draws at twice the size on one strip that joins up at the ends."""

    def __init__(self, ground=CREAM):
        self.picture = Image.new("RGB", (WIDE * 2, ROW * 2), hexed(ground))
        self.pen = ImageDraw.Draw(self.picture)

    def each(self, draw, x, *a, **k):
        for shift in (-WIDE * 2, 0, WIDE * 2):
            draw(x + shift, *a, **k)

    def poly(self, points, color):
        for shift in (-WIDE * 2, 0, WIDE * 2):
            self.pen.polygon([(x + shift, y) for x, y in points], fill=hexed(color))

    def line(self, points, color, width):
        for shift in (-WIDE * 2, 0, WIDE * 2):
            self.pen.line([(x + shift, y) for x, y in points], fill=hexed(color), width=width, joint="curve")

    def dot(self, x, y, r, color, ry=None):
        for shift in (-WIDE * 2, 0, WIDE * 2):
            self.pen.ellipse([x + shift - r, y - (ry or r), x + shift + r, y + (ry or r)], fill=hexed(color))

    def band(self, y0, y1, color):
        self.pen.rectangle([0, y0, WIDE * 2, y1], fill=hexed(color))

    def leaf(self, x, y, long, turn, color, fat=0.32):
        a = [(t / 10 * long, sin(pi * t / 10) * long * fat * 0.5) for t in range(11)]
        pts = a + [(u, -v) for u, v in reversed(a)]
        self.poly([(x + u * cos(turn) - v * sin(turn), y + u * sin(turn) + v * cos(turn)) for u, v in pts], color)

    def rose(self, x, y, r, colors):
        for k in range(7):
            a = k * 2 * pi / 7 + 0.3
            self.dot(x + cos(a) * r * 0.55, y + sin(a) * r * 0.55, r * 0.52, colors[k % 2])
        self.dot(x, y, r * 0.55, colors[1])
        for k, s in enumerate((0.42, 0.28, 0.14)):
            self.dot(x + s * r * 0.3 * cos(k * 2.4), y + s * r * 0.3 * sin(k * 2.4), r * s, colors[(k + 2) % len(colors)])


def roses():
    p = Row()
    p.band(0, 34, "a8874a"); p.band(60, 70, "a8874a")
    for i in range(8):
        x = 128 + i * 256
        y = 440 + (90 if i % 2 else -60)
        p.line([(x - 128 + t * 25.6, y + (60 if i % 2 == 0 else -60) * sin(t / 10 * pi) - 0 + (t / 10 - 0.5) * (150 if i % 2 == 0 else -150)) for t in range(11)], "7d8a5e", 7)
        for k in range(6):
            p.leaf(x, y, 125, k * pi / 3 + 0.4 * (i % 2), ["6f8059", "8b9669"][k % 2])
        p.rose(x, y, 74 if i % 2 else 58, ["c98a80", "b4655e", "8f4442", "d8a79a"])
        p.dot(x + 128, 760, 14, "c98a80"); p.leaf(x + 128, 745, 60, -pi / 2, "8b9669")
    p.band(850, 862, "a8874a"); p.band(960, 1024, "b4655e")
    return p


def willow():
    p = Row("e4e0d2")
    blue, pale = "35507c", "7f93b0"
    p.band(0, 88, blue)
    for i in range(32):
        p.poly([(i * 64, 12), (i * 64 + 32, 44), (i * 64, 76), (i * 64 - 32, 44)], "e4e0d2"); p.dot(i * 64, 44, 9, blue)
    p.band(108, 116, blue)
    for n in range(2):
        o = n * 1024
        for h, w in ((0, 210), (74, 160), (140, 112)): # A tall roofed tower on an island
            y = 700 - h
            p.poly([(o + 260 - w * 0.33, y), (o + 260 + w * 0.33, y), (o + 260 + w * 0.33, y - 44), (o + 260 - w * 0.33, y - 44)], pale)
            p.poly([(o + 260 - w * 0.62, y - 34), (o + 260 - w * 0.3, y - 58), (o + 260 - w * 0.16, y - 78), (o + 260 + w * 0.16, y - 78), (o + 260 + w * 0.3, y - 58), (o + 260 + w * 0.62, y - 34)], blue)
        p.dot(o + 260, 730, 260, pale, 34); p.dot(o + 230, 742, 210, blue, 14)
        p.line([(o + 500 + t * 30, 700 - 62 * sin(t / 8 * pi)) for t in range(9)], blue, 13) # A bridge
        for t in range(1, 8):
            p.line([(o + 500 + t * 30, 700 - 62 * sin(t / 8 * pi)), (o + 500 + t * 30, 716)], blue, 4)
        p.line([(o + 860, 740), (o + 850, 560), (o + 890, 420), (o + 850, 300)], blue, 18) # The willow
        for k in range(13):
            x = o + 740 + k * 19
            top = 300 + abs(k - 6) * 17
            p.line([(o + 855, 300), (x, top), (x - 6, top + 150 + (k * 37) % 90)], blue, 4)
            for j in range(7):
                p.leaf(x - 3, top + 14 + j * 24, 30, 0.7 if j % 2 else 2.4, blue)
        p.dot(o + 840, 748, 130, pale, 22)
        for k in range(4):
            p.line([(o + 470 + k * 60, 800 + 12 * (k % 2)), (o + 560 + k * 60, 800 + 12 * (k % 2))], pale, 5)
        for bx, by in ((520, 330), (590, 280)): # Two birds
            p.leaf(o + bx, by, 80, 0.5, blue); p.leaf(o + bx + 40, by + 10, 76, -0.9, blue); p.leaf(o + bx, by + 4, 46, 2.7, blue)
    p.band(870, 880, blue); p.band(950, 1024, blue)
    return p


def dots():
    p = Row("6f9d96")
    p.band(0, 40, "a8874a")
    for j in range(7):
        for i in range(16):
            p.dot(i * 128 + (64 if j % 2 else 0), 130 + j * 116, 33, "e6dcc4")
    p.band(930, 944, "e6dcc4"); p.band(970, 1024, "a8874a")
    return p


def harlequin():
    p = Row("e2d3b0")
    for j in range(-1, 5):
        for i in range(8):
            x, y = i * 256 + (128 if j % 2 else 0), 150 + j * 200
            p.poly([(x, y - 200), (x + 128, y), (x, y + 200), (x - 128, y)], "e2d3b0" if j % 2 else ["a8503f", "2f4a6a", "c9a05a", "2f4a6a"][(i + j) % 4])
    for i in range(16):
        for j in range(5):
            p.dot(i * 128, 50 + j * 200 + (0 if i % 2 else 100), 13, "a8874a")
    p.band(0, 46, "2b2a2e"); p.band(46, 58, "a8874a"); p.band(930, 942, "a8874a"); p.band(942, 1024, "2b2a2e")
    return p


def swags():
    p = Row("d9b9a4")
    p.band(0, 46, "ece2cc"); p.band(46, 56, "a8874a")
    for i in range(4):
        x = i * 512
        for lift, wide, color in ((0, 34, "ece2cc"), (0, 14, "9c4f45")):
            p.line([(x + t * 32, 170 + lift + 150 * sin(t / 16 * pi)) for t in range(17)], color, wide)
        for t in range(1, 16):
            p.dot(x + t * 32, 196 + 150 * sin(t / 16 * pi), 11, "a8874a")
        p.rose(x, 168, 50, ["ece2cc", "9c4f45", "c98a80", "ece2cc"])
        for s in (-1, 1):
            p.poly([(x, 190), (x + s * 26, 300), (x + s * 60, 330), (x + s * 16, 330)], "9c4f45")
        for k in range(10):
            a = k * pi / 5
            p.leaf(x + 256, 560, 92, a, "ece2cc" if k % 2 else "9c4f45", 0.42)
        p.dot(x + 256, 560, 24, "a8874a")
        p.leaf(x, 480, 80, pi / 2, "ece2cc"); p.leaf(x, 660, 80, -pi / 2, "ece2cc"); p.dot(x, 570, 14, "a8874a")
        for s in (-1, 1): # A scroll along the foot
            p.line([(x + 256 + s * t * 24, 790 + 26 * sin(t / 10 * 2 * pi)) for t in range(11)], "ece2cc", 10)
    p.band(880, 890, "a8874a"); p.band(960, 1024, "ece2cc")
    return p


def sprigs():
    p = Row("ddd9c6")
    p.band(0, 50, "57708f"); p.band(66, 74, "57708f")
    for j in range(4):
        for i in range(8):
            x, y = i * 256 + (128 if j % 2 else 0), 190 + j * 190
            p.line([(x, y + 62), (x + 10, y + 20), (x, y - 14)], "6f8059", 6)
            p.leaf(x + 4, y + 46, 52, -0.5, "6f8059"); p.leaf(x + 4, y + 40, 52, 3.6, "8b9669")
            for bx, by in ((0, -28), (-34, 0), (34, 2)):
                for k in range(5):
                    p.dot(x + bx + 13 * cos(k * 2 * pi / 5), y + by + 13 * sin(k * 2 * pi / 5), 10, "57708f")
                p.dot(x + bx, y + by, 7, "c9a05a")
    p.band(930, 940, "57708f"); p.band(960, 1024, "57708f")
    return p


def pot():
    """The teapot's: a wide band of roses and scallops between plain cream."""
    p = Row("e4d8bc")
    for i in range(16):
        x = i * 128 + 64
        p.dot(x, 60, 60, "a8503f"); p.dot(x, 60, 40, "e4d8bc")
        p.dot(x, 980, 60, "a8503f"); p.dot(x, 980, 40, "e4d8bc")
    p.band(0, 44, "a8503f"); p.band(996, 1024, "a8503f")
    p.band(330, 700, "4b7f79"); p.band(312, 324, "a8874a"); p.band(706, 718, "a8874a")
    for i in range(4):
        x = i * 512 + 256
        p.dot(x, 515, 156, "e4d8bc"); p.dot(x, 515, 146, "a8874a"); p.dot(x, 515, 138, "e4d8bc")
        for k in range(6):
            p.leaf(x, 515, 122, k * pi / 3 + 0.2, ["6f8059", "8b9669"][k % 2])
        p.rose(x, 515, 82, ["c98a80", "b4655e", "8f4442", "d8a79a"])
        for s in (-1, 1):
            p.leaf(x + 256, 515, 76, 0 if s > 0 else pi, "e4d8bc", 0.45); p.leaf(x + 256, 515, 110, s * pi / 2, "c9a05a", 0.3)
        p.dot(x + 256, 515, 18, "a8503f")
    return p


def plain():
    p = Row("dfd4b9")
    p.band(0, 30, "a8874a"); p.band(52, 60, "a8874a"); p.band(900, 910, "a8874a")
    for i in range(32):
        p.dot(i * 64, 96, 12, "4b7f79")
    return p


def china():
    sheet = np.concatenate([np.asarray(made().picture.resize((WIDE, ROW), Image.LANCZOS), np.float32) for made in (roses, willow, dots, harlequin, swags, sprigs, pot, plain)]) / 255
    H = sheet.shape[0]
    # Sixty years of tea: gray in the crazing, brown toward the foot of each row.
    crazed = 1 - np.clip(np.abs(noise((WIDE, H), 46, 184) - 0.5) * 60, 0, 1)
    dirt = noise((WIDE, H), 7, 28) * 0.6 + noise((WIDE, H), 40, 160) * 0.4
    low = np.tile(np.linspace(0, 1, ROW) ** 3, H // ROW)[:, None]
    sheet = sheet * (1 - 0.13 * crazed[..., None] * rgb("506070"))
    grime = np.clip((dirt - 0.5) * 1.6, 0, 1) * 0.35 + low * 0.3
    sheet = sheet * (1 - grime[..., None] * (1 - rgb("8f7452")))
    worn = np.clip((noise((WIDE, H), 90, 360) - 0.86) * 9, 0, 0.4)[..., None] # The print has rubbed thin here and there.
    save("china.jpg", sheet * (1 - worn) + rgb("d8ceb6") * worn, quality=88)


def cracks():
    """What years did to a cup, once round it: cracks in red, the staples that mended them in green, chips in blue."""
    W, H = 4096, 1024
    layers = [Image.new("L", (W, H)) for _ in range(3)]
    crack, staple, chip = (ImageDraw.Draw(l) for l in layers)

    def walk(x, y, turn, steps, width, mend):
        pts = [(x, y)]
        for i in range(steps):
            turn += rng.uniform(-0.5, 0.5)
            turn += (pi / 2 - turn) * 0.12
            x, y = x + cos(turn) * 34, y + sin(turn) * 34
            pts.append((x, y))
            if i % 7 == 4 and width > 3:
                walk(x, y, turn + rng.choice([-0.9, 0.9]), int(rng.integers(4, 10)), 3, False)
        crack.line(pts, fill=255, width=width, joint="curve")
        if mend:
            for i in range(3, len(pts) - 1, 4): # A staple lies across the crack, with a hole at each end.
                (ax, ay), (bx, by) = pts[i - 1], pts[i + 1]
                away = np.array([-(by - ay), bx - ax]) / (np.hypot(bx - ax, by - ay) + 1e-6)
                px, py = pts[i]
                a, b = (px - away[0] * 34, py - away[1] * 34), (px + away[0] * 34, py + away[1] * 34)
                staple.line([a, b], fill=255, width=13)
                for hx, hy in (a, b):
                    crack.ellipse([hx - 10, hy - 10, hx + 10, hy + 10], fill=230)
                    staple.ellipse([hx - 7, hy - 7, hx + 7, hy + 7], fill=255)

    for x, steps, mend in ((300, 21, True), (1050, 9, False), (1730, 24, True), (2500, 13, False), (3160, 18, True), (3800, 7, False)):
        walk(x, 0, pi / 2, steps, 5, mend)
    for _ in range(26): # Chips at the rim
        x, r = rng.uniform(60, W - 60), rng.uniform(8, 42)
        chip.polygon([(x + cos(a) * r * rng.uniform(0.6, 1.2), max(0, sin(a) * r * 0.6 * rng.uniform(0.6, 1.2))) for a in np.linspace(0, pi, 9)], fill=255)
    for _ in range(14):
        x, y, r = rng.uniform(60, W - 60), rng.uniform(80, H - 60), rng.uniform(5, 15)
        chip.polygon([(x + cos(a) * r * rng.uniform(0.6, 1.2), y + sin(a) * r * rng.uniform(0.6, 1.2)) for a in np.linspace(0, 2 * pi, 9)], fill=255)
    save("cracks.png", Image.merge("RGB", [l.filter(ImageFilter.GaussianBlur(0.9)).resize((W // 2, H // 2), Image.LANCZOS) for l in layers]))


def turntable():
    """The Tea Party's floor from above: boards running outward, painted like a tablecloth of lace."""
    S = 2048
    big = Image.new("RGB", (S, S), hexed("a8503f"))
    pen = ImageDraw.Draw(big)
    c = S / 2

    def ring(r0, r1, color):
        r1, r0 = r1 * c, r0 * c
        pen.ellipse([c - r1, c - r1, c + r1, c + r1], fill=hexed(color))
        return r0

    def petals(count, at, size, color, tall=1.0, shift=0.0):
        for k in range(count):
            a = (k + shift) * 2 * pi / count
            pts = [(at * c + size * c * tall * cos(t) , size * c * sin(t)) for t in np.linspace(0, 2 * pi, 24)]
            pen.polygon([(c + x * cos(a) - y * sin(a), c + x * sin(a) + y * cos(a)) for x, y in pts], fill=hexed(color))

    ring(0, 1.0, "4b7f79"); ring(0, 0.965, "c9a05a"); ring(0, 0.95, "3f6f6a")
    petals(48, 0.9, 0.045, "d8cba9"); ring(0, 0.895, "d8cba9"); petals(48, 0.875, 0.013, "3f6f6a")
    ring(0, 0.84, "a8503f"); petals(24, 0.79, 0.052, "d8cba9"); petals(24, 0.79, 0.03, "a8503f")
    petals(24, 0.735, 0.02, "c9a05a", 1.0, 0.5)
    ring(0, 0.69, "d8cba9"); petals(36, 0.655, 0.017, "a8503f", 1.5); ring(0, 0.6, "4b7f79")
    petals(18, 0.52, 0.05, "d8cba9", 1.35); petals(18, 0.52, 0.03, "4b7f79", 1.45); ring(0, 0.44, "d8cba9")
    petals(18, 0.42, 0.012, "a8503f")
    a = np.asarray(big, np.float32) / 255
    Y, X = (np.mgrid[0:S, 0:S].astype(np.float32) - c) / c
    r, turn = np.hypot(X, Y), np.arctan2(Y, X)
    boards = 72
    place = ((turn / (2 * pi) + 0.5) * boards)
    own = rng.random(boards + 1)[place.astype(int)]
    gap = np.abs(place % 1 - 0.5) * 2 # 1 at the joints
    joint = np.clip((gap - (1 - 0.0035 * boards / (2 * pi) / np.maximum(r, 0.05))) * 400 * np.maximum(r, 0.05), 0, 1)
    grain = noise((S, S), 200, 200) * 0.5 + 0.5 * own
    # Worn to the wood in the paths of the saucers and by the edge, where feet go.
    path = np.exp(-((r - 0.93) / 0.05) ** 2) * 0.12 + np.exp(-((r - 0.38) / 0.06) ** 2) * 0.12
    bare = np.clip((noise((S, S), 13, 13) * 0.35 + noise((S, S), 60, 60) * 0.3 + noise((S, S), 260, 260) * 0.25 + own * 0.12 + path - 0.57) * 12, 0, 1)[..., None]
    wood = rgb("8a7c69") * (0.65 + 0.5 * grain)[..., None]
    a = a * (0.8 + 0.12 * grain[..., None]) * (1 - bare) + wood * bare
    a *= 1 - 0.7 * joint[..., None]
    a *= 1 - 0.3 * np.clip((noise((S, S), 6, 6) - 0.5) * 2, 0, 1)[..., None]
    save("turntable.jpg", a)


def canopy():
    """The striped canvas over the Tea Party, laid flat: once round from left to right, and the middle at the top. Clear where it has torn."""
    W, H = 4096, 1024
    X = np.arange(W)[None, :] / W
    stripe = (np.floor(X * 32) % 2)[..., None] * np.ones((H, 1, 1))
    color = rgb("a6473c") * (1 - stripe) + rgb("dccfae") * stripe
    fade = 0.75 + 0.2 * noise((W, H), 9, 4) + 0.08 * noise((W, H), 700, 200)
    Y = np.arange(H)[:, None] / H
    damp = np.clip((noise((W, H), 34, 3) * 0.6 + noise((W, H), 90, 12) * 0.4 - 0.5) * 3, 0, 1) * (0.3 + 0.7 * Y)
    color = color * fade[..., None] * (1 - damp[..., None] * (1 - rgb("7d6647")) * 0.8)
    seam = (np.abs(((X * 16 + 0.5) % 1) - 0.5) < 0.004)[..., None]
    color = color * (1 - 0.45 * seam)
    holes = Image.new("L", (W, H), 255)
    pen = ImageDraw.Draw(holes)

    def tear(x, top, bottom, wide):
        """A long rip between two threads, ragged at both sides."""
        left, right = [], []
        for t in np.linspace(0, 1, 26):
            half = wide * sin(pi * min(t * 0.55 + 0.02, 1)) * rng.uniform(0.8, 1.1)
            y = top + (bottom - top) * t
            left.append((x - half + rng.uniform(-5, 5), y))
            right.append((x + half * rng.uniform(0.5, 1) + rng.uniform(-5, 5), y))
        pen.polygon(left + right[::-1], fill=0)

    tear(610, 420, 1030, 62); tear(1890, 640, 1030, 40); tear(2790, 260, 700, 34); tear(3500, 560, 1030, 95)
    for _ in range(22):
        x, y, r = rng.uniform(0, W), rng.uniform(300, H), rng.uniform(4, 15)
        pen.polygon([(x + cos(a) * r * rng.uniform(0.5, 1.3), y + sin(a) * r * rng.uniform(0.5, 1.3)) for a in np.linspace(0, 2 * pi, 9)], fill=0)
    # A patch from another tent.
    patch = (slice(560, 790), slice(1180, 1400))
    color[patch] = rgb("4b7f79") * fade[patch][..., None] * (0.92 + 0.08 * ((np.arange(220) // 18) % 2))[None, :, None]
    for edge in ((slice(566, 572), slice(1186, 1394)), (slice(778, 784), slice(1186, 1394)), (slice(566, 784), slice(1186, 1192)), (slice(566, 784), slice(1388, 1394))):
        color[edge] = rgb("cfc0a0") * 0.8
    alpha = np.asarray(holes, np.float32)[..., None] / 255
    save("canopy.png", np.concatenate([np.clip(color, 0, 1), alpha], -1))


if __name__ == "__main__":
    for made in (floor, numbers, wire, china, cracks, turntable, canopy):
        if not sys.argv[1:] or made.__name__ in sys.argv[1:]:
            made()
            print("drew", made.__name__)
