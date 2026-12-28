"""The plan of B16's boiler hall: where the boilers, the channel, its rails and bridges and the trunks stand.

Both tools/inferno_models/b16_boilers.py, which makes the shapes, and tools/floors/inferno/b16.py, which makes them
solid, go by this. Places are [x, z] in the level's own meters.
"""
import functools
import math

import numpy as np

DECK = .15
TOP = 4.7
UNDER = 4.28 # Of the girders.
BOILERS = [4.2, 8.7, 13.2, 17.7, 22.2] # Middles, in z. Their fronts are at FRONT and face west.
FRONT = 12.9
CHANNELS = [(-13.4, 26.7, 15.2, 27.7), (-13.4, -3.6, -12.4, 26.7), (-2.6, 22.05, -1.6, 26.7)] # x0, z0, x1, z1
BRIDGES_W, BRIDGES_S = [3.4, 11.8, 20.6], [-7.6, 5.2]


@functools.cache
def trunks():
    """Where trunks stand: as in a wood, never in rows, and never in the way."""
    rng = np.random.default_rng(7)
    found = []
    def free(x, z, r):
        if any(x0 - r - .22 < x < x1 + r + .22 and z0 - r - .22 < z < z1 + r + .22 for x0, z0, x1, z1 in CHANNELS):
            return False
        if any(abs(z - q) < 1.0 and x < -10.9 for q in BRIDGES_W) or any(abs(x - q) < 1.0 and z > 26 for q in BRIDGES_S):
            return False
        return all(math.hypot(x - a, z - b) > 1.55 + 1.4 * (r + c - .3) for a, b, c in found)
    beds = [((-17.2, -10.9), (-4.2, 26.0), 15), ((-17.2, 11.5), (28.2, 28.45), 5), ((-10.6, 11.8), (25.75, 26.3), 6), ((-8.9, -8.3), (8.4, 19.0), 3), ((-7.0, 7.2), (22.85, 23.05), 3), ((-7.6, 7.6), (2.1, 3.1), 4), ((8.8, 12.0), (-4.2, .6), 4), ((-10.4, -8.6), (-4.2, 2.6), 3)]
    for (x0, x1), (z0, z1), count in beds:
        have = 0
        for _ in range(600):
            if have == count:
                break
            x, z, r = rng.uniform(x0, x1), rng.uniform(z0, z1), rng.uniform(.13, .29)
            if x1 - x0 < 1 or z1 - z0 < 1:
                r = min(r, .2)
            if abs(x) < 2.2 and z < 4 or (x < -3 and z > 22 and z < 23.3) or (abs(x) < 1 and 22 < z < 23.6) or not free(x, z, r):
                continue
            found.append((round(x, 2), round(z, 2), round(r, 3)))
            have += 1
    return found


def _gaps(lo, hi, holes, wide=.72):
    out, at = [], lo
    for q in sorted(holes):
        out.append((at, q - wide))
        at = q + wide
    return [*out, (at, hi)]


# Rails and lips, as pairs of [x, z]. b16.py makes the rails solid.
RAILS = [
    *[((a, 26.6), (c, 26.6)) for a, c in _gaps(-12.3, -2.7, [-7.6])], *[((a, 26.6), (c, 26.6)) for a, c in _gaps(-1.5, 14.9, [5.2])], *[((a, 27.8), (c, 27.8)) for a, c in _gaps(-13.5, 14.9, BRIDGES_S)],
    *[((-12.3, a), (-12.3, c)) for a, c in _gaps(-3.4, 26.6, BRIDGES_W)], *[((-13.5, a), (-13.5, c)) for a, c in _gaps(-3.4, 27.8, BRIDGES_W)],
    ((-2.7, 22.1), (-2.7, 23.15)), ((-1.5, 22.1), (-1.5, 23.15)), ((-2.7, 23.15), (-1.5, 23.15)),
]
LIPS = [((-12.4, 26.65), (-2.6, 26.65)), ((-1.6, 26.65), (15.2, 26.65)), ((-13.45, 27.75), (15.2, 27.75)), ((-12.35, -3.6), (-12.35, 26.7)), ((-13.45, -3.6), (-13.45, 27.8)), ((-2.65, 22.1), (-2.65, 26.7)), ((-1.55, 22.1), (-1.55, 26.7))]
