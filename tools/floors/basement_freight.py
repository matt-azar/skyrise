#!/usr/bin/env python3
"""Lays out B3: the mail room, the freight halls and the lost and found.

  tools/floors/basement_freight.py && scripts/generate

Props made of boxes are in basement_freight_props.py and the conveyor in
basement_freight_belts.py. Plan, with the elevator at 0, 0 and north at the top:

  aisle 12 | stacks | oversize | corridor | parcel hall | corridor | warehouse
           |        | claims   |          | elevator    |          |
  dead letters, office | mail room | dispatch, break room |         | loading dock
"""
import json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from basement_kit import *
import basement_freight_belts as belts
import basement_freight_props as kit

ID = "basement_freight"
WALL, LINO, CONCRETE, CEILING = "freight_wall", "freight_lino", "basement_floor", "basement_concrete"
WARM, GREENISH, COOL = "#ffd9a0", "#e6e8c4", "#cfdcd6"
rooms, walls, props, lights, extra = [], [], [], [], {}


def gaps(start, *list_):
    """Openings of a wall given by where they are on the plan: (id, at, width, height)."""
    return sorted([gap(i, round(at - start, 3), w, h) for i, at, w, h in list_], key=lambda g: g["at"])


def doorway(id, at, start, w=0.95, h=2.1):
    return {**door(id, round(at - start, 3), w, h), "material": "#4c5a4c r0.5 m0.1"}


def add(*items): props.extend(items)


def bulb(id, x, z, ceiling, e=0.9, r=7.0, long=False, c=WARM, on=True, rep=None):
    """A caged bulb under a ceiling, and its light."""
    drop = 1.0 if long else 0.3
    y = ceiling - drop - 0.16
    add(P(id, "freight_bulb_long" if long else "freight_bulb", x, z, y=y, rep=rep))
    if on:
        lights.append(Lt(id + "_l", x, z, y + 0.09, size=(0.055, 0.055), e=e, r=r, c=c, mat="#ffe2ae r0.3 g3.2", rep=rep))


def bell(id, x, z, ceiling, e=2.2, r=12.0, short=False, c=WARM, rep=None):
    y = ceiling - (0.7 if short else 1.3) - 0.34
    add(P(id, "freight_bell_short" if short else "freight_bell", x, z, y=y, rep=rep))
    lights.append(Lt(id + "_l", x, z, y + 0.1, size=(0.13, 0.13), e=e, r=r, c=c, mat="#ffe9c4 r0.3 g3.6", rep=rep))


def sign(id, x, z, yaw, y, text, **k):
    k = {a: v for a, v in k.items()}
    add(P(id, "freight_sign", x, z, yaw, y=y, text=text, **k))


def note(id, text, x, z, yaw=0, y=0.77, standing=False):
    k = dict(text=f"{ID}/{text}")
    if standing: k["standing"] = True
    add(P(id, "document", x, z, yaw, y=y, **k))


def emergency(id, x, z, yaw): add(P("emergency_" + id, "basement_emergency", x, z, yaw, y=2.4))


# ---- Rooms and walls ----
rooms += [
    room("dispatch", [-8, 1.3, 8, 12], LINO, CEILING, 3.4),
    room("break_room", [-8, 12, 8, 22], LINO, CEILING, 3.1),
    room("mail_room", [-38, 1.3, -8, 22], LINO, CEILING, 4.4),
    room("dead_letters", [-56, 1.3, -38, 11], LINO, CEILING, 3.0),
    room("office", [-48, 11, -38, 22], LINO, CEILING, 3.0),
    room("west_corridor", [-12, -30, -8, 1.3], LINO, CEILING, 2.8),
    room("claims", [-20, -13, -12, 1.3], LINO, CEILING, 3.2),
    room("intake", [-24, -13, -20, 1.3], LINO, CEILING, 3.2),
    room("oversize", [-24, -30, -12, -13], LINO, CEILING, 3.75),
    room("stacks", [-56, -30, -24, 1.3], LINO, CEILING, 3.3),
    room("behind", [-59, -30, -56, -14.1], CONCRETE, CEILING, 2.5),
    room("aisle_twelve", [-122, -17, -59, -14.1], LINO, CEILING, 2.5),
    room("parcel_hall", [-8, -30, 8, -5.5], CONCRETE, CEILING, 4.4),
    room("east_corridor", [8, -30, 12, 22], CONCRETE, CEILING, 2.8),
    room("warehouse", [12, -30, 58, 9], CONCRETE, CEILING, 7.6),
    room("dock", [12, 9, 50, 22], CONCRETE, CEILING, 5.0),
    room("dock_office", [50, 9, 58, 15], LINO, CEILING, 3.0),
    room("waiting_room", [50, 15, 58, 22], LINO, CEILING, 3.0),
    room("truck_two", [23.7, 22, 26.3, 30], "freight_planks", "metal", 2.6),
    room("truck_five", [43.7, 22, 46.3, 31], "freight_planks", "metal", 2.6),
]


def pierced(id, x, z0, z1, mat, height, *openings, belt=None):
    """A north-south wall, maybe with a hole high up where a belt goes through."""
    o = list(openings)
    if belt: o.append(("belt", belt, 0.95, 3.0 if height > 3 else height - 0.01))
    out = [wall(id, [x, z0], [x, z1], mat, gaps(z0, *o), height=height)]
    if belt: out.append(wall(id + "_sill", [x, belt - 0.46], [x, belt + 0.46], mat, height=2.2))
    return out


CROSS = belts.CROSS
walls += basement_core(-3, WALL, 4.4)
north = [("far_3", -38, 1.2, 2.2), ("far_2", 38, 1.2, 2.2)]
walls += [
    wall("north_stacks", [-59, -30], [-24, -30], WALL, gaps(-59, north[0]), height=3.3),
    wall("north_middle", [-24, -30], [12, -30], WALL, height=4.4),
    wall("north_warehouse", [12, -30], [58, -30], WALL, gaps(12, north[1]), height=7.6),
    # The corridors, the parcel hall and what lies along them
    *pierced("parcel_west", -8, -30, -5.5, WALL, 4.4, ("way_north", -27.4, 2.4, 2.4), ("way_south", -12, 2.4, 2.4), belt=CROSS),
    *pierced("parcel_east", 8, -30, -5.5, WALL, 4.4, ("way", -12, 2.4, 2.4), ("way_back", -27.4, 1.6, 2.4), belt=CROSS),
    *pierced("claims_front", -12, -30, 1.3, WALL, 3.75, ("claims_way", -4, 2.6, 2.4), ("oversize_way", -19, 2.6, 2.4), belt=CROSS),
    *pierced("warehouse_front", 12, -30, 9, WALL, 7.6, ("way_north", -11, 3.4, 2.7), ("way_south", 4, 3.4, 2.7), belt=CROSS),
    wall("dispatch_east", [8, 1.3], [8, 12], WALL, gaps(1.3, ("way", 6.6, 3.2, 2.6)), height=3.4),
    wall("dispatch_west", [-8, 1.3], [-8, 12], WALL, gaps(1.3, ("way", 6.6, 3.2, 2.6)), height=4.4),
    wall("dispatch_south", [-8, 12], [8, 12], WALL, [doorway("break_door", 0, -8)], height=3.4),
    wall("break_west", [-8, 12], [-8, 22], WALL, [doorway("mail_door", 18, 12)], height=4.4),
    wall("break_east", [8, 12], [8, 22], WALL, [doorway("corridor_door", 18, 12)], height=3.1),
    wall("south_west", [-48, 22], [12, 22], WALL, height=4.4),
    # Mail
    wall("mail_north", [-56, 1.3], [-8, 1.3], WALL, [doorway("stacks_door", -54.4, -56), gap("claims_way", 40, 1.6, 2.4), gap("corridor_way", 46, 2.4, 2.4)], height=4.4),
    wall("mail_west", [-38, 1.3], [-38, 11], WALL, [gap("dead_way", 5, 1.4, 2.3)], height=4.4),
    {**wall("mail_office", [-38, 11], [-38, 22], WALL, [doorway("office_door", 12.4, 11), {"id": "look", "kind": "window", "at": 6.6, "width": 6.0, "height": 1.2, "sill": 1.1}], height=4.4)},
    wall("dead_west", [-56, 1.3], [-56, 11], WALL, height=3.0),
    wall("dead_south", [-56, 11], [-38, 11], WALL, [doorway("office_back", -46, -56)], height=3.0),
    wall("office_west", [-48, 11], [-48, 22], WALL, height=3.0),
    # Lost and found
    wall("oversize_south", [-24, -13], [-12, -13], WALL, gaps(-24, ("claims_way", -15, 2.4, 2.4), ("intake_way", -22, 1.4, 2.3)), height=3.75),
    wall("claims_back", [-20, -13], [-20, 1.3], WALL, [{"id": "window", "kind": "gap", "at": 7, "width": 2.36, "height": 2.17}, doorway("staff_door", -1.5, -13)], height=3.2),
    wall("stacks_east", [-24, -30], [-24, 1.3], WALL, gaps(-30, ("way_north", -26.6, 2.4, 2.4), ("way_middle", -16, 1.8, 2.4), ("way_intake", -4, 1.8, 2.4)), height=3.75),
    wall("stacks_west", [-56, -30], [-56, 1.3], WALL, gaps(-30, ("not_on_the_plan", -28.4, 1.5, 2.2)), height=3.3),
    wall("behind_west", [-59, -30], [-59, -14.1], "basement_concrete", gaps(-30, ("twelve", -15.55, 1.9, 2.3)), height=2.5),
    wall("behind_south", [-59, -14.1], [-56, -14.1], "basement_concrete", height=2.5),
    wall("twelve_north", [-122, -17], [-59, -17], WALL, height=2.5),
    wall("twelve_south", [-122, -14.1], [-59, -14.1], WALL, height=2.5),
    wall("twelve_end", [-122, -17], [-122, -14.1], WALL, height=2.5),
    # Freight
    wall("corridor_south", [12, 9], [12, 22], WALL, gaps(9, ("dock_way", 16, 3.0, 2.7)), height=5.0),
    wall("dock_north", [12, 9], [58, 9], WALL, gaps(12, ("way_west", 20, 5.0, 4.4), ("way_east", 36, 5.0, 4.4)), height=7.6),
    wall("dock_south", [12, 22], [50, 22], WALL, gaps(12, ("truck_two", 25, 2.6, 2.7), ("truck_five", 45, 2.6, 2.7)), height=5.0),
    wall("office_front", [50, 9], [50, 22], WALL, [doorway("dock_office_door", 13.6, 9), {"id": "look", "kind": "window", "at": 2.2, "width": 3.0, "height": 1.2, "sill": 1.1}, doorway("waiting_door", 17.5, 9)], height=5.0),
    wall("office_waiting", [50, 15], [58, 15], WALL, height=3.0),
    wall("waiting_south", [50, 22], [58, 22], WALL, height=3.0),
    wall("east", [58, -30], [58, 22], WALL, height=7.6),
    *[w for n, x0, x1, z1 in (("two", 23.7, 26.3, 30), ("five", 43.7, 46.3, 31)) for w in (
        wall(f"truck_{n}_west", [x0, 22.1], [x0, z1], "#8a8f86 r0.5 m0.3", height=2.6), wall(f"truck_{n}_east", [x1, 22.1], [x1, z1], "#8a8f86 r0.5 m0.3", height=2.6),
        wall(f"truck_{n}_end", [x0, z1], [x1, z1], "#8a8f86 r0.5 m0.3", height=2.6))],
]

add(*basement_stairs(-3))
add(P("floor", "freight_floor", 0, 3), P("belts", "freight_belts", 0, 0))
for part_, kind in (("ring", "freight_belt_ring"), ("lost", "freight_belt_lost"), ("ware", "freight_belt_ware"), ("nowhere", "freight_belt_nowhere")):
    add(P("belt_" + part_, kind, 0, 0))

# ---- Dispatch: the first room ----
RED_LINE = [[-0.35, 2.4], [-0.35, 6.4], [-9.6, 6.4], [-9.6, -4], [-14.9, -4], [-14.9, -15.4], [-15.6, -15.4], [-15.6, -22.8], [-21.0, -22.8], [-21.0, -26.6], [-25.6, -26.6], [-25.6, -29.0], [-57.5, -29.0], [-57.5, -15.55], [-121, -15.55]]
GREEN_LINE = [[-0.2, 2.4], [-0.2, 6.55], [-24.0, 6.55], [-24.0, 3.2]]
YELLOW_LANES = [[[18.4, -13.6], [57, -13.6]], [[18.4, -10.4], [42, -10.4]], [[18.4, -26.2], [57, -26.2]], [[18.4, -20.6], [57, -20.6]], [[18.4, -18.8], [57, -18.8]]]
YELLOW_LINE = [[0.35, 2.4], [0.35, 6.4], [9.9, 6.4], [9.9, 4.0], [18.5, 4.0], [18.5, 9.4], [18.5, 15.6], [22, 15.6]]
wprops("freight", {**kit.props(), **belts.write(),
    "freight_lanes": kit.painted(YELLOW_LANES, "#b98a2c r0.7"), "freight_line_red": kit.painted([RED_LINE], "#9c3527 r0.6"), "freight_line_green": kit.painted([GREEN_LINE], "#3f7a55 r0.6"), "freight_line_yellow": kit.painted([YELLOW_LINE], "#c99a34 r0.6")})
add(P("line_red", "freight_line_red", 0, 0), P("line_green", "freight_line_green", 0, 0), P("line_yellow", "freight_line_yellow", 0, 0))
sign("sign_main", 0, 6.4, 0, 2.72, "FREIGHT · MAIL · LOST AND FOUND", small="LEVEL B3      FOLLOW THE LINES", width=3.6, height=0.62, hangs=0.4)
sign("sign_mail", -7.86, 6.6, 90, 2.86, "MAIL ROOM", small="GREEN LINE", width=1.7, height=0.4)
sign("sign_freight", 7.86, 6.6, -90, 2.86, "FREIGHT", small="YELLOW LINE", width=1.7, height=0.4)
sign("sign_lost", -7.86, 9.6, 90, 2.0, "LOST AND FOUND", small="RED LINE", width=2.0, height=0.46, board="#9c3527", ink="e8dcc0")
add(P("clock_in", "freight_time_clock", 3.0, 11.84, 180, y=1.25), P("dispatch_bench", "freight_bench", -4.6, 11.45, 180), P("dispatch_bench_b", "freight_bench", 6.0, 11.45, 180),
    P("dispatch_board", "freight_noticeboard", -2.2, 11.88, 180, y=1.15), P("dispatch_fire", "freight_fire_point", 7.86, 10.2, -90, y=0.7), P("dispatch_columns", "freight_column", -5.2, 4.3 + 0.0, rep=(2, 1, 10.4, 0)),
    P("dispatch_cartons", "freight_cartons_a", 6.9, 3.4, -80), P("dispatch_clock", "wall_clock", 0, 11.9, 180, y=2.75), P("dispatch_phone", "freight_telephone", -6.9, 10.4, 100, y=0.93), P("dispatch_phone_stand", "freight_sort_stand", -6.95, 10.4, 90),
    P("torch_dispatch", "basement_torch", -7.88, 11.3, 90, y=1.4))
note("notice_lines", "lines", -2.72, 11.84, 180, 1.72, True); note("notice_dance", "dance", -2.2, 11.84, 180, 1.66, True); note("notice_lost", "notice", -1.62, 11.84, 180, 1.7, True)
bulb("bulb_dispatch", -4.4, 3.6, 3.4, 1.0, 8, rep=(3, 2, 4.4, 5.2))
emergency("dispatch", 1.9, 11.9, 180); emergency("dispatch_core", -2.2, 1.42, 0)

# ---- Break room ----
add(P("lunch_a", "freight_lunch_table", -3.2, 15.4), P("lunch_b", "freight_lunch_table", 2.6, 15.4, 90))
for i, (x, z, yaw) in enumerate([(-3.7, 14.7, 0), (-2.6, 14.65, 10), (-3.6, 16.2, 176), (-2.7, 16.15, 185), (1.8, 15.0, 90), (1.85, 16.0, 84), (3.4, 15.2, -92), (3.95, 16.4, -140)]):
    add(P(f"lunch_chair_{i}", "freight_chair", x, z, yaw))
for i in range(9):
    add(P(f"locker_{i + 1}", "freight_locker", -6.0 + i * 0.41, 21.72, 180, door=[0.38, 1.74, 0.02], at=[0, 1.0, 0.24], material="#66756a r0.5 m0.2", title=f"locker {i + 1}", right=i % 2 == 0))
    sign(f"locker_number_{i + 1}", -6.0 + i * 0.41, 21.46, 180, 1.97, str(i + 1), width=0.1, height=0.07)
add(P("break_urn_table", "freight_urn_table", -7.62, 14.4, 90), P("break_urn", "freight_urn", -7.62, 14.3, 90, y=0.9), P("break_radio", "freight_radio", -7.6, 13.8, 90, y=0.9),
    P("break_sofa", "freight_sofa", 5.2, 21.3, 180), P("break_rug", "freight_rug", 4.9, 19.4, 90), P("break_magazine", "magazine_idle_hour", 3.05, 15.7, 20, y=0.757), P("break_board", "freight_noticeboard", 4.6, 12.12, 0, y=1.15),
    P("break_bench", "freight_bench", -4.2, 20.3, 180), P("break_plant", "small_plant", -7.5, 15.0, y=0.9), P("break_horse", "freight_mannequin", 7.4, 13.0, -60, hat="cap"),
    P("ticket_locker", "freight_claim", -3.55, 21.6, 180, y=1.52, number="3090"))
note("note_roster", "roster", 4.1, 12.16, 0, 1.68, True); note("note_softball", "softball", 5.0, 12.16, 0, 1.66, True); note("note_lunch", "lunch", -3.0, 15.35, 12, 0.757)
bulb("bulb_break", -3.2, 15.4, 3.1, 0.9, 7, long=True); bulb("bulb_break_b", 2.6, 15.4, 3.1, 0.9, 7, long=True); bulb("bulb_lockers", -3.6, 19.8, 3.1, 0.85, 7); bulb("bulb_sofa", 5.0, 19.6, 3.1, 0.9, 7)
emergency("break", 7.88, 15.4, -90)

# ---- Mail room ----
add(P("mail_columns", "freight_column", -30, 8, rep=(3, 2, 7.6, 7.6)))
add(P("sorting", "freight_sorting", -24, 1.62), P("mail_chute", "freight_mail_chute", -8.12, 11.4, -90), P("mail_chute_glass", "freight_chute_glass", -8.12, 11.4, -90),
    P("mail_tube", "freight_tube_mid", -11.8, 21.86, 180, number=1, ceiling=4.4), P("mail_tube_glass", "freight_tube_glass", -11.8, 21.86, 180))
sign("sign_tower", -24, 1.42, 0, 3.0, "TOWER MAIL", small="SORT BY FLOOR", width=2.6, height=0.46)
# Three bays of cases, back to back, with tables between them.
for i, x in enumerate((-33.8, -26.2, -18.6)):
    add(P(f"cases_{i}_north", "freight_case_a", x, 10.35, 180, rep=(2, 1, 1.75, 0)), P(f"cases_{i}_south", "freight_case_b", x, 10.85, 0, rep=(2, 1, 1.75, 0)),
        P(f"sort_table_{i}_a", "freight_sort_table", x + 0.8, 13.9), P(f"sort_stool_{i}_a", "freight_stool", x + 0.2, 13.0, 0), P(f"sort_stool_{i}_b", "freight_stool", x + 1.5, 14.8, 0))
    sign(f"sign_zone_{i}", x + 0.87, 12.4, 0, 2.9, ["OUT OF TOWN", "TOWER, 1 TO 60", "TOWER, 61 AND UP"][i], width=1.9, height=0.34, hangs=1.3)
add(P("sort_table_front", "freight_sort_table", -30.2, 5.2, 90), P("sort_table_front_b", "freight_sort_table", -17.6, 4.7), P("sort_stool_front", "freight_stool", -29.2, 5.0), P("sorting_stool", "freight_stool", -26.2, 3.0),
    P("sack_racks", "freight_sack_rack", -35.4, 21.4, 180, rep=(3, 1, 2.5, 0)), P("sacks_a", "freight_sacks", -36.9, 18.6, 70), P("sacks_b", "freight_sacks", -27.2, 21.2, 200), P("sacks_c", "freight_sacks", -36.6, 2.6, 20),
    P("mail_cart_a", "freight_mail_cart", -13.6, 9.2, 60), P("mail_cart_b", "freight_mail_cart", -21.5, 18.2, -30), P("mail_cart_c", "freight_mail_cart", -33.2, 7.4, 15),
    P("mail_phone", "freight_telephone", -18.6, 4.6, 30, y=0.915), P("mail_fan", "freight_fan", -8.2, 20.2, -90, y=2.6), P("mail_clock", "wall_clock", -30, 1.42, 0, y=3.3),
    P("mail_parcel_a", "freight_loose", -16.8, 4.5, 20, y=0.915, goods="evenholm"), P("mail_parcel_b", "freight_loose", -30.2, 6.1, 70, y=0.915, goods="temp"), P("ticket_mail", "freight_claim", -30.35, 4.4, 100, y=0.925, number="0417"))
# Registered mail, in its cage
add(*[P(f"cage_north_{i}", "freight_fence", -18.8 + i * 2.4, 16.2) for i in range(1)], P("cage_north_b", "freight_fence", -14.8, 16.2), P("cage_west", "freight_fence", -20.0, 17.4, 90, rep=(1, 2, 0, 2.4)), P("cage_east", "freight_fence", -13.6, 17.4, 90, rep=(1, 2, 0, 2.4)),
    P("cage_cases", "freight_case_small", -17.8, 21.7, 180), P("cage_cases_b", "freight_case_small", -16.4, 21.7, 180), P("cage_table", "freight_sort_table", -18.9, 19.4, 90), P("cage_stool", "freight_stool", -17.9, 19.2), P("cage_parcel", "freight_loose", -18.95, 18.8, 80, y=0.915, goods="voss"))
sign("sign_cage", -14.8, 16.14, 180, 2.7, "REGISTERED", small="SIGN IN.  SIGN OUT", width=2.0, height=0.4)
note("note_registered", "registered", -18.8, 20.0, 80, 0.917); note("note_mail_rules", "mail_rules", -26.0, 1.42, 0, 1.75, True); note("note_pruitt", "pruitt", -17.9, 4.8, 12, 0.917)
bell("mail_lamp", -34, 4.8, 4.4, 1.9, 9.5, short=True, c=GREENISH, rep=(4, 3, 7.6, 6.2))
emergency("mail", -9.0, 1.42, 0); emergency("mail_west", -37.88, 9.4, 90); emergency("mail_south", -24.8, 21.88, 180)
add(P("torch_mail", "basement_torch", -13.6, 1.42, 0, y=1.4), P("mail_pipes", "freight_pipes", -35, 21.3, y=3.75, rep=(4, 1, 6, 0)))
sign("sign_to_dead", -37.88, 6.3, 90, 2.72, "DEAD LETTERS", width=1.7, height=0.34)
sign("sign_to_claims", -16, 1.44, 0, 2.75, "LOST AND FOUND", width=1.7, height=0.34)

# ---- Dead letters ----
add(P("dead_cases_w", "freight_case_b", -55.6, 5.0, 90, rep=(1, 3, 0, 1.75)), P("dead_cases_s", "freight_case_a", -53.6, 10.6, 180, rep=(3, 1, 1.75, 0)), P("basket", "freight_basket", -40.0, 9.6, 180),
    P("dead_desk", "freight_desk", -47.2, 4.9, 180), P("dead_chair", "freight_chair", -47.2, 4.2, 0), P("dead_sacks", "freight_sacks", -42.6, 2.4, 10), P("dead_sacks_b", "freight_sacks", -51.0, 2.2, 160), P("dead_sacks_c", "freight_sacks", -39.2, 2.4, 60),
    P("dead_table", "freight_sort_table", -43.0, 7.2, 90), P("dead_lamp", "desk_lamp", -47.75, 4.95, 30, y=0.76), P("dead_stool", "freight_stool", -42.1, 7.0))
sign("sign_dead", -47.2, 1.44, 0, 2.2, "NO SUCH FLOOR", small="UNDELIVERABLE MAIL", width=3.2, height=0.6)
sign("sign_basket", -40.0, 10.88, 180, 1.95, "FROM THE BELT", width=1.0, height=0.2)
note("note_dead_a", "dead_a", -46.9, 4.95, 10, 0.765); note("note_dead_b", "dead_b", -47.35, 4.78, -14, 0.765); note("note_dead_c", "dead_c", -43.0, 6.5, 74, 0.917); note("note_dead_d", "dead_d", -43.1, 7.8, 100, 0.917)
bulb("bulb_dead", -47.2, 5.2, 3.0, 0.9, 7, long=True); bulb("bulb_dead_b", -41.4, 7.0, 3.0, 0.8, 6.5, long=True); bulb("bulb_dead_c", -53.4, 6.4, 3.0, 0.5, 6)
emergency("dead", -49.8, 1.42, 0)

# ---- Supervisor's office ----
add(P("office_desk", "freight_desk", -43.0, 15.6, -90), P("office_chair", "freight_chair", -43.9, 15.6, 90), P("office_visitor", "freight_chair", -41.8, 15.2, -80), P("office_phone", "freight_telephone", -43.0, 16.15, 75, y=0.76), P("office_lamp", "desk_lamp", -43.1, 15.05, 60, y=0.76),
    P("office_tube", "freight_tube_low", -47.86, 18.4, 90, number=5, ceiling=3.0), P("office_tube_glass", "freight_tube_glass", -47.86, 18.4, 90), P("office_cases", "freight_case_small", -47.6, 13.2, 90), P("office_board", "freight_noticeboard", -44.4, 21.88, 180, y=1.1),
    P("office_rug", "freight_rug", -43.2, 16.2, 90), P("office_plant", "tall_plant", -47.2, 21.2), P("office_sofa", "freight_sofa", -40.4, 21.2, 180), P("office_clock", "wall_clock", -47.9, 15.6, 90, y=2.2), P("torch_office", "basement_torch", -38.12, 13.4, -90, y=1.4))
note("note_memo", "memo", -43.05, 15.5, 95, 0.765); note("note_plan", "plan", -44.9, 21.84, 180, 1.62, True); note("note_plan_b", "plan_twelve", -43.95, 21.84, 180, 1.6, True)
bulb("bulb_office", -43, 16.2, 3.0, 1.0, 8, long=True); emergency("office", -38.12, 20.8, -90)

# ---- More to fill the big rooms ----
def poster(id, x, z, yaw, y=1.72): add(P("poster_" + id, "document", x, z, yaw, y=y, text=f"{ID}/poster_{id}", standing=True, fixed=True))


add(P("canceler", "freight_canceler", -23.2, 7.4, 0), P("canceler_sacks", "freight_sacks", -25.4, 7.0, 40), P("canceler_stool", "freight_stool", -22.2, 8.4))
for i, x in enumerate((-33.8, -26.2)):
    add(P(f"cases_{i}_far", "freight_case_b", x, 18.35, 180, rep=(2, 1, 1.75, 0)), P(f"sort_table_{i}_b", "freight_sort_table", x + 0.8, 16.7), P(f"sort_stool_{i}_c", "freight_stool", x + 1.7, 15.9))
add(P("mail_table_east", "freight_sort_table", -11.6, 13.9), P("mail_table_east_b", "freight_sort_table", -11.6, 17.4), P("mail_stool_east", "freight_stool", -11.0, 14.8), P("mail_cartons", "freight_cartons_a", -11.2, 4.4, -80), P("mail_cartons_b", "freight_cartons_b", -37.3, 9.6, 90), P("mail_cabinets", "freight_cabinet", -37.4, 3.9, 90), P("mail_cabinets_b", "freight_cabinet", -37.4, 8.0, 90, papers=1), P("mail_bench", "freight_bench", -12.6, 1.75, 0))
poster("wrap", -20.8, 1.42, 0); poster("tag", -27.6, 1.42, 0); poster("speed", -8.12, 14.6, -90); poster("late", -8.12, 17.0, -90)
add(P("dead_cabinets", "freight_cabinet", -55.4, 9.6, 90, papers=2), P("dead_rug", "freight_rug", -47.2, 4.2, 90), P("dead_cases_mid", "freight_case_a", -50.6, 7.9, 0, rep=(2, 1, 1.75, 0)), P("dead_cartons", "freight_cartons_b", -53.0, 2.4, 0)); poster("address", -44.0, 1.42, 0)
add(P("office_cabinets", "freight_cabinet", -47.55, 14.4, 90, papers=3), P("office_cabinets_b", "freight_cabinet", -47.55, 14.9, 90, papers=4), P("office_bench", "freight_bench", -39.0, 18.2, -90), P("office_mannequin", "freight_mannequin", -46.9, 19.8, 70, hat="fedora"), P("office_table", "freight_sort_table", -44.2, 19.2), P("office_parcel", "freight_loose", -44.9, 19.1, 8, y=0.915, goods="pell")); poster("quiet", -42.0, 21.88, 180)
add(P("dispatch_benches", "freight_bench", -1.6, 8.6, 0, rep=(2, 1, 3.4, 0)), P("dispatch_benches_b", "freight_bench", -1.6, 9.3, 180, rep=(2, 1, 3.4, 0)), P("dispatch_cart", "freight_mail_cart", -6.4, 4.4, 20), P("dispatch_cabinets", "freight_cabinet", 4.3, 11.6, 180, papers=1), P("dispatch_plant", "tall_plant", -7.3, 2.1)); poster("horn", 7.86, 3.0, -90); poster("lost", -7.86, 3.2, 90)
add(P("break_scale", "bowling_penny_scale", 7.4, 14.2, -90), P("break_table_low", "freight_drum_side", 3.6, 21.0), P("break_chair_sofa", "freight_chair", 3.4, 19.4, 60), P("lunch_c", "freight_lunch_table", 2.4, 18.6, 20), P("lunch_chair_8", "freight_chair", 1.7, 18.2, 110), P("break_cartons", "freight_cartons_a", -7.2, 20.8, 90)); poster("social", -1.8, 12.12, 0); poster("lift", -5.6, 12.12, 0); poster("speed_b", 1.8, 12.12, 0)
add(P("showcase", "freight_showcase", -12.45, -6.55, -90), P("showcase_glass", "freight_showcase_glass", -12.45, -6.55, -90), P("claims_queue", "freight_queue", -18.0, -4.7, 90), P("claims_queue_b", "freight_queue", -18.0, -7.5, 90), P("claims_queue_c", "freight_queue", -16.9, -8.5, 0), P("claims_scale", "bowling_penny_scale", -19.4, -12.3, 45), P("claims_plant", "tall_plant", -19.4, 0.7))
poster("ticket", -19.86, -3.2, 90); poster("hands", -13.0, 1.14, 180)
add(P("west_cabinets", "freight_cabinet", -8.45, -16.4, -90, rep=(1, 3, 0, 0.5)), P("west_bench", "freight_bench", -11.6, -8.0, 90), P("east_cart", "freight_mail_cart", 11.2, 11.0, 5), P("east_cartons", "freight_cartons_b", 8.7, 19.4, 90)); poster("corridor", -11.86, -15.8, 90); poster("east", 8.14, 4.0, 90); poster("belt", -5.0, -5.62, 180)
# Freight: lanes, and things too heavy to put anywhere else
add(P("lanes", "freight_lanes", 0, 0), P("lumber", "freight_lumber", 50.2, -28.9, 0), P("lumber_b", "freight_lumber", 24.6, -28.8, 2), P("machine_a", "freight_machine", 54.8, -10.8, 20), P("machine_b", "freight_machine", 51.4, -10.6, -8), P("machine_c", "freight_machine", 20.4, -4.2, 74),
    P("ware_cabinets", "freight_cabinet", 26.9, 8.55, 180, papers=2), P("under_lumber", "freight_lumber", 48.8, 4.6, 88), P("under_machine", "freight_machine", 53.2, -2.4, 100), P("under_fence", "freight_fence", 54.3, -5.9, 0, rep=(2, 1, 2.4, 0)), P("under_cartons_b", "freight_cartons_a", 54.0, 4.6, 200), P("under_crates_b", "freight_crate_pile", 46.6, 1.0, 80), P("under_drums_b", "freight_drum_blue", 48.4, 1.9, rep=(2, 2, 0.6, 0.6)), P("under_sacks", "freight_sacks", 51.0, -4.4, 30),
    *[P(f"pallet_{n}", "freight_pallet", x, z, a, cargo=c, number=n) for n, x, z, a, c in ((908, 19.6, 2.6, 4, "drums"), (909, 21.0, 2.5, -3, "sacks"), (910, 36.4, 4.6, 90, "reels"), (911, 38.0, 4.7, 86, "crates"), (912, 47.2, -9.2, 12, "cartons"), (913, 14.0, 1.0, 0, "crates"), (914, 46.4, 14.0, 10, "drums"), (915, 34.4, 12.2, 3, "tarp"))],
    P("dock_machine", "freight_machine", 16.6, 10.3, 94), P("dock_lumber", "freight_lumber", 24.6, 10.0, 0)); poster("forks", 12.14, -8.2, 90); poster("dock", 38.6, 9.14, 0)
add(P("dockoff_cabinets", "freight_cabinet", 57.55, 10.6 + 1.6, -90, papers=5), P("dockoff_bench", "freight_bench", 51.6, 9.55), P("wait_scale", "bowling_penny_scale", 57.5, 16.0, -90), P("wait_low", "freight_lunch_table", 54.0, 18.7, 0), P("wait_chair_a", "freight_chair", 53.4, 19.5, 170), P("wait_chair_b", "freight_chair", 54.6, 17.9, 10)); poster("wait", 50.14, 18.9, 90)

# ---- Corridors ----
bulb("bulb_west", -10, -27, 2.8, 0.55, 5.5, rep=(1, 5, 0, 6.4)); bulb("bulb_east", 10, -27, 2.8, 0.55, 5.5, rep=(1, 8, 0, 6.6))
add(P("east_pipes", "freight_pipes", 11.45, -20, 90, y=2.35, rep=(1, 8, 0, 6)), P("west_fire", "freight_fire_point", -8.14, -8, -90, y=0.7), P("east_crates", "freight_crate_pile", 11.3, -28.5, 90), P("east_drums", "freight_drum_blue", 8.5, -21.2, rep=(1, 2, 0, 0.62)), P("east_drum_red", "freight_drum_red", 8.52, -19.9),
    P("hand_truck_corridor", "freight_hand_truck", 9.0, 12.6, 0, size=[0.6, 1.1, 0.7], carries=False), P("west_cartons", "freight_cartons_b", -11.2, -14.2, 90), P("west_sacks", "freight_sacks", -8.8, -20.6, 100), P("east_bench", "freight_bench", 11.6, -4.0, -90))
sign("sign_w1", -10, -1.2, 0, 2.38, "LOST AND FOUND  ←", width=1.8, height=0.26, hangs=0.26); sign("sign_w2", -10, -14.8, 0, 2.38, "PARCELS  →", width=1.4, height=0.26, hangs=0.26)
sign("sign_e1", 10, 1.4, 0, 2.38, "WAREHOUSE  →", width=1.5, height=0.26, hangs=0.26); sign("sign_e2", 10, 12.2, 0, 2.38, "DOCK", width=1.0, height=0.26, hangs=0.26)
emergency("west", -11.88, -10, 90); emergency("west_north", -11.88, -26.2, 90); emergency("east", 8.12, 0, 90); emergency("east_north", 8.12, -16, 90); emergency("east_south", 8.12, 14, 90)

# ---- Parcel hall ----
add(P("belt_panel", "freight_belt_panel", 0, -10.6, 180, y=1.35), P("packing", "freight_packing", -1.4, -15.2, 180), P("scale_table", "freight_sort_table", 2.0, -15.2), P("parcel_scale", "freight_parcel_scale", 2.75, -15.1, 180, y=0.915), P("franker", "freight_franker", 1.55, -15.15, 180, y=0.915),
    P("stamps_table", "freight_sort_table", 2.0, -18.4, 180), P("stamps", "freight_stamps", 2.3, -18.45, 0, y=0.915), P("parcel_c", "freight_loose", 1.35, -18.4, 15, y=0.915, goods="museum"), P("parcel_d", "freight_loose", 2.95, -18.5, -20, y=0.915, goods="pell"),
    P("packing_stool", "freight_stool", -2.6, -16.7), P("packing_cartons", "freight_cartons_b", -2.2, -19.4, 30), P("parcel_crates", "freight_crate_pile", -6.9, -7.0, 0), P("parcel_shelf", "freight_cartons_a", 6.8, -7.0, 170),
    P("parcel_cart", "freight_mail_cart", 6.7, -17.6, 170), P("torch_parcels", "basement_torch", 3.4, -5.62, 180, y=1.4), P("parcel_fire", "freight_fire_point", -5.6, -29.88, 0, y=0.7), P("parcel_bench", "freight_bench", 2.4, -29.5, 0))
sign("sign_nowhere", 0, -5.62, 180, 2.1, "NO SUCH FLOOR", small="UNDELIVERABLE PARCELS", width=1.9, height=0.42, board="#9c3527", ink="e8dcc0")
sign("sign_branch_lost", -7.86, CROSS, 90, 3.35, "TO LOST AND FOUND", width=1.7, height=0.3); sign("sign_branch_ware", 7.86, CROSS, -90, 3.35, "TO WAREHOUSE", width=1.7, height=0.3)
note("note_belt", "belt_rules", 0, -10.515, 0, 1.45, True); note("note_packing", "packing", -2.2, -15.05, 170, 0.925)
bell("parcel_lamp", -4.2, -8.6, 4.4, 1.7, 9, short=True, rep=(3, 1, 4.2, 0)); bell("parcel_lamp_b", -1.4, -15.6, 4.4, 1.9, 9, short=True, rep=(2, 1, 3.4, 0)); bell("parcel_lamp_c", -6.4, -19.6, 4.4, 1.2, 8, short=True, rep=(2, 1, 12.8, 0)); bell("parcel_lamp_d", 0, -24.4, 4.4, 1.4, 9, short=True)
emergency("parcels", -7.88, -14.6, 90); emergency("parcels_east", 7.88, -24.9, -90)

# ---- Claims, and the staff side of the window ----
add(P("counter", "freight_counter", -19.92, -6, 90), P("claims_benches", "freight_bench", -12.5, -10.6, -90, rep=(1, 2, 0, 2.1)), P("claims_bench_c", "freight_bench", -17.95, 0.85, 180), P("claims_column", "freight_column", -15.4, -9.6),
    P("claims_board", "freight_noticeboard", -17.6, -12.88, 0, y=1.15), P("claims_clock", "wall_clock", -19.86, -9.6, 90, y=2.3), P("claims_horse", "freight_rocking_horse", -13.4, 0.1, 150), P("torch_claims", "basement_torch", -12.12, -1.6, -90, y=1.4),
    P("claims_umbrellas", "freight_umbrella_stand", -19.5, -8.2))
sign("sign_window", -19.8, -6, 90, 2.78, "LOST AND FOUND", small="RING ONCE FOR SERVICE", width=2.6, height=0.5)
sign("sign_stacks", -15, -12.86, 0, 2.78, "TO THE STACKS", small="PUBLIC ADMITTED TO AISLES 1 TO 11", width=2.2, height=0.42)
note("note_claims_rules", "claims_rules", -18.05, -12.84, 0, 1.68, True); note("note_claims_map", "stacks_map", -17.2, -12.84, 0, 1.66, True); note("note_ledger", "ledger", -19.62, -5.05, 98, 1.085)
bulb("bulb_claims", -16, -10, 3.2, 0.9, 7, rep=(1, 3, 0, 4.4)); lights.append(Lt("window_light", -19.2, -6, 2.6, e=0.8, r=4, c=WARM, panel=False))
emergency("claims", -12.12, -7, -90)
add(P("intake_tube", "freight_tube_low", -20.14, -9.6, -90, number=2, ceiling=3.0), P("intake_tube_glass", "freight_tube_glass", -20.14, -9.6, -90), P("intake_desk", "freight_desk", -21.2, -4.8, -90), P("intake_chair", "freight_chair", -22.1, -4.9, 95), P("intake_table", "freight_sort_table", -23.3, -9.2, 90),
    P("intake_cases", "freight_case_small", -23.6, 0.2, 90), P("intake_phone", "freight_telephone", -21.2, -5.3, -70, y=0.76), P("intake_lamp", "desk_lamp", -21.05, -4.3, -110, y=0.76), P("intake_cartons", "freight_cartons_a", -23.35, -11.2, 90), P("intake_coats", "freight_mannequin", -20.6, 0.6, -140, hat="bowler"))
note("note_intake", "intake", -21.2, -4.75, -84, 0.765); note("note_intake_b", "intake_b", -23.2, -9.6, 80, 0.917)
bulb("bulb_intake", -22, -10, 3.2, 0.7, 6, rep=(1, 2, 0, 7))

# ---- Oversize ----
add(P("arrivals_table", "freight_sort_table", -19.0, -21.6, 0), P("old_clock", "freight_old_clock", -23.5, -20.4, 90), P("piano", "freight_piano", -13.0, -15.0 + 0.2, -90), P("barber", "freight_barber_chair", -21.8, -17.6, 60), P("rocking_chair", "freight_rocking_chair", -20.0, -16.0, 20),
    P("wheelchair", "freight_wheelchair", -22.2, -14.6, 130), P("gramophone_table", "freight_drum_blue", -18.6, -17.8), P("gramophone", "freight_gramophone", -18.6, -17.8, 40, y=0.89), P("oversize_coats", "freight_coats", -17.0, -29.4, 0), P("oversize_coats_b", "freight_coats", -14.6, -28.6, 8), P("canoe", "freight_canoe", -20.6, -28.9, 90), P("bicycle", "freight_bicycle", -12.8, -24.6, 5), P("bicycle_b", "freight_bicycle", -12.75, -26.6, -4),
    P("horse", "freight_rocking_horse", -17.4, -19.9, 200), P("mannequin_a", "freight_mannequin", -22.9, -23.8, 40, hat="fedora"), P("mannequin_b", "freight_mannequin", -13.3, -21.0, -60, hat="boater"), P("mannequin_c", "freight_mannequin", -22.7, -25.0, 60, hat="bowler"), P("oversize_mirror", "freight_oversize_mirror", -23.84, -18.8, 90),
    P("oversize_bust", "freight_oversize_bust", -13.0, -22.5, -90), P("oversize_suitcases", "freight_suitcases", -18.6, -25.3, 20), P("cellos", "freight_cellos", -23.3, -22.2, 90), P("ticket_coat", "freight_claim", -18.62, -25.3, 30, y=0.74, number="2266"))
sign("sign_oversize", -18, -13.14, 180, 3.1, "OVERSIZE", small="LARGE ITEMS", width=2.4, height=0.5); sign("sign_to_stacks", -23.86, -26.6, 90, 2.76, "STACKS", small="AISLES 1 TO 11", width=1.7, height=0.4)
note("note_piano", "piano_tag", -18.4, -21.5, 10, 0.917)
bulb("bulb_over", -18, -27, 3.75, 0.9, 8, long=True, rep=(1, 2, 0, 10)); bulb("bulb_over_b", -21.6, -21.4, 3.75, 0.7, 7, long=True); bulb("bulb_over_c", -13.8, -21.6, 3.75, 0.6, 7, long=True)
emergency("oversize", -12.12, -15.6, -90)

# ---- The stacks: eleven aisles that get narrower and darker to the north ----
THEMES = ["umbrellas", "hats", "small", "shoes", "cases", "paper", "clocks", "toys", "music", "house", "upstairs", "cartons"]
NAMES = ["UMBRELLAS, CANES", "HATS", "GLOVES, GLASSES, TEETH", "SHOES, SINGLE AND PAIR", "BAGS AND CASES", "BOOKS, LETTERS, MACHINES", "CLOCKS, RADIOS, CAMERAS", "TOYS", "MUSIC", "HOUSEHOLD", "FROM UPSTAIRS", "UNSORTED"]
WIDTHS = [2.1, 2.1, 2.0, 1.9, 1.8, 1.7, 1.6, 1.5, 1.45, 1.4]
WEST, EAST = -52.9, -27.3 # Ends of the rows.
z, rows, AISLES = 1.2 - 0.29, [], []
rows.append((z, 180, 0)) # Against the south wall, facing aisle 1.
edge = z - 0.29
for i, w in enumerate(WIDTHS):
    middle = edge - w
    rows += [(middle - 0.29, 0, i), (middle - 0.88, 180, i + 1)]
    aisle = edge - w / 2
    AISLES.append(aisle)
    for side, x, yaw in (("e", EAST + 0.35, 90), ("w", WEST - 0.35, -90)):
        sign(f"aisle_{i + 1}_{side}", x + (0.25 if side == "e" else -0.25), middle - 0.585, yaw, 2.86, str(i + 1), small=NAMES[i], width=0.98, height=0.5)
    e = [0.8, 0.75, 0.7, 0.65, 0.58, 0.5, 0.44, 0.38, 0.34, 0.3][i]
    for j in range(3): # Fewer of the bulbs still work farther in.
        dead = (i, j) in ((3, 1), (5, 0), (6, 2), (7, 1), (8, 0), (9, 1))
        bulb(f"stack_{i + 1}_{j}", [-50.0, -40.3, -30.4][j] + (i % 3 - 1) * 0.6, aisle, 3.3, e, 6.0, on=not dead)
    edge = middle - 1.17
print("north aisle is", round(edge + 30, 2), "m wide")
missing = {(1, 5), (2, 5), (5, 3), (6, 3), (9, 7), (10, 7), (13, 4), (14, 4), (17, 6), (18, 6), (0, 9)} # Ways through between aisles.
bay = 0
for r_, (z, yaw, theme) in enumerate(rows):
    for c in range(10):
        if (r_, c) in missing: continue
        x = EAST - 1.2 - c * 2.4 - (0.8 if c > 4 else 0) # With a way across in the middle.
        far_in = min(1.0, theme / 10)
        kind = "unsorted" if (r_ * 7 + c * 3) % 11 == 0 else THEMES[min(theme, 11)]
        bay += 1
        add(P(f"bay_{r_ + 1:02d}_{c + 1:02d}", "freight_shelf", round(x, 3), round(z, 3), yaw, theme=kind, fill=round(0.86 - 0.12 * ((r_ + c) % 3) - 0.1 * far_in, 2)))
print(bay, "bays")
bulb("stack_east", -25.6, -27, 3.3, 0.6, 6, rep=(1, 4, 0, 8)); bulb("stack_west", -54.4, -28.6, 3.3, 0.25, 5); bulb("stack_west_b", -54.4, -20, 3.3, 0.3, 5.5, rep=(1, 3, 0, 9.4)); bulb("stack_north", -45, -29.1, 3.3, 0.3, 5.5); bulb("stack_north_b", -38, -29.1, 3.3, 0.55, 6); bulb("stack_north_c", -31, -29.1, 3.3, 0.35, 5.5)
sign("sign_eleven", -25.6, -28.2, 0, 2.7, "11", small="UNSORTED", width=0.9, height=0.42, hangs=0.4); sign("sign_way_out", -26.3, -27.7, 90, 2.35, "ELEVATOR  →", width=1.2, height=0.24) if False else None
sign("sign_out_a", -24.14, -20, -90, 2.0, "← ELEVATOR", width=1.3, height=0.26); sign("sign_out_b", -55.86, -10, 90, 2.0, "← MAIL ROOM", width=1.3, height=0.26); sign("sign_out_c", -40, -29.88, 0, 2.55, "STAIRS DOWN", width=1.3, height=0.24)
for i, (x, z, yaw) in enumerate([(-24.12, -8, -90), (-24.12, -23, -90), (-55.88, -4, 90), (-55.88, -14, 90), (-55.88, -24, 90), (-42, -29.88, 0), (-30, -29.88, 0)]): emergency(f"stacks_{i}", x, z, yaw)
add(P("torch_stacks", "basement_torch", -24.12, -18.4, -90, y=1.4), P("torch_stacks_b", "basement_torch", -36.4, -29.88, 0, y=1.4), P("stacks_ladder", "freight_step_ladder", -54.9, -7.6, 90), P("stacks_chair", "freight_chair", -55.2, -12.0, 90), P("stacks_cart", "freight_mail_cart", -26.0, -13.4, 0))
note("note_stacks", "stacks_note", -55.88, -12.0, 90, 1.5, True)
# Behind the west wall, and aisle 12
add(P("behind_cartons", "freight_cartons_b", -58.4, -21.0, 90), P("behind_chair", "freight_chair", -56.7, -17.4, -100), P("behind_sacks", "freight_sacks", -58.3, -27.2, 80), P("torch_behind", "basement_torch", -56.12, -24.0, -90, y=1.4))
sign("sign_twelve", -58.86, -17.6, 90, 1.72, "12", font="hand", painted=True, width=0.9, height=0.9, ink="d8d2c0")
sign("sign_behind", -57.5, -29.86, 0, 1.6, "AISLE 12", font="hand", painted=True, width=1.6, height=0.34, ink="d8d2c0")
bulb("behind_bulb", -57.5, -26.0, 2.5, 0.4, 5); bulb("behind_bulb_b", -57.5, -17.0, 2.5, 0.35, 5)
emergency("behind", -56.12, -20, -90)
add(P("aisle", "freight_aisle", -59, -15.55))
for c in range(25):
    for side, z, yaw in (("n", -16.69, 0), ("s", -14.41, 180)):
        x = -59 - 1.5 - 2.5 * c - 1.25
        if x - 1.25 < -121.6 or (c == 24): continue
        add(P(f"twelve_{side}_{c + 1:02d}", "freight_shelf", x, z, yaw, theme="last", fill=0.72, number=100 + (c % 8) * 2 + (side == "s")))
add(P("twelve_table", "freight_end_table", -121.55, -15.55), P("twelve_chair", "freight_chair", -120.7, -14.9, -110))
note("note_twelve", "twelve", -121.45, -16.0, 80, 0.783)

# ---- Warehouse ----
RACKS = [("a", -23.75, 180), ("b", -22.6, 0), ("c", -16.95, 180), ("d", -15.8, 0)]
BAYS = [19.5 + 2.75 * i for i in range(6)] + [43.0 + 2.75 * i for i in range(5)]
for name, z, yaw in RACKS:
    add(P(f"rack_{name}_west", "freight_rack", BAYS[0], z, rep=(6, 1, 2.75, 0)), P(f"rack_{name}_east", "freight_rack", BAYS[6], z, rep=(5, 1, 2.75, 0)))
    for i, x in enumerate(BAYS):
        if i % 2 == 0: sign(f"rack_{name}_{i + 1}", x + 1.37, z + (0.6 if yaw == 0 else -0.6), yaw, 4.45, f"{name.upper()}{i + 1}", width=0.55, height=0.32)
LEVEL = {0: 0.0, 1: 1.75, 2: 3.5}
import random
dice = random.Random(12)
number, put = 101, 0
ORDERED = {214: ("reels", "d", 3, 0, -0.63), 117: ("crate", "b", 1, 1, 0.63), 308: ("drums", "a", 6, 0, 0.63)}
taken = {(r_, b_, l_, s_) for _, r_, b_, l_, s_ in ORDERED.values()} | {("c", 2, 1, -0.63), ("c", 2, 1, 0.63), ("b", 4, 2, -0.63), ("b", 4, 2, 0.63)}
for n, (load, r_, b_, l_, s_) in ORDERED.items():
    z = dict((a, c) for a, c, _ in RACKS)[r_]
    add(P(f"pallet_{n}", "freight_pallet", BAYS[b_ - 1] + s_, z, y=LEVEL[l_], cargo=load, number=n))
for name, z, yaw in RACKS:
    for i, x in enumerate(BAYS):
        for l_ in range(3):
            for s_ in (-0.63, 0.63):
                if (name, i + 1, l_, s_) in taken or dice.random() > (0.42 if l_ else 0.36): continue
                while number in ORDERED: number += 1
                add(P(f"pallet_{number}", "freight_pallet", round(x + s_, 3), round(z + dice.uniform(-0.03, 0.03), 3), round(dice.uniform(-2, 2), 1), y=LEVEL[l_], cargo=dice.choice(["crates", "crate", "drums", "sacks", "cartons", "cartons", "reels"] + (["tarp"] if l_ < 2 else [])), number=number))
                number += 1; put += 1
print(put, "pallets on racks")
SCALE, DOCK3, DOCK4 = (24.0, 0.5), (32.0, 19.0), (39.0, 19.0)
add(P("forklift", "freight_forklift", 30.6, -3.6, 90), P("fork_bay", "freight_bay_lines", 31.3, -3.6, 90), P("platform_scale", "freight_platform_scale", *SCALE), P("order_board", "freight_order_board", 32.2, 8.85, 180, y=1.3), P("foreman_desk", "freight_desk", 28.6, 7.9, 0), P("foreman_chair", "freight_chair", 28.6, 8.6, 180), P("foreman_phone", "freight_telephone", 29.1, 7.9, 190, y=0.76), P("foreman_lamp", "desk_lamp", 28.05, 7.95, 160, y=0.76),
    P("ware_tube", "freight_tube_tall", 30.4, 8.86, 180, number=3, ceiling=5.0), P("ware_tube_glass", "freight_tube_glass", 30.4, 8.86, 180), P("ware_fire", "freight_fire_point", 12.14, -4.5, 90, y=0.7), P("torch_ware", "basement_torch", 24.4, 8.88, 180, y=1.4),
    P("pallet_loose_1", "freight_pallet", 34.6, -2.4, 8, cargo="none", number=901), P("pallet_loose_2", "freight_pallet", 34.6, -2.4, 3, y=0.14, cargo="none", number=902), P("pallet_loose_3", "freight_pallet", 34.55, -2.42, 11, y=0.28, cargo="none", number=903),
    P("pallet_loose_4", "freight_pallet", 27.2, -9.0, 5, cargo="crates", number=904), P("pallet_loose_5", "freight_pallet", 17.2, -8.6, -12, cargo="tarp", number=905), P("pallet_loose_6", "freight_pallet", 34.0, -8.8, 0, cargo="cartons", number=906),
    P("ware_columns", "freight_column_tall", 18.2, -10.6, rep=(2, 1, 19.8, 0)), P("ware_columns_south", "freight_column_tall", 18.2, 1.4, rep=(2, 1, 17.6, 0)), P("ware_columns_east", "freight_column_tall", 41.0, -27.4), P("ware_columns_west", "freight_column_tall", 18.2, -27.4),
    P("ware_drums", "freight_drum_blue", 13.0, 7.6, rep=(3, 1, 0.62, 0)), P("ware_drums_b", "freight_drum_red", 13.3, 7.05, rep=(2, 1, 0.62, 0)), P("ware_tyres", "freight_tyres", 33.6, 8.3), P("ware_parts", "freight_parts_cart", 25.8, 8.3), P("ware_crates", "freight_crate_pile", 13.4, -28.8, 20),
    P("hand_truck_ware", "freight_hand_truck", 16.4, -13.2, 110, size=[0.6, 1.1, 0.7], carries=False), P("keep_clear_stair", "freight_keep_clear", 38, -27.95), P("ware_bench", "freight_bench", 44.4, -29.5), P("ware_parcel", "freight_loose", 28.9, 7.75, 170, y=0.765, goods="theater"))
sign("sign_ware", 12.14, 6.9, 90, 3.4, "WAREHOUSE", small="FORKLIFTS.  SOUND HORN AT DOORS", width=3.4, height=0.7); sign("sign_racks", 38.2, -13.0, 0, 5.2, "RACKS A TO D", small="YELLOW SHELF: SECOND.  RED SHELF: THIRD", width=3.0, height=0.6, hangs=1.9); sign("sign_belt_end", 12.14, -16.0, 90, 2.1, "FROM PARCELS", width=1.4, height=0.28); sign("sign_ware_stairs", 38, -29.86, 0, 2.7, "STAIRS UP TO PARKING", width=2.2, height=0.36)
sign("sign_dock_west", 20, 8.86, 180, 4.75, "LOADING DOCK", width=3.0, height=0.5); sign("sign_dock_east", 36, 8.86, 180, 4.75, "LOADING DOCK", width=3.0, height=0.5)
note("note_forklift", "forklift", 28.9, 8.86, 180, 1.7, True); note("note_foreman", "foreman", 28.4, 7.7, 175, 0.765); note("note_scale", "scale", 24.0, -0.47, 0, 1.12, True)
bell("ware_lamp", 21.5, -26.8, 7.6, 3.0, 15, rep=(3, 1, 15, 0)); bell("ware_lamp_b", 21.5, -19.8, 7.6, 3.2, 15, rep=(3, 1, 15, 0)); bell("ware_lamp_c", 21.5, -11.0, 7.6, 3.4, 16, rep=(3, 1, 15, 0)); bell("ware_lamp_d", 19.5, 1.0, 7.6, 3.0, 15, rep=(2, 1, 13, 0))
for i, (x, z, yaw) in enumerate([(12.14, -14, 90), (12.14, 1.2, 90), (26.8, 8.86, 180), (33.0, -29.86, 0), (50, -29.86, 0), (57.86, -12, -90)]): emergency(f"ware_{i}", x, z, yaw)

# The mezzanine, its stairs and the hoist
MEZZ, UP = [44.0, -6.0, 57.9, 8.88], 3.8
extra["landings"] = [landing("mezzanine", MEZZ, UP, "basement_plate"), landing("hoist_sill", [43.86, 1.8, 44.0, 4.2], UP, "basement_plate")]
extra["stairs"] = [stairs("mezz_stairs", 37.4, -5.2, -90, 1.3, UP, 6.6, "basement_plate", rail=kit.GREEN)]
extra["rails"] = [rail("mezz_north", [44.0, -6.0], [57.9, -6.0], kit.GREEN, y=UP), rail("mezz_west_a", [44.0, -4.5], [44.0, 1.7], kit.GREEN, y=UP), rail("mezz_west_b", [44.0, 4.3], [44.0, 8.8], kit.GREEN, y=UP)]
add(P("hoist", "freight_hoist", 42.62, 3.0, rise=UP, upper_side=1.0), P("mezz_posts", "freight_mezz_post", 44.3, -5.7, rep=(3, 2, 6.6, 7.2)), P("mezz_beams", "freight_mezz_beam", 51, -5.9, rep=(1, 3, 0, 7.3)))
sign("sign_hoist", 42.62, 4.4, 0, 2.95, "HOIST", small="NO RIDERS", width=1.4, height=0.36)
for i, (letter, x, z, yaw) in enumerate([("s", 46.0, 8.4, 176), ("k", 47.3, 8.3, 184), ("y", 48.6, 8.4, 178), ("r", 50.0, 8.35, 182), ("i", 51.0, 8.4, 180), ("s", 52.0, 8.3, 175), ("e", 53.2, 8.4, 180), ("e", 54.6, 7.4, 140)]):
    add(P(f"letter_{i}", "freight_letter_" + letter, x, z, yaw, y=UP))
add(P("mezz_desk", "freight_desk", 46.2, -4.6, 0, y=UP), P("mezz_chair", "freight_chair", 46.2, -3.9, 180, y=UP), P("mezz_phone", "freight_telephone", 46.7, -4.6, 170, y=UP + 0.76), P("mezz_crates", "freight_crate_pile", 56.6, -4.6, 0, y=UP), P("mezz_cartons", "freight_cartons_a", 53.4, -4.9, 0, y=UP), P("mezz_cartons_b", "freight_cartons_b", 56.9, 0.6, -90, y=UP), P("mezz_canoe", "freight_canoe", 52.6, 4.6, 86, y=UP), P("mezz_horse", "freight_rocking_horse", 49.6, 2.2, 215, y=UP), P("mezz_sofa", "freight_sofa", 47.0, 0.4, 90, y=UP),
    P("mezz_mannequin", "freight_mannequin", 55.6, 5.4, -120, y=UP, hat="fedora"), P("mezz_mannequin_b", "freight_mannequin", 56.4, 6.0, -100, y=UP, hat="cap"), P("mezz_crate_a", "freight_crate", 50.6, -1.4, 15, y=UP, inside="trumpet", mark="BALLROOM"), P("ticket_mezz", "freight_claim", 46.0, -4.65, 160, y=UP + 0.765, number="1114"), P("mezz_coats", "freight_coats", 53.6, 1.8, 0, y=UP), P("mezz_tree", "freight_holiday_tree", 48.4, 5.6, y=UP))
note("note_letters", "letters", 45.8, -4.4, 190, UP + 0.765)
sign("sign_letters", 51.0, 8.72, 180, UP + 2.35, "SPARE LETTERS", small="FOR THE ROOF SIGN", width=3.0, height=0.5)
bulb("mezz_bulb", 47, -3.4, 7.6, 1.4, 9, long=True, rep=(2, 2, 7.0, 7.6))
# Under it: the crate cage
add(P("crowbar", "freight_crowbar", 53.0, 8.86, 180, y=1.35), P("crate_a", "freight_crate", 48.2, 7.6, 172, inside="hand", mark="MUSEUM"), P("crate_b", "freight_crate", 50.4, 7.8, 186, inside="brick", mark="THIS SIDE UP"), P("crate_c", "freight_crate", 55.6, 7.6, 200, inside="clock", mark="A. VOSS"), P("crate_d", "freight_crate", 56.6, 2.6, -90, inside="slip", mark="EMPTY"), P("crate_e", "freight_crate", 56.7, -1.2, -84, inside="bones", mark="9 OF 9"),
    P("under_crates", "freight_crate_pile", 56.4, 5.0, 90), P("under_drums", "freight_drum_red", 46.0, 8.3, rep=(2, 1, 0.62, 0)), P("under_workbench", "freight_sort_table", 51.7, 1.8, 90), P("under_stool", "freight_stool", 50.8, 2.3), P("under_cartons", "freight_cartons_b", 56.8, -4.4, -90), P("under_tyres", "freight_tyres", 45.4, 7.0))
sign("sign_crates", 52.9, 8.86, 180, 2.35, "UNOPENED", small="CROWBAR ON THE WALL", width=1.8, height=0.4)
note("note_crates", "crates", 51.7, 1.4, 75, 0.917)
bulb("under_bulb", 48, -2.6, 3.55, 0.9, 7, rep=(2, 2, 6.4, 7.6)); emergency("mezz", 57.86, 3.8, -90)

# ---- Loading dock ----
DOORS = [(18, "jam"), (25, "truck"), (32, "brick"), (39, "jam"), (45, "truck")]
for i, (x, kind) in enumerate(DOORS):
    add({**P(f"dock_door_{i + 1}", "freight_dock_door", x, 21.72, 180), "set": {"kind": kind, "number": i + 1}})
    if kind == "brick": add(P("dock_brick", "freight_behind_brick", x, 21.89, 180)); sign("dock_brick_words", x, 21.85, 180, 1.55, "CLOSED 1938", font="hand", painted=True, width=2.2, height=0.36, ink="ddd6c4")
    if kind == "jam": add(P(f"dock_dark_{i + 1}", "freight_behind_dark", x, 21.89, 180))
    if i in (0, 2, 3): add(P(f"dock_spot_{i + 1}", "freight_spot", x, 19.0))
add(P("dock_columns", "freight_column_dock", 15.5, 11.6, rep=(4, 1, 10.4, 0)), P("dock_cart", "freight_mail_cart", 15.0, 18.4, 200), P("hand_truck_dock", "freight_hand_truck", 28.6, 20.6, 160, size=[0.6, 1.1, 0.7], carries=False), P("dock_crates", "freight_crate_pile", 48.6, 10.2, 90), P("dock_cartons", "freight_cartons_a", 28.6, 9.8), P("dock_blankets", "freight_moving_blankets", 41.9, 20.8, 10), P("dock_drums", "freight_drum_blue", 13.0, 20.8, rep=(2, 1, 0.62, 0)),
    P("dock_tube", "freight_tube_tall", 47.6, 9.14, 0, number=4, ceiling=5.0), P("dock_tube_glass", "freight_tube_glass", 47.6, 9.14, 0), P("dock_bench", "freight_bench", 30.4, 9.6), P("dock_fire", "freight_fire_point", 12.14, 12.6, 90, y=0.7), P("torch_dock", "basement_torch", 44.6, 9.14, 0, y=1.4), P("dock_tyres", "freight_tyres", 41.4, 10.0), P("dock_pallet", "freight_pallet", 21.2, 12.6, 20, cargo="sacks", number=907), P("dock_pallet_b", "freight_pallet", 36.4, 17.6, -6, cargo="crates", number=309))
sign("sign_dock", 31, 21.84, 180, 3.75, "RECEIVING", small="ALL DOORS CLOSED UNTIL FURTHER NOTICE", width=3.4, height=0.7)
note("note_dock", "dock", 29.0, 9.14, 0, 1.6, True)
bell("dock_lamp", 18, 15.6, 5.0, 2.2, 11, short=True, c=COOL, rep=(5, 1, 6.9, 0)); emergency("dock_w", 12.14, 19.4, 90); emergency("dock_n", 28, 9.14, 0); emergency("dock_e", 49.86, 20.4, -90)
# Truck two: crates. Truck five: somebody's front room, exactly as it was.
add(P("truck_two_side", "freight_truck_side", 23.82, 23.1, 90, rep=(1, 4, 0, 1.93)), P("truck_two_side_b", "freight_truck_side", 26.18, 23.1, -90, rep=(1, 4, 0, 1.93)), P("truck_two_cartons", "freight_cartons_a", 24.8, 29.2, 180), P("truck_two_sacks", "freight_sacks", 25.6, 27.2, 80), P("ticket_truck", "freight_claim", 24.35, 28.35, 40, y=0.012, number="0932"), P("truck_two_blankets", "freight_moving_blankets", 24.3, 25.0, 90))
add(P("truck_five_rug", "freight_rug", 45.0, 27.9), P("truck_five_sofa", "freight_sofa", 45.0, 30.35, 180), P("truck_five_lamp", "freight_floor_lamp", 44.05, 30.5), P("truck_five_plant", "small_plant", 45.95, 28.9, y=0.0), P("truck_five_picture", "freight_oversize_mirror", 43.84, 28.4, 90), P("truck_five_side", "freight_truck_side", 43.82, 23.6, 90, rep=(1, 2, 0, 2)), P("truck_five_side_b", "freight_truck_side", 46.18, 23.6, -90, rep=(1, 2, 0, 2)), P("truck_five_radio", "freight_radio", 45.9, 27.5, -90, y=0.6), P("truck_five_table", "freight_drum_side", 45.9, 27.5))
note("note_truck", "truck", 45.0, 28.0, 10, 0.02)
bulb("truck_two_bulb", 25, 26.4, 2.6, 0.55, 5.5); lights.append(Lt("truck_five_light", 44.05, 30.3, 1.6, e=0.9, r=6, c="#ffcf8a", panel=False)); bulb("truck_five_bulb", 45, 23.8, 2.6, 0.3, 4)
# Dock office and the drivers' waiting room
add(P("dockoff_desk", "freight_desk", 54.6, 11.6, 90), P("dockoff_chair", "freight_chair", 55.5, 11.6, -90), P("dockoff_visitor", "freight_chair", 53.4, 12.2, 80), P("dockoff_phone", "freight_telephone", 54.6, 11.1, -70, y=0.76), P("dockoff_board", "freight_noticeboard", 54.4, 9.14, 0, y=1.1), P("dockoff_case", "freight_case_small", 57.6, 13.4, -90), P("dockoff_lamp", "desk_lamp", 54.75, 12.2, -110, y=0.76), P("dockoff_plant", "tall_plant", 55.9, 14.3), P("dockoff_coats", "freight_mannequin", 57.3, 9.8, -45, hat="cap"))
note("note_ledger_dock", "dock_ledger", 54.6, 11.6, -84, 0.765); note("note_calls", "calls", 54.0, 9.18, 0, 1.62, True); note("note_route", "route", 54.9, 9.18, 0, 1.64, True)
bulb("dockoff_bulb", 54.4, 11.8, 3.0, 0.9, 7, long=True); emergency("dockoff", 57.86, 11.2, -90)
add(P("wait_benches", "freight_bench", 52.0, 21.4, 180, rep=(3, 1, 2.0, 0)), P("wait_bench_b", "freight_bench", 57.4, 18.4, -90), P("wait_urn_table", "freight_urn_table", 54.0, 15.42, 0), P("wait_urn", "freight_urn", 54.1, 15.42, 0, y=0.9), P("wait_clock", "wall_clock", 57.86, 20.6, -90, y=2.2), P("wait_magazine", "magazine_vantage", 53.4, 15.4, 20, y=0.905), P("wait_mannequin", "freight_mannequin", 57.2, 21.3, -150, hat="fedora"), P("wait_plant", "tall_plant", 51.0, 15.8), P("wait_ball", "freight_loose", 52.05, 21.3, 180, y=0.48, goods="garden"))
sign("sign_wait", 54, 21.86, 180, 2.1, "DRIVERS WAIT HERE", small="YOUR TRUCK WILL BE CALLED", width=2.6, height=0.46)
bulb("wait_bulb", 54, 18.4, 3.0, 0.8, 7, rep=(1, 1, 0, 0)); emergency("wait", 50.14, 20.6, 90)

for w_ in walls: # Openings have to come in order.
    if "openings" in w_: w_["openings"].sort(key=lambda o: o["at"])

# ---- The shipping orders ----
at = lambda x, y, z, nx, nz: dict(at=[x, y, z], near=[nx, nz])
rack_at = lambda r_, b_, l_: at(BAYS[b_ - 1], LEVEL[l_], dict((a, c) for a, c, _ in RACKS)[r_], 1.35, 0.55)
orders = [
    dict(number="7714", hint="Pallet numbers are on their sides. Rack letters are above the racks.", say="Order filled. A door is opening on the dock.", lines=[
        dict(pallet=214, text="Pallet 214: floor scale", **at(SCALE[0], 0.03, SCALE[1], 0.7, 0.7)), dict(pallet=308, text="Pallet 308: rack C2, yellow", **rack_at("c", 2, 1)), dict(pallet=117, text="Pallet 117: dock 3", **at(DOCK3[0], 0, DOCK3[1], 0.75, 0.75))]),
    dict(number="7715", hint="The third shelf is the red one.", say="Order filled.", lines=[
        dict(pallet=214, text="Pallet 214: rack B4, red", **rack_at("b", 4, 2)), dict(pallet=309, text="Pallet 309: floor scale", **at(SCALE[0], 0.03, SCALE[1], 0.7, 0.7)), dict(pallet=117, text="Pallet 117: dock 1", **at(18.0, 0, 19.0, 0.75, 0.75))]),
    dict(number="7716", hint="There is no pallet to move. Stand at dock 4 for a moment.", say="Order filled.", lines=[dict(pallet=0, text="Inspect dock 4: stand at the door", **at(DOCK4[0], 0, DOCK4[1], 0.75, 0.75))]),
]
(R / "data/basement_freight/orders.json").write_text(json.dumps(dict(orders=orders), indent="\t") + "\n")

# ---- A few props that only this layout needs ----
file = R / "data/props/freight.json"
text = json.loads(file.read_text())
text["props"].update({
    "freight_sort_stand": prop([hit(.5, .9, .4, 0, 0, 0), b(.5, .84, .4, 0, .06, 0, kit.GREEN, r=.008), b(.46, .06, .36, 0, 0, 0, kit.DARK), b(.54, .03, .44, 0, .9, 0, kit.OAK, r=.008), b(.56, .012, .46, 0, .908, 0, kit.DARK, r=.004), b(.53, .004, .43, 0, .9282, 0, kit.OAK),
        b(.42, .2, .014, 0, .64, .204, kit.GREEN, r=.004), b(.12, .022, .018, 0, .755, .218, kit.DARK, r=.006), b(.42, .5, .012, 0, .1, .203, kit.GREEN, r=.004), b(.34, .42, .008, 0, .14, .21, kit.GREEN, r=.003), b(.016, .1, .018, .17, .42, .22, kit.DARK, r=.006)], merge=True),
    "freight_umbrella_stand": prop([lathe([[.15, 0], [.17, .02], [.17, .55], [.155, .55], [.15, .06], [0, .06]], 0, 0, 0, kit.BRASS)] + [hit(.34, .6, .34, 0, 0, 0)] + [lathe([[.168, 0], [.186, .006], [.186, .022], [.168, .028], [.168, 0]], 0, y, 0, kit.BRASS) for y in (0, .14, .522)], [thing("umbrella_" + ["black", "red", "green"][i % 3], .07 * (i % 3 - 1), .52, .06 * (i // 3 - .5), turn=[6 * (i // 3 * 2 - 1), i * 70, 90 + 5 * (i % 3 - 1)]) for i in range(5)], merge=True),
    "freight_oversize_mirror": prop([b(.98, 1.5, .03, 0, .55, .0, "#7a5a34 r0.5 m0.3"), b(.84, 1.36, .035, 0, .62, .0, "#aab4b2 r0.04 m1")]),
    "freight_oversize_bust": prop([hit(.45, 1.3, .45, 0, 0, 0), b(.4, .9, .4, 0, 0, 0, "#d8cfb8 r0.8"), b(.46, .05, .46, 0, .9, 0, "#d8cfb8 r0.8")], [model("marble_bust_01", 0, .97, 0)]),
    "freight_suitcases": prop([hit(.8, .74, .5, 0, 0, 0)], [thing("trunk_brown", scale=.95), thing("suitcase_blue", .03, .52, .19, turn=[-90, 9, 0], scale=1.05), thing("suitcase_tan", -.02, .7, .17, turn=[-90, -12, 0])], merge=True),
    "freight_cellos": prop([hit(1.7, 1.2, .4, 0, 0, 0)], [thing(["cello_case", "cello_case_brown", "cello_case"][i], -.56 + .56 * i, 0.0, 0.06, turn=[-7, 6 * i - 6, 0]) for i in range(3)], merge=True),
    "freight_step_ladder": prop([tube([[x, 0, .3], [x, 1.5, -.05]], .02, kit.OAK) for x in (-.24, .24)] + [tube([[x, 0, -.45], [x, 1.5, -.08]], .018, kit.OAK) for x in (-.22, .22)] + [b(.48, .025, .12, 0, .27 * i, .3 - .063 * i, kit.OAK) for i in range(1, 6)] + [hit(.5, 1.4, .6, 0, 0, 0)], merge=True),
    "freight_mezz_post": prop([s(.16, 3.65, .16, 0, 0, 0, kit.GREEN), b(.3, .02, .3, 0, 0, 0, kit.DARK), *[b(.17, .15, .17, 0, .02 + i * .3, 0, kit.ORANGE) for i in range(4)]], merge=True),
    "freight_mezz_beam": prop([b(13.8, .16, .14, 0, 3.46, 0, kit.GREEN)]),
    "freight_drum_side": prop([hit(.5, .6, .5, 0, 0, 0), # A cable reel stood on end, used as a table
        cyl(.5, .032, 0, 0, 0, kit.OAK), cyl(.5, .032, 0, .568, 0, kit.OAK), cyl(.26, .536, 0, .032, 0, "#6d5534 r0.9"), *[cyl(.285, .014, 0, y, 0, "#8a7a58 r0.95") for y in (.1 + .03 * i for i in range(13))],
        *[cyl(.03, .008, .19 * math.cos(math.tau * i / 6), .6, .19 * math.sin(math.tau * i / 6), kit.DARK) for i in range(6)], cyl(.09, .006, 0, .6, 0, kit.DARK)], merge=True),
    "freight_holiday_tree": prop([hit(1.0, 2.0, 1.0, 0, 0, 0)], [thing("tree", scale=1.18)], merge=True),
})
wprops("freight", text["props"], apart=True)
props = [p for p in props if p]
basement_floor(ID, 3.2, rooms, walls, props, lights, **extra)

V = lambda name, x, z, yaw, pitch=-4, y=1.67, **k: {"name": f"{ID}_{name}", "level": -3, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
views([
    V("dispatch", 0, 2.6, 180), V("break", 7.2, 21.0, 40, -8), V("mail", -9.5, 3.0, 118), V("mail_west", -36.8, 3.2, -130, -6), V("sorting", -24, 4.3, 0, 0), V("cage", -13.0, 14.6, 150, -6), V("dead", -39.0, 2.4, 110), V("office", -39.2, 12.0, 145, -8),
    V("west_corridor", -10, 0.6, 0), V("showcase", -14.6, -6.5, -90, -14), V("canceler", -24.6, 9.3, -25, -14), V("counter", -17.4, -6.3, 86, -8), V("aisle_end", -119.2, -15.55, 90, -12), V("claims", -12.6, -1.4, 62), V("intake", -23.4, -1.6, -30, -6), V("oversize", -12.8, -17.2, 75), V("oversize_b", -23.2, -27.6, -130, -6),
    V("stacks", -25.4, -0.6, 58), V("stacks_one", -27.0, -0.6, 90, -2), V("stacks_deep", -28.6, round(AISLES[8], 2), 90, -2), V("stacks_far", -54.6, -28.9, -90), V("shelf", -31.2, round(AISLES[7] + 0.45, 2), 0, -14), V("behind", -57.2, -29.0, 178), V("twelve", -60.2, -15.55, 90, -2),
    V("parcels", -7.0, -6.6, -38, -4), V("parcels_in", 0, -21.0, 180, -6), V("packing", -0.2, -12.6, 0, -18), V("corridor", 10, 20, 0),
    V("warehouse", 12.8, -11, -72, 2), V("warehouse_south", 20, 6.6, -40, 4), V("forklift", 27.6, -1.2, -48, -14), V("racks", 38, -20.0, 80, 6), V("mezzanine", 45, 7.4, -50, -8, y=5.47), V("mezz_view", 44.8, -5.0, 60, -14, y=5.5), V("under_mezz", 45.2, -3.4, -135, -6), V("hoist", 39.4, 7.0, -48, 4),
    V("dock", 13.4, 11.0, -108, -2), V("dock_east", 48.6, 11.6, 120, -4), V("truck_five", 45, 21.0, 180, -4), V("truck_two", 25, 21.0, 180, -4), V("dock_office", 50.6, 10.6, -118, -10), V("waiting", 51.2, 21.0, -55, -8),
], ID + "_")
path = R / "data/views.json"
text = path.read_text()
route = {"name": ID, "level": -3, "seconds": 24, "path": [[0, 1.67, 3, 180], [-9.6, 1.67, 6.4, 100], [-20, 1.67, 6.5, 120], [-9.8, 1.67, -4, 60], [-15, 1.67, -20, 60], [-25.5, 1.67, -12, 90], [-40, 1.67, -9.3, 90], [-7, 1.67, -12, -60], [10, 1.67, -11, -90], [20, 1.67, -9, -60], [45, 5.5, -4.6, 60], [30, 1.67, 14, -90]]}
lines = [l for l in text.split("\n")]
data = json.loads(text)
if not any(r_["name"] == ID for r_ in data["routes"]):
    i = max(k for k, l in enumerate(lines) if l == "    }")
    lines[i] += ","
    lines[i + 1:i + 1] = ["    {", f'      "name": "{ID}",', '      "level": -3,', '      "seconds": 24,', '      "path": ' + json.dumps(route["path"]), "    }"]
    json.loads("\n".join(lines)); path.write_text("\n".join(lines))
