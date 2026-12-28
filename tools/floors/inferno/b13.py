"""B13, Greed: the casino and its strongroom, under coins that have drifted like sand.

The halls, the wheel and the furniture are built by tools/inferno/b13_models.py and the drifts by b13_drifts.py;
b13_shape.py says how deep they lie, so whatever stands in them is set down by `lie()`. The lamps in LIGHTS are also
listed in game/props/inferno/b13_glint.gdshaderinc, which makes gold glitter from them.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "inferno"))
from floor_kit import *
import b13_shape as shape

LOOK = {"floor": "inferno_b13_floor", "west": "inferno_steel", "ceiling": "inferno_walnut", "wall": "inferno_walnut", "stairs": "marble_black", "rail": "hotel_brass"}
M = "res://art/models/inferno_b13/"


def of(file, *names, at=(0, 0, 0), turn=None, scale=None):
    made = {"scene": f"{M}{file}.glb", "at": list(at), "only": list(names)}
    if turn:
        made["turn"] = turn
    if scale:
        made["scale"] = scale
    return made


def deep(x, z):
    return float(shape.deep(x, z))


HALLS = ["west", "east", "south", "front", "card_room"]
CEILINGS = ["ceiling_west", "ceiling_east", "ceiling_north", "ceiling_south", "ceiling_card_room"]
DRIFTS = ["vault", "north_west", "west", "south_west", "south", "south_east", "east", "north_east", "north", "card_room"]
SEAT = [{"at": [0, .49, .02], "yaw": 180, "size": [.46, .12, .44]}]
PROPS = {
    "inferno_b13_halls": prop(models=[of("halls", *HALLS)]),
    "inferno_b13_ceilings": prop(models=[of("halls", *CEILINGS)]),
    "inferno_b13_column": prop([hit(.66, 4.6, .66, 0, 0, 0)], [of("halls", "column")]),
    "inferno_b13_vault": prop([hit(4.1, 4.6, .57, -15.95, 0, 1.335), hit(4.1, 4.6, .57, -10.05, 0, 1.335), hit(1.9, .5, .57, -13, 4.1, 1.335), # The front, in level coordinates.
                              hit(.8, 3.9, 3.9, -16.0, 0, 3.75), hit(9.8, 4, .1, -13, 0, -4.9), hit(.1, 4, 6, -17.9, 0, -2), hit(.1, 4, 6, -8.1, 0, -2),
                              {**hit(1.7, .06, .5, -13, .055, 1.86), "turn": [16, 0, 0]}, {**hit(1.7, .06, .4, -13, .06, .95), "turn": [-20, 0, 0]}, hit(1.7, .15, .72, -13, 0, 1.40)],
                             [of("vault", "front", "door", "room")]),
    "inferno_b13_drifts": prop(models=[of("drifts", *DRIFTS)], script="inferno/b13_drifts"),
    "inferno_b13_wheel": prop(models=[of("wheel", "still")], script="inferno/b13_wheel"),
    "inferno_b13_roulette": prop([hit(2.9, .92, 1.35, 0, 0, 0)], [of("things", "roulette"), of("things", "chips", at=(-.3, .84, .42)), of("things", "chips", at=(.35, .84, -.45), turn=[0, 130, 0])]),
    "inferno_b13_cards": prop([hit(1.2, .8, 1.2, 0, 0, 0)], [of("things", "cards"), of("things", "chips", at=(-.3, .79, .2)), of("things", "chips", at=(.32, .79, .1), turn=[0, 200, 0])]),
    "inferno_b13_lamp_long": prop(models=[of("things", "lamp_long")]),
    "inferno_b13_lamp": prop(models=[of("things", "lamp")]),
    "inferno_b13_slot": prop([hit(.5, 1.5, .44, 0, 0, 0)], [of("things", "slot")], script="inferno/b13_slot"),
    "inferno_b13_cage": prop([hit(2.4, 3.3, .7, 0, 0, 0)], [of("things", "cage")]),
    "inferno_b13_chair": prop([hit(.46, .45, .46, 0, 0, 0), hit(.46, .5, .08, 0, .45, -.27)], [of("things", "chair")], seats=SEAT),
    "inferno_b13_chair_sunk": prop([hit(.46, .45, .46, 0, 0, 0)], [of("things", "chair")]),
    "inferno_b13_chair_fallen": prop([hit(.5, .45, .9, 0, 0, 0)], [of("things", "chair", at=(0, .26, -.45), turn=[90, 0, 0])]),
    "inferno_b13_chair_side": prop([hit(.9, .45, .5, 0, 0, 0)], [of("things", "chair", at=(-.46, .25, 0), turn=[0, 0, -90])]),
    "inferno_b13_bullion": prop([hit(.92, .56, .92, 0, 0, 0)], [of("things", "bullion")]),
    "inferno_b13_chute": prop(models=[of("things", "chute")]),
}
PLACES = [P("b13_halls", "inferno_b13_halls", 0, 0), P("b13_ceilings", "inferno_b13_ceilings", 0, 0), P("b13_vault", "inferno_b13_vault", 0, 0),
          P("b13_drifts", "inferno_b13_drifts", 0, 0), P("b13_wheel", "inferno_b13_wheel", 17, 13.7, -90, .5), P("b13_chute", "inferno_b13_chute", -16.17, 23.77, y=4.69)]
for side in (-1, 1):
    for i, z in enumerate((7.8, 20.0, 26.2)):
        PLACES.append(P(f"b13_column_{'we'[side > 0]}{i + 1}", "inferno_b13_column", side * 12.5 if i != 2 or side < 0 else 12.2, z))
# Tables under their lamps.
for name, x, z, yaw in (("west_1", -14, 11, 90), ("west_2", -14, 17, 90), ("east_1", 11.5, 11, 90), ("east_2", 11.5, 17.4, -90)):
    PLACES += [P(f"b13_table_{name}", "inferno_b13_roulette", x, z, yaw), P(f"b13_lamp_{name}", "inferno_b13_lamp_long", x, z, yaw, 2.0)]
sit = 0


def lie(kind, x, z, yaw=0, sunk=0.0):
    """Sets something down on the coins, or `sunk` into them."""
    global sit
    sit += 1
    PLACES.append(P(f"b13_{kind.split('_', 2)[-1]}_{sit}", kind, x, z, yaw, max(0, deep(x, z) - sunk)))


for x, z, yaw in ((-12.85, 10.3, -84), (-12.85, 11.6, -100), (-12.9, 16.4, -88), (-15.2, 10.6, 92), (12.65, 10.4, 95), (10.3, 11.5, 80 - 170), (12.7, 17.9, 88)):
    lie("inferno_b13_chair", x, z, yaw)
PLACES[-2]["yaw"] = 90 # On the west of its table, facing east.
for x, z, yaw, sunk in ((-14.9, 21.6, 30, .55), (15.2, 23.0, 200, .7), (-15.6, 14.0, 70, .3), (14.8, 20.6, 140, .5), (12.4, -2.6, 40, .8)):
    lie("inferno_b13_chair_sunk", x, z, yaw, sunk)
lie("inferno_b13_chair_fallen", -10.9, 20.4, 60)
lie("inferno_b13_chair_side", 11.2, 21.2, 25)
lie("inferno_b13_cards", 14.4, 24.6, 20, .55)
lie("inferno_b13_cards", -13.4, 22.6, 0, .35)
lie("inferno_b13_cards", 11.6, .2, 0, .1)
PLACES += [P("b13_lamp_south_east", "inferno_b13_lamp", 14.0, 24.2, 0, 2.05), P("b13_lamp_south_west", "inferno_b13_lamp", -13.4, 22.6, 0, 2.05), P("b13_lamp_card_room", "inferno_b13_lamp", 11.6, .2, 0, 2.05)]
# Slot machines along the west wall. The farther south, the deeper they are buried.
for i in range(8):
    PLACES.append(P(f"b13_slot_{i + 1}", "inferno_b13_slot", -17.45, 6.4 + .74 * i, 90))
for i in range(7):
    PLACES.append(P(f"b13_cage_{i + 1}", "inferno_b13_cage", -7.2 + 2.4 * i, 27.25, 180))
for i, (x, z, yaw) in enumerate(((-15.2, -2.0, 8), (-10.9, -1.6, -5), (-10.8, -.3, 3), (-15.3, -.7, 0))):
    PLACES.append(P(f"b13_bullion_{i + 1}", "inferno_b13_bullion", x, z, yaw))
WALLS = [wall("b13_cage_west", [-8.5, 26.9], [-8.5, 29], "inferno_walnut", height=3.34, thickness=.14), wall("b13_cage_east", [8.5, 26.9], [8.5, 29], "inferno_walnut", height=3.34, thickness=.14)]
WARM, GOLD = "#ffe0b4", "#ffc478"
LIGHTS = [
    *[Lt(f"b13_{name}", x, z, 2.5, e=3.2, r=6.5, c=WARM, panel=False, spot=66) for name, x, z in (("table_w1", -14, 11), ("table_w2", -14, 17), ("table_e1", 11.5, 11), ("table_e2", 11.5, 17.4), ("south_east", 14.0, 24.2), ("south_west", -13.4, 22.6))],
    Lt("b13_strongroom", -13, -1.6, 3.6, e=3.4, r=10, c=GOLD, panel=False), Lt("b13_cage_1", -4, 27.9, 3.4, e=2.4, r=7.5, c=GOLD, panel=False), Lt("b13_cage_2", 4, 27.9, 3.4, e=2.4, r=7.5, c=GOLD, panel=False),
    Lt("b13_wheel_light", 9.8, 13.7, 4.25, e=9, r=13, c=GOLD, panel=False, spot=56, pitch=-20, yaw=-90),
    Lt("b13_elevator", 0, 4.6, 3.9, e=1.5, r=8, c=WARM, panel=False), Lt("b13_card_room", 12.0, -.4, 2.7, e=2.0, r=8, c=GOLD, panel=False), Lt("b13_down", 7.6, 23.4, 4.0, e=2.4, r=8.5, c=WARM, panel=False), Lt("b13_arrive", -11.6, 6.4, 3.8, e=2.3, r=9, c=WARM, panel=False)]
LIGHTS += [Lt(f"b13_fill_{i + 1}", x, z, y, (.1, .1), e, r, WARM, panel=False) for i, (x, z, y, e, r) in enumerate(((-9.6, 14.5, 3.9, 1.2, 8.5), (-15.2, 14.2, 3.9, 0.7, 6), (-11.0, 20.2, 3.9, 1.1, 8), (9.6, 8.4, 3.9, 1.2, 8), (9.4, 15.4, 3.9, 0.9, 7), (-15.2, 25.6, 3.6, 0.9, 7), (15.4, 6.6, 3.6, 0.6, 6),))] # Weak ones between the lamps, so that no corner is black.
VIEWS = [("arrive", (-5.85, 11.5), 25, 0), ("west_aisle", (-9.4, 6.0), 165, -6), ("tables", (-10.4, 9.0), 130, -10), ("corner", (-9.4, 23.6), 100, -3), ("wheel", (-3.6, 23.6), -62, 0), ("wheel_across", (-9.0, 11.0), -96, -2), ("wheel_near", (9.0, 21.0), -40, 3), ("cage", (-6.5, 24.2), 205, -6), ("coins", (-13.9, 20.2), 140, -38), ("strongroom", (-12.9, 4.6), 0, 0), ("inside", (-13, .3), -20, -8), ("card_room", (9.4, 3.6), -40, -4), ("slots", (-14.6, 6.5), 100, -10)]
