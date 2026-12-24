#!/usr/bin/env python3
"""Models the people who turn up in the camera girl's pictures at the Lull.

  tools/jazz_club/camera_people.py            Writes art/models/jazz_camera_people.glb and data/jazz_club/camera_people.json
  tools/jazz_club/camera_people.py look DIR   Draws them to PNG files instead, to look at

They are only ever seen blurred, in black and white, so what counts is how they sit and stand.
Each is a set of soft shapes melted together. Vertex colors hold how light the cloth is, how far a
point turns with the head, and how much it moves. Seated people have their origin on top of the
cushion, the others on the ground, and all face +Z.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SKIN, SUIT, DARK, SHIRT, HAIR, SHOE, GOWN, JACKET, BRASS, STOCKING = 0.62, 0.17, 0.09, 0.86, 0.07, 0.06, 0.42, 0.8, 0.6, 0.45
V = lambda *a: np.array(a, float)


def unit(v):
    return v / (np.linalg.norm(v) + 1e-9)


def bend(a, c, upper, lower, hint):
    """Where an elbow or a knee is, between a and c, bent toward the hint."""
    way = c - a
    long = min(np.linalg.norm(way), (upper + lower) * 0.999)
    way = unit(way)
    c = a + way * long
    along = (upper ** 2 - lower ** 2 + long ** 2) / (2 * long)
    out = np.sqrt(max(upper ** 2 - along ** 2, 0))
    side = unit(hint - way * hint.dot(way))
    return a + way * along + side * out, c


class Body:
    def __init__(self):
        self.parts = [] # (distance function, tone or function, head share, movement, how softly it joins)
        self.neck = V(0, 1.5, 0)

    def add(self, f, tone, head=0.0, move=0.1, soft=0.02):
        self.parts.append((f, tone, head, move, soft))

    def limb(self, a, c, ra, rc, tone, **k):
        a, c = np.array(a, float), np.array(c, float)
        ab = c - a
        dd = ab.dot(ab) + 1e-9
        def f(p):
            t = np.clip(((p - a) @ ab) / dd, 0, 1)
            return np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (ra + (rc - ra) * t)
        self.add(f, tone, **k)

    def egg(self, at, size, tone, frame=np.eye(3), **k):
        """An ellipsoid. `frame` has its axes as rows."""
        at, size = np.array(at, float), np.array(size, float)
        def f(p):
            q = (p - at) @ frame.T
            k0 = np.linalg.norm(q / size, axis=1)
            k1 = np.linalg.norm(q / size ** 2, axis=1) + 1e-9
            return np.where(k0 < 1e-6, -size.min(), k0 * (k0 - 1) / k1)
        self.add(f, tone, **k)

    def slab(self, a, c, wa, wc, flat, tone, side, **k):
        """A limb that is wider than deep: a chest, a lap. `side` is the wide way."""
        a, c = np.array(a, float), np.array(c, float)
        ab, side = c - a, unit(np.array(side, float))
        dd = ab.dot(ab)
        def f(p):
            t = np.clip(((p - a) @ ab) / dd, 0, 1)
            q = p - a - t[:, None] * ab
            x = q @ side
            q = q + ((flat - 1) * x)[:, None] * side
            return np.linalg.norm(q, axis=1) - (wa + (wc - wa) * t) * flat
        self.add(f, tone, **k)

    def disc(self, at, up, radius, thick, tone, stretch=1.0, forward=V(0, 0, 1), **k):
        at, up = np.array(at, float), unit(np.array(up, float))
        ahead = unit(forward - up * forward.dot(up))
        across = np.cross(up, ahead)
        def f(p):
            q = p - at
            h = q @ up
            r = np.hypot(q @ across, (q @ ahead) / stretch)
            dx, dy = r - radius, np.abs(h - 0.10 * (q @ across) ** 2 / radius) - thick
            return np.minimum(np.maximum(dx, dy), 0) + np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) - 0.004
        self.add(f, tone, **k)

    def field(self, p):
        """Distance, tone, head share and movement at each point."""
        d = np.full(len(p), 9.0)
        near = np.full(len(p), 9.0)
        tone, head, move = np.zeros(len(p)), np.zeros(len(p)), np.zeros(len(p))
        for f, t, h, m, soft in self.parts:
            e = f(p)
            mix = np.maximum(soft - np.abs(d - e), 0) / soft
            d = np.minimum(d, e) - mix * mix * soft / 4
            nearer = e < near
            near = np.where(nearer, e, near)
            tone = np.where(nearer, t(p) if callable(t) else t, tone)
            head = np.where(nearer, h, head)
            move = np.where(nearer, m, move)
        return d, tone, head, move

    def distance(self, p):
        return self.field(p)[0]


def person(woman=False, hip=V(0, 0.94, 0), spine=V(0, 1, 0), face=V(0, 0, 1), chest=V(0, 0, 1), hands=(None, None), feet=(None, None), knees=(V(0, 0, 1),) * 2, elbows=None,
           suit=SUIT, hat=False, white=False, gown=GOWN, seated=False, hair="roll", wrap=False, body=None, at=V(0, 0, 0), size=1.0, nod=0.0):
    b = body or Body()
    k = size * (0.94 if woman else 1.0)
    spine, chest, face = unit(spine), unit(chest), unit(face)
    right = unit(np.cross(spine, chest)) # The person's left, which is +X when they face +Z.
    front = np.cross(right, spine)
    hip = at + hip
    wide = 0.165 if woman else 0.195
    neck = hip + spine * 0.565 * k
    shoulders = [hip + spine * 0.498 * k + right * s * wide * k for s in (-1, 1)]
    hips = [hip + right * s * 0.09 * k for s in (-1, 1)]
    upper, lower, thigh, shank = 0.285 * k, 0.255 * k, 0.43 * k, 0.42 * k
    main = gown if woman else (JACKET if white else suit)
    legs = STOCKING if woman else (DARK if white else suit * 0.95)

    def front_of(p):
        """The shirt, the tie and the lapels."""
        q = p - hip
        up, x, z = (q @ spine) / k, (q @ right) / k, q @ front
        opening = 0.075 * np.clip((up - 0.22) / 0.3, 0, 1)
        shirt = (np.abs(x) < opening) & (z > 0.02) & (up > 0.2)
        tie = (np.abs(x) < 0.018 + 0.012 * np.clip((0.5 - up) / 0.3, 0, 1)) & shirt
        if white:
            tie = (np.abs(x) < 0.05) & (np.abs(up - 0.5) < 0.022) & shirt
        lapel = (np.abs(x) < opening + 0.035) & ~shirt & (z > 0.02) & (up > 0.2)
        return np.where(tie, 0.12, np.where(shirt, SHIRT, np.where(lapel, main * (0.8 if white else 1.5), main)))

    def neckline(p):
        q = p - hip
        up, x, z = (q @ spine) / k, (q @ right) / k, q @ front
        return np.where((up > 0.44 - 0.10 * np.clip(1 - np.abs(x) / 0.1, 0, 1) * (z > 0)) & (np.abs(x) < 0.12), SKIN, main)

    cloth = neckline if woman else front_of
    waist = 0.105 if woman else 0.142
    b.slab(hip + spine * 0.02, hip + spine * 0.2 * k, 0.155 * k if woman else 0.15 * k, waist * k, 0.72, cloth, right, move=0.12)
    b.slab(hip + spine * 0.2 * k, hip + spine * 0.4 * k + front * 0.01, waist * k, (0.135 if woman else 0.168) * k, 0.72, cloth, right, move=0.2, soft=0.05)
    for s in shoulders: # From the neck down to each shoulder.
        b.limb(neck - spine * 0.045, s - spine * 0.004, 0.06 * k, 0.052 * k, cloth, move=0.25, soft=0.07)
    if woman:
        for s in (-1, 1):
            b.egg(hip + spine * 0.375 * k + right * s * 0.062 + front * 0.075, V(0.062, 0.062, 0.055) * k, cloth, move=0.2, soft=0.04)
    else: # The front of the jacket, and its skirts over the hips.
        b.limb(hip + spine * 0.38 * k + front * 0.045, hip + spine * 0.05 + front * 0.05, 0.09 * k, 0.095 * k, cloth, move=0.16, soft=0.06)
        b.slab(hip + spine * 0.24 * k - front * 0.005, hip + spine * (0.05 if seated else -0.03) - front * (0.03 if seated else 0.0), 0.15 * k, 0.178 * k, 0.72, cloth, right, move=0.14, soft=0.05)

    # The head, on a neck that leans the way they look.
    level = unit(face - spine * face.dot(spine) * 0.4)
    top = unit(unit(spine * 0.5 + V(0, 1, 0)) - level * nod)
    ahead = unit(level - top * level.dot(top))
    across = np.cross(top, ahead)
    frame = np.stack([across, top, ahead])
    skull = neck + top * 0.142 * k + ahead * 0.028
    b.neck = neck
    b.limb(neck - spine * 0.05, skull - top * 0.05, 0.052 * k, 0.05 * k, SKIN, head=0.4, move=0.35, soft=0.03)
    h = dict(head=1.0, move=0.55)
    b.egg(skull + top * 0.012, V(0.076, 0.098, 0.094) * k, SKIN, frame, soft=0.02, **h)
    b.egg(skull - top * 0.058 + ahead * 0.026, V(0.052, 0.058, 0.058) * k, SKIN, frame, soft=0.03, **h) # The jaw.
    b.limb(skull + top * 0.012 + ahead * 0.092, skull - top * 0.022 + ahead * 0.108, 0.009, 0.013, SKIN * 1.08, soft=0.018, **h) # The nose.
    for s in (-1, 1):
        b.egg(skull + across * s * 0.032 + top * 0.012 + ahead * 0.088, V(0.02, 0.01, 0.01), 0.42, frame, soft=0.012, **h)
        b.limb(skull + across * s * 0.05 + top * 0.032 + ahead * 0.079, skull + across * s * 0.014 + top * 0.034 + ahead * 0.092, 0.005, 0.004, 0.36, soft=0.008, **h)
        b.egg(skull + across * s * 0.077 - top * 0.002 - ahead * 0.004, V(0.012, 0.03, 0.018), SKIN * 0.9, frame, soft=0.01, **h)
    b.egg(skull - top * 0.052 + ahead * 0.082, V(0.02, 0.006, 0.01), 0.24 if woman else 0.48, frame, soft=0.008, **h)
    if woman:
        b.egg(skull + top * 0.03 - ahead * 0.026, V(0.09, 0.094, 0.092) * k, HAIR, frame, soft=0.012, **h)
        if hair == "roll": # Swept up in front, long and turned under behind.
            b.limb(skull + across * 0.05 + top * 0.1 + ahead * 0.05, skull - across * 0.05 + top * 0.105 + ahead * 0.045, 0.034, 0.034, HAIR, soft=0.02, **h)
            b.limb(skull - ahead * 0.06 + top * 0.02, skull - ahead * 0.07 - top * 0.11, 0.075, 0.062, HAIR, soft=0.03, **h)
            b.limb(skull - ahead * 0.055 - top * 0.125 - across * 0.06, skull - ahead * 0.055 - top * 0.125 + across * 0.06, 0.042, 0.042, HAIR, soft=0.03, **h)
        else: # Pinned up, with a flower.
            b.egg(skull - ahead * 0.095 - top * 0.02, V(0.055, 0.05, 0.045), HAIR, frame, soft=0.02, **h)
            b.egg(skull + across * 0.085 + top * 0.035 - ahead * 0.02, V(0.022, 0.034, 0.034), 0.9, frame, soft=0.006, **h)
    elif hat:
        rim = skull + top * 0.058
        b.egg(skull + top * 0.02 - ahead * 0.02, V(0.083, 0.08, 0.092) * k, HAIR, frame, soft=0.008, **h)
        b.disc(rim, top + ahead * 0.10, 0.128, 0.004, suit * 1.5, 1.14, ahead, soft=0.012, **h)
        b.slab(rim + top * 0.005, rim + top * 0.044 - ahead * 0.004, 0.084, 0.062, 1.2, lambda p: np.where((p - rim) @ top < 0.032, suit * 0.6, suit * 1.6), ahead, soft=0.014, **h)
    else:
        b.egg(skull + top * 0.036 - ahead * 0.02, V(0.083, 0.086, 0.094) * k, HAIR, frame, soft=0.008, **h)
        b.limb(skull + across * 0.03 + top * 0.108 + ahead * 0.055, skull - across * 0.045 + top * 0.108 + ahead * 0.05, 0.018, 0.016, HAIR, soft=0.02, **h)

    # Arms.
    for i, s in enumerate((-1, 1)):
        hand = hands[i]
        if hand is None:
            hand = shoulders[i] - V(0, 0.5 * k, 0) + right * s * 0.05 + front * 0.06
        else:
            hand = at + hand
        hint = elbows[i] if elbows else right * s * 0.3 - front * 0.5 - spine * 0.7
        elbow, hand = bend(shoulders[i], hand, upper, lower, hint)
        tone = SKIN if woman else main
        if woman:
            b.limb(shoulders[i], shoulders[i] + (elbow - shoulders[i]) * 0.42, 0.057 * k, 0.05 * k, main, move=0.3, soft=0.03)
        b.limb(shoulders[i], elbow, (0.045 if woman else 0.062) * k, (0.037 if woman else 0.052) * k, tone, move=0.4, soft=0.03)
        b.limb(elbow, hand, (0.036 if woman else 0.05) * k, (0.024 if woman else 0.041) * k, tone, move=0.7, soft=0.02)
        way = unit(hand - elbow)
        if not woman:
            b.limb(hand, hand + way * 0.015, 0.032, 0.032, SHIRT, move=0.8, soft=0.006)
        b.limb(hand + way * 0.025, hand + way * 0.075, 0.029 * k, 0.026 * k, SKIN, move=1.0, soft=0.02)
        b.limb(hand + way * 0.075, hand + way * 0.13 + V(0, -0.012, 0), 0.024 * k, 0.012 * k, SKIN, move=1.0, soft=0.02)

    # Legs.
    ends = []
    for i, s in enumerate((-1, 1)):
        foot = at + (feet[i] if feet[i] is not None else V(s * 0.1, 0.08, 0.02))
        knee, foot = bend(hips[i], foot, thigh, shank, knees[i])
        ends.append((knee, foot))
        b.limb(hips[i], knee, (0.082 if woman else 0.088) * k, (0.056 if woman else 0.066) * k, main if woman else legs, move=0.08, soft=0.04)
        b.limb(knee, foot, (0.05 if woman else 0.064) * k, (0.032 if woman else 0.056) * k, legs, move=0.05, soft=0.03)
        toe = unit(knees[i] * V(1, 0, 1) + V(0, 0, 1e-4))
        b.limb(foot + V(0, -0.045, 0) - toe * 0.03, foot + V(0, -0.058, 0) + toe * 0.13, 0.034, 0.026 if woman else 0.036, SHOE, move=0.0, soft=0.02)
        if woman:
            b.limb(foot + V(0, -0.02, 0) - toe * 0.045, foot + V(0, -0.075, 0) - toe * 0.05, 0.018, 0.01, SHOE, move=0.0, soft=0.01)
    if woman:
        if seated: # The skirt lies over both knees and falls below them.
            lap = (ends[0][0] + ends[1][0]) / 2
            b.slab(hip, lap + V(0, 0.005, 0), 0.165 * k, 0.15 * k, 0.55, main, right, move=0.08, soft=0.05)
            fall = (ends[0][1] + ends[1][1]) / 2
            hem = lap + (fall - lap) * 0.42
            b.slab(lap, hem, 0.145 * k, 0.15 * k, 0.55, main, right, move=0.14, soft=0.05)
        else:
            low = at + V((hip - at)[0], 0.44 * k, (hip - at)[2])
            def skirt(p, a=hip + V(0, 0.08, 0), c=low):
                t = np.clip((a[1] - p[:, 1]) / (a[1] - c[1]), 0, 1)
                q = p - (a + t[:, None] * (c - a))
                turn = np.arctan2(q[:, 0], q[:, 2])
                r = np.hypot(q[:, 0], q[:, 2] * 1.12)
                wide_here = 0.125 + 0.13 * t ** 0.9 + 0.012 * t * np.sin(turn * 9) + 0.006 * t * np.sin(turn * 17 + 2)
                over = np.maximum(p[:, 1] - a[1], c[1] - p[:, 1])
                return np.maximum((r - wide_here) * 0.9, over)
            b.add(skirt, main, move=0.12, soft=0.05)
    return b


def horn(b, mouth, way, long, bell, tone=BRASS):
    """A trumpet or a clarinet held to the mouth."""
    way = unit(way)
    b.limb(mouth, mouth + way * long * 0.75, 0.011, 0.013, tone, move=0.7, soft=0.004)
    b.limb(mouth + way * long * 0.7, mouth + way * long * 0.93, 0.013, 0.022, tone, move=0.8, soft=0.01)
    b.disc(mouth + way * long, way, bell, 0.012, tone, move=0.8, soft=0.05)


def cast():
    """Everyone, by name. Heights of tables are about 0.29 above a chair and 0.33 above a stool."""
    all_ = {}
    side = V(1, 0, 0)
    foot = lambda x, y, z: V(x, y, z)
    # At a table: cushion 0.46 above the ground, tabletop 0.29 above the cushion.
    all_["sit_lean"] = person(hip=V(0, 0.09, 0.0), spine=V(0.03, 1, 0.34), face=V(0.25, -0.12, 1), hands=(V(-0.14, 0.325, 0.42), V(0.16, 0.325, 0.38)), feet=(foot(-0.14, -0.38, 0.28), foot(0.13, -0.38, 0.44)), seated=True, nod=-0.12)
    all_["sit_back"] = person(hip=V(0, 0.09, 0.05), spine=V(-0.06, 1, -0.2), face=V(0.6, 0.0, 1), chest=V(0.12, 0, 1), hands=(V(-0.12, 0.17, 0.3), V(0.2, 0.33, 0.36)), feet=(foot(-0.1, -0.38, 0.52), foot(0.16, -0.38, 0.36)), hat=True, seated=True, suit=0.22)
    all_["sit_woman"] = person(True, hip=V(0, 0.085, 0.0), spine=V(0.04, 1, 0.2), face=V(-0.35, 0.0, 1), hands=(V(-0.1, 0.48, 0.3), V(0.14, 0.325, 0.36)), elbows=(V(-0.3, -1, 0.5), V(0.5, -0.8, -0.2)), feet=(foot(-0.03, -0.38, 0.36), foot(0.08, -0.37, 0.34)), seated=True)
    all_["sit_turned"] = person(True, hip=V(0, 0.085, 0.0), spine=V(0.16, 1, 0.12), face=V(1, 0.03, 0.55), chest=V(0.45, 0, 1), hands=(V(0.05, 0.325, 0.38), V(0.33, 0.33, 0.3)), feet=(foot(-0.02, -0.38, 0.38), foot(0.08, -0.38, 0.42)), seated=True, hair="up", gown=0.12)
    # At the bar: cushion 0.72 or so above the ground.
    all_["stool_man"] = person(hip=V(0, 0.09, 0.0), spine=V(0, 1, 0.36), face=V(0.2, -0.1, 1), hands=(V(-0.13, 0.41, 0.45), V(0.17, 0.41, 0.42)), feet=(foot(-0.16, -0.38, 0.28), foot(0.15, -0.38, 0.27)), hat=True, seated=True, suit=0.13)
    all_["stool_woman"] = person(True, hip=V(0, 0.085, 0.0), spine=V(-0.05, 1, 0.14), face=V(-0.75, 0.0, 1), chest=V(-0.2, 0, 1), hands=(V(-0.15, 0.41, 0.4), V(0.13, 0.4, 0.4)), feet=(foot(-0.02, -0.36, 0.33), foot(0.09, -0.3, 0.38)), seated=True, gown=0.3)
    # Standing.
    all_["stand_man"] = person(hip=V(0.015, 0.93, 0), spine=V(-0.02, 1, -0.03), face=V(0.3, 0, 1), hands=(V(-0.22, 0.98, 0.1), V(0.13, 1.19, 0.27)), feet=(foot(-0.11, 0.08, 0.0), foot(0.13, 0.08, 0.08)), hat=True, suit=0.2)
    all_["stand_woman"] = person(True, hip=V(-0.02, 0.88, 0), spine=V(0.03, 1, -0.02), face=V(-0.4, 0, 1), hands=(V(-0.1, 1.02, 0.2), V(0.08, 1.0, 0.21)), feet=(foot(-0.05, 0.1, 0.0), foot(0.07, 0.1, 0.05)), gown=0.5)
    all_["stand_light"] = person(True, hip=V(0.02, 0.88, 0), spine=V(-0.03, 1, 0.0), face=V(0.2, -0.05, 1), hands=(None, V(0.1, 1.0, 0.19)), feet=(foot(-0.05, 0.1, 0.03), foot(0.07, 0.1, 0.0)), gown=0.78)
    all_["lean_man"] = person(hip=V(0, 0.92, -0.12), spine=V(0.02, 1, 0.3), face=V(-0.8, 0, 1), hands=(V(-0.16, 1.13, 0.34), V(0.18, 1.13, 0.32)), feet=(foot(-0.12, 0.08, -0.16), foot(0.1, 0.17, 0.12)), suit=0.15)
    all_["waiter"] = person(hip=V(0, 0.94, 0), spine=V(0, 1, 0), face=V(-0.2, 0, 1), hands=(V(-0.2, 0.95, 0.04), V(0.22, 1.33, 0.2)), elbows=(V(-1, -0.4, -0.6), V(0.7, -1, -0.1)), feet=(foot(-0.08, 0.08, -0.14), foot(0.09, 0.08, 0.2)), white=True)
    all_["waiter"].disc(V(0.23, 1.45, 0.3), V(0, 1, 0), 0.19, 0.006, 0.7, move=0.9, soft=0.004)
    for x, z, h in ((0.17, 0.33, 0.12), (0.28, 0.24, 0.15), (0.3, 0.37, 0.1)):
        all_["waiter"].limb(V(x, 1.47, z), V(x, 1.45 + h, z), 0.022, 0.028, 0.75, move=0.9, soft=0.004)
    pair = person(hip=V(-0.02, 0.94, -0.2), spine=V(0, 1, 0.05), face=V(0.55, -0.1, 0.8), hands=(V(-0.42, 1.28, 0.14), V(0.1, 1.18, 0.24)), elbows=(V(-1, -0.6, -0.2), V(1, -0.3, 0)), feet=(foot(-0.12, 0.08, -0.2), foot(0.1, 0.08, -0.06)), suit=0.12)
    neck = pair.neck
    person(True, hip=V(0.02, 0.89, 0.16), spine=V(0, 1, -0.03), face=V(0.6, 0.0, -1), chest=V(0, 0, -1), hands=(V(0.18, 1.42, -0.17), V(-0.43, 1.27, 0.12)), elbows=(V(1, -0.5, 0.2), V(-1, -0.6, 0.2)), feet=(foot(0.12, 0.1, 0.12), foot(-0.05, 0.1, 0.3)), knees=(V(0, 0, -1),) * 2, gown=0.55, body=pair)
    pair.neck = neck
    pair.parts = [(f, t, 0.0, m, s) for f, t, h, m, s in pair.parts]
    all_["dance"] = pair
    # The band.
    p = person(hip=V(0, 0.09, 0.0), spine=V(0, 1, 0.08), face=V(0.1, -0.15, 1), hands=(V(-0.04, 0.28, 0.33), V(0.05, 0.42, 0.33)), feet=(foot(-0.16, -0.38, 0.32), foot(0.15, -0.38, 0.38)), seated=True, suit=0.14)
    reed = p.neck + V(0, 0.075, 0.15) # A tenor, held in front.
    p.limb(reed, reed + V(0, -0.02, 0.08), 0.012, 0.014, BRASS, move=0.6, soft=0.004)
    p.limb(reed + V(0, -0.02, 0.08), V(0.02, 0.14, 0.32), 0.018, 0.04, BRASS, move=0.6, soft=0.01)
    p.limb(V(0.02, 0.14, 0.32), V(0.0, 0.17, 0.42), 0.042, 0.05, BRASS, move=0.6, soft=0.03)
    p.limb(V(0.0, 0.17, 0.42), V(0.0, 0.34, 0.47), 0.05, 0.075, BRASS, move=0.6, soft=0.02)
    all_["band_reed"] = p
    p = person(hip=V(0, 0.09, 0.0), spine=V(0, 1, 0.02), face=V(0, 0.12, 1), hands=(V(-0.06, 0.63, 0.34), V(0.05, 0.6, 0.38)), elbows=(V(-1, -0.6, 0), V(1, -0.6, 0)), feet=(foot(-0.17, -0.38, 0.3), foot(0.16, -0.38, 0.34)), seated=True, suit=0.14)
    horn(p, p.neck + V(0, 0.095, 0.145), V(0.02, 0.16, 1), 0.46, 0.058)
    all_["band_brass"] = p
    p = person(hip=V(0, 0.94, 0), spine=V(0, 1, -0.05), face=V(-0.15, 0.2, 1), hands=(V(-0.05, 1.5, 0.33), V(0.06, 1.47, 0.36)), elbows=(V(-1, -0.6, 0), V(1, -0.6, 0)), feet=(foot(-0.13, 0.08, 0.0), foot(0.14, 0.08, 0.12)), suit=0.14)
    horn(p, p.neck + V(0, 0.095, 0.145), V(-0.05, 0.3, 1), 0.48, 0.06)
    all_["band_stand"] = p
    all_["piano"] = person(hip=V(0, 0.09, 0.0), spine=V(0, 1, 0.22), face=V(-0.35, -0.25, 1), hands=(V(-0.24, 0.27, 0.46), V(0.2, 0.27, 0.46)), feet=(foot(-0.12, -0.38, 0.3), foot(0.12, -0.38, 0.5)), seated=True, suit=0.14)
    return all_


CELL = 0.026


def bounds(b):
    grid = np.stack(np.meshgrid(np.arange(-0.8, 0.8, 0.06), np.arange(-0.6, 2.0, 0.06), np.arange(-0.7, 0.9, 0.06), indexing="ij"), -1).reshape(-1, 3)
    near = grid[b.distance(grid) < 0.06]
    return near.min(0) - 0.07, near.max(0) + 0.07


def normals(b, p, e=0.004):
    g = np.stack([b.distance(p + d) - b.distance(p - d) for d in np.eye(3) * e], 1)
    return g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-9)


def creased(p, n, tone):
    """Folds in the cloth, as a tilt of the surface."""
    q = p * V(31, 13, 27) + np.sin(p[:, [1, 2, 0]] * 17) * 1.3
    fold = np.stack([np.sin(q[:, 1] + q[:, 0]), np.sin(q[:, 2] * 1.1 + 1.0) * 0.6, np.sin(q[:, 0] * 0.9 - q[:, 1])], 1)
    is_skin = np.abs(tone - SKIN) < 0.08
    n = n + fold * np.where(is_skin, 0.0, 0.22)[:, None]
    return n / np.linalg.norm(n, axis=1, keepdims=True)


def mesh(b):
    """Surface nets: one point in each cell that the surface crosses."""
    lo, hi = bounds(b)
    n = np.ceil((hi - lo) / CELL).astype(int)
    axes = [lo[i] + np.arange(n[i]) * CELL for i in range(3)]
    p = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    d = b.distance(p.reshape(-1, 3)).reshape(n)
    inside = d < 0
    corners = np.stack([inside[i:n[0] - 1 + i, j:n[1] - 1 + j, k:n[2] - 1 + k] for i in (0, 1) for j in (0, 1) for k in (0, 1)])
    crossed = corners.any(0) & ~corners.all(0)
    index = np.full(crossed.shape, -1)
    index[crossed] = np.arange(crossed.sum())
    points = np.stack(np.nonzero(crossed), 1) * CELL + lo + CELL / 2
    for _ in range(3): # Onto the surface.
        points = points - normals(b, points) * np.clip(b.distance(points), -CELL, CELL)[:, None]
    faces = []
    for axis in range(3):
        u, v = [(1, 2), (2, 0), (0, 1)][axis]
        a = [slice(None)] * 3
        c = [slice(None)] * 3
        a[axis], c[axis] = slice(0, -1), slice(1, None)
        change = inside[tuple(a)] != inside[tuple(c)]
        at = np.stack(np.nonzero(change), 1)
        at = at[(at[:, u] > 0) & (at[:, v] > 0) & (at[:, u] < n[u] - 1) & (at[:, v] < n[v] - 1) & (at[:, axis] < n[axis] - 1)]
        first = inside[tuple(at.T)]
        eu, ev = np.eye(3, dtype=int)[u], np.eye(3, dtype=int)[v]
        quad = np.stack([index[tuple(q.T)] for q in (at - eu - ev, at - ev, at, at - eu)], 1)
        quad[~first] = quad[~first][:, ::-1]
        faces.append(quad)
    quad = np.concatenate(faces)
    quad = quad[(quad >= 0).all(1)]
    triangles = np.concatenate([quad[:, [0, 1, 2]], quad[:, [0, 2, 3]]])
    return points, triangles


def write():
    blobs, views, accessors, meshes, nodes, facts = [], [], [], [], [], {}
    def put(data, kind, count, shape, **k):
        raw = data.tobytes()
        raw += b"\0" * (-len(raw) % 4)
        views.append({"buffer": 0, "byteOffset": sum(map(len, blobs)), "byteLength": len(raw), "target": 34963 if shape == "SCALAR" else 34962})
        blobs.append(raw)
        accessors.append({"bufferView": len(views) - 1, "componentType": kind, "count": count, "type": shape, **k})
        return len(accessors) - 1
    for name, b in cast().items():
        p, t = mesh(b)
        d, tone, head, move = b.field(p)
        n = creased(p, normals(b, p), tone)
        color = np.stack([tone, head, move, np.ones(len(p))], 1)
        meshes.append({"name": name, "primitives": [{"attributes": {
            "POSITION": put(p.astype("<f4"), 5126, len(p), "VEC3", min=[float(x) for x in p.min(0).astype("f4")], max=[float(x) for x in p.max(0).astype("f4")]),
            "NORMAL": put(n.astype("<f4"), 5126, len(p), "VEC3"),
            "COLOR_0": put((np.clip(color, 0, 1) * 255).round().astype("u1"), 5121, len(p), "VEC4", normalized=True)},
            "indices": put(t.astype("<u2").reshape(-1), 5123, t.size, "SCALAR")}]})
        assert len(p) < 65536
        nodes.append({"mesh": len(meshes) - 1, "name": name})
        facts[name] = {"neck": [round(float(x), 3) for x in b.neck]}
        print(name, len(p), "points", len(t), "triangles")
    blob = b"".join(blobs)
    head = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}).encode()
    head += b" " * (-len(head) % 4)
    out = ROOT / "art/models/jazz_camera_people.glb"
    out.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(head) + len(blob)) + struct.pack("<II", len(head), 0x4E4F534A) + head + struct.pack("<II", len(blob), 0x004E4942) + blob)
    (ROOT / "data/jazz_club").mkdir(exist_ok=True)
    (ROOT / "data/jazz_club/camera_people.json").write_text(json.dumps(facts, indent="\t") + "\n")


def look(folder):
    from PIL import Image
    w, h = 220, 330
    for turn in (25, 200):
        row = []
        for name, b in cast().items():
            lo, hi = bounds(b)
            mid, r = (lo + hi) / 2, max(hi[1] - lo[1], 1.2) / 2
            a = np.radians(turn)
            back = V(np.sin(a), 0.12, np.cos(a))
            back = unit(back)
            across = unit(np.cross(V(0, 1, 0), back))
            up = np.cross(back, across)
            x, y = np.meshgrid((np.arange(w) - w / 2) / h * 2, (h / 2 - np.arange(h)) / h * 2)
            p = mid + back * 1.5 + (x.reshape(-1, 1) * across + y.reshape(-1, 1) * up) * r
            alive = np.arange(len(p))
            gone = np.zeros(len(p))
            for _ in range(60):
                d = b.distance(p[alive])
                p[alive] -= back * (d * 0.8)[:, None]
                gone[alive] += d * 0.8
                alive = alive[(np.abs(d) > 0.0015) & (gone[alive] < 3)]
                if not len(alive):
                    break
            d, tone, _, _ = b.field(p)
            hit = np.abs(d) < 0.01
            n = creased(p[hit], normals(b, p[hit]), tone[hit])
            light = np.full(len(p), 0.3)
            light[hit] = (tone[hit] * (0.12 + 0.95 * np.clip(n @ unit(back + across * -0.25 + up * 0.2), 0, 1))) ** 0.6
            row.append((np.clip(light, 0, 1) * 255).astype("u1").reshape(h, w))
        half = (len(row) + 1) // 2
        row += [np.zeros((h, w), "u1")] * (half * 2 - len(row))
        Image.fromarray(np.vstack([np.hstack(row[:half]), np.hstack(row[half:])])).save(Path(folder) / f"people_{turn}.png")


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "look":
        look(sys.argv[2])
    else:
        write()
