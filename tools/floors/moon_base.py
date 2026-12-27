#!/usr/bin/env python3
"""Lays out the moon base on level 69: the shell, and what each area puts in and around it.

  tools/floors/moon_base.py && scripts/generate --floor=moon_base

This file holds the rooms, walls and general lights. Each moon_<area>.py beside it has
  PROPS   the props it makes, written to data/props/moon_<area>.json
  place() what it puts on the floor: {"props": [...], "lights": [...], "walls": [...]}
  VIEWS   fixed views for scripts/shots: name, at, yaw, pitch and anything else
Edit those, not the JSON. The plan and the rules are in docs/moon_base.md. The land outside is made
by tools/moon/terrain.py.
"""
import importlib
from pathlib import Path

from moon_kit import *

FLOOR = "moon_base"
HERE = Path(__file__).resolve().parent

rooms = [
    room("suit_room", [-6, 1.3, 6, 7], DECK, CEILING), room("airlock", [-1.7, 7, 1.7, 10.5], GRATING, CEILING, 2.6),
    room("west_tube", [-6, -4, -4, 1.3], RUBBER_FLOOR, CEILING), room("east_tube", [4, -4, 6, 1.3], RUBBER_FLOOR, CEILING),
    room("laboratory", [-6, -12, 6, -4], TILE, CEILING),
    room("galley", [-18, -1, -6, 7], TILE, CEILING), room("bunks", [-18, -11, -6, -1], CORK, CEILING),
    room("control", [6, -1, 18, 7], CARPET, CEILING), room("works", [6, -11, 12, -1], DECK, CEILING),
    room("observatory", [12, -11, 18, -1], RUBBER_FLOOR, CEILING),
]


def out(id, a, c, openings=None): return wall(id, a, c, WALL, openings, thickness=0.3)


walls = [
    wall("core_south", [-6, 1.3], [6, 1.3], WALL, [hatch("suit_to_west", 1.0), gap("elevator", 6, 1.2, 2.2), hatch("suit_to_east", 11.0)]),
    wall("core_west", [-4, -4], [-4, 1.3], WALL), wall("core_east", [4, -4], [4, 1.3], WALL),
    wall("lab_south", [-6, -4], [6, -4], WALL, [hatch("west_to_lab", 1.0), hatch("east_to_lab", 11.0)]),
    wall("galley_east", [-6, -1], [-6, 7], WALL, [hatch("tube_to_galley", 1.1)]), wall("bunks_east", [-6, -12], [-6, -1], WALL, [door("tube_to_bunks", 9.6)]),
    wall("galley_bunks", [-18, -1], [-6, -1], WALL, [door("galley_to_bunks", 6)]),
    wall("control_west", [6, -1], [6, 7], WALL, [hatch("tube_to_control", 1.1)]), wall("works_west", [6, -12], [6, -1], WALL, [door("tube_to_works", 9.6)]),
    wall("control_north", [6, -1], [18, -1], WALL, [door("control_to_works", 3), hatch("control_to_observatory", 9)]),
    wall("works_east", [12, -11], [12, -1], WALL, [door("works_to_observatory", 5)]),
    out("airlock_west", [-1.7, 7], [-1.7, 10.5]), out("airlock_east", [1.7, 7], [1.7, 10.5]),
    out("airlock_south", [-1.7, 10.5], [1.7, 10.5], [gap("outer_hatch", 1.7, 1.2, 2.2)]),
    out("suit_south", [-6, 7], [6, 7], [port("suit_port_west", 2.2, 1.5, 0.9, 1.05), gap("inner_hatch", 6, 1.2, 2.2), port("suit_port_east", 9.8, 1.5, 0.9, 1.05)]),
    out("galley_south", [-18, 7], [-6, 7], [port("galley_port_1", 3, 1.9, 1.0, 0.95), port("galley_port_2", 8, 1.9, 1.0, 0.95)]),
    out("galley_west", [-18, -1], [-18, 7], [port("galley_port_west", 4)]),
    out("bunks_west", [-18, -11], [-18, -1], [port("bunks_port_1", 2.5), port("bunks_port_2", 7.5)]), out("bunks_north", [-18, -11], [-6, -11]),
    out("lab_north", [-6, -12], [6, -12], [port("lab_port_1", 3), port("lab_port_2", 6), port("lab_port_3", 9)]),
    out("works_north", [6, -11], [12, -11], [port("works_port", 3)]),
    out("observatory_north", [12, -11], [18, -11], [port("observatory_port_north", 3, 1.6, 0.9, 1.05)]), out("observatory_east", [18, -11], [18, -1], [port("observatory_port_east", 5, 1.6, 0.9, 1.05)]),
    out("control_east", [18, -1], [18, 7], [port("control_port_east", 4)]), out("control_south", [6, 7], [18, 7], [port("control_port_1", 3, 1.9, 1.0, 0.95), port("control_port_2", 9, 1.9, 1.0, 0.95)]),
]


def panel(id, x, z, e=0.8, rep=None, size=(1.2, 0.3)): return Lt(id, x, z, H, size, e, 6.5, TUBE, rep=rep)


lights = [
    panel("suit_light", -3.5, 4.2, rep=(3, 1, 3.5, 0)), Lt("airlock_light", 0, 8.7, 2.6, (0.6, 0.3), 0.8, 4.5, TUBE), panel("west_tube_light", -5, -1.2, 0.55, size=(0.3, 0.9)), panel("east_tube_light", 5, -1.2, 0.55, size=(0.3, 0.9)),
    panel("lab_light", -3, -8, rep=(3, 1, 3, 0)),
]
MODELS = "res://art/models/moon_shell/" # From tools/moon/models/shell.py, which reads the rooms and openings
LAMPS = {(1.2, 0.3): "long", (0.9, 0.3): "tube", (0.6, 0.3): "middle", (0.3, 0.3): "square"}
SHELL = {
    "moon_shell_ground": prop([], script="moon/ground"), "moon_shell_airlock": prop([], script="moon/airlock"), "moon_shell_doors": prop([], script="moon/shell_doors"),
    **{f"moon_shell_trim_{r['id']}": prop([], models=[{"scene": f"{MODELS}{r['id']}.glb", "at": [0, 0, 0]}]) for r in rooms if r["id"] != "airlock"},
    **{f"moon_shell_lamp_{name}": prop([], models=[{"scene": MODELS + "lamps.glb", "at": [0, 0, 0], "only": [name]}]) for name in LAMPS.values()},
}
props = [P("ground", "moon_shell_ground", 0, 0), P("airlock", "moon_shell_airlock", 0, 8.75), P("doors", "moon_shell_doors", 0, 0)]
props += [P(f"trim_{r['id']}", f"moon_shell_trim_{r['id']}", 0, 0) for r in rooms if r["id"] != "airlock"]


def housings(lights):
    """A housing round every light panel in a ceiling, whichever area it belongs to."""
    out = []
    for light in lights:
        w, d = light["size"]
        name = LAMPS.get((max(w, d), min(w, d)))
        if light.get("panel", True) and light["y"] in (H, 2.6) and name:
            again = light.get("repeat")
            out.append(P("housing_" + light["id"], "moon_shell_lamp_" + name, *light["at"], 90 if d > w else 0, y=light["y"], rep=again and (*again["count"], *again["step"])))
    return out


parts = {"rooms": rooms, "walls": walls, "props": props, "lights": lights}
kits = {"shell": SHELL}
shots = [{"name": f"moon_shell_{id}", "level": LEVEL, "at": at, "yaw": yaw, "pitch": pitch} for id, at, yaw, pitch in (
    ("arrival", [0, 1.67, 1.9], 180, 0), ("outside", [0, 1.17, 14], 180, 4), ("back", [-12, 1.17, 30], -25, 0), ("tube", [-5, 1.67, 1.0], 0, -4), ("tube_east", [5, 1.67, -3.7], 180, 2), ("door", [-4.45, 1.6, -2.4], 90, -8), ("lock", [0.2, 1.67, 9.6], 25, 4), ("port", [-9.2, 1.6, 5.6], 160, -6),
    ("above", [-60, 30, 60], -45, -20),
    ("sun", [0, 1.17, 16], 100, 4), ("hill", [34, 14.7, 118], 180, 6))]
for path in sorted(HERE.glob("moon_*.py")):
    area = path.stem.removeprefix("moon_")
    if area in ("kit", "base"):
        continue
    module = importlib.import_module(path.stem)
    kits[area] = module.PROPS
    for kind in module.PROPS:
        assert kind.startswith(f"moon_{area}_"), f"{path.name}: prop {kind} must start with moon_{area}_"
    for key, items in module.place().items():
        for item in items:
            assert item["id"].startswith(area), f"{path.name}: {item['id']} must start with {area}"
        parts.setdefault(key, []).extend(items)
    shots += [{"level": LEVEL, **v, "name": f"moon_{area}_{v['name']}"} for v in getattr(module, "VIEWS", [])]
parts["props"] += housings(parts["lights"])
for area, kinds in kits.items():
    if kinds:
        wprops(f"moon_{area}", kinds, apart=True)
wfloor(FLOOR, H, parts.pop("rooms"), parts.pop("walls"), parts.pop("props"), parts.pop("lights"), **parts)
stop(LEVEL, "Stillwater Station, 1969", FLOOR)
views(sorted(shots, key=lambda v: "use" in v), "moon_") # Stations left in use would spoil later pictures.

path = R / "data/views.json"
text = path.read_text()
if f'"name": "{FLOOR}"' not in text: # For scripts/bench
    route = [[0, 1.67, 2, 180], [-5, 1.67, 4, 90], [-12, 1.67, 3, 60], [-12, 1.67, -6, 0], [0, 1.67, -8, 0], [9, 1.67, -6, 270], [15, 1.67, -6, 200], [12, 1.67, 4, 180], [0, 1.17, 14, 180], [-30, 1.2, 30, 60], [34, 14.7, 118, 180], [-118, -2.9, -60, 0]]
    text = text.replace('"routes": [\n', '"routes": [\n    ' + json.dumps({"name": FLOOR, "level": LEVEL, "seconds": 24, "path": route}) + ",\n", 1)
    path.write_text(text)
