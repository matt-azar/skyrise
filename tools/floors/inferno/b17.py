"""B17, the eighth circle, Fraud: the executive offices, ring inside ring, under a ceiling whose gold is only a skin.

Partitions of walnut and reeded glass stand in rings round the shaft, with the same desk behind each stretch and the same
door in each bay of the walls. The gold on the ceiling, the pilasters and the door cases is leaf on lead. It is whole where
the player arrives and comes away toward the east. The floor mirrors the ceiling as if nothing were missing.

tools/inferno/b17_plan.py says where everything stands, b17_art.py paints the plan of what is bare and how it is lit, and
b17_models.py builds the rest. After a change to the plan run both, then build.py. The materials inferno_b17_* are laid by
where a point is in the world and carry the light of the coves and desk lamps themselves; LIGHTS has the rest.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "inferno"))
from floor_kit import *
import b17_plan as plan

LOOK = {"floor": "inferno_b17_floor", "west": "haunted_boards", "ceiling": "inferno_b17_gilt", "wall": "inferno_b17_walnut", "stairs": "marble_black", "rail": "hotel_brass"}
M = "res://art/models/inferno_b17/"
CREAM, OAK = "hospital_plaster", "hospital_oak"


def of(file, *names, at=(0, 0, 0), turn=None):
    made = {"scene": f"{M}{file}.glb", "at": list(at), "only": list(names)}
    if turn:
        made["turn"] = turn
    return made


def solid_rings():
    boxes = []
    for x0, z0, x1, z1 in plan.runs():
        boxes.append(hit(max(x1 - x0, 0) + .3, plan.TOP, max(z1 - z0, 0) + .3, (x0 + x1) / 2, 0, (z0 + z1) / 2))
    for s_ in (-1, 1):
        for x, z in ((plan.RING1[2], plan.RING1[1]), (plan.RING1[2], plan.RING1[3]), (plan.RING2, plan.RING2_Z[0]), (plan.RING2, plan.RING2_Z[1])):
            boxes.append(hit(.66, plan.SOFFIT, .66, s_ * x, 0, z))
    return boxes


def doorways(name):
    """The middle of each doorway of a wall: x, z and which way it faces."""
    a, b_, count = plan.BAYS[name]
    middles = [a + (b_ - a) / count * (k + .5) for k in range(count)]
    f = plan.WALL
    return [[rn(v) for v in {"west": (-18 + f, t, 90), "east": (18 - f, t, -90), "south": (t, 29 - f, 180)}.get(name, (t, 1.3 + f, 0))] for t in middles]


X0, Z0, X1 = plan.OFFICE[0] + .035, plan.OFFICE[1] + .035, plan.OFFICE[2] - .035 # Inside the walls of the small office.
PROPS = {
    "inferno_b17_walls": prop(models=[of("halls", "west", "east", "south", "front", "office", "board")]),
    "inferno_b17_ceiling": prop(models=[of("halls", *[f"ceiling_{k}" for k in plan.CEILINGS], "edge")]),
    "inferno_b17_rings": prop(solid_rings(), [of("halls", "rings_west", "rings_east", "rings_south", "rings_north", "columns")]),
    "inferno_b17_sheets": prop(models=[of("sheets", "hang_west", "hang_east", "hang_south", "fallen_east")]),
    "inferno_b17_desks": prop(script="inferno/b17_desks"),
    "inferno_b17_doors": prop(script="inferno/b17_doors"),
    "inferno_b17_air": prop(script="inferno/b17_air"),
    "inferno_b17_torch": prop([hit(.34, 1.9, .34, 0, 0, 0)], [of("things", "torch")]),
    "inferno_b17_table": prop([hit(5.5, .78, 1.4, 0, 0, 0)], [of("things", "table")]),
    "inferno_b17_chair": prop([hit(.5, .46, .46, 0, 0, 0), hit(.48, .55, .08, 0, .46, -.24)], [of("things", "chair")], seats=[{"at": [0, .505, 0], "size": [.5, .95, .5]}]),
    "inferno_b17_typewriter": prop(script="inferno/b17_typewriter"),
    "inferno_b17_radio": prop([hit(.36, .27, .2, 0, 0, 0)], [model("basement_table_radio")], script="inferno/b17_radio"),
    "inferno_b17_office_ceiling": prop([b(5.1, .06, 4.9, 0, 0, 0, CREAM), b(4.9, .09, .09, 0, -.09, -2.33, CREAM), b(4.9, .09, .09, 0, -.09, 2.33, CREAM), b(.09, .09, 4.7, -2.43, -.09, 0, CREAM), b(.09, .09, 4.7, 2.43, -.09, 0, CREAM), lathe([(0, -.14), (.10, -.12), (.17, -.05), (.18, 0)], 0, 0, .2, "#ffe9c4 r0.5 g1.6", 20), cyl(.38, .02, 0, -.012, .2, "hotel_brass")], merge=True),
    # Boards up to the elbow and a rail for pictures, along the four walls of the small office.
    "inferno_b17_office_boards": prop([q for x0, z0, x1, z1 in ((X0, Z0, X1, Z0), (X0, Z0, X0, 1.14), (X1, Z0, X1, 1.14), (X0, 1.14, -12.36, 1.14), (-11.14, 1.14, X1, 1.14)) for q in
        [b(max(x1 - x0, .03), h, max(z1 - z0, .03), (x0 + x1) / 2, y, (z0 + z1) / 2, m) for h, y, m in ((.92, 0, OAK),)]
        + [b(max(x1 - x0, 0) + .07, .05, max(z1 - z0, 0) + .07, (x0 + x1) / 2, .92, (z0 + z1) / 2, OAK), b(max(x1 - x0, 0) + .05, .14, max(z1 - z0, 0) + .05, (x0 + x1) / 2, 0, (z0 + z1) / 2, OAK), b(max(x1 - x0, 0) + .05, .035, max(z1 - z0, 0) + .05, (x0 + x1) / 2, 2.30, (z0 + z1) / 2, OAK)]], merge=True),
}
typewriter = json.loads((R / "data/props/penthouse_library.json").read_text())["props"]["study_typewriter"]
PROPS["inferno_b17_typewriter"] |= {k: v for k, v in typewriter.items() if k != "script"}

PLACES = [P("b17_walls", "inferno_b17_walls", 0, 0), P("b17_ceiling", "inferno_b17_ceiling", 0, 0), P("b17_rings", "inferno_b17_rings", 0, 0), P("b17_sheets", "inferno_b17_sheets", 0, 0), P("b17_air", "inferno_b17_air", 0, 0)]
groups = {}
for x, z, yaw, group in plan.desks():
    groups.setdefault({"north": "south"}.get(group, group[:5].rstrip("_")), []).append([rn(x), rn(z), yaw])
ODD = ("east", 7) # Somebody worked at this one.
for name, spots in groups.items():
    PLACES.append(P(f"b17_desks_{name}", "inferno_b17_desks", 0, 0, spots=spots, odd=ODD[1] if name == ODD[0] else -1))
AJAR = {"west": [[7, 78]], "south": [[4, 100], [10, 52]], "east": [[3, 100], [6, 64]]}
for name in ("west", "east", "south", "front_w", "front_e", "office"):
    PLACES.append(P(f"b17_doors_{name}", "inferno_b17_doors", 0, 0, spots=doorways(name), ajar=AJAR.get(name, []), real=plan.OFFICE_BAY if name == "office" else -1))
for i, (x, z) in enumerate(((7.42, 19.85), (4.2, 22.45), (-2.9, 2.15), (2.9, 2.15), (-7.42, 12.55))):
    PLACES.append(P(f"b17_torch_{i + 1}", "inferno_b17_torch", x, z))
# What was left on the desk of somebody who worked.
ox, oz, oyaw = groups[ODD[0]][ODD[1]]


def on_odd(id, kind, dx, dz, turn=0, y=.762, **k):
    a = math.radians(oyaw)
    PLACES.append(P(id, kind, ox + dx * math.cos(a) + dz * math.sin(a), oz - dx * math.sin(a) + dz * math.cos(a), oyaw + turn, y, **k))


on_odd("b17_typewriter", "inferno_b17_typewriter", -.08, .02)
# The board room, all lead.
PLACES.append(P("b17_table", "inferno_b17_table", 13, -1.8))
for i in range(5):
    PLACES += [P(f"b17_board_chair_n{i + 1}", "inferno_b17_chair", 10.9 + 1.05 * i, -2.95, 0), P(f"b17_board_chair_s{i + 1}", "inferno_b17_chair", 10.9 + 1.05 * i, -.65, 180)]
PLACES += [P("b17_board_chair_w", "inferno_b17_chair", 9.75, -1.8, 90), P("b17_board_chair_e", "inferno_b17_chair", 16.25, -1.8, -90)]
# The one office where somebody was.
x0, z0, x1, z1 = plan.OFFICE
cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
door_x = doorways("office")[plan.OFFICE_BAY][0]
PLACES += [
    P("b17_office_ceiling", "inferno_b17_office_ceiling", cx, cz, 0, 2.86), P("b17_office_desk", "inferno_b17_desks", 0, 0, spots=[[-13.35, -1.5, 90]], odd=0),
    P("b17_office_rug", "museum_off_rug", -11.9, -1.3), P("b17_office_coats", "lab_front_coats", -14.15, .7), P("b17_office_radiator", "jazz_office_radiator", -12.2, -3.42),
    P("b17_office_shelves", "museum_off_bookcase", -9.85, -1.0, -90), P("b17_office_plant", "lab_front_plant", -14.1, -3.1), P("b17_office_radio", "inferno_b17_radio", -13.15, -.85, 100, .762),
    P("b17_office_boards", "inferno_b17_office_boards", 0, 0), P("b17_office_clock", "museum_off_clock_small", -13.6, -1.35, 80, .762),
    P("b17_office_picture_1", "salon_picture", -12.2, Z0, 0, 1.62, texture="res://art/textures/pent_collection/point_judith.jpg", width=1.0, height=.556), P("b17_office_picture_2", "salon_picture", X0, -1.9, 90, 1.62, texture="res://art/textures/pent_collection/kanazawa_moon.jpg", width=.42, height=.628, crooked=2.5),
    P("b17_office_lamp", "museum_off_desk_lamp", -13.6, -2.1, 60, .762), P("b17_office_armchair", "museum_off_armchair", -10.4, -2.95, -40),
]
WALLS = [wall("b17_hall_west", [-18, 1.3], [-8, 1.3], LOOK["wall"], [gap("office", door_x + 18, .96, 2.17)]),
         wall("b17_office_south", [x0, 1.17], [x1, 1.17], CREAM, [gap("office_in", door_x - x0, .96, 2.17)], thickness=.05, height=2.9),
         *[wall(f"b17_office_{n}", a, c, CREAM, thickness=.06, height=2.9) for n, a, c in (("west", [x0, z0], [x0, 1.17]), ("east", [x1, z0], [x1, 1.17]), ("north", [x0, z0], [x1, z0]))]]
WARM, PALE, GRAY = "#ffe3ae", "#ffeccb", "#dde5ee"
L = lambda name, x, z, y, e, r, c=WARM, **k: Lt(f"b17_{name}", x, z, y, (.3, .3), e, r, c, panel=False, **k)
LIGHTS = [
    *[L(f"west_{i + 1}", -11.9, z, 1.75, 1.25, 6.0) for i, z in enumerate((7.5, 15.0, 22.5))], *[L(f"east_{i + 1}", 11.9, z, 1.75, 1.25, 6.0) for i, z in enumerate((7.5, 15.0, 22.5))],
    L("south_1", -4.0, 26.7, 1.9, 1.2, 6.5), L("south_2", 4.0, 26.7, 1.9, 1.3, 6.5), L("outer_west", -16.0, 14.5, 2.5, 1.0, 9), L("outer_east", 16.2, 17.5, 2.5, 1.9, 13),
    L("elevator", 0, 4.4, 3.0, 1.5, 7.5, PALE), L("arrive", -7.6, 11.6, 2.9, 1.3, 7, PALE), L("down", 6.7, 21.4, 3.1, 10.0, 9.5, PALE),
    L("board", 13, -2.4, 3.1, 2.4, 9, GRAY), L("office", cx + .4, cz + .2, 2.35, .75, 5.5, "#ffc98c"), L("corner", -13.2, 4.0, 3.0, 1.2, 8),
]
LIGHTS += [Lt(f"b17_fill_{i + 1}", x, z, y, (.1, .1), e, r, PALE, panel=False) for i, (x, z, y, e, r) in enumerate(((9.4, 8.0, 3.0, 0.8, 6.5), (-8.8, 19.4, 3.0, 0.9, 6.5), (-15.6, 24.6, 2.8, 0.8, 6), (15.6, 5.6, 2.8, 0.7, 6), (-13.0, -2.6, 2.8, 0.6, 6),))] # Weak ones between the lamps, so that no corner is black.
VIEWS = [("arrive", (-5.85, 11.2), -128, 6), ("arrive_west", (-6.4, 10.95), 90, 2), ("west", (-9.3, 9.6), 176, 4), ("between", (-11.9, 4.2), 182, 3), ("desk", (-12.2, 14.2), -62, -20), ("outer_west", (-16.4, 3.4), 178, 4),
         ("south", (-6.0, 24.2), -88, 6), ("south_doors", (-9.6, 28.0), -80, 4), ("under", (8.6, 14.0), -120, 38), ("east", (8.7, 6.4), 186, 6), ("outer_east", (16.9, 27.6), 8, 8), ("down", (8.9, 14.0), 157, 0), ("odd", (15.9, 9.7), 48, -26),
         ("board", (13, 3.4), 0, 2), ("office", (-10.9, .75), 40, -8), ("office_door", (-10.4, 4.0), 28, 0), ("elevator", (0, 7.3), 0, 6), ("stairs", (-5.85, 14.6), -100, -4, 3.3), ("above", (-7.6, 15.0), -90, -26, 6.67), ("lead_door", (15.0, 11.6), -120, 0)]
