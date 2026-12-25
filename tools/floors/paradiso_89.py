"""89, Venus: a rose from within, with an instrument of strings in the middle and the souls in rings above it."""
import math

from finale_kit import *


def bowl(r):
    return 0.0045 * max(r - 3.0, 0) ** 2


def build():
    ground = look(89, [{"model": "d89_floor", "rock": "hotel_marble_white", "shader": "res://game/props/finale/paradiso/d89_floor.gdshader"}],
                  above=("#c49ad8", 0.42), below=("#d86050", 0.26), key_a={"at": [0, 27, -3], "reach": 75, "color": "#ffd8b4", "energy": 1.0},
                  key_b={"at": [0, 9, 0], "reach": 48, "color": "#ff9a78", "energy": 0.6},
                  fog={"color": "#6a3f86", "density": 0.0035, "energy": 0.8}, air="#16244d", sky="res://game/props/finale/paradiso/d89_sky.gdshader", glow=0.5, exposure=0.94)

    def on(degrees, r):
        a = math.radians(degrees) # From north by east.
        return round(math.sin(a) * r, 3), round(-math.cos(a) * r, 3)

    def stand(id, kind, degrees, r, turn=0.0, **more): # It faces the middle, but for `turn`.
        x, z = on(degrees, r)
        return P(id, kind, x, z, (-degrees + turn) % 360, round(bowl(r), 3), **more)

    things = [stand("songbook", "d89_songbook", 128, 12.0, 60), stand("wheel", "d89_wheel", 62, 13.5, 12), stand("doves", "d89_doves", 298, 13.5), stand("conch", "d89_conch", 232, 12.0, -60),
              stand("canto_8", "finale_canto", 155, 19.0, 60, part="paradiso", canto=8), stand("canto_9", "finale_canto", 205, 19.0, -60, part="paradiso", canto=9)]

    def seen(name, degrees, r, yaw, pitch, up=1.67, **more):
        return (name, on(degrees, r), yaw, pitch, bowl(r) + up, more)

    def toward(degrees, r, far, pitch, name, side=0, up=1.67, **more):
        x, z = on(degrees, r)
        ex, ez = on(degrees + side, r - far)
        return (name, (ex, ez), math.degrees(math.atan2(ex - x, ez - z)), pitch, bowl(math.hypot(ex, ez)) + up, more)

    done = {"done": True}
    looks(89, seen("start", 180, 24.4, 0, 9), seen("near", 172, 9, 0, 16), seen("within", 180, 0.5, 0, 22, 1.99), seen("side", 100, 21, 75, 6), seen("up", 180, 5.5, 0, 62),
          seen("down", 200, 13, -20, -24), toward(60, 24.9, 3.4, 6, "relief"), toward(330, 24.9, 5.0, 4, "relief_b"), toward(128, 12, 0.85, -42, "book", 6), toward(62, 13.5, 1.7, 0, "wheel"), toward(298, 13.5, 1.7, -4, "doves"),
          toward(232, 12, 1.0, -22, "conch", -5), toward(155, 19, 3.2, -3, "canto", 6),
          seen("done", 180, 24.4, 0, 9, **done), seen("done_within", 180, 0.5, 0, 26, 1.99, **done), seen("done_side", 130, 17, 40, 14, **done), seen("done_way", 0, 14, 0, 8, **done), seen("done_back", 0, 22, 180, 10, **done))
    kinds = {id: {"script": f"res://game/props/finale/paradiso/{id}.gd", "boxes": []} for id in ("d89_hall", "d89_strings", "d89_songbook", "d89_conch", "d89_doves", "d89_wheel")}
    level(89, 60, [], [], [ground, P("hall", "d89_hall", 0, 0), gate(89, -1, (0, 25.8), 180, round(bowl(25.8), 3)), gate(89, 1, (0, -25.8), 0, round(bowl(25.8), 3)), P("act", "d89_strings", 0, 0)] + things, [], kinds=kinds)
