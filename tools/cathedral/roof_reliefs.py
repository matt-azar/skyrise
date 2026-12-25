#!/usr/bin/env python3
"""Draws the five designs for the player's stone as heights, for the banker in the masons' lodge.

  python3 tools/cathedral/roof_reliefs.py      Writes data/cathedral/roof_designs.json

Each design has `height`, how far the finished stone stands out (0 to 255), and `lines`, the charcoal
drawing on the rough block. Both are SIZE x SIZE bytes, deflated, in base64, top row first.
roof_bosses.py wraps the same designs round the bosses in the attic. Needs numpy, scipy and Pillow.
"""
import base64
import json
import math
import zlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
SIZE, GROUND = 128, 0.42
FINE = SIZE * 4
# x to the right and y up, both from -1 to 1.
X, Y = np.meshgrid((np.arange(SIZE) + 0.5) / SIZE * 2 - 1, 1 - (np.arange(SIZE) + 0.5) / SIZE * 2)


def shape(points):
    """How far inside an outline each place is, in the same units. Outside is 0."""
    sheet = Image.new("L", (FINE, FINE))
    ImageDraw.Draw(sheet).polygon([((x + 1) / 2 * FINE, (1 - y) / 2 * FINE) for x, y in points], fill=255)
    return distance_transform_edt(np.asarray(sheet) > 127)[2::4, 2::4] / FINE * 2


def pillow(points, round_=0.14, high=0.42):
    """An outline swelled like a cushion."""
    q = np.clip(shape(points) / round_, 0, 1)
    return np.where(q > 0, high * np.sqrt(1 - (1 - q) ** 2) + 0.06, 0)


def rope(points, widths, high=0.35):
    """A round bar along a path, with one width for each point."""
    p, w = np.asarray(points, float), np.broadcast_to(np.asarray(widths, float), (len(points),))
    out = np.zeros_like(X)
    for a, b, r, s in zip(p, p[1:], w, w[1:]):
        d = b - a
        t = np.clip(((X - a[0]) * d[0] + (Y - a[1]) * d[1]) / (d @ d + 1e-12), 0, 1)
        off, wide = np.hypot(X - a[0] - d[0] * t, Y - a[1] - d[1] * t), r + (s - r) * t
        out = np.maximum(out, high * np.sqrt(np.clip(1 - (off / wide) ** 2, 0, None)) * np.minimum(wide / 0.08, 1))
    return out


def groove(points, width, deep):
    return -rope(points, width, deep)


def curve(*points, n=24):
    """A smooth path through points."""
    p = np.asarray(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = p[i - 1:i + 3]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-2]])


def on(base, *more):
    return np.max([base, *more], axis=0)


def leaf():
    half = [(0, 0.92), (0.1, 0.74), (0.3, 0.72), (0.27, 0.52), (0.42, 0.42), (0.68, 0.46), (0.6, 0.25), (0.46, 0.13), (0.62, -0.02), (0.8, -0.1), (0.62, -0.26), (0.36, -0.26), (0.4, -0.46), (0.36, -0.62), (0.16, -0.5), (0.05, -0.5)]
    right = curve(*half, n=8)
    h = pillow(np.vstack([right, right[::-1] * [-1, 1]]), 0.2, 0.4)
    veins = [[(0, -0.5), (0, 0.8)]] + [[(0, a), (s * x, y)] for s in (-1, 1) for a, x, y in ((-0.3, 0.6, -0.12), (0.02, 0.52, 0.36), (0.36, 0.22, 0.64), (-0.44, 0.3, -0.5))]
    for v in veins:
        h += np.where(h > 0, groove(v, 0.05, 0.16), 0)
    stem = rope(curve((0, -0.42), (0.03, -0.62), (0.16, -0.82), (0.42, -0.86)), np.linspace(0.055, 0.075, 73), 0.4)
    acorns = [on(pillow([(x + 0.12 * math.cos(a), y + 0.16 * math.sin(a)) for a in np.linspace(0, math.tau, 24)], 0.12, 0.34), pillow([(x - 0.15, y + 0.03), (x + 0.15, y + 0.03), (x + 0.1, y + 0.16), (x - 0.1, y + 0.16)], 0.06, 0.42)) for x, y in ((-0.62, -0.66), (0.72, 0.76))]
    return on(h, stem, *acorns)


def curl(x, y, size, high):
    """A breaking wave: a back that rises to the right and a crest that winds in."""
    a = np.linspace(0, 1, 60)
    turns = 2.9 * a * math.pi
    r = size * (1 - a * 0.86)
    crest = np.stack([x + r * np.cos(math.pi - turns), y + r * np.sin(math.pi - turns)], 1)
    back = curve((x - size * 2.1, y - size * 0.75), (x - size * 1.35, y - size * 0.45), tuple(crest[0]), n=10)
    path = np.vstack([back[:-1], crest])
    return rope(path, np.interp(np.arange(len(path)), [0, 20, 40, len(path) - 1], [0.04, size * 0.24, size * 0.25, size * 0.1]), high)


def wave():
    h = np.zeros_like(X)
    for row, (y, size, high, shift) in enumerate(((0.36, 0.3, 0.3, 0.12), (-0.12, 0.33, 0.4, -0.36), (-0.6, 0.34, 0.5, 0.06))):
        bank = 0.05 * np.sin((X - shift) * 4) + y - size * 0.55
        h = np.where(Y < bank, np.maximum(h * 0.6, 0.1 + row * 0.05 + 0.05 * np.sin((Y - bank) * 48 + X * 5)), h)
        for k in (-1, 0, 1):
            h = on(h, curl(shift + k * 1.0, y, size, high))
    drops = [rope([(x, y), (x + 0.001, y)], r, 0.3) for x, y, r in ((-0.46, 0.82, 0.06), (0.3, 0.8, 0.045), (0.62, 0.74, 0.07), (-0.2, 0.7, 0.04), (-0.78, 0.7, 0.045))]
    return on(h, *drops)


def bell():
    side = curve((0.1, 0.66), (0.3, 0.58), (0.37, 0.3), (0.43, -0.05), (0.56, -0.34), (0.7, -0.48), n=10)
    wide = np.interp(Y, side[::-1, 1], side[::-1, 0])
    inside = (Y < 0.66) & (Y > -0.52) & (np.abs(X) < wide)
    h = np.where(inside, 0.14 + 0.44 * np.sqrt(np.clip(1 - (X / wide) ** 2, 0, None)), 0)
    for y, w in ((0.5, 0.025), (0.44, 0.018), (-0.2, 0.025), (-0.27, 0.018), (-0.42, 0.04)):
        h += np.where(inside, 0.09 * np.sqrt(np.clip(1 - ((Y - y + 0.04 * np.sqrt(np.clip(1 - (X / wide) ** 2, 0, None))) / w) ** 2, 0, None)), 0)
    ring = rope([(0.13 * math.cos(a), 0.77 + 0.12 * math.sin(a)) for a in np.linspace(0, math.tau, 24)], 0.05, 0.42)
    clapper = rope([(0, -0.5), (0, -0.66)], [0.1, 0.13], 0.36)
    ribbons = [rope(curve((s * 0.1, 0.8), (s * 0.45, 0.86), (s * 0.66, 0.6), (s * 0.8, 0.28), (s * 0.7, 0.02), (s * 0.86, -0.18)), np.linspace(0.06, 0.03, 121), 0.24) for s in (-1, 1)]
    return on(h, ring, clapper, *ribbons)


def boat():
    top = curve((-0.8, -0.1), (-0.4, -0.26), (0.1, -0.3), (0.5, -0.22), (0.84, 0.02), n=10)
    keel = curve((0.7, -0.4), (0.3, -0.62), (-0.2, -0.64), (-0.66, -0.44), n=10)
    h = pillow(np.vstack([top, keel]), 0.2, 0.44)
    for k in (0.1, 0.2, 0.3): # The strakes.
        h += np.where(h > 0, groove(top * [1 - k * 0.3, 1] - [0, k], 0.024, 0.13), 0)
    h = on(h, rope(top, 0.05, 0.5), rope([(-0.02, -0.28), (-0.02, 0.88)], [0.045, 0.03], 0.42))
    sail = np.vstack([curve((0.04, 0.8), (0.42, 0.52), (0.66, 0.08), n=12), curve((0.62, 0.0), (0.3, -0.08), (0.06, -0.06), n=12)])
    jib = np.vstack([curve((-0.1, 0.74), (-0.42, 0.36), (-0.68, 0.04), n=12), curve((-0.6, -0.02), (-0.3, -0.08), (-0.1, -0.04), n=12)])
    for cloth in (sail, jib):
        q = pillow(cloth, 0.3, 0.32)
        h = on(h, q + np.where(q > 0, 0.03 * np.sin(X * 26 + Y * 6), 0))
    sea = np.where(Y < -0.62 + 0.05 * np.sin(X * 9), 0.2 + 0.09 * np.sin(Y * 34 + 1.6 * np.sin(X * 9)), 0)
    lamp = rope([(-0.78, 0.1), (-0.78, 0.101)], 0.085, 0.4)
    return on(h, sea, lamp, rope([(-0.78, -0.08), (-0.78, 0.06)], 0.03, 0.3))


def bird():
    h = np.zeros_like(X)
    for s, tip in ((-1, (-0.9, 0.5)), (1, (0.92, 0.62))):
        lead = curve((s * 0.08, 0.02), (s * 0.34, 0.42), (s * 0.6, 0.52), tip, n=12)
        trail = curve(tip, (s * 0.62, 0.22), (s * 0.4, -0.02), (s * 0.12, -0.24), n=12)
        wing = pillow(np.vstack([lead, trail]), 0.16, 0.26)
        for t in np.linspace(0.12, 0.94, 9): # Feathers.
            a, b = lead[int(t * (len(lead) - 1))], trail[int((1 - t) * (len(trail) - 1))]
            wing += np.where(wing > 0, groove([a * 0.4 + b * 0.6, b * 1.04], 0.022, 0.11), 0)
        h = on(h, wing, rope(lead, np.linspace(0.085, 0.03, len(lead)), 0.42))
    body = rope(curve((0.0, 0.32), (0.02, 0.12), (0.0, -0.16), (-0.02, -0.4)), np.interp(np.linspace(0, 1, 73), [0, 0.3, 0.6, 1], [0.1, 0.16, 0.17, 0.07]), 0.56)
    tail = pillow([(-0.05, -0.34), (0.03, -0.34), (0.2, -0.74), (0.08, -0.7), (-0.02, -0.78), (-0.12, -0.7), (-0.24, -0.74)], 0.08, 0.26)
    head = rope([(0.0, 0.34), (0.04, 0.4)], [0.12, 0.11], 0.58)
    beak = rope([(0.1, 0.43), (0.27, 0.42), (0.31, 0.37)], [0.05, 0.032, 0.02], 0.5)
    return on(h, body, tail, head, beak) + rope([(0.075, 0.44), (0.0751, 0.44)], 0.022, -0.2)


def finished(design):
    """The stone when it is done, from 0 to 1: the subject on a sunk ground inside a plain border."""
    h = gaussian_filter(np.clip(design(), 0, 0.58), 0.7)
    h = GROUND + h
    edge = np.maximum(np.abs(X), np.abs(Y))
    h = np.where(edge > 0.9, 1.0, h)
    return np.clip(h, 0, 1)


def drawn(h):
    """The mason's drawing: where the height jumps or creases."""
    gx, gy = np.gradient(gaussian_filter(h, 1.0))
    steep = np.hypot(gx, gy)
    steep[np.maximum(np.abs(X), np.abs(Y)) > 0.87] = 0
    ridge = steep >= np.maximum.reduce([np.roll(steep, s, a) for a in (0, 1) for s in (-1, 1)]) * 0.97
    return np.clip(gaussian_filter((ridge & (steep > 0.035)).astype(float), 0.6) * 2.2, 0, 1)


DESIGNS = {"leaf": (leaf, "Oak leaf"), "wave": (wave, "Waves"), "bell": (bell, "Bell"), "boat": (boat, "Boat"), "bird": (bird, "Sea bird")}


def pack(a):
    return base64.b64encode(zlib.compress((np.clip(a, 0, 1) * 255).round().astype("uint8").tobytes(), 9)).decode()


if __name__ == "__main__":
    out = {"size": SIZE, "designs": [{"id": id, "title": title, "height": pack(finished(make)), "lines": pack(drawn(finished(make)))} for id, (make, title) in DESIGNS.items()]}
    path = ROOT / "data/cathedral/roof_designs.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(out, indent=1) + "\n")
    print(f"{path.name}: {path.stat().st_size // 1024} KB")
    import sys
    if len(sys.argv) > 1: # A picture to check them by.
        rows = []
        for make, _ in DESIGNS.values():
            h = finished(make)
            gy, gx = np.gradient(h * 9)
            light = np.clip((0.5 * gx * -1 + 0.6 * gy + 0.7) / np.sqrt(1 + gx ** 2 + gy ** 2), 0, 1)
            rows.append(np.vstack([light, 1 - drawn(h)]))
        Image.fromarray((np.hstack(rows) * 255).astype("uint8")).resize((1280, 512)).save(sys.argv[1])
