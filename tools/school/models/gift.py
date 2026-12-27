#!/usr/bin/env python3
"""What is in Room 27: a shoebox and its lid, and a coffee can with stars cut in it, covered from inside
with colored cellophane.

  blender-python tools/school/models/gift.py [picture.png]

SchoolGift takes the lid off, and SchoolStarLamp lights the node called Stars.
"""
from parts import *

CARD = "#b98d5c r0.9"
TIN = "#b8bcbc r0.3 m0.9"
GELS = ["#d8402e", "#2f6fc4", "#eab12c", "#3f9a58", "#8a4fb0"]
W, D, H = .36, .24, .17 # The box.
R, TALL = .051, .142 # The can.


def shoebox():
    t = .0022
    made = [box((W, t, D), (0, 0, 0), CARD)]
    made += [box((W, H, t), (0, 0, s * (D - t) / 2), CARD, r=.0006, steps=1) for s in (-1, 1)]
    made += [box((t, H, D), (s * (W - t) / 2, 0, 0), CARD, r=.0006, steps=1) for s in (-1, 1)]
    # Tissue paper, pushed down where the can stood.
    paper_ = sheet((W - .008, D - .008), "#e9ecf2 r0.9", (0, .0, 0), parts=(34, 24))

    def crushed(p):
        away = math.hypot((p.x + .09) / .075, p.z / .085)
        fold = noise.voronoi(Vector((p.x * 24, p.z * 24, 2)))[0]
        return Vector((p.x, .012 + .034 * min(1, away * away * .5) + .020 * (fold[1] - fold[0]), p.z))
    bend(paper_, crushed)
    paper_.data.shade_flat()
    made.append(paper_)
    return shade(made, .09, .55, 16)


def lid():
    t, w, d, h = .0022, W + .008, D + .008, .038
    made = [box((w, t, d), (0, h - t, 0), CARD, r=.0008, steps=1)]
    made += [box((w, h, t), (0, 0, s * (d - t) / 2), CARD, r=.0006, steps=1) for s in (-1, 1)]
    made += [box((t, h, d), (s * (w - t) / 2, 0, 0), CARD, r=.0006, steps=1) for s in (-1, 1)]
    # A ribbon of red yarn, tied round the lid.
    for s in (-1, 1):
        made.append(tube([(.105 + s * .0035, .001, d / 2 + .002), (.105 + s * .0035, h + .001, d / 2 + .002), (.105 + s * .002, h + .0018, 0), (.105 + s * .0035, h + .001, -d / 2 - .002), (.105 + s * .0035, .001, -d / 2 - .002)], .0019, "#b8332a r0.9", sides=6))
        made.append(tube([(.105, h + .003, 0), (.105 + s * .02, h + .012, .018), (.105 + s * .046, h + .008, .012), (.105 + s * .03, h + .003, -.004), (.105, h + .003, 0)], .0019, "#b8332a r0.9", sides=6, smooth=4))
        made.append(tube([(.105, h + .003, 0), (.105 + s * .018, h + .003, .022), (.105 + s * .026, h + .0025, .05)], .0018, "#b8332a r0.9", sides=6, smooth=3))
    return shade(made, .05, .4, 14)


def star(size, spin=0.0):
    return [((size if n % 2 == 0 else size * .44) * math.sin(math.tau * n / 10 + spin), (size if n % 2 == 0 else size * .44) * math.cos(math.tau * n / 10 + spin)) for n in range(10)]


def can():
    side = [(0, .0), (R - .001, .0), (R + .0012, .0012), (R + .0012, .004), (R, .0055)]
    for k in range(3): # Pressed rings, low and high.
        side += [(R, .012 + k * .005), (R - .0008, .0145 + k * .005)]
    side += [(R, .029), (R, .112)]
    for k in range(3):
        side += [(R - .0008, .1145 + k * .005), (R, .117 + k * .005)]
    side += [(R, .1345), (R + .0012, .136), (R + .0012, .1385), (R - .001, .1395)]
    made = [lathe(side, TIN, sides=40, crease=50)]
    # The plastic lid, with the key of a music box through it.
    made.append(lathe([(R + .0022, .1335), (R + .003, .1345), (R + .003, .1405), (R + .0015, TALL), (R - .004, TALL), (R - .006, TALL - .001), (0, TALL - .001)], "#2c5f8a r0.3", sides=40))
    made += [lathe([(.0075, TALL - .001), (.0075, TALL + .001), (.0028, TALL + .0015), (.0028, TALL + .011), (0, TALL + .012)], BRASS, sides=14)]
    for s in (-1, 1):
        made.append(cut_out([(.0125 * math.cos(math.tau * n / 18), .009 * math.sin(math.tau * n / 18)) for n in range(18)], .002, BRASS, (s * .0125, TALL + .012, 0), r=.0006, holes=[[(.0055 * math.cos(-math.tau * n / 12), .0042 * math.sin(-math.tau * n / 12)) for n in range(12)]]))
    # Masking tape with a name on it goes here; the script writes it.
    made.append(skin([[(math.sin(a) * (R + .0006), y, math.cos(a) * (R + .0006)) for a in [math.radians(-34 + 68 * i / 12) for i in range(13)]] for y in (.0325, .0475)], "#e8dcb4 r0.9", (0, 0, 1)))
    # A wire to carry it by, folded down behind.
    made.append(tube([(math.cos(a) * (R + .004), .126 - .05 * math.sin(a), -math.sin(a) * (R + .006)) for a in [math.pi * i / 14 for i in range(15)]], .0013, STEEL, sides=6))
    return shade(made, .04, .35, 14)


def stars():
    made = []
    for i in range(26):
        ring_ = i % 3
        a = math.tau * (i // 3 + (ring_ % 2) * .5) / 9 + .12 * math.sin(i * 5.1)
        y = (.063, .083, .103)[ring_] + .003 * math.sin(i * 3.7)
        size = .0088 if i % 4 else .0062
        out = R + .0005
        made.append(cut_out(star(size, .5 * math.sin(i * 2.3)), .0006, GELS[(i * 2 + ring_) % 5] + " r0.3", (math.sin(a) * out, y, math.cos(a) * out), (0, math.degrees(a), 0)))
    return made


if __name__ == "__main__":
    start()
    export("art/models/school_gift/gift.glb", {"Box": shoebox(), "Lid": lid(), "Can": can(), "Stars": stars()})
    if len(sys.argv) > 1:
        start()
        shoebox()
        move(lid(), (.05, 0, .27), (0, 20, 0))
        move(can() + stars(), (.32, 0, .05))
        see(sys.argv[1], (.35, .5, .95), (.1, .05, .08), (900, 600), 46)
