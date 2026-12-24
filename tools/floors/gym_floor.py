#!/usr/bin/env python3
"""Lays out the Lapwing Athletic Club on levels 18 to 20: rooms, wells, stairs and rails.

  python3 tools/floors/gym_floor.py && scripts/generate --floor=gym

What stands in each part comes from the gym_<area>.py files beside this one. Each may
define PROPS, LIGHTS, ROOMS, WALLS, RAILS and VIEWS, lists made with the short names of
floor_kit. Use up(1, ...) and up(2, ...) for levels 19 and 20.
"""
import importlib
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gym_kit import *

AREAS = ["reception", "graphics", "pool", "court", "baths", "training", "hall", "ring"]
GLASS = (2.6, 0.4, 0.45, 2.85)
HIGH_GLASS = (1.6, 1.4, 2.1, 1.1)
PLAIN, TILE = "gym_wall", "gym_tile"
RAIL = CHROME


def tall(*walls):
    """Reaches the next storey, beside a well."""
    return [{**w, "height": 4.0} for w in walls]


rooms = [
    room("lobby", [-8, 1.3, 8, 15], "gym_terrazzo", "gym_ceiling"),
    room("locker_room", [-20, 3, -8, 15], "gym_deck_tile", "gym_ceiling"),
    room("baths", [-20, -15, -8, 3], "gym_deck_tile", "gym_ceiling"),
    room("boxing_room", [-8, -15, 0.5, -5], "gym_rubber", "gym_ceiling"),
    room("studio", [0.5, -15, 8, -5], "gym_studio_floor", "gym_ceiling"),
    room("underwater_gallery", [8, -15, 10.4, 4.2], "gym_tile_cobalt", INK),
    room("underwater_end", [10.4, -15, 20, -12.7], "gym_tile_cobalt", INK),
    room("service_passage", [18.3, -12.7, 20, 4.2], "#8a8f94 r0.8", INK),
    room("pump_room", [8, 4.2, 20, 15], "#8a8f94 r0.8", "gym_ceiling"),
] + up(1,
    room("training_floor", [-8, 1.3, 8, 15], "gym_rubber", "gym_ceiling"),
    room("court", [-20, -15, -8, 15], "gym_court", "gym_ceiling"),
    room("natatorium", [8, -15, 20, 15], "gym_deck_tile", "gym_ceiling"),
    room("hall", [-8, -15, 8, -5], "gym_studio_floor", "gym_ceiling"),
) + up(2,
    room("cardio", [-8, 1.3, 8, 13.2], "gym_rubber", "gym_ceiling"),
    room("track_south", [-8, 13.2, 8, 15], "gym_track", "gym_ceiling"),
    room("track_west", [-20, -15, -8, 15], "gym_track", "gym_ceiling"),
    room("track_east", [8, -15, 20, 15], "gym_track", "gym_ceiling"),
    room("track_north", [-8, -15, 8, -5], "gym_track", "gym_ceiling"),
)

low, middle, high = core(PLAIN), core(PLAIN), core(PLAIN)
walls = [
    wall("facade_north_west", [-20, -15], [-8, -15], TILE, windows=HIGH_GLASS, thickness=0.3),
    wall("facade_north", [-8, -15], [8, -15], PLAIN, windows=GLASS, thickness=0.3),
    wall("facade_north_east", [8, -15], [20, -15], "gym_tile_cobalt", thickness=0.3),
    wall("facade_west", [-20, -15], [-20, 15], TILE, windows=HIGH_GLASS, thickness=0.3),
    wall("facade_south_west", [-20, 15], [-8, 15], TILE, windows=HIGH_GLASS, thickness=0.3),
    wall("facade_south", [-8, 15], [8, 15], PLAIN, windows=GLASS, thickness=0.3),
    wall("facade_south_east", [8, 15], [20, 15], PLAIN, thickness=0.3),
    wall("facade_east", [20, -15], [20, 15], PLAIN, thickness=0.3),
    *low,
    wall("locker_front", [-8, 1.3], [-8, 15], PLAIN, [gap("way", 2.6, 1.4, 2.4)]),
    wall("locker_back", [-20, 3], [-8, 3], TILE, [gap("way", 9.6, 1.8, 2.4)]),
    wall("baths_east", [-8, -15], [-8, -5], TILE, [door("way", 7.6)]),
    wall("studio_wall", [0.5, -15], [0.5, -5], PLAIN, [gap("way", 7.6, 1.8, 2.4)]),
    wall("studio_east", [8, -15], [8, -5], PLAIN, [door("way", 7.6)]),
    wall("lobby_east", [8, 1.3], [8, 15], PLAIN, [gap("way", 1.6, 1.5, 2.4)]),
    wall("pump_wall", [8, 4.2], [10.4, 4.2], PLAIN, [door("way", 1.2)]),
    wall("pump_wall_middle", [10.4, 4.2], [18.3, 4.2], PLAIN, height=2.4), # Up to the shallow end of the basin
    wall("pump_wall_east", [18.3, 4.2], [20, 4.2], PLAIN, [door("way", 0.85)]),
    wall("passage_end", [18.3, -12.7], [20, -12.7], "gym_tile_cobalt", [door("way", 0.85)]),
] + up(1,
    wall("facade_west", [-20, -15], [-20, 15], PLAIN, thickness=0.3),
    wall("facade_north_west", [-20, -15], [-8, -15], PLAIN, thickness=0.3),
    wall("facade_south_west", [-20, 15], [-8, 15], PLAIN, thickness=0.3),
    wall("facade_north", [-8, -15], [8, -15], PLAIN, windows=GLASS, thickness=0.3),
    wall("facade_south", [-8, 15], [8, 15], PLAIN, windows=GLASS, thickness=0.3),
    wall("facade_north_east", [8, -15], [20, -15], TILE, windows=GLASS, thickness=0.3),
    wall("facade_south_east", [8, 15], [20, 15], TILE, windows=GLASS, thickness=0.3),
    wall("facade_east", [20, -15], [20, 15], TILE, windows=GLASS, thickness=0.3),
    middle[0], *tall(*middle[1:]),
    *tall(wall("court_front", [-8, 1.3], [-8, 15], PLAIN, [gap("way", 2.6, 2.2, 2.6), {"id": "glass", "kind": "window", "at": 8.4, "width": 8.2, "height": 2.4, "sill": 1.0}]),
          wall("pool_front", [8, 1.3], [8, 15], PLAIN, [gap("way", 2.6, 2.2, 2.6), {"id": "glass", "kind": "window", "at": 8.4, "width": 8.2, "height": 2.4, "sill": 1.0}]),
          wall("hall_west", [-8, -15], [-8, -5], PLAIN, [gap("way", 7.4, 2.0, 2.6)]),
          wall("hall_east", [8, -15], [8, -5], PLAIN, [gap("way", 7.4, 2.0, 2.6)])),
) + up(2,
    wall("facade_north", [-20, -15], [20, -15], PLAIN, windows=GLASS, thickness=0.3),
    wall("facade_south", [-20, 15], [20, 15], PLAIN, windows=GLASS, thickness=0.3),
    wall("facade_west", [-20, -15], [-20, 15], PLAIN, windows=GLASS, thickness=0.3),
    wall("facade_east", [20, -15], [20, 15], PLAIN, windows=GLASS, thickness=0.3),
    *high,
    wall("hall_west", [-8, -13.2], [-8, -5], PLAIN),
    wall("hall_east", [8, -13.2], [8, -5], PLAIN),
)
wells = [
    well("basin", [10.4, -12.7, 18.3, 12.7], 0, 1, "gym_tile_cobalt"),
    well("stair_west", [-8, 6.8, -6.2, 13.1], 0, 1, ORANGE),
    well("stair_east", [6.2, 6.8, 8, 13.1], 1, 2, COBALT),
    well("over_court", [-18.2, -13.2, -8, 13.2], 1, 2, ORANGE),
    well("over_pool", [8, -13.2, 18.2, 13.2], 1, 2, COBALT),
    well("over_hall", [-8, -13.2, 8, -5], 1, 2, SKY),
]
flights = [
    stairs("up_west", -7.12, 13.0, 0, 1.5, 4.0, 6.2, "gym_rubber", rails="right", rail=RAIL),
    *on(1, stairs("up_east", 7.12, 13.0, 0, 1.5, 4.0, 6.2, "gym_rubber", rails="left", rail=RAIL)),
]
rails = up(1,
    rail("stair_side", [-6.2, 6.8], [-6.2, 13.1], RAIL), rail("stair_end", [-7.9, 13.1], [-6.2, 13.1], RAIL),
) + up(2,
    rail("stair_side", [6.2, 6.8], [6.2, 13.1], RAIL), rail("stair_end", [6.2, 13.1], [7.9, 13.1], RAIL),
    rail("court_west", [-18.2, -13.2], [-18.2, 13.2], RAIL, panel="glass"),
    rail("court_north", [-18.2, -13.2], [-8, -13.2], RAIL, panel="glass"),
    rail("court_south", [-18.2, 13.2], [-8, 13.2], RAIL, panel="glass"),
    rail("court_cardio", [-8, 1.35], [-8, 13.2], RAIL, panel="glass"),
    rail("hall_north", [-8, -13.2], [8, -13.2], RAIL, panel="glass"),
    rail("pool_east", [18.2, -13.2], [18.2, 13.2], RAIL, panel="glass"),
    rail("pool_north_a", [8, -13.2], [13.6, -13.2], RAIL, panel="glass"),
    rail("pool_north_b", [15.1, -13.2], [18.2, -13.2], RAIL, panel="glass"), # Between: the diving platform
    rail("pool_south", [8, 13.2], [18.2, 13.2], RAIL, panel="glass"),
    rail("pool_cardio", [8, 1.35], [8, 13.2], RAIL, panel="glass"),
)

props, lights, shots = [], [], []
for area in AREAS:
    if not (Path(__file__).parent / f"gym_{area}.py").exists():
        continue
    part = importlib.import_module("gym_" + area)
    for mine, name in ((props, "PROPS"), (lights, "LIGHTS"), (rooms, "ROOMS"), (walls, "WALLS"), (rails, "RAILS"), (shots, "VIEWS")):
        mine.extend(getattr(part, name, []))

wfloor("gym", 3.75, rooms, walls, props, lights, "#1c2b4a r0.6", wells=wells, stairs=flights, rails=rails)
for level, name, storey in ((18, "Lapwing Athletic Club", 0), (19, "Court and Pool", 1), (20, "Running Track", 2)):
    stop(level, name, "gym", storey)


def view(name, level, x, z, yaw, pitch=-5, y=1.67):
    return {"name": "gym_" + name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch}


views([
    view("lobby", 18, 0, 2.2, 180), view("training", 19, 0, 2.2, 180), view("cardio", 20, 0, 2.2, 180),
    view("court", 19, -8.7, 12.4, 28), view("court_above", 20, -9, 14.2, 25, -22),
    view("pool", 19, 9, 13.8, -20), view("pool_above", 20, 9, 14.2, -25, -22), view("underwater", 18, 9.2, 3.4, -30),
    view("hall", 19, -7.2, -5.8, -50), view("lockers", 18, -8.8, 14, 60), view("baths", 18, -8.8, 2, 45),
    view("boxing", 18, -0.2, -5.7, 40), view("studio", 18, 1.2, -5.7, -35), view("track", 20, 19.1, -12, 180), *shots,
], "gym_")
