"""Caesar's house, on level 32 of the Julius Caesar floor: act 2, scene 2.

An atrium with a pool, a study, a dining room, a bedroom at the north end and a kitchen court
open to the sky. Calpurnia's dream happens in the bedroom, in game/props/rome/caesar_fountain.gd.
"""
import random

from rome_kit import *

S = "rome/caesar_"
LEAF, LEAF2 = "#3f5c38 r0.8", "#5c7a45 r0.8"
STUCCO = "#e0d2b0 r0.85"
N = 1 # Everything here is on the second storey.
CEILING = 3.75


def frame(w, h, t=0.2, mat=MARBLE):
    """Posts, a lintel and a threshold round an opening in a wall `t` thick."""
    d, p = t + 0.1, 0.13
    return prop([*[b(p, h, d, x * (w / 2 + p / 2 - 0.03), 0, 0, mat, r=0.012, solid=False) for x in (-1, 1)],
                 b(w + 2 * p + 0.06, 0.17, d + 0.02, 0, h - 0.02, 0, mat, r=0.012), b(w + 2 * p + 0.2, 0.06, d + 0.12, 0, h + 0.15, 0, mat, r=0.015),
                 *[b(0.07, 0.12, d + 0.08, x * (w / 2 + p / 2), h + 0.03, 0, mat, r=0.01) for x in (-1, 1)], b(w, 0.012, t + 0.16, 0, 0, 0, mat)], merge=True)


def cornice(w):
    """A plaster molding along the top of the frescoes. Its underside is the origin."""
    n = max(2, round(w / 0.16))
    return prop([b(w, 0.05, 0.05, 0, 0, 0.025, STUCCO), b(w, 0.045, 0.085, 0, 0.05, 0.042, STUCCO, r=0.01), b(w, 0.05, 0.13, 0, 0.14, 0.065, STUCCO, r=0.015),
                 *[b(0.06, 0.045, 0.09, -w / 2 + (i + 0.5) * w / n, 0.095, 0.045, STUCCO) for i in range(n)]], merge=True)


def couch(w):
    """A dining couch, for lying on your left elbow. The table is at +Z."""
    d, top = 1.35, 0.56
    legs = [lathe([[0.03, 0], [0.045, 0.02], [0.028, 0.06], [0.05, 0.13], [0.024, 0.2], [0.042, 0.29], [0.035, 0.33]], x, 0, z, BRONZE, sides=12) for x in (-w / 2 + 0.09, w / 2 - 0.09) for z in (-d / 2 + 0.09, d / 2 - 0.09)]
    parts = [*legs, b(w, 0.1, d, 0, 0.32, 0, WOOD, r=0.02), b(w - 0.02, 0.012, d + 0.012, 0, 0.36, 0, GOLD), hit(w - 0.06, 0.16, d - 0.08, 0, 0.4, 0), *soft("couch_long" if w > 2.4 else "couch_short", 0, 0.4, 0), b(0.9, 0.24, 0.02, 0, 0.32, d / 2 + 0.004, WOOD),
             b(w, 0.05, 0.17, 0, 0.52, d / 2 - 0.09, WOOD, r=0.012), hit(w, 0.5, d, 0, 0, 0)]
    return prop(parts, merge=True, seats=[{"at": [0, 0.58, 0.02], "size": [0.7, 0.9, 1.1]}])


def pillow():
    return prop([hit(0.62, 0.17, 0.3, 0, 0, 0), *soft("pillow_striped")], merge=True)


def rack():
    """A shelf of scrolls in pigeonholes."""
    w, h, d = 0.86, 1.95, 0.34
    parts = [*[b(0.04, h, d, x, 0, 0, WOOD) for x in (-w / 2 + 0.02, w / 2 - 0.02)], b(w, h, 0.02, 0, 0, -d / 2 + 0.01, DARKWOOD), *[b(w, 0.03, d, 0, y, 0, WOOD) for y in (0.08, 0.46, 0.84, 1.22, 1.6, 1.92)],
             prism([[-w / 2 - 0.03, 0], [w / 2 + 0.03, 0], [0, 0.2]], d + 0.04, 0, h, 0, WOOD), hit(w, h, d, 0, 0, 0)]
    for row, y in enumerate((0.11, 0.49, 0.87, 1.25, 1.63)):
        parts.append(b(0.02, 0.33, d - 0.04, 0.02, y, 0, WOOD))
        for i in range(13):
            k = (i * 7 + row * 5) % 11
            side, col, up = (-1 if i < 7 else 1), i % 7 % 4, i % 7 // 4
            if k > 8 or (row == 2 and i > 9):
                continue
            x, r = side * 0.215 + (col - 1.5) * 0.086 + up * 0.04, 0.036 + k * 0.0006
            parts.append(b(r * 2, d - 0.09, r * 2, x, y + r + up * 0.066 - (d - 0.09) / 2, 0.02, ["#d9c79c r0.95", "#cdb888 r0.95", "#e4d6b2 r0.95"][k % 3], turn=[90, 0, 0], shape="cylinder"))
            parts.append(sph(0.022, 0.022, 0.03, x, y + r + up * 0.066 - 0.011, 0.02 + (d - 0.09) / 2, "#7a1216 r0.6" if k % 4 == 0 else WOOD, sides=8))
    return prop(parts, merge=True)


def desk():
    w, d, h = 2.05, 0.86, 0.76
    parts = [s(w, 0.06, d, 0, h - 0.06, 0, WOOD, r=0.014), b(w - 0.1, 0.09, d - 0.1, 0, h - 0.15, 0, DARKWOOD)]
    for x in (-w / 2 + 0.16, w / 2 - 0.16): # Lion-footed trestles.
        parts += [s(0.09, h - 0.14, 0.12, x, 0, z, WOOD, r=0.03) for z in (-0.28, 0.28)] + [b(0.12, 0.08, 0.2, x, 0, z + 0.03, BRONZE, r=0.03) for z in (-0.28, 0.28)] + [b(0.06, 0.09, 0.5, x, 0.2, 0, WOOD)]
    parts += [b(w - 0.4, 0.05, 0.05, 0, 0.22, 0, WOOD), lathe([[0, 0], [0.03, 0], [0.036, 0.03], [0.02, 0.06], [0.026, 0.07], [0.02, 0.07], [0, 0.04]], -0.62, h, -0.22, BRONZE, sides=14), tube([[0, 0.02, 0], [0.05, 0.19, -0.02]], 0.004, STRAW, -0.62, h, -0.22),
              *[b(0.05, 0.3, 0.05, 0.62 + i * 0.045, h + 0.025 + (0.043 if i == 1 else 0) - 0.15, -0.28, "#d9c79c r0.95", turn=[0, 0, 90], shape="cylinder") for i in range(3)],
              b(0.6, 0.004, 0.42, 0, h, 0.12, "#6e241a r0.8")]
    return prop(parts, script=S + "cipher", merge=True)


def curule():
    """The folding chair of a consul: crossed curved legs and a cushion."""
    parts = []
    for z in (-0.19, 0.19):
        for m in (-1, 1):
            parts.append(tube(bent([[m * 0.25, 0, 0], [m * 0.21, 0.1, 0], [0, 0.23, 0], [-m * 0.21, 0.34, 0], [-m * 0.27, 0.44, 0]]), 0.017, "#d8cdb2 r0.4", 0, 0, z + m * 0.02))
        parts.append(b(0.64, 0.035, 0.04, 0, 0.44, z, "#d8cdb2 r0.4", r=0.012))
    return prop(parts + [b(0.56, 0.02, 0.42, 0, 0.455, 0, "#7a4a2a r0.8"), b(0.54, 0.07, 0.42, 0, 0.47, 0, CRIMSON, r=0.032), hit(0.56, 0.5, 0.42, 0, 0, 0)], merge=True, seats=[{"at": [0, 0.53, 0], "size": [0.6, 0.9, 0.5]}])


def pool():
    """The impluvium: a low marble curb round the water, wide enough to sit on."""
    parts = [b(2.7, 0.03, 2.7, 0, 0.0, 0, "#33545a r0.4")]
    for i in range(4):
        a = i * 90
        x, z = [(0, -1.42), (1.42, 0), (0, 1.42), (-1.42, 0)][i]
        parts += [b(3.12, 0.36, 0.28, x, 0, z, MARBLE, turn=[0, a, 0], solid=True), b(3.2, 0.06, 0.36, x, 0.36, z, MARBLE, turn=[0, a, 0], r=0.02, solid=True), b(3.18, 0.05, 0.34, x, 0, z, MARBLE, turn=[0, a, 0], r=0.015)]
    # The opening overhead: beams, and tiles running down to a gutter.
    for i in range(4):
        a = i * 90
        dx, dz = [(0, -1), (1, 0), (0, 1), (-1, 0)][i]
        parts += [b(3.5, 0.26, 0.17, dx * 1.62, 3.49, dz * 1.62, TIMBER, turn=[0, a, 0]), b(3.06, 0.1, 0.1, dx * 1.44, 3.3, dz * 1.44, TIMBER, turn=[0, a, 0]), b(2.9, 0.07, 0.09, dx * 1.35, 3.22, dz * 1.35, CLAY, turn=[0, a, 0], r=0.02)]
        for k in range(15): # The ends of the roof tiles.
            t = (k - 7) * 0.186
            parts.append(b(0.13, 0.5, 0.13, dx * 1.44 + (t if dx == 0 else 0), 3.2, dz * 1.44 + (t if dz == 0 else 0), ["#a5613c r0.85", "#96553a r0.9", "#b36c46 r0.85"][k * 5 % 3], turn=[dz * -32, 0, dx * 32], shape="cylinder", sides=8))
    for x in (-1, 1):
        for z in (-1, 1):
            parts += [b(0.1, 0.1, 0.3, x * 1.24, 3.17, z * 1.24, BRONZE, turn=[0, 45 * x * z, 0], r=0.035), sph(0.13, 0.13, 0.13, x * 1.3, 3.155, z * 1.3, BRONZE, sides=12)]
    seats = [{"at": [x, 0.42, z], "size": [0.6, 0.12, 0.4], "yaw": y} for x, z, y in ((0.0, 1.46, 0), (0.0, -1.46, 180), (-1.46, 0.0, -90), (1.46, 0.0, 90))]
    return parts, seats


def laurel(tall=1.25):
    """A clipped laurel in a clay pot."""
    dice = random.Random(int(tall * 100))
    parts = [find("pot_cooking", 0, 0, 0, 0, 2.1), cyl(0.3, 0.01, 0, 0.33, 0, "#2b2018 r1"), cyl(0.045, tall - 0.45, 0, 0.34, 0, "#5a3d26 r0.9")]
    for i in range(150):
        a, u = i * 2.399, 1 - 2 * (i + 0.5) / 150
        r = 0.32 * math.sqrt(1 - u * u) * dice.uniform(0.85, 1.08)
        parts.append(b(0.055, 0.014, 0.13, r * math.cos(a), tall + 0.32 * u * 1.15 - 0.007, r * math.sin(a), LEAF if i % 3 else LEAF2, turn=[dice.uniform(-50, 50), math.degrees(-a) + 90 + dice.uniform(-40, 40), dice.uniform(-40, 40)], shape="sphere", sides=6))
    return prop(parts + [sph(0.5, 0.58, 0.5, 0, tall - 0.29, 0, "#2c4229 r0.9", sides=14), hit(0.42, 0.42, 0.42, 0, 0, 0)], merge=True)


def strongbox():
    parts = [s(1.04, 0.6, 0.62, 0, 0.12, 0, TIMBER), b(0.98, 0.02, 0.56, 0, 0.7, 0, "#17120e r1"), *[b(0.14, 0.12, 0.14, x, 0, z, BRONZE, r=0.03) for x in (-0.44, 0.44) for z in (-0.24, 0.24)], b(0.74, 0.2, 0.02, 0, 0.35, 0.315, IRON, r=0.006)]
    parts += [b(0.07, 0.61, 0.635, x, 0.115, 0, IRON) for x in (-0.46, 0.46)] + [b(1.05, 0.06, 0.63, 0, y, 0, IRON) for y in (0.14, 0.64)]
    parts += [sph(0.034, 0.034, 0.03, x, y, 0.32, BRONZE, sides=8) for x in (-0.46, 0.46) for y in (0.18, 0.3, 0.42, 0.54, 0.66)]
    return prop(parts, script=S + "strongbox", merge=True)


def fountain():
    """Caesar's statue, veiled, in a round basin that has never held water, with an arch on the wall behind."""
    parts = [lathe([[0, 0], [1.02, 0], [1.04, 0.05], [0.98, 0.09], [0.95, 0.3], [1.02, 0.36], [1.05, 0.4], [1.03, 0.42], [0.95, 0.42], [0.92, 0.38], [0.9, 0.12], [0, 0.1]], 0, 0, 0, MARBLE, sides=44),
             *plinth(0.78, 0.62, 0.78), hit(1.5, 0.42, 1.5, 0, 0, 0), hit(2.0, 0.42, 0.8, 0, 0, 0), hit(0.8, 0.42, 2.0, 0, 0, 0), hit(0.6, 1.7, 0.6, 0, 0.62, 0)]
    for x in (-1.28, 1.28): # Lamps on tall stands.
        parts += [tube([[0, 0.1, 0], [0.14 * math.cos(a), 0.05, 0.14 * math.sin(a)], [0.2 * math.cos(a), 0, 0.2 * math.sin(a)]], 0.012, BRONZE, x, 0, -0.55) for a in (0.5, 2.6, 4.7)]
        parts += [lathe([[0.02, 0], [0.012, 0.05], [0.014, 0.7], [0.022, 0.73], [0.012, 0.76], [0.012, 1.36], [0.03, 1.4], [0.1, 1.44], [0.105, 1.465], [0, 1.45]], x, 0.09, -0.55, BRONZE, sides=14), hit(0.2, 1.5, 0.2, x, 0, -0.55)]
    r, back = 1.18, -1.33 # The arch, in stucco, and a shell inside it.
    ring = [[r * math.cos(math.pi * i / 24), 2.05 + r * math.sin(math.pi * i / 24), 0] for i in range(25)]
    parts += [tube([[r, 0, 0], *ring, [-r, 0, 0]], 0.055, STUCCO, 0, 0, back + 0.02, sides=8), tube([[p[0] * 0.92, p[1] if i in (0, 24) else 2.05 + (p[1] - 2.05) * 0.92, 0] for i, p in enumerate(ring)], 0.02, STUCCO, 0, 0, back + 0.02, sides=6)]
    parts += [prism([[-r, 0], [r, 0]] + [[p[0], p[1]] for p in ring], 0.02, 0, 0, back + 0.006, "#5a1d15 r0.85")]
    parts += [prism([[0, 0]] + [[1.05 * math.cos(a + d), 1.05 * math.sin(a + d)] for d in (-0.105, -0.05, 0, 0.05, 0.105)], 0.05, 0, 2.02, back + 0.03, STUCCO) for a in [math.pi * (i + 0.5) / 13 for i in range(13)]]
    return prop(parts, models=[{"scene": "res://art/models/rome_standing/rome_standing.glb", "at": [0, 0.62, 0]}], script=S + "fountain", merge=True)


def bed():
    w, d, top = 1.56, 2.1, 0.58
    parts = [*[lathe([[0.04, 0], [0.055, 0.03], [0.03, 0.08], [0.055, 0.17], [0.03, 0.26], [0.05, 0.32]], x, 0, z, BRONZE, sides=12) for x in (-w / 2 + 0.08, w / 2 - 0.08) for z in (-d / 2 + 0.1, d / 2 - 0.1)],
             b(w, 0.11, d, 0, 0.29, 0, WOOD, r=0.02), b(w + 0.012, 0.014, d - 0.06, 0, 0.34, 0, GOLD), hit(w - 0.06, 0.17, d - 0.12, 0, 0.39, 0), *soft("caesar_bed", 0, 0.39, 0, 90),
             b(w + 0.04, 0.62, 0.07, 0, 0.32, -d / 2 + 0.02, WOOD, r=0.025), tube([[-w / 2, 0.02, 0], [-w / 4, 0.12, 0], [0, 0.16, 0], [w / 4, 0.12, 0], [w / 2, 0.02, 0]], 0.035, BRONZE, 0, 0.9, -d / 2 + 0.02),
             hit(w, 0.5, d, 0, 0, 0)]
    return prop(parts, script=S + "bed", merge=True)


def lectern():
    """The stone stand for the dream. The slab itself moves."""
    return prop([b(0.62, 0.1, 0.5, 0, 0, 0, MARBLE, r=0.02), lathe([[0.17, 0], [0.19, 0.04], [0.13, 0.1], [0.11, 0.6], [0.15, 0.76], [0.19, 0.8], [0, 0.8]], 0, 0.1, 0, MARBLE, sides=20), b(0.34, 0.09, 0.2, 0, 0.88, -0.02, MARBLE, r=0.02), hit(0.5, 0.95, 0.4, 0, 0, 0)], script=S + "tablet", merge=True)


def robe_stand():
    return prop([b(0.46, 0.04, 0.36, 0, 0, 0, WOOD, r=0.014), cyl(0.035, 1.6, 0, 0.03, 0, WOOD), b(0.5, 0.05, 0.05, 0, 1.44, 0, WOOD, r=0.02), sph(0.07, 0.08, 0.07, 0, 1.6, 0, BRONZE, sides=14), hit(0.4, 1.5, 0.3, 0, 0, 0)], script=S + "robe", merge=True)


def altar():
    return prop([b(0.98, 0.1, 0.72, 0, 0, 0, MARBLE, r=0.02, solid=True), s(0.78, 0.78, 0.54, 0, 0.1, 0, MARBLE), b(0.88, 0.07, 0.64, 0, 0.1, 0, MARBLE, r=0.02), b(0.88, 0.07, 0.64, 0, 0.85, 0, MARBLE, r=0.02), s(0.96, 0.08, 0.7, 0, 0.92, 0, MARBLE, r=0.02),
                 *[b(0.13, 0.7, 0.13, x * 0.42, 1.06 - 0.35, 0, MARBLE, turn=[90, 0, 0], shape="cylinder") for x in (-1, 1)], find("bowl_clay", 0, 1.0, 0, 0, 1.8),
                 *[sph(0.05, 0.035, 0.045, 0.06 * math.cos(i * 2.4) * (i % 3) * 0.6, 1.03 + 0.006 * (i % 2), 0.06 * math.sin(i * 2.4) * (i % 3) * 0.6, ["#ff5a1c g1.4", "#2a2320 r1", "#c43c14 g0.8"][i % 3], sides=7) for i in range(12)],
                 b(0.13, 0.06, 0.09, 0.27, 1.0, 0.13, "#8a5a2c r0.5", r=0.008), b(0.11, 0.012, 0.07, 0.27, 1.055, 0.13, "#d9b46a r0.9", r=0.004),
                 tube([[-0.24, 0.03, 0], [-0.13, -0.05, 0], [0, -0.075, 0], [0.13, -0.05, 0], [0.24, 0.03, 0]], 0.028, LEAF, 0, 0.7, 0.285, sides=7), *[b(0.03, 0.09, 0.012, x, 0.62, 0.29, CRIMSON) for x in (-0.25, 0.25)],
                 *[sph(0.032, 0.032, 0.032, -0.18 + i * 0.06, 0.625 + 0.16 * abs(i - 3) ** 1.5 * 0.09, 0.31, "#a83a26 r0.5", sides=8) for i in range(7)]], script=S + "altar", merge=True)


def shrine():
    """A small temple on the kitchen wall, with two veiled gods and the snakes painted behind them."""
    w = 0.86
    parts = [b(w + 0.1, 0.09, 0.36, 0, 1.14, 0.18, MARBLE, r=0.015), b(w, 0.04, 0.3, 0, 1.1, 0.15, MARBLE), *[prism([[-0.05, 0], [0.05, 0], [0.05, 0.16], [-0.05, 0.16]], 0.2, x, 0.95, 0.1, MARBLE) for x in (-0.32, 0.32)],
             *[lathe([[0.034, 0], [0.026, 0.03], [0.024, 0.5], [0.034, 0.54], [0.036, 0.56]], x, 1.23, 0.3, STUCCO, sides=12) for x in (-0.39, 0.39)], b(w + 0.04, 0.07, 0.34, 0, 1.79, 0.17, STUCCO, r=0.01), prism([[-w / 2 - 0.05, 0], [w / 2 + 0.05, 0], [0, 0.24]], 0.33, 0, 1.86, 0.17, CLAY), prism([[-w / 2 + 0.09, 0], [w / 2 - 0.09, 0], [0, 0.15]], 0.02, 0, 1.885, 0.345, "#7e2b20 r0.8"),
             *[b(0.14, 0.05, 0.14, x, 1.23, 0.12, MARBLE, r=0.01) for x in (-0.2, 0.2)]]
    return prop(parts, models=[{"scene": f"res://art/models/rome_{f}/rome_{f}.glb", "at": [x, 1.28, 0.12], "scale": 0.24} for f, x in (("standing", -0.2), ("orator", 0.2))], script=S + "shrine", merge=True)


def hearth():
    """A masonry cooking bench with an arch for the wood, a pot on a tripod, and pans."""
    w, h, d = 1.36, 0.78, 0.72
    parts = [s(w, h - 0.06, d, 0, 0, 0, BLOCKS), b(w + 0.05, 0.07, d + 0.05, 0, h - 0.07, 0, CLAY, r=0.012), prism([[-0.24, 0], [0.24, 0], [0.24, 0.3]] + [[0.24 * math.cos(math.pi * i / 10), 0.3 + 0.2 * math.sin(math.pi * i / 10)] for i in range(1, 10)] + [[-0.24, 0.3]], 0.02, 0, 0.02, d / 2 + 0.002, "#120e0c r1"),
             *[b(0.06, 0.42, 0.06, x, 0.06 + y, d / 2 + 0.02 - 0.18, "#6b4a2f r0.95", turn=[90, 0, 0], shape="cylinder", sides=8) for x, y in ((-0.15, -0.15), (-0.06, -0.14), (0.05, -0.15), (0.14, -0.14), (-0.1, -0.07), (0.02, -0.07))],
             *[tube([[0.16 * math.cos(a), 0.2, 0.16 * math.sin(a)], [0.19 * math.cos(a), 0, 0.19 * math.sin(a)]], 0.009, IRON, 0, h, 0) for a in (0.6, 2.7, 4.8)], tube([[0.165 * math.cos(math.tau * i / 16), 0.2, 0.165 * math.sin(math.tau * i / 16)] for i in range(17)], 0.009, IRON, 0, h, 0),
             find("pot_cooking", 0, h + 0.07, 0, 0, 1.5), lathe([[0.114, 0], [0, 0.002]], 0, h + 0.305, 0, "#d3bf92 r0.9", sides=20),
             *[sph(0.055, 0.03, 0.05, 0.05 * math.cos(i * 2.2) * (1 + i % 2), h - 0.004, 0.05 * math.sin(i * 2.2) * (1 + i % 2), ["#ff5a1c g1.3", "#241c18 r1"][i % 2], sides=7) for i in range(9)],
             find("bowl_clay", 0.47, h, 0.1, 0, 1.3), find("jug_round", -0.5, h, -0.16, 210, 0.85), find("mug", -0.44, h, 0.17, 140, 0.75),
             b(1.3, 0.03, 0.04, 0, 1.98, -0.3, WOOD)]
    for i, x in enumerate((-0.5, -0.27, -0.02, 0.26, 0.5)): # Hanging: onions, a strainer, herbs, a jug, figs.
        parts.append(tube([[0, 0, 0], [0, 0.14, 0]], 0.003, STRAW, x, 1.85, -0.28))
        if i in (0, 4):
            parts += [find("fig" if i else "onion", x + 0.02 * (-1 if k % 2 else 1), 1.8 - k * 0.045, -0.28, k * 70, 0.9 if i else 0.7, (0, 28 * (-1 if k % 2 else 1))) for k in range(6 if i else 5)]
        elif i == 2:
            parts += [sph(0.045, 0.045, 0.045, x + 0.018 * (-1 if k % 2 else 1), 1.82 - k * 0.032, -0.28, LEAF2, sides=8) for k in range(7)]
    parts += [find("strainer", -0.27, 1.68, -0.28, 0, 1.0, (0, -90)), find("jug_bronze", 0.26, 1.67, -0.28, 40, 0.65)]
    return prop(parts + [hit(w, h, d, 0, 0, 0)], script=S + "pot", merge=True)


def cage():
    w, h, d = 0.76, 0.6, 0.64
    parts = [b(w, 0.05, d, 0, 0.03, 0, WOOD), b(w, 0.04, 0.04, 0, 0.58, d / 2 - 0.02, WOOD), b(w, 0.04, 0.04, 0, 0.58, -d / 2 + 0.02, WOOD), b(w - 0.03, 0.03, d - 0.03, 0, 0.075, 0, STRAW), b(w - 0.06, 0.5, d - 0.08, 0, 0.09, -0.02, "#0f0c0a r1")]
    parts += [b(0.012, 0.54, 0.012, -w / 2 + 0.02 + i * (w - 0.04) / 14, 0.06, z, STRAW) for i in range(15) for z in (-d / 2 + 0.02, d / 2 - 0.02)] + [b(0.012, 0.54, 0.012, x, 0.06, -d / 2 + 0.02 + i * (d - 0.04) / 11, STRAW) for i in range(12) for x in (-w / 2 + 0.02, w / 2 - 0.02)]
    parts += [b(0.09, 0.014, 0.03, x, 0.012, z, "#e9e2d0 r0.9", turn=[8, y, 20], shape="sphere", sides=6) for x, z, y in ((-0.3, 0.42, 20), (0.33, 0.4, 80), (0.1, 0.47, 140))] # Feathers
    parts += [find("basket", 0.6, 0, 0.1, 0, 0.8), b(0.29, 0.02, 0.21, 0.6, 0.055, 0.1, "#d3b05c r0.8", r=0.008), hit(w, h, d, 0, 0, 0)]
    return prop(parts, script=S + "chickens", merge=True)


def oval(wide, high, count=28, closed=False):
    """An ellipse standing on y=0."""
    return [[wide * math.cos(math.tau * i / count), high + high * math.sin(math.tau * i / count)] for i in range(count + int(closed))]


def ox():
    """A clay ox on a table, hollow, with a door in its side."""
    c = "#a5613c r0.85"
    parts = [s(1.0, 0.05, 0.84, 0, 0.75, 0.11, WOOD, r=0.012), *[b(0.06, 0.75, 0.06, x, 0, z, WOOD) for x in (-0.43, 0.43) for z in (-0.24, 0.46)], b(0.86, 0.05, 0.04, 0, 0.2, 0, WOOD),
             sph(0.62, 0.34, 0.27, 0, 0.8 + 0.055, -0.005, c, sides=26), sph(0.24, 0.26, 0.22, -0.2, 0.86, -0.005, c, sides=18), sph(0.2, 0.2, 0.18, 0.2, 0.87, -0.005, c, sides=16),
             b(0.21, 0.14, 0.13, -0.38, 0.98, 0, c, turn=[0, 0, 28], r=0.055), sph(0.09, 0.09, 0.1, -0.47, 0.94, 0, c, sides=12), sph(0.13, 0.13, 0.14, -0.31, 1.04, 0, c, sides=14),
             *[tube([[0, 0, 0], [-0.01, 0.03, m * 0.07], [-0.03, 0.09, m * 0.1]], 0.012, "#e6dcc4 r0.5", -0.33, 1.14, m * 0.03) for m in (-1, 1)], *[sph(0.05, 0.03, 0.09, -0.29, 1.12, m * 0.1, c, sides=8) for m in (-1, 1)],
             *[lathe([[0.05, 0], [0.04, 0.02], [0.034, 0.08], [0.055, 0.16]], x, 0.8, z, c, sides=12) for x in (-0.19, 0.19) for z in (-0.075, 0.075)], tube([[0, 0.13, 0], [0.05, 0.1, 0], [0.055, 0.0, 0]], 0.009, c, 0.29, 0.92, 0),
             # The flank is cut in an oval: a dark hollow inside a rolled edge that swells out of the belly.
             prism(oval(0.185, 0.115), 0.012, 0, 0.83, 0.14, "#3a1d12 r0.95"),
             *[tube([[x * wide, 0.945 + (y - 0.115) * wide - 0.83, 0] for x, y in oval(0.19, 0.115, closed=True)], thick, c, 0, 0.83, z) for wide, z, thick in ((1.04, 0.112, 0.022), (1.03, 0.142, 0.019), (1.01, 0.172, 0.014))],
             tube([[0.0, 0.0, 0], [-0.05, 0.05, 0], [-0.1, 0.11, 0]], 0.062, c, -0.24, 0.94, 0),
             # Eyes, nostrils and a mouth, hooves, the dewlap's folds, and the painted harness of an offering.
             *[sph(0.022, 0.022, 0.022, -0.4, 1.085, m * 0.058, "#e6dcc4 r0.5", sides=8) for m in (-1, 1)], *[sph(0.012, 0.012, 0.012, -0.408, 1.09, m * 0.066, "#1c1208 r0.3", sides=8) for m in (-1, 1)],
             *[sph(0.018, 0.012, 0.012, -0.508, 0.99, m * 0.022, "#3a1d12 r0.95", sides=8) for m in (-1, 1)], tube([[-0.492, 0.965, -0.04], [-0.515, 0.962, 0], [-0.492, 0.965, 0.04]], 0.004, "#3a1d12 r0.95"),
             *[cyl(0.078, 0.028, x, 0.8, z, "#4a2a18 r0.6") for x in (-0.19, 0.19) for z in (-0.075, 0.075)],
             *[tube([[x, 0.93, 0], [x - 0.02, 0.9, 0.06], [x - 0.025, 0.845, 0.03]], 0.006, "#7a4228 r0.9") for x in (-0.29, -0.26, -0.23)],
             tube([[-0.13, 1.135, -0.02], [-0.14, 1.1, 0.09], [-0.14, 1.0, 0.135], [-0.13, 0.9, 0.11]], 0.012, "#7e2b20 r0.8"), *[sph(0.022, 0.022, 0.022, -0.14, y, z, "#e6dcc4 r0.5", sides=8) for y, z in ((1.1, 0.102), (1.05, 0.135), (0.98, 0.146))],
             find("bowl_clay", 0, 0.8, 0.35, 0, 2.0), hit(1.0, 0.8, 0.84, 0, 0, 0.11), hit(0.7, 0.35, 0.24, 0, 0.8, -0.02)]
    return prop(parts, script=S + "beast", merge=True)


def staff():
    """The augur's crooked staff, stood in a stone."""
    curl = [[0, 0, 0], [0, 1.2, 0], [0.01, 1.42, 0], [0.09, 1.56, 0], [0.2, 1.54, 0], [0.23, 1.43, 0], [0.16, 1.36, 0], [0.11, 1.41, 0], [0.13, 1.46, 0]]
    return prop([lathe([[0, 0], [0.17, 0], [0.18, 0.05], [0.12, 0.16], [0.05, 0.2], [0, 0.2]], 0, 0, 0, MARBLE, sides=18), tube(bent(curl), 0.016, WOOD, 0, 0.1, 0), b(0.05, 0.05, 0.05, 0, 1.15, 0, BRONZE, r=0.02), hit(0.24, 0.9, 0.24, 0, 0, 0)], script=S + "birds", merge=True)


def board():
    return prop([b(1.0, 0.72, 0.03, 0, 1.0, 0.012, "#e2d3ab r0.9"), *[b(1.08, 0.05, 0.05, 0, y, 0.02, WOOD) for y in (0.97, 1.7)], *[b(0.05, 0.78, 0.05, x, 0.97, 0.02, WOOD) for x in (-0.52, 0.52)], b(0.86, 0.004, 0.006, 0, 1.57, 0.03, "#5b2119 r0.8")], script=S + "omens", merge=True)


def krater():
    """The table for mixing wine: a wide red bowl, wine and water in jugs and a pot of honey."""
    parts = [s(1.34, 0.05, 0.62, 0, 0.72, 0, WOOD, r=0.012), *[b(0.07, 0.72, 0.5, x, 0, 0, WOOD, r=0.015) for x in (-0.54, 0.54)], b(1.05, 0.07, 0.04, 0, 0.3, 0, WOOD),
             find("bowl_red", 0, 0.77, 0, 0, 2.9), find("jug_clay", -0.47, 0.77, -0.08, 160, 1.2), find("jug_bronze", 0.46, 0.77, -0.1, 150),
             find("pot_cooking", 0.35, 0.77, 0.16, 60, 0.55), cyl(0.082, 0.004, 0.35, 0.853, 0.16, "#d9a94e r0.3"), tube([[0, 0, 0], [0.03, 0.17, 0.01]], 0.006, WOOD, 0.35, 0.83, 0.16), hit(1.34, 0.76, 0.62, 0, 0, 0)]
    return prop(parts, script=S + "krater", merge=True)


def supper():
    """What the guests share. The script lays the bread, the figs and the olives out."""
    parts = [lathe([[0, 0], [0.47, 0], [0.48, 0.015], [0.47, 0.03], [0, 0.03]], 0, 0.69, 0, MARBLE, sides=36), lathe([[0.2, 0], [0.22, 0.03], [0.07, 0.09], [0.05, 0.35], [0.09, 0.6], [0.2, 0.67], [0, 0.67]], 0, 0, 0, BRONZE, sides=20),
             b(0.27, 0.004, 0.27, -0.21, 0.72, 0.1, "#e9dfc6 r0.95", turn=[0, 14, 0]), find("bowl_clay", 0.21, 0.72, 0.15, 0, 1.2), find("bowl_red", 0.02, 0.72, 0.33, 0, 0.75),
             find("bowl_red", 0.02, 0.72, -0.2, 0, 1.5), *heap(["pomegranate", "apple_red", "pear_ripe", "apple_gold"], 5, 0.02, 0.76, -0.2, 0.18, 0.18, 4, 0.9), hit(0.8, 0.72, 0.8, 0, 0, 0)]
    return prop(parts, script=S + "supper", merge=True)


def clock():
    """A clock, in Rome, with a bell on top."""
    parts = [cyl(0.52, 0.07, 0, 0.25 - 0.035, 0.05, WOOD, turn=[90, 0, 0]), cyl(0.44, 0.01, 0, 0.25 - 0.005, 0.087, "#e9dfc6 r0.8", turn=[90, 0, 0]), b(0.34, 0.3, 0.09, 0, -0.12, 0.045, WOOD, r=0.012), prism([[-0.2, 0], [0.2, 0], [0, 0.13]], 0.1, 0, 0.5, 0.05, WOOD),
             lathe([[0.075, 0], [0.07, 0.015], [0.052, 0.06], [0.03, 0.09], [0, 0.1]], 0, 0.64, 0.1, BRONZE, sides=20), tube([[0, 0, 0], [0, 0.04, -0.03], [0, 0.0, -0.09]], 0.01, IRON, 0, 0.735, 0.1), cyl(0.03, 0.006, 0, 0.247, 0.095, BRONZE, turn=[90, 0, 0]),
             *[tube([[0, 0, 0], [0, 0.42, 0]], 0.003, IRON, x, -0.52, 0.06) for x in (-0.08, 0.08)], cyl(0.055, 0.13, -0.08, -0.6, 0.06, IRON), cyl(0.055, 0.13, 0.08, -0.44, 0.06, IRON)]
    return prop(parts, script=S + "clock", merge=True)


def map_frame():
    return prop([*[b(2.52, 0.07, 0.05, 0, y, 0.02, WOOD, r=0.01) for y in (0.95, 2.58)], *[b(0.07, 1.7, 0.05, x, 0.95, 0.02, WOOD, r=0.01) for x in (-1.225, 1.225)], b(2.4, 1.6, 0.016, 0, 1.0, 0.008, DARKWOOD)], script=S + "map", merge=True)


def calendar():
    return prop([b(1.58, 1.08, 0.04, 0, 1.06, 0.022, WOOD, r=0.008), b(1.5, 0.05, 0.07, 0, 0.99, 0.035, WOOD, r=0.01)], script=S + "calendar", merge=True)


def seal():
    wax = "#8a1a16 r0.4"
    parts = [b(0.3, 0.012, 0.2, 0.15, 0, 0, "#5a1d15 r0.8", r=0.004), tube([[0.012, 0.0125, -0.088], [0.288, 0.0125, -0.088], [0.288, 0.0125, 0.088], [0.012, 0.0125, 0.088], [0.012, 0.0125, -0.088]], 0.0022, GOLD, sides=5),
             lathe([[0, 0], [0.035, 0], [0.04, 0.012], [0.012, 0.02], [0.012, 0.03], [0, 0.03]], -0.13, 0, 0.02, BRONZE, sides=14), cyl(0.022, 0.09, -0.13, 0.03, 0.02, wax), sph(0.028, 0.016, 0.028, -0.13, 0.112, 0.02, "#5a0f0c r0.3", sides=10),
             b(0.024, 0.09, 0.024, -0.05, 0.0, 0.05, wax, turn=[0, 0, 84]), lathe([[0.014, 0], [0.016, 0.02], [0.01, 0.03], [0.014, 0.07], [0.018, 0.08], [0, 0.085]], -0.05, 0, -0.04, GOLD, sides=14)]
    parts += [sph(w, 0.007, w * 0.9, x, 0, z, wax, sides=10) for x, z, w in ((-0.02, 0.066, 0.03), (-0.045, 0.078, 0.016), (-0.008, 0.088, 0.01))]
    # A letter rolled, tied and sealed, and Caesar's ring beside it.
    parts += [cyl(0.034, 0.17, 0.17, 0.012 - 0.068, -0.025, "#e4d6ae r0.95", turn=[0, 0, 90]), cyl(0.037, 0.018, 0.17, 0.012 + 0.008, -0.025, "#a31d18 r0.8", turn=[0, 0, 90])]
    parts += [cyl(0.026, 0.007, 0.17, 0.046, -0.025, wax), sph(0.012, 0.005, 0.012, 0.17, 0.052, -0.025, "#5a0f0c r0.3", sides=8)]
    parts += [tube([[0.205 + 0.014 * math.cos(math.tau * i / 14), 0.0155, 0.045 + 0.014 * math.sin(math.tau * i / 14)] for i in range(15)], 0.0032, GOLD, sides=6), cyl(0.014, 0.007, 0.219, 0.013, 0.045, GOLD)]
    return prop(parts, script=S + "seal", merge=True)


def nightstand():
    return prop([s(0.42, 0.04, 0.36, 0, 0.52, 0, MARBLE, r=0.01), *[tube(bent([[0, 0.52, 0], [x * 0.03, 0.3, z * 0.03], [x * 0.01, 0.12, z * 0.01], [x * 0.06, 0, z * 0.05]]), 0.013, BRONZE, x * 0.14, 0, z * 0.11) for x in (-1, 1) for z in (-1, 1)], hit(0.4, 0.55, 0.34, 0, 0, 0)], merge=True)


def chest():
    return prop([s(1.0, 0.42, 0.46, 0, 0.06, 0, WOOD), b(1.06, 0.07, 0.52, 0, 0.48, 0, WOOD, r=0.02), b(1.04, 0.06, 0.5, 0, 0, 0, DARKWOOD), *[b(0.05, 0.42, 0.48, x, 0.06, 0, BRONZE) for x in (-0.36, 0.36)], *[b(0.36, 0.2, 0.012, x * 0.0, 0.16, 0.232, "#7e2b20 r0.8") for x in (1,)], *[q for i in range(2) for q in made("fold_linen_thick", 0.01 - 0.2 * (1 - 2 * i), 0.55, 0, 3 - 5 * i, 0.98, kit="hospital_clothes")]], merge=True, seats=[{"at": [0, 0.62, 0], "size": [0.8, 0.12, 0.45]}])


def sideboard():
    """Jugs and bowls on a marble shelf."""
    parts = [s(1.3, 0.05, 0.36, 0, 0.84, 0, MARBLE, r=0.012), *[s(0.09, 0.84, 0.3, x, 0, 0, MARBLE, r=0.02) for x in (-0.5, 0.5)]]
    row = (("flask", -0.53, 20), ("jug_bronze", -0.35, 200), ("cup_tall", -0.17, 15), ("jug_spouted", 0.05, 160), ("bowl_red", 0.28, 0), ("mug", 0.42, 220), ("jug_round", 0.54, 130))
    parts += [find(name, x, 0.89, 0.025 * (-1) ** i, yaw, 0.85) for i, (name, x, yaw) in enumerate(row)]
    return prop(parts, merge=True)


def sacks():
    """Onions in a basket and a jar of oil, for the kitchen."""
    return prop([find("basket", -0.03, 0, 0.0, 90), *heap(["onion"], 18, -0.03, 0.03, 0.0, 0.27, 0.36, 7), find("jar_eared", 0.33, 0, 0.02, 25, 1.15), hit(0.76, 0.3, 0.42, 0.13, 0, 0.0)], merge=True)


_pool, _pool_seats = pool()
PROPS = {
    "rome_caesar_picture": prop([], script=S + "picture"),
    "rome_caesar_hanging": prop([], script=S + "hanging"),
    "rome_caesar_pool": prop(_pool, script=S + "rain", merge=True, seats=_pool_seats),
    "rome_caesar_door": prop([], script=S + "door"),
    "rome_caesar_couch_long": couch(2.45), "rome_caesar_couch_short": couch(2.3), "rome_caesar_pillow": pillow(),
    "rome_caesar_rack": rack(), "rome_caesar_desk": desk(), "rome_caesar_chair": curule(), "rome_caesar_laurel": laurel(), "rome_caesar_laurel_tall": laurel(1.5),
    "rome_caesar_strongbox": strongbox(), "rome_caesar_fountain": fountain(), "rome_caesar_bed": bed(), "rome_caesar_tablet": lectern(), "rome_caesar_robe": robe_stand(),
    "rome_caesar_altar": altar(), "rome_caesar_shrine": shrine(), "rome_caesar_hearth": hearth(), "rome_caesar_chickens": cage(), "rome_caesar_ox": ox(), "rome_caesar_staff": staff(), "rome_caesar_omens": board(),
    "rome_caesar_krater": krater(), "rome_caesar_supper": supper(), **{f"rome_caesar_guest_{pose}": prop([], models=[{"scene": f"res://art/models/rome_caesar_guest_{pose}/rome_caesar_guest_{pose}.glb", "at": [0, 0, 0.02], "scale": 0.92}], script=S + "guest") for pose in ("resting", "listening")}, "rome_caesar_clock": clock(), "rome_caesar_map": map_frame(), "rome_caesar_calendar": calendar(),
    "rome_caesar_seal": seal(), "rome_caesar_slip": prop([], script=S + "slip"), "rome_caesar_nightstand": nightstand(), "rome_caesar_chest": chest(), "rome_caesar_sideboard": sideboard(), "rome_caesar_sacks": sacks(),
    # Caesar, looking out of the window.
    "rome_caesar_ear": prop([*plinth(0.42, 1.15, 0.42), hit(0.3, 0.55, 0.26, 0, 1.15, 0)], models=[model("marble_bust_01", y=1.15)], script=S + "ear"),
}


def place():
    props, lights = [], []

    def put(id, kind, x, z, yaw=0, y=None, **st):
        props.append({**P("caesar_" + id, kind if kind in ("document",) or kind.startswith("rome_") else "rome_caesar_" + kind, x, z, yaw, y, **st), "storey": N})

    def kind(name, made):
        PROPS.setdefault("rome_caesar_" + name, made)
        return name

    def way(id, x, z, yaw, w, h, t=0.2):
        put("frame_" + id, kind(f"frame_{round(w * 10)}_{round(h * 10)}_{round(t * 10)}", frame(w, h, t)), x, z, yaw)

    def trim(id, x, z, yaw, w, y=3.0):
        put("cornice_" + id, kind(f"cornice_{round(w * 100)}", cornice(w)), x, z, yaw, y)

    def picture(id, name, x, z, yaw, w, h=3.0, **st):
        put("fresco_" + id, "picture", x, z, yaw, picture=name, width=rn(w), height=h, **st)

    def light(id, x, z, y=2.3, e=1.0, r=6.0, c=FIRE):
        lights.append(glow("caesar_" + id, x, z, y, e, r, c, N))

    rooms = [room("caesar_atrium", [8, 3.9, 20, 15], MOSAIC, LIME), room("caesar_hall", [8, -6.5, 12.6, 3.9], MOSAIC, LIME), room("caesar_study", [12.6, -1.3, 20, 3.9], SLABS, LIME),
             room("caesar_dining", [12.6, -6.5, 20, -1.3], MOSAIC, LIME), room("caesar_bedroom", [13.4, -15, 20, -6.5], MOSAIC, LIME), room("caesar_court", [8, -15, 13.4, -6.5], PAVING, SKY)]
    walls = [wall("caesar_wall_study", [12.6, 3.9], [20, 3.9], RED, [gap("opening", 3.9, 3.6, 2.9)]),
             wall("caesar_wall_hall", [12.6, -6.5], [12.6, 3.9], OCHRE, [gap("dining", 2.6, 1.3, 2.3), gap("study", 8.9, 1.1, 2.3)]),
             wall("caesar_wall_between", [12.6, -1.3], [20, -1.3], RED), wall("caesar_wall_north", [8, -6.5], [20, -6.5], OCHRE, [gap("court", 3.0, 2.6, 2.9)]),
             wall("caesar_wall_bedroom", [13.4, -15], [13.4, -6.5], LIME, [gap("door", 6.8, 1.1, 2.3)])]
    walls = [{**q, "height": CEILING} for q in walls]
    way("study", 16.5, 3.9, 0, 3.6, 2.9)
    way("dining", 12.6, -3.9, 90, 1.3, 2.3)
    way("study_side", 12.6, 2.4, 90, 1.1, 2.3)
    way("court", 11.0, -6.5, 0, 2.6, 2.9)
    way("bedroom", 13.4, -8.2, 90, 1.1, 2.3)
    way("forum", 8, 3.0, 90, 2.2, 2.9)
    way("door", 8, 11.5, 90, 2.2, 2.9)
    way("capitol", 8, -8.4, 90, 2.2, 2.9)

    # The atrium
    put("pool", "pool", 14.6, 9.4)
    for i, (x, z) in enumerate(((12.72, 7.52), (16.48, 7.52), (12.72, 11.28), (16.48, 11.28))):
        put(f"column_{i}", "rome_column_painted", x, z)
    put("door", "door", 8, 11.5, 90)
    picture("dog", "dog", 9.75, 11.5, -90, 2.1, 2.1, lying=True)
    picture("wheel", "rosette", 16.5, 5.75, 0, 2.3, 2.3, lying=True)
    picture("stage", "stage", 8.1, 7.7, 90, 2.9)
    picture("stage_side", "panel_black", 8.1, 5.48, 90, 1.5)
    trim("stage", 8.1, 6.95, 90, 4.45)
    put("bust", "ear", 18.7, 13.45, 90)
    put("strongbox", "strongbox", 13.42, 4.36)
    put("veiled_1", "rome_bust", 11.4, 14.4, 180)
    put("veiled_2", "rome_bust", 16.6, 14.4, 180)
    put("bench", "rome_bench", 14.0, 14.3, 180)
    put("clock", "clock", 19.84, 9.1, -90, 1.72)
    put("laurel_1", "laurel", 19.4, 6.5)
    put("laurel_2", "laurel_tall", 19.4, 11.7)
    put("laurel_3", "laurel", 8.6, 14.4)
    put("laurel_4", "laurel_tall", 12.1, 4.45)
    put("amphora_1", "rome_amphora", 19.35, 4.35)
    put("amphora_2", "rome_amphora", 18.95, 4.3)
    put("atrium_stand", "rome_lamp_stand", 19.3, 14.3)
    put("atrium_stand_2", "rome_lamp_stand", 14.35, 4.4)
    for i, x in enumerate((14.78, 18.22)):
        put(f"curtain_{i}", "hanging", x, 3.72, wide=0.62, tall=2.88)
    put("slip_1", "slip", 10.1, 12.2, 35, 0.008, number=1)
    put("slip_4", "slip", 15.55, 10.35, -25, 0.262, number=4, lead=True)
    light("pool", 14.6, 9.4, 2.9, 0.7, 6, DUSK)
    light("atrium_west", 10.4, 8.6, 2.5, 0.9)
    light("atrium_south", 17.8, 13.2, 2.2, 0.9)
    light("atrium_door", 9.9, 13.0, 2.4, 0.8, 5)
    light("atrium_study", 16.5, 5.4, 2.6, 0.8, 5)

    # The hall beside the stairs
    for i, (name, z) in enumerate((("panel_ochre", -2.3), ("panel_red", -0.75), ("panel_ochre", 0.8))):
        picture(f"hall_{i}", name, 12.5, z, -90, 1.5)
    trim("hall", 12.5, -0.75, -90, 4.7)
    props.append(torch("caesar_hall_torch", 12.49, -5.2, -90, storey=N))
    props.append(torch("caesar_hall_torch_2", 12.49, 3.45, -90, storey=N))
    light("hall", 11.7, -5.0, 2.4, 0.9)
    light("hall_south", 11.5, 2.6, 2.5, 0.8, 5)

    # The study
    put("desk", "desk", 16.5, 1.15, 180)
    put("chair", "chair", 16.5, 0.05, 180)
    put("map", "map", 16.4, -1.2, 0)
    put("calendar", "calendar", 12.7, 0.3, 90)
    put("rack_1", "rack", 13.55, -1.0)
    put("rack_2", "rack", 19.2, -1.0)
    put("rack_3", "rack", 19.65, 1.3, -90)
    put("seal", "seal", 15.72, 1.05, 180, 0.76)
    put("today", "document", 17.05, 0.95, 190, 0.762, text="rome_caesar/today")
    put("ciphers", "document", 17.3, 1.35, 172, 0.762, text="rome_caesar/ciphers")
    put("desk_lamp", "rome_oil_lamp", 16.08, 1.42, 200, 0.76)
    put("study_stand", "rome_lamp_stand", 14.45, -0.85)
    put("study_stool", "rome_stool", 18.6, 2.9, 30)
    put("study_amphora", "rome_amphora", 13.0, 3.45)
    light("study", 15.4, 1.0, 2.3, 1.0)
    light("study_east", 18.6, 0.8, 2.2, 0.8, 5)

    # The dining room
    guests = [("north", 17.2, -5.72, 0, "couch_long", [(-0.78, "Brutus", "weak", "Brutus thanks you."), (0, "Casca", "strong", "Casca empties the cup and holds it out for more."), (0.78, "Trebonius", "honey", "Trebonius thanks you for the honey.")]),
              ("east", 19.12, -3.9, -90, "couch_short", [(-0.76, "Antony", "strong", "Antony thanks you."), (0.76, "Publius", "weak", "Publius thanks you.")]),
              ("south", 17.2, -2.08, 180, "couch_long", [(-0.78, "Ligarius", "honey", "Ligarius says that he feels better this morning."), (0, "Metellus", "even", "Metellus thanks you."), (0.78, "Cinna", "even", "Cinna thanks you.")])]
    for side, cx, cz, yaw, made, row in guests:
        put("couch_" + side, made, cx, cz, yaw)
        c, sn = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        at = lambda x, z: (cx + x * c + z * sn, cz - x * sn + z * c)
        for i, (x, who, likes, pleased) in enumerate(row):
            gx, gz = at(x, 0.445)
            put("guest_" + who.lower(), "guest_" + ("listening" if (i + len(side)) % 2 else "resting"), gx, gz, yaw, 0.57, who=who, likes=likes, pleased=pleased)
            px, pz = at(x + 0.09, 0.43)
            put("pillow_" + who.lower(), "pillow", px, pz, yaw, 0.555)
            if who == "Ligarius":
                sx, sz = at(x - 0.38, 0.58)
                put("slip_3", "slip", sx, sz, yaw + 84, 0.572, number=3)
    put("supper", "supper", 17.1, -3.9, -90)
    picture("sea", "sea", 14.5, -3.9, -90, 2.2, 2.2, lying=True)
    put("krater", "krater", 14.0, -5.98)
    put("sideboard", "sideboard", 14.1, -1.62, 180)
    put("guest_list", "document", 14.1, -1.41, 180, 1.55, text="rome_caesar/guests", standing=True, fixed=True)
    for i, (x, z, yaw, name) in enumerate(((13.55, -6.4, 0, "panel_black"), (15.05, -6.4, 0, "panel_red"), (16.55, -6.4, 0, "panel_black"), (18.05, -6.4, 0, "panel_red"), (15.6, -1.4, 180, "panel_red"), (17.1, -1.4, 180, "panel_black"), (18.6, -1.4, 180, "panel_red"))):
        picture(f"dining_{i}", name, x, z, yaw, 1.5)
    trim("dining_north", 16.25, -6.4, 0, 7.0)
    trim("dining_south", 16.25, -1.4, 180, 7.0)
    put("dining_stand", "rome_lamp_stand", 15.25, -5.95)
    put("dining_stand_2", "rome_lamp_stand", 15.45, -1.8)
    light("dining", 15.3, -4.9, 2.3, 0.9)
    light("dining_east", 17.6, -3.4, 2.5, 0.9)

    # The bedroom, painted as a garden
    put("bed", "bed", 17.3, -7.62, 180)
    put("fountain", "fountain", 16.7, -13.5)
    put("tablet", "tablet", 15.1, -9.5)
    put("robe", "robe", 14.75, -6.82, 180)
    picture("garden_west", "garden", 13.5, -11.85, 90, 6.0, dreams=True)
    picture("garden_north", "garden", 16.68, -14.85, 0, 6.34, dreams=True, across=1.057)
    picture("garden_south", "garden", 17.6, -6.6, 180, 4.5, dreams=True, **{"from": 0.3}, across=0.75)
    trim("garden_west", 13.5, -11.85, 90, 6.0)
    trim("garden_north", 16.68, -14.85, 0, 6.34)
    trim("garden_south", 17.6, -6.6, 180, 4.5)
    put("nightstand_1", "nightstand", 16.2, -6.72, 180)
    put("nightstand_2", "nightstand", 18.4, -6.72, 180)
    put("bed_lamp", "rome_oil_lamp", 18.42, -6.7, 150, 0.56)
    put("bed_lamp_2", "rome_oil_lamp", 16.3, -6.62, 200, 0.56)
    put("bed_note", "document", 16.16, -6.78, 180, 0.563, text="rome_caesar/calpurnia")
    put("chest", "chest", 19.5, -9.1, -90)
    put("bill", "document", 15.45, -12.95, 20, 0.004, text="rome_caesar/statue")
    light("bedroom", 15.4, -8.6, 2.3, 0.8, 5)
    light("bedroom_north", 16.7, -12.0, 2.6, 0.7, 5)

    # The kitchen court
    put("altar", "altar", 10.6, -12.1)
    put("shrine", "shrine", 10.5, -14.85)
    picture("shrine", "shrine", 10.5, -14.85, 0, 1.5, 1.5, **{})
    props[-1]["y"] = 1.0
    put("hearth", "hearth", 12.55, -14.42)
    put("chickens", "chickens", 8.55, -11.3, 90)
    put("ox", "ox", 8.5, -13.3, 90)
    put("staff", "staff", 12.55, -10.1)
    put("omens", "omens", 13.29, -11.9, -90)
    put("augurs", "document", 13.29, -10.75, -90, 1.5, text="rome_caesar/augurs", standing=True, fixed=True)
    put("kitchen_rules", "document", 13.29, -13.2, -90, 1.55, text="rome_caesar/kitchen", standing=True, fixed=True)
    put("slip_2", "slip", 10.68, -14.69, 80, 1.232, number=2)
    put("sacks", "sacks", 8.6, -14.45, 90)
    put("court_amphora", "rome_amphora", 9.3, -14.5)
    put("court_amphora_2", "rome_amphora", 11.55, -14.55)
    put("court_laurel", "laurel", 8.6, -10.05)
    put("court_bench", "rome_bench", 9.0, -6.95, 180)
    props.append(torch("caesar_court_torch", 13.29, -9.2, -90, storey=N))
    light("court", 10.8, -11.4, 2.5, 1.0)
    light("court_hearth", 12.3, -13.4, 1.6, 0.8, 4.5)
    light("court_south", 11.8, -8.6, 2.5, 0.8, 5)
    return {"rooms": on(N, *rooms), "walls": on(N, *walls), "props": props, "lights": lights}


def shot(name, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "level": 32, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


def using(name, node):
    return shot(name, 0, 0, 0, station=f"Generated/Props/Caesar{node}/Station", use=True)


VIEWS = [
    shot("atrium", 9.2, 13.9, -40, -3), shot("atrium_back", 19.2, 5.2, 130, -4), shot("pool_up", 14.6, 12.6, 0, 22), shot("door", 12.2, 11.5, 90, -6), shot("bust", 17.4, 12.3, -135, -8), shot("strongbox", 13.42, 6.1, 0, -22),
    shot("hall", 11.6, 3.3, 5, 0), shot("study", 16.5, 5.6, 0, -4), shot("study_in", 13.3, 3.2, -50, -8), shot("dining", 13.1, -3.4, -80, -8), shot("dining_couch", 16.3, -3.3, -35, -18), shot("krater", 14.0, -4.6, 0, -18),
    shot("bedroom", 14.0, -7.6, -40, -3), shot("bedroom_back", 18.9, -12.2, 150, -6), shot("robe", 14.9, -8.6, 180, -10), shot("court", 9.0, -7.6, -28, -4), shot("court_west", 11.6, -10.6, 60, -12), shot("court_kitchen", 10.6, -12.95, -30, -8),
    using("bed_awake", "Bed"), using("tablet", "Tablet"), using("cipher", "Desk"), using("calendar", "Calendar"), using("map", "Map"), using("strongbox_near", "Strongbox"), using("ox", "Ox"), using("krater_near", "Krater"), using("birds", "Staff"),
]
