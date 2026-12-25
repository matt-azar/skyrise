"""94, the Fixed Stars: a gilded band of the zodiac among the stars, and the building at its rail."""
import math

from finale_kit import *

HERE = "res://game/props/finale/paradiso/"
LANDING = 19.25 # How far out the gates stand, on landings 1.3 m above the band.


def on(degrees, out):
    """Round the ring from the south, positive to the east, as in tools/finale/p94_ring.py."""
    a = math.radians(degrees)
    return rn(math.sin(a) * out), rn(math.cos(a) * out)


def build():
    ground = look(94, [], above=("#5a78d8", 0.42), below=("#4a62c0", 0.40), key_a={"at": [6, 90, 92], "reach": 400, "color": "#ffdfae", "energy": 0.95},
                  key_b={"at": [0, -62, -115], "reach": 420, "color": "#a9bcff", "energy": 0.45}, air="#0a1233", exposure=1.12, glow=0.55)
    looks(94,
          ("arrive", (0, 18.1), 0, -5, 2.97), ("hold", (0, 10.55), 0, 1), ("tower", (0.35, 10.5), 12, -6), ("below", (-1.6, 10.5), -14, -26), ("up", (0, 11.2), 0, 34),
          ("side", on(-38, 11.4), 74, 0), ("way_on", on(-104, 11.9), 58, 2), ("north", on(180, 11.6), 180, 8), ("garden", on(12, 10.8), 184, 38), ("floor", on(-4, 11.9), 0, -48),
          ("globe", on(171, 12.6), 125, -20), ("lights", on(94, 10.8), 262, 0), ("near_light", on(104, 11.5), 277, -4), ("canto", on(-28, 11.0), 152, -4), ("river", on(8, 10.8), 36, 30),
          ("roots", (0.0, 10.4), 0, -32), ("hold_done", (0, 10.55), 0, 1, None, {"done": True}), ("arrive_done", (0, 18.1), 0, -2, 2.97, {"done": True}),
          ("river_done", on(8, 10.8), 28, 26, None, {"done": True}), ("across_done", on(-150, 11.8), -150, -2, None, {"done": True}))
    cantos = [P(f"canto_{n}", "finale_canto", *on(a, 12.98), (a + 180) % 360, None, part="paradiso", canto=n, faint=0.35) for n, a in ((22, -28), (23, -56), (24, 64), (25, 88.5), (26, 113.5), (27, -84))]
    level(94, 60, [], [], [ground, P("heaven", "d94_heaven", 0, 0), gate(94, -1, on(0, LANDING), 180, 1.3), gate(94, 1, on(-130, LANDING), 50, 1.3),
                           P("act", "d94_recognition", 0, 0), P("globe", "d94_globe", *on(180, 11.0)), P("lights", "d94_lights", 0, 0), *cantos], [],
          kinds={f"d94_{kind}": {"script": HERE + f"d94_{kind}.gd", "boxes": []} for kind in ("heaven", "recognition", "globe", "lights")})
