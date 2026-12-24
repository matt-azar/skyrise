#!/usr/bin/env python3
"""Paints the pictures on Cloud Pier's midway games: marquees, score reels, cards, a clown and a penny.

  tools/assets/pier_rolling.py && tools/assets/compress.py art/textures/pier_rolling    after an import

ART in game/props/pier/rolling_game.gd says where each picture is on the sheet.
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2] / "art"
OUT = ROOT / "textures/pier_rolling"
OUT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(36)
dice = random.Random(36)
CREAM, CORAL, TEAL, NAVY, BUTTER, INK = "#e6d6b2", "#b5523f", "#4b827c", "#2a3a56", "#d8a95c", "#2a2320"
S = 2 # Drawn at twice the size.


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"fonts/{name}.ttf"), int(size * S))


def noise(w, h, across, down):
    small = Image.fromarray((rng.random((max(down, 2), max(across, 2))) * 255).astype(np.uint8))
    return np.asarray(small.resize((w, h), Image.BICUBIC), np.float32) / 255


def aged(picture, amount=1.0, under="8f8474"):
    """Sun, damp and sixty years: fades, stains from the top, and flakes down to the wood."""
    w, h = picture.size
    a = np.asarray(picture.convert("RGB"), np.float32) / 255
    gray = a.mean(-1, keepdims=True)
    a = a * 0.84 + gray * 0.08 + np.array([0.075, 0.065, 0.045])
    a *= (0.9 + 0.12 * noise(w, h, w // 90, h // 90))[..., None]
    drips = np.clip(noise(w, h, w // 14, 3) * 0.7 + noise(w, h, w // 50, 2) * 0.3 - 0.58, 0, 1) * 2.0 * amount
    a *= 1 - drips[..., None] * (1 - np.array([0.52, 0.4, 0.27]))
    flakes = noise(w, h, w // 120, h // 120) * 0.42 + noise(w, h, w // 26, h // 26) * 0.33 + noise(w, h, w // 7, h // 7) * 0.25
    bare = np.clip((flakes - (0.79 - 0.09 * amount)) * 30, 0, 1)[..., None]
    wood = np.array([int(under[i:i + 2], 16) / 255 for i in (0, 2, 4)]) * (0.75 + 0.4 * noise(w, h, w // 200 + 2, h // 4))[..., None]
    a = a * (1 - bare) + wood * bare
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


class Pen:
    """Draws in final dots on a canvas twice as fine."""

    def __init__(self, w, h, color):
        self.w, self.h = w, h
        self.image = Image.new("RGB", (w * S, h * S), color)
        self.d = ImageDraw.Draw(self.image)

    def poly(self, points, color):
        self.d.polygon([(x * S, y * S) for x, y in points], color)

    def oval(self, x, y, rx, ry, color, outline=None, width=0):
        self.d.ellipse(((x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S), color, outline, int(width * S))

    def line(self, points, color, width):
        self.d.line([(x * S, y * S) for x, y in points], color, int(width * S), joint="curve")

    def rect(self, x0, y0, x1, y1, color):
        self.d.rectangle((x0 * S, y0 * S, x1 * S, y1 * S), color)

    def text(self, x, y, words, name, size, color, shade=None, most=None, anchor="mm", off=0.045):
        f = font(name, size)
        if most:
            wide = self.d.textlength(words, f) / S
            if wide > most:
                size *= most / wide
                f = font(name, size)
        if shade:
            self.d.text(((x + size * off) * S, (y + size * off) * S), words, shade, f, anchor)
        self.d.text((x * S, y * S), words, color, f, anchor)

    def rays(self, x, y, colors, count=28):
        far = self.w + self.h
        for i in range(count):
            a, b = 2 * math.pi * i / count, 2 * math.pi * (i + 1) / count
            self.poly([(x, y), (x + far * math.cos(a), y + far * math.sin(a)), (x + far * math.cos(b), y + far * math.sin(b))], colors[i % len(colors)])

    def waves(self, y, high, long, color, shift=0.0, crest=None):
        top = [(x, y - high * abs(math.sin(math.pi * (x / long + shift)))) for x in range(0, self.w + 3, 3)]
        self.poly(top + [(self.w, self.h), (0, self.h)], color)
        if crest:
            self.line(top, crest, 3)

    def border(self, color, inset=9, width=4):
        self.d.rounded_rectangle((inset * S, inset * S, (self.w - inset) * S, (self.h - inset) * S), 14 * S, None, color, width * S)

    def done(self, amount=1.0):
        return aged(self.image.resize((self.w, self.h), Image.LANCZOS), amount)


def gull(p, x, y, k, flip=1, fry=False, wing=0.0):
    """A gull in flight that has seen something to eat."""
    q = lambda pts: [(x + flip * a * k, y + b * k) for a, b in pts]
    p.poly(q([(-10, -6), (-58, -60 - wing), (-92, -52 - wing), (-60, -34), (-34, 12)]), "#8d979b")
    p.poly(q([(-58, -60 - wing), (-92, -52 - wing), (-112, -30 - wing), (-78, -40)]), "#33363a")
    p.poly(q([(-62, 14), (-100, 6), (-104, 26), (-60, 28)]), "#d9d3c2")
    p.oval(x + flip * -18 * k, y + 14 * k, 50 * k, 24 * k, "#ece4d0")
    p.poly(q([(10, 2), (38, -78 - wing), (72, -84 - wing), (62, -46), (30, 16)]), "#a5aeb0")
    p.poly(q([(38, -78 - wing), (72, -84 - wing), (98, -70 - wing), (64, -58)]), "#33363a")
    p.oval(x + flip * 34 * k, y - 4 * k, 23 * k, 20 * k, "#f2ebd8")
    p.poly(q([(52, -11), (86, -7), (84, 1), (52, 3)]), "#d99a3a")
    p.poly(q([(52, 5), (80, 7), (76, 15), (50, 9)]), "#c4842c")
    p.oval(x + flip * 40 * k, y - 9 * k, 6 * k, 6 * k, "#e8c552")
    p.oval(x + flip * 42 * k, y - 9 * k, 3 * k, 3 * k, "#1d1a18")
    p.line(q([(30, -20), (48, -14)]), "#33363a", 3 * k)
    if fry:
        p.poly(q([(70, 0), (112, -8), (113, 0), (72, 9)]), "#e4b557")


def boat(p, x, y, k, sail, hull):
    p.poly([(x - 60 * k, y), (x + 66 * k, y), (x + 44 * k, y + 24 * k), (x - 46 * k, y + 24 * k)], hull)
    p.line([(x, y), (x, y - 120 * k)], "#5a4634", 4 * k)
    p.poly([(x + 5 * k, y - 116 * k), (x + 62 * k, y - 10 * k), (x + 5 * k, y - 10 * k)], sail)
    p.poly([(x - 5 * k, y - 100 * k), (x - 44 * k, y - 10 * k), (x - 5 * k, y - 10 * k)], CREAM)


sheet = Image.new("RGB", (2048, 2048), "#6a5f50")

# The water race: a sky, a harbor and four lanes of sea.
p = Pen(2048, 740, "#c9a86e")
for i in range(60):
    c = i / 59
    p.rect(0, i * 7, 2048, i * 7 + 8, tuple(int(a * (1 - c) + b * c) for a, b in zip((94, 128, 134), (222, 178, 118))))
p.oval(1024, 420, 150, 150, "#e9cf96")
for cx, cy, k in ((260, 110, 1), (1560, 90, 1.2), (1850, 230, 0.8), (700, 200, 0.7)):
    for dx, r in ((-70, 34), (-26, 50), (34, 56), (82, 36)):
        p.oval(cx + dx * k, cy - r * 0.3 * k, r * k, r * 0.8 * k, "#ead9b4")
    p.rect(cx - 104 * k, cy + 8 * k, cx + 118 * k, cy + 34 * k, "#c9a977")
for x in range(1330, 2048, 46): # The pier, far away.
    p.line([(x, 372), (x, 440)], "#4d4a49", 5)
p.rect(1320, 362, 2048, 374, "#4d4a49")
p.oval(1500, 300, 62, 62, None, "#4d4a49", 5)
for i in range(6):
    a = i * math.pi / 6
    p.line([(1500 - 60 * math.cos(a), 300 - 60 * math.sin(a)), (1500 + 60 * math.cos(a), 300 + 60 * math.sin(a))], "#4d4a49", 3)
p.poly([(1700, 362), (1720, 290), (1790, 290), (1810, 362)], "#4d4a49")
p.poly([(1708, 290), (1755, 246), (1802, 290)], CORAL)
for i, (c, crest) in enumerate((("#5b8d88", "#a8c4b4"), ("#4b7f7c", "#93b5a7"), ("#3c6d6e", "#7fa59b"), ("#2f585e", "#6b938d"), ("#264a52", None))):
    p.waves(440 + i * 62, 24 + i * 3, 128 + i * 14, c, i * 0.37, crest)
for i in range(4): # Lanes, with marks on them.
    x = 2048 * (i - 1.5) * 0.9 / 3.6 + 1024
    p.rect(x - 15, 60, x + 15, 700, "#1d2a30")
    for j in range(1, 10):
        y = 700 - 64 * j
        p.rect(x + 22, y - 2, x + (54 if j % 3 == 0 else 38), y + 2, CREAM)
    p.poly([(x - 40, 64), (x + 40, 64), (x + 40, 24), (x - 40, 24)], CREAM)
    p.text(x, 45, "HOME", "sign", 30, CORAL)
sheet.paste(p.done(0.8), (0, 0))

# Whack-a-gull.
p = Pen(1024, 474, "#d6b06d")
p.rays(512, 330, ["#d9a855", "#e4c98f"])
p.waves(400, 16, 90, "#4b7f7c", 0.0, "#a8c4b4")
p.waves(432, 14, 76, "#2f585e", 0.4)
gull(p, 150, 300, 1.1, 1, True, 8)
gull(p, 868, 290, 1.15, -1, False)
gull(p, 900, 96, 0.55, -1, True, 14)
gull(p, 126, 90, 0.5, 1)
p.text(512, 128, "WHACK", "sign", 170, CORAL, INK)
p.text(512, 232, "~ A ~", "script", 70, NAVY)
p.text(512, 322, "GULL", "sign", 170, CORAL, INK)
p.text(512, 440, "THEY STARTED IT", "sign_light", 40, CREAM)
p.border(NAVY)
sheet.paste(p.done(), (0, 750))

# Roll-a-ball.
p = Pen(640, 407, NAVY)
p.rays(320, 250, ["#2a3a56", "#35496a"], 24)
for i in range(7):
    t = i / 6
    p.oval(70 + 480 * t, 330 - 700 * t * (1 - t), 17, 17, "#6a4a2c" if i < 6 else "#c98b4c")
for r, c in ((66, CORAL), (50, CREAM), (33, TEAL), (16, BUTTER)):
    p.oval(550, 322, r, r, c)
p.text(320, 82, "BOUNDING", "sign", 118, BUTTER, "#141c2c", 580)
p.text(300, 196, "Billy", "script", 150, CREAM, "#141c2c")
p.text(262, 350, "NINE BALLS  -  AIM HIGH", "sign_light", 34, CREAM)
p.border(BUTTER)
sheet.paste(p.done(), (1034, 750))

# The claw.
p = Pen(860, 240, TEAL)
p.waves(90, 14, 70, "#3a6a68", 0.0, "#9fc0b0")
p.waves(170, 12, 90, "#2c5458", 0.3)
for x in (76, 784):
    p.line([(x, 0), (x, 70)], INK, 5)
    p.oval(x, 82, 20, 18, "#6b4a34")
    for d in (-1, 0, 1):
        p.line([(x + d * 12, 92), (x + d * 44, 130), (x + d * 24, 176)], "#7a4a2e", 9)
p.text(430, 100, "THE DREDGER", "sign", 118, CREAM, INK, 600)
p.text(430, 188, "whatever it brings up is yours", "script", 50, BUTTER)
p.border(CREAM)
sheet.paste(p.done(), (0, 1234))

# The penny pusher.
p = Pen(860, 233, CORAL)
p.rays(430, 300, ["#a84c3b", "#b85f48"], 36)
for i in range(13):
    x = 40 + i * 65
    p.oval(x, 226 - 9 * (i % 2), 34, 34, "#8d5330")
    p.oval(x, 226 - 9 * (i % 2), 28, 28, "#b3713f")
p.text(430, 92, "COPPER TIDE", "sign", 124, CREAM, INK, 640)
p.text(430, 164, "PENNIES IN, PENNIES OUT", "sign_light", 34, BUTTER)
p.border(BUTTER)
sheet.paste(p.done(), (0, 1484))

# Behind the pennies: a wave with a moon over it.
p = Pen(800, 420, NAVY)
p.oval(640, 96, 58, 58, "#d9c48e")
p.oval(616, 84, 52, 52, NAVY)
for i in range(46):
    x, y, r = dice.uniform(20, 780), dice.uniform(12, 200), dice.uniform(1.2, 3.4)
    p.oval(x, y, r, r, "#d9c48e")
for i, c in enumerate(("#3d6f78", "#33606b", "#294f5b", "#213f4b")):
    p.waves(230 + i * 50, 34, 120 + 18 * i, c, i * 0.31, "#a9bfae" if i < 3 else None)
boat(p, 210, 208, 0.8, CORAL, "#6a4a2c")
sheet.paste(p.done(0.7), (870, 1234))

# Behind the toys: the sea bed.
p = Pen(420, 368, "#2f5e60")
for i in range(24):
    c = i / 23
    p.rect(0, i * 16, 420, i * 16 + 17, tuple(int(a * (1 - c) + b * c) for a, b in zip((92, 138, 130), (26, 52, 60))))
for x, h in ((40, 190), (84, 130), (350, 210), (388, 150), (300, 90)):
    p.line([(x + 12 * math.sin(j * 0.7), 368 - h * j / 12) for j in range(13)], "#4f6b3f", 11)
p.poly([(120, 330), (150, 250), (270, 236), (318, 300), (300, 368), (110, 368)], "#4a3a30") # Something sunk there once.
p.line([(208, 240), (190, 120)], "#4a3a30", 9)
for x, y in ((90, 80), (300, 60), (230, 110)):
    p.oval(x, y, 20, 10, BUTTER)
    p.poly([(x - 18, y), (x - 34, y - 11), (x - 34, y + 11)], BUTTER)
sheet.paste(p.done(0.7), (870, 1664))
sheet.save(OUT / "art.jpg", quality=88)

# Ten figures for the score reels, 0 at the top.
p = Pen(128, 1280, "#ded1b0")
for i in range(10):
    p.text(64, i * 128 + 64, str(i), "bold", 118, "#241f1c")
    p.line([(0, i * 128), (128, i * 128)], "#a89a7a", 1.5)
aged(p.image.resize((128, 1280), Image.LANCZOS), 0.25).save(OUT / "reel.png")

# Cards and flags, eight across. CELLS in rolling_game.gd is the same list.
CELLS = ["", "0", "5", "8", "10", "12", "15", "20", "25", "30", "35", "40", "50", "60", "100", "YOURS"]
p = Pen(1024, 256, "#e2d5b4")
for i, words in enumerate(CELLS):
    x, y = (i % 8) * 128, (i // 8) * 128
    p.rect(x, y, x + 128, y + 128, "#d8c9a4")
    p.rect(x + 6, y + 6, x + 122, y + 122, "#e6dabb")
    p.text(x + 64, y + 64, words, "sign", 96, "#8c3527" if words else INK, most=104)
aged(p.image.resize((1024, 256), Image.LANCZOS), 0.1).save(OUT / "cells.png")

# A clown's face, seen from the front. The shader wraps it over the head.
p = Pen(512, 512, "#dccfb4")
for x in (150, 362):
    p.oval(x, 300, 52, 44, "#c98a78") # Cheeks.
    p.poly([(x, 128), (x + 30, 196), (x, 262), (x - 30, 196)], "#4b7f86")
    p.oval(x, 196, 25, 29, "#efe6d0")
    p.oval(x + (6 if x < 256 else -6), 200, 13, 16, "#2a2320")
    p.oval(x + (1 if x < 256 else -11), 193, 4.5, 4.5, "#efe6d0")
    s = 1 if x < 256 else -1
    p.line([(x + s * 46 * math.cos(b), 122 - 34 * math.sin(b)) for b in np.linspace(0.35, 2.9, 14)], "#7a4232", 9)
p.oval(256, 345, 92, 66, "#a8453a") # The mouth, open wide and smiling.
p.oval(256, 352, 66, 45, "#f0e4cc")
p.oval(256, 354, 56, 39, "#17120f")
for i in range(26): # Cracks in the plaster.
    x, y, a = dice.uniform(60, 450), dice.uniform(40, 480), dice.uniform(0, 6.28)
    path = [(x, y)]
    for j in range(dice.randint(4, 13)):
        a += dice.uniform(-0.75, 0.75)
        path.append((path[-1][0] + 11 * math.cos(a), path[-1][1] + 11 * math.sin(a)))
    p.line(path, "#6d5e4c", dice.uniform(0.8, 1.9))
aged(p.image.resize((512, 512), Image.LANCZOS), 0.15, "b3a48a").save(OUT / "clown.png")

# A penny, both sides, gray. Each coin brings its own copper.
p = Pen(512, 256, "#8f8f8f")
for side in range(2):
    x = 128 + 256 * side
    p.oval(x, 128, 128, 128, "#9c9c9c")
    p.oval(x, 128, 124, 124, "#e8e8e8")
    p.oval(x, 128, 113, 113, "#a6a6a6")
    if side == 0:
        p.oval(x, 112, 66, 25, "#dcdcdc", "#707070", 2)
        p.poly([(x - 58, 112), (x - 86, 92), (x - 80, 112), (x - 86, 132)], "#d2d2d2")
        p.rect(x - 20, 136, x + 18, 148, "#d2d2d2")
        for k in (-0.5, 0.5):
            p.line([(x - 60, 112 + 25 * k), (x + 60, 112 + 25 * k)], "#8a8a8a", 2)
        p.text(x, 184, "CLOUD PIER", "sign", 32, "#e2e2e2")
    else:
        p.text(x, 104, "1", "serif_bold", 118, "#e2e2e2")
        p.text(x, 178, "PENNY", "serif_bold", 34, "#e2e2e2")
        p.text(x, 208, "1924", "serif_bold", 24, "#d2d2d2")
a = np.asarray(p.image.resize((512, 256), Image.LANCZOS), np.float32) / 255
a *= (0.72 + 0.4 * noise(512, 256, 40, 20))[..., None]
Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(OUT / "penny.png")
