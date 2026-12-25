#!/usr/bin/env python3
"""Paints the leaves of 85: sprays of apple, orange, pomegranate and fig, the leaves of Dante's tree, and blossom.

  tools/finale/p85_leaves.py      art/textures/finale_p85_leaves/color.png and tilt.png, 4 by 4 sprays

A spray hangs on a twig that starts in the middle of its lower edge. The second picture says how each leaf is
tilted (red and green), so that the leaves of one card catch the sun differently, and how much light comes through (blue).
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CELL, FINE = 512, 2
N = CELL * FINE
yy, xx = np.mgrid[0:N, 0:N] / N # 0 to 1, x to the right and y down.


def grain(shape, wide, dice):
    small = dice.random((int(shape[0] / wide) + 2, int(shape[1] / wide) + 2))
    return np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((shape[1], shape[0]), Image.BICUBIC), float) / 255


class Spray:
    def __init__(self, seed):
        self.dice = np.random.default_rng(seed)
        self.color = np.zeros((N, N, 3))
        self.alpha = np.zeros((N, N))
        self.tilt = np.zeros((N, N, 2))
        self.thin = np.zeros((N, N))
        self.blot = grain((N, N), 40, self.dice)

    def put(self, where, mask, color, tilt=None, thin=0.0):
        y, x = where
        m = np.clip(mask, 0, 1)
        self.color[y, x] = self.color[y, x] * (1 - m[..., None]) + color * m[..., None]
        self.alpha[y, x] = np.maximum(self.alpha[y, x], m)
        self.tilt[y, x] = self.tilt[y, x] * (1 - m[..., None]) + (np.zeros(2) if tilt is None else tilt) * m[..., None]
        self.thin[y, x] = self.thin[y, x] * (1 - m) + thin * m

    def around(self, x, y, reach):
        a, b = np.clip([int((y - reach) * N), int((y + reach) * N)], 0, N)
        c, d = np.clip([int((x - reach) * N), int((x + reach) * N)], 0, N)
        return slice(a, b), slice(c, d)

    def line(self, points, wide, color):
        for (x0, y0), (x1, y1) in zip(points[:-1], points[1:]):
            where = self.around((x0 + x1) / 2, (y0 + y1) / 2, np.hypot(x1 - x0, y1 - y0) / 2 + wide * 2)
            px, py = xx[where] - x0, yy[where] - y0
            dx, dy = x1 - x0, y1 - y0
            t = np.clip((px * dx + py * dy) / (dx * dx + dy * dy + 1e-9), 0, 1)
            d = np.hypot(px - t * dx, py - t * dy)
            side = (px * dy - py * dx) / (np.hypot(dx, dy) + 1e-9) / wide
            self.put(where, (wide - d) * N * 0.7 + 0.5, np.array(color) * (0.85 + 0.3 * np.clip(side, -1, 1))[..., None], np.stack([side * 0.5, side * 0], -1))

    def leaf(self, x, y, angle, long, outline, wide, dark, light, vein, saw=0.0, fold=0.35, gloss=0.0, veins=9, curve=None, lobes=None):
        """`angle` 0 points up, positive to the right."""
        dice = self.dice
        where = self.around(x + np.sin(angle) * long / 2, y - np.cos(angle) * long / 2, long * 0.75)
        px, py = xx[where] - x, yy[where] - y
        t = (px * np.sin(angle) - py * np.cos(angle)) / long
        u = (px * np.cos(angle) + py * np.sin(angle)) / long
        bend = dice.uniform(-0.22, 0.22) if curve is None else curve
        u = u - bend * (t * t - t * 0.4)
        tone = dice.random()
        base = np.array(dark) * (1 - tone) + np.array(light) * tone
        if lobes is None:
            edge = wide * outline(np.clip(t, 0, 1)) * (t > 0) * (t < 1)
            edge = edge * (1 + saw * (np.abs((t * 26) % 1 - 0.5) - 0.25))
            inside = (edge - np.abs(u)) * long * N * 0.8 + 0.5
            inside[(t < 0) | (t > 1)] = -1e4
            run = t * veins - np.abs(u) / max(wide, 0.01) * 1.5
            side = np.abs(run % 1 - 0.5)
            rib = np.exp(-(u / 0.014) ** 2) * (1 - 0.6 * t)
            fine = np.exp(-((0.5 - side) / 0.085) ** 2) * np.clip(1 - np.abs(u) / np.maximum(edge, 1e-3), 0, 1) ** 0.4
            rim = np.clip(1 - (edge - np.abs(u)) / 0.03, 0, 1)
        else:
            # Lobes as fingers from the foot of the leaf.
            inside, rib, fine = np.full(t.shape, -9.0), np.zeros(t.shape), np.zeros(t.shape)
            for way, far, fat in lobes:
                a = way + dice.uniform(-0.05, 0.05)
                q, w = (t - 0.22) * np.cos(a) + u * np.sin(a), u * np.cos(a) - (t - 0.22) * np.sin(a)
                q = q / far
                shape = fat * np.sin(np.pi * np.clip(q * 0.86 + 0.14, 0, 1) ** 0.9) ** 0.7 * (1 + 0.05 * np.sin(q * 30))
                inside = np.maximum(inside, np.where((q > -0.15) & (q < 1), shape - np.abs(w), -9))
                here = (q > 0) & (q < 1)
                rib = np.maximum(rib, np.exp(-(w / 0.010) ** 2) * here * (1 - 0.6 * q))
                run = np.abs((q * 7 - np.abs(w) * 9) % 1 - 0.5)
                fine = np.maximum(fine, np.exp(-((0.5 - run) / 0.07) ** 2) * here * np.exp(-(w / fat) ** 2 * 2) * 0.7)
            rim = np.clip(1 - inside / 0.02, 0, 1)
            inside = inside * long * N * 0.8 + 0.5
        shade = 0.88 + 0.28 * self.blot[where] + 0.10 * np.sign(u)
        color = base * shade[..., None]
        color = color * (1 - 0.16 * rim[..., None]) + np.array(vein) * (0.60 * rib + 0.30 * fine)[..., None] * 0.55 + gloss * np.clip(np.sin(u * 14 + 0.6), 0, 1)[..., None] ** 3 * 0.4
        # A brown spot or a yellowed edge now and then.
        if dice.random() < 0.22:
            sx, sy = dice.uniform(0.2, 0.9), dice.uniform(-0.15, 0.15)
            spot = np.clip(1.4 - np.hypot(t - sx, u - sy) / dice.uniform(0.02, 0.07), 0, 1)
            color = color * (1 - spot[..., None] * 0.6) + np.array([0.45, 0.30, 0.10]) * spot[..., None] * 0.6
        lean, roll = dice.uniform(-0.55, 0.55), dice.uniform(-0.45, 0.45)
        cross = np.clip(-u / max(wide, 0.05), -1, 1) * fold
        tx, ty = cross + roll, lean + (t - 0.5) * 0.5
        tilt = np.stack([tx * np.cos(angle) + ty * np.sin(angle), tx * np.sin(angle) - ty * np.cos(angle)], -1)
        # The shadow of this leaf on those behind it.
        soft = np.clip(inside / (N * 0.014) + 1.0, 0, 1) * 0.35
        self.color[where] *= (1 - soft * self.alpha[where])[..., None]
        self.put(where, inside, np.clip(color, 0, 1), tilt, np.clip(0.95 - 0.55 * rib - 0.3 * fine, 0.15, 1) * (0.8 + 0.4 * tone))

    def twig(self, sway=0.1, top=0.55, color=(0.30, 0.22, 0.13), wide=0.006):
        t = np.linspace(0, 1, 14)
        points = np.stack([0.5 + sway * np.sin(t * 2.6) * t, 1.0 - t * top], 1)
        self.line(points, wide, color)
        return points

    def done(self):
        def small(a):
            return a.reshape(CELL, FINE, CELL, FINE, -1).mean((1, 3))
        a = small(self.alpha)
        color = small(self.color * self.alpha[..., None]) / np.maximum(a, 1e-3)
        tilt, thin = small(self.tilt * self.alpha[..., None]) / np.maximum(a, 1e-3), small((self.thin * self.alpha)) / np.maximum(a, 1e-3)
        # Color goes on under the edge, so that small sizes don't turn dark there.
        mean = (color * a).sum((0, 1)) / a.sum()
        rgb = np.where(a > 0.02, color, mean)
        return np.concatenate([rgb, a], -1), np.concatenate([np.clip(tilt * 0.5 + 0.5, 0, 1), np.clip(thin, 0, 1)], -1)


ovate = lambda t: np.sin(np.pi * t ** 0.78) ** 0.85
ellipse = lambda t: np.sin(np.pi * t ** 0.95) ** 0.75
lance = lambda t: np.sin(np.pi * t ** 0.9) ** 0.95
FIG = [(0.0, 0.80, 0.135), (0.78, 0.62, 0.115), (-0.78, 0.62, 0.115), (1.75, 0.40, 0.10), (-1.75, 0.40, 0.10)]


def leafy(seed, count, long, spread, **how):
    spray = Spray(seed)
    dice = spray.dice
    points = spray.twig(dice.uniform(-0.12, 0.12), how.pop("top", 0.56), how.pop("bark", (0.30, 0.22, 0.13)))
    order = []
    for i in range(count):
        t = 0.16 + 0.84 * i / (count - 1)
        k = t * (len(points) - 1)
        a, b = points[int(k)], points[min(int(k) + 1, len(points) - 1)]
        x, y = a + (b - a) * (k % 1)
        side = 1 if i % 2 else -1
        angle = side * spread * (1 - 0.72 * t ** 3) + dice.uniform(-0.28, 0.28)
        if i == count - 1:
            angle = dice.uniform(-0.2, 0.2)
        size = long * dice.uniform(0.75, 1.12) * (1 - 0.25 * abs(t - 0.6))
        order.append((dice.random(), x, y, angle, size))
    for _, x, y, angle, size in sorted(order):
        foot = size * 0.13
        fx, fy = x + np.sin(angle) * foot, y - np.cos(angle) * foot
        spray.line([(x, y), (fx, fy)], 0.0028, how.get("stem", (0.42, 0.46, 0.16)))
        spray.leaf(fx, fy, angle, size, **{k: v for k, v in how.items() if k != "stem"})
    return spray


def blossom(seed, count, petal, tinge, leaves):
    spray = Spray(seed)
    dice = spray.dice
    points = spray.twig(0.05, 0.45)
    for i in range(leaves):
        t = 0.3 + 0.6 * i / max(leaves - 1, 1)
        x, y = points[int(t * 13)]
        spray.leaf(x, y, (1 if i % 2 else -1) * 1.1 + dice.uniform(-0.3, 0.3), 0.2, ovate, 0.28, (0.36, 0.52, 0.14), (0.55, 0.66, 0.22), (0.75, 0.82, 0.42), saw=0.3)
    for i in range(count):
        t = 0.35 + 0.65 * i / count
        x, y = points[int(t * 13)]
        x, y = x + dice.uniform(-0.24, 0.24), y + dice.uniform(-0.18, 0.10)
        r, turned, squash = dice.uniform(0.075, 0.105), dice.uniform(0, 6.3), dice.uniform(0.7, 1.0)
        spray.line([points[int(t * 9)], (x, y)], 0.0025, (0.42, 0.48, 0.18))
        where = spray.around(x, y, r * 1.2)
        px, py = xx[where] - x, (yy[where] - y) / squash
        far, a = np.hypot(px, py) / r, np.arctan2(py, px) + turned
        for k in range(5):
            b = (a - k * 2 * np.pi / 5 + np.pi) % (2 * np.pi) - np.pi
            w = 0.60 * np.sin(np.pi * np.clip(far, 0, 1) ** 0.75) ** 0.6 * (1 + 0.05 * np.sin(b * 20))
            inside = (w - np.abs(b) * np.maximum(far, 0.12)) * r * N * 0.8
            inside[far > 1] = -1e4
            pink = np.clip((far - 0.35) * 1.3, 0, 1)[..., None] * dice.uniform(0.5, 1.0)
            tone = np.array(petal) * (1 - pink) + np.array(tinge) * pink
            tone = tone * (0.90 + 0.10 * np.cos(b * 9))[..., None] * (1 - 0.25 * np.exp(-far * 6))[..., None]
            way = k * 2 * np.pi / 5 - turned
            spray.put(where, inside, tone, np.broadcast_to(np.array([np.cos(way), np.sin(way)]) * 0.45, inside.shape + (2,)), 0.9)
        for k in range(14):
            b, q = dice.uniform(0, 6.3), r * dice.uniform(0.1, 0.36)
            spray.put(*[(w := spray.around(x + np.cos(b) * q, y + np.sin(b) * q * squash, 0.01)), np.clip(1.6 - np.hypot(xx[w] - x - np.cos(b) * q, yy[w] - y - np.sin(b) * q * squash) * N / 2.4, 0, 1)], np.array([0.93, 0.74, 0.22]))
    return spray


apple = dict(outline=ovate, wide=0.30, dark=(0.17, 0.27, 0.06), light=(0.36, 0.45, 0.13), vein=(0.62, 0.68, 0.30), saw=0.35)
orange = dict(outline=ellipse, wide=0.235, dark=(0.08, 0.20, 0.05), light=(0.20, 0.34, 0.08), vein=(0.42, 0.55, 0.20), gloss=0.25, fold=0.5, bark=(0.24, 0.30, 0.12))
pome = dict(outline=lance, wide=0.135, dark=(0.24, 0.36, 0.07), light=(0.46, 0.55, 0.15), vein=(0.72, 0.74, 0.32), veins=7, stem=(0.55, 0.25, 0.15), bark=(0.40, 0.24, 0.16))
fig = dict(outline=ovate, wide=0.3, dark=(0.15, 0.26, 0.08), light=(0.32, 0.44, 0.15), vein=(0.72, 0.76, 0.42), lobes=FIG, bark=(0.36, 0.34, 0.28), top=0.50)
dante = dict(outline=ovate, wide=0.25, dark=(0.25, 0.33, 0.07), light=(0.55, 0.56, 0.16), vein=(0.86, 0.80, 0.38), saw=0.15, fold=0.45)

SPRAYS = [
    lambda: leafy(1, 13, 0.29, 1.15, **apple), lambda: leafy(2, 11, 0.32, 1.0, **apple), lambda: leafy(3, 15, 0.27, 1.25, **apple), lambda: blossom(4, 7, (0.97, 0.95, 0.90), (0.95, 0.66, 0.68), 3),
    lambda: leafy(5, 13, 0.31, 1.1, **orange), lambda: leafy(6, 11, 0.34, 1.0, **orange), lambda: leafy(7, 14, 0.29, 1.2, **orange), lambda: blossom(8, 9, (0.98, 0.95, 0.88), (0.98, 0.86, 0.74), 2),
    lambda: leafy(9, 21, 0.25, 0.95, **pome, top=0.70), lambda: leafy(10, 23, 0.24, 0.9, **pome, top=0.72), lambda: leafy(11, 19, 0.27, 1.05, **pome, top=0.68), lambda: leafy(12, 15, 0.27, 1.1, **dante),
    lambda: leafy(13, 5, 0.42, 0.95, **fig), lambda: leafy(14, 6, 0.39, 1.0, **fig), lambda: leafy(15, 17, 0.26, 1.2, **dante), lambda: leafy(16, 13, 0.30, 1.05, **dante),
]

if __name__ == "__main__":
    color, normal = np.zeros((CELL * 4, CELL * 4, 4)), np.zeros((CELL * 4, CELL * 4, 3))
    for i, make in enumerate(SPRAYS):
        r, c = divmod(i, 4)
        a, b = make().done()
        color[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL], normal[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL] = a, b
    boxes = []
    for i in range(16): # What part of its cell each spray fills, for tools/finale/p85_trees.py.
        r, c = divmod(i, 4)
        there = np.argwhere(color[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL, 3] > 0.1)
        (top, left), (_, right) = np.maximum(there.min(0) - 3, 0), np.minimum(there.max(0) + 4, CELL)
        half = max(CELL // 2 - left, right - CELL // 2)
        boxes.append([round(float(v), 4) for v in (0.5 - half / CELL, top / CELL, 0.5 + half / CELL, 1.0)])
    print("BOXES =", boxes)
    folder = ROOT / "art/textures/finale_p85_leaves"
    folder.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(color, 0, 1) * 255).astype(np.uint8)).save(folder / "color.png", optimize=True)
    Image.fromarray((np.clip(normal, 0, 1) * 255).astype(np.uint8)).save(folder / "tilt.png", optimize=True)
