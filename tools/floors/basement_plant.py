#!/usr/bin/env python3
"""Lays out the machine halls, B5 (storey 0) and B4 (storey 1): rooms, what stands in them and the lights.

  tools/floors/basement_plant.py && scripts/generate --floor=basement_plant

The props come from basement_plant_props.py.
"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import basement_plant_props
from basement_kit import *

TILE, BRICK, PLATE, CONCRETE = "plant_wall", "basement_brick", "basement_plate", "basement_concrete"
WARM, COLD, AMBER = "#ffd6a0", "#dfe8d8", "#ffb066"
HALL = 8.0 # The great halls reach this far above B4.
rooms, walls, props, lights, wells, flights, rails = [], [], [], [], [], [], []


def up(*items):
    return on(1, *items)


def put(id, kind, x, z, yaw=0, y=None, storey=0, **k):
    props.extend(on(storey, P(id, "plant_" + kind, x, z, yaw, y, **k)))


def lamp(id, x, z, ceiling, e=1.0, r=7, storey=0, rep=None, c=WARM, kind="lamp"):
    """An enamel shade on a stem, with a baked light in it."""
    drop = {"lamp": .72, "lamp_long": 1.96, "lamp_hall": 1.56}[kind]
    put(id, kind, x, z, y=ceiling - drop, storey=storey, rep=rep)
    lights.extend(on(storey, Lt(id, x, z, ceiling - drop + .06, (.12, .12), e, r, c, rep=rep)))


def sconce(id, x, z, yaw, storey=0, y=2.0, e=.35, r=4.5):
    put(id, "sconce", x, z, yaw, y, storey)
    a = math.radians(yaw)
    lights.extend(on(storey, Lt(id, x + math.sin(a) * .35, z + math.cos(a) * .35, y + .3, e=e, r=r, c=AMBER, panel=False)))


def sign(id, x, z, yaw, text, y=2.45, storey=0, under="", wide=1.6, style="green"):
    put(id, "sign", x, z, yaw, y, storey, text=text, under=under, wide=wide, look=style)


def paper(id, x, z, yaw, text, y, storey=0, standing=False):
    props.extend(on(storey, P(id, "document", x, z, yaw, y, text="basement_plant/" + text, **({"standing": True, "fixed": True} if standing else {}))))


def rail(id, a, c, storey=1):
    rails.extend(on(storey, {"id": id, "from": a, "to": c, "material": "#1d4537 r0.32"}))


basement_plant_props.P1["plant_lamp_hall"] = basement_plant_props.lamp_shade(1.2)
basement_plant_props.P1["plant_pilaster_upper"] = basement_plant_props.pilaster(8, .6)
basement_plant_props.write()

# --- Rooms
rooms += [
    room("entry", [-8, 1.3, 8, 12], "plant_checker", "plant_cream"),
    room("generators", [-12, 12, 26, 34], "plant_checker", "plant_cream"),
    room("valves", [-20, -5.5, -8, 12], "plant_quarry", CONCRETE),
    room("feed_pumps", [-20, 12, -12, 34], "plant_quarry", CONCRETE),
    room("boilers", [-44, -6, -20, 34], "basement_floor", CONCRETE),
    room("coal", [-44, -30, -20, -6], "basement_floor", CONCRETE),
    room("chillers", [-20, -30, 12, -5.5], "plant_quarry", CONCRETE),
    room("workshop", [8, -5.5, 26, 12], "plant_quarry", CONCRETE),
    room("stores", [12, -30, 20, -5.5], "basement_floor", CONCRETE),
    room("unknown", [20, -30, 46, -8], "basement_rock", "basement_rock"),
    room("east_tunnel", [34, -8, 38, 12], "basement_floor", CONCRETE, 3.0),
    room("batteries", [26, 12, 40, 34], "plant_quarry", CONCRETE),
] + up(
    room("landing", [-8, 1.3, 8, 12], "plant_checker", "plant_cream"),
    room("gallery", [-12, 12, 26, 34], PLATE, "plant_cream", HALL),
    room("shift", [-20, -5.5, -8, 12], "plant_quarry", CONCRETE, 3.4),
    room("link", [-20, 12, -12, 16], PLATE, CONCRETE, 3.0),
    room("control", [-20, 16, -12, 34], "plant_checker", "plant_cream", 3.4),
    room("boiler_tops", [-44, -6, -20, 34], PLATE, CONCRETE, HALL),
    room("coal_walk", [-44, -30, -20, -6], PLATE, CONCRETE, 5.5),
    room("chiller_walk", [-20, -30, -8, -5.5], PLATE, CONCRETE, 5.0),
    room("hoists", [-8, -20, 12, -5.5], "plant_quarry", CONCRETE, 5.0),
    room("chief", [-8, -27.5, 12, -20], "hotel_parquet", "plant_cream", 3.2),
    room("north_tunnel", [-8, -30, 20, -27.5], PLATE, CONCRETE, 2.7),
    room("cross_tunnel", [12, -27.5, 15, -5.5], PLATE, CONCRETE, 2.7),
    room("mess", [8, -5.5, 16, 12], "plant_quarry", CONCRETE, 3.2),
    room("bunks", [16, -5.5, 26, 12], "hotel_parquet", CONCRETE, 3.0),
    room("balcony", [20, -30, 46, -8], "basement_rock", "basement_rock", 6.0),
)

# --- Walls of B5
FULL = 4.0
low = lambda id, a, c, m, o=None: wall(id, a, c, m, sorted(o, key=lambda g: g["at"]) if o else None, height=FULL)
walls += [
    *basement_core(-5, TILE, FULL),
    low("n0", [-44, -30], [20, -30], BRICK), low("n0_east", [20, -30], [46, -30], BRICK, [gap("far_5", 10, 1.2, 2.2)]),
    low("s0", [-44, 34], [-20, 34], BRICK), low("s0_mid", [-20, 34], [40, 34], TILE), low("w0", [-44, -30], [-44, 34], BRICK),
    low("coal_boilers", [-44, -6], [-20, -6], BRICK, [gap("way", 17, 4, 3.4)]),
    low("chill_south", [-20, -5.5], [-8, -5.5], TILE, [gap("way", 6, 1.8, 2.5)]),
    low("shop_north", [8, -5.5], [26, -5.5], TILE, [door("stores_door", 6)]),
    low("unknown_south", [20, -8], [46, -8], BRICK, [gap("way", 16, 1.6, 2.3)]),
    low("gen_north_west", [-20, 12], [-12, 12], TILE, [gap("way", 4, 1.8, 2.5)]),
    low("gen_north", [-12, 12], [26, 12], TILE, [gap("entry_way", 12, 6, 3.2), gap("shop_way", 29, 3, 3.0)]),
    low("battery_north", [26, 12], [40, 12], TILE, [gap("way", 10, 1.6, 2.3)]),
    low("x_coal", [-20, -30], [-20, -5.5], BRICK, [gap("way", 10, 1.5, 2.3)]),
    low("x_boilers", [-20, -5.5], [-20, 34], TILE, [gap("valve_way", 9.5, 2.4, 2.8), gap("feed_way", 31.5, 2.4, 2.8)]),
    low("x_feed", [-12, 12], [-12, 34], TILE, [gap("way", 14, 2.4, 2.8)]),
    low("x_valves", [-8, 1.3], [-8, 12], TILE, [gap("way", 1.9, 2, 2.6)]),
    low("x_shop", [8, 1.3], [8, 12], TILE, [gap("way", 1.9, 2.2, 2.6)]),
    low("x_stores", [12, -30], [12, -5.5], TILE, [gap("way", 3, 1.6, 2.4)]),
    low("x_unknown", [20, -30], [20, -5.5], BRICK, [gap("way", 13, 1.6, 2.3)]),
    low("x_shop_east", [26, -5.5], [26, 12], TILE), low("x_battery", [26, 12], [26, 34], TILE, [gap("way", 12, 2.0, 2.6)]),
    low("tunnel_west", [34, -8], [34, 12], BRICK), low("tunnel_east", [38, -8], [38, 12], BRICK),
    low("battery_east", [40, 12], [40, 34], TILE), low("unknown_east", [46, -30], [46, -8], BRICK),
]
# --- Walls of B4
hi = lambda id, a, c, m, h, o=None: wall("up_" + id, a, c, m, sorted(o, key=lambda g: g["at"]) if o else None, height=h)
panes = lambda a, c, count: [{"id": f"pane_{i + 1}", "kind": "window", "at": a + (c - a) * (i + .5) / count, "width": 2.7, "height": 2.2, "sill": .95} for i in range(count)]
walls += up(
    hi("n", [-44, -30], [-20, -30], BRICK, 5.5, [gap("far_3", 6, 1.2, 2.2)]), hi("n_mid", [-20, -30], [20, -30], TILE, 5.0), hi("n_east", [20, -30], [46, -30], BRICK, 6.0),
    hi("s_west", [-44, 34], [-20, 34], BRICK, HALL), hi("s", [-20, 34], [26, 34], TILE, HALL),
    hi("w", [-44, -30], [-44, 34], BRICK, HALL), hi("coal_boilers", [-44, -6], [-20, -6], BRICK, HALL, [gap("way", 11, 1.4, 2.3)]),
    hi("tunnel_south", [-8, -27.5], [20, -27.5], BRICK, 3.4, [door("chief_door", 4), gap("cross", 21.5, 1.6, 2.3)]),
    hi("chief_south", [-8, -20], [12, -20], TILE, 5.0, [door("hoist_door", 15.3)]),
    hi("chill_south", [-20, -5.5], [-8, -5.5], TILE, 5.0, [door("shift_door", 8)]),
    hi("mess_north", [8, -5.5], [26, -5.5], TILE, 5.0, [gap("cross", 5.5, 1.4, 2.3)]),
    hi("unknown_south", [20, -8], [46, -8], BRICK, 6.0),
    hi("gen_north", [-20, 12], [26, 12], TILE, HALL, [gap("shift_way", 4, 1.6, 2.4), gap("landing_way", 20, 8, 3.0), gap("mess_way", 32, 1.8, 2.4), door("bunk_door", 43)]),
    hi("control_north", [-20, 16], [-12, 16], TILE, 3.4, [door("control_door", 1.6)]),
    hi("x_coal", [-20, -30], [-20, -5.5], BRICK, 5.5, [gap("way", 1.6, 1.4, 2.3)]),
    hi("x_boilers", [-20, -5.5], [-20, 34], TILE, HALL, [gap("way", 19.5, 1.8, 2.5), *panes(23.2, 36.0, 4)]),
    hi("x_gallery", [-12, 12], [-12, 34], TILE, HALL, [gap("way", 1.7, 1.8, 2.5), *panes(5.0, 21.2, 5)]),
    hi("x_hoists", [-8, -30], [-8, -5.5], TILE, 5.0, [gap("tunnel_way", 1.25, 1.2, 2.2), door("hoist_way", 23.2)]),
    hi("x_shift", [-8, 1.3], [-8, 12], TILE, 3.75, [gap("way", 5.7, 2.0, 2.6)]),
    hi("x_mess", [8, 1.3], [8, 12], TILE, 3.75, [gap("way", 5.7, 2.0, 2.6)]),
    hi("x_cross_west", [12, -27.5], [12, -5.5], TILE, 5.0, [door("hoist_east", 18.5)]), hi("x_cross_east", [15, -27.5], [15, -5.5], BRICK, 2.8),
    hi("x_bunks", [16, -5.5], [16, 12], TILE, 3.2, [door("bunk_way", 8.5)]),
    hi("x_unknown", [20, -30], [20, -8], BRICK, 6.0, [gap("way", 1.25, 1.2, 2.2)]),
    hi("x_east", [26, -5.5], [26, 34], TILE, HALL), hi("unknown_east", [46, -30], [46, -8], BRICK, 6.0)) + basement_core(-4, TILE, 5.0, 1)

# --- Openings between the storeys
wells += [well("coal_west", [-44, -27, -34, -6], 0, 1, "plant_iron"), well("coal_east", [-32, -27, -20, -6], 0, 1, "plant_iron"),
          well("boilers_west", [-44, -6, -34, 34], 0, 1, "plant_iron"), well("boilers_north", [-32, -6, -20, 13], 0, 1, "plant_iron"), well("boilers_south", [-32, 15, -20, 34], 0, 1, "plant_iron"),
          well("generators", [-9, 15, 20, 34], 0, 1, "plant_enamel"), well("chillers", [-17.5, -27, -8, -8], 0, 1, "plant_iron"), well("unknown", [23, -30, 46, -8], 0, 1, "plant_iron")]
step = lambda id, x, z, yaw, width=1.8: stairs(id, x, z, yaw, width, 4, 6.2, PLATE, rail="#1d4537 r0.32")
flights += [step("up_gallery", -2.797, 16.2, 90), step("up_switches", 13.797, 32.6, -90), step("up_boilers", -25.797, 9.5, 90, 1.5), step("up_chillers", -11.297, -9.3, 90, 1.5), step("up_balcony", 29.197, -9.3, 90, 1.5)] # The last riser stands 3 mm in front of the well's edge.
for id, a, c in [("coal_1", [-44, -27], [-34, -27]), ("coal_2", [-34, -27], [-34, -6]), ("coal_3", [-32, -27], [-32, -6]), ("coal_4", [-32, -27], [-20, -27]),
                 ("boil_1", [-34, -6], [-34, 34]), ("boil_2", [-32, -6], [-32, 8.7]), ("boil_3", [-32, 10.3], [-32, 13]), ("boil_4", [-32, 13], [-20, 13]), ("boil_5", [-32, 15], [-20, 15]), ("boil_6", [-32, 15], [-32, 34]),
                 ("gen_1", [-9, 15], [20, 15]), ("gen_2", [-9, 17.15], [-9, 34]), ("gen_3", [20, 15], [20, 31.65]),
                 ("chill_1", [-17.5, -27], [-8, -27]), ("chill_2", [-17.5, -27], [-17.5, -10.1]), ("chill_3", [-17.5, -8], [-8, -8]), ("unk_1", [23, -30], [23, -10.1])]:
    rail(id, a, c)

props += [*basement_stairs(-5), *basement_stairs(-4, 1)]
put("works", "works", 0, 1.6)

# --- B5: the entry
for i, (x, z, yaw) in enumerate([(-7.88, 4.9, 90), (-7.88, 11.4, 90), (7.88, 4.9, -90), (7.88, 11.4, -90), (-3.4, 11.88, 180), (3.4, 11.88, 180)]):
    put(f"entry_pilaster_{i + 1}", "pilaster_low", x, z, yaw)
put("mural_west", "mural", -7.88, 8.15, 90, .95, scale=.78)
put("mural_east", "mural", 7.88, 8.15, -90, .95, scale=.78)
put("entry_benches", "bench", -7.4, 8.15, 90)
put("entry_bench_east", "bench", 7.4, 8.15, -90)
sconce("entry_sconce_1", -1.7, 1.42, 0), sconce("entry_sconce_2", 1.9, 1.42, 0), sconce("entry_sconce_3", -6.6, 11.88, 180), sconce("entry_sconce_4", 6.6, 11.88, 180)
lamp("entry_lamps", -4, 6.6, 3.75, .8, 7, rep=(2, 1, 8, 0))
put("entry_medallion", "medallion", 0, 7.2)
sign("sign_generators", 0, 11.88, 180, "GENERATOR HALL", 3.28, wide=2.4)
sign("sign_shop", 7.88, 3.2, -90, "WORKSHOP", 2.7), sign("sign_valves", -7.88, 3.2, 90, "VALVES  BOILERS", 2.7)
sign("sign_vault", -4.6, 1.42, 0, "STAIRS DOWN", 2.4, wide=1.3, style="black")
paper("doc_directory", 3.6, 1.42, 0, "directory", 1.55, standing=True)
props += [P("torch_entry", "basement_torch", -6.4, 1.42, y=1.4), P("em_entry", "basement_emergency", 6.4, 1.42, y=2.4)]

# --- B5: generator hall
put("engine_1", "engine", -.5, 21, 180, number=1), put("engine_2", "engine", 12.5, 21, 180, number=2), put("turbine", "turbine", 1.5, 29.4, 180)
put("guard_1", "guard", -6.8, 18.8, rep=(5, 1, 2.02, 0)), put("guard_2", "guard", 6.2, 18.8, rep=(5, 1, 2.02, 0))
put("guard_3", "guard", -6.8, 24.75, rep=(5, 1, 2.02, 0)), put("guard_4", "guard", 6.2, 24.75, rep=(5, 1, 2.02, 0))
put("gen_columns", "column", -10, 14.6, rep=(2, 1, 4.6, 0)), put("gen_columns_mid", "column", 4.6, 14.6, rep=(4, 1, 5.0, 0)), put("gen_columns_east", "column", 20.35, 18.2, rep=(1, 3, 0, 5.0))
put("gen_pilasters", "pilaster", -5.6, 33.88, 180, rep=(5, 1, 6.333, 0)), put("gen_pilasters_north", "pilaster_upper", -5.65, 12.12, storey=1, rep=(2, 1, 11.3, 0)), put("gen_pilaster_ne", "pilaster_upper", 19, 12.12, storey=1)
put("rail_south", "rail_beam", -8.8, 33.6, y=8.6, rep=(6, 1, 6.333, 0)), put("rail_north", "rail_beam", -8.8, 12.4, y=8.6, rep=(6, 1, 6.333, 0))
put("trusses", "truss", -5.6, 23, y=10.7, rep=(5, 1, 6.333, 0))
lamp("gen_lamps", -8.8, 16.6, 12, 2.4, 15, rep=(6, 3, 6.333, 6.6), kind="lamp_hall")
put("gen_clock", "clock", -11.88, 24, 90, 9.6)
lamp("gen_under_north", -7.6, 13.4, 3.75, .5, 5, rep=(7, 1, 5, 0)), lamp("gen_under_east", 23.2, 18.5, 3.75, .6, 6, rep=(1, 3, 0, 5.5))
put("gen_marks", "mark", 10.4, 28.4, rep=(3, 1, 2.8, 0))
put("gen_drums", "drum", 25.3, 13.1, rep=(1, 3, 0, .75)), put("gen_drums_2", "drum", 24.6, 13.4, rep=(1, 2, 0, .75))
put("gen_vitrine", "vitrine", 22.3, 25.8, 90), paper("doc_model", 22.65, 25.35, 90, "model", .86)
put("gen_bench_seat", "bench", -11.6, 20, 90), put("gen_bench_seat_2", "bench", 25.6, 31, -90), put("gen_buckets", "fire_buckets", -3.6, 12.12), put("gen_buckets_2", "fire_buckets", 8.4, 12.12)
put("gen_shelves", "shelves", 25.55, 19.5, -90, rep=(1, 2, 0, 2.2)), put("gen_crates", "crate", 24.8, 27.6, 12)
put("gen_mess_cart", "ash_cart", -10.7, 31, 20), put("gen_poster", "poster", 25.88, 16.6, -90, 1.3, picture="hands"), put("gen_poster_2", "poster", -11.88, 17.3, 90, 1.3, picture="oil")
sign("sign_boilers", -11.88, 26, 90, "FEED PUMPS  BOILERS", 3.0, wide=2.4), sign("sign_battery", 25.88, 24, -90, "BATTERY ROOM", 2.85, wide=2), sign("sign_up_1", -2.6, 15.06, 180, "GALLERY  B4", 2.0, wide=1.4)
sign("sign_shop_2", 17, 12.12, 0, "WORKSHOP", 3.2, wide=2), sign("sign_lift", 0, 12.12, 0, "ELEVATOR", 3.4, wide=2), sign("sign_switch", 13.4, 31.55, 180, "SWITCHBOARD  B4", 2.1, wide=1.8)
props += [P("em_gen_1", "basement_emergency", -11.88, 21, 90, 2.6), P("em_gen_2", "basement_emergency", 6.2, 12.12, 0, 2.5), P("em_gen_3", "basement_emergency", 25.88, 29.4, -90, 2.5), P("em_gen_4", "basement_emergency", 7, 33.88, 180, 2.6), P("torch_gen", "basement_torch", 21.4, 12.12, 0, 1.4)]

# --- B5: valves
put("organ", "organ", -8.13, -2.1, -90), put("whistle", "whistle", -8.13, 8.6, -90)
put("valve_stands", "big_elbow", -16.6, -1.6), put("valve_stands_2", "big_elbow", -12.6, 5.6, 90), put("valve_stands_3", "big_elbow", -17.6, 8.6, 45), put("valve_risers", "riser", -19.88, -3.4, 90, at=[0, 1.5, .56], size=.56), put("valve_riser_2", "riser", -10.6, 11.88, 180, at=[0, 1.5, .56], size=.56)
put("valve_pipes", "pipes", -18, 4, rep=(3, 1, 4, 0)), put("valve_pipes_2", "pipes", -18, -3.5, rep=(3, 1, 4, 0)), put("valve_pipes_3", "pipes", -18, 9.6, rep=(3, 1, 4, 0))
put("valve_chair", "chair", -9.4, 6.2, -120), paper("doc_tune", -8.12, 1.0, -90, "tune", 1.5, standing=True)
lamp("valve_lamps", -17, 1.2, 3.75, .75, 6, rep=(2, 2, 6, 6.6))
sign("sign_valve_boilers", -19.88, 4, 90, "BOILERS", 3.05), sign("sign_valve_chill", -14, -5.38, 0, "COLD WATER", 2.75), sign("sign_valve_feed", -16, 11.88, 180, "FEED PUMPS", 2.75), sign("sign_valve_lift", -8.12, 3.2, -90, "ELEVATOR", 2.8)
props += [P("em_valves", "basement_emergency", -12, 11.88, 180, 2.5)]

# --- B5: feed pumps
put("feed_pumps", "feed_pump", -16, 15.4, rep=(1, 4, 0, 2.7)), put("feed_tanks", "tank", -17.9, 30.6), put("feed_tanks_2", "tank", -14.2, 31.4)
lamp("feed_lamps", -18.4, 17, 3.75, .55, 5.5, rep=(2, 3, 4.9, 6.2))
put("feed_can", "oil_can", -12.2, 23.2, -90, 1.1), put("feed_poster", "poster", -19.88, 21, 90, 1.3, picture="water"), sign("sign_feed_gen", -12.12, 26, -90, "GENERATOR HALL", 3.0, wide=2), sign("sign_feed_boil", -19.88, 26, 90, "BOILERS", 3.0)
props += [P("em_feed", "basement_emergency", -16, 33.88, 180, 2.5), P("torch_feed", "basement_torch", -12.12, 28.2, -90, 1.4)]

# --- B5: boilers
for i in range(5):
    put(f"boiler_{i + 1}", "boiler", -36, -1.6 + 6.7 * i, 90, number=i + 1)
put("flues", "flue", -41.6, -2.6, y=6.3, rep=(1, 6, 0, 6.4)), put("steam_main", "main", -40.4, -2.6, 90, 7.2, rep=(1, 6, 0, 6)), put("steam_main_east", "main", -36.6, 16.6, y=8.2, rep=(3, 1, 6, 0))
put("boiler_columns", "column", -31.7, -3.4, rep=(1, 2, 0, 5.6)), put("boiler_columns_2", "column", -31.7, 14.6, rep=(1, 3, 0, 7.4)), put("boiler_columns_3", "column", -24, 14.7)
put("fan_1", "draft_fan", -22.2, -3.4, -90, sound_name="loop_plant_chiller", dry=True), put("fan_2", "draft_fan", -22.2, 30.6, -90, sound_name="loop_plant_chiller")
put("stokers_bench", "stoker_bench", -20.5, 19.6, -90), put("stokers_bench_2", "stoker_bench", -29.4, 14, 90)
put("ash_carts", "ash_cart", -30.2, 8.6, 15), put("ash_cart_2", "ash_cart", -27, 31.4, 80), put("boiler_barrow", "barrow", -29.6, 21.4, 200), put("boiler_barrow_2", "barrow", -30.4, 2.2, 60)
put("boiler_pile", "coal_heap", -29.6, 27.4, size=[4.4, 1.5, 4.4], shape_seed=3), put("boiler_pile_2", "coal_heap", -28.6, -3.0, size=[4, 1.3, 3.4], shape_seed=5)
put("shovels", "shovels", -20.12, 23.0, -90), put("boiler_rakes", "rake_rack", -20.12, 9.2, -90), put("boiler_risers", "riser", -20.12, 1.4, -90, at=[0, 1.5, .56], size=.56), put("boiler_risers_2", "riser", -20.12, 12, -90, at=[0, 1.5, .56], size=.56)
put("boiler_buckets", "fire_buckets", -20.12, 6.6, -90), put("boiler_poster", "poster", -20.12, 21.2, -90, 1.3, picture="eyes")
lights += [Lt(f"boiler_top_{i + 1}", -38.4, -1.6 + 6.7 * i, 6.6, e=.9, r=8, c=AMBER, panel=False) for i in range(5)]
lamp("boiler_lamps", -30.5, 1, 12, 2.0, 14, rep=(2, 4, 7, 8.6), kind="lamp_hall"), lamp("boiler_front_lamps", -33, 1.8, 3.75, .7, 6, rep=(1, 5, 0, 6.7))
sign("sign_coal", -27, -5.88, 0, "COAL BUNKER", 3.5, wide=2.2, style="black"), sign("sign_boiler_valves", -20.12, 4, -90, "ELEVATOR", 3.0), sign("sign_boiler_feed", -20.12, 26, -90, "GENERATOR HALL", 3.0, wide=2)
sign("sign_boiler_up", -25.7, 8.55, 180, "CATWALK  B4", 2.0, wide=1.5)
props += [P("em_boiler_1", "basement_emergency", -20.12, 16, -90, 2.6), P("em_boiler_2", "basement_emergency", -31, -5.88, 0, 2.6), P("em_boiler_3", "basement_emergency", -30, 33.88, 180, 2.6), P("torch_boiler", "basement_torch", -20.12, 24.3, -90, 1.4)]
paper("doc_boiler_rules", -20.12, 13.4, -90, "firing", 1.55, standing=True)

# --- B5: coal
put("coal_heap_west", "coal_heap", -39.4, -17, size=[9, 4.6, 18], shape_seed=1), put("coal_heap_east", "coal_heap", -25.4, -25.2, size=[9.6, 3.2, 8.4], shape_seed=2)
put("coal_barrow", "barrow", -30.6, -19, 110), put("coal_shovels", "shovels", -30.4, -6.12, 180), put("coal_columns", "column", -31.7, -24, rep=(1, 3, 0, 7.4))
lamp("coal_lamps", -28, -11, 9.5, 1.9, 14, rep=(1, 2, 0, -10), kind="lamp_long"), lamp("coal_lamp_west", -38, -12, 9.5, 1.9, 14, kind="lamp_long")
sign("sign_coal_chill", -20.12, -20, -90, "COLD WATER", 2.6), sign("sign_coal_boil", -27, -6.12, 180, "BOILERS", 3.55), paper("doc_coal", -20.12, -17.6, -90, "coal_ticket", 1.5, standing=True)
props += [P("em_coal", "basement_emergency", -20.12, -14, -90, 2.6), P("em_coal_2", "basement_emergency", -33, -29.88, 0, 2.6)]

# --- B5: chillers and pumps
put("chiller_1", "chiller", -14.8, -18.6, sound_name="loop_plant_chiller", axle=[.1, 2.6, .7]), put("chiller_2", "chiller", -10.4, -18.6)
put("pumps", "pump", -3.2, -25.4, rep=(3, 1, 4.9, 0), axle=[.1, .85, 0], axis="x", sound_name="loop_plant_drill", volume=-22), put("pumps_2", "pump", -3.2, -19.4, 180, rep=(3, 1, 4.9, 0), axle=[.1, .85, 0], axis="x"), put("pumps_3", "pump", -3.2, -13, rep=(3, 1, 4.9, 0), axle=[.1, .85, 0], axis="x")
put("chill_tank", "tank", -6.2, -7.6), put("chill_tank_2", "tank", 9.8, -8.4)
put("chill_pipes", "pipes", -6, -21.2, rep=(5, 1, 4, 0)), put("chill_pipes_2", "pipes", -6, -15.4, rep=(5, 1, 4, 0)), put("chill_pipes_3", "pipes", -6, -10, rep=(5, 1, 4, 0)), put("chill_wall_pipes", "pipes_wall", -17.8, -29.88, rep=(7, 1, 4, 0))
lamp("chill_lamps", -4.5, -27.6, 3.75, .65, 6.2, rep=(3, 4, 6.2, 5.6), c=COLD), lamp("chill_high", -12.6, -23.5, 9, 1.3, 11, rep=(1, 2, 0, 11), kind="lamp_long", c=COLD)
lamp("chill_west", -18.8, -25, 3.75, .5, 5, rep=(1, 3, 0, 7), c=COLD)
put("chill_poster", "poster", 5, -5.62, 180, 1.3, picture="cold"), put("chill_bench", "bench", 2, -6.1, 180), put("chill_can", "oil_can", -8.7, -5.62, 180, 1.1)
sign("sign_chill_valves", -14, -5.62, 180, "VALVES  ELEVATOR", 2.75, wide=2), sign("sign_chill_stores", 11.88, -27, -90, "STORES", 2.65), sign("sign_chill_coal", -19.88, -20, 90, "COAL", 2.6), sign("sign_chill_up", -11.2, -10.2, 180, "PIPE GALLERY  B4", 2.0, wide=1.8)
props += [P("em_chill_1", "basement_emergency", -14, -29.88, 0, 2.9), P("em_chill_2", "basement_emergency", 11.88, -16, -90, 2.5), P("em_chill_3", "basement_emergency", 0, -5.62, 180, 2.5), P("torch_chill", "basement_torch", 11.88, -24.4, -90, 1.4)]

# --- B5: stores
put("stores_west", "shelves", 12.4, -22.8, 90, rep=(1, 7, 0, 2.2)), put("stores_mid", "shelves", 15.75, -24.6, -90, rep=(1, 7, 0, 2.2)), put("stores_mid_2", "shelves", 16.25, -24.6, 90, rep=(1, 7, 0, 2.2)), put("stores_east", "shelves", 19.6, -27.4, -90, rep=(1, 4, 0, 2.2)), put("stores_east_2", "shelves", 19.6, -13.8, -90, rep=(1, 3, 0, 2.2))
put("stores_crates", "crate", 18.8, -6.7, 8), put("stores_drums", "drum", 12.7, -6.2)
lamp("stores_lamps", 14, -26.6, 3.75, .5, 5, rep=(2, 4, 4, 6.4))
sign("sign_stores_unknown", 19.88, -17, -90, "ROOM 5-E", 2.6, under="STAIRS DOWN TO B6", wide=1.7, style="black"), sign("sign_stores_shop", 14, -5.62, 180, "WORKSHOP", 2.5), sign("sign_stores_chill", 12.12, -27, 90, "COLD WATER", 2.7)
props += [P("em_stores", "basement_emergency", 16, -5.62, 180, 2.5), P("em_stores_2", "basement_emergency", 16, -29.88, 0, 2.5), P("torch_stores", "basement_torch", 19.88, -18.4, -90, 1.4)]

# --- B5: workshop
put("line_shaft", "line_shaft", 17, 2.95, y=3.05), put("lathe", "lathe", 13.4, 4.6), put("drill", "drill", 18, 4.6), put("grinder", "grinder", 21.6, 4.6)
put("shop_bench", "workbench", 17.4, -4.95), put("shop_bench_2", "workbench", 24.9, 0, -90), put("tag_bench", "tag_bench", 20.6, -4.95), put("shop_tools", "toolboard", 17.4, -5.38, 0, 1.2), put("shop_tools_2", "toolboard", 25.88, 0, -90, 1.2)
put("shop_shelves", "shelves", 25.55, 4.4, -90, rep=(1, 3, 0, 2.2)), put("shop_crate", "crate", 9.6, -4.4, 5), put("shop_drums", "drum", 11, -4.7), put("shop_can", "oil_can", 23.6, -5.38, 0, 1.1)
put("shop_bench_3", "workbench", 10.9, 11.4, 180), put("shop_poster", "poster", 8.12, 8.2, 90, 1.3, picture="sleeves"), put("shop_stools", "chair", 20.6, -3.6, 170)
put("forge", "forge", 23.4, 10.9, 180), put("shop_spares", "spares", 12.6, 8.2, 4), put("shop_wheels", "wheel_rack", 13.7, 11.14), put("shop_wheels_2", "wheel_rack", 25.14, 8.0, 90), put("shop_crates", "crate", 9.0, 11.3, 88), put("shop_drums_2", "drum", 20.6, 11.4, rep=(2, 1, -.7, 0))
lamp("shop_lamps", 11.4, -1.6, 3.75, .8, 6.5, rep=(4, 3, 4.4, 4.9))
sign("sign_shop_gen", 17, 11.88, 180, "GENERATOR HALL", 3.15, wide=2.2), sign("sign_shop_stores", 14, -5.38, 0, "STORES", 2.5), sign("sign_shop_lift", 8.12, 3.2, 90, "ELEVATOR", 2.75)
props += [P("em_shop_1", "basement_emergency", 25.88, 11, -90, 2.5), P("em_shop_2", "basement_emergency", 9.6, -5.38, 0, 2.5), P("torch_shop", "basement_torch", 12.6, -5.38, 0, 1.4)]

# --- B5: batteries and the east tunnel
put("cells", "battery", 29.6, 17.6, 90, rep=(3, 2, 3.4, 3.3)), put("cells_2", "battery", 29.6, 27.4, 90, rep=(3, 2, 3.4, 3.3))
lamp("battery_lamps", 31.3, 16, 3.75, .55, 6, rep=(2, 3, 4.6, 8), c=COLD), put("battery_sink", "counter", 39.6, 24, -90, look="counter"), put("battery_tap", "tap", 39.6, 23.5, -90), put("battery_poster", "poster", 26.12, 20.2, 90, 1.3, picture="smoke")
sign("sign_battery_gen", 26.12, 24, 90, "GENERATOR HALL", 2.85, wide=2), sign("sign_battery_tunnel", 36, 12.12, 0, "ROOM 5-E", 2.6, under="STAIRS DOWN TO B6", wide=1.7, style="black"), paper("doc_battery", 39.27, 24.7, -90, "battery", .91)
put("tunnel_pipes", "pipes_wall", 34.12, -6, 90, rep=(1, 5, 0, 4)), lamp("tunnel_lamps", 36, -5, 3.0, .4, 5, rep=(1, 3, 0, 7))
props += [P("em_battery", "basement_emergency", 34, 33.88, 180, 2.5), P("em_tunnel", "basement_emergency", 37.88, 2, -90, 2.3)]

# --- B5: the room with the machine nobody can name
put("unknown", "unknown", 36, -19.5)
for i, a in enumerate([-62, -38, -14, 14, 38, 62]):
    put(f"unknown_chair_{i + 1}", "old_chair", 36 + math.sin(math.radians(a)) * 7.2, -19.5 + math.cos(math.radians(a)) * 7.2, a + 180)
lights += [Lt("unknown_glow", 36, -19.5, 3.2, e=1.6, r=13, c="#ff9a4a", panel=False), Lt("unknown_low", 26, -13.5, 3.4, e=.35, r=7, c=AMBER, panel=False)]
lamp("unknown_lamps", 30, -26, 10, 1.3, 13, rep=(2, 2, 12, 13), kind="lamp_long", c=AMBER)
paper("doc_unknown", 20.12, -14.6, 90, "unknown", 1.5, standing=True), sign("sign_unknown_down", 30, -29.88, 0, "STAIRS DOWN", 2.45, under="B6", wide=1.4, style="black"), sign("sign_unknown_tunnel", 36, -8.12, 180, "BATTERY ROOM", 2.6, wide=1.8), sign("sign_unknown_stores", 20.12, -17, 90, "STORES", 2.6)
props += [P("em_unknown_1", "basement_emergency", 20.12, -20, 90, 2.5), P("em_unknown_2", "basement_emergency", 33, -29.88, 0, 2.5), P("em_unknown_3", "basement_emergency", 41, -8.12, 180, 2.5), P("torch_unknown", "basement_torch", 27.6, -29.88, 0, 1.4)]

# --- B4: landing and gallery
for i, (x, z, yaw) in enumerate([(-7.88, 4.6, 90), (-7.88, 11.2, 90), (7.88, 4.6, -90), (7.88, 11.2, -90)]):
    put(f"landing_pilaster_{i + 1}", "pilaster_low", x, z, yaw, storey=1)
sconce("landing_sconce_1", -1.9, 1.42, 0, 1), sconce("landing_sconce_2", 2.4, 1.42, 0, 1), sconce("landing_sconce_3", -6, 11.88, 180, 1), sconce("landing_sconce_4", 6, 11.88, 180, 1)
lamp("landing_lamps", -4, 6.4, 3.75, .8, 7, 1, rep=(2, 1, 8, 0))
sign("sign_landing_gallery", 0, 11.88, 180, "SWITCHBOARD GALLERY", 3.12, 1, wide=3), sign("sign_landing_shift", -7.88, 7, 90, "SHIFT ROOM  CONTROL", 2.75, 1, wide=2.2), sign("sign_landing_mess", 7.88, 7, -90, "MESS  BUNKS", 2.75, 1), sign("sign_landing_up", 4.6, 1.42, 0, "STAIRS UP", 2.4, 1, under="B3", wide=1.2, style="black")
put("landing_bench", "bench", -5, 11.5, 180, storey=1), put("landing_buckets", "fire_buckets", 7.88, 3, -90, storey=1), paper("doc_landing", -4, 1.42, 0, "directory", 1.55, 1, True)
props += up(P("up_torch_landing", "basement_torch", 6.4, 1.42, 0, 1.4), P("up_em_landing", "basement_emergency", -6, 1.42, 0, 2.4), P("up_em_gallery", "basement_emergency", 8, 12.12, 0, 2.4), P("up_em_switch", "basement_emergency", 25.88, 31.6, -90, 2.4), P("up_em_west", "basement_emergency", -11.88, 33, 90, 2.4))
put("switchboard", "switchboard", 25.5, 22.6, -90, storey=1), put("autostart", "autostart", 25.88, 29, -90, 1.3, 1), put("crane_stand", "crane_stand", 15.6, 14.5, 180, storey=1)
sconce("switch_sconce_1", 25.88, 16.6, -90, 1, 2.2, .6, 6), sconce("switch_sconce_2", 25.88, 30.4, -90, 1, 2.2, .6, 6)
lights += up(Lt("switch_glow", 22.2, 20.4, 3.6, e=.8, r=7, c=WARM, panel=False), Lt("switch_glow_2", 22.2, 25, 3.6, e=.8, r=7, c=WARM, panel=False))
put("switch_chair", "swivel_chair", 22.4, 25.6, 160, storey=1), put("switch_bench", "bench", 25.5, 14.4, -90, storey=1), paper("doc_start", 25.88, 28.1, -90, "starting", 1.55, 1, True), paper("doc_crane", 17.4, 12.12, 0, "crane", 1.5, 1, True)
sign("sign_gallery_lift", 0, 12.12, 0, "ELEVATOR", 3.2, 1), sign("sign_gallery_control", -11.88, 13.7, 90, "CONTROL ROOM  BOILERS", 2.7, 1, wide=2.2), sign("sign_gallery_mess", 12, 12.12, 0, "MESS ROOM", 2.6, 1), sign("sign_gallery_bunks", 23, 12.12, 0, "QUIET", 2.35, 1, under="MEN SLEEPING", wide=1.1, style="black")
put("gallery_buckets", "fire_buckets", -10.4, 12.12, storey=1), put("gallery_poster", "poster", 9.6, 12.12, 0, 1.25, 1, picture="hands")

# --- B4: shift room and the link
put("lockers_1", "lockers", -19.62, -3.9, 90, storey=1, first=1), put("lockers_2", "lockers", -19.62, -1.4, 90, storey=1, first=7), put("lockers_3", "lockers", -15.2, -2.6, -90, storey=1, first=13), put("lockers_4", "lockers", -14.7, -2.6, 90, storey=1, first=19)
put("shift_benches", "bench", -17.5, -2.6, 90, storey=1, rep=(1, 2, 0, 2.2)), put("shift_bench", "bench", -12.6, 0, 90, storey=1), put("punch_clock", "punch_clock", -8.13, 4.4, -90, 0, 1)
put("shift_lamps_sink", "counter", -19.55, 6.4, 90, storey=1, look="counter"), put("shift_can", "oil_can", -18, 11.88, 180, 1.1, 1), put("shift_poster", "poster", -19.88, 9.6, 90, 1.3, 1, picture="sleeves"), put("shift_poster_2", "poster", -8.13, 9.6, -90, 1.3, 1, picture="eyes")
put("shift_coats", "coats", -19.88, 2.4, 90, storey=1), put("shift_coats_2", "coats", -8.13, -2.4, -90, storey=1), put("shift_stove", "stove", -12.4, 5.2, 180, storey=1, look="stove"), put("shift_table", "table", -15.4, 5.4, 90, storey=1), put("shift_chairs", "chair", -16.4, 4.8, 90, storey=1, rep=(1, 2, 0, 1.1), vary=14), put("shift_chairs_2", "chair", -14.4, 5.4, -96, storey=1), put("shift_tap", "tap", -19.55, 6.9, 90, storey=1), put("lockers_5", "lockers", -10.22, -5.1, storey=1, first=31), put("shift_bench_2", "bench", -12.4, 7.4, 180, storey=1)
lamp("shift_lamps", -17.4, -2.6, 3.4, .6, 5.6, 1, rep=(2, 3, 6, 5.2))
paper("doc_notices", -13.4, 11.88, 180, "notices", 1.55, 1, True), paper("doc_roster", -12.4, 11.88, 180, "roster", 1.55, 1, True)
sign("sign_shift_lift", -8.12, 7, -90, "ELEVATOR", 2.75, 1), sign("sign_shift_control", -16, 11.88, 180, "CONTROL  BOILERS", 2.6, 1, wide=2), sign("sign_shift_pipes", -12, -5.38, 0, "PIPE GALLERY", 2.4, 1)
sign("sign_link_control", -18.4, 15.88, 180, "CONTROL ROOM", 2.4, 1), sign("sign_link_boilers", -19.88, 14, 90, "BOILERS", 2.65, 1)
lamp("link_lamp", -16, 14, 3.0, .5, 5, 1)
props += up(P("up_em_shift", "basement_emergency", -10.6, 11.88, 180, 2.4), P("up_em_link", "basement_emergency", -14, 15.88, 180, 2.3), P("up_torch_shift", "basement_torch", -8.13, 2.6, -90, 1.4))

# --- B4: control room
put("consoles_east", "console", -12.5, 19, -90, storey=1, rep=(1, 4, 0, 3.6)), put("consoles_west", "console", -19.5, 20.4, 90, storey=1, rep=(1, 3, 0, 3.6))
put("control_chairs", "swivel_chair", -13.8, 19, 95, storey=1, rep=(1, 4, 0, 3.6)), put("control_chairs_west", "swivel_chair", -18.2, 20.4, -80, storey=1, rep=(1, 3, 0, 3.6))
put("gauge_wall", "gauge_wall", -16, 33.88, 180, storey=1), put("recorder", "recorder", -19.88, 32.4, 90, storey=1), put("tubes", "tubes", -15.2, 16.12, 0, storey=1), put("phone", "phone", -13.2, 16.12, 0, 1.35, 1)
put("control_table", "table", -16, 24.6, 90, storey=1), put("control_table_chair", "chair", -16.8, 24.2, 90, storey=1), paper("doc_log", -16, 24.2, 90, "log", .77, 1), paper("doc_gauge_note", -13.0, 33.88, 180, "gauge_note", 1.5, 1, True)
lamp("control_lamps", -16, 19, 3.4, .6, 6, 1, rep=(1, 3, 0, 5.6))
props += up(P("up_em_control", "basement_emergency", -17.2, 16.12, 0, 2.4), P("up_torch_control", "basement_torch", -19.88, 31.4, 90, 1.4))

# --- B4: catwalks
sign("sign_walk_control", -20.12, 14, -90, "CONTROL  ELEVATOR", 2.75, 1, wide=2), sign("sign_walk_coal", -33, -5.88, 0, "COAL WALK", 2.6, 1, under="STAIRS UP TO B3", wide=1.5), sign("sign_walk_boilers", -33, -6.12, 180, "BOILERS", 2.6, 1), sign("sign_walk_pipes", -20.12, -28.4, -90, "PIPE TUNNEL", 2.55, 1), sign("sign_walk_up", -38, -29.88, 0, "STAIRS UP", 2.45, 1, under="B3", wide=1.4, style="black")
put("walk_bench", "bench", -43.4, -28.5, 90, storey=1), put("coal_chute", "flue", -40, -8.6, 0, 3.6, 1), lamp("walk_lamps", -40, -28.5, 5.5, .6, 7, 1, rep=(3, 1, 8, 0), kind="lamp_long"), sconce("walk_sconce", -20.12, 16.4, -90, 1)
props += up(P("up_em_coal", "basement_emergency", -35.6, -29.88, 0, 2.5), P("up_em_coal_2", "basement_emergency", -24, -29.88, 0, 2.5), P("up_em_boilers", "basement_emergency", -20.12, 12.4, -90, 2.5), P("up_em_boilers_2", "basement_emergency", -34.4, -5.88, 0, 2.5), P("up_torch_coal", "basement_torch", -36.2, -29.88, 0, 1.4), P("up_em_chill", "basement_emergency", -16, -5.62, 180, 2.5), P("up_em_chill_2", "basement_emergency", -14, -29.88, 0, 2.5))
sign("sign_pipe_shift", -12, -5.62, 180, "SHIFT ROOM", 2.4, 1), sign("sign_pipe_hoist", -8.12, -6.8, -90, "HOIST ROOM", 2.4, 1), sign("sign_pipe_tunnel", -8.12, -28.75, -90, "PIPE TUNNEL", 2.45, 1), sign("sign_pipe_coal", -19.88, -28.4, 90, "COAL WALK", 2.55, 1, under="STAIRS UP TO B3", wide=1.5)
put("gallery_pipes", "pipes_wall", -19.88, -24, 90, storey=1, rep=(1, 5, 0, 4)), put("gallery_risers", "riser", -14, -29.88, storey=1, at=[0, 1.5, .56], size=.56), lamp("pipe_gallery_lamps", -18.7, -24, 5, .45, 6, 1, rep=(1, 3, 0, 7.6), kind="lamp_long", c=COLD)

# --- B4: tunnels
put("tunnel_pipes_1", "pipes_wall", -5.8, -29.88, storey=1, rep=(3, 1, 4, 0)), put("tunnel_pipes_2", "pipes_wall", 12, -29.88, storey=1, rep=(2, 1, 4, 0)), put("cross_pipes", "pipes_wall", 14.88, -24.6, -90, storey=1, rep=(1, 5, 0, 4))
put("listening", "listening_pipe", 6.6, -29.88, 0, storey=1), lamp("tunnel_1_lamps", -5, -28.7, 2.7, .35, 4.5, 1, rep=(4, 1, 7.6, 0)), lamp("cross_lamps", 13.5, -23, 2.7, .35, 4.5, 1, rep=(1, 3, 0, 7.4))
sign("sign_tunnel_cross", 13.5, -27.62, 180, "MESS  ELEVATOR", 2.42, 1, wide=1.8), sign("sign_tunnel_unknown", 19.88, -28.75, -90, "ROOM 4-E", 2.45, 1, under="AUTHORIZED", wide=1.2, style="black"), sign("sign_tunnel_chief", -4, -27.62, 180, "CHIEF ENGINEER", 2.35, 1, wide=1.8), sign("sign_cross_mess", 13.5, -5.62, 180, "MESS", 2.45, 1), sign("sign_tunnel_west", -7.88, -28.75, 90, "PIPE GALLERY", 2.45, 1)
props += up(P("up_em_tunnel", "basement_emergency", 3.4, -29.88, 0, 2.2), P("up_em_tunnel_2", "basement_emergency", 17.4, -27.62, 180, 2.2), P("up_em_cross", "basement_emergency", 12.12, -15, 90, 2.2))

# --- B4: hoists and the chief's office
for i, x in enumerate([-5.2, -2.4, 0, 2.4, 5.2, 9.2]):
    put(f"hoist_{i + 1}", "hoist", x, -13.2, storey=1, number=i + 1)
lamp("hoist_lamps", -5, -9, 5, .8, 8, 1, rep=(3, 2, 6.6, -8), kind="lamp_long"), put("hoist_can", "oil_can", 11.88, -12.4, -90, 1.1, 1), put("hoist_poster", "poster", 11.88, -7.4, -90, 1.3, 1, picture="hands"), put("hoist_shelves", "shelves", -7.55, -17, 90, storey=1), put("hoist_crate", "crate", 10.6, -18.9, storey=1)
paper("doc_hoist", 7.2, -5.62, 180, "hoists", 1.55, 1, True), sign("sign_hoist_cross", 11.88, -9, -90, "MESS  TUNNEL", 2.4, 1), sign("sign_hoist_pipe", -7.88, -6.8, 90, "PIPE GALLERY", 2.4, 1), sign("sign_hoist_chief", 7.3, -19.88, 0, "CHIEF ENGINEER", 2.4, 1, wide=1.8)
put("chief_desk", "desk", -1.4, -23.4, storey=1, look="desk"), put("chief_chair", "swivel_chair", -1.4, -24.4, storey=1), put("chief_drafting", "drafting", 5, -25.4, storey=1), put("chief_chest", "plan_chest", 8.6, -26.9, storey=1, look="chest"), put("chief_books", "bookcase", -7.7, -23, 90, storey=1, rep=(1, 2, 0, 1.5)), put("chief_rug", "rug", -1.2, -22.6, storey=1), put("chief_visitor", "chair", -1.4, -21.9, 180, storey=1), put("chief_vitrine", "vitrine", 10.6, -23.4, -90, storey=1)
paper("doc_section", 5, -25.52, 0, "section", 1.06, 1), paper("doc_chief", -1.6, -23.3, 180, "chief", .8, 1), paper("doc_letter", -.7, -23.2, 170, "landlord", .8, 1), paper("doc_history", 1.4, -20.12, 180, "shaft", 1.55, 1, True)
put("chief_files", "files", 11.65, -21.6, -90, storey=1, rep=(1, 2, 0, -.6), look="files"), put("chief_files_2", "files", 3.4, -20.45, 180, storey=1, rep=(3, 1, .56, 0), look="files"), put("chief_coats", "coats", 1.2, -27.38, storey=1), put("chief_stove", "stove", -7.2, -26.6, 90, storey=1, look="stove"), props.extend(up(P("chief_armchair", "museum_off_armchair", -5.4, -25.2, 40))), put("chief_rug_2", "rug", 5, -23.6, storey=1), put("chief_table", "small_table", -4.2, -21.2, storey=1), put("chief_chair_2", "chair", -5.2, -21.2, 90, storey=1)
lamp("chief_lamps", -2, -23.4, 3.2, .6, 6, 1, rep=(2, 1, 8, 0)), sconce("chief_sconce", -6.4, -20.12, 180, 1)
props += up(P("up_em_hoist", "basement_emergency", 4, -5.62, 180, 2.5), P("up_em_hoist_2", "basement_emergency", -4, -19.88, 0, 2.5), P("up_em_chief", "basement_emergency", 10, -20.12, 180, 2.4), P("up_torch_chief", "basement_torch", 3.2, -27.38, 0, 1.4))

# --- B4: mess and bunks
put("mess_table", "table", 12.6, .6, 90, storey=1), put("mess_things", "mess_things", 12.6, .9, 90, .006, 1), put("mess_chairs_west", "chair", 11.7, -.1, 90, storey=1, rep=(1, 2, 0, 1.3), vary=12), put("mess_chairs_east", "chair", 13.5, -.1, -90, storey=1, rep=(1, 2, 0, 1.3), vary=12), put("cards", "cards", 12.6, -.15, 0, .771, 1)
put("mess_counter", "counter", 8.45, -2.4, 90, storey=1, look="counter"), put("coffee", "coffee", 8.45, -2.95, 90, .9, 1), put("icebox", "icebox", 8.45, -4.7, 90, storey=1, look="icebox"), put("mess_bench", "bench", 15.5, 8.6, -90, storey=1), put("mess_poster", "poster", 15.88, 6.2, -90, 1.3, 1, picture="coffee"), paper("doc_menu", 8.12, .5, 90, "menu", 1.5, 1, True)
put("mess_tap", "tap", 8.45, -2.9 + 1.0, 90, storey=1), put("mess_table_2", "table", 11.6, 9.4, storey=1), put("mess_benches", "bench", 11.6, 8.5, storey=1, rep=(1, 2, 0, 1.8)), put("mess_stove", "stove", 15.2, -3.4, -90, storey=1, look="stove"), put("mess_shelves", "shelves", 15.62, .1, -90, storey=1)
lamp("mess_lamps", 12.4, .6, 3.2, .7, 6, 1, rep=(1, 2, 0, 7.4)), sign("sign_mess_lift", 8.12, 7, 90, "ELEVATOR", 2.75, 1), sign("sign_mess_gallery", 12, 11.88, 180, "SWITCHBOARD", 2.6, 1), sign("sign_mess_cross", 13.5, -5.38, 0, "HOISTS  TUNNEL", 2.5, 1, wide=1.8)
put("bunk_1", "bunk", 18.3, -4.9, storey=1, writing=0), put("bunk_2", "bunk", 21.2, -4.9, storey=1, writing=1), put("bunk_3", "bunk", 24.6, -4.9, storey=1, writing=2), put("bunk_4", "bunk", 25.4, .6, -90, storey=1, writing=3)
put("footlockers", "footlocker", 18.3, -4.0, storey=1, rep=(2, 1, 2.9, 0), look="footlocker"), put("footlocker_3", "footlocker", 24.5, .4, -90, storey=1, look="footlocker"), put("chess_table", "small_table", 19.4, 7.4, storey=1), put("chess", "chess", 19.4, 7.4, 0, .74, 1), put("chess_chair", "chair", 19.4, 8.4, 180, storey=1), put("chess_chair_2", "chair", 19.4, 6.4, 0, storey=1)
put("bunk_rug", "rug", 20.6, 1.4, storey=1), put("bunk_stove", "stove", 16.8, -.6, 90, storey=1, look="stove"), put("bunk_table", "small_table", 23.6, 9.4, storey=1), put("bunk_table_chair", "chair", 23.6, 10.3, 180, storey=1), put("bunk_coats", "coats", 16.12, 5.2, 90, storey=1), put("bunk_books", "bookcase", 16.3, 7.6, 90, storey=1), put("bunk_lockers", "lockers", 25.62, 6.6, -90, storey=1, first=25), paper("doc_bunk", 21, 11.88, 180, "bunk_rules", 1.5, 1, True), paper("doc_ivy", 24.62, .7, -90, "ivy", .43, 1)
sconce("bunk_sconce_1", 19.8, -5.38, 0, 1, 2.0, .3, 4), sconce("bunk_sconce_2", 23, -5.38, 0, 1, 2.0, .3, 4), lamp("bunk_lamps", 19.6, 7.2, 3.0, .6, 5.5, 1), lamp("bunk_lamp_2", 20.6, 1.4, 3.0, .45, 5, 1)
props += up(P("up_em_mess", "basement_emergency", 15.88, 10.6, -90, 2.4), P("up_em_bunks", "basement_emergency", 25.88, 9.4, -90, 2.4), P("up_torch_mess", "basement_torch", 8.12, 4.2, 90, 1.4))

# --- B4: the balcony over Room 5-E
put("balcony_chair", "old_chair", 21.4, -19.5, 90, storey=1), paper("doc_counts", 20.12, -21.4, 90, "counts", 1.5, 1, True), sconce("balcony_sconce", 20.12, -26, 90, 1, 2.0, .3, 4)
props += up(P("up_em_balcony", "basement_emergency", 20.12, -14, 90, 2.5))

# --- Things to work with, added after the light was baked: only props with "moves"
for i, pounds in enumerate([181, 161, 192, 176, 165]):
    put(f"safety_valve_{i + 1}", "safety_valve", -33.74, -1 + 6.7 * i, 90, storey=1, number=i + 1, lifts_at=pounds)
put("coal_bucket", "coal_bucket", -33.72, -15.4, 90, storey=1), put("coal_feed", "stoker", -35, -6, storey=1), put("ice_lane", "ice_lane", -15.4, -28)

# --- Things on the catwalk edges that the light needs
ids = [p["id"] for p in props]
assert len(ids) == len(set(ids)), [i for i in ids if ids.count(i) > 1]
basement_floor("basement_plant", 3.75, rooms, walls, props, lights, wells=wells, stairs=flights, rails=rails)

if __name__ == "__main__":
    V = lambda name, level, x, y, z, yaw, pitch=-4: {"name": "basement_plant_" + name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch}
    views([
        V("a_entry", -5, 0, 1.67, 2.4, 180), V("a_entry_back", -5, 3, 1.67, 11, 20), V("b_hall", -5, 3.5, 1.67, 15.4, 205, 8), V("b_hall_floor", -5, 18.5, 1.67, 30.5, 65, 8), V("b_gallery", -4, 19, 1.67, 14, 135, -14), V("b_gallery_west", -4, -10.6, 1.67, 14, 230, -14),
        V("c_switchboard", -4, 21, 1.67, 25.6, -55), V("c_desk", -4, 23.4, 1.67, 22.6, -90, -8), V("d_boilers", -5, -28, 1.67, 23.5, 38, 8), V("d_boiler", -5, -32.6, 1.67, 6.6, 75, 0), V("d_boilers_up", -4, -33, 1.67, 32, 10, -16), V("e_coal", -4, -33, 1.67, -9, 30, -22), V("e_coal_low", -5, -28.6, 1.67, -8, 30, 0),
        V("f_valves", -5, -13.4, 1.67, 1, -110), V("f_valves_west", -5, -9, 1.67, 10.6, 60), V("g_feed", -5, -13, 1.67, 25.6, 35), V("h_chillers", -5, -8.6, 1.67, -27.6, 145, 6), V("h_chillers_up", -4, -18.6, 1.67, -26, 215, -20), V("h_pumps", -5, -6, 1.67, -15.8, -75), V("i_shop", -5, 9.4, 1.67, 8, -60), V("i_shop_back", -5, 24, 1.67, 8.4, 60), V("j_stores", -5, 14, 1.67, -7, 5), V("k_batteries", -5, 27.4, 1.67, 24, -70), V("k_tunnel", -5, 36, 1.67, 11, 0),
        V("l_unknown", -5, 35, 1.67, -9.2, 0, 8), V("l_unknown_up", -4, 22.4, 1.67, -13, -60, -12), V("m_landing", -4, 5, 1.67, 3, 150), V("n_shift", -4, -9.4, 1.67, 10.6, 40), V("o_control", -4, -18.8, 1.67, 17.4, 212), V("o_gauges", -4, -16, 1.67, 28.6, 180, 2), V("p_hoists", -4, -6.8, 1.67, -7, -65), V("p_drum", -4, 7, 1.67, -9.6, -40), V("q_chief", -4, 8, 1.67, -21, 55), V("r_mess", -4, 14.9, 1.67, 5.6, 20), V("s_bunks", -4, 17, 1.67, 10.8, -30), V("t_tunnel", -4, -6, 1.67, -28.6, -88), V("t_cross", -4, 13.4, 1.67, -7, 0),
    ], "basement_plant_")
    p = R / "data/views.json"
    d = p.read_text()
    route = {"name": "basement_plant", "level": -5, "seconds": 16, "path": [[0, 1.67, 3, 180], [0, 1.67, 13.6, 180], [3.5, 5.67, 13.6, 200], [21.5, 5.67, 16, 120], [21.5, 5.67, 29, 60], [-10.5, 5.67, 13.6, 230], [-33, 5.67, 13.8, 150], [-33, 5.67, -4, 170], [-31, 1.67, 28, 20]]}
    if '"name": "basement_plant", "level"' not in d:
        i = d.index('"routes": [') + len('"routes": [')
        d = d[:i] + "\n    " + json.dumps(route) + "," + d[i:]
        p.write_text(d)
