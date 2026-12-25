"""The Lull's bar, at the west end of the hall: everything on it, behind it and round it.

The bar's own numbers run along it. Its +x is north and its +z is east, toward the stage; put() turns them to the
floor's. The north end is the way in for whoever pours. LullBarFront (front.gd) follows the same outline.
"""
import math

from jazz_kit import *

B = "jazz_club/bar/"
X0, Z0 = -17.48, 10.35 # The middle of the bar.
BACK_X = -19.75 # The back bar stands clear of the wall's pilasters.
HALF, FRONT, BEND, WALL_AT = 3.25, 0.3, 1.2, -2.36
STEEL, STEEL_IN = "#b9bdc0 r0.34 m0.75", "#8f9497 r0.3 m1"
NAVY_DARK = "#10162c r0.6"
CORAL_LIT = "#ff9a78 g1.5"

PROPS = {}


# --- Outlines on the plan

def flat(points, low, thick, mat):
    """A slab cut to an outline of [x, z] points, its underside at `low`."""
    zs = [p[1] for p in points]
    near, far = max(zs), min(zs)
    return prism([[p[0], near - p[1]] for p in points], thick, 0, low + thick / 2 - (near - far) / 2, (near + far) / 2, mat, turn=[-90, 0, 0])


def at(line, y):
    return [[p[0], y, p[1]] for p in line]


def along(d, n=16):
    """The line `d` inside the front edge of the top, from the north end round the bend to the wall."""
    line = [[HALF - 0.3, FRONT - d]]
    cx, cz = -HALF + BEND, FRONT - BEND
    line += [[cx + (BEND - d) * math.cos(math.radians(90 + 90 * i / n)), cz + (BEND - d) * math.sin(math.radians(90 + 90 * i / n))] for i in range(n + 1)]
    return line + [[-HALF + d, WALL_AT]]


def round_end(d0, d1):
    """Round the north end, from the bartender's side to the guests'."""
    r, cz = (d1 - d0) / 2, FRONT - (d0 + d1) / 2
    return [[HALF - 0.3 + r * math.cos(math.radians(t)), cz + r * math.sin(math.radians(t))] for t in range(-90, 90, 9)]


def slab(d0, d1):
    return round_end(d0, d1) + along(d0) + along(d1)[::-1]


def spaced(line, step, start=0.0):
    spots, left = [], start
    for (ax, az), (bx, bz) in zip(line, line[1:]):
        long = math.hypot(bx - ax, bz - az)
        while left <= long and long > 0:
            t = left / long
            spots.append((ax + (bx - ax) * t, az + (bz - az) * t))
            left += step
        left -= long
    return spots


def polar(r, a0, a1, n, cx=0, cz=0):
    return [[cx + r * math.sin(math.radians(a0 + (a1 - a0) * i / n)), cz + r * math.cos(math.radians(a0 + (a1 - a0) * i / n))] for i in range(n + 1)]


# --- The bar

def counter():
    out = [flat(slab(0.19, 0.52), 0, 0.12, BLACK), flat(slab(0.12, 0.55), 0.12, 0.915, LACQUER), flat(slab(0, 0.60), 1.035, 0.045, WOOD)]
    out += [tube(at(round_end(0.0, 0.6) + along(0.0), 1.057), 0.021, COPPER_PAINT, sides=10)] # The rounded copper lip.
    # Stepped copper bands over and under the panels, which stand between them.
    for y, d, thick in ((0.118, 0.085, 0.012), (0.978, 0.085, 0.009), (1.0, 0.07, 0.009), (1.022, 0.055, 0.009)):
        out.append(tube(at(round_end(d, 0.6 - d) + along(d), y), thick, COPPER_PAINT, sides=8))
    # The north end cap has no panels: fluted lacquer.
    for x, z in spaced(round_end(0.115, 0.555), 0.062, 0.03):
        out.append(lathe([[0, 0], [0.013, 0], [0.013, 0.8], [0, 0.8]], x, 0.15, z, COPPER_PAINT, sides=7))
    # The rail for feet.
    rail = along(-0.055)
    out += [tube(at(rail, 0.19), 0.022, COPPER_PAINT, sides=12), sph(0.058, 0.058, 0.058, rail[0][0], 0.161, rail[0][1], COPPER_PAINT, sides=12)]
    for (x, z), (ix, iz) in zip(spaced(rail, 0.95, 0.3), spaced(along(0.2), 0.95 * 0.965, 0.3)):
        out.append(tube([[x, 0.19, z], [(x + ix) / 2, 0.195, (z + iz) / 2], [ix, 0.13, iz]], 0.011, COPPER_PAINT, sides=7))
    # The bartender's side: a steel ledge of well bottles, a drainboard, and gaps for the ice and the sink.
    for x0, x1 in ((1.12, 2.62), (-0.02, 0.58), (-1.95, -0.58)):
        w, x = x1 - x0, (x0 + x1) / 2
        out += [s(w, 0.70, 0.26, x, 0.09, -0.425, STEEL, 0.006), b(w, 0.09, 0.22, x, 0, -0.41, BLACK), s(w, 0.022, 0.29, x, 0.79, -0.44, STEEL, 0.008)]
        out += [b(w - 0.06, 0.26, 0.006, x, 0.15 + i * 0.3, -0.558, STEEL_IN, 0.002) for i in range(2)]
    # The speed rail, and the bottles that live in it.
    out += [b(1.44, 0.05, 0.012, 1.87, 0.6, -0.66, STEEL, 0.004), b(1.44, 0.01, 0.1, 1.87, 0.5, -0.61, STEEL, 0.004)] + [b(0.012, 0.15, 0.1, 1.87 + sx * 0.72, 0.5, -0.61, STEEL, 0.003) for sx in (-1, 1)]
    for i in range(14):
        glass = ["#1f3a24 r0.12", "#4a2410 r0.12", "#8fb0b8 r0.1", "#5a3a12 r0.12"][i % 4]
        out += [lathe([[0, 0], [0.036, 0], [0.038, 0.17], [0.015, 0.215], [0.0135, 0.275], [0, 0.275]], 1.21 + i * 0.1015, 0.51, -0.608, glass, sides=14), lathe([[0.0385, 0], [0.0388, 0.002], [0.0388, 0.08], [0.0385, 0.082]], 1.21 + i * 0.1015, 0.555, -0.608, [IVORY, CORAL, NAVY][i % 3], sides=14), cyl(0.012, 0.05, 1.21 + i * 0.1015, 0.785, -0.608, STEEL)]
    for i in range(8): # Glasses drying upside down on a mat, and a pile of folded cloths.
        out.append(lathe([[0.031, 0], [0.033, 0.001], [0.03, 0.09], [0, 0.09]], -1.86 + (i // 2) * 0.09, 0.82, -0.39 - (i % 2) * 0.09, "#cfdcdc r0.08 a0.3", sides=16))
    out.append(b(0.4, 0.008, 0.21, -1.72, 0.812, -0.435, BLACK, 0.003))
    out += [b(0.26, 0.018, 0.18, -0.8, 0.812 + i * 0.019, -0.44, "#e8e0d0 r0.95", 0.007, turn=[0, i * 2 - 3, 0]) for i in range(4)]
    out += [tube([[-1.3, 0.812, -0.44], [-1.3, 0.88, -0.44]], 0.035, "#d9b04a r0.4"), tube([[-1.18, 0.812, -0.42], [-1.18, 0.885, -0.42]], 0.035, "#d9b04a r0.4"), sph(0.07, 0.07, 0.07, -1.3, 0.86, -0.44, "#d9b04a r0.4", sides=12), sph(0.07, 0.07, 0.07, -1.18, 0.865, -0.42, "#d9b04a r0.4", sides=12)]
    # What stops the player.
    long, r = 2 * HALF - BEND, HALF - 0.3
    out += [hit(long - 0.05, 1.08, 0.6, HALF - long / 2 - 0.025, 0, 0), hit(0.6, 1.08, FRONT - BEND - WALL_AT, -HALF + 0.3, 0, (FRONT - BEND + WALL_AT) / 2)]
    for i in range(4):
        a = math.radians(90 + 22.5 * (i + 0.5))
        piece = hit(0.42, 1.08, 0.6, -HALF + BEND + 0.9 * math.cos(a), 0, FRONT - BEND + 0.9 * math.sin(a))
        out.append({**piece, "turn": [0, -22.5 * (i + 0.5), 0]})
    return out


PROPS["jazz_bar_counter"] = prop(counter())
PROPS["jazz_bar_front"] = prop([], script=B + "front")

MAT = [b(1.5, 0.010, 0.17, 0, 0, 0.105, "#17171a r0.85", 0.004), b(1.42, 0.010, 0.13, 0.0, 0, -0.105, "#17171a r0.85", 0.004), b(1.42, 0.16, 0.12, 0, 0.01, -0.225, LACQUER, 0.006), b(1.42, 0.008, 0.008, 0, 0.155, -0.163, COPPER_PAINT)]
PROPS["jazz_bar_mixing"] = prop(MAT, script=B + "mixing")
PROPS["jazz_bar_soda"] = prop([{**q, "material": "#f4efe2 r0.25" if q["material"] == LACQUER else NICKEL if q["material"] == COPPER_PAINT else "#d9cdb6 r0.6"} for q in MAT], script=B + "soda")
PROPS["jazz_bar_spike"] = prop([], script=B + "service")
PROPS["jazz_bar_taps"] = prop([
    b(0.46, 0.018, 0.16, 0, 0, 0.075, STEEL, 0.006), lathe([[0, 0], [0.06, 0], [0.06, 0.012], [0.04, 0.022], [0.034, 0.05], [0.034, 0.25], [0, 0.25]], 0, 0, -0.05, COPPER_PAINT),
    tube([[-0.19, 0.285, -0.05], [0.19, 0.285, -0.05]], 0.043, COPPER_PAINT, sides=20), sph(0.1, 0.1, 0.1, -0.19, 0.235, -0.05, COPPER_PAINT), sph(0.1, 0.1, 0.1, 0.19, 0.235, -0.05, COPPER_PAINT),
    *[tube([[x, 0.285, -0.094], [x, 0.285, -0.0935]], 0.02, BLACK) for x in (-0.12, 0, 0.12)], hit(0.46, 0.33, 0.12, 0, 0, -0.05)] + [b(0.44, 0.003, 0.006, 0, 0.0175, 0.015 + i * 0.017, "#5f6365 r0.4 m1") for i in range(8)], script=B + "taps")

for name in ("trays", "tip_jar", "matches", "olives", "coasters", "dice", "clock", "lever"):
    PROPS[f"jazz_bar_{name}"] = prop([], script=B + name)
PROPS["jazz_bar_lever"] = prop([b(0.15, 0.62, 0.012, 0, -0.14, 0.006, BRASS_PAINT, 0.004), b(0.12, 0.59, 0.006, 0, -0.125, 0.013, BLACK), lathe([[0, 0], [0.034, 0], [0.036, 0.012], [0.024, 0.02], [0, 0.02]], 0, 0.305, 0.055, BRASS_PAINT, sides=16), b(0.03, 0.02, 0.05, 0, 0.295, 0.03, BRASS_PAINT),
    *[cyl(0.012, 0.004, x, y, 0.014, NICKEL, turn=[90, 0, 0]) for x in (-0.048, 0.048) for y in (-0.11, 0.44)]], script=B + "lever")
PROPS["jazz_bar_register"] = prop([hit(0.6, 0.6, 0.42, 0.07, 0, 0.04)], script=B + "register")
PROPS["jazz_bar_phone"] = prop([
    prism([[-0.105, 0], [-0.105, 0.018], [-0.03, 0.105], [0.06, 0.105], [0.085, 0.05], [0.09, 0]], 0.19, 0, 0, 0, BLACK, turn=[0, 90, 0]), b(0.215, 0.014, 0.215, 0, 0, 0.008, BLACK, 0.006), hit(0.2, 0.1, 0.2, 0, 0, 0)], script=B + "phone")

STOOL = [lathe([[0, 0], [0.205, 0], [0.21, 0.01], [0.19, 0.02], [0.16, 0.024], [0.155, 0.034], [0.07, 0.045], [0.035, 0.07], [0.028, 0.12], [0.028, 0.5], [0, 0.5]], 0, 0, 0, COPPER_PAINT, sides=28),
         tube([[0.17 * math.cos(math.tau * i / 24), 0.27, 0.17 * math.sin(math.tau * i / 24)] for i in range(25)], 0.010, COPPER_PAINT)]
STOOL += [tube([[0.02 * math.cos(a), 0.27, 0.02 * math.sin(a)], [0.17 * math.cos(a), 0.27, 0.17 * math.sin(a)]], 0.007, COPPER_PAINT, sides=6) for a in (0, math.tau / 3, math.tau * 2 / 3)]
PROPS["jazz_bar_stool"] = prop(STOOL + [hit(0.34, 0.75, 0.34, 0, 0, 0)], script=B + "stool", seats=[{"at": [0, 0.78, 0], "yaw": 180, "size": [0.42, 1.0, 0.42]}])


# --- The back bar

def back_bar():
    out = [b(5.2, 0.1, 0.40, 0, 0, 0.2, BLACK), s(5.2, 0.76, 0.02, 0, 0.1, 0.012, WOOD), b(5.2, 0.02, 0.43, 0, 0.1, 0.215, WOOD), s(5.3, 0.05, 0.52, 0, 0.87, 0.22, LACQUER, 0.01), tube([[-2.65, 0.895, 0.482], [2.65, 0.895, 0.482]], 0.013, COPPER_PAINT)]
    for x, w in ((-2.55, 0.1), (2.55, 0.1), (-0.85, 0.08), (0.85, 0.08)):
        out.append(s(w, 0.77, 0.45, x, 0.1, 0.225, WOOD))
        out.append(b(0.012, 0.74, 0.008, x, 0.115, 0.452, COPPER_PAINT))
    for x in (-1.7, 1.7):
        out.append(b(1.6, 0.018, 0.40, x, 0.48, 0.21, WOOD))
    out += [b(5.2, 0.012, 0.012, 0, y, 0.402, COPPER_PAINT) for y in (0.03, 0.07)]
    # The mirror behind the counter, pillars, and the head with its steps.
    out += [b(5.2, 1.65, 0.012, 0, 0.92, 0.008, LACQUER), b(5.0, 0.5, 0.004, 0, 0.92, 0.036, "#59606c r0.05 m0.95")]
    for x in (-2.54, -0.85, 0.85, 2.54):
        out += [s(0.13, 1.64, 0.34, x, 0.92, 0.17, LACQUER, 0.006), b(0.17, 0.05, 0.37, x, 0.92, 0.185, COPPER_PAINT, 0.004)]
        out += [b(0.012, 1.5, 0.008, x + dx, 0.98, 0.342, COPPER_PAINT) for dx in (-0.036, 0, 0.036)]
        out += [b(0.05, 0.3 - k * 0.07, 0.012, x + (k - 1) * 0.0, 2.16 + k * 0.035, 0.348 + k * 0.012, CORAL_LIT if k == 2 else COPPER_PAINT) for k in range(3)]
    for y, h, w, deep in ((2.55, 0.08, 5.34, 0.40), (2.63, 0.07, 5.24, 0.44), (2.70, 0.05, 5.1, 0.40)):
        out += [s(w, h, deep, 0, y, deep / 2, LACQUER, 0.006), b(w, 0.01, 0.01, 0, y + 0.004, deep + 0.002, COPPER_PAINT)]
    out.append(b(4.9, 0.006, 0.05, 0, 2.544, 0.33, "#ffc890 g1.2"))
    # Behind the sign, a sunrise.
    for i in range(15):
        a = math.radians(90 + (i - 7) * 11.2)
        far, w = (1.42 if i % 2 else 1.2), 0.036
        out.append(prism([[0.3 * math.cos(a - w), 0.3 * math.sin(a - w)], [far * math.cos(a - w), far * math.sin(a - w)], [far * 1.03 * math.cos(a), far * 1.03 * math.sin(a)], [far * math.cos(a + w), far * math.sin(a + w)], [0.3 * math.cos(a + w), 0.3 * math.sin(a + w)]], 0.014, 0, 2.75, 0.075, COPPER_PAINT if i % 2 else "#8f4a36 r0.35 m0.8"))
    for x in (-1.84, 1.84): # What the sign turns on.
        out += [s(0.045, 0.36, 0.05, x, 2.75, 0.2, COPPER_PAINT, 0.006), sph(0.06, 0.06, 0.06, x, 3.09, 0.2, COPPER_PAINT)]
    # On the counter: shakers, glasses upside down, a bucket, a jar of cherries.
    for i, (x, tall) in enumerate(((0.95, 0.24), (1.09, 0.28), (1.22, 0.21))):
        out += [lathe([[0, 0], [0.036, 0], [0.045, tall * 0.62], [0.044, tall * 0.68], [0.03, tall * 0.84], [0.022, tall * 0.88], [0.023, tall * 0.98], [0.014, tall], [0, tall]], x, 0.92, 0.24 + 0.05 * (i % 2), COPPER_PAINT, sides=26), lathe([[0.0452, 0], [0.0462, 0.002], [0.0452, 0.004]], x, 0.92 + tall * 0.62, 0.24 + 0.05 * (i % 2), BLACK, sides=26)]
    for i in range(18):
        out.append(lathe([[0.043, 0], [0.045, 0.0015], [0.034, 0.034], [0.005, 0.044], [0.0035, 0.115], [0.03, 0.12], [0.03, 0.1225], [0, 0.1235]], 1.45 + (i // 2) * 0.102, 0.921, 0.16 + (i % 2) * 0.11, "#cfe0e0 r0.05 a0.28", sides=18))
    out += [lathe([[0, 0], [0.085, 0], [0.1, 0.05], [0.105, 0.17], [0.11, 0.175], [0.1, 0.178], [0.095, 0.05], [0, 0.02]], -0.35, 0.92, 0.22, COPPER_PAINT, sides=30)]
    out += [lathe([[0, 0], [0.05, 0], [0.052, 0.01], [0.052, 0.13], [0, 0.13]], 0.02, 0.92, 0.2, "#8a1420 r0.15", sides=22), lathe([[0, 0], [0.053, 0], [0.053, 0.022], [0.02, 0.03], [0.02, 0.045], [0, 0.05]], 0.02, 1.05, 0.2, COPPER_PAINT, sides=22)]
    return out


PROPS["jazz_bar_back"] = prop(back_bar(), script=B + "back")

shade = [[0.13, 0], [0.135, 0.004], [0.125, 0.05], [0.085, 0.1], [0.03, 0.13], [0.022, 0.16], [0, 0.17]]
PROPS["jazz_bar_pendant"] = prop([lathe(shade, 0, 0, 0, CORAL_LIT), lathe([[0, 0], [0.126, 0]], 0, 0.004, 0, "#ffe0b4 g1.7"), lathe([[0.129, 0], [0.139, 0.002], [0.139, 0.01], [0.129, 0.012]], 0, -0.002, 0, COPPER_PAINT), lathe([[0, 0], [0.032, 0], [0.034, 0.03], [0.012, 0.06], [0, 0.065]], 0, 0.15, 0, COPPER_PAINT, sides=16),
                                  cyl(0.008, 2.82, 0, 0.21, 0, COPPER_PAINT), lathe([[0, 0.05], [0.055, 0.05], [0.05, 0.02], [0.012, 0], [0, 0]], 0, 2.98, 0, COPPER_PAINT, sides=18)])
PROPS["jazz_bar_picture"] = prop([], script=B + "picture")


# --- The corner by the windows

def tufts(line, y, tall, r, mat):
    out = []
    for x, z in spaced(line, r * 1.95, r):
        out.append(lathe([[0, 0], [r * 0.7, 0.006], [r * 0.97, 0.03], [r, 0.06], [r, tall - 0.06], [r * 0.97, tall - 0.03], [r * 0.7, tall - 0.006], [0, tall]], x, y, z, mat, sides=10))
    return out


def tub_chair():
    out = [flat(polar(0.31, 0, 351, 39, 0, 0.02), 0.14, 0.15, NAVY_DARK), lathe([[0, 0], [0.27, 0], [0.295, 0.02], [0.3, 0.07], [0.282, 0.115], [0.2, 0.137], [0, 0.145]], 0, 0.285, 0.035, VELVET_LOOSE, sides=30), sph(0.022, 0.012, 0.022, 0, 0.424, 0.035, COPPER_PAINT)]
    outer, inner = polar(0.385, 66, 294, 26), polar(0.32, 66, 294, 26)
    out += [flat(outer + inner[::-1], 0.10, 0.52, LACQUER)] + tufts(polar(0.325, 71, 289, 26), 0.27, 0.40, 0.036, VELVET_LOOSE)
    rim = [[0.36 * math.sin(math.radians(a)), 0.645 + 0.1 * max(0, -math.cos(math.radians(a))), 0.36 * math.cos(math.radians(a))] for a in range(62, 299, 8)]
    out += [tube(rim, 0.048, VELVET_LOOSE, sides=14)] + [sph(0.096, 0.096, 0.096, rim[i][0], rim[i][1] - 0.048, rim[i][2], VELVET_LOOSE) for i in (0, -1)]
    out += [tube([[0.33 * math.sin(math.radians(a)), 0.655 + 0.08 * max(0, -math.cos(math.radians(a))), 0.33 * math.cos(math.radians(a))] for a in range(68, 293, 8)], 0.03, VELVET_LOOSE, sides=8)]
    out += [tube([[0.388 * math.sin(math.radians(a)), y, 0.388 * math.cos(math.radians(a))] for a in range(66, 295, 6)], 0.007, COPPER_PAINT, sides=6) for y in (0.115, 0.15, 0.185)]
    out += [lathe([[0, 0], [0.03, 0], [0.036, 0.1], [0, 0.1]], x, 0, z, BLACK, sides=14) for x, z in ((0.21, 0.2), (-0.21, 0.2), (0.21, -0.2), (-0.21, -0.2))]
    return out + [hit(0.7, 0.42, 0.66, 0, 0, 0.02), hit(0.7, 0.74, 0.12, 0, 0, -0.31), hit(0.1, 0.68, 0.5, -0.33, 0, -0.05), hit(0.1, 0.68, 0.5, 0.33, 0, -0.05)]


PROPS["jazz_bar_tub"] = prop(tub_chair(), seats=[{"at": [0, 0.44, 0.02], "size": [0.56, 0.9, 0.6]}])
PROPS["jazz_bar_table"] = prop([lathe([[0, 0], [0.19, 0], [0.2, 0.012], [0.17, 0.024], [0.06, 0.045], [0.03, 0.09], [0.028, 0.47], [0.05, 0.51], [0.1, 0.53], [0, 0.53]], 0, 0, 0, COPPER_PAINT, sides=26), lathe([[0, 0], [0.27, 0], [0.28, 0.008], [0.28, 0.02], [0.272, 0.028], [0, 0.028]], 0, 0.53, 0, LACQUER, sides=40), lathe([[0.279, 0], [0.286, 0.003], [0.286, 0.017], [0.279, 0.02]], 0, 0.534, 0, COPPER_PAINT, sides=40), hit(0.46, 0.555, 0.46, 0, 0, 0)])
PROPS["jazz_bar_lamp"] = prop([lathe([[0, 0], [0.055, 0], [0.058, 0.008], [0.046, 0.016], [0.03, 0.02], [0.012, 0.035], [0.022, 0.07], [0.028, 0.1], [0.02, 0.135], [0.008, 0.15], [0.006, 0.24], [0, 0.24]], 0, 0, 0, COPPER_PAINT, sides=24), *[tube([[0, 0.225, 0], [0.09 * math.cos(a), 0.222, 0.09 * math.sin(a)]], 0.002, COPPER_PAINT, sides=5) for a in (0.5, 2.6, 4.7)]], script=B + "lamp")


# --- Where it goes

def put(id, kind, x, z, turn=0, y=1.08, **k):
    """Something at the bar's own (x, z). `turn` 0 faces the guests, 180 whoever pours."""
    return P("bar_" + id, kind, X0 + z, Z0 - x, (90 + turn) % 360, y or None, **k)


def back(id, kind, x, z, turn=0, y=0.92, **k):
    return P("bar_" + id, kind, BACK_X + z, Z0 - x, (90 + turn) % 360, y or None, **k)


STOOLS = [2.05, 1.3, 0.55, -0.2, -0.95, -1.7]


def place():
    spike = (2.68, -0.13)
    spots = [[rn(spike[0] - x), 0.0, rn(spike[1] - z)] for x, z in ((0.0, 0.15), (-0.95, 0.15))]
    props = [
        put("counter", "jazz_bar_counter", 0, 0, y=0), put("front", "jazz_bar_front", 0, 0, y=0), back("back", "jazz_bar_back", 0, 0, y=0),
        put("mixing", "jazz_bar_mixing", 1.72, -0.02, 180), put("soda", "jazz_bar_soda", 1.72, -0.02, 180), put("taps", "jazz_bar_taps", 0.42, 0.02, 180), put("spike", "jazz_bar_spike", *spike, 180, bar_places=spots),
        put("trays", "jazz_bar_trays", 2.98, 0.0), put("ice_well", "bowling_bar_ice_well", 0.85, -0.44, 180, y=0), put("sink", "bowling_bar_sink", -0.3, -0.44, 180, y=0),
        put("tip_jar", "jazz_bar_tip_jar", 0.84, 0.11), put("matches", "jazz_bar_matches", -0.42, 0.06), put("olives", "jazz_bar_olives", -1.3, 0.06), put("coasters", "jazz_bar_coasters", -1.62, 0.12), put("nuts", "bowling_nut_bowl", -1.92, 0.05),
        put("rag", "bowling_bar_rag", -1.28, -0.17, 180), put("dice", "jazz_bar_dice", -2.35, -0.1, -20), put("phone", "jazz_bar_phone", -2.93, -1.5, 0),
        put("recipes", "document", -0.62, -0.17, 176, text="jazz_bar/recipes"), put("menu", "document", -0.68, 0.18, 6, text="jazz_bar/menu"),
        back("register", "jazz_bar_register", -1.05, 0.2), back("siphon_a", "bowling_bar_siphon", -1.62, 0.26), back("siphon_b", "bowling_bar_siphon", -1.82, 0.2, 20), back("siphon_c", "bowling_bar_siphon", -2.02, 0.27, -15), back("clock", "jazz_bar_clock", 0, 0.1, y=3.62),
        P("bar_lever", "jazz_bar_lever", -19.85, 7.6, 90, 1.42), P("bar_rules", "document", -19.84, 7.6, 90, 2.18, text="jazz_bar/house_rules", standing=True),
        P("bar_chair_a", "jazz_bar_tub", -15.35, 13.35, 62), P("bar_chair_b", "jazz_bar_tub", -13.75, 13.45, -40), P("bar_table", "jazz_bar_table", -14.6, 13.6), P("bar_lamp", "jazz_bar_lamp", -14.62, 13.68, 20, 0.558), P("bar_table_mats", "jazz_bar_coasters", -14.5, 13.47, 0, 0.558),
    ]
    props += [put(f"stool_{i + 1}", "jazz_bar_stool", x, 0.72, y=0) for i, x in enumerate(STOOLS)] + [put("stool_7", "jazz_bar_stool", -3.0, 0.42, -38, y=0)]
    props += [put(f"pendant_{i + 1}", "jazz_bar_pendant", 2.3 - i * 1.15, 0.0, y=2.16) for i in range(5)]
    for i, (z, y) in enumerate(((6.66, 1.52), (7.15, 1.52), (6.66, 2.25), (7.15, 2.25), (13.35, 1.75), (13.87, 1.75))):
        props.append(P(f"bar_picture_{i + 1}", "jazz_bar_picture", -19.85, z, 90, y, number=i))
    lights = [glow("bar_glow_shelves", BACK_X + 0.75, Z0 - 1.7, 1.75, 0.55, 3.2, "#ffc890", rep=(1, 3, 0, 1.7)), glow("bar_glow_pendants", X0 + 0.1, Z0 - 2.3, 2.05, 0.45, 3.4, "#ffa07a", rep=(1, 5, 0, 1.15)),
              glow("bar_glow_corner", -14.6, 13.6, 1.2, 0.4, 3.0, "#ffa07a"), glow("bar_glow_sign", BACK_X + 0.9, Z0, 3.3, 0.45, 3.5, "#ffb98a"), glow("bar_glow_hook", -19.1, 7.0, 2.6, 0.35, 3.0)]
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "front", "at": [-13.2, 1.67, 8.6], "yaw": 112, "pitch": -5},
    {"name": "along", "at": [-15.4, 1.67, 13.0], "yaw": 48, "pitch": -7},
    {"name": "behind", "at": [-18.7, 1.67, 7.3], "yaw": 186, "pitch": -14},
    {"name": "work", "at": [-18.5, 1.67, 8.63], "yaw": -90, "pitch": -30, "station": "Generated/Props/BarMixing/Station", "use": True},
    {"name": "shelves", "at": [-17.6, 1.67, 10.35], "yaw": 90, "pitch": 4},
    {"name": "stool", "at": [-16.9, 1.4, 11.2], "yaw": 78, "pitch": -14},
    {"name": "hook", "at": [-18.2, 1.67, 7.1], "yaw": 90, "pitch": 0},
]
