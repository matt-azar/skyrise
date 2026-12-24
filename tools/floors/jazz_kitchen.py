"""Mrs. Tibbs's kitchen, behind the bar. The range and its counter are along the east wall, the work
table faces them, the sinks and the band's own table are under the west windows, cold things and the
rope lift are to the north, and the pass is beside the swinging doors to the hall.

Scripts are in game/props/jazz_club/kitchen/. Everything stands at [x, z] in the club's own plan.
"""
from jazz_kit import *

GREEN_TILE, CREAM_TILE, OILCLOTH = "jazz_kitchen_tile_green", "jazz_kitchen_tile_cream", "jazz_kitchen_oilcloth"
ENAMEL, SAGE, CAST, TIN = "#e9e0c8 r0.16", "#cfd6b8 r0.5", "#1b1a1b r0.5 m0.5", "#b9bab4 r0.35 m0.85"
MAPLE, OAK, WHITE, NAVY_ENAMEL = "#c39a66 r0.6", "#8f5c2f r0.42", "#f3ead2 r0.5", "#1f2a52 r0.25"
S = "jazz_club/kitchen/"
WEST, NORTH, EAST, SOUTH = -19.83, -2.87, -14.13, 5.47 # The faces of the lining.
FACES = {"n": 0, "e": -90, "s": 180, "w": 90}
OX, OZ = -17.0, 1.3


def lining():
    """Green tile, a coral line, cream tile and plaster, laid over the walls the room shares with others."""
    parts = []

    def face(along, a, c, low=0.0, high=3.6, deep=0.02):
        for bottom, top, mat, out in ((0, 1.25, GREEN_TILE, 0), (1.25, 1.29, CORAL, 0.006), (1.29, 2.05, CREAM_TILE, 0), (2.05, 2.07, NAVY_ENAMEL, 0.004), (2.07, 3.6, CREAM, 0)):
            lo, hi = max(low, bottom), min(high, top)
            if hi - lo < 0.01 or c - a < 0.01:
                continue
            m, t = (a + c) / 2, deep + out
            if along == "e":
                parts.append(s(t, hi - lo, c - a, -14.1 - t / 2 - OX, lo, m - OZ, mat))
            elif along == "w":
                parts.append(s(t, hi - lo, c - a, -19.85 + t / 2 - OX, lo, m - OZ, mat))
            elif along == "n":
                parts.append(s(c - a, hi - lo, t, m - OX, lo, -2.9 + t / 2 - OZ, mat))
            else:
                parts.append(s(c - a, hi - lo, t, m - OX, lo, 5.5 - t / 2 - OZ, mat))
    face("e", -2.9, 5.5); face("n", -19.83, -14.12)
    face("s", -19.83, -15.92); face("s", -14.48, -14.12); face("s", -15.92, -14.48, 2.17)
    for a, c in ((-1.25, -0.35), (1.35, 2.25), (3.95, 5.48)):
        face("w", a, c)
    for a, c, sill in ((-2.88, -1.25, 0.98), (-0.35, 1.35, 0.98), (2.25, 3.95, 0.35)):
        face("w", a, c, 0, sill); face("w", a, c, 3.25)
        if sill > 0.5:
            parts.append(b(0.16, 0.03, c - a, -19.87 - OX, sill, (a + c) / 2 - OZ, CREAM_TILE))
    return prop(parts)


def bars(x, y, z, r=0.13):
    """An iron grate over a ring."""
    out = [cyl(0.15, 0.012, x, y - 0.036, z, CAST), cyl(0.06, 0.012, x, y - 0.028, z, "#3a3838 r0.5 m0.6")]
    out += [b(0.27, 0.014, 0.012, x, y - 0.014, z, CAST, turn=[0, a, 0]) for a in (0, 45, 90, 135)]
    return out + [tube([[x + sx * r, y - 0.045, z + sz * r], [x + sx * r, y - 0.007, z + sz * r]], 0.006, CAST, sides=6) for sx, sz in ((1, 0), (-1, 0), (0, 1), (0, -1))]


def range_():
    p = [hit(1.9, 0.2, 0.7, 0, 0, 0), hit(0.09, 0.9, 0.7, -0.905, 0, 0), hit(0.94, 0.9, 0.7, 0.48, 0, 0), hit(1.9, 0.19, 0.7, 0, 0.72, 0), hit(1.9, 0.6, 0.08, 0, 0.9, -0.32)]
    p += [b(1.9, 0.05, 0.68, 0, 0.13, 0, CAST, r=0.01)] + [lathe([[0, 0], [0.026, 0], [0.018, 0.02], [0.024, 0.1], [0.036, 0.13]], x, 0, z, NICKEL, sides=12) for x in (-0.88, 0.0, 0.88) for z in (-0.28, 0.28)]
    p += [b(0.07, 0.62, 0.68, -0.915, 0.18, 0, ENAMEL, r=0.02), b(0.07, 0.62, 0.68, 0.915, 0.18, 0, ENAMEL, r=0.02), b(0.05, 0.62, 0.66, 0.045, 0.18, 0, ENAMEL, r=0.01), b(1.86, 0.62, 0.03, 0, 0.18, -0.32, CAST)]
    p += [b(1.9, 0.12, 0.05, 0, 0.765, 0.33, ENAMEL, r=0.018), b(1.9, 0.014, 0.012, 0, 0.756, 0.358, NICKEL), b(1.92, 0.03, 0.72, 0, 0.878, 0, CAST, r=0.01), b(1.94, 0.016, 0.02, 0, 0.884, 0.362, NICKEL, r=0.006)]
    for x in (-0.62, -0.08, 0.46):
        for z in (0.14, -0.18):
            p += bars(x, 0.945, z)
    p += [b(0.26, 0.012, 0.56, 0.79, 0.908, 0, NICKEL, r=0.004)]
    # The open side holds roasting pans.
    p += [b(0.86, 0.012, 0.6, 0.48, 0.46, 0, "#6a6864 r0.4 m0.7")]
    for y, n in ((0.185, 3), (0.475, 2)):
        for i in range(n):
            p += [b(0.52 - i * 0.05, 0.045, 0.38, 0.48, y + i * 0.048, 0.06, CAST if i % 2 else NAVY_ENAMEL, r=0.012), b(0.1, 0.012, 0.03, 0.48, y + 0.03 + i * 0.048, 0.265, CAST, r=0.005)]
    # The back, with the warm shelf along the top of it.
    p += [b(1.9, 0.62, 0.04, 0, 0.9, -0.335, ENAMEL, r=0.012), b(1.9, 0.026, 0.3, 0, 1.5, -0.205, ENAMEL, r=0.01), b(1.9, 0.012, 0.012, 0, 1.52, -0.058, NICKEL), b(1.9, 0.012, 0.012, 0, 1.56, -0.058, NICKEL)]
    p += [tube([[x, 1.52, -0.058], [x, 1.562, -0.058]], 0.004, NICKEL, sides=6) for x in (-0.94, -0.47, 0, 0.47, 0.94)]
    p += [tube([[x, 1.32, -0.31], [x, 1.42, -0.2], [x, 1.5, -0.1]], 0.009, NICKEL, sides=7) for x in (-0.9, 0.9)]
    return prop(p, script=S + "range")


def hood():
    """Hangs with its lower edge at the origin's height, against a wall behind it."""
    sheet, line = "#d8d0b8 r0.35", COPPER_PAINT
    p = [prism([[-0.36, 0], [0.4, 0], [0.4, 0.1], [0.0, 0.62], [-0.36, 0.62]], 2.0, 0, 0, 0, sheet, turn=[0, -90, 0])]
    p += [b(2.03, 0.05, 0.022, 0, 0.02, 0.402, line, r=0.006), b(0.022, 0.05, 0.76, -1.005, 0.02, 0.02, line, r=0.006), b(0.022, 0.05, 0.76, 1.005, 0.02, 0.02, line, r=0.006), b(0.5, 0.94, 0.34, 0, 0.62, -0.19, sheet), b(0.54, 0.03, 0.37, 0, 0.62, -0.185, line)]
    p += [b(1.9, 0.004, 0.7, 0, 0.006, 0.02, "#2c2a28 r0.6")] + [lathe([[0, 0], [0.03, 0.012], [0.042, 0.04], [0.03, 0.07], [0.02, 0.075]], x, -0.06, 0.08, "#ffe6bc r0.4 g2", sides=14) for x in (-0.5, 0.5)]
    return prop(p)


def counter():
    p = [hit(1.5, 0.9, 0.6, 0, 0, 0), b(1.5, 0.045, 0.6, 0, 0.855, 0, MAPLE, r=0.008), b(1.46, 0.09, 0.03, 0, 0.765, 0.27, SAGE), b(1.46, 0.03, 0.54, 0, 0.42, 0, SAGE), b(1.46, 0.03, 0.54, 0, 0.1, 0, SAGE)]
    p += [b(0.06, 0.855, 0.06, x, 0, z, SAGE, r=0.008) for x in (-0.72, 0.72) for z in (-0.27, 0.27)]
    # Crocks, a colander and flour sacks below.
    for x, y, r, h, m in ((-0.5, 0.45, 0.13, 0.24, "#c9b48c r0.35"), (-0.2, 0.45, 0.1, 0.18, "#c9b48c r0.35"), (0.42, 0.13, 0.15, 0.24, "#8a4330 r0.4")):
        p += [lathe([[0, 0], [r * .85, 0], [r, h * .2], [r, h * .8], [r * .88, h * .95], [r * .95, h], [r * .8, h], [r * .8, h * .85], [0, h * .85]], x, y, 0.05, m, sides=22), lathe([[r * .995, h * .55], [r * 1.012, h * .57], [r * 1.012, h * .62], [r * .995, h * .64]], x, y, 0.05, NAVY_ENAMEL, sides=22)]
    p += [lathe([[0, 0], [0.09, 0], [0.17, 0.13], [0.185, 0.135], [0.16, 0.13], [0.08, 0.012], [0, 0.012]], 0.35, 0.45, 0.05, TIN), b(0.36, 0.24, 0.3, -0.45, 0.13, 0.03, "#e4d8ba r0.95", r=0.07), b(0.32, 0.2, 0.28, -0.05, 0.13, 0.03, "#e4d8ba r0.95", r=0.07), b(0.2, 0.06, 0.004, -0.45, 0.24, 0.18, "#a83c28 r0.9"), b(0.18, 0.05, 0.004, -0.05, 0.22, 0.17, "#1c2a5a r0.9")]
    # The shelf for spices and cups.
    p += [b(1.44, 0.028, 0.24, 0, 1.39, -0.18, SAGE, r=0.006)] + [prism([[0, 0], [0.2, 0.19], [0.2, 0.21], [0, 0.21]], 0.03, x, 1.18, -0.3, SAGE, turn=[0, -90, 0]) for x in (-0.66, 0.66)]
    return prop(p, script=S + "counter")


def spices():
    p = [b(1.3, 0.02, 0.15, 0, 0, 0, SAGE), b(1.3, 0.02, 0.15, 0, 0.24, 0, SAGE), b(1.34, 0.02, 0.17, 0, 0.46, 0, SAGE, r=0.005), b(0.02, 0.46, 0.15, -0.65, 0, 0, SAGE), b(0.02, 0.46, 0.15, 0.65, 0, 0, SAGE), b(1.3, 0.46, 0.012, 0, 0, -0.07, SAGE)]
    p += [b(1.3, 0.008, 0.008, 0, y, 0.07, COPPER_PAINT) for y in (0.045, 0.285)]
    return prop(p, script=S + "spices")


def table():
    p = [hit(2.2, 0.9, 1.0, 0, 0, 0), b(2.2, 0.06, 1.0, 0, 0.84, 0, MAPLE, r=0.01), b(2.0, 0.1, 0.84, 0, 0.74, 0, SAGE)]
    p += [lathe([[0, 0], [0.03, 0], [0.036, 0.05], [0.03, 0.09], [0.045, 0.2], [0.046, 0.4], [0.034, 0.58], [0.05, 0.64], [0.05, 0.74]], x, 0, z, SAGE, sides=14) for x in (-0.98, 0.98) for z in (-0.4, 0.4)]
    p += [b(1.96, 0.025, 0.8, 0, 0.2, 0, SAGE)]
    p += [b(0.4, 0.26, 0.5, -0.65, 0.225, 0, "#e4d8ba r0.95", r=0.09), b(0.38, 0.22, 0.46, -0.6, 0.45, 0.03, "#dccfae r0.95", r=0.09), b(0.24, 0.1, 0.004, -0.65, 0.31, 0.251, "#a83c28 r0.9")]
    for x, r, h in ((-0.08, 0.17, 0.2), (0.32, 0.15, 0.24), (0.7, 0.18, 0.16)):
        p += [lathe([[0, 0], [r * .95, 0], [r, 0.01], [r, h], [r * 1.05, h + 0.004], [r * .94, h + 0.004], [r * .93, 0.012], [0, 0.01]], x, 0.225, 0, COPPER_PAINT if x != 0.32 else NAVY_ENAMEL, sides=26), tube([[-r, h * .75, -0.05], [-r - 0.045, h * .78, -0.045], [-r - 0.045, h * .78, 0.045], [-r, h * .75, 0.05]], 0.007, BRASS_PAINT, x, 0.225, 0), tube([[r, h * .75, -0.05], [r + 0.045, h * .78, -0.045], [r + 0.045, h * .78, 0.045], [r, h * .75, 0.05]], 0.007, BRASS_PAINT, x, 0.225, 0)]
    return prop(p, script=S + "table")


def pan_rail():
    p = [tube([[-1.0, 0.03, 0], [1.0, 0.03, 0]], 0.013, CAST), tube([[-1.0, 0.03, -0.4], [1.0, 0.03, -0.4]], 0.013, CAST), tube([[-1.0, 0.03, 0], [-1.0, 0.03, -0.4]], 0.013, CAST), tube([[1.0, 0.03, 0], [1.0, 0.03, -0.4]], 0.013, CAST)]
    p += [tube([[x, 0.03, z], [x, 1.15, z]], 0.006, CAST, sides=6) for x in (-0.95, 0.95) for z in (0, -0.4)]
    # Sieves, a skimmer and a ladle on the far side.
    for i, x in enumerate((-0.7, -0.35, 0.05, 0.4, 0.75)):
        long = 0.3 + 0.04 * (i % 2)
        p += [tube([[x, 0.05, -0.4], [x, 0.0, -0.412], [x, -long, -0.4]], 0.005, TIN, sides=6), lathe([[0, 0], [0.03, 0.004], [0.055, 0.024], [0.058, 0.03], [0.05, 0.026], [0, 0.01]], x, -long - 0.05, -0.4, TIN if i % 2 else COPPER_PAINT, sides=18, turn=[70, 0, 0])]
    return {**prop(p), "script": "res://game/props/hotel/kitchen_pans.gd"}


def cabinet(w, h, d, low, shelves, mat, walls=0.03, back=None, extra=()):
    """A hollow cupboard: solid sides, back, top and shelves, with its front open for doors made by its script."""
    p = [s(walls, h - low, d, x * (w - walls) / 2, low, 0, mat) for x in (-1, 1)] + [s(w, h - low, 0.02, 0, low, -d / 2 + 0.01, back or mat), s(w, 0.03, d, 0, h - 0.03, 0, mat), s(w, 0.03, d, 0, low, 0, mat)]
    return p + [s(w - 2 * walls, 0.018, d - 0.05, 0, y, -0.015, mat) for y in shelves] + list(extra)


def fridge():
    white, coil = "#ece4cf r0.14", "#e2d9c2 r0.3"
    p = cabinet(0.86, 1.5, 0.66, 0.2, (0.6, 1.1), white, 0.05)
    p += [b(0.88, 0.05, 0.68, 0, 1.49, 0, white, r=0.02)] + [tube([[0, 0.2, 0], [0, 0.1, 0], [x * 0.03, 0.0, z * 0.03]], 0.018, white, x * 0.36, 0, z * 0.26) for x in (-1, 1) for z in (-1, 1)]
    p += [b(0.77, 0.004, 0.55, 0, 0.231, 0, "#dfe4dc r0.3")]
    for i in range(9): # The works on top, in their drum.
        p += [lathe([[0.2, 0], [0.245, 0], [0.245, 0.014], [0.2, 0.014]], 0, 1.56 + i * 0.03, 0, coil, sides=28)]
    p += [cyl(0.42, 0.27, 0, 1.55, 0, coil), lathe([[0.2, 0], [0.25, 0.0], [0.23, 0.05], [0.12, 0.085], [0, 0.09]], 0, 1.83, 0, white, sides=28)]
    return prop(p, script=S + "cupboard", merge=True)


def icebox():
    p = cabinet(0.98, 1.28, 0.5, 0.12, (0.73,), OAK, 0.03, "#b9bab4 r0.4 m0.6")
    p += [s(0.02, 0.5, 0.45, 0, 0.75, -0.01, "#b9bab4 r0.4 m0.6"), b(1.02, 0.035, 0.54, 0, 1.262, 0, OAK, r=0.01), b(0.98, 0.05, 0.02, 0, 0.12, 0.25, OAK), b(0.98, 0.04, 0.02, 0, 0.715, 0.25, OAK), b(0.98, 0.05, 0.02, 0, 1.215, 0.25, OAK), b(0.03, 1.1, 0.02, 0, 0.14, 0.249, OAK)]
    p += [b(0.07, 0.12, 0.07, x, 0, z, OAK, r=0.01) for x in (-0.44, 0.44) for z in (-0.2, 0.2)]
    p += [b(0.36, 0.05, 0.3, 0.0, 0.004, 0.03, TIN, r=0.012), b(0.26, 0.055, 0.005, 0, 1.217, 0.262, BRASS_PAINT)] # The drip pan, and the maker's plate.
    return prop(p, script=S + "cupboard", merge=True)


def pie_safe():
    paint = "#5f7d66 r0.55"
    p = cabinet(0.86, 1.52, 0.42, 0.28, (0.71, 1.09), paint, 0.03)
    p += [b(0.05, 0.3, 0.05, x, 0, z, paint, r=0.008) for x in (-0.4, 0.4) for z in (-0.18, 0.18)] + [b(0.9, 0.03, 0.46, 0, 1.51, 0, paint, r=0.008), b(0.86, 0.04, 0.02, 0, 0.29, 0.21, paint), b(0.86, 0.04, 0.02, 0, 1.46, 0.21, paint)]
    p += [b(0.44, 0.06, 0.28, 0.12, 1.54, 0, "#b98a56 r0.8", r=0.02), lathe([[0, 0], [0.06, 0], [0.09, 0.05], [0.09, 0.14], [0.05, 0.2], [0.055, 0.22], [0.04, 0.22], [0, 0.2]], -0.26, 1.54, 0.0, "#c9b48c r0.35")]
    p += [tube([[0.1 - 0.16, 0, 0], [0.1 - 0.14, 0.16, 0], [0.1, 0.22, 0], [0.24, 0.16, 0], [0.26, 0, 0]], 0.008, "#8a6238 r0.8", 0.02, 1.6, 0)]
    return prop(p, script=S + "cupboard", merge=True)


def dresser():
    p = cabinet(0.86, 1.92, 0.36, 0.86, (1.262, 1.582), SAGE, 0.03) + [hit(0.86, 0.86, 0.36, 0, 0, 0), b(0.92, 0.035, 0.4, 0, 1.9, 0, SAGE, r=0.01), b(0.9, 0.03, 0.42, 0, 0.86, 0.01, MAPLE, r=0.008), s(0.8, 0.012, 0.3, 0, 0.962, -0.02, SAGE), b(0.86, 0.07, 0.02, 0, 0.89, 0.17, SAGE), b(0.86, 0.05, 0.02, 0, 1.87, 0.17, SAGE)]
    p += [b(0.05, 0.86, 0.05, x, 0, z, SAGE, r=0.006) for x in (-0.4, 0.4) for z in (-0.15, 0.15)] + [b(0.8, 0.02, 0.32, 0, 0.14, 0, SAGE), b(0.8, 0.02, 0.32, 0, 0.5, 0, SAGE), b(0.8, 0.86, 0.012, 0, 0, -0.17, SAGE)]
    p += [lathe([[0, 0], [0.07, 0], [0.09, 0.02], [0.14, 0.08], [0.145, 0.12], [0.13, 0.125], [0.05, 0.17], [0.012, 0.18], [0.02, 0.2], [0, 0.21]], -0.18, 0.52, 0, "#efe8d6 r0.16"), lathe([[0, 0], [0.09, 0], [0.12, 0.05], [0.09, 0.13], [0.06, 0.16], [0.07, 0.2], [0.05, 0.2], [0, 0.16]], 0.2, 0.52, 0, "#efe8d6 r0.16")]
    p += [lathe([[0, 0], [0.09, 0], [0.17, 0.02], [0.175, 0.026], [0.09, 0.01], [0, 0.01]], 0, 0.16 + i * 0.013, 0, "#efe8d6 r0.16") for i in range(7)] + [lathe([[0.165, 0.0185], [0.1755, 0.0215], [0.1755, 0.0265], [0.165, 0.0235]], 0, 0.16 + i * 0.013, 0, NAVY_ENAMEL) for i in range(7)]
    return prop(p, script=S + "cupboard", merge=True)


def lift():
    p = [s(0.98, 0.94, 0.28, 0, 0, 0, SAGE), s(0.98, 0.66, 0.28, 0, 1.56, 0, SAGE), s(0.18, 0.64, 0.28, -0.4, 0.93, 0, SAGE), s(0.18, 0.64, 0.28, 0.4, 0.93, 0, SAGE), s(0.64, 0.64, 0.02, 0, 0.93, -0.13, "#2c2620 r0.9")]
    p += [b(0.8, 0.04, 0.05, 0, 0.9, 0.15, MAPLE, r=0.008), b(1.02, 0.05, 0.32, 0, 2.2, 0, SAGE, r=0.01), b(0.7, 0.55, 0.012, 0, 0.2, 0.142, "#bcc5a2 r0.5", r=0.005), lathe([[0, 0], [0.05, 0], [0.055, 0.008], [0.05, 0.022], [0.055, 0.03], [0, 0.03]], 0.4, 1.76, 0.165, BRASS_PAINT, turn=[90, 0, 0], sides=18), b(0.05, 0.1, 0.03, 0.4, 1.74, 0.145, CAST, r=0.006)]
    p += [tube([[-0.36, y, 0.133], [-0.36, y + 0.9, 0.133]], 0.005, BRASS_PAINT, sides=6) for y in (0.94,)] + [tube([[0.33, 0.94, 0.133], [0.33, 1.84, 0.133]], 0.005, BRASS_PAINT, sides=6)]
    return prop(p, script=S + "lift")


def bench():
    p = [hit(1.5, 0.9, 0.5, 0, 0, 0), b(1.5, 0.045, 0.5, 0, 0.855, 0, MAPLE, r=0.008), b(1.46, 0.08, 0.03, 0, 0.775, 0.22, SAGE), b(1.46, 0.03, 0.44, 0, 0.2, 0, SAGE)] + [b(0.06, 0.855, 0.06, x, 0, z, SAGE, r=0.008) for x in (-0.72, 0.72) for z in (-0.22, 0.22)]
    p += [b(0.4, 0.25, 0.32, -0.45, 0.23, 0, "#a88452 r0.85", r=0.01)] + [sph(0.09, 0.065, 0.07, -0.45 + 0.09 * (i % 4 - 1.5), 0.47 + 0.02 * (i % 2), -0.07 + 0.09 * (i // 4), "#a8834e r0.85", sides=10) for i in range(8)]
    p += [lathe([[0, 0], [0.13, 0], [0.135, 0.3], [0.14, 0.31], [0.14, 0.33], [0, 0.34]], 0.08, 0.23, 0, "#c23a28 r0.35 m0.2"), b(0.16, 0.09, 0.004, 0.08, 0.35, 0.137, "#f0e4c4 r0.6"), lathe([[0, 0], [0.12, 0], [0.16, 0.12], [0.16, 0.22], [0.15, 0.24], [0.14, 0.24], [0.14, 0.13], [0, 0.02]], 0.48, 0.23, 0, NAVY_ENAMEL)]
    return prop(p)


def mill():
    """The coffee mill: an oak box, a brass hopper full of beans."""
    p = [b(0.18, 0.018, 0.18, 0, 0, 0, OAK, r=0.005), b(0.15, 0.11, 0.15, 0, 0.018, -0.006, OAK, r=0.004), b(0.18, 0.016, 0.18, 0, 0.128, 0, OAK, r=0.005), lathe([[0, 0], [0.035, 0], [0.04, 0.02], [0.075, 0.075], [0.078, 0.078], [0.068, 0.076], [0, 0.03]], 0, 0.144, 0, BRASS_PAINT), sph(0.13, 0.03, 0.13, 0, 0.2, 0, "#3a2012 r0.45")]
    p += [sph(0.012, 0.008, 0.009, 0.045 * math.cos(i * 2.4) * (0.3 + 0.1 * (i % 7)), 0.2265 - 0.0008 * (i % 7) ** 2 * 0.4, 0.045 * math.sin(i * 2.4) * (0.3 + 0.1 * (i % 7)), "#2c170c r0.35", sides=6) for i in range(18)] + [cyl(0.01, 0.1, 0, 0.16, 0, BRASS_PAINT)]
    return prop(p, script=S + "crank")


def grinder():
    cast = "#a9aaa4 r0.4 m0.85"
    p = [b(0.05, 0.16, 0.05, 0, 0.0, 0, cast, r=0.012), b(0.09, 0.02, 0.1, 0, 0, 0, cast, r=0.006), sph(0.13, 0.13, 0.2, 0, 0.2, 0.0, cast), lathe([[0.03, 0], [0.034, 0.06], [0.08, 0.14], [0.085, 0.145], [0.075, 0.14], [0.026, 0.06]], 0, 0.3, 0.0, cast), lathe([[0, 0], [0.05, 0], [0.056, 0.01], [0.056, 0.03], [0.045, 0.036], [0, 0.036]], 0, 0.25, -0.115, cast, turn=[90, 0, 0])]
    p += [cyl(0.009, 0.002, 0.02 * math.cos(i * 1.05) * (1 + i % 2), 0.268 + 0.02 * math.sin(i * 1.05) * (1 + i % 2), -0.134, "#1a1818 r0.9", turn=[90, 0, 0]) for i in range(8)] + [cyl(0.03, 0.05, 0, 0.245, 0.11, cast, turn=[90, 0, 0])]
    return prop(p, script=S + "crank")


def bread_box():
    p = [s(0.44, 0.012, 0.25, 0, 0, 0, ENAMEL), s(0.012, 0.21, 0.25, -0.214, 0, 0, ENAMEL), s(0.012, 0.21, 0.25, 0.214, 0, 0, ENAMEL), s(0.44, 0.21, 0.01, 0, 0, -0.12, ENAMEL), b(0.44, 0.016, 0.25, 0, 0.205, 0, ENAMEL, r=0.006), b(0.3, 0.018, 0.17, -0.04, 0.012, 0, "#b98a56 r0.8")]
    p += [b(0.445, 0.014, 0.252, 0, 0.18, -0.001, CORAL)]
    return prop(p, script=S + "cupboard", merge=True)


def sink():
    p = [hit(2.4, 0.6, 0.56, 0, 0, 0), s(2.4, 0.32, 0.03, 0, 0.6, 0.265, ENAMEL, r=0.012), s(2.4, 0.34, 0.03, 0, 0.6, -0.265, ENAMEL)] + [s(0.03, 0.31, 0.5, x, 0.59, 0, ENAMEL) for x in (-0.62, 0.0, 0.62)] + [s(1.24, 0.02, 0.5, 0, 0.6, 0, ENAMEL)]
    p += [b(2.42, 0.026, 0.045, 0, 0.898, 0.265, ENAMEL, r=0.012), b(2.4, 0.1, 0.02, 0, 0.92, -0.27, ENAMEL, r=0.006)]
    for x in (-0.91, 0.91): # Draining boards, ribbed.
        p += [s(0.58, 0.04, 0.5, x, 0.85, 0, ENAMEL)] + [b(0.012, 0.007, 0.44, x + (i - 5) * 0.05, 0.889, 0, ENAMEL, r=0.003) for i in range(11)]
    p += [cyl(0.07, 0.006, x, 0.62, 0.02, NICKEL) for x in (-0.32, 0.32)] + [tube([[x, 0.6, 0], [x, 0.42, 0], [x + 0.05, 0.36, 0], [x + 0.1, 0.42, -0.05], [x + 0.1, 0.42, -0.26]], 0.022, NICKEL, sides=10) for x in (-0.32, 0.32)]
    p += [lathe([[0, 0], [0.04, 0], [0.026, 0.03], [0.03, 0.1], [0.024, 0.3], [0.036, 0.56], [0.045, 0.6]], x, 0, z, ENAMEL, sides=16) for x in (-1.1, 0, 1.1) for z in (-0.2, 0.2)]
    p += [b(0.05, 0.02, 0.09, 0.0, 0.92, 0.18, "#e8dca8 r0.5", r=0.008), lathe([[0, 0], [0.14, 0], [0.17, 0.26], [0.175, 0.265], [0.165, 0.265], [0.13, 0.015], [0, 0.015]], 0.75, 0, 0.02, TIN), b(0.3, 0.26, 0.2, -0.75, 0, 0, "#a88452 r0.85", r=0.01)]
    p += [b(0.42, 0.012, 0.012, -0.0, 0.7, 0.3, NICKEL), b(0.34, 0.3, 0.012, 0.0, 0.41, 0.302, "#f3ead2 r0.95", r=0.004), b(0.341, 0.03, 0.0135, 0.0, 0.46, 0.302, CORAL)] # A towel on its bar.
    return prop(p, script=S + "sink")


def dining():
    p = [hit(0.8, 0.76, 1.5, 0, 0, 0), b(0.8, 0.03, 1.5, 0, 0.72, 0, WOOD, r=0.008), b(0.82, 0.012, 1.52, 0, 0.752, 0, OILCLOTH, r=0.005)]
    p += [b(0.006, 0.13, 1.52, x, 0.63, 0, OILCLOTH) for x in (-0.411, 0.411)] + [b(0.82, 0.13, 0.006, 0, 0.63, z, OILCLOTH) for z in (-0.761, 0.761)]
    p += [b(0.05, 0.72, 0.05, x, 0, z, SAGE, r=0.008) for x in (-0.35, 0.35) for z in (-0.68, 0.68)]
    # Salt, pepper, sugar and a jelly jar of flowers against the window.
    p += [lathe([[0, 0], [0.018, 0], [0.022, 0.03], [0.018, 0.06], [0.014, 0.075], [0, 0.078]], -0.3, 0.764, z, m, sides=14) for z, m in ((-0.12, "#efe8d6 r0.2"), (-0.06, "#d9694f r0.3"))] + [lathe([[0, 0], [0.034, 0], [0.036, 0.07], [0.03, 0.09], [0.03, 0.1], [0, 0.102]], -0.3, 0.764, 0.05, "#e8e4d8 r0.15", sides=16), lathe([[0, 0], [0.03, 0], [0.033, 0.09], [0.03, 0.09], [0.027, 0.006], [0, 0.006]], -0.29, 0.764, 0.17, "#dfeaea r0.05 a0.35", sides=16)]
    for i in range(5):
        x, z, h = 0.03 * math.cos(i * 1.3), 0.03 * math.sin(i * 1.3), 0.17 + 0.02 * (i % 3)
        p += [tube([[0, 0.01, 0], [x * .6, h * .6, z * .6], [x, h, z]], 0.0022, "#4e7a3a r0.7", -0.29, 0.764, 0.17, sides=5), sph(0.038, 0.022, 0.038, -0.29 + x, 0.764 + h - 0.008, 0.17 + z, ["#d9694f r0.8", "#f3ead2 r0.8"][i % 2], sides=9), sph(0.013, 0.012, 0.013, -0.29 + x, 0.764 + h + 0.008, 0.17 + z, "#d0a030 r0.8", sides=7)]
    return prop(p, script=S + "dining", merge=True)


def chair():
    m = "#22284a r0.45"
    p = [hit(0.42, 0.47, 0.42, 0, 0, 0), b(0.42, 0.03, 0.41, 0, 0.425, 0, m, r=0.012), b(0.37, 0.03, 0.36, 0, 0.45, 0, "#d9694f r0.5", r=0.014)]
    p += [tube([[x * 0.17, 0.43, 0.17], [x * 0.19, 0, 0.19]], 0.015, m) for x in (-1, 1)] + [tube([[x * 0.17, 0, -0.21], [x * 0.17, 0.44, -0.18], [x * 0.165, 0.7, -0.2], [x * 0.15, 0.9, -0.245]], 0.015, m) for x in (-1, 1)]
    p += [tube([[-0.18, 0.2, 0.18], [0.18, 0.2, 0.18]], 0.009, m), tube([[-0.18, 0.24, -0.19], [0.18, 0.24, -0.19]], 0.009, m), b(0.34, 0.07, 0.018, 0, 0.82, -0.235, m, r=0.008, turn=[-12, 0, 0]), b(0.32, 0.045, 0.016, 0, 0.64, -0.2, m, r=0.007, turn=[-6, 0, 0])]
    return prop(p, seats=[{"at": [0, 0.48, 0], "yaw": 0, "size": [0.46, 0.92, 0.46]}])


def stool():
    m = "#22284a r0.45"
    p = [hit(0.36, 0.62, 0.36, 0, 0, 0), lathe([[0, 0], [0.16, 0], [0.175, 0.012], [0.175, 0.028], [0.15, 0.036], [0, 0.03]], 0, 0.585, 0, "#d9694f r0.5")] + [tube([[x * .11, 0.59, z * .11], [x * .18, 0, z * .18]], 0.016, m) for x in (-1, 1) for z in (-1, 1)]
    p += [tube([[-0.15, 0.25, z * .15], [0.15, 0.25, z * .15]], 0.009, m) for z in (-1, 1)] + [tube([[z * .155, 0.2, -0.155], [z * .155, 0.2, 0.155]], 0.009, m) for z in (-1, 1)]
    return prop(p, seats=[{"at": [0, 0.62, 0], "yaw": 0, "size": [0.4, 0.8, 0.4]}])


def pass_():
    p = [hit(1.7, 0.94, 0.5, 0, 0, 0), b(1.7, 0.04, 0.5, 0, 0.9, 0, NICKEL, r=0.008), b(1.62, 0.86, 0.02, 0, 0.04, 0.18, SAGE), b(1.7, 0.86, 0.02, 0, 0.02, -0.2, SAGE)] + [b(0.06, 0.9, 0.46, x, 0, -0.01, SAGE) for x in (-0.82, 0.82)]
    p += [b(0.045, 0.7, 0.012, -0.72 + i * 0.12, 0.12, 0.193, "#bcc5a2 r0.5", r=0.004) for i in range(13)] + [b(1.64, 0.03, 0.03, 0, y, 0.2, COPPER_PAINT, r=0.008) for y in (0.1, 0.83)]
    # The hatch: a deep frame round the shutter, and the rail the slips hang from.
    p += [s(0.14, 0.72, 0.22, x, 0.94, -0.14, SAGE) for x in (-0.76, 0.76)] + [s(1.66, 0.34, 0.22, 0, 1.52, -0.14, SAGE), b(1.38, 0.62, 0.01, 0, 0.94, -0.21, "#2c2620 r0.9"), b(1.72, 0.03, 0.32, 0, 1.86, -0.09, SAGE, r=0.008)]
    p += [b(1.4, 0.024, 0.014, 0, 1.805, -0.022, NICKEL, r=0.005)] + [sph(0.018, 0.018, 0.012, -0.42 + i * 0.42, 1.8, -0.008, CORAL, sides=8) for i in range(3)]
    p += [lathe([[0, 0], [0.07, 0], [0.09, 0.02], [0.095, 0.1], [0.09, 0.1], [0.08, 0.02], [0, 0.012]], -0.58, 1.89, -0.08, COPPER_PAINT), lathe([[0, 0], [0.11, 0], [0.12, 0.2], [0.125, 0.21], [0.11, 0.21], [0, 0.18]], 0.45, 1.89, -0.08, NAVY_ENAMEL)]
    return prop(p, script=S + "pass")


def doors():
    trim = SAGE
    p = [s(0.05, 2.15, 0.26, x, 0, 0, trim) for x in (-0.715, 0.715)] + [b(1.48, 0.06, 0.26, 0, 2.115, 0, trim)]
    p += [b(0.09, 2.17, 0.02, x * 0.735, 0, z, trim, r=0.005) for x in (-1, 1) for z in (-0.135, 0.135)] + [b(1.6, 0.1, 0.022, 0, 2.17, z, trim, r=0.005) for z in (-0.135, 0.135)] + [b(1.38, 0.006, 0.24, 0, 0, 0, BRASS_PAINT)]
    return prop(p, script=S + "doors")


def pendant():
    """A milk glass globe on a rod, with its foot at the lowest point of the glass."""
    return prop([lathe([[0, 0], [0.07, 0.01], [0.14, 0.06], [0.165, 0.13], [0.14, 0.2], [0.08, 0.24], [0.06, 0.245]], 0, 0, 0, "#fff0d2 r0.3 g1.3"), lathe([[0.055, 0], [0.07, 0], [0.07, 0.03], [0.03, 0.05], [0.012, 0.09], [0.012, 0.55], [0.05, 0.57], [0.06, 0.6]], 0, 0.235, 0, COPPER_PAINT)])


def valance():
    """A short checked curtain on a rod, across the top of a window. Its origin is on the rod."""
    n = 22
    p = [tube([[-0.92, 0, 0], [0.92, 0, 0]], 0.009, BRASS_PAINT), sph(0.03, 0.03, 0.03, -0.93, -0.015, 0, BRASS_PAINT, sides=10), sph(0.03, 0.03, 0.03, 0.93, -0.015, 0, BRASS_PAINT, sides=10)]
    for i in range(n):
        p.append(b(0.088, 0.3 + 0.012 * (i % 2), 0.006, (i - (n - 1) / 2) * 0.083, -0.29, 0.012 if i % 2 else -0.004, OILCLOTH, turn=[0, 16 if i % 2 else -16, 0]))
    return prop(p)


def irons():
    """Three black pans on hooks."""
    p = [b(1.0, 0.06, 0.02, 0, 0.0, 0.01, OAK, r=0.005)]
    for x, r in ((-0.34, 0.15), (0.02, 0.125), (0.33, 0.1)):
        p += [tube([[0, 0.035, 0.015], [0, 0.03, 0.05], [0, 0.05, 0.055]], 0.005, CAST, x, 0, 0), b(0.026, 0.17, 0.014, x, -0.14, 0.045, CAST, r=0.006), lathe([[0, 0], [r * .85, 0], [r, 0.045], [r * 1.02, 0.047], [r * .95, 0.047], [r * .8, 0.007], [0, 0.007]], x, -0.14 - r - 0.02, 0.035, CAST, turn=[90, 0, 0])]
    return prop(p, script="hotel/kitchen_peek")


def bucket(paint, inside, handle=True):
    p = [hit(0.3, 0.3, 0.3, 0, 0, 0), lathe([[0.1, 0], [0.105, 0], [0.142, 0.27], [0.148, 0.275], [0.138, 0.275], [0.1, 0.02], [0, 0.02]], 0, 0, 0, paint), lathe([[0, 0.22], [0.131, 0.22]], 0, 0, 0, inside), tube([[-0.142, 0.26, 0], [-0.13, 0.4, 0.03], [0, 0.46, 0.05], [0.13, 0.4, 0.03], [0.142, 0.26, 0]], 0.005, TIN)]
    return p


def crate():
    """Empties for the milkman and for whoever Sal knows."""
    p = [hit(0.44, 0.3, 0.34, 0, 0, 0), s(0.44, 0.012, 0.34, 0, 0, 0, "#a88452 r0.85")] + [b(0.44, 0.075, 0.012, 0, y, z, "#a88452 r0.85", r=0.002) for y in (0.015, 0.11, 0.205) for z in (-0.164, 0.164)] + [b(0.012, 0.075, 0.33, x, y, 0, "#96733f r0.85", r=0.002) for y in (0.015, 0.11, 0.205) for x in (-0.214, 0.214)]
    p += [b(0.03, 0.28, 0.02, x, 0, z, "#8a6a42 r0.85") for x in (-0.2, 0.2) for z in (-0.15, 0.15)] + [b(0.2, 0.05, 0.004, 0, 0.122, 0.172, CORAL)]
    for i in range(12):
        x, z, milk = -0.15 + (i % 4) * 0.1, -0.1 + (i // 4) * 0.1, i % 5 != 2
        p += [lathe([[0, 0], [0.038, 0], [0.041, 0.006], [0.041, 0.13], [0.021, 0.19], [0.021, 0.214], [0.025, 0.218], [0.025, 0.23], [0.019, 0.23], [0.018, 0.2], [0, 0.2]] if milk else [[0, 0], [0.031, 0], [0.033, 0.005], [0.033, 0.13], [0.014, 0.19], [0.014, 0.235], [0.01, 0.235], [0, 0.22]], x, 0.014, z, "#dfeaea r0.06 a0.4" if milk else "#3a5a34 r0.06 a0.88", sides=14)]
    return prop(p, script="hotel/kitchen_peek")


PROPS = {
    "jazz_kitchen_lining": lining(), "jazz_kitchen_range": range_(), "jazz_kitchen_hood": hood(), "jazz_kitchen_counter": counter(), "jazz_kitchen_spices": spices(),
    "jazz_kitchen_table": table(), "jazz_kitchen_pans": pan_rail(), "jazz_kitchen_fridge": fridge(), "jazz_kitchen_icebox": icebox(), "jazz_kitchen_pie_safe": pie_safe(),
    "jazz_kitchen_dresser": dresser(), "jazz_kitchen_lift": lift(), "jazz_kitchen_bench": bench(), "jazz_kitchen_mill": mill(), "jazz_kitchen_grinder": grinder(),
    "jazz_kitchen_bread_box": bread_box(), "jazz_kitchen_sink": sink(), "jazz_kitchen_dining": dining(), "jazz_kitchen_chair": chair(), "jazz_kitchen_stool": stool(),
    "jazz_kitchen_pass": pass_(), "jazz_kitchen_doors": doors(), "jazz_kitchen_clock": prop([], script=S + "clock"), "jazz_kitchen_pendant": pendant(), "jazz_kitchen_valance": valance(), "jazz_kitchen_irons": irons(),
    "jazz_kitchen_tuesday": prop([], script=S + "tuesday"),
    "jazz_kitchen_radio": prop([b(0.3, 0.19, 0.15, 0, 0.012, 0, "#8a2f22 r0.25", r=0.03), b(0.1, 0.1, 0.006, -0.075, 0.05, 0.073, "#c9a878 r0.95", r=0.003), cyl(0.112, 0.006, 0.075, 0.0965, 0.0765, "#e6dabd r0.3", turn=[90, 0, 0]), cyl(0.095, 0.004, 0.075, 0.0985, 0.0785, "#5a3a1c r0.4", turn=[90, 0, 0])]
                               + [b(0.004, 0.1, 0.004, -0.115 + i * 0.016, 0.05, 0.077, "#8a2f22 r0.25") for i in range(6)] + [b(0.05, 0.014, 0.1, x, 0, 0, "#1a1416 r0.5") for x in (-0.1, 0.1)] + [tube([[-0.08, 0.2, 0], [-0.07, 0.235, 0], [0.07, 0.235, 0], [0.08, 0.2, 0]], 0.006, "#e6dabd r0.3")], script=S + "radio"),
    "jazz_kitchen_wear": prop([b(0.8, 0.07, 0.02, 0, 1.62, 0.01, OAK, r=0.006)] + [tube([[0, 0, 0.01], [0, -0.01, 0.06], [0, 0.025, 0.075]], 0.006, BRASS_PAINT, x, 1.65, 0) for x in (-0.2, 0.2)], script=S + "wear"),
    "jazz_kitchen_chalkboard": prop([b(0.96, 1.06, 0.018, 0, -0.53, 0.0, "#232a28 r0.85")] + [b(1.0, 0.045, 0.034, 0, y, 0.006, OAK, r=0.006) for y in (-0.55, 0.505)] + [b(0.045, 1.1, 0.034, x, -0.55, 0.006, OAK, r=0.006) for x in (-0.48, 0.48)] + [b(0.5, 0.012, 0.05, 0, -0.56, 0.035, OAK), b(0.06, 0.01, 0.01, -0.1, -0.548, 0.04, "#f6f2e6 r0.9"), b(0.04, 0.01, 0.01, 0.02, -0.548, 0.045, "#d9694f r0.9")], script=S + "chalkboard"),
    "jazz_kitchen_fire_bucket": prop([b(0.1, 0.16, 0.02, 0, 0.42, -0.14, OAK)] + bucket("#a02418 r0.35", "#b8a070 r1"), script="hotel/kitchen_peek"),
    "jazz_kitchen_crate": crate(),
    "jazz_kitchen_mat": prop([b(2.6, 0.012, 0.72, 0, 0, 0, "#1f2542 r0.95", r=0.005), b(2.6, 0.0135, 0.05, 0, 0, 0.27, "#d9694f r0.95"), b(2.6, 0.0135, 0.05, 0, 0, -0.27, "#d9694f r0.95")], merge=True),
    "jazz_kitchen_poster": prop([], script="penthouse/salon_picture"),
    "jazz_kitchen_salt": prop([lathe([[0, 0], [0.05, 0], [0.055, 0.01], [0.055, 0.12], [0.05, 0.125], [0, 0.125]], 0, 0, 0, "#c9b48c r0.35"), lathe([[0.0545, 0.05], [0.056, 0.053], [0.056, 0.07], [0.0545, 0.073]], 0, 0, 0, NAVY_ENAMEL), b(0.1, 0.012, 0.1, 0, 0.125, 0, OAK, r=0.004)], script="hotel/kitchen_peek"),
}


def against(side, at, deep=0.0):
    """Where something stands with its back to a wall: x, z and yaw. `at` is along the wall and `deep` is half its depth."""
    return {"n": (at, NORTH + deep, 0), "s": (at, SOUTH - deep, 180), "e": (EAST - deep, at, -90), "w": (WEST + deep, at, 90)}[side]


def place():
    A = against

    def at(id, prop_, where, y=None, /, **k):
        return P("kitchen_" + id, prop_, where[0], where[1], where[2], y, **k)

    def words_(id, where, y, text, **k):
        return at(id, "document", where, y, text="jazz_kitchen/" + text, **{"standing": True, **k})

    def poster(id, where, y, name, w, h):
        return at(id, "jazz_kitchen_poster", where, y, texture=f"res://art/textures/jazz_kitchen/{name}.jpg", width=w, height=h, framed=False)
    q = [P("kitchen_lining", "jazz_kitchen_lining", OX, OZ), P("kitchen_doors", "jazz_kitchen_doors", -15.2, 5.6)]
    # East: the range, the counter and the pie safe.
    q += [at("range", "jazz_kitchen_range", A("e", -0.35, 0.36)), at("hood", "jazz_kitchen_hood", A("e", -0.35, 0.36), 2.04), at("tuesday", "jazz_kitchen_tuesday", A("e", 0.2, 0.15), 1.526),
          at("salt", "jazz_kitchen_salt", A("e", -0.35, 0.17), 1.526, title="Look in the salt crock", lines="Salt. A pinch is what you think, and then less.|There’s a chess piece in the salt. A black knight.", noise="jazz_kitchen_plate", wide=0.13, high=0.16, deep=0.13),
          at("mat", "jazz_kitchen_mat", (-15.42, 0.25, -90)),
          at("counter", "jazz_kitchen_counter", A("e", 1.37, 0.3)), at("spices", "jazz_kitchen_spices", A("e", 1.37, 0.09), 1.42), at("pie_safe", "jazz_kitchen_pie_safe", A("e", 2.68, 0.21), doors="L -0.205 0.895 0.222 0.4 1.12;R 0.205 0.895 0.222 0.4 1.12", stock="pie", style="tin", title="pie safe", noise="cupboard_open")]
    q += [words_("card_%d" % i, A("e", 1.42 + i * 0.2, 0.012), 0.965, name) for i, name in enumerate(("grits", "biscuits", "hash", "pie"))]
    q += [at("wear", "jazz_kitchen_wear", A("e", 3.75)), at("fire_bucket", "jazz_kitchen_fire_bucket", A("e", 5.12, 0.16), title="Look in the fire bucket", lines="Sand, raked smooth.|A matchbook, a cork and a B flat reed. Nobody has had a fire.", noise="page", wide=0.32, high=0.4, deep=0.32)]
    q += [at("crate", "jazz_kitchen_crate", A("e", 4.5, 0.18), title="Count the empties", lines="Nine for the dairy, three for whoever Sal knows.|One has a violet in it. Somebody couldn’t wait for a vase.", noise="jazz_kitchen_plate", wide=0.46, high=0.32, deep=0.36)]
    q += [words_("menu_%d" % year, A("e", 4.38 + i * 0.21, 0.012), 1.62, "menu_%d" % year, fixed=True) for i, year in enumerate((1928, 1934, 1943))]
    # North: cold things, and the lift to the cellar.
    q += [at("fridge", "jazz_kitchen_fridge", A("n", -15.4, 0.34), stock="fridge", style="enamel", title="refrigerator", doors="L 0 0.85 0.36 0.8 1.26"),
          at("icebox", "jazz_kitchen_icebox", A("n", -16.52, 0.26), stock="icebox", style="oak", title="icebox", doors="L -0.24 0.985 0.268 0.455 0.45;R 0.24 0.985 0.268 0.455 0.45;L -0.24 0.44 0.268 0.455 0.54;R 0.24 0.44 0.268 0.455 0.54"),
          at("radio", "jazz_kitchen_radio", (-16.76, -2.6, 8), 1.297), at("fan", "brass_fan", (-16.27, -2.58, -12), 1.297), at("chalkboard", "jazz_kitchen_chalkboard", A("n", -16.52), 2.38), at("lift", "jazz_kitchen_lift", A("n", -17.92, 0.15)),
          at("mop", "mop_bucket", (-14.55, -2.4, 215)), at("irons", "jazz_kitchen_irons", A("e", -2.0), 1.75, title="Tap the pans", lines="Older than the club. Never once seen soap.|Hatch has been told about the pans.", noise="jazz_kitchen_iron", wide=1.0, high=0.45, deep=0.12, up=-0.42)]
    # West: the bench, the sinks and the band's own table, under the windows.
    q += [at("bench", "jazz_kitchen_bench", A("w", -2.06, 0.25)), at("mill", "jazz_kitchen_mill", (WEST + 0.27, -1.72, 80), 0.9), at("grinder", "jazz_kitchen_grinder", (WEST + 0.2, -2.12, 90), 0.9, grinder=True), at("bread_box", "jazz_kitchen_bread_box", (WEST + 0.16, -2.57, 90), 0.9, stock="bread", style="bread", title="bread box", noise="cupboard_open", doors="D 0 0.11 0.129 0.42 0.19"),
          at("sink", "jazz_kitchen_sink", A("w", 0.45, 0.29)), at("dining", "jazz_kitchen_dining", (-19.36, 3.2, 0)), at("chair_north", "jazz_kitchen_chair", (-19.36, 2.22, 0)), at("chair_south", "jazz_kitchen_chair", (-19.36, 4.18, 180)), at("chair_east", "jazz_kitchen_chair", (-18.72, 3.2, -90))]
    q += [at("valance_%d" % i, "jazz_kitchen_valance", (WEST + 0.09, z, 90), 3.27) for i, z in enumerate((-2.0, 0.5, 3.1))]
    q += [poster("calendar", A("w", -0.8), 1.62, "calendar", 0.36, 0.484), words_("who", A("w", 1.8, 0.012), 1.62, "who", fixed=True)]
    # South: the dresser and the pass.
    q += [at("dresser", "jazz_kitchen_dresser", A("s", -19.38, 0.19), stock="china", style="china", title="china cupboard", noise="cupboard_open", doors="L -0.2 1.413 0.192 0.395 0.9;R 0.2 1.413 0.192 0.395 0.9"), at("pass", "jazz_kitchen_pass", A("s", -17.42, 0.25)), at("clock", "jazz_kitchen_clock", A("s", -15.2), 2.78), words_("rules", A("s", -16.24, 0.012), 1.6, "rules", fixed=True)]
    q += [poster("eat", A("e", 2.68), 2.32, "poster_every_day", 0.66, 0.845), poster("lunch", A("e", 3.75), 2.42, "poster_lunch", 0.44, 0.7), poster("water", A("n", -17.92), 2.72, "poster_water", 0.92, 0.48), poster("milk", A("s", -19.38), 2.5, "poster_milk", 0.5, 0.744)]
    # The middle.
    q += [P("kitchen_table", "jazz_kitchen_table", -17.05, 0.1, 90), P("kitchen_pans", "jazz_kitchen_pans", -16.85, 0.1, 90, 2.42, length=1.9, count=7), P("kitchen_stool", "jazz_kitchen_stool", -17.05, 1.62, 180)]
    q += [paper("kitchen_card_waffles", -16.72, -0.4, 100, 0.905, "jazz_kitchen/waffles"), paper("kitchen_card_chicken", -16.72, 0.1, 82, 0.905, "jazz_kitchen/chicken"), paper("kitchen_note", -19.52, 2.98, 80, 0.767, "jazz_kitchen/note"), paper("kitchen_ice_bill", -16.45, -2.49, 10, 1.298, "jazz_kitchen/ice"), paper("kitchen_menu", -16.84, 5.1, 172, 0.942, "jazz_kitchen/menu_1947")]
    lights = []
    for i, (x, z) in enumerate(((-16.1, 2.9), (-18.45, 2.9), (-18.45, -1.0), (-15.7, -1.3))):
        q.append(P("kitchen_pendant_%d" % i, "jazz_kitchen_pendant", x, z, 0, 2.78))
        lights.append(glow("kitchen_light_%d" % i, x, z, 2.6, 0.75, 5.5, BULB))
    lights.append(glow("kitchen_hood_light", -14.7, -0.35, 1.9, 0.5, 2.6, BULB))
    return {"props": q, "lights": lights}


VIEWS = [
    {"name": "door", "at": [-15.2, 1.67, 4.9], "yaw": 12, "pitch": -8},
    {"name": "range", "at": [-16.0, 1.67, 0.1], "yaw": -72, "pitch": -24},
    {"name": "table", "at": [-15.6, 1.67, 0.1], "yaw": 90, "pitch": -26},
    {"name": "west", "at": [-16.4, 1.67, 3.6], "yaw": 72, "pitch": -12},
    {"name": "pass", "at": [-17.2, 1.67, 3.5], "yaw": 184, "pitch": -10},
    {"name": "north", "at": [-16.9, 1.67, 1.9], "yaw": 14, "pitch": -5},
    {"name": "corner", "at": [-18.6, 1.67, -0.9], "yaw": 50, "pitch": -20},
    {"name": "counter", "at": [-15.4, 1.67, 1.5], "yaw": -90, "pitch": -14},
]
