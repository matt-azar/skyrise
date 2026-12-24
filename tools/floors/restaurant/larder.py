"""The cold larder, Old Gaspard's: white tile, zinc, marble and oak, ice in sawdust, and what
a sailor keeps. Scripts are in game/props/restaurant/larder/."""
from kit import *

NICKEL, BRASS, MARBLE = "#c9c8c2 r0.22 m0.95", "#b08a45 r0.34 m0.85", "hotel_marble_white"
ICE, SAWDUST, COLD = "#d2e8ef r0.06 a0.62", "#c79a5e r0.95", "#7fb0ac r0.45"
PEACOCK_TILE, PAPERWHITE, CRATE = "#1f6468 r0.2", "#efe6cf r0.8", "#9a7448 r0.85"
TOP = 0.92


def legs(w, d, h, mat=ZINC, r=0.026):
    """Four legs that swell and curl out at the foot."""
    return [tube(bend([i * w / 2, 0.012, j * d / 2], [i * (w / 2 - 0.055), h * 0.16, j * (d / 2 - 0.03)], [i * (w / 2 - 0.03), h * 0.55, j * (d / 2 - 0.02)], [i * (w / 2 - 0.07), h, j * (d / 2 - 0.05)]), r, mat, sides=8) for i in (-1, 1) for j in (-1, 1)]


def apron(w, y, z, mat=BRASS):
    """The whiplash under a table's edge."""
    parts = []
    for i in (-1, 1):
        parts.append(tube(bend([i * (w / 2 - 0.08), y - 0.2, z], [i * (w / 2 - 0.12), y - 0.06, z], [i * w * 0.27, y - 0.02, z], [i * w * 0.12, y - 0.08, z], [i * w * 0.05, y - 0.05, z], [i * w * 0.09, y - 0.025, z]), 0.008, mat, sides=6))
    return parts + [b(0.024, 0.085, 0.01, 0.024 * k, y - 0.115 - 0.006 * abs(k), z, mat, r=0.005, turn=[0, 0, -24 * k]) for k in (-1, 0, 1)]


def crate(w, d, h, x=0, y=0, z=0):
    """An open crate of slats."""
    each = h / 3
    parts = [b(w, 0.012, d, x, y, z, CRATE)]
    for k in range(3):
        parts += [b(w, each - 0.012, 0.012, x, y + 0.006 + k * each, z + j * d / 2, CRATE) for j in (-1, 1)] + [b(0.012, each - 0.012, d, x + i * w / 2, y + 0.006 + k * each, z, CRATE) for i in (-1, 1)]
    return parts + [b(0.03, h, 0.03, x + i * (w / 2 - 0.018), y, z + j * (d / 2 - 0.018), CRATE) for i in (-1, 1) for j in (-1, 1)]


def oyster_bench():
    w, d = 2.0, 0.62
    parts = legs(w - 0.1, d - 0.1, TOP - 0.04) + [b(w, 0.045, d, 0, TOP - 0.045, 0, ZINC, r=0.012), b(w, 0.3, 0.025, 0, TOP, -d / 2 + 0.013, MARBLE, r=0.006), b(w, 0.02, 0.035, 0, TOP + 0.3, -d / 2 + 0.018, BRASS, r=0.008)]
    parts += apron(w, TOP - 0.03, d / 2 - 0.02)
    parts += [b(w - 0.2, 0.03, d - 0.12, 0, 0.2, 0, ZINC, r=0.008)]
    # The board and its folded cloth, the platter's stand, and the crate, tipped toward the hand.
    parts += [b(0.32, 0.024, 0.25, -0.02, TOP, 0.09, "#a5794b r0.75", r=0.008), b(0.15, 0.007, 0.11, -0.02, TOP + 0.024, 0.09, "#e9e4d6 r0.95", r=0.003)]
    parts += [cyl(0.2, 0.012, 0.35, TOP, 0.03, ZINC), cyl(0.06, 0.02, 0.35, TOP + 0.006, 0.03, ZINC)]
    parts += crate(0.46, 0.34, 0.13, -0.56, TOP, 0.02)
    # A bucket for shells, below, and a crate still packed in weed.
    parts += crate(0.5, 0.36, 0.2, 0.5, 0.23, 0) + [sph(0.46, 0.14, 0.32, 0.5, 0.34, 0, "#46502c r0.95", sides=12)]
    parts += [lathe([[0, 0], [0.13, 0], [0.165, 0.27], [0.17, 0.275], [0.155, 0.27], [0.12, 0.02], [0, 0.02]], -0.3, 0.23, 0.02, ZINC), hit(w, TOP, d, 0, 0, 0)]
    return prop(parts, merge=True, script="restaurant/larder/oysters")


def counter():
    w, d = 2.4, 0.62
    parts = [b(w, 0.045, d, 0, TOP - 0.045, 0, MARBLE, r=0.012), b(w, 0.3, 0.025, 0, TOP, -d / 2 + 0.013, MARBLE, r=0.006), b(w, 0.02, 0.035, 0, TOP + 0.3, -d / 2 + 0.018, BRASS, r=0.008)]
    parts += [b(w - 0.06, TOP - 0.145, d - 0.08, 0, 0.1, -0.02, COLD), b(w - 0.16, 0.1, d - 0.16, 0, 0, -0.03, "#5d8683 r0.5")]
    front = d / 2 - 0.055
    for k in range(4):
        x = -w / 2 + 0.03 + (w - 0.06) * (k + 0.5) / 4
        q = 0.2
        parts += [b(0.53, 0.68, 0.012, x, 0.15, front, "#8fbcb6 r0.45", r=0.005), tube(bend([x - q, 0.2, front + 0.01], [x - q * 1.05, 0.5, front + 0.01], [x - q * 0.7, 0.72, front + 0.01], [x, 0.66, front + 0.01], [x + q * 0.7, 0.72, front + 0.01], [x + q * 1.05, 0.5, front + 0.01], [x + q, 0.2, front + 0.01]), 0.006, BRASS, sides=5)]
    # The sink: a stone trough standing on the marble.
    x = 0.9
    parts += [b(0.5, 0.02, 0.42, x, TOP, 0.03, CHINA), *[b(0.5, 0.15, 0.03, x, TOP, 0.03 + j * 0.2, CHINA, r=0.012) for j in (-1, 1)], *[b(0.03, 0.15, 0.42, x + i * 0.235, TOP, 0.03, CHINA, r=0.012) for i in (-1, 1)], cyl(0.05, 0.004, x, TOP + 0.02, 0.03, BRASS)]
    return prop(parts + [hit(w, TOP, d, 0, 0, 0)], merge=True)


def island():
    w, d = 2.1, 0.86
    parts = legs(w - 0.12, d - 0.12, TOP - 0.05, r=0.034) + [b(w, 0.05, d, 0, TOP - 0.05, 0, MARBLE, r=0.016), b(w - 0.02, 0.018, d - 0.02, 0, TOP - 0.068, 0, BRASS, r=0.006), b(w - 0.24, 0.03, d - 0.18, 0, 0.24, 0, ZINC, r=0.008)]
    parts += apron(w, TOP - 0.05, d / 2 - 0.03) + apron(w, TOP - 0.05, -d / 2 + 0.03)
    # Below: blocks that wait their turn, tongs, and a box of sawdust.
    parts += [b(0.3, 0.3, 0.26, -0.55, 0.28, -0.05, ICE, r=0.012, turn=[0, 8, 0]), b(0.3, 0.3, 0.26, -0.2, 0.28, 0.05, ICE, r=0.012, turn=[0, -5, 0]), b(0.72, 0.012, 0.44, -0.38, 0.27, 0, SAWDUST)]
    parts += crate(0.44, 0.34, 0.16, 0.5, 0.27, 0) + [sph(0.42, 0.12, 0.32, 0.5, 0.35, 0, SAWDUST, sides=12)]
    parts += [tube(bend([0.18, 0.29, 0.24], [0.2, 0.31, 0.1], [0.12, 0.32, -0.02], [0.17, 0.31, -0.16]), 0.008, IRON, sides=6), tube(bend([0.16, 0.29, 0.24], [0.12, 0.33, 0.1], [0.2, 0.34, -0.02], [0.13, 0.31, -0.16]), 0.008, IRON, sides=6)]
    # A dish of ice for the caviar.
    parts += [lathe([[0, 0], [0.09, 0], [0.15, 0.045], [0.146, 0.047], [0.085, 0.012], [0, 0.012]], 0.82, TOP, -0.12, SILVER, sides=28), *[b(0.035, 0.028, 0.033, 0.82 + 0.1 * math.cos(k * 1.05), TOP + 0.02, -0.12 + 0.1 * math.sin(k * 1.05), "#dff0f5 r0.08", r=0.005, turn=[k * 20, k * 50, 9]) for k in range(6)], cyl(0.12, 0.02, 0.82, TOP + 0.012, -0.12, "#dff0f5 r0.1")]
    return prop(parts + [hit(w, TOP, d, 0, 0, 0)], merge=True, script="restaurant/larder/carving")


def gantry():
    """An iron rail over the island, hung from the ceiling on stems, with a tulip lamp."""
    y = 2.62
    parts = [tube(bend([-1.15, y - 0.12, 0], [-1.2, y - 0.03, 0], [-1.08, y + 0.02, 0], [-0.6, y, 0], [0, y, 0], [0.6, y, 0], [1.08, y + 0.02, 0], [1.2, y - 0.03, 0], [1.15, y - 0.12, 0]), 0.016, IRON, sides=8)]
    for i in (-1, 1):
        parts += [tube(bend([i * 0.62, y, 0], [i * 0.66, y + 0.2, 0], [i * 0.5, y + 0.45, 0], [i * 0.52, 3.29, 0]), 0.014, IRON, sides=8), tube(bend([i * 0.64, y + 0.15, 0], [i * 0.9, y + 0.33, 0], [i * 0.98, y + 0.2, 0], [i * 0.86, y + 0.15, 0]), 0.009, IRON, sides=6), lathe([[0, 0], [0.05, 0.01], [0.05, 0.03], [0, 0.03]], i * 0.52, 3.265, 0, IRON, sides=14)]
    return prop(parts, merge=True)


def herb_rail():
    """The same along a wall, on two brackets. Its back is 0.2 behind."""
    parts = [tube(bend([-0.95, -0.06, 0], [-1.0, 0.0, 0], [-0.9, 0.02, 0], [-0.4, 0, 0], [0.4, 0, 0], [0.9, 0.02, 0], [1.0, 0.0, 0], [0.95, -0.06, 0]), 0.012, IRON, sides=8)]
    for i in (-1, 1):
        parts += [tube(bend([i * 0.7, 0, 0], [i * 0.7, 0.1, -0.05], [i * 0.7, 0.14, -0.14], [i * 0.7, 0.04, -0.2]), 0.011, IRON, sides=7), tube(bend([i * 0.7, 0, 0], [i * 0.7, -0.09, -0.06], [i * 0.7, -0.16, -0.19]), 0.008, IRON, sides=6)]
    return prop(parts, merge=True)


def pendant():
    parts = [lathe([[0, 0], [0.055, 0.012], [0.06, 0.03], [0, 0.03]], 0, 0.87, 0, BRONZE, sides=16), tube(bend([0, 0.88, 0], [0.02, 0.65, 0], [-0.02, 0.4, 0], [0, 0.2, 0]), 0.009, BRONZE, sides=7),
             lathe([[0.13, 0.0], [0.118, 0.01], [0.085, 0.07], [0.06, 0.14], [0.03, 0.2], [0, 0.21]], 0, 0, 0, OPAL, sides=20), lathe([[0, 0.02], [0.05, 0.02], [0.1, 0.012], [0.12, 0.002]], 0, 0, 0, OPAL, sides=20)]
    parts += [tube(bend([0, 0.24, 0], [0.05 * math.cos(t), 0.22, 0.05 * math.sin(t)], [0.082 * math.cos(t), 0.12, 0.082 * math.sin(t)], [0.105 * math.cos(t), 0.06, 0.105 * math.sin(t)]), 0.006, BRONZE, sides=5) for t in (0.4, 2.5, 4.6)]
    return prop(parts, merge=True)


def chest():
    """The oak ice chest. The script hangs its doors."""
    w, h, d = 1.92, 1.84, 0.64
    z = -0.01
    front = 0.31
    parts = [s(w, 0.16, d, 0, 0.1, z, WOOD), s(w, 0.1, d, 0, h - 0.1, z, WOOD), s(0.04, h - 0.1, d, -w / 2 + 0.02, 0.1, z, WOOD), s(0.04, h - 0.1, d, w / 2 - 0.02, 0.1, z, WOOD), s(0.07, h - 0.2, d, 0.0, 0.2, z, WOOD), s(w, h - 0.1, 0.03, 0, 0.1, -0.315, WOOD), s(0.86, 0.08, d, 0.47, 0.94, z, WOOD)]
    parts += [b(0.88, 0.006, d - 0.04, -0.47, 0.26, z, ZINC), b(0.86, 0.006, d - 0.04, 0.47, 0.26, z, ZINC), b(0.86, 0.006, d - 0.04, 0.47, 1.02, z, ZINC), b(0.88, 1.48, 0.006, -0.47, 0.26, -0.295, ZINC), b(0.86, 1.48, 0.006, 0.47, 0.26, -0.295, ZINC)]
    for i in (-1, 1): # Feet that curl.
        parts += [tube(bend([i * (w / 2 - 0.02), 0.14, front - 0.02], [i * (w / 2 + 0.02), 0.09, front], [i * (w / 2 - 0.02), 0.03, front], [i * (w / 2 - 0.09), 0.05, front]), 0.026, WOOD, sides=8), b(0.09, 0.1, 0.09, i * (w / 2 - 0.07), 0, -0.26, WOOD)]
    # The crown: two stems and a lily of nickel.
    parts += [b(w + 0.08, 0.05, d + 0.08, 0, h, z + 0.01, WOOD, r=0.018)]
    for i in (-1, 1):
        parts.append(tube(bend([i * (w / 2 + 0.02), h + 0.04, 0.28], [i * w * 0.42, h + 0.1, 0.28], [i * w * 0.24, h + 0.07, 0.28], [i * w * 0.1, h + 0.17, 0.28], [i * w * 0.03, h + 0.13, 0.28], [i * w * 0.07, h + 0.09, 0.28]), 0.02, WOOD, sides=8))
    parts += [b(0.035, 0.12, 0.016, 0.034 * k, h + 0.1 - 0.01 * abs(k), 0.29, NICKEL, r=0.007, turn=[0, 0, -20 * k]) for k in (-2, -1, 0, 1, 2)]
    # Inside: ice on the left, and what is kept beside it.
    parts += [s(0.4, 0.42, 0.34, -0.66, 0.27, -0.06, ICE, r=0.015), s(0.38, 0.42, 0.34, -0.24, 0.27, -0.06, ICE, r=0.015), b(0.42, 0.38, 0.34, -0.5, 0.695, -0.08, ICE, r=0.015, turn=[0, 6, 0]), b(0.8, 0.02, 0.44, -0.47, 0.264, 0.0, SAWDUST)]
    parts += [b(0.86, 0.02, 0.5, -0.47, 1.18, -0.03, ZINC), sph(0.52, 0.11, 0.15, -0.48, 1.205, 0.02, "#8d9aa0 r0.28 m0.35"), prism([[0, 0], [0.12, 0.08], [0.1, 0], [0.12, -0.08]], 0.02, -0.22, 1.255, 0.02, "#7c898f r0.3 m0.35")]
    for k, (x, c) in enumerate(((0.16, "#f3efe2 r0.3"), (0.25, "#f3efe2 r0.3"), (0.34, "#f0e2b4 r0.3"))): # Milk, milk, cream.
        parts += [lathe([[0, 0], [0.036, 0], [0.038, 0.01], [0.038, 0.13], [0.018, 0.18], [0.021, 0.2], [0, 0.2]], x, 1.026, -0.12, c, sides=14), cyl(0.044, 0.008, x, 1.226, -0.12, PEACOCK)]
    parts += [cyl(0.24, 0.09, 0.66, 1.026, -0.08, "#e8c877 r0.6"), b(0.24, 0.1, 0.12, 0.46, 1.026, 0.1, "#efd98c r0.5", r=0.01), lathe([[0, 0], [0.05, 0], [0.1, 0.05], [0.095, 0.052], [0.045, 0.008], [0, 0.008]], 0.2, 1.026, 0.12, CHINA, sides=18), *[sph(0.04, 0.052, 0.04, 0.2 + 0.03 * math.cos(k * 2.1), 1.05, 0.12 + 0.03 * math.sin(k * 2.1), "#e6cfae r0.6", sides=8) for k in range(3)]]
    parts += [lathe([[0, 0], [0.1, 0], [0.105, 0.14], [0.11, 0.145], [0.03, 0.17], [0, 0.18]], 0.72, 0.266, -0.1, COPPER, sides=20), lathe([[0, 0], [0.08, 0], [0.085, 0.11], [0.09, 0.115], [0.02, 0.135], [0, 0.145]], 0.72, 0.45, -0.1, COPPER, sides=20)]
    return prop(parts, merge=True, script="restaurant/larder/chest")


def jar_shelf():
    parts = []
    for y in (1.2, 1.59):
        parts += [b(1.6, 0.035, 0.27, 0, y, 0, WOOD_, r=0.01)]
    for i in (-1, 1):
        parts += [tube(bend([i * 0.72, 0.98, -0.1], [i * 0.72, 1.06, -0.02], [i * 0.72, 1.18, 0.09]), 0.013, BRASS, sides=7), tube(bend([i * 0.78, 1.2, 0.1], [i * 0.81, 1.4, 0.1], [i * 0.77, 1.58, 0.1], [i * 0.8, 1.8, 0.05], [i * 0.72, 1.9, -0.05], [i * 0.64, 1.84, -0.1]), 0.013, BRASS, sides=7)]
    parts += [tube([[-0.78, 1.28, 0.125], [0.78, 1.28, 0.125]], 0.006, BRASS, sides=6), tube([[-0.78, 1.67, 0.125], [0.78, 1.67, 0.125]], 0.006, BRASS, sides=6), hit(1.6, 0.035, 0.24, 0, 1.2, -0.01), hit(1.6, 0.035, 0.24, 0, 1.59, -0.01)]
    return prop(parts, merge=True, script="restaurant/larder/jars")


def terrine_shelf():
    """Terrines, a raised pie and jellies, on a shelf over the counter. Its back is 0.14 behind."""
    parts = [b(1.7, 0.035, 0.27, 0, 1.72, 0, WOOD_, r=0.01), tube([[-0.83, 1.8, 0.125], [0.83, 1.8, 0.125]], 0.006, BRASS, sides=6)]
    for i in (-1, 1):
        parts += [tube(bend([i * 0.7, 1.5, -0.12], [i * 0.7, 1.58, -0.04], [i * 0.7, 1.7, 0.09]), 0.013, BRASS, sides=7), tube([[i * 0.83, 1.75, 0.125], [i * 0.83, 1.8, 0.125]], 0.006, BRASS, sides=6)]
    for x, m in ((-0.66, "#1f6468 r0.25"), (0.08, "#8a5a34 r0.3")): # Long ones with lids.
        parts += [b(0.3, 0.1, 0.14, x, 1.755, 0, m, r=0.02), b(0.31, 0.03, 0.15, x, 1.85, 0, m, r=0.012), sph(0.035, 0.03, 0.035, x, 1.878, 0, GILT, sides=10)]
    parts += [lathe([[0, 0], [0.1, 0], [0.108, 0.1], [0.118, 0.11], [0.1, 0.13], [0, 0.145]], -0.28, 1.755, 0, "#c98f4a r0.6", sides=20)] + [b(0.05, 0.006, 0.024, -0.28 + 0.05 * math.cos(k * 1.26), 1.89, 0.05 * math.sin(k * 1.26), "#a86c30 r0.6", r=0.002, turn=[0, -72 * k, 8]) for k in range(5)]
    for x, m in ((0.44, "#c9862c r0.05 a0.8"), (0.68, "#a8323a r0.05 a0.8")): # Jellies that never quite stop moving.
        parts += [lathe([[0, 0], [0.09, 0], [0.105, 0.01], [0, 0.012]], x, 1.755, 0, CHINA, sides=22), lathe([[0.08, 0], [0.074, 0.05], [0.055, 0.056], [0.05, 0.1], [0.03, 0.106], [0.024, 0.13], [0, 0.138]], x, 1.767, 0, m, sides=16)]
    return prop(parts, merge=True, lods=True)


def churn():
    parts = legs(1.5, 0.5, 0.36, WOOD_) + [b(1.56, 0.045, 0.56, 0, 0.355, 0, WOOD_, r=0.012)]
    # The bucket: staves under three hoops, and the can inside.
    n = 16
    for k in range(n):
        t = 2 * math.pi * k / n
        parts.append(b(0.071, 0.37, 0.018, 0.176 * math.sin(t), 0.4, 0.04 + 0.176 * math.cos(t), "#9a6a3c r0.75" if k % 2 else "#8c5c32 r0.75", r=0.003, turn=[0, math.degrees(t), 0]))
    parts += [lathe([[0.186, 0], [0.191, 0], [0.191, 0.024], [0.186, 0.024]], 0, y, 0.04, BRASS, sides=32) for y in (0.43, 0.57, 0.71)]
    parts += [cyl(0.34, 0.02, 0, 0.41, 0.04, "#6b4526 r0.8"), lathe([[0, 0], [0.108, 0], [0.108, 0.34], [0.112, 0.345], [0.103, 0.345], [0.1, 0.02], [0, 0.02]], 0, 0.425, 0.04, STEEL)]
    # Ice in a pail and salt in a crock.
    parts += [lathe([[0, 0], [0.11, 0], [0.145, 0.24], [0.15, 0.245], [0.136, 0.24], [0.13, 0.19], [0, 0.19]], -0.52, 0.4, 0.04, ZINC)] + [b(0.055, 0.045, 0.05, -0.52 + 0.09 * math.cos(k * 2.4) * (k % 4) / 3, 0.585 + 0.012 * (k % 3), 0.04 + 0.09 * math.sin(k * 2.4) * (k % 4) / 3, "#d8ecf3 r0.08", r=0.006, turn=[k * 31, k * 47, k * 17]) for k in range(13)]
    parts += [lathe([[0, 0], [0.1, 0], [0.118, 0.03], [0.118, 0.17], [0.1, 0.2], [0.108, 0.215], [0.092, 0.21], [0.092, 0.18], [0, 0.195]], 0.52, 0.4, 0.04, "#d9cfb4 r0.4"), lathe([[0, 0.02], [0.05, 0.01], [0.093, 0]], 0.52, 0.585, 0.04, "#f6f3ec r0.95", sides=16), tube([[0.5, 0.6, 0.04], [0.56, 0.68, 0.06], [0.6, 0.74, 0.07]], 0.008, WOOD_, sides=6)]
    # The shelf of jugs behind it.
    parts += [b(1.4, 0.035, 0.26, 0, 1.085, -0.13, WOOD_, r=0.01), *[tube(bend([i * 0.6, 0.86, -0.245], [i * 0.6, 0.94, -0.16], [i * 0.6, 1.07, -0.04]), 0.013, BRASS, sides=7) for i in (-1, 1)], hit(1.56, 0.4, 0.56, 0, 0, 0), hit(0.37, 0.4, 0.37, 0, 0.4, 0.04)]
    return prop(parts, merge=True, script="restaurant/larder/churn")


def ice_pile():
    parts = [b(0.94, 0.05, 0.9, 0, 0, 0, CRATE), b(0.9, 0.012, 0.86, 0, 0.05, 0, SAWDUST)]
    for x, y, z, t in ((-0.23, 0.06, -0.22, 3), (0.23, 0.06, -0.2, -4), (-0.21, 0.375, -0.23, -5), (0.24, 0.375, -0.21, 2), (0.0, 0.69, -0.22, 7)):
        parts += [b(0.42, 0.3, 0.36, x, y, z, ICE, r=0.015, turn=[0, t, 0]), b(0.4, 0.018, 0.33, x, y + 0.297, z, SAWDUST, r=0.006, turn=[0, t, 0])]
    parts += [b(0.44, 0.29, 0.34, 0, 0.06, 0.26, "#cfe8f0 r0.05 a0.3", r=0.015), b(0.03, 0.05, 0.86, -0.47, 0.03, 0, CRATE), b(0.03, 0.05, 0.86, 0.47, 0.03, 0, CRATE)]
    parts += [sph(0.3, 0.08, 0.2, -0.34, 0.04, 0.33, SAWDUST, sides=12), sph(0.24, 0.07, 0.2, 0.34, 0.04, 0.36, SAWDUST, sides=12)]
    return prop(parts + [hit(0.94, 0.68, 0.5, 0, 0, -0.2), hit(0.94, 0.34, 0.9, 0, 0, 0)], merge=True, script="restaurant/larder/ice_pile")


def tank():
    """A marble foot, a brass frame, and a brass casing at the north end with its pipe."""
    parts = [b(2.36, 0.1, 0.66, 0, 0, 0, "marble_green", r=0.02), b(2.28, 0.54, 0.58, 0, 0.1, 0, MARBLE), b(2.44, 0.07, 0.7, 0, 0.64, 0, "marble_green", r=0.02)]
    for i in (-1, 1): # Lilies climb the front.
        parts += [tube(bend([i * 1.1, 0.12, 0.3], [i * 1.06, 0.34, 0.3], [i * 0.96, 0.54, 0.3], [i * 0.62, 0.59, 0.3], [i * 0.36, 0.48, 0.3], [i * 0.44, 0.38, 0.3], [i * 0.54, 0.44, 0.3]), 0.012, BRASS, sides=6), tube(bend([i * 1.02, 0.44, 0.3], [i * 0.84, 0.36, 0.3], [i * 0.74, 0.2, 0.3], [i * 0.86, 0.15, 0.3]), 0.009, BRASS, sides=6)]
    parts += [b(0.04, 0.17, 0.014, 0.042 * k, 0.3 - 0.013 * abs(k), 0.3, BRASS, r=0.008, turn=[0, 0, -21 * k]) for k in (-2, -1, 0, 1, 2)]
    x0, x1, f, bk, t = -0.945, 1.145, 0.268, -0.3, 1.17
    parts += [b(x1 - x0 + 0.06, 0.03, 0.03, (x0 + x1) / 2, 0.7, f, BRASS, r=0.008), b(x1 - x0 + 0.06, 0.035, 0.035, (x0 + x1) / 2, t - 0.02, f, BRASS, r=0.01), b(x1 - x0 + 0.06, 0.035, 0.035, (x0 + x1) / 2, t - 0.02, bk - 0.005, BRASS, r=0.01), b(0.035, 0.035, 0.6, x1 + 0.012, t - 0.02, -0.02, BRASS, r=0.01),
              b(0.035, 0.47, 0.035, x1 + 0.012, 0.7, f, BRASS, r=0.01), b(0.02, 0.45, 0.56, x1 + 0.02, 0.7, -0.02, BRASS), b(2.1, 0.47, 0.015, 0.1, 0.7, bk - 0.01, BRASS)]
    parts += [b(0.25, 0.5, 0.62, -1.075, 0.7, -0.005, BRASS, r=0.015), b(0.27, 0.03, 0.64, -1.075, 1.19, -0.005, BRASS, r=0.01), tube(bend([-1.075, 1.2, -0.1], [-1.075, 1.5, -0.12], [-1.05, 1.9, -0.22], [-1.1, 2.4, -0.24], [-1.075, 3.29, -0.24]), 0.06, BRASS, sides=14)]
    parts += [lathe([[0.06, 0], [0.085, 0.005], [0.085, 0.03], [0.06, 0.035]], -1.075, y, z, BRASS, sides=18) for y, z in ((1.215, -0.1), (3.25, -0.24))]
    parts += [hit(2.4, 0.72, 0.7, 0, 0, 0), hit(2.4, 0.4, 0.5, 0, 0.7, -0.04)]
    return prop(parts, merge=True, script="restaurant/larder/lobsters")


def stand():
    parts = legs(0.94, 0.4, 0.74) + [b(1.02, 0.02, 0.5, 0, 0.74, 0, ZINC), *[b(1.02, 0.045, 0.014, 0, 0.75, j * 0.245, ZINC, r=0.005) for j in (-1, 1)], *[b(0.014, 0.045, 0.5, i * 0.505, 0.75, 0, ZINC, r=0.005) for i in (-1, 1)]]
    parts += [cyl(0.3, 0.018, 0, 0.837, 0, ZINC), cyl(0.05, 0.08, 0, 0.76, 0, BRASS), *[cyl(0.28, 0.018, i * 0.32, 0.782, 0.04, ZINC) for i in (-1, 1)], *[cyl(0.05, 0.03, i * 0.32, 0.755, 0.04, BRASS) for i in (-1, 1)]]
    parts += [tube([[0, 0.74, -0.1], [0, 0.45, -0.1], [0.02, 0.3, -0.1]], 0.014, ZINC, sides=7), lathe([[0, 0], [0.11, 0], [0.14, 0.2], [0.146, 0.205], [0.13, 0.2], [0.12, 0.13], [0, 0.13]], 0.02, 0.0, -0.1, COPPER), hit(1.02, 0.78, 0.5, 0, 0, 0)]
    return prop(parts, merge=True, script="restaurant/larder/stand")


def desk():
    w, d, h = 1.36, 0.58, 0.76
    parts = legs(w, d, h - 0.03, WOOD_) + [b(w, 0.035, d, 0, h - 0.035, 0, WOOD_, r=0.012), b(w - 0.14, 0.1, d - 0.12, 0, h - 0.13, -0.01, WOOD_, r=0.01), b(0.62, 0.003, 0.4, 0.04, h, 0.05, "#1d4a4c r0.75")]
    parts += [b(1.2, 0.03, 0.2, 0, 1.3, -0.2, WOOD_, r=0.01), *[tube(bend([i * 0.5, 1.12, -0.29], [i * 0.5, 1.18, -0.22], [i * 0.5, 1.29, -0.13]), 0.011, BRASS, sides=6) for i in (-1, 1)]]
    # Shells and a dead compass, along the back.
    parts += [cyl(0.07, 0.02, 0.45, 1.33, -0.19, BRASS), cyl(0.058, 0.002, 0.45, 1.35, -0.19, PAPERWHITE), lathe([[0, 0], [0.022, 0.0], [0.03, 0.02], [0.018, 0.045], [0, 0.07]], -0.46, 1.33, -0.19, "#d8b49a r0.5", sides=12), hit(w, h, d, 0, 0, 0)]
    return prop(parts, merge=True)


def stool():
    parts = [cyl(0.36, 0.035, 0, 0.45, 0, WOOD_), lathe([[0, 0], [0.165, 0], [0.175, 0.012], [0.16, 0.03], [0, 0.034]], 0, 0.483, 0, VELVET_)]
    parts += [tube(bend([0.2 * math.cos(t), 0, 0.2 * math.sin(t)], [0.15 * math.cos(t), 0.16, 0.15 * math.sin(t)], [0.16 * math.cos(t), 0.34, 0.16 * math.sin(t)], [0.11 * math.cos(t), 0.46, 0.11 * math.sin(t)]), 0.015, WOOD_, sides=6) for t in (0.6, 0.6 + math.pi / 2, 0.6 + math.pi, 0.6 + 1.5 * math.pi)]
    return prop(parts + [hit(0.34, 0.5, 0.34, 0, 0, 0)], merge=True, seats=[{"at": [0, 0.515, 0], "size": [0.4, 0.9, 0.4]}])


def phonograph():
    parts = [b(0.3, 0.12, 0.24, 0, 0, 0, WOOD_, r=0.012), b(0.33, 0.02, 0.27, 0, 0, 0, WOOD_, r=0.008), b(0.33, 0.015, 0.27, 0, 0.12, 0, WOOD_, r=0.006), b(0.2, 0.012, 0.07, 0, 0.135, 0.06, IRON), b(0.012, 0.075, 0.05, -0.1, 0.14, 0.06, IRON), b(0.012, 0.075, 0.05, 0.075, 0.14, 0.06, IRON), tube([[-0.13, 0.19, 0.06], [0.1, 0.19, 0.06]], 0.006, NICKEL, sides=6)]
    parts += [tube(bend([0.17, 0.07, 0], [0.2, 0.07, 0], [0.2, 0.03, 0.03], [0.24, 0.03, 0.03]), 0.006, NICKEL, sides=6)]
    # The horn: a flower on a bent stem.
    parts += [tube(bend([-0.02, 0.225, 0.06], [-0.02, 0.28, 0.02], [-0.02, 0.36, -0.03], [-0.02, 0.42, 0.02]), 0.013, NICKEL, sides=8)]
    outline = [[0.012, 0], [0.018, 0.05], [0.034, 0.12], [0.07, 0.19], [0.13, 0.235], [0.17, 0.245], [0.166, 0.249], [0.125, 0.242], [0.066, 0.2], [0.03, 0.125], [0.012, 0.05]]
    parts += [lathe(outline, -0.02, 0.31, 0.12, "#1f6468 r0.35 m0.3", sides=20, turn=[78, 0, 0])]
    return prop(parts, merge=True, script="restaurant/larder/phonograph")


def desk_lamp():
    parts = [lathe([[0, 0], [0.07, 0], [0.075, 0.012], [0.03, 0.028], [0.016, 0.05], [0, 0.05]], 0, 0, 0, BRONZE, sides=18), tube(bend([0, 0.04, 0], [0.02, 0.16, -0.03], [-0.02, 0.3, -0.04], [0, 0.42, 0.02], [0, 0.4, 0.085]), 0.009, BRONZE, sides=7),
             lathe([[0.1, 0], [0.095, 0.02], [0.06, 0.075], [0.022, 0.1], [0.02, 0.1], [0.055, 0.072], [0.09, 0.018]], 0, 0.315, 0.085, "#e8a45c r0.4 g0.5", sides=20)]
    return prop(parts, merge=True, script="restaurant/larder/desk_lamp")


def barometer():
    parts = [cyl(0.28, 0.03, 0, -0.015, 0.015, WOOD_, turn=[90, 0, 0]), lathe([[0.1, 0], [0.13, 0], [0.132, 0.02], [0.12, 0.034], [0.108, 0.03], [0.108, 0.01]], 0, -0.017, 0.032, BRASS, sides=32, turn=[90, 0, 0]), cyl(0.226, 0.012, 0, -0.006, 0.038, PAPERWHITE, turn=[90, 0, 0]),
             b(0.09, 0.27, 0.022, 0, -0.4, 0.012, WOOD_, r=0.01), b(0.05, 0.21, 0.004, 0, -0.37, 0.026, PAPERWHITE), cyl(0.0065, 0.17, 0, -0.35, 0.032, GLASS), sph(0.012, 0.014, 0.01, 0, -0.35, 0.033, "#8c1f1c r0.3", sides=10)]
    parts += [b(0.012, 0.0012, 0.001, 0.015, -0.34 + 0.016 * k, 0.029, INK) for k in range(10)]
    parts += [tube(bend([i * 0.05, 0.13, 0.015], [i * 0.08, 0.18, 0.015], [i * 0.02, 0.22, 0.015], [i * 0.04, 0.17, 0.015]), 0.008, BRASS, sides=6) for i in (-1, 1)]
    return prop(parts, merge=True, script="restaurant/larder/barometer")


def knot_board():
    parts = [b(0.62, 0.34, 0.018, 0, -0.17, 0.005, "#1d3f42 r0.7", r=0.005)]
    parts += [b(0.66, 0.025, 0.03, 0, y, 0.008, WOOD_, r=0.008) for y in (-0.185, 0.16)] + [b(0.025, 0.37, 0.03, i * 0.32, -0.185, 0.008, WOOD_, r=0.008) for i in (-1, 1)]
    parts += [cyl(0.014, 0.02, i * 0.225, -0.01, 0.024, BRASS, turn=[90, 0, 0]) for i in (-1, 1)]
    return prop(parts, merge=True, script="restaurant/larder/knots")


def bottle_cradle():
    parts = [b(0.28, 0.018, 0.09, 0.02, 0, 0, WOOD_, r=0.006)] + [prism([[-0.045, 0], [-0.05, 0.05], [-0.03, 0.052], [0, 0.036], [0.03, 0.052], [0.05, 0.05], [0.045, 0]], 0.014, x, 0.016, 0, WOOD_, turn=[0, 90, 0]) for x in (-0.03, 0.09)]
    return prop(parts, merge=True, script="restaurant/larder/ship")


def rope_coil():
    """Rope on a hook, a cork float and a lantern that has gone out."""
    parts = [cyl(0.02, 0.12, 0, 0, 0.05, BRASS, turn=[90, 0, 0])]
    for k in range(5):
        r, dx = 0.13 + 0.006 * k, 0.008 * (k % 3 - 1)
        parts.append(tube([[dx + r * 0.72 * math.sin(2 * math.pi * j / 18), -r - 0.02 + r * math.cos(2 * math.pi * j / 18), 0.022 + 0.014 * k] for j in range(19)], 0.0085, "#b89a68 r0.95", sides=6))
    parts += [tube(bend([-0.03, -0.13, 0.1], [0.03, -0.15, 0.105], [0.035, -0.17, 0.05], [-0.035, -0.16, 0.05], [-0.02, -0.3, 0.07], [0.02, -0.46, 0.05]), 0.0085, "#b89a68 r0.95", sides=6), sph(0.12, 0.12, 0.12, 0.02, -0.57, 0.07, "#5f9a8c r0.12 m0.1", sides=16)]
    return prop(parts, merge=True)


def tube_mouth():
    parts = [tube(bend([0, 1.79, 0.02], [0, 1.0, 0.02], [0.02, 0.4, 0.02], [0, 0.12, 0.02], [0, 0.02, 0.03], [0, 0, 0.07]), 0.02, BRASS, sides=10), lathe([[0.02, 0], [0.024, 0.02], [0.044, 0.05], [0.041, 0.052], [0.018, 0.02]], 0, -0.03, 0.09, BRASS, sides=20, turn=[90, 0, 0]), b(0.17, 0.055, 0.008, 0, -0.14, 0.006, PEACOCK)]
    return prop(parts + [b(0.05, 0.03, 0.05, 0, y, 0.02, BRASS, r=0.008) for y in (0.4, 1.2)], merge=True, script="restaurant/larder/speaking_tube")


def scale():
    parts = [b(0.2, 0.025, 0.17, 0, 0, 0, IRON, r=0.01), b(0.17, 0.2, 0.12, 0, 0.025, 0, PEACOCK, r=0.03), cyl(0.176, 0.02, 0, 0.125, 0.06, BRASS, turn=[90, 0, 0]), cyl(0.09, 0.012, 0, 0.222, 0, BRASS)]
    return prop(parts + [hit(0.2, 0.25, 0.17, 0, 0, 0)], merge=True, script="restaurant/larder/scale")


def slicer():
    red = "#8c1f1c r0.25"
    parts = [b(0.58, 0.05, 0.36, 0.0, 0.02, 0, red, r=0.02), b(0.56, 0.02, 0.34, 0, 0, 0, IRON), b(0.1, 0.2, 0.1, 0.12, 0.06, -0.07, red, r=0.03), b(0.28, 0.02, 0.3, -0.11, 0.07, 0, STEEL, r=0.006), b(0.02, 0.09, 0.26, -0.02, 0.075, 0, STEEL), b(0.02, 0.09, 0.26, -0.2, 0.075, 0, STEEL), cyl(0.04, 0.16, 0.22, 0.25, 0.06, BRASS, turn=[0, 0, 90]), b(0.07, 0.2, 0.08, 0.17, 0.06, 0.06, red, r=0.02), b(0.17, 0.003, 0.2, 0.17, 0.066, -0.02, PAPERWHITE)]
    parts += [tube(bend([-0.26, 0.05, 0.183], [-0.18, 0.062, 0.183], [-0.05, 0.036, 0.183], [0.08, 0.06, 0.183], [0.2, 0.045, 0.183], [0.25, 0.055, 0.183]), 0.003, BRASS, sides=4), hit(0.58, 0.1, 0.36, 0, 0, 0)]
    return prop(parts, merge=True, script="restaurant/larder/slicer")


def butter():
    return prop([b(0.54, 0.024, 0.26, 0.0, 0, 0, "#a5794b r0.75", r=0.008), lathe([[0, 0], [0.09, 0], [0.12, 0.014], [0.12, 0.017], [0, 0.036]], -0.17, 0.022, -0.02, CHINA, sides=24), b(0.16, 0.012, 0.03, -0.02, 0.024, -0.09, WOOD_, r=0.005)], merge=True, script="restaurant/larder/butter")


def caviar():
    return prop([cyl(0.13, 0.078, 0, 0.0, 0, "#1b4f8a r0.25 m0.3"), cyl(0.133, 0.01, 0, 0.075, 0, "#d9b45c r0.3 m0.8"), cyl(0.132, 0.008, 0, 0.02, 0, "#d9b45c r0.3 m0.8")], script="restaurant/larder/caviar")


def lemons():
    return prop([lathe([[0, 0], [0.05, 0], [0.09, 0.02], [0.125, 0.06], [0.121, 0.062], [0.085, 0.026], [0.045, 0.01], [0, 0.01]], 0, 0, 0, "#1f6468 r0.25", sides=28)], script="restaurant/larder/lemons")


def band_(w):
    """The line of peacock tiles that runs round the room over the doors, flat at the back."""
    n = max(1, round(w))
    parts = [b(w, 0.15, 0.012, 0, 0, 0.006, PEACOCK_TILE), b(w, 0.014, 0.02, 0, 0.15, 0.01, CREAM), b(w, 0.014, 0.02, 0, -0.014, 0.01, CREAM)]
    for k in range(n):
        x = -w / 2 + w * (k + 0.5) / n
        parts.append(tube(bend([x - 0.42, 0.03, 0.013], [x - 0.24, 0.1, 0.013], [x - 0.08, 0.045, 0.013], [x, 0.03, 0.013], [x + 0.08, 0.045, 0.013], [x + 0.24, 0.1, 0.013], [x + 0.42, 0.03, 0.013]), 0.006, GILT, sides=4))
        parts += [b(0.018, 0.075, 0.008, x + 0.02 * j, 0.048 - 0.005 * abs(j), 0.014, CREAM, r=0.003, turn=[0, 0, -22 * j]) for j in (-1, 0, 1)]
    return prop(parts, merge=True)


def drain():
    return prop([cyl(0.36, 0.006, 0, 0, 0, BRASS)] + [cyl(0.03, 0.002, r * math.cos(t), 0.0055, r * math.sin(t), INK) for r, n in ((0.06, 6), (0.12, 12)) for t in (2 * math.pi * k / n for k in range(n))], merge=True)


def cask():
    parts = [lathe([[0, 0], [0.2, 0], [0.235, 0.14], [0.25, 0.32], [0.235, 0.5], [0.2, 0.64], [0.185, 0.64], [0.185, 0.6], [0, 0.6]], 0, 0, 0, "#7a4f2a r0.8")]
    parts += [lathe([[r, 0], [r + 0.006, 0.003], [r + 0.006, 0.032], [r, 0.035]], 0, y, 0, IRON) for y, r in ((0.06, 0.216), (0.18, 0.242), (0.42, 0.242), (0.54, 0.222))]
    return prop(parts + [hit(0.46, 0.62, 0.46, 0, 0, 0)], merge=True, script="restaurant/larder/pile")


def crates():
    return prop(crate(0.6, 0.42, 0.24) + crate(0.6, 0.42, 0.24, 0, 0.245) + [b(0.56, 0.02, 0.38, 0, 0.4, 0, "#46502c r0.95"), hit(0.6, 0.49, 0.42, 0, 0, 0)], merge=True, script="restaurant/larder/pile")


PROPS = {f"rest_larder_{k}": v for k, v in {
    "oyster_bench": oyster_bench(), "bench_pile": prop([], script="restaurant/larder/pile"), "counter": counter(), "island": island(), "gantry": gantry(), "herb_rail": herb_rail(), "pendant": pendant(), "chest": chest(), "jar_shelf": jar_shelf(),
    "churn": churn(), "ice_pile": ice_pile(), "tank": tank(), "stand": stand(), "desk": desk(), "stool": stool(), "phonograph": phonograph(), "desk_lamp": desk_lamp(), "barometer": barometer(), "knot_board": knot_board(),
    "ship": bottle_cradle(), "rope_coil": rope_coil(), "speaking_tube": tube_mouth(), "scale": scale(), "slicer": slicer(), "butter": butter(), "caviar": caviar(), "hanging": prop([], script="restaurant/larder/hanging"),
    "band_775": band_(7.74), "band_610": band_(6.09), "drain": drain(), "cask": cask(), "crates": crates(), "tap": prop([], script="tap"), "lemons": lemons(), "terrines": terrine_shelf(),
}.items()}


def L(id, kind, x, z, yaw=0, y=None, **k):
    return P("larder_" + id, "rest_larder_" + kind, x, z, yaw, y, **k)


def sign(id, x, z, yaw, y, standing=True):
    return paper("larder_" + id, x, z, yaw, y, "restaurant_larder/" + id.split("_")[-1], standing=standing, **({"fixed": True} if standing else {}))


N, S, W, E = -4.9, 1.2, 12.1, 19.85 # The walls' faces.
PLACES = [
    L("chest", "chest", 13.42, N + 0.34), L("jars", "jar_shelf", W + 0.14, -3.2, 90),
    L("crates", "crates", W + 0.26, -2.95, 90, width=0.54, depth=0.36, height=0.41, count=20, seed_number=3), L("cask", "cask", W + 0.3, -3.72, 0, width=0.32, depth=0.32, height=0.585, count=9, seed_number=8),
    # The island, and what hangs over it.
    L("island", "island", 16.1, -1.45), L("caviar", "caviar", 16.92, -1.57, 0, TOP + 0.03), L("gantry", "gantry", 16.1, -1.45), L("pendant_mid", "pendant", 16.1, -1.45, 0, 2.4),
    *[L("hung_" + n, "hanging", 16.1 + x, -1.45, yaw, 2.6, what=w) for n, x, w, yaw in (("ham_a", -1.02, "ham", 20), ("ham_b", -0.72, "ham", 110), ("sausage", 0.72, "sausage", 0), ("ham_c", 1.02, "ham", 200))],
    sign("sign_carving", 16.62, -1.2, 0, TOP + 0.003, standing=False),
    # The oysters, and Gaspard's herbs over them.
    L("oysters", "oyster_bench", 15.55, S - 0.32, 180), L("bench_pile", "bench_pile", 16.11, S - 0.34, 180, TOP + 0.02, width=0.44, depth=0.32, height=0.0, count=18, seed_number=1),
    L("lemons", "lemons", 14.8, S - 0.3, 180, TOP), L("herb_rail", "herb_rail", 15.55, S - 0.2, 180, 2.1), *[L("hung_" + w, "hanging", 15.55 + x, S - 0.2, 180 + 40 * i, 2.09, what=w) for i, (x, w) in enumerate(((-0.6, "thyme"), (-0.2, "garlic"), (0.2, "lavender"), (0.6, "bay")))],
    sign("opening", 15.3, S - 0.012, 180, 1.45), L("speaking_tube", "speaking_tube", 14.25, S - 0.005, 180, 1.5),
    # The marble counter.
    L("counter", "counter", 18.2, S - 0.32, 180), L("slicer", "slicer", 18.95, S - 0.33, 180, TOP), L("scale", "scale", 18.3, S - 0.36, 180, TOP), L("butter", "butter", 17.85, S - 0.3, 180, TOP), L("tap", "tap", 17.3, S - 0.32, 180, spout=[0, 1.3, 0.03], fall=0.34),
    L("terrines", "terrines", 18.35, S - 0.15, 180),
    # The sorbet and the ice.
    L("churn", "churn", 17.75, N + 0.29), sign("churn_card_churn", 18.72, N + 0.012, 0, 1.45), L("ice_pile", "ice_pile", 19.3, N + 0.47),
    L("tank", "tank", 19.47, -1.95, -90), sign("notice", E - 0.012, -1.12, -90, 1.86), L("stand", "stand", 19.55, 0.0, -90),
    # Gaspard's corner.
    L("desk", "desk", 12.95, S - 0.31, 180), L("stool", "stool", 12.95, 0.38), L("phonograph", "phonograph", 13.4, S - 0.36, 190, 0.76), L("desk_lamp", "desk_lamp", 12.42, S - 0.36, 160, 0.76), sign("log", 12.9, S - 0.24, 180, 0.765, standing=False),
    L("ship", "ship", 12.92, S - 0.12, 180, 1.33), L("knots", "knot_board", 12.95, S - 0.003, 180, 1.83), L("barometer", "barometer", W + 0.003, 0.12, 90, 1.68), sign("tides", W + 0.012, -0.36, 90, 1.55), L("rope", "rope_coil", W + 0.003, 0.62, 90, 1.9),
    L("pendant_west", "pendant", 13.9, -2.4, 0, 2.4), L("pendant_east", "pendant", 18.3, -2.6, 0, 2.4), L("drain", "drain", 14.2, -1.2),
    L("band_north", "band_775", (W + E) / 2, N, 0, 2.24), L("band_south", "band_775", (W + E) / 2, S, 180, 2.24), L("band_west", "band_610", W, (N + S) / 2, 90, 2.24), L("band_east", "band_610", E, (N + S) / 2, -90, 2.24),
]
COOL = "#d5e2ea"
LIGHTS = [glow("larder_mid", 16.1, -1.45, 2.3, 1.0, 5.5, COOL), glow("larder_west", 13.9, -2.4, 2.3, 0.8, 5, COOL), glow("larder_east", 18.3, -2.6, 2.3, 0.8, 5, COOL), glow("larder_bench", 15.6, 0.2, 2.2, 0.6, 4, COOL), glow("larder_counter", 18.3, 0.1, 2.2, 0.6, 4, COOL), glow("larder_desk", 12.7, 0.5, 1.4, 0.7, 3.2, LAMP)]


def view(name, x, z, yaw, pitch=0, y=1.67):
    return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch}


def using(name, node):
    return {"name": name, "at": [16, 1.67, -3], "yaw": 0, "pitch": 0, "station": f"Generated/Props/{node}/Station", "use": True}


VIEWS = [view("wide", 12.5, -1.0, -80, -8), view("back", 19.0, -3.3, 125, -8), view("gaspard", 13.6, -0.75, 165, -8), view("island", 16.1, 0.1, 0, -14), view("bench", 15.6, -0.5, 180, -16), view("counter", 18.2, -0.5, 180, -18),
         view("tank", 17.7, -1.95, -90, -12), view("churn", 17.7, -3.0, 0, -18), view("chest", 13.6, -2.6, 5, -10), view("ice", 18.9, -3.0, -20, -30), view("shelf", 13.6, -3.2, 90, -12),
         using("oysters", "LarderOysters"), using("carving", "LarderIsland")]
