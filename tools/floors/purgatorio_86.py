"""86, the seventh terrace: the wall of fire at night, and the garden at sunrise."""
import math

import numpy as np

from finale_kit import *

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "finale/land"))
import p86 as land

HERE = "res://game/props/finale/purgatorio/"

HIGH = 13.64 # Eyes in the garden.


def on(x, out=0.0):
    """A place on the terrace, `out` meters toward the sea."""
    a = math.asin(x / land.TURN)
    return math.sin(a) * (land.TURN + out), land.MIDDLE[1] + math.cos(a) * (land.TURN + out)


def build():
    marble = {"rock": "p86_marble", "second": "p86_smooth", "shader": HERE + "p86_rock.gdshader", "tint": "#e8dfd0", "second_tint": "#fff4e4", "meters": 4.5, "second_meters": 2.6, "bright": 1.35, "depth": 1.0, "shine": 0.05}
    garden = {**marble, "model": "p86_garden", "shader": HERE + "p86_ground.gdshader", "second": "rome_grass", "second_tint": "#6fa04c", "second_meters": 1.7, "depth": 0.8}
    ground = look(86, [{"model": "p86_terrace", "solid": False, **marble}, {"model": "p86_terrace_solid"}, {"model": "p86_stair", "solid": False, **marble}, garden],
                  above=("#5c6a8e", 0.55), below=("#1c1f38", 0.3),
                  key_a={"at": list(land.FLAME), "reach": 48, "color": "#ff7a2c", "energy": 13}, key_b={"sun": True, "at": land.SUN.round(4).tolist(), "color": "#ff9a5a", "energy": 0},
                  fog={"color": "#141c38", "density": 0.004, "energy": 0.8}, air="#101a42", glow=0.8, heavens={"sea": -360})
    a = land.START
    back = on(land.TURN * math.sin(a))
    yaw = 90 + math.degrees(a)
    way = lambda x: math.degrees(math.asin(x / land.TURN)) # How far the path has turned.
    along = lambda x, turn=0: -90 + way(x) + turn # Looking on along the terrace. Negative turns right, to the sea.
    looks(86,
          ("start", on(-38), along(-38), 4), ("along", on(-27, 0.8), along(-27, 6), 6), ("reach", on(-7.6, 0.0), along(-7), -4, None, {"act": ["reach_in"], "wait": 0.1, "as_player": True}), ("near", on(-15, 0.5), along(-15), 8), ("angel", on(-12.6, 0.4), along(-12, -25), 4), ("edge", on(-7.6, 0.0), along(-7), 10),
          ("sea", on(-30, 2.2), 200, -8), ("cliff", on(-20, 1.5), along(-20, 55), 14),
          ("jets", on(-15.6, 0.6), along(-15, 42), 14), ("hall_back", on(3.6, 1.2), 62, -6), ("hall", on(-3.6), -90, 4), ("hall_faces", on(-1.0, -0.6), -150, 6), ("beyond", on(7.0), -90, 8), ("behind", on(11.2, 0.4), 78, 10), ("stair", (17.0, 18.3), -62, 14, 4.4), ("top", (30.5, 6.0), -55, 8, 11.6),
          ("stairhead", (31.5, 4.0), -55, 4, 12.6, {"done": True}), ("morning", (39.0, 0.4), -88, 6, HIGH, {"done": True}), ("dawn", (37.5, 0.8), -86, 10, HIGH), ("matelda", (47.6, 1.4), -72, -4, HIGH, {"done": True}), ("stream", (50.4, 11.2), 20, -10, HIGH, {"done": True}), ("way", (57, 18), -84, 2, HIGH, {"done": True}), ("elders", (70, 17.8), 20, 2, HIGH, {"done": True}),
          ("creatures", (80, 17.6), -42, 4, HIGH, {"done": True}), ("car", (90.6, 9.4), -36, 4, HIGH, {"done": True}), ("griffin", (84.6, 5.4), -65, 6, HIGH, {"done": True}), ("dancers", (91.0, 12.6), -60, -2, HIGH, {"done": True}), ("tree", (101.4, 8.6), -38, 18, HIGH, {"done": True}), ("fountain", (107.6, 8.4), -118, -6, HIGH, {"done": True}),
          ("rim", (112.6, 5.6), -62, 3, HIGH, {"done": True}), ("arch", (120.2, -0.6), -88, 4, HIGH, {"done": True}), ("brink", (126.6, 2.6), -122, -18, HIGH + 0.4, {"done": True}), ("west", (62, 18.2), 92, 3, HIGH, {"done": True}), ("moon", (117.6, 1.2), -76, 9, HIGH, {"done": True}), ("canto_27", on(6.3, 0.7), -28, 0), ("water", (50.3, 8.6), -8, -30, HIGH, {"done": True}), ("shade", (87.0, 15.9), 12, -26, HIGH, {"done": True}), ("brink_north", (121.5, -4.2), -40, -6, HIGH, {"done": True}), ("back_west", (104, 7.5), 82, 6, HIGH, {"done": True}), ("grass", (54.0, 16.9), 40, -28, HIGH, {"done": True}), ("ring", (91.2, -5.8), -68, 0, HIGH, {"done": True}), ("bloom", (105.0, 2.2), -45, 12, HIGH, {"done": True, "as_player": True}), ("lady", (92.6, -0.6), -152, 8, HIGH, {"done": True}), ("foot", on(-24, -1.0), 60, -18), ("bench", (73.0, 21.6), 0, 3, 13.2, {"done": True}),
          # The tree in flower. Last, because it stays so.
          *((name, at, yaw, pitch, HIGH, {"done": True, "tell": ["p86_pageant", "show_blossom"], "wait": 1.0}) for name, at, yaw, pitch in
            (("blossom", (101.4, 8.6), -38, 18), ("blossom_under", (107.2, -0.4), -50, 40), ("blossom_far", (88.0, 13.6), -54, 9), ("blossom_ground", (106.0, 1.8), -42, -22), ("blossom_sun", (102.6, -4.6), -100, 20))))
    canto = lambda number, x, z, turn, y=0.0, **more: P(f"canto_{number}", "finale_canto", x, z, turn, y or None, part="purgatorio", canto=number, **more)
    spots = [(int(id[6:]), *spot[:3]) for id, spot in land.SPOTS.items() if id.startswith("canto")]
    stones = [canto(25, *on(-33.5, -2.0), 305, key_b=0.0), canto(26, *on(-16.2, 2.0), 205, key_b=0.0), canto(27, *on(7.4, -2.1), 325, key_b=0.0)]
    stones += [canto(number, x, z, turn, round(float(land.ground(np.array([[x, 0.0, z]]))[0]) - 0.03, 2), key_a=0.5) for number, x, z, turn in spots]
    level(86, 60, [], [], [ground, heavens(), P("scene", "p86_scene", 0, 0), P("act", "p86_fire", 0, 0), P("terrace", "p86_terrace", 0, 0), P("garden", "p86_garden", 0, 0), P("pageant", "p86_pageant", 0, 0),
                           gate(86, -1, back, yaw % 360, 0), gate(86, 1, (123.5, -1.0), 270, round(12 + land.MOUND, 2), bare=True), *stones], [],
          kinds={f"p86_{kind}": {"script": HERE + f"p86_{kind}.gd", "boxes": []} for kind in ("scene", "fire", "terrace", "garden", "pageant")})


if __name__ == "__main__":
    build()
