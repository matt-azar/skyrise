#!/usr/bin/env python3
"""Draws the transept's pictures: tools/cathedral/transept_art.py [brass|clock|dais|plans GUTENBERG]

brass   art/pictures/cathedral_transept/brass_<name>.png: red is the metal, green what stands proud and takes the wax
clock   the clock's face, its zodiac and moon, and the painted harbor behind the procession
dais    the ring under the pendulum
plans   the drawings in the gallery. GUTENBERG holds the unpacked pictures of Eugene Viollet-le-Duc's
        Dictionnaire raisonne de l'architecture francaise (1854-1868), volumes 4 and 5, from
        gutenberg.org/ebooks/30784 and 30785 in folders v30784 and v30785. They are in the public domain.
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/cathedral_transept"
S = 2 # Drawn this much larger, for smooth edges


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(size))


def curve(points, steps=10, closed=False):
    """A smooth line through points."""
    p = [np.array(q, float) for q in points]
    n, made = len(p), []
    for i in range(n if closed else n - 1):
        a, b, c, d = (p[(i + k) % n] if closed else p[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2))
        for t in np.linspace(0, 1, steps, endpoint=False):
            made.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return made if closed else made + [tuple(p[-1])]


# --- Brasses ---------------------------------------------------------------------

BW, BH = 512, 1152


class Plate:
    """A brass being engraved. `metal` is what is there, `proud` what the burin left standing."""

    def __init__(self):
        self.metal = Image.new("L", (BW * S, BH * S), 0)
        self.proud = Image.new("L", (BW * S, BH * S), 0)
        self.m, self.p = ImageDraw.Draw(self.metal), ImageDraw.Draw(self.proud)

    def fill(self, points, edge=3.5, smooth=True, void=False):
        q = [(x * S, y * S) for x, y in (curve(points, 8, True) if smooth else points)]
        self.m.polygon(q, fill=255)
        self.p.polygon(q, fill=0 if void else 255)
        if edge:
            self.line(points + [points[0]] if not smooth else [(x / S, y / S) for x, y in q + q[:1]], edge, smooth=False)

    def line(self, points, w=3, smooth=True):
        q = [(x * S, y * S) for x, y in (curve(points) if smooth else points)]
        self.p.line(q, fill=0, width=max(1, round(w * S)), joint="curve")

    def fold(self, a, b, bend=0.0, w=5):
        """A fold: a cut that swells and dies away."""
        a, b = np.array(a, float), np.array(b, float)
        side = np.array([-(b - a)[1], (b - a)[0]]) / (np.linalg.norm(b - a) + 1e-9)
        t = np.linspace(0, 1, 26)[:, None]
        middle = a + (b - a) * t + side * bend * np.sin(math.pi * t)
        half = side * (w / 2 * np.sin(math.pi * np.minimum(t * 1.06, 1)) ** 0.7)
        self.p.polygon([tuple(q * S) for q in np.vstack([middle + half, (middle - half)[::-1]])], fill=0)

    def round(self, x, y, r, w=3, void=False):
        box = [(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S]
        self.m.ellipse(box, fill=255)
        self.p.ellipse(box, fill=0 if void else 255, outline=0, width=round(w * S))

    def hatch(self, points, step=9, angle=45, w=2):
        """Cross-hatching inside an outline, for shadow."""
        mask = Image.new("L", self.metal.size, 0)
        ImageDraw.Draw(mask).polygon([(x * S, y * S) for x, y in curve(points, 8, True)], fill=255)
        lines = Image.new("L", self.metal.size, 0)
        d = ImageDraw.Draw(lines)
        for way in (angle, angle + 90):
            c, s = math.cos(math.radians(way)), math.sin(math.radians(way))
            for k in range(-1400, 1400, step):
                x, y = BW / 2 - s * k, BH / 2 + c * k
                d.line([((x - c * 1400) * S, (y - s * 1400) * S), ((x + c * 1400) * S, (y + s * 1400) * S)], fill=255, width=w * S)
        self.proud.paste(0, mask=ImageChops.multiply(mask, lines))

    def text(self, words, y, size, x=BW / 2, face="serif_bold"):
        f = font(face, size * S)
        self.p.text((x * S, y * S), words, fill=0, font=f, anchor="mm")

    def bar(self, x1, y1, x2, y2, edge=3.0):
        self.fill([(x1, y1), (x2, y1), (x2, y2), (x1, y2)], edge, smooth=False)

    def save(self, name):
        rng = np.random.default_rng(len(name) * 77 + ord(name[0]))
        size = (BW, BH)
        metal, proud = self.metal.resize(size, Image.LANCZOS), self.proud.resize(size, Image.LANCZOS)
        # Feet have been here: scratches, and rivets.
        worn = Image.new("L", size, 0)
        d = ImageDraw.Draw(worn)
        for _ in range(70):
            x, y, a, l = rng.uniform(0, BW), rng.uniform(0, BH), rng.uniform(0, math.pi), rng.uniform(8, 60)
            d.line([(x, y), (x + math.cos(a) * l, y + math.sin(a) * l)], fill=int(rng.uniform(20, 90)), width=1)
        proud = ImageChops.subtract(proud, worn)
        Image.merge("RGB", (metal, ImageChops.multiply(metal, proud), Image.new("L", size, 0))).save(OUT / f"brass_{name}.png")


def canopy(p, x=256, wide=190, top=40, spring=330):
    """A cusped arch on thin shafts, with a crocketed gable and pinnacles."""
    for side in (-1, 1):
        sx = x + side * wide
        p.bar(sx - 13, 190, sx + 13, 945)
        p.line([(sx, 210), (sx, 930)], 2.5)
        p.fill([(sx - 13, 190), (sx, 78), (sx + 13, 190)], 3, smooth=False)
        for y in (112, 146, 176):
            for k in (-1, 1):
                p.round(sx + k * (5 + (y - 78) * 0.13), y, 6, 2)
        p.round(sx, 72, 9, 2.5)
        for y in (330, 560, 800):
            p.bar(sx - 18, y, sx + 18, y + 12, 2.5)
    # The gable, then the arch cut out of it
    p.fill([(x - wide + 13, spring), (x, top + 30), (x + wide - 13, spring), (x + wide - 13, spring + 14), (x - wide + 13, spring + 14)], 3.5, smooth=False)
    for i in range(6):
        t = (i + 0.9) / 6.9
        for k in (-1, 1):
            cx, cy = x + k * (wide - 13) * (1 - t), spring + (top + 30 - spring) * t
            p.fill([(cx, cy + 8), (cx + k * 16, cy - 2), (cx + k * 20, cy - 18), (cx + k * 8, cy - 14), (cx - k * 2, cy - 8)], 2.5)
    p.fill([(x, top - 14), (x + 11, top + 4), (x + 26, top + 8), (x + 10, top + 20), (x, top + 38), (x - 10, top + 20), (x - 26, top + 8), (x - 11, top + 4)], 2.5)
    p.round(x, 178, 33, 3.5)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        p.round(x + 13 * math.cos(a), 178 + 13 * math.sin(a), 11, 2.5, void=True)
    inner = wide - 50
    arch = [(x - inner, spring + 14)]
    for k in range(21):
        t = k / 20
        a = math.pi * (1 - t)
        arch.append((x + inner * math.cos(a), spring + 14 - (62 * math.sin(a) ** 0.8 + 11 * abs(math.sin(a * 5)))))
    arch.append((x + inner, spring + 14))
    hole = [(a * S, b * S) for a, b in arch]
    p.m.polygon(hole, fill=0)
    p.p.polygon(hole, fill=0)
    p.p.line(hole, fill=0, width=3 * S)
    rim = [(x + (a - x) * 1.07, spring + 14 + (b - spring - 14) * 1.09) for a, b in arch]
    p.line(rim[1:-1], 2.5, smooth=False)


def strip(p, lines, y=990):
    p.bar(40, y, BW - 40, y + 116, 4)
    p.line([(50, y + 10), (BW - 50, y + 10), (BW - 50, y + 106), (50, y + 106), (50, y + 10)], 2, smooth=False)
    size = 42 if len(lines) == 1 else 31
    for i, words in enumerate(lines):
        while font("serif_bold", size * S).getlength(words) > (BW - 118) * S:
            size -= 1
        p.text(words, y + 58 + (i - (len(lines) - 1) / 2) * 42, size)


def body(p, x, top, hem=925, wide=62, foot=98, folds=9, seed=1, belt=None):
    """A long gown seen from the front, and its folds."""
    r = random.Random(seed)
    waist = top + (hem - top) * 0.34
    p.fill([(x - wide * 0.55, top), (x - wide, top + 34), (x - wide * 0.86, waist), (x - foot * 0.94, hem - 70), (x - foot, hem), (x - foot * 0.5, hem + 9), (x, hem + 2), (x + foot * 0.5, hem + 9), (x + foot, hem), (x + foot * 0.94, hem - 70), (x + wide * 0.86, waist), (x + wide, top + 34), (x + wide * 0.55, top)], 4)
    for i in range(folds):
        u = (i + 0.5) / folds * 2 - 1
        y0 = waist + 14 + r.uniform(0, 90)
        p.fold((x + u * wide * 0.78, y0), (x + u * foot * 0.93, hem - r.uniform(4, 16)), -u * 9, r.uniform(4, 8))
        if i % 2:
            p.fold((x + u * wide * 0.6, top + 70), (x + u * wide * 0.72, waist - 12), u * 4, 4)
    if belt:
        p.bar(x - wide * 0.87, waist - 8, x + wide * 0.87, waist + 8, 2.5)
        for i in range(9):
            p.round(x - wide * 0.76 + i * wide * 0.19, waist, 3, 1.5)
        p.fill([(x - 8, waist + 6), (x + 8, waist + 6), (x + 6, waist + 120), (x, waist + 132), (x - 6, waist + 120)], 2.5)
    return waist


def cowl(p, x, y, r=38):
    """A hood with hatched shadow where a face would be."""
    p.fill([(x - r * 1.5, y + r * 1.75), (x - r * 1.12, y + r * 0.7), (x - r * 1.06, y - r * 0.4), (x - r * 0.5, y - r * 1.2), (x, y - r * 1.42), (x + r * 0.5, y - r * 1.2), (x + r * 1.06, y - r * 0.4), (x + r * 1.12, y + r * 0.7), (x + r * 1.5, y + r * 1.75), (x + r * 0.6, y + r * 2.15), (x, y + r * 2.25), (x - r * 0.6, y + r * 2.15)], 4)
    face = [(x - r * 0.62, y - r * 0.1), (x - r * 0.36, y - r * 0.8), (x, y - r * 1.0), (x + r * 0.36, y - r * 0.8), (x + r * 0.62, y - r * 0.1), (x + r * 0.46, y + r * 0.62), (x, y + r * 0.98), (x - r * 0.46, y + r * 0.62)]
    p.line(face + [face[0]], 4)
    p.hatch(face, 7)
    for k in (-1, 1):
        p.fold((x + k * r * 0.8, y + r * 0.2), (x + k * r * 0.95, y + r * 1.7), k * -5, 5)
        p.fold((x + k * r * 0.3, y + r * 1.15), (x + k * r * 0.55, y + r * 2.0), k * 3, 4)


def arm(p, shoulder, elbow, hand, w=27, cuff=34):
    a, b, c = (np.array(q, float) for q in (shoulder, elbow, hand))
    def off(u, v):
        d = v - u
        return np.array([-d[1], d[0]]) / np.linalg.norm(d)
    n1, n2 = off(a, b), off(b, c)
    nb = (n1 + n2) / np.linalg.norm(n1 + n2)
    end = c - (c - b) / np.linalg.norm(c - b) * 13
    p.fill([tuple(q) for q in (a + n1 * w * 0.8, b + nb * w, end + n2 * cuff * 0.72, end - n2 * cuff * 0.72, b - nb * w, a - n1 * w * 0.8)], 4)
    p.fold(tuple(a + (b - a) * 0.3), tuple(b + (c - b) * 0.55), 6, 4)
    p.fill([tuple(c + np.array(q)) for q in ((-15, -10), (0, -17), (15, -9), (16, 8), (2, 16), (-14, 9))], 3) # The hand
    for k in (-5, 2):
        p.line([tuple(c + [k - 6, 8]), tuple(c + [k + 7, 5])], 2, smooth=False)


def bell(p, x, y, s=1.0):
    p.fill([(x - 10 * s, y - 40 * s), (x + 10 * s, y - 40 * s), (x + 19 * s, y - 28 * s), (x + 23 * s, y), (x + 40 * s, y + 26 * s), (x + 40 * s, y + 33 * s), (x - 40 * s, y + 33 * s), (x - 40 * s, y + 26 * s), (x - 23 * s, y), (x - 19 * s, y - 28 * s)], 3.5, smooth=False)
    p.line([(x - 33 * s, y + 20 * s), (x + 33 * s, y + 20 * s)], 2.5, smooth=False)
    p.line([(x - 20 * s, y - 22 * s), (x + 20 * s, y - 22 * s)], 2.5, smooth=False)
    p.round(x, y + 41 * s, 8 * s, 2.5)
    p.round(x, y - 46 * s, 8 * s, 3)


def rope(p, x, y1, y2, w=9):
    p.bar(x - w / 2, y1, x + w / 2, y2, 2)
    for y in range(int(y1) + 6, int(y2) - 4, 11):
        p.line([(x - w / 2, y + 4), (x + w / 2, y - 4)], 2, smooth=False)


def boat(p, x, y, s=1.0, sail=True, sitter=False):
    f = lambda q: [(x + a * s, y + b * s) for a, b in q]
    if sail:
        p.fill(f([(-3, -112), (3, -112), (3, 0), (-3, 0)]), 2, smooth=False)
        p.fill(f([(7, -106), (48, -88), (56, -20), (7, -12)]), 3)
        p.fill(f([(-7, -100), (-40, -26), (-7, -14)]), 3)
    if sitter:
        cowl(p, x - 22 * s, y - 30 * s, 9 * s)
    p.fill(f([(-78, -12), (-40, 0), (0, 3), (44, -2), (84, -20), (66, 24), (30, 34), (-34, 34), (-62, 22)]), 3.5)
    p.line(f([(-68, 6), (-20, 15), (30, 14), (74, -2)]), 2.5)


def waves(p, x1, x2, y, h=16, rows=2):
    for r in range(rows):
        n = 7
        w = (x2 - x1) / n
        pts = [(x1, y + r * 20 + 14)]
        for i in range(n):
            a = x1 + w * i
            pts += [(a + w * 0.3, y + r * 20 + 4), (a + w * 0.62, y + r * 20 - h * 0.6), (a + w * 0.9, y + r * 20 - h * 0.2), (a + w * 0.72, y + r * 20 + 4)]
        pts += [(x2, y + r * 20 + 14), (x2, y + r * 20 + 24), (x1, y + r * 20 + 24)]
        p.fill(pts, 2.5)


def draw_brasses():
    # Maren with her lamp, and the bell over her
    p = Plate(); canopy(p)
    rope(p, 330, 372, 700); bell(p, 330, 352, 0.62)
    body(p, 256, 455, 905, 60, 104, 11, 3, belt=True)
    arm(p, (300, 505), (352, 600), (330, 508), 24)
    arm(p, (212, 505), (150, 590), (160, 478), 24)
    p.fill([(136, 505), (184, 505), (184, 512), (178, 512), (178, 566), (186, 574), (134, 574), (142, 566), (142, 512), (136, 512)], 3, smooth=False)
    p.fill([(148, 516), (172, 516), (172, 562), (148, 562)], 2.5, smooth=False, void=True)
    p.fill([(160, 520), (167, 538), (163, 554), (157, 554), (153, 538)], 1.5)
    p.fill([(136, 505), (160, 484), (184, 505)], 3, smooth=False)
    cowl(p, 256, 412, 36)
    waves(p, 90, 422, 925)
    strip(p, ["SHE KEPT THE LAMP"]); p.save("maren")
    # A shipmaster and his wife
    p = Plate(); canopy(p, wide=205)
    body(p, 176, 480, 890, 54, 76, 8, 5, belt=True); body(p, 336, 500, 890, 50, 84, 9, 8)
    arm(p, (212, 535), (238, 640), (258, 660), 21, 28); arm(p, (300, 550), (276, 648), (262, 676), 20, 27)
    arm(p, (140, 535), (112, 640), (150, 700), 21, 28); arm(p, (372, 552), (402, 650), (366, 700), 20, 27)
    p.round(150, 724, 24, 3); p.round(150, 724, 14, 2.5); p.line([(150, 712), (154, 736)], 3, smooth=False) # A compass
    p.fill([(354, 706), (382, 706), (386, 738), (368, 752), (350, 738)], 3); p.line([(354, 718), (383, 718)], 2, smooth=False) # A purse
    cowl(p, 176, 438, 33); cowl(p, 336, 462, 31)
    boat(p, 256, 950, 0.5, False); waves(p, 70, 442, 930, 12, 2)
    strip(p, ["A SHIPMASTER AND HIS WIFE", "THEY WAITED FOR EACH OTHER"]); p.save("shipmaster")
    # The baker
    p = Plate(); canopy(p)
    p.bar(343, 400, 355, 900, 3); p.fill([(318, 385), (380, 385), (386, 470), (366, 505), (332, 505), (312, 470)], 3.5)
    for x, y in ((349, 412), (349, 450)):
        p.round(x, y, 20, 3); p.line([(x - 10, y - 8), (x + 10, y + 8)], 2.5, smooth=False); p.line([(x + 10, y - 8), (x - 10, y + 8)], 2.5, smooth=False)
    body(p, 245, 455, 905, 66, 96, 9, 12)
    p.fill([(196, 610), (294, 610), (304, 830), (250, 842), (190, 830)], 3.5) # An apron
    for k in (-1, 0, 1):
        p.fold((245 + k * 26, 640), (247 + k * 34, 815), k * 3, 5)
    arm(p, (290, 505), (330, 600), (349, 560), 24); arm(p, (200, 505), (160, 620), (205, 690), 25)
    p.fill([(150, 690), (262, 690), (250, 744), (162, 744)], 3.5, smooth=False)
    for i in range(5):
        p.line([(156 + i * 20, 694), (164 + i * 18, 742)], 2, smooth=False)
    for i in range(4):
        p.round(168 + i * 25, 683, 15, 3)
    cowl(p, 245, 412, 36)
    for i in range(12): # Twelve loaves at the foot
        p.round(96 + i * 29, 948, 13, 2.5); p.line([(89 + i * 29, 948), (103 + i * 29, 948)], 2, smooth=False)
    strip(p, ["THE BAKER", "UP BEFORE THE GULLS"]); p.save("baker")
    # The mason
    p = Plate(); canopy(p)
    body(p, 262, 455, 905, 66, 92, 9, 21, belt=True)
    arm(p, (216, 505), (158, 590), (170, 500), 25); arm(p, (306, 505), (356, 610), (330, 700), 25)
    p.fill([(166, 398), (176, 398), (202, 600), (196, 602), (171, 440), (146, 602), (140, 600)], 3, smooth=False) # Compasses
    p.line([(152, 560), (190, 560)], 3, smooth=False)
    p.fill([(322, 610), (336, 610), (336, 790), (424, 790), (424, 804), (322, 804)], 3, smooth=False) # A square
    for i in range(8):
        p.line([(322, 625 + i * 20), (330, 625 + i * 20)], 2, smooth=False)
    cowl(p, 262, 412, 36)
    for r in range(2): # He stands on his own wall
        for i in range(6):
            x = 90 + i * 56 + r * 28 - 14
            p.bar(max(x, 90), 922 + r * 26, min(x + 54, 422), 946 + r * 26, 2.5)
    p.text("7", 936, 24, 217, "hand"); p.text("9", 936, 24, 329, "hand")
    strip(p, ["THE MASON", "HE MEASURED TWICE"]); p.save("mason")
    # The ringer, from behind
    p = Plate(); canopy(p)
    rope(p, 256, 392, 800, 11); bell(p, 256, 352, 0.85)
    body(p, 256, 500, 905, 66, 96, 9, 31, belt=True)
    p.fill([(218, 500), (256, 470), (294, 500), (302, 560), (256, 640), (210, 560)], 4) # The hood hanging down his back
    p.fold((256, 520), (256, 622), 0, 6)
    p.round(256, 482, 31, 4)
    for k in (-1, 0, 1):
        p.fold((256 + k * 13, 460), (256 + k * 17, 505), k * 3, 4)
    arm(p, (212, 545), (166, 470), (248, 420), 24, 30); arm(p, (300, 545), (346, 480), (264, 446), 24, 30)
    p.bar(247, 648, 265, 742, 3) # The sally
    for y in range(656, 740, 12):
        p.line([(247, y + 5), (265, y - 5)], 4, smooth=False)
    for i in range(8):
        bell(p, 100 + i * 44.6, 948, 0.36 + i * 0.022)
    strip(p, ["THE RINGER", "COUNT WITH ME"]); p.save("ringer")
    # The lost one. Only its bed and rivets are left, and what the rivets remember.
    p = Plate(); canopy(p)
    boat(p, 256, 720, 1.75, True); waves(p, 86, 426, 800, 22, 4)
    for x, y in ((130, 470), (380, 455), (190, 540), (345, 560)):
        star = []
        for i in range(8):
            a, r = math.pi / 4 * i, 16 if i % 2 == 0 else 5
            star.append((x + r * math.cos(a), y + r * math.sin(a)))
        p.fill(star, 2, smooth=False)
    strip(p, ["THE TWELFTH", "STILL OUT"]); p.save("lost")


# --- The clock ----------------------------------------------------------------------

GOLD, PALE, NIGHT, DEEP = (205, 158, 74), (232, 214, 168), (20, 38, 92), (11, 20, 52)
NUMERALS = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]


def spin(image, words, f, cx, cy, r, angle, fill):
    """Words with their feet to the middle, `angle` degrees clockwise from the top."""
    box = f.getbbox(words)
    w, h = box[2] - box[0] + 8, box[3] - box[1] + 8
    side = int(math.hypot(w, h)) + 4
    tile = Image.new("L", (side, side), 0)
    ImageDraw.Draw(tile).text((side / 2, side / 2), words, font=f, fill=255, anchor="mm")
    tile = tile.rotate(-angle, Image.BICUBIC)
    a = math.radians(angle)
    x, y = cx + r * math.sin(a), cy - r * math.cos(a)
    image.paste(fill, (round(x - side / 2), round(y - side / 2)), tile)


def tick(d, cx, cy, r1, r2, angle, fill, w):
    a = math.radians(angle)
    d.line([(cx + r1 * math.sin(a), cy - r1 * math.cos(a)), (cx + r2 * math.sin(a), cy - r2 * math.cos(a))], fill=fill, width=w)


def ringed(d, cx, cy, r, fill, w=4):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=fill, width=w)


def disc(d, cx, cy, r, fill):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)


def painted(size, color, seed=3, amount=9):
    """Old paint: a little uneven."""
    rng = np.random.default_rng(seed)
    small = rng.normal(0, 1, (size[1] // 24, size[0] // 24))
    big = np.asarray(Image.fromarray((small * 40 + 128).clip(0, 255).astype("uint8")).resize(size, Image.BICUBIC), float) - 128
    fine = rng.normal(0, 0.35, (size[1], size[0])) * amount
    return Image.fromarray((np.array(color)[None, None] + (big / 40 * amount + fine)[..., None]).clip(0, 255).astype("uint8"))


GLYPHS = { # The twelve signs, each as strokes in a square from -1 to 1, up being -1
    "aries": [[(0, 0.8), (0, -0.3), (-0.3, -0.75), (-0.65, -0.6), (-0.6, -0.2)], [(0, -0.3), (0.3, -0.75), (0.65, -0.6), (0.6, -0.2)]],
    "taurus": ["o0,0.3,0.45", [(-0.7, -0.8), (-0.4, -0.3), (0, -0.15), (0.4, -0.3), (0.7, -0.8)]],
    "gemini": [[(-0.6, -0.75), (0, -0.6), (0.6, -0.75)], [(-0.6, 0.75), (0, 0.6), (0.6, 0.75)], "l-0.28,-0.6,-0.28,0.6", "l0.28,-0.6,0.28,0.6"],
    "cancer": ["o-0.42,-0.2,0.2", "o0.42,0.2,0.2", [(-0.6, -0.3), (-0.1, -0.6), (0.7, -0.35)], [(0.6, 0.3), (0.1, 0.6), (-0.7, 0.35)]],
    "leo": ["o-0.4,0.2,0.2", [(-0.25, 0.1), (-0.4, -0.45), (0.05, -0.75), (0.4, -0.4), (0.15, 0.2), (0.25, 0.7), (0.6, 0.55)]],
    "virgo": [[(-0.75, -0.6), (-0.55, -0.5), (-0.55, 0.5)], [(-0.55, -0.4), (-0.3, -0.65), (-0.15, -0.4), (-0.15, 0.5)], [(-0.15, -0.4), (0.1, -0.65), (0.25, -0.4), (0.25, 0.45), (0.6, 0.8)], [(0.25, -0.1), (0.55, -0.25), (0.6, 0.15), (0.0, 0.75)]],
    "libra": ["l-0.7,0.6,0.7,0.6", [(-0.7, 0.25), (-0.25, 0.25), (-0.4, -0.25), (0, -0.6), (0.4, -0.25), (0.25, 0.25), (0.7, 0.25)]],
    "scorpio": [[(-0.75, -0.6), (-0.55, -0.5), (-0.55, 0.5)], [(-0.55, -0.4), (-0.3, -0.65), (-0.15, -0.4), (-0.15, 0.5)], [(-0.15, -0.4), (0.1, -0.65), (0.25, -0.4), (0.25, 0.45), (0.5, 0.65), (0.75, 0.4)], "l0.75,0.4,0.55,0.38", "l0.75,0.4,0.78,0.6"],
    "sagittarius": ["l-0.65,0.7,0.65,-0.7", "l0.65,-0.7,0.1,-0.65", "l0.65,-0.7,0.6,-0.15", "l-0.45,0.0,0.1,0.5"],
    "capricorn": [[(-0.75, -0.6), (-0.5, -0.45), (-0.45, 0.4)], [(-0.45, -0.2), (-0.15, -0.65), (0.1, -0.35), (0.1, 0.4), (-0.15, 0.75)], "o0.36,0.3,0.24"],
    "aquarius": ["l-0.7,-0.1,-0.4,-0.45", "l-0.4,-0.45,-0.15,-0.1", "l-0.15,-0.1,0.15,-0.45", "l0.15,-0.45,0.4,-0.1", "l0.4,-0.1,0.7,-0.45", "l-0.7,0.45,-0.4,0.1", "l-0.4,0.1,-0.15,0.45", "l-0.15,0.45,0.15,0.1", "l0.15,0.1,0.4,0.45", "l0.4,0.45,0.7,0.1"],
    "pisces": [[(-0.6, -0.75), (-0.25, 0), (-0.6, 0.75)], [(0.6, -0.75), (0.25, 0), (0.6, 0.75)], "l-0.6,0,0.6,0"],
}


def glyph(image, name, cx, cy, size, angle, fill, w):
    side = size * 3
    tile = Image.new("L", (side, side), 0)
    d = ImageDraw.Draw(tile)
    at = lambda x, y: (side / 2 + x * size / 2, side / 2 + y * size / 2)
    for stroke in GLYPHS[name]:
        if isinstance(stroke, str):
            v = [float(q) for q in stroke[1:].split(",")]
            if stroke[0] == "o":
                x, y = at(v[0], v[1])
                r = v[2] * size / 2
                d.ellipse([x - r, y - r, x + r, y + r], outline=255, width=w)
            else:
                d.line([at(v[0], v[1]), at(v[2], v[3])], fill=255, width=w)
        else:
            d.line([at(*q) for q in curve(stroke, 12)], fill=255, width=w, joint="curve")
    tile = tile.rotate(-angle, Image.BICUBIC)
    image.paste(fill, (round(cx - side / 2), round(cy - side / 2)), tile)


def draw_clock():
    n = 2048 # Two pixels to a millimeter or so, then halved
    c, unit = n / 2, n / 2.4 # Pixels to a meter: the face is 2.4 m square
    im = painted((n, n), NIGHT, 5, 3)
    d = ImageDraw.Draw(im)
    rng = random.Random(12)
    for _ in range(520):
        x, y, r = rng.uniform(0, n), rng.uniform(0, n), rng.choice([1.5, 1.5, 2, 3])
        if abs(math.hypot(x - c, y - c) / unit - 0.86) > 0.15:
            disc(d, x, y, r, GOLD)
    # The hours: noon at the top, midnight at the bottom
    disc(d, c, c, unit * 0.99, PALE)
    im.paste(painted((n, n), (226, 212, 176), 9, 3), (0, 0), Image.eval(ImageOps.invert(_ring_mask(n, c, unit * 0.99)), lambda v: 255 - v))
    for i in range(96):
        tick(d, c, c, unit * 0.99, unit * (0.94 if i % 4 else 0.915), i * 3.75, (52, 38, 26), 4 if i % 4 else 9)
    ringed(d, c, c, unit * 0.94, (52, 38, 26), 4)
    ringed(d, c, c, unit * 0.755, (52, 38, 26), 7)
    f = font("serif_bold", 92)
    for h in range(24):
        spin(im, NUMERALS[h % 12], f, c, c, unit * 0.835, h * 15 + 180, (118, 28, 34) if h in (0, 12) else (44, 32, 24))
    disc(d, c, c, unit * 0.745, DEEP)
    # Corners: the common clock, the moon's age, the date and the tide
    r, off = 0.25 * unit, 0.9 * unit
    for sx, sy, kind in ((-1, -1, "hours"), (1, -1, "moon"), (-1, 1, "date"), (1, 1, "tide")):
        x, y = c + sx * off, c + sy * off
        disc(d, x, y, r, (224, 210, 174))
        ink = (44, 32, 24)
        if kind == "hours":
            for i in range(60):
                tick(d, x, y, r * 0.97, r * (0.84 if i % 5 == 0 else 0.91), i * 6, ink, 6 if i % 5 == 0 else 2)
            for i in range(12):
                spin(im, NUMERALS[i], font("serif_bold", 44), x, y, r * 0.68, i * 30, ink)
        elif kind == "moon":
            disc(d, x, y, r * 0.99, NIGHT)
            ringed(d, x, y, r * 0.74, GOLD, 4)
            for i in range(59):
                tick(d, x, y, r * 0.97, r * (0.86 if i % 2 == 0 else 0.92), i * 360 / 59.06, GOLD, 4 if i % 2 == 0 else 2)
            for i, words in ((0, "NEW"), (7.38, "FIRST"), (14.77, "FULL"), (22.15, "LAST")):
                spin(im, words, font("serif_bold", 25), x, y, r * 0.6, i * 360 / 29.53, PALE)
        elif kind == "date":
            days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
            at = 0
            for k, length in enumerate(days):
                tick(d, x, y, r * 0.97, r * 0.5, at / 365 * 360, ink, 4)
                for q in range(5, length, 5):
                    tick(d, x, y, r * 0.97, r * 0.89, (at + q) / 365 * 360, ink, 2)
                spin(im, ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"][k], font("serif_bold", 31), x, y, r * 0.71, (at + length / 2) / 365 * 360, ink)
                at += length
            ringed(d, x, y, r * 0.89, ink, 2)
            ringed(d, x, y, r * 0.5, ink, 3)
            a = math.radians((334 + 12.5) / 365 * 360) # December 13, Saint Maren's day
            disc(d, x + r * 0.89 * math.sin(a), y - r * 0.89 * math.cos(a), 11, (150, 30, 38))
        else:
            for i in range(24):
                tick(d, x, y, r * 0.97, r * (0.84 if i % 6 == 0 else 0.91), i * 15, ink, 5 if i % 6 == 0 else 2)
            for a, words in ((0, "HIGH"), (90, "EBB"), (180, "LOW"), (270, "FLOOD")):
                spin(im, words, font("serif_bold", 34), x, y, r * 0.68, a, (30, 58, 130))
            for k in range(3):
                w = r * (0.5 - 0.1 * k)
                yy = y + r * 0.2 + k * 16
                d.line(curve([(x - w + 2 * w * i / 8, yy + (6 if i % 2 else -6)) for i in range(9)]), fill=(30, 58, 130), width=5)
    im.resize((1536, 1536), Image.LANCZOS).save(OUT / "clock_face.jpg", quality=88)

    # The zodiac: a disc 1.49 m across, going round once in a star day
    n = 1536
    c, r = n / 2, n / 2
    im = painted((n, n), NIGHT, 8, 3)
    d = ImageDraw.Draw(im)
    names = list(GLYPHS)
    for i in range(12): # Signs run counter-clockwise, as they do in the sky
        a = -i * 30
        d.pieslice([4, 4, n - 4, n - 4], a - 30 - 90, a - 90, fill=(27, 50, 118) if i % 2 else (17, 33, 82))
    for i in range(360):
        tick(d, c, c, r * 0.985, r * (0.93 if i % 10 == 0 else 0.945 if i % 5 == 0 else 0.96), i, GOLD, 4 if i % 10 == 0 else 2)
    ringed(d, c, c, r * 0.985, GOLD, 5); ringed(d, c, c, r * 0.93, GOLD, 3); ringed(d, c, c, r * 0.64, GOLD, 6)
    for i, name in enumerate(names):
        tick(d, c, c, r * 0.93, r * 0.64, -i * 30, GOLD, 4)
        a = -i * 30 - 15
        glyph(im, name, c + r * 0.785 * math.sin(math.radians(a)), c - r * 0.785 * math.cos(math.radians(a)), 128, a, PALE, 9)
    disc(d, c, c, r * 0.63, DEEP)
    rng = random.Random(40)
    for _ in range(170):
        a, q = rng.uniform(0, 6.283), math.sqrt(rng.uniform(0.1, 1)) * r * 0.6
        disc(d, c + q * math.cos(a), c + q * math.sin(a), rng.choice([2, 2, 3, 4]), PALE)
    # A few figures joined up from the stars. One is a boat, and it has eleven stars and a gap.
    boat_stars = [(-0.34, 0.02), (-0.24, 0.13), (-0.1, 0.17), (0.06, 0.16), (0.2, 0.1), (0.3, -0.03), (0.02, 0.02), (0.02, -0.14), (0.02, -0.3), (0.17, -0.1), (-0.14, -0.08)]
    q = [(c + x * r, c + (y - 0.3 * 0) * r) for x, y in boat_stars]
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (6, 7), (7, 8), (8, 9), (8, 10)):
        d.line([q[a], q[b]], fill=(96, 108, 150), width=2)
    for x, y in q:
        disc(d, x, y, 7, PALE)
    im.resize((1024, 1024), Image.LANCZOS).save(OUT / "clock_zodiac.jpg", quality=88)

    # The harbor behind the boats: the island, and the lamp that is out
    w, h = 1536, 640
    sky = np.linspace(0, 1, h)[:, None, None]
    im = Image.fromarray((np.array([9, 15, 40]) * (1 - sky) + np.array([44, 66, 116]) * sky).repeat(w, 1).clip(0, 255).astype("uint8"))
    d = ImageDraw.Draw(im)
    rng = random.Random(4)
    for _ in range(170):
        disc(d, rng.uniform(0, w), rng.uniform(0, h * 0.6), rng.choice([1, 1.5, 2, 3]), PALE)
    disc(d, 1190, 120, 46, PALE); disc(d, 1212, 108, 42, (14, 23, 52))
    for base, tint, seed, tall in ((470, (24, 38, 72), 2, 150), (510, (14, 24, 48), 7, 110)):
        rng = random.Random(seed)
        ridge = [(x, base - tall * (0.35 + 0.65 * abs(math.sin(x / 260 + seed))) * (1 if x < 980 else 0.35) - rng.uniform(0, 14)) for x in range(0, w + 48, 48)]
        d.polygon(curve(ridge, 6) + [(w, h), (0, h)], fill=tint)
    d.polygon([(640, 420), (646, 300), (690, 300), (696, 420)], fill=(12, 18, 36)) # The tower
    d.rectangle([636, 286, 700, 302], fill=(12, 18, 36)); d.rectangle([650, 252, 686, 286], outline=(12, 18, 36), width=5); d.polygon([(642, 252), (668, 226), (694, 252)], fill=(12, 18, 36))
    for x, y, s in ((760, 446, 1), (802, 452, .8), (846, 450, 1.1), (900, 460, .9), (560, 440, .8)):
        d.rectangle([x, y - 26 * s, x + 32 * s, y + 12], fill=(9, 14, 30)); d.polygon([(x - 4, y - 26 * s), (x + 16 * s, y - 46 * s), (x + 36 * s, y - 26 * s)], fill=(9, 14, 30))
        d.rectangle([x + 9 * s, y - 14 * s, x + 17 * s, y - 4 * s], fill=(226, 160, 76))
    d.rectangle([0, 505, w, h], fill=(13, 26, 60))
    for i in range(60):
        x, y = rng.uniform(0, w), rng.uniform(512, h)
        d.line([(x, y), (x + rng.uniform(20, 90), y)], fill=(46, 72, 124), width=2)
    im.resize((1024, 427), Image.LANCZOS).save(OUT / "clock_harbor.jpg", quality=88)


def _ring_mask(n, c, r):
    mask = Image.new("L", (n, n), 0)
    ImageDraw.Draw(mask).ellipse([c - r, c - r, c + r, c + r], fill=255)
    return mask


# --- The ring under the pendulum -------------------------------------------------------

def draw_dais():
    n = 2048
    c, unit = n / 2, n / 2 / 1.45
    im = painted((n, n), (172, 164, 146), 21, 4)
    d = ImageDraw.Draw(im)
    disc(d, c, c, unit * 1.34, (24, 40, 88)) # Blue enamel, where the degrees are
    im.paste(painted((n, n), (28, 47, 104), 22, 4), (0, 0), _ring_mask(n, c, unit * 1.34))
    for r, w in ((1.34, 9), (1.30, 4), (1.06, 6)):
        ringed(d, c, c, unit * r, GOLD, w)
    for i in range(360):
        tick(d, c, c, unit * 1.34, unit * (1.27 if i % 5 == 0 else 1.305), i, GOLD, 6 if i % 5 == 0 else 2)
    for i in range(24):
        spin(im, str((i * 15) % 180), font("serif_bold", 50), c, c, unit * 1.12, i * 15, PALE)
    im.paste(painted((n, n), (60, 62, 66), 23, 4), (0, 0), _ring_mask(n, c, unit * 1.05)) # Slate
    d = ImageDraw.Draw(im)
    for k in range(32): # A rose of the winds, cut in the slate
        a = k * 11.25
        long = 0.96 if k % 8 == 0 else 0.8 if k % 4 == 0 else 0.58 if k % 2 == 0 else 0.4
        half = 9 if k % 4 == 0 else 5.5
        pts = []
        for r, e in ((0.12, -half), (long, 0), (0.12, half)):
            t = math.radians(a + e * (1 if r < 0.2 else 0))
            pts.append((c + unit * r * math.sin(t), c - unit * r * math.cos(t)))
        middle = (c + unit * 0.12 * math.sin(math.radians(a)), c - unit * 0.12 * math.cos(math.radians(a)))
        d.polygon([pts[0], pts[1], middle], fill=(150, 142, 122)); d.polygon([pts[2], pts[1], middle], outline=(150, 142, 122), fill=(44, 46, 50))
    for a, words in ((0, "N"), (90, "E"), (180, "S"), (270, "W")):
        spin(im, words, font("serif_bold", 84), c, c, unit * 0.99, a, GOLD)
    disc(d, c, c, unit * 0.12, (150, 142, 122)); ringed(d, c, c, unit * 0.12, GOLD, 5); disc(d, c, c, unit * 0.02, (30, 28, 26))
    im.resize((1024, 1024), Image.LANCZOS).save(OUT / "dais.jpg", quality=88)


# --- The drawings of the move -----------------------------------------------------------

INK, RED, FADED = (44, 36, 30), (150, 40, 36), (120, 104, 84)


def sheet(title, foot, number):
    im = painted((900, 1160), (222, 208, 174), number * 13, 2)
    shade = Image.new("L", im.size, 0)
    ImageDraw.Draw(shade).rectangle([26, 26, 874, 1134], fill=255)
    im = Image.composite(im, ImageChops.multiply(im, Image.new("RGB", im.size, (214, 192, 150))), shade.filter(ImageFilter.GaussianBlur(26)))
    d = ImageDraw.Draw(im)
    d.rectangle([34, 34, 866, 1126], outline=INK, width=3); d.rectangle([42, 42, 858, 1118], outline=INK, width=1)
    d.text((450, 92), title, font=font("serif_bold", 42), fill=INK, anchor="mm")
    d.line([(300, 126), (600, 126)], fill=INK, width=2)
    d.text((62, 1092), foot, font=font("serif_italic", 25), fill=INK, anchor="lm")
    d.text((838, 1092), f"Sheet {number} of 7", font=font("serif_italic", 25), fill=INK, anchor="rm")
    return im, d


def print_on(im, path, box, size=None):
    """An old engraving, printed on the sheet's own paper."""
    cut = Image.open(path).convert("L")
    if size:
        cut = cut.crop(size)
    w, h = box[2] - box[0], box[3] - box[1]
    k = min(w / cut.width, h / cut.height)
    cut = cut.resize((round(cut.width * k), round(cut.height * k)), Image.LANCZOS)
    x, y = box[0] + (w - cut.width) // 2, box[1] + (h - cut.height) // 2
    im.paste(INK, (x, y), ImageOps.invert(cut).point(lambda v: 0 if v < 46 else min(255, int(v * 1.12))))
    return x, y, k


def note(d, x, y, words, size=34, fill=RED, anchor="lm"):
    d.text((x, y), words, font=font("hand", size), fill=fill, anchor=anchor)


def draw_plans(source):
    a, b = source / "v30784", source / "v30785"
    pick = lambda folder, name: next(folder.rglob(name))
    rng = random.Random(1911)
    # 1. The island
    im, d = sheet("The Island of Sund", "Before the taking down. April 1911", 1)
    coast = [(180, 560), (230, 400), (330, 300), (470, 250), (600, 300), (690, 390), (700, 500), (640, 560), (560, 560), (540, 640), (610, 690), (640, 790), (560, 900), (420, 930), (300, 880), (230, 780), (220, 670)]
    for k in range(9, 0, -1):
        mid = np.mean(coast, 0)
        d.line([tuple(mid + (np.array(q) - mid) * (1 + k * 0.045)) for q in curve(coast, 10, True)], fill=tuple(int(v) for v in np.array(FADED) + k * 9), width=1)
    land = curve(coast, 10, True)
    d.polygon(land, fill=(226, 212, 176)); d.line(land + land[:1], fill=INK, width=4)
    for x, y, s in ((330, 430, 1), (410, 380, 1.3), (500, 420, .9), (380, 740, .8), (450, 800, 1)):
        for i in range(-6, 7):
            t = abs(i) / 6
            d.line([(x + i * 9 * s, y - 34 * s * (1 - t)), (x + i * 15 * s, y + 26 * s * (1 - t * 0.6))], fill=FADED, width=2)
    d.line([(560, 560), (640, 600), (700, 640)], fill=INK, width=5) # The jetty
    for i in range(12):
        x, y = 610 + (i % 4) * 42 + (i // 4) * 14, 655 + (i // 4) * 36 if i // 4 else 668
        d.polygon([(x - 12, y), (x + 14, y), (x + 9, y + 7), (x - 8, y + 7)], fill=None if i == 11 else INK, outline=INK)
    d.rectangle([446, 610, 514, 636], fill=INK); d.rectangle([474, 592, 492, 654], fill=INK) # The church
    d.ellipse([596, 402, 612, 418], fill=INK)
    note(d, 440, 575, "the church", 36, INK, "mm"); note(d, 626, 402, "the lamp", 36, INK)
    note(d, 716, 640, "jetty", 32, INK); note(d, 160, 1000, "12 boats in 1911. Same as before, they say.", 38)
    cx, cy = 170, 210
    for k in range(8):
        t, l = math.radians(k * 45), 62 if k % 2 == 0 else 34
        d.polygon([(cx + l * math.sin(t), cy - l * math.cos(t)), (cx + 9 * math.sin(t + 0.8), cy - 9 * math.cos(t + 0.8)), (cx, cy), (cx + 9 * math.sin(t - 0.8), cy - 9 * math.cos(t - 0.8))], fill=INK)
    d.text((cx, cy - 80), "N", font=font("serif_bold", 30), fill=INK, anchor="mm")
    im.save(OUT / "plan_1.jpg", quality=88)
    # 2. Every stone has its number
    im, d = sheet("Every Stone Has Its Number", "How a pier comes apart", 2)
    print_on(im, pick(a, "096.png"), (190, 160, 710, 930))
    for x, y, s in ((590, 270, "4,406"), (600, 420, "4,407"), (612, 560, "4,408"), (600, 690, "4,409"), (608, 820, "4,410")):
        d.line([(x + 6, y), (x - 70, y + 8)], fill=RED, width=2); note(d, x + 14, y, s, 40)
    note(d, 90, 985, "Paint the number on the bed, never the face.", 38); note(d, 90, 1030, "Which way up? ASK.", 38)
    im.save(OUT / "plan_2.jpg", quality=88)
    # 3. Crates
    im, d = sheet("11,214 Crates", "Packing. Straw below, wool above", 3)
    f = lambda x, y, z: (450 + (x - z) * 0.74, 560 + (x + z) * 0.43 - y * 0.86)
    def crate(x0, y0, z0, w, h, l, tone, name=None):
        q = [f(x0 + p * w, y0 + r * h, z0 + s * l) for p, r, s in ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1), (1, 0, 0), (1, 1, 0), (0, 1, 0))]
        for face, shade_ in (((0, 1, 2, 3), 0), ((1, 4, 5, 2), 16), ((3, 2, 5, 6), -14)):
            d.polygon([q[i] for i in face], fill=tuple(v - shade_ for v in tone), outline=INK)
            u, v = np.array(q[face[1]]) - q[face[0]], np.array(q[face[3]]) - q[face[0]]
            for t in (0.25, 0.5, 0.75):
                d.line([tuple(np.array(q[face[0]]) + v * t), tuple(np.array(q[face[0]]) + v * t + u)], fill=FADED, width=1)
        if name:
            m = (np.array(q[0]) + q[1] + q[2] + q[3]) / 4
            d.text(tuple(m), name, font=font("typed", 24), fill=INK, anchor="mm")
    names = iter(["0001", "0002", "0003", "2206", "2207", "2208", "9999", "6666", "0147"])
    for layer in range(3):
        for i in range(3):
            for j in range(3):
                if layer == 2 and (i, j) == (2, 2):
                    continue
                crate(-230 + i * 150, -120 + layer * 122, -230 + j * 150, 146, 118, 146, (206, 178, 132), next(names, None) if j == 2 else None)
    rows = [("Walls and piers", "7,902"), ("Vaults and ribs", "1,688"), ("Windows, in lead", "640"), ("Organ", "511"), ("Bells", "9"), ("Hymnals", "463"), ("Not known", "1")]
    for i, (l, r) in enumerate(rows):
        d.text((250, 880 + i * 27), l, font=font("typed", 21), fill=INK, anchor="lm"); d.text((650, 880 + i * 27), r, font=font("typed", 21), fill=INK, anchor="rm")
    note(d, 645, 170, "Bells: 8.", 40); note(d, 645, 210, "Who packed 9?", 40)
    im.save(OUT / "plan_3.jpg", quality=88)
    # 4. The ship
    im, d = sheet("Stowage of the Steamer", "Heaviest lowest. Glass by the galley, for the warmth", 4)
    side = curve([(90, 430), (110, 560), (190, 640), (450, 650), (720, 640), (800, 560), (826, 410)], 10)
    d.line(side, fill=INK, width=5); d.line([(90, 430), (300, 470), (620, 470), (826, 410)], fill=INK, width=4)
    d.rectangle([380, 350, 560, 470], outline=INK, width=3); d.polygon([(440, 230), (500, 226), (506, 350), (436, 350)], outline=INK, fill=(206, 190, 156), width=3)
    for x in (230, 690):
        d.line([(x, 466), (x - 6, 200)], fill=INK, width=5); d.line([(x - 4, 260), (x + 90, 440)], fill=INK, width=2); d.line([(x - 4, 260), (x - 80, 440)], fill=INK, width=2)
    for x in (300, 400, 520, 620):
        d.line([(x, 470), (x, 648)], fill=INK, width=3)
    for x1, x2 in ((205, 296), (304, 396), (524, 616), (624, 716)):
        for y in range(500, 632, 21):
            for x in range(x1, x2 - 16, 24):
                d.rectangle([x, y, x + 22, y + 19], outline=INK, fill=(212, 188, 146))
    d.text((460, 560), "engine", font=font("serif_italic", 26), fill=INK, anchor="mm")
    for k in range(3):
        d.line(curve([(50 + i * 40, 560 + k * 16 + (7 if i % 2 else -7)) for i in range(21)]) if k == 0 and False else [(0, 0), (0, 0)], fill=FADED)
    route = curve([(740, 770), (640, 800), (500, 870), (340, 920), (190, 960)], 12)
    for i in range(0, len(route) - 1, 2):
        d.line([route[i], route[i + 1]], fill=RED, width=3)
    d.ellipse([732, 762, 748, 778], fill=INK); d.ellipse([182, 952, 198, 968], fill=INK)
    d.text((730, 738), "Sund", font=font("serif_italic", 28), fill=INK, anchor="mm"); d.text((190, 996), "New York", font=font("serif_italic", 28), fill=INK, anchor="mm")
    note(d, 350, 1010, "Nine trips. On the last a small boat", 34); note(d, 350, 1046, "kept up with us for two days.", 34)
    im.save(OUT / "plan_4.jpg", quality=88)
    # 5. Lifting
    im, d = sheet("The Lifting Engine", "After an old French pattern", 5)
    print_on(im, pick(b, "215.png"), (110, 170, 790, 760))
    note(d, 110, 830, "Two walk in the wheel. Nobody talks to them.", 38)
    note(d, 110, 880, "Level 76 is 312 yards up. We asked for the", 38); note(d, 110, 924, "elevator. It takes 1 stone and it hums.", 38)
    note(d, 110, 1000, "Osric asks to ride with the stones.  No.  Yes.", 38, INK)
    im.save(OUT / "plan_5.jpg", quality=88)
    # 6. The ribs
    im, d = sheet("Ribs First, Then the Web", "Centering stays up until the key is in", 6)
    print_on(im, pick(a, "037.png"), (110, 160, 790, 690))
    for x, y, s in ((438, 205, "KEY"), (170, 330, "1"), (690, 330, "6"), (270, 270, "2"), (600, 262, "5")):
        note(d, x, y, s, 44, RED, "mm")
    print_on(im, pick(a, "116.png"), (170, 730, 730, 960), (0, 0, 343, 180))
    note(d, 110, 1010, "Take the wood away and it stands.", 38); note(d, 110, 1050, "I still go and look every morning.   O.L.", 38, INK)
    im.save(OUT / "plan_6.jpg", quality=88)
    # 7. One bay as it stands here, from the real sizes
    im, d = sheet("One Bay of the Transept", "As put up again. Finished, all but one niche", 7)
    k, base, cx = 56, 1000, 450
    at = lambda x, y: (cx + x * k, base - y * k)
    def arch_line(half, spring, rise, sill=0.0, x=0.0, w=3):
        c_ = (rise * rise - half * half) / (2 * half) if rise > half else 0
        r_ = half + c_
        pts = [(half * math.cos(t), rise * math.sin(t)) for t in np.linspace(0, math.pi / 2, 16)] if c_ == 0 else [(r_ * math.cos(t) - c_, r_ * math.sin(t)) for t in np.linspace(0, math.atan2(rise, c_), 16)]
        whole = [(x + half, sill)] + [(x + p, spring + q) for p, q in pts] + [(x - p, spring + q) for p, q in pts[::-1]] + [(x - half, sill)]
        d.line([at(*q) for q in whole], fill=INK, width=w)
    number = 3180
    for row in range(35): # Courses of stone
        y = row * 0.4
        d.line([at(-1.99, y), at(1.99, y)], fill=(176, 158, 126), width=1)
        for j in range(6):
            x = -1.99 + (j + (row % 2) * 0.5) * 0.72
            if x < 1.99:
                d.line([at(x, y), at(x, y + 0.4)], fill=(176, 158, 126), width=1)
    for half, spring, rise, sill, xs in ((1.6, 2.7, 1.95, 0, (0,)), (0.62, 7.0, 1.0, 6.1, (-0.78, 0.78)), (0.62, 11.0, 1.6, 10.4, (-0.78, 0.78))):
        for x in xs:
            pts = [(x + half, sill), (x + half, spring), (x + half * 0.7, spring + rise * 0.62), (x, spring + rise), (x - half * 0.7, spring + rise * 0.62), (x - half, spring), (x - half, sill)]
            d.polygon([at(*q) for q in pts], fill=(198, 180, 144)); arch_line(half, spring, rise, sill, x, 4); arch_line(half + 0.14, spring, rise + 0.16, sill, x, 2)
    for s in (-1, 1):
        d.rectangle([*at(s * 1.99 - 0.33, 2.7), *at(s * 1.99 + 0.33, 0)], outline=INK, fill=(222, 208, 174), width=3)
        d.line([at(s * 1.99, 2.7), at(s * 1.99, 9.6)], fill=INK, width=5)
        d.rectangle([*at(s * 1.99 - 0.42, 2.72), *at(s * 1.99 + 0.42, 2.5)], outline=INK, fill=(222, 208, 174), width=3)
    for y in (5.0, 9.4, 14.2):
        d.line([at(-1.99, y), at(1.99, y)], fill=INK, width=4)
    d.line([at(-3.4, 0), at(3.4, 0)], fill=INK, width=5)
    for y1, y2, words in ((0, 5.0, "16 ft 5"), (5.0, 9.4, "14 ft 5"), (9.4, 14.2, "15 ft 9")):
        d.line([at(3.0, y1 + 0.06), at(3.0, y2 - 0.06)], fill=INK, width=2)
        d.text(at(3.2, (y1 + y2) / 2), words, font=font("serif_italic", 26), fill=INK, anchor="lm")
    note(d, 70, 480, "this one is", 34); note(d, 70, 515, "upside down.", 34); note(d, 70, 550, "leave it.", 34)
    d.line([(196, 500), at(-1.5, 8.7)], fill=RED, width=3); d.rectangle([*at(-1.63, 9.0), *at(-0.91, 8.6)], outline=RED, width=4)
    im.save(OUT / "plan_7.jpg", quality=88)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    what = sys.argv[1:] or ["brass", "clock", "dais"]
    if "brass" in what: draw_brasses()
    if "clock" in what: draw_clock()
    if "dais" in what: draw_dais()
    if "plans" in what: draw_plans(Path(what[what.index("plans") + 1]))
