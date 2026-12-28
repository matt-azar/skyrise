"""B14, the fifth circle: a swimming hall of 1931 under black water.

A tiled walk runs round the shaft behind an arcade, 15 cm up. Beyond the arcade lie two long vaulted basins, east
and west, and a narrow one along the south wall, all brimming at 10 cm. Along their far walls burns a row of red
lamps. The stonework comes from tools/inferno_models/b14_bath.py, whose lines are repeated here.
"""
from floor_kit import *

LOOK = {"floor": "inferno_b14_floor", "ceiling": "inferno_b14_dado", "wall": "inferno_b14_wall", "stairs": "marble_black", "rail": "hotel_brass"}
UP, WATER = .15, .10
ART = "res://art/models/inferno_b14/"
GREEN, OAK, BRASS, GOLD, BLACK = "inferno_b14_dado", "inferno_b14_oak", "hotel_brass", "inferno_b14_gold", "marble_black"
EAST_LINES = [-4.75, -.375, 4.0, 7.6, 12.5333, 17.4667, 22.4, 26.0]
SOUTH_LINES = [-11.0, -7.4, -3.7, 0.0, 3.7, 7.4, 11.0]
NORTH_LINES = [-7.4, -3.7, 3.7, 7.4]
LEFT, RIGHT = 1.2, 2.4 # The channel through the south walk.


def art(*names, boxes=(), **k):
    return prop(list(boxes), [{"scene": f"{ART}{name}.glb", "at": [0, 0, 0]} for name in names], **k)


def rects(*places, high=UP, material="inferno_b14_walk"):
    return [s(x1 - x0, high, z1 - z0, (x0 + x1) / 2, 0, (z0 + z1) / 2, material) for x0, z0, x1, z1 in places]


def column_hits(places):
    return [hit(.46, 2.5, .46, x, UP, z) for x, z in places]


def edge(x0, z0, x1, z1, wide=.13):
    """A black curb with a line of brass, at the edge of the walk."""
    w, d = max(x1 - x0, wide), max(z1 - z0, wide)
    x, z = (x0 + x1) / 2, (z0 + z1) / 2
    return [b(w + .02, UP + .012, d + .02, x, 0, z, BLACK), b(w - .05 if w > d else .025, UP + .016, d - .05 if d >= w else .025, x, 0, z, BRASS)]


def slope(x0, z0, x1, z1, out, high=UP + .012, run=.5):
    """Nothing seen, but the player walks up it: no step can be climbed. `out` is where the edge goes down to."""
    tilt = math.degrees(math.atan2(high, run))
    nx, ny = high / math.hypot(high, run) * .05, run / math.hypot(high, run) * .05
    if out in "ew":
        way = 1 if out == "e" else -1
        return b(math.hypot(high, run), .1, z1 - z0, x0 + way * (run / 2 - nx), high / 2 - ny - .05, (z0 + z1) / 2, "none", solid=True, turn=[0, 0, rn(-way * tilt)])
    way = 1 if out == "s" else -1
    return b(x1 - x0, .1, math.hypot(high, run), (x0 + x1) / 2, high / 2 - ny - .05, z0 + way * (run / 2 - nx), "none", solid=True, turn=[rn(way * tilt), 0, 0])


def balustrade(long):
    """Brass bars along the water, on turned posts. It runs along x."""
    n = max(2, round(long / 1.25) + 1)
    boxes = [hit(long, .95, .07, 0, 0, 0)]
    for i in range(n):
        x = -long / 2 + .05 + i * (long - .1) / (n - 1)
        boxes.append(lathe([[.05, 0], [.05, .02], [.022, .05], [.018, .3], [.03, .34], [.03, .38], [.018, .42], [.018, .82], [.034, .87], [.02, .92], [0, .93]], x, 0, 0, BRASS, 12))
    for y, r in ((.84, .021), (.36, .013), (.6, .009)):
        boxes.append(b(r * 2, long, r * 2, 0, y - long / 2, 0, BRASS, turn=[0, 0, 90], shape="cylinder"))
    return prop(boxes, lods=True)


def cubicles():
    """Five changing cubicles in one row, 1.2 m wide each. Their half doors are hung by b14_cubicles.gd."""
    boxes, seats = [], []
    for i in range(6):
        x = -3.0 + i * 1.2
        boxes += [s(.06, 2.0, 1.12, x, .1, .56, GREEN), b(.1, .1, 1.16, x, 0, .58, BLACK), b(.1, .07, 1.18, x, 2.1, .59, "inferno_b14_rib"),
                  s(.12, 2.35, .12, x, 0, 1.12, "inferno_b14_rib"), b(.04, 2.0, .02, x, .2, 1.185, GOLD), b(.16, .08, .16, x, 2.35, 1.12, "inferno_b14_rib"), b(.09, .07, .09, x, 2.43, 1.12, GOLD)]
    boxes += [b(6.1, .16, .1, 0, 2.05, 1.12, "inferno_b14_rib"), b(6.0, .03, .115, 0, 2.11, 1.12, GOLD)]
    for i in range(5):
        x = -2.4 + i * 1.2
        boxes += [s(1.14, .05, .4, x, .43, .2, OAK), b(1.14, .06, .03, x, .37, .38, OAK), b(.9, .1, .025, x, 1.62, .013, OAK), b(.3, .16, .02, x, 2.06, 1.175, "#e6e0c8 r0.25")]
        for k in (-.3, 0, .3):
            boxes += [b(.014, .014, .07, x + k, 1.68, .045, BRASS), sph(.024, .024, .024, x + k, 1.675, .085, BRASS, 10)]
        seats.append({"at": [rn(x), .48, .24], "size": [1.0, 1.1, .5]})
    return prop(boxes, script="inferno/b14_cubicles", seats=seats)


PROPS = {
    "inferno_b14_water": prop([], script="inferno/b14_water"),
    "inferno_b14_east": art("nave_east_north", "nave_east_middle", "nave_east_south", "gallery_east", boxes=column_hits([(11.0, z) for z in EAST_LINES])),
    "inferno_b14_west": art("nave_west_north", "nave_west_middle", "nave_west_south", "gallery_west", boxes=column_hits([(-11.0, z) for z in EAST_LINES])),
    "inferno_b14_south": art("aisle_south", "gallery_south", boxes=column_hits([(x, 26.0) for x in SOUTH_LINES[1:-1]])),
    "inferno_b14_north": art("gallery_north", "ceiling", boxes=column_hits([(x, 4.0) for x in NORTH_LINES])),
    "inferno_b14_paving": prop([
        *rects((8.3, 3.65, 11.35, 26.35), (-11.35, 3.65, -8.3, 26.35), (8.1, -5.0, 11.35, 3.65), (-11.35, -5.0, -8.1, 3.65), (-8.3, 3.65, 8.3, 6.7), (-8.3, 23.3, LEFT, 26.35), (RIGHT, 23.3, 8.3, 26.35)),
        *edge(11.24, -4.9, 11.36, 26.3), *edge(-11.36, -4.9, -11.24, 26.3), *edge(-11.36, 26.24, LEFT, 26.36), *edge(RIGHT, 26.24, 11.36, 26.36),
        *edge(8.3, 6.7, 8.38, 23.3), *edge(-8.38, 6.7, -8.3, 23.3), *edge(-8.3, 6.62, 8.3, 6.7), *edge(-8.3, 23.3, LEFT, 23.38), *edge(RIGHT, 23.3, 8.3, 23.38), *edge(-8.1, 3.65, 8.1, 3.73),
        *edge(LEFT - .1, 23.3, LEFT, 26.3), *edge(RIGHT, 23.3, RIGHT + .1, 26.3),
        slope(11.36, -4.9, 11.36, 26.36, "e"), slope(-11.36, -4.9, -11.36, 26.36, "w"), slope(-11.36, 26.36, LEFT, 26.36, "s"), slope(RIGHT, 26.36, 11.36, 26.36, "s"),
        slope(8.3, 6.62, 8.3, 23.38, "w"), slope(-8.3, 6.62, -8.3, 23.38, "e"), slope(-8.3, 6.7, 8.3, 6.7, "s"), slope(-8.3, 23.3, LEFT, 23.3, "n"), slope(RIGHT, 23.3, 8.3, 23.3, "n"), slope(-8.0, 3.65, 8.0, 3.65, "n"),
        # Low curbs that keep the way off the flights dry.
        *[s(w, .055, d, x, 0, z, BLACK) for w, d, x, z in ((1.3, .12, 7.65, 9.55), (1.3, .12, 7.65, 12.45), (1.3, .12, -7.65, 19.9), (.12, 1.3, -4.2, 22.65))]], merge=True),
    "inferno_b14_grating": prop([hit(1.2, .04, 2.9, 0, .11, 0), *[b(1.2, .035, .022, 0, .112, -1.44 + i * .06, "#2c332f r0.4 m0.7") for i in range(49)], *[b(.03, .05, 2.92, x, .1, 0, BRASS) for x in (-.585, 0, .585)]], merge=True, lods=True),
    "inferno_b14_rail_long": balustrade(4.3),
    "inferno_b14_rail_south": balustrade(3.1),
    "inferno_b14_ladder": art("ladder", boxes=[hit(.56, 1.0, .1, 0, UP, -.42)]),
    "inferno_b14_lanes": art("lanes_east", "lanes_west"),
    "inferno_b14_stage": art("stage", boxes=[hit(2.0, 2.4, 1.7, 0, 0, 0), hit(1.1, .95, 1.5, 1.75, 0, .1), hit(.7, 1.3, .9, 0, 0, -1.3)]),
    "inferno_b14_chair": art("chair", boxes=[hit(.8, 1.75, .9, 0, 0, 0), hit(.7, .7, .06, 0, 1.8, -.3)], seats=[{"at": [0, 1.79, .02], "size": [.8, 1.2, .7]}]),
    "inferno_b14_cubicles": cubicles(),
    "inferno_b14_bench": prop([s(1.9, .38, .42, 0, 0, 0, GREEN), b(1.96, .07, .48, 0, 0, 0, BLACK), b(1.94, .025, .46, 0, .3, 0, GOLD), b(1.98, .04, .5, 0, .38, 0, "inferno_b14_rib"),
                              *[b(1.9, .03, .075, 0, .42, -.18 + i * .09, OAK) for i in range(5)]], seats=[{"at": [-.45, .45, 0], "size": [.8, .9, .5]}, {"at": [.45, .45, 0], "size": [.8, .9, .5]}]),
    "inferno_b14_towels": prop([s(1.5, .06, .5, 0, .0, 0, BLACK), *[s(.05, 1.75, .5, x, .06, 0, OAK) for x in (-.72, 0, .72)], *[s(1.5, .035, .5, 0, y, 0, OAK) for y in (.42, .82, 1.22, 1.78)], b(1.44, 1.7, .02, 0, .06, -.24, OAK), b(1.54, .05, .54, 0, 1.815, 0, "inferno_b14_rib"), b(1.5, .02, .015, 0, 1.79, .26, GOLD)],
                               [{"scene": "res://art/models/gym_towels/gym_towels.gltf", "at": [0, 0, 0], "only": ["Pool"]}]),
    "inferno_b14_robe": prop([b(.3, .1, .025, 0, 1.75, .013, OAK), b(.014, .014, .08, 0, 1.79, .05, BRASS), sph(.026, .026, .026, 0, 1.785, .095, BRASS, 10)], [{"scene": "res://art/models/clothes_bathrobe/clothes_bathrobe.gltf", "at": [0, .6, .1]}, {"scene": "res://art/models/clothes_slippers/clothes_slippers.gltf", "at": [.05, 0, .2], "turn": [0, 12, 0]}]),
}

PLACES = [
    P("b14_water", "inferno_b14_water", 0, 0),
    P("b14_paving", "inferno_b14_paving", 0, 0), P("b14_grating", "inferno_b14_grating", (LEFT + RIGHT) / 2, 24.8),
    P("b14_east", "inferno_b14_east", 0, 0), P("b14_west", "inferno_b14_west", 0, 0), P("b14_south", "inferno_b14_south", 0, 0), P("b14_north", "inferno_b14_north", 0, 0),
    *[P(f"b14_rail_{side}_{i}", "inferno_b14_rail_long", x, z, 90, UP) for side, x in (("east", 11.1), ("west", -11.1)) for i, z in enumerate((10.067, 19.933))],
    *[P(f"b14_rail_south_{i}", "inferno_b14_rail_south", x, 26.1, 0, UP) for i, x in enumerate((-5.55, -1.85, 5.55))],
    P("b14_ladder_east", "inferno_b14_ladder", 11.5, 14.3, 90), P("b14_ladder_west", "inferno_b14_ladder", -11.5, 15.7, -90),
    P("b14_lanes", "inferno_b14_lanes", 0, 0),
    P("b14_stage", "inferno_b14_stage", -14.5, -1.5, 0), P("b14_chair", "inferno_b14_chair", 12.6, 16.1, -62),
    P("b14_cubicles_east", "inferno_b14_cubicles", 4.95, 1.42), P("b14_cubicles_west", "inferno_b14_cubicles", -4.95, 1.42, first=6),
    P("b14_bench_east", "inferno_b14_bench", 9.3, 1.7, 0, UP), P("b14_bench_west", "inferno_b14_bench", -8.75, -.6, 90, UP), P("b14_bench_south", "inferno_b14_bench", -10.35, 24.2, 90, UP),
    P("b14_scale", "gym_baths_scale", -9.9, -4.5, 0, UP), P("b14_fountain", "gym_baths_fountain", -8.31, .85, -90, UP),
    P("b14_towels", "inferno_b14_towels", 9.6, -4.62, 0, UP), P("b14_robe", "inferno_b14_robe", 8.13, -2.6, 90, UP),
]

RED, PALE = "#ff1408", "#bfe0b4"
LIGHTS = [
    *[Lt(f"b14_red_{side}_{i}", x, z, 1.75, (.2, .2), .85, 9, RED, panel=False) for side, x in (("east", 16.3), ("west", -16.3)) for i, z in enumerate((-1.0, 8.2, 17.4, 26.4))],
    *[Lt(f"b14_red_south_{i}", x, 27.8, 1.75, (.2, .2), .6, 7, RED, panel=False) for i, x in enumerate((3.7,))],
    *[Lt(f"b14_globe_{i}", x, z, 3.0, (.2, .2), e, r, PALE, panel=False) for i, (x, z, e, r) in enumerate(((9.175, 11.0, 1.2, 7.5), (9.175, 19.93, 1.1, 7.5), (1.85, 24.175, .9, 6.5), (-5.7, 24.0, 1.3, 7.5), (0, 5.4, 1.5, 8.5), (-9.175, 15.0, 1.2, 8)))],
]

VIEWS = [
    ("arrive", (7.4, 11.0), 255, -4), ("nave_east", (10.2, 15.0), 215, -7), ("nave_east_north", (10.4, 21.0), 325, -6), ("corner", (9.6, 23.2), 135, -5),
    ("south", (8.6, 24.8), 88, -3), ("aisle", (3.4, 25.4), 118, -9), ("leave", (-3.0, 24.6), 62, -10), ("nave_west", (-10.3, 20.5), 28, -5), ("stage", (-12.3, 5.2), 20, -3, 1.77), ("lobby", (0, 6.2), 0, 0),
    ("cubicles", (4.4, 3.4), 335, -8), ("alcove", (9.9, 3.4), 2, -6), ("alcove_west", (-10.2, 2.9), 335, -10), ("above", (-7.45, 18.5), 275, -22, 6.67), ("pour", (3.0, 9.6), 20, -20, None), ("down", (-5.8, 20.0), 150, -32, 6.6), ("walk_west", (-9.6, 7.0), 180, -5), ("into", (12.6, 21.0), 20, -14, 1.77),
]
