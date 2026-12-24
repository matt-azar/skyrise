#!/usr/bin/env python3
"""Lays out Evening Acres on levels 70 and 71: a street of model homes under a painted sky.

  tools/floors/suburb.py && scripts/generate --floor=suburb

The two houses that open are one plan, written once in house() as the west one stands and
turned half round for the east one. The props come from suburb_props.py.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from floor_kit import *
import suburb_props

LIFT = 3.0 # The houses are a little less than full size, so upstairs is lower than a storey.
UP = 2.4
TRIM = "#f3f0e7 r0.5"
PLY = "suburb_ply"
WARM = "#ffd2a0"

rooms, walls, lights = [], [], []
props = [P("town", "suburb_town", 0, 0), P("sky", "suburb_sky", 0, 0)] # First, since the rest asks the town.


def ext(id, a, c, outer, inner, out, openings=(), tall=(3.0, 2.6), storey=0, ends=(0, 0)):
    """An outside wall: siding, and the room's own wall behind it with the same holes. `out` points outdoors."""
    ox, oz = out
    n = math.hypot(c[0] - a[0], c[1] - a[1])
    dx, dz = (c[0] - a[0]) / n, (c[1] - a[1]) / n
    inside = [{**o, "kind": "gap"} if o["kind"] == "window" else o for o in openings]
    outside = [{**o, "kind": "gap"} if o["kind"] == "door" else o for o in openings]
    start = [a[0] - dx * ends[0], a[1] - dz * ends[0]]
    stop_at = [c[0] + dx * ends[1], c[1] + dz * ends[1]]
    outside = [{**o, "at": rn(o["at"] + ends[0])} for o in outside]
    made = [wall(id + "_out", [rn(start[0] + ox * 0.04), rn(start[1] + oz * 0.04)], [rn(stop_at[0] + ox * 0.04), rn(stop_at[1] + oz * 0.04)], outer, outside or None, thickness=0.08, height=tall[0]),
            wall(id + "_in", [rn(a[0] - ox * 0.05), rn(a[1] - oz * 0.05)], [rn(c[0] - ox * 0.05), rn(c[1] - oz * 0.05)], inner, inside or None, thickness=0.1, height=tall[1])]
    return on(storey, *made)


def window(id, at, w=1.2, sill=0.75, h=1.35): return {"id": id, "kind": "window", "at": at, "width": w, "height": h, "sill": sill}
def hole(id, at, w, h, sill): return {"id": id, "kind": "gap", "at": at, "width": w, "height": h, "sill": sill}


def house(who, siding, flip):
    """`who` starts every id. The plan is the west house's: its front is at x = -11 and faces east."""
    def spot(x, z): return [rn(-x), rn(17 - z)] if flip else [rn(x), rn(z)]
    def rect(w, n, e, s):
        if flip: w, n, e, s = -e, 17 - s, -w, 17 - n
        return [rn(q) for q in (w, n, e, s)]
    def turn(yaw): return (yaw + 180) % 360 if flip else yaw
    def n(id): return f"{who}_{id}"
    def outward(x, z): return (-x, -z) if flip else (x, z)
    F, B, N, S = -11, -19.4, 3.6, 13.4 # Front, back, and the two ends.
    made_walls, made_rooms = [], []

    def inner(id, a, c, mat, openings=None, storey=0):
        made_walls.extend(on(storey, wall(n(id), spot(*a), spot(*c), mat, openings, thickness=0.1, height=UP if storey else 2.6)))

    def outer(id, a, c, mat, out, openings=(), storey=0, side=siding, ends=(0, 0)):
        made_walls.extend(ext(n(id), spot(*a), spot(*c), side, mat, outward(*out), openings, (2.55, UP) if storey else (3.0, 2.6), storey, ends))

    hall, cream, sprig, blue = "suburb_wall_hall", "suburb_wall", "suburb_wall_sprig", "suburb_wall_blue"
    front = lambda s: [window("north", 1.9, sill=0.7, h=1.3 if s else 1.4), *([window("middle", 4.9, sill=0.7, h=1.3)] if s else [gap("front_door", 4.4, 0.95, 2.1)]), window("south", 7.9, sill=0.7, h=1.3 if s else 1.4)]
    for s in (0, 1):
        k = ["", "up_"][s]
        outer(k + "front", (F, N), (F, S), hall, (1, 0), front(s), s, ends=(0.08, 0))
        side = [window("side", 2.2)] + ([door("back_door", 6.3)] if not s else [])
        outer(k + "side", (F, N), (B, N), cream if s else cream, (0, -1), side if not s else [window("side", 6.3, sill=0.7, h=1.3)], s, ends=(0, 0.08))
        made_walls.extend(on(s, wall(n(k + "far"), spot(F, S - 0.05), spot(B, S - 0.05), hall, [door("unmarked", 7.75, 1.0, 2.05)] if s and not flip else None, thickness=0.1, height=UP if s else 2.6)))
    outer("back", (B, S), (B, N), cream, (-1, 0))
    outer("up_back", (B, S), (B, N), blue, (-1, 0), [window("view", 7.9, 1.4, 0.8, 1.25)], 1)
    # Downstairs.
    inner("hall_north", (F, 7.35), (B, 7.35), hall, [gap("to_living", 1.5, 1.3, 2.15), gap("to_kitchen", 6.9, 1.0, 2.15)])
    inner("hall_south", (F, 9.65), (B, 9.65), hall, [gap("to_dining", 0.75, 0.95, 2.15), door("bath_door", 7.25, 0.95, 2.05)])
    inner("kitchen_wall", (-15.3, N), (-15.3, 7.35), cream, [gap("to_living", 2.1, 1.5, 2.15)])
    inner("bath_wall", (-15.3, 9.65), (-15.3, S), cream)
    # Upstairs.
    inner("up_hall_north", (F, 7.35), (B, 7.35), hall, [door("bed_front_door", 1.75, 0.95, 2.05), door("bed_back_door", 7.25, 0.95, 2.05)], 1)
    inner("up_hall_south", (F, 9.65), (B, 9.65), hall, [door("bed_side_door", 0.75, 0.95, 2.05), gap("passage", 7.75, 0.95, 2.15)], 1)
    inner("up_bed_wall", (-15.3, N), (-15.3, 7.35), "suburb_wall_star", None, 1)
    inner("up_bath_wall", (-15.3, 9.65), (-15.3, S), sprig, None, 1)
    inner("up_passage_wall", (-18.03, S), (-18.03, 9.65), hall, [door("up_bath_door", 1.9, 0.95, 2.05)], 1)

    c = "suburb_ceiling"
    made_rooms += [
        room(n("living"), rect(-15.3, N, F, 7.35), "suburb_carpet", c), room(n("kitchen"), rect(B, N, -15.3, 7.35), "suburb_lino", c),
        room(n("hall"), rect(B, 7.35, F, 9.65), "suburb_oak", c), room(n("dining"), rect(-15.3, 9.65, F, S), "suburb_carpet", c),
        room(n("bath"), rect(B, 9.65, -15.3, S), "suburb_tile_floor", c)]
    made_rooms += on(1, room(n("bed_front"), rect(-15.3, N, F, 7.35), "suburb_carpet_up", c, UP), room(n("bed_back"), rect(B, N, -15.3, 7.35), "suburb_carpet_up", c, UP),
        room(n("up_hall"), rect(B, 7.35, F, 9.65), "suburb_carpet_up", c, UP), room(n("bed_side"), rect(-15.3, 9.65, F, S), "suburb_carpet_up", c, UP),
        room(n("up_bath"), rect(-18.03, 9.65, -15.3, S), "suburb_tile_floor", c, UP), room(n("passage"), rect(B, 9.65, -18.03, S), "suburb_carpet_up", c, UP))
    rooms.extend(made_rooms)
    walls.extend(made_walls)
    wells.append(well(n("well"), rect(-16.85, 8.68, -12.2, 9.6), 0, 1, TRIM))
    flights.append(stairs(n("stairs"), *spot(-12.25, 9.13), turn(90), 0.9, LIFT, 4.6, "suburb_oak", runner="suburb_carpet_up", rail=TRIM, rails="right"))
    guard.extend(on(1, rail(n("rail_side"), spot(-12.15, 8.64), spot(-16.85, 8.64), TRIM), rail(n("rail_end"), spot(-12.15, 8.64), spot(-12.15, 9.6), TRIM)))

    def put(id, kind, x, z, yaw=0, y=None, storey=0, **more):
        props.extend(on(storey, P(n(id), kind, *spot(x, z), turn(yaw), y, **more)))
    suburb_props.furnish(put, who)
    return put


wells, flights, guard = [], [], []

# The house with the elevator in it: number 4, the model home and sales office.
BLUE, G = "suburb_siding_blue", "suburb_siding_blue"
hall, cream = "suburb_wall_hall", "suburb_wall"
walls += [
    wall("shaft_west", [-1.95, -2.2], [-1.95, 1.3], "suburb_wall", thickness=0.1, height=2.6), wall("shaft_east", [1.95, -2.2], [1.95, 1.3], "suburb_wall", thickness=0.1, height=2.6),
    wall("shaft_north", [-2, -2.2], [2, -2.2], "suburb_wall", thickness=0.1, height=2.6),
    wall("four_front", [-2.04, 1.3], [7.24, 1.3], BLUE, [gap("elevator", 2.04, 1.2, 2.2), window("sales_window", 4.79, 0.9, 0.8, 1.3), gap("sales_door", 6.04, 0.95, 2.1)], thickness=0.2, height=2.9),
    wall("four_front_in", [2, 1.17], [7.2, 1.17], cream, [hole("sales_window", 0.75, 0.9, 1.3, 0.8), door("sales_door", 2.0, 0.95, 2.1)], thickness=0.06, height=2.6),
    *ext("four_east", [7.2, 1.3], [7.2, -4.6], BLUE, cream, (1, 0), ends=(0.1, 0.08)),
    *ext("four_back", [7.2, -4.6], [-2, -4.6], BLUE, cream, (0, -1), [window("sales_back", 2.6, 1.6, 0.9, 1.2)]),
    # The garage.
    *ext("garage_front", [-7.2, 1.3], [-2.05, 1.3], BLUE, PLY, (0, 1), [gap("garage_door", 2.6, 2.7, 2.2)], (2.9, 2.7), ends=(0.08, 0)),
    *ext("garage_west", [-7.2, -4.6], [-7.2, 1.3], BLUE, PLY, (-1, 0), [window("garage_window", 3.0, 0.9, 1.1, 0.8)], (2.9, 2.7)),
    *ext("garage_back", [-2.05, -4.6], [-7.2, -4.6], BLUE, PLY, (0, -1), [door("garage_back_door", 3.9)], (2.9, 2.7)),
    wall("garage_inner", [-2.05, -4.6], [-2.05, 1.2], cream, [door("garage_way", 1.1, 0.95, 2.05)], thickness=0.1, height=2.7),
    # Upstairs.
    *on(1, wall("up_shaft_west", [-1.95, -2.2], [-1.95, 1.3], cream, thickness=0.1, height=UP), wall("up_shaft_east", [1.95, -2.2], [1.95, 1.3], cream, thickness=0.1, height=UP),
        wall("up_shaft_north", [-2, -2.2], [2, -2.2], cream, thickness=0.1, height=UP),
        wall("up_four_front", [-1.98, 1.3], [7.1, 1.3], hall, [gap("elevator", 1.98, 1.2, 2.2), gap("design_way", 5.5, 1.1, 2.1), gap("stair_way", 8.58, 0.9, 2.1)], thickness=0.2, height=UP),
        wall("up_stair_wall", [6.05, -3.4], [6.05, 1.2], cream, thickness=0.1, height=UP)),
    *ext("up_four_east", [7.2, 2.9], [7.2, -4.6], BLUE, cream, (1, 0), [window("porch_side", 0.8, 0.9, 0.7, 1.3)], (2.55, UP), 1, ends=(0.08, 0.08)),
    *ext("up_four_back", [7.2, -4.6], [-2, -4.6], BLUE, cream, (0, -1), [window("design_back", 2.6, 1.6, 0.7, 1.3)], (2.55, UP), 1),
    *ext("up_four_west", [-2, -4.6], [-2, 2.9], BLUE, cream, (-1, 0), [window("porch_side", 6.7, 0.9, 0.7, 1.3)], (2.55, UP), 1, ends=(0.08, 0.08)),
    *ext("up_porch_front", [-2, 2.9], [7.2, 2.9], BLUE, hall, (0, 1), [window(f"pane_{i + 1}", rn(1.0 + i * 1.44), 1.1, 0.7, 1.3) for i in range(6)], (2.55, UP), 1),
]
rooms += [
    room("court", [-11, 2.9, 11, 13.6], "suburb_ground", "none", 7.7),
    room("sales", [2, -4.6, 7.2, 1.3], "suburb_carpet", "suburb_ceiling"), room("back_office", [-2, -4.6, 2, -2.2], "suburb_lino", "suburb_ceiling"),
    room("garage", [-7.2, -4.6, -2, 1.3], "suburb_concrete", PLY, 2.7),
    room("porch", [-2, 1.3, 7.2, 2.9], "suburb_deck", "suburb_beadboard"),
    room("drive", [-11, 1.3, -2, 2.9], "suburb_ground", "none", 7.7), room("east_walk", [7.2, -4.6, 11, 2.9], "suburb_ground", "none", 7.7),
    room("west_walk", [-11, -4.6, -7.2, 1.3], "suburb_ground", "none", 7.7),
    room("west_yard", [-20, -15, -7.2, -4.6], "suburb_ground", "none", 7.7), room("west_side", [-20, -4.6, -11, 3.6], "suburb_ground", "none", 7.7),
    room("mid_yard", [-7.2, -15, 7.2, -4.6], "suburb_ground", "none", 7.7),
    room("east_yard", [7.2, -15, 20, -4.6], "suburb_ground", "none", 7.7), room("east_side", [11, -4.6, 20, 3.6], "suburb_ground", "none", 7.7),
    *on(1, room("sunporch", [-2, 1.3, 7.2, 2.9], "suburb_carpet_up", "suburb_beadboard", UP), room("design", [2, -4.6, 7.2, 1.3], "suburb_carpet_up", "suburb_ceiling", UP),
        room("samples", [-2, -4.6, 2, -2.2], "suburb_carpet_up", "suburb_ceiling", UP),
        room("in_the_wall", [-19.3, 13.4, -18.2, 13.6], "suburb_deck", PLY, 2.4), room("behind_the_sky", [-20, 13.6, 20, 15], "suburb_deck", "#1b1b1d r0.9", 4.6)),
]
wells.append(well("four_well", [6.15, -3.35, 7.1, 1.15], 0, 1, TRIM))
flights.append(stairs("four_stairs", 6.63, -3.3, 180, 0.9, LIFT, 4.4, "suburb_oak", runner="suburb_carpet_up", rail=TRIM, rails="right"))
guard += on(1, rail("four_rail", [6.1, -3.4], [7.1, -3.4], TRIM))

# The outside of the building. Only one window in it is ever seen through.
walls += [
    wall("facade_north", [-20, -15], [20, -15], "metal_dark", thickness=0.3, height=7.7), wall("facade_south", [-20, 15], [20, 15], "metal_dark", thickness=0.3, height=7.7),
    wall("facade_west", [-20, -15], [-20, 15], "metal_dark", [window("city", 20.5, 1.7, 3.6, 1.6)], thickness=0.3, height=7.7),
    wall("facade_east", [20, -15], [20, 15], "metal_dark", thickness=0.3, height=7.7),
    # The boards the sky is painted on. The paint itself is a prop, seen only from the street.
    wall("sky_boards", [-19.9, 13.62], [19.9, 13.62], PLY, thickness=0.08, height=2.9),
    {**wall("sky_boards_up", [-19.9, 13.62], [19.9, 13.62], PLY, [gap("unmarked", 1.15, 1.0, 2.05), hole("knothole_west", 13.4, 0.24, 0.2, 1.52), hole("knothole", 19.55, 0.26, 0.2, 1.5), hole("knothole_east", 27.0, 0.24, 0.2, 1.52)], thickness=0.08, height=4.7), "storey": 1},
]

house("w", "suburb_siding_butter", False)
house("e", "suburb_siding_mint", True)
suburb_props.street(props, on)

props.append({"id": "liminal_balloon", "kind": "liminal_balloon", "at": [0, 0], "set": {"spots": [[4.9, -2, 0], [-14.4, 6.2, 0], [6.2, 2.1, 0], [12.2, 12.6, 1], [10, 14.3, 1]]}})
wfloor("suburb", 2.6, rooms, walls, props, lights, None, wells=wells, stairs=flights, rails=guard)
stop(70, "Evening Acres", "suburb")
stop(71, "Evening Acres, upstairs", "suburb", 1)
B = R / "data/building.json"
text = B.read_text()
B.write_text(re.sub(r'("level": 71.*?"storey": 1)( })', r'\1, "lift": 3.0\2', text) if '"level": 71' in text and '"lift": 3.0' not in text else text)


def view(name, level, x, z, yaw, pitch=-4, y=1.67, **more):
    return {"name": "suburb_" + name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **more}


views([
    view("arrival", 70, 0, 1.6, 180, 3), view("street", 70, 3.4, 12.2, 22, 4), view("phase_two", 70, -18.6, -8.1, -88, 2),
    view("living", 70, -11.6, 6.9, 62, -8), view("kitchen", 70, -15.6, 7.0, 55, -12), view("behind_the_sky", 71, 14, 14.3, 88, 0),
], "suburb_")
