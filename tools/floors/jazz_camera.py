"""Birdie Kane's rooms at the Lull: the studio where she takes portraits, and her darkroom.

She photographs the tables, develops the plates while the band plays and sells the prints in
cardboard folders within the hour. Scripts are in game/props/jazz_club/camera/, and pictures come
from tools/jazz_club/camera_*.py. The prints are kept by LullCameraAlbum (`camera_basket`).
"""
from jazz_kit import *

S = "jazz_club/camera/"
OAK, CHERRY, TIN, ENAMEL = "#8a5a34 r0.5", "#5e2f1e r0.38", "#1b1a1d r0.45", "#e9ece8 r0.3"
CARD, INK, AMBER = "#e6dabd r0.8", "#1b1613 r0.8", "#4a2410 r0.12"
SAFE = "#ff3018"


def legs(w, d, h, mat=OAK, t=0.05, x=0, z=0):
    return [b(t, h, t, x + sx * (w / 2 - t / 2), 0, z + sz * (d / 2 - t / 2), mat) for sx in (-1, 1) for sz in (-1, 1)]


def table(w, d, h, mat=OAK, top=None, shelf=None, drawers=0):
    """A plain work table. Its solid part is the top and the space under it."""
    parts = [hit(w, h, d, 0, 0, 0), b(w, 0.035, d, 0, h - 0.035, 0, top or mat, r=0.006), b(w - 0.08, 0.11, d - 0.08, 0, h - 0.145, 0, mat), *legs(w - 0.04, d - 0.04, h - 0.04, mat)]
    for i in range(drawers):
        x = (i - (drawers - 1) / 2) * (w - 0.12) / drawers
        parts += [b((w - 0.12) / drawers - 0.03, 0.085, 0.012, x, h - 0.133, d / 2 - 0.038, mat, r=0.003), sph(0.026, 0.026, 0.02, x, h - 0.105, d / 2 - 0.025, "#b8924e r0.32 m0.9", sides=10)]
    if shelf:
        parts += [b(w - 0.08, 0.025, d - 0.08, 0, shelf, 0, mat)]
    return parts


def bottle(x, y, z, r, h, glass=AMBER, cap=INK, label=True, mat=CARD):
    parts = [lathe([[0, 0], [r * 0.94, 0], [r, 0.006], [r, h * 0.62], [r * 0.8, h * 0.72], [r * 0.34, h * 0.82], [r * 0.34, h * 0.93], [0, h * 0.93]], x, y, z, glass, sides=16),
             lathe([[0, 0], [r * 0.42, 0], [r * 0.42, h * 0.09], [0, h * 0.09]], x, y + h * 0.92, z, cap, sides=12)]
    if label:
        parts.append(b(r * 1.25, h * 0.3, 0.002, x, y + h * 0.2, z + r * 0.985, mat))
        parts += [b(r * 0.9, 0.003, 0.0025, x, y + h * (0.27 + 0.06 * i), z + r * 0.985, INK) for i in range(3)]
    return parts


def bench():
    """The wet bench. Its trays, paper and timer are made by enlarger.gd."""
    w, d, h = 3.3, 0.72, 0.9
    parts = [hit(w, h, d, 0, 0, 0), b(w, 0.04, d, 0, h - 0.04, 0, "#23252b r0.35", r=0.005), b(w, 0.05, 0.02, 0, h, -d / 2 + 0.01, "#23252b r0.35")]
    for i in range(5):
        x = -w / 2 + 0.04 + i * (w - 0.08) / 4
        parts += [b(0.06, h - 0.04, 0.06, x, 0, z, OAK) for z in (-0.31, 0.31)]
    parts += [b(w - 0.1, 0.03, d - 0.1, 0, 0.2, 0, OAK), b(w - 0.06, 0.1, 0.03, 0, h - 0.14, 0.32, OAK)]
    # Under the bench: boxes of paper, a bucket and spare trays.
    for i, (x, bw, bh, c) in enumerate([(-1.35, 0.34, 0.08, "#a5452f r0.7"), (-1.33, 0.33, 0.07, "#c9a24a r0.7"), (-1.36, 0.34, 0.08, "#a5452f r0.7"), (-0.85, 0.42, 0.26, "#8f7a52 r0.9")]):
        parts.append(b(bw, bh, 0.3, x, 0.23 + (0 if i in (0, 3) else 0.081 if i == 1 else 0.152), 0.02 * i, c, r=0.004, turn=[0, 3 * i - 4, 0]))
    parts += [lathe([[0, 0], [0.12, 0], [0.15, 0.26], [0.158, 0.262], [0.158, 0.272], [0.146, 0.27], [0.116, 0.012], [0, 0.012]], 0.1, 0.23, 0, "#8d9190 r0.45 m0.7", sides=20), tube([[-0.15, 0.26, 0], [-0.11, 0.2, 0.12], [0.11, 0.2, 0.12], [0.15, 0.26, 0]], 0.004, IRON, x=0.1, y=0.23)]
    for i in range(3):
        parts.append(b(0.44, 0.05, 0.34, 0.85, 0.23 + i * 0.053, 0, ["#e6dabd r0.35", "#e9ece8 r0.35", "#b23a2a r0.35"][i], r=0.01, turn=[0, i * 3 - 3, 0]))
    # The enlarger: a baseboard with its easel, a column, and a lamp house like a milk churn.
    x, z = -1.12, 0.04
    parts += [b(0.5, 0.02, 0.46, x, h, z, CHERRY, r=0.004), b(0.34, 0.003, 0.29, x, h + 0.018, z, TIN)]
    for sx in (-1, 1):
        parts.append(b(0.014, 0.005, 0.27, x + sx * 0.146, h + 0.021, z, NICKEL))
    for sz in (-1, 1):
        parts.append(b(0.306, 0.005, 0.014, x, h + 0.021, z + sz * 0.122, NICKEL))
    parts += [cyl(0.05, 1.02, x, h + 0.02, z - 0.27, NICKEL), cyl(0.09, 0.03, x, h + 0.02, z - 0.27, IRON), b(0.1, 0.1, 0.12, x, 1.56, z - 0.25, IRON, r=0.01), b(0.05, 0.05, 0.2, x, 1.585, z - 0.12, IRON, r=0.006)]
    parts += [lathe([[0, 0], [0.028, 0], [0.028, 0.03], [0.036, 0.034], [0.036, 0.05], [0.05, 0.055], [0.075, 0.12], [0.115, 0.125], [0.115, 0.14], [0, 0.14]], x, 1.42, z, TIN, sides=26),
              b(0.25, 0.012, 0.22, x, 1.56, z, NICKEL, r=0.003), b(0.27, 0.014, 0.05, x + 0.02, 1.572, z, IRON),
              lathe([[0, 0], [0.12, 0], [0.128, 0.02], [0.128, 0.17], [0.1, 0.25], [0.05, 0.28], [0.05, 0.3], [0.07, 0.305], [0.066, 0.325], [0, 0.34]], x, 1.586, z, "#3a4a44 r0.35", sides=30)]
    parts += [lathe([[0.129, 0], [0.133, 0.002], [0.133, 0.008], [0.129, 0.01]], x, 1.62 + i * 0.03, z, IRON, sides=26) for i in range(4)]
    parts += [tube([[0, 0, 0], [0.02, -0.12, -0.1], [0.0, -0.35, -0.2], [0.02, -0.72, -0.3]], 0.005, INK, x=x, y=1.9, z=z), cyl(0.05, 0.02, x + 0.06, 1.6, z - 0.25, NICKEL, turn=[0, 0, 90])]
    # A shelf of chemicals over the trays.
    parts += [b(1.7, 0.024, 0.17, 0.72, 1.36, -0.27, OAK), *[b(0.02, 0.12, 0.13, sx, 1.24, -0.285, OAK) for sx in (0.0, 0.72, 1.45)]]
    for i, (bx, r, bh, glass) in enumerate([(0.0, 0.055, 0.26, AMBER), (0.13, 0.055, 0.26, AMBER), (0.26, 0.055, 0.24, AMBER), (0.42, 0.045, 0.2, "#1c2c26 r0.12"), (0.54, 0.045, 0.2, "#1c2c26 r0.12"), (0.95, 0.06, 0.28, AMBER), (1.09, 0.06, 0.28, AMBER), (1.24, 0.045, 0.18, "#a9bcc0 r0.08"), (1.36, 0.045, 0.18, "#a9bcc0 r0.08"), (1.48, 0.04, 0.16, AMBER)]):
        parts += bottle(bx, 1.384, -0.275, r, bh, glass, INK if i % 3 else "#a03028 r0.5")
    parts += [lathe([[0, 0], [0.032, 0], [0.036, 0.13], [0.04, 0.135], [0.034, 0.13], [0.03, 0.006], [0, 0.006]], 0.75, 1.384, -0.26, "#c8d4d2 r0.05", sides=16)] # A graduate.
    # What is wiped up with, and tins.
    parts += [b(0.2, 0.012, 0.16, 1.4, h, 0.18, "#c9c2ae r0.95", r=0.005, turn=[0, 20, 0]), b(0.16, 0.012, 0.14, 1.42, h + 0.012, 0.16, "#bdb59e r0.95", r=0.005, turn=[0, -12, 0]),
              lathe([[0, 0], [0.05, 0], [0.05, 0.11], [0.053, 0.112], [0.053, 0.125], [0, 0.125]], 1.42, h, -0.16, "#c9a24a r0.5 m0.3", sides=20)]
    return prop(parts, script=S + "enlarger")


def counter():
    """The darkroom's other side: a stone sink and the counter for the tank."""
    w, d, h = 2.9, 0.6, 0.9
    parts = [hit(w, h, d, 0, 0, 0)]
    parts += [b(2.12, 0.04, d, -0.39, h - 0.04, 0, OAK, r=0.005), b(w, 0.03, d - 0.08, 0, 0.16, 0, OAK)]
    for x in (-1.41, -0.68, 0.05, 0.64, 1.41):
        parts += [b(0.05, h - 0.04, 0.05, x, 0, z, OAK) for z in (-0.25, 0.25)]
    sx, st = 1.05, "#c9c7bf r0.45"
    parts += [b(0.8, 0.03, 0.56, sx, 0.62, 0, st, r=0.008), *[b(0.05, 0.28, 0.56, sx + s_ * 0.375, 0.62, 0, st, r=0.012) for s_ in (-1, 1)], *[b(0.8, 0.28, 0.05, sx, 0.62, s_ * 0.255, st, r=0.012) for s_ in (-1, 1)],
              cyl(0.06, 0.006, sx, 0.65, 0.0, NICKEL), tube([[0, 0.62, 0], [0, 0.42, 0], [0.04, 0.34, 0], [0.08, 0.42, 0], [0.08, 0.44, -0.24]], 0.02, "#8d8f8c r0.4 m0.7", x=sx)]
    parts += [b(0.8, 0.45, 0.012, sx, 0.94, -0.294, ENAMEL)] # Splashback
    parts += [b(0.05, 0.02, 0.05, sx - 0.28, 0.9, 0.2, "#d9694f r0.4", r=0.008)]
    # Jugs and carboys underneath, plate boxes on the counter.
    parts += bottle(-1.1, 0.19, 0, 0.12, 0.42) + bottle(-0.82, 0.19, 0.04, 0.12, 0.42) + bottle(-0.4, 0.19, -0.02, 0.1, 0.34, "#1c2c26 r0.12") + bottle(-0.14, 0.19, 0.05, 0.1, 0.34, "#a9bcc0 r0.08")
    for i, (x, y, c) in enumerate([(-1.2, 0, "#c9a24a r0.7"), (-1.19, 0.05, "#a5452f r0.7"), (-1.21, 0.1, "#c9a24a r0.7")]):
        parts += [b(0.17, 0.048, 0.22, x, h + y, -0.02, c, r=0.003, turn=[0, i * 5 - 4, 0]), b(0.1, 0.02, 0.002, x, h + y + 0.014, 0.092 + 0.002 * i, CARD, turn=[0, i * 5 - 4, 0])]
    parts += [b(0.2, 0.03, 0.03, -0.86, h, 0.12, "#1b1a1d r0.6", r=0.004), b(0.12, 0.13, 0.016, -0.88, h, -0.1, "#2f2c30 r0.4", turn=[-12, 0, 0]), b(0.12, 0.13, 0.016, -0.83, h, -0.13, "#2f2c30 r0.4", turn=[-12, 4, 0])]
    return prop(parts)


def finishing():
    parts = table(2.1, 0.62, 0.78, drawers=3, shelf=0.22)
    for i in range(4): # Card stock, a box of folders and a roll of tissue.
        parts.append(b(0.5, 0.05, 0.36, -0.6, 0.245 + i * 0.053, 0, ["#18203f r0.8", CARD, "#18203f r0.8", "#8f7a52 r0.9"][i], r=0.004, turn=[0, i * 2 - 3, 0]))
    parts += [b(0.36, 0.24, 0.34, 0.1, 0.245, 0, "#8f7a52 r0.9", r=0.005), b(0.34, 0.002, 0.004, 0.1, 0.42, 0.171, INK), cyl(0.12, 0.6, 0.65, 0.0, 0.02, "#d9d2be r0.9", turn=[0, 0, 90])]
    parts[-1]["at"][1] = 0.02
    # The wire basket's tray, brushes in a jar and a steel rule.
    parts += [b(0.012, 0.004, 0.3, -0.27, 0.78, 0.0, NICKEL, turn=[0, 8, 0])]
    return prop(parts, script=S + "finishing")


def basket():
    parts = [b(0.34, 0.003, 0.28, 0, 0.004, 0, "#e6dabd r0.8")]
    for y in (0.006, 0.045, 0.08):
        parts.append(tube([[-0.17, y, -0.14], [0.17, y, -0.14], [0.17, y, 0.14], [-0.17, y, 0.14], [-0.17, y, -0.14]], 0.0026 if y < 0.08 else 0.004, NICKEL, sides=6))
    for i in range(8):
        parts += [tube([[0, 0.004, s_ * 0.14], [0, 0.08, s_ * 0.14]], 0.002, NICKEL, x=-0.15 + i * 0.043, sides=5) for s_ in (-1, 1)]
    for i in range(6):
        parts += [tube([[s_ * 0.17, 0.004, 0], [s_ * 0.17, 0.08, 0]], 0.002, NICKEL, z=-0.11 + i * 0.044, sides=5) for s_ in (-1, 1)]
    return prop(parts, script=S + "album")


def light_table():
    """Half light table, half retouching desk."""
    h = 0.9
    parts = table(1.5, 0.62, h, drawers=0)
    parts += [b(0.72, 0.012, 0.36, 0, h - 0.004, -0.02, TIN, r=0.003)]
    # The retouching side: a sloped board with a portrait on it, brushes and little pots.
    x = -0.55
    parts += [prism([[-0.17, 0], [0.17, 0], [0.17, 0.004], [-0.17, 0.1]], 0.32, x, h, 0, CHERRY, turn=[0, -90, 0])]
    parts += [lathe([[0, 0], [0.03, 0], [0.032, 0.07], [0.034, 0.072], [0.028, 0.07], [0.026, 0.006], [0, 0.006]], 0.6, h, -0.2, "#c8d4d2 r0.06", sides=14)]
    for i in range(5):
        parts.append(tube([[0, 0, 0], [0.012 * (i - 2), 0.17 + 0.01 * i, 0.008 * (i % 3 - 1)]], 0.0025, ["#a5452f r0.5", "#18203f r0.5", "#c9a24a r0.5"][i % 3], x=0.6, y=h + 0.01, z=-0.2, sides=5))
    for i in range(4):
        parts.append(lathe([[0, 0], [0.018, 0], [0.02, 0.016], [0.017, 0.018], [0.015, 0.01], [0, 0.009]], 0.5 + 0.05 * i, h, 0.16, ENAMEL, sides=12))
        parts.append(cyl(0.028, 0.002, 0.5 + 0.05 * i, h + 0.0095, 0.16, [INK, "#6b6a68 r0.4", "#b5b2aa r0.4", "#d9694f r0.5"][i]))
    # Its own lamp, on a jointed arm.
    parts += [cyl(0.11, 0.02, 0.62, h, -0.05, "#2f4a3e r0.35"), tube([[0, 0.02, 0], [0.02, 0.3, -0.06], [-0.2, 0.46, -0.02]], 0.006, NICKEL, x=0.62, y=h, z=-0.05),
              lathe([[0.075, 0], [0.077, 0.002], [0.05, 0.05], [0.02, 0.07], [0, 0.072]], 0.4, h + 0.42, -0.07, "#2f4a3e r0.35", sides=20), sph(0.04, 0.04, 0.04, 0.4, h + 0.425, -0.07, "#ffe3b4 g2.4", sides=10)]
    return prop(parts, script=S + "light_table")


def order_desk():
    parts = table(1.3, 0.55, 0.76, CHERRY, drawers=2)
    parts += [b(0.36, 0.006, 0.28, -0.1, 0.76, 0.08, "#2f4a3e r0.8", r=0.002)] # A blotter
    parts += [b(0.2, 0.012, 0.05, -0.12, 0.766, -0.14, CHERRY, r=0.003), tube([[-0.09, 0.0, 0.0], [0.09, 0.004, 0.0]], 0.004, INK, x=-0.12, y=0.783, z=-0.14, sides=6)]
    parts += [lathe([[0, 0], [0.03, 0], [0.032, 0.03], [0.018, 0.036], [0.018, 0.045], [0, 0.045]], -0.27, 0.76, -0.14, "#1c2540 r0.08", sides=14), cyl(0.05, 0.003, 0.56, 0.76, 0.1, NICKEL), cyl(0.005, 0.13, 0.56, 0.76, 0.1, NICKEL)]
    for i in range(6): # Slips on a spike.
        parts.append(b(0.075, 0.0015, 0.1, 0.56, 0.775 + i * 0.006, 0.1, ["#e6dabd r0.9", "#e2c8a0 r0.9"][i % 2], turn=[3 * (i % 2), i * 37, 0]))
    return prop(parts)


def cabinet():
    """Where the press camera lives, with holders and boxes of bulbs behind glass."""
    w, d, h = 0.8, 0.44, 0.92
    parts = [s(w, h, d, 0, 0, 0, CHERRY)]
    parts[0]["material"] = "none"
    parts += [b(w, 0.03, d, 0, h - 0.03, 0, CHERRY, r=0.005), b(w, 0.09, d, 0, 0, 0, CHERRY), b(w, h, 0.02, 0, 0, -d / 2 + 0.01, CHERRY), *[b(0.025, h, d, s_ * (w / 2 - 0.0125), 0, 0, CHERRY) for s_ in (-1, 1)], b(w, 0.02, d - 0.03, 0, 0.36, 0, CHERRY), b(w, 0.02, d - 0.03, 0, 0.62, 0, CHERRY)]
    for i in range(9):
        parts.append(b(0.014, 0.17, 0.2, -0.32 + i * 0.03, 0.64, 0, "#2f2c30 r0.4", turn=[0, 0, 4 if i == 8 else 0]))
    for i in range(3):
        for j in range(3):
            parts += [b(0.1, 0.075, 0.1, 0.1 + i * 0.105, 0.64 + j * 0.0765 if j < 2 else 0.64, 0.02, "#d9694f r0.7" if (i + j) % 2 else "#18203f r0.7", r=0.002)] if j < 2 else []
    parts += [b(0.36, 0.14, 0.24, -0.15, 0.38, 0, "#4a2a1c r0.6", r=0.02), b(0.36, 0.05, 0.245, -0.15, 0.48, 0.0, "#4a2a1c r0.6", r=0.012), tube([[-0.1, 0, 0], [-0.08, 0.05, 0], [0.08, 0.05, 0], [0.1, 0, 0]], 0.007, "#3a1f14 r0.6", x=-0.15, y=0.52), b(0.03, 0.04, 0.008, -0.15, 0.48, 0.123, BRASS_PAINT)]
    parts += [*bottle(0.2, 0.38, 0, 0.04, 0.18, "#a9bcc0 r0.08"), b(0.14, 0.05, 0.12, 0.28, 0.38, 0.06, "#c9c2ae r0.95", r=0.015)]
    parts += [b(0.7, 0.2, 0.3, 0, 0.09, 0, "#8f7a52 r0.9", r=0.005)]
    parts += [b(0.3, 0.006, 0.26, 0, h, 0, "#2f4a3e r0.9", r=0.002)] # Felt for the camera to stand on
    return prop(parts)


def sofa():
    w = 1.9
    parts = [hit(w, 0.42, 0.78, 0, 0, 0), hit(w, 0.82, 0.2, 0, 0, -0.29), b(w - 0.1, 0.16, 0.7, 0, 0.12, 0, VELVET, r=0.03)]
    parts += [b((w - 0.36) / 3 - 0.008, 0.15, 0.58, (i - 1) * (w - 0.36) / 3, 0.27, 0.07, VELVET, r=0.05) for i in range(3)]
    parts += [b((w - 0.36) / 3 - 0.008, 0.42, 0.17, (i - 1) * (w - 0.36) / 3, 0.4, -0.25, VELVET, r=0.06, turn=[-8, 0, 0]) for i in range(3)]
    parts += [b(w - 0.1, 0.6, 0.1, 0, 0.18, -0.335, VELVET, r=0.04)]
    for s_ in (-1, 1):
        parts += [hit(0.17, 0.6, 0.74, s_ * (w / 2 - 0.085), 0, 0), b(0.17, 0.42, 0.74, s_ * (w / 2 - 0.085), 0.14, 0, VELVET, r=0.05), cyl(0.2, 0.74, s_ * (w / 2 - 0.085), 0.17, 0, VELVET, turn=[90, 0, 0])]
        parts += [lathe([[0, 0], [0.018, 0], [0.03, 0.09], [0.034, 0.13], [0, 0.13]], s_ * (w / 2 - 0.13), 0, z, WOOD, sides=12) for z in (-0.28, 0.28)]
        parts += [cyl(0.07, 0.004, s_ * (w / 2 - 0.085), 0.535, 0.37, COPPER, turn=[90, 0, 0])]
    parts += [b(0.36, 0.34, 0.1, 0.62, 0.44, -0.06, "#d9694f r0.9", r=0.045, turn=[-24, 0, 12])]
    return prop(parts, seats=[{"at": [x, 0.43, 0.06], "size": [0.6, 1.0, 0.7]} for x in (-0.52, 0.0)])


def moon():
    """A paper moon with a face, hung on two wires. The lap of the crescent is the seat."""
    ox, oy, oR = 0.0, 0.86, 0.8
    ix, iy, ir = 0.22, 1.08, 0.63
    # Where the two circles cross, seen from each middle.
    dx, dy = ix - ox, iy - oy
    dist = math.hypot(dx, dy)
    along = (oR ** 2 - ir ** 2 + dist ** 2) / (2 * dist)
    up = math.sqrt(oR ** 2 - along ** 2)
    base = math.atan2(dy, dx)
    a0, a1 = base + math.atan2(up, along), base - math.atan2(up, along) + 2 * math.pi
    outer = [[ox + oR * math.cos(a0 + (a1 - a0) * i / 40), oy + oR * math.sin(a0 + (a1 - a0) * i / 40)] for i in range(41)]
    c0, c1 = math.atan2(outer[-1][1] - iy, outer[-1][0] - ix), math.atan2(outer[0][1] - iy, outer[0][0] - ix)
    if c0 < 0:
        c0 += 2 * math.pi
    if c1 < 0:
        c1 += 2 * math.pi
    inner = []
    for i in range(1, 48):
        a = c0 + (c1 - c0) * i / 48
        x, y = ix + ir * math.cos(a), iy + ir * math.sin(a)
        for at, wide, out in ((1.13, 0.05, 0.085), (1.02, 0.02, 0.028), (0.965, 0.02, 0.03), (0.87, 0.045, 0.045)): # Nose, lips and chin.
            if x < ix:
                x += out * math.exp(-((y - at) / wide) ** 2)
        inner.append([x, y])
    parts = [prism(outer + inner, 0.1, 0, 0, 0, "#e9e2cb r0.75"), prism([[ox + (px - ox) * 1.012, oy + (py - oy) * 1.012] for px, py in outer] + inner, 0.07, 0, 0, 0, "#b9b2a0 r0.7")]
    front = 0.052
    parts += [tube([[-0.51, 1.24, 0], [-0.45, 1.215, 0], [-0.38, 1.225, 0]], 0.009, NAVY, z=front, sides=6), tube([[-0.53, 1.33, 0], [-0.44, 1.36, 0], [-0.37, 1.34, 0]], 0.007, NAVY, z=front, sides=6)]
    parts += [tube([[0.004 * i, 0, 0], [0.01 * i - 0.012, -0.04, 0]], 0.005, NAVY, x=-0.49 + 0.045 * i, y=1.215, z=front, sides=5) for i in range(3)]
    parts += [tube([[-0.51, 0.985, 0], [-0.44, 0.965, 0], [-0.38, 0.992, 0]], 0.008, "#a5452f r0.6", z=front, sides=6), cyl(0.15, 0.004, -0.57, 1.04, front, "#d98a70 r0.8", turn=[90, 0, 0])]
    parts[-1]["at"][1] = 1.04
    # A shelf to sit on, and a box behind that carries it.
    parts += [b(0.46, 0.03, 0.3, 0.22, 0.44, 0.0, "#e9e2cb r0.75", r=0.012), b(0.3, 0.41, 0.16, 0.22, 0.02, -0.12, "#1a2038 r0.9"), hit(0.5, 0.46, 0.3, 0.22, 0, 0), hit(0.4, 1.5, 0.12, -0.55, 0.1, 0)]
    parts += [cyl(0.003, 3.6 - y, x, y, 0, NICKEL) for x, y in ((outer[2][0], outer[2][1]), (-0.6, 1.36))]
    for x, y, r in ((0.95, 1.55, 0.09), (0.72, 1.95, 0.06), (-0.95, 1.7, 0.07)): # Stars on threads.
        pts = [[(r if k % 2 == 0 else r * 0.42) * math.sin(math.pi * k / 5), (r if k % 2 == 0 else r * 0.42) * math.cos(math.pi * k / 5) + r] for k in range(10)]
        parts += [prism(pts, 0.012, x, y - r, 0.02, "#c9a24a r0.4 m0.5"), cyl(0.002, 3.6 - y - r, x, y + r, 0.02, NICKEL)]
    return prop(parts, merge=True, seats=[{"at": [0.22, 0.475, 0.04], "size": [0.5, 0.9, 0.5]}])


def stool(h=0.46, mat=WOOD, top=VELVET):
    parts = [hit(0.36, h, 0.36, 0, 0, 0), cyl(0.38, 0.05, 0, h - 0.055, 0, top), lathe([[0, 0], [0.18, 0], [0.19, 0.012], [0.18, 0.024], [0, 0.024]], 0, h - 0.075, 0, mat, sides=24)]
    for i in range(4):
        a = math.pi / 4 + math.pi / 2 * i
        parts.append(tube([[math.cos(a) * 0.13, h - 0.07, math.sin(a) * 0.13], [math.cos(a) * 0.19, 0, math.sin(a) * 0.19]], 0.014, mat))
    parts += [tube([[math.cos(math.pi / 4 + math.pi / 2 * i) * 0.165, 0.17, math.sin(math.pi / 4 + math.pi / 2 * i) * 0.165] for i in range(5)], 0.008, mat)]
    return prop(parts, merge=True, seats=[{"at": [0, h, 0], "size": [0.5, 0.9, 0.5]}])


def trunk():
    parts = [hit(1.06, 0.56, 0.56, 0, 0, 0), b(1.06, 0.03, 0.56, 0, 0.02, 0, NAVY)]
    parts += [b(1.06, 0.54, 0.03, 0, 0.02, s_ * 0.265, NAVY, r=0.006) for s_ in (-1, 1)] + [b(0.03, 0.54, 0.56, s_ * 0.515, 0.02, 0, NAVY, r=0.006) for s_ in (-1, 1)]
    parts += [b(1.0, 0.004, 0.5, 0, 0.4, 0, "#d9694f r0.8")] # The tray on top of whatever else is in there.
    for x in (-0.36, 0.36):
        parts += [b(0.05, 0.545, 0.012, x, 0.02, 0.282, OXHIDE), b(0.05, 0.05, 0.016, x, 0.4, 0.285, BRASS_PAINT, r=0.003)]
    for x in (-0.515, 0.515):
        parts += [b(0.04, y_h, 0.04, x, y, z, BRASS_PAINT, r=0.006) for z in (-0.265, 0.265) for y, y_h in ((0.02, 0.09), (0.47, 0.09))]
    parts += [b(1.07, 0.02, 0.012, 0, 0.545, 0.282, BRASS_PAINT), b(0.08, 0.09, 0.014, 0, 0.45, 0.286, BRASS_PAINT, r=0.003), *[lathe([[0, 0], [0.022, 0], [0.022, 0.02], [0, 0.02]], sx * 0.45, 0, sz * 0.2, INK, sides=10) for sx in (-1, 1) for sz in (-1, 1)]]
    # A feather boa hanging over the side.
    path = [[0.44, 0.43, 0.1], [0.47, 0.53, 0.2], [0.44, 0.585, 0.27], [0.42, 0.52, 0.32], [0.43, 0.36, 0.325], [0.40, 0.22, 0.33]]
    for i in range(46):
        t = i / 45 * (len(path) - 1)
        k = min(int(t), len(path) - 2)
        f = t - k
        p = [path[k][j] + (path[k + 1][j] - path[k][j]) * f for j in range(3)]
        parts.append(b(0.075, 0.05, 0.006, p[0], p[1] - 0.02, p[2], ["#d9694f r0.95", "#e08a70 r0.95", "#c4543c r0.95"][i % 3], turn=[i * 47 % 180, i * 71 % 180, i * 29 % 180]))
    return prop(parts, script=S + "trunk")


def pendant(shade="#2f4a3e r0.4"):
    return prop([cyl(0.09, 0.03, 0, 0.92, 0, INK), cyl(0.008, 0.82, 0, 0.1, 0, INK), lathe([[0.17, 0], [0.172, 0.002], [0.12, 0.05], [0.035, 0.09], [0.028, 0.12], [0, 0.12]], 0, 0, 0, shade, sides=26),
                 lathe([[0, 0.088], [0.034, 0.086], [0.118, 0.047], [0.168, 0.0]][::-1], 0, 0, 0, "#f0ead8 r0.5 g0.5", sides=26), sph(0.07, 0.09, 0.07, 0, -0.012, 0, "#ffe3b4 g3", sides=14)])


def clock():
    """It is 1:47 here too."""
    parts = [cyl(0.32, 0.04, 0, 0, 0, INK, turn=[90, 0, 0]), cyl(0.28, 0.004, 0, 0, 0.0215, "#efe8d6 r0.7", turn=[90, 0, 0])]
    for q in parts:
        q["at"][1] = -q["size"][1] / 2
    for i in range(12):
        a = math.pi / 6 * i
        parts.append(b(0.008, 0.028 if i % 3 == 0 else 0.016, 0.002, math.sin(a) * 0.12, math.cos(a) * 0.12 - (0.014 if i % 3 == 0 else 0.008), 0.0242, INK, turn=[0, 0, -30 * i]))
    for deg, long, wide in ((47 * 6, 0.115, 0.007), (30 * (1 + 47 / 60), 0.075, 0.01)):
        a = math.radians(deg)
        parts.append(b(wide, long, 0.002, math.sin(a) * long * 0.42, math.cos(a) * long * 0.42 - long / 2, 0.026, INK, turn=[0, 0, -deg]))
    parts.append(cyl(0.016, 0.006, 0, -0.003, 0.027, "#b8924e r0.32 m0.9", turn=[90, 0, 0]))
    return prop(parts, merge=True)


def coat():
    """A hook with a camel coat, a beret and a press card in its band."""
    c, dark = "#a8794a r0.95", "#8d6238 r0.95"
    parts = [b(0.34, 0.09, 0.02, 0, 0, 0.01, CHERRY, r=0.004)]
    for x in (-0.11, 0.11):
        parts.append(tube([[0, 0.05, 0.02], [0, 0.03, 0.06], [0, 0.06, 0.085]], 0.006, BRASS_PAINT, x=x))
    x0 = -0.11
    # The body hangs in folds: columns of cloth, wider toward the hem.
    for i in range(9):
        t = (i - 4) / 4
        top, back = -0.03 - 0.075 * abs(t) ** 1.6, 0.012 * math.cos(i * 2.4)
        parts.append(tube([[t * 0.13, top, 0.0], [t * 0.165, -0.3, 0.008 + back], [t * 0.17, -0.55, 0.004 + back], [t * 0.215, -1.08, 0.016 + 1.6 * back]], 0.036, c, x=x0, y=0.0, z=0.062, sides=10))
    parts += [prism([[-0.2, -1.1], [0.2, -1.1], [0.16, -0.5], [0.15, -0.12], [0.05, 0.01], [-0.05, 0.01], [-0.15, -0.12], [-0.16, -0.5]], 0.05, x0, 0.0, 0.06, c)]
    for s_ in (-1, 1):
        # Sleeves with cuffs, and the hands of nobody.
        parts += [tube([[0, 0, 0], [s_ * 0.035, -0.12, 0.004], [s_ * 0.052, -0.36, 0.014], [s_ * 0.05, -0.62, 0.035]], 0.047, c, x=x0 + s_ * 0.165, y=-0.075, z=0.062, sides=12),
                  lathe([[0.0, 0], [0.05, 0], [0.053, 0.004], [0.053, 0.075], [0.049, 0.08], [0, 0.08]], x0 + s_ * 0.215, -0.755, 0.097, dark, sides=14)]
        # Lapels, notched, and the collar turned up a little at the neck.
        lapel = [[0.0, -0.44], [0.035, -0.3], [0.1, -0.15], [0.068, -0.135], [0.095, -0.1], [0.055, 0.0], [0.02, -0.03]]
        parts.append(prism(lapel if s_ > 0 else [[-px, py] for px, py in reversed(lapel)], 0.012, x0, 0.0, 0.106, dark))
        parts.append(tube([[s_ * 0.01, 0.028, -0.02], [s_ * 0.055, 0.02, 0.01], [s_ * 0.05, -0.03, 0.05]], 0.014, dark, x=x0, y=0.0, z=0.062, sides=8))
        parts.append(b(0.1, 0.045, 0.012, x0 + s_ * 0.105, -0.64, 0.1, dark, r=0.005, turn=[0, 0, s_ * 6]))
    parts.append(b(0.34, 0.035, 0.012, x0, -0.5, 0.1, dark, r=0.005))
    parts.append(b(0.045, 0.05, 0.016, x0, -0.508, 0.101, INK, r=0.006))
    parts += [cyl(0.024, 0.008, -0.11 + 0.05, y, 0.108, INK, turn=[90, 0, 0]) for y in (-0.42, -0.62, -0.78)]
    parts += [lathe([[0, 0], [0.075, 0], [0.078, 0.02], [0.13, 0.035], [0.135, 0.05], [0.09, 0.075], [0, 0.082]], 0.12, -0.02, 0.1, "#18203f r0.95", sides=22, turn=[52, 0, -10]), b(0.075, 0.05, 0.002, 0.12, 0.0, 0.185, CARD, turn=[-10, 0, 8])]
    return prop(parts, script=S + "notice", merge=True)


RUG = lambda: prop([b(2.3, 0.008, 1.5, 0, 0, 0, NAVY), b(2.1, 0.0085, 1.3, 0, 0, 0, "#c77a55 r0.95"), b(2.04, 0.009, 1.24, 0, 0, 0, NAVY), *[b(0.02, 0.01, 0.07, x, 0, z, IVORY) for x in [-1.1 + i * 0.1 for i in range(23)] for z in (-0.77, 0.77)]], merge=True)
PROPS = {
    "jazz_camera_bench": bench(), "jazz_camera_counter": counter(), "jazz_camera_tank": prop([], script=S + "tank"), "jazz_camera_line": prop([], script=S + "drying_line"),
    "jazz_camera_lights": prop([], script=S + "darkroom_lights"), "jazz_camera_blackout": prop([], script=S + "blackout"), "jazz_camera_tap": prop([b(0.3, 0.05, 0.05, 0, 0.94, -0.03, "chrome", r=0.012), b(0.36, 0.09, 0.012, 0, 0.92, -0.055, "chrome", r=0.004), *[tube([[x - 0.028, 1.005, 0], [x + 0.028, 1.005, 0]], 0.007, "chrome", z=-0.03) for x in (-0.1, 0.1)], *[cyl(0.018, 0.03, x, 0.98, -0.03, "chrome") for x in (-0.1, 0.1)]], script="tap"),
    "jazz_camera_press": prop([], script=S + "press_camera"), "jazz_camera_basket": basket(), "jazz_camera_finishing": finishing(), "jazz_camera_wall": prop([], script=S + "picture_wall"),
    "jazz_camera_light_table": light_table(), "jazz_camera_backdrop": prop([], script=S + "backdrop"), "jazz_camera_studio": prop([], script=S + "studio_camera"), "jazz_camera_lamp": prop([], script=S + "studio_lamp"),
    "jazz_camera_moon": moon(), "jazz_camera_stool": stool(), "jazz_camera_work_stool": stool(0.52, OAK, "#4a2a1c r0.6"), "jazz_camera_trunk": trunk(), "jazz_camera_tray": prop([], script=S + "neck_tray"),
    "jazz_camera_customers": prop([], script=S + "customers"), "jazz_camera_phone": prop([], script=S + "telephone"), "jazz_camera_desk": order_desk(), "jazz_camera_cabinet": cabinet(), "jazz_camera_sofa": sofa(),
    "jazz_camera_pendant": pendant(), "jazz_camera_clock": clock(), "jazz_camera_coat": coat(), "jazz_camera_rug": RUG(), "jazz_camera_notice": prop([], script=S + "notice"),
}


def place():
    c = lambda id, *a, **k: P("camera_" + id, *a, **k)
    props = [
        # The album comes first, because the others ask for it.
        c("basket", "jazz_camera_basket", -14.72, -14.5, 0, 0.78),
        # Darkroom.
        c("bench", "jazz_camera_bench", -18.1, -14.48), c("counter", "jazz_camera_counter", -17.6, -9.38, 180), c("tank", "jazz_camera_tank", -17.45, -9.42, 180, 0.9),
        c("sink", "jazz_camera_tap", -18.65, -9.14, 180, spout=[0, 1.16, 0.13], fall=0.5), c("line", "jazz_camera_line", -17.6, -9.3, 180, 2.0),
        c("lights", "jazz_camera_lights", -16.1, -11.15, -90, 1.3, red_at=[-2.2, 1.0, 0.08], white_at=[-0.85, 1.2, 1.95], sign_at=[-0.85, 1.12, -0.16]),
        c("blackout", "jazz_camera_blackout", -19.8, -12.5, 90), c("blackout_2", "jazz_camera_blackout", -19.8, -9.9, 90),
        c("work_stool", "jazz_camera_work_stool", -19.2, -11.2, 60), paper("camera_times", -17.55, -14.83, 0, 2.05, "jazz_camera/times", standing=True, fixed=True), paper("camera_rule", -16.11, -10.5, -90, 1.5, "jazz_camera/rule", standing=True, fixed=True),
        # The table where prints are finished, and the retouching desk.
        c("finishing", "jazz_camera_finishing", -13.85, -14.53), c("light_table", "jazz_camera_light_table", -11.9, -14.53), c("retouch_stool", "jazz_camera_work_stool", -12.35, -13.8, 180), paper("camera_retouching", -12.45, -14.52, 0, 0.965, "jazz_camera/retouching"),
        c("clock", "jazz_camera_clock", -13.85, -14.84, 0, 2.35), paper("camera_prices", -14.7, -14.84, 0, 1.75, "jazz_camera/prices", standing=True, fixed=True),
        # Friends of the house, on the wall over the retouching desk.
        *[c(f"photo_{i}", "jazz_picture", x, -14.85, 0, y, picture=picture, **k) for i, (x, y, picture, k) in enumerate([(-12.55, 1.78, "horne", {}), (-11.9, 1.84, "fitzgerald", {}), (-11.25, 1.78, "holiday_mister", {"tilt": -1.5})])],
        # Portraits.
        c("backdrop", "jazz_camera_backdrop", -8.36, -12.3, -90), c("moon", "jazz_camera_moon", -9.35, -12.05, -90), c("stool", "jazz_camera_stool", -9.75, -13.1, -90),
        c("portrait", "jazz_camera_studio", -13.0, -12.3, -90, bulb_at=[1.12, 0.95, -3.15]), c("lamp", "jazz_camera_lamp", -11.15, -13.65, 53), c("lamp_2", "jazz_camera_lamp", -10.5, -10.65, 141, on=False), c("trunk", "jazz_camera_trunk", -10.45, -14.5),
        # The business side.
        c("desk", "jazz_camera_desk", -15.62, -13.7, 90), c("phone", "jazz_camera_phone", -15.66, -14.05, 90, 0.76), paper("camera_orders", -15.52, -13.6, 90, 0.768, "jazz_camera/orders"), c("tray", "jazz_camera_tray", -15.9, -13.4, 90, 1.95),
        c("customers", "jazz_camera_customers", -9.35, -9.1, 180), c("cabinet", "jazz_camera_cabinet", -15.68, -10.4, 90), c("press", "jazz_camera_press", -15.68, -10.4, 90, 0.926), paper("camera_note", -15.55, -10.72, 100, 0.921, "jazz_camera/note"),
        c("sofa", "jazz_camera_sofa", -13.7, -9.5, 180), c("rug", "jazz_camera_rug", -13.7, -10.65), c("wall", "jazz_camera_wall", -13.7, -9.1, 180, 1.72),
        c("coat", "jazz_camera_coat", -12.15, -9.1, 180, 1.78, prompt="Look in the coat", size=[0.5, 1.2, 0.2], at=[-0.11, -0.5, 0.1], noise="page",
          lines=["A press card. Kane, B. The photograph is of somebody else's shoulder.", "Two spent bulbs and a dance card. Every line of it says \"working.\"", "A ticket for the 2:10 train. She still has twenty-three minutes."]),
        *[c(f"pendant_{i}", "jazz_camera_pendant", x, z, 0, 2.62) for i, (x, z) in enumerate([(-14.4, -13.2), (-12.6, -10.3)])],
    ]
    lights = [glow("camera_light_0", -14.4, -13.2, 2.55, 0.9, 6.5, BULB), glow("camera_light_1", -12.6, -10.3, 2.55, 0.9, 6.5, BULB), glow("camera_light_2", -9.8, -12.3, 2.7, 0.35, 5, BULB), glow("camera_red", -17.6, -12.4, 2.3, 0.18, 5, SAFE)]
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "studio", "at": [-11.4, 1.67, -9.5], "yaw": 28, "pitch": -8}, {"name": "backdrop", "at": [-13.6, 1.67, -11.2], "yaw": -74, "pitch": -6},
    {"name": "finishing", "at": [-13.2, 1.67, -13.1], "yaw": 22, "pitch": -24}, {"name": "south", "at": [-12.4, 1.67, -13.9], "yaw": 168, "pitch": -8},
    {"name": "darkroom", "at": [-16.5, 1.67, -11.6], "yaw": 50, "pitch": -12}, {"name": "counter", "at": [-17.4, 1.67, -12.6], "yaw": 183, "pitch": -12},
]
