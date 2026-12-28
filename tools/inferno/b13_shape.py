"""How deep the coins lie on B13. Everything that stands in them asks here. Places are the level's own."""
import math

import numpy as np

WAYS = [ # Trodden clear: from, to, and how wide to each side.
    ((-9.2, 2.6), (-9.2, 24.6), 1.45), ((-9.2, 24.3), (9.2, 24.3), 1.35), ((9.2, 24.3), (9.2, 2.6), 1.45), ((-9.2, 4.5), (9.2, 4.5), 1.6), ((0, 1.4), (0, 4.5), 1.3),
    ((-5.85, 9.9), (-9.2, 11), 1.3), ((5.85, 22), (9.2, 24.3), 1.5), ((5.85, 21), (5.85, 24.3), 1.5),
    ((-13, 1.6), (-12.0, 3.4), .85), ((-12.0, 3.4), (-9.2, 4.5), .9), ((-13, 1.8), (-13, -1.5), .8),
    ((-12.35, 8.5), (-12.35, 19.0), .55), ((-9.2, 14), (-12.35, 14), .7), ((-12.35, 8.5), (-16.2, 7.4), .6), ((-16.35, 7.6), (-16.35, 6.2), .55),
    ((12.9, 8.2), (12.9, 18.0), .5), ((9.2, 14.2), (12.9, 14.2), .7), ((10.4, 0.6), (9.4, 3.0), .9)]
SLOPE = .60 # As steep as coins lie.
HEAPS = [ # x, z, how high.
    (-16.2, 23.8, 2.55), (-16.9, 27.2, 2.9), (-17.6, 20.5, 2.3), (-17.8, 16.0, 1.5), (-17.8, 11.6, 1.7), (-14.4, 27.8, 2.4), (-14.2, 21.4, .75),
    (-13.0, -4.6, 2.5), (-17.2, -3.4, 2.5), (-9.0, -3.9, 2.7), (-17.0, .2, 1.3), (-9.2, 0.2, 1.2), (-9.6, 2.0, .7), (-17.4, 2.6, .7),
    (17.4, 8.6, 1.5), (17.6, 19.4, 1.9), (17.4, 16.6, .75), (17.3, 11.2, .7), (16.9, 13.7, .5), (16.9, 26.9, 3.7), (13.4, 28.4, 2.2), (17.6, 22.6, 2.3), (17.5, 5.4, 1.4), (14.8, 24.8, 1.35), (15.2, 14.0, .35),
    (15.8, -3.4, 4.0), (11.6, -4.7, 2.6), (16.8, 0.6, 2.2), (8.6, -3.0, 1.3),
    (-7.2, 28.9, 1.55), (-2.6, 28.9, 1.9), (2.4, 28.9, 1.4), (6.9, 28.9, 1.8), (-4.8, 26.75, .85), (0.0, 26.75, .62), (4.8, 26.75, .95), (-9.5, 28.6, 1.7), (9.6, 28.7, 1.9),
    (1.6, 7.7, .42), (6.6, 7.4, .5), (-6.9, 7.2, .35), (0.4, 22.5, .5), (-7.4, 23.0, .3), (-7.2, 17.0, .22), (7.3, 15.0, .24), (7.2, 11.0, .3), (3.9, 1.6, .5), (-4.4, 1.6, .35)]
CLEAR = [(-15.5, 9.0, -12.6, 19.0), (10.7, 9.2, 12.4, 19.2)] # Under the tables they lie low.
SHAFT = (-7.0, 8.0, 7.0, 22.0)


def noise(x, z, size, seed):
    """Soft bumps from -1 to 1."""
    dice = np.random.default_rng(seed)
    grid = dice.random((64, 64)) * 2 - 1
    u, v = np.asarray(x) / size + 100, np.asarray(z) / size + 100
    i, k = np.floor(u).astype(int), np.floor(v).astype(int)
    f, g = u - i, v - k
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    at = lambda a, c: grid[a % 64, c % 64]
    return (at(i, k) * (1 - f) + at(i + 1, k) * f) * (1 - g) + (at(i, k + 1) * (1 - f) + at(i + 1, k + 1) * f) * g


def way_off(x, z):
    """How far it is to where people walk."""
    best = np.full(np.shape(x), 99.0)
    for (ax, az), (bx, bz), wide in WAYS:
        lx, lz = bx - ax, bz - az
        t = np.clip(((x - ax) * lx + (z - az) * lz) / max(lx * lx + lz * lz, 1e-9), 0, 1)
        best = np.minimum(best, np.hypot(x - ax - lx * t, z - az - lz * t) - wide)
    return best


def deep(x, z):
    """How high the coins lie at a place, in meters."""
    x, z = np.asarray(x, float), np.asarray(z, float)
    high = np.zeros(np.shape(x))
    wob = noise(x, z, 1.3, 1) * .22 + noise(x, z, .45, 2) * .05
    for k, (hx, hz, top) in enumerate(HEAPS):
        far = np.hypot((x - hx) * (1 + .12 * math.sin(k * 2.3)), (z - hz) * (1 + .12 * math.cos(k * 1.7)))
        # Rounded at the top, and running out at the foot.
        slope = SLOPE * (1 + .10 * math.sin(k * 3.1))
        cone = top + .18 - np.sqrt((far * slope) ** 2 + .18 ** 2)
        cone = np.where(cone < .3, .3 * np.exp(np.clip((cone - .3) / .3, -9, 0)) - .012, cone)
        # Heaps grow together in soft valleys.
        k_ = .18
        h = np.clip(.5 + .5 * (cone - high) / k_, 0, 1)
        high = high * (1 - h) + cone * h + k_ * h * (1 - h) * (np.minimum(high, cone) > 0)
    high = high + wob * np.clip(high - .1, 0, .8) * .55
    # Along the walls they always lie a little.
    wall = np.minimum.reduce([x + 18, 18 - x, z + 5, 29 - z])
    high = np.maximum(high, .10 * np.exp(-np.maximum(wall, 0) / .5) * (.6 + noise(x, z, .9, 4)) - .012)
    off = way_off(x, z)
    bank = np.maximum(off, 0) * (SLOPE + .05) + noise(x, z, .35, 5) * .02
    high = np.minimum(high, np.where(off > 0, bank, -1))
    for x0, z0, x1, z1 in CLEAR:
        inside = np.minimum.reduce([x - x0, x1 - x, z - z0, z1 - z])
        high = np.where(inside > 0, np.minimum(high, .12), high)
    # At the rails they don't lie higher than knee-deep, so nobody can step over.
    sx = np.maximum(np.maximum(SHAFT[0] - x, x - SHAFT[2]), 0)
    sz = np.maximum(np.maximum(SHAFT[1] - z, z - SHAFT[3]), 0)
    edge = np.hypot(sx, sz)
    high = np.minimum(high, .22 + edge * .5)
    return np.where((x > SHAFT[0] - .02) & (x < SHAFT[2] + .02) & (z > SHAFT[1] - .02) & (z < SHAFT[3] + .02), np.minimum(high, .1), np.maximum(high, 0))


def slope(x, z, by=.12):
    return (deep(x + by, z) - deep(x - by, z)) / (2 * by), (deep(x, z + by) - deep(x, z - by)) / (2 * by)
