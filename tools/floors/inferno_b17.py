"""B17, Malebolge: ditches round a well, bridges over them, and the road of the hypocrites."""
import math

from finale_kit import *

HERE = "res://game/props/finale/inferno/"


def on(degrees, out):
    """Round the well from the south, positive to the east, as in tools/finale/land/b17.py."""
    a = math.radians(degrees)
    return math.sin(a) * out, math.cos(a) * out


def build():
    land = {"rock": "deep_rock", "second": "basement_rust", "shader": HERE + "b17_rock.gdshader", "tint": "#c9ccd2", "second_tint": "#d9a244", "second_meters": 1.4, "depth": 0.8, "second_depth": 0.7, "second_roughness": 0.45, "bright": 2.7, "shine": 0.035}
    ground = look(-17, [{"model": "b17_cliff", "meters": 6, **land}, {"model": "b17_bridges", "meters": 5, **land}, {"model": "b17_road", "meters": 4, **land}, {"model": "b17_far", "meters": 12, **land}],
                  above=("#7e8ca2", 0.11), below=("#4a3a30", 0.12), key_a={"at": [-70, 60, -62], "reach": 330, "color": "#d3deee", "energy": 7.5}, key_b={"at": [30, 6, 30], "reach": 46, "color": "#ffcf8c", "energy": 1.7},
                  fog={"color": "#565b64", "density": 0.0042, "energy": 0.32, "sky": 0.35}, air="#14161a", sky=HERE + "b17_sky.gdshader")

    def at(name, degrees, out, look_at, pitch, floor, **more):
        """Stands on the ground at a height, and looks toward another place given in the same way."""
        x, z = on(degrees, out)
        tx, tz = on(*look_at)
        return (name, (x, z), math.degrees(math.atan2(x - tx, z - tz)), pitch, floor + 1.67, more)

    looks(-17,
          at("start", -21, 100.4, (0, 0), -15, 14), at("ledge", -20.6, 98.6, (6, 40), -24, 14), at("ramp", -9, 101, (2, 60), -10, 6), at("bank", 0, 99, (0, 0), -9, 0), at("whips", -0.62, 92.5, (-20, 92), -24, -0.1), at("whips_east", 0.62, 91, (22, 93), -16, -0.3),
          at("filth", 0, 81, (14, 81), -24, -2.8), at("holes", -0.8, 70, (-16, 70), -26, -5.2), at("turned", 0.95, 59.4, (17, 58.6), -25, -8.6), at("pitch", 0, 47, (-22, 46), -14, -11.1), at("pitch_down", 0, 45, (10, 46), -34, -11.6), at("broken", 0, 38, (16, 32), -12, -13.6), at("behind", 0, 40, (0, 80), 12, -13.6),
          at("cloak", 8, 35.6, (18, 34.6), -10, -16), at("throat", 16, 32, (26, 32), -4, -18.5), at("road", 32, 32, (46, 33), -3, -18.5), at("staked", 40.6, 32.6, (45, 35.4), -14, -18.5), at("over", 51, 28.6, (66, 15), -24, -17.9), at("snakes", 54, 27.9, (72, 23), -36, -17.7),
          at("ruin", 60, 32, (71, 26), 4, -18.4), at("ridge", 72, 27.6, (72, 0), -12, -16.9), at("flames", 72, 17, (100, 15), -20, -21.6), at("well", 72, 14, (72, 0), 6, -22.9), at("giants", 44, 12.6, (232, 6), 10, -23.2), at("back_up", 72, 11.6, (68, 60), 8, -23.2), at("bertran", 88, 13, (96, 11), -4, -23.2),
          at("done", 72, 15, (72, 0), -4, -22.2, done=True), at("road_done", 26, 32, (12, 33), 0, -18.5, done=True))

    def stone(canto, degrees, out, y, turn=0, **more):
        x, z = on(degrees, out)
        return P(f"canto_{canto}", "finale_canto", x, z, (degrees + turn) % 360, y, part="inferno", canto=canto, stone="#70757d", **more)

    gx, gz = on(-21, 101.6)
    ex, ez = on(72, 8.3)
    horn, loose, flake, bertran = on(-3.0, 53.6), (1.08, 47.6), on(33.5, 34.0), on(97, 11.6)
    ux, uz = on(63, 16.6)
    level(-17, 60, [], [], [ground, P("pit", "b17_pit", 0, 0), P("monks", "b17_monks", 0, 0), *footed(gate(-17, -1, (gx, gz), 159, 14, stone="#5f636b")), gate(-17, 1, (ex, ez), 72, -23.2, guards=False, stone="#666a72"), P("act", "b17_cloak", 0, 0),
                            stone(18, 2.1, 98.4, 0, -12), stone(19, 2.5, 74.9, -4.8, -14), stone(20, -3.0, 63.2, -7.8, 14), stone(21, 3.3, 52.9, -10.8, -14), stone(22, -4.2, 38.4, -13.6, 14), stone(23, 27, 35.6, -18.5, -40), stone(24, 58, 35.4, -18.5, -40),
                            stone(25, 79.5, 20.2, -20.6, -8, key_b=0.3), stone(26, 64.5, 20.2, -20.6, 8, key_b=0.3), stone(27, 56, 11.0, -23.2, key_b=0.2), stone(28, 88, 11.0, -23.2, key_b=0.2), stone(29, 37, 11.0, -23.2, key_b=0.2), stone(30, 112, 11.0, -23.2, key_b=0.0),
                            P("horn", "b17_find", *horn, 30, -10.78, what="horn"), P("loose_stone", "b17_find", *loose, 0, -10.72, what="stone"), P("flake", "b17_find", *flake, (33.5 + 180) % 360, -17.1, what="flake"),
                            P("ulysses", "b17_ulysses", ux, uz, 63, -28.0), P("bertran", "b17_lantern", *bertran, 97, -23.29)], [],
          kinds={"b17_find": {"script": HERE + "b17_finds.gd", "boxes": []}, **{f"b17_{kind}": {"script": HERE + f"b17_{kind}.gd", "boxes": []} for kind in ("pit", "monks", "cloak", "ulysses", "lantern")}})
