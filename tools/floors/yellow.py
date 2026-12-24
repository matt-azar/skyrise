#!/usr/bin/env python3
"""Lays out the thirteenth floor. Run it, then scripts/generate --floor=yellow.

The walls and what can move are in yellow_plan.py. This file has the lights, the things
and their places, and writes data/floors/yellow.json, data/props/yellow.json and
data/yellow/plan.json. `--check` also counts the arrangements.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from floor_kit import *
import yellow_plan as plan

WALL, CARPET, CEILING = "yellow_wall", "yellow_carpet", "yellow_ceiling"

# --- Lights: x, z, 1 if along z, then how bright. All on the ceiling's grid of 0.6 m.
fixtures = []


def troffer(bay, x, z, turn=0, level=1.0, other=None, failing=False):
    def snap(x, z, turn):
        a, b_ = (round(x / 0.6) * 0.6, (round(z / 0.6 - 0.5) + 0.5) * 0.6) if not turn else ((round(x / 0.6 - 0.5) + 0.5) * 0.6, round(z / 0.6) * 0.6)
        return [round(a, 3), round(b_, 3), turn]
    one = {"bay": bay, "level": level, "places": [snap(x, z, turn)] + ([snap(*other)] if other else [])}
    if failing:
        one["failing"] = True
    fixtures.append(one)


for x in (-5.4, -1.8, 1.8, 5.4):
    for z in (2.7, 5.7, 8.1):
        troffer("hall", x, z, other=(-1.8, 6.3, 1) if (x, z) == (-1.8, 5.7) else None)
troffer("hall", -4.2, -0.9)
troffer("hall", 3.6, -0.9, other=(3.0, -1.5, 1))
for i, x in enumerate((-18.6, -15.0, -11.4, -8.4)):
    for j, z in enumerate((2.7, 6.3, 9.9, 13.5)):
        level = 0.0 if (i, j) in ((0, 3), (1, 3)) else 0.35 if (i, j) in ((0, 2), (2, 3)) else 1.0
        troffer("field", x, z, level=level, other=(-15.0, 7.5, 1) if (i, j) == (1, 1) else (-11.4, 3.9, 0) if (i, j) == (2, 0) else None)
for x, z in ((-18.0, -13.5), (-13.8, -13.5), (-18.0, -9.9), (-13.8, -9.9)):
    troffer("nw", x, z, other=(-14.4, -10.5, 1) if (x, z) == (-13.8, -9.9) else None)
for x, z in ((-18.0, -6.3), (-13.2, -6.3), (-19.2, -3.3), (-13.2, -2.7), (-17.4, -0.3), (-13.2, -0.3), (-9.0, -1.5)):
    troffer("west", x, z, 1 if x == -19.2 else 0, other=(-8.4, -1.8, 1) if x == -9.0 else None)
for x, z in ((-10.2, -9.9), (-5.4, -9.9), (-1.2, -9.9), (1.2, -9.3), (-10.2, -6.3), (-6.6, -4.2), (-3.0, -5.1), (-0.6, -5.7)):
    troffer("north_west", x, z, level=0.4 if (x, z) == (1.2, -9.3) else 1.0, other=(-5.4, -9.0, 1) if x == -5.4 else None)
for x, z in ((5.4, -9.9), (10.2, -9.9), (3.6, -5.1), (7.8, -5.1), (10.8, -5.1)):
    troffer("north_east", x, z, other=(9.6, -9.0, 1) if (x, z) == (10.2, -9.9) else None)
for x, z in ((13.8, -6.9), (18.0, -7.5), (13.8, -4.2), (18.6, -4.5)):
    troffer("back", x, z, level=0.4 if x == 13.8 and z == -4.2 else 1.0)
for x, z in ((9.0, -1.5), (11.4, 1.5), (15.0, -1.5), (18.0, 0.9), (9.0, 1.5)):
    troffer("east", x, z, level=0.0 if (x, z) == (9.0, 1.5) else 1.0)
for x, z in ((9.0, 4.2), (12.0, 7.5), (8.4, 7.5), (15.6, 4.5), (18.6, 7.5)):
    troffer("east", x, z, failing=(x, z) == (12.0, 7.5), other=(15.0, 7.2, 1) if x == 15.6 else None)
for x, z in ((-5.4, 12.3), (-4.2, 10.5), (1.2, 12.3), (-1.2, 10.5), (6.0, 12.3), (4.8, 10.5), (9.6, 11.1), (12.6, 12.3), (15.6, 12.3), (18.6, 12.3)):
    troffer("south", x, z, level=0.4 if x == 4.8 else 1.0, other=(5.4, 14.1, 0) if x == 4.8 else None)
for k in range(4): # Exactly the same in each turn of the corridor.
    troffer("loop", -12 + 6 * k + 0.6, -14.1)
    troffer("loop", -12 + 6 * k + 3.6, -12.9)

bays = sorted({f["bay"] for f in fixtures})

# --- What moves besides the panels
movers = {
    "mover_hall": {"size": [0.5, 0.5], "places": [[1.5, 5.4], [-1.5, 6.6], [2.7, 7.2]]},
    "mover_field": {"size": [0.5, 0.5], "places": [[-9.9, 8.1], [-10.5, 10.2]]},
    "mover_east": {"size": [0.5, 0.5], "places": [[16.8, 6.0], [15.9, 7.2]]},
    "mover_low": {"size": [3.8, 0.2], "low": True, "places": [[-13.5, 12.6], [-14.7, 10.2]]},
}
plan.columns = [c for c in plan.columns if [c[0], c[1]] not in [m["places"][0] for m in movers.values()]]
plan.low = [l for l in plan.low if l[1] != 12.6]

# --- Props
props = {
    "yellow_floor": prop([], script="yellow/floor", merge=False),
    "yellow_table": prop([
        b(1.83, 0.028, 0.75, 0, 0.71, 0, "yellow_laminate", r=0.008), b(1.8, 0.03, 0.02, 0, 0.68, 0.34, "yellow_steel"), b(1.8, 0.03, 0.02, 0, 0.68, -0.34, "yellow_steel"),
        *[cyl(0.028, 0.70, x, 0, z, "yellow_steel") for x in (-0.78, 0.78) for z in (-0.3, 0.3)],
        *[b(0.02, 0.02, 0.6, x, 0.12, 0, "yellow_steel") for x in (-0.78, 0.78)], hit(1.83, 0.74, 0.75, 0, 0, 0)]),
    "yellow_rack": prop([
        b(0.5, 0.03, 0.62, 0, 0.085, 0, "yellow_steel"), *[cyl(0.06, 0.06, x, 0, z, "yellow_black") for x in (-0.2, 0.2) for z in (-0.27, 0.27)],
        *[tube([[x, 0.1, z], [x, 1.02, z]], 0.012, "yellow_steel") for x in (-0.245, 0.245) for z in (-0.3, 0.3)],
        tube([[-0.245, 1.02, -0.3], [0.245, 1.02, -0.3]], 0.012, "yellow_steel"), hit(0.52, 1.0, 0.64, 0, 0, 0)], script="yellow/chair_rack"),
    "yellow_armchair": prop([
        b(0.80, 0.26, 0.78, 0, 0.12, 0, "yellow_cloth", r=0.05), b(0.56, 0.17, 0.60, 0, 0.33, 0.07, "yellow_cloth", r=0.07),
        b(0.60, 0.62, 0.20, 0, 0.38, -0.29, "yellow_cloth", r=0.08, turn=[-10, 0, 0]),
        b(0.16, 0.46, 0.74, -0.35, 0.14, 0.02, "yellow_cloth", r=0.07), b(0.16, 0.46, 0.74, 0.35, 0.14, 0.02, "yellow_cloth", r=0.07),
        *[cyl(0.04, 0.12, x, 0, z, "yellow_oak") for x in (-0.33, 0.33) for z in (-0.32, 0.32)], hit(0.84, 0.44, 0.8, 0, 0, 0)],
        seats=[{"at": [0, 0.50, 0.06], "yaw": 0, "size": [0.84, 1.0, 0.84]}]),
    "yellow_side_table": prop([
        cyl(0.46, 0.022, 0, 0.53, 0, "yellow_oak"), cyl(0.035, 0.52, 0, 0.015, 0, "yellow_oak"), cyl(0.28, 0.018, 0, 0, 0, "yellow_oak"), hit(0.4, 0.55, 0.4, 0, 0, 0)]),
    "yellow_rug": prop([b(2.6, 0.012, 1.9, 0, 0, 0, "yellow_cloth"), b(2.3, 0.0135, 1.6, 0, 0, 0, "#8a4a2c r1.0"), b(2.1, 0.015, 1.4, 0, 0, 0, "yellow_cloth")]),
    "yellow_grille": prop([b(0.6, 0.35, 0.012, 0, 0, 0.006, "yellow_trim"), *[b(0.54, 0.012, 0.012, 0, 0.03 + i * 0.026, 0.012, "yellow_putty", turn=[35, 0, 0]) for i in range(12)], b(0.54, 0.31, 0.002, 0, 0.02, 0.0125, "yellow_black")]),
}
for id, script in {"switch": 0, "thermostat": 0, "phone": 0, "kit": 0, "clipboard": 0, "socket": 0, "swatches": 0, "guest_book": 0, "tape_player": 0,
                   "chair": 0, "picture": 0, "exit_sign": 0, "lamp": 0, "lift": 0, "drip": 0, "clock": 0, "suite_sign": 0, "brick_door": 0, "leaf_door": 0}.items():
    props["yellow_" + id] = prop([], script="yellow/" + id, merge=False)
props["yellow_lamp"]["boxes"] = [hit(0.24, 1.5, 0.24, 0, 0, 0)]
props["yellow_lift"]["boxes"] = [hit(1.4, 2.3, 0.05, 0, 0, 0.03)]
wprops("yellow", props)

T = 0.752 # The top of the folding table.
things = [
    P("yellow", "yellow_floor", 0, 0),
    # The open house, along the far wall of the hall
    P("table", "yellow_table", -2.3, 8.45, 180), P("guest_book", "yellow_guest_book", -1.72, 8.42, 180, y=T),
    P("swatches", "yellow_swatches", -2.28, 8.42, 180, y=T), P("tape_player", "yellow_tape_player", -2.72, 8.35, 170, y=T),
    P("brochure", "document", -3.02, 8.42, 184, y=T, text="yellow/brochure"),
    P("rack", "yellow_rack", 6.45, 3.7, -90),
    P("kit", "yellow_kit", 6.35, 8.35, -90, y=T), P("clipboard", "yellow_clipboard", 6.35, 7.72, -84, y=T),
    P("kit_table", "yellow_table", 6.42, 8.02, -90),
    P("clock", "yellow_clock", 2.4, 8.89, 180, y=2.12),
    P("thermostat", "yellow_thermostat", -6.89, 1.5, 90, y=1.5),
    P("lights_note", "document", 1.98, 1.41, y=1.36, text="yellow/lights", standing=True),
    # Everywhere
    P("phone", "yellow_phone", 19.79, 0.2, -90, y=1.48),
    P("cooler", "kitchen_water_cooler", 11.4, -2.66), P("copier", "copier", 19.4, 5.2, -90),
    P("copier_cups", "yellow_grille", 19.79, 7.6, -90, y=0.25),
    P("brick", "yellow_brick_door", -16.3, -1.8), P("quiet_door", "yellow_leaf_door", 18.5, -9, width=0.95, height=2.1, one_way=True),
    P("picture", "yellow_picture", 13.71, 10.45, 90, y=1.55),
    P("exit_a", "yellow_exit_sign", 13.6, -7.8, y=2.45), P("exit_b", "yellow_exit_sign", -4.6, -1.8, y=2.45, points_left=True), P("exit_c", "yellow_exit_sign", 11.0, 13.2, y=2.3),
    P("lift", "yellow_lift", 0, -11.79), P("drip", "yellow_drip", 10.6, -9.4),
    P("memo", "document", 5.6, -10.52, 8, y=0.0, text="yellow/memo"),
    P("notice_a", "document", 5.88, -3.7, -90, y=1.5, text="yellow/notice", standing=True), P("notice_b", "document", -12.11, -9.6 + 1.5, -90, y=1.5, text="yellow/notice", standing=True),
    # The quiet room
    P("rug", "yellow_rug", 17.6, -12.4), P("armchair", "yellow_armchair", 18.3, -13.3, -28), P("lamp", "yellow_lamp", 19.3, -14.1),
    P("side_table", "yellow_side_table", 19.1, -12.95), P("journal", "document", 19.1, -12.93, -14, y=0.553, text="yellow/journal"),
]
things = [t for t in things if t["id"] != "memo"]
things += [P(f"chair_{i}", "yellow_chair", x, z, yaw) for i, (x, z, yaw) in enumerate([
    (18.9, 12, 90), (-5.4, -9.4, 180), (-13.2, 0.0 - 0.6, 180), (-3.0, -6.6, 180), (-18.7, 13.6, -90), (-18.7, 12.9, -90), (-18.7, 12.2, -90), (5.6, 13.9, 0), (-18.6, -13.9, 180)])]
things += [P("switch_" + bay, "yellow_switch", x, z, yaw, y=1.22, bay=bay) for bay, x, z, yaw in [
    ("hall", 1.7, 1.41, 0), ("field", -7.11, 3.0, -90), ("west", -7.11, 0.45, -90), ("nw", -15.5, -7.61, 180), ("north_west", -8.0, -3.11, 180),
    ("north_east", 7.1, -3.11, 180), ("east", 7.11, 1.0, 90), ("south", -6.89, 10.3, 90), ("back", 13.4, -8.89, 0)]]
things += [P(f"socket_{i}", "yellow_socket", x, z, yaw, y=y) for i, (x, z, yaw, y) in enumerate([
    (-2.11, -0.6, -90, 0.32), (6.89, 2.2, -90, 1.9), (-19.79, 5.9, 90, 0.32), (-19.79, 6.2, 90, 1.05), (-10.2, 1.11, 0, 2.3), (-0.51, 14.0, -90, 0.32),
    (3.31, 10.2, 90, 1.55), (12.89, 1.9, -90, 0.32), (18.4, 2.89, 180, 0.8), (7.4, -11.79, 0, 2.2), (-3.6, -11.79, 0, 0.32), (-10.9, -7.39, 0, 1.2),
    (14.71, -10.4, 90, 0.32), (17.9, 14.79, 180, 0.6), (-17.0, -4.91, 180, 0.15)])]
things += [P(f"suite_{i}", "yellow_suite_sign", x, z, yaw, y=1.55, number=n) for i, (x, z, yaw, n) in enumerate([
    (-6.89, 3.2, 90, 1304), (6.89, 0.3, -90, 1309), (-1.89, 13.0, 90, 1302), (8.51, 11.1, 90, 1307), (-9.0, -7.39, 0, 1312), (12.89, 0.95, -90, 1313), (7.89, -11.4, -90, 1306)])]
things += [P(f"grille_{i}", "yellow_grille", x, z, yaw, y=y) for i, (x, z, yaw, y) in enumerate([
    (-19.79, 9.0, 90, 0.2), (3.6, 14.79, 180, 2.2), (-6.0, -11.79, 0, 2.2), (9.0, -2.89, 0, 0.2)][:3])]

rooms = [room(i, r, CARPET, CEILING) for i, r in {
    "hall": [-7, -3, 7, 9], "field": [-20, 1, -7, 15], "south": [-7, 9, 20, 15], "west": [-20, -7.5, -12, 1], "west_end": [-12, -3, -7, 1],
    "corner": [-20, -15, -12, -7.5], "corridor": [-12, -15, 12, -11.9], "quiet": [12, -15, 20, -9], "back": [12, -9, 20, -3],
    "north_west": [-12, -11.9, 0, -3], "north_east": [0, -11.9, 12, -3], "east": [7, -3, 20, 3], "far_east": [7, 3, 20, 9]}.items()]

plan.find_slots()
walls = [wall(id, a, c, WALL, [gap(n, at, w, h) for _, n, at, w, h in openings] or None) for id, a, c, openings in plan.walls]
props["yellow_column"] = prop([s(0.5, plan.HEIGHT, 0.5, 0, 0, 0, WALL), b(0.524, 0.09, 0.524, 0, 0, 0, "yellow_base")])
things += [P(f"column_{i}", "yellow_column", x, z) for i, (x, z, _) in enumerate(plan.columns)]
for i, (x0, z0, x1, z1) in enumerate(plan.low): # Half walls, with a cap along the top.
    w, d = abs(x1 - x0) + 0.2, abs(z1 - z0) + 0.2
    props[f"yellow_low_{i}"] = prop([s(w, 1.1, d, 0, 0, 0, WALL), b(w + 0.024, 0.09, d + 0.024, 0, 0, 0, "yellow_base"), b(w + 0.04, 0.03, d + 0.04, 0, 1.1, 0, "yellow_trim")])
    things.append(P(f"low_{i}", f"yellow_low_{i}", (x0 + x1) / 2, (z0 + z1) / 2))
wprops("yellow", props)
lights = [Lt(f"tube{i}", f["places"][0][0], f["places"][0][1], 2.45, (1.2, 0.6), 0.36 * f["level"], 4.6, "#fff2cc", panel=False) for i, f in enumerate(fixtures) if f["level"]]
lights.append(Lt("quiet", 19.1, -13.9, 1.5, (0.2, 0.2), 0.5, 5, "#ffbf78", panel=False))

things.append({"id": "liminal_balloon", "kind": "liminal_balloon", "at": [0, 0], "set": {"spots": [[-18.9, 14.2, 0], [6.3, -2.3, 0], [19.2, 8.3, 0], [-11.4, -11.2, 0], [19.2, -3.7, 0]]}})
wfloor("yellow", plan.HEIGHT, rooms, walls, things, lights, baseboard="yellow_base")

table = lambda x, z, w, d: [round(x - w / 2, 3), round(z - d / 2, 3), w, d]
plan.write(fixtures, bays, {
    "movers": movers,
    "clutter": [table(-2.3, 8.45, 1.8, 0.7), table(6.42, 8.02, 0.7, 1.8), table(6.45, 3.7, 0.6, 0.5), table(11.4, -2.66, 0.35, 0.35), table(19.4, 5.2, 0.6, 0.9),
                table(18.3, -13.3, 0.8, 0.8), table(19.1, -12.95, 0.4, 0.4), table(10.6, -9.4, 0.25, 0.25)],
    "rooms": {"hall": [-7, 1.3, 7, 9], "field": [-20, 1, -7, 15], "s1": [-7, 9, -2, 15], "s2": [-2, 9, 3.2, 15], "s3": [3.2, 9, 8.4, 15], "s4": [8.4, 9, 13.6, 15],
              "e1": [7, -3, 13, 3], "e2": [13, -3, 20, 3], "e3": [7, 3, 13.6, 9], "e4": [13.6, 3, 20, 9], "back": [12, -9, 20, -3]},
    # Tape left by nobody: x, y, z, the way it faces, and each strip's place across, up and turn.
    "found_marks": [
        [-16.3, 1.5, -4.9, 0, -1, [[0, 0, 0.78], [0, 0, -0.78]]],
        [1.8, 1.45, -11.8, 0, 1, [[-0.06, 0, 1.5], [0, 0, 1.6], [0.06, 0, 1.52], [0.0, 0, 0.5]]],
        [15.2, 1.5, 2.9, 0, -1, [[0, 0, 0.78], [0, 0, -0.78]]],
        [19.8, 1.5, -5.6, -1, 0, [[0, 0, 0.02], [-0.07, 0.045, 0.7], [-0.07, -0.045, -0.7]]],
    ],
})
stop(13, "Not in use", "yellow")
views([
    {"name": "yellow_hall", "level": 13, "at": [0, 1.67, 2.2], "yaw": 180, "pitch": -4},
    {"name": "yellow_field", "level": 13, "at": [-7.8, 1.67, 2.0], "yaw": 130, "pitch": -4},
    {"name": "yellow_doorways", "level": 13, "at": [-9.2, 1.67, 12.0], "yaw": -90, "pitch": -3},
    {"name": "yellow_corridor", "level": 13, "at": [-11.4, 1.67, -14.1], "yaw": -92, "pitch": -4},
    {"name": "yellow_quiet", "level": 13, "at": [15.2, 1.67, -10.2], "yaw": -50, "pitch": -10},
    {"name": "yellow_open_house", "level": 13, "at": [-1.4, 1.67, 6.6], "yaw": 155, "pitch": -24},
], "yellow_")
if "--check" in sys.argv:
    print("%d of %d arrangements keep every region in reach" % plan.check())
