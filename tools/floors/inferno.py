#!/usr/bin/env python3
"""The Inferno, B10 to B18: nine levels under the basement.

  tools/floors/inferno.py && scripts/generate
"""
from finale_kit import *

PLAIN = "#3c3a39 r0.95", "#4a4745 r0.95", "#1c1b1b r1.0", "#ff9a5c"



def b11():
    """The whirlwind: a shaft with a ledge that winds down round it."""
    ground = look(-11, [{"model": "b11", "rock": "basement_rock", "tint": "#8d8794", "meters": 5, "depth": 1.4}], above=("#3a3350", 0.35), below=("#1a1426", 0.3),
                  key_a={"at": [0, 34, 0], "reach": 60, "color": "#b9a6ff", "energy": 5}, key_b={"at": [0, -14, 0], "reach": 40, "color": "#6a3fd0", "energy": 3},
                  fog={"color": "#3b2f5c", "density": 0.018, "energy": 0.7}, air="#0b0814")

    def on(degrees, out=15.25):
        a = math.radians(200 + degrees)
        return (math.cos(a) * out, math.sin(a) * out), -7 * degrees / 486, -(200 + degrees)

    def seen(name, degrees, turn, pitch, **more):
        at, y, along = on(degrees)
        return (name, at, along + 180 + turn, pitch, y + 1.67, more) # Turn 0 looks on along the ledge, 90 left, away from the drop.

    first, y0, yaw0 = on(5)
    last, y1, yaw1 = on(476)
    looks(-11, seen("start", 14, -35, 2), seen("gust", 92, -12, -2), seen("middle", 240, -80, -10), seen("up", 300, -60, 35), seen("end", 440, -10, 0))
    level(-11, 30, [], [], [ground, gate(-11, -1, first, yaw0 % 360, y0), gate(-11, 1, last, (yaw1 + 180) % 360, y1), P("act", "b11_wind", 0, 0)], [],
          kinds={"b11_wind": {"script": "res://game/props/finale/inferno/b11_wind.gd", "boxes": []}})


LEVELS = {-11: b11}

if __name__ == "__main__":
    for number in range(-10, -19, -1):
        if number in LEVELS:
            LEVELS[number]()
        else:
            plain(number, *PLAIN)
