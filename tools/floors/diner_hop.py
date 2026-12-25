#!/usr/bin/env python3
"""The carhop's work at the Comet Diner: the forecourt with its canopy, skates, order posts
and trays, and the snack bar in the block at the back of the lot. Run through diner.py.

Scripts are in game/props/diner/hop_*.gd. Who orders what is in data/diner/hop_orders.json.
Anything here for other areas: `diner_hop_stand` and `diner_hop_spot`, places for a tray.
See game/props/diner/hop_stand.gd.
"""
from diner_kit import *

SCRIPT = "diner/hop_"
CHROME, DARK, LEAF = "chrome", "#23262b r0.7", "#3f7348 r0.6"
FOLDS, HALF, RISE = 8, 2.55, 0.34 # The canopy's zigzag
LOW, DEEP = 2.95, 7.0
MIDDLE = (0.3, 10.9) # Of the canopy
FEET = (8.4, 11.0, 13.6) # z of its posts
WALL_X = 4.88 # The front of the diner
kinds = {}


def add(kind, boxes, script=None, **more):
    # Merging loses a turned or cut-out shape that comes before a box of the same material.
    boxes = sorted(boxes, key=lambda q: q.get("shape", "box") not in ("box", "cylinder"))
    kinds["diner_hop_" + kind] = prop(boxes, script=SCRIPT + script if script else None, **more)


def zigzag(thick, low=0.0):
    x = [-HALF + 2 * HALF * i / FOLDS for i in range(FOLDS + 1)]
    y = [RISE * (i % 2) for i in range(FOLDS + 1)]
    return [[a, c + low] for a, c in zip(x, y)] + [[a, c + low + thick] for a, c in reversed(list(zip(x, y)))]


def canopy():
    q = [prism(zigzag(0.05), DEEP, 0, LOW, 0, CREAM), prism(zigzag(0.045), DEEP + 0.02, 0, LOW + 0.05, 0, TURQUOISE)]
    edge = [[-HALF + 2 * HALF * i / FOLDS, RISE * (i % 2) + 0.02, 0] for i in range(FOLDS + 1)]
    for s_ in (-1, 1):
        q.append(prism(zigzag(0.17), 0.05, 0, LOW - 0.035, s_ * (DEEP / 2 + 0.03), WHITE))
        q.append(tube(edge, 0.016, NEON_PINK if s_ < 0 else NEON_BLUE, 0, LOW + 0.025, s_ * (DEEP / 2 + 0.072), sides=6))
        q.append(b(0.06, 0.13, DEEP + 0.1, s_ * HALF, LOW - 0.03, 0, WHITE))
    for z in FEET:
        z -= MIDDLE[1]
        for s_ in (-1, 1): # A blade that leans out and widens, with holes that grow
            foot, top, high = 1.75, 2.2, LOW + 0.16
            shape = [[s_ * (foot - .07), 0], [s_ * (foot + .07), 0], [s_ * (top + .17), high], [s_ * (top - .17), high]]
            q.append(prism(shape, 0.09, 0, 0, z, CHERRY))
            for i in range(5):
                a = 0.3 + 0.145 * i
                q.append(cyl(0.07 + 0.032 * i, 0.094, s_ * (foot + (top - foot) * a), high * a - 0.047, z, CREAM, turn=[90, 0, 0]))
            q += [b(0.3, 0.03, 0.24, s_ * foot, 0, z, STEEL, r=0.01), hit(0.2, 1.4, 0.12, s_ * (foot + .07), 0, z), hit(0.24, 1.6, 0.12, s_ * (foot + .3), 1.35, z)]
    for z in (-2.5, 0, 2.5): # Saucer lamps
        q += [cyl(0.012, 0.22, 0, LOW - 0.2, z, STEEL), lathe([[0, 0], [.16, .015], [.2, .035], [0, .05]], 0, LOW - 0.27, z, "#ffe6b4 r0.4 g1.8", sides=28),
              lathe([[.205, 0], [.27, .03], [.2, .055], [.03, .085], [0, .085]], 0, LOW - 0.24, z, TURQUOISE, sides=28)]
    return q


def post():
    q = [s(0.42, 0.05, 0.3, 0, 0, 0, DARK, r=0.015), s(0.09, 0.9, 0.09, 0, 0.05, 0, CHROME, r=0.03), s(0.68, 0.98, 0.13, 0, 0.94, 0, TURQUOISE, r=0.05),
         b(0.7, 0.2, 0.15, 0, 1.79, 0, CHERRY, r=0.06), b(0.62, 0.5, 0.012, 0, 1.265, 0.072, "#fff2d2 r0.6 g0.55", r=0.004), b(0.64, 0.52, 0.01, 0, 1.255, 0.066, CHROME, r=0.004),
         b(0.6, 0.24, 0.012, 0, 0.965, 0.066, CREAM, r=0.005), b(0.25, 0.085, 0.012, -0.09, 1.035, 0.074, "#1a1210 r0.3", r=0.004)]
    q += [b(0.2, 0.008, 0.01, 0.17, 0.99 + 0.022 * i, 0.076, CHROME) for i in range(3)]
    q += [cyl(0.05, 0.02, 0.17, 1.075, 0.076, CHROME, turn=[90, 0, 0]), cyl(0.038, 0.026, 0.17, 1.072, 0.08, CHERRY, turn=[90, 0, 0])]
    q += [cyl(0.03, 0.1, 0, 1.97, 0, CHROME)] + [b(0.006, 0.24, 0.006, 0, 1.955, 0, CHROME, turn=[0, 0, a]) for a in (30, 60, 90, 120, 150)]
    # Its back, toward the lot
    q += [b(0.5, 0.6, 0.01, 0, 1.12, -0.067, CREAM, r=0.004), *[b(0.4 - 0.08 * i, 0.03, 0.012, 0.04 * i, 1.33 + 0.07 * i, -0.074, CHERRY, r=0.004) for i in range(3)]]
    return q


def skates():
    q = [s(2.1, 0.035, 0.36, 0, 0.5, -0.19, "wood", r=0.01), s(2.1, 0.5, 0.03, 0, 0.02, -0.03, TURQUOISE), s(2.1, 0.42, 0.02, 0, 0.5, -0.36, TURQUOISE, r=0.008), b(2.12, 0.02, 0.05, 0, 0.91, -0.355, CHROME, r=0.008),
         b(2.1, 0.035, 0.012, 0, 0.482, -0.008, CHERRY, r=0.004), s(2.0, 0.07, 0.36, 0, 0.38, 0.23, VINYL, r=0.028), b(2.02, 0.025, 0.37, 0, 0.36, 0.23, CHROME, r=0.01)]
    q += [s(0.03, 0.89, 0.36, x, 0.02, -0.19, TURQUOISE, r=0.008) for x in (-1.05, 1.05)]
    q += [b(0.012, 0.26, 0.3, 0.34 * i, 0.535, -0.2, "#349a92 r0.45") for i in range(-2, 3)]
    for x in (-0.85, 0, 0.85):
        q += [tube([[0, 0, 0.13], [0, 0.17, 0.02], [0, 0.35, 0.13]], 0.014, CHROME, x, 0.012, 0.16), b(0.06, 0.012, 0.2, x, 0, 0.26, CHROME, r=0.005)]
    return q


add("canopy", canopy(), lods=True)
add("post", post(), "post")
add("skates", skates(), "skates", seats=[{"at": [x, 0.45, 0.24], "size": [0.6, 0.9, 0.5]} for x in (-0.62, 0.0, 0.62)])
add("stand", [q for x in (-0.24, 0.24) for q in (tube([[0, 0, -0.2], [0, 0.84, 0.17]], 0.011, CHROME, x, 0.01, 0), tube([[0, 0, 0.2], [0, 0.84, -0.17]], 0.011, CHROME, x * 0.9, 0.01, 0))]
    + [b(0.5, 0.022, 0.022, 0, 0.835, z, CHROME, r=0.008) for z in (-0.17, 0.17)] + [b(0.46, 0.014, 0.014, 0, 0.2, z, CHROME, r=0.005) for z in (-0.115, 0.115)]
    + [b(0.03, 0.005, 0.34, x, 0.84, 0, CHERRY) for x in (-0.13, 0.13)] + [hit(0.5, 0.85, 0.36, 0, 0, 0)], "stand")
add("spot", [], "stand")
add("lot", [], "lot")
add("rack", [s(0.62, 0.03, 0.5, 0, 0.38, 0, CHROME, r=0.01), s(0.6, 0.02, 0.48, 0, 0.12, 0, CHROME, r=0.008), hit(0.6, 0.86, 0.48, 0, 0, 0)]
    + [q for x in (-0.3, 0.3) for z in (-0.23, 0.23) for q in (b(0.022, 0.88, 0.022, x, 0.02, z, CHROME, r=0.008), sph(0.04, 0.04, 0.04, x, 0, z, DARK, sides=10))]
    + [b(0.62, 0.014, 0.014, 0, 0.88, z, CHROME, r=0.005) for z in (-0.23, 0.23)] + [b(0.006, 0.22, 0.006, x, 0.41, 0.052 * (i - 4) + 0.035, CHROME) for i in range(9) for x in (-0.16, 0.16)]
    + [b(0.5, 0.1, 0.4, 0, 0.14, 0, "#efe9da r0.95", r=0.03)], "rack")
add("tub", [s(0.6, 0.03, 0.46, 0, 0.62, 0, CHROME, r=0.01), b(0.58, 0.02, 0.44, 0, 0.2, 0, CHROME, r=0.008), hit(0.6, 0.8, 0.46, 0, 0, 0)]
    + [b(0.022, 0.6, 0.022, x, 0.03, z, CHROME, r=0.008) for x in (-0.28, 0.28) for z in (-0.21, 0.21)] + [sph(0.05, 0.05, 0.05, x, 0, z, DARK, sides=10) for x in (-0.28, 0.28) for z in (-0.21, 0.21)]
    + [b(0.54, 0.17, 0.02, 0, 0.65, z, "#6f8f98 r0.6", r=0.006) for z in (-0.19, 0.19)] + [b(0.02, 0.17, 0.4, x, 0.65, 0, "#6f8f98 r0.6", r=0.006) for x in (-0.26, 0.26)]
    + [b(0.52, 0.012, 0.38, 0, 0.65, 0, "#5f7f88 r0.6"), b(0.5, 0.004, 0.36, 0, 0.70, 0, "#d8e8ea r0.12 a0.7")]
    + [b(0.2, 0.03, 0.12, 0, 0.23, 0.05, "#f1e7d0 r0.95", r=0.012), b(0.18, 0.03, 0.12, 0.01, 0.26, 0.05, "#c9564f r0.95", r=0.012)], "tub")
add("station", [s(0.62, 0.78, 0.36, 0, 0.1, 0, TURQUOISE, r=0.03), s(0.56, 0.1, 0.3, 0, 0, 0, DARK), s(0.68, 0.035, 0.42, 0, 0.88, 0, FORMICA, r=0.012), b(0.69, 0.022, 0.43, 0, 0.886, 0, CHROME, r=0.008),
                *[b(0.5, 0.012, 0.01, 0, 0.3 + 0.05 * i, 0.181, CHROME) for i in range(3)], b(0.3, 0.02, 0.05, 0.12, 0.915, 0.02, CHROME, r=0.006),
                b(0.1, 0.012, 0.14, -0.02, 0.915, 0.09, "#f4f1e8 r0.9", turn=[0, 14, 0]), b(0.007, 0.007, 0.13, -0.01, 0.928, 0.09, CHERRY, turn=[0, 40, 0])], "station")
add("bell", [b(0.44, 0.22, 0.03, 0, -0.11, 0.01, CHROME, r=0.012), b(0.4, 0.18, 0.02, 0, -0.09, 0.024, "#4a3420 r0.35", r=0.01), b(0.05, 0.12, 0.04, 0, -0.25, 0.01, CHROME, r=0.012)], "bell")
add("locker", [s(0.46, 1.66, 0.02, 0, 0.02, -0.2, "#349a92 r0.45"), s(0.02, 1.66, 0.42, -0.22, 0.02, 0, TURQUOISE), s(0.02, 1.66, 0.42, 0.22, 0.02, 0, TURQUOISE), s(0.46, 0.03, 0.42, 0, 1.67, 0, TURQUOISE, r=0.01), s(0.46, 0.03, 0.42, 0, 0, 0, DARK),
               b(0.42, 0.015, 0.36, 0, 1.5, -0.01, "#349a92 r0.45"), b(0.02, 0.02, 0.09, 0, 1.4, -0.14, CHROME, r=0.007),
               # Her cardigan on the hook below, saddle shoes, and a book about the stars
               b(0.3, 0.55, 0.09, 0, 0.62, -0.12, "#e8a8b0 r0.95", r=0.04), b(0.08, 0.5, 0.07, -0.16, 0.64, -0.1, "#e8a8b0 r0.95", r=0.03, turn=[0, 0, -5]), b(0.08, 0.5, 0.07, 0.16, 0.64, -0.1, "#e8a8b0 r0.95", r=0.03, turn=[0, 0, 5]),
               *[sph(0.014, 0.014, 0.008, 0, 0.7 + 0.09 * i, -0.073, "#f4f1e8 r0.3", sides=8) for i in range(5)],
               *[q for x in (-0.06, 0.06) for q in (b(0.08, 0.05, 0.22, x, 0.035, 0.0, "#f4f1e8 r0.5", r=0.022), b(0.084, 0.052, 0.07, x, 0.037, -0.01, "#4a2a1c r0.5", r=0.02))],
               b(0.13, 0.03, 0.18, 0.07, 1.515, 0.0, "#1c2f5a r0.7", r=0.004, turn=[0, 12, 0])], "locker")
add("month", [b(0.52, 0.66, 0.02, 0, -0.33, 0, "wood", r=0.006), b(0.47, 0.61, 0.012, 0, -0.305, 0.008, "#22302c r0.95"), b(0.4, 0.015, 0.05, 0, -0.345, 0.03, "wood", r=0.004), b(0.05, 0.01, 0.01, 0.06, -0.33, 0.035, "#f4f1e8 r0.95"), b(0.05, 0.01, 0.01, -0.02, -0.33, 0.04, "#8fe0d8 r0.95", turn=[0, 20, 0])], "month")
add("scale", [s(0.4, 0.09, 0.56, 0, 0, 0.1, CHERRY, r=0.03), b(0.3, 0.012, 0.26, 0, 0.09, 0.22, "gym_rubber"), s(0.24, 0.95, 0.16, 0, 0.09, -0.06, CREAM, r=0.05), s(0.34, 0.24, 0.18, 0, 0.93, 0.005, CHERRY, r=0.05),
              *[b(0.012, 0.76, 0.01, x, 0.14, 0.021, CHROME) for x in (-0.05, 0, 0.05)],
              cyl(0.4, 0.15, 0, 1.345, 0.035, CREAM, solid=True, turn=[90, 0, 0]), cyl(0.38, 0.012, 0, 1.414, 0.114, CHROME, turn=[90, 0, 0]), cyl(0.335, 0.014, 0, 1.413, 0.116, "#fff2d2 r0.5 g0.4", turn=[90, 0, 0]),
              b(0.05, 0.03, 0.03, 0.12, 0.96, 0.095, CHROME, r=0.008), b(0.09, 0.02, 0.05, -0.1, 0.945, 0.1, CHROME, r=0.006),
              *[b(0.01, 0.13, 0.01, 0, 1.605, 0.03, CHROME, turn=[0, 0, a]) for a in (-50, -25, 0, 25, 50)]], "scale")
add("horse", [s(0.6, 0.3, 0.94, 0, 0, 0, TURQUOISE, r=0.05), b(0.62, 0.03, 0.96, 0, 0.3, 0, CHROME, r=0.012), b(0.56, 0.02, 0.9, 0, 0.32, 0, "gym_rubber"), b(0.62, 0.04, 0.96, 0, 0.02, 0, CHERRY, r=0.012), cyl(0.12, 0.09, 0, 0.33, 0, CHROME),
              s(0.03, 0.03, 0.03, 0.28, 0.33, 0.33, CHROME), b(0.05, 0.5, 0.05, 0.28, 0.3, 0.33, CHROME, r=0.015), s(0.16, 0.22, 0.12, 0.28, 0.55, 0.33, CHERRY, r=0.025), b(0.004, 0.05, 0.02, 0.362, 0.6, 0.33, DARK), hit(0.34, 0.75, 0.9, 0, 0.35, 0)], "horse")
add("newsbox", [s(0.42, 0.5, 0.36, 0, 0.36, 0, CHERRY, r=0.02), s(0.42, 0.46, 0.3, 0, 0.84, -0.03, CHERRY, r=0.02), b(0.3, 0.05, 0.012, 0, 0.7, 0.18, CREAM, r=0.004), b(0.34, 0.4, 0.008, 0, 0.87, 0.121, DARK), *[b(0.36, 0.014, 0.012, 0, y, 0.124, CHROME, r=0.004) for y in (0.862, 1.264)], b(0.12, 0.018, 0.03, 0, 0.836, 0.135, CHROME, r=0.006),
                *[b(0.014, 0.41, 0.012, x, 0.864, 0.124, CHROME, r=0.004) for x in (-0.176, 0.176)], b(0.08, 0.1, 0.05, 0.12, 1.29, -0.02, CHROME, r=0.012),
                *[b(0.03, 0.36, 0.03, x, 0, z, DARK, r=0.008) for x in (-0.17, 0.17) for z in (-0.14, 0.14)], *[b(0.32, 0.006, 0.003, 0, 0.42 + 0.02 * i, 0.181, CREAM) for i in range(5)]])
add("bicycle", [], "bicycle")


def planter(seed):
    q = [s(0.62, 0.36, 0.46, 0, 0.03, -0.34, CREAM, r=0.08), s(0.62, 0.36, 0.46, 0, 0.03, 0.34, CREAM, r=0.08), b(0.64, 0.05, 1.18, 0, 0.35, 0, STEEL, r=0.02), b(0.56, 0.012, 1.08, 0, 0.395, 0, "#33261c r0.98"), b(0.56, 0.34, 0.5, 0, 0.03, 0, TURQUOISE)]
    for i in range(26):
        z, x = (-0.42 if i % 2 else 0.42) + 0.07 * math.sin(i * 2.6 + seed), 0.13 * math.sin(i * 1.9 + seed)
        h = 0.34 + 0.3 * abs(math.sin(i * 3.1 + seed))
        q.append(prism([[-0.012, 0], [0.012, 0], [0.026, h * 0.45], [0, h], [-0.026, h * 0.45]], 0.006, x, 0.38, z, LEAF if i % 3 else "#6d9a4e r0.6", turn=[24 * math.sin(i * 1.3), i * 47 % 360, 24 * math.cos(i * 2.1)]))
    return q


add("planter", planter(1), lods=True)

# The snack bar
add("counter", [s(2.7, 0.94, 0.42, 0, 0.06, -0.02, TURQUOISE, r=0.02), s(2.6, 0.06, 0.36, 0, 0, -0.02, DARK), s(2.76, 0.045, 0.54, 0, 1.0, 0, FORMICA, r=0.014), b(2.77, 0.024, 0.55, 0, 1.01, 0, CHROME, r=0.01),
                *[b(2.66, 0.014, 0.01, 0, 0.2 + 0.06 * i, 0.193, CHROME) for i in range(3)], *[b(0.008, 0.6, 0.006, -0.9 + 0.6 * i, 0.38, 0.192, DARK) for i in range(4)], *[b(0.12, 0.018, 0.02, -1.1 + 0.55 * i, 0.86, 0.196, CHROME, r=0.006) for i in range(5)],
                # Napkins, straws and mustard at the end
                b(0.14, 0.11, 0.1, 1.2, 1.045, -0.12, CHROME, r=0.015), b(0.1, 0.04, 0.09, 1.2, 1.13, -0.12, "#f4f1e8 r0.95"),
                *[lathe([[.022, 0], [.026, .01], [.025, .1], [.01, .115], [.004, .15], [0, .15]], 1.2 - 0.07 * i, 1.045, 0.08, c, sides=14) for i, c in enumerate(("#d9a520 r0.4", "#a8241a r0.4"))]])
add("awning", [prism([[-1.4 + 0.28 * i, 0], [-1.4 + 0.28 * (i + 1), 0], [-1.4 + 0.28 * (i + 1), 0.62], [-1.4 + 0.28 * i, 0.62]], 0.02, 0, 0, 0, CHERRY if i % 2 else CREAM, turn=[52, 0, 0]) for i in range(10)]
    + [prism([[0.14 * math.cos(math.pi * j / 10), 0.12 - 0.12 * math.sin(math.pi * j / 10)] for j in range(11)], 0.014, -1.26 + 0.28 * i, 0.0, -0.243, CHERRY if i % 2 else CREAM) for i in range(10)]
    + [s(2.7, 0.04, 0.3, 0, -1.2, 0.09, FORMICA, r=0.014), b(2.72, 0.022, 0.31, 0, -1.19, 0.09, CHROME, r=0.008)] + [tube([[0, 0, 0.22], [0, 0.16, 0.2]], 0.01, CHROME, x, -1.36, 0) for x in (-1.1, 0, 1.1)])
add("roller", [
    s(0.48, 0.085, 0.36, 0, 0.02, 0, STEEL, r=0.015), *[b(0.03, 0.022, 0.03, x, 0, z, DARK) for x in (-0.2, 0.2) for z in (-0.14, 0.14)], *[b(0.022, 0.11, 0.36, x, 0.08, 0, CHERRY, r=0.01) for x in (-0.23, 0.23)],
    b(0.46, 0.17, 0.008, 0, 0.19, -0.17, "#ffffff r0.05 a0.18"), b(0.48, 0.008, 0.26, 0, 0.36, -0.045, "#ffffff r0.05 a0.18"), b(0.02, 0.012, 0.006, -0.16, 0.06, 0.182, "#ff8a40 r0.4 g2"),
    s(0.2, 0.05, 0.3, 0.38, 0.0, 0, STEEL, r=0.01), *[b(0.16, 0.05, 0.06, 0.38, 0.045 + 0.04 * (i // 3), -0.09 + 0.085 * (i % 3), "#d39a52 r0.8", r=0.024) for i in range(6)],
    *[cyl(0.03, 0.42, 0, 0.125 - 0.21, 0.048 * (i - 3), "#d6dadc r0.2 m0.9", turn=[0, 0, 90]) for i in range(7)], cyl(0.03, 0.02, 0.16, 0.05, 0.185, DARK, turn=[90, 0, 0])], "roller")
add("candy", [s(1.2, 0.5, 0.46, 0, 0.08, 0, TURQUOISE, r=0.02), s(1.12, 0.08, 0.4, 0, 0, 0, DARK), b(1.22, 0.025, 0.48, 0, 0.58, 0, CHROME, r=0.01), b(1.16, 0.012, 0.42, 0, 0.605, 0, "#f4f1e8 r0.5"),
              *[s(0.025, 0.5, 0.46, x, 0.6, 0, CHROME, r=0.008) for x in (-0.59, 0.59)], s(1.2, 0.5, 0.02, 0, 0.6, -0.22, CREAM), s(1.16, 0.49, 0.008, 0, 0.605, 0.21, "glass"), b(1.16, 0.01, 0.3, 0, 0.873, -0.04, "glass"),
              b(1.14, 0.045, 0.3, 0, 0.615, -0.02, "#c4202b r0.8"), s(1.24, 0.035, 0.5, 0, 1.1, 0, FORMICA, r=0.012), b(1.25, 0.02, 0.51, 0, 1.107, 0, CHROME, r=0.008), b(1.1, 0.012, 0.03, 0, 1.085, 0.17, "#ffe9c0 r0.9 g1.4"),
              *[b(1.0 - 0.2 * i, 0.03, 0.008, -0.05 * i, 0.2 + 0.08 * i, 0.232, CHERRY, r=0.003) for i in range(3)]], "candy")
add("cooler", [s(1.0, 0.44, 0.6, 0, 0.06, 0, CHERRY, r=0.03), s(0.92, 0.06, 0.52, 0, 0, 0, DARK), s(1.0, 0.36, 0.04, 0, 0.5, -0.28, CHERRY, r=0.012), s(1.0, 0.36, 0.04, 0, 0.5, 0.28, CHERRY, r=0.012), s(0.04, 0.36, 0.52, -0.48, 0.5, 0, CHERRY, r=0.012), s(0.04, 0.36, 0.52, 0.48, 0.5, 0, CHERRY, r=0.012),
               *[b(0.93, 0.33, 0.006, 0, 0.52, z, STEEL) for z in (-0.257, 0.257)], *[b(0.006, 0.33, 0.51, x, 0.52, 0, STEEL) for x in (-0.457, 0.457)], b(0.92, 0.012, 0.52, 0, 0.5, 0, STEEL), b(0.915, 0.004, 0.515, 0, 0.655, 0, "#bfe3ea r0.05 a0.45"),
               b(1.01, 0.02, 0.61, 0, 0.35, 0, CHROME, r=0.008), b(1.01, 0.012, 0.61, 0, 0.31, 0, CHROME, r=0.005), b(0.07, 0.1, 0.02, 0.36, 0.61, 0.305, CHROME, r=0.008), b(0.045, 0.02, 0.03, 0.36, 0.675, 0.32, CHROME, r=0.006), b(0.14, 0.13, 0.07, 0.36, 0.44, 0.33, STEEL, r=0.01)], "cooler")
add("hatch", [], "hatch")
# The sky stands where the back wall is, so the room has a wall of its own in front.
add("back", [s(3.7, 3.08, 0.03, 0, 0, 0, CREAM), b(3.7, 0.95, 0.012, 0, 0, -0.02, TURQUOISE), b(3.7, 0.03, 0.02, 0, 0.95, -0.022, CHROME), b(3.7, 0.1, 0.02, 0, 0, -0.024, DARK)])
add("bin", [s(0.36, 0.92, 0.36, 0, 0.03, 0, TURQUOISE, r=0.05), b(0.38, 0.05, 0.38, 0, 0.93, 0, CHROME, r=0.02), b(0.34, 0.03, 0.34, 0, 0, 0, DARK), b(0.3, 0.2, 0.01, 0, 0.7, 0.178, DARK, r=0.004)])
kinds["diner_hop_bin"]["script"] = "res://game/props/waste_bin.gd"


def popcorn():
    """The theater's popcorn wagon in the diner's colors, for the same script."""
    data = json.loads((R / "data/props/theater_foyer.json").read_text())["props"]["popcorn_machine"]
    paint = {"#4a0c12 r0.35": CHERRY, "brass": CHROME, "#2a0609 r0.4": "#8a1620 r0.35", "walnut": DARK}
    return {**data, "boxes": [{**q, "material": paint.get(q["material"], q["material"])} for q in data["boxes"]]}


kinds["diner_hop_popcorn"] = popcorn()
wprops(apart=True, name="diner_hop", props=kinds)

H = lambda id, kind, x, z, yaw=0, y=None, **k: P("hop_" + id, "diner_hop_" + kind, x, z, yaw, y, **k)
PROPS = [
    H("lot", "lot", 0.3, 14.7),
    H("canopy", "canopy", *MIDDLE),
    H("post_a", "post", -1.55, 9.7, 90), H("post_b", "post", -1.55, 12.3, 90),
    H("planter_a", "planter", -1.5, 11.0), H("planter_b", "planter", 2.1, 11.0), H("planter_c", "planter", -1.5, 13.6), H("planter_d", "planter", 2.1, 13.6),
    H("horse", "horse", 2.05, 9.7, -90), H("scale", "scale", 2.15, 12.3, -90), H("newsbox", "newsbox", 2.1, 7.4, 180),
    paper("hop_front_page", 2.1, 7.4 - 0.128, 180, 1.07, "diner_hop/front_page", standing=True, scale=0.94),
    H("bicycle", "bicycle", 0.3, 14.25, 90),
    # Along the front of the diner, from the alley to the last window
    H("tub", "tub", WALL_X - 0.27, 1.45, -90), H("rack", "rack", WALL_X - 0.28, 2.15, -90),
    H("station", "station", WALL_X - 0.24, 4.2, -90), H("bell", "bell", WALL_X, 4.98, -90, 2.35), H("stand", "stand", WALL_X - 0.27, 4.98, -90),
    H("skates", "skates", WALL_X - 0.4, 6.65, -90), H("locker", "locker", WALL_X - 0.23, 8.25, -90), H("month", "month", WALL_X - 0.01, 11.55, -90, 1.62),
    paper("hop_june_note", WALL_X - 0.2, 4.4, -90, 0.93, "diner_hop/june"),
    # The snack bar
    H("counter", "counter", -9.3, 11.79), H("awning", "awning", -9.45, 11.27, 0, 2.24),
    H("roller", "roller", -8.55, 11.75, 0, 1.045), H("hatch", "hatch", -9.45, 11.72, 0, 1.046), H("snack_spot", "spot", -10.25, 11.78, 0, 1.046, height=0.0),
    H("candy", "candy", -11.05, 12.6, 90), H("back", "back", -9.45, 14.88), H("popcorn", "popcorn", -9.55, 14.5, 180), H("cooler", "cooler", -8.42, 14.52, 180), H("bin", "bin", -7.82, 12.5, -90),
    paper("hop_snack_sign", -7.605, 12.5, -90, 1.62, "diner_hop/snacks", standing=True, fixed=True),
]
LIGHTS = [
    glow("hop_canopy_a", 0.3, 8.6, 2.4, 1.7, 6.5, WARM), glow("hop_canopy_b", 0.3, 12.8, 2.4, 1.6, 6.5, WARM), glow("hop_street", 4.0, 5.0, 2.7, 1.3, 5.0, WARM),
    glow("hop_hatch", -9.45, 10.7, 2.4, 0.8, 4.5, WARM), glow("hop_neon", 0.3, 7.0, 3.0, 0.7, 5.0, PINK),
]
VIEWS = [
    view("hop_canopy", -0.6, 3.2, 178, -2), view("hop_wall", 1.6, 5.6, -82, -8), view("hop_under", 0.3, 7.7, 178, -6), view("hop_post", -0.6, 9.7, 90, -10), view("hop_horse", 0.4, 10.3, -110, -14),
    view("hop_skates", 3.0, 6.65, -90, -28), view("hop_station", 3.6, 4.5, -90, -18), view("hop_locker", 3.3, 8.6, -80, -8), view("hop_wash", 3.3, 2.0, -100, -22),
    view("hop_snack_in", -8.0, 13.9, 60, -12), view("hop_snack_south", -10.4, 12.7, 215, -14), view("hop_hatch", -9.3, 9.2, 180, -4), view("hop_bike", -0.6, 12.4, 205, -18), view("hop_scale", 0.7, 12.3, -90, -8),
    view("hop_window", -9.65, -2.2, -100, -35), view("hop_paper", 2.1, 6.6, 180, -28), view("hop_ride", 3.6, 11.5, 0, -32, y=1.73), view("hop_cycle", -0.4, 9.0, 0, -26, y=1.72), view("hop_case", -10.1, 12.6, 90, -28), view("hop_chest", -8.5, 13.85, 180, -40),
]
