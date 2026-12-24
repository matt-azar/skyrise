"""The bar: a curved zinc counter, the absinthe fountain, a machine that plays three violins,
and a game of dominoes against an empty chair.

Four walls are left free for posters about 1 to 1.3 m wide: west at z 10.25, south at x -16.25,
east at z 13.6 and north at x -12.8.
"""
import random

from kit import *
from shell import dado as shell_dado

MARBLE, CANE, BRASS = "#d8d3c6 r0.18", "#c8a566 r0.8", "#b8923f r0.26 m0.9"
DIM_MIRROR = "#aab3ae r0.06 m1"


def shift(parts, x=0, y=0, z=0):
    return [{**p, "at": [rn(p["at"][0] + x), rn(p["at"][1] + y), rn(p["at"][2] + z)]} for p in parts]


# --- The counter. Its middle line in the room, from the open end by the window to the wall.
ORIGIN = (-17, 7)
LINE = bend([-18.9, 7.32], [-18.0, 7.53], [-17.0, 7.6], [-16.1, 7.44], [-15.46, 6.95], [-15.22, 6.2], [-15.2, 5.63], steps=5)
LINE = [p for i, p in enumerate(LINE) if i == 0 or math.dist(p, LINE[i - 1]) > 0.01]


def beside(out, line=LINE):
    """The counter's line moved `out` toward the guests, counted from the counter's origin."""
    points = []
    for i, (x, z) in enumerate(line):
        a, c = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
        dx, dz = c[0] - a[0], c[1] - a[1]
        long = math.hypot(dx, dz)
        points.append([x - dz / long * out - ORIGIN[0], z + dx / long * out - ORIGIN[1]])
    return points


def slab(outer, inner, y, h, mat):
    """A flat piece that follows the counter, cut out in plan and laid down."""
    points = beside(outer) + beside(-inner)[::-1]
    low, high = min(p[1] for p in points), max(p[1] for p in points)
    deep = high - low
    return b(2 * max(abs(p[0]) for p in points), deep, h, 0, y + h / 2 - deep / 2, (low + high) / 2, mat, shape="prism", turn=[90, 0, 0], points=[[rn(p[0]), rn(p[1] - low)] for p in points])


def along(out, y):
    return [[x, y, z] for x, z in beside(out)]


def spot(part, out):
    """A place along the counter in the room, part 0 to 1, and the yaw that faces the guests."""
    lengths = [0]
    for p, q in zip(LINE, LINE[1:]):
        lengths.append(lengths[-1] + math.dist(p, q))
    want = part * lengths[-1]
    i = max(k for k in range(len(lengths) - 1) if lengths[k] <= want)
    t = (want - lengths[i]) / (lengths[i + 1] - lengths[i])
    (ax, az), (cx, cz) = LINE[i], LINE[i + 1]
    dx, dz = (cx - ax) / math.dist(LINE[i], LINE[i + 1]), (cz - az) / math.dist(LINE[i], LINE[i + 1])
    return ax + (cx - ax) * t - dz * out, az + (cz - az) * t + dx * out, round(math.degrees(math.atan2(-dz, dx)), 1)


def counter():
    parts = [slab(0.16, 0.2, 0, 0.12, WOOD), slab(0.2, 0.24, 0.12, 0.92, WOOD), slab(0.27, 0.27, 1.02, 0.035, WOOD), slab(0.32, 0.29, 1.055, 0.045, ZINC)]
    parts += [tube(along(0.325, 1.076), 0.026, ZINC, sides=8), tube(along(-0.295, 1.076), 0.024, ZINC, sides=6)]
    parts += [tube(along(0.36, 0.2), 0.02, BRASS, sides=8), tube(along(0.205, 0.16), 0.014, WOOD, sides=5), tube(along(0.215, 0.93), 0.012, GILT, sides=5)]
    count = 15
    for i in range(count): # Stems climb the front and open under the top.
        p = (i + 0.35) / count
        way = 1 if i % 2 else -1
        points = []
        for out, y, side in ((0.21, 0.14, 0.0), (0.215, 0.36, 0.05), (0.22, 0.62, 0.02), (0.235, 0.84, -0.045), (0.29, 1.0, -0.03)):
            x, z, yaw = spot(min(p + way * side / 4.9, 0.995), out)
            points.append([x - ORIGIN[0], y, z - ORIGIN[1]])
        parts.append(tube(bend(*points, steps=4), 0.017, WOOD, sides=6))
        x, z, yaw = spot(p, 0.225)
        parts.append(sph(0.05, 0.14, 0.03, x - ORIGIN[0], 0.55, z - ORIGIN[1], GILT if i % 3 == 0 else WOOD, sides=8))
        if i % 2 == 0:
            a, c, q = spot(p, 0.19), spot(p, 0.36), ORIGIN
            parts.append(tube([[a[0] - q[0], 0.2, a[1] - q[1]], [c[0] - q[0], 0.2, c[1] - q[1]]], 0.012, BRASS, sides=6))
    coarse = LINE[::4] + [LINE[-1]]
    for p, q in zip(coarse, coarse[1:]):
        d = math.dist(p, q)
        if d > 0.02:
            yaw = math.degrees(math.atan2(-(q[1] - p[1]), q[0] - p[0]))
            parts.append(b(d + 0.12, 1.1, 0.6, (p[0] + q[0]) / 2 - ORIGIN[0], 0, (p[1] + q[1]) / 2 - ORIGIN[1], "none", solid=True, turn=[0, yaw, 0]))
    return prop(parts, merge=True)


# --- The back bar. It stands on the north wall, 3.5 m wide.
GLASSES = ["#1f5a33 r0.08 g0.05", "#6d3a10 r0.08 g0.06", "#1c4c66 r0.08 g0.06", "#7b1620 r0.08 g0.05", "#c9b56a r0.08 g0.05", "#3b2358 r0.08 g0.05", "#8fb7a4 r0.08 g0.05", "#241810 r0.1"]
SHAPES = [
    [[0, 0], [0.036, 0], [0.038, 0.01], [0.038, 0.17], [0.014, 0.225], [0.013, 0.29], [0, 0.292]],
    [[0, 0], [0.044, 0], [0.047, 0.02], [0.05, 0.12], [0.03, 0.165], [0.013, 0.185], [0.013, 0.24], [0, 0.242]],
    [[0, 0], [0.03, 0], [0.032, 0.01], [0.03, 0.22], [0.012, 0.25], [0.012, 0.31], [0, 0.312]],
    [[0, 0], [0.05, 0], [0.056, 0.05], [0.036, 0.11], [0.014, 0.15], [0.014, 0.23], [0.018, 0.245], [0, 0.25]],
]


def bottle(x, y, z, i, glass=None):
    outline = SHAPES[i % 4]
    wide = max(p[0] for p in outline[2:4])
    return [lathe(outline, x, y, z, glass or GLASSES[(i * 5 + i // 4) % 8], sides=10),
            lathe([[outline[2][0] + 0.0012, 0.05], [min(outline[2][0], outline[3][0]) + 0.0025, 0.05 + 0.055]], x, y, z, ["#e2d6b4 r0.9", "#c9a24e r0.6", "#d9d2c0 r0.9"][i % 3], sides=10) if i % 4 in (0, 2) else sph(0.028, 0.028, 0.028, x, y + outline[-1][1] - 0.008, z, BRASS, sides=6)]


def back_bar():
    parts = [b(3.5, 0.86, 0.4, 0, 0, 0.2, WOOD), b(3.56, 0.1, 0.42, 0, 0, 0.21, WOOD, r=0.01), b(3.58, 0.04, 0.47, 0, 0.86, 0.225, MARBLE, r=0.012), b(3.5, 1.62, 0.03, 0, 0.9, 0.02, WOOD)]
    for i in range(6): # Doors below, each framed by two stems. The fourth and the second are made by the script.
        x = -1.45 + i * 0.58
        parts += [tube(bend([x - 0.22, 0.16, 0.402], [x - 0.235, 0.45, 0.402], [x - 0.18, 0.7, 0.402], [x, 0.78, 0.402], [x + 0.18, 0.7, 0.402], [x + 0.235, 0.45, 0.402], [x + 0.22, 0.16, 0.402], [x - 0.22, 0.16, 0.402], steps=4), 0.011, WOOD, sides=5)]
        if i not in (1, 3):
            parts.append(sph(0.024, 0.024, 0.024, x + (0.18 if i % 2 else -0.18), 0.46, 0.415, GILT, sides=8))
    for i in (-1, 1): # Behind the outer stems, so that no wall shows between.
        parts.append(b(0.08, 1.6, 0.05, i * 1.755, 0.9, 0.06, WOOD))
    for x in (-1.16, 0, 1.16):
        top = 1.72 if x else 1.86
        arch_ = [[-0.47, 0], [0.47, 0], [0.47, top - 0.3]] + [[0.47 * math.cos(t), top - 0.3 + 0.3 * math.sin(t)] for t in (math.pi * k / 10 for k in range(1, 10))] + [[-0.47, top - 0.3]]
        parts.append(prism(arch_, 0.012, x, 0.96, 0.042, DIM_MIRROR))
        parts += shift(frame(0.94, top - 0.06, depth=0.05, thick=0.03), x, 0.92, 0.07)
        for y in (1.42, 1.78):
            parts += [b(0.9, 0.016, 0.15, x, y, 0.125, "#a9c4ba r0.06", r=0.004)]
            parts += [tube(bend([x + i * 0.4, y, 0.06], [x + i * 0.4, y - 0.08, 0.07], [x + i * 0.4, y - 0.02, 0.17], steps=3), 0.006, GILT, sides=5) for i in (-1, 1)]
    dice = random.Random(1900)
    n = 0
    for x in (-1.16, 0, 1.16):
        for y in (1.436, 1.796):
            at = x - 0.38
            while at < x + 0.39:
                parts += bottle(at, y, 0.125 + dice.uniform(-0.015, 0.02), n * 3 + dice.randrange(5))
                n += 1
                at += dice.uniform(0.098, 0.135)
    # The crown: one long line from side to side, with lilies that light it.
    parts += [tube(bend([i * 1.76, 0.92, 0.1], [i * 1.79, 1.8, 0.1], [i * 1.74, 2.5, 0.12], [i * 1.3, 2.92, 0.16], [i * 0.7, 2.96, 0.16], [i * 0.3, 3.12, 0.16], [0, 3.22, 0.16]), 0.05, WOOD, sides=8) for i in (-1, 1)]
    parts += [tube(bend([i * 1.7, 2.3, 0.14], [i * 1.45, 2.72, 0.17], [i * 0.95, 2.8, 0.18], [i * 0.72, 2.66, 0.18], [i * 0.86, 2.58, 0.18]), 0.016, GILT, sides=6) for i in (-1, 1)]
    crown = [[-1.74, 0], [1.74, 0], [1.61, 0.26], [1.31, 0.44], [1.0, 0.475], [0.7, 0.49], [0.3, 0.65], [0, 0.745], [-0.3, 0.65], [-0.7, 0.49], [-1.0, 0.475], [-1.31, 0.44], [-1.61, 0.26]]
    parts.append(prism(crown, 0.04, 0, 2.48, 0.03, WOOD))
    parts += [b(0.06, 0.22, 0.02, 0.05 * i, 3.14 - 0.014 * abs(i), 0.2, GILT, r=0.009, turn=[0, 0, -20 * i]) for i in (-2, -1, 0, 1, 2)]
    for x in (-1.45, -0.58, 0.58, 1.45):
        parts += [tube(bend([x, 2.62, 0.16], [x, 2.66, 0.3], [x, 2.56, 0.4], [x, 2.47, 0.4], steps=4), 0.009, GILT, sides=6),
                  lathe([[0.03, 0.0], [0.062, -0.0], [0.05, 0.05], [0.026, 0.095], [0, 0.1]], x, 2.38, 0.4, OPAL, sides=12)]
    parts += [hit(3.56, 0.9, 0.45, 0, 0, 0.225), hit(3.5, 2.1, 0.2, 0, 0.9, 0.1)]
    return prop(parts, merge=True, script="restaurant/bar/back_bar")


def stool():
    return prop([lathe([[0, 0], [0.19, 0], [0.195, 0.015], [0.1, 0.035], [0.03, 0.06], [0.022, 0.3], [0.03, 0.34], [0.022, 0.38], [0.02, 0.68], [0.05, 0.71], [0, 0.72]], 0, 0, 0, GILT, sides=16),
                 tube(arc3(0.15, 0.27), 0.01, GILT, sides=6), *[tube([[0.02 * math.cos(t), 0.29, 0.02 * math.sin(t)], [0.15 * math.cos(t), 0.27, 0.15 * math.sin(t)]], 0.007, GILT, sides=5) for t in (0.6, 2.7, 4.8)],
                 lathe([[0, 0], [0.165, 0], [0.18, 0.02], [0.183, 0.05], [0.165, 0.078], [0.1, 0.09], [0, 0.092]], 0, 0.7, 0, VELVET_, sides=20), lathe([[0.181, 0], [0.187, 0.012], [0.181, 0.022]], 0, 0.705, 0, GILT, sides=20),
                 hit(0.3, 0.78, 0.3, 0, 0, 0)], merge=True, lods=True, seats=[{"at": [0, 0.79, 0], "size": [0.38, 0.95, 0.38]}])


def arc3(r, y, n=20):
    return [[r * math.cos(2 * math.pi * k / n), y, r * math.sin(2 * math.pi * k / n)] for k in range(n + 1)]


def cafe_table(r=0.33):
    legs = [tube(bend([0, 0.34, 0], [0.05 * math.cos(t), 0.16, 0.05 * math.sin(t)], [0.17 * math.cos(t), 0.11, 0.17 * math.sin(t)], [0.24 * math.cos(t), 0.02, 0.24 * math.sin(t)], [0.28 * math.cos(t), 0.02, 0.28 * math.sin(t)], steps=4), 0.014, IRON, sides=6) for t in (0.5, 0.5 + 2.094, 0.5 + 4.189)]
    arms = [tube(bend([0, 0.42, 0], [0.09 * math.cos(t), 0.5, 0.09 * math.sin(t)], [0.05 * math.cos(t), 0.6, 0.05 * math.sin(t)], [0.2 * math.cos(t), 0.7, 0.2 * math.sin(t)], steps=4), 0.009, IRON, sides=5) for t in (0, 1.571, 3.142, 4.712)]
    return [*legs, *arms, lathe([[0, 0], [0.03, 0], [0.024, 0.12], [0.034, 0.16], [0.022, 0.2], [0.022, 0.5], [0, 0.5]], 0, 0.2, 0, IRON, sides=12),
            lathe([[0, 0], [r - 0.012, 0], [r - 0.002, 0.006], [r, 0.016], [r - 0.006, 0.028], [r - 0.014, 0.03], [0, 0.03]], 0, 0.71, 0, MARBLE, sides=32), lathe([[r - 0.02, 0], [r + 0.004, 0.0], [r + 0.004, 0.012], [r - 0.004, 0.013]], 0, 0.704, 0, BRASS, sides=32),
            hit(r * 1.7, 0.74, r * 1.7, 0, 0, 0)]


def cafe_chair():
    """Bent beechwood: one hoop inside another, and a seat of cane."""
    hoop = lambda w, low, high, r: tube(bend([-w, low, -0.17], [-w * 1.02, 0.66, -0.2], [-w * 0.8, high - 0.06, -0.24], [0, high, -0.255], [w * 0.8, high - 0.06, -0.24], [w * 1.02, 0.66, -0.2], [w, low, -0.17], steps=5), r, WOOD_, sides=6)
    legs = [tube(bend([i * 0.17, 0.44, 0.13], [i * 0.175, 0.22, 0.16], [i * 0.2, 0, 0.19], steps=3), 0.014, WOOD_, sides=6) for i in (-1, 1)] + [tube(bend([i * 0.17, 0.46, -0.16], [i * 0.175, 0.22, -0.19], [i * 0.19, 0, -0.24], steps=3), 0.015, WOOD_, sides=6) for i in (-1, 1)]
    ring_ = [[0.19 * math.cos(t), 0.44, 0.19 * math.sin(t)] for t in (2 * math.pi * k / 24 for k in range(25))]
    return prop([*legs, hoop(0.18, 0.44, 0.9, 0.015), hoop(0.115, 0.45, 0.8, 0.011), tube(ring_, 0.02, WOOD_, sides=6), tube([[p[0] * 0.86, 0.24, p[2] * 0.86] for p in ring_], 0.008, WOOD_, sides=5),
                 lathe([[0, 0], [0.18, 0], [0.185, 0.01], [0, 0.016]], 0, 0.435, 0, CANE, sides=20), hit(0.38, 0.45, 0.38, 0, 0, 0), hit(0.36, 0.44, 0.05, 0, 0.45, -0.22)],
                merge=True, lods=True, seats=[{"at": [0, 0.455, 0.02], "size": [0.42, 0.95, 0.44]}])


def banquette(w=2.36):
    """A bench in peacock velvet. The back rises between two stems."""
    parts = [b(w, 0.3, 0.52, 0, 0.08, 0.04, WOOD, r=0.01), b(w - 0.06, 0.08, 0.48, 0, 0, 0.02, WOOD), b(w - 0.02, 0.12, 0.56, 0, 0.36, 0.06, VELVET, r=0.05), b(w, 1.0, 0.05, 0, 0.1, -0.25, WOOD)]
    n = 9
    for i in range(n): # Buttoned columns of the back.
        parts.append(b((w - 0.1) / n + 0.006, 0.52, 0.11, -w / 2 + 0.05 + (i + 0.5) * (w - 0.1) / n, 0.5, -0.17, VELVET, r=0.05))
    parts.append(tube(bend([-w / 2, 0.1, -0.19], [-w / 2 - 0.0, 0.6, -0.2], [-w / 2 + 0.06, 1.0, -0.2], [-w * 0.3, 1.09, -0.2], [0, 1.15, -0.2], [w * 0.3, 1.09, -0.2], [w / 2 - 0.06, 1.0, -0.2], [w / 2, 0.6, -0.2], [w / 2, 0.1, -0.19]), 0.032, WOOD, sides=8))
    parts.append(prism([[-w / 2 + 0.04, 0], [w / 2 - 0.04, 0], [w * 0.3, 0.09], [0, 0.15], [-w * 0.3, 0.09]], 0.03, 0, 1.0, -0.23, WOOD))
    for i in (-1, 1): # Arms that curl over.
        parts.append(tube(bend([i * (w / 2 - 0.02), 0.08, 0.3], [i * (w / 2 - 0.01), 0.34, 0.33], [i * (w / 2 - 0.02), 0.6, 0.28], [i * (w / 2 - 0.02), 0.68, 0.1], [i * (w / 2 - 0.02), 0.74, -0.18], steps=5), 0.026, WOOD, sides=7))
    parts += [hit(w, 0.46, 0.6, 0, 0, 0.03), hit(w, 1.1, 0.14, 0, 0, -0.21)]
    return prop(parts, merge=True, seats=[{"at": [x, 0.48, 0.1], "size": [0.6, 1.05, 0.6]} for x in (-0.78, 0, 0.78)])


# --- The violin machine: 1.5 m wide, with the keyboard at +Z.
def violina():
    red, dark = "#8a2f34 r0.6", "#1c1210 r0.7"
    mid, deep, front = -0.01, 0.7, 0.35 # The case above hangs out over the keys, to have room for the bow.
    parts = [b(1.5, 0.12, 0.62, 0, 0, -0.06, WOOD, r=0.01), b(1.44, 0.54, 0.05, 0, 0.1, 0.12, WOOD), b(1.5, 0.07, 0.42, 0, 0.62, 0.17, WOOD, r=0.02), b(1.5, 0.05, deep, 0, 1.16, mid, WOOD, r=0.02)]
    parts += [b(0.05, 1.08, 0.6, i * 0.725, 0.1, -0.06, WOOD) for i in (-1, 1)] + [b(0.05, 1.18, deep - 0.02, i * 0.725, 1.2, mid, WOOD) for i in (-1, 1)]
    parts += [b(1.46, 2.3, 0.03, 0, 0.1, -0.345, WOOD), b(1.4, 1.14, 0.02, 0, 1.2, -0.32, red), b(1.5, 0.08, deep + 0.02, 0, 2.38, mid, WOOD, r=0.025)]
    parts += [b(0.115, 0.13, 0.32, i * 0.685, 0.69, 0.2, WOOD, r=0.02) for i in (-1, 1)] + [b(1.26, 0.028, 0.02, 0, 0.69, 0.372, WOOD), b(1.26, 0.012, 0.2, 0, 0.69, 0.26, dark)]
    # The front above the keys, round the window for the paper.
    parts += [b(0.5, 0.37, 0.03, i * 0.45, 0.79, 0.12, WOOD) for i in (-1, 1)] + [b(0.4, 0.06, 0.03, 0, 0.79, 0.12, WOOD), b(0.4, 0.04, 0.03, 0, 1.12, 0.12, WOOD), b(0.4, 0.3, 0.02, 0, 0.84, 0.03, dark)]
    parts.append(tube(bend([-0.2, 0.84, 0.14], [-0.215, 1.0, 0.14], [-0.17, 1.13, 0.14], [0, 1.16, 0.14], [0.17, 1.13, 0.14], [0.215, 1.0, 0.14], [0.2, 0.84, 0.14], [-0.2, 0.84, 0.14], steps=4), 0.012, GILT, sides=6))
    parts += [cyl(0.05, 0.3, 0, 0.72, 0.07, "#cdb98a r0.8", turn=[0, 0, 90]), cyl(0.045, 0.3, 0, 0.98, 0.07, "#cdb98a r0.8", turn=[0, 0, 90])]
    parts.append(b(0.36, 0.02, 0.1, -0.47, 0.775, 0.18, WOOD, r=0.006)) # A ledge for the other rolls.
    f = front
    for i in (-1, 1): # Legs like roots, and stems up the front.
        parts.append(tube(bend([i * 0.69, 0, 0.36], [i * 0.67, 0.2, 0.31], [i * 0.71, 0.42, 0.34], [i * 0.68, 0.63, 0.35], steps=5), 0.035, WOOD, sides=8))
        parts.append(tube(bend([i * 0.7, 0.8, 0.33], [i * 0.73, 0.95, 0.3], [i * 0.7, 1.08, 0.33], [i * 0.72, 1.17, 0.34], steps=4), 0.022, WOOD, sides=7))
        parts.append(tube(bend([i * 0.73, 1.2, f], [i * 0.745, 1.6, f], [i * 0.72, 2.05, f], [i * 0.56, 2.3, f], [i * 0.25, 2.4, f], [0, 2.36, f]), 0.03, WOOD, sides=8))
        parts.append(tube(bend([i * 0.73, 2.46, 0.3], [i * 0.62, 2.62, 0.3], [i * 0.3, 2.68, 0.3], [i * 0.12, 2.82, 0.3], [0, 2.86, 0.3]), 0.035, WOOD, sides=8))
        parts.append(tube(bend([i * 0.62, 0.16, 0.15], [i * 0.6, 0.4, 0.15], [i * 0.35, 0.55, 0.15], [i * 0.12, 0.42, 0.15], [i * 0.2, 0.3, 0.15], [i * 0.28, 0.38, 0.15]), 0.012, GILT, sides=6))
        for k in range(4): # Brass pipes that carry the wind to the levers.
            x = i * (0.62 - k * 0.055)
            parts.append(tube(bend([x, 1.2, -0.2], [x, 1.9 - k * 0.12, -0.2], [x * 0.85, 2.08 - k * 0.1, -0.18], [i * 0.1, 2.2 - k * 0.03, -0.08], steps=4), 0.011, BRASS, sides=6))
    parts.append(prism([[-0.73, 0], [0.73, 0], [0.63, 0.17], [0.3, 0.23], [0.12, 0.37], [0, 0.41], [-0.12, 0.37], [-0.3, 0.23], [-0.63, 0.17]], 0.05, 0, 2.45, 0.27, WOOD))
    parts += [b(0.05, 0.17, 0.018, 0.045 * i, 2.63 - 0.012 * abs(i), 0.315, GILT, r=0.008, turn=[0, 0, -22 * i]) for i in (-2, -1, 0, 1, 2)]
    # What holds the violins and the round bow.
    parts += [cyl(0.05, 0.36, 0, 1.2, mid, BRASS), cyl(0.44, 0.025, 0, 1.21, mid, BRASS), cyl(0.5, 0.014, 0, 1.53, mid, BRASS), cyl(0.12, 0.1, 0, 2.28, mid, BRASS)]
    for t in (0.5, 2.64, 3.93, 5.5): # Posts with rollers that carry the bow.
        x, z = 0.335 * math.cos(t), mid + 0.335 * math.sin(t) * 0.94
        parts += [cyl(0.014, 0.52, x, 1.2, z, BRASS), cyl(0.036, 0.02, x, 1.71, z, BRASS)]
    parts += [hit(1.5, 1.16, 0.48, 0, 0, -0.13), hit(1.5, 1.3, 0.68, 0, 1.16, mid - 0.01), hit(1.5, 0.7, 0.42, 0, 0, 0.17)] # Behind the rolls, the lever and the keys, or they are out of reach.
    return prop(parts, merge=True, script="restaurant/bar/violina")


def violin():
    """One of the machine's three, standing on its end with its strings to +Z. The origin is where it stands."""
    half = [[0.0, 0.0], [0.05, 0.002], [0.088, 0.018], [0.1, 0.05], [0.094, 0.085], [0.074, 0.108], [0.076, 0.112], [0.058, 0.13], [0.054, 0.165], [0.064, 0.2], [0.068, 0.205], [0.08, 0.235], [0.082, 0.27], [0.07, 0.31], [0.04, 0.334], [0.0, 0.338]]
    outline = half + [[-x, y] for x, y in half[-2:0:-1]]
    inner = [[x * 0.93, 0.012 + y * 0.93] for x, y in outline]
    varnish, spruce, black = "#7c3212 r0.22", "#a55a20 r0.24", "#141010 r0.4"
    parts = [prism(outline, 0.034, 0, 0, 0, varnish), prism(inner, 0.044, 0, 0, 0, spruce),
             b(0.024, 0.14, 0.02, 0, 0.33, 0.008, varnish, r=0.006), b(0.026, 0.27, 0.006, 0, 0.19, 0.028, black, r=0.002), b(0.02, 0.1, 0.02, 0, 0.45, 0.004, varnish, r=0.006), sph(0.026, 0.034, 0.034, 0, 0.54, 0.0, varnish, sides=10),
             b(0.034, 0.1, 0.006, 0, 0.025, 0.027, black, r=0.003), b(0.044, 0.006, 0.026, 0, 0.158, 0.034, "#d8b070 r0.5")]
    parts += [tube([[x, 0.12, 0.031], [x, 0.16, 0.048], [x * 0.7, 0.47, 0.034]], 0.001, "#d8d2c0 r0.3 m0.8", sides=4) for x in (-0.012, -0.004, 0.004, 0.012)]
    parts += [tube(bend([i * 0.03, 0.115, 0.0225], [i * 0.042, 0.13, 0.0225], [i * 0.036, 0.16, 0.0225], [i * 0.03, 0.19, 0.0225], [i * 0.04, 0.2, 0.0225], steps=3), 0.0022, black, sides=4) for i in (-1, 1)]
    parts += [cyl(0.006, 0.05, 0, 0.45 + 0.025 * k, 0.0, black, turn=[0, 0, 90]) for k in range(4)]
    return prop(parts, merge=True)


def fountain():
    """Water for the absinthe: a glass globe on a stem, with four small taps. The script adds the water and the tap that works."""
    parts = [lathe([[0, 0], [0.085, 0], [0.09, 0.008], [0.05, 0.02], [0.016, 0.035], [0.012, 0.1], [0.02, 0.115], [0.011, 0.13], [0.011, 0.25], [0.03, 0.262], [0, 0.264]], 0, 0, -0.1, SILVER, sides=20),
             lathe([[0.028, 0], [0.075, 0.03], [0.1, 0.09], [0.092, 0.16], [0.07, 0.195]], 0, 0.262, -0.1, "#dcebe4 r0.03 a0.22", sides=24),
             lathe([[0, 0], [0.074, 0], [0.078, 0.008], [0.05, 0.03], [0.012, 0.045], [0.01, 0.06], [0.02, 0.075], [0, 0.092]], 0, 0.455, -0.1, SILVER, sides=20), lathe([[0, 0], [0.036, 0], [0.04, 0.012], [0.03, 0.024], [0, 0.024]], 0, 0.246, -0.1, SILVER, sides=16)]
    for t in (0, 1.571, 3.142, 4.712):
        x, z = math.sin(t), math.cos(t)
        parts += [tube([[0, 0.258, -0.1], [x * 0.1, 0.258, -0.1 + z * 0.1], [x * 0.128, 0.254, -0.1 + z * 0.128], [x * 0.132, 0.236, -0.1 + z * 0.132]], 0.006, SILVER, sides=8)]
        if t:
            parts += [sph(0.014, 0.014, 0.014, x * 0.095, 0.262, -0.1 + z * 0.095, SILVER, sides=8), b(0.034, 0.005, 0.008, x * 0.095, 0.275, -0.1 + z * 0.095, SILVER, r=0.002)]
    parts += [hit(0.18, 0.5, 0.18, 0, 0, -0.1)]
    return prop(parts, merge=True, script="restaurant/bar/absinthe")


def coat_stand():
    parts = [tube(bend([0, 0.1, 0], [0.01, 0.9, 0], [-0.01, 1.5, 0], [0, 1.86, 0]), 0.024, WOOD_, sides=8), sph(0.05, 0.07, 0.05, 0, 1.85, 0, WOOD_, sides=10), tube(arc3(0.16, 0.5), 0.011, WOOD_, sides=6)]
    for k in range(4):
        t = math.pi / 2 * k + 0.4
        c, s_ = math.cos(t), math.sin(t)
        parts += [tube(bend([0, 0.42, 0], [0.08 * c, 0.24, 0.08 * s_], [0.2 * c, 0.12, 0.2 * s_], [0.26 * c, 0.012, 0.26 * s_], steps=4), 0.014, WOOD_, sides=6), tube([[0, 0.5, 0], [0.16 * c, 0.5, 0.16 * s_]], 0.008, WOOD_, sides=5),
                  tube(bend([0, 1.62, 0], [0.1 * c, 1.56, 0.1 * s_], [0.19 * c, 1.62, 0.19 * s_], [0.2 * c, 1.74, 0.2 * s_], [0.15 * c, 1.79, 0.15 * s_], steps=4), 0.011, WOOD_, sides=6)]
    return prop([*parts, hit(0.3, 1.8, 0.3, 0, 0, 0)], merge=True, script="restaurant/bar/coat_stand")


def pendant():
    """An opal bell on a long stem from the ceiling. The origin is on the floor below it."""
    return prop([lathe([[0, 0], [0.06, 0.02], [0.065, 0.03], [0, 0.034]], 0, 3.63, 0, GILT, sides=14), cyl(0.012, 0.92, 0, 2.72, 0, GILT), *[tube(bend([0, 2.95, 0], [i * 0.07, 2.86, 0], [i * 0.1, 2.72, 0], [i * 0.05, 2.64, 0], [i * 0.02, 2.7, 0], steps=4), 0.007, GILT, sides=5) for i in (-1, 1)],
                 lathe([[0.02, 0.0], [0.15, 0.0], [0.135, 0.035], [0.085, 0.1], [0.05, 0.17], [0, 0.19]], 0, 2.5, 0, OPAL, sides=18), lathe([[0, 0], [0.05, 0], [0.055, 0.015], [0.02, 0.04], [0, 0.045]], 0, 2.675, 0, GILT, sides=12)], merge=True)


def beam(w=7.72, post=0.275):
    """What the column holds up: a beam from wall to wall. Its underside is at 0, and the column stands at x = post."""
    parts = [b(w, 0.17, 0.24, 0, 0, 0, WOOD, r=0.03), b(w, 0.05, 0.36, 0, 0.15, 0, WOOD, r=0.015), b(0.86, 0.05, 0.5, post, -0.005, 0, WOOD, r=0.02)]
    for z in (-1, 1):
        parts.append(tube([[-w / 2, 0.055, z * 0.122], [w / 2, 0.055, z * 0.122]], 0.012, GILT, sides=6))
    for i, drop in ((-1, 1), (1, 0.42)): # Brackets on the walls, and braces that lash out from the column. The east one is short, to clear the arch.
        a = i * w / 2
        parts += [tube(bend([a - i * 0.03, -0.62 * drop, 0], [a - i * 0.05, -0.36 * drop, 0], [a - i * 0.2, -0.12 * drop, 0], [a - i * 0.48, -0.02, 0], [a - i * 0.72, 0.02, 0]), 0.04, WOOD, sides=8),
                  tube(bend([a - i * 0.04, -0.4 * drop, 0], [a - i * 0.2, -0.28 * drop, 0], [a - i * 0.3, -0.14 * drop, 0], [a - i * 0.22, -0.07 * drop, 0], [a - i * 0.17, -0.13 * drop, 0]), 0.012, GILT, sides=6), b(0.05, 0.3 * drop, 0.16, a - i * 0.025, -0.68 * drop, 0, WOOD, r=0.02)]
        parts += [tube(bend([post + i * 0.07, -0.95, 0], [post + i * 0.16, -0.5, 0], [post + i * 0.5, -0.13, 0], [post + i * 1.0, 0.0, 0], [post + i * 1.3, 0.01, 0]), 0.024, GILT, sides=8),
                  tube(bend([post + i * 0.3, -0.29, 0], [post + i * 0.5, -0.3, 0], [post + i * 0.62, -0.2, 0], [post + i * 0.52, -0.15, 0], [post + i * 0.46, -0.21, 0]), 0.01, GILT, sides=6)]
    return prop(parts, merge=True)


def low_dado(w):
    """Paneling for under the windows, up to their sills."""
    return prop([b(w, 0.36, 0.02, 0, 0, 0, WOOD), b(w, 0.04, 0.045, 0, 0.36, 0.01, WOOD, r=0.01), b(w, 0.14, 0.035, 0, 0, 0.008, WOOD, r=0.008), tube(bend([-w * 0.46, 0.2, 0.014], [-w * 0.3, 0.31, 0.014], [-w * 0.1, 0.29, 0.014], [0, 0.22, 0.014], [w * 0.1, 0.29, 0.014], [w * 0.3, 0.31, 0.014], [w * 0.46, 0.2, 0.014]), 0.011, WOOD, sides=5)], merge=True)


def paper_rack():
    parts = [b(0.62, 0.7, 0.025, 0, 1.0, 0.012, WOOD, r=0.008), tube(bend([-0.33, 1.0, 0.03], [-0.34, 1.4, 0.03], [-0.25, 1.72, 0.03], [0, 1.8, 0.03], [0.25, 1.72, 0.03], [0.34, 1.4, 0.03], [0.33, 1.0, 0.03]), 0.02, WOOD, sides=7)]
    for i in range(3):
        parts += [tube(bend([x, 1.62 - i * 0.12, 0.02], [x, 1.6 - i * 0.12, 0.08 + i * 0.045], [x, 1.635 - i * 0.12, 0.1 + i * 0.045], steps=3), 0.006, BRASS, sides=5) for x in (-0.22, 0.22)]
    return prop(parts, merge=True, script="restaurant/bar/papers")


PROPS = {
    "rest_bar_counter": counter(), "rest_bar_back": back_bar(), "rest_bar_stool": stool(), "rest_bar_table": prop(cafe_table(), merge=True, lods=True), "rest_bar_chair": cafe_chair(),
    "rest_bar_banquette": banquette(), "rest_bar_violina": violina(), "rest_bar_violin": violin(), "rest_bar_absinthe": fountain(),
    "rest_bar_dominoes": prop(cafe_table(0.42), merge=True, script="restaurant/bar/dominoes"), "rest_bar_coats": coat_stand(), "rest_bar_pendant": pendant(), "rest_bar_beam": beam(), "rest_bar_papers": paper_rack(),
    "rest_bar_taps": prop([lathe([[0, 0], [0.09, 0], [0.095, 0.01], [0.06, 0.03], [0.04, 0.06], [0.034, 0.3], [0.05, 0.33], [0.034, 0.36], [0.03, 0.44], [0.012, 0.47], [0, 0.5]], 0, 0, 0, BRASS, sides=18), tube(bend([-0.17, 0.33, 0.02], [-0.08, 0.35, 0], [0.08, 0.35, 0], [0.17, 0.33, 0.02], steps=4), 0.02, BRASS, sides=8),
                           *[tube(bend([x, 0.33, 0.02], [x, 0.33, 0.09], [x, 0.3, 0.12], [x, 0.24, 0.12], steps=4), 0.012, BRASS, sides=8) for x in (-0.17, 0.17)], b(0.46, 0.012, 0.16, 0, 0, 0.12, ZINC, r=0.005), hit(0.12, 0.45, 0.12, 0, 0, 0)], merge=True, script="restaurant/bar/taps"),
    "rest_bar_tab": prop([], script="restaurant/bar/tab"), "rest_bar_last": prop([], script="restaurant/bar/last_stool"),
    "rest_bar_ashtray": prop([lathe([[0, 0], [0.05, 0], [0.062, 0.022], [0.058, 0.026], [0.045, 0.01], [0, 0.007]], 0, 0, 0, PEACOCK.replace("r0.5", "r0.15"), sides=20)], script="restaurant/bar/ashtray"),
    "rest_bar_matches": prop([lathe([[0, 0], [0.034, 0], [0.038, 0.01], [0.028, 0.045], [0.031, 0.05], [0.026, 0.048], [0.02, 0.02], [0, 0.018]], 0, 0, 0, CHINA, sides=16)], script="restaurant/bar/matches"),
    "rest_bar_saucer": prop([lathe([[0, 0], [0.045, 0], [0.085, 0.018], [0.087, 0.021], [0.05, 0.008], [0, 0.007]], 0, 0, 0, CHINA, sides=24), lathe([[0.078, 0.0172], [0.085, 0.0212]], 0, 0.0004, 0, "#1f6468 r0.35", sides=24)], script="restaurant/bar/saucer"),
    "rest_bar_barometer": prop([lathe([[0, 0], [0.15, 0], [0.165, 0.012], [0.16, 0.035], [0.135, 0.045], [0.13, 0.03], [0, 0.03]], 0, 0.0, 0.03, WOOD, sides=28, turn=[90, 0, 0]), cyl(0.262, 0.004, 0, 0.0205, 0.047, "#ece2c6 r0.7", turn=[90, 0, 0]),
                                *[tube(bend([i * 0.1, 0.13, 0.03], [i * 0.17, 0.26, 0.03], [i * 0.05, 0.36, 0.03], [0, 0.46, 0.03]), 0.02, WOOD, sides=7) for i in (-1, 1)], *[tube(bend([i * 0.1, -0.1, 0.03], [i * 0.13, -0.2, 0.03], [0, -0.3, 0.03]), 0.017, WOOD, sides=7) for i in (-1, 1)]], script="restaurant/bar/barometer", merge=True),
    "rest_bar_fern": prop([lathe([[0, 0], [0.17, 0], [0.18, 0.02], [0.05, 0.05], [0.03, 0.12], [0.03, 0.5], [0.06, 0.56], [0.19, 0.6], [0.2, 0.62], [0, 0.625]], 0, 0, 0, GILT, sides=18), lathe([[0, 0], [0.1, 0], [0.16, 0.1], [0.17, 0.2], [0.155, 0.205], [0.14, 0.17], [0, 0.17]], 0, 0.62, 0, PEACOCK.replace("r0.5", "r0.12"), sides=18), hit(0.36, 0.85, 0.36, 0, 0, 0)],
                          models=[model("fern_02", 0, 0.78, 0, scale=0.75, only=["fern_02_b"])], merge=True),
    "rest_bar_siphon": prop([lathe([[0, 0], [0.044, 0], [0.048, 0.02], [0.048, 0.15], [0.02, 0.2], [0, 0.2]], 0, 0, 0, "#6fa8a0 r0.06 g0.08", sides=16), lathe([[0.0485, 0.05], [0.0485, 0.11]], 0, 0, 0, "#e9dfc2 r0.9", sides=16), lathe([[0, 0], [0.022, 0], [0.024, 0.04], [0.012, 0.07], [0, 0.072]], 0, 0.195, 0, SILVER, sides=14),
                             tube(bend([0, 0.24, 0.01], [0, 0.252, 0.05], [0, 0.24, 0.082], [0, 0.22, 0.086], steps=4), 0.0055, SILVER, sides=7), tube(bend([0, 0.262, 0], [0, 0.28, -0.03], [0, 0.235, -0.066], steps=4), 0.005, SILVER, sides=6)], merge=True, script="hotel/bar_siphon"),
    "rest_bar_coffee": prop([lathe([[0, 0], [0.03, 0], [0.065, 0.009], [0.066, 0.012], [0.03, 0.006], [0, 0.006]], 0, 0, 0, CHINA, sides=20), lathe([[0, 0], [0.02, 0], [0.034, 0.03], [0.037, 0.052], [0.035, 0.052], [0.031, 0.03], [0, 0.01]], 0, 0.006, 0, CHINA, sides=18), lathe([[0.0368, 0.044], [0.0374, 0.05]], 0, 0.006, 0, "#1f6468 r0.35", sides=18),
                             tube([[0.034, 0.045, 0], [0.055, 0.045, 0], [0.056, 0.025, 0], [0.032, 0.02, 0]], 0.003, CHINA, sides=5), tube([[-0.05, 0.013, 0.03], [0.02, 0.013, 0.045]], 0.0018, SILVER, sides=5), sph(0.014, 0.004, 0.02, 0.026, 0.0115, 0.046, SILVER, sides=8)], script="restaurant/bar/coffee"),
    "rest_bar_dado_low": low_dado(2.06), "rest_bar_dado_70": shell_dado(0.72),
    "rest_bar_green": prop([], script="restaurant/bar/green_hour"),
}
PROPS["rest_bar_barometer"]["boxes"] = shift(PROPS["rest_bar_barometer"]["boxes"], 0, 0.3, 0) # Nothing may hang below the origin.
fix = PROPS["rest_bar_barometer"]["boxes"]
fix[0]["at"][1] = fix[0]["at"][1] - 0.0225 # A turned part hangs from the middle of its own box.
fix[1]["at"][1] = 0.298

TOP = 1.1


def on_bar(id, kind, part, out=0.0, **k):
    x, z, yaw = spot(part, out)
    return P(id, kind, x, z, yaw, TOP, **k)


def stool_at(id, part):
    x, z, yaw = spot(part, 0.72)
    return P(id, "rest_bar_stool", x, z, yaw + 180)


def dado(id, x, z, yaw, wide, rep=None):
    return P(id, f"rest_dado_{wide}", x, z, yaw, rep=rep)


SW, SN, SE_ = -20 + 0.165, 5.5 + 0.115, -12 - 0.115
PLACES = [
    P("bar_counter", "rest_bar_counter", *ORIGIN), P("bar_back", "rest_bar_back", -17.25, 5.6), on_bar("bar_taps", "rest_bar_taps", 0.12), on_bar("bar_absinthe", "rest_bar_absinthe", 0.42), on_bar("bar_tab", "rest_bar_tab", 0.655, 0.02), on_bar("bar_last", "rest_bar_last", 0.765, 0.1), on_bar("bar_matches_bar", "rest_bar_matches", 0.55, 0.12), on_bar("bar_ashtray_bar", "rest_bar_ashtray", 0.27, 0.1),
    stool_at("bar_stool_1", 0.12), stool_at("bar_stool_2", 0.25), stool_at("bar_stool_3", 0.6), stool_at("bar_stool_4", 0.765),
    P("bar_violina", "rest_bar_violina", -12.48, 7.12, -90),
    P("bar_banquette", "rest_bar_banquette", -19.56, 10.25, 90), P("bar_table_1", "rest_bar_table", -18.72, 9.66), P("bar_table_2", "rest_bar_table", -18.72, 10.86), P("bar_chair_1", "rest_bar_chair", -18.02, 9.6, -82), P("bar_chair_2", "rest_bar_chair", -18.0, 10.95, -101),
    P("bar_dominoes", "rest_bar_dominoes", -18.2, 13.15, 180), P("bar_chair_3", "rest_bar_chair", -18.2, 13.93, 180), P("bar_chair_4", "rest_bar_chair", -18.12, 12.36, 8),
    P("bar_table_3", "rest_bar_table", -14.35, 13.5), P("bar_chair_5", "rest_bar_chair", -15.02, 13.62, 78), P("bar_chair_6", "rest_bar_chair", -13.68, 13.4, -96),
    P("bar_column", "rest_column", -15.7, 11.3), P("bar_beam", "rest_bar_beam", -15.975, 11.3, 0, 3.5), P("bar_table_4", "rest_bar_table", -16.45, 11.75), P("bar_chair_7", "rest_bar_chair", -16.5, 12.45, 184), P("bar_chair_8", "rest_bar_chair", -17.1, 11.5, 70),
    P("bar_coats", "rest_bar_coats", -19.45, 14.4), P("bar_papers", "rest_bar_papers", -12.78, 14.85, 180), P("bar_barometer", "rest_bar_barometer", -19.85, 6.28, 90, 1.32),
    P("bar_saucer", "rest_bar_saucer", -16.2, 14.55), P("bar_fern", "rest_bar_fern", -12.6, 6.02), P("bar_green", "rest_bar_green", -16, 10.25),
    P("bar_ashtray", "rest_bar_ashtray", -14.25, 13.58, 0, 0.74), P("bar_matches", "rest_bar_matches", -14.42, 13.36, 0, 0.74), P("bar_matches_2", "rest_bar_matches", -18.85, 10.98, 0, 0.74), P("bar_ashtray_2", "rest_bar_ashtray", -16.3, 11.65, 0, 0.74),
    paper("bar_note", -18.7, 9.62, 80, 0.742, "restaurant_bar/note"), paper("bar_card", -16.5, 11.85, 170, 0.742, "restaurant_bar/card"),
    *[P(f"bar_pendant_{i + 1}", "rest_bar_pendant", *spot(p, 0)[:2]) for i, p in enumerate((0.1, 0.42, 0.74))],
    P("bar_sconce_1", "rest_sconce", -19.85, 9.2, 90, 1.7), P("bar_sconce_2", "rest_sconce", -19.85, 11.3, 90, 1.7), P("bar_sconce_3", "rest_sconce", -12.1, 12.55, -90, 1.7), P("bar_sconce_4", "rest_sconce", -12.1, 8.4, -90, 1.7),
    P("bar_sconce_5", "rest_sconce", -19.4, 14.85, 180, 1.7), P("bar_sconce_6", "rest_sconce", -14.75, 5.6, 0, 1.7),
    # Paneling for the foot of the walls, under the windows too low for it left out.
    dado("bar_dado_w1", SW, 6.28, 90, 100), dado("bar_dado_w2", SW, 14.2, 90, 100), dado("bar_dado_s1", -16.25, 14.835, 180, 100), dado("bar_dado_s2", -19.52, 14.835, 180, 100), dado("bar_dado_s3", -12.7, 14.835, 180, 100),
    P("bar_dado_low_1", "rest_bar_dado_low", SW, 8.0, 90), P("bar_dado_low_2", "rest_bar_dado_low", SW, 12.5, 90), P("bar_dado_low_3", "rest_bar_dado_low", -18.0, 14.835, 180), P("bar_dado_low_4", "rest_bar_dado_low", -14.5, 14.835, 180), P("bar_dado_e3", "rest_bar_dado_70", SE_, 12.58, -90),
    P("bar_siphon", "rest_bar_siphon", -14.56, 13.6, 0, 0.74), P("bar_coffee_1", "rest_bar_coffee", -18.62, 10.78, 60, 0.74), P("bar_coffee_2", "rest_bar_coffee", -16.62, 11.68, 200, 0.74),
    dado("bar_dado_e1", SE_, 13.95, -90, 200), dado("bar_dado_e2", SE_, 8.35, -90, 100), dado("bar_dado_n1", -12.85, SN, 0, 100),
]
LIGHTS = [
    glow("bar_over_1", -18.45, 7.5, 2.35, 0.8, 5), glow("bar_over_2", -17.05, 7.7, 2.35, 0.8, 5), glow("bar_over_3", -15.6, 7.0, 2.35, 0.8, 5), glow("bar_back_1", -17.8, 6.25, 2.3, 0.8, 4.5), glow("bar_back_2", -16.6, 6.25, 2.3, 0.8, 4.5),
    glow("bar_w1", -19.3, 9.2, 2.1, 0.7, 5), glow("bar_w2", -19.3, 11.3, 2.1, 0.7, 5), glow("bar_e1", -12.6, 12.55, 2.1, 0.8, 5.5), glow("bar_e2", -12.6, 8.4, 2.1, 0.8, 5), glow("bar_s1", -19.3, 14.3, 2.1, 0.6, 4.5), glow("bar_n1", -14.7, 6.2, 2.1, 0.7, 4.5), glow("bar_violina", -12.4, 7.12, 2.24, 0.35, 1.6), glow("bar_mid", -15.7, 11.0, 3.0, 0.8, 6),
    glow("bar_day_1", -18.0, 14.3, 1.8, 0.6, 5, DAY), glow("bar_day_2", -14.5, 14.3, 1.8, 0.6, 5, DAY), glow("bar_day_3", -19.4, 12.5, 1.8, 0.5, 5, DAY), glow("bar_day_4", -19.4, 8.0, 1.8, 0.5, 5, DAY),
]
VIEWS = [
    {"name": "zinc", "at": [-15.6, 1.67, 10.4], "yaw": 25, "pitch": -4}, {"name": "back", "at": [-17.6, 1.67, 8.9], "yaw": -8, "pitch": -2}, {"name": "violina", "at": [-14.9, 1.67, 7.7], "yaw": -78, "pitch": -2},
    {"name": "corner", "at": [-13.4, 1.67, 9.3], "yaw": 130, "pitch": -5}, {"name": "west", "at": [-15.0, 1.67, 10.9], "yaw": 92, "pitch": -6}, {"name": "east", "at": [-18.8, 1.67, 12.0], "yaw": -96, "pitch": -4}, {"name": "behind", "at": [-19.4, 1.67, 6.7], "yaw": -90, "pitch": -8},
    {"name": "absinthe", "at": [-17, 1.67, 8.5], "yaw": 0, "pitch": -25, "station": "Generated/Props/BarAbsinthe/Station", "use": True}, {"name": "louche", "at": [-17, 1.67, 8.5], "yaw": 0, "pitch": -25, "station": "Generated/Props/BarAbsinthe/Station", "use": True, "call": ["pose_at", 0.42, 0.0]}, {"name": "dominoes", "at": [-18.2, 1.67, 12.2], "yaw": 180, "pitch": -30, "station": "Generated/Props/BarDominoes/Station", "use": True},
]
