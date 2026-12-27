"""The props of Evening Acres and where they stand. Used by suburb.py."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

TRIM, SHINGLE = "#f3f0e7 r0.5", "suburb_shingle"
PEN = "#2b2d33 r0.5"


def script(name, boxes=None, **k): return prop(boxes, script="suburb/" + name, **k)


def m(file, only, x=0.0, y=0.0, z=0.0, yaw=0):
    """One part of a file in art/models/suburb_*, which tools/suburb/models makes: m("kitchen/fronts", "wide")."""
    return {"scene": f"res://art/models/suburb_{file}.glb", "at": [rn(x), rn(y), rn(z)], "only": [only], **({"turn": [0, yaw, 0]} if yaw else {})}


def slab(w, h, d, x, y, z, mat, pitch=0.0, **k): return b(w, h, d, x, y, z, mat, turn=[pitch, 0, 0] if pitch else None, **k)


def gable(wide, deep, eaves, rise, siding, over=0.35, middle=0.0):
    """A roof whose ridge runs along x: two slopes and the filled ends. outside.py makes its boards and gutters."""
    half = deep / 2
    run = half + 0.42
    drop = rise * run / half
    long = math.hypot(run, drop)
    lean = math.degrees(math.atan2(drop, run))
    parts = []
    for side in (-1, 1):
        parts.append(slab(wide + 2 * over, 0.09, long, 0, eaves + rise - drop / 2 - 0.02, middle + side * run / 2, SHINGLE, side * lean))
        parts.append(prism([[-half, 0], [half, 0], [0, rise]], 0.08, side * (wide / 2 + 0.04), eaves - 0.05, middle, siding, turn=[0, 90, 0]))
    parts.append(b(wide + 2 * over, 0.05, 0.22, 0, eaves + rise + 0.005, middle, SHINGLE))
    return parts


def corner(x, tall, z=0.0): return b(0.13, tall, 0.13, x, 0, z - 0.045, TRIM)


def house(color):
    """What the siding walls lack: roof, trim, windows, shutters and stoop. x runs along the front, which faces +z."""
    # Two bands on the end that faces the yards; the rest of the trim is in the model.
    parts = gable(9.8, 8.4, 5.55, 1.75, "suburb_siding_" + color, 0.32, -4.2) + [b(0.05, 0.2, 8.5, 4.995, 2.86, -4.2, TRIM), b(0.05, 0.16, 8.5, 4.995, 5.38, -4.2, TRIM)]
    # The stoop's roof, over its beam.
    parts += [prism([[-1.12, 0], [1.12, 0], [0, 0.42]], 1.36, 0.5, 2.58, 0.68, SHINGLE), prism([[-0.94, 0], [0.94, 0], [0, 0.35]], 0.03, 0.5, 2.5785, 1.36, TRIM)]
    return prop(parts, [m("outside/shell", "house"), m("outside/windows", "front_" + color)])


def four():
    """The house over the elevator. The origin is under its front door, facing south; z = 0 is the plan's z = 0."""
    parts = gable(9.2, 7.5, 5.55, 1.6, "suburb_siding_blue", 0.32, -0.85)
    parts = [{**q, "at": [rn(q["at"][0] + 2.6), q["at"][1], q["at"][2]]} for q in parts]
    parts += [b(0.13, 2.55, 0.13, x, 3.0, 2.935, TRIM) for x in (-2.0, 7.2)]
    parts += [b(9.3, 0.302, 0.12, 2.6, 2.598, 2.92, TRIM), b(9.3, 0.18, 0.05, 2.6, 2.88, 3.0, TRIM), b(9.3, 0.16, 0.05, 2.6, 5.38, 3.0, TRIM)]
    parts += [b(0.09, 2.2, 0.03, 4.0 + side * 0.53, 0, 1.41, TRIM, r=0.004) for side in (-1, 1)] + [b(1.15, 0.1, 0.04, 4.0, 2.1, 1.415, TRIM, r=0.004), b(1.22, 0.025, 0.07, 4.0, 2.2, 1.43, TRIM, r=0.006)]
    # Around the elevator, the house pretends to have a front door.
    parts += [b(0.14, 2.42, 0.05, side * 0.8, 0, 1.42, TRIM, r=0.006) for side in (-1, 1)] + [b(0.18, 0.2, 0.07, side * 0.8, 0, 1.43, TRIM, r=0.008) for side in (-1, 1)]
    parts += [b(1.94, 0.13, 0.07, 0, 2.42, 1.43, TRIM, r=0.006), b(2.04, 0.03, 0.12, 0, 2.55, 1.45, TRIM, r=0.008)]
    return prop(parts, [m("outside/shell", "four"), m("outside/windows", "four_windows")])


def garage_shell():
    """x = 0 is the middle of the garage, z = 0 its front."""
    parts = gable(5.0, 5.9, 2.85, 1.35, "suburb_siding_blue", 0.25, -2.95)
    for q in parts: # The roof ends inside the wall of the house, and not in the room behind.
        if q["size"][0] == 5.5: q["size"][0], q["at"][0] = 5.4, -0.05
    parts += [corner(-2.5, 2.9), b(5.2, 0.16, 0.05, 0, 2.72, 0.095, TRIM)]
    parts += [b(0.12, 2.3, 0.05, side * 1.41, 0, 0.1, TRIM, r=0.006) for side in (-1, 1)] + [b(2.94, 0.12, 0.05, 0, 2.2, 0.1, TRIM, r=0.006), b(3.0, 0.025, 0.08, 0, 2.32, 0.115, TRIM, r=0.006)]
    return prop(parts, [m("outside/shell", "garage"), m("outside/windows", "garage_window", -2.6, 1.1, -2.9, 270)])


def panel(wide, high, holes, z, thick, mat):
    """A flat wall facing +z with openings, as boxes. Each hole is [left, right, bottom, top]."""
    xs = sorted({-wide / 2, wide / 2, *[q for h in holes for q in h[:2]]})
    parts = []
    for left, right in zip(xs, xs[1:]):
        low = 0
        for h in sorted([h for h in holes if h[0] <= left and h[1] >= right], key=lambda h: h[2]):
            if h[2] > low: parts.append(b(right - left, h[2] - low, thick, (left + right) / 2, low, z, mat))
            low = h[3]
        if high > low: parts.append(b(right - left, high - low, thick, (left + right) / 2, low, z, mat))
    return parts


def bar(a, c, w, d, mat):
    """A straight timber between two points in the plane of z, as a box."""
    (x1, y1, z1), (x2, y2, z2) = a, c
    long = math.dist(a, c)
    if abs(x1 - x2) < 0.001: turn = [math.degrees(math.atan2(z2 - z1, y2 - y1)), 0, 0]
    else: turn = [0, 0, math.degrees(math.atan2(x1 - x2, y2 - y1))]
    return b(w, long, d, (x1 + x2) / 2, (y1 + y2) / 2 - long / 2, (z1 + z2) / 2, mat, turn=turn)


STUD, PINK = "suburb_stud", "suburb_siding_pink"
FRONT_HOLES = [[2.4, 3.6, 0.7, 2.1], [-3.6, -2.4, 0.7, 2.1], [0.025, 0.975, 0, 2.1], [2.4, 3.6, 3.7, 5.0], [-0.6, 0.6, 3.7, 5.0], [-3.6, -2.4, 3.7, 5.0]]


def false_front():
    """Number 10: the front of the same house, a hand's width deep, with props behind."""
    parts = panel(9.8, 5.55, FRONT_HOLES, 0.04, 0.08, PINK) + panel(9.8, 5.55, FRONT_HOLES, -0.015, 0.03, "suburb_ply")
    parts += [corner(-4.9, 5.55), corner(4.9, 5.55), b(9.9, 0.2, 0.05, 0, 2.86, 0.095, TRIM), b(9.9, 0.16, 0.05, 0, 5.38, 0.095, TRIM), b(9.86, 0.14, 0.03, 0, 0, 0.09, "suburb_concrete")]
    parts += [prism([[-1.12, 0], [1.12, 0], [0, 0.42]], 1.36, 0.5, 2.58, 0.68, SHINGLE), prism([[-0.94, 0], [0.94, 0], [0, 0.35]], 0.03, 0.5, 2.5785, 1.36, TRIM)]
    parts += [slab(10.44, 0.09, 1.0, 0, 5.88, 0.03, SHINGLE, 22.6), b(10.44, 0.17, 0.03, 0, 5.3, 0.46, TRIM)]
    made = [m("outside/shell", "porch"), m("outside/windows", "front_pink")]
    for x in (-4.6, -2.0, 1.4, 4.6): # Studs, and the braces that keep it up, each on a board laid flat.
        parts += [b(0.05, 5.5, 0.09, x, 0, -0.075, STUD), bar((x + 0.06, 3.9, -0.1), (x + 0.06, 0.05, -2.3), 0.045, 0.09, STUD), b(0.09, 0.04, 2.3, x + 0.06, 0.02, -1.2, STUD)]
        made.append(m("outside/fences", "sandbags", x + 0.06, 0.06, -2.25))
    for y in (0.35, 2.75, 5.3): parts.append(b(9.7, 0.09, 0.05, 0, y, -0.14, STUD) if y > 1 else b(3.0, 0.09, 0.05, -2.6, y, -0.14, STUD))
    parts += [hit(4.9, 5.5, 0.2, -2.43, 0, 0), hit(3.92, 5.5, 0.2, 2.94, 0, 0), hit(1.0, 3.3, 0.2, 0.5, 2.1, 0)]
    # There is room to walk between the wall and the low end of a brace.
    parts += [hit(0.12, 1.6, 1.0, x + 0.06, 0, -1.9) for x in (-4.6, -2.0, 1.4, 4.6)]
    return prop(parts, made)


def bones():
    """The Hollis again, as studs. The front faces +z, as `house` has it."""
    parts = []
    def run(a, c, gaps=(), y=0.0, tall=2.55, solid=True):
        (x1, z1), (x2, z2) = a, c
        n = math.dist(a, c)
        along = abs(x2 - x1) > abs(z2 - z1)
        def at(t): return x1 + (x2 - x1) * t / n, z1 + (z2 - z1) * t / n
        marks = [i * 0.6 for i in range(int(n / 0.6) + 1)] + [n]
        for t in marks:
            if any(lo < t < hi for lo, hi in gaps): continue
            x, z = at(t); parts.append(b(0.045 if along else 0.09, tall, 0.09 if along else 0.045, x, y, z, STUD))
        for lo, hi in gaps:
            for t in (lo, hi): x, z = at(t); parts.append(b(0.045 if along else 0.09, tall, 0.09 if along else 0.045, x, y, z, STUD))
            x, z = at((lo + hi) / 2); parts.append(b(hi - lo if along else 0.09, 0.14, 0.09 if along else hi - lo, x, y + 2.12, z, STUD))
        edges = [0, *[q for g in gaps for q in g], n]
        for lo, hi in zip(edges[::2], edges[1::2]):
            x, z = at((lo + hi) / 2); w = hi - lo
            if w < 0.05: continue
            parts.append(b(w if along else 0.09, 0.045, 0.09 if along else w, x, y, z, STUD))
            if solid and y == 0: parts.append(hit(w if along else 0.1, 2.6, 0.1 if along else w, x, 0, z))
        x, z = at(n / 2)
        parts.append(b(n if along else 0.09, 0.07, 0.09 if along else n, x, y + tall, z, STUD))
    W, D = 4.9, -8.4
    run((-W, 0), (W, 0), [(5.0, 6.0)]); run((-W, D), (W, D)); run((-W, 0), (-W, D)); run((W, 0), (W, D), [(5.8, 6.8)])
    run((1.15, 0), (1.15, D), [(1.0, 2.3), (6.4, 7.4)]); run((-1.15, 0), (-1.15, D), [(0.25, 1.2), (6.9, 7.7)])
    run((1.15, -4.3), (W, -4.3), [(1.0, 2.5)]); run((-W, -4.3), (-1.15, -4.3))
    for i in range(17): parts.append(b(0.045, 0.2, 8.4, -W + i * W / 8, 2.63, D / 2, STUD) if i not in (6, 7) else b(0.045, 0.2, 3.4, -W + i * W / 8, 2.63, -1.7, STUD))
    for a, c in (((-W, 0), (W, 0)), ((W, 0), (W, D)), ((-W, 0), (-W, D))): run(a, c, y=2.86, tall=2.4, solid=False)
    return parts


def chest(name, w, h, d, rows, holds, columns=1, foot=0.08):
    """A chest from art/models/suburb_furniture, and where drawers.gd hangs its drawers. furniture.py has the same sizes."""
    face_h, face_w = (h - foot - 0.06) / rows, (w - 0.05) / columns
    faces = [[rn(face_w - 0.015), rn(face_h - 0.015), rn((c - (columns - 1) / 2) * face_w), rn(foot + 0.02 + face_h * (r + 0.5)), rn(d / 2 - 0.01)] for r in range(rows) for c in range(columns)]
    return prop([hit(w, h, d, 0, 0, 0)], [m("furniture/chests", name)], "suburb/drawers"), dict(faces=faces, deep=rn(d - 0.06), holds=holds, shape=f"furniture/chests {name}_drawer")


CHESTS = {
    "dresser": chest("dresser", 1.0, 0.86, 0.45, 3, ["cloth"] * 6, 2), "nightstand": chest("nightstand", 0.42, 0.55, 0.38, 2, ["paper", ""]), "console": chest("console", 0.9, 0.78, 0.28, 1, ["keys", "paper"], 2, 0.55),
    "sideboard": chest("sideboard", 1.4, 0.82, 0.42, 2, ["cloth", "cloth", "forks", "forks"], 2, 0.12), "files": chest("files", 0.45, 1.1, 0.5, 3, ["paper"] * 3, foot=0.02),
}


def cushions(name, w, seats):
    """A sofa or an armchair with its back at -z."""
    each = (w - 0.32) / seats
    return prop([hit(w, 0.42, 0.8, 0, 0, 0), hit(w, 0.8, 0.2, 0, 0, -0.32)], [m("furniture/seats", name)], seats=[{"at": [rn((i - (seats - 1) / 2) * each), 0.49, 0.1], "size": [rn(each), 0.95, 0.75]} for i in range(seats)])


def kitchen():
    """The still parts of the kitchen. kitchen.gd puts the rest on it, and cupboard.gd its doors."""
    lo, hi = -1.2, 1.08
    return script("kitchen", [b(hi - lo, 0.42, 0.012, (lo + hi) / 2, 0.92, -0.294, "suburb_tile"), hit(hi - lo, 0.92, 0.6, (lo + hi) / 2, 0, 0), hit(0.62, 1.78, 0.66, 1.42, 0, 0)],
        models=[m("kitchen/kitchen", "counter"), m("kitchen/kitchen", "stove"), m("kitchen/kitchen", "fridge")])


def shut(w, h, d, front, title="cupboard", right=False, y=0.0):
    """What a hinged door over an open cupboard needs set. `front` is its file and parts, for cupboard.gd."""
    return dict(door=[rn(w), rn(h), 0.022], at=[0, rn(y + h / 2), rn(d / 2 + 0.01)], front=front, title=title, right=right)


def furniture(name, *boxes, **k): return prop(list(boxes), [m("furniture/" + name.split()[0], name.split()[1])], **k)


wprops("suburb", {
    "suburb_town": script("town"), "suburb_sky": script("sky"), "suburb_light": script("light"), "suburb_curtain": script("curtain"),
    "suburb_tree": script("tree", [hit(0.24, 2.0, 0.24, 0, 0, 0)]),
    "suburb_shrub": script("tree"),
    "suburb_house_butter": house("butter"), "suburb_house_mint": house("mint"), "suburb_house_four": four(), "suburb_garage_shell": garage_shell(),
    "suburb_fence": prop([hit(2.4, 1.15, 0.08, 0, 0, 0)], [m("outside/fences", "fence")]), "suburb_boards": prop([hit(2.4, 1.75, 0.08, 0, 0, 0)], [m("outside/fences", "boards")]),
    "suburb_front": false_front(), "suburb_bones": prop(bones()),
    "suburb_arch_95": prop([], [m("doors/casing", "arch_95")]), "suburb_arch_100": prop([], [m("doors/casing", "arch_100")]), "suburb_arch_130": prop([], [m("doors/casing", "arch_130")]), "suburb_arch_150": prop([], [m("doors/casing", "arch_150")]),
    "suburb_mailbox": script("mailbox", [hit(0.16, 1.15, 0.4, 0, 0, 0)], models=[m("street/mailbox", "mailbox")]),
    "suburb_lantern": script("lantern"), "suburb_street_lamp": script("lantern", [hit(0.16, 3.0, 0.16, 0, 0, 0)]),
    "suburb_swings": script("swings", [hit(0.1, 2.1, 0.1, x, 0, z) for x in (-1.5, 1.5) for z in (-0.75, 0.75)]),
    "suburb_sprinkler": script("sprinkler"), "suburb_laundry": script("laundry", [hit(0.08, 2.0, 0.08, 0, 0, 0)]), "suburb_dog": script("dog", [hit(0.8, 0.85, 0.95, 0, 0, 0)]),
    "suburb_tricycle": script("tricycle", [hit(0.4, 0.4, 0.55, 0, 0, 0)]),
    "suburb_lemonade": script("lemonade", [hit(1.3, 0.78, 0.5, 0, 0, 0)], models=[m("street/lawn", "stand")]),
    "suburb_mower": script("mower", [hit(0.55, 0.45, 0.62, 0, 0, 0)]), "suburb_garage_door": script("garage_door"), "suburb_sky_desk": script("sky_desk"), "suburb_trolley": script("trolley"),
    "suburb_tv": script("television", [hit(0.8, 1.0, 0.44, 0, 0, 0)]), "suburb_phone": script("phone"), "suburb_kitchen": kitchen(),
    "suburb_dinner": script("dinner", [hit(0.95, 0.74, 1.7, 0, 0, 0)], models=[m("furniture/tables", "dinner")]),
    "suburb_bed": script("bed"), "suburb_moving_box": script("moving_box"), "suburb_height_marks": script("height_marks"), "suburb_blind": script("blind"), "suburb_blank_door": script("blank_door"),
    "suburb_radio": script("radio"), "suburb_tape": script("tape"), "suburb_model": script("model"), "suburb_paint": script("paint"), "suburb_bath": script("bath"), "suburb_chimes": script("chimes"),
    "suburb_label": script("label"), "suburb_tap": script("faucet"),
    **{"suburb_" + k: v[0] for k, v in CHESTS.items()},
    "suburb_sofa": cushions("sofa", 1.9, 3), "suburb_armchair": cushions("armchair", 0.86, 1),
    "suburb_chair": furniture("seats chair", hit(0.42, 0.9, 0.42, 0, 0, 0), seats=[{"at": [0, 0.455, 0.02], "size": [0.46, 0.95, 0.5]}]),
    "suburb_coffee_table": furniture("tables coffee_table", hit(1.05, 0.4, 0.5, 0, 0, 0)), "suburb_rug": furniture("small rug"), "suburb_picture": furniture("small picture"),
    "suburb_table": furniture("tables table", hit(1.3, 0.75, 0.75, 0, 0, 0)), "suburb_desk": furniture("tables desk", hit(1.0, 0.75, 0.5, 0, 0, 0)),
    "suburb_toilet": prop([hit(0.4, 0.4, 0.7, 0, 0, 0)], [m("bathroom/bathroom", "toilet")], "toilet", seats=[{"at": [0, 0.42, 0.14], "size": [0.42, 0.45, 0.45]}]),
    "suburb_basin": script("faucet", [hit(0.62, 0.86, 0.46, 0, 0, 0)], models=[m("bathroom/bathroom", "basin")]),
    "suburb_cabinet": script("cupboard", [hit(0.5, 0.6, 0.16, 0, 0, 0)], models=[m("bathroom/bathroom", "cabinet")]),
    "suburb_linen": script("cupboard", [hit(0.7, 1.9, 0.42, 0, 0, 0)], models=[m("bathroom/bathroom", "linen")]),
    "suburb_wardrobe": script("cupboard", [hit(1.0, 1.95, 0.55, 0, 0, 0)], models=[m("furniture/wardrobe", "wardrobe"), m("furniture/wardrobe", "clothes")]),
    "suburb_cup_cupboard": script("cupboard", [hit(0.55, 0.62, 0.3, 0, 0, 0)], models=[m("kitchen/fronts", "upper_box")]), "suburb_door_only": script("cupboard"),
    "suburb_for_sale": script("label", [hit(0.12, 1.75, 0.12, -0.42, 0, 0)], models=[m("street/signs", "for_sale")]),
    "suburb_workbench": prop([hit(1.8, 0.89, 0.6, 0, 0, 0)], [m("things/bench", "bench"), {"scene": "res://art/models/bench_vice_01/bench_vice_01.gltf", "at": [0.72, 0.89, 0.16]}]), "suburb_bench_drawers": script("drawers"),
    "suburb_board_sign": script("label", models=[m("street/signs", "board")]),
    "suburb_easel": script("label", [hit(0.62, 1.0, 0.4, 0, 0, 0)], models=[m("street/signs", "easel")]),
    "suburb_trestle_top": prop([b(1.6, 0.02, 0.9, 0, 0.751, 0, "suburb_ply", solid=True)]),
    "suburb_sawhorse": prop([hit(1.1, 0.75, 0.4, 0, 0, 0)], [m("street/lawn", "sawhorse")]),
    "suburb_cartons": prop([hit(1.1, 0.78, 0.46, 0.27, 0, 0)], [m("things/boxes", "cartons")]),
}, apart=True)


PATH = R / "data/props/suburb.json" # A prop that is a scene, which wprops doesn't write.
PATH.write_text(PATH.read_text().replace('  "props": {', '  "props": {\n    "suburb_front_door": {"scene": "res://game/props/suburb/front_door.tscn"},', 1))


def windows(put, who):
    front = [("living", 5.5, 0, 0.62, 2.2), ("dining", 11.5, 0, 0.62, 2.2), ("bed_front", 5.5, 1, 0.58, 2.12), ("up_hall", 8.5, 1, 0.58, 2.12), ("bed_side", 11.5, 1, 0.58, 2.12)]
    cloth = {"bed_front": "#dfe6ee", "bed_side": "#f0dcd2"}
    for id, z, s, low, high in front:
        put(id + "_curtain", "suburb_curtain", -11.1, z, 270, storey=s, lamp_id=f"{who}_{id}", bottom=low, top=high, cloth=cloth.get(id, "#efe6d2"))
    put("living_side_curtain", "suburb_curtain", -13.2, 3.7, 0, lamp_id=f"{who}_living", bottom=0.67, top=2.2)
    # Each lamp, and its switch from there: x, height, z and the way it faces, as the west house stands.
    turned = -1 if who == "e" else 1
    for id, x, z, s, (sx, sy, sz), yaw in (
            ("living", -13.2, 5.5, 0, (-0.15, 1.2, 1.79), 180), ("kitchen", -17.3, 5.5, 0, (0.1, 1.2, 1.79), 180), ("dining", -13.2, 11.5, 0, (0.75, 1.2, -1.79), 0),
            ("bath", -17.3, 11.5, 0, (-0.35, 1.2, -1.79), 0), ("hall", -11.9, 8.1, 0, (0.4, 1.2, -0.69), 0),
            ("bed_front", -13.2, 5.5, 1, (-0.2, 1.2, 1.79), 180), ("bed_back", -17.3, 5.5, 1, (-0.2, 1.2, 1.79), 180), ("bed_side", -13.2, 11.5, 1, (0.8, 1.2, -1.79), 0),
            ("up_bath", -16.8, 11.5, 1, (-1.14, 1.2, 0.95), 90), ("up_hall", -18.1, 8.5, 1, (0.45, 1.2, -1.09), 0)):
        put(id + "_light", "suburb_light", x, z, 0, storey=s, lamp_id=f"{who}_{id}", height=UP if s else 2.6, switch_at=[sx, sy, sz], switch_yaw=yaw)


UP = 2.4


def furnish(put, who):
    west = who == "w"
    number = "6" if west else "8"
    put("shell", "suburb_house_butter" if west else "suburb_house_mint", -11, 8.5, 90)
    windows(put, who)
    put("front_door", "suburb_front_door", -11.0, 8.0, 90, address=number, paint="#8c2f2b" if west else "#2f5a78")
    put("lantern", "suburb_lantern", -10.92, 7.24, 90, 1.85, lamp_id="porch_" + number, porch=True, energy=1.0, reach=4.5)
    # The ways between rooms.
    for id, w, x, z, yaw, s in (("living", 130, -12.5, 7.35, 0, 0), ("kitchen", 100, -17.9, 7.35, 0, 0), ("dining", 95, -11.75, 9.65, 0, 0), ("between", 150, -15.3, 5.7, 90, 0), ("passage", 95, -18.75, 9.65, 0, 1)):
        put(id + "_arch", f"suburb_arch_{w}", x, z, yaw, 0, s)
    # The living room.
    put("sofa", "suburb_sofa", -13.3, 4.12, 0)
    put("rug", "suburb_rug", -13.3, 5.4, 0)
    put("coffee_table", "suburb_coffee_table", -13.3, 5.25, 0)
    put("brochure", "document", -13.1, 5.25, 12, 0.4, text="suburb/brochure")
    put("tv", "suburb_tv", -14.3, 7.03, 180, other=("E" if west else "W") + "Tv")
    put("armchair", "suburb_armchair", -14.75, 4.6, 60)
    put("picture_living", "suburb_picture", -15.25, 4.35, 90, 1.45)
    # The kitchen: the counter, and the doors that swing.
    KX, KZ = -19.0, 5.5
    put("kitchen", "suburb_kitchen", KX, KZ, 90, house=who)
    put("sink", "suburb_door_only", KX, KZ, 90, None, **{**shut(0.56, 0.74, 0.6, "kitchen/fronts wide"), "at": [-0.91, 0.48, 0.31]})
    put("sink_doors", "suburb_door_only", KX, KZ, 90, None, **{**shut(0.59, 0.74, 0.6, "kitchen/fronts wider", right=True), "at": [-0.31, 0.48, 0.31]})
    put("oven", "suburb_door_only", KX, KZ, 90, None, **{**shut(0.58, 0.56, 0.6, "kitchen/fronts oven", "oven"), "at": [0.31, 0.42, 0.312], "drops": True, "angle": 88.0})
    put("low_cupboard", "suburb_door_only", KX, KZ, 90, None, **{**shut(0.43, 0.74, 0.6, "kitchen/fronts narrow"), "at": [0.85, 0.48, 0.31]})
    put("fridge", "suburb_door_only", KX, KZ, 90, None, **{**shut(0.61, 1.7, 0.6, "kitchen/fronts fridge", "fridge", True), "at": [1.42, 0.91, 0.33]})
    put("tap", "suburb_tap", KX, KZ + 0.38, 90, spout=[0, 1.12, -0.02], fall=0.38, shape="kitchen_tap")
    for i in range(2): put(f"cups_{i + 1}", "suburb_cup_cupboard", KX - 0.14, KZ - 0.05 - 0.56 * i, 90, 1.62, **shut(0.53, 0.6, 0.3, "kitchen/fronts upper", right=bool(i)))
    put("kitchen_note", "document", KX + 0.12, KZ - 0.88, 80, 0.922, text="suburb/note_kitchen")
    put("kitchen_bin", "waste_bin", -15.6, 7.05)
    # The hall.
    put("phone", "suburb_phone", -15.6, 7.4, 0, 1.35, number=number)
    put("console", "suburb_console", -14.45, 7.56, 0, **CHESTS["console"][1])
    put("hall_chair", "suburb_chair", -19.0, 8.45, 90)
    put("picture_hall", "suburb_picture", -19.3, 8.45, 90, 1.4)
    # The dining room.
    put("dinner", "suburb_dinner", -13.3, 11.6, 0)
    for i, (dx, dz) in enumerate(((0.62, -0.42), (0.62, 0.42), (-0.62, -0.42), (-0.62, 0.42))): put(f"chair_{i + 1}", "suburb_chair", -13.3 + dx, 11.6 + dz, 270 if dx > 0 else 90)
    put("sideboard", "suburb_sideboard", -15.02, 11.5, 90, **CHESTS["sideboard"][1])
    put("picture_dining", "suburb_picture", -15.25, 11.5, 90, 1.3)
    # The downstairs bathroom.
    put("toilet", "suburb_toilet", -18.5, 12.98, 180)
    put("basin", "suburb_basin", -17.2, 13.05, 180, spout=[0, 1.02, -0.02], fall=0.24)
    put("cabinet", "suburb_cabinet", -17.2, 13.26, 180, 1.35, **shut(0.48, 0.58, 0.16, "bathroom/bathroom cabinet_door cabinet_mirror", "cabinet"))
    put("linen", "suburb_linen", -15.57, 11.6, 270, **shut(0.68, 1.88, 0.42, "kitchen/fronts tall"))
    # Upstairs.
    def up(id, kind, x, z, yaw=0, y=None, **more): put(id, kind, x, z, yaw, y, 1, **more)
    up("bed_double", "suburb_bed", -14.2, 5.4, 90, wide=1.3, cover="#6f93b5" if west else "#b58a9c")
    for i, z in enumerate((4.4,)): up(f"nightstand_{i + 1}", "suburb_nightstand", -15.02, z, 90, **CHESTS["nightstand"][1])
    up("dresser", "suburb_dresser", -11.72, 3.93, 0, **CHESTS["dresser"][1])
    up("wardrobe", "suburb_wardrobe", -14.67, 7.02, 180, **{**shut(0.48, 1.88, 0.55, "kitchen/fronts wardrobe", "wardrobe"), "at": [-0.25, 0.975, 0.285]})
    up("wardrobe_right", "suburb_door_only", -14.67, 7.02, 180, **{**shut(0.48, 1.88, 0.55, "kitchen/fronts wardrobe", "wardrobe", right=True), "at": [0.25, 0.975, 0.285]})
    up("picture_bed", "suburb_picture", -15.25, 5.4, 90, 1.5)
    up("blind", "suburb_blind", -19.3, 5.5, 90)
    up("back_side_curtain", "suburb_curtain", -17.3, 3.7, 0, lamp_id=who + "_bed_back", bottom=0.58, top=2.12, cloth="#cfe0d4")
    if west:
        up("bed_small", "suburb_bed", -16.4, 5.0, 270, wide=0.95, cover="#7aa38b")
        up("desk", "suburb_desk", -18.4, 3.95, 0)
        up("desk_chair", "suburb_chair", -18.4, 4.5, 180)
        up("homework", "document", -18.4, 3.98, 6, 0.756, text="suburb/homework")
        up("height_marks", "suburb_height_marks", -14.8, 7.4, 0)
        up("unmarked_words", "suburb_label", -18.85, 13.34, 180, 0, lines=[])
    else:
        up("moving_box", "suburb_moving_box", -17.0, 5.6, 40)
        up("cartons", "suburb_cartons", -16.2, 4.1, 0)
        up("cartons_two", "suburb_cartons", -15.75, 6.95, 180)
        up("blank_door", "suburb_blank_door", -18.75, 13.34, 180)
    up("bed_guest", "suburb_bed", -14.2, 11.9, 90, wide=0.95, cover="#c98a7d")
    up("nightstand_guest", "suburb_nightstand", -15.02, 11.1, 90, **CHESTS["nightstand"][1])
    up("reading_chair", "suburb_armchair", -11.75, 12.75, 225)
    up("dresser_guest", "suburb_dresser", -13.4, 9.95, 0, **CHESTS["dresser"][1])
    up("hall_seat", "suburb_chair", -17.0, 7.68, 0)
    up("bath", "suburb_bath", -15.72, 11.6, 90)
    up("up_toilet", "suburb_toilet", -17.3, 12.98, 180)
    up("up_basin", "suburb_basin", -16.9, 9.98, 0, spout=[0, 1.02, -0.02], fall=0.24)
    up("up_cabinet", "suburb_cabinet", -16.9, 9.78, 0, 1.35, **shut(0.48, 0.58, 0.16, "bathroom/bathroom cabinet_door cabinet_mirror", "cabinet"))


RED_INK = "#8c2f2b"


def street(props, on):
    def put(*a, **k): props.append(P(*a, **k))
    props += [P("four_shell", "suburb_house_four", 0, 0), P("garage_shell", "suburb_garage_shell", -4.6, 1.3),
        P("tree_west", "suburb_tree", -7.6, 5.0), P("tree_west_two", "suburb_tree", -7.6, 11.8, 70), P("tree_east", "suburb_tree", 7.6, 12.0, 180), P("tree_east_two", "suburb_tree", 7.6, 5.2, 250),
    ]
    for who, turned in (("w", 1), ("e", -1)):
        for i, z in enumerate((4.4, 6.6, 10.4, 12.6)):
            props.append(P(f"{who}_shrub_{i + 1}", "suburb_shrub", turned * -10.5, z if turned > 0 else 17 - z, 90 * turned, hedge=[1.3, 0.62, 0.55]))
    for number, x, z, yaw in (("4", 2.75, 3.4, 0), ("6", -5.55, 9.15, 90), ("8", 5.3, 7.85, 270), ("10", 3.4, -8.95, 0)): put("mailbox_" + number, "suburb_mailbox", x, z, yaw, address=number, letter="suburb/letter_" + number)
    for i, (x, z) in enumerate(((-4.75, 5.2), (4.9, 11.6), (-6.4, -9.1), (9.2, -9.2))): put(f"street_lamp_{i + 1}", "suburb_street_lamp", x, z, lamp_id=f"street_{i + 1}")
    put("porch_lantern", "suburb_lantern", 1.12, 1.41, 0, 1.75, lamp_id="porch_4", porch=True, energy=0.9, reach=4.0)
    put("for_sale", "suburb_for_sale", -6.6, 6.5, 100, lines=[["FOR SALE", 0.13, 0.06, 1.33, 0.014, RED_INK, "serif_bold"], ["THE HOLLIS", 0.07, 0.06, 1.18, 0.014, "#2b2d33", "serif_bold"], ["three bedrooms", 0.07, 0.06, 1.07, 0.014, "#2b2d33", "script"]])
    put("sale_brochure", "document", -6.37, 6.86, 100, 1.09, text="suburb/brochure")
    put("lemonade", "suburb_lemonade", 5.6, 5.4, 293)
    put("lemonade_words", "suburb_label", 5.6, 5.4, 293, lines=[["LEMONADE  5¢", 0.15, 0, 1.47, 0.312, RED_INK, "hand"]])
    put("sales_sign", "suburb_board_sign", 4.3, 3.07, 0, 2.5, lines=[["EVENING ACRES", 0.2, 0, 0.32, 0.022, RED_INK, "serif_bold"], ["SALES OFFICE  ·  A DUNMORE COMMUNITY", 0.075, 0, 0.11, 0.022, "#2b2d33", "sign"]])
    put("easel", "suburb_easel", 5.6, 3.35, 350, lines=[["MODEL", 0.13, 0, 0.83, 0.075, RED_INK, "serif_bold"], ["HOMES", 0.13, 0, 0.69, 0.1, RED_INK, "serif_bold"], ["walk right in", 0.08, 0, 0.52, 0.13, "#2b2d33", "script"]])
    put("tricycle", "suburb_tricycle", 2.5, 5.3)
    # The garage.
    put("garage_door", "suburb_garage_door", -4.6, 1.38, 0, button_at=[-1.75, 1.25, -0.27])
    put("mower", "suburb_mower", -3.0, -0.4, 170)
    put("workbench", "suburb_workbench", -6.8, -1.7, 90)
    put("bench_drawers", "suburb_bench_drawers", -6.8, -1.7, 90, faces=[[0.5, 0.14, -0.55, 0.75, 0.29], [0.5, 0.14, 0.0, 0.75, 0.29], [0.5, 0.14, 0.55, 0.75, 0.29]], deep=0.5, shape="things/bench drawer", holds=["tools", "paper", "keys"])
    put("radio", "suburb_radio", -6.85, -1.2, 80, 0.89)
    put("mower_note", "document", -6.8, -2.0, 95, 0.892, text="suburb/mower")
    put("garage_light", "suburb_light", -4.6, -1.6, 0, lamp_id="four_garage", height=2.7, bare=True, kept=True, switch_at=[2.48, 1.2, -0.6], switch_yaw=270)
    # The sales office.
    put("model", "suburb_model", 3.55, -1.1, 0)
    put("sales_desk", "suburb_table", 3.4, -3.5, 0)
    put("sales_chair", "suburb_chair", 3.4, -4.2, 0)
    put("sales_chair_a", "suburb_chair", 2.95, -2.85, 170)
    put("sales_chair_b", "suburb_chair", 3.85, -2.85, 190)
    put("tape", "suburb_tape", 3.0, -3.5, 10, 0.755)
    put("ledger", "document", 3.45, -3.45, 4, 0.756, text="suburb/sold")
    put("desk_brochure", "document", 3.8, -3.4, -12, 0.756, text="suburb/brochure")
    put("office_phone", "suburb_phone", 4.7, -4.5, 0, 1.35, number="4")
    put("office_files", "suburb_files", -1.0, -4.27, 0, **CHESTS["files"][1])
    put("office_bin", "waste_bin", 2.4, -4.2)
    put("office_picture", "suburb_picture", 2.0, -1.0, 90, 1.4)
    put("sales_light", "suburb_light", 3.9, -1.6, 0, lamp_id="four_sales", kept=True, energy=1.4, reach=6.0, switch_at=[0.85, 1.2, 2.73], switch_yaw=180)
    put("sales_curtain", "suburb_curtain", 2.75, 1.13, 180, lamp_id="four_sales", width=0.95, bottom=0.72, top=2.2, drawn=False)
    put("back_sofa", "suburb_sofa", 0.4, -4.1, 0)
    put("back_picture", "suburb_picture", 0.4, -4.5, 0, 1.4)
    put("back_light", "suburb_light", 0.2, -3.4, 0, lamp_id="four_back", kept=True, switch_at=[-2.18, 1.2, 0.9], switch_yaw=90)
    # The yards.
    put("swings", "suburb_swings", -12.6, -12.2, 30)
    put("laundry", "suburb_laundry", -13.4, -5.9)
    put("dog", "suburb_dog", -17.9, -13.6, 20)
    for i, (x, z, yaw) in enumerate(((-18.7, -10.6, 0), (-16.25, -10.6, 0), (-15.05, -13.75, 270))): put(f"dog_fence_{i + 1}", "suburb_boards", x, z, yaw)
    put("dog_card", "document", -16.0, -10.55, 0, 1.25, text="suburb/note_dog", standing=True)
    put("sprinkler", "suburb_sprinkler", -15.5, -1.6, 0, tap_at=[1.0, 0.7, 5.12], tap_yaw=180.0)
    put("front_ten", "suburb_front", 0.6, -10.9)
    put("front_ten_door", "suburb_front_door", 1.1, -10.88, 0, address="10", paint="#c8a23a")
    put("front_ten_lantern", "suburb_lantern", 1.86, -10.8, 0, 1.85, lamp_id="porch_10", porch=True, energy=1.0, reach=4.5)
    put("front_ten_words", "suburb_label", 0.6, -10.95, 180, lines=[["No. 10", 0.3, 1.0, 1.5, 0.02, "#1d1d1f"], ["FRONT", 0.3, 1.0, 1.1, 0.02, "#1d1d1f"]])
    put("bones", "suburb_bones", 11.0, -2.1, 270)
    put("bones_door", "suburb_front_door", 11.0, -1.6, 270, address="12", paint="#b9b6ae", bell_at=[0.65, 1.15, 0.075])
    put("sawhorse_a", "suburb_sawhorse", 13.4, -0.4, 90)
    put("sawhorse_b", "suburb_sawhorse", 14.5, -0.4, 90)
    put("sawhorse_top", "suburb_trestle_top", 13.95, -0.4)
    put("plan", "document", 13.95, -0.4, 90, 0.774, text="suburb/plan")
    put("bones_chair", "suburb_chair", 13.2, 1.6, 200)
    for i, z in enumerate((-3.4, -1.0)): put(f"side_fence_{i + 1}", "suburb_fence", -11.0, z, 90)
    # Upstairs at number four.
    props.extend(on(1,
        P("sun_chair_a", "suburb_armchair", -1.35, 1.95, 65), P("sun_chair_b", "suburb_chair", 4.75, 1.65, 0), P("sun_chair_c", "suburb_chair", 5.4, 1.65, 0),
        P("sun_light", "suburb_light", 2.6, 2.1, 0, lamp_id="four_porch", kept=True, height=UP, energy=0.5, reach=4.0, switch_at=[-1.45, 1.2, -0.68], switch_yaw=0),
        P("closing_table", "suburb_table", 3.9, -2.3, 0), P("closing_chair", "suburb_chair", 3.9, -3.0, 0), P("closing_chair_b", "suburb_chair", 3.9, -1.6, 180),
        P("contract", "document", 3.85, -2.3, 3, 0.756, text="suburb/contract"), P("chimes", "suburb_chimes", 5.99, -1.6, 270), P("paint", "suburb_paint", 2.01, -1.2, 90),
        P("design_light", "suburb_light", 3.9, -1.8, 0, lamp_id="four_design", kept=True, height=UP, switch_at=[0.8, 1.2, 2.98], switch_yaw=180),
        P("sample_bed", "suburb_bed", -0.85, -3.75, 90, wide=0.95, cover="#c9b27a"), P("sample_light", "suburb_light", 0.4, -3.4, 0, lamp_id="four_samples", kept=True, height=UP, energy=0.7, switch_at=[1.5, 1.2, 1.08], switch_yaw=180),
        P("sample_curtain", "suburb_curtain", 4.6, -4.5, 0, lamp_id="four_design", width=1.7, bottom=0.58, top=2.12, drawn=False),
        # Behind the sky.
        P("sky_desk", "suburb_sky_desk", 0.9, 14.85, 180), P("sky_notes", "document", -0.35, 14.83, 180, 1.55, text="suburb/schedule", standing=True), P("sky_chair", "suburb_chair", 19.3, 14.25, 270),
        P("trolley", "suburb_trolley", 0, 14.85, 180),
        *[P(f"back_light_{i + 1}", "suburb_light", x, 14.3, 0, lamp_id=f"gallery_{i + 1}", bare=True, kept=True, height=3.1, energy=1.3, reach=6.0, switch_at=[0.5, 1.2, 0.54], switch_yaw=180) for i, x in enumerate((-17.2, -9.0, 0.5, 9.0, 17.2))],
        P("back_words", "suburb_label", 0, 13.67, 0, lines=[[w, h, x, y, 0.004, "#1d1d1f"] for w, h, x, y in (("SKY 1 OF 9", 0.22, -15.5, 1.7), ("SKY 5 OF 9", 0.22, 2.2, 1.7), ("SKY 9 OF 9", 0.22, 15.6, 1.7), ("EVENING SIDE", 0.14, -10.5, 1.8), ("THIS WAY UP", 0.14, 10.6, 1.8), ("KEEP DRY", 0.09, 4.4, 1.35))]),
    ))
