#!/usr/bin/env python3
"""Lays out the Lanthorn Library on levels 28 and 29: the shell, and what each area puts in it.

  tools/floors/grand_library.py && scripts/generate --floor=grand_library

This file holds the walls, stairs, wells and general lights. Each lib_<area>.py beside it has
  PROPS   the props it makes, written to data/props/lib_<area>.json
  place() what it puts on the floor: {"props": [...], "lights": [...], "walls": [...]}, any of
          the lists in the floor's schema
  VIEWS   fixed views for scripts/shots
Edit those, not the JSON. The plan and the rules for each area are in docs/grand_library.md.
"""
import importlib

from lib_kit import *

FLOOR_ID = "grand_library"
HERE = Path(__file__).resolve().parent
NAMES = ["The Lanthorn Library", "Lanthorn Library, gallery"]
LOW_TOP, HIGH_TOP, HALL_TOP = 4.1, 4.2, 5.6


def out(id, a, c, mat, windows=None, height=None, **k): return {**wall(id, a, c, mat, windows=windows, thickness=0.3, height=height), **k}


rooms = on(LOW,
    room("hall", [-20, 1.3, 20, 15], FLOOR, PLASTER), room("stacks_low", [-20, -15, -8, 1.3], GLASS_FLOOR, GLASS_FLOOR),
    room("bindery", [-8, -15, 8, -5], PARQUET, PLASTER), room("children", [8, -15, 20, -5], CARPET, PLASTER), room("stair_hall", [8, -5, 20, 1.3], FLOOR, PLASTER),
    room("inside_east", [2, -5, 8, 1.3], BRICK, BRICK), room("inside_back", [-2, -5, 2, -1.6], BRICK, BRICK), room("inside_west", [-8, -5, -2, 1.3], BRICK, BRICK),
) + on(HIGH,
    room("gallery", [-20, 1.3, 20, 15], PARQUET, PLASTER, HALL_TOP), room("stacks_high", [-20, -15, -8, 1.3], GLASS_FLOOR, PLASTER),
    room("maps", [-8, -15, 8, -5], PARQUET, PLASTER), room("rare", [8, -15, 20, -5], CARPET, PLASTER), room("stair_top", [8, -5, 20, 1.3], FLOOR, PLASTER),
    room("upper_east", [2, -5, 8, 1.3], BRICK, BRICK), room("upper_back", [-2, -5, 2, -1.6], BRICK, BRICK), room("upper_west", [-8, -5, -2, 1.3], PARQUET, PLASTER),
)


def inner(level, top):
    n, south, west = (f"walls_{level}", *(([door_gap("hall_to_passage", 13)], [door_gap("stacks_to_passage", 2.6)]) if level == 28 else ([door_gap("study_to_gallery", 3)], None)))
    return [
        wall(f"core_south_{level}", [-8, 1.3], [8, 1.3], STONE, sorted([gap("elevator", 8, 1.2, 2.2), *south], key=lambda q: q["at"]), height=top),
        wall(f"core_west_{level}", [-8, -5], [-8, 1.3], BRICK, west, height=top), wall(f"core_east_{level}", [8, -5], [8, 1.3], STONE, height=top), wall(f"core_north_{level}", [-8, -5], [8, -5], OAK_DARK if level == 28 else PLASTER, height=top),
        wall(f"{n}_shaft_east", [2, -1.6], [2, 1.3], BRICK, height=top), wall(f"{n}_shaft_west", [-2, -1.6], [-2, 1.3], BRICK, height=top), wall(f"{n}_shaft_north", [-2, -1.6], [2, -1.6], BRICK, height=top),
        # The rooms between: bindery / maps, children / rare, stacks
        wall(f"north_west_{level}", [-8, -15], [-8, -5], PLASTER, [gap(f"bindery_to_stacks_{level}", 7, 1.3, 2.4)], height=top), wall(f"north_east_{level}", [8, -15], [8, -5], PLASTER, [gap(f"children_to_bindery_{level}", 7, 1.3, 2.4)], height=top),
        wall(f"stair_north_{level}", [8, -5], [20, -5], STONE, [gap(f"stair_to_children_{level}", 1.6, 1.3, 2.4)], height=top),
        wall(f"hall_north_west_{level}", [-20, 1.3], [-8, 1.3], STONE, [gap(f"hall_to_stacks_{level}", 6, 1.8, 2.7)], height=top), wall(f"hall_north_east_{level}", [8, 1.3], [20, 1.3], STONE, [gap(f"hall_to_stairs_{level}", 6, 2.6, 3.1)], height=top),
    ]
def door_gap(id, at): return gap(id, at, 0.95, 2.1)


HALL_WINDOWS = (2.2, 1.8, 1.0, 7.6)
walls = on(LOW,
    out("hall_south", [-20, 15], [20, 15], STONE, HALL_WINDOWS, LIFT + HALL_TOP), out("hall_west", [-20, 1.3], [-20, 15], STONE, height=LIFT + HALL_TOP), out("hall_east", [20, 1.3], [20, 15], STONE, height=LIFT + HALL_TOP),
    out("low_stacks_west", [-20, -15], [-20, 1.3], PLASTER, (0.7, 1.75, 1.0, 2.4), LIFT), out("low_stacks_north", [-20, -15], [-8, -15], PLASTER, height=LIFT),
    out("low_bindery_north", [-8, -15], [8, -15], PLASTER, (1.8, 0.8, 0.95, 2.6), LIFT), out("low_children_north", [8, -15], [20, -15], PLASTER, (1.4, 1.4, 0.6, 2.6), LIFT),
    out("low_children_east", [20, -15], [20, -5], PLASTER, (1.4, 1.4, 0.6, 2.6), LIFT), out("low_stair_east", [20, -5], [20, 1.3], STONE, height=LIFT), *inner(28, LOW_TOP),
) + on(HIGH,
    out("high_stacks_west", [-20, -15], [-20, 1.3], PLASTER, (0.7, 1.75, 1.0, 2.4), HIGH_TOP), out("high_stacks_north", [-20, -15], [-8, -15], PLASTER, height=HIGH_TOP),
    out("high_maps_north", [-8, -15], [8, -15], PLASTER, (1.8, 0.8, 0.95, 2.6), HIGH_TOP), out("high_rare_north", [8, -15], [20, -15], PLASTER, (0.8, 2.2, 1.2, 2.0), HIGH_TOP),
    out("high_rare_east", [20, -15], [20, -5], PLASTER, height=HIGH_TOP), out("high_stair_east", [20, -5], [20, 1.3], STONE, (1.6, 1.0, 0.5, 3.2), HIGH_TOP),
    *[{**w, "height": HALL_TOP if w["id"].startswith(("core_south", "hall_north")) else HIGH_TOP} for w in inner(29, HIGH_TOP)],
)

wells = [well("hall_well", [-17, 4.1, 17, 15], 0, 1, STONE), well("stair_well", [11.2, -4.92, 18.2, -2.4], 0, 1, STONE), well("iron_well", [-9.3, -6.2, -8.08, 0.2], 0, 1, IRON), well("hidden_well", [2.0, -4.95, 7.0, -3.85], 0, 1, BRICK)]
flights = [
    stairs("great_stair", 18.2, -3.65, 90, 2.3, LIFT, 7.0, STONE, runner=CARPET, rail=STONE, rails="left"), stairs("iron_stair", -8.7, -6.2, 180, 0.95, LIFT, 6.4, IRON, rail=IRON),
    stairs("hidden_stair", 7.0, -4.4, 90, 0.95, LIFT, 5.0, BRICK, rail=IRON, rails="left"),
]
rails = on(HIGH,
    rail("gallery_edge_north", [-16.95, 4.05], [16.95, 4.05], IRON), rail("gallery_edge_west", [-17.05, 4.05], [-17.05, 14.8], IRON), rail("gallery_edge_east", [17.05, 4.05], [17.05, 14.8], IRON),
    rail("stair_edge", [11.2, -2.35], [18.25, -2.35], IRON), rail("stair_end", [18.25, -4.85], [18.25, -2.35], IRON),
    rail("iron_edge", [-9.35, -6.25], [-9.35, 0.2], IRON), rail("iron_end", [-9.35, -6.25], [-8.1, -6.25], IRON),
    rail("hidden_edge", [2.0, -3.8], [7.05, -3.8], IRON), rail("hidden_end", [7.05, -4.9], [7.05, -3.8], IRON),
)
lights = on(LOW,
    glow("arrival_28", 0, 2.7, 3.4, 1.0, 6), glow("under_gallery_28", -13, 2.7, 3.4, 0.8, 6, rep=(2, 1, 26, 1)), glow("hall_high_28", -13.5, 9.5, 6.2, 1.4, 11, rep=(4, 1, 9, 1)),
    glow("stairs_28", 14, -0.6, 3.3, 1.1, 8), glow("stacks_28", -14, -11, 3.6, 0.8, 8, COLD, rep=(1, 2, 1, 8)), glow("bindery_28", -4, -10, 3.4, 1.0, 8, rep=(2, 1, 8, 1)), glow("children_28", 14, -10, 3.4, 1.2, 9),
    glow("inside_28_east", 5, -1, 2.6, 0.5, 5), glow("inside_28_west", -5, -2, 2.6, 0.6, 5), glow("inside_28_back", 0, -3.4, 2.6, 0.35, 4),
) + on(HIGH,
    glow("arrival_29", 0, 2.7, 3.8, 0.9, 6), glow("stairs_29", 13, -0.4, 3.5, 1.0, 8), glow("stacks_29", -14, -11, 3.6, 0.8, 8, COLD, rep=(1, 2, 1, 8)),
    glow("maps_29", -4, -10, 3.5, 1.0, 8, rep=(2, 1, 8, 1)), glow("rare_29", 14, -10, 3.4, 0.9, 8), glow("inside_29_west", -5, -2, 2.8, 0.8, 6), glow("inside_29_east", 5, -1.5, 2.6, 0.5, 5), glow("inside_29_back", 0, -3.4, 2.6, 0.35, 4),
)
parts = {"rooms": rooms, "walls": walls, "props": [], "lights": lights, "wells": wells, "stairs": flights, "landings": [], "rails": rails}
kits, shots = {}, [{"name": f"lib_{level}_{id}", "level": level, "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch} for level, id, x, z, yaw, pitch in (
    (28, "arrival", 0, 1.8, 180, 6), (28, "hall_west", 18, 13.5, 75, 6), (28, "hall_east", -18, 13.5, 285, 6), (28, "stairs", 19, 0.6, 60, 4), (28, "stacks", -14, 0.4, 0, 0), (28, "bindery", -7, -6, 310, -4), (28, "children", 9, -6, 310, -4),
    (28, "passage", 5, 0.6, 20, 0), (28, "lost", -3, 0.6, 50, 0), (29, "gallery", 0, 2.2, 180, -8), (29, "gallery_west", -18.6, 13.8, 300, -10), (29, "stairs", 9, 0.6, 290, -4), (29, "stacks", -14, 0.4, 0, 0),
    (29, "maps", -7, -6, 310, -4), (29, "rare", 9, -6, 310, -4), (29, "study", -3, 0.6, 50, 0), (29, "upper_east", 7.4, 0.8, 50, 0))]
sys.path.insert(0, str(HERE))
for path in sorted(HERE.glob("lib_*.py")):
    area = path.stem.removeprefix("lib_")
    if area == "kit":
        continue
    module = importlib.import_module(path.stem)
    assert Path(module.__file__) == path, f"{module.__file__} hides {path.name}"
    kits[area] = module.PROPS
    for kind in module.PROPS:
        assert kind.startswith(f"lib_{area}_"), f"{path.name}: prop {kind} must start with lib_{area}_"
    for key, items in module.place().items():
        for item in items:
            assert item["id"].startswith(area), f"{path.name}: {item['id']} must start with {area}"
        parts.setdefault(key, []).extend(items)
    shots += [{**v, "name": f"lib_{area}_{v['name']}"} for v in getattr(module, "VIEWS", [])]
for area, props in kits.items():
    if props:
        wprops(f"lib_{area}", props)
for n, name in enumerate(NAMES):
    stop(28 + n, name, FLOOR_ID, n)
path = R / "data/building.json"
path.write_text(re.sub(r'("floor": "%s", "storey": 1)(, "lift": [\d.]+)? }' % FLOOR_ID, r'\1, "lift": %s }' % LIFT, path.read_text()))
wfloor(FLOOR_ID, LOW_TOP, *([{**q, "height": q.get("height", HIGH_TOP if q.get("storey") else LOW_TOP)} for q in parts.pop(key)] for key in ("rooms", "walls")),
       parts.pop("props"), parts.pop("lights"), light_detail=0.7, **parts)
views(shots, "lib_")

path = R / "data/views.json"
text = path.read_text()
if f'"name": "{FLOOR_ID}"' not in text: # For scripts/bench
    route = [[0, 1.67, 2.6, 180], [-12, 1.67, 3, 230], [-14, 1.67, 13, 290], [16, 1.67, 13, 60], [14, 1.67, 0, 0], [19, 1.67, -1, 60], [10, 1.67, -9, 300], [-6, 1.67, -8, 270], [-14, 1.67, -8, 0],
             [0, 6.07, 2.6, 180], [-18.5, 6.07, 8, 270], [-14, 6.07, -8, 0], [0, 6.07, -8, 60], [14, 6.07, -8, 300], [0, 6.07, 3, 180]]
    path.write_text(text.replace('"routes": [\n', '"routes": [\n    ' + json.dumps({"name": FLOOR_ID, "level": 28, "seconds": 28, "path": route}) + ",\n", 1))
