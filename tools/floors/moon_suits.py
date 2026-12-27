"""The moon base's suit room, airlock and porch, and the works with its air, water and power.

See docs/moon_base.md. Nearly everything here is sculpted by tools/moon/models/suits_*.py: the suit in
suits_cloth.py, the room's furniture in suits_room.py and the machines in suits_works.py. This file says
where it stands and what of it is solid, and the scripts in game/props/moon/suits_*.gd add what moves.
Props that stand against a wall have their origin at the wall and face away from it.
"""
from moon_kit import *


W = 0.76 # Between two hooks. Also WIDE in suits_rack.gd, and W in suits_room.py
SCRIPT = "moon/suits_"


def made(name, only=None, at=(0, 0, 0), yaw=0, folder="moon_suitroom"):
    """A model of this area. `only` is one part of its file."""
    out = {"scene": f"res://art/models/{folder}/{name}.glb", "at": [rn(v) for v in at]}
    if yaw: out["turn"] = [0, yaw, 0]
    if only: out["only"] = [only] if isinstance(only, str) else list(only)
    return out


def machine(name, solid, script=None, parts=("Body",), **k):
    return prop(solid, models=[made(name, parts, folder="moon_works")], script=SCRIPT + script if script else None, **k)


def thing(name, solid=(), script=None, more=(), parts=("Body",), **k):
    return prop(list(solid), models=[made(name, parts)] + list(more), script=SCRIPT + script if script else None, **k)


# --- The suit room

def rack():
    solid = [hit(7 * W + 0.06, 0.10, 0.41, 0, 0, 0.205), hit(7 * W + 0.06, 2.1, 0.03, 0, 0, 0.015), hit(7 * W + 0.06, 0.13, 0.40, 0, 1.98, 0.20)] + [hit(0.03, 2.0, 0.385, (i - 3.5) * W, 0.1, 0.20) for i in range(8)]
    return thing("rack", solid + [hit(0.66, 0.10, 0.34, 3 * W - 0.02, 0, 0.58)], "rack", [made("shelf_things", "Things")])


def suit(parts, at, yaw=0): return [made("suit", parts, at, yaw, "moon_suit")]


def shelf():
    """Where packs charge. Two are in, and the middle one is out with somebody."""
    pitch, more = 0.737, []
    for i in (-1, 1): # A pack hangs from 0.83 up on a suit, 0.16 to 0.42 behind its middle
        more += suit(("Pack", "PackHard"), (i * pitch, 0.522 - 0.830, -0.325), 180)
    return thing("shelf", [hit(2.24, 2.02, 0.46, 0, 0, 0)], more=more + suit(("Bubble",), (-pitch, 1.540, -0.02), 8) + suit(("Hood", "HoodHard", "Visor"), (0, 1.540 - 1.482, -0.02), -6) + suit(("Bubble",), (pitch, 1.540, -0.02), -10))


def drying():
    """Two spare covers, airing."""
    more = [x for sx in (-1, 1) for x in suit(("Cloth",), (0.31 * sx, 1.735 - 1.48, 0.24))]
    return thing("drying", [hit(1.3, 1.95, 0.42, 0, 0, 0.21)], more=more)


def toss():
    return thing("toss", [hit(0.48, 0.5, 0.38, 0, 0, 0.2), hit(1.0, 0.95, 0.5, 0, 0, 4.60)], "toss")


def seats(w, z=0.25, yaw=0, deep=0.44):
    n = max(1, int(w / 0.75))
    return [{"at": [rn((i - (n - 1) / 2) * w / n), 0.46, z], "yaw": yaw, "size": [rn(w / n - 0.03), 0.6, deep]} for i in range(n)]


def bench(w, name): return thing(name, [hit(w, 0.46, 0.40, 0, 0, 0.25)], seats=seats(w))


def stripes():
    """Two lines on the floor from the elevator to the mat."""
    return [b(0.05, 0.002, 3.95, sx * 1.02, 0.0008, 0, ORANGE) for sx in (-1, 1)] + [b(0.02, 0.002, 3.95, sx * 1.09, 0.0008, 0, SAGE_DARK) for sx in (-1, 1)]


# --- The airlock and the porch

PORCH, RAMP = 1.55, 1.95 # How long the platform and the ramp are

def porch():
    """Outside the hatch: what is solid of a platform and a ramp. They are seen in game/props/moon/suits_porch.gd,
    from tools/moon/models/outside_yard.py. The origin is where the airlock's floor ends."""
    slope = math.degrees(math.atan2(0.56, RAMP)); long = math.hypot(0.56, RAMP)
    out = [s(2.3, 0.06, PORCH, 0, -0.06, PORCH / 2, "none"), b(1.5, 0.05, long, 0, -0.28 - 0.05 + 0.002, PORCH + RAMP / 2 - 0.006, "none", turn=[slope, 0, 0], solid=True)]
    for sx in (-1, 1):
        out += [b(0.05, 0.11, long, sx * 0.775, -0.28 - 0.055, PORCH + RAMP / 2, "none", turn=[slope, 0, 0], solid=True)]
        out += [s(0.05, 0.98, PORCH - 0.1, sx * 1.1, 0, PORCH / 2, "none"), b(0.05, 1.5, RAMP, sx * 0.86, -0.56, PORCH + RAMP / 2, "none", solid=True), b(0.05, 0.98, 0.05, sx * 0.98, 0, PORCH, "none", solid=True)]
    return out


def hop_pole():
    """How high anybody has been. Marks every foot from the ground."""
    out = [lathe([(0, 0), (0.24, 0), (0.24, 0.03), (0.07, 0.10), (0, 0.10)], 0, -0.03, 0, STEEL, sides=20), s(0.09, 4.6, 0.09, 0, 0, 0, ENAMEL, r=0.012)]
    out += [b(0.094, 0.3048, 0.094, 0, i * 0.3048, 0, ORANGE) for i in range(1, 15, 2)]
    for x in (-1, 1):
        out += [tube([(x * 0.04, 2.4, -0.02), (x * 1.0, -0.12, -0.7)], 0.004, STEEL)]
    return out


PROPS = {
    "moon_suits_stripes": prop(stripes()),
    "moon_suits_photo": prop([], script=SCRIPT + "photo"),
    "moon_suits_rack": rack(), "moon_suits_shelf": shelf(), "moon_suits_drying": drying(), "moon_suits_toss": toss(),
    "moon_suits_island": thing("island", [hit(2.3, 0.46, 0.40, 0, 0, 0)], seats=seats(2.3, -0.02, 180)),
    "moon_suits_shop": thing("shop", [hit(1.9, 1.95, 0.05, 0, 0, 0), hit(1.9, 0.92, 0.72, 0, 0, 0.40), hit(1.9, 0.75, 0.24, 0, 1.2, 0.14)]),
    "moon_suits_lockers": thing("lockers", [hit(1.29, 1.96, 0.42, 0, 0, 0.21)], "lockers"),
    "moon_suits_hoist": thing("hoist"), "moon_suits_mat": thing("mat"), "moon_suits_boot_tray": thing("boot_tray"),
    "moon_suits_sign": thing("sign", script="sign"), "moon_suits_hard": prop([hit(0.8, 1.9, 0.6, 0, 0, 0.42)], models=[made("hard", "Body", (0, 0, 0.44))], script=SCRIPT + "hard"),
    "moon_suits_hooks": thing("hooks", script="hooks"),
    "moon_suits_dust": thing("dust", [hit(1.25, 0.034, 0.62, 0, 0, 0.36), hit(0.30, 0.5, 0.30, 0.76, 0, 0.30)], "dust"),
    "moon_suits_scale": thing("scale", [hit(0.60, 0.05, 0.58, 0, 0, 0.42), hit(0.16, 1.6, 0.12, 0, 0, 0.07)], "scale"),
    "moon_suits_slate": thing("slate", script="slate"),
    "moon_suits_bench": bench(1.55, "bench"),
    "moon_suits_clipboard": thing("clipboard"),
    "moon_suits_chamber": prop([], models=[{"scene": "res://art/models/moon_shell/airlock.glb", "at": [0, 0, 0]}], script=SCRIPT + "chamber"),
    "moon_suits_helmet": prop([], script=SCRIPT + "helmet"),
    "moon_suits_porch": prop(porch(), script=SCRIPT + "porch"),
    "moon_suits_pole": prop(hop_pole(), script=SCRIPT + "pole"),
    # The works
    "moon_suits_board": machine("board", [hit(2.1, 2.24, 0.16, 0, 0, 0.08)], "board"),
    "moon_suits_cell": machine("cell", [hit(2.1, 1.9, 0.64, 0, 0, 0.34)], "cell"),
    "moon_suits_pump": machine("pump", [hit(0.42, 0.95, 0.5, 0, 0, 0.27)], "pump"),
    "moon_suits_battery": machine("battery", [hit(1.6, 0.66, 0.46, 0, 0, 0.25), hit(0.62, 0.34, 0.12, 0.35, 0.67, 0.12)], "battery"),
    "moon_suits_water": machine("water", [hit(1.8, 0.77, 0.50, 0, 0, 0.27), hit(1.8, 1.35, 0.05, 0, 0.75, 0.03), hit(1.15, 1.15, 0.28, -0.26, 0.77, 0.24)], "water"),
    "moon_suits_scrubber": machine("scrubber", [hit(1.4, 2.0, 0.46, 0, 0, 0.24)], "scrubber"),
    "moon_suits_oxygen": machine("oxygen", [hit(1.9, 1.7, 0.42, 0, 0, 0.26)], "oxygen"),
    "moon_suits_air": machine("air", [hit(1.06, 2.0, 1.06, 0, 0, 0)], "air", ("Body", "Glass")),
    "moon_suits_workbench": prop([hit(2.3, 0.91, 0.70, 0, 0, 0.38)], models=[made("workbench", ("Body", "Top"), folder="moon_works")], script=SCRIPT + "bench"),
    "moon_suits_pegboard": prop([], models=[made("pegboard", "Body", folder="moon_works")]),
    "moon_suits_stool": machine("stool", [hit(0.34, 0.62, 0.34, 0, 0, 0)], seats=[{"at": [0, 0.62, 0], "yaw": 180, "size": [0.36, 0.7, 0.36]}]),
    "moon_suits_skid": machine("skid", [hit(1.10, 1.5, 1.60, 0, 0, 0)]), "moon_suits_racks": machine("racks", [hit(1.06, 1.95, 1.58, 0, 0, 0)]),
    "moon_suits_runs_west": machine("runs_west", []), "moon_suits_runs_east": machine("runs_east", []), "moon_suits_overhead": machine("overhead", []),
    "moon_suits_tanks": machine("tanks", [hit(1.15, 1.9, 0.55, 0, 0, 0.32)]), "moon_suits_chest": machine("chest", [hit(0.95, 0.9, 0.48, 0, 0, 0.27)]),
}
EAST, WEST, SOUTH, NORTH = 5.92, -5.92, 6.85, 1.405 # The suit room's walls, inside


def paper(id, text, x, y, z, yaw): return P(id, "document", x, z, yaw, y=y, text="moon_suits/" + text, standing=True)


def photo(name, x, caption): return P("suits_photo_" + name, "moon_suits_photo", x, NORTH, 0, y=1.62, texture=f"res://art/textures/moon_suits/{name}.jpg", width=0.62, caption=caption)


def place():
    props = [
        P("suits_helmet", "moon_suits_helmet", 0, 4), P("suits_stripes", "moon_suits_stripes", 0, 3.42),
        # East of the way through, where suits are put on. Packs charge between the two.
        P("suits_rack", "moon_suits_rack", EAST, 4.125, 270), P("suits_shelf", "moon_suits_shelf", 1.65, 4.1, 270), P("suits_island", "moon_suits_island", 4.15, 4.1, 90),
        P("suits_hoist", "moon_suits_hoist", 3.2, 4.95), P("suits_bench_north", "moon_suits_bench", 2.7, NORTH, 0),
        # West of it, where they are mended and the crew keeps its things
        P("suits_shop", "moon_suits_shop", -2.15, 3.62, 90), P("suits_drying", "moon_suits_drying", -2.35, NORTH, 0), P("suits_lockers", "moon_suits_lockers", WEST, 3.18, 90),
        P("suits_slate", "moon_suits_slate", WEST + 0.022, 4.68, 90), P("suits_bench_west", "moon_suits_bench", WEST, 4.68, 90), P("suits_scale", "moon_suits_scale", WEST, 6.15, 90), P("suits_toss", "moon_suits_toss", -3.75, NORTH + 0.04, 0),
        # Beside the airlock, where dust stops
        P("suits_mat", "moon_suits_mat", 1.0, 6.15), P("suits_sign", "moon_suits_sign", 0, SOUTH - 0.56, 180, y=2.33), P("suits_hard", "moon_suits_hard", -2.15, SOUTH, 180),
        P("suits_hooks", "moon_suits_hooks", 2.45, SOUTH, 180), P("suits_dust", "moon_suits_dust", 2.35, SOUTH, 180), P("suits_boot_tray", "moon_suits_boot_tray", -1.17, SOUTH, 180),
        P("suits_clipboard_tonight", "moon_suits_clipboard", 1.55, SOUTH, 180, y=1.35), paper("suits_tonight", "tonight", 1.55, 1.56, SOUTH - 0.03, 180),
        P("suits_clipboard_out", "moon_suits_clipboard", -1.45, SOUTH, 180, y=1.33), paper("suits_going_out", "going_out", -1.45, 1.54, SOUTH - 0.03, 180),
        paper("suits_dust_note", "dust", 1.89, 0.74, SOUTH - 0.012, 180), paper("suits_hard_tag", "hard_suit", -2.82, 1.35, SOUTH - 0.012, 180),
        P("suits_chamber", "moon_suits_chamber", 0, 8.75), P("suits_porch", "moon_suits_porch", 0, 10.5), P("suits_pole", "moon_suits_pole", 1.95, 13.0, y=rn(ground(1.95, 13.0))),
        photo("walk_1964", 1.95, "REDUCED GRAVITY WALKING TEST, 1964"), photo("walk_1965", 2.7, "REDUCED GRAVITY WALKING TEST, 1965"), photo("ranger_1964", 3.5, "LUNAR SURFACE FROM RANGER 7, 1964"),
        # The works
        P("suits_works_pipes_west", "moon_suits_runs_west", 6.08, -5.96, 90), P("suits_works_pipes_east", "moon_suits_runs_east", 11.92, -5.96, 270), P("suits_works_overhead", "moon_suits_overhead", 9.0, -5.9),
        P("suits_works_skid", "moon_suits_skid", 9.0, -3.65), P("suits_works_racks", "moon_suits_racks", 9.0, -7.70), P("suits_works_tanks", "moon_suits_tanks", 6.68, -10.85, 0), P("suits_works_chest", "moon_suits_chest", 10.93, -10.85, 0),
        P("suits_works_board", "moon_suits_board", 11.92, -8.35, 270), P("suits_works_cell", "moon_suits_cell", 11.92, -3.7, 270), P("suits_works_pump", "moon_suits_pump", 10.75, -1.08, 180),
        P("suits_works_battery", "moon_suits_battery", 7.35, -1.08, 180), P("suits_works_water", "moon_suits_water", 6.08, -4.3, 90), P("suits_works_scrubber", "moon_suits_scrubber", 6.08, -6.25, 90),
        P("suits_works_oxygen", "moon_suits_oxygen", 6.08, -8.4, 90), P("suits_works_air", "moon_suits_air", 9.0, -5.9), P("suits_works_bench", "moon_suits_workbench", 9.0, -10.85, 0),
        P("suits_works_stool", "moon_suits_stool", 9.0, -9.75), P("suits_works_pegboard", "moon_suits_pegboard", 10.9, -10.84, 0, y=1.25),
        paper("suits_works_restart", "restart", 11.885, 1.45, -6.95, 270), paper("suits_works_water_label", "water", 6.115, 1.50, -4.83, 90),
        paper("suits_works_scrubber_card", "scrubber", 6.108, 1.45, -5.4, 90), P("suits_works_bench_note", "document", 9.75, -10.4, 8, y=0.915, text="moon_suits/bench"),
    ]
    lights = [Lt("suits_light_rack", 4.7, 5.6, H, (0.3, 1.2), 0.6, 5, TUBE), Lt("suits_light_hard", -2.15, 5.3, H, (0.3, 0.3), 0.7, 4, TUBE),
              Lt("suits_works_light", 7.6, -5.5, H, (0.3, 1.2), 0.35, 6, TUBE, panel=False), Lt("suits_works_light_east", 10.4, -5.5, H, (0.3, 1.2), 0.35, 6, TUBE, panel=False), Lt("suits_works_lamp", 9.0, -10.3, 1.9, (0.3, 0.2), 0.5, 3, LAMP, panel=False)]
    return {"props": props, "lights": lights}


def V(name, x, z, yaw, pitch=0, y=1.67, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    V("arrival", 0, 1.7, 180, 2), V("rack", 3.2, 2.7, -118, -4), V("ivy", 3.9, 6.2, -92, -8), V("shelf", 4.6, 3.2, -90, 18), V("charging", 0.1, 3.0, -118, -4), V("dressing", 4.75, 1.9, -172, -6), V("shop", -0.1, 2.9, 118, -6), V("lockers", -4.5, 3.9, 60, -6), V("drying", -2.6, 2.9, -8, -4), V("hard", -2.0, 4.9, 175, -2), V("hooks", 2.3, 5.6, 180, -8), V("west", 0.5, 3.4, 105, -4), V("scale", -4.6, 5.9, 110, -8),
    V("north", 0.2, 6.4, -20, 0), V("button", 0.35, 12.2, -20, -8), V("photos", 2.7, 3.4, 0, 0), V("toss", -3.75, 2.1, 180, -8), V("chamber", -0.9, 9.9, 0 - 35, -4), V("chamber_out", 0.7, 7.5, 170, -6),
    V("porch", 0.0, 17.0, 0, -2, 1.17), V("porch_side", 4.4, 14.6, 58, -6, 1.3), V("pole", 1.0, 16.4, -14, 8, 1.17),
    V("works", 6.9, -2.3, -35, -4), V("works_door", 9.0, -1.5, 0, 0), V("works_racks", 7.0, -8.9, -65, -4), V("works_east", 10.9, -9.9, 170, -3), V("works_skid", 10.6, -2.0, 45, -14), V("works_board", 10.1, -8.35, -90, -4), V("works_cell", 9.7, -3.6, -90, -8), V("works_pump", 10.5, -2.9, 190, -14), V("works_battery", 7.6, -2.9, 170, -20),
    V("works_water", 7.7, -4.3, 90, -6), V("works_scrubber", 7.8, -6.3, 90, -10), V("works_oxygen", 8.0, -8.4, 90, -4), V("works_bench", 9.0, -9.2, 0, -14), V("works_west", 11.2, -9.6, 60, -4),
    V("bench_use", 9.0, -9.2, 0, -14, station="Generated/Props/SuitsWorksBench/Station", use=True), V("toss_use", -3.75, 2.1, 180, 0, station="Generated/Props/SuitsToss/Station", use=True),
]
