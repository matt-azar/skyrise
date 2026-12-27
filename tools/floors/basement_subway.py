#!/usr/bin/env python3
"""Lays out the abandoned subway on B7: the rooms, the tunnel to the far terminus, what stands in them and the lights.

  tools/floors/basement_subway.py && scripts/generate

Everything around the elevator is at height 0. The platforms are 3.0 m lower and the
track beds 1.1 m below those, as rooms with a slope that lies outside them.
Shapes are in basement_subway_shapes.py, furniture in basement_subway_things.py.
"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from basement_subway_kit import *
import basement_subway_kit as kit
import basement_subway_shapes as shapes
import basement_subway_things as things

HEX, BOARDS, SLAB, BALLAST = "subway_hex", "subway_planks", "subway_platform", "subway_ballast"
PLASTER, DARK = "#b9ab8d r0.9", "#1c1815 r0.95"
TOP = 3.4

rooms = [
    room("ticket_hall", [-14, 1.3, 14, 13], HEX, PLASTER, 5.2),
    room("gallery", [-14, 13, 14, 17], HEX, PLASTER, TOP),
    room("waiting_room", [-34, -6, -14, 13], HEX, PLASTER, 4.8),
    room("parcels", [-14, -5.5, -8, 1.3], BOARDS, PLASTER, 3.2),
    room("ticket_office", [8, -5.5, 14, 1.3], BOARDS, PLASTER, 3.2),
    room("dispatcher", [-10, -16.5, 10, -5.5], BOARDS, PLASTER, 3.8),
    room("washroom", [-22, -16.5, -14, -6], HEX, PLASTER, 3.2),
    room("west_passage", [-26, -16.5, -22, -6], HEX, PLASTER, 3.0),
    room("north_passage", [-34, -20, 14, -16.5], HEX, PLASTER, 3.0),
    room("street_foot", [-34, -30, -26, -20], HEX, PLASTER, 3.6),
    room("owners_parlor", [14, -26, 30, -14], "hotel_parquet", PLASTER, 4.0),
    room("carriage_court", [14, -14, 42, 13], "subway_cobble", "subway_vault", 6.4),
    room("map_lobby", [33, -30, 43, -14], HEX, PLASTER, 4.0),
    room("relay_room", [28, 13, 42, 17], BOARDS, PLASTER, 3.2),
    room("signal_tower", [42, 13, 50, 21], BOARDS, PLASTER, 3.2),
    room("porters_room", [-42, 13, -26, 17], BOARDS, PLASTER, 3.2),
    deep(room("stair_west", [-26, 13, -14, 17], SLAB, PLASTER, TOP), 3),
    deep(room("stair_east", [14, 13, 26, 17], SLAB, PLASTER, TOP), 3),
    deep(room("platform_north", [-42, 17, 42, EDGE_N], SLAB, DARK, TOP), 3),
    deep(room("tracks", [-42, EDGE_N, 42, EDGE_S], BALLAST, DARK, TOP), 4.1),
    deep(room("platform_south", [-42, EDGE_S, 42, 35], SLAB, DARK, TOP), 3),
    deep(room("barber", [-12, 35, 0, 42], HEX, PLASTER, 2.4), 3),
    deep(room("lantern_room", [8, 35, 22, 42], BOARDS, PLASTER, 2.4), 3),
    # The workshop goes round its pit.
    deep(room("workshop_north", [-78, 13, -42, 27.2], SLAB, DARK, TOP), 4.1),
    deep(room("workshop_south", [-78, 28.7, -42, 37], SLAB, DARK, TOP), 4.1),
    deep(room("workshop_west", [-78, 27.2, -76, 28.7], SLAB, DARK, TOP), 4.1),
    deep(room("workshop_east", [-57, 27.2, -42, 28.7], SLAB, DARK, TOP), 4.1),
    deep(room("pit", [-76, 27.2, -57, 28.7], SLAB, DARK, TOP), 5.4),
    # The tunnel. Its walls are props, so they can follow the bends inside these.
    deep(room("junction", [42, 21, 70, 30.4], BALLAST, DARK, TOP), 4.1),
    deep(room("bend_1", [70, 20.6, 91.74, 30.2], BALLAST, DARK, TOP), 4.1),
    deep(room("bend_2", [91.74, 23, 112.19, 38], BALLAST, DARK, TOP), 4.1),
    deep(room("bend_3", [112.19, 30.8, 132.64, 45.4], BALLAST, DARK, TOP), 4.1),
    deep(room("bend_4", [132.64, 38.4, 154.38, 48], BALLAST, DARK, TOP), 4.1),
    deep(room("long_tunnel", [154.38, 42, 170, 47.5], BALLAST, DARK, TOP), 4.1),
    deep(room("ghost_platform", [170, 37, 200, FAR_EDGE], SLAB, DARK, 2.4), 3),
    deep(room("ghost_track", [170, FAR_EDGE, 200, 47.5], BALLAST, DARK, 2.4), 4.1),
    deep(room("crossing", [200, 42, 226, 47.5], BALLAST, DARK, 5.5), 4.1),
    deep(room("last_tunnel", [226, 42, 244, 47.5], BALLAST, DARK, TOP), 4.1),
    deep(room("terminus", [244, 34, 290, FAR_EDGE], HEX, DARK, TOP), 3),
    deep(room("terminus_track", [244, FAR_EDGE, 290, 47.5], BALLAST, DARK, TOP), 4.1),
    deep(room("rotunda", [259, 19, 275, 34], HEX, PLASTER, 5.6), 3),
]
kit.ROOMS[:] = rooms


def up(id, a, c, mat, height, openings=None, bottom=0):
    w = wall(id, a, c, mat, openings, height=height)
    return {**w, "bottom": bottom} if bottom else w


def hatch(id, at, w, sill, h):
    return {**gap(id, at, w, h), "sill": sill}


core = [{**w, "height": 5.2 if w["id"] == "core_south" else 3.8} for w in basement_core(-7, CREAM, 5.2)]
walls = [
    *core,
    up("hall_nw", [-14, 1.3], [-8, 1.3], CREAM, 5.2, [hatch("parcel_hatch", 3, 2.4, 1.0, 1.3)]),
    up("hall_ne", [8, 1.3], [14, 1.3], CREAM, 5.2, [door("office_door", 3.9)]),
    up("hall_west", [-14, 1.3], [-14, 13], CREAM, 5.2, [gap("to_waiting", 5.7, 3.4, 3.0)]),
    up("court_front", [14, -14], [14, 13], CREAM, 6.4, [door("office_side", 13.4), gap("to_court", 21, 3.4, 3.0)]),
    up("hall_south", [-14, 13], [14, 13], CREAM, 5.2, [gap("way_1", 5.5, 4.6, 2.9), gap("way_2", 14, 4.6, 2.9), gap("way_3", 22.5, 4.6, 2.9)]),
    up("parcels_west", [-14, -6], [-14, 1.3], CREAM, 4.8, [door("parcels_door", 3.6)]),
    up("waiting_north", [-34, -6], [-14, -6], CREAM, 4.8, [gap("to_passage", 10, 2.4, 2.6)]),
    up("parcels_north", [-14, -5.5], [-8, -5.5], CREAM, 3.2),
    up("waiting_west", [-34, -6], [-34, 13], CREAM, 4.8),
    up("waiting_south", [-34, 13], [-14, 13], CREAM, 4.8, [door("porters_door", 4)], -3),
    up("porters_north", [-42, 13], [-34, 13], CREAM, TOP, None, -3),
    up("office_north", [8, -5.5], [14, -5.5], CREAM, 3.8, [door("dispatch_door", 1.0)]),
    up("dispatch_corner", [-10, -5.5], [-8, -5.5], CREAM, 3.8),
    up("dispatch_west", [-10, -16.5], [-10, -5.5], CREAM, 3.8),
    up("dispatch_east", [10, -16.5], [10, -5.5], CREAM, 3.8),
    up("passage_south", [-34, -16.5], [14, -16.5], CREAM, 3.8, [gap("to_west", 10, 2.4, 2.6), door("dispatcher_door", 38)]),
    up("passage_north", [-34, -20], [14, -20], CREAM, 3.6, [gap("to_street", 4, 2.6, 2.6)]),
    up("passage_west", [-34, -30], [-34, -16.5], CREAM, 3.6),
    up("washroom_west", [-22, -16.5], [-22, -6], CREAM, 3.2, [door("washroom_door", 5.5)]),
    up("washroom_east", [-14, -16.5], [-14, -6], CREAM, 3.2),
    up("west_passage_wall", [-26, -16.5], [-26, -6], CREAM, 3.0),
    up("street_east", [-26, -30], [-26, -20], CREAM, 3.6),
    up("street_north", [-34, -30], [-26, -30], CREAM, 3.6, [gap("far_6", 4, 1.2, 2.2)]),
    up("parlor_west", [14, -26], [14, -14], CREAM, 4.0, [door("parlor_passage", 7.8)]),
    up("parlor_north", [14, -26], [30, -26], "subway_oak", 4.0),
    up("parlor_east", [30, -26], [30, -14], "subway_oak", 4.0),
    up("court_north", [14, -14], [43, -14], CREAM, 6.4, [door("parlor_door", 8, 1.2, 2.3), gap("to_map", 24, 2.6, 2.7)]),
    up("court_east", [42, -14], [42, 13], CREAM, 6.4),
    up("court_south", [14, 13], [42, 13], CREAM, 6.4, [door("relay_door", 18)], -3),
    up("map_west", [33, -30], [33, -14], CREAM, 4.0),
    up("map_east", [43, -30], [43, -14], CREAM, 4.0),
    up("map_north", [33, -30], [43, -30], CREAM, 4.0, [gap("far_7", 5, 1.2, 2.2)]),
    up("relay_west", [28, 13], [28, 17], CREAM, TOP, None, -3),
    up("tower_west", [42, 13], [42, 17], CREAM, TOP, [door("tower_door", 2)], -3),
    {**wall("tower_view_west", [42, 17], [42, 21], CREAM, [{"id": "pane", "kind": "window", "at": 2.1, "width": 3.0, "height": 1.7, "sill": 0.8}], height=TOP), "bottom": -4.1},
    {**wall("tower_view_south", [42, 21], [50, 21], CREAM, [{"id": "pane_a", "kind": "window", "at": 2.2, "width": 3.2, "height": 1.7, "sill": 0.8}, {"id": "pane_b", "kind": "window", "at": 5.8, "width": 3.2, "height": 1.7, "sill": 0.8}], height=TOP), "bottom": -4.1},
    up("tower_east", [50, 13], [50, 21], CREAM, TOP),
    up("tower_north", [42, 13], [50, 13], CREAM, TOP),
    up("porters_east", [-26, 13], [-26, 17], CREAM, TOP, None, -3),
    up("stair_east_end", [26, 13], [26, 17], CREAM, TOP, None, -3),
    up("gallery_west", [-14, 13], [-14, 17], CREAM, TOP, [gap("down_west", 2, 3.0, 2.6)], -3),
    up("gallery_east", [14, 13], [14, 17], CREAM, TOP, [gap("down_east", 2, 3.0, 2.6)], -3),
    up("gallery_edge_a", [-14, 17], [-1.3, 17], CREAM, 0.1, None, -3),
    up("gallery_edge_b", [1.3, 17], [14, 17], CREAM, 0.1, None, -3),
    # The station.
    *lowwall("north_wall_a", (-42, 17), (-14, 17), CREAM, PLATFORM, TOP, [(19.5, 5, -0.3)]),
    *lowwall("north_wall_b", (14, 17), (42, 17), CREAM, PLATFORM, TOP, [(8.5, 5, -0.3)]),
    *lowwall("west_end", (-42, 17), (-42, 37), CREAM, BED, TOP, [(3.0, 2.0, -0.6), ((EDGE_N + EDGE_S) / 2 - 17, EDGE_S - EDGE_N, 0), (15.0, 2.0, -0.6)]),
    *lowwall("east_end", (42, 21), (42, 35), CREAM, BED, TOP, [((21.2 + EDGE_S) / 2 - 21, EDGE_S - 21.2, 0)]),
    *lowwall("south_wall", (-42, 35), (42, 35), CREAM, PLATFORM, TOP, [(33, 3.4, -0.4), (57, 2.0, -0.6)]),
    *[{**wall(n, a, c, CREAM, height=2.4), "bottom": -3} for n, a, c in (
        ("barber_west", [-12, 35], [-12, 42]), ("barber_east", [0, 35], [0, 42]), ("barber_south", [-12, 42], [0, 42]),
        ("lantern_west", [8, 35], [8, 42]), ("lantern_east", [22, 35], [22, 42]), ("lantern_south", [8, 42], [22, 42]))],
    *[{**wall(n, a, c, "subway_brick", height=TOP), "bottom": BED} for n, a, c in (
        ("shop_west", [-78, 13], [-78, 37]), ("shop_south", [-78, 37], [-42, 37]), ("shop_north", [-78, 13], [-42, 13]))],
    {**wall("shop_east", [-42, 13], [-42, 17], CREAM, [door("catwalk_door", 2)], height=TOP), "bottom": BED},
    # The junction and the far stations.
    {**wall("junction_north", [50, 21], [70, 21], "subway_brick", height=TOP), "bottom": BED},
    {**wall("junction_south", [42, 30.4], [70, 30.4], "subway_brick", height=TOP), "bottom": BED},
    {**wall("ghost_north", [170, 37], [200, 37], GRIMY, height=2.4), "bottom": PLATFORM},
    {**wall("ghost_west", [170, 37], [170, 42], GRIMY, height=2.4), "bottom": PLATFORM},
    {**wall("ghost_east", [200, 37], [200, 42], GRIMY, height=5.5), "bottom": PLATFORM},
    {**wall("ghost_south", [170, 47.5], [200, 47.5], GRIMY, height=2.4), "bottom": BED},
    {**wall("crossing_north", [200, 42], [226, 42], "subway_brick", height=5.5), "bottom": BED},
    *lowwall("terminus_north", (244, 34), (290, 34), CREAM, PLATFORM, TOP, [(23, 6.0, 0)]),
    {**wall("terminus_west", [244, 34], [244, 42], CREAM, height=TOP), "bottom": PLATFORM},
    {**wall("terminus_south", [244, 47.5], [290, 47.5], CREAM, height=TOP), "bottom": BED},
    {**wall("terminus_east", [290, 34], [290, 47.5], CREAM, height=TOP), "bottom": BED},
    *[{**wall(n, a, c, CREAM, height=5.6), "bottom": PLATFORM} for n, a, c in (
        ("rotunda_west", [259, 19], [259, 34]), ("rotunda_east", [275, 19], [275, 34]), ("rotunda_north", [259, 19], [275, 19]))],
]

props, lights = [], []
shapes.build(props, lights)
things.build(props, lights)
for area in Area.all.values():
    props.append(area.place())
props += basement_stairs(-7)

wprops("subway", {**shapes.KINDS, **things.KINDS, **{"subway_set_" + a.id: a.prop() for a in Area.all.values()}}, apart=True)
basement_floor(
    "basement_subway", TOP, rooms, walls, props, lights, light_detail=0.75,
    stairs=[
        stairs("flight_west", -18.8, 15, -90, 2.9, 3.0, 4.8, STONE, y=-3, rail=IRON, rails="none"),
        stairs("flight_east", 18.8, 15, 90, 2.9, 3.0, 4.8, STONE, y=-3, rail=IRON, rails="none"),
        stairs("bridge_west", -6.0, 33.9, -90, 1.8, 3.0, 4.8, "subway_planks", y=-3, rail=IRON, rails="right"),
        stairs("bridge_east", 6.0, 33.9, 90, 1.8, 3.0, 4.8, "subway_planks", y=-3, rail=IRON, rails="left"),
        stairs("shop_steps_north", -43.68, 20, -90, 1.8, 1.1, 1.58, STONE, y=-4.1, rail=IRON),
        stairs("shop_steps_south", -43.68, 32, -90, 1.8, 1.1, 1.58, STONE, y=-4.1, rail=IRON),
        stairs("pit_steps_east", -59.005, 27.95, -90, 1.3, 1.3, 2.0, STONE, y=-5.4, rails="none"),
        stairs("pit_steps_west", -73.995, 27.95, 90, 1.3, 1.3, 2.0, STONE, y=-5.4, rails="none"),
        stairs("catwalk_flight", -52.1, 14.3, -90, 1.4, 4.1, 5.9, "basement_plate", y=-4.1, rail=IRON, rails="left"),
    ],
    landings=[
        landing("bridge", [-1.2, 16.9, 1.2, 34.8], 0.002, "subway_planks"),
        landing("catwalk", [-46.2, 13.1, -42.1, 17.5], 0, "basement_plate"),
    ],
    rails=[
        rail("gallery_rail_a", [-13.9, 16.95], [-1.25, 16.95], IRON), rail("gallery_rail_b", [1.25, 16.95], [13.9, 16.95], IRON),
        rail("bridge_rail_a", [-1.15, 17], [-1.15, 32.9], IRON), rail("bridge_rail_b", [1.15, 17], [1.15, 32.9], IRON),
        rail("bridge_rail_c", [-1.2, 34.75], [1.2, 34.75], IRON),
        rail("catwalk_rail_a", [-46.15, 15.05], [-46.15, 17.45], IRON), rail("catwalk_rail_b", [-46.15, 17.45], [-42.1, 17.45], IRON),
    ])

if __name__ == "__main__":
    views(things.VIEWS, "basement_subway_")
    print(len(rooms), "rooms", len(walls), "walls", len(props), "props", len(lights), "lights")
