#!/usr/bin/env python3
"""Draws the hall's rug, the moth over the lily: tools/assets/haunted_front_rug.py. Needs Pillow and numpy."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "art/textures/haunted_front"
W, H = 2048, 1536
PLUM, DARK, GOLD, CREAM, GREEN, ROSE = (62, 22, 36), (24, 12, 20), (150, 112, 58), (196, 178, 140), (44, 62, 48), (116, 44, 52)


def curve(points, steps=14):
    """A closed smooth outline through points (Catmull-Rom)."""
    out, n = [], len(points)
    for i in range(n):
        p = [np.array(points[(i + k) % n], float) for k in (-1, 0, 1, 2)]
        for s in range(steps):
            t = s / steps
            out.append(tuple(0.5 * (2 * p[1] + (p[2] - p[0]) * t + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * t * t + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * t ** 3)))
    return out


def place(points, x, y, size, turn=0.0, flip=1):
    c, s = math.cos(turn), math.sin(turn)
    return [(x + size * (flip * a * c - b * s), y + size * (flip * a * s + b * c)) for a, b in points]


UPPER = [(0.02, -0.12), (0.3, -0.42), (0.75, -0.62), (1.0, -0.6), (0.92, -0.3), (0.7, -0.05), (0.3, 0.06), (0.04, 0.04)]
LOWER = [(0.03, 0.02), (0.4, 0.06), (0.66, 0.2), (0.6, 0.5), (0.36, 0.66), (0.14, 0.42)]


def moth(d, x, y, size, turn=0.0):
    for f in (1, -1):
        for shape, col, inner in ((LOWER, GOLD, ROSE), (UPPER, CREAM, GOLD)):
            d.polygon(curve(place(shape, x, y, size, turn, f)), fill=col)
            mid = np.mean(shape, axis=0)
            d.polygon(curve(place([tuple(mid + 0.72 * (np.array(p) - mid)) for p in shape], x, y, size, turn, f)), fill=inner)
            d.polygon(curve(place([tuple(mid + 0.45 * (np.array(p) - mid)) for p in shape], x, y, size, turn, f)), fill=col)
        for shape in ((0.62, -0.34, 0.085), (0.4, 0.3, 0.07)):
            cx, cy = place([shape[:2]], x, y, size, turn, f)[0]
            for r, c in ((1, DARK), (0.62, CREAM), (0.3, DARK)):
                q = shape[2] * size * r
                d.ellipse((cx - q, cy - q, cx + q, cy + q), fill=c)
        d.line(place([(0.02, -0.2), (0.08, -0.42), (0.2, -0.56)], x, y, size, turn, f), fill=CREAM, width=max(3, int(size * 0.02)))
    d.polygon(curve(place([(0, -0.24), (0.07, -0.12), (0.06, 0.1), (0.045, 0.34), (0, 0.46), (-0.045, 0.34), (-0.06, 0.1), (-0.07, -0.12)], x, y, size, turn)), fill=DARK)
    for k in range(5):
        a, b = place([(-0.05 + k * 0.004, 0.06 + k * 0.07), (0.05 - k * 0.004, 0.06 + k * 0.07)], x, y, size, turn)
        d.line((a, b), fill=GOLD, width=max(3, int(size * 0.018)))


def lily(d, x, y, size, turn=0.0):
    d.line(place([(0, 0.1), (0.03, 0.5), (0, 1.0)], x, y, size, turn), fill=GREEN, width=max(5, int(size * 0.05)))
    for f in (1, -1):
        d.polygon(curve(place([(0.0, 0.95), (0.16, 0.55), (0.42, 0.34), (0.3, 0.66)], x, y, size, turn, f)), fill=GREEN)
    for angle, long in ((-1.25, 0.62), (1.25, 0.62), (-0.7, 0.78), (0.7, 0.78), (0, 0.86)):
        petal = [(0, 0.1), (0.12, -0.25), (0.08, -0.6), (0, -0.8), (-0.08, -0.6), (-0.12, -0.25)]
        turned = [(a * math.cos(angle) - b * math.sin(angle) * long, a * math.sin(angle) + b * math.cos(angle) * long) for a, b in petal]
        d.polygon(curve(place(turned, x, y, size, turn)), fill=CREAM)
        d.line(place([(0, 0), (-math.sin(angle) * -0.6 * long, -math.cos(angle) * 0.6 * long)], x, y, size, turn), fill=ROSE, width=max(3, int(size * 0.02)))
    d.ellipse([x - size * 0.1, y - size * 0.1, x + size * 0.1, y + size * 0.1], fill=GOLD)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    im = Image.new("RGB", (W, H), DARK)
    d = ImageDraw.Draw(im)
    for inset, color in ((26, GOLD), (38, PLUM), (190, GOLD), (202, DARK), (232, ROSE), (242, PLUM)):
        d.rectangle((inset, inset, W - inset, H - inset), fill=color)
    for side in range(2): # Moths and lilies alternate around the border.
        for i in range(13):
            x = 114 + i * (W - 228) / 12
            (moth if i % 2 else lily)(d, x, 114 if side == 0 else H - 114, 62, 0 if side == 0 else math.pi)
        for i in range(1, 9):
            y = 114 + i * (H - 228) / 9
            (lily if i % 2 else moth)(d, 114 if side == 0 else W - 114, y, 62, -math.pi / 2 if side == 0 else math.pi / 2)
    for x in range(330, W - 290, 116): # A quiet field of buds.
        for k, y in enumerate(range(330, H - 290, 116)):
            q = 9
            d.polygon([(x, y - 2 * q), (x + q, y), (x, y + 2 * q), (x - q, y)], fill=(84, 34, 48))
    d.ellipse((W / 2 - 520, H / 2 - 450, W / 2 + 520, H / 2 + 450), fill=GOLD)
    d.ellipse((W / 2 - 506, H / 2 - 436, W / 2 + 506, H / 2 + 436), fill=DARK)
    d.ellipse((W / 2 - 470, H / 2 - 400, W / 2 + 470, H / 2 + 400), outline=ROSE, width=8)
    lily(d, W / 2, H / 2 + 110, 270)
    for f in (1, -1):
        lily(d, W / 2 + f * 250, H / 2 + 170, 170, f * 0.55)
    moth(d, W / 2, H / 2 - 150, 330)
    for f in (1, -1):
        for g in (1, -1):
            lily(d, W / 2 + f * 690, H / 2 + g * 440, 130, math.atan2(f, g) + math.pi if g > 0 else math.atan2(f, g) + math.pi)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.6)), np.float32)
    dice = np.random.default_rng(5)
    yy, xx = np.mgrid[0:H, 0:W]
    a *= (0.9 + 0.1 * np.sin(yy * 1.57) * np.sin(xx * 1.57))[..., None] # The weave.
    worn = np.asarray(Image.fromarray((dice.random((24, 32)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), np.float32)[..., None] / 255
    a = a * (0.72 + 0.4 * worn) + 10 * worn + dice.normal(0, 5, (H, W, 1))
    Image.fromarray(a.clip(0, 255).astype(np.uint8)).resize((W // 2, H // 2), Image.LANCZOS).save(OUT / "rug.jpg", quality=88)


main()
