#!/usr/bin/env python3
"""Lays out the Comet Diner and Drive-In on level 57: its rooms and walls.

  python3 tools/floors/diner.py && scripts/generate --floor=diner

What stands in each part comes from the diner_<area>.py files beside this one. Each may
define PROPS, LIGHTS, WALLS and VIEWS, lists made with the short names of floor_kit.
See docs/diner.md.
"""
import importlib
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from diner_kit import *

AREAS = ["shell", "signs", "show", "cars", "hop", "grill", "counter", "juke", "yard"]


def pane(id, at, w, sill=0.95, h=1.7): return {"id": id, "kind": "window", "at": at, "width": w, "height": h, "sill": sill}


def tall(*walls): return [{**w, "height": OPEN} for w in walls]


rooms = [
    room("lot", [-20, -15, -2.6, 11.4], GRAVEL, SKY, OPEN),
    room("lot_south_west", [-20, 11.4, -15.5, 15], GRAVEL, SKY, OPEN),
    room("lot_south_east", [-7.5, 11.4, -2.6, 15], GRAVEL, SKY, OPEN),
    room("yard", [-2.6, -15, 5, -3], "reststop_grass", SKY, OPEN),
    room("alley", [2.6, -3, 5, 1.3], ASPHALT, SKY, OPEN),
    room("forecourt", [-2.6, 1.3, 5, 15], ASPHALT, SKY, OPEN),
    room("projection", [-15.5, 11.4, -11.4, 15], "reststop_concrete", CEILING, 3.1),
    room("snack_bar", [-11.4, 11.4, -7.5, 15], CHECKER, CEILING, 3.1),
    room("dining", [5, -3, 12.4, 15], CHECKER, "diner_signs_tin"),
    room("juke_room", [5, -15, 12.4, -3], "maple", CEILING),
    room("kitchen", [12.4, 1, 20, 15], TILE, CEILING),
    room("store_room", [12.4, -5, 16.8, 1], TILE, CEILING),
    room("walk_in", [16.8, -5, 20, 1], TILE, CEILING, 2.6),
    room("office", [12.4, -11, 20, -5], "school_floor_room", CEILING),
    room("restroom", [12.4, -15, 20, -11], "diner_signs_floor", CEILING),
]
walls = [
    *tall(wall("sky_west", [-20, -15], [-20, 15], SKY), wall("sky_north", [-20, -15], [5, -15], SKY), wall("sky_south", [-20, 15], [5, 15], SKY, [pane("crack", 14.8, 0.45, 0.5, 1.1)])), # The hole is behind the fence's loose board.
    # The elevator is inside the foot of the sign tower.
    *tall(wall("tower_south", [-2.6, 1.3], [2.6, 1.3], TURQUOISE, [gap("elevator", 2.6, 1.2, 2.2)]), wall("tower_west", [-2.6, -3], [-2.6, 1.3], TURQUOISE),
          wall("tower_east", [2.6, -3], [2.6, 1.3], TURQUOISE), wall("tower_north", [-2.6, -3], [2.6, -3], TURQUOISE)),
    wall("front", [5, -15], [5, 15], STAINLESS, [pane("juke_north", 3.4, 2.6), pane("juke_south", 6.6, 2.6), door("juke", 10.0, 1.0), pane("alley", 14.6, 2.2), door("dining", 18.2, 1.1),
                                                 pane("booths_a", 21.6, 2.7), pane("booths_b", 24.9, 2.7), pane("booths_c", 28.2, 2.7)], height=3.6),
    wall("outside_north", [5, -15], [20, -15], WALL, thickness=0.3),
    wall("outside_south", [5, 15], [20, 15], WALL, thickness=0.3),
    wall("outside_east", [20, -15], [20, 15], WALL, [pane("kitchen_a", 19.6, 2.2, 1.2, 1.4), pane("kitchen_b", 25.6, 2.2, 1.2, 1.4), pane("office", 7.0, 2.4)], thickness=0.3),
    wall("dining_north", [5, -3], [12.4, -3], WALL, [gap("way", 3.2, 2.4, 2.4)]),
    wall("back_wall", [12.4, -15], [12.4, 15], WALL, [door("restroom", 2.0), door("office", 7.0), door("store", 14.0), {**gap("pass", 23.5, 2.2, 0.62), "sill": 1.12}, door("kitchen", 28.7)]),
    wall("kitchen_north", [12.4, 1], [20, 1], TILE, [door("store", 1.8)]),
    wall("office_south", [12.4, -5], [20, -5], WALL, [door("store", 1.8)]),
    wall("office_north", [12.4, -11], [20, -11], WALL),
    wall("walk_in_front", [16.8, -5], [16.8, 1], STEEL, [door("way", 3.0, 1.0)]),
    # The block at the back of the lot.
    wall("booth_front", [-15.5, 11.4], [-7.5, 11.4], CREAM, [pane("port_a", 1.7, 0.5, 1.75, 0.45), pane("port_b", 2.9, 0.5, 1.75, 0.45)]
         + [{**pane("hatch", 6.05, 2.4, 1.05, 1.1), "kind": "gap"}], height=3.3),
    wall("booth_back", [-15.5, 15], [-7.5, 15], CREAM, height=3.3),
    wall("booth_west", [-15.5, 11.4], [-15.5, 15], CREAM, [door("way", 2.4)], height=3.3),
    wall("booth_east", [-7.5, 11.4], [-7.5, 15], CREAM, [door("way", 2.4)], height=3.3),
    wall("booth_middle", [-11.4, 15], [-11.4, 11.4], CREAM, [door("way", 1.0)], height=3.3),
]

props, lights, shots = [], [], []
for area in AREAS:
    if not (Path(__file__).parent / f"diner_{area}.py").exists():
        continue
    part = importlib.import_module("diner_" + area)
    for mine, name in ((props, "PROPS"), (lights, "LIGHTS"), (walls, "WALLS"), (shots, "VIEWS")):
        mine.extend(getattr(part, name, []))

wfloor("diner", INSIDE, rooms, walls, props, lights, faint_light={"color": "#6f86b8", "energy": 0.05})
data = Path(__file__).resolve().parents[2] / "data/floors/diner.json" # Closed rooms hide the city and each other.
data.write_text(data.read_text().replace('"height": 3.2,\n', '"height": 3.2,\n  "walls_hide": true,\n', 1))
stop(LEVEL, "Comet Diner", "diner")
views([
    view("arrival", 0, 2.0, 180), view("lot", -4, 9.5, 30, 0), view("front", -1.5, 8, 270, 0), view("dining", 7.7, -2, 180), view("counter", 7.7, 14, 20),
    view("juke_room", 7.8, -3.6, 0), view("kitchen", 13.2, 14.2, -30), view("office", 13.2, -5.8, -50), view("yard", 1, -4, 20, 0), view("screen", -11, 3, 0, 5),
    view("restroom", 13.2, -11.6, -40), view("snack_bar", -8.2, 14.2, 50), view("projection", -12, 14.2, 50), *shots,
], "diner_")
