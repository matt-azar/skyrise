#!/usr/bin/env python3
"""Lays out Hale Memorial Hospital on level 39: rooms, walls and what stands in them.

  tools/floors/hospital.py && scripts/generate

Each area has its own file here, hospital_<area>.py, with KINDS (the props themselves),
PROPS (where they stand), LIGHTS and VIEWS. Edit those, not the JSON.
"""
import importlib
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
from hospital_kit import *

AREAS = ["shared", "front", "night", "ward", "children", "pharmacy", "xray", "consulting", "lab", "surgery", "theater", "prints"]
BRICK = "subway_brick"
PIT = 1.35  # How far the old theater's floor is sunk.

rooms = [
    room("lobby", [-8, 1.3, 8, 9], LINO, PLASTER),
    room("pharmacy", [-8, 9, 8, 15], HEX, PLASTER),
    room("ward", [-20, 3, -8, 15], LINO, PLASTER),
    room("night_room", [-20, -3, -8, 3], LINO, PLASTER),
    {**room("old_theater", [-20, -15, -7, -3], OAK, PLASTER), "slope": {"axis": "z", "from": -6.8, "to": -10.6, "drop": PIT}},
    room("surgery", [-7, -15, 4, -5], HEX, PLASTER),
    room("children", [4, -15, 20, -9], LINO, PLASTER),
    room("passage", [4, -9, 8, -5], LINO, PLASTER),
    room("lab", [8, -9, 20, -2.5], HEX, PLASTER),
    room("consulting", [8, -2.5, 20, 6], LINO, PLASTER),
    room("xray", [8, 6, 15, 15], LINO, PLASTER),
    room("darkroom", [15, 10.6, 20, 15], LINO, "#2a2624 r0.9"),
    room("film_room", [15, 6, 20, 10.6], LINO, PLASTER),
]


def window(id, at, w=2.0, h=1.75, sill=1.0):
    return {"id": id, "kind": "window", "at": at, "width": w, "height": h, "sill": sill}


def door(id, at, w=1.05, h=2.15):
    return {"id": id, "kind": "door", "at": at, "width": w, "height": h, "material": BIRCH}


def deep(w):
    return {**w, "bottom": -PIT}


walls = [
    *core(WALL),
    # Outside. Windows are counted from each wall's start.
    deep(wall("facade_north_old", [-20, -15], [-7, -15], BRICK, thickness=.3)),
    wall("facade_north", [-7, -15], [20, -15], WALL, [window(f"window_{n + 1}", at) for n, at in enumerate((2.2, 5.5, 8.8, 13.2, 16.4, 19.6, 22.8, 25.6))], thickness=.3),
    deep(wall("facade_west_old", [-20, -15], [-20, -3], BRICK, thickness=.3)),
    wall("facade_west", [-20, -3], [-20, 15], WALL, [window(f"window_{n + 1}", at) for n, at in enumerate((1.6, 4.4, 7.6, 10.4, 13.2, 16.0))], thickness=.3),
    wall("facade_south", [-20, 15], [20, 15], WALL, [window(f"window_{n + 1}", at) for n, at in enumerate((1.6, 4.4, 7.2, 10.0, 14.0, 17.2, 20.4, 23.6, 26.6))], thickness=.3),
    wall("facade_east", [20, -15], [20, 15], WALL, [window(f"window_{n + 1}", at) for n, at in enumerate((1.6, 4.4, 7.8, 10.6, 14.2, 17.2, 19.8))], thickness=.3),
    # Inside
    wall("lobby_west", [-8, 1.3], [-8, 9], WALL, [door("night", .85), gap("ward", 4.9, 1.8, 2.4)]),
    wall("lobby_east", [8, 9], [8, 1.3], WALL, [door("xray", 1.4), gap("consulting", 5.2, 1.6, 2.4)]),
    wall("lobby_south", [-8, 9], [8, 9], WALL, [door("pharmacy", 2.2), gap("dispensary", 8, 3.2, 2.4)]),
    wall("pharmacy_west", [-8, 9], [-8, 15], WALL),
    wall("pharmacy_east", [8, 9], [8, 15], WALL),
    wall("ward_north", [-20, 3], [-8, 3], WALL, [door("night", 6)]),
    wall("night_north", [-20, -3], [-8, -3], WALL, [door("theater", 5)]),
    # The old theater stands inside the new building: its brick covers the night room's wall.
    wall("theater_facing", [-20, -3.125], [-8, -3.125], BRICK, [gap("theater", 5, 1.07, 2.16)], thickness=.05),
    wall("theater_south", [-8, -3], [-7, -3], BRICK),
    wall("theater_facing_east", [-8.125, -5.15], [-8.125, -3.15], BRICK, thickness=.05),
    wall("theater_facing_core", [-8.15, -5.125], [-7.1, -5.125], BRICK, thickness=.05),
    deep(wall("theater_east", [-7, -15], [-7, -5], BRICK, [door("theater", 9)])),
    wall("surgery_east", [4, -15], [4, -5], WALL_TALL, [door("surgery", 8)]),
    wall("children_south", [4, -9], [20, -9], WALL, [gap("children", 2, 1.6, 2.4)]),
    wall("passage_east", [8, -9], [8, -5], WALL, [door("lab", 2)]),
    wall("lab_south", [8, -2.5], [20, -2.5], WALL, [door("lab", 2.2)]),
    wall("consulting_south", [8, 6], [20, 6], WALL),
    wall("xray_east", [15, 6], [15, 15], WALL, [door("film_room", 2.4), door("darkroom", 7)]),
    wall("darkroom_north", [15, 10.6], [20, 10.6], WALL),
]

props, lights, more_views = [], [], []
for area in AREAS:
    if not (Path(__file__).parent / f"hospital_{area}.py").exists():
        continue
    part = importlib.import_module(f"hospital_{area}")
    if part.KINDS:
        wprops(f"hospital_{area}", part.KINDS, apart=True)
    props += part.PROPS
    lights += part.LIGHTS
    more_views += part.VIEWS
wfloor("hospital", H, rooms, walls, props, lights)
at = R / "data/floors/hospital.json"
at.write_text(at.read_text().replace(f'  "height": {H},\n', f'  "height": {H},\n  "walls_hide": true,\n', 1))
stop(LEVEL, "Hale Memorial Hospital", "hospital")
if more_views:
    views(more_views, "hospital_")
