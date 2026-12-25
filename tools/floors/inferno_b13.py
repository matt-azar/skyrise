"""B13, greed: a ring-shaped hall of black rock and dull gold, under Fortune's wheel."""
import math

from finale_kit import *

HERE = "res://game/props/finale/inferno/"


def on(degrees, out):
    """Round the hall from the south, positive to the east, as in tools/finale/land/b13.py."""
    a = math.radians(degrees)
    return math.sin(a) * out, math.cos(a) * out


def build():
    land = {"rock": "basement_rock", "second": "finale_coins", "shader": HERE + "b13_rock.gdshader", "tint": "#f0e2cc", "second_tint": "#e6e2b8", "second_meters": 0.8, "depth": 0.75, "bright": 2.6, "shine": 0.07}
    ground = look(-13, [{"model": "b13", "meters": 4, **land}, {"model": "b13_high", "meters": 7, "solid": True, **land}], above=("#4a4a4c", 0.55), below=("#5a4622", 0.35),
                  key_a={"at": [0, 44, -16], "reach": 78, "color": "#ffe2b4", "energy": 19}, key_b={"at": [0, -2.4, -30.2], "reach": 34, "color": "#ffb04a", "energy": 0},
                  fog={"color": "#4a3718", "density": 0.008, "energy": 0.4}, air="#0a0704")

    looks(-13,
          # Close to somebody.
          ("by_waster", (5.06, 24.02), -110, -12, 1.7, {"fov": 52}), ("by_clerk", (-5.12, 23.87), 115, -10, 1.65, {"fov": 52}), ("by_pusher", (10.01, 21.27), 143, -16, 1.6, {"fov": 52}), ("by_keeper", (-6.74, 11.36), 45, -8, 1.7, {"fov": 52}),
          ("start", (0, 29.6), 0, 15, 3.87), ("stairs", (0.6, 25.2), 0, 12, 2.5), ("canto", (0.6, 28.6), 95, -6, 3.87), ("weight", on(5, 21.2), -80, 0), ("push", on(6, 21), -90, 2), ("east", on(60, 21.4), -30, 6),
          ("across", on(88, 20.6), 68, 8), ("people", on(47, 22.6), -70, -2), ("west", on(-80, 21.6), 20, 4), ("clerks", on(-31, 23.0), 95, 2), ("middle", (3.5, 9.5), 25, 30),
          ("meet", on(160, 21), 75, 0), ("back", (1.5, -24.5), 180, 14), ("done", on(168, 20.2), 62, -8, None, {"done": True}), ("up", (2.0, 12.5), 10, 58), ("face", on(-29.5, 23.2), -62, 0), ("scale", (0.2, 8.6), -20, 8), ("chest", (-5.9, 5.0), 50, -18), ("down", (0, -18.4), 0, -16, None, {"done": True}))
    spots = json.loads((R / "data/finale/b13.json").read_text())["spots"]
    find = [P(id, "b13_" + id.split("_")[0], x, z, yaw, y, **({"full": True} if id == "chest_full" else {})) for id, (x, y, z, yaw) in spots.items()]
    level(-13, 46, [], [], [ground, P("hall", "b13_hall", 0, 0), gate(-13, -1, (0, 31.6), 180, 2.2, stone="#35302a"), gate(-13, 1, (0, -32.4), 0, -4.9, guards=False, stone="#2c2822"),
                            P("act", "b13_weight", 0, 0), *find,
                            P("canto_7", "finale_canto", -2.35, 28.3, 90, 2.2, part="inferno", canto=7, key_a=0.4, key_b=0.0)], [],
          kinds={"b13_hall": {"script": HERE + "b13_hall.gd", "boxes": []}, "b13_weight": {"script": HERE + "b13_weight.gd", "boxes": []}, **{f"b13_{kind}": {"script": HERE + f"b13_{kind}.gd", "boxes": []} for kind in ("scale", "chest", "heap")}})
