#!/usr/bin/env python3
"""Lays out the Merrow House on levels 65 to 68: rooms, walls, stairs and wood trim.

  tools/floors/haunted_house.py && scripts/generate --floor=haunted_house

What stands in the rooms comes from the files in tools/floors/haunted/, one for
each part of the house. Each has any of these:
  PROPS   {"haunted_yard_gate": prop([...])}, written to data/props/haunted_<file>.json
  PLACED  a list of P(...), with on(storey, ...). Ids start with the file's name.
  LIGHTS  a list of Lt(...)
  VIEWS   pictures for data/views.json
"""
import importlib
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from floor_kit import *

ID = "haunted_house"
CELLAR, GROUND, UPSTAIRS, ATTIC = range(4)
WOOD, IRON, BRASS = "haunted_wood", "haunted_iron", "haunted_brass"
FACADE = 0.3
THICK = 0.15

GREEN, PLUM, OCHRE, BLUE, RED = (f"haunted_paper_{c}" for c in ("green", "plum", "ochre", "blue", "red"))
PLASTER, BRICK, STONE, BOARDS, SIDING = "haunted_plaster", "haunted_brick", "haunted_stone", "haunted_boards", "haunted_siding"
CONCRETE, FLOOR, CEILING, FLAGS, TILE = "haunted_concrete", "haunted_floor", "haunted_ceiling", "haunted_flags", "haunted_tile"

# storey: {id: (rect, floor, ceiling, height, wood trim)}
ROOMS = {
    CELLAR: {
        "cellar": ([-12, 1.3, 12, 7.5], FLAGS, BRICK, 3.0, None),
        "laboratory": ([-20, 1.3, -12, 15], TILE, PLASTER, 3.2, None),
        "cold_room": ([-20, -5, -12, 1.3], TILE, PLASTER, 3.0, None),
        "cellar_west": ([-12, -5, -8, 1.3], FLAGS, BRICK, 2.8, None),
        "cellar_east": ([8, -5, 12, 1.3], FLAGS, BRICK, 2.8, None),
        "crypt": ([-12, 7.5, 12, 15], FLAGS, STONE, 3.4, None),
        "furnace": ([12, 1.3, 20, 15], FLAGS, BRICK, 3.2, None),
        "coal": ([12, -5, 20, 1.3], "haunted_earth", BRICK, 3.0, None),
        "catacombs": ([-20, -15, 8, -5], "haunted_earth", STONE, 2.6, None),
        "wine": ([8, -15, 20, -5], FLAGS, BRICK, 3.0, None),
    },
    GROUND: {
        "yard": ([-12, 1.3, 12, 7.5], "haunted_cobbles", "none", 4.0, None),
        "hall": ([-4, 7.5, 4, 15], FLOOR, CEILING, 3.6, "panel"),
        "parlor": ([-12, 7.5, -4, 15], FLOOR, CEILING, 3.5, "panel"),
        "music": ([-20, 5, -12, 15], FLOOR, CEILING, 3.5, "panel"),
        "library": ([-20, -5, -12, 5], FLOOR, CEILING, 3.5, "panel"),
        "secret": ([-12, -5, -8, 1.3], FLOOR, BOARDS, 2.8, None),
        "showroom": ([-20, -15, -8, -5], FLOOR, CEILING, 3.5, "panel"),
        "chapel": ([-8, -15, 8, -5], FLOOR, CEILING, 3.7, "panel"),
        "back_hall": ([8, -15, 20, -5], FLAGS, PLASTER, 3.4, "plain"),
        "kitchen": ([12, -5, 20, 5], FLAGS, PLASTER, 3.4, "plain"),
        "pantry": ([8, -5, 12, 1.3], FLAGS, PLASTER, 2.8, "plain"),
        "conservatory": ([12, 5, 20, 15], TILE, "haunted_iron", 3.7, None),
        "dining": ([4, 7.5, 12, 15], FLOOR, CEILING, 3.5, "panel"),
    },
    UPSTAIRS: {
        "scaffold": ([-12, 1.3, 12, 7.5], BOARDS, CONCRETE, 3.75, None),
        "gallery": ([-4, 7.5, 4, 15], FLOOR, CEILING, 3.3, "panel"),
        "mistress": ([-12, 7.5, -4, 15], FLOOR, CEILING, 3.3, "panel"),
        "nursery": ([-20, 5, -12, 15], FLOOR, CEILING, 3.3, "plain"),
        "bathroom": ([-20, -5, -12, 5], TILE, PLASTER, 3.1, None),
        "linen": ([-12, -5, -8, 1.3], FLOOR, PLASTER, 2.8, "plain"),
        "corridor": ([-20, -7.5, 20, -5], FLOOR, CEILING, 2.8, "panel"),
        "north_west": ([-20, -15, -10, -7.5], FLOOR, CEILING, 3.1, "plain"),
        "north": ([-10, -15, 0, -7.5], FLOOR, CEILING, 3.1, "plain"),
        "north_east": ([0, -15, 10.3, -7.5], FLOOR, CEILING, 3.1, "plain"),
        "back_stair": ([10.3, -13.6, 12.7, -7.5], FLOOR, PLASTER, 3.1, "plain"),
        "lodger": ([12.7, -15, 20, -7.5], FLOOR, CEILING, 3.1, "plain"),
        "attic_stair": ([8, -5, 12, 1.3], FLOOR, PLASTER, 3.2, "plain"),
        "sewing": ([12, -5, 20, 5], FLOOR, CEILING, 3.1, "plain"),
        "dolls": ([12, 5, 20, 15], FLOOR, CEILING, 3.3, "plain"),
        "guest": ([4, 7.5, 12, 15], FLOOR, CEILING, 3.3, "panel"),
    },
    ATTIC: {
        "attic": ([-12, 1.3, 12, 9], BOARDS, BOARDS, 3.3, None),
        "attic_east": ([8, -5, 12, 1.3], BOARDS, BOARDS, 3.3, None),
        "studio": ([-20, 1.3, -12, 15], BOARDS, BOARDS, 3.3, None),
        "belfry": ([-12, 9, 12, 15], BOARDS, "haunted_slates", 3.6, None),
        "theater": ([12, 1.3, 20, 15], BOARDS, BOARDS, 3.3, None),
    },
}


def way(id, at, w=0.95, h=2.15): return dict(id=id, kind="door", at=at, width=w, height=h)
def arch(id, at, w=1.6, h=2.5): return dict(id=id, kind="gap", at=at, width=w, height=h)
def sash(id, at, w=1.15, sill=0.6, h=2.4): return dict(id=id, kind="window", at=at, width=w, height=h, sill=sill)


def sashes(*at, **k): return [sash(f"sash_{i + 1}", x, **k) for i, x in enumerate(at)]


# storey: (id, axis, where, from, to, material north or west, material south or east, openings, more)
# Axis "x" runs east at z = where, axis "z" runs south at x = where. Openings are at plan coordinates.
WALLS = {
    CELLAR: [
        ("core_south", "x", 1.3, -8, 8, BRICK, BRICK, [arch("elevator", 0, 1.2, 2.2)], {}),
        ("core_west", "z", -8, -5, 1.3, BRICK, BRICK, [], {}),
        ("core_east", "z", 8, -5, 1.3, BRICK, BRICK, [], {}),
        ("lab_wall", "z", -12, 1.3, 15, "haunted_tile", BRICK, [way("lab_door", 4.4, 1.1), way("lab_crypt", 13.4)], {}),
        ("lab_north", "x", 1.3, -20, -12, "haunted_tile", "haunted_tile", [way("cold_door", -16, 1.2)], {}),
        ("cold_east", "z", -12, -5, 1.3, "haunted_tile", BRICK, [], {}),
        ("maze_wall_west", "x", -5, -20, -12, STONE, "haunted_tile", [], {}),
        ("maze_wall", "x", -5, -12, -8, STONE, BRICK, [arch("maze_way", -10, 1.2, 2.1)], {}),
        ("maze_core", "x", -5, -8, 8, STONE, STONE, [], {}),
        ("crypt_north", "x", 7.5, -12, 12, BRICK, STONE, [arch("crypt_way", 0, 1.8, 2.5)], {}),
        ("furnace_wall", "z", 12, 1.3, 15, BRICK, BRICK, [way("furnace_door", 4.4, 1.1), way("furnace_crypt", 13.4)], {}),
        ("coal_south", "x", 1.3, 12, 20, BRICK, BRICK, [arch("coal_way", 16, 1.4, 2.2)], {}),
        ("coal_west", "z", 12, -5, 1.3, BRICK, BRICK, [], {}),
        ("wine_south_a", "x", -5, 8, 12, BRICK, BRICK, [arch("wine_way", 10, 1.4, 2.2)], {}),
        ("wine_south_b", "x", -5, 12, 20, BRICK, BRICK, [], {}),
        ("wine_west", "z", 8, -15, -5, STONE, BRICK, [arch("maze_wine", -13, 1.1, 2.1)], {}),
        ("facade_north", "x", -15, -20, 20, STONE, STONE, [], {"thickness": FACADE}),
        ("facade_south", "x", 15, -20, 20, STONE, STONE, [], {"thickness": FACADE}),
        ("facade_west", "z", -20, -15, 15, BRICK, BRICK, [], {"thickness": FACADE}),
        ("facade_east", "z", 20, -15, 15, BRICK, BRICK, [], {"thickness": FACADE}),
    ],
    GROUND: [
        ("core_south", "x", 1.3, -8, 8, CONCRETE, CONCRETE, [arch("elevator", 0, 1.2, 2.2)], {"height": 4.0}),
        ("core_south_west", "x", 1.3, -12, -8, BOARDS, CONCRETE, [], {"height": 4.0}),
        ("core_south_east", "x", 1.3, 8, 12, PLASTER, CONCRETE, [], {"height": 4.0}),
        ("core_west", "z", -8, -5, 1.3, PLUM, PLUM, [], {}),
        ("core_east", "z", 8, -5, 1.3, PLASTER, PLASTER, [], {}),
        ("front", "x", 7.5, -4, 4, SIDING, RED, [way("front_door", 0, 1.15, 2.35), sash("sash_1", -2.4), sash("sash_2", 2.4)], {"height": 4.0}),
        ("front_west", "x", 7.5, -12, -4, SIDING, GREEN, [sash("sash_1", -9.6), sash("sash_2", -6.4)], {"height": 4.0}),
        ("front_east", "x", 7.5, 4, 12, SIDING, PLUM, [sash("sash_1", 6.4), sash("sash_2", 9.6)], {"height": 4.0}),
        ("wing_west_a", "z", -12, 5, 7.5, BLUE, SIDING, [sash("sash_1", 6.2, 0.9)], {"height": 4.0}),
        ("wing_west_b", "z", -12, 1.3, 5, OCHRE, SIDING, [sash("sash_1", 3.2)], {"height": 4.0}),
        ("wing_east_a", "z", 12, 5, 7.5, SIDING, SIDING, [sash("sash_1", 6.2, 0.9)], {"height": 4.0}),
        ("wing_east_b", "z", 12, 1.3, 5, SIDING, PLASTER, [sash("sash_1", 3.2)], {"height": 4.0}),
        ("hall_west", "z", -4, 7.5, 15, GREEN, RED, [way("parlor_door", 8.6)], {}),
        ("hall_east", "z", 4, 7.5, 15, RED, PLUM, [way("dining_door", 8.6)], {}),
        ("parlor_west", "z", -12, 7.5, 15, BLUE, GREEN, [way("music_door", 11.2, 1.5)], {}),
        ("dining_east", "z", 12, 7.5, 15, PLUM, SIDING, [way("garden_door", 11.2, 1.5)], {}),
        ("music_north", "x", 5, -20, -12, OCHRE, BLUE, [way("library_door", -14)], {}),
        ("secret_wall", "z", -12, -5, 1.3, OCHRE, BOARDS, [arch("bookcase", -2, 1.0, 2.1)], {}),
        ("library_north", "x", -5, -20, -12, PLUM, OCHRE, [way("showroom_door", -18.4)], {}),
        ("secret_north", "x", -5, -12, -8, PLUM, BOARDS, [], {}),
        ("showroom_east", "z", -8, -15, -5, PLUM, GREEN, [way("chapel_west", -8.2, 1.5)], {}),
        ("chapel_south", "x", -5, -8, 8, GREEN, GREEN, [], {}),
        ("chapel_east", "z", 8, -15, -5, GREEN, PLASTER, [way("chapel_door", -6.2, 1.1)], {}),
        ("back_south_a", "x", -5, 8, 12, PLASTER, PLASTER, [], {}),
        ("back_south_b", "x", -5, 12, 20, PLASTER, PLASTER, [way("kitchen_door", 13.4)], {}),
        ("pantry_wall", "z", 12, -5, 1.3, PLASTER, PLASTER, [way("pantry_door", -1.6, 0.85)], {}),
        ("kitchen_south", "x", 5, 12, 20, PLASTER, SIDING, [way("scullery_door", 13.4)], {}),
        ("facade_north_a", "x", -15, -20, -8, PLUM, PLUM, sashes(-18, -14, -10), {"thickness": FACADE}),
        ("facade_north_b", "x", -15, -8, 8, GREEN, GREEN, sashes(-6, 6), {"thickness": FACADE}),
        ("facade_north_c", "x", -15, 8, 20, PLASTER, PLASTER, sashes(14.6), {"thickness": FACADE}),
        ("facade_west_a", "z", -20, -15, -5, PLUM, PLUM, sashes(-10), {"thickness": FACADE}),
        ("facade_west_b", "z", -20, -5, 5, OCHRE, OCHRE, sashes(0), {"thickness": FACADE}),
        ("facade_west_c", "z", -20, 5, 15, BLUE, BLUE, sashes(8, 12), {"thickness": FACADE}),
        ("facade_east_a", "z", 20, -15, -5, PLASTER, PLASTER, [], {"thickness": FACADE}),
        ("facade_east_b", "z", 20, -5, 5, PLASTER, PLASTER, sashes(0, sill=1.1, h=1.7), {"thickness": FACADE}),
        ("facade_east_c", "z", 20, 5, 15, SIDING, SIDING, sashes(6.7, 9.1, 11.5, 13.7, w=1.9, sill=0.45, h=2.9), {"thickness": FACADE}),
        ("facade_south_a", "x", 15, -20, -12, BLUE, BLUE, sashes(-18, -14), {"thickness": FACADE}),
        ("facade_south_b", "x", 15, -12, -4, GREEN, GREEN, sashes(-10, -6), {"thickness": FACADE}),
        ("facade_south_c", "x", 15, -4, 4, RED, RED, sashes(-2.6, 0, 2.6, sill=2.4, h=1.2), {"thickness": FACADE}),
        ("facade_south_d", "x", 15, 4, 12, PLUM, PLUM, sashes(6, 10), {"thickness": FACADE}),
        ("facade_south_e", "x", 15, 12, 20, SIDING, SIDING, sashes(13.6, 16, 18.4, w=1.9, sill=0.45, h=2.9), {"thickness": FACADE}),
    ],
    UPSTAIRS: [
        ("core_south", "x", 1.3, -8, 8, CONCRETE, CONCRETE, [arch("elevator", 0, 1.2, 2.2)], {}),
        ("core_south_west", "x", 1.3, -12, -8, PLASTER, CONCRETE, [], {}),
        ("core_south_east", "x", 1.3, 8, 12, PLASTER, CONCRETE, [], {}),
        ("core_west", "z", -8, -5, 1.3, PLASTER, PLASTER, [], {}),
        ("core_east", "z", 8, -5, 1.3, PLASTER, PLASTER, [], {}),
        ("front", "x", 7.5, -4, 4, SIDING, RED, [way("window_door", 0, 1.15, 2.3), sash("sash_1", -2.4, h=2.1), sash("sash_2", 2.4, h=2.1)], {"tall": 3.75}),
        ("front_west", "x", 7.5, -12, -4, SIDING, PLUM, [sash("sash_1", -9.6, h=2.1), sash("sash_2", -6.4, h=2.1)], {"tall": 3.75}),
        ("front_east", "x", 7.5, 4, 12, SIDING, OCHRE, [sash("sash_1", 6.4, h=2.1), sash("sash_2", 9.6, h=2.1)], {"tall": 3.75}),
        ("wing_west_a", "z", -12, 5, 7.5, BLUE, SIDING, [sash("sash_1", 6.2, 0.9, h=2.1)], {"tall": 3.75}),
        ("wing_west_b", "z", -12, 1.3, 5, "haunted_tile", SIDING, [sash("sash_1", 3.2, sill=1.1, h=1.5)], {"tall": 3.75}),
        ("wing_east_a", "z", 12, 5, 7.5, SIDING, RED, [sash("sash_1", 6.2, 0.9, h=2.1)], {"tall": 3.75}),
        ("wing_east_b", "z", 12, 1.3, 5, SIDING, GREEN, [sash("sash_1", 3.2, h=2.1)], {"tall": 3.75}),
        ("gallery_west", "z", -4, 7.5, 15, PLUM, RED, [way("mistress_door", 8.6)], {}),
        ("gallery_east", "z", 4, 7.5, 15, RED, OCHRE, [way("guest_door", 8.6)], {}),
        ("mistress_west", "z", -12, 7.5, 15, BLUE, PLUM, [way("nursery_door", 13.4)], {}),
        ("guest_east", "z", 12, 7.5, 15, OCHRE, RED, [way("dolls_door", 13.4)], {}),
        ("nursery_north", "x", 5, -20, -12, "haunted_tile", BLUE, [way("bath_door", -13.4)], {}),
        ("dolls_north", "x", 5, 12, 20, GREEN, RED, [way("sewing_door", 13.4)], {}),
        ("linen_west", "z", -12, -5, 1.3, "haunted_tile", PLASTER, [], {}),
        ("sewing_west", "z", 12, -5, 1.3, PLASTER, GREEN, [], {}),
        ("corridor_south_a", "x", -5, -20, -12, GREEN, "haunted_tile", [way("bath_corridor", -14)], {}),
        ("corridor_south_b", "x", -5, -12, -8, GREEN, PLASTER, [way("linen_door", -10, 0.85)], {}),
        ("corridor_south_c", "x", -5, -8, 8, GREEN, GREEN, [], {}),
        ("corridor_south_d", "x", -5, 8, 12, GREEN, PLASTER, [arch("attic_way", 9.7, 2.4, 2.3)], {}),
        ("corridor_south_e", "x", -5, 12, 20, GREEN, GREEN, [way("sewing_corridor", 14)], {}),
        ("corridor_north_a", "x", -7.5, -20, -10, PLUM, GREEN, [way("door_1", -15)], {}),
        ("corridor_north_b", "x", -7.5, -10, 0, BLUE, GREEN, [way("door_2", -5)], {}),
        ("corridor_north_c", "x", -7.5, 0, 10.3, RED, GREEN, [way("door_3", 5)], {}),
        ("corridor_north_d", "x", -7.5, 10.3, 12.7, PLASTER, GREEN, [arch("stair_way", 11.5, 1.6, 2.4)], {}),
        ("corridor_north_e", "x", -7.5, 12.7, 20, OCHRE, GREEN, [way("door_4", 16.4)], {}),
        ("north_a", "z", -10, -15, -7.5, PLUM, BLUE, [], {}),
        ("north_b", "z", 0, -15, -7.5, BLUE, RED, [], {}),
        ("north_c", "z", 10.3, -15, -7.5, RED, PLASTER, [], {}),
        ("north_d", "z", 12.7, -15, -7.5, PLASTER, OCHRE, [], {}),
        ("facade_north_a", "x", -15, -20, -10, PLUM, PLUM, sashes(-17, -13, h=2.1), {"thickness": FACADE}),
        ("facade_north_b", "x", -15, -10, 0, BLUE, BLUE, sashes(-5, h=2.1), {"thickness": FACADE}),
        ("facade_north_c", "x", -15, 0, 10.3, RED, RED, sashes(5, h=2.1), {"thickness": FACADE}),
        ("facade_north_d", "x", -15, 10.3, 12.7, PLASTER, PLASTER, [], {"thickness": FACADE}),
        ("stair_end", "x", -13.6, 10.3, 12.7, PLASTER, PLASTER, [], {}),
        ("facade_north_e", "x", -15, 12.7, 20, OCHRE, OCHRE, sashes(16.4, h=2.1), {"thickness": FACADE}),
        ("facade_west_a", "z", -20, -15, -7.5, PLUM, PLUM, [], {"thickness": FACADE}),
        ("facade_west_b", "z", -20, -7.5, -5, GREEN, GREEN, sashes(-6.25, h=1.9), {"thickness": FACADE}),
        ("facade_west_c", "z", -20, -5, 5, "haunted_tile", "haunted_tile", sashes(0, sill=1.2, h=1.5), {"thickness": FACADE}),
        ("facade_west_d", "z", -20, 5, 15, BLUE, BLUE, sashes(8, 12, h=2.1), {"thickness": FACADE}),
        ("facade_east_a", "z", 20, -15, -7.5, OCHRE, OCHRE, [], {"thickness": FACADE}),
        ("facade_east_b", "z", 20, -7.5, -5, GREEN, GREEN, sashes(-6.25, h=1.9), {"thickness": FACADE}),
        ("facade_east_c", "z", 20, -5, 5, GREEN, GREEN, sashes(0, h=2.1), {"thickness": FACADE}),
        ("facade_east_d", "z", 20, 5, 15, RED, RED, sashes(8, 12, h=2.1), {"thickness": FACADE}),
        ("facade_south_a", "x", 15, -20, -12, BLUE, BLUE, sashes(-18, -14, h=2.1), {"thickness": FACADE}),
        ("facade_south_b", "x", 15, -12, -4, PLUM, PLUM, sashes(-10, -6, h=2.1), {"thickness": FACADE}),
        ("facade_south_c", "x", 15, -4, 4, RED, RED, sashes(-2.6, 0, 2.6, sill=0.7, h=2.2), {"thickness": FACADE}),
        ("facade_south_d", "x", 15, 4, 12, OCHRE, OCHRE, sashes(6, 10, h=2.1), {"thickness": FACADE}),
        ("facade_south_e", "x", 15, 12, 20, RED, RED, sashes(14, 18, h=2.1), {"thickness": FACADE}),
    ],
    ATTIC: [
        ("core_south", "x", 1.3, -8, 8, BRICK, BRICK, [arch("elevator", 0, 1.2, 2.2)], {}),
        ("core_south_west", "x", 1.3, -20, -8, BOARDS, BOARDS, [], {}),
        ("core_east", "z", 8, -5, 1.3, BRICK, BRICK, [], {}),
        ("core_south_east", "x", 1.3, 12, 20, BOARDS, BOARDS, [], {}),
        ("stair_north", "x", -5, 8, 12, BOARDS, BOARDS, [], {}),
        ("stair_east", "z", 12, -5, 1.3, BOARDS, BOARDS, [], {}),
        ("studio_wall", "z", -12, 1.3, 15, BOARDS, BOARDS, [way("studio_door", 5)], {}),
        ("theater_wall", "z", 12, 1.3, 15, BOARDS, BOARDS, [arch("theater_way", 5, 1.5, 2.3)], {}),
        ("belfry_wall", "x", 9, -12, 12, BOARDS, BOARDS, [arch("belfry_way", 0, 1.8, 2.5)], {}),
        ("facade_west", "z", -20, 1.3, 15, BOARDS, BOARDS, sashes(5, 11, w=1.0, sill=0.8, h=1.6), {"thickness": FACADE}),
        ("facade_east", "z", 20, 1.3, 15, BOARDS, BOARDS, [], {"thickness": FACADE}),
        ("facade_south_a", "x", 15, -20, -12, BOARDS, BOARDS, [sash("skylight", -16, 4.0, 0.5, 2.6)], {"thickness": FACADE}),
        ("facade_south_b", "x", 15, -12, 12, BRICK, BRICK, [sash("sash_1", -8, 1.0, 0.8, 1.7), sash("rose", 0, 2.6, 0.4, 2.8), sash("sash_2", 8, 1.0, 0.8, 1.7)], {"thickness": FACADE}),
        ("facade_south_c", "x", 15, 12, 20, BOARDS, BOARDS, [], {"thickness": FACADE}),
    ],
}

WELLS = [
    well("yard_west", [-12, 1.38, -1.3, 7.42], GROUND, UPSTAIRS, SIDING), well("yard_east", [1.3, 1.38, 12, 7.42], GROUND, UPSTAIRS, SIDING),
    well("hall_well", [-3.85, 9.7, 3.85, 14.8], GROUND, UPSTAIRS, WOOD),
    well("cellar_well", [18.2, -13.3, 19.8, -6.6], CELLAR, GROUND, BOARDS),
    well("servants_well", [10.4, -13.55, 12.6, -8.65], GROUND, UPSTAIRS, WOOD),
    well("attic_well", [8.1, -4.1, 9.9, 1.0], UPSTAIRS, ATTIC, WOOD),
]
STAIRS = [
    # The hall: up along the east wall, across under the windows, and back along the west wall.
    *on(GROUND, stairs("hall_low", 2.95, 9.9, 180, 1.7, 2, 3.0, WOOD, runner="haunted_velvet_plum", rail=WOOD),
        stairs("hall_high", -2.95, 12.9, 0, 1.7, 2, 3.2, WOOD, y=2, runner="haunted_velvet_plum", rail=WOOD),
        stairs("servants", 11.5, -13.35, 180, 1.2, 4, 4.7, BOARDS, rail=WOOD)),
    *on(CELLAR, stairs("cellar_steps", 19.0, -6.9, 0, 1.3, 4, 6.4, BOARDS, rail=WOOD)),
    *on(UPSTAIRS, stairs("attic_steps", 9.0, -4.0, 180, 1.2, 4, 5.0, BOARDS, rail=WOOD)),
]
LANDINGS = on(GROUND, landing("hall_turn", [-3.85, 12.9, 3.85, 14.8], 2, WOOD))
RAILS = [
    *on(GROUND, rail("turn_edge", [-2.05, 12.95], [2.05, 12.95], WOOD, y=2)),
    *on(GROUND, rail("cellar_side", [18.15, -13.3], [18.15, -6.55], WOOD), rail("cellar_end", [18.15, -6.55], [19.85, -6.55], WOOD)),
    *on(UPSTAIRS, rail("gallery_edge", [-2.0, 9.66], [3.85, 9.66], WOOD),
        rail("plank_west", [-1.26, 1.4], [-1.26, 7.4], BOARDS), rail("plank_east", [1.26, 1.4], [1.26, 7.4], BOARDS),
        rail("servants_end", [10.4, -13.53], [12.6, -13.53], WOOD),
        rail("servants_head_west", [10.4, -8.61], [10.86, -8.61], WOOD), rail("servants_head_east", [12.14, -8.61], [12.6, -8.61], WOOD)),
    *on(ATTIC, rail("attic_side", [9.95, -4.1], [9.95, 1.0], WOOD), rail("attic_end", [8.1, -4.15], [9.95, -4.15], WOOD)),
]


def build_walls():
    """Walls between two finishes are two thin ones back to back, with the door in the first."""
    walls = []
    for storey, listed in WALLS.items():
        for id, axis, where, a, b, before, after, openings, more in listed:
            more = dict(more)
            tall = more.pop("tall", None)
            name = f"s{storey}_{id}"
            heights = [r[3] for r in ROOMS[storey].values()]
            height = more.pop("height", tall or max(heights))
            thick = more.pop("thickness", THICK)
            line = lambda at: ([a, rn(at)], [b, rn(at)]) if axis == "x" else ([rn(at), a], [rn(at), b])
            holes = [{**o, "at": rn(o["at"] - a)} for o in openings]
            if before == after:
                p, q = line(where)
                walls += on(storey, wall(name, p, q, before, holes or None, height=height, thickness=thick))
            else:
                for i, (suffix, mat, side) in enumerate((("", before, -1), ("_b", after, 1))):
                    p, q = line(where + side * thick / 4)
                    cut = holes if i == 0 else [{**o, "kind": "gap"} for o in holes]
                    walls += on(storey, wall(name + suffix, p, q, mat, cut or None, height=height, thickness=thick / 2))
    return walls


def edges(storey, rect):
    """The four sides of a room: (axis, line, from, to, inward sign, surface offset, openings)."""
    w, n, e, s = rect
    for axis, at, a, b, inward in (("x", n, w, e, 1), ("x", s, w, e, -1), ("z", w, n, s, 1), ("z", e, n, s, -1)):
        holes, off = [], THICK / 2
        for id, ax, where, wa, wb, _m, _n, openings, more in WALLS[storey]:
            if ax == axis and abs(where - at) < 0.01 and wb > a + 0.01 and wa < b - 0.01:
                off = more.get("thickness", THICK) / 2
                holes += [o for o in openings if a < o["at"] < b]
        yield axis, at, a, b, inward, off, sorted(holes, key=lambda o: o["at"])


def trim(storey, rect, height, style):
    """Baseboard, paneling, rails and cornice along a room's walls, and frames around its openings, as one prop."""
    cx, cz = (rect[0] + rect[2]) / 2, (rect[1] + rect[3]) / 2
    parts = []

    def strip(axis, at, inward, off, a, b, y, h, d, mat=WOOD):
        if b - a < 0.02:
            return
        middle, out = (a + b) / 2, at + inward * (off + d / 2)
        parts.append(b_(b - a, h, d, middle - cx, y, out - cz, mat) if axis == "x" else b_(d, h, b - a, out - cx, y, middle - cz, mat))

    b_ = globals()["b"]
    for axis, at, a, b, inward, off, holes in edges(storey, rect):
        a, b = a + 0.075, b - 0.075
        put = lambda *k, **m: strip(axis, at, inward, off, *k, **m)
        top = 1.0 if style == "panel" else 0.0
        ends = [a] + [x for o in holes for x in (o["at"] - o["width"] / 2 - 0.1, o["at"] + o["width"] / 2 + 0.1)] + [b]
        spans = [(ends[i], ends[i + 1], None) for i in range(0, len(ends), 2)] + [(ends[i], ends[i + 1], o) for i, o in zip(range(1, len(ends) - 1, 2), holes)]
        for p, q, hole in spans:
            low = hole.get("sill", 0) if hole else 9
            if low < 0.2:
                continue
            put(p, q, 0, 0.18, 0.03)
            if top:
                h = min(top, low - 0.05)
                put(p, q, 0.18, h - 0.18, 0.012)
                put(p, q, h, 0.05, 0.045)
                n = max(1, round((q - p) / 0.62))
                for i in range(n + 1): # Stiles over a sheet make sunk panels.
                    x = p + (q - p) * i / n
                    put(max(p, x - 0.045), min(q, x + 0.045), 0.18, h - 0.18, 0.026)
                put(p, q, h - 0.1, 0.1, 0.024)
                put(p, q, 0.18, 0.05, 0.024)
        if style == "panel":
            put(a, b, height - 0.62, 0.035, 0.03) if not any(o.get("sill", 0) + o["height"] > height - 0.63 for o in holes) else None
        put(a, b, height - 0.12, 0.12, 0.05)
        put(a, b, height - 0.06, 0.06, 0.1)
        for o in holes:
            p, q, low, high = o["at"] - o["width"] / 2, o["at"] + o["width"] / 2, o.get("sill", 0), o.get("sill", 0) + o["height"]
            if high + 0.13 > height - 0.12:
                high = height - 0.12 - 0.13
            put(p - 0.1, p, max(low - 0.02, 0), high - max(low - 0.02, 0), 0.04)
            put(q, q + 0.1, max(low - 0.02, 0), high - max(low - 0.02, 0), 0.04)
            put(p - 0.13, q + 0.13, high, 0.13, 0.045)
            put(p - 0.17, q + 0.17, high + 0.1, 0.04, 0.08)
            if low > 0.2:
                put(p - 0.14, q + 0.14, low - 0.05, 0.05, 0.1)
    return prop(parts, merge=True), cx, cz


def main():
    rooms, props, placed, lights, shots = [], {}, [], [], []
    for storey, listed in ROOMS.items():
        for id, (rect, floor, ceiling, height, style) in listed.items():
            rooms += on(storey, room(id, rect, floor, ceiling, height))
            if style:
                props["haunted_trim_" + id], cx, cz = trim(storey, rect, height, style)
                placed += on(storey, P("trim_" + id, "haunted_trim_" + id, cx, cz))
    wprops("haunted_trim", props, apart=True)
    for file in sorted((Path(__file__).parent / "haunted").glob("*.py")):
        if file.stem.startswith("_"):
            continue
        area = importlib.import_module("haunted." + file.stem)
        if getattr(area, "PROPS", None):
            wprops("haunted_" + file.stem, area.PROPS, apart=True)
            wrong = [k for k in area.PROPS if not k.startswith("haunted_" + file.stem)]
            assert not wrong, f"{file.stem}: props must be named haunted_{file.stem}_...: {wrong}"
        wrong = [q["id"] for q in getattr(area, "PLACED", []) + getattr(area, "LIGHTS", []) if not q["id"].startswith(file.stem)]
        assert not wrong, f"{file.stem}: ids must start with {file.stem}_: {wrong}"
        placed += getattr(area, "PLACED", [])
        lights += getattr(area, "LIGHTS", [])
        shots += getattr(area, "VIEWS", [])
    wfloor(ID, 3.6, rooms, build_walls(), placed, lights, wells=WELLS, stairs=STAIRS, landings=LANDINGS, rails=RAILS, light_detail=0.8)
    for storey, name in enumerate(("The Merrow House, cellar", "The Merrow House", "The Merrow House, upstairs", "The Merrow House, attic")):
        stop(65 + storey, name, ID, storey)
    if shots:
        views(shots, "haunted_")


if __name__ == "__main__":
    main()
