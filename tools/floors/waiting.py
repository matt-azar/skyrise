#!/usr/bin/env python3
"""Lays out the Bureau of Pending Matters on level 74: its rooms, props and lights.

  tools/floors/waiting.py && scripts/generate --floor=waiting

South of the elevator is the hall with its eight windows, and the clerks' side behind them.
North of it are the numbered corridor, which has no end, and rooms A (identification),
B (lost property) and C (records).
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

TILE, CEILING, LAMINATE, CARPET = "waiting_tile", "waiting_ceiling", "waiting_laminate", "waiting_carpet"
WALL, STAFF, DARK = "waiting_plaster", "waiting_plaster_staff", "#3b3026 r0.6"
STEEL, ALUMINUM, CREAM = "#5b574f r0.45 m0.6", "#a39d90 r0.4 m0.7", "#d9cfb6 r0.55"
ORANGE, TEAL, BROWN = "#c9743a r0.45", "#3c8482 r0.45", "#4a3626 r0.55"
DARK_JOINT = "#1f150d r0.8"
TALL = 2.6
COOL, WARM = "#f4f1dc", "#ffe2b8"


def script(name):
    return "waiting/" + name


def art(thing, x=0, y=0, z=0):
    """A model that tools/waiting/models makes."""
    folder, _, file = thing.partition("/")
    return {"scene": f"res://art/models/waiting_{folder}/{file or folder}.glb", "at": [rn(x), rn(y), rn(z)]}


def dado(length):
    """Laminate up to the waist in boards, with a rail where a thousand chair backs would be."""
    count = max(1, round(length / 1.2))
    wide = length / count
    boards = [b(wide - 0.006, 0.885, 0.016, (i - (count - 1) / 2) * wide, 0.095, 0.011, LAMINATE, r=0.003) for i in range(count)]
    return prop([b(length, 0.89, 0.006, 0, 0.09, 0.003, DARK_JOINT), *boards, b(length, 0.05, 0.036, 0, 0.98, 0.018, "#8a7456 r0.5", r=0.012), b(length, 0.014, 0.024, 0, 0.967, 0.012, "#6f5b42 r0.5", r=0.004)], merge=True)


def lengths(*sizes):
    return {f"waiting_dado_{round(n * 10)}": dado(n) for n in sizes}


def D(id, length, x, z, yaw=0):
    return P(id, f"waiting_dado_{round(length * 10)}", x, z, yaw)


SEATS = [-1.16, -0.58, 0, 0.58, 1.16]
bolted = [hit(2.86, 0.44, 0.44, 0, 0, 0), hit(2.86, 0.42, 0.08, 0, 0.44, -0.25)]
module = [hit(4.0, 1.04, 0.42, 0, 0, 0.2), hit(1.7, 0.76, 0.62, 0, 0, -0.42)]

column = [s(0.5, 1.0, 0.5, 0, 0, 0, LAMINATE, r=0.012), s(0.44, 1.6, 0.44, 0, 1.0, 0, WALL, r=0.012), b(0.52, 0.09, 0.52, 0, 0, 0, DARK, r=0.008), b(0.53, 0.05, 0.53, 0, 0.98, 0, "#8a7456 r0.5", r=0.014), b(0.508, 0.014, 0.508, 0, 0.967, 0, "#6f5b42 r0.5", r=0.005)]

def table(w, d, h):
    """The solid shape of a table."""
    return hit(w - 0.05, h - 0.04, d - 0.05, 0, 0, 0)


wprops("waiting", {
    **lengths(10, 8.2, 6.8, 7.8, 3.7, 6.2, 2.4, 3.9, 1.6, 1.1, 4.4, 10.8, 5.8, 1.7),
    "waiting_beam": prop(bolted, models=[art("seats")], script=script("chairs"), seats=[{"at": [x, 0.45, 0.02], "size": [0.54, 0.9, 0.56]} for x in SEATS]),
    "waiting_column": prop(column),
    "waiting_window": prop([*module], models=[art("counter")], script=script("window")),
    "waiting_skylight": prop([b(19.2, 0.02, 4.8, 0, 0.03, 0, "waiting_luminous"), b(19.3, 0.05, 0.05, 0, 0, 2.42, ALUMINUM), b(19.3, 0.05, 0.05, 0, 0, -2.42, ALUMINUM),
                              b(0.05, 0.05, 4.8, 9.62, 0, 0, ALUMINUM), b(0.05, 0.05, 4.8, -9.62, 0, 0, ALUMINUM)]),
    "waiting_display": prop([], models=[art("display")], script=script("display")),
    "waiting_dispenser": prop([hit(0.3, 1.24, 0.3, 0, 0, 0)], models=[art("dispenser")], script=script("dispenser")),
    "waiting_post": prop([hit(0.09, 1.04, 0.09, 0, 0, 0)], models=[art("post")], script=script("rope")),
    "waiting_sign": prop([], script=script("sign")),
    "waiting_placard": prop([hit(0.3, 1.2, 0.2, 0, 0, 0)], models=[art("placard")], script=script("placard")),
    "waiting_clock": prop([], models=[art("clock")], script=script("clock")),
    "waiting_plant": prop([hit(0.34, 0.9, 0.34, 0, 0, 0)], models=[art("plant/pot")], script=script("plant")),
    "waiting_leaflets": prop([hit(0.95, 1.0, 0.06, 0, 0.72, 0.03)], models=[art("leaflets")]),
    "waiting_ledge": prop([hit(1.7, 1.06, 0.5, 0, 0, 0)], models=[art("ledge")], script=script("ledge")),
    "waiting_stamps": prop([table(1.5, 0.75, 0.96)], models=[art("stamp_table")], script=script("stamps")),
    "waiting_phone": prop([], models=[art("phone")], script=script("phone")),
    "waiting_television": prop([], models=[art("television")], script=script("television")),
    "waiting_beads": prop([hit(0.9, 0.4, 0.6, 0, 0, 0)], models=[art("beads")], script=script("beads")),
    "waiting_small_chair": prop([hit(0.3, 0.3, 0.28, 0, 0, 0)], models=[art("small_chair")], seats=[{"at": [0, 0.3, 0.02], "size": [0.34, 0.62, 0.36]}]),
    "waiting_low_table": prop([table(1.1, 0.6, 0.42)], models=[art("low_table")]),
    "waiting_urn": prop([table(1.2, 0.55, 0.8)], models=[art("urn")], script=script("urn")),
    "waiting_radiator": prop([hit(1.2, 0.72, 0.2, 0, 0, 0.12)], models=[art("radiator")], script=script("radiator")),
    "waiting_suggestions": prop([], models=[art("suggestions")], script=script("suggestions")),
    "waiting_board": prop([], models=[art("board")]),
    "waiting_camera": prop([hit(0.36, 1.6, 0.36, 0, 0, 0)], models=[art("camera")], script=script("camera")),
    "waiting_backdrop": prop([b(2.2, 2.35, 0.02, 0, 0.1, 0.01, "#93aeb0 r0.95")], script=script("backdrop")),
    "waiting_eyes": prop([table(0.9, 0.6, 0.86)], models=[art("eyes")], script=script("eyes")),
    "waiting_console": prop([table(1.6, 0.7, 0.74)], models=[art("console")], script=script("console")),
    "waiting_rolodex": prop([], models=None, script=script("rolodex")),
    "waiting_personnel": prop([b(1.5, 1.15, 0.025, 0, 0, 0.012, LAMINATE), b(1.4, 1.03, 0.01, 0, 0.06, 0.028, "#2a2520 r0.9")], script=script("personnel")),
    "waiting_drawers": prop([hit(1.22, 2.3, 0.4, 0, 0, 0.2)], models=[art("drawers")], script=script("drawers")),
    "waiting_files": prop([hit(0.46, 1.34, 0.6, 0, 0, 0)], models=[art("cabinet")], script=script("files")),
    "waiting_desk": prop([table(1.5, 0.75, 0.75)], models=[art("desk")]),
    "waiting_trays": prop([], models=[art("trays")]),
    "waiting_pencils": prop([], models=[art("pencils")]),
    "waiting_record": prop([], script=script("record")),
    "waiting_lamp": prop([], models=[art("lamp")], script=script("lamp")),
    "waiting_shelves": prop([hit(2.6, 0.045, 0.45, 0, 0.1 + i * 0.46, 0) for i in range(5)] + [hit(0.04, 2.0, 0.45, i * 1.3, 0, 0) for i in (-1, 1)], models=[art("rack")]),
    **{f"waiting_chair_{color}": prop([hit(0.42, 0.45, 0.42, 0, 0, 0)], models=[art("chair_" + color)], seats=[{"at": [0, 0.53, 0], "yaw": 180, "size": [0.62, 1.05, 0.66]}]) for color in ("brown", "rust", "mustard")},
    "waiting_lost": prop([], script=script("lost")),
    "waiting_hum": prop([], script=script("hum")),
    "waiting_corridor": prop([], script=script("corridor")),
    "waiting_belt": prop([], script=script("rope")),
    "waiting_magazine_interval": {"scene": "res://game/stations/magazine_waiting_interval.tscn", "boxes": []},
    "waiting_magazine_lane": {"scene": "res://game/stations/magazine_waiting_lane.tscn", "boxes": []},
}, apart=True)
kit = json.loads((R / "data/props/waiting.json").read_text())
for entry in kit["props"].values():
    if "scene" in entry:
        del entry["boxes"]
    elif sum(one["material"] != "none" for one in entry["boxes"]) > 2: # One mesh draws much faster than many.
        entry["merge"] = True
(R / "data/props/waiting.json").write_text(json.dumps(kit, indent=1) + "\n")

WINDOWS = [14 - 4 * i for i in range(8)]
rooms = [
    room("hall", [-20, 1.3, 20, 10.6], TILE, CEILING),
    room("hall_west", [-20, -5.2, -3, 1.3], TILE, CEILING),
    room("hall_east", [3, -5.2, 20, 1.3], TILE, CEILING),
    room("hall_back", [-3, -5.2, 3, -2.2], TILE, CEILING),
    room("back_office", [-16, 10.6, 20, 15], CARPET, CEILING),
    room("custody", [-20, 10.6, -16, 15], CARPET, CEILING),
    room("corridor", [-20, -7.6, 6, -5.2], TILE, CEILING),
    room("identification", [6, -10, 20, -5.2], TILE, CEILING),
    room("lost_property", [6, -15, 20, -10], CARPET, CEILING),
    room("records", [-5.2, -15, 6, -7.6], CARPET, CEILING),
]


def pane(id, at, w, h, sill):
    return {"id": id, "kind": "window", "at": at, "width": w, "height": h, "sill": sill}


walls = [
    wall("facade_north", [-20, -15], [20, -15], WALL, [pane(f"room_{i + 1}", x + 20, 1.7, 1.6, 0.6) for i, x in enumerate((-14.4, -10.8, -7.2))], thickness=0.3),
    wall("facade_west", [-20, -15], [-20, 15], WALL, thickness=0.3),
    wall("facade_east", [20, -15], [20, 15], WALL, thickness=0.3),
    wall("facade_south", [-20, 15], [20, 15], STAFF, [pane(f"desk_{8 - i}", x + 20, 2.3, 1.25, 0.95) for i, x in enumerate(reversed(WINDOWS))], thickness=0.3),
    wall("core_south", [-3, 1.3], [3, 1.3], WALL, [gap("elevator", 3, 1.2, 2.2)]),
    wall("core_west", [-3, -2.2], [-3, 1.3], WALL), wall("core_east", [3, -2.2], [3, 1.3], WALL), wall("core_north", [-3, -2.2], [3, -2.2], WALL),
    wall("counter", [-20, 10.6], [20, 10.6], WALL, [pane(f"window_{8 - i}", x + 20, 1.5, 1.15, 1.04) for i, x in enumerate(reversed(WINDOWS))] + [door("staff_door", 38.2)]),
    wall("custody_wall", [-16, 10.6], [-16, 15], STAFF, [door("custody_door", 2.6)]),
    wall("hall_north", [-20, -5.2], [20, -5.2], WALL, [gap("rooms", 2.0, 1.6, 2.2), gap("room_a", 32, 2.0, 2.2)]),
    wall("corridor_north", [-5.2, -7.65], [6, -7.65], WALL),
    wall("corridor_end", [6, -10], [6, -5.2], WALL),
    wall("ident_north", [6, -10], [20, -10], WALL, [door("room_b", 11.5)]),
    wall("records_east", [6, -15], [6, -10], WALL, [door("room_c", 2.3)]),
    wall("records_west", [-5.2, -15], [-5.2, -7.6], WALL),
]

props = [
    # The hall
    P("skylight", "waiting_skylight", 0, 4.6, y=2.54),
    P("display", "waiting_display", 0, 9.0, 180, 2.03),
    P("placard", "waiting_placard", 1.0, 2.0, 180),
    P("dispenser", "waiting_dispenser", -3.32, 0.0, -90),
    P("clock", "waiting_clock", 16.75, 10.5, 180, 2.1),
    P("clock_back", "waiting_clock", 5.2, -5.1, 0, 2.1),
    *[P(f"window_{i + 1}", "waiting_window", x, 10.5, 180, number=i + 1) for i, x in enumerate(WINDOWS)],
    *[P(f"seats_{r + 1}_{c + 1}", "waiting_beam", x, z, seed=r * 8 + c) for r, z in enumerate((2.5, 3.85, 5.2, 6.55)) for c, x in enumerate((-13.4, -10.4, -5.9, -2.9, 2.9, 5.9, 10.4, 13.4))],
    *[P(f"column_{i + 1}", "waiting_column", x, 8.35) for i, x in enumerate((-16.4, -8.15, 8.15, 16.4))],
    P("ledge", "waiting_ledge", 5.4, 8.3), P("stamps", "waiting_stamps", -4.6, 8.3),
    *[P(f"plant_{i + 1}", "waiting_plant", x, z, yaw, seed=i + 1, real=i == 5) for i, (x, z, yaw) in enumerate([(-19.4, 9.7, 20), (19.4, 9.7, 80), (-17.05, 8.35, 10), (17.05, 8.35, 200), (-3.5, 1.75, 45), (19.4, -4.6, 120), (7.4, 8.4, 300), (-15.9, -4.6, 60)])],
    # Around the walls
    D("dado_n1", 10, -12.3, -5.1), D("dado_n2", 10, -2.3, -5.1), D("dado_n3", 8.2, 6.8, -5.1), D("dado_n4", 6.8, 16.45, -5.1),
    D("dado_w1", 7.8, -19.85, -1.2, 90), D("dado_w2", 7.8, -19.85, 6.6, 90), D("dado_e1", 7.8, 19.85, -1.2, -90), D("dado_e2", 7.8, 19.85, 6.6, -90),
    D("dado_core_w", 3.7, -3.1, -0.45, -90), D("dado_core_e", 3.7, 3.1, -0.45, 90), D("dado_core_n", 6.2, 0, -2.3, 180), D("dado_core_s1", 2.4, -1.85, 1.4), D("dado_core_s2", 2.4, 1.85, 1.4),
    D("dado_s1", 3.9, -17.95, 10.5, 180), D("dado_s2", 1.6, 16.85, 10.5, 180), D("dado_s3", 1.1, 19.3, 10.5, 180),
    P("name", "waiting_sign", 0, 1.42, 0, 2.28, text="BUREAU OF PENDING MATTERS", size=[2.7, 0.2], points=0.1),
    P("sign_rooms", "waiting_sign", -18.0, -5.08, 0, 2.24, text="ROOMS", size=[1.6, 0.24]),
    P("sign_a", "waiting_sign", 12, -5.08, 0, 2.24, text="A   IDENTIFICATION", size=[2.0, 0.24]),
    P("sign_staff", "waiting_sign", 18.2, 10.48, 180, 2.2, text="STAFF ONLY", size=[0.9, 0.16], points=0.075),
    P("sign_line", "waiting_sign", -3.08, 0.0, -90, 1.75, text="TAKE A NUMBER", size=[1.2, 0.24]),
    P("sign_phones", "waiting_sign", 0, -2.32, 180, 2.2, text="TELEPHONES", size=[1.3, 0.2]),
    # East: things to pass the time
    P("television", "waiting_television", 3.1, -0.45, 90, 1.68),
    P("tv_seats", "waiting_beam", 6.4, -0.45, -90, rep=(2, 1, 1.35, 0), seed=40),
    P("beads", "waiting_beads", 10.6, -0.3), P("small_chair_1", "waiting_small_chair", 10.35, 0.42, 172), P("small_chair_2", "waiting_small_chair", 11.45, -0.35, -80),
    P("table_1", "waiting_low_table", 15.0, -1.0), P("table_seats_n", "waiting_beam", 15.0, -2.4, seed=50), P("table_seats_s", "waiting_beam", 15.0, 0.4, 180, seed=51),
    P("magazine_interval", "waiting_magazine_interval", 14.75, -1.02, 8, 0.42), P("magazine_lane", "waiting_magazine_lane", 15.22, -0.96, -14, 0.42),
    P("cooler", "office80_water_cooler", 19.45, -2.9, -90), P("urn", "waiting_urn", 19.5, -1.5, -90), P("bin", "waste_bin", 19.5, -0.55), P("radiator", "waiting_radiator", 19.8, 1.1, -90),
    P("leaflet_rack", "waiting_leaflets", 8.6, -5.08), P("suggestions", "waiting_suggestions", 10.2, -5.08, 0, 1.12),
    *[P(f"leaflet_{i + 1}", "document", 8.6 + dx, -5.08 + z, 0, y, standing=True, text="waiting/" + t) for i, (dx, y, z, t) in enumerate([(-0.3, 1.345, 0.09, "asked"), (0, 1.345, 0.09, "number"), (0.3, 1.345, 0.09, "fire"), (-0.15, 0.885, 0.12, "lost"), (0.15, 0.885, 0.12, "children")])],
    P("board", "waiting_board", -9.8, -5.08, 0, 1.12),
    *[P(f"notice_{i + 1}", "document", -9.8 + dx, -5.03, 0, y, standing=True, text="waiting/" + t) for i, (dx, y, t) in enumerate([(-0.66, 1.86, "notice_hours"), (-0.2, 1.8, "notice_seated"), (0.24, 1.87, "notice_stamps"), (0.66, 1.78, "notice_plants"), (-0.42, 1.36, "notice_chair"), (0.42, 1.36, "notice_lift")])],
    *[P(f"phone_{i + 1}", "waiting_phone", x, -2.3, 180, 1.0, number=i + 1) for i, x in enumerate((1.7, 0, -1.7))],
    P("phone_seats", "waiting_beam", 0, -4.6, seed=60),
    P("corridor", "waiting_corridor", 0, 0),
    # Room A
    D("dado_a1", 10.8, 11.5, -9.9), D("dado_a2", 1.7, 19.0, -9.9), D("dado_a4", 4.4, 8.75, -5.3, 180), D("dado_a5", 5.8, 16.0, -5.3, 180), D("dado_a3", 4.4, 6.1, -7.6, 90),
    P("backdrop", "waiting_backdrop", 19.84, -7.6, -90), P("camera", "waiting_camera", 16.4, -7.6, 90),
    P("eyes", "waiting_eyes", 8.6, -7.6, -90), P("eye_stool", "waiting_chair_mustard", 9.45, -7.6, 90),
    P("a_seats", "waiting_beam", 12.9 - 3.5, -5.65, 180, seed=70), P("plant_a", "waiting_plant", 6.6, -5.7, seed=11),
    P("sign_b", "waiting_sign", 17.5, -9.88, 0, 2.2, text="B   LOST PROPERTY", size=[1.7, 0.2], points=0.09),
    # Room B
    *[P(f"lost_shelf_{i + 1}", "waiting_shelves", x, -14.55) for i, x in enumerate((9.2, 12.4, 15.6))],
    *[P(f"lost_{i + 1}", "waiting_lost", x, z, yaw, y, thing=t) for i, (t, x, y, z, yaw) in enumerate([
        ("umbrella", 8.6, 1.105, -14.5, 80), ("glove_left", 9.6, 1.105, -14.42, 10), ("glove_other", 12.0, 1.105, -14.42, -14), ("key", 12.9, 1.105, -14.4, 30), ("violin", 15.6, 1.105, -14.5, 90),
        ("hat", 8.7, 1.565, -14.5, 0), ("shell", 12.4, 1.565, -14.45, 40), ("page", 15.2, 1.565, -14.45, 6), ("lunchbox", 16.2, 1.565, -14.5, -10), ("shoe", 9.6, 0.645, -14.45, 20), ("clock", 13.0, 0.645, -14.45, 0), ("envelope", 15.4, 0.645, -14.45, 0)])],
    P("lost_desk", "waiting_desk", 17.6, -12.3, 180), P("lost_chair", "waiting_chair_brown", 17.6, -13.2, 180), P("lost_ledger", "document", 17.75, -12.35, 180, 0.75, text="waiting/ledger"), P("lost_lamp", "waiting_lamp", 17.1, -12.45, 180, 0.75),
    P("sign_c", "waiting_sign", 6.12, -12.7, 90, 2.2, text="C   RECORDS", size=[1.2, 0.2], points=0.09),
    # Room C
    *[P(f"files_{r + 1}_{c + 1}", "waiting_files", -4.75 + c * 0.47, z, 0 if r == 0 else 0, first=(r * 8 + c) * 4) for r, z in enumerate((-14.5,)) for c in range(8)],
    P("record_desk", "waiting_desk", -0.4 + 0.2, -10.4, 180), P("record_chair", "waiting_chair_rust", -0.2, -11.35, 180), P("record", "waiting_record", -0.25, -10.45, 180, 0.75), P("record_lamp", "waiting_lamp", 0.35, -10.55, 180, 0.75),
    P("record_plant", "waiting_plant", 5.4, -8.2, seed=12), P("record_seats", "waiting_beam", 3.4, -8.1, 180, seed=71), P("record_clock", "waiting_clock", -0.2, -7.77, 180, 1.95),
    # Behind the windows
    *[P(f"clerk_chair_{i + 1}", ("waiting_chair_brown", "waiting_chair_rust", "waiting_chair_mustard")[i % 3], x - 0.15, 11.95, (4, -8, 12, 0, 24, -5, 160, 3)[i]) for i, x in enumerate(WINDOWS)],
    *[P(f"trays_{i + 1}", "waiting_trays", x + 0.62, 11.0, (3, -6, 90, 0, 5, -3, 88, -8)[i], 0.755) for i, x in enumerate(WINDOWS)],
    *[P(f"pencils_{i}", "waiting_pencils", x - 0.35, 10.95, i * 40, 0.755) for i, x in ((1, 14), (3, 6), (5, -2), (6, -6), (8, -14))],
    P("console", "waiting_console", 0, 11.12), P("console_chair", "waiting_chair_brown", 0, 11.95),
    P("rolodex", "waiting_rolodex", 0.55, 11.1, 0, 0.74),
    P("personnel", "waiting_personnel", 19.84, 13.2, -90, 1.0),
    *[P(f"cabinet_{i + 1}", "waiting_files", x, 14.5, 180, first=100 + i * 4) for i, x in enumerate((12, 4, -4, -12))],
    *[P(f"office_bin_{i + 1}", "waste_bin", x, 11.0) for i, x in enumerate((8, -8))],
    *[P(f"desk_lamp_{i}", "waiting_lamp", x - 0.6, 11.2, 0, 0.755) for i, x in ((2, 10), (4, 2), (7, -10))],
    P("office_phone", "waiting_phone", 19.84, 12.0, -90, 1.0, number=4), P("office_note", "document", 19.83, 11.05, -90, 1.6, standing=True, text="waiting/staff"),
    P("office_memo_3", "document", 6.35, 11.15, 180, 0.757, text="waiting/desk_3"), P("office_memo_6", "document", -5.65, 11.15, 180, 0.757, text="waiting/desk_6"), P("office_memo_8", "document", -13.65, 11.15, 180, 0.757, text="waiting/desk_8"),
    P("office_urn", "waiting_urn", 16.6, 14.5, 180),
    # Custody
    *[P(f"drawers_w{i + 1}", "waiting_drawers", -19.85, z, 90, bank=i) for i, z in enumerate((11.34, 12.57, 13.8))],
    *[P(f"drawers_s{i + 1}", "waiting_drawers", x, 14.85, 180, bank=3 + i) for i, x in enumerate((-18.4, -17.16))],
    *[P(f"drawers_n{i + 1}", "waiting_drawers", x, 10.7, 0, bank=5 + i) for i, x in enumerate((-18.4, -17.16))],
    P("custody_table", "waiting_low_table", -17.75, 12.75, 90), P("custody_lamp", "waiting_lamp", -17.75, 12.5, 90, 0.42), P("custody_chair", "waiting_chair_brown", -17.0, 12.75, 90),
    # What it all sounds like
    *[P(f"hum_{i + 1}", "waiting_hum", x, z, y=2.5, tone="loop_waiting_hall", volume=-13.0, reach=22.0, rests=0.75) for i, (x, z) in enumerate(((-10, 5), (10, 5)))],
    P("hum_tube", "waiting_hum", -12.0, -1.8, y=2.5, tone="loop_waiting_tube", volume=-22.0, reach=6.0, rests=1.0),
    P("hum_corridor", "waiting_hum", -9.0, -6.4, y=2.0, tone="loop_waiting_corridor", volume=-12.0, reach=16.0),
    P("hum_office", "waiting_hum", 2.0, 13.4, y=2.0, tone="loop_waiting_office", volume=-15.0, reach=18.0, rests=0.4),
    P("hum_custody", "waiting_hum", -18, 12.8, y=2.0, tone="loop_waiting_custody", volume=-16.0, reach=6.0),
]
rope = 0
LINES = [0.55, -0.6, -1.75, -2.9, -4.05]
XS = [-4.6 - 2.08 * i for i in range(6)]


def belt(x, z, yaw, reach):
    global rope
    rope += 1
    props.append(P(f"rope_{rope}", "waiting_post", x, z, yaw, reach=rn(reach)))


# Belts run toward +X of their post. Yaw 180 runs west, 90 north.
for row, z in enumerate(LINES):
    for i, x in enumerate(XS):
        last = i == 5
        gone = (row in (1, 3) and i == 4) or (row == 2 and i == 0)
        belt(x, z, 180, 0 if last or gone else 2.08)
for x, z in ((XS[5], LINES[0]), (XS[5], LINES[1]), (XS[5], LINES[2]), (XS[5], LINES[3]), (XS[0], LINES[1]), (XS[0], LINES[2])):
    rope += 1
    props.append(P(f"rope_{rope}", "waiting_belt", x, z, 90, reach=1.15))
for z in LINES[:2]:
    rope += 1
    props.append(P(f"rope_{rope}", "waiting_belt", XS[0], z, 0, reach=1.42))

lights = [
    Lt("skylight_lights", -8, 4.6, 2.3, (1, 1), 0.62, 8.5, COOL, panel=False, rep=(5, 1, 4, 0)),
    Lt("hall_ends", -16.4, 5.0, 2.58, (0.6, 1.2), 0.62, 7.5, COOL, rep=(2, 1, 32.8, 0)),
    Lt("window_lights", -14, 9.0, 2.58, (1.2, 0.3), 0.36, 4.6, COOL, rep=(8, 1, 4, 0)),
    Lt("west_lights", -17.6, -1.8, 2.58, (0.6, 1.2), 0.55, 6.5, COOL, rep=(3, 1, 5.6, 0)),
    Lt("east_lights", 6.4, -1.8, 2.58, (0.6, 1.2), 0.55, 6.5, COOL, rep=(3, 1, 5.6, 0)),
    Lt("back_light", 0, -3.7, 2.58, (1.2, 0.3), 0.5, 5, COOL),
    Lt("corridor_light", -18.2, -6.4, 2.58, (0.6, 0.6), 0.5, 4, COOL),
    Lt("a_lights", 9.4, -7.6, 2.58, (0.6, 1.2), 0.6, 6.5, COOL, rep=(2, 1, 7, 0)),
    Lt("b_lights", 9.8, -12.4, 2.58, (0.6, 1.2), 0.5, 6.5, COOL, rep=(2, 1, 6, 0)),
    Lt("c_lights", -3.6, -11.2, 2.58, (0.6, 1.2), 0.5, 6.5, COOL, rep=(2, 1, 6, 0)),
    Lt("office_lights", -12, 12.9, 2.58, (1.2, 0.3), 0.62, 7.0, WARM, rep=(6, 1, 5.9, 0)),
    Lt("custody_light", -18, 12.8, 2.58, (0.6, 0.6), 0.55, 5, WARM),
]

props.append({"id": "liminal_balloon", "kind": "liminal_balloon", "at": [0, 0], "set": {"spots": [[-17, 3, 0], [17.5, -4, 0], [13, -8.5, 0], [3, -12, 0], [9, 13.8, 0]]}})
wfloor("waiting", TALL, rooms, walls, props, lights, DARK)
path = R / "data/floors/waiting.json"
path.write_text(path.read_text().replace(f'"height": {TALL},', f'"height": {TALL},\n  "walls_hide": true,'))
stop(74, "Bureau of Pending Matters", "waiting")


def view(name, x, z, yaw, pitch=-4, y=1.67, **more):
    return {"name": "waiting_" + name, "level": 74, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **more}


views([
    view("hall", 0, 1.9, 180), view("rows", 15.5, 1.9, 118, -6), view("line", -3.6, 2.2, 75, -8),
    view("corridor", -14.0, -6.4, -90, 0), view("clerks", 13.4, 13.6, 78, -4), view("custody", -16.6, 11.4, 128, -4),
], "waiting_")
text = (R / "data/views.json").read_text()
if '"name": "waiting",' not in text:
    route = '''    {
      "name": "waiting",
      "level": 74,
      "seconds": 14,
      "path": [[0, 1.67, 2, 180], [-8.4, 1.67, 7.6, 100], [-17.6, 1.67, 1.4, 20], [-18.2, 1.67, -6.4, -90], [-4, 1.67, 1.6, -90], [12, 1.67, 1.6, -30], [18.2, 1.67, 9, 180], [17, 1.67, 13.2, 90], [-14, 1.67, 13, 90]]
    }
  ]
}'''
    i = text.rindex("    }\n  ]\n}")
    (R / "data/views.json").write_text(text[:i] + "    },\n" + route + "\n")
