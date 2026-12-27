"""The secret lab's front office, airlock and both passages. See docs/secret_lab.md.

Signs, dials and charts come from the sheet that tools/assets/lab_front.py draws.
"""
from lab_kit import *
from office_furniture import shelf_of, thing

S = "secret_lab/front_"
# Colors of the floor lines, muted so that only warnings are bright. As in tools/assets/lab_front.py.
LINES = {"signals": "#5f7180", "files": "#6b695f", "hangar": "#9a6c49", "physics": "#875047", "life": "#69784f", "canteen": "#9f8850"}
OFFICE_SOUTH = 7.13 # The face of the drab wall that hides the lab's

PROPS = {}


# The office
def counter():
    """From the east wall, at x -3.7 here, to a free end at 1.6. The clerk's side is -Z."""
    b_ = [s(5.3, 0.99, 0.5, -1.05, 0.0, 0, "none"), *thing("counter"), *thing("counter_things", 0, 1.0)]
    for i, (low, high, seed) in enumerate(((0, .97, 3), (1.05, 1.7, 8), (2.1, 3.02, 5), (3.6, 4.1, 12), (4.24, 5.1, 21))): # What the clerk keeps under it
        b_ += shelf_of(-3.62 + low, -3.62 + high, 0.142, -0.08, 0.36, seed, 0.22, 180, ("box", "carton", "carton")) + shelf_of(-3.6 + low, -3.64 + high, 0.542, -0.08, 0.34, seed + 40, 0.22, 180, ("book", "box", "book"))
    return prop(b_, script=S + "counter", merge=True)


PROPS["lab_front_sign"] = prop([], script=S + "sign")
PROPS["lab_front_counter"] = counter()
PROPS["lab_front_low_rail"] = prop([s(2.3, 0.85, 0.07, 0, 0, 0, "none"), *thing("low_rail")], merge=True)
PROPS["lab_front_gate"] = prop([], script=S + "gate")
PROPS["lab_front_cabinet"] = prop([b(2.3, 0.006, 0.012, -0.5, 0, 0.1, STEEL), b(2.3, 0.006, 0.012, -0.5, 0, 0.34, STEEL),
                                   b(1.1, 0.002, 0.3, -0.55, 0.0005, 0.22, "#4a3a28 r0.35")], script=S + "cabinet") # A track, and where the wax is worn
PROPS["lab_front_files"] = prop([s(0.52, 1.38, 0.58, 0, 0, 0, "none"), *thing("files")], script=S + "drawers", merge=True)
PROPS["lab_front_file_top"] = prop([hit(0.42, 0.31, 0.36, 0, 0, 0), *file_box(0.42, 0.31, 0.36, 0, 0, 0)], merge=True)
desk = [s(1.62, 0.04, 0.8, 0, 0.72, 0, "none"), s(0.69, 0.5, 0.02, 0, 0.2, -0.32, "none"), *thing("desk"), *thing("desk_things", 0, 0.76)]
desk += [s(0.42, 0.72, 0.68, x, 0, 0, "none") for x in (-0.56, 0.56)]
PROPS["lab_front_desk"] = prop(desk, script=S + "drawers", merge=True)


def chair(kind):
    """A wooden office chair. The sitter faces +Z."""
    return prop([hit(0.44, 0.47, 0.43, 0, 0, 0), hit(0.42, 0.45, 0.04, 0, 0.47, -0.23), *seat(kind)], merge=True, seats=[{"at": [0, 0.49, 0.02], "size": [0.5, 0.95, 0.5]}])


PROPS["lab_front_chair"] = chair("office_oak")
PROPS["lab_front_desk_chair"] = chair("banker_oak")
# The weighing bench
bench = [s(2.15, 0.05, 0.76, 0, 0.85, 0, "none"), s(2.05, 0.6, 0.3, 0, 0.2, -0.2, "none"), *thing("table")]
bench += [s(0.07, 0.85, 0.07, x, 0, z, "none") for x in (-1.0, 1.0) for z in (-0.31, 0.31)]
bench += [b(0.42, 0.002, 0.28, -0.56, 0.9, 0.125, "#55604a r0.95")] # Felt under the things
bench += [b(0.46, 0.022, 0.2, 0.42, 0.9, 0.1, "walnut", r=0.005), b(0.46, 0.12, 0.012, 0.42, 0.915, -0.045, "walnut", r=0.004, turn=[-14, 0, 0])] # The weights' box and its lid
bench += carton(0.5, 0.26, 0.34, -0.6, 0.23, -0.06, seed=2) + file_box(0.34, 0.2, 0.3, 0.1, 0.23, -0.06)
for w, h, x, y, cover in ((0.36, 0.05, 0.6, 0.23, "brown"), (0.34, 0.045, 0.61, 0.28, "red"), (0.36, 0.04, 0.6, 0.325, "green")):
    bench += standing_book(w, h, 0.27, x, y, -0.05, cover, "lying")
PROPS["lab_front_balance"] = prop(bench, script=S + "balance", merge=True)
PROPS["lab_front_weights"] = prop([hit(0.92, 0.2, 0.18, 0.02, 0, 0), *thing("weights")], merge=True)
PROPS["lab_front_yardstick"] = prop([b(1.1, 0.24, 0.02, 0, -0.12, 0.01, "#7d5f3c r0.5", r=0.008)] + [b(0.02, 0.05, 0.05, x, -0.045, 0.035, "brass", r=0.004) for x in (-0.36, 0.36)] + [b(0.24, 0.024, 0.003, 0, -0.105, 0.021, "brass")], script=S + "yardstick", merge=True)
PROPS["lab_front_measures"] = prop([s(1.8, 1.02, 0.42, 0, 0, 0, "none"), *thing("measures")], script=S + "measures", merge=True)
PROPS["lab_front_second"] = prop(thing("regulator"), script=S + "second", merge=True)
PROPS["lab_front_fan"] = prop([lathe([[0, 0], [0.09, 0], [0.092, 0.012], [0.05, 0.03], [0.014, 0.05], [0.012, 0.2], [0, 0.21]], 0, 0, 0, "#54584f r0.45", 20), b(0.03, 0.016, 0.02, 0, 0.022, 0.07, ALUMINUM, r=0.004)], script=S + "fan")
PROPS["lab_front_typewriter"] = prop([], script=S + "typewriter")
# A snake plant, which asks for nothing, on a stand
plant = [s(0.3, 0.7, 0.3, 0, 0, 0, "none"), *thing("stand"), lathe([[0, 0], [0.1, 0], [0.125, 0.2], [0.135, 0.205], [0.135, 0.235], [0.12, 0.235], [0.115, 0.2], [0, 0.2]], 0, 0.422, 0, "#8a5a44 r0.8", 22), cyl(0.3, 0.012, 0, 0.422, 0, "#77756b r0.6")]
PROPS["lab_front_plant"] = prop(plant, models=[model("snake_plant", 0, 0.607, 0, 40, 1.05)])
# A coat stand with a raincoat and a hat
coats = [s(0.24, 1.75, 0.24, 0, 0, 0, "none"), *thing("coat_stand", kit="lab_files")]
coats += made("coat_rain", 0.126, 1.7, 0.053, 67) + made("basement_fedora_gray", 0, 1.735, 0, 40, tip=(0, 7), kit="basement_fedora_gray")
PROPS["lab_front_coats"] = prop(coats, merge=True)
# A shelf of binders, all the same
binders = thing("bracket_shelf")
for i in range(17):
    x = -0.68 + i * 0.076
    binders += standing_book(0.066, 0.3, 0.23, x + (0.03 if i == 16 else 0), 0.027, 0.13, ("green", "gray", "green")[i * 7 % 3], "plain") if i < 16 else []
    if i < 16: binders += [b(0.046, 0.07, 0.002, x, 0.17, 0.246, PAPER), b(0.034, 0.006, 0.002, x, 0.215, 0.247, "#3a372e r0.9"), b(0.026, 0.006, 0.002, x, 0.2, 0.247, "#3a372e r0.9")]
PROPS["lab_front_binders"] = prop(binders, merge=True)
low = [s(1.5, 0.86, 0.3, 0, 0, 0.16, "none"), *thing("low_shelf")]
for i, (x, y) in enumerate(((-0.715, 0.09), (0.02, 0.09), (-0.715, 0.47), (0.02, 0.47))):
    low += shelf_of(x, x + 0.69, y, 0.16, 0.34, 60 + i, 0.21, 0, (("box", "carton"), ("book", "box"), ("book",), ("book", "book", "box"))[i])
low += file_box(0.4, 0.28, 0.28, -0.42, 0.863, 0.16, 4, "green") + standing_book(0.32, 0.05, 0.22, 0.28, 0.863, 0.16, "red", "lying", 8) + standing_book(0.3, 0.045, 0.21, 0.29, 0.913, 0.16, "gray", "lying", -5) + made("geranium", 0.55, 0.863, 0.15, 30, 0.8)
PROPS["lab_front_low_shelf"] = prop(low, merge=True)
PROPS["lab_front_mat"] = prop(thing("mat"), merge=True)
PROPS["lab_front_post"] = prop(thing("post"), merge=True)

# The airlock
arch = [s(0.24, 2.2, 0.72, x, 0, 0, "none") for x in (-0.74, 0.74)] + [s(1.72, 0.26, 0.72, 0, 2.2, 0, "none"), *thing("shower")]
PROPS["lab_front_shower"] = prop(arch, script=S + "shower", merge=True)
suits = [b(2.7, 0.02, 0.3, 0, 2.02, 0.04, SAND, r=0.006), tube([[-1.3, 0, 0], [1.3, 0, 0]], 0.014, STEEL, 0, 1.985, 0, 10)] + [b(0.03, 0.2, 0.26, x, 1.86, 0.0, SAND, r=0.005) for x in (-1.32, 1.32)]
suits += [b(0.36, 0.055, 0.006, (i - 2) * 0.5, 1.975, 0.193, IVORY) for i in range(5)] + [s(2.7, 2.0, 0.2, 0, 0, 0.0, "none")]
suits += [b(2.7, 0.03, 0.34, 0, 0.1, 0.1, SAND, r=0.006)] + [b(0.03, 0.1, 0.3, x, 0, 0.1, SAND) for x in (-1.3, 0, 1.3)]
for i in range(4): # Boots under them
    suits += made("basement_boots_black", (i - 2) * 0.5, 0.13, 0.12, (3, -5, 8, -2)[i], kit="basement_boots_black")
PROPS["lab_front_suits"] = prop(suits, script=S + "suits", merge=True)
PROPS["lab_front_board"] = prop(thing("board"), script=S + "board", merge=True)
PROPS["lab_front_alarm"] = prop(thing("alarm"), script=S + "alarm", merge=True)
PROPS["lab_front_beacon"] = prop(thing("beacon"), script=S + "beacon", merge=True)
PROPS["lab_front_geiger"] = prop(thing("geiger_shelf"), script=S + "geiger", merge=True)
PROPS["lab_front_punch"] = prop([s(0.28, 0.44, 0.12, -0.12, -0.2, 0.06, "none"), *thing("time_clock")], script=S + "punch", merge=True)


def long_seat(wide, places, slats=False):
    c = [s(wide, 0.44, 0.34, 0, 0, 0, "none"), *(thing("slat_bench") if slats else seat("bench_brown", size=(wide, 0.475, 0.4)))]
    step = wide / places
    return prop(c, merge=True, seats=[{"at": [(i - (places - 1) / 2) * step, 0.47, 0.02], "size": [step - 0.06, 0.95, 0.44]} for i in range(places)])


PROPS["lab_front_bench"], PROPS["lab_front_slats"] = long_seat(1.5, 3), long_seat(1.5, 3, True)
PROPS["lab_front_rail"] = prop([s(1.38, 1.0, 0.05, 0, 0, 0, "none"), tube([[-0.69, 0, 0], [-0.69, 0.92, 0], [-0.65, 0.98, 0], [0.65, 0.98, 0], [0.69, 0.92, 0], [0.69, 0, 0]], 0.022, YELLOW, 0, 0, 0, 10), tube([[-0.69, 0, 0], [0.69, 0, 0]], 0.016, YELLOW, 0, 0.5, 0, 8),
                                cyl(0.09, 0.012, -0.69, 0, 0, YELLOW), cyl(0.09, 0.012, 0.69, 0, 0, YELLOW), b(0.5, 0.14, 0.012, 0, 0.66, 0, YELLOW, r=0.004)] + [tube([[-0.2 + i * 0.1, 0, 0], [-0.14 + i * 0.1, 0.12, 0]], 0.014, MAGENTA, 0, 0.67, 0.0, 5) for i in range(5)])

# The passages
PROPS["lab_front_phone"] = prop([b(0.17, 0.3, 0.08, 0, -0.14, 0.04, BAKELITE, r=0.02), b(0.15, 0.17, 0.04, 0, -0.07, 0.08, BAKELITE, r=0.018), b(0.03, 0.035, 0.05, -0.05, 0.145, 0.06, BAKELITE, r=0.01), b(0.03, 0.035, 0.05, 0.05, 0.145, 0.06, BAKELITE, r=0.01),
                                 b(0.18, 0.21, 0.003, 0.27, -0.105, 0.0015, STEEL)], script=S + "phone", merge=True)
PROPS["lab_front_address"] = prop(thing("address"), script=S + "address", merge=True)
PROPS["lab_front_horn"] = prop([b(0.1, 0.1, 0.05, 0, -0.05, 0.025, STONE, r=0.01), {**lathe([[0, 0], [0.035, 0], [0.04, 0.08], [0.075, 0.15], [0.15, 0.2], [0.155, 0.21], [0.146, 0.21], [0.07, 0.16], [0.03, 0.1], [0, 0.1]], 0, -0.055, 0.15, STONE, 20), "turn": [115, 0, 0]}, sph(0.07, 0.07, 0.07, 0, -0.03, 0.12, DARK, 10)], script=S + "horn")
lockers = [s(1.62, 0.1, 0.44, 0, 0, 0.22, "none"), s(1.62, 1.95, 0.02, 0, 0.1, 0.01, "none"), s(1.62, 0.15, 0.44, 0, 1.9, 0.22, "none")]
lockers += [s(0.016, 1.8, 0.42, -0.8 + i * 0.4, 0.1, 0.22, "none") for i in range(5)] + thing("lockers")
PROPS["lab_front_lockers"] = prop(lockers, script=S + "lockers", merge=True)
PROPS["lab_front_fountain"] = prop([s(0.44, 0.9, 0.38, 0, 0, 0, "none"), *thing("fountain")], script=S + "fountain", merge=True)
PROPS["lab_front_days"] = prop(thing("day_board"), script=S + "days", merge=True)
PROPS["lab_front_button"] = prop(thing("button_box"), script=S + "button", merge=True)


def three_chairs():
    c, seats = thing("trial_chairs"), []
    for i, high in enumerate((0.2, 0.44, 0.78)):
        x = -0.85 + i * 0.85
        c += [s(0.42, high, 0.4, x, 0, 0, "none"), s(0.4, 0.16, 0.03, x, high + 0.24, -0.2, "none")]
        seats.append({"at": [x, high, 0.0], "size": [0.5, high + 0.5, 0.46]})
    # Their board
    c += [b(1.62, 0.5, 0.016, 0.08, 1.32, -0.455, STONE, r=0.006), b(0.66, 0.36, 0.004, 0.45, 1.39, -0.448, PAPER)]
    c += [b(1.65, 0.018, 0.026, 0.08, y, -0.45, ALUMINUM) for y in (1.306, 1.815)] + [b(0.018, 0.527, 0.026, 0.08 + k * 0.816, 1.306, -0.4505, ALUMINUM) for k in (-1, 1)]
    return prop(c, script=S + "chairs", seats=seats, merge=True)


PROPS["lab_front_chairs"] = three_chairs()
# What stands about in the passages
PROPS["lab_front_cupboard"] = prop([s(0.92, 1.84, 0.45, 0, 0, 0.23, "none"), *thing("cupboard")], merge=True)
PROPS["lab_front_cupboard_load"] = prop([s(0.92, 1.84, 0.45, 0, 0, 0.23, "none"), *thing("cupboard"), *carton(0.42, 0.24, 0.32, -0.2, 1.842, 0.24, 5, seed=1), *file_box(0.36, 0.25, 0.3, 0.24, 1.842, 0.23, -6, "gray")], merge=True)
PROPS["lab_front_buckets"] = prop([hit(0.9, 0.36, 0.28, 0, -0.32, 0.16), *thing("buckets")], merge=True)
load = [s(1.5, 0.62, 0.44, 0, 0, 0.24, "none"), s(0.5, 0.36, 0.44, -0.46, 0.62, 0.24, "none")]
load += stored("crate_gray", 0.72, 0.54, 0.44, -0.4, 0, 0.24, 2) + carton(0.44, 0.34, 0.36, 0.26, 0, 0.24, -4, seed=0) + carton(0.4, 0.28, 0.34, 0.27, 0.34, 0.23, 6, seed=1) + file_box(0.4, 0.28, 0.32, -0.55, 0.54, 0.24, 3, "gray") + parcel(0.3, 0.17, 0.22, -0.16, 0.54, 0.24, 15, "brown") + carton(0.34, 0.3, 0.3, 0.64, 0, 0.2, 12, seed=2)
PROPS["lab_front_stores"] = prop(load, merge=True)
truck = [s(0.54, 1.15, 0.62, 0, 0, 0.27, "none")]
truck += carton(0.44, 0.34, 0.34, 0, 0.022, 0.345, 0, seed=0) + carton(0.42, 0.3, 0.33, 0.01, 0.362, 0.345, 2, seed=1) + parcel(0.32, 0.2, 0.24, -0.03, 0.662, 0.31, -6, "tan")
PROPS["lab_front_truck"] = prop(truck, models=[model("hand_truck", 0, 0, 0)])
PROPS["lab_front_mail"] = prop([s(0.96, 0.66, 0.03, 0, -0.29, 0.015, "none"), *thing("mail_rack")], script=S + "mail", merge=True)
PROPS["lab_front_clocks"] = prop(thing("clock_case"), script=S + "clocks", merge=True)
PROPS["lab_front_extinguisher"] = prop(thing("extinguisher_hook"), script=S + "extinguisher", merge=True)
# Pipes and trays under the passages' ceilings
pipes = [tube([[-3, 0, 0], [3, 0, 0]], r, m, 0, y, z, 10) for r, m, y, z in ((0.05, IVORY, 0.12, 0.13), (0.03, SAND, 0.14, 0.24), (0.018, STEEL, 0.13, 0.31))]
pipes += [b(0.03, 0.04, 0.36, x, 0.17, 0.18, STEEL) for x in (-2.4, -0.8, 0.8, 2.4)] + [b(0.03, 0.16, 0.03, x, 0.04, 0.02, STEEL) for x in (-2.4, -0.8, 0.8, 2.4)] + [cyl(0.116, 0.03, x, 0.112, 0.13, STEEL, turn=[0, 0, 90]) for x in (-1.6, 1.6)] + [cyl(0.104, 0.05, 2.0, 0.095, 0.13, MAGENTA, turn=[0, 0, 90])]
PROPS["lab_front_pipes"] = prop(pipes, merge=True, lods=True)


def stripe(points, color, layer):
    """A painted line along points on the floor, 6 cm wide."""
    out = []
    for (x0, z0), (x1, z1) in zip(points, points[1:]):
        w, d = abs(x1 - x0) + 0.06, abs(z1 - z0) + 0.06
        out.append(b(w, 0.002 + layer * 0.0006, d, (x0 + x1) / 2, 0, (z0 + z1) / 2, color))
    return out


# From the airlock's door, x -7: west to signals, north to the hangar, and through it to the east passage.
routes = {
    "hangar": [[-7.36, 1.18], [-7.36, -0.35], [-8.9, -0.35], [-8.9, -2.55]],
    "signals": [[-7.45, 1.18], [-7.45, 0.35], [-14.6, 0.35], [-14.6, 1.18]],
    "files": [[-7.27, 1.18], [-7.27, 0.25], [-14.35, 0.25], [-14.35, 1.18]],
    "physics": [[-7.18, 1.18], [-7.18, -2.65], [3.2, -2.65], [3.2, -1.05], [12.5, -1.05], [12.5, -2.08]],
    "life": [[-7.09, 1.18], [-7.09, -2.74], [3.11, -2.74], [3.11, -0.96], [13.5, -0.96], [13.5, 1.18]],
    "canteen": [[-7.0, 1.18], [-7.0, -2.83], [3.02, -2.83], [3.02, -0.87], [6.8, -0.87], [6.8, 1.18]],
}
PROPS["lab_front_lines"] = prop([q for i, (k, p) in enumerate(routes.items()) for q in stripe(p, LINES[k] + " r0.55", i)], script=S + "floor_words", merge=True)


for about in PROPS.values(): # A fine rounded edge isn't seen in a prop of many parts, and costs 300 triangles.
    if about.get("merge"):
        for box in about["boxes"]:
            if "shape" not in box and (box.get("radius", 1) <= 0.006 or box.get("radius", 1) <= 0.013 and max(box["size"]) < 0.5):
                del box["radius"]
for kind in ("chair", "desk_chair", "desk", "suits", "bench", "shower", "lockers", "counter", "measures", "files", "file_top", "coats", "binders", "chairs", "fountain", "mail", "balance", "second", "low_rail", "low_shelf", "weights", "clocks", "slats", "stores", "truck", "cupboard_load"):
    PROPS["lab_front_" + kind]["lods"] = True


def on_south(id, kind, x, y=None, z=1.2, **k): return P("front_" + id, "lab_front_" + kind, x, z, 180, y, **k) # Against a wall to the south, facing north
def on_north(id, kind, x, y=None, z=-2.1, **k): return P("front_" + id, "lab_front_" + kind, x, z, 0, y, **k)
def on_west(id, kind, x, z, y=None, **k): return P("front_" + id, "lab_front_" + kind, x, z, 90, y, **k)
def on_east(id, kind, x, z, y=None, **k): return P("front_" + id, "lab_front_" + kind, x, z, -90, y, **k)


def drawers(titles, papers={}):
    return [[0, 1.225 - i * 0.325, 0.48, 0.3, t, papers.get(i, "")] for i, t in enumerate(titles)]


def place():
    office = [
        P("front_counter", "lab_front_counter", 0.7, 3.55, 180),
        P("front_form", "document", 0.68, 3.5, 180, 1.0345, text="lab_front/form"),
        on_west("cabinet", "cabinet", -4.4, 5.5),
        P("front_low_rail", "lab_front_low_rail", -3.25, 3.55), P("front_gate", "lab_front_gate", -2.095, 3.55),
        on_west("files_a", "files", -4.09, 4.11, drawers=drawers(["INCHES", "FEET", "YARDS", "MISC."]), front=0.31, depth=0.55),
        on_west("files_b", "files", -4.09, 4.65, drawers=drawers(["1959–60", "1961", "1962", "COMPLAINTS"], {3: "lab_front/complaints"}), front=0.31, depth=0.55),
        P("front_box_a", "lab_front_file_top", -4.12, 4.11, 88, 1.385), P("front_box_b", "lab_front_file_top", -4.12, 4.64, 92, 1.385), P("front_box_c", "lab_front_file_top", -4.13, 4.12, 91, 1.695), P("front_box_d", "lab_front_file_top", -4.12, 4.66, 87, 1.695),
        on_east("files_c", "files", 4.09, 6.75, drawers=drawers(["PINTS", "QUARTS", "GALLONS", "BUSHELS"]), front=0.31, depth=0.55),
        on_east("files_d", "files", 4.09, 6.21, drawers=drawers(["OUNCES", "POUNDS", "TONS", "MISC."]), front=0.31, depth=0.55),
        P("front_desk", "lab_front_desk", 2.35, 5.2, 0, front=0.355, depth=0.5, has_files=False, plate="MISS E. CRANE",
          drawers=[[x, y, 0.37, h, "", d] for x, top in ((-0.56, "lab_front/memo"), (0.56, "")) for y, h, d in ((0.595, 0.14, top), (0.42, 0.15, ""), (0.205, 0.22, ""))]),
        P("front_desk_chair", "lab_front_desk_chair", 2.35, 6.0, 184),
        P("front_typewriter", "lab_front_typewriter", 2.3, 5.12, 0, 0.76),
        P("front_fan", "lab_front_fan", 1.75, 4.98, 20, 0.76),
        P("front_quarterly", "document", 1.75, 5.4, 12, 0.875, text="lab_front/quarterly"),
        P("front_bin", "waste_bin", 3.4, 5.7),
        P("front_balance", "lab_front_balance", -1.35, 6.72, 180), P("front_weights", "lab_front_weights", 0.35, 6.98, 180), on_south("low_shelf", "low_shelf", 2.4, None, OFFICE_SOUTH),
        on_south("yardstick", "yardstick", 0.95, 1.62, OFFICE_SOUTH), P("front_certificate", "document", 0.95, OFFICE_SOUTH - 0.012, 180, 1.36, text="lab_front/certificate", standing=True, fixed=True),
        on_south("equivalents", "sign", -1.35, 2.0, OFFICE_SOUTH, picture="equivalents", scale_by=1.15), on_south("calendar", "sign", 0.05, 1.75, OFFICE_SOUTH, picture="calendar", is_paper=True),
        on_south("title", "sign", 2.35, 2.2, OFFICE_SOUTH, picture="office", scale_by=1.2),
        P("front_measures", "lab_front_measures", 2.55, 1.63, 0), on_north("standards", "sign", 2.55, 2.0, 1.4, picture="standards"),
        on_east("second", "second", 4.4, 2.6, 1.5),
        P("front_chair_a", "lab_front_chair", -3.5, 1.75), P("front_chair_b", "lab_front_chair", -2.85, 1.75), P("front_chair_c", "lab_front_chair", -2.2, 1.77, 5),
        P("front_radiator", "waiting_radiator", 4.4, 4.9, -90), P("front_plant", "lab_front_plant", 4.05, 1.78), P("front_coats", "lab_front_coats", 4.08, 5.62, -80),
        P("front_binders", "lab_front_binders", -2.85, 1.4, 0, 1.75), P("front_mat", "lab_front_mat", 0.0, 1.95),
    ]
    airlock = [
        P("front_shower", "lab_front_shower", -7.0, 3.55), on_east("shower_sign", "sign", -4.655, 4.45, 1.55, picture="shower"),
        P("front_rail", "lab_front_rail", -5.42, 3.55),
        on_west("board", "board", -9.4, 3.3, 1.55), on_west("punch", "punch", -9.4, 4.55, 1.45), on_west("geiger", "geiger", -9.28, 5.6, 1.12),
        on_west("trefoil", "sign", -9.4, 5.6, 1.72, picture="trefoil"),
        on_south("suits", "suits", -7.6, None, 7.05), P("front_airlock_bench", "lab_front_slats", -5.4, 6.95, 180),
        on_south("come_in", "sign", -5.4, 1.75, 7.2, picture="come_in"), on_east("rules", "sign", -4.655, 2.0, 2.45, picture="stripes"),
        P("front_house_rules", "document", -4.667, 3.6, -90, 1.6, text="lab_front/house_rules", standing=True, fixed=True),
        on_east("alarm", "alarm", -4.655, 2.0, 1.4), on_north("horn_airlock", "horn", -9.0, 2.6, 1.4), on_north("beacon_airlock", "beacon", -5.6, 2.55, 1.5),
        on_north("way_on", "sign", -7.0, 2.4, 1.4, picture="stripes", scale_by=1.6), on_north("phone_airlock", "phone", -8.6, 1.45, 1.4),
    ]
    west = [
        P("front_lines", "lab_front_lines", 0, 0, labels=[["SIGNALS", -11.0, 0.52, 180, LINES["signals"]], ["CRATES · BRIEFING", -11.0, 0.12, 180, LINES["files"]], ["HANGAR", -8.35, -1.3, 0, LINES["hangar"]],
            ["PHYSICS", 9.5, -1.2, 180, LINES["physics"]], ["LIFE SCIENCES", 10.6, -0.8, 180, LINES["life"]], ["CANTEEN", 7.3, 0.35, 180, LINES["canteen"]]]),
        on_south("plan", "sign", -9.0, 1.6, picture="plan"), on_south("door_airlock", "sign", -7.0, 2.4, picture="door_airlock"),
        on_south("address", "address", -10.35, 1.5), on_south("phone_west", "phone", -11.4, 1.45),
        on_south("door_signals", "sign", -14.5, 2.32, picture="door_signals"),
        on_south("lockers_a", "lockers", -16.3, owners=["TULL", "VAIL", "HALASZ", "OKAFOR"]), on_south("lockers_b", "lockers", -17.95, owners=["ROURKE", "CRANE", "DELL", "SPARE"]),
        P("front_locker_bench", "lab_front_slats", -17.1, -1.85, 0),
        on_north("days", "days", -13.2, 1.75), on_north("door_hangar", "sign", -11.65, 1.75, picture="door_hangar"),
        P("front_lines_notice", "document", -5.85, 1.188, 180, 1.55, text="lab_front/lines", standing=True, fixed=True),
        on_south("fountain", "fountain", -4.75, None, 0.96), on_south("button", "button", -3.1, 1.4, 1.17),
        P("front_west_bench", "lab_front_bench", -4.4, -1.85, 0), on_north("extinguisher_west", "extinguisher", -2.6, 0.95),
        on_north("horn_west", "horn", -11.2, 2.62), on_south("horn_west_end", "horn", -3.9, 2.62, 1.17), on_south("beacon_west", "beacon", -12.6, 2.45, 1.1), on_north("beacon_west_end", "beacon", -5.4, 2.45, -2.0),
        on_north("cupboard_west", "cupboard_load", -15.3), on_north("buckets_west", "buckets", -14.35, 1.25), on_north("stores_west", "stores", -12.1), P("front_truck", "lab_front_truck", -19.3, -1.95, 14),
        on_south("bench_signals", "bench", -13.05, None, 0.98), on_north("cupboard_west_end", "cupboard", -6.2),
        P("front_pipes_w", "lab_front_pipes", -14.6, -2.1, 0, 2.66),
    ]
    east = [
        on_south("chairs", "chairs", 4.75, None, 0.71), on_south("door_canteen", "sign", 6.8, 2.32, picture="door_canteen"),
        on_south("mail", "mail", 8.95, 1.4), on_south("phone_east", "phone", 11.6, 1.45), on_south("door_life", "sign", 13.5, 2.32, picture="door_life"),
        P("front_east_bench", "lab_front_bench", 17.2, 0.95, 180), on_north("door_physics", "sign", 12.5, 2.4, picture="door_physics"),
        on_north("door_hangar_east", "sign", 4.6, 1.75, picture="door_hangar"), P("front_post", "lab_front_post", 4.0, -2.09),
        on_north("clocks", "clocks", 6.0, 1.9), on_north("extinguisher_east", "extinguisher", 11.2, 0.95),
        on_north("horn_east", "horn", 8.0, 2.6), on_south("horn_east_end", "horn", 16.0, 2.62), on_south("beacon_east", "beacon", 10.4, 2.45, 1.1), on_north("beacon_east_end", "beacon", 15.0, 2.45, -2.0),
        on_north("cupboard_east_a", "cupboard_load", 7.3), on_north("cupboard_east_b", "cupboard", 8.24), on_north("bench_east_north", "bench", 9.95, None, -1.88), on_north("stores_east", "stores", 15.9), on_north("buckets_east", "buckets", 17.0, 1.25),
        on_south("cupboard_east_end", "cupboard", 19.2), on_south("slats_east", "slats", 15.2, None, 0.98),
        P("front_pipes_e", "lab_front_pipes", 16.8, -2.1, 0, 2.66), on_east("trefoil_east", "sign", 19.85, -1.4, 1.6, picture="trefoil"),
    ]
    walls = [wall("front_false_south", [-4.4, 7.16], [4.4, 7.16], DRAB, thickness=0.06, height=2.9),
             wall("front_airlock_lining", [-4.63, 1.4], [-4.63, 7.2], WALL, [gap("front_way_in", 4.1, 1.1, 2.15)], thickness=0.05, height=3.0),
             # The shell draws the office's drab wall in the passages too. This hides it.
             wall("front_lining_west", [-5.0, 1.185], [-2.1, 1.185], WALL, thickness=0.03), wall("front_lining_east", [2.1, 1.185], [5.95, 1.185], WALL, thickness=0.03)]
    return {"props": office + airlock + west + east, "walls": walls}


def view(name, x, z, yaw, pitch=-4, y=1.67, **k): return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    view("office", 0.0, 1.6, 180), view("cabinet", -1.2, 3.6, 125, -8), view("bench", -1.3, 5.3, 180, -22), view("desk", 2.6, 6.6, 20, -22), view("office_north", -3.8, 6.6, 325, -6), view("counter", 0.7, 2.6, 180, -24),
    view("airlock", -4.95, 5.6, 65), view("airlock_back", -8.9, 1.9, 215, -4), view("board", -7.9, 3.4, 85, -6), view("suits", -7.4, 5.0, 180, -8), view("shower", -7.0, 5.5, 0, -2),
    view("alarm", -5.7, 2.0, 270, -8, 1.55), view("punch", -8.4, 4.8, 90, -8), view("doors", -11.2, 0.0, 215, -2), view("office_south", 0.6, 4.6, 180, -6), view("measures", 2.5, 2.9, 0, -18),
    view("west", -5.0, -0.4, 90, -6), view("west_end", -9.2, -0.5, 270, -8), view("west_south", -9.6, -1.5, 180, -4), view("lockers", -15.2, -1.0, 130, -6), view("days", -13.6, 0.6, 0),
    view("east", 2.6, -0.5, 270, -6), view("east_back", 19.4, -0.5, 90, -6), view("chairs", 4.75, -1.6, 180, -14), view("mail", 9.6, -0.7, 180, -6), view("clocks", 6.0, 0.6, 0),
    view("in_balance", -1.35, 5.6, 180, station="Generated/Props/FrontBalance/Station", use=True, fov=48), view("in_phone", -11.4, 0.0, 180, station="Generated/Props/FrontPhoneWest/Station", use=True, fov=50),
]
