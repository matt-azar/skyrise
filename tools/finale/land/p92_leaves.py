#!/usr/bin/env python3
"""Paints the leaves of the book of 92 that stand in the gutter: art/textures/finale_p92/spheres.png and verses.png.

One has the heavens as Giovanni di Paolo drew them, ring in ring round the earth, each with its planet.
The other is a page of writing in two columns, for the leaves farther off. Alpha is how much of it is gold.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from rock import ROOT
from p92_draw import _bars, _leaf, save, SCRIPT, WORDS

OUT = ROOT / "art/textures/finale_p92"
SKIN = np.array([0.80, 0.81, 0.83])
GOLD = np.array([0.93, 0.62, 0.21])
FINE = 52 # Dots to a meter on the leaf one can walk up to.
FAR = 36 # And on the others.
own = np.random.default_rng(92)


class Leaf:
    """A painting in meters, `res` dots to each, from the gutter (left) to the outer edge."""

    def __init__(self, wide, tall, res):
        self.res = res
        self.w, self.h = int(wide * res), int(tall * res)
        x, y = np.meshgrid((np.arange(self.w) + 0.5) / res, (np.arange(self.h) + 0.5) / res)
        self.x, self.y = x.astype(np.float32), y.astype(np.float32)
        self.rgb = np.ones((self.h, self.w, 3), np.float32) * SKIN
        self.gold = np.zeros((self.h, self.w), np.float32)

    def cover(self, distance):
        return np.clip(0.5 - distance * self.res, 0, 1)

    def paint(self, amount, color, gold=0.0):
        amount = np.asarray(amount, np.float32)
        self.rgb += (np.asarray(color, np.float32) - self.rgb) * amount[..., None]
        self.gold += (gold - self.gold) * amount

    def lines(self, points, wide):
        field = np.zeros((self.h, self.w), np.float32)
        p = np.asarray(points, float) * self.res
        _bars(field, p, np.broadcast_to(np.maximum(np.asarray(wide, float) * self.res, 1.05), len(p)).astype(float).copy())
        return np.clip(field * np.max(np.asarray(wide)) * self.res + 0.3, 0, 1) * (field > 0)

    def leaves(self, places, slim=0.27, kind=0):
        field = np.zeros((self.h, self.w), np.float32)
        for x, y, angle, size in places:
            _leaf(field, x * self.res, y * self.res, angle, size * self.res, slim, kind)
        return np.clip(field * 5, 0, 1)

    def save(self, name, size):
        rgba = np.dstack([np.clip(self.rgb, 0, 1), np.clip(self.gold, 0, 1)])
        save(rgba, size, OUT / f"{name}.png")


def flames(page, r, a, at, count, tall, color, gold=0.0):
    """A ring of small tongues, as painters draw the angels who turn a heaven."""
    n = a / (2 * np.pi) * count
    off = (n - np.round(n)) / count * 2 * np.pi * at
    up = (r - at) / tall
    half = np.pi * at / count * 0.8 * np.sin(np.pi * np.clip(up, 0, 1) ** 0.6)
    page.paint(page.cover(np.abs(off) - half) * (up > 0) * (up < 1), color, gold)


def spheres():
    page = Leaf(58.0, 97.0, FINE)
    x, y = page.x, page.y
    cx, cy = 30.5, 47.0
    r, a = np.hypot(x - cx, y - cy), np.arctan2(y - cy, x - cx)
    cloud = ndimage.zoom(own.random((24, 15)), (page.h / 24, page.w / 15), order=3)[: page.h, : page.w]
    # The field: a tall frame of lapis, sown with stars, inside a border of ivy.
    frame = np.maximum(np.abs(x - 29.6) - 24.6, np.abs(y - 48.5) - 43.0)
    page.paint(page.cover(frame), np.array([0.025, 0.06, 0.25]))
    page.paint(page.cover(frame) * np.clip((cloud - 0.45) * 1.6, 0, 0.6), np.array([0.05, 0.13, 0.44]))
    # Rays out of the last heaven, straight and waved by turns.
    n = a / (2 * np.pi) * 96
    wave = 0.12 * np.sin(r * 2.2) * (np.round(n) % 2)
    ray = np.abs((n - np.round(n)) / 96 * 2 * np.pi * r - wave) - 0.17 * np.clip(1 - (r - 22.6) / np.where(np.round(n) % 2, 10.0, 16.0), 0, 1)
    page.paint(page.cover(ray) * (r > 22.6) * page.cover(frame + 0.7), GOLD, 1.0)
    for i in range(420):
        sx, sy = own.uniform(5.5, 53.5), own.uniform(6.5, 90.5)
        if np.hypot(sx - cx, sy - cy) < 24.5:
            continue
        s = own.uniform(0.16, 0.36)
        x0, x1, y0, y1 = int((sx - 1) * FINE), int((sx + 1) * FINE), int((sy - 1) * FINE), int((sy + 1) * FINE)
        lx, ly = x[y0:y1, x0:x1] - sx, y[y0:y1, x0:x1] - sy
        star = np.hypot(lx, ly) - s * (0.55 + 0.45 * np.cos(5 * np.arctan2(lx, ly)))
        k = np.clip(0.5 - star * FINE, 0, 1)
        page.rgb[y0:y1, x0:x1] += (GOLD - page.rgb[y0:y1, x0:x1]) * k[..., None]
        page.gold[y0:y1, x0:x1] = np.maximum(page.gold[y0:y1, x0:x1], k)
    # The heavens from outside in: how far out, color, and the planet's color, size and angle.
    rings = [
        (22.6, [0.90, 0.92, 0.96], None), (20.4, [0.08, 0.13, 0.40], None), (18.3, [0.80, 0.72, 0.50], ([1.0, 0.86, 0.55], 0.62, 2.5)),
        (16.4, [0.86, 0.89, 0.95], ([0.97, 0.98, 1.0], 0.95, -0.85)), (14.4, [0.60, 0.17, 0.12], ([0.95, 0.35, 0.2], 0.6, 0.9)), (12.6, [0.90, 0.66, 0.24], ([1.0, 0.8, 0.3], 1.0, 3.7)),
        (10.7, [0.78, 0.50, 0.46], ([1.0, 0.75, 0.68], 0.55, 5.4)), (9.0, [0.58, 0.68, 0.60], ([0.85, 0.95, 0.85], 0.45, 1.9)), (7.4, [0.75, 0.78, 0.82], ([0.96, 0.96, 0.92], 0.62, 4.6)),
        (5.8, [0.72, 0.25, 0.12], None), (4.9, [0.30, 0.45, 0.72], None), (4.0, [0.10, 0.24, 0.42], None), (3.0, [0.45, 0.42, 0.28], None)]
    for i, (out, color, _) in enumerate(rings):
        inner = rings[i + 1][0] if i + 1 < len(rings) else 0.0
        into = np.clip((r - inner) / (out - inner), 0, 1)
        tone = np.array(color)[None, None] * (0.78 + 0.34 * into[..., None]) * (0.92 + 0.16 * cloud[..., None])
        page.rgb = page.rgb + (tone - page.rgb) * page.cover(r - out)[..., None]
        page.gold *= 1 - page.cover(r - out)
        # Hatching round each, as fine as the picture can carry.
        page.paint(np.clip(np.abs(np.mod(r * 5.2, 1) - 0.5) * 6 - 2.2, 0, 1) * 0.16 * page.cover(r - out) * (r > inner), np.array(color) * 0.4)
    for i, (out, color, planet) in enumerate(rings[:10]):
        page.paint(page.cover(np.abs(r - out) - 0.11), GOLD, 1.0)
        page.paint(page.cover(np.abs(r - out + 0.26) - 0.03), GOLD, 1.0)
    flames(page, r, a, 20.75, 120, 1.5, [0.72, 0.36, 0.22])
    flames(page, r, a + 0.026, 20.75, 120, 0.9, GOLD, 1.0)
    # The fixed stars, in twelve houses.
    for i in range(12):
        b = i * np.pi / 6
        off = np.abs((x - cx) * np.sin(b) - (y - cy) * np.cos(b)) - 0.05
        page.paint(page.cover(off) * (r > 18.3) * (r < 20.4) * (((x - cx) * np.cos(b) + (y - cy) * np.sin(b)) > 0), GOLD, 1.0)
        at = [(19.35 + own.uniform(-0.6, 0.6), b + own.uniform(0.06, 0.46)) for _ in range(6)]
        places = np.array([[cx + np.cos(q) * k, cy + np.sin(q) * k] for k, q in sorted(at, key=lambda v: v[1])])
        page.paint(page.lines(places, 0.03) * 0.8, [0.75, 0.8, 0.95])
        for px, py in places:
            d = np.hypot(x - px, y - py) - 0.17 - 0.1 * np.cos(5 * np.arctan2(x - px, y - py))
            page.paint(page.cover(d), [0.98, 0.92, 0.75], 0.6)
    for i, (out, color, planet) in enumerate(rings):
        if planet is None:
            continue
        tone, size, turn = planet
        mid = (out + rings[i + 1][0]) / 2
        px, py = cx + np.cos(turn) * mid, cy + np.sin(turn) * mid
        d, b = np.hypot(x - px, y - py), np.arctan2(y - py, x - px)
        page.paint(page.cover(d - size * (1.25 + 0.42 * np.abs(np.cos(b * 6)))), GOLD, 1.0)
        page.paint(page.cover(d - size), tone)
        page.paint(page.cover(np.hypot(x - px + size * 0.3, y - py + size * 0.3) - size * 0.62) * 0.5, np.minimum(np.array(tone) * 1.2, 1.0))
    # The earth: a sea with lands on it, and trees.
    land = ndimage.zoom(own.random((60, 36)), (page.h / 60, page.w / 36), order=3)[: page.h, : page.w]
    page.paint(np.clip((land - 0.52) * 14, 0, 1) * page.cover(r - 2.9), [0.30, 0.42, 0.22])
    page.paint(np.clip((0.44 - land) * 14, 0, 1) * page.cover(r - 2.9), [0.12, 0.26, 0.42])
    flames(page, r, a, 4.95, 40, 0.95, [0.95, 0.55, 0.2])
    # Its frame: bars of gold, and a vine that runs round it in the margin.
    page.paint(page.cover(np.abs(frame) - 0.42), GOLD, 1.0)
    page.paint(page.cover(np.abs(frame) - 0.09), [0.05, 0.09, 0.32])
    page.paint(page.cover(np.abs(frame + 0.9) - 0.07), GOLD, 1.0)
    vine, buds = [], []
    path = [(x_, 3.2) for x_ in np.arange(4, 56, 0.1)] + [(56.4, y_) for y_ in np.arange(4, 94, 0.1)] + [(x_, 94.0) for x_ in np.arange(56, 4, -0.1)] + [(2.9, y_) for y_ in np.arange(94, 3, -0.1)]
    path = np.array(path)
    along = np.arange(len(path)) * 0.1
    way = np.gradient(ndimage.uniform_filter1d(path, 25, axis=0), axis=0)
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-6)
    side = np.column_stack([-way[:, 1], way[:, 0]])
    vine = ndimage.uniform_filter1d(path, 25, axis=0) + side * (0.62 * np.sin(along * 1.7))[:, None]
    page.paint(page.lines(vine, 0.055), [0.10, 0.15, 0.40])
    for i in range(6, len(vine), 13):
        s = 1 if (i // 13) % 2 else -1
        b = np.arctan2(way[i, 1], way[i, 0]) + s * 0.9
        buds.append((vine[i, 0], vine[i, 1], b, 1.0))
    leaves = page.leaves(buds)
    page.paint(leaves, GOLD, 1.0)
    # Hearts of the four corners: silver roundels with a flower.
    for fx, fy in ((9.6, 10.0), (49.6, 10.0), (9.6, 87.0), (49.6, 87.0)):
        d, b = np.hypot(x - fx, y - fy), np.arctan2(y - fy, x - fx)
        page.paint(page.cover(d - 4.0), [0.86, 0.89, 0.94])
        page.paint(page.cover(np.abs(d - 4.0) - 0.16), GOLD, 1.0)
        page.paint(page.cover(d - 1.0 - 2.4 * np.abs(np.cos(b * 4)) ** 0.7), [0.07, 0.13, 0.42])
        page.paint(page.cover(d - 0.6 - 1.5 * np.abs(np.cos(b * 4 + 0.785 * 2)) ** 0.7), GOLD, 1.0)
        page.paint(page.cover(d - 0.55), [0.62, 0.12, 0.10])
    page.save("spheres", (3072, 5120))


def verses():
    page = Leaf(58.0, 97.0, FAR)
    x, y = page.x, page.y
    font = ImageFont.truetype(str(SCRIPT), int(3.0 * FAR))
    picture = Image.new("L", (page.w, page.h))
    drawing = ImageDraw.Draw(picture)
    words = WORDS.replace(",", "").split(" ")
    k = 3
    blue = []
    for column in (7.0, 31.5):
        for row in range(27):
            base, at = 10.5 + row * 3.0, column
            if column < 10 and row < 5:
                at += 11.0
            while True:
                word = words[k % len(words)]
                wide = font.getlength(word + " ") / FAR
                if at + wide > column + 21.5:
                    break
                if word[0].isupper():
                    blue.append((at, base))
                drawing.text((at * FAR, base * FAR), word, font=font, fill=255, anchor="ls")
                at += wide
                k += 1
            if column + 21.0 - at > 1.6:
                bar = np.maximum(np.abs(x - (at + column + 21.0) / 2) - (column + 21.0 - at) / 2, np.abs(y - base + 0.75) - 0.5)
                page.paint(page.cover(bar), [0.10, 0.17, 0.46])
                page.paint(page.cover(np.abs(bar) - 0.07), GOLD, 1.0)
    page.paint(np.asarray(picture, np.float32) / 255 * 0.92, [0.07, 0.09, 0.22])
    for line in np.arange(8.6, 92, 3.0):
        page.paint(page.cover(np.abs(y - line - 2.0) - 0.02) * 0.35, [0.4, 0.45, 0.6])
    for bx, by in blue:
        page.paint(page.cover(np.maximum(np.abs(x - bx - 0.85) - 1.0, np.abs(y - by + 0.95) - 1.15)) * 0.5, GOLD, 0.6)
    # A great initial with a wheel of leaves.
    square = np.maximum(np.abs(x - 12.2) - 5.0, np.abs(y - 13.5) - 6.0)
    page.paint(page.cover(square), [0.05, 0.10, 0.35])
    page.paint(page.cover(np.abs(square) - 0.25), GOLD, 1.0)
    d, b = np.hypot((x - 12.2) / 1.0, (y - 13.5) / 1.15), np.arctan2(y - 13.5, x - 12.2)
    page.paint(page.cover(np.abs(d - 3.6) - 0.55 - 0.25 * np.cos(b)), GOLD, 1.0)
    page.paint(page.cover(d - 0.5 - 2.1 * np.abs(np.cos(b * 3))), [0.85, 0.88, 0.93])
    for column in (5.3, 29.8, 54.0):
        wave = np.abs(x - column - 0.4 * np.sin(y * 1.3)) - 0.06
        page.paint(page.cover(wave) * (y > 6) * (y < 92), [0.12, 0.18, 0.42])
        page.paint(page.leaves([(column + 0.4 * np.sin(v * 1.3), v, (0.4 if i % 2 else np.pi - 0.4), 1.0) for i, v in enumerate(np.arange(7, 91, 1.25))]), GOLD, 1.0)
    page.save("verses", (2048, 3424))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    asked = sys.argv[1:] or ["spheres", "verses"]
    if "spheres" in asked:
        spheres()
    if "verses" in asked:
        verses()
