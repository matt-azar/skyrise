#!/usr/bin/env python3
"""The doors of Evening Acres: a painted front door, a stained one for the rooms, their casing and their hardware.

  blender-python tools/suburb/models/doors.py [picture.png]

A door's hinge is at x = 0 and it is a meter wide; the scripts scale the leaf and place the hardware.
"""
from parts import *

T = .045


def leaf(w, h, rows, finish, stile=.115, deep=.026):
    """Stiles, rails and raised panels, the same on both sides. `rows` are the panels' (bottom, top)."""
    def give(thing, along):
        return wood(thing, finish, along) if isinstance(finish, tuple) else thing
    paint_ = "#ffffff r0.4"
    made = []
    for x in (stile / 2, w - stile / 2):
        made.append(give(box((stile, h, T), (x, 0, 0), paint_, r=.0025, steps=1), "y"))
    edges = [0] + [q for row in rows for q in row] + [h]
    for low, high in zip(edges[::2], edges[1::2]):
        made.append(give(box((w - 2 * stile + .001, high - low, T - .001), (w / 2, low, 0), paint_, r=.0025, steps=1), "x"))
    half = (w - 3 * stile) / 2
    for low, high in rows:
        made.append(give(box((stile, high - low + .001, T - .001), (w / 2, low, 0), paint_, r=.0025, steps=1), "y"))
        for side in (-1, 1):
            x = w / 2 + side * (stile + half) / 2
            made.append(give(box((half + .004, high - low + .004, .014), (x, low - .002, 0), paint_), "y"))
            for face in (0, 180):
                field = frame_round(half, high - low, 0, 0, [(0, .0215), (.004, .0215), (.01, .0165), (.012, .0075), (.02, .0072), (.048, .016), (.05, .0175)], paint_, filled=True)
                field.matrix_world = Matrix.Translation(game(x, (low + high) / 2, 0)) @ turned(0, face, 0)
                bpy.context.view_layer.update()
                made.append(give(field, "y"))
    return made


def knobs(w, finish=BRASS, y=1.0, lock=True):
    """A round knob on each side, with its rose, the latch in the edge and a keyhole or a bolt above."""
    made, x = [], w - .068
    for face, z in ((90, T / 2), (-90, -T / 2)):
        made.append(lathe([(0, 0), (.033, 0), (.033, .002), (.03, .0055), (.024, .007), (.02, .0085), (.0125, .011), (.0105, .02), (.0115, .028), (.02, .0335), (.0265, .041), (.0285, .049), (.0265, .057), (.02, .0625), (.0115, .0645), (.0105, .0635), (0, .0635)], finish, (x, y, z), (face, 0, 0), sides=28))
        if lock:
            made.append(lathe([(.026, 0), (.026, .004), (.0225, .008), (.0125, .0085), (.0125, .0115), (0, .012)], finish, (x, y + .16, z), (face, 0, 0), sides=24))
            made.append(box((.0022, .009, .001), (x, y + .1555, z + math.copysign(.0121, z)), DARK) if z > 0 else box((.008, .026, .012), (x, y + .147, z - .016), finish, r=.003))
        else:
            made.append(box((.0025, .011, .001), (x, y - .0055, z + math.copysign(.0645, z)), DARK))
        for side in (-1, 1):
            made.append(screw((x + side * .0265, y, z + math.copysign(.0045, z)), finish, .0028, (face, 0, 0)))
    made.append(box((.002, .057, .025), (w, y - .0285, 0), finish, r=.0005, steps=1))
    made.append(box((.011, .02, .013), (w + .004, y - .01, 0), finish, r=.003))
    return made


def hinges(h, finish=BRASS):
    made = []
    for y in (.18, h / 2, h - .24):
        for side in (1,):
            made.append(lathe([(0, -.004), (.003, -.004), (.0045, -.001), (.0055, 0), (.0055, .089), (.0045, .09), (.003, .093), (0, .093)], finish, (-.004, y, side * (T / 2 + .003)), sides=10))
            made += [lathe([(.0059, 0), (.0059, .001)], DARK, (-.004, y + .0178 * k, side * (T / 2 + .003)), sides=10) for k in range(1, 5)]
    return made


def casing(w, h, z, finish=TRIM, wide=.07):
    """Molding round three sides of an opening, on a wall that faces +z."""
    outline = [(0, 0), (0, .009), (.006, .012), (.012, .0135), (.03, .0145), (.045, .018), (.06, .0185), (.066, .016), (.07, .013), (.07, 0)]
    outline = [(a * wide / .07, d) for a, d in outline]
    path = [((-w / 2, 0, z), (-1, 0, 0)), ((-w / 2, h, z), (-1, 1, 0)), ((w / 2, h, z), (1, 1, 0)), ((w / 2, 0, z), (1, 0, 0))]
    made = molding([(at, out, (0, 0, 1)) for at, out in path], outline, finish)
    return made


def front():
    start()
    w, h = .94, 2.085
    rows = [(.22, .80), (.94, 1.42), (1.54, 1.94)]
    door = shade(leaf(w, h, rows, "#ffffff"), .05, .55)
    metal = knobs(w) + hinges(h)
    # A letter slot, a peephole and a kick plate.
    for face, z in ((0, T / 2), (180, -T / 2)):
        s = 1 if z > 0 else -1
        metal.append(box((.25, .062, .004), (w / 2, .84, z + s * .002), BRASS, r=.0015, steps=1))
        metal.append(box((.2, .036, .005), (w / 2, .853, z + s * .004), BRASS, r=.002))
        metal += [screw((w / 2 + k * .114, .871, z + s * .004), BRASS, .0035, (90 * s, 0, 0)) for k in (-1, 1)]
        metal.append(box((w - .1, .17, .0016), (w / 2, .025, z + s * .0008), BRASS, r=.0005, steps=1))
        metal += [screw((w / 2 + a * .4, .04 + c * .14, z + s * .0016), BRASS, .003, (90 * s, 0, 0)) for a in (-1, 0, 1) for c in (0, 1)]
    metal.append(lathe([(.011, 0), (.011, .003), (.008, .005), (.006, .003), (0, .003)], BRASS, (w / 2, 1.48, T / 2), (90, 0, 0), sides=16))
    shade(metal, .03, .4)
    # The bell: a plate with a lit button.
    plate = [cut_out(rounded(.055, .11, .012), .008, BRASS, (0, 0, .004), r=.002), lathe([(.018, 0), (.018, .004), (.0145, .006), (.0135, .004)], BRASS, (0, 0, .008), (90, 0, 0), sides=20), screw((0, .043, .008)), screw((0, -.043, .008))]
    button = [lathe([(.0135, 0), (.0125, .004), (.008, .0062), (0, .007)], "#fff2d8 r0.3 g0.8", (0, 0, .0085), (90, 0, 0), sides=18)]
    export("art/models/suburb_doors/front.glb", {"leaf": door, "metal": metal, "bell": plate, "button": button})


def room():
    start()
    w, h = .94, 2.035
    door = shade(leaf(w, h, [(.23, .86), (1.02, 1.9)], (.34, .2, .115), .11), .05, .5)
    metal = shade(knobs(w, lock=False) + hinges(h), .03, .4)
    export("art/models/suburb_doors/room.glb", {"leaf": door, "metal": metal})
    start()
    case = [casing(1.0, 2.05, 0)]
    shade(case, .02, .4)
    nodes = {"casing": case, "casing_blank": shade([casing(.85, 2.05, 0)], .02, .4)}
    # Ways through without a door: both sides of a wall .1 thick, and boards between.
    for w in (.95, 1.0, 1.3, 1.5):
        made = [casing(w - .03, 2.135, .05), casing(w - .03, 2.135, .05)]
        made[1].matrix_world = turned(0, 180, 0)
        bpy.context.view_layer.update()
        made += [box((.016, 2.15, .102), (s * (w / 2 - .007), 0, 0), TRIM) for s in (-1, 1)] + [box((w, .016, .102), (0, 2.135, 0), TRIM)]
        nodes[f"arch_{round(w * 100)}"] = shade(made, .03, .4)
    export("art/models/suburb_doors/casing.glb", nodes)


if __name__ == "__main__":
    front()
    if len(sys.argv) > 1:
        see(sys.argv[1], (1.6, 1.5, 2.2), (.47, 1.05, 0), (700, 900), 45)
        see(sys.argv[1].replace(".png", "_near.png"), (.95, 1.15, .5), (.8, 1.03, 0), (700, 600), 45)
    room()
