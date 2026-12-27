#!/usr/bin/env python3
"""Draws the designs for the player's stone as heights, for the banker in the masons' lodge.

  python3 tools/cathedral/roof_reliefs.py      Writes data/cathedral/roof_designs.json

Each design has `height`, how far the finished stone stands out (0 to 255), and `lines`, the charcoal
drawing on the rough block. Both are SIZE x SIZE bytes, deflated, in base64, top row first.
roof_models.py wraps the same designs round the bosses in the attic. Needs numpy, scipy and Pillow.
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


def disc(x, y, r, high=0.4, dome=0.5):
    """A round boss, flatter as `dome` falls."""
    d = np.clip(1 - np.hypot(X - x, Y - y) / r, 0, 1)
    return np.where(d > 0, high * np.sqrt(1 - (1 - np.clip(d / dome, 0, 1)) ** 2), 0)


def ring(x, y, r, width, high=0.3, n=64):
    return rope([(x + r * math.cos(a), y + r * math.sin(a)) for a in np.linspace(0, math.tau, n)], width, high)


def plate(points, high=0.24, bevel=0.035):
    """A flat piece with a beveled edge."""
    return np.where(shape(points) > 0, high * np.clip(shape(points) / bevel, 0.25, 1), 0)


def turned(points, angle, at=(0, 0), k=1.0):
    p = np.asarray(points, float) * k
    c, s = math.cos(angle), math.sin(angle)
    return np.stack([p[:, 0] * c - p[:, 1] * s + at[0], p[:, 0] * s + p[:, 1] * c + at[1]], 1)


def cut_in(h, *grooves):
    for path, width, deep in grooves:
        h = h + np.where(h > 0.05, groove(path, width, deep), 0)
    return h


def halo(x, y, r):
    """A cross nimbus, as only Christ has: a dished plate with three arms of a cross showing."""
    h = np.where(np.hypot(X - x, Y - y) < r, 0.15, 0)
    h = on(h, ring(x, y, r, 0.028, 0.24))
    for a in (math.pi / 2, 0.0, math.pi):
        h = on(h, plate(turned([(0, -0.022), (r, -0.05), (r, 0.05), (0, 0.022)], a, (x, y)), 0.22, 0.02))
    return h


def cross():
    """A cross whose arms end in three leaves, over a ring."""
    h = ring(0, 0, 0.47, 0.055, 0.26)
    for a in range(4):
        way = a * math.pi / 2
        end = 0.62
        arm = plate(turned([(0, -0.1), (0.24, -0.075), (end, -0.1), (end, 0.1), (0.24, 0.075), (0, 0.1)], way), 0.4, 0.06)
        lobes = [disc(*turned([(end + x, y)], way)[0], r, 0.42, 0.75) for x, y, r in ((0.13, 0, 0.115), (0.02, 0.125, 0.1), (0.02, -0.125, 0.1))]
        h = on(h, arm, *lobes)
        leaf = turned(np.vstack([curve((0.2, 0), (0.33, 0.12), (0.52, 0), n=10), curve((0.52, 0), (0.33, -0.12), (0.2, 0), n=10)]), way + math.pi / 4)
        h = on(h, cut_in(pillow(leaf, 0.09, 0.26), (turned([(0.22, 0), (0.5, 0)], way + math.pi / 4), 0.026, 0.12)))
        h = cut_in(h, (turned([(0.16, 0), (end - 0.03, 0)], way), 0.024, 0.1))
    return on(h, disc(0, 0, 0.15, 0.5, 0.8)) + ring(0, 0, 0.085, 0.02, -0.12)


def letter(points, width=0.075, high=0.34):
    """A letter cut with flat strokes, wider at the ends."""
    out = np.zeros_like(X)
    for path in points:
        p = np.asarray(path, float)
        out = on(out, np.clip(rope(p, width, 1) * 1.6, 0, 1) * high)
    return out


def chirho():
    """Chi and Rho, the first letters of Christ in Greek, between Alpha and Omega."""
    bowl = [(0.02 + 0.25 * math.sin(a), 0.42 + 0.21 * math.cos(a)) for a in np.linspace(0, math.pi, 20)]
    h = on(letter([[(0, -0.74), (0, 0.66)], [(0, 0.63), *bowl, (0, 0.21)]], 0.082, 0.42), letter([[(-0.46, -0.46), (0.46, 0.46)], [(-0.46, 0.46), (0.46, -0.46)]], 0.075, 0.33))
    for x, y in ((0, 0.7), (0, -0.76), (-0.5, -0.5), (0.5, 0.5), (-0.5, 0.5), (0.5, -0.5)): # Feet
        across = (0.13, 0) if x == 0 else (0.085, -0.085 * np.sign(x * y))
        h = on(h, letter([[(x - across[0], y - across[1]), (x + across[0], y + across[1])]], 0.042, 0.4))
    alpha = letter([[(-0.78, -0.17), (-0.65, 0.17)], [(-0.65, 0.17), (-0.52, -0.17)], [(-0.735, -0.05), (-0.65, -0.12), (-0.565, -0.05)]], 0.036, 0.3)
    omega = letter([[(0.52, -0.16), (0.61, -0.16), *[(0.66 + 0.13 * math.cos(a), 0.03 + 0.14 * math.sin(a)) for a in np.linspace(4.05, -0.92, 24)], (0.71, -0.16), (0.8, -0.16)]], 0.036, 0.3)
    return on(h, alpha, omega, np.where(np.hypot(X, Y) < 0.86, 0.07, 0), ring(0, 0, 0.84, 0.045, 0.3))


def wool(h, spots, r=0.055):
    """Curls over whatever is woolly."""
    for i, (x, y) in enumerate(spots):
        a = np.linspace(0, 1.55 * math.tau, 26)
        k = r * (1 - 0.13 * a / math.tau * 4)
        turn = i * 2.4
        h = h + np.where(h > 0.12, rope(np.stack([x + k * np.cos(a + turn), y + k * np.sin(a + turn)], 1), 0.014, 0.07), 0)
    return h


def lamb():
    """The Lamb of God, looking back at its flag."""
    body = np.vstack([curve((-0.5, 0.12), (-0.2, 0.2), (0.12, 0.17), (0.36, 0.2), (0.5, 0.05), (0.46, -0.2), (0.26, -0.3), (-0.1, -0.27), (-0.38, -0.3), (-0.6, -0.16), (-0.62, 0.02), (-0.5, 0.12), n=10)])
    h = pillow(body, 0.3, 0.42)
    neck = rope(curve((0.32, 0.0), (0.44, 0.2), (0.42, 0.4), (0.3, 0.46)), np.linspace(0.21, 0.13, 73), 0.46)
    h = wool(on(h, neck), [(x + (0.055 if k % 2 else 0), y) for k, y in enumerate(np.arange(-0.24, 0.5, 0.1)) for x in np.arange(-0.6, 0.62, 0.115)])
    legs = [rope(curve((x, -0.2), (x + b, -0.42), (x + c, -0.62), n=10), [*np.linspace(0.1, 0.052, 14), *np.full(7, 0.05)], 0.4) for x, b, c in ((-0.46, -0.05, -0.02), (-0.28, 0.03, 0.02), (0.22, -0.02, 0.0))]
    legs.append(rope(curve((0.4, -0.12), (0.6, -0.2), (0.66, -0.34), (0.56, -0.44), n=8), np.linspace(0.095, 0.045, 25), 0.42)) # The leg that holds the staff
    legs += [disc(x, -0.645, 0.062, 0.36) for x in (-0.485, -0.255, 0.225)] + [rope(curve((-0.58, 0.06), (-0.72, -0.06), (-0.7, -0.26), n=8), np.linspace(0.06, 0.075, 17), 0.34)]
    head = on(rope([(0.34, 0.47), (0.12, 0.38)], [0.115, 0.068], 0.54), rope(curve((0.36, 0.5), (0.5, 0.47), (0.55, 0.36), n=8), np.linspace(0.04, 0.055, 17), 0.46))
    head = head + rope([(0.25, 0.47), (0.251, 0.47)], 0.024, -0.12) + groove([(0.1, 0.35), (0.17, 0.37)], 0.014, 0.12)
    staff = on(rope([(0.62, -0.66), (0.2, 0.86)][::-1], 0.026, 0.36))
    top = np.array([0.215, 0.8])
    staff = on(staff, rope([top + [-0.1, -0.028], top + [0.1, 0.028]], 0.026, 0.36))
    fly = np.vstack([curve((0.28, 0.72), (0.02, 0.76), (-0.28, 0.62), (-0.74, 0.74), n=12), curve((-0.58, 0.56), (-0.74, 0.4), n=6), curve((-0.74, 0.4), (-0.3, 0.32), (0.02, 0.46), (0.34, 0.44), n=12)])
    flag = pillow(fly, 0.05, 0.12) + np.where(shape(fly) > 0, 0.05 * np.sin(X * 11 + 1.5), 0)
    flag = on(flag, np.where(shape(fly) > 0.02, on(rope([(-0.62, 0.55), (0.3, 0.58)], 0.03, 0.27), rope([(-0.12, 0.34), (-0.14, 0.7)], 0.03, 0.27)), 0))
    ground = np.where(Y < -0.68 + 0.02 * np.sin(X * 14), 0.24 + 0.05 * np.sin(X * 19 + Y * 8), 0)
    return on(flag, halo(0.3, 0.44, 0.25) * 1.0, staff, h, *legs, head, ground)


def feathers(root, tips, width, high):
    """Long feathers side by side, the first in front."""
    h = np.zeros_like(X)
    for i, tip in enumerate(tips):
        a, b = np.asarray(root[i], float), np.asarray(tip, float)
        d = (b - a) / np.linalg.norm(b - a)
        s = np.array([-d[1], d[0]])
        body = np.vstack([a - s * width * 0.5, a + (b - a) * 0.55 - s * width, b - d * width * 0.7 - s * width * 0.8, b, b - d * width * 0.7 + s * width * 0.8, a + (b - a) * 0.55 + s * width, a + s * width * 0.5])
        one = cut_in(pillow(body, width, high - 0.012 * i), ([a, b - d * width * 0.4], 0.012, 0.07))
        h = np.where(one > h, one, h)
    return h


def wing(side, root, reach, start, end, count=9, high=0.24, k=1.0):
    """Two rows of feathers spread like a fan from `start` to `end`, in degrees, and the arm over them."""
    r = np.array(root, float)
    way = lambda a: np.array([side * math.cos(math.radians(a)), math.sin(math.radians(a))])
    angles = np.linspace(start, end, count)
    long = np.interp(angles, [min(start, end), max(start, end)], [reach * 0.62, reach]) if start < end else np.interp(angles, [end, start], [reach * 0.62, reach])
    h = feathers([r + way(a) * 0.12 for a in angles], [r + way(a) * l for a, l in zip(angles, long)], 0.062 * k, high)
    h = on(h, feathers([r + way(a) * 0.06 for a in angles[1:-1]], [r + way(a) * l * 0.62 for a, l in zip(angles[1:-1], long[1:-1])], 0.058 * k, high + 0.07))
    return on(h, feathers([r for a in angles[1:-1:2]], [r + way(a) * l * 0.36 for a, l in zip(angles[1:-1:2], long[1:-1:2])], 0.06 * k, high + 0.13))


def dove():
    """The Holy Spirit as a dove coming down, with rays behind it."""
    h = np.zeros_like(X)
    for i in range(24):
        a = math.tau * (i + 0.5) / 24
        h = on(h, plate(turned([(0.2, -0.02), (0.86 if i % 2 else 0.74, -0.042), (0.86 if i % 2 else 0.74, 0.042), (0.2, 0.02)], a), 0.13, 0.03))
    h = on(h, *[wing(s, (s * 0.09, 0.06), 0.84, -12, 44, 9, 0.24) for s in (-1, 1)])
    h = on(h, feathers([(0.03 * k, 0.28) for k in (0, -1, 1, -2, 2)], [(0.12 * k, 0.74 - 0.025 * abs(k)) for k in (0, -1, 1, -2, 2)], 0.062, 0.32))
    body = rope(curve((0, 0.36), (0, 0.16), (0, -0.1), (0, -0.28)), np.interp(np.linspace(0, 1, 73), [0, 0.35, 0.7, 1], [0.07, 0.155, 0.15, 0.09]), 0.56)
    for row in range(5): # The breast
        for k in range(-2, 3):
            x, y = 0.055 * k + (0.027 if row % 2 else 0), 0.18 - 0.075 * row
            body = body + np.where(body > 0.2, rope([(x + 0.03 * math.sin(a), y - 0.03 * math.cos(a)) for a in np.linspace(-1.3, 1.3, 8)], 0.012, 0.05), 0)
    head = on(disc(0, -0.36, 0.115, 0.58, 0.9), rope([(0, -0.44), (0, -0.55)], [0.045, 0.012], 0.44))
    return on(h, halo(0, -0.36, 0.23), body, head + sum(rope([(s * 0.062, -0.385), (s * 0.063, -0.385)], 0.02, -0.12) for s in (-1, 1)))


def pelican():
    """The pelican that feeds its young from its own breast, an old sign of Christ."""
    h = on(*[wing(s, (s * 0.12, 0.12), 0.72, -38, 62, 9, 0.22) for s in (-1, 1)])
    body = pillow(np.vstack([curve((-0.15, 0.24), (0.15, 0.24), (0.25, -0.02), (0.16, -0.32), (-0.16, -0.32), (-0.25, -0.02), (-0.15, 0.24), n=10)]), 0.24, 0.42)
    for row in range(7):
        for k in range(-3, 4):
            x, y = 0.075 * k + (0.037 if row % 2 else 0), 0.17 - 0.075 * row
            body = body + np.where(body > 0.2, rope([(x + 0.038 * math.sin(a), y - 0.036 * math.cos(a)) for a in np.linspace(-1.3, 1.3, 8)], 0.012, 0.055), 0)
    neck = rope(curve((0.04, 0.14), (-0.13, 0.36), (-0.09, 0.62), (0.08, 0.68), (0.2, 0.56), n=14), np.interp(np.linspace(0, 1, 57), [0, 0.4, 0.8, 1], [0.12, 0.085, 0.085, 0.09]), 0.54)
    head = on(disc(0.17, 0.6, 0.11, 0.56, 0.9), rope(curve((0.2, 0.55), (0.18, 0.36), (0.07, 0.16), n=10), np.linspace(0.055, 0.018, 21), 0.56)) + rope([(0.2, 0.62), (0.201, 0.62)], 0.022, -0.14)
    young = [on(disc(x, -0.38, 0.12, 0.44), rope([(x, -0.36), (x + t * 0.4, -0.2)], [0.07, 0.062], 0.46), rope([(x + t * 0.4, -0.17), (x + t * 0.9, -0.07)], [0.04, 0.012], 0.4)) for x, t in ((-0.36, 0.16), (0.0, 0.03), (0.36, -0.16))]
    nest = np.zeros_like(X)
    for k in range(3): # Woven twigs
        y, w = -0.5 - 0.11 * k, 0.62 - 0.1 * k
        for t in np.linspace(-w, w, 12 - k):
            for lean in (0.055, -0.055):
                nest = on(nest, rope([(t - 0.085, y - lean), (t + 0.085, y + lean)], 0.026, 0.36 - 0.02 * k))
    return on(h, body, *young, nest, neck, head)


def key(side):
    """One of Saint Peter's keys, from lower inside to upper outside, its bit at the top."""
    a, b = np.array([-side * 0.46, -0.52]), np.array([side * 0.44, 0.54])
    d = (b - a) / np.linalg.norm(b - a)
    s = np.array([d[1], -d[0]]) * side
    at = lambda t, off=0.0: tuple(a + (b - a) * t + s * off)
    h = rope([at(0.03), at(1.06)], 0.048, 0.42)
    h = on(h, *[rope([at(t - 0.018), at(t + 0.018)], 0.082, 0.46) for t in (0.07, 0.14, 0.72)], disc(*at(1.09), 0.07, 0.44))
    bow = a - d * 0.13
    for k in range(3): # Its bow is three rings
        c = bow + turned([(0.115, 0)], math.atan2(-d[1], -d[0]) + (k - 1) * 1.75)[0]
        h = on(h, ring(*c, 0.082, 0.036, 0.42, 32))
    bit = np.array([at(0.76, 0.03), at(0.76, 0.3), at(1.02, 0.3), at(1.02, 0.03)])
    q = plate(bit, 0.38, 0.03)
    for path, width in (([at(0.89, 0.12), at(0.89, 0.34)], 0.034), ([at(0.82, 0.19), at(0.96, 0.19)], 0.03)): # A cross is cut through it
        q = q * (1 - np.clip(rope(path, width, 1) * 3, 0, 1))
    return on(h, q)


def keys():
    under, over = key(-1), key(1)
    apart = np.clip(over * 6, 0, 1)
    h = on(under * (1 - 0.25 * apart), over + 0.1 * (over > 0))
    cord = curve((-0.5, -0.62), (-0.24, -0.76), (0, -0.6), (0.24, -0.76), (0.5, -0.62), n=14)
    small = [plate(turned([(0, -0.02), (0.14, -0.045), (0.14, 0.045), (0, 0.02)], k * math.pi / 2, (0, 0.62)), 0.34, 0.03) for k in range(4)]
    return on(h, rope(cord, 0.026, 0.28), *small)


def petal(x, y, angle, long, wide, high=0.36, bend=0.0):
    p = np.vstack([curve((0, 0), (long * 0.45, wide), (long * 0.85, wide * 0.55 + bend * 0.7), (long, bend), n=10), curve((long, bend), (long * 0.8, -wide * 0.5 + bend * 0.6), (long * 0.45, -wide), (0, 0), n=10)])
    return cut_in(pillow(turned(p, angle, (x, y)), wide * 0.9, high), (turned([(long * 0.1, 0), (long * 0.6, bend * 0.4), (long * 0.92, bend * 0.9)], angle, (x, y)), 0.018, 0.1))


def flower(x, y, k=1.0, lean=0.0):
    up = math.pi / 2 + lean
    h = on(*[petal(x, y, up + s * 0.95, 0.44 * k, 0.075 * k, 0.32, s * 0.12 * k) for s in (-1, 1)], *[petal(x, y, up + s * 0.47, 0.46 * k, 0.08 * k, 0.38, s * 0.07 * k) for s in (-1, 1)], petal(x, y, up, 0.45 * k, 0.1 * k, 0.46))
    return on(h, rope([(x, y), tuple(turned([(-0.06 * k, 0)], up, (x, y))[0])], [0.07 * k, 0.045 * k], 0.42))


def lily():
    """Mary's lily, with three flowers open."""
    stem = rope(curve((0.02, -0.82), (-0.03, -0.4), (0.02, 0.0), (0, 0.3), n=14), 0.032, 0.36)
    side = [rope(curve((0, -0.12), (s * 0.2, 0.0), (s * 0.4, 0.08), n=10), 0.026, 0.32) for s in (-1, 1)]
    leaves = [petal(0, y, math.pi / 2 - s * a, long, 0.07, 0.3, s * 0.12) for s, y, a, long in ((-1, -0.68, 0.95, 0.66), (1, -0.6, 1.0, 0.68), (-1, -0.42, 1.15, 0.5), (1, -0.32, 1.2, 0.46))]
    return on(*leaves, stem, *side, flower(-0.42, 0.1, 0.9, 0.42), flower(0.42, 0.1, 0.9, -0.42), flower(0, 0.32, 1.12))


def vine():
    """A vine in a ring, for John 15:5."""
    path = np.array([(0.56 * math.cos(a) + 0.05 * math.sin(6 * a), 0.56 * math.sin(a) + 0.05 * math.cos(5 * a)) for a in np.linspace(-1.35, math.tau - 1.75, 90)])
    h = rope(path, np.linspace(0.05, 0.034, 90), 0.34)
    for i in range(5): # Leaves outside and inside
        a = -1.05 + i * math.tau / 5 * 0.93
        x, y = 0.6 * math.cos(a), 0.6 * math.sin(a)
        leaf = [(0.0, -0.17), (0.1, -0.2), (0.2, -0.12), (0.165, -0.03), (0.25, 0.05), (0.16, 0.12), (0.12, 0.13), (0, 0.27), (-0.12, 0.13), (-0.16, 0.12), (-0.25, 0.05), (-0.165, -0.03), (-0.2, -0.12), (-0.1, -0.2)]
        one = pillow(turned(leaf, a - math.pi / 2, (x, y), 0.98), 0.09, 0.4)
        for b in (-1.15, -0.55, 0, 0.55, 1.15):
            one = cut_in(one, (turned([(0, -0.12), (0.2 * math.sin(b), -0.05 + 0.25 * math.cos(b))], a - math.pi / 2, (x, y), 0.98), 0.018, 0.12))
        h = on(h, one)
    for x, y in ((0.0, 0.08),): # The grapes hang in the middle
        for row, n in enumerate((4, 5, 4, 3, 2, 1)):
            for k in range(n):
                h = on(h, disc(x + (k - (n - 1) / 2) * 0.125, y + 0.12 - row * 0.105, 0.075, 0.46 + 0.02 * ((k + row) % 2), 0.95))
    return on(h, rope(curve((0.12, 0.52), (0.05, 0.36), (0, 0.22), n=8), 0.03, 0.36))


def angel():
    """An angel's head between its wings, over a scroll."""
    h = on(*[wing(s, (s * 0.2, -0.04), 0.74, -34, 66, 9, 0.2) for s in (-1, 1)])
    h = on(h, np.where(np.hypot(X, Y - 0.24) < 0.42, 0.13, 0), ring(0, 0.24, 0.42, 0.03, 0.26))
    # The face, from the brow down
    fx, fy = X / 0.215, (Y - 0.13) / 0.285
    q = np.clip(1 - fx ** 2 - fy ** 2, 0, None)
    face = np.where(q > 0, 0.34 + 0.2 * np.sqrt(q), 0)
    soft = lambda x, y, w, t, deep: deep * np.exp(-((X - x) / w) ** 2 - ((Y - y) / t) ** 2)
    for s in (-1, 1):
        face += np.where(q > 0, soft(s * 0.082, 0.155, 0.046, 0.034, -0.085) + soft(s * 0.082, 0.148, 0.026, 0.016, 0.05) + soft(s * 0.105, 0.04, 0.05, 0.05, 0.03) + soft(s * 0.085, 0.2, 0.06, 0.014, 0.03), 0)
    face += np.where(q > 0, soft(0, 0.1, 0.022, 0.07, 0.055) + soft(0, 0.05, 0.036, 0.02, 0.05) + soft(0, -0.022, 0.05, 0.012, 0.045) + soft(0, -0.036, 0.055, 0.007, -0.06) + soft(0, -0.052, 0.04, 0.013, 0.04) + soft(0, -0.115, 0.05, 0.03, 0.03), 0)
    hair = np.zeros_like(X)
    for i, a in enumerate(np.linspace(-0.55, math.pi + 0.55, 15)): # Curls round it
        x, y = 0.235 * math.cos(a), 0.15 + 0.275 * math.sin(a)
        c = np.linspace(0, 1.4 * math.tau, 26)
        k = 0.062 * (1 - 0.5 * c / c[-1])
        hair = on(hair, disc(x, y, 0.075, 0.42, 0.9), rope(np.stack([x + k * np.cos(c + i), y + k * np.sin(c + i)], 1), 0.02, 0.5))
    neck = rope([(0, -0.12), (0, -0.26)], [0.1, 0.13], 0.34)
    scroll = np.vstack([curve((-0.64, -0.56), (-0.3, -0.42), (0, -0.4), (0.3, -0.42), (0.64, -0.56), n=10), curve((0.6, -0.76), (0.3, -0.62), (0, -0.6), (-0.3, -0.62), (-0.6, -0.76), n=10)])
    band = cut_in(plate(scroll, 0.34, 0.03), *[([(x, -0.455 - 0.1 * x * x), (x, -0.55 - 0.1 * x * x)], 0.013, 0.09) for x in np.linspace(-0.42, 0.42, 13)])
    ends = [rope([(s * 0.64, -0.55), (s * 0.61, -0.77)], 0.045, 0.42) for s in (-1, 1)]
    return on(h, neck, face, hair, band, *ends)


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


DESIGNS = {"cross": (cross, "Cross"), "chirho": (chirho, "Chi-Rho"), "lamb": (lamb, "Lamb of God"), "dove": (dove, "Dove"), "pelican": (pelican, "Pelican"), "keys": (keys, "Keys of Saint Peter"),
    "lily": (lily, "Lily"), "vine": (vine, "Vine"), "angel": (angel, "Angel")}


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
        Image.fromarray((np.hstack(rows) * 255).astype("uint8")).resize((256 * len(DESIGNS), 512)).save(sys.argv[1])
