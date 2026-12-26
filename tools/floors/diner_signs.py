#!/usr/bin/env python3
"""The signs of the Comet Diner: neon, tower, front, posters, fence, restroom and clocks. See diner.py.

The neon and the painted plates are drawn by tools/diner/signs_art.py, and the posters are
fetched by tools/diner/posters.py. A place for a poster names several, and takes the first
one that has been fetched and hangs nowhere else.
"""
import json
import random
from diner_kit import *

ROOT = Path(__file__).resolve().parents[2]
DARK, BLACK_TILE, PINK_TILE, FLUTED = "#59605f r0.5 m0.4", "#17191d r0.22", "diner_signs_tile", "diner_stainless"
BOARDS, PAINT_OLD, PAINT_GREEN, PAINT_PALE = "pier_boards_dark", "#6e5a44 r0.9", "#5d7a74 r0.9", "#8f8b78 r0.9"
AQUA_GLASS = "#8fe0e2 r0.2 g0.7"

# What an area of its own script looks like is made there. These only name it.
kinds = {name: prop(script="diner/signs_" + script, merge=False) for name, script in {
    "diner_signs_neon": "neon", "diner_signs_board": "board", "diner_signs_poster": "poster", "diner_signs_marquee": "marquee",
    "diner_signs_switches": "switches", "diner_signs_clock": "clock", "diner_signs_specials": "specials", "diner_signs_pie": "pie",
}.items()}

PROPS, LIGHTS, VIEWS = [], [], []
fetched, hung = json.loads((ROOT / "data/diner/signs_posters.json").read_text()), set()


def neon(id, sign, x, y, z, yaw, circuit, **k): PROPS.append(P("signs_neon_" + id, "diner_signs_neon", x, z, yaw, y, scale=k.pop("scale", None), sign=sign, circuit=circuit, **k))
def tubes(id, circuit, runs): PROPS.append(P("signs_tubes_" + id, "diner_signs_neon", 0, 0, y=0, circuit=circuit, runs=runs))
def plate(id, name, x, y, z, yaw, wide, **k): PROPS.append(P("signs_plate_" + id, "diner_signs_board", x, z, yaw, y, plate=name, wide=wide, **k))
def clock(id, x, y, z, yaw, **k): PROPS.append(P("signs_clock_" + id, "diner_signs_clock", x, z, yaw, y, **k))


def poster(id, x, y, z, yaw, mount, names, **k):
    name = next((n for n in names.split() if n in fetched and n not in hung), None)
    if name:
        hung.add(name)
        if "heading" in k and name not in FILMS.split():
            k["heading"] = "Go Places"
        PROPS.append(P("signs_poster_" + id, "diner_signs_poster", x, z, yaw, y, poster=name, mount=mount, **k))


# ---- The sign tower. The elevator is inside its foot, between x -2.7 and 2.7, z -3.1 and 1.4.
tower = []
for y, h, out, mat in ((0, .24, .03, STAINLESS), (2.4, .05, .05, STEEL), (4.02, .04, .04, STEEL), (4.06, .16, .06, CHERRY), (4.22, .04, .04, STEEL), (7.42, .18, .05, CREAM)):
    for x, z, w, d in ((0, 1.4 + out / 2, 5.4 + 2 * out, out), (0, -3.1 - out / 2, 5.4 + 2 * out, out), (2.7 + out / 2, -.85, out, 4.5), (-2.7 - out / 2, -.85, out, 4.5)):
        if y == 0 and z == 1.4 + out / 2: # Leaves the elevator free.
            tower += [b(1.9, h, d, s * 1.75, y, z, mat) for s in (-1, 1)]
        else:
            tower.append(b(w, h, d, x, y, z, mat))
for sx in (-1, 1): # Fins at the corners, like a rocket's
    for z, s in ((1.4, 1), (-3.1, -1)):
        tower.append(prism([(-.07, .3), (.07, .3), (.26, 4.6), (.12, 7.5), (-.12, 7.5), (-.07, 4.6)], .06, sx * 2.72, 0, z + s * .05, CREAM))
        tower.append(b(.1, 7.2, .1, sx * 2.72, .24, z + s * .02, STEEL, .03))
    # Around the elevator's door
    tower += [b(.1, 2.5, .08, sx * 1.02, 0, 1.44, STEEL, .03), b(.05, 2.5, .05, sx * 1.1, 0, 1.42, CHERRY, .02)]
kinds["diner_signs_tower"] = prop(tower)
PROPS.append(P("signs_tower", "diner_signs_tower", 0, 0))
# The upright board that sticks out toward the south.
kinds["diner_signs_blade"] = prop([
    b(.2, 5.0, 1.42, 0, 0, 0, CHERRY, .06), b(.24, .07, 1.5, 0, -.03, 0, STEEL, .03), b(.24, .07, 1.5, 0, 4.98, 0, STEEL, .03),
    b(.24, 5.0, .05, 0, 0, .73, STEEL, .02), b(.05, .05, .3, 0, 1.2, -.8, STEEL), b(.05, .05, .3, 0, 3.8, -.8, STEEL)])
PROPS.append(P("signs_blade", "diner_signs_blade", -2.46, 2.28, y=2.5))
neon("blade_west", "blade", -2.57, 2.52, 2.28, -90, "tower", scale=.92)
neon("blade_east", "blade", -2.35, 2.52, 2.28, 90, "tower", scale=.92)
neon("arrow", "arrow", 1.15, 4.45, 1.55, 0, "tower")
PROPS += [P("signs_marquee_south", "diner_signs_marquee", .17, 1.41, y=2.58, circuit="tower"),
          P("signs_marquee_west", "diner_signs_marquee", -2.71, -.85, -90, 2.58, circuit="tower")]
neon("comet", "comet", -2.76, 4.2, -.85, -90, "tower", scale=.8, hums=True)
neon("eat", "eat", 0, 4.75, -3.16, 180, "tower")
PROPS.append(P("signs_switches", "diner_signs_switches", -1.75, -3.11, 180, 1.42))
clock("tower", 2.77, 3.3, .55, 90, radius=.3)
FILMS = "arous end radar_men yuma planet earth tobor outlaws worlds thing target"
for id, x, z, yaw, names, words in (("door_west", -1.68, 1.405, 0, "arous end " + FILMS + " new_york", "Tonight"), ("door_east", 1.68, 1.405, 0, "end radar_men " + FILMS + " ringling", "Coming soon"),
                                    ("west_a", -2.705, -1.95, -90, "radar_men planet " + FILMS + " thurston", "Tonight"), ("west_b", -2.705, .55, -90, "yuma earth " + FILMS + " elephant", "Next week"),
                                    ("north_a", .2, -3.105, 180, "tobor " + FILMS + " zoo", "Saturday"), ("north_b", 1.5, -3.105, 180, "outlaws " + FILMS + " heron", "All month"),
                                    ("east", 2.705, -2.2, 90, "earth planet " + FILMS + " sea_cliff", "Coming soon")):
    poster("case_" + id, x, 1.42, z, yaw, "case", names, heading=words)

# ---- The diner's front, along x = 4.9, facing west.
front, SPANS = [], ((-14.6, -5.65), (-4.35, 2.5), (3.9, 14.6))
for a, c in SPANS: # Ribs under the windows
    front += [b(.03, .03, c - a, -.012, y, (a + c) / 2, STEEL) for y in (.12, .3, .48, .66)] + [b(.05, .06, c - a, -.02, .8, (a + c) / 2, CHERRY, .01)]
front += [b(.03, .1, 29.4, -.015, 2.76, 0, CHERRY), b(.045, .025, 29.4, -.02, 2.735, 0, STEEL), b(.045, .025, 29.4, -.02, 2.86, 0, STEEL),
          b(.03, .3, 29.4, -.012, 2.95, 0, TURQUOISE), b(.045, .025, 29.4, -.02, 2.925, 0, STEEL), b(.045, .025, 29.4, -.02, 3.25, 0, STEEL)]
for a, c in ((5.25, 14.55), (-13.35, -6.75)): # The striped awning
    n = round((c - a) / .3)
    for i in range(n):
        front.append(prism([(-.62, 2.52), (-.61, 2.52), (-.61, 2.66), (0, 2.95), (0, 2.965), (-.62, 2.68)], .3, 0, 0, a + .15 + i * .3, CHERRY if i % 2 else CREAM))
    front += [b(.62, .02, .02, -.31, 2.66, z, STEEL) for z in (a, c)] + [b(.025, .025, c - a, -.6, 2.65, (a + c) / 2, STEEL)]
for z in (3.2, -5.0): # Each door has a round roof and steel at its sides.
    front += [b(.07, 2.5, .12, -.03, 0, z + s * .68, STEEL, .02) for s in (-1, 1)]
    front += [cyl(1.7, .1, 0, 2.52, z, CHERRY), cyl(1.76, .035, 0, 2.505, z, STEEL), cyl(1.76, .035, 0, 2.6, z, STEEL), cyl(.5, .01, -.45, 2.497, z, "#fff0d8 r0.3 g1.6")]
for z in (-6.35, -3.3, -2.35, 1.72): # Portholes
    front += [cyl(.4, .02, -.004, 1.62, z, AQUA_GLASS, turn=[0, 0, 90]), lathe([(.17, 0), (.24, 0), (.245, .02), (.21, .045), (.175, .03)], -.0, 1.62, z, STEEL, 28, turn=[0, 0, 90])]
for s in (-1, 1): # Rounded corners
    front.append(cyl(.5, 3.5, -.02, 0, s * 14.8, STAINLESS))
    front += [cyl(.53, .03, -.02, y, s * 14.8, mat) for y, mat in ((.8, CHERRY), (2.74, CHERRY), (2.92, TURQUOISE), (3.24, STEEL), (.3, STEEL), (.5, STEEL))]
kinds["diner_signs_front"] = prop(front)
PROPS.append(P("signs_front", "diner_signs_front", 4.9, 0))
# On the roof
kinds["diner_signs_roof_frame"] = prop([b(.05, 2.7, .05, 0, 0, z, DARK) for z in (-4.2, -2.1, 0, 2.1, 4.2)] + [b(.04, .05, 8.8, -.03, y, 0, DARK) for y in (.35, 1.5)])
PROPS.append(P("signs_roof_frame", "diner_signs_roof_frame", 4.8, 7.1, y=3.75))
neon("roof", "roof", 4.66, 3.78, 7.1, -90, "roof", hums=True, lamp_color="#ff6fae")
neon("air", "air", 4.62, 3.85, -1.9, -90, "roof")
neon("music", "music", 4.62, 3.85, -5.6, -90, "roof")
neon("open", "open", 4.03, 2.64, 3.2, -90, "roof")
tubes("eaves", "eaves", [["#ff4f9a", .017, [[4.51, 3.5, -14.7], [4.51, 3.5, 14.7]]], ["#38cfff", .017, [[4.6, 3.41, -14.7], [4.6, 3.41, 14.7]]],
                         ["#38cfff", .014, [[-15.76, 3.25, 15], [-15.76, 3.25, 10.92], [-7.24, 3.25, 10.92], [-7.24, 3.25, 15]]]])

# ---- Inside the dining room, x 5.1 to 12.3 and z -2.9 to 14.85.
inside = []
def dado(x1, z1, x2, z2, tile=TURQUOISE):
    """Tile up to the sills, with steel over it. The room is to the right, walking from 1 to 2."""
    long = abs(x2 - x1) + abs(z2 - z1); x, z = (x1 + x2) / 2, (z1 + z2) / 2; along = x1 != x2
    def strip(t, h, y, mat): inside.append(b(long if along else t, h, t if along else long, x, y, z, mat))
    strip(.03, .1, 0, INK), strip(.02, .78, .1, "diner_signs_mint"), strip(.036, .035, .86, STEEL), strip(.03, .03, .82, CHERRY), strip(.036, .02, .1, STEEL)
dado(5.1, -2.9, 5.1, 2.55); dado(5.1, 3.85, 5.1, 14.85)
dado(5.1, -2.9, 6.95, -2.9); dado(9.45, -2.9, 12.3, -2.9)
dado(12.3, -2.9, 12.3, -1.55); dado(12.3, -.45, 12.3, 4.0); dado(5.1, 14.85, 12.3, 14.85)
for x, z, w, d in ((5.2, 5.975, .2, 17.75), (12.2, .55, .2, 6.9), (12.2, 12.0, .2, 5.7), (8.7, -2.8, 7.2, .2), (8.7, 14.75, 7.2, .2)): # A cove with tubes under it
    inside += [b(w, .16, d, x, 3.04, z, CREAM), b(w + .02 if w < 1 else w, .02, d + .02 if d < 1 else d, x, 3.06, z, STEEL)]
kinds["diner_signs_inside"] = prop(inside)
PROPS.append(P("signs_inside", "diner_signs_inside", 0, 0))
tubes("cove", "eaves", [["#ff4f9a", .013, [[12.13, 3.015, 3.95], [12.13, 3.015, -2.73], [5.27, 3.015, -2.73], [5.27, 3.015, 14.68], [12.13, 3.015, 14.68], [12.13, 3.015, 9.2]]],
                        ["#38cfff", .011, [[12.21, 3.02, 3.95], [12.21, 3.02, -2.81], [5.19, 3.02, -2.81], [5.19, 3.02, 14.76], [12.21, 3.02, 14.76], [12.21, 3.02, 9.2]]]])
for id, z in (("grill", 9.88), ("fountain", 11.2), ("sides", 12.52)):
    plate("menu_" + id, "menu_" + id, 12.3, 2.6, z, -90, 1.2, lit=True, closer=True, prompt="Read the menu")
PROPS += [P("signs_specials", "diner_signs_specials", 6.02, -2.9, 0, 1.6), P("signs_pie", "diner_signs_pie", 12.3, 3.0, -90, 1.62)]
neon("pie", "pie", 12.29, 1.98, 3.0, -90, "roof")
neon("clock", "clock", 8.5, 1.78, 14.84, 180, "roof")
clock("dining", 8.5, 2.33, 14.85, 180, radius=.27)
plate("no_dancing", "no_dancing", 8.2, 2.7, -2.9, 0, 1.0)
plate("rules", "rules", 7.35, 1.66, 14.85, 180, .46, closer=True, prompt="Read the house rules")
plate("take_out", "take_out", 12.3, 2.3, .55, -90, .6)
for id, x, y, z, yaw, names in (("north_a", 10.2, 1.68, -2.9, 0, "yellowstone"), ("north_b", 11.35, 1.68, -2.9, 0, "grand_canyon"), ("west_a", 5.1, 1.66, -2.25, 90, "rebel zion"), ("west_b", 5.1, 1.66, 1.6, 90, "worlds panda"),
                                ("east_a", 12.3, 1.66, -2.25, -90, "blackboard ringling"), ("east_b", 12.3, 1.62, .55, -90, "new_york"), ("south_a", 5.85, 1.78, 14.85, 180, "philadelphia"),
                                ("south_b", 9.75, 1.72, 14.85, 180, "snatchers zion"), ("south_c", 10.75, 1.72, 14.85, 180, "elephant"), ("south_d", 11.7, 1.72, 14.85, 180, "hires panda montana")):
    poster("dining_" + id, x, y, z, yaw, "frame", names)
plate("rest_room", "rest_room", 12.3, 2.38, -13, -90, .6)

# ---- Kitchen, office and the block
poster("kitchen_a", 12.5, 1.55, 14.52, 90, "tacks", "lunch eat")
poster("kitchen_b", 13.55, 1.62, 14.85, 180, "tacks", "eat milk")
poster("kitchen_c", 12.5, 1.6, 1.72, 90, "tacks", "foothill")
poster("office_a", 16.0, 1.72, -10.9, 0, "tacks", "sea_cliff lassen")
poster("office_b", 18.4, 1.72, -10.9, 0, "tacks", "lassen montana")
poster("office_c", 12.5, 1.7, -6.2, 90, "tacks", "motorboats montana")
clock("office", 17.2, 2.3, -10.9, 0)
clock("snack", -9.4, 2.55, 14.9, 180, radius=.14)
poster("block_front", -14.62, 1.55, 11.3, 180, "paste", "thing doa hippo")
poster("block_east", -7.4, 1.5, 12.35, 90, "paste", "doa motorboats heron")
poster("block_west", -15.6, 1.5, 12.5, -90, "paste", "gun_crazy hiker montana zoo")

# ---- The edge of the world: a fence, with brush, poles and what stands behind it.
def fence(count, seed):
    """A panel of planks along x, facing +z, that nobody has painted since the war."""
    luck, boxes, long, last = random.Random(seed), [], count * .2, 1.0
    for i in range(count):
        mat = luck.choice([BOARDS] * 5 + [PAINT_OLD, PAINT_GREEN, PAINT_PALE])
        tall, out = 1.74 + luck.uniform(-.06, .08), luck.uniform(0, .008)
        last = out + .002 if abs(out - last) < .0012 else out # Two leaning planks in one plane would flicker.
        boxes.append(b(.192, tall, .024, -long / 2 + .1 + i * .2, 0, last, mat, turn=[0, 0, round(luck.uniform(-.6, .6), 2)]))
    boxes += [b(long, .09, .03, 0, y, .025, BOARDS) for y in (.35, 1.35)] + [hit(long, 1.8, .06, 0, 0, .02)]
    return prop(boxes, merge=True)
for name, count, seed in (("a", 25, 1), ("b", 25, 5), ("c", 22, 9), ("d", 10, 4)): kinds["diner_signs_fence_" + name] = fence(count, seed)
FENCE = [("west_%d" % i, "ab"[i % 2], -19.86, -12.5 + 5 * i, 90) for i in range(6)] + [("north_west", "c", -17.75, -14.86, 0), ("north_a", "a", -4.45, -14.86, 0), ("north_b", "b", .55, -14.86, 0), ("north_c", "d", 4.05, -14.86, 0),
    ("south_west", "c", -17.75, 14.86, 180), ("south_a", "d", -6.4, 14.86, 180), ("south_b", "a", -2.5, 14.86, 180), ("south_c", "b", 2.5, 14.86, 180)]
PROPS += [P("signs_fence_" + id, "diner_signs_fence_" + kind, x, z, yaw) for id, kind, x, z, yaw in FENCE]
kinds["diner_signs_loose_board"] = prop(script="diner/signs_loose_board", merge=False)
PROPS.append(P("signs_loose_board", "diner_signs_loose_board", -5.2, 14.86, 180))
kinds["diner_signs_hoarding"] = prop([b(2.7, 1.7, .05, 0, 2.05, 0, BOARDS)] + [b(2.8, .07, .09, 0, y, .01, PAINT_PALE) for y in (2.0, 3.73)] + [b(.07, 1.75, .09, s * 1.37, 2.03, .01, PAINT_PALE) for s in (-1, 1)]
    + [b(.1, 3.7, .08, s, 0, -.05, BOARDS) for s in (-1, 1)] + [b(.5, .05, .12, s * .7, 3.84, .16, DARK) for s in (-1, 1)] + [tube([(0, 3.77, 0), (0, 3.95, .06), (0, 3.9, .16)], .012, DARK, s * .7) for s in (-1, 1)])
PROPS += [P("signs_hoarding_west", "diner_signs_hoarding", -19.84, 5.0, 90), P("signs_hoarding_south", "diner_signs_hoarding", -.5, 14.84, 180)]
poster("hoarding_west", -19.81, 2.89, 5.0, 90, "peel", "thurston", grow=2.5)
poster("hoarding_south", -.5, 2.89, 14.81, 180, "peel", "season", grow=1.55)
for id, x, z, yaw, names in (("a", -19.8, -8.3, 90, "zombies hippo"), ("b", -19.8, -7.35, 90, "monster heron"), ("c", -19.8, 11.2, 90, "dinosaur stop"), ("d", -3.4, -14.8, 0, "target stop zoo"), ("e", -2.5, -14.8, 0, "stock_cars zoo"),
                             ("f", -18.3, 14.8, 180, "hiker thing montana"), ("g", 3.4, 14.8, 180, "zombies heron stock_cars"), ("h", -19.8, -.4, 90, "gun_crazy target zoo montana")):
    poster("fence_" + id, x, 1.02, z, yaw, "peel", names)
# Poles and their wires along the west side
kinds["diner_signs_pole"] = prop([cyl(.2, 7.5, 0, 0, 0, PAINT_OLD), b(.09, .11, 1.7, .08, 6.7, 0, PAINT_OLD), b(.08, .1, 1.2, .08, 6.2, 0, PAINT_OLD), hit(.24, 2.4, .24, 0, 0, 0), cyl(.34, .62, .3, 5.2, 0, "#6d7476 r0.5 m0.5"), b(.2, .05, .1, .15, 5.5, 0, DARK)]
    + [cyl(.06, .1, .08, 6.81, z, "#6fa89a r0.15") for z in (-.75, -.3, .3, .75)])
PROPS += [P("signs_pole_%d" % i, "diner_signs_pole", -19.62, z) for i, z in enumerate((-10.6, .9, 9.6))]
def sag(z1, z2, side, drop): return [(.08, 6.9 - drop * (1 - (2 * t / 6 - 1) ** 2), z1 + (z2 - z1) * t / 6 + side) for t in range(7)]
kinds["diner_signs_wires"] = prop([tube(sag(a, c, side, drop), .008, INK, sides=3) for a, c, drop in ((-15.5, -10.6, .2), (-10.6, .9, .55), (.9, 9.6, .4), (9.6, 15.5, .2)) for side in (-.75, -.3, .3, .75)])
PROPS.append(P("signs_wires", "diner_signs_wires", -19.62, 0))
# Flats against the sky: a water tower and the tops of trees
NIGHT, NEAR = "#141d29 r1", "#0b1214 r1"
kinds["diner_signs_water_tower"] = prop([
    prism([(-.75, 5.0), (-.62, 4.62), (.62, 4.62), (.75, 5.0), (.75, 5.7), (0, 6.25), (-.75, 5.7)], .02, 0, 0, 0, NIGHT), b(1.62, .05, .03, 0, 5.0, 0, NIGHT), cyl(.05, .05, 0, 6.25, .02, "#ff4a3a r0.3 g2.5"), b(.12, 3.0, .02, 0, 1.7, 0, NIGHT)]
    + [prism([(s * .95 - .03, 1.7), (s * .95 + .03, 1.7), (s * .58 + .03, 4.7), (s * .58 - .03, 4.7)], .02, 0, 0, 0, NIGHT) for s in (-1, 1)] + [b(1.5, .025, .02, 0, y, 0, NIGHT) for y in (2.6, 3.6)])
PROPS.append(P("signs_water_tower", "diner_signs_water_tower", -17.6, 14.885, 180))
def trees(long, seed):
    luck, points, x = random.Random(seed), [(-long / 2, 1.4)], -long / 2
    while x < long / 2 - .3:
        wide, high = luck.uniform(.35, .9), luck.uniform(2.05, 2.75)
        points += [(x, high - .3), (x + wide * .3, high), (x + wide * .6, high - .05), (min(x + wide, long / 2), high - .35)]
        x += wide + .01
    return prop([prism(points + [(long / 2, 1.4)], .012, 0, 0, 0, NEAR)])
kinds["diner_signs_trees_a"], kinds["diner_signs_trees_b"] = trees(7.4, 3), trees(4.4, 8)
PROPS += [P("signs_trees_west_%d" % i, "diner_signs_trees_a", -19.885, z, 90) for i, z in enumerate((-11.2, -3.7, 11.2))] + [P("signs_trees_south", "diner_signs_trees_a", 1.2, 14.885, 180), P("signs_trees_north", "diner_signs_trees_a", -.6, -14.885), P("signs_trees_corner", "diner_signs_trees_b", -17.75, -14.885)]
kinds["diner_signs_brush"] = prop(models=[model("shrub_03", scale=2.0, only=["shrub_03_d"]), model("shrub_03", .1, 0, .75, 70, 2.3, ["shrub_03_c"])])
PROPS += [P("signs_brush_%d" % i, "diner_signs_brush", x, z, yaw) for i, (x, z, yaw) in enumerate(((-19.45, -13.9, 0), (-19.5, -5.2, 0), (-19.5, 7.3, 0), (-16.3, -14.5, 90), (-5.4, -14.45, 90), (-19.4, 13.4, 0), (-6.6, 14.45, 90)))]
plate("speaker_a", "speaker", -19.72, 1.25, -2.9, 90, 1.0)
plate("speaker_b", "speaker", -3.25, 1.05, -9.0, -90, .8, legs=1.05)
plate("exit", "exit", -19.0, 1.35, 14.55, 180, .9, legs=1.35)
plate("lights", "lights", -7.4, 2.2, 14.3, 90, .7)
# Homecoming: a banner on the tower, facing the diner, and pennants over the walk
plate("banner", "banner", 2.77, 2.98, -1.25, 90, 3.3, frame="")
def bunting(long, y1, y2, drop, count):
    at = lambda t: (long * (t - .5), y1 + (y2 - y1) * t - drop * 4 * t * (1 - t))
    boxes = [tube([(*at(t / 10), 0) for t in range(11)], .006, WHITE, sides=3)]
    for i in range(count):
        x, y = at((i + .5) / count)
        boxes.append(prism([(x - .1, y), (x, y - .27), (x + .1, y)], .004, 0, 0, 0, [CHERRY, CREAM, TURQUOISE, BUTTER][i % 4]))
    return prop(boxes)
kinds["diner_signs_bunting_long"], kinds["diner_signs_bunting_short"] = bunting(5.7, 4.1, 3.5, .3, 19), bunting(6.7, 2.98, 2.98, .16, 22)
PROPS += [P("signs_bunting_walk", "diner_signs_bunting_long", 2.75, 4.3, 90), P("signs_bunting_dining", "diner_signs_bunting_short", 8.7, 3.3)]

# ---- The restroom, x 12.5 to 19.85 and z -14.85 to -11.1.
rest = []
def tiled(x1, z1, x2, z2):
    along = x1 != x2; long = abs(x2 - x1) + abs(z2 - z1); x, z = (x1 + x2) / 2, (z1 + z2) / 2
    for t, y, h, mat in ((.02, .1, 1.2, PINK_TILE), (.03, 0, .1, BLACK_TILE), (.034, 1.3, .05, BLACK_TILE)):
        rest.append(b(long if along else t, h, t if along else long, x, y, z, mat))
tiled(12.5, -14.85, 19.85, -14.85); tiled(12.5, -11.1, 19.85, -11.1); tiled(12.5, -14.85, 12.5, -13.55); tiled(12.5, -12.45, 12.5, -11.1); tiled(19.85, -14.85, 19.85, -11.1)
kinds["diner_signs_restroom"] = prop(rest)
PROPS.append(P("signs_restroom", "diner_signs_restroom", 0, 0))
STALL = "#2f9f98 r0.35"
kinds["diner_signs_stall"] = prop([b(.03, 1.66, 1.7, q * .69, .2, 0, STALL, solid=True) for q in (-1, 1)] + [b(.35, 1.66, .03, q * .515, .2, .835, STALL, solid=True) for q in (-1, 1)]
    + [b(.03, .2, .03, q * w, 0, .835, STEEL) for q in (-1, 1) for w in (.36, .67)] + [b(1.4, .04, .04, 0, 1.86, .835, STEEL)], script="diner/signs_stall")
PROPS += [P("signs_stall_a", "diner_signs_stall", 17.72, -14.0), P("signs_stall_b", "diner_signs_stall", 19.14, -14.0, taken=True)]
old = json.loads((ROOT / "data/props/food_court.json").read_text())["props"]
kinds["diner_signs_toilet"] = json.loads(json.dumps(old["food_toilet"]).replace("#f0eee8 r0.15", "#f0a8b8 r0.15"))
kinds["diner_signs_basin"] = json.loads(json.dumps(old["food_basin"]).replace("#f0eee8 r0.15", "#f0a8b8 r0.15"))
PROPS += [P("signs_toilet_a", "diner_signs_toilet", 17.72, -14.52), P("signs_toilet_b", "diner_signs_toilet", 19.14, -14.52), P("signs_basin", "diner_signs_basin", 14.0, -14.6, rep=(2, 1, 1.0, 0))]
kinds["diner_signs_mirror"] = prop([b(2.0, .8, .012, 0, -.4, .006, "#aebcc4 r0.06 m1")] + [b(2.06, .04, .03, 0, y, .015, STEEL, .01) for y in (-.43, .39)] + [b(.04, .82, .03, s * 1.01, -.41, .015, STEEL, .01) for s in (-1, 1)]
    + [b(1.6, .05, .06, 0, .5, .03, STEEL, .01), cyl(.035, 1.5, .75, .47, .05, "#fff4e0 r0.3 g2", turn=[0, 0, 90])], script="diner/signs_mirror")
PROPS.append(P("signs_mirror", "diner_signs_mirror", 14.5, -14.85, y=1.62))
kinds["diner_signs_towel"] = prop([b(.32, .3, .17, 0, -.06, .085, STEEL, .02), b(.27, .02, .13, 0, -.07, .085, INK)], script="diner/signs_towel")
kinds["diner_signs_combs"] = prop([b(.32, .62, .118, 0, -.31, .059, "#f0a8b8 r0.3", .02), b(.2, .07, .03, 0, -.3, .115, INK, .008)], script="diner/signs_combs")
kinds["diner_signs_scale"] = prop([b(.4, .1, .5, 0, 0, .2, CHERRY, .03), b(.34, .012, .36, 0, .1, .26, INK), b(.2, 1.1, .12, 0, .06, .02, CREAM, .04), cyl(.46, .1, 0, 1.34, .05, STEEL, turn=[90, 0, 0]), b(.12, .1, .03, 0, .86, .085, STEEL, .01), hit(.44, 1.6, .3, 0, 0, .05), hit(.42, .1, .5, 0, 0, .2)], script="diner/signs_scale")
PROPS += [P("signs_towel", "diner_signs_towel", 16.0, -14.85, y=1.4), P("signs_combs", "diner_signs_combs", 13.6, -11.1, 180, 1.4), P("signs_scale", "diner_signs_scale", 18.9, -11.24, 180)]
plate("wash", "wash", 14.5, 2.42, -14.85, 0, .6)
clock("restroom", 16.6, 2.3, -11.1, 180, radius=.15)
poster("restroom_a", 15.2, 1.92, -11.1, 180, "tacks", "milk")
poster("restroom_b", 16.6, 1.8, -14.85, 0, "tacks", "lassen heron")
kinds["diner_signs_fern"] = prop([lathe([(0, 0), (.13, 0), (.19, .3), (.2, .32), (.17, .32), (.12, .26), (0, .26)], 0, 0, 0, TURQUOISE, 28), hit(.36, .34, .36, 0, 0, 0)], [model("fern_02", 0, .24, 0, scale=.9, only=["fern_02_a"])])
PROPS += [P("signs_plant_dining", "tall_plant", 11.85, -2.45), P("signs_fern_restroom", "diner_signs_fern", 12.85, -14.5), P("signs_fern_dining", "diner_signs_fern", 11.95, 14.5)]

LIGHTS += [
    glow("signs_glow_comet", -4.0, -.85, 5.4, 1.3, 7, PINK), glow("signs_glow_marquee_west", -3.5, -.85, 2.7, .8, 5, WARM), glow("signs_glow_marquee_south", .2, 2.4, 2.6, 1.0, 5.5, WARM),
    glow("signs_glow_eaves", 4.1, -9.5, 3.3, .7, 5.5, PINK, rep=(1, 3, 0, 5.2)), glow("signs_glow_roof", 3.4, 5.2, 5.2, 1.1, 7, PINK), glow("signs_glow_roof_south", 3.4, 9.2, 5.2, .9, 7, "#ffc36a"),
    glow("signs_glow_north", 0, -4.4, 4.4, .7, 6, "#fff0d8"), glow("signs_glow_cove_west", 5.8, 1.0, 2.85, .5, 4.5, PINK, rep=(1, 3, 0, 5.5)), glow("signs_glow_cove_east", 11.6, 0, 2.85, .5, 4.5, AQUA),
    glow("signs_glow_menu", 11.3, 11.2, 2.7, .6, 4, WARM), glow("signs_glow_mirror", 14.5, -14.2, 2.1, .6, 4, WARM), glow("signs_glow_south", 11.3, 13.9, 2.8, .5, 4, WARM),
]
for i, (x, z, yaw) in enumerate(((-18.6, 5.0, 90), (-.5, 13.8, 180))): LIGHTS.append(glow("signs_glow_hoarding_%d" % i, x, z, 3.5, .5, 3.5, WARM))
VIEWS += [
    view("signs_door", 0, .5, 180, 2), view("signs_front", -.6, 5.5, 262, 12), view("signs_tower", -9.5, 4.5, 300, 12), view("signs_north", 1.0, -8.5, 180, 14), view("signs_awning", 3.4, -1.0, 215, 8),
    view("signs_dining", 6.8, -2.3, 200, 2), view("signs_menu", 9.9, 11.2, 270, 14), view("signs_back", 8.0, 9.5, 180, 4), view("signs_restroom", 12.9, -11.6, 300, -6), view("signs_restroom_south", 13.0, -14.0, 250, -4),
    view("signs_fence", -14.5, 8.0, 100, 6), view("signs_fence_south", -3.5, 11.0, 200, 6), view("signs_loose", -5.2, 13.6, 180, -8), view("signs_east", 4.4, 1.8, 40, 14), view("signs_office", 14.6, -6.0, 330, 2),
]
assert len(hung) >= 20, "Not enough posters"
wprops(apart=True, name="diner_signs", props=kinds)
