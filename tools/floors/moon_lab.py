"""The laboratory: rocks and what is done with them, and the things outdoors that belong to it.

The rocks are ROCKS below, written to data/moon/moon_lab.json for game/props/moon/lab_rocks.gd. Their hints
are on the sketch map drawn by tools/assets/moon_lab.py, so change both together.
"""
from PIL import Image

from moon_kit import *

# id, name on the case, how it looks before anyone knows, x, z, turn, kilograms, look, thin section, label, what the slide shows
# look: shape (lump, slab, ball, jar), base and second colors, clasts (0..1) and their size, holes, gloss, metal, mark
# thin: grain size, laths 0..1, opaque 0..1, beads 0..1, holes 0..1, strength of the colors, color in plain light
ROCKS = [
    ("basalt", "Mare Basalt", "Dark gray rock", -24, -190, 20, 3.1, dict(shape="lump", base="4a4a4c", second="6a6a6b", clasts=0.25, size=26), dict(grain=7, laths=0.9, opaque=0.35, colors=0.75, plain="c9b48e"),
        "Dark, heavy, even. The floor of the seas.", "Gray needles of feldspar in bright pyroxene. This was a lava lake."),
    ("bubbles", "Vesicular Basalt", "Dark rock full of holes", -26, 114, 60, 1.6, dict(shape="lump", base="504e4d", second="3a3938", clasts=0.2, size=14, holes=0.9), dict(grain=9, laths=0.6, opaque=0.3, holes=0.8, colors=0.7, plain="bfae92"),
        "Full of bubbles. Whatever the gas was, it left.", "The round black holes are bubbles. Whatever was in them has been gone a long time."),
    ("breccia", "Breccia", "Patchwork rock", -24, -103, 110, 2.7, dict(shape="lump", base="77736c", second="cfcac0", clasts=0.75, size=8), dict(grain=4, laths=0.25, opaque=0.15, broken=1.0, colors=0.5, plain="a69c88"),
        "Pieces of other rocks, stuck together by a bad day.", "Broken bits of six other rocks, welded together in about a second."),
    ("anorthosite", "Anorthosite", "White rock", 181, -24, 200, 2.0, dict(shape="lump", base="e6e2d8", second="c4c2bc", clasts=0.35, size=11, gloss=0.3), dict(grain=2.4, laths=0.0, twins=1.0, opaque=0.0, colors=0.12, plain="efece4"),
        "White. It floated, when the Moon was melted.", "Wide gray stripes, like a zebra. It is one huge crystal, and as old as anything there is."),
    ("orange", "Orange Glass Soil", "Orange dust", 60, 24.5, 0, 0.6, dict(shape="jar", base="b8622a", second="9a5226", clasts=0.4, size=90), dict(grain=30, beads=1.0, opaque=0.2, colors=0.0, plain="e07a24"),
        "Not rust. Not my eyes. Beads of glass.", "Tiny orange beads. Between the crossed filters they go black, because glass has no grain."),
    ("green", "Green Glass", "Pale green clod", 76, -6, 0, 0.9, dict(shape="lump", base="7f9a72", second="a9bd93", clasts=0.55, size=30, gloss=0.35), dict(grain=30, beads=0.8, opaque=0.05, colors=0.1, plain="b7d49a"),
        "A clod that crumbles. Green all the way through.", "Green beads, each one a drop of fountain that froze in the air. In the lack of air."),
    ("olivine", "Dunite", "Speckled green rock", 66, -91, 45, 2.9, dict(shape="lump", base="8c9155", second="5c6636", clasts=0.6, size=18, gloss=0.55), dict(grain=5, laths=0.0, opaque=0.04, colors=1.0, plain="dfe3c4"),
        "Olive green, glassy, sugary where it is broken.", "Olivine. Every color there is. I keep this slide for bad days."),
    ("ilmenite", "Ilmenite", "Black shiny rock", 45, -186, 80, 3.8, dict(shape="slab", base="26262a", second="4b4a52", clasts=0.4, size=20, gloss=0.75, metal=0.55), dict(grain=6, laths=0.4, opaque=0.8, colors=0.6, plain="c4a47c"),
        "Black, shiny, flat faces. Iron and titanium.", "Mostly black: no light gets through ilmenite. Pokorny says there is oxygen in it, if you ask nicely."),
    ("iron", "Iron Meteorite", "Rusty, very heavy lump", 145, 76, 10, 9.4, dict(shape="lump", base="5b4a3e", second="8a6a50", clasts=0.3, size=9, gloss=0.55, metal=0.85, iron=1.0), dict(grain=5, opaque=1.0, colors=0.0, plain="000000"),
        "Not from here. Try to lift it.", "Nothing gets through. It is solid metal. Look at the sawn face instead: those lines took a million years a degree."),
    ("melt", "Impact Melt", "Smooth black splash of rock", 12, -84, 0, 1.4, dict(shape="slab", base="37352f", second="59554b", clasts=0.3, size=10, holes=0.35, gloss=0.6), dict(grain=12, laths=0.5, opaque=0.2, holes=0.35, broken=0.4, colors=0.35, plain="8d7a5c"),
        "Rock that splashed. From the middle of a crater.", "Glass with feathers in it. It was a puddle, for a minute or two."),
    ("hot", "KREEP", "Gray rock with a warm tint", -154, 142, 300, 2.2, dict(shape="lump", base="8a7d70", second="a3907c", clasts=0.45, size=16), dict(grain=8, laths=0.7, opaque=0.2, colors=0.55, plain="cdb28a"),
        "Looks dull. The counter does not think so.", "Potassium, rare earths, phosphorus. The last drops of a melted Moon. Slightly radioactive. Don't sit on it."),
    ("drop", "Glass Drop", "Black glass teardrop", 102, 24, 35, 0.3, dict(shape="drop", base="16171a", second="2c3036", clasts=0.1, size=20, gloss=0.95), dict(grain=30, beads=0.25, opaque=0.0, colors=0.0, plain="6d6a50"),
        "A teardrop of black glass. Mind the point.", "Clear, empty glass. It crossed half the Moon in one jump and landed on its feet."),
    ("print", "______________", "Rock with a mark on it", 141, -118, 150, 2.4, dict(shape="slab", base="6e6b66", second="85817a", clasts=0.3, size=13, mark=1.0, big=1.5), dict(grain=6, laths=0.5, opaque=0.2, colors=0.6, plain="b9a888"),
        "I am not writing this one up.   I.C.", "Ordinary basalt. Four billion years old. The mark goes all the way through."),
    ("cut", "Cut Stone", "Rock with one flat side", -205, -62, 210, 2.1, dict(shape="lump", base="5f6266", second="8b8e90", clasts=0.5, size=10, gloss=0.35, cut=True), dict(grain=6, laths=0.7, opaque=0.25, colors=0.9, plain="c4b69a"),
        "Found like this, 210 meters out. There is one saw on the Moon.", "The slide was already in the rack. It has my writing on it."),
]


def write_rocks():
    lit = Image.open(R / "art/textures/moon/near.png")
    stones = _rocks()
    rows = []
    for id, name, seen, x, z, turn, kg, look, thin, label, slide in ROCKS:
        for q in stones: # Not inside another rock.
            assert math.hypot(q[0] - x, q[1] - z) > q[2] * 0.5 + 0.3, f"{id} is too near the rock at {q[:2]}"
        dark = lit.getpixel((round(x / 0.6) + 512, round(z / 0.6) + 512))[2] < 90
        rows.append(json.dumps(dict(id=id, name=name, title=seen, at=[x, z], turn=turn, kg=kg, look=look, thin=thin, label=label, slide=slide, **({"dark": True} if dark else {}))))
    (R / "data/moon/moon_lab.json").write_text('{\n  "rocks": [\n    ' + ",\n    ".join(rows) + "\n  ]\n}\n")


def _rocks(): return json.loads((R / "data/moon/rocks.json").read_text())["rocks"]


write_rocks()
GLASS = "#cfe0dc r0.05 a0.22"


def bench(w, d=0.7, h=0.9, doors=None, back=True):
    """A steel bench with a black top, sage doors and drawers. Doors are drawn on, except where another prop makes them."""
    out = [s(w, 0.045, d, 0, h - 0.045, 0, "#25282a r0.35", r=0.012), s(w - 0.04, h - 0.145, d - 0.06, 0, 0.1, -0.01, ENAMEL, r=0.012), b(w - 0.1, 0.1, d - 0.16, 0, 0, -0.02, CHARCOAL)]
    n = doors or round(w / 0.6)
    each = (w - 0.08) / n
    for i in range(n):
        x = -w / 2 + 0.04 + each * (i + 0.5)
        out += [b(each - 0.02, 0.16, 0.014, x, h - 0.235, d / 2 - 0.04, SAGE, r=0.005), b(each - 0.02, h - 0.4, 0.014, x, 0.13, d / 2 - 0.04, SAGE, r=0.005),
                b(0.13, 0.014, 0.02, x, h - 0.17, d / 2 - 0.028, ALUMINUM, r=0.005), b(0.13, 0.014, 0.02, x, h - 0.33, d / 2 - 0.028, ALUMINUM, r=0.005)]
    if back:
        out.append(b(w, 0.12, 0.02, 0, h, -d / 2 + 0.01, "#25282a r0.35"))
    return out


def console(w, d, h=0.78):
    """A sage desk with a sloping face that instruments sit in."""
    return [s(w, 0.05, d, 0, h - 0.05, 0, ENAMEL, r=0.02), s(w - 0.06, h - 0.13, d - 0.12, 0, 0.08, -0.02, SAGE, r=0.02), b(w - 0.16, 0.08, d - 0.2, 0, 0, -0.02, CHARCOAL),
            b(w - 0.06, 0.03, 0.012, 0, h - 0.11, d / 2 - 0.075, ORANGE)]


PROPS = {
    "moon_lab_rocks": prop([], script="moon/lab_rocks"),
    # North bench, in three pieces of 3.2 m
    "moon_lab_bench_sink": prop([s(3.2, 0.795, 0.64, 0, 0.1, -0.01, ENAMEL, r=0.012), b(3.1, 0.1, 0.54, 0, 0, -0.02, CHARCOAL),
        s(0.62, 0.045, 0.7, -1.29, 0.855, 0, "#25282a r0.35", r=0.01), s(2.02, 0.045, 0.7, 0.59, 0.855, 0, "#25282a r0.35", r=0.01), s(0.56, 0.045, 0.12, -0.7, 0.855, 0.29, "#25282a r0.35"), s(0.56, 0.045, 0.14, -0.7, 0.855, -0.28, "#25282a r0.35"),
        b(0.56, 0.005, 0.44, -0.7, 0.895, 0.01, STEEL), b(0.5, 0.012, 0.38, -0.7, 0.896, 0.01, "#5d6366 r0.3 m0.7", r=0.005), cyl(0.05, 0.006, -0.7, 0.905, 0.01, BLACK),
        b(3.2, 0.12, 0.02, 0, 0.9, -0.34, "#25282a r0.35")]
        + [q for i in range(5) for q in (b(0.6, 0.16, 0.014, -1.25 + i * 0.625, 0.665, 0.31, SAGE, r=0.005), b(0.6, 0.5, 0.014, -1.25 + i * 0.625, 0.13, 0.31, SAGE, r=0.005), b(0.13, 0.014, 0.02, -1.25 + i * 0.625, 0.73, 0.322, ALUMINUM, r=0.005), b(0.13, 0.014, 0.02, -1.25 + i * 0.625, 0.57, 0.322, ALUMINUM, r=0.005))]),
    "moon_lab_bench": prop(bench(3.2)),
    "moon_lab_tap": prop([], script="tap"),
    "moon_lab_stool": prop([lathe([(0, 0), (0.24, 0), (0.25, 0.015), (0.22, 0.035), (0.05, 0.06), (0.028, 0.09), (0.028, 0.6), (0, 0.6)], 0, 0, 0, STEEL), lathe([(0, 0), (0.15, 0), (0.18, 0.015), (0.185, 0.04), (0.17, 0.065), (0, 0.075)], 0, 0.59, 0, "#3b3f3f r0.75"),
        lathe([(0.19, 0), (0.205, 0.008), (0.205, 0.016), (0.19, 0.022), (0.18, 0.011), (0.19, 0)], 0, 0.24, 0, STEEL), b(0.36, 0.014, 0.014, 0, 0.245, 0, STEEL), b(0.014, 0.014, 0.36, 0, 0.245, 0, STEEL), hit(0.34, 0.6, 0.34, 0, 0, 0)], seats=[{"at": [0, 0.665, 0], "size": [0.5, 0.8, 0.5]}]),
    "moon_lab_microscope": prop([hit(0.2, 0.38, 0.24, 0, 0, 0), b(0.34, 0.05, 0.2, 0.42, 0, 0.02, "#4c3a26 r0.5", r=0.006)], models=[model("vintage_microscope")], script="moon/lab_microscope", merge=False),
    "moon_lab_saw": prop([s(0.78, 0.1, 0.52, 0, 0, 0, ENAMEL, r=0.025), b(0.7, 0.012, 0.44, 0, 0.1, 0, STEEL, r=0.004), s(0.24, 0.34, 0.2, -0.24, 0.1, -0.14, ENAMEL, r=0.03), cyl(0.17, 0.22, -0.24, 0.24, -0.02, SAGE, turn=[90, 0, 0]),
        b(0.018, 0.05, 0.4, 0.1, 0.108, 0.0, STEEL), b(0.018, 0.05, 0.4, 0.3, 0.108, 0.0, STEEL), b(0.2, 0.06, 0.05, 0.24, 0.02, 0.262, ORANGE, r=0.01)], script="moon/lab_saw"),
    "moon_lab_scale": prop([s(0.3, 0.07, 0.34, 0, 0, 0, ENAMEL, r=0.02), lathe([(0.0, 0), (0.05, 0), (0.035, 0.04), (0.025, 0.1), (0, 0.1)], 0, 0.07, 0.03, ALUMINUM), b(0.26, 0.3, 0.09, 0, 0.07, -0.12, ENAMEL, r=0.035)], script="moon/lab_scale"),
    "moon_lab_table": prop([s(2.4, 0.05, 1.0, 0, 0.85, 0, "#d9dcd4 r0.4", r=0.015), b(2.44, 0.03, 1.04, 0, 0.835, 0, ALUMINUM, r=0.01), b(2.2, 0.09, 0.84, 0, 0.75, 0, SAGE), b(2.1, 0.03, 0.7, 0, 0.2, 0, STEEL, r=0.01)]
        + [s(0.06, 0.75, 0.06, x, 0, z, STEEL, r=0.01) for x in (-1.08, 1.08) for z in (-0.4, 0.4)] + [b(0.12, 0.02, 0.12, x, 0, z, CHARCOAL) for x in (-1.08, 1.08) for z in (-0.4, 0.4)]
        + [b(0.44, 0.16, 0.3, 0.6, 0.23, 0, "#d8d2bf r0.8", r=0.01), b(0.34, 0.2, 0.3, -0.5, 0.23, 0, SAGE_DARK, r=0.02), b(0.3, 0.12, 0.26, 0.08, 0.23, 0.02, "#caa66a r0.8", r=0.01)]
        + [b(1.0, 0.012, 0.012, x, 0.9, z, ALUMINUM) for x in (-0.52, 0.52) for z in (-0.4, 0.4)] + [b(0.012, 0.012, 0.8, x, 0.9, 0, ALUMINUM) for x in (-1.02, -0.02, 0.02, 1.02)], script="moon/lab_table"),
    "moon_lab_bags": prop([b(0.62, 0.05, 0.03, 0, 1.58, 0.015, ALUMINUM, r=0.008)] + [b(0.02, 0.05, 0.07, x, 1.55, 0.05, ORANGE, r=0.006) for x in (-0.2, 0.2)], script="moon/lab_bags"),
    "moon_lab_carrier": prop([b(0.03, 0.72, 0.03, x, 0, z, ALUMINUM) for x in (-0.38, 0.38) for z in (-0.2, 0.2)] + [b(0.8, 0.02, 0.44, 0, 0.3, 0, ALUMINUM, r=0.006), b(0.8, 0.12, 0.02, 0, 0.32, 0.21, GOLD_FOIL), b(0.8, 0.12, 0.02, 0, 0.32, -0.21, GOLD_FOIL), b(0.8, 0.02, 0.44, 0, 0.7, 0, ALUMINUM, r=0.006),
        tube([(-0.38, 0.72, 0), (-0.38, 1.02, 0), (-0.3, 1.1, 0), (0.3, 1.1, 0), (0.38, 1.02, 0), (0.38, 0.72, 0)], 0.016, ORANGE), cyl(0.025, 0.9, -0.2, 0.32, 0.08, STEEL), cyl(0.05, 0.16, -0.2, 1.16, 0.08, ORANGE), cyl(0.02, 0.8, 0.02, 0.32, 0.1, STEEL), b(0.09, 0.14, 0.02, 0.02, 1.06, 0.1, STEEL, r=0.008),
        hit(0.82, 0.75, 0.46, 0, 0, 0)] + [b(0.12, 0.012, 0.12, x, 0, z, ALUMINUM) for x in (-0.38, 0.38) for z in (-0.2, 0.2)], script="moon/lab_bags"),
    "moon_lab_case": prop([s(2.6, 0.78, 0.6, 0, 0.08, 0, ENAMEL, r=0.02), b(2.5, 0.08, 0.5, 0, 0, 0, CHARCOAL), b(2.6, 0.03, 0.012, 0, 0.78, 0.3, ORANGE)] + [b(0.62, 0.28, 0.014, -0.96 + i * 0.64, y, 0.302, SAGE, r=0.006) for i in range(4) for y in (0.12, 0.43)] + [b(0.16, 0.014, 0.02, -0.96 + i * 0.64, y, 0.316, ALUMINUM, r=0.005) for i in range(4) for y in (0.33, 0.64)]
        + [prism([(-0.3, 0), (0.3, 0), (0.3, 0.05), (-0.3, 0.33)], 0.03, x, 0.86, 0, ENAMEL, turn=[0, -90, 0]) for x in (-1.285, 1.285)] + [hit(2.6, 0.2, 0.6, 0, 0.86, 0)], script="moon/lab_case"),
    "moon_lab_bell": prop([lathe([(0, 0), (0.36, 0), (0.38, 0.02), (0.36, 0.05), (0.32, 0.07), (0.3, 0.12), (0.3, 0.6), (0.34, 0.66), (0.36, 0.7), (0.36, 0.73), (0.33, 0.745), (0, 0.745)], 0, 0, 0, ENAMEL, sides=32), lathe([(0.301, 0), (0.306, 0.004), (0.306, 0.03), (0.301, 0.034)], 0, 0.5, 0, ORANGE, sides=32),
        lathe([(0, 0), (0.27, 0), (0.275, 0.01), (0.27, 0.02), (0, 0.02)], 0, 0.745, 0, CHARCOAL, sides=32), hit(0.62, 0.75, 0.62, 0, 0, 0), hit(0.5, 1.45, 0.5, 0, 0.75, 0)], script="moon/lab_bell"),
    "moon_lab_seismograph": prop(console(1.5, 0.75) + [b(0.05, 0.36, 0.3, x, 0.78, -0.08, ENAMEL, r=0.015) for x in (-0.42, 0.42)] + [b(0.9, 0.05, 0.36, 0, 0.78, -0.08, ENAMEL, r=0.012), hit(0.95, 0.42, 0.4, 0, 0.78, -0.08)], script="moon/lab_seismograph"),
    "moon_lab_receiver": prop(console(1.4, 0.75) + [s(1.3, 0.78, 0.42, 0, 0.78, -0.13, SAGE, r=0.035), b(0.7, 0.58, 0.03, -0.24, 0.88, 0.075, CHARCOAL, r=0.02), b(0.36, 0.58, 0.02, 0.4, 0.88, 0.08, ENAMEL, r=0.01), b(0.34, 0.03, 0.06, 0.4, 1.0, 0.09, BLACK, r=0.008)], script="moon/lab_receiver"),
    "moon_lab_glove_box": prop([s(1.2, 0.08, 0.72, 0, 0.8, 0, ENAMEL, r=0.02)] + [s(0.05, 0.8, 0.05, x, 0, z, STEEL) for x in (-0.54, 0.54) for z in (-0.3, 0.3)] + [b(1.1, 0.04, 0.62, 0, 0.2, 0, STEEL),
        s(1.16, 0.62, 0.04, 0, 0.88, -0.32, PANEL, r=0.01), s(0.05, 0.62, 0.64, -0.56, 0.88, 0, PANEL, r=0.012), s(0.05, 0.62, 0.64, 0.56, 0.88, 0, PANEL, r=0.012), s(1.16, 0.05, 0.5, 0, 1.48, -0.08, PANEL, r=0.012), s(1.16, 0.2, 0.05, 0, 0.88, 0.32, PANEL, r=0.012), b(1.06, 0.012, 0.6, 0, 0.88, 0, STEEL),
        hit(1.16, 0.45, 0.05, 0, 1.06, 0.22), cyl(0.26, 0.4, 0.1, 0.3, 0, SAGE_DARK), cyl(0.14, 0.3, -0.3, 0.24, 0, ORANGE)], script="moon/lab_glove_box", merge=True),
    "moon_lab_drawers": prop([s(1.4, 0.1, 0.55, 0, 0, 0, CHARCOAL), s(1.4, 0.03, 0.56, 0, 1.14, 0, ENAMEL, r=0.01), b(0.03, 1.04, 0.55, -0.685, 0.1, 0, ENAMEL), b(0.03, 1.04, 0.55, 0.685, 0.1, 0, ENAMEL), b(0.02, 1.04, 0.54, 0, 0.1, 0, ENAMEL), b(1.38, 1.04, 0.02, 0, 0.1, -0.26, ENAMEL), hit(1.4, 1.14, 0.5, 0, 0, -0.02)], script="moon/lab_drawers"),
    "moon_lab_locker": prop([b(0.03, 1.9, 0.5, -0.285, 0, 0, SAGE), b(0.03, 1.9, 0.5, 0.285, 0, 0, SAGE), b(0.6, 0.03, 0.5, 0, 1.87, 0, SAGE), b(0.6, 0.08, 0.5, 0, 0, 0, SAGE), b(0.6, 1.9, 0.02, 0, 0, -0.24, SAGE), b(0.54, 0.02, 0.44, 0, 1.52, 0, SAGE), hit(0.6, 1.9, 0.46, 0, 0, -0.02)], script="hinged"),
    "moon_lab_locker_coat": prop([b(0.46, 0.012, 0.012, 0, 1.46, 0, STEEL), lathe([(0.0, 0), (0.17, 0), (0.165, 0.3), (0.14, 0.62), (0.15, 0.76), (0.09, 0.86), (0.04, 0.9), (0, 0.9)], 0, 0.54, -0.02, "#eceee8 r0.9"), tube([(-0.13, 0.62, 0), (-0.19, 0.4, 0.02), (-0.19, 0.12, 0.04)], 0.045, "#e4e6e0 r0.9", 0, 0.7, -0.02), tube([(0.13, 0.62, 0), (0.19, 0.4, 0.02), (0.19, 0.12, 0.04)], 0.045, "#e4e6e0 r0.9", 0, 0.7, -0.02),
        b(0.09, 0.03, 0.02, 0.06, 1.16, 0.11, ORANGE), b(0.2, 0.09, 0.28, -0.12, 0.08, 0.03, "#33302c r0.6", r=0.03), b(0.2, 0.09, 0.28, 0.12, 0.08, 0.03, "#33302c r0.6", r=0.03), b(0.3, 0.16, 0.24, 0, 1.54, 0, "#b98a4a r0.85", r=0.01)]),
    "moon_lab_locker_things": prop([b(0.24, 0.3, 0.2, -0.1, 0.08, 0, ORANGE, r=0.03), cyl(0.12, 0.26, 0.15, 0.08, 0.05, ALUMINUM), b(0.4, 0.05, 0.3, 0, 1.54, 0, "#7a3b2c r0.8", r=0.01), b(0.38, 0.05, 0.28, 0.01, 1.59, 0, "#d9d2bd r0.8", r=0.01), cyl(0.035, 1.1, 0.2, 0.3, -0.12, OAK), b(0.26, 0.04, 0.18, 0.12, 0.3, -0.12, STEEL, r=0.01), cyl(0.05, 0.9, -0.2, 0.4, -0.1, "#e8e2d0 r0.9"), cyl(0.05, 0.8, -0.14, 0.4, -0.12, "#d9ceb0 r0.9")]),
    "moon_lab_centrifuge": prop([lathe([(0, 0), (0.3, 0), (0.33, 0.03), (0.33, 0.1), (0.3, 0.14), (0.3, 0.7), (0.34, 0.76), (0.34, 0.86), (0.31, 0.88), (0.28, 0.87), (0.27, 0.6), (0, 0.6)], 0, 0, 0, ENAMEL, sides=32), b(0.26, 0.2, 0.04, 0, 0.42, 0.3, CHARCOAL, r=0.01), hit(0.62, 0.86, 0.62, 0, 0, 0)], script="moon/lab_centrifuge"),
    "moon_lab_board": prop([b(2.04, 1.19, 0.03, 0, 0, 0.0, ALUMINUM, r=0.012), b(1.98, 0.03, 0.09, 0, -0.02, 0.05, ALUMINUM, r=0.01), b(0.14, 0.03, 0.05, 0.7, 0.01, 0.055, "#3a3d3c r0.9", r=0.008), cyl(0.012, 0.09, 0.3, 0.012, 0.06, "#f0efe8 r0.9", turn=[0, 0, 90]), cyl(0.012, 0.07, 0.42, 0.012, 0.055, "#e9b3a6 r0.9", turn=[0, 0, 90])], script="moon/lab_board"),
    # The sage lower part of the walls, with a rail to keep trolleys off
    "moon_lab_dado": prop([b(1.0, 1.0, 0.012, 0, 0.08, 0, SAGE), b(1.0, 0.08, 0.02, 0, 0, 0, CHARCOAL), b(1.0, 0.05, 0.03, 0, 1.06, 0.004, ALUMINUM, r=0.01), b(1.0, 0.022, 0.014, 0, 1.03, 0.001, ORANGE)]),
    "moon_lab_picture": prop([], script="moon/lab_picture"),
    "moon_lab_lamp": prop([lathe([(0, 0), (0.09, 0), (0.095, 0.01), (0.08, 0.025), (0, 0.03)], 0, 0, 0, SAGE_DARK), tube([(0, 0.02, 0), (0, 0.3, -0.05), (0, 0.44, 0.02), (0, 0.46, 0.09)], 0.008, STEEL), lathe([(0.075, 0), (0.07, 0.03), (0.035, 0.09), (0.018, 0.11), (0, 0.112)], 0, 0.37, 0.11, SAGE_DARK, turn=[0, 0, 0])], script="moon/lab_lamp"),
    "moon_lab_recorder": prop([s(0.34, 0.08, 0.26, 0, 0, 0, ENAMEL, r=0.02), b(0.3, 0.008, 0.22, 0, 0.08, 0, CHARCOAL), b(0.2, 0.012, 0.03, 0, 0.082, 0.085, ALUMINUM)], script="moon/lab_recorder"),
    "moon_lab_glassware": prop([lathe([(0, 0), (0.045, 0), (0.046, 0.01), (0.018, 0.09), (0.016, 0.13), (0.02, 0.135)], 0, 0, 0, GLASS), lathe([(0, 0), (0.036, 0), (0.037, 0.1), (0.04, 0.105)], 0.12, 0, 0.03, GLASS), cyl(0.066, 0.04, 0.12, 0.003, 0.03, "#c8651e r0.8"), lathe([(0, 0), (0.03, 0), (0.031, 0.08), (0.034, 0.085)], -0.11, 0, 0.04, GLASS), cyl(0.05, 0.025, -0.11, 0.003, 0.04, "#8d8a84 r1"),
        b(0.3, 0.012, 0.05, 0.02, 0.1, -0.1, OAK), b(0.3, 0.012, 0.05, 0.02, 0, -0.1, OAK), b(0.012, 0.11, 0.05, -0.13, 0, -0.1, OAK), b(0.012, 0.11, 0.05, 0.17, 0, -0.1, OAK)] + [cyl(0.02, 0.12, -0.09 + i * 0.045, 0.015, -0.1, GLASS) for i in range(5)] + [cyl(0.015, 0.03 + 0.008 * (i % 3), -0.09 + i * 0.045, 0.017, -0.1, c) for i, c in enumerate(("#8d8a84 r1", "#5a5856 r1", "#c8651e r0.9", "#8f9a72 r0.9", "#cfcac0 r0.9"))]),
    # Outdoors
    "moon_lab_seismometer": prop([lathe([(0, 0), (0.5, 0), (0.52, 0.01), (0.5, 0.02), (0.2, 0.05), (0, 0.05)], 0, 0, 0, SILVER_FOIL, sides=28), lathe([(0, 0), (0.2, 0), (0.21, 0.02), (0.21, 0.28), (0.18, 0.34), (0.06, 0.37), (0, 0.37)], 0, 0.04, 0, SILVER_FOIL), lathe([(0.211, 0), (0.218, 0.006), (0.218, 0.03), (0.211, 0.036)], 0, 0.2, 0, ORANGE), cyl(0.05, 0.03, 0, 0.4, 0, ALUMINUM), hit(0.45, 0.4, 0.45, 0, 0, 0)], script="moon/lab_seismometer"),
    "moon_lab_central": prop([s(0.7, 0.5, 0.5, 0, 0.12, 0, GOLD_FOIL, r=0.03), b(0.74, 0.04, 0.54, 0, 0.62, 0, PANEL, r=0.01), b(0.3, 0.2, 0.012, 0, 0.3, 0.255, PANEL, r=0.008), cyl(0.03, 1.5, 0.2, 0.66, -0.1, ALUMINUM), lathe([(0, 0), (0.02, 0), (0.16, 0.05), (0.2, 0.1), (0.19, 0.105), (0.15, 0.06), (0, 0.02)], 0.2, 2.1, -0.1, PANEL, turn=[35, 0, 0])] + [b(0.08, 0.13, 0.08, x, 0, z, ALUMINUM) for x in (-0.28, 0.28) for z in (-0.18, 0.18)]
        + [b(0.7, 0.02, 0.5, x, 0.5, 0, "#1d2433 r0.25 m0.4", turn=[0, 0, 28 if x > 0 else -28]) for x in (-0.72, 0.72)], script="moon/lab_outdoors"),
    "moon_lab_thumper": prop([b(0.7, 0.05, 0.7, 0, 0.0, 0, STEEL, r=0.012)] + [tube([(0.62 * math.sin(a), 0, 0.62 * math.cos(a)), (0.05 * math.sin(a), 3.1, 0.05 * math.cos(a))], 0.025, ALUMINUM) for a in (0.5236, 2.618, 4.712)] + [b(0.2, 0.12, 0.2, 0, 3.05, 0, ORANGE, r=0.02), b(0.02, 3.0, 0.02, 0.0, 0.05, 0.14, STEEL), b(0.02, 3.0, 0.02, 0.0, 0.05, -0.14, STEEL), hit(0.75, 1.0, 0.75, 0, 0, 0)], script="moon/lab_thumper"),
    "moon_lab_probe": prop([], script="moon/lab_probe", merge=False),
    "moon_lab_golf": prop([], script="moon/lab_golf"),
}


def _probe():
    """Prospector 4: a frame of thin tubes on three legs, two foil boxes and a mast."""
    out = []
    corner = [(0.95 * math.sin(a), 0.95 * math.cos(a)) for a in (0, math.tau / 3, 2 * math.tau / 3)]
    for i, (x, z) in enumerate(corner):
        n = corner[(i + 1) % 3]
        out += [tube([(x, 0.62, z), (n[0], 0.62, n[1])], 0.022, ALUMINUM), tube([(x, 0.62, z), (0, 1.35, 0)], 0.02, ALUMINUM), tube([(x * 0.55, 0.4, z * 0.55), (n[0], 0.62, n[1])], 0.013, ALUMINUM), tube([(x * 0.55, 0.4, z * 0.55), (n[0] * 0.55, 0.4, n[1] * 0.55)], 0.013, ALUMINUM)]
        # Leg, shock absorber and a pad that sank in a little
        out += [tube([(x, 0.62, z), (x * 1.95, 0.1, z * 1.95)], 0.026, ALUMINUM), tube([(x * 0.98, 0.85, z * 0.98), (x * 1.55, 0.36, z * 1.55)], 0.018, ORANGE), tube([(x, 0.62, z), (x * 0.98, 0.87, z * 0.98)], 0.018, ALUMINUM),
                lathe([(0, 0), (0.15, 0), (0.2, 0.06), (0.21, 0.1), (0.2, 0.12), (0.05, 0.13), (0, 0.13)], x * 2.0, -0.05, z * 2.0, SILVER_FOIL, sides=20)]
        # Crushable blocks underneath
        out.append(cyl(0.2, 0.2, x * 0.5, 0.2, z * 0.5, SILVER_FOIL))
    out += [b(0.46, 0.44, 0.34, 0.46, 0.62, 0.26, GOLD_FOIL, r=0.02, turn=[0, 60, 0]), b(0.42, 0.36, 0.32, -0.46, 0.64, 0.24, GOLD_FOIL, r=0.02, turn=[0, -60, 0]), b(0.4, 0.03, 0.3, 0.46, 1.06, 0.26, PANEL, r=0.006, turn=[0, 60, 0]), b(0.36, 0.03, 0.28, -0.46, 1.0, 0.24, PANEL, r=0.006, turn=[0, -60, 0]),
            sph(0.42, 0.42, 0.42, 0, 0.42, -0.42, SILVER_FOIL), lathe([(0.17, 0), (0.12, 0.13), (0.06, 0.2), (0, 0.21)], 0, 0.14, 0, CHARCOAL), cyl(0.05, 1.9, 0, 1.2, 0, ALUMINUM),
            b(1.0, 0.03, 0.84, 0.0, 2.92, 0.0, "#1b2233 r0.22 m0.35", turn=[0, 20, 34]), b(0.03, 0.8, 0.8, 0.2, 2.3, 0.0, PANEL, turn=[0, 20, 0]), tube([(-0.5, 1.0, -0.3), (-1.3, 1.5, -0.8)], 0.012, ALUMINUM), cyl(0.05, 0.4, -1.3, 1.45, -0.8, PANEL), tube([(0.5, 1.0, -0.3), (1.3, 1.5, -0.8)], 0.012, ALUMINUM), cyl(0.05, 0.4, 1.3, 1.45, -0.8, PANEL),
            tube([(0.3, 0.8, 0.8), (0.42, 1.15, 0.95), (0.46, 1.2, 0.98)], 0.016, ALUMINUM), hit(1.3, 1.1, 1.2, 0, 0.3, 0), hit(0.3, 2.4, 0.3, 0, 0.6, 0)]
    return prop(out, script="moon/lab_probe")


def _golf():
    """The tee: a square of green carpet nobody requisitioned, a bucket, a rack with the club, and a sign."""
    return prop([b(1.5, 0.03, 1.5, 0, 0.0, 0, ALUMINUM, r=0.008), b(1.42, 0.02, 1.42, 0, 0.022, 0, "#3f7a3a r1", r=0.006),
                 b(0.05, 0.9, 0.05, 1.05, 0, 0.1, ALUMINUM), b(0.05, 0.9, 0.05, 1.05, 0, -0.5, ALUMINUM), b(0.06, 0.05, 0.66, 1.05, 0.88, -0.2, ORANGE, r=0.01),
                 b(0.04, 1.5, 0.04, -1.25, 0, -0.9, ALUMINUM), b(0.04, 1.5, 0.04, -2.15, 0, -0.9, ALUMINUM), b(1.0, 0.72, 0.03, -1.7, 0.85, -0.87, PANEL, r=0.012), b(1.0, 0.13, 0.034, -1.7, 1.44, -0.869, ORANGE, r=0.008), hit(1.0, 1.5, 0.06, -1.7, 0, -0.88)], script="moon/lab_golf")


PROPS["moon_lab_probe"], PROPS["moon_lab_golf"] = _probe(), _golf()


def pic(id, x, z, yaw, y, texture, w, h, title, **k): return P(id, "moon_lab_picture", x, z, yaw, y=y, texture=texture, width=w, height=h, title=title, **k)


def paper(id, x, z, yaw, y, text, **k): return P(id, "document", x, z, yaw, y=y, text="moon_lab/" + text, **k)


NORTH, TOP = -11.5, 0.9


def place():
    inside = [
        P("lab_rocks", "moon_lab_rocks", 0, 0),
        # Along the north wall, under the ports
        P("lab_bench_west", "moon_lab_bench_sink", -3.2, NORTH), P("lab_bench_middle", "moon_lab_bench", 0, NORTH), P("lab_bench_east", "moon_lab_bench", 3.2, NORTH),
        P("lab_tap", "moon_lab_tap", -3.9, -11.55), P("lab_glassware", "moon_lab_glassware", -4.5, -11.55, y=TOP),
        P("lab_microscope", "moon_lab_microscope", -1.75, -11.42, y=TOP), P("lab_microscope_lamp", "moon_lab_lamp", -2.3, -11.62, 20, y=TOP), P("lab_stool_1", "moon_lab_stool", -1.75, -10.75),
        P("lab_scale", "moon_lab_scale", 1.45, -11.5, y=TOP), P("lab_saw", "moon_lab_saw", 2.95, -11.48, y=TOP), P("lab_recorder", "moon_lab_recorder", 0.62, -11.55, -8, y=TOP),
        paper("lab_notebook", 0.0, -11.38, 6, TOP + 0.004, "notebook"), P("lab_stool_2", "moon_lab_stool", 0.05, -10.75), paper("lab_colors", -1.1, -11.4, -9, TOP + 0.004, "colors"),
        P("lab_glassware_2", "moon_lab_glassware", 4.3, -11.55, 25, y=TOP), paper("lab_saw_card", 3.62, -11.33, -8, TOP + 0.004, "saw"),
        P("lab_dado_west", "moon_lab_dado", -5.894, -11.3, 90, rep=(1, 7, 0, 1.0)), P("lab_dado_east", "moon_lab_dado", 5.894, -11.3, -90, rep=(1, 7, 0, 1.0)), P("lab_dado_south", "moon_lab_dado", -3.5, -4.106, 180, rep=(8, 1, 1.0, 0)),
        # The middle
        P("lab_table", "moon_lab_table", -0.4, -8.1), P("lab_stool_3", "moon_lab_stool", -1.0, -7.2), P("lab_stool_4", "moon_lab_stool", 0.3, -9.0), P("lab_bell", "moon_lab_bell", 2.9, -8.1), paper("lab_bell_note", 0.62, -7.78, 14, 0.904, "bell"),
        # South wall, against the elevator's back
        P("lab_case", "moon_lab_case", 1.75, -4.4, 180), P("lab_board", "moon_lab_board", -1.95, -4.118, 180, y=1.05), P("lab_bags", "moon_lab_bags", -3.6, -4.1, 180),
        pic("lab_chart_tycho", 1.75, -4.11, 180, 1.98, "chart_tycho", 1.4, 1.062, "chart of Tycho"),
        # West wall
        P("lab_seismograph", "moon_lab_seismograph", -5.52, -6.7, 90), P("lab_stool_5", "moon_lab_stool", -4.75, -6.7), P("lab_receiver", "moon_lab_receiver", -5.52, -8.45, 90), P("lab_glove_box", "moon_lab_glove_box", -5.5, -10.1, 90),
        paper("lab_quakes", -5.35, -6.15, 80, 0.784, "quakes"), paper("lab_probe_memo", -5.3, -7.95, 96, 0.784, "probe"),
        pic("lab_map", -5.89, -6.7, 90, 1.95, "sketch_map", 0.95, 0.95, "Dr. Calloway's map", close=0.72), pic("lab_photo_kepler", -5.89, -8.0, 90, 2.02, "photo_kepler", 0.6, 0.577, "photograph"), pic("lab_photo_moon", -5.89, -8.9, 90, 2.02, "photo_moon", 0.6, 0.6, "photograph"), pic("lab_photo_copernicus", -5.89, -10.1, 90, 2.0, "photo_copernicus", 0.5, 0.626, "photograph"),
        # East wall
        P("lab_drawers", "moon_lab_drawers", 5.62, -6.6, -90), P("lab_locker", "moon_lab_locker", 5.66, -8.1, -90, title="Dr. Calloway's locker", door=[0.54, 1.74, 0.025], at=[0, 0.97, 0.245], material=SAGE), P("lab_locker_coat", "moon_lab_locker_coat", 5.66, -8.1, -90),
        P("lab_locker_2", "moon_lab_locker", 5.66, -8.75, -90, title="supply locker", door=[0.54, 1.74, 0.025], at=[0, 0.97, 0.245], material=SAGE), P("lab_locker_things", "moon_lab_locker_things", 5.66, -8.75, -90),
        P("lab_centrifuge", "moon_lab_centrifuge", 5.5, -9.8, -90),
        pic("lab_map_copernicus", 5.89, -6.6, -90, 1.9, "map_copernicus", 1.5, 0.869, "geologic map of Copernicus"), pic("lab_map_kepler", 5.89, -9.95, -90, 1.85, "map_kepler", 1.0, 0.766, "geologic map of Kepler"),
        pic("lab_photo_tsiolkovsky", -4.5, -11.83, 0, 1.85, "photo_tsiolkovsky", 0.55, 0.528, "photograph"), pic("lab_chart_copernicus", 4.75, -11.83, 0, 1.85, "chart_copernicus", 0.9, 0.685, "chart of Copernicus"),
        paper("lab_supper", -3.05, -4.125, 180, 1.32, "supper", standing=True),
    ]
    outside = [
        O("lab_carrier", "moon_lab_carrier", 7.6, 13.2, 20),
        O("lab_seismometer", "moon_lab_seismometer", -16.4, 60.4), O("lab_central", "moon_lab_central", -13.6, 59.2, 15), O("lab_thumper", "moon_lab_thumper", -11.2, 64.4, 0),
        O("lab_probe", "moon_lab_probe", 92, 38, 0), O("lab_golf", "moon_lab_golf", 30, -24, 0),
    ]
    return {"props": inside + outside, "lights": [Lt("lab_table_light", -0.4, -8.1, 2.3, (1.4, 0.2), 0.6, 4, TUBE), Lt("lab_case_light", 1.75, -4.9, 2.6, (1.6, 0.12), 0.45, 3.0, LAMP)]}


P_ = "Generated/Props/"
VIEWS = [
    # Before the staging, which collects every rock.
    {"name": "orange", "at": [61.8, -1.3, 26.0], "yaw": 45, "pitch": -30}, {"name": "white", "at": [179.6, 1.6, -22.4], "yaw": -40, "pitch": -32}, {"name": "footprint", "at": [141.0, 4.5, -117.0], "yaw": 0, "pitch": -52},
    {"name": "a_stage", "at": [0, 1.67, -8], "yaw": 0, "pitch": 0, "station": P_ + "LabMicroscope/Station", "call": ["jump", "stage"]},
    {"name": "table", "at": [-0.4, 1.67, -7.0], "yaw": 0, "pitch": -40}, {"name": "case_near", "at": [2.3, 1.6, -5.1], "yaw": 180, "pitch": -48}, {"name": "screen", "at": [-4.55, 1.35, -8.45], "yaw": 90, "pitch": -8}, {"name": "map", "at": [-4.7, 1.9, -6.7], "yaw": 90, "pitch": 0},
    {"name": "white_far", "at": [150, 3.0, -10], "yaw": -115, "pitch": -4},
    {"name": "west", "at": [3.6, 1.67, -5.2], "yaw": 62, "pitch": -8}, {"name": "east", "at": [-4.6, 1.67, -5.2], "yaw": -62, "pitch": -8}, {"name": "back", "at": [-3.6, 1.67, -10.6], "yaw": 215, "pitch": -8},
    {"name": "bench", "at": [-0.5, 1.67, -9.7], "yaw": -8, "pitch": -22}, {"name": "bench2", "at": [2.4, 1.67, -10.2], "yaw": -5, "pitch": -28}, {"name": "case", "at": [1.75, 1.67, -5.75], "yaw": 180, "pitch": -26},
    {"name": "seismo", "at": [-4.3, 1.6, -6.7], "yaw": 90, "pitch": -22}, {"name": "receiver", "at": [-4.2, 1.6, -8.45], "yaw": 90, "pitch": -12}, {"name": "gloves", "at": [-4.3, 1.6, -10.1], "yaw": 90, "pitch": -16},
    {"name": "bell", "at": [2.4, 1.6, -6.6], "yaw": -18, "pitch": -8}, {"name": "drawers", "at": [4.1, 1.67, -7.2], "yaw": -90, "pitch": -12},
    {"name": "tee", "at": [32.6, 1.2, -20.2], "yaw": 32, "pitch": -8}, {"name": "probe", "at": [88.4, -6.0, 41.4], "yaw": -44, "pitch": 2}, {"name": "instruments", "at": [-14.5, -1.9, 66.5], "yaw": 0, "pitch": -8}, {"name": "carrier", "at": [7.0, 1.17, 15.4], "yaw": -12, "pitch": -22},
    {"name": "scope", "at": [-1.75, 1.6, -10.75], "yaw": 0, "pitch": -34}, {"name": "drum", "at": [-4.8, 1.6, -6.7], "yaw": 90, "pitch": 0, "station": P_ + "LabSeismograph/Station", "use": True},
    {"name": "eyepiece", "at": [-1.75, 1.67, -10.6], "yaw": 0, "pitch": -25, "station": P_ + "LabMicroscope/Station", "use": True}, {"name": "golf_use", "at": [30, 1.17, -22.5], "yaw": 0, "pitch": -5, "station": P_ + "LabGolf/Station", "use": True, "call": ["jump", 7.0]}, {"name": "slide_dunite", "at": [0, 1.67, -8], "yaw": 0, "pitch": 0, "station": P_ + "LabMicroscope/Station", "use": True, "call": ["jump", "olivine"]}, {"name": "slide_white", "at": [0, 1.67, -8], "yaw": 0, "pitch": 0, "station": P_ + "LabMicroscope/Station", "use": True, "call": ["jump", "anorthosite"]},
]
