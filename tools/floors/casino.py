#!/usr/bin/env python3
"""Lays out the Desert Comet on levels 61 to 64: the shell, and what each part of the casino puts in it.

  tools/floors/casino.py && scripts/generate --floor=casino

This file holds the walls, stairs, wells and general lights. Each casino_<area>.py beside it has
  PROPS   the props it makes, written to data/props/casino_<area>.json
  place() what it puts on the floor: {"props": [...], "lights": [...], "walls": [...]}, any of them
  VIEWS   fixed views for scripts/shots
Edit those, not the JSON. The rules for each area are in docs/casino.md.
"""
import importlib
from pathlib import Path

from casino_kit import *

FLOOR = "casino"
HERE = Path(__file__).resolve().parent
TOP = 5.2 # Nothing is above the top storey, so its ceiling is higher.
STOPS = ["The Desert Comet", "The Mezzanine", "The Perihelion Room", "Oasis Deck"]
WELLS = { # Rectangle, from, to
    "comet_well": ([-5.5, 4.4, 5.5, 12.6], 0, 1),
    "stair_well": ([8.15, -4.9, 10.05, 1.3], 0, 3),
    "show_well": ([-19.85, -14.85, -8.1, 4.0], 2, 3),
    "pool_well": ([11.5, 0.0, 18.0, 10.0], 2, 3),
}
WAY = 6.6 # Metres along the north rooms' side walls: z = -8.4.


def storey(n):
    """The rooms and walls of one storey."""
    tall = TOP if n == 3 else 3.75
    full = TOP if n == 3 else 4.0 # Outside walls beside a well close the gap between storeys.
    name = lambda id: f"l{61 + n}_{id}"
    room_ = lambda id, rect, floor, ceiling=CEILING: {**room(name(id), rect, floor, ceiling), "height": tall}
    wall_ = lambda id, a, c, mat=PAPER, openings=None, height=tall, **k: wall(name(id), a, c, mat, openings, height=height, **k)
    west, east = [-20, -15, -8, 15], [8, -5, 20, 15]
    rooms = {
        0: [room_("slots", west, CARPET), room_("arrival", [-8, 1.3, 8, 15], TERRAZZO), room_("pit", east, CARPET_TEAL),
            room_("cage", [-8, -15, 8, -5], TERRAZZO), room_("lounge", [8, -15, 20, -5], CARPET_TEAL)],
        1: [room_("keno", west, CARPET_TEAL), room_("gallery", [-8, 1.3, 8, 15], CARPET), room_("poker", east, CARPET),
            room_("eye", [-8, -15, 8, -5], "basement_concrete"), room_("buffet", [8, -15, 20, -5], TERRAZZO)],
        2: [room_("show", west, CARPET), room_("foyer", [-8, 1.3, 8, 5.5], CARPET), room_("suite", [-8, 5.5, 8, 15], "pent_cream", "plaster"),
            room_("porthole", east, CARPET_TEAL), room_("backstage", [-8, -15, 8, -5], "wood"), room_("chapel", [8, -15, 20, -5], CARPET)],
        3: [room_("balcony", west, CARPET), room_("deck", [-8, 1.3, 8, 15], TERRAZZO), room_("pool", east, TERRAZZO),
            room_("boneyard", [-8, -15, 8, -5], "suburb_concrete"), room_("signs", [8, -15, 20, -5], "suburb_concrete")],
    }[n]
    side = "metal_dark" if n == 3 else PAPER
    south = [wall_("facade_south", [-20, 15], [20, 15], side, thickness=0.3, height=full)] if n != 2 else [
        # The suite has the only windows in the place.
        wall_("facade_southwest", [-20, 15], [-8, 15], side, thickness=0.3, height=full), wall_("facade_southeast", [8, 15], [20, 15], side, thickness=0.3, height=full),
        wall_("facade_south", [-8, 15], [8, 15], "metal_dark", windows=(2.6, 0.4, 0.4, 2.9), thickness=0.3, height=full)]
    way = lambda: [gap("way", WAY, 2.0, 2.5)]
    walls = [
        wall_("facade_west", [-20, -15], [-20, 15], side, thickness=0.3, height=full), wall_("facade_east", [20, -15], [20, 15], side, thickness=0.3, height=full),
        wall_("facade_north", [-20, -15], [20, -15], side, thickness=0.3, height=full), *south,
        wall_("core_south", [-8, 1.3], [8, 1.3], WALNUT, [gap("elevator", 8, 1.2, 2.2)]), wall_("core_west", [-8, -5], [-8, 1.3], height=full),
        wall_("core_east", [8, -5], [8, 1.3], height=full), wall_("core_north", [-8, -5], [8, -5]),
        # Level 64's west side is the showroom's upper half, so there is no way through there.
        wall_("north_west", [-8, -15], [-8, -5], PAPER, way() if n < 3 else None, height=full), wall_("north_east", [8, -15], [8, -5], PAPER, way()),
    ]
    if n == 2:
        walls += [wall_("show_side", [-8, 1.3], [-8, 15], PAPER, [gap("way", 2.1, 1.8, 2.5)]), wall_("porthole_side", [8, 1.3], [8, 15], PAPER, [gap("way", 2.1, 1.8, 2.5)]),
                  wall_("suite_front", [-8, 5.5], [8, 5.5], PAPER, [door("way", 8, 1.2, 2.2)])]
    if n == 3:
        walls.append(wall_("balcony_side", [-8, 1.3], [-8, 15], "metal_dark", [door("way", 7.7, 1.2, 2.2)]))
    # Edges
    w, t = WELLS["comet_well"][0], WELLS["stair_well"][0]
    rails = []
    if n == 1:
        a, b_, c, d = w[0] - 0.05, w[1] - 0.05, w[2] + 0.05, w[3] + 0.05
        rails += [rail(name("well_north"), [a, b_], [c, b_], BRASS), rail(name("well_south"), [a, d], [c, d], BRASS), rail(name("well_west"), [a, b_], [a, d], BRASS), rail(name("well_east"), [c, b_], [c, d], BRASS)]
    if n:
        rails.append(rail(name("stair_edge"), [t[2] + 0.05, t[1]], [t[2] + 0.05, t[3]], BRASS))
    if n == 3:
        rails += [rail(name("stair_end"), [t[0], t[3] + 0.05], [t[2] + 0.05, t[3] + 0.05], BRASS), rail(name("balcony_front"), [-19.85, 4.05], [-8.095, 4.05], BRASS)]
    flights = [] if n == 3 else [stairs(name("stairs"), 9.1, t[3] + 0.003, 0, 1.7, 4.0, 6.2, TERRAZZO, rail=BRASS)]
    y = tall - 0.3
    lights = [
        Lt(name("arrival"), -3.2, 2.7, y, (0.2, 0.2), 1.1, 6, WARM, panel=False, rep=(2, 1, 6.4, 0)),
        Lt(name("stairhead"), 9.8, -6.6, y, (0.2, 0.2), 0.9, 5.5, WARM, panel=False),
        Lt(name("stairfoot"), 9.4, 2.8, y, (0.2, 0.2), 0.8, 5.5, WARM, panel=False),
    ]
    return {"rooms": on(n, *rooms), "walls": on(n, *walls), "rails": on(n, *rails), "stairs": on(n, *flights), "lights": on(n, *lights)}


def shell_props():
    """What belongs to no area: the way in, and the comet that hangs in the well."""
    props = [P("comet", "casino_comet", 0, 8.5, 0, 0)]
    props.append(sign("arrival_sign", 0, 1.42, 0, 2.42, "THE DESERT COMET", 4.2, 0.95, small="OPEN ALL NIGHT", chase=3.0))
    for n, (text, small) in enumerate((("MEZZANINE", "POKER   KENO   RACES   BUFFET"), ("THE PERIHELION ROOM", "SHOWROOM   PORTHOLE BAR   CHAPEL"), ("OASIS DECK", "POOL   STARS   SIGN YARD")), 1):
        props.append(sign(f"arrival_sign_{n}", 0, 1.42, 0, 2.5, text, 3.4, 0.72, n, small=small))
    return props


SHELL = {
    "casino_sign": prop([], script="casino/casino_sign"),
    "casino_comet": prop([], script="casino/casino_comet"),
}

# --- Putting it together

if __name__ == "__main__":
    parts = {key: [] for key in ("rooms", "walls", "props", "lights", "rails", "stairs")}
    for n in range(4):
        for key, items in storey(n).items():
            parts[key] += items
    parts["props"] += shell_props()
    kits, shots = {"shell": SHELL}, [
        {"name": f"casino_{61 + n}_{id}", "level": 61 + n, "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch}
        for n in range(4) for id, x, z, yaw, pitch in (("arrival", 0, 2.0, 180, 4), ("west", -9.2, 13.5, 30, 2), ("east", 11, 14, -30, 2), ("stairs", 10.8, -5.8, 170, -8))]
    for path in sorted(HERE.glob("casino_*.py")):
        area = path.stem.removeprefix("casino_")
        if area == "kit":
            continue
        module = importlib.import_module(path.stem)
        kits[area] = module.PROPS
        for key, items in module.place().items():
            for item in items:
                assert item["id"].startswith(area), f"{path.name}: {item['id']} must start with {area}"
            parts.setdefault(key, []).extend(items)
        shots += [{**v, "name": f"casino_{area}_{v['name']}"} for v in getattr(module, "VIEWS", [])]
    for area, props in kits.items():
        wprops(f"casino_{area}", props, apart=True)
    for n, name in enumerate(STOPS):
        stop(61 + n, name, FLOOR, n)
    wfloor(FLOOR, 3.75, parts.pop("rooms"), parts.pop("walls"), parts.pop("props"), parts.pop("lights"),
           light_detail=0.6, wells=[well(id, r, a, c, BRASS) for id, (r, a, c) in WELLS.items()], **parts)
    views(shots, "casino_")
