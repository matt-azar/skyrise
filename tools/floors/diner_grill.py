#!/usr/bin/env python3
"""The grill: the short-order line on the back bar, the order wheel, the pass, the back kitchen
and the cold room. Moving parts are in game/props/diner/grill_*.gd. See diner.py."""
import math

from diner_kit import *

DARK, IRON, RUBBER = "#33373a r0.5 m0.5", "#6f767a r0.45 m0.6", "#17191d r0.7"
OAK, PAINTED = "#b98a55 r0.6", "#dfe6df r0.5"
SHINE = "#d4d8da r0.2 m0.7"
STEEL = "#c3c8cb r0.32 m0.5" # Brushed, so that it is bright in a dim room too


def rim(x, y, z, w, d, h=0.02, t=0.006, mat=STEEL):
    """The four sides of a shallow pan."""
    return [b(w, h, t, x, y, z - d / 2, mat), b(w, h, t, x, y, z + d / 2, mat), b(t, h, d, x - w / 2, y, z, mat), b(t, h, d, x + w / 2, y, z, mat)]


def legs(w, d, h, mat=STEEL, dia=0.04):
    return [cyl(dia, h, sx * (w / 2 - 0.05), 0, sz * (d / 2 - 0.05), mat) for sx in (-1, 1) for sz in (-1, 1)]


def move(parts, x=0, y=0, z=0):
    return [{**p, "at": [rn(p["at"][0] + x), rn(p["at"][1] + y), rn(p["at"][2] + z)]} for p in parts]


# --- The line. +X runs south along the back bar and +Z faces the cook.

def line():
    q = [hit(3.8, 0.94, 1.0, 0, 0, -0.05), b(3.78, 0.1, 0.9, 0, 0, -0.1, RUBBER)]
    # Cabinets: lower under the fryer, for its wells
    q += [b(0.66, 0.66, 1.0, -1.57, 0.1, -0.05, STAINLESS), b(3.1, 0.76, 1.0, 0.35, 0.1, -0.05, STAINLESS), b(3.14, 0.06, 1.1, 0.33, 0.86, 0, STEEL, r=0.012)]
    for x, w in ((-0.8, 0.52), (-0.24, 0.52), (0.55, 0.62), (1.22, 0.62)): # Doors with long handles
        q += [b(w, 0.56, 0.02, x, 0.15, 0.455, STEEL, r=0.008), b(w - 0.1, 0.018, 0.02, x, 0.655, 0.485, SHINE, r=0.007), b(w, 0.012, 0.024, x, 0.735, 0.455, CHERRY)]
    # Fryer
    fx = -1.55
    q += [b(0.66, 0.17, 0.4, fx, 0.76, -0.35, STEEL), b(0.66, 0.17, 0.33, fx, 0.76, 0.375, STEEL), b(0.035, 0.17, 0.38, fx - 0.297, 0.76, 0.02, STEEL), b(0.035, 0.17, 0.38, fx + 0.297, 0.76, 0.02, STEEL), b(0.062, 0.17, 0.38, fx, 0.76, 0.02, STEEL),
          b(0.6, 0.02, 0.4, fx, 0.76, 0.02, "#3a1c08 r0.4"), b(0.5, 0.012, 0.012, fx, 1.07, -0.18, SHINE), b(0.62, 0.32, 0.02, fx, 0.4, 0.46, STEEL, r=0.008), b(0.3, 0.018, 0.03, fx, 0.64, 0.48, SHINE, r=0.007), b(0.62, 0.012, 0.024, fx, 0.735, 0.455, CHERRY)]
    for sx in (-0.25, 0.25):
        q += [b(0.012, 0.16, 0.012, fx + sx, 0.92, -0.18, SHINE)]
    for sx in (-0.15, 0.15):
        q += [lathe([[0, 0], [.03, 0], [.03, .012], [.022, .028], [0, .03]], fx + sx, 0.83, 0.54, RUBBER, 18, turn=[90, 0, 0]), b(0.005, 0.03, 0.005, fx + sx, 0.832, 0.572, WHITE)]
    q += [b(0.2, 0.014, 0.46, -1.1, 0.92, 0.1, DARK), *rim(-1.1, 0.925, 0.1, 0.21, 0.47, 0.03)] # Where fries are tipped out
    # Griddle: splash sides, a trough and a bar in front
    gx = -0.35
    q += [b(1.18, 0.024, 0.66, gx, 0.92, 0.03, DARK), b(1.2, 0.16, 0.014, gx, 0.92, -0.29, STEEL), b(0.014, 0.075, 0.6, gx - 0.59, 0.92, -0.0, STEEL), b(0.014, 0.075, 0.6, gx + 0.59, 0.92, -0.0, STEEL),
          b(1.18, 0.012, 0.07, gx, 0.922, 0.4, "#201a16 r0.35 m0.4"), b(1.2, 0.028, 0.05, gx, 0.92, 0.46, STEEL, r=0.01), tube([[-0.58, 0, 0], [0.58, 0, 0]], 0.013, SHINE, gx, 0.905, 0.6), b(0.02, 0.02, 0.1, gx - 0.5, 0.895, 0.56, SHINE), b(0.02, 0.02, 0.1, gx + 0.5, 0.895, 0.56, SHINE)]
    # The rail with everything raw, and tickets of tape under each thing
    q += [b(2.16, 0.022, 0.27, -0.79, 1.1, -0.415, STEEL, r=0.006), b(2.16, 0.03, 0.008, -0.79, 1.092, -0.281, SHINE), b(2.16, 0.012, 0.01, -0.79, 1.1, -0.278, TURQUOISE)]
    for x in (-1.84, -0.98, 0.26):
        q.append(b(0.02, 0.19, 0.2, x, 0.92, -0.43, STEEL))
    for i in range(8):
        q += rim(-0.86 + i * 0.146, 1.122, -0.41, 0.138, 0.235, 0.014, 0.003, SHINE)
    for i in range(2):
        q += rim(-1.7 + i * 0.3, 1.122, -0.41, 0.24, 0.235, 0.035, 0.004, SHINE)
    # Board, cold pans and bottles
    q += [b(0.92, 0.035, 0.34, 0.76, 0.92, 0.2, "maple", r=0.008), b(0.96, 0.035, 0.24, 0.76, 0.92, -0.1, STEEL, r=0.006)]
    for i in range(5):
        q += [b(0.158, 0.004, 0.19, 0.41 + i * 0.175, 0.955, -0.1, DARK), *rim(0.41 + i * 0.175, 0.955, -0.1, 0.162, 0.196, 0.022, 0.004, SHINE)]
    q += [b(0.96, 0.075, 0.2, 0.76, 0.92, -0.36, STEEL, r=0.006), b(0.94, 0.02, 0.006, 0.76, 0.945, -0.258, TURQUOISE)]
    # Clean plates and baskets by the toaster
    for i in range(9):
        q.append(lathe([[.055, 0], [.1, .012], [.1, .016], [0, .008]], 1.76, 0.92 + i * 0.0085, 0.2, "#f3eedd r0.2", 24))
    q += [b(0.05, 0.004, 0.3, 1.52, 0.92, -0.2, RUBBER)]
    # Tiles behind, with a stripe
    q += [b(3.0, 1.18, 0.012, -0.4, 0.92, -0.544, TILE), b(3.0, 0.03, 0.016, -0.4, 1.4, -0.543, TURQUOISE), b(3.0, 0.012, 0.016, -0.4, 1.445, -0.543, CHERRY)]
    return q


def hood():
    """Origin on the floor, like the line's. It hangs from 1.95 up."""
    w = 2.9
    q = [b(w, 0.12, 0.84, 0, 1.95, -0.13, STAINLESS), b(w + 0.02, 0.02, 0.86, 0, 1.94, -0.13, SHINE), b(w + 0.02, 0.018, 0.86, 0, 2.06, -0.13, CHERRY), hit(w, 0.6, 0.84, 0, 1.95, -0.13),
         prism([[0.55, 0], [-0.28, 0], [-0.2, 0.12], [0.1, 0.42], [0.55, 0.42]], w - 0.04, 0, 2.075, 0, STAINLESS, turn=[0, 90, 0]), b(0.8, 0.72, 0.42, 0, 2.48, -0.33, STAINLESS),
         b(w - 0.1, 0.008, 0.74, 0, 1.937, -0.13, DARK)]
    for i in range(10): # Baffles
        q.append(b(0.02, 0.02, 0.68, -1.3 + i * 0.289, 1.924, -0.13, STEEL))
    for i, k in enumerate((0.7, 0.5, 0.3)): # A comet's tail on its lip
        q.append(b(k, 0.008, 0.004, -0.75 + 0.1 * i, 1.985 + i * 0.022, 0.292, TURQUOISE))
    q += [b(1.6, 0.03, 0.12, -0.2, 1.915, 0.1, "#fff1d0 r0.5 g1.6")]
    return q


def pass_():
    q = [s(2.18, 0.022, 0.62, 0, 0, 0, STEEL, r=0.006), b(2.2, 0.012, 0.012, 0, 0.004, 0.312, CHERRY), b(2.2, 0.012, 0.012, 0, 0.004, -0.312, CHERRY),
         b(2.2, 0.03, 0.26, 0, 0.605, 0, STEEL), b(0.03, 0.6, 0.26, -1.09, 0.02, 0, STEEL), b(0.03, 0.6, 0.26, 1.09, 0.02, 0, STEEL)]
    for x in (-0.7, 0, 0.7):
        q += [lathe([[.105, 0], [.108, .004], [.075, .055], [.03, .085], [.016, .1], [0, .1]], x, 0.415, 0, TURQUOISE, 24), lathe([[.0, .078], [.028, .076], [.07, .05], [.102, .004]], x, 0.4135, 0, "#f0b070 r0.4", 24), cyl(0.012, 0.1, x, 0.51, 0, SHINE)]
    q += [b(0.07, 0.1, 0.012, 1.18, 0.31, 0.106, STEEL), b(0.014, 0.034, 0.02, 1.18, 0.345, 0.115, RUBBER)]
    return q


# --- The back kitchen

def tiles():
    """White tiles to the windowsills round the kitchen. Stands at the room's corner, 12.5 by 1.1."""
    q = []
    def side(x, z, w, d):
        q.extend([b(w, 1.1, d, x, 0, z, TILE), b(w + .004, .03, d + .008, x, 1.1, z, CHERRY), b(w + .002, .06, d + .004, x, 1.035, z, TURQUOISE)])
    side(.008, 6.04, .016, 12.08); side(.008, 13.46, .016, .58); side(7.342, 6.87, .016, 13.74) # West, on both sides of the door, and east
    side(2.62, 13.742, 5.2, .016); side(6.84, 13.742, 1.0, .016)
    return q


def fridge():
    """Half of a reach-in icebox. Its door is made by hinged.gd."""
    w, h, d = .66, 1.92, .7
    q = [hit(w, h, d - .06, 0, 0, d / 2 - .03), s(.03, h - .1, d - .06, -w / 2 + .015, .1, d / 2 - .03, WHITE), s(.03, h - .1, d - .06, w / 2 - .015, .1, d / 2 - .03, WHITE), s(w, .04, d - .06, 0, h - .04, d / 2 - .03, WHITE), s(w, .05, d - .06, 0, .1, d / 2 - .03, WHITE),
         s(w - .06, h - .1, .02, 0, .1, .01, "#dfe9ea r0.5"), b(w - .02, .1, d - .12, 0, 0, d / 2 - .04, RUBBER), b(w, .12, d - .1, 0, h, d / 2 - .05, STAINLESS)]
    for y in (.5, .9, 1.3): # Wire shelves and what is on them
        q += [b(w - .06, .006, .006, 0, y, .06 + k * .07, SHINE) for k in range(8)] + [b(.006, .006, .5, x, y - .006, .31, SHINE) for x in (-.27, .27)]
    for k in range(4): # Milk
        for j in range(2):
            q += [lathe([[0, 0], [.038, 0], [.04, .01], [.04, .12], [.02, .17], [.02, .2], [.0, .2]], -.21 + k * .1, .906, .42 - j * .12, "#f6f3ea r0.2", 14), cyl(.044, .012, -.21 + k * .1, 1.1, .42 - j * .12, CHERRY)]
    q += [b(.3, .07, .3, -.12, 1.306, .34, "#a9a295 r0.9"), b(.3, .07, .3, -.12, 1.378, .34, "#b4ad9f r0.9"), b(.09, .11, .09, .2, 1.306, .4, "#f0d58a r0.5"), b(.09, .11, .09, .2, 1.306, .27, "#f0d58a r0.5")]
    q += [lathe([[0, 0], [.09, 0], [.1, .01], [.1, .16], [.085, .18], [0, .18]], -.16, .506, .36, "#c9d9a0 r0.2", 18), lathe([[0, 0], [.09, 0], [.1, .01], [.1, .16], [.085, .18], [0, .18]], .1, .506, .3, "#f1ead6 r0.2", 18), cyl(.176, .015, -.16, .686, .36, CHERRY), cyl(.176, .015, .1, .686, .3, TURQUOISE), b(.42, .16, .36, -.02, .15, .34, "#b98a55 r0.8")]
    q += [lathe([[0, 0], [.025, .006], [.038, .034], [.025, .064], [0, .07]], -.17 + (k % 4) * .1, .3, .24 + .1 * (k // 4), "#79a84c r0.6", 12) for k in range(8)]
    return q

def table(w, d, h=0.9, under=True):
    q = [hit(w, h, d, 0, 0, 0), b(w, 0.035, d, 0, h - 0.035, 0, STEEL, r=0.01), *legs(w, d, h - 0.03)]
    if under:
        q += [b(w - 0.06, 0.02, d - 0.06, 0, 0.24, 0, STEEL)]
    return q


def pot(x, y, z, r, h, mat=STEEL):
    return [lathe([[0, 0], [r * .96, 0], [r, .012], [r, h], [r + .008, h + .004], [r - .006, h + .004], [r - .008, .012], [0, .01]], x, y, z, mat, 22), tube([[-r, 0, -.04], [-r - .04, 0, -.03], [-r - .04, 0, .03], [-r, 0, .04]], .006, mat, x, y + h * .75, z, 5), tube([[r, 0, -.04], [r + .04, 0, -.03], [r + .04, 0, .03], [r, 0, .04]], .006, mat, x, y + h * .75, z, 5)]


def prep_table():
    q = table(2.6, 0.9)
    q += [b(0.42, 0.024, 0.29, -0.42, 0.9, 0.12, "maple", r=0.006), b(0.24, 0.012, 0.18, -0.05, 0.9, 0.12, DARK), *rim(-0.05, 0.9, 0.12, 0.245, 0.185, 0.05)] # Matches grill_chop.gd's board and pan
    q += pot(-0.85, 0.26, 0, 0.18, 0.24) + pot(-0.38, 0.26, 0.05, 0.15, 0.2, "#b9713f r0.35 m0.7") + pot(0.1, 0.26, 0, 0.2, 0.3) + pot(0.62, 0.26, 0, 0.13, 0.14)
    q += [lathe([[0, 0], [.09, 0], [.17, .09], [.18, .11], [.174, .11], [.085, .008], [0, .008]], 0.55, 0.9, -0.14, STEEL, 26), lathe([[0, 0], [.07, 0], [.13, .07], [.14, .09], [.134, .09], [.065, .008], [0, .008]], 0.55, 0.915, -0.14, WHITE, 24)]
    q += [lathe([[0, 0], [.036, 0], [.036, .02], [.028, .045], [0, .045]], 0.86 + k * 0.1, 0.9, 0.2 + 0.05 * (k % 2), "#8d9498 r0.4 m0.6", 14) for k in range(3)] # Upturned cups
    # Flour, a rolling pin, a scale
    q += [cyl(0.045, 0.32, 0.95, 0.925, -0.22, OAK, turn=[0, 0, 90]), cyl(0.024, 0.46, 0.95, 0.855, -0.22, "#c4202b r0.4", turn=[0, 0, 90]),
          b(0.2, 0.03, 0.2, -1.1, 0.9, -0.2, TURQUOISE, r=0.01), b(0.16, 0.2, 0.09, -1.1, 0.92, -0.22, TURQUOISE, r=0.03), cyl(0.13, 0.008, -1.1, 1.01, -0.175, WHITE, turn=[90, 0, 0]), b(0.003, 0.05, 0.003, -1.1, 1.02, -0.168, CHERRY), lathe([[0, 0], [.02, 0], [.11, .02], [.112, .026], [0, .008]], -1.1, 1.125, -0.21, SHINE, 22)]
    return q


def pot_rack():
    """Hangs from the ceiling, over the table. The origin is on the floor under it."""
    q = [tube([[-0.9, 0, -.25], [0.9, 0, -.25], [0.9, 0, .25], [-0.9, 0, .25], [-0.9, 0, -.25]], .012, STEEL, 0, 2.3, 0, 6)] + [tube([[x, 2.3, z], [x * .9, 3.2, z * .8]], .004, STEEL, sides=5) for x in (-.85, .85) for z in (-.25, .25)]
    for i, (x, z, r, mat) in enumerate(((-.75, .25, .11, "#b9713f r0.32 m0.75"), (-.42, -.25, .13, STEEL), (-.1, .25, .09, "#b9713f r0.32 m0.75"), (.25, -.25, .14, IRON), (.55, .25, .12, STEEL), (.8, -.25, .1, "#b9713f r0.32 m0.75"))):
        turned = [90, 0, 6 * (-1) ** i]
        q += [lathe([[0, 0], [r * .9, 0], [r, .04], [r - .005, .04], [r * .86, .005], [0, .005]], x, 2.3 - .3 - r, z - .02, mat, 22, turn=turned), b(0.02, 0.24, 0.008, x, 2.05, z, mat), tube([[0, 2.29, 0], [0, 2.315, 0], [0, 2.305, .02]], .003, IRON, x, 0, z - .01, 4)]
    return q


def sink():
    w, d, h = 2.3, 0.66, 0.92
    q = [hit(w, h, d, 0, 0, 0), *legs(w, d, 0.6), b(w, 0.34, 0.03, 0, 0.58, d / 2 - 0.015, STEEL, r=0.008), b(w, 0.34, 0.02, 0, 0.58, -d / 2 + 0.01, STEEL), b(w, 0.24, 0.03, 0, h - 0.01, -d / 2 + 0.015, STEEL, r=0.006), b(w, 0.02, 0.05, 0, h - 0.02, d / 2 - 0.02, SHINE, r=0.008)]
    for i in range(4):
        q.append(b(0.05, 0.34, d - 0.04, -w / 2 + 0.025 + i * (w - 0.05) / 3, 0.58, 0, STEEL))
    q += [b(w - 0.05, 0.015, d - 0.05, 0, 0.6, 0, "#aab1b4 r0.35 m0.7")]
    q += [b(0.68, 0.004, 0.56, 0.0, 0.8, 0, "#cfe6ea r0.05 a0.55"), *[sph(0.09 + 0.03 * (i % 3), 0.05, 0.1, 0.24 * math.sin(i * 2.4), 0.785, 0.19 * math.cos(i * 2.4), "#f7fbfb r0.4", 10) for i in range(9)]] # Suds in the middle one
    for i in range(3):
        q.append(cyl(0.06, 0.012, -0.75 + 0.75 * i, 0.61, 0, IRON))
    q += [b(0.09, 0.035, 0.055, 0.9, 0.92, 0.28, "#e8c84a r0.8", r=0.012), cyl(0.07, 0.17, -1.02, 0.93, -0.24, "#7fc8b8 r0.3"), cyl(0.03, 0.05, -1.02, 1.1, -0.24, CHERRY)]
    q += [cyl(0.05, 0.56, -0.75 + 0.75 * i, 0.04, 0, IRON) for i in range(3)] + [cyl(0.05, 1.5, 0, 0.12, -0.05, IRON, turn=[0, 0, 90])]
    return q


def washer():
    q = [hit(2.2, 0.92, 0.7, 0, 0, 0), hit(0.68, 1.75, 0.7, 0, 0, 0), b(2.2, 0.03, 0.66, 0, 0.885, 0, STEEL, r=0.008), *legs(2.2, 0.62, 0.88), b(2.2, 0.05, 0.02, 0, 0.9, 0.32, SHINE), b(2.2, 0.12, 0.02, 0, 0.9, -0.33, STEEL)]
    q += [b(0.66, 0.62, 0.64, 0, 0.14, 0, STAINLESS, r=0.02), b(0.66, 0.46, 0.03, 0, 0.93, 0.31, STAINLESS), b(0.66, 0.46, 0.03, 0, 0.93, -0.31, STEEL), b(0.68, 0.36, 0.66, 0, 1.39, 0, STAINLESS, r=0.03), b(0.69, 0.02, 0.67, 0, 1.4, 0, CHERRY),
          b(0.3, 0.09, 0.008, 0, 1.52, 0.332, TURQUOISE, r=0.003), cyl(0.075, 0.02, 0.2, 1.62, 0.335, WHITE, turn=[90, 0, 0]), b(0.003, 0.028, 0.004, 0.2, 1.625, 0.352, CHERRY), cyl(0.12, 1.45, 0, 1.75, -0.12, STEEL)]
    return q


def shelf_unit(w=1.12, d=0.42, h=2.0, boards=(0.4, 0.81, 1.22, 1.63, 1.97)):
    q = [hit(w, h, d, 0, 0, 0)] + [b(0.035, h, 0.035, sx * (w / 2 - 0.02), 0, sz * (d / 2 - 0.02), PAINTED) for sx in (-1, 1) for sz in (-1, 1)]
    for y in boards:
        q += [b(w, 0.02, d, 0, y, 0, PAINTED), b(w, 0.03, 0.006, 0, y - 0.006, d / 2, TURQUOISE)]
    return q


def sack(x, z, w, h, d, word, turn=0, y=0):
    return [b(w, h, d, x, y, z, "#cdb68a r1", r=min(w, h, d) * .32, turn=[0, turn, 0]), b(w * .55, h * .3, .004, x + math.sin(math.radians(turn)) * d / 2, y + h * .36, z + math.cos(math.radians(turn)) * d / 2, word, turn=[0, turn, 0])]


def crate(w, h, d, mat=OAK, slats=3):
    q = [b(w - .02, h - .03, d - .02, 0, .01, 0, "#4a3522 r0.9")]
    for i in range(slats):
        for sz in (-1, 1):
            q.append(b(w, h / slats - .018, .014, 0, i * h / slats + .006, sz * d / 2, mat))
        for sx in (-1, 1):
            q.append(b(.014, h / slats - .018, d, sx * w / 2, i * h / slats + .006, 0, mat))
    return q


def stores():
    """Sacks and crates in the corner by the store room's door."""
    q = [hit(0.9, 0.75, 0.6, 0, 0, 0)] + sack(-.2, 0, .5, .3, .5, CHERRY) + sack(.24, .02, .4, .34, .46, TURQUOISE, 12) + sack(-.12, -.03, .48, .28, .44, CHERRY, -8, .29)
    q += move(crate(.44, .28, .4), .7, 0, 0) + [sph(.075 + .01 * (i % 3), .06, .07, .7 + .16 * math.sin(i * 2.4) * math.sqrt(i / 12), .25 + .012 * (i % 3), .14 * math.cos(i * 2.4) * math.sqrt(i / 12), "#a47a48 r0.9", 9) for i in range(13)] + [hit(.46, .3, .42, .7, 0, 0)]
    return q


def milk():
    """Stands on a counter. grill_milk.gd knows where its spouts are."""
    q = table(2.0, 0.62, 0.92) + move([hit(.56, .7, .46, 0, 0, 0), b(.56, .46, .46, 0, .24, 0, STAINLESS, r=.03), b(.57, .02, .47, 0, .26, 0, CHERRY), b(.34, .11, .008, 0, .54, .231, TURQUOISE, r=.003), *[b(.04, .24, .04, sx * .25, 0, sz * .2, STEEL) for sx in (-1, 1) for sz in (-1, 1)],
          b(.5, .012, .2, 0, 0, .22, DARK), *rim(0, .004, .22, .5, .2, .016), *[cyl(.022, .09, x, .29, .25, SHINE, turn=[-20, 0, 0]) for x in (-.12, .12)]], -0.35, .92, 0)
    q += move([b(.24, .012, .3, 0, 0, 0, TURQUOISE, r=.005)], .055, .92, .1) # Under the glasses
    for i in range(3): # Stacked cups and a cake tin
        q += [lathe([[.026, 0], [.03, .004], [.041, .06], [.043, .065], [.038, .065], [0, .01]], .5 + (i % 2) * .1, .92, -.12 + .1 * i, "#f3eedd r0.2", 18)]
    q += [lathe([[0, 0], [.15, 0], [.152, .005], [.152, .14], [.154, .145], [.15, .16], [0, .17]], .8, .92, -.05, "#c4202b r0.35 m0.3", 26), sph(.03, .025, .03, .8, 1.085, -.05, RUBBER, 10)]
    return q


def mixer():
    grey = "#d9ddd6 r0.35"
    q = [hit(.56, 1.4, .66, 0, 0, -.03), b(.54, .07, .6, 0, 0, 0, grey, r=.025), b(.24, .98, .2, 0, .05, -.22, grey, r=.06), b(.3, .3, .6, 0, .9, -.02, grey, r=.11), sph(.2, .2, .16, 0, .94, .24, grey, 18), b(.31, .02, .5, 0, 1.03, -.04, CHERRY),
         b(.4, .04, .05, 0, .62, -.1, STEEL), *[tube([[sx * .19, .64, -.1], [sx * .19, .64, .1]], .012, STEEL, sides=6) for sx in (-1, 1)],
         lathe([[0, 0], [.1, 0], [.16, .06], [.178, .2], [.182, .32], [.19, .324], [.19, .33], [.176, .33], [.172, .2], [.15, .065], [0, .012]], 0, .41, .1, SHINE, 30), cyl(.1, .05, 0, .87, .1, STEEL), b(.02, .012, .2, .17, 1.0, .12, DARK)]
    return q


def bucket_and_chipper():
    q = [b(.16, .5, .02, 0, .05, .01, STEEL, r=.006), b(.13, .035, .16, 0, .13, .1, STEEL), b(.1, .012, .1, 0, .12, .1, DARK), b(.02, .26, .03, -.055, .16, .06, STEEL), b(.02, .26, .03, .055, .16, .06, STEEL), b(.1, .02, .1, 0, .275, .1, STEEL),
         *[b(.0015, .004, .1, -.04 + i * .013, .165, .1, SHINE) for i in range(7)],
         lathe([[0, 0], [.13, 0], [.165, .3], [.17, .305], [.162, .305], [.126, .01], [0, .01]], 0, -.65 + -.28, .19, "#9aa3a6 r0.4 m0.75", 26), hit(.32, .32, .32, 0, -.93, .19)]
    return q


def clock():
    q = [b(.24, .34, .16, 0, -.18, 0.08, TURQUOISE, r=.03), b(.2, .03, .12, 0, -.21, .08, STEEL, r=.008), cyl(.17, .014, 0, .02, .163, SHINE, turn=[90, 0, 0]), cyl(.155, .016, 0, .0275, .165, WHITE, turn=[90, 0, 0]), b(.12, .008, .02, 0, .095 + .07, .1, RUBBER)]
    q += [b(.007, .045, .003, .0135, .082, .184, RUBBER, turn=[0, 0, 47]), b(.005, .062, .003, .018, .062, .186, RUBBER, turn=[0, 0, -156])] # 10:26
    q += [b(.21, .7, .02, .36, -.38, .012, "#5a3a22 r0.6", r=.006)] + [b(.19, .035, .014, .36, .19 - i * .105, .028, "#7a5230 r0.6") for i in range(6)]
    return q


def hooks():
    return [b(.8, .1, .02, 0, 0, .012, "#5a3a22 r0.6", r=.006)] + [tube([[0, .03, .02], [0, .02, .06], [0, .045, .085]], .006, SHINE, x, 0.03, 0, 6) for x in (-.2, .05, .22)] + [b(.012, .05, .04, .22, .04, .05, SHINE)]


def mop():
    yellow = "#d8b437 r0.5"
    return [hit(.36, .4, .46, 0, 0, 0), lathe([[0, 0], [.14, 0], [.17, .26], [.178, .265], [.168, .265], [.135, .012], [0, .012]], 0, .06, 0, yellow, 22), cyl(.3, .004, 0, .22, 0, "#7d8a86 r0.1"), *[cyl(.06, .03, sx * .1, .015, sz * .1, RUBBER, turn=[0, 0, 90]) for sx in (-1, 1) for sz in (-1, 1)],
            b(.26, .16, .16, 0, .31, .1, STEEL, r=.01), b(.2, .02, .1, 0, .465, .1, DARK), b(.22, .012, .02, 0, .47, .02, STEEL)]


def back_door():
    green = "#8fbfb2 r0.55"
    q = [s(.96, 2.08, .05, 0, 0, 0, green), b(.1, 2.18, .07, -.53, 0, .005, green), b(.1, 2.18, .07, .53, 0, .005, green), b(1.16, .1, .07, 0, 2.08, .005, green)]
    for y, h in ((.2, .7), (1.05, .82)):
        q += [b(.62, .025, .012, 0, y, .028, "#7fae9f r0.55"), b(.62, .025, .012, 0, y + h, .028, "#a5d0c3 r0.55"), b(.025, h, .012, -.3, y, .028, "#7fae9f r0.55"), b(.025, h, .012, .3, y, .028, "#a5d0c3 r0.55")]
    q += [sph(.06, .06, .06, .38, 1.0, .065, green, 14), cyl(.03, .04, .38, 1.015, .035, green, turn=[90, 0, 0]), b(.3, .012, .06, 0, .0, .05, IRON)] + [b(.05, .16, .012, -.45, y, .03, green) for y in (.25, 1.0, 1.75)]
    return q


def staff_table():
    q = [hit(.86, .75, .86, 0, 0, 0), lathe([[0, 0], [.42, 0], [.43, .006], [.43, .026], [.42, .032], [0, .032]], 0, .72, 0, FORMICA, 32), lathe([[.428, 0], [.436, .004], [.436, .028], [.428, .032]], 0, .72, 0, SHINE, 32), cyl(.07, .7, 0, .03, 0, SHINE), lathe([[0, .04], [.05, .035], [.24, .008], [.25, 0], [0, 0]][::-1], 0, 0, 0, SHINE, 26)]
    q += [lathe([[.03, 0], [.034, .004], [.043, .07], [.045, .074], [.038, .07], [0, .012]], .2, .752, .12, "#f3eedd r0.2", 18), cyl(.074, .004, .2, .808, .12, "#2a150a r0.1"), lathe([[0, 0], [.05, 0], [.055, .012], [.05, .02], [.044, .012], [0, .008]], -.24, .752, -.1, "#e6a23a r0.1 a0.7", 18)]
    return q


def stool():
    return [lathe([[0, 0], [.16, 0], [.175, .02], [.175, .05], [.15, .066], [0, .07]], 0, .4, 0, VINYL, 24), lathe([[.17, 0], [.18, .005], [.18, .018], [.17, .022]], 0, .4, 0, SHINE, 24), hit(.34, .44, .34, 0, 0, 0), *[tube([[sx * .1, .4, sz * .1], [sx * .16, 0, sz * .16]], .01, SHINE, sides=6) for sx in (-1, 1) for sz in (-1, 1)], tube([[.13, .2, .13], [-.13, .2, .13], [-.13, .2, -.13], [.13, .2, -.13], [.13, .2, .13]], .006, SHINE, sides=5)]


# --- The cold room

def can(x, z):
    tin = "#aab0b2 r0.42 m0.75"
    return [hit(.34, .66, .34, x, 0, z), lathe([[0, 0], [.16, 0], [.165, .01], [.165, .38], [.15, .44], [.1, .5], [.1, .6], [.112, .612], [.112, .622], [.098, .62], [.092, .5], [0, .5]], x, 0, z, tin, 22), cyl(.18, .004, x, .54, z, "#f7f3e6 r0.3"),
            *[tube([[sx * .115, .47, -.05], [sx * .165, .5, -.03], [sx * .165, .5, .03], [sx * .115, .47, .05]], .007, tin, x, 0, z, 5) for sx in (-1, 1)], b(.09, .05, .004, x, .22, z + .164, BUTTER)]


def cold():
    panel = "#ccd6d9 r0.4 m0.25"
    q = [b(.02, 2.56, 5.7, 1.455, 0, 0, panel), b(2.86, 2.56, .02, 0, 0, -2.89, panel), b(2.86, 2.56, .02, 0, 0, 2.89, panel)]
    q += [b(.004, 2.5, .012, 1.443, .03, z, STEEL) for z in (-1.9, 1.5)]
    q += [tube([[.1, 2.59, z], [.1, 2.17, z]], .004, RUBBER, sides=5) for z in (-1.3, 1.1)] + [cyl(.045, .07, .1, 2.1, z, RUBBER) for z in (-1.3, 1.1)]
    q += [b(1.3, .34, .5, 0, 2.1, -2.6, STAINLESS, r=.02), *[b(1.2, .008, .01, 0, 2.14 + i * .035, -2.345, DARK) for i in range(8)], *[cyl(.01, .05 + .03 * (i % 3), -.5 + i * .25, 2.05 - .03 * (i % 3), -2.4, "#e6f4f8 r0.05 a0.6") for i in range(5)]] # The cooler, with ice
    for x, z in ((1.05, 1.15), (.66, 1.3), (1.1, 1.58)):
        q += can(x, z)
    # Shelves on the north side
    q += [hit(2.4, 1.9, .5, .15, 0, -2.6)]
    q += [b(.03, 1.9, .03, x, 0, z, STEEL) for x in (-1.0, .15, 1.3) for z in (-2.83, -2.38)]
    for y in (.35, .85, 1.35, 1.85):
        q += [b(2.36, .012, .006, .15, y, z, STEEL) for z in (-2.83, -2.72, -2.6, -2.49, -2.38)] + [b(.006, .012, .46, -1.0 + i * .23, y + .004, -2.605, STEEL) for i in range(11)]
    for i in range(4): # Eggs in flats
        q += [b(.3, .045, .3, -.75, .37 + i * .05, -2.6, "#a9a08c r1", r=.01)]
    q += [sph(.043, .054, .043, -.75 + (k % 5 - 2) * .055, .575, -2.6 + (k // 5 - 2) * .055, "#efe0c8 r0.6" if k % 4 else "#d9b48c r0.6", 9) for k in range(25)]
    for i in range(3): # Heads of lettuce and cabbage in a crate
        q += move(crate(.42, .2, .36), -.72 + i * .5, .866, -2.6)
    q += [sph(.15, .13, .15, -.72 + i * .5 + sx * .1, .99, -2.6 + sz * .08, ("#8dbb57 r0.8", "#b7352a r0.35", "#9cc46a r0.8")[i], 12) for i in range(3) for sx in (-1, 1) for sz in (-1, 1)]
    for i in range(4): # Wheels of cheese, butter in paper
        q += [cyl(.26, .09, -.7 + .02 * (i % 2), 1.365 + i * .092, -2.6, ("#e3a63a r0.5", "#b8322a r0.4")[i % 2])]
    q += [b(.13, .06, .065, .0 + .15 * (i % 4), 1.366 + .062 * (i // 4), -2.6 + .02 * (i % 3), "#f1e9cf r0.8", r=.006) for i in range(8)]
    q += [b(.42, .2, .34, .95, 1.366, -2.6, "#e9dfc6 r0.95"), b(.2, .1, .004, .95, 1.41, -2.428, CHERRY)]
    for i in range(6): # Bottles of cream
        q += [lathe([[0, 0], [.036, 0], [.038, .1], [.018, .15], [.02, .18], [0, .18]], .32 + .1 * (i % 3), .37, -2.68 + .13 * (i // 3), "#f8f5ea r0.15", 14), cyl(.038, .012, .32 + .1 * (i % 3), .55, -2.68 + .13 * (i // 3), TURQUOISE)]
    # Franks on a rail, and crates on the floor
    q += [tube([[-.75, 2.02, 2.55], [.55, 2.02, 2.55]], .012, STEEL, sides=6), *[tube([[x, 2.02, 2.55], [x, 2.59, 2.55]], .006, STEEL, sides=5) for x in (-.7, .5)]]
    for k in range(3):
        for i in range(8):
            q.append(sph(.034, .13, .034, -.55 + k * .3 + (.025 if i % 2 else -.025), 1.86 - i * .1, 2.55, "#a8452f r0.35", 10))
    q += [lathe([[0, 0], [.06, .02], [.105, .12], [.1, .24], [.05, .36], [.02, .4], [0, .4]], .36, 1.56, 2.55, "#a5573c r0.45", 16), cyl(.012, .1, .36, 1.94, 2.55, "#e8dcc0 r0.9")] # A ham
    q += move(crate(.5, .3, .42), -.62, 0, 2.55) + [hit(.52, .32, .44, -.62, 0, 2.55)] + move(crate(.5, .3, .42), -.05, 0, 2.55) + [hit(.52, .32, .44, -.05, 0, 2.55)]
    q += [lathe([[0, 0], [.036, 0], [.037, .13], [.016, .19], [.017, .23], [0, .23]], -.8 + .09 * (i % 5), .09, 2.42 + .13 * (i // 5), "#dfeee6 r0.08 a0.55", 12) for i in range(15)] + [sph(.09, .085, .09, -.2 + .1 * (i % 4), .25, 2.42 + .1 * (i // 4), "#c43a26 r0.25", 10) for i in range(12)]
    return q


wprops(apart=True, name="diner_grill", props={
    "diner_grill_line": prop(line(), script="diner/grill_line", lods=True),
    "diner_grill_hood": prop(hood(), script="diner/grill_hood", lods=True),
    "diner_grill_pass": prop(pass_(), script="diner/grill_pass", lods=True),
    "diner_grill_wheel": prop([tube([[0, .03, 0], [0, 1.18, 0]], .008, SHINE, sides=8), lathe([[0, 0], [.012, 0], [.05, .02], [.055, .03], [0, .03]], 0, 1.15, 0, SHINE, 18)], script="diner/grill_wheel", merge=True),
    "diner_grill_test": prop([], script="diner/grill_test"),
    "diner_grill_prep_table": prop(prep_table(), lods=True), "diner_grill_pot_rack": prop(pot_rack(), lods=True),
    "diner_grill_chop": prop([], script="diner/grill_chop"),
    "diner_grill_chipper": prop(bucket_and_chipper(), script="diner/grill_chipper", lods=True),
    "diner_grill_milk": prop([], script="diner/grill_milk"), "diner_grill_milk_counter": prop(milk(), lods=True),
    "diner_grill_mixer": prop(mixer(), script="diner/grill_mixer", lods=True),
    "diner_grill_tins": prop(shelf_unit(), script="diner/grill_tins"),
    "diner_grill_sink": prop(sink(), lods=True), "diner_grill_tap": prop([], script="tap"),
    "diner_grill_washer": prop(washer(), script="diner/grill_washer", lods=True),
    "diner_grill_clock": prop(clock(), script="diner/grill_clock", lods=True), "diner_grill_hooks": prop(hooks(), script="diner/grill_hooks", merge=True),
    "diner_grill_mop": prop(mop(), script="diner/grill_mop", lods=True), "diner_grill_door": prop(back_door(), script="diner/grill_door", merge=True),
    "diner_grill_fan": prop([b(.05, .2, .02, 0, -.1, .012, STEEL, r=.006), tube([[0, 0, .02], [0, 0, .09]], .014, STEEL, sides=8), b(.05, .05, .05, 0, -.025, .06, TURQUOISE, r=.012)], script="diner/grill_fan", merge=True),
    "diner_grill_tiles": prop(tiles()), "diner_grill_fridge": prop(fridge(), script="hinged", lods=True),
    "diner_grill_stores": prop(stores(), lods=True), "diner_grill_staff_table": prop(staff_table(), lods=True),
    "diner_grill_stool": prop(stool(), lods=True, seats=[{"at": [0, 0.47, 0], "size": [0.45, 0.6, 0.45], "yaw": 0}]),
    "diner_grill_cold": prop(cold(), script="diner/grill_cold", lods=True),
})

BX, BZ = 11.75, 6.1 # The middle of the line, on the back bar
WALLX = 12.262 # The face of the tiles
LIGHTS = [
    glow("grill_hood", 11.7, 5.6, 1.85, 1.1, 3.2, WARM), glow("grill_table", 16.0, 8.2, 2.2, .7, 5, WARM), glow("grill_kitchen_end", 17.6, 13.0, 2.6, .7, 5, WARM),
    glow("grill_cold", 18.45, -1.0, 2.0, .7, 4, "#dcecff"), glow("grill_kitchen_door", 13.4, 11.4, 2.7, .5, 4.5, COOL),
]
PROPS = [
    P("grill_line", "diner_grill_line", BX, BZ, -90), P("grill_hood", "diner_grill_hood", BX, BZ - .4, -90),
    P("grill_wheel", "diner_grill_wheel", 11.98, 8.5, -90, y=2.02), P("grill_pass", "diner_grill_pass", 12.4, 8.5, -90, y=1.12),
    P("grill_test", "diner_grill_test", WALLX, BZ + .56, -90, y=1.62),
    paper("grill_lingo", WALLX, BZ + .92, -90, 1.62, "diner_grill/lingo", standing=True, fixed=True), paper("grill_steel_note", WALLX, BZ + .2, -90, 1.62, "diner_grill/steel", standing=True),
    # The back kitchen
    P("grill_prep_table", "diner_grill_prep_table", 16.0, 8.2, 90), P("grill_pot_rack", "diner_grill_pot_rack", 16.0, 8.2, 90), P("grill_chop", "diner_grill_chop", 16.12, 8.62, 90, y=.9),
    P("grill_milk_counter", "diner_grill_milk_counter", 19.5, 7.6, -90), P("grill_milk", "diner_grill_milk", 19.5, 7.25, -90, y=.92),
    P("grill_mixer", "diner_grill_mixer", 19.42, 2.75, -90), P("grill_chipper", "diner_grill_chipper", 19.84, 12.7, -90, y=.93),
    P("grill_tins", "diner_grill_tins", 14.75, 14.6, 180), P("grill_tins_two", "diner_grill_tins", 15.95, 14.6, 180),
    P("grill_sink", "diner_grill_sink", 17.4, 1.45), P("grill_tap", "diner_grill_tap", 17.03, 1.35, y=0, fall=.42), P("grill_tap_two", "diner_grill_tap", 17.78, 1.35, y=0, fall=.42),
    P("grill_washer", "diner_grill_washer", 12.9, 4.4, 90), P("grill_clock", "diner_grill_clock", 12.51, 12.35, 90, y=1.5), P("grill_hooks", "diner_grill_hooks", 12.51, 10.6, 90, y=1.62),
    P("grill_mop", "diner_grill_mop", 19.35, 1.6, 160), P("grill_door", "diner_grill_door", 18.3, 14.81, 180), P("grill_fan", "diner_grill_fan", 19.84, 9.05, -90, y=2.35),
    P("grill_stores", "diner_grill_stores", 12.8, 2.1, 90), P("grill_staff_table", "diner_grill_staff_table", 17.6, 12.2), P("grill_stool", "diner_grill_stool", 17.6, 11.45), P("grill_stool_two", "diner_grill_stool", 16.85, 12.35, 90), P("grill_stool_three", "diner_grill_stool", 17.9, 12.92, 200),
    paper("grill_tonight", 17.45, 12.25, 24, .754, "diner_grill/tonight"), paper("grill_door_note", 17.4, 14.835, 180, 1.5, "diner_grill/door", standing=True, fixed=True), paper("grill_stock", 19.835, 14.0, -90, 1.5, "diner_grill/stock", standing=True, fixed=True),
    paper("grill_hands", 16.0, 1.115, 0, 1.6, "diner_grill/hands", standing=True, fixed=True),
    P("grill_tiles", "diner_grill_tiles", 12.5, 1.1), *[P(f"grill_fridge_{n}", "diner_grill_fridge", 12.52, 6.35 + i * .665, 90, door=[.64, 1.7, .05], at=[0, 1.0, .675], material=WHITE, title="icebox", right=i == 0) for i, n in enumerate(("a", "b"))],
    # The cold room
    P("grill_cold", "diner_grill_cold", 18.375, -2.0), paper("grill_cold_note", 16.915, -3.2, 90, 1.5, "diner_grill/cold", standing=True, fixed=True),
]


def seen(what, node, x, z, yaw): return {**view(what, x, z, yaw), "station": f"Generated/Props/{node}/Station", "use": True}


VIEWS = [
    view("grill_line", 9.9, 5.4, -72, -12), view("grill_front", 9.6, 7.4, -58, -8), view("grill_top", 10.85, 5.9, -90, -42), view("grill_pass", 10.6, 8.3, -90, -3), view("grill_wall", 10.9, 6.9, -90, -2),
    seen("grill_cook", "GrillLine", 10.6, 6, -90), seen("grill_sheet", "GrillTest", 10.6, 6.6, -90), seen("grill_chopping", "GrillChop", 17.1, 8.6, 90), seen("grill_cards", "GrillClock", 13.4, 12, 90),
    view("grill_kitchen", 13.0, 14.3, -38, -6), view("grill_kitchen_back", 19.2, 14.2, 38, -6), view("grill_icebox", 14.6, 7.6, 62, -10), view("grill_washer", 14.7, 3.6, 78, -16), view("grill_sink", 16.4, 3.4, -28, -12), view("grill_hooks", 14.4, 11.4, 90, -4), view("grill_milk", 18.0, 7.6, -90, -14),
    view("grill_prep", 17.3, 9.9, 42, -20), view("grill_tins", 15.4, 13.1, 180, -6), view("grill_chipper", 18.2, 12.9, -90, -14), view("grill_table", 16.0, 11.0, -135, -20), view("grill_mixer", 17.6, 3.4, -70, -12), view("grill_cold", 17.2, -2.0, -90, -6), view("grill_cold_side", 17.4, -.4, -25, -8), view("grill_cold_south", 17.6, -3.6, -165, -8),
]
