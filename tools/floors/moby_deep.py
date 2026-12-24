"""The Deep, level 53: the bottom of the sea, and the white whale over it.

What is seen is sculpted by tools/moby/deep_models.py and drawn by scripts in game/props/moby/deep_*.gd,
whose shaders make the water. Here are only the places, what is solid, and the seats. Three props have
the plan's origin as their own (`sea`, `whale`, `pens`, `line`), so their scripts use the plan's coordinates.
"""
import sys
from pathlib import Path

from moby_kit import *

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "moby"))
from deep_places import ROCKS

BOULDER = {1: (0.6, 0.42, 0.5), 2: (0.75, 0.3, 0.55), 3: (0.42, 0.62, 0.45)}


def rock(x, z, kind, size, turn, solid):
    w, h, d = (q * size for q in BOULDER[kind])
    return b(w * 1.55, h + 0.1 * size, d * 1.55, x, 0, z, "none", solid=True, turn=[0, turn, 0])


def made(script, *solid, seats=None):
    return prop(list(solid), script=f"moby/deep_{script}", merge=False, **({"seats": seats} if seats else {}))


def seat(x, y, z, yaw, w=0.6, d=0.5, h=1.0): return {"at": [x, y, z], "yaw": yaw, "size": [w, h, d]}


PROPS = {
    "moby_deep_sea": made("sea", *[rock(*r) for r in ROCKS if r[5]]),
    "moby_deep_whale": made("whale"),
    "moby_deep_pens": made("pens"),
    "moby_deep_line": made("line", hit(0.7, 0.42, 0.7, -1.25, 0, 6.35)),
    "moby_deep_bell": made("bell", hit(0.16, 1.95, 0.16, -0.4, 0, 0), hit(0.16, 1.95, 0.16, 0.4, 0, 0)),
    "moby_deep_table": made("table", hit(1.35, 0.74, 0.78, 0, 0, 0), hit(0.52, 0.45, 0.48, 0, 0, -0.78), hit(0.56, 0.42, 0.08, 0, 0.45, -1.01),
        seats=[seat(0, 0.45, -0.78, 0, 0.56, 0.5)]),
    "moby_deep_anchor": made("anchor", hit(2.9, 0.42, 0.3, 1.25, 0, 0), hit(0.3, 0.5, 2.2, 0.28, 0, 0), hit(0.7, 0.8, 0.9, 2.3, 0, 0)),
    "moby_deep_boat": made("boat", hit(5.4, 0.62, 1.35, 0, 0, 0.05), hit(6.9, 0.5, 0.45, 0, 0, 0.0),
        seats=[seat(-1.98, 0.47, -0.05, 180), seat(-0.97, 0.47, -0.05, 180), seat(0.07, 0.47, -0.05, 180)]),
    "moby_deep_fall": made("fall", *[hit(0.15, 2.2, 0.18, -3.1 + 0.78 * i + 0.05, 0, side * 1.33) for i in range(9) for side in (-1, 1)],
        hit(1.6, 1.3, 1.9, -4.95, 0, -0.2), hit(1.9, 0.45, 0.8, -6.3, 0, 0.35), hit(3.1, 0.24, 0.5, 0.75, 0, 3.05)),
    "moby_deep_chest": made("chest", hit(1.0, 0.44, 0.52, 0, 0, 0)),
    "moby_deep_castaway": made("castaway", hit(1.4, 1.35, 0.95, 0, 0, 0.4)),
    "moby_deep_adrift": made("adrift", hit(0.18, 1.0, 0.25, 0, 0, 0)),
    "moby_deep_shell": made("shell", hit(0.6, 0.66, 0.6, 0, 0, 0)),
    "moby_deep_hat": made("hat"),
    "moby_deep_street_lamp": made("street_lamp", hit(0.32, 2.4, 0.32, 0.06, 0, 0)),
    "moby_deep_bottle": made("bottle"),
    "moby_deep_figurehead": made("figurehead", hit(0.6, 1.3, 0.7, 0, 0, -0.2)),
    "moby_deep_irons": made("irons"),
    "moby_deep_board": made("board", hit(1.1, 0.72, 0.14, 0, 0, -0.03)),
    "moby_deep_things": made("things"),
}


def place():
    D = "moby_deep_"
    return {
        "props": on(DEEP,
            P("deep_sea", D + "sea", 0, 0), P("deep_whale", D + "whale", 0, 0), P("deep_pens", D + "pens", 0, 0), P("deep_line", D + "line", 0, 0),
            P("deep_bell", D + "bell", -4.9, 4.3, 24),
            P("deep_table", D + "table", 5.5, 5.5, -8), P("deep_chart", "document", 5.36, 5.42, 176, y=0.746, text="moby_deep/chart"),
            P("deep_crockery", D + "things", 6.9, 6.3, 30, ids=["crockery"]),
            P("deep_boat", D + "boat", -4.6, 7.9, 172),
            P("deep_irons", D + "irons", 0.7, 8.7),
            P("deep_anchor", D + "anchor", 12.6, 9.0, 10),
            P("deep_fall", D + "fall", -12.8, 9.9),
            P("deep_castaway", D + "castaway", 16.6, 11.2), P("deep_chest", D + "chest", 14.6, 11.0, 200),
            P("deep_adrift", D + "adrift", 15.7, 7.6, 180),
            P("deep_shell", D + "shell", 13.2, 3.0, 200),
            P("deep_hat", D + "hat", 3.0, 9.1),
            P("deep_street_lamp", D + "street_lamp", -11.0, 3.3, 20),
            P("deep_bottle_nursery", D + "bottle", -16.7, 3.4, 30, text="moby_deep/bottle_albatross"),
            P("deep_bottle_stairs", D + "bottle", 11.3, -2.9, 90, text="moby_deep/bottle_round"),
            P("deep_bottle_sand", D + "bottle", -0.9, 9.9, -20, text="moby_deep/bottle_sir"),
            P("deep_figurehead", D + "figurehead", 17.2, 2.6, 215), P("deep_scroll", D + "things", 18.4, 3.6, 120, ids=["billethead"]),
            P("deep_board_stairs", D + "board", 10.7, 5.0, 184, text="WILL I HAVE EYES AT THE BOTTOM OF THE SEA, SUPPOSING I DESCEND THOSE ENDLESS STAIRS?"),
            P("deep_board_shroud", D + "board", -9.2, 13.4, 168, text="THE GREAT SHROUD OF THE SEA ROLLED ON AS IT ROLLED FIVE THOUSAND YEARS AGO."),
        ),
        "lights": on(DEEP,
            Lt("deep_dim_west", -12, 8, 4.6, (0.2, 0.2), 0.35, 9, BENEATH, panel=False), Lt("deep_dim_middle", 0, 8, 4.6, (0.2, 0.2), 0.4, 9, BENEATH, panel=False),
            Lt("deep_dim_east", 14, 8, 4.6, (0.2, 0.2), 0.35, 9, BENEATH, panel=False), Lt("deep_lamp", 5.9, 5.6, 1.4, (0.1, 0.1), 0.5, 3.5, OIL, panel=False),
        ),
    }


def view(name, x, z, yaw, pitch=0, y=1.67, level=53, **k): return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    view("arrival", 0, 1.9, 180, 1), view("cab", 0, -0.6, 180, 0, elevator_open=True), view("table", 4.0, 3.2, 215, -8), view("whale", 0.6, 9.6, 200, 2),
    view("eye", -0.8, 9.3, 164, 2), view("bell", -3.2, 6.0, 40, -4), view("boat", -2.0, 4.6, 140, -10), view("fall", -7.6, 9.8, 88, 0), view("skull", -13.0, 6.4, 130, -5),
    view("castaway", 14.2, 8.4, 215, 8), view("chest", 14.3, 9.6, 190, -28), view("anchor", 10.4, 6.2, 215, 8), view("keel", -4, 9.0, 260, 28), view("lamp", -8.4, 5.6, 40, 8),
    view("figure", 15.6, 4.4, 315, -4), view("brit", 11.2, 0.9, 285, -4), view("stairs", 11.4, 6.6, 15, 0), view("stairs_down", 9.1, -4.5, 180, -30, 6.6), view("board", 10.6, 3.6, 176, -20),
    view("irons", 1.0, 7.0, 180, -20), view("line_end", 7.4, 10.2, 235, -10), view("hat", 3.6, 7.9, 155, -45), view("back", 0.5, 9.9, 0, 2), view("east", 8, 10.2, 265, 0), view("crockery", 6.4, 7.6, 335, -30),
    view("pens", -8.6, 6.8, 60, -18), view("bottle", -0.8, 10.7, 10, -50),
]
