#!/usr/bin/env python3
"""Lays out the secret lab on level 51: the shell, and what each area puts in it.

  tools/floors/secret_lab.py && scripts/generate --floor=secret_lab

This file holds the walls, the control gallery and the general lights. Each lab_<area>.py
beside it has
  PROPS   the props it makes, written to data/props/lab_<area>.json
  place() what it puts on the floor: {"props": [...], "lights": [...], "walls": [...]}, any of
          the lists in the floor's schema
  VIEWS   fixed views for scripts/shots
Edit those, not the JSON. The plan and the rules for each area are in docs/secret_lab.md.
"""
import importlib

from lab_kit import *

FLOOR_ID = "secret_lab"
HERE = Path(__file__).resolve().parent

rooms = [
    room("office", [-4.5, 1.3, 4.5, 7.3], BROWN, CEILING, 2.9),
    room("airlock", [-9.5, 1.3, -4.5, 7.3], FLOOR, CEILING, 3.0),
    room("west_passage", [-20, -2.2, -2, 1.3], FLOOR, CEILING, 3.0),
    room("east_passage", [2, -2.2, 20, 1.3], FLOOR, CEILING, 3.0),
    room("hangar", [-20, -15, 4, -2.2], APRON, "#3c3d3b r0.95", TALL),
    room("physics", [4, -8, 20, -2.2], FLOOR, CEILING),
    room("centrifuge", [4, -15, 12.5, -8], CONCRETE, "#55564f r0.95"),
    room("test_cell", [12.5, -15, 20, -8], CONCRETE, "#55564f r0.95"),
    room("signals", [-20, 1.3, -9.5, 9.3], FLOOR, CEILING),
    room("crates", [-20, 9.3, -9.5, 15], CONCRETE, "#55564f r0.95"),
    room("briefing", [-9.5, 7.3, -1.5, 15], FLOOR, CEILING),
    room("observation", [-1.5, 7.3, 4.5, 10.3], FLOOR, CEILING, 2.8),
    room("interview", [-1.5, 10.3, 4.5, 15], FLOOR, CEILING, 2.8),
    room("colonel", [4.5, 7.3, 9, 15], BROWN, CEILING, 3.0),
    room("canteen", [4.5, 1.3, 9, 7.3], FLOOR, CEILING, 3.0),
    room("life", [9, 1.3, 20, 9], FLOOR, CEILING),
    room("specimens", [9, 9, 20, 15], FLOOR, CEILING),
]
DOORS_WIDE, DOORS_HIGH = 11.4, 6.2 # The hangar's doors, x -14.7 to -3.3
walls = [
    # The elevator
    wall("core_south", [-4.5, 1.3], [4.5, 1.3], DRAB, [gap("elevator", 4.5, 1.2, 2.2)]),
    wall("core_west", [-2, -2.2], [-2, 1.3], WALL), wall("core_east", [2, -2.2], [2, 1.3], WALL),
    # Outside. Nobody is meant to know there is anything here, so there are no windows.
    wall("facade_north_hangar", [-20, -15], [4, -15], CONCRETE, [gap("bay", 11, DOORS_WIDE, DOORS_HIGH)], thickness=0.3, height=TALL),
    wall("facade_north", [4, -15], [20, -15], CONCRETE, thickness=0.3),
    wall("facade_west_hangar", [-20, -15], [-20, -2.2], CONCRETE, thickness=0.3, height=TALL),
    wall("facade_west", [-20, -2.2], [-20, 15], WALL, thickness=0.3),
    wall("facade_east", [20, -15], [20, 15], WALL, thickness=0.3),
    wall("facade_south", [-20, 15], [20, 15], WALL, thickness=0.3),
    # The hangar
    wall("hangar_south", [-20, -2.2], [4, -2.2], CONCRETE, [gap("passage_to_hangar", 11, 4.4, 2.9), gap("hangar_to_east", 23, 1.5, 2.4)], height=TALL),
    wall("hangar_east", [4, -15], [4, -2.2], CONCRETE, [door("hangar_to_physics", 11.3, 1.1, 2.2)], height=TALL),
    # The front office and the way in. Its west wall has a gap that the front area fills with a cabinet.
    wall("office_west", [-4.5, 1.3], [-4.5, 7.3], DRAB, [gap("secret_door", 4.2, 1.1, 2.15)]),
    wall("office_east", [4.5, 1.3], [4.5, 7.3], DRAB),
    wall("airlock_north", [-9.5, 1.3], [-4.5, 1.3], WALL, [door("airlock_to_passage", 2.5, 1.1, 2.2)]),
    # South of the passages
    wall("signals_north", [-20, 1.3], [-9.5, 1.3], WALL, [door("passage_to_signals", 5.5)]),
    wall("signals_east", [-9.5, 1.3], [-9.5, 9.3], WALL),
    wall("signals_south", [-20, 9.3], [-9.5, 9.3], WALL, [door("signals_to_crates", 8.0)]),
    wall("crates_east", [-9.5, 9.3], [-9.5, 15], WALL, [door("briefing_to_crates", 3.2, 1.1)]),
    wall("south_rooms", [-9.5, 7.3], [9, 7.3], WALL, [door("canteen_to_colonel", 16.0)]),
    wall("briefing_east", [-1.5, 7.3], [-1.5, 15], WALL, [door("briefing_to_observation", 1.3)]),
    wall("one_way_glass", [-1.5, 10.3], [4.5, 10.3], WALL, [window("glass", 2.3, 2.0, 1.15, 1.0), door("observation_to_interview", 5.2)]),
    wall("colonel_west", [4.5, 7.3], [4.5, 15], WALL, [door("colonel_to_observation", 1.3)]),
    wall("canteen_north", [4.5, 1.3], [9, 1.3], WALL, [door("passage_to_canteen", 2.3)]),
    wall("life_west", [9, 1.3], [9, 15], WALL, [door("canteen_to_life", 4.6)]),
    wall("life_north", [9, 1.3], [20, 1.3], WALL, [door("passage_to_life", 4.5, 1.1)]),
    wall("life_south", [9, 9], [20, 9], WALL, [door("life_to_specimens", 3.0, 1.1), window("specimen_window", 7.2, 3.0, 1.2, 0.95)]),
    # Physics
    wall("physics_south", [4, -2.2], [20, -2.2], WALL, [door("passage_to_physics", 8.5, 1.1)]),
    wall("physics_north", [4, -8], [20, -8], CONCRETE, [window("centrifuge_window", 2.6, 2.4, 1.2, 0.95), door("physics_to_centrifuge", 6.4, 1.1), door("physics_to_cell", 10.6, 1.1), window("cell_window", 13.6, 2.4, 1.2, 0.95)]),
    wall("cell_west", [12.5, -15], [12.5, -8], CONCRETE),
]
# The control gallery looks down on the craft from the hangar's east end.
# Its stairs come down beside the big doors, clear of the opening, so the gallery steps back where they arrive.
flights = [stairs("gallery_stairs", -3.103, -14.1, -90, 1.2, GALLERY, 3.9, STEEL, rail=YELLOW)]
landings = [landing("gallery", [0.2, -13.45, 3.95, -5.6], GALLERY, "plant_plate"), landing("gallery_head", [0.8, -14.85, 3.95, -13.45], GALLERY, "plant_plate")]
rails = [rail("gallery_corner", [0.25, -13.45], [0.8, -13.45], YELLOW, y=GALLERY), rail("gallery_edge", [0.25, -13.45], [0.25, -5.65], YELLOW, y=GALLERY), rail("gallery_end", [0.25, -5.65], [3.9, -5.65], YELLOW, y=GALLERY)]

lights = [
    tubes("office_light", 0, 3.0, 2.9, 1.0, 6.5), tubes("office_light_south", 0, 5.8, 2.9, 0.8, 5.5),
    tubes("airlock_light", -7, 4.3, 3.0, 0.9, 6),
    tubes("west_passage_light", -17, -0.45, 3.0, 0.9, 6, rep=(3, 1, 6, 0)), tubes("east_passage_light", 5, -0.45, 3.0, 0.9, 6, rep=(3, 1, 6, 0)),
    *[Lt(f"hangar_flood_{i}", x, z, TALL - 0.3, (0.7, 0.7), 2.2, 11, FLOOD) for i, (x, z) in enumerate(((-16.5, -12), (-16.5, -5), (-9, -8.6), (-2, -5), (-1.6, -12)))],
    tubes("gallery_light", 2.1, -10, 5.4, 0.7, 5),
    tubes("physics_light", 7, -5.1, rep=(3, 1, 5, 0)), tubes("centrifuge_light", 8.2, -11.5, e=0.9, r=7), tubes("cell_light", 16.2, -11.5, e=0.8, r=6.5),
    tubes("signals_light", -17, 5.2, e=0.7, rep=(2, 1, 4.8, 0)), tubes("crates_light", -17, 12.2, e=0.6, rep=(2, 1, 4.8, 0)),
    tubes("briefing_light", -5.5, 9.4, e=0.8), tubes("briefing_light_south", -5.5, 13, e=0.7),
    tubes("observation_light", 1.5, 8.8, 2.8, 0.3, 4), tubes("interview_light", 1.5, 12.6, 2.8, 1.0, 5.5),
    tubes("colonel_light", 6.75, 11, 3.0, 0.7, 6), tubes("canteen_light", 6.75, 4.3, 3.0, 0.9, 6),
    tubes("life_light", 12, 5.1, rep=(2, 1, 5, 0)), tubes("specimens_light", 12, 12, e=0.8, rep=(2, 1, 5, 0)),
]

parts = {"rooms": rooms, "walls": walls, "props": [], "lights": lights, "stairs": flights, "landings": landings, "rails": rails}
shots = [{"name": f"secret_lab_{id}", "level": 51, "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch} for id, x, z, yaw, pitch in (
    ("office", 0, 2.0, 180, -4), ("way_in", 2.5, 3, 125, -6), ("airlock", -5.2, 6.6, 50, -4), ("west_passage", -19, -0.5, 270, 0), ("east_passage", 19, -0.5, 90, 0), ("arrival", -9, 0.6, 0, 8),
    ("hangar_west", -18.8, -3.4, 315, 8), ("hangar_east", 0, -3.2, 60, 10), ("under_gallery", -1, -7, 290, 0), ("physics", 4.8, -2.9, 290, -4), ("physics_east", 19.2, -2.9, 65, -4),
    ("centrifuge", 11.7, -8.7, 40, -4), ("test_cell", 13.2, -8.7, 320, -4), ("signals", -10.2, 2, 125, -4), ("signals_back", -19.2, 8.6, 305, -4), ("crates", -10.2, 14.3, 65, -4),
    ("briefing", -2.2, 14.2, 45, -4), ("observation", 3.9, 7.9, 120, -4), ("interview", 3.8, 14.4, 45, -4), ("colonel", 8.4, 7.9, 155, -4), ("canteen", 8.4, 6.7, 35, -4),
    ("life", 9.7, 2, 235, -4), ("life_back", 19.3, 8.3, 50, -4), ("specimens", 9.7, 9.7, 235, -4))]
shots.append({"name": "secret_lab_gallery", "level": 51, "at": [2.6, GALLERY + 1.67, -7], "yaw": 80, "pitch": -12})
kits = {}
for path in sorted(HERE.glob("lab_*.py")):
    area = path.stem.removeprefix("lab_")
    if area == "kit":
        continue
    module = importlib.import_module(path.stem)
    kits[area] = module.PROPS
    for kind in module.PROPS:
        assert kind.startswith(f"lab_{area}_"), f"{path.name}: prop {kind} must start with lab_{area}_"
    for key, items in module.place().items():
        for item in items:
            assert item["id"].startswith(f"{area}_"), f"{path.name}: {item['id']} must start with {area}_"
        parts.setdefault(key, []).extend(items)
    shots += [{"level": 51, **v, "name": f"secret_lab_{area}_{v['name']}"} for v in getattr(module, "VIEWS", [])]
for area, props in kits.items():
    if props:
        wprops(f"lab_{area}", props, apart=True)
stop(51, "Weights and Measures Annex", FLOOR_ID)
wfloor(FLOOR_ID, H, *(parts.pop(key) for key in ("rooms", "walls", "props", "lights")), baseboard="#25231f r0.55", faint_light={"color": "#c9c3b4", "energy": 0.12}, **parts)
path = R / f"data/floors/{FLOOR_ID}.json" # Many busy rooms, so nothing behind a wall is drawn.
path.write_text(path.read_text().replace(f'  "height": {H},\n', f'  "height": {H},\n  "walls_hide": true,\n', 1))
views(sorted(shots, key=lambda view: "use" in view), "secret_lab_") # Stations left in use would spoil later pictures.

path = R / "data/views.json"
text = path.read_text()
if f'"name": "{FLOOR_ID}"' not in text: # For scripts/bench
    route = [[0, 1.67, 2.6, 180], [-3.6, 1.67, 5.5, 90], [-7, 1.67, 4, 0], [-9, 1.67, -0.4, 0], [-3, 1.67, -3.4, 60], [3, 1.67, -3.4, 200], [12.5, 1.67, -0.4, 0], [12.5, 1.67, -4, 60],
             [13.5, 1.67, 3, 200], [6.8, 1.67, 4, 180], [6.8, 1.67, 9, 90], [-4, 1.67, 9, 160], [-11, 1.67, 12.5, 60], [-12, 1.67, 7, 45]]
    text = text.replace('"routes": [\n', '"routes": [\n    ' + json.dumps({"name": FLOOR_ID, "level": 51, "seconds": 26, "path": route}) + ",\n", 1)
    path.write_text(text)
