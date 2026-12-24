#!/usr/bin/env python3
"""Paints the picture on the ward's jigsaw: the ward itself at night, with one bed not empty.

  python3 tools/hospital/ward_jigsaw.py
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "art/textures/hospital_ward/jigsaw.jpg"
S = 3  # Drawn larger, then shrunk
W, H = 1008, 672
dice = np.random.default_rng(39)

EYE = (0.0, 2.05, -1.2)
FAR, LOOK = 620.0, 0.40  # Zoom, and where the horizon stands


def at(x, y, z):
    """A point of the ward, x across, y up and z away, in the picture."""
    d = z - EYE[2]
    return (W / 2 + (x - EYE[0]) / d * FAR) * S, (H * LOOK - (y - EYE[1]) / d * FAR) * S


image = Image.new("RGB", (W * S, H * S), "#e2c98e")
pen = ImageDraw.Draw(image)


def poly(points, color):
    pen.polygon([at(*p) for p in points], fill=color)


def shade(color, k):
    c = [int(color[i:i + 2], 16) for i in (1, 3, 5)]
    return "#%02x%02x%02x" % tuple(max(0, min(255, int(v * k))) for v in c)


X, Z, C = 4.3, 13.0, 3.9
# Ceiling, walls, floor
for i in range(24):
    a, c = Z * i / 24, Z * (i + 1) / 24
    k = 0.72 + 0.28 * math.sin(math.pi * ((i * 3 / 24) % 1))
    poly([(-X, C, a), (X, C, a), (X, C, c), (-X, C, c)], shade("#e8d6a8", k))
    poly([(-X, 0, a), (X, 0, a), (X, 0, c), (-X, 0, c)], shade("#6a231b", 0.75 + 0.35 * k * (i % 2 * 0.1 + 0.9)))
    for side in (-1, 1):
        poly([(side * X, 0, a), (side * X, 1.4, a), (side * X, 1.4, c), (side * X, 0, c)], shade("#efe4c8", 0.62 + 0.3 * k))
        poly([(side * X, 1.4, a), (side * X, 1.48, a), (side * X, 1.48, c), (side * X, 1.4, c)], "#1c3a94")
        poly([(side * X, 1.48, a), (side * X, C, a), (side * X, C, c), (side * X, 1.48, c)], shade("#e8cf94", 0.6 + 0.34 * k))
poly([(-X, 0, Z), (X, 0, Z), (X, C, Z), (-X, C, Z)], "#d8be84")
poly([(-X, 0, Z), (X, 0, Z), (X, 1.0, Z), (-X, 1.0, Z)], "#d9ceb2")
# Light lying on the floor under each lamp
soft = Image.new("L", image.size, 0)
glow = ImageDraw.Draw(soft)
for z in (2.6, 6.2, 9.8):
    (x0, y0), (x1, y1) = at(-1.5, 0, z + 1.0), at(1.5, 0, z - 1.0)
    glow.ellipse([x0, min(y0, y1), x1, max(y0, y1)], fill=110)
soft = soft.filter(ImageFilter.GaussianBlur(26 * S))
image.paste(Image.new("RGB", image.size, "#ffb060"), mask=soft)
pen = ImageDraw.Draw(image)
# The great window, the moon and the city
x0, y0 = at(-1.7, 3.5, Z)
x1, y1 = at(1.7, 0.95, Z)
pen.rectangle([x0 - 5 * S, y0 - 5 * S, x1 + 5 * S, y1 + 5 * S], fill="#f3ead2")
for i in range(40):
    y = y0 + (y1 - y0) * i / 40
    pen.rectangle([x0, y, x1, y + (y1 - y0) / 40 + 1], fill=shade("#24408c", 0.55 + i / 40 * 0.95))
for _ in range(26):
    x, y = dice.uniform(x0, x1), dice.uniform(y0, y0 + (y1 - y0) * 0.55)
    r = dice.uniform(0.6, 1.4) * S
    pen.ellipse([x - r, y - r, x + r, y + r], fill="#e9efff")
mx, my, r = x0 + (x1 - x0) * 0.68, y0 + (y1 - y0) * 0.24, 13 * S
pen.ellipse([mx - r, my - r, mx + r, my + r], fill="#fff3cf")
x = x0
while x < x1:
    w, h = dice.uniform(9, 20) * S, dice.uniform(0.2, 0.55) * (y1 - y0)
    pen.rectangle([x, y1 - h, min(x + w, x1), y1], fill="#101b42")
    for wx in np.arange(x + 3 * S, min(x + w, x1) - 3 * S, 4 * S):
        for wy in np.arange(y1 - h + 4 * S, y1 - 3 * S, 6 * S):
            if dice.random() < 0.35:
                pen.rectangle([wx, wy, wx + 1.6 * S, wy + 2.4 * S], fill="#ffcf78")
    x += w
for i in range(1, 4):
    x = x0 + (x1 - x0) * i / 4
    pen.rectangle([x - 1.6 * S, y0, x + 1.6 * S, y1], fill="#f3ead2")
for i in range(1, 3):
    y = y0 + (y1 - y0) * i / 3
    pen.rectangle([x0, y - 1.4 * S, x1, y + 1.4 * S], fill="#f3ead2")


def line(a, c, wide, color):
    d = (a[2] + c[2]) / 2 - EYE[2]
    pen.line([at(*a), at(*c)], fill=color, width=max(1, int(wide / d * FAR * S)))


def bed(side, z, girl=False):
    """Its head at the wall."""
    w, head, foot = 0.5, side * (X - 0.15), side * (X - 2.1)
    k = 0.86 + 0.1 * math.cos(z)
    near, far = z - w, z + w
    poly([(head, 0, far), (foot, 0, far), (foot, 0, near), (head, 0, near)], "#3c1410")
    for zz in (far, near):
        line((head, 0, zz), (head, 1.15, zz), 0.045, shade("#f6f1e2", k))
    for i in range(6):
        zz = near + (far - near) * i / 5
        line((head, 0.5, zz), (head, 1.1, zz), 0.022, shade("#f6f1e2", k))
    line((head, 1.12, near), (head, 1.12, far), 0.045, shade("#fffbee", k))
    poly([(head, 0.62, far), (foot, 0.62, far), (foot, 0.62, near), (head, 0.62, near)], shade("#f4eedd", k))
    poly([(head, 0.62, near), (foot, 0.62, near), (foot, 0.3, near), (head, 0.3, near)], shade("#cfc6ae", k))
    turn = side * (X - 0.85)
    poly([(turn, 0.66, far), (foot, 0.66, far), (foot, 0.66, near), (turn, 0.66, near)], shade("#e4d9bc", k))
    poly([(turn, 0.66, near), (foot, 0.66, near), (foot, 0.3, near), (turn, 0.3, near)], shade("#c2b592", k))
    for q in (0.2, 0.42, 0.52, 0.62, 0.84):
        t = 0.035 if q != 0.52 else 0.07
        a, c = near + (q - t / 2) * 2 * w, near + (q + t / 2) * 2 * w
        poly([(turn, 0.665, a), (foot, 0.665, a), (foot, 0.665, c), (turn, 0.665, c)], "#1c3a94")
    poly([(foot, 0.665, near), (foot, 0.665, far), (foot, 0.32, far), (foot, 0.32, near)], shade("#d3c7a4", k))
    a, c = head - side * 0.08, head - side * 0.5
    poly([(a, 0.8, far - 0.12), (c, 0.7, far - 0.12), (c, 0.7, near + 0.12), (a, 0.8, near + 0.12)], "#fffaf0")
    if girl:
        px, py = at(head - side * 0.75, 1.12, z)
        u = FAR / (z - EYE[2]) * S
        # Somebody small, sitting up: nightgown, dark bob, one hand in the air
        pen.polygon([(px - .15 * u, py + .5 * u), (px - .1 * u, py + .12 * u), (px + .1 * u, py + .12 * u), (px + .15 * u, py + .5 * u)], fill="#f3efff")
        pen.line([(px - side * .08 * u, py + .2 * u), (px - side * .24 * u, py + .06 * u), (px - side * .25 * u, py - .12 * u)], fill="#f3efff", width=int(.06 * u))
        pen.ellipse([px - side * .25 * u - .035 * u, py - .19 * u, px - side * .25 * u + .035 * u, py - .11 * u], fill="#f0c49c")
        pen.ellipse([px - .13 * u, py - .16 * u, px + .13 * u, py + .13 * u], fill="#2c1a14")
        pen.ellipse([px - .09 * u, py - .09 * u, px + .09 * u, py + .11 * u], fill="#f0c49c")
        pen.pieslice([px - .11 * u, py - .15 * u, px + .11 * u, py + .04 * u], 180, 360, fill="#2c1a14")
        for e in (-1, 1):
            pen.ellipse([px + e * .035 * u - .01 * u, py + .005 * u, px + e * .035 * u + .01 * u, py + .03 * u], fill="#2c1a14")
        pen.arc([px - .035 * u, py + .02 * u, px + .035 * u, py + .075 * u], 20, 160, fill="#a04a3a", width=max(1, int(.012 * u)))
    for zz in (near, far):
        line((foot, 0, zz), (foot, 0.86, zz), 0.045, shade("#fffbee", k))
    line((foot, 0.86, near), (foot, 0.86, far), 0.045, shade("#fffbee", k))
    for i in range(1, 5):
        zz = near + (far - near) * i / 5
        line((foot, 0.35, zz), (foot, 0.84, zz), 0.02, shade("#f6f1e2", k))


for i, z in enumerate((11.4, 9.0, 6.6, 4.2, 1.9)):
    bed(-1, z)
    bed(1, z, girl=i == 2)
# Lamps on long rods, brightest last
for z in (9.8, 6.2, 2.6):
    x, y = at(0, 3.05, z)
    r = 0.24 / (z - EYE[2]) * FAR * S
    line((0, C, z), (0, 3.2, z), 0.03, "#8f8f88")
    halo = Image.new("L", image.size, 0)
    ImageDraw.Draw(halo).ellipse([x - r * 3, y - r * 3, x + r * 3, y + r * 3], fill=120)
    image.paste(Image.new("RGB", image.size, "#ffd890"), mask=halo.filter(ImageFilter.GaussianBlur(r)))
    pen = ImageDraw.Draw(image)
    pen.ellipse([x - r, y - r, x + r, y + r], fill="#fff6dc")
image = image.resize((W, H), Image.LANCZOS)
# A little paper grain, and darker toward the edges, as printed pictures are
data = np.asarray(image).astype(float)
grain = np.asarray(Image.fromarray((dice.random((H // 2, W // 2)) * 255).astype("uint8")).resize((W, H), Image.BICUBIC)).astype(float) / 255 - 0.5
yy, xx = np.mgrid[0:H, 0:W]
edge = 1 - 0.32 * (((xx / W - .5) * 2) ** 2 + ((yy / H - .5) * 2) ** 2) / 2
data = data * edge[..., None] + grain[..., None] * 14
OUT.parent.mkdir(parents=True, exist_ok=True)
Image.fromarray(np.clip(data, 0, 255).astype("uint8")).save(OUT, quality=90)
print(OUT)
