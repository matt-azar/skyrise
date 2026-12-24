#!/usr/bin/env python3
"""Lays out Harrow Pond Elementary on levels 42 and 43: props, rooms and lights.

  tools/floors/school.py && scripts/generate --floor=school

Pictures, sounds and wall textures come from tools/school/ and tools/audio/school.py.
Edit this file and not data/floors/school.json or data/props/school.json.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from floor_kit import *

TEAL, OCHRE, STEEL, CHROME = "#24594a r0.5", "#c8923a r0.42", "#8d9490 r0.45 m0.5", "#c9ccca r0.22 m0.9"
SLATE, CREAM, BLACK, OAK = "#24463a r0.92", "#e6dfc8 r0.7", "#1d1e1d r0.5", "#a9763f r0.45"
HALL, ROOM, VINYL, SQUARES = "school_wall", "school_wall_room", "school_floor", "school_floor_room"
SUN = "#ffbf73"
TUBE = "#f3f6e2"
Q = [90, 0, 0]


# --- Props

def lockers():
    f = [s(2.4, 0.12, 0.34, 0, 0, -0.01, "#26302c r0.6"), s(2.4, 0.05, 0.37, 0, 1.9, 0, TEAL), b(2.4, 1.78, 0.012, 0, 0.12, -0.184, "#1b433a r0.6"),
         b(2.4, 0.012, 0.34, 0, 1.46, -0.01, "#1f4b40 r0.6"), hit(2.4, 1.8, 0.34, 0, 0.1, -0.01), b(2.4, 0.1, 0.02, 0, 1.81, 0.18, TEAL), b(2.4, 0.03, 0.02, 0, 0.105, 0.172, TEAL)]
    for i in range(7):
        x = -1.2 + i * 0.4
        x = max(-1.195, min(1.195, x))
        f.append(b(0.012, 1.78, 0.36, x, 0.12, 0, "#1f4b40 r0.6"))
        f.append(b(0.02 if 0 < i < 6 else 0.012, 1.78, 0.012, x, 0.12, 0.178, TEAL))
    return prop(f, script="school/lockers", merge=True)


def window(w, h, bars=2, rows=2):
    f = [b(w, h, 0.01, 0, 0, 0.01, "school_daylight"), s(w + 0.24, 0.05, 0.2, 0, -0.1, 0.1, CREAM)]
    for x in (-1, 1): f.append(b(0.08, h + 0.12, 0.09, x * (w / 2 + 0.02), -0.05, 0.045, CREAM))
    for y in (-0.05, h - 0.02): f.append(b(w + 0.12, 0.08, 0.09, 0, y, 0.045, CREAM))
    for i in range(1, bars): f.append(b(0.04, h, 0.06, -w / 2 + w * i / bars, 0, 0.03, CREAM))
    for i in range(1, rows): f.append(b(w, 0.04, 0.06, 0, h * i / rows, 0.03, CREAM))
    return prop(f, merge=True)


def board(w=3.6):
    f = [b(w, 1.2, 0.02, 0, 0.95, 0.02, SLATE), s(w + 0.1, 0.02, 0.1, 0, 0.9, 0.07, OAK), b(w + 0.1, 0.035, 0.012, 0, 0.9, 0.118, OAK)]
    f += [b(w + 0.12, 0.06, 0.035, 0, y, 0.02, OAK) for y in (0.89, 2.15)] + [b(0.06, 1.3, 0.035, x * (w / 2 + 0.03), 0.9, 0.02, OAK) for x in (-1, 1)]
    f += [cyl(0.011, 0.075, w / 2 - 0.3 + i * 0.09, 0.915, 0.075, m, turn=[0, 0, 90]) for i, m in enumerate(("#f1efe4 r0.9", "#efd76a r0.9", "#e79a9a r0.9"))]
    return prop(f, script="school/board", merge=True)


def case(w, levels, h, deep=0.36, back=True):
    f = [s(0.03, h, deep, x * (w / 2 + 0.015), 0, 0, "maple") for x in (-1, 1)] + [s(w, 0.03, deep, 0, h - 0.03, 0, "maple"), b(w, 0.08, deep - 0.04, 0, 0, 0, "maple")]
    f += [b(w, 0.022, deep - 0.02, 0, y - 0.022, 0, "maple") for y in levels]
    f += [s(w, h - 0.05, 0.02, 0, 0.03, -deep / 2 + 0.01, "maple"), hit(w, h, deep - 0.06, 0, 0, -0.03)]
    return prop(f, script="school/shelves", merge=True)


def fountain(top):
    """`top` is the height of the rim."""
    return prop([s(0.42, 0.34, 0.3, 0, top - 0.36, 0.16, "#e9ebe6 r0.2"), s(0.46, 0.05, 0.38, 0, top - 0.05, 0.19, CHROME, r=0.012),
                 cyl(0.27, 0.012, 0.0, top - 0.008, 0.2, "#6d7371 r0.25 m0.9"), cyl(0.03, 0.05, -0.12, top, 0.2, CHROME), b(0.1, top - 0.36, 0.1, 0, 0, 0.08, STEEL),
                 b(0.5, top + 0.5, 0.006, 0, 0, 0.004, "#dfe3dd r0.25")], script="school/fountain", merge=True)


def cart(h=0.75, w=0.62, d=0.5):
    f = [s(w, 0.025, d, 0, h - 0.025, 0, STEEL, r=0.008), b(w, 0.025, d, 0, 0.25, 0, STEEL, r=0.008), hit(w, h, d, 0, 0, 0)]
    for x in (-1, 1):
        for z in (-1, 1):
            f += [b(0.022, h - 0.06, 0.022, x * (w / 2 - 0.02), 0.06, z * (d / 2 - 0.02), CHROME), cyl(0.06, 0.025, x * (w / 2 - 0.02), 0.03, z * (d / 2 - 0.02), BLACK, turn=[0, 0, 90])]
    return prop(f, merge=True)


def table(w, d, h, top="maple", edge=None, legs=CHROME):
    f = [s(w, 0.035, d, 0, h - 0.035, 0, top, r=0.01)]
    if edge: f.append(b(w + 0.006, 0.014, d + 0.006, 0, h - 0.025, 0, edge))
    for x in (-1, 1):
        for z in (-1, 1): f.append(b(0.04, h - 0.03, 0.04, x * (w / 2 - 0.08), 0, z * (d / 2 - 0.08), legs))
        f.append(b(0.03, 0.04, d - 0.2, x * (w / 2 - 0.08), 0.12, 0, legs))
    return prop(f, merge=True)


def desk():
    return prop([s(1.5, 0.035, 0.75, 0, 0.725, 0, "maple", r=0.01), b(1.4, 0.5, 0.02, 0, 0.2, -0.3, STEEL)] +
                [s(0.03, 0.725, 0.66, x * 0.68, 0, 0, STEEL) for x in (-1, 1)], merge=True)


def cot():
    f = [s(0.7, 0.1, 1.85, 0, 0.32, 0, "#a9b9b4 r0.8", r=0.04), b(0.72, 0.03, 1.1, 0, 0.415, 0.3, "#c5d3cd r1", r=0.012), b(0.5, 0.09, 0.32, 0, 0.41, -0.72, "#f0eee6 r1", r=0.04), b(0.66, 0.006, 1.8, 0, 0.42, 0, "#f3f1ea r1")]
    for x in (-1, 1):
        f.append(b(0.03, 0.03, 1.9, x * 0.35, 0.33, 0, CHROME))
        for z in (-1, 1): f.append(b(0.03, 0.33, 0.03, x * 0.33, 0, z * 0.85, CHROME))
    return prop(f, script="school/cot", merge=True)


def trophy_case():
    f = [s(2.4, 0.42, 0.46, 0, 0, 0, "maple"), s(2.4, 0.1, 0.46, 0, 2.0, 0, "maple"), b(2.3, 1.6, 0.02, 0, 0.42, -0.21, "#3a5a4e r0.95"), hit(2.4, 1.7, 0.3, 0, 0.4, -0.05)]
    f += [b(0.05, 1.6, 0.46, x * 1.175, 0.42, 0, "maple") for x in (-1, 1)]
    f += [b(2.28, 0.012, 0.36, 0, y - 0.012, 0.0, "#cfe0dc r0.05 a0.35") for y in (0.97, 1.44)]
    f += [b(2.28, 0.03, 0.4, 0, 0.47, 0, "maple"), b(2.3, 1.56, 0.006, 0, 0.43, 0.215, "#d5e6e0 r0.04 a0.08"), b(0.02, 1.56, 0.02, 0, 0.43, 0.22, CHROME)]
    return prop(f, script="school/trophies", merge=True)


def cooler():
    """A chest with a real hollow, so the cartons sit inside."""
    f = [s(1.2, 0.6, 0.66, 0, 0.04, 0, "#e9ebe6 r0.3"), b(1.14, 0.04, 0.6, 0, 0, 0, BLACK), b(1.2, 0.18, 0.006, 0, 0.4, 0.332, "#3a6f9c r0.4")]
    f += [s(1.2, 0.27, 0.05, 0, 0.64, z * 0.305, "#e9ebe6 r0.3") for z in (-1, 1)] + [s(0.05, 0.27, 0.56, x * 0.575, 0.64, 0, "#e9ebe6 r0.3") for x in (-1, 1)]
    f += [b(1.1, 0.01, 0.56, 0, 0.7, 0, "#aeb8ba r0.3 m0.6"), b(1.18, 0.012, 0.04, 0, 0.9, 0.3, STEEL), b(1.18, 0.012, 0.04, 0, 0.9, -0.3, STEEL)]
    return prop(f, script="school/milk", merge=True)


def overhead():
    f = [s(0.36, 0.2, 0.36, 0, 0, 0, "#6f7a78 r0.5", r=0.015), b(0.31, 0.012, 0.31, 0, 0.2, 0, BLACK), b(0.28, 0.05, 0.28, 0, 0.205, 0, "#e8e6da r0.3"),
         b(0.03, 0.62, 0.03, 0.17, 0.1, -0.17, CHROME), b(0.24, 0.035, 0.05, 0.08, 0.66, -0.12, "#6f7a78 r0.5"), b(0.13, 0.09, 0.14, 0, 0.62, 0, "#6f7a78 r0.5", r=0.01), b(0.12, 0.01, 0.13, 0, 0.75, -0.02, "#dfe6e8 r0.02 m1", turn=[40, 0, 0]),
         cyl(0.05, 0.04, 0, 0.58, 0, BLACK)]
    return prop(f, script="school/overhead", merge=True)


def filmstrip():
    f = [s(0.34, 0.05, 0.36, -0.27, 0, 0.0, "#7a4a34 r0.6", r=0.01), b(0.34, 0.04, 0.36, -0.27, 0.05, 0, "#d9ccab r0.6"),
         s(0.18, 0.15, 0.3, 0.19, 0.04, 0.02, "#5d6b68 r0.45", r=0.02), b(0.16, 0.05, 0.26, 0.19, 0, 0.02, BLACK), cyl(0.06, 0.12, 0.19, 0.09, -0.18, CHROME, turn=Q), cyl(0.05, 0.02, 0.19, 0.14, -0.245, "#fff1cf r0.1 g1", turn=Q),
         cyl(0.07, 0.05, 0.19, 0.19, -0.02, STEEL), b(0.02, 0.16, 0.02, 0.24, 0.18, 0.08, STEEL), cyl(0.09, 0.03, 0.19, 0.29, 0.06, "#2a2b2c r0.5", turn=[0, 0, 90])]
    return prop(f, script="school/filmstrip", merge=True)


def habitat():
    f = [b(0.7, 0.02, 0.4, 0, 0, 0, BLACK), b(0.68, 0.05, 0.38, 0, 0.012, 0, "#c9a56a r1"), hit(0.7, 0.42, 0.4, 0, 0, 0), b(0.7, 0.02, 0.4, 0, 0.4, 0, "#5d6460 r0.7 a0.6"), cyl(0.09, 0.02, -0.2, 0.05, 0.1, "#b23a2c r0.4"),
         b(0.16, 0.09, 0.14, -0.22, 0.05, -0.1, "#a9763f r0.8"), b(0.05, 0.06, 0.01, -0.22, 0.05, -0.028, "#120d08 r1"), b(0.012, 0.14, 0.012, 0.17, 0.05, -0.05, STEEL)]
    f += [b(0.69, 0.38, 0.004, 0, 0.02, z * 0.197, "#d5e6e0 r0.04 a0.1") for z in (-1, 1)] + [b(0.004, 0.38, 0.39, x * 0.347, 0.02, 0, "#d5e6e0 r0.04 a0.1") for x in (-1, 1)]
    f += [b(0.012, 0.4, 0.012, x * 0.345, 0.01, z * 0.195, BLACK) for x in (-1, 1) for z in (-1, 1)]
    return prop(f, script="school/habitat", merge=True)


def easel():
    f = [b(0.76, 0.98, 0.015, 0, 0.72, 0, "#c9975a r0.6"), b(0.8, 0.02, 0.12, 0, 0.7, 0.1, "maple")]
    f += [b(0.035, 1.8, 0.03, x * 0.36, 0, -0.03, "maple") for x in (-1, 1)] + [b(0.035, 1.72, 0.03, 0, 0, -0.24, "maple", turn=[14, 0, 0]), hit(0.7, 1.6, 0.3, 0, 0, -0.16)]
    f += [cyl(0.055, 0.07, -0.3 + i * 0.12, 0.72, 0.11, "#e9ebe6 r0.3") for i in range(6)] + [cyl(0.048, 0.004, -0.3 + i * 0.12, 0.788, 0.11, m + " r0.3") for i, m in enumerate(("#b8332a", "#e3b02e", "#2f5f9c", "#3f7f4a", "#26231f", "#f6f1e2"))]
    return prop(f, merge=True)


def ditto():
    f = [s(0.34, 0.06, 0.4, 0, 0, 0, "#5d6b68 r0.4", r=0.015), b(0.05, 0.26, 0.03, 0, 0.04, -0.15, "#5d6b68 r0.4"), b(0.05, 0.26, 0.03, 0, 0.04, 0.145, "#5d6b68 r0.4"),
         b(0.28, 0.012, 0.3, 0.33, 0.028, 0, STEEL), b(0.012, 0.05, 0.3, 0.47, 0.028, 0, STEEL), b(0.26, 0.012, 0.28, -0.3, 0.13, 0, STEEL, turn=[0, 0, -20]), b(0.21, 0.02, 0.26, -0.3, 0.145, 0, "#f4f1ea r0.9", turn=[0, 0, -20]),
         b(0.08, 0.05, 0.26, -0.03, 0.05, 0, BLACK)]
    return prop(f, script="school/ditto", merge=True)


def stool():
    f = [s(0.34, 0.035, 0.34, 0, 0.565, 0, "maple", r=0.012)]
    for x in (-1, 1):
        for z in (-1, 1): f.append(b(0.025, 0.57, 0.025, x * 0.13, 0, z * 0.13, STEEL))
        f.append(b(0.02, 0.02, 0.26, x * 0.13, 0.2, 0, STEEL))
    return prop(f, merge=True, seats=[{"at": [0, 0.6, 0], "size": [0.42, 0.75, 0.42]}])


def risers():
    f, seats = [], []
    for i in range(3):
        f.append(s(6.4, 0.38 + 0.32 * i, 0.8, 0, 0, -0.8 * i, "maple"))
        f.append(b(6.4, 0.03, 0.02, 0, 0.35 + 0.32 * i, 0.4 - 0.8 * i, TEAL))
        for k in range(8): seats.append({"at": [-2.8 + k * 0.8, 0.38 + 0.32 * i, -0.8 * i + 0.1], "size": [0.76, 0.5 + 0.32 * i, 0.6]})
    return prop(f, merge=True, seats=seats)


def volcano():
    pts = [[0.24, 0], [0.225, 0.02], [0.13, 0.14], [0.07, 0.27], [0.055, 0.33], [0.035, 0.33], [0.03, 0.3], [0, 0.3]]
    return prop([s(0.6, 0.02, 0.6, 0, 0, 0, "#7d9a5a r1"), lathe(pts, 0, 0.015, 0, "#6b4a32 r1", sides=11), lathe([[0.072, 0.262], [0.058, 0.333], [0.05, 0.335], [0.05, 0.26]], 0, 0.015, 0, "#a3352a r0.9", sides=11), hit(0.4, 0.3, 0.4, 0, 0, 0)] +
                [sph(0.07, 0.06, 0.07, x, 0.02, z, "#4f7a3f r1", sides=8) for x, z in ((0.23, 0.2), (-0.24, 0.12), (0.18, -0.24))] +
                [cyl(0.055, 0.12, -0.42, 0, 0.1, "#dfe9e4 r0.1 a0.5"), cyl(0.03, 0.02, -0.42, 0.12, 0.1, "#b23a2c r0.5"), b(0.09, 0.12, 0.05, -0.42, 0, -0.06, "#d8733a r0.7")], script="school/volcano", merge=True)


greenhouse = json.loads((R / "data/props").joinpath(next(p.name for p in (R / "data/props").glob("*.json") if '"greenhouse_microscope"' in p.read_text())).read_text())["props"]["greenhouse_microscope"]
scope = [{**m, "at": [0, 0, 0]} for m in greenhouse["models"]]

PROPS = {
    "school_lockers": lockers(),
    "school_window": window(1.7, 1.35),
    "school_window_tall": window(2.0, 1.7, 3, 2),
    "school_window_end": window(2.4, 1.9, 4, 3),
    "school_board": board(),
    "school_shelves": case(1.6, [0.1, 0.45, 0.8], 1.18),
    "school_shelves_tall": case(1.6, [0.1, 0.45, 0.8, 1.15, 1.5], 1.9),
    "school_fountain": fountain(0.86),
    "school_fountain_low": fountain(0.62),
    "school_cart": cart(),
    "school_table": table(1.6, 0.8, 0.72, "#d9d3bd r0.4", "#7f4a2a r0.5"),
    "school_table_low": table(1.3, 0.8, 0.56, "maple", TEAL),
    "school_table_lab": table(2.4, 0.8, 0.88, "#1f2222 r0.35", None, "maple"),
    "school_desk": desk(),
    "school_counter": prop([s(3.0, 0.9, 0.5, 0, 0, 0, "maple"), s(3.1, 0.04, 0.6, 0, 0.9, 0, CREAM, r=0.01), b(3.0, 0.1, 0.02, 0, 0, 0.255, BLACK)], merge=True),
    "school_cot": cot(),
    "school_trophies": trophy_case(),
    "school_milk": cooler(),
    "school_overhead": overhead(),
    "school_screen": prop([b(2.1, 1.9, 0.01, 0, 0, 0.012, "#efeee6 r0.9"), cyl(0.07, 2.2, 0, 0.88, 0.03, STEEL, turn=[0, 0, 90]), b(2.1, 0.03, 0.03, 0, -0.03, 0.015, BLACK)], merge=True),
    "school_filmstrip": filmstrip(),
    "school_habitat": habitat(),
    "school_easel": easel(),
    "school_paint": prop(script="school/board"),
    "school_ditto": ditto(),
    "school_stool": stool(),
    "school_risers": risers(),
    "school_volcano": volcano(),
    "school_microscope": prop([hit(0.2, 0.38, 0.24, 0, 0, 0)], models=scope, script="school/microscope"),
    "school_piano": prop(scene="res://game/music/upright_piano.tscn"),
    "school_clock": prop([cyl(0.35, 0.045, 0, -0.0225, 0.0225, BLACK, turn=Q)], script="school/clock"),
    "school_master": prop([b(0.92, 1.34, 0.12, 0, 0.8, 0.06, "maple", r=0.012), b(0.8, 0.36, 0.006, 0, 0.94, 0.12, "#1d2a25 r0.4"), b(0.96, 0.05, 0.15, 0, 2.12, 0.07, "maple"), cyl(0.5, 0.01, 0, 1.615, 0.119, "#b08a3c r0.3 m1", turn=Q)], script="school/school", merge=True),
    "school_bell": prop([cyl(0.17, 0.05, 0, 0.135, 0.045, CHROME, turn=Q), b(0.1, 0.1, 0.04, 0, 0.0, 0.02, STEEL), b(0.3, 0.24, 0.09, 0, -0.27, 0.045, "maple")] + [b(0.24, 0.012, 0.004, 0, -0.24 + i * 0.026, 0.091, BLACK) for i in range(7)], script="school/bell", merge=True),
    "school_door": prop(script="school/door"),
    "school_desks": prop(script="school/desks"),
    "school_papers": prop(script="school/papers"),
    "school_map": prop([b(1.9, 0.09, 0.09, 0, -0.045, 0.045, STEEL, r=0.02)], script="school/wall_map"),
    "school_globe": prop([cyl(0.2, 0.02, 0, 0, 0, "maple"), cyl(0.03, 0.09, 0, 0.02, 0, "#b08a3c r0.3 m1"), tube([[0.0, 0.09, 0], [0.1, 0.12, 0], [0.175, 0.2, 0], [0.185, 0.29, 0], [0.14, 0.39, 0], [0.075, 0.44, 0]], 0.006, "#b08a3c r0.3 m1")], script="school/globe"),
    "school_roll_book": prop([b(0.24, 0.01, 0.32, 0, 0, 0, "#3a5a4e r0.7")], script="school/roll_book"),
    "school_xylophone": prop([b(0.03, 0.045, 0.5, 0, 0, 0.08, "maple", turn=[0, 82, 0]), b(0.03, 0.045, 0.5, 0, 0, -0.08, "maple", turn=[0, 98, 0])], script="school/xylophone"),
    "school_metronome": prop([prism([[-0.06, 0], [0.06, 0], [0.028, 0.23], [-0.028, 0.23]], 0.09, 0, 0, 0, "#5b3420 r0.35")], script="school/metronome"),
    "school_triangle": prop(script="school/triangle"),
    "school_recorders": prop([lathe([[0.075, 0], [0.09, 0.19], [0.084, 0.19], [0.07, 0.01], [0, 0.01]], 0, 0, 0, "#3a6f9c r0.4")], script="school/recorders"),
    "school_picture_book": prop(script="school/picture_book"),
    "school_checkout": prop(script="school/checkout"),
    "school_pa": prop([cyl(0.15, 0.03, 0, 0, 0, STEEL), b(0.06, 0.03, 0.03, 0.06, 0.025, 0.05, BLACK), tube([[0, 0.02, 0], [0, 0.16, 0], [0, 0.24, 0.02], [0, 0.29, 0.06]], 0.007, CHROME), sph(0.06, 0.06, 0.075, 0, 0.27, 0.075, "#3a3d3c r0.6")], script="school/pa"),
    "school_height": prop(script="school/height_chart"),
    "school_lost_found": prop([s(0.6, 0.3, 0.02, 0, 0, z * 0.2, "#b88c52 r0.9") for z in (-1, 1)] + [s(0.02, 0.3, 0.42, x * 0.3, 0, 0, "#b88c52 r0.9") for x in (-1, 1)] + [b(0.6, 0.02, 0.4, 0, 0, 0, "#b88c52 r0.9"), b(0.58, 0.16, 0.38, 0, 0.14, 0, "#4a3f4a r1")], script="school/lost_found", merge=True),
    "school_hall_pass": prop(script="school/hall_pass"),
    "school_planes": prop(script="school/planes"),
    "school_hopscotch": prop(script="school/hopscotch"),
    "school_polisher": prop([hit(0.5, 0.42, 0.5, 0, 0, 0.12), hit(0.34, 0.75, 0.5, 0, 0.3, -0.35)], script="school/polisher"),
    "school_folding_table": prop(script="school/folding_table"),
    "school_erasers": prop(script="school/erasers"),
    "school_long_hall": prop(script="school/long_hall"),
    "school_tone": prop(script="school/tone"),
    "school_exit": prop(script="school/exit"),
    "school_tube_off": prop([b(1.2, 0.03, 0.3, 0, -0.03, 0, "#a9ada3 r0.45")]),
    "school_radiator": prop([s(2.2, 0.62, 0.26, 0, 0.04, 0.13, "#cfd1c4 r0.55", r=0.01), b(2.1, 0.04, 0.2, 0, 0, 0.12, BLACK)] + [b(1.9, 0.012, 0.004, 0, 0.12 + i * 0.03, 0.262, "#6f7570 r0.8") for i in range(5)] + [b(1.9, 0.004, 0.012, 0, 0.66, 0.07 + i * 0.03, "#6f7570 r0.8") for i in range(5)], merge=True),
    "school_rug": prop([cyl(3.0, 0.012, 0, 0, 0, "#3f7f78 r1"), cyl(2.3, 0.013, 0, 0, 0, "#c79a3a r1"), cyl(1.5, 0.014, 0, 0, 0, "#a8452f r1"), cyl(0.7, 0.015, 0, 0, 0, "#e6dfc8 r1")]),
    "school_cushion": prop([b(0.42, 0.09, 0.42, 0, 0.01, 0, "#3a6f9c r1", r=0.04)], seats=[{"at": [0, 0.1, 0], "size": [0.45, 0.3, 0.45]}]),
    "school_music_stand": prop([cyl(0.3, 0.02, 0, 0, 0, BLACK), cyl(0.02, 1.0, 0, 0.02, 0, BLACK), b(0.44, 0.3, 0.012, 0, 0.98, 0.03, BLACK, turn=[-20, 0, 0]), b(0.44, 0.015, 0.06, 0, 0.98, 0.065, BLACK), hit(0.3, 1.2, 0.2, 0, 0, 0)], merge=True),
    "school_bench_wall": prop([s(1.8, 0.04, 0.36, 0, 0.4, 0, "maple", r=0.012)] + [s(0.04, 0.4, 0.32, x * 0.75, 0, 0, STEEL) for x in (-1, 1)], seats=[{"at": [x * 0.6, 0.44, 0], "size": [0.58, 0.5, 0.4]} for x in (-1, 0, 1)]),
}

PROPS["school_piano"].pop("boxes")
wprops("school", {k: v for k, v in PROPS.items() if k != "school_piano"})
kit = json.loads((R / "data/props/school.json").read_text())
kit["props"]["school_piano"] = PROPS["school_piano"]
(R / "data/props/school.json").write_text(json.dumps(kit, indent=1) + "\n")


# --- Layout

def way(id, at, w=1.06, h=2.2): return gap(id, at, w, h)


def D(id, number, x, z, yaw, **k): return P(id, "school_door", x, z, yaw, number=number, **k)


def doc(id, text, x, z, y, yaw=0, standing=False): return P(id, "document", x, z, yaw, y, text="school/" + text, **({"standing": True} if standing else {}))


def papers(id, pictures, x, z, yaw, y=1.5, **k): return P(id, "school_papers", x, z, yaw, y, pictures=pictures, **k)


def taped(id, picture, x, z, yaw, y=1.55, tall=0.4): return P(id, "school_papers", x, z, yaw, y, pictures=[picture], columns=1, tall=tall, cork=False)


rooms = [
    room("hall", [-20, 1.3, 20, 4.9], VINYL, "ceiling", 3.3),
    room("stairs", [-9, -4.6, -3.6, 1.3], VINYL, "ceiling", 3.75),
    room("cross_hall", [3.6, -15, 7.2, 1.3], VINYL, "ceiling", 3.3),
    room("library", [-20, -15, -9, 1.3], "school_carpet", "ceiling"),
    room("music_room", [-9, -15, 3.6, -4.6], "school_carpet", "ceiling"),
    room("office", [7.2, -6, 20, 1.3], SQUARES, "ceiling"),
    room("nurse", [7.2, -15, 13.6, -6], SQUARES, "ceiling"),
    room("principal", [13.6, -15, 20, -6], "school_carpet", "ceiling"),
    room("room_12", [-20, 4.9, -9.6, 15], SQUARES, "ceiling"),
    room("room_11", [-9.6, 4.9, 1, 15], SQUARES, "ceiling"),
    room("cafeteria", [1, 4.9, 20, 15], VINYL, "ceiling"),
] + on(1,
    room("upper_hall", [-20, 1.3, 20, 4.9], VINYL, "ceiling", 3.3),
    room("stair_head", [-9, -4.6, -3.6, 1.3], VINYL, "ceiling", 3.5),
    room("upper_cross", [3.6, -15, 7.2, 1.3], VINYL, "ceiling", 3.3),
    room("north_hall", [-13, -15, 3.6, -12.2], VINYL, "ceiling", 3.0),
    room("room_27", [-20, -15, -13, -8], SQUARES, "ceiling"),
    room("science", [-20, -8, -9, 1.3], SQUARES, "ceiling"),
    room("art_room", [7.2, -7.5, 20, 1.3], SQUARES, "ceiling"),
    room("lounge", [7.2, -15, 20, -7.5], "school_carpet", "ceiling"),
    room("room_21", [-20, 4.9, -7, 15], SQUARES, "ceiling"),
    room("room_22", [-7, 4.9, 7, 15], SQUARES, "ceiling"),
    room("room_23", [7, 4.9, 20, 15], SQUARES, "ceiling"),
)


def outside(p):
    t = {"thickness": 0.3}
    return [wall(p + "facade_north", [-20, -15], [20, -15], ROOM, **t), wall(p + "facade_south", [-20, 15], [20, 15], ROOM, **t),
            wall(p + "facade_west_a", [-20, -15], [-20, 1.3], ROOM, **t), wall(p + "facade_west_b", [-20, 1.3], [-20, 4.9], HALL, **t), wall(p + "facade_west_c", [-20, 4.9], [-20, 15], ROOM, **t),
            wall(p + "facade_east_a", [20, -15], [20, 1.3], ROOM, **t), wall(p + "facade_east_b", [20, 1.3], [20, 4.9], HALL, **t), wall(p + "facade_east_c", [20, 4.9], [20, 15], ROOM, **t)]


STAIR, LIFT, CROSS = gap("stair_way", 13.7, 5.0, 2.9), gap("elevator", 20, 1.2, 2.2), gap("cross_way", 25.4, 3.4, 2.9)
walls = outside("") + [
    wall("hall_north", [-20, 1.3], [20, 1.3], HALL, [way("library_way", 6), STAIR, LIFT, CROSS, way("office_way", 30), {"id": "reception", "kind": "gap", "at": 33.8, "width": 2.2, "height": 1.15, "sill": 1.0}]),
    wall("hall_south", [-20, 4.9], [20, 4.9], HALL, [way("room_12_way", 9.4), way("room_11_way", 11.4), way("cafeteria_way", 25.4, 2.06), way("cafeteria_side", 36)]),
    {**wall("stairs_west", [-9, -15], [-9, 1.3], HALL), "height": 4.0}, wall("core_west", [-3.6, -4.6], [-3.6, 1.3], HALL, height=4.0), wall("core_north", [-9, -4.6], [3.6, -4.6], HALL, height=4.0),
    wall("cross_west", [3.6, -15], [3.6, 1.3], HALL, [way("music_way", 5.5)]), wall("cross_east", [7.2, -15], [7.2, 1.3], HALL, [way("nurse_way", 3)]),
    wall("office_north", [7.2, -6], [20, -6], ROOM, [way("principal_way", 9.3)]), wall("nurse_east", [13.6, -15], [13.6, -6], ROOM),
    wall("rooms_wall", [-9.6, 4.9], [-9.6, 15], ROOM), wall("cafeteria_west", [1, 4.9], [1, 15], ROOM),
] + on(1, *outside("up_"),
    wall("up_hall_north", [-20, 1.3], [20, 1.3], HALL, [way("science_way", 6), {**STAIR, "id": "up_stair_way"}, {**LIFT, "id": "up_elevator"}, {**CROSS, "id": "up_cross_way"}, way("art_way", 31)]),
    wall("up_hall_south", [-20, 4.9], [20, 4.9], HALL, [way("room_21_way", 9), way("room_22_way", 20), way("room_23_way", 31)]),
    wall("up_stairs_west", [-9, -8], [-9, 1.3], HALL), wall("up_core_west", [-3.6, -4.6], [-3.6, 1.3], HALL), wall("up_core_north", [-9, -4.6], [3.6, -4.6], HALL),
    wall("up_cross_west", [3.6, -15], [3.6, 1.3], HALL, [gap("north_way", 1.4, 2.55, 2.9)]), wall("up_cross_east", [7.2, -15], [7.2, 1.3], HALL, [way("lounge_way", 5)]),
    wall("north_south", [-13, -12.2], [3.6, -12.2], HALL), wall("room_27_east", [-13, -15], [-13, -8], HALL, [way("room_27_way", 1.4)]), wall("science_north", [-20, -8], [-9, -8], ROOM),
    wall("lounge_south", [7.2, -7.5], [20, -7.5], ROOM), wall("room_21_east", [-7, 4.9], [-7, 15], ROOM), wall("room_22_east", [7, 4.9], [7, 15], ROOM),
)

N0 = [-18.6, -16.2, -11.9, -2.3, 2.2, 8.25, 16.2, 18.6]
S0 = [-18.6, -16.2, -13.8, -6.6, -4.2, 2.7, 8.0, 10.4, 12.8, 18.4]
N1 = [-18.6, -16.2, -11.9, -2.3, 2.2, 8.5, 13.4, 15.8, 18.2]
S1 = [-18.6, -16.2, -13.8, -8.6, -6.2, 3.6, 6.0, 8.4, 13.6, 16.0, 18.4]


def banks(name, xs, first, south):
    return [P(f"{name}_{i + 1}", "school_lockers", x, 4.61 if south else 1.59, 180 if south else 0, first=first + 6 * i) for i, x in enumerate(xs)]


WALL_W, WALL_E, WALL_N, WALL_S = -19.85, 19.85, -14.85, 14.85
props = [
    # Main hall
    *banks("lockers_north", N0, 101, False), *banks("lockers_south", S0, 149, True),
    P("trophies", "school_trophies", 0, 4.55, 180),
    P("hall_window_west", "school_window_end", WALL_W, 3.1, 90, 0.8), P("hall_window_east", "school_window_end", WALL_E, 3.1, -90, 0.8),
    P("clock_hall", "school_clock", 0, 1.4, 0, 2.62), P("clock_hall_far", "school_clock", -9.6, 4.8, 180, 2.7),
    P("bell_hall", "school_bell", 1.4, 1.4, 0, 2.62), P("bell_hall_west", "school_bell", -14.6, 4.8, 180, 2.55), P("bell_hall_east", "school_bell", 12.0, 1.4, 0, 2.62),
    P("exit_west", "school_exit", -17.2, 3.1, 90, 3.3), P("exit_middle", "school_exit", 2.2, 3.1, 90, 3.3), P("exit_east", "school_exit", 17.0, 3.1, 90, 3.3),
    papers("welcome", ["note_school", "note_bells"], 1.1, 1.41, 0, 1.55, columns=1, tall=0.36, gap=0.05),
    papers("hall_drawings", ["draw_tree", "draw_moon", "draw_bus"], -11.85, 4.79, 180, 1.55, columns=1, tall=0.3),
    P("fire_alarm_hall", "fire_alarm", 14.35, 4.79, 180, 1.35), P("tone_hall_west", "school_tone", -10, 3.1, 0, 3.0), P("tone_hall_east", "school_tone", 10, 3.1, 0, 3.0),
    D("door_library", "LIBRARY", -14, 1.3, 0), D("door_12", "12", -10.6, 4.9, 180), D("door_11", "11", -8.6, 4.9, 180),
    D("door_cafeteria", "CAFETERIA", 5.4, 4.9, 180, width=2.0, double=True), D("door_cafeteria_side", "", 16, 4.9, 180), D("door_office", "OFFICE", 10, 1.3, 0),
    # Stairs
    P("stair_window", "school_window_end", -6.3, -4.5, 0, 2.9), taped("stair_note", "note_wash", -3.7, -0.4, -90, 1.5, 0.42),
    P("stair_tone", "school_tone", -6.3, -2, 0, 2.5, volume=-24.0), P("stair_bench", "school_bench_wall", -6.3, -4.25, 0),
    # Cross hall
    P("cross_window", "school_window_end", 5.4, WALL_N, 0, 0.8), P("fountain", "school_fountain", 3.7, -2.3, 90), P("fountain_low", "school_fountain_low", 3.7, -3.05, 90, spout=[-0.09, 0.66, 0.2]),
    P("hopscotch", "school_hopscotch", 5.4, -4.4), D("door_music", "MUSIC", 3.6, -9.5, 90), D("door_nurse", "NURSE", 7.2, -12, -90),
    papers("cross_board", ["note_field", "draw_boat", "note_days", "draw_family", "draw_rainbow", "note_stars", "draw_cake", "note_helpers"], 7.09, -4.2, -90, 1.55, columns=4, tall=0.34),
    P("exit_cross", "school_exit", 5.4, -13.2, 0, 3.3), P("bell_cross", "school_bell", 3.7, -7.2, 90, 2.5), P("clock_cross", "school_clock", 7.1, -8.6, -90, 2.5), P("tone_cross", "school_tone", 5.4, -9, 0, 3.0),
    P("cross_bench", "school_bench_wall", 6.9, -8.6, -90),
    # Library
    *[P(f"library_window_{i + 1}", "school_window_tall", WALL_W, z, 90, 1.35) for i, z in enumerate((-11.5, -7, -2.5))], P("library_window_north", "school_window_tall", -11.6, WALL_N, 0, 1.35),
    P("shelves_west", "school_shelves", -19.62, -13, 90, rep=(1, 7, 0, 1.68)),
    P("shelves_north", "school_shelves", -17.8, -14.62, 0, rep=(3, 1, 1.68, 0)),
    *[P(f"stack_{i + 1}{side}", "school_shelves", -13.1, z + (0.19 if side == "a" else -0.19), 0 if side == "a" else 180, rep=(3, 1, 1.68, 0)) for i, z in enumerate((-10.6, -7.8)) for side in "ab"],
    P("checkout_counter", "school_counter", -11.4, -2.6, 180), P("checkout", "school_checkout", -11.2, -2.65, 180, 0.94), P("library_chair", "chair", -11.4, -1.6, 180),
    P("story_rug", "school_rug", -16.9, -4.4), *[P(f"cushion_{i + 1}", "school_cushion", -16.9 + x, -4.4 + z, yaw) for i, (x, z, yaw) in enumerate(((-1.0, 0.4, 110), (-0.5, 1.05, 155), (0.45, 1.05, 205), (1.0, 0.35, 250)))],
    P("book_stand", "school_table_low", -16.9, -5.6, 0), P("picture_book", "school_picture_book", -16.9, -5.55, 0, 0.67),
    P("library_table", "round_table", -13.4, -4.9), P("library_table_chair_a", "chair", -14.2, -4.9, 90), P("library_table_chair_b", "chair", -12.6, -4.9, -90),
    taped("library_read", "note_read", -9.12, -6.5, -90, 1.6, 0.6), P("clock_library", "school_clock", -12, 1.2, 180, 2.5), P("tone_library", "school_tone", -14.5, -7, 0, 3, tone="loop_school_room", volume=-26.0),
    # Music
    P("risers", "school_risers", -6.9, -9.6, 90), P("piano", "school_piano", -1.6, -14.45, 0), P("music_table", "school_table", -1.2, -8.4, 180), P("music_table_two", "school_table", 0.5, -8.4, 180),
    P("xylophone", "school_xylophone", -1.2, -8.4, 180, 0.725), P("recorders", "school_recorders", 0.2, -8.4, 180, 0.725), P("metronome", "school_metronome", 0.8, -8.4, 180, 0.725),
    P("triangle", "school_triangle", -1.2, -4.71, 180, 1.75), P("music_stand", "school_music_stand", -2.75, -8.7, 180), doc("song_sheet", "music", -2.75, -8.775, 1.13, 180, True),
    taped("music_note", "note_questions", 1.2, -4.71, 180, 1.6, 0.5),
    P("music_window", "school_window_tall", -5.6, WALL_N, 0, 1.35), P("music_window_two", "school_window_tall", 1.6, WALL_N, 0, 1.35), P("tone_music", "school_tone", -3, -9, 0, 3, tone="loop_school_room", volume=-27.0),
    P("clock_music", "school_clock", 3.5, -7.6, -90, 2.4),
    # Office
    P("reception", "school_counter", 13.8, 0.75, 0), doc("sign_in", "sign_in", 14.4, 0.95, 0.945, 0), P("master_clock", "school_master", 12.4, -5.9, 0),
    P("office_desk", "school_desk", 13.6, -2.1, 180), P("office_desk_chair", "office_chair", 13.6, -1.2, 0), P("lost_found", "school_lost_found", 7.65, -4.3, 90),
    P("office_chairs", "chair", 7.75, -2.4, 90, rep=(1, 3, 0, 0.75)), P("office_cabinets", "cabinet", 18.3, -5.6, 0), P("office_plant", "tall_plant", 19.2, 0.4),
    P("office_window", "school_window_tall", WALL_E, -2.4, -90, 1.35), P("office_radiator", "school_radiator", WALL_E, -2.4, -90), P("bell_office", "school_bell", 7.31, -0.3, 90, 2.4), D("door_principal", "PRINCIPAL", 16.5, -6, 0),
    P("office_bin", "waste_bin", 14.9, -2.1), taped("office_fire", "note_fire", 9.0, 1.19, 180, 1.55, 0.4),
    # Nurse
    P("cot", "school_cot", 12.8, -13.7, 0), papers("eye_chart", ["eye_chart"], 9.6, WALL_N, 0, 1.6, columns=1, tall=0.8, cork=False, eyes=0.75), P("height_chart", "school_height", 11.2, -6.11, 180),
    P("nurse_desk", "school_desk", 9.4, -8.4, 0), P("nurse_chair", "chair", 9.4, -7.6, 180), doc("nurse_card", "nurse_card", 9.7, -8.45, 0.763, 0), taped("nurse_wash", "note_wash", 7.31, -9.6, 90, 1.5, 0.42),
    P("nurse_window", "school_window_tall", 12.1, WALL_N, 0, 1.45), P("nurse_scale_bench", "school_bench_wall", 13.3, -9.2, -90),
    # Principal
    P("principal_desk", "school_desk", 16.8, -11.2, 0), P("principal_chair", "office_chair", 16.8, -12.3, 180), P("microphone", "school_pa", 16.8, -11.25, 180, 0.76), doc("principal_letter", "principal", 17.3, -11.2, 0.763, 180),
    doc("tape_slip", "tape_locker", 16.3, -11.3, 0.763, 188), P("principal_guests", "chair", 16.2, -9.6, 180, rep=(2, 1, 1.2, 0)), P("principal_books", "bookcase", 13.9, -11.6, 90), P("principal_plant", "tall_plant", 19.2, -6.9),
    P("principal_window", "school_window_tall", WALL_E, -11, -90, 1.35), P("principal_window_north", "school_window_tall", 16.8, WALL_N, 0, 1.35),
    # Room 12
    P("board_12", "school_board", WALL_W, 9.6, 90, words_on_it="12"), P("erasers_12", "school_erasers", WALL_W + 0.07, 10.4, 90, 0.92), P("clock_12", "school_clock", WALL_W, 9.6, 90, 2.75),
    P("desks_12", "school_desks", -16.45, 10.0, 90, columns=6, rows=4, extra=3, gap=[1.3, 1.25], down=[26], yours=26), P("teacher_12", "school_desk", -18.2, 13.2, 90), P("teacher_chair_12", "office_chair", -19.0, 13.2, 90),
    P("roll_book", "school_roll_book", -18.15, 13.0, 90, 0.76), doc("sub_plans", "sub_plans", -18.1, 13.5, 0.763, 90), P("hall_pass", "school_hall_pass", -9.71, 6.1, -90, 1.62), taped("pass_rules", "note_rules", -9.71, 6.75, -90, 1.55, 0.36),
    papers("board_drawings_12", ["draw_class", "draw_beach", "draw_nurse", "draw_dream", "draw_count", "draw_family", "draw_house", "draw_bus"], -9.71, 10.4, -90, 1.55, columns=4, tall=0.36),
    P("windows_12", "school_window_tall", -17.2, WALL_S, 180, 1.35, rep=(3, 1, 2.8, 0)), P("radiators_12", "school_radiator", -15.8, WALL_S, 180, rep=(2, 1, 2.8, 0)), P("tone_12", "school_tone", -14, 10, 0, 3, tone="loop_school_room", volume=-27.0),
    # Room 11
    P("board_11", "school_board", 0.89, 11.6, -90, words_on_it="11"), P("erasers_11", "school_erasers", 0.82, 10.6, -90, 0.92), P("screen_11", "school_screen", 0.89, 7.3, -90, 1.05),
    P("overhead_cart", "school_cart", -1.35, 7.3, -90), P("overhead", "school_overhead", -1.35, 7.3, -90, 0.75, screen=[0, 1.22, -2.2], screen_size=1.75),
    P("desks_11", "school_desks", -3.0, 10.7, -90, columns=5, rows=4, gap=[1.35, 1.25], shell=1), P("teacher_11", "school_desk", -0.9, 13.9, -90), P("teacher_chair_11", "office_chair", -0.1, 13.9, -90),
    papers("board_notices_11", ["note_spelling", "note_questions", "draw_moon", "draw_cake", "draw_boat", "draw_tree"], -9.49, 10, 90, 1.55, columns=3, tall=0.4),
    P("windows_11", "school_window_tall", -7.2, WALL_S, 180, 1.35, rep=(3, 1, 2.8, 0)), P("radiators_11", "school_radiator", -5.8, WALL_S, 180, rep=(2, 1, 2.8, 0)), P("clock_11", "school_clock", 0.89, 9.4, -90, 2.7),
    # Cafeteria
    P("polisher", "school_polisher", 9.6, 9.2, 115), P("wet_sign", "wet_floor_sign", 4.2, 8.2, 25), P("wet_sign_two", "wet_floor_sign", 13.6, 7.4, -40), P("mop", "mop_bucket", 1.7, 6.0, 40), doc("custodian_note", "custodian", 7.2, 5.01, 1.5, 0, True),
    P("folded_tables", "school_folding_table", 3.1, 13.55, 90, rep=(5, 1, 2.6, 0)), P("open_table", "school_folding_table", 16.9, 12.9, 0, is_open=True), P("milk", "school_milk", 19.45, 9.2, -90), P("cafeteria_bin", "waste_bin", 19.5, 7.9),
    papers("menu", ["note_lunch", "draw_cake", "draw_fish"], 1.11, 9.6, 90, 1.6, columns=3, tall=0.42), P("windows_cafeteria", "school_window_tall", 3.4, WALL_S, 180, 1.55, rep=(6, 1, 2.8, 0)), P("window_cafeteria_east", "school_window_tall", WALL_E, 11.8, -90, 1.55),
    P("bell_cafeteria", "school_bell", 11, 5.0, 0, 2.6), P("clock_cafeteria", "school_clock", 1.1, 12.6, 90, 2.6), P("tone_cafeteria", "school_tone", 10.5, 10, 0, 3, volume=-23.0), P("exit_cafeteria", "school_exit", 5.4, 5.6, 0, 3.45),
]

NORTH = [2.2 - 2.4 * i for i in range(6)]
props += on(1,
    *banks("up_lockers_north", N1, 205, False), *banks("up_lockers_south", S1, 259, True),
    P("up_window_west", "school_window_end", WALL_W, 3.1, 90, 0.8), P("up_window_east", "school_window_end", WALL_E, 3.1, -90, 0.8), P("up_clock", "school_clock", 0, 1.4, 0, 2.62), P("up_clock_far", "school_clock", -12.3, 4.8, 180, 2.5),
    P("up_bell", "school_bell", 1.4, 1.4, 0, 2.62), P("up_bell_west", "school_bell", -17.4, 4.8, 180, 2.55), P("up_bell_east", "school_bell", 17.0, 1.4, 0, 2.62),
    P("up_exit_west", "school_exit", -17.2, 3.1, 90, 3.3), P("up_exit_middle", "school_exit", 2.2, 3.1, 90, 3.3), P("up_exit_east", "school_exit", 17.0, 3.1, 90, 3.3), P("up_tone_west", "school_tone", -10, 3.1, 0, 3), P("up_tone_east", "school_tone", 10, 3.1, 0, 3),
    P("up_fire_alarm", "fire_alarm", 1.6, 4.79, 180, 1.35), papers("up_welcome", ["note_stars", "note_field"], 1.1, 1.41, 0, 1.55, columns=1, tall=0.36, gap=0.05), papers("up_drawings", ["draw_count", "draw_class", "draw_dog"], -4.4, 4.79, 180, 1.55, columns=3, tall=0.3),
    D("door_26", "26", -14, 1.3, 0), D("door_20", "20", 11, 1.3, 0), D("door_21", "21", -11, 4.9, 180), D("door_22", "22", 0, 4.9, 180), D("door_23", "23", 11, 4.9, 180, class_inside=True), taped("knock", "note_knock", 9.95, 4.79, 180, 1.5, 0.34),
    P("stair_head_tone", "school_tone", -6.3, 0.5, 0, 3, volume=-24.0),
    # Cross hall and North Hall
    P("up_cross_window", "school_window_end", 5.4, WALL_N, 0, 0.8), P("up_fountain", "school_fountain", 3.7, -2.3, 90), P("up_fountain_low", "school_fountain_low", 3.7, -3.05, 90, spout=[-0.09, 0.66, 0.2]),
    papers("up_cross_board", ["draw_rainbow", "draw_dream", "note_helpers", "draw_moon", "draw_beach", "draw_bus", "note_days", "draw_house"], 7.09, -4.0, -90, 1.55, columns=4, tall=0.34), D("door_lounge", "TEACHERS", 7.2, -10, -90),
    P("up_bell_cross", "school_bell", 3.7, -7.2, 90, 2.5), taped("north_rules", "note_rules", 3.71, -11.6, 90, 1.55, 0.5), P("up_exit_cross", "school_exit", 5.4, -7.6, 0, 3.3), P("up_clock_cross", "school_clock", 7.1, -7.0, -90, 2.5),
    *[P(f"north_{side}_{i + 1}", "school_lockers", x, z, yaw, nameless=True, first=901 if side == "a" else 907) for side, z, yaw in (("a", -14.65, 0), ("b", -12.49, 180)) for i, x in enumerate(NORTH)],
    P("long_hall", "school_long_hall", 3.5, -13.6, 90, wide=2.55, tall=2.98), P("north_tone", "school_tone", -4, -13.6, 0, 2.8, volume=-17.0), D("door_27", "27", -13, -13.6, 90),
    # Room 27
    P("board_27", "school_board", WALL_W, -11.6, 90, words_on_it="27"), P("desk_27", "school_desks", -17.2, -11.6, 90, columns=1, rows=1, down=[0], yours=0), P("window_27", "school_window_end", -16.6, WALL_N, 0, 1.0), P("clock_27", "school_clock", WALL_W, -11.6, 90, 2.75),
    taped("drawing_27", "draw_me", -13.11, -10.4, -90, 1.5, 0.3), P("tone_27", "school_tone", -16.5, -11.5, 0, 3, tone="loop_school_room", volume=-22.0),
    # Science
    P("board_26", "school_board", -14.6, -7.89, 0), P("lab_table_a", "school_table_lab", -16.4, -4.4), P("lab_table_b", "school_table_lab", -12.2, -4.4), P("lab_table_c", "school_table_lab", -16.4, -1.6), P("lab_table_d", "school_table_lab", -12.2, -1.6),
    *[P(f"lab_stools_{n}", "school_stool", x - 0.55, z, 180, rep=(2, 1, 1.1, 0)) for n, x, z in (("a", -16.4, -3.7), ("b", -12.2, -3.7), ("c", -16.4, -0.9), ("d", -12.2, -0.9))],
    P("microscope", "school_microscope", -16.4, -4.4, 0, 0.88), P("volcano", "school_volcano", -12.2, -4.4, 0, 0.88), P("habitat_stand", "school_table_lab", -9.6, -5.7, -90), P("habitat", "school_habitat", -9.55, -5.9, -90, 0.88), doc("feeding_chart", "habitat", -9.75, -5.15, 0.885, -90),
    doc("volcano_card", "volcano", -11.45, -4.35, 0.885, 0), P("windows_26", "school_window_tall", WALL_W, -5.4, 90, 1.35, rep=(1, 2, 0, 3.6)), P("radiators_26", "school_radiator", WALL_W, -3.6, 90), papers("science_board", ["note_biscuit", "clear_frog", "note_questions"], -9.11, -2.4, -90, 1.55, columns=3, tall=0.4),
    P("clock_26", "school_clock", -14.6, -7.89, 0, 2.75), P("erasers_26", "school_erasers", -15.6, -7.82, 0, 0.92),
    # Art
    *[P(f"easel_{i + 1}", "school_easel", x, -5.6, yaw) for i, (x, yaw) in enumerate(((17.0, -20), (18.6, -50)))], *[P(f"paper_{i + 1}", "school_paint", x, -5.6, yaw, 0, paint=True, area=[0.56, 0.72], middle=[0, 1.24, 0.012]) for i, (x, yaw) in enumerate(((17.0, -20), (18.6, -50)))],
    papers("gallery", ["draw_beach", "draw_family", "draw_dog", "draw_moon", "draw_rainbow", "draw_boat", "draw_nurse", "draw_house", "draw_fish", "draw_cake", "draw_tree", "draw_class", "draw_bus", "draw_dream", "draw_count"], 11.4, -7.39, 0, 1.62, columns=5, tall=0.38, gap=0.08),
    P("art_tables", "school_table", 10.6, -3.2, 0, rep=(2, 1, 3.0, 0)), P("art_stools_north", "school_stool", 10.2, -3.9, 0, rep=(2, 1, 0.8, 0)), P("art_stools_south", "school_stool", 13.2, -2.5, 180, rep=(2, 1, 0.8, 0)), P("art_shelves", "school_shelves", 15.4, 0.98, 180, rep=(2, 1, 1.7, 0)),
    P("art_window", "school_window_tall", WALL_E, -4.6, -90, 1.35, rep=(1, 2, 0, 3.0)), P("art_clock", "school_clock", 8.4, 1.2, 180, 2.5), P("art_bin", "waste_bin", 8.0, 0.7),
    # Lounge
    P("lounge_counter", "school_counter", 10.4, -14.5, 0), P("ditto", "school_ditto", 9.8, -14.5, 0, 0.94), P("lounge_coffee", "kitchen_coffee_machine", 11.4, -14.55, 0, 0.94), P("lounge_sofa", "sofa", 16.2, -13.6, 0), P("lounge_armchair", "armchair", 18.6, -11.4, -90),
    P("lounge_table", "low_table", 16.2, -11.6), P("lounge_magazine", "magazine_vantage", 16.0, -11.6, 14, 0.415), P("lounge_round", "round_table", 10.6, -10.6), P("lounge_chair_a", "chair", 9.8, -10.6, 90), P("lounge_chair_b", "chair", 11.4, -10.6, -90), doc("lounge_sign", "lounge", 12.6, WALL_N, 1.6, 0, True),
    P("lounge_window", "school_window_tall", WALL_E, -11, -90, 1.35), P("lounge_window_north", "school_window_tall", 16.2, WALL_N, 0, 1.35), P("lounge_plant", "tall_plant", 19.1, -8.3), P("lounge_clock", "school_clock", 14, -7.61, 180, 2.5), taped("lounge_days", "note_days", 7.31, -12.0, 90, 1.55, 0.42),
    # Room 21
    P("board_21", "school_board", WALL_W, 9.0, 90, words_on_it="21"), P("erasers_21", "school_erasers", WALL_W + 0.07, 8.1, 90, 0.92), P("map", "school_map", WALL_W, 12.4, 90, 2.5), P("desks_21", "school_desks", -15.4, 10.0, 90, columns=5, rows=5, gap=[1.4, 1.35], shell=2, down=[7]),
    P("teacher_21", "school_desk", -18.0, 6.4, 90), P("teacher_chair_21", "office_chair", -18.8, 6.4, 90), P("globe", "school_globe", -18.0, 6.0, 90, 0.76), P("plane_table", "school_table_low", -8.0, 6.6, 90), P("planes", "school_planes", -8.1, 6.6, 90, 0.56),
    papers("board_21_work", ["draw_boat", "note_spelling", "draw_fish", "draw_family", "note_stars", "draw_tree"], -7.11, 10.6, -90, 1.55, columns=3, tall=0.4), P("windows_21", "school_window_tall", -17.4, WALL_S, 180, 1.35, rep=(4, 1, 2.8, 0)), P("radiators_21", "school_radiator", -16, WALL_S, 180, rep=(3, 1, 2.8, 0)), P("clock_21", "school_clock", WALL_W, 9.0, 90, 2.75),
    # Room 22
    P("screen_22", "school_screen", 6.89, 9.9, -90, 1.05), P("film_cart", "school_cart", 3.0, 9.9, -90, scale=1.25), P("filmstrip", "school_filmstrip", 3.0, 9.9, -90, 0.9375, screen=[0, 1.06, -3.84], screen_height=1.45),
    P("desks_22", "school_desks", 1.0, 9.9, -90, columns=5, rows=4, gap=[1.4, 1.35], shell=1, down=[2, 12]), P("board_22", "school_board", -6.89, 10, 90, words_on_it="22"), P("erasers_22", "school_erasers", -6.82, 9, 90, 0.92), P("windows_22", "school_window_tall", -4.4, WALL_S, 180, 1.35, rep=(2, 1, 2.8, 0)),
    P("clock_22", "school_clock", -6.89, 10, 90, 2.75), taped("film_note", "note_questions", 6.89, 7.6, -90, 1.55, 0.44),
    # Room 23
    P("board_23", "school_board", WALL_E, 10, -90, words_on_it="23"), P("erasers_23", "school_erasers", WALL_E - 0.07, 9, -90, 0.92), P("desks_23", "school_desks", 15.6, 10, -90, columns=5, rows=5, gap=[1.35, 1.35], down=[12], restless=True), P("teacher_23", "school_desk", 18.0, 13.6, -90), P("teacher_chair_23", "office_chair", 18.8, 13.6, -90),
    papers("board_23_work", ["note_helpers", "draw_nurse", "draw_dream", "draw_beach", "draw_cake", "draw_count"], 7.11, 10.6, 90, 1.55, columns=3, tall=0.4), P("windows_23", "school_window_tall", 9.6, WALL_S, 180, 1.35, rep=(3, 1, 2.8, 0)), P("clock_23", "school_clock", WALL_E, 10, -90, 2.75),
)


def tubes(id, xs, zs, y, lit, energy=0.95, reach=7.0, turned=False):
    """A grid of fixtures. Those not `lit` hang there dark."""
    out, off = [], []
    for i, x in enumerate(xs):
        for j, z in enumerate(zs):
            if lit(i, j): out.append(Lt(f"{id}_{i + 1}_{j + 1}", x, z, y, (0.3, 1.2) if turned else (1.2, 0.3), energy, reach, TUBE))
            else: off.append(P(f"{id}_off_{i + 1}_{j + 1}", "school_tube_off", x, z, 90 if turned else 0, y))
    return out, off


HALL_X = [-18 + 2.4 * i for i in range(16)]
lights = []
for storey, grids, sun in (
    (0, [("hall_light", HALL_X, [3.1], 3.3, lambda i, j: i % 2 == 1, 0.8, 7.0), ("cross_light", [5.4], [-12.6, -9.6, -6.6, -3.6, -0.6], 3.3, lambda i, j: j % 2 == 0, 0.7, 6.0),
         ("library_light", [-17.4, -14.4, -11.4], [-12, -7, -2], 3.5, lambda i, j: (i, j) in ((1, 0), (2, 2)), 1.0, 7.5), ("music_light", [-5.4, -0.6], [-12, -7.6], 3.5, lambda i, j: (i, j) == (1, 1), 1.0, 7.5),
         ("office_light", [10, 13.8, 17.6], [-2.4], 3.5, lambda i, j: i != 2, 0.9, 6.5), ("nurse_light", [10.4], [-12.6, -8.6], 3.5, lambda i, j: j == 1, 0.9, 6.5), ("principal_light", [16.8], [-12, -8.6], 3.5, lambda i, j: j == 1, 0.8, 6.0),
         ("room_12_light", [-17.6, -14.8, -12], [7.4, 11.8], 3.5, lambda i, j: (i, j) == (2, 0), 1.0, 7.0), ("room_11_light", [-7.6, -4.4, -1.2], [7.4, 11.8], 3.5, lambda i, j: (i, j) == (0, 0), 1.0, 7.0),
         ("cafeteria_light", [3.4, 7, 10.6, 14.2, 17.8], [7.4, 11.8], 3.5, lambda i, j: j == 0 and i % 2 == 0, 1.0, 7.5)],
     [(-18.6, 3.1), (18.6, 3.1), (5.4, -13.6), (-18.4, -11), (-18.4, -6.4), (-18.4, -2), (-11.6, -13.4), (-5.6, -13.4), (1.6, -13.4), (18.4, -2.4), (12, -13.4), (18.4, -11), (-16.2, 13.4), (-12, 13.4), (-6, 13.4), (-2, 13.4), (4.6, 13.2), (10, 13.2), (16, 13.2)]),
    (1, [("up_hall_light", HALL_X, [3.1], 3.3, lambda i, j: i % 2 == 0, 0.75, 7.0), ("up_cross_light", [5.4], [-9.6, -6.6, -3.6, -0.6], 3.3, lambda i, j: j % 2 == 0, 0.65, 6.0), ("north_light", [1.0 - 2.4 * i for i in range(6)], [-13.6], 3.0, lambda i, j: True, 0.3, 3.6),
         ("science_light", [-17, -14.4, -11.4], [-5, -1.4], 3.5, lambda i, j: (i, j) in ((1, 0),), 1.0, 7.5), ("art_light", [10, 14, 18], [-4.8, -1.2], 3.5, lambda i, j: (i, j) in ((0, 0), (1, 1)), 0.95, 7.0), ("lounge_light", [10, 14, 18], [-11], 3.5, lambda i, j: i == 0, 0.9, 7.0),
         ("room_21_light", [-17.6, -13.6, -9.6], [7.4, 11.8], 3.5, lambda i, j: (i, j) == (2, 0), 1.0, 7.0), ("room_22_light", [-4.6, 0, 4.6], [7.4, 11.8], 3.5, lambda i, j: (i, j) == (0, 0), 0.8, 6.5), ("room_23_light", [9.6, 13.5, 17.4], [7.4, 11.8], 3.5, lambda i, j: (i, j) == (0, 0), 1.0, 7.0)],
     [(-18.6, 3.1), (18.6, 3.1), (5.4, -13.8), (-16.6, -13.2), (-18.4, -5.4), (-18.4, -1.8), (18.4, -4.6), (18.4, -1.6), (18.4, -11), (16.2, -13.4), (-17, 13.4), (-12.6, 13.4), (-8.6, 13.4), (-3, 13.4), (10, 13.4), (15, 13.4)]),
):
    for grid in grids:
        lit, off = tubes(*grid)
        lights += on(storey, *lit)
        props += on(storey, *off)
    lights += on(storey, *[Lt(f"{'up_' if storey else ''}sun_{i + 1}", x, z, 1.9, (0.3, 0.3), 0.75, 5.5, SUN, panel=False) for i, (x, z) in enumerate(sun)])
lights.append(Lt("stair_sun", -6.3, -3.4, 3.7, (0.3, 0.3), 1.1, 6.5, SUN, panel=False))
lights += on(1, Lt("stair_top", -6.3, 0.2, 3.5, (1.2, 0.3), 0.8, 6.0, TUBE))

props.append({"id": "liminal_balloon", "kind": "liminal_balloon", "at": [0, 0], "set": {"spots": [[-19.3, 4.3, 0], [6.7, -14.3, 0], [19.2, 14.2, 0], [-8.4, 0.9, 1], [-19.3, -14.3, 1]]}})
wfloor("school", 3.5, rooms, walls, props, lights, "#2b2f2c r0.6",
       wells=[well("stairwell", [-9, -4.6, -3.6, 0.6], 0, 1, CREAM)],
       stairs=[stairs("stairs_lower", -7.62, 0.6, 0, 2.5, 2.0, 3.2, "#7c857e r0.42", rail=OAK), stairs("stairs_upper", -4.98, -2.6, 180, 2.5, 2.0, 3.2, "#7c857e r0.42", y=2.0, rail=OAK)],
       landings=[landing("stair_landing", [-9, -4.6, -3.6, -2.6], 2.0, "#7c857e r0.42")],
       rails=on(1, rail("stair_rail", [-8.9, 0.62], [-6.24, 0.62], OAK)))
stop(42, "Harrow Pond Elementary", "school")
stop(43, "Harrow Pond, Upstairs", "school", 1)
views([{"name": "school_hall", "level": 42, "at": [-14, 1.67, 3.1], "yaw": -90, "pitch": -3}, {"name": "school_room_12", "level": 42, "at": [-10.8, 1.67, 6], "yaw": 125, "pitch": -8},
       {"name": "school_cafeteria", "level": 42, "at": [2.4, 1.67, 5.8], "yaw": -125, "pitch": -8}, {"name": "school_stairs", "level": 42, "at": [-6.3, 1.67, 3.4], "yaw": 0, "pitch": 6},
       {"name": "school_north_hall", "level": 43, "at": [4.4, 1.67, -13.6], "yaw": 90, "pitch": -3}, {"name": "school_science", "level": 43, "at": [-13.6, 1.67, 0.6], "yaw": 25, "pitch": -10}], "school_")
