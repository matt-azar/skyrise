#!/usr/bin/env python3
"""The dining room of the Comet Diner: counter, stools, booths, soda fountain, coffee and pie. See diner.py."""
import math

from diner_kit import *

TOP, CHROME = "diner_counter_formica", "chrome"
SCRIPT = "diner/counter_"
FLUTES = STAINLESS
SEAM, PANEL, MIRROR = "#8d9396 r0.35 m0.8", "#d3d6d6 r0.3 m0.75", "#dfe8e8 r0.07 m1"
MILK_GLASS = "#fff1cf r0.35 g0.9"

COUNTER = (9.13, 8.8)
STOOLS = [5.4 + 1.07 * i for i in range(8)]
BACKS = [4.79 + 1.65 * i for i in range(7)] # Where bench backs stand
TABLES = [z + 0.825 for z in BACKS[:-1]]
BACK_BAR = (11.75, 11.3)


def rounded(w, l, r, n=7):
    """A rectangle seen from above, w along x and l along z, with round corners."""
    pts = []
    for cx, cz, a in ((w / 2 - r, l / 2 - r, 0), (-w / 2 + r, l / 2 - r, 90), (-w / 2 + r, -l / 2 + r, 180), (w / 2 - r, -l / 2 + r, 270)):
        pts += [[cx + r * math.cos(math.radians(a + 90 * i / n)), cz + r * math.sin(math.radians(a + 90 * i / n))] for i in range(n + 1)]
    return pts


def slab(w, l, r, thick, x, y, z, mat, n=7):
    """A flat plate with round corners, lying down, its underside at y."""
    pts = [[a, c + l / 2] for a, c in rounded(w, l, r, n)]
    return prism(pts, thick, x, y + thick / 2 - l / 2, z, mat, turn=[90, 0, 0])


# --- The counter. Guests sit on the -X side.

def counter():
    long, high = 9.2, 0.95
    parts = [
        slab(0.76, long, 0.3, 0.03, 0, high - 0.03, 0, TOP, 12),
        slab(0.774, long + 0.014, 0.306, 0.036, 0, high - 0.043, 0, CHROME, 12),
        slab(0.784, long + 0.024, 0.31, 0.006, 0, high - 0.04, 0, CHROME, 12), slab(0.784, long + 0.024, 0.31, 0.006, 0, high - 0.026, 0, CHROME, 12), slab(0.784, long + 0.024, 0.31, 0.006, 0, high - 0.012, 0, CHROME, 12),
        slab(0.4, long - 0.36, 0.17, 0.1, 0.12, 0, 0, INK), # Kick
        slab(0.46, long - 0.3, 0.2, 0.36, 0.12, 0.1, 0, FLUTES), slab(0.478, long - 0.282, 0.206, 0.03, 0.12, 0.09, 0, CHROME), slab(0.478, long - 0.282, 0.206, 0.03, 0.12, 0.45, 0, CHROME),
        slab(0.455, long - 0.305, 0.2, 0.42, 0.12, 0.47, 0, TURQUOISE), slab(0.478, long - 0.282, 0.206, 0.03, 0.12, 0.878, 0, CHROME),
        *[slab(0.466, long - 0.294, 0.203, 0.012, 0.12, y, 0, CHROME if y != 0.68 else CHERRY) for y in (0.64, 0.68, 0.72)], # Speed lines
        hit(0.62, high, long - 0.1, 0.06, 0, 0), hit(0.76, 0.06, long - 0.3, 0, high - 0.06, 0),
        tube([[-0.13, 0.2, -4.3], [-0.26, 0.2, -4.24], [-0.31, 0.2, -4.12], [-0.31, 0.2, 4.12], [-0.26, 0.2, 4.24], [-0.13, 0.2, 4.3]], 0.021, CHROME, sides=10), # Foot rail
    ]
    for i in range(8):
        z = -3.8 + 7.6 * i / 7
        parts += [tube([[-0.31, 0.2, 0], [-0.22, 0.16, 0], [-0.1, 0.15, 0]], 0.011, CHROME, 0, 0, z, sides=6), cyl(0.05, 0.012, -0.108, 0.125, z, CHROME, turn=[0, 0, 90])]
    # The side Dot works on: sliding doors, a shelf of cups and a towel rail
    for i in range(9):
        z = -3.76 + 0.94 * i
        parts += [b(0.012, 0.33, 0.9, 0.352, 0.115, z, PANEL), b(0.016, 0.016, 0.3, 0.366, 0.4, z, CHROME)]
    parts += [tube([[0.35, 0.8, -1.2], [0.4, 0.8, -1.2], [0.4, 0.8, 1.2], [0.35, 0.8, 1.2]], 0.008, CHROME, sides=6), b(0.012, 0.3, 0.42, 0.402, 0.52, -0.6, CREAM, r=0.004), b(0.014, 0.02, 0.42, 0.402, 0.56, -0.6, CHERRY)]
    return parts


def stool():
    """The foot. The top turns, so counter_stool.gd makes it."""
    return [lathe([[0, 0], [0.2, 0], [0.205, 0.006], [0.2, 0.014], [0.15, 0.026], [0.075, 0.05], [0.045, 0.09], [0.04, 0.12], [0.04, 0.5], [0.05, 0.505], [0.05, 0.53], [0, 0.53]], 0, 0, 0, CHROME, sides=28),
            cyl(0.092, 0.012, 0, 0.3, 0, CHROME), hit(0.3, 0.62, 0.3, 0, 0, 0)]


# --- Booths. A bench runs along x, its back over z = 0 and its seat toward +Z.

WIDE, BENCH_X = 1.7, 5.1 + 0.85


def bench(side):
    """One seat and its side of the back: channels of cherry vinyl under a cream roll."""
    parts, n = [], 15
    step = WIDE / n
    for i in range(n):
        x = -WIDE / 2 + step * (i + 0.5)
        mat = VINYL_CREAM if i in (4, 10) else VINYL
        parts.append(tube([[0, 0.44, side * 0.115], [0, 0.72, side * 0.088], [0, 0.98, side * 0.07], [0, 1.08, side * 0.045], [0, 1.115, side * 0.01]], step * 0.53, mat, x, 0, 0, sides=8))
        parts.append(tube([[0, 0.408, side * 0.1], [0, 0.412, side * 0.45], [0, 0.4, side * 0.5], [0, 0.36, side * 0.52]], step * 0.53, mat, x, 0, 0, sides=8))
    parts += [
        s(WIDE - 0.02, 0.24, 0.4, 0, 0.1, side * 0.27, TURQUOISE, r=0.01), b(WIDE - 0.02, 0.03, 0.404, 0, 0.32, side * 0.272, CHROME), b(WIDE - 0.06, 0.1, 0.36, 0, 0, side * 0.26, INK),
        tube([[-WIDE / 2, 0.355, side * 0.565], [WIDE / 2, 0.355, side * 0.565]], 0.006, VINYL_CREAM, sides=6), # Piping
        b(WIDE, 0.012, 0.02, 0, 0.462, side * 0.17, VINYL_CREAM, r=0.005),
        hit(WIDE, 0.46, 0.52, 0, 0, side * 0.3),
    ]
    return parts


def booth_back(double):
    roll = tube([[-WIDE / 2 - 0.004, 1.135, 0], [WIDE / 2 + 0.004, 1.135, 0]], 0.072 if double else 0.066, VINYL_CREAM, sides=14)
    parts = [b(WIDE, 1.03, 0.13 if double else 0.1, 0, 0.08, 0 if double else -0.02, VINYL_CREAM if double else TURQUOISE), roll, hit(WIDE, 1.18, 0.14, 0, 0, 0)]
    for z in ((-0.075, 0.075) if double else (0.07,)):
        parts.append(tube([[-WIDE / 2, 1.075, z], [WIDE / 2, 1.075, z]], 0.006, CHERRY, sides=6))
    if not double: # The outside of the end bench: steel and speed lines
        parts += [b(WIDE - 0.1, 0.5, 0.008, 0, 0.36, -0.072, FLUTES), *[b(WIDE - 0.02, 0.014, 0.012, 0, y, -0.073, CHROME) for y in (0.12, 0.34, 0.86, 0.9, 0.94)]]
    end = WIDE / 2 + 0.012 # The aisle end: a cream panel with a chrome edge, and the coat pole
    ways = (-1, 1) if double else (1,)
    for way in ways:
        outline = [[0, 0.1], [0.5, 0.1], [0.53, 0.16], [0.535, 0.36], [0.5, 0.44], [0.3, 0.47], [0.17, 0.52], [0.125, 0.62], [0.095, 0.98], [0.07, 1.08], [0, 1.1]]
        pts = [[way * a, y - 0.1] for a, y in outline]
        parts.append(prism(pts, 0.03, end, 0.1, 0, VINYL_CREAM, turn=[0, -90, 0]))
        parts.append(tube([[0.0, y, way * a] for a, y in outline[1:]], 0.0085, CHROME, end + 0.016, 0, 0, sides=6))
    parts += [cyl(0.026, 0.62, end - 0.03, 1.16, 0, CHROME), sph(0.045, 0.045, 0.045, end - 0.03, 1.77, 0, CHROME, sides=12), cyl(0.05, 0.02, end - 0.03, 1.19, 0, CHROME)]
    return parts


def seats(side):
    return [{"at": [x, 0.47, side * 0.31], "size": [0.75, 0.9, 0.46], **({"yaw": 180} if side < 0 else {})} for x in (-0.38, 0.38)]


def table():
    high = 0.77
    return [
        slab(1.35, 0.6, 0.09, 0.028, 0, high - 0.028, 0, TOP), slab(1.362, 0.612, 0.096, 0.032, 0, high - 0.038, 0, CHROME), slab(1.37, 0.62, 0.1, 0.005, 0, high - 0.03, 0, CHROME), slab(1.37, 0.62, 0.1, 0.005, 0, high - 0.016, 0, CHROME),
        *[lathe([[0, 0], [0.17, 0], [0.175, 0.008], [0.16, 0.018], [0.06, 0.04], [0.032, 0.07], [0.03, 0.1], [0.03, 0.68], [0.09, 0.725], [0.09, 0.735], [0, 0.735]], x, 0, 0, CHROME) for x in (-0.36, 0.36)],
        hit(1.35, 0.05, 0.6, 0, high - 0.05, 0), hit(1.0, 0.72, 0.1, 0, 0, 0),
    ]


# --- Light. A spun saucer on a rod, with milk glass under it.

def lamp(drop):
    return [
        lathe([[0, 0], [0.075, 0.004], [0.115, 0.022], [0.13, 0.05]], 0, 0, 0, MILK_GLASS, sides=28),
        lathe([[0.118, 0.046], [0.23, 0.05], [0.236, 0.056], [0.228, 0.062], [0.16, 0.09], [0.1, 0.125], [0.055, 0.15], [0.045, 0.19], [0.03, 0.2], [0, 0.2]], 0, 0, 0, TURQUOISE, sides=32),
        lathe([[0.231, 0.05], [0.24, 0.053], [0.24, 0.06], [0.231, 0.063]], 0, 0, 0, CHROME, sides=32), lathe([[0.1, 0.124], [0.108, 0.126], [0.106, 0.132], [0.092, 0.134]], 0, 0, 0, CHROME, sides=28),
        cyl(0.05, 0.03, 0, 0.195, 0, CHROME), cyl(0.012, drop - 0.2, 0, 0.2, 0, CHROME), lathe([[0, 0], [0.02, 0], [0.055, 0.03], [0.06, 0.04], [0, 0.04]], 0, drop - 0.04, 0, CHROME, sides=20),
    ]


# --- The back bar. It faces its worker at +Z, and +X is south.

def glass_row(x0, n, step, y, z, kind):
    shapes = {"tall": [[0.041, 0], [0.034, 0.03], [0.0265, 0.09], [0.0225, 0.14], [0.011, 0.16], [0.009, 0.168], [0.036, 0.18], [0.0375, 0.184], [0, 0.186]],
              "bell": [[0.0385, 0], [0.0385, 0.02], [0.031, 0.065], [0.0265, 0.1], [0.027, 0.135], [0.029, 0.139], [0, 0.14]],
              "tulip": [[0.056, 0], [0.046, 0.01], [0.04, 0.03], [0.035, 0.05], [0.012, 0.072], [0.0085, 0.084], [0.037, 0.098], [0.0385, 0.102], [0, 0.104]]}
    return [lathe(shapes[kind], x0 + step * i, y, z, "glass", sides=12) for i in range(n)]


def back_bar():
    high = 0.92
    parts = [
        b(3.76, 0.1, 0.72, 0, 0, -0.12, INK), s(3.8, 0.77, 0.86, 0, 0.1, -0.12, TURQUOISE, r=0.02), b(3.8, 0.03, 0.88, 0, 0.13, -0.12, CHROME, r=0.008),
        s(3.84, 0.05, 1.0, 0, high - 0.05, -0.08, STEEL, r=0.018), b(3.85, 0.012, 1.01, 0, high - 0.035, -0.08, CHROME),
        # Behind it: a mirror in steel, and glass shelves
        b(3.3, 1.12, 0.03, 0.25, high, -0.555, FLUTES), b(1.86, 0.66, 0.012, 0.0, high + 0.42, -0.535, MIRROR), b(3.32, 0.03, 0.05, 0.25, high + 1.1, -0.55, CHROME, r=0.01),
        *[b(1.94, 0.02, 0.022, 0.0, y, -0.53, CHROME, r=0.008) for y in (high + 0.41, high + 1.075)], *[b(0.02, 0.68, 0.022, x, high + 0.41, -0.53, CHROME) for x in (-0.96, 0.96)],
    ]
    for i in range(6):
        x = -1.575 + 0.63 * i
        parts += [b(0.58, 0.62, 0.016, x, 0.2, 0.312, CREAM if i % 2 else PANEL, r=0.006), b(0.2, 0.016, 0.02, x, 0.74, 0.33, CHROME, r=0.006), b(0.012, 0.55, 0.02, x + 0.315, 0.22, 0.312, CHROME)]
    for y in (high + 0.52, high + 0.8):
        parts += [b(1.84, 0.01, 0.17, 0.0, y, -0.445, "#bfe0de r0.08 a0.35"), b(1.86, 0.016, 0.012, 0.0, y - 0.003, -0.357, CHROME), *[b(0.012, 0.03, 0.16, x, y - 0.03, -0.45, CHROME) for x in (-0.8, 0.0, 0.8)]]
    parts += glass_row(-0.84, 9, 0.1, high + 0.532, -0.44, "tall") + glass_row(0.12, 7, 0.115, high + 0.532, -0.44, "tulip") + glass_row(-0.84, 9, 0.092, high + 0.812, -0.44, "bell") + glass_row(0.1, 9, 0.092, high + 0.812, -0.44, "bell")
    return parts


def fountain():
    """What stands still at the fountain. counter_fountain.gd knows these measures. y counts from the bar's top."""
    parts = [
        b(2.02, 0.012, 0.74, 0.0, 0, -0.0, PANEL, r=0.005), b(0.34, 0.006, 0.26, 0, 0.012, 0.22, SEAM), # The drain in front of the draft arm
        *[b(0.3, 0.004, 0.006, 0, 0.018, 0.12 + 0.02 * i, CHROME) for i in range(11)],
        # The syrup rail: six wells with pumps, and a step behind it for glasses
        s(0.8, 0.14, 0.17, -0.6, 0.01, -0.02, STEEL, r=0.02), b(0.8, 0.012, 0.172, -0.6, 0.118, -0.02, CHERRY),
        s(0.8, 0.2, 0.2, -0.6, 0.01, -0.22, STEEL, r=0.02), b(0.8, 0.012, 0.2, -0.6, 0.205, -0.22, CHROME, r=0.004),
        # The draft tower
        lathe([[0, 0], [0.085, 0], [0.09, 0.01], [0.08, 0.025], [0.05, 0.05], [0.042, 0.1], [0.042, 0.3], [0.055, 0.32], [0.075, 0.35], [0.08, 0.39], [0.065, 0.43], [0.03, 0.455], [0, 0.46]], 0, 0.012, -0.03, CHROME, sides=28),
        lathe([[0.0795, 0], [0.083, 0.004], [0.083, 0.03], [0.0795, 0.034]], 0, 0.385, -0.03, CHERRY, sides=28),
        tube([[0, 0.375, 0.03], [0, 0.4, 0.1], [0, 0.395, 0.18], [0, 0.36, 0.215], [0, 0.31, 0.22]], 0.014, CHROME, sides=12), cyl(0.036, 0.04, 0, 0.29, 0.22, CHROME),
        # Ice cream, in a chest with three round wells
        s(0.56, 0.09, 0.28, 0.49, 0.01, -0.09, STEEL, r=0.02), b(0.562, 0.01, 0.282, 0.49, 0.03, -0.09, TURQUOISE),
        # The mixer: a foot, a post for each spindle and a row of motors
        s(0.46, 0.03, 0.22, 0.62, 0.012, -0.36, "#e8eee6 r0.25", r=0.012), b(0.46, 0.36, 0.06, 0.62, 0.03, -0.45, "#7fc8b4 r0.25", r=0.02),
    ]
    for i, tint in enumerate(("#f6e8c4 r0.7", "#6d4126 r0.7", "#ee9fa6 r0.7")):
        x = 0.31 + 0.18 * i
        parts += [lathe([[0.066, 0], [0.079, 0.0], [0.081, 0.006], [0.079, 0.012], [0.068, 0.012]], x, 0.096, -0.09, CHROME, sides=24), sph(0.138, 0.03, 0.138, x, 0.083, -0.09, tint, sides=16), sph(0.05, 0.024, 0.06, x + 0.02, 0.092, -0.1, tint, sides=10)]
    for i in range(3):
        x = 0.47 + 0.15 * i
        parts += [lathe([[0.04, 0], [0.056, 0.008], [0.06, 0.03], [0.06, 0.1], [0.05, 0.128], [0.02, 0.14], [0, 0.14]], x, 0.36, -0.37, "#7fc8b4 r0.25", sides=20), lathe([[0.0605, 0], [0.063, 0.003], [0.063, 0.012], [0.0605, 0.015]], x, 0.385, -0.37, CHROME, sides=20),
                  cyl(0.007, 0.2, x, 0.165, -0.37, CHROME), lathe([[0, 0], [0.017, 0.002], [0.019, 0.007], [0.012, 0.012], [0, 0.012]], x, 0.16, -0.37, CHROME, sides=12), b(0.05, 0.012, 0.03, x, 0.22, -0.415, CHROME, r=0.004)]
    return parts


def pie_case():
    """The frame. Its doors, its turning shelves and the pies are made by counter_pies.gd."""
    w, d, h = 0.74, 0.56, 0.86
    parts = [s(w, 0.09, d, 0, 0, 0, STEEL, r=0.02), b(w + 0.004, 0.02, d + 0.004, 0, 0.034, 0, CHERRY), s(w, 0.07, d, 0, h - 0.07, 0, STEEL, r=0.025), b(w + 0.004, 0.012, d + 0.004, 0, h - 0.05, 0, CHERRY),
             b(w - 0.03, h - 0.16, 0.012, 0, 0.09, -d / 2 + 0.012, MIRROR), hit(w, h, 0.05, 0, 0, -d / 2 + 0.02),
             b(w - 0.06, 0.012, d - 0.06, 0, h - 0.084, 0, "#fff0cc r0.5 g1.6"), *[b(0.006, h - 0.16, d - 0.05, x, 0.09, 0, "glass") for x in (-w / 2 + 0.012, w / 2 - 0.012)]]
    for x in (-w / 2 + 0.014, w / 2 - 0.014):
        parts += [b(0.026, h - 0.14, 0.026, x, 0.08, z, CHROME, r=0.01) for z in (-d / 2 + 0.016, d / 2 - 0.016)]
    parts += [b(w - 0.03, 0.012, 0.034, 0, y, d / 2 - 0.02, CHROME) for y in (0.088, h - 0.084)]
    return parts


def coffee():
    """The urn and the warmers. counter_coffee.gd makes what pours."""
    parts = [
        # The urn, on three legs, with a sight glass
        *[tube([[0.12 * math.sin(a), 0, 0.12 * math.cos(a)], [0.13 * math.sin(a), 0.05, 0.13 * math.cos(a)], [0.11 * math.sin(a), 0.1, 0.11 * math.cos(a)]], 0.012, CHROME, 0, 0, -0.1, sides=6) for a in (0.5, 2.6, 4.7)],
        lathe([[0, 0], [0.12, 0], [0.15, 0.02], [0.155, 0.05], [0.155, 0.36], [0.16, 0.37], [0.162, 0.385], [0.155, 0.395], [0.14, 0.43], [0.09, 0.47], [0.04, 0.485], [0, 0.487]], 0, 0.1, -0.1, CHROME, sides=36),
        lathe([[0.1552, 0], [0.158, 0.004], [0.158, 0.016], [0.1552, 0.02]], 0, 0.42, -0.1, CHERRY, sides=36), lathe([[0, 0], [0.014, 0], [0.01, 0.02], [0.024, 0.035], [0.02, 0.05], [0, 0.056]], 0, 0.585, -0.1, INK, sides=14),
        cyl(0.014, 0.22, 0.05, 0.22, 0.062, "#2a1208 r0.1"), cyl(0.024, 0.02, 0.05, 0.2, 0.062, CHROME), cyl(0.024, 0.02, 0.05, 0.44, 0.062, CHROME),
        cyl(0.034, 0.06, 0, 0.16, 0.075, CHROME, turn=[90, 0, 0]), cyl(0.02, 0.05, 0, 0.145, 0.1, CHROME), hit(0.32, 0.6, 0.32, 0, 0, -0.1),
        b(0.2, 0.012, 0.16, 0, 0, 0.17, SEAM, r=0.004), *[b(0.18, 0.004, 0.005, 0, 0.012, 0.11 + 0.02 * i, CHROME) for i in range(7)],
        # Warmers
        s(0.24, 0.07, 0.42, 0.31, 0, 0.0, STEEL, r=0.018), b(0.242, 0.01, 0.422, 0.31, 0.012, 0.0, CHERRY),
        *[cyl(0.17, 0.012, 0.31, 0.068, z, "#26282b r0.5") for z in (-0.1, 0.1)], *[sph(0.016, 0.016, 0.01, 0.26 + 0.1 * i, 0.03, 0.212, "#ff7a30 r0.4 g2", sides=8) for i in range(2)],
    ]
    for i in range(3): # Cups in stacks, upside down
        for j in range(3):
            parts.append(lathe([[0.04, 0], [0.0395, 0.03], [0.035, 0.05], [0.027, 0.062], [0.0225, 0.068], [0, 0.068]], -0.27 + 0.09 * i - 0.03, 0.0 + 0.07 * j, 0.28 if i < 1 else -0.33 + 0.0 * i, "#f4eddb r0.2", sides=16))
    return parts


# --- Small things

def place():
    """A place laid for one, on a paper mat. counter_place.gd adds the cup and whatever somebody ordered. y 0 is the counter's top."""
    parts = [b(0.4, 0.0012, 0.28, 0, 0, 0, "#e7dfc8 r0.9"), b(0.37, 0.0015, 0.004, 0, 0, 0.125, TURQUOISE), b(0.37, 0.0015, 0.004, 0, 0, -0.125, TURQUOISE), b(0.004, 0.0015, 0.25, 0.185, 0, 0, TURQUOISE), b(0.004, 0.0015, 0.25, -0.185, 0, 0, TURQUOISE),
             b(0.075, 0.003, 0.17, -0.145, 0.0012, 0.02, "#fbf8f0 r0.95")]
    for x, head in ((-0.16, 0.016), (-0.13, 0.013)): # A fork and a knife
        parts += [b(0.008, 0.0025, 0.09, x, 0.0042, 0.06, STEEL, r=0.001), b(head, 0.0024, 0.07, x, 0.0042, -0.02, STEEL, r=0.001)]
    parts += [lathe([[0, 0], [0.026, 0], [0.028, 0.004], [0.032, 0.1], [0.0305, 0.1], [0.027, 0.008], [0, 0.006]], 0.16, 0, -0.09, "glass", sides=16), cyl(0.056, 0.001, 0.16, 0.078, -0.09, "#dcebee r0.05 a0.4")]
    return parts


def high_chair():
    wood = "#c98f4c r0.45"
    parts = [hit(0.42, 0.9, 0.42, 0, 0, 0)]
    for x in (-1, 1):
        for z in (-1, 1):
            parts.append(tube([[x * 0.21, 0, z * 0.21], [x * 0.15, 0.55, z * 0.14]], 0.015, wood, sides=8))
        parts += [tube([[x * 0.19, 0.2, -0.19], [x * 0.19, 0.2, 0.19]], 0.009, wood, sides=6), tube([[x * 0.15, 0.55, -0.14], [x * 0.155, 0.74, -0.15], [x * 0.155, 0.74, 0.1], [x * 0.15, 0.56, 0.11]], 0.011, wood, sides=8)]
    parts += [tube([[-0.2, 0.16, 0.19], [0.2, 0.16, 0.19]], 0.011, wood, sides=6), b(0.34, 0.025, 0.32, 0, 0.55, 0, VINYL, r=0.012), tube([[-0.14, 0.56, -0.14], [-0.14, 0.95, -0.19], [0.14, 0.95, -0.19], [0.14, 0.56, -0.14]], 0.013, wood, sides=8),
              *[tube([[x, 0.57, -0.145], [x, 0.95, -0.19]], 0.007, wood, sides=6) for x in (-0.07, 0, 0.07)], b(0.26, 0.07, 0.016, 0, 0.9, -0.186, CHERRY, r=0.007, turn=[-7, 0, 0])]
    return parts


wprops(apart=True, name="diner_counter", props={
    "diner_counter_counter": prop(counter()),
    "diner_counter_stool": prop(stool(), script=SCRIPT + "stool", lods=True, merge=True),
    "diner_counter_booth_end": prop(booth_back(False) + bench(1), seats=seats(1), lods=True),
    "diner_counter_booth": prop(booth_back(True) + bench(1) + bench(-1), seats=seats(1) + seats(-1), lods=True),
    "diner_counter_table": prop(table()),
    "diner_counter_lamp": prop(lamp(1.2), lods=True),
    "diner_counter_back_bar": prop(back_bar(), lods=True),
    "diner_counter_fountain": prop(fountain(), script=SCRIPT + "fountain", lods=True),
    "diner_counter_pie_case": prop(pie_case(), script=SCRIPT + "pies"),
    "diner_counter_coffee": prop(coffee(), script=SCRIPT + "coffee", lods=True),
    "diner_counter_place": prop(place(), script=SCRIPT + "place"),
    "diner_counter_caddy": prop([hit(0.3, 0.16, 0.16, 0, 0, 0)], script=SCRIPT + "caddy"),
    "diner_counter_straws": prop([hit(0.1, 0.2, 0.1, 0, 0, 0)], script=SCRIPT + "straws"),
    "diner_counter_doughnuts": prop([hit(0.24, 0.12, 0.24, 0, 0, 0)], script=SCRIPT + "doughnuts"),
    "diner_counter_desserts": prop([hit(0.34, 0.04, 0.34, 0, 0, 0)], script=SCRIPT + "desserts"),
    "diner_counter_sweets": prop([hit(0.2, 0.1, 0.12, 0, 0, 0)], script=SCRIPT + "sweets"),
    "diner_counter_register": prop([hit(0.42, 0.42, 0.4, 0, 0, 0)], script=SCRIPT + "register"),
    "diner_counter_checks": prop([hit(0.1, 0.02, 0.1, -0.12, 0, 0)], script=SCRIPT + "checks"),
    "diner_counter_full_cup": prop([hit(0.1, 0.06, 0.1, 0, 0, 0)], script=SCRIPT + "full_cup"),
    "diner_counter_gumballs": prop([hit(0.28, 1.2, 0.28, 0, 0, 0)], script=SCRIPT + "gumballs"),
    "diner_counter_hook": prop([], script=SCRIPT + "hook"),
    "diner_counter_high_chair": prop(high_chair(), script=SCRIPT + "high_chair"),
    "diner_counter_guests": prop([], script=SCRIPT + "guests"),
})

T = 0.95
PROPS = [
    P("counter_counter", "diner_counter_counter", *COUNTER), P("counter_guests", "diner_counter_guests", 9.0, 9.0, y=1.0),
    *[P(f"counter_stool_{i + 1}", "diner_counter_stool", 8.4, z, 90) for i, z in enumerate(STOOLS)],
    *[P(f"counter_place_{i + 1}", "diner_counter_place", 8.93, z, 270, T, place=f"stool:{i + 1}") for i, z in enumerate(STOOLS)],
    *[P(f"counter_caddy_{i + 1}", "diner_counter_caddy", 9.1, STOOLS[2 * i] + 0.535, 270, T) for i in range(4)],
    P("counter_straws_1", "diner_counter_straws", 9.12, STOOLS[1] + 0.535, 270, T), P("counter_straws_2", "diner_counter_straws", 9.0, 13.12, 270, T),
    P("counter_doughnuts", "diner_counter_doughnuts", 9.18, STOOLS[3] + 0.535, 270, T), P("counter_desserts", "diner_counter_desserts", 9.18, STOOLS[5] + 0.535, 270, T),
    P("counter_register", "diner_counter_register", 9.2, 4.66, 90, T), P("counter_sweets", "diner_counter_sweets", 8.92, 4.92, 270, T), P("counter_checks", "diner_counter_checks", 9.36, 5.36, 90, T),
    P("counter_full_cup", "diner_counter_full_cup", 9.26, 12.98, 250, T),
    P("counter_back_bar", "diner_counter_back_bar", *BACK_BAR, 270), P("counter_fountain", "diner_counter_fountain", 11.62, 11.3, 270, 0.92),
    P("counter_coffee", "diner_counter_coffee", 11.66, 9.82, 270, 0.92), P("counter_pies", "diner_counter_pie_case", 11.72, 12.78, 270, 0.92),
    P("counter_booth_end_north", "diner_counter_booth_end", BENCH_X, BACKS[0]), P("counter_booth_end_south", "diner_counter_booth_end", BENCH_X, BACKS[6], 180),
    *[P(f"counter_booth_{i}", "diner_counter_booth", BENCH_X, BACKS[i]) for i in range(1, 6)],
    *[P(f"counter_table_{i + 1}", "diner_counter_table", 5.795, z) for i, z in enumerate(TABLES)],
    *[P(f"counter_dining_caddy_{i + 1}", "diner_counter_caddy", x, z, yaw, 0.746) for i, (x, z, yaw) in enumerate(((6.35, -1.0, 90), (11.1, -.75, 270), (6.35, 1.35, 90)))],
    *[P(f"counter_table_caddy_{i + 1}", "diner_counter_caddy", 5.52, z, 90, 0.77) for i, z in enumerate(TABLES)],
    *[P(f"counter_booth_place_{i + 1}", "diner_counter_place", 6.16, z + (0.14 if i % 2 else -0.14), 0 if i % 2 else 180, 0.77, place=f"booth:{i + 1}") for i, z in enumerate(TABLES)],
    *[P(f"counter_lamp_{i + 1}", "diner_counter_lamp", 5.95, z, y=2.0) for i, z in enumerate(TABLES)],
    *[P(f"counter_lamp_{i + 7}", "diner_counter_lamp", 9.13, 5.4 + 1.8725 * i, y=2.0) for i in range(5)],
    *[P(f"counter_hook_{i + 1}", "diner_counter_hook", BENCH_X + 0.832, z, 90, 1.62, holds=what) for i, (z, what) in enumerate(zip(BACKS, ("hat", "", "jacket", "", "", "scarf", "")))],
    P("counter_gumballs", "diner_counter_gumballs", 5.32, 4.42, 90), P("counter_high_chair", "diner_counter_high_chair", 7.5, 14.45, 180),
]
LIGHTS = [
    *[glow(f"counter_booths_{i + 1}", 6.0, z, 1.9, 0.9, 3.6) for i, z in enumerate((6.4, 9.75, 13.0))],
    *[glow(f"counter_top_{i + 1}", 8.95, z, 1.95, 1.0, 4.2) for i, z in enumerate((5.6, 8.8, 12.0))],
    glow("counter_fountain", 11.2, 11.3, 2.35, 0.9, 3.2),
]
VIEWS = [
    view("counter_room", 7.6, 3.4, 190, -8), view("counter_stools", 7.5, 4.6, 215, -16), view("counter_booths", 8.0, 14.3, 35, -14), view("counter_seat", 5.6, 8.09 + 0.3, 200, -10, y=1.25),
    view("counter_top", 8.2, 9.0, 250, -32), view("counter_table", 7.1, 7.27, 90, -36), view("counter_fountain", 10.0, 11.3, 270, -14), view("counter_fountain_use", 10.0, 11.3, 270, station="Generated/Props/CounterFountain/Station", use=True),
    view("counter_pies", 10.7, 12.9, 270, -10), view("counter_coffee", 10.7, 9.9, 270, -12), view("counter_register", 10.3, 4.9, 75, -22), view("counter_behind", 10.3, 13.6, 12, -12),
    view("counter_menu", 7.2, 8.9, 90, station="Generated/Props/CounterTableCaddy3/Station", use=True), view("counter_door", 6.6, 2.6, 215, -10),
]
