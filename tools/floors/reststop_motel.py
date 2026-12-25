"""The motel's doors, furniture, walls and trim, for tools/floors/reststop.py.

The models are made by tools/reststop/models/doors.py, rooms.py and office.py. The boxes here are
only what the player bumps into, and the trim that is cut to each room.
"""
from floor_kit import *

S = "reststop/"
PLASTER, BLOCK, PANELING, STUCCO, TILE = "reststop_plaster", "reststop_block", "reststop_paneling", "reststop_stucco", "reststop_tile"
PAINT = "#d9dfdc r0.45"
WALNUT = "#5d3a22 r0.45"
COVE = "#2c3a39 r0.55"
SILVER = "#b4bcbd r0.35 m1"


def M(name, *only, **k):
    o = {"scene": f"res://art/models/reststop_{name}/{name}.glb", "at": [0, 0, 0], **k}
    return {**o, "only": list(only)} if only else o


def thing(name, *hits, only=(), script=None, **k):
    return prop(list(hits), models=[M(name, *only)], script=script and S + script, **k)


bed_hits = [hit(1.5, .28, 2.0, 0, 0, 0), hit(1.52, .24, 2.02, 0, .28, 0), hit(1.7, 1.05, .06, 0, 0, -1.03)]
props = {
    "reststop_false_front": thing("front", only=["front", "pane"], script="false_front"),
    "reststop_room_door": prop([], script=S + "room_door"),
    "reststop_glass_door": prop([], script=S + "room_door"),
    "reststop_inner_door": prop([], script=S + "inner_door"),
    "reststop_staff_door": thing("staff_door", hit(.95, 2.1, .05, 0, 0, 0), script="staff_door"),
    "reststop_doormat": thing("mat"),
    "reststop_wall_lamp": thing("wall_lamp"),
    "reststop_outlet": thing("fittings", only=["outlet"]),
    "reststop_wall_vent": thing("fittings", only=["vent"]),
    "reststop_bed": thing("bed", *bed_hits, script="bed"),
    "reststop_bed_slept": thing("bed_slept", *bed_hits, script="bed"),
    "reststop_nightstand": thing("stand", hit(.46, .3, .38, 0, 0, 0), hit(.46, .2, .36, 0, .3, -.01), hit(.5, .035, .42, 0, .5, 0), only=["stand"], script="nightstand"),
    "reststop_lamp": thing("lamp", only=["lamp"], script="lamp"),
    "reststop_dresser": thing("dresser", hit(1.16, .62, .46, 0, 0, 0)),
    "reststop_tv": thing("tv", hit(.66, .46, .40, 0, .02, 0), only=["case"], script="tv"),
    "reststop_chair": thing("chair", hit(.5, .1, .48, 0, .36, .02), seats=[{"at": [0, .46, .02], "size": [.52, .9, .52]}]),
    "reststop_side_table": thing("table", hit(.5, .03, .5, 0, .5, 0)),
    "reststop_air": thing("air", hit(1.0, .5, .2, 0, .06, 0), script="air"),
    "reststop_shower": prop([hit(1.62, .06, .74, 0, 0, 0), *[hit(1.62, .5, .07, 0, 0, z) for z in (.335, -.335)], *[hit(.08, .5, .74, x, 0, 0) for x in (-.77, .77)],
                             b(1.62, 1.6, .012, 0, .45, -.374, "tile_teal")], models=[M("bath", "tub", "fittings")], script=S + "shower"),
    "reststop_mirror": thing("mirror"),
    "reststop_picture": thing("picture"),
    # The office
    "reststop_desk": thing("desk", hit(3.2, 1.0, .6, 0, 0, 0)),
    "reststop_register": thing("register", script="register"),
    "reststop_key_board": thing("key_board", script="key_board"),
    "reststop_switches": thing("switches", only=["panel"], script="switches"),
    "reststop_pigeonholes": thing("pigeonholes"),
    "reststop_sofa": thing("sofa", hit(1.7, .22, .75, 0, .16, 0), *[hit(.12, .5, .74, x, .1, 0) for x in (-.83, .83)], seats=[{"at": [x, .46, .05], "size": [.72, .9, .7]} for x in (-.37, .37)]),
    "reststop_plant": thing("plant", hit(.36, .3, .36, 0, 0, 0)),
}

walls, placed = [], []


def add(name, made, at=(0, 0), yaw=0, storey=0):
    """A prop of its own for one place, such as the baseboards of one room."""
    props["reststop_" + name] = made
    placed.extend(on(storey, P(name, "reststop_" + name, *at, yaw)))


# --- Linings: walls have one material on both sides, so a room that differs from its neighbor has its own face

def lining(name, start, end, material, openings=(), height=None, storey=0):
    walls.extend(on(storey, wall("lining_" + name, start, end, material, [gap(f"lining_{name}{i}", at, w, h) if not sill else {**gap(f"lining_{name}{i}", at, w, h), "sill": sill} for i, (at, w, h, sill) in enumerate(openings)], thickness=.02, height=height)))


SOUTH, DOOR = 1.2, (.97, 2.12, 0)
lining("101", [-16.09, SOUTH], [-11.51, SOUTH], PLASTER, [(1.79, 1.5, 1.2, .9), (3.79, *DOOR)], 2.7)
lining("101_west", [-16.1, -3.49], [-16.1, 1.19], PLASTER, height=2.7)
lining("bath101_west", [-16.1, -6.09], [-16.1, -3.71], PLASTER, height=2.6)
lining("bath101_north", [-16.09, -6.1], [-11.51, -6.1], PLASTER, height=2.6)
lining("laundry", [-7.29, SOUTH], [-2.31, SOUTH], BLOCK, [(.69, *DOOR), (2.89, 2.8, 1.75, .75)], 3.0)
lining("office", [2.31, SOUTH], [8.89, SOUTH], PANELING, [(1.09, *DOOR), (3.89, 2.4, 1.35, .9)], 2.8)
lining("office_east", [8.9, -4.89], [8.9, 1.19], PANELING, height=2.8)
lining("store", [9.11, 2.9], [19.89, 2.9], BLOCK, [(1.04, 1.6, 2.35, .3), (2.49, 1.0, 2.12, 0), (4.89, 3.4, 2.35, .3), (8.69, 3.6, 2.35, .3)], 3.2)
lining("store_north", [9.11, -6.1], [19.89, -6.1], BLOCK, height=3.2)
lining("201", [-19.89, SOUTH], [-15.51, SOUTH], PLASTER, [(1.59, 1.5, 1.2, .9), (3.59, *DOOR)], 2.7, 1)
lining("202", [-15.29, SOUTH], [-10.91, SOUTH], PLASTER, [(.79, *DOOR), (2.79, 1.5, 1.2, .9)], 2.7, 1)


# --- Trim, one prop to a room

def around(rect, gaps, pieces):
    """Boxes along the four walls of a room. `gaps` are (side, from, to) in plan. A piece is (height, depth, y, material, radius)."""
    x1, z1, x2, z2 = rect
    made = []
    for side, low, high in (("n", x1, x2), ("s", x1, x2), ("w", z1, z2), ("e", z1, z2)):
        cuts = sorted((a, c) for s, a, c in gaps if s == side)
        at = low
        for a, c in cuts + [(high, high)]:
            if a - at > .02:
                for tall, deep, y, material, r in pieces:
                    middle, long = (at + a) / 2, a - at
                    x, z = {"n": (middle, z1 + deep / 2), "s": (middle, z2 - deep / 2), "w": (x1 + deep / 2, middle), "e": (x2 - deep / 2, middle)}[side]
                    size = (long, deep) if side in "ns" else (deep, long)
                    made.append(b(size[0], tall, size[1], x, y, z, material, r=r))
            at = c
    return made


def trim(name, rect, gaps, pieces, storey=0):
    x, z = (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2
    boxes = around([rect[0] - x, rect[1] - z, rect[2] - x, rect[3] - z], [(s, a - (x if s in "ns" else z), c - (x if s in "ns" else z)) for s, a, c in gaps], pieces)
    add(name, prop(boxes, merge=True), (x, z), storey=storey)


BASE = [(.092, .014, 0, PAINT, .004), (.020, .024, 0, PAINT, .007)]
WOOD_BASE = [(.092, .014, 0, WALNUT, .004), (.020, .024, 0, WALNUT, .007), (.045, .020, 2.755, WALNUT, .006)]
RUBBER = [(.10, .005, 0, COVE, .002), (.012, .014, 0, COVE, .005)]
WAINSCOT = [(1.20, .009, 0, TILE, None), (.016, .014, 1.20, "#2f8f8a r0.2", .005)]
way = lambda middle, wide: (middle - wide / 2 - .058, middle + wide / 2 + .058)

trim("base_101", (-16.09, -3.5, -11.5, 1.19), [("n", *way(-12.2, .8)), ("s", *way(-12.3, .97)), ("s", -14.80, -13.80)], BASE)
trim("tiles_101", (-16.09, -6.09, -11.5, -3.7), [("s", *way(-12.2, .8))], WAINSCOT)
trim("base_201", (-19.9, -3.5, -15.5, 1.19), [("n", *way(-16.1, .8)), ("s", *way(-16.3, .97)), ("s", -18.80, -17.80), ("e", *way(-.35, .85))], BASE, 1)
trim("tiles_201", (-19.9, -6.1, -15.5, -3.7), [("s", *way(-16.1, .8))], WAINSCOT, 1)
trim("base_202", (-15.3, -3.5, -10.9, 1.19), [("n", *way(-14.5, .8)), ("s", *way(-14.5, .97)), ("s", -13.0, -12.0), ("w", *way(-.35, .85))], BASE, 1)
trim("tiles_202", (-15.3, -6.1, -10.9, -3.7), [("s", *way(-14.5, .8))], WAINSCOT, 1)
trim("base_office", (2.3, -4.9, 8.89, 1.19), [("s", *way(3.4, .97))], WOOD_BASE)
trim("base_laundry", (-7.3, -4.9, -2.3, 1.19), [("s", *way(-6.6, .97))], RUBBER)
trim("base_store", (9.1, -6.09, 19.9, 2.89), [("s", *way(11.6, 1.0)), ("n", 9.80, 10.80)], RUBBER)

# A painted foot along the outside, with its bead.
FOOT = [(.30, .010, 0, "#3f6b69 r0.6", None), (.022, .018, .30, "#335957 r0.6", .006)]
ENDS = [("s", -20, 9), ("w", 1.4, 1.5), ("e", 1.4, 1.5)]
trim("foot_motel", (-20, 1.4, 9, 1.5), [("n", -19.4, -16.8), ("n", *way(-12.3, .97)), ("n", -10.98, -9.92), ("n", *way(-6.6, .97)), ("n", -.68, .68), ("n", *way(3.4, .97)), *ENDS], FOOT)
trim("foot_balcony", (-20, 1.4, 9, 1.5), [("n", *way(-16.3, .97)), ("n", *way(-14.5, .97)), *[("n", x - 1.48, x - .42) for x in (-8.4, -4.4, 4.4, 7.2)], ("n", -.68, .68), *ENDS], FOOT, 1)


def casing(w, h, paint=PAINT, sill=True, inside=.11):
    """What frames a window, from the middle of its wall and the bottom of its opening. Outside is +Z."""
    made = []
    for face, way_, wide, deep in ((.1, 1, .065, .024), (-inside, -1, .062, .015)):
        z = face + way_ * deep / 2
        made += [b(wide, h, deep, s * (w + wide) / 2, 0, z, paint, r=.005) for s in (-1, 1)]
        made.append(b(w + 2 * wide, wide, deep, 0, h, z, paint, r=.005))
        made += [b(.012, h + .012, .009, s * (w / 2 + wide - .006), 0, z + way_ * deep / 2, paint, r=.003) for s in (-1, 1)] + [b(w + 2 * wide, .012, .009, 0, h + wide - .012, z + way_ * deep / 2, paint, r=.003)]
        if sill:
            made.append(b(w + 2 * wide + .05, .030, deep + .040, 0, -.030, face + way_ * (deep + .040) / 2, paint, r=.007))
            made.append(b(w + 2 * wide - .01, .055, deep - .003, 0, -.085, face + way_ * (deep - .003) / 2, paint, r=.004))
        else:
            made.append(b(w + 2 * wide, wide, deep, 0, -wide, z, paint, r=.005))
    return prop(made, merge=True)


for name, w, h in (("room", 1.5, 1.2), ("laundry", 2.8, 1.75), ("office", 2.4, 1.35)):
    props["reststop_casing_" + name] = casing(w, h)
for name, w in (("1", 1.6), ("2", 3.4), ("3", 3.6)):
    props["reststop_casing_store" + name] = casing(w, 2.35, SILVER, sill=False)
placed += [P("casing_101", "reststop_casing_room", -14.3, 1.3, y=.9), P("casing_laundry", "reststop_casing_laundry", -4.4, 1.3, y=.75), P("casing_office", "reststop_casing_office", 6.2, 1.3, y=.9),
           *[P("casing_store" + n, "reststop_casing_store" + n, x, 3.0, y=.3) for n, x in (("1", 10.15), ("2", 14.0), ("3", 17.8))]]
placed += on(1, P("casing_201", "reststop_casing_room", -18.3, 1.3, y=.9), P("casing_202", "reststop_casing_room", -12.5, 1.3, y=.9))

# --- The doors inside, outlets and vents
placed += [P("inner_bath101", "reststop_inner_door", -12.2, -3.6, width=.8, height=2.05)]
placed += on(1, P("inner_bath201", "reststop_inner_door", -16.1, -3.6, width=.8, height=2.05), P("inner_bath202", "reststop_inner_door", -14.5, -3.6, width=.8, height=2.05), P("inner_between", "reststop_inner_door", -15.4, -.35, -90, width=.85, height=2.05, bolted=True))
placed += [P("outlet_101", "reststop_outlet", -13.25, -3.5, y=.36), P("outlet_101b", "reststop_outlet", -11.5, -.55, -90, y=.36), P("outlet_office", "reststop_outlet", 7.5, -4.9, y=.36), P("outlet_office_b", "reststop_outlet", 8.89, .55, -90, y=.36), P("outlet_laundry", "reststop_outlet", -2.3, -1.0, -90, y=.40),
           P("vent_101", "reststop_wall_vent", -12.3, -6.3, 180, y=2.35), P("vent_breezeway", "reststop_wall_vent", -16.3, -4.9, -90, y=2.35), P("vent_laundry", "reststop_wall_vent", -4.35, -6.3, 180, y=2.35)]
placed += on(1, P("outlet_201", "reststop_outlet", -16.95, -3.5, y=.36), P("outlet_202", "reststop_outlet", -13.9, -3.5, y=.36), P("outlet_202b", "reststop_outlet", -10.9, -.6, -90, y=.36))
