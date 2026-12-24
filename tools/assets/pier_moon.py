#!/usr/bin/env python3
"""Paints the flats of A Trip to the Moon, and cuts them out.

  tools/assets/pier_moon.py            Everything
  tools/assets/pier_moon.py queen cat  Only try these: pictures in /tmp/moon_flats

It writes sheets to art/textures/pier_moon/ (run tools/assets/compress.py on it after an import) and
data/pier_moon/flats.json, which says where each flat is on a sheet, how large it is, and its outline.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from skimage.measure import approximate_polygon, find_contours

from pier_moon_brush import *

ROOT = Path(__file__).resolve().parents[2]
SHEETS = ROOT / "art/textures/pier_moon"
DATA = ROOT / "data/pier_moon"
SHEET = 2048

NAVY, NIGHT, DUSK, TEAL, SEA = "1f2a49", "27406b", "49608a", "35716f", "6aa79a"
CREAM, WHITE, BUTTER, OCHRE = "ead9b0", "f4e9cb", "e3b256", "b67c37"
CORAL, ROSE, PLUM, MOSS, BROWN = "c4563f", "db9a84", "6b4059", "7f8a53", "6b4932"
SKIN, MOONSKIN = "e5b691", "dcd6a4"

FLATS = {}


def flat(sheet, width, height, detail=420, pivot=None):
    """Registers a painting. `pivot` is the point it hangs or turns by, or its foot."""
    def keep(draw):
        FLATS[draw.__name__] = (sheet, width, height, detail, pivot, draw)
        return draw
    return keep


# --- Things painted more than once

def face(F, x, y, r, look=0.0, mood="smile", skin=SKIN, lids=0.35, cheeks=ROSE, chin=1.0):
    """A doll's painted face: r is half its height."""
    F.fill(blob((x, y + r), (x + 0.68 * r, y + 0.72 * r), (x + 0.82 * r, y), (x + 0.6 * r, y - 0.68 * r), (x, y - r * chin), (x - 0.6 * r, y - 0.68 * r),
                (x - 0.82 * r, y), (x - 0.68 * r, y + 0.72 * r)), skin, soft=r * 0.7, ink=0.004)
    dx = look * 0.2 * r
    for side in (-1, 1):
        F.fill(ell(x + dx + side * 0.46 * r, y - 0.3 * r, 0.24 * r, 0.19 * r), cheeks, soft=r * 0.2, ink=0, flat=True, alpha=0.6, streak=0.04)
        ex, ey = x + dx + side * 0.34 * r, y + 0.12 * r
        eye = ell(ex, ey, 0.17 * r, 0.13 * r)
        F.fill(eye, WHITE, ink=0, flat=True, streak=0.02)
        F.fill(ell(ex + look * 0.07 * r, ey - 0.01 * r, 0.085 * r, 0.11 * r), INK, ink=0, flat=True, streak=0, clip=eye)
        F.fill(poly((ex - 0.2 * r, ey + 0.2 * r), (ex + 0.2 * r, ey + 0.2 * r), (ex + 0.2 * r, ey + (0.13 - 0.26 * lids) * r), (ex - 0.2 * r, ey + (0.13 - 0.26 * lids) * r)), blend(skin, PLUM, 0.35), ink=0, flat=True, clip=eye)
        F.line([(ex - 0.2 * r, ey + 0.02 * r), (ex, ey + 0.15 * r), (ex + 0.2 * r, ey + 0.02 * r)], 0.05 * r, 0.03 * r)
        F.line([(ex - 0.2 * r * side, ey + (0.33 if mood != "sad" else 0.4) * r), (ex + 0.02 * r * side, ey + 0.42 * r), (ex + 0.24 * r * side, ey + 0.29 * r)], 0.06 * r, 0.02 * r)
    F.line([(x + dx * 1.4 + 0.02 * r, y + 0.1 * r), (x + dx * 1.4 + 0.11 * r, y - 0.17 * r), (x + dx * 1.4 - 0.04 * r, y - 0.2 * r)], 0.025 * r, 0.05 * r, color=blend(skin, "7a3f30", 0.7))
    mx, my = x + dx * 1.1, y - 0.52 * r
    if mood == "o":
        F.fill(ell(mx, my, 0.13 * r, 0.16 * r), "5d2228", ink=0.003, flat=True)
    else:
        up = {"smile": 0.09, "sad": -0.06, "calm": 0.02}[mood] * r
        F.fill(blob((mx - 0.24 * r, my + up), (mx - 0.08 * r, my + 0.05 * r), (mx, my + 0.02 * r), (mx + 0.08 * r, my + 0.05 * r), (mx + 0.24 * r, my + up), (mx, my - 0.11 * r)), CORAL, ink=0, flat=True)
        F.line([(mx - 0.25 * r, my + up), (mx, my - 0.02 * r), (mx + 0.25 * r, my + up)], 0.03 * r, 0.02 * r)


def shine(F, shape, amount):
    """Luminous paint over what is there."""
    m = F.mask(shape)
    F.light = np.maximum(F.light, m * amount * np.clip(F.color.mean(-1) * 1.4, 0, 1))


def hand(F, x, y, r, skin=SKIN, turn=0.0):
    F.turn_was = F.turn
    parts = [ell(x, y, r, r * 0.85, turn)]
    for i in range(4):
        t = math.radians(turn + 60 + i * 24)
        parts.append(band([(x + math.cos(t) * r * 0.5, y + math.sin(t) * r * 0.5), (x + math.cos(t) * r * 2.0, y + math.sin(t) * r * 2.0)], r * 0.5, r * 0.4))
    t = math.radians(turn + 5)
    parts.append(band([(x, y), (x + math.cos(t) * r * 1.5, y + math.sin(t) * r * 1.5)], r * 0.6, r * 0.45))
    F.fill(parts, skin, soft=r * 0.8, ink=0.0035)


def sky(F, top, middle, low, stars=160, floor=0.0):
    w, h = F.width / 2, F.height
    whole = poly((-w, 0), (w, 0), (w, h), (-w, h))
    F.fill(poly((-w, h * 0.42), (w, h * 0.42), (w, h), (-w, h)), top, fade=middle, flat=True, ink=0, streak=0.10, angle=86)
    F.fill(poly((-w, 0), (w, 0), (w, h * 0.43), (-w, h * 0.43)), middle, fade=low, flat=True, ink=0, streak=0.10, angle=86)
    if stars:
        F.dots(stars, (-w, max(floor, h * 0.3), w, h), "fbe9b4", r=(0.004, 0.010), glow=0.9, stars=0.22)
    return whole


def puff(F, x, y, w, h, color=WHITE, shade=DUSK, swirls=True, flat_foot=True, glow=0.0, ink=0.005):
    """A cloud of the kind that has scrolls in it."""
    n = max(3, round(w / h * 2.2))
    tops = []
    for i in range(n):
        t = (i + 0.5) / n
        lift = math.sin(math.pi * t) ** 0.7
        r = h * (0.3 + 0.24 * lift) * rng.uniform(0.85, 1.15)
        tops.append((x - w / 2 + w * t * 0.92 + w * 0.04, y + h * (0.22 + 0.34 * lift), r))
    shapes = [ell(cx, cy, r) for cx, cy, r in tops] + [blob((x - w / 2, y + h * 0.16), (x - w * 0.3, y + h * 0.34), (x + w * 0.3, y + h * 0.34), (x + w / 2, y + h * 0.16), (x + w * 0.3, y + 0.02 * h), (x - w * 0.3, y + 0.02 * h))]
    m = F.fill(shapes, color, dark=shade, soft=h * 0.45, streak=0.12, angle=70, ink=ink, glow=glow)
    if swirls:
        for cx, cy, r in tops[::1]:
            a = rng.uniform(150, 230)
            pts = [(cx + r * (0.74 - 0.6 * k / 9) * math.cos(math.radians(a - k * 52)), cy + r * (0.74 - 0.6 * k / 9) * math.sin(math.radians(a - k * 52))) for k in range(9)]
            F.fill(band(pts, h * 0.02, h * 0.035), blend(shade, INK, 0.25), ink=0, flat=True, clip=m, cut=False)
            F.fill(band([(px + h * 0.02, py - h * 0.02) for px, py in pts[:6]], h * 0.03, h * 0.012), WHITE, ink=0, flat=True, clip=m, cut=False, alpha=0.7)
    return m


def scales(F, area, clip, color, r=0.05, flip=False):
    """Rows of curved strokes: waves, tiles or feathers."""
    x0, y0, x1, y1 = area
    row, y = 0, y0
    while y < y1:
        x = x0 + (r if row % 2 else 0)
        while x < x1:
            F.line([(x - r, y + (r * 0.35 if not flip else 0)), (x, y - (r * 0.35 if not flip else -r * 0.5)), (x + r, y + (r * 0.35 if not flip else 0))], 0.004, 0.007, color=color, clip=clip)
            x += r * 2
        y += r * 0.8
        row += 1


def waves(F, crests, tall, color, low, foam=CREAM, seed=0):
    """A strip of sea with curling crests."""
    w = F.width / 2
    step = F.width / crests
    line = []
    for i in range(crests + 1):
        x = -w + step * i
        line += [(x, tall * 0.55), (x + step * 0.30, tall * 0.72), (x + step * 0.56, tall * 0.99), (x + step * 0.74, tall * 0.92), (x + step * 0.80, tall * 0.74), (x + step * 0.68, tall * 0.70), (x + step * 0.78, tall * 0.55)]
    line = [p for p in curve(line, False, 6) if -w <= p[0] <= w]
    m = F.fill([(-w, 0)] + line + [(w, 0)], color, fade=low, soft=0.05, streak=0.12, angle=80)
    for i in range(crests + 1):
        x = -w + step * i
        F.fill(band([(x + step * 0.1, tall * 0.60), (x + step * 0.38, tall * 0.74), (x + step * 0.60, tall * 0.94), (x + step * 0.73, tall * 0.88), (x + step * 0.74, tall * 0.79)], tall * 0.02, tall * 0.07), foam, ink=0, flat=True, clip=m, glow=0.25)
        for k in (1, 2):
            F.line([(x + step * (0.1 + 0.05 * k), tall * (0.55 - 0.15 * k)), (x + step * (0.45 + 0.04 * k), tall * (0.68 - 0.15 * k)), (x + step * (0.95 + 0.05 * k), tall * (0.46 - 0.13 * k))], 0.006, 0.003, color=blend(foam, color, 0.4), clip=m)
    return m


def wall_of(F, x, y, w, h, color, brick=True):
    """A house front, lit from one side."""
    m = F.fill(poly((x - w / 2, y), (x + w / 2, y), (x + w / 2, y + h), (x - w / 2, y + h)), color, soft=0.08, streak=0.10)
    if brick:
        for _ in range(int(w * h * 110)):
            bx, by = rng.uniform(x - w / 2, x + w / 2), y + round(rng.uniform(0, h) / 0.035) * 0.035
            F.line([(bx, by), (bx + rng.uniform(0.02, 0.06), by)], 0.004, 0.004, color=blend(color, INK, 0.4), clip=m)
    return m


def window(F, x, y, w, h, lit=True, arch=False, panes=2):
    frame = [(x - w / 2, y), (x + w / 2, y), (x + w / 2, y + h)] + ([(x + w / 2 * math.cos(math.radians(a)), y + h + w / 2 * math.sin(math.radians(a))) for a in range(0, 181, 20)] if arch else []) + [(x - w / 2, y + h)]
    F.fill(frame, "f2c45f" if lit else "1c2c4b", fade="d98a3c" if lit else "2c4468", ink=0.005, flat=True, streak=0.08, glow=0.85 if lit else 0.0)
    top = y + h + (w / 2 if arch else 0)
    for i in range(1, panes):
        F.line([(x - w / 2 + w * i / panes, y), (x - w / 2 + w * i / panes, top)], 0.007, 0.007, color=BROWN)
    F.line([(x - w / 2, y + h * 0.55), (x + w / 2, y + h * 0.55)], 0.007, 0.007, color=BROWN)
    F.fill(poly((x - w * 0.62, y - 0.022), (x + w * 0.62, y - 0.022), (x + w * 0.62, y + 0.004), (x - w * 0.62, y + 0.004)), CREAM, ink=0.003, soft=0.01)


def roof(F, points, color, r=0.045):
    m = F.fill(poly(*points), color, soft=0.06, streak=0.12)
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    scales(F, (min(xs), min(ys), max(xs), max(ys)), m, blend(color, INK, 0.5), r)
    return m


def girl_back(F, x=0.0, y=0.0, h=1.0, arm=True):
    """She is always seen from behind: a yellow coat, a coral ribbon."""
    s = h
    P = lambda px, py: (x + px * s, y + py * s)
    for side in (-1, 1): # Stockings and shoes
        F.fill(band([P(0.055 * side, 0.30), P(0.055 * side, 0.05)], 0.07 * s, 0.05 * s), WHITE, soft=0.03)
        F.fill(blob(P(0.055 * side - 0.035, 0.0), P(0.055 * side + 0.035, 0.0), P(0.055 * side + 0.035, 0.06), P(0.055 * side - 0.035, 0.06)), BROWN, soft=0.02)
    if arm:
        F.fill(band([P(0.12, 0.62), P(0.2, 0.74), P(0.21, 0.88)], 0.085 * s, 0.065 * s), BUTTER, soft=0.04)
        hand(F, *P(0.212, 0.91), 0.024 * s, turn=5)
    F.fill(band([P(-0.12, 0.62), P(-0.17, 0.5), P(-0.16, 0.38)], 0.085 * s, 0.07 * s), BUTTER, soft=0.04)
    F.fill(blob(P(-0.13, 0.665), P(0, 0.69), P(0.13, 0.665), P(0.145, 0.45), P(0.225, 0.245), P(0, 0.215), P(-0.225, 0.245), P(-0.145, 0.45)), BUTTER, soft=0.09)
    F.line([P(0, 0.66), P(0.005, 0.45), P(0, 0.24)], 0.006, 0.004)
    F.fill(band([P(-0.135, 0.47), P(0, 0.455), P(0.135, 0.47)], 0.03 * s, 0.03 * s), OCHRE, soft=0.01, ink=0.003)
    F.fill([ell(*P(0.028 * i, 0.462), 0.011 * s) for i in (-1, 1)], INK, ink=0, flat=True)
    F.fill(blob(P(-0.11, 0.95), P(0, 0.995), P(0.11, 0.95), P(0.135, 0.83), P(0.12, 0.70), P(0.05, 0.635), P(-0.05, 0.635), P(-0.12, 0.70), P(-0.135, 0.83)), BROWN, soft=0.07, angle=5, streak=0.2)
    for i in range(-3, 4):
        F.line([P(0.012 * i, 0.93), P(0.034 * i, 0.82), P(0.03 * i, 0.68)], 0.005, 0.002, color=blend(BROWN, "e0a060", 0.35))
    F.fill([blob(P(0.0, 0.89), P(-0.085, 0.945), P(-0.095, 0.865)), blob(P(0.0, 0.89), P(0.085, 0.945), P(0.095, 0.865))], CORAL, soft=0.03)
    F.fill([band([P(-0.008, 0.88), P(-0.04, 0.80), P(-0.03, 0.75)], 0.022 * s, 0.03 * s), band([P(0.008, 0.88), P(0.035, 0.81), P(0.045, 0.76)], 0.022 * s, 0.03 * s)], CORAL, soft=0.02, ink=0.003)
    F.fill(ell(*P(0, 0.888), 0.022 * s), CORAL, soft=0.02, ink=0.003)


def moon_person(F, x=0.0, back=False, robe=TEAL, mood="smile", look=0.0, arms=True, h=1.0):
    """Round and pale, with a crescent for a hat and a collar of points."""
    P = lambda px, py: (x + px * h, py * h)
    for side in (-1, 1):
        F.fill(band([P(0.07 * side, 0.24), P(0.08 * side, 0.05)], 0.05 * h, 0.04 * h), MOONSKIN, soft=0.02)
        F.fill(blob(P(0.08 * side - 0.05, 0.0), P(0.08 * side + 0.05, 0.0), P(0.08 * side + 0.06 * side, 0.09), P(0.08 * side, 0.055)), CORAL, soft=0.02)
    if arms:
        for side in (-1, 1):
            F.fill(band([P(0.13 * side, 0.5), P(0.22 * side, 0.42), P(0.24 * side, 0.32)], 0.07 * h, 0.085 * h), robe, soft=0.03)
            hand(F, *P(0.243 * side, 0.29), 0.024 * h, MOONSKIN, turn=180)
    F.fill(blob(P(-0.12, 0.57), P(0.12, 0.57), P(0.17, 0.38), P(0.23, 0.17), P(0, 0.14), P(-0.23, 0.17), P(-0.17, 0.38)), robe, soft=0.09)
    for i in range(7): # Stars on the robe
        a, b = rng.uniform(-0.13, 0.13), rng.uniform(0.22, 0.48)
        F.fill(star(*P(a, b), 0.022 * h, 0.4, 5, rng.uniform(0, 60)), "f6d880", ink=0, flat=True, glow=0.8)
    F.fill(band([P(-0.21, 0.185), P(0, 0.155), P(0.21, 0.185)], 0.03 * h, 0.03 * h), BUTTER, soft=0.01, ink=0.003)
    F.fill([poly(P(-0.13 + 0.052 * i, 0.60), P(-0.13 + 0.052 * (i + 1), 0.60), P(-0.13 + 0.052 * (i + 0.5) + (i - 2) * 0.012, 0.49)) for i in range(5)], BUTTER, soft=0.02, ink=0.003)
    c = P(0, 0.74)
    crescent = [P(0.205 * math.sin(math.radians(a)), 0.97 - 0.135 * math.cos(math.radians(a))) for a in range(-118, 119, 12)] + [P(0.17 * math.sin(math.radians(a)), 1.012 - 0.115 * math.cos(math.radians(a))) for a in range(104, -105, -13)]
    F.fill(crescent, "f4d67c", soft=0.04, glow=0.7)
    if back:
        F.fill(ell(*c, 0.155 * h, 0.16 * h), MOONSKIN, soft=0.12)
        for i, (a, b, r) in enumerate(((-0.05, 0.78, 0.03), (0.06, 0.72, 0.022), (0.0, 0.67, 0.016), (0.07, 0.81, 0.014))):
            F.fill(ell(*P(a, b), r * h), blend(MOONSKIN, NIGHT, 0.25), soft=0.02, light=-1, ink=0.0025)
    else:
        face(F, *c, 0.165 * h, look, mood, MOONSKIN, 0.4)
        F.fill([ell(*P(0.09, 0.84), 0.016 * h), ell(*P(-0.1, 0.82), 0.012 * h)], blend(MOONSKIN, NIGHT, 0.22), soft=0.01, light=-1, ink=0.002)


def mushroom(F, x, h, w, cap=CORAL, lean=0.0):
    F.fill(blob((x - w * 0.12, 0), (x + w * 0.12, 0), (x + w * 0.08 + lean, h * 0.4), (x + w * 0.1 + lean, h * 0.72), (x - w * 0.1 + lean, h * 0.72), (x - w * 0.08 + lean * 0.5, h * 0.4)), CREAM, soft=0.05, glow=0.25)
    F.fill(blob((x - w * 0.2 + lean, h * 0.62), (x + lean, h * 0.56), (x + w * 0.2 + lean, h * 0.62), (x + w * 0.11 + lean, h * 0.68), (x - w * 0.11 + lean, h * 0.68)), CREAM, soft=0.02, ink=0.003)
    under = ell(x + lean, h * 0.68, w * 0.45, h * 0.07)
    m = F.fill(under, blend(CREAM, PLUM, 0.35), soft=0.02, glow=0.35)
    for i in range(-7, 8):
        F.line([(x + lean + i * w * 0.012, h * 0.72), (x + lean + i * w * 0.062, h * 0.6)], 0.004, 0.003, color=PLUM, clip=m)
    top = [(x + lean + w / 2 * math.cos(math.radians(a)), h * 0.68 + h * 0.31 * math.sin(math.radians(a))) for a in range(0, 181, 10)] + [(x + lean - w * 0.25, h * 0.635), (x + lean, h * 0.625), (x + lean + w * 0.25, h * 0.635)]
    m = F.fill(curve(top, True, 3), cap, soft=0.10, glow=0.18)
    for _ in range(int(9 + w * 10)):
        a, d = rng.uniform(10, 170), rng.uniform(0.15, 0.9)
        r = rng.uniform(0.03, 0.075) * w
        F.fill(ell(x + lean + d * w / 2 * math.cos(math.radians(a)), h * 0.69 + d * h * 0.3 * math.sin(math.radians(a)), r, r * 0.75), WHITE, soft=0.02, ink=0.002, clip=m, glow=0.7, cut=False)


def crags(F, peaks, color, lite, holes=6):
    w = F.width / 2
    line = [(-w, peaks[0][1] * 0.8)] + peaks + [(w, peaks[-1][1] * 0.7)]
    m = F.fill([(-w, 0)] + line + [(w, 0)], color, lite=lite, soft=0.12, streak=0.14, angle=25)
    for x, y in peaks: # Facets, light on the left and dark on the right
        F.fill(poly((x, y), (x + 0.03, y * 0.6), (x + 0.16, y * 0.25), (x + 0.24, y * 0.35)), blend(color, NAVY, 0.5), ink=0, flat=True, clip=m, streak=0.12, alpha=0.75)
        F.fill(poly((x, y), (x - 0.02, y * 0.62), (x - 0.10, y * 0.35), (x - 0.13, y * 0.6)), lite, ink=0, flat=True, clip=m, streak=0.12, alpha=0.65)
        F.line([(x, y), (x + 0.02, y * 0.6), (x - 0.02, y * 0.3)], 0.006, 0.002, clip=m)
    top = min(p[1] for p in peaks)
    for _ in range(holes):
        x, y, r = rng.uniform(-w * 0.9, w * 0.9), rng.uniform(0.05, top * 0.6), rng.uniform(0.03, 0.09)
        F.fill(ell(x, y, r, r * 0.45), blend(color, NAVY, 0.45), light=-1.2, soft=r, ink=0.004, clip=m)
        F.line([(x - r, y + r * 0.1), (x, y + r * 0.5), (x + r, y + r * 0.1)], 0.007, 0.004, color=lite, clip=m)
    return m


def crater(F, x, y, r, color, lite, clip=None):
    F.fill(ell(x, y, r, r * 0.42), blend(color, NAVY, 0.45), light=-1.3, soft=r * 0.8, ink=0.005, clip=clip)
    F.fill(band([(x - r, y), (x - r * 0.6, y - r * 0.3), (x, y - r * 0.44), (x + r * 0.6, y - r * 0.3), (x + r, y)], r * 0.05, r * 0.12), lite, ink=0, flat=True, clip=clip)


# --- 1. Leaving the pier

@flat("pier", 4.95, 3.3, 200)
def pier_sky(F):
    sky(F, "18223f", "2b4a74", "7a7fa0", 190, 1.1)
    puff(F, -1.3, 2.05, 1.5, 0.42, "7d8bb0", NIGHT)
    puff(F, 1.45, 2.45, 1.2, 0.32, "6f80a8", NIGHT)
    puff(F, 0.5, 1.35, 1.7, 0.36, "a8a0b4", "4c5a86")
    sea = F.fill(poly((-2.5, 0), (2.5, 0), (2.5, 1.02), (-2.5, 1.02)), "2e5a78", fade="16294a", flat=True, ink=0, streak=0.16, angle=88)
    for _ in range(150):
        x, y = rng.uniform(-2.4, 2.4), rng.uniform(0.05, 1.0)
        l = 0.05 + 0.2 * (1 - y)
        F.line([(x - l, y), (x, y + 0.012), (x + l, y)], 0.006, 0.004, color=rng.choice(["6f9cb0", "4a7a98", "c9b98f"]), clip=sea)


@flat("pier", 2.2, 3.3, 260)
def pier_end(F):
    sky(F, "18223f", "2c4c78", "8a86a2", 90, 1.2)
    F.fill(ell(0.35, 2.45, 0.42), "f3dfa0", soft=0.3, glow=0.75)
    F.fill(ell(0.35, 2.45, 0.42), "f3dfa0", soft=0.3, glow=0.75, ink=0.004)
    face(F, 0.35, 2.44, 0.33, -0.7, "calm", "f0dca0", 0.5, "e0a878")
    shine(F, ell(0.35, 2.45, 0.42), 0.75)
    puff(F, -0.35, 1.95, 1.3, 0.36, "8b97b8", NIGHT)
    puff(F, 0.75, 1.62, 0.9, 0.26, "9c9fb8", NIGHT)
    sea = F.fill(poly((-1.1, 0), (1.1, 0), (1.1, 1.05), (-1.1, 1.05)), "356a86", fade="16294a", flat=True, ink=0, streak=0.16, angle=88)
    for i in range(34): # The moon's road on the sea
        y = 1.02 - 1.0 * (i / 34) ** 1.2
        w = 0.05 + 0.32 * (1 - y) * rng.uniform(0.5, 1.2)
        F.fill(ell(0.35 - 0.2 * (1 - y) + rng.uniform(-0.05, 0.05), y, w, 0.010 + 0.012 * (1 - y)), "f3dfa0", ink=0, flat=True, clip=sea, glow=0.5)
    F.fill([blob((-0.72, 1.03), (-0.5, 0.99), (-0.28, 1.03), (-0.5, 1.07))], NAVY, ink=0, flat=True)
    F.fill([poly((-0.5, 1.07), (-0.5, 1.33), (-0.3, 1.1)), poly((-0.52, 1.07), (-0.52, 1.27), (-0.66, 1.09))], "cdbf9c", soft=0.03, ink=0.003)


@flat("pier", 3.2, 2.1, 300)
def pier_deck(F):
    """The pier they are leaving, all lit up: wheel, tower and coaster."""
    dark = "33466e"
    F.fill(band([(-1.55, 0.55), (-1.4, 1.15), (-1.15, 1.35), (-0.95, 1.0), (-0.72, 0.62)], 0.05, 0.05), dark, soft=0.02)
    for i in range(9):
        x = -1.5 + 0.1 * i
        F.line([(x, 0.5), (x, 0.62 + 0.62 * math.exp(-((x + 1.15) / 0.26) ** 2))], 0.012, 0.012, color="5a6c94", cut=True)
    cx, cy, r = 0.05, 1.32, 0.66 # The wheel
    F.fill(band([(cx - 0.42, 0.5), (cx, cy)], 0.05, 0.03), "7287a8", soft=0.02)
    F.fill(band([(cx + 0.42, 0.5), (cx, cy)], 0.05, 0.03), "7287a8", soft=0.02)
    wheel = ell(cx, cy, r + 0.03)
    F.fill(wheel, "263a63", soft=0.05, ink=0.004)
    F.edge(ell(cx, cy, r - 0.03), 0.01, "93a5bd")
    for i in range(12):
        t = math.radians(i * 30 + 8)
        F.line([(cx, cy), (cx + r * math.cos(t), cy + r * math.sin(t))], 0.010, 0.010, color="93a5bd")
        gx, gy = cx + r * math.cos(t), cy + r * math.sin(t)
        F.fill(blob((gx - 0.055, gy - 0.02), (gx + 0.055, gy - 0.02), (gx + 0.035, gy - 0.085), (gx - 0.035, gy - 0.085)), [CORAL, TEAL, BUTTER][i % 3], soft=0.02, ink=0.003)
    for i in range(60):
        t = math.radians(i * 6)
        F.fill(ell(cx + (r - 0.03) * math.cos(t), cy + (r - 0.03) * math.sin(t), 0.011), "ffe39a", ink=0, flat=True, glow=1)
    F.fill(ell(cx, cy, 0.075), CORAL, soft=0.05, glow=0.4)
    body = F.fill(poly((0.95, 0.5), (1.42, 0.5), (1.36, 1.25), (1.01, 1.25)), CREAM, soft=0.08, streak=0.1) # A pavilion with an onion dome
    for y in (0.62, 0.92):
        for x in (1.07, 1.19, 1.31):
            window(F, x, y, 0.07, 0.14, True, True, 1)
    F.fill(blob((0.99, 1.25), (1.38, 1.25), (1.42, 1.45), (1.24, 1.66), (1.185, 1.92), (1.13, 1.66), (0.95, 1.45)), CORAL, soft=0.12)
    for i in (-1, 0, 1):
        F.line([(1.185, 1.8), (1.185 + 0.13 * i, 1.45), (1.185 + 0.1 * i, 1.27)], 0.006, 0.004)
    F.fill(ell(1.185, 1.93, 0.03), "ffe39a", soft=0.02, glow=1)
    F.fill(poly((-0.62, 0.5), (-0.2, 0.5), (-0.2, 0.82), (-0.62, 0.82)), TEAL, soft=0.05) # Booths under striped roofs
    for i in range(6):
        F.fill(poly((-0.66 + 0.083 * i, 0.80), (-0.66 + 0.083 * (i + 1), 0.80), (-0.41 + 0.02 * (i - 2), 1.0), (-0.41 + 0.02 * (i - 3), 1.0)), [CORAL, CREAM][i % 2], soft=0.02, ink=0.003)
    window(F, -0.41, 0.56, 0.24, 0.15)
    deck = F.fill(poly((-1.6, 0.40), (1.6, 0.40), (1.6, 0.52), (-1.6, 0.52)), "a88b62", soft=0.03, streak=0.14, angle=88)
    for i in range(27):
        x = -1.56 + 0.12 * i
        F.fill(ell(x, 0.435, 0.014), "ffe39a", ink=0.002, flat=True, glow=1)
        F.line([(x, 0.52), (x, 0.60)], 0.008, 0.008, color=CREAM, cut=True)
    F.line([(-1.58, 0.60), (0, 0.6), (1.58, 0.60)], 0.012, 0.012, color=CREAM, cut=True)
    sea = F.fill(poly((-1.6, 0), (1.6, 0), (1.6, 0.4), (-1.6, 0.4)), "1c335a", ink=0, flat=True, streak=0.1, angle=88)
    for i in range(11): # Piles and braces
        x = -1.5 + 0.3 * i
        F.fill(band([(x, 0.42), (x, 0.02)], 0.055, 0.06), BROWN, soft=0.03)
        if i < 10:
            F.line([(x, 0.36), (x + 0.3, 0.12)], 0.016, 0.016, color=BROWN)
    for i in range(27):
        x = -1.56 + 0.12 * i
        for k in range(4):
            F.fill(ell(x + rng.uniform(-0.02, 0.02), 0.32 - 0.08 * k, 0.03 - 0.004 * k, 0.006), "e8b860", ink=0, flat=True, glow=0.6, alpha=0.7)


def crowd_at(F, faces=True):
    """People at a rail, waving a boat off."""
    folk = [(-0.98, 1.12, PLUM, "bonnet", -0.1), (-0.60, 1.26, NIGHT, "bowler", 0.3), (-0.24, 1.05, TEAL, "boater", 0.6), (0.50, 1.22, MOSS, "bun", -0.4), (0.92, 1.30, BROWN, "topper", -0.6)]
    for x, h, coat, hat, look in folk:
        r = 0.115
        hy = h - 0.2
        F.fill(blob((x - 0.12, hy - 0.1), (x + 0.12, hy - 0.1), (x + 0.21, hy - 0.26), (x + 0.2, 0.05), (x - 0.2, 0.05), (x - 0.21, hy - 0.26)), coat, soft=0.10)
        F.fill(poly((x - 0.05, hy - 0.1), (x + 0.05, hy - 0.1), (x, hy - 0.3)), WHITE, soft=0.02, ink=0.003)
        F.fill([poly((x, hy - 0.14), (x - 0.045, hy - 0.11), (x - 0.045, hy - 0.17)), poly((x, hy - 0.14), (x + 0.045, hy - 0.11), (x + 0.045, hy - 0.17))], CORAL, soft=0.01, ink=0.003)
        if hat in ("bonnet", "bun"):
            F.fill(ell(x, hy + 0.02, r * 1.15, r * 1.2), BROWN if hat == "bun" else CREAM, soft=0.06)
        face(F, x, hy, r, look, "smile" if faces else "sad")
        if hat == "bun":
            F.fill(blob((x - 0.1, hy + 0.05), (x, hy + 0.085), (x + 0.1, hy + 0.05), (x + 0.075, hy + 0.14), (x - 0.075, hy + 0.14)), BROWN, soft=0.04)
            F.fill(ell(x, hy + 0.16, 0.05, 0.04), BROWN, soft=0.03)
        elif hat == "bonnet":
            F.fill(blob((x - 0.14, hy + 0.02), (x - 0.09, hy + 0.13), (x, hy + 0.17), (x + 0.09, hy + 0.13), (x + 0.14, hy + 0.02), (x, hy + 0.09)), ROSE, soft=0.04)
        elif hat == "bowler":
            F.fill([ell(x, hy + 0.10, 0.09, 0.09, a=0, b=180)], "2b2d3c", soft=0.05)
            F.fill(ell(x, hy + 0.10, 0.145, 0.022), "2b2d3c", soft=0.02)
        elif hat == "boater":
            F.fill(poly((x - 0.085, hy + 0.09), (x + 0.085, hy + 0.09), (x + 0.08, hy + 0.155), (x - 0.08, hy + 0.155)), BUTTER, soft=0.02)
            F.fill(poly((x - 0.085, hy + 0.09), (x + 0.085, hy + 0.09), (x + 0.085, hy + 0.115), (x - 0.085, hy + 0.115)), CORAL, soft=0.01, ink=0)
            F.fill(ell(x, hy + 0.09, 0.15, 0.02), BUTTER, soft=0.02)
        elif hat == "topper":
            F.fill(poly((x - 0.078, hy + 0.09), (x + 0.078, hy + 0.09), (x + 0.09, hy + 0.19), (x - 0.09, hy + 0.19)), "2b2d3c", soft=0.04)
            F.fill(ell(x, hy + 0.09, 0.145, 0.02), "2b2d3c", soft=0.02)
        if hat in ("bowler", "topper"): # Mustaches
            F.fill([blob((x + look * 0.025, hy - 0.035), (x + look * 0.025 + 0.055 * s, hy - 0.05), (x + look * 0.025 + 0.062 * s, hy - 0.03), (x + look * 0.025 + 0.03 * s, hy - 0.026)) for s in (-1, 1)], BROWN, soft=0.01, ink=0.002)


def rail_of(F):
    F.fill([band([(-1.18, 0.62), (1.18, 0.62)], 0.05, 0.05)] + [band([(x, 0.62), (x, 0.0)], 0.035, 0.035) for x in (-1.14, -0.78, -0.42, 0.30, 0.71, 1.14)], WHITE, soft=0.02, ink=0.004)
    F.fill(poly((-1.2, 0), (1.2, 0), (1.2, 0.2), (-1.2, 0.2)), CORAL, soft=0.04)
    for i in range(12):
        F.fill(ell(-1.1 + 0.2 * i, 0.1, 0.06, 0.06, a=0, b=180), CREAM, soft=0.02, ink=0.003)


@flat("pier", 2.42, 1.4, 420)
def crowd(F):
    crowd_at(F)
    rail_of(F)


@flat("pier", 0.5, 1.02, 420)
def girl(F):
    girl_back(F)


@flat("pier", 0.30, 0.56, 420, (0.0, 0.05))
def arm_hanky(F):
    """An arm with a handkerchief. It turns at the shoulder."""
    F.fill(band([(0, 0.05), (0.015, 0.2), (0.0, 0.33)], 0.10, 0.075), PLUM, soft=0.04)
    F.fill(band([(0.0, 0.32), (0.0, 0.345)], 0.085, 0.085), WHITE, soft=0.01)
    hand(F, 0.0, 0.375, 0.026, turn=5)
    F.fill(blob((-0.02, 0.40), (0.05, 0.44), (0.13, 0.40), (0.12, 0.48), (0.05, 0.53), (-0.04, 0.55), (-0.13, 0.51), (-0.07, 0.45)), WHITE, soft=0.06)
    F.line([(0.0, 0.42), (0.04, 0.47), (0.03, 0.52)], 0.004, 0.002)


@flat("pier", 0.30, 0.52, 420, (0.0, 0.05))
def arm_hat(F):
    F.fill(band([(0, 0.05), (-0.015, 0.2), (0.0, 0.33)], 0.10, 0.075), NIGHT, soft=0.04)
    F.fill(band([(0.0, 0.32), (0.0, 0.345)], 0.085, 0.085), WHITE, soft=0.01)
    hand(F, 0.0, 0.375, 0.026, turn=5)
    F.fill(poly((-0.075, 0.41), (0.075, 0.41), (0.07, 0.475), (-0.07, 0.475)), BUTTER, soft=0.02)
    F.fill(poly((-0.075, 0.41), (0.075, 0.41), (0.073, 0.433), (-0.073, 0.433)), CORAL, soft=0.01, ink=0)
    F.fill(ell(0, 0.41, 0.14, 0.018), BUTTER, soft=0.02)


@flat("pier", 3.2, 0.46, 300)
def wave_a(F):
    waves(F, 7, 0.44, "3f7f93", "1d3e66")


@flat("pier", 3.2, 0.36, 300)
def wave_b(F):
    waves(F, 9, 0.34, "2f6480", "16294a")


@flat("pier", 0.9, 2.1, 300)
def lighthouse(F):
    F.fill(blob((-0.45, 0), (0.45, 0), (0.4, 0.16), (0.2, 0.3), (-0.05, 0.27), (-0.32, 0.22)), "4b4f63", soft=0.1)
    body = F.fill(poly((-0.24, 0.2), (0.24, 0.2), (0.14, 1.45), (-0.14, 1.45)), WHITE, soft=0.14)
    for i in range(3):
        y = 0.38 + 0.4 * i
        F.fill(poly((-0.3, y), (0.3, y + 0.05), (0.3, y + 0.23), (-0.3, y + 0.18)), CORAL, soft=0.05, ink=0.003, clip=body)
    F.fill(poly((-0.24, 0.2), (0.24, 0.2), (0.14, 1.45), (0.03, 1.45), (0.07, 0.2)), "25345c", ink=0, flat=True, alpha=0.22, clip=body)
    window(F, -0.03, 0.98, 0.07, 0.11, True, True, 1)
    F.fill(poly((-0.2, 1.45), (0.2, 1.45), (0.2, 1.50), (-0.2, 1.50)), "35405c", soft=0.02)
    F.fill(poly((-0.115, 1.5), (0.115, 1.5), (0.115, 1.76), (-0.115, 1.76)), "ffe9a6", soft=0.04, glow=1)
    for x in (-0.115, -0.04, 0.04, 0.115):
        F.line([(x, 1.5), (x, 1.76)], 0.010, 0.010, color="35405c")
    F.fill(blob((-0.17, 1.76), (0.17, 1.76), (0.09, 1.9), (0.0, 1.96), (-0.09, 1.9)), CORAL, soft=0.06)
    F.fill(band([(0, 1.95), (0, 2.07)], 0.02, 0.006), "35405c", ink=0.002)


# --- 2. Rooftops, 3. Clouds

@flat("roofs", 3.85, 3.3, 230)
def roof_sky(F):
    """City glow at the left end, which turns into the open sky at the right."""
    sky(F, "1c2848", "3a5580", "c08a78", 150, 1.2)
    F.fill(ell(-1.2, 0.7, 1.1, 0.5), "e2a06a", ink=0, flat=True, alpha=0.35, streak=0.1, glow=0.15)
    for i in range(17): # A far skyline
        x, w, h = -1.92 + 0.15 * i + rng.uniform(-0.03, 0.03), rng.uniform(0.12, 0.24), rng.uniform(0.8, 1.75) * (1 - 0.035 * i)
        shade = blend("3b4b74", "5c6086", rng.random())
        F.fill(poly((x - w / 2, 0), (x + w / 2, 0), (x + w / 2, h), (x - w / 2, h)), shade, soft=0.05, ink=0.004, streak=0.12)
        if i % 4 == 1:
            F.fill(poly((x - w / 2, h), (x + w / 2, h), (x, h + 0.25)), shade, soft=0.04, ink=0.004)
        for _ in range(int(w * h * 90)):
            wx, wy = x + round(rng.uniform(-0.42, 0.42) * w / 0.035) * 0.035, 0.2 + round(rng.uniform(0, h - 0.28) / 0.055) * 0.055
            F.fill(poly((wx - 0.007, wy), (wx + 0.007, wy), (wx + 0.007, wy + 0.022), (wx - 0.007, wy + 0.022)), "f6c865", ink=0, flat=True, glow=0.8, streak=0)
    puff(F, 1.2, 0.15, 1.7, 0.62, "b7a4b0", "5a628c")
    puff(F, 0.4, 0.0, 1.5, 0.45, "a596ac", "4c5a86")
    puff(F, 1.1, 1.55, 1.4, 0.40, "8f9cbc", "3a5078")
    puff(F, -0.5, 2.3, 1.5, 0.36, "7f8fb4", "30456f")
    puff(F, 1.0, 2.6, 1.1, 0.30, "7888b0", "2c4068")


@flat("roofs", 2.2, 3.3, 260)
def roof_end(F):
    sky(F, "1b2747", "39598a", "8f9cc0", 80, 1.6)
    puff(F, 0.55, 2.35, 1.0, 0.36, "8c9bc0", "3a5078")
    puff(F, -0.6, 0.45, 1.3, 0.62, WHITE, "7382aa")
    puff(F, 0.5, 0.0, 1.5, 0.72, "dcd3cc", "68779f")
    puff(F, -0.5, -0.1, 1.3, 0.5, "c8c4cc", "5a6a96")


@flat("roofs", 1.35, 1.35, 420)
def wind(F):
    """The North Wind, blowing. The puffed cheeks are his whole job."""
    puff(F, 0, 0.75, 1.25, 0.55, WHITE, DUSK)
    puff(F, 0, 0.06, 1.2, 0.42, WHITE, DUSK)
    face(F, 0.0, 0.66, 0.44, 0.0, "o", "d9c3b4", 0.55, "cf7f70")
    for s in (-1, 1): # Cheeks full of air
        F.fill(ell(0.21 * s, 0.50, 0.165, 0.15), "dcae9c", soft=0.16, ink=0.003)
        F.fill(ell(0.21 * s, 0.50, 0.085, 0.07), "cf7a68", ink=0, flat=True, alpha=0.5)
        F.fill(blob((0.05 * s, 0.86), (0.19 * s, 0.93), (0.33 * s, 0.86), (0.25 * s, 0.84), (0.16 * s, 0.86)), WHITE, soft=0.03)
    F.fill(ell(0, 0.435, 0.055, 0.045), "46202c", ink=0.004, flat=True)
    F.edge(ell(0, 0.435, 0.068, 0.058), 0.012, CORAL)
    F.fill([blob((0.0, 0.33), (0.18 * s, 0.38), (0.36 * s, 0.31), (0.31 * s, 0.17), (0.12 * s, 0.09), (0, 0.12)) for s in (-1, 1)], WHITE, dark=DUSK, soft=0.08, streak=0.2)
    for i in range(-4, 5):
        F.line([(0.055 * i, 0.32), (0.07 * i, 0.22), (0.055 * i + 0.02, 0.12)], 0.007, 0.003, color=DUSK)
    F.fill([ell(0.25 * s - 0.03 * k * s, 1.07 + 0.02 * k, 0.12) for s in (-1, 1) for k in range(3)] + [ell(0, 1.12, 0.14)], WHITE, dark=DUSK, soft=0.1)
    for s in (-1, 1):
        for k in range(2):
            c = (0.24 * s - 0.12 * k * s, 1.08 + 0.02 * k)
            F.line([(c[0] + (0.08 - 0.01 * j) * math.cos(j * 0.9), c[1] + (0.08 - 0.01 * j) * math.sin(j * 0.9)) for j in range(7)], 0.006, 0.004, color=DUSK)


@flat("roofs", 2.1, 1.35, 400)
def roofs_a(F):
    wall_of(F, -0.62, 0, 0.8, 0.72, "8d5548")
    wall_of(F, 0.3, 0, 0.9, 0.5, "8a7a6a")
    window(F, -0.82, 0.3, 0.16, 0.24)
    window(F, -0.45, 0.3, 0.16, 0.24, False)
    window(F, 0.12, 0.12, 0.14, 0.22)
    window(F, 0.48, 0.12, 0.14, 0.22)
    F.fill(poly((-0.98, 1.0), (-0.8, 1.0), (-0.8, 1.27), (-0.98, 1.27)), "8d5548", soft=0.03)
    F.fill(poly((-1.0, 1.25), (-0.78, 1.25), (-0.78, 1.29), (-1.0, 1.29)), CREAM, soft=0.01)
    for x in (-0.94, -0.84):
        F.fill(poly((x - 0.03, 1.29), (x + 0.03, 1.29), (x + 0.024, 1.35), (x - 0.024, 1.35)), CORAL, soft=0.01, ink=0.003)
    roof(F, [(-1.04, 0.68), (-0.16, 0.68), (-0.36, 1.12), (-0.86, 1.12)], "48607c")
    roof(F, [(-0.2, 0.46), (0.86, 0.46), (0.6, 0.86), (0.02, 0.86)], "9c4c3c")
    F.fill(poly((0.2, 0.60), (0.44, 0.60), (0.44, 0.78), (0.2, 0.78)), CREAM, soft=0.03) # A dormer
    window(F, 0.32, 0.63, 0.13, 0.12)
    F.fill(poly((0.15, 0.77), (0.49, 0.77), (0.32, 0.93)), "48607c", soft=0.03)
    F.fill(poly((0.72, 0), (1.04, 0), (1.04, 0.62), (0.72, 0.62)), "6e5a68", soft=0.05)
    window(F, 0.93, 0.34, 0.09, 0.14)
    F.fill(poly((0.79, 0.6), (1.05, 0.6), (0.93, 0.98)), "48607c", soft=0.04)
    F.fill(band([(0.93, 0.9), (0.93, 1.19)], 0.03, 0.022), BROWN, soft=0.01)
    F.fill(blob((0.93, 1.1), (1.0, 1.13), (1.04, 1.09), (1.02, 1.17), (0.94, 1.18), (0.86, 1.13), (0.83, 1.17), (0.84, 1.08)), BUTTER, soft=0.02, ink=0.003)


@flat("roofs", 1.5, 0.95, 420)
def roofs_b(F):
    """Near enough to touch, with a woman at the window."""
    wall_of(F, 0.0, 0, 1.2, 0.5, "7a6a78")
    roof(F, [(-0.74, 0.44), (0.74, 0.44), (0.52, 0.84), (-0.52, 0.84)], "7c4640", 0.05)
    F.fill(poly((-0.24, 0.42), (0.24, 0.42), (0.24, 0.80), (-0.24, 0.80)), CREAM, soft=0.05)
    F.fill(poly((-0.32, 0.79), (0.32, 0.79), (0, 0.95)), "48607c", soft=0.04)
    F.fill(poly((-0.16, 0.47), (0.16, 0.47), (0.16, 0.76), (-0.16, 0.76)), "f2c45f", fade="d98a3c", flat=True, glow=0.85)
    F.fill(blob((-0.09, 0.47), (0.09, 0.47), (0.085, 0.56), (0, 0.585), (-0.085, 0.56)), WHITE, soft=0.03)
    F.fill(ell(0, 0.665, 0.068, 0.072), BROWN, soft=0.03)
    face(F, 0, 0.65, 0.066, -0.5, "smile")
    F.fill([ell(-0.05 + 0.033 * i, 0.725, 0.022) for i in range(4)], WHITE, soft=0.02, ink=0.002)
    for s in (-1, 1):
        F.fill(blob((0.17 * s, 0.76), (0.1 * s, 0.75), (0.13 * s, 0.6), (0.165 * s, 0.48)), ROSE, soft=0.02, ink=0.003)
    F.fill(poly((-0.2, 0.43), (0.2, 0.43), (0.2, 0.475), (-0.2, 0.475)), BROWN, soft=0.01)
    for i in range(5):
        F.fill(ell(-0.15 + 0.075 * i, 0.50, 0.028), MOSS, soft=0.02, ink=0.002)
        F.fill(ell(-0.15 + 0.075 * i, 0.515, 0.014), CORAL, soft=0.01, ink=0.002)
    window(F, -0.42, 0.16, 0.15, 0.2, False)
    window(F, 0.42, 0.16, 0.15, 0.2)


@flat("roofs", 0.5, 1.3, 420)
def chimney(F):
    wall_of(F, 0, 0, 0.34, 1.0, "99594a")
    F.fill(poly((-0.22, 0.96), (0.22, 0.96), (0.22, 1.04), (-0.22, 1.04)), CREAM, soft=0.02)
    for x in (-0.09, 0.09):
        F.fill(poly((x - 0.06, 1.04), (x + 0.06, 1.04), (x + 0.045, 1.24), (x - 0.045, 1.24)), "c0674a", soft=0.04)
        F.fill(ell(x, 1.24, 0.055, 0.02), "3b2630", soft=0.01)


@flat("roofs", 0.46, 0.46, 420, (0, 0.23))
def smoke(F):
    F.fill([ell(0.1 * math.cos(a), 0.23 + 0.09 * math.sin(a), 0.11) for a in np.linspace(0, 5.6, 7)], "c9c1c4", dark=DUSK, soft=0.1, streak=0.16)
    F.line([(0.14 * (1 - k / 11) * math.cos(k * 0.8), 0.23 + 0.13 * (1 - k / 11) * math.sin(k * 0.8)) for k in range(10)], 0.01, 0.004, color=DUSK)


@flat("roofs", 0.46, 0.5, 480)
def cat(F):
    F.fill(blob((-0.12, 0.0), (0.12, 0.0), (0.135, 0.12), (0.08, 0.27), (-0.08, 0.27), (-0.135, 0.12)), "2c2d40", soft=0.08, streak=0.16)
    F.fill([ell(x, 0.02, 0.045, 0.024) for x in (-0.055, 0.055)], "2c2d40", soft=0.02, ink=0.003)
    F.fill(blob((-0.03, 0.1), (0.03, 0.1), (0.045, 0.2), (0, 0.26), (-0.045, 0.2)), CREAM, soft=0.02, ink=0)
    F.fill([ell(0, 0.33, 0.095, 0.08), poly((-0.09, 0.36), (-0.02, 0.4), (-0.08, 0.47)), poly((0.09, 0.36), (0.02, 0.4), (0.08, 0.47))], "2c2d40", soft=0.06)
    for s in (-1, 1):
        F.fill(ell(0.036 * s, 0.34, 0.021, 0.017), "f7dc6a", ink=0.002, flat=True, glow=1)
        F.line([(0.036 * s, 0.355), (0.036 * s, 0.325)], 0.007, 0.005)
        for k in (-1, 0, 1):
            F.line([(0.03 * s, 0.305), (0.13 * s, 0.305 + 0.02 * k)], 0.003, 0.002, color=WHITE, cut=False)
    F.fill(poly((-0.012, 0.315), (0.012, 0.315), (0, 0.302)), ROSE, ink=0, flat=True)
    F.line([(-0.03, 0.287), (0, 0.297), (0.03, 0.287)], 0.004, 0.004, color=CREAM)


@flat("roofs", 0.4, 0.46, 480, (-0.15, 0.03))
def cat_tail(F):
    F.fill(band([(-0.15, 0.03), (0.0, 0.05), (0.1, 0.17), (0.05, 0.3), (0.12, 0.42)], 0.05, 0.035), "2c2d40", soft=0.03)


@flat("roofs", 1.5, 0.72, 400, (0, 0.70))
def wash(F):
    """The wash on its line."""
    F.line([(-0.75, 0.70), (0, 0.63), (0.75, 0.70)], 0.012, 0.012, color=BROWN, cut=True)
    F.fill(blob((-0.62, 0.68), (-0.4, 0.66), (-0.37, 0.4), (-0.33, 0.2), (-0.5, 0.17), (-0.68, 0.22), (-0.65, 0.42)), WHITE, dark=DUSK, soft=0.08)
    F.fill([band([(-0.25, 0.645), (-0.26, 0.25)], 0.10, 0.09), band([(-0.15, 0.64), (-0.14, 0.3)], 0.10, 0.08)], CORAL, dark=PLUM, soft=0.05)
    m = F.fill(blob((0.02, 0.63), (0.36, 0.65), (0.38, 0.4), (0.4, 0.22), (0.2, 0.26), (0.0, 0.2), (0.03, 0.42)), CREAM, dark=DUSK, soft=0.08)
    for i in range(6):
        F.line([(0.0, 0.58 - 0.07 * i), (0.2, 0.57 - 0.07 * i), (0.42, 0.59 - 0.07 * i)], 0.018, 0.018, color=TEAL, clip=m)
    F.fill([blob((0.48, 0.66), (0.55, 0.665), (0.55, 0.45), (0.61, 0.4), (0.58, 0.37), (0.5, 0.39)), blob((0.62, 0.68), (0.69, 0.685), (0.68, 0.48), (0.73, 0.42), (0.7, 0.39), (0.63, 0.42))], BUTTER, soft=0.04)
    for x, y in ((-0.6, 0.685), (-0.42, 0.665), (-0.25, 0.65), (-0.15, 0.645), (0.05, 0.635), (0.34, 0.655), (0.515, 0.67), (0.655, 0.685)):
        F.fill(poly((x - 0.008, y - 0.03), (x + 0.008, y - 0.03), (x + 0.008, y + 0.025), (x - 0.008, y + 0.025)), OCHRE, ink=0.002, flat=True)


@flat("roofs", 1.3, 0.56, 400, (0, 0.5))
def cloud_a(F):
    puff(F, 0, 0.03, 1.0, 0.56, WHITE, "7382aa")


@flat("roofs", 0.9, 0.44, 400, (0, 0.4))
def cloud_b(F):
    puff(F, 0, 0.03, 0.64, 0.42, "e2d6cc", "6a7aa4")


@flat("roofs", 0.92, 1.5, 420, (0, 1.46))
def balloon(F):
    r = 0.42
    m = F.fill(blob((0, 1.46), (0.27, 1.38), (r, 1.10), (0.33, 0.78), (0.12, 0.52), (-0.12, 0.52), (-0.33, 0.78), (-r, 1.10), (-0.27, 1.38)), CREAM, soft=0.25)
    for i, w in enumerate((0.42, 0.25, 0.08)):
        for s in (-1, 1):
            a = [(0.0, 1.47), (w * s, 1.1), (w * 0.3 * s, 0.5)]
            b = [(0.0, 1.47), ((w - 0.09) * s, 1.1), ((w - 0.09) * 0.3 * s, 0.5)]
            F.fill(curve(a, False) + curve(b, False)[::-1], CORAL if i % 2 == 0 else TEAL, soft=0.05, ink=0.003, clip=m)
    F.fill(ell(0.2, 1.05, 0.25, 0.45), NIGHT, ink=0, flat=True, alpha=0.2, clip=m)
    F.fill(band([(-0.41, 1.02), (0, 0.93), (0.41, 1.02)], 0.09, 0.09), BUTTER, soft=0.02, clip=m, ink=0.004)
    F.fill([star(x, 0.985 - 0.045 * (1 - (x / 0.4) ** 2), 0.032) for x in (-0.3, -0.15, 0, 0.15, 0.3)], CORAL, ink=0, flat=True)
    for x in (-0.11, -0.04, 0.04, 0.11):
        F.line([(x, 0.53), (x * 0.95, 0.24)], 0.006, 0.006, cut=True)
    F.fill(blob((-0.055, 0.3), (0.0, 0.42), (0.055, 0.3), (0.06, 0.22), (-0.06, 0.22)), PLUM, soft=0.03)
    face(F, 0, 0.385, 0.062, 0.4)
    F.fill([ell(0, 0.425, 0.05, 0.05, a=0, b=180)], "2b2d3c", soft=0.02)
    F.fill(ell(0, 0.427, 0.078, 0.012), "2b2d3c", soft=0.01)
    basket = F.fill(blob((-0.13, 0.25), (0.13, 0.25), (0.105, 0.04), (-0.105, 0.04)), OCHRE, soft=0.05)
    scales(F, (-0.15, 0.03, 0.15, 0.25), basket, BROWN, 0.02)
    F.fill(band([(-0.135, 0.25), (0.135, 0.25)], 0.028, 0.028), BROWN, soft=0.01)


@flat("roofs", 0.62, 0.3, 480, (0, 0.12))
def goose(F):
    F.fill(blob((-0.18, 0.12), (-0.02, 0.17), (0.12, 0.155), (0.2, 0.19), (0.265, 0.215), (0.28, 0.19), (0.2, 0.15), (0.12, 0.10), (-0.04, 0.075)), WHITE, dark=DUSK, soft=0.05)
    F.fill(poly((0.275, 0.215), (0.31, 0.195), (0.275, 0.19)), BUTTER, ink=0.002, flat=True)
    F.fill(poly((-0.17, 0.12), (-0.28, 0.15), (-0.27, 0.10)), WHITE, dark=DUSK, soft=0.02)
    F.fill(ell(0.262, 0.207, 0.005), INK, ink=0, flat=True)


@flat("roofs", 0.3, 0.4, 480, (0, 0.03))
def goose_wing(F):
    F.fill(blob((-0.08, 0.03), (0.07, 0.03), (0.08, 0.16), (0.0, 0.3), (-0.1, 0.38), (-0.08, 0.2)), WHITE, dark=DUSK, soft=0.06)
    for i in range(4):
        F.line([(-0.05 + 0.03 * i, 0.05), (-0.055 + 0.026 * i, 0.18), (-0.085 + 0.024 * i, 0.33 - 0.04 * i)], 0.005, 0.003, color=DUSK)


# --- 4. The sea of stars

@flat("stars", 1.0, 1.0, 460, (0, 0.5))
def star_lady(F):
    """An evening star, with somebody in it."""
    F.fill(star(0, 0.5, 0.48, 0.5, 8, 22.5), OCHRE, soft=0.1, glow=0.35)
    F.fill(star(0, 0.5, 0.49, 0.42, 8), "f3cf72", soft=0.14, glow=0.6)
    F.fill([ell(0.10 * math.cos(a) * 1.7, 0.5 + 0.17 * math.sin(a), 0.055) for a in np.linspace(0, 5.7, 11)], CORAL, dark="6e2f33", soft=0.04, streak=0.2)
    face(F, 0, 0.48, 0.165, -0.3, "calm", "efc9a4", 0.7)
    F.fill(star(0, 0.655, 0.055, 0.4), "fff0b0", soft=0.02, glow=1)
    shine(F, ell(0, 0.48, 0.15, 0.17), 0.5)


@flat("stars", 0.8, 0.8, 460, (0, 0.4))
def star_boy(F):
    F.fill(star(0, 0.4, 0.38, 0.45, 5), "eaddb0", soft=0.14, glow=0.55)
    F.edge(star(0, 0.4, 0.31, 0.45, 5), 0.006, OCHRE)
    face(F, 0, 0.395, 0.125, 0.5, "smile", "eec39c", 0.3)
    F.fill([blob((0, 0.54), (-0.1, 0.5), (-0.105, 0.42), (-0.05, 0.485)), blob((0, 0.54), (0.1, 0.5), (0.105, 0.42), (0.05, 0.485))], BUTTER, soft=0.03)
    shine(F, ell(0, 0.395, 0.11, 0.13), 0.5)


@flat("stars", 1.7, 0.62, 380, (0.55, 0.3))
def comet(F):
    for i, (c, w) in enumerate(((DUSK, 0.24), (SEA, 0.16), (CREAM, 0.08))):
        F.fill(band([(0.55, 0.3), (0.1, 0.36 - 0.01 * i), (-0.35, 0.30), (-0.82 + 0.12 * i, 0.42)], w, 0.015), c, soft=0.06, glow=0.3 + 0.2 * i, ink=0.004 if i == 0 else 0.002)
    for k in range(5):
        y = 0.2 + 0.05 * k
        F.line([(0.35, y), (-0.1, y + 0.05), (-0.5 - 0.04 * k, y + 0.04)], 0.006, 0.002, color=WHITE, glow=0.6)
    F.fill(star(0.55, 0.3, 0.27, 0.62, 12), "f3cf72", soft=0.08, glow=0.8)
    face(F, 0.55, 0.3, 0.145, 0.7, "o", "f3dfa0", 0.1)
    shine(F, ell(0.55, 0.3, 0.13, 0.15), 0.7)


@flat("stars", 1.25, 0.95, 380)
def bear(F):
    """The Bear, as it is on star maps."""
    F.fill(blob((-0.5, 0.05), (-0.36, 0.05), (-0.34, 0.25), (-0.1, 0.30), (0.12, 0.27), (0.13, 0.05), (0.27, 0.05), (0.30, 0.36), (0.42, 0.47), (0.56, 0.50), (0.58, 0.58), (0.46, 0.68),
                (0.44, 0.76), (0.36, 0.71), (0.24, 0.66), (0.0, 0.67), (-0.3, 0.66), (-0.47, 0.52), (-0.6, 0.55), (-0.52, 0.42), (-0.53, 0.22)), "2f4c80", lite="6c8fc0", soft=0.14, streak=0.18, angle=60, glow=0.12)
    F.line([(0.38, 0.60), (0.40, 0.585)], 0.02, 0.012, color=WHITE, glow=1)
    F.fill(ell(0.57, 0.545, 0.02), INK, ink=0, flat=True)
    dots = [(-0.55, 0.52), (-0.40, 0.5), (-0.22, 0.52), (-0.18, 0.36), (0.1, 0.34), (0.16, 0.55), (0.42, 0.66), (-0.42, 0.12), (0.2, 0.1)]
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 2), (5, 6), (3, 7), (4, 8)):
        F.line([dots[a], dots[b]], 0.005, 0.005, color="e8d9a0", glow=0.8)
    F.fill([star(x, y, 0.045, 0.38, 6) for x, y in dots], "fff0b0", ink=0, flat=True, glow=1)


@flat("stars", 0.95, 0.6, 420, (0, 0.3))
def saturn(F):
    ring = lambda k: ell(0, 0.3, 0.45 * k, 0.12 * k, 16)
    F.fill(ring(1.0), OCHRE, soft=0.03, glow=0.4)
    F.fill(ring(0.82), CREAM, soft=0.02, glow=0.4, ink=0.003)
    F.fill(ring(0.7), NAVY, flat=True, ink=0.003)
    m = F.fill(ell(0, 0.3, 0.2), ROSE, soft=0.18, glow=0.35)
    for i in range(5):
        F.line([(-0.22, 0.17 + 0.05 * i), (0, 0.2 + 0.05 * i), (0.22, 0.28 + 0.05 * i)], 0.018, 0.012, color=[CORAL, CREAM][i % 2], clip=m, glow=0.3)
    F.fill(m * (F.mask(poly((-0.5, -0.06), (0.5, 0.23), (0.5, 0.44), (-0.5, 0.16)))) * F.mask(ring(1.0)) * (1 - F.mask(ring(0.7))), OCHRE, soft=0.03, glow=0.4, ink=0.003)
    F.line([(-0.06, 0.40), (-0.01, 0.385), (0.03, 0.40)], 0.006, 0.004)
    F.line([(0.07, 0.42), (0.11, 0.405), (0.15, 0.42)], 0.006, 0.004)


@flat("stars", 0.62, 0.95, 420)
def fisher(F):
    """Someone who fishes for stars from the end of a cloud."""
    F.fill(band([(0.04, 0.36), (0.18, 0.33), (0.2, 0.12)], 0.085, 0.06), NIGHT, soft=0.03)
    F.fill(blob((0.17, 0.05), (0.3, 0.04), (0.3, 0.09), (0.22, 0.13)), BROWN, soft=0.02)
    F.fill(blob((-0.12, 0.30), (0.1, 0.30), (0.09, 0.52), (0.05, 0.63), (-0.08, 0.63), (-0.13, 0.5)), CORAL, soft=0.08)
    face(F, 0.0, 0.73, 0.095, 0.6, "calm")
    F.fill([blob((-0.09, 0.72), (-0.05, 0.62), (0.05, 0.6), (0.09, 0.66), (0.03, 0.66), (-0.03, 0.68))], WHITE, dark=DUSK, soft=0.04)
    F.fill(blob((-0.13, 0.76), (0.0, 0.80), (0.14, 0.77), (0.09, 0.86), (0, 0.9), (-0.08, 0.86)), BUTTER, soft=0.04)
    F.fill(band([(0.02, 0.57), (0.14, 0.47), (0.22, 0.53)], 0.07, 0.055), CORAL, soft=0.03)
    hand(F, 0.235, 0.545, 0.02, turn=0)
    F.line([(0.2, 0.5), (0.26, 0.7), (0.3, 0.93)], 0.014, 0.006, color=OCHRE, cut=True)
    puff(F, 0.0, 0.0, 0.42, 0.32, "b9c3d8", "50689a")


# --- 5. The moon's surface

MOONROCK, MOONLITE = "a7a58c", "eee4ba"


@flat("ground", 3.85, 3.3, 230)
def moon_sky(F):
    sky(F, "10162c", "1c2c52", "36507c", 260, 0.9)
    F.fill(star(0.9, 2.55, 0.24, 0.22, 4), "fff0b0", ink=0, flat=True, glow=1)
    far = F.fill([(-1.93, 0), (-1.93, 0.9)] + curve([(-1.7, 1.0), (-1.45, 1.5), (-1.2, 1.08), (-0.9, 1.2), (-0.6, 1.72), (-0.3, 1.15), (0.1, 1.0), (0.5, 1.28), (0.8, 1.05), (1.2, 1.62), (1.5, 1.1), (1.93, 1.0)], False, 4) + [(1.93, 0)],
                 "6d7894", lite="b9bfb8", soft=0.2, streak=0.14, angle=25)
    for x, y in ((-1.45, 1.5), (-0.6, 1.72), (0.5, 1.28), (1.2, 1.62)):
        F.fill(poly((x, y), (x + 0.02, y - 0.4), (x + 0.12, y - 0.8), (x + 0.32, y - 0.5)), "414d74", ink=0, flat=True, alpha=0.7, clip=far, streak=0.14)
    near = F.fill(blob((-2.1, 0.62), (-1.2, 0.80), (-0.2, 0.68), (0.8, 0.82), (2.1, 0.66), (2.1, -0.2), (-2.1, -0.2)), MOONROCK, lite=MOONLITE, soft=0.2, streak=0.14, angle=80)
    for x, y, r in ((-1.4, 0.5, 0.26), (-0.55, 0.32, 0.2), (0.2, 0.55, 0.16), (0.95, 0.4, 0.3), (1.6, 0.62, 0.12), (-0.95, 0.66, 0.1), (1.45, 0.15, 0.22)):
        crater(F, x, y, r, MOONROCK, MOONLITE, near)


@flat("ground", 2.2, 3.3, 260)
def moon_end(F):
    """A valley of the moon, with a town in it."""
    sky(F, "10162c", "1c2c52", "3a5580", 130, 1.2)
    F.fill(ell(-0.45, 2.35, 0.19), "7fb0ae", soft=0.14, glow=0.35)
    F.fill(blob((-0.55, 2.42), (-0.42, 2.47), (-0.36, 2.36), (-0.46, 2.28), (-0.52, 2.33)), "8d9a5c", ink=0, flat=True, glow=0.3)
    F.fill([(-1.1, 0), (-1.1, 1.75), (-0.8, 2.0), (-0.62, 1.6), (-0.4, 1.3), (-0.1, 1.05), (0.25, 1.3), (0.5, 1.75), (0.72, 2.15), (0.95, 1.8), (1.1, 1.9), (1.1, 0)], "59658a", lite="a9b2b4", soft=0.2, streak=0.16, angle=25)
    for i, (x, w, h) in enumerate(((-0.34, 0.16, 0.42), (-0.16, 0.13, 0.62), (0.02, 0.18, 0.8), (0.2, 0.13, 0.5), (0.36, 0.15, 0.36))): # Domes and minarets
        c = [ROSE, CREAM, BUTTER, SEA, ROSE][i]
        F.fill(poly((x - w / 2, 0.85), (x + w / 2, 0.85), (x + w / 2, 0.85 + h * 0.6), (x - w / 2, 0.85 + h * 0.6)), blend(c, DUSK, 0.3), soft=0.05)
        F.fill(blob((x - w * 0.55, 0.85 + h * 0.6), (x + w * 0.55, 0.85 + h * 0.6), (x + w * 0.5, 0.85 + h * 0.75), (x, 0.85 + h * 1.05), (x - w * 0.5, 0.85 + h * 0.75)), c, soft=0.05)
        F.fill([ell(x + dx, 0.93 + 0.1 * k, 0.014, 0.024) for k in range(int(h * 5)) for dx in (-w * 0.22, w * 0.22)], "ffd873", ink=0.002, flat=True, glow=1)
    near = F.fill(blob((-1.3, 0.95), (-0.6, 1.0), (0.0, 0.82), (0.6, 0.95), (1.3, 1.02), (1.3, -0.2), (-1.3, -0.2)), MOONROCK, lite=MOONLITE, soft=0.2, streak=0.14, angle=80)
    F.fill(curve([(-0.02, 0.86), (0.1, 0.7), (-0.15, 0.45), (0.1, 0.0)], False) + curve([(0.42, 0.0), (0.12, 0.45), (0.22, 0.7), (0.04, 0.86)], False), MOONLITE, ink=0, flat=True, clip=near)
    for x, y, r in ((-0.7, 0.6, 0.2), (0.65, 0.5, 0.24), (-0.45, 0.25, 0.14), (0.8, 0.82, 0.1)):
        crater(F, x, y, r, MOONROCK, MOONLITE, near)


@flat("ground", 2.3, 1.0, 340)
def crags_a(F):
    crags(F, [(-0.95, 0.62), (-0.7, 0.95), (-0.42, 0.55), (-0.1, 0.42), (0.2, 0.36), (0.55, 0.5), (0.8, 0.82), (1.02, 0.45)], MOONROCK, MOONLITE, 8)


@flat("ground", 1.7, 0.62, 340)
def crags_b(F):
    crags(F, [(-0.65, 0.34), (-0.4, 0.55), (-0.1, 0.3), (0.3, 0.27), (0.6, 0.45)], blend(MOONROCK, NIGHT, 0.2), MOONLITE, 5)


@flat("ground", 0.86, 1.05, 420)
def mushroom_a(F):
    mushroom(F, 0, 1.02, 0.82, CORAL)


@flat("ground", 0.95, 0.72, 420)
def mushroom_b(F):
    mushroom(F, 0.26, 0.42, 0.34, "8a5a7c", 0.02)
    mushroom(F, -0.14, 0.70, 0.54, SEA, -0.04)


@flat("ground", 0.56, 1.1, 460)
def moon_man(F):
    moon_person(F, robe=TEAL, look=-0.4, mood="smile", h=1.0)


@flat("ground", 0.56, 1.1, 460)
def moon_woman(F):
    moon_person(F, robe=PLUM, look=0.4, mood="calm", h=1.0, arms=False)


@flat("ground", 0.86, 0.62, 460, (-0.35, 0.05))
def arm_parasol(F):
    """An arm, and the parasol it lifts."""
    F.fill(band([(-0.35, 0.05), (-0.24, 0.1), (-0.16, 0.18)], 0.075, 0.065), PLUM, soft=0.03)
    F.line([(-0.18, 0.12), (0.1, 0.44)], 0.014, 0.012, color=BROWN, cut=True)
    hand(F, -0.145, 0.20, 0.024, MOONSKIN, turn=20)
    F.turn = (0.12, 0.42, -35, 1.0)
    m = F.fill([(0.3 * math.cos(math.radians(a)), 0.2 * math.sin(math.radians(a))) for a in range(0, 181, 10)] + [(-0.2, 0.03), (-0.1, 0), (0, 0.03), (0.1, 0.0), (0.2, 0.03)], CREAM, soft=0.08)
    for x in (-0.2, 0.0, 0.2):
        F.fill(curve([(0, 0.2), (x - 0.04, 0.12), (x * 1.2 - 0.05, 0.0)], False) + curve([(x * 1.2 + 0.05, 0.0), (x + 0.04, 0.12), (0, 0.2)], False), CORAL, soft=0.02, ink=0.003, clip=m)
    F.fill(ell(0, 0.205, 0.018), BUTTER, ink=0.003, flat=True)
    F.turn = None


@flat("ground", 0.26, 0.44, 460, (0.0, 0.05))
def arm_moon(F):
    F.fill(band([(0, 0.05), (0.03, 0.17), (0.02, 0.3)], 0.075, 0.09), TEAL, soft=0.03)
    hand(F, 0.02, 0.345, 0.026, MOONSKIN, turn=0)


# --- 6. The Moon Queen's tea

@flat("queen", 3.85, 3.3, 230)
def hall(F):
    whole = sky(F, "221c3c", "3c2f58", "5d4468", 90, 1.4)
    for i in range(4): # Arches onto the night, with drapes between
        x = -1.45 + 0.97 * i
        F.fill([(x - 0.33, 0.7), (x + 0.33, 0.7), (x + 0.33, 2.05)] + [(x + 0.33 * math.cos(math.radians(a)), 2.05 + 0.42 * math.sin(math.radians(a))) for a in range(0, 181, 12)] + [(x - 0.33, 2.05)], "16233f", fade="34568a", flat=True, ink=0.01, streak=0.1)
        F.dots(16, (x - 0.3, 1.2, x + 0.3, 2.4), "fbe9b4", r=(0.005, 0.011), glow=1)
        F.edge([(x - 0.37, 0.7), (x + 0.37, 0.7), (x + 0.37, 2.05)] + [(x + 0.37 * math.cos(math.radians(a)), 2.05 + 0.47 * math.sin(math.radians(a))) for a in range(0, 181, 12)] + [(x - 0.37, 2.05)], 0.016, BUTTER)
    for i in range(5):
        x = -1.93 + 0.97 * i
        for s in (-1, 1):
            m = F.fill(blob((x, 3.3), (x + 0.42 * s, 3.3), (x + 0.38 * s, 2.7), (x + 0.12 * s, 1.75), (x + 0.16 * s, 1.0), (x + 0.18 * s, 0.62), (x, 0.62)), "8c3a48", dark="431c34", lite="d0785c", soft=0.12, streak=0.2, angle=8)
            for k in range(3):
                F.line([(x + 0.10 * (k + 1) * s, 3.2), (x + 0.075 * (k + 1) * s, 2.5), (x + 0.03 * (k + 1) * s, 1.8), (x + 0.05 * (k + 1) * s, 0.7)], 0.012, 0.008, color="431c34", clip=m)
        F.fill(blob((x - 0.14, 1.70), (x + 0.14, 1.70), (x + 0.12, 1.82), (x - 0.12, 1.82)), BUTTER, soft=0.04)
    floor = F.fill(poly((-1.93, 0), (1.93, 0), (1.93, 0.66), (-1.93, 0.66)), "5d5468", soft=0.05, ink=0.006)
    for i in range(-14, 15): # A checkered floor going away
        F.line([(i * 0.17, 0.66), (i * 0.52, 0.0)], 0.007, 0.012, color=NAVY, clip=floor)
    ys = [0.0, 0.2, 0.36, 0.48, 0.58, 0.66]
    for r in range(5):
        F.line([(-1.93, ys[r]), (1.93, ys[r])], 0.008, 0.008, color=NAVY, clip=floor)
        for i in range(-14, 14):
            if (i + r) % 2 == 0:
                a = lambda k, y: k * (0.17 + (0.52 - 0.17) * (0.66 - y) / 0.66)
                F.fill(poly((a(i, ys[r]), ys[r]), (a(i + 1, ys[r]), ys[r]), (a(i + 1, ys[r + 1]), ys[r + 1]), (a(i, ys[r + 1]), ys[r + 1])), CREAM, ink=0, flat=True, clip=floor, alpha=0.8)


@flat("queen", 1.15, 1.95, 420)
def queen(F):
    """The Moon Queen on her throne. It is always her birthday."""
    F.fill([(0.42 * math.cos(math.radians(a)), 1.38 + 0.42 * math.sin(math.radians(a))) for a in range(-20, 201, 10)] + [(-0.4, 0), (0.4, 0)], "4c3a6c", soft=0.12)
    for i in range(9): # The throne's rays
        a = math.radians(-10 + 25 * i)
        F.fill(poly((0.40 * math.cos(a - 0.09), 1.38 + 0.40 * math.sin(a - 0.09)), (0.40 * math.cos(a + 0.09), 1.38 + 0.40 * math.sin(a + 0.09)), (0.555 * math.cos(a), 1.38 + 0.555 * math.sin(a))), BUTTER, soft=0.03, glow=0.45)
    F.fill(blob((-0.17, 0.98), (0.17, 0.98), (0.21, 0.72), (0.38, 0.35), (0.50, 0.03), (0, 0.0), (-0.50, 0.03), (-0.38, 0.35), (-0.21, 0.72)), "cfd4d8", dark="5a6390", lite=WHITE, soft=0.16, streak=0.14)
    for i in range(-3, 4):
        F.line([(0.03 * i, 0.7), (0.09 * i, 0.38), (0.13 * i, 0.04)], 0.009, 0.005, color="6d77a0")
    for x, y in ((-0.3, 0.2), (-0.12, 0.33), (0.1, 0.18), (0.27, 0.32), (-0.02, 0.1), (-0.4, 0.08), (0.4, 0.1), (0.02, 0.5), (-0.17, 0.52), (0.18, 0.52)):
        F.fill(star(x, y, 0.035, 0.4), "f3cf72", ink=0, flat=True, glow=0.9)
    F.fill(blob((-0.16, 0.98), (0, 0.93), (0.16, 0.98), (0.13, 0.76), (0, 0.68), (-0.13, 0.76)), PLUM, soft=0.08)
    F.fill(band([(-0.17, 0.95), (-0.27, 0.8), (-0.17, 0.67), (0.0, 0.66)], 0.09, 0.06), "cfd4d8", dark="5a6390", soft=0.05)
    hand(F, 0.02, 0.665, 0.026, MOONSKIN, turn=-60)
    F.fill([poly((0.055 * i - 0.03, 1.0), (0.055 * i + 0.03, 1.0), (0.075 * i, 1.12 + 0.05 * abs(i) * 0.6)) for i in (-4, -3, -2, 2, 3, 4)], WHITE, dark=DUSK, soft=0.03, ink=0.003)
    F.fill([ell(0.15 * s, 1.26, 0.085, 0.15) for s in (-1, 1)] + [ell(0, 1.4, 0.15, 0.09)], WHITE, dark="7a86a8", soft=0.08, streak=0.2)
    face(F, 0, 1.24, 0.175, -0.35, "calm", MOONSKIN, 0.55)
    F.fill([ell(0.09, 1.31, 0.013), ell(-0.09, 1.155, 0.01)], blend(MOONSKIN, NIGHT, 0.25), ink=0.002, flat=True)
    crown = [(-0.15, 1.40), (0.15, 1.40), (0.2, 1.56), (0.09, 1.49), (0.0, 1.66), (-0.09, 1.49), (-0.2, 1.56)]
    F.fill(crown, "f0c860", soft=0.05, glow=0.5)
    F.fill([ell(x, y, 0.017) for x, y in ((-0.2, 1.57), (0, 1.67), (0.2, 1.57))], CORAL, ink=0.003, flat=True, glow=0.4)
    F.fill([(0.075 * math.sin(math.radians(a)), 1.79 - 0.075 * math.cos(math.radians(a))) for a in range(-130, 131, 13)] + [(0.062 * math.sin(math.radians(a)), 1.815 - 0.06 * math.cos(math.radians(a))) for a in range(115, -116, -14)], "fff0b0", soft=0.02, glow=1, ink=0.003)


@flat("queen", 0.5, 0.42, 460, (0.2, 0.1))
def queen_arm(F):
    """Her cup arm, which bends at the shoulder."""
    F.fill(band([(0.2, 0.1), (0.08, 0.06), (-0.07, 0.16)], 0.09, 0.065), "cfd4d8", dark="5a6390", soft=0.05)
    F.fill(ell(-0.07, 0.165, 0.045, 0.03, 30), BUTTER, soft=0.02, ink=0.003)
    hand(F, -0.10, 0.20, 0.026, MOONSKIN, turn=40)
    F.fill(blob((-0.2, 0.30), (-0.08, 0.30), (-0.095, 0.22), (-0.14, 0.205), (-0.185, 0.22)), WHITE, dark=DUSK, soft=0.03)
    F.fill(ell(-0.14, 0.30, 0.06, 0.012), "8a5a34", ink=0.003, flat=True)
    F.fill(ell(-0.14, 0.255, 0.018), CORAL, ink=0, flat=True)


@flat("queen", 1.62, 1.02, 420)
def tea_table(F):
    cloth = F.fill(blob((-0.74, 0.62), (0.74, 0.62), (0.78, 0.35), (0.72, 0.05), (0.42, 0.10), (0.14, 0.04), (-0.14, 0.10), (-0.44, 0.04), (-0.72, 0.09), (-0.78, 0.35)), WHITE, dark="8790b0", soft=0.10, streak=0.12)
    for x in (-0.6, -0.42, -0.2, 0.04, 0.26, 0.5, 0.66):
        F.line([(x * 0.94, 0.58), (x, 0.35), (x * 1.04, 0.08)], 0.008, 0.012, color="8790b0", clip=cloth)
    for i in range(14):
        F.fill(star(-0.7 + 0.108 * i, 0.155 + 0.02 * (i % 2), 0.028, 0.4), CORAL, ink=0, flat=True, clip=cloth)
    F.fill(ell(0, 0.62, 0.77, 0.075), WHITE, dark="8790b0", soft=0.04)
    for x, y in ((-0.55, 0.635), (0.56, 0.635), (0.3, 0.60)): # Cups
        F.fill(ell(x, y, 0.08, 0.018), CREAM, soft=0.01, ink=0.003)
        F.fill(blob((x - 0.05, y + 0.065), (x + 0.05, y + 0.065), (x + 0.03, y + 0.008), (x - 0.03, y + 0.008)), SEA, soft=0.02, ink=0.003)
        F.fill(ell(x, y + 0.065, 0.05, 0.011), "8a5a34", ink=0.003, flat=True)
    F.fill(poly((-0.2, 0.62), (0.2, 0.62), (0.19, 0.645), (-0.19, 0.645)), OCHRE, soft=0.01) # The cake
    for k, (w, y, c) in enumerate(((0.16, 0.645, ROSE), (0.12, 0.745, CREAM), (0.075, 0.835, ROSE))):
        F.fill(poly((-w, y), (w, y), (w, y + 0.1), (-w, y + 0.1)), c, soft=0.04)
        F.fill([ell(-w + 2 * w * (i + 0.5) / (6 - k), y + 0.092, w / (6 - k), 0.022) for i in range(6 - k)], WHITE, soft=0.02, ink=0.003)
    F.fill(band([(0, 0.93), (0, 0.985)], 0.012, 0.012), CORAL, ink=0.002)
    F.fill(blob((0, 1.015), (0.012, 0.99), (0, 0.98), (-0.012, 0.99)), "ffe28a", ink=0, flat=True, glow=1)
    F.fill(poly((0.50, 0.70), (0.67, 0.70), (0.67, 0.80), (0.50, 0.80)), CREAM, soft=0.01, ink=0.003) # A place card
    for i in range(3):
        F.line([(0.53, 0.775 - 0.025 * i), (0.64 - 0.02 * i, 0.777 - 0.025 * i)], 0.005, 0.003, color=NIGHT)
    F.fill(poly((-0.42, 0.70), (-0.30, 0.70), (-0.31, 0.655), (-0.41, 0.655)), BUTTER, ink=0.003, soft=0.01)


@flat("queen", 0.42, 0.36, 460, (0.0, 0.06))
def teapot(F):
    F.fill(band([(0.11, 0.12), (0.17, 0.16), (0.19, 0.25)], 0.05, 0.025), SEA, soft=0.02)
    F.edge(ell(-0.13, 0.16, 0.055, 0.065), 0.013, SEA)
    F.fill(blob((-0.12, 0.08), (0, 0.045), (0.12, 0.08), (0.13, 0.17), (0.06, 0.24), (-0.06, 0.24), (-0.13, 0.17)), SEA, soft=0.10)
    F.fill(ell(0, 0.24, 0.065, 0.018), CREAM, soft=0.01, ink=0.003)
    F.fill(ell(0, 0.275, 0.022), CORAL, soft=0.02, ink=0.003)
    F.fill([(0.05 * math.sin(math.radians(a)), 0.15 - 0.05 * math.cos(math.radians(a))) for a in range(-130, 131, 20)] + [(0.04 * math.sin(math.radians(a)), 0.17 - 0.04 * math.cos(math.radians(a))) for a in range(110, -111, -20)], "f6dc8a", ink=0, flat=True, glow=0.4)


@flat("queen", 0.56, 1.05, 460)
def guest_owl(F):
    """An owl in evening dress."""
    F.fill([blob((-0.09 + 0.0, 0.0), (-0.03, 0.0), (-0.04, 0.08), (-0.09, 0.08)), blob((0.03, 0.0), (0.09, 0.0), (0.09, 0.08), (0.04, 0.08))], OCHRE, soft=0.02)
    F.fill(blob((-0.17, 0.62), (0.17, 0.62), (0.235, 0.35), (0.15, 0.06), (-0.15, 0.06), (-0.235, 0.35)), "2b2d3c", soft=0.12)
    vest = F.fill(blob((-0.08, 0.62), (0.08, 0.62), (0.09, 0.3), (0, 0.16), (-0.09, 0.3)), WHITE, soft=0.05)
    F.fill([ell(0, 0.5 - 0.08 * i, 0.011) for i in range(3)], BUTTER, ink=0.002, flat=True)
    F.fill(blob((-0.18, 0.93), (-0.19, 1.02), (-0.1, 0.96), (0.1, 0.96), (0.19, 1.02), (0.18, 0.93), (0.2, 0.75), (0.11, 0.62), (-0.11, 0.62), (-0.2, 0.75)), "8a6a4a", soft=0.10, streak=0.18)
    F.fill([ell(0.085 * s, 0.81, 0.088) for s in (-1, 1)], CREAM, soft=0.04, ink=0.003)
    for s in (-1, 1):
        F.fill(ell(0.082 * s, 0.81, 0.05), "f3c14e", ink=0.004, flat=True, glow=0.6)
        F.fill(ell(0.075 * s, 0.808, 0.026), INK, ink=0, flat=True)
        F.fill(ell(0.068 * s, 0.818, 0.008), WHITE, ink=0, flat=True)
    F.fill(poly((-0.022, 0.78), (0.022, 0.78), (0, 0.72)), OCHRE, soft=0.01, ink=0.003)
    F.fill([poly((0, 0.625), (0.075 * s, 0.665), (0.075 * s, 0.585)) for s in (-1, 1)], CORAL, soft=0.02, ink=0.003)


@flat("queen", 0.56, 1.1, 460)
def guest_man(F):
    moon_person(F, robe="a24b3e", look=0.5, mood="smile", arms=True)


@flat("queen", 0.5, 0.95, 460)
def small_chair(F):
    """A child's chair, pulled out a little."""
    F.fill([band([(0.15 * s, 0.4), (0.17 * s, 0.0)], 0.04, 0.03) for s in (-1, 1)], "5f8f88", soft=0.02)
    F.fill([band([(0.13 * s, 0.42), (0.135 * s, 0.86)], 0.04, 0.035) for s in (-1, 1)], SEA, soft=0.02)
    F.fill([band([(-0.13, y), (0, y + 0.015), (0.13, y)], 0.045, 0.045) for y in (0.58, 0.70, 0.83)], SEA, soft=0.02)
    F.fill([ell(0.135 * s, 0.885, 0.026) for s in (-1, 1)], BUTTER, soft=0.02, ink=0.003)
    F.fill(blob((-0.18, 0.40), (0.18, 0.40), (0.16, 0.48), (-0.16, 0.48)), CORAL, soft=0.04)
    F.fill(band([(-0.18, 0.40), (0.18, 0.40)], 0.035, 0.035), SEA, soft=0.02)
    F.fill(star(0, 0.765, 0.04), "f3cf72", ink=0.003, flat=True, glow=0.6)


@flat("queen", 0.42, 0.62, 420, (0, 0.6))
def star_lamp(F):
    F.line([(0, 0.62), (0, 0.4)], 0.01, 0.01, cut=True)
    F.fill(star(0, 0.24, 0.2, 0.45, 6), "ffd97a", soft=0.06, glow=1)
    F.fill(star(0, 0.24, 0.1, 0.5, 6), "fff3c0", ink=0, flat=True, glow=1)
    F.edge(star(0, 0.24, 0.17, 0.45, 6), 0.004, OCHRE)


# --- 7. The earth rising, 8. Home by dawn

@flat("dawn", 2.6, 3.3, 230)
def earth_sky(F):
    sky(F, "0f152a", "1a294d", "2f4a78", 240, 0.6)
    for i in range(4):
        F.fill(ell(0, 1.75, 1.16 - 0.1 * i), blend("2a4675", "7fb0ae", 0.12 * i), ink=0, flat=True, alpha=0.35, streak=0.1, glow=0.06)
    F.fill(star(-0.95, 2.8, 0.15, 0.22, 4), "fff0b0", ink=0, flat=True, glow=1)


@flat("dawn", 1.7, 1.7, 420, (0, 0.85))
def earth(F):
    """The earth, asleep."""
    ball = ell(0, 0.85, 0.82)
    m = F.fill(ball, "4d93a0", dark="1d3c66", lite="a8d4c0", soft=0.7, streak=0.12, angle=70, glow=0.3)
    land = [blob((-0.62, 1.25), (-0.4, 1.42), (-0.15, 1.38), (-0.22, 1.2), (-0.34, 1.1), (-0.3, 0.98), (-0.42, 0.95), (-0.55, 1.05)),
            blob((-0.4, 0.62), (-0.24, 0.66), (-0.16, 0.5), (-0.24, 0.3), (-0.32, 0.12), (-0.38, 0.35)),
            blob((0.1, 1.45), (0.3, 1.52), (0.5, 1.4), (0.64, 1.2), (0.5, 1.08), (0.36, 1.14), (0.24, 1.24), (0.12, 1.28)),
            blob((0.34, 0.86), (0.56, 0.92), (0.68, 0.74), (0.56, 0.5), (0.46, 0.28), (0.38, 0.45), (0.32, 0.66))]
    F.fill(land, "93a05c", dark="4b5a42", lite="dcc88a", soft=0.08, clip=m, glow=0.25, ink=0.006)
    for y, a, b in ((1.32, -0.3, 0.2), (0.38, -0.1, 0.5), (0.7, -0.75, -0.2), (1.02, 0.45, 0.8), (0.2, -0.4, 0.1)):
        F.fill(blob((a, y), ((a + b) / 2, y + 0.05), (b, y + 0.01), ((a + b) / 2, y - 0.025)), WHITE, ink=0, flat=True, clip=m, alpha=0.8, glow=0.4)
    for s in (-1, 1): # Shut eyes
        F.line([(0.12 * s, 0.93), (0.22 * s, 0.87), (0.33 * s, 0.93)], 0.018, 0.012, clip=m)
        for k in range(4):
            x = 0.145 + 0.05 * k
            F.line([(x * s, 0.90 - 0.02 * math.sin(k)), ((x + 0.012) * s, 0.855)], 0.009, 0.004, clip=m)
        F.fill(ell(0.33 * s, 0.74, 0.12, 0.09), ROSE, ink=0, flat=True, alpha=0.6, clip=m, glow=0.2)
        F.line([(0.11 * s, 1.04), (0.22 * s, 1.09), (0.34 * s, 1.05)], 0.02, 0.008, clip=m)
    F.line([(0.0, 0.9), (0.045, 0.77), (-0.025, 0.755)], 0.010, 0.016, clip=m)
    F.fill(blob((-0.12, 0.62), (-0.04, 0.645), (0, 0.63), (0.04, 0.645), (0.12, 0.62), (0, 0.565)), CORAL, ink=0.004, flat=True, clip=m)
    F.edge(ball, 0.012)


@flat("dawn", 1.7, 0.7, 380)
def ridge(F):
    """The edge of the moon, near and dark, for the earth to come up behind."""
    crags(F, [(-0.75, 0.3), (-0.5, 0.42), (-0.15, 0.27), (0.2, 0.33), (0.45, 0.60), (0.7, 0.36)], "6f7896", "d9d8c0", 6)


@flat("dawn", 3.0, 3.3, 230)
def dawn_sky(F):
    F.fill(poly((-1.5, 1.4), (1.5, 1.4), (1.5, 3.3), (-1.5, 3.3)), "5a7698", fade="e8a988", flat=True, ink=0, streak=0.12, angle=86)
    F.fill(poly((-1.5, 0.8), (1.5, 0.8), (1.5, 1.42), (-1.5, 1.42)), "e8a988", fade="f5d38a", flat=True, ink=0, streak=0.12, angle=86, glow=0.25)
    for i in range(15): # Rays
        a = math.radians(6 + 12 * i)
        F.fill(poly((0.12, 0.95), (0.12 + 3 * math.cos(a), 0.95 + 3 * math.sin(a)), (0.12 + 3 * math.cos(a + 0.09), 0.95 + 3 * math.sin(a + 0.09))), "ffe3a0", ink=0, flat=True, alpha=0.28, streak=0.08, glow=0.2)
    F.fill(ell(0.12, 0.98, 0.52), "f7c45c", lite="fff0c0", soft=0.4, glow=0.8)
    for y, x, w in ((1.95, -0.8, 1.2), (2.4, 0.7, 1.4), (1.45, 0.95, 1.0), (2.85, -0.5, 1.5)):
        puff(F, x, y, w, 0.3, "f3cdb0", "b87a80")
    sea = F.fill(poly((-1.5, 0), (1.5, 0), (1.5, 0.98), (-1.5, 0.98)), "a9b8a8", fade="3f7f8c", flat=True, ink=0.006, streak=0.16, angle=88)
    for i in range(46):
        y = 0.95 - 0.94 * (i / 46) ** 1.1
        F.fill(ell(0.12 + rng.uniform(-0.1, 0.1), y, (0.1 + 0.4 * (1 - y)) * rng.uniform(0.5, 1.1), 0.012), "ffdc8c", ink=0, flat=True, clip=sea, glow=0.6)
    for _ in range(60):
        x, y = rng.uniform(-1.4, 1.4), rng.uniform(0.05, 0.92)
        F.line([(x - 0.12, y), (x, y + 0.01), (x + 0.12, y)], 0.006, 0.003, color="dfe0c0", clip=sea)


@flat("dawn", 1.45, 3.3, 230)
def dawn_end(F):
    F.fill(poly((-0.73, 1.4), (0.73, 1.4), (0.73, 3.3), (-0.73, 3.3)), "5a7698", fade="e8a988", flat=True, ink=0, streak=0.12, angle=86)
    F.fill(poly((-0.73, 0.8), (0.73, 0.8), (0.73, 1.42), (-0.73, 1.42)), "e8a988", fade="f5d38a", flat=True, ink=0, streak=0.12, angle=86, glow=0.25)
    puff(F, 0.1, 2.3, 1.1, 0.32, "f3cdb0", "b87a80")
    puff(F, -0.25, 1.6, 0.8, 0.24, "f7d8b4", "c08a84")
    F.fill(poly((-0.73, 0), (0.73, 0), (0.73, 0.98), (-0.73, 0.98)), "a9b8a8", fade="3f7f8c", flat=True, ink=0.006, streak=0.16, angle=88)
    for i in range(7): # The end of the pier, far off
        F.fill(band([(-0.7 + 0.13 * i, 1.1), (-0.7 + 0.13 * i, 0.92)], 0.02, 0.02), "4a5570", ink=0, flat=True)
    F.fill(poly((-0.73, 1.08), (0.16, 1.08), (0.16, 1.12), (-0.73, 1.12)), "4a5570", ink=0.003, flat=True)
    F.fill(poly((-0.2, 1.12), (0.08, 1.12), (0.08, 1.24), (-0.06, 1.33), (-0.2, 1.24)), "5b6480", ink=0.003, soft=0.02)


@flat("dawn", 2.42, 1.4, 420)
def crowd_gone(F):
    """The same people, waiting at the same rail. One place was never painted."""
    crowd_at(F, faces=False)
    rail_of(F)


@flat("dawn", 0.66, 0.26, 460, (0, 0.13))
def gull(F):
    F.fill(blob((0, 0.10), (0.1, 0.17), (0.2, 0.22), (0.32, 0.19), (0.2, 0.17), (0.09, 0.09), (0.03, 0.045), (-0.03, 0.045), (-0.09, 0.09), (-0.2, 0.17), (-0.32, 0.19), (-0.2, 0.22), (-0.1, 0.17)), WHITE, dark=DUSK, soft=0.03)
    F.fill(poly((-0.012, 0.05), (0.012, 0.05), (0, 0.025)), BUTTER, ink=0.002, flat=True)
    F.fill([poly((0.24 * s, 0.215), (0.32 * s, 0.19), (0.25 * s, 0.185)) for s in (-1, 1)], "3a3c50", ink=0, flat=True)


@flat("dawn", 2.0, 0.44, 400, (0, 0.42))
def banner(F):
    m = F.fill(curve([(-0.98, 0.40), (0, 0.33), (0.98, 0.40)], False) + curve([(0.98, 0.12), (0, 0.04), (-0.98, 0.12)], False), CREAM, soft=0.06)
    F.edge(curve([(-0.95, 0.375), (0, 0.305), (0.95, 0.375)], False) + curve([(0.95, 0.145), (0, 0.065), (-0.95, 0.145)], False), 0.006, CORAL)
    from PIL import ImageFont
    font = ImageFont.truetype(str(ROOT / "art/fonts/sign.ttf"), int(0.27 * F.px))
    layer = Image.new("L", (F.w, F.h))
    draw = ImageDraw.Draw(layer)
    text, x = "HOME AGAIN", 0
    wide = draw.textlength(text, font=font)
    for i, letter in enumerate(text):
        at = (-wide / 2 + x) / F.px
        sag = 0.075 * (at / 0.98) ** 2
        draw.text(((at + F.width / 2) * F.px, (F.height - (0.335 + sag)) * F.px), letter, font=font, fill=255)
        x += draw.textlength(letter, font=font)
    F.fill(np.asarray(layer, np.float32) / 255, CORAL, soft=0.02, ink=0.003, cut=False)


# --- The front

MOUTH = [(-0.60, -1.8), (-0.62, -1.25), (-0.53, -0.72), (-0.32, -0.40), (0, -0.29), (0.32, -0.40), (0.53, -0.72), (0.62, -1.25), (0.60, -1.8)] # From the moon's middle


def relief(x, y):
    """How far the moon's face stands out at a point, in meters. Its rim is 1.75 from the middle."""
    g = lambda a, b, ra, rb, turn=0.0: np.exp(-((((x - a) * math.cos(turn) + (y - b) * math.sin(turn)) / ra) ** 2 + (((y - b) * math.cos(turn) - (x - a) * math.sin(turn)) / rb) ** 2))
    r = np.sqrt(x * x + y * y)
    h = 0.20 * np.sqrt(np.clip(1 - (r / 1.76) ** 2, 0, 1))
    h += 0.20 * g(0, 0.05, 0.17, 0.17) + 0.13 * g(0, 0.32, 0.12, 0.34) + 0.05 * (g(-0.16, -0.0, 0.1, 0.09) + g(0.16, -0.0, 0.1, 0.09)) # Nose
    h += 0.10 * (g(-0.92, -0.32, 0.36, 0.34) + g(0.92, -0.32, 0.36, 0.34)) # Cheeks
    h += 0.07 * (g(-0.62, 0.98, 0.36, 0.13, 0.12) + g(0.62, 0.98, 0.36, 0.13, -0.12)) # Brows
    h -= 0.07 * (g(-0.60, 0.62, 0.32, 0.2) + g(0.60, 0.62, 0.32, 0.2))
    h += 0.075 * (g(-0.60, 0.60, 0.2, 0.15) + g(0.60, 0.60, 0.2, 0.15)) # Eyes
    lip = np.min([np.hypot(x - a, y - b) for a, b in curve(MOUTH, False)], axis=0)
    h += 0.10 * np.exp(-(lip / 0.11) ** 2)
    return h


@flat("front", 3.56, 3.56, 300, (0, 1.78))
def moon_face(F):
    F.turn = (0, 1.78)
    paper = "eeddaa"
    m = F.fill(ell(0, 0, 1.76), paper, dark="8f8a80", soft=0.9, streak=0.10, angle=20, ink=0.012)
    for x, y, r in ((-1.15, 0.85, 0.2), (1.25, 0.55, 0.15), (0.95, 1.2, 0.12), (-0.25, 1.38, 0.17), (-1.42, 0.15, 0.11), (1.4, -0.65, 0.13), (-1.2, -0.95, 0.16), (0.35, 1.5, 0.08), (-0.9, 1.3, 0.09)):
        F.fill(ell(x, y, r, r * 0.9), blend(paper, OCHRE, 0.35), light=-1, soft=r, ink=0.006, clip=m)
    for s in (-1, 1):
        F.fill(ell(0.94 * s, -0.33, 0.40, 0.36), "d98a72", ink=0, flat=True, alpha=0.35)
        F.fill(ell(0.94 * s, -0.33, 0.27, 0.24), "cf6d58", ink=0, flat=True, alpha=0.4)
        socket = blob((0.24 * s, 0.56), (0.42 * s, 0.76), (0.66 * s, 0.84), (0.92 * s, 0.70), (0.98 * s, 0.54), (0.62 * s, 0.40))
        F.fill(socket, "a88672", light=-0.7, soft=0.15, ink=0, alpha=0.65)
        eye = blob((0.30 * s, 0.55), (0.46 * s, 0.70), (0.64 * s, 0.74), (0.84 * s, 0.66), (0.92 * s, 0.54), (0.62 * s, 0.44))
        F.fill(eye, WHITE, soft=0.08, ink=0.010)
        iris = ell(0.60 * s - 0.05, 0.565, 0.125)
        e = F.mask(eye)
        F.fill(iris, "3f7f93", soft=0.08, clip=e, ink=0.007)
        F.fill(ell(0.60 * s - 0.05, 0.56, 0.06), INK, ink=0, flat=True, clip=e)
        F.fill(ell(0.60 * s - 0.09, 0.61, 0.028), WHITE, ink=0, flat=True, clip=e)
        lid = blob((0.27 * s, 0.56), (0.45 * s, 0.78), (0.65 * s, 0.82), (0.88 * s, 0.72), (0.95 * s, 0.55), (0.80 * s, 0.63), (0.62 * s, 0.665), (0.44 * s, 0.63))
        F.fill(lid, "c99a7c", soft=0.06, ink=0.007)
        for k in range(6):
            t = k / 5
            x, y = 0.36 + 0.54 * t, 0.60 + 0.07 * math.sin(math.pi * t)
            F.line([(x * s, y), ((x + 0.03 + 0.04 * t) * s, y - 0.085)], 0.017, 0.006)
        F.fill(blob((0.26 * s, 0.90), (0.5 * s, 1.09), (0.78 * s, 1.10), (1.04 * s, 0.92), (0.78 * s, 0.99), (0.5 * s, 0.98)), BROWN, soft=0.05, streak=0.2)
        F.line([(0.11 * s, 0.78), (0.09 * s, 0.45), (0.15 * s, 0.16)], 0.012, 0.02, color="a07a5c")
        F.line([(0.26 * s, 0.08), (0.24 * s, -0.04), (0.14 * s, -0.07)], 0.020, 0.010, color="7a5140")
        F.fill(ell(0.09 * s, -0.055, 0.045, 0.025, 15 * s), "7a4a3c", ink=0, flat=True)
        F.line([(0.30 * s, -0.02), (0.60 * s, -0.24), (0.78 * s, -0.62)], 0.016, 0.006, color="a07a5c") # Laughter
        F.line([(1.05 * s, 0.62), (1.18 * s, 0.70)], 0.012, 0.005, color="a07a5c")
        F.line([(1.06 * s, 0.55), (1.22 * s, 0.55)], 0.012, 0.005, color="a07a5c")
    F.fill(blob((-0.1, 0.12), (0.0, 0.17), (0.1, 0.12), (0.06, 0.04), (-0.06, 0.04)), WHITE, ink=0, flat=True, alpha=0.6)
    lips = curve(MOUTH, False)
    F.fill(band(MOUTH, 0.30, 0.30), "b8433a", soft=0.10, ink=0.012)
    F.fill(band([(x * 1.07, y * 0.98 + 0.05) for x, y in MOUTH], 0.045, 0.045), "e59a84", ink=0, flat=True, alpha=0.7)
    F.fill([(0.32 * a, b) for a, b in ((-0.35, -0.13), (0, -0.21), (0.35, -0.13), (0.4, -0.27), (-0.4, -0.27))], "b8433a", ink=0, flat=True)
    F.fill(lips, "4a1a22", ink=0, flat=True, cut=False)
    F.turn = None


@flat("front", 7.6, 3.1, 215)
def front_sky(F):
    """The long cloth of the front: night over the sea, with a road of stars."""
    sky(F, "18223f", "2a4670", "4d6f90", 300, 1.0)
    path = [(-3.8, 1.5), (-2.6, 2.1), (-1.2, 2.0), (0.2, 1.5), (1.6, 1.6), (2.7, 2.2), (3.8, 2.75)]
    for i, (c, w) in enumerate((("35507f", 0.75), ("4b6b96", 0.5), ("7d9ab0", 0.26))):
        F.fill(band(path, w, w * 1.1), c, ink=0, flat=True, alpha=0.5, streak=0.2, angle=80, glow=0.05 * i)
    for x, y in curve(path, False, 26):
        F.fill(star(x + rng.normal(0, 0.09), y + rng.normal(0, 0.11), rng.uniform(0.012, 0.035), 0.35, rng.choice([4, 5])), "ffedb0", ink=0, flat=True, glow=1)
    for x, y, w, h in ((-2.9, 0.85, 1.7, 0.5), (-0.9, 1.05, 1.5, 0.36), (1.2, 0.8, 2.0, 0.5), (3.1, 1.2, 1.4, 0.42), (0.4, 2.45, 1.5, 0.34), (-2.0, 2.55, 1.3, 0.3)):
        puff(F, x, y, w, h, blend("c9c2c4", "8fa0bc", rng.random()), "46608c")
    sea = F.fill(poly((-3.8, 0), (3.8, 0), (3.8, 0.72), (-3.8, 0.72)), "33708a", fade="1a3358", flat=True, ink=0.006, streak=0.16, angle=88)
    for _ in range(170):
        x, y = rng.uniform(-3.7, 3.7), rng.uniform(0.03, 0.7)
        F.line([(x - 0.13, y), (x, y + 0.014), (x + 0.13, y)], 0.007, 0.004, color=rng.choice(["79a9b4", "4c86a0", "d8c798"]), clip=sea)


@flat("front", 2.5, 2.9, 300)
def sun_arch(F):
    """The way out, through the rising sun."""
    c = (0, 1.18)
    for i in range(17):
        a = math.radians(-24 + 14.25 * i)
        long = 1.62 if i % 2 == 0 else 1.32
        w = 0.105
        tip = (c[0] + long * math.cos(a), c[1] + long * math.sin(a))
        shape = curve([(c[0] + 0.7 * math.cos(a - w), c[1] + 0.7 * math.sin(a - w)), (c[0] + long * 0.72 * math.cos(a - 0.03), c[1] + long * 0.72 * math.sin(a - 0.03)), tip], False) + curve([(c[0] + long * 0.72 * math.cos(a + 0.09), c[1] + long * 0.72 * math.sin(a + 0.09)), (c[0] + 0.7 * math.cos(a + w), c[1] + 0.7 * math.sin(a + w))], False)
        shape = [(min(max(x, -1.24), 1.24), min(max(y, 0), 2.88)) for x, y in shape]
        F.fill(shape, [CORAL, BUTTER][i % 2], soft=0.06)
    m = F.fill(ell(*c, 0.98), "eebb55", dark="a8623c", soft=0.4, streak=0.12)
    F.fill(poly((-0.98, 0), (0.98, 0), (0.90, 0.75), (-0.90, 0.75)), "cf7a45", soft=0.1)
    for s in (-1, 1):
        F.fill(ell(0.66 * s, 1.36, 0.16, 0.13), "d4694a", ink=0, flat=True, alpha=0.55)
        F.line([(0.30 * s, 1.80), (0.44 * s, 1.72), (0.58 * s, 1.79)], 0.026, 0.016)
        for k in range(4):
            F.line([((0.34 + 0.06 * k) * s, 1.75), ((0.345 + 0.075 * k) * s, 1.685)], 0.012, 0.005)
        F.line([(0.27 * s, 1.93), (0.44 * s, 2.0), (0.6 * s, 1.93)], 0.03, 0.012, color="8a4a2c")
    F.line([(0, 1.83), (0.05, 1.70), (-0.03, 1.68)], 0.012, 0.02, color="8a4a2c")
    opening = [(-0.58, 0), (-0.58, 1.05)] + [(0.58 * math.cos(math.radians(a)), 1.05 + 0.60 * math.sin(math.radians(a))) for a in range(180, -1, -12)] + [(0.58, 1.05), (0.58, 0)]
    F.edge([(x * 1.09, y * 1.03) for x, y in opening], 0.022, CREAM)
    F.hole = opening


@flat("front", 3.4, 0.55, 300)
def front_wave(F):
    waves(F, 6, 0.53, "3b7f8a", "1f4a68")


@flat("stars", 1.5, 2.0, 340)
def paper_moon(F):
    """Painted night for the photograph seat."""
    sky(F, "232a48", "3b5078", "8a7f98", 60, 0.5)
    F.edge(poly((-0.72, 0.03), (0.72, 0.03), (0.72, 1.97), (-0.72, 1.97)), 0.014, BUTTER)
    puff(F, -0.25, 0.05, 1.0, 0.42, "cfc6c6", "5a6a94")
    puff(F, 0.38, 0.0, 0.8, 0.34, "bdb6c0", "4c5c88")
    puff(F, 0.35, 1.45, 0.6, 0.2, "a9b0c4", "46608c")


@flat("stars", 1.9, 1.9, 400, (0, 0.95))
def crescent(F):
    """The paper moon itself, to sit in."""
    out = [(-0.05 + 0.86 * math.cos(math.radians(a)), 0.95 + 0.86 * math.sin(math.radians(a))) for a in range(52, 309, 6)]
    inn = [(0.36 + 0.66 * math.cos(math.radians(a)), 0.95 + 0.665 * math.sin(math.radians(a))) for a in range(276, 83, -6)]
    F.fill(out + inn, "ecd79a", dark="97805e", soft=0.3, streak=0.12)
    F.fill(blob((-0.36, 1.12), (-0.21, 1.02), (-0.18, 0.93), (-0.3, 0.92)), "ecd79a", soft=0.05, ink=0.005) # Nose, in profile
    F.fill(blob((-0.62, 1.17), (-0.52, 1.23), (-0.40, 1.19), (-0.52, 1.13)), WHITE, soft=0.02, ink=0.005)
    F.fill(ell(-0.47, 1.18, 0.032), INK, ink=0, flat=True)
    F.line([(-0.65, 1.19), (-0.52, 1.26), (-0.38, 1.21)], 0.018, 0.010)
    F.line([(-0.64, 1.35), (-0.5, 1.41), (-0.36, 1.35)], 0.024, 0.008, color=BROWN)
    F.fill(ell(-0.56, 0.90, 0.12, 0.09), ROSE, ink=0, flat=True, alpha=0.6)
    F.fill(blob((-0.45, 0.76), (-0.27, 0.83), (-0.24, 0.78), (-0.28, 0.73)), CORAL, soft=0.02, ink=0.004)
    F.line([(-0.52, 0.79), (-0.4, 0.77), (-0.27, 0.79)], 0.010, 0.006)


# --- Cutting out and packing

MENDED = { # Pieces put in later: x, y, width, height, paint
    "crowd": [(-0.75, 0.32, 0.2, 0.15, "7f8f84")], "queen": [(0.3, 0.12, 0.16, 0.13, "a9a489")], "tea_table": [(-0.28, 0.25, 0.17, 0.12, "cdbf9c")], "roofs_a": [(0.55, 0.3, 0.2, 0.14, "6f7f74")],
    "crags_a": [(0.1, 0.18, 0.26, 0.16, "8c8062")], "moon_face": [(1.05, 1.05 + 1.78, 0.34, 0.22, "cdb784"), (-1.25, -0.55 + 1.78, 0.2, 0.26, "d8c79a")], "wave_a": [(0.7, 0.16, 0.26, 0.12, "51737c")],
    "front_sky": [(-0.2, 1.9, 0.4, 0.28, "50698a"), (2.3, 0.45, 0.3, 0.22, "47707c")], "cloud_a": [(0.2, 0.2, 0.16, 0.10, "cfc4b0")], "crowd_gone": [(-0.75, 0.32, 0.2, 0.15, "7f8f84")],
    "sun_arch": [(-0.72, 0.5, 0.2, 0.24, "b98a4c")], "pier_deck": [(0.6, 0.2, 0.2, 0.16, "44607a")], "dawn_sky": [(-1.0, 0.5, 0.3, 0.2, "8aa29a")], "hall": [(1.1, 0.4, 0.26, 0.18, "6d6274")],
}
BACKDROPS = {"pier_sky", "pier_end", "roof_sky", "roof_end", "moon_sky", "moon_end", "hall", "earth_sky", "dawn_sky", "dawn_end", "front_sky", "paper_moon"}


def paint(name):
    sheet, width, height, detail, pivot, draw = FLATS[name]
    F = Flat(name, width, height, detail, pivot)
    draw(F)
    if name == "crowd_gone": # Bare board in the shape of a child
        ghost = Flat("ghost", width, height, detail)
        ghost.turn = (0.13, 0.0, 0, 1.0)
        girl_back(ghost)
        shape = ghost.alpha * (F.mask(poly((-1.2, 0.2), (1.2, 0.2), (1.2, 1.4), (-1.2, 1.4))))
        F.fill(shape, "a5875f", soft=0.01, light=0.2, streak=0.3, angle=4, ink=0.003)
    F.weather(1.0, 0.61 if name in BACKDROPS else 0, MENDED.get(name))
    if name not in BACKDROPS:
        F.trim()
    if hasattr(F, "hole"):
        F.alpha *= 1 - F.mask(F.hole)
    return F


def outline(alpha, F):
    """The cut-out's edge, counted from its pivot, or its foot."""
    if F.name in BACKDROPS:
        w = F.width / 2
        points = [(-w, 0), (w, 0), (w, F.height), (-w, F.height)]
    else:
        a = np.pad(np.asarray(alpha, np.float32) / 255, 2)
        edges = find_contours(a, 0.5)
        longest = max(edges, key=len)
        points = approximate_polygon(longest, 0.0028 * F.detail)[:-1]
        points = [((c - 2 + 0.5) / F.detail - F.width / 2, F.height - (r - 2 + 0.5) / F.detail) for r, c in points]
    px, py = F.pivot or (0, 0)
    return [[round(x - px, 4), round(y - py, 4)] for x, y in points]


def main():
    wanted = sys.argv[1:]
    if wanted:
        folder = Path("/tmp/moon_flats")
        folder.mkdir(exist_ok=True)
        for name in wanted:
            color, alpha, light = paint(name).finished()
            back = Image.new("RGB", color.size, (60, 66, 74))
            back.paste(color, (0, 0), alpha)
            back.save(folder / f"{name}.png")
        return
    SHEETS.mkdir(parents=True, exist_ok=True)
    DATA.mkdir(parents=True, exist_ok=True)
    made = {}
    for sheet in dict.fromkeys(f[0] for f in FLATS.values()):
        done = []
        for name in (n for n, f in FLATS.items() if f[0] == sheet):
            F = paint(name)
            done.append((F, *F.finished()))
        done.sort(key=lambda d: -d[1].size[1])
        gap, scale = 6, 1.0
        while True: # Shelves, and a little smaller until everything fits
            places, x, y, row = [], gap, gap, 0
            for F, color, *_ in done:
                w, h = round(color.size[0] * scale), round(color.size[1] * scale)
                if x + w + gap > SHEET:
                    x, y, row = gap, y + row + gap, 0
                places.append((x, y, w, h))
                x, row = x + w + gap, max(row, h)
            if y + row + gap + 40 <= SHEET and all(p[2] + 2 * gap <= SHEET for p in places):
                break
            scale -= 0.01
        page = np.zeros((SHEET, SHEET, 3), np.uint8) + (rgb(INK) * 255).astype(np.uint8)
        glow = np.zeros((SHEET, SHEET), np.uint8)
        for (F, color, alpha, light), (x, y, w, h) in zip(done, places):
            page[y:y + h, x:x + w] = np.asarray(color.resize((w, h), Image.LANCZOS))
            glow[y:y + h, x:x + w] = np.asarray(light.resize((w, h), Image.LANCZOS))
            made[F.name] = {"sheet": sheet, "uv": [round(v / SHEET, 6) for v in (x, y, w, h)], "size": [F.width, F.height],
                            "pivot": list(F.pivot or (0, 0)), "outline": outline(alpha, F)}
        ply = np.asarray(sample(STREAKS, (32, SHEET), 0.6, 90))[..., None] * 0.07 + 1 # Bare plywood along the bottom, for edges and backs
        page[-32:] = np.clip(rgb("9a7a54") * ply * 255, 0, 255).astype(np.uint8)
        Image.fromarray(page).save(SHEETS / f"{sheet}.webp", quality=88, method=6)
        Image.fromarray(glow).resize((SHEET // 2, SHEET // 2), Image.LANCZOS).save(SHEETS / f"{sheet}_glow.webp", quality=80, method=6)
        print(sheet, "at %d%%" % (scale * 100), len(done), "flats")
    grid = np.linspace(-1.78, 1.78, 57)
    heights = relief(*np.meshgrid(grid, grid))
    text = json.dumps({"flats": made, "mouth": MOUTH, "relief": [[round(float(v), 3) for v in row] for row in heights]})
    (DATA / "flats.json").write_text(text.replace('}, "', '},\n"') + "\n")


if __name__ == "__main__":
    main()
