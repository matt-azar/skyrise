"""The moon base's galley and bunk room: supper, coffee, lettuce, records, games, seven bunks and a washroom.

See docs/moon_base.md. The galley is a kitchen behind a counter, the table, and a lounge behind a screen. The
bunk room has two cabins, a washroom, the doctor's corner, the laundry, a place to read and one to exercise.
Partitions are walls without openings: what is over a doorway is a prop of its own, because MoonSight looks
through openings from one room to another.

The models come from tools/moon/models/living_*.py, and the scripts in game/props/moon/living_*.gd add what
moves. Where a tap or a door is stands in both. The pictures come from tools/assets/moon_living.py.
"""
from moon_kit import *

WOOD = "office80_walnut"
FRAME = "#5c3d28 r0.55"
S = "moon/living_"
A = "res://art/models/"


def glb(file, x=0, y=0, z=0, yaw=0, only=None, folder="moon_living", scale=None):
    """One of the sculpted models."""
    made = {"scene": f"{A}{folder}/{file}.glb", "at": [rn(x), rn(y), rn(z)]}
    if yaw: made["turn"] = [0, yaw, 0]
    if only: made["only"] = only
    if scale: made["scale"] = scale
    return made


def soft(w, h, d, x, y, z, mat, r=0.05, **k): return b(w, h, d, x, y, z, mat, r=r, **k)
def slab(w, d, mat, h=0.012): return prop([b(w, h, d, 0, 0, 0, mat)])


# --- The galley

def _pachira(which, x, y, z, yaw=0, scale=1.0):
    """One of the four money trees, which stand beside each other in their file."""
    home = {"a": -2.0, "b": 0.0, "c": 1.9785, "d": 4.0}[which]
    a = math.radians(yaw)
    return model("pachira_aquatica_01", x - home * scale * math.cos(a), y, z + home * scale * math.sin(a), yaw, scale, [f"pachira_aquatica_01_bark_{which}", f"pachira_aquatica_01_leaves_{which}"])


def _pot(r, h, mat, y=0.0): # A turned pot with soil in it.
    return [lathe([(0, 0), (r * 0.7, 0), (r * 0.74, 0.008), (r * 0.98, h - 0.03), (r, h - 0.02), (r, h), (r * 0.93, h), (r * 0.9, h - 0.05), (0, h - 0.05)], 0, y, 0, mat, sides=36), cyl(r * 1.78, 0.012, 0, y + h - 0.062, 0, "#33271c r0.95")]


def _plant(which, scale=1.0, mat="#e9e2d0 r0.3"):
    """A money tree in a pot on a walnut cross."""
    r, h = 0.2, 0.36
    return prop([b(0.5, 0.03, 0.04, 0, 0.09, 0, WOOD, turn=[0, 45, 0]), b(0.5, 0.0302, 0.0402, 0, 0.0901, 0, WOOD, turn=[0, -45, 0])] +
                [lathe([(0.009, 0), (0.016, 0.3), (0, 0.302)], 0.17 * sx * 1.03, 0, 0.17 * sz * 1.03, WOOD, sides=12) for sx in (-1, 1) for sz in (-1, 1)] + _pot(r, h, mat, 0.12) + [hit(0.36, 0.5, 0.36, 0, 0, 0)], models=[_pachira(which, 0, 0.42, 0, 0, scale)])


GALLEY = {
    # The counter along the west wall. x runs north when it stands there; the wall is at z -0.35.
    "moon_living_galley": prop([hit(5.25, 0.9, 0.66, -0.52, 0, -0.01), hit(0.72, 2.13, 0.64, 2.46, 0, 0), hit(0.36, 2.13, 0.6, 3.7, 0, 0), hit(1.28, 0.42, 0.3, 1.42, 1.6, -0.2), hit(2.62, 0.42, 0.3, -1.86, 1.6, -0.2), hit(0.55, 0.52, 0.42, -2.42, 0.92, -0.1)],
                               models=[glb("counter"), model("moon_galley_goods")], script=S + "galley"),
    "moon_living_fridge": prop([hit(0.62, 1.78, 0.58, 0, 0, 0)], models=[glb("kitchen", -1.42, only=["fridge"], folder="suburb_kitchen")], script="suburb/cupboard"),
    "moon_living_corner": prop([hit(1.0 + 0.24, 0.92, 0.66, 0.38, 0, 0), hit(0.12, 0.92, 0.66, -0.94, 0, 0), hit(0.62, 0.92, 0.6, -0.55, 0, 0)], models=[glb("corner"), glb("kitchen", -0.86, only=["stove"], folder="suburb_kitchen")], script=S + "cooker"),
    "moon_living_cooker_oven": prop([], script="suburb/cupboard"),
    "moon_living_hatch": prop([hit(4.2, 0.9, 0.52, 0, 0, -0.05), hit(2.7, 0.75, 0.34, -0.6, 1.54, -0.04)], models=[glb("hatch")]),
    "moon_living_bar_stool": prop([hit(0.34, 0.66, 0.34, 0, 0, 0)], models=[glb("stool")], seats=[{"at": [0, 0.67, 0], "size": [0.44, 0.7, 0.44]}]),
    "moon_living_chair": prop([hit(0.46, 0.44, 0.46, 0, 0, 0)], script=S + "chair", seats=[{"at": [0, 0.485, 0.02], "size": [0.56, 0.86, 0.56]}]),
    "moon_living_table": prop([hit(2.3, 0.03, 1.4, 0, 0.7, 0), hit(2.75, 0.03, 0.8, 0, 0.7, 0), hit(0.2, 0.69, 0.2, -0.55, 0, 0), hit(0.2, 0.69, 0.2, 0.55, 0, 0)], models=[glb("table")], script=S + "table"),
    "moon_living_lettuce": prop([hit(1.58, 0.5, 0.36, 0, 0, 0.03), hit(1.54, 0.1, 0.36, 0, 1.0, 0.03), hit(1.54, 1.1, 0.03, 0, 0.5, -0.13), hit(1.58, 0.3, 0.36, 0, 1.65, 0.03), hit(0.04, 1.2, 0.36, -0.77, 0.5, 0.03), hit(0.04, 1.2, 0.36, 0.77, 0.5, 0.03)], models=[glb("lettuce"), model("fern_02", 0.6 - 1.0 * 0.42, 2.0, 0.04 - 1.0 * 0.42, scale=0.42, only=["fern_02_d"])], script=S + "lettuce"),
    "moon_living_records": prop([hit(1.36, 0.62, 0.44, 0, 0.32, 0), hit(1.3, 0.3, 0.38, 0, 0, 0)], models=[glb("records")], script=S + "records"),
    "moon_living_sofa": prop([hit(1.9, 0.44, 0.7, 0, 0, -0.02), hit(1.9, 0.8, 0.2, 0, 0, -0.34), hit(0.08, 0.6, 0.7, -0.92, 0, 0), hit(0.08, 0.6, 0.7, 0.92, 0, 0)], models=[glb("sofa")], seats=[{"at": [x, 0.45, 0.06], "size": [0.58, 0.86, 0.66]} for x in (-0.595, 0, 0.595)]),
    "moon_living_lounge_chair": prop([hit(0.7, 0.4, 0.6, 0, 0, 0), hit(0.62, 0.9, 0.14, 0, 0, -0.4)], models=[glb("lounge_chair")], seats=[{"at": [0, 0.42, 0.06], "size": [0.6, 0.86, 0.66]}]),
    "moon_living_rug_wide": prop([], models=[glb("round_rug_wide")]),
    "moon_living_low_table": prop([hit(0.6, 0.4, 0.9, 0, 0, 0)], models=[glb("low_table")]),
    "moon_living_checkers": prop([hit(0.78, 0.72, 0.72, 0, 0, 0)], models=[glb("checkers")], script=S + "checkers"),
    "moon_living_stool": prop([hit(0.34, 0.46, 0.34, 0, 0, 0)], models=[glb("low_stool")], seats=[{"at": [0, 0.47, 0], "size": [0.44, 0.7, 0.44]}]),
    "moon_living_screen": prop([hit(3.7, 2.86, 0.07, 0, 0, 0)], models=[glb("screen")]),
    "moon_living_bookcase": prop([hit(1.15, 1.5, 0.3, 0, 0, 0)], models=[glb("bookcase")]),
    # A run of low shelves with a trough of plants on them.
    "moon_living_trough": prop([hit(1.9, 0.8, 0.36, 0, 0, 0)], models=[glb("trough"), model("snake_plant", -0.7, 0.75, 0, 0, 0.8), model("snake_plant", -0.28, 0.75, 0.02, 80, 0.95), model("plant_aspidistra", 0.2, 0.75, 0, 0, 0.62), model("snake_plant", 0.72, 0.75, -0.02, 200, 0.85)]),
    "moon_living_trough_ferns": prop([hit(1.9, 0.8, 0.36, 0, 0, 0)], models=[glb("trough"), model("fern_02", -0.6, 0.76, 0, 0, 0.75, ["fern_02_b"]), model("plant_aspidistra", 0.05, 0.75, 0, 180, 0.6), model("fern_02", 0.62, 0.76, 0, 100, 0.7, ["fern_02_b"])]),
    "moon_living_plant": _plant("d", 0.95), "moon_living_plant_low": _plant("a", 1.0, "#a84e2a r0.4"),
    "moon_living_sideboard": prop([hit(1.42, 0.82, 0.42, 0, 0, 0)], models=[glb("chests", only=["sideboard"], folder="suburb_furniture"), glb("things", 0.45, 0.82, 0.0, only=["fruit", "apple"], folder="suburb_kitchen"), model("plant_kentia", -0.5, 0.95, 0, 30, 0.6)], script="suburb/drawers"),
    "moon_living_lounge_carpet": prop([b(3.5, 0.012, 3.9, 0, 0, 0, "office80_carpet"), b(3.54, 0.008, 3.94, 0, 0, 0, "#3a2a20 r0.9")]),
    "moon_living_pendant": prop([], script=S + "pendant"),
    "moon_living_darts": prop([], models=[glb("dart_case")], script=S + "darts"),
    "moon_living_cards": prop([], script=S + "cards"), "moon_living_picture": prop([], script=S + "picture"),
    "moon_living_line": prop([b(0.7, 0.003, 0.05, 0, 0, 0, ORANGE)]),
    "moon_living_board": prop([soft(0.62, 0.5, 0.02, 0, -0.25, 0.012, "#b08a5c r0.95", 0.006), soft(0.68, 0.028, 0.03, 0, 0.245, 0.0152, WOOD, 0.006), soft(0.68, 0.028, 0.03, 0, -0.273, 0.0152, WOOD, 0.006), soft(0.028, 0.5, 0.0296, -0.326, -0.25, 0.015, WOOD, 0.006), soft(0.028, 0.5, 0.0296, 0.326, -0.25, 0.015, WOOD, 0.006)]),
}

# --- The bunk room

W2 = 1.025 # Half a bunk's module


def _stack(side):
    """What a pair of bunks stands on, with a ladder at one end of it."""
    return prop([hit(2.0, 0.05, 0.88, 0, 0, -0.5), hit(2.05, 0.4, 0.94, 0, 2.35, -0.48)], models=[glb("bunk_stack"), glb("ladder", side * 0.84)])


def _tiles(w, h, d=0.01):
    """Tiles on a wall, from its middle, with a rounded cap. The origin is on the wall at the floor."""
    return prop([b(w, h, d, 0, 0, d / 2, "moon_living_tile"), soft(w, 0.022, 0.018, 0, h, 0.009, ALUMINUM, 0.006)])


BUNKS = {
    "moon_living_bunk": prop([hit(1.98, 0.4, 0.88, 0, 0, -0.49), hit(2.05, 1.14, 0.03, 0, 0, -0.935), hit(0.06, 1.14, 0.93, -0.995, 0, -0.485), hit(0.06, 1.14, 0.93, 0.995, 0, -0.485)], models=[glb("bunk")], script=S + "bunk"),
    "moon_living_bunk_stack": _stack(-1), "moon_living_bunk_stack_b": _stack(1),
    "moon_living_cabin_end": prop([hit(1.16, 0.76, 0.34, 0, 0, 0.18), hit(1.16, 0.3, 0.2, 0, 1.9, 0.11)], models=[glb("cabin_end")]),
    "moon_living_curtain": prop([], script=S + "curtain"),
    "moon_living_lintel": prop([b(1.2, 0.79, 0.078, 0, 2.11, 0, WALL, solid=True), soft(1.2, 0.03, 0.1, 0, 2.09, 0, ALUMINUM, 0.008)]), "moon_living_lintel_wash": prop([b(1.1, 0.79, 0.078, 0, 2.11, 0, WALL, solid=True), soft(1.1, 0.03, 0.1, 0, 2.09, 0, ALUMINUM, 0.008)]),
    "moon_living_lintel_stall": prop([b(1.0, 0.95, 0.078, 0, 1.95, 0, WALL, solid=True)]),
    # A rounded post at the free end of a partition.
    "moon_living_post": prop([soft(0.1, 2.9, 0.1, 0, 0, 0, ALUMINUM, 0.03), hit(0.1, 2.9, 0.1, 0, 0, 0)]), "moon_living_post_door": prop([soft(0.035, 2.1, 0.1, 0, 0, 0, ALUMINUM, 0.014)]),
    "moon_living_cabin_rug": prop([soft(1.22, 0.014, 1.9, 0, 0, 0, "waiting_carpet", 0.006)]),
    "moon_living_robe": prop([soft(0.12, 0.05, 0.02, 0, -0.02, 0.01, WOOD, 0.006), tube([[0, 0, 0.015], [0, -0.005, 0.05], [0, 0.02, 0.065]], 0.006, ALUMINUM)], models=[model("white_room_robe", 0, 0.015, 0.14)]),
    "moon_living_slippers": prop([], models=[model("clothes_slippers")]), "moon_living_shoes": prop([], models=[model("basement_shoes_brown")]), "moon_living_shoes_black": prop([], models=[model("clothes_oxfords")]),
    "moon_living_lockers": prop([hit(3.24, 1.98, 0.3, 0, 0, -0.06)], models=[glb("lockers")], script=S + "lockers"),
    # Washing
    "moon_living_shower": prop([s(1.0, 0.045, 0.94, 0, 0, 0, "none"), hit(1.06, 2.2, 0.03, 0, 0, -0.485), hit(0.03, 2.2, 1.0, -0.515, 0, 0), hit(0.03, 2.2, 1.0, 0.515, 0, 0)], models=[glb("shower")], script=S + "shower"),
    "moon_living_washstand": prop([hit(1.2, 0.87, 0.47, 0, 0, 0)], models=[glb("washstand")], script=S + "washstand"),
    "moon_living_towels": prop([], models=[glb("towels")]),
    "moon_living_toilet": prop([hit(0.4, 0.4, 0.7, 0, 0, 0), hit(0.44, 0.8, 0.2, 0, 0, -0.2)], models=[glb("bathroom", only=["toilet"], folder="suburb_bathroom")], script="toilet", seats=[{"at": [0, 0.42, 0.14], "size": [0.42, 0.45, 0.45]}]),
    "moon_living_stall_door": prop([], script=S + "stall"),
    "moon_living_basket": prop([hit(0.62, 0.28, 0.42, 0, 0, 0)], models=[model("moon_hamper", only=["Basket"])]),
    "moon_living_wash_floor": slab(3.2, 5.1, "moon_living_tile", 0.008),
    "moon_living_tiles_long": _tiles(2.1, 1.16), "moon_living_tiles_west": _tiles(3.96, 1.16), "moon_living_tiles_end": _tiles(3.2, 1.16), "moon_living_tiles_side": _tiles(0.94, 1.16), "moon_living_tiles_stall": _tiles(1.48, 1.16), "moon_living_tiles_narrow": _tiles(0.5, 1.16), "moon_living_tiles_strip": _tiles(0.27, 1.16),
    # The doctor
    "moon_living_couch": prop([hit(0.68, 0.7, 1.95, 0, 0, -0.03)], models=[model("examination_couch")]),
    "moon_living_doctor_desk": prop([hit(1.0, 0.75, 0.46, 0, 0, 0)], models=[glb("doctor_desk")]),
    "moon_living_scale": prop([hit(0.46, 0.06, 0.54, 0, 0, 0.03), hit(0.5, 0.3, 0.08, 0, 1.2, -0.2), hit(0.1, 1.2, 0.08, 0, 0, -0.2)], models=[glb("scale")], script=S + "scale"),
    "moon_living_medicine": prop([], models=[glb("medicine")], script=S + "medicine"),
    # Laundry
    "moon_living_washer": prop([hit(0.68, 1.1, 0.64, 0, 0, 0)], models=[glb("washer", folder="reststop_laundry")], script=S + "washer"),
    "moon_living_laundry_shelf": prop([], models=[glb("laundry_shelf")]),
    "moon_living_cart": prop([hit(0.62, 0.75, 0.46, 0, 0, 0)], models=[glb("cart")]), "moon_living_ironing": prop([hit(1.2, 0.9, 0.3, 0, 0, 0)], models=[glb("ironing")]),
    "moon_living_laundry": prop([hit(0.05, 2.9, 0.05, -1.6, 0, 0), hit(0.05, 2.9, 0.05, 1.6, 0, 0)], models=[glb("line_posts")], script=S + "laundry"),
    # Exercise
    "moon_living_bicycle": prop([hit(0.3, 1.05, 1.0, 0, 0, 0.09)], models=[glb("bicycle")], script=S + "bicycle"),
    "moon_living_mat": prop([], models=[glb("mat")]), "moon_living_wall_bars": prop([hit(0.92, 2.2, 0.1, 0, 0.06, 0.05)], models=[glb("wall_bars")]), "moon_living_weights": prop([hit(1.1, 0.3, 0.3, 0.4, 0, 0)], models=[glb("weights")]),
    "moon_living_cords": prop([], models=[glb("cords")], script=S + "cords"), "moon_living_gym_floor": slab(3.18, 4.5, RUBBER_FLOOR, 0.012),
    # Reading
    "moon_living_rug": prop([], models=[glb("round_rug")]), "moon_living_desk": prop([hit(1.3, 0.05, 0.56, 0, 0.7, 0), hit(0.4, 0.2, 0.5, 0.42, 0.55, 0)], models=[glb("desk")]), "moon_living_lamp": prop([], script=S + "lamp"),
}
PROPS = GALLEY | BUNKS


# --- Where everything goes

def pic(id, x, z, yaw, y, picture, width, **k): return P("living_pic_" + id, "moon_living_picture", x, z, yaw, y=y, picture=picture, width=width, **k)


def paper(id, x, z, yaw, y, text, **k): return P("living_paper_" + id, "document", x, z, yaw, y=y, text="moon_living/" + text, **k)


TAPE, PINS = 1, 2
TX, TZ = -12.3, 3.55 # The table
THIN = 0.08 # A partition


def partition(id, a, c): return wall("living_wall_" + id, a, c, WALL, thickness=THIN)


def _galley_place():
    chairs = [(1.72, 0, -90), (0.62, -1.12, 0), (-0.12, -1.18, 0), (-0.86, -1.06, 0), (0.62, 1.12, 180), (-0.12, 1.18, 180), (-0.86, 1.06, 180)]
    north, east, south, west = -0.9, -6.1, 6.85, -17.85
    props = [P(f"living_chair_{i + 1}", "moon_living_chair", TX + x, TZ + z, yaw, color=("mustard", "avocado")[i % 2]) for i, (x, z, yaw) in enumerate(chairs)]
    props += [
        # The kitchen: a counter on the west wall, a corner under the port, and the hatch that parts it from the table.
        P("living_galley", "moon_living_galley", -17.5, 3.0, 90), P("living_fridge", "moon_living_fridge", -17.54, -0.17, 90, door=[0.61, 1.7, 0.022], at=[0, 0.91, 0.33], front="kitchen/fronts fridge", title="fridge", right=True),
        P("living_corner", "moon_living_corner", -16.85, 6.49, 180), P("living_corner_oven", "moon_living_cooker_oven", -16.85, 6.49, 180, door=[0.58, 0.56, 0.022], at=[-0.55, 0.42, 0.312], front="kitchen/fronts oven", title="oven", right=False, drops=True, angle=88.0),
        P("living_hatch", "moon_living_hatch", -15.53, 4.75, 90), *[P(f"living_bar_stool_{i + 1}", "moon_living_bar_stool", -14.95, 3.35 + i * 0.9) for i in range(3)],
        P("living_table", "moon_living_table", TX, TZ), P("living_rug_wide", "moon_living_rug_wide", TX, TZ), P("living_pendant", "moon_living_pendant", TX - 0.1, TZ, y=2.9),
        P("living_lettuce", "moon_living_lettuce", -12.5, 6.62, 180, y=-0.06), paper("lettuce", -11.55, 6.845, 180, 1.55, "lettuce", standing=True), P("living_plant_1", "moon_living_plant", -10.35, 6.35, 40), P("living_plant_2", "moon_living_plant_low", -13.75, 6.4, 0),
        # Darts, thrown from the passage.
        P("living_darts", "moon_living_darts", -14.4, north, y=1.73), P("living_throw_line", "moon_living_line", -14.4, 1.45),
        # The lounge, behind the screen.
        P("living_screen", "moon_living_screen", -9.85, 3.45, 90), P("living_lounge_carpet", "moon_living_lounge_carpet", -7.9, 3.75), P("living_records", "moon_living_records", -9.58, 2.98, 90), P("living_bookcase", "moon_living_bookcase", -9.65, 4.6, 90),
        P("living_trough", "moon_living_trough", -8.75, 1.42), P("living_sofa", "moon_living_sofa", -6.56, 3.95, -90), P("living_low_table", "moon_living_low_table", -7.7, 3.85), P("living_cards", "moon_living_cards", -7.68, 4.05, -80, y=0.395), P("living_lounge_chair", "moon_living_lounge_chair", -8.1, 2.35, -14),
        P("living_checkers", "moon_living_checkers", -7.95, 6.2, 180), P("living_stool_1", "moon_living_stool", -8.75, 6.2), P("living_stool_2", "moon_living_stool", -7.15, 6.2),
        P("living_sideboard", "moon_living_sideboard", -8.9, -0.66, 0, faces=[[0.66, 0.305, -0.3375, 0.3, 0.2], [0.66, 0.305, 0.3375, 0.3, 0.2], [0.66, 0.305, -0.3375, 0.62, 0.2], [0.66, 0.305, 0.3375, 0.62, 0.2]], deep=0.36, holds=["cloth", "cloth", "forks", "forks"], shape="furniture/chests sideboard_drawer"),
        P("living_board", "moon_living_board", -10.5, north, y=1.55), paper("where", -10.65, north + 0.026, 0, 1.55, "where", standing=True), paper("menu", -10.35, north + 0.026, 0, 1.56, "menu", standing=True),
        # Pictures
        pic("troublesome", -9.45, north, 0, 1.68, "troublesome_moon", 0.36), pic("mister", -8.95, north, 0, 1.68, "mister_moon", 0.36), pic("southern", -8.45, north, 0, 1.68, "southern_moon", 0.36),
        pic("melies", east, 3.95, -90, 1.62, "melies", 0.8), pic("alabama", east, 2.35, -90, 1.62, "alabama_moon", 0.4, hung=TAPE, tilt=1.5), pic("canyon", east, 5.5, -90, 1.62, "canyon", 0.52),
        pic("yellowstone", -13.2, north, 0, 1.66, "yellowstone", 0.46), pic("america", -7.35, north, 0, 1.68, "america", 0.44, hung=TAPE), pic("eat", -15.95, north, 0, 1.66, "eat", 0.5, hung=TAPE, tilt=-1),
    ]
    lights = [Lt("living_galley_light", -16.5, 3.3, H, (0.3, 1.2), 0.55, 5.5, TUBE), Lt("living_galley_light_2", -13.6, 0.4, H, (1.2, 0.3), 0.4, 5.5, LAMP), Lt("living_lounge_light", -8.0, 2.3, H, (0.3, 0.3), 0.4, 5, LAMP), Lt("living_table_glow", TX, TZ, 1.8, (0.3, 0.3), 0.6, 4, LAMP, panel=False),
              Lt("living_lettuce_glow", -12.5, 6.4, 1.5, (1.3, 0.1), 0.35, 2.6, "#ffe0ee", panel=False), Lt("living_games_glow", -7.6, 5.4, 2.4, (0.3, 0.3), 0.4, 4, LAMP, panel=False)]
    return props, [], lights


# The cabins, by their west and east partitions, and the washroom west of WASH.
WASH, FRONT = -14.6, -8.6
CABINS = [(-14.6, -11.3), (-11.3, -8.0)]
PAIRS = [[(0, 5), (1, 2)], [(4, 3), (6, 7)]] # Who is below and who above, in the west and east stack of each cabin.


def _bunks_place():
    n, e, s_, w = -10.85, -6.1, -1.1, -17.85
    walls = [
        partition("wash_a", [WASH, -11], [WASH, -7.85]), partition("wash_b", [WASH, -6.75], [WASH, -5.66]), partition("wash_south", [-18, -5.7], [WASH, -5.7]),
        partition("stall_side", [-16.2, -11], [-16.2, -9.26]), partition("stall_a", [-16.24, -9.3], [-15.95, -9.3]), partition("stall_b", [-14.95, -9.3], [WASH, -9.3]),
        partition("cabin_ab", [-11.3, -11], [-11.3, FRONT + 0.04]), partition("cabin_b", [-8.0, -11], [-8.0, FRONT + 0.04]),
        partition("laundry_north", [-9.64, -6.6], [-6, -6.6]), partition("laundry_west", [-9.6, -6.6], [-9.6, -3.7]),
    ]
    props = []
    for k, (a, c) in enumerate(CABINS):
        mid = (a + c) / 2
        walls += [partition(f"front_{k}a", [a, FRONT], [mid - 0.6, FRONT]), partition(f"front_{k}b", [mid + 0.6, FRONT], [c, FRONT])]
        props += [P(f"living_lintel_{k + 1}", "moon_living_lintel", mid, FRONT), P(f"living_curtain_{k + 1}", "moon_living_curtain", mid, FRONT - 0.075, cloth=("#a84e2a", "#6f7a3a")[k]), P(f"living_cabin_rug_{k + 1}", "moon_living_cabin_rug", mid, -9.6),
                  P(f"living_cabin_end_{k + 1}", "moon_living_cabin_end", mid, n)] + [P(f"living_cabin_post_{k + 1}{'ab'[i]}", "moon_living_post_door", mid + sx * 0.5985, FRONT) for i, sx in enumerate((-1, 1))]
        for side, (x, yaw) in enumerate(((a + 0.04 + 0.955, 90), (c - 0.04 - 0.955, -90))):
            i, z = k * 2 + side, -9.79
            low, high = PAIRS[k][side]
            props += [P(f"living_bunk_stack_{i + 1}", "moon_living_bunk_stack" if side == 0 else "moon_living_bunk_stack_b", x, z, yaw), P(f"living_bunk_{i * 2 + 1}", "moon_living_bunk", x, z, yaw, y=0.05, who=low), P(f"living_bunk_{i * 2 + 2}", "moon_living_bunk", x, z, yaw, y=1.2, who=high)]
    props += [
        P("living_robe_1", "moon_living_robe", -11.75, FRONT + 0.04, 0, y=1.72), P("living_robe_2", "moon_living_robe", -8.6, FRONT + 0.04, 0, y=1.72),
        P("living_slippers_1", "moon_living_slippers", -13.35, -10.1, 80), P("living_slippers_2", "moon_living_slippers", -9.32, -9.5, -100), P("living_shoes_1", "moon_living_shoes", -12.55, -9.2, -85), P("living_shoes_2", "moon_living_shoes_black", -10.05, -10.2, 95),
        # The washroom
        P("living_lintel_3", "moon_living_lintel_wash", WASH, -7.3, 90), P("living_lintel_4", "moon_living_lintel_stall", -15.45, -9.3), P("living_wash_post_1", "moon_living_post_door", WASH, -7.8485, 90), P("living_wash_post_2", "moon_living_post_door", WASH, -6.7515, 90),
        P("living_wash_floor", "moon_living_wash_floor", -16.25, -8.3), P("living_shower", "moon_living_shower", -17.29, -10.32), P("living_toilet", "moon_living_toilet", -15.5, -10.53), P("living_stall_door", "moon_living_stall_door", -15.45, -9.3),
        P("living_washstand", "moon_living_washstand", -17.6, -7.1, 90), P("living_towels", "moon_living_towels", -16.3, -5.74, 180, y=1.42), P("living_basket", "moon_living_basket", -15.0, -6.0, 0),
        P("living_tiles_1", "moon_living_tiles_west", w, -7.74, 90), P("living_tiles_2", "moon_living_tiles_end", -16.24, -5.74, 180), P("living_tiles_3", "moon_living_tiles_side", WASH - 0.04, -6.24, -90), P("living_tiles_4", "moon_living_tiles_stall", WASH - 0.04, -8.6, -90), P("living_tiles_5", "moon_living_tiles_stall", WASH - 0.04, -10.08, -90), P("living_tiles_6", "moon_living_tiles_stall", -16.16, -10.08, 90), P("living_tiles_7", "moon_living_tiles_stall", -15.4, n, 0), P("living_tiles_8", "moon_living_tiles_stall", -16.24, -10.06, -90), P("living_tiles_9", "moon_living_tiles_narrow", -16.5, n, 0), P("living_tiles_10", "moon_living_tiles_strip", -16.095, -9.26, 0), P("living_tiles_11", "moon_living_tiles_strip", -14.785, -9.26, 0),
        # The doctor's corner. The line is 3.3 m from the chart.
        P("living_couch", "moon_living_couch", -7.6, -9.8), P("living_doctor_desk", "moon_living_doctor_desk", -7.1, -6.88, 180), P("living_stool_3", "moon_living_stool", -7.15, -7.45), P("living_medicine", "moon_living_medicine", e, -9.3, -90, y=1.55), P("living_scale", "moon_living_scale", -6.5, -8.45, -90),
        paper("eyes", e - 0.004, -7.3, -90, 1.72, "eyes", standing=True), P("living_eye_line", "moon_living_line", -9.4, -7.3, 90),
        # The laundry
        P("living_washer", "moon_living_washer", -9.18, -6.23), P("living_dryer", "moon_living_washer", -8.46, -6.23, 0, dries=True), P("living_laundry_shelf", "moon_living_laundry_shelf", -8.8, -6.56, 0, y=1.42), P("living_cart", "moon_living_cart", -7.65, -6.2, 6), P("living_ironing", "moon_living_ironing", -6.45, -5.55, 90), P("living_laundry", "moon_living_laundry", -7.88, -4.45),
        # The place to read
        P("living_rug", "moon_living_rug", -11.5, -4.95), P("living_chair_9", "moon_living_chair", -12.15, -4.65, 115, color="avocado"), P("living_chair_10", "moon_living_chair", -11.15, -5.55, 20, color="rust"), P("living_trough_2", "moon_living_trough_ferns", -11.9, -6.4),
        P("living_bookcase_2", "moon_living_bookcase", -9.8, -5.75, -90), P("living_desk", "moon_living_desk", -9.95, -4.4, -90), P("living_chair_8", "moon_living_chair", -10.7, -4.4, 90, color="cream"), P("living_lamp", "moon_living_lamp", -9.82, -4.88, -110, y=0.75), paper("lamb", -10.02, -4.3, -86, 0.755, "lamb"), P("living_plant_3", "moon_living_plant", -13.2, -6.35, 200),
        # Exercise
        P("living_gym_floor", "moon_living_gym_floor", -16.24, -3.39), P("living_bicycle", "moon_living_bicycle", -16.75, -3.45, -90), P("living_cords", "moon_living_cords", -15.5, -5.66, 0, y=1.72), P("living_mat", "moon_living_mat", -16.35, -1.98, 90), P("living_wall_bars", "moon_living_wall_bars", -16.4, s_, 180), P("living_weights", "moon_living_weights", -17.45, -5.4),
        P("living_lockers", "moon_living_lockers", -9.0, -1.31, 180), P("living_plant_4", "moon_living_plant_low", -14.2, -1.5),
        # Pictures
        pic("earthrise", -13.35, s_, 180, 1.62, "earthrise", 0.62), pic("lassen", -9.64, -4.4, -90, 1.6, "lassen", 0.5, hung=TAPE), pic("canyon_small", -11.0, s_, 180, 1.66, "zion", 0.4),
        pic("moonrise", w, -6.0, 90, 1.62, "card_moonrise", 0.26, hung=TAPE, tilt=2), pic("windsor", w, -4.6, 90, 1.62, "agena", 0.5), pic("doctor", -6.65, n, 0, 1.6, "ranger", 0.5),
    ]
    lights = [Lt("living_cabin_light", -12.95, -9.7, H, (0.3, 0.3), 0.5, 4, LAMP), Lt("living_cabin_light_2", -9.65, -9.7, H, (0.3, 0.3), 0.5, 4, LAMP), Lt("living_wash_light", -16.0, -7.9, H, (0.3, 0.9), 0.5, 4.5, TUBE), Lt("living_stall_light", -15.45, -10.2, H, (0.3, 0.3), 0.25, 2.6, TUBE), Lt("living_doctor_light", -7.0, -8.7, H, (0.3, 1.2), 0.5, 5, TUBE),
              Lt("living_passage_light", -11.3, -7.5, H, (1.2, 0.3), 0.5, 5.5, LAMP), Lt("living_laundry_light", -7.9, -5.4, H, (1.2, 0.3), 0.5, 4.5, TUBE), Lt("living_bunks_light", -12.6, -3.4, H, (1.2, 0.3), 0.5, 6, LAMP), Lt("living_bunks_light_2", -8.6, -2.5, H, (1.2, 0.3), 0.4, 5, LAMP), Lt("living_gym_light", -16.2, -3.4, H, (0.3, 1.2), 0.5, 5, TUBE)]
    return props, walls, lights


def place():
    galley, bunks = _galley_place(), _bunks_place()
    return {key: galley[i] + bunks[i] for i, key in enumerate(("props", "walls", "lights"))}


P_ = "Generated/Props/"


def V(name, x, z, yaw, pitch=0, y=1.67, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    # The galley
    V("galley", -6.5, 0.1, 108, -8), V("table", -10.3, 1.3, 140, -22), V("kitchen", -15.6, 1.4, 160, -14), V("counter", -16.1, 3.4, 90, -14), V("counter_left", -16.1, 5.0, 100, -14), V("counter_right", -16.0, 1.5, 65, -10), V("corner", -16.4, 4.9, 180, -24), V("hatch", -13.2, 1.9, 135, -10), V("place", TX - 0.1, 2.5, 180, -50),
    V("lettuce", -12.5, 5.0, 180, -18), V("lounge", -7.0, 1.4, 160, -14), V("lounge_west", -7.0, 5.2, 70, -14), V("records", -8.3, 3.0, 90, -22), V("sofa", -8.9, 3.0, -115, -14), V("checkers", -8.0, 4.9, 180, -35), V("darts", -14.0, 1.1, 10, 0), V("sideboard", -8.6, 1.0, 8, -14), V("west", -7.2, 0.6, 75, -8),
    # The bunk room
    V("bunks", -6.6, -2.4, 70, -6), V("passage", -8.6, -7.4, 80, -4), V("cabin_a", -12.95, -7.9, 0, -6), V("cabin_b", -9.65, -8.7, 0, -14), V("bunk_low", -12.85, -9.6, 90, -28, 1.2), V("bunk_high", -12.75, -9.6, 90, -4), V("bunk_east", -9.75, -9.5, -90, -24, 1.4), V("linen", -9.75, -9.5, -90, 0), V("cabin_end", -12.95, -9.5, 0, -16),
    V("wash", -15.0, -7.2, 70, -10), V("shower", -16.7, -8.2, 20, -8), V("toilet", -15.45, -8.0, 0, -18), V("doctor", -9.2, -7.6, -60, -10), V("doctor_desk", -7.0, -8.6, 180, -14), V("laundry", -7.6, -3.4, 25, -14), V("read", -13.4, -3.4, -50, -16), V("desk", -10.9, -4.2, -100, -24), V("gym", -14.7, -2.5, 80, -16), V("gym_north", -15.8, -2.0, 15, -10), V("lockers", -10.4, -3.0, 210, -8),
    V("checkers_use", -8.0, 4.9, 180, -35, station=P_ + "LivingCheckers/Station", use=True), V("darts_use", -14.4, 1.1, 0, 0, station=P_ + "LivingDarts/Station", use=True), V("bed_use", -12.95, -9.6, 90, 0, station=P_ + "LivingBunk1/Station", use=True), V("bed_up_use", -12.95, -9.6, -90, 0, station=P_ + "LivingBunk4/Station", use=True), V("bike_use", -15.6, -3.4, 90, 0, station=P_ + "LivingBicycle/Station", use=True),
]
