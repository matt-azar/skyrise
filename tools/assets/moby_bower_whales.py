"""The Grand Armada's mothers and children, for moby_bower_models.py, and one small black whale.

Each looks along -z with its nose at 0 and its back up. The points' alpha is how much of a stroke
of the tail they take, from 0 at the nose to 1 at the flukes.
"""
import numpy as np

import moby_bower_models as shared
from moby_bower_kit import *


def profile(z, table):
    return np.interp(z, [r[0] for r in table], [r[1] for r in table]), np.interp(z, [r[0] for r in table], [r[2] for r in table]), np.interp(z, [r[0] for r in table], [r[3] for r in table])


# Along the body as a part of its length: half width, top and bottom.
COW = [(0.0, 0.030, 0.046, -0.038), (0.012, 0.047, 0.066, -0.052), (0.05, 0.060, 0.080, -0.062), (0.15, 0.072, 0.089, -0.068), (0.26, 0.082, 0.092, -0.080), (0.38, 0.092, 0.096, -0.098), (0.50, 0.086, 0.094, -0.094),
       (0.62, 0.066, 0.086, -0.074), (0.74, 0.043, 0.066, -0.050), (0.86, 0.022, 0.044, -0.026), (0.95, 0.011, 0.024, -0.008), (1.0, 0.007, 0.016, 0.002)]
CALF = [(0.0, 0.026, 0.040, -0.030), (0.015, 0.046, 0.062, -0.046), (0.06, 0.062, 0.080, -0.060), (0.16, 0.074, 0.090, -0.074), (0.28, 0.084, 0.094, -0.090), (0.40, 0.086, 0.094, -0.094), (0.52, 0.076, 0.088, -0.082),
        (0.64, 0.057, 0.078, -0.060), (0.76, 0.037, 0.060, -0.038), (0.87, 0.020, 0.042, -0.018), (0.95, 0.011, 0.024, -0.004), (1.0, 0.007, 0.018, 0.004)]


def whale(long, table, young, faces, step):
    top_at = lambda z: np.interp(z, [r[0] for r in table], [r[2] for r in table])

    def field(q):
        p = q / long
        x, y, z = p.T
        w, high, low = profile(z, table)
        mid, half = (high + low) / 2, (high - low) / 2
        square = np.interp(z, [0, 0.2, 0.4], [3.2, 2.7, 2.1]) # A blunt, square head
        r = (np.abs(x / w) ** square + np.abs((y - mid) / half) ** square) ** (1 / square)
        d = (r - 1) * np.minimum(w, half) * 0.92
        d = np.maximum(d, np.maximum(-z, z - 1.0))
        # The jaw, long and narrow under the head
        jaw = bar(p, (0, -0.066, 0.055), (0, -0.078, 0.25), 0.010, 0.022, (1.1, 1, 1))
        d = smin(d, jaw, 0.010)
        d = cut(d, bar(p, (0.0, -0.052, 0.02), (0.05, -0.052, 0.235), 0.0022, 0.0022, (9, 1, 1)), 0.004)
        # One blowhole, at the front and on the left (whales look along -z, so left is -x)
        d = smin(d, ball(p, (-0.018, top_at(0.012) - 0.004, 0.018), (0.022, 0.012, 0.022)), 0.012)
        d = cut(d, bar(p, (-0.026, top_at(0.02) + 0.004, 0.010), (-0.012, top_at(0.02) + 0.005, 0.030), 0.0028, 0.0028), 0.004)
        for s in (-1, 1):
            d = smin(d, ball(p, (s * 0.072, -0.030, 0.235), (0.016, 0.013, 0.018)), 0.018) # Around the eye
            way = [(0.066, -0.048, 0.292), (0.092, -0.066, 0.312), (0.118, -0.085, 0.334), (0.143, -0.103, 0.355), (0.162, -0.117, 0.372)]
            fin = None
            for (ax, ay, az), wide in zip(way, (0.020, 0.024, 0.0265, 0.0245, 0.017)):
                u = p - np.array((s * ax, ay, az)) # Each part of a flipper is a flat disc, tilted down with the arm.
                q = np.stack([u[:, 0] * 0.8 - s * u[:, 1] * 0.6, s * u[:, 0] * 0.6 + u[:, 1] * 0.8, u[:, 2]], -1)
                one = ball(q, (0, 0, 0), (0.022, 0.0075, wide))
                fin = one if fin is None else smin(fin, one, 0.008)
            d = smin(d, fin, 0.014)
            # A fluke: swept back, thin at the edge, with a notch between the two
            for a in np.linspace(0, 1, 5):
                at = (s * (0.012 + 0.115 * a), 0.010 - (0.02 * a if young else 0.0), 0.972 + 0.052 * a ** 1.4)
                d = smin(d, ball(p, at, (0.030, 0.0065 * (1 - 0.45 * a), 0.040 * (1 - 0.72 * a) + 0.006)), 0.012)
        d = cut(d, ball(p, (0, 0.01, 1.028), (0.010, 0.03, 0.022)), 0.006)
        # The hump and the knuckles behind it
        d = smin(d, ball(p, (0, top_at(0.64) + 0.0, 0.64), (0.010, 0.017 if not young else 0.013, 0.045)), 0.02)
        for k in range(5):
            at = 0.705 + k * 0.038
            d = smin(d, ball(p, (0, top_at(at) + 0.001, at), (0.007, 0.007 - k * 0.0008, 0.014)), 0.008)
        # Skin wrinkled like a prune's from the head back
        back = smooth(0.24, 0.36, z) * smooth(0.95, 0.75, z)
        ripple = np.sin(z * 190 + 4 * np.sin(y * 34 + x * 11) + 2.0 * np.sin(z * 31)) * np.sin(y * 55 + z * 24 + 1.2 * np.sin(z * 60))
        d = d + 0.0011 * back * ripple
        if young: # Still creased from being folded up
            for k in range(3):
                d = d + 0.0016 * np.exp(-((z - 0.30 - 0.045 * k) / 0.004) ** 2) * smooth(0.02, -0.05, y)
        return d * long

    dark, pale = (tint("#5c6266"), tint("#a7a69c")) if young else (tint("#3d4348"), tint("#8d8d84"))

    def paint(q, n):
        p = q / long
        x, y, z = p.T
        c = np.tile(dark, (len(p), 1)) * (0.9 + 0.22 * speckle(p, 22, 4))[:, None]
        belly = smooth(-0.045, -0.09, y + 0.012 * speckle(p, 30, 8)) * smooth(0.30, 0.42, z) * smooth(0.72, 0.55, z) * smooth(0.075, 0.055, np.abs(x))
        lips = np.exp(-((y + 0.052) / 0.0075) ** 2) * smooth(0.265, 0.235, z) * smooth(0.02, 0.05, z)
        lips = np.maximum(lips, smooth(-0.060, -0.068, y) * smooth(0.26, 0.23, z)) * smooth(0.075, 0.055, np.abs(x))
        scratch = smooth(0.965, 1.0, np.abs(np.sin(z * 61 + x * 90 * np.sin(z * 7) + y * 40))) * smooth(0.2, 0.05, z) * (0.0 if young else 0.35)
        light = np.clip(0.65 * belly + 0.9 * lips + scratch, 0, 1)[:, None]
        return c * (1 - light) + pale * light

    p, n, c, u, t = skin(field, (-0.20 * long, -0.17 * long, -0.02 * long), (0.20 * long, 0.13 * long, 1.06 * long), step * long, faces, paint, 0.012 * long, 0.6)
    sway = np.clip((p[:, 2] / long - 0.28) / 0.72, 0, 1) ** 1.7
    p = p - np.array([0, 0, 0.0])
    return p, n, np.hstack([c, sway[:, None]]), u, t


def ribbed(count, radius, high, wide):
    """The coaming around the pool: oak staves bent to the ring, worn round on top, 0.5 m high."""
    parts = []
    oak = tint("#6d5338")
    for k in range(count):
        a0, a1 = 2 * np.pi * (k + 0.012) / count, 2 * np.pi * (k + 0.988) / count
        tone = oak * np.random.default_rng(k).uniform(0.72, 1.2)
        outline = np.array([(radius + 0.01, 0.37), (radius, high - 0.07), (radius + 0.02, high - 0.018), (radius + 0.07, high), (radius + wide - 0.06, high - 0.004), (radius + wide - 0.012, high - 0.024), (radius + wide, high - 0.07), (radius + wide - 0.03, high - 0.09), (radius + wide - 0.075, high - 0.10), (radius + wide - 0.05, 0.0)])
        rows = np.array([[(r * np.cos(a), y, r * np.sin(a)) for r, y in outline] for a in np.linspace(a0, a1, 3)])
        wear = np.array([0.5, 0.8, 1.0, 1.35, 1.35, 1.15, 0.9, 0.6, 0.55, 0.5])
        shape = grid_sheet(rows, np.tile(tone[None, None] * wear[None, :, None], (3, 1, 1)))
        p, n, c, u, t = shape
        top = 4 * 1 + 0
        if n[len(outline) + 3][1] < 0:
            shape = (p, -n, c, u, t[:, ::-1])
        parts.append(shape)
    a = np.linspace(0, 2 * np.pi, 97)
    for y in (0.07, 0.10, 0.13): # Three turns of rope
        r = radius + wide - 0.055 + 0.022
        parts.append(rod(np.stack([r * np.cos(a), y + 0 * a, r * np.sin(a)], -1), 0.017, tint("#8f7a55"), 6, cap=False))
    band = []
    r = radius + wide - 0.052
    rows = np.array([[((r) * np.cos(q), y, (r) * np.sin(q)) for q in a] for y in (0.185, 0.325)])
    uv = np.array([[(4 * q / (2 * np.pi), v) for q in a] for v in (1, 0)])
    band = grid_sheet(rows, [1, 1, 1], uv)
    p, n, c, u, t = band
    if (n[0] * p[0]).sum() < 0:
        band = (p, -n, c, u, t[:, ::-1])
    return join(parts), band


def make():
    from moby_bower_models import OUT, smooth as s
    rim, band = ribbed(44, 3.0, 0.5, 0.46)
    cow = whale(10.4, COW, False, 9000, 0.0062)
    calf = whale(4.3, CALF, True, 7000, 0.0068)
    small = whale(0.16, COW, False, 900, 0.0125)
    small = (small[0], small[1], np.hstack([np.tile(tint("#0b0b0c"), (len(small[0]), 1)), small[2][:, 3:]]), small[3], small[4])
    lid = turned([(0.0, -0.05), (0.035, -0.036), (0.05, 0.0), (0.035, 0.036), (0.0, 0.05)], tint("#0d0b0a"), 14)
    write(OUT / "bower_whales.glb", {"cow": cow, "calf": calf, "black": small, "eye": lid, "rim": rim, "band": band}, {"band"})


smooth = shared.smooth
