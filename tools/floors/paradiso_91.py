"""Level 91, Mars: a crater of red porphyry, and over a crag in its middle two beams of white dust that cross."""
import math

from finale_kit import *

HERE = "res://game/props/finale/paradiso/"
AXIS = -4.0 # The middle of everything. These are the same as in tools/finale/land/d91.py.
TOP, CROWN, RIM = 18.0, 68.0, 5.04


def on(degrees, out):
    a = math.radians(degrees)
    return math.sin(a) * out, math.cos(a) * out + AXIS


def build():
    land = {"shader": HERE + "d91_land.gdshader", "rock": "moby_rock"}
    ground = look(91, [{"model": "d91", "meters": 4.5, "depth": 1.7, "bright": 2.0, "tint": "#93352c", "second_tint": "#46122a", **land},
                       {"model": "d91_steps", "meters": 3, "depth": 0.16, "shine": 0.85, "bright": 1.1, "tint": "#8c1a1c", "second_tint": "#430a1c", **land},
                       {"model": "d91_crown", "meters": 2, "depth": 0.2, "shine": 0.6, "bright": 1.6, "gold": "#ffc268", "tint": "#a02420", "second_tint": "#5a1024", **land},
                       {"model": "d91_crown_top", "meters": 2, "depth": 0.1, "shine": 0.7, "bright": 1.6, "gold": "#ffc268", "tint": "#a02420", "second_tint": "#5a1024", **land}],
                  above=("#6a56b0", 1.0), below=("#6a1834", 0.55),
                  key_a={"at": [0, 27, AXIS], "reach": 118, "color": "#ffe6dc", "energy": 3.7}, key_b={"sun": True, "at": [-0.4, 0.3, -1], "color": "#ff6a48", "energy": 0.65},
                  fog={"color": "#a02a26", "density": 0.0035, "energy": 0.55}, air="#2a0610", sky=HERE + "d91_sky.gdshader", glow=0.45)

    looks(91,
          ("start", (0, 54.9), 0, 13, RIM + 1.67), ("start_left", (0, 53), 38, 2, RIM + 1.67), ("foot", (0.8, 33.5), 0, 22, 1.67), ("stair", (0.9, 18.5), 0, 20, 9.6),
          ("cross", (0.6, 1.8), 4, 8, TOP + 1.67), ("within", (0.5, -3.4), 28, 0, TOP + 1.6, {"as_player": True}), ("within_south", (0, -4.2), 180, -10, TOP + 1.6, {"as_player": True}), ("own", (1.5, 0.6), -62, 6, TOP + 1.67, {"done": True}), ("back_down", (0, -1.0), 180, -14, TOP + 1.67), ("east", (-26, 14), -52, 16, 1.67),
          ("giant", (24, 16), -128, 18, 1.67), ("north", (-14, -30), 200, 14, 1.67), ("crag", (24, -20), 60, 8, 1.67),
          ("florence", (13.6, 23.3), -48, -30, 1.67), ("horn", (-27.3, 1.8), 62, -14, 1.67), ("sword", (4.2, -28.6), 28, -4, 1.67), ("bread", (-13.4, 17.4), 62, 16, 1.67),
          ("lifted", (0, -4), 200, -30, 46, {"done": True}), ("lifted_up", (0, -4), 0, 70, 50, {"done": True}), ("top", (0, -6.0), 180, -38, CROWN + 1.67, {"done": True}), ("top_gate", (0.8, -5.9), 0, 4, CROWN + 1.67, {"done": True}), ("done", (4, 50.5), 6, 11, 4.6 + 1.67, {"done": True}), ("done_side", (27, 6), 74, 24, 1.67, {"done": True}))
    c14 = (-3.3, 52.7)
    level(91, 60, [], [], [
        ground, P("act", "d91_mars", 0, 0), P("company", "d91_company", 0, 0),
        gate(91, -1, (0, 56), 180, RIM), gate(91, 1, (0, -9.0), 0, CROWN),
        P("florence", "d91_thing", 15, 22, 0, what="florence"), P("horn", "d91_thing", -29.4, 0.6, 70, what="horn"), P("sword", "d91_thing", 3, -31, 160, what="sword"), P("bread", "d91_thing", -16.5, 15.5, 100, what="bread"),
        P("canto_14", "finale_canto", *c14, 66, RIM, part="paradiso", canto=14),
        P("canto_15", "finale_canto", 18.3, 24.6, -35, part="paradiso", canto=15),
        P("canto_16", "finale_canto", 29.5, -4, -90, part="paradiso", canto=16),
        P("canto_17", "finale_canto", -19.5, 20.6, 140, part="paradiso", canto=17),
        P("canto_18", "finale_canto", -6.0, -31.5, 0, part="paradiso", canto=18)], [],
          kinds={f"d91_{kind}": {"script": HERE + f"d91_{kind}.gd", "boxes": []} for kind in ("mars", "company", "thing")})
