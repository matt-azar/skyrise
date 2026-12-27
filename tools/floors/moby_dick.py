#!/usr/bin/env python3
"""Lays out the Moby Dick floor on levels 53 to 56: the shell, and what each area puts in it.

  tools/floors/moby_dick.py && scripts/generate --floor=moby_dick

This file holds the outside walls, stairs, wells and a few general lights. Each moby_<area>.py
beside it has
  PROPS   the props it makes, written to data/props/moby_<area>.json
  place() what it puts on the floor: {"props": [...], "lights": [...], "walls": [...]}, any of
          the lists in the floor's schema
  VIEWS   fixed views for scripts/shots
Edit those, not the JSON. The plan and the rules for each area are in docs/moby_dick.md.
"""
import importlib
from pathlib import Path

from moby_kit import *

FLOOR = "moby_dick"
HERE = Path(__file__).resolve().parent
NAMES = ["The Deep", "Below Decks", "The Wharf", "Masthead"]


def window(id, at, w=1.1, h=1.3, sill=0.9): return {**gap(id, at, w, h), "kind": "window", "sill": sill}
def out(id, a, c, mat, windows=None, height=None, **k): return {**wall(id, a, c, mat, windows=windows, thickness=0.3, height=height), **k}


rooms = on(DEEP,
    room("deep", [-20, 1.3, 20, 15], SAND, "#04090b r0.9"),
    room("deep_stairs", [8, -5, 20, 1.3], SAND, "#04090b r0.9"),
    room("nursery", [-20, -15, -8, 1.3], SAND, "#04090b r0.9"),
    room("bower", [-8, -15, 8, -5], SAND, "#04090b r0.9"),
    room("whiteness", [8, -15, 20, -5], "#e9ebea r0.6", "#e9ebea r0.8"),
) + on(BELOW,
    room("cabin", [-20, 5, -12.5, 15], TIMBER, WHITE), room("mess", [-12.5, 5, -6, 15], TIMBER, WHITE),
    room("staterooms", [-20, 1.3, -6, 5], TIMBER, TIMBER), room("hold", [-6, 1.3, 12, 15], TIMBER, TIMBER),
    room("forecastle", [12, 1.3, 20, 15], TIMBER, TIMBER),
    room("forge", [8, -5, 20, 1.3], TIMBER, TIMBER, 3.9), room("blubber_room", [8, -15, 20, -5], TIMBER, TIMBER, 3.9),
    room("library", [-8, -15, 8, -5], TIMBER, WHITE, 3.9), room("stacks", [-20, -15, -8, 1.3], TIMBER, TIMBER, 3.9),
) + on(WHARF,
    room("wharf", [-20, 1.3, 20, 4.4], WHARF_PLANK, TIMBER), room("lane", [8, -15, 12, 1.3], COBBLE, TIMBER),
    room("deck_mid", [-14, 5.6, 8.5, 13.2], DECK, "none"), room("deck_stern", [-17, 6.6, -14, 12.2], DECK, "none"),
    room("deck_bow", [8.5, 6.6, 11.5, 12.2], DECK, "none"), room("deck_head", [11.5, 7.8, 13.6, 11.0], DECK, "none"),
    room("inn", [-20, -15, -8, 1.3], TIMBER, TIMBER), room("chapel", [-8, -15, 8, -5], TIMBER, WHITE),
    room("chowder", [12, -15, 20, -3], TIMBER, TIMBER), room("counting_house", [12, -3, 20, 1.3], TIMBER, TIMBER),
) + on(ALOFT,
    room("aloft", [-20, 1.3, 20, 15], WHARF_PLANK, "moby_sky"), room("inn_upstairs", [-20, -15, -8, 1.3], TIMBER, PLASTER, 3.0),
    room("chapel_gallery", [-8, -15, 8, -5], TIMBER, WHITE), room("sail_loft", [8, -15, 20, 1.3], TIMBER, TIMBER),
)

EAST_WAY = [8.0, 11.0] # The stairs climb at x 8.15 to 10.05, and people walk around them to x 12.
walls = on(DEEP,
    out("deep_west", [-20, -15], [-20, 15], ROCK, height=6.0), out("deep_east", [20, -5], [20, 15], ROCK, height=6.0),
    out("deep_south", [-20, 15], [20, 15], ROCK, height=6.0), out("deep_north", [-20, -15], [8, -15], ROCK, height=6.0),
    out("white_north", [8, -15], [20, -15], "#e9ebea r0.7", height=6.0), out("white_east", [20, -15], [20, -5], "#e9ebea r0.7", height=6.0),
    wall("deep_core_south", [-8, 1.3], [8, 1.3], ROCK, [gap("elevator", 8, 1.2, 2.2)]), wall("deep_core_west", [-8, -5], [-8, 1.3], ROCK),
    wall("deep_core_east", [8, -5], [8, 1.3], ROCK), wall("deep_core_north", [-8, -5], [8, -5], ROCK),
    wall("nursery_south", [-20, 1.3], [-8, 1.3], ROCK, [gap("deep_to_nursery", 6, 2.4, 2.8)]),
    wall("bower_west", [-8, -15], [-8, -5], ROCK, [gap("nursery_to_bower", 6.5, 1.8, 2.6)]),
    wall("bower_east", [8, -15], [8, -5], ROCK, [gap("bower_to_white", 6.5, 1.4, 2.4)]),
    wall("white_south", [8, -5], [20, -5], ROCK, [gap("stairs_to_white", 7.5, 1.4, 2.4)]),
) + on(BELOW,
    out("below_west", [-20, 5], [-20, 15], WHITE, (1.5, 0.5, 0.8, 1.3), 3.0), # The stern windows. The hall's own walls go on from 3.0
    out("below_west_staterooms", [-20, 1.3], [-20, 5], TIMBER, height=3.0),
    out("below_south", [-20, 15], [12, 15], TIMBER, (0.5, 2.5, 1.2, 0.5), 3.0), out("below_south_forecastle", [12, 15], [20, 15], TIMBER, (0.4, 2.2, 1.3, 0.4), 3.0),
    out("below_east", [20, 1.3], [20, 15], TIMBER, height=3.0), out("below_east_forge", [20, -15], [20, 1.3], TIMBER, (0.8, 2.0, 1.2, 1.2), 4.4),
    out("below_north", [-20, -15], [20, -15], TIMBER, (1.2, 1.2, 0.9, 2.2), 4.4), out("below_west_stacks", [-20, -15], [-20, 1.3], TIMBER, height=4.4),
    wall("below_core_south", [-8, 1.3], [8, 1.3], TIMBER, [gap("elevator", 8, 1.2, 2.2)], height=2.75), wall("below_core_west", [-8, -5], [-8, 1.3], TIMBER),
    wall("below_core_east", [8, -5], [8, 1.3], TIMBER), wall("below_core_north", [-8, -5], [8, -5], WHITE),
    wall("stacks_south", [-20, 1.3], [-8, 1.3], TIMBER, [door("staterooms_to_stacks", 10)]),
    wall("library_west", [-8, -15], [-8, -5], WHITE, [gap("library_to_stacks", 6, 1.6, 2.4)]),
    wall("library_east", [8, -15], [8, -5], WHITE, [door("blubber_to_library", 5)]),
    wall("forge_north", [11, -5], [20, -5], TIMBER, [gap("forge_to_blubber", 5, 1.6, 2.4)]),
    wall("forge_south", [10.1, 1.3], [20, 1.3], TIMBER, [gap("hold_to_forge", 1.05, 1.5, 2.3)]),
    wall("staterooms_south", [-20, 5], [-6, 5], WHITE, [door("to_cabin", 5, mat=CABIN_DOOR), door("to_mess", 11, mat=CABIN_DOOR)], height=2.75),
    wall("cabin_east", [-12.5, 5], [-12.5, 15], WHITE, [door("mess_to_cabin", 7.5, mat=CABIN_DOOR)], height=2.75),
    wall("hold_west", [-6, 1.3], [-6, 15], TIMBER, [gap("hold_to_staterooms", 1.9, 1.1, 2.1), door("hold_to_mess", 11.6)], height=2.75),
    wall("forecastle_west", [12, 1.3], [12, 15], TIMBER, [gap("hold_to_forecastle", 4.5, 1.2, 2.1), gap("hold_to_forecastle_south", 11, 1.2, 2.1)], height=2.75),
) + on(WHARF,
    out("wharf_west", [-20, 1.3], [-20, 15], "metal_dark", (2.6, 0.4, 0.2, 3.5), 4.2, bottom=-1.4), out("wharf_east", [20, 1.3], [20, 15], "metal_dark", (2.6, 0.4, 0.2, 3.5), 4.2, bottom=-1.4),
    out("wharf_south", [-20, 15], [20, 15], "metal_dark", (2.6, 0.4, 0.2, 3.5), 4.2, bottom=-1.4),
    out("inn_west", [-20, -15], [-20, 1.3], BOARD, (0.9, 2.2, 0.9, 1.3), 4.2), out("inn_north", [-20, -15], [-8, -15], BOARD, height=4.2),
    out("chapel_north", [-8, -15], [8, -15], WHITE, (1.0, 1.9, 1.2, 2.5), 4.2), out("lane_north", [8, -15], [12, -15], SIDING, (1.6, 1.0, 0.6, 2.4), 4.2),
    out("chowder_north", [12, -15], [20, -15], BOARD, (0.9, 1.6, 0.9, 1.3), 4.2), out("chowder_east", [20, -15], [20, 1.3], BOARD, (0.9, 1.6, 0.9, 1.3), 4.2),
    wall("wharf_core_south", [-8, 1.3], [8, 1.3], SIDING, [gap("elevator", 8, 1.2, 2.2)]), wall("wharf_core_west", [-8, -5], [-8, 1.3], BOARD),
    wall("wharf_core_east", [8, -5], [8, 1.3], SIDING), wall("wharf_core_north", [-8, -5], [8, -5], WHITE),
    wall("inn_front", [-20, 1.3], [-8, 1.3], SIDING, [window("inn_window_1", 2.2, 1.6), window("inn_window_2", 5.6, 1.6), door("wharf_to_inn", 9.4, 1.05, mat=FRONT_DOOR)]),
    wall("chapel_west", [-8, -15], [-8, -5], WHITE), wall("chapel_east", [8, -15], [8, -5], WHITE, [door("lane_to_chapel", 6.2, 1.2, 2.3, CHAPEL_DOOR)]),
    wall("lane_east", [12, -15], [12, 1.3], SIDING, [window("chowder_window", 3.0, 1.6), door("lane_to_chowder", 7.0, mat=FRONT_DOOR), door("lane_to_counting", 14.2, mat=FRONT_DOOR)]),
    wall("counting_north", [12, -3], [20, -3], BOARD), wall("counting_front", [12, 1.3], [20, 1.3], SIDING, [window("counting_window_1", 2.4, 1.3), window("counting_window_2", 5.6, 1.3)]),
) + on(ALOFT,
    out("aloft_west", [-20, 1.3], [-20, 15], "metal_dark", (2.6, 0.4, 0.2, 4.4)), out("aloft_east", [20, 1.3], [20, 15], "metal_dark", (2.6, 0.4, 0.2, 4.4)),
    out("aloft_south", [-20, 15], [20, 15], "metal_dark", (2.6, 0.4, 0.2, 4.4)),
    out("upstairs_west", [-20, -15], [-20, 1.3], PLASTER, (0.9, 2.2, 0.9, 1.3)), out("upstairs_north", [-20, -15], [-8, -15], PLASTER),
    out("gallery_north", [-8, -15], [8, -15], WHITE, (1.0, 1.9, 0.6, 2.8)), out("loft_north", [8, -15], [20, -15], TIMBER, (1.6, 1.0, 0.8, 2.6)), out("loft_east", [20, -15], [20, 1.3], TIMBER, (1.6, 1.0, 0.8, 2.6)),
    wall("aloft_core_south", [-8, 1.3], [8, 1.3], SIDING, [gap("elevator", 8, 1.2, 2.2)]), wall("aloft_core_west", [-8, -5], [-8, 1.3], PLASTER),
    wall("aloft_core_east", [8, -5], [8, 1.3], TIMBER), wall("aloft_core_north", [-8, -5], [8, -5], WHITE),
    wall("upstairs_front", [-20, 1.3], [-8, 1.3], SIDING, [window("bedroom_window_1", 2.2, 1.1), window("bedroom_window_2", 5.6, 1.1), door("aloft_to_inn", 10.4, mat=FRONT_DOOR)]),
    wall("gallery_west", [-8, -15], [-8, -5], WHITE), wall("gallery_east", [8, -15], [8, -5], WHITE, [door("loft_to_gallery", 8.7, mat=PLANK_DOOR)]),
    wall("loft_front", [10.1, 1.3], [20, 1.3], SIDING, [gap("aloft_to_loft", 1.05, 1.5, 2.3), window("loft_window", 5.5, 1.8, 1.6)]),
)

STAIRS = [8.15, -4.9, 10.05, 1.3]
wells = [
    well("stair_well", STAIRS, 0, 3, BEAM), well("sky_well", [-20, 3.6, 20, 15], 2, 3, BEAM), well("nave_well", [-8, -15, 8, -7.6], 2, 3, WHITE),
    well("companion_well", [-5.8, 8.9, -1.0, 9.9], 1, 2, BEAM), well("inn_well", [-15.0, -14.85, -9.6, -13.5], 2, 3, BEAM),
]
flights = [
    {**stairs("stairs_53", 9.1, 2.9, 0, 1.7, 6.0, 7.8, WHARF_PLANK, rail=BEAM), "storey": DEEP}, {**stairs("stairs_54", 9.1, 1.3, 0, 1.7, 4.4, 6.2, WHARF_PLANK, rail=BEAM), "storey": BELOW},
    {**stairs("stairs_55", 9.1, 1.3, 0, 1.7, 4.2, 6.2, WHARF_PLANK, rail=BEAM), "storey": WHARF},
    {**stairs("companion", -1.0, 9.4, 90, 0.95, 4.4, 4.8, BEAM, rail=BEAM), "storey": BELOW},
    {**stairs("inn_stairs", -9.6, -14.17, 90, 1.25, 4.2, 5.4, BEAM, rail=BEAM), "storey": WHARF},
]
landings = on(WHARF, landing("gangway", [-9.0, 4.3, -7.4, 5.7], 0, DECK))
rails = [q for n in (BELOW, WHARF, ALOFT) for q in on(n, rail(f"stair_edge_{53 + n}", [10.1, -4.9], [10.1, 1.3], BEAM))] + on(ALOFT,
    rail("stair_end", [8.1, 1.35], [10.1, 1.35], BEAM), rail("aloft_edge_west", [-20, 3.55], [0.12, 3.55], BEAM), rail("aloft_edge_east", [1.08, 3.55], [20, 3.55], BEAM), rail("gallery_edge", [-8, -7.55], [8, -7.55], WHITE),
    rail("inn_stair_edge", [-15.0, -13.45], [-9.6, -13.45], BEAM), rail("inn_stair_end", [-9.55, -14.9], [-9.55, -13.45], BEAM),
) + on(WHARF,
    rail("gangway_west", [-9.0, 4.35], [-9.0, 5.7], BEAM), rail("gangway_east", [-7.4, 4.35], [-7.4, 5.7], BEAM),
    rail("companion_north", [-5.8, 8.85], [-1.0, 8.85], BEAM), rail("companion_south", [-5.8, 9.95], [-1.0, 9.95], BEAM), rail("companion_end", [-0.95, 8.85], [-0.95, 9.95], BEAM),
)


def glow(id, x, z, y, e=1.0, r=6, c=OIL, rep=None): return Lt(id, x, z, y, (0.2, 0.2), e, r, c, panel=False, rep=rep)


lights = [glow(f"stairs_{53 + n}", 11.0, -1.6, [4.6, 3.2, 3.3, 3.6][n], 0.9, 6, BENEATH if n == 0 else OIL) for n in range(4)]
lights = [{**l, "storey": n} for n, l in enumerate(lights)] + [{**glow(f"arrival_{53 + n}", 0, 2.4, [3.4, 2.4, 3.2, 3.2][n], 1.0, 6, BENEATH if n == 0 else OIL), "storey": n} for n in range(4)]

SHELL = {}
parts = {"rooms": rooms, "walls": walls, "props": [], "lights": lights, "wells": wells, "stairs": flights, "landings": landings, "rails": rails}
kits, shots = {"shell": SHELL}, [{"name": f"moby_{53 + n}_{id}", "level": 53 + n, "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch}
    for n in range(4) for id, x, z, yaw, pitch in (("arrival", 0, 2.0, 180, 2), ("west", -19, 2.6, 250, 0), ("stairs", 11.2, 2.6, 20, 2))]
for path in sorted(HERE.glob("moby_*.py")):
    area = path.stem.removeprefix("moby_")
    if area in ("kit", "dick"):
        continue
    sys.path.insert(0, str(HERE)) # Other folders have files of the same names, and an area may have put one first.
    module = importlib.import_module(path.stem)
    assert Path(module.__file__) == path, f"{module.__file__} hides {path.name}"
    kits[area] = module.PROPS
    for kind in module.PROPS:
        assert kind.startswith(f"moby_{area}_"), f"{path.name}: prop {kind} must start with moby_{area}_"
    for key, items in module.place().items():
        for item in items:
            assert item["id"].startswith(area), f"{path.name}: {item['id']} must start with {area}"
        parts.setdefault(key, []).extend(items)
    shots += [{**v, "name": f"moby_{area}_{v['name']}"} for v in getattr(module, "VIEWS", [])]
for area, props in kits.items():
    if props:
        wprops(f"moby_{area}", props, apart=True)
for n, name in enumerate(NAMES):
    stop(53 + n, name, FLOOR, n)
path = R / "data/building.json"
text = path.read_text()
for n in (1, 2, 3):
    text = re.sub(r'("floor": "moby_dick", "storey": %d)(, "lift": [\d.]+)? }' % n, r'\1, "lift": %s }' % LIFT[n], text)
path.write_text(text)
wfloor(FLOOR, 5.6, *([{**q, "height": q.get("height", CEILING[q.get("storey", 0)] if key == "rooms" else 3.9 if q.get("storey") == BELOW else CEILING[q.get("storey", 0)])} for q in parts.pop(key)] for key in ("rooms", "walls")),
       parts.pop("props"), parts.pop("lights"), light_detail=0.6, faint_light={"color": "#a9b0bf", "energy": 0.2}, **parts)
views(shots, "moby_")

path = R / "data/views.json"
text = path.read_text()
if f'"name": "{FLOOR}"' not in text: # For scripts/bench
    route = [[0, 12.07, 2.6, 180], [-8.2, 12.07, 2.8, 200], [-8.2, 12.07, 7.0, 270], [-1.5, 12.07, 12.4, 90], [-14.5, 12.07, 9.4, 270], [0, 16.27, 2.6, 180], [15, 16.27, -6, 20],
             [0, 7.67, 2.6, 180], [15.5, 7.67, 9, 60], [-16, 7.67, 7.5, 160], [0, 7.67, -10, 90], [0, 1.67, 2.6, 180], [-14, 1.67, -1, 0], [0, 1.67, -10, 90]]
    text = text.replace('"routes": [\n', '"routes": [\n    ' + json.dumps({"name": FLOOR, "level": 53, "seconds": 28, "path": route}) + ",\n", 1)
    path.write_text(text)
