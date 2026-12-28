#!/usr/bin/env python3
"""The bedding of B11, in art/models/inferno_b11_things/things.glb. Needs Blender as a module (see tools/blender/kit.py).

  tools/inferno/b11_models.py [look]

A bed's mattress is 1.5 by 1.98 m with its top at 0.56, and its head is at -Z, as in hotel_bed_double.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "reststop/models"))
sys.argv, asked = sys.argv[:1], sys.argv[1:]
import rooms
from rooms import *

SHEET = "reststop_linen #e6dccb"
SATIN = "reststop_spread #5d2340"
ROSE = "reststop_spread #9a5a62"
rooms.LINEN = SHEET


def stand_ins():
    return [box((1.52, .555, 2.0), (0, 0, 0), "#888888 r1", r=.04, steps=3), box((6, .1, 6), (0, -.095, 0), "#888888 r1")]


def drop(cloths, seconds, stiff, thick=.010, bed=True):
    held = stand_ins()
    if not bed:
        bpy.data.objects.remove(held.pop(0))
    for cloth in cloths:
        lay(cloth)
    for cloth in cloths:
        drape([cloth], held, seconds, stiff=stiff, thick=thick)
    for one in held:
        bpy.data.objects.remove(one)
    return cloths


def bed_a():
    """Pushed down and off the right side, with two pillows that were slept on."""
    under = sheet((1.47, 1.95), SHEET, (0, .563, 0), parts=(26, 34))
    lay(under)
    rumple(under, .016, .16, 6)
    cover = sheet((2.3, 2.1), SATIN, parts=(58, 54))

    def thrown(p):
        back = max(0.0, -.25 - p.z + .7 * p.x)
        x, z = p.x * .92 + .22 + .16 * back, .40 + p.z * .74 + back * 1.15
        ridge = .055 * math.sin(p.z * 14 + 1.8 * math.sin(p.x * 2.3) + 1.6 * p.x) * (.4 + .6 * math.exp(-(p.z + .3) ** 2 / .3))
        return Vector((x, .68 + ridge + .12 * min(back, .8), z))
    bend(cover, thrown)
    drop([cover], 2.0, .6)
    return [under, cover] + pillow((-.38, .575, -.70), (7, 14, 0), (.68, .46), .10, .05, 3) + pillow((.35, .575, -.72), (6, -9, 0), (.68, .46), .10, .06, 4)


def bed_b():
    """The top sheet was drawn off over the foot and lies along the floor, the way the wind goes."""
    under = sheet((1.47, 1.95), SHEET, (0, .563, 0), parts=(26, 34))
    lay(under)
    rumple(under, .018, .18, 9)
    top = sheet((1.9, 3.3), SHEET, parts=(48, 82))

    def drawn(p):
        narrow = 1 - .45 * min(1.0, max(0.0, (p.z + .4) / 2.0))
        fold = .05 * math.sin(p.x * 17 + 2 * math.sin(p.z * 1.7)) + .03 * math.sin(p.z * 9 + p.x * 4)
        z = p.z + 1.15
        high = .68 if z < 1.02 else max(.09, .68 - (z - 1.02) * 1.3)
        return Vector((p.x * narrow + .16 * math.sin(p.z * 1.3) - .1, high + fold, min(z, 1.02 + (z - 1.02) * .82)))
    bend(top, drawn)
    drop([top], 2.2, .4)
    return [under, top] + pillow((-.40, .575, -.68), (6, -12, 0), (.68, .46), .10, .055, 7) + pillow((.20, .60, -.60), (16, 38, 4), (.68, .46), .11, .03, 8)


def heap():
    """A sheet let fall on the floor."""
    cloth = sheet((1.9, 1.7), SHEET, parts=(56, 50))

    def gathered(p):
        r = math.hypot(p.x, p.z)
        return Vector((p.x * .46 + .10 * math.sin(p.z * 3.1), .20 + .13 * math.sin(p.x * 9 + 2.2 * math.sin(p.z * 2.3)) + .06 * math.sin(p.z * 7 - p.x * 2) + .20 * math.exp(-((p.x - .2) ** 2 + (p.z + .1) ** 2) * 7), p.z * .50 + .09 * math.sin(p.x * 4)))
    bend(cloth, gathered)
    drop([cloth], .9, .35, .009, False)
    return [cloth]


start()
nodes = {"bed_a": bed_a(), "bed_b": bed_b(), "heap": heap()}
for name in ("bed_a", "bed_b", "heap"):
    for one in nodes[name]:
        one.data.shade_smooth()
    shade(nodes[name], .16, .55)
if "look" in asked:
    for i, name in enumerate(nodes):
        for one in nodes[name]:
            one.location.x += i * 3
    look("/tmp/b11_things.png", (3.5, 3.2, 6.5), (3.5, .2, 0), (1600, 700), 35)
    print({k: triangles(v) for k, v in nodes.items()})
else:
    export("art/models/inferno_b11_things/things.glb", nodes, baked=True)
