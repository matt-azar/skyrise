#!/usr/bin/env python3
"""Paints Caesar's house on the Julius Caesar floor: frescoes, mosaics, the map, the calendar, the pieces of the dream.

  tools/rome/caesar_art.py              All of them, into art/textures/rome_caesar/
  tools/rome/caesar_art.py garden dog   Only some

Everything is drawn here from scratch. Then run tools/assets/compress.py art/textures/rome_caesar.
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter, zoom
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/rome_caesar"
FONT = lambda size, name="serif_bold": ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)
RED, BLACK, OCHRE, CREAM, GREEN, BLUE = "#8a2c20", "#1d1815", "#c08a3a", "#e6d6b2", "#4f6b42", "#7fa3a6"
GOLD, DARK, WHITE = "#d9a94e", "#4a2417", "#efe6d0"


def rgb(c, a=None):
    c = c.lstrip("#")
    v = tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
    return v if a is None else (*v, a)


def blend(a, c, t):
    a, c = rgb(a) if isinstance(a, str) else a, rgb(c) if isinstance(c, str) else c
    return tuple(int(x + (y - x) * t) for x, y in zip(a, c))


def cloud(w, h, scales, seed):
    dice, out = np.random.default_rng(seed), np.zeros((h, w))
    for s, loud in scales:
        small = dice.uniform(-1, 1, (h // s + 3, w // s + 3))
        out += zoom(small, (h / (small.shape[0] - 1.0) * 1.02, w / (small.shape[1] - 1.0) * 1.02), order=1)[:h, :w] * loud
    return out


def age(image, seed=1, wear=1.0):
    """Turns a clean drawing into old plaster: blotches, brush, lost flakes, fine cracks."""
    a = np.asarray(image.convert("RGB"), float) / 255
    h, w = a.shape[:2]
    a *= (1 + 0.13 * wear * cloud(w, h, ((180, 0.5), (50, 0.35), (9, 0.3)), seed))[..., None]
    a *= (1 + 0.05 * np.random.default_rng(seed).normal(0, 1, (h, w)))[..., None]
    lost = cloud(w, h, ((130, 0.6), (33, 0.5), (8, 0.35)), seed + 5)
    edge = np.clip((lost - (1.02 - 0.12 * wear)) * 9, 0, 1)[..., None]
    a = a * (1 - edge) + np.array([0.74, 0.68, 0.57]) * edge * (0.92 + 0.08 * cloud(w, h, ((7, 1),), seed + 6))[..., None]
    crack = np.abs(cloud(w, h, ((150, 0.6), (40, 0.4), (14, 0.2)), seed + 9))
    a *= 1 - 0.4 * np.clip(1 - crack * 170, 0, 1)[..., None] * (cloud(w, h, ((90, 1),), seed + 11) > 0.1)[..., None]
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def leaf(d, x, y, long, wide, angle, color):
    c, s = math.cos(angle), math.sin(angle)
    d.polygon([(x + c * u * long - s * v * wide, y + s * u * long + c * v * wide) for u, v in ((-0.5, 0), (-0.15, 0.5), (0.2, 0.42), (0.5, 0), (0.2, -0.42), (-0.15, -0.5))], fill=color)


def bird(d, x, y, s, way, body, wing, belly, flying=False):
    """A small bird, side on. `way` is 1 facing right."""
    p = lambda u, v: (x + u * s * way, y + v * s)
    if flying:
        d.polygon([p(-0.1, -0.05), p(-0.35, -0.75), p(0.05, -0.5), p(0.22, -0.1)], fill=wing)
        d.polygon([p(0.05, 0), p(0.1, -0.7), p(0.4, -0.85), p(0.3, -0.05)], fill=blend(wing, "#ffffff", 0.18))
    d.polygon([p(-0.95, 0.12), p(-0.35, -0.12), p(-0.3, 0.14), p(-0.92, 0.24)], fill=wing)
    d.polygon([p(*q) for q in ((-0.45, 0.02), (-0.2, -0.17), (0.15, -0.2), (0.34, -0.27), (0.48, -0.17), (0.46, -0.03), (0.36, 0.12), (0.12, 0.25), (-0.2, 0.2))], fill=body)
    d.polygon([p(*q) for q in ((0.42, 0), (0.32, 0.12), (0.1, 0.24), (-0.18, 0.19), (0.05, 0.08))], fill=belly)
    if not flying:
        d.polygon([p(-0.5, 0.1), p(-0.15, -0.13), p(0.14, -0.08), p(0.02, 0.09)], fill=wing)
        for u in (-0.02, 0.1):
            d.line([p(u, 0.2), p(u + 0.02, 0.42)], fill=DARK, width=max(1, int(s * 0.03)))
    d.polygon([p(0.46, -0.16), p(0.64, -0.1), p(0.46, -0.07)], fill=DARK)
    d.ellipse([p(0.36, -0.19)[0] - s * 0.03, p(0, -0.19)[1], p(0.36, 0)[0] + s * 0.03, p(0, -0.13)[1]], fill="#120d0a")


BIRDS = [("#7c5a36", "#4c3522", "#c9a878"), ("#3e5f77", "#24384a", "#c8b48c"), ("#8d8f86", "#5b5d58", "#d8d4c2"), ("#a86f2e", "#5e3b1c", "#e0c58c"), ("#2b2a2c", "#15151a", "#6d6a62")]


# --- Frescoes

def garden():
    """A garden behind a low fence, blue-green and full of fruit. It repeats sideways."""
    w, h, dice = 2048, 1024, random.Random(4)
    image = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(image)
    for y in range(h):
        d.line([(0, y), (w, y)], fill=blend("#86aaa6", "#5f8a83", y / h))
    def around(x, r, draw): # What hangs over one side comes back on the other.
        for shift in ((-w, 0, w) if x < r or x > w - r else (0,)):
            draw(x + shift)
    for depth, (n, color, size) in enumerate(((2600, "#6f978a", 26), (3400, "#54806c", 24), (3800, "#3d6750", 22))):
        tops = [(i + dice.uniform(0.2, 0.8)) * w / (7 + depth * 2) for i in range(7 + depth * 2)]
        high = [dice.uniform(150, 420) + depth * 90 for _ in tops]
        wide = [dice.uniform(110, 190) for _ in tops]
        for tx, ty in zip(tops, high):
            around(tx, 20, lambda x, ty=ty: d.line([(x, ty), (x + dice.uniform(-12, 12), 900)], fill=blend(color, DARK, 0.55), width=12 - depth * 2))
        for _ in range(n):
            i = dice.randrange(len(tops))
            a, r = dice.uniform(0, math.tau), math.sqrt(dice.random())
            x, y = (tops[i] + math.cos(a) * r * wide[i]) % w, high[i] + 60 + math.sin(a) * r * wide[i] * (1.5 if i % 3 else 0.95)
            if y < 0 or y > 890:
                continue
            c = blend(color, "#b8c98a" if math.sin(a) < -0.2 else "#1f3a30", dice.uniform(0, 0.38))
            turn = dice.uniform(-0.6, 0.6) + (1.2 if i % 2 else 0)
            around(x, 40, lambda q, y=y, c=c, turn=turn: leaf(d, q, y, size * dice.uniform(0.7, 1.4), size * 0.42, turn, c))
        for _ in range(46 if depth else 0): # Fruit: quinces and pomegranates.
            i = dice.randrange(len(tops))
            x, y, r = (tops[i] + dice.uniform(-0.8, 0.8) * wide[i]) % w, high[i] + 60 + dice.uniform(-0.8, 1.0) * wide[i], dice.uniform(8, 13)
            c = "#d8a03a" if i % 2 else "#a83a26"
            around(x, 30, lambda q, y=y, r=r, c=c: (d.ellipse([q - r, y - r, q + r, y + r], fill=c), d.ellipse([q - r * 0.6, y - r * 0.7, q, y - r * 0.1], fill=blend(c, "#fff2c8", 0.5))))
    for _ in range(5200): # Bushes and flowers at the front.
        x = dice.uniform(0, w)
        top = 690 + 55 * math.sin(x / w * math.tau * 5) + 30 * math.sin(x / w * math.tau * 11 + 1)
        y = top + (960 - top) * math.sqrt(dice.random())
        c = blend("#2f5640", "#87a860", dice.uniform(0, 0.6) * (1 - (y - top) / 330))
        around(x, 40, lambda q, y=y, c=c: leaf(d, q, y, dice.uniform(16, 34), 9, dice.uniform(-2.4, -0.7), c))
    for _ in range(260):
        x, y, c = dice.uniform(0, w), dice.uniform(700, 900), dice.choice(["#e9dfc6", "#c84f3c", "#d9a0a0", "#e8c65a"])
        for k in range(5):
            a = k * math.tau / 5
            d.ellipse([x + 6 * math.cos(a) - 5, y + 6 * math.sin(a) - 5, x + 6 * math.cos(a) + 5, y + 6 * math.sin(a) + 5], fill=c)
        d.ellipse([x - 3, y - 3, x + 3, y + 3], fill="#e8c65a")
    step = 64 # A wicker fence in front, then a marble ledge.
    for i in range(-1, w // step + 1):
        for a, e in ((0, 1), (1, 0)):
            d.line([(i * step + a * step, 858), (i * step + e * step, 962)], fill=blend("#a98a50", DARK, 0.25 * a), width=8)
    for y in (858, 962):
        d.line([(0, y), (w, y)], fill="#b99a5c", width=11)
        d.line([(0, y + 5), (w, y + 5)], fill="#6d5530", width=3)
    d.rectangle([0, 975, w, h], fill="#cdbf9f")
    d.rectangle([0, 975, w, 983], fill="#efe4c8")
    save("garden", age(image, 3, 0.7))
    # The birds are a sheet of their own, one to a column, so that they can leave.
    sheet = Image.new("RGBA", (1024, 512))
    d = ImageDraw.Draw(sheet)
    spots = [(0.5, 120), (0.45, 300), (0.55, 210), (0.5, 70), (0.5, 345), (0.42, 170), (0.55, 260), (0.5, 100)]
    for i, (u, y) in enumerate(spots):
        body, wing, belly = BIRDS[(i * 3 + 1) % 5]
        bird(d, (i + u) * 128, y, 50, 1 if i % 3 else -1, body, wing, belly, flying=i in (0, 3, 5))
    save("birds", sheet)


def shade_column(d, x, y0, y1, r, light=CREAM, dark="#8d7046", low=None):
    for i in range(-r, r + 1):
        t = i / r
        c = blend(light, dark, min(1, abs(t + 0.35) ** 1.4 * 0.8))
        d.line([(x + i, y0), (x + i, y1)], fill=c)
        if low:
            d.line([(x + i, y1 - low), (x + i, y1)], fill=blend(RED, DARK, min(1, abs(t + 0.35) * 0.7)))
    for y, k in ((y0 - 6, 1.7), (y0 + 6, 1.35), (y1, 1.5)):
        d.rectangle([x - r * k, y - 6, x + r * k, y + 7], fill=light)
        d.line([(x - r * k, y + 7), (x + r * k, y + 7)], fill=dark, width=3)


def garland(d, x0, x1, y, drop, dice, thick=9):
    n = int(abs(x1 - x0) / 5)
    for i in range(n * 3):
        t = (i % n) / n
        x, yy = x0 + (x1 - x0) * t, y + drop * 4 * t * (1 - t)
        leaf(d, x + dice.uniform(-thick, thick) * 0.7, yy + dice.uniform(-thick, thick), 17, 6, dice.uniform(0, 3.1), blend("#3f5c38", "#93a55a", dice.random()))
        if i % 17 == 5:
            d.ellipse([x - 5, yy - 5, x + 5, yy + 5], fill=dice.choice(["#c24a30", "#dcaa48"]))


def beam(d, box, light=CREAM, dark="#8d7046", teeth=0):
    x0, y0, x1, y1 = box
    d.rectangle(box, fill=blend(light, dark, 0.25))
    d.rectangle([x0, y0, x1, y0 + (y1 - y0) * 0.3], fill=light)
    d.line([(x0, y1), (x1, y1)], fill=DARK, width=3)
    if teeth:
        for x in np.arange(x0, x1, teeth):
            d.rectangle([x, y0 + (y1 - y0) * 0.42, x + teeth * 0.5, y0 + (y1 - y0) * 0.7], fill=blend(dark, DARK, 0.3))


def stage():
    """The back wall of a theater, all doors and columns, with nobody in it."""
    w, h, dice = 1024, 1024, random.Random(8)
    image = Image.new("RGB", (w, h), rgb("#7e2b20"))
    d = ImageDraw.Draw(image)
    d.rectangle([0, 0, w, 330], fill="#6f8f92")
    for i, x0 in enumerate((-10, 734)): # Side bays, with colonnades going back.
        d.rectangle([x0, 330, x0 + 300, 860], fill="#8c9e8e")
        for k in range(5):
            q = k / 5
            x = x0 + (300 * (0.12 + 0.62 * q) if i == 0 else 300 * (0.88 - 0.62 * q))
            shade_column(d, int(x), int(400 + 60 * q), int(850 - 90 * q), int(17 - 8 * q), "#d9cba4", "#7d6a48")
        s = 1 if i == 0 else -1
        a = x0 if i == 0 else x0 + 300
        d.polygon([(a, 350), (a + s * 245, 430), (a + s * 245, 460), (a, 398)], fill="#cbb47e")
        d.polygon([(a, 860), (a + s * 245, 772), (a + s * 300, 772), (a + s * 300, 860)], fill="#9a7f55")
    d.rectangle([300, 300, 724, 860], fill="#8a2c20")
    d.rectangle([404, 430, 620, 860], fill="#2a1a14") # The royal door, ajar.
    d.polygon([(404, 430), (512, 452), (512, 838), (404, 860)], fill="#7a4a24")
    d.polygon([(620, 430), (552, 444), (552, 846), (620, 860)], fill="#8a5a2c")
    for x0, x1, y0, y1 in ((420, 496, 480, 630), (420, 496, 660, 806), (562, 610, 474, 632), (562, 610, 664, 816)):
        d.rectangle([x0, y0, x1, y1], outline=GOLD, width=5)
    for x in (478, 566):
        d.ellipse([x - 9, 640, x + 9, 658], fill=GOLD)
    d.rectangle([394, 415, 630, 432], fill=CREAM)
    for x in (330, 372, 652, 694):
        shade_column(d, x, 340, 846, 15, "#efdfb4", "#9a6f34", low=150)
    beam(d, (290, 292, 734, 334), "#f0e0b8", "#a5813f", 16)
    d.polygon([(290, 290), (440, 200), (440, 232), (344, 290)], fill="#e4cf9a") # A broken pediment
    d.polygon([(734, 290), (584, 200), (584, 232), (680, 290)], fill="#cdb47c")
    d.ellipse([478, 176, 546, 244], fill=GOLD)
    d.ellipse([488, 186, 536, 234], fill="#8a2c20")
    d.rectangle([500, 244, 524, 292], fill=CREAM)
    for x in (30, 262, 762, 994):
        shade_column(d, x, 200, 846, 20, "#e6d4a8", "#8c6a38", low=150)
    for x0, x1 in ((0, 292), (732, 1024)):
        beam(d, (x0, 152, x1, 200), "#f0e0b8", "#a5813f", 16)
        d.polygon([(x0 + 10, 150), ((x0 + x1) / 2, 78), (x1 - 10, 150)], fill="#d9c08a")
        d.polygon([(x0 + 52, 142), ((x0 + x1) / 2, 98), (x1 - 52, 142)], fill="#7e2b20")
    garland(d, 60, 236, 214, 60, dice)
    garland(d, 790, 966, 214, 60, dice)
    garland(d, 352, 672, 342, 44, dice, 7)
    for x in (146, 878): # A theater basket of figs left on each side.
        d.polygon([(x - 34, 800), (x + 34, 800), (x + 24, 846), (x - 24, 846)], fill="#b08a48")
        for k in range(7):
            d.ellipse([x - 32 + k * 9, 786 + (k % 2) * -8, x - 18 + k * 9, 804 + (k % 2) * -8], fill="#5b3148")
    beam(d, (0, 846, w, 892), "#e0cc9c", "#8c6a38")
    d.rectangle([0, 892, w, h], fill=BLACK)
    for x in range(0, w, 128):
        d.rectangle([x + 14, 910, x + 114, 1006], outline="#7e2b20", width=6)
    bird(d, 700, 268, 42, -1, *BIRDS[2])
    save("stage", age(image, 21))


def panel(name, ground, seed, subject):
    w, h, dice = 512, 1024, random.Random(seed)
    line = GOLD if ground != OCHRE else "#7e2b20"
    image = Image.new("RGB", (w, h), rgb(ground))
    d = ImageDraw.Draw(image)
    d.rectangle([0, 0, w, 96], fill=blend(ground, "#000000", 0.45) if ground != BLACK else rgb("#6e241a"))
    for i in range(8): # A frieze of palm leaves.
        x = 32 + i * 64
        for k in range(-3, 4):
            a = -math.pi / 2 + k * 0.36
            leaf(d, x + 17 * math.cos(a), 62 + 19 * math.sin(a), 32, 7, a, blend(line, CREAM, 0.3))
        d.arc([x - 32, 34, x + 32, 92], 20, 160, fill=line, width=3)
    beam(d, (0, 96, w, 124), "#ead8ac", "#a5813f", 12)
    for inset, thick, c in ((26, 5, line), (40, 2, CREAM)):
        d.rectangle([inset, 124 + inset, w - inset, 846 - inset], outline=c, width=thick)
    for x in (12, w - 13): # Spindly gilt columns, half of one on each edge.
        shade_column(d, x, 136, 836, 8, "#f0dca4", "#99702e")
        for y in range(230, 800, 95):
            leaf(d, x - 9, y, 26, 8, -2.4, "#d9a94e")
            leaf(d, x + 9, y, 26, 8, -0.7, "#d9a94e")
    beam(d, (0, 846, w, 880), "#ead8ac", "#a5813f")
    d.rectangle([0, 880, w, h], fill=BLACK if ground != BLACK else rgb("#5a1d15"))
    for i in range(4): # Marsh plants along the foot of the wall.
        for k in range(9):
            x = 64 + i * 128
            a = -math.pi / 2 + (k - 4) * 0.2
            leaf(d, x + 32 * math.cos(a), 1000 + 46 * math.sin(a), 80 - abs(k - 4) * 8, 6, a, blend("#5b7247", "#a8a860", dice.random() * 0.6))
    subject(d, w // 2, dice)
    save(name, age(image, seed + 30))


def candelabrum(d, x, dice):
    garland(d, 52, 256, 176, 74, dice)
    garland(d, 256, 460, 176, 74, dice)
    d.rectangle([x - 4, 330, x + 4, 800], fill="#e2bd66")
    for y, r in ((330, 60), (400, 26), (470, 40), (560, 22), (640, 34), (720, 20)):
        d.pieslice([x - r, y - r * 0.55, x + r, y + r * 0.55], 0, 180, fill="#d9a94e")
        d.line([(x - r, y), (x + r, y)], fill="#f6e2a4", width=4)
    for s in (-1, 1):
        d.arc([x + s * 45 - 45, 470, x + s * 45 + 45, 560], 0, 180, fill="#d9a94e", width=5)
        leaf(d, x + s * 88, 500, 40, 12, -1.5, "#b8c07a")
        d.polygon([(x, 800), (x + s * 66, 818), (x + s * 58, 800), (x, 770)], fill="#d9a94e")
    d.polygon([(x - 13, 326), (x, 262), (x + 13, 326)], fill="#f2a04a")
    d.polygon([(x - 6, 326), (x, 292), (x + 6, 326)], fill="#ffe9a8")
    for s in (-1, 1):
        bird(d, x + s * 110, 700, 40, -s, *BIRDS[dice.randrange(4)])
        d.line([(x + s * 60, 717), (x + s * 160, 717)], fill="#d9a94e", width=4)


def perch(d, x, dice):
    garland(d, 60, 452, 176, 120, dice, 11)
    for k in range(120): # A branch of cherries.
        t = dice.random()
        leaf(d, 90 + 330 * t, 520 - 90 * math.sin(t * 2.4) + dice.uniform(-32, 32), 34, 12, dice.uniform(-0.7, 0.7), blend("#4d6a3c", "#a7b56c", dice.random()))
    d.line([(90 + 330 * t, 520 - 90 * math.sin(t * 2.4)) for t in np.linspace(0, 1, 20)], fill="#5a3a22", width=6)
    for k in range(16):
        t = dice.random()
        cx, cy = 90 + 330 * t, 560 - 90 * math.sin(t * 2.4) + dice.uniform(-10, 34)
        d.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], fill="#d96a4a")
        d.ellipse([cx - 5, cy - 6, cx, cy - 1], fill="#ffd9c0")
    bird(d, 250, 392, 74, 1, "#4c7a94", "#2b4a60", "#e4cfa0")
    bird(d, 340, 690, 52, -1, *BIRDS[3], flying=True)


def harbor(d, x, dice):
    garland(d, 60, 452, 176, 96, dice)
    box = [92, 380, 420, 640] # A little picture hung on a painted wall.
    d.rectangle([box[0] - 16, box[1] - 16, box[2] + 16, box[3] + 16], fill="#5a1d15")
    d.rectangle([box[0] - 8, box[1] - 8, box[2] + 8, box[3] + 8], fill="#efdfb4")
    for y in range(box[1], box[3]):
        t = (y - box[1]) / (box[3] - box[1])
        d.line([(box[0], y), (box[2], y)], fill=blend("#9fbcc0", "#e4cfa4", t / 0.45) if t < 0.45 else blend("#5b8a90", "#2f5a66", (t - 0.45) / 0.55))
    d.polygon([(92, 498), (140, 452), (200, 470), (260, 440), (330, 498)], fill="#8a9a98")
    d.rectangle([270, 440, 420, 512], fill="#d8c090")
    for k in range(7):
        shade_column(d, 282 + k * 21, 452, 506, 4, "#fff0cc", "#8a6a3a")
    d.polygon([(262, 440), (345, 404), (428, 440)], fill="#a4553a")
    for bx, by, s in ((160, 560, 1.0), (300, 590, 0.7)):
        d.polygon([(bx - 44 * s, by), (bx + 44 * s, by), (bx + 28 * s, by + 18 * s), (bx - 30 * s, by + 18 * s)], fill="#4a2a1a")
        d.line([(bx, by), (bx, by - 70 * s)], fill="#3a2015", width=4)
        d.polygon([(bx + 4, by - 66 * s), (bx + 44 * s, by - 34 * s), (bx + 4, by - 10 * s)], fill="#e9dcc0")
    for k in range(40):
        yy, xx = dice.uniform(505, 636), dice.uniform(95, 390)
        d.line([(xx, yy), (xx + 24, yy)], fill="#a9c8c4", width=1)
    for s in (-1, 1):
        d.line([(x + s * 60, 364), (x, 316)], fill="#5a1d15", width=4)
    bird(d, 256, 730, 58, 1, *BIRDS[0])
    d.line([(150, 755), (370, 755)], fill="#5a1d15", width=5)


def panels():
    panel("panel_red", RED, 1, candelabrum)
    panel("panel_black", BLACK, 2, perch)
    panel("panel_ochre", OCHRE, 3, harbor)


def shrine():
    """The two snakes who look after a kitchen, and their egg."""
    image = Image.new("RGB", (512, 512), rgb("#e6d6b2"))
    d, dice = ImageDraw.Draw(image), random.Random(5)
    for k in range(260):
        leaf(d, dice.uniform(0, 512), 512 - abs(dice.gauss(0, 70)), 44, 10, -1.57 + dice.uniform(-0.6, 0.6), blend("#4f6b42", "#93a55a", dice.random()))
    garland(d, 20, 256, 24, 90, dice, 11)
    garland(d, 256, 492, 24, 90, dice, 11)
    for s in (-1, 1):
        points = [(256 + s * (225 - 150 * t), 400 - 130 * t + 34 * math.sin(t * 14)) for t in np.linspace(0, 1, 60)]
        for i, (x, y) in enumerate(points):
            r = 4 + 12 * math.sin(min(1, i / 40) * 1.57)
            d.ellipse([x - r, y - r, x + r, y + r], fill="#a4552c" if i % 4 else "#e0b45a")
        x, y = points[-1]
        d.ellipse([x - 19, y - 13, x + 19, y + 13], fill="#a4552c")
        d.polygon([(x - s * 4, y - 12), (x + s * 9, y - 32), (x + s * 14, y - 8)], fill="#c83c28")
        d.line([(x - s * 16, y + 3), (x - s * 34, y + 6)], fill="#c83c28", width=3)
    d.rectangle([218, 300, 294, 420], fill="#cdbf9f")
    beam(d, (208, 286, 304, 306))
    beam(d, (208, 414, 304, 432))
    d.ellipse([242, 258, 270, 292], fill="#f4ead0")
    save("shrine", age(image, 77))


# --- Mosaics

def tesserae(image, across, seed=1, grout="#6d6455", size=1024):
    """Lays a drawing as small stones, in rows that wander a little."""
    dice = np.random.default_rng(seed)
    src = np.asarray(image.convert("RGB").resize((size, size), Image.LANCZOS), float)
    soft = gaussian_filter(src, (2, 2, 0))
    step = size / across
    gy, gx = np.meshgrid(np.arange(across) + 0.5, np.arange(across) + 0.5, indexing="ij")
    p = np.stack([gy + 0.25 * np.sin(gx * 0.35) + dice.uniform(-0.13, 0.13, gx.shape), gx + 0.25 * np.sin(gy * 0.31) + dice.uniform(-0.13, 0.13, gx.shape)], -1).reshape(-1, 2) * step
    yy, xx = np.meshgrid(np.arange(size), np.arange(size), indexing="ij")
    away, which = cKDTree(p).query(np.stack([yy, xx], -1).reshape(-1, 2), k=2, workers=1)
    at = np.clip(p.astype(int), 0, size - 1)
    colors = soft[at[:, 0], at[:, 1]] * dice.uniform(0.84, 1.12, (len(p), 1)) + dice.normal(0, 3, (len(p), 3))
    out = colors[which[:, 0]].reshape(size, size, 3)
    gap = np.clip((away[:, 1] - away[:, 0]).reshape(size, size) / (step * 0.26), 0, 1)[..., None]
    return Image.fromarray(np.clip(out * gap + np.array(rgb(grout)) * (1 - gap), 0, 255).astype(np.uint8))


def border(d, size, wide, ground=CREAM, ink=BLACK):
    """A running wave between two lines, round a square."""
    d.rectangle([0, 0, size, size], outline=ink, width=int(wide * 0.18))
    d.rectangle([wide, wide, size - wide, size - wide], outline=ink, width=int(wide * 0.14))
    n = 16
    step = (size - 2 * wide) / n
    for i in range(n):
        for turn in range(4):
            a = wide + (i + 0.5) * step
            hook = [(a - step * 0.5, wide * 0.86), (a - step * 0.36, wide * 0.42), (a, wide * 0.26), (a + step * 0.34, wide * 0.42), (a + step * 0.28, wide * 0.66), (a + step * 0.04, wide * 0.62), (a + step * 0.14, wide * 0.48), (a - step * 0.08, wide * 0.5), (a - step * 0.02, wide * 0.78), (a + step * 0.5, wide * 0.86)]
            put = {0: lambda q: q, 1: lambda q: (size - q[1], q[0]), 2: lambda q: (size - q[0], size - q[1]), 3: lambda q: (q[1], size - q[0])}[turn]
            d.polygon([put(q) for q in hook], fill=ink)


def dog():
    s = 1024
    image = Image.new("RGB", (s, s), rgb("#e2d8c0"))
    d = ImageDraw.Draw(image)
    border(d, s, 92)
    ink, mid = "#1c1917", "#5a5048"
    # A guard dog, down on its elbows, all black, with a red collar and a chain.
    body = [(238, 560), (300, 470), (420, 448), (560, 420), (690, 372), (752, 330), (800, 352), (822, 430), (806, 520), (786, 600), (800, 700), (812, 760), (752, 762), (742, 690), (718, 600), (690, 566), (560, 578), (440, 592), (380, 640), (300, 690), (296, 720), (420, 736), (420, 766), (214, 764), (214, 700), (250, 640)]
    d.polygon(body, fill=ink)
    d.polygon([(700, 560), (724, 640), (700, 700), (690, 764), (640, 764), (650, 690), (664, 620), (640, 560)], fill=mid)
    d.polygon([(330, 560), (420, 640), (470, 704), (560, 712), (560, 742), (430, 742), (340, 660)], fill=mid)
    head = [(300, 470), (256, 440), (180, 452), (150, 486), (152, 514), (214, 516), (170, 534), (180, 556), (250, 560), (320, 560), (360, 480), (330, 420)]
    d.polygon(head, fill=ink)
    d.polygon([(306, 440), (300, 372), (346, 420), (350, 456)], fill=ink)
    d.polygon([(256, 440), (258, 388), (290, 426)], fill=mid)
    d.polygon([(158, 514), (216, 516), (176, 532)], fill="#b23a28")
    for x in (166, 182, 198):
        d.polygon([(x, 512), (x + 10, 512), (x + 5, 524)], fill="#f4ecd8")
    d.ellipse([240, 458, 264, 476], fill="#f4ecd8")
    d.ellipse([246, 461, 258, 473], fill="#b23a28")
    d.line([(334, 432), (392, 560)], fill="#b23a28", width=26)
    for t in np.linspace(0, 1, 13):
        x, y = 392 + 470 * t, 570 + 150 * math.sin(t * 3.1) * 0.9 + 90 * t
        d.ellipse([x - 19, y - 11, x + 19, y + 11], outline="#8a6a3a", width=8)
    d.line([(806, 420), (870, 340), (880, 250), (846, 220)], fill=ink, width=24, joint="curve")
    d.text((s / 2, 880), "CAVE CANEM", font=FONT(112), fill=ink, anchor="mm")
    save("dog", tesserae(image, 176, 2))


def sea():
    s = 1024
    image = Image.new("RGB", (s, s), rgb("#24424c"))
    d, dice = ImageDraw.Draw(image), random.Random(12)
    for _ in range(240):
        x, y = dice.uniform(100, 900), dice.uniform(100, 920)
        d.line([(x, y), (x + dice.uniform(20, 60), y)], fill=blend("#24424c", "#7fb0ac", dice.uniform(0.1, 0.45)), width=5)

    def fish(x, y, long, turn, color, tall=0.36, stripes=0):
        c, n = math.cos(turn), math.sin(turn)
        at = lambda u, v: (x + (u * c - v * n) * long, y + (u * n + v * c) * long)
        d.polygon([at(-0.42, 0), at(-0.66, -0.2), at(-0.58, 0), at(-0.66, 0.2)], fill=blend(color, "#000000", 0.3))
        d.polygon([at(-0.1, -tall * 0.4), at(0.05, -tall * 0.85), at(0.2, -tall * 0.4)], fill=blend(color, "#000000", 0.3))
        outline = [at(0.5 * math.cos(a), tall * 0.5 * math.sin(a) * (1 - 0.35 * math.cos(a + math.pi))) for a in np.linspace(0, math.tau, 26)]
        d.polygon(outline, fill=color)
        d.polygon([at(0.5 * math.cos(a), tall * 0.5 * math.sin(a) * (1 - 0.35 * math.cos(a + math.pi))) for a in np.linspace(0.1, math.pi - 0.1, 14)], fill=blend(color, "#fff4d8", 0.5))
        for k in range(stripes):
            u = -0.25 + k * 0.14
            d.line([at(u, -tall * 0.45), at(u + 0.03, tall * 0.1)], fill=blend(color, "#000000", 0.55), width=7)
        ex, ey = at(0.34, -0.05)
        d.ellipse([ex - 11, ey - 11, ex + 11, ey + 11], fill="#f4ecd8")
        d.ellipse([ex - 5, ey - 5, ex + 5, ey + 5], fill="#141210")
    # An octopus and a lobster settle something, and everyone else keeps moving.
    for k in range(8):
        a = 0.35 + k * 0.62
        points = [(500 + math.cos(a + math.sin(t * 5) * 0.35) * (40 + 190 * t), 470 + math.sin(a + math.sin(t * 5) * 0.35) * (40 + 170 * t)) for t in np.linspace(0, 1, 18)]
        for i, (x, y) in enumerate(points):
            r = 24 - i * 1.15
            d.ellipse([x - r, y - r, x + r, y + r], fill="#b0563c")
            if i % 2 and i < 14:
                d.ellipse([x - r * 0.3, y - r * 0.3, x + r * 0.3, y + r * 0.3], fill="#efc9a8")
    d.ellipse([436, 340, 566, 520], fill="#c0644a")
    for x in (474, 528):
        d.ellipse([x - 15, 452, x + 15, 482], fill="#f4ecd8")
        d.rectangle([x - 9, 463, x + 9, 471], fill="#141210")
    for k in range(7):
        d.ellipse([610 + k * 26, 560 + k * 14, 676 + k * 24, 622 + k * 12], fill="#a83a26", outline="#5e1c14", width=5)
    d.line([(620, 580), (540, 640), (470, 640)], fill="#a83a26", width=22)
    d.polygon([(476, 612), (420, 620), (396, 652), (440, 648), (400, 676), (450, 690), (484, 660)], fill="#c0482e")
    fish(230, 230, 210, 0.2, "#d9a24a", 0.42, 4)
    fish(760, 240, 230, math.pi - 0.2, "#c4664e", 0.34)
    fish(240, 760, 250, -0.25, "#8fa8a4", 0.3, 5)
    fish(600, 830, 260, 0.12, "#dcc27a", 0.38, 4)
    fish(826, 760, 160, -2.4, "#d08a78", 0.42)
    fish(200, 500, 130, 1.2, "#cfd2bc", 0.4)
    fish(560, 180, 140, 2.9, "#9ab0a2", 0.36, 3)
    d.line([(150 + 90 * t + 24 * math.sin(t * 9), 330 + 20 * math.cos(t * 7) + 14 * t) for t in np.linspace(0, 3.3, 40)], fill="#6d7a58", width=20, joint="curve")
    frame = Image.new("RGB", (s, s), rgb("#e2d8c0"))
    border(ImageDraw.Draw(frame), s, 88)
    frame.paste(image.crop((96, 96, 928, 928)), (96, 96))
    save("sea", tesserae(frame, 184, 3))


def rosette():
    """The floor round the pool: a wheel of triangles with a knot in the middle."""
    s = 1024
    image = Image.new("RGB", (s, s), rgb("#e2d8c0"))
    d = ImageDraw.Draw(image)
    border(d, s, 92)
    rings = 9
    for k in range(rings):
        r0, r1, n = 90 + (390 - 90) * k / rings, 90 + (390 - 90) * (k + 1) / rings, 24
        for i in range(n):
            a = (i + k * 0.5) * math.tau / n
            at = lambda r, q: (s / 2 + r * math.cos(q), s / 2 + r * math.sin(q))
            d.polygon([at(r0, a), at(r1, a + math.pi / n), at(r1, a - math.pi / n)], fill=[BLACK, "#8a2c20", "#b98a3c"][k % 3])
    d.ellipse([s / 2 - 396, s / 2 - 396, s / 2 + 396, s / 2 + 396], outline=ink_(), width=12)
    d.ellipse([s / 2 - 84, s / 2 - 84, s / 2 + 84, s / 2 + 84], fill="#e2d8c0", outline=ink_(), width=10)
    for turn in range(0, 180, 45):
        a = math.radians(turn)
        d.line([(s / 2 - 62 * math.cos(a), s / 2 - 62 * math.sin(a)), (s / 2 + 62 * math.cos(a), s / 2 + 62 * math.sin(a))], fill="#8a2c20", width=17)
    for x, y in ((190, 190), (834, 190), (190, 834), (834, 834)):
        for k in range(8):
            a = k * math.tau / 8
            leaf(d, x + 34 * math.cos(a), y + 34 * math.sin(a), 60, 20, a, "#8a2c20" if k % 2 else BLACK)
    save("rosette", tesserae(image, 176, 4))


def ink_():
    return BLACK


def pieces():
    """The five pieces of the dream, each a small square of mosaic: statue, spouts, blood, Romans, hands."""
    size, sheet = 512, Image.new("RGB", (1280, 256))
    for i in range(5):
        image = Image.new("RGB", (size, size), rgb(["#3d5a66", "#e2d8c0", "#e2d8c0", "#c9a05a", "#24424c"][i]))
        d = ImageDraw.Draw(image)
        if i == 0:
            d.rectangle([156, 392, 356, 470], fill="#d8cfb8")
            d.polygon([(256, 70), (204, 98), (196, 168), (140, 230), (150, 394), (362, 394), (372, 230), (316, 168), (308, 98)], fill="#efe6d0")
            for k in range(6):
                d.line([(200 + k * 24, 170), (166 + k * 36, 390)], fill="#9c937f", width=9)
            d.line([(230, 110), (240, 164)], fill="#9c937f", width=8)
        elif i == 1:
            d.ellipse([200, 300, 312, 420], fill="#7a5a30")
            for k in range(9):
                a = math.radians(-160 + k * 17.5)
                points = [(256 + math.cos(a) * 300 * t, 320 + math.sin(a) * 330 * t + 330 * t * t) for t in np.linspace(0.1, 0.92, 14)]
                d.line(points, fill="#3f7a88" if k % 2 else "#6ba4a8", width=20, joint="curve")
        elif i == 2:
            d.polygon([(256, 60)] + [(256 + 138 * math.sin(a), 316 - 138 * math.cos(a)) for a in np.linspace(0.85, math.tau - 0.85, 40)], fill="#9c1c1c")
            d.ellipse([190, 290, 236, 360], fill="#d8584a")
        elif i == 3:
            for x, y, c in ((130, 190, "#efe6d0"), (256, 150, "#8a2c20"), (382, 190, "#efe6d0")): # Cloaks, with nobody's face.
                d.polygon([(x, y - 70), (x - 44, y - 30), (x - 78, y + 250), (x + 78, y + 250), (x + 44, y - 30)], fill=c)
                d.ellipse([x - 24, y - 52, x + 24, y + 8], fill="#241a14")
                for k in (-1, 0, 1):
                    d.line([(x + k * 18, y + 30), (x + k * 40, y + 246)], fill=blend(c, "#000000", 0.35), width=8)
        else:
            for m in (-1, 1): # Two hands in the water.
                d.polygon([(256 + m * q[0], q[1]) for q in ((190, 500), (120, 500), (60, 330), (44, 190), (66, 186), (84, 280), (84, 120), (108, 116), (114, 270), (128, 100), (152, 104), (146, 276), (166, 140), (188, 146), (180, 330))], fill="#e0b48c")
            d.rectangle([0, 330, 512, 512], fill="#9c1c1c")
            for k in range(5):
                d.line([(30, 362 + k * 34), (482, 362 + k * 34)], fill="#c8483c", width=7)
        d.rectangle([0, 0, size - 1, size - 1], outline=BLACK, width=26)
        sheet.paste(tesserae(image, 40, 60 + i, size=256), (i * 256, 0))
    save("pieces", sheet)


# --- The study

COASTS = [ # Rough outlines, by eye, as [longitude, latitude].
    [(-9, 37), (-9.5, 38.7), (-8.8, 41), (-9, 43), (-6, 43.6), (-1.8, 43.4), (-1.2, 45), (-2.5, 47.3), (-4.7, 48.2), (-1.6, 48.7), (-1.5, 49.7), (0.3, 49.6), (1.7, 50.7), (3.8, 51.7), (5, 53), (8, 53.8), (8.5, 55.5), (8.3, 57), (10.5, 57.6), (10.3, 56), (10, 54.4), (12.5, 54.3), (14.5, 54), (19, 54.4), (22, 56), (42, 56), (42, 41.5),
     (38, 41), (35, 42), (31.5, 41.2), (29, 41.2), (28, 42.5), (28.7, 44), (30.5, 46), (33, 46), (33.5, 44.6), (36, 45.2), (37.5, 47), (30, 46.7), (28, 43), (28, 41.2), (26, 40.8), (24, 40.4), (23, 40.3), (24, 38), (23, 36.5), (21.5, 37), (21, 38.5), (19.4, 40.4), (19.4, 42), (16, 43.5), (13.8, 45), (12.3, 45.3), (12.4, 44.2), (14, 42.4), (16, 41.8), (18.4, 40), (17, 40.4), (16.6, 38.5), (15.8, 38), (15.8, 39.8), (13, 41.2), (10.5, 42.8), (9.5, 44.2), (7.5, 43.8), (4.5, 43.4), (3.1, 42.5), (0.5, 40.5), (-0.3, 39), (-0.6, 37.7), (-2, 36.8), (-5.4, 36.1)],
    [(-5.6, 50.1), (-3.5, 50.4), (1.2, 51.1), (1.6, 52.7), (0.2, 53.2), (-1.5, 55), (-3, 56.2), (-2, 57.6), (-3.4, 58.6), (-5, 58.5), (-6, 56.5), (-4.8, 54.8), (-3, 53.8), (-4.6, 53), (-4.4, 52), (-5, 51.7), (-3, 51.4)],
    [(-9.8, 53.5), (-8, 55), (-6, 54.8), (-6.2, 52.4), (-9.8, 51.7)],
    [(-10, 33), (-6, 35.7), (-2, 35.2), (3, 36.8), (10, 37.3), (11, 35), (10.5, 33.9), (15, 32.3), (19, 30.4), (20.2, 32.6), (23, 32.6), (29, 31), (32, 31.2), (34.4, 31.5), (35.8, 35), (36, 36.7), (32, 36.2), (30.5, 36.7), (27.5, 36.8), (26.6, 38.5), (26.5, 40.2), (29, 40.8), (31.5, 41), (35, 41.8), (38, 40.9), (42, 41.5), (42, 26), (-10, 26)],
    [(12.4, 38), (15.5, 38.2), (15.1, 36.7), (12.6, 37.6)], [(8.2, 41), (9.6, 41), (9.6, 39.2), (8.4, 39)], [(8.6, 42.6), (9.4, 43), (9.4, 41.5), (8.8, 41.6)], [(23.6, 35.5), (26.2, 35.2), (24.8, 34.9)], [(32.4, 35), (34.4, 35.6), (33.5, 34.7)],
]


def map():
    w, h = 1536, 1024
    image = Image.new("RGB", (w, h), rgb("#d6c39a"))
    d = ImageDraw.Draw(image)
    at = lambda x, y: ((x + 11) / 53 * (w - 80) + 40, (59.5 - y) / 33 * (h - 80) + 40)
    d.rectangle([40, 40, w - 40, h - 40], fill="#8fa49a")
    for k in range(700):
        x, y = random.Random(k).uniform(50, w - 80), random.Random(k + 999).uniform(50, h - 50)
        d.line([(x, y), (x + 16, y)], fill="#7d958c", width=2)
    for coast in COASTS:
        points = [at(*p) for p in coast]
        smooth = [((p[0] * (1 - t) + q[0] * t) + 5 * math.sin(i * 7.1 + t * 9), (p[1] * (1 - t) + q[1] * t) + 5 * math.cos(i * 5.3 + t * 8)) for i, (p, q) in enumerate(zip(points, points[1:] + points[:1])) for t in np.linspace(0, 1, 6, endpoint=False)]
        smooth = [(min(w - 42, max(42, x)), min(h - 42, max(42, y))) for x, y in smooth]
        d.polygon(smooth, fill="#dcc894")
        d.line(smooth + smooth[:1], fill="#5a4022", width=5, joint="curve")
    for river in ([(8, 47), (7.6, 49), (6, 51.5), (4.5, 52)], [(0.5, 43), (-0.5, 45.3)], [(4.5, 47), (0, 47.5), (-2, 47.3)], [(4.8, 46), (4.7, 43.5)], [(9, 48), (16, 48), (19, 45.5), (28.5, 45.2)], [(32, 26.2), (31, 29), (31.2, 31.2)], [(12.6, 43.6), (12.4, 41.9)]):
        d.line([at(*p) for p in river], fill="#56766e", width=6, joint="curve")
    for x, y, n in ((8, 46.2, 8), (0.8, 42.7, 6), (13.4, 43, 5), (21, 42, 5), (25, 47, 6)):
        for k in range(n):
            px, py = at(x + k * 0.9 - n * 0.45, y - 0.4 * math.sin(k))
            d.polygon([(px - 15, py + 9), (px, py - 19), (px + 15, py + 9)], fill="#a98a56", outline="#5a4022")
    for text, x, y, size, c in (("GALLIA", 2.2, 47.2, 62, RED), ("BRITANNIA", -1.6, 52.6, 34, RED), ("GERMANIA", 12, 51.2, 52, DARK), ("HISPANIA", -4.4, 40, 46, DARK), ("ITALIA", 13.6, 42.1, 30, RED), ("GRAECIA", 21.8, 39.5, 28, DARK), ("ASIA", 32, 39, 48, DARK), ("PONTVS", 37, 40.3, 28, RED), ("AFRICA", 5, 32.4, 56, DARK), ("AEGYPTVS", 28.5, 28.6, 42, RED), ("MARE NOSTRVM", 16.5, 34.6, 40, "#3c5a56"), ("OCEANVS", -8.6, 47.4, 26, "#3c5a56"), ("HIC SVNT LEONES", 15.5, 28, 28, DARK)):
        d.text(at(x, y), text, font=FONT(size), fill=c, anchor="mm")
    d.ellipse([at(12.5, 41.9)[0] - 9, at(12.5, 41.9)[1] - 9, at(12.5, 41.9)[0] + 9, at(12.5, 41.9)[1] + 9], fill=RED)
    d.rectangle([14, 14, w - 14, h - 14], outline="#7e2b20", width=12)
    d.rectangle([34, 34, w - 34, h - 34], outline=DARK, width=4)
    save("map", age(image, 50, 0.8))


MONTHS = (("IAN", 31), ("FEB", 28), ("MAR", 31), ("APR", 30), ("MAI", 31), ("IVN", 30), ("IVL", 31), ("AVG", 31), ("SEP", 30), ("OCT", 31), ("NOV", 30), ("DEC", 31))


def calendar():
    """A painted board with a peg hole for every day. The columns and rows match caesar_calendar.gd."""
    w, h = 1536, 1024
    image = Image.new("RGB", (w, h), rgb("#e6d9ba"))
    d = ImageDraw.Draw(image)
    d.rectangle([0, 0, w, 116], fill="#7e2b20")
    d.text((w / 2, 58), "FASTI   IVLIANI", font=FONT(72), fill="#efdfb4", anchor="mm")
    for m, (name, days) in enumerate(MONTHS):
        x = 64 + (w - 128) * (m + 0.5) / 12
        if m % 2:
            d.rectangle([x - 58, 122, x + 58, h - 16], fill="#dccba4")
        d.text((x, 150), name, font=FONT(38), fill="#7e2b20", anchor="mm")
        ides = 15 if name in ("MAR", "MAI", "IVL", "OCT") else 13
        for day in range(1, days + 1):
            y = 190 + (h - 220) * (day - 0.5) / 31
            mark = {1: "K", ides - 8: "N", ides: "ID"}.get(day, "")
            d.ellipse([x + 14, y - 6, x + 26, y + 6], fill="#2a1a10")
            d.text((x - 8, y), mark or str(day), font=FONT(25 if mark else 18, "serif_bold" if mark else "serif"), fill="#a02a1e" if mark else "#4a3a28", anchor="rm")
    d.rectangle([6, 6, w - 6, h - 6], outline=DARK, width=10)
    save("calendar", age(image, 62, 0.55))


def save(name, image):
    OUT.mkdir(parents=True, exist_ok=True)
    if image.mode == "RGBA":
        image.save(OUT / f"{name}.png", optimize=True)
    else:
        image.save(OUT / f"{name}.jpg", quality=84)
    print(name, image.size, flush=True)


ALL = [garden, stage, panels, shrine, dog, sea, rosette, pieces, map, calendar]
if __name__ == "__main__":
    for paint in ALL:
        if len(sys.argv) < 2 or paint.__name__ in sys.argv[1:]:
            paint()
