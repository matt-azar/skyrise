"""The Spouter-Inn, storeys 2 and 3 of the Moby Dick floor. See docs/moby_dick.md.

Downstairs: `entry` with the painting, the public room behind the old central chimney, with the
bar in the whale's jaw in its far corner, and a cold supper room at the front. Upstairs: Queequeg's room
(`bedroom`), Bulkington's, the Grampus's bunk room and a crooked passage. Ids on the floor say
which. Meshes come from tools/assets/moby_inn_models.py and pictures from moby_inn.py.
"""
import math

from moby_kit import *

BRICK, PLASTER = "moby_inn_brick", "moby_inn_plaster" # Older and smokier than the street's
DARK, SOOT, WORN = "#33241a r0.7", "#120e0b r0.95", "#5a402a r0.65"
CANDLE, TIN, GLASS = "#e9dfc4 r0.5", "#5b5d5c r0.5 m0.6", "#27382c r0.12"
PUB = 2.72 # The public room's boards overhead
PROPS = {}


def add(name, *a, **k): PROPS["moby_inn_" + name] = prop(*a, **k)
def I(id, kind, x, z, yaw=0, y=None, **k): return P("inn_" + id, "moby_inn_" + kind, x, z, yaw, y, **k)


# --- The house itself

def beams(x0, z0, x1, z1, y, across, gap, seed, size=(0.21, 0.25), slab=True):
    """Boards overhead on heavy beams, none of them quite square. Relative to the middle."""
    cx, cz, out = (x0 + x1) / 2, (z0 + z1) / 2, []
    if slab:
        out.append(b(x1 - x0, 0.05, z1 - z0, 0, y, 0, TIMBER))
    long, wide = (z1 - z0, x1 - x0) if across == "z" else (x1 - x0, z1 - z0)
    n = max(1, round(wide / gap))
    for k in range(n):
        at = (k + 0.5) / n * wide - wide / 2 + 0.05 * math.sin(k * 2.3 + seed)
        lean, dip = 0.7 * math.sin(k * 1.7 + seed), 0.02 * math.sin(k * 3.1 + seed)
        w, h = size[0] + 0.02 * math.sin(k * 5 + seed), size[1]
        if across == "z":
            out.append(b(w, h, long - 0.02, at, y - h + dip, 0, BEAM, turn=[0, lean, lean * 0.6]))
        else:
            out.append(b(long - 0.02, h, w, 0, y - h + dip, at, BEAM, turn=[lean * 0.6, lean, 0]))
    return out


def ceiling(name, x0, z0, x1, z1, y, across="z", gap=1.5, seed=0, **k):
    add(name, beams(x0, z0, x1, z1, y, across, gap, seed, **k))
    return I(name, name, (x0 + x1) / 2, (z0 + z1) / 2)


add("chimney", [
    s(0.65, 3.9, 1.6, -3.275, 0, 0, BRICK), s(1.3, 3.9, 1.6, -0.4, 0, 0, BRICK), s(1.85, 3.9, 1.6, 2.675, 0, 0, BRICK),
    s(1.9, 2.55, 1.6, -2.0, 1.35, 0, BRICK), s(1.9, 1.35, 0.65, -2.0, 0, 0.475, SOOT),
    s(1.5, 1.75, 1.6, 1.0, 2.15, 0, BRICK),
    prism([[-0.75, 0.42], [-0.75, 0]] + [[-0.75 + 0.75 * (1 - math.cos(math.radians(a))), 0.40 * math.sin(math.radians(a))] for a in range(8, 173, 12)] + [[0.75, 0], [0.75, 0.42]], 1.6, 1.0, 1.75, 0, BRICK),
    b(0.02, 1.3, 0.9, -2.94, 0, -0.35, SOOT), b(0.02, 1.3, 0.9, -1.06, 0, -0.35, SOOT), b(1.9, 0.02, 0.9, -2.0, 1.335, -0.35, SOOT),
    b(2.5, 0.05, 1.0, -2.0, 0, -0.95, "#5a5650 r0.9"), # Hearthstone
    b(2.7, 0.27, 0.16, -2.0, 1.33, -0.83, BEAM), b(2.75, 0.06, 0.32, -2.0, 1.62, -0.90, BEAM), # Mantel
    b(0.12, 0.16, 0.22, -3.1, 1.46, -0.86, BEAM), b(0.12, 0.16, 0.22, -0.9, 1.46, -0.86, BEAM),
    # The supper room's side, which has not been lit since the landlord looked at the price of coal
    b(1.5, 0.10, 0.10, -2.35, 1.12, 0.82, BEAM), b(1.7, 0.05, 0.22, -2.35, 1.22, 0.86, BEAM), b(1.1, 1.0, 0.03, -2.35, 0.06, 0.80, SOOT), b(1.5, 0.05, 0.5, -2.35, 0, 1.0, "#5a5650 r0.9"),
    b(0.12, 1.12, 0.06, -2.98, 0, 0.82, BRICK), b(0.12, 1.12, 0.06, -1.72, 0, 0.82, BRICK),
    *[b(0.02, 0.02, 0.26, -2.70 + i * 0.1, 0.26, 0.95, IRON) for i in range(8)], *[b(0.80, 0.02, 0.02, -2.35, 0.26 + j * 0.09, 1.07, IRON) for j in range(3)],
    *[b(0.03, 0.46, 0.03, -2.35 + e * 0.4, 0.05, 1.07, IRON) for e in (-1, 1)], cyl(0.05, 0.03, -2.75, 0.51, 1.07, IRON), cyl(0.05, 0.03, -1.95, 0.51, 1.07, IRON),
    # A sign of how old it is: bricks set on end over the arch, both ways
    *[b(0.088, 0.22, 0.03, 1.0 + math.sin(math.radians(a)) * 0.89, 1.72 + math.cos(math.radians(a)) * 0.55 - 0.11, e * 0.805, ["#4f3429 r0.95", "#5b3c2f r0.95", "#46302a r0.95"][(a // 7) % 3], turn=[0, 0, -a * 0.8]) for a in range(-70, 71, 7) for e in (-1, 1)],
])

add("wainscot", [ # One meter. The front faces +Z
    b(1.0, 0.94, 0.02, 0, 0.06, 0.01, OAK), b(1.0, 0.12, 0.035, 0, 0, 0.0175, DARK), b(1.0, 0.035, 0.06, 0, 1.0, 0.03, DARK),
    b(1.0, 0.09, 0.03, 0, 0.91, 0.015, DARK), b(1.0, 0.07, 0.03, 0, 0.5, 0.015, DARK), b(0.08, 0.9, 0.03, -0.46, 0.1, 0.015, DARK), b(0.08, 0.9, 0.03, 0.04, 0.1, 0.015, DARK),
    *[b(0.32, h, 0.012, x, y, 0.024, WORN, r=0.005) for x in (-0.21, 0.29) for y, h in ((0.17, 0.28), (0.62, 0.24))],
])
STEP = 4.2 / 5.4


def lining(name, long, high, holes, mat):
    """Boards or plaster over the street's walls, on the side that faces the inn. Each hole is x, width, sill and top."""
    out, at = [], -long / 2
    for x, w, sill, top in sorted(holes):
        a, z = x - w / 2, x + w / 2
        out += [b(a - at, high, 0.02, (a + at) / 2, 0, 0.01, mat), b(w, high - top, 0.02, x, top, 0.01, mat)] + ([b(w, sill, 0.02, x, 0, 0.01, mat)] if sill > 0 else [])
        at = z
    out.append(b(long / 2 - at, high, 0.02, (long / 2 + at) / 2, 0, 0.01, mat))
    add(name, out)


lining("lining_east", 8.7, 2.8, [], BOARD)
lining("lining_front", 11.7, 2.8, [(3.8, 1.60, 0.90, 2.20), (0.4, 1.60, 0.90, 2.20), (-3.4, 1.05, 0, 2.10)], BOARD)
lining("lining_up_front", 11.7, 3.0, [(3.8, 1.10, 0.90, 2.20), (0.4, 1.10, 0.90, 2.20), (-4.4, 0.95, 0, 2.10)], PLASTER)
lining("lining_up_west", 16.0, 3.0, [(z, 0.90, 0.90, 2.20) for z in (4.65, 1.55, -1.55, -4.65)], PLASTER)
lining("lining_up_side", 16.0, 3.0, [], PLASTER)
lining("lining_up_north", 11.7, 3.0, [], PLASTER)
add("lining_up_ceiling", [b(11.7, 0.015, 16.0, 0, 0, 0, PLASTER)])
add("sand", script="moby/inn_sand")
add("stair_side", [ # The origin is at the foot of the stairs, and they climb toward -X
    prism([[-5.4, 0], [0, 0], [0, 0.18], [-5.4, 4.2]], 0.045, 0, 0, 0, BOARD),
    *[hit(0.6, 0.16 + STEP * 0.6 * i, 0.06, -0.3 - 0.6 * i, 0, 0) for i in range(9)],
    s(0.05, 3.9, 1.4, -5.42, 0, -0.68, BOARD),
    *[b(0.09, 0.2 + STEP * d - 0.05, 0.03, -d, 0, 0.035, BEAM) for d in (0.05, 1.4, 2.75, 4.1, 5.35)],
    b(6.84, 0.14, 0.035, -2.7, 2.04, 0.04, BEAM, turn=[0, 0, -math.degrees(math.atan(STEP))]),
])
add("fascia", [b(1.0, 1.42, 0.05, 0, 2.48, 0, BOARD), b(1.0, 0.12, 0.09, 0, 2.44, 0, BEAM)])
add("post", [s(0.19, 2.5, 0.19, 0, 0, 0, BEAM, turn=[0, 6, 0.6]), b(0.27, 0.12, 0.27, 0, 0, 0, BEAM, turn=[0, 6, 0]), b(0.5, 0.12, 0.17, 0, 2.36, 0, BEAM),
             *[b(0.012, 0.05, 0.02, 0.098, 1.0 + 0.09 * i, -0.05 + (i % 3) * 0.04, "#1a110b r1") for i in range(8)]])
add("rug", [b(0.95, 0.014, 0.6, 0, 0, 0, "#5b4a36 r1", r=0.006), *[b(0.95, 0.003, 0.03, 0, 0.0135, -0.25 + i * 0.1, ["#7a5a3a r1", "#3c3428 r1"][i % 2]) for i in range(6)]])

# --- Light

add("lantern", [ # A bulkhead lamp, hung from a beam. The origin is where it hangs from
    b(0.012, 0.26, 0.012, 0, -0.26, 0, IRON), lathe([[0.004, 0.09], [0.035, 0.06], [0.075, 0.035], [0.078, 0.02], [0.05, 0.02]], 0, -0.36, 0, IRON, 12),
    lathe([[0.058, 0], [0.066, 0.05], [0.058, 0.17], [0.04, 0.19]], 0, -0.545, 0, "#c98f4a r0.25 g0.55", 12), lathe([[0, 0], [0.075, 0], [0.08, 0.02], [0.062, 0.045], [0, 0.045]], 0, -0.585, 0, BRASS, 12),
    *[b(0.006, 0.2, 0.006, 0.076 * math.cos(a), -0.55, 0.076 * math.sin(a), IRON) for a in (0.78, 2.36, 3.93, 5.5)], lathe([[0.066, 0], [0.081, 0.004], [0.066, 0.008]], 0, -0.46, 0, IRON, 12),
])
add("sconce", [ # The same on a bracket. The wall is at z = 0
    b(0.09, 0.2, 0.02, 0, -0.1, 0.01, IRON), tube([[0, 0.05, 0.02], [0, 0.10, 0.09], [0, 0.07, 0.15]], 0.007, IRON), b(0.012, 0.09, 0.012, 0, -0.01, 0.15, IRON),
    lathe([[0.004, 0.08], [0.035, 0.05], [0.066, 0.03], [0.066, 0.02], [0.05, 0.02]], 0, -0.06, 0.15, IRON, 12), lathe([[0.05, 0], [0.058, 0.04], [0.05, 0.14], [0.036, 0.16]], 0, -0.21, 0.15, "#c98f4a r0.25 g0.55", 12),
    lathe([[0, 0], [0.064, 0], [0.068, 0.016], [0.054, 0.036], [0, 0.036]], 0, -0.243, 0.15, BRASS, 12),
])

# --- The public room

COUNTER = 3.05
add("bar", [ # Faces +Z. Jonah's side is behind, and the gap at the right end is his way in
    s(COUNTER, 1.02, 0.42, -0.42, 0, -0.06, BOARD), s(COUNTER + 0.14, 0.07, 0.62, -0.42, 1.02, -0.02, TIMBER, r=0.02), b(COUNTER, 0.12, 0.46, -0.42, 0, -0.06, BEAM),
    *[b(0.10, 0.9, 0.03, -0.42 - COUNTER / 2 + 0.05 + i * (COUNTER - 0.1) / 5, 0.12, 0.165, BEAM) for i in range(6)], b(COUNTER, 0.08, 0.03, -0.42, 0.9, 0.165, BEAM),
    tube([[-1.9, 0.2, 0.30], [1.05, 0.2, 0.30]], 0.022, BRASS), *[b(0.03, 0.03, 0.16, x, 0.185, 0.23, BRASS) for x in (-1.8, -0.4, 0.95)],
    b(COUNTER - 0.1, 0.03, 0.30, -0.42, 0.55, -0.40, BOARD), # Jonah's shelf, and what is on it
    *[lathe([[0, 0], [0.05, 0], [0.052, 0.12], [0.02, 0.17], [0.018, 0.21], [0, 0.21]], -1.7 + i * 0.16, 0.58, -0.42, ["#2c3a2a r0.2", "#3d2514 r0.3", "#54585a r0.3"][i % 3], 10) for i in range(6)],
    cyl(0.30, 0.26, 0.55, 0, -0.62, BEAM), lathe([[0, 0], [0.13, 0], [0.16, 0.24], [0.14, 0.24], [0.11, 0.02], [0, 0.02]], 0.55, 0.26, -0.62, OAK, 14),
    hit(0.36, 2.2, 0.36, -2.24, 0, 0), hit(0.36, 2.2, 0.36, 2.24, 0, 0),
], script="moby/inn_bar")


def bottles(wide, seed, high):
    import random
    r, out, x = random.Random(seed), [], -wide / 2 + 0.07
    tones = ["#1f2f22 r0.15", "#3a2413 r0.2", "#5d6664 r0.18", "#2b2118 r0.3", "#54422a r0.35"]
    while x < wide / 2 - 0.05:
        k, m = r.randrange(5), r.choice(tones)
        w = r.uniform(0.034, 0.05)
        shape = {0: [[0, 0], [w, 0], [w, 0.15], [0.014, 0.20], [0.013, 0.26], [0.017, 0.262], [0.017, 0.275], [0, 0.275]],
                 1: [[0, 0], [w * 1.3, 0], [w * 1.45, 0.03], [w * 1.2, 0.10], [0.018, 0.14], [0.017, 0.20], [0.026, 0.21], [0, 0.215]],
                 2: [[0, 0], [w, 0], [w * 1.1, 0.17], [w * 0.5, 0.21], [w * 0.5, 0.225], [0.02, 0.25], [0, 0.26]],
                 3: [[0, 0], [w * 1.2, 0], [w * 1.3, 0.09], [w * 1.0, 0.15], [0.02, 0.17], [0.02, 0.19], [0, 0.19]],
                 4: [[0, 0], [w * 0.95, 0], [w, 0.20], [w * 0.98, 0.21], [0, 0.215]]}[k]
        if k != 4 or r.random() < 0.6:
            out.append(lathe(shape, x, high, r.uniform(-0.03, 0.03), m, 10))
            if r.random() < 0.3:
                out.append(b(w * 1.2, 0.05, 0.004, x, high + 0.05, w * (1.4 if k == 1 else 1.08) + 0.01, PAPER))
        x += w * 2 + r.uniform(0.035, 0.09)
    return out


def shelf(wide, seed):
    out = [b(wide, 2.1, 0.03, 0, 0.6, 0.015, BOARD), hit(wide, 2.7, 0.24, 0, 0, 0.12), s(wide, 0.85, 0.24, 0, 0, 0.12, BOARD)]
    for i, y in enumerate((0.85, 1.25, 1.63, 1.99, 2.33)):
        out += [b(wide, 0.03, 0.23, 0, y, 0.13, BEAM, turn=[0, 0, 0.5 * math.sin(i * 3 + seed)])]
        if i < 4:
            out += [{**q, "at": [q["at"][0], q["at"][1], rn(q["at"][2] + 0.13)]} for q in bottles(wide - 0.1, seed * 10 + i, y + 0.032)]
    return out + [b(0.05, 2.0, 0.24, e * wide / 2, 0.75, 0.12, BEAM) for e in (-1, 1)]


add("bar_shelf", shelf(2.9, 1)); add("bar_shelf_short", shelf(2.1, 2))
add("keg", [lathe([[0, 0], [0.17, 0.0], [0.205, 0.14], [0.215, 0.26], [0.205, 0.38], [0.17, 0.52], [0, 0.52]], 0, 0.14, 0, WORN, 18, turn=[90, 0, 0]), *[lathe([[0.19 + e, 0], [0.197 + e, 0.02], [0.19 + e, 0.04]], 0, 0.39, -0.24 + z, IRON, 18, turn=[90, 0, 0]) for z, e in ((0.06, 0), (0.42, 0.0), (0.17, 0.018), (0.31, 0.018))],
             s(0.5, 0.2, 0.5, 0, 0, 0, OAK), cyl(0.03, 0.09, 0, 0.27, 0.28, BRASS, turn=[90, 0, 0]), b(0.05, 0.05, 0.012, 0, 0.31, 0.33, BRASS)])

add("settle", [ # Faces +Z
    s(1.9, 0.42, 0.44, 0, 0, 0, BOARD), b(1.94, 0.045, 0.50, 0, 0.42, 0.01, WORN, r=0.012), s(1.9, 1.62, 0.05, 0, 0, -0.235, BEAM), b(1.96, 0.09, 0.09, 0, 1.6, -0.22, BEAM),
    s(0.055, 1.25, 0.46, -0.95, 0, 0.0, BEAM), s(0.055, 1.25, 0.46, 0.95, 0, 0.0, BEAM), b(0.07, 0.05, 0.50, -0.95, 0.70, 0.02, WORN, r=0.015), b(0.07, 0.05, 0.50, 0.95, 0.70, 0.02, WORN, r=0.015),
    b(1.9, 0.10, 0.06, 0, 0, 0.21, BEAM),
    *[b(0.20, 1.36, 0.02, -0.84 + i * 0.21, 0.14, -0.268, [WORN, "#5c4029 r0.7", "#654630 r0.7"][i * 2 % 3]) for i in range(9)], *[b(1.92, 0.09, 0.035, 0, y, -0.27, BEAM) for y in (0.10, 0.80)],
], script="moby/inn_settle", seats=[{"at": [x, 0.465, 0.06], "size": [0.85, 1.0, 0.6]} for x in (-0.46, 0.46)])
add("bench_plain", [s(1.6, 0.05, 0.30, 0, 0.42, 0, WORN, r=0.012), *[s(0.05, 0.42, 0.26, x, 0, 0, BEAM, turn=[0, 0, 4 * (1 if x > 0 else -1)]) for x in (-0.66, 0.66)], b(1.3, 0.09, 0.03, 0, 0.30, 0, BEAM)],
    seats=[{"at": [x, 0.47, 0], "size": [0.75, 0.9, 0.42]} for x in (-0.38, 0.38)])
add("bench_plane", [s(1.45, 0.06, 0.32, 0, 0.36, 0, "moby_board"), *[s(0.06, 0.36, 0.28, x, 0, 0, BEAM, turn=[0, 0, 5 * (1 if x > 0 else -1)]) for x in (-0.58, 0.58)]], script="moby/inn_bench")
add("stool", [lathe([[0, 0], [0.165, 0], [0.175, 0.012], [0.175, 0.03], [0.16, 0.042], [0, 0.036]], 0, 0.41, 0, WORN, 16), hit(0.30, 0.44, 0.30, 0, 0, 0),
              *[tube([[0.09 * math.cos(a), 0.42, 0.09 * math.sin(a)], [0.17 * math.cos(a), 0, 0.17 * math.sin(a)]], 0.015, BEAM) for a in (0.5, 2.6, 4.7)]], seats=[{"at": [0, 0.45, 0], "size": [0.42, 0.9, 0.42]}])


def mug(x, y, z, tall=0.12, mat=PEWTER, turn=0):
    c, q = math.cos(turn), math.sin(turn)
    return [lathe([[0, 0], [0.042, 0], [0.043, 0.008], [0.036, 0.018], [0.037, tall], [0.040, tall + 0.004], [0.033, tall], [0.032, 0.02], [0, 0.02]], x, y, z, mat, 14),
            tube([[x + 0.034 * c, y + tall * 0.85, z + 0.034 * q], [x + 0.075 * c, y + tall * 0.75, z + 0.075 * q], [x + 0.072 * c, y + tall * 0.35, z + 0.072 * q], [x + 0.036 * c, y + tall * 0.2, z + 0.036 * q]], 0.005, mat)]


def clay_pipe(x, y, z, a=0.0):
    c, q = math.cos(a), math.sin(a)
    return [tube([[x, y + 0.006, z], [x + 0.10 * c, y + 0.008, z + 0.10 * q], [x + 0.17 * c, y + 0.012, z + 0.17 * q]], 0.0035, "#cfc4aa r0.7", sides=6), lathe([[0, 0], [0.008, 0.002], [0.012, 0.02], [0.011, 0.034], [0.007, 0.034], [0.006, 0.02], [0, 0.02]], x + 0.176 * c, y + 0.002, z + 0.176 * q, "#cfc4aa r0.7", 10)]


def plate(x, y, z, w=0.115, mat=PEWTER): return [lathe([[0, 0], [w * 0.62, 0], [w * 0.7, 0.010], [w, 0.016], [w, 0.019], [w * 0.68, 0.014], [w * 0.6, 0.006], [0, 0.006]], x, y, z, mat, 20)]


T = 0.768 # The table, scaled to sit at
add("crew_table", [hit(0.9, 0.76, 0.9, 0, 0, 0), *mug(0.28, T, 0.12, turn=1), *mug(-0.30, T, 0.20, turn=3), *mug(-0.12, T, -0.33, turn=4.4), *mug(0.12, T, 0.36, turn=0.4), lathe([[0, 0], [0.042, 0], [0.043, 0.008], [0.036, 0.018], [0.037, 0.12], [0.040, 0.124], [0.033, 0.12], [0.032, 0.02], [0, 0.02]], 0.33, T - 0.022, -0.19, PEWTER, 14, turn=[90, 40, 0]),
    *clay_pipe(0.06, T, 0.10, 0.5), *clay_pipe(-0.34, T, -0.10, 2.0), *clay_pipe(0.02, T, -0.16, 5.4), *plate(0.10, T, -0.05, 0.075, "#8d7a56 r0.8"),
    *[sph(0.012, 0.006, 0.012, 0.10 + 0.03 * math.cos(i), T + 0.012, -0.05 + 0.03 * math.sin(i * 1.7), "#4b4138 r1") for i in range(6)], # Ash
    *[lathe([[0, 0], [r, 0], [r * 0.9, 0.0012], [0, 0.0012]], x, T, z, "#2a2018 r0.15", 14) for x, z, r in ((-0.22, 0.02, 0.040), (-0.18, 0.05, 0.022), (0.21, -0.31, 0.055), (0.25, -0.26, 0.035), (0.165, -0.34, 0.018))], # Spilled
], models=[model("round_wooden_table_01", scale=0.76)], script="moby/inn_things", merge=True)

W, D = 4.0, 0.56 # The long low table of curiosities
add("rarities", [
    s(W, 0.05, D, 0, 0.74, 0, BEAM), b(W - 0.1, 0.10, D - 0.06, 0, 0.64, 0, BOARD), *[s(0.09, 0.74, 0.09, x, 0, z, BEAM) for x in (-1.9, -0.65, 0.65, 1.9) for z in (-0.21, 0.21)],
    *[q for k in range(3) for cx in [-1.32 + k * 1.32] for q in (
        b(1.24, 0.012, 0.50, cx, 0.79, 0, "#4a3b30 r1"), *[b(1.26, 0.022, 0.022, cx, y, z, OAK) for y, z in ((0.79, 0.25), (0.79, -0.25), (0.985, 0.25), (1.06, -0.25))],
        *[b(0.022, 0.20 + (0.07 if z < 0 else 0), 0.022, cx + x, 0.79, z, OAK) for x in (-0.62, 0.62) for z in (-0.25, 0.25)], *[b(0.022, 0.022, 0.51, cx + x, 1.022, 0, OAK, turn=[8.5, 0, 0]) for x in (-0.62, 0.62)])],
    *[b(1.22, 0.004, 0.50, -1.32 + k * 1.32, 1.026, 0, "#9fb4b0 r0.08 a0.10", turn=[8.5, 0, 0]) for k in range(3)],
    hit(W, 0.32, D, 0, 0.74, 0),
    *[b(l, 0.002, 0.003, x, y, z, "#d8e6e2 r0.3 a0.5", turn=[8.5, a, 0]) for l, x, y, z, a in ((0.34, -1.5, 1.036, -0.05, 24), (0.2, -1.38, 1.018, 0.07, -40), (0.28, 0.1, 1.030, 0.0, 65), (0.4, 1.4, 1.034, -0.04, -18), (0.18, 1.26, 1.020, 0.06, 50))], # Cracks
], models=[model("lambis_shell", -0.42, 0.80, 0.10, 30), model("lambis_shell", -0.20, 0.80, -0.10, 200, 0.8), model("museum_small_scallop", 0.05, 0.80, -0.08, 0, 0.5), model("museum_off_ammonite", 0.28, 0.80, 0.02, 70), model("museum_off_urchin", 0.45, 0.80, -0.12, 0, 0.8), model("museum_megalodon", 0.42, 0.803, 0.12, 0, 0.8, turn=[-80, 20, 0]), model("museum_off_ecphora", 0.08, 0.80, 0.12, 0),
             model("seadogs_compass", 1.72, 0.80, 0.08, 30, only=["seadogs_compass"]), model("round_spectacles", 0.82, 0.80, 0.05, 160)], script="moby/inn_things", merge=True)

add("clock", [hit(0.6, 2.1, 0.4, 0, 0, 0)], models=[model("vintage_grandfather_clock_01")], script="moby/inn_clock")
add("hearth", [lathe([[0, 0], [0.19, 0], [0.24, 0.10], [0.25, 0.30], [0.235, 0.30], [0.20, 0.02], [0, 0.02]], 1.42, 0, 0.30, "#7a5d3a r0.95", 14), hit(0.42, 0.45, 0.42, 1.42, 0, 0.30),
    *[tube([[1.42 + 0.243 * math.cos(a), 0.05 + 0.045 * i, 0.30 + 0.243 * math.sin(a)] for a in [k * math.pi / 9 for k in range(19)]], 0.007, "#5d4529 r0.95", sides=5) for i in range(6)],
    tube([[-1.18, 0.02, 0.16], [-1.10, 0.95, 0.06]], 0.008, IRON), tube([[-1.32, 0.02, 0.18], [-1.24, 0.9, 0.06]], 0.008, IRON), b(0.09, 0.015, 0.13, -1.33, 0.0, 0.20, IRON, turn=[10, 0, 0]),
    *[lathe([[0, 0], [0.05, 0], [0.045, 0.012], [0.012, 0.03], [0.012, 0.13], [0.02, 0.14], [0.02, 0.15], [0, 0.15]], x, 1.68, 0.14, BRASS, 12) for x in (-1.1, 1.12)], # On the mantel
    b(0.18, 0.24, 0.05, 0.72, 1.68, 0.12, OAK, turn=[-8, 0, 0]), b(0.15, 0.20, 0.01, 0.72, 1.70, 0.142, "#2b2a26 r0.4", turn=[-8, 0, 0]), lathe([[0, 0], [0.07, 0], [0.08, 0.05], [0.05, 0.11], [0.055, 0.13], [0, 0.13]], -0.72, 1.68, 0.14, "#5b3b28 r0.4", 14),
    tube([[0, 1.25, -0.4], [0, 0.98, -0.4]], 0.007, IRON), lathe([[0, 0], [0.11, 0.01], [0.15, 0.08], [0.14, 0.17], [0.155, 0.18], [0.13, 0.18], [0, 0.17]], 0, 0.80, -0.4, IRON, 16), tube([[-0.14, 0.97, -0.4], [-0.10, 1.10, -0.4], [0, 1.15, -0.4], [0.10, 1.10, -0.4], [0.14, 0.97, -0.4]], 0.005, IRON),
], script="moby/inn_hearth")
add("bootjack", [b(0.12, 0.022, 0.40, 0, 0.02, 0, WORN, turn=[-8, 0, 0], r=0.008), b(0.10, 0.05, 0.03, 0, 0, -0.10, WORN), b(0.035, 0.023, 0.12, -0.055, 0.045, -0.23, WORN, turn=[-8, 14, 0]), b(0.035, 0.023, 0.12, 0.055, 0.045, -0.23, WORN, turn=[-8, -14, 0])], script="moby/inn_bootjack")
add("desk", [ # The landlord's, to stand at
    s(0.86, 0.95, 0.46, 0, 0, 0, BOARD), b(0.92, 0.05, 0.54, 0, 0.95, 0, BEAM), b(0.90, 0.03, 0.46, 0, 1.03, 0.0, WORN, turn=[10, 0, 0]), b(0.90, 0.10, 0.02, 0, 1.0, -0.23, BEAM), b(0.02, 0.07, 0.46, -0.44, 0.99, 0, BEAM), b(0.02, 0.07, 0.46, 0.44, 0.99, 0, BEAM), b(0.88, 0.02, 0.03, 0, 1.0, 0.245, BEAM),
    lathe([[0, 0], [0.035, 0], [0.038, 0.03], [0.018, 0.045], [0.018, 0.05], [0, 0.045]], 0.36, 1.09, -0.17, "#20242c r0.25", 12), tube([[0.36, 1.12, -0.17], [0.39, 1.22, -0.19], [0.44, 1.32, -0.22]], 0.003, "#d8d2c0 r0.9", sides=5), b(0.028, 0.12, 0.002, 0.425, 1.21, -0.205, "#d8d2c0 r0.9", turn=[0, 0, -22]),
], script="moby/inn_desk")
add("skittles", [ # The player throws toward -X from the origin. Pins stand at x = -4
    b(5.05, 0.022, 1.06, -2.52, 0, 0, "moby_deck"), s(5.1, 0.12, 0.06, -2.55, 0, 0.56, BEAM), b(5.1, 0.12, 0.06, -2.55, 0, -0.56, BEAM), s(0.12, 0.95, 1.2, -5.10, 0, 0, BEAM),
    *[b(0.03, 0.05, 1.06, -5.03, 0.06 + i * 0.16, 0, ["#5e4a34 r1", "#4e3c2a r1"][i % 2]) for i in range(5)], b(0.03, 0.80, 1.02, -5.02, 0.06, 0, CANVAS), b(0.05, 0.004, 1.06, -0.05, 0.022, 0, "#c9c0a8 r1"),
    b(0.02, 0.004, 0.3, -4.0, 0.022, 0, "#c9c0a8 r1"),
], script="moby/inn_skittles")

# --- The entry

add("painting", script="moby/inn_painting")
add("shutter", [b(0.86, 0.07, 0.10, 0, 1.12, 0.05, BEAM), b(0.86, 0.08, 0.09, 0, 1.90, 0.045, BEAM), b(0.08, 0.72, 0.09, -0.39, 1.18, 0.045, BEAM), b(0.08, 0.72, 0.09, 0.39, 1.18, 0.045, BEAM)], script="moby/inn_shutter")
add("things", script="moby/inn_things")
add("glims", [b(0.62, 0.035, 0.17, 0, 1.06, 0.085, BEAM), b(0.03, 0.14, 0.13, -0.24, 0.93, 0.065, BEAM), b(0.03, 0.14, 0.13, 0.24, 0.93, 0.065, BEAM)], script="moby/inn_glims")
add("sign", [b(0.05, 0.06, 0.92, 0, 0.0, 0.44, IRON), b(0.10, 0.34, 0.03, 0, -0.17, 0.015, IRON), tube([[0, -0.16, 0.03], [0, -0.13, 0.25], [0, 0.0, 0.5]], 0.012, IRON)], script="moby/inn_sign")

# --- The supper room: "It was cold as Iceland—no fire at all"

L = 3.5
add("supper", [
    s(L, 0.055, 0.84, 0, 0.72, 0, WORN, r=0.012), b(L - 0.3, 0.10, 0.05, 0, 0.62, 0.32, BEAM), b(L - 0.3, 0.10, 0.05, 0, 0.62, -0.32, BEAM), *[s(0.10, 0.72, 0.10, x, 0, z, BEAM) for x in (-1.55, 1.55) for z in (-0.30, 0.30)], b(L - 0.5, 0.06, 0.06, 0, 0.12, 0, BEAM),
    *[q for x, z in ((-1.05, 0.26), (-0.25, 0.27), (0.60, 0.26), (-1.05, -0.27), (-0.30, -0.27), (0.62, -0.26)) for q in plate(x, 0.777, z)],
    *[q for x, z in ((-1.05, 0.26), (-0.25, 0.27), (0.60, 0.26), (-1.05, -0.27), (-0.30, -0.27), (0.62, -0.26)) for e in ((1 if z > 0 else -1),) for q in (b(0.012, 0.003, 0.17, x - 0.15 * e, 0.777, z, PEWTER, turn=[0, 4, 0]), b(0.017, 0.003, 0.19, x + 0.15 * e, 0.777, z, "#8c8a84 r0.4 m0.7", turn=[0, -3, 0]))],
    b(0.40, 0.022, 0.25, 0.98, 0.777, 0, OAK, r=0.008), b(0.15, 0.10, 0.11, 0.95, 0.799, 0.02, "#6b4526 r0.9", r=0.03), b(0.07, 0.085, 0.10, 1.09, 0.799, -0.02, "#8a6238 r0.9", r=0.02, turn=[0, 20, 0]), # Bread
    lathe([[0, 0], [0.10, 0], [0.155, 0.06], [0.165, 0.075], [0.15, 0.072], [0.09, 0.012], [0, 0.012]], -0.68, 0.777, 0.02, "#7d6a4a r0.7", 20), *[sph(0.07, 0.055, 0.06, -0.68 + 0.07 * math.cos(i * 2.1) * (i > 0), 0.80 + (0.04 if i > 4 else 0), 0.02 + 0.07 * math.sin(i * 2.1) * (i > 0), "#9b7f52 r0.9", 10) for i in range(7)], # Potatoes
    *[q for x, z in ((0.35, 0.33), (-0.75, -0.36)) for q in clay_pipe(x, 0.777, z, 1.0)],
], script="moby/inn_supper")
add("chair", [ # Queequeg's, "at the head of the table, too, it so chanced"
    s(0.50, 0.04, 0.45, 0, 0.42, 0, WORN, r=0.012), *[s(0.045, 0.42, 0.045, x, 0, z, BEAM) for x in (-0.21, 0.21) for z in (-0.18, 0.18)], *[b(0.045, 0.66, 0.045, x, 0.44, -0.20, BEAM, turn=[-5, 0, 0]) for x in (-0.21, 0.21)],
    *[b(0.42, 0.07, 0.02, 0, y, -0.205 - (y - 0.44) * 0.09, WORN, turn=[-5, 0, 0]) for y in (0.62, 0.80, 0.98)], b(0.05, 0.03, 0.42, -0.24, 0.66, 0.0, WORN, r=0.01), b(0.05, 0.03, 0.42, 0.24, 0.66, 0.0, WORN, r=0.01), b(0.035, 0.22, 0.035, -0.23, 0.45, 0.18, BEAM), b(0.035, 0.22, 0.035, 0.23, 0.45, 0.18, BEAM), hit(0.5, 0.6, 0.06, 0, 0.45, -0.23),
], seats=[{"at": [0, 0.46, 0.02], "size": [0.5, 1.0, 0.5]}])
add("dresser", [ # Plates on a rack
    s(1.5, 0.86, 0.46, 0, 0, 0, BOARD), b(1.56, 0.045, 0.50, 0, 0.86, 0, WORN, r=0.01), b(1.5, 1.05, 0.02, 0, 0.9, -0.21, BOARD), *[b(1.5, 0.025, 0.17, 0, y, -0.13, BEAM) for y in (1.24, 1.60, 1.94)], *[b(0.03, 1.07, 0.2, x, 0.9, -0.13, BEAM) for x in (-0.74, 0.74)],
    *[b(0.70, 0.56, 0.015, x, 0.18, 0.235, OAK) for x in (-0.37, 0.37)], *[sph(0.03, 0.03, 0.03, x, 0.47, 0.25, BRASS, 8) for x in (-0.07, 0.07)],
    *[lathe([[0, 0], [0.07, 0], [0.115, 0.014], [0.115, 0.018], [0, 0.010]], -0.58 + i * 0.29, y + 0.125, -0.155, m, 18, turn=[78, 0, 0]) for y, m in ((1.265, PEWTER), (1.625, "#8f98a0 r0.35")) for i in range(5)],
    *[q for i in range(4) for q in mug(-0.5 + i * 0.16, 0.905, -0.05, 0.10, "#7a6a50 r0.5", 1.3)], lathe([[0, 0], [0.09, 0], [0.13, 0.05], [0.12, 0.17], [0.06, 0.24], [0.065, 0.27], [0, 0.26]], 0.42, 0.905, -0.03, "#5b3b28 r0.35", 18),
])

# --- Upstairs

add("bed", [ # The head is at the origin, and it runs toward +Z
    s(2.34, 1.25, 0.09, 0, 0, 0.045, BEAM), b(2.42, 0.10, 0.14, 0, 1.25, 0.045, BEAM), *[b(0.44, 0.52, 0.02, -0.9 + i * 0.6, 0.62, 0.095, OAK) for i in range(4)], *[b(0.13, 1.5, 0.13, x, 0, 0.05, BEAM, r=0.015) for x in (-1.17, 1.17)], *[sph(0.13, 0.15, 0.13, x, 1.49, 0.05, WORN, 12) for x in (-1.17, 1.17)],
    s(2.34, 0.24, 0.07, 0, 0.12, 2.16, BEAM), *[b(0.12, 0.72, 0.12, x, 0, 2.17, BEAM, r=0.015) for x in (-1.17, 1.17)], s(0.06, 0.2, 2.1, -1.17, 0.14, 1.1, BEAM), s(0.06, 0.2, 2.1, 1.17, 0.14, 1.1, BEAM),
    b(2.12, 0.21, 1.90, 0, 0.32, 1.09, "#8d8468 r1", r=0.05), hit(2.2, 0.5, 2.0, 0, 0.1, 1.1),
], script="moby/inn_bed")
add("sea_chest", [ # "a crazy old sea chest that did double duty as a wash-stand and centre table"
    s(1.0, 0.44, 0.52, 0, 0, 0, BOARD), b(1.06, 0.05, 0.57, 0, 0.44, 0, WORN, r=0.012), b(1.03, 0.07, 0.55, 0, 0, 0, BEAM), *[b(0.05, 0.45, 0.012, x, 0.02, 0.265, IRON) for x in (-0.36, 0.36)], b(0.10, 0.12, 0.012, 0, 0.30, 0.266, IRON), *[tube([[e * 0.505, 0.30, -0.08], [e * 0.56, 0.22, -0.05], [e * 0.56, 0.22, 0.05], [e * 0.505, 0.30, 0.08]], 0.011, ROPE) for e in (-1, 1)],
    lathe([[0, 0], [0.09, 0], [0.12, 0.02], [0.175, 0.085], [0.18, 0.09], [0.165, 0.086], [0.10, 0.022], [0, 0.018]], -0.27, 0.49, -0.04, "#b9b5a4 r0.35", 22), cyl(0.27, 0.004, -0.27, 0.535, -0.04, "#56635f r0.05"),
    b(0.075, 0.028, 0.05, -0.06, 0.49, 0.13, "#a8a184 r0.4", r=0.012, turn=[0, 25, 0]),
], script="moby/inn_wash")
add("fireplace", [ # Queequeg's. The front faces +Z
    s(0.30, 0.82, 0.30, -0.60, 0, 0.15, BRICK), s(0.30, 0.82, 0.30, 0.60, 0, 0.15, BRICK), s(1.5, 2.18, 0.30, 0, 0.82, 0.15, BRICK), b(1.66, 0.05, 0.42, 0, 1.17, 0.19, BEAM), b(1.5, 0.12, 0.05, 0, 0.80, 0.31, BEAM), b(1.5, 0.03, 0.42, 0, 0, 0.45, "#5a5650 r0.9"),
    b(0.90, 0.82, 0.02, 0, 0, 0.015, SOOT), b(0.02, 0.82, 0.28, -0.44, 0, 0.15, SOOT), b(0.02, 0.82, 0.28, 0.44, 0, 0.15, SOOT), hit(0.9, 0.82, 0.02, 0, 0, 0.02),
], script="moby/inn_yojo")
add("grego_chair", PROPS["moby_inn_chair"]["boxes"], script="moby/inn_grego")
add("mirror", script="moby/inn_shave")
add("bag", [hit(0.4, 0.75, 0.4, 0, 0, 0)], script="moby/inn_bag")
add("book", script="moby/inn_book")
add("mat", script="moby/inn_mat")
add("wallet", script="moby/inn_wallet")
add("hat", script="moby/inn_hat")
add("pipe", script="moby/inn_pipe")
add("white", script="moby/inn_white")
add("cot", [ # Not slept in
    hit(0.92, 0.5, 1.95, 0, 0, 1.0), b(0.95, 0.10, 0.06, 0, 0.24, 1.97, BEAM), s(0.95, 0.85, 0.06, 0, 0, 0.03, BOARD), *[b(0.05, 0.12, 1.9, x, 0.22, 1.0, BEAM) for x in (-0.45, 0.45)], *[b(0.07, 0.62 if z > 1 else 0.95, 0.07, x, 0, z, BEAM) for x in (-0.45, 0.45) for z in (0.03, 1.97)],
    b(0.88, 0.16, 1.88, 0, 0.32, 1.0, "#8d8468 r1", r=0.05), b(0.93, 0.05, 1.45, 0, 0.45, 1.22, "#59606a r1", r=0.02), *[b(0.94, 0.052, 0.05, 0, 0.45, z, "#8d8878 r1", r=0.02) for z in (1.72, 1.80)], b(0.62, 0.11, 0.32, 0, 0.47, 0.27, "#b9ae94 r1", r=0.05),
], seats=[{"at": [0, 0.52, 1.1], "size": [0.9, 0.8, 1.6]}])
add("wash_stand", [
    s(0.56, 0.04, 0.42, 0, 0.74, 0, WORN), *[b(0.04, 0.74, 0.04, x, 0, z, BEAM) for x in (-0.25, 0.25) for z in (-0.18, 0.18)], b(0.5, 0.03, 0.36, 0, 0.22, 0, WORN), b(0.56, 0.12, 0.015, 0, 0.78, -0.205, WORN), hit(0.5, 0.7, 0.36, 0, 0, 0),
    lathe([[0, 0], [0.08, 0], [0.11, 0.02], [0.165, 0.09], [0.17, 0.095], [0.155, 0.09], [0.09, 0.022], [0, 0.018]], 0, 0.78, 0.0, "#b9b5a4 r0.35", 22),
], script="moby/inn_wash")
add("bunks", [ # Two, one over the other. The head is at -X
    *[s(2.0, 0.06, 0.84, 0, y, 0, BOARD) for y in (0.34, 1.46)], *[b(2.0, 0.20, 0.04, 0, y, 0.42, BEAM) for y in (0.30, 1.42)], *[s(0.08, 2.1, 0.08, x, 0, z, BEAM) for x in (-1.0, 1.0) for z in (-0.38, 0.40)],
    *[b(1.94, 0.09, 0.76, 0, y, 0, "#8d8468 r1", r=0.035) for y in (0.40, 1.52)], b(1.3, 0.05, 0.78, 0.28, 0.47, 0, "#4c4a3c r1", r=0.02, turn=[0, 2, 0]), b(1.0, 0.09, 0.74, 0.42, 1.59, 0.0, "#5e3a30 r1", r=0.03, turn=[0, -4, 1.5]), *[b(0.42, 0.09, 0.5, -0.72, y, 0.02, "#a59a80 r1", r=0.04, turn=[0, a, 0]) for y, a in ((0.47, 8), (1.59, -6))],
    *[b(0.04, 0.03, 0.40, 1.0, y, 0.0, BEAM) for y in (0.78, 1.14)], *[b(0.30, 0.03, 0.03, 0.80, y, 0.44, BEAM) for y in (0.70, 1.06)], hit(1.9, 0.1, 0.8, 0, 0.0, 0),
], seats=[{"at": [-0.35, 0.50, 0.1], "size": [1.2, 0.72, 0.7]}])
add("chest_lid", [s(0.92, 0.40, 0.03, 0, 0.0, 0.225, BOARD), s(0.92, 0.40, 0.03, 0, 0, -0.225, BOARD), s(0.03, 0.40, 0.45, -0.45, 0, 0, BOARD), s(0.03, 0.40, 0.45, 0.45, 0, 0, BOARD), b(0.90, 0.05, 0.44, 0, 0.02, 0, BEAM), b(0.95, 0.05, 0.49, 0, 0, 0, BEAM),
    b(0.40, 0.10, 0.34, -0.20, 0.07, 0, "#4b2f2a r1", r=0.04), b(0.34, 0.08, 0.30, 0.22, 0.07, 0.02, "#6f6a56 r1", r=0.03), b(0.16, 0.035, 0.11, 0.24, 0.16, 0.05, "#3a2a1e r0.7"), b(0.15, 0.028, 0.105, 0.245, 0.163, 0.052, PAPER), lathe([[0, 0], [0.03, 0], [0.03, 0.10], [0.01, 0.13], [0.01, 0.16], [0, 0.16]], -0.02, 0.10, -0.12, "#1f2f22 r0.2", 10, turn=[0, 0, 80])])
add("press", [ # The linen press. Its doors are the script's
    s(1.10, 0.10, 0.56, 0, 0, 0, BEAM), s(0.04, 1.9, 0.52, -0.53, 0.1, 0, BOARD), s(0.04, 1.9, 0.52, 0.53, 0.1, 0, BOARD), s(1.10, 1.9, 0.03, 0, 0.1, -0.245, BOARD), b(1.18, 0.09, 0.60, 0, 2.0, 0, BEAM), *[b(1.03, 0.025, 0.48, 0, y, 0, WORN) for y in (0.10, 0.55, 0.98, 1.42)],
    *[b(0.40 + 0.02 * math.sin(i * 3), 0.05, 0.36, x, y + 0.028 + 0.052 * i, 0.0, ["#b9ae94 r1", "#c9c0a8 r1", "#a59a80 r1"][(i + k) % 3], r=0.02) for k, (x, y, n) in enumerate(((-0.26, 0.55, 5), (0.26, 0.55, 3), (-0.26, 0.98, 3), (0.26, 0.98, 6), (0.24, 1.42, 4), (-0.24, 0.10, 4))) for i in range(n)],
    b(0.36, 0.07, 0.30, -0.26, 1.445, 0, "#59606a r1", r=0.03), b(0.35, 0.07, 0.30, -0.26, 1.515, 0.01, "#6d2f28 r1", r=0.03), lathe([[0, 0], [0.12, 0], [0.15, 0.03], [0.14, 0.08], [0, 0.10]], 0.26, 0.125, 0, "#8a4f2c r0.35 m0.8", 20),
], script="moby/inn_press")
add("false_door", [b(1.0, 2.05, 0.04, 0, 0, 0.02, WORN), b(0.09, 2.14, 0.06, -0.5, 0, 0.03, BEAM), b(0.09, 2.14, 0.06, 0.5, 0, 0.03, BEAM), b(1.09, 0.10, 0.06, 0, 2.05, 0.03, BEAM), *[b(0.20, 2.02, 0.008, -0.38 + i * 0.253, 0.01, 0.044, OAK) for i in range(4)], *[b(0.86, 0.10, 0.02, 0, y, 0.045, OAK) for y in (0.28, 1.62)],
    b(0.05, 0.14, 0.012, 0.36, 0.95, 0.06, IRON), sph(0.05, 0.05, 0.05, 0.36, 1.06, 0.085, IRON, 10)], script="moby/inn_locked")

TINT = {"wet": "#4b4438", "blue": "#35435a", "green": "#4f6b45", "brown": "#6b4f38", "red": "#8a3f33", "gray": "#8a8a84", "black": "#38332e"}


def T_(model, at, turn=(0, 0, 0), tint=None, scale=1.0, cell=None):
    o = {"model": model, "at": list(at), "turn": list(turn)}
    if tint:
        o["tint"] = TINT.get(tint, tint)
    if scale != 1.0:
        o["scale"] = scale
    if cell is not None:
        o["cell"] = cell
    return o


def stop_(eye, focus, say): return {"eye": list(eye), "focus": list(focus), "say": say}


TROPHIES = [
    T_("spear", (0.05, 2.30, 0), (0, 0, 1.2)), T_("sickle", (-1.0, 1.96, 0), (0, 0, -2)), T_("corkscrew", (-1.42, 1.22, 0), (0, 0, 3)),
    T_("club_carved", (1.28, 2.0, 0), (0, 0, -1.5)), T_("club_teeth", (1.25, 1.66, 0), (0, 0, 2)), T_("lance", (1.14, 1.20, 0)),
]
TROPHY_STOPS = [
    stop_((-0.9, 1.62, 1.9), (-0.9, 1.7, 0), "A handle that sweeps round like the cut a mower makes. Nobody here knows what it was for. The landlord says so, which is to his credit."),
    stop_((-1.4, 1.35, 0.95), (-1.4, 1.22, 0), "“And that harpoon—so like a corkscrew now—was flung in Javan seas, and run away with by a whale.”"),
    stop_((1.25, 1.7, 0.95), (1.25, 1.66, 0), "Shark's teeth, each tied by hand. Seventeen to a side. Somebody was very patient, and very good."),
    stop_((1.45, 1.95, 0.95), (1.45, 1.98, 0), "This one was carved to be looked at. It is polished where a hand would be, so somebody carried it as well."),
    stop_((1.2, 1.35, 1.1), (1.2, 1.25, 0), "“With this once long lance, now wildly elbowed, fifty years ago did Nathan Swain kill fifteen whales between a sunrise and a sunset.” The sixteenth had it by the elbow."),
    stop_((0.7, 1.95, 1.2), (0.7, 2.28, 0), "A spear with a red tuft. A card under it says: BOUGHT, NOT TAKEN. PAID FULL PRICE. HE LAUGHED AT ME. P.C."),
]
CASE = 0.803
RARITIES = [
    *[T_("tooth", (-1.80 + i * 0.165, CASE, -0.08 + 0.06 * (i % 2)), (0, 8 * math.sin(i * 2), 0), cell=c) for i, c in enumerate((0, 2, 1, 3, 4, 5, 7))],
    T_("bone_ship", (1.18, CASE, 0.0), (0, 20, 0)), T_("tooth", (0.70, CASE + 0.022, -0.14), (0, 40, 90), cell=6), T_("harpoon_iron", (0.92, CASE + 0.012, -0.14), (90, 70, 0)),
]
RARITY_STOPS = [
    stop_((-1.68, 1.22, 0.38), (-1.66, 0.87, -0.04), "Skrimshander. The Grampus under all sail, and the same boat about to have a bad afternoon."),
    stop_((-1.35, 1.22, 0.36), (-1.35, 0.87, -0.04), "Sal, as remembered at eleven thousand miles. Beside her, an island. “It is not down in any map; true places never are.”"),
    stop_((-1.02, 1.22, 0.36), (-0.99, 0.87, -0.04), "A house, and what it says under the house. Four voyages, and it was still the smoke he looked for."),
    stop_((-0.79, 1.20, 0.30), (-0.80, 0.87, -0.04), "The sea is cut in, line after line. The whale isn't. He is only where the knife stopped."),
    stop_((0.0, 1.28, 0.42), (0.02, 0.82, 0.0), "“Dusty rarities gathered from this wide world's remotest nooks.” The dust is from here."),
    stop_((1.16, 1.24, 0.42), (1.18, 0.89, 0.0), "A ship made of a whale. It evens nothing up."),
    stop_((1.60, 1.24, 0.36), (1.70, 0.82, 0.06), "A pocket compass. It points at the bar."),
]
CREW_STOPS = [
    stop_((0.30, 1.35, 0.62), (0.15, 0.78, 0.15), "“That's the Grampus's crew. I seed her reported in the offing this morning; a three years' voyage, and a full ship.”"),
    stop_((-0.45, 1.28, 0.45), (-0.25, 0.78, 0.05), "Four mugs, all empty. The bowls of the pipes are still warm. One of the four has drunk nothing and laid his pipe straight."),
    stop_((0.40, 1.2, -0.30), (0.25, 0.78, -0.24), "“Bulkington! Bulkington! where's Bulkington?” They all went out after him, and one mug went over."),
]

FIRE = (-13.6, -6.2)
CREW = (-16.6, -8.7)


def place():
    d, u = WHARF, ALOFT
    walls = on(d,
        wall("inn_entry_west", [-12.7, -4.6], [-12.7, 1.3], BOARD), wall("inn_supper_north", [-20, -4.6], [-15.2, -4.6], BOARD, [door("inn_supper_door", 2.5, 0.95, 2.05)]),
    ) + on(u,
        wall("inn_up_bunks_north", [-20, -12.1], [-9.9, -12.1], PLASTER, [door("inn_up_bunks_door", 5.0, 0.9, 2.0)], height=3.0), wall("inn_up_bunks_south", [-20, -7.3], [-9.9, -7.3], PLASTER, height=3.0),
        wall("inn_up_bunks_east", [-13.6, -12.1], [-13.6, -7.3], PLASTER, height=3.0), wall("inn_up_passage_west", [-9.9, -12.1], [-9.9, -7.3], PLASTER, height=3.0),
        wall("inn_up_rooms_north", [-20, -5.95], [-10.9, -5.95], PLASTER, [door("inn_up_bedroom_door", 3.3, 0.95, 2.0), door("inn_up_bulkington_door", 7.7, 0.9, 2.0)], height=3.0),
        wall("inn_up_bedroom_east", [-15.8, -5.95], [-15.8, 1.3], PLASTER, height=3.0), wall("inn_up_bulkington_east", [-10.9, -5.95], [-10.9, 1.3], PLASTER, height=3.0),
    )
    down = [
        I("chimney", "chimney", -11.6, -5.4),
        ceiling("ceiling_public", -20, -10.6, -8, -6.2, PUB, "z", 1.55, 1), ceiling("ceiling_stairs", -15.6, -13.45, -8, -10.6, PUB, "z", 1.55, 2), ceiling("ceiling_nook", -20, -6.2, -15.2, -4.6, PUB, "z", 1.6, 3),
        ceiling("ceiling_entry", -12.7, -4.6, -8, 1.3, 2.66, "x", 1.15, 4, size=(0.17, 0.18)), ceiling("ceiling_supper", -20, -4.6, -12.7, 1.3, 2.70, "x", 1.25, 5, size=(0.19, 0.21)),
        I("fascia_bar_east", "fascia", -15.6, -12.95, 90, rep=(1, 3, 0, 1.0)), I("fascia_bar_south", "fascia", -19.5, -10.6, 0, rep=(5, 1, 0.975, 0)), I("fascia_stairs", "fascia", -15.1, -13.45, 0, rep=(8, 1, 0.945, 0)),
        I("post_1", "post", -12.35, -10.55), I("post_2", "post", -15.55, -10.65, 90),
        I("stair_side", "stair_side", -9.6, -13.47),
        I("lining_east", "lining_east", -8.10, -10.6, -90), I("lining_front", "lining_front", -14.0, 1.20, 180),
        *[I(f"sand_{i}", "sand", x, z, a, 0.004) for i, (x, z, a) in enumerate(((-10.4, -2.0, 0), (-10.6, -8.6, 40), (-13.4, -9.2, 100), (-16.9, -11.0, 200), (-18.6, -7.2, 300), (-10.3, -11.4, 160)))],
        # The entry
        I("entry_wainscot_west", "wainscot", -12.60, -4.1, 90, rep=(1, 6, 0, 0.98)), I("entry_wainscot_east", "wainscot", -8.10, -4.1, -90, rep=(1, 6, 0, 0.98)),
        I("painting", "painting", -12.555, -1.5, 90), I("shutter", "shutter", -8.10, -3.75, -90),
        I("trophies", "things", -8.10, -1.05, -90, things=TROPHIES, stops=TROPHY_STOPS, look="Look at the weapons", hit=[[4.3, 1.35, 0.12], [0, 1.75, 0.10]]),
        I("glims", "glims", -9.05, -4.58, 0), I("entry_lantern", "lantern", -10.3, -2.6, 0, 2.48), I("entry_lantern_front", "lantern", -9.0, 0.2, 0, 2.48),
        I("entry_mat", "rug", -10.6, 0.65),
        I("entry_boots", "things", -8.45, 0.75, -70, things=[T_("boot", (-0.1, 0, 0), (0, 10, 0)), T_("boot", (0.09, 0, 0.03), (0, -14, 0)), T_("boot", (0.33, 0, -0.03), (0, 5, 0)), T_("boot", (0.52, 0.09, 0.02), (0, 30, 84))]),
        I("sign", "sign", -11.75, 1.36, 0, 3.0),
        # The public room
        I("bar", "bar", -17.65, -12.75, 45), I("bar_shelf_north", "bar_shelf", -18.4, -14.85, 0), I("bar_shelf_west", "bar_shelf_short", -19.85, -13.35, 90), I("bar_keg", "keg", -16.45, -14.72, 0), I("bar_keg_2", "keg", -15.88, -14.74, 0),
        I("bar_lantern", "lantern", -18.0, -13.3, 0, 3.2), I("public_lantern", "lantern", CREW[0], CREW[1], 0, 2.44), I("skittles_lantern", "lantern", -11.6, -12.3, 0, 2.46), I("rarities_lantern", "lantern", -8.75, -9.0, 0, 2.46), I("alley_lantern", "lantern", -14.6, -12.1, 0, 2.46),
        I("hearth", "hearth", FIRE[0], FIRE[1], 180), I("settle", "settle", -11.98, -7.85, -90), I("bootjack", "bootjack", -12.35, -6.65, 160),
        I("bench", "bench_plane", -19.62, -8.75, 90), I("bench_high", "bench_plain", -16.7, -7.55, 180),
        I("crew_table", "crew_table", CREW[0], CREW[1], 0, stops=CREW_STOPS, look="Look over the table", hit=[[0.8, 0.22, 0.8], [0, 0.86, 0]]),
        I("crew_stool_1", "stool", -15.7, -8.9, 0), I("crew_stool_2", "stool", -16.9, -9.65, 0), I("crew_stool_3", "stool", -17.55, -8.75, 0),
        I("rarities", "rarities", -8.41, -9.2, -90, things=RARITIES, stops=RARITY_STOPS, look="Look in the cases", hit=[[3.9, 0.34, 0.52], [0, 0.95, 0]]),
        I("clock", "clock", -15.72, -5.0, 180), I("desk", "desk", -8.75, -6.5, 180), I("skittles", "skittles", -9.75, -12.75),
        I("pegs", "things", -18.95, -4.70, 180, y=0, rail=1.5, things=[T_("coat", (-0.52, 1.82, 0.03), (0, 6, 0), "blue"), T_("scarf", (-0.12, 1.86, 0.04), (0, 0, 0), "gray"), T_("coat", (0.22, 1.80, 0.03), (0, -8, 0), "brown"), T_("scarf", (0.60, 1.85, 0.03), (0, 12, 0), "red")],
          hit=[[1.5, 1.1, 0.25], [0, 1.35, 0.15]], say=["Wet, and stiff with salt. There is ice in the wool yet.", "“Enveloped in their shaggy watch coats, and with their heads muffled in woollen comforters, all bedarned and ragged.”"], look="Feel the coats"),
        # Supper
        I("supper", "supper", -16.7, -1.75), I("supper_bench_south", "bench_plain", -17.45, -1.05, 0), I("supper_bench_south_2", "bench_plain", -15.8, -1.05, 0), I("supper_bench_north", "bench_plain", -17.45, -2.45, 180), I("supper_bench_north_2", "bench_plain", -15.8, -2.45, 180),
        I("supper_chair", "chair", -18.95, -1.75, 90), I("supper_dresser", "dresser", -19.68, 0.35, 90), I("supper_lantern", "sconce", -12.80, -0.6, -90, 1.85),
        I("supper_pegs", "things", -12.80, -2.15, -90, rail=0.9, things=[T_("coat", (0.0, 1.82, 0.03), (0, 4, 0), "green"), T_("scarf", (0.32, 1.84, 0.03), (0, 0, 0), "gray")], hit=[[0.7, 1.1, 0.25], [0, 1.35, 0.15]], look="Feel the green coat",
          say=["“One young fellow in a green box coat, addressed himself to these dumplings in a most direful manner.”", "One pocket has a dumpling in it, wrapped in a letter. The letter says to eat properly."]),
        {**P("inn_supper_notice", "document", -13.95, -4.50, 0, 1.55, text="moby_inn/fire", standing=True)},
    ]
    X, Z = -19.90, -3.75 # The head of the bed
    upper = [
        I("lining_up_front", "lining_up_front", -14.0, 1.20, 180), I("lining_up_west", "lining_up_west", -19.845, -6.85, 90), I("lining_up_east", "lining_up_side", -8.10, -6.85, -90), I("lining_up_north", "lining_up_north", -14.0, -14.845), I("lining_up_ceiling", "lining_up_ceiling", -14.0, -6.85, 0, 2.98),
        ceiling("up_beams_passage", -20, -15, -8, -12.1, 3.0, "z", 2.0, 6, size=(0.14, 0.16), slab=False),
        ceiling("up_beams_east", -9.9, -12.1, -8, -5.95, 3.0, "x", 1.5, 7, size=(0.14, 0.16), slab=False), ceiling("up_beams_middle", -20, -7.3, -9.9, -5.95, 3.0, "z", 1.9, 8, size=(0.14, 0.16), slab=False), ceiling("up_beams_front", -10.9, -5.95, -8, 1.3, 3.0, "x", 1.5, 9, size=(0.14, 0.16), slab=False),
        ceiling("up_beams_bedroom", -20, -5.95, -15.8, 1.3, 3.0, "x", 1.25, 10, size=(0.17, 0.2), slab=False), ceiling("up_beams_bulkington", -15.8, -5.95, -10.9, 1.3, 3.0, "x", 1.5, 11, size=(0.14, 0.17), slab=False), ceiling("up_beams_bunks", -20, -12.1, -13.6, -7.3, 3.0, "z", 1.6, 12, size=(0.15, 0.18), slab=False),
        I("up_lantern_stairs", "sconce", -17.6, -12.20, 180, 1.9), I("up_lantern_east", "sconce", -9.80, -9.4, 90, 1.9), I("up_lantern_middle", "sconce", -14.4, -7.20, 0, 1.9), I("up_lantern_front", "sconce", -10.80, -2.0, 90, 1.9),
        # Queequeg's room, and half of it yours
        I("bed", "bed", X + 0.06, Z, 90), I("bedroom_fireplace", "fireplace", -15.90, Z, -90), I("bedroom_chest", "sea_chest", -18.1, -0.35, 0, basin=[-0.27, 0.49, -0.04]), I("bedroom_mirror", "mirror", -15.90, -1.45, -90),
        I("bedroom_chair", "grego_chair", -16.45, 0.55, 215), I("bedroom_bag", "bag", -19.55, 0.75, 60), I("bedroom_mat", "mat", -15.90, -5.12, -90), I("bedroom_hat", "hat", -15.90, -5.68, -90),
        I("bedroom_hammock", "things", -19.55, -0.55, 82, things=[T_("hammock", (0, 0, 0))], hit=[[1.3, 0.3, 0.35], [0, 0.15, 0]], look="Try the hammock", say=["“There was a hammock lashed up, and thrown upon the floor in one corner.” Seven turns, all the same. He doesn't sleep in it here. He says it would be rude to the bed."]),
        I("bedroom_book", "book", -17.88, -0.30, 0, 0.49), I("bedroom_wallet", "wallet", -18.12, -0.22, 0, 0.49), I("bedroom_pipe", "pipe", -18.05, -0.50, 0, 0.49), I("bedroom_rug", "rug", -17.2, Z, 90),
        I("bedroom_white", "white", -20.15, -2.2, 0), I("bedroom_lantern", "sconce", -17.95, -5.85, 0, 1.8),
        P("inn_bedroom_note", "document", -17.48, -5.85, 0, 1.52, text="moby_inn/room", standing=True),
        # Bulkington's, who has gone
        I("bulkington_cot", "cot", -15.35, -1.9, 0), I("bulkington_stand", "wash_stand", -11.25, -3.2, -90), I("bulkington_chair", "chair", -13.2, 0.75, 200), I("bulkington_bag", "things", -14.5, 0.75, 0, things=[T_("bag", (0, 0, 0), (0, 40, 0), "#b9a98a")], hit=[[0.5, 0.9, 0.5], [0, 0.45, 0]], look="Look at the bag", say=["Packed, and the cord drawn tight. He landed this evening, after four years. The ship outside sails tomorrow.", "“The land seemed scorching to his feet.”"]),
        P("inn_bulkington_note", "document", -15.35, -0.95, 0, 0.505, text="moby_inn/bulkington"), I("bulkington_lantern", "sconce", -13.35, -5.85, 0, 1.8), I("bulkington_flue", "flue", -15.45, Z, 0),
        I("bulkington_pegs", "things", -11.0, -0.7, -90, rail=0.9, things=[T_("coat", (0.05, 1.82, 0.03), (0, 0, 0), "wet")], hit=[[0.7, 1.1, 0.25], [0, 1.35, 0.15]], look="Feel the coat", say=["Still wet from the last voyage. It will do for the next."]),
        # The Grampus's crew
        I("bunks_1", "bunks", -18.95, -11.55, 0), I("bunks_2", "bunks", -14.68, -7.78, 180), I("bunks_3", "bunks", -16.85, -7.78, 180), I("bunks_chest", "sea_chest_crew", -16.55, -11.72, 0),
        I("bunks_lantern", "lantern", -16.7, -9.7, 0, 2.86), P("inn_bunks_paper", "document", -14.35, -7.75, 180, 0.52, text="moby_inn/news"), I("bunks_stool", "stool", -17.4, -9.9), I("bunks_barrel", "barrel_table", -16.7, -9.7),
        I("bunks_pegs", "things", -13.70, -9.6, -90, rail=1.5, things=[T_("coat", (-0.45, 1.82, 0.03), (0, 6, 0), "black"), T_("scarf", (0.0, 1.85, 0.03), (0, 0, 0), "blue"), T_("coat", (0.40, 1.80, 0.03), (0, -8, 0), "gray")], hit=[[1.4, 1.1, 0.25], [0, 1.35, 0.15]], look="Feel the coats", say=["Three years at sea, and they hung them up before they went out again. In December."]),
        I("bunks_boots", "things", -18.9, -10.75, 0, things=[T_("boot", (0, 0, 0), (0, 170, 0)), T_("boot", (0.16, 0, 0.05), (0, 200, 0))]),
        # The passage
        I("up_locked", "false_door", -9.80, -10.6, 90), I("up_boots", "things", -9.55, -11.45, 90, things=[T_("boot", (0, 0, 0), (0, 175, 0)), T_("boot", (0.16, 0, 0.02), (0, 188, 0))], hit=[[0.4, 0.45, 0.35], [0.08, 0.22, 0]], look="Look at the boots", say=["Put out to be cleaned. There is a penny in the left one, and a note: THANK YOU, PIP."]),
        I("up_press", "press", -8.40, -9.6, -90), I("up_flue", "flue_wide", -8.45, -5.0, 0), I("up_chest", "sea_chest_plain", -19.4, -13.7, 90), P("inn_up_rules", "document", -12.0, -12.20, 180, 1.55, text="moby_inn/rules", standing=True),
        I("up_mat", "rug", -9.65, 0.55), I("up_dresser_lamp", "glims", -8.12, -2.6, -90),
    ]
    lights = [Lt("inn_entry", -10.3, -2.6, 1.9, e=0.8, r=5, c=OIL, panel=False), Lt("inn_entry_front", -9.0, 0.2, 1.9, e=0.7, r=4.5, c=OIL, panel=False), Lt("inn_bar", -18.0, -13.3, 2.55, e=1.0, r=5.5, c=OIL, panel=False), Lt("inn_bar_front", -16.6, -11.4, 2.6, e=0.45, r=5, c=OIL, panel=False),
              Lt("inn_public", CREW[0], CREW[1], 1.8, e=1.0, r=6, c=OIL, panel=False), Lt("inn_skittles", -11.6, -12.3, 1.85, e=0.7, r=5, c=OIL, panel=False), Lt("inn_pins", -14.6, -12.1, 1.85, e=0.8, r=4, c=OIL, panel=False), Lt("inn_rarities", -8.8, -9.0, 1.85, e=0.8, r=5, c=OIL, panel=False), Lt("inn_hearth", FIRE[0], FIRE[1] - 0.6, 0.8, e=0.6, r=5, c="#ff9a4a", panel=False),
              Lt("inn_supper", -16.7, -1.75, 1.45, e=0.55, r=5, c=OIL, panel=False), Lt("inn_supper_wall", -13.1, -0.6, 1.8, e=0.4, r=4, c=OIL, panel=False), Lt("inn_supper_window", -17.0, 0.9, 1.7, e=0.4, r=4.5, c=DUSK, panel=False), Lt("inn_public_window", -19.4, -8.4, 1.6, e=0.35, r=4, c=DUSK, panel=False)]
    lights = on(d, *lights) + on(u, Lt("inn_up_stairs", -17.6, -12.7, 1.85, e=0.7, r=5, c=OIL, panel=False), Lt("inn_up_landing", -11.0, -13.2, 2.4, e=0.35, r=5, c=OIL, panel=False), Lt("inn_up_east", -9.4, -9.4, 1.85, e=0.6, r=4.5, c=OIL, panel=False), Lt("inn_up_middle", -14.4, -6.8, 1.85, e=0.6, r=4.5, c=OIL, panel=False), Lt("inn_up_front", -10.4, -2.0, 1.85, e=0.6, r=5, c=OIL, panel=False),
              Lt("inn_up_bedroom", -17.95, -5.4, 1.75, e=0.65, r=5, c=OIL, panel=False), Lt("inn_up_bedroom_window", -18.6, 0.2, 1.8, e=0.55, r=5, c=DUSK, panel=False), Lt("inn_up_bulkington", -13.35, -5.4, 1.75, e=0.55, r=5, c=OIL, panel=False), Lt("inn_up_bulkington_window", -14.2, 0.6, 1.7, e=0.45, r=4.5, c=DUSK, panel=False), Lt("inn_up_bunks", -16.7, -9.7, 2.2, e=0.9, r=5.5, c=OIL, panel=False))
    return {"props": on(d, *down) + on(u, *upper), "lights": lights, "walls": walls}


add("flue", [s(0.7, 3.0, 1.5, 0, 0, 0, BRICK), b(0.74, 0.1, 1.54, 0, 0, 0, OAK)])
add("flue_wide", [s(0.9, 3.0, 1.4, 0, 0, 0, BRICK), b(0.94, 0.1, 1.44, 0, 0, 0, OAK)])
add("barrel_table", [hit(0.5, 0.78, 0.5, 0, 0, 0), lathe([[0, 0], [0.22, 0], [0.275, 0.22], [0.29, 0.39], [0.275, 0.56], [0.22, 0.785], [0.205, 0.785], [0.205, 0.77], [0, 0.77]], 0, 0, 0, WORN, 20), *[lathe([[a - 0.002, 0], [a + 0.006, 0.002], [c + 0.006, 0.045], [c - 0.002, 0.045]], 0, y, 0, IRON, 20) for y, a, c in ((0.04, 0.231, 0.242), (0.20, 0.270, 0.279), (0.55, 0.276, 0.268), (0.70, 0.243, 0.231))], cyl(0.41, 0.008, 0, 0.775, 0, WORN), *mug(0.12, 0.79, 0.05, turn=2), *clay_pipe(-0.12, 0.79, 0.02, 1.2), b(0.06, 0.002, 0.09, -0.02, 0.79, 0.14, PAPER, turn=[0, 20, 0]), b(0.06, 0.002, 0.09, 0.03, 0.792, -0.10, PAPER, turn=[0, -35, 0])], models=[])
CHEST = [q for q in PROPS["moby_inn_sea_chest"]["boxes"][:9]]
add("sea_chest_plain", CHEST + [b(0.4, 0.03, 0.3, -0.1, 0.49, 0, "#59606a r1", r=0.012), b(0.38, 0.03, 0.28, -0.1, 0.52, 0, "#8a7a5a r1", r=0.012)], seats=[{"at": [0.1, 0.5, 0], "size": [0.9, 0.8, 0.5]}])
add("sea_chest_crew", PROPS["moby_inn_chest_lid"]["boxes"], script="moby/inn_chest")
del PROPS["moby_inn_chest_lid"]


def V(name, level, x, z, yaw, pitch=-2, y=1.62, **k): return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    V("entry", 55, -9.6, 0.4, 22, 0), V("entry_back", 55, -10.6, -4.3, 180, 0), V("painting", 55, -9.4, -1.5, 90, 0, use=True, station="Generated/Props/InnPainting/Station"), V("trophies", 55, -11.6, -1.0, 270, 4),
    V("public", 55, -9.2, -7.6, 62, -2), V("bar", 55, -15.95, -11.05, 45, 6), V("bar_inside", 55, -18.2, -13.9, 215, -6), V("hearth", 55, -14.6, -10.0, 205, -4), V("settle", 55, -13.8, -8.6, 285, -14),
    V("bench", 55, -17.7, -7.5, 60, -16), V("rarities", 55, -10.0, -8.0, 300, -14), V("skittles", 55, -9.4, -12.2, 88, -8), V("nook", 55, -13.6, -9.6, 145, 0), V("supper", 55, -13.4, -3.7, 125, -10), V("supper_back", 55, -19.2, 0.9, 300, -8),
    V("stairs", 55, -9.0, -10.6, 15, 2), V("landing", 56, -18.6, -12.8, 275, -4), V("passage", 56, -9.0, -12.4, 180, -2), V("middle", 56, -10.2, -6.6, 90, -2), V("front", 56, -9.7, 0.9, 5, 0),
    V("bedroom", 56, -16.4, -5.3, 128, -10), V("bed", 56, -16.4, -1.0, 62, -16), V("bedroom_hearth", 56, -17.6, -2.4, 312, -14), V("bulkington", 56, -12.0, -5.2, 145, -10), V("bunks", 56, -14.6, -11.4, 118, -10),
    V("sign", 55, -10.4, 3.6, 28, 12),
]
