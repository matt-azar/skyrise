#!/usr/bin/env python3
"""Lays out the jazz club on level 44, The Lull: the shell, and what each part puts in it.

  tools/floors/jazz_club.py && scripts/generate --floor=jazz_club

This file holds the outside walls, the walls between rooms with their openings, the stage and the
tier of booths. Each jazz_<area>.py beside it has
  PROPS   the props it makes, written to data/props/jazz_<area>.json
  place() what it puts on the floor: {"rooms": [...], "walls": [...], "props": [...], "lights": [...]}, any of them
  VIEWS   fixed views for scripts/shots
An area that gives a room with the id of one under ROOMS replaces it. Edit those files, not the JSON.
The plan and the rules for each area are in docs/jazz_club.md.
"""
import importlib

from jazz_kit import *

FLOOR, LEVEL = "jazz_club", 44
HERE = Path(__file__).resolve().parent
HIGH, LOW = 5.2, 3.6
HALL = "jazz_hall_wall" # The hall's paper, lighter than WALL. jazz_hall.py hangs it on the north wall, whose back faces other rooms.
GLASS = (1.7, 0.9, 0.35, 2.9)

# id, rect [west, north, east, south], floor, ceiling, height
ROOMS = [
    ("front_shop", [-5, 1.3, 5, 5.6], BOARDS, CREAM, LOW), ("front_stock", [5, 1.3, 8, 5.6], BOARDS, CREAM, LOW), ("front_foyer", [-14, 1.3, -5, 5.6], CARPET, CEILING, LOW),
    ("hall", [-20, 5.6, 8, 15], CARPET, CEILING, HIGH),
    ("kitchen", [-20, -3, -14, 5.6], CHECKER, CREAM, LOW),
    ("gallery", [-14, -9, -8, 1.3], CARPET, CEILING, LOW), ("gallery_ladies", [-20, -6, -14, -3], CHECKER, CREAM, LOW), ("gallery_gents", [-20, -9, -14, -6], CHECKER, CREAM, LOW),
    ("camera_studio", [-16, -15, -8, -9], BOARDS, CREAM, LOW), ("camera_darkroom", [-20, -15, -16, -9], BOARDS, NIGHT, LOW),
    ("cellar", [-8, -15, 8, -5], "deep_flags", NIGHT, LOW),
    ("alley", [8, -15, 20, -6], "haunted_cobbles", NIGHT, HIGH),
    ("back_corridor", [8, -6, 10, 1.3], BOARDS, CREAM, LOW), ("desk_room", [10, -6, 15, 1.3], BOARDS, CREAM, LOW), ("office_room", [15, -6, 20, 1.3], CARPET, CREAM, LOW),
    ("back_band_room", [8, 1.3, 20, 9.5], BOARDS, CREAM, LOW), ("booth", [8, 9.5, 14, 15], BOARDS, CREAM, LOW), ("back_dressing", [14, 9.5, 20, 15], CARPET, CREAM, LOW),
]


def w(id, a, c, mat, openings=None, height=LOW, **k):
    return {**wall(id, a, c, mat, openings, **k), "height": height}


def way(id, at, width=1.8, height=2.5):
    return gap(id, at, width, height)


WALLS = [
    w("outside_west", [-20, -15], [-20, 5.6], GREEN, windows=GLASS, thickness=0.3), w("outside_bar", [-20, 5.6], [-20, 15], HALL, height=HIGH, thickness=0.3),
    w("outside_north_west", [-20, -15], [-8, -15], CREAM, thickness=0.3), w("outside_cellar", [-8, -15], [8, -15], BRICK, thickness=0.3),
    w("outside_alley", [8, -15], [20, -15], BRICK, height=HIGH, thickness=0.3), w("outside_alley_east", [20, -15], [20, -6], BRICK, height=HIGH, thickness=0.3),
    w("outside_east", [20, -6], [20, 15], GREEN, windows=GLASS, thickness=0.3),
    w("outside_hall", [-20, 15], [8, 15], HALL, height=HIGH, windows=GLASS, thickness=0.3), w("outside_south_east", [8, 15], [20, 15], GREEN, windows=GLASS, thickness=0.3),
    w("core_south", [-8, 1.3], [8, 1.3], CREAM, [gap("elevator", 8, 1.2, 2.2)]), w("core_west", [-8, -5], [-8, 1.3], WALL), w("core_east", [8, -5], [8, 1.3], GREEN), w("core_north", [-8, -5], [8, -5], BRICK),
    w("shop_west", [-5, 1.3], [-5, 5.6], CREAM, [gap("hidden", 2.3, 1.0, 2.1)]), # The shop's shelves swing here.
    w("shop_east", [5, 1.3], [5, 5.6], CREAM, [door("stock", 2.3)]),
    w("hall_north", [-20, 5.6], [8, 5.6], WALL, [gap("kitchen", 4.8, 1.4, 2.15), way("foyer", 10.5)], height=HIGH),
    w("hall_east", [8, 5.6], [8, 15], WALL, [door("stage_way", 0.8, 0.9), {"id": "control", "kind": "window", "at": 6.6, "width": 3.2, "height": 1.2, "sill": 1.25}], height=HIGH),
    w("stock_east", [8, 1.3], [8, 5.6], GREEN, [door("back", 2.3)]),
    w("foyer_north", [-14, 1.3], [-8, 1.3], WALL, [way("gallery", 3.0)]), w("kitchen_east", [-14, -3], [-14, 5.6], WALL), w("gallery_west", [-14, -9], [-14, -3], WALL, [door("gents", 1.5, 0.85), door("ladies", 4.5, 0.85)]),
    w("kitchen_north", [-20, -3], [-14, -3], CREAM), w("wash_middle", [-20, -6], [-14, -6], CREAM), w("camera_south", [-20, -9], [-8, -9], WALL, [door("studio", 9.0)]),
    w("darkroom_east", [-16, -15], [-16, -9], NIGHT, [door("darkroom", 3.0, 0.9)]),
    w("cellar_west", [-8, -15], [-8, -5], BRICK, [gap("booth_way", 8.0, 0.9, 2.1)]), # Behind the second telephone booth.
    w("cellar_east", [8, -15], [8, -6], BRICK, [gap("iron_way", 5.0, 1.0, 2.1)], height=HIGH), w("corridor_stub", [8, -6], [8, -5], GREEN),
    w("alley_south", [8, -6], [20, -6], BRICK, [door("stage_door", 1.0, 1.0)], height=HIGH), w("desk_west", [10, -6], [10, 1.3], GREEN), w("office_west", [15, -6], [15, 1.3], GREEN),
    w("back_north", [8, 1.3], [20, 1.3], GREEN, [way("corridor", 1.0, 1.4), door("desk", 4.5), door("office", 9.5)]),
    w("back_south", [8, 9.5], [20, 9.5], GREEN, [door("booth", 3.0), door("dressing", 9.0)]), w("booth_east", [14, 9.5], [14, 15], GREEN),
]
STAGE = landing("stage", [3, 7.2, 7.85, 14.85], 0.6, LACQUER)
TIER = landing("tier", [-11.5, 12.7, 1.6, 14.85], 0.3, CARPET)

SHELL = {"jazz_letters": prop([], script="raised_letters")}


def build():
    parts = {key: [] for key in ("rooms", "walls", "props", "lights")}
    parts["walls"] += WALLS
    parts["lights"] += [glow("elevator_light", 0, 2.6, 2.9, 0.7, 5, BULB)]
    kits, shots, more = {"shell": SHELL}, [], {"landings": [STAGE, TIER]}
    for path in sorted(HERE.glob("jazz_*.py")):
        area = path.stem.removeprefix("jazz_")
        if area in ("kit", "club"):
            continue
        module = importlib.import_module(path.stem)
        kits[area] = module.PROPS
        for key, items in module.place().items():
            for item in items:
                assert item["id"].startswith(area), f"{path.name}: {item['id']} must start with {area}"
            (more if key not in parts else parts).setdefault(key, []).extend(items)
        shots += [{"level": LEVEL, **v, "name": f"jazz_{area}_{v['name']}"} for v in getattr(module, "VIEWS", [])]
    given = {q["id"] for q in parts["rooms"]}
    parts["rooms"] = [room(*q) for q in ROOMS if q[0] not in given] + parts["rooms"]
    for area, props in kits.items():
        wprops(f"jazz_{area}", props, apart=True)
    stop(LEVEL, "The Lull", FLOOR)
    wfloor(FLOOR, LOW, parts["rooms"], parts["walls"], parts["props"], parts["lights"], light_detail=0.8, **more)
    data = R / "data/floors" / f"{FLOOR}.json"
    data.write_text(data.read_text().replace('"light_detail"', '"walls_hide": true,\n  "light_detail"', 1))
    views([{"name": "jazz_shell_arrival", "level": LEVEL, "at": [0, 1.67, 1.8], "yaw": 180, "pitch": -2}, {"name": "jazz_shell_hall", "level": LEVEL, "at": [-17, 1.67, 10.4], "yaw": -90, "pitch": -2},
           {"name": "jazz_shell_stage", "level": LEVEL, "at": [7.2, 2.27, 10.4], "yaw": 90, "pitch": -4}, *shots], "jazz_")


build()
