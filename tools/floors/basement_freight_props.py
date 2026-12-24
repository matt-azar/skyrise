#!/usr/bin/env python3
"""The props of basement_freight that are made of boxes. basement_freight.py imports this."""
import math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

SHELF, GREEN, DARK = "#707b69 r0.55 m0.2", "#5f6d5c r0.5 m0.2", "#2b2f2d r0.6 m0.3"
CREAM, ORANGE, WOODY = "#cfc6a6 r0.7", "#c2862a r0.5 m0.1", "#8a6238 r0.7"
OAK, RED, BLACK = "#6b4727 r0.55", "#8f2f22 r0.5", "#1e1c1b r0.5"
CHROME, BRASS, PAPER = "#a9abad r0.35 m0.8", "#b08a3c r0.35 m0.9", "#e2d9c0 r0.9"
S = "basement/freight/"


def bars(w, h, step, x, y, z, mat, t=0.012, cross=3):
    """An upright grille."""
    n = max(1, round(w / step))
    out = [b(t, h, t, x - w / 2 + w * i / n, y, z, mat) for i in range(n + 1)]
    return out + [b(w, t * 1.6, t * 1.6, x, y + h * i / (cross - 1) - (t if i else 0), z, mat) for i in range(cross)]


def shelf():
    decks = [0.08, 0.7, 1.19, 1.66, 2.11]
    p = [b(0.045, 2.62, 0.045, x, 0, z, SHELF) for x in (-1.175, 1.175) for z in (-0.25, 0.25)]
    for y in decks:
        p += [b(2.36, 0.02, 0.54, 0, y, 0, SHELF), b(2.36, 0.045, 0.012, 0, y - 0.03, 0.268, SHELF)]
    p += [b(2.36, 2.5, 0.012, 0, 0.08, -0.262, "#59634f r0.6 m0.2"), b(2.4, 0.02, 0.56, 0, 2.62, 0, SHELF)]
    p += [b(0.1, 0.05, 0.003, x, y - 0.034, 0.276, PAPER) for y in decks for x in (-0.5, 0.62)]
    return prop(p + [hit(2.4, 2.64, 0.5, 0, 0, -0.02)], script=S + "shelf", merge=True)


def rack():
    p = []
    for x in (-1.33, 1.33):
        for z in (-0.5, 0.5):
            p.append(s(0.09, 5.0, 0.09, x, 0, z, GREEN))
        p += [b(0.05, 0.05, 1.0, x, y, 0, GREEN) for y in (0.5, 2.3, 4.2)]
        p += [b(0.04, 0.04, 1.35, x, 1.1 + i * 1.8, 0, GREEN, turn=[52 if i % 2 else -52, 0, 0]) for i in range(2)]
    for y, mat in ((1.75, "#d9b23a r0.55"), (3.5, "#b0402e r0.55")):
        p += [b(2.6, 0.11, 0.05, 0, y - 0.115, z, mat) for z in (-0.52, 0.52)]
        p += [b(2.58, 0.02, 0.16, 0, y - 0.022, -0.42 + 0.21 * i, "#8f8468 r0.85") for i in range(5)]
        p.append(hit(2.6, 0.11, 1.08, 0, y - 0.11, 0))
    return prop(p, merge=True)


def case(columns=6, rows=7, seed=1):
    """A pigeonhole case on legs, already half full."""
    import random
    d = random.Random(seed)
    w, cell, bottom = columns * 0.27, 0.17, 0.82
    p = [b(w + 0.04, 0.03, 0.36, 0, bottom + i * cell, 0, WOODY) for i in range(rows + 1)]
    p += [b(0.014, rows * cell, 0.34, -w / 2 + i * 0.27, bottom, 0, WOODY) for i in range(columns + 1)]
    p += [b(w, rows * cell, 0.012, 0, bottom, -0.17, "#5a3e24 r0.8"), b(w + 0.08, 0.05, 0.6, 0, bottom - 0.05, 0.1, OAK)]
    for c in range(columns):
        for r_ in range(rows):
            p.append(b(0.2, 0.022, 0.003, -w / 2 + (c + 0.5) * 0.27, bottom + r_ * cell + 0.004, 0.172, PAPER))
            for i in range(d.choice([0, 0, 1, 2, 4])):
                p.append(b(0.2, 0.008, 0.2, -w / 2 + (c + 0.5) * 0.27, bottom + r_ * cell + 0.032 + i * 0.009, 0.02 + d.random() * 0.04, d.choice(["#e4dac0 r0.9", "#d3c6a4 r0.9", "#c5b48c r0.9"]), turn=[0, d.uniform(-7, 7), 0]))
    p += [b(0.06, bottom - 0.05, 0.06, x, 0, z, OAK) for x in (-w / 2, w / 2) for z in (-0.14, 0.34)]
    return prop(p + [hit(w + 0.08, bottom + rows * cell, 0.62, 0, 0, 0.1)], merge=True)


def sort_table(w=2.6):
    p = [b(w, 0.045, 0.95, 0, 0.87, 0, OAK), b(w - 0.1, 0.03, 0.8, 0, 0.28, 0, WOODY)]
    p += [b(0.07, 0.87, 0.07, x, 0, z, GREEN) for x in (-w / 2 + 0.08, w / 2 - 0.08) for z in (-0.4, 0.4)]
    p += [b(w, 0.07, 0.03, 0, 0.8, z, GREEN) for z in (-0.42, 0.42)]
    for i in range(16):
        a = i * 2.39996
        p.append(b(0.21, 0.004, 0.11, math.cos(a) * w * 0.026 * i, 0.916 + 0.0016 * i, math.sin(a) * 0.022 * i, ["#e4dac0 r0.9", "#d3c6a4 r0.9", "#b8c4c0 r0.9"][i % 3], turn=[0, i * 47 % 90 - 45, 0]))
    p += [b(0.36, 0.1, 0.27, w / 2 - 0.3, 0.915, -0.2, "#9a7a52 r0.9"), b(0.3, 0.16, 0.24, -w / 2 + 0.3, 0.915, -0.22, "#8f744c r0.9")]
    return prop(p + [hit(w, 0.92, 0.95, 0, 0, 0)], merge=True)


def sack(x, z, tall=0.62, lean=0, tone="freight_canvas"):
    t = [0, 0, lean]
    return [lathe([[0.0, 0.0], [0.24, 0.02], [0.29, 0.14], [0.27, 0.34], [0.19, tall - 0.12], [0.06, tall - 0.05], [0.11, tall + 0.03], [0.0, tall]], x, 0, z, tone, sides=14, turn=t)]


def sack_rack():
    p = []
    for i in range(3):
        x = -0.72 + 0.72 * i
        p += [lathe([[0.2, 0.06], [0.27, 0.1], [0.28, 0.86], [0.26, 0.86], [0.25, 0.2], [0.0, 0.16]], x, 0, 0, "freight_canvas", sides=16),
              b(0.62, 0.025, 0.025, x, 0.87, 0.29, GREEN), b(0.62, 0.025, 0.025, x, 0.87, -0.29, GREEN), b(0.12, 0.07, 0.004, x, 0.72, 0.284, PAPER)]
        p += [b(0.2, 0.008, 0.11, x + 0.05 * (j % 3 - 1), 0.62 + 0.03 * j, 0.03 * (j % 2), "#e4dac0 r0.9" if j % 2 else "#cbbd98 r0.9", turn=[15 * (j % 3) - 12, 40 * j, 9]) for j in range(5)]
    p += [b(0.03, 0.9, 0.03, x, 0, z, GREEN) for x in (-1.08, -0.36, 0.36, 1.08) for z in (-0.29, 0.29)]
    return prop(p + [hit(2.2, 0.9, 0.62, 0, 0, 0)], merge=True)


def fence(w=2.4, h=2.5):
    return prop([b(0.05, h, 0.05, x, 0, 0, GREEN) for x in (-w / 2, w / 2)] + bars(w, h - 0.14, 0.12, 0, 0.1, 0, GREEN, 0.008, 5) + [hit(w, h, 0.05, 0, 0, 0)], merge=True)


def bulb_lamp(drop):
    p = [b(0.012, drop, 0.012, 0, 0.16, 0, BLACK), cyl(0.09, 0.03, 0, 0.16 + drop - 0.03, 0, GREEN), cyl(0.055, 0.07, 0, 0.11, 0, DARK)]
    for i in range(6):
        a = math.tau * i / 6; c, d = math.cos(a), math.sin(a)
        p.append(tube([[c * 0.045, 0.25, d * 0.045], [c * 0.075, 0.18, d * 0.075], [c * 0.07, 0.07, d * 0.07], [0, 0.03, 0]], 0.0035, DARK, y=-0.12, sides=4))
    return prop(p, merge=True)


def bell_lamp(drop):
    return prop([b(0.02, drop, 0.02, 0, 0.34, 0, BLACK), lathe([[0.27, 0.0], [0.26, 0.05], [0.12, 0.22], [0.07, 0.34], [0.06, 0.34], [0.11, 0.21], [0.25, 0.045]], 0, 0, 0, "#3f5a49 r0.35 m0.1", sides=20)], merge=True)


def dado_column(h):
    p = [s(0.42, h, 0.42, 0, 0, 0, CREAM), b(0.44, 1.45, 0.44, 0, 0, 0, "#33543f r0.35"), b(0.45, 0.05, 0.45, 0, 1.43, 0, BLACK), b(0.46, 0.12, 0.46, 0, 0, 0, BLACK)]
    return prop(p, merge=True)


def steel_column(h):
    p = [hit(0.36, h, 0.36, 0, 0, 0), b(0.34, h, 0.035, 0, 0, 0.15, GREEN), b(0.34, h, 0.035, 0, 0, -0.15, GREEN), b(0.03, h, 0.28, 0, 0, 0, GREEN)]
    for i in range(6):
        p.append(b(0.36, 0.17, 0.37, 0, 0.02 + i * 0.2, 0, ORANGE if i % 2 else BLACK))
    return prop(p, merge=True)


def forklift():
    Y, I = "#c2862a r0.45 m0.1", "#26282a r0.6 m0.4"
    p = [b(1.04, 0.5, 1.5, 0, 0.24, 0.62, Y, r=0.05), b(1.04, 0.62, 0.62, 0, 0.42, 1.36, Y, r=0.09), b(1.0, 0.3, 0.3, 0, 0.3, 1.56, I, r=0.05), b(0.8, 0.05, 0.62, 0, 0.44, 0.22, I),
         b(0.82, 0.62, 0.12, 0, 0.44, -0.1, Y, r=0.03), b(0.5, 0.12, 0.46, -0.13, 0.74, 0.86, "#1b1a1a r0.6", r=0.04), b(0.5, 0.42, 0.1, -0.13, 0.86, 1.1, "#1b1a1a r0.6", r=0.04, turn=[8, 0, 0]),
         b(0.34, 0.14, 0.2, 0.26, 0.98, -0.02, I, r=0.02), b(0.05, 0.62, 0.05, -0.13, 0.6, 0.12, I, turn=[-28, 0, 0])]
    for x in (-0.45, 0.45):
        p += [b(0.05, 1.5, 0.05, x, 0.7, 0.0, I), b(0.05, 1.12, 0.05, x, 1.03, 1.2, I), b(0.05, 0.05, 1.25, x, 2.13, 0.6, I)]
        p += [b(0.055, 2.1, 0.09, x * 0.83, 0.12, -0.4, I)]
    p += [b(0.92, 0.04, 0.04, 0, 2.14, z, I) for z in (0.02, 0.25, 0.48, 0.71, 0.94, 1.18)]
    p += [b(0.72, 0.06, 0.06, 0, 0.14, -0.4, I), b(0.72, 0.06, 0.06, 0, 2.12, -0.38, I), cyl(0.07, 1.5, 0.1, 0.2, -0.36, CHROME), cyl(0.07, 1.5, -0.1, 0.2, -0.36, CHROME)]
    p += [b(0.02, 0.2, 0.02, 0.18 + i * 0.07, 1.1, 0.0, CHROME, turn=[-14, 0, 0]) for i in range(3)] + [sph(0.035, 0.035, 0.035, 0.18 + i * 0.07, 1.29, -0.02, [RED, BLACK, BLACK][i], sides=8) for i in range(3)]
    p += [b(0.03, 0.05, 0.006, -0.316, 0.0, -0.45, DARK)]
    return prop(p, script=S + "forklift", merge=True)


def mail_cart():
    C = "freight_canvas"
    p = [b(0.68, 0.03, 1.03, 0, 0.14, 0, WOODY), b(0.66, 0.74, 0.02, 0, 0.18, 0.49, C), b(0.66, 0.74, 0.02, 0, 0.18, -0.49, C), b(0.02, 0.74, 0.98, 0.33, 0.18, 0, C), b(0.02, 0.74, 0.98, -0.33, 0.18, 0, C),
         b(0.64, 0.2, 0.96, 0, 0.17, 0, "#8d8265 r0.95")]
    p += [tube([[x, 0.92, -0.5], [x, 0.92, 0.5]], 0.018, GREEN) for x in (-0.33, 0.33)] + [tube([[-0.33, 0.92, z], [0.33, 0.92, z]], 0.018, GREEN) for z in (-0.5, 0.5)]
    p += [b(0.025, 0.8, 0.025, x, 0.14, z, GREEN) for x in (-0.33, 0.33) for z in (-0.5, 0.5)]
    p += [tube([[-0.28, 0.9, 0.5], [-0.28, 1.02, 0.58], [0.28, 1.02, 0.58], [0.28, 0.9, 0.5]], 0.016, CHROME)]
    p += [b(0.21, 0.008, 0.12, 0.09 * (i % 4 - 1.5), 0.37 + 0.012 * (i % 3), 0.11 * (i % 7 - 3), "#e4dac0 r0.9" if i % 2 else "#c9ba93 r0.9", turn=[10 * (i % 3) - 10, 67 * i, 0]) for i in range(14)]
    return prop(p, script=S + "cart", merge=True)


def desk():
    p = [b(1.5, 0.04, 0.76, 0, 0.72, 0, "#4c5a4c r0.4"), b(1.5, 0.025, 0.77, 0, 0.7, 0, CHROME)]
    for x in (-0.53, 0.53):
        p.append(b(0.42, 0.64, 0.7, x, 0.06, 0, GREEN))
        for i in range(3):
            p += [b(0.37, 0.18, 0.012, x, 0.09 + i * 0.2, 0.352, "#69776a r0.5 m0.2"), b(0.12, 0.015, 0.02, x, 0.2 + i * 0.2, 0.365, CHROME)]
    p += [b(0.6, 0.5, 0.02, 0, 0.2, -0.3, GREEN)]
    return prop(p + [hit(1.5, 0.76, 0.76, 0, 0, 0)], merge=True)


def chair():
    p = [b(0.43, 0.05, 0.42, 0, 0.43, 0, "#5a3226 r0.6", r=0.02), b(0.4, 0.26, 0.035, 0, 0.6, -0.2, "#5a3226 r0.6", r=0.015, turn=[-8, 0, 0])]
    p += [tube([[x, 0, 0.2], [x, 0.43, 0.18], [x, 0.43, -0.18], [x, 0.84, -0.24]], 0.012, GREEN) for x in (-0.2, 0.2)] + [tube([[x, 0, -0.24], [x, 0.43, -0.16]], 0.012, GREEN) for x in (-0.2, 0.2)]
    return prop(p + [hit(0.42, 0.46, 0.42, 0, 0, 0)], merge=True, seats=[{"at": [0, 0.48, 0], "size": [0.5, 0.9, 0.5]}])


def stool():
    p = [cyl(0.34, 0.04, 0, 0.6, 0, OAK)] + [tube([[math.cos(a) * 0.2, 0, math.sin(a) * 0.2], [math.cos(a) * 0.11, 0.6, math.sin(a) * 0.11]], 0.013, GREEN) for a in (0.8, 2.36, 3.93, 5.5)]
    p += [lathe([[0.16, 0.2], [0.17, 0.21], [0.16, 0.22]], 0, 0, 0, CHROME)]
    return prop(p + [hit(0.32, 0.64, 0.32, 0, 0, 0)], merge=True, seats=[{"at": [0, 0.64, 0], "size": [0.42, 0.7, 0.42]}])


def bench():
    p = [b(1.8, 0.04, 0.1, 0, 0.43, -0.16 + i * 0.12, OAK) for i in range(4)] + [b(1.8, 0.1, 0.03, 0, 0.62 + i * 0.14, -0.23 - i * 0.02, OAK) for i in range(2)]
    p += [b(0.05, 0.43, 0.42, x, 0, 0, GREEN) for x in (-0.75, 0.75)] + [b(0.05, 0.46, 0.04, x, 0.4, -0.24, GREEN, turn=[-6, 0, 0]) for x in (-0.75, 0.75)]
    return prop(p + [hit(1.8, 0.47, 0.46, 0, 0, 0)], merge=True, seats=[{"at": [x, 0.47, 0], "size": [0.8, 0.9, 0.5]} for x in (-0.45, 0.45)])


def lunch_table():
    p = [b(1.6, 0.035, 0.8, 0, 0.72, 0, "#b9b08e r0.4"), b(1.61, 0.03, 0.81, 0, 0.7, 0, CHROME)] + [tube([[x * 0.9, 0, z * 1.05], [x, 0.7, z]], 0.02, CHROME) for x in (-0.7, 0.7) for z in (-0.32, 0.32)]
    p += [cyl(0.09, 0.02, 0.3, 0.755, 0.1, "#8f9a92 r0.3"), cyl(0.012, 0.05, 0.31, 0.765, 0.1, "#e8e0d0 r0.8", turn=[0, 0, 80]), b(0.24, 0.004, 0.32, -0.35, 0.756, -0.05, "#ddd5c0 r0.95", turn=[0, 14, 0])]
    return prop(p + [hit(1.6, 0.75, 0.8, 0, 0, 0)], merge=True)


def lockers():
    p = [b(0.4, 1.8, 0.45, 0, 0.1, 0, GREEN), b(0.4, 0.1, 0.4, 0, 0, 0, BLACK), b(0.36, 1.7, 0.01, 0, 0.15, 0.222, "#394438 r0.8"), b(0.36, 0.012, 0.4, 0, 1.5, 0.02, SHELF)]
    p += [b(0.012, 1.74, 0.02, x, 0.13, 0.236, GREEN) for x in (-0.194, 0.194)]
    return prop(p + [hit(0.4, 1.9, 0.45, 0, 0, 0)], merge=True, script="hinged")


def locker_vents():
    return prop([b(0.2, 0.008, 0.004, 0, 1.5 + i * 0.03, 0.262, "#2a322a r0.8") for i in range(5)], merge=True)


def tank(color):
    return prop([cyl(0.57, 0.88, 0, 0, 0, color, solid=True)] + [cyl(0.585, 0.025, 0, y, 0, color) for y in (0, 0.29, 0.58, 0.86)], merge=True)


def carton_stack(seed):
    import random
    d = random.Random(seed); p = []
    for i, (x, z, n) in enumerate([(-0.45, -0.1, 3), (0.12, -0.15, 4), (0.62, 0.02, 2), (-0.1, 0.42, 1)]):
        y = 0
        for j in range(n):
            w, h, dd = d.uniform(0.4, 0.54), d.uniform(0.26, 0.4), d.uniform(0.36, 0.46)
            t = [0, d.uniform(-9, 9), 0]
            p += [b(w, h, dd, x, y, z, d.choice(["#9a7a52 r0.9", "#a38259 r0.9", "#8c6d47 r0.9"]), turn=t), b(w + 0.002, 0.003, 0.05, x, y + h - 0.002, z, "#b89a68 r0.6", turn=t), b(0.13, 0.08, dd + 0.004, x + 0.04, y + h * 0.4, z, PAPER, turn=t)]
            y += h
        p.append(hit(0.5, y, 0.44, x, 0, z))
    return prop(p, merge=True)


def pipes(n=3):
    p = []
    for i in range(n):
        r_ = [0.09, 0.055, 0.035][i % 3]; z = -0.22 + i * 0.22
        p.append(cyl(r_ * 2, 6.0, 0, -3.0 - r_ * 0, z, ["#7e8272 r0.6", "#8f2f22 r0.5", "#4c5a4c r0.5"][i % 3], turn=[0, 0, 90]))
        p += [cyl(r_ * 2 + 0.03, 0.05, x, -0.025, z, DARK, turn=[0, 0, 90]) for x in (-2.95, 0.0)]
    p += [b(0.03, 0.03, 0.75, x, -0.13, 0, DARK) for x in (-2.0, 1.0)] + [b(0.02, 0.5, 0.02, x, -0.12, z, DARK) for x in (-2.0, 1.0) for z in (-0.36, 0.36)]
    return prop(p, merge=True)


def window_counter():
    """The lost and found's window: a counter through the wall, and a frame around it. Faces +Z."""
    p = [b(2.7, 0.045, 0.85, 0, 1.02, 0.02, OAK), b(2.7, 0.08, 0.03, 0, 0.95, 0.42, OAK), b(2.6, 1.02, 0.1, 0, 0, 0.1, "#33543f r0.35"),
         b(0.12, 1.4, 0.24, -1.24, 1.0, 0, GREEN), b(0.12, 1.4, 0.24, 1.24, 1.0, 0, GREEN), b(2.7, 0.34, 0.36, 0, 2.17, 0, GREEN, r=0.02), hit(2.6, 1.06, 0.6, 0, 0, 0.1)]
    p += [b(0.4, 0.012, 0.3, 0.95, 1.065, 0.18, BLACK), cyl(0.012, 0.14, 0.85, 1.075, 0.16, BRASS, turn=[0, 0, 60])]
    p += [hit(2.5, 1.2, 0.03, 0, 1.0, -0.2)]
    return prop(p, script=S + "counter", merge=True)


def bench_scale():
    p = [b(0.44, 0.1, 0.4, 0, 0, 0, GREEN, r=0.02), b(0.08, 0.08, 0.08, 0, 0.09, 0.06, DARK), cyl(0.38, 0.018, 0, 0.152, 0.06, CHROME), b(0.1, 0.34, 0.08, 0, 0.08, -0.16, GREEN),
         cyl(0.27, 0.06, 0, 0.41, -0.16, GREEN, turn=[90, 0, 0]), cyl(0.24, 0.004, 0, 0.438, -0.129, "#ece4cf r0.6", turn=[90, 0, 0])]
    return prop(p, script=S + "parcel_scale", merge=True)


def franker():
    p = [b(0.42, 0.16, 0.3, -0.14, 0, 0, "#54614f r0.45 m0.2", r=0.02), b(0.36, 0.18, 0.24, -0.14, 0.15, 0.03, "#54614f r0.45 m0.2", r=0.03), b(0.56, 0.06, 0.34, 0.28, 0, 0.02, DARK, r=0.01), b(0.5, 0.012, 0.3, 0.28, 0.06, 0.02, CHROME),
         b(0.2, 0.05, 0.01, -0.14, 0.268, 0.149, BLACK), b(0.12, 0.024, 0.01, -0.14, 0.228, 0.149, BLACK), cyl(0.09, 0.1, 0.05, 0.1, 0.0, RED, turn=[0, 0, 90])]
    return prop(p, script=S + "franker", merge=True)


def packing_table():
    p = [b(2.4, 0.05, 0.95, 0, 0.87, 0, OAK), b(2.2, 0.03, 0.8, 0, 0.3, 0, WOODY), b(2.4, 0.04, 0.3, 0, 1.75, -0.34, WOODY)]
    p += [b(0.07, 0.87, 0.07, x, 0, z, GREEN) for x in (-1.14, 1.14) for z in (-0.42, 0.42)] + [b(0.05, 1.0, 0.05, x, 0.9, -0.44, GREEN) for x in (-1.14, 1.14)]
    p += [b(0.42, 0.04 + 0.02 * i, 0.32, -0.8 + 0.06 * i, 0.33 + 0.07 * i, 0.05, "#a38259 r0.9", turn=[0, 6 * i, 0]) for i in range(4)]
    p += [cyl(0.24, 0.6, 0.62, 0.33, 0.0, "#b28f62 r0.9", turn=[0, 0, 90]), cyl(0.1, 0.1, 0.86, 0.92, -0.28, "#e2d6b8 r0.95"), cyl(0.1, 0.1, 0.98, 0.92, -0.22, "#c9b98a r0.95"), b(0.3, 0.24, 0.24, -0.7, 1.79, -0.34, "#9a7a52 r0.9"), b(0.42, 0.18, 0.24, -0.2, 1.79, -0.34, "#a38259 r0.9"), b(0.36, 0.3, 0.24, 0.5, 1.79, -0.34, "#8c6d47 r0.9")]
    p += [cyl(0.05, 1.9, 0, 1.38, -0.42, DARK, turn=[0, 0, 90]), cyl(0.2, 0.9, 0.1, 1.31, -0.42, "#b28f62 r0.9", turn=[0, 0, 90])]
    p[-2]["at"][1] = 0.45; p[-1]["at"][1] = 0.98
    return prop(p + [hit(2.4, 0.92, 0.95, 0, 0, 0)], script=S + "packing", merge=True)


def tube_station(ceiling):
    p = [b(0.84, 0.92, 0.06, 0, 0.78, 0.03, "#4c5a4c r0.45 m0.1", r=0.01), b(0.78, 0.86, 0.01, 0, 0.81, 0.062, "#c9c3a6 r0.6"), cyl(0.25, 0.012, -0.27, 1.414, 0.07, PAPER, turn=[90, 0, 0]), lathe([[0.125, 0], [0.135, 0.01], [0.125, 0.02]], -0.27, 1.42, 0.066, BRASS, turn=[90, 0, 0]),
         b(0.36, 0.3, 0.018, 0.24, 0.93, 0.21, GREEN), b(0.36, 0.018, 0.17, 0.24, 0.915, 0.13, GREEN), b(0.02, 0.3, 0.17, 0.42, 0.93, 0.13, GREEN), b(0.02, 0.3, 0.17, 0.07, 0.93, 0.13, GREEN), b(0.16, 0.05, 0.2, 0, 1.03, 0.14, DARK, r=0.01)]
    p += [b(0.15, 0.03, 0.15, 0, y, 0.16, BRASS) for y in (1.42, 2.3, ceiling - 0.6)] + [cyl(0.13, ceiling - 2.3, 0, 2.3, 0.16, BRASS)]
    return prop(p, script=S + "tube", merge=True)


def tube_glass():
    return prop([cyl(0.12, 0.88, 0, 1.44, 0.16, "#bcd0cc r0.05 a0.18")])


def mail_chute(h):
    p = [b(0.36, 0.05, 0.03, 0, y, 0.02, BRASS) for y in (1.3, 2.2, 3.1, 4.0)] + [b(0.035, h - 1.05, 0.14, x, 1.05, 0.08, BRASS) for x in (-0.16, 0.16)] + [b(0.32, h - 1.05, 0.01, 0, 1.05, 0.02, "#3a3524 r0.5 m0.5")]
    p += [b(0.62, 0.7, 0.3, 0, 0.36, 0.15, BRASS, r=0.03), b(0.5, 0.5, 0.012, 0, 0.45, 0.302, "#8a6a2c r0.4 m0.9"), b(0.3, 0.05, 0.02, 0, 0.84, 0.306, "#1a1814 r0.6"), b(0.66, 0.06, 0.34, 0, 1.03, 0.16, BRASS, r=0.02), cyl(0.05, 0.02, 0.17, 0.62, 0.31, CHROME, turn=[90, 0, 0])]
    return prop(p + [hit(0.62, 1.1, 0.3, 0, 0, 0.15)], script=S + "mail_chute", merge=True)


def dock_frame():
    """Around a roll-up door, against the wall behind it. Faces +Z."""
    p = [s(0.22, 3.1, 0.34, x, 0, -0.03, GREEN) for x in (-1.42, 1.42)] + [s(3.06, 0.5, 0.46, 0, 2.62, 0.02, GREEN, r=0.03)]
    for x in (-1.42, 1.42):
        p += [b(0.225, 0.16, 0.345, x, 0.02 + i * 0.32, -0.03, ORANGE) for i in range(4)]
    p += [s(0.28, 0.9, 0.22, x, 0, 0.12, BLACK, r=0.04) for x in (-1.42, 1.42)]
    return p


def platform_scale():
    p = [s(1.7, 0.03, 1.7, 0, 0, 0, "basement_plate"), b(1.8, 0.024, 0.05, 0, 0, 0.875, ORANGE), b(1.8, 0.024, 0.05, 0, 0, -0.875, ORANGE), b(0.05, 0.024, 1.8, 0.875, 0, 0, ORANGE), b(0.05, 0.024, 1.8, -0.875, 0, 0, ORANGE),
         s(0.22, 1.5, 0.16, 0, 0, -1.08, GREEN), cyl(0.56, 0.1, 0, 1.57, -1.02, GREEN, turn=[90, 0, 0]), cyl(0.5, 0.004, 0, 1.618, -0.967, "#ece4cf r0.6", turn=[90, 0, 0]), b(0.5, 0.06, 0.3, 0, 0, -1.08, GREEN)]
    return prop(p, script=S + "platform_scale", merge=True)


def order_board():
    p = [b(1.15, 1.0, 0.02, 0, -0.18, 0, "#7a5a34 r0.8"), b(1.02, 0.82, 0.004, 0, -0.1, 0.012, "#e6dcc0 r0.9"), b(0.3, 0.06, 0.03, 0, 0.71, 0.015, CHROME)]
    return prop(p, script=S + "order_board", merge=True)


def clock_box():
    p = [b(0.36, 0.5, 0.24, 0, -0.08, 0, OAK, r=0.02), cyl(0.22, 0.01, 0, 0.225, 0.12, PAPER, turn=[90, 0, 0]), b(0.2, 0.05, 0.06, 0, -0.01, 0.13, BLACK), b(0.1, 0.02, 0.05, 0, 0.055, 0.14, CHROME),
         b(0.42, 0.56, 0.03, 0.56, -0.1, 0, OAK)]
    for r_ in range(4):
        p += [b(0.4, 0.012, 0.05, 0.56, -0.08 + r_ * 0.13, 0.03, OAK)] + [b(0.085, 0.13, 0.003, 0.43 + c * 0.13, -0.05 + r_ * 0.13, 0.03, "#d8cba4 r0.9") for c in range(3) if (r_, c) != (1, 1)]
    return prop(p, script=S + "time_clock", merge=True)


def noticeboard():
    p = [b(1.6, 1.0, 0.02, 0, 0, 0, "#9a7044 r0.95")] + [b(1.66, 0.05, 0.035, 0, y, 0.004, OAK) for y in (-0.03, 0.98)] + [b(0.05, 1.05, 0.035, x, -0.02, 0.004, OAK) for x in (-0.81, 0.81)]
    return prop(p, merge=True)


def urn():
    p = [cyl(0.32, 0.05, 0, 0, 0, BLACK), lathe([[0.15, 0], [0.155, 0.02], [0.155, 0.4], [0.13, 0.46], [0.05, 0.5], [0.0, 0.5]], 0, 0.05, 0, CHROME), sph(0.04, 0.04, 0.04, 0, 0.55, 0, BLACK), b(0.03, 0.05, 0.06, 0, 0.12, 0.17, BLACK), b(0.02, 0.05, 0.02, 0, 0.17, 0.19, BLACK),
         b(0.03, 0.12, 0.05, -0.17, 0.32, 0, BLACK), b(0.03, 0.12, 0.05, 0.17, 0.32, 0, BLACK)]
    p += [cyl(0.075, 0.08, 0.3 + 0.1 * (i % 2), 0, 0.02 - 0.1 * (i // 2), "#dfd6bf r0.3") for i in range(4)]
    return prop(p, script=S + "urn", merge=True)


def radio_box():
    p = [b(0.34, 0.2, 0.17, 0, 0, 0, "#5a3420 r0.4", r=0.03), b(0.15, 0.14, 0.008, -0.07, 0.03, 0.084, "#a08a5c r0.95"), cyl(0.09, 0.008, 0.09, 0.075, 0.084, PAPER, turn=[90, 0, 0])]
    return prop(p, script=S + "radio", merge=True)


def phone():
    p = [prism([[-0.11, 0], [0.11, 0], [0.09, 0.05], [0.05, 0.11], [-0.05, 0.11], [-0.09, 0.05]], 0.17, 0, 0, 0, "#1b1a1a r0.25"), tube([[-0.11, 0.135, 0], [-0.06, 0.155, 0], [0.06, 0.155, 0], [0.11, 0.135, 0]], 0.016, "#1b1a1a r0.25"),
         cyl(0.06, 0.045, -0.11, 0.105, 0, "#1b1a1a r0.25"), cyl(0.06, 0.045, 0.11, 0.105, 0, "#1b1a1a r0.25"), cyl(0.09, 0.008, 0, 0.048, 0.088, PAPER, turn=[90, 0, 0])]
    return prop(p, script=S + "telephone", merge=True)


def gramophone():
    p = [b(0.42, 0.26, 0.42, 0, 0, 0, OAK, r=0.02), b(0.46, 0.03, 0.46, 0, 0, 0, OAK), cyl(0.3, 0.02, 0, 0.27, 0.02, "#2f4a38 r0.95"), tube([[0.0, 0.31, 0.06], [0.14, 0.36, -0.06], [0.1, 0.44, -0.18]], 0.012, CHROME),
         tube([[0.1, 0.44, -0.18], [0.02, 0.6, -0.24], [0.0, 0.78, -0.16]], 0.025, BRASS), lathe([[0.03, 0.0], [0.05, 0.12], [0.1, 0.24], [0.19, 0.34], [0.29, 0.4], [0.28, 0.4], [0.17, 0.33], [0.08, 0.22], [0.0, 0.08]], 0, 0.74, -0.18, BRASS, sides=18, turn=[58, 0, 0])]
    return prop(p + [hit(0.44, 0.3, 0.44, 0, 0, 0)], script=S + "gramophone", merge=True)


def coat_rail():
    p = [tube([[-1.1, 0, 0], [-1.1, 1.75, 0], [1.1, 1.75, 0], [1.1, 0, 0]], 0.018, CHROME), b(0.05, 0.03, 0.55, -1.1, 0, 0, DARK), b(0.05, 0.03, 0.55, 1.1, 0, 0, DARK)]
    tones = ["#4a3a2c", "#2c3a44", "#5a2f2a", "#38442f", "#6e624a", "#2a2a2c", "#7a5a34"]
    for i in range(13):
        x, h = -0.96 + i * 0.16, 0.9 + 0.13 * (i * 5 % 3)
        p += [prism([[-0.2, 0], [0.2, 0], [0.23, h - 0.12], [0.06, h], [-0.06, h], [-0.23, h - 0.12]], 0.09, x, 1.66 - h, 0, tones[i % 7] + " r0.95", turn=[0, 90 + (i * 31 % 16) - 8, 0]), b(0.004, 0.09, 0.004, x, 1.66, 0, CHROME), b(0.05, 0.07, 0.002, x + 0.01, 1.2, 0.235, "#d9c594 r0.9")]
    return prop(p + [hit(2.2, 1.75, 0.45, 0, 0, 0)], merge=True)


def bicycle():
    p = []
    for z in (-0.52, 0.52):
        p += [lathe([[0.31, -0.012], [0.335, 0.0], [0.31, 0.012], [0.305, 0.0]], 0, 0.34, z, BLACK, sides=22, turn=[0, 0, 90])]
        p += [b(0.003, 0.62, 0.003, 0, 0.03, z, CHROME, turn=[i * 30, 0, 0]) for i in range(6)]
    F = "#7a2a22 r0.35"
    p += [tube(q, 0.015, F) for q in ([[0, 0.34, 0.52], [0, 0.32, 0.08], [0, 0.82, 0.2], [0, 0.34, 0.52]], [[0, 0.32, 0.08], [0, 0.78, -0.36], [0, 0.84, 0.2]], [[0, 0.34, -0.52], [0, 0.94, -0.3]])]
    p += [tube([[-0.26, 0.98, -0.16], [-0.2, 1.0, -0.3], [0.2, 1.0, -0.3], [0.26, 0.98, -0.16]], 0.011, CHROME), b(0.14, 0.05, 0.25, 0, 0.88, 0.24, "#3b2417 r0.6", r=0.02), cyl(0.17, 0.006, 0.03, 0.317, 0.08, CHROME, turn=[0, 0, 90])]
    return prop(p + [hit(0.3, 0.95, 1.6, 0, 0, 0)], merge=True)


def canoe():
    out = []
    n = 14
    for i in range(n):
        t0, t1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
        def ring_(t):
            w = 0.42 * (1 - t * t) ** 0.6 + 0.01; low = 0.04 + 0.28 * abs(t) ** 4; top = 0.42 + 0.16 * abs(t) ** 3
            return w, low, top
        w0, l0, h0 = ring_(t0); w1, l1, h1 = ring_(t1)
        z = (t0 + t1) / 2 * 2.3; w = (w0 + w1) / 2; l = (l0 + l1) / 2; h = (h0 + h1) / 2
        out += [prism([[-w, h], [-w * 0.86, l + 0.12], [-w * 0.4, l], [w * 0.4, l], [w * 0.86, l + 0.12], [w, h], [w - 0.03, h], [w * 0.78, l + 0.14], [w * 0.36, l + 0.03], [-w * 0.36, l + 0.03], [-w * 0.78, l + 0.14], [-w + 0.03, h]], 4.6 / n + 0.01, 0, 0, z, "#8f3a28 r0.45" if i not in (2, 11) else "#d8c9a0 r0.5")]
    out += [b(0.7, 0.03, 0.2, 0, 0.36, z, OAK) for z in (-1.0, 0.9)]
    return prop(out + [b(0.9, 0.05, 0.08, 0, 0.0, z, WOODY) for z in (-1.1, 1.1)] + [hit(0.84, 0.5, 4.2, 0, 0, 0)], merge=True)


def big_letter(points, h=1.7):
    return [prism([[x * h, y * h] for x, y in line], 0.22, 0, 0, 0, "#b0402e r0.45") for line in points]


LETTERS = {
    "s": [[[-.28, 0], [.28, 0], [.28, .58], [-.12, .58], [-.12, .84], [.28, .84], [.28, 1], [-.28, 1], [-.28, .42], [.12, .42], [.12, .16], [-.28, .16]]],
    "k": [[[-.28, 0], [-.1, 0], [-.1, .4], [.14, 0], [.34, 0], [.03, .5], [.32, 1], [.13, 1], [-.1, .62], [-.1, 1], [-.28, 1]]],
    "y": [[[-.09, 0], [.09, 0], [.09, .42], [.32, 1], [.13, 1], [0, .64], [-.13, 1], [-.32, 1], [-.09, .42]]],
    "r": [[[-.28, 0], [-.1, 0], [-.1, .36], [.02, .36], [.12, 0], [.31, 0], [.18, .4], [.28, .5], [.28, .88], [.17, 1], [-.28, 1]]],
    "i": [[[-.09, 0], [.09, 0], [.09, 1], [-.09, 1]]],
    "e": [[[-.26, 0], [.26, 0], [.26, .16], [-.08, .16], [-.08, .42], [.16, .42], [.16, .58], [-.08, .58], [-.08, .84], [.26, .84], [.26, 1], [-.26, 1]]],
}


def truck_side():
    """Slats along the inside of a truck, 2 m long, against a wall behind it."""
    return prop([b(1.98, 0.12, 0.03, 0, 0.35 + i * 0.5, 0.02, WOODY) for i in range(4)] + [b(0.05, 2.3, 0.05, x, 0.05, 0.02, GREEN) for x in (-0.95, 0.05)], merge=True)


def line(points, width=0.1):
    """A painted line on the floor, in plan coordinates."""
    out = []
    for (x0, z0), (x1, z1) in zip(points, points[1:]):
        out.append((abs(x1 - x0) + width, abs(z1 - z0) + width, (x0 + x1) / 2, (z0 + z1) / 2))
    return out


def painted(lines, mat):
    return prop([b(w, 0.003, d, x, 0.0015, z, mat) for l in lines for w, d, x, z in line(l)], merge=True)


def hazard(w, d):
    """A striped border around a place to keep clear or set a pallet."""
    p = []
    for z in (-d / 2, d / 2):
        p += [b(0.2, 0.003, 0.09, -w / 2 + 0.1 + i * 0.4, 0.002, z, ORANGE) for i in range(int(w / 0.4) + 1) if -w / 2 + 0.1 + i * 0.4 < w / 2]
    for x in (-w / 2, w / 2):
        p += [b(0.09, 0.003, 0.2, x, 0.002, -d / 2 + 0.1 + i * 0.4, ORANGE) for i in range(int(d / 0.4) + 1) if -d / 2 + 0.1 + i * 0.4 < d / 2]
    return prop(p, merge=True)


def fire_point():
    p = [b(0.9, 0.7, 0.02, 0, 0, 0, RED), b(0.9, 0.05, 0.16, 0, 0.0, 0.08, RED)]
    p += [cyl(0.24, 0.24, x, 0.06, 0.13, RED) for x in (-0.28, 0.02)] + [cyl(0.13, 0.42, 0.31, 0.06, 0.1, "#a03024 r0.3 m0.2"), sph(0.13, 0.1, 0.13, 0.31, 0.44, 0.1, "#a03024 r0.3 m0.2"), b(0.05, 0.06, 0.1, 0.31, 0.52, 0.12, BRASS)]
    return prop(p, merge=True)


def cage_drum_fan():
    p = [lathe([[0.42, 0], [0.45, 0.02], [0.45, 0.22], [0.42, 0.24]], 0, 0.45, 0.02, GREEN, turn=[90, 0, 0]), cyl(0.12, 0.1, 0, 0.4, 0.12, DARK, turn=[90, 0, 0])]
    p += [b(0.36, 0.14, 0.012, math.cos(a) * 0.2, 0.45 - 0.07 + math.sin(a) * 0.2, 0.12, DARK, turn=[18, 0, math.degrees(a)]) for a in (0, math.tau / 3, 2 * math.tau / 3)]
    p += [b(0.86, 0.008, 0.008, 0, 0.12 + i * 0.11, 0.26, DARK) for i in range(7)]
    return prop(p, merge=True)


def crate_pile():
    p = []
    for i, (w, h, d, x, y, z, t) in enumerate([(1.0, .7, .8, -.5, 0, 0, 4), (.8, .8, .8, .55, 0, .05, -7), (.8, .5, .6, -.45, .7, 0, -11), (.6, .5, .5, .5, .8, 0, 13)]):
        p += [b(w, h, d, x, y, z, "freight_planks", turn=[0, t, 0])] + [b(w + .03, .07, d + .03, x, y + k * (h - .062) - .004 * (1 - k), z, "#84643c r0.85", turn=[0, t, 0]) for k in (0, 1)]
        p.append(hit(w, h, d, x, y, z))
    return prop(p, merge=True)


def props():
    out = {
        "freight_floor": prop([], script=S + "floor"), "freight_aisle": prop([], script=S + "aisle"),
        "freight_shelf": shelf(), "freight_rack": rack(), "freight_pallet": prop([], script=S + "pallet"),
        "freight_case_a": case(6, 7, 1), "freight_case_b": case(6, 7, 2), "freight_case_small": case(4, 5, 3),
        "freight_sort_table": sort_table(), "freight_sack_rack": sack_rack(), "freight_sacks": prop(sack(-.4, 0, .66, 6) + sack(.16, -.14, .6, -4) + sack(.05, .38, .5, 60) + sack(.62, .1, .64, -9) + [hit(1.4, .6, .8, .1, 0, .05)], merge=True),
        "freight_fence": fence(), "freight_column": dado_column(4.4), "freight_column_tall": steel_column(7.6), "freight_column_dock": steel_column(5.0),
        "freight_bulb": bulb_lamp(0.3), "freight_bulb_long": bulb_lamp(1.0), "freight_bell": bell_lamp(1.3), "freight_bell_short": bell_lamp(0.7),
        "freight_forklift": forklift(), "freight_mail_cart": mail_cart(),
        "freight_hand_truck": prop([], [model("hand_truck", 0, 0, 0, 180)], S + "cart"),
        "freight_desk": desk(), "freight_chair": chair(), "freight_stool": stool(), "freight_bench": bench(), "freight_lunch_table": lunch_table(),
        "freight_locker": lockers(), "freight_drum_blue": tank("#35566a r0.45 m0.2"), "freight_drum_red": tank("#7c3a2c r0.45 m0.2"),
        "freight_cartons_a": carton_stack(4), "freight_cartons_b": carton_stack(9), "freight_crate_pile": crate_pile(), "freight_pipes": pipes(),
        "freight_counter": window_counter(), "freight_parcel_scale": bench_scale(), "freight_franker": franker(), "freight_stamps": prop([b(.62, .03, .34, 0, 0, 0, OAK, r=.01)], script=S + "stamps"),
        "freight_packing": packing_table(), "freight_tube_low": tube_station(3.0), "freight_tube_mid": tube_station(4.4), "freight_tube_tall": tube_station(5.0), "freight_tube_glass": tube_glass(),
        "freight_sorting": prop([b(2.24, .05, .62, 0, .93, .1, OAK), b(2.24, .1, .04, 0, .85, .4, OAK), *[b(.07, .93, .07, x, 0, z, GREEN) for x in (-1.05, 1.05) for z in (-.15, .36)], hit(2.24, .97, .62, 0, 0, .1), hit(2.24, 2.1, .34, 0, 0, -.04)], script=S + "sorting", merge=True),
        "freight_mail_chute": mail_chute(4.4), "freight_chute_glass": prop([b(.29, 3.3, .008, 0, 1.08, .14, "#b8ccc4 r0.05 a0.14")]),
        "freight_basket": prop([b(.98, .7, .02, 0, .14, .4, "freight_canvas"), b(.98, .7, .02, 0, .14, -.4, "freight_canvas"), b(.02, .7, .8, .48, .14, 0, "freight_canvas"), b(.02, .7, .8, -.48, .14, 0, "freight_canvas"), b(.94, .26, .78, 0, .14, 0, "#8d8265 r0.95"),
                                 *[b(.05, .06, .82, x, .82, 0, GREEN) for x in (-.48, .48)], *[b(1.0, .06, .05, 0, .82, z, GREEN) for z in (-.4, .4)], *[cyl(.1, .1, x, .02, z, BLACK) for x in (-.4, .4) for z in (-.32, .32)],
                                 b(.6, 1.1, .5, 0, 2.3, -.1, GREEN), b(.5, .02, .4, 0, 2.29, -.1, "#070707 r1"), hit(1.0, .5, .84, 0, 0, 0)], script=S + "basket", merge=True),
        "freight_crate": prop([], script=S + "crate"), "freight_crowbar": prop([b(.7, .16, .012, 0, -.08, .004, RED)], script=S + "crowbar"),
        "freight_hoist": prop([s(.12, 7.2, .12, x, 0, z, GREEN) for x in (-1.24, 1.24) for z in (-1.24, 1.24)] + [b(2.6, .12, .12, 0, 7.1, z, GREEN) for z in (-1.24, 0, 1.24)] + [b(.012, 7.0, .012, x, .1, 0, BLACK) for x in (-.06, .06)] + [b(2.6, .3, .012, 0, 2.62, 1.3, ORANGE)], script=S + "hoist", merge=True),
        "freight_time_clock": clock_box(), "freight_dock_door": prop(dock_frame(), script=S + "dock_door", merge=True),
        "freight_behind_brick": prop([b(2.62, 2.75, .05, 0, 0, 0, "basement_brick")]), "freight_behind_dark": prop([b(2.62, 2.75, .02, 0, 0, 0, "#0b0d0e r1")]),
        "freight_platform_scale": platform_scale(), "freight_order_board": order_board(), "freight_noticeboard": noticeboard(),
        "freight_urn": urn(), "freight_radio": radio_box(), "freight_telephone": phone(), "freight_gramophone": gramophone(),
        "freight_sign": prop([], script=S + "sign"), "freight_loose": prop([], script=S + "loose"), "freight_claim": prop([], script=S + "claim"),
        "freight_belt_panel": prop([b(.06, 1.35, .06, x, -1.35, -.02, GREEN) for x in (-.5, .5)], script=S + "belt_panel"),
        "freight_rocking_horse": prop([], script=S + "rocker"), "freight_mannequin": prop([], script=S + "mannequin"),
        "freight_old_clock": prop([hit(.6, 2.2, .4, 0, 0, 0)], [model("vintage_grandfather_clock_01", 0, .12, 0)], S + "old_clock"),
        "freight_barber_chair": prop([hit(.7, .6, .7, 0, 0, 0)], [model("BarberShopChair_01")], seats=[{"at": [0, .62, .1], "size": [.7, 1.4, .8]}]),
        "freight_rocking_chair": prop([hit(.6, .4, .6, 0, 0, 0)], [model("Rockingchair_01", 0, -.1)], seats=[{"at": [0, .42, .04], "size": [.6, 1.0, .7]}]),
        "freight_wheelchair": prop([hit(.6, .5, .7, 0, 0, 0)], [model("wheelchair_01")], seats=[{"at": [0, .52, .0], "size": [.6, 1.0, .8]}]),
        "freight_sofa": prop([hit(1.8, .45, .75, 0, 0, -.05)], [model("sofa_02")], seats=[{"at": [x, .45, .02], "size": [.8, .8, .8]} for x in (-.42, .42)]),
        "freight_tyres": prop([hit(.6, .8, .6, 0, 0, 0)], [model("old_tyre", .03 * (i % 2), .09 + i * .165, .02 * (i % 3), turn=[90, i * 40, 0]) for i in range(5)]),
        "freight_parts_cart": prop([hit(1.5, 1.2, 1.0, 0, 0, 0)], [model("industrial_storage_cart")]),
        "freight_piano": prop(scene="res://game/music/upright_piano.tscn"),
        "freight_coats": coat_rail(), "freight_bicycle": bicycle(), "freight_canoe": canoe(), "freight_truck_side": truck_side(), "freight_fire_point": fire_point(), "freight_fan": cage_drum_fan(),
        "freight_spot": hazard(1.5, 1.5), "freight_keep_clear": hazard(5.0, 3.8), "freight_bay_lines": hazard(2.2, 3.8),
        "freight_urn_table": prop([b(1.5, .04, .55, 0, .86, 0, OAK), b(1.46, .82, .5, 0, .04, 0, GREEN), *[b(.7, .7, .012, x, .1, .256, "#69776a r0.5 m0.2") for x in (-.36, .36)], b(.3, .1, .22, .5, .9, 0, "#d8d0bc r0.4"), hit(1.5, .9, .55, 0, 0, 0)], merge=True),
        "freight_end_table": prop([b(.62, .03, 1.2, 0, .75, 0, SHELF), *[b(.04, .75, .04, x, 0, z, SHELF) for x in (-.28, .28) for z in (-.56, .56)], lathe([[.07, 0], [.075, .015], [.015, .03], [.012, .34], [0, .34]], .05, .78, -.35, BRASS), lathe([[.13, 0], [.05, .13], [.045, .13], [.125, 0]], .05, 1.08, -.35, "#2f5a44 r0.4"), b(.06, .02, .06, .05, 1.1, -.35, "#ffe0a8 r0.4 g1.5"), hit(.62, .78, 1.2, 0, 0, 0)], merge=True),
        "freight_tube_run": prop([cyl(.13, 6.0, 0, -3.0, 0, BRASS, turn=[0, 0, 90]), *[b(.03, .3, .16, x, -.02, 0, DARK) for x in (-2.6, .4)]], merge=True),
        "freight_moving_blankets": prop([b(.9, .1, .6, 0, i * .1, 0, ["#5a6a72 r0.98", "#6b4a3a r0.98", "#4a5a4a r0.98"][i % 3], r=.04, turn=[0, i * 3 - 4, 0]) for i in range(5)] + [hit(.9, .5, .6, 0, 0, 0)], merge=True),
        "freight_floor_lamp": prop([cyl(.28, .03, 0, 0, 0, BRASS), cyl(.02, 1.4, 0, .03, 0, BRASS), lathe([[.22, 0], [.14, .24], [.135, .24], [.21, 0]], 0, 1.3, 0, "#e0c890 r0.9 g0.7", sides=18)], merge=True),
        "freight_rug": prop([b(2.0, .01, 2.8, 0, 0, 0, "#6e2a22 r0.98"), b(1.8, .011, 2.6, 0, 0, 0, "#b39a68 r0.98"), b(1.72, .012, 2.52, 0, 0, 0, "#6e2a22 r0.98"), b(1.1, .013, 1.9, 0, 0, 0, "#3c4a40 r0.98"), b(1.02, .014, 1.82, 0, 0, 0, "#7d3328 r0.98"),
                                b(.5, .015, .5, 0, 0, 0, "#b39a68 r0.98", turn=[0, 45, 0]), b(.36, .016, .36, 0, 0, 0, "#3c4a40 r0.98", turn=[0, 45, 0])], merge=True),
        "freight_cabinet": prop([s(.46, 1.36, .6, 0, 0, 0, GREEN), b(.44, 1.26, .01, 0, .05, .299, "#22281f r0.9"), b(.48, .02, .62, 0, 1.36, 0, GREEN)], script=S + "cabinet", merge=True),
        "freight_canceler": prop([b(2.5, .1, .56, 0, .88, 0, GREEN), *[b(.08, .88, .5, x, 0, 0, GREEN) for x in (-1.15, 1.15)], b(1.1, .6, .5, .25, .28, 0, "#5c6b5c r0.45 m0.1"), b(.34, .42, .4, .1, .98, -.3, GREEN),
                                  b(2.3, .03, .01, 0, 1.0, .085, "#a9abad r0.35 m0.8"), b(2.3, .03, .01, 0, 1.0, .145, "#a9abad r0.35 m0.8"), b(2.3, .012, .1, 0, .98, .115, BLACK), b(.5, .2, .2, -1.0, .98, -.06, "#e9e1c8 r0.9"), b(.02, .3, .3, -.72, .98, -.06, GREEN), b(.45, .2, .22, 1.0, .98, -.06, "#ddd3b8 r0.9"), b(.02, .3, .3, 1.24, .98, 0, GREEN),
                                  cyl(.07, .5, -.45, .6, .1, BLACK, turn=[90, 0, 0]), b(.34, .07, .012, .62, .75, .3, BLACK), b(.16, .2, .05, .12, .62, .27, BLACK), cyl(.03, .1, .12, .72, .29, RED), hit(2.5, 1.25, .62, 0, 0, 0)], script=S + "canceler", merge=True),
        "freight_showcase": prop([b(1.9, .78, .5, 0, 0, 0, OAK), b(1.94, .06, .54, 0, 0, 0, BLACK), b(1.94, .04, .54, 0, 1.66, 0, OAK), b(1.8, .88, .02, 0, .78, -.22, "#6e2a22 r0.95"), b(1.8, .012, .4, 0, 1.208, 0, "#c8d4cc r0.1 a0.35"), *[b(.03, .9, .03, x, .78, z, OAK) for x in (-.93, .93) for z in (-.23, .23)],
                                  hit(1.94, .8, .54, 0, 0, 0), hit(1.94, 1.7, .1, 0, 0, -.2)], script=S + "showcase", merge=True),
        "freight_showcase_glass": prop([b(1.84, .88, .008, 0, .78, .235, "#b8ccc4 r0.05 a0.12")]),
        "freight_queue": prop([cyl(.3, .03, x, 0, 0, BRASS) for x in (-.9, .9)] + [cyl(.045, .92, x, .03, 0, BRASS) for x in (-.9, .9)] + [sph(.07, .07, .07, x, .94, 0, BRASS, sides=12) for x in (-.9, .9)] + [tube([[-.9, .86, 0], [-.6, .7, 0], [-.3, .61, 0], [0, .58, 0], [.3, .61, 0], [.6, .7, 0], [.9, .86, 0]], .018, "#6e2a22 r0.95"), hit(1.9, .9, .1, 0, 0, 0)], merge=True),
        "freight_lumber": prop([b(3.6, .1, .22, 0, .1 + .11 * (i // 4), -.36 + .24 * (i % 4), ["#a98a5e r0.85", "#b3966b r0.85", "#9b7c50 r0.85"][(i * 5) % 3], turn=[0, (i * 7) % 5 * .3 - .6, 0]) for i in range(18)] + [b(.1, .1, 1.0, x, 0, 0, "#6d5534 r0.9") for x in (-1.3, 1.3)] + [hit(3.6, .6, 1.0, 0, 0, 0)], merge=True),
        "freight_machine": prop([b(2.0, .16, 1.4, 0, 0, 0, "freight_planks"), lathe([[0, 0], [.62, 0], [.7, .2], [.72, .9], [.6, 1.3], [.3, 1.55], [0, 1.6]], -.25, .16, 0, "#7d8a78 r0.98"), b(.7, .9, 1.0, .6, .16, 0, "#87937f r0.98"), tube([[-.95, .3, .62], [-.3, 1.72, .1], [.5, 1.1, .1], [.98, .2, .62]], .014, "#cbbd94 r0.9"), tube([[-.95, .3, -.62], [-.3, 1.72, -.1], [.5, 1.1, -.1], [.98, .2, -.62]], .014, "#cbbd94 r0.9"), hit(2.0, 1.6, 1.4, 0, 0, 0)], merge=True),
    }
    for k, v in LETTERS.items():
        out["freight_letter_" + k] = prop(big_letter(v) + [hit(.9, 1.6, .22, 0, 0, 0)], merge=True)
    return out
