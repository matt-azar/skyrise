#!/usr/bin/env python3
"""The woodwork outside the houses of Evening Acres: windows, shutters, porches, eaves, garage door, fences.

  blender-python tools/suburb/models/outside.py [picture.png]

The houses' walls and roofs are still boxes in suburb_props.py. These go over them, in the same places:
z = 0 is the wall between rooms and siding, and the siding's face is at .08.
"""
from parts import *

WHERE = "art/models/suburb_outside/"
FACE, BACK = .08, -.1
GLOSS = "#f3f0e7 r0.5"
SHUTTERS = {"butter": "#4d6a5c r0.5", "mint": "#59463f r0.5", "pink": "#4a5670 r0.5"}


def window(w, h, back=BACK, face=FACE):
    """A double-hung window, its opening's lower edge at the origin. `back` is the face of the room's wall."""
    made, t = [], .09
    # Outside: flat casing with a bead and a drip cap over a sloping sill.
    for s in (-1, 1):
        made += [box((t, h + .02, .024), (s * (w / 2 + t / 2), -.01, face + .012), GLOSS, r=.003, steps=1), box((.014, h, .008), (s * (w / 2 + .012), 0, face + .026), GLOSS, r=.003, steps=1)]
    made += [box((w + 2 * t + .02, t + .005, .028), (0, h, face + .014), GLOSS, r=.003, steps=1), box((w + 2 * t + .06, .018, .055), (0, h + t + .003, face + .027), GLOSS, r=.004, steps=1, turn=(5, 0, 0)), box((w + 2 * t + .035, .02, .04), (0, h + t - .016, face + .02), GLOSS, r=.007)]
    made += [box((w + 2 * t + .05, .034, .15), (0, -.036, face - .01), GLOSS, r=.006, turn=(5, 0, 0)), box((w + 2 * t, .06, .02), (0, -.095, face + .011), GLOSS, r=.004, steps=1)]
    # The box it slides in.
    for s in (-1, 1):
        made += [box((.016, h - .015, face - back), (s * (w / 2 - .007), 0, (face + back) / 2), GLOSS), box((.012, h - .015, .012), (s * (w / 2 - .02), 0, .052), GLOSS, r=.002, steps=1), box((.012, h - .015, .014), (s * (w / 2 - .02), 0, -.028), GLOSS, r=.003, steps=1)]
    made += [box((w, .016, face - back), (0, h - .015, (face + back) / 2), GLOSS), box((w, .014, .09), (0, .0, -.055), GLOSS)]
    # Two sashes, the upper one in front.
    half = h / 2
    for low, z, lock in ((half - .015, .032, False), (.012, .0, True)):
        tall = half + (.0 if lock else .0)
        sw = w - .034
        made += [box((.038, tall, .028), (s * (sw / 2 - .019), low, z), GLOSS, r=.003, steps=1) for s in (-1, 1)]
        made += [box((sw - .07, .034 if not lock else .055, .0275), (0, low, z), GLOSS, r=.003, steps=1), box((sw - .07, .036, .0275), (0, low + tall - .036, z), GLOSS, r=.003, steps=1)]
        made += [box((.018, tall - .06, .02), (0, low + .03, z), GLOSS, r=.004, steps=1), box((sw - .07, .018, .0195), (0, low + tall / 2, z), GLOSS, r=.004, steps=1)]
    made += [lathe([(.018, 0), (.017, .004), (.008, .007), (0, .007)], BRASS, (0, half + .012, -.012), sides=16), box((.036, .007, .009), (.012, half + .018, -.012), BRASS, r=.003), *[box((.05, .012, .012), (s * w * .22, .03, -.019), BRASS, r=.004) for s in (-1, 1)]]
    if back is not None and back < -.05:  # Inside: casing, a stool to stand things on, and an apron.
        inner = [(0, 0), (0, .008), (.006, .011), (.05, .015), (.06, .012), (.06, 0)]
        path = [((w / 2, .0, back), (1, 0, 0)), ((w / 2, h, back), (1, 1, 0)), ((-w / 2, h, back), (-1, 1, 0)), ((-w / 2, 0, back), (-1, 0, 0))]
        made += [molding([(at, out, (0, 0, -1)) for at, out in path], inner, GLOSS), box((w + .17, .022, .085), (0, -.02, back + .008), GLOSS, r=.007), box((w + .1, .055, .012), (0, -.076, back - .006), GLOSS, r=.003, steps=1)]
    return shade(made, .05, .45)


def shutter(h, finish):
    """Slats in a frame, with a rail across the middle, on two hinges. Its back is on the siding."""
    w, d, made = .34, .028, []
    made += [box((.045, h, d), (s * (w / 2 - .0225), 0, d / 2), finish, r=.004, steps=1) for s in (-1, 1)]
    rails = (0, h * .5 - .03, h - .06)
    made += [box((w - .085, .06, d - .002), (0, y, d / 2), finish, r=.004, steps=1) for y in rails]
    for low, high in ((.06, h * .5 - .03), (h * .5 + .03, h - .06)):
        n = round((high - low) / .042)
        made += [box((w - .085, .046, .006), (0, low + (high - low) * (i + .5) / n - .021, d / 2), finish, turn=(-34, 0, 0)) for i in range(n)]
    made += [box((.012, h - .1, .008), (0, .05, d + .001), finish, r=.003, steps=1), box((w - .02, h - .02, .003), (0, .01, .0015), rough("#20231f r0.9", .9))]
    made += [box((.05, .012, .005), (s * (w / 2 - .02), y, d + .001), IRON, r=.002, steps=1) for s in (-1, 1) for y in (.09, h - .1)]
    return shade(made, .03, .5)


def eaves(wide, deep, top, rise, over, middle):
    """Fascia, soffit, gutters and downspouts for a roof as `gable` in suburb_props.py lays it, and its rake boards."""
    half = deep / 2
    run = half + .42
    drop = rise * run / half
    low, long = top + rise - drop, wide / 2 + over
    lean, made = math.degrees(math.atan2(drop, run)), []
    for s in (-1, 1):
        z = middle + s * run
        made += [box((2 * long, .16, .024), (0, low - .13, z + s * .006), GLOSS, r=.003, steps=1), box((2 * long, .016, .43), (0, low - .125, middle + s * (half + .2)), GLOSS)]
        trough = [(.018, .035), (.018, -.045), (.075, -.045), (.092, -.03), (.092, -.012), (.108, .0), (.112, .03), (.106, .036), (.103, .03), (.1, .004), (.084, -.01), (.084, -.026), (.07, -.036), (.026, -.036)]
        gutter = molding([((-long, low, z), (0, 0, s), (0, 1, 0)), ((long, low, z), (0, 0, s), (0, 1, 0))], trough, "#eeebe2 r0.3")
        made.append(gutter)
        made += [cut_out([(px * s, y) for px, y in ((.018, -.045), (.075, -.045), (.092, -.03), (.092, -.012), (.108, 0), (.112, .034), (.018, .034))], .004, "#eeebe2 r0.3", (e * long, low, z), (0, -90, 0)) for e in (-1, 1)]
        made += [box((.03, .006, .1), (-long + .3 + (2 * long - .6) * i / 8, low + .034, z + s * .062), "#eeebe2 r0.3") for i in range(9)]
        for e in (-1, 1):
            # Rake boards along the slope, a wide one and a narrow one over it.
            made += [box((.03, .17, run / math.cos(math.radians(lean))), (e * long, low + drop / 2 - .13, middle + s * run / 2), GLOSS, turn=(s * lean, 0, 0)), box((.05, .05, run / math.cos(math.radians(lean)) + .02), (e * (long + .004), low + drop / 2 - .01, middle + s * run / 2), GLOSS, r=.012, turn=(s * lean, 0, 0))]
    return made


def spout(x, high, z_wall, z_eave, foot=True):
    """A downspout from the gutter to the ground on a wall that faces +z."""
    def at(y, z): return [(x + px, y, z + pz) for px, pz in rounded(.066, .048, .008, 0, 0, 1)]
    rings = [at(high, z_eave), at(high - .1, z_eave), at(high - .34, z_wall + .036), at(.2, z_wall + .036), at(.1, z_wall + .06), at(.06, z_wall + .2)]
    made = [loft(rings, "#eeebe2 r0.3", crease=25)]
    made += [box((.1, .025, .058), (x, y, z_wall + .032), "#eeebe2 r0.3", r=.003, steps=1) for y in (.5, high - .6)]
    if foot:
        made.append(box((.2, .045, .42), (x, 0, z_wall + .36), "#b9b4a8 r0.9", r=.012))
    return made


def post(tall, size=.13):
    """A porch post: square ends, a turned middle, a base and a cap."""
    r = size / 2
    made = [box((size + .06, .1, size + .06), (0, 0, 0), GLOSS, r=.008), box((size + .03, .03, size + .03), (0, .1, 0), GLOSS, r=.01), box((size, .52, size), (0, .13, 0), GLOSS, r=.008), box((size, .3, size), (0, tall - .36, 0), GLOSS, r=.008), box((size + .06, .06, size + .06), (0, tall - .06, 0), GLOSS, r=.008), box((size + .03, .03, size + .03), (0, tall - .09, 0), GLOSS, r=.01)]
    y0, y1 = .65, tall - .36
    made.append(lathe([(r * .98, y0 - .002), (r * .8, y0 + .03), (r * .98, y0 + .045), (r * .98, y0 + .06), (r * .72, y0 + .08), (r * .7, y0 + .11), (r * .95, y0 + .24), (r * .97, y0 + .36), (r * .74, y1 - .16), (r * .72, y1 - .1), (r * .96, y1 - .075), (r * .96, y1 - .06), (r * .76, y1 - .04), (r * .98, y1 + .002)], GLOSS, sides=20))
    return shade(made, .05, .45)


def bracket():
    """A scroll that joins a post to its beam. It goes toward +x from the post's side, below the origin."""
    curve = [(0, 0), (.3, 0), (.3, -.035)]
    curve += [(.3 - .265 * math.sin(math.pi / 2 * i / 10), -.3 + .265 * math.cos(math.pi / 2 * i / 10)) for i in range(11)]
    curve += [(.035, -.33), (0, -.33)]
    hole = circle(.034, .075, -.075, 14)
    return shade([cut_out(curve, .035, GLOSS, r=.004, holes=[hole])], .04, .4)


def shell():
    """What house_shell has besides walls, roof, windows and shutters. The front faces +z."""
    W, D = 4.9, 8.4
    made = eaves(9.8, 8.4, 5.55, 1.75, .32, -4.2)
    drop = 1.75 * 4.62 / 4.2
    low = 5.55 + 1.75 - drop
    for x in (-W, W):
        made += [box((.13, 5.42, .13), (x, .13, -.045 + .0), GLOSS, r=.004, steps=1), box((.13, 5.42, .13), (x, .13, -D + .045 - .09 + .09 * (x > 0)), GLOSS, r=.004, steps=1)]
    # Bands between the storeys and under the eaves, with a drip edge.
    for z, w in ((.095, 9.9),):
        made += [box((w, .2, .036), (0, 2.86, z - .004), GLOSS, r=.003, steps=1), box((w, .022, .07), (0, 3.06, z + .01), GLOSS, r=.005, steps=1), box((w, .16, .036), (0, 5.36, z - .004), GLOSS, r=.003, steps=1), box((w, .035, .06), (0, 5.33, z), GLOSS, r=.012)]
        made += [box((9.86, .14, .035), (0, 0, .087), "#b9b4a8 r0.9", r=.008), box((9.86, .02, .06), (0, .135, .09), GLOSS, r=.005, steps=1)]
    made += spout(-4.62, low - .02, .08, .47) + spout(4.62, low - .02, .08, .47)
    return made


def porch():
    """The stoop at the front door, whose middle is at x = 0.5."""
    x, made = .5, []
    made.append(box((1.9, .02, 1.25), (x, 0, .7), "#c6c1b6 r0.9", r=.006, steps=1))
    # The little roof: a beam with a crown molding on three sides, and a gable with a round vent.
    made += [box((2.04, .13, 1.32), (x, 2.42, .68), GLOSS, r=.004, steps=1), box((1.86, .01, 1.16), (x, 2.4145, .67), "#dfe6e4 r0.5")]
    crown = [(0, 0), (.006, .0), (.01, .012), (.03, .03), (.05, .05), (.055, .062), (.06, .064), (.06, .076), (0, .076)]
    z0, z1, hw = .08, 1.34, 1.02
    path = [((x - hw, 2.49, z0), (-1, 0, 0)), ((x - hw, 2.49, z1), (-1, 0, 1)), ((x + hw, 2.49, z1), (1, 0, 1)), ((x + hw, 2.49, z0), (1, 0, 0))]
    made.append(molding([(at, out, (0, 1, 0)) for at, out in path], crown, GLOSS))
    made.append(cut_out([(-1.04, 0), (1.04, 0), (0, .39)], .03, GLOSS, (x, 2.57, 1.33), r=.003))
    made.append(lathe([(.075, 0), (.08, .008), (.066, .012), (.062, .003), (0, .003)], GLOSS, (x, 2.7, 1.345), (90, 0, 0), sides=24))
    made += [box((.115, .004, .012), (x, 2.664 + .018 * i, 1.351), GLOSS, turn=(-30, 0, 0)) for i in range(5)]
    a = math.degrees(math.atan2(.42, 1.12))
    for s in (-1, 1):
        made.append(box((1.24, .06, .03), (x + s * .575, 2.755, 1.375), GLOSS, r=.006, steps=1, turn=(0, 0, -s * a)))
        # Pilasters beside the door, with a cap and a base.
        px = x + s * .56
        made += [box((.11, 2.2, .024), (px, 0, .092), GLOSS, r=.003, steps=1), box((.125, .16, .034), (px, 0, .097), GLOSS, r=.005, steps=1), box((.13, .025, .04), (px, 2.12, .1), GLOSS, r=.006, steps=1), *[box((.012, 1.85, .006), (px + k * .026, .2, .105), GLOSS, r=.003, steps=1) for k in (-1, 0, 1)]]
    made += [box((1.24, .1, .04), (x, 2.17, .1), GLOSS, r=.004, steps=1), box((1.3, .025, .07), (x, 2.265, .11), GLOSS, r=.007), box((.96, .03, .2), (x, 0, .03), "#8d7352 r0.5", r=.01)]
    made += [box((.018, 2.102, .17), (x + s * .478, 0, .0), GLOSS) for s in (-1, 1)] + [box((.96, .018, .17), (x, 2.102, .0), GLOSS)]
    # A mat of coir.
    made.append(cloth(box((.72, .016, .42), (x, .02, .42), "#ffffff", r=.005), "#8f6f47"))
    for s in (-1, 1):
        for one in post(2.42):
            one.matrix_world = Matrix.Translation(game(x + s * .85, 0, 1.22)) @ one.matrix_world
            made.append(one)
    bpy.context.view_layer.update()
    return shade(made, .12, .45)


def back_door():
    """Trim round the kitchen door, for the end that faces +z here."""
    made = []
    for s in (-1, 1):
        made.append(box((.09, 2.16, .026), (s * .53, 0, .092), GLOSS, r=.003, steps=1))
    made += [box((1.18, .1, .03), (0, 2.13, .094), GLOSS, r=.003, steps=1), box((1.24, .02, .055), (0, 2.23, .1), GLOSS, r=.005, steps=1), box((.96, .03, .2), (0, 0, .02), "#8d7352 r0.5", r=.01)]
    made += [box((1.0, .02, 1.2), (0, 0, .55), "#c6c1b6 r0.9", r=.006, steps=1), cloth(box((.62, .014, .38), (0, .02, .36), "#ffffff", r=.005), "#8f6f47")]
    return shade(made, .08, .45)


def garage():
    """One row of the garage door, 2.68 by .542, and the row with windows. The face is at +z."""
    w, h, out = 2.68, .542, []
    for glazed in (False, True):
        made = [box((w, h, .03), (0, -h / 2, -.002), GLOSS, r=.004, steps=1)]
        glass = []
        for k in range(4):
            x, pw, ph = (k - 1.5) * w / 4, w / 4 - .1, h - .13
            if glazed:
                made += [frame_round(pw, ph, 0, .0128, [(0, 0), (0, .008), (.004, .011), (.022, .011), (.026, .007), (.028, .001)], GLOSS, x), frame_round(pw, ph, 0, 0, [(0, .0168), (0, .024), (.006, .026), (.02, .026), (.026, .0175)], GLOSS, x)][:1]
                glass.append(box((pw - .05, ph - .05, .002), (x, -(ph - .05) / 2, .0135), "#39424e r0.3"))
                made += [box((.014, ph - .05, .006), (x, -(ph - .05) / 2, .0155), GLOSS, r=.002, steps=1), box((pw - .05, .014, .006), (x, -.007, .0155), GLOSS, r=.002, steps=1)]
            else:
                made.append(frame_round(pw, ph, 0, 0, [(0, .013), (.004, .0215), (.012, .0215), (.018, .0135), (.05, .0135), (.075, .0205)], GLOSS, x, True))
        # Hinges and struts inside, with their bolts.
        made += [box((.05, h - .03, .012), (x, -h / 2 + .015, -.022), STEEL, r=.002, steps=1) for x in (-w / 2 + .04, -w / 4, 0, w / 4, w / 2 - .04)]
        made += [box((.06, .07, .02), (x, h / 2 - .06, -.03), STEEL, r=.004, steps=1) for x in (-w / 2 + .04, 0, w / 2 - .04)]
        made += [lathe([(.022, -.012), (.022, .012)], "#3a3c40 r0.5", (s * (w / 2 - .02), h / 2 - .02, -.045), (0, 0, 90), sides=14) for s in (-1, 1)]
        out.append(shade(made, .05, .45) + glass)
    pull = shade(bow(.12, (0, 0, .013), IRON, .035, .007, (0, 0, 90)), .02, .4)
    track = []
    for s in (-1, 1):
        x = s * (w / 2 + .012)
        track += [box((.05, 2.15, .006), (x, .0, -.062), STEEL), box((.006, 2.15, .05), (x + s * .024, 0, -.085), STEEL)]
        track += [box((.006, .05, 2.2), (x + s * .024, 2.33, -1.42), STEEL), box((.05, .006, 2.2), (x, 2.33, -1.42), STEEL)]
        bend_ = [(x + s * .024, 2.15 + .205 * math.sin(a), -.085 - .23 * (1 - math.cos(a))) for a in (math.pi / 2 * i / 6 for i in range(7))]
        track.append(tube(bend_, .013, STEEL, sides=6))
        track += [box((.05, .05, .1), (x + s * .03, y, -.09), STEEL, r=.004, steps=1) for y in (.3, 1.1, 1.9)] + [tube([(x + s * .024, 2.36, -2.45), (x + s * .024, 2.7, -2.45)], .008, STEEL, sides=6)]
    track += [tube([(-w / 2, 2.52, -.16), (w / 2, 2.52, -.16)], .014, STEEL, sides=10)]
    coil = [tuple(Vector((-.45 + .9 * i / 180, 2.52 + .03 * math.cos(i * .7), -.16 + .03 * math.sin(i * .7)))) for i in range(181)]
    track.append(tube(coil, .0045, "#3a3c40 r0.3 m0.9", sides=4))
    return out[0], out[1], pull, shade(track, .05, .4)


def fence():
    """Pickets 2.4 wide and .95 tall."""
    made, n = [], 21
    for i in range(n):
        x = (i + .5) * 2.4 / n - 1.2
        k = .004 * math.sin(i * 2.7)
        made.append(cut_out([(-.034, 0), (.034, 0), (.034, .86 + k), (.018, .905 + k), (.0, .95 + k), (-.018, .905 + k), (-.034, .86 + k)], .017, GLOSS, (x, .04, .03), (0, 0, .5 * math.sin(i * 4.1)), r=.002))
    made += [box((2.4, .07, .032), (0, y, .002), GLOSS, r=.004, steps=1) for y in (.24, .7)]
    for s in (-1, 1):
        made += [box((.085, 1.02, .085), (s * 1.16, 0, 0), GLOSS, r=.005, steps=1), box((.11, .02, .11), (s * 1.16, 1.02, 0), GLOSS, r=.005, steps=1), loft([ring(.09, .09, .01, 1.04, s * 1.16, 0, 1), ring(.05, .05, .008, 1.065, s * 1.16, 0, 1), ring(.008, .008, .003, 1.078, s * 1.16, 0, 1)], GLOSS, high=True)]
    return shade(made, .06, .45)


def boards():
    """A tall fence of rough boards, 2.4 by 1.75, with clipped corners."""
    made, n = [], 16
    for i in range(n):
        x, tall = (i + .5) * 2.4 / n - 1.2, 1.74 - .02 * (i * 7 % 3)
        tone = [(.86, .68, .45), (.76, .59, .39), (.95, .77, .53)][i * 5 % 3]
        made.append(wood(cut_out([(-.071, 0), (.071, 0), (.071, tall - .03), (.045, tall), (-.045, tall), (-.071, tall - .03)], .018, "#ffffff", (x, .02, .03 + .001 * (i % 2)), (0, 0, .25 * math.sin(i * 3.3)), r=.002), tone, "y"))
        made += [lathe([(.004, 0), (.003, .001), (0, .0012)], "#6d6f70 r0.3 m0.9", (x + k * .035, y, .0395), (90, 0, 0), sides=6) for k in (-1, 1) for y in (.34, 1.44)]
    made += [board((2.4, .09, .036), (0, y, 0), (.76, .59, .39), .004, along="x") for y in (.3, 1.4)]
    made += [board((.09, 1.8, .09), (s * 1.15, 0, -.03), (.7, .55, .37), .005, along="y") for s in (-1, 1)]
    return shade(made, .06, .5)


def sandbags():
    """Two bags of sand, one on the other, tied at one end."""
    made = []
    for k, tone in enumerate(("#a39a80", "#978d72")):
        bag = pillow((.5, .15, .3), (.01 * k, .125 * k, .008 * k), "#ffffff", .3, (0, 9 * k - 4, 0))
        made.append(cloth(rumple(bag, .012, .09, k + 2), tone))
        s = 1 - 2 * k
        made += [cloth(box((.05, .02, .16), (s * .255, .125 * k + .06, .008 * k), "#ffffff", r=.008, turn=(0, 9 * k - 4, 0)), tone), tube([(s * .235, .125 * k + .07, -.05), (s * .24, .125 * k + .083, 0), (s * .235, .125 * k + .07, .05)], .003, "#6b5a3c r0.9", sides=5)]
    return shade(made, .06, .5)


MADE = {} # Each part as one mesh, by what it was made from.


def placed(make, *how, at, yaw=0):
    """A copy of the part that `make(*how)` makes, stood at a place."""
    key = (make.__name__, *how)
    if key not in MADE:
        # Its origin goes to the floor's, so that a copy only has to be moved.
        things = make(*how)
        things[0].data.transform(things[0].matrix_world)
        things[0].matrix_world = Matrix()
        whole = join(things)
        MADE[key] = whole.data.copy()
        bpy.data.objects.remove(whole)
    one = bpy.data.objects.new(make.__name__, MADE[key].copy())
    bpy.context.collection.objects.link(one)
    one.matrix_world = Matrix.Translation(game(*at)) @ turned(0, yaw, 0)
    return [one]


def front(color, back=BACK):
    """The windows and shutters on the front of a house, which faces +z."""
    made = []
    for x, y, h in ((3.0, .7, 1.4), (-3.0, .7, 1.4), (3.0, 3.7, 1.3), (0, 3.7, 1.3), (-3.0, 3.7, 1.3)):
        made += placed(window, 1.2, h, back, at=(x, y, 0))
        for s in (-1, 1):
            made += placed(shutter, h + .12, SHUTTERS[color], at=(x + s * .89, y - .06, .08))
    return made


def ends():
    """The windows and the kitchen door on the other sides of a house."""
    return placed(window, 1.2, 1.35, at=(4.9, .75, -2.2), yaw=90) + placed(window, 1.2, 1.3, at=(4.9, 3.7, -6.3), yaw=90) + placed(back_door, at=(4.9, 0, -6.3), yaw=90) + placed(window, 1.4, 1.25, at=(3.0, 3.8, -8.4), yaw=180)


def four_windows():
    """Those of the house over the elevator, whose front door is at x = 0."""
    made = []
    for i in range(6):
        made += placed(window, 1.1, 1.3, at=(-1.0 + i * 1.44, 3.7, 2.9))
    made += placed(window, .9, 1.3, at=(2.75, .8, 1.3)) + placed(window, 1.6, 1.2, at=(4.6, .9, -4.6), yaw=180) + placed(window, 1.6, 1.3, at=(4.6, 3.7, -4.6), yaw=180)
    return made + placed(window, .9, 1.3, at=(7.2, 3.7, 2.1), yaw=90) + placed(window, .9, 1.3, at=(-2.0, 3.7, 2.1), yaw=270)


def four_porch():
    made = []
    for x in (-1.92, 1.92, 4.55, 7.12):
        made += placed(post, 2.6, at=(x, 0, 2.82)) + placed(bracket, at=(x + .065, 2.6, 2.82)) + placed(bracket, at=(x - .065, 2.6, 2.82), yaw=180)
    return made


if __name__ == "__main__":
    start()
    export(WHERE + "windows.glb", {"front_butter": front("butter") + ends(), "front_mint": front("mint") + ends(), "front_pink": front("pink", -.03), "four_windows": four_windows(), "garage_window": window(.9, .8)})
    if len(sys.argv) > 1:
        for one in bpy.context.scene.objects:
            if not one.name.startswith("Look"):
                one.location = game({"front_mint": 0}.get(one.name, 50), 0, 0)
        see(sys.argv[1].replace(".png", "_window.png"), (3.8, 1.5, 3.6), (2.4, 1.4, 0), (1000, 800), 38)
    start()
    trim_four = placed(eaves, 9.2, 7.5, 5.55, 1.6, .32, -.85, at=(2.6, 0, 0))
    trim_garage = eaves(5.0, 5.9, 2.85, 1.35, .25, -2.95)
    for one in trim_garage:  # The roof ends inside the wall of the house beside it, and not in the room behind.
        for point in one.data.vertices:
            point.co = one.matrix_world.inverted() @ Vector((min((one.matrix_world @ point.co).x, 2.65), *(one.matrix_world @ point.co).yz))
    export(WHERE + "shell.glb", {"house": shade(shell(), .2, .4) + porch(), "porch": porch(), "four": shade(trim_four, .2, .4) + four_porch(), "garage": shade(trim_garage, .2, .4)})
    start()
    plain, glazed, pull, track = garage()
    export(WHERE + "garage.glb", {"row": plain, "row_glazed": glazed, "pull": pull, "track": track})
    start()
    export(WHERE + "fences.glb", {"fence": fence(), "boards": boards(), "sandbags": sandbags()})
    if len(sys.argv) > 1:
        bpy.data.objects["boards"].location = game(2.6, 0, 0)
        bpy.data.objects["sandbags"].location = game(.4, 0, 1)
        see(sys.argv[1].replace(".png", "_fence.png"), (1.0, 1.6, 4), (1.2, .7, 0), (1100, 600), 32)
