"""The gallery of the Lull, its two telephone booths and its washrooms. Run jazz_club.py.

`jazz_picture` hangs any picture of data/jazz_club/pictures.json, on any wall of the floor.
Scripts are in game/props/jazz_club/gallery/.
"""
from jazz_kit import *

G = "jazz_club/gallery/"
W, E, N, S = -13.9, -8.1, -8.9, 1.2 # Faces of the gallery's walls.
MID = -11.0 # The wall down the middle, and its two faces.
LW, LE, LN, LS = -19.85, -14.1, -5.9, -3.1 # The ladies'.
GN, GS = -8.9, -6.1 # The gents'.
CHINA, TILE, CAP, STEEL = "#eceae2 r0.1", "subway_cream", "#0e0d10 r0.2", "#c9c8c4 r0.25 m1"
MIRROR = "#aeb6bd r0.05 m1"
LIT = "#ffb98a g1.7"
OAK = WOOD


# --- Here `y` is the middle of a box, a cylinder or a ball, as it is in the scripts

_b, _cyl, _sph = b, cyl, sph


def b(w, h, d, x, y, z, mat, **k): return _b(w, h, d, x, y - h / 2, z, mat, **k)
def s(*a, **k): return b(*a, solid=True, **k)
def hit(w, h, d, x, y, z): return b(w, h, d, x, y, z, "none", solid=True)
def cyl(dia, h, x, y, z, mat, **k): return _cyl(dia, h, x, y - h / 2, z, mat, **k)
def sph(w, h, d, x, y, z, mat, sides=20): return _sph(w, h, d, x, y - h / 2, z, mat, sides)


# --- Trim, measured on the plan and placed at (0, 0)

def along(x0, z0, x1, z1, y, h, d, mat, side, r=None):
    """A strip on a wall that runs along x or z, `d` deep, into the room by `side` (+1 or -1)."""
    if abs(x1 - x0) > abs(z1 - z0):
        return b(abs(x1 - x0), h, d, (x0 + x1) / 2, y, z0 + side * d / 2, mat, r=r)
    return b(d, h, abs(z1 - z0), x0 + side * d / 2, y, (z0 + z1) / 2, mat, r=r)


def gallery_trim():
    runs = [ # Where the walls are whole, from door to door.
        (W, N, W, -7.98, 1), (W, -7.02, W, -4.98, 1), (W, -4.02, W, S, 1), (W, N, -11.53, N, 1), (-10.47, N, E, N, 1), (E, N, E, -7.62, -1), (E, -5.13, E, S, -1),
        (W, S, -12.0, S, -1), (-10.0, S, E, S, -1), (MID - .1, -4.9, MID - .1, -1.3, -1), (MID + .1, -4.9, MID + .1, -1.3, 1),
    ]
    boxes = []
    for x0, z0, x1, z1, side in runs:
        boxes += [along(x0, z0, x1, z1, 0.08, 0.16, 0.018, WOOD, side), along(x0, z0, x1, z1, 0.165, 0.012, 0.024, COPPER, side),
                  along(x0, z0, x1, z1, 2.52, 0.03, 0.02, COPPER, side), along(x0, z0, x1, z1, 2.55, 0.012, 0.03, COPPER, side)]
    # The middle wall's ends wear copper reeds, and it has a cornice where it meets the ceiling.
    for z, side in ((-4.9, -1), (-1.3, 1)):
        boxes += [cyl(0.03, 3.5, MID + dx, 1.75, z + side * 0.106, COPPER) for dx in (-0.08, -0.04, 0, 0.04, 0.08)]
    for d, y, h in ((0.12, 3.57, 0.06), (0.08, 3.5, 0.08), (0.04, 3.44, 0.04)):
        for x0, z0, x1, z1, side in ((W, N, W, S, 1), (E, N, E, S, -1), (W, N, E, N, 1), (W, S, E, S, -1)):
            boxes.append(along(x0, z0, x1, z1, y, h, d, CREAM, side))
    # Door frames on this side.
    for z in (-7.5, -4.5):
        boxes += [b(0.03, 2.2, 0.09, W + .015, 1.1, z + dz, WOOD) for dz in (-0.47, 0.47)] + [b(0.035, 0.1, 1.06, W + .0175, 2.17, z, WOOD), b(0.045, 0.02, 1.12, W + .0225, 2.23, z, COPPER)]
    boxes += [b(0.09, 2.2, 0.03, -11 + dx, 1.1, N + .015, WOOD) for dx in (-0.52, 0.52)] + [b(1.16, 0.1, 0.035, -11, 2.17, N + .0175, WOOD), b(1.22, 0.02, 0.045, -11, 2.23, N + .0225, COPPER)]
    return prop(boxes, merge=True)


def tiles(n, s, dz, blue):
    """White tile to shoulder height under a black cap, black at the foot, around a washroom."""
    boxes = []
    for x0, z0, x1, z1, side in ((LW, n, LE, n, 1), (LW, s, LE, s, -1), (LE, n, LE, dz - .47, -1), (LE, dz + .47, LE, s, -1), (LW, n, LW, dz - .85, 1), (LW, dz + .85, LW, s, 1)):
        if abs(x1 - x0) + abs(z1 - z0) < 0.05:
            continue
        boxes += [along(x0, z0, x1, z1, 0.75, 1.3, 0.014, TILE, side), along(x0, z0, x1, z1, 0.06, 0.12, 0.022, CAP, side), along(x0, z0, x1, z1, 1.24, 0.045, 0.018, CAP, side),
                  along(x0, z0, x1, z1, 1.42, 0.045, 0.028, CAP, side, r=0.01)]
    # The walls they share with the gallery are blue on the other side. In here they are cream.
    boxes += [along(LE, n, LE, dz - .43, 2.52, 2.16, 0.008, CREAM, -1), along(LE, dz + .43, LE, s, 2.52, 2.16, 0.008, CREAM, -1), along(LE, dz - .43, LE, dz + .43, 2.86, 1.48, 0.008, CREAM, -1)]
    if blue:
        boxes.append(along(LW, n, LE, n, 2.52, 2.16, 0.008, CREAM, 1))
    return prop(boxes, merge=True)


# --- Furniture and lamps

def sconce():
    fan = [[math.sin(math.radians(a)) * 0.1, 0.16 + math.cos(math.radians(a)) * 0.16] for a in range(-70, 71, 14)]
    return prop([b(0.09, 0.3, 0.014, 0, -0.02, 0.007, COPPER_PAINT, r=0.005), b(0.05, 0.34, 0.02, 0, -0.02, 0.012, COPPER_PAINT, r=0.006), sph(0.05, 0.05, 0.05, 0, -0.2, 0.025, COPPER_PAINT, 12),
                 tube([[0, -0.08, 0.02], [0, -0.1, 0.06], [0, -0.05, 0.085], [0, 0.0, 0.085]], 0.008, COPPER_PAINT),
                 lathe([[0, 0], [0.05, 0], [0.056, 0.012], [0.05, 0.02], [0, 0.02]], 0, 0.0, 0.085, COPPER_PAINT, 18),
                 lathe([[0.045, 0], [0.062, 0.05], [0.088, 0.17], [0.084, 0.17], [0.058, 0.05], [0.041, 0]], 0, 0.02, 0.085, "#ff7a55 g0.8", 20),
                 *[b(0.004, 0.17, 0.006, math.sin(math.radians(a)) * 0.078, 0.105, 0.085 + math.cos(math.radians(a)) * 0.078, COPPER_PAINT, turn=[10 * math.cos(math.radians(a)), 0, -10 * math.sin(math.radians(a))]) for a in range(-90, 91, 30)]], merge=True)


def fixture():
    return prop([cyl(0.42, 0.03, 0, -0.015, 0, COPPER_PAINT), lathe([[0, 0], [0.09, 0.006], [0.15, 0.03], [0.185, 0.07], [0.19, 0.09], [0, 0.09]], 0, -0.12, 0, "#ffc9a0 g1.5", 28),
                 cyl(0.03, 0.02, 0, -0.125, 0, COPPER_PAINT), *[b(0.012, 0.012, 0.2, 0.1 * math.sin(math.radians(a)), -0.034, 0.1 * math.cos(math.radians(a)), COPPER_PAINT, turn=[0, a, 0]) for a in range(0, 360, 60)]], merge=True)


def globe():
    return prop([cyl(0.13, 0.03, 0, -0.015, 0, STEEL), cyl(0.018, 0.3, 0, -0.17, 0, STEEL), lathe([[0, 0], [0.07, 0], [0.075, 0.03], [0.05, 0.05], [0, 0.05]], 0, -0.36, 0, STEEL, 18), sph(0.22, 0.2, 0.22, 0, -0.44, 0, "#fff0d4 g1.5", 20)], merge=True)


def bench():
    boxes = [s(0.42, 0.34, 1.5, 0, 0.2, 0, "none"), b(0.42, 0.1, 1.5, 0, 0.42, 0, VELVET, r=0.045), b(0.4, 0.05, 1.46, 0, 0.35, 0, WOOD, r=0.008), b(0.41, 0.012, 1.47, 0, 0.325, 0, COPPER_PAINT)]
    for z in (-0.62, 0.62):
        for x in (-0.15, 0.15):
            boxes += [lathe([[0.014, 0], [0.018, 0.02], [0.026, 0.33]], x, 0, z, WOOD, 12), cyl(0.03, 0.03, x, 0.016, z, COPPER_PAINT)]
    boxes += [sph(0.022, 0.01, 0.022, x, 0.468, z, "#24305e r0.8", 8) for z in (-0.5, 0, 0.5) for x in (0,)]
    return prop(boxes, merge=True, seats=[{"at": [0.0, 0.47, z], "yaw": yaw, "size": [0.6, 0.9, 0.42]} for z, yaw in ((-0.4, 90), (0.4, -90))])


def stool():
    return prop([hit(0.36, 0.44, 0.36, 0, 0.22, 0), lathe([[0, 0], [0.18, 0], [0.19, 0.03], [0.185, 0.06], [0.1, 0.075], [0, 0.075]], 0, 0.4, 0, "#d9694f r0.9", 24), cyl(0.35, 0.03, 0, 0.385, 0, COPPER_PAINT),
                 *[tube([[0.05 * c, 0.38, 0.05 * d], [0.09 * c, 0.2, 0.09 * d], [0.15 * c, 0.0, 0.15 * d]], 0.009, COPPER_PAINT) for c, d in ((1, 1), (1, -1), (-1, 1), (-1, -1))], b(0.2, 0.012, 0.2, 0, 0.19, 0, COPPER_PAINT, r=0.004)],
                merge=True, seats=[{"at": [0, 0.475, 0], "size": [0.4, 0.8, 0.4]}])


def ash_stand():
    return prop([hit(0.2, 0.6, 0.2, 0, 0.3, 0), lathe([[0, 0], [0.12, 0], [0.12, 0.012], [0.04, 0.03], [0.012, 0.05], [0.01, 0.3], [0.02, 0.32], [0.01, 0.34], [0.01, 0.56], [0.03, 0.58], [0.09, 0.6], [0.095, 0.615], [0.08, 0.612], [0.06, 0.6], [0, 0.598]], 0, 0, 0, COPPER_PAINT, 28),
                 b(0.032, 0.007, 0.05, 0.01, 0.604, 0.012, "#18203f r0.7", turn=[0, 24, 0])], merge=True)


def lectern():
    turn = [-68, 0, 0]
    up, out = 0.927, 0.375
    def on(d): return 1.012 + up * d, 0.02 + out * d
    (y0, z0), (y1, z1), (y2, z2) = on(-0.03), on(-0.008), on(0.011)
    leaves = [b(0.268, 0.33, 0.022, x, y2, z2, "#efe5cc r0.9", turn=turn, r=0.008) for x in (-0.142, 0.142)]
    return prop([hit(0.5, 1.0, 0.36, 0, 0.5, 0), b(0.66, 0.44, 0.03, 0, y0, z0, WOOD, turn=turn, r=0.008), b(0.6, 0.36, 0.014, 0, y1, z1, "#18203f r0.6", turn=turn, r=0.004), *leaves,
                 b(0.66, 0.03, 0.035, 0, 0.945, 0.235, WOOD, turn=turn, r=0.006), b(0.004, 0.34, 0.004, 0, on(0.0235)[0], on(0.0235)[1], "#d9694f r0.8", turn=turn),
                 lathe([[0, 0], [0.2, 0], [0.2, 0.03], [0.15, 0.06], [0.06, 0.1], [0.045, 0.2], [0.045, 0.7], [0.07, 0.8], [0.05, 0.84], [0.08, 0.95], [0, 0.95]], 0, 0, 0, WOOD, 24),
                 cyl(0.1, 0.012, 0, 0.8, 0, COPPER_PAINT), cyl(0.1, 0.012, 0, 0.21, 0, COPPER_PAINT), tube([[0.27, 1.0, -0.1], [0.27, 1.06, -0.1], [0.24, 1.12, -0.07]], 0.004, "#1c1c22 r0.2")], script=G + "guest_book", merge=True)


def donation():
    return prop([hit(0.26, 1.2, 0.2, 0, 0.6, 0), b(0.24, 0.3, 0.18, 0, 1.05, 0, WOOD, r=0.01), b(0.26, 0.02, 0.2, 0, 1.205, 0, WOOD, r=0.006), b(0.09, 0.004, 0.03, 0, 1.217, 0, BRASS_PAINT), b(0.045, 0.002, 0.006, 0, 1.2195, 0, "#050505 r1"),
                 b(0.17, 0.055, 0.002, 0, 0.985, 0.0905 - .001, BRASS_PAINT), b(0.13, 0.03, 0.002, 0, 1.085, 0.0895, IVORY), cyl(0.02, 0.006, 0.08, 1.14, 0.0915, BRASS_PAINT, turn=[90, 0, 0]),
                 lathe([[0, 0], [0.13, 0], [0.13, 0.02], [0.05, 0.05], [0.022, 0.08], [0.022, 0.86], [0.06, 0.9], [0, 0.9]], 0, 0, 0, WOOD, 20), cyl(0.05, 0.01, 0, 0.5, 0, COPPER_PAINT)], script=G + "donation", merge=True)


def stereoscope():
    y = 1.25
    boxes = [hit(0.4, 1.0, 0.4, 0, 0.5, 0), lathe([[0, 0], [0.19, 0], [0.19, 0.02], [0.06, 0.06], [0.03, 0.12], [0.026, 0.88], [0.05, 0.93], [0.21, 0.96], [0.215, 0.985], [0, 0.985]], 0, 0, 0, WOOD, 28), cyl(0.42, 0.008, 0, 0.975, 0, COPPER_PAINT),
             lathe([[0, 0], [0.05, 0], [0.05, 0.01], [0.016, 0.03], [0.011, 0.05], [0.011, 0.24]], 0, 0.985, 0.0, WOOD, 16),
             b(0.022, 0.014, 0.34, 0, y - .02, -0.03, WOOD, r=0.003), b(0.2, 0.016, 0.02, 0, y - .005, -0.17, WOOD, r=0.003), b(0.178, 0.088, 0.003, 0, y + .046, -0.17, "#cdbb95 r0.8"), b(0.156, 0.078, 0.0035, 0, y + .046, -0.17, "#3a332c r0.6"),
             b(0.17, 0.09, 0.01, 0, y + .04, 0.085, WOOD, r=0.003), b(0.17, 0.006, 0.07, 0, y + .088, 0.12, "#4a2a1c r0.5", r=0.002), b(0.17, 0.006, 0.07, 0, y - .008, 0.12, "#4a2a1c r0.5", r=0.002)]
    boxes += [b(0.006, 0.1, 0.07, x, y + .04, 0.12, "#4a2a1c r0.5", r=0.002) for x in (-0.085, 0.085)] + [b(0.05, 0.05, 0.012, x, y + .04, 0.09, "#9fb4c0 r0.03 m0.6", r=0.004) for x in (-0.037, 0.037)] + [b(0.006, 0.08, 0.05, 0, y + .04, 0.11, "#4a2a1c r0.5")]
    boxes += [b(0.178, 0.0022, 0.088, 0.09, 0.987 + i * 0.0026, 0.1 + (i % 3) * 0.002, ["#cdbb95 r0.8", "#bba67c r0.8"][i % 2], turn=[0, 60 + (i * 7 % 5) - 2, 0]) for i in range(7)]
    return prop(boxes, script=G + "stereoscope", merge=True)


def contacts():
    turn = [-72, 0, 0]
    up, out = 0.951, 0.309
    def on(d): return 0.93 + up * d, 0.02 + out * d
    boxes = [hit(0.62, 0.9, 0.46, 0, 0.45, 0), b(0.5, 0.41, 0.05, 0, *on(-0.026), WOOD, turn=turn, r=0.008), b(0.42, 0.333, 0.004, 0, *on(-0.0005), COPPER_PAINT, turn=turn),
             b(0.62, 0.03, 0.46, 0, 0.82, 0, WOOD, r=0.008), b(0.58, 0.06, 0.42, 0, 0.775, 0, WOOD), b(0.42, 0.05, 0.3, 0, 0.858, -0.02, WOOD), b(0.58, 0.02, 0.42, 0, 0.22, 0, WOOD, r=0.005)]
    boxes += [lathe([[0.012, 0], [0.018, 0.75], [0.0, 0.75]], x, 0, z, WOOD, 12) for x in (-0.26, 0.26) for z in (-0.18, 0.18)]
    boxes += [b(0.2, 0.05, 0.26, -0.1, 0.256, 0, "#18203f r0.7", r=0.004), b(0.19, 0.03, 0.24, -0.09, 0.296, 0.01, "#8a4330 r0.7", r=0.004, turn=[0, 6, 0]), b(0.21, 0.1, 0.15, 0.16, 0.281, 0, "#c9b78c r0.85", r=0.004)]
    return prop(boxes, script=G + "contacts", merge=True)


# --- The booths

def booth(number):
    side, back, roof = 0.575, -0.52, 2.36
    boxes = [s(0.05, roof, 1.05, x, roof / 2, -0.01, "none") for x in (-side, side)] + [s(1.2, 0.1, 1.07, 0, roof, 0, "none")]
    boxes += [b(1.2, 0.02, 1.07, 0, 0.01, 0, "#3a2a20 r0.6"), b(1.2, 0.04, 1.07, 0, 2.27, 0, OAK), b(1.22, 0.24, 0.05, 0, 2.36, 0.512, OAK, r=0.006), b(1.26, 0.03, 0.1, 0, 2.49, 0.5, OAK, r=0.008), b(1.2, 0.05, 1.02, 0, 2.3, -0.01, OAK), b(1.05, 0.03, 0.04, 0, 2.035, 0.49, OAK), b(1.05, 0.22, 0.012, 0, 2.15, 0.49, OAK)]
    for x in (-side, side):
        sign = 1 if x > 0 else -1
        for z in (-0.5, 0.5):
            boxes.append(b(0.05, 2.28, 0.07, x, 1.14, z, OAK, r=0.004))
        boxes += [b(0.05, 0.09, 0.95, x, y, 0, OAK) for y in (0.06, 0.98, 2.22)] + [b(0.02, 0.86, 0.95, x, 0.5, 0, OAK)] + [b(0.03, 0.7, 0.34, x, 0.52, z, "#4c301d r0.5", r=0.004) for z in (-0.23, 0.23)]
        boxes += [b(0.006, 1.2, 0.95, x, 1.6, 0, "glass"), b(0.03, 1.2, 0.03, x, 1.6, 0, OAK)]
    for x in (-0.535, 0.535):
        boxes.append(b(0.035, 2.05, 0.05, x, 1.02, 0.5, OAK))
    if number == 1:
        boxes += [b(1.1, 2.25, 0.02, 0, 1.125, back, OAK)] + [b(0.7, h, 0.012, 0, y, back + .014, "#5a3a24 r0.42", r=0.005) for y, h in ((0.5, 0.66), (1.36, 0.86))]
    else: # Around the way through.
        boxes += [b(0.12, 2.25, 0.03, x, 1.125, back, OAK) for x in (-0.51, 0.51)] + [b(1.1, 0.16, 0.03, 0, 2.18, back, OAK)] + [b(0.02, 2.1, 0.1, x, 1.05, back - .055, OAK) for x in (-0.457, 0.457)] + [b(0.92, 0.02, 0.1, 0, 2.108, back - .055, OAK)]
    # A shelf for the directory, the board behind the telephone, and the corner seat.
    boxes += [b(0.02, 0.86, 0.36, 0.552, 1.5, -0.1, OAK, r=0.004), b(0.25, 0.022, 0.36, 0.435, 0.94, -0.1, OAK, r=0.006), b(0.19, 0.03, 0.25, 0.435, 0.968, -0.1, "#18203f r0.6", r=0.003), b(0.185, 0.026, 0.243, 0.4345, 0.9695, -0.1, "#e6dabd r0.9"),
              b(0.04, 0.12, 0.03, 0.54, 0.875, -0.22, OAK), b(0.04, 0.12, 0.03, 0.54, 0.875, 0.02, OAK), b(0.32, 0.03, 0.34, -0.39, 0.45, -0.28, OAK, r=0.008), b(0.3, 0.045, 0.32, -0.39, 0.4775, -0.28, LEATHER, r=0.02),
              b(0.03, 0.3, 0.03, -0.53, 0.3, -0.28, OAK), b(0.03, 0.28, 0.03, -0.44, 0.33, -0.28, OAK, turn=[0, 0, 38])]
    # The sign over the door is lit glass.
    boxes += [b(0.86, 0.15, 0.012, 0, 2.375, 0.54, "#ffe6bf g0.9", r=0.004), *[b(0.9, 0.012, 0.02, 0, y, 0.543, BRASS_PAINT) for y in (2.294, 2.456)], *[b(0.012, 0.17, 0.02, x, 2.375, 0.543, BRASS_PAINT) for x in (-0.444, 0.444)],
              cyl(0.07, 0.006, 0.0, 2.15, 0.499, BRASS_PAINT, turn=[90, 0, 0])]
    return prop(boxes, script=G + "booth", merge=True)


# --- The washrooms

def sink():
    return prop([hit(0.5, 0.9, 0.46, 0, 0.45, -0.03), lathe([[0, 0], [0.14, 0], [0.145, 0.03], [0.11, 0.07], [0.085, 0.14], [0.075, 0.45], [0.085, 0.64], [0.13, 0.74], [0, 0.74]], 0, 0, -0.04, CHINA, 24),
                 lathe([[0, 0.7], [0.1, 0.7], [0.2, 0.75], [0.255, 0.84], [0.275, 0.895], [0.27, 0.91], [0.235, 0.91], [0.215, 0.87], [0.16, 0.83], [0.03, 0.815], [0, 0.815]], 0, 0, 0.0, CHINA, 36),
                 b(0.56, 0.05, 0.16, 0, 0.905, -0.19, CHINA, r=0.02), b(0.56, 0.2, 0.035, 0, 1.0, -0.252, CHINA, r=0.014), cyl(0.035, 0.004, 0, 0.818, 0, STEEL),
                 tube([[0, 0.92, -0.1], [0, 0.99, -0.1], [0, 1.02, -0.06], [0, 1.02, 0.05], [0, 1.0, 0.08], [0, 0.985, 0.085]], 0.013, STEEL, sides=12), *[lathe([[0, 0], [0.024, 0], [0.018, 0.012], [0.011, 0.03], [0, 0.03]], x, 0.927, -0.1, STEEL, 14) for x in (-0.085, 0.085)],
                 cyl(0.032, 0.012, 0, 0.935, -0.1, STEEL), b(0.09, 0.02, 0.06, 0.2, 0.937, -0.17, "#e8dcc0 r0.5", r=0.009, turn=[0, 18, 0])], script=G + "sink", merge=True)


def glass(w=0.52, h=0.72):
    """A looking glass: polished metal, which costs nothing to draw."""
    f = 0.02
    return prop([b(w, h, 0.006, 0, 0, 0.008, MIRROR), *[b(w + 2 * f, f, 0.018, 0, y, 0.009, STEEL, r=0.004) for y in (-h / 2 - f / 2, h / 2 + f / 2)], *[b(f, h, 0.018, x, 0, 0.009, STEEL, r=0.004) for x in (-w / 2 - f / 2, w / 2 + f / 2)],
                 b(w, 0.008, 0.11, 0, -h / 2 - 0.09, 0.055, "#cfe0e4 r0.05 a0.5"), *[b(0.014, 0.03, 0.1, x, -h / 2 - 0.105, 0.05, STEEL) for x in (-w * .36, w * .36)]], merge=True)


def stall(ends):
    """Between its partitions. `ends` says which it brings: the next stall has the other."""
    d, mat = 1.3, "#18203f r0.35"
    boxes = []
    for x in ends:
        boxes += [s(0.03, 1.8, d, x * 0.525, 1.1, 0, mat), b(0.036, 0.03, d, x * 0.525, 2.01, 0, COPPER_PAINT), cyl(0.03, 0.2, x * 0.525, 0.1, d / 2 - .06, COPPER_PAINT)]
    for x in (-1, 1):
        boxes += [s(0.16, 1.85, 0.034, x * 0.437, 1.115, d / 2 - .02, mat), cyl(0.03, 0.2, x * 0.437, 0.1, d / 2 - .02, COPPER_PAINT)]
    boxes += [b(1.05, 0.05, 0.04, 0, 2.07, d / 2 - .02, COPPER_PAINT, r=0.006)]
    # The tank, high on the wall, its pipe and brackets, and the paper's holder.
    z = -d / 2
    boxes += [hit(0.4, 0.42, 0.56, 0, 0.21, z + .36), b(0.5, 0.3, 0.19, 0, 2.17, z + .11, OAK, r=0.01), b(0.53, 0.02, 0.21, 0, 2.33, z + .11, OAK, r=0.006), tube([[0, 2.03, z + .1], [0, 1.2, z + .07], [0, 0.5, z + .07], [0, 0.34, z + .1], [0, 0.32, z + .2]], 0.019, STEEL, sides=12),
              tube([[0.2, 2.05, z + .08], [0.25, 2.0, z + .2]], 0.006, STEEL), b(0.012, 0.09, 0.14, 0.505, 0.72, 0.18, STEEL, r=0.004), *[b(0.07, 0.012, 0.012, 0.47, 0.72, 0.18 + dz, STEEL) for dz in (-0.062, 0.062)]]
    boxes += [b(0.02, 0.14, 0.12, x, 1.97, z + .07, COPPER_PAINT) for x in (-0.2, 0.2)]
    return prop(boxes, script=G + "stall", merge=True)


def urinal():
    return prop([hit(0.42, 0.8, 0.3, 0, 0.8, 0.15), b(0.42, 0.82, 0.05, 0, 0.84, 0.025, CHINA, r=0.02), *[b(0.05, 0.78, 0.2, x, 0.84, 0.11, CHINA, r=0.024) for x in (-0.185, 0.185)], b(0.42, 0.06, 0.2, 0, 1.225, 0.11, CHINA, r=0.028),
                 lathe([[0, 0], [0.06, 0], [0.15, 0.07], [0.195, 0.15], [0.2, 0.19], [0.18, 0.19], [0.13, 0.1], [0, 0.07]], 0, 0.4, 0.15, CHINA, 28), cyl(0.05, 0.004, 0, 0.475, 0.15, STEEL),
                 tube([[0, 1.24, 0.06], [0, 1.5, 0.06], [0, 1.54, 0.03], [0, 1.54, 0]], 0.012, STEEL, sides=10), sph(0.05, 0.05, 0.05, 0, 1.3, 0.07, STEEL, 14)], script=G + "urinal", merge=True)


def screen():
    return prop([s(0.03, 1.1, 0.45, 0, 1.0, 0.225, "plant_marble"), b(0.034, 0.02, 0.45, 0, 1.56, 0.225, STEEL)], merge=False)


def radiator():
    boxes = [hit(0.92, 0.72, 0.2, 0, 0.36, 0)]
    for i in range(10):
        x = -0.38 + i * 0.0845
        boxes += [b(0.052, 0.6, 0.055, x, 0.39, z, "#b9b4a4 r0.45 m0.3", r=0.022) for z in (-0.052, 0.052)] + [b(0.056, 0.07, 0.17, x, y, 0, "#b9b4a4 r0.45 m0.3", r=0.026) for y in (0.115, 0.665)]
    boxes += [b(0.8, 0.03, 0.03, 0, 0.115, 0, "#b9b4a4 r0.45 m0.3", r=0.01)] + [b(0.03, 0.09, 0.12, x, 0.045, 0, "#b9b4a4 r0.45 m0.3") for x in (-0.38, 0.38)]
    return prop([*boxes, tube([[-0.4, 0.115, 0], [-0.47, 0.115, 0], [-0.47, 0.0, 0]], 0.014, IRON), cyl(0.036, 0.05, -0.47, 0.15, 0, BRASS_PAINT), cyl(0.012, 0.06, -0.47, 0.18, 0, BRASS_PAINT)], script=G + "radiator", merge=True)


def shade():
    return prop([b(1.66, 1.16, 0.008, 0, 0.94, 0.0, "#dfe8ea r0.95 a0.86"), b(1.7, 0.035, 0.03, 0, 1.53, 0.0, CREAM), b(1.7, 0.035, 0.03, 0, 0.37, 0.0, CREAM), *[b(0.035, 1.16, 0.03, x, 0.95, 0.0, CREAM) for x in (-0.835, 0, 0.835)],
                 cyl(0.05, 1.78, 0, 3.27, 0.075, "#b9a67e r0.95", turn=[0, 0, 90]), *[b(0.012, 0.07, 0.09, x, 3.27, 0.05, BRASS_PAINT) for x in (-0.9, 0.9)]], script=G + "shade", merge=True)


def vent():
    return prop([b(0.44, 0.3, 0.004, 0, 0.16, 0.002, "#050506 r1"), *[b(0.5, 0.03, 0.02, 0, y, 0.01, BRASS_PAINT, r=0.004) for y in (0.0, 0.32)], *[b(0.03, 0.35, 0.02, x, 0.16, 0.01, BRASS_PAINT, r=0.004) for x in (-0.235, 0.235)], b(0.01, 0.06, 0.03, 0.0, -0.02, 0.025, BRASS_PAINT)],
                script=G + "vent", merge=True)


def vanity():
    top = 0.755
    boxes = [hit(1.24, 0.1, 0.4, 0, 0.72, 0.03), b(1.24, 0.035, 0.42, 0, top - .0, 0.03, "plant_marble", r=0.01), b(1.18, 0.09, 0.38, 0, 0.695, 0.02, "#e6dabd r0.6", r=0.006), b(1.19, 0.01, 0.39, 0, 0.655, 0.02, COPPER_PAINT)]
    boxes += [lathe([[0.012, 0], [0.018, 0.03], [0.024, 0.65], [0, 0.65]], x, 0, z, "#e6dabd r0.6", 14) for x in (-0.54, 0.54) for z in (-0.12, 0.17)]
    boxes += [b(1.06, 0.98, 0.02, 0, 1.44, -0.165, "#e6dabd r0.6", r=0.008), b(0.82, 0.74, 0.006, 0, 1.4, -0.152, MIRROR), *[b(0.84, 0.014, 0.012, 0, y, -0.15, COPPER_PAINT) for y in (1.024, 1.776)], *[b(0.014, 0.76, 0.012, x, 1.4, -0.15, COPPER_PAINT) for x in (-0.417, 0.417)]]
    spots = [(sx * 0.47, 1.06 + i * 0.17) for i in range(5) for sx in (-1, 1)] + [(-0.32 + i * 0.16, 1.86) for i in range(5)]
    boxes += [cyl(0.034, 0.014, x, y, -0.158, BRASS_PAINT, turn=[90, 0, 0]) for x, y in spots]
    # A powder box, a tray for the scents, and a saucer of pins.
    boxes += [b(0.42, 0.006, 0.15, -0.3, 0.776, 0.06, "#aeb6bd r0.1 m1", r=0.002), lathe([[0, 0], [0.066, 0], [0.068, 0.012], [0.06, 0.016], [0, 0.016]], 0.36, 0.7725, 0.04, "#e6dabd r0.5", 24), lathe([[0, 0], [0.03, 0], [0.045, 0.012], [0.042, 0.013], [0.028, 0.004], [0, 0.004]], 0.16, 0.7725, 0.1, "#d9694f r0.55", 20),
              *[b(0.002, 0.002, 0.035, 0.16 + (i - 2) * 0.007, 0.7785 + (i % 2) * .0015, 0.1, "#1c1c22 r0.3 m0.8", turn=[0, i * 47, 0]) for i in range(5)]]
    return prop(boxes, script=G + "vanity", merge=True)


def tray():
    top = 0.86
    boxes = [hit(0.92, top, 0.28, 0, top / 2, 0), b(0.94, 0.026, 0.28, 0, top - .013, 0, WOOD, r=0.008), b(0.88, 0.07, 0.24, 0, top - .06, 0, WOOD), b(0.89, 0.008, 0.25, 0, top - .1, 0, COPPER_PAINT)]
    boxes += [lathe([[0.012, 0], [0.018, 0.78], [0, 0.78]], x, 0, z, WOOD, 12) for x in (-0.42, 0.42) for z in (-0.1, 0.1)]
    boxes += [lathe([[0, 0], [0.03, 0], [0.06, 0.02], [0.07, 0.042], [0.067, 0.042], [0.056, 0.024], [0.028, 0.012], [0, 0.012]], 0.11, top, 0.02, "#cfe0e4 r0.05 a0.5", 24), lathe([[0, 0], [0.045, 0], [0.066, 0.016], [0.064, 0.018], [0.044, 0.011], [0, 0.011]], 0.3, top, 0.02, STEEL, 24)]
    # The hamper stands underneath.
    boxes += [b(0.42, 0.5, 0.22, 0.12, 0.25, 0, "#a5865a r0.95", r=0.02), b(0.44, 0.04, 0.235, 0.12, 0.505, 0, "#8a6d45 r0.95", r=0.012), *[b(0.425, 0.012, 0.226, 0.12, y, 0, "#8a6d45 r0.95") for y in (0.1, 0.2, 0.3, 0.4)], *[b(0.012, 0.46, 0.226, 0.12 + dx, 0.25, 0, "#94764c r0.95") for dx in (-0.14, -0.05, 0.05, 0.14)]]
    return prop(boxes, script=G + "tray", merge=True)


def shine():
    boxes = [s(0.78, 0.26, 1.0, 0, 0.13, -0.05, "none"), b(0.8, 0.22, 1.0, 0, 0.11, -0.05, WOOD, r=0.008), b(0.84, 0.03, 1.04, 0, 0.235, -0.05, WOOD, r=0.008), b(0.82, 0.012, 1.02, 0, 0.212, -0.05, COPPER_PAINT)]
    boxes += [b(0.6, 0.42, 0.52, 0, 0.46, -0.27, WOOD, r=0.01), b(0.56, 0.1, 0.5, 0, 0.71, -0.25, LEATHER, r=0.04), b(0.6, 0.72, 0.08, 0, 1.06, -0.52, WOOD, r=0.02), b(0.5, 0.56, 0.06, 0, 1.08, -0.47, LEATHER, r=0.026), hit(0.62, 1.3, 0.1, 0, 0.75, -0.52), hit(0.6, 0.48, 0.5, 0, 0.5, -0.27)]
    boxes += [b(0.07, 0.05, 0.46, x, 0.98, -0.27, WOOD, r=0.02) for x in (-0.31, 0.31)] + [lathe([[0.02, 0], [0.026, 0.1], [0.016, 0.24]], x, 0.72, -0.08, WOOD, 12) for x in (-0.31, 0.31)]
    boxes += [b(0.06, 0.05, 0.02, 0, 0.0 + 1.36, -0.48, BRASS_PAINT, r=0.004)]
    # Iron rests for two feet, one of which has a shoe on it, a drawer and a lamp-black tin.
    boxes += [lathe([[0.05, 0], [0.03, 0.02], [0.016, 0.05], [0.016, 0.16], [0.028, 0.18], [0, 0.18]], x, 0.25, 0.56 - .22, BRASS_PAINT, 16) for x in (-0.16, 0.16)]
    boxes += [tube([[0, 0.25, 0.4], [0, 0.36, 0.44], [0, 0.42, 0.52]], 0.016, BRASS_PAINT, sides=12), b(0.085, 0.012, 0.25, 0, 0.437, 0.56, BRASS_PAINT, r=0.004, turn=[10, 0, 0])]
    boxes += [b(0.075, 0.012, 0.2, x, 0.436, 0.56 - .22, BRASS_PAINT, r=0.005) for x in (-0.16, 0.16)]
    boxes += [b(0.16, 0.07, 0.2, 0.3, 0.285, 0.36, WOOD, r=0.006), b(0.16, 0.06, 0.18, -0.3, 0.285, 0.36, WOOD, r=0.006)]
    return prop(boxes, script=G + "shine", merge=True, seats=[{"at": [0, 0.76, -0.24], "size": [0.5, 0.5, 0.45]}])


PROPS = {
    "jazz_picture": prop([], script=G + "picture"), "jazz_gallery_trim": gallery_trim(), "jazz_gallery_tiles_ladies": tiles(LN, LS, -4.5, False), "jazz_gallery_tiles_gents": tiles(GN, GS, -7.5, True),
    "jazz_gallery_sconce": sconce(), "jazz_gallery_fixture": fixture(), "jazz_gallery_globe": globe(), "jazz_gallery_bench": bench(), "jazz_gallery_stool": stool(), "jazz_gallery_ash_stand": ash_stand(),
    "jazz_gallery_guest_book": lectern(), "jazz_gallery_donation": donation(), "jazz_gallery_stereoscope": stereoscope(), "jazz_gallery_contacts": contacts(),
    "jazz_gallery_booth_one": booth(1), "jazz_gallery_booth_two": booth(2), "jazz_gallery_sink": sink(), "jazz_gallery_mirror": glass(), "jazz_gallery_stall": stall((-1, 1)), "jazz_gallery_stall_next": stall((1,)),
    "jazz_gallery_urinal": urinal(), "jazz_gallery_screen": screen(), "jazz_gallery_radiator": radiator(), "jazz_gallery_shade": shade(), "jazz_gallery_vent": vent(), "jazz_gallery_vanity": vanity(), "jazz_gallery_tray": tray(), "jazz_gallery_shine": shine(),
}


# --- Where it stands

def g(id, kind, x, z, yaw=0, y=None, **k):
    return P("gallery_" + id, "jazz_gallery_" + kind, x, z, yaw, y, **k)


def pic(id, x, z, yaw, picture, y=1.6, **k):
    return P("gallery_" + id, "jazz_picture", x, z, yaw, y, picture=picture, **k)


def heading(id, x, z, yaw, text):
    return letters("gallery_word_" + id, x, z, yaw, 2.2, text, height=0.1, depth=0.012, spacing=0.02)


def exhibition():
    out = [heading("stand", W, -1.45, 90, "The Bandstand"), heading("street", E, -2.2, -90, "The Street"), heading("rhythm", MID + .1, -3.1, 90, "The Rhythm"), heading("song", MID - .1, -3.1, -90, "The Song")]
    # The empty frame hangs by itself under its lamp. The label is all there is.
    out += [pic("empty", W, -3.45, 90, "tuesdays", lamplit=True)]
    out += [pic(f"stand_{i}", W, -2.45 + i * .72, 90, n, **k) for i, (n, k) in enumerate([("ellington", {}), ("basie", {}), ("monk", {}), ("armstrong", {}), ("hawkins", {})])]
    out += [pic("between", W, -6.0, 90, "dancers")]
    out += [pic(f"song_{i}", MID - .1, -4.45 + i * .9, -90, n, **k) for i, (n, k) in enumerate([("holiday", {}), ("fitzgerald", {}), ("vaughan", {}), ("horne", {})])]
    out += [pic(f"rhythm_{i}", MID + .1, -4.45 + i * .9, 90, n, **k) for i, (n, k) in enumerate([("pettiford", {}), ("catlett", {}), ("roach", {}), ("dodds", {})])]
    out += [pic(f"street_{i}", E, -4.6 + i * .8, -90, n, **k) for i, (n, k) in enumerate([("apollo", {}), ("street_neon", {}), ("street_deuces", {"tilt": 5.5}), ("street_lamp", {}), ("nicks", {}), ("wagon", {"becomes": "wagon_horse"})])]
    out += [pic("poster_swing", -12.42, N, 0, "wpa_vaudeville", y=1.62), pic("poster_dance", -9.02, S, 180, "wpa_dance", y=1.7, across=0.55), pic("poster_ball", -13.35, S, 180, "wpa_ball", y=1.6), pic("poster_north", -8.65, N, 0, "wpa_bass", y=1.7, across=0.0)]
    out += [pic("music_1", -13.3, N, 0, "music_moonlight", y=1.72, across=0.5)]
    return out


def place():
    props = exhibition()
    props += [P("gallery_trim", "jazz_gallery_trim", 0, 0), P("gallery_tiles_ladies", "jazz_gallery_tiles_ladies", 0, 0), P("gallery_tiles_gents", "jazz_gallery_tiles_gents", 0, 0)]
    lights = []

    def sconces(id, x, z, yaw, y=2.02):
        dx, dz = math.sin(math.radians(yaw)), math.cos(math.radians(yaw))
        props.append(g("sconce_" + id, "sconce", x, z, yaw, y))
        lights.append(glow("gallery_glow_" + id, x + dx * .3, z + dz * .3, 2.3, 0.55, 3.6))

    for id, x, z, yaw in (("west_1", W, -5.45, 90), ("west_2", W, -6.55, 90), ("south_1", -12.25, S, 180), ("south_2", -9.72, S, 180), ("north_1", -11.85, N, 0), ("north_2", -10.15, N, 0), ("east", E, .6, -90)):
        sconces(id, x, z, yaw)
    for i, (x, z) in enumerate(((-12.45, -3.1), (-9.55, -3.1), (-11, -7.0), (-11, 0.0))):
        props.append(g(f"fixture_{i}", "fixture", x, z, 0, LOW_CEILING))
        lights.append(glow(f"gallery_ceiling_{i}", x, z, 3.1, 0.8, 5.0))
    lights.append(glow("gallery_glow_empty", W + .35, -3.45, 2.1, 0.5, 2.0))
    props += [g("bench_west", "bench", -12.5, -2.6), g("bench_east", "bench", -9.5, -2.6), g("ash", "ash_stand", -12.5, -1.62), paper("gallery_hanging", -12.5, -2.6, 90, 0.472, "jazz_gallery/hanging"),
              g("guest_book", "guest_book", -9.1, .72, 180), g("donation", "donation", -8.4, .95, 180), g("stereoscope", "stereoscope", -9.62, -8.45), g("contacts", "contacts", -13.3, -8.45),
              g("booth_one", "booth_one", -8.635, -5.72, -90), g("booth_two", "booth_two", -8.635, -7.0, -90, second=True), paper("gallery_plate", -12.62, S - .005, 180, 1.5, "jazz_gallery/plate", standing=True)]
    props += [letters(f"gallery_booth_word_{i}", -8.635 - .547, z, -90, 2.375, "Telephone", height=0.075, depth=0.006, spacing=0.012, material="#5a2a1a r0.5") for i, z in ((1, -5.72), (2, -7.0))]
    props += [letters("gallery_word_ladies", W + .012, -4.5, 90, 2.3, "Ladies", height=0.09, depth=0.012, spacing=0.02), letters("gallery_word_gents", W + .012, -7.5, 90, 2.3, "Gentlemen", height=0.09, depth=0.012, spacing=0.02)]
    # The ladies'.
    props += [g("ladies_stall_1", "stall", -17.85, LN + .65, 0, written="chart"), g("ladies_stall_2", "stall_next", -16.8, LN + .65, 0, written="names"),
              g("ladies_sink_1", "sink", -19.2, LN + .285, 0), g("ladies_sink_2", "sink", -18.95, LS - .285, 180), g("ladies_mirror_1", "mirror", -19.2, LN + .014, 0, 1.72), g("ladies_mirror_2", "mirror", -18.95, LS - .014, 180, 1.72),
              g("ladies_tray", "tray", -17.3, LS - .16, 180), paper("gallery_ladies_card", -17.3 + .4, LS - .03, 180, 1.1, "jazz_gallery/towels", standing=True), g("ladies_vanity", "vanity", -15.2, LS - .2, 180), g("ladies_stool", "stool", -15.2, LS - .58, 180),
              g("ladies_radiator", "radiator", -15.2, LN + .16, 0), g("ladies_vent", "vent", -15.2, LN, 0, 1.95), g("ladies_shade", "shade", LW, -4.7, 90)]
    # The gents'.
    props += [g("gents_stall", "stall", -17.0, GN + .65, 0, written="names"), g("gents_urinal_1", "urinal", -19.35, GN + .015), g("gents_urinal_2", "urinal", -18.4, GN + .015), g("gents_screen", "screen", -18.875, GN + .015),
              g("gents_sink_1", "sink", -19.2, GS - .285, 180), g("gents_sink_2", "sink", -18.2, GS - .285, 180), g("gents_mirror_1", "mirror", -19.2, GS - .014, 180, 1.72), g("gents_mirror_2", "mirror", -18.2, GS - .014, 180, 1.72),
              g("gents_tray", "tray", -16.9, GS - .16, 180), paper("gallery_gents_card", -16.9 + .4, GS - .03, 180, 1.1, "jazz_gallery/towels", standing=True), g("gents_shine", "shine", -15.25, GN + .6),
              g("gents_radiator", "radiator", -15.4, GS - .16, 180), g("gents_vent", "vent", -15.4, GS, 180, 1.95), g("gents_shade", "shade", LW, -7.3, 90)]
    props += [pic("ladies_music", -16.25 + .02, LS, 180, "music_owl", y=1.75, across=0.0), pic("gents_music", LE, -6.55, -90, "music_chicken", y=1.72)]
    for id, z in (("ladies", -4.4), ("gents", -7.3)):
        for i, x in enumerate((-18.6, -15.8)):
            props.append(g(f"{id}_globe_{i}", "globe", x, z, 0, LOW_CEILING))
            lights.append(glow(f"gallery_{id}_light_{i}", x, z, 2.95, 0.8, 4.5, BULB))
    walls = [{**wall("gallery_middle", [MID, -4.9], [MID, -1.3], WALL), "height": LOW_CEILING}]
    return {"props": props, "walls": walls, "lights": lights}


LOW_CEILING = 3.6

VIEWS = [
    {"name": "arrival", "at": [-11.0, 1.67, 0.9], "yaw": 14, "pitch": -4}, {"name": "west", "at": [-11.6, 1.67, -0.2], "yaw": 52, "pitch": -5}, {"name": "booths", "at": [-10.6, 1.67, -4.9], "yaw": -52, "pitch": -6},
    {"name": "street", "at": [-10.6, 1.67, 0.3], "yaw": -48, "pitch": -5}, {"name": "ladies", "at": [-14.5, 1.67, -4.9], "yaw": 80, "pitch": -10}, {"name": "gents", "at": [-14.5, 1.67, -6.6], "yaw": 100, "pitch": -10},
    {"name": "north", "at": [-11.2, 1.67, -5.6], "yaw": 14, "pitch": -12}, {"name": "vanity", "at": [-15.9, 1.67, -4.6], "yaw": -152, "pitch": -14}, {"name": "shine", "at": [-15.9, 1.67, -6.7], "yaw": -28, "pitch": -18},
    {"name": "phone", "at": [-8.95, 1.5, -5.72], "yaw": 180, "pitch": -4}, {"name": "stall", "at": [-17.7, 1.67, -4.0], "yaw": 6, "pitch": -14}, {"name": "back_way", "at": [-9.6, 1.6, -7.0], "yaw": -90, "pitch": -4},
]
