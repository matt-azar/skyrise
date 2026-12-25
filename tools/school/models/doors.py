#!/usr/bin/env python3
"""The classroom doors: a veneered leaf with wired glass, its steel frame and the plate with the room's number.

  blender-python tools/school/models/doors.py [picture.png]

The leaf's hinge is at x = 0. A frame stands around an opening whose middle is x = 0.
"""
from parts import *

W, H, T = .99, 2.135, .045
GLASS = (.65, 1.0, .18, .78) # Left, foot, width and height.


def leaf():
    x, y, w, h = GLASS
    mx, my = x + w / 2, y + h / 2
    face = wood(cut_out([(0, .008), (W, .008), (W, H), (0, H)], T, "#ffffff", r=.002, holes=[[(x, y), (x, y + h), (x + w, y + h), (x + w, y)]]), MAPLE, "y")
    metal, dark = [], []
    for side in (1, -1):
        z, face_turn = side * T / 2, (90 * side, 0, 0)
        # Beads hold the glass.
        bead = frame_round(w + .04, h + .04, 0, 0, [(0, 0), (.001, .0035), (.004, .005), (.013, .005), (.0225, .0015), (.0235, -.018)], STEEL)
        metal += move([bead], (mx, my, z), (0, 0 if side > 0 else 180, 0))
        metal += [screw((mx + a * (w / 2 + .011), my + b * (h / 2 - .06), z + side * .005), CHROME, .0032, face_turn) for a in (-1, 1) for b in (-1, 0, 1)]
        # A kick plate, scuffed by feet.
        plate = box((W - .07, .22, .0018), (W / 2, .025, z + side * .0009), "#b9bdbb r0.3 m0.9", r=.0006, steps=1)
        metal.append(plate)
        metal += [screw((W / 2 + a * (W / 2 - .05), .036 + b * .198, z + side * .0018), CHROME, .0036, face_turn) for a in (-1, -.33, .33, 1) for b in (0, 1)]
        # The knob, with a lock in it on the hall's side.
        kx, ky = W - .07, 1.0
        metal.append(lathe([(.036, 0), (.036, .002), (.0325, .006), (.025, .0085), (.0135, .0115), (.0115, .02), (.0125, .029), (.0205, .035), (.0265, .0425), (.0285, .051), (.0265, .059), (.0215, .064), (.0125, .0655), (.0115, .0645), (0, .0645)], BRASS, (kx, ky, z), face_turn, sides=24))
        if side > 0:
            dark.append(box((.0022, .009, .0008), (kx, ky - .0045, z + .0643), DARK))
        else:
            metal.append(box((.005, .013, .003), (kx, ky - .0065, z - .0665), BRASS, r=.001, steps=1))
        metal += [screw((kx + a * .029, ky, z + side * .0052), BRASS, .0028, face_turn) for a in (-1, 1)]
    metal += [box((.002, .06, .026), (W - .0006, .97, 0), BRASS, r=.0006, steps=1), box((.012, .022, .014), (W + .0035, .989, 0), BRASS, r=.003, steps=1)]
    # Three hinges on the near side.
    for low in (.16, H / 2 - .05, H - .27):
        metal.append(lathe([(0, -.005), (.004, -.004), (.0062, 0), (.0062, .102), (.004, .106), (0, .107)], CHROME, (-.004, low, T / 2 + .004), sides=10))
        metal += [lathe([(.0066, 0), (.0066, .0012)], DARK, (-.004, low + .0204 * k, T / 2 + .004), sides=10) for k in range(1, 5)]
        metal.append(box((.0016, .102, .036), (.0002, low, .002), CHROME))
    # The wires in the glass, crossed.
    wires, step = [], .075
    for way in (1, -1):
        for i in range(-3, 14):
            a = y + i * step
            ends = []
            for px in (0, w):
                ends.append((px, a + (px if way > 0 else w - px) * 1.0))
            (x0, y0), (x1, y1) = ends
            slope = (y1 - y0) / (x1 - x0)
            clip = [(min(max(0, (lim - y0) / slope), w), lim) for lim in (y, y + h)]
            lo, hi = sorted((clip[0][0], clip[1][0]))
            if hi - lo < .004:
                continue
            q = [(x + t, y0 + slope * t) for t in (lo, hi)]
            for z in (1, -1):
                wires.append(skin([[(px, py + s * .0009, z * .0034) for px, py in q] for s in (-1, 1)], "#7d8480 r0.3 m0.9", (0, 0, z)))
    pane = box((w + .02, h + .02, .006), (mx, y - .01, 0), "#a9c4bb r0.1 a0.26")
    shade(metal + dark + [face], .06, .55, plain=[face, *[m for m in metal if len(m.data.polygons) < 40 and max(m.dimensions) > .8]])
    # Hands darken the edge by the knob.
    return {"Leaf": [face, *metal, *dark, *wires], "Pane": [pane]}


def frame(w, h=2.15):
    """Pressed steel, wrapped around the wall's edge."""
    half = [(.056, .1), (.056, .1235), (.0545, .125), (.0015, .125), (0, .1235), (0, .026), (.004, .026), (.004, -.026), (0, -.026), (0, -.1235), (.0015, -.125), (.0545, -.125), (.056, -.1235), (.056, -.1)]
    e = w / 2 + .0015
    path = [((-e, 0, 0), (-1, 0, 0), (0, 0, 1)), ((-e, h + .001, 0), (-1, 1, 0), (0, 0, 1)), ((e, h + .001, 0), (1, 1, 0), (0, 0, 1)), ((e, 0, 0), (1, 0, 0), (0, 0, 1))]
    made = [molding(path, half, TEAL)]
    thing = made[0]
    # Seen from the opening its faces look inward.
    middle = [f for f in thing.data.polygons if abs(f.normal.x) > .9 and f.center.x < 0 and abs(f.center.y) < .02]
    if middle and middle[0].normal.x < 0:
        thing.data.flip_normals()
    if w < 1.5:
        made.append(box((.003, .12, .03), (e + .003, .94, 0), CHROME, r=.0008, steps=1))
        made.append(box((.002, .03, .017), (e + .0018, .985, 0), DARK))
    for s in (-1, 1): # Rubber silencers in the head.
        made.append(lathe([(.006, 0), (.005, -.004), (0, -.005)], RUBBER, (s * w * .3, h + .001, .05), sides=8))
    return made


def plate(w, h=.17):
    made = [box((w, h, .012), (0, -h / 2, .001), TEAL, r=.004)]
    made.append(frame_round(w - .016, h - .016, 0, .013, [(0, -.001), (.001, .0009), (.003, .0009), (.004, -.001)], "#c9b98a r0.5"))
    return made + [screw((a * (w / 2 - .018), b * (h / 2 - .018), .013), CHROME, .0035) for a in (-1, 1) for b in (-1, 1)]


if __name__ == "__main__":
    start()
    export("art/models/school_doors/doors.glb", {**leaf(), "Frame": frame(1.0), "FrameWide": frame(2.0), "Plate": plate(.34), "PlateWide": plate(.5)})
    if len(sys.argv) > 1:
        start()
        leaf()
        move(frame(1.0), (.5, 0, 0))
        move(plate(.34), (.5, 2.39, .1))
        see(sys.argv[1], (1.5, 1.5, 2.6), (.5, 1.15, 0), (420, 640), 45)
        see(sys.argv[1].replace(".png", "_near.png"), (1.2, 1.25, .55), (.82, 1.08, 0), (560, 480), 45)
