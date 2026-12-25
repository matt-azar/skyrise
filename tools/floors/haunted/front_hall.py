"""The hall of the Merrow House: visitors' book, candelabrum, clock, mirror, raven and the landing."""
import math

from floor_kit import *

WOOD, IRON, BRASS, PLUM, BLACK, STONE = "haunted_wood", "haunted_iron", "haunted_brass", "haunted_velvet_plum", "haunted_velvet_black", "haunted_stone"
F = "haunted/front/"
LEG = [[0, 0], [0.022, 0], [0.03, 0.03], [0.018, 0.06], [0.03, 0.12], [0.036, 0.2], [0.02, 0.28], [0.026, 0.33], [0, 0.33]]


def scaled(points, h, r=1.0):
    top = max(p[1] for p in points)
    return [[p[0] * r, p[1] * h / top] for p in points]


def candelabrum():
    """Arms for the seven candles of front_candelabrum.gd, on a draped plinth."""
    spots = [(-0.78, 1.5), (-0.53, 1.68), (-0.27, 1.82), (0, 1.95), (0.27, 1.82), (0.53, 1.68), (0.78, 1.5)]
    parts = [s(1.05, 0.14, 0.62, 0, 0, 0, WOOD, r=0.02), b(0.92, 0.03, 0.5, 0, 0.14, 0, BLACK, r=0.012), hit(0.5, 1.9, 0.3, 0, 0, 0)]
    for k in range(4): # Four clawed feet.
        a = k * math.pi / 2 + math.pi / 4
        c, d = math.cos(a), math.sin(a)
        parts.append(tube([[c * 0.03, 0.42, d * 0.03], [c * 0.09, 0.4, d * 0.09], [c * 0.13, 0.28, d * 0.12], [c * 0.16, 0.2, d * 0.14], [c * 0.21, 0.185, d * 0.17]], 0.019, BRASS))
        parts.append(sph(0.06, 0.045, 0.06, c * 0.21, 0.17, d * 0.17, BRASS, sides=10))
    stem = [[0, 0], [0.04, 0], [0.055, 0.05], [0.03, 0.1], [0.075, 0.2], [0.082, 0.28], [0.04, 0.36], [0.024, 0.42], [0.022, 0.72], [0.04, 0.75], [0.02, 0.8], [0.024, 1.02], [0.06, 1.1], [0.066, 1.16], [0.03, 1.22], [0.02, 1.3], [0.02, 1.52], [0, 1.52]]
    parts.append(lathe(stem, 0, 0.4, 0, BRASS))
    for x, y in spots:
        parts += [lathe([[0, 0], [0.012, 0], [0.05, 0.018], [0.056, 0.03], [0.02, 0.024], [0.02, 0.05], [0, 0.05]], x, y - 0.035, 0, BRASS)]
        if x:
            s_ = 1 if x > 0 else -1
            low = 1.08 + abs(x) * 0.12
            pts = []
            for i in range(15):
                t = i / 14
                pts.append([s_ * abs(x) * (1 - (1 - t) ** 1.8), low - 0.16 * math.sin(t * math.pi) + (y - 0.035 - low) * t ** 2.4, 0])
            parts.append(tube(pts, 0.0125, BRASS))
            m = pts[8]
            parts.append(tube([[m[0] + s_ * math.cos(j * 0.6) * 0.012 * (8 - j) * 0.6, m[1] - 0.05 + math.sin(j * 0.6) * 0.012 * (8 - j) * 0.6, 0] for j in range(9)], 0.006, BRASS, sides=5))
    for s_ in (-1, 1): # The moth.
        parts.append(prism([[s_ * a, c] for a, c in ((0.01, 0.1), (0.1, 0.19), (0.2, 0.21), (0.19, 0.12), (0.1, 0.05), (0.13, -0.02), (0.06, -0.06), (0.01, 0.02))], 0.012, 0, 1.45, -0.055, BRASS))
    parts.append(sph(0.03, 0.17, 0.03, 0, 1.43, -0.06, BRASS, sides=10))
    # Black crepe over the plinth.
    parts += [prism([[-0.46, 0], [0.46, 0], [0.4, -0.05], [0.23, -0.11], [0, -0.13], [-0.23, -0.11], [-0.4, -0.05]], 0.012, 0, 0.14, z, BLACK) for z in (-0.316, 0.316)]
    return parts


def lectern():
    top = 1.08
    parts = [lathe([[0, 0], [0.05, 0], [0.06, 0.08], [0.035, 0.16], [0.03, 0.3], [0.05, 0.36], [0.03, 0.44], [0.042, 0.6], [0.028, 0.74], [0.05, 0.8], [0.05, 0.84], [0, 0.84]], 0, 0.14, 0, WOOD)]
    for k in range(3):
        a = k * 2 * math.pi / 3 + math.pi / 2
        parts.append(tube([[0, 0.2, 0], [math.cos(a) * 0.12, 0.19, math.sin(a) * 0.12], [math.cos(a) * 0.23, 0.06, math.sin(a) * 0.23], [math.cos(a) * 0.29, 0.02, math.sin(a) * 0.29]], 0.022, WOOD))
    tilt = [24, 0, 0]
    parts += [b(0.6, 0.025, 0.42, 0, top - 0.055, 0, WOOD, turn=tilt), b(0.6, 0.05, 0.025, 0, top - 0.13, 0.215, WOOD, turn=tilt), hit(0.5, 1.1, 0.36, 0, 0, 0)]
    return parts


def easel():
    parts = [b(0.03, 1.95, 0.03, s_ * 0.24, 0.02, -0.05, WOOD, turn=[-5, 0, -s_ * 6]) for s_ in (-1, 1)]
    parts += [b(0.028, 1.75, 0.028, 0, 0.0, -0.3, WOOD, turn=[14, 0, 0]), b(0.75, 0.04, 0.07, 0, 0.8, 0.03, WOOD), b(0.36, 0.035, 0.025, 0, 1.79, -0.1, WOOD), b(0.62, 0.03, 0.025, 0, 0.42, 0.0, WOOD)]
    parts += [lathe([[0, 0], [0.016, 0], [0.02, 0.02], [0.008, 0.04], [0.018, 0.07], [0, 0.1]], s_ * 0.135, 1.95, -0.14, BRASS, sides=10) for s_ in (-1, 1)]
    parts.append(hit(0.6, 1.8, 0.3, 0, 0, -0.08))
    return parts


def settle():
    """A long carved seat with a high back."""
    w = 1.55
    parts = [b(w, 0.05, 0.5, 0, 0.4, 0.02, WOOD, r=0.01), b(w - 0.12, 0.07, 0.44, 0, 0.445, 0.03, PLUM, r=0.03), b(w, 0.09, 0.04, 0, 0.31, 0.24, WOOD)]
    for s_ in (-1, 1):
        parts += [lathe(scaled(LEG, 0.31, 1.15), s_ * (w / 2 - 0.05), 0, 0.22, WOOD, sides=14), b(0.06, 1.32, 0.05, s_ * (w / 2 - 0.03), 0, -0.21, WOOD),
                  lathe([[0, 0], [0.022, 0], [0.03, 0.03], [0.012, 0.06], [0.03, 0.1], [0, 0.15]], s_ * (w / 2 - 0.03), 1.32, -0.21, WOOD, sides=12),
                  b(0.06, 0.045, 0.46, s_ * (w / 2 - 0.03), 0.68, 0.0, WOOD, r=0.015), lathe(scaled(LEG, 0.24, 0.8), s_ * (w / 2 - 0.03), 0.445, 0.2, WOOD, sides=10),
                  sph(0.08, 0.08, 0.07, s_ * (w / 2 - 0.03), 0.665, 0.23, WOOD, sides=12)]
    parts += [b(w - 0.1, 0.09, 0.04, 0, y, -0.21, WOOD) for y in (0.5, 1.14)] + [b(w - 0.1, 0.03, 0.06, 0, 1.23, -0.21, WOOD)]
    crest = [[-0.55, 0], [0.55, 0], [0.42, 0.05], [0.3, 0.06], [0.2, 0.15], [0, 0.23], [-0.2, 0.15], [-0.3, 0.06], [-0.42, 0.05]]
    parts.append(prism(crest, 0.035, 0, 1.26, -0.21, WOOD))
    for i in range(4):
        x = (i - 1.5) * 0.36
        parts += [b(0.33, 0.55, 0.02, x, 0.59, -0.215, WOOD), b(0.24, 0.44, 0.035, x, 0.645, -0.21, PLUM, r=0.012)]
    parts += [prism([[s_ * a, c] for a, c in ((0.0, 0.08), (0.09, 0.15), (0.17, 0.15), (0.13, 0.08), (0.08, 0.02), (0, 0))], 0.02, 0, 1.3, -0.185, BRASS) for s_ in (-1, 1)]
    parts += [hit(w, 0.46, 0.5, 0, 0, 0.02), hit(w, 1.3, 0.08, 0, 0, -0.2)]
    return prop(parts, merge=True, seats=[{"at": [x, 0.52, 0.05], "size": [0.7, 1.1, 0.55]} for x in (-0.36, 0.36)])


def coat_stand():
    parts = [lathe([[0, 0], [0.18, 0], [0.18, 0.03], [0.06, 0.06], [0.035, 0.12], [0.05, 0.2], [0.028, 0.3], [0.026, 1.0], [0.045, 1.05], [0.024, 1.1], [0.022, 1.7], [0.05, 1.76], [0.02, 1.82], [0.03, 1.87], [0, 1.9]], 0, 0, 0, WOOD, solid=True)]
    for k in range(4):
        a = k * math.pi / 2 + 0.5
        c, d = math.cos(a), math.sin(a)
        parts += [tube([[0, 1.55, 0], [c * 0.1, 1.55, d * 0.1], [c * 0.18, 1.62, d * 0.18], [c * 0.21, 1.72, d * 0.21]], 0.011, BRASS), sph(0.035, 0.035, 0.035, c * 0.21, 1.705, d * 0.21, BRASS, sides=10)]
    # A caped overcoat that nobody came back for.
    c, d = math.cos(0.5 + math.pi), math.sin(0.5 + math.pi)
    coat = [[0, 0], [0.2, 0.0], [0.19, 0.5], [0.15, 0.95], [0.17, 1.1], [0.12, 1.2], [0.045, 1.25], [0, 1.25]]
    parts += [lathe(coat, c * 0.24, 0.42, d * 0.24, "#17171c r0.95", sides=16), lathe([[0, 0], [0.215, 0], [0.16, 0.22], [0.05, 0.31], [0, 0.31]], c * 0.24, 1.35, d * 0.24, "#1d1d23 r0.95", sides=16)]
    for s_ in (-1, 1):
        parts.append(tube([[c * 0.24 - d * s_ * 0.13, 1.52, d * 0.24 + c * s_ * 0.13], [c * 0.26 - d * s_ * 0.22, 1.25, d * 0.26 + c * s_ * 0.22], [c * 0.28 - d * s_ * 0.21, 0.9, d * 0.28 + c * s_ * 0.21]], 0.052, "#17171c r0.95"))
    return parts


def console():
    w, h = 1.25, 0.82
    parts = [b(w, 0.035, 0.4, 0, h - 0.035, 0, WOOD, r=0.01), b(w - 0.08, 0.1, 0.34, 0, h - 0.135, 0, WOOD), b(w - 0.1, 0.025, 0.32, 0, 0.16, 0, WOOD)]
    parts += [lathe(scaled(LEG, h - 0.13, 1.2), s_ * (w / 2 - 0.08), 0, z, WOOD, sides=12) for s_ in (-1, 1) for z in (-0.13, 0.13)]
    parts += [prism([[-0.4, 0.05], [0.4, 0.05], [0.25, 0], [0.08, -0.06], [-0.08, -0.06], [-0.25, 0]], 0.02, 0, h - 0.17, 0.17, WOOD), hit(w, h, 0.38, 0, 0, 0)]
    return parts


def tray():
    return [lathe([[0, 0], [0.05, 0], [0.03, 0.02], [0.02, 0.05], [0.12, 0.06], [0.15, 0.08], [0.145, 0.075], [0.11, 0.055], [0, 0.055]], 0, 0, 0, "haunted_silver")] + [b(0.1, 0.0015, 0.062, x, 0.062 + i * 0.002, z, "#e6dcc4 r0.8", turn=[0, t, 0]) for i, (x, z, t) in enumerate(((0.03, 0.03, 30), (-0.04, 0.02, -50), (0.01, -0.03, 80), (0, 0, 10)))]


def raven():
    """The bird without its head, on a stand with a dome's base."""
    black = "#0c0d12 r0.42"
    parts = [lathe([[0, 0], [0.14, 0], [0.145, 0.03], [0.12, 0.05], [0.04, 0.07], [0.022, 0.12], [0.022, 0.2], [0, 0.2]], 0, 0, 0, WOOD), tube([[-0.13, 0.2, 0], [0, 0.205, 0], [0.13, 0.2, 0]], 0.014, "museum_bark")]
    parts += [b(0.17, 0.034, 0.004, 0, 0.018, 0.143, BRASS)]
    parts += [sph(0.13, 0.25, 0.17, 0, 0.215, -0.02, black), sph(0.1, 0.16, 0.12, 0, 0.32, 0.02, black)]
    for s_ in (-1, 1):
        parts.append(b(0.022, 0.23, 0.12, s_ * 0.062, 0.2, -0.05, black, r=0.01, turn=[24, 0, s_ * 6]))
        parts += [b(0.016, 0.2, 0.04 - i * 0.006, s_ * (0.058 - i * 0.008), 0.1 + i * 0.012, -0.13 - i * 0.006, black, r=0.006, turn=[30, 0, 0]) for i in range(3)]
        parts += [cyl(0.01, 0.045, s_ * 0.03, 0.205, 0.0, "#26221e r0.6")]
        parts += [b(0.007, 0.007, 0.05, s_ * 0.03 + e * 0.011, 0.21, 0.012, "#26221e r0.6", turn=[0, e * 14, 0]) for e in (-1, 0, 1)]
    parts += [b(0.085, 0.014, 0.17, 0, 0.13, -0.16, black, r=0.005, turn=[-52, 0, 0])]
    return parts


def pedestal(h, w=0.34, mat=WOOD):
    return [b(w, 0.07, w, 0, 0, 0, mat), b(w - 0.05, 0.03, w - 0.05, 0, 0.07, 0, mat), lathe([[0, 0], [0.12, 0], [0.1, 0.04], [0.085, 0.1], [0.075, h - 0.3], [0.11, h - 0.2], [0.12, h - 0.16], [0, h - 0.16]], 0, 0.1, 0, mat), b(w - 0.04, 0.035, w - 0.04, 0, h - 0.065, 0, mat), b(w, 0.03, w, 0, h - 0.03, 0, mat), hit(w, h, w, 0, 0, 0)]


def sideboard():
    w = 2.5
    parts = [b(w, 0.04, 0.42, 0, 0.88, 0, WOOD, r=0.012), b(w - 0.08, 0.62, 0.36, 0, 0.24, 0, WOOD), b(w, 0.06, 0.42, 0, 0.2, 0, WOOD)]
    parts += [lathe(scaled(LEG, 0.2, 1.7), x, 0, z, WOOD, sides=12) for x in (-1.15, -0.4, 0.4, 1.15) for z in (-0.14, 0.14)]
    for x in (-0.92, -0.31, 0.31, 0.92):
        parts += [b(0.54, 0.5, 0.016, x, 0.3, 0.182, WOOD), b(0.42, 0.38, 0.026, x, 0.36, 0.184, WOOD, r=0.008)]
        parts.append(prism([[0, 0.06], [0.05, 0.1], [0.11, 0.1], [0.06, 0.03], [0.05, -0.03], [0, 0], [-0.05, -0.03], [-0.06, 0.03], [-0.11, 0.1], [-0.05, 0.1]], 0.012, x, 0.52, 0.2, BRASS))
    parts += [hit(w, 0.9, 0.42, 0, 0, 0)]
    return parts


def spandrel():
    """Paneling that closes the side of the lower stair. The origin is the foot of the flight; it runs along +x."""
    run, rise = 2.95, 1.93
    parts = [prism([[0.12, 0], [run, 0], [run, rise], [0.12, 0.06]], 0.03, 0, 0, 0, WOOD)]
    parts += [b(run - 0.1, 0.16, 0.05, run / 2 + 0.05, 0, 0.0, WOOD)]
    for i in range(4):
        a, c = 0.55 + i * 0.6, 0.55 + i * 0.6 + 0.5
        up = lambda x: rise * x / run - 0.2
        if up(a) < 0.3:
            continue
        parts.append(prism([[a, 0.24], [c, 0.24], [c, up(c)], [a, up(a)]], 0.046, 0, 0, 0, WOOD))
        parts.append(prism([[a + 0.05, 0.29], [c - 0.05, 0.29], [c - 0.05, up(c - 0.05) - 0.06], [a + 0.05, up(a + 0.05) - 0.06]], 0.062, 0, 0, 0, WOOD))
    parts += [hit(run - 1.0, 1.0, 0.05, 1.0 + (run - 1.0) / 2, 0, 0), hit(0.9, 0.3, 0.05, 0.6, 0, 0)]
    return parts


def cupboard_wall():
    """The end of the space under the stair, below the landing."""
    parts = [s(1.72, 1.92, 0.04, 0, 0, 0, WOOD), b(1.72, 0.16, 0.06, 0, 0, 0.01, WOOD)]
    parts += [b(0.6, 1.4, 0.06, x, 0.3, 0.0, WOOD) for x in (-0.42, 0.42)] + [b(0.48, 1.28, 0.075, x, 0.36, 0.0, WOOD) for x in (-0.42, 0.42)]
    return parts


def newel_lamp():
    return [lathe([[0, 0], [0.06, 0], [0.065, 0.02], [0.03, 0.05], [0.022, 0.1], [0.045, 0.2], [0.05, 0.27], [0.02, 0.36], [0.018, 0.46], [0.05, 0.5], [0.055, 0.52], [0, 0.52]], 0, 0, 0, BRASS)] + [prism([[s_ * a, c] for a, c in ((0, 0.08), (0.07, 0.14), (0.13, 0.13), (0.09, 0.05), (0.05, -0.02), (0, 0))], 0.01, 0, 0.2, 0.05, BRASS) for s_ in (-1, 1)]


def window_seat():
    w = 2.7
    parts = [s(w, 0.36, 0.5, 0, 0, 0, WOOD), b(w + 0.04, 0.03, 0.54, 0, 0.36, 0, WOOD, r=0.008)]
    parts += [b(0.76, 0.24, 0.02, x, 0.07, -0.25, WOOD, r=0.008) for x in (-0.87, 0, 0.87)]
    parts += [b(0.88, 0.1, 0.48, x, 0.385, 0, PLUM, r=0.04) for x in (-0.89, 0, 0.89)]
    parts += [b(0.36, 0.32, 0.13, s_ * 1.13, 0.47, 0.1, "haunted_velvet_green", r=0.055, turn=[-16, s_ * -18, s_ * 6]) for s_ in (-1, 1)]
    return prop(parts, merge=True, seats=[{"at": [x, 0.49, 0], "yaw": 0, "size": [0.85, 0.9, 0.5]} for x in (-0.85, 0, 0.85)])


def vase():
    """Tall dried stems in a floor vase."""
    parts = [lathe([[0, 0], [0.09, 0], [0.13, 0.12], [0.15, 0.3], [0.1, 0.5], [0.06, 0.62], [0.09, 0.7], [0.08, 0.7], [0.05, 0.62], [0, 0.6]], 0, 0, 0, "#1c2a30 r0.2", solid=True)]
    for k in range(9):
        a, lean, h = k * 2.4, 0.1 + 0.05 * (k % 3), 0.62 + 0.09 * (k % 4)
        c, d = math.cos(a), math.sin(a)
        parts.append(tube([[c * 0.02, 0.6, d * 0.02], [c * lean * 0.8, 0.6 + h * 0.6, d * lean * 0.8], [c * lean * 1.9, 0.6 + h, d * lean * 1.9]], 0.004, "#5a4c30 r1", sides=4))
        for j in range(5):
            t = j * 1.257 + k
            parts.append(sph(0.024, 0.085, 0.012, c * lean * 1.9 + math.cos(t) * 0.028, 0.58 + h, d * lean * 1.9 + math.sin(t) * 0.028, "#a08c60 r1", sides=6))
    return parts


def cane_stand():
    parts = [lathe([[0, 0], [0.12, 0], [0.125, 0.03], [0.11, 0.05], [0, 0.05]], 0, 0, 0, IRON), hit(0.24, 0.6, 0.24, 0, 0, 0)]
    for y, r in ((0.3, 0.105), (0.58, 0.12)):
        parts.append(tube([[math.cos(k * math.pi / 10) * r, y, math.sin(k * math.pi / 10) * r] for k in range(21)], 0.007, BRASS, sides=6))
    parts += [tube([[math.cos(k * math.pi / 3) * 0.11, 0.03, math.sin(k * math.pi / 3) * 0.11], [math.cos(k * math.pi / 3) * 0.1, 0.3, math.sin(k * math.pi / 3) * 0.1], [math.cos(k * math.pi / 3) * 0.12, 0.58, math.sin(k * math.pi / 3) * 0.12]], 0.006, IRON, sides=5) for k in range(6)]
    return parts


def cobweb(w, h, seed=0):
    """A web across a corner, in the x y plane from the corner at the origin toward +x and -y."""
    grey = "#b8b4a8 r1 a0.3"
    parts, spokes = [], 6
    ends = [[w * math.sin(k * math.pi / 2 / (spokes - 1)) * (1 - 0.08 * ((k + seed) % 2)), -h * math.cos(k * math.pi / 2 / (spokes - 1))] for k in range(spokes)]
    for x, y in ends:
        parts.append(tube([[0, 0, 0], [x * 0.5, y * 0.5, 0.01], [x, y, 0]], 0.0012, grey, sides=3))
    for ring in range(1, 6):
        t = ring / 6
        path = []
        for k in range(spokes):
            path.append([ends[k][0] * t, ends[k][1] * t, 0.01 * math.sin(t * 3)])
            if k < spokes - 1:
                path.append([(ends[k][0] + ends[k + 1][0]) / 2 * t * 0.93, (ends[k][1] + ends[k + 1][1]) / 2 * t * 0.93, 0.01])
        parts.append(tube(path, 0.001, grey, sides=3))
    return parts


PROPS = {
    "haunted_front_hall_candelabrum": prop(candelabrum(), merge=True, script=F + "front_candelabrum"),
    "haunted_front_hall_book": prop(lectern(), merge=True, script=F + "front_book"),
    "haunted_front_hall_service": prop(easel(), merge=True, script=F + "front_service"),
    "haunted_front_hall_settle": settle(),
    "haunted_front_hall_coats": prop(coat_stand(), merge=True),
    "haunted_front_hall_weeds": prop([], script=F + "front_weeds"),
    "haunted_front_hall_hat": prop([], script="hotel/ball_hat"),
    "haunted_front_hall_console": prop(console(), merge=True),
    "haunted_front_hall_tray": prop(tray(), merge=True),
    "haunted_front_hall_pedestal": prop(pedestal(0.98), merge=True),
    "haunted_front_hall_raven": prop(raven(), merge=True, script=F + "front_raven"),
    "haunted_front_hall_words": prop([], script=F + "front_words"),
    "haunted_front_hall_sideboard": prop(sideboard(), merge=True),
    "haunted_front_hall_urns": prop([], script=F + "front_urns"),
    "haunted_front_hall_spandrel": prop(spandrel(), merge=True),
    "haunted_front_hall_cupboard": prop(cupboard_wall(), merge=True),
    "haunted_front_hall_newel": prop(newel_lamp(), merge=True, script=F + "front_lamp"),
    "haunted_front_hall_window_seat": window_seat(),
    "haunted_front_hall_vase": prop(vase(), merge=True),
    "haunted_front_hall_canes": prop(cane_stand(), merge=True, script=F + "front_canes"),
    "haunted_front_hall_clock": prop([hit(0.6, 2.1, 0.4, 0, 0, 0.02)], [model("vintage_grandfather_clock_01")], script=F + "front_clock"),
    "haunted_front_hall_chair": prop([hit(0.44, 0.46, 0.44, 0, 0, 0)], [model("dining_chair_02")], seats=[{"at": [0, 0.47, 0.02], "size": [0.5, 1.0, 0.5]}]),
    "haunted_front_hall_mirror": prop([], script=F + "front_mirror"),
    "haunted_front_hall_spring_bell": prop([], script=F + "front_spring_bell"),
    "haunted_front_hall_sash": prop([], script=F + "front_bell_pull"),
    "haunted_front_hall_portrait": prop([], script=F + "front_portrait"),
    "haunted_front_hall_drapes": prop([], script=F + "front_drapes"),
    "haunted_front_hall_rug": prop([], script=F + "front_rug"),
    "haunted_front_hall_chandelier": prop([], script=F + "front_chandelier"),
    "haunted_front_hall_web": prop(cobweb(0.6, 0.5), merge=True),
}

H = "haunted_front_hall_"
PLACED = on(1,
    P("front_hall_rug", H + "rug", 0, 9.55, 180), P("front_hall_book", H + "book", -1.55, 10.35, 172), P("front_hall_service", H + "service", 1.45, 10.45, 190),
    P("front_hall_candelabrum", H + "candelabrum", 0, 12.35, 180), P("front_hall_chandelier", H + "chandelier", 0, 11.0),
    P("front_hall_mirror", H + "mirror", -1.2, 7.6, y=1.72), P("front_hall_canes", H + "canes", -1.72, 7.82),
    P("front_hall_chair", H + "chair", -2.75, 7.95, 8),
    P("front_hall_pedestal", H + "pedestal", 1.2, 7.86), P("front_hall_raven", H + "raven", 1.2, 7.86, 0, y=0.98),
    P("front_hall_raven_words", H + "words", 1.2, 8.006, 0, y=1.016, lines=["RAVEN, STUFFED 1888"], heights=[0.014], color="17100a"),
    P("front_hall_spring_bell", H + "spring_bell", 1.1, 7.6, y=2.45),
    P("front_hall_console", H + "console", 2.45, 7.84), P("front_hall_tray", H + "tray", 2.3, 7.86, y=0.82), P("front_hall_cards", "document", 2.3, 7.86, 12, y=0.895, text="haunted_front/cards"),
    P("front_hall_candle", "haunted_house_candle", 2.86, 7.82, y=0.82), 
    P("front_hall_drapes_west", H + "drapes", -2.4, 7.575, y=3.2, width=1.4, height=3.05), P("front_hall_drapes_east", H + "drapes", 2.4, 7.575, y=3.2, width=1.4, height=3.05),
    P("front_hall_clock", H + "clock", -3.68, 9.62, 90), P("front_hall_settle", H + "settle", -3.6, 10.95, 90), P("front_hall_coats", H + "coats", -3.45, 12.45),
    P("front_hall_weeds", H + "weeds", -3.235, 12.57, y=1.72), P("front_hall_hat_top", H + "hat", -3.57, 12.63, y=1.72, sort="top"),
    P("front_hall_sash", H + "sash", 3.91, 9.42, -90, y=1.75, cloth=True, **{"from": "hall"}),
    P("front_hall_spandrel", H + "spandrel", 2.08, 9.95, -90), P("front_hall_cupboard", H + "cupboard", 2.95, 12.93),
    P("front_hall_newel", H + "newel", 2.1, 9.93, 180, y=1.12, flame_at=[0, 0.56, 0], reach_at=[0, 0.4, 0], lit=True, energy=0.9, reach=6.0, globe=0.085),
    P("front_hall_sideboard", H + "sideboard", 0, 14.62, 180), P("front_hall_urns", H + "urns", 0, 14.6, 180, y=0.92),
    P("front_hall_urn_candle_1", "haunted_house_candle", -1.12, 14.58, y=0.92, shines=True), P("front_hall_urn_candle_2", "haunted_house_candle", 1.12, 14.58, y=0.92, height=0.07),
    P("front_hall_bracket_1", "haunted_house_bracket", -3.92, 12.0, 90, y=1.75), P("front_hall_bracket_2", "haunted_house_bracket", 3.92, 7.95, -90, y=1.95),
    P("front_hall_josiah", H + "portrait", -3.915, 10.95, 90, y=2.05, who="josiah", tall=0.92), P("front_hall_client", H + "portrait", -3.915, 13.9, 90, y=1.42, who="client", aloof=True, tall=0.5, dark=True),
    P("front_hall_pip", H + "portrait", 3.915, 10.6, -90, y=2.2, who="pip", tall=0.7, tilt=3.0), P("front_hall_hester", H + "portrait", 3.915, 11.75, -90, y=2.85, who="hester", tall=0.72),
    P("front_hall_window_seat", H + "window_seat", 0, 14.5, y=2.0), P("front_hall_vase_1", H + "vase", -2.3, 14.45, y=2.0), P("front_hall_vase_2", H + "vase", 3.3, 14.4, 60, y=2.0),
    P("front_hall_web_1", H + "web", -3.9, 7.62, y=3.4), P("front_hall_web_2", H + "web", 3.9, 7.6, 180, y=3.4),
    P("front_hall_veil_wall", H + "words", -3.9, 13.35, 90, y=1.98 - 0.2, lines=["T. Burke, plasterer", "June 1871"], heights=[0.11], font="hand", veiled=True),
    P("front_hall_veil_riser", H + "words", 0, 12.86, 180, y=1.72, lines=["the wake is held here", "when all are at rest"], heights=[0.13], font="hand", veiled=True),
)
LIGHTS = on(1,
    Lt("front_hall_door_glow", 0, 8.6, 2.7, e=0.35, r=5.5, c="#ffb469", panel=False),
    Lt("front_hall_newel_glow", 1.8, 9.8, 1.9, e=0.45, r=5.0, c="#ffb469", panel=False),
    Lt("front_hall_west_glow", -3.4, 11.9, 1.9, e=0.4, r=4.5, c="#ffb469", panel=False),
    Lt("front_hall_urn_glow", -0.9, 14.2, 1.35, e=0.35, r=4.0, c="#ffb469", panel=False),
    Lt("front_hall_window_glow", 0, 14.2, 3.4, e=0.3, r=5.5, c="#7f98c8", panel=False),
)
VIEWS = [
    {"name": "haunted_front_hall", "level": 66, "at": [0, 1.67, 7.9], "yaw": 180, "pitch": 4, "fov": 85},
    {"name": "haunted_front_hall_back", "level": 66, "at": [1.2, 3.67, 13.6], "yaw": 20, "pitch": -12, "fov": 85},
]
