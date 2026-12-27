"""82, wrath: smoke, and at the heart of it a great knot."""
from finale_kit import *

SUN = [0.74, 0.60, 0.40] # The same as in tools/finale/land/p82.py.
KNOT = [-2.5, 3.5, -16.0]
MARBLE = {"rock": "hotel_marble_cream", "shader": "res://game/props/finale/purgatorio/p82_marble.gdshader", "second": "reststop_grass", "tint": "#f1f1f2"}
HEAVENS = {"sea": -120, "high": "#2c5fa6", "middle": "#6a9fcb", "low": "#cfdde2", "band": "#ffe2b8", "band_bright": 0.25, "band_high": 0.12, "bright": 1.15,
           "sun_way": SUN, "sun_color": "#fff0d2", "sun_bright": 1.0, "cirrus": 0.42, "heaps": 0.8, "heaps_high": 0.2, "cloud_light": "#fffaf2", "cloud_shade": "#8ea3bb", "water": "#0d4157", "glitter": 1.0}


def build():
    ground = look(82, [{**MARBLE, "model": "p82", "meters": 5}, {**MARBLE, "model": "p82_floor", "meters": 3.2}, {**MARBLE, "model": "p82_far", "meters": 60, "second_meters": 22, "solid": False},
                       {**MARBLE, "model": "p82_shore", "second": "greenhouse_sand", "meters": 30, "second_meters": 9, "solid": False}],
                  above=("#a9c3e4", 0.58), below=("#cbbda6", 0.42), key_a={"sun": True, "at": SUN, "color": "#fff0da", "energy": 2.35}, key_b={"at": KNOT, "reach": 24, "color": "#ff5a20", "energy": 0.55},
                  fog={"color": "#b4cbdc", "density": 0.0007, "energy": 1.0}, air="#b4cbdc", heavens=HEAVENS, glow=0.55)
    back, on = (0.0, 28.6), (-12.0, -30.0)

    def at_knot(degrees, out): # From the south by the west.
        a = math.radians(degrees)
        return KNOT[0] - math.sin(a) * out, KNOT[2] + math.cos(a) * out

    def pulls(name, moment, rope, pitch=8, turn=0, out=4.35, **more):
        """What the player sees while drawing out a rope."""
        degrees = rope * 360 / 7
        return (name, at_knot(degrees, out), -degrees + turn, pitch, 1.67, {"act": ["show_stage", moment, *more.pop("vision", [])], **more})

    after = {"done": True}
    looks(82, ("arrive", (0.2, 27.4), 0, 2), ("wall", (1.4, 20.0), 4, 6), ("over", (3.4, 21.0), -48, -14), ("enter", (0.9, 14.2), 4, -3), ("row", (0.85, 9.0), 6, -5), ("row_side", (1.5, 5.0), 62, -3), ("marco", (1.9, 4.6), -4, 0),
          pulls("knot", 0, 0, 14, out=6.2), pulls("pull_1", 0.45, 0, -4), ("hands", at_knot(103, 4.35), -103, -8, 1.67, {"act": ["show_stage", 2.4, -1, True], "wait": 1.5}), pulls("pull_2", 1.0, 1), pulls("vision_1", 1.0, 0, 2, 76, vision=[0], wait=2.5), pulls("pull_3", 2.5, 2), pulls("vision_3", 3.0, 2, 2, 76, vision=[2], wait=2.5),
          pulls("vision_4", 4.0, 3, 2, 76, vision=[3], wait=2.5), pulls("pull_5", 4.5, 4), pulls("pull_6", 5.4, 5), pulls("pull_7", 6.3, 6), ("free", at_knot(309, 4.35), 45, 2, 1.67, {**after, "act": ["show_stage", 7]}),
          ("view", (3.0, -34.0), 33, 3, 1.67, after), ("view_sea", (6.6, -38.4), -62, -5, 1.67, after), ("view_down", (3.0, -44.2), 24, -22, 1.67, after), ("back_after", (3.0, -26.0), 186, 4, 1.67, after), ("row_after", (1.8, -3.0), 160, -2, 1.67, after),
          ("wall_after", (0.6, 8.0), 70, 3, 1.67, after), ("gate_after", (-6.2, -25.5), 58, 8, 1.67, after), ("bench", (4.6, -35.0), -36, -22, 1.67, after), ("brazier", (-6.6, -25.0), 78, -22, 1.67, after), ("angel", (-8.2, -24.6), 72, 12, 1.67, after), ("reliefs", (-3.6, 5.0), 90, 6, 1.67, after), ("nest", (6.3, -40.1), -90, -52, 1.67, after), ("coils", (-1.0, -8.5), 12, -12, 1.67, after), ("gate_near", (-8.9, -28.8), 68, 4, 2.0, after), ("bell", (1.9, 10.6), -40, 0, 1.67, after))
    level(82, 34, [], [], [ground, heavens(), P("smoke", "p82_smoke", 0, 0), P("people", "p82_people", 0, 0), P("view", "p82_view", 0, 0), P("finds", "p82_finds", 0, 0), P("act", "p82_release", 0, 0),
                           gate(82, -1, back, 180), *footed(gate(82, 1, on, 68, 0.72)),
                           P("canto_16", "finale_canto", 3.0, 21.3, 218, part="purgatorio", canto=16), P("canto_17", "finale_canto", -6.6, -31.2, 60, part="purgatorio", canto=17), P("angel", "p82_angel", -10.9, -26.0, 75)], [],
          kinds={kind: {"script": f"res://game/props/finale/purgatorio/{kind}.gd", "boxes": []} for kind in ("p82_smoke", "p82_people", "p82_view", "p82_finds", "p82_release", "p82_angel")})
