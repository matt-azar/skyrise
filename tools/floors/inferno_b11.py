"""B11, the whirlwind: a shaft with a ledge that winds down round it, past what is left of a hall."""
import math

from finale_kit import *

HERE = "res://game/props/finale/inferno/"
# Torn cloth on the ruins: degrees along the ledge, meters from the middle, height, width, color.
CLOTHS = [(77, 14.36, 2.25, 0.6, "#8d8276"), (118, 14.36, 1.3, 0.7, "#7d6f78"), (133, 14.4, 2.6, 0.55, "#a39684"), (149, 14.36, 1.05, 0.6, "#8d8276"), (222, 14.36, 2.1, 0.7, "#a39684"), (255, 14.36, 2.9, 0.6, "#7d6f78"),
          (330, 14.36, 1.75, 0.65, "#8d8276"), (345, 14.4, 3.0, 0.6, "#a39684"), (424, 14.36, 2.7, 0.7, "#7d6f78")]


def build():
    rock = {"rock": "basement_rock", "tint": "#c9c6d2", "depth": 0.8, "shader": HERE + "b11_land.gdshader"}
    ground = look(-11, [{"model": "b11", "meters": 5, "bright": 1.25, "shine": 0.35, **rock}, {"model": "b11_ruins", "meters": 2.6, "bright": 2.6, "shine": 0.5, **rock}], above=("#7d70a0", 0.13), below=("#3f3a58", 0.2),
                  key_a={"at": [0, 46, 0], "reach": 90, "color": "#e4e0f6", "energy": 15}, key_b={"at": [0, 2, 0], "reach": 34, "color": "#d3cef2", "energy": 5},
                  fog={"color": "#4b4068", "density": 0.022, "energy": 0.5}, air="#0d0b14", glow=0.6)

    def on(degrees, out=15.25):
        a = math.radians(200 + degrees)
        return (math.cos(a) * out, math.sin(a) * out), -7 * degrees / 486, -(200 + degrees)

    def seen(name, degrees, turn, pitch, out=15.25, **more):
        at, y, along = on(degrees, out)
        return (name, at, along + 180 + turn, pitch, y + 1.67, more) # Turn 0 looks on along the ledge, 90 left, away from the drop.

    first, y0, yaw0 = on(5)
    last, y1, yaw1 = on(476)
    # The canto stands against the wall, before the first wind, and looks at whoever comes in.
    canto_at, canto_y, canto_yaw = on(27, 16.9)
    canto_yaw += 180 + 50
    a = math.radians(canto_yaw)
    before = lambda far: (canto_at[0] + math.sin(a) * far, canto_at[1] + math.cos(a) * far)
    looks(-11, ("canto", before(1.5), canto_yaw, -20, canto_y + 1.67), ("canto_far", on(12, 15.5)[0], on(12)[2] + 180 - 30, -4, on(12)[1] + 1.67), seen("start", 14, -35, 2), seen("minos", 36, 28, 8, 14.8), seen("storm", 70, -88, 8, 14.6), seen("gust", 92, -12, -2, act=["show_gust", 0]), seen("ruins", 176, -30, 4),
          seen("middle", 240, -80, -10), seen("book", 287, 42, -22, 15.6), seen("up", 300, -60, 35), seen("cloth", 338, -40, 3, 15.6), seen("end", 440, -10, 0), seen("down", 205, -95, -38, 14.5))
    book_at, book_y, _ = on(290, 17.0)
    cloths = []
    for i, (degrees, out, high, wide, color) in enumerate(CLOTHS):
        at, y, _ = on(degrees, out)
        cloths.append(P(f"cloth_{i + 1}", "b11_cloth", *at, (-20 - degrees) % 360, y + high, degrees=degrees, wide=wide, color=color))
    minos_at, minos_y, _ = on(53, 18.5)
    level(-11, 30, [], [], [ground, gate(-11, -1, first, yaw0 % 360, y0, guards=False, stone="#55505f"), gate(-11, 1, last, (yaw1 + 180) % 360, y1, guards=False, stone="#55505f"), P("act", "b11_wind", 0, 0),
                          P("canto_5", "finale_canto", *canto_at, canto_yaw % 360, canto_y, part="inferno", canto=5, stone="#5a5660", key_a=0.4, key_b=0.6), P("lovers", "b11_lovers", 0, 0), P("minos", "b11_minos", *minos_at, (-200 - 53 - 90 - 8) % 360, minos_y),
                          P("book", "b11_book", *book_at, (-200 - 290 - 90 + 12) % 360, book_y + 0.94), *cloths], [],
          kinds={f"b11_{kind}": {"script": HERE + f"b11_{kind}.gd", "boxes": []} for kind in ("wind", "lovers", "minos", "book", "cloth")})
