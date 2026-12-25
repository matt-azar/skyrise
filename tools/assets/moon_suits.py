#!/usr/bin/env python3
"""Makes game/props/moon/suits_models.glb: a space suit in its parts, the old hard suit, what hangs
under them, and the plain figure that throws the player's shadow. All of it is our own arithmetic.

  tools/assets/moon_suits.py

Suits stand on y = 0 and face +z. Colors are in the points. Needs numpy, scikit-image and
fast-simplification.
"""
import numpy as np

import pier_story_models as kit
from pier_story_models import ball, bar, bend, chain, cut, linear, skin, smin, speckle

kit.OUT = kit.OUT.parents[1] / "moon/suits_models.glb"
CLOTH, SAGE, DARK, ORANGE, METAL, DUST = (linear(c) for c in ("#e2e1d8", "#7f9384", "#3a403d", "#d2571e", "#b9bfc1", "#8b877f"))
SHOULDER, ELBOW, WRIST = (0.205, 1.35, 0.0), (0.325, 1.06, 0.03), (0.335, 0.80, 0.12)
HIP, KNEE, ANKLE = (0.095, 0.88, 0.0), (0.125, 0.50, 0.035), (0.125, 0.14, 0.0)


def side(p):
    return np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1)


def along(p, a, b):
    a, d = np.array(a, float), np.array(b, float) - np.array(a, float)
    return np.clip((p - a) @ d / (d @ d), 0, 1)


def limb(p, points, radii, joint, wide=0.16, deep=0.0075, every=0.034):
    """A sleeve that is gathered in folds around its joint."""
    d = chain(p, bend(points, 6), np.interp(np.linspace(0, 1, 6 * (len(points) - 1) + 1), np.linspace(0, 1, len(radii)), radii), 0.03)
    away = p[:, 1] - joint[1]
    near = np.exp(-(away / wide) ** 2)
    return d - deep * near * np.sin(away * 2 * np.pi / every + 0.8 * speckle(p, 14, 3)) - 0.004 * speckle(p, 34, 5) * (1 - near)


def rounded(p, at, size, r):
    q = np.abs(p - np.array(at)) - np.array(size) / 2 + r
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r


def ringed(p, at, way, radius, thick, tall):
    """A metal collar round an axis."""
    way = np.array(way, float) / np.linalg.norm(way)
    q = p - np.array(at)
    h = q @ way
    r = np.linalg.norm(q - h[:, None] * way, axis=1)
    a = np.stack([np.abs(r - radius) - thick, np.abs(h) - tall], 1)
    return np.linalg.norm(np.maximum(a, 0), axis=1) + np.minimum(a.max(1), 0) - 0.003


def torso(p):
    d = bar(p, (0, 0.98, 0), (0, 1.27, 0), 0.165, 0.185, (1.1, 1, 0.84))
    d = smin(d, bar(p, (-0.13, 1.36, -0.01), (0.13, 1.36, -0.01), 0.10, 0.10, (1, 1, 1.05)), 0.07)
    d = smin(d, ball(p, (0, 0.90, -0.005), (0.185, 0.13, 0.155)), 0.06)
    waist = np.exp(-((p[:, 1] - 1.0) / 0.07) ** 2)
    return d - 0.007 * waist * np.sin(p[:, 1] * 2 * np.pi / 0.036 + 0.6 * speckle(p, 12, 1)) - 0.004 * speckle(p, 26, 2)


def cloth():
    def field(p):
        q = side(p)
        d = smin(torso(p), limb(q, [SHOULDER, (0.285, 1.20, 0.0), ELBOW, WRIST], [0.095, 0.088, 0.080, 0.058], ELBOW), 0.045)
        d = smin(d, limb(q, [HIP, (0.115, 0.70, 0.02), KNEE, ANKLE], [0.115, 0.108, 0.093, 0.080], KNEE), 0.05)
        d = cut(d, bar(p, (0, 1.40, 0), (0, 1.60, 0), 0.115, 0.13), 0.02)
        pocket = rounded(q, (0.165, 0.70, 0.10), (0.13, 0.17, 0.05), 0.02) # On each thigh
        return smin(d, pocket, 0.012)

    def paint(p, n):
        q, y = side(p), p[:, 1]
        c = np.tile(CLOTH, (len(p), 1)) * (0.93 + 0.07 * speckle(p, 40, 8))[:, None]
        arm = q[:, 0] > 0.215 + 0.4 * np.clip(1.25 - y, 0, 1) * (y > 1.2)
        c[(np.abs(y - 1.215) < 0.019) & arm] = ORANGE
        c[(np.abs(y - 0.335) < 0.017) & (y < 0.6)] = ORANGE
        c[(np.abs(y - ELBOW[1]) < 0.062) & arm & (y < 1.2)] = SAGE
        c[(np.abs(y - KNEE[1]) < 0.075) & (q[:, 0] < 0.24)] = SAGE
        seam = (np.abs(p[:, 0]) < 0.004) & (p[:, 2] > 0) & (y < 1.25)
        c[seam] *= 0.45
        return c
    skin("suit_cloth", field, (-0.44, 0.1, -0.22), (0.44, 1.5, 0.24), 0.0085, 15000, paint)


def suit_metal():
    def field(p):
        q = side(p)
        d = ringed(p, (0, 1.468, 0), (0, 1, 0), 0.128, 0.010, 0.020)
        d = np.minimum(d, ringed(p, (0, 1.440, 0), (0, 1, 0), 0.140, 0.006, 0.006))
        d = np.minimum(d, ringed(q, (0.336, 0.795, 0.121), (0.0, -1, 0.3), 0.052, 0.008, 0.016))
        for x, y in ((0.062, 1.255), (0.062, 1.165)): # Where the hoses go in
            d = np.minimum(d, ringed(q, (x, y, 0.158), (0, 0, 1), 0.017, 0.008, 0.016))
        return np.minimum(d, rounded(p, (0, 1.004, 0.16), (0.075, 0.035, 0.02), 0.006))

    def paint(p, n):
        c = np.tile(METAL, (len(p), 1))
        c[(p[:, 1] < 0.79)] = ORANGE
        c[(p[:, 1] > 1.1) & (p[:, 1] < 1.3) & (p[:, 0] > 0)] = ORANGE
        return c
    skin("suit_metal", field, (-0.42, 0.74, -0.17), (0.42, 1.51, 0.20), 0.0055, 5200, paint)


def gloves():
    def field(p):
        q = side(p)
        hand = np.array([0.336, 0.725, 0.143])
        d = bar(q, (0.336, 0.785, 0.124), hand, 0.049, 0.046, (0.8, 1, 1))
        for i, reach in enumerate((0.085, 0.10, 0.095, 0.075)):
            z = 0.035 - 0.024 * i
            root = hand + [0, -0.03, z]
            d = smin(d, chain(q, [root, root + [-0.006, -reach * 0.55, 0.012], root + [-0.026, -reach, 0.012]], [0.0155, 0.0148, 0.0125], 0.006), 0.010)
        d = smin(d, chain(q, [hand + [-0.02, 0.01, 0.035], hand + [-0.035, -0.03, 0.062], hand + [-0.04, -0.065, 0.066]], [0.019, 0.0165, 0.014], 0.006), 0.012)
        return d

    def paint(p, n):
        c = np.tile(CLOTH * 0.92, (len(p), 1))
        c[p[:, 1] < 0.672] = SAGE * 0.75
        return c
    skin("suit_gloves", field, (-0.42, 0.55, 0.02), (0.42, 0.83, 0.26), 0.0048, 7000, paint)


def boots():
    def field(p):
        q = side(p)
        d = bar(q, (0.125, 0.24, -0.01), (0.125, 0.10, 0.0), 0.088, 0.075)
        d = smin(d, bar(q, (0.125, 0.065, -0.04), (0.128, 0.052, 0.115), 0.062, 0.058, (1, 0.9, 1)), 0.04)
        d = smin(d, ball(q, (0.128, 0.065, 0.13), (0.064, 0.055, 0.075)), 0.03)
        sole = np.maximum(bar(q, (0.125, 0.02, -0.05), (0.129, 0.02, 0.135), 0.072, 0.078, (1, 1, 1)), np.abs(q[:, 1] - 0.017) - 0.017)
        sole += 0.004 * (np.sin(q[:, 2] * 2 * np.pi / 0.028) > 0) * (q[:, 1] < 0.014)
        d = np.minimum(np.maximum(d, 0.02 - q[:, 1]), sole)
        strap = np.maximum(bar(q, (0.125, 0.12, -0.05), (0.127, 0.09, 0.07), 0.082, 0.070), np.abs(q[:, 1] - 0.115 + 0.2 * q[:, 2]) - 0.012)
        d = np.minimum(d, strap)
        return cut(d, bar(q, (0.125, 0.22, -0.01), (0.125, 0.40, -0.01), 0.072, 0.075), 0.006)

    def paint(p, n):
        y = p[:, 1]
        c = np.tile(CLOTH * 0.9, (len(p), 1))
        c[y < 0.036] = SAGE * 0.55
        dirt = np.clip(1.15 - y / 0.13 + 0.35 * speckle(p, 55, 4), 0, 0.85)[:, None]
        return c * (1 - dirt) + DUST * 0.75 * dirt
    skin("suit_boots", field, (-0.23, -0.005, -0.16), (0.23, 0.32, 0.24), 0.0058, 7500, paint)


HEAD = (0, 1.615, 0.0)


def helmet():
    face = np.array([0, 1.63, 0.11])

    def shell(p):
        d = ball(p, HEAD, (0.165, 0.175, 0.172))
        d = smin(d, bar(p, (0, 1.485, 0), (0, 1.54, 0), 0.142, 0.15), 0.02)
        d = np.maximum(d, 1.482 - p[:, 1])
        d = np.maximum(d, -ball(p, HEAD, (0.152, 0.162, 0.159)))
        d = np.maximum(d, -bar(p, (0, 1.3, 0), (0, 1.54, 0), 0.118, 0.13))
        hole = ball(p, face, (0.142, 0.112, 0.16))
        d = cut(d, hole, 0.004)
        rim = np.maximum(np.abs(hole) - 0.008, np.abs(ball(p, HEAD, (0.170, 0.180, 0.177))) - 0.006)
        d = np.minimum(d, rim)
        ear = ringed(side(p), (0.168, 1.62, -0.005), (1, 0, 0), 0.018, 0.016, 0.012) # The visor's hinge
        lamp = bar(p, (0.115, 1.755, 0.02), (0.115, 1.752, 0.085), 0.024, 0.028)
        return np.minimum(np.minimum(d, ear), smin(lamp, d, 0.008))

    def paint(p, n):
        c = np.tile(CLOTH, (len(p), 1))
        hole = np.abs(ball(p, face, (0.142, 0.112, 0.16)))
        c[(hole < 0.014) & (p[:, 2] > 0.03)] = METAL * 0.6
        c[np.abs(p[:, 0]) > 0.169] = ORANGE
        c[(np.abs(p[:, 0]) < 0.013) & (p[:, 1] > 1.7)] = ORANGE
        c[(p[:, 2] > 0.096) & (p[:, 1] > 1.72) & (p[:, 0] > 0.08)] = linear("#fff6d8")
        c[p[:, 1] < 1.497] = METAL
        inside = ball(p, HEAD, (0.158, 0.168, 0.165)) < 0
        c[inside] = SAGE * 0.5
        return c
    skin("helmet_shell", shell, (-0.19, 1.47, -0.19), (0.19, 1.81, 0.20), 0.0055, 9000, paint)

    def visor(p):
        d = np.abs(ball(p, HEAD, (0.161, 0.171, 0.168))) - 0.0025
        return np.maximum(d, ball(p, face, (0.142, 0.112, 0.16)))
    skin("helmet_visor", visor, (-0.17, 1.5, 0.0), (0.17, 1.76, 0.18), 0.0045, 3000, "#ffffff")


def pack():
    def field(p):
        d = rounded(p, (0, 1.20, -0.275), (0.44, 0.60, 0.19), 0.045)
        d = np.minimum(d, rounded(p, (0, 1.55, -0.27), (0.40, 0.11, 0.17), 0.03))
        groove = np.abs(p[:, 1] - 1.0) - 0.004
        d = np.maximum(d, -np.maximum(groove, -d - 0.007))
        for x in (-0.13, 0.13):
            d = np.minimum(d, chain(p, bend([(x, 1.42, -0.2), (x, 1.485, -0.08), (x, 1.44, 0.075), (x * 1.05, 1.27, 0.165)], 5), [0.016] * 16, 0.004, (1.5, 1, 1)))
        d = np.minimum(d, rounded(p, (0, 1.335, 0.205), (0.20, 0.12, 0.075), 0.015)) # Controls on the chest
        for x in (-0.06, 0.0, 0.06):
            d = np.minimum(d, bar(p, (x, 1.395, 0.205), (x, 1.412, 0.205), 0.011, 0.011))
        return d

    def paint(p, n):
        c = np.tile(CLOTH * 0.96, (len(p), 1))
        c[(np.abs(p[:, 1] - 1.0) < 0.006) & (p[:, 2] < -0.15)] = DARK
        strap = (p[:, 2] > -0.17) & (p[:, 2] < 0.163)
        c[strap] = SAGE * 0.8
        c[(p[:, 1] > 1.396) & (p[:, 2] > 0.18)] = ORANGE
        c[(np.abs(p[:, 1] - 1.55) < 0.02) & (p[:, 2] < -0.349)] = ORANGE
        return c
    skin("suit_pack", field, (-0.24, 0.88, -0.39), (0.24, 1.62, 0.26), 0.0068, 8500, paint)

    def hoses(p):
        d = None
        for s in (-1, 1):
            for y, w, low in ((1.255, 0.25, 1.16), (1.165, 0.275, 1.04)):
                path = bend([(s * 0.062, y, 0.17), (s * 0.12, y - 0.025, 0.235), (s * w * 0.92, low, 0.15), (s * w, low + 0.02, 0.0), (s * 0.20, low + 0.05, -0.2)], 7)
                one = chain(p, path, [0.0155] * len(path), 0.003)
                d = one if d is None else np.minimum(d, one)
        return d - 0.0018 * np.sin(p @ np.array([1.0, 0.7, 1.0]) * 2 * np.pi / 0.014)
    skin("suit_hoses", hoses, (-0.32, 0.98, -0.25), (0.32, 1.32, 0.27), 0.0052, 6500, lambda p, n: np.tile(SAGE * 0.62, (len(p), 1)))


def hard():
    """The old one: an egg on legs. Every joint is a turning ring with a bellows in it."""
    arm = [(0.27, 1.37, 0.0), (0.44, 1.20, 0.02), (0.47, 0.98, 0.10), (0.40, 0.80, 0.24)]
    leg = [(0.13, 0.88, 0.0), (0.165, 0.66, 0.015), (0.17, 0.42, 0.02), (0.17, 0.12, 0.0)]

    def shell(p):
        q = side(p)
        d = ball(p, (0, 1.24, -0.02), (0.30, 0.34, 0.25))
        d = smin(d, rounded(p, (0, 1.22, -0.23), (0.42, 0.50, 0.18), 0.06), 0.03)
        d = np.maximum(d, -(ball(p, (0, 1.70, 0.02), 0.19)))
        for (a, b, ra, rb) in ((arm[0], arm[1], 0.115, 0.095), (arm[1], arm[2], 0.0, 0.0), (arm[2], arm[3], 0.082, 0.062)):
            if ra:
                a, b = np.array(a), np.array(b)
                d = np.minimum(d, bar(q, a + (b - a) * 0.28, a + (b - a) * 0.72, ra, rb))
        for (a, b, ra, rb) in ((leg[0], leg[1], 0.13, 0.12), (leg[2], leg[3], 0.10, 0.092)):
            a, b = np.array(a), np.array(b)
            d = np.minimum(d, bar(q, a + (b - a) * 0.25, a + (b - a) * 0.75, ra, rb))
        d = np.minimum(d, ball(q, (0.385, 0.75, 0.275), (0.055, 0.065, 0.06))) # Mitts
        d = smin(d, ball(q, (0.345, 0.735, 0.32), (0.022, 0.03, 0.045)), 0.012)
        foot = smin(bar(q, (0.17, 0.09, -0.04), (0.175, 0.07, 0.13), 0.085, 0.075), ball(q, (0.17, 0.13, 0.0), 0.09), 0.03)
        return np.minimum(d, np.maximum(foot, 0.0 - q[:, 1]))

    def paint(p, n):
        c = np.tile(linear("#e6e4d9"), (len(p), 1)) * (0.96 + 0.05 * speckle(p, 25, 8))[:, None]
        y = p[:, 1]
        c[y < 0.035] = DARK
        scuff = np.clip(speckle(p, 38, 6) - 0.62, 0, 1)[:, None] * 1.6
        return c * (1 - scuff) + SAGE * 0.6 * scuff
    skin("hard_shell", shell, (-0.55, -0.01, -0.36), (0.55, 1.62, 0.40), 0.0095, 15000, paint)

    egg = lambda p: smin(ball(p, (0, 1.24, -0.02), (0.30, 0.34, 0.25)), rounded(p, (0, 1.22, -0.23), (0.42, 0.50, 0.18), 0.06), 0.03)
    skin("hard_stripe", lambda p: np.maximum(np.maximum(np.maximum(egg(p) - 0.003, -0.006 - egg(p)), np.abs(p[:, 0]) - 0.032), np.maximum(-p[:, 2], p[:, 1] - 1.52)), (-0.06, 0.85, -0.02), (0.06, 1.56, 0.26), 0.005, 1600, lambda p, n: np.tile(ORANGE, (len(p), 1)))

    def rings(p):
        q, d = side(p), ringed(p, (0, 1.545, 0.0), (0, 1, 0.08), 0.175, 0.014, 0.018)
        for path, rs in ((arm, (0.118, 0.092, 0.066)), (leg, (0.135, 0.112, 0.094))):
            for (a, b), r in zip(zip(path, path[1:]), rs):
                a, b = np.array(a), np.array(b)
                for t in (0.14, 0.88):
                    d = np.minimum(d, ringed(q, a + (b - a) * t, b - a, r * (1.0 - 0.1 * t), 0.012, 0.010))
        return d
    skin("hard_rings", rings, (-0.6, 0.1, -0.24), (0.6, 1.6, 0.36), 0.0085, 9000, lambda p, n: np.tile(METAL, (len(p), 1)))

    def bellows(p):
        q, d = side(p), None
        for path, rs in ((arm, [0.100, 0.080, 0.064, 0.040]), (leg, [0.114, 0.098, 0.082, 0.072])):
            fine = bend(path, 6)
            one = chain(q, fine, np.interp(np.linspace(0, 1, len(fine)), np.linspace(0, 1, 4), rs), 0.01)
            one = one - 0.006 * np.sin(q[:, 1] * 2 * np.pi / 0.034)
            d = one if d is None else np.minimum(d, one)
        return d
    skin("hard_bellows", bellows, (-0.6, 0.08, -0.2), (0.6, 1.5, 0.34), 0.0085, 11000, lambda p, n: np.tile(SAGE * 0.45, (len(p), 1)))


def dome(p, thick):
    d = np.abs(ball(p, (0, 0.10, 0.165), (0.175, 0.19, 0.18))) - thick
    return np.maximum(d, -p[:, 1])


def hard_helmet(): # Its origin is the hinge at the back of the collar, so that it can be tipped open.
    def frame(p):
        d = np.maximum(dome(p, 0.006), -np.maximum(ball(p, (0, 0.13, 0.33), (0.155, 0.12, 0.2)), 0.05 - p[:, 1]))
        d = np.minimum(d, ringed(p, (0, 0.012, 0.165), (0, 1, 0), 0.176, 0.010, 0.012))
        return np.minimum(d, bar(p, (-0.05, 0.01, -0.012), (0.05, 0.01, -0.012), 0.014, 0.014))
    skin("hard_helmet", frame, (-0.2, -0.01, -0.04), (0.2, 0.31, 0.36), 0.006, 6000, lambda p, n: np.where((np.abs(p[:, 0]) < 0.03)[:, None], ORANGE, linear("#e6e4d9")))
    skin("hard_visor", lambda p: np.maximum(np.maximum(dome(p, 0.004), ball(p, (0, 0.13, 0.33), (0.155, 0.12, 0.2))), 0.05 - p[:, 1]), (-0.2, 0.03, 0.1), (0.2, 0.31, 0.36), 0.005, 3000, "#ffffff")


def hung():
    """What the six left on their hooks. They hang from y = 0."""
    def liner(p):
        q = side(p)
        wave = np.array([0, 0, 0.02])
        d = bar(p, (0, -0.16, 0), (0, -0.52, 0), 0.165, 0.15, (1, 1, 0.34))
        d = smin(d, chain(q, [(0.10, -0.075, 0), (0.20, -0.14, 0), (0.245, -0.40, 0.015), (0.235, -0.60, 0.03)], [0.055, 0.058, 0.048, 0.036], 0.02, (1, 1, 0.55)), 0.03)
        d = smin(d, chain(q, [(0.075, -0.56, 0), (0.085, -0.85, 0.012), (0.09, -1.18, 0.0)], [0.078, 0.066, 0.046], 0.02, (1, 1, 0.5)), 0.03)
        d = cut(d, bar(p, (0, -0.06, 0.05), (0, 0.1, 0.03), 0.07, 0.09), 0.02)
        return d - 0.005 * np.sin(q[:, 0] * 70 + 2.5 * speckle(p, 7, 2)) * np.clip(-p[:, 1], 0, 1) - 0.004 * speckle(p, 24, 5) + wave[0]

    def tubes(p, n):
        c = np.tile(linear("#d9d6c8"), (len(p), 1))
        q = side(p)
        c *= (0.9 + 0.1 * np.sin(p[:, 1] * 260))[:, None]
        c[(p[:, 1] < -1.15) | ((p[:, 1] < -0.575) & (p[:, 1] > -0.63) & (q[:, 0] > 0.19))] = linear("#9aa697")
        return c
    skin("liner", liner, (-0.33, -1.25, -0.1), (0.33, 0.02, 0.12), 0.0068, 8500, tubes)

    def jacket(p):
        q = side(p)
        d = bar(p, (0, -0.17, 0), (0, -0.50, 0), 0.20, 0.205, (1, 1, 0.42))
        d = smin(d, chain(q, [(0.12, -0.08, 0), (0.235, -0.15, 0), (0.29, -0.38, 0.02), (0.275, -0.62, 0.045)], [0.07, 0.078, 0.07, 0.055], 0.02, (1, 1, 0.7)), 0.03)
        d = np.maximum(d, -0.66 - p[:, 1])
        d = smin(d, np.maximum(bar(p, (0, -0.60, 0), (0, -0.66, 0), 0.19, 0.185, (1, 1, 0.45)), -0.67 - p[:, 1]), 0.006)
        d = smin(d, ringed(p, (0, -0.045, 0.0), (0, 1, 0.25), 0.082, 0.014, 0.022), 0.012)
        d = cut(d, bar(p, (0, -0.10, 0.02), (0, 0.1, 0.02), 0.06, 0.08), 0.01)
        gap = np.maximum(np.abs(p[:, 0]) - 0.004 - 0.05 * np.clip(-0.12 - p[:, 1], 0, 0.12), 0.03 - p[:, 2])
        d = cut(d, gap, 0.008)
        return d - 0.005 * speckle(p, 22, 7) - 0.004 * np.sin(p[:, 1] * 60 + 2 * speckle(p, 9, 3)) * (q[:, 0] > 0.2)

    def lining(p, n):
        c = np.ones((len(p), 3)) * 0.86
        q = side(p)
        c[(np.abs(p[:, 0]) < 0.03) & (p[:, 1] > -0.3) & (n[:, 2] < 0.45)] = 0.35
        knit = (p[:, 1] < -0.62) | (p[:, 1] > -0.07)
        c[knit] *= (0.6 + 0.15 * np.sin(p[knit, 0] * 420))[:, None]
        c[(q[:, 0] > 0.10) & (q[:, 0] < 0.17) & (np.abs(p[:, 1] + 0.47) < 0.005) & (p[:, 2] > 0)] = 0.2
        return c
    skin("jacket", jacket, (-0.38, -0.72, -0.13), (0.38, 0.01, 0.15), 0.0068, 8500, lining)

    def cap(p):
        d = np.maximum(np.abs(ball(p, (0, 0.0, 0), (0.092, 0.115, 0.105))) - 0.003, -p[:, 1])
        bill = np.maximum(np.maximum(np.abs(p[:, 1] - 0.012 + 0.9 * p[:, 0] ** 2 + 0.12 * (p[:, 2] - 0.09)) - 0.003, np.hypot(p[:, 0] * 0.95, p[:, 2] - 0.09) - 0.085), 0.075 - p[:, 2])
        d = np.minimum(d, bill)
        return np.minimum(d, ball(p, (0, 0.116, 0), 0.008))
    skin("cap", cap, (-0.11, -0.02, -0.12), (0.11, 0.13, 0.19), 0.0042, 3500, lambda p, n: np.where((p[:, 2] > 0.092)[:, None] & (p[:, 1] < 0.04)[:, None], 0.55, 1.0) * np.ones((len(p), 3)))


def shoes(): # Everybody's own, where their boots go.
    def field(p):
        q = side(p)
        d = smin(bar(q, (0.075, 0.045, -0.085), (0.078, 0.036, 0.07), 0.042, 0.043, (1, 1.1, 1)), ball(q, (0.08, 0.034, 0.10), (0.045, 0.036, 0.055)), 0.02)
        d = cut(d, bar(q, (0.075, 0.085, -0.085), (0.077, 0.085, 0.0), 0.032, 0.03), 0.008)
        d = smin(d, ball(q, (0.078, 0.066, 0.045), (0.034, 0.018, 0.045)), 0.008)
        sole = np.maximum(bar(q, (0.075, 0.01, -0.085), (0.08, 0.01, 0.10), 0.045, 0.05), np.abs(q[:, 1] - 0.007) - 0.007)
        return np.minimum(np.maximum(d, 0.012 - q[:, 1]), sole)

    def paint(p, n):
        c = np.ones((len(p), 3)) * 0.9
        c[p[:, 1] < 0.015] = 0.12
        c[(n[:, 1] > 0.5) & (p[:, 1] < 0.062) & (p[:, 2] < 0.02)] = 0.4
        return c
    skin("shoes", field, (-0.14, -0.005, -0.15), (0.14, 0.12, 0.18), 0.004, 3200, paint)


def shadow():
    """Who the player is on the ground outside. Seen only as a shadow, so it is plain."""
    def body(p):
        d = bar(p, (0, 0.95, 0), (0, 1.32, 0), 0.19, 0.20, (1.1, 1, 0.85))
        d = smin(d, bar(p, (-0.16, 1.36, 0), (0.16, 1.36, 0), 0.10, 0.10), 0.05)
        d = np.minimum(d, ball(p, HEAD, 0.175))
        return np.minimum(d, rounded(p, (0, 1.27, -0.27), (0.44, 0.72, 0.22), 0.04))
    box = ((-0.4, 0.0, -0.42), (0.4, 1.85, 0.3))
    skin("shadow_body", body, *box, 0.02, 900, "#ffffff")
    skin("shadow_arm", lambda p: chain(p, [(0.02, 0.0, 0), (0.07, -0.28, 0.0), (0.06, -0.50, 0.14), (0.04, -0.62, 0.20)], [0.10, 0.088, 0.066, 0.055], 0.03), (-0.15, -0.75, -0.2), (0.25, 0.15, 0.32), 0.016, 260, "#ffffff")
    skin("shadow_thigh", lambda p: bar(p, (0, 0.0, 0), (0.0, -0.40, 0.02), 0.125, 0.10), (-0.2, -0.55, -0.2), (0.2, 0.2, 0.2), 0.016, 200, "#ffffff")
    skin("shadow_shin", lambda p: smin(bar(p, (0, 0.0, 0), (0.0, -0.36, -0.02), 0.098, 0.088), bar(p, (0, -0.42, -0.04), (0, -0.43, 0.13), 0.066, 0.06), 0.03), (-0.2, -0.55, -0.2), (0.2, 0.15, 0.25), 0.016, 260, "#ffffff")


if __name__ == "__main__":
    for make in (cloth, suit_metal, gloves, boots, helmet, pack, hard, hard_helmet, hung, shoes, shadow):
        make()
    kit.write()
