"""93, Saturn: a round cloister in pale gold light, and a ladder whose top can't be seen."""
import math

from finale_kit import *

HERE = "res://game/props/finale/paradiso/"
TOP = 230.0 # The crown, where the ladder ends. Also in d93_hall.gd.


def on(degrees, out):
    """Round the hall from the south, positive to the east."""
    a = math.radians(degrees)
    return math.sin(a) * out, math.cos(a) * out


def build():
    ground = look(93, [], above=("#ffedcb", 0.80), below=("#e6b878", 0.62), air="#e8cf9c",
                  key_a={"sun": True, "at": [-0.52, 0.62, -0.70], "color": "#ffe6b4", "energy": 1.1},
                  fog={"color": "#f0c67f", "density": 0.0030, "energy": 1.25, "sky": 0.0}, sky=HERE + "d93_sky.gdshader", exposure=1.0, glow=0.45)
    up = {"done": True}
    looks(93,
          ("start", (0, 24.3), 0, 7), ("hall", (1.6, 18.6), 4, 16), ("foot", (0.9, 3.4), 14, 20), ("gaze", (0.5, 5.2), 4, 62), ("floor", (-6.5, 12.0), -40, -28), ("walk", on(52, 23.6), 142, 3),
          ("niche", on(-30, 22.9), 151, 2), ("spring", (26.2, 1.0), -58, -16), ("rule", (-26.3, 0.35), 78, -34), ("bell", (1.6, -17.5), 12, 10), ("canto", (-0.4, 21.3), 38, -8), ("wheel", (3.0, 8.6), -20, 2),
          ("rungs", (0.0, 0.70), 0, 14, 5.0), ("hands", (0.0, 0.64), 0, 6, 6.6, {"as_player": True}), ("hands_down", (0.0, 0.64), 0, -40, 14.0, {"as_player": True}), ("high", (0.3, 0.9), 0, -48, 34.0), ("rings", (0.0, 0.7), 12, -14, 62.0), ("down", (0.6, 0.8), 30, -62, 88.0), ("light", (0.0, 0.9), 0, 58, 120.0), ("eye", (0.0, 1.5), 0, 60, 205.0),
          ("top", (0.0, -5.2), 0, 3, TOP + 1.67, up), ("crown", (9.6, 7.6), 52, -3, TOP + 1.67, up), ("back", (0.0, -4.95), 180, -56, TOP + 1.67, up), ("zenith", (2.0, -7.0), 160, 74, TOP + 1.67, up), ("saint", (-1.5, -8.2), -52, -8, TOP + 1.67, up))
    things = {"d93_hall": "hall", "d93_climb": "climb", "d93_wheel": "wheel", "d93_bell": "bell", "d93_spring": "spring", "d93_rule": "rule"}
    level(93, 260, [], [], [ground, P("hall", "d93_hall", 0, 0), gate(93, -1, (0, 25.25), 180), gate(93, 1, (0, -12.4), 0, TOP),
                            P("act", "d93_climb", 0, 0), P("wheel", "d93_wheel", 4.6, 4.2, -20), P("bell", "d93_bell", 0, -21.85, 0), P("spring", "d93_spring", 27.70, 0, -90), P("rule", "d93_rule", -27.0, 0, 90),
                            P("canto_21", "finale_canto", -2.7, 18.9, 28, part="paradiso", canto=21, key_a=0.3, key_b=0.3, ink="#ffe3a4"), P("canto_22", "finale_canto", -7.0, -7.4, 48, TOP, part="paradiso", canto=22, key_a=0.3, key_b=0.3, ink="#ffe3a4")], [],
          kinds={kind: {"script": HERE + kind + ".gd", "boxes": []} for kind in things})
