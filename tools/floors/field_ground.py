"""The lie of the land at Philippi: how high the ground is anywhere, and where feet have worn
it bare. tools/rome/field_models.py makes the ground from it, and rome_field.py stands things on it.
Heights are in meters above the storey's floor.
"""
import math

HILL = (16.7, -11.3) # The top of Pindarus's hill
TOP = 1.4
STAIRS = (8.0, -5.0, 10.75, 1.5) # No ground here: the stairs come up through it.
# Ways worn across the field: half their width, whether wheels have used them, and their points.
PATHS = [
    (0.8, True, [(0.0, 1.2), (0.0, 4.4), (1.2, 6.2), (4.6, 6.3), (8.6, 5.4), (11.0, 3.2), (11.7, 0.0), (11.6, -4.2), (12.2, -6.0), (13.6, -6.5)]),
    (0.55, False, [(13.2, -6.4), (14.2, -7.4), (15.1, -8.6), (15.9, -10.0), (16.6, -11.0)]),
    (0.8, True, [(0.0, 3.4), (-3.0, 3.2), (-8.2, 3.0)]),
    (0.8, True, [(-8.2, 11.5), (-5.0, 11.0), (-1.6, 10.6), (2.0, 10.4), (6.0, 11.4), (10.2, 11.9), (14.0, 12.9), (17.4, 12.4), (20.2, 11.2)]),
    (0.5, False, [(11.4, 2.6), (13.4, 1.8), (15.4, 1.2)]),
    (0.5, False, [(11.7, -5.6), (10.9, -7.6), (10.4, -9.0)]),
    (0.5, False, [(14.0, 12.6), (14.0, 9.0), (15.6, 6.8), (17.0, 5.4)]),
]
WORN = [(1.0, 8.4, 2.3, 1.9), (14.0, 10.3, 4.6, 0.9), (0.0, 1.6, 1.9, 1.2), (16.7, 1.0, 2.2, 1.9), (10.2, -9.4, 1.4, 1.2), (16.7, -11.3, 1.2, 1.2), (-4.3, 12.8, 2.2, 1.3), (17.3, 4.9, 2.6, 0.7)]

FLAT = [(-4.1, 13.3, 2.0), (1.0, 8.4, 1.2), (5.6, 2.6, 1.2), (16.6, 0.8, 2.0), (17.25, 4.6, 1.6)] # Trodden level: middle and half width


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def away(px, pz, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = min(max(((px - a[0]) * dx + (pz - a[1]) * dz) / (dx * dx + dz * dz), 0.0), 1.0)
    return math.hypot(px - a[0] - dx * t, pz - a[1] - dz * t)


def rough(x, z):
    """A slow, uneven wave between about -1 and 1."""
    return 0.5 * math.sin(x * 0.9 + 1.3 * math.sin(z * 0.5)) + 0.3 * math.sin(z * 1.3 + 0.7 * x + 2.0) + 0.2 * math.sin(2.1 * x - 1.7 * z)


def ground(x, z):
    hx, hz = x - HILL[0], z - HILL[1]
    angle = math.atan2(hz, hx)
    wide = 1 + 0.07 * math.sin(3 * angle + 1.0) + 0.05 * math.sin(5 * angle)
    d = math.hypot(hx / 3.95, hz / 5.1) / wide
    hill = TOP * smooth(1.0, 0.2, d) if d < 1 else 0.0
    level = min(smooth(1.4, 3.4, math.hypot(x, z - 1.3)), smooth(1.0, 2.6, math.hypot(x + 8, z - 3)), smooth(1.0, 2.6, math.hypot(x + 8, z - 11.5)))
    west, north, east, south = STAIRS
    level = min(level, smooth(0.2, 1.8, math.hypot(max(west - x, 0, x - east), max(north - z, 0, z - south))))
    for cx, cz, r in FLAT:
        level = min(level, 0.15 + 0.85 * smooth(r, r + 1.6, math.hypot(x - cx, z - cz)))
    swell = (0.05 + 0.05 * rough(x, z)) * level
    edge = min(20 - x, 15 - z, z + 15 if x > 8 else 99) # The land rises a little to where the painted hills begin.
    bank = 0.24 * smooth(1.0, 0.1, edge) * level
    return round(0.012 + swell + max(hill, bank), 4)


def bare(x, z):
    """How worn the grass is here, from 0 to 1, before the paint is roughened."""
    most = 0.0
    for half, _, path in PATHS:
        for a, b in zip(path, path[1:]):
            most = max(most, smooth(half * 1.35, half * 0.55, away(x, z, a, b)))
    for cx, cz, rx, rz in WORN:
        most = max(most, 0.9 * smooth(1.15, 0.65, math.hypot((x - cx) / rx, (z - cz) / rz)))
    return most
