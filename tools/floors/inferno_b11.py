"""B11, the whirlwind: a shaft with a ledge that winds down round it."""
import math

from finale_kit import *


def build():
    ground = look(-11, [{"model": "b11", "rock": "basement_rock", "tint": "#d8d0e4", "meters": 5, "depth": 1.2, "bright": 2.4, "shine": 0.3}], above=("#8f7fc4", 0.5), below=("#4a3a80", 0.45),
                  key_a={"at": [0, 46, 0], "reach": 90, "color": "#cdbfff", "energy": 11}, key_b={"at": [0, -14, 0], "reach": 40, "color": "#7a45e0", "energy": 5},
                  fog={"color": "#51407f", "density": 0.014, "energy": 0.75}, air="#1c1530")

    def on(degrees, out=15.25):
        a = math.radians(200 + degrees)
        return (math.cos(a) * out, math.sin(a) * out), -7 * degrees / 486, -(200 + degrees)

    def seen(name, degrees, turn, pitch, **more):
        at, y, along = on(degrees)
        return (name, at, along + 180 + turn, pitch, y + 1.67, more) # Turn 0 looks on along the ledge, 90 left, away from the drop.

    first, y0, yaw0 = on(5)
    last, y1, yaw1 = on(476)
    # The canto stands against the wall, before the first wind, and looks at whoever comes in.
    canto_at, canto_y, canto_yaw = on(27, 16.9)
    canto_yaw += 180 + 50
    a = math.radians(canto_yaw)
    before = lambda far: (canto_at[0] + math.sin(a) * far, canto_at[1] + math.cos(a) * far)
    looks(-11, ("canto", before(1.5), canto_yaw, -20, canto_y + 1.67), ("canto_far", on(12, 15.5)[0], on(12)[2] + 180 - 30, -4, on(12)[1] + 1.67), seen("start", 14, -35, 2), seen("gust", 92, -12, -2), seen("middle", 240, -80, -10), seen("up", 300, -60, 35), seen("end", 440, -10, 0))
    level(-11, 30, [], [], [ground, gate(-11, -1, first, yaw0 % 360, y0, guards=False), gate(-11, 1, last, (yaw1 + 180) % 360, y1, guards=False), P("act", "b11_wind", 0, 0),
                          P("canto_5", "finale_canto", *canto_at, canto_yaw % 360, canto_y, part="inferno", canto=5)], [],
          kinds={"b11_wind": {"script": "res://game/props/finale/inferno/b11_wind.gd", "boxes": []}})
