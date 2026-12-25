"""86, the seventh terrace: the wall of fire at night, and the garden at sunrise."""
import math

from finale_kit import *

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "finale/land"))
import p86 as land

HERE = "res://game/props/finale/purgatorio/"


def on(x, out=0.0):
    """A place on the terrace, `out` meters toward the sea."""
    a = math.asin(x / land.TURN)
    return math.sin(a) * (land.TURN + out), land.MIDDLE[1] + math.cos(a) * (land.TURN + out)


def build():
    marble = {"rock": "p86_marble", "second": "p86_smooth", "shader": HERE + "p86_rock.gdshader", "tint": "#e8dfd0", "second_tint": "#fff4e4", "meters": 4.5, "second_meters": 2.6, "bright": 1.35, "depth": 1.0, "shine": 0.05}
    ground = look(86, [{"model": "p86_terrace", "solid": False, **marble}, {"model": "p86_terrace_solid"}, {"model": "p86_stair", "solid": False, **marble}],
                  above=("#39508c", 0.42), below=("#1c1f38", 0.3),
                  key_a={"at": list(land.FLAME), "reach": 48, "color": "#ff7a2c", "energy": 13}, key_b={"sun": True, "at": land.SUN.round(4).tolist(), "color": "#ff9a5a", "energy": 0},
                  fog={"color": "#141c38", "density": 0.004, "energy": 0.8}, air="#0a1024", glow=0.8)
    a = land.START
    back = on(land.TURN * math.sin(a))
    yaw = 90 + math.degrees(a)
    way = lambda x: math.degrees(math.asin(x / land.TURN)) # How far the path has turned.
    along = lambda x, turn=0: -90 + way(x) + turn # Looking on along the terrace. Negative turns right, to the sea.
    looks(86,
          ("start", on(-38), along(-38), 4), ("along", on(-27, 0.8), along(-27, 6), 6), ("near", on(-15, 0.5), along(-15), 8), ("angel", on(-12.6, 0.4), along(-12, -25), 4), ("edge", on(-7.6, 0.0), along(-7), 10),
          ("sea", on(-30, 2.2), 200, -8), ("cliff", on(-20, 1.5), along(-20, 55), 14),
          ("hall", on(-3.6), -90, 4), ("hall_faces", on(-1.0, -0.6), -150, 6), ("beyond", on(7.0), -90, 8), ("behind", on(11.2, 0.4), 78, 10), ("stair", (17.0, 18.3), -62, 14, 4.4), ("top", (30.5, 6.0), -55, 8, 11.6))
    level(86, 60, [], [], [ground, P("scene", "p86_scene", 0, 0), P("act", "p86_fire", 0, 0), P("terrace", "p86_terrace", 0, 0),
                           gate(86, -1, back, yaw % 360, 0), gate(86, 1, (123.5, -1.0), 270, 12, bare=True)], [],
          kinds={f"p86_{kind}": {"script": HERE + f"p86_{kind}.gd", "boxes": []} for kind in ("scene", "fire", "terrace")})


if __name__ == "__main__":
    build()
