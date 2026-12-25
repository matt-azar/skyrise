"""83, Sloth: a track right round the mountain, and the runners in its wall. The land is tools/finale/land/p83.py."""
import math

from finale_kit import *

sys.path.insert(0, str(R / "tools/finale/land"))
import p83

MARBLE = "res://game/props/finale/purgatorio/%s.gdshader"


def on(angle, out=36.2):
    a = math.radians(angle)
    return math.cos(a) * out, -math.sin(a) * out


def high(angle):
    return float(p83.height(angle))


def build():
    rock = {"rock": "hotel_marble_cream", "second": "reststop_grass", "tint": "#f2f0ec", "meters": 7.5, "depth": 1.3}
    models = [{"model": "p83", **rock, "shader": MARBLE % "purgatorio_marble", "solid": False},
              {"model": "p83_far", **rock, "meters": 24, "second_meters": 14, "shader": MARBLE % "purgatorio_marble", "solid": False},
              {"model": "p83_track", "rock": "hotel_marble_white", "second": "reststop_grass", "tint": "#fdf6ea", "bright": 1.0, "meters": 2.6, "shader": MARBLE % "p83_track", "solid": False},
              {"model": "p83_frieze", "rock": "hotel_marble_white", "tint": "#fdf6ea", "bright": 1.1, "meters": 2.2, "shader": MARBLE % "p83_frieze", "solid": False},
              {"model": "p83_solid"}]
    noon = p83.way_to(p83.SUN, 0.0).round(4).tolist()
    moon = p83.way_to(p83.MOON, 1.0).round(4).tolist()
    ground = look(83, models, above=("#a9cbf2", 0.8), below=("#cfc4ae", 0.55), key_a={"sun": True, "at": noon, "color": "#fff1da", "energy": 2.5}, key_b={"sun": True, "at": moon, "color": "#ffeccd", "energy": 0.0},
                  fog={"color": "#b9d3e8", "density": 0.0011, "energy": 0.9}, air="#5b96d3", glow=0.6, exposure=1.3,
                  heavens={"sea": -180, "sun_way": noon, "moon_way": moon})
    props = [ground, heavens(), gate(83, 1, on(p83.GATE_ON, 32.75), p83.GATE_ON + 90 - 360), gate(83, -1, on(p83.GATE_BACK, 32.75), p83.GATE_BACK + 90 - 360),
             P("act", "p83_lap", 0, 0), P("growth", "p83_growth", 0, 0)]

    def stone(canto, angle, out, turn):
        x, z = on(angle, out)
        props.append(P(f"canto_{canto}", "finale_canto", x, z, (angle + turn) % 360, high(angle), part="purgatorio", canto=canto))
    # Facing whoever comes along: a stone looks along +Z of its yaw, and one runs toward the yaw of `angle`.
    stone(17, 309.5, 43.0, -90), stone(18, 5.5, 38.4, -28), stone(19, 199.5, 38.4, -28)

    def find(what, angle, out, turn, **more):
        x, z = on(angle, out)
        props.append(P(f"find_{what}", "p83_find", x, z, (angle + turn) % 360, high(angle), what=what))
    # The runner's way is the yaw of `angle` + 180, out to sea `angle` + 90 and toward the wall `angle` - 90.
    find("start", 323.6, 36.2, 180), find("dial", 325.5, 41.9, 90), find("spout", 91, 41.2, -90), find("shell", p83.NICHE, 31.75, 90)
    find("post", 242, 38.9, -90 + 35), find("goal", 298.6, 39.2, -90 + 30)

    def seen(name, angle, turn, pitch, out=36.2, eye=1.67, **more):
        """Turn 0 looks on along the track, 90 at the wall, -90 out to sea. P83Lap shows the hour of the place."""
        at = on(angle, out)
        return (name, at, angle + turn, pitch, high(angle) + eye, more)
    views = [seen("start", 317, 0, 0), seen("line", 325, 14, -8, 37.4), seen("wall", 338, 52, 2, 37.6), seen("bridge", 10, 4, -3, 36.6),
             seen("steps", 40, 8, 1, 37), seen("pines", 74, -4, 1, 36.4), seen("columns", 121, 14, 1, 36.2), seen("bars", 141, 62, 0, 38.0),
             seen("sunset", 168, -10, 0, 36.6), seen("west", 160, -62, -1, 37.4), seen("dial", 322, -56, -16, 40.4), seen("spout", 90.4, -78, -8, 38.7), seen("shell", 191.5, 62, -6, 34.6), seen("runner", 98, 118, 1, 34.6), seen("lip", 206, -6, 3, 36.8), seen("dusk", 246, -14, 2, 35.6), seen("finish", 284, -12, 1, 36.6),
             seen("sea", 330, -96, -22, 39.4), seen("ribbon", 294, 18, 1, 38.4, act=["show_finish"], wait=1.2), seen("looking", 303, 214, 1, 35.0), seen("moon", 296, -58, 4, 36, done=True), seen("rest", 292, -4, 1, 37.4, done=True), seen("cape", 306, -14, -2, 38.4, done=True), seen("gate", 300, 50, 2, 37.8, done=True)]
    looks(83, *views)
    kinds = {name: {"script": f"res://game/props/finale/purgatorio/{name}.gd", "boxes": []} for name in ("p83_lap", "p83_growth", "p83_find")}
    level(83, 40, [], [], props, [], kinds=kinds)
