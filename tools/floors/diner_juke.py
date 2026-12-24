#!/usr/bin/env python3
"""The juke room of the Comet Diner: the Stardial jukebox, a dance floor, a bandstand and Friday's hop. See diner.py.

The records are in data/diner/juke.json, which tools/audio/diner_juke.py writes. Scripts are game/props/diner/juke_*.gd.
"""
import math

from diner_kit import *

CHROME, GOLD, DARK, GLASS = "chrome", "#c9a04a r0.3 m1", "#1b1a1c r0.35 m1", "glass"
CLOTH, WALNUT, AMBER_WOOD, SPRUCE = "#d9c08a r0.95", "bowling_walnut", "#7a3a18 r0.28", "#b9753a r0.3"
SCRIPT = "diner/juke_"
sin, cos, pi = math.sin, math.cos, math.pi


def side_view(points, wide, x, material, solid=False):
    """An outline of [z, y] seen from the east, `wide` along x and centered on it."""
    return prism([[-z, y] for z, y in points], wide, x, 0, 0, material, turn=[0, 90, 0], solid=solid)


def lying(points, thick, x, y, z, material, solid=False):
    """An outline of [x, z] seen from above, its underside at y."""
    low = min(p[1] for p in points)
    pts = [[a, c - low] for a, c in points]
    tall = max(p[1] for p in pts)
    shape = prism(pts, thick, x, y + thick / 2 - tall / 2, z + low + tall / 2, material, turn=[90, 0, 0], solid=solid)
    return shape


def star(far, near, n=5, turn=pi / 2):
    return [[(far if k % 2 == 0 else near) * cos(turn + pi * k / n), (far if k % 2 == 0 else near) * sin(turn + pi * k / n)] for k in range(2 * n)]


def lifted(points, up):
    return [[x, y + up] for x, y in points]


def smooth(points, steps=5, closed=True):
    """A soft curve through points."""
    out, n = [], len(points)
    for i in range(n if closed else n - 1):
        a, p, q, d = (points[(i + k) % n] if closed else points[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2))
        for s in range(steps):
            t = s / steps
            out.append([0.5 * (2 * p[c] + (q[c] - a[c]) * t + (2 * a[c] - 5 * p[c] + 4 * q[c] - d[c]) * t * t + (3 * p[c] - a[c] - 3 * q[c] + d[c]) * t ** 3) for c in range(len(p))])
    return out if closed else out + [points[-1]]


# --- The jukebox: a Stardial. Its dome is a quarter of an ellipse, seen from the side.
DOME_Y, DOME_BACK, DOME_DEEP, DOME_TALL = 0.88, -0.27, 0.57, 0.56


def dome(grow=0.0, steps=14):
    return [[DOME_BACK + (DOME_DEEP + grow) * cos(pi / 2 * i / steps), DOME_Y + (DOME_TALL + grow) * sin(pi / 2 * i / steps)] for i in range(steps + 1)]


def jukebox():
    parts = [
        hit(1.0, 1.44, 0.66, 0, 0, -0.01),
        b(0.94, 0.06, 0.56, 0, 0, -0.01, INK), b(0.99, 0.03, 0.62, 0, 0.055, -0.01, CHROME, r=0.012),
        b(0.96, 0.79, 0.57, 0, 0.08, -0.015, TURQUOISE, r=0.05), # The cabinet
        b(0.9, 0.012, 0.56, 0, 0.872, 0.0, DARK), # The deck the works stand on
        b(0.94, 0.6, 0.02, 0, DOME_Y - 0.02, -0.29, TURQUOISE, r=0.008),
        # A cherry front in a chrome frame
        b(0.78, 0.43, 0.03, 0, 0.09, 0.268, CHERRY, r=0.012), b(0.7, 0.36, 0.012, 0, 0.125, 0.282, CLOTH),
    ]
    for y in (0.095, 0.503):
        parts.append(tube([[-0.39, 0, 0], [0.39, 0, 0]], 0.009, CHROME, 0, y, 0.286, sides=8))
    for side in (-1, 1):
        parts.append(tube([[0, 0, 0], [0, 0.41, 0]], 0.009, CHROME, side * 0.39, 0.094, 0.286, sides=8))
        # Cups that the light tubes stand in and disappear behind
        for y, high in ((0.075, 0.05), (0.49, 0.03), (0.85, 0.05)):
            parts.append(cyl(0.116, high, side * 0.448, y, 0.262, CHROME))
        for i in range(3): # Speed lines round the cabinet's sides
            parts.append(tube([[side * 0.484, 0.3 + i * 0.07, 0.17], [side * 0.488, 0.3 + i * 0.07, 0.0 - i * 0.05], [side * 0.484, 0.3 + i * 0.07, -0.2 - i * 0.02]], 0.0085, (CHROME, CHERRY, CHROME)[i], sides=6))
        # Chrome bows over both ends of the dome
        parts.append(tube([[side * 0.402, y, z] for z, y in dome(0.004, 18)], 0.011, CHROME, sides=8))
        parts.append(tube([[side * 0.47, 1.45, -0.285], [side * 0.47, 0.88, -0.285]], 0.012, CHROME, sides=8))
        parts.append(b(0.012, 0.012, 0.56, side * 0.402, 0.878, 0.0, CHROME))
    # Thin bars over the cloth, and a comet across them with three tails
    for i in range(11):
        parts.append(b(0.69, 0.0045, 0.005, 0, 0.145 + i * 0.031, 0.289, GOLD))
    parts.append(prism(lifted(star(0.095, 0.042), 0.095), 0.018, 0.17, 0.275, 0.3, CHROME))
    parts.append(prism(lifted(star(0.055, 0.024), 0.055), 0.02, 0.17, 0.315, 0.304, CHERRY))
    for i, (reach, y) in enumerate(((-0.33, 0.425), (-0.35, 0.345), (-0.3, 0.262))):
        start = (0.105, 0.387 - i * 0.03)
        bow = [[reach + (start[0] - reach) * t / 10, y + (start[1] - y) * (t / 10) ** 2.2, 0.004 * sin(pi * t / 10)] for t in range(11)]
        parts.append(tube(bow, 0.0085 - 0.0012 * i, CHROME, 0, 0, 0.298, sides=8))
    # The keys stand on a chrome shelf over the grille, and the lit board of title strips leans back above them
    board = [[0.25, 0.58], [0.384, 0.58], [0.288, 0.872], [0.25, 0.872]]
    parts += [side_view(board, 0.8, 0, TURQUOISE), hit(0.8, 0.37, 0.14, 0, 0.51, 0.31),
              tube([[-0.4, 0, 0], [0.4, 0, 0]], 0.009, CHROME, 0, 0.874, 0.288, sides=8),
              side_view([[0.25, 0.508], [0.425, 0.508], [0.434, 0.522], [0.39, 0.58], [0.25, 0.58]], 0.8, 0, CHROME)]
    for side in (-1, 1):
        parts.append(side_view([[0.25, 0.5], [0.428, 0.5], [0.446, 0.522], [0.405, 0.59], [0.304, 0.884], [0.25, 0.89]], 0.022, side * 0.398, CHROME))
    # The coin slot and its card
    parts += [b(0.075, 0.125, 0.014, 0.305, 0.365, 0.288, CHROME, r=0.006), b(0.0045, 0.03, 0.004, 0.322, 0.44, 0.295, INK), b(0.02, 0.012, 0.008, 0.29, 0.392, 0.296, DARK)]
    # Behind the glass: rails for the records, a rail for the carriage, and a hedge of chrome rods
    parts += [b(0.8, 0.018, 0.014, 0, 0.9, -0.162, CHROME), b(0.8, 0.018, 0.014, 0, 0.9, -0.078, CHROME), b(0.8, 0.02, 0.1, 0, 0.884, -0.12, DARK),
              tube([[-0.395, 0, 0], [0.395, 0, 0]], 0.007, CHROME, 0, 0.918, 0.045, sides=8), tube([[-0.395, 0, 0], [0.395, 0, 0]], 0.007, CHROME, 0, 0.918, 0.135, sides=8)]
    for side in (-1, 1):
        parts += [b(0.02, 0.07, 0.13, side * 0.39, 0.884, 0.09, CHERRY, r=0.006), b(0.012, 0.13, 0.11, side * 0.396, 0.884, -0.12, CHROME, r=0.005)]
    return prop(parts, script=SCRIPT + "box", lods=True)


def wall_box():
    """A selector for a booth. Its pages turn on rings. The script draws them."""
    parts = [s(0.25, 0.016, 0.12, 0, 0, 0, CHROME, r=0.006), b(0.244, 0.2, 0.07, 0, 0.014, -0.012, CHROME, r=0.02),
             prism([[-0.122, 0]] + arc(0, 0, 0.122, 180, 0, 16) + [[0.122, 0]], 0.07, 0, 0.2, -0.012, CHROME),
             b(0.204, 0.186, 0.01, 0, 0.026, 0.02, DARK), prism(lifted(star(0.036, 0.015), 0.036), 0.012, 0, 0.226, 0.026, CHERRY),
             b(0.08, 0.02, 0.018, 0, 0.004, 0.056, STEEL, r=0.004)]
    for side in (-1, 1):
        parts += [tube([[side * 0.112, 0.02, 0.026], [side * 0.112, 0.21, 0.026]], 0.0055, CHROME, sides=8),
                  tube([[side * 0.05, 0.25, 0.024], [side * 0.09, 0.262, 0.024]], 0.003, CHERRY, sides=6), tube([[side * 0.05, 0.262, 0.024], [side * 0.076, 0.278, 0.024]], 0.003, CHERRY, sides=6)]
    return prop(parts, script=SCRIPT + "wall_box", lods=True)


# --- The dance floor. The feet and the partner are in the script.
FLOOR = (3.4, 3.6)


def dance_floor():
    wide, long = FLOOR
    parts = [b(wide, 0.004, long, 0, 0, 0, WALNUT)]
    size = 0.34
    across, down = 8, 9
    for i in range(across):
        for j in range(down):
            if (i + j) % 2 == 0:
                parts.append(b(size, 0.0055, size, (i - (across - 1) / 2) * size, 0, (j - (down - 1) / 2) * size, "maple"))
    for x, z, w, d in ((0, -1.665, 3.06, 0.05), (0, 1.665, 3.06, 0.05), (-1.485, 0, 0.05, 3.28), (1.485, 0, 0.05, 3.28)):
        parts.append(b(w, 0.006, d, x, 0, z, TURQUOISE))
    for x, z, w, d in ((0, -1.79, 3.4, 0.03), (0, 1.79, 3.4, 0.03), (-1.69, 0, 0.03, 3.6), (1.69, 0, 0.03, 3.6)):
        parts.append(b(w, 0.0075, d, x, 0, z, STEEL))
    return prop(parts, script=SCRIPT + "floor")


# --- The bandstand and what was left on it
def stage_outline(inset=0.0):
    """A corner stage 2.6 deep and 3.6 wide: x is out into the room, and the south end is straight for the ramp."""
    r, w, l = 0.7, 1.3 - inset, 1.8 - inset
    return [[-1.3, -1.8], [w - r, -l]] + arc(w - r, -l + r, r, -90, 0, 9) + arc(w - 0.12, l - 0.12, 0.12, 0, 90, 4) + [[-1.3, 1.8 - inset]]


def pleats(length, deep=0.035, wide=0.13, thick=0.02):
    """The edge of a hanging curtain seen from above, along x from 0."""
    n = int(length / wide * 8)
    front = [[length * i / n, deep * sin(2 * pi * i / 8)] for i in range(n + 1)]
    return front + [[x, z - thick] for x, z in front[::-1]]


def bandstand():
    # Each flute of the skirt is a strip of steel, so the front catches the light in lines.
    edge = stage_outline()[1:-1]
    parts = [lying(stage_outline(0.02), 0.13, 0, 0, 0, TURQUOISE, solid=True), lying(stage_outline(-0.01), 0.03, 0, 0.13, 0, "maple"),
             tube([[x, 0, z] for x, z in edge], 0.012, CHROME, 0, 0.14, 0, sides=8), tube([[x, 0, z] for x, z in edge], 0.009, CHERRY, 0, 0.075, 0, sides=6), tube([[x, 0, z] for x, z in edge], 0.01, CHROME, 0, 0.012, 0, sides=6),
             s(1.3, 0.008, 1.5, -0.35, 0.16, -0.85, "#8c2028 r0.95", r=0.003)] # A rug, so the drums don't walk
    # A ramp for the bass, at the south end
    parts += [prism([[-2.75, 0.0], [-1.795, 0.0], [-1.795, 0.158], [-2.75, 0.004]], 0.9, 0.79, 0, 0, "#3b3a40 r0.85", turn=[0, 90, 0], solid=True)]
    parts += [tube([[x, 0.166, 1.8], [x, 0.012, 2.75]], 0.012, CHROME, sides=6) for x in (0.34, 1.24)]
    # Footlights in chrome shells along the front
    for i in range(6):
        z = -0.95 + i * 0.42
        parts += [sph(0.08, 0.1, 0.15, 1.215, 0.14, z, CHROME, 14), sph(0.05, 0.08, 0.12, 1.18, 0.158, z, "#ffd9a0 g2.2", 10)]
    return prop(parts, merge=True, lods=True)


def backdrop():
    """Red satin round the corner behind the band, under a gold rail and a scalloped edge. Origin in the corner, on the stage."""
    satin, deep = "#a5202c r0.45", "#7d1620 r0.5"
    parts = [lying(pleats(2.5), 2.55, 0.04, 0.02, 0.09, satin)]
    west = [[z, 0.09 + x] for x, z in pleats(1.75)]
    parts.append(lying(west, 2.55, 0.05, 0.02, 0.1, satin))
    for i in range(6):
        x = 0.24 + i * 0.42
        drop = [[x - 0.21, 2.6], [x + 0.21, 2.6]] + [[x + 0.21 * cos(pi * k / 10), 2.44 - 0.17 * sin(pi * k / 10)] for k in range(11)]
        parts += [prism(drop, 0.03, 0, 0, 0.15, deep), tube([[x + 0.205 * cos(pi * k / 10), 2.44 - 0.172 * sin(pi * k / 10), 0.168] for k in range(11)], 0.011, GOLD, sides=5)]
    parts += [tube([[0.03, 2.62, 0.13], [2.58, 2.62, 0.13]], 0.022, GOLD, sides=8), tube([[0.12, 2.62, 0.05], [0.12, 2.62, 1.9]], 0.022, GOLD, sides=8), sph(0.08, 0.08, 0.08, 2.6, 2.58, 0.13, GOLD, 14), sph(0.08, 0.08, 0.08, 0.12, 2.58, 1.93, GOLD, 14)]
    # The band's comet, in chrome and turquoise
    parts += [prism(lifted(star(0.27, 0.12), 1.62), 0.03, 1.72, 0, 0.17, CHROME), prism(lifted(star(0.19, 0.085), 1.62), 0.03, 1.72, 0, 0.185, TURQUOISE)]
    for i, (low, paint) in enumerate(((1.5, CREAM), (1.36, "#f3cf6b r0.5"), (1.22, CREAM))):
        parts.append(tube([[0.28 + i * 0.08 + (1.3 - i * 0.08) * t / 10, low - 0.28 + 0.34 * (t / 10) ** 1.6, 0.17] for t in range(11)], 0.022 - i * 0.004, paint, sides=6))
    return prop(parts, merge=True, lods=True)


def niche():
    """What the Stardial stands in front of: a turquoise arch in three steps, chrome between them, and tubes of light."""
    def arch(w, h, r=0.5):
        return [[-w, 0], [w, 0], [w, h - r]] + [[w - r + r * cos(a), h - r + r * sin(a)] for a in (pi / 2 * k / 8 for k in range(1, 9))] + [[-w + r - r * sin(a), h - r + r * cos(a)] for a in (pi / 2 * k / 8 for k in range(9))]
    line = lambda w, h, z: [[x, y, z] for x, y in arch(w, h)[1:]] + [[-w, 0, z]]
    parts = [prism(arch(1.2, 2.78), 0.04, 0, 0, 0.02, CREAM), prism(arch(1.02, 2.6), 0.04, 0, 0, 0.055, TURQUOISE), prism(arch(0.82, 2.4), 0.04, 0, 0, 0.09, "#f6d9c8 r0.5")]
    parts += [tube(line(1.2, 2.78, 0.045), 0.014, CHROME, sides=6), tube(line(1.02, 2.6, 0.08), 0.014, CHROME, sides=6), tube(line(0.82, 2.4, 0.112), 0.012, CHROME, sides=6),
              tube(line(1.11, 2.69, 0.062), 0.016, "#ff6f9a g1.6", sides=6), tube(line(0.92, 2.5, 0.097), 0.013, "#ffd27a g1.5", sides=6)]
    for k in range(24): # A sunburst over the dome
        a = pi * (k + 0.5) / 24
        near, far = 0.2, (0.72 if k % 2 else 0.5)
        x, y = cos(a), sin(a)
        parts.append(tube([[near * x, 1.55 + near * y, 0.118], [min(max(far * x, -0.76), 0.76), 1.55 + far * y, 0.118]], 0.007, GOLD if k % 2 else CHROME, sides=5))
    return prop(parts, merge=True, lods=True)


def bench():
    """For the ones who came to watch. Buttoned vinyl with a chrome skirt."""
    parts = [s(1.9, 0.3, 0.46, 0, 0.1, 0.02, CREAM, r=0.02), b(1.86, 0.1, 0.42, 0, 0, 0, INK), s(1.9, 0.14, 0.5, 0, 0.36, 0.02, VINYL, r=0.06), s(1.9, 0.46, 0.14, 0, 0.44, -0.18, VINYL, r=0.06), hit(1.9, 0.9, 0.5, 0, 0, 0)]
    parts += [b(1.92, 0.014, 0.475, 0, y, 0.02, CHROME, r=0.006) for y in (0.14, 0.2, 0.26)] + [b(1.9, 0.02, 0.03, 0, 0.905, -0.18, CHROME, r=0.008)]
    for i in range(7):
        parts += [tube([[-0.81 + i * 0.27, 0.5, -0.112], [-0.81 + i * 0.27, 0.86, -0.112]], 0.005, "#8c1822 r0.4", sides=5), sph(0.024, 0.024, 0.016, -0.675 + i * 0.27 if i < 6 else 0.945, 0.68, -0.112, CHROME, 8)]
    return prop(parts, merge=True, lods=True, seats=[{"at": [x, 0.5, 0.05], "yaw": 0, "size": [0.6, 0.9, 0.5]} for x in (-0.63, 0, 0.63)])


def dado(long):
    """Tiles and a red rail to lean on, as in the dining room. Along x, its back at z 0."""
    parts = [b(long, 0.86, 0.02, 0, 0.08, 0.01, "#2f918a r0.3"), b(long, 0.08, 0.03, 0, 0, 0.015, INK), b(long, 0.05, 0.035, 0, 0.94, 0.0175, CHERRY, r=0.012), b(long, 0.012, 0.04, 0, 0.928, 0.02, CHROME), b(long, 0.012, 0.04, 0, 0.99, 0.02, CHROME)]
    n = round(long / 0.3)
    parts += [b(0.006, 0.84, 0.004, long * (i / n - 0.5), 0.085, 0.0205, "#1f6f69 r0.5") for i in range(1, n)] + [b(long, 0.006, 0.004, 0, y, 0.0205, "#1f6f69 r0.5") for y in (0.365, 0.645)]
    return prop(parts, merge=True)


DADOS = [(10.17, 12.29, "n"), (-14.87, -13.62, "e"), (-12.38, -8.62, "e"), (-7.38, -3.12, "e"), (9.5, 12.29, "s"), (5.13, 6.9, "s")]


def discs():
    """The Stardial's best sellers, too big to play."""
    parts = []
    for i, paint in enumerate(("#c4202b r0.4", "#28406e r0.4", "#e0662a r0.4", "#1f6b52 r0.4", "#5a2a4c r0.4")):
        x, y = (i - 2) * 0.56, 0.3 + 0.09 * cos(pi * (i - 2) / 4)
        parts += [cyl(0.5, 0.012, x, y - 0.006, 0.02, "#151417 r0.18", turn=[90, 0, 0]), cyl(0.24, 0.004, x, y - 0.002, 0.028, paint, turn=[90, 0, 0]), cyl(0.09, 0.004, x, y - 0.002, 0.0295, "#efe4cb r0.5", turn=[90, 0, 0])]
        parts += [tube([[x + q * cos(2 * pi * k / 40), y + q * sin(2 * pi * k / 40), 0.0262] for k in range(41)], 0.0022, "#3c3a42 r0.25", sides=4) for q in (0.145, 0.175, 0.205, 0.235)]
    return prop(parts, merge=True, lods=True)


def saucer():
    """A flying saucer of a lamp. It hangs with its origin at the ceiling."""
    return prop([cyl(0.12, 0.03, 0, -0.03, 0, CHROME), cyl(0.02, 0.22, 0, -0.25, 0, CHROME),
                 lathe([[0.001, 0.0], [0.13, 0.006], [0.25, 0.04], [0.29, 0.075], [0.001, 0.08]], 0, -0.37, 0, "#fff0d2 g1.25", 36),
                 lathe([[0.27, 0.0], [0.37, 0.0], [0.385, 0.012], [0.37, 0.024], [0.27, 0.024]], 0, -0.3, 0, CHROME, 40),
                 lathe([[0.27, 0.0], [0.3, 0.0], [0.2, 0.06], [0.08, 0.1], [0.001, 0.105]], 0, -0.28, 0, TURQUOISE, 36),
                 *[sph(0.035, 0.035, 0.035, 0.335 * cos(a), -0.318, 0.335 * sin(a), ("#ff8fae g1.4", "#ffd27a g1.4")[k % 2], 8) for k, a in enumerate(2 * pi * i / 10 for i in range(10))]], merge=True, lods=True)


def shell(kind, dia, high, x, y, z, turn=None):
    """A drum with its hoops, heads and lugs."""
    parts = [cyl(dia, high, x, y, z, kind, turn=turn), cyl(dia + 0.022, 0.018, x, y + 0.004, z, CHROME, turn=turn), cyl(dia + 0.022, 0.018, x, y + high - 0.022, z, CHROME, turn=turn),
             cyl(dia - 0.012, 0.004, x, y + high - 0.003, z, "#ece6d8 r0.7", turn=turn)]
    for k in range(6):
        a = 2 * pi * k / 6 + 0.3
        parts.append(b(0.014, high * 0.45, 0.014, x + (dia / 2 + 0.006) * cos(a), y + high * 0.27, z + (dia / 2 + 0.006) * sin(a), CHROME))
    return parts


def legs(x, z, y, spread, turn=0.0):
    return [tube([[0, y, 0], [spread * cos(turn + 2 * pi * k / 3), 0.01, spread * sin(turn + 2 * pi * k / 3)]], 0.008, CHROME, x, 0, z, sides=6) for k in range(3)]


def drums():
    """The drummer sits at -Z and looks at +Z."""
    skin, hoop = "#3fb5ac r0.22 m0.35", "#c4202b r0.25"
    parts = [hit(1.3, 0.75, 0.9, 0, 0, 0)]
    parts += [cyl(0.56, 0.36, 0, 0.1, 0.05, skin, turn=[90, 0, 0]), cyl(0.59, 0.03, 0, 0.265, 0.235, hoop, turn=[90, 0, 0]), cyl(0.59, 0.03, 0, 0.265, -0.135, hoop, turn=[90, 0, 0]),
              cyl(0.545, 0.004, 0, 0.278, 0.248, "#f1e7d0 r0.6", turn=[90, 0, 0]), cyl(0.545, 0.004, 0, 0.278, -0.148, "#f1e7d0 r0.6", turn=[90, 0, 0])]
    for k in range(8):
        a = 2 * pi * k / 8
        parts.append(tube([[0.29 * cos(a), 0.29 * sin(a), -0.13], [0.29 * cos(a), 0.29 * sin(a), 0.22]], 0.005, CHROME, 0, 0.28, 0, sides=6))
    parts += [tube([[side * 0.26, 0.22, 0.18], [side * 0.4, 0.01, 0.28]], 0.008, CHROME, sides=6) for side in (-1, 1)]
    parts += shell(skin, 0.36, 0.14, 0.34, 0.5, -0.34) + [cyl(0.02, 0.4, 0.34, 0.1, -0.34, CHROME)] + legs(0.34, -0.34, 0.2, 0.24)
    parts += shell(skin, 0.33, 0.22, 0.1, 0.62, 0.02) + [cyl(0.02, 0.1, 0.1, 0.54, 0.02, CHROME)]
    parts += shell(skin, 0.41, 0.4, -0.5, 0.2, -0.32) + [tube([[0.2 * cos(a), 0.4, 0.2 * sin(a)], [0.24 * cos(a), 0.01, 0.24 * sin(a)]], 0.008, CHROME, -0.5, 0, -0.32, sides=6) for a in (0.4, 2.5, 4.6)]
    parts += [cyl(0.018, 0.84, 0.68, 0.02, -0.12, CHROME)] + legs(0.68, -0.12, 0.24, 0.26, 0.5)
    parts += [cyl(0.02, 0.72, -0.46, 0.02, 0.12, CHROME), tube([[-0.46, 0.72, 0.12], [-0.4, 1.04, 0.1]], 0.007, CHROME, sides=6)] + legs(-0.46, 0.12, 0.24, 0.27, 1.6)
    parts += [cyl(0.34, 0.07, 0, 0.47, -0.74, VINYL, solid=True), cyl(0.352, 0.014, 0, 0.462, -0.74, CHROME), cyl(0.035, 0.36, 0, 0.11, -0.74, CHROME)] + legs(0, -0.74, 0.2, 0.22, 0.3)
    return prop(parts, script=SCRIPT + "drums", lods=True)


def upright_bass():
    """Standing in its frame, face to +Z. Strings and script on top."""
    half = [[0.0, 0.0], [0.16, 0.01], [0.29, 0.09], [0.335, 0.24], [0.3, 0.38], [0.215, 0.49], [0.2, 0.58], [0.245, 0.68], [0.26, 0.79], [0.22, 0.91], [0.12, 1.0], [0.045, 1.06]]
    half = smooth(half, 3, False)
    outline = half + [[-x, y] for x, y in half[::-1][:-1]]
    grown = [[x * 1.03, (y - 0.5) * 1.02 + 0.5] for x, y in outline]
    parts = [hit(0.7, 1.9, 0.36, 0, 0, 0), prism(outline, 0.17, 0, 0.16, 0, AMBER_WOOD), prism(grown, 0.014, 0, 0.16, 0.088, SPRUCE), prism(grown, 0.012, 0, 0.16, -0.088, AMBER_WOOD),
             prism([[x * 0.86, (y - 0.5) * 0.9 + 0.5] for x, y in outline], 0.022, 0, 0.16, 0.096, "#c4803f r0.25"),
             cyl(0.014, 0.16, 0, 0.0, 0, STEEL), b(0.05, 0.78, 0.045, 0, 1.2, 0.05, AMBER_WOOD, r=0.015), b(0.052, 0.96, 0.014, 0, 0.98, 0.112, INK, r=0.005),
             b(0.07, 0.2, 0.05, 0, 1.92, 0.035, AMBER_WOOD, r=0.02), sph(0.07, 0.07, 0.08, 0, 2.1, 0.02, AMBER_WOOD, 14),
             b(0.13, 0.13, 0.018, 0, 0.56, 0.125, "#d9b27a r0.6", r=0.006), prism([[-0.022, 0.29], [0.022, 0.29], [0.045, 0.03], [0.02, 0], [-0.02, 0], [-0.045, 0.03]], 0.014, 0, 0.21, 0.118, INK)]
    for side in (-1, 1): # f-holes, tuning pegs, and arms of the stand
        parts += [tube([[side * 0.128, 0.79, 0.1085], [side * 0.112, 0.775, 0.1085], [side * 0.115, 0.7, 0.1085], [side * 0.142, 0.63, 0.1085], [side * 0.143, 0.555, 0.1085], [side * 0.124, 0.545, 0.1085]], 0.006, INK, sides=6),
                  *[cyl(0.024, 0.05, side * 0.055, y, 0.03, GOLD, turn=[0, 0, 90]) for y in (1.96, 2.03)],
                  tube([[side * 0.36, 0.5, 0.13], [side * 0.37, 0.5, -0.13], [side * 0.1, 0.42, -0.2], [side * 0.3, 0.012, -0.3]], 0.01, "#2a2a2e r0.5 m0.6", sides=6)]
    parts.append(tube([[-0.3, 0.012, -0.3], [0.3, 0.012, -0.3]], 0.01, "#2a2a2e r0.5 m0.6", sides=6))
    for i in range(4):
        x = (i - 1.5) * 0.017
        parts.append(tube([[x * 0.8, 0.49, 0.128], [x * 1.25, 0.69, 0.152], [x * 0.75, 1.93, 0.124]], 0.0018 + 0.0004 * (3 - i), "#b8b4aa r0.35 m1", sides=5))
    return prop(parts, script=SCRIPT + "bass", lods=True)


def guitar_and_amplifier():
    """A cherry hollow-body on a stand, and the box it talks through."""
    half = smooth([[0.0, 0.0], [0.11, 0.012], [0.185, 0.08], [0.2, 0.17], [0.165, 0.255], [0.12, 0.3], [0.125, 0.35], [0.142, 0.41], [0.12, 0.47], [0.05, 0.5], [0.0, 0.5]], 3, False)
    left = [[-x, y] for x, y in half[::-1][:-1]]
    # A cutaway for the high notes
    right = [p for p in half if p[1] < 0.4] + [[0.13, 0.425], [0.145, 0.46], [0.13, 0.468], [0.075, 0.425], [0.04, 0.42], [0.03, 0.5]]
    outline = right + left
    grown = lambda s: [[x * s, (y - 0.25) * s + 0.25] for x, y in outline]
    lean = [-14, 0, 0]
    gx, gy, gz = 0.36, 0.2, 0.2
    slope = math.radians(-14)

    def on(x, y, z): # A place on the leaning guitar: y up its body, z out of its face
        return [gx + x, gy + y * cos(slope) - z * sin(slope), gz + y * sin(slope) + z * cos(slope)]

    def lay(shape, y, z): # Turned about its own middle, so work out where its underside goes
        high = shape["size"][1]
        x0 = shape["at"][0]
        mx, my, mz = on(x0, y + high / 2, z)
        shape["at"] = [rn(mx), rn(my - high / 2), rn(mz)]
        shape["turn"] = lean
        return shape

    parts = [hit(0.62, 0.62, 0.34, -0.26, 0, -0.06), hit(0.3, 0.8, 0.2, gx, 0.1, gz - 0.06),
             lay(prism(outline, 0.07, 0, 0, 0, CHERRY), 0, 0), lay(prism(grown(1.02), 0.01, 0, 0, 0, "#f1e7d0 r0.3"), -0.005, 0.032), lay(prism(grown(0.985), 0.012, 0, 0, 0, "#d23a22 r0.16"), 0.004, 0.035),
             lay(prism([[-0.02, 0], [0.07, 0.02], [0.105, 0.11], [0.08, 0.2], [0.03, 0.24], [0.02, 0.1]], 0.006, 0, 0, 0, CREAM), 0.15, 0.047),
             lay(b(0.042, 0.62, 0.022, 0, 0, 0, "#c98d4e r0.35", r=0.008), 0.42, 0.036), lay(b(0.044, 0.7, 0.008, 0, 0, 0, "#2a1712 r0.45"), 0.34, 0.052),
             lay(prism([[-0.03, 0], [0.03, 0], [0.042, 0.13], [0.012, 0.17], [-0.036, 0.15]], 0.016, 0, 0, 0, CHERRY), 1.03, 0.032),
             *[lay(b(0.085, 0.034, 0.014, 0, 0, 0, CHROME, r=0.005), y, 0.05) for y in (0.17, 0.33)], lay(b(0.1, 0.014, 0.02, 0, 0, 0, CHROME, r=0.004), 0.105, 0.052),
             lay(prism([[-0.04, 0.1], [0.04, 0.1], [0.012, 0], [-0.012, 0]], 0.006, 0, 0, 0, GOLD), 0.0, 0.05)]
    for k in range(4): # Dots up the neck
        parts.append(lay(b(0.03 if k % 2 else 0.02, 0.012, 0.002, 0, 0, 0, CREAM), 0.55 + 0.13 * k, 0.057))
    for i in range(6):
        x = (i - 2.5) * 0.0068
        parts.append(tube([on(x * 1.35, 0.1, 0.066), on(x, 1.04, 0.058)], 0.001, "#d8d8d4 r0.3 m1", sides=4))
    for side in (-1, 1):
        parts += [tube([on(side * 0.06, 0.03, 0.06), on(side * 0.07, 0.02, -0.05), [gx + side * 0.05, 0.14, gz - 0.12], [gx + side * 0.16, 0.012, gz + 0.12]], 0.007, "#2a2a2e r0.5 m0.6", sides=6),
                  *[lay(b(0.02, 0.012, 0.012, side * 0.05, 0, 0, CREAM, r=0.004), 1.06 + 0.035 * k, 0.03) for k in range(3)]]
    parts.append(tube([[gx, 0.14, gz - 0.12], [gx, 0.012, gz - 0.3]], 0.008, "#2a2a2e r0.5 m0.6", sides=6))
    # The amplifier: cream and turquoise, with a comet on its cloth
    ax, az = -0.26, -0.06
    parts += [b(0.6, 0.5, 0.27, ax, 0.05, az, "#efe4cb r0.75", r=0.03), b(0.61, 0.13, 0.28, ax, 0.425, az, "#3fb5ac r0.7", r=0.03), b(0.5, 0.31, 0.01, ax, 0.09, az + 0.133, "#6b4a2a r0.95"),
              *[tube([[-0.25, y, 0], [0.25, y, 0]], 0.005, CHROME, ax, 0, az + 0.14, sides=6) for y in (0.088, 0.402)], *[tube([[x, 0.088, 0], [x, 0.402, 0]], 0.005, CHROME, ax, 0, az + 0.14, sides=6) for x in (-0.25, 0.25)],
              tube([[-0.09, 0, 0], [-0.08, 0.03, 0], [0.08, 0.03, 0], [0.09, 0, 0]], 0.009, "#7a4a28 r0.6", ax, 0.555, az, sides=6),
              prism(lifted(star(0.045, 0.02), 0.045), 0.008, ax + 0.16, 0.13, az + 0.142, CHROME), tube([[-0.18, 0.02, 0], [0.12, 0.0, 0]], 0.003, CHROME, ax, 0.178, az + 0.143, sides=5), tube([[-0.14, 0.0, 0], [0.12, 0.0, 0]], 0.003, CHROME, ax, 0.165, az + 0.143, sides=5),
              *[cyl(0.03, 0.018, ax - 0.2 + 0.08 * k, 0.482, az + 0.146, CREAM, turn=[90, 0, 0]) for k in range(5)], *[cyl(0.035, 0.05, ax + x, 0, az + z, INK) for x in (-0.24, 0.24) for z in (-0.09, 0.09)],
              tube([on(0.13, 0.06, 0.02), [gx + 0.2, 0.05, gz + 0.12], [gx + 0.05, 0.01, gz + 0.26], [ax + 0.4, 0.01, az + 0.32], [ax + 0.24, 0.05, az + 0.2], [ax + 0.2, 0.49, az + 0.15]], 0.005, INK, sides=6)]
    return prop(parts, script=SCRIPT + "guitar", lods=True)


def microphone():
    return prop([lathe([[0.001, 0], [0.15, 0], [0.156, 0.008], [0.15, 0.02], [0.05, 0.036], [0.022, 0.05], [0.018, 0.075], [0.001, 0.075]], 0, 0, 0, CHROME, solid=True), cyl(0.022, 0.85, 0, 0.07, 0, CHROME),
                 cyl(0.034, 0.05, 0, 0.9, 0, STEEL), cyl(0.015, 0.5, 0, 0.93, 0, CHROME), hit(0.05, 1.4, 0.05, 0, 0, 0)], script=SCRIPT + "mic")


def band_desk():
    """A music stand with the band's comet on it, as every combo had."""
    front = [[-0.24, 0.0], [0.24, 0.0], [0.27, 0.56], [0.0, 0.62], [-0.27, 0.56]]
    return prop([prism(front, 0.018, 0, 0.02, 0.12, CREAM, solid=True), prism([[x * 1.02, y * 1.02] for x, y in front], 0.012, 0, 0.014, 0.108, CHERRY),
                 prism(lifted(star(0.11, 0.05), 0.11), 0.012, 0.03, 0.22, 0.134, TURQUOISE), *[tube([[-0.18, y - 0.02, 0], [-0.03, y, 0]], 0.006, CHERRY, 0, 0, 0.134, sides=6) for y in (0.29, 0.325, 0.36)],
                 *[b(0.014, 0.54, 0.24, side * 0.235, 0.02, 0.0, CREAM) for side in (-1, 1)], b(0.5, 0.014, 0.3, 0, 0.6, 0.02, CREAM, turn=[18, 0, 0]), b(0.36, 0.003, 0.24, 0, 0.635, 0.025, "#f4efe0 r0.9", turn=[18, 0, 0])])


# --- Furniture
def table():
    return prop([cyl(0.7, 0.026, 0, 0.72, 0, FORMICA, solid=True), lathe([[0.33, 0.0], [0.35, 0.0], [0.358, 0.008], [0.35, 0.013], [0.358, 0.018], [0.35, 0.026], [0.358, 0.034], [0.352, 0.039], [0.34, 0.039]], 0, 0.708, 0, CHROME, 36),
                 lathe([[0.001, 0], [0.24, 0], [0.25, 0.012], [0.22, 0.03], [0.07, 0.06], [0.035, 0.1], [0.032, 0.68], [0.11, 0.708], [0.001, 0.708]], 0, 0, 0, CHROME, solid=True), hit(0.68, 0.05, 0.68, 0, 0.7, 0),
                 *[prism(lifted(star(0.03, 0.012, 4), 0.03), 0.0015, 0.2 * cos(a), 0.7475 - 0.03 + 0.0, 0.2 * sin(a), (TURQUOISE, CHERRY, GOLD)[k % 3], turn=[90, 0, k * 40]) for k, a in enumerate(2 * pi * i / 7 for i in range(7))]], lods=True)


def chair():
    """Bent steel and cherry vinyl. Faces +Z."""
    parts = [b(0.4, 0.055, 0.4, 0, 0.43, 0, VINYL, r=0.026), b(0.412, 0.014, 0.412, 0, 0.424, 0, CHROME, r=0.006), hit(0.4, 0.47, 0.4, 0, 0, 0), hit(0.4, 0.4, 0.05, 0, 0.48, -0.2),
             b(0.36, 0.22, 0.04, 0, 0.62, -0.215, VINYL, r=0.019, turn=[-8, 0, 0]), b(0.3, 0.02, 0.046, 0, 0.72, -0.219, CREAM, r=0.008, turn=[-8, 0, 0])]
    for side in (-1, 1):
        parts += [tube(smooth([[side * 0.18, 0.012, -0.22], [side * 0.178, 0.42, -0.19], [side * 0.176, 0.7, -0.215], [side * 0.14, 0.86, -0.245], [side * 0.0, 0.875, -0.25]], 4, False), 0.011, CHROME, sides=8),
                  tube([[side * 0.185, 0.012, 0.19], [side * 0.175, 0.42, 0.16]], 0.011, CHROME, sides=8), cyl(0.03, 0.015, side * 0.18, 0, -0.22, INK), cyl(0.03, 0.015, side * 0.185, 0, 0.19, INK)]
    return prop(parts, seats=[{"at": [0, 0.485, 0.0], "yaw": 0, "size": [0.42, 0.5, 0.42]}], lods=True)


def record_counter():
    """45s, three rows of them. The script draws the sleeves."""
    parts = [b(2.5, 0.08, 0.44, 0, 0, -0.02, INK, solid=True), s(2.6, 0.74, 0.52, 0, 0.08, 0, CREAM, r=0.03), b(2.62, 0.03, 0.54, 0, 0.82, 0, CHROME, r=0.012), b(2.56, 0.012, 0.48, 0, 0.848, 0, FORMICA, r=0.005)]
    for y, paint in ((0.3, CHROME), (0.36, CHERRY), (0.42, CHROME)):
        parts.append(b(2.61, 0.018, 0.53, 0, y, 0, paint, r=0.007))
    for i in range(3): # Bins, open at the top, lower in front
        x = -0.84 + 0.42 * i
        parts += [b(0.4, 0.02, 0.36, x, 0.86, 0.02, WALNUT), b(0.4, 0.16, 0.014, x, 0.86, -0.155, WALNUT), b(0.4, 0.07, 0.014, x, 0.86, 0.195, WALNUT)]
    for i in range(4):
        parts.append(side_view([[-0.162, 0.86], [0.2, 0.86], [0.2, 0.93], [-0.162, 1.03]], 0.012, -1.045 + 0.42 * i, WALNUT))
    parts += [hit(1.27, 0.12, 0.38, -0.42, 0.86, 0.02), b(1.27, 0.012, 0.012, -0.42, 0.926, 0.196, CHROME)]
    return prop(parts, script=SCRIPT + "bins")


def portable_player():
    """A case that is a record player when you open it. The turntable is in the script."""
    return prop([s(0.36, 0.13, 0.32, 0, 0, 0, "#3fb5ac r0.75", r=0.02), b(0.365, 0.012, 0.325, 0, 0.06, 0, CREAM, r=0.005), b(0.33, 0.006, 0.29, 0, 0.128, 0, CREAM, r=0.002),
                 b(0.36, 0.32, 0.07, 0, 0.13, -0.19, "#3fb5ac r0.75", r=0.02, turn=[-12, 0, 0]), b(0.31, 0.27, 0.01, 0, 0.155, -0.15, "#efe4cb r0.95", turn=[-12, 0, 0]),
                 b(0.2, 0.065, 0.006, 0, 0.03, 0.161, "#a98a4a r0.9"), *[b(0.2, 0.004, 0.004, 0, 0.036 + 0.012 * k, 0.166, GOLD) for k in range(5)], *[b(0.03, 0.03, 0.012, x, 0.05, 0.163, CHROME, r=0.004) for x in (-0.14, 0.14)]], script=SCRIPT + "player")


def hat_rack():
    parts = [lathe([[0.001, 0], [0.2, 0], [0.205, 0.015], [0.1, 0.04], [0.03, 0.08], [0.02, 0.12], [0.001, 0.12]], 0, 0, 0, CHROME, solid=True), cyl(0.034, 1.62, 0, 0.1, 0, CHROME), hit(0.12, 1.7, 0.12, 0, 0, 0), sph(0.07, 0.07, 0.07, 0, 1.71, 0, CHERRY)]
    for k in range(6): # Arms with colored balls, like a model of something small
        a = 2 * pi * k / 6
        y = 1.62 if k % 2 == 0 else 1.44
        parts += [tube([[0, y - 0.06, 0], [0.12 * cos(a), y - 0.02, 0.12 * sin(a)], [0.2 * cos(a), y + 0.05, 0.2 * sin(a)]], 0.007, CHROME, sides=6),
                  sph(0.045, 0.045, 0.045, 0.2 * cos(a), y + 0.035, 0.2 * sin(a), (TURQUOISE, CHERRY, BUTTER)[k % 3], 12)]
    return prop(parts, script=SCRIPT + "hats")


def chalkboard():
    return prop([b(1.5, 0.95, 0.02, 0, 0, 0, "#22332d r0.95"), *[b(w, h, 0.045, x, y, 0.008, WALNUT, r=0.01) for w, h, x, y in ((1.6, 0.06, 0, -0.05), (1.6, 0.06, 0, 0.94), (0.06, 1.0, -0.77, -0.03), (0.06, 1.0, 0.77, -0.03))],
                 b(1.2, 0.014, 0.08, 0, -0.045, 0.05, WALNUT), *[b(0.012, 0.012, 0.07, x, -0.031, 0.05, c, r=0.004, turn=[0, 80, 0]) for x, c in ((-0.3, WHITE), (-0.2, "#e8c95a r0.9"), (0.1, "#ef9ab0 r0.9"))], b(0.12, 0.035, 0.05, 0.4, -0.031, 0.05, "#5a4a3a r0.95", r=0.008)],
                script=SCRIPT + "requests", merge=True)


def photographs():
    """Five frames. The pictures and the captions are in the script."""
    parts = []
    for i in range(5):
        x = (i - 2) * 0.66
        parts += [b(0.58, 0.46, 0.022, x, 0, 0, "#2a1c14 r0.4", r=0.008), b(0.55, 0.43, 0.004, x, 0.015, 0.0115, GOLD), b(0.53, 0.41, 0.004, x, 0.025, 0.013, "#f4efe2 r0.9")]
    return prop(parts, script=SCRIPT + "photos")


# --- Tonight's hop
def streamers():
    """Crepe paper from the middle of the ceiling to the walls, twisted, with stars on threads. The origin is on the floor."""
    parts, paints = [], ("#c4202b r0.95", "#3fb5ac r0.95", "#f1e7d0 r0.95", "#f3cf6b r0.95")
    ends = [(-3.55, -4.6), (-1.4, -5.3), (1.0, -5.3), (3.05, -4.4), (3.1, -1.6), (3.1, 1.4), (3.1, 4.4), (1.6, 6.5), (-3.55, 5.0), (-4.05, 2.6), (-4.05, -1.4)]
    for k, (x, z) in enumerate(ends):
        far = math.hypot(x, z)
        line = []
        for i in range(17):
            t = i / 16
            line.append([x * t + 0.02 * cos(i * 1.9) * z / far, 3.12 - 0.42 * 4 * t * (1 - t) * min(far / 5, 1), z * t - 0.02 * cos(i * 1.9) * x / far])
        parts.append(tube(line, 0.018, paints[k % 4], sides=4))
        parts.append(tube([[p[0] + 0.012, p[1] - 0.02 * abs(sin(i * 0.95)), p[2] + 0.012] for i, p in enumerate(line)], 0.013, paints[(k + 1) % 4], sides=4))
    spots = [(-2.6, -2.2, 2.42), (-1.5, 1.7, 2.5), (1.6, -2.9, 2.45), (2.3, 2.6, 2.52), (-3.0, 3.6, 2.4), (0.3, 3.4, 2.46), (0.4, -3.9, 2.5), (-1.9, -4.0, 2.36), (2.5, -0.4, 2.44), (-3.4, 0.6, 2.5), (1.1, 1.5, 2.6), (-0.9, -1.8, 2.58), (0.2, 5.4, 2.4), (-2.0, 5.6, 2.52)]
    for k, (x, z, y) in enumerate(spots):
        size = (0.13, 0.09, 0.11)[k % 3]
        parts += [prism(lifted(star(size, size * 0.42), size), 0.012, x, y - size, z, (GOLD, "#dfe3e6 r0.35 m0.9", "#c4202b r0.7", "#3fb5ac r0.7")[k % 4], turn=[0, k * 47, 0]), b(0.002, 3.16 - y - size * 0.9, 0.002, x, y + size * 0.9, z, "#d8d4c8 r0.9")]
    return prop(parts, merge=True)


def banner():
    """HOP TONIGHT, a letter to a card, on a string. The words are in the script."""
    line = [[x, 0.34 - 0.16 * (1 - (x / 1.6) ** 2), 0] for x in [-1.6 + 0.2 * i for i in range(17)]]
    return prop([tube(line, 0.004, WHITE, sides=5)], script=SCRIPT + "banner", merge=True)


def ceiling_speaker():
    return prop([lathe([[0.001, 0.0], [0.13, 0.0], [0.15, 0.012], [0.15, 0.03], [0.001, 0.03]], 0, 0, 0, STEEL), *[lathe([[r, 0], [r + 0.004, -0.004], [r + 0.008, 0]], 0, 0.002, 0, DARK, 20) for r in (0.03, 0.055, 0.08, 0.105)]])


def shoe_shelf():
    """Where you leave your street shoes, so the floor stays good."""
    parts = [s(1.0, 0.03, 0.26, 0, y, 0, WALNUT, r=0.008) for y in (0.1, 0.4)] + [s(0.03, 0.46, 0.26, x, 0, 0, WALNUT, r=0.008) for x in (-0.5, 0.5)]
    for k, (x, y, paint, sole) in enumerate(((-0.34, 0.13, "#3a2418 r0.4", INK), (-0.02, 0.13, "#17191d r0.3", "#efe4cb r0.8"), (0.3, 0.13, "#7a2430 r0.35", INK), (-0.3, 0.43, "#e8e0cc r0.6", "#b8452f r0.7"), (0.12, 0.43, "#28406e r0.6", WHITE))):
        for side in (-1, 1):
            sx = x + side * 0.052
            parts += [b(0.076, 0.016, 0.23, sx, y, 0.0, sole, r=0.007), sph(0.078, 0.07, 0.13, sx, y + 0.008, 0.055, paint, 12), b(0.068, 0.062, 0.11, sx, y + 0.012, -0.055, paint, r=0.024), b(0.05, 0.004, 0.07, sx, y + 0.072, -0.058, INK, r=0.0015)]
    return prop(parts, merge=True, lods=True)


wprops(apart=True, name="diner_juke", props={
    "diner_juke_box": jukebox(), "diner_juke_wall_box": wall_box(), "diner_juke_floor": dance_floor(), "diner_juke_stage": bandstand(), "diner_juke_drums": drums(),
    "diner_juke_bass": upright_bass(), "diner_juke_guitar": guitar_and_amplifier(), "diner_juke_mic": microphone(), "diner_juke_desk": band_desk(), "diner_juke_table": table(), "diner_juke_chair": chair(),
    "diner_juke_bins": record_counter(), "diner_juke_player": portable_player(), "diner_juke_hats": hat_rack(), "diner_juke_requests": chalkboard(), "diner_juke_photos": photographs(),
    "diner_juke_streamers": streamers(), "diner_juke_banner": banner(), "diner_juke_ball": prop([cyl(0.09, 0.02, 0, 0.58, 0, CHROME), cyl(0.012, 0.22, 0, 0.37, 0, CHROME)], script=SCRIPT + "ball"),
    "diner_juke_backdrop": backdrop(), "diner_juke_niche": niche(), "diner_juke_bench": bench(), "diner_juke_saucer": saucer(), "diner_juke_discs": discs(), **{f"diner_juke_dado_{i + 1}": dado(z - a) for i, (a, z, _) in enumerate(DADOS)},
    "diner_juke_speaker": ceiling_speaker(), "diner_juke_shoes": shoe_shelf(),
})

BOOTHS = [4.79 + 1.65 * i + 0.825 for i in range(6)] # diner_counter.py's tables
STAGE = 0.16
SAUCERS = [(7.0, -5.2), (11.0, -6.6), (6.9, -9.0), (11.2, -12.4)]
PROPS = [
    P("juke_box", "diner_juke_box", 8.95, -14.4),
    *[P(f"juke_wall_box_{i + 1}", "diner_juke_wall_box", 5.27, z, 90, 0.77) for i, z in enumerate(BOOTHS)],
    P("juke_wall_box_7", "diner_juke_wall_box", 9.36, 7.54, 270, 0.95), P("juke_wall_box_8", "diner_juke_wall_box", 9.36, 10.75, 270, 0.95),
    P("juke_floor", "diner_juke_floor", 9.2, -9.7),
    P("juke_stage", "diner_juke_stage", 6.36, -13.06), P("juke_backdrop", "diner_juke_backdrop", 5.16, -14.86, y=STAGE), P("juke_niche", "diner_juke_niche", 8.95, -14.875), P("juke_bench", "diner_juke_bench", 11.25, -14.6),
    P("juke_drums", "diner_juke_drums", 5.98, -13.95, 58, STAGE), P("juke_bass", "diner_juke_bass", 5.68, -12.6, 78, STAGE), P("juke_guitar", "diner_juke_guitar", 5.72, -11.72, 100, STAGE),
    P("juke_mic", "diner_juke_mic", 7.15, -13.05, 90, STAGE), P("juke_desk_1", "diner_juke_desk", 7.12, -14.1, 75, STAGE), P("juke_desk_2", "diner_juke_desk", 7.2, -12.2, 100, STAGE),
    P("juke_discs", "diner_juke_discs", 12.285, -10.5, 270, 1.75),
    *[P(f"juke_dado_{i + 1}", f"diner_juke_dado_{i + 1}", *{"n": ((a + z) / 2, -14.88, 0), "e": (12.3, (a + z) / 2, 270), "s": ((a + z) / 2, -3.1, 180)}[side]) for i, (a, z, side) in enumerate(DADOS)],
    *[P(f"juke_saucer_{i + 1}", "diner_juke_saucer", x, z, y=3.19) for i, (x, z) in enumerate(SAUCERS)],
    # Three tables for whoever waits for a booth, in the north of the dining room
    *[P(f"juke_dining_table_{i + 1}", "diner_juke_table", x, z) for i, (x, z) in enumerate(((6.35, -1.0), (11.1, -.75), (6.35, 1.35)))],
    *[P(f"juke_dining_chair_{i + 1}", "diner_juke_chair", x, z, yaw) for i, (x, z, yaw) in enumerate(((6.4, -1.7, 4), (5.68, -.95, 94), (6.3, -.3, 178), (11.1, -1.45, -5), (11.15, -.05, 186), (10.4, -.8, 86), (6.3, .65, -3), (6.4, 2.05, 175)))],
    P("juke_table_1", "diner_juke_table", 6.0, -9.45), P("juke_table_2", "diner_juke_table", 6.0, -7.35), P("juke_table_3", "diner_juke_table", 11.35, -5.0),
    *[P(f"juke_chair_{i + 1}", "diner_juke_chair", x, z, yaw) for i, (x, z, yaw) in enumerate(((5.95, -10.12, 5), (6.66, -9.3, 262), (6.0, -8.02, -4), (6.0, -6.68, 176), (11.35, -5.68, 6), (11.32, -4.33, 184), (10.68, -5.02, 82)))],
    P("juke_bins", "diner_juke_bins", 12.05, -10.5, 270), P("juke_player", "diner_juke_player", 12.03, -9.72, 262, 0.86),
    P("juke_hats", "diner_juke_hats", 5.42, -3.42), P("juke_requests", "diner_juke_requests", 10.9, -3.115, 180, 1.12), P("juke_photos", "diner_juke_photos", 12.285, -5.3, 270, 1.42),
    P("juke_shoes", "diner_juke_shoes", 6.05, -3.24, 180),
    P("juke_streamers", "diner_juke_streamers", 9.2, -9.7), P("juke_ball", "diner_juke_ball", 9.2, -9.7, y=2.6), P("juke_banner", "diner_juke_banner", 6.6, -13.0, 90, 2.42),
    *[P(f"juke_speaker_{i + 1}", "diner_juke_speaker", 7.6, z, y=3.17) for i, z in enumerate((1.4, 6.4, 11.4))],
]
LIGHTS = [
    *[glow(f"juke_saucer_glow_{i + 1}", x, z, 2.55, 1.0, 5.5, WARM) for i, (x, z) in enumerate(SAUCERS)],
    glow("juke_box_glow", 8.95, -13.5, 1.7, 0.9, 3.4, PINK), glow("juke_niche_glow", 8.95, -14.6, 2.7, 0.8, 2.6, PINK), glow("juke_stage_glow", 6.9, -13.2, 2.6, 1.3, 4.0, WARM),
    glow("juke_foot_glow", 7.3, -13.0, 0.6, 0.5, 2.4, "#ffc890"), glow("juke_bins_glow", 11.4, -10.5, 2.2, 0.7, 3.2, WARM), glow("juke_photos_glow", 11.5, -5.2, 2.4, 0.6, 3.2, WARM),
]
VIEWS = [
    view("juke_room", 8.2, -3.3, 2, -8), view("juke_box", 8.95, -12.6, 0, -14), view("juke_works", 9.2, -13.5, 14, -22, y=1.5), view("juke_use", 8.95, -13, 0, station="Generated/Props/JukeBox/Station", use=True),
    view("juke_stage", 8.9, -12.0, 68, -14), view("juke_floor", 10.7, -6.9, 32, -28), view("juke_dance", 9.2, -8.7, 0, station="Generated/Props/JukeFloor/Station", use=True),
    view("juke_bins", 10.4, -10.4, 268, -24), view("juke_bins_use", 10.4, -10.4, 268, station="Generated/Props/JukeBins/Station", use=True), view("juke_photos", 9.6, -6.6, 250, -6),
    view("juke_wall", 6.9, 7.27, 90, -24), view("juke_wall_use", 7.1, 7.27, 90, station="Generated/Props/JukeWallBox2/Station", use=True), view("juke_south", 9.4, -11.6, 190, -8), view("juke_band", 7.6, -13.4, 95, -18),
    view("juke_corner", 9.0, -10.2, 38, -10), view("juke_counter", 8.2, 7.54, 270, -20),
]
