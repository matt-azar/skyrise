#!/usr/bin/env python3
"""Draws the restaurant's own surfaces in the manner of 1900: carpet, mosaic, wallpaper,
stained glass and cement tile. Each repeats without a seam.

  tools/restaurant/textures.py          All of them
  tools/restaurant/textures.py glass    One

Needs numpy and Pillow.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "textures"
SIZE = 1024
FINE = 2 # Drawn this many times larger, then made smaller for smooth edges.
BIG = SIZE * FINE
dice = np.random.default_rng(1900)


def curve(*points, steps=40):
    """A smooth line through the points (Catmull-Rom), in 0 to 1."""
    points = [points[0], *points, points[-1]]
    out = []
    for a, b, c, d in zip(points, points[1:], points[2:], points[3:]):
        for i in range(steps):
            t = i / steps
            out.append(tuple(0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    return out + [points[-2]]


class Sheet:
    """A picture whose edges join: whatever crosses one comes in at the other."""

    def __init__(self, color):
        self.image = Image.new("RGB", (BIG, BIG), color)
        self.pen = ImageDraw.Draw(self.image)

    def _copies(self, points):
        xs, ys = [p[0] for p in points], [p[1] for p in points]
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if max(xs) + dx > -0.1 and min(xs) + dx < 1.1 and max(ys) + dy > -0.1 and min(ys) + dy < 1.1:
                    yield [((x + dx) * BIG, (y + dy) * BIG) for x, y in points]

    def fill(self, points, color, edge=None, width=0.0):
        for shape in self._copies(points):
            self.pen.polygon(shape, fill=color)
            if edge:
                self.pen.line(shape + shape[:2], fill=edge, width=round(width * BIG), joint="curve")

    def whip(self, points, color, start=0.01, end=0.001):
        """A line that thins toward its end, like the lash of a whip."""
        sides = ([], [])
        for i, (x, y) in enumerate(points):
            ax, ay = points[max(i - 1, 0)]
            bx, by = points[min(i + 1, len(points) - 1)]
            long = math.hypot(bx - ax, by - ay) or 1
            wide = (start + (end - start) * i / len(points)) / 2
            sides[0].append((x - (by - ay) / long * wide, y + (bx - ax) / long * wide))
            sides[1].append((x + (by - ay) / long * wide, y - (bx - ax) / long * wide))
        self.fill(sides[0] + sides[1][::-1], color)

    def disc(self, x, y, r, color, edge=None, width=0.0, tall=1.0, turn=0.0):
        c, n = math.cos(turn), math.sin(turn)
        self.fill([(x + r * math.cos(a) * c - r * tall * math.sin(a) * n, y + r * math.cos(a) * n + r * tall * math.sin(a) * c) for a in np.linspace(0, 2 * math.pi, 48, endpoint=False)], color, edge, width)

    def done(self):
        return self.image.resize((SIZE, SIZE), Image.LANCZOS)


def petal(x, y, turn, long, wide, tip=0.35):
    """A petal's outline from its foot at x, y. It is widest `tip` of the way from its end."""
    out = []
    for side in (1, -1):
        row = []
        for t in np.linspace(0, 1, 18):
            w = wide * math.sin(math.pi * t ** (0.6 + tip)) ** 0.9 if 0 < t < 1 else 0
            row.append((x + math.cos(turn) * t * long - math.sin(turn) * w * side, y + math.sin(turn) * t * long + math.cos(turn) * w * side))
        out += row if side > 0 else row[::-1]
    return out


def lily(sheet, x, y, size, colors, turn=-math.pi / 2, edge=None, width=0.0):
    """A water lily from the side: outer petals first, then the inner ones."""
    for ring, (count, spread, long) in enumerate(((6, 1.35, 1.0), (5, 0.95, 0.92), (3, 0.45, 0.85))):
        order = sorted(np.linspace(-spread, spread, count), key=lambda a: -abs(a))
        for a in order:
            sheet.fill(petal(x, y, turn + a, size * long, size * 0.17), colors[min(ring, len(colors) - 1)], edge, width)


def grain(image, amount):
    """A little unevenness, so that flat color doesn't look printed."""
    pixels = np.asarray(image).astype(np.int16)
    speck = dice.integers(-amount, amount + 1, pixels.shape[:2], dtype=np.int16)[..., None]
    return Image.fromarray(np.clip(pixels + speck, 0, 255).astype(np.uint8))


def bumps(height, strength):
    """A normal map from heights that repeat."""
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    long = np.sqrt(dx * dx + dy * dy + 1)
    return Image.fromarray(np.stack([(-dx / long + 1) * 127.5, (dy / long + 1) * 127.5, (1 / long + 1) * 127.5], -1).astype(np.uint8))


def save(name, color, normal=None, roughness=None):
    folder = OUT / f"rest_{name}"
    folder.mkdir(parents=True, exist_ok=True)
    color.save(folder / "color.jpg", quality=88)
    if normal:
        normal.save(folder / "normal.jpg", quality=88)
    if roughness is not None:
        Image.fromarray(np.clip(roughness * 255, 0, 255).astype(np.uint8)).save(folder / "roughness.jpg", quality=85)


def carpet():
    ground, dark, stem, leaf, pale = "#6b3a58", "#572c48", "#b39a58", "#3f7a72", "#c4a29c"
    sheet = Sheet(ground)
    for k in (0, 1): # Half a drop, so the rows don't line up.
        ox, oy = 0.25 + 0.5 * k, 0.5 * k
        for side in (-1, 1):
            f = lambda x, y: (ox + side * x, oy + y)
            sheet.whip(curve(f(0, 0.98), f(0.13, 0.86), f(0.2, 0.68), f(0.1, 0.54), f(0.02, 0.62), f(0.07, 0.69)), dark, 0.05, 0.01)
            sheet.whip(curve(f(0, 1.0), f(0.12, 0.86), f(0.19, 0.68), f(0.1, 0.55), f(0.03, 0.62), f(0.07, 0.68)), stem, 0.012, 0.002)
            sheet.whip(curve(f(0.16, 0.76), f(0.24, 0.66), f(0.235, 0.5), f(0.17, 0.42), f(0.14, 0.48)), stem, 0.008, 0.002)
            for x, y, turn, long in ((0.175, 0.74, 0.5, 0.1), (0.19, 0.64, -0.5, 0.09), (0.09, 0.89, 0.9, 0.09)):
                angle = turn if side > 0 else math.pi - turn
                sheet.fill(petal(*f(x, y), angle, long, long * 0.24), leaf)
        sheet.whip(curve((ox, oy + 1.0), (ox, oy + 0.6), (ox, oy + 0.34)), stem, 0.012, 0.007)
        lily(sheet, ox, oy + 0.36, 0.13, ["#97707f", pale, "#e6cfb2"])
        sheet.disc(ox, oy + 0.36, 0.014, stem)
    image = sheet.done()
    weave = np.indices((SIZE, SIZE)).sum(0) % 4 < 2
    pixels = np.asarray(image).astype(np.int16) - np.where(weave, 5, 0)[..., None].astype(np.int16)
    fluff = np.asarray(Image.fromarray(dice.integers(0, 255, (SIZE, SIZE), dtype=np.uint8)).filter(ImageFilter.GaussianBlur(1))).astype(np.float32) / 255
    save("carpet", grain(Image.fromarray(np.clip(pixels, 0, 255).astype(np.uint8)), 7), bumps(fluff + weave * 0.12, 2.2))


def _tesserae(design, cells, grout, jitter):
    """Lays a design in small stones. Returns color, normal and roughness."""
    small = np.asarray(design.resize((cells, cells), Image.BOX)).astype(np.float32)
    tone = dice.normal(1, jitter, (cells, cells, 1))
    stones = np.clip(small * tone, 0, 255)
    n = SIZE // cells
    height = np.zeros((SIZE, SIZE), np.float32)
    color = np.repeat(np.repeat(stones, n, 0), n, 1)
    inset = dice.integers(1, 3, (cells, cells, 4))
    y, x = np.indices((SIZE, SIZE))
    lx, ly, cx, cy = x % n, y % n, x // n, y // n
    inside = (lx >= inset[cy, cx, 0] - 1) & (lx < n - inset[cy, cx, 1] + 1) & (ly >= inset[cy, cx, 2] - 1) & (ly < n - inset[cy, cx, 3] + 1)
    color = np.where(inside[..., None], color, np.array(grout, np.float32))
    height[inside] = 1
    height = np.asarray(Image.fromarray((height * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))).astype(np.float32) / 255
    return Image.fromarray(color.astype(np.uint8)), bumps(height, 1.3), np.where(inside, 0.32, 0.85)


def mosaic():
    cream, sand, sea, deep, gold, plum = "#ded3b8", "#d2c4a3", "#2f7a7c", "#17494f", "#b8903f", "#6b3a55"
    sheet = Sheet(cream)
    for row in range(16): # Fans of paler and darker stone.
        for column in range(8):
            x, y = (column + 0.5 * (row % 2)) / 8, row / 16
            sheet.disc(x, y, 0.0625, sand if (row + column) % 2 else cream, "#c9b78f", 0.003)
    for x, y in ((0.25, 0.25), (0.75, 0.75)):
        for side in (-1, 1):
            f = lambda a, b: (x + side * a, y + b)
            sheet.whip(curve(f(0, 0.14), f(0.12, 0.16), f(0.2, 0.05), f(0.13, -0.07), f(0.07, 0.0), f(0.12, 0.04)), deep, 0.02, 0.009)
            sheet.disc(*f(0.075, 0.1), 0.05, sea, deep, 0.008, tall=0.45, turn=side * 0.3)
        lily(sheet, x, y + 0.1, 0.12, [plum, "#a77c86", "#e6cfae"], edge=deep, width=0.004)
        sheet.disc(x, y + 0.1, 0.018, gold)
    save("mosaic", *_tesserae(sheet.done(), 128, (150, 140, 118), 0.045))


def paper():
    """Peacock feathers in gold line on warm ivory."""
    ivory, line, eye, sea, gold = "#ddd0ae", "#b99a58", "#1f5f66", "#3f8a86", "#c39a45"
    sheet = Sheet(ivory)
    for k in range(4):
        x, y = (k % 2) * 0.5 + 0.25 * (k // 2), 0.5 * (k // 2) + 0.12
        for side in (-1, 1):
            for i in range(9):
                t = i / 8
                foot = (x, y + 0.42 - 0.3 * t)
                sheet.whip(curve(foot, (x + side * (0.06 + 0.03 * math.sin(t * 3)), foot[1] - 0.05), (x + side * (0.115 - 0.06 * t), foot[1] - 0.14)), "#cbb279", 0.004, 0.001)
        sheet.whip(curve((x, y + 0.5), (x + 0.012, y + 0.3), (x, y + 0.05)), line, 0.008, 0.004)
        sheet.disc(x, y, 0.082, "#cdb87f", line, 0.003, tall=1.2)
        sheet.disc(x, y + 0.008, 0.058, sea, gold, 0.004, tall=1.15)
        sheet.disc(x, y + 0.014, 0.036, eye, None, 0, tall=1.1)
        sheet.disc(x, y + 0.03, 0.014, gold)
    save("paper", grain(sheet.done(), 3))


def glass():
    """One square of the stained glass ceiling: lilies seen from under the water."""
    lead = "#2a2620"
    sheet = Sheet("#d9e2c4")
    for i in range(8): # Pale panes behind.
        for j in range(8):
            tint = ["#dfe6c8", "#cfe0cc", "#e8e2bd", "#c3dcd0"][(i * 3 + j * 5 + i * j) % 4]
            sheet.fill([(i / 8, j / 8), ((i + 1) / 8, j / 8), ((i + 1) / 8, (j + 1) / 8), (i / 8, (j + 1) / 8)], tint, lead, 0.004)
    for quarter in range(4):
        c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][quarter]
        f = lambda a, b: (0.5 + c * a - s * b, 0.5 + s * a + c * b)
        sheet.whip(curve(f(0.05, 0), f(0.2, 0.1), f(0.36, 0.06), f(0.45, -0.08), f(0.38, -0.2), f(0.28, -0.16)), lead, 0.034, 0.018)
        sheet.whip(curve(f(0.05, 0), f(0.2, 0.1), f(0.36, 0.06), f(0.45, -0.08), f(0.38, -0.2), f(0.28, -0.16)), "#4f9a72", 0.024, 0.01)
        for a, b, r in ((0.27, 0.2, 0.085), (0.42, 0.13, 0.06), (0.24, -0.09, 0.06)):
            x, y = f(a, b)
            sheet.disc(x, y, r, "#2f8a86", lead, 0.007, tall=0.72, turn=quarter * math.pi / 2 + 0.5)
            sheet.disc(x, y, r * 0.55, "#58b09a", lead, 0.004, tall=0.72, turn=quarter * math.pi / 2 + 0.5)
    for ring, (count, long, tint) in enumerate(((12, 0.2, "#b56a92"), (10, 0.15, "#dba0b2"), (8, 0.1, "#f3d9c4"))):
        for i in range(count):
            sheet.fill(petal(0.5, 0.5, 2 * math.pi * (i + 0.5 * ring) / count, long, long * 0.24), tint, lead, 0.005)
    sheet.disc(0.5, 0.5, 0.034, "#f0b53a", lead, 0.006)
    for x, y in ((0, 0),): # Where four squares meet.
        for i in range(8):
            sheet.fill(petal(x, y, 2 * math.pi * i / 8, 0.13, 0.034), "#e9b860" if i % 2 else "#d58a4a", lead, 0.005)
        sheet.disc(x, y, 0.03, "#2c7f8c", lead, 0.006)
    for edge in ([(0, 0), (1, 0)], [(0, 0), (0, 1)]): # The iron frame between squares.
        (ax, ay), (bx, by) = edge
        w = 0.011
        sheet.fill([(ax - w, ay - w), (bx + w if bx else ax - w, ay - w) if bx else (ax + w, ay - w), (bx + w, by + w), (ax - w, by + w)], lead)
    image = sheet.done()
    ripple = np.asarray(Image.fromarray(dice.integers(0, 255, (64, 64), dtype=np.uint8)).resize((SIZE, SIZE), Image.BICUBIC)).astype(np.float32) / 255
    pixels = np.asarray(image).astype(np.float32) * (0.86 + 0.24 * ripple[..., None])
    save("glass", Image.fromarray(np.clip(pixels, 0, 255).astype(np.uint8)))


def cement():
    """Kitchen floor: cement tiles 20 cm across, four to a flower."""
    cream, sea, ink = "#cfc6b0", "#35666a", "#2a2f31"
    sheet = Sheet(cream)
    n = 5
    for i in range(n):
        for j in range(n):
            x, y = (i + 0.5) / n, (j + 0.5) / n
            for k in range(4):
                sheet.fill(petal(x, y, math.pi / 4 + k * math.pi / 2, 0.128, 0.026), sea)
                sheet.fill(petal(x, y, k * math.pi / 2, 0.085, 0.013), ink)
            sheet.disc(x, y, 0.018, cream, ink, 0.004)
            sheet.disc(i / n, j / n, 0.03, ink)
            sheet.disc(i / n, j / n, 0.017, cream)
    image = sheet.done().filter(ImageFilter.GaussianBlur(0.8))
    worn = np.asarray(Image.fromarray(dice.integers(0, 255, (16, 16), dtype=np.uint8)).resize((SIZE, SIZE), Image.BICUBIC)).astype(np.float32) / 255
    line = np.zeros((SIZE, SIZE), bool)
    step = SIZE / (n * 2)
    for k in range(n * 2):
        at = round((k + 0.5) * step) % SIZE
        line[at - 1:at + 1, :] = True
        line[:, at - 1:at + 1] = True
    pixels = np.asarray(image).astype(np.float32) * (0.9 + 0.14 * worn[..., None])
    pixels[line] = (96, 92, 84)
    save("cement", grain(Image.fromarray(np.clip(pixels, 0, 255).astype(np.uint8)), 5), bumps(1.0 - line.astype(np.float32), 0.9), 0.45 + 0.3 * worn + 0.2 * line)


ALL = (carpet, mosaic, paper, glass, cement)
if __name__ == "__main__":
    for make in ALL:
        if len(sys.argv) < 2 or make.__name__ in sys.argv[1:]:
            make()
            print("drew", make.__name__)
