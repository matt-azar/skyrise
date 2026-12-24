#!/usr/bin/env python3
"""Paints the Grand Carousel's pictures and the wear of its paint into art/textures/pier_carousel/.

  tools/pier_carousel/art.py

pictures.png holds the seaside scenes, the panels of the middle drum and the mirrors, laid out as
PLACES says. Its alpha is 0.2 where it is mirror. wear.png is a pattern that repeats: red for how
easily paint chips off, green for fine cracks, blue for dirt.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/pier_carousel"
SIZE = 2048
# Pixels: left, top, width, height.
PLACES = {f"scene_{i}": (1024 * (i % 2), 340 * (i // 2), 1024, 340) for i in range(5)}
PLACES |= {"title": (1024, 680, 1024, 340)}
PLACES |= {f"panel_{i}": (340 * i, 1020, 340, 680) for i in range(3)}
PLACES |= {"mirror_0": (1020, 1020, 514, 680), "mirror_1": (1534, 1020, 514, 680), "organ_0": (0, 1700, 682, 348), "organ_1": (682, 1700, 682, 348), "organ_2": (1364, 1700, 684, 348)}
rng = np.random.default_rng(1924)


def hexed(code):
    return tuple(int(code[i:i + 2], 16) for i in (0, 2, 4))


def noise(w, h, across, down, wrap=False):
    small = rng.random((down, across))
    if wrap:
        small = np.tile(small, (3, 3))
        big = np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((w * 3, h * 3), Image.BICUBIC), np.float32) / 255
        return big[h:2 * h, w:2 * w]
    return np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255


class Canvas:
    """A picture painted at twice its size, whose edges get a hand's wobble at the end."""

    def __init__(self, w, h, top, bottom):
        self.w, self.h = w * 2, h * 2
        t = np.linspace(0, 1, self.h)[:, None, None]
        a = np.array(hexed(top)) * (1 - t) + np.array(hexed(bottom)) * t
        a = a + (noise(self.w, self.h, 9, 14)[..., None] - 0.5) * 26
        self.image = Image.fromarray(np.clip(np.broadcast_to(a, (self.h, self.w, 3)), 0, 255).astype(np.uint8))
        self.draw = ImageDraw.Draw(self.image)

    def s(self, points):
        return [(x * self.h, y * self.h) for x, y in points] # Both in heights.

    def poly(self, points, color):
        self.draw.polygon(self.s(points), fill=hexed(color))

    def oval(self, x, y, rx, ry, color):
        self.draw.ellipse([*self.s([(x - rx, y - ry)])[0], *self.s([(x + rx, y + ry)])[0]], fill=hexed(color))

    def line(self, points, color, wide):
        self.draw.line(self.s(points), fill=hexed(color), width=max(int(wide * self.h), 1), joint="curve")

    def rect(self, x, y, w, h, color):
        self.poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], color)

    def clouds(self, spots, light, shade):
        for x, y, size in spots:
            layer = Image.new("L", self.image.size, 0)
            d = ImageDraw.Draw(layer)
            for k in range(9):
                r = size * rng.uniform(0.35, 0.7) * (1 - abs(k - 4) / 6)
                cx = x + (k - 4) * size * 0.42
                d.ellipse([(cx - r) * self.h, (y - r * 0.8) * self.h, (cx + r) * self.h, (y + r * 0.45) * self.h], fill=235)
            layer = layer.filter(ImageFilter.GaussianBlur(self.h * 0.012))
            self.image.paste(Image.new("RGB", self.image.size, hexed(shade)), (0, int(size * 0.12 * self.h)), layer)
            self.image.paste(Image.new("RGB", self.image.size, hexed(light)), (0, 0), layer)
        self.draw = ImageDraw.Draw(self.image)

    def sea(self, top, colors, foam="d8d6c4", rows=16):
        wide = self.w / self.h
        for i in range(rows):
            t = i / rows
            y = top + (1 - top) * t ** 1.25
            c = np.array(hexed(colors[0])) * (1 - t) + np.array(hexed(colors[1])) * t
            pts, phase, big = [], rng.uniform(0, 6), 0.004 + 0.02 * t
            for x in np.linspace(0, wide, 90):
                pts.append((x, y + big * (abs(math.sin(x * (14 - 8 * t) + phase)) - 0.6)))
            self.draw.polygon(self.s(pts + [(wide, 1), (0, 1)]), fill=tuple(int(v) for v in c * rng.uniform(0.94, 1.05)))
            for k in range(int(6 + 8 * t)):
                j = rng.integers(0, 84)
                self.line(pts[j:j + rng.integers(2, 6)], foam, 0.003 + 0.006 * t * rng.random())

    def done(self, wobble=6):
        a = np.asarray(self.image, np.float32)
        dx, dy = (noise(self.w, self.h, 70, 30) - 0.5) * wobble, (noise(self.w, self.h, 70, 30) - 0.5) * wobble
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        a = a[np.clip(yy + dy, 0, self.h - 1).astype(int), np.clip(xx + dx, 0, self.w - 1).astype(int)]
        strokes = noise(self.w, self.h, 60, 260) * 0.6 + noise(self.w, self.h, 240, 90) * 0.4
        a = a * (0.86 + 0.26 * strokes[..., None])
        a = a * np.array([1.0, 0.95, 0.82]) + np.array([8, 5, 0]) # Yellowed varnish
        edge = np.minimum(np.minimum(xx, self.w - xx), np.minimum(yy, self.h - yy)) / self.h
        a = a * (0.72 + 0.28 * np.clip(edge / 0.16, 0, 1))[..., None]
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((self.w // 2, self.h // 2), Image.LANCZOS)


def gulls(c, spots):
    for x, y, s in spots:
        c.line([(x - s, y - s * 0.3), (x - s * 0.45, y - s * 0.55), (x, y), (x + s * 0.45, y - s * 0.55), (x + s, y - s * 0.3)], "e8e2d0", 0.008)


def lighthouse():
    c = Canvas(1024, 340, "6e95a6", "e2c79a")
    c.clouds([(0.45, 0.25, 0.28), (2.55, 0.32, 0.32), (1.2, 0.16, 0.2)], "f0e4cc", "c0a894")
    c.sea(0.6, ("5b8a92", "1f4a58"))
    c.poly([(1.35, 0.78), (1.5, 0.62), (1.68, 0.55), (1.95, 0.53), (2.15, 0.6), (2.4, 0.74), (2.5, 0.84), (1.3, 0.86)], "5a4a3c")
    c.poly([(1.5, 0.64), (1.7, 0.56), (1.9, 0.545), (1.8, 0.7), (1.55, 0.78)], "7c6a54")
    c.poly([(1.72, 0.56), (1.765, 0.16), (1.895, 0.16), (1.94, 0.56)], "e8dcc4")
    for k in range(3):
        y = 0.22 + k * 0.115
        w = lambda q: 0.065 + (q - 0.16) / 0.4 * 0.045
        c.poly([(1.83 - w(y), y), (1.83 + w(y), y), (1.83 + w(y + 0.055), y + 0.055), (1.83 - w(y + 0.055), y + 0.055)], "9c3f35")
    c.poly([(1.88, 0.16), (1.895, 0.16), (1.94, 0.56), (1.9, 0.56)], "b5a78e")
    c.rect(1.745, 0.14, 0.17, 0.025, "3b3a38"); c.rect(1.785, 0.07, 0.09, 0.075, "f4d98a"); c.poly([(1.77, 0.075), (1.83, 0.015), (1.89, 0.075)], "9c3f35")
    c.poly([(1.785, 0.09), (0.55, 0.0), (0.4, 0.1), (1.785, 0.115)], "e6d2a0")
    c.rect(1.98, 0.46, 0.2, 0.12, "d9c9a8"); c.poly([(1.96, 0.47), (2.08, 0.37), (2.2, 0.47)], "7a4136"); c.rect(2.03, 0.5, 0.035, 0.05, "3d4d52")
    for k in range(14):
        x = 1.3 + k * 0.09
        c.oval(x, 0.85 + 0.02 * math.sin(k * 2), 0.06, 0.03, "dfe0d2")
    c.poly([(0.5, 0.62), (0.62, 0.3), (0.64, 0.62)], "e9dfc6"); c.poly([(0.66, 0.62), (0.65, 0.34), (0.78, 0.6)], "d2c3a2"); c.poly([(0.46, 0.63), (0.84, 0.63), (0.76, 0.69), (0.53, 0.69)], "6d3a2c")
    gulls(c, [(1.15, 0.3, 0.05), (1.3, 0.38, 0.035), (2.4, 0.2, 0.05)])
    return c.done()


def steamer():
    c = Canvas(1024, 340, "d8a070", "f0d9a4")
    c.oval(2.35, 0.5, 0.17, 0.17, "f6e0a0")
    c.clouds([(0.6, 0.2, 0.3), (1.9, 0.14, 0.26)], "f2dcb8", "b98068")
    c.sea(0.62, ("a9826a", "274c58"), "ecd3a2")
    c.poly([(0.75, 0.6), (2.15, 0.56), (2.22, 0.53), (2.1, 0.74), (0.86, 0.74)], "2b3a44")
    c.poly([(0.76, 0.62), (2.16, 0.58), (2.15, 0.6), (0.77, 0.64)], "c9a050")
    c.poly([(0.88, 0.5), (1.98, 0.48), (1.98, 0.58), (0.88, 0.61)], "eadfc6")
    for k in range(15):
        c.rect(0.93 + k * 0.068, 0.525, 0.035, 0.035, "4c6066")
    c.rect(1.05, 0.42, 0.8, 0.07, "d8cbaa")
    c.oval(1.42, 0.64, 0.17, 0.17, "9c3f35"); c.oval(1.42, 0.64, 0.14, 0.14, "e0d2ae")
    for k in range(10):
        a = k * math.tau / 10
        c.line([(1.42, 0.64), (1.42 + 0.14 * math.cos(a), 0.64 + 0.14 * math.sin(a))], "9c3f35", 0.012)
    c.rect(1.18, 0.12, 0.085, 0.32, "9c3f35"); c.rect(1.18, 0.12, 0.085, 0.06, "242424"); c.rect(1.56, 0.12, 0.085, 0.32, "9c3f35"); c.rect(1.56, 0.12, 0.085, 0.06, "242424")
    for x0 in (1.22, 1.6):
        for k in range(14):
            c.oval(x0 - 0.06 * k, 0.1 - 0.01 * k + 0.02 * math.sin(k * 1.7), 0.04 + 0.006 * k, 0.03 + 0.004 * k, "7c6d66" if k % 2 else "8d7c72")
    c.line([(2.02, 0.56), (2.06, 0.16)], "5a4030", 0.014); c.line([(0.92, 0.5), (0.9, 0.2)], "5a4030", 0.014)
    for k in range(18):
        t = k / 18
        c.poly([(0.9 + 1.16 * t, 0.2 - 0.04 * t + 0.1 * math.sin(t * math.pi)), (0.96 + 1.16 * t, 0.2 - 0.04 * t + 0.1 * math.sin(t * math.pi)), (0.93 + 1.16 * t, 0.26 - 0.04 * t + 0.1 * math.sin(t * math.pi))], ("9c3f35", "4b7f79", "e0c070")[k % 3])
    for k in range(20):
        c.oval(0.8 + k * 0.075, 0.755 + 0.012 * math.sin(k * 2.1), 0.055, 0.022, "ead9b8")
    return c.done()


def pavilion():
    c = Canvas(1024, 340, "4d7f92", "cfdcc6")
    c.clouds([(0.35, 0.3, 0.3), (1.3, 0.18, 0.22), (2.7, 0.24, 0.3)], "f0ead6", "a8b8ae")
    c.sea(0.66, ("6fa09a", "20505c"))
    for k in range(26):
        x = 0.25 + k * 0.1
        c.line([(x, 0.6), (x + 0.012, 0.86 + 0.02 * math.sin(k * 3))], "4a3a2e", 0.013)
        c.line([(x, 0.62), (x + 0.1, 0.8)], "5d4a3a", 0.007); c.line([(x + 0.1, 0.62), (x, 0.8)], "5d4a3a", 0.007)
    c.rect(0.2, 0.57, 2.65, 0.05, "8a6f52"); c.rect(0.2, 0.565, 2.65, 0.012, "d8c49a")
    for k in range(70):
        c.line([(0.2 + k * 0.038, 0.57), (0.2 + k * 0.038, 0.525)], "e4d8ba", 0.006)
    c.line([(0.2, 0.525), (2.85, 0.525)], "e4d8ba", 0.009)
    c.rect(1.2, 0.36, 0.8, 0.21, "e8d9b6")
    for k in range(7):
        c.rect(1.235 + k * 0.11, 0.41, 0.07, 0.16, "4b7f79"); c.oval(1.27 + k * 0.11, 0.41, 0.035, 0.035, "4b7f79")
    c.rect(1.16, 0.34, 0.88, 0.035, "a8503f")
    for x, r in ((1.6, 0.17), (1.25, 0.085), (1.95, 0.085)):
        c.poly([(x + r * math.cos(a), 0.34 - r * 1.15 * math.sin(a) ** 0.8) for a in np.linspace(0.001, math.pi - 0.001, 20)], "a8503f")
        for a in (0.35, 0.65):
            c.line([(x + r * (2 * a - 1) * math.sin(q), 0.34 - r * 1.15 * math.cos(q) ** 0.8) for q in np.linspace(0, 1.55, 8)][::-1], "cf8a66", 0.008)
        c.line([(x, 0.34 - r * 1.15), (x, 0.28 - r * 1.35)], "c9a050", 0.012)
        c.poly([(x, 0.28 - r * 1.35), (x + 0.075, 0.3 - r * 1.35), (x, 0.325 - r * 1.35)], "e0c070")
    c.oval(0.62, 0.38, 0.15, 0.15, "7a4136"); c.oval(0.62, 0.38, 0.132, 0.132, "a5bcb2")
    for k in range(8):
        a = k * math.tau / 8
        c.line([(0.62, 0.38), (0.62 + 0.14 * math.cos(a), 0.38 + 0.14 * math.sin(a))], "7a4136", 0.007)
        c.oval(0.62 + 0.15 * math.cos(a), 0.4 + 0.15 * math.sin(a), 0.022, 0.018, ("e0c070", "4b7f79")[k % 2])
    c.line([(0.55, 0.57), (0.62, 0.38), (0.69, 0.57)], "7a4136", 0.012)
    for k in range(16):
        x = 0.3 + k * 0.155
        if not 1.1 < x < 2.05:
            c.oval(x, 0.5, 0.012, 0.014, "e2b996"); c.poly([(x - 0.018, 0.56), (x, 0.505), (x + 0.018, 0.56)], ("9c3f35", "2f4a5a", "e8dcc4", "7a6a3a")[k % 4])
    c.line([(2.5, 0.57), (2.5, 0.2)], "5a4030", 0.012)
    c.poly([(2.5, 0.2), (2.72, 0.24), (2.5, 0.29)], "9c3f35")
    gulls(c, [(2.3, 0.3, 0.05), (0.95, 0.2, 0.045)])
    return c.done()


def bathers():
    c = Canvas(1024, 340, "78a4ac", "ead4a4")
    c.clouds([(1.5, 0.2, 0.32), (2.8, 0.16, 0.2)], "f3e8cf", "c2b39c")
    c.sea(0.42, ("5f9a98", "8fb6a4"), rows=9)
    c.poly([(0, 0.62)] + [(x, 0.6 + 0.02 * math.sin(x * 5)) for x in np.linspace(0, 3.02, 30)] + [(3.02, 1), (0, 1)], "d9bd88")
    c.line([(x, 0.6 + 0.02 * math.sin(x * 5)) for x in np.linspace(0, 3.02, 30)], "f2ead2", 0.02)
    for k, tone in enumerate(("9c3f35", "4b7f79", "c9a050", "35495e")):
        x = 0.16 + k * 0.33
        c.poly([(x, 0.86), (x, 0.42), (x + 0.13, 0.3), (x + 0.26, 0.42), (x + 0.26, 0.86)], "eadfc6")
        for j in range(4):
            c.poly([(x + 0.0325 * 2 * j, 0.86), (x + 0.0325 * 2 * j, 0.43 - abs(0) ), (x + 0.0325 * (2 * j + 1), 0.43), (x + 0.0325 * (2 * j + 1), 0.86)], tone)
        c.poly([(x - 0.03, 0.44), (x + 0.13, 0.29), (x + 0.29, 0.44), (x + 0.26, 0.45), (x + 0.13, 0.33), (x, 0.45)], "6d4a36")
        c.rect(x + 0.08, 0.56, 0.1, 0.3, "5a4236"); c.oval(x + 0.13, 0.66, 0.016, 0.02, "e4c78a")
        c.oval(x + 0.03, 0.88, 0.035, 0.045, "4a3a2e"); c.oval(x + 0.23, 0.88, 0.035, 0.045, "4a3a2e")
    for x, y, r, tone in ((1.85, 0.62, 0.23, "9c3f35"), (2.6, 0.66, 0.2, "4b7f79")):
        c.line([(x, y - 0.1), (x + 0.05, y + 0.28)], "5a4030", 0.012)
        for j in range(6):
            a0, a1 = math.pi * j / 6, math.pi * (j + 1) / 6
            c.poly([(x, y - r * 0.75)] + [(x - r * math.cos(a), y - 0.12 - r * 0.35 * math.sin(a) * 0 + 0.03 * math.sin(a)) for a in (a0, a1)], tone if j % 2 else "eadfc6")
        c.oval(x + 0.05, y + 0.29, 0.2, 0.025, "b8985f")
    def person(x, y, h, suit, hair):
        c.poly([(x - 0.03 * h, y), (x - 0.045 * h, y - 0.3 * h), (x - 0.05 * h, y - 0.62 * h), (x + 0.05 * h, y - 0.62 * h), (x + 0.045 * h, y - 0.3 * h), (x + 0.04 * h, y)], "dba987")
        c.poly([(x - 0.06 * h, y - 0.25 * h), (x - 0.055 * h, y - 0.66 * h), (x + 0.055 * h, y - 0.66 * h), (x + 0.06 * h, y - 0.25 * h)], suit)
        for j in range(4):
            c.line([(x - 0.055 * h, y - (0.3 + 0.09 * j) * h), (x + 0.055 * h, y - (0.3 + 0.09 * j) * h)], "eadfc6", 0.008)
        c.line([(x - 0.05 * h, y - 0.63 * h), (x - 0.15 * h, y - 0.45 * h)], "dba987", 0.02); c.line([(x + 0.05 * h, y - 0.63 * h), (x + 0.16 * h, y - 0.8 * h)], "dba987", 0.02)
        c.oval(x, y - 0.77 * h, 0.055 * h, 0.07 * h, "dba987"); c.oval(x, y - 0.81 * h, 0.06 * h, 0.05 * h, hair)
    person(2.13, 0.92, 0.42, "35495e", "3a2a20"); person(2.32, 0.93, 0.4, "9c3f35", "c9a050"); person(1.55, 0.78, 0.26, "4b7f79", "4a3020")
    c.oval(2.22, 0.5, 0.05, 0.05, "e0c070"); c.poly([(2.19, 0.47), (2.25, 0.46), (2.24, 0.54), (2.2, 0.54)], "9c3f35")
    c.poly([(2.86, 0.7), (2.875, 0.62), (2.9, 0.62), (2.915, 0.7)], "e9e2cf"); c.oval(2.8875, 0.605, 0.013, 0.016, "4a3524"); c.line([(2.88, 0.7), (2.88, 0.73)], "dba987", 0.008); c.line([(2.897, 0.7), (2.897, 0.73)], "dba987", 0.008)
    return c.done()


def whale():
    c = Canvas(1024, 340, "2d4a66", "c99a72")
    c.oval(0.5, 0.26, 0.11, 0.11, "f2e4bc"); c.oval(0.54, 0.24, 0.1, 0.1, "49637a")
    for k in range(26):
        x, y = rng.uniform(0, 3), rng.uniform(0.02, 0.35)
        c.oval(x, y, 0.005, 0.005, "f2e4bc")
    c.clouds([(2.5, 0.42, 0.3)], "d8a884", "8a6a70")
    c.sea(0.6, ("6a7480", "173544"), "c9c2ae")
    body = [(1.0, 0.72), (1.02, 0.58), (1.12, 0.48), (1.35, 0.42), (1.65, 0.46), (1.9, 0.56), (2.1, 0.62), (2.22, 0.56), (2.26, 0.44), (2.18, 0.36), (2.3, 0.37), (2.38, 0.43), (2.5, 0.37), (2.62, 0.38), (2.5, 0.45), (2.44, 0.56), (2.36, 0.68), (2.2, 0.76), (1.6, 0.8)]
    c.poly(body, "33505c")
    c.poly([(1.0, 0.7), (1.1, 0.66), (1.45, 0.7), (1.8, 0.7), (2.1, 0.74), (1.6, 0.8), (1.02, 0.76)], "b9b2a0")
    for k in range(7):
        c.line([(1.05, 0.69 + 0.012 * k), (1.7, 0.715 + 0.011 * k)], "7f8a86", 0.005)
    c.oval(1.22, 0.62, 0.022, 0.018, "e8dcc4"); c.oval(1.215, 0.62, 0.012, 0.012, "1b1b1b"); c.line([(1.02, 0.66), (1.12, 0.675), (1.2, 0.665)], "1f343d", 0.008)
    c.line([(1.36, 0.43), (1.36, 0.22)], "dfe4da", 0.02)
    for s in (-1, 1):
        c.line([(1.36, 0.24), (1.36 + s * 0.07, 0.15), (1.36 + s * 0.16, 0.16), (1.36 + s * 0.2, 0.26)], "dfe4da", 0.016)
    for k in range(17):
        c.oval(0.98 + 0.09 * k, 0.78 + 0.012 * math.sin(k * 1.9), 0.07, 0.024, "cfd0c0")
    c.poly([(2.75, 0.63), (2.78, 0.4), (2.9, 0.6)], "e2d2ae"); c.poly([(2.68, 0.64), (2.94, 0.64), (2.89, 0.69), (2.73, 0.69)], "5a3328")
    return c.done()


def roses(c, spots):
    for x, y, r, tone in spots:
        for k in range(3):
            a = rng.uniform(0, 6.28)
            c.poly([(x + r * math.cos(a), y + r * math.sin(a)), (x + 1.9 * r * math.cos(a + 0.25), y + 1.9 * r * math.sin(a + 0.25)), (x + r * math.cos(a + 0.8), y + r * math.sin(a + 0.8))], "4f6a4a")
        base = np.array(hexed(tone))
        for k in range(5):
            q = r * (1 - k * 0.19)
            c.draw.ellipse([(x - q + 0.12 * q * (k % 2)) * c.h, (y - q) * c.h, (x + q) * c.h, (y + q - 0.1 * q * (k % 3)) * c.h], fill=tuple(int(min(v * (0.72 + 0.12 * k), 255)) for v in base))


def tall(kind):
    c = Canvas(340, 680, ("cdbb94", "3f6f6b", "d9c7a0")[kind], ("b59f78", "2c5450", "bfa67a")[kind])
    m = 0.25 # Middle, in heights
    if kind == 0:
        for k in range(18):
            a0, a1 = math.pi * (k + 0.1) / 18, math.pi * (k + 0.75) / 18
            c.poly([(m, 0.62)] + [(m - 0.7 * math.cos(a), 0.62 - 0.7 * math.sin(a)) for a in (a0, a1)], "d9c79c" if k % 2 else "c78f5c")
        for k in range(9): # Scallop shell
            a0, a1 = 0.25 + (math.pi - 0.5) * k / 9, 0.25 + (math.pi - 0.5) * (k + 1) / 9
            q = [(m, 0.66)] + [(m - (0.19 + 0.012 * math.sin((a - a0) / (a1 - a0) * math.pi)) * math.cos(a), 0.66 - (0.25 + 0.014 * math.sin((a - a0) / (a1 - a0) * math.pi)) * math.sin(a)) for a in np.linspace(a0, a1, 6)]
            c.poly(q, "e8d8b8" if k % 2 else "c98a70")
        c.poly([(m - 0.05, 0.66), (m + 0.05, 0.66), (m + 0.07, 0.7), (m - 0.07, 0.7)], "b87558")
        roses(c, [(m - 0.13, 0.76, 0.045, "a03c38"), (m, 0.79, 0.055, "d0a090"), (m + 0.13, 0.76, 0.045, "a03c38"), (m - 0.07, 0.86, 0.035, "d0a090"), (m + 0.07, 0.86, 0.035, "c0604c")])
    elif kind == 1:
        c.line([(m, 0.24), (m, 0.68)], "d0b070", 0.03); c.line([(m - 0.1, 0.33), (m + 0.1, 0.33)], "d0b070", 0.026)
        c.line([(m - 0.15 * math.cos(a), 0.56 + 0.13 * math.sin(a)) for a in np.linspace(0, math.pi, 16)], "d0b070", 0.03)
        for s in (-1, 1):
            c.poly([(m + s * 0.15, 0.5), (m + s * 0.115, 0.585), (m + s * 0.195, 0.575)], "d0b070")
        c.draw.ellipse([(m - 0.035) * c.h, 0.17 * c.h, (m + 0.035) * c.h, 0.24 * c.h], outline=hexed("d0b070"), width=int(0.014 * c.h))
        c.line([(m + 0.075 * math.sin(t * 9), 0.2 + 0.5 * t) for t in np.linspace(0, 1, 50)], "e4d9bc", 0.013)
        roses(c, [(m - 0.12, 0.77, 0.04, "c0604c"), (m, 0.8, 0.055, "b04440"), (m + 0.12, 0.77, 0.04, "d8b09a"), (m - 0.05, 0.13, 0.03, "c0604c"), (m + 0.05, 0.13, 0.03, "d8b09a")])
    else:
        c.oval(m, 0.45, 0.185, 0.27, "a08048"); c.oval(m, 0.45, 0.17, 0.255, "7fa4a8")
        c.poly([(m - 0.165, 0.51), (m + 0.165, 0.51), (m + 0.12, 0.63), (m, 0.7), (m - 0.12, 0.63)], "2d5f6a")
        c.poly([(m - 0.1, 0.53), (m + 0.11, 0.52), (m + 0.08, 0.58), (m - 0.075, 0.58)], "5a3328")
        for x, t, w in ((-0.05, 0.27, 0.05), (0.02, 0.22, 0.06), (0.075, 0.3, 0.035)):
            c.line([(m + x, 0.53), (m + x, t)], "4a3424", 0.008)
            for j in range(3):
                y = t + 0.015 + j * (0.52 - t) / 3.2
                c.poly([(m + x - w * (0.6 + 0.2 * j), y), (m + x + w * (0.6 + 0.2 * j), y), (m + x + w * (0.75 + 0.2 * j), y + (0.5 - t) / 3.6), (m + x - w * (0.5 + 0.2 * j), y + (0.5 - t) / 3.6)], "efe4ca")
        roses(c, [(m - 0.1, 0.78, 0.045, "a03c38"), (m + 0.1, 0.78, 0.045, "a03c38"), (m, 0.82, 0.055, "d8b09a"), (m - 0.1, 0.13, 0.035, "d8b09a"), (m + 0.1, 0.13, 0.035, "a03c38")])
    for inset, tone, wide in ((0.012, "a08048", 0.012), (0.03, "7a3a30", 0.005)): # Lining
        c.draw.rounded_rectangle([inset * c.h, inset * c.h, c.w - inset * c.h, c.h - inset * c.h], int(0.05 * c.h), outline=hexed(tone), width=int(wide * c.h))
    return c.done()


def title():
    c = Canvas(1024, 340, "7c332b", "5f2520")
    font = lambda name, size: ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)
    for text, y, f, tone in (("GRAND CAROUSEL", 0.42, font("sign", 300), "e0bf72"), ("CLOUD PIER  1924", 0.78, font("sign_light", 112), "e6dac0")):
        for off, color in ((7, "2a120e"), (0, tone)):
            c.draw.text((c.w / 2 + off, y * c.h + off), text, font=f, fill=hexed(color), anchor="mm")
    c.draw.rounded_rectangle([26, 26, c.w - 26, c.h - 26], 60, outline=hexed("c29a4a"), width=12)
    return c.done(3)


def organ(kind):
    c = Canvas(682, 348, ("cdbb94", "3f6f6b", "cdbb94")[kind], ("b09a70", "2c5450", "b09a70")[kind])
    wide = 682 / 348
    m = wide / 2
    if kind == 1:
        for text, y, size, tone in (("MARCHBANKS", 0.34, 190, "e0bf72"), ("CONCERT BAND ORGAN", 0.63, 88, "e6dac0")):
            c.draw.text((c.w / 2, y * c.h), text, font=ImageFont.truetype(str(ROOT / "art/fonts/sign.ttf"), size), fill=hexed(tone), anchor="mm")
        roses(c, [(m + x, 0.82, 0.06, t) for x, t in ((-0.16, "c0604c"), (0, "d8b09a"), (0.16, "c0604c"))])
    else:
        for s in (-1, 1): # Scrolls, a lyre and roses
            for r0, x0, y0 in ((0.24, 0.52, 0.45), (0.15, 0.75, 0.68)):
                c.line([(m + s * (x0 + r0 * (1 - t * 0.85) * math.cos(t * 9 + 2)), y0 + r0 * (1 - t * 0.85) * math.sin(t * 9 + 2)) for t in np.linspace(0, 1, 40)], "8a4a34", 0.026)
            c.line([(m + s * 0.02, 0.76), (m + s * 0.17, 0.6), (m + s * 0.1, 0.36), (m + s * 0.18, 0.2)], "a07a38", 0.035)
        for x in (-0.05, 0, 0.05):
            c.line([(m + x, 0.27), (m + x, 0.74)], "a07a38", 0.01)
        c.line([(m - 0.15, 0.27), (m + 0.15, 0.27)], "a07a38", 0.03)
        roses(c, [(m, 0.8, 0.07, "a03c38"), (m - 0.13, 0.82, 0.05, "d0a090"), (m + 0.13, 0.82, 0.05, "d0a090")])
    c.draw.rounded_rectangle([18, 18, c.w - 18, c.h - 18], 44, outline=hexed("a08048"), width=12)
    return c.done(4)


def mirror(kind):
    """Old silver with bitten edges and a crack, whose pieces catch the light differently."""
    w, h = 514, 680
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    worn = noise(w, h, 9, 12) * 0.5 + noise(w, h, 40, 54) * 0.5
    edge = np.minimum(np.minimum(xx, w - xx), np.minimum(yy, h - yy)) / 60
    gone = np.clip((worn - 0.5 - 0.3 * np.clip(edge, 0, 1.3)) * 9 + 0.6, 0, 1)
    color = np.stack([0.62 + 0.05 * worn, 0.64 + 0.05 * worn, 0.63 + 0.02 * worn], -1) * 255
    brown = np.array([74, 60, 44]) * (0.6 + 0.8 * noise(w, h, 60, 80)[..., None])
    layer = Image.new("L", (w * 2, h * 2), 0)
    d = ImageDraw.Draw(layer)
    at = np.array([(w * 0.62, h * 0.36), (w * 0.3, h * 0.72)][kind]) * 2
    for k in range(9 if kind == 0 else 7):
        a, p, path = k * 0.75 + rng.uniform(-0.2, 0.2), at.copy(), [tuple(at)]
        for _ in range(16):
            a += rng.uniform(-0.16, 0.16)
            p = p + np.array([math.cos(a), math.sin(a)]) * 56
            path.append(tuple(p))
        d.line(path, fill=255, width=3)
    for r in (34, 78):
        d.line([tuple(at + np.array([math.cos(a), math.sin(a)]) * r * rng.uniform(0.8, 1.25)) for a in np.linspace(0, 6.28, 12)], fill=200, width=2)
    crack = np.asarray(layer.resize((w, h), Image.LANCZOS), np.float32)[..., None] / 255
    out = color * (1 - gone[..., None]) + brown * gone[..., None]
    out = out * (1 - 0.8 * crack)
    alpha = 0.2 + 0.8 * np.clip(gone + crack[..., 0], 0, 1)
    bevel = np.minimum(np.minimum(xx, w - xx), np.minimum(yy, h - yy))
    out = np.where((np.abs(bevel - 26) < 2)[..., None], out * 0.75, out)
    return Image.merge("RGBA", (*Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).split(), Image.fromarray((alpha * 255).astype(np.uint8))))


def wear():
    n = 1024
    soft = lambda a, b: noise(n, n, a, b, True)
    chips = soft(7, 7) * 0.34 + soft(23, 23) * 0.3 + soft(71, 71) * 0.22 + soft(190, 190) * 0.14
    chips = (chips - chips.min()) / (chips.max() - chips.min())
    # Cracks run between cells.
    from scipy.spatial import cKDTree
    seeds = rng.random((900, 2)) * n
    all_ = np.concatenate([seeds + np.array([a, b]) * n for a in (-1, 0, 1) for b in (-1, 0, 1)])
    yy, xx = np.mgrid[0:n, 0:n]
    warp = np.stack([xx + (soft(40, 40) - 0.5) * 34, yy + (soft(40, 40) - 0.5) * 34], -1)
    d, _ = cKDTree(all_).query(warp.reshape(-1, 2), 2)
    gap = (d[:, 1] - d[:, 0]).reshape(n, n)
    cracks = np.clip(1 - gap / 2.6, 0, 1) * np.clip(soft(12, 12) * 2.4 - 0.6, 0, 1)
    dirt = soft(5, 5) * 0.4 + soft(17, 17) * 0.35 + soft(60, 60) * 0.25
    dirt = (dirt - dirt.min()) / (dirt.max() - dirt.min())
    return Image.fromarray((np.stack([chips, cracks, dirt], -1) * 255).astype(np.uint8))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (SIZE, SIZE), (90, 70, 50, 255))
    made = {"scene_0": lighthouse(), "scene_1": steamer(), "scene_2": pavilion(), "scene_3": bathers(), "scene_4": whale(), "title": title(),
            **{f"panel_{i}": tall(i) for i in range(3)}, **{f"organ_{i}": organ(i) for i in range(3)}, **{f"mirror_{i}": mirror(i) for i in range(2)}}
    for id, picture in made.items():
        x, y, w, h = PLACES[id]
        sheet.paste(picture.convert("RGBA").resize((w, h)), (x, y))
    sheet.save(OUT / "pictures.png")
    wear().save(OUT / "wear.png")
