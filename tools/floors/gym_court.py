#!/usr/bin/env python3
"""The basketball court of the Lapwing Athletic Club, level 19: data/props/gym_court.json
and what stands on the floor. Run through gym_floor.py. See there.

The middle of the court is at CENTER. The hoops hang from the edge of the track, and
game/props/gym/court_hoop.gd holds the numbers they are built to.
"""
from gym_kit import *

CENTER = -13.15 # x of the middle; z is 0
HALF, END = 4.45, 12.8 # Half the court's width and length
RIM_Z = 11.215 # The middle of each hoop
LINE_Z = 7.0 # The free throw line
KEY = 1.83 # Half its width
ARC = 6.2
PAINT, LINE = 0.003, 0.0055 # Heights of paint and of the lines over it
MAPLE_PAINT, WHITE_PAINT = "#dc4a22 r0.26", "#f4f0e4 r0.26"
FELT, IRON, PAPER = "#1c2b4a r0.95", "#8d9296 r0.4 m0.8", "#f2efe4 r0.9"
kinds = {}


def clean(boxes):
    # Merging loses a turned or cut-out shape that comes before a box of the same material.
    return [{k: v for k, v in q.items() if v is not None} for q in sorted(boxes, key=lambda q: q.get("shape", "box") not in ("box", "cylinder"))]


def add(kind, boxes, **more):
    kinds["gym_court_" + kind] = prop(clean(boxes), **more)


def flat(points, y, mat, thick=0.004):
    """A shape cut out of paint, from [x, z] points, with its top at y."""
    low, high = min(p[1] for p in points), max(p[1] for p in points)
    tall = high - low
    return prism([[p[0], high - p[1]] for p in points], thick, 0, y - thick / 2 - tall / 2, (low + high) / 2, mat, turn=[-90, 0, 0])


def disc(x, z, r, y, mat, sides=48):
    return lathe([[r, 0], [r, 0.004], [0, 0.004]], x, y - 0.004, z, mat, sides)


def band(cx, cz, r, wide, a0, a1, y, mat, steps=40):
    return flat(arc(cx, cz, r + wide / 2, a0, a1, steps) + arc(cx, cz, r - wide / 2, a1, a0, steps), y, mat)


def stripe(x0, z0, x1, z1, y=LINE, mat=WHITE_PAINT, wide=0.05):
    w, d = abs(x1 - x0) + wide, abs(z1 - z0) + wide
    return b(w, 0.004, d, (x0 + x1) / 2, y - 0.004, (z0 + z1) / 2, mat)


def markings():
    q = [stripe(-HALF, s * END, HALF, s * END) for s in (-1, 1)] + [stripe(s * HALF, -END, s * HALF, END) for s in (-1, 1)]
    q.append(stripe(-HALF, 0, HALF, 0))
    q += [disc(0, 0, 1.8, PAINT, MAPLE_PAINT), band(0, 0, 1.8, 0.05, 0, 180, LINE, WHITE_PAINT), band(0, 0, 1.8, 0.05, 180, 360, LINE, WHITE_PAINT)]
    q += [disc(0, 0, 1.12, LINE + 0.002, WHITE_PAINT), disc(0, 0, 1.02, LINE + 0.004, INK)]
    for s in (-1, 1):
        q.append(b(KEY * 2, 0.004, END - LINE_Z, 0, PAINT - 0.004, s * (END + LINE_Z) / 2, MAPLE_PAINT))
        q += [stripe(-KEY, s * LINE_Z, KEY, s * LINE_Z)] + [stripe(x, s * LINE_Z, x, s * END) for x in (-KEY, KEY)]
        a = 180 if s > 0 else 0
        half = arc(0, s * LINE_Z, KEY, a, a + 180, 32)
        q.append(flat(half, PAINT, MAPLE_PAINT))
        q.append(band(0, s * LINE_Z, KEY, 0.05, a, a + 180, LINE, WHITE_PAINT))
        for i in range(6): # The other half of the circle is broken.
            q.append(band(0, s * LINE_Z, KEY, 0.05, a + 180 + 12 + i * 28, a + 180 + 28 + i * 28, LINE, WHITE_PAINT, 6))
        for i, z in enumerate((1.98, 2.9, 3.75, 4.6)): # Where the rebounders stand.
            for x in (-KEY - 0.1, KEY + 0.1):
                q.append(stripe(x - 0.04, s * (END - z), x + 0.04, s * (END - z), wide=0.05 if i != 1 else 0.2))
        # Twenty feet four from the hoop, as far as the sides let it.
        reach = math.degrees(math.acos(HALF / ARC))
        q.append(band(0, s * RIM_Z, ARC, 0.05, a + reach, a + 180 - reach, LINE, MAPLE_PAINT, 48))
        for side in (-1, 1):
            q.append(stripe(side * HALF, s * 3.4, side * (HALF - 0.45), s * 3.4))
    return q


add("markings", markings(), script="gym/court_badge")

# Baskets. The origin is on the floor under the edge of the track; +Z is into the court.
frame = []
for x in (-0.62, 0.62):
    frame += [b(0.06, 0.86, 0.06, x, 3.16, 0.17, IRON), b(0.1, 0.22, 0.05, x, 3.77, 0.02, IRON),
              tube([[x, 3.2, 0.17], [x, 3.74, -1.0]], 0.02, IRON), tube([[x, 3.87, 0.0], [x, 3.87, 0.17]], 0.022, IRON)]
frame += [b(1.3, 0.05, 0.05, 0, 3.2, 0.17, IRON), b(1.3, 0.05, 0.05, 0, 3.86, 0.17, IRON)]
W = (2.6, 1.15, -1.66) # The winch, as court_hoop.gd has it
frame += [b(0.2, 0.34, 0.03, W[0], W[1] - 0.17, W[2] + 0.015, IRON), b(0.13, 0.16, 0.12, W[0], W[1] - 0.08, W[2] + 0.09, ORANGE, r=0.015),
          cyl(0.03, 0.05, W[0], W[1] - 0.025, W[2] + 0.16, "chrome", turn=[90, 0, 0]),
          b(0.09, 0.05, 0.08, W[0], 3.68, W[2] + 0.06, IRON), tube([[W[0], 3.7, W[2] + 0.06], [0.62, 3.7, -0.6], [0.62, 3.86, 0.16]], 0.003, IRON)]
add("hoop", frame, script="gym/court_hoop")

# Pads on the wall behind each basket.
pads = []
for i in range(8):
    x = -2.1 + i * 0.6
    if abs(x - 2.6) < 0.4:
        continue
    pads += [b(0.585, 1.85, 0.075, x, 0.12, 0.04, VINYL_ORANGE if i % 2 == 0 else "#1c2b4a r0.38", r=0.03)]
pads += [hit(4.8, 1.95, 0.08, 0, 0.1, 0.04)]
add("pads", pads, script="gym/court_soft")

# The scoreboard, on the elevator wall. The origin is the middle of its lower edge.
board = [b(5.9, 2.5, 0.1, 0, 0, 0.055, INK, r=0.03), b(5.98, 0.05, 0.14, 0, -0.02, 0.07, "chrome"), b(5.98, 0.05, 0.14, 0, 2.47, 0.07, "chrome"),
         b(0.05, 2.5, 0.14, -2.965, 0, 0.07, "chrome"), b(0.05, 2.5, 0.14, 2.965, 0, 0.07, "chrome")]
for x, w in ((-1.87, 1.76), (0, 1.96), (1.87, 1.76)):
    board.append(b(w, 0.84, 0.012, x, 1.0, 0.108, "#0c1222 r0.5"))
board += [b(0.62, 0.78, 0.012, 0, 0.12, 0.108, "#0c1222 r0.5")]
for i, mat in enumerate((ORANGE, YELLOW, SKY)):
    board.append(b(1.7, 0.03, 0.012, -1.87, 0.92 - i * 0.045, 0.108, mat))
    board.append(b(1.7, 0.03, 0.012, 1.87, 0.92 - i * 0.045, 0.108, mat))
add("scoreboard", board, script="gym/court_scoreboard")

# The scorer's table: 2.4 m, its panel toward the court at +Z.
table = [s(2.4, 0.04, 0.62, 0, 0.7, 0, "maple", r=0.012), b(2.36, 0.58, 0.02, 0, 0.12, 0.27, ORANGE), b(2.36, 0.06, 0.021, 0, 0.5, 0.27, "#f1ece0 r0.5"),
         b(2.36, 0.03, 0.0215, 0, 0.44, 0.27, INK), hit(2.4, 0.7, 0.1, 0, 0, 0.24)]
for x in (-1.12, 1.12):
    table += [tube([[x, 0.7, -0.24], [x, 0.012, -0.27], [x, 0.012, 0.27], [x, 0.7, 0.24]], 0.014, "chrome")]
add("table", table, script="gym/court_table")
add("console", [b(0.6, 0.1, 0.27, 0, 0, 0, STEEL, r=0.012), b(0.59, 0.008, 0.262, 0, 0.1, 0.0, "#d9dbd6 r0.5", turn=[11.5, 0, 0]), b(0.57, 0.03, 0.02, 0, 0.115, -0.12, STEEL)],
    script="gym/court_console")
chair = [tube([[x, 0.0, 0.2], [x * 0.94, 0.44, 0.17], [x * 0.94, 0.44, -0.17], [x, 0.0, -0.24]], 0.011, "chrome") for x in (-0.2, 0.2)]
chair += [tube([[x, 0.42, -0.16], [x, 0.82, -0.25]], 0.011, "chrome") for x in (-0.18, 0.18)]
chair += [b(0.42, 0.045, 0.4, 0, 0.43, 0, VINYL_ORANGE, r=0.02), b(0.4, 0.22, 0.03, 0, 0.62, -0.215, VINYL_ORANGE, r=0.014, turn=[-12, 0, 0]), hit(0.42, 0.46, 0.42, 0, 0, -0.01)]
add("chair", chair, seats=[{"at": [0, 0.47, 0.02], "size": [0.46, 0.9, 0.46]}])

for name, vinyl in (("home", VINYL_ORANGE), ("visitor", VINYL_BLUE)):
    q = [b(3.0, 0.06, 0.36, 0, 0.4, 0, vinyl, r=0.025), b(3.0, 0.3, 0.045, 0, 0.6, -0.2, vinyl, r=0.02, turn=[-8, 0, 0]), hit(3.0, 0.46, 0.36, 0, 0, 0), hit(3.0, 0.5, 0.08, 0, 0.4, -0.2)]
    for x in (-1.25, 0, 1.25):
        q += [tube([[x, 0.012, 0.18], [x, 0.4, 0.12], [x, 0.4, -0.16], [x, 0.012, -0.22]], 0.014, "chrome"), tube([[x, 0.4, -0.16], [x, 0.86, -0.235]], 0.014, "chrome")]
    add("bench_" + name, q, seats=[{"at": [rn(-1.2 + i * 0.6), 0.46, 0.02], "size": [0.58, 0.95, 0.44]} for i in range(5)])

rack = [hit(1.24, 0.95, 0.4, 0, 0, 0)]
for x in (-0.6, 0.6):
    rack += [tube([[x, 0.07, -0.2], [x, 1.0, -0.12], [x, 1.0, 0.12], [x, 0.07, 0.2]], 0.014, "chrome")]
    for z in (-0.2, 0.2):
        rack += [cyl(0.075, 0.025, x, 0.026, z, BLACK, turn=[0, 0, 90])]
for y in (0.33, 0.77):
    for z in (-0.085, 0.085):
        rack += [tube([[-0.6, y, z], [0.6, y, z]], 0.01, "chrome")]
add("rack", rack, script="gym/court_rack")

# The Ball Boy.
q = [b(0.86, 0.62, 0.62, 0, 0.22, 0, ORANGE, r=0.05), b(0.7, 0.5, 0.5, 0, 0.82, 0.02, "#f1ece0 r0.4", r=0.05), b(0.94, 0.2, 0.36, 0, 0.03, 0.2, BLACK), b(0.8, 0.17, 0.02, 0, 0.04, 0.385, "#08090b r0.95"),
     b(0.96, 0.04, 0.4, 0, 0.23, 0.2, STEEL, r=0.012), hit(0.9, 1.3, 0.62, 0, 0, 0), b(0.62, 0.05, 0.012, 0, 0.7, 0.312, YELLOW), b(0.62, 0.025, 0.012, 0, 0.66, 0.312, "#f1ece0 r0.4"),
     lathe([[0.15, 0], [0.15, 0.2], [0.135, 0.2], [0.135, 0.02], [0, 0.02]], 0, 1.02, 0.36, STEEL, turn=[90, 0, 0]), b(0.05, 0.12, 0.12, 0.44, 0.92, 0.12, STEEL, r=0.01)]
for x in (-0.36, 0.36):
    q += [cyl(0.12, 0.04, x, 0.0, -0.22, BLACK, turn=[0, 0, 90])]
for y, w, d in ((1.36, 0.34, 0.12), (1.5, 0.38, 0.16), (1.68, 0.42, 0.2)):
    q += [tube([[-w, y, -d - 0.12], [w, y, -d - 0.12], [w, y, d - 0.12], [-w, y, d - 0.12], [-w, y, -d - 0.12]], 0.005, "chrome")]
for x in (-1, -0.34, 0.34, 1):
    for z in (-1, 1):
        q += [tube([[x * 0.3, 1.3, z * 0.08 - 0.12], [x * 0.42, 1.68, z * 0.2 - 0.12]], 0.004, "chrome")]
add("feeder", q, script="gym/court_feeder")
add("bleachers", [b(7.04, 1.5, 0.03, 0, 0, 0.02, IRON)], script="gym/court_bleachers")

# Eight lamps on pipes from the ceiling. PLACES in court_lamps.gd.
lamps = []
for x in (-2.45, 2.45):
    for z in (-9.9, -3.3, 3.3, 9.9):
        lamps += [lathe([[0.36, 0], [0.35, 0.01], [0.27, 0.15], [0.12, 0.24], [0.1, 0.3], [0, 0.3]], x, 7.06, z, "#f1ece0 r0.4", 24), lathe([[0.0, 0.215], [0.1, 0.21], [0.255, 0.135], [0.335, 0.01], [0.35, 0.0]], x, 7.055, z, "#fbf8ee r0.3", 24),
                  cyl(0.15, 0.13, x, 7.35, z, INK), cyl(0.03, 0.3, x, 7.46, z, INK)]
lamps += [b(0.05, 0.05, 20.4, x, 7.69, 0, INK) for x in (-2.45, 2.45)]
add("lamps", lamps, script="gym/court_lamps")
add("switches", [b(0.24, 0.27, 0.025, 0, 1.12, 0.0125, "chrome", r=0.01), b(0.225, 0.255, 0.003, 0, 1.128, 0.025, "#f1ece0 r0.4")], script="gym/court_switches")

# Banners and numbers.
for name, felt, trim in (("orange", "#e4572e r0.95", "#f1ece0 r0.9"), ("ink", FELT, "#f2b632 r0.8")):
    cloth = [[-0.75, 0.3], [0, 0], [0.75, 0.3], [0.75, 2.4], [-0.75, 2.4]]
    q = [prism(cloth, 0.012, 0, 0, 0.012, felt), tube([[-0.84, 2.42, 0.015], [0.84, 2.42, 0.015]], 0.014, "chrome")]
    q += [tube([[x, 2.42, -0.07], [x, 2.42, 0.015]], 0.008, "chrome") for x in (-0.7, 0.7)]
    q += [b(1.5, 0.07, 0.006, 0, 0.36, 0.019, trim), b(1.5, 0.035, 0.006, 0, 0.46, 0.019, trim), b(1.5, 0.07, 0.006, 0, 2.27, 0.019, trim)]
    add("banner_" + name, q, script="gym/court_banner")

# Along the walls.
add("whistle", [b(0.09, 0.12, 0.012, 0, -0.05, 0.006, "maple", r=0.005), tube([[0, 0, 0.01], [0, -0.006, 0.035], [0, 0.012, 0.05]], 0.003, "chrome")], script="gym/court_whistle")
q = [b(1.52, 0.96, 0.02, 0, -0.48, 0.0, "chrome"), b(1.44, 0.88, 0.004, 0, -0.44, 0.01, "#f7f4ea r0.3")]
for y in (-0.385, 0.385):
    q += [b(1.3, 0.006, 0.003, 0, y - 0.003, 0.0125, ORANGE)]
for x in (-0.65, 0, 0.65):
    q += [b(0.006, 0.776, 0.003, x, -0.388, 0.0125, ORANGE)]
for side in (-1, 1):
    q += [b(0.29, 0.006, 0.003, side * 0.505, y, 0.0125, ORANGE) for y in (-0.09, 0.084)] + [b(0.006, 0.18, 0.003, side * 0.36, -0.09, 0.0125, ORANGE)]
    loop = arc(side * 0.36, 0.09, 0.09, -90 if side < 0 else 90, 90 if side < 0 else 270, 14)
    q += [tube([[p[0], p[1], 0] for p in loop], 0.003, ORANGE, 0, -0.09, 0.0125, 4)]
    q += [tube([[side * 0.59 + math.sin(t / 8 * math.pi) * 0.017, 0.02 + math.cos(t / 8 * math.pi) * 0.017, 0] for t in range(17)], 0.0025, INK, 0, -0.02, 0.0125, 4)]
q += [tube([[math.sin(t / 12 * math.pi) * 0.1, 0.1 + math.cos(t / 12 * math.pi) * 0.1, 0] for t in range(25)], 0.003, ORANGE, 0, -0.1, 0.0125, 4), b(0.5, 0.02, 0.05, 0, -0.5, 0.025, "chrome")]
add("play_board", q, script="gym/court_play_board")
add("pump", [b(0.26, 0.025, 0.12, 0, 0, 0, INK, r=0.01), cyl(0.05, 0.46, 0, 0.02, 0, ORANGE), cyl(0.062, 0.03, 0, 0.47, 0, "chrome"), lathe([[0.034, 0], [0.034, 0.02], [0.028, 0.026], [0, 0.026]], 0, 0.115, 0.055, "#f1ece0 r0.3", 20, turn=[90, 0, 0]),
             tube([[0.03, 0.06, 0], [0.16, 0.03, 0.06], [0.24, 0.02, -0.02], [0.14, 0.02, -0.16], [-0.05, 0.16, -0.06], [-0.03, 0.4, -0.03]], 0.006, BLACK), hit(0.2, 0.5, 0.14, 0, 0, 0)], script="gym/court_pump")
q = [hit(0.86, 0.9, 0.46, 0, 0, 0), b(0.4, 0.02, 0.42, -0.2, 0.89, 0, "chrome"), b(0.4, 0.02, 0.42, -0.2, 0.32, 0, "chrome"), b(0.36, 0.62, 0.38, 0.22, 0.13, 0, "#e6dcc4 r0.95", r=0.05), b(0.38, 0.03, 0.4, 0.22, 0.74, 0, INK, r=0.012), b(0.3, 0.012, 0.32, 0.22, 0.765, 0, "#0c0d10 r1")]
for x in (-0.4, 0.42):
    q += [tube([[x, 0.05, z], [x, 0.9, z]], 0.011, "chrome") for z in (-0.2, 0.2)] + [cyl(0.07, 0.025, x, 0.02, z, BLACK, turn=[0, 0, 90]) for z in (-0.2, 0.2)]
for i in range(3):
    q += [b(0.34, 0.06, 0.26, -0.2, 0.345 + i * 0.062, 0, "#f1ece0 r0.95", r=0.02)]
add("towels", q, script="gym/court_towels")
q = [b(0.32, 0.92, 0.32, 0, 0.02, 0, "#f1ece0 r0.35", r=0.02), hit(0.34, 1.35, 0.34, 0, 0, 0), b(0.24, 0.2, 0.05, 0, 0.66, 0.15, "#c9ccca r0.35"), b(0.24, 0.02, 0.09, 0, 0.64, 0.18, STEEL), b(0.324, 0.06, 0.324, 0, 0.5, 0, SKY),
     lathe([[0.06, 0], [0.075, 0.05], [0.135, 0.1], [0.137, 0.36], [0.125, 0.385], [0, 0.39]], 0, 0.94, 0, "#8fc0d2 r0.06 a0.45", 24), lathe([[0.0, 0], [0.128, 0.004], [0.128, 0.2], [0, 0.2]], 0, 1.045, 0, "#a9d6e4 r0.05 a0.5", 24)]
for x, mat in ((-0.05, COBALT), (0.05, "#d8261c r0.5")):
    q += [b(0.02, 0.03, 0.04, x, 0.79, 0.19, "chrome"), b(0.028, 0.014, 0.03, x, 0.82, 0.195, mat, r=0.005)]
q += [cyl(0.075, 0.38, -0.205, 0.72, 0.08, "#d9dbd6 r0.3"), lathe([[0.001, 0], [0.034, 0.09], [0.03, 0.09]], -0.205, 0.63, 0.08, PAPER, 16)]
add("cooler", q, script="gym/court_cooler")
add("mop", [b(0.5, 0.06, 0.02, 0, 1.42, 0.01, "maple", r=0.006), tube([[-0.03, 1.45, 0.02], [-0.03, 1.45, 0.12]], 0.006, "chrome"), tube([[0.03, 1.45, 0.02], [0.03, 1.45, 0.12]], 0.006, "chrome")], script="gym/court_mop")
add("notice", [b(0.42, 0.54, 0.03, 0, -0.27, 0.015, ORANGE, r=0.008)])
add("tooth", [b(0.16, 0.002, 0.1, 0, 0, 0, "#e3cf9f r0.9"), b(0.012, 0.007, 0.009, 0.0, 0.002, 0.005, "#f3ecd8 r0.25", r=0.003), b(0.005, 0.005, 0.008, 0.008, 0.002, 0.005, "#e8d9b8 r0.4", r=0.002), b(0.05, 0.0006, 0.018, 0.0, 0.0085, 0.005, "#f4efdc r0.2 a0.35")])

wprops("gym_court", kinds)

TABLE_X, TABLE_Y = -18.55, 0.74
PROPS = up(1,
    P("court_markings", "gym_court_markings", CENTER, 0),
    P("court_north_hoop", "gym_court_hoop", CENTER, -13.2, end="north"), P("court_south_hoop", "gym_court_hoop", CENTER, 13.2, 180, end="south"),
    P("court_north_pads", "gym_court_pads", CENTER, -14.85), P("court_south_pads", "gym_court_pads", CENTER, 14.85, 180),
    P("court_scoreboard", "gym_court_scoreboard", -8.06, -1.85, -90, y=4.5),
    P("court_lamps", "gym_court_lamps", CENTER, 0), P("court_switches", "gym_court_switches", -8.06, 5.3, -90),
    P("court_table", "gym_court_table", TABLE_X, 0, 90), P("court_console", "gym_court_console", TABLE_X - 0.08, 0, -90, y=TABLE_Y),
    P("court_chair", "gym_court_chair", -19.25, -0.62, 90, rep=(1, 3, 0, 0.62)),
    P("court_home_bench", "gym_court_bench_home", -18.5, 3.4, 90), P("court_visitor_bench", "gym_court_bench_visitor", -18.5, -3.4, 90),
    P("court_bleachers", "gym_court_bleachers", -19.85, -9.3, 90),
    P("court_rack", "gym_court_rack", -19.45, 6.4, 90), P("court_towels", "gym_court_towels", -19.5, 8.0, 90),
    P("court_mop", "gym_court_mop", -19.85, 9.4, 90), P("court_pump", "gym_court_pump", -17.35, 14.45, 180),
    P("court_play_board", "gym_court_play_board", -19.84, 11.4, 90, y=1.5), P("court_whistle", "gym_court_whistle", -19.85, 12.55, 90, y=1.6),
    P("court_feeder", "gym_court_feeder", CENTER, -14.2), P("court_cooler", "gym_court_cooler", -8.27, 1.95, -90),
    P("court_champions", "gym_court_banner_orange", -8.13, -12.1, -90, y=4.75, top="CLUB CHAMPIONS", big="1975", below="BY ONE POINT"),
    P("court_runners_up", "gym_court_banner_orange", -8.13, -10.3, -90, y=4.75, top="RUNNERS-UP", big="76 77", below="78 AND 79"),
    P("court_number_seven", "gym_court_banner_ink", -8.13, -8.5, -90, y=4.75, top="RETIRED", big="7", below="D. MARROW"),
    P("court_number", "gym_court_banner_ink", -8.13, -6.7, -90, y=4.75, top="RETIRED", big="64", below=""),
    P("court_scorebook", "document", TABLE_X + 0.02, -0.72, -90, y=TABLE_Y + 0.004, text="gym_court/scorebook"),
    P("court_clipboard", "document", TABLE_X + 0.0, 0.74, -83, y=TABLE_Y + 0.004, text="gym_court/clipboard"),
    P("court_tooth", "gym_court_tooth", TABLE_X + 0.16, 0.44, -100, y=TABLE_Y), P("court_tooth_note", "document", TABLE_X - 0.13, 0.42, -96, y=TABLE_Y + 0.003, text="gym_court/tooth"),
    P("court_feeder_sign", "document", CENTER - 1.35, -14.76, 0, y=1.5, standing=True, fixed=True, text="gym_court/ball_boy"),
    P("court_notice", "gym_court_notice", -8.06, 2.45, -90, y=1.6), P("court_rules", "document", -8.098, 2.45, -90, y=1.6, standing=True, fixed=True, text="gym_court/rules"),
    P("court_abel", "document", -19.84, 10.15, 90, y=1.5, standing=True, text="gym_court/abel"),
)
STRIP = "#fff8ea r0.5 g1.5"
LIGHTS = up(1,
    Lt("court_west_strip", -19.1, -12, 3.74, (0.16, 2.6), 0.62, 6, mat=STRIP, rep=(1, 7, 0, 4)),
    Lt("court_north_strip", -15.6, -14.1, 3.74, (2.4, 0.16), 0.55, 5.5, mat=STRIP, rep=(2, 1, 4.9, 0)),
    Lt("court_south_strip", -15.6, 14.1, 3.74, (2.4, 0.16), 0.55, 5.5, mat=STRIP, rep=(2, 1, 4.9, 0)),
    Lt("court_fill", CENTER, -8.4, 5.0, (0.1, 0.1), 0.6, 10, panel=False, rep=(1, 3, 0, 8.4)),
)
VIEWS = [
    {"name": "gym_court_" + n, "level": l, "at": [x, y, z], "yaw": yaw, "pitch": p}
    for n, l, x, z, yaw, p, y in (
        ("hoop", 19, CENTER, -6.6, 0, 14, 1.67), ("side", 19, -9.0, 4.0, 62, 2, 1.67), ("board", 19, -18.6, 5.6, -60, 14, 1.67), ("table", 19, -16.9, 2.2, 52, -18, 1.67),
        ("things", 19, -16.6, 9.6, 90, -8, 1.67), ("console", 19, -19.2, 0.0, -90, -42, 1.35), ("over", 20, -19.0, 14.1, -28, -28, 1.67), ("feeder", 19, -12.0, -11.8, 28, -8, 1.5), ("rim", 19, CENTER + 1.5, -9.4, 39, 28, 1.67), ("door", 19, -10.4, 2.6, -90, -4, 1.67), ("banners", 19, -16.5, -9.4, -90, 24, 1.67))
]
