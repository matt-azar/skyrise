"""B15, Heresy: the hall of files. Drawers and iron doors from floor to ceiling, and fire inside the walls.

tools/inferno/b15_models.py builds the walls, the ceilings, the floor and the furniture, and works out where the light
of the fires falls. The lamps here only light what stands among them: the stairs, the rails, tables and chairs.
"""
from floor_kit import *

LOOK = {"floor": "inferno_iron", "west": "inferno_iron", "east": "inferno_iron", "ceiling": "inferno_iron", "wall": "inferno_iron", "stairs": "marble_black", "rail": "vault_bronze"}
M = "res://art/models/inferno_b15/"
WOOD, IRON, BRASS = "inferno_walnut_dark", "inferno_iron", "inferno_b13_brass"


def of(file, *names, at=(0, 0, 0), turn=None):
    made = {"scene": f"{M}{file}.glb", "at": list(at), "only": list(names)}
    if turn:
        made["turn"] = turn
    return made


SIDES = [f"{side}_{part}" for side in ("west", "east") for part in "abc"] + ["west_wall_n", "west_wall_s", "east_wall_n", "east_wall_s", "south", "front", "west_room", "east_room"]
GROUNDS = ["west", "east", "north", "south", "west_room", "east_room"]
ladder = []
for x in (-.21, .21):
    ladder += [b(.036, 2.74, .07, x, .02, .44, WOOD, turn=[-8.5, 0, 0], solid=False), cyl(.09, .026, x, .032, .642, IRON, turn=[0, 0, 90]),
               {"size": [.42, 2.63, .55], "at": [0, 0, 0], "material": BRASS, "radius": .009, "solid": False, "shape": "tube", "points": [[x, 2.55, .275], [x, 2.63, .25], [x, 2.6, .226]], "sides": 8}]
for i in range(9):
    ladder += [b(.4, .026, .09, 0, .24 + .27 * i, .6044 - .04 * i, WOOD, solid=False), b(.36, .006, .03, 0, .266 + .27 * i, .6344 - .04 * i, BRASS, solid=False)]
LONG = 4.5 # The rail of a ladder.
rail_ = [cyl(.026, LONG, 0, 2.6 - LONG / 2, .245, BRASS, turn=[0, 0, 90])]
for i in range(5):
    rail_ += [b(.018, .03, .15, -2.25 + 1.125 * i, 2.585, .17, BRASS, solid=False)]
PROPS = {
    "inferno_b15_walls": prop(models=[of("walls", *SIDES)]),
    "inferno_b15_grounds": prop(models=[of("walls", *[f"{what}_{name}" for name in GROUNDS for what in ("floor", "ceiling")])]),
    "inferno_b15_fires": prop(script="inferno/b15_files"),
    "inferno_b15_drawers": prop(script="inferno/b15_drawers"),
    "inferno_b15_ladder_body": {"merge": True, "boxes": ladder},
    "inferno_b15_ladder": prop(rail_, script="inferno/b15_ladder"),
    "inferno_b15_table": prop([hit(3.6, .8, 1.3, 0, 0, 0)], [of("things", "table")]),
    "inferno_b15_chair": prop([hit(.46, .45, .46, 0, 0, 0), hit(.46, .5, .08, 0, .45, -.27)], [{"scene": "res://art/models/inferno_b13/things.glb", "at": [0, 0, 0], "only": ["chair_red"]}], seats=[{"at": [0, .49, .02], "yaw": 180, "size": [.46, .12, .44]}]),
    "inferno_b15_catalog": prop([hit(2.4, 1.2, .92, 0, 0, 0)], [of("things", "catalog")]),
    "inferno_b15_bier": prop([hit(2.2, .92, .78, 0, 0, 0)], [of("things", "bier")]),
}
PLACES = [P("b15_walls", "inferno_b15_walls", 0, 0), P("b15_grounds", "inferno_b15_grounds", 0, 0), P("b15_fires", "inferno_b15_fires", 0, 0), P("b15_drawers", "inferno_b15_drawers", 0, 0),
          P("b15_ladder_1", "inferno_b15_ladder", -13.7, 5.0, reach=1.95, start=.9), P("b15_ladder_2", "inferno_b15_ladder", -13.7, 12.4, reach=1.95, start=-.4), P("b15_ladder_3", "inferno_b15_ladder", 13.7, 16.1, reach=1.95, start=1.0),
          P("b15_table_1", "inferno_b15_table", -5.8, 26.4), P("b15_table_2", "inferno_b15_table", 5.8, 26.4),
          P("b15_catalog_1", "inferno_b15_catalog", -13.6, 26.0), P("b15_catalog_2", "inferno_b15_catalog", 13.4, 26.0),
          P("b15_bier_1", "inferno_b15_bier", -12.6, -1.2, 78), P("b15_bier_2", "inferno_b15_bier", 12.4, -.9, 98), P("b15_bier_3", "inferno_b15_bier", 9.7, 24.9, 84)]
for i, (x, z, yaw) in enumerate(((-6.9, 24.95, 4), (-5.6, 24.8, -12), (-4.6, 24.95, 0), (-6.6, 27.05, 180), (-4.9, 27.2, 164), (4.7, 24.95, -3), (6.1, 24.75, 20), (6.9, 24.95, 0), (5.1, 27.05, 180), (6.5, 27.25, 197))):
    PLACES.append(P(f"b15_chair_{i + 1}", "inferno_b15_chair", x, z + .4, yaw))
for i, (kind, x, z, yaw) in enumerate((("jazz_office_ledgers", -6.6, 25.7, 12), ("vault_paper_stack", -4.7, 25.6, -20), ("desk_papers", -5.3, 26.35, 175), ("study_inkstand", 5.2, 25.7, 0), ("vault_paper_stack", 6.7, 26.3, 40), ("desk_papers", 5.2, 26.4, 190), ("jazz_office_ledgers", 6.9, 25.7, -8))):
    PLACES.append(P(f"b15_left_{i + 1}", kind, x, z + .4, yaw, .792))
RED, ORANGE = "#ff5a22", "#ff7a34"
LIGHTS = [
    Lt("b15_down", 5.0, 24.9, 3.9, e=2.8, r=8, c=ORANGE, panel=False), Lt("b15_arrive", -9.6, 5.6, 3.6, e=1.6, r=7.5, c=RED, panel=False), Lt("b15_elevator", 0, 4.4, 3.4, e=1.4, r=7.5, c=RED, panel=False),
    *[Lt(f"b15_{name}", x, z, 1.3, e=e, r=r, c=RED, panel=False) for name, x, z, e, r in (
        ("south_west", -9.0, 27.3, 2.4, 8), ("south_east", 9.0, 27.3, 2.4, 8), ("aisle_west", -16.7, 17.4, 1.8, 6), ("aisle_east_1", 16.7, 6.6, 1.8, 6), ("aisle_east_2", 16.7, 13.8, 1.8, 6), ("aisle_east_3", 16.7, 21.1, 1.8, 6),
        ("room_west", -12.8, -3.5, 2.2, 7), ("room_east", 12.8, -3.5, 2.2, 7))]]
LIGHTS += [Lt(f"b15_fill_{i + 1}", x, z, y, (.1, .1), e, r, ORANGE, panel=False) for i, (x, z, y, e, r) in enumerate(((-9.4, 14.0, 3.7, 1.9, 8), (9.4, 13.0, 3.7, 2.0, 8.5), (9.4, 5.6, 3.7, 1.9, 8), (-9.6, 20.6, 3.7, 1.6, 7), (-15.6, 8.0, 3.4, 1.4, 6.5),))] # Weak ones between the lamps, so that no corner is black.
VIEWS = [("arrive", (-5.85, 11.5), 20, 2), ("gallery", (-9.2, 5.0), 175, -2), ("aisle_1", (-9.4, 9.9), 88, 2), ("aisle_2", (-10.4, 13.9), 100, 2), ("ladder", (-10.6, 6.3), 72, 6), ("south", (-9.8, 23.9), -118, 0), ("tombs", (0, 23.4), 180, 2),
         ("tomb", (-1.2, 26.4), 212, -4), ("east", (9.3, 23.6), 12, 2), ("room", (-11.0, 1.6), 20, 0), ("shut", (-13.4, 9.9), 40, 0), ("wall", (-16.4, 13.4), 100, 0), *[(f"drawer_{i + 1}", at, yaw, pitch, eye, {"tell": ["inferno_b15_drawers", "slide", i], "wait": 1.5}) for i, at, yaw, pitch, eye in ((0, (-13.4, 5.75), -20, -20, 3.0), (1, (-15.425, 9.5), 0, -58, 1.62), (3, (-13.125, 17.8), 180, -58, 1.62), (7, (.82, 27.65), 180, -58, 1.62), (8, (-6.84, 27.6), 180, -55, 1.62), (9, (-3.345, 2.5), 0, -58, 1.62))], ("table", (-6.9, 24.3), -145, -24), ("front", (-3.4, 5.4), 0, 2)]
