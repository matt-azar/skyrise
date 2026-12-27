"""Lays out the parking garage, levels -1 (storey 1) and -2 (storey 0).

  python3 tools/floors/basement_garage.py     then scripts/generate

The furniture is in basement_garage_props.py, the painted marks in
basement_garage_marks.py, the notes in basement_garage_words.py and the cars come
from tools/garage/. Everything here is on one grid: columns every 8.4 m, three bays
of 2.8 m between two of them.
"""
import random
from basement_kit import *
from basement_garage_props import build
from basement_garage_marks import *
import basement_garage_words as words

X, NZ, SZ = 55.0, -30.0, 38.0
H = 3.75
RAMPS = [(-41.6, -34.0), (34.0, 41.6)]
FOOT, TOP = -18.0, 8.5
CONC, DECK, PAINT = "basement_concrete", "garage_deck", "basement_paint"
WHITE, SODIUM, COLD = "#dfeee6", "#ffb56b", "#bcd6ff"
props, lights, walls, rooms = [], [], [], []


def put(storey, *items): props.extend(on(storey, *items))
def lit(storey, *items): lights.extend(on(storey, *items))
def built(storey, *items): walls.extend(on(storey, *items))


def ramp_ground(x, z):
    for a, c in RAMPS:
        if a < x < c and FOOT < z < TOP: return (z - FOOT) / (TOP - FOOT) * 4
    return 0.0


B1, B2 = Marks(), Marks(ramp_ground)

# Rooms ------------------------------------------------------------------------------------
for i, (st, id, x0, z0, x1, z1, more) in enumerate([
    (1, "north_west1", -X, NZ, -8, -5.5, {}), (1, "north1", -8, NZ, 8, -5.5, {}), (1, "north_east1", 8, NZ, X, -5.5, {}),
    (1, "west1", -X, -5.5, -8, 16, {}), (1, "lobby1", -8, 1.3, 8, 16, {}), (1, "east1", 8, -5.5, X, 16, {}),
    (1, "south_west1", -X, 16, -8.4, 31.5, {}), (1, "plaza", -8.4, 16, 8.4, 27, {"height": 5.6}), (1, "south1", -8.4, 27, 8.4, 31.5, {}), (1, "south_east1", 8.4, 16, X, 31.5, {}),
    (1, "corner_west1", -X, 31.5, -16.8, SZ, {}), (1, "lounge", -16.8, 31.5, -4, SZ, {"height": 3.2, "floor": "office80_lino"}), (1, "watch_room", -4, 31.5, 5, SZ, {"height": 3.0, "floor": "office80_lino"}),
    (1, "lost_keys", 5, 31.5, 16.8, SZ, {"height": 3.2, "floor": "office80_lino"}), (1, "corner_east1", 16.8, 31.5, X, SZ, {}),
    (1, "street", X, 8.5, 75, 16, {"height": 5.8}),
    (0, "north_west0", -X, NZ, -8, -5.5, {}), (0, "north0", -8, NZ, 8, -5.5, {}), (0, "north_east0", 8, NZ, X, -5.5, {}),
    (0, "west0", -X, -5.5, -8, 16.6, {}), (0, "lobby0", -8, 1.3, 8, 16.6, {}), (0, "east0", 8, -5.5, X, 16.6, {}),
    (0, "cage", -33.6, 16.6, -16.8, 25.2, {}), (0, "south_west0", -X, 16.6, -33.6, SZ, {}), (0, "cage_front0", -33.6, 25.2, -16.8, SZ, {}),
    (0, "south0", -16.8, 16.6, 8.4, SZ, {}), (0, "car_wash", 8.4, 16.6, 33.6, 25.4, {"ceiling": "basement_paint"}), (0, "course", 8.4, 25.4, 33.6, SZ, {}), (0, "south_east0", 33.6, 16.6, X, SZ, {}),
    (0, "repair", -30, SZ, -9, 52, {"height": 6.3}), (0, "parts", -9, SZ, 0, 46, {"height": 3.2}),
    (0, "stable", -X, SZ, -38, 50, {"height": 3.6, "floor": "basement_brick", "ceiling": "basement_brick"}), (0, "fan_room", 38, SZ, 50, 50.2, {"height": 4.8}),
]):
    rooms += on(st, room(id, [x0, z0, x1, z1], more.get("floor", DECK), more.get("ceiling", CONC), more.get("height")))

# Walls ------------------------------------------------------------------------------------
walls += basement_core(-1, PAINT, H, 1) + basement_core(-2, PAINT, H, 0)
built(1, wall("north_a1", [-X, NZ], [0, NZ], CONC), wall("north_b1", [0, NZ], [X, NZ], CONC),
    wall("west_a1", [-X, NZ], [-X, 4], CONC), wall("west_b1", [-X, 4], [-X, SZ], CONC),
    wall("east_a1", [X, NZ], [X, 8.5], CONC), wall("east_gate", [X, 8.5], [X, 16], CONC, [gap("street_gate", 3.75, 7.3, 3.5)], height=5.8), wall("east_b1", [X, 16], [X, SZ], CONC),
    wall("south_a1", [-X, SZ], [-16.8, SZ], CONC), wall("south_mid1", [-16.8, SZ], [16.8, SZ], PAINT), wall("south_b1", [16.8, SZ], [X, SZ], CONC),
    wall("rooms_west", [-16.8, 31.5], [-16.8, SZ], PAINT), wall("rooms_a", [-4, 31.5], [-4, SZ], PAINT, [door("lounge_watch", 5.2)]), wall("rooms_b", [5, 31.5], [5, SZ], PAINT), wall("rooms_east", [16.8, 31.5], [16.8, SZ], PAINT),
    wall("lounge_front", [-16.8, 31.5], [-4, 31.5], PAINT, [door("lounge_door", 10.6), {"id": "lounge_window", "kind": "window", "at": 5, "width": 4, "sill": 1, "height": 1.2}]),
    wall("watch_front", [-4, 31.5], [5, 31.5], PAINT, [door("watch_door", 6.6)]),
    wall("lost_front", [5, 31.5], [16.8, 31.5], PAINT, [door("lost_door", 2.2)]),
    wall("street_north", [X, 8.5], [75, 8.5], CONC, height=5.8), wall("street_south", [X, 16], [75, 16], CONC, height=5.8), wall("street_end", [75, 8.5], [75, 16], CONC, height=5.8))
for n, (a, c) in enumerate(RAMPS):
    side = "we"[n]
    built(1, wall(f"parapet_{side}1", [a, FOOT], [a, TOP], CONC, height=1.05, thickness=.16), wall(f"parapet_{side}2", [c, FOOT], [c, TOP], CONC, height=1.05, thickness=.16), wall(f"parapet_{side}3", [a, FOOT], [c, FOOT], CONC, height=1.05, thickness=.16))
    built(0, *[wall(f"ramp_{side}{k}_low", [x, FOOT], [x, -10.5], CONC, height=1.12, thickness=.16) for k, x in enumerate((a, c))],
        *[wall(f"ramp_{side}{k}", [x, -10.5], [x, TOP], CONC, thickness=.16) for k, x in enumerate((a, c))], wall(f"ramp_{side}_end", [a, -2.5], [c, -2.5], CONC, height=2.2))
    put(0, P(f"ramp_{side}", "garage_ramp", (a + c) / 2, (FOOT + TOP) / 2))
built(0, wall("north_a0", [-X, NZ], [0, NZ], CONC), wall("north_b0", [0, NZ], [X, NZ], CONC, far_gaps(-2, 0)),
    wall("west_a0", [-X, NZ], [-X, 4], CONC), wall("west_b0", [-X, 4], [-X, SZ], CONC), wall("east_a0", [X, NZ], [X, 4], CONC), wall("east_b0", [X, 4], [X, SZ], CONC),
    wall("south_a0", [-X, SZ], [-30, SZ], CONC, [gap("stable_way", 8.5, 2.5, 2.6)], height=4), wall("south_b0", [-30, SZ], [-9, SZ], CONC, [gap("repair_gate", 9, 6, 3.4)], height=4),
    wall("south_c0", [-9, SZ], [38, SZ], CONC, height=4), wall("south_d0", [38, SZ], [X, SZ], CONC, [gap("fan_way", 6, 1.8, 2.4)], height=4),
    wall("cage_north", [-33.6, 16.6], [-16.8, 16.6], "garage_chainlink", height=2.7, thickness=.04), wall("cage_south", [-33.6, 25.2], [-16.8, 25.2], "garage_chainlink", height=2.7, thickness=.04),
    wall("cage_west", [-33.6, 16.6], [-33.6, 25.2], "garage_chainlink", height=2.7, thickness=.04), wall("cage_east", [-16.8, 16.6], [-16.8, 25.2], "garage_chainlink", [gap("cage_gate", 4.3, 2.6, 2.3)], height=2.7, thickness=.04),
    wall("wash_north", [8.4, 16.6], [33.6, 16.6], "tile_teal"), wall("wash_south", [8.4, 25.4], [33.6, 25.4], "tile_teal"),
    wall("wash_west", [8.4, 16.6], [8.4, 25.4], "tile_teal", [gap("wash_in", 4.4, 6, 3.3)]), wall("wash_east", [33.6, 16.6], [33.6, 25.4], "tile_teal", [gap("wash_out", 4.4, 6, 3.3)]),
    wall("repair_west", [-30, SZ], [-30, 52], "basement_brick", height=6.3), wall("repair_south", [-30, 52], [-9, 52], "basement_brick", height=6.3),
    wall("repair_east", [-9, SZ], [-9, 52], "basement_brick", [door("parts_door", 4)], height=6.3), wall("parts_south", [-9, 46], [0, 46], PAINT, height=3.2), wall("parts_east", [0, SZ], [0, 46], PAINT, height=3.2),
    wall("stable_west", [-X, SZ], [-X, 50], "basement_brick", height=3.6), wall("stable_south", [-X, 50], [-38, 50], "basement_brick", height=3.6), wall("stable_east", [-38, SZ], [-38, 50], "basement_brick", height=3.6),
    wall("fan_west", [38, SZ], [38, 50.2], CONC, height=4.8), wall("fan_east", [50, SZ], [50, 50.2], CONC, height=4.8), wall("fan_south", [38, 50.2], [50, 50.2], CONC, height=4.8),
    wall("fan_face", [38, 48.8], [50, 48.8], CONC, [gap("fan_hole", 6, 3.7, 4.2)], height=4.8))

wells = [well(f"ramp_well_{'we'[i]}", [a, FOOT, c, TOP], 0, 1, CONC) for i, (a, c) in enumerate(RAMPS)] + [well("stair_well_a", [9, 1.8, 11.4, 8], 0, 1, CONC), well("stair_well_b", [-54.6, 20, -52.2, 26.2], 0, 1, CONC)]
flights = [stairs("stair_a", 10.2, 8, 0, 2.0, 4, 6.2, CONC, rail="steel"), stairs("stair_b", -53.4, 26.2, 0, 2.0, 4, 6.2, CONC, rail="steel")]
rails = on(1, rail("rail_a_w", [9, 1.8], [9, 8], "steel"), rail("rail_a_e", [11.4, 1.8], [11.4, 8], "steel"), rail("rail_a_s", [9, 8], [11.4, 8], "steel"),
    rail("rail_b_w", [-54.6, 20], [-54.6, 26.2], "steel"), rail("rail_b_e", [-52.2, 20], [-52.2, 26.2], "steel"), rail("rail_b_s", [-54.6, 26.2], [-52.2, 26.2], "steel"))
props += basement_stairs(-2)

# Columns, beams and pipes -------------------------------------------------------------------
LINES = [8.4 * i for i in range(-6, 7) if i]
ROWS = [-24.8, -18, -8, 8.3, 16.4, 26.6, 33.2]
COLORS = {1: [("orange", "brown", "cream"), ("rust", "cream", "cream"), ("yellow", "brown", "brown"), ("brown", "orange", "cream")],
          0: [("teal", "cream", "cream"), ("navy", "sky", "cream"), ("sky", "navy", "navy"), ("cream", "teal", "teal")]}
def zone(st, x): return (0 if x < -25.3 else 1 if x < 0 else 2 if x < 25 else 3)
def letter(st, x): return ("ABCD", "EFGH")[1 - st][zone(st, x)]
for st in (1, 0):
    m = B1 if st else B2
    counts = {}
    for r, z in enumerate(ROWS):
        for x in LINES:
            if abs(x) == 33.6 + 4.2: continue
            if st and z == 33.2 and abs(x) <= 16.9: continue
            if not st and (z == 16.4 and (8 < x < 34 or -34 < x < -16) or z == 33.2 and x in (-16.8, -25.2)): continue
            put(st, P(f"column{st}_{r}_{round(x * 10)}".replace("-", "m"), "garage_column", x, z))
            k = letter(st, x); counts[k] = counts.get(k, 0) + 1
            m.column(x, z, .28, k, counts[k], COLORS[st][zone(st, x)])
        for i in range(-6, 6):
            x = 8.4 * i + 4.2
            if st and z in (16.4, 26.6) and abs(x) < 8: continue
            if not st and abs(abs(x) - 37.8) < 1 and -10 < z < 9: continue
            put(st, P(f"beam{st}_{r}_{i + 6}", "garage_beam", x, z, y=3.25))
    # Pipes over the aisles.
    for a, z in (("n", -22.6), ("s", 13.6), ("f", 30.6)):
        for i in range(-6, 6):
            put(st, P(f"pipe{st}_{a}{i + 6}", "garage_pipes", 8.4 * i + 4.2, z, y=3.0))
    for i in range(-6, 6, 1):
        if i in (-2, -1, 0, 1) or st: put(st, P(f"duct{st}_{i + 6}", "garage_duct", 8.4 * i + 4.2, 9.6, y=3.2))
    for i, (x, z, yaw) in enumerate([(-30, NZ + .1, 0), (12, NZ + .1, 0), (-X + .1, -12, 90), (X - .1, -4, -90), (X - .1, 24, -90), (-24, SZ - .1, 180) if st else (12, SZ - .1, 180)]):
        put(st, P(f"drainpipe{st}_{i}", "garage_drainpipe", x, z, yaw))

# Lights -------------------------------------------------------------------------------------
rng = random.Random(1974)
DEAD = {(1, 0, 3), (1, 0, 9), (1, 1, 2), (1, 3, 1), (1, 3, 9), (0, 0, 1), (0, 0, 4), (0, 0, 7), (0, 1, 1), (0, 1, 6), (0, 1, 8), (0, 2, 2), (0, 2, 9), (0, 3, 4), (0, 3, 10), (0, 3, 0)}
FLICKER = {(1, 0, 6), (0, 2, 4), (0, 0, 10)}
for st in (1, 0):
    for r, z in enumerate((-21.4, -3.2, 12.2, 29.0)):
        for i in range(12):
            x = 8.4 * (i - 6) + 4.2
            if r == 1 and (abs(x) < 9 or abs(x) > 33 and abs(x) < 42): continue
            if (st, r, i) in DEAD: continue
            if (st, r, i) in FLICKER: put(st, P(f"flicker{st}_{r}_{i}", "garage_tube_lamp", x, z, y=3.6)); continue
            lit(st, Lt(f"tube{st}_{r}_{i}", x, z, 3.68, (1.3, .16), 1.45 if st else 1.25, 8.4, WHITE))
    for i, (x, z) in enumerate([(-46, -10), (46, -10), (-46, 4), (46, 4), (-30, -12), (30, -12), (-30, 3), (30, 3)] + ([(-46, 20), (46, 20), (-29, 21.5), (25, 21.5), (16, 21.5), (-16, 21.5)] if st else [(44.6, 21), (-44, 20), (-4, 21.5), (-49, 31)])):
        lit(st, Lt(f"sodium{st}_{i}", x, z, 3.68, (.42, .42), 1.4, 7.8, SODIUM))
for st in (1, 0): # Along the walls, so the ends of the decks are not lost.
    for i in range(7):
        x = -46.2 + 15.4 * i
        if st or abs(x - 38) > 5: lit(st, Lt(f"wall_n{st}_{i}", x, -28.8, 3.68, (.42, .42), .75, 6.5, SODIUM))
        if abs(x) > 18 if st else (30 < abs(x) < 36 or -2 < x < 32): lit(st, Lt(f"wall_s{st}_{i}", x, 36.6, 3.68, (.42, .42), .75, 6.5, SODIUM))
lit(1, Lt("lobby_1a", -3.5, 4.4, 3.68, (1.3, .3), 1.1, 7, "#fff0d8"), Lt("lobby_1b", 3.5, 4.4, 3.68, (1.3, .3), 1.1, 7, "#fff0d8"),
    Lt("plaza_ring", 0, 21.5, 5.0, (.3, .3), 1.7, 9, "#ffe2ae", panel=False), Lt("plaza_a", -5.4, 18.4, 4.9, (.3, .3), .6, 6, "#ffc98a", panel=False), Lt("plaza_b", 5.4, 24.6, 4.9, (.3, .3), .6, 6, "#ffc98a", panel=False),
    Lt("lounge_l1", -13.6, 34.8, 3.15, (1.2, .3), 1, 6, "#fff0d8"), Lt("lounge_l2", -7.6, 34.8, 3.15, (1.2, .3), 1, 6, "#fff0d8"), Lt("watch_l", .5, 35.4, 2.95, (.6, .3), .55, 5, SODIUM), Lt("lost_l1", 8, 34.8, 3.15, (1.2, .3), .9, 6, WHITE), Lt("lost_l2", 13.8, 34.8, 3.15, (1.2, .3), .7, 5, WHITE),
    Lt("booth_l", 48.8, 12.25, 2.36, (.3, .3), .6, 3.2, "#ffd9a0"), Lt("gate_l", 52.4, 12.2, 3.68, (1.3, .3), 1.3, 7, "#ffe2b8"), Lt("street_l1", 59, 12.2, 5.7, (.5, .5), 1.3, 8, SODIUM), Lt("street_l2", 67, 12.2, 5.7, (.5, .5), .8, 7, SODIUM), Lt("street_cold", 73.4, 12.2, 1.95, (.2, .2), .6, 4, COLD, panel=False))
lit(0, Lt("lobby_0a", -3.5, 4.4, 3.68, (1.3, .3), 1.0, 7, WHITE), Lt("lobby_0b", 3.5, 4.4, 3.68, (1.3, .3), 1.0, 7, WHITE), Lt("far_l", 38, -26.6, 3.68, (.42, .42), 1.0, 6, SODIUM),
    Lt("stair_l", 10.2, 9.6, 3.0, (.2, .2), .7, 5, WHITE, panel=False), *[Lt(f"wash_l{i}", x, 21, 3.68, (1.3, .3), 1, 6.5, "#d8f0f4") for i, x in enumerate((11.5, 17.5, 25, 31))],
    Lt("cage_l", -29.6, 18.6, 3.68, (.42, .42), 1.1, 7.5, SODIUM), Lt("cage_l2", -20.4, 23.4, 3.68, (.42, .42), 1.1, 7.5, SODIUM), Lt("bench_l", -23, 50.6, 3.4, (1.3, .2), 1.0, 5, WHITE), Lt("repair_l1", -21, 42, 6.2, (1.3, .3), 2.4, 11, "#ffe8c4"), Lt("repair_l2", -26, 48.5, 6.2, (1.3, .3), 2.2, 11, "#ffe8c4"), Lt("repair_l3", -13.5, 48, 6.2, (1.3, .3), 2.2, 11, "#ffe8c4"),
    Lt("parts_l", -4.5, 42, 3.15, (1.2, .3), .8, 6, WHITE), Lt("stable_l1", -46.5, 41.4, 2.9, (.16, .16), 1.8, 9, "#ffc078"), Lt("stable_l2", -41.4, 46.4, 2.7, (.16, .16), 1.3, 7, "#ffc078"), Lt("stable_l3", -52, 46.6, 2.7, (.16, .16), 1.3, 7, "#ffc078"),
    Lt("fan_l", 44, 46.8, 3.0, (.2, .2), 1.0, 9, "#a9d4cc", panel=False), Lt("nook_w", -40.3, 1.7, 1.5, (.1, .1), 1.3, 6, "#ffb060", panel=False), Lt("nook_e", 37.8, 6.6, 3.3, (.2, .2), .9, 4.5, WHITE, panel=False),
    Lt("reserved_l", 48.2, 34.8, 3.68, (.42, .42), 1.1, 5.5, "#ffe9c8"), Lt("ramp_lw", -37.8, -15, 3.68, (1.3, .16), .7, 7, SODIUM, panel=False), Lt("ramp_le", 37.8, -15, 3.68, (1.3, .16), .7, 7, SODIUM, panel=False))

# Bays ---------------------------------------------------------------------------------------
class Bay:
    def __init__(self, st, no, x, z, yaw): self.st, self.no, self.x, self.z, self.yaw = st, no, x, z, yaw
bays = {}
number = {1: 200, 0: 0}
def row(st, x0, z0, n, face, skip=(), along="x", paint=True):
    """n bays from x0 on. `face` is where a car parked nose first looks: 180 is north."""
    m = B1 if st else B2
    for i in range(n):
        x, z = (x0 + 1.4 + 2.8 * i, z0) if along == "x" else (x0, z0 + 1.4 + 2.8 * i)
        number[st] += 1
        if i in skip: continue
        no = number[st]; bays[no] = Bay(st, no, x, z, face)
        if not paint: continue
        a = math.radians(face); out = (-math.sin(a), -math.cos(a)) # From the wall toward the aisle.
        side = (math.cos(a), -math.sin(a))
        for k in (-1.4, 1.4): m.line(x + side[0] * k - out[0] * 2.45, z + side[1] * k - out[1] * 2.45, x + side[0] * k + out[0] * 2.45, z + side[1] * k + out[1] * 2.45, .1, "white")
        m.word(str(no), x + out[0] * 2.1, z + out[1] * 2.1, .62, face - 180, "yellow" if st else "white", stretch=1.25)
        sx, sz = x - out[0] * 2.25, z - out[1] * 2.25
        put(st, P(f"stop_{no}", "garage_stop", sx, sz, 0 if along == "x" else 90))


# Upper deck: 201 on. The ramps' mouths, the ways to stairs and the tables stay clear.
row(1, -50.4, -27.5, 36, 180)                                    # 201-236, the north wall
row(1, -25.2, -15.4, 6, 0); row(1, 8.4, -15.4, 6, 0)             # 237-248
row(1, -25.2, -10.6, 6, 180); row(1, 8.4, -10.6, 6, 180)         # 249-260
row(1, -25.2, .5, 6, 0); row(1, -25.2, 5.7, 6, 180)              # 261-272
row(1, 16.8, .5, 3, 0); row(1, 16.8, 5.7, 3, 180)                # 273-278
row(1, -52.5, -22.4, 9, -90, along="z"); row(1, 52.5, -22.4, 9, 90, along="z")  # 279-296
row(1, -33.6, 19, 9, 0); row(1, 8.4, 19, 9, 0)                   # 297-314
row(1, -33.6, 24.1, 9, 180); row(1, 8.4, 24.1, 9, 180)           # 315-332
row(1, -50.4, 35.5, 12, 0); row(1, 16.8, 35.5, 12, 0)            # 333-356
# Lower deck: 1 on.
row(0, -50.4, -27.5, 36, 180, skip={*range(6, 9), *range(30, 33)})  # 1-36
row(0, -25.2, -15.4, 6, 0); row(0, 8.4, -15.4, 6, 0)             # 37-48
row(0, -25.2, -10.6, 6, 180); row(0, 8.4, -10.6, 6, 180)         # 49-60
row(0, -25.2, .5, 6, 0); row(0, -25.2, 5.7, 6, 180)              # 61-72
row(0, 16.8, .5, 3, 0); row(0, 16.8, 5.7, 3, 180)                # 73-78
row(0, -52.5, -22.4, 9, -90, along="z"); row(0, 52.5, -22.4, 9, 90, along="z")  # 79-96
row(0, -14, 19.2, 7, 0); row(0, 33.6, 35.5, 3, 0)                # 97-106
number[0] = 107 # 107 is spoken for.
row(0, 52.5, 13.4, 6, 90, along="z")                             # 108-113

# Cars ---------------------------------------------------------------------------------------
PAINTS = ["6b7a4a", "a8763a", "7d3b22", "c9b98c", "35506b", "5a7a78", "8f8a7c", "3a2a22", "b0562a", "d2c8b0", "27435a", "86311f", "4a5a3a", "9aa7a8", "c08a2e", "1f2426", "6e2230", "d9d4c4", "4f3a2a", "78909a"]
SECONDS = ["e8e2d0", "2a2320", "d9c9a0", "7a4a26"]
GLOVES = [
    "A folded map of Manhattan.", "Eleven parking tickets, all from this garage.", "Half a roll of mints and a photograph of this car.",
    "Sunglasses.", "A birthday card in a stamped envelope.", "The owner's manual.", "Fuses, a comb and a dime from 1981.",
    "A list: milk, bread, move the car.", "A cassette without a label.", "Two ticket stubs from The Halcyon.", "A flashlight without batteries.",
    "Napkins from the food court.", "A pair of driving gloves.", "The registration, expired in 1978.", "A tape measure.",
    "A library book, due in 1974.", "Handwritten directions to a house in Yonkers.", "A postcard of the lobby.", "An unopened tin of car wax.",
    "A ring of keys.", "A note: 'Back in five minutes.'", "A pair of wool gloves.", "A tide table for the North River.", "A bus schedule."]
taken = {}
def car(id, model, no=None, at=None, storey=None, back=False, y=None, off=(0, 0), **k):
    """A car in a bay, or `at` a place: x, z, yaw."""
    long = SPECS[model]["length"]
    if no is not None:
        bay = bays[no]; storey = bay.st; taken[no] = id
        a = math.radians(bay.yaw); pull = max(0, long / 2 - 2) # The bumpers stick out past "length".
        x, z = bay.x - math.sin(a) * pull + off[0], bay.z - math.cos(a) * pull + off[1]
        yaw = (bay.yaw + (180 if back else 0) + 180) % 360 - 180
    else: x, z, yaw = at
    put(storey, P(id, "garage_car", x, z, yaw, y=y, model=model, **k))
    (B1 if storey else B2).flat(CAR, x, z, 2.7, long + 1.0, yaw, "oil", .0055)
SPECS = json.loads((R / "data/garage/models.json").read_text())
PLATE = "ABCDEFGHJKLMNPRSTUVWXYZ"
def plate(r): return f"{r.randrange(2, 9)}{r.choice(PLATE)}{r.choice(PLATE)}-{r.randrange(100, 999)}"

# The ones that go.
car("prize_coupe", "coupe", at=(0, 21.5, 150), storey=1, y=.055, paint="b3230f", second="f2efe6", dust=.12, rust=0, plate="WIN-ME", key="in", drives=True, tuned=0, glove="The raffle rules. The winner must collect the car within thirty days.")
car("old_taxi", "taxi", at=(59.6, 9.95, -90), storey=1, paint="d99a1a", second="1b1b1b", dust=.4, rust=.3, plate="5T-41", key="visor", drives=True, tuned=3, glove="A trip sheet. The last fare is at 11:40 p.m., around the block.")
car("rose_pickup", "pickup", 23, back=True, paint="8a4a5a", second="e8e2d0", dust=.5, rust=.5, plate="CL-2308", bay="23", key="board", drives=True, tuned=1, glove="A torch song, copied out by hand, with chords.")
car("pico", "pico", 12, back=True, paint="d8b23a", second="e8e2d0", dust=.45, rust=.1, plate="PIC-012", bay="12", key="board", drives=True, tuned=0, glove="The manual, in four languages.")
# The ones with something to say.
car("warm_one", "fins", 41, paint="2c5a58", second="e8e2d0", dust=.95, rust=.15, plate="6E-7710", battery="weak", tuned=4, warm=True, glove="A book of matches and a pencil.")
car("restless_wagon", "wagon", 264, paint="6b7a4a", second="7a4a26", dust=.6, rust=.25, plate="4K-5591", battery="dead", tuned=1, glove="A spare fan belt.")
car("sleeper_van", "van", 34, back=True, paint="b0562a", second="d9c9a0", dust=.6, rust=.35, plate="VAN-1969", battery="good", tuned=0, glove="Incense, and a list of cities. Some are crossed out.")
car("booth_car", "boxy", 26, paint="4f3a2a", second="2a2320", dust=.55, plate="8R-404", bay="28", battery="weak", glove=GLOVES[1])
rng = random.Random(7)
wanted = {
    1: [201, 203, 204, 207, 210, 211, 214, 217, 220, 221, 224, 226, 229, 233, 235, 238, 241, 244, 247, 251, 254, 258, 261, 268, 271, 274, 277, 281, 284, 288, 291, 294, 298, 300, 303, 307, 310, 313, 317, 320, 326, 330, 334, 337, 347, 350, 353],
    0: [2, 4, 9, 15, 16, 17, 19, 28, 35, 38, 44, 47, 50, 53, 57, 63, 66, 69, 72, 74, 78, 80, 83, 87, 91, 93, 98, 101, 108, 109, 112]}
KEYED = {4, 9, 17, 28, 35}
KINDS = ["boxy"] * 5 + ["coupe"] * 4 + ["fins"] * 3 + ["wagon"] * 4 + ["pickup"] * 3 + ["van"] * 2 + ["pico"] * 3
gloves = GLOVES[:]; rng.shuffle(gloves); last = None
BESIDE = {80: 81, 112: 111} # A column stands in the middle of these bays, so the car is in the next one.
for st in (1, 0):
    for no in wanted[st]:
        if no in taken or no not in bays: continue
        kind = rng.choice([k for k in KINDS if k != last]); last = kind
        more = {}
        if gloves and rng.random() < .55: more["glove"] = gloves.pop()
        if no in KEYED: more.update(bay=str(no), key="board")
        a = rng.uniform(-.12, .12)
        aside = .42 if no in (84, 93, 284, 293) else 0 # A column stands at the north side of these.
        car(f"car_{no}", kind, BESIDE.get(no, no), back=rng.random() < .3 and kind != "pickup", off=(a, rng.uniform(-.1, .1) + aside), paint=rng.choice(PAINTS), second=rng.choice(SECONDS), dust=round(rng.uniform(.35, .75) + (0 if st else .2), 2),
            rust=round(rng.uniform(.05, .5), 2), plate=plate(rng), battery=rng.choice(["good", "good", "weak", "dead"]), tuned=rng.randrange(5), **more)
car("hoist_car", "boxy", at=(-22, 45, 0), storey=0, paint="35506b", second="d9c9a0", dust=.35, rust=.4, plate="2H-1177", lifted=True)
car("nobodys_car", "boxy", at=(48.2, 34.75, 180), storey=0, paint="060606", second="060606", dust=0, plate="", only_on_camera=True)
for i, (no, says) in enumerate([(218, None), (287, None), (322, None), (20, None), (60, None), (95, None)]):
    if no in taken: continue
    q = bays[no]; put(q.st, P(f"sheet_{no}", "garage_covered_car", q.x, q.z, q.yaw), P(f"peek_{no}", "garage_cover", q.x, q.z, q.yaw, says=[["A two-door. It is dusty."], ["A sedan. The tires are flat."]][i % 2])); taken[no] = "sheet"

# Around the elevator --------------------------------------------------------------------------
for st in (1, 0):
    m = B1 if st else B2
    for i in range(6): put(st, P(f"lobby_bollard{st}_{i}", "garage_bollard", -6 + 2.4 * i, 7.9))
    for sx in (-1, 1): put(st, P(f"lobby_bollard{st}_{'we'[sx > 0]}", "garage_bollard", 8.0 * sx, 6.6), *([P(f"lobby_bollard{st}_{'we'[sx > 0]}b", "garage_bollard", 8.0 * sx, 4.2)] if st == 0 or sx > 0 else []))
    put(st, P(f"clear_lift{st}", "garage_keep_clear", 0, 4.7, width=16, depth=6.6), P(f"clear_stair{st}", "garage_keep_clear", 10.2, 4.9 if st else 9.4, width=3.4, depth=9.5 if st else 3.0),
        P(f"clear_back{st}", "garage_keep_clear", -53, 22.5 if not st else 21.5, width=4, depth=12))
    m.hatch(-1.6, 1.6, 1.6, 4.2); m.word("KEEP CLEAR", 0, 5.1, .62, 0, "yellow")
    put(st, P(f"lift_sign{st}", "garage_sign", 0, 8.3, y=2.72, text="ELEVATOR", small="Upper deck, B1" if st else "Lower deck, B2", wide=2.2, tall=.4, hangs=.6, back="b3482a" if st else "2f6f70"),
        P(f"stair_sign{st}", "garage_sign", 10.2, 9.0 if not st else 1.1, y=2.75, text="STAIRS", small="Down to B2" if st else "Up to B1", wide=1.5, tall=.36, hangs=.6, back="2f4a44"),
        P(f"back_sign{st}", "garage_sign", -53.4, 28.4 if not st else 18.6, y=2.75, text="STAIRS", small="Down to B2" if st else "Up to B1", wide=1.5, tall=.36, hangs=.6, back="2f4a44"),
        P(f"lamp_core{st}", "basement_emergency", 2.0, 1.4, y=2.5), P(f"lamp_core_w{st}", "basement_emergency", -8.1, -2, -90, y=2.5), P(f"lamp_core_e{st}", "basement_emergency", 8.1, -4, 90, y=2.5), P(f"lamp_core_n{st}", "basement_emergency", 0, -5.6, 180, y=2.5),
        P(f"lamp_n1{st}", "basement_emergency", -20, NZ + .1, 0, y=2.5), P(f"lamp_n2{st}", "basement_emergency", 24, NZ + .1, 0, y=2.5), P(f"lamp_w{st}", "basement_emergency", -X + .1, 16, 90, y=2.5), P(f"lamp_e{st}", "basement_emergency", X - .1, 6 if st else 12, -90, y=2.5),
        P(f"torch_core{st}", "basement_torch", -1.6, 1.4, y=1.4), P(f"extinguisher_core{st}", "garage_extinguisher", 1.5, 1.4, y=1.1), P(f"extinguisher_n{st}", "garage_extinguisher", -8.4 + 0.02, NZ + .1, y=1.1), P(f"extinguisher_e{st}", "garage_extinguisher", X - .1, 18, -90, y=1.1))
put(1, P("pay_station", "garage_pay_station", 3.4, 1.75), P("soda", "garage_soda", 5.4, 1.85), P("lobby_trash", "garage_trash_can", 6.8, 1.8), P("valet", "garage_valet", -3.2, 1.8), P("valet_stool", "garage_stool", -4.5, 1.9),
    P("lobby_bench", "garage_bench", -6.4, 1.85))
built(1, wall("board_wall", [-8, 1.3], [-8, 5.6], PAINT))
put(1, P("rates", "garage_rates", -7.9, 2.9, 90, y=1.25), P("lap_board", "garage_lap_board", -7.9, 4.6, 90, y=1.65))
put(1, P("bell_hose", "garage_bell_hose", -13, 12.25, wide=7.0))
put(0, P("soda_low", "garage_soda", 5.4, 1.85), P("low_bench", "garage_bench", 3.2, 1.8), P("low_trash", "garage_trash_can", 6.8, 1.8))
# The far stair, and the ramps.
put(0, *[P(f"far_bollard_{i}", "garage_bollard", 35.6 + 1.6 * i, -26.9) for i in range(4)], P("far_bollard_w", "garage_bollard", 35.4, -28.6), P("far_bollard_e", "garage_bollard", 40.6, -28.6),
    P("clear_far", "garage_keep_clear", 38, -28.4, width=5.4, depth=3.4), P("far_sign", "garage_sign", 38, -26.2, y=2.75, text="STAIRS", small="Down", wide=1.5, tall=.36, hangs=.6, back="2f4a44"), P("lamp_far", "basement_emergency", 40, NZ + .1, y=2.5), P("torch_far", "basement_torch", 36.6, NZ + .1, y=1.4))
B2.hatch(35.7, -29.9, 40.3, -27.3)
for i, (a, c) in enumerate(RAMPS):
    x = (a + c) / 2; down = i == 0; n = "we"[i]
    put(1, P(f"ramp_sign{n}1", "garage_sign", x, 8.6, y=2.75, text="DOWN" if down else "DO NOT ENTER", small="Headlights on. Sound horn." if down else "Cars coming up", wide=2.6, tall=.42, hangs=.55, back="d8782a" if down else "8f1c12"),
        P(f"mirror{n}1", "garage_mirror", a - .3 if i else c + .3, 8.3 + .3, y=2.9))
    put(0, P(f"ramp_sign{n}0", "garage_sign", x, -18.4, 180, y=2.72, text="DO NOT ENTER" if down else "UP", small="Cars coming down" if down else "Street and B1", wide=2.6, tall=.42, hangs=.55, back="8f1c12" if down else "2f6f70"),
        P(f"mirror{n}0", "garage_mirror", x, NZ + .1, y=2.9) if down else P("mirrore0", "garage_mirror", 41.9, -17.7, 180, y=2.9))
    for k in range(3): B2.flat(AHEAD, x, 4 - 8 * k, 1.6, 3.4, 0 if down else 180, "yellow", .012)
    B2.line(a + .5, FOOT, a + .5, TOP, .12, "yellow"); B2.line(c - .5, FOOT, c - .5, TOP, .12, "yellow")
    B1.line(a, 8.75, c, 8.75, .3, "yellow"); B2.line(a, -18.3, c, -18.3, .3, "yellow")
    skid(B1, x - 6 * (1 if i else -1), 8.8, 6, 0 if i else 90, 90 if i else 180); skid(B2, x + (6 if down else -6), -17.8, 6, 180 if down else 270, 270 if down else 360)

# Upper deck: the prize, the way out and the rooms ------------------------------------------------
put(1, P("turntable", "garage_turntable", 0, 21.5), P("coffer", "garage_coffer", 0, 21.5, y=3.72), P("raffle", "garage_raffle", -5.6, 17.6, 180))
put(1, P("island", "garage_curb", 49.7, 12.25), P("booth", "garage_booth", 48.8, 12.25, y=.13), P("booth_stool", "garage_stool", 49.4, 12.45, y=.15), P("key_board", "garage_key_board", 50.36, 12.25, -90, y=1.6, bays=["4", "9", "12", "17", "23", "28", "35"]),
    P("booth_phone", "garage_phone", 50.1, 11.75, -90, y=1.1), P("booth_book", "document", 50.05, 12.35, -90, y=1.105, text="basement_garage/booth"), P("booth_radio", "garage_little_radio", 50.15, 12.85, -90, y=1.1),
    P("ticket_machine", "garage_ticket_machine", 52.2, 11.7, 180, y=.13, lane="in"), P("exit_machine", "garage_ticket_machine", 46.3, 12.75, 0, y=.13, lane="out"),
    P("barrier_in", "garage_barrier", 53.2, 11.75, 90, y=.13, reach=3.0, lane="in"), P("barrier_out", "garage_barrier", 53.2, 12.8, -90, y=.13, reach=3.0, lane="out"),
    P("gate_sign", "garage_sign", 54.2, 12.25, 90, y=2.9, text="EXIT", small="Pay before you leave", wide=2.0, tall=.42, hangs=.4), P("street_ramp", "garage_street_ramp", 68.5, 12.25), P("shutter", "garage_shutter", 74.2, 12.25, -90, y=1.65),
    P("shutter_box", "garage_street_cable", 74.9, 8.75, -90, y=2.6), P("street_bollard1", "garage_bollard", 56.0, 15.6), P("street_bollard2", "garage_bollard", 56.0, 8.9), P("lamp_street", "basement_emergency", 62, 15.9, 180, y=2.6), P("street_drain", "garage_drain", 62.2, 12.25, says="Traffic in the street."),
    P("street_utility", "garage_utility", 57.6, 15.7, 180), P("street_barrel", "garage_barrel", 59, 15.5), P("street_barrel2", "garage_barrel", 59.7, 15.6))
B1.word("STOP", 44, 14.6, 1.1, -90, "white"); B1.line(45, 13.3, 45, 16, .35, "white"); B1.flat(AHEAD, 62, 14.5, 1.4, 3, -90, "yellow")
# The attendants' lounge.
put(1, P("lounge_table", "garage_table", -12.4, 35), *[P(f"lounge_chair{i}", "garage_chair", -12.4 + dx, 35 + dz, yaw) for i, (dx, dz, yaw) in enumerate([(-.45, .75, 180), (.5, .8, 172), (.4, -.78, 8), (-1.15, 0, 90)])], P("lounge_locker", "garage_locker", -15.9, 37.6, 180), P("lounge_locker2", "garage_locker", -14.65, 37.6, 180),
    P("lounge_bench", "garage_bench", -8.2, 37.4, 180), P("lounge_poster", "garage_poster_van", -10.6, 37.9, 180, y=1.2), P("lounge_poster2", "garage_poster_tires", -16.7, 34.4, 90, y=1.2), P("lounge_note", "document", -12.2, 35.1, 24, y=.765, text="basement_garage/lounge"), P("lounge_radio", "garage_little_radio", -12.9, 34.75, 20, y=.765),
    P("lounge_trash", "garage_trash_can", -4.5, 37.52), P("lounge_rota", "document", -4.112, 33.0, -90, y=1.5, text="basement_garage/rota", standing=True), P("lounge_torch", "basement_torch", -7.6, 31.6, y=1.4),
    P("lounge_fridge", "fridge", -13.0, 37.5, 180),
    P("lounge_low", "low_table", -8.2, 34.9), P("lounge_mag1", "magazine_idle_hour", -8.4, 34.8, 20, y=.392), P("lounge_arm1", "armchair", -9.9, 34.6, 90), P("lounge_arm2", "armchair", -7.6, 33.4, 0), P("lounge_clock", "wall_clock", -8.2, 37.9, 180, y=2.3), P("lounge_tires", "garage_tire_stack", -16.3, 33.4),
    P("lounge_bike", "garage_bike", -15.6, 32.3, 86))
put(1, P("watch_desk", "garage_desk", .4, 37.4, 180), P("monitors", "garage_monitors", .1, 37.45, 180, y=.79, cameras=[]), P("watch_chair", "garage_chair", .3, 36.3, 0), P("watch_log", "document", 1.0, 37.25, 170, y=.8, text="basement_garage/watch"), P("watch_phone", "garage_phone", -.36, 37.24, 180, y=.79),
    P("watch_calendar", "garage_calendar", 2.6, 37.9, 180, y=1.3), P("watch_locker", "garage_locker", 4.6, 35, -90), P("watch_locker2", "garage_locker", 4.6, 36.25, -90), P("watch_bench", "garage_bench", -3.65, 33.6, 90),
    P("watch_table", "garage_table", -1.2, 34.0), P("watch_table_chair1", "garage_chair", -1.5, 34.8, 174), P("watch_table_chair2", "garage_chair", -.8, 33.2, 12), P("watch_lamp", "basement_emergency", -2.6, 31.6, y=2.4))
put(1, P("lost_desk", "garage_desk", 13.4, 36.0, 180), P("lost_chair", "garage_chair", 13.4, 37.0, 180), P("lost_form", "document", 13.2, 35.95, 0, y=.795, text="basement_garage/lost"), P("lost_phone", "garage_phone", 14.0, 36.05, y=.79), P("lost_boxes", "garage_boxes", 15.8, 33.2, -90), P("lost_boxes2", "garage_boxes", 9, 37.5, 180),
    P("lost_tires", "garage_poster_tires", 16.7, 35.4, -90, y=1.2), P("lost_bench", "garage_bench", 10.4, 32.0), P("lost_locker", "garage_locker", 5.5, 35.4, 90), P("lost_notice", "document", 12, 37.888, 180, y=1.5, text="basement_garage/notice", standing=True), P("lost_shelf", "garage_hubcaps", 5.1, 33.6, 90, y=1.25), P("lost_wheel", "garage_old_tire", 10.4, 37.45), P("lost_bike", "garage_bike", 15.6, 37.2, 80), P("lost_can", "garage_trash_can", 7, 37.4))
for n, x, t, sm in (("lounge", -6.2, "ATTENDANTS", ""), ("watch", 2.6, "WATCHMAN", ""), ("lost", 7.2, "LOST CARS", "Ask inside")):
    put(1, P(f"door_sign_{n}", "garage_sign", x, 31.36, 180, y=2.45, text=t, small=sm, wide=1.5, tall=.3, hangs=0, back="7d3b1c"))

# Lower deck: the cage, the wash, the course, the shop and what was here before ----------------------
for i, (x, z, yaw, says) in enumerate([(-31.6, 20.9, 0, ["A sedan. There is a hat on the seat."]), (-28.4, 20.9, 0, ["Stacked chairs."]), (-25.2, 20.9, 0, ["A coupe with 4 miles on it."]), (-22, 20.9, 0, ["A coupe. The windows are fogged."])]):
    put(0, P(f"cage_sheet{i}", "garage_covered_car", x, z, yaw + [2, -1, 1, -2][i]), P(f"cage_peek{i}", "garage_cover", x, z, yaw, says=says))
put(0, P("cage_ledger", "document", -17.6, 24.6, -60, y=.77, text="basement_garage/ledger"), P("cage_table", "garage_table", -17.8, 24.6), P("cage_sign", "garage_sign", -16.7, 21, 90, y=2.5, text="STORED CARS", small="By the year", wide=2.0, tall=.34, hangs=0, back="2f4a44"), P("cage_drain", "garage_drain", -19.4, 20.4, says="Dripping water."))
put(0, P("wash", "garage_wash", 21, 21), P("wash_sign", "garage_sign", 8.2, 21, -90, y=3.3 - .02, text="CAR WASH", small="Drive in. Windows up.", wide=3.0, tall=.34, hangs=0, back="2a6f86"), P("wash_drain1", "garage_drain", 19.5, 21, says="Water draining."), P("wash_drain2", "garage_drain", 27, 21, says="Water draining."))
cones = [[-9 + 3.0 * i, (1.1 if i % 2 else -1.1)] for i in range(7)] + [[-9.2, z] for z in (-2.4, 2.4)] + [[10.6, z] for z in (-2.4, 2.4)]
put(0, P("cones", "garage_cones", 19, 29.6, places=cones), P("cone_sign", "garage_cone_sign", 8.9, 32.6, 90, course="Cones"))
# A lap through the wash and back between the cones, and what stands where cars run wide.
put(0, P("course", "garage_course", 7.2, 29.6, cones="Cones"), P("course_loose", "garage_loose", 0, 0, places=[["drum", 1.0, 23.0], ["tires", .6, 24.1], ["drum", .5, 25.2], ["tires", .8, 26.2], ["drum", 1.3, 27.1],
    ["tires", 39.4, 22.6], ["drum", 39.9, 23.7], ["tires", 40.1, 24.8], ["drum", 40.0, 28.3], ["tires", 39.5, 29.4]]))
# Tires rolled at pails, along the south wall between the cage and the stable.
put(0, P("tire_alley", "garage_tire_alley", -26.4, 35.7, -90))
put(0, P("hoist", "garage_lift", -22, 45, starts_up=True), P("creeper", "garage_creeper", -12.55, 48.8, 0, far=1.7, says="The oil pan has a new gasket."), P("shop_air", "garage_air", -28.9, 40.2, 90), P("shop_chest", "garage_chest", -26.6, 51.5, 180), P("shop_cart", "garage_tool_cart", -18.4, 47.6, 25), P("shop_welder", "garage_welder", -29.3, 47.6, 90), P("shop_bench", "garage_workbench", -23, 51.45, 180),
    P("shop_tool_chest", "garage_tool_chest", -29.4, 45, 90), P("shop_charger", "garage_battery_charger", -10.0, 46.2, -90), P("shop_tires1", "garage_tire_stack", -29.4, 43.4), P("shop_tires2", "garage_tire_stack", -29.4, 42.6), P("shop_tires3", "garage_tire_stack", -28.7, 43.0), P("shop_barrel1", "garage_barrel", -18.8, 51.4), P("shop_barrel2", "garage_barrel", -18.1, 51.5), P("shop_barrel3", "garage_barrel", -17.4, 51.3),
    P("shop_can", "garage_jerrycan", -16.6, 51.6), P("shop_ext", "garage_extinguisher", -9.1, 44.5, -90, y=1.1), P("shop_torch", "basement_torch", -9.1, 43.6, -90, y=1.4), P("shop_lamp", "basement_emergency", -9.1, 46.8, -90, y=2.8), P("shop_poster", "garage_poster_tires", -29.9, 50, 90, y=1.4), P("shop_poster2", "garage_calendar", -20.6, 51.9, 180, y=1.4),
    P("shop_order", "document", -22.4, 51.3, 170, y=.91, text="basement_garage/order"), P("shop_sign", "garage_sign", -21, 37.86, 180, y=3.5, text="REPAIRS", small="While you wait", wide=3.0, tall=.42, hangs=0, back="2f6f70"), P("shop_drain", "garage_drain", -15.2, 41.6, says="A pump running."), P("shop_stool", "garage_stool", -24.6, 50.5),
    *[P(f"stand{i}", "garage_stand", x, z) for i, (x, z) in enumerate([(-14.4, 40.2), (-14.1, 40.5), (-17.1, 50.3)])], P("shop_compressor", "garage_utility", -11, 51.6, 180))
car("jacked_car", "fins", at=(-14.2, 48.8, 0), storey=0, paint="d2c8b0", second="86311f", dust=.4, rust=.2, plate="9G-3020", battery="dead", glove="A repair estimate for a new clutch.", y=.24)
put(0, *[P(f"jack{i}", "garage_stand", -14.2 + sx * .62, 48.8 + sz * 1.9, y=-.2) for i, (sx, sz) in enumerate([(-1, -1), (1, -1), (-1, 1), (1, 1)])])
put(0, *[P(f"parts_shelf{i}", "garage_tire_stack", -.5 - .72 * (i % 6), 45.5 - .7 * (i // 6)) for i in range(9)], P("parts_boxes", "garage_boxes", -.4, 40.5, -90), P("parts_boxes2", "garage_boxes", -.4, 42.6, -90), P("parts_table", "garage_table", -6.8, 45.3), P("parts_list", "document", -6.7, 45.2, y=.765, text="basement_garage/parts"), P("parts_crate", "garage_crate", -4.4, 38.6), P("parts_crate2", "garage_crate", -4.3, 38.6, 8, y=.41), P("parts_can", "garage_jerrycan", -3.4, 38.5), P("parts_shelving", "shelf", -1.9, 38.45), P("parts_caps", "garage_hubcaps", -.1, 41.4, -90, y=1.3), P("parts_caps2", "garage_hubcaps", -6.8, 45.9, 180, y=1.35), P("shop_caps", "garage_hubcaps", -12.6, 51.9, 180, y=1.7), P("parts_wheel", "garage_old_tire", -5.3, 45.4), P("parts_lamp", "basement_emergency", -4.5, 45.9, 180, y=2.4))
# The nooks under the ramps.
put(0, P("nook_chair", "armchair", -39.6, 1.4), P("nook_crate", "garage_crate", -38.6, 1.6, 90), P("nook_radio", "garage_little_radio", -38.6, 1.5, 15, y=.41), P("nook_note", "document", -38.55, 1.78, 12, y=.41, text="basement_garage/nook"), P("nook_lamp", "garage_floor_lamp", -40.6, 1.0), P("nook_boxes", "garage_boxes", -35.2, 2.2, -90), P("nook_blanket", "garage_blanket", -36.6, 1.2, 80), P("nook_can", "garage_jerrycan", -35, 4.4, 60),
    *[P(f"east_tires{i}", "garage_tire_stack", 35 + .75 * i, 1 + .1 * (i % 2)) for i in range(4)], P("east_barrel1", "garage_barrel", 40.8, 1.2), P("east_barrel2", "garage_barrel", 40.6, 2.0), P("east_barrel3", "garage_barrel", 40.9, 2.8), P("east_welder", "garage_utility", 35, 4.6, 90), P("east_can1", "garage_jerrycan", 39.2, .9), P("east_can2", "garage_jerrycan", 38.8, 1.0, 20), P("east_bike", "garage_bike", 40.9, 5.6, 4))
# The stable.
for i in range(4): put(0, P(f"stall{i}", "garage_stall", -53.0 + 2.6 * i, 48.7, 180), P(f"ring{i}", "garage_ring", -54.2 + 2.6 * i + .6, 49.9, 180, y=1.5))
put(0, P("carriage", "garage_carriage", -42.0, 42.6, -140), P("old_arch", "garage_arch", -54.9, 43, 90), P("trough", "garage_trough", -39, 47.6, 90), *[P(f"straw{i}", "garage_straw", x, z, yaw, y=y) for i, (x, z, yaw, y) in enumerate([(-52.2, 49.2, 4, None), (-51.2, 49.1, -6, None), (-51.7, 49.15, 0, .46), (-46.8, 49.2, 90, None)])],
    P("arch_listen", "garage_cover", -54.85, 43, 90, prompt="Knock on the bricks", size=[2.6, 2.3, .3], hears="garage_thud", says=["It sounds hollow."]), P("stable_ledger", "document", -44.7, 38.112, 0, y=1.5, text="basement_garage/stable", standing=True), P("stable_drain", "garage_drain", -46.4, 45.6, says="Running water."),
    P("stable_lamp", "basement_emergency", -48.6, 38.1, y=2.5))
# The fan, and the bay that is spoken for.
put(0, P("fan", "garage_fan", 44, 48.9, 180), P("fan_utility", "garage_utility", 38.4, 42, 90), P("fan_bench", "garage_bench", 49.6, 43, -90), P("fan_note", "document", 38.112, 44, 90, y=1.5, text="basement_garage/fan", standing=True), P("fan_drain", "garage_drain", 44, 42.4, says="Air moving in the pipe."), P("fan_lamp", "basement_emergency", 49.9, 40, -90, y=2.5))
B2.line(46.4, 33.4, 46.4, 37.8, .12, "fresh"); B2.line(50.0, 33.4, 50.0, 37.8, .12, "fresh"); B2.line(46.4, 33.4, 50.0, 33.4, .12, "fresh")
put(0, P("reserved_sign", "garage_reserved", 48.2, 37.9, 180, y=1.35), P("reserved_stop", "garage_stop", 48.2, 37.5))

# Posters, puddles and paint ------------------------------------------------------------------------
for i, (st, k, x, z, yaw) in enumerate([(1, "tires", -7.0, -5.6, 180), (1, "van", 5.0, -5.6, 180), (1, "van", 54.9, 5.6, -90), (0, "tires", 8.1, -1.6, 90), (0, "van", -8.1, -.2, -90), (0, "tires", 5.4, -5.6, 180), (0, "van", 24, 37.9, 180), (1, "tires", -54.9, 17.2, 90)]):
    put(st, P(f"poster_{i}", f"garage_poster_{k}", x, z, yaw, y=1.2))
rng = random.Random(11)
for st, spots in ((1, [(-30, -4), (-12, -21), (27, 12), (-46, 13), (47, -20), (3, 29)]), (0, [(-20, -21), (4, -23), (28, -5), (-29, 11), (14, 13), (46, 6), (-46, 28), (-6, 30), (24, 30.5), (44.5, 27), (-46, -6), (-3, 13)])):
    m = B1 if st else B2
    for i, (x, z) in enumerate(spots):
        put(st, P(f"puddle{st}_{i}", "garage_puddle", x, z, rng.randrange(0, 180), scale=round(rng.uniform(.8, 1.5), 2)))
        m.flat(DAMP, x, z, 5, 4.6, rng.randrange(360), "damp", .0035)
for st, i, x, z, t in [(1, 0, -29.4, 12.6, "Running water."), (1, 1, 29.4, -21, "Dripping water."), (0, 0, 29.4, -21.2, "Machinery on the floor below."), (0, 1, -29.4, 12.6, "Dripping water."), (0, 2, 4, 28.6, "Running water."), (0, 3, 46, 11, "Dripping water.")]:
    put(st, P(f"drain{st}_{i}", "garage_drain", x, z, says=t))
for st in (1, 0):
    m = B1 if st else B2
    tint = "yellow" if st else "white"
    for x in (-50.4 + 8.4 * i for i in range(13)): # One way round: clockwise, as the ramps go.
        if abs(x) < 47:
            m.flat(AHEAD, x + 2, -21.4, 1.3, 2.8, -90 if st == 0 else 90, tint); m.flat(AHEAD, x - 2, 12.2, 1.3, 2.8, 90 if st else -90, tint)
        if abs(x) < 47 and not (st == 0 and 8 < x < 31): m.flat(AHEAD, x + 1, 29.4, 1.3, 2.8, -90, tint)
    for z in (-6, 1): m.flat(AHEAD, 29.4, z, 1.3, 2.8, 180 if st else 0, tint); m.flat(AHEAD, -29.4, z, 1.3, 2.8, 0 if st else 180, tint)
    for i, (x, z) in enumerate([(-38, -21.4), (-14, -21.4), (14, -21.4), (45.6, -21.4), (-46, 12.2), (21, 12.2)]): m.word("B1" if st else "B2", x, z, 1.7, 0, tint)
    m.word("SLOW", -21, 12.2, 1.1, 90 if st else -90, tint)
    bands = [(1.0, .5, "orange"), (1.34, .1, "brown"), (.66, .1, "cream")] if st else [(1.0, .5, "teal"), (1.34, .1, "navy"), (.66, .1, "sky")]
    dark = [(1.0, .5, "rust"), (1.34, .1, "cream"), (.66, .1, "brown")] if st else [(1.0, .5, "navy"), (1.34, .1, "sky"), (.66, .1, "cream")]
    m.band(-X + .1, NZ + .1, 0, NZ + .1, 0, bands); m.band(0, NZ + .1, X - .1 if st else 36.2, NZ + .1, 0, dark)
    if not st: m.band(39.8, NZ + .1, X - .1, NZ + .1, 0, dark)
    m.band(-X + .1, NZ + .1, -X + .1, SZ - .1, 90, bands); m.band(X - .1, NZ + .1, X - .1, 8.2 if st else SZ - .1, -90, dark)
    if st: m.band(X - .1, 16.3, X - .1, SZ - .1, -90, dark); m.band(-X + .1, SZ - .1, -17, SZ - .1, 180, bands); m.band(17, SZ - .1, X - .1, SZ - .1, 180, dark);
    else: m.band(-29.8, SZ - .1, -24.3, SZ - .1, 180, bands); m.band(-17.7, SZ - .1, 38, SZ - .1, 180, bands); m.band(-37.8, SZ - .1, -30, SZ - .1, 180, bands); m.band(45.2, SZ - .1, X - .1, SZ - .1, 180, dark)
    for yaw, x0, z0, x1, z1 in ((90, 8.1, 1.2, 8.1, -5.4), (-90, -8.1, -5.4, -8.1, 1.2), (180, -8, -5.6, 8, -5.6)): m.band(x0, z0, x1, z1, yaw, bands)
    big = "1" if st else "2"
    for x, z, yaw in ((-8.1, -2, -90), (8.1, -2.2, 90), (0, -5.6, 180)): m.wall_word("B" + big, x, 2.2, z, 1.5, yaw, "orange" if st else "teal", .62)
    m.wall_word("B" + big, -X + .1, 2.3, -14, 1.9, 90, "orange" if st else "teal", .62); m.wall_word("B" + big, X - .1, 2.3, -10, 1.9, -90, "rust" if st else "navy", .62); m.wall_word("B" + big, 0, 2.3, NZ + .1, 1.9, 0, "orange" if st else "teal", .62)
    m.hatch(8.6, .2 if st else 8.6, 11.8, 1.6 if st else 10.2); m.flat(STAIRS, 13, 1 if st else 9.6, 1.1, 1.1, 0, tint)
    m.hatch(-54.8, 18.2 if st else 26.6, -51.8, 19.6 if st else 28.2)
    skid(m, -46, -16, 7, 180, 262); skid(m, 45, 4, 8, 0, 80); skid(m, 26, 24, 5, 40, 160)
    grime(m, random.Random(3 + st), [(q.x, q.z) for q in bays.values() if q.st == st], (-52, -28, 52, 36))
    for _ in range(26): m.flat(DARK, rng.uniform(-50, 50), rng.choice([-21, 12, 29]) + rng.uniform(-2, 2), rng.uniform(.5, 1.6), rng.uniform(.5, 1.6), rng.uniform(0, 360), "oil", .0045)
# Mustard stripes to follow from the elevator to the ways down and out.
B1.line(9.4, 8.9, 45, 8.9, .14, "orange"); B2.line(-9, 9.0, -33, 9.0, .14, "teal"); B2.line(-46.5, 31, -46.5, 38, .14, "brown")
B2.wall_word("LIVERY", -46.5, 3.1, SZ - .1, .55, 180, "brown", .7)
B1.wall_word("DRIVE SLOWLY", 34, 2.4, SZ - .1, .6, 180, "rust", .66); B2.wall_word("HEADLIGHTS ON", 14, 2.4, SZ - .1, .75, 180, "teal", .66)
put(1, P("marks_upper", "garage_marks", 0, 0, deck="b1")); put(0, P("marks_lower", "garage_marks", 0, 0, deck="b2"))
CAMERAS = [["GATE", 44, 7.3, 9.3, -112, -20], ["B1 PRIZE", -7.6, 7.4, 16.6, -128, -24], ["RAMP WEST", -43.6, 7.2, 11.5, -50, -24], ["B2 ELEVATOR", -7.4, 3.3, 9.6, -40, -22], ["CAR WASH", 9.2, 3.4, 17.2, -118, -20], ["BAY 107", 42.8, 3.3, 31.6, -132, -22], ["LIVERY", -38.6, 3.1, 38.7, 125, -16]]
for q in props:
    if q["id"] == "monitors": q["set"]["cameras"] = CAMERAS

words.write()
write(R / "data/garage/marks.json", {"b1": B1, "b2": B2})
wprops("garage", build((-3.8, 3.8, TOP, FOOT)), apart=True)
basement_floor("basement_garage", H, rooms, walls, props, lights, wells=wells, stairs=flights, landings=[], rails=rails)

# Pictures ---------------------------------------------------------------------------------------------
def view(name, level, x, y, z, yaw, pitch=-4): return {"name": f"basement_garage_{name}", "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch}
UP, LOW = -1, -2
views([
    view("a_arrive", UP, 0, 1.67, 2.4, 180), view("a_lobby", UP, 7, 1.67, 7.2, 60), view("a_prize", UP, -8, 1.67, 14, 215), view("a_aisle", UP, -26, 1.67, 12, 90), view("a_ramp", UP, -37.8, 1.67, 13, 0, -8),
    view("a_north", UP, -46, 1.67, -21, -80), view("a_gate", UP, 42, 1.67, 13.6, -85), view("a_booth", UP, 47.6, 1.8, 12.3, -90, -8), view("a_street", UP, 58, 1.67, 14, -90, 0), view("a_car", UP, 24, 1.67, -21.5, 40),
    view("b_lounge", UP, -5.2, 1.67, 32.4, 130), view("b_watch", UP, 1.4, 1.67, 35.2, 160, -10), view("b_lost", UP, 6.4, 1.67, 32.6, 215), view("b_stair", UP, 14.5, 1.67, .5, 130), view("b_east", UP, 46, 1.67, 26, 150), view("b_south", UP, 20, 1.67, 29, -75),
    view("c_arrive", LOW, 0, 1.67, 2.4, 180), view("c_aisle", LOW, 26, 1.67, 12.6, 100), view("c_ramp", LOW, 30, 1.67, -21.5, -120), view("c_far", LOW, 31, 1.67, -22, -50), view("c_warm", LOW, -20.5, 1.67, -21.5, 160, -8), view("c_nook", LOW, -37.8, 1.67, 9.5, 10, -8),
    view("c_wash", LOW, 6.4, 1.67, 20, -98, 0), view("c_cage", LOW, -14.4, 1.67, 20, 98), view("c_course", LOW, 6, 1.67, 28.6, -98), view("c_reserved", LOW, 43.2, 1.67, 30.4, 222), view("c_fan", LOW, 44, 1.67, 39.4, 180, 4), view("c_east", LOW, 46, 1.67, 27, 20),
    view("d_repair", LOW, -20.2, 1.67, 39, 170, 2), view("d_repair2", LOW, -28, 1.67, 39.4, 225), view("d_bench", LOW, -21, 1.67, 48.6, 160), view("d_parts", LOW, -8, 1.67, 39.2, 225), view("d_stable", LOW, -45, 1.67, 39.2, 165), view("d_carriage", LOW, -46, 1.67, 45, 300),
    view("e_dash", UP, 59.9, 1.265, 10.37, 90, -12), {**view("e_drive", UP, 0, 1.2, 21.5, 0), "station": "Generated/Props/PrizeCoupe/Driver", "use": True}, view("e_hoist", LOW, -17.5, 1.67, 41.5, 128, 2), view("e_mirror", LOW, -35, 1.67, -20, 40, 12), view("e_monitor", UP, .1, 1.3, 36.4, 180, -8), view("e_board", UP, -5.2, 1.67, 4, 90, -2), view("e_low_lobby", LOW, 7, 1.67, 13, 30), view("e_mechanic", LOW, -22, 1.4, 48.8, 0, 12), view("e_level", UP, -48, 1.67, 29, 60),
], "basement_garage_")

def route(name, level, seconds, path):
    """The bench's walk through the heaviest views, kept in data/views.json."""
    p = R / "data/views.json"; lines = [q for q in p.read_text().split("\n") if f'"name": "{name}"' not in q]
    i = next(i for i, q in enumerate(lines) if '"routes"' in q)
    lines.insert(i + 1, "    " + json.dumps({"name": name, "level": level, "seconds": seconds, "path": path}) + ",")
    p.write_text("\n".join(lines))
route("basement_garage", -1, 24, [[0, 1.67, 2.4, 180], [0, 1.67, 12, 180], [-26, 1.67, 12, 270], [-37.8, 1.67, 11, 0], [-37.8, -2.33, -20, 270], [30, -2.33, -21.6, 200], [37.8, -2.33, -20, 180], [37.8, 1.67, 10, 90], [26, 1.67, 29, 60], [44, 1.67, 13.6, 270]])
