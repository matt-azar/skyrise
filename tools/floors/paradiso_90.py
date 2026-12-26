"""90, the Sun: a clock as large as a cathedral, with twenty-four lamps in two rings."""
import math

from finale_kit import *

HERE = "res://game/props/finale/paradiso/"
WALK = 1.8 # The height of the walk round the lamps.


def on(degrees, out):
    """Round the hall from the south, positive to the east, as D90Hall counts."""
    a = math.radians(degrees)
    return math.sin(a) * out, math.cos(a) * out


def stand(id, kind, degrees, out, y=WALK, **more):
    """Something that faces the middle."""
    x, z = on(degrees, out)
    return P(id, kind, x, z, (degrees + 180) % 360, y, **more)


def build():
    ground = look(90, [], above=("#33457f", 0.55), below=("#4a2f18", 0.30), key_a={"at": [0, 30, 0], "reach": 75, "color": "#ffc983", "energy": 0.25},
                  key_b={"at": [0, 20, -22], "reach": 70, "color": "#ffb45c", "energy": 0.35}, fog={"color": "#1a2450", "density": 0.006, "energy": 0.5}, air="#0c1430", glow=0.45)

    def seen(name, degrees, out, yaw, pitch, y=WALK, eye=1.67, **more):
        return (name, on(degrees, out), yaw, pitch, y + eye, more)
    done = {"done": True}
    looks(90, seen("start", 0, 38.0, 0, 7), seen("statue", 0, 4.6, 0, 6, 0.0), seen("lamp", 188, 7.4, 6, 12, 0.0), seen("lamp_near", 194, 8.9, -8, -10, 0.0), seen("outer", 168, 15.8, 28, 14, 0.9), seen("wall", 60, 28, -62, 14),
          seen("works", 104, 30, -90, 8), seen("door", 180, 21, 0, 10, 0.9), seen("floor", 20, 25.5, 12, -30), seen("up", 0, 4, 0, 62, 0.0), seen("sun", 180, 15, 0, 38, 0.6),
          seen("start_done", 0, 38.0, 0, 7, **done), seen("middle_done", 0, 8, 0, 14, 0.0, **done), seen("lamp_done", 188, 7.4, 6, 12, 0.0, **done), seen("door_done", 180, 21, 0, 10, 0.9, **done), seen("wall_done", 60, 28, -62, 14, **done),
          seen("works_done", 104, 30, -90, 8, **done), seen("up_done", 0, 4, 0, 62, 0.0, **done), seen("sun_done", 180, 15, 0, 38, 0.6, **done), seen("back_done", 180, 25, 180, 8, **done), seen("east_done", -60, 34, 100 - 180, 8, **done),
          seen("planetary", 50, 28.4, -130, -10), seen("bell", -33, 28.5, 120, 4), seen("basin", 100, 30.0, -80, -24), seen("sundial", -94, 28.8, 94, -28), seen("desk", 214, 30.4, 34, -25), seen("desk_near", 215, 31.05, 35, -40), ("desk_read", on(215, 32 - 0.244), 35, -52, WALK + 1.406, {}), seen("statue_near", 24, 2.3, 20, 0, 0.45), seen("statue_hem", -30, 2.2, -30, -36, 0.45), seen("statue_back", 160, 2.6, 160, -8, 0.45), seen("canto", 21, 31.4, -155, -4))
    finds = [stand("planetary", "d90_planetary", 50, 30.4), stand("bell", "d90_bell", -36, 32), stand("basin", "d90_basin", 100, 32), stand("sundial", "d90_sundial", -94, 30.6), stand("desk", "d90_desk", 215, 32)] + [stand(f"sphere_{i}", "d90_sphere", a, r) for i, (a, r) in enumerate(((12.5, 28.6), (-12.5, 28.6), (62, 32.5), (-62, 32.5), (120, 32.5), (-108, 32.5)))]
    cantos = [stand(f"canto_{n}", "finale_canto", a, r, part="paradiso", canto=n) for n, a, r in ((10, 22, 34), (11, 76, 34), (12, 134, 33), (13, 240, 33), (14, 298, 34))]
    kinds = {f"d90_{kind}": {"script": HERE + f"d90_{kind}.gd", "boxes": []} for kind in ("hall", "sharing", "planetary", "bell", "basin", "sundial", "desk", "sphere")}
    level(90, 52, [], [], [ground, P("hall", "d90_hall", 0, 0), P("act", "d90_sharing", 0, 0), gate(90, -1, (0, 39.2), 180, WALK), gate(90, 1, (0, -28.25), 0, WALK), *finds, *cantos], [], kinds=kinds)
