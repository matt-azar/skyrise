"""The organ's works: its case and pipes in the loft, the chambers beside it, the builder's workshop on 77 and the
engine room in the crypt. Run cathedral.py, not this.

The case and the chair organ come from tools/cathedral/pipes_case.py. The console is the organ area's.
"""
from cathedral_kit import *

S = "cathedral/pipes_"
DEAL, OILCLOTH, TINPLATE = "#8a6a45 r0.7", "#3c4a3a r0.5", "#9ea3a8 r0.35 m0.8"
BENCH, SPLIT = "#6f5335 r0.7", "#5c4329 r0.8"
RED = "#6d2f24 r0.5 m0.3"


def part(file, y=0):
    return {"scene": f"res://art/models/cathedral_pipes/{file}.glb", "at": [0, rn(y), 0]}


def flat(points, depth, x, y, z, mat, turn=None):
    return prism(points, depth, x, y, z, mat, turn=turn)


def legs(w, d, h, mat=BENCH, t=0.08, y=0):
    return [b(t, h, t, sx * (w / 2 - t / 2), y, sz * (d / 2 - t / 2), mat) for sx in (-1, 1) for sz in (-1, 1)]


# --- Chests in the chambers ---------------------------------------------------------------------

def chest(long, deep, top, rows, action=False, tracker=None, voice="principal"):
    """A chest on legs with rows of pipes on it. With `action` its front is open, for the pallets."""
    q = legs(long, deep, top - 0.24, DEAL, 0.09)
    q += [b(long, 0.05, deep, 0, top - 0.05, 0, DEAL, r=0.01), b(long, 0.03, deep, 0, top - 0.26, 0, BENCH), b(long, 0.17, 0.03, 0, top - 0.23, -deep / 2 + 0.015, DEAL)]
    q += [b(0.03, 0.17, deep, side * (long / 2 - 0.015), top - 0.23, 0, DEAL) for side in (-1, 1)]
    if action: # Dark behind the pallets, and the cover leaning underneath
        q += [b(long - 0.06, 0.16, 0.01, 0, top - 0.22, deep / 2 - 0.2, "#17120e r1")]
    else:
        q += [b(long, 0.17, 0.03, 0, top - 0.23, deep / 2 - 0.015, DEAL)] + [b(0.03, 0.17, 0.012, x, top - 0.23, deep / 2 + 0.006, BENCH) for x in np_range(-long / 2 + 0.1, long / 2 - 0.1, 0.5)]
    for x in (-long / 2 + 0.05, long / 2 - 0.05): # Racks that hold the pipes upright
        q += [b(0.04, 0.5, 0.04, x, top, z, BENCH) for z in (-deep * 0.32, deep * 0.2)]
    q += [b(long - 0.06, 0.018, 0.045, 0, top + 0.42, z, BENCH) for z in (-deep * 0.44, )]
    q += [b(long * 0.5, 0.03, 0.05, 0, 0.03, deep / 2 - 0.05, BENCH), hit(long, top, deep, 0, 0, 0)]
    high = max(r["long"][0] for r in rows)
    q += [hit(long, min(high, 2.0), deep * 0.8, 0, top, 0)]
    for r in rows:
        r["y"] = top
    return prop(q, script=S + "ranks")


def np_range(a, c, step):
    n = max(1, round((c - a) / step))
    return [a + (c - a) * i / n for i in range(n + 1)]


def row(kind, n, half, z, long, wide=0.05, **k):
    return {"kind": kind, "n": n, "x": [rn(-half), rn(half)], "z": z, "long": long, "wide": wide, **k}


NORTH_BACK = [row("wood", 13, 1.45, -0.27, [2.35, 0.95], 0.052, shape="valley"), row("spotted", 25, 1.48, -0.02, [1.9, 0.4], 0.045), row("metal", 27, 1.48, 0.14, [1.1, 0.24], 0.06), row("spotted", 31, 1.5, 0.29, [0.7, 0.13], 0.06)]
NORTH_FRONT = [row("reed", 21, 1.36, -0.09, [1.55, 0.35]), row("metal", 27, 1.38, 0.13, [0.85, 0.16], 0.065)]
SOUTH_BACK = [row("spotted", 23, 1.0, -0.17, [0.95, 0.2], 0.065, shape="hill"), row("metal", 25, 1.02, 0.0, [0.6, 0.13], 0.07), row("spotted", 27, 1.03, 0.14, [0.42, 0.1], 0.075)]
SOUTH_FRONT = [row("wood", 15, 1.33, -0.13, [1.35, 0.4], 0.075, shape="valley"), row("reed", 25, 1.38, 0.08, [1.0, 0.22]), row("spotted", 29, 1.38, 0.22, [0.6, 0.12], 0.06)]
BASS = [row("wood", 5, 0.72, 0.0, [2.75, 2.35], 0.075)]


def shutters(side_of_lever):
    """Frames round the two arches. `side_of_lever` is the end nearer the chamber's doors, -1 or 1."""
    q = []
    lever = 1.72 * side_of_lever
    for x in (-0.775, 0.775):
        for side in (-1, 1):
            q.append(b(0.07, 2.02, 0.12, x + side * 0.705, 1.08, -0.02, DEAL))
        q += [b(1.48, 0.08, 0.12, x, 1.08, -0.02, DEAL), b(1.48, 0.08, 0.12, x, 3.04, -0.02, DEAL)]
    q += [b(3.1, 0.05, 0.05, 0, 3.16, 0.0, BENCH), hit(3.0, 2.0, 0.06, 0, 1.1, 0)]
    q += [b(0.12, 0.08, 0.16, lever, 1.07, 0.08, IRON), b(0.06, 1.07, 0.06, lever, 0, 0.06, BENCH)]
    return prop(q, script=S + "shutters")


def tuning():
    q = legs(1.1, 0.5, 0.75, DEAL) + [b(1.1, 0.2, 0.5, 0, 0.75, 0, DEAL, r=0.012), b(1.14, 0.03, 0.54, 0, 0.92, 0, BENCH, r=0.008), hit(1.1, 0.95, 0.5, 0, 0, 0)]
    q += [b(0.03, 0.42, 0.03, side * 0.5, 0.95, -0.06, BENCH) for side in (-1, 1)] + [b(1.03, 0.018, 0.03, 0, 1.24, -0.06, BENCH)]
    q += [b(0.18, 0.004, 0.022, 0.36, 0.95, 0.2, TINPLATE, turn=[0, 24, 0]), b(0.09, 0.016, 0.02, 0.24, 0.95, 0.24, "#33231a r0.5", turn=[0, 24, 0])] # The tuning knife
    q += [b(0.11, 0.006, 0.15, -0.42, 0.95, 0.17, PAPER, turn=[0, 12, 0])]
    return prop(q, script=S + "tuning")


# --- Engine room --------------------------------------------------------------------------------

def ring(r, rad, x, y, z, mat, sides=20):
    return tube([[r * math.cos(2 * math.pi * i / sides), r + r * math.sin(2 * math.pi * i / sides), 0] for i in range(sides + 1)], rad, mat, x, y - r, z, 6)


def blower():
    bed = [s(2.9, 0.12, 1.15, 0.05, 0, 0, "#6b6d6f r0.9"), b(2.7, 0.08, 0.1, 0.05, 0.12, 0.35, IRON), b(2.7, 0.08, 0.1, 0.05, 0.12, -0.35, IRON)]
    fan = [cyl(1.34, 0.52, -0.62, 0.69, 0, RED, turn=[90, 0, 0]), cyl(1.42, 0.03, -0.62, 0.95 - 0.015, 0.25, RED, turn=[90, 0, 0]), cyl(1.42, 0.03, -0.62, 0.95 - 0.015, -0.25, RED, turn=[90, 0, 0]),
           b(0.6, 0.6, 0.5, -1.02, 0.2, 0, RED), b(0.12, 0.62, 0.56, -1.36, 0.19, 0, IRON), cyl(0.66, 0.02, -0.62, 0.94, 0.272, "#0d0c0b r1", turn=[90, 0, 0]), ring(0.34, 0.022, -0.62, 0.95, 0.29, BRASS), ring(0.16, 0.007, -0.62, 0.95, 0.40, IRON, 14)]
    fan += [b(0.68, 0.012, 0.012, -0.62, 0.944, 0.405, IRON, turn=[0, 0, a]) for a in (0, 60, 120)] + [b(0.5, 0.2, 0.09, -0.62, 0.2, side * 0.2, RED) for side in (-1, 1)]
    fan += [sph(0.05, 0.05, 0.03, -0.62 + 0.665 * math.cos(a), 0.925 + 0.665 * math.sin(a), 0.265, IRON, 6) for a in [math.pi / 6 * i for i in range(12)]]
    motor = [cyl(0.62, 0.5, 0.95, 0.37, 0, "#2f3a34 r0.45 m0.4", turn=[90, 0, 0]), cyl(0.5, 0.62, 0.95, 0.31, 0, "#39463f r0.45 m0.4", turn=[90, 0, 0]), cyl(0.05, 0.94, 0.95, 0.15, 0.02, TINPLATE, turn=[90, 0, 0]), b(0.56, 0.2, 0.4, 0.95, 0.2, 0, "#2f3a34 r0.45 m0.4"),
             b(0.2, 0.14, 0.2, 0.95, 0.9, 0, "#2f3a34 r0.45 m0.4"), b(0.2, 0.11, 0.006, 0.95, 0.56, 0.313, BRASS)] + [b(0.62, 0.018, 0.4, 0.95, 0.53 + 0.09 * i, 0, "#2f3a34 r0.45 m0.4") for i in range(3)]
    belt = [tube([[-0.62, 1.01, 0.45], [0.95, 0.73, 0.45]], 0.011, "#2a1f18 r0.8"), tube([[-0.62, 0.89, 0.45], [0.95, 0.51, 0.45]], 0.011, "#2a1f18 r0.8"), b(0.05, 0.42, 0.05, 0.28, 0.12, 0.45, IRON)]
    panel = [b(0.6, 0.86, 0.04, 1.75, 0.96, -1.215, SLATE, r=0.008), b(0.68, 0.94, 0.02, 1.75, 0.92, -1.24, OAK)]
    panel += [b(0.05, 0.05, 0.05, 1.75 + sx, y, -1.17, "#b4693a r0.3 m0.9") for sx in (-0.035, 0.035) for y in (1.26, 1.44)] + [cyl(0.15, 0.03, 1.6, 1.62, -1.185, BRASS, turn=[90, 0, 0]), cyl(0.125, 0.006, 1.6, 1.632, -1.167, PAPER, turn=[90, 0, 0]), b(0.004, 0.05, 0.004, 1.61, 1.63, -1.16, "#7d1d2a r0.5", turn=[0, 0, -40]),
              *[b(0.045, 0.14, 0.05, 1.83 + 0.07 * i, 1.55, -1.18, "#d9d3c4 r0.4") for i in range(2)], tube([[1.75, 0.96, -1.2], [1.75, 0.2, -1.2], [1.4, 0.1, -0.6], [1.1, 0.3, -0.2]], 0.018, IRON), tube([[1.75, 1.8, -1.22], [1.75, 3.6, -1.22]], 0.016, IRON)]
    return prop(bed + fan + motor + belt + panel + [hit(1.4, 1.65, 0.7, -0.62, 0, 0), hit(0.8, 1.0, 0.7, 0.95, 0, 0), hit(0.6, 0.9, 0.1, 1.75, 0.95, -1.2)], script=S + "wind")


def great_reservoir():
    q = [s(3.15, 0.3, 1.75, 0, 0, 0, DEAL), b(3.2, 0.05, 1.8, 0, 0.29, 0, BENCH)]
    for x in (-1.6, 1.6):
        q += [b(0.09, 1.85, 0.12, x, 0, 0, BENCH), b(0.03, 1.5, 0.05, x * 0.97, 0.34, 0, BRASS)]
    q += [b(3.3, 0.1, 0.12, 0, 1.8, 0, BENCH)] + [b(0.03, 0.31, 0.03, x, 0, 0.885, BENCH) for x in (-1.2, -0.6, 0, 0.6, 1.2)]
    return prop(q + [hit(3.1, 1.6, 1.7, 0, 0, 0)], script=S + "reservoir")


def ducts():
    """From the blower to the reservoir, along the bellows, and up to the organ. The origin is on the floor at the
    reservoir's middle, with +x north."""
    q = []

    def duct(a, c, y, w=0.4, h=0.34):
        long = abs(c[0] - a[0]) + abs(c[1] - a[1])
        flat_x = abs(c[0] - a[0]) > 0.01
        x, z = (a[0] + c[0]) / 2, (a[1] + c[1]) / 2
        out = [s(long + (w if not flat_x else 0), h, w, x, y, z, DEAL) if flat_x else s(w, h, long, x, y, z, DEAL)]
        for t in np_range(0.25, long - 0.25, 0.9):
            f = t / long
            cx, cz = a[0] + (c[0] - a[0]) * f, a[1] + (c[1] - a[1]) * f
            out.append(b(0.06, h + 0.04, w + 0.04, cx, y - 0.02 if y > 0.1 else y, cz, BENCH) if flat_x else b(w + 0.04, h + 0.04, 0.06, cx, y - 0.02 if y > 0.1 else y, cz, BENCH))
        return out
    q += duct([1.55, -0.55], [4.65, -0.55], 0.03) + duct([4.6, 0.6], [4.6, -0.75], 0.2)
    q += [s(0.5, 3.62, 0.5, -1.95, 0.05, -0.72, DEAL)] + [b(0.56, 0.06, 0.56, -1.95, y, -0.72, BENCH) for y in (0.05, 0.9, 1.8, 2.7, 3.58)]
    q += [b(0.36, 0.4, 0.02, -1.95, 1.2, -0.46, BENCH), b(0.05, 0.05, 0.03, -1.82, 1.38, -0.445, BRASS)]
    q += [s(5.6, 0.3, 0.34, -4.75, 0.1, -0.94, DEAL)] + [b(0.06, 0.34, 0.38, -2.5 - i * 0.9, 0.08, -0.94, BENCH) for i in range(6)]
    return prop(q, merge=True)


def bellows():
    q = []
    for i in range(3):
        x = (i - 1) * 1.3
        q += [b(1.0, 0.05, 1.9, x, 0.57, -0.2, DEAL, r=0.01), b(0.94, 0.09, 0.09, x, 0.48, 0.55, BENCH), b(0.94, 0.09, 0.09, x, 0.48, -0.6, BENCH), b(1.0, 0.12, 0.1, x, 0.55, -1.18, BENCH), b(0.5, 0.24, 0.3, x, 0.34, -1.05, DEAL)]
        q += legs(1.0, 1.85, 0.57, BENCH, 0.07)
        for j in range(4):
            q[-1 - j] = {**q[-1 - j], "at": [rn(q[-1 - j]["at"][0] + x), 0, rn(q[-1 - j]["at"][2] - 0.2)]}
        q += [b(0.05, 0.16, 0.1, x - 0.06, 1.52, 0.95, IRON), b(0.05, 0.16, 0.1, x + 0.06, 1.52, 0.95, IRON), hit(1.0, 1.25, 1.85, x, 0, -0.2)]
    for x in (-1.95, -0.65, 0.65, 1.95):
        q += [s(0.1, 1.52, 0.12, x, 0, 0.95, BENCH), b(0.08, 0.05, 0.55, x, 0.1, 0.95, BENCH)]
    q += [b(4.05, 0.12, 0.14, 0, 1.42, 0.95, BENCH, r=0.01)]
    return prop(q, script=S + "bellows")


def gauge():
    q = [s(0.1, 1.95, 0.07, 0, 0, -0.05, BENCH), b(0.5, 0.05, 0.4, 0, 0, -0.03, BENCH), b(0.34, 1.05, 0.025, 0, 0.92, 0.0, PALEOAK, r=0.006), b(0.26, 0.94, 0.006, 0, 0.98, 0.013, PAPER)]
    q += [tube([[-0.055, 0.94, 0], [-0.055, 0.02, 0], [-0.03, -0.0, 0], [0.03, -0.0, 0], [0.055, 0.02, 0], [0.055, 0.94, 0]], 0.0125, "#cfe0e4 r0.05 a0.28", 0, 1.0, 0.045)]
    q += [b(0.05 if i % 5 == 0 else 0.028, 0.003, 0.002, side * 0.1, 1.18 + 0.03 * i, 0.017, "#2a2622 r0.9") for i in range(17) for side in (-1, 1)] + [b(0.16, 0.016, 0.02, 0, y, 0.04, BRASS) for y in (1.12, 1.8)]
    return prop(q, script=S + "gauge")


def bench_seat():
    q = [b(1.9, 0.05, 0.4, 0, 0.43, 0, BENCH, r=0.012), b(1.9, 0.34, 0.035, 0, 0.62, -0.2, BENCH, r=0.01, turn=[-6, 0, 0])] + [s(0.05, 0.43, 0.36, x, 0, 0, SPLIT) for x in (-0.8, 0.8)] + [b(0.05, 0.6, 0.05, x, 0.4, -0.2, SPLIT) for x in (-0.8, 0.8)]
    q += [b(1.6, 0.06, 0.03, 0, 0.18, 0, SPLIT), b(0.42, 0.05, 0.36, -0.62, 0.48, 0, "cathedral_cobalt_loose", r=0.02), hit(1.9, 0.47, 0.4, 0, 0, 0)]
    return prop(q, seats=[{"at": [x, 0.49, 0.0], "size": [0.55, 1.0, 0.5]} for x in (-0.6, 0.0, 0.6)])


def stores():
    """The blowers' shelf: oil, leather, a lamp and their mugs."""
    q = [s(0.05, 1.7, 0.4, side * 0.95, 0, 0, BENCH) for side in (-1, 1)] + [s(1.9, 0.035, 0.4, 0, y, 0, BENCH) for y in (0.12, 0.62, 1.12, 1.6)]
    q += [cyl(0.13, 0.17, -0.7, 0.655, 0.05, "#5f6c3a r0.4 m0.4"), lathe([[0.065, 0], [0.012, 0.06], [0.006, 0.2]], -0.7, 0.825, 0.05, "#5f6c3a r0.4 m0.4", 10), cyl(0.1, 0.2, -0.5, 0.655, -0.03, TINPLATE), cyl(0.18, 0.12, -0.2, 0.655, 0.02, "#7d5a32 r0.6")]
    q += [cyl(0.1, 0.55, 0.45, 0.62 + 0.03 - 0.22, 0.0, "#c9b48c r0.85", turn=[0, 0, 90]), cyl(0.12, 0.6, 0.45, 0.5, 0.12, "#b89a6c r0.9", turn=[0, 0, 90]), cyl(0.11, 0.5, 0.42, 0.58, -0.1, "#d8c7a2 r0.85", turn=[0, 0, 90])] # Rolled hides
    q += [cyl(0.08, 0.09, x, 1.155, 0.06, m) for x, m in ((-0.75, "#1f3f94 r0.4"), (-0.62, "#d9d3c4 r0.4"), (-0.5, "#d9d3c4 r0.4"))] + [cyl(0.13, 0.19, 0.0, 1.155, 0, TINPLATE), b(0.34, 0.16, 0.22, 0.5, 1.155, 0, SPLIT)]
    q += [cyl(0.28, 0.3, -0.55, 0.155, 0.02, RED), cyl(0.25, 0.01, -0.55, 0.43, 0.02, "#b9a77f r1"), b(0.42, 0.3, 0.3, 0.4, 0.155, 0, SPLIT)]
    return prop(q)


def crates():
    q = []
    for x, y, z, w, h, d, yaw in ((0, 0, 0, 0.95, 0.6, 0.7, 0), (0.06, 0.6, 0.02, 0.8, 0.5, 0.6, 6), (-0.95, 0, 0.05, 0.75, 0.75, 0.7, -4)):
        t = [0, yaw, 0] if yaw else None
        q += [s(w, h, d, x, y, z, SPLIT, turn=t)] + [b(w + 0.02, 0.09, d + 0.02, x, y + k * (h - 0.09), z, DEAL, turn=t) for k in (0, 0.5, 1)]
    q += [b(0.5, 0.05, 0.4, -0.95, 0.75, 0.05, "#b9b2a3 r0.9", turn=[0, 20, 0]), b(0.38, 0.2, 0.3, -0.98, 0.8, 0.05, "#b9b2a3 r0.9", turn=[0, 20, 0])]
    return prop(q)


# --- Workshop -----------------------------------------------------------------------------------

def casting():
    long, wide = 2.6, 0.62
    q = [s(long + 0.35, 0.08, wide + 0.2, 0, 0.76, 0, BENCH), b(long + 0.1, 0.02, wide + 0.02, 0, 0.838, 0, "#c7bb9c r1"), *legs(long + 0.2, wide + 0.1, 0.76, SPLIT, 0.1), b(long, 0.08, 0.06, 0, 0.2, 0, SPLIT)]
    q += [b(long + 0.35, 0.05, 0.03, 0, 0.84, side * (wide / 2 + 0.075), BENCH) for side in (-1, 1)] + [b(0.2, 0.18, wide, long / 2 + 0.3, 0.55, 0, TINPLATE)]
    # The furnace, with the pot let into its top
    x = -long / 2 - 0.85
    q += [s(0.9, 0.78, 0.9, x, 0, 0, "#7a4a38 r0.9"), b(0.96, 0.06, 0.96, x, 0.76, 0, "#5f5a54 r0.9")] + [b(0.92, 0.008, 0.92, x, 0.1 + 0.11 * i, 0, "#93806f r1") for i in range(6)]
    q += [b(0.34, 0.26, 0.02, x, 0.24, 0.455, "#0d0c0b r1"), b(0.3, 0.07, 0.01, x, 0.25, 0.468, "#ff7a2a g2"), b(0.2, 0.05, 0.012, x + 0.03, 0.3, 0.466, "#ffb347 g3"), b(0.42, 0.03, 0.05, x, 0.5, 0.46, IRON), b(0.42, 0.03, 0.08, x, 0.2, 0.47, IRON), *[b(0.012, 0.26, 0.012, x - 0.12 + 0.08 * i, 0.24, 0.475, IRON) for i in range(4)]]
    q += [lathe([[0.0, 0.0], [0.3, 0.02], [0.34, 0.1], [0.36, 0.1], [0.36, 0.14], [0.31, 0.14]], x, 0.8, 0, IRON, 18), cyl(0.6, 0.004, x, 0.915, 0, "#dfe2e6 r0.06 m0.9")]
    q += [tube([[0, 0, 0], [0.3, 0.26, 0.1], [0.42, 0.42, 0.14]], 0.012, IRON, x, 0.93, 0.02), sph(0.16, 0.09, 0.16, x - 0.02, 0.9, 0.0, IRON, 12)] # The ladle
    q += [flat([[-0.5, 0], [0.5, 0], [0.16, 0.6], [-0.16, 0.6]], 0.9, x, 2.0, 0, "cathedral_pipes_metal"), cyl(0.26, 1.55, x, 2.58, 0, IRON), cyl(0.32, 0.05, x, 2.95, 0, IRON)] + [b(0.03, 1.24, 0.03, x + sx * 0.44, 0.8, -0.42, IRON) for sx in (-1, 1)]
    for i, (z, m) in enumerate(((-0.24, "#d6d9dc r0.3 m0.8"), (0.0, "#d6d9dc r0.3 m0.8"), (0.24, "#5d6268 r0.6 m0.4"))): # Bars of tin and lead under the bench
        q += [flat([[-0.05, 0], [0.05, 0], [0.035, 0.045], [-0.035, 0.045]], 0.42, 0.4 + 0.14 * k - 0.4 * i, 0.285, 0, m) for k in range(2)]
    q += [b(1.6, 0.025, 0.5, 0.2, 0.26, 0, SPLIT), hit(0.9, 1.0, 0.9, x, 0, 0)]
    return prop(q, script=S + "casting")


def planing():
    q = [s(2.1, 0.1, 0.72, 0, 0.78, 0, BENCH, r=0.01), *legs(1.9, 0.6, 0.78, SPLIT, 0.11), b(1.8, 0.03, 0.5, 0, 0.2, 0, SPLIT), b(0.05, 0.1, 0.5, 0.95, 0.86, 0.0, SPLIT), hit(2.0, 0.8, 0.7, 0, 0, 0)]
    q += [cyl(d, l, x, 0.23 + d / 2 - l / 2, z, "#a98455 r0.45", turn=[0, 0, 90]) for d, l, x, z in ((0.12, 1.3, 0, -0.14), (0.09, 1.5, 0.05, 0.0), (0.06, 1.2, -0.1, 0.12), (0.045, 1.4, 0.1, 0.2))] # Mandrels
    return prop(q, script=S + "plane")


def voicing():
    q = legs(2.2, 0.55, 0.62, BENCH, 0.09) + [b(2.2, 0.28, 0.55, 0, 0.6, 0, DEAL, r=0.012), b(2.26, 0.05, 0.6, 0, 0.88, 0, BENCH, r=0.01), b(1.4, 0.05, 0.4, 0, 0.12, 0, SPLIT), hit(2.2, 0.92, 0.55, 0, 0, 0)]
    q += [b(0.6, 0.4, 0.05, 0, 1.38, -0.2, BENCH), b(0.05, 0.9, 0.05, -0.3, 0.92, -0.2, BENCH), b(0.05, 0.9, 0.05, 0.3, 0.92, -0.2, BENCH), b(0.6, 0.03, 0.06, 0, 1.5, -0.13, BENCH)] # The jack that holds the pipe
    q += [b(0.19, 0.2, 0.05, 0.32, 1.03, 0.11, BRASS, r=0.01), b(0.16, 0.16, 0.004, 0.32, 1.05, 0.137, PAPER)] + [b(0.003, 0.014, 0.002, 0.32 + 0.062 * math.sin(a), 1.125 + 0.062 * math.cos(a), 0.14, "#2a2622 r1", turn=[0, 0, -math.degrees(a)]) for a in np_range(-0.95, 0.95, 0.24)]
    # The rack for the player's own pipes, at the right, and a tray of knives at the left
    q += [b(0.68, 0.04, 0.16, 0.76, 0.93, -0.02, SPLIT), b(0.66, 0.02, 0.03, 0.75, 1.2, -0.09, SPLIT)] + [b(0.03, 0.3, 0.03, x, 0.93, -0.09, SPLIT) for x in (0.44, 1.07)]
    q += [b(0.5, 0.02, 0.3, -0.75, 0.93, 0.04, SPLIT)] + [b(0.012, 0.008, 0.2, -0.92 + 0.07 * i, 0.95, 0.04, [TINPLATE, "#33231a r0.5"][i % 2], turn=[0, 4 * i, 0]) for i in range(6)]
    q += [b(0.02, 0.05, 0.12, -1.02 + 0.026 * i, 0.68, 0.33, ["#e6dfcc r0.4", "#1b1a19 r0.4"][i in (1, 3, 6, 8, 10)]) for i in range(12)] + [b(0.36, 0.03, 0.14, -0.88, 0.65, 0.32, BENCH)] # A few keys to try pipes with
    return prop(q, script=S + "voicing")


def stool():
    return prop([lathe([[0, 0], [0.16, 0], [0.17, 0.02], [0.17, 0.045], [0, 0.045]], 0, 0.56, 0, BENCH, 16)] + [tube([[0.17 * math.cos(a), 0, 0.17 * math.sin(a)], [0.09 * math.cos(a), 0.57, 0.09 * math.sin(a)]], 0.016, SPLIT) for a in (0.5, 2.07, 3.64, 5.21)] + [ring_flat(0.135, 0.01, 0.2), hit(0.3, 0.6, 0.3, 0, 0, 0)],
                seats=[{"at": [0, 0.605, 0], "size": [0.4, 0.95, 0.4]}])


def ring_flat(r, rad, y, mat=SPLIT, sides=16):
    return tube([[r * math.cos(2 * math.pi * i / sides), 0, r * math.sin(2 * math.pi * i / sides)] for i in range(sides + 1)], rad, mat, 0, y, 0, 6)


def chair():
    q = [b(0.44, 0.04, 0.42, 0, 0.43, 0, BENCH, r=0.012)] + [b(0.04, 0.43, 0.04, sx * 0.19, 0, sz * 0.18, SPLIT) for sx in (-1, 1) for sz in (-1, 1)] + [b(0.04, 0.5, 0.035, sx * 0.19, 0.45, -0.19, SPLIT, turn=[-6, 0, 0]) for sx in (-1, 1)]
    q += [b(0.4, 0.07, 0.022, 0, y, -0.2 - (y - 0.45) * 0.1, BENCH, turn=[-6, 0, 0]) for y in (0.62, 0.78, 0.9)] + [b(0.36, 0.03, 0.34, 0, 0.465, 0.01, "cathedral_cobalt_loose", r=0.012), hit(0.42, 0.48, 0.4, 0, 0, 0)]
    return prop(q, seats=[{"at": [0, 0.495, 0.0], "size": [0.45, 0.95, 0.45]}])


def table():
    q = [s(1.9, 0.045, 0.95, 0, 0.72, 0, BENCH, r=0.01), *legs(1.8, 0.85, 0.72, SPLIT, 0.07), b(1.7, 0.09, 0.03, 0, 0.62, 0.4, BENCH), b(1.7, 0.09, 0.03, 0, 0.62, -0.4, BENCH), hit(1.8, 0.7, 0.85, 0, 0, 0)]
    q += [cyl(0.05, 0.8, 0.35, 0.4 + 0.39 - 0.05, -0.36, PAPER, turn=[0, 0, 90]), cyl(0.06, 0.7, 0.3, 0.47, -0.3, "#c9b48c r0.9", turn=[0, 0, 90])]
    q += [cyl(0.07, 0.1, 0.78, 0.765, -0.32, "#d9d3c4 r0.4")] + [cyl(0.008, 0.17, 0.77 + 0.012 * i, 0.78, -0.33 + 0.01 * i, m, turn=[0, 0, 8 * i - 8]) for i, m in enumerate((RUBY, BLUE, AMBER))]
    q += [b(0.5, 0.004, 0.035, -0.1, 0.766, 0.2, PALEOAK, turn=[0, 14, 0]), sph(0.09, 0.06, 0.09, -0.8, 0.765, -0.3, BRASS, 12)]
    return prop(q)


def pipe_rack():
    q = [s(3.3, 0.1, 0.4, 0, 0, 0, SPLIT), b(3.3, 0.05, 0.06, 0, 0.95, -0.17, BENCH), b(3.3, 0.05, 0.06, 0, 1.75, -0.17, BENCH)] + [b(0.08, 2.3, 0.06, x, 0.1, -0.17, SPLIT) for x in (-1.6, 0, 1.6)] + [b(0.03, 0.03, 0.2, -1.3 + 0.36 * i + 0.17, 0.95, -0.08, BENCH) for i in range(8)]
    return prop(q + [hit(3.3, 1.4, 0.3, 0, 0, -0.02)], script=S + "rack")


RACK = [["deep", 33, -1.38, 1.95], ["reed", 48, -1.0, 1.5], ["wood", 50, -0.62, 1.35], ["principal", 55, -0.24, 1.3], ["flute", 60, 0.2, 1.0], ["string", 64, 0.56, 0.95], ["wood", 62, 0.92, 0.7], ["principal", 72, 1.26, 0.55]]


def timber():
    q = [b(3.0, 0.028, 0.2 + 0.03 * (i % 3), 0.04 * (i % 4), 0.35 + 0.032 * i, -0.02 * (i % 2), [DEAL, PALEOAK, "#9c7a50 r0.75"][i % 3]) for i in range(9)] + [b(0.09, 0.35, 0.36, x, 0, 0, SPLIT) for x in (-1.0, 0, 1.0)]
    return prop(q + [hit(3.0, 0.64, 0.3, 0, 0, 0)])


def glue_bench():
    """Wooden pipes glued up in cramps, a glue pot and the smallest pipe there is, in its tray."""
    q = [s(1.7, 0.06, 0.6, 0, 0.82, 0, BENCH, r=0.01), *legs(1.6, 0.52, 0.82, SPLIT, 0.08), b(1.5, 0.03, 0.4, 0, 0.25, 0, SPLIT), hit(1.7, 0.85, 0.55, 0, 0, 0)]
    q += [b(1.2, 0.1, 0.12, -0.15, 0.88, -0.16, "cathedral_pipes_deal"), *[b(0.035, 0.17, 0.03, x, 0.88, -0.16 + side * 0.09, IRON) for x in (-0.6, -0.15, 0.3) for side in (-1, 1)], *[b(0.03, 0.02, 0.2, x, 1.0, -0.16, IRON) for x in (-0.6, -0.15, 0.3)]]
    q += [cyl(0.14, 0.13, 0.65, 0.88, 0.02, "#8a4b2a r0.35 m0.8"), cyl(0.12, 0.006, 0.65, 0.995, 0.02, "#6b4318 r0.2"), cyl(0.014, 0.24, 0.68, 0.94, 0.02, SPLIT, turn=[0, 0, -20])]
    q += [b(0.26, 0.012, 0.13, -0.5, 0.88, 0.17, "cathedral_cobalt_loose"), b(0.28, 0.02, 0.01, -0.5, 0.88, 0.24, SPLIT), b(0.28, 0.02, 0.01, -0.5, 0.88, 0.1, SPLIT)]
    q += [cyl(0.4, 0.3, 0.45, 0.28, 0, SPLIT)] + [b(0.24, 0.05 + 0.02 * i, 0.18, -0.4 + 0.02 * i, 0.28 + 0.06 * i, 0, [DEAL, PALEOAK][i % 2]) for i in range(3)]
    return prop(q, script=S + "whistle")


def shelf_pipes():
    """Boxes of small pipes on the wall, sorted by stop."""
    q = [b(1.5, 0.03, 0.24, 0, 0, 0.12, BENCH)] + [b(0.03, 0.18, 0.2, x, -0.18, 0.1, BENCH) for x in (-0.6, 0.6)]
    for i in range(4):
        q += [b(0.32, 0.13, 0.2, -0.55 + 0.37 * i, 0.03, 0.12, [SPLIT, DEAL][i % 2]), b(0.1, 0.05, 0.004, -0.55 + 0.37 * i, 0.07, 0.222, PAPER)]
        q += [cyl(0.018, 0.13 + 0.03 * ((i + k) % 3), -0.66 + 0.37 * i + 0.045 * k, 0.06, 0.1 + 0.02 * (k % 2), [TINPLATE, "#7f858b r0.45 m0.6"][k % 2]) for k in range(6)]
    return prop(q)


def trestles():
    q = []
    for x in (-1.25, 1.25):
        q += [b(0.08, 0.07, 0.8, x, 0.66, 0, BENCH), flat([[-0.24, 0], [0.24, 0], [0.24, 0.12], [0.125, 0.04], [0, 0.0], [-0.125, 0.04], [-0.24, 0.12]], 0.07, x, 0.73, 0, BENCH, turn=[0, 90, 0]), b(0.05, 0.05, 0.62, x, 0.24, 0, SPLIT)]
        q += [b(0.05, 0.7, 0.06, x + sx * 0.09, 0, sz * 0.32, SPLIT, turn=[sz * -5, 0, sx * -6]) for sx in (-1, 1) for sz in (-1, 1)]
        q += [b(0.1, 0.02, 0.28, x, 0.785, 0, "cathedral_cobalt_loose")]
    q += [cyl(0.2, 0.22, 1.7, 0, 0.35, TINPLATE), b(0.24, 0.03, 0.2, 1.72, 0.21, 0.33, "cathedral_cobalt_loose", r=0.012), hit(3.9, 1.05, 0.5, 0, 0, 0)]
    return prop(q, script=S + "long")


def rafters():
    """Beams under the workshop's ceiling, with pipes and boards put up there to be out of the way."""
    q = [b(7.4, 0.2, 0.16, 0, 3.88, z, "cathedral_oak") for z in (-6.0, -3.6, -1.2, 1.2, 3.6, 6.0)] + [b(0.14, 0.12, 15.6, x, 3.98, 0, "cathedral_oak") for x in (-1.9, 1.9)]
    for z in (-3.6, -1.2, 1.2, 3.6):
        q += [b(0.05, 0.5, 0.05, x, 3.4, z, IRON) for x in (0.25, 1.55)] + [b(1.35, 0.05, 0.05, 0.9, 3.4, z, IRON)]
    for i in range(8):
        d, l, z = 0.1 + 0.02 * (i * 5 % 4), 3.0 + 0.45 * (i * 3 % 5), (i * 7 % 5 - 2) * 0.35
        q += [cyl(d, l, 0.36 + 0.152 * i, 3.45 + d / 2 - l / 2, z, ["#9ea3a8 r0.35 m0.6", DEAL, "#7f858b r0.45 m0.6"][i % 3], turn=[90, 0, 0])]
    return prop(q)


def toolboard():
    q = [b(1.25, 0.8, 0.025, 0, 0, 0.0125, PALEOAK, r=0.006), b(1.25, 0.03, 0.09, 0, 0.0, 0.05, BENCH)]
    for i in range(5): # Tuning cones, from small to large
        r = 0.02 + 0.011 * i
        q += [lathe([[0, 0], [r, 0], [0.004, r * 3.1]], -0.5 + 0.13 * i, 0.03, 0.055, BRASS, 12)]
    q += [b(0.02, 0.26 + 0.03 * i, 0.014, -0.52 + 0.09 * i, 0.42, 0.04, TINPLATE) for i in range(4)] + [b(0.032, 0.11, 0.03, -0.52 + 0.09 * i, 0.68 + 0.0 * i, 0.045, "#6f2f22 r0.5") for i in range(4)]
    q += [tube([[0.0, 0.7, 0], [-0.07, 0.36, 0]], 0.007, IRON, 0.12, 0, 0.04), tube([[0.0, 0.7, 0], [0.07, 0.36, 0]], 0.007, IRON, 0.12, 0, 0.04), sph(0.04, 0.04, 0.03, 0.12, 0.68, 0.04, BRASS, 10)] # Compasses
    q += [flat([[-0.16, 0], [0.18, 0.04], [0.18, 0.09], [-0.16, 0.13]], 0.004, 0.42, 0.52, 0.035, TINPLATE), b(0.1, 0.12, 0.024, 0.54, 0.53, 0.04, "#6f2f22 r0.5", r=0.01)] # A saw
    q += [b(0.03, 0.26, 0.026, 0.34, 0.16, 0.045, SPLIT), b(0.05, 0.05, 0.11, 0.34, 0.4, 0.07, IRON), b(0.2, 0.05, 0.05, 0.5, 0.2, 0.05, "#6f4a2a r0.4", r=0.01), b(0.01, 0.08, 0.03, 0.5, 0.24, 0.05, TINPLATE, turn=[0, 0, 30])]
    return prop(q)


def lamp(drop):
    """An enamel shade on a rod from the ceiling. The light itself is baked."""
    q = [cyl(0.014, drop, 0, 0, 0, IRON), cyl(0.09, 0.03, 0, drop - 0.03, 0, IRON)]
    q += [lathe([[0.2, -0.13], [0.205, -0.12], [0.12, -0.03], [0.045, 0.02], [0.03, 0.07], [0, 0.07]], 0, 0.13 - 0.13, 0, "#26433a r0.35", 20), lathe([[0.0, 0.0], [0.045, -0.035], [0.12, -0.045], [0.198, -0.125]][::-1], 0, 0, 0, "#efe6cf r0.5", 20)]
    return prop(q + [sph(0.075, 0.09, 0.075, 0, -0.115, 0, "#ffd9a0 g3", 12)])


def sconce():
    """A candle on a bracket."""
    q = [b(0.07, 0.2, 0.012, 0, 0, 0.006, IRON, r=0.005), tube([[0, 0.05, 0.01], [0, 0.0, 0.08], [0, 0.03, 0.14], [0, 0.09, 0.15]], 0.007, IRON), lathe([[0, 0], [0.045, 0.004], [0.05, 0.014], [0, 0.01]], 0, 0.09, 0.15, IRON, 14), cyl(0.024, 0.15, 0, 0.1, 0.15, WAX)]
    return prop(q + [lathe([[0, 0], [0.0065, 0.009], [0.005, 0.022], [0, 0.042]], 0, 0.252, 0.15, FLAME, 8)])


def big_pipes():
    """Pedal pipes of deal, too long to stand up anywhere else, waiting on cradles."""
    q = [s(0.12, 0.16, 1.5, x, 0, 0, SPLIT) for x in (-1.0, 1.0)]
    for i, (y, z) in enumerate(((0.16, -0.5), (0.16, 0.0), (0.16, 0.5), (0.56, -0.25), (0.56, 0.25))):
        q += [s(2.9, 0.38, 0.38, 0, y, z, "cathedral_pipes_deal"), b(0.02, 0.3, 0.3, 1.45, y + 0.04, z, "#17120e r1"), b(0.4, 0.3, 0.03, 1.2, y + 0.04, z + 0.2, OAK_LOOSE), b(0.16, 0.12, 0.012, 0.6, y + 0.13, z + 0.193, PAPER)]
    return prop(q)


def floor_grate():
    return prop([b(0.9, 0.012, 0.5, 0, 0, 0, IRON)] + [b(0.02, 0.006, 0.44, -0.4 + 0.08 * i, 0.012, 0, "#111214 r0.8") for i in range(11)] + [b(0.9, 0.012, 0.025, 0, 0.006, z, IRON) for z in (-0.24, 0.24)])


def mat():
    return prop([b(3.9, 0.012, 0.75, 0, 0, 0, "#5a4a34 r1", r=0.005), *[b(0.05, 0.004, 0.7, -1.85 + 3.7 * i, 0.011, 0, "cathedral_cobalt_loose") for i in range(2)]])


PROPS = {
    "cathedral_pipes_case": prop([hit(6.0, 3.2, 1.9, 0, 0, -0.9), hit(0.8, 5.0, 0.8, 2.45, 3.0, -0.1), hit(0.8, 5.0, 0.8, -2.45, 3.0, -0.1)], models=[part("case")]),
    "cathedral_pipes_chair": prop([hit(3.1, 1.9, 0.4, 0, -0.3, 0.2)], models=[part("chair")]),
    "cathedral_pipes_chest_nb": chest(3.2, 0.85, 0.86, NORTH_BACK, action=True), "cathedral_pipes_chest_nf": chest(3.0, 0.5, 0.62, NORTH_FRONT),
    "cathedral_pipes_chest_sb": chest(2.3, 0.55, 0.8, SOUTH_BACK), "cathedral_pipes_chest_sf": chest(3.0, 0.62, 0.62, SOUTH_FRONT), "cathedral_pipes_chest_bass": chest(1.75, 0.45, 0.2 + 0.1, BASS),
    "cathedral_pipes_action": prop([], script=S + "action"), "cathedral_pipes_shutters_north": shutters(-1), "cathedral_pipes_shutters_south": shutters(1), "cathedral_pipes_lung": prop([], script=S + "reservoir"), "cathedral_pipes_tuning": tuning(),
    "cathedral_pipes_blower": blower(), "cathedral_pipes_reservoir": great_reservoir(), "cathedral_pipes_ducts": ducts(), "cathedral_pipes_bellows": bellows(), "cathedral_pipes_gauge": gauge(),
    "cathedral_pipes_bench": bench_seat(), "cathedral_pipes_stores": stores(), "cathedral_pipes_crates": crates(),
    "cathedral_pipes_casting": casting(), "cathedral_pipes_planing": planing(), "cathedral_pipes_voicing": voicing(), "cathedral_pipes_stool": stool(), "cathedral_pipes_seat": chair(), "cathedral_pipes_table": table(),
    "cathedral_pipes_rack": pipe_rack(), "cathedral_pipes_timber": timber(), "cathedral_pipes_glue": glue_bench(), "cathedral_pipes_shelf": shelf_pipes(), "cathedral_pipes_print": prop([], script=S + "print"),
    "cathedral_pipes_trestles": trestles(), "cathedral_pipes_rafters": rafters(), "cathedral_pipes_toolboard": toolboard(), "cathedral_pipes_lamp": lamp(0.8), "cathedral_pipes_lamp_short": lamp(0.5), "cathedral_pipes_sconce": sconce(),
    "cathedral_pipes_stack": big_pipes(), "cathedral_pipes_grate": floor_grate(), "cathedral_pipes_mat": mat(),
}


def K(id, kind, x, z, yaw=0, y=None, **k):
    return P(f"pipes_{id}", f"cathedral_pipes_{kind}", x, z, yaw, y, **k)


def place():
    loft = on(GALLERIES, K("case", "case", -18.0, MIDDLE, 90), K("chair", "chair", -13.1, MIDDLE, 90))
    chambers = on(GALLERIES,
        K("north_back", "chest_nb", -18.12, 1.92, 0, rows=NORTH_BACK, tracker_at=[1.5, 0.42, 0.5], voice="cathedral_pipes_blow_principal"), K("north_action", "action", -18.12, 2.27, 0, 0.72),
        K("north_lung", "lung", -18.12, 1.86, 0, size=[2.8, 0.3, 0.62], base=0.06, folds=1, weights=4), K("north_front", "chest_nf", -18.2, 4.22, 180, rows=NORTH_FRONT),
        K("north_shutters", "shutters_north", -18.325, 4.56, 180, lever_at=[-1.72, 1.15, 0.12]),
        K("south_back", "chest_sb", -18.5, 14.48, 180, rows=SOUTH_BACK), K("south_front", "chest_sf", -18.2, 12.1, 0, rows=SOUTH_FRONT, tracker_at=[1.62, 0.42, 0.2], voice="cathedral_pipes_blow_flute"),
        K("south_lung", "lung", -18.2, 12.1, 0, size=[2.6, 0.24, 0.4], base=0.04, folds=1, weights=2), K("south_shutters", "shutters_south", -18.325, 11.74, 0, lever_at=[1.72, 1.15, 0.12]),
        K("sconce_north", "sconce", -19.83, 3.2, 90, 1.75), K("sconce_north_b", "sconce", -16.1, 1.47, 0, 1.75), K("sconce_south", "sconce", -15.9, 14.83, 180, 1.75),
        K("bass", "chest_bass", -19.55, 13.32, 90, rows=BASS), K("tuning", "tuning", -16.6, 14.5, 180),
        paper("pipes_tuning_note", -16.95, 14.36, 190, 0.953, "cathedral_pipes/tuning"), paper("pipes_inside_note", -16.42, 2.36, 0, 0.87, "cathedral_pipes/swell"))
    engine = [
        K("blower", "blower", -16.9, -13.6, 0, wheel_at=[-0.62, 0.95, 0.33], switch_at=[1.75, 1.35, -1.2]), K("reservoir", "reservoir", -18.75, -9.0, 90, size=[3.0, 0.8, 1.6], base=0.34, folds=2, weights=8, scale_mark=True),
        K("ducts", "ducts", -18.75, -9.0, 90), K("bellows", "bellows", -18.5, -3.55, 90), K("gauge", "gauge", -16.95, -6.35, 90), K("bench", "bench", -12.72, -3.3, -90), K("stores", "stores", -14.0, -14.58, 0),
        K("crates", "crates", -13.1, -1.0, -90), K("print_bellows", "print", -12.46, -5.4, -90, picture="bellows", height=0.5, at=[0, 1.6, 0]),
        paper("pipes_rules", -12.46, -3.3, -90, 1.62, "cathedral_pipes/rules", standing=True), paper("pipes_switch_card", -14.72, -14.83, 0, 1.45, "cathedral_pipes/switch", standing=True), paper("pipes_tally", -12.7, -2.72, -80, 0.485, "cathedral_pipes/tally"),
        K("stack", "stack", -18.25, 0.3, 0), K("grate", "grate", -15.3, -9.6), K("mat", "mat", -16.15, -3.55, 90),
        K("lamp_d", "lamp_short", -16.2, -11.4, 0, 3.2), K("lamp_e", "lamp_short", -15.6, -3.6, 0, 3.2), K("lamp_f", "lamp_short", -14.6, -7.6, 0, 3.2),
        carve("pipes_names", -12.46, -7.2, -90, 1.5, "HELD UP THE WIND", 0.07, material=GILT)]
    shop = on(GALLERIES,
        K("casting", "casting", -19.1, -3.75, 90), K("planing", "planing", -15.95, -5.2, 90), K("voicing", "voicing", -17.6, -14.35, 0), K("voicing_stool", "stool", -18.35, -13.55), K("stool", "stool", -14.9, -4.4),
        K("rack", "rack", -12.75, -5.3, -90, pipes=RACK), K("timber", "timber", -12.78, -1.4, 90), K("glue", "glue", -19.5, -10.6, 90, at=[-0.5, 0.892, 0.17]), K("table", "table", -14.1, -13.75, 0), K("chair_drawings", "seat", -14.2, -12.85, 180),
        K("shelf", "shelf", -12.46, -12.4, -90, 1.5), K("print_inside", "print", -13.55, -14.83, 0, picture="inside", height=0.78, at=[0, 1.72, 0]), K("print_case", "print", -16.15, -14.83, 0, picture="gothic", height=0.78, at=[0, 1.72, 0]),
        K("print_tools", "print", -12.46, -7.35, -90, picture="tools", height=0.7, at=[0, 1.7, 0]), K("print_small", "print", -18.2, 1.13, 180, picture="small", height=0.8, at=[0, 1.7, 0]), K("print_french", "print", -13.6, 1.13, 180, picture="case", height=0.8, at=[0, 1.7, 0]),
        K("trestles", "trestles", -16.2, -9.3, 0), K("rafters", "rafters", -16.15, -6.85), K("tools_a", "toolboard", -19.83, -9.25, 90, 1.25), K("tools_b", "toolboard", -19.83, -4.45, 90, 1.35),
        K("lamp_a", "lamp", -16.0, -4.6, 0, 3.28), K("lamp_b", "lamp", -14.3, -12.3, 0, 3.28), K("lamp_c", "lamp", -17.6, -12.8, 0, 3.28),
        paper("pipes_drawing", -14.35, -13.6, 4, 0.768, "cathedral_pipes/drawing"), paper("pipes_letter_quill", -13.55, -13.55, -12, 0.768, "cathedral_pipes/quill"), paper("pipes_letter_strake", -14.88, -13.75, 14, 0.768, "cathedral_pipes/strake"),
        paper("pipes_voicer", -18.3, -14.22, -10, 0.955, "cathedral_pipes/voicing"), paper("pipes_recipe", -19.83, -6.75, 90, 1.5, "cathedral_pipes/metal", standing=True), paper("pipes_boats", -19.35, -10.95, 80, 0.885, "cathedral_pipes/twelfth"))
    lights = on(GALLERIES,
        glow("pipes_case_low", -16.9, 6.2, 3.4, 1.0, 7), glow("pipes_case_low2", -16.9, 10.1, 3.4, 1.0, 7), glow("pipes_case_high", -16.8, 5.9, 7.2, 0.8, 5.5), glow("pipes_case_high2", -16.8, 10.4, 7.2, 0.8, 5.5),
        glow("pipes_north", -19.3, 3.2, 2.2, 0.7, 4.5), glow("pipes_north_b", -16.1, 2.0, 2.2, 0.8, 5), glow("pipes_south", -15.9, 14.2, 2.2, 0.9, 5.5),
        glow("pipes_shop_a", -16.0, -4.6, 3.0, 1.4, 7.5), glow("pipes_shop_b", -14.3, -12.3, 3.0, 1.3, 6.5), glow("pipes_shop_c", -17.6, -12.8, 3.0, 1.2, 6.5), glow("pipes_furnace", -18.2, -6.2, 0.9, 1.2, 4, "#ff8a3c"), glow("pipes_shop_day", -18.6, -8.6, 2.6, 0.9, 6, DUSK))
    lights += [glow("pipes_engine_a", -16.2, -11.4, 2.95, 1.4, 7), glow("pipes_engine_b", -15.6, -3.6, 2.95, 1.4, 7), glow("pipes_engine_c", -14.6, -7.6, 2.95, 1.0, 6)]
    return {"props": loft + chambers + engine + shop, "lights": lights}


VIEWS = [
    {"name": "use_tuning", "level": 77, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/PipesTuning/Station", "use": True}, {"name": "use_voicing", "level": 77, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/PipesVoicing/Station", "use": True},
    {"name": "use_casting", "level": 77, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/PipesCasting/Station", "use": True}, {"name": "use_planing", "level": 77, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/PipesPlaning/Station", "use": True},
    {"name": "nave", "level": 76, "at": [-1.0, 1.67, 8.15], "yaw": 90, "pitch": 22}, {"name": "far", "level": 76, "at": [9.0, 1.67, 8.15], "yaw": 90, "pitch": 13, "fov": 40}, {"name": "loft", "level": 77, "at": [-14.2, 1.67, 9.9], "yaw": 72, "pitch": 24},
    {"name": "north", "level": 77, "at": [-15.6, 1.67, 3.2], "yaw": 92, "pitch": -2}, {"name": "south", "level": 77, "at": [-15.2, 1.67, 12.9], "yaw": 100, "pitch": -4},
    {"name": "shop", "level": 77, "at": [-14.3, 1.67, -7.9], "yaw": 125, "pitch": -10}, {"name": "shop_north", "level": 77, "at": [-15.6, 1.67, -9.0], "yaw": 25, "pitch": -8}, {"name": "engine", "level": 75, "at": [-13.2, 1.67, -7.6], "yaw": 60, "pitch": -8}, {"name": "engine_south", "level": 75, "at": [-13.6, 1.67, -7.6], "yaw": 125, "pitch": -8},
]
