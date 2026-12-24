"""Behind the stage at the Lull: the band room, the corridor to the stage door and the star's dressing room.

Green and cream paint, brown boards, bare bulbs and steam pipes. Doors: see WALLS in jazz_club.py.
Scripts are in game/props/jazz_club/back/, papers in data/documents/jazz_back.json and voices in
data/voices/jazz_back.json.
"""
import pathlib

from jazz_kit import *

B = "jazz_club/back/"
TRIM, OAK, PINE = "#54382a r0.55", "#6b4629 r0.55", "#a5814f r0.6"
PIPE, LAGGING, STEEL = "#8b8a82 r0.45 m0.6", "#d9d2bd r0.95", "#5b6d5e r0.5 m0.35"
CORAL_WALL = "#b97c6b r0.85"
GLASS_BULB = "#ffe2a8 g3"
TOP = 3.6
PROPS = {}


# --- Walls: cream over a rail, brown frames round the doors. Each room is one still prop with its origin on the floor's.

def side(facing, plane, a, c, holes=(), dado=GREEN, rail=1.16, upper=CREAM):
    """One wall as seen from inside. `holes` are (middle, width, top, bottom)."""
    parts = []
    way = 1 if facing in "se" else -1

    def slab(p, q, y0, y1, mat, out, thick):
        if q - p < 0.01 or y1 - y0 < 0.01:
            return
        at = plane + way * (out + thick / 2)
        parts.append(b(q - p, y1 - y0, thick, (p + q) / 2, y0, at, mat) if facing in "ns" else b(thick, y1 - y0, q - p, at, y0, (p + q) / 2, mat))

    edges, start = [], a
    for m, w, top, low in sorted(holes):
        edges.append((start, m - w / 2))
        slab(m - w / 2, m + w / 2, top, TOP, upper, 0, 0.006)
        if low == 0: # A door's frame.
            for s_ in (-1, 1):
                e = m + s_ * (w / 2 + 0.035)
                slab(e - 0.035, e + 0.035, 0, top + 0.07, TRIM, 0, 0.022)
            slab(m - w / 2, m + w / 2, top, top + 0.07, TRIM, 0, 0.022)
        elif dado:
            slab(m - w / 2, m + w / 2, 0, low, dado, 0, 0.006)
        start = m + w / 2
    edges.append((start, c))
    for p, q in edges:
        near = [abs(p - (m + w / 2)) < 0.01 and low == 0 for m, w, _, low in holes], [abs(q - (m - w / 2)) < 0.01 and low == 0 for m, w, _, low in holes]
        p2, q2 = p + (0.07 if any(near[0]) else 0), q - (0.07 if any(near[1]) else 0)
        slab(p, q, rail, TOP, upper, 0, 0.006)
        if dado:
            slab(p, q, 0, rail, dado, 0, 0.006)
        slab(p2, q2, rail - 0.02, rail + 0.035, TRIM, 0, 0.022)
        slab(p2, q2, 0, 0.15, TRIM, 0, 0.018)
    return parts


def shutters(facing, plane, a, c, y0=0.36, y1=3.26):
    """A window painted shut long ago, because a wall was built across it."""
    parts, n = [], max(round((c - a) / 0.45), 1)
    way = 1 if facing in "se" else -1
    w = (c - a) / n
    for i in range(n):
        z, x = a + w * (i + 0.5), plane + way * 0.03
        parts.append(b(0.03, y1 - y0, w - 0.01, x, y0, z, "#4f6a58 r0.5"))
        for k in range(17):
            parts.append(b(0.02, 0.1, w - 0.12, x + way * 0.018, y0 + 0.12 + k * 0.158, z, "#5d7966 r0.5", turn=[0, 0, 24 * way]))
    return parts


W17 = lambda m: (m, 1.7, 3.25, 0.35)
PROPS["jazz_back_walls"] = prop(
    side("s", 1.4, 8.1, 19.85, [(9, 1.4, 2.5, 0), (12.5, 0.95, 2.1, 0), (17.5, 0.95, 2.1, 0)])
    + side("n", 9.4, 8.1, 19.85, [(11, 0.95, 2.1, 0), (17, 0.95, 2.1, 0)])
    + side("e", 8.1, 1.4, 9.4, [(3.6, 0.95, 2.1, 0), (6.4, 0.9, 2.1, 0)])
    + side("w", 19.85, 1.4, 9.4, [(2.075, 1.35, 3.25, 0.35), W17(4.5), W17(7.1), (9.125, 0.55, 3.25, 0.35)])
    + side("e", 8.1, -5.9, 1.2) + side("w", 9.9, -5.9, 1.2) + side("s", -5.9, 8.1, 9.9, [(9, 1.0, 2.1, 0)]) + side("n", 1.2, 8.1, 9.9, [(9, 1.4, 2.5, 0)])
    + shutters("w", 19.85, 1.4, 2.75) + shutters("w", 19.85, 8.85, 9.4))
ROSE = dict(dado=CORAL_WALL, rail=1.02)
PROPS["jazz_back_dressing_walls"] = prop(
    side("s", 9.6, 14.1, 19.85, [(17, 0.95, 2.1, 0)], **ROSE) + side("n", 14.85, 14.1, 19.85, [W17(15.3), W17(17.9)], **ROSE)
    + side("e", 14.1, 9.6, 14.85, **ROSE) + side("w", 19.85, 9.6, 14.85, [(10.075, 0.95, 3.25, 0.35), W17(12.3)], **ROSE)
    + shutters("w", 19.85, 9.6, 10.55))


# --- Overhead

def pipe(pts, r, mat=PIPE):
    return tube(pts, r, mat, sides=10)


def bulb(x, y, z, drop=0.95):
    """A bare bulb on its cord."""
    return [tube([[0, y + 0.1, 0], [0, y + drop, 0]], 0.004, "#1b1a1c r0.8", x, 0, z, sides=5), lathe([[0, 0], [0.018, 0.002], [0.02, 0.05], [0.012, 0.062], [0, 0.062]], x, y + 0.05, z, "#b8924e r0.32 m0.9", sides=12),
            sph(0.062, 0.074, 0.062, x, y - 0.02, z, GLASS_BULB, sides=14), cyl(0.09, 0.02, x, y + drop - 0.02, z, "#e6dabd r0.5")]


def hanger(x, y, z, r):
    return [tube([[0, y, 0], [0, 3.6, 0]], 0.005, IRON, x, 0, z, sides=5), lathe([[r, 0], [r + 0.012, 0.004], [r + 0.012, 0.026], [r, 0.03]], x, y - 0.015, z, IRON, turn=[0, 0, 90], sides=12)]


BULBS = [(11.0, 5.6), (14.7, 4.2), (18.2, 6.0), (13.2, 8.2)]
HALLS = [(9.0, -4.2), (9.0, -1.0)]
over = []
for x, z in BULBS:
    over += bulb(x, 2.62, z)
for x, z in HALLS:
    over += bulb(x, 2.75, z, 0.82)
over += [pipe([[8.35, 3.32, 9.1], [19.55, 3.32, 9.1], [19.68, 3.32, 9.0], [19.68, 3.32, 8.8], [19.68, 3.32, 3.5], [19.68, 3.2, 3.38], [19.68, 0.28, 3.38]], 0.045, LAGGING), pipe([[8.35, 3.18, 9.22], [19.6, 3.18, 9.22]], 0.02), pipe([[8.35, 3.18, 9.22], [8.35, 3.3, 9.22], [8.35, 3.32, 9.1]], 0.02),
         pipe([[8.28, 0.1, 6.98], [8.28, 3.36, 6.98], [8.28, 3.44, 6.9], [8.28, 3.44, 1.6], [8.28, 3.44, -5.7]], 0.03, "#7f9a86 r0.5"), pipe([[8.4, 3.5, 1.55], [8.4, 3.5, -5.7]], 0.014, "#b8924e r0.4 m0.7")]
for x in range(10, 20, 2):
    over += hanger(x, 3.32, 9.1, 0.045)
for z in (4.5, 6.5, 8.2):
    over += [lathe([[0.045, 0], [0.057, 0.004], [0.057, 0.026], [0.045, 0.03]], 19.68, 3.305, z, IRON, turn=[90, 0, 0], sides=12)]
over += [lathe([[0.0, 0], [0.09, 0], [0.094, 0.01], [0.09, 0.02], [0.0, 0.02]], 14.0, 3.24, 9.0, "#a5382c r0.5", turn=[90, 0, 0], sides=18), cyl(0.03, 0.1, 14.0, 3.27, 9.04, PIPE, turn=[90, 0, 0])]
for z in (3.55, 7.3): # Beams.
    over.append(b(11.7, 0.16, 0.2, 13.95, 3.44, z, "jazz_cream"))
PROPS["jazz_back_overhead"] = prop(over)
PROPS["jazz_back_dressing_lamp"] = prop([cyl(0.12, 0.03, 0, 3.55, 0, BRASS_PAINT), tube([[0, 2.75, 0], [0, 3.56, 0]], 0.006, BRASS_PAINT, sides=6), lathe([[0.02, 0.2], [0.05, 0.19], [0.21, 0.02], [0.215, 0.0], [0.205, 0.005], [0.045, 0.175], [0, 0.18]], 0, 2.52, 0, SHADE, sides=26),
                                             sph(0.07, 0.08, 0.07, 0, 2.52, 0, GLASS_BULB, sides=14), lathe([[0, 0], [0.025, 0.004], [0.022, 0.06], [0, 0.06]], 0, 2.7, 0, BRASS_PAINT, sides=12)])


# --- The band room

board = [b(3.02, 1.74, 0.025, 0, 0.92, 0.0125, OAK), b(3.02, 0.03, 0.13, 0, 0.93, 0.08, OAK), b(3.02, 0.03, 0.012, 0, 0.955, 0.142, OAK)]
board += [cyl(0.012, 0.075, x, 0.962, 0.09, c, turn=[90, 20 * i, 0]) for i, (x, c) in enumerate([(-1.2, "#f4f0e2 r1"), (-1.1, "#f2dc90 r1"), (-0.98, "#f0c9c0 r1"), (0.9, "#f4f0e2 r1"), (1.02, "#bcd3e8 r1")])]
board += [b(0.15, 0.035, 0.055, 0.5, 0.962, 0.08, "#2b2622 r1", r=0.008), b(0.15, 0.015, 0.055, 0.5, 0.995, 0.08, PINE)]
PROPS["jazz_back_board"] = prop(board, script=B + "board")

BENCH_W = 1.5
shoe = [b(BENCH_W, 0.035, 0.34, 0, 0.415, 0, PINE, r=0.008, solid=True), b(BENCH_W, 0.02, 0.32, 0, 0.12, 0, PINE)]
shoe += [b(0.03, 0.42, 0.32, x, 0, 0, PINE, solid=True) for x in (-0.72, 0.72)]
for i, c in enumerate(["#3a2018 r0.4", "#17151a r0.3", "#6b3a22 r0.5", "#d9cfb4 r0.6"]): # Other people's street shoes.
    for s_ in (-1, 1):
        x = -0.52 + i * 0.35 + s_ * 0.05
        shoe += [sph(0.08, 0.06, 0.17, x, 0.143, 0.05, c, sides=12), sph(0.07, 0.085, 0.13, x, 0.143, -0.06, c, sides=12), b(0.074, 0.012, 0.25, x, 0.14, 0, "#17120f r0.8", r=0.004)]
PROPS["jazz_back_shoes"] = prop(shoe, script=B + "shoes")

PLANKS = ["#c29a62 r0.32", "#b98f56 r0.34", "#caa46e r0.32", "#bd955c r0.36"]
floor = [s(2.6, 0.03, 1.9, 0, 0, 0, "#6b4a2c r0.6", r=0.012)]
floor += [b(2.5, 0.006, 1.8 / 14 - 0.003, 0, 0.029, -0.9 + 1.8 * (i + 0.5) / 14, PLANKS[(i * 3) % 4]) for i in range(14)]
floor += [b(0.1, 0.004, 0.1, x, 0.0335, z, BRASS_PAINT, r=0.0015) for x in (-1.2, 1.2) for z in (-0.85, 0.85)]
floor += [b(0.04 + 0.05 * (i % 3), 0.0008, 0.006, -0.5 + (i * 0.37) % 1.1, 0.035, -0.45 + (i * 0.23) % 0.8, "#e0c290 r0.5", turn=[0, i * 47, 0]) for i in range(16)]
PROPS["jazz_back_tap_floor"] = prop(floor, script=B + "tap")

PROPS["jazz_back_lockers"] = prop([hit(2.31, 1.95, 0.44, 0, 0, 0)], script=B + "lockers")
PROPS["jazz_back_rail"] = prop([hit(1.5, 0.12, 0.44, 0, 0, 0)], script=B + "rail")
PROPS["jazz_back_note"] = prop([], script=B + "note")
PROPS["jazz_back_things"] = prop([], script=B + "things")
PROPS["jazz_back_speaker"] = prop([b(0.4, 0.38, 0.14, 0, 0, 0.07, OAK, r=0.02), *[b(0.012, 0.25, 0.008, -0.14 + i * 0.04, 0.1, 0.143, "#8a5f3a r0.5", r=0.003) for i in range(8)], b(0.32, 0.27, 0.004, 0, 0.09, 0.139, "#c9b98f r1"), cyl(0.06, 0.004, 0.12, 0.053, 0.14, BRASS_PAINT, turn=[90, 0, 0]),
                                    tube([[0, 0.38, 0.03], [0.02, 0.9, 0.01], [0.0, 1.7, 0.01]], 0.006, "#1b1a1c r0.8")], script=B + "speaker")

phone = [b(0.27, 0.5, 0.14, 0, 1.22, 0.06, "#17151a r0.3", r=0.02), b(0.22, 0.12, 0.02, 0, 1.57, 0.135, NICKEL, r=0.006), b(0.09, 0.09, 0.03, 0, 1.2, 0.135, NICKEL, r=0.008), cyl(0.125, 0.012, 0, 1.404, 0.131, "#e6dabd r0.5", turn=[90, 0, 0]),
         *[cyl(0.022, 0.012, -0.07 + i * 0.07, 1.66, 0.14, "#0e0d10 r0.4", turn=[90, 0, 0]) for i in range(3)], b(0.03, 0.03, 0.05, -0.135, 1.45, 0.1, NICKEL, r=0.006), b(0.3, 0.02, 0.2, 0, 1.08, 0.1, OAK, r=0.006), b(0.25, 0.04, 0.16, 0, 1.1, 0.1, "#d9cfb4 r0.9"),
         tube([[-0.1, 1.24, 0.1], [-0.12, 0.98, 0.14], [-0.16, 1.02, 0.15], [-0.14, 1.3, 0.13]], 0.007, "#1b1a1c r0.7"), b(0.9, 0.95, 0.03, 0, 1.1, 0.0, "#4a2f22 r0.6", r=0.004), tube([[0, 1.72, 0.03], [0, 3.4, 0.02]], 0.01, PIPE)]
PROPS["jazz_back_phone"] = prop(phone, script=B + "phone")
PROPS["jazz_back_clock"] = prop([hit(0.62, 2.15, 0.38, 0, 0, 0)], [model("vintage_grandfather_clock_01")], script=B + "clock")

cork = [b(1.26, 0.94, 0.026, 0, 0, 0.013, "#b08a5a r1"), *[b(1.32, 0.035, 0.04, 0, y, 0.02, OAK) for y in (-0.02, 0.925)], *[b(0.035, 0.98, 0.04, x, -0.02, 0.02, OAK) for x in (-0.645, 0.645)], b(0.42, 0.06, 0.002, 0, 0.845, 0.027, "#e9dfc4 r0.9")]
PROPS["jazz_back_cork"] = prop(cork)

PROPS["jazz_back_radiator"] = prop([hit(1.1, 0.78, 0.2, 0, 0, 0), *[b(0.068, 0.62, 0.15, -0.45 + i * 0.1, 0.1, 0, "#b9b3a0 r0.45 m0.4", r=0.03) for i in range(10)], *[cyl(0.045, 1.0, 0, y, 0, "#a8a290 r0.45 m0.4", turn=[0, 0, 90]) for y in (-0.33, 0.13)],
                                    b(0.06, 0.12, 0.14, -0.45, 0, 0, "#a8a290 r0.45 m0.4", r=0.015), b(0.06, 0.12, 0.14, 0.45, 0, 0, "#a8a290 r0.45 m0.4", r=0.015), tube([[0.5, 0.17, 0], [0.6, 0.17, 0], [0.6, 0, 0]], 0.018, PIPE)], script=B + "radiator")

ironing = [b(1.05, 0.02, 0.34, -0.06, 0.84, 0, "#c9bfa4 r1", r=0.009), b(1.05, 0.016, 0.33, -0.06, 0.858, 0, "#e6dcc2 r1", r=0.007), b(0.2, 0.034, 0.2, 0.5, 0.84, 0, NICKEL, r=0.008), hit(1.2, 0.86, 0.3, 0, 0, 0)]
for z in (-0.11, 0.11):
    ironing += [tube([[-0.45, 0.02, z * 1.5], [0.35, 0.84, z]], 0.014, PINE), tube([[0.45, 0.02, z * 1.5], [-0.35, 0.84, z]], 0.014, PINE)]
ironing += [tube([[-0.45, 0.02, -0.17], [-0.45, 0.02, 0.17]], 0.014, PINE), tube([[0.45, 0.02, -0.17], [0.45, 0.02, 0.17]], 0.014, PINE)]
PROPS["jazz_back_ironing"] = prop(ironing, script=B + "iron")

bench = [s(1.7, 0.05, 0.6, 0, 0.81, 0, "#8a6238 r0.6", r=0.008), b(1.6, 0.03, 0.5, 0, 0.2, 0, PINE), b(1.7, 0.12, 0.02, 0, 0.86, -0.29, "#8a6238 r0.6"), hit(1.6, 0.8, 0.4, 0, 0, -0.06)]
bench += [b(0.08, 0.81, 0.08, x, 0, z, "#7a5530 r0.65") for x in (-0.78, 0.78) for z in (-0.24, 0.24)]
bench += [b(0.34, 0.012, 0.24, -0.06, 0.86, 0.06, "#4f6a58 r1"), b(0.2, 0.16, 0.3, -0.6, 0.23, 0, "#7a2430 r0.6"), b(0.3, 0.1, 0.22, -0.2, 0.23, 0.05, "#b08a5a r0.9"), b(0.24, 0.2, 0.3, 0.4, 0.23, 0, "#3f5a48 r0.7")]
bench += [cyl(0.05, 0.075, 0.7 - i * 0.075, 0.86, -0.2, c) for i, c in enumerate(["#8f938e r0.4 m0.7", "#c9a24a r0.5", "#7a2430 r0.5"])] # Tins of screws and corks.
bench += [tube([[0, 0, 0], [0.004 * (i % 2), 0.15, 0.01 * i - 0.02]], 0.004, c, 0.7 + 0.008 * i - 0.01, 0.9, -0.2, sides=6) for i, c in enumerate(["#c9a24a r0.5", "#7a2430 r0.5", "#c9c8c4 r0.25 m1"])]
bench += [tube([[0, 0, 0], [0, 0.3, 0], [0.02, 0.36, 0.05], [0.05, 0.38, 0.14]], 0.008, BRASS_PAINT, 0.24, 0.86, -0.22), lathe([[0.03, 0.09], [0.05, 0.085], [0.085, 0.0], [0.08, 0.002], [0.045, 0.075], [0, 0.08]], 0.3, 1.16, -0.06, "#4f6a58 r0.4", sides=20), cyl(0.12, 0.02, 0.24, 0.86, -0.22, BRASS_PAINT), sph(0.05, 0.05, 0.05, 0.3, 1.165, -0.06, GLASS_BULB, sides=12)]
PROPS["jazz_back_bench"] = prop(bench, script=B + "bench")

PROPS["jazz_back_cases"] = prop([hit(0.62, 0.18, 0.28, -0.62, 0, 0), hit(0.8, 0.32, 0.32, 0.18, 0, 0), # And one that stands: a bass is out, its cover is not.
                                 ], script=B + "cases")
basin = [b(0.6, 0.05, 0.46, 0, 0.76, 0, "hotel_china", r=0.02), b(0.62, 0.13, 0.05, 0, 0.78, 0.215, "hotel_china", r=0.024), b(0.62, 0.3, 0.07, 0, 0.78, -0.2, "hotel_china", r=0.024), b(0.05, 0.13, 0.46, -0.285, 0.78, 0, "hotel_china", r=0.024), b(0.05, 0.13, 0.46, 0.285, 0.78, 0, "hotel_china", r=0.024),
         tube([[0, 0.76, 0], [0, 0.46, 0], [0.03, 0.41, 0], [0.09, 0.41, 0], [0.12, 0.46, 0], [0.12, 0.52, -0.02], [0.12, 0.54, -0.08], [0.12, 0.54, -0.22]], 0.022, PIPE), hit(0.6, 0.9, 0.44, 0, 0, 0), b(0.44, 0.34, 0.02, 0, 1.36, -0.21, "#c9ccca r0.08 m1"), b(0.48, 0.02, 0.03, 0, 1.34, -0.21, OAK), b(0.48, 0.02, 0.03, 0, 1.7, -0.21, OAK),
         b(0.02, 0.36, 0.03, -0.23, 1.35, -0.21, OAK), b(0.02, 0.36, 0.03, 0.23, 1.35, -0.21, OAK), b(0.07, 0.022, 0.045, 0.2, 0.92, -0.15, "#c98a3a r0.4", r=0.01), tube([[-0.3, 0.66, 0.16], [-0.34, 0.66, 0.16], [-0.34, 0.66, -0.16], [-0.3, 0.66, -0.16]], 0.007, NICKEL), b(0.012, 0.42, 0.2, -0.342, 0.27, 0.02, "#e6e0cf r1", r=0.005)]
PROPS["jazz_back_sink"] = prop(basin, script="tap", )
counter = [s(1.7, 0.04, 0.56, 0, 0.84, 0, "#8f3a2c r0.35", r=0.008), b(1.68, 0.12, 0.44, 0, 0, -0.03, "#2c332d r0.7", solid=True), b(1.7, 0.02, 0.5, 0, 0.12, 0, "#6f8a76 r0.5"), b(1.7, 0.72, 0.02, 0, 0.12, -0.25, "#6f8a76 r0.5", solid=True), b(1.7, 0.06, 0.5, 0, 0.78, 0, "#7f9a86 r0.5", solid=True), hit(1.68, 0.8, 0.4, 0, 0, -0.04)]
counter += [b(0.03, 0.72, 0.52, x, 0.12, 0, "#7f9a86 r0.5") for x in (-0.835, -0.275, 0.275, 0.835)]
counter += [b(1.7, 0.02, 0.19, 0, 1.38, -0.18, PINE), b(0.02, 0.12, 0.14, -0.7, 1.26, -0.2, PINE), b(0.02, 0.12, 0.14, 0.7, 1.26, -0.2, PINE)]
MUGS = ["#d9694f r0.3", "#18203f r0.3", "#e6dabd r0.3", "#4f6a58 r0.3", "#c9a24a r0.3", "#e6dabd r0.3", "#7a2430 r0.3"]
for i, c in enumerate(MUGS):
    x = -0.72 + i * 0.24
    counter += [lathe([[0.034, 0], [0.038, 0.004], [0.038, 0.09], [0.034, 0.09], [0.032, 0.01], [0, 0.01]], x, 1.4, -0.17, c, sides=16), tube([[0.036, 0.07, 0], [0.062, 0.062, 0], [0.062, 0.03, 0], [0.036, 0.02, 0]], 0.005, c, x, 1.4, -0.17, sides=6)]
counter += [lathe([[0.05, 0], [0.055, 0.01], [0.055, 0.12], [0.04, 0.14], [0.02, 0.15], [0, 0.165]], 0.76, 0.88, -0.12, NICKEL, sides=18), b(0.28, 0.012, 0.2, 0.62, 0.88, 0.12, "#e6e0cf r1", r=0.004)]
PROPS["jazz_back_counter"] = prop(counter, script=B + "counter")
urn = [lathe([[0.1, 0], [0.12, 0.012], [0.12, 0.03], [0.135, 0.05], [0.14, 0.34], [0.135, 0.36], [0.14, 0.37], [0.09, 0.42], [0.03, 0.44], [0, 0.44]], 0, 0.09, -0.05, NICKEL, sides=28), sph(0.035, 0.035, 0.035, 0, 0.525, -0.05, "#17151a r0.4", sides=12), *[tube([[x, 0, z], [x * 0.8, 0.1, z * 0.8]], 0.009, IRON, 0, 0, -0.05, sides=6) for x in (-0.11, 0.11) for z in (-0.11, 0.11)],
       tube([[0, 0.23, 0.08], [0, 0.23, 0.13], [0, 0.2, 0.135]], 0.01, BRASS_PAINT), b(0.012, 0.045, 0.012, 0, 0.235, 0.1, "#17151a r0.4", r=0.004), cyl(0.013, 0.2, 0.09, 0.17, 0.07, "#6a3a1c r0.08"), b(0.2, 0.012, 0.16, 0, 0, 0.13, NICKEL, r=0.004), *[tube([[s_ * 0.14, 0.36, 0], [s_ * 0.18, 0.35, 0], [s_ * 0.18, 0.28, 0], [s_ * 0.14, 0.27, 0]], 0.008, "#17151a r0.4", 0, 0, -0.05) for s_ in (-1, 1)]]
PROPS["jazz_back_urn"] = prop(urn, script="tv_studio/green/pourer")
ice = [b(0.76, 0.12, 0.5, 0, 0, 0, "#5a3a22 r0.6"), b(0.76, 0.03, 0.56, 0, 1.3, 0, "#8a5f3a r0.5", r=0.008), b(0.74, 0.03, 0.5, 0, 0.78, 0.0, "#8a5f3a r0.5"), b(0.76, 1.18, 0.02, 0, 0.12, -0.27, "#d8dcd8 r0.4"), *[b(0.03, 1.2, 0.54, x, 0.1, 0, "#8a5f3a r0.5") for x in (-0.365, 0.365)], hit(0.76, 1.33, 0.56, 0, 0, 0), b(0.2, 0.05, 0.004, 0, 1.315, 0.281, BRASS_PAINT)]
PROPS["jazz_back_icebox"] = prop(ice, script=B + "icebox")
PROPS["jazz_back_piano"] = prop([], scene="res://game/music/upright_piano.tscn")

# Seats: nothing matches.
PROPS["jazz_back_sofa"] = prop([hit(1.5, 0.42, 0.6, 0, 0, 0), b(0.7, 0.02, 0.5, 0.36, 0.42, 0.0, "#d9694f r1", r=0.008, turn=[0, 5, 0]), b(0.36, 0.3, 0.1, -0.5, 0.43, -0.12, "#c9b98f r1", r=0.045, turn=[-18, 12, 0])], [model("Sofa_01")], seats=[{"at": [-0.36, 0.42, 0.05], "size": [0.72, 0.85, 0.65]}, {"at": [0.36, 0.42, 0.05], "size": [0.72, 0.85, 0.65]}])
PROPS["jazz_back_armchair"] = prop([hit(0.78, 0.5, 0.74, 0, 0, 0)], [model("ArmChair_01")], seats=[{"at": [0, 0.46, 0.06], "size": [0.8, 1.05, 0.76]}])
PROPS["jazz_back_chair_school"] = prop([hit(0.46, 0.45, 0.46, 0, 0, 0)], [model("SchoolChair_01")], seats=[{"at": [0, 0.46, 0.02], "size": [0.5, 1.0, 0.56]}])
PROPS["jazz_back_chair_green"] = prop([hit(0.6, 0.45, 0.56, 0, 0, -0.03)], [model("GreenChair_01")], seats=[{"at": [0, 0.47, 0.02], "size": [0.66, 1.05, 0.64]}])
PROPS["jazz_back_stool"] = prop([hit(0.38, 0.43, 0.38, 0, 0, 0)], [model("wooden_stool_01")], seats=[{"at": [0, 0.45, 0], "size": [0.42, 0.5, 0.42]}])
bent = "#3a2018 r0.35" # A bentwood chair from the hall.
PROPS["jazz_back_chair_bent"] = prop([cyl(0.4, 0.03, 0, 0.44, 0, bent, solid=True), cyl(0.35, 0.012, 0, 0.468, 0, "#c9a26a r0.8"), tube([[-0.17, 0.46, -0.13], [-0.19, 0.8, -0.2], [-0.12, 0.95, -0.23], [0, 0.985, -0.24], [0.12, 0.95, -0.23], [0.19, 0.8, -0.2], [0.17, 0.46, -0.13]], 0.013, bent, sides=10),
    tube([[-0.09, 0.46, -0.17], [-0.1, 0.72, -0.2], [0, 0.82, -0.215], [0.1, 0.72, -0.2], [0.09, 0.46, -0.17]], 0.009, bent), *[tube([[x, 0, z], [x * 0.78, 0.45, z * 0.78]], 0.015, bent) for x in (-0.18, 0.18) for z in (-0.18, 0.18)], lathe([[0.145, 0], [0.155, 0.006], [0.145, 0.012]], 0, 0.2, 0, bent, sides=20)], seats=[{"at": [0, 0.48, 0.02], "size": [0.44, 0.98, 0.46]}])
PROPS["jazz_back_card_table"] = prop([s(0.8, 0.03, 0.8, 0, 0.7, 0, OAK, r=0.01), b(0.72, 0.004, 0.72, 0, 0.729, 0, "#3f5a48 r1"), *[tube([[x, 0, z], [x * 0.94, 0.7, z * 0.94]], 0.018, OAK) for x in (-0.35, 0.35) for z in (-0.35, 0.35)], hit(0.7, 0.7, 0.7, 0, 0, 0)])
PROPS["jazz_back_checkers"] = prop([], script="basement/vault/checkers")
low = [s(1.0, 0.035, 0.5, 0, 0.4, 0, OAK, r=0.01), b(0.9, 0.02, 0.4, 0, 0.14, 0, OAK), *[b(0.05, 0.4, 0.05, x, 0, z, OAK) for x in (-0.44, 0.44) for z in (-0.19, 0.19)], hit(0.9, 0.38, 0.4, 0, 0, 0)]
low += [lathe([[0.05, 0], [0.055, 0.02], [0.05, 0.022], [0.04, 0.008], [0, 0.008]], 0.4, 0.435, -0.13, "#7fa0a8 r0.1", sides=18), *[b(0.2, 0.008, 0.27, -0.2 + 0.03 * i, 0.16 + 0.0085 * i, 0, c, turn=[0, 6 * i, 0]) for i, c in enumerate(["#d9cfb4 r0.8", "#a5382c r0.7", "#2f5a6e r0.7", "#d9cfb4 r0.8"])], b(0.05, 0.004, 0.04, 0.4, 0.435, 0.12, "#d9694f r0.7", turn=[0, 20, 0])]
PROPS["jazz_back_low_table"] = prop(low)
PROPS["jazz_back_rug"] = prop([b(2.4, 0.008, 2.0, 0, 0.001, 0, "#7a3a30 r1"), b(2.2, 0.0085, 1.8, 0, 0.001, 0, "#2a3350 r1"), b(1.95, 0.009, 1.55, 0, 0.001, 0, "#7a3a30 r1"), *[b(0.36, 0.0095, 0.36, -0.7 + 0.35 * (i % 5), 0.001, -0.5 + 0.5 * (i // 5), "#c08a5a r1" if i % 2 else "#2a3350 r1", turn=[0, 45, 0]) for i in range(15)]])
PROPS["jazz_back_pad"] = prop([*[tube([[0, 0.3, 0], [0.24 * math.cos(a), 0, 0.24 * math.sin(a)]], 0.009, NICKEL) for a in (0.5, 2.6, 4.7)], cyl(0.022, 0.42, 0, 0.26, 0, NICKEL), cyl(0.28, 0.035, 0, 0.68, 0, PINE, turn=[8, 0, 0]), cyl(0.2, 0.02, 0, 0.712, 0.002, "#3c3a38 r0.95", turn=[8, 0, 0]), tube([[-0.12, 0.73, 0.1], [0.1, 0.755, -0.12]], 0.007, "#c9a26a r0.5"), hit(0.2, 0.7, 0.2, 0, 0, 0)], script=B + "practice")

stand = [*[tube([[0, 0.34, 0], [0.27 * math.cos(a), 0.01, 0.27 * math.sin(a)]], 0.007, IRON) for a in (0.5, 2.6, 4.7)], cyl(0.018, 0.9, 0, 0.2, 0, IRON), b(0.46, 0.3, 0.006, 0, 1.06, 0.02, IRON, turn=[-20, 0, 0]), b(0.46, 0.012, 0.05, 0, 1.06, 0.095, IRON), hit(0.24, 1.0, 0.24, 0, 0, 0)]
stand += [b(0.2, 0.27, 0.003, x, 1.075, 0.032, "#ece4cc r0.9", turn=[-20, 0, r]) for x, r in ((-0.1, 1), (0.1, -2))] + [b(0.16, 0.0012, 0.002, x, 1.11 + 0.045 * k + 0.0045 * n, 0.058 - 0.364 * (0.035 + 0.045 * k + 0.0045 * n), "#4a4238 r1", turn=[-20, 0, 0]) for x in (-0.1, 0.1) for k in range(5) for n in range(3)]
PROPS["jazz_back_stand"] = prop(stand)
PROPS["jazz_back_lamp"] = prop([cyl(0.3, 0.025, 0, 0, 0, BRASS_PAINT, solid=True), cyl(0.022, 1.42, 0, 0.02, 0, BRASS_PAINT), lathe([[0.215, 0], [0.13, 0.24], [0.125, 0.238], [0.205, 0.002]], 0, 1.36, 0, SHADE, sides=28), lathe([[0.217, 0], [0.221, 0.006], [0.215, 0.014]], 0, 1.357, 0, CORAL, sides=28), sph(0.06, 0.08, 0.06, 0, 1.42, 0, GLASS_BULB, sides=12), tube([[0.07, 1.36, 0], [0.07, 1.24, 0]], 0.0025, BRASS_PAINT, sides=5), hit(0.12, 1.3, 0.12, 0, 0, 0)])
# A clothesline over the ironing board: socks for four, and nobody's undershirt.
LINE = [[-1.0, 0, 0], [-0.5, -0.05, 0], [0, -0.07, 0], [0.5, -0.05, 0], [1.0, 0, 0]]
wash = [tube(LINE, 0.003, "#d9cfb4 r0.9", sides=5)]
for i, (x, c) in enumerate([(-0.8, "#18203f r0.95"), (-0.68, "#18203f r0.95"), (0.52, "#7a2430 r0.95"), (0.64, "#7a2430 r0.95"), (0.76, "#4f6a58 r0.95")]):
    y = -0.03 - 0.012 * (1 - abs(x)) - 0.03
    wash += [tube([[x, y, 0], [x + 0.004, y - 0.2, 0.004], [x + 0.012, y - 0.26, 0.012], [x + 0.085, y - 0.29, 0.018]], 0.031, c, sides=10), b(0.012, 0.05, 0.016, x, y + 0.005, 0, PINE)]
wash += [prism([[-0.2, -0.52], [0.2, -0.52], [0.2, -0.14], [0.3, -0.2], [0.34, -0.1], [0.2, 0.0], [0.09, 0.0], [0.05, -0.08], [-0.05, -0.08], [-0.09, 0.0], [-0.2, 0.0], [-0.34, -0.1], [-0.3, -0.2], [-0.2, -0.14]], 0.02, -0.26, -0.06, 0, "#efe9da r0.95")]
wash += [b(0.24, 0.24, 0.004, 0.24, -0.3, 0, "#d9694f r0.95", turn=[0, 0, 2])] + [b(0.012, 0.05, 0.016, x, -0.085, 0, PINE) for x in (-0.44, -0.1, 0.14, 0.34)]
PROPS["jazz_back_clothesline"] = prop(wash)

# --- The corridor

PROPS["jazz_back_sign_in"] = prop([b(0.42, 0.5, 0.016, 0, -0.25, 0.0, OAK), b(0.36, 0.44, 0.002, -0.005, -0.215, 0.009, "#ece4cc r0.9"), *[b(0.32, 0.0008, 0.0008, -0.01, 0.155 - i * 0.0272, 0.0105, "#8a9aa8 r0.9") for i in range(14)], b(0.06, 0.02, 0.012, 0, 0.225, 0.014, NICKEL, r=0.004)], script=B + "sign_in")
PROPS["jazz_back_hall_bench"] = prop([s(1.3, 0.04, 0.3, 0, 0.42, 0, PINE, r=0.01), *[b(0.05, 0.42, 0.26, x, 0, 0, PINE, solid=True) for x in (-0.55, 0.55)], b(1.1, 0.08, 0.02, 0, 0.3, 0, PINE), b(1.4, 0.12, 0.02, 0, 1.62, -0.135, OAK), *[tube([[x, 1.68, -0.12], [x, 1.66, -0.06], [x, 1.7, -0.045]], 0.007, BRASS_PAINT) for x in (-0.55, -0.28, 0, 0.28, 0.55)],
    lathe([[0.13, 0], [0.135, 0.005], [0.085, 0.012], [0.08, 0.08], [0.05, 0.1], [0, 0.09]], 0.28, 1.6, -0.03, "#3a3434 r0.95", turn=[62, 0, 0], sides=22), tube([[-0.28, 1.66, -0.05], [-0.31, 1.4, -0.06], [-0.3, 1.1, -0.06], [-0.27, 0.92, -0.07]], 0.03, "#d9694f r1", sides=8), tube([[-0.28, 1.66, -0.05], [-0.24, 1.35, -0.06], [-0.23, 1.0, -0.07]], 0.028, "#d9694f r1", sides=8), tube([[0.75, 0.0, 0.02], [0.76, 0.86, -0.1], [0.76, 0.91, -0.1], [0.76, 0.93, -0.07], [0.76, 0.9, -0.04]], 0.011, "#2c1c14 r0.4")],
    seats=[{"at": [-0.32, 0.46, 0], "size": [0.6, 0.6, 0.4]}, {"at": [0.32, 0.46, 0], "size": [0.6, 0.6, 0.4]}])
PROPS["jazz_back_buckets"] = prop([b(0.72, 0.09, 0.02, 0, 1.3, 0.01, "#a5382c r0.5"), *[q for x in (-0.22, 0.22) for q in (tube([[x, 1.33, 0.02], [x, 1.32, 0.08], [x, 1.35, 0.09]], 0.007, IRON), lathe([[0.09, 0], [0.13, 0.22], [0.125, 0.22], [0.086, 0.01], [0, 0.01]], x, 0.94, 0.14, "#a5382c r0.45", sides=22), cyl(0.23, 0.01, x, 1.12, 0.14, "#c9b27a r1"), tube([[x - 0.125, 1.15, 0.14], [x - 0.07, 1.29, 0.1], [x, 1.33, 0.085], [x + 0.07, 1.29, 0.1], [x + 0.125, 1.15, 0.14]], 0.004, IRON, sides=6))]])

# --- The dressing room

IV, GOLD = "#dccfae r0.35", BRASS_PAINT
van = [s(1.5, 0.035, 0.5, 0, 0.725, 0, "#e9dfc6 r0.25", r=0.012), b(1.5, 0.03, 0.03, 0, 0.69, 0.235, GOLD, r=0.006)]
for sx in (-1, 1):
    x = sx * 0.52
    van += [b(0.02, 0.64, 0.44, x + d, 0.06, 0, IV) for d in (-0.185, 0.185)] + [b(0.38, 0.62, 0.015, x, 0.07, -0.22, IV), b(0.39, 0.02, 0.45, x, 0.06, 0, IV), b(0.36, 0.06, 0.4, x, 0, 0, "#8f7f60 r0.5"), hit(0.38, 0.7, 0.42, x, 0, -0.01)]
van += [b(1.2, 1.06, 0.03, 0, 0.83, -0.23, IV, r=0.012), b(1.3, 0.04, 0.05, 0, 1.87, -0.225, GOLD, r=0.012), b(0.4, 0.1, 0.02, 0, 1.9, -0.225, GOLD, r=0.009), hit(1.3, 1.1, 0.05, 0, 0.8, -0.23)]
van += [b(0.085, 0.13, 0.004, -0.34, 1.7, -0.19, "#d9cfb4 r0.8", turn=[-6, 0, 7]), b(0.07, 0.1, 0.005, -0.34, 1.716, -0.187, "#5b4a3a r0.8", turn=[-6, 0, 7]), b(0.2, 0.004, 0.13, -0.05, 0.762, 0.12, "#f0ece0 r1", turn=[0, 9, 0]), b(0.02, 0.018, 0.17, -0.18, 0.763, 0.14, "#b56a42 r0.4 m0.5", r=0.007), sph(0.07, 0.02, 0.09, -0.18, 0.763, 0.03, "#d9a08c r0.4", sides=14)]
PROPS["jazz_back_vanity"] = prop(van, script=B + "vanity")
PROPS["jazz_back_lipsticks"] = prop([b(0.23, 0.012, 0.07, 0, 0, 0, GOLD, r=0.004), b(0.22, 0.018, 0.05, 0, 0.012, 0, "#e9dfc6 r0.3", r=0.006)], script="tv_studio/dressing/lipsticks")
PROPS["jazz_back_vanity_stool"] = prop([cyl(0.42, 0.09, 0, 0.4, 0, "#d9694f r0.95", solid=True), lathe([[0.2, 0], [0.215, 0.02], [0.212, 0.07], [0.17, 0.095], [0, 0.1]], 0, 0.4, 0, "#d9694f r0.95", sides=28), lathe([[0.212, 0], [0.218, 0.01], [0.212, 0.02]], 0, 0.4, 0, GOLD, sides=28), *[tube([[0.16 * math.cos(a), 0.4, 0.16 * math.sin(a)], [0.2 * math.cos(a), 0, 0.2 * math.sin(a)]], 0.012, GOLD) for a in (0.785, 2.356, 3.927, 5.498)]], seats=[{"at": [0, 0.49, 0], "size": [0.44, 0.5, 0.44]}])
PROPS["jazz_back_trunk"] = prop([hit(1.1, 1.22, 0.42, 0, 0, -0.38)], script=B + "trunk")
gram = [*[b(0.03, 0.86, 0.5, x, 0.0, -0.02, OAK, solid=True) for x in (-0.27, 0.27)], b(0.57, 0.03, 0.52, 0, 0.62, -0.01, OAK), b(0.57, 0.03, 0.52, 0, 0.34, -0.01, OAK), b(0.57, 0.03, 0.52, 0, 0.03, -0.01, OAK), b(0.54, 0.84, 0.015, 0, 0.0, -0.26, "#4a2f1c r0.6"), b(0.6, 0.03, 0.55, 0, 0.85, -0.01, OAK, r=0.008, solid=True), hit(0.52, 0.85, 0.4, 0, 0, -0.05),
        b(0.42, 0.1, 0.4, 0, 0.88, 0.0, "#7a4a28 r0.3", r=0.01), b(0.45, 0.02, 0.43, 0, 0.88, 0.0, "#5a3218 r0.3", r=0.006), b(0.45, 0.014, 0.43, 0, 0.97, 0.0, "#5a3218 r0.3", r=0.005), b(0.54, 0.24, 0.02, 0, 0.065, 0.24, "#7a4a28 r0.35"), b(0.1, 0.02, 0.02, 0, 0.2, 0.26, GOLD, r=0.006), cyl(0.04, 0.01, 0.12, 0.984, 0.17, "#c9c8c4 r0.25 m1")]
PROPS["jazz_back_gramophone"] = prop(gram, script=B + "gramophone")
shelf = [*[s(0.03, 0.8, 0.34, x, 0, 0, IV) for x in (-0.5, 0.5)], *[b(1.0, 0.025, 0.34, 0, y, 0, IV, solid=True) for y in (0.05, 0.4)], s(1.06, 0.03, 0.36, 0, 0.8, 0, "#e9dfc6 r0.25", r=0.008), b(1.0, 0.76, 0.012, 0, 0.04, -0.16, CORAL_WALL)]
shelf += [*[b(0.035, 0.2, 0.15, -0.42 + i * 0.045, 0.425, -0.04, c) for i, c in enumerate(["#7a2430 r0.7", "#18203f r0.7", "#c9a24a r0.7", "#4f6a58 r0.7", "#e6dabd r0.8", "#7a2430 r0.7"])], b(0.36, 0.14, 0.24, 0.24, 0.425, 0, "#b08a5a r0.8", r=0.01)]
PROPS["jazz_back_shelf"] = prop(shelf)
PROPS["jazz_back_chaise"] = prop([s(1.96, 0.45, 0.84, 0, 0, -0.03, "none"), b(0.5, 0.12, 0.34, -0.66, 0.5, 0, "#d9694f r0.95", r=0.05), b(0.9, 0.03, 0.8, 0.42, 0.46, 0.01, "#18203f r1", r=0.012), b(0.9, 0.3, 0.02, 0.42, 0.18, 0.395, "#18203f r1")], [model("vintage_day_bed")], script=B + "chaise", seats=[{"at": [0.35, 0.5, 0.0], "size": [1.2, 0.9, 0.8]}])
PROPS["jazz_back_side_table"] = prop([hit(0.34, 0.74, 0.34, 0, 0, 0)], [model("side_table_tall_01")])
PROPS["jazz_back_nightstand"] = prop([hit(0.56, 0.7, 0.42, 0, 0, 0)], [model("ClassicNightstand_01")])
PROPS["jazz_back_gift_table"] = prop([s(1.2, 0.03, 0.42, 0, 0.72, 0, "#e9dfc6 r0.25", r=0.01), b(1.1, 0.07, 0.36, 0, 0.655, 0, IV), *[tube([[x, 0.66, z], [x * 1.02, 0.3, z * 1.05], [x * 0.98, 0, z]], 0.016, IV) for x in (-0.52, 0.52) for z in (-0.15, 0.15)], hit(1.1, 0.7, 0.36, 0, 0, 0), b(0.24, 0.004, 0.19, 0.0, 0.75, 0.05, "#c9b98f r0.9", turn=[0, 8, 0])])
screen = [hit(1.6, 1.75, 0.1, 0, 0, 0)]
for i, x in enumerate((-0.54, 0, 0.54)):
    a = 13 if i % 2 == 0 else -13
    screen += [b(0.5, 1.62, 0.012, x, 0.1, 0, "#d9c3a0 r0.9", turn=[0, a, 0]), b(0.53, 0.04, 0.03, x, 0.06, 0, "#7a2f24 r0.25", turn=[0, a, 0]), b(0.53, 0.04, 0.03, x, 1.71, 0, "#7a2f24 r0.25", turn=[0, a, 0])]
    for s_ in (-1, 1):
        t = math.radians(a)
        screen.append(b(0.03, 1.75, 0.03, x + s_ * 0.255 * math.cos(t), 0, -s_ * 0.255 * math.sin(t), "#7a2f24 r0.25"))
    for k in range(5): # Reeds and a low moon, painted.
        screen.append(tube([[-0.12 + 0.06 * k, 0.12, 0.012], [-0.1 + 0.055 * k, 0.7 + 0.1 * (k % 3), 0.012], [-0.02 + 0.04 * k, 1.1 + 0.12 * ((k + i) % 3), 0.012]], 0.004, "#4f6a58 r0.8", x, 0, 0.004, sides=4))
screen.append(cyl(0.2, 0.004, 0.54, 1.43, 0.03, "#d9694f r0.8", turn=[90, 0, 0]))
PROPS["jazz_back_screen"] = prop(screen)
PROPS["jazz_back_star"] = prop([], script=B + "star")
PROPS["jazz_back_shade"] = prop([], script=B + "shade")
PROPS["jazz_back_dress_rug"] = prop([cyl(2.3, 0.008, 0, 0.001, 0, "#c98f78 r1"), cyl(2.12, 0.0085, 0, 0.001, 0, "#e3d2b4 r1"), cyl(1.6, 0.009, 0, 0.001, 0, "#c98f78 r1"), cyl(1.5, 0.0095, 0, 0.001, 0, "#e3d2b4 r1")])


def with_set(prop_, **k):
    """P, for scripts with a value called `kind`, which P already uses."""
    prop_["set"] = {**prop_.get("set", {}), **k}
    return prop_


def note(id, x, z, yaw, y, text, **k):
    return P("back_note_" + id, "jazz_back_note", x, z, yaw, y, text=text, **k)


def pinned(id, x, z, yaw, y, text):
    return paper("back_" + id, x, z, yaw, y, "jazz_back/" + text, standing=True)


# Photographs, posters and sheet music, from the `gallery` area: id, picture, x, z, yaw, height of the middle.
PICTURES = [
    ("wings", "wpa_vaudeville", 8.108, -0.35, 90, 1.72), ("tuba", "wpa_tuba", 8.108, -5.35, 90, 1.72), ("ten_acts", "wpa_ten_acts", 9.892, -2.45, -90, 1.9), ("dancers", "dancers", 8.108, -3.1, 90, 1.95),
    ("midnight", "wpa_midnight", 14.0, 9.392, 180, 2.3), ("banjo", "wpa_quartet", 9.95, 9.392, 180, 2.5), ("apollo", "apollo", 18.2, 9.392, 180, 1.95), ("nicks", "nicks", 18.75, 9.392, 180, 2.0), ("ellington", "ellington", 19.3, 9.392, 180, 1.95),
    ("music_1", "music_dog", 15.2, 9.392, 180, 1.95), ("music_2", "music_dusting", 15.62, 9.392, 180, 1.98), ("music_3", "music_wabash", 16.02, 9.392, 180, 1.94), ("rest", "wpa_swing", 8.108, 7.9, 90, 2.25), ("catlett", "catlett", 19.842, 5.85, -90, 2.1), ("pettiford", "pettiford", 18.6, 1.408, 0, 2.05),
    ("vaughan", "vaughan", 14.108, 10.25, 90, 2.0), ("holiday_mister", "holiday_mister", 14.108, 13.4, 90, 1.95), ("horne", "horne", 14.108, 14.0, 90, 2.1), ("williams_home", "williams_home", 19.842, 13.75, -90, 1.7), ("street_singer", "street_singer", 19.842, 11.05, -90, 1.8), ("down_hearted", "music_down_hearted", 19.0, 9.608, 0, 1.75), ("babies", "music_babies", 15.45, 9.608, 0, 1.75), ("ball", "wpa_ball", 16.6, 14.842, 180, 1.95),
]
HAS_PICTURES = (pathlib.Path(__file__).resolve().parents[2] / "game/props/jazz_club/gallery/picture.gd").exists()


def place():
    N, S, WE, E = 1.408, 9.392, 8.108, 19.842 # The faces of the walls.
    things = lambda id, sort, x, z, yaw=0, y=0, **k: with_set(P("back_" + id, "jazz_back_things", x, z, yaw, y, **k), kind=sort)
    props = [
        P("back_walls", "jazz_back_walls", 0, 0), P("back_dressing_walls", "jazz_back_dressing_walls", 0, 0), P("back_overhead", "jazz_back_overhead", 0, 0),
        # North wall
        P("back_phone", "jazz_back_phone", 10.33, N), P("back_clock", "jazz_back_clock", 11.3, N + 0.21), P("back_board", "jazz_back_board", 15.0, N), P("back_shoes", "jazz_back_shoes", 14.35, N + 0.32),
        P("back_ironing", "jazz_back_ironing", 18.95, 1.85), P("back_tap_floor", "jazz_back_tap_floor", 14.7, 4.1),
        # East wall
        P("back_radiator", "jazz_back_radiator", E - 0.16, 2.75, -90), P("back_sofa", "jazz_back_sofa", E - 0.42, 4.62, -90), P("back_bench", "jazz_back_bench", E - 0.36, 7.1, -90), P("back_bench_stool", "jazz_back_stool", 18.72, 6.95, 10),
        P("back_blind_1", "jazz_back_shade", E, 4.5, -90, width=1.8), P("back_blind_2", "jazz_back_shade", E, 7.1, -90, width=1.8, shut=False),
        # South wall
        P("back_lockers", "jazz_back_lockers", 9.28, S - 0.23, 180), P("back_sink", "jazz_back_sink", 11.9, S - 0.25, 180), P("back_counter", "jazz_back_counter", 13.1, S - 0.29, 180), P("back_urn", "jazz_back_urn", 13.6, S - 0.3, 180, 0.88), things("hot_plate", "hot_plate", 13.12, S - 0.27, 180, 0.88),
        P("back_icebox", "jazz_back_icebox", 14.37, S - 0.3, 180), P("back_piano", "jazz_back_piano", 15.62, S - 0.34, 180), P("back_cases", "jazz_back_cases", 18.85, S - 0.2, 180), things("mutes", "mutes", 18.75, S, 180, 1.42),
        # West wall
        P("back_cork", "jazz_back_cork", WE, 4.84, 90, 1.08), P("back_speaker", "jazz_back_speaker", WE, 5.67, 90, 1.7), P("back_rail", "jazz_back_rail", 8.42, 7.86, 90, length=1.5),
        # The middle
        P("back_table_rug", "jazz_back_rug", 11.0, 6.0), P("back_card_table", "jazz_back_card_table", 11.0, 6.0), P("back_checkers", "jazz_back_checkers", 11.0, 6.0, 0, 0.734),
        P("back_chair_1", "jazz_back_chair_school", 11.05, 6.75, 174), P("back_chair_2", "jazz_back_chair_bent", 10.98, 5.28, 6), P("back_chair_3", "jazz_back_chair_green", 11.86, 5.95, -84), P("back_chair_4", "jazz_back_chair_bent", 10.24, 6.1, 97),
        P("back_low_table", "jazz_back_low_table", 18.2, 4.62, 90), things("dominoes", "dominoes", 18.2, 4.62, 90, 0.435, scale=1.4), P("back_armchair", "jazz_back_armchair", 17.05, 5.25, 118),
        P("back_pad", "jazz_back_pad", 13.55, 6.55, -20), P("back_pad_stool", "jazz_back_stool", 13.75, 7.1, 170),
        # Papers
        pinned("rota", WE + 0.032, 4.98, 90, 1.5, "rota"), pinned("rules", WE + 0.032, 4.52, 90, 1.52, "rules"), pinned("key_of_a", WE + 0.032, 5.33, 90, 1.66, "key_of_a"), pinned("wanted", WE + 0.032, 5.32, 90, 1.3, "wanted"),
        note("late", WE + 0.029, 4.45, 90, 1.2, "Teddy: SEVEN means seven.  C.V.", font="typed", letter=0.013),
        note("late_2", WE + 0.029, 4.66, 90, 1.19, "seven what?\nT.", width=0.11, height=0.09, paint="#d9e0d0", tilt=-7),
        letters("back_call_board", WE + 0.028, 4.84, 90, 1.0 + 0.94, "CALL BOARD", 0.032, "#2a2f4a r0.8", "typed", 0.002), note("late_3", WE + 0.029, 5.02, 90, 1.8, "Lost: one downbeat. Reward.", font="serif_italic", letter=0.018, tilt=4), note("late_4", WE + 0.029, 4.5, 90, 1.83, "Room to let near the river. Must like trombone.", width=0.15, height=0.11, letter=0.016, tilt=-2),
        note("iron", 18.3, N, 0, 1.42, "Iron OFF. This means you. (It’s off.)  Dolly", tilt=3), note("coffee", 12.6, S, 180, 1.66, "Last cup makes the next pot. Pearl keeps a list.", tilt=-3), note("spoon", 13.35, S, 180, 1.66, "Whoever has my good spoon: I know. Mrs. T.", font="serif_italic", ink="7a2430", letter=0.018, tilt=2),
        note("quiet", 11.86, N, 0, 1.6, "KNOCK.\nHe’s arranging.", tilt=-4, width=0.13), note("office", 16.8, N + 0.0, 0, 1.88, "Gus is IN.\nGus is always in.", tilt=2, width=0.13, paint="#d9e0d0"), note("bench", E - 0.0, 6.12, -90, 1.5, "If you broke it, say so. If you fixed it, say so louder.", width=0.15, height=0.13),
        note("sofa", E, 5.5, -90, 1.42, "This sofa has heard everything. Don’t ask it.  Smoke", width=0.15, height=0.12, tilt=-3), note("tap", 13.28, N, 0, 1.62, "Hoofers: mind the clock, it’s asleep.  L.H.", tilt=5), note("red", 11.62, S, 180, 1.92, "HOT is cold. COLD is cold.", width=0.12, height=0.08, font="typed", letter=0.013),
        note("piano", 15.0, S, 180, 1.62, "Tuned for the club by ear. By somebody’s ear.", tilt=2), note("dressing", 16.3, S, 180, 1.66, "Knock TWICE. Then wait to be somebody.  D.", tilt=-2),
        # The corridor
        P("back_sign_in", "jazz_back_sign_in", WE + 0.012, -4.5, 90, 1.49), note("back_ten", WE, -3.7, 90, 1.6, "Back in ten.\nThe band", width=0.17, height=0.11, letter=0.026, tilt=-2), P("back_hall_bench", "jazz_back_hall_bench", 9.9 - 0.17, -1.5, -90), things("lost", "lost", 9.892, -3.5, -90, 1.56),
        P("back_buckets", "jazz_back_buckets", WE, -1.4, 90), note("door", 9.892, -5.1, -90, 1.6, "Stage door sticks. So do we.  Sal", tilt=3), note("whistle", WE, -2.6, 90, 1.62, "NO WHISTLING\nIN THE HALL", font="typed", letter=0.02, width=0.2, height=0.1), note("whistle_2", WE, -2.38, 90, 1.5, "in ANY key", width=0.1, height=0.06, tilt=-9), note("feed", 9.892, -0.3, -90, 1.58, "Do NOT feed the cat. She has eaten. She has eaten twice.", width=0.17, height=0.13, tilt=-2),
        P("back_star", "jazz_back_star", 17.0, 9.5 - 0.0225, 180),
        # The dressing room
        P("back_vanity", "jazz_back_vanity", 14.1 + 0.28, 11.5, 90), P("back_lipsticks", "jazz_back_lipsticks", 14.42, 11.62, 90, 0.76), P("back_vanity_stool", "jazz_back_vanity_stool", 15.0, 11.5, 90), P("back_trunk", "jazz_back_trunk", 15.35, 10.32),
        P("back_gramophone", "jazz_back_gramophone", 18.02, 9.92), P("back_shelf", "jazz_back_shelf", 19.0, 9.8), things("hats", "hats", 19.22, 9.81, 0, 0.83), things("gloves", "gloves", 18.73, 9.8, 0, 0.83), things("stage_shoes", "shoes", 19.0, 9.82, 0, 0.075),
        P("back_chaise", "jazz_back_chaise", 19.28, 12.3, -90), P("back_side_table", "jazz_back_side_table", 19.45, 13.72), things("throat", "throat", 19.45, 13.72, -60, 0.765),
        P("back_gift_table", "jazz_back_gift_table", 17.95, 14.58, 180), things("flowers_1", "flowers", 18.38, 14.62, 180, 0.75, paint="#b3303a r0.7", card="“To the only voice that ever made me put my hat down. Table 9.”"), things("flowers_2", "flowers", 17.55, 14.62, 170, 0.75, paint="#f0e0c8 r0.7", card="“Every Tuesday, until you say stop. You never say stop.” It isn’t signed. The ink is wet."),
        paper("back_telegram_1", 17.9, 14.5, 170, 0.756, "jazz_back/telegram_1"), paper("back_telegram_2", 18.05, 14.62, 195, 0.754, "jazz_back/telegram_2"), paper("back_fan_1", 14.62, 11.02, 80, 0.763, "jazz_back/fan_1"), paper("back_fan_2", 14.38, 11.98, 100, 0.763, "jazz_back/fan_2"),
        P("back_nightstand", "jazz_back_nightstand", 16.62, 14.6, 180), things("tuesday", "tuesday", 16.62, 14.58, 180, 0.703),
        P("back_screen", "jazz_back_screen", 15.12, 13.05), P("back_gown_rail", "jazz_back_rail", 15.1, 14.42, 180, length=1.6, style="gowns"), P("back_dress_rug", "jazz_back_dress_rug", 17.2, 12.1), P("back_dressing_lamp", "jazz_back_dressing_lamp", 17.2, 12.1),
        with_set(P("back_curtain_1", "jazz_back_shade", E, 12.3, -90, width=1.8, shut=False), kind="curtains", cloth="#74352c r0.95"), with_set(P("back_curtain_2", "jazz_back_shade", 17.9, 14.842, 180, width=1.8, shut=True), kind="curtains", cloth="#74352c r0.95"), with_set(P("back_curtain_3", "jazz_back_shade", 15.3, 14.842, 180, width=1.7, shut=True), kind="curtains", cloth="#74352c r0.95"),
        note("call", 16.3, 9.608, 0, 1.6, "Miss V., you’re on after the clarinet falls over.  D.", tilt=2), note("steps", 17.72, 9.608, 0, 1.72, "Eleven steps to the stage. Breathe on nine.", width=0.14, font="serif_italic", ink="2a2f4a", letter=0.018), pinned("call_sheet", 14.108, 12.75, 90, 1.5, "call_sheet"),
    ]
    props += [P("back_stand_1", "jazz_back_stand", 15.0, 6.95, 180), P("back_stand_2", "jazz_back_stand", 16.0, 6.8, 195), P("back_player_1", "jazz_back_chair_bent", 15.0, 6.25, 4), P("back_player_2", "jazz_back_chair_school", 16.15, 6.12, 15),
              P("back_lamp", "jazz_back_lamp", 19.55, 5.72), P("back_sofa_rug", "jazz_back_rug", 18.3, 4.7, 90), P("back_clothesline", "jazz_back_clothesline", 18.95, 2.18, 40, 2.55)]
    if HAS_PICTURES:
        props += [P("back_picture_" + id, "jazz_picture", x, z, yaw, y, picture=picture) for id, picture, x, z, yaw, y in PICTURES]
    lights = [glow(f"back_bulb_{i + 1}", x, z, 2.5, 1.15, 6.5, BULB) for i, (x, z) in enumerate(BULBS)] + [glow(f"back_hall_{i + 1}", x, z, 2.6, 0.9, 5, BULB) for i, (x, z) in enumerate(HALLS)]
    lights += [glow("back_bench_light", 19.1, 7.4, 1.25, 0.35, 2.2, BULB), glow("back_dressing_light", 17.2, 12.1, 2.35, 1.0, 5.5, LAMP), glow("back_vanity_light", 14.9, 11.5, 1.7, 0.6, 3.2, BULB), glow("back_gown_light", 15.4, 13.8, 2.4, 0.3, 2.8, LAMP)]
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "band_room", "at": [8.7, 1.67, 3.4], "yaw": -112, "pitch": -7}, {"name": "band_room_back", "at": [19.0, 1.67, 3.1], "yaw": 112, "pitch": -8}, {"name": "board", "at": [15.0, 1.67, 4.4], "yaw": 0, "pitch": -4},
    {"name": "bench", "at": [18.1, 1.67, 7.3], "yaw": -90, "pitch": -28}, {"name": "south", "at": [12.8, 1.67, 6.9], "yaw": 180, "pitch": -12}, {"name": "west", "at": [10.6, 1.67, 7.6], "yaw": 60, "pitch": -6}, {"name": "corridor", "at": [9.0, 1.67, 0.8], "yaw": 0, "pitch": -6},
    {"name": "tap", "at": [14.7, 1.67, 5.2], "yaw": 0, "pitch": -20, "station": "Generated/Props/BackTapFloor/Station", "use": True},
    {"name": "dressing", "at": [17.0, 1.67, 10.0], "yaw": 158, "pitch": -8}, {"name": "dressing_back", "at": [18.4, 1.67, 13.6], "yaw": 40, "pitch": -8}, {"name": "vanity", "at": [15.6, 1.5, 11.6], "yaw": 90, "pitch": -12},
    {"name": "x1", "at": [9.5, 1.6, 5.0], "yaw": 90, "pitch": -3}, {"name": "x2", "at": [10.4, 1.6, 2.5], "yaw": 5, "pitch": -5}, {"name": "x3", "at": [17.6, 1.7, 3.4], "yaw": -65, "pitch": 0}, {"name": "x4", "at": [9.6, 1.6, 0.6], "yaw": 25, "pitch": 0},
    {"name": "trumpet", "at": [18.1, 1.67, 7.3], "yaw": -90, "pitch": -20, "station": "Generated/Props/BackBench/Station", "use": True},
]
