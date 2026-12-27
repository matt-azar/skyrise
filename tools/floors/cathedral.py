#!/usr/bin/env python3
"""Lays out the cathedral on levels 75 to 79: the shell, and what each area puts in it.

  python3 tools/floors/cathedral.py && scripts/generate --floor=cathedral

This file holds the walls, stairs, wells, stonework and windows. Each cathedral_<area>.py beside it has
  PROPS   the props it makes, written to data/props/cathedral_<area>.json
  place() what it puts on the floor: {"props": [...], "lights": [...], "walls": [...]}, any of
          the lists in the floor's schema
  VIEWS   fixed views for scripts/shots
  FLOORS  optional: {"<room id>": {"floor": ..., "ceiling": ..., "height": ...}}, changes to rooms below
Edit those, not the JSON. The plan and the rules for each area are in docs/cathedral.md. The stonework's
models come from tools/cathedral/stone.py.
"""
import importlib

from cathedral_kit import *

HERE = Path(__file__).resolve().parent
NAMES = ["Crypt", "Cathedral of Saint Peter", "Organ Loft and Galleries", "Roof Walk and Ringing Room", "Belfry"]
FULL = [LIFT[n + 1] - LIFT[n] for n in range(4)] + [5.4] # From one storey's floor to the next.
VESSEL = WALL_TOP - 0.05 # Walls that go all the way up beside the open nave.
WEST, EAST, NORTH, SOUTH = -20, 20, -15, 15
HALL = -12.3 # The west side of the stair hall. Its east side is the core.
LEVEL = [75 + n for n in range(5)]


def hole(id, at, w, sill, h): return {**gap(id, at, w, h), "sill": sill}
def arched(id, at, window): # The square hole for a window from the kit.
    half, sill, spring, rise = window
    return hole(id, at, half * 2, sill, rn(spring + rise - sill))
def out(id, a, c, mat=ASHLAR, openings=None, windows=None, height=None): return wall(id, a, c, mat, openings, windows, thickness=0.3, height=height)
def way(id, at, w=1.6, h=2.6): return gap(id, at, w, h)
def oak_door(id, at, w=1.0, h=2.2): return {**door(id, at, w, h), "material": OAK_LOOSE}


rooms = on(CRYPT,
    room("crypt_hall", [-8, 1.3, 8, 15], FLAGS, ROUGH), room("founders", [WEST, 1.3, -8, 15], FLAGS, ROUGH), room("spring", [8, 1.3, EAST, 15], FLAGS, ROUGH),
    room("treasury", [8, NORTH, EAST, 1.3], FLAGS, ROUGH), room("ossuary", [-8, NORTH, 8, -5], FLAGS, ROUGH), room("engine_room", [WEST, NORTH, HALL, 1.3], FLAGS, ROUGH), room("stairs_75", [HALL, NORTH, -8, 1.3], FLAGS, ROUGH),
) + on(NAVE,
    room("narthex", [WEST, 1.3, PIERS[0], 15], CHECKER, "none"), room("nave", [PIERS[0], 1.3, CROSS_WEST, 15], CHECKER, "none"), room("choir", [CROSS_WEST, 1.3, EAST, 15], CHECKER, "none"),
    room("transept", [8, NORTH, EAST, 1.3], CHECKER, "none"), room("cloister", [WEST, NORTH, HALL, 1.3], FLAGS, "none"), room("chapter_house", [-8, NORTH, 8, -5], CHECKER, PLASTER), room("stairs_76", [HALL, NORTH, -8, 1.3], FLAGS, PLASTER),
) + on(GALLERIES,
    room("organ_loft", [WEST, NORTH_LINE, PIERS[0], SOUTH_LINE], BOARDS, "none"), room("north_chamber", [WEST, 1.3, PIERS[0], NORTH_LINE], BOARDS, PLASTER), room("south_chamber", [WEST, SOUTH_LINE, PIERS[0], 15], BOARDS, PLASTER),
    room("north_gallery", [PIERS[0], 1.3, 8, NORTH_LINE], FLAGS, PLASTER), room("transept_gallery", [8, NORTH, CROSS_WEST, NORTH_LINE], FLAGS, PLASTER), room("bridge", [CROSS_WEST, NORTH, CROSS_EAST, -13.2], FLAGS, "none"),
    room("glass_loft", [CROSS_EAST, NORTH, EAST, NORTH_LINE], BOARDS, PLASTER, 9.1), room("south_gallery", [PIERS[0], SOUTH_LINE, EAST, 15], FLAGS, PLASTER),
    room("organ_workshop", [WEST, NORTH, HALL, 1.3], BOARDS, PLASTER), room("song_school", [-8, NORTH, 8, -5], BOARDS, PLASTER), room("stairs_77", [HALL, NORTH, -8, 1.3], FLAGS, PLASTER),
) + on(CLERESTORY,
    room("north_passage", [WEST, 1.3, 8, NORTH_LINE], FLAGS, PLASTER), room("transept_passage", [8, NORTH, CROSS_WEST, NORTH_LINE], FLAGS, PLASTER), room("roof_walk", [WEST, SOUTH_LINE, EAST, 15], LEAD, "none"),
    room("ringing_room", [WEST, NORTH, HALL, -5], BOARDS, OAK), room("clock_room", [WEST, -5, HALL, 1.3], BOARDS, OAK), room("library", [-8, NORTH, 8, -5], BOARDS, OAK), room("stairs_78", [HALL, NORTH, -8, 1.3], FLAGS, PLASTER),
) + on(ROOF,
    room("attic", [WEST, 1.3, EAST, SOUTH_LINE], BOARDS, BOARDS), room("transept_attic", [8, NORTH, EAST, 1.3], BOARDS, BOARDS), room("belfry", [WEST, NORTH, HALL, 1.3], BOARDS, BOARDS), room("lodge", [-8, NORTH, 8, -5], BOARDS, BOARDS), room("stairs_79", [HALL, NORTH, -8, 1.3], BOARDS, BOARDS),
)

BAYS = [(rn((a + b) / 2), "380") for a, b in zip(PIERS, PIERS[1:])]
LOFT_BAYS = [-18.325, -14.975]
SOUTH_BAYS = LOFT_BAYS + [x for x, _ in BAYS] + [12.4, 17.65]
CHAPELS = [rn((a + b) / 2) for a, b in zip(TRANSEPT_LINES, TRANSEPT_LINES[1:])]
WALLS = [ROUGH, ASHLAR, ASHLAR, ASHLAR, ASHLAR]


def shell(n):
    """The walls every storey has, and the ways through them."""
    full, mat = FULL[n], WALLS[n]
    name = lambda id: f"{id}_{LEVEL[n]}"
    w = lambda id, a, c, openings=None, **k: wall(name(id), a, c, mat, openings, **{"height": CEILING[n] + 0.02, **k})
    o = lambda id, a, c, openings=None, windows=None, height=full: out(name(id), a, c, mat, openings, windows, height)
    lancets = (0.7, 1.7, 1.1, 2.3) if n in (NAVE, GALLERIES, CLERESTORY) else None
    walls = [w("core_south", [-8, 1.3], [8, 1.3], [gap("elevator", 8, 1.2, 2.2)], height=full), w("core_west", [-8, -5], [-8, 1.3], height=full), w("core_east", [8, -5], [8, 1.3], height=full), w("core_north", [-8, -5], [8, -5]),
             w("north_block_west", [-8, NORTH], [-8, -5], [way("hall_to_north", 5.0) if n in (CRYPT, ROOF) else oak_door("hall_to_north", 5.0, 1.2, 2.3)]), w("north_block_east", [8, NORTH], [8, -5], [way("transept_to_north", 6.0) if n in (CRYPT, ROOF) else oak_door("transept_to_north", 6.0, 1.2, 2.3)], height=full),
             w("hall_south", [HALL, 1.3], [-8, 1.3], [way("to_stairs", 2.12, 3.9, 2.8 if n == CRYPT else 3.4)], height=full),
             o("north_block", [-8, NORTH], [8, NORTH], windows=lancets), o("hall_north", [HALL, NORTH], [-8, NORTH], [hole("hall_window", 2.15, 1.1, 1.1, 2.3)] if n else None)]
    if n != CLERESTORY:
        walls.append(w("hall_west", [HALL, NORTH], [HALL, 1.3], [way("hall_to_west", 5.6)]))
    if n in (CRYPT, ROOF):
        walls += [o("west", [WEST, NORTH], [WEST, 15 if n == CRYPT else SOUTH_LINE], None), o("east", [EAST, NORTH], [EAST, 15 if n == CRYPT else SOUTH_LINE], None), o("northwest", [WEST, NORTH], [HALL, NORTH]), o("northeast", [8, NORTH], [EAST, NORTH])]
    return on(n, *walls)


walls = [q for n in range(5) for q in shell(n)]
walls += on(CRYPT,
    out("south_75", [WEST, 15], [EAST, 15], ROUGH, height=4.0),
    wall("founders_east", [-8, 1.3], [-8, 15], ROUGH, [way("hall_to_founders", 3.6, 2.4, 2.6), way("hall_to_founders_south", 10.4, 2.4, 2.6)]), wall("spring_west", [8, 1.3], [8, 15], ROUGH, [way("hall_to_spring", 3.6, 2.4, 2.6), way("hall_to_spring_south", 10.4, 2.4, 2.6)]),
    wall("engine_south", [WEST, 1.3], [HALL, 1.3], ROUGH, [way("founders_to_engine", 4.6, 1.4, 2.4)]), wall("treasury_south", [8, 1.3], [EAST, 1.3], ROUGH, [way("crypt_steps_foot", 0.72, 1.2, 3.7), way("spring_to_treasury", 7.0, 1.8, 2.6)]),
)
walls += on(NAVE, # Beside the open nave the walls go all the way up.
    out("west_front", [WEST, NORTH_LINE], [WEST, SOUTH_LINE], openings=[hole("rose", MIDDLE - NORTH_LINE, ROSE[1] * 2, rn(ROSE[0] - ROSE[1]), ROSE[1] * 2)], height=VESSEL), out("east_front", [EAST, NORTH_LINE], [EAST, SOUTH_LINE], openings=[arched("east_window", MIDDLE - NORTH_LINE, EAST_WINDOW)], height=VESSEL),
    out("transept_front", [CROSS_WEST, NORTH], [CROSS_EAST, NORTH], openings=[arched("north_window", 2.9, NORTH_WINDOW)], height=VESSEL),
    out("south_76", [WEST, 15], [EAST, 15], openings=[arched(f"aisle_window_{i + 1}", rn(x + 20), AISLE_WINDOW) for i, x in enumerate(SOUTH_BAYS)], height=5.0),
    out("east_chapels", [EAST, NORTH], [EAST, NORTH_LINE], openings=[arched(f"chapel_window_{i + 1}", rn(z + 15), AISLE_WINDOW) for i, z in enumerate(CHAPELS)], height=5.0), out("east_aisle", [EAST, SOUTH_LINE], [EAST, 15], openings=[arched("east_aisle_window", 1.8, AISLE_WINDOW)], height=5.0),
    out("north_strip", [8, NORTH], [CROSS_WEST, NORTH], height=VESSEL), out("north_chapel", [CROSS_EAST, NORTH], [EAST, NORTH], height=5.0),
    out("west_cloister", [WEST, NORTH], [WEST, 1.3], openings=[hole(f"cloister_arch_{i + 1}", rn(2.2 + 3.95 * i), 2.4, 0.9, 2.9) for i in range(4)], height=5.0), out("north_cloister", [WEST, NORTH], [HALL, NORTH], height=5.0),
    out("west_aisle_north", [WEST, 1.3], [WEST, NORTH_LINE], height=5.0), out("west_aisle_south", [WEST, SOUTH_LINE], [WEST, 15], height=5.0),
    wall("cloister_south", [WEST, 1.3], [HALL, 1.3], ASHLAR, [oak_door("aisle_to_cloister", 4.6, 1.3, 2.5)], height=5.0),
)
walls += on(GALLERIES,
    out("south_77", [WEST, 15], [EAST, 15], openings=[arched(f"gallery_window_{i + 1}", rn(x + 20), TRI_WINDOW) for i, x in enumerate(SOUTH_BAYS)], height=4.4),
    out("glass_loft_east", [EAST, NORTH], [EAST, NORTH_LINE], windows=(1.7, 0.75, 0.8, 7.2), height=9.35), out("glass_loft_north", [CROSS_EAST, NORTH], [EAST, NORTH], windows=(1.4, 0.6, 0.8, 7.2), height=9.35),
    out("east_gallery", [EAST, SOUTH_LINE], [EAST, 15], openings=[arched("east_gallery_window", 1.8, TRI_WINDOW)], height=4.4),
    out("west_77", [WEST, NORTH], [WEST, 1.3], windows=(1.0, 1.4, 1.0, 2.3), height=4.4), out("northwest_77", [WEST, NORTH], [HALL, NORTH], windows=(1.0, 1.4, 1.0, 2.3), height=4.4),
    out("west_chamber_north", [WEST, 1.3], [WEST, NORTH_LINE], height=4.4), out("west_chamber_south", [WEST, SOUTH_LINE], [WEST, 15], height=4.4),
    wall("workshop_south", [WEST, 1.3], [HALL, 1.3], ASHLAR, [oak_door("workshop_to_chamber", 4.6)], height=4.4),
    wall("chamber_east_north", [PIERS[0], 1.3], [PIERS[0], NORTH_LINE], OAK, [oak_door("gallery_to_chamber_north", 1.4)]), wall("chamber_east_south", [PIERS[0], SOUTH_LINE], [PIERS[0], 15], OAK, [oak_door("gallery_to_chamber_south", 1.6)]),
)
walls += on(CLERESTORY,
    wall("ringing_east", [HALL, NORTH], [HALL, 1.3], ASHLAR, [oak_door("hall_to_ringing", 5.6, 1.1), oak_door("hall_to_clock", 13.0, 1.0)], height=4.72), wall("ringing_south", [WEST, -5], [HALL, -5], OAK, [oak_door("ringing_to_clock", 6.4)]),
    out("west_78", [WEST, NORTH], [WEST, 1.3], openings=[{**hole(f"tower_window_{i + 1}", at, 1.0, 1.0, 2.6), "kind": "window"} for i, at in enumerate((3.1, 5.7, 8.3, 10.9))], height=5.0), out("northwest_78", [WEST, NORTH], [HALL, NORTH], windows=(1.0, 1.4, 1.0, 2.6), height=5.0), out("west_passage", [WEST, 1.3], [WEST, NORTH_LINE], height=5.0),
    wall("clock_south", [WEST, 1.3], [HALL, 1.3], ASHLAR, [oak_door("passage_to_clock", 4.6)], height=5.0),
)
walls += on(ROOF,
    out("attic_south", [WEST, SOUTH_LINE], [EAST, SOUTH_LINE], height=5.4), wall("belfry_south", [WEST, 1.3], [HALL, 1.3], ASHLAR, [way("attic_to_belfry", 4.6)]), wall("transept_attic_south", [8, 1.3], [EAST, 1.3], ASHLAR, [way("attic_to_transept", 6.0, 5.0, 3.4)]),
)
for q in walls: # Openings that every storey's shell leaves plain.
    if q["id"] in ("west_79", "northwest_79"): # The bells need air.
        q["openings"] = [hole(f"louver_{i + 1}", at, 2.2, 1.2, 3.2) for i, at in enumerate((2.6, 8.15, 13.7) if q["id"] == "west_79" else (2.1, 5.6))]
    if q["id"] in ("east_79", "northeast_79"):
        q["openings"] = [{**hole(f"attic_window_{i + 1}", at, 1.2, 0.9, 2.0), "kind": "window"} for i, at in enumerate((4, 10, 23.15) if q["id"] == "east_79" else (3, 9))]
    if q["id"] == "attic_south":
        q["openings"] = [{**hole(f"attic_light_{i + 1}", rn(x + 20), 0.8, 0.9, 1.5), "kind": "window"} for i, x in enumerate(SOUTH_BAYS[1:-1])]

STAIR = [-10.25, -5.75, -8.12, 1.1]
CRYPT_STEPS = [8.12, -4.6, 9.32, 1.6]
HATCH = [10.6, 13.45, 16.8, 14.84]
wells = [well("stair_well", STAIR, 0, 4, ASHLAR), well("crypt_steps_well", CRYPT_STEPS, 0, 1, ASHLAR), well("hatch_well", HATCH, 2, 3, ASHLAR), well("vault_well_north", [-11.4, 5.5, 9.0, 7.3], 3, 4, OAK), well("vault_well_south", [-11.4, 9.0, 9.0, 10.8], 3, 4, OAK)]
flights = [{**stairs(f"stairs_{LEVEL[n]}", -9.18, 1.1, 0, 2.0, FULL[n], 6.8, CARVED, rail=IRON_MAT), "storey": n} for n in range(4)]
flights += [{**stairs("crypt_steps", 8.72, 1.6, 0, 1.15, 4.0, 6.2, CARVED, rail=IRON_MAT), "storey": CRYPT}, {**stairs("roof_steps", 10.6, 14.15, -90, 1.2, 4.4, 6.2, OAK, rail=IRON_MAT), "storey": GALLERIES}]
rails = [q for n in (1, 2, 3, 4) for q in on(n, rail(f"stair_edge_{LEVEL[n]}", [STAIR[0] - 0.05, STAIR[1]], [STAIR[0] - 0.05, STAIR[3]], IRON_MAT))]
rails += on(ROOF, rail("stair_end", [STAIR[0] - 0.05, STAIR[3] + 0.05], [STAIR[2] + 0.02, STAIR[3] + 0.05], IRON_MAT),
    *[rail(f"vault_edge_{side}_{end}", a, c, OAK) for side, (z1, z2) in (("north", (5.45, 7.35)), ("south", (8.95, 10.85))) for end, a, c in (("a", [-11.45, z1], [9.05, z1]), ("b", [-11.45, z2], [9.05, z2]), ("c", [-11.45, z1], [-11.45, z2]), ("d", [9.05, z1], [9.05, z2]))])
rails += on(NAVE, rail("crypt_edge", [9.36, -4.6], [9.36, 1.6], IRON_MAT), rail("crypt_end", [8.1, 1.65], [9.36, 1.65], IRON_MAT)) + on(GALLERIES, rail("bridge_edge", [CROSS_WEST, -13.2], [CROSS_EAST, -13.2], IRON_MAT))
rails += on(CLERESTORY, rail("hatch_edge", [10.6, 13.4], [16.8, 13.4], IRON_MAT), rail("hatch_end", [10.55, 13.4], [10.55, 14.8], IRON_MAT))


# Stonework

WAYS = {0: "", -1: "left_", 1: "right_"}


def bay(kind, width, way=0):
    """`way` is the side, -1 or 1, on which the gallery can be walked into through the wall."""
    low = [hit(width, 1.15, WALL, 0, GALLERY, 0)] if not way else [hit(width / 2 - 0.13, 1.15, WALL, -way * (width / 4 + 0.065), GALLERY, 0), hit(0.26, 4.6, WALL, 0, GALLERY, 0)]
    boxes = low + [hit(0.34, 4.6, WALL, s * (width / 2 - 0.17), GALLERY, 0) for s in (-1, 1)]
    boxes += [hit(width, WALL_TOP - PASSAGE, WALL, 0, PASSAGE, 0)] if kind == "window" else [hit(width, 1.15, WALL, 0, PASSAGE, 0)] + [hit(0.4, 4.6, WALL, s * (width / 2 - 0.2), PASSAGE, 0) for s in (-1, 1)]
    return prop(boxes, models=[cut(f"bay_{kind}_{WAYS[way]}{round(width * 100)}")] + ([cut("tracery_clere")] if kind == "window" else []))


SHELL = {
    "cathedral_letters": prop([], script="raised_letters"),
    "cathedral_pier": prop([hit(0.76, 2.7, 0.76, 0, 0, 0)], models=[cut("pier")]), "cathedral_great_pier": prop([hit(0.98, 14.0, 0.98, 0, 0, 0)], models=[cut("great_pier")]),
    **{f"cathedral_bay_{kind}_{round(w * 100)}": bay(kind, w) for kind, w in (("gallery", BAY), ("window", BAY), ("gallery", LOFT_BAY), ("window", LOFT_BAY), ("gallery", TRANSEPT_BAY), ("gallery", CHOIR_BAY), ("window", CHOIR_BAY), ("window", CROSS_HALF * 2))},
    **{f"cathedral_bay_{kind}_{WAYS[way]}{round(w * 100)}": bay(kind, w, way) for kind, w, way in (("gallery", LOFT_BAY, 1), ("window", LOFT_BAY, -1), ("gallery", TRANSEPT_BAY, 1), ("gallery", TRANSEPT_BAY, -1))},
    **{f"cathedral_{name}": prop([], models=[cut(name)]) for name in ("bay_shafts", "vault_nave", "vault_loft", "vault_crossing", "vault_choir", "vault_transept", "vault_aisle", "vault_aisle_loft", "vault_porch", "vault_aisle_wide", "vault_aisle_choir", "vault_chapel", "vault_crypt",
        "tracery_aisle", "tracery_tri", "tracery_hall", "tracery_east", "tracery_north", "rose")},
    "cathedral_loft_front": prop([hit(0.3, 1.15, HALF * 2, 0, 0, 0)], models=[cut("loft_front")]),
    "cathedral_crypt_column": prop([hit(0.56, 2.0, 0.56, 0, 0, 0)], models=[cut("crypt_column")]),
    "cathedral_buttress": prop([hit(0.62, 3.4, 0.46, 0, 0, 3.37)], models=[cut("buttress")]), "cathedral_parapet": prop([hit(1.9, 1.2, 0.2, 0, 0, 0)], models=[cut("parapet")]),
    "cathedral_glass": prop([], script="cathedral/glass"),
}


def stonework():
    a = []
    put = lambda id, kind, x, z, yaw=0, y=None, storey=NAVE, **k: a.append({**P(id, f"cathedral_{kind}", x, z, yaw, y, **k), **({"storey": storey} if storey else {})})
    west = [-16.65] + PIERS[:-1]
    for i, x in enumerate(west):
        for side, z in (("north", NORTH_LINE), ("south", SOUTH_LINE)):
            put(f"pier_{side}_{i}", "pier", x, z)
            put(f"shafts_{side}_{i}", "bay_shafts", x, z, 0 if side == "north" else 180)
    for i, (x, z) in enumerate(((CROSS_WEST, NORTH_LINE), (CROSS_EAST, NORTH_LINE), (CROSS_WEST, SOUTH_LINE), (CROSS_EAST, SOUTH_LINE))):
        put(f"great_pier_{i}", "great_pier", x, z)
    for i, x in enumerate(SOUTH_BAYS):
        size = "335" if x in LOFT_BAYS else "580" if x == 12.4 else "470" if x == 17.65 else "380"
        through = x == LOFT_BAYS[1] # From the organ loft into the chambers beside it.
        put(f"bay_south_{i}", f"bay_window_{'left_' if through else ''}{size}", x, SOUTH_LINE, 180)
        if x != 12.4:
            put(f"bay_north_{i}", f"bay_gallery_{'right_' if through else ''}{size}", x, NORTH_LINE)
        vessel = {"335": "vault_loft", "580": "vault_crossing", "470": "vault_choir", "380": "vault_nave"}[size]
        side = {"335": "vault_aisle_loft", "580": "vault_aisle_wide", "470": "vault_aisle_choir", "380": "vault_aisle"}[size]
        put(f"vault_{i}", vessel, x, MIDDLE, 0, VAULT_SPRING)
        put(f"vault_south_{i}", side, x, 13.17, 0, ARCADE_SPRING)
        if x < 9:
            put(f"vault_north_{i}", side, x, 3.13, 0, ARCADE_SPRING)
        if x in LOFT_BAYS:
            put(f"vault_porch_{i}", "vault_porch", x, MIDDLE, 0, ARCADE_SPRING)
    for i, z in enumerate(CHAPELS):
        last = z == CHAPELS[-1] # Where the bridge meets the galleries.
        put(f"bay_west_{i}", f"bay_gallery_{'right_' if last else ''}398", CROSS_WEST, z, 90)
        put(f"bay_east_{i}", f"bay_gallery_{'left_' if last else ''}398", CROSS_EAST, z, -90)
        put(f"vault_transept_{i}", "vault_transept", 12.4, z, 90, VAULT_SPRING)
        put(f"vault_chapel_{i}", "vault_chapel", 17.65, z, 90, ARCADE_SPRING)
        if i:
            for side, x, yaw in (("west", CROSS_WEST, 90), ("east", CROSS_EAST, -90)):
                put(f"pier_{side}_{i}", "pier", x, TRANSEPT_LINES[i])
                put(f"shafts_{side}_{i}", "bay_shafts", x, TRANSEPT_LINES[i], yaw)
    put("loft_front", "loft_front", PIERS[0] + 0.02, MIDDLE, 0, -0.003, GALLERIES)
    # Windows. Each glass is named for the glass area, which paints its picture.
    def window(id, frame, x, z, yaw, w, h, y, storey=NAVE, base=0):
        if frame:
            # 3 mm back, or its edge flickers with the face of the wall
            put(f"frame_{id}", frame, rn(x - 0.003 * math.sin(math.radians(yaw))), rn(z - 0.003 * math.cos(math.radians(yaw))), yaw, base or None, storey)
        put(f"glass_{id}", "glass", x, z, yaw, y, storey, picture=id, width=rn(w), height=rn(h))
    square = lambda q: (q[0] * 2 + 0.06, q[2] + q[3] - q[1] + 0.06, q[1] - 0.03)
    for i, x in enumerate(SOUTH_BAYS):
        window(f"aisle_{i + 1}", "tracery_aisle", x, 15, 180, *square(AISLE_WINDOW))
        window(f"gallery_{i + 1}", "tracery_tri", x, 15, 180, *square(TRI_WINDOW), GALLERIES)
        window(f"high_{i + 1}", None, x, SOUTH_LINE, 180, *square((CLERE_HALF, CLERE_SILL, CLERE_SPRING, CLERE_RISE)))
    for i, z in enumerate(CHAPELS):
        window(f"chapel_{i + 1}", "tracery_aisle", 20, z, -90, *square(AISLE_WINDOW))
    window("east_aisle", "tracery_aisle", 20, 13.2, -90, *square(AISLE_WINDOW))
    window("east_gallery", "tracery_tri", 20, 13.2, -90, *square(TRI_WINDOW), GALLERIES)
    window("east", "tracery_east", 20, MIDDLE, -90, *square(EAST_WINDOW))
    window("north", "tracery_north", 12.4, -15, 0, *square(NORTH_WINDOW))
    for n in (NAVE, GALLERIES, CLERESTORY, ROOF): # The stair hall, one above another. Each shows a gallery window's glass.
        put(f"frame_hall_{LEVEL[n]}", "tracery_hall", HALL + 2.15, -15.003, 0, None, n)
        put(f"glass_hall_{LEVEL[n]}", "glass", HALL + 2.15, -15, 0, 1.08, n, picture="gallery_2", width=1.16, height=2.34)
    put("frame_rose", "rose", -20, MIDDLE, 90, ROSE[0])
    put("glass_rose", "glass", -20, MIDDLE, 90, ROSE[0] - ROSE[1], picture="rose", width=ROSE[1] * 2, height=ROSE[1] * 2)
    # The roof walk: buttresses on the lines of the piers, and the parapet.
    for i, x in enumerate([-19.6, -16.65] + PIERS + [CROSS_EAST, 19.6]):
        put(f"buttress_{i}", "buttress", x, SOUTH_LINE + 0.15, storey=CLERESTORY)
    a.append({**P("parapet_south", "cathedral_parapet", -19.05, 14.9, rep=(21, 1, 1.905, 0)), "storey": CLERESTORY})
    for side, x in (("west", -19.92), ("east", 19.92)):
        put(f"parapet_{side}", "parapet", x, 12.6, 90, storey=CLERESTORY)
        put(f"parapet_{side}_corner", "parapet", x, 14.3, 90, storey=CLERESTORY)
    # The crypt's vaults stand on their own columns.
    for i, x in enumerate((-6, -2, 2, 6)):
        for j, z in enumerate((4.15, 8.15, 12.15)):
            put(f"crypt_vault_{i}_{j}", "vault_crypt", x, z, 0, 2.0, CRYPT)
    for i, x in enumerate((-4, 0, 4)):
        for j, z in enumerate((6.15, 10.15)):
            put(f"crypt_column_{i}_{j}", "crypt_column", x, z, storey=CRYPT)
    return a


lights = []
for n in range(5):
    lights += [glow(f"arrival_{LEVEL[n]}", 0, 2.9, [2.6, 3.4, 3.2, 3.4, 3.6][n], 0.8, 6, storey=n), glow(f"stairs_{LEVEL[n]}", -11.2, -3.0, 2.9, 0.9, 6.5, storey=n)]
lights += [glow(f"day_high_{i}", x, 10.4, 11.8, 1.3, 11, STAINED, NAVE) for i, x in enumerate(SOUTH_BAYS)] # What the windows let in.
lights += [glow(f"day_aisle_{i}", x, 14.2, 3.1, 0.5, 5, STAINED, NAVE) for i, x in enumerate(SOUTH_BAYS)] + [glow(f"day_gallery_{i}", x, 14.2, 2.4, 0.4, 5, DUSK, GALLERIES) for i, x in enumerate(SOUTH_BAYS)]
lights += [glow("day_east", 18.6, MIDDLE, 8.5, 2.2, 16, STAINED, NAVE), glow("day_west", -18.8, MIDDLE, 11.0, 1.2, 11, "#8f6fd0", NAVE), glow("day_north", 12.4, -13.4, 9.5, 1.8, 14, STAINED, NAVE)]
lights += [glow(f"day_chapel_{i}", 19.0, z, 3.1, 0.5, 5, STAINED, NAVE) for i, z in enumerate(CHAPELS)] + [glow("day_cloister", -16.2, -12, 3.6, 0.9, 8, DUSK, NAVE, rep=(1, 3, 0, 5))]
lights += [glow("day_glass_loft", 18.6, -12.5, 5.0, 1.1, 9, DUSK, GALLERIES, rep=(1, 4, 0, 4.6))]
lights += [glow("nave_candles", -11.4, MIDDLE, 4.2, 1.1, 9, storey=NAVE, rep=(6, 1, 3.8, 0)), glow("aisle_candles", -11.4, 3.1, 2.9, 0.5, 5, storey=NAVE, rep=(6, 1, 3.8, 0)), glow("crossing_candles", 12.4, MIDDLE, 4.6, 1.3, 10, storey=NAVE), glow("transept_candles", 12.4, -2, 4.4, 1.2, 10, storey=NAVE, rep=(1, 2, 0, -7))]

parts = {"rooms": rooms, "walls": walls, "props": stonework(), "lights": lights, "wells": wells, "stairs": flights, "rails": rails, "landings": []}
kits, changes = {"shell": SHELL}, {}
shots = [{"name": f"cathedral_{LEVEL[n]}_{id}", "level": LEVEL[n], "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch}
    for n in range(5) for id, x, z, yaw, pitch in (("arrival", 0, 2.0, 180, 4), ("stairs", -11.4, 0.6, -20, 2))]
shots += [{"name": "cathedral_loft_view", "level": 77, "at": [-14.2, 1.67, 8.15], "yaw": 270, "pitch": -6},
    {"name": "cathedral_transept", "level": 76, "at": [12.4, 1.67, 6], "yaw": 0, "pitch": 14}, {"name": "cathedral_78_roof_walk", "level": 78, "at": [-17, 1.67, 13.2], "yaw": 265, "pitch": 4}, {"name": "cathedral_passage", "level": 78, "at": [-4, 1.67, 4.2], "yaw": 215, "pitch": -14},
    {"name": "cathedral_north_gallery", "level": 77, "at": [-10, 1.67, 3.2], "yaw": 270, "pitch": 2}, {"name": "cathedral_attic", "level": 79, "at": [-16, 1.67, 8.15], "yaw": 270, "pitch": -4}, {"name": "cathedral_crypt", "level": 75, "at": [-7, 1.67, 14], "yaw": 300, "pitch": 2},
    {"name": "cathedral_aisle", "level": 76, "at": [-12, 1.67, 13.2], "yaw": 270, "pitch": 4}, {"name": "cathedral_77_glass_loft", "level": 77, "at": [16.5, 1.67, 4], "yaw": 340, "pitch": 10}]
for path in sorted(HERE.glob("cathedral_*.py")):
    area = path.stem.removeprefix("cathedral_")
    if area == "kit":
        continue
    module = importlib.import_module(path.stem)
    assert Path(module.__file__).resolve() == path, f"{module.__file__} hides {path.name}"
    kits[area] = module.PROPS
    for kind in module.PROPS:
        assert kind.startswith(f"cathedral_{area}_"), f"{path.name}: prop {kind} must start with cathedral_{area}_"
    for key, items in module.place().items():
        for item in items:
            assert item["id"].startswith(area), f"{path.name}: {item['id']} must start with {area}"
        parts.setdefault(key, []).extend(items)
    changes.update(getattr(module, "FLOORS", {}))
    shots += [{**v, "name": f"cathedral_{area}_{v['name']}"} for v in getattr(module, "VIEWS", [])]
for id, change in changes.items():
    next(q for q in rooms if q["id"] == id).update(change)
for area, props in kits.items():
    if props:
        wprops(f"cathedral_{area}", props, apart=True)
for n, name in enumerate(NAMES):
    stop(LEVEL[n], name, FLOOR, n)
path = R / "data/building.json"
text = path.read_text()
for n in range(1, 5):
    text = re.sub(r'("floor": "cathedral", "storey": %d)(, "lift": [\d.]+)? }' % n, r'\1, "lift": %s }' % LIFT[n], text)
path.write_text(text)
for q in parts["rooms"]:
    q.setdefault("height", CEILING[q.get("storey", 0)] if q["id"] not in ("narthex", "nave", "choir", "transept", "organ_loft", "bridge") else VAULT_SPRING + VAULT_RISE - (GALLERY if q.get("storey") == GALLERIES else 0))
    if q["id"] in ("narthex", "nave", "choir", "transept", "organ_loft", "bridge", "north_gallery", "south_gallery", "transept_gallery", "north_passage", "transept_passage", "glass_loft"):
        q["echo"] = 1.0 # All one great space.
for q in parts["walls"]:
    q.setdefault("height", CEILING[q.get("storey", 0)] + 0.02)
wfloor(FLOOR, 3.7, *(parts.pop(key) for key in ("rooms", "walls", "props", "lights")), light_detail=0.5, faint_light={"color": "#a9b0bf", "energy": 0.15}, **{key: items for key, items in parts.items() if items})
views(shots, "cathedral_")
