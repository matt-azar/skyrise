#!/usr/bin/env python3
"""Lays out the Julius Caesar floor on levels 31 to 34: the shell, and what each part puts in it.

  tools/floors/julius_caesar.py && scripts/generate --floor=julius_caesar

This file holds the outside walls, the walls between areas, the stairs and the wells. Each
rome_<area>.py beside it has
  PROPS   the props it makes, written to data/props/rome_<area>.json
  place() what it puts on the floor: {"rooms": [...], "walls": [...], "props": [...], "lights": [...]}, any of them
  VIEWS   fixed views for scripts/shots
An area that gives rooms for a storey replaces the bare one listed under PLAIN. Edit those files, not
the JSON. The plan and the rules for each area are in docs/julius_caesar.md.
"""
import importlib
from pathlib import Path

from rome_kit import *

FLOOR = "julius_caesar"
HERE = Path(__file__).resolve().parent
NAMES = ("Rome", "The Ides of March", "Philippi", "The Heavens")
TOP = 5.2 # Nothing is above the top storey, so its ceiling is higher.
TALL = 7.75 # The Capitol, which goes up through Philippi's storey.
GLASS = (1.7, 0.9, 0.35, 2.9)
WELLS = {"forum_well": ([-6.2, 4.4, 6.2, 14.84], 0, 1, BLOCKS), "stair_well": ([8.15, -4.9, 10.65, 1.3], 0, 3, BLOCKS)}

# The bare room of each area, on its storey: area, rect, floor, ceiling.
PLAIN = [
    ("forum", 0, [-8, 1.3, 8, 15], PAVING, SKY), ("street", 0, [-20, -15, -8, 15], PAVING, SKY), ("tiber", 0, [-8, -15, 8, -5], PAVING, SKY), ("tiber", 0, [8, -15, 20, 15], PAVING, SKY),
    ("forum", 1, [-8, 1.3, 8, 15], SLABS, SKY), ("brutus", 1, [-20, -15, -8, 15], GRASS, SKY), ("capitol", 1, [-8, -15, 8, -5], SLABS, LIME), ("caesar", 1, [8, -15, 20, 15], MOSAIC, LIME),
    ("camp", 2, [-20, -15, -8, 15], EARTH, SKY), ("field", 2, [-8, 1.3, 8, 15], GRASS, SKY), ("field", 2, [8, -15, 20, 15], GRASS, SKY),
    ("heavens", 3, [-20, -15, -8, 15], TIMBER, TIMBER), ("heavens", 3, [-8, 1.3, 8, 15], TIMBER, TIMBER), ("tiring", 3, [-8, -15, 8, -5], TIMBER, TIMBER), ("tiring", 3, [8, -15, 20, 15], TIMBER, TIMBER),
]
# What faces each room: outside walls as west, northwest, north, northeast, east, southeast, south, southwest, with a * for windows.
FACADES = [
    (OCHRE, LIME, BLOCKS + "*", BLOCKS, BLOCKS + "*", BLOCKS, BLOCKS + "*", RED),
    (LIME + "*", LIME, MARBLE, RED, RED + "*", RED + "*", BLOCKS + "*", LIME),
    (HORIZON,) * 8,
    (TIMBER,) * 6 + (TIMBER + "*", TIMBER),
]
CORE = [BLOCKS, MARBLE, BLOCKS, TIMBER] # Round the elevator.
BETWEEN = [BLOCKS, BLOCKS, BLOCKS, TIMBER] # The walls at x = -8 and x = 8.


def way(id, at, w=2.2, h=2.9):
    return gap(id, at, w, h)


def shell(n):
    tall = TOP if n == 3 else 3.75
    full = TOP if n == 3 else 4.0 # Walls beside a well close the gap between storeys.
    name = lambda id: f"l{31 + n}_{id}"
    wall_ = lambda id, *a, height=tall, **k: {**wall(name(id), *a, **k), "height": height}

    def outside(id, a, z, which, height=full):
        face = FACADES[n][which]
        return wall_("outside_" + id, a, z, face.rstrip("*"), windows=GLASS if face[-1] == "*" else None, thickness=0.3, height=height)

    walls = [outside("west", [-20, -15], [-20, 15], 0), outside("northwest", [-20, -15], [-8, -15], 1), outside("northeast", [8, -15], [20, -15], 3),
             outside("east", [20, -15], [20, 15], 4), outside("southeast", [8, 15], [20, 15], 5), outside("south", [-8, 15], [8, 15], 6), outside("southwest", [-20, 15], [-8, 15], 7),
             wall_("core_south", [-8, 1.3], [8, 1.3], CORE[n], [gap("elevator", 8, 1.2, 2.2)]), wall_("core_west", [-8, -5], [-8, 1.3], CORE[n]), wall_("core_east", [8, -5], [8, 1.3], CORE[n], height=full)]
    if n != 2: # The Capitol's walls stand in for these on Philippi's storey.
        high = TALL if n == 1 else tall
        walls += [outside("north", [-8, -15], [8, -15], 2, height=high), wall_("core_north", [-8, -5], [8, -5], CORE[n], height=high),
                  wall_("north_west", [-8, -15], [-8, -5], BETWEEN[n], [way("way", 6.6)], height=high), wall_("north_east", [8, -15], [8, -5], BETWEEN[n], [way("way", 6.6)], height=high)]
    ways = lambda: [way("way", 1.7), way("far_way", 10.2)] # At z = 3.0 and z = 11.5.
    if n != 3:
        walls.append(wall_("west", [-8, 1.3], [-8, 15], BETWEEN[n], ways()))
    if n != 2:
        walls.append(wall_("east", [8, 1.3], [8, 15], BETWEEN[n], ways()))
    f, t = WELLS["forum_well"][0], WELLS["stair_well"][0]
    metal = PLANK if n >= 2 else BRONZE
    rails = [] if n == 0 else [rail(name("stair_edge"), [t[2] + 0.05, t[1]], [t[2] + 0.05, t[3]], metal)]
    if n == 3:
        rails.append(rail(name("stair_end"), [t[0], t[3] + 0.05], [t[2] + 0.05, t[3] + 0.05], metal))
    if n == 1:
        rails += [rail(name("forum_north"), [f[0] - 0.05, f[1] - 0.05], [f[2] + 0.05, f[1] - 0.05], metal), rail(name("forum_west"), [f[0] - 0.05, f[1] - 0.05], [f[0] - 0.05, 14.85], metal),
                  rail(name("forum_east"), [f[2] + 0.05, f[1] - 0.05], [f[2] + 0.05, 14.85], metal)]
    flights = [] if n == 3 else [stairs(name("stairs"), 9.4, t[3], 0, 2.3, STOREY, 6.2, BLOCKS if n < 2 else TIMBER, rail=metal)]
    lights = [Lt(name("stair_lamp"), 11.6, -1.8, 2.6, (0.15, 0.15), 0.9, 6, FIRE, panel=False), Lt(name("arrival"), 0, 2.9, 3.2, (0.2, 0.2), 0.7, 6, DUSK if n else FIRE, panel=False)]
    props = [torch(name("stair_torch"), 8.09, 2.0 if n < 3 else 5.0, 90)] + [torch(name(f"arrival_torch_{i}"), x, 1.39, 0) for i, x in enumerate((-1.5, 1.5))]
    lights += [glow(name(f"arrival_fire_{i}"), x, 1.8, e=0.7, r=5) for i, x in enumerate((-1.5, 1.5))]
    if n < 3: # The dusk that falls everywhere out of doors, and through the windows.
        lights += [Lt(name("dusk_west"), -14, -10, 3.4, (0.2, 0.2), 0.8, 10, DUSK, panel=False, rep=(1, 3, 0, 9.5)), Lt(name("dusk_east"), 15.5, -10, 3.4, (0.2, 0.2), 0.8, 10, DUSK, panel=False, rep=(1, 3, 0, 9.5))]
        lights += [Lt(name("dusk_south"), -4, 9.5, 3.4, (0.2, 0.2), 0.8, 9, DUSK, panel=False, rep=(2, 1, 8, 0))] + ([Lt(name("dusk_north"), 0, -10, 3.4, (0.2, 0.2), 0.8, 9, DUSK, panel=False)] if n < 2 else [])
    else:
        lights += [glow(name("work_west"), -14, 0, 3.6, 0.9, 9, rep=(1, 2, 0, 9)), glow(name("work_east"), 15.5, -10, 3.6, 0.9, 9, rep=(1, 3, 0, 9)), glow(name("work_middle"), 0, 9.5, 3.6, 0.9, 9), glow(name("work_north"), 0, -10, 3.6, 0.9, 9)]
    return {"walls": on(n, *walls), "rails": on(n, *rails), "stairs": on(n, *flights), "lights": on(n, *lights), "props": on(n, *props)}


SHELL = {
    "rome_torch": prop([b(0.09, 0.16, 0.025, 0, 0, 0.012, IRON), tube([[0, 0.08, 0.02], [0, 0.05, 0.1], [0, 0.1, 0.13]], 0.012, IRON),
                        lathe([[0.012, 0], [0.02, 0.18], [0.045, 0.3], [0.055, 0.34], [0.04, 0.345], [0, 0.33]], 0, -0.08, 0.13, IRON, sides=10, )], script="rome/rome_torch", merge=True),
    # Set on a table. It can be put out and lit.
    "rome_oil_lamp": prop([lathe([[0, 0], [0.032, 0], [0.036, 0.008], [0.052, 0.022], [0.05, 0.036], [0.02, 0.044], [0, 0.04]], 0, 0, 0, CLAY, sides=16),
                           tube([[0, 0.024, 0.04], [0, 0.026, 0.08], [0, 0.034, 0.094]], 0.012, CLAY), tube([[0, 0.03, -0.048], [0, 0.05, -0.075], [0, 0.028, -0.085], [0, 0.018, -0.05]], 0.005, CLAY)],
                          script="rome/rome_oil_lamp", merge=True),
    # A tall bronze lamp stand with one flame.
    "rome_lamp_stand": prop([*[tube([[0, 0.12, 0], [0.1 * math.cos(a), 0.08, 0.1 * math.sin(a)], [0.17 * math.cos(a), 0, 0.17 * math.sin(a)]], 0.012, BRONZE) for a in (0.5, 2.6, 4.7)],
                             lathe([[0.02, 0], [0.012, 0.05], [0.014, 0.6], [0.02, 0.62], [0.012, 0.65], [0.012, 1.18], [0.03, 1.22], [0.09, 1.25], [0.095, 1.27], [0, 1.255]], 0, 0.1, 0, BRONZE, sides=14),
                             lathe([[0, 0], [0.035, 0], [0.05, 0.02], [0.046, 0.034], [0, 0.036]], 0, 1.355, 0, BRONZE, sides=14), hit(0.22, 1.4, 0.22, 0, 0, 0)], script="rome/rome_lamp_stand", merge=True),
    "rome_letters": prop([], script="raised_letters"),
    "rome_column": prop(column(3.75), merge=True),
    "rome_column_painted": prop(column(3.75, low=1.2), merge=True),
    "rome_column_tall": prop(column(TALL, r=0.34), merge=True),
    "rome_standing": statue("standing"), "rome_orator": statue("orator"), "rome_grieving": statue("grieving"), "rome_seated": statue("seated"),
    # Caesar, with the only face in Rome.
    "rome_caesar_bust": prop([*plinth(0.42, 1.15, 0.42), hit(0.34, 0.6, 0.3, 0, 1.15, 0)], models=[model("marble_bust_01", y=1.15)]),
    "rome_bust": prop([*plinth(0.42, 1.05, 0.42), hit(0.4, 0.6, 0.34, 0, 1.05, 0)], models=[{"scene": "res://art/models/rome_bust/rome_bust.glb", "at": [0, 1.05, 0]}]),
    "rome_bench": prop([s(1.5, 0.09, 0.42, 0, 0.36, 0, CARVED, r=0.02), *[s(0.16, 0.36, 0.36, x, 0, 0, CARVED, r=0.02) for x in (-0.52, 0.52)]], merge=True, seats=[{"at": [x, 0.45, 0], "size": [0.6, 0.1, 0.4]} for x in (-0.38, 0.38)]),
    "rome_stool": prop([s(0.42, 0.045, 0.3, 0, 0.4, 0, WOOD, r=0.012), *[b(0.05, 0.42, 0.05, x, 0, z, WOOD, r=0.01) for x in (-0.16, 0.16) for z in (-0.1, 0.1)], b(0.32, 0.03, 0.03, 0, 0.14, 0, WOOD)], merge=True, seats=[{"at": [0, 0.445, 0], "size": [0.42, 0.1, 0.3]}]),
    "rome_table": prop([s(1.5, 0.06, 0.75, 0, 0.7, 0, WOOD, r=0.012), *[s(0.08, 0.7, 0.6, x, 0, 0, WOOD, r=0.015) for x in (-0.6, 0.6)], b(1.2, 0.09, 0.04, 0, 0.3, 0, WOOD)], merge=True),
    "rome_amphora": prop([lathe([[0, 0], [0.04, 0.01], [0.05, 0.06], [0.16, 0.3], [0.19, 0.5], [0.165, 0.66], [0.07, 0.76], [0.05, 0.8], [0.05, 0.93], [0.075, 0.95], [0.075, 0.99], [0.045, 0.99], [0.045, 0.9], [0, 0.9]], 0, 0, 0, CLAY, sides=20, solid=True),
                          *[tube([[0.05 * i, 0.93, 0], [0.13 * i, 0.93, 0], [0.15 * i, 0.82, 0], [0.13 * i, 0.68, 0]], 0.014, CLAY) for i in (-1, 1)]], merge=True),
    "rome_brazier": prop([lathe([[0, 0.02], [0.2, 0.05], [0.27, 0.14], [0.28, 0.2], [0.26, 0.2], [0.2, 0.1], [0, 0.08]], 0, 0.6, 0, IRON, sides=20), *[tube([[0.24 * math.cos(a), 0.68, 0.24 * math.sin(a)], [0.16 * math.cos(a), 0.35, 0.16 * math.sin(a)], [0.27 * math.cos(a), 0, 0.27 * math.sin(a)]], 0.014, IRON) for a in (0.4, 2.5, 4.6)],
                          sph(0.4, 0.13, 0.4, 0, 0.67, 0, "#ff5a1c g1.6", sides=12), hit(0.5, 0.8, 0.5, 0, 0, 0)], script="rome/rome_brazier", merge=True),
}


def signs():
    """The name of each level over the way out of the elevator, for whoever turns round."""
    return [carve(f"level_name_{n}", 0, 1.41, 0, 2.62, text, 0.24, n, BRONZE, depth=0.02) for n, text in enumerate(("ROMA", "IDVS MARTIAE", "PHILIPPI", "THE HEAVENS"))]


def build():
    parts = {key: [] for key in ("rooms", "walls", "props", "lights", "rails", "stairs")}
    for n in range(4):
        for key, items in shell(n).items():
            parts[key] += items
    parts["props"] += signs()
    kits, shots, furnished = {"shell": SHELL}, [
        {"name": f"rome_{31 + n}_{id}", "level": 31 + n, "at": [-12.6 if n == 0 and id == "west" else x, 1.67, z], "yaw": 5 if n == 0 and id == "west" else yaw, "pitch": pitch}
        for n in range(4) for id, x, z, yaw, pitch in (("arrival", 0, 2.0, 180, 4), ("west", -9.2, 13.5, 30, 2), ("east", 13.6, 14, -20, 2))], set()
    for path in sorted(HERE.glob("rome_*.py")):
        area = path.stem.removeprefix("rome_")
        if area == "kit":
            continue
        module = importlib.import_module(path.stem)
        kits[area] = module.PROPS
        placed = module.place()
        for key, items in placed.items():
            for item in items:
                assert item["id"].startswith(area), f"{path.name}: {item['id']} must start with {area}"
            parts.setdefault(key, []).extend(items)
        furnished |= {(area, room_.get("storey", 0)) for room_ in placed.get("rooms", [])}
        shots += [{**v, "name": f"rome_{area}_{v['name']}"} for v in getattr(module, "VIEWS", [])]
    for i, (area, n, rect, floor, ceiling) in enumerate(PLAIN):
        if (area, n) not in furnished:
            high = TALL if area == "capitol" else TOP if n == 3 else 3.75
            parts["rooms"].insert(0, {**room(f"{area}_{n}_{i}", rect, floor, ceiling, high), **({"storey": n} if n else {})})
    for area, props in kits.items():
        wprops(f"rome_{area}", props)
    for n, name in enumerate(NAMES):
        stop(31 + n, name, FLOOR, n)
    wfloor(FLOOR, 3.75, parts.pop("rooms"), parts.pop("walls"), parts.pop("props"), parts.pop("lights"), wells=[well(id, *w) for id, w in WELLS.items()] + parts.pop("wells", []), light_detail=0.6, **parts)
    views(shots, "rome_")


build()
