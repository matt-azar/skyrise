"""The Reading Room and its gallery: its architecture, wall cases, tables, fires and lamps.

Heights called `up` are above level 28's floor. The gallery's floor is at LIFT.
"""
from lib_kit import *

IRON_PAINT = "lib_iron"
OPAL = "#ffe9c8 r0.3 g1.1"
CEILING, NORTH, SOUTH, SIDE = LIFT + 5.6, 1.4, 14.85, 19.85
WINDOWS = [-16 + 4 * i for i in range(9)]
TABLES = [-15.6, -12.3, -9.0, 9.0, 12.3, 15.6] # x of each. Seats 1 to 4 on the west of the first, 5 to 8 on its east.
TABLE_Z, SEAT_STEP = 9.1, 1.34
SEATS = [(i - 1.5) * SEAT_STEP for i in range(4)] # From north to south
NIGHT = 29
BAG = {}
PROPS = BAG


def bar(x0, x1, y0, y1, z0, z1, mat, **k): return b(x1 - x0, y1 - y0, z1 - z0, (x0 + x1) / 2, y0, (z0 + z1) / 2, mat, **k)


# The ceiling: coffers around a painted sky. Its origin is under the middle of the room, at the
# level of the beams.
COLS, ROWS, DROP = 20, 7, 0.4
CW, CD = 2 * SIDE / COLS, (SOUTH - NORTH) / ROWS
SKY = (7, 13, 1, 6) # The columns and rows the painting takes the place of
MID = (NORTH + SOUTH) / 2
SKY_SIZE = ((SKY[1] - SKY[0]) * CW, (SKY[3] - SKY[2]) * CD)


def coffers():
    q = []
    X = lambda i: -SIDE + i * CW
    Z = lambda j: NORTH - MID + j * CD
    for j in range(ROWS + 1):
        for a, c in ([(0, COLS)] if j <= SKY[2] or j >= SKY[3] else [(0, SKY[0]), (SKY[1], COLS)]):
            q += [bar(X(a), X(c), 0, DROP, Z(j) - 0.14, Z(j) + 0.14, OAK), bar(X(a), X(c), -0.02, 0, Z(j) - 0.04, Z(j) + 0.04, GILT)]
    for i in range(COLS + 1):
        for a, c in ([(0, ROWS)] if i <= SKY[0] or i >= SKY[1] else [(0, SKY[2]), (SKY[3], ROWS)]):
            q += [bar(X(i) - 0.14, X(i) + 0.14, 0.002, DROP, Z(a), Z(c), OAK), bar(X(i) - 0.04, X(i) + 0.04, -0.018, 0, Z(a), Z(c), GILT)]
    for a, c, d, e in ((0, COLS, 0, SKY[2]), (0, COLS, SKY[3], ROWS), (0, SKY[0], SKY[2], SKY[3]), (SKY[1], COLS, SKY[2], SKY[3])):
        q.append(bar(X(a), X(c), DROP - 0.02, DROP - 0.005, Z(d), Z(e), "#1d3058 r0.8"))
    rose = [[0.3, 0], [0.33, 0.05], [0.2, 0.07]]
    for i in range(COLS):
        for j in range(ROWS):
            if SKY[0] <= i < SKY[1] and SKY[2] <= j < SKY[3]:
                continue
            x, z = X(i) + CW / 2, Z(j) + CD / 2
            w, d = CW / 2 - 0.14, CD / 2 - 0.14
            for side in (-1, 1):
                q += [b(2 * w, 0.12, 0.1, x, DROP - 0.16, z + side * (d - 0.05), OAK_DARK), b(0.1, 0.12, 2 * d - 0.2, x + side * (w - 0.05), DROP - 0.16, z, OAK_DARK)]
            q += [b(0.52, 0.04, 0.52, x, DROP - 0.06, z, GILT_FLAT), b(0.52, 0.036, 0.52, x, DROP - 0.064, z, GILT_FLAT, turn=[0, 45, 0]),
                  sph(0.26, 0.16, 0.26, x, DROP - 0.16, z, GILT, sides=8)]
    # The frame of the painting
    x, z = X(SKY[1]) - 0.14, Z(SKY[3]) - 0.14
    zz = Z(SKY[2]) + 0.14
    for low, wide, mat in ((-0.06, 0.12, GILT), (0.08, 0.3, OAK_DARK), (0.16, 0.38, GILT)):
        q += [bar(-x, x, low, low + 0.14, z - wide, z, mat), bar(-x, x, low, low + 0.14, zz, zz + wide, mat),
              bar(-x, -x + wide, low, low + 0.14, zz, z, mat), bar(x - wide, x, low, low + 0.14, zz, z, mat)]
    return q


BAG["lib_hall_coffers"] = prop(coffers())
BAG["lib_hall_sky"] = prop(script="lib/hall_sky")


# The entablature runs round the top of the walls, with words on its frieze.
def entablature():
    q = []
    low = CEILING - DROP - 0.72 # up
    for along, face, sx in ((2 * SIDE, SOUTH, 0), (2 * SIDE, NORTH, 0), (SOUTH - NORTH, SIDE, 1), (SOUTH - NORTH, -SIDE, 1)):
        inward = -1 if face in (SOUTH, SIDE) else 1
        def strip(y0, y1, depth, mat, length=along, shift=0.0):
            at = (face if sx else face - MID) + inward * depth / 2
            q.append(b(depth, y1 - y0, length, at, y0, shift, mat) if sx else b(length, y1 - y0, depth, shift, y0, at, mat))
        strip(-0.16, 0, 0.1, STONE); strip(-0.02, 0.03, 0.13, GILT)
        strip(0.03, 0.55, 0.05, LAPIS_DARK)
        strip(0.55, 0.62, 0.12, GILT); strip(0.62, 0.68, 0.16, OAK_DARK); strip(0.68, 0.76, 0.34, OAK); strip(0.76, 0.9, 0.4, OAK_DARK)
        many = int(along / 0.36)
        for i in range(many):
            strip(0.615, 0.69, 0.26, OAK, 0.17, (i - (many - 1) / 2) * along / many)
    return q, low


ENT, ENT_AT = entablature()
BAG["lib_hall_entablature"] = prop(ENT, script="lib/hall_frieze")


# Between the windows
def pilaster():
    tall = ENT_AT - 0.16
    q = [hit(1.1, 1.0, 0.36, 0, 0, 0.18), bar(-0.56, 0.56, 0, 0.16, 0, 0.36, STONE), bar(-0.52, 0.52, 0.16, 0.92, 0, 0.32, STONE), bar(-0.56, 0.56, 0.92, 1.02, 0, 0.36, STONE),
         bar(-0.4, 0.4, 0.28, 0.8, 0.3, 0.335, CREAM), bar(-0.47, 0.47, 1.02, 1.12, 0, 0.29, STONE), bar(-0.43, 0.43, 1.12, 1.18, 0, 0.26, STONE),
         bar(-0.38, 0.38, 1.18, tall - 0.62, 0, 0.17, STONE)]
    for i in range(5):
        q.append(bar(-0.36 + i * 0.16, -0.28 + i * 0.16, 1.3, tall - 0.74, 0.17, 0.215, STONE))
    q += [bar(-0.42, 0.42, tall - 0.66, tall - 0.6, 0, 0.25, GILT), bar(-0.4, 0.4, tall - 0.6, tall - 0.16, 0, 0.2, STONE)]
    for sx in (-1, 1): # Scrolls and leaves
        q += [cyl(0.3, 0.1, sx * 0.37, tall - 0.4, 0.22, STONE, turn=[90, 0, 0]), cyl(0.1, 0.13, sx * 0.37, tall - 0.4, 0.22, GILT, turn=[90, 0, 0])]
    for x, h in ((-0.18, 0.3), (0, 0.4), (0.18, 0.3)):
        q.append(prism([[-0.085, 0], [0.085, 0], [0.1, h * 0.55], [0, h], [-0.1, h * 0.55]], 0.05, x, tall - 0.6, 0.225, STONE))
    q += [bar(-0.54, 0.54, tall - 0.16, tall, 0, 0.32, STONE), bar(-0.56, 0.56, tall - 0.05, tall - 0.02, 0, 0.33, GILT)]
    return q


BAG["lib_hall_pilaster"] = prop(pilaster())
BAG["lib_hall_window_trim"] = prop([bar(sx * 1.17 - 0.09, sx * 1.17 + 0.09, 0.98, 8.6, 0, 0.1, STONE) for sx in (-1, 1)]
    + [bar(-1.3, 1.3, 8.56, 8.74, 0, 0.12, STONE), bar(-0.14, 0.14, 8.46, 8.8, 0, 0.18, STONE), bar(-1.32, 1.32, 0.9, 0.99, 0, 0.26, STONE), bar(-1.1, 1.1, 0.04, 0.14, 0, 0.05, OAK_DARK)]
    + [bar(-1.1, 1.1, y - 0.02, y + 0.02, -0.12, -0.05, "#2b2a28 r0.6") for y in (3.5, 6.0)] + [bar(x - 0.015, x + 0.015, 1.05, 8.5, -0.12, -0.06, "#2b2a28 r0.6") for x in (-0.55, 0.55)])


# The edge of the gallery
def front(long, spare=()):
    q = [bar(-long / 2, long / 2, -0.42, 0.05, 0, 0.09, OAK), bar(-long / 2, long / 2, -0.46, -0.4, -0.02, 0.13, OAK_DARK), bar(-long / 2, long / 2, 0.02, 0.09, -0.06, 0.13, OAK_DARK),
         bar(-long / 2, long / 2, -0.36, -0.335, 0.09, 0.1, GILT), bar(-long / 2, long / 2, -0.04, -0.015, 0.09, 0.1, GILT)]
    many = round(long / 1.4)
    for i in range(many):
        x = (i - (many - 1) / 2) * long / many
        if any(abs(x - s) < 0.75 for s in spare):
            continue
        q += [b(0.98, 0.2, 0.012, x, -0.29, 0.092, LAPIS), b(0.16, 0.16, 0.03, x, -0.27, 0.095, GILT, turn=[0, 0, 45]), b(0.09, 0.3, 0.05, x + long / many / 2, -0.35, 0.1, OAK_DARK)]
    return q


BAG["lib_hall_front_north"] = prop(front(34.1, (0,)))
BAG["lib_hall_front_side"] = prop(front(10.8))
CURL = arc(0.5, -0.5, 0.5, 180, 90, 8)
def bracket(sx): # From a column out to the beam
    path = [[sx * (0.09 + p[0] * 1.3), p[1] * 1.3 - 0.02, 0] for p in CURL]
    ring = [[sx * (0.32 + 0.13 * math.cos(a * math.pi / 5)), -0.2 + 0.13 * math.sin(a * math.pi / 5), 0] for a in range(11)]
    small = [[sx * (0.6 + 0.07 * math.cos(a * math.pi / 4)), -0.12 + 0.07 * math.sin(a * math.pi / 4), 0] for a in range(9)]
    return [tube([[p[0], p[1] + 1.4, 0] for p in path], 0.022, IRON_PAINT, y=2.26, sides=5), tube([[p[0], p[1] + 1.4, 0] for p in ring], 0.013, IRON_PAINT, y=2.26, sides=4), tube([[p[0], p[1] + 1.4, 0] for p in small], 0.012, IRON_PAINT, y=2.26, sides=4)]
COLUMN = [hit(0.24, 3.7, 0.24, 0, 0, 0), lathe([[0.19, 0], [0.19, 0.1], [0.15, 0.13], [0.15, 0.55], [0.17, 0.58], [0.1, 0.64], [0.075, 0.72], [0.062, 3.2], [0.09, 3.24], [0.07, 3.28], [0.13, 3.5], [0.16, 3.55], [0.16, 3.66]], 0, 0, 0, IRON_PAINT, sides=12),
          cyl(0.2, 0.03, 0, 3.225, 0, GILT), cyl(0.31, 0.03, 0, 0.555, 0, GILT)]
BAG["lib_hall_column"] = prop(COLUMN + bracket(-1) + bracket(1))
BAG["lib_hall_rib"] = prop([b(0.16, 0.14, 2.62, 0, 0, 0, OAK), b(0.24, 0.05, 2.62, 0, 0.1, 0, OAK_DARK), b(0.05, 0.02, 2.5, 0, -0.015, 0, GILT)])
BAG["lib_hall_globe"] = prop([cyl(0.2, 0.03, 0, 0.47, 0, BRASS), cyl(0.025, 0.2, 0, 0.29, 0, BRASS), lathe([[0.05, 0], [0.09, 0.02], [0.06, 0.07]], 0, 0.25, 0, BRASS, sides=12), sph(0.27, 0.25, 0.27, 0, 0.02, 0, OPAL, sides=14), cyl(0.035, 0.03, 0, 0, 0, BRASS)])
BAG["lib_hall_post_lamp"] = prop([lathe([[0.075, 0], [0.075, 0.05], [0.035, 0.1], [0.028, 0.62], [0.05, 0.66], [0.075, 0.74], [0.09, 0.76]], 0, 0, 0, IRON_PAINT, sides=10), sph(0.3, 0.3, 0.3, 0, 0.74, 0, OPAL, sides=16), lathe([[0.05, 0], [0.03, 0.03], [0.012, 0.09]], 0, 1.03, 0, BRASS, sides=8)])


# Wall cases. The ladders' rail is one length, so that they can roll past every case.
BAG["lib_hall_case"] = case(3, 9)
BAG["lib_hall_case_tall"] = case(3, 11)
BAG["lib_hall_rail"] = prop([tube([[-5.85, 2.6, 0.25], [5.85, 2.6, 0.25]], 0.014, BRASS)] + [tube([[x, 2.6, 0.16], [x, 2.6, 0.25]], 0.01, BRASS, sides=6) for x in (-5.8, -4.0, -2.2, -1.8, 0, 1.8, 2.2, 4.0, 5.8)]
    + [sph(0.045, 0.045, 0.045, x, 2.578, 0.25, BRASS, sides=8) for x in (-5.86, 5.86)])
BAG["lib_hall_case_post"] = prop([hit(0.36, 3.4, 0.34, 0, 0, 0), b(0.36, 3.42, 0.24, 0, 0, -0.05, OAK), b(0.4, 0.28, 0.32, 0, 0, 0, OAK_DARK), b(0.22, 2.6, 0.02, 0, 0.5, 0.075, OAK_DARK), b(0.17, 2.5, 0.02, 0, 0.55, 0.08, OAK), b(0.4, 0.06, 0.32, 0, 3.4, 0, OAK_DARK)])
BAG["lib_hall_class_plate"] = prop([b(1.5, 0.2, 0.02, 0, 0, 0, BRASS), b(1.42, 0.13, 0.004, 0, 0.035, 0.011, LAPIS_DARK)], script="lib/hall_words", merge=True)


# The reading tables. North is at -X once they are turned.
def leg(x, z): return lathe([[0.05, 0], [0.055, 0.03], [0.035, 0.06], [0.05, 0.14], [0.062, 0.3], [0.045, 0.4], [0.06, 0.44], [0.06, 0.46], [0.04, 0.5], [0.055, 0.56]], x, 0, z, "lib_oak", sides=10)
LONG = 5.5
table = [hit(LONG, 0.06, 1.25, 0, 0.7, 0), hit(0.24, 0.7, 0.9, -2.4, 0, 0), hit(0.24, 0.7, 0.9, 2.4, 0, 0), hit(0.24, 0.7, 0.9, 0, 0, 0),
         b(LONG, 0.035, 1.25, 0, 0.725, 0, OAK, r=0.012), b(LONG - 0.06, 0.02, 1.19, 0, 0.707, 0, OAK_DARK), b(LONG - 0.24, 0.12, 1.02, 0, 0.588, 0, OAK), b(LONG - 0.2, 0.015, 1.06, 0, 0.588, 0, OAK_DARK),
         b(LONG - 0.3, 0.05, 0.16, 0, 0.76, 0, OAK_DARK), b(LONG - 0.34, 0.012, 0.12, 0, 0.81, 0, OAK), b(LONG - 0.6, 0.05, 0.1, 0, 0.1, 0, OAK_DARK)]
for x in (-2.4, 0, 2.4):
    table += [leg(x, -0.36), leg(x, 0.36), b(0.1, 0.06, 0.9, x, 0.08, 0, OAK_DARK)]
for x in SEATS:
    for side in (-1, 1):
        table += [b(0.6, 0.004, 0.42, x, 0.76, side * 0.37, LAPIS), b(0.62, 0.0025, 0.44, x, 0.76, side * 0.37, GILT_FLAT)]
        table += [b(0.2, 0.012, 0.035, x + 0.42 * side, 0.76, side * 0.2, OAK_DARK), b(0.012, 0.01, 0.17, x + 0.42 * side, 0.77, side * 0.2, "#c9a030 r0.5", turn=[0, 90, 0])] # A tray with a pencil
        table += [b(0.055, 0.002, 0.036, x, 0.7365, side * 0.6265, BRASS, turn=[90, 0, 0])]
BAG["lib_hall_table"] = prop(table, script="lib/hall_table", lods=True)

chair = [hit(0.44, 0.46, 0.42, 0, 0, 0), b(0.45, 0.045, 0.43, 0, 0.415, 0, "lib_oak"), b(0.4, 0.035, 0.38, 0, 0.455, 0.005, "lib_leather", r=0.015)]
for sx in (-1, 1):
    chair += [b(0.04, 0.42, 0.04, sx * 0.195, 0, 0.18, "lib_oak"), b(0.04, 0.45, 0.045, sx * 0.195, 0, -0.195, "lib_oak", turn=[-4, 0, 0]), b(0.04, 0.5, 0.035, sx * 0.195, 0.43, -0.235, "lib_oak", turn=[8, 0, 0]), b(0.025, 0.03, 0.36, sx * 0.195, 0.16, 0, "lib_oak")]
chair += [b(0.4, 0.13, 0.025, 0, 0.8, -0.27, "lib_oak", turn=[8, 0, 0]), b(0.36, 0.04, 0.02, 0, 0.53, -0.222, "lib_oak", turn=[8, 0, 0])] + [b(0.05, 0.25, 0.014, x, 0.56, -0.243, "lib_oak", turn=[8, 0, 0]) for x in (-0.1, 0, 0.1)]
chair += [b(0.36, 0.02, 0.025, 0, 0.2, 0.18, "lib_oak"), b(0.06, 0.004, 0.04, 0, 0.865, -0.262, BRASS, turn=[98, 0, 0])]
BAG["lib_hall_chair"] = prop(chair, seats=[{"at": [0, 0.49, 0], "size": [0.46, 0.95, 0.46]}])
BAG["lib_hall_lamps"] = prop(script="lib/hall_lamps")
BAG["lib_hall_night"] = prop(script="lib/hall_night")
BAG["lib_hall_shh"] = prop(script="lib/hall_shh")

# Left things
BAG["lib_hall_spectacles"] = prop([hit(0.14, 0.03, 0.12, 0, 0, 0)], models=[model("round_spectacles", 0, 0, 0)])
BAG["lib_hall_glove"] = prop([b(0.085, 0.014, 0.11, 0, 0, 0, "#5a2a2e r0.95", r=0.006), b(0.075, 0.016, 0.05, 0, 0, 0.07, "#6a3438 r0.95", r=0.007), b(0.022, 0.012, 0.06, 0.055, 0, 0.0, "#5a2a2e r0.95", r=0.005, turn=[0, -35, 0])]
    + [b(0.018, 0.012, 0.07 - abs(i - 1.3) * 0.008, -0.031 + i * 0.0205, 0, -0.082, "#5a2a2e r0.95", r=0.005, turn=[0, 6 - i * 4, 0]) for i in range(4)])
BAG["lib_hall_rest"] = prop([b(0.34, 0.012, 0.22, 0, 0, 0, "lib_oak_loose"), b(0.34, 0.012, 0.26, 0, 0.07, -0.02, "lib_oak_loose", turn=[38, 0, 0]), b(0.34, 0.03, 0.014, 0, 0.012, 0.096, "lib_oak_loose"), b(0.3, 0.12, 0.012, 0, 0.01, -0.09, "lib_oak_dark_loose")], script="lib/hall_rest")
BAG["lib_hall_stool"] = prop([hit(0.34, 0.3, 0.34, 0, 0, 0), cyl(0.36, 0.03, 0, 0.27, 0, "lib_oak_loose"), cyl(0.3, 0.02, 0, 0.3, 0, "lib_leather_loose")] + [b(0.03, 0.28, 0.03, x * 0.12, 0, z * 0.12, "lib_iron_loose") for x in (-1, 1) for z in (-1, 1)])


# Fire and armchairs
def mantel():
    q = [hit(2.4, 4.08, 0.42, 0, 0, 0.21), hit(2.3, 0.05, 0.7, 0, 0, 0.7)]
    q += [bar(-1.2, -0.56, 0, 4.08, 0, 0.42, STONE), bar(0.56, 1.2, 0, 4.08, 0, 0.42, STONE), bar(-0.56, 0.56, 0.96, 4.08, 0, 0.42, STONE)]
    q += [bar(-0.56, 0.56, 0, 0.96, 0, 0.05, "#191613 r1"), bar(-0.56, -0.5, 0, 0.96, 0.05, 0.4, "#2a2420 r1"), bar(0.5, 0.56, 0, 0.96, 0.05, 0.4, "#2a2420 r1"), bar(-0.56, 0.56, 0, 0.03, 0, 0.42, "#2a2420 r1")]
    q += [bar(-1.15, 1.15, 0, 0.05, 0.42, 1.05, "#22304c r0.35"), bar(-1.19, 1.19, 0, 0.035, 0.42, 1.09, STONE)] # The hearth
    for sx in (-1, 1):
        q += [bar(sx * 0.84 - 0.2, sx * 0.84 + 0.2, 0, 1.1, 0.42, 0.52, CREAM), bar(sx * 0.84 - 0.23, sx * 0.84 + 0.23, 0, 0.16, 0.42, 0.56, CREAM), bar(sx * 0.84 - 0.13, sx * 0.84 + 0.13, 0.25, 0.98, 0.5, 0.535, LAPIS),
              bar(sx * 0.84 - 0.23, sx * 0.84 + 0.23, 1.06, 1.12, 0.42, 0.57, GILT), bar(sx * 0.6 - 0.04, sx * 0.6 + 0.04, 0.05, 1.0, 0.42, 0.47, "lib_brass")]
    q += [bar(-0.64, 0.64, 0.94, 1.02, 0.42, 0.475, "lib_brass"), bar(-1.08, 1.08, 1.12, 1.3, 0.42, 0.54, CREAM), bar(-1.16, 1.16, 1.3, 1.35, 0.42, 0.62, CREAM), bar(-1.24, 1.24, 1.35, 1.41, 0.38, 0.7, OAK_DARK)]
    q += [b(0.3, 0.12, 0.03, 0, 1.15, 0.545, GILT), bar(-1.2, 1.2, 3.86, 4.08, 0.42, 0.5, OAK_DARK)]
    for sx in (-1, 1): # Fire dogs
        q += [b(0.03, 0.05, 0.3, sx * 0.24, 0.09, 0.22, "#1b1a19 r0.6 m0.5"), lathe([[0.03, 0], [0.018, 0.05], [0.018, 0.22], [0.035, 0.26], [0.01, 0.31]], sx * 0.24, 0.03, 0.39, "lib_brass", sides=8)]
    q += [lathe([[0.16, 0], [0.19, 0.3], [0.2, 0.32]], -0.95, 0.05, 0.82, "#6a4a2c r0.9", sides=12)] + [cyl(0.075, 0.42, -0.95 + dx, 0.12, 0.82 + dz, "#4a3526 r0.95", turn=[t, 0, u]) for dx, dz, t, u in ((-0.06, 0, 6, 8), (0.05, 0.05, -5, -8), (0.02, -0.07, -7, 4))]
    q += [b(0.22, 0.02, 0.16, 0.95, 0.05, 0.8, "#1b1a19 r0.6 m0.5"), cyl(0.02, 0.7, 0.95, 0.05, 0.74, "lib_brass"), b(0.2, 0.015, 0.02, 0.95, 0.68, 0.76, "lib_brass")]
    q += [cyl(0.012, 0.6, 0.95 + dx, 0.1, 0.79, "#1b1a19 r0.6 m0.5") for dx in (-0.08, 0, 0.08)] + [b(0.09, 0.12, 0.02, 0.87, 0.07, 0.79, "#1b1a19 r0.6 m0.5"), b(0.08, 0.13, 0.03, 1.03, 0.07, 0.79, "#3a2a1c r1")]
    return q


BAG["lib_hall_fire"] = prop(mantel(), script="lib/hall_fire")
BAG["lib_hall_picture"] = prop(script="lib/hall_picture")
LEATHER_CHAIR = [hit(0.8, 0.42, 0.75, 0, 0, 0), hit(0.8, 0.7, 0.16, 0, 0.4, -0.36), b(0.84, 0.24, 0.8, 0, 0.13, 0, LEATHER, r=0.05), b(0.52, 0.13, 0.6, 0, 0.35, 0.07, LEATHER, r=0.05), b(0.74, 0.72, 0.17, 0, 0.34, -0.36, LEATHER, r=0.07, turn=[-9, 0, 0])]
for sx in (-1, 1):
    LEATHER_CHAIR += [b(0.16, 0.3, 0.74, sx * 0.35, 0.33, 0.02, LEATHER, r=0.06), cyl(0.15, 0.03, sx * 0.35, 0.49, 0.385, BRASS, turn=[90, 0, 0])]
    LEATHER_CHAIR += [lathe([[0.02, 0], [0.032, 0.05], [0.025, 0.13]], sx * 0.33, 0, z, OAK_DARK, sides=8) for z in (0.32, -0.32)]
BAG["lib_hall_armchair"] = prop(LEATHER_CHAIR, seats=[{"at": [0, 0.47, 0.08], "size": [0.84, 1.05, 0.86]}])
BAG["lib_hall_side_table"] = prop([hit(0.44, 0.6, 0.44, 0, 0, 0), cyl(0.46, 0.025, 0, 0.575, 0, "lib_oak"), lathe([[0.17, 0], [0.15, 0.04], [0.04, 0.09], [0.03, 0.3], [0.05, 0.36], [0.03, 0.42], [0.06, 0.575]], 0, 0, 0, "lib_oak_dark", sides=12),
                                       b(0.13, 0.03, 0.2, 0.02, 0.6, 0.0, "#34453f r0.7", turn=[0, 25, 0]), b(0.12, 0.025, 0.18, 0.02, 0.63, 0.01, "#6e2a22 r0.7", turn=[0, 8, 0])])
def rug(w, d): return prop([b(w, 0.01, d, 0, 0.002, 0, CARPET), b(w - 0.2, 0.003, d - 0.2, 0, 0.011, 0, GILT_FLAT), b(w - 0.28, 0.004, d - 0.28, 0, 0.0115, 0, CARPET), b(w - 0.7, 0.003, d - 0.7, 0, 0.0145, 0, "#8a7a58 r1"), b(w - 0.74, 0.004, d - 0.74, 0, 0.015, 0, CARPET)], merge=True)
BAG["lib_hall_rug_hearth"] = rug(3.3, 2.3)
BAG["lib_hall_rug_tables"] = rug(9.7, 7.4)
BAG["lib_hall_runner_long"] = rug(33.0, 1.3)
BAG["lib_hall_runner_side"] = rug(7.6, 1.3)

# Chandeliers: two rings of opal globes on chains.
def chandelier():
    q = [lathe([[0.03, 0], [0.09, 0.05], [0.13, 0.14], [0.07, 0.24], [0.05, 0.3], [0.05, 1.05], [0.1, 1.12], [0.04, 1.25]], 0, 0.1, 0, BRASS, sides=12), cyl(0.022, 2.35, 0, 1.3, 0, IRON_PAINT), lathe([[0.03, 0], [0.16, 0.08], [0.18, 0.12]], 0, 3.53, 0, BRASS, sides=12)]
    for r, y, n in ((1.25, 0.42, 16), (0.72, 0.95, 10)):
        rim = [[r * math.cos(a * math.pi * 2 / 32), 0.04, r * math.sin(a * math.pi * 2 / 32)] for a in range(33)]
        q += [tube(rim, 0.035, BRASS, y=y - 0.04, sides=6), tube([[p[0] * 0.985, p[1], p[2] * 0.985] for p in rim], 0.02, IRON_PAINT, y=y + 0.04, sides=4)]
        for i in range(n // 2):
            a = i * math.pi * 4 / n
            q.append(tube([[0, 0.5 if r > 1 else 0.3, 0], [r * math.cos(a), 0, r * math.sin(a)]], 0.012, IRON_PAINT, y=y, sides=4))
    return q


BAG["lib_hall_chandelier"] = prop(chandelier(), script="lib/hall_chandelier")
BAG["lib_hall_switch"] = prop([b(0.16, 0.24, 0.015, 0, -0.12, 0.0075, BRASS)], script="lib/hall_switch")

# The clock on the gallery's edge. Its face looks south, and its works north.
def clock():
    q = [hit(1.5, 1.3, 0.3, 0, -0.05, 0)]
    q += [b(1.9, 0.14, 0.3, 0, -0.5, 0.03, OAK_DARK), b(1.7, 0.36, 0.26, 0, -0.38, 0.02, OAK), b(1.62, 0.04, 0.3, 0, -0.04, 0.02, GILT), b(1.3, 0.2, 0.02, 0, -0.3, 0.155, LAPIS_DARK), b(1.34, 0.24, 0.012, 0, -0.32, 0.15, GILT)]
    for sx in (-1, 1):
        q += [prism([[0, 0], [sx * 0.34, 0], [sx * 0.33, 0.1], [sx * 0.2, 0.2], [sx * 0.24, 0.42], [sx * 0.12, 0.5], [sx * 0.08, 0.8], [0, 0.86]][::sx], 0.18, sx * 0.55, 0, 0.0, OAK),
              cyl(0.2, 0.2, sx * 0.74, 0.02, 0.0, OAK_DARK, turn=[90, 0, 0]), cyl(0.09, 0.23, sx * 0.74, 0.02, 0.0, GILT, turn=[90, 0, 0])]
    ring = [[0.7, 0], [0.72, 0.03], [0.69, 0.09], [0.62, 0.11], [0.6, 0.08], [0.6, 0.0]]
    c = 0.6
    q += [lathe(ring, 0, c - 0.055, 0.1, GILT, sides=40, turn=[90, 0, 0]), cyl(1.4, 0.14, 0, c - 0.07, 0.03, OAK_DARK, turn=[90, 0, 0]), cyl(1.24, 0.02, 0, c - 0.01, 0.112, "#ece2c8 r0.5 g0.12", turn=[90, 0, 0])]
    for i in range(60):
        a = i * math.pi / 30
        big = i % 5 == 0
        r = 0.545
        q.append(b(0.022 if big else 0.007, 0.05 if big else 0.028, 0.004, math.sin(a) * r, c + math.cos(a) * r - (0.025 if big else 0.014), 0.124, "#1b1a19 r0.6", turn=[0, 0, -i * 6]))
    # The works, behind
    q += [cyl(1.1, 0.01, 0, c - 0.005, -0.045, "#8a7a4a r0.4 m0.7", turn=[90, 0, 0])]
    return q


BAG["lib_hall_clock"] = prop(clock(), script="lib/hall_clock")
BAG["lib_hall_radiator"] = prop([hit(1.5, 0.75, 0.2, 0, 0, 0), b(1.46, 0.04, 0.05, 0, 0.12, 0, "#a8956a r0.5 m0.5"), b(1.46, 0.04, 0.05, 0, 0.62, 0, "#a8956a r0.5 m0.5")] + [b(0.055, 0.62, 0.15, -0.68 + i * 0.085, 0.08, 0, "#b3a075 r0.45 m0.5", r=0.02) for i in range(0)]
    + [q for i in range(17) for q in (cyl(0.06, 0.58, -0.68 + i * 0.085, 0.1, 0.045, "#a8956a r0.5 m0.5"), cyl(0.06, 0.58, -0.68 + i * 0.085, 0.1, -0.045, "#a8956a r0.5 m0.5"))][:0]
    + [prism([[-0.075, 0], [0.075, 0], [0.085, 0.06], [0.085, 0.58], [0.05, 0.66], [-0.05, 0.66], [-0.085, 0.58], [-0.085, 0.06]], 0.062, -0.68 + i * 0.085, 0.06, 0, "#a8956a r0.5 m0.5", turn=[0, 90, 0]) for i in range(17)]
    + [cyl(0.03, 0.14, 0.78, 0.0, 0, "#8a7a56 r0.5 m0.5"), cyl(0.03, 0.12, -0.72, 0.0, 0, "#8a7a56 r0.5 m0.5")], script="lib/hall_radiator")

BAG["lib_hall_newspapers"] = prop([hit(3.0, 1.75, 0.2, 0, 0, -0.14), hit(0.95, 0.95, 0.56, 0, 0, 0.3)]
    + [b(0.07, 1.8, 0.07, sx * 1.46, 0, -0.14, OAK) for sx in (-1, 1)] + [b(0.12, 0.06, 0.42, sx * 1.46, 0, -0.08, OAK_DARK) for sx in (-1, 1)] + [sph(0.09, 0.09, 0.09, sx * 1.46, 1.8, -0.14, BRASS, sides=10) for sx in (-1, 1)]
    + [b(2.9, 0.07, 0.03, 0, 1.68, -0.2, OAK), b(2.9, 0.05, 0.04, 0, 0.3, -0.14, OAK), b(2.86, 0.02, 0.2, 0, 1.0, -0.2, OAK), b(0.7, 0.13, 0.02, 0, 1.79, -0.2, OAK_DARK)]
    # A slope to read them on
    + [b(0.06, 0.74, 0.06, sx * 0.4, 0.0, 0.52, OAK) for sx in (-1, 1)] + [b(0.06, 1.0, 0.06, sx * 0.4, 0.0, 0.06, OAK) for sx in (-1, 1)] + [b(0.8, 0.05, 0.04, 0, 0.2, 0.52, OAK), b(0.92, 0.035, 0.74, 0, 0.94, 0.3, OAK, turn=[38, 0, 0]), b(0.92, 0.035, 0.025, 0, 0.715, 0.6, OAK_DARK)], script="lib/hall_newspapers")
BAG["lib_hall_dictionary"] = prop([hit(0.8, 1.05, 0.5, 0, 0, 0), b(0.7, 0.07, 0.5, 0, 0, 0, "lib_oak_dark"), b(0.56, 0.05, 0.4, 0, 0.07, 0, "lib_oak"), lathe([[0.13, 0], [0.15, 0.04], [0.07, 0.1], [0.06, 0.2], [0.09, 0.42], [0.05, 0.6], [0.06, 0.66], [0.13, 0.74]], 0, 0.12, 0, "lib_oak", sides=14),
    b(0.86, 0.03, 0.56, 0, 0.98, 0, "lib_oak", turn=[24, 0, 0]), b(0.86, 0.035, 0.025, 0, 0.885, 0.262, "lib_oak_dark", turn=[24, 0, 0])], script="lib/hall_dictionary")
BAG["lib_hall_bust"] = prop([hit(0.44, 1.7, 0.44, 0, 0, 0), b(0.5, 0.12, 0.5, 0, 0, 0, STONE), b(0.4, 0.9, 0.4, 0, 0.12, 0, STONE), b(0.5, 0.05, 0.5, 0, 1.02, 0, STONE), b(0.24, 0.1, 0.01, 0, 0.72, 0.2, BRASS)], models=[model("marble_bust_01", 0, 1.1, 0, scale=1.15)], script="lib/hall_bust")
BAG["lib_hall_bust_veiled"] = prop([hit(0.44, 1.7, 0.44, 0, 0, 0), b(0.5, 0.12, 0.5, 0, 0, 0, STONE), b(0.4, 0.9, 0.4, 0, 0.12, 0, STONE), b(0.5, 0.05, 0.5, 0, 1.02, 0, STONE), b(0.24, 0.1, 0.01, 0, 0.72, 0.2, BRASS)], models=[{"scene": "res://art/models/rome_bust/rome_bust.glb", "at": [0, 1.07, 0], "scale": 0.95}], script="lib/hall_bust")
BAG["lib_hall_bench"] = prop([hit(1.9, 0.44, 0.5, 0, 0, 0), b(1.9, 0.08, 0.5, 0, 0.32, 0, OAK, r=0.012), b(1.84, 0.07, 0.46, 0, 0.4, 0, LEATHER, r=0.03)] + [b(0.08, 0.32, 0.42, x, 0, 0, OAK_DARK) for x in (-0.8, 0.8)] + [b(1.55, 0.06, 0.05, 0, 0.12, 0, OAK_DARK)],
    seats=[{"at": [x, 0.47, 0], "size": [0.8, 0.8, 0.5]} for x in (-0.46, 0.46)])
BAG["lib_hall_echo"] = prop([cyl(0.9, 0.004, 0, 0.001, 0, "#22355c r0.4"), cyl(0.82, 0.004, 0, 0.0025, 0, "#b08c46 r0.35 m0.8"), cyl(0.74, 0.004, 0, 0.004, 0, "#22355c r0.4")]
    + [prism([[-0.075, 0], [0.075, 0], [0, 0.34]], 0.004, math.sin(a * math.pi / 4) * 0.16, 0.0075 - 0.17, math.cos(a * math.pi / 4) * 0.16, "#b08c46 r0.35 m0.8", turn=[90, a * 45, 0]) for a in range(0)] + [b(0.5, 0.004, 0.09, 0, 0.0055, 0, "#b08c46 r0.35 m0.8", turn=[0, a * 45, 0]) for a in range(4)] + [cyl(0.2, 0.004, 0, 0.0075, 0, "#22355c r0.4")], script="lib/hall_echo", merge=True)


def place():
    p, up, lights = [], [], []
    def low(id, kind, x, z, yaw=0, **k): p.append(P("hall_" + id, "lib_hall_" + kind, x, z, yaw, **k))
    def high(id, kind, x, z, yaw=0, **k): up.append(P("hall_" + id, "lib_hall_" + kind, x, z, yaw, **k))
    # Architecture
    high("coffers", "coffers", 0, MID, y=CEILING - LIFT - DROP)
    high("sky", "sky", 0, MID, y=CEILING - LIFT - 0.03, width=SKY_SIZE[0] - 0.3, depth=SKY_SIZE[1] - 0.3)
    high("entablature", "entablature", 0, MID, y=ENT_AT - LIFT, side=SIDE, north=NORTH - MID, south=SOUTH - MID)
    low("pilaster", "pilaster", -18, SOUTH, 180, rep=(10, 1, 4, 0))
    low("window_trim", "window_trim", WINDOWS[0], SOUTH, 180, rep=(9, 1, 4, 0))
    high("front_north", "front_north", 0, 4.1, y=0)
    high("front_west", "front_side", -17, 9.5, 90, y=0); high("front_east", "front_side", 17, 9.5, -90, y=0)
    for i, x in enumerate((-16.82, -12.2, -8.3, 8.3, 12.2, 16.82)):
        low(f"column_{i + 1}", "column", x, 3.92)
    for i, (x, z) in enumerate(((-17.18, 9.5), (-17.18, 14.4), (17.18, 9.5), (17.18, 14.4))):
        low(f"column_side_{i + 1}", "column", x, z, 90)
    low("rib", "rib", -16, 2.72, y=3.96, rep=(17, 1, 2, 0))
    low("rib_west", "rib", -18.45, 5.3, 90, y=3.96, rep=(1, 5, 0, 2.1)); low("rib_east", "rib", 18.45, 5.3, 90, y=3.96, rep=(1, 5, 0, 2.1))
    low("globe", "globe", -15, 2.72, y=3.55, rep=(6, 1, 6, 0))
    low("globe_west", "globe", -18.4, 6.35, y=3.55, rep=(1, 2, 0, 4.2)); low("globe_east", "globe", 18.4, 6.35, y=3.55, rep=(1, 2, 0, 4.2))
    for i, (x, z) in enumerate(((-16.99, 4.08), (-8.5, 4.05), (8.5, 4.05), (16.99, 4.08), (-17.05, 9.5), (17.05, 9.5))):
        high(f"post_{i + 1}", "post_lamp", x, z, y=1.02)
        lights += on(HIGH, glow(f"hall_post_{i + 1}", x, z, 2.2, 0.7, 5))
    # Cases
    def cased(id, kind, x, z, yaw, storey, number, real=True, title=None, **k):
        put = high if storey else low
        rows = 11 if kind == "case_tall" else 9
        put(id, kind, x, z, yaw, bays=3, shelves=rows, number=number, **({"case_id": "hall_" + id, "high_every": 4} if real else {}), **k)
    for side, x, yaw in (("west", -19.62, 90), ("east", 19.62, -90)):
        for i in range(3):
            z = 12.6 - 4 * i if side == "west" else 4.6 + 4 * i # Left to right as one reads them
            cased(f"{side}_{i + 1}", "case", x, z, yaw, LOW, 1 + i + (10 if side == "east" else 0))
            cased(f"gallery_{side}" if i == 1 else f"high_{side}_{i + 1}", "case_tall", x, z, yaw, HIGH, 21 + i + (10 if side == "east" else 0), i == 1)
        for put, name in ((low, ""), (high, "high_")):
            put(f"{name}post_{side}_1", "case_post", x, 6.6, yaw); put(f"{name}post_{side}_2", "case_post", x, 10.6, yaw)
            put(f"{name}rail_{side}", "rail", x, 8.6, yaw)
        p.append(P(f"hall_ladder_{side}", "lib_core_ladder", x, 8.6, yaw, reach=5.4, start=1.0 if side == "west" else -1.6))
        up.append(P(f"hall_ladder_{side}_high", "lib_core_ladder", x, 8.6, yaw, reach=5.4, start=-2.0 if side == "west" else 1.6))
        letter = "A    NOVELS" if side == "west" else "B    POEMS, PLAYS & ESSAYS"
        low(f"class_{side}", "class_plate", x + (0.3 if side == "west" else -0.3), 8.6, yaw, y=3.62, says=letter)
        high(f"class_{side}_high", "class_plate", x + (0.3 if side == "west" else -0.3), 8.6, yaw, y=4.36, says="C    GHOSTS, MARVELS & DETECTION")
    cased("north_west", "case", -17.2, 1.6, 0, LOW, 41, False); cased("north_east", "case", 17.4, 1.6, 0, LOW, 42, False)
    for i, x in enumerate((-17.2, -10.6, 5.6, 10.4, 17.4)):
        cased(f"high_north_{i + 1}", "case_tall", x, 1.6, 0, HIGH, 51 + i, False)
    # Tables, chairs and lamps
    for n, x in enumerate(TABLES):
        low(f"table_{n + 1}", "table", x, TABLE_Z, -90, first=n * 8 + 1)
        for i in range(8):
            side = -1 if i < 4 else 1
            seat = n * 8 + i + 1
            low(f"chair_{seat:02}", "chair", x + side * (0.86 + 0.05 * ((seat * 7) % 3 - 1)), TABLE_Z + SEATS[i % 4], -side * 90 + ((seat * 13) % 9 - 4), **{})
            if seat != NIGHT and i < 4 and not (n == 3):
                lights += [glow(f"hall_table_{n + 1}_{i + 1}", x, TABLE_Z + SEATS[i], 1.16, 0.45, 2.6)]
    low("rug_west", "rug_tables", -12.3, TABLE_Z); low("rug_east", "rug_tables", 12.3, TABLE_Z)
    low("lamps", "lamps", 0, TABLE_Z, y=0.82, tables=TABLES, places=SEATS, dark=[2, 7, 12, 13, 14, 15, 21], reader=12)
    night = TABLES[3]
    low("night", "night", night + 0.37, TABLE_Z + SEATS[0], 90, y=0.765)
    low("shh", "shh", 0, TABLE_Z)
    def on_table(id, kind, seat, dx=0.0, dz=0.0, yaw=0, **k):
        n, i = divmod(seat - 1, 8)
        side = -1 if i < 4 else 1
        low(id, kind, TABLES[n] + side * (0.4 + dx), TABLE_Z + SEATS[i % 4] + dz, side * 90 + yaw, y=0.765, **k)
    on_table("rest_1", "rest", 6, 0.0); on_table("rest_2", "rest", 20); on_table("rest_3", "rest", 44)
    on_table("spectacles", "spectacles", 11, 0.05, 0.1, 20); on_table("glove", "glove", 39, 0.02, -0.3, 30)
    def paper(id, x, z, yaw=0, y=0.0, **k): p.append(P("hall_" + id, "document", x, z, yaw, y=y, **k))
    paper("note_seat", TABLES[1] - 0.42, TABLE_Z + SEATS[3], -78, 0.767, text="lib_hall/seat_12")
    paper("note_word", 0.4, 14.4, 172, 1.0, text="lib_hall/serendipity")
    paper("note_found", TABLES[5] + 0.38, TABLE_Z + SEATS[1] - 0.05, 84, 0.767, text="lib_hall/left_note")
    # Fires
    for side, x, work, long in (("west", -10.5, "reader", 0.92), ("east", 10.4, "librarian", 0.92)):
        low(f"fire_{side}", "fire", x, 1.4, lit=side == "west")
        low(f"picture_{side}", "picture", x, 1.83, y=2.32, work=work, tall=1.0)
        low(f"rug_{side}_hearth", "rug_hearth", x, 3.75)
        low(f"armchair_{side}_1", "armchair", x - 1.2, 3.75, 155); low(f"armchair_{side}_2", "armchair", x + 1.2, 3.75, 205)
        low(f"side_table_{side}", "side_table", x + (1.95 if side == "west" else -1.95), 3.55)
    paper("note_fire", -9.85, 2.0, 0, 1.412, text="lib_hall/fires")
    # Chandeliers, clock, windows
    for i, x in enumerate((-12.3, 12.3)):
        high(f"chandelier_{i + 1}", "chandelier", x, 9.1, y=CEILING - LIFT - DROP - 3.66)
        lights += on(HIGH, glow(f"hall_chandelier_{i + 1}", x, 9.1, 2.1, 1.0, 9))
    low("switch", "switch", 12.35, 1.4, y=1.3)
    high("clock", "clock", 0, 4.17, y=0.12)
    low("radiator", "radiator", WINDOWS[0], 14.62, 180, rep=(9, 1, 4, 0))
    low("newspapers", "newspapers", -3.9, 13.95, 180); low("dictionary", "dictionary", 0, 13.2, 180)
    low("bench_1", "bench", 3.9, 13.2); low("bust_1", "bust", 6.05, 14.1, 180, says="A Reader", remark="A reader, unnamed. Her nose is worn smooth from being patted for luck."); low("bust_2", "bust_veiled", -6.05, 14.1, 180, says="A Listener", remark="A veil, cut from the same stone as the face behind it.")
    low("bust_3", "bust_veiled", 18.0, 14.2, 180, says="A Listener", remark="A veil, cut from the same stone as the face behind it."); low("bust_4", "bust", -18.0, 14.2, 180, says="A Reader", remark="A reader, unnamed. Her nose is worn smooth from being patted for luck.")
    high("runner_north", "runner_long", 0, 2.75); high("runner_west", "runner_side", -18.25, 8.0, 90); high("runner_east", "runner_side", 18.25, 8.0, 90)
    high("bench_west", "bench", -18.4, 14.3, 180); high("bench_east", "bench", 18.4, 14.3, 180)
    high("echo", "echo", -18.25, 12.9)
    up.append(P("hall_note_echo", "document", -17.35, 14.83, 180, y=1.45, text="lib_hall/echo", standing=True, fixed=True))
    p.append(P("hall_note_rules", "document", -2.9, 1.42, 0, y=1.55, text="lib_hall/rules", standing=True, fixed=True))
    # Light that washes the ceiling and the painting
    for i, (x, z) in enumerate(((-4, 5), (4, 5), (-4, 11), (4, 11))):
        lights += on(HIGH, glow(f"hall_sky_{i + 1}", x, z, 3.6, 0.5, 5.5))
    return {"props": on(LOW, *p) + on(HIGH, *up), "lights": lights}


VIEWS = [
    {"name": "arrival", "level": 28, "at": [0, 1.67, 1.9], "yaw": 180, "pitch": 14}, {"name": "north", "level": 28, "at": [0, 1.67, 14.2], "yaw": 0, "pitch": 14},
    {"name": "west_end", "level": 28, "at": [-17.9, 1.67, 13.6], "yaw": 295, "pitch": 8}, {"name": "east_end", "level": 28, "at": [14, 1.67, 3.2], "yaw": 135, "pitch": 8},
    {"name": "gallery_west", "level": 29, "at": [-17.7, 1.67, 3.4], "yaw": 250, "pitch": -8}, {"name": "gallery_view", "level": 29, "at": [4, 1.67, 3.4], "yaw": 150, "pitch": -14},
    {"name": "ceiling", "level": 28, "at": [0, 1.67, 9.5], "yaw": 180, "pitch": 80}, {"name": "tables", "level": 28, "at": [-7.4, 1.67, 13], "yaw": 60, "pitch": -12},
    {"name": "seat", "level": 28, "at": [-14.0, 1.25, 8.4], "yaw": 90, "pitch": -12}, {"name": "night", "level": 28, "at": [10.0, 1.5, 7.6], "yaw": 100, "pitch": -28},
    {"name": "fire", "level": 28, "at": [-10.5, 1.67, 6.0], "yaw": 0, "pitch": 0}, {"name": "clock", "level": 28, "at": [0, 1.67, 9.6], "yaw": 0, "pitch": 28},
    {"name": "clock_back", "level": 29, "at": [0, 1.67, 2.4], "yaw": 180, "pitch": -30}, {"name": "south", "level": 28, "at": [0, 1.67, 10.6], "yaw": 180, "pitch": -4},
    {"name": "papers", "level": 28, "at": [-3.9, 1.67, 11.9], "yaw": 180, "pitch": -12}, {"name": "dictionary", "level": 28, "at": [0, 1.67, 12.3], "yaw": 180, "pitch": -35},
    {"name": "case_west", "level": 28, "at": [-16.4, 1.67, 9.2], "yaw": 90, "pitch": 4}, {"name": "frieze", "level": 29, "at": [0, 1.67, 3.4], "yaw": 180, "pitch": 18},
    {"name": "papers_near", "level": 28, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/HallNewspapers/Station", "use": False, "call": ["read", 6]},
    {"name": "dictionary_near", "level": 28, "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": "Generated/Props/HallDictionary/Station", "use": True},
    {"name": "note_word", "level": 28, "at": [0.62, 1.6, 13.9], "yaw": 180, "pitch": -50}, {"name": "slip", "level": 28, "at": [9.75, 1.3, 7.15], "yaw": 100, "pitch": -50},
    {"name": "echo", "level": 29, "at": [-18.3, 1.67, 11.0], "yaw": 180, "pitch": -20}, {"name": "gallery_case", "level": 29, "at": [-17.3, 1.67, 8.6], "yaw": 90, "pitch": 8},
]
