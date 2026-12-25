#!/usr/bin/env python3
"""Lays out the white room on level 21: the rooms, what stands in them and the lights.

  tools/floors/white_room.py && scripts/generate --floor=white_room

Each part of the floor has its own file here, white_room_<area>.py, with KINDS (the props
themselves), PROPS (where they stand) and LIGHTS. Edit those, not the JSON.
"""
import importlib
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from floor_kit import *

AREAS = ["shell", "suite", "capsule", "bath", "behind", "attempts"]
PALE, MOLDING = "#c4ccc0 r0.7", "#e6e8e0 r0.5"
BACK, NIGHT = "#2c3032 r0.9", "#050506 r0.6"
H = 3.75

rooms = [
    room("suite", [1.7, 3.2, 17.2, 15], "white_room_floor", MOLDING),
    room("passage", [-1.7, 1.3, 1.7, 15], "marble_black", NIGHT),
    room("wardrobe", [1.7, 1.3, 8, 3.2], "white_room_floor", MOLDING),
    room("bathroom", [8, -5, 17.2, 3.2], "white_room_floor", MOLDING),
    room("gallery", [17.2, -5, 20, 15], "carpet", NIGHT),
    room("stores", [8, -15, 20, -5], "office80_concrete", BACK),
    room("drawing_office", [-8, -15, 8, -5], "office80_concrete", BACK),
    room("dark", [-20, -15, -8, -10], "marble_black", NIGHT),
    room("attempt_three", [-20, -10, -8, 2], MOLDING, "white_room_floor"),
    room("attempt_two", [-20, 2, -11, 15], "white_room_floor", MOLDING),
    room("attempt_one", [-11, 4, -1.7, 15], "#8c8f92 r0.95", "#8c8f92 r0.95"),
]
GREY = "#8c8f92 r0.95"
walls = [
    wall("core_south", [-8, 1.3], [8, 1.3], BACK, [gap("elevator", 8, 1.2, 2.2)]),
    wall("core_north", [-8, -5], [8, -5], BACK),
    wall("west_of_core", [-8, -15], [-8, 2], BACK, [door("to_dark", 2.5)]),
    wall("east_of_core", [8, -5], [8, 3.2], PALE, [door("wardrobe_to_bath", 7.25)]),
    wall("facade_north_dark", [-20, -15], [-8, -15], BACK, thickness=0.3),
    wall("facade_north", [-8, -15], [8, -15], BACK, windows=(2.6, 0.4, 0.8, 2.3), thickness=0.3),
    wall("facade_north_stores", [8, -15], [20, -15], BACK, thickness=0.3),
    wall("facade_west", [-20, -15], [-20, 15], BACK, thickness=0.3),
    wall("facade_east", [20, -15], [20, 15], BACK, thickness=0.3),
    wall("facade_south", [-20, 15], [20, 15], PALE, thickness=0.3),
    wall("passage_west", [-1.7, 1.3], [-1.7, 15], NIGHT, [door("to_attempts", 5.2)]),
    wall("passage_east", [1.7, 1.3], [1.7, 15], PALE, [door("to_suite", 7.7, 1.1, 2.3)]),
    wall("suite_north", [1.7, 3.2], [17.2, 3.2], PALE, [door("to_wardrobe", 2.9), door("to_bathroom", 11.6)]),
    wall("suite_east", [17.2, -5], [17.2, 15], PALE, [{"id": "mirror", "kind": "window", "at": 13, "width": 3.4, "height": 2.0, "sill": 0.7}]),
    wall("north_of_bath", [8, -5], [20, -5], BACK, [door("bath_to_stores", 1.4), gap("gallery_to_stores", 10.6, 1.4, 2.4)]),
    wall("stores_west", [8, -15], [8, -5], BACK, [gap("office_to_stores", 5, 2.0, 2.6)]),
    wall("dark_south", [-20, -10], [-8, -10], GREY, [door("dark_to_three", 2)]),
    wall("three_to_two", [-20, 2], [-8, 2], PALE, [door("two_to_three", 5)]),
    wall("two_to_one", [-11, 2], [-11, 15], PALE, [door("one_to_two", 7)]),
    wall("one_north", [-11, 4], [-1.7, 4], GREY),
]
props, lights, more_views = [], [], []
for area in AREAS:
    if not (Path(__file__).parent / f"white_room_{area}.py").exists():
        continue
    part = importlib.import_module(f"white_room_{area}")
    if part.KINDS:
        wprops(f"white_room_{area}", part.KINDS, apart=True)
    props += part.PROPS
    lights += part.LIGHTS
    more_views += getattr(part, "VIEWS", [])
wfloor("white_room", H, rooms, walls, props, lights)
stop(21, "Suite for One", "white_room")
views([{"name": f"white_room_{name}", "level": 21, "at": at, "yaw": yaw, "pitch": pitch, **more} for name, at, yaw, pitch, more in [
    ("passage", [0, 1.67, 2.2], 180, 0, {}),
    ("suite", [2.4, 1.67, 9], 270, -6, {}),
    ("suite_back", [16.6, 1.67, 4.2], 135, -8, {}),
    ("bed", [12.0, 1.67, 8.0], 188, -10, {}),
    ("bathroom", [8.6, 1.67, 2.6], 300, -8, {}),
    ("gallery", [18.9, 1.67, 12.5], 25, -4, {}),
    ("stores", [9, 1.67, -6], 310, -6, {}),
    ("drawing_office", [6.8, 1.67, -6], 60, -6, {}),
    ("dark", [-12.5, 1.67, -11], 60, -2, {}),
    ("attempt_three", [-18.8, 1.67, -9], 215, 5, {}),
    ("attempt_two", [-12, 1.67, 14], 30, 0, {}),
    ("attempt_one", [-2.4, 1.67, 14], 40, -6, {}),
] + sorted(more_views, key=lambda view: "use" in view[4])], "white_room_") # Stations left in use would spoil later pictures.
views_file = R / "data/views.json"
text = views_file.read_text()
if '"name": "white_room"' not in text:
    route = """    {
      "name": "white_room",
      "level": 21,
      "seconds": 16,
      "path": [[0, 1.67, 2.5, 180], [0, 1.67, 9, 180], [2.6, 1.67, 9, 270], [11, 1.67, 7.6, 200], [13.3, 1.67, 4.4, 45], [12.6, 1.67, 1.4, 0], [9.4, 1.67, -7, 300], [18.6, 1.67, -4, 180], [18.8, 1.67, 9.9, 90]]
    },
"""
    start = text.index('"routes": [') + len('"routes": [\n')
    views_file.write_text(text[:start] + route + text[start:])
