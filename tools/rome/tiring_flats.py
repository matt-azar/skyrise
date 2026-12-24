#!/usr/bin/env python3
"""Paints the paper scenery of the toy theater in the tiring house: engraved lines and
washes of color, like the sheets once sold a penny plain and twopence colored.

  tools/rome/tiring_flats.py [PLACE ...]

One picture for each place in art/textures/rome_tiring/. A picture holds the back cloth
(0, 0, 1024, 552), the border that hangs across the top (0, 560, 1024, 128) and four wings,
each 240 by 512, along the bottom: left front, left rear, right front, right rear.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "art/textures/rome_tiring"
SIZE = (1024, 1216)
S = 2  # Drawn this much larger.
INK = (38, 26, 22)
STONE, STONE2, OCHRE, RED, ROOF, LEAF, DARKLEAF = (226, 208, 176), (196, 172, 140), (222, 172, 92), (176, 62, 44), (196, 96, 58), (120, 140, 74), (62, 88, 60)
CREAM, BLUE, NIGHT, GOLD, WOOD, CANVAS = (240, 226, 196), (150, 184, 196), (44, 58, 92), (226, 178, 74), (142, 92, 58), (214, 190, 146)


def mixed(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(a, b))


class Sheet:
    def __init__(self, w, h, seed, clear=False):
        self.w, self.h = w, h
        self.dice = np.random.default_rng(seed)
        self.color = Image.new("RGB", (w * S, h * S), CREAM)
        self.mask = Image.new("L", (w * S, h * S), 0 if clear else 255)
        self.ink = Image.new("L", (w * S, h * S), 0)
        self.c, self.m, self.i = ImageDraw.Draw(self.color), ImageDraw.Draw(self.mask), ImageDraw.Draw(self.ink)

    def shaky(self, points, close=False):
        out, pts = [], list(points) + ([points[0]] if close else [])
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(1, int(math.hypot(x1 - x0, y1 - y0) / 14))
            for k in range(n):
                t = k / n
                j = 0.0 if k == 0 else 0.5
                out.append((x0 + (x1 - x0) * t + self.dice.normal(0, j), y0 + (y1 - y0) * t + self.dice.normal(0, j)))
        return out + [pts[-1]]

    def line(self, points, width=1.6, close=False):
        self.i.line([(x * S, y * S) for x, y in self.shaky(points, close)], fill=235, width=max(1, round(width * S)), joint="curve")

    def fill(self, points, color):
        p = [(x * S, y * S) for x, y in points]
        self.i.polygon(p, fill=0)
        self.c.polygon(p, fill=color)
        self.m.polygon(p, fill=255)

    def poly(self, points, color, width=1.8):
        self.fill(points, color)
        if width:
            self.line(points, width, True)

    def box(self, x, y, w, h, color, width=1.8):
        self.poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], color, width)

    def hatch(self, x, y, w, h, gap=5, slant=0.35, width=0.8):
        """Engraver's shading across a rectangle."""
        at = x - h * slant
        while at < x + w:
            a, b = (at, y), (at + h * slant, y + h)
            if a[0] < x: a = (x, y + (x - at) / slant if slant else y)
            if b[0] > x + w: b = (x + w, y + (x + w - at) / slant)
            if b[1] > a[1] + 1: self.line([a, b], width)
            at += gap * self.dice.uniform(0.85, 1.15)

    def upright(self, x, y, w, h, gap=5, width=0.8):
        at = x
        while at < x + w:
            self.line([(at, y + self.dice.uniform(0, 3)), (at, y + h - self.dice.uniform(0, 6))], width)
            at += gap * self.dice.uniform(0.85, 1.15)

    def pole(self, a, b, w, color=WOOD):
        self.poly([(a[0] - w / 2, a[1]), (b[0] - w / 2, b[1]), (b[0] + w / 2, b[1]), (a[0] + w / 2, a[1])], color, 1.1)

    def blob(self, x, y, rx, ry, color, bumps=9, rough=0.16, width=1.6):
        n = bumps * 7
        phase = self.dice.uniform(0, 6)
        pts = []
        for k in range(n):
            a = 2 * math.pi * k / n
            r = 1 + rough * abs(math.sin(a * bumps / 2 + phase)) + self.dice.normal(0, 0.012)
            pts.append((x + rx * r * math.cos(a), y + ry * r * math.sin(a)))
        self.poly(pts, color, width)
        return pts

    # --- Things

    def sky(self, top, low, to, clouds=5, cloud=(246, 238, 220), lines=True):
        for y in range(0, int(to), 2):
            self.c.rectangle([0, y * S, self.w * S, (y + 2) * S], fill=mixed(top, low, (y / to) ** 0.8))
        if lines:
            for y in np.arange(6, to * 0.6, 9):
                x = self.dice.uniform(-40, 60)
                while x < self.w:
                    long = self.dice.uniform(40, 200)
                    self.line([(x, y), (x + long, y + self.dice.uniform(-1, 1))], 0.5)
                    x += long + self.dice.uniform(20, 160)
        for _ in range(clouds):
            self.cloud(self.dice.uniform(0, self.w), self.dice.uniform(20, to * 0.5), self.dice.uniform(50, 110), cloud)

    def cloud(self, x, y, r, color):
        for k in range(5):
            at = (k - 2) * r * 0.45
            self.blob(x + at, y - (2 - abs(k - 2)) * r * 0.1, r * 0.36, r * 0.24, color, 5, 0.12, 1.3)
        self.fill([(x - r * 0.95, y + 1), (x + r * 0.95, y + 1), (x + r * 0.7, y + r * 0.2), (x - r * 0.7, y + r * 0.2)], color)
        for k in range(4):
            self.line([(x - r * (0.8 - k * 0.12), y + r * 0.2 - k * 4), (x + r * (0.5 - k * 0.2), y + r * 0.2 - k * 4)], 0.8)

    def hills(self, base, high, color, seed, shade=True):
        phase = np.random.default_rng(seed).uniform(0, 6, 3)
        top = lambda x: base - high * (0.5 + 0.28 * math.sin(x / 120 + phase[0]) + 0.16 * math.sin(x / 53 + phase[1]) + 0.06 * math.sin(x / 21 + phase[2]))
        pts = [(x, top(x)) for x in range(-4, self.w + 9, 8)]
        self.poly(pts + [(self.w + 9, self.h), (-9, self.h)], color, 1.6)
        if shade:
            for x in range(0, self.w, 7):
                if math.cos(x / 120 + phase[0]) < 0.1:
                    y = top(x)
                    self.line([(x, y + 3), (x + 5, y + self.dice.uniform(8, high * 0.35))], 0.7)
        return top

    def column(self, x, y, w, h, color=STONE):
        self.poly([(x - w / 2, y + h), (x - w * 0.43, y + 8), (x + w * 0.43, y + 8), (x + w / 2, y + h)], color)
        for k in (-0.28, -0.08, 0.12, 0.2, 0.28, 0.36):
            self.line([(x + k * w * 0.9, y + 12), (x + k * w, y + h - 6)], 0.8)
        self.box(x - w * 0.62, y, w * 1.24, max(4, w * 0.16), color)
        self.box(x - w * 0.54, y + max(4, w * 0.16), w * 1.08, max(3, w * 0.12), color, 1.2)
        self.box(x - w * 0.6, y + h - max(4, w * 0.18), w * 1.2, max(4, w * 0.18), color)

    def temple(self, x, y, w, h, n=6, color=STONE, roof=None, dark=(120, 92, 74)):
        """x, y is the middle of the foot of its steps."""
        steps, ped, ent = h * 0.1, h * 0.24, h * 0.09
        for k in range(3):
            self.box(x - w * (0.54 - k * 0.015), y - steps * (k + 1) / 3, w * (1.08 - k * 0.03), steps / 3, color, 1.2)
        top = y - h + ped + ent
        self.fill([(x - w * 0.46, top), (x + w * 0.46, top), (x + w * 0.46, y - steps), (x - w * 0.46, y - steps)], dark)
        self.hatch(x - w * 0.46, top, w * 0.92, y - steps - top, 4, 0.0 + 0.2)
        self.box(x - w * 0.09, top + (y - top) * 0.25, w * 0.18, y - steps - top - (y - top) * 0.25, (72, 46, 40), 1.2)
        for k in range(n):
            self.column(x - w * 0.45 + w * 0.9 * k / (n - 1), top, w * 0.075, y - steps - top, color)
        self.box(x - w * 0.52, top - ent, w * 1.04, ent, color)
        self.line([(x - w * 0.5, top - ent * 0.4), (x + w * 0.5, top - ent * 0.4)], 0.9)
        self.poly([(x - w * 0.55, top - ent), (x, y - h), (x + w * 0.55, top - ent)], roof or color)
        self.poly([(x - w * 0.42, top - ent - 4), (x, y - h + ped * 0.24), (x + w * 0.42, top - ent - 4)], mixed(roof or color, RED, 0.35), 1.2)
        self.blob(x, top - ent - ped * 0.32, ped * 0.2, ped * 0.2, GOLD, 8, 0.2, 1)

    def tiles(self, points, color=ROOF):
        self.poly(points, color)
        x0, x1 = min(p[0] for p in points), max(p[0] for p in points)
        y0, y1 = min(p[1] for p in points), max(p[1] for p in points)
        (ax, _), (bx, _) = sorted(p for p in points if p[1] <= y0 + 1)[0], sorted(p for p in points if p[1] <= y0 + 1)[-1]
        n = max(3, int((x1 - x0) / 9))
        for k in range(1, n):
            self.line([(ax + (bx - ax) * k / n, y0 + 2), (x0 + (x1 - x0) * k / n, y1 - 2)], 0.8)

    def house(self, x, y, w, h, wall=OCHRE, chimney=True, floors=2):
        """A plaster house with a red foot, shutters and, since this is Shakespeare's Rome, a chimney."""
        if chimney:
            cx = x + w * self.dice.uniform(0.2, 0.75)
            self.box(cx, y - h - h * 0.24, w * 0.1 + 5, h * 0.24, mixed(wall, ROOF, 0.5), 1.3)
            self.box(cx - 2, y - h - h * 0.26, w * 0.1 + 9, 5, ROOF, 1.2)
        self.box(x, y - h, w, h, wall)
        self.box(x, y - h * 0.2, w, h * 0.2, RED, 1.2)
        self.tiles([(x - w * 0.05, y - h + 3), (x + w * 0.1, y - h - h * 0.13), (x + w * 0.9, y - h - h * 0.13), (x + w * 1.05, y - h + 3)])
        n = max(1, int(w / 42))
        for f in range(floors):
            for k in range(n):
                wx, wy, ww, wh = x + w * (k + 0.5) / n - 7, y - h + h * (0.12 + 0.34 * f), 14, h * 0.17
                self.box(wx, wy, ww, wh, (78, 56, 50), 1.2)
                for side in (-1, 1):
                    self.box(wx + (ww if side > 0 else -7), wy - 1, 7, wh + 2, mixed(LEAF, BLUE, 0.4), 1)
        self.hatch(x + w * 0.76, y - h + 4, w * 0.22, h * 0.76, 5, 0.12)

    def arch(self, x, y, w, h, color=(84, 62, 56), rim=None):
        r = w / 2
        pts = [(x - r, y), (x - r, y - h + r)] + [(x - r * math.cos(math.pi * k / 14), y - h + r - r * math.sin(math.pi * k / 14)) for k in range(15)] + [(x + r, y)]
        if rim:
            big = [(x + (px - x) * 1.16, y + (py - y) * (1 + 0.16 * r / h)) for px, py in pts]
            self.poly(big, rim, 1.2)
        self.poly(pts, color)
        return pts

    def cypress(self, x, y, w, h, color=DARKLEAF):
        n = 18
        edge = lambda t: w / 2 * math.sin(math.pi * min(1, t * 0.93 + 0.07)) ** 0.7 * (1 - 0.25 * t)
        left = [(x - edge(k / n) + self.dice.normal(0, w * 0.05), y - h * k / n) for k in range(n)]
        right = [(x + edge(k / n) + self.dice.normal(0, w * 0.05), y - h * k / n) for k in range(n)]
        self.box(x - w * 0.07, y - 4, w * 0.14, h * 0.05 + 4, WOOD, 1)
        self.poly(left + [(x, y - h)] + right[::-1], color)
        for k in range(int(h / 7)):
            t = self.dice.uniform(0.05, 0.9)
            px = x + self.dice.uniform(-0.8, 0.9) * edge(t)
            self.line([(px, y - h * t), (px + 2, y - h * t - self.dice.uniform(6, 14))], 0.9)

    def tree(self, x, y, h, leaf=LEAF, fruit=None):
        lean = self.dice.uniform(-0.1, 0.1) * h
        self.poly([(x - h * 0.05, y), (x - h * 0.025 + lean * 0.6, y - h * 0.5), (x + h * 0.025 + lean * 0.6, y - h * 0.5), (x + h * 0.055, y)], WOOD)
        for px, py, r in ((-0.2, 0.55, 0.2), (0.2, 0.56, 0.2), (0, 0.5, 0.18), (-0.1, 0.78, 0.2), (0.12, 0.76, 0.21), (0, 0.66, 0.24)):
            cx, cy = x + lean + px * h, y - py * h
            self.blob(cx, cy, r * h, r * h * 0.8, mixed(leaf, DARKLEAF, self.dice.uniform(0, 0.4)), 9, 0.18, 1.3)
            for _ in range(9):
                a, d = self.dice.uniform(0, 3), self.dice.uniform(0.2, 0.9) * r * h
                qx, qy = cx + d * math.cos(a), cy + d * 0.7 * math.sin(a)
                self.line([(qx - 4, qy), (qx, qy + 3), (qx + 4, qy)], 0.8)
            if fruit:
                for _ in range(3):
                    self.blob(cx + self.dice.uniform(-0.7, 0.7) * r * h, cy + self.dice.uniform(-0.5, 0.6) * r * h, 3.6, 3.8, fruit, 3, 0.02, 1)

    def veiled(self, x, y, h, color=STONE):
        """A statue with a cloth over its head."""
        w = h * 0.3
        self.box(x - w * 0.6, y - h * 0.26, w * 1.2, h * 0.26, color)
        self.box(x - w * 0.7, y - h * 0.29, w * 1.4, h * 0.05, color, 1.2)
        top = y - h * 0.29
        b = h * 0.71
        self.poly([(x - w * 0.42, top), (x - w * 0.46, top - b * 0.5), (x - w * 0.38, top - b * 0.74), (x - w * 0.17, top - b * 0.84), (x - w * 0.16, top - b * 0.95), (x, top - b), (x + w * 0.16, top - b * 0.95),
                   (x + w * 0.17, top - b * 0.84), (x + w * 0.38, top - b * 0.74), (x + w * 0.44, top - b * 0.45), (x + w * 0.4, top)], color)
        for k in range(8):
            a = -0.34 + 0.095 * k
            self.line([(x + a * w * 0.35, top - b * 0.93), (x + a * w * 0.9, top - b * 0.5), (x + a * w * 1.05, top - 2)], 0.9)

    def tent(self, x, y, w, h, color=CANVAS, flag=RED):
        self.pole((x, y - h), (x, y - h * 1.25), 3)
        self.poly([(x, y - h * 1.25), (x + w * 0.16, y - h * 1.2), (x, y - h * 1.13)], flag, 1.1)
        self.poly([(x - w * 0.5, y), (x - w * 0.42, y - h * 0.42), (x, y - h), (x + w * 0.42, y - h * 0.42), (x + w * 0.5, y)], color)
        self.poly([(x - w * 0.12, y), (x, y - h * 0.62), (x + w * 0.12, y)], (72, 52, 48), 1.3)
        for k in (-0.36, -0.24, 0.24, 0.36):
            self.line([(x, y - h), (x + k * w, y - h * 0.42), (x + k * w * 1.1, y)], 0.8)
        pts = [(x - w * 0.42 + w * 0.84 * i / 12, y - h * 0.42 + (5 if i % 2 else 0)) for i in range(13)]
        self.line(pts, 1.1)
        self.hatch(x + w * 0.2, y - h * 0.4, w * 0.24, h * 0.38, 5, 0.1)

    def rock(self, x, y, w, h, color=(138, 128, 120)):
        n = 9
        pts = [(x - w / 2, y)] + [(x - w / 2 + w * (k + 0.5) / n + self.dice.uniform(-6, 6), y - h * (0.55 + 0.45 * math.sin(math.pi * (k + 0.6) / n)) * self.dice.uniform(0.8, 1.05)) for k in range(n)] + [(x + w / 2, y)]
        self.poly(pts, color)
        for a in pts[1:-1]:
            self.line([a, (a[0] + self.dice.uniform(-8, 14), a[1] + h * self.dice.uniform(0.2, 0.55)), (a[0] + self.dice.uniform(-6, 26), a[1] + h * self.dice.uniform(0.55, 0.8))], 1.1)
        self.hatch(x + w * 0.05, y - h * 0.4, w * 0.4, h * 0.36, 6, 0.5)

    def drape(self, x, y, w, h, color=RED, folds=6, fringe=True):
        """Cloth hanging from a rail."""
        n = folds * 6
        low = [(x + w * k / n, y + h + 6 * math.sin(k / n * folds * 2 * math.pi)) for k in range(n + 1)]
        self.poly([(x, y), (x + w, y)] + low[::-1], color)
        for k in range(folds * 2):
            px = x + w * (k + 0.5) / folds / 2
            self.line([(px, y + 3), (px + self.dice.uniform(-4, 4), y + h - 4)], 1.3 if k % 2 else 0.8)
            if k % 2:
                self.upright(px + 1, y + 5, w / folds * 0.24, h - 14, 3.5, 0.6)
        if fringe:
            self.line([(px_, py - 7) for px_, py in low], 1.2)
            for a in low[::1]:
                self.line([a, (a[0], a[1] + 6)], 1)

    def swag(self, x, y, w, drop, color=RED):
        n = 16
        curve = [(x + w * k / n, y + drop * math.sin(math.pi * k / n)) for k in range(n + 1)]
        self.poly([(x, y)] + curve + [(x + w, y)], color)
        for t in (0.35, 0.55, 0.75, 0.9):
            self.line([(a, y + (b - y) * t) for a, b in curve], 0.9)
        self.line([(a, b - 4) for a, b in curve], 1.4)

    def stars(self, n, to, color=(240, 228, 180)):
        for _ in range(n):
            x, y, r = self.dice.uniform(10, self.w - 10), self.dice.uniform(8, to), self.dice.uniform(2.2, 5.5)
            self.fill([(x + (r if k % 2 == 0 else r * 0.36) * math.sin(math.pi * k / 5), y - (r if k % 2 == 0 else r * 0.36) * math.cos(math.pi * k / 5)) for k in range(10)], color)

    def moon(self, x, y, r, color=(244, 234, 200)):
        for k in range(26):
            a = 2 * math.pi * k / 26
            self.line([(x + r * 1.2 * math.cos(a), y + r * 1.2 * math.sin(a)), (x + r * (1.6 if k % 2 else 1.4) * math.cos(a), y + r * (1.6 if k % 2 else 1.4) * math.sin(a))], 0.9)
        self.blob(x, y, r, r, color, 3, 0.0, 1.6)

    def soldiers(self, x, y, n, step, color, h=15):
        for k in range(n):
            px, py = x + k * step + self.dice.uniform(-1, 1), y + self.dice.uniform(-1.5, 1.5)
            self.line([(px + 3, py), (px + 3, py - h * 1.9)], 0.8)
            self.fill([(px - 3, py), (px - 2.4, py - h * 0.7), (px + 2.4, py - h * 0.7), (px + 3, py)], color)
            self.i.ellipse([(px - 2) * S, (py - h) * S, (px + 2) * S, (py - h * 0.72) * S], fill=235)

    def floor(self, y, color, gap=34):
        """Boards or paving running away to the middle."""
        self.fill([(0, y), (self.w, y), (self.w, self.h), (0, self.h)], color)
        self.line([(0, y), (self.w, y)], 1.4)
        mid = self.w / 2
        for k in range(-24, 25):
            self.line([(mid + k * gap * 0.5, y), (mid + k * gap * 1.5, self.h)], 0.7)
        t = 6
        at = y + 5
        while at < self.h:
            self.line([(0, at), (self.w, at)], 0.7)
            at += t
            t *= 1.5

    def finish(self, tint=(1, 1, 1)):
        """Prints the lines over the washes, a little out of register, on paper."""
        w, h = self.w, self.h
        color = np.asarray(self.color.filter(ImageFilter.GaussianBlur(1.2 * S)).resize((w, h), Image.LANCZOS)).astype(np.float32) / 255
        ink = np.asarray(self.ink.resize((w, h), Image.LANCZOS)).astype(np.float32)[..., None] / 255
        mask = self.mask.resize((w, h), Image.LANCZOS)
        color = np.roll(color, (1, 2), (0, 1))
        big = lambda n: np.asarray(Image.fromarray((self.dice.random((max(2, h // n), max(2, w // n))) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float32)[..., None] / 255
        wash = 0.80 + 0.22 * big(60) + 0.14 * big(18) + 0.05 * big(3)
        # Color gathers at the edge of a wash.
        soft = np.asarray(Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5))).astype(np.float32) / 255
        edge = np.clip(np.abs(soft - color).sum(-1, keepdims=True) * 0.9, 0, 0.22)
        rgb = color * wash * (1 - edge) * np.array(tint)
        rgb = rgb * (1 - ink * 0.92) + np.array(INK) / 255 * ink * 0.92
        return Image.merge("RGBA", [*Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)).split(), mask.point(lambda v: 255 if v > 128 else 0)])


# --- Back cloths

def street(s):
    s.sky((122, 166, 190), (246, 226, 180), 420, 5)
    s.hills(360, 90, (170, 176, 130), 3)
    s.temple(530, 318, 150, 96, 6)
    for x, w, h, wall in ((330, 70, 130, STONE), (640, 80, 120, OCHRE), (400, 60, 96, OCHRE), (585, 60, 90, STONE)):
        s.house(x, 400, w, h, wall)
    s.floor(400, (206, 186, 150))
    for x, w, h, wall in ((180, 150, 230, OCHRE), (0, 190, 300, STONE), (712, 140, 220, STONE), (846, 190, 310, OCHRE)):
        s.house(x, 440, w, h, wall, floors=2)
    s.line([(190, 190), (420, 214), (712, 230)], 1.0) # A washing line across the street.
    for x, y, c in ((270, 200, CREAM), (330, 206, RED), (560, 222, CREAM), (620, 226, BLUE)):
        s.poly([(x, y), (x + 36, y + 3), (x + 34, y + 44), (x + 4, y + 42)], c, 1.3)


def public(s):
    s.sky((140, 178, 196), (250, 228, 176), 420, 6)
    s.hills(330, 80, (176, 178, 134), 8)
    s.box(0, 190, 1024, 26, STONE)
    for k in range(9): # An aqueduct.
        s.box(k * 128 - 14, 216, 28, 170, STONE)
        s.arch(k * 128 + 64, 386, 100, 170, (168, 188, 176) if k % 2 else (184, 190, 160), STONE2)
        s.hatch(k * 128 + 2, 220, 11, 160, 4, 0.1)
    s.floor(384, (214, 192, 152))
    s.temple(250, 420, 290, 210, 6)
    s.house(660, 420, 130, 170, OCHRE)
    s.house(780, 424, 180, 210, STONE)
    s.veiled(520, 430, 150)
    s.cypress(440, 424, 34, 150); s.cypress(600, 424, 34, 170); s.cypress(985, 430, 46, 240)


def storm(s):
    s.sky((22, 28, 48), (92, 84, 98), 440, 0, lines=True)
    for x, y, r in ((120, 60, 130), (330, 40, 110), (560, 66, 140), (800, 44, 130), (980, 80, 110), (430, 120, 90), (700, 130, 100)):
        s.cloud(x, y, r, (70, 72, 92))
    for x, y in ((300, 100), (720, 90)): # Lightning.
        pts, px, py = [(x, y)], x, y
        for k in range(7):
            px += s.dice.uniform(-30, 34); py += 34
            pts.append((px, py))
        back = [(a + 7 - k, b + 2) for k, (a, b) in enumerate(pts)][::-1]
        s.poly(pts + back[1:], (250, 240, 190), 1.0)
    for _ in range(26): # A tempest dropping fire.
        x, y = s.dice.uniform(20, 1000), s.dice.uniform(120, 360)
        s.poly([(x - 4, y), (x - 2, y - 12), (x + 1, y - 24), (x + 4, y - 9), (x + 4, y + 1), (x, y + 4)], (244, 150, 60), 0.9)
    s.hills(400, 70, (60, 60, 76), 4)
    for k in range(12):
        s.house(k * 90 - 20, 420 + (k % 3) * 8, 86, 90 + (k * 37 % 80), mixed((92, 84, 96), (120, 92, 84), (k * 0.37) % 1), floors=2)
    s.floor(430, (96, 88, 96))


def orchard(s):
    s.sky((20, 34, 70), (72, 92, 128), 420, 2, (92, 108, 140))
    s.stars(70, 260)
    s.moon(760, 100, 40)
    s.hills(330, 70, (58, 78, 88), 5)
    s.house(60, 400, 250, 200, (150, 140, 132))
    s.box(150, 248, 26, 38, (250, 200, 96)) # Somebody is up.
    s.box(0, 330, 1024, 90, (134, 122, 112))
    s.box(0, 320, 1024, 14, (150, 138, 126))
    for y in range(345, 420, 15):
        s.line([(0, y), (1024, y)], 0.7)
    s.arch(560, 420, 90, 130, (40, 44, 60), (150, 138, 126))
    s.fill([(0, 418), (1024, 418), (1024, 552), (0, 552)], (66, 92, 74))
    for x, h in ((380, 230), (700, 250), (870, 270)):
        s.tree(x, 450, h, (72, 104, 82), (206, 120, 70))
    for _ in range(260):
        x, y = s.dice.uniform(0, 1024), s.dice.uniform(430, 548)
        s.line([(x - 2, y), (x, y - 7), (x + 2, y)], 0.7)


def interior(s, wall, low, windows, floor):
    s.box(0, 0, 1024, 420, wall)
    s.box(0, 270, 1024, 150, low)
    s.box(0, 258, 1024, 14, GOLD)
    s.box(0, 40, 1024, 16, GOLD, 1.3)
    for k in range(60): # A Greek key along the top.
        x = k * 18
        s.line([(x, 34), (x, 16), (x + 12, 16), (x + 12, 28), (x + 6, 28), (x + 6, 22)], 1.1)
    for x in (120, 330, 694, 904):
        s.column(x, 58, 34, 362, STONE)
    for x in (18, 226, 430, 594, 800, 1006):
        s.box(x - 46, 292, 92, 104, mixed(low, INK, 0.12), 1.2)
    s.floor(420, floor)


def house(s):
    interior(s, OCHRE, RED, 2, (190, 150, 120))
    for x in (225, 800): # Windows on the storm.
        s.arch(x, 250, 130, 176, (52, 60, 92), STONE)
        s.line([(x, 78), (x, 250)], 2); s.line([(x - 64, 160), (x + 64, 160)], 2)
        s.poly([(x - 30, 96), (x - 14, 130), (x - 24, 132), (x + 4, 190), (x - 6, 140), (x + 4, 138), (x - 12, 96)], (250, 240, 190), 0.9)
    s.box(390, 300, 244, 90, WOOD) # The bed.
    s.box(380, 220, 20, 200, WOOD); s.box(624, 220, 20, 200, WOOD)
    s.poly([(400, 330), (624, 330), (640, 404), (384, 404)], CREAM); s.hatch(520, 332, 100, 70, 6, 0.4)
    s.blob(452, 322, 34, 14, CREAM, 4, 0.1); s.blob(566, 322, 34, 14, CREAM, 4, 0.1)
    s.swag(380, 100, 264, 60); s.drape(372, 96, 50, 230); s.drape(602, 96, 50, 230)


def capitol(s):
    s.box(0, 0, 1024, 552, (206, 180, 148))
    s.fill([(140, 60), (884, 60), (884, 380), (140, 380)], (150, 116, 94))
    for k in range(5): # Coffers of a half dome.
        for j in range(12):
            a0, a1 = math.pi * j / 12, math.pi * (j + 1) / 12
            r0, r1 = 330 - k * 60, 330 - (k + 1) * 60
            s.poly([(512 - r * math.cos(a), 360 - r * math.sin(a) * 0.95) for r, a in ((r0, a0), (r0, a1), (r1, a1), (r1, a0))], mixed(STONE, (170, 130, 100), k * 0.2), 1.2)
    s.arch(512, 372, 120, 190, (70, 50, 50), GOLD)
    s.veiled(512, 372, 150)
    for k in range(4): # Benches in a half circle.
        w = 660 - k * 70
        s.box(512 - w / 2, 344 + k * 20, w, 20, mixed(STONE, STONE2, k * 0.25))
    s.box(446, 344, 132, 84, STONE2)
    for x in (60, 176, 848, 964):
        s.column(x, 40, 56, 384)
    s.box(0, 14, 1024, 28, STONE); s.box(0, 0, 1024, 14, GOLD)
    s.swag(204, 44, 200, 50); s.swag(620, 44, 200, 50)
    s.floor(424, (216, 200, 176), 44)


def forum(s):
    s.sky((128, 168, 190), (250, 220, 168), 400, 6)
    s.hills(330, 110, (168, 170, 124), 2)
    s.temple(180, 392, 330, 260, 6)
    s.temple(840, 392, 340, 240, 6, OCHRE)
    s.temple(512, 372, 220, 150, 6)
    s.box(404, 210, 0.1, 0.1, STONE)
    s.column(372, 180, 26, 214); s.veiled(372, 182, 70)
    s.column(652, 180, 26, 214); s.veiled(652, 182, 70)
    s.floor(392, (220, 200, 162), 40)
    s.box(430, 372, 164, 44, STONE) # The rostra with its ships' beaks.
    for k in range(5):
        s.poly([(446 + k * 32, 388), (462 + k * 32, 394), (446 + k * 32, 402)], (122, 90, 50), 1.2)


def antony(s):
    interior(s, (168, 184, 172), (120, 80, 62), 0, (170, 130, 100))
    s.box(400, 84, 224, 150, CREAM) # The world, for dividing in three.
    s.blob(470, 150, 44, 36, LEAF, 7, 0.3); s.blob(556, 134, 40, 26, OCHRE, 7, 0.3); s.blob(540, 192, 56, 20, RED, 7, 0.3)
    s.line([(400, 170), (500, 176), (624, 160)], 1.6); s.line([(510, 84), (512, 176)], 1.6)
    s.drape(182, 70, 90, 250, (98, 72, 112)); s.drape(752, 70, 90, 250, (98, 72, 112))


def camp(s):
    s.sky((112, 116, 150), (246, 178, 116), 400, 5, (240, 200, 170))
    s.hills(360, 120, (140, 120, 120), 6); s.hills(400, 70, (150, 140, 92), 9)
    for k in range(9):
        s.tent(60 + k * 118, 392 + (k % 2) * 10, 76, 56, mixed(CANVAS, STONE2, (k * 0.3) % 1), BLUE)
    s.fill([(0, 420), (1024, 420), (1024, 552), (0, 552)], (162, 146, 96))
    for x, w, h in ((180, 230, 180), (840, 240, 190)):
        s.tent(x, 470, w, h, CANVAS, BLUE)
    for x in (430, 600): # Fires.
        s.poly([(x - 14, 452), (x - 8, 426), (x - 2, 438), (x + 4, 414), (x + 9, 436), (x + 14, 452)], (246, 150, 60), 1.2)
    for _ in range(200):
        x, y = s.dice.uniform(0, 1024), s.dice.uniform(430, 548)
        s.line([(x - 2, y), (x, y - 6), (x + 2, y)], 0.7)


def tent(s):
    s.box(0, 0, 1024, 552, CANVAS)
    for k in range(17): # Seams running up to the pole.
        x = -200 + k * 89
        s.poly([(512, -60), (x, 430), (x + 89, 430)], (206, 180, 134) if k % 2 else (186, 92, 70), 1.4)
        s.upright(x + 60, 250, 24, 170, 5, 0.6)
    s.poly([(436, 430), (512, 130), (588, 430)], (30, 42, 78)) # The door, and the night.
    for x, y in ((512, 210), (498, 270), (530, 300), (480, 340), (548, 370)):
        s.fill([(x + (5 if k % 2 == 0 else 2) * math.sin(math.pi * k / 5), y - (5 if k % 2 == 0 else 2) * math.cos(math.pi * k / 5)) for k in range(10)], (240, 228, 180))
    s.poly([(436, 430), (512, 130), (470, 300), (404, 430)], CANVAS); s.poly([(588, 430), (512, 130), (554, 300), (620, 430)], CANVAS)
    s.box(500, 0, 24, 140, WOOD)
    s.box(120, 330, 170, 96, WOOD); s.line([(120, 360), (290, 360)], 1.6); s.box(192, 348, 26, 22, GOLD, 1.2) # A trunk, armor, spears.
    for x in (800, 830, 862):
        s.line([(x, 428), (x + 14, 130)], 3); s.poly([(x + 8, 134), (x + 16, 92), (x + 22, 134)], BLUE, 1.2)
    s.blob(740, 372, 52, 54, (160, 60, 44), 3, 0.0); s.blob(740, 372, 14, 14, GOLD, 3, 0.0)
    s.floor(430, (156, 120, 84))


def plain(s):
    s.sky((150, 170, 184), (248, 214, 156), 380, 7)
    s.hills(340, 130, (150, 150, 140), 7); s.hills(370, 60, (166, 164, 110), 12)
    s.fill([(0, 384), (1024, 384), (1024, 552), (0, 552)], (190, 174, 112))
    s.line([(0, 384), (1024, 384)], 1.3)
    for row in range(4): # Two armies.
        s.soldiers(20 + row * 9, 392 + row * 13, 32, 12, (70, 98, 130)); s.soldiers(610 + row * 9, 392 + row * 13, 32, 12, RED)
    for x, c in ((90, BLUE), (220, BLUE), (350, BLUE), (680, RED), (800, RED), (930, RED)):
        s.line([(x, 440), (x, 316)], 2); s.box(x + 1, 318, 34, 40, c, 1.3)
    for x, y in ((420, 90), (460, 70), (500, 96), (560, 64), (600, 88)): # Ravens, crows and kites.
        s.line([(x - 16, y - 7), (x - 7, y - 10), (x, y), (x + 7, y - 10), (x + 16, y - 7)], 2.2)


def hill(s):
    s.sky((104, 100, 128), (238, 158, 100), 400, 5, (222, 180, 156))
    s.hills(350, 170, (128, 112, 112), 21); s.hills(420, 190, (132, 122, 84), 25)
    for x, y in ((240, 300), (690, 330), (900, 290)): # Smoke where the tents are burning.
        for k in range(7):
            s.blob(x + k * 9 + s.dice.uniform(-6, 6), y - k * 24, 14 + k * 4, 11 + k * 3, (112, 102, 106), 6, 0.16, 1.1)
        s.poly([(x - 14, y + 16), (x - 8, y - 8), (x, y + 4), (x + 6, y - 14), (x + 14, y + 16)], (246, 150, 60), 1.1)
    s.fill([(0, 420), (1024, 420), (1024, 552), (0, 552)], (150, 134, 88))
    s.soldiers(380, 408, 18, 11, RED, 13)
    for _ in range(200):
        x, y = s.dice.uniform(0, 1024), s.dice.uniform(430, 548)
        s.line([(x - 2, y), (x, y - 7), (x + 2, y)], 0.7)


def rock(s):
    s.sky((16, 24, 52), (66, 78, 112), 420, 3, (70, 82, 114))
    s.stars(90, 300)
    s.moon(230, 110, 34)
    s.hills(390, 130, (52, 58, 82), 14)
    for k in range(14):
        x, y = 60 + k * 70, 366 + (k * 29 % 22)
        s.poly([(x - 4, y), (x, y - 10), (x + 4, y)], (246, 160, 70), 0.8)
    for x, w, h in ((90, 300, 230), (930, 320, 260), (330, 180, 110), (700, 200, 120)):
        s.rock(x, 440, w, h, (92, 92, 110))
    s.fill([(0, 438), (1024, 438), (1024, 552), (0, 552)], (78, 82, 92))
    for _ in range(140):
        x, y = s.dice.uniform(0, 1024), s.dice.uniform(446, 548)
        s.line([(x - 6, y), (x + 5, y + 1)], 0.8)


# --- Wings. Each is drawn for the left side, its cut edge to the right, and turned over for the other.

def w_house(s, rear, tint=0.0):
    w = 170 if rear else 206
    wall = mixed(STONE if rear else OCHRE, (92, 88, 104), tint)
    s.box(0, 60, w, 452, wall)
    s.box(0, 420, w, 92, mixed(RED, (70, 60, 76), tint))
    s.tiles([(0, 62), (0, 20), (w - 30, 20), (w + 14, 62)], mixed(ROOF, (84, 70, 84), tint))
    s.box(40, -10, 34, 34, mixed(ROOF, (84, 70, 84), tint))
    for y in (96, 210):
        for x in (34, 112):
            s.box(x, y, 34, 60, (250, 198, 96) if tint and (x + y) % 5 == 0 else (72, 52, 50)); s.box(x - 14, y - 2, 14, 64, mixed(LEAF, BLUE, 0.5)); s.box(x + 34, y - 2, 14, 64, mixed(LEAF, BLUE, 0.5))
            s.box(x - 6, y + 60, 46, 8, STONE2, 1.2)
    s.arch(w * 0.45, 512, 76, 178, (84, 52, 44), STONE)
    s.upright(w * 0.45 - 30, 380, 62, 130, 12, 1.0)
    s.tiles([(w * 0.1, 322), (w * 0.2, 296), (w * 0.75, 296), (w * 0.88, 322)], RED if not rear else BLUE)
    s.hatch(w - 32, 70, 30, 440, 6, 0.1)


def w_column(s, rear, color=STONE):
    if not rear:
        s.fill([(0, 0), (110, 0), (110, 512), (0, 512)], (150, 112, 92)); s.hatch(0, 0, 110, 512, 7, 0.4)
        s.column(150, 34, 92, 478, color)
        s.box(0, 0, 214, 36, color); s.box(0, 24, 222, 12, GOLD, 1.2)
        s.drape(0, 36, 96, 400, RED, 4)
    else:
        s.column(56, 30, 66, 482, color); s.column(150, 30, 66, 482, color)
        s.box(0, 0, 200, 32, color)


def w_tree(s, rear, leaf, fruit=None):
    if rear:
        s.cypress(70, 512, 100, 470, leaf); s.cypress(150, 512, 74, 330, leaf)
    else:
        s.poly([(20, 512), (40, 300), (30, 120), (74, 120), (84, 300), (110, 512)], WOOD)
        for x in (44, 58, 70): s.line([(x, 130), (x + 6, 500)], 1)
        for k in range(26):
            x, y = s.dice.uniform(0, 170), s.dice.uniform(10, 230)
            s.blob(x, y, s.dice.uniform(28, 50), s.dice.uniform(20, 36), mixed(leaf, DARKLEAF, s.dice.uniform(0, 0.5)), 8, 0.2, 1.3)
            for _ in range(5):
                a, c = x + s.dice.uniform(-24, 24), y + s.dice.uniform(-14, 16)
                s.line([(a - 4, c), (a, c + 4), (a + 4, c)], 0.9)
            if fruit and k % 3 == 0: s.blob(x + 8, y + 10, 6, 6.5, fruit, 3, 0.02, 1.1)
        for k in range(9):
            s.blob(20 + k * 22, 500, 22, 24, mixed(leaf, DARKLEAF, 0.4), 6, 0.2, 1.2)


def w_curtain(s, rear, color):
    if rear:
        s.drape(0, 0, 150, 500, color, 6)
    else:
        s.fill([(0, 0), (60, 0), (60, 512), (0, 512)], WOOD)
        s.drape(0, 0, 216, 200, color, 7); s.poly([(0, 0), (216, 0), (190, 190), (96, 300), (70, 512), (0, 512)], color)
        for k in range(9):
            s.line([(20 + k * 23, 4), (16 + k * 19, 160), (10 + k * 9.6, 296), (6 + k * 7, 506)], 1.2 if k % 2 else 0.8)
        s.poly([(60, 286), (108, 280), (104, 306), (58, 312)], GOLD)


def w_tent(s, rear):
    if rear:
        s.tent(76, 512, 150, 300, CANVAS, BLUE)
    else:
        s.poly([(0, 40), (60, 60), (206, 250), (214, 512), (0, 512)], CANVAS)
        s.poly([(0, 512), (0, 220), (70, 300), (96, 512)], (72, 52, 48))
        for k in range(6): s.line([(0, 44 + k * 6), (50 + k * 30, 100 + k * 32), (110 + k * 20, 508)], 1)
        s.pole((206, 250), (232, 512), 4)
        s.pole((170, 512), (190, 120), 7); s.poly([(180, 124), (192, 70), (202, 124)], BLUE)


def w_rock(s, rear, color):
    s.rock(40, 512, 300 if not rear else 220, 440 if not rear else 260, color)
    if not rear:
        s.poly([(96, 210), (120, 120), (104, 60), (128, 110), (150, 70), (134, 130), (128, 215)], (92, 70, 58))
        s.pole((116, 130), (76, 70), 8, (92, 70, 58)); s.pole((132, 160), (182, 84), 8, (92, 70, 58))


def w_spears(s, rear, color):
    for k in range(6 if rear else 9):
        x = 14 + k * 20
        tip, high = x + s.dice.uniform(-6, 20), 60 + s.dice.uniform(0, 60)
        s.pole((x, 512), (tip, high), 6)
        s.poly([(tip - 8, high + 6), (tip, high - 40), (tip + 8, high + 6)], (190, 190, 190), 1.3)
    s.box(66, 110, 100, 120, color); s.blob(116, 168, 26, 26, GOLD, 9, 0.2); s.box(58, 100, 116, 12, WOOD)
    for k in range(3 if rear else 4):
        s.blob(26 + k * 52, 440, 38, 56, mixed(color, STONE2, 0.2 * k), 3, 0.0); s.blob(26 + k * 52, 440, 10, 12, GOLD, 3, 0.0)
    s.fill([(0, 480), (206, 480), (214, 512), (0, 512)], (150, 134, 88))


# --- Borders, hanging from the top.

def b_clouds(s, color):
    for k in range(13):
        s.cloud(k * 86, 40 + (k * 37 % 30), 84, color)
    s.fill([(0, 0), (1024, 0), (1024, 40), (0, 40)], color)


def b_swags(s, color=RED):
    for k in range(6):
        s.swag(k * 171, 8, 171, 92 if k % 2 else 104, color)
    for k in range(7):
        s.drape(k * 171 - 14, 0, 28, 104, color, 2)
    s.box(0, 0, 1024, 14, GOLD)


def b_leaves(s, leaf):
    for k in range(60):
        s.blob(s.dice.uniform(0, 1024), s.dice.uniform(0, 74), s.dice.uniform(26, 48), s.dice.uniform(16, 30), mixed(leaf, DARKLEAF, s.dice.uniform(0, 0.6)), 8, 0.2, 1.2)
    s.fill([(0, 0), (1024, 0), (1024, 20), (0, 20)], DARKLEAF)


def b_beam(s, color=STONE):
    s.box(0, 0, 1024, 70, color); s.box(0, 60, 1024, 16, GOLD)
    for k in range(32): s.box(k * 32 + 6, 76, 20, 14, color, 1.2)
    for k in range(16): s.blob(k * 64 + 32, 32, 16, 16, GOLD, 8, 0.2, 1.1)


def b_canvas(s):
    for k in range(16):
        c = CANVAS if k % 2 else (186, 92, 70)
        s.poly([(k * 64, 0), (k * 64 + 64, 0), (k * 64 + 64, 74), (k * 64 + 32, 108), (k * 64, 74)], c); s.line([(k * 64 + 4, 64), (k * 64 + 32, 96), (k * 64 + 60, 64)], 1)


DARK = (74, 78, 98)
PLACES = {
    "street": (street, lambda s, r: w_house(s, r), lambda s: b_clouds(s, (240, 230, 206))),
    "public": (public, lambda s, r: w_tree(s, r, LEAF) if r else w_column(s, r), lambda s: b_clouds(s, (240, 230, 206))),
    "storm": (storm, lambda s, r: w_house(s, r, 0.6), lambda s: b_clouds(s, DARK)),
    "orchard": (orchard, lambda s, r: w_tree(s, r, (72, 104, 82), (206, 120, 70)), lambda s: b_leaves(s, (72, 104, 82))),
    "house": (house, lambda s, r: w_column(s, r) if r else w_curtain(s, r, RED), b_swags),
    "capitol": (capitol, lambda s, r: w_column(s, r), b_beam),
    "forum": (forum, lambda s, r: w_column(s, r) if r else w_house(s, r), lambda s: b_clouds(s, (240, 230, 206))),
    "antony": (antony, lambda s, r: w_curtain(s, r, (98, 72, 112)), lambda s: b_swags(s, (98, 72, 112))),
    "camp": (camp, lambda s, r: w_tent(s, r), lambda s: b_clouds(s, (214, 170, 150))),
    "tent": (tent, lambda s, r: w_curtain(s, r, (186, 92, 70)) if not r else w_spears(s, r, BLUE), b_canvas),
    "plain": (plain, lambda s, r: w_spears(s, r, BLUE), lambda s: b_clouds(s, (240, 226, 196))),
    "hill": (hill, lambda s, r: w_rock(s, r, (134, 120, 108)), lambda s: b_clouds(s, (200, 158, 140))),
    "rock": (rock, lambda s, r: w_rock(s, r, (88, 88, 106)), lambda s: b_clouds(s, (62, 72, 104))),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for n, (name, (back, wing, border)) in enumerate(PLACES.items()):
        if sys.argv[1:] and name not in sys.argv[1:]:
            continue
        sheet = Image.new("RGBA", SIZE, (0, 0, 0, 0))
        s = Sheet(1024, 552, 100 + n)
        back(s)
        sheet.paste(s.finish(), (0, 0))
        s = Sheet(1024, 128, 200 + n, True)
        border(s)
        sheet.paste(s.finish(), (0, 560))
        for k in range(4):
            s = Sheet(240, 512, 300 + n * 10 + k, True)
            (wing if name != "plain" or k < 2 else lambda s, r: w_spears(s, r, RED))(s, k % 2 == 1) # The other army.
            made = s.finish()
            sheet.paste(made if k < 2 else made.transpose(Image.FLIP_LEFT_RIGHT), (k * 256 + 8, 700))
        # Color under the clear parts, so that far copies have no dark rims.
        rgb = np.asarray(sheet).copy()
        rgb[rgb[..., 3] == 0, :3] = (150, 120, 96)
        Image.fromarray(rgb).save(OUT / f"{name}.webp", quality=86, method=6, exact=True)
        print(name, (OUT / f"{name}.webp").stat().st_size // 1024, "KB")


main()
