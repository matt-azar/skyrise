#!/usr/bin/env python3
"""Lays out Cloud Pier on levels 35 to 38: the shell, and what each part of the park puts in it.

  tools/floors/amusement_park.py && scripts/generate --floor=amusement_park

This file holds the walls, stairs, wells and general lights. Each pier_<area>.py beside it has
  PROPS   the props it makes, written to data/props/pier_<area>.json
  place() what it puts on the floor: {"props": [...], "lights": [...], "walls": [...]}, any of them
  VIEWS   fixed views for scripts/shots
Edit those, not the JSON. The rules for each area are in docs/amusement_park.md.
"""
import importlib
from pathlib import Path

from pier_kit import *
from made_things import bent

FLOOR = "amusement_park"
HERE = Path(__file__).resolve().parent
RAIL = "pier_iron_cream"
TOP = 5.2 # Nothing is above the top storey, so its ceiling is higher.
GLASS = (2.6, 0.4, 0.4, 2.9)

WELLS = {
    "coaster_well": [-19.85, -14.85, -10.4, 14.85],
    "carousel_well": [-5.6, 3.9, 5.6, 13.1],
    "wheel_well": [15.0, -1.2, 19.85, 13.2],
    "slide_well": [9.5, -14.4, 15.9, -8.0],
    "stair_well": [8.15, -4.9, 10.05, 1.3],
}
NORTH = ["moon", "bumpers", "fun_house", "tea_garden"] # The room behind the elevator on each storey.
BACK = ["lost_children", "workshop", "office", "overlook"] # The room in the northeast corner.


def storey(n):
    """The rooms and walls of one storey. The same plan repeats, so the wells line up."""
    tall = TOP if n == 3 else 3.75
    full = TOP if n == 3 else 4.0 # Outside walls beside a well close the gap between storeys.
    name = lambda id: f"l{35 + n}_{id}"
    room_ = lambda id, rect: {**room(name(id), rect, "pier_boards", "pier_sky"), "height": tall}
    wall_ = lambda id, *a, **k: {**wall(name(id), *a, **k), "height": k.get("height", tall)}
    dark = n in (0, 2)
    rooms = [
        room_("west", [-20, -15, -8, 15]), room_("middle", [-8, 1.3, 8, 15]), room_("east", [8, -5, 20, 15]),
        room_("slide", [8, -15, 16.2, -5]), room_(NORTH[n], [-8, -15, 8, -5]), room_(BACK[n], [16.2, -15, 20, -5]),
    ]
    if dark:
        rooms[4]["floor"] = "pier_boards_dark"
    core_ = "pier_wall_cream" if n % 2 == 0 else "pier_wall_teal"
    ways = lambda: [gap("way", 6.6, 2.6 if n != 2 else 1.6, 2.7)]
    walls = [
        wall_("facade_west", [-20, -15], [-20, 15], "metal_dark", windows=GLASS, thickness=0.3, height=full),
        wall_("facade_east", [20, -15], [20, 15], "metal_dark", windows=GLASS, thickness=0.3, height=full),
        wall_("facade_south", [-20, 15], [20, 15], "metal_dark", windows=GLASS, thickness=0.3, height=full),
        wall_("facade_northwest", [-20, -15], [-8, -15], "metal_dark", windows=GLASS, thickness=0.3, height=full),
        wall_("facade_north", [-8, -15], [8, -15], "pier_wall_navy", thickness=0.3) if dark else
        wall_("facade_north", [-8, -15], [8, -15], "metal_dark", windows=GLASS, thickness=0.3),
        wall_("facade_northeast", [8, -15], [20, -15], "metal_dark", windows=GLASS, thickness=0.3, height=full),
        wall_("core_south", [-8, 1.3], [8, 1.3], core_, [gap("elevator", 8, 1.2, 2.2)]),
        wall_("core_west", [-8, -5], [-8, 1.3], core_), wall_("core_east", [8, -5], [8, 1.3], core_, height=full),
        wall_("core_north", [-8, -5], [8, -5], core_),
        wall_("north_west", [-8, -15], [-8, -5], core_, ways()), wall_("north_east", [8, -15], [8, -5], core_, ways()),
    ]
    if n < 3:
        walls += [wall_("back_front", [16.2, -15], [16.2, -5], core_, [door("way", 8.6)]), wall_("back_south", [16.2, -5], [20, -5], core_)]
    # Edges
    c, m, w, h, t = WELLS.values()
    rails = [] if n == 0 else [
        rail(name("coaster_edge"), [c[2] + 0.05, c[1]], [c[2] + 0.05, c[3]], RAIL),
        *[rail(name(id), a, z, RAIL) for id, r in (("carousel", m), ("slide_edge", h)) for id, a, z in (
            (id + "_north", [r[0] - 0.05, r[1] - 0.05], [r[2] + 0.05, r[1] - 0.05]), (id + "_south", [r[0] - 0.05, r[3] + 0.05], [r[2] + 0.05, r[3] + 0.05]),
            (id + "_west", [r[0] - 0.05, r[1] - 0.05], [r[0] - 0.05, r[3] + 0.05]), (id + "_east", [r[2] + 0.05, r[1] - 0.05], [r[2] + 0.05, r[3] + 0.05]))],
        rail(name("wheel_west"), [w[0] - 0.05, w[1] - 0.05], [w[0] - 0.05, w[3] + 0.05], RAIL),
        rail(name("wheel_north"), [w[0] - 0.05, w[1] - 0.05], [w[2], w[1] - 0.05], RAIL), rail(name("wheel_south"), [w[0] - 0.05, w[3] + 0.05], [w[2], w[3] + 0.05], RAIL),
        rail(name("stair_edge"), [t[2] + 0.05, t[1]], [t[2] + 0.05, t[3]], RAIL),
        *([rail(name("stair_end"), [t[0], t[3] + 0.05], [t[2] + 0.05, t[3] + 0.05], RAIL)] if n == 3 else []),
    ]
    flights = [] if n == 3 else [stairs(name("stairs"), 9.1, t[3], 0, 1.7, 4.0, 6.2, "pier_boards", rail=RAIL)]
    y = tall - 0.35
    lights = [
        Lt(name("arrival"), -3.2, 2.7, y, (0.2, 0.2), 1.1, 6, WARM, panel=False, rep=(2, 1, 6.4, 0)),
        Lt(name("walk_west"), -8.6, -3.5, y, (0.2, 0.2), 0.9, 6, WARM, panel=False, rep=(1, 3, 0, 6.6)),
        Lt(name("walk_east"), 11.8, 3.6, y, (0.2, 0.2), 1.0, 6.5, WARM, panel=False, rep=(1, 2, 0, 6.2)),
        Lt(name("walk_north"), 12.4, -6.4, y, (0.2, 0.2), 0.9, 6, WARM, panel=False),
        Lt(name("walk_south"), 0, 14, y, (0.2, 0.2), 0.8, 5.5, WARM, panel=False),
        Lt(name("back"), 18.1, -10, y, (0.2, 0.2), 0.8, 6, WARM, panel=False),
    ]
    return {"rooms": on(n, *rooms), "walls": on(n, *walls), "rails": on(n, *rails), "stairs": on(n, *flights), "lights": on(n, *lights)}


def shell_props():
    """The way in, which belongs to no area."""
    props = [sign("arrival_sign", 0, 1.42, 0, 2.45, "CLOUD PIER", 3.6, 0.95, small="AMUSEMENTS THIRTY-FIVE FLOORS ABOVE THE SEA", chase=3.0)]
    for n, name in enumerate(("", "THE MIDWAY", "TOPSY-TURVY DECK", "STARLIGHT DECK")):
        if n:
            props.append(sign(f"deck_sign_{n}", 0, 1.42, 0, 2.6, name, 2.8, 0.6, n))
        props += on(n, P(f"sconces_{n}", "pier_lantern", -2.6, 1.42, 0, 1.7, rep=(2, 1, 5.2, 0)))
    return props


SHELL = {
    "pier_sign": prop([], script="pier/pier_sign"),
    "pier_string": prop([], script="pier/pier_string"),
    # A ship's lantern on a bracket, for walls.
    "pier_lantern": prop([b(0.12, 0.3, 0.02, 0, 0, 0.01, GOLD, r=0.008), tube(bent([[0, 0.235, 0.02], [0, 0.285, 0.05], [0, 0.318, 0.1], [0, 0.31, 0.15], [0, 0.285, 0.16]]), 0.009, GOLD, sides=8),
                          lathe([[0.03, 0.0], [0.055, 0.008], [0.066, 0.016], [0.066, 0.026], [0.058, 0.032], [0, 0.032]], 0, 0.05, 0.16, GOLD, sides=24), cyl(0.1, 0.15, 0, 0.08, 0.16, "#ffcf8e g1.8"),
                          *[tube([[math.sin(a) * 0.055, 0.075, 0.16 + math.cos(a) * 0.055], [math.sin(a) * 0.055, 0.236, 0.16 + math.cos(a) * 0.055]], 0.0035, GOLD, sides=6) for a in (0.785, 2.356, 3.927, 5.498)],
                          lathe([[0.056, 0.006], [0.072, 0], [0.076, 0.004], [0.07, 0.018], [0.052, 0.036], [0.028, 0.048], [0.014, 0.054], [0.012, 0.064], [0, 0.066]], 0, 0.228, 0.16, GOLD, sides=24)], merge=True),
}

# --- Putting it together

parts = {key: [] for key in ("rooms", "walls", "props", "lights", "rails", "stairs")}
for n in range(4):
    for key, items in storey(n).items():
        parts[key] += items
parts["props"] += shell_props()
kits, shots = {"shell": SHELL}, [
    {"name": f"pier_{35 + n}_{id}", "level": 35 + n, "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch}
    for n in range(4) for id, x, z, yaw, pitch in (("arrival", 0, 2.0, 180, 4), ("west", -9.2, 13.5, 30, 2), ("east", 13.6, 14, -20, 2), ("north", 12.6, -5.6, 10, 2))]
for path in sorted(HERE.glob("pier_*.py")):
    area = path.stem.removeprefix("pier_")
    if area == "kit":
        continue
    module = importlib.import_module(path.stem)
    kits[area] = module.PROPS
    for key, items in module.place().items():
        for item in items:
            assert item["id"].startswith(area), f"{path.name}: {item['id']} must start with {area}"
        parts.setdefault(key, []).extend(items)
    shots += [{**v, "name": f"pier_{area}_{v['name']}"} for v in getattr(module, "VIEWS", [])]
for area, props in kits.items():
    wprops(f"pier_{area}", props, apart=True)
for n, name in enumerate(("Cloud Pier", "The Midway", "Topsy-Turvy Deck", "Starlight Deck")):
    stop(35 + n, name, FLOOR, n)
wfloor(FLOOR, 3.75, parts.pop("rooms"), parts.pop("walls"), parts.pop("props"), parts.pop("lights"), wells=[well(id, r, 0, 3, RAIL) for id, r in WELLS.items()], faint_light={"color": "#a9b0bf", "energy": 0.15}, **parts)
views(shots, "pier_")
