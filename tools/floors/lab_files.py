"""The secret lab's crate store, briefing room and colonel's office.

What moves is in game/props/secret_lab/files_*.gd. The crates that open are lab_files_crate,
each with an `inside` from files_in_<name>.gd. The words are in data/documents/lab_files.json,
the voices in data/voices/lab_files.json, and the film's timing in data/secret_lab/files_film.json.
"""
import random

from lab_kit import *
import office_furniture


def cyl(dia, h, x, y, z, mat, turn=None, sides=12): # Plainer than the kit's, for legs and knobs
    return b(dia, h, dia, x, y, z, mat, turn=turn, shape="cylinder", sides=sides)


def thing(name, *at, **more): return office_furniture.thing(name, *at, kit="lab_files", **more)


S = "secret_lab/files_"
PINE, PINED, WALNUT = "lab_files_pine", "lab_files_pine_dark", "lab_files_walnut"
BRASS, OXBLOOD = "#b08d4a r0.35 m0.85", "#4e2a20 r0.45"
W, N, E_, SO = -19.85, 9.4, -9.6, 14.85 # Faces of the crate store's walls
MARKS = [] # Stencils on the crates that stay shut: [x, y, z, yaw, width, which]
SPREAD = random.Random(1947)
WORDS = 64 # The first stencil that isn't a number


def crate(w, h, d, x, y, z, faces=(1,), marks=True, front=None):
    """A nailed crate. `faces` says which of its long sides show, +1 for south."""
    mat, trim = SPREAD.choice([(PINE, PINED), (PINED, PINE), (PINE, PINE), (PINE, PINED)])
    parts = [s(w - 0.03, h - 0.01, d - 0.03, x, y, z, mat)]
    brace = SPREAD.random() < 0.45
    for f in faces:
        face = z + f * (d / 2 - 0.008)
        parts += [b(w, 0.075, 0.022, x, q, face, trim) for q in (y, y + h - 0.082)]
        parts += [b(0.075, h - 0.15, 0.02, x + k * (w / 2 - 0.0375), y + 0.07, face, trim) for k in (-1, 1)]
        if brace:
            long = math.hypot(w - 0.15, h - 0.15)
            parts.append(b(long, 0.07, 0.014, x, y + h / 2 - 0.035, face, trim, turn=[0, 0, SPREAD.choice([-1, 1]) * math.degrees(math.atan2(h - 0.15, w - 0.15))]))
        if marks and w > 0.5:
            wide = min(w * 0.6, 0.62)
            yaw = 0 if f > 0 else 180
            MARKS.append([x, y + h * 0.62, z + f * (d / 2 + 0.006), yaw, wide, SPREAD.randrange(64)])
            if SPREAD.random() < 0.7:
                MARKS.append([x, y + h * 0.62 - wide * 0.3, z + f * (d / 2 + 0.006), yaw, wide, WORDS + SPREAD.randrange(64)])
    parts += [b(0.02, 0.075, d, x + k * (w / 2 - 0.008), q, z, trim) for k in (-1, 1) for q in (y, y + h - 0.083)]
    return parts


def pallet(w, d, x, y, z):
    return [b(w, 0.02, 0.11, x, y + 0.1, z + (i - 2) * (d - 0.12) / 4, PINED) for i in range(5)] + [b(0.08, 0.09, d, x + k * (w / 2 - 0.05), y, z, PINED) for k in (-1, 0, 1)] + [hit(w, 0.12, d, x, y, z)]


LEVELS = [0.14, 1.22, 2.28]


def rack(x0, x1, back, f, bays, keep, tops):
    """Steel racking against a wall, facing `f`, with crates everywhere but in the `keep` spans of the
    middle shelf, which hold those that open. All in the floor's own coordinates."""
    depth = 0.84
    z, front = back + f * depth / 2, back + f * depth
    parts = []
    step = (x1 - x0) / bays
    for i in range(bays + 1):
        parts += thing("rack_frame", x0 + i * step, 0, z) + [hit(0.07, 3.3, 0.06, x0 + i * step, 0, front - f * 0.03)]
    for y in LEVELS:
        for k in range(bays):
            parts += thing("rack_shelf", x0 + (k + 0.5) * step, y - 0.14, z, 0 if f > 0 else 180, fit=(round((step - 0.002) / 2.06, 4), 1, 1))
        parts.append(hit(x1 - x0, 0.02, depth - 0.06, (x0 + x1) / 2, y - 0.02, z))
    for level, y in enumerate(LEVELS):
        room_ = (LEVELS[level + 1] - 0.14 if level < 2 else tops) - y
        x = x0 + 0.06
        while x < x1 - 0.34:
            w = SPREAD.choice([0.46, 0.6, 0.72, 0.86, 0.95, 1.15])
            if level == 1:
                block = next((q for q in keep if x < q[1] + 0.02 and x + w > q[0] - 0.02), None)
                if block:
                    if block[0] - x > 0.36:
                        w = block[0] - x - 0.02
                    else:
                        x = block[1] + 0.02
                        continue
            post = next((x0 + i * step for i in range(1, bays) if x < x0 + i * step + 0.04 and x + w > x0 + i * step - 0.04), None) if level != 1 else None
            if post:
                if post - x > 0.4:
                    w = post - x - 0.05
                else:
                    x = post + 0.05
                    continue
            w = min(w, x1 - 0.06 - x)
            if w < 0.3:
                break
            h = min(room_, SPREAD.uniform(0.42, 0.92))
            d = SPREAD.uniform(0.55, 0.74)
            zz = front - f * (d / 2 + SPREAD.uniform(0.03, 0.1))
            parts += crate(w, h, d, x + w / 2, y, zz, (f,))
            if room_ - h > 0.32 and w > 0.5 and SPREAD.random() < 0.75: # A small one on top
                w2, h2 = w * SPREAD.uniform(0.5, 0.85), min(room_ - h - 0.03, SPREAD.uniform(0.2, 0.4))
                parts += crate(w2, h2, d * 0.8, x + w / 2 + SPREAD.uniform(-0.05, 0.05), y + h, zz, (f,))
            x += w + SPREAD.uniform(0.015, 0.07)
    parts.append(hit(x1 - x0, 1.0, depth - 0.1, (x0 + x1) / 2, 0, z)) # Nobody squeezes in between
    return parts


NORTH_KEEP = [(-19.62, -18.72), (-18.62, -17.72), (-17.52, -16.62), (-16.4, -15.5), (-15.36, -14.46), (-14.36, -13.46)]
SOUTH_KEEP = [(-19.66, -18.66), (-18.5, -17.6), (-17.44, -16.54), (-16.36, -15.46), (-15.1, -13.72), (-13.5, -12.5), (-12.3, -11.4)]
EGG = (-16.55, 0.8, 11.95)


def middle():
    """Stacks on pallets down the middle, with a face to each aisle."""
    parts = []
    x = -18.35
    for w in (1.15, 1.1, 1.3):
        m = x + w / 2
        parts += pallet(w, 1.18, m, 0, 12.25)
        y = 0.12
        while y < 2.45:
            h = SPREAD.uniform(0.5, 0.86)
            if abs(m - EGG[0]) < 0.3: # Room for the egg on the north side
                h = {0.12: EGG[1] - 0.12}.get(rn(y), 0.72 if rn(y) == EGG[1] else h)
                if rn(y) == EGG[1]:
                    parts += crate(w - 0.02, h, 0.56, m, y, 12.54, (1,))
                    parts += crate(0.13, h, 0.56, m - w / 2 + 0.07, y, 11.95, (-1,), False)
                    y += h
                    continue
            if SPREAD.random() < 0.5:
                parts += crate(w - 0.02, h, 1.14, m, y, 12.25, (1, -1))
            else:
                q = w * SPREAD.uniform(0.42, 0.58)
                parts += crate(q - 0.02, h, 1.14, x + q / 2, y, 12.25, (1, -1)) + crate(w - q - 0.02, h * SPREAD.uniform(0.85, 1.0), 1.1, x + q + (w - q) / 2, y, 12.25, (1, -1))
            y += h
        x += w + 0.03
    # Strapping round one of the stacks
    parts += [b(0.02, 2.3, 0.004, -17.9, 0.12, 12.25 + k * 0.578, STEEL) for k in (-1, 1)]
    return parts


STILL = [("lab_files_rack_north", rack(W + 0.1, -13.3, N + 0.02, 1, 3, NORTH_KEEP, 3.3)), ("lab_files_rack_south", rack(W + 0.1, -11.25, SO - 0.02, -1, 4, SOUTH_KEEP, 3.3)), ("lab_files_stacks", middle()),
         ("lab_files_corner", pallet(1.2, 0.95, -10.35, 0, 14.32) + crate(0.42, 0.5, 0.6, -9.9 + 0.02, 0.12, 14.42, (-1,)))]


def moved(parts, x, z): # From the floor's coordinates to a prop's own
    out = []
    for q in parts:
        q = dict(q)
        q["at"] = [rn(q["at"][0] - x), q["at"][1], rn(q["at"][2] - z)]
        out.append(q)
    return out


CENTERS = {"lab_files_rack_north": (-16.5, 9.84), "lab_files_rack_south": (-15.5, 14.4), "lab_files_stacks": (-16.4, 12.25), "lab_files_corner": (-10.3, 14.4)}


def gate():
    """The way to the other aisles, on the west wall, facing +Z here."""
    return prop([*thing("gate_frame"), *[hit(0.09, 2.35, 0.14, k * 0.66, 0, 0.07) for k in (-1, 1)], hit(1.3, 2.25, 0.16, 0, 0, 0.09)], script=S + "gate", merge=True)


def folding_chair():
    return prop([hit(0.36, 0.44, 0.34, 0, 0, 0), *seat("folding_tan")], seats=[{"at": [0, 0.457, 0.02], "size": [0.46, 0.92, 0.5]}])


def projector_table():
    p = [hit(1.5, 0.88, 0.54, 0, 0, 0), *thing("cart")]
    p += [*file_box(0.36, 0.24, 0.3, 0.16, 0.33, 0, 4, tone="brown"), *standing_book(0.03, 0.22, 0.2, 0.42, 0.33, 0.02, "red", "plain"), *standing_book(0.035, 0.23, 0.2, 0.455, 0.33, 0.02, "green", "bands")] # Old reports
    return prop(p, merge=True)


def screen():
    p = [b(3.44, 0.12, 0.12, 0, 3.18, 0.08, SAND, r=0.03), b(3.3, 2.38, 0.006, 0, 0.82, 0.09, "#dedbd0 r0.95"), b(3.32, 0.03, 0.03, 0, 0.79, 0.09, SAND)]
    p += [b(0.05, 2.4, 0.008, k * 1.64, 0.81, 0.09, "#161616 r0.9") for k in (-1, 1)] + [b(3.32, 0.05, 0.008, 0, q, 0.0905, "#161616 r0.9") for q in (0.81, 3.15)] + [b(0.05, 0.18, 0.06, k * 1.6, 3.22, 0.03, STEEL) for k in (-1, 1)]
    return prop(p, script=S + "screen")


def map_board():
    p = [b(4.0, 0.05, 0.05, 0, 0.0, 0.025, WALNUT), b(4.0, 0.05, 0.05, 0, 2.0, 0.025, WALNUT), b(0.05, 2.0, 0.05, -1.975, 0.025, 0.025, WALNUT), b(0.05, 2.0, 0.05, 1.975, 0.025, 0.025, WALNUT), b(3.94, 1.98, 0.02, 0, 0.04, 0.012, "#a88b5e r0.95"),
         b(0.5, 0.025, 0.09, 1.2, -0.06, 0.05, WALNUT)]
    return prop(p, script=S + "map")


def lectern(): return prop([hit(0.64, 1.1, 0.46, 0, 0, 0), *thing("lectern")], script=S + "lectern", merge=True)


def side_table(): return [hit(0.44, 0.75, 0.34, 0, 0, 0), *thing("side_table")]


def film_rack(): return prop([hit(0.92, 1.39, 0.4, 0, 0, 0), *thing("film_rack")], script=S + "film_rack", merge=True)


def flag_stand():
    p = [lathe([[0, 0], [0.16, 0], [0.16, 0.02], [0.05, 0.05], [0.03, 0.09], [0, 0.09]], 0, 0, 0, BRASS), cyl(0.024, 2.1, 0, 0.08, 0, WALNUT, sides=10), sph(0.05, 0.07, 0.05, 0, 2.17, 0, BRASS, sides=12), hit(0.2, 1.2, 0.2, 0, 0, 0)]
    return prop(p, script=S + "flag")


def desk():
    """The front is +Z. Its drawers are on the other side."""
    return prop([hit(1.7, 0.045, 0.86, 0, 0.72, 0), hit(1.6, 0.72, 0.5, 0, 0, 0.12), *thing("desk"), *thing("desk_things", 0, 0.7678)], script=S + "desk", merge=True)


def swivel():
    return prop([hit(0.5, 0.45, 0.46, 0, 0, 0), *seat("executive")], seats=[{"at": [0, 0.52, 0], "size": [0.6, 1.15, 0.6]}])


def wood_chair():
    return prop([hit(0.4, 0.45, 0.38, 0, 0, 0), *seat("office_oak")], seats=[{"at": [0, 0.5, 0.01], "size": [0.5, 0.95, 0.5]}])


def couch():
    p = [hit(1.76, 0.42, 0.76, 0, 0, 0), hit(1.76, 0.4, 0.16, 0, 0.42, -0.34), *seat("couch_brown")]
    # A gray blanket, folded square, and a pillow
    p += made("blanket", -0.5, 0.435, 0.06, 90, 1.1) + made("pillow", -0.5, 0.51, 0.04, 4, 0.92)
    return prop(p, seats=[{"at": [0.1, 0.44, 0.08], "size": [0.6, 0.95, 0.8]}, {"at": [0.58, 0.44, 0.08], "size": [0.4, 0.95, 0.8]}])


def liquor(): return prop([hit(1.1, 0.89, 0.43, 0, 0, -0.01), *thing("sideboard")], script=S + "liquor", merge=True)


def pedestal(): return prop([hit(0.68, 0.83, 0.42, 0, 0, 0), *thing("pedestal")], script=S + "model", merge=True)


def credenza():
    """A low cupboard behind the colonel's desk, with what nobody has filed."""
    p = [hit(1.5, 0.62, 0.42, 0, 0, 0), *thing("credenza"), *standing_book(0.32, 0.055, 0.23, -0.5, 0.627, 0, "red", "lying", 6), *standing_book(0.3, 0.05, 0.22, -0.5, 0.682, 0, "blue", "lying", -5), *file_box(0.38, 0.26, 0.29, 0.52, 0.627, -0.01, -4, "green")]
    p += office_furniture.shelf_of(-0.16, 0.2, 0.627, -0.02, 0.4, 5, 0.2, 0, ("book",))
    return prop(p, merge=True)


def briefing_credenza():
    p = [hit(1.5, 0.62, 0.42, 0, 0, 0), *thing("credenza"), *carton(0.42, 0.24, 0.32, -0.46, 0.627, 0, 5, seed=1), *standing_book(0.3, 0.05, 0.22, 0.0, 0.627, 0.02, "gray", "lying", 8), *standing_book(0.3, 0.05, 0.22, 0.01, 0.677, 0.02, "buff", "lying", -3), *file_box(0.36, 0.25, 0.29, 0.48, 0.627, 0, 3, "gray")]
    return prop(p, merge=True)


def cabinet(): return prop([hit(0.46, 1.36, 0.5, 0, 0, -0.03), *thing("cabinet")], script=S + "cabinet", merge=True)


def safe(): return prop([hit(0.62, 0.88, 0.5, 0, 0, -0.04), *thing("safe")], script=S + "safe", merge=True)


def coat_stand(): return prop([hit(0.26, 1.7, 0.26, 0, 0, 0), *thing("coat_stand")], script=S + "coat", merge=True)


def bench():
    p = [hit(1.48, 0.91, 0.56, 0, 0, 0), *thing("bench")]
    p += [lathe([[0, 0], [0.034, 0], [0.034, 0.004], [0.032, 0.006], [0.032, 0.124], [0.034, 0.126], [0.034, 0.13], [0.024, 0.146], [0.012, 0.15], [0.011, 0.165], [0, 0.166]], -0.62 + i * 0.085, 0.91, -0.18, c, 16) for i, c in enumerate(("#26201c r0.5", "#26201c r0.5", "#7a2a22 r0.5"))]
    p += [*stored("tool_box_green", 0.42, 0.2, 0.22, -0.4, 0.28, 0), *stored("crate_pine", 0.3, 0.16, 0.26, 0.1, 0.28, 0), *[b(0.36, 0.004, 0.12, 0.5, 0.282 + i * 0.005, 0.02 * i, "#a9a18a r0.7") for i in range(5)]] # A toolbox and used stencils
    return prop(p, script=S + "stencils", merge=True)


def rug(): return prop([b(2.5, 0.009, 1.9, 0, 0, 0, "lab_files_rug")])


PROPS = {
    **{kind: prop(moved(parts, *CENTERS[kind]), merge=True) for kind, parts in STILL},
    "lab_files_marks": prop([], script=S + "marks"),
    "lab_files_crate": prop([], script=S + "crate"),
    "lab_files_crowbar": prop([b(0.16, 0.05, 0.015, 0, 0, 0.0, SAND), b(0.02, 0.02, 0.06, -0.03, 0.01, 0.03, STEEL), b(0.02, 0.02, 0.06, 0.03, 0.01, 0.03, STEEL)], script=S + "crowbar"),
    "lab_files_gate": gate(), "lab_files_bench": bench(),
    "lab_files_stool": prop([lathe([[0, 0], [0.17, 0], [0.18, 0.015], [0.17, 0.05], [0, 0.058]], 0, 0.62, 0, OXBLOOD), hit(0.3, 0.6, 0.3, 0, 0, 0)] + [tube([[0.1 * x, 0.62, 0.1 * z], [0.17 * x, 0, 0.17 * z]], 0.012, STEEL, sides=6) for x in (-1, 1) for z in (-1, 1)] + [b(0.27, 0.012, 0.012, 0, 0.24, k * 0.14, STEEL) for k in (-1, 1)] + [b(0.012, 0.012, 0.27, k * 0.14, 0.24, 0, STEEL) for k in (-1, 1)], seats=[{"at": [0, 0.69, 0], "size": [0.4, 0.72, 0.4]}]),
    "lab_files_chair": folding_chair(), "lab_files_projector_table": projector_table(), "lab_files_projector": prop([], script=S + "projector"), "lab_files_slides": prop([], script=S + "slide_projector"),
    "lab_files_screen": screen(), "lab_files_map": map_board(), "lab_files_lectern": lectern(), "lab_files_film_rack": film_rack(), "lab_files_flag": flag_stand(),
    "lab_files_dimmer": prop([b(0.12, 0.18, 0.02, 0, -0.09, 0.01, IVORY, r=0.008)] + [cyl(0.009, 0.003, 0, y, 0.0205, STEEL, turn=[90, 0, 0], sides=10) for y in (-0.08, 0.078)], script=S + "dimmer"),
    "lab_files_counter": prop([b(1.0, 0.44, 0.04, 0, -0.22, 0.02, "#2b2a27 r0.6"), b(1.04, 0.48, 0.02, 0, -0.24, 0.01, WALNUT)], script=S + "counter"),
    "lab_files_water": prop([hit(0.64, 0.75, 0.39, 0, 0, 0), *thing("water_table")], script=S + "water", merge=True),
    "lab_files_table": prop(side_table(), merge=True), "lab_files_credenza": credenza(), "lab_files_credenza_load": briefing_credenza(),
    "lab_files_easel": prop([hit(1.16, 1.7, 0.08, 0, 0, 0), hit(0.05, 0.11, 0.52, -0.56, 0, 0), hit(0.05, 0.11, 0.52, 0.56, 0, 0), *thing("easel_board", fit=(0.8, 0.92, 0.9))], merge=True),
    "lab_files_desk": desk(), "lab_files_swivel": swivel(), "lab_files_wood_chair": wood_chair(), "lab_files_couch": couch(), "lab_files_liquor": liquor(), "lab_files_model": pedestal(), "lab_files_cabinet": cabinet(), "lab_files_safe": safe(),
    "lab_files_globe": prop([lathe([[0, 0], [0.2, 0], [0.2, 0.02], [0.07, 0.06], [0.03, 0.12], [0.025, 0.62], [0, 0.62]], 0, 0, 0, WALNUT), hit(0.36, 0.6, 0.36, 0, 0, 0)], script=S + "globe"),
    "lab_files_porch": prop([b(0.14, 0.24, 0.02, 0, -0.12, 0.01, "#1d1c1a r0.5")], script=S + "porch"),
    "lab_files_coat": coat_stand(), "lab_files_barometer": prop([b(0.15, 0.5, 0.02, 0, -0.25, 0.01, WALNUT, r=0.02), lathe([[0, 0], [0.105, 0], [0.11, 0.02], [0.095, 0.03], [0, 0.03]], 0, -0.03, 0.02, BRASS, turn=[90, 0, 0])], script=S + "barometer"),
    "lab_files_watch": prop([lathe([[0, 0], [0.075, 0], [0.075, 0.012], [0.06, 0.022], [0, 0.022]], 0, 0, 0, WALNUT)], script=S + "watch"),
    "lab_files_rug": rug(),
}

for kind in ("desk", "lectern", "model", "projector_table", "safe", "liquor", "film_rack", "gate", "bench", "coat", "credenza", "credenza_load", "easel", "water", "table", "cabinet", "rack_north", "rack_south"):
    PROPS["lab_files_" + kind]["lods"] = True


def opens(id, x, y, z, yaw, number, says, inside, size, note="", **k):
    return P(f"files_crate_{id}", "lab_files_crate", x, z, yaw, y=y, number=number, says=says, inside=inside, note=note, wide=size[0], tall=size[1], deep=size[2], **k)


def place():
    (R / "data/secret_lab").mkdir(exist_ok=True)
    (R / "data/secret_lab/files_marks.json").write_text(json.dumps({"marks": [[rn(v) for v in m] for m in MARKS]}) + "\n")
    shelf, small = LEVELS[1], (0.86, 0.68, 0.64)
    north, south = N + 0.02 + 0.84 - 0.36, SO - 0.02 - 0.84 + 0.36
    mid = lambda q: (q[0] + q[1]) / 2
    n, so = [mid(q) for q in NORTH_KEEP], [mid(q) for q in SOUTH_KEEP]
    props = [P(f"files_{kind.removeprefix('lab_files_')}", kind, *CENTERS[kind]) for kind, _ in STILL] + [
        P("files_marks", "lab_files_marks", -14.7, 12.1),
        opens("weather", n[0], shelf, north, 0, "51-012", "MODEL, WEATHER", "weather", small, "KEEP LEVEL"),
        opens("stores", n[1], shelf, north, 0, "53-310", "CANTEEN STORES", "stores", small, "KEEP DRY"),
        opens("compasses", n[2], shelf, north, 0, "50-230", "COMPASSES (20)", "compasses", small, "MAGNETIC"),
        opens("bulb", n[3], shelf, north, 0, "47-019", "LAMP, ELECTRIC", "bulb", small, "FRAGILE"),
        opens("nested", n[4], shelf, north, 0, "47-001", "CRATES, SAMPLE", "nested", small, "5 SIZES"),
        opens("empty", n[5], shelf, north, 0, "48-017", "EMPTY", "empty", small, "RETAIN FOR WEIGHING"),
        opens("window", so[0], shelf, south, 180, "54-066", "WINDOW, SASH", "window", (0.96, 0.9, 0.6), "GLASS"),
        opens("tune", so[1], shelf, south, 180, "47-088", "TONE, MUSIC BOX", "tune", small, "KEEP DRY"),
        opens("saucer", so[2], shelf, south, 180, "52-009", "TOY, TIN", "saucer", small, "BRISTOW, OHIO"),
        opens("rations", so[3], shelf, south, 180, "55-140", "CANNED FOOD", "rations", small, "CANTEEN"),
        opens("comparison", so[4], shelf, south, 180, "56-002", "COMPARISON SET", "comparison", (1.34, 0.8, 0.64), "BALLOON, GAS, LAMP"),
        opens("dummy", so[5], shelf, south, 180, "57-551", "DUMMY, TAILOR'S", "dummy", (0.96, 0.92, 0.62), "SIZE 40"),
        opens("list", so[6], shelf, south, 180, "62-199", "FORMS, INVENTORY", "list", (0.86, 0.6, 0.6), "KEEP DRY"),
        opens("float", -16.48, EGG[1], EGG[2], 180, "49-104", "FLOAT, GLASS", "float", (0.92, 0.72, 0.58), "PELL HARBOR, MAINE"),
        opens("chair", -13.95, 0, 12.25, 90, "58-040", "CHAIR, 1 OF 40", "chair", (1.3, 1.62, 1.16), "THIS SIDE UP", angle=92),
        opens("casts", -10.75, 0.12, 14.32, 180, "48-031", "CASTS, PLASTER", "casts", (0.86, 0.56, 0.76), "THIS SIDE UP", lid=True),
        P("files_crowbar_door", "lab_files_crowbar", -10.95, N, 0, y=1.42), P("files_crowbar_gate", "lab_files_crowbar", W, 12.0, 90, y=1.42),
        P("files_gate", "lab_files_gate", W, 10.96, 90), P("files_bench", "lab_files_bench", -9.92, 10.45, -90), P("files_stool", "lab_files_stool", -10.6, 10.75, 90),
        P("files_inventory", "document", -9.92, 11.03, -90, y=0.912, text="lab_files/inventory"),
        # The briefing room
        P("files_screen", "lab_files_screen", -5.5, 7.4), P("files_table", "lab_files_projector_table", -5.5, 13.35),
        P("files_projector", "lab_files_projector", -5.82, 13.35, 180, y=0.89), P("files_slides", "lab_files_slides", -5.08, 13.35, 180, y=0.89),
*[P(f"files_chair_{i + 1}", "lab_files_chair", x, 10.15 + r * 0.95, 180 + (r * 5 + i * 3) % 7 - 3) for i, (r, x) in enumerate([(r, x) for r in range(3) for x in (-6.85, -6.25, -4.75, -4.15)] + [(0, -3.55), (1, -3.55), (2, -3.55), (1, -7.45), (2, -7.45)])],
        P("files_lounge", "lounge_chair", -8.8, 10.15, 145), P("files_easel", "lab_files_easel", -3.12, 7.8, -4), P("files_briefing_credenza", "lab_files_credenza_load", -1.83, 11.0, -90), P("files_cupboard", "lab_front_cupboard", -9.4, 14.3, 90),
        P("files_map", "lab_files_map", -3.75, SO, 180, y=0.72), P("files_film_rack", "lab_files_film_rack", -7.7, 14.62, 180),
        P("files_lectern", "lab_files_lectern", -8.3, 8.6, 25), P("files_flag", "lab_files_flag", -8.95, 7.85, 0), P("files_dimmer", "lab_files_dimmer", -1.6, 9.65, -90, y=1.35), P("files_counter", "lab_files_counter", -9.4, 9.9, 90, y=2.0),
        P("files_water", "lab_files_water", -1.9, 13.2, -90), P("files_signin", "lab_files_table", -9.12, 11.15, 90), P("files_attendance", "document", -9.12, 11.15, 80, y=0.752, text="lab_files/attendance"),
        # The colonel's office
        P("files_rug", "lab_files_rug", 6.75, 10.65), P("files_desk", "lab_files_desk", 6.5, 12.2, 180), P("files_swivel", "lab_files_swivel", 6.5, 13.12, 176), P("files_visitor_chair", "lab_files_wood_chair", 7.0, 11.1, 8), P("files_visitor_chair_b", "lab_files_wood_chair", 6.15, 11.05, -6), P("files_credenza", "lab_files_credenza", 6.6, 14.62, 180),
        P("files_couch", "lab_files_couch", 5.1, 10.95, 90), P("files_liquor", "lab_files_liquor", 8.66, 9.35, -90), P("files_model", "lab_files_model", 8.66, 10.7, -90),
        P("files_cabinet_left", "lab_files_cabinet", 8.6, 11.95, -90, which="left"), P("files_cabinet_right", "lab_files_cabinet", 8.6, 12.44, -90, which="right"), P("files_safe", "lab_files_safe", 8.5, 14.5, 180), P("files_globe", "lab_files_globe", 5.0, 14.4, 160),
        P("files_office_flag", "lab_files_flag", 7.75, 14.62, 180), P("files_porch", "lab_files_porch", 4.6, 9.55, 90, y=1.95), P("files_coat", "lab_files_coat", 8.5, 7.8, -50), P("files_barometer", "lab_files_barometer", 8.9, 8.35, -90, y=1.6),
        P("files_watch", "lab_files_watch", 8.62, 11.95, -90, y=1.36), P("files_watch_card", "document", 8.55, 12.45, -80, y=1.362, text="lab_files/watch_card"),
        P("files_label", "document", -5.45, 13.2, 0, y=0.892, text="lab_files/film_label"),
        P("files_roster", "document", 4.6, 11.15, 90, y=1.62, text="lab_files/roster", standing=True, fixed=True),
    ]
    lights = [Lt("files_aisle_north", -16.5, 10.95, H - 0.02, (1.25, 0.2), 0.45, 5, TUBE), Lt("files_aisle_south", -15.5, 13.45, H - 0.02, (1.25, 0.2), 0.45, 5, TUBE), desk_glow("files_desk_light", 5.95, 12.3, 1.25, 0.5, 2.6), desk_glow("files_porch_light", 4.95, 9.55, 1.9, 0.45, 2.4)]
    return {"props": props, "lights": lights}


VIEWS = [{"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k} for name, x, y, z, yaw, pitch, k in (
    ("aisle", -12.3, 1.67, 10.75, 88, -4, {}), ("south_aisle", -11.2, 1.67, 13.4, 95, -4, {}), ("far_corner", -19.4, 1.67, 12.9, 290, -4, {}), ("chair", -11.0, 1.67, 12.3, 95, -10, {}), ("bench", -11.6, 1.67, 10.7, 270, -14, {}),
    ("screen", -5.5, 1.67, 12.6, 0, 2, {}), ("briefing", -2.0, 1.67, 14.3, 48, -6, {}), ("projectors", -4.6, 1.6, 14.4, 40, -22, {}), ("map", -3.75, 1.75, 12.9, 180, 0, {}), ("lectern", -6.6, 1.67, 10.0, 48, -8, {}),
    ("desk", 6.75, 1.67, 9.3, 180, -10, {}), ("behind_desk", 7.4, 1.67, 14.3, 25, -14, {}), ("office_east", 5.6, 1.67, 11.2, 300, -10, {}), ("safe", 7.9, 1.5, 13.4, 215, -20, {}), ("office_west", 8.3, 1.67, 13.3, 60, -8, {}))]
