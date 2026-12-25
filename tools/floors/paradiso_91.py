"""Level 91, Mars: a crater of red porphyry, and over a crag in its middle two beams of white dust that cross."""
import math

from finale_kit import *

HERE = "res://game/props/finale/paradiso/"
AXIS = -4.0 # The middle of everything. These are the same as in tools/finale/land/d91.py.
TOP, CROWN, RIM = 18.0, 44.0, 5.04


def on(degrees, out):
    a = math.radians(degrees)
    return math.sin(a) * out, math.cos(a) * out + AXIS


def build():
    land = {"shader": HERE + "d91_land.gdshader", "rock": "moby_rock"}
    ground = look(91, [{"model": "d91", "meters": 7, "depth": 1.1, "bright": 1.25, "tint": "#a2281f", "second_tint": "#4a0d1f", **land},
                       {"model": "d91_steps", "meters": 3, "depth": 0.16, "shine": 0.85, "bright": 1.1, "tint": "#8c1a1c", "second_tint": "#430a1c", **land},
                       {"model": "d91_crown", "meters": 2, "depth": 0.2, "shine": 0.6, "tint": "#8c1a1c", "second_tint": "#430a1c", **land}],
                  above=("#6a3f7c", 0.5), below=("#6a1420", 0.45),
                  key_a={"at": [0, 27, AXIS], "reach": 118, "color": "#ffe6dc", "energy": 1.9}, key_b={"sun": True, "at": [-0.4, 0.3, -1], "color": "#ff5a3c", "energy": 0.8},
                  fog={"color": "#a02a26", "density": 0.0035, "energy": 0.55}, air="#2a0610", sky=HERE + "d91_sky.gdshader", glow=0.45)

    looks(91,
          ("start", (0, 54.9), 0, 9, RIM + 1.67), ("start_left", (0, 53), 38, 2, RIM + 1.67), ("foot", (0.8, 33.5), 0, 22, 1.67), ("stair", (0.9, 18.5), 0, 20, 9.6),
          ("cross", (0.6, 1.8), 4, 8, TOP + 1.67), ("within", (0, -3.8), -78, 8, TOP + 1.67), ("back_down", (0, -1.0), 180, -14, TOP + 1.67), ("east", (-26, 14), -52, 16, 1.67),
          ("giant", (24, 16), -128, 18, 1.67), ("north", (-14, -30), 200, 14, 1.67), ("crag", (24, -20), 60, 8, 1.67),
          ("florence", (13.2, 23.4), -52, -28, 1.67), ("horn", (-27.3, 1.8), 62, -14, 1.67), ("sword", (4.2, -28.6), 28, -4, 1.67), ("bread", (-13.8, 13.0), 134, 14, 1.67),
          ("top", (0, -6.6), 180, -24, CROWN + 1.67, {"done": True}), ("top_gate", (0, -5.3), 0, 4, CROWN + 1.67, {"done": True}), ("done", (4, 50.5), 6, 11, 4.6 + 1.67, {"done": True}), ("done_side", (31, -4), 90, 26, 1.67, {"done": True}))
    c14 = (-3.3, 52.7)
    level(91, 60, [], [], [
        ground, P("act", "d91_mars", 0, 0), P("company", "d91_company", 0, 0),
        gate(91, -1, (0, 56), 180, RIM), gate(91, 1, (0, -9.7), 0, CROWN),
        P("florence", "d91_thing", 15, 22, 0, what="florence"), P("horn", "d91_thing", -29.4, 0.6, 70, what="horn"), P("sword", "d91_thing", 3, -31, 160, what="sword"), P("bread", "d91_thing", -16.5, 15.5, 100, what="bread"),
        P("canto_14", "finale_canto", *c14, 66, RIM, part="paradiso", canto=14),
        P("canto_15", "finale_canto", 18.3, 24.6, -35, part="paradiso", canto=15),
        P("canto_16", "finale_canto", 29.5, -4, -90, part="paradiso", canto=16),
        P("canto_17", "finale_canto", -19.5, 20.6, 140, part="paradiso", canto=17),
        P("canto_18", "finale_canto", -6.0, -31.5, 0, part="paradiso", canto=18)], [],
          kinds={f"d91_{kind}": {"script": HERE + f"d91_{kind}.gd", "boxes": []} for kind in ("mars", "company", "thing")})
