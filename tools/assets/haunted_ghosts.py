#!/usr/bin/env python3
"""Sculpts the Merrow House's ghosts: tools/assets/haunted_ghosts.py [WHO ...] [--pose=standing]

Each figure is a distance field: rounded shapes that melt into each other, so
sleeves join shoulders without a seam. The surface is cut out of it, thinned to
some 12,000 triangles with most of them kept for the face and hands, and written to
art/models/haunted_ghosts/<who>_<pose>.glb. data/haunted_ghosts.json gets the
heights where each one bends. Needs numpy, scikit-image and fast-simplification.

Vertex colors: red is how pale the thing is (skin is 1, black crepe is 0.3), green
is how open to the light, blue is thin cloth to see through, alpha turns with the head.
"""
import json
import struct
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import fast_simplification
import numpy as np
from scipy.interpolate import PchipInterpolator
from skimage.measure import marching_cubes

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "art/models/haunted_ghosts"
STEP = 0.005
SKIN, LINEN, HAIR = 1.0, 0.85, 0.42
V = lambda *a: np.array(a, dtype=np.float32)


def size(p):
    return np.sqrt((p * p).sum(-1))


def capsule(p, a, b, ra, rb):
    """A bar from a to b that changes in thickness."""
    a, b = V(*a), V(*b)
    along = b - a
    h = np.clip(((p - a) @ along) / max(float(along @ along), 1e-9), 0, 1)
    return size(p - a - h[:, None] * along) - (ra + (rb - ra) * h)


def egg(p, at, radii):
    q = p - V(*at)
    k0, k1 = size(q / V(*radii)), size(q / V(*radii) ** 2)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)


def curve(points):
    """A smooth line through (height, value) pairs."""
    points = sorted(points)
    made = PchipInterpolator([a for a, _ in points], [b for _, b in points])
    low, high = points[0][0], points[-1][0]
    return lambda y: made(np.clip(y, low, high)).astype(np.float32)


def turned(p, low, high, rx, rz, cx=0.0, cz=0.0, folds=None):
    """An upright shape with oval cross-sections. Each argument may change with height."""
    y = p[:, 1]
    at = lambda f: f(y) if callable(f) else np.float32(f)
    x, z = p[:, 0] - at(cx), p[:, 2] - at(cz)
    a, b = at(rx), at(rz)
    if folds is not None:
        swell = 1 + folds(np.arctan2(x, z), y)
        a, b = a * swell, b * swell
    k0 = np.sqrt((x / a) ** 2 + (z / b) ** 2)
    k1 = np.sqrt((x / a ** 2) ** 2 + (z / b ** 2) ** 2)
    d = np.where(k0 < 0.3, -0.7 * np.minimum(a, b), k0 * (k0 - 1) / np.maximum(k1, 1e-6))
    return np.maximum(d, np.maximum(low - y, y - high))


def pleats(amount, parts, seed=0.0, drift=0.6):
    """Soft folds which fan out from a waist. `amount` is a curve over height."""
    def folds(angle, y):
        made = 0
        for i, (count, loud) in enumerate(parts):
            made = made + loud * np.cos(count * angle + seed * (i + 1.7) + drift * np.sin(2.1 * y + i + seed))
        return amount(y) * made
    return folds


def pseudo(p, scale, seed=0.0):
    """Cheap smooth noise from -1 to 1."""
    q = p * scale + seed
    return (np.sin(q[:, 0] + 1.7 * np.sin(q[:, 1] * 0.8)) + np.sin(q[:, 1] * 1.1 + 1.9 * np.sin(q[:, 2] * 0.9 + 1)) + np.sin(q[:, 2] * 1.2 + 1.5 * np.sin(q[:, 0] * 1.1 + 2))) / 3


class Clay:
    """A shape being built up at many points at once."""

    def __init__(self, p):
        self.p, self.d = p, np.full(len(p), 9.0, np.float32)
        self.pale, self.thin = np.full(len(p), 0.5, np.float32), np.zeros(len(p), np.float32)

    def add(self, d, k=0.02, pale=0.5, thin=0.0):
        h = np.clip(0.5 + 0.5 * (self.d - d) / k, 0, 1)
        self.d = self.d + (d - self.d) * h - k * h * (1 - h)
        sharp = np.clip((h - 0.5) * 3 + 0.5, 0, 1)
        self.pale += (pale - self.pale) * sharp
        self.thin += (thin - self.thin) * sharp

    def cut(self, d, k=0.01, pale=None):
        h = np.clip(0.5 - 0.5 * (self.d + d) / k, 0, 1)
        self.d = self.d + (-d - self.d) * h + k * h * (1 - h)
        if pale is not None:
            self.pale += (pale - self.pale) * h

    def paint(self, amount, pale):
        self.pale += (pale - self.pale) * np.clip(amount, 0, 1)

    def press(self, amount):
        self.d = self.d + amount


def near(p, at, reach):
    return np.exp(-((size(p - V(*at)) / reach) ** 2))


def turn_x(q, angle):
    c, s = np.cos(angle), np.sin(angle)
    return np.stack([q[:, 0], q[:, 1] * c + q[:, 2] * s, -q[:, 1] * s + q[:, 2] * c], 1)


def turn_z(q, angle):
    c, s = np.cos(angle), np.sin(angle)
    return np.stack([q[:, 0] * c + q[:, 1] * s, -q[:, 0] * s + q[:, 1] * c, q[:, 2]], 1)


def head(c, at, scale=1.0, nod=0.0, lean=0.0, gaunt=0.3, wide=1.0, jaw=1.0, brow=1.0, nose=1.0, young=0.0, hollow=1.0, neck=1.0):
    """A face with its eyes lost in shadow. Returns the points as the head sees them, for hair and hats."""
    q = turn_z(turn_x((c.p - V(*at)) / scale, nod), lean)
    q = q / V(wide, 1, 1)
    if young: # A child's face is short under a high forehead.
        y = q[:, 1] - 0.012
        q[:, 1] = 0.012 + np.where(y < 0, y * (1 + 0.09 * young), y / (1 + 0.05 * young))
    h = Clay(q)
    skin = dict(pale=SKIN)
    h.add(egg(q, (0, 0.035, -0.015), (0.073, 0.086, 0.092)), **skin)
    h.add(egg(q, (0, -0.032, 0.018), (0.056 * jaw, 0.08, 0.066)), 0.035, **skin)
    h.add(egg(q, (0, -0.094, 0.052), (0.021 * jaw, 0.015, 0.017)), 0.03, **skin)
    for s in (-1, 1):
        h.add(egg(q, (s * 0.041, -0.018, 0.05), (0.021 + young * 0.004, 0.018 + young * 0.003, 0.02 + young * 0.004)), 0.025, **skin)
        h.add(egg(q, (s * 0.073, -0.008, -0.01), (0.009, 0.028, 0.017)), 0.008, **skin)
        h.cut(egg(q, (s * 0.06, -0.054, 0.066), (0.015, 0.028, 0.02)) + 0.05 * (1 - gaunt), 0.03)
    h.add(capsule(q, (-0.036, 0.026, 0.066), (0, 0.03, 0.078), 0.009, 0.011 * brow), 0.02, **skin)
    h.add(capsule(q, (0.036, 0.026, 0.066), (0, 0.03, 0.078), 0.009, 0.011 * brow), 0.02, **skin)
    for s in (-1, 1):
        h.cut(egg(q, (s * 0.031, 0.006, 0.092), (0.0195, 0.0125, 0.024)) + 0.004 * (1 - hollow), 0.016)
        h.add(egg(q, (s * 0.031, 0.004, 0.062), (0.0145, 0.012, 0.0125)), 0.004, **skin)
    h.add(capsule(q, (0, 0.02, 0.08), (0, -0.026, 0.098 + 0.004 * nose), 0.0065, 0.0085 * nose), 0.012, **skin)
    for s in (-1, 1):
        h.add(egg(q, (s * 0.0095, -0.031, 0.088), (0.0065, 0.006, 0.009)), 0.007, **skin)
    h.add(egg(q, (0, -0.054, 0.079), (0.02, 0.0065, 0.012)), 0.009, pale=0.86)
    h.add(egg(q, (0, -0.066, 0.078), (0.017, 0.007, 0.012)), 0.007, pale=0.86)
    h.cut(capsule(q, (-0.021, -0.0605, 0.086), (0, -0.0595, 0.094), 0.0016, 0.0022), 0.004, pale=0.2)
    h.cut(capsule(q, (0.021, -0.0605, 0.086), (0, -0.0595, 0.094), 0.0016, 0.0022), 0.004, pale=0.2)
    h.add(capsule(q, (0, -0.07, -0.022), (0, -0.21, -0.034), 0.041 * neck, 0.045 * neck), 0.014, **skin)
    for s in (-1, 1):
        h.paint((0.85 + 0.35 * hollow) * near(q, (s * 0.031, 0.004, 0.076), 0.0165 + 0.004 * hollow), 0.04) # The eyes.
        h.paint(0.35 * near(q, (s * 0.052, -0.05, 0.05), 0.026) * gaunt, 0.3)
    join(c, h, scale * min(wide, 1.0), 0.012)
    return q


def join(c, h, scale, k):
    keep = h.d * scale
    before = c.d
    c.add(keep, k)
    mix = np.clip(0.5 + 0.5 * (before - keep) / k, 0, 1)
    c.pale += (h.pale - c.pale) * np.clip((mix - 0.5) * 3 + 0.5, 0, 1)
    c.thin += (h.thin - c.thin) * mix


def strands(q, way, count, depth):
    """Fine grooves for hair which run across the direction `way`."""
    return depth * np.sin((q @ V(*way)) * count + 2.5 * pseudo(q, 30))


def hair_cap(q, low=0.02, back=-0.07, thick=0.012, front=0.075):
    """Hair combed over the skull. Under the line from brow to nape there is none."""
    d = egg(q, (0, 0.037, -0.017), (0.073 + thick, 0.086 + thick, 0.09 + thick))
    line = low + (back - low) * np.clip((front - q[:, 2]) / 0.13, 0, 1) - 0.25 * np.maximum(np.abs(q[:, 0]) - 0.045, 0)
    return np.maximum(d, (line - q[:, 1]) * 0.8)


def reach(shoulder, hand, pole, upper=0.29, fore=0.255):
    """Where the elbow goes."""
    a, b = V(*shoulder), V(*hand)
    along = b - a
    far = min(float(np.linalg.norm(along)), upper + fore - 0.004)
    way = along / np.linalg.norm(along)
    b = a + way * far
    t = (upper ** 2 - fore ** 2 + far ** 2) / (2 * far)
    side = V(*pole) - way * float(V(*pole) @ way)
    side /= np.linalg.norm(side)
    return a + way * t + side * np.sqrt(max(upper ** 2 - t ** 2, 0)), b


def hand(c, wrist, way, palm, curl=0.5, scale=1.0, spread=0.12, thumb=1.0):
    """A hand which points along `way`, with the palm's inside facing `palm`."""
    way = V(*way) / np.linalg.norm(way)
    into = V(*palm) - way * float(V(*palm) @ way)
    into /= np.linalg.norm(into)
    side = np.cross(way, into) * thumb
    q = (c.p - V(*wrist)) @ np.stack([side, into, way], 1).astype(np.float32) / scale
    h = Clay(q)
    h.add(capsule(q, (0, 0, -0.03), (0, 0, 0.02), 0.022, 0.024), pale=SKIN)
    h.add(egg(q, (0, 0, 0.045), (0.036, 0.0135, 0.045)), 0.02, pale=SKIN)
    for i, long in enumerate((0.066, 0.075, 0.07, 0.054)):
        x = 0.027 - i * 0.018
        base = V(x, 0, 0.078 - 0.003 * abs(i - 1.2))
        fan = (1.5 - i) * spread
        for part, (share, r) in enumerate(((0.45, 0.0088), (0.32, 0.0078), (0.23, 0.0068))):
            bend = curl * (0.35 + 0.75 * part)
            tip = base + V(np.sin(fan) * np.cos(bend), np.sin(bend), np.cos(bend) * np.cos(fan)) * long * share
            h.add(capsule(q, base, tip, r, r - 0.0006), 0.004, pale=SKIN)
            base = tip
    h.add(capsule(q, (0.024, 0.004, 0.018), (0.05, 0.014, 0.052), 0.0115, 0.0095), 0.014, pale=SKIN)
    h.add(capsule(q, (0.05, 0.014, 0.052), (0.052, 0.024, 0.078), 0.0092, 0.007), 0.004, pale=SKIN)
    join(c, h, scale, 0.008)


def arm(c, side, where, tone, up=0.052, elbow=0.044, cuff=0.034, puff=None, linen=True, drop=0.0, small=1.0, bare=False):
    """An arm in a sleeve. `where` is (shoulder, wrist, elbow's way, hand's way, palm, curl)."""
    shoulder, wrist, pole, way, palm, curl = where
    shoulder, wrist = V(*shoulder) + V(0, drop, 0), V(*wrist) + V(0, drop, 0)
    bend, wrist = reach(shoulder, wrist, pole, 0.29 * small, 0.255 * small)
    k = 0.03 * small
    wrinkle = 0.0035 * pseudo(c.p, 60, side)
    if puff: # Leg-of-mutton: full to the elbow, tight below.
        top = shoulder + (bend - shoulder) * 0.36 + V(side * 0.022, 0.03, 0)
        q = c.p - top
        gather = 0.006 * np.cos(9 * np.arctan2(q[:, 2], q[:, 0]) + 3 * q[:, 1] / 0.1)
        c.add(egg(c.p, top, (puff * 0.92, puff * 1.12, puff)) + gather, 0.025, pale=tone)
    c.add(capsule(c.p, shoulder, bend, up * small, elbow * small) + wrinkle, k, pale=SKIN if bare else tone)
    c.add(capsule(c.p, bend, wrist, elbow * small, cuff * small) + wrinkle * 0.7, 0.02, pale=SKIN if bare else tone)
    fore = (wrist - bend) / np.linalg.norm(wrist - bend)
    if linen and not bare:
        c.add(capsule(c.p, wrist - fore * 0.012, wrist + fore * 0.01, cuff * small * 0.98, cuff * small * 0.98), 0.004, pale=LINEN)
    way = fore if way is None else way
    hand(c, wrist + fore * 0.025 * small, way, palm, curl, 0.95 * small, thumb=-side)
    return bend, wrist, way


# Hands for each pose: (shoulder, wrist, elbow's way, hand's way, palm, curl) for the
# left (+x, since they face +z) and then mirrored for the right.
def mirror(where):
    s, w, p, way, palm, curl = where
    m = lambda v: None if v is None else (-v[0], v[1], v[2])
    return m(s), m(w), m(p), m(way), m(palm), curl


SH = (0.165, 1.385, -0.02)
DOWN = (SH, (0.255, 0.9, 0.06), (0.4, 0, -1), None, (-1, 0, 0.2), 0.45)
CLASP = (SH, (0.075, 1.01, 0.205), (1, -0.3, -0.5), (-0.9, -0.28, 0.25), (0, 0.2, -1), 0.55)
LAP = (SH, (0.1, 0.99, 0.24), (1, -0.2, -0.6), (-0.6, -0.25, 0.7), (0, -1, 0.1), 0.35)
OFFER = (SH, (0.14, 1.27, 0.46), (0.6, -1, 0), (-0.05, 0.12, 1), (-0.25, 1, 0), 0.22)
CHEST = (SH, (0.075, 1.2, 0.2), (1, -0.8, 0), (-0.85, 0.45, 0.0), (0, 0.0, -1), 0.4)
LEAD_OUT = (SH, (0.5, 1.41, 0.2), (0.3, -1, 0), (0.55, 0.5, 0.35), (0.1, -0.1, 1), 0.35)
LEAD_ROUND = (SH, (0.16, 1.17, 0.4), (1, 0, -0.1), (-0.6, 0.1, 0.6), (0, 0, -1), 0.25)
FOLLOW_OUT = (SH, (0.46, 1.41, 0.2), (0.3, -1, 0), (0.55, 0.45, 0.3), (0, -1, 0.2), 0.35)
FOLLOW_ON = (SH, (0.2, 1.395, 0.37), (0.8, -0.9, 0), (0.1, -0.05, 1), (0, -1, 0), 0.4)


def posed(pose, left, right, leads=False):
    """The two arms for a pose, left first. Standing is each one's own."""
    if pose == "sitting":
        return LAP, mirror(((0.165, 1.385, -0.02), (0.075, 1.02, 0.245), *LAP[2:]))
    if pose == "reaching":
        return left, mirror(OFFER)
    if pose == "dancing":
        return (LEAD_OUT, mirror(LEAD_ROUND)) if leads else (FOLLOW_ON, mirror(FOLLOW_OUT))
    return left, mirror(right)


SEAT_DROP = -0.42 # How far the upper body comes down to sit.


def bodice(c, drop, tone, waist=0.115, bust=0.03, wide=0.165, deep=0.108, collar=None):
    p = c.p - V(0, drop, 0)
    rx = curve([(0.95, 0.155), (1.05, waist + 0.012), (1.09, waist), (1.22, waist + 0.026), (1.33, wide - 0.012), (1.39, wide - 0.03), (1.44, 0.078), (1.48, 0.052)])
    rz = curve([(0.95, 0.13), (1.07, waist * 0.86), (1.22, deep), (1.32, deep - 0.004), (1.4, 0.075), (1.46, 0.052)])
    cz = curve([(0.95, -0.005), (1.08, 0), (1.25, 0.008), (1.4, -0.018), (1.48, -0.026)])
    c.add(turned(p, 0.93, 1.47, rx, rz, 0, cz) , 0.02, pale=tone)
    for s in (-1, 1):
        c.add(egg(p, (s * 0.06, 1.245, 0.07 + bust * 0.4), (0.062, 0.062, 0.05 + bust * 0.3)), 0.055, pale=tone)
        c.add(egg(p, (s * 0.135, 1.385, -0.02), (0.062, 0.045, 0.055)), 0.05, pale=tone)
    if collar: # A high boned collar.
        c.add(turned(p, 1.42, 1.51, curve([(1.42, 0.064), (1.5, 0.052), (1.51, 0.056)]), curve([(1.42, 0.062), (1.5, 0.053), (1.51, 0.057)]), 0, curve([(1.42, -0.024), (1.51, -0.012)])), 0.012, pale=collar)


def skirt(c, drop, tone, hem=(0.4, 0.42), hips=(0.17, 0.15), bustle=0.0, seed=0.0, pose="standing", depth=0.055, sway=0.0, top=1.08, waist=0.112, train=0.0):
    p = c.p
    folds = pleats(curve([(0, depth), (0.35, depth * 0.8), (0.8, depth * 0.45), (top - 0.04, 0.02), (top, 0.0)]), [(7, 0.6), (11, 0.5), (17, 0.28)], seed)
    if pose == "sitting":
        # Over the lap to the knees, then down to the floor in front.
        lap = Clay(p)
        lap.add(capsule(p, (0, 0.56, -0.03), (0, 0.545, 0.1), 0.16, 0.15), pale=tone)
        for s in (-1, 1):
            lap.add(capsule(p, (s * 0.08, 0.57, 0.02), (s * 0.1, 0.53, 0.4), 0.105, 0.085), 0.07, pale=tone)
        fall = curve([(0, 0.27), (0.25, 0.225), (0.45, 0.19), (0.56, 0.15), (0.6, 0.1)])
        lap.add(turned(p, -0.01, 0.6, lambda y: fall(y) * 1.12, lambda y: fall(y) * 0.72, 0, curve([(0, 0.4), (0.5, 0.36)]), pleats(curve([(0, 0.12), (0.4, 0.08), (0.6, 0.0)]), [(6, 0.6), (10, 0.5)], seed)), 0.07, pale=tone)
        lap.press(0.006 * np.sin(p[:, 0] * 55 + 9 * pseudo(p, 6, seed)) * np.clip((p[:, 2] - 0.02) / 0.1, 0, 1))
        join(c, lap, 1.0, 0.04)
        return
    rx = curve([(0, hem[0]), (0.12, hem[0] * 0.94), (0.5, hem[0] * 0.7), (0.8, hips[0] * 1.12), (0.95, hips[0]), (1.04, waist + 0.015), (top, waist)])
    rz = curve([(0, hem[1]), (0.12, hem[1] * 0.93), (0.5, hem[1] * 0.7), (0.8, hips[1] * 1.15), (0.95, hips[1]), (1.04, waist * 0.95), (top, waist * 0.88)])
    cz = curve([(0, -0.05 - train * 0.5 - bustle * 0.6), (0.5, -0.03 - bustle * 0.5), (0.85, -0.02 - bustle * 0.4), (1.0, -0.005), (top, 0)])
    c.add(turned(p, -0.01, top, rx, rz, curve([(0, sway), (0.6, sway * 0.2), (1.0, 0)]), cz, folds), 0.02, pale=tone)
    if bustle: # Gathered cloth at the back, in tiers.
        for i, (y, z, r) in enumerate(((0.95, -0.16, 0.085), (0.85, -0.205, 0.1), (0.72, -0.21, 0.1))):
            q = p - V(0, y, z)
            ruck = 0.012 * np.cos(q[:, 0] * 42 + i * 2) + 0.008 * np.sin(q[:, 1] * 70 + q[:, 0] * 14)
            c.add(egg(p, (0, y, z), (r * 1.3, r * 0.8, r * (0.5 + bustle * 3))) + ruck, 0.035, pale=tone * 0.92)
    if train:
        c.add(egg(p, (0, 0.02, -0.42), (0.34, 0.09, 0.32 * train + 0.1)) + 0.015 * np.cos(p[:, 0] * 45), 0.1, pale=tone)


def trousers(c, tone, pose, small=1.0, shoes=0.25, out=0.095):
    for s in (-1, 1):
        if pose == "sitting":
            hip, knee, foot = (s * 0.085, 0.56, 0.0), (s * 0.11, 0.545, 0.43), (s * 0.115, 0.09, 0.41)
        elif pose == "dancing":
            hip, knee, foot = (s * 0.085, 0.9, 0), (s * 0.095, 0.49, 0.04 + s * 0.07), (s * 0.1, 0.08, s * 0.14)
        else:
            hip, knee, foot = (s * 0.085, 0.92, 0), (s * out, 0.5, 0.02), (s * (out + 0.01), 0.08, -0.015 + (s > 0) * 0.03)
        crease = 0.004 * pseudo(c.p, 40, s) + 0.002 * pseudo(c.p, 75, s)
        c.add(capsule(c.p, hip, knee, 0.088, 0.064) + crease, 0.03, pale=tone)
        c.add(capsule(c.p, knee, foot, 0.064, 0.05) + crease, 0.03, pale=tone)
        f = V(*foot)
        c.add(capsule(c.p, f + V(0, -0.045, -0.02), f + V(s * 0.02, -0.052, 0.14), 0.04, 0.033), 0.015, pale=shoes)


def jacket(c, drop, tone, wide=0.185, waist=0.15, belly=0.0, pose="standing", tails=None, open_at=None, shirt=LINEN, vest=None):
    """A man's coat. `tails` is how low its skirts reach."""
    p = c.p - V(0, drop, 0)
    rx = curve([(0.88, waist + 0.03), (1.02, waist + 0.004 + belly * 0.5), (1.1, waist + belly * 0.4), (1.25, wide - 0.02), (1.35, wide - 0.005), (1.4, wide - 0.035), (1.45, 0.085), (1.49, 0.056)])
    rz = curve([(0.88, 0.13 + belly), (1.05, 0.112 + belly), (1.25, 0.12 + belly * 0.3), (1.36, 0.1), (1.42, 0.075), (1.49, 0.056)])
    cz = curve([(0.88, belly * 0.6), (1.05, 0.004 + belly * 0.7), (1.25, 0.004), (1.42, -0.022), (1.49, -0.026)])
    folds = 0.003 * np.sin(p[:, 1] * 48 + 6 * p[:, 0]) * np.exp(-((p[:, 1] - 1.08) / 0.1) ** 2) + 0.002 * pseudo(p, 34)
    body = Clay(p)
    body.add(turned(p, 0.86, 1.46, rx, rz, 0, cz), pale=tone)
    for s in (-1, 1):
        body.add(egg(p, (s * (wide - 0.035), 1.385, -0.02), (0.07, 0.048, 0.064)), 0.05, pale=tone)
    body.press(folds)
    front = p[:, 2] > 0.02
    y = p[:, 1]
    # The V of shirt and waistcoat between the lapels, a little sunk.
    base = open_at if open_at else 1.16
    v = np.clip((y - base) * 0.36, 0, 0.075) if open_at != 0 else np.clip((y - 0.86) * 0.1 + 0.05, 0, 0.1)
    inside = np.clip((v - np.abs(p[:, 0])) / 0.008, 0, 1) * front * (y < 1.45)
    body.press(0.009 * inside)
    lapel = np.clip(1 - np.abs(np.abs(p[:, 0]) - v - 0.018) / 0.018, 0, 1) * front * (y > base + 0.02) * (y < 1.42)
    body.press(-0.007 * lapel)
    body.paint(inside, shirt)
    if vest is not None:
        body.paint(inside * np.clip((1.31 - y) / 0.01, 0, 1), vest)
    join(c, body, 1.0, 0.02)
    # Collar and cravat.
    c.add(turned(p, 1.43, 1.505, curve([(1.43, 0.066), (1.505, 0.056)]), curve([(1.43, 0.064), (1.505, 0.056)]), 0, curve([(1.43, -0.024), (1.5, -0.014)])), 0.008, pale=LINEN)
    if tails:
        fall = lambda a, b: curve([(tails, a), (0.75, (a + b) / 2 + 0.01), (0.95, b), (1.07, waist + 0.004)])
        if pose == "sitting":
            q = c.p
            c.add(capsule(q, (-0.13, 0.55, -0.08), (0.13, 0.55, -0.08), 0.12, 0.12) + 0.004 * pseudo(q, 40), 0.05, pale=tone)
            for s in (-1, 1):
                c.add(capsule(q, (s * 0.13, 0.57, 0.0), (s * 0.19, 0.44, 0.2), 0.075, 0.045) + 0.005 * pseudo(q, 30), 0.05, pale=tone)
        else:
            q = c.p
            folds = pleats(curve([(tails, 0.05), (0.9, 0.015), (1.05, 0)]), [(5, 0.6), (9, 0.5)], 1.3)
            skirts = turned(q, tails, 1.07, fall(0.245, waist + 0.025), fall(0.2, 0.14 + belly), 0, curve([(tails, -0.03), (1.07, 0)]), folds)
            split = np.clip((1.0 - q[:, 1]) * 0.22, 0, 0.13)
            opening = np.maximum(np.abs(q[:, 0]) - split, 0.0 - q[:, 2])
            c.add(np.maximum(skirts, -opening), 0.02, pale=tone)


def cravat(c, drop, tone=0.6, bow=False):
    p = c.p - V(0, drop, 0)
    if bow:
        for s in (-1, 1):
            c.add(egg(p, (s * 0.026, 1.452, 0.045), (0.027, 0.017, 0.011)), 0.005, pale=tone)
        return
    c.add(egg(p, (0, 1.45, 0.045), (0.024, 0.018, 0.018)), 0.006, pale=tone)
    for s in (-1, 1):
        c.add(capsule(p, (s * 0.006, 1.44, 0.052), (s * 0.018, 1.33, 0.098), 0.012, 0.02), 0.008, pale=tone)


def mustache(q, long=0.04, thick=0.0085, curl=0.012):
    made = np.full(len(q), 9.0, np.float32)
    for s in (-1, 1):
        points = [(s * 0.004, -0.043, 0.094), (s * long * 0.55, -0.05, 0.086), (s * long, -0.054, 0.072), (s * (long + 0.012), -0.054 + curl, 0.066)]
        sizes = [thick, thick, thick * 0.6, thick * 0.3]
        for i in range(3):
            made = np.minimum(made, capsule(q, points[i], points[i + 1], sizes[i], sizes[i + 1]))
    return made + 0.0012 * np.sin(q[:, 1] * 900 + q[:, 0] * 300)


def hat(c, at, way, crown, tall, brim, tone, dome=False, curl=0.012, oval=1.15):
    """A hat with its brim at `at` and its crown toward `way`."""
    way = V(*way) / np.linalg.norm(way)
    side = V(1, 0, 0) - way * way[0]
    side /= np.linalg.norm(side)
    q = (c.p - V(*at)) @ np.stack([side, way, np.cross(side, way)], 1).astype(np.float32)
    if dome:
        c.add(np.maximum(egg(q, (0, 0.0, 0), (crown, tall, crown * oval)), -q[:, 1]) + 0, 0.006, pale=tone)
    else:
        waist = curve([(0, crown), (tall * 0.45, crown * 0.93), (tall, crown * 1.06)])
        c.add(turned(q, 0, tall, waist, lambda y: waist(y) * oval) - 0.003, 0.006, pale=tone)
    r = np.sqrt((q[:, 0] / 1.0) ** 2 + (q[:, 2] / oval) ** 2)
    rise = curl * np.clip(np.abs(q[:, 0]) / (crown + brim), 0, 1) ** 2 * 2
    plate = np.maximum(np.abs(q[:, 1] - rise) - 0.0045, np.maximum(r - crown - brim, crown - 0.02 - r))
    edge = np.sqrt((r - crown - brim) ** 2 + (q[:, 1] - rise - 0.003) ** 2) - 0.0075
    c.add(np.minimum(plate, edge), 0.008, pale=tone)
    band = np.maximum(np.abs(q[:, 1] - 0.02) - 0.014, 0)
    c.paint(np.clip(1 - band / 0.004, 0, 1) * (np.abs(r - crown) < 0.02) * (c.d < 0.01), tone * 0.5)


def drape(c, line, width, low, high, tone, thin=1.0, thick=0.007, folds=0.02, count=26, bow=1.5, seed=0.0):
    """Hanging gauze: a sheet behind the body whose depth and width follow curves of height."""
    p = c.p
    y = p[:, 1]
    fade = np.clip((high - y) / 0.35, 0.05, 1)
    z = line(y) + bow * p[:, 0] ** 2 + folds * fade * np.sin(p[:, 0] * count + seed + 1.6 * np.sin(y * 3 + seed))
    d = np.maximum(np.abs(p[:, 2] - z) * 0.72 - thick, np.maximum(np.abs(p[:, 0]) - width(y), np.maximum(low - y, y - high)))
    c.add(d, 0.012, pale=tone, thin=thin)


# --- The seven, and one other


def adelaide(c, pose):
    drop = SEAT_DROP if pose == "sitting" else 0.0
    crepe = 0.34
    skirt(c, drop, crepe, (0.4, 0.43), (0.175, 0.16), 0.055, 0.4, pose, 0.06, train=0.5)
    bodice(c, drop, crepe, 0.108, 0.03, collar=0.42)
    p = c.p - V(0, drop, 0)
    # Lace at the throat, a brooch, and a row of jet buttons.
    c.add(turned(p, 1.485, 1.518, 0.058, 0.059, 0, -0.012, lambda a, y: 0.06 * np.cos(22 * a)), 0.004, pale=LINEN)
    c.add(egg(p, (0, 1.455, 0.046), (0.015, 0.019, 0.01)), 0.003, pale=0.95)
    c.press(-0.0035 * np.clip(1 - np.abs(p[:, 0]) / 0.007, 0, 1) * (0.5 + 0.5 * np.cos(p[:, 1] * 210)) * (p[:, 2] > 0) * (p[:, 1] > 1.09) * (p[:, 1] < 1.42))
    left, right = posed(pose, CLASP, CLASP)
    for s, where in ((1, left), (-1, right)):
        arm(c, s, where, crepe, 0.05, 0.043, 0.031, puff=0.098, drop=drop)
    q = head(c, (0, 1.6 + drop, 0.0), 0.97, nod=-0.05, gaunt=0.7, jaw=0.95, brow=0.8, neck=0.92)
    # Hair rolled up from the forehead and piled on top.
    h = Clay(q)
    h.add(hair_cap(q, 0.076, -0.045, 0.014), pale=HAIR + 0.12)
    for x, y, z, r in ((0, 0.108, 0.036, 0.034), (0.038, 0.098, 0.022, 0.032), (-0.038, 0.098, 0.022, 0.032), (0.066, 0.062, 0.0, 0.028), (-0.066, 0.062, 0.0, 0.028)):
        h.add(egg(q, (x, y, z), (r * 1.15, r * 0.95, r)), 0.02, pale=HAIR + 0.12)
    a = np.arctan2(q[:, 0], q[:, 2] + 0.03)
    h.add(egg(q, (0, 0.152, -0.03), (0.05, 0.036, 0.048)) + 0.004 * np.sin(3 * a + q[:, 1] * 130), 0.012, pale=HAIR + 0.12)
    h.add(egg(q, (0, 0.03, -0.1), (0.045, 0.05, 0.03)), 0.03, pale=HAIR + 0.12)
    h.press(0.0014 * np.sin(a * 46 + q[:, 1] * 60 + 3 * pseudo(q, 28)) + 0.0025 * pseudo(q, 60))
    join(c, h, 0.95, 0.004)
    top = 1.765 + drop
    line = curve([(0.62 + drop * 0.7, -0.31), (1.0 + drop, -0.25), (1.3 + drop, -0.2), (1.45 + drop, -0.185), (1.6 + drop, -0.155), (top - 0.02, -0.075), (top + 0.02, -0.02)])
    wide = curve([(0.62 + drop * 0.7, 0.24), (1.2 + drop, 0.2), (1.5 + drop, 0.13), (1.68 + drop, 0.088), (top + 0.02, 0.06)])
    drape(c, line, wide, 0.62 + drop * 0.7, top + 0.015, 0.4, 1.0, folds=0.017, bow=2.2, seed=0.7)


def josiah(c, pose):
    drop = SEAT_DROP if pose == "sitting" else 0.0
    coat = 0.3
    trousers(c, 0.36, pose)
    jacket(c, drop, coat, 0.19, 0.142, 0.012, pose, 0.5, 1.2, vest=0.48)
    cravat(c, drop, 0.34)
    left, right = posed(pose, ((0.18, 1.385, -0.02), (0.215, 1.06, 0.24), (1, -0.5, -0.8), (-0.45, -0.1, 0.75), (-0.5, 0.2, -0.6), 0.8), ((0.18, 1.385, -0.02), *DOWN[1:]), True)
    _, wrist, _ = arm(c, 1, left, coat, 0.058, 0.05, 0.037, drop=drop)
    arm(c, -1, right, coat, 0.058, 0.05, 0.037, drop=drop)
    if pose in ("standing", "reaching"): # Hat over his middle, crown outward.
        hat(c, (0.06, 1.02, 0.3), (-0.35, 0.25, 1), 0.083, 0.155, 0.045, 0.26)
    elif pose == "sitting":
        hat(c, (0.0, 0.66, 0.33), (0, 1, 0.1), 0.083, 0.155, 0.045, 0.26)
    q = head(c, (0, 1.62 + drop, 0.0), 1.04, nod=-0.08, gaunt=1.0, jaw=1.08, brow=1.25, nose=1.2)
    h = Clay(q)
    h.add(hair_cap(q, 0.092, -0.065, 0.009), pale=0.72)
    for s in (-1, 1):
        h.add(egg(q, (s * 0.068, 0.05, -0.02), (0.022, 0.036, 0.055)), 0.02, pale=0.72)
    for s in (-1, 1): # Whiskers down to the jaw, chin bare.
        h.add(egg(q, (s * 0.066, -0.045, 0.012), (0.016, 0.055, 0.028)), 0.015, pale=0.74)
        h.add(egg(q, (s * 0.058, -0.088, 0.024), (0.02, 0.03, 0.024)), 0.015, pale=0.74)
    h.press(strands(q, (0.2, 0.35, 0.9), 300, 0.0022) + 0.002 * pseudo(q, 90))
    join(c, h, 1.0, 0.006)


def ambrose(c, pose):
    drop = SEAT_DROP if pose == "sitting" else 0.0
    vest, apron = 0.38, 0.66
    trousers(c, 0.34, pose)
    jacket(c, drop, vest, 0.182, 0.138, 0.0, pose, None, 1.24, vest=0.42)
    cravat(c, drop, 0.3, bow=True)
    p, y = c.p, c.p[:, 1] - drop
    # A long apron with a bib, stained.
    folds = 0.012 * np.sin(p[:, 0] * 38 + 1.5 * np.sin(y * 5)) * np.clip((1.05 - y) * 2, 0, 1)
    if pose == "sitting":
        c.add(np.maximum(capsule(p, (0, 0.56, 0.02), (0, 0.545, 0.42), 0.17, 0.165) + folds, 0.5 - p[:, 1]), 0.015, pale=apron)
        front = curve([(0.12, 0.53), (0.45, 0.54), (0.6, 0.5)])
        c.add(np.maximum(np.abs(p[:, 2] - front(p[:, 1]) + p[:, 0] ** 2 * 1.4 + folds) * 0.75 - 0.007, np.maximum(np.abs(p[:, 0]) - 0.2, np.maximum(0.1 - p[:, 1], p[:, 1] - 0.6))), 0.03, pale=apron)
    else:
        z = curve([(0.3, 0.21), (0.6, 0.185), (0.9, 0.158), (1.05, 0.132), (1.2, 0.136), (1.33, 0.12)])
        wide = curve([(0.3, 0.23), (0.8, 0.2), (1.02, 0.158), (1.06, 0.12), (1.3, 0.09)])
        c.add(np.maximum(np.abs(p[:, 2] - z(y) + p[:, 0] ** 2 * 2.4 + folds) * 0.75 - 0.006, np.maximum(np.abs(p[:, 0]) - wide(y), np.maximum(0.3 - y, y - 1.31))), 0.012, pale=apron)
    c.add(np.maximum(np.abs(turned(c.p - V(0, drop, 0), 0.9, 1.2, 0.15, 0.13)) - 0.004, np.abs(y - 1.06) - 0.012), 0.006, pale=apron)
    if pose != "sitting":
        c.paint(0.6 * near(c.p, (0.05, 0.85, 0.17), 0.07) + 0.5 * near(c.p, (-0.08, 0.62, 0.19), 0.06), 0.3)
    left, right = posed(pose, ((0.172, 1.385, -0.02), (0.1, 1.12, 0.25), (1, -0.6, -0.4), (-0.75, 0.2, 0.55), (0, -0.7, -0.6), 0.7), ((0.172, 1.385, -0.02), *DOWN[1:]), True)
    for s, where in ((1, left), (-1, right)): # Shirt sleeves, rolled.
        arm(c, s, where, LINEN - 0.08, 0.06, 0.052, 0.036, drop=drop, linen=False)
    q = head(c, (0, 1.615 + drop, 0.0), 1.02, nod=0.06, gaunt=0.9, jaw=1.0, brow=1.1, nose=1.1)
    h = Clay(q)
    h.add(hair_cap(q, 0.088, -0.055, 0.012), pale=HAIR)
    for i in range(22): # It stands up at the back and sides.
        a = i / 21 * 3.0 + 1.64
        up = 0.045 + 0.05 * abs(np.sin(i * 2.4))
        base = V(np.sin(a) * 0.066, up, np.cos(a) * 0.075 - 0.02)
        tip = base * V(1.32, 1, 1.32) + V(0.008 * np.sin(i * 5.1), 0.016 + 0.012 * np.sin(i * 1.7), 0)
        h.add(capsule(q, base, tip, 0.017, 0.005), 0.018, pale=HAIR)
    h.press(strands(q, (0.8, 0.1, 0.6), 240, 0.0025))
    h.add(egg(q, (0, -0.092, 0.066), (0.015, 0.022, 0.012)) + 0.001 * np.sin(q[:, 0] * 800), 0.008, pale=HAIR)
    for s in (-1, 1): # Goggles pushed up.
        o = turn_x(q - V(s * 0.033, 0.07, 0.088), 0.55)
        r = np.sqrt(o[:, 0] ** 2 + o[:, 1] ** 2)
        h.add(np.sqrt((r - 0.023) ** 2 + (np.abs(o[:, 2]) - 0.0).clip(0) ** 2) - 0.0085, 0.003, pale=0.35)
        h.add(np.maximum(r - 0.021, np.abs(o[:, 2]) - 0.003), 0.002, pale=1.0)
    h.add(np.maximum(np.abs(egg(q, (0, 0.045, -0.012), (0.091, 0.11, 0.106))) - 0.004, np.abs(q[:, 1] - 0.058 - q[:, 2] * 0.1) - 0.008), 0.003, pale=0.25)
    join(c, h, 1.0, 0.004)


def tansy(c, pose):
    drop = SEAT_DROP if pose == "sitting" else -0.03
    dress, apron = 0.46, 0.88
    stout = V(1.0, 1, 1)
    skirt(c, drop, dress, (0.4, 0.38), (0.25, 0.235), 0, 2.2, pose, 0.045, top=1.06, waist=0.2)
    p, y = c.p - V(0, drop, 0), c.p[:, 1] - drop
    rx = curve([(0.9, 0.235), (1.02, 0.198), (1.15, 0.202), (1.3, 0.186), (1.38, 0.15), (1.44, 0.085), (1.49, 0.062)])
    rz = curve([(0.9, 0.215), (1.02, 0.182), (1.15, 0.178), (1.28, 0.15), (1.38, 0.1), (1.49, 0.062)])
    c.add(turned(p, 0.88, 1.46, rx, rz, 0, curve([(0.9, 0.01), (1.2, 0.012), (1.45, -0.02)])), 0.04, pale=dress)
    for s in (-1, 1):
        c.add(egg(p, (s * 0.08, 1.19, 0.12), (0.09, 0.08, 0.075)), 0.06, pale=dress)
        c.add(egg(p, (s * 0.145, 1.38, -0.02), (0.075, 0.05, 0.065)), 0.05, pale=dress)
    folds = 0.011 * np.sin(p[:, 0] * 40 + 1.3 * np.sin(y * 6)) * np.clip((1.02 - y) * 2, 0, 1)
    if pose == "sitting":
        q = c.p
        c.add(np.maximum(capsule(q, (0, 0.57, 0.05), (0, 0.55, 0.41), 0.19, 0.172) + folds, np.maximum(0.5 - q[:, 1], np.abs(q[:, 0]) - 0.19)), 0.015, pale=apron)
        front = curve([(0.12, 0.62), (0.4, 0.585), (0.6, 0.53)])
        c.add(np.maximum(np.abs(q[:, 2] - front(q[:, 1]) + q[:, 0] ** 2 * 1.6 + folds) * 0.75 - 0.007, np.maximum(np.abs(q[:, 0]) - 0.19, np.maximum(0.14 - q[:, 1], q[:, 1] - 0.58))), 0.03, pale=apron)
    else:
        z = curve([(0.2, 0.345), (0.5, 0.29), (0.8, 0.262), (0.95, 0.235), (1.04, 0.204), (1.17, 0.218), (1.34, 0.145)])
        wide = curve([(0.2, 0.27), (0.8, 0.225), (1.0, 0.185), (1.05, 0.13), (1.32, 0.105)])
        c.add(np.maximum(np.abs(p[:, 2] - z(y) + p[:, 0] ** 2 * 2.0 + folds) * 0.75 - 0.007, np.maximum(np.abs(p[:, 0]) - wide(y), np.maximum(0.2 - y, y - 1.32))), 0.012, pale=apron)
    c.add(np.maximum(np.abs(turned(p, 0.9, 1.2, 0.206, 0.19, 0, 0.012)) - 0.006, np.abs(y - 1.045) - 0.018), 0.006, pale=apron)
    for s in (-1, 1):
        c.add(egg(p, (s * 0.06, 1.05, -0.2), (0.06, 0.042, 0.025)), 0.008, pale=apron) # The bow behind.
        c.add(capsule(p, (s * 0.02, 1.04, -0.2), (s * 0.06, 0.78, -0.27), 0.012, 0.026), 0.01, pale=apron)
    wide_sh = lambda w: ((0.178, 1.375, -0.02), *w[1:])
    fold = ((0.178, 1.375, -0.02), (0.1, 1.045, 0.265), (1, -0.5, -0.5), (-0.9, -0.12, 0.2), (0, 0.1, -1), 0.5)
    left, right = posed(pose, fold, fold)
    for s, where in ((1, wide_sh(left) if s_ok(left) else left), (-1, right)):
        arm(c, s, where, dress, 0.072, 0.064, 0.046, drop=drop, linen=True)
    q = head(c, (0, 1.6 + drop, 0.0), 1.02, nod=-0.02, gaunt=0.0, wide=1.12, jaw=1.12, brow=0.7, nose=1.05, young=0.6, hollow=0.4, neck=1.15)
    c.add(egg(c.p, (0, 1.505 + drop, 0.035), (0.062, 0.03, 0.045)), 0.03, pale=SKIN)
    c.add(turned(p, 1.415, 1.47, curve([(1.415, 0.1), (1.47, 0.07)]), curve([(1.415, 0.09), (1.47, 0.066)]), 0, -0.016, lambda a, y: 0.04 * np.cos(14 * a)), 0.006, pale=LINEN)
    h = Clay(q)
    h.add(hair_cap(q, 0.066, -0.06, 0.012), pale=0.7)
    h.press(strands(q, (1, 0.1, 0.2), 260, 0.002))
    puff = 0.004 * np.cos(np.arctan2(q[:, 0], q[:, 2] + 0.03) * 16)
    h.add(egg(q, (0, 0.108, -0.035), (0.098, 0.062, 0.1)) + puff, 0.006, pale=0.95) # A mob cap,
    a = np.arctan2(q[:, 0], q[:, 2] + 0.03)
    r = np.sqrt(q[:, 0] ** 2 + (q[:, 2] + 0.03) ** 2)
    frill = q[:, 1] - 0.062 - 0.3 * (0.03 - q[:, 2]) * -0.35 - 0.007 * np.cos(a * 22)
    h.add(np.maximum(np.abs(frill) * 0.7 - 0.005, np.maximum(r - 0.118, 0.07 - r)), 0.004, pale=0.98) # and its frill.
    join(c, h, 1.0, 0.004)


def s_ok(where):
    return where[0] == SH


def small_arms(where, k, shoulder):
    s, w, *rest = where
    return (shoulder, tuple(np.array(w) * k), *rest)


def pip(c, pose):
    """Eight years old, with a bow too big for her."""
    k = 0.7
    drop = -0.27 if pose == "sitting" else 0.0
    dress, pinafore = 0.6, 0.92
    p, y = c.p - V(0, drop, 0), c.p[:, 1] - drop
    q = c.p
    if pose == "sitting":
        for s in (-1, 1):
            c.add(capsule(q, (s * 0.06, 0.37, 0), (s * 0.075, 0.36, 0.27), 0.085, 0.068), 0.05, pale=pinafore)
            c.add(capsule(q, (s * 0.075, 0.34, 0.27), (s * 0.075, 0.07, 0.27), 0.042, 0.034), 0.01, pale=0.4)
            c.add(capsule(q, (s * 0.075, 0.04, 0.26), (s * 0.085, 0.035, 0.37), 0.034, 0.028), 0.01, pale=0.25)
        flare = curve([(0.27, 0.225), (0.36, 0.2), (0.44, 0.12)])
        c.add(turned(q, 0.27, 0.44, flare, lambda h: flare(h) * 1.15, 0, 0.13, pleats(curve([(0.27, 0.08), (0.42, 0)]), [(9, 0.6), (14, 0.4)], 0.5)), 0.05, pale=pinafore)
    else:
        for s in (-1, 1): # Black stockings and buttoned boots.
            kick = s * 0.07 if pose == "dancing" else 0.0
            c.add(capsule(q, (s * 0.055, 0.5, 0), (s * 0.055, 0.08, kick), 0.05, 0.034), 0.02, pale=0.36)
            c.add(capsule(q, (s * 0.055, 0.04, kick - 0.015), (s * 0.065, 0.035, kick + 0.1), 0.034, 0.028), 0.012, pale=0.25)
        flare = curve([(0.31, 0.235), (0.45, 0.19), (0.6, 0.135), (0.7, 0.1), (0.76, 0.098)])
        c.add(turned(q, 0.31, 0.76, flare, lambda h: flare(h) * 0.94, 0, -0.005, pleats(curve([(0.31, 0.075), (0.6, 0.04), (0.74, 0)]), [(8, 0.6), (13, 0.5), (19, 0.2)], 0.9)), 0.02, pale=dress)
        c.add(turned(q, 0.36, 0.78, lambda h: flare(h) + 0.012, lambda h: flare(h) * 0.94 + 0.012, 0, -0.003, pleats(curve([(0.36, 0.08), (0.6, 0.045), (0.76, 0)]), [(9, 0.6), (15, 0.5)], 2.0)), 0.012, pale=pinafore)
    rx = curve([(0.68, 0.1), (0.78, 0.098), (0.9, 0.108), (0.96, 0.095), (1.0, 0.055), (1.03, 0.04)])
    c.add(turned(p, 0.66, 1.02, rx, curve([(0.68, 0.09), (0.9, 0.08), (0.97, 0.06), (1.03, 0.04)]), 0, curve([(0.68, 0), (1.0, -0.014)])), 0.02, pale=pinafore)
    ruffle = 0.012 * np.cos(np.arctan2(p[:, 2], np.abs(p[:, 0]) - 0.1) * 12)
    for s in (-1, 1):
        c.add(egg(p, (s * 0.115, 0.955, -0.012), (0.05, 0.036, 0.06)) + ruffle * 0.4, 0.015, pale=pinafore)
    c.add(turned(p, 0.975, 1.02, curve([(0.975, 0.075), (1.02, 0.046)]), curve([(0.975, 0.07), (1.02, 0.046)]), 0, -0.012, lambda a, h: 0.05 * np.cos(12 * a)), 0.005, pale=0.95)
    sh = (0.108, 0.95, -0.015)
    behind = (sh, (0.05, 0.71, -0.15), (1, -0.1, -0.4), (-0.7, -0.5, -0.2), (0, 0, -1), 0.5)
    left, right = posed(pose, behind, behind)
    if pose == "dancing": # By herself, arms out.
        left, right = [(sh, (0.36, 0.93, 0.06), (0, -1, -0.3), (1, 0.15, 0.1), (0, -1, 0), 0.2)] * 2
        right = mirror(right)
    elif pose == "sitting":
        left = small_arms((None, (0.08, 1.02, 0.25), *LAP[2:]), k, sh)
        right = mirror(left)
    elif pose == "reaching":
        right = mirror((sh, (0.08, 0.93, 0.33), (0.5, -1, 0), (-0.05, 0.15, 1), (-0.25, 1, 0), 0.2))
    for s, where in ((1, left), (-1, right)):
        shoulder = where[0]
        c.add(egg(c.p, (s * 0.128, 0.925 + drop, -0.01), (0.042, 0.052, 0.045)), 0.02, pale=dress)
        arm(c, s, where, dress, 0.046, 0.042, 0.036, drop=drop, small=0.68)
    q = head(c, (0, 1.115 + drop, 0.004), 0.93, nod=0.05, lean=0.1, gaunt=0.0, wide=1.04, jaw=0.98, brow=0.4, nose=0.72, young=1.4, hollow=0.15, neck=0.78)
    h = Clay(q)
    h.add(hair_cap(q, 0.062, -0.06, 0.013), pale=0.62)
    for s in (-1, 1): # Long ringlets.
        for i, (x, z) in enumerate(((0.076, 0.012), (0.08, -0.03), (0.06, -0.075), (0.022, -0.1))):
            way = q[:, 1] * 75 + i
            wave = V(1, 0, 0)[None] * (np.cos(way) * 0.006)[:, None] + V(0, 0, 1)[None] * (np.sin(way) * 0.006)[:, None]
            h.add(capsule(q + wave, (s * x, 0.0, z), (s * (x + 0.008), -0.16 - 0.012 * i, z - 0.012), 0.02, 0.012) + 0.002 * np.sin(q[:, 1] * 190 + 2 * np.arctan2(q[:, 0] - s * x, q[:, 2] - z)), 0.006, pale=0.62)
    h.press(strands(q, (0.9, 0.0, 0.4), 230, 0.0016))
    for s in (-1, 1): # The bow.
        o = turn_z(q - V(s * 0.062, 0.128, -0.02), -s * 0.32)
        loop = egg(o, (0, 0, 0), (0.07, 0.042, 0.024))
        h.add(np.maximum(loop, -egg(o, (s * 0.014, 0, 0), (0.03, 0.011, 0.06))) + 0.003 * np.cos(o[:, 1] * 150 + o[:, 0] * 40), 0.004, pale=0.97)
        h.add(capsule(q, (s * 0.012, 0.12, -0.03), (s * 0.062, 0.05, -0.1), 0.01, 0.018), 0.006, pale=0.95)
    h.add(egg(q, (0, 0.126, -0.02), (0.018, 0.02, 0.021)), 0.004, pale=0.9)
    join(c, h, 0.93, 0.004)


def odile(c, pose):
    drop = SEAT_DROP if pose == "sitting" else 0.0
    silk = 0.62
    skirt(c, drop, silk, (0.36, 0.4), (0.15, 0.14), 0.02, 3.1, pose, 0.07, sway=0.03, waist=0.098, train=0.9)
    p, y = c.p - V(0, drop, 0), c.p[:, 1] - drop
    # Bare shoulders, over a boned bodice.
    top = Clay(p)
    rx = curve([(0.95, 0.142), (1.05, 0.108), (1.09, 0.097), (1.22, 0.12), (1.33, 0.142), (1.39, 0.122), (1.44, 0.064), (1.5, 0.043)])
    rz = curve([(0.95, 0.125), (1.07, 0.086), (1.22, 0.1), (1.32, 0.092), (1.4, 0.062), (1.5, 0.042)])
    top.add(turned(p, 0.93, 1.5, rx, rz, 0, curve([(0.95, 0), (1.25, 0.006), (1.42, -0.022), (1.5, -0.022)])), pale=SKIN)
    for s in (-1, 1):
        top.add(egg(p, (s * 0.052, 1.235, 0.072), (0.052, 0.054, 0.05)), 0.045, pale=SKIN)
        top.add(egg(p, (s * 0.13, 1.38, -0.02), (0.045, 0.036, 0.042)), 0.045, pale=SKIN)
        top.cut(capsule(p, (s * 0.03, 1.405, 0.055), (s * 0.12, 1.418, 0.03), 0.004, 0.004), 0.012)
    edge = 1.285 + 0.03 * np.cos(p[:, 0] * 30) * (p[:, 2] > 0)
    clothed = np.clip((edge - y) / 0.008, 0, 1)
    top.press(-0.006 * clothed)
    top.paint(clothed, silk)
    join(c, top, 1.0, 0.015)
    c.add(np.maximum(np.abs(turned(p, 1.2, 1.4, 0.158, 0.112, 0, 0.004, lambda a, h: 0.04 * np.cos(17 * a))) - 0.007, np.abs(y - 1.295) - 0.02 - 0.006 * np.sin(p[:, 0] * 60)), 0.012, pale=0.82)
    low = ((0.15, 1.38, -0.02), (0.07, 0.965, 0.2), (1, -0.2, -0.6), (-0.75, -0.5, 0.3), (0, 0.1, -1), 0.4)
    heart = ((0.15, 1.38, -0.02), (0.13, 1.21, 0.19), (0.9, -1, 0), (-0.8, 0.62, -0.05), (0, 0, -1), 0.35)
    left, right = posed(pose, low, heart)
    for s, where in ((1, left), (-1, right)):
        if where[0] == SH: where = (low[0], *where[1:])
        if where[0] == mirror(LAP)[0]: where = (mirror(low)[0], *where[1:])
        c.add(egg(c.p, (s * 0.165, 1.33 + drop, -0.012), (0.052, 0.05, 0.055)) + 0.005 * np.cos(c.p[:, 1] * 90), 0.012, pale=silk)
        arm(c, s, where, 0.9, 0.038, 0.034, 0.026, drop=drop, bare=True)
    q = head(c, (0, 1.6 + drop, 0.0), 0.95, nod=0.1, lean=-0.1, gaunt=0.45, wide=0.95, jaw=0.88, brow=0.6, nose=0.8, young=0.45, hollow=0.45, neck=0.84)
    h = Clay(q)
    h.add(hair_cap(q, 0.074, -0.06, 0.012), pale=0.36)
    for s in (-1, 1): # Parted in the middle, in waves over the temples.
        h.add(egg(turn_z(q - V(s * 0.042, 0.078, 0.034), s * 0.55), (0, 0, 0), (0.046, 0.022, 0.036)), 0.012, pale=0.36)
        h.add(egg(q, (s * 0.07, 0.035, 0.004), (0.018, 0.036, 0.036)), 0.014, pale=0.36)
    h.add(egg(q, (0, 0.06, -0.112), (0.044, 0.044, 0.042)), 0.015, pale=0.36)
    h.press(0.0014 * np.sin(np.abs(q[:, 0]) * 150 + q[:, 1] * 230 + 2 * pseudo(q, 30)) + 0.0015 * pseudo(q, 70))
    for s in (-1, 1): # A curl before each ear, and a ribbon.
        h.add(capsule(q + np.stack([np.sin(q[:, 1] * 95) * 0.005, 0 * q[:, 0], np.cos(q[:, 1] * 95) * 0.004], 1), (s * 0.071, 0.01, 0.028), (s * 0.068, -0.085, 0.03), 0.008, 0.005), 0.004, pale=0.36)
        h.add(egg(turn_z(q - V(s * 0.034, 0.108, -0.09), -s * 0.4), (0, 0, 0), (0.036, 0.018, 0.012)), 0.004, pale=0.95)
        h.add(capsule(q, (s * 0.01, 0.1, -0.12), (s * 0.035, -0.17, -0.12), 0.008, 0.013) + 0.002 * np.sin(q[:, 1] * 80), 0.006, pale=0.95)
    h.add(np.maximum(np.abs(egg(q, (0, 0.037, -0.017), (0.09, 0.105, 0.108))) - 0.0035, np.abs(q[:, 1] - 0.095 + 0.35 * (0.05 - q[:, 2]) * 0.4) - 0.007), 0.003, pale=0.95)
    join(c, h, 0.95, 0.004)


def finch(c, pose):
    drop = SEAT_DROP if pose == "sitting" else 0.0
    coat = 0.44
    trousers(c, 0.4, pose)
    jacket(c, drop, coat, 0.186, 0.158, 0.03, pose, 0.72, 0, vest=0.7)
    cravat(c, drop, 0.35, bow=True)
    p = c.p - V(0, drop, 0)
    # Watch chain across the waistcoat.
    sag = 1.1 - 0.05 * np.cos(np.clip(p[:, 0] / 0.085, -1, 1) * np.pi / 2)
    c.add(np.maximum(np.maximum(np.abs(p[:, 1] - sag) - 0.004, np.abs(p[:, 0]) - 0.085), np.abs(c.d) - 0.006), 0.002, pale=1.0)
    pocket = ((0.176, 1.385, -0.02), (0.15, 1.1, 0.2), (1, -0.3, -0.7), (-0.75, -0.35, 0.05), (0, 0.1, -1), 0.6)
    left, right = posed(pose, pocket, ((0.176, 1.385, -0.02), *DOWN[1:]), True)
    for s, where in ((1, left), (-1, right)):
        arm(c, s, where, coat, 0.058, 0.051, 0.038, drop=drop)
    q = head(c, (0, 1.61 + drop, 0.0), 1.02, nod=-0.02, gaunt=0.15, wide=1.05, jaw=1.08, brow=1.0, nose=1.2)
    h = Clay(q)
    h.add(hair_cap(q, 0.055, -0.055, 0.007), pale=HAIR)
    h.press(strands(q, (0.3, 0.2, 0.9), 280, 0.0018))
    h.add(mustache(q, 0.046, 0.0098, 0.02), 0.003, pale=0.3)
    hat(h, (0, 0.072, -0.016), (0, 1, -0.1), 0.084, 0.108, 0.03, 0.26, True, 0.02, 1.17)
    join(c, h, 1.0, 0.004)


def stranger(c, pose):
    """Tall, and under one long veil. There is a face beneath it, more or less."""
    p, y = c.p, c.p[:, 1]
    drop = -0.5 if pose == "sitting" else 0.0
    gauze = 0.62
    q = p - V(0, drop, 0)
    top = 2.12
    if pose == "sitting":
        skirt(c, drop, gauze, seed=1.0, pose=pose)
    folds = pleats(curve([(0, 0.085), (0.8, 0.06), (1.5, 0.045), (1.75, 0.03), (1.95, 0.012), (top, 0)]), [(8, 0.6), (13, 0.5), (21, 0.3)], 0.8, 0.9)
    rx = curve([(0, 0.4), (0.5, 0.31), (1.0, 0.25), (1.35, 0.235), (1.6, 0.222), (1.7, 0.19), (1.8, 0.12), (1.88, 0.103), (1.98, 0.1), (2.06, 0.086), (2.1, 0.062), (2.118, 0.036), (top + 0.008, 0.01)])
    rz = curve([(0, 0.44), (0.5, 0.32), (1.0, 0.22), (1.35, 0.17), (1.6, 0.14), (1.72, 0.125), (1.82, 0.116), (1.98, 0.12), (2.06, 0.102), (2.1, 0.074), (2.118, 0.043), (top + 0.008, 0.012)])
    cz = curve([(0, -0.12), (0.6, -0.04), (1.2, 0), (1.7, -0.01), (2.0, -0.005)])
    c.add(turned(q if pose == "sitting" else p, 1.02 if pose == "sitting" else -0.01, top + 0.01, rx, rz, 0, cz, folds), 0.03, pale=gauze, thin=0.25)
    # Arms under the cloth: hands folded, or one held out.
    if pose == "reaching":
        c.add(capsule(q, (-0.17, 1.6, 0), (-0.13, 1.48, 0.55), 0.07, 0.05) + 0.006 * np.sin(q[:, 2] * 50), 0.06, pale=gauze, thin=0.25)
        c.add(np.maximum(np.abs(q[:, 0] + 0.14 + 0.012 * np.sin(q[:, 2] * 40 + q[:, 1] * 6)) * 0.8 - 0.009, np.maximum(np.abs(q[:, 2] - 0.3) - 0.27, np.maximum(q[:, 1] - 1.5, 0.75 + 0.8 * np.abs(q[:, 2] - 0.25) - q[:, 1]))), 0.03, pale=gauze, thin=0.8)
        hand(c, (-0.13, 1.475, 0.58), (0.05, -0.12, 1), (0.2, 1, 0), 0.25, 1.12, thumb=1)
    else:
        c.add(egg(q, (0, 1.24, 0.17), (0.12, 0.06, 0.075)), 0.09, pale=gauze, thin=0.25)
    under = Clay(p)
    r = turn_x((p - V(0, 1.935 + drop, 0.022)) / 1.12, -0.12)
    under.add(egg(r, (0, -0.02, 0.02), (0.06, 0.095, 0.075)), pale=gauze + 0.1)
    under.add(capsule(r, (0, 0.02, 0.085), (0, -0.028, 0.105), 0.008, 0.011), 0.02, pale=gauze + 0.2)
    under.add(egg(r, (0, -0.095, 0.058), (0.022, 0.016, 0.02)), 0.03, pale=gauze + 0.1)
    for s in (-1, 1):
        under.add(egg(r, (s * 0.042, -0.018, 0.058), (0.022, 0.018, 0.022)), 0.025, pale=gauze + 0.1)
        under.add(capsule(r, (s * 0.038, 0.028, 0.072), (0, 0.032, 0.085), 0.011, 0.012), 0.02, pale=gauze + 0.1)
    join(c, under, 1.12, 0.02)
    for s in (-1, 1):
        c.cut(egg(r, (s * 0.032, 0.004, 0.105), (0.023, 0.018, 0.024)) * 1.12, 0.018)
        c.paint(1.1 * near(r, (s * 0.032, 0.002, 0.082), 0.027), 0.05)
    c.cut(egg(r, (0, -0.066, 0.108), (0.022, 0.011, 0.014)) * 1.12, 0.014)
    c.paint(0.8 * near(r, (0, -0.066, 0.092), 0.019), 0.1)


FIGURES = {f.__name__: f for f in (adelaide, josiah, ambrose, tansy, pip, odile, finch, stranger)}
POSES = ("standing", "sitting", "reaching", "dancing")
#            neck, waist, head's middle when standing; how far they come down to sit
JOINTS = {"pip": (1.02, 0.72, 1.12, -0.27), "stranger": (1.8, 1.1, 1.94, -0.5), "tansy": (1.46, 0.97, 1.57, -0.39)}


def field(who, pose):
    def at(p):
        out = Clay(p.astype(np.float32))
        FIGURES[who](out, pose)
        return out
    return at


def in_parts(make, p, count=250000):
    done = [make(p[i:i + count]) for i in range(0, len(p), count)]
    return [np.concatenate([getattr(d, k) for d in done]) for k in ("d", "pale", "thin")]


def sculpt(job):
    who, pose = job
    make = field(who, pose)
    low, high = np.array([-0.72, -0.03, -0.95]), np.array([0.72, 2.2 if who == "stranger" else 1.92, 0.8])
    n = np.ceil((high - low) / STEP).astype(int) // 4 * 4 + 4
    # Look at every fourth point first, then only near the surface.
    axes = [low[i] + np.arange(0, n[i], 4) * STEP + STEP * 1.5 for i in range(3)]
    coarse = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
    d = in_parts(make, coarse)[0]
    busy = np.abs(d) < STEP * 11
    whole = np.repeat(np.repeat(np.repeat(np.sign(d).reshape([len(a) for a in axes]).astype(np.float32), 4, 0), 4, 1), 4, 2)
    offsets = np.stack(np.meshgrid(*[np.arange(4)] * 3, indexing="ij"), -1).reshape(-1, 3)
    corner = np.stack(np.unravel_index(np.nonzero(busy)[0], [len(a) for a in axes]), -1) * 4
    cells = (corner[:, None] + offsets[None]).reshape(-1, 3)
    whole[tuple(cells.T)] = in_parts(make, low + cells * STEP)[0]
    points, faces, _, _ = marching_cubes(whole, 0.0)
    points = points * STEP + low
    # Leave out the flat underside.
    keep = ~(points[faces][:, :, 1] < 0.004).all(1)
    faces = faces[keep]
    joints = JOINTS.get(who, (1.49, 1.06, 1.61, SEAT_DROP))
    drop = joints[3] if pose == "sitting" else (-0.0)
    middle = np.array([0, joints[2] + drop, 0])
    # Swell the head before thinning, so that the face keeps its triangles.
    inner, swell = 0.17, 3.0 if who != "stranger" else 2.0
    away = points - middle
    r = np.linalg.norm(away, axis=1, keepdims=True) + 1e-9
    grown = middle + away / r * np.where(r < inner, r * swell, r + inner * (swell - 1))
    target = 12500 if pose == "standing" else 10500
    slim, faces = fast_simplification.simplify(grown.astype(np.float32), faces.astype(np.int32), target_count=target, agg=4)
    away = slim - middle
    r = np.linalg.norm(away, axis=1, keepdims=True) + 1e-9
    points = middle + away / r * np.where(r < inner * swell, r / swell, r - inner * (swell - 1))
    e = 0.0025
    slope = np.stack([in_parts(make, points + np.eye(3)[i] * e)[0] - in_parts(make, points - np.eye(3)[i] * e)[0] for i in range(3)], -1)
    normal = slope / (np.linalg.norm(slope, axis=1, keepdims=True) + 1e-9)
    d, pale, thin = in_parts(make, points)
    points = points - normal * np.clip(d, -0.003, 0.003)[:, None]
    # Windings: marching cubes and the slope must agree.
    a, b, c = (points[faces[:, i]] for i in range(3))
    face = np.cross(b - a, c - a)
    if (np.einsum("ij,ij->i", face, normal[faces].sum(1)) > 0).mean() < 0.5:
        faces = faces[:, ::-1]
    open_ = np.ones(len(points))
    for h, w in ((0.012, 0.3), (0.03, 0.35), (0.08, 0.45)):
        open_ -= w * np.clip(1 - in_parts(make, points + normal * h)[0] / h, 0, 1)
    neck = joints[0] + drop
    turn = np.clip((points[:, 1] - neck + 0.03) / 0.07, 0, 1) * (np.abs(points[:, 0]) < 0.2) * (points[:, 2] < 0.2)
    turn *= 1 - np.clip(thin, 0, 1) * np.clip((middle[1] - points[:, 1]) / 0.1, 0, 1)
    colors = np.clip(np.stack([pale, open_, thin, turn], 1), 0, 1)
    write(FOLDER / f"{who}_{pose}.glb", points, normal, colors, faces)
    print(f"{who} {pose}: {len(points)} points, {len(faces)} triangles", flush=True)
    return who, pose, dict(neck=round(neck, 3), waist=round(joints[1] + drop, 3), eyes=round(middle[1], 3))


def write(path, points, normals, colors, faces):
    faces = faces[:, ::1].astype("<u2").reshape(-1)
    parts = [points.astype("<f4"), normals.astype("<f4"), (colors * 255 + 0.5).astype("u1"), faces]
    blob, views = b"", []
    for i, part in enumerate(parts):
        raw = part.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(raw), "target": 34963 if i == 3 else 34962})
        blob += raw + b"\0" * (-len(raw) % 4)
    n = len(points)
    head = {"asset": {"version": "2.0", "generator": "haunted_ghosts.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "Ghost"}],
        "meshes": [{"name": path.stem, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3}]}],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": n, "type": "VEC3", "min": points.min(0).astype(float).round(5).tolist(), "max": points.max(0).astype(float).round(5).tolist()},
            {"bufferView": 1, "componentType": 5126, "count": n, "type": "VEC3"},
            {"bufferView": 2, "componentType": 5121, "normalized": True, "count": n, "type": "VEC4"},
            {"bufferView": 3, "componentType": 5123, "count": len(faces), "type": "SCALAR"}],
        "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(head, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def main():
    who = [a for a in sys.argv[1:] if not a.startswith("--")] or list(FIGURES)
    poses = [a[7:] for a in sys.argv[1:] if a.startswith("--pose=")] or POSES
    jobs = [(w, pose) for w in who for pose in poses if not (w == "stranger" and pose == "dancing")]
    path = ROOT / "data/haunted_ghosts.json"
    known = json.loads(path.read_text()) if path.exists() else {}
    with ProcessPoolExecutor(3) as pool:
        for w, pose, joints in pool.map(sculpt, jobs):
            known.setdefault(w, {})[pose] = joints
    path.write_text("{\n" + ",\n".join(f"  {json.dumps(w)}: {json.dumps(known[w])}" for w in FIGURES if w in known) + "\n}\n")


if __name__ == "__main__":
    main()
