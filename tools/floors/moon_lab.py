"""The laboratory: rocks and what is done with them, and the things outdoors that belong to it.

Everything seen is sculpted by tools/moon/models/lab_furniture.py, lab_machines.py and lab_outside.py. The
boxes here are only what it is solid with. Islands stand in two rows under the gantry, in x -3.9 to 3.9.

The rocks are ROCKS below, written to data/moon/moon_lab.json for game/props/moon/lab_rocks.gd. Their hints
are on the sketch map drawn by tools/assets/moon_lab.py, so change both together.
"""
import json
import math

from PIL import Image

from moon_kit import *

# id, name on the case, how it looks before anyone knows, x, z, turn, kilograms, look, thin section, label, what the slide shows
# look: shape (lump, slab, ball, jar), base and second colors, clasts (0..1) and their size, holes, gloss, metal
# thin: grain size, laths 0..1, opaque 0..1, beads 0..1, holes 0..1, strength of the colors, color in plain light
ROCKS = [
    ("basalt", "Mare Basalt", "Dark gray rock", -24, -190, 20, 3.1, dict(shape="lump", base="4a4a4c", second="6a6a6b", clasts=0.25, size=26), dict(grain=7, laths=0.9, opaque=0.35, colors=0.75, plain="c9b48e"),
        "Dark gray, heavy and fine grained, with no holes.", "Mare basalt. The gray needles are plagioclase. The colored grains are pyroxene and the black ones are ilmenite."),
    ("bubbles", "Vesicular Basalt", "Dark rock with holes", -26, 114, 60, 1.6, dict(shape="lump", base="504e4d", second="3a3938", clasts=0.2, size=14, holes=0.9), dict(grain=9, laths=0.6, opaque=0.3, holes=0.8, colors=0.7, plain="bfae92"),
        "Dark basalt with round holes left by gas bubbles.", "Vesicular basalt. The round black areas are empty holes left by gas bubbles."),
    ("breccia", "Breccia", "Rock made of fragments", -24, -103, 110, 2.7, dict(shape="lump", base="77736c", second="cfcac0", clasts=0.75, size=8), dict(grain=4, laths=0.25, opaque=0.15, broken=1.0, colors=0.5, plain="a69c88"),
        "Light and dark fragments joined into one rock.", "Breccia. These are broken pieces of several rocks in a fine matrix."),
    ("anorthosite", "Anorthosite", "White rock", 181, -24, 200, 2.0, dict(shape="lump", base="e6e2d8", second="c4c2bc", clasts=0.35, size=11, gloss=0.3), dict(grain=2.4, laths=0.0, twins=1.0, opaque=0.0, colors=0.12, plain="efece4"),
        "White, and made almost entirely of plagioclase feldspar.", "Anorthosite. The gray and black stripes are twinned crystals of plagioclase."),
    ("orange", "Orange Glass Soil", "Orange soil", 60, 24.5, 0, 0.6, dict(shape="jar", base="b8622a", second="9a5226", clasts=0.4, size=90), dict(grain=30, beads=1.0, opaque=0.2, colors=0.0, plain="e07a24"),
        "Orange soil made of very small glass beads.", "Orange glass beads. Glass stays black between crossed filters."),
    ("green", "Green Glass", "Pale green clod", 76, -6, 0, 0.9, dict(shape="lump", base="7f9a72", second="a9bd93", clasts=0.55, size=30, gloss=0.35), dict(grain=30, beads=0.8, opaque=0.05, colors=0.1, plain="b7d49a"),
        "A pale green clod that crumbles easily.", "Green glass beads. Glass stays black between crossed filters."),
    ("olivine", "Dunite", "Speckled green rock", 66, -91, 45, 2.9, dict(shape="lump", base="8c9155", second="5c6636", clasts=0.6, size=18, gloss=0.55), dict(grain=5, laths=0.0, opaque=0.04, colors=1.0, plain="dfe3c4"),
        "Olive green and coarse grained.", "Dunite. Nearly every grain is olivine, which shows bright colors between crossed filters."),
    ("ilmenite", "Ilmenite Basalt", "Black shiny rock", 45, -186, 80, 3.8, dict(shape="slab", base="26262a", second="4b4a52", clasts=0.4, size=20, gloss=0.75, metal=0.55), dict(grain=6, laths=0.4, opaque=0.8, colors=0.6, plain="c4a47c"),
        "Black, with flat shiny crystals of ilmenite.", "Ilmenite basalt. Ilmenite is opaque, so it is black with or without the filters."),
    ("iron", "Iron Meteorite", "Heavy brown rock", 145, 76, 10, 9.4, dict(shape="lump", base="5b4a3e", second="8a6a50", clasts=0.3, size=9, gloss=0.55, metal=0.85, iron=1.0), dict(grain=5, opaque=1.0, colors=0.0, plain="000000"),
        "Brown, metallic, and much heavier than the other rocks.", "Iron meteorite. Metal is opaque. The crystal pattern can be seen on the sawn face."),
    ("melt", "Impact Melt", "Smooth black slab", 12, -84, 0, 1.4, dict(shape="slab", base="37352f", second="59554b", clasts=0.3, size=10, holes=0.35, gloss=0.6), dict(grain=12, laths=0.5, opaque=0.2, holes=0.35, broken=0.4, colors=0.35, plain="8d7a5c"),
        "A smooth, dark slab from the floor of a crater.", "Impact melt. Fine crystals grew in the glass as it cooled."),
    ("hot", "KREEP Basalt", "Gray rock with a warm tint", -154, 142, 300, 2.2, dict(shape="lump", base="8a7d70", second="a3907c", clasts=0.45, size=16), dict(grain=8, laths=0.7, opaque=0.2, colors=0.55, plain="cdb28a"),
        "Gray with a warm tint, and slightly radioactive.", "KREEP basalt. It is rich in potassium, rare earth elements and phosphorus."),
    ("drop", "Impact Glass", "Black glass teardrop", 102, 24, 35, 0.3, dict(shape="drop", base="16171a", second="2c3036", clasts=0.1, size=20, gloss=0.95), dict(grain=30, beads=0.25, opaque=0.0, colors=0.0, plain="6d6a50"),
        "A teardrop of black glass.", "Impact glass. It has no crystals, so it stays black between crossed filters."),
    ("troctolite", "Troctolite", "Pale rock with green grains", 141, -118, 150, 2.4, dict(shape="lump", base="cfc9bc", second="8a8f5a", clasts=0.4, size=13, gloss=0.3), dict(grain=5, laths=0.25, twins=0.5, opaque=0.03, colors=0.8, plain="e2dfcc"),
        "Pale gray with olive green grains.", "Troctolite. The gray grains are plagioclase and the bright ones are olivine."),
    ("cut", "Unclassified", "Rock with one flat side", -205, -62, 210, 2.1, dict(shape="lump", base="5f6266", second="8b8e90", clasts=0.5, size=10, gloss=0.35, cut=True), dict(grain=6, laths=0.7, opaque=0.25, colors=0.9, plain="c4b69a"),
        "A basalt with one flat, polished side.", "Basalt. It contains plagioclase, pyroxene and ilmenite."),
]

# For the scans: how light each photograph is on average, and how far its color goes to the rock's base color
SCANS = {"anorthosite": (0.287, 0.3), "basalt": (0.086, 0.3), "breccia": (0.13, 0.3), "bubbles": (0.065, 0.3), "cut": (0.073, 0.3), "green": (0.114, 0.9), "hot": (0.135, 0.3), "ilmenite": (0.051, 0.3), "iron": (0.032, 0.9), "melt": (0.084, 0.3), "olivine": (0.089, 0.85), "troctolite": (0.205, 0.45)}
# What the spectrometer finds
MADE_OF = {"basalt": "silicon, iron and titanium", "bubbles": "silicon, iron and magnesium", "breccia": "silicon, aluminum and calcium", "anorthosite": "calcium, aluminum and silicon", "orange": "iron, titanium and a little zinc", "green": "silicon, iron and magnesium", "olivine": "magnesium, silicon and iron", "ilmenite": "iron, titanium and silicon", "iron": "iron and nickel", "melt": "silicon, aluminum and iron", "hot": "silicon, potassium and phosphorus", "drop": "silicon, aluminum and iron", "troctolite": "magnesium, aluminum and calcium", "cut": "silicon, iron and calcium"}


def write_rocks():
    lit = Image.open(R / "art/textures/moon/near.png")
    stones = _rocks()
    rows = []
    for id, name, seen, x, z, turn, kg, look, thin, label, slide in ROCKS:
        for q in stones: # Not inside another rock.
            assert math.hypot(q[0] - x, q[1] - z) > q[2] * 0.5 + 0.3, f"{id} is too near the rock at {q[:2]}"
        dark = lit.getpixel((round(x / 0.6) + 512, round(z / 0.6) + 512))[2] < 90
        if id in SCANS:
            look = {**look, "mean": SCANS[id][0], "tint": SCANS[id][1]}
        rows.append(json.dumps(dict(id=id, name=name, title=seen, at=[x, z], turn=turn, kg=kg, look=look, thin=thin, label=label, slide=slide, made_of=MADE_OF[id], **({"dark": True} if dark else {}))))
    (R / "data/moon/moon_lab.json").write_text('{\n  "rocks": [\n    ' + ",\n    ".join(rows) + "\n  ]\n}\n")


def _rocks(): return json.loads((R / "data/moon/rocks.json").read_text())["rocks"]


write_rocks()


def lab(file, *only, at=(0, 0, 0), turn=None):
    o = {"scene": f"res://art/models/moon_lab/{file}.glb", "at": [rn(q) for q in at]}
    if turn: o["turn"] = turn
    if only: o["only"] = list(only)
    return o


def made(file, *solids, only=(), script=None, **k):
    return prop([hit(*q) for q in solids], models=[lab(file, *only)], script=f"moon/lab_{script}" if script else None, merge=False, **k)


# What stands still is one model for each wall and one for the islands: tools/moon/models/lab_together.py. The
# middle bench shows the north wall, the chart chest the south, the dry storage the west, the drawers the east
# and the gantry the islands. So whoever moves a thing here moves it there too.
def bench(w, models=()):
    return prop([hit(w, 0.9, 0.66, 0, 0, 0), hit(w, 0.12, 0.12, 0, 0.9, -0.3)], models=[lab(q) for q in models], merge=False)


def solid(*boxes, script=None):
    return prop([hit(*q) for q in boxes], script=f"moon/lab_{script}" if script else None, merge=False)


PROPS = {
    "moon_lab_rocks": prop([], script="moon/lab_rocks"),
    # Along the walls
    "moon_lab_bench_sink": bench(3.2), "moon_lab_bench": bench(3.2, ["north"]), "moon_lab_bench_east": bench(2.6),
    "moon_lab_tap": prop([], script="tap"),
    "moon_lab_shelves": solid((1.7, 0.8, 0.28, 0, 0, 0)),
    "moon_lab_hood": solid((1.6, 0.93, 0.8, 0, 0, 0), (1.6, 1.38, 0.3, 0, 0.93, -0.25), (0.14, 1.38, 0.75, -0.73, 0.93, 0), (0.14, 1.38, 0.75, 0.73, 0.93, 0), (1.6, 0.32, 0.75, 0, 2.0, 0), script="hood"),
    "moon_lab_cylinders": solid((1.1, 1.6, 0.32, 0, 0, 0)),
    "moon_lab_dry": made("west", (1.16, 2.0, 0.5, 0, 0, 0)),
    "moon_lab_books": solid((1.12, 2.05, 0.4, 0, 0, 0)), "moon_lab_tins": solid((1.12, 2.05, 0.4, 0, 0, 0)),
    "moon_lab_racks": solid((1.2, 2.0, 0.54, 0, 0, -0.02), (0.56, 0.04, 0.28, 0.3, 0.86, 0.36), script="rack"),
    "moon_lab_oven": solid((0.72, 0.69, 0.6, 0, 0, 0), (0.7, 0.74, 0.03, 0, 0.69, -0.27), (0.06, 0.74, 0.56, -0.32, 0.69, 0), (0.06, 0.74, 0.56, 0.32, 0.69, 0), (0.7, 0.16, 0.56, 0, 1.27, 0), script="door"),
    "moon_lab_locker": solid((0.6, 1.94, 0.46, 0, 0, -0.02), script="door"),
    "moon_lab_locker_coat": prop([b(0.52, 0.012, 0.012, 0, 1.46, 0, STEEL), b(0.3, 0.13, 0.24, 0, 1.54, 0, "#b98a4a r0.85", r=0.006), b(0.302, 0.035, 0.242, 0, 1.655, 0, "#a87a3c r0.85", r=0.006), b(0.12, 0.05, 0.002, 0, 1.58, 0.121, "#f2ead2 r0.8")],
        models=[model("haunted_coats", 0, 1.45, -0.01, only=["Laboratory"], scale=0.84), model("clothes_oxfords", 0, 0.115, 0.04)]),
    "moon_lab_locker_things": prop([], models=[model("moon_lab_stores", 0, 0.035)]),
    "moon_lab_drawers": made("east", (1.4, 1.17, 0.5, 0, 0, -0.02), script="drawers"),
    "moon_lab_centrifuge": solid((0.62, 0.86, 0.62, 0, 0, 0), script="centrifuge"),
    "moon_lab_seismograph": solid((1.5, 0.78, 0.7, 0, 0, 0), (0.95, 0.42, 0.4, 0, 0.78, -0.08), script="seismograph"),
    "moon_lab_receiver": solid((1.4, 0.78, 0.7, 0, 0, 0), (1.3, 0.76, 0.42, 0, 0.78, -0.13), script="receiver"),
    "moon_lab_board": solid((2.08, 1.2, 0.04, 0, 0, 0), script="board"), "moon_lab_chest": made("south", (1.98, 0.92, 0.46, 0, 0, 0)),
    "moon_lab_case": solid((2.6, 0.86, 0.6, 0, 0, 0), (2.6, 0.2, 0.6, 0, 0.86, 0), script="case"),
    "moon_lab_bags": solid(script="bags"),
    # On the benches
    "moon_lab_microscope": prop([hit(0.2, 0.42, 0.26, 0, 0, 0), b(0.34, 0.05, 0.2, 0.42, 0, 0.02, SAGE_DARK, r=0.006)], models=[model("moon_lab_polarizing")], script="moon/lab_microscope", merge=False),
    "moon_lab_saw": made("saw", (0.78, 0.1, 0.52, 0, 0, 0), (0.24, 0.42, 0.24, -0.24, 0.1, -0.12), only=["Body"], script="saw"),
    "moon_lab_scale": made("scale", (0.3, 0.12, 0.34, 0, 0, 0), (0.26, 0.34, 0.09, 0, 0.07, -0.12), only=["Body"], script="scale"),
    "moon_lab_recorder": made("recorder", only=["Body"], script="recorder"),
    "moon_lab_lamp": made("lamp_stand", script="lamp"),
    "moon_lab_glassware": made("glassware", only=["Work"]), "moon_lab_glassware_ready": made("glassware", only=["Ready"]),
    "moon_lab_stool": made("stool", (0.34, 0.62, 0.34, 0, 0, 0), seats=[{"at": [0, 0.665, 0], "size": [0.5, 0.8, 0.5]}]),
    "moon_lab_picture": prop([], script="moon/lab_picture"),
    # The islands
    "moon_lab_table": solid((2.4, 0.15, 1.0, 0, 0.75, 0), (2.2, 0.5, 0.8, 0, 0.0, 0), script="table"),
    "moon_lab_bell": solid((0.62, 0.75, 0.62, 0, 0, 0), (0.5, 1.45, 0.5, 0, 0.75, 0), script="bell"),
    "moon_lab_chamber": solid((1.62, 0.86, 0.74, 0, 0, 0), (0.88, 0.86, 0.1, -0.3, 0.84, -0.32), (0.1, 0.76, 0.6, -0.69, 0.84, 0), (0.1, 0.76, 0.6, 0.09, 0.84, 0), (0.76, 0.1, 0.6, -0.3, 1.52, 0), (0.52, 0.95, 0.66, 0.53, 0.86, -0.02), script="door"),
    "moon_lab_cabinet": solid((1.55, 1.24, 0.78, 0.275, 0, 0), (1.55, 0.5, 0.5, 0.275, 1.24, -0.15), (0.45, 1.36, 0.42, -0.7, 0, 0), script="cabinet"),
    "moon_lab_glove_box": solid((1.2, 0.9, 0.7, 0, 0, 0), (1.2, 0.65, 0.45, 0, 0.9, -0.12), script="glove_box"),
    "moon_lab_spectrometer": solid((1.75, 0.78, 0.8, 0, 0, 0), (1.6, 0.55, 0.5, 0, 0.78, -0.1), script="spectrometer"),
    "moon_lab_carousel": solid((0.8, 1.85, 0.8, 0, 0, 0), script="carousel"),
    "moon_lab_gantry": prop([], models=[lab("islands")]),
    # Outdoors
    "moon_lab_carrier": made("cart", (0.9, 0.75, 0.46, 0, 0, 0), script="bags"),
    "moon_lab_seismometer": made("seismometer", (0.45, 0.45, 0.45, 0, 0, 0), script="seismometer"),
    "moon_lab_central": made("central", (0.7, 0.66, 0.5, 0, 0, 0), (0.5, 0.6, 0.5, 1.05, 0, -0.2), script="outdoors"),
    "moon_lab_thumper": made("thumper", (0.75, 1.0, 0.75, 0, 0, 0), (0.1, 1.1, 0.1, 0.95, 0, 0.7), only=["Tower"], script="thumper"),
    "moon_lab_probe": made("probe", (1.3, 1.1, 1.2, 0, 0.3, 0), (0.3, 2.4, 0.3, 0, 0.6, 0), only=["Probe"], script="probe"),
    # The tee: a square of green carpet, a bucket, a rack with the club, and a sign
    "moon_lab_golf": made("golf", (1.5, 0.035, 1.5, 0, 0, 0), (0.08, 0.95, 0.7, 1.05, 0, -0.2), (1.0, 1.5, 0.06, -1.7, 0, -0.88), only=["Tee"], script="golf"),
}


def pic(id, x, z, yaw, y, texture, w, h, title, **k): return P(id, "moon_lab_picture", x, z, yaw, y=y, texture=texture, width=w, height=h, title=title, **k)


def paper(id, x, z, yaw, y, text, **k): return P(id, "document", x, z, yaw, y=y, text="moon_lab/" + text, **k)


NORTH, TOP, BACK, FRONT = -11.5, 0.9, -8.95, -6.55


def place():
    inside = [
        P("lab_rocks", "moon_lab_rocks", 0, 0),
        # Along the north wall, under the ports: washing and weighing, looking, cutting, and what gives off fumes
        P("lab_bench_west", "moon_lab_bench_sink", -3.2, NORTH), P("lab_bench_middle", "moon_lab_bench", 0, NORTH), P("lab_bench_east", "moon_lab_bench_east", 2.9, NORTH), P("lab_hood", "moon_lab_hood", 5.15, -11.57), P("lab_cylinders", "moon_lab_cylinders", -5.4, -11.78),
        P("lab_shelves_west", "moon_lab_shelves", -1.5, -11.83, y=1.42), P("lab_shelves_east", "moon_lab_shelves", 1.5, -11.83, y=1.42),
        P("lab_tap", "moon_lab_tap", -3.9, -11.55), P("lab_glassware", "moon_lab_glassware", -2.85, -11.45, y=TOP),
        P("lab_microscope", "moon_lab_microscope", -1.75, -11.42, y=TOP), P("lab_microscope_lamp", "moon_lab_lamp", -2.3, -11.55, 20, y=TOP), P("lab_stool_1", "moon_lab_stool", -1.75, -10.75),
        P("lab_scale", "moon_lab_scale", 1.45, -11.4, y=TOP), P("lab_saw", "moon_lab_saw", 2.95, -11.42, y=TOP), P("lab_recorder", "moon_lab_recorder", 0.62, -11.45, -8, y=TOP),
        paper("lab_notebook", 0.0, -11.35, 6, TOP + 0.004, "notebook"), P("lab_stool_2", "moon_lab_stool", 0.05, -10.75), paper("lab_colors", -1.02, -11.33, -9, TOP + 0.004, "colors"),
        P("lab_glassware_2", "moon_lab_glassware_ready", 3.8, -11.45, y=TOP), paper("lab_saw_card", 2.2, -11.33, -8, TOP + 0.004, "saw"),
        pic("lab_photo_tsiolkovsky", -4.15, -11.89, 0, 1.85, "photo_tsiolkovsky", 0.55, 0.528, "photograph"), pic("lab_photo_copernicus", 3.86, -11.89, 0, 1.85, "photo_copernicus", 0.5, 0.626, "photograph"),
        # The islands: sorting, and the feather and the vacuum chamber
        P("lab_gantry", "moon_lab_gantry", 0, (BACK + FRONT) / 2),
        P("lab_table", "moon_lab_table", -2.35, FRONT), P("lab_stool_3", "moon_lab_stool", -1.9, FRONT - 0.72), P("lab_stool_4", "moon_lab_stool", -3.85, FRONT),
        P("lab_bell", "moon_lab_bell", 1.3, FRONT), P("lab_chamber", "moon_lab_chamber", 2.8, FRONT, file="chamber", hinge=[-0.785, 1.2, 0.36], from_hinge=True, angle=-100.0, title="the vacuum chamber", stone_at=[-0.3, 1.083, 0.02], stone_size=0.2), paper("lab_bell_note", -1.42, FRONT + 0.2, 14, 0.904, "bell"),
        # Glove boxes, and what measures
        P("lab_cabinet", "moon_lab_cabinet", -2.85, BACK), P("lab_glove_box", "moon_lab_glove_box", -1.15, BACK), P("lab_spectrometer", "moon_lab_spectrometer", 1.55, BACK), P("lab_carousel", "moon_lab_carousel", 3.35, BACK),
        # South wall, against the elevator's back
        P("lab_bags", "moon_lab_bags", -3.9, -4.1, 180), paper("lab_bags_note", -3.33, -4.125, 180, 1.32, "bags", standing=True), P("lab_board", "moon_lab_board", -2.05, -4.118, 180, y=1.05), P("lab_chest", "moon_lab_chest", -2.05, -4.35, 180),
        P("lab_books", "moon_lab_books", -0.35, -4.33, 180), P("lab_case", "moon_lab_case", 1.75, -4.42, 180), P("lab_tins", "moon_lab_tins", 3.7, -4.33, 180), pic("lab_chart_tycho", 1.75, -4.11, 180, 1.77, "chart_tycho", 1.4, 1.062, "chart of Tycho"),
        # West wall: what listens to the ground and to the probe
        P("lab_seismograph", "moon_lab_seismograph", -5.52, -6.1, 90), P("lab_stool_5", "moon_lab_stool", -4.75, -6.1), P("lab_receiver", "moon_lab_receiver", -5.52, -7.6, 90), P("lab_racks", "moon_lab_racks", -5.66, -8.95, 90), P("lab_dry", "moon_lab_dry", -5.71, -10.55, 90),
        paper("lab_quakes", -5.35, -5.55, 80, 0.784, "quakes"), paper("lab_probe_memo", -5.26, -7.1, 96, 0.784, "probe"),
        pic("lab_map", -5.89, -6.1, 90, 1.8, "sketch_map", 0.95, 0.95, "Dr. Calloway's map", close=0.72), pic("lab_photo_kepler", -5.89, -7.25, 90, 1.98, "photo_kepler", 0.6, 0.577, "photograph"), pic("lab_photo_moon", -5.89, -7.95, 90, 1.98, "photo_moon", 0.6, 0.6, "photograph"),
        # East wall: samples, stores and drying
        P("lab_drawers", "moon_lab_drawers", 5.62, -6.45, -90), P("lab_locker", "moon_lab_locker", 5.66, -7.55, -90, title="Dr. Calloway's locker"), P("lab_locker_coat", "moon_lab_locker_coat", 5.66, -7.55, -90),
        P("lab_locker_2", "moon_lab_locker", 5.66, -8.2, -90, title="the supply locker"), P("lab_locker_things", "moon_lab_locker_things", 5.66, -8.2, -90),
        P("lab_centrifuge", "moon_lab_centrifuge", 5.5, -9.05, -90), P("lab_oven", "moon_lab_oven", 5.6, -10.0, -90, file="oven", hinge=[-0.31, 1.04, 0.29], title="the drying oven"),
        pic("lab_map_copernicus", 5.89, -6.45, -90, 1.86, "map_copernicus", 1.5, 0.869, "geologic map of Copernicus"), pic("lab_map_kepler", 5.89, -9.05, -90, 1.8, "map_kepler", 1.0, 0.766, "geologic map of Kepler"), pic("lab_chart_copernicus", 5.89, -10.05, -90, 1.98, "chart_copernicus", 0.9, 0.685, "chart of Copernicus"),
    ]
    outside = [
        O("lab_carrier", "moon_lab_carrier", 7.6, 13.2, 20),
        O("lab_seismometer", "moon_lab_seismometer", -16.4, 60.4), O("lab_central", "moon_lab_central", -13.6, 59.2, 15), O("lab_thumper", "moon_lab_thumper", -11.2, 64.4, 0),
        O("lab_probe", "moon_lab_probe", 92, 38, 0), O("lab_golf", "moon_lab_golf", 30, -24, 0),
    ]
    return {"props": inside + outside, "lights": [Lt("lab_gantry_light", -2.05, BACK, 2.22, (1.1, 0.12), 0.45, 3.6, TUBE, panel=False, rep=(3, 2, 2.2, FRONT - BACK)), Lt("lab_hood_light", 5.15, -11.5, 2.2, (1.2, 0.12), 0.3, 2.2, LAMP, panel=False)]}


P_ = "Generated/Props/"
VIEWS = [
    # Before the staging, which collects every rock.
    {"name": "orange", "at": [61.8, -1.3, 26.0], "yaw": 45, "pitch": -30}, {"name": "white", "at": [179.6, 1.6, -22.4], "yaw": -40, "pitch": -32}, {"name": "troctolite", "at": [141.0, 4.5, -117.0], "yaw": 0, "pitch": -52},
    {"name": "a_stage", "at": [0, 1.67, -8], "yaw": 0, "pitch": 0, "station": P_ + "LabMicroscope/Station", "call": ["jump", "stage"]},
    {"name": "table", "at": [-2.35, 1.67, -5.5], "yaw": 0, "pitch": -36}, {"name": "case_near", "at": [2.3, 1.6, -5.1], "yaw": 180, "pitch": -48}, {"name": "screen", "at": [-4.55, 1.35, -7.6], "yaw": 90, "pitch": -8}, {"name": "map", "at": [-4.7, 1.8, -6.1], "yaw": 90, "pitch": 0},
    {"name": "white_far", "at": [150, 3.0, -10], "yaw": -115, "pitch": -4},
    {"name": "west", "at": [4.7, 1.67, -4.7], "yaw": 50, "pitch": -10}, {"name": "east", "at": [-4.7, 1.67, -4.7], "yaw": -50, "pitch": -10}, {"name": "back", "at": [-4.6, 1.67, -10.6], "yaw": 225, "pitch": -8}, {"name": "back_east", "at": [4.7, 1.67, -10.5], "yaw": 128, "pitch": -8}, {"name": "aisle", "at": [4.3, 1.67, -7.75], "yaw": 90, "pitch": -8},
    {"name": "bench", "at": [-0.3, 1.67, -10.1], "yaw": 25, "pitch": -18}, {"name": "bench2", "at": [2.2, 1.67, -10.1], "yaw": -20, "pitch": -20}, {"name": "sink", "at": [-3.6, 1.67, -10.2], "yaw": 12, "pitch": -28}, {"name": "case", "at": [1.75, 1.67, -5.75], "yaw": 180, "pitch": -16},
    {"name": "south", "at": [-1.6, 1.67, -5.7], "yaw": 180, "pitch": -12}, {"name": "seismo", "at": [-4.2, 1.6, -6.1], "yaw": 90, "pitch": -22}, {"name": "receiver", "at": [-3.9, 1.6, -7.6], "yaw": 100, "pitch": -12}, {"name": "gloves", "at": [-1.8, 1.67, -7.5], "yaw": 14, "pitch": -16}, {"name": "cabinet", "at": [-3.2, 1.6, -7.5], "yaw": -12, "pitch": -16},
    {"name": "bell", "at": [1.7, 1.6, -4.95], "yaw": -14, "pitch": -12}, {"name": "spectrum", "at": [1.7, 1.67, -7.5], "yaw": -16, "pitch": -20}, {"name": "drawers", "at": [4.1, 1.67, -7.2], "yaw": -90, "pitch": -12}, {"name": "oven", "at": [4.1, 1.67, -8.7], "yaw": -115, "pitch": -12}, {"name": "racks", "at": [-4.3, 1.6, -8.95], "yaw": 90, "pitch": -8},
    {"name": "tee", "at": [32.6, 1.2, -20.2], "yaw": 32, "pitch": -8}, {"name": "probe", "at": [88.4, -6.0, 41.4], "yaw": -44, "pitch": 2}, {"name": "instruments", "at": [-14.5, -1.9, 66.5], "yaw": 0, "pitch": -8}, {"name": "carrier", "at": [7.0, 1.17, 15.4], "yaw": -12, "pitch": -22},
    {"name": "scope", "at": [-1.75, 1.6, -10.75], "yaw": 0, "pitch": -34}, {"name": "drum", "at": [-4.8, 1.6, -6.1], "yaw": 90, "pitch": 0, "station": P_ + "LabSeismograph/Station", "use": True},
    {"name": "eyepiece", "at": [-1.75, 1.67, -10.6], "yaw": 0, "pitch": -25, "station": P_ + "LabMicroscope/Station", "use": True}, {"name": "golf_use", "at": [30, 1.17, -22.5], "yaw": 0, "pitch": -5, "station": P_ + "LabGolf/Station", "use": True, "call": ["jump", 7.0]}, {"name": "slide_dunite", "at": [0, 1.67, -8], "yaw": 0, "pitch": 0, "station": P_ + "LabMicroscope/Station", "use": True, "call": ["jump", "olivine"]}, {"name": "slide_white", "at": [0, 1.67, -8], "yaw": 0, "pitch": 0, "station": P_ + "LabMicroscope/Station", "use": True, "call": ["jump", "anorthosite"]},
]
