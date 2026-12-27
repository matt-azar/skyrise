"""B18, Cocytus: the giants, the lake of ice, Lucifer, and the cave at his feet with the elevator in it."""
import math

from finale_kit import *

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "finale"))
import b18_places as at


def build():
    data = json.loads((R / "data/finale/b18.json").read_text())
    stone = dict(rock="moby_rock", second="moby_snow", second_meters=1.8, second_depth=.7, second_roughness=.95)
    ground = look(-18, [
        {"model": "b18_well", **stone, "tint": "#8f98a6", "second_tint": "#b9cbdc", "meters": 4.5, "depth": 1.2, "bright": 1.7, "shine": .25},
        {"model": "b18_hall", **stone, "tint": "#7f8ea2", "second_tint": "#9fb6cc", "meters": 9, "depth": 1.2, "bright": 1.5, "shine": .3},
        {"model": "b18_rim", "rock": "moby_snow", "shader": "res://game/props/finale/inferno/b18_crust.gdshader"},
        {"model": "b18_cave", "rock": "moby_rock", "shader": "res://game/props/finale/inferno/b18_grotto.gdshader", "tint": "#a9a9ae", "meters": 3.1, "depth": .85, "bright": 1.7, "shine": .05}],
        above=("#33506e", .34), below=("#12202e", .5), air="#04080d", glow=.6,
        key_a={"at": list(at.KEY_A), "reach": 260, "color": "#a9cdf2", "energy": 7.5}, key_b={"at": list(at.KEY_B), "reach": 240, "color": "#7fa4c8", "energy": 2.6},
        fog={"color": "#27435e", "density": .0165, "energy": .5},
        cave={"above": ["#46598a", .42], "below": ["#6a5138", .42], "air": "#02030a", "key_a": {"at": list(at.CAVE_A), "reach": 92, "color": "#ffe0b8", "energy": 15},
              "key_b": {"at": list(at.CAVE_B), "reach": 34, "color": "#d9b48c", "energy": 1.7}, "fog": {"color": "#3a4460", "density": .006, "energy": .35}})
    gx, gy, gz = at.GATE
    horn = at.GIANTS["nimrod"]
    a = math.radians(horn[1])
    mouth = (horn[0][0] + math.sin(a) * 10.75, horn[0][2] + math.cos(a) * 10.75)
    friar = data["set"]["alberigo"]
    script = lambda name: {"script": f"res://game/props/finale/inferno/{name}.gd", "boxes": []}
    cantos = [P("canto_31", "finale_canto", 4.6, -124.6, 235, 1.05, part="inferno", canto=31), P("canto_32", "finale_canto", 8.2, -153.5, 305, -.02, part="inferno", canto=32),
              P("canto_33", "finale_canto", -3.4, -204.5, 50, -.04, part="inferno", canto=33), P("canto_34", "finale_canto", 3.4, -220.5, 310, -.04, part="inferno", canto=34)]
    props = [ground, P("lake", "b18_lake", 0, 0), P("cave", "b18_cave", 0, 0), P("act", "b18_climb", 0, 0), *footed(gate(-18, -1, (gx, gz), 180, gy, stone="#646c78")),
             P("horn", "b18_horn", *mouth, 0, horn[0][1] + 1.6), P("alberigo", "b18_tears", friar[0], friar[1], 118),
             P("line", "b18_line", 0, 2.24, 0, 3.65),
             P("glass_1", "b18_glass", 3.2, -160.5, 20, which=0), P("glass_2", "b18_glass", -1.9, -189.5, 200, which=1), P("glass_3", "b18_glass", 2.4, -218.5, 100, which=2, figure="b18_supine", deep=1.0),
             P("shards_1", "b18_shards", 6.6, -157.5, 0), P("shards_2", "b18_shards", -2.6, -186.0, 0), P("shards_3", "b18_shards", -3.2, -214.0, 0),
             ] + cantos
    kinds = {k: script(k) for k in ("b18_lake", "b18_cave", "b18_climb", "b18_horn", "b18_tears", "b18_glass", "b18_line", "b18_shards")}
    lights = [Lt("cab_door", 0, 2.1, 2.35, (.3, .3), .5, 4.5, "#ffd9a8", panel=False)]
    e = 1.67
    looks(-18,
          # Close to somebody.
          ("by_bent", (1.78, -167.22), 44, -31, 1.03, {"fov": 38}), ("by_reversed", (-0.33, -202.37), 80, -35, 1.12, {"fov": 38}), ("by_bocca", (2.78, -182.13), -31, -31, 1.1, {"fov": 38}), ("by_turned", (5.18, -190.65), 111, -31, 1.03, {"fov": 38}), ("start", (0, -123), 0, 9, gy + e), ("nimrod", (-6.5, -121.8), 40, 24, gy + e), ("ephialtes", (6.5, -128), -52, 22, .9 + e), ("antaeus", (7, -152), 62, 8, .2 + e), ("shore", (4.6, -150), 2, 2, .1 + e),
          ("ice", (4.0, -166), 12, -24), ("down", (1.0, -181), 25, -62), ("shards", (5.4, -155.4), -28, -34), ("caina", (3.2, -163), 28, -8), ("brothers", (-1.6, -170.2), 55, -28), ("ugolino", (-1.2, -194.2), 50, -24), ("alberigo", (1.9, -210.4), -50, -38),
          ("mill", (4.6, -160), 3, 6), ("middle", (.5, -190), 1, 9), ("lucifer", (0, -212), 0, 20), ("before", (0, -226), 0, 34), ("face", (0, -231), 0, 50), ("side", (12, -205), 14, 16), ("flank", (4.5, -238.5), -42, 6), ("gap", (8.4, -242.8), 48, -36),
          ("back", (0, -206), 180, 6), ("canto_31", (3.4, -125.4), 235, -12, gy + e), ("canto_34", (2.1, -219.4), 310, -14),
          ("cave_out", (-.5, 28.6), 0, 26, e, {"done": True}), ("cave_legs", (.8, 11), 180, 20, e, {"done": True}), ("cave_legs_near", (3.5, 24.5), 162, 34, e, {"done": True}), ("cave_stars", (.5, 20), 0, 52, e, {"done": True}), ("cave_brook", (4, 19.5), 60, -14, e, {"done": True}), ("cave_elevator", (1.5, 12.5), 5, 6, e, {"done": True}), ("cave_from", (0, 2.6), 180, 14, e, {"done": True}), ("cave_gap", (-.5, 28.0), 180, -30, e, {"done": True}))
    level(-18, 3.0, [room("cab", [-1.9, -1.4, 1.9, 1.3], "cathedral_flags", "pent_walnut")], elevator_core("cathedral_ashlar"), props, lights, kinds=kinds)
