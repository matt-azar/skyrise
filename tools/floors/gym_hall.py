"""The hall for gymnastics and climbing on level 19: x -8..8, z -15..-5.

The climbing wall stands against the core, the trampoline and its foam pit at the west
end, the bars and the beam at the east end, and the vault with its run by the windows,
under the track. Scripts are game/props/gym/hall_*.gd.
"""
from gym_kit import *

S = "gym/hall_"
PAD, PAD_WHITE, PAD_INK = "#7fb9e0 r0.4", "#f1ece0 r0.45", "#1c2b4a r0.42"
DEEP_SKY = "#4a93cc r0.42"
WOOD, SUEDE = "#d9b98a r0.45", "#b88f62 r0.85"


def wedge(length, height, width, z0, mat, solid=True):
    """A mat that slopes up toward -Z: its thin end is at z0 + length, its thick end at z0."""
    pts = [[0, 0], [length, 0], [length, 0.012], [0, height]]
    # A prism is cut in x and y, so turn its x toward +Z.
    pts = [[p[0] - length / 2, p[1]] for p in pts]
    return prism(pts, width, 0, 0, z0 + length / 2, mat, turn=[0, -90, 0], solid=False)


def ramp_hit(length, height, width, z0):
    """Something solid to walk up, to go with a wedge."""
    tilt = math.atan2(height, length)
    long = math.hypot(length, height)
    y = height / 2 - 0.05 * math.cos(tilt) - 0.05
    return b(width, 0.1, long, 0, y, z0 + length / 2 - 0.05 * math.sin(tilt), "none", turn=[math.degrees(tilt), 0, 0], solid=True)


def mat(w, d, h=0.05, color=PAD, edge=PAD_WHITE):
    n = max(1, round(d / 1.25))
    parts = [hit(w, h, d, 0, 0, 0)]
    for i in range(n): # Panels that fold together.
        parts.append(b(w - 0.01, h, d / n - 0.012, 0, 0, -d / 2 + d / n * (i + 0.5), color if i % 2 == 0 or n < 3 else edge, r=0.014))
    return prop(parts, merge=True)


def bench():
    parts = [s(1.7, 0.05, 0.3, 0, 0.41, 0, OAK, r=0.018)]
    for x in (-0.62, 0.62):
        parts += [tube([[x, 0.41, -0.11], [x, 0.03, -0.13], [x, 0.015, -0.12], [x, 0.015, 0.12], [x, 0.03, 0.13], [x, 0.41, 0.11]], 0.014, CHROME)]
    parts.append(tube([[-0.62, 0.2, 0], [0.62, 0.2, 0]], 0.01, CHROME))
    return prop(parts, merge=True, seats=[{"at": [x, 0.46, 0], "yaw": 0, "size": [0.8, 0.75, 0.5]} for x in (-0.42, 0.42)])


def trampoline():
    w, d, t = 4.2, 2.8, 0.55 # Outside, and how high the pads are.
    parts = []
    for z in (-1.2, 1.2):
        parts += [s(w, 0.09, 0.36, 0, t - 0.09, z * 1.0167, PAD, r=0.03)]
        parts += [b(w - 0.3, 0.05, 0.06, 0, t - 0.15, z, CHROME)]
        parts += [hit(w, t - 0.1, 0.1, 0, 0, z * 1.1)]
        for x in (-1.95, -0.65, 0.65, 1.95):
            parts += [cyl(0.05, t - 0.1, x, 0, z * 1.1, CHROME), b(0.12, 0.025, 0.12, x, 0, z * 1.1, BLACK, r=0.01)]
        for x in (-1.3, 0, 1.3): # Crossed braces.
            parts += [tube([[x - 0.62, 0.04, z * 1.1], [x + 0.62, 0.42, z * 1.1]], 0.012, CHROME), tube([[x + 0.62, 0.04, z * 1.1], [x - 0.62, 0.42, z * 1.1]], 0.012, CHROME)]
    for x in (-1.92, 1.92):
        parts += [s(0.36, 0.09, 2.08, x, t - 0.09, 0, DEEP_SKY, r=0.03)]
        parts += [hit(0.1, t - 0.1, 2.6, x * 1.04, 0, 0)]
    parts += [b(3.8, 0.012, 2.5, 0, 0, 0, BLACK), hit(3.8, 0.08, 2.4, 0, 0, 0)] # Shadow below, and a stop that catches everybody.
    return prop(parts, script=S + "trampoline", merge=True)


def foam_pit():
    parts = []
    for z in (-1.32, 1.32):
        parts += [s(2.2, 0.55, 0.16, 0, 0, z, PAD, r=0.04)]
        parts += [b(1.9, 0.09, 0.012, 0, 0.23, z * 1.062, PAD_WHITE)]
    parts += [s(0.16, 0.55, 2.52, -1.02, 0, 0, PAD, r=0.04), s(0.05, 0.5, 2.5, 1.07, 0, 0, PAD_INK)]
    parts += [s(2.1, 0.06, 2.6, 0, 0, 0, PAD_INK)]
    # The way out: a slope under the cubes, up to the trampoline.
    a = math.atan2(0.49, 1.15)
    parts += [b(math.hypot(1.15, 0.49), 0.08, 2.5, 0.5, 0.235, 0, PAD_INK, turn=[0, 0, math.degrees(a)], solid=True)]
    return prop(parts, script=S + "foam_pit", merge=True)


def cheese():
    parts = [wedge(1.3, 0.55, 1.5, -0.65, DEEP_SKY), ramp_hit(1.3, 0.55, 1.5, -0.65)]
    for i in range(1, 4):
        z = -0.65 + 1.3 * i / 4
        parts.append(b(1.502, 0.004, 0.012, 0, 0.55 + (0.012 - 0.55) * i / 4 + 0.0, z, PAD_WHITE, turn=[22.5, 0, 0]))
    return prop(parts, merge=True)


def post(x, z, h, mat=CHROME):
    return [cyl(0.055, h, x, 0, z, mat), cyl(0.072, 0.9, x, 0.25, z, PAD), b(0.42, 0.018, 0.3, x, 0, z, STEEL, r=0.006), cyl(0.07, 0.05, x, h - 0.03, z, INK), hit(0.12, min(h, 2.2), 0.12, x, 0, z)]


def wires(x, z, h, sx, reach=0.6):
    out = []
    for dz in (-reach, reach):
        out += [tube([[x, h - 0.12, z], [x + sx * 0.32, 0.03, z + dz]], 0.004, CHROME, sides=6), b(0.07, 0.03, 0.07, x + sx * 0.32, 0, z + dz, STEEL)]
    return out


def high_bar():
    parts = []
    for x in (-1.2, 1.2):
        parts += post(x, 0, 2.66) + wires(x, 0, 2.6, 0.0, 1.05)
    return prop(parts, script=S + "bars", merge=True)


def uneven_bars():
    parts = []
    for x in (-1.2, 1.2):
        parts += post(x, 0.72, 1.76) + post(x, -0.72, 2.56)
        parts += [tube([[x, 0.3, 0.72], [x, 0.3, -0.72]], 0.02, CHROME)]
    return prop(parts, script=S + "bars", merge=True)


def beam():
    parts = [b(0.13, 0.15, 5.0, 0, 1.05, 0, SUEDE, r=0.035), hit(0.13, 0.2, 5.0, 0, 1.0, 0)]
    for z in (-1.7, 1.7):
        parts += [b(0.05, 0.05, 0.05, 0, 1.0, z, CHROME), b(0.12, 0.04, 0.3, 0, 1.012, z, STEEL)]
        for x in (-0.42, 0.42):
            parts += [tube([[0, 1.02, z], [x, 0.03, z + 0.2]], 0.022, CHROME), tube([[0, 1.02, z], [x, 0.03, z - 0.2]], 0.022, CHROME), b(0.08, 0.03, 0.52, x, 0, z, BLACK, r=0.01)]
    for z in (-2.502, 2.502):
        parts.append(b(0.1, 0.1, 0.006, 0, 1.075, z, SKY))
    return prop(parts, script=S + "beam", merge=True)


def pommel_horse():
    parts = [b(1.6, 0.3, 0.36, 0, 0.85, 0, SUEDE, r=0.14), hit(1.6, 1.12, 0.34, 0, 0, 0)]
    parts += [b(1.2, 0.05, 0.2, 0, 0.82, 0, INK, r=0.015)]
    for x in (-0.23, 0.23):
        parts.append(tube([[x, 1.12, -0.13], [x, 1.21, -0.12], [x, 1.262, -0.07], [x, 1.27, 0], [x, 1.262, 0.07], [x, 1.21, 0.12], [x, 1.12, 0.13]], 0.017, WOOD))
        parts.append(b(0.05, 0.02, 0.34, x, 1.143, 0, BLACK))
    for x in (-0.55, 0.55):
        parts += [cyl(0.075, 0.84, x, 0.02, 0, CHROME), tube([[x, 0.05, -0.36], [x, 0.05, 0.36]], 0.026, CHROME), cyl(0.09, 0.03, x, 0, -0.34, BLACK), cyl(0.09, 0.03, x, 0, 0.34, BLACK)]
    parts.append(tube([[-0.55, 0.14, 0], [0.55, 0.14, 0]], 0.02, CHROME))
    return prop(parts, script=S + "pommel", merge=True)


def vault():
    # The long horse stands crosswise, 1.25 m high. The run comes from +Z.
    parts = [b(1.5, 0.32, 0.36, 0, 0.93, 0, SUEDE, r=0.15), hit(1.5, 1.22, 0.36, 0, 0, 0), b(1.1, 0.05, 0.2, 0, 0.9, 0, INK, r=0.015)]
    for x in (-0.5, 0.5):
        parts += [cyl(0.08, 0.92, x, 0.02, 0, CHROME), tube([[x, 0.05, -0.36], [x, 0.05, 0.36]], 0.028, CHROME), cyl(0.09, 0.03, x, 0, -0.34, BLACK), cyl(0.09, 0.03, x, 0, 0.34, BLACK)]
    parts += [b(0.62, 0.03, 1.04, 0, 0, 1.12, WOOD, r=0.01), b(0.62, 0.05, 0.06, 0, 0.025, 1.56, WOOD, r=0.01)]
    # The run: a strip of felt with a white line down each side, and marks to count steps by.
    parts += [b(0.96, 0.012, 7.4, 0, 0, 5.3, DEEP_SKY)]
    for x in (-0.44, 0.44):
        parts.append(b(0.035, 0.003, 7.4, x, 0.0115, 5.3, WHITE))
    for i in range(7):
        parts.append(b(0.5 if i % 2 == 0 else 0.26, 0.003, 0.035, 0, 0.0115, 2.0 + i, WHITE))
    return prop(parts, script=S + "vault", merge=True)


def wall_bars():
    parts = [hit(2.7, 2.5, 0.12, 0, 0, 0.06)]
    for x in (-1.32, -0.44, 0.44, 1.32):
        parts.append(b(0.045, 2.72, 0.13, x, 0, 0.065, WOOD, r=0.01))
    for bay in (-0.88, 0, 0.88):
        for i in range(14):
            y = 0.18 + i * 0.178
            parts.append(tube([[bay - 0.43, y, 0.1], [bay + 0.43, y, 0.1]], 0.016, OAK, sides=8))
        parts.append(tube([[bay - 0.43, 2.66, 0.16], [bay + 0.43, 2.66, 0.16]], 0.018, OAK))
    return prop(parts, script=S + "wall_bars", merge=True)


def chalk_bowl():
    parts = [lathe([[0, 0], [0.2, 0], [0.2, 0.018], [0.03, 0.045], [0.022, 0.1], [0.022, 0.72], [0.05, 0.76], [0, 0.76]], 0, 0, 0, CHROME)]
    parts += [lathe([[0, 0], [0.08, 0], [0.2, 0.05], [0.27, 0.13], [0.278, 0.145], [0.262, 0.145], [0.19, 0.07], [0, 0.05]], 0, 0.75, 0, "#f1ece0 r0.35", sides=32)]
    parts += [hit(0.4, 0.88, 0.4, 0, 0, 0)]
    return prop(parts, script=S + "chalk_bowl", merge=True)


def judge_table():
    parts = [s(1.6, 0.03, 0.7, 0, 0.76, 0, "#f1ece0 r0.4", r=0.012), b(1.62, 0.02, 0.72, 0, 0.742, 0, INK, r=0.008), hit(1.5, 0.74, 0.5, 0, 0, 0)]
    for x in (-0.68, 0.68):
        parts.append(tube([[x, 0.75, -0.28], [x, 0.02, -0.28], [x, 0.015, 0.28], [x, 0.75, 0.28]], 0.016, CHROME))
    parts.append(b(1.36, 0.34, 0.012, 0, 0.4, -0.28, SKY)) # The front, which faces the hall.
    parts.append(b(1.36, 0.05, 0.014, 0, 0.47, -0.28, WHITE))
    return prop(parts, script=S + "judge_table", merge=True)


def chair():
    parts = [b(0.44, 0.045, 0.42, 0, 0.42, 0, PAD, r=0.02), b(0.42, 0.24, 0.035, 0, 0.62, -0.21, PAD, r=0.016, turn=[-8, 0, 0]), hit(0.42, 0.45, 0.4, 0, 0, 0)]
    for x in (-0.2, 0.2):
        parts.append(tube([[x, 0.84, -0.235], [x, 0.44, -0.2], [x, 0.42, 0.18], [x, 0.4, 0.2], [x, 0.02, 0.21], [x, 0.012, 0.19], [x, 0.012, -0.2]], 0.011, CHROME))
    return prop(parts, merge=True, seats=[{"at": [0, 0.47, 0.02], "yaw": 0, "size": [0.5, 0.9, 0.5]}])


def tape_trolley():
    parts = [b(0.62, 0.02, 0.42, 0, 0.8, 0, "#f1ece0 r0.4", r=0.008), b(0.62, 0.02, 0.42, 0, 0.3, 0, "#f1ece0 r0.4", r=0.008), hit(0.6, 0.82, 0.4, 0, 0, 0)]
    for x in (-0.28, 0.28):
        for z in (-0.18, 0.18):
            parts += [cyl(0.02, 0.92 if z < 0 else 0.8, x, 0.06, z, CHROME), sph(0.055, 0.055, 0.03, x, 0, z, BLACK)]
    parts.append(tube([[-0.28, 0.98, -0.18], [0.28, 0.98, -0.18]], 0.01, CHROME))
    # The machine stands up in its case.
    parts += [b(0.5, 0.42, 0.16, 0, 0.82, 0, INK, r=0.02), b(0.46, 0.38, 0.012, 0, 0.84, 0.08, STEEL, r=0.004), b(0.44, 0.09, 0.006, 0, 0.862, 0.086, BLACK, r=0.002)]
    parts += [b(0.28, 0.032, 0.004, 0, 1.186, 0.0855, "#f1ece0 r0.6")] # Title strip, above the reels.
    parts += [b(0.075, 0.05, 0.004, 0.16, 0.882, 0.0925, "#f6eeda r0.5"), b(0.05, 0.034, 0.03, 0, 0.952, 0.09, STEEL, r=0.005)]
    parts += [cyl(0.018, 0.012, -0.05, 0.96, 0.095, CHROME, turn=[90, 0, 0]), cyl(0.018, 0.012, 0.05, 0.96, 0.095, CHROME, turn=[90, 0, 0])]
    # Tapes and a loudspeaker below.
    parts += [b(0.3, 0.36, 0.26, -0.12, 0.32, 0, INK, r=0.015), b(0.27, 0.33, 0.006, -0.12, 0.335, 0.131, "#8a8f94 r0.95")]
    for i, c in enumerate((SKY, ORANGE, WHITE, YELLOW)):
        parts.append(b(0.022, 0.19, 0.19, 0.1 + i * 0.028, 0.32, 0.02, c))
    return prop(parts, script=S + "tape_player", merge=True)


def kit_rack():
    parts = [b(1.5, 0.5, 0.025, 0, 1.42, 0.013, WHITE), b(1.5, 0.06, 0.03, 0, 1.86, 0.015, SKY), hit(1.5, 0.5, 0.05, 0, 1.4, 0.025)]
    parts[0] = b(1.5, 0.98, 0.025, 0, 0.94, 0.013, "#f1ece0 r0.5", r=0.006)
    for i in range(3):
        parts.append(tube([[-0.42 + i * 0.05, 1.835, 0.02], [-0.42 + i * 0.05, 1.835, 0.12 + i * 0.045], [-0.42 + i * 0.05, 1.865, 0.13 + i * 0.045]], 0.009, CHROME))
        parts.append(tube([[0.22 + i * 0.17, 1.7, 0.02], [0.22 + i * 0.17, 1.7, 0.12], [0.22 + i * 0.17, 1.72, 0.125]], 0.007, CHROME))
    return prop(parts, script=S + "kit_rack", merge=True)


def clubs_stand():
    parts = [cyl(0.44, 0.03, 0, 0, 0, INK), cyl(0.04, 0.6, 0, 0.03, 0, CHROME), b(0.56, 0.03, 0.18, 0, 0.6, 0, "#f1ece0 r0.4", r=0.01), hit(0.4, 0.64, 0.3, 0, 0, 0)]
    for x in (-0.16, 0, 0.16):
        parts.append(tube([[x + 0.05 * math.cos(a * math.pi / 6), 0.79, 0.05 * math.sin(a * math.pi / 6)] for a in range(13)], 0.005, CHROME, sides=6))
        parts.append(cyl(0.012, 0.16, x + 0.05, 0.63, 0, CHROME))
    return prop(parts, script=S + "clubs", merge=True)


def harness_rack():
    parts = [b(1.46, 0.14, 0.03, 0, 1.62, 0.015, OAK, r=0.008), b(1.46, 0.02, 0.4, 0, 0.0, 0.2, INK, r=0.006), hit(1.4, 0.03, 0.36, 0, 0, 0.2)]
    for i in range(4):
        x = -0.54 + i * 0.36
        parts.append(tube([[x, 1.66, 0.03], [x, 1.655, 0.1], [x, 1.68, 0.115]], 0.009, CHROME))
    # Chalk bags and climbing shoes along the bottom shelf.
    for i, c in enumerate((SKY, YELLOW, ORANGE)):
        x = -0.6 + i * 0.23
        for side in (-0.045, 0.045):
            parts += [b(0.075, 0.075, 0.23, x + side, 0.02, 0.2, c, r=0.034), b(0.07, 0.05, 0.1, x + side, 0.06, 0.13, c, r=0.024), b(0.078, 0.02, 0.236, x + side, 0.018, 0.2, BLACK, r=0.009)]
    return prop(parts, script=S + "harness_rack", merge=True)


def height_chart():
    parts = [b(0.8, 1.66, 0.012, 0, 0.42, 0.006, "#f4efe2 r0.8", r=0.004), hit(0.8, 1.7, 0.03, 0, 0.4, 0)]
    foot = 0.3048
    for i in range(17 * 1, 82):
        y = i * foot / 12
        if 0.45 < y < 2.04:
            w = 0.13 if i % 12 == 0 else 0.075 if i % 6 == 0 else 0.045
            parts.append(b(w, 0.002, 0.001, 0, y, 0.0122, INK))
    parts.append(b(0.004, 1.58, 0.001, -0.001, 0.45, 0.0122, INK))
    parts += [b(0.8, 0.075, 0.016, 0, 2.02, 0.008, SKY, r=0.004)]
    return prop(parts, script=S + "height_chart", merge=True)


def first_aid():
    parts = [b(0.4, 0.48, 0.01, 0, 1.21, 0.006, "#f6f3ea r0.35")]
    for x in (-0.195, 0.195):
        parts.append(b(0.01, 0.48, 0.13, x, 1.21, 0.065, "#f6f3ea r0.35"))
    for y in (1.21, 1.68):
        parts.append(b(0.4, 0.01, 0.13, 0, y, 0.065, "#f6f3ea r0.35"))
    parts += [b(0.38, 0.008, 0.11, 0, 1.25, 0.06, STEEL), b(0.38, 0.008, 0.11, 0, 1.46, 0.06, STEEL)]
    for i, (c, w) in enumerate((("#3f8f5f r0.4", 0.05), ("#8a4a22 r0.2", 0.045), ("#f1ece0 r0.5", 0.07), ("#7fb9e0 r0.3", 0.05))):
        x = -0.14 + i * 0.09
        parts += [cyl(w, 0.11, x, 1.468, 0.06, c), cyl(w * 0.6, 0.025, x, 1.578, 0.06, "#f1ece0 r0.4")]
    return prop(parts, script=S + "first_aid", merge=True)


def notice_board():
    parts = [b(1.0, 0.62, 0.02, 0, 1.25, 0.01, "#c9a877 r0.95"), b(1.0, 0.09, 0.024, 0, 1.87, 0.012, SKY)]
    for y in (1.235, 1.95):
        parts.append(b(1.05, 0.03, 0.034, 0, y, 0.017, "#f1ece0 r0.4", r=0.006))
    for x in (-0.51, 0.51):
        parts.append(b(0.03, 0.74, 0.034, x, 1.24, 0.017, "#f1ece0 r0.4", r=0.006))
    for x, y in ((-0.3, 1.74), (0.05, 1.77), (0.36, 1.66)):
        parts.append(sph(0.016, 0.016, 0.014, x, y, 0.028, ORANGE))
    return prop(parts, merge=True)


def lamp():
    parts = [cyl(0.02, 0.5, 0, 0.36, 0, CHROME), cyl(0.12, 0.03, 0, 0.84, 0, WHITE), cyl(0.94, 0.03, 0, 0.33, 0, CHROME), cyl(0.9, 0.3, 0, 0.03, 0, "#fff3dc r0.6 g1.6")] + [lathe([[0.45, 0], [0.475, 0], [0.475, 0.035], [0.45, 0.035], [0.45, 0]], 0, 0, 0, CHROME)]
    return prop(parts, merge=True)


wprops("gym_hall", {
    "gym_hall_climbing_wall": prop([hit(8.4, 7.6, 0.16, 0, 0, 0.08)], script=S + "climbing_wall"),
    "gym_hall_climb_mat": mat(8.4, 1.7, 0.07, PAD, DEEP_SKY),
    "gym_hall_trampoline": trampoline(),
    "gym_hall_foam_pit": foam_pit(),
    "gym_hall_cheese": cheese(),
    "gym_hall_side_mat": mat(4.0, 0.8, 0.05, PAD),
    "gym_hall_landing_mat": mat(2.0, 1.4, 0.06, PAD),
    "gym_hall_bar_mat": mat(2.6, 5.2, 0.05, PAD, PAD_WHITE),
    "gym_hall_rings_mat": mat(1.6, 3.4, 0.05, PAD, PAD_WHITE),
    "gym_hall_beam_mat": mat(1.7, 5.4, 0.05, PAD, DEEP_SKY),
    "gym_hall_horse_mat": mat(2.4, 1.5, 0.05, PAD, PAD),
    "gym_hall_rope_mat": mat(1.3, 1.1, 0.05, DEEP_SKY),
    "gym_hall_tumbling": prop(mat(1.5, 6.4, 0.04, PAD, PAD_WHITE)["boxes"], script=S + "tumbling", merge=True),
    "gym_hall_high_bar": high_bar(),
    "gym_hall_uneven_bars": uneven_bars(),
    "gym_hall_rings": prop([b(0.9, 0.08, 0.16, 0, 7.55, 0, INK, r=0.01)], script=S + "rings"),
    "gym_hall_rope": prop([], script=S + "climbing_rope"),
    "gym_hall_beam": beam(),
    "gym_hall_pommel_horse": pommel_horse(),
    "gym_hall_vault": vault(),
    "gym_hall_wall_bars": wall_bars(),
    "gym_hall_chalk_bowl": chalk_bowl(),
    "gym_hall_judge_table": judge_table(),
    "gym_hall_chair": chair(),
    "gym_hall_bench": bench(),
    "gym_hall_tape_player": tape_trolley(),
    "gym_hall_kit_rack": kit_rack(),
    "gym_hall_clubs": clubs_stand(),
    "gym_hall_harness_rack": harness_rack(),
    "gym_hall_height_chart": height_chart(),
    "gym_hall_first_aid": first_aid(),
    "gym_hall_notice_board": notice_board(),
    "gym_hall_lamp": lamp(),
})

LAMPS = [(x, z) for z in (-7.6, -11.6) for x in (-6.3, -1.0, 2.9, 6.4)]
SOUTH, WEST, EAST = -5.1, -7.9, 7.9 # The faces of the walls.
PROPS = up(1,
    P("hall_climbing_wall", "gym_hall_climbing_wall", -3.0, SOUTH, 180),
    P("hall_climb_mat", "gym_hall_climb_mat", -3.0, -6.35, 180),
    P("hall_harness_rack", "gym_hall_harness_rack", 2.15, SOUTH, 180),
    P("hall_wall_bars", "gym_hall_wall_bars", 6.4, SOUTH, 180),
    P("hall_kit_rack", "gym_hall_kit_rack", 4.0, SOUTH, 180),
    # West: the trampoline between its pit and the way up.
    P("hall_foam_pit", "gym_hall_foam_pit", -6.68, -11.2),
    P("hall_trampoline", "gym_hall_trampoline", -3.48, -11.2),
    P("hall_cheese", "gym_hall_cheese", -0.72, -11.2, 90),
    P("hall_side_mat_s", "gym_hall_side_mat", -3.48, -9.36),
    P("hall_side_mat_n", "gym_hall_side_mat", -3.48, -12.95),
    # The middle and the east.
    P("hall_rope_mat", "gym_hall_rope_mat", 0.75, -12.65),
    P("hall_rope", "gym_hall_rope", 0.75, -12.65),
    P("hall_rings_mat", "gym_hall_rings_mat", 1.75, -10.35),
    P("hall_rings", "gym_hall_rings", 1.75, -10.35),
    P("hall_bar_mat", "gym_hall_bar_mat", 5.25, -10.1, -90),
    P("hall_high_bar", "gym_hall_high_bar", 3.85, -10.1, -90),
    P("hall_uneven_bars", "gym_hall_uneven_bars", 6.3, -10.1, -90, high_only=False),
    P("hall_beam_mat", "gym_hall_beam_mat", 4.75, -12.45, -90),
    P("hall_beam", "gym_hall_beam", 4.75, -12.45, -90),
    P("hall_chalk_bowl", "gym_hall_chalk_bowl", 0.55, -8.75),
    P("hall_tumbling", "gym_hall_tumbling", 3.6, -7.75, -90),
    P("hall_horse_mat", "gym_hall_horse_mat", 3.4, -6.12),
    P("hall_pommel_horse", "gym_hall_pommel_horse", 3.4, -6.2),
    P("hall_clubs", "gym_hall_clubs", 7.45, -5.8, -90),
    P("hall_first_aid", "gym_hall_first_aid", EAST, -5.95, -90),
    P("hall_tape_player", "gym_hall_tape_player", 7.66, -8.96, -90),
    P("hall_notice_board", "gym_hall_notice_board", EAST, -11.0, -90),
    P("hall_note_class", "document", EAST - 0.026, -11.3, -90, 1.565, text="gym_hall/class_list", standing=True),
    P("hall_note_climb", "document", EAST - 0.026, -10.95, -90, 1.585, text="gym_hall/wall_rules", standing=True),
    P("hall_note_rings", "document", EAST - 0.026, -10.64, -90, 1.57, text="gym_hall/abel_rings", standing=True),
    P("hall_height_chart", "gym_hall_height_chart", WEST, -9.13, 90),
    P("hall_sheet", "document", 6.55, -13.86, 180, 0.792, text="gym_hall/score_sheet"),
    P("hall_note_bounce", "document", -3.48, -9.7, 0, 0.27, text="gym_hall/bounce_rules", standing=True),
    # Under the track, along the windows.
    P("hall_vault", "gym_hall_vault", -5.0, -13.98, 90),
    P("hall_landing_mat", "gym_hall_landing_mat", -6.85, -13.98, 0),
    P("hall_bench_a", "gym_hall_bench", -1.6, -14.66),
    P("hall_bench_b", "gym_hall_bench", 1.2, -14.66),
    P("hall_judge_table", "gym_hall_judge_table", 6.6, -13.75, 180),
    P("hall_chair_a", "gym_hall_chair", 6.2, -14.4),
    P("hall_chair_b", "gym_hall_chair", 7.0, -14.42, -6),
    *[P(f"hall_lamp_{i}", "gym_hall_lamp", x, z, y=6.88) for i, (x, z) in enumerate(LAMPS)],
)
LIGHTS = up(1,
    *[Lt(f"hall_lamp_{i}", x, z, 6.75, e=2.4, r=9, panel=False) for i, (x, z) in enumerate(LAMPS)],
    *[Lt(f"hall_strip_{i}", x, -14.1, 3.72, (2.4, 0.22), e=1.7, r=6.5) for i, x in enumerate((-5.2, 0, 5.2))],
)


def view(name, x, z, yaw, pitch=-5, y=1.67, level=19):
    return {"name": "gym_hall_" + name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch}


VIEWS = [
    view("c_wide", -7.4, -7.5, -62, 4), view("c_back", 7.4, -7.5, 75, 4), view("c_wall", -2.6, -10.2, 180, 14, 2.4), view("a_trampoline", 0.3, -8.9, 62, -14),
    view("c_bars", 1.2, -7.2, -48, 2), view("c_beam", 1.9, -11.9, -78, -14), view("a_vault", 4.2, -13.9, 90, -10), view("a_south", 4.6, -9.6, 178, -8),
    view("a_judge", 6.4, -11.4, -5, -18), view("d_chart", -6.9, -9.1, 90, -10), view("b_holds", 0.0, -7.4, 160, 12), view("d_above", 3.0, -13.9, 200, -28, level=20),
    view("d_tape", 6.3, -8.7, -95, -14), view("d_board", 7.0, -10.95, -90, -2), view("d_top", -5.9, -7.2, 172, 24, 6.0), view("b_rack", 3.0, -7.3, 188, -10),
]
