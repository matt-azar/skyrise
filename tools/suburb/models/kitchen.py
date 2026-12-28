#!/usr/bin/env python3
"""The kitchens of Evening Acres: the counter, the stove, the refrigerator, their fronts, and what stands on them.

  blender-python tools/suburb/models/kitchen.py [picture.png]

Everything is where it is in the prop suburb_kitchen, except the fronts and small things, which stand at their own middle.
"""
from parts import *

LAM, ENAMEL, MINT = "#d9c8a4 r0.3", "#ece7da r0.3", "#dbe7d6 r0.3"
LO, HI = -1.2, 1.08


def counter():
    made = []
    # The top goes round the sink. Its front rolls over, and its back rises to the wall.
    nose = [(.29, .845), (.325, .845), (.332, .849), (.335, .858), (.335, .905), (.331, .915), (.322, .92), (.2, .92)]
    lip = [(-.2, .92), (-.272, .92), (-.28, .924), (-.281, .96), (-.284, .966), (-.294, .966)]
    for profile in (nose, lip):
        for left, right in ((LO, 0.0), (.622, HI)):
            strip = molding([((left, 0, 0), (0, 0, 1), (0, 1, 0)), ((right, 0, 0), (0, 0, 1), (0, 1, 0))], profile, LAM)
            strip.data.flip_normals() if sum(f.normal.z * f.area for f in strip.data.polygons) < 0 else None
            made.append(strip)
    for left, right in ((LO, -.6), (-.16, 0.0), (.622, HI)):
        made.append(box((right - left, .02, .402), ((left + right) / 2, .9, 0), LAM))
    made += [box((.44, .02, .03), (-.38, .9, z), LAM) for z in (-.186, .186)]
    made += [box((.002, .072, .62), (x, .847, .02), LAM) for x in (LO - .001, HI + .001)]
    # The sink: a rolled rim, a deep bowl and a strainer.
    z0 = 0
    bowl = loft([ring(.472, .382, .05, .9205, -.38, z0), ring(.468, .378, .048, .924, -.38, z0), ring(.448, .358, .045, .9245, -.38, z0), ring(.436, .346, .045, .919, -.38, z0), ring(.428, .338, .05, .88, -.38, z0),
                 ring(.41, .32, .06, .77, -.38, z0), ring(.385, .295, .07, .748, -.38, z0), ring(.33, .24, .08, .7405, -.38, z0), ring(.09, .09, .044, .737, -.38, z0), ring(.078, .078, .038, .731, -.38, z0)], "#d3d6d8 r0.3 m0.7", high=True, crease=50)
    made.append(bowl)
    made += [lathe([(.004, 0), (.004, .0008), (0, .001)], GAP, (-.38 + .022 * math.cos(a), .7312, .022 * math.sin(a)), sides=6) for a in (math.tau * i / 6 for i in range(6))]
    # The cupboards below: sides, a frame at the front, and the space for feet.
    made += [box((.018, .845, .58), (x, 0, -.005), WHITE) for x in (LO + .009, .011 - .02, .631, HI - .009)]
    made += [box((1.2, .02, .57), (-.6, .08, -.01), WHITE), box((.458, .02, .57), (.851, .08, -.01), WHITE), box((1.2, .075, .02), (-.6, 0, .22), "#4a4640 r0.7"), box((.458, .075, .02), (.851, 0, .22), "#4a4640 r0.7")]
    for left, right in ((LO, 0.0), (.622, HI)):
        made += [box((right - left, .045, .02), ((left + right) / 2, .8, .285), WHITE, r=.002, steps=1), box((right - left, .035, .02), ((left + right) / 2, .078, .285), WHITE, r=.002, steps=1)]
    made += [box((.04, .7, .02), (x, .105, .285), WHITE, r=.002, steps=1) for x in (LO + .02, -.61, -.02, .642, HI - .02)]
    made += [box((.45, .012, .5), (.85, .46, -.02), WHITE), box((.56, .012, .3), (-.9, .4, -.13), WHITE)]
    made.append(tube([(-.38, .735, 0), (-.38, .6, 0), (-.38, .55, -.03), (-.38, .55, -.1), (-.38, .6, -.13), (-.38, .6, -.28)], .019, "#c9ccce r0.3 m0.9", sides=10, smooth=3))
    return made


def stove():
    x = .31
    made = [loft([ring(.612, .6, .02, 0.02, x, 0), ring(.612, .6, .02, .06, x, 0)], IRON)]
    made += [box((.022, .85, .58), (x + s * .295, .05, -.005), ENAMEL, r=.006) for s in (-1, 1)]
    made += [box((.57, .09, .56), (x, .05, -.01), ENAMEL), box((.57, .85, .012), (x, .05, -.285), ENAMEL)]
    made.append(box((.572, .075, .02), (x, .055, .286), ENAMEL, r=.006))  # The warming drawer's front.
    # The panel with the knobs leans back a little at its top.
    made.append(loft([[(x - .3, .728, .296), (x + .3, .728, .296), (x + .3, .728, .2), (x - .3, .728, .2)], [(x - .3, .735, .306), (x + .3, .735, .306), (x + .3, .735, .2), (x - .3, .735, .2)],
                      [(x - .3, .868, .306), (x + .3, .868, .306), (x + .3, .868, .2), (x - .3, .868, .2)]], ENAMEL, low=True))
    for i in range(2):
        cx = .14 + .32 * i
        made.append(lathe([(.031, 0), (.031, .0015), (.0285, .0022), (.0285, 0)], STEEL, (cx, .8, .306), (90, 0, 0), sides=28))
        for k in range(9):
            a = math.radians(-120 + 30 * k)
            made.append(box((.0016, .006, .0008), (cx + .037 * math.sin(a), .8 + .037 * math.cos(a) - .003, .3063), IRON, turn=(0, 0, -math.degrees(a))))
    made.append(lathe([(.007, 0), (.0065, .003), (0, .0045)], "#c23a26 r0.3", (x, .8, .306), (90, 0, 0), sides=12))
    # The top, turned up at the edges, with a bright bowl under each coil.
    made.append(loft([ring(.616, .622, .02, .866, x, .002), ring(.622, .628, .022, .88, x, .002), ring(.622, .628, .022, .916, x, .002), ring(.614, .62, .02, .922, x, .002), ring(.6, .606, .018, .9215, x, .002), ring(.592, .598, .016, .9165, x, .002)], ENAMEL, high=True))
    for i, (cx, cz) in enumerate(((.14, .12), (.46, .12), (.14, -.15), (.46, -.15))):
        made.append(lathe([(.118, .916), (.121, .9195), (.116, .9215), (.108, .92), (.085, .9172), (.02, .9168), (0, .9168)], STEEL, (cx, 0, cz), sides=32))
        if i > 1:  # The back pair is covered.
            made.append(lathe([(.112, .92), (.114, .928), (.108, .934), (.03, .938), (.012, .938), (.012, .944), (.016, .95), (.012, .956), (0, .957)], ENAMEL, (cx, 0, cz), sides=32))
    # A low back with a rail and a vent.
    made += [box((.61, .1, .03), (x, .916, -.283), ENAMEL, r=.01), *[box((.12, .004, .002), (x, .948 + .012 * k, -.2675), GAP) for k in range(4)]]
    # The oven: dark enamel, two racks, and an element.
    made += [box((.54, .53, .008), (x, .165, -.27), "#33363c r0.5"), box((.54, .008, .53), (x, .16, 0), "#33363c r0.5"), box((.54, .008, .53), (x, .7, 0), "#33363c r0.5")]
    made += [box((.008, .54, .53), (x + s * .272, .16, 0), "#33363c r0.5") for s in (-1, 1)]
    for y in (.33, .47):
        made += [tube([(x - .262, y, z), (x + .262, y, z)], .003, STEEL, sides=6) for z in (-.24, .24)]
        made += [tube([(x - .24 + .04 * k, y + .003, -.24), (x - .24 + .04 * k, y + .003, .24)], .0016, STEEL, sides=5) for k in range(13)]
    made.append(tube([(x - .2, .2, -.26), (x - .2, .2, .2), (x, .2, .22), (x + .2, .2, .2), (x + .2, .2, -.26)], .005, "#2a2826 r0.6", sides=7, smooth=3))
    return made


def bottle(at, full=.13):
    return [lathe([(0, 0), (.036, 0), (.039, .005), (.039, .12), (.034, .14), (.02, .165), (.0165, .18), (.0165, .2), (.019, .203), (.019, .208), (0, .208)], "#f1efe6 r0.25", at, sides=18),
            lathe([(.0205, .199), (.021, .206), (.018, .211), (0, .2115)], "#b5382c r0.5", at, sides=14)]


def fridge():
    x, made = 1.42, []
    # An outer shell with soft edges and an inner one, joined at the front.
    outer = [(1.0, .3), (1.0, .29)]
    shell = [ring(.622, 1.735, .045, 0, 0, 0, 5)]
    def standing(w, h, r, z, y0): return [(x + px, y0 + h / 2 + py, z) for px, py in rounded(w, h, r, 0, 0, 5)]
    made.append(loft([standing(.60, 1.70, .04, -.3, .055), standing(.622, 1.735, .05, -.285, .04), standing(.622, 1.735, .05, .285, .04), standing(.612, 1.725, .046, .296, .045), standing(.552, 1.665, .03, .296, .075),
                      standing(.545, 1.658, .03, .288, .0785), standing(.535, 1.648, .03, -.25, .0835)], MINT, low=True, high=True, crease=45))
    gray = "#d3d9d8 r0.3"
    for y in (.45, .85, 1.25):
        made += [tube([(x - .262, y, z), (x + .262, y, z)], .0035, STEEL, sides=6) for z in (-.22, .2)]
        made += [tube([(x - .25 + .0417 * k, y + .003, -.22), (x - .25 + .0417 * k, y + .003, .2)], .0018, STEEL, sides=5) for k in range(13)]
    made.append(loft([ring(.5, .4, .02, .1, x, -.01), ring(.52, .42, .02, .27, x, -.01), ring(.53, .43, .02, .275, x, -.01), ring(.51, .41, .02, .272, x, -.01), ring(.49, .39, .02, .11, x, -.01)], gray, high=True))
    made.append(box((.5, .17, .3), (x, 1.53, -.09), gray, r=.015))
    made += [box((.44, .11, .006), (x, 1.56, .062), "#e6ecea r0.25", r=.002, steps=1), box((.09, .012, .012), (x, 1.575, .067), STEEL, r=.004)]
    for i in range(3):
        made += bottle((1.25 + .1 * i, .854, .02))
    # A jar of cherries, butter in its dish, a covered dish and eggs.
    made += [lathe([(0, 0), (.036, 0), (.04, .006), (.04, .07), (.034, .08), (0, .08)], "#a32f28 r0.25", (1.56, 1.254, 0), sides=18), lathe([(.036, .078), (.038, .08), (.038, .094), (.035, .097), (0, .097)], "#e8e4d8 r0.4", (1.56, 1.254, 0), sides=18)]
    made += [box((.19, .008, .11), (1.36, 1.254, 0), CHINA, r=.003), box((.13, .035, .055), (1.36, 1.262, 0), "#ecd98a r0.6", r=.004)]
    made += [lathe([(.06, 0), (.095, .05), (.1, .055), (.096, .06), (.05, .09), (.014, .095), (.014, .105), (.018, .112), (0, .115)], "#5f9a8c r0.25", (1.34, .454, 0), sides=26)]
    # Bacon in its paper: a card tray, rashers with their fat, and a printed band.
    made.append(box((.16, .006, .11), (1.56, .454, 0), "#cfc9ba r0.9", r=.002, steps=1))
    for k in range(6):
        z = -.043 + .017 * k
        made.append(tube([(1.49 + .0233 * j, .464 + .0025 * ((j + k) % 2), z + .002 * ((j + k) % 3)) for j in range(7)], .0055, "#a8483a r0.55", sides=5))
        made.append(tube([(1.49 + .0233 * j, .468 + .0025 * ((j + k) % 2), z + .002 * ((j + k) % 3)) for j in range(7)], .0018, "#ecdcc4 r0.6", sides=4))
    made.append(box((.05, .02, .113), (1.565, .46, 0), "#2f6a5c r0.6", r=.004, steps=1))
    made.append(box((.03, .002, .07), (1.565, .48, 0), "#f1ebda r0.7", r=.0008, steps=1))
    for s in (-1, 1):  # The butter's paper, folded at its ends.
        made.append(box((.004, .03, .05), (1.36 + s * .067, 1.264, 0), "#f1ebda r0.7", r=.0012, steps=1))
    made += [lathe([(0, 0), (.014, .006), (.019, .02), (.014, .038), (0, .046)], "#efe3cf r0.5", (1.515 + .045 * a, .47, -.025 + .05 * c), sides=10) for a in range(3) for c in range(2)]
    return made


def upper():
    """One wall cupboard, .55 by .62 by .3, open at the front. Its middle is over the origin, as the prop's is."""
    w, h, d = .55, .62, .3
    made = [box((.016, h, d), (s * (w / 2 - .008), 0, 0), WHITE) for s in (-1, 1)] + [box((w - .032, .016, d), (0, y, 0), WHITE) for y in (0, h - .016)] + [box((w - .032, h - .032, .006), (0, .016, -d / 2 + .003), WHITE)]
    made += [box((w - .034, .014, d - .04), (0, .31, -.01), WHITE, r=.002, steps=1)]
    made += [box((w, .02, .012), (0, y, d / 2 + .002), WHITE, r=.003, steps=1) for y in (0, h - .02)]
    for i in range(4):
        made += mug((-.18 + .12 * i, .324, .01), "#f1ede1 r0.3", 60 + 40 * i, 1.0)
    for i in range(6):
        made.append(plate((.1, .017 + .008 * i, 0), .115) if i == 5 else lathe([(.06, 0), (.113, .0155), (.115, .0175), (.1, .016)], CHINA, (.1, .017 + .008 * i, 0), sides=20))
    for i in range(4):
        made.append(lathe([(.03, 0), (.06, .035), (.068, .055), (.065, .056), (.056, .035), (0, .008)][:6 if i == 3 else 4], CHINA, (-.13, .017 + .016 * i, 0), sides=20))
    return made


def plate(at, r, finish=CHINA, sides=26):
    return lathe([(0, .003), (r * .5, .003), (r * .54, 0), (r * .6, .002), (r * .78, .008), (r * .98, .0155), (r, .0175), (r * .97, .0185), (r * .76, .012), (r * .62, .0068), (r * .5, .006), (0, .006)], finish, at, sides=sides, crease=60)


def front(w, h, finish=WHITE, handle=True, stile=.06):
    """A cupboard's door, its middle at the origin, hinged on its left. Turned upside down it hinges on its right."""
    t = .022
    made = [box((w, h, t - .006), (0, -h / 2, -.003), finish, r=.003, steps=1)]
    made.append(frame_round(w, h, 0, 0, [(0, t / 2 - .006), (0, t / 2 - .003), (.003, t / 2), (stile - .008, t / 2), (stile - .004, t / 2 - .002), (stile, t / 2 - .0055), (stile + .004, t / 2 - .0058), (stile + .034, t / 2 - .0008), (stile + .036, t / 2 - .0002)], finish, filled=True))
    if handle:
        made += bow(.096, (w / 2 - stile / 2, 0, t / 2), STEEL, .026, .0045)
        for y in (-h / 2 + .09, h / 2 - .09):
            made += [lathe([(0, -.025), (.004, -.025), (.0045, -.022), (.0045, .022), (.004, .025), (0, .025)], STEEL, (-w / 2 - .0015, y, t / 2), sides=8), box((.014, .044, .0015), (-w / 2 + .008, y - .022, t / 2 + .0007), STEEL, r=.0005, steps=1)]
    return shade(made, .025, .45)


def oven_front():
    w, h, made = .575, .56, []
    def standing(a, c, r, z, y=0.0): return [(px, py + y, z) for px, py in rounded(a, c, r, 0, 0, 4)]
    made.append(loft([standing(w - .01, h - .01, .012, -.02), standing(w, h, .016, -.012), standing(w, h, .016, .01), standing(w - .012, h - .012, .014, .018), standing(.42, .26, .03, .018, -.02), standing(.41, .25, .028, .0125, -.02)], ENAMEL, low=True, crease=40))
    made.append(loft([standing(.424, .264, .03, .0182, -.02), standing(.42, .26, .03, .0212, -.02), standing(.408, .248, .026, .0212, -.02), standing(.404, .244, .025, .0125, -.02)], STEEL))
    glass = [loft([standing(.411, .251, .028, .0118, -.02), standing(.41, .25, .028, .0128, -.02)], "#17191c r0.1", high=True)]
    y = h * .38
    made.append(tube([(-.23, y, .056), (.23, y, .056)], .0095, STEEL, sides=12))
    for s in (-1, 1):
        made += [lathe([(.0125, -.012), (.0125, .012)], IRON, (s * .232, y, .056), (0, 0, 90), sides=12), box((.02, .024, .045), (s * .2, y - .012, .036), STEEL, r=.006)]
    return shade(made, .03, .45) + glass


def fridge_front():
    """Its handle is on its left: this one hinges on its right."""
    w, h, made = .622, 1.715, []
    def standing(a, c, r, z): return [(px, py, z) for px, py in rounded(a, c, r, 0, 0, 6)]
    made.append(loft([standing(w - .03, h - .03, .04, -.021), standing(w - .002, h - .002, .048, -.018), standing(w, h, .05, -.01), standing(w, h, .05, .012), standing(w - .008, h - .008, .048, .024), standing(w - .03, h - .03, .044, .034), standing(w - .09, h - .09, .035, .042), standing(w - .3, h - .3, .03, .047)], MINT, low=True, high=True, crease=60))
    made.append(loft([standing(w - .012, h - .012, .046, -.03), standing(w - .008, h - .008, .046, -.018)], "#8c948f r0.8"))
    # The latch: a long lever on a bright plate.
    x = -w / 2 + .06
    made += [cut_out(rounded(.05, .24, .024, x, .1), .012, STEEL, (0, 0, .043), r=.004), lathe([(.013, 0), (.013, .025), (.009, .029), (0, .029)], STEEL, (x, .16, .048), (90, 0, 0), sides=16)]
    made.append(loft([ring(.02, .012, .005, .18, x, .08), ring(.026, .016, .007, .15, x, .082), ring(.024, .014, .006, .04, x, .09), ring(.02, .012, .005, -.02, x, .084), ring(.014, .009, .004, -.035, x, .08)], STEEL, low=True, high=True))
    made += [box((.1, .012, .004), (.0, .628, .0455), STEEL, r=.0015, steps=1), box((.42, .006, .004), (0, .6, .0465), STEEL, r=.0015, steps=1), box((.42, .006, .004), (0, .588, .0465), STEEL, r=.0015, steps=1)]
    for y in (-h / 2 + .12, h / 2 - .12):
        made.append(box((.016, .09, .03), (w / 2 + .002, y - .045, .012), STEEL, r=.006))
    return shade(made, .05, .4)


def kettle():
    body = "#5f9a8c r0.3"
    made = [lathe([(0, 0), (.078, 0), (.084, .003), (.094, .018), (.095, .035), (.088, .062), (.07, .09), (.048, .106), (.046, .109), (.048, .111), (.044, .114), (.03, .121), (.01, .1255), (.0085, .13), (.013, .138), (.013, .143), (.008, .148), (0, .1485)], body, sides=36, crease=50)]
    made.append(loft([[(p[0] * r, p[1] * r * .4 + y, z + p[1] * r) for p in circle(1, sides=14)] for r, y, z in ((.022, .062, .07), (.018, .078, .094), (.0135, .1, .116), (.011, .116, .13), (.0125, .122, .135), (.0095, .1215, .1348))], body, crease=70))
    made.append(tube([(-.064, .092, 0), (-.077, .15, 0), (-.06, .198, 0), (0, .21, 0), (.06, .198, 0), (.077, .15, 0), (.064, .092, 0)], .0045, STEEL, sides=8, smooth=4))
    made.append(tube([(-.042, .2045, 0), (0, .2095, 0), (.042, .2045, 0)], .0105, BLACK, sides=12, smooth=5))
    made += [lathe([(.009, 0), (.008, .004), (0, .005)], STEEL, (s * .066, .092, 0), (0, 0, -s * 60), sides=10) for s in (-1, 1)]
    return shade(made, .05, .5)


def apple(at, s=1.0, turn=(0, 0, 0)):
    body = lathe([(0, .008), (.006, .004), (.016, 0), (.029, .009), (.0365, .028), (.0365, .044), (.029, .06), (.017, .067), (.007, .064), (.0015, .055), (0, .054)], "#ffffff r0.3", sides=18, crease=80)
    red, gold = Vector(kit._linear("#a8261f")), Vector(kit._linear("#d9a440"))
    tint(body, lambda p, c: red.lerp(gold, max(0, min(1, .5 * noise.noise(Vector((p.x * 60, p.y * 14, p.z * 60))) + (.45 if p.y > .058 else 0) + (.1 if p.x > .01 else 0)))))
    stem = tube([(0, .055, 0), (.001, .066, 0), (.005, .076, .001)], .0013, "#4a3a28 r0.8", sides=5)
    for one in (body, stem):
        one.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn) @ Matrix.Scale(s, 4)
    bpy.context.view_layer.update()
    return [body, stem]


def lemon(at, turn=(0, 0, 0)):
    body = lathe([(0, -.045), (.005, -.043), (.0085, -.037), (.02, -.029), (.029, -.013), (.031, .002), (.028, .017), (.018, .03), (.008, .037), (.006, .042), (0, .044)], "#eccb3c r0.4", at, turn, sides=18, crease=80)
    return [rumple(body, .0008, .006)]


def clock():
    made = [lathe([(.128, 0), (.134, .006), (.135, .02), (.13, .029), (.122, .032), (.116, .028), (.114, .019)], "#b5483c r0.35", (0, 0, -.015), (90, 0, 0), sides=48), lathe([(.115, 0), (.115, .0195), (0, .0195)], "#f6f1e2 r0.6", (0, 0, -.015), (90, 0, 0), sides=48)]
    for i in range(60):
        a = math.tau * i / 60
        long = .016 if i % 5 == 0 else .005
        made.append(box((.0045 if i % 15 == 0 else (.003 if i % 5 == 0 else .0012), long, .0008), (math.sin(a) * (.106 - long / 2) - 0, math.cos(a) * (.106 - long / 2), .0045), IRON, turn=(0, 0, -math.degrees(a))))
        made[-1].data.transform(Matrix.Translation(game(0, -long / 2, 0)))
    made.append(lathe([(.007, 0), (.006, .004), (0, .005)], IRON, (0, 0, .0085), (90, 0, 0), sides=12))
    return shade(made, .02, .4)


def towel(color, band):
    """A dish towel over the oven's rail: the front falls lower than the back, with a hem and a stripe."""
    w, y0, z0, r = .2, .212, .056, .0125
    thing = sheet((w, 1.0), "#ffffff", parts=(14, 34))
    front_, back_ = .30, .2

    def hang(p):
        u, s = p.x / w, (p.z + .5) * (front_ + back_ + math.pi * r)
        fold = (.006 * math.sin(u * 17 + 1) + .004 * math.sin(u * 31)) 
        if s < back_:
            down = back_ - s
            return Vector((p.x * (1 + .02 * math.sin(down * 9)), y0 - down, z0 - r - abs(fold) * min(1, down * 6) * .4))
        if s < back_ + math.pi * r:
            a = (s - back_) / r
            return Vector((p.x, y0 + r * math.sin(a), z0 - r * math.cos(a)))
        down = s - back_ - math.pi * r
        return Vector((p.x * (1 - .05 * min(1, down * 8) + .03 * down), y0 - down - .004 * math.sin(u * 5), z0 + r + (fold + .006) * min(1, down * 5)))
    bend(thing, hang)
    modify(thing, "SOLIDIFY", thickness=.003, offset=1)
    lay(thing)
    paint(thing, "suburb_fabric")
    base, stripe = Vector(kit._linear(color)), Vector(kit._linear(band))
    tint(thing, lambda p, c: stripe if any(lo < y0 - p.y < hi for lo, hi in ((.235, .25), (.258, .264))) and p.z > z0 else base)
    thing.data.shade_smooth()
    return shade([thing], .03, .5)


def bowl():
    return [lathe([(.05, 0), (.052, .004), (.05, .01), (.075, .02), (.115, .045), (.14, .072), (.1415, .077), (.138, .078), (.11, .05), (.07, .027), (0, .022)], CHINA, sides=36, crease=60)]


if __name__ == "__main__":
    start()
    where = "art/models/suburb_kitchen/"
    export(where + "kitchen.glb", {"counter": shade(counter(), .12, .55), "stove": shade(stove(), .1, .55), "fridge": shade(fridge(), .1, .5)}, lods=True)
    if len(sys.argv) > 1:
        see(sys.argv[1], (-.6, 1.6, 2.3), (.3, .75, 0), (1000, 700), 32)
    start()
    fruit = bowl()
    for i in range(1, 4):
        fruit += apple((math.cos(i * math.pi / 2) * .055, .032, math.sin(i * math.pi / 2) * .055), 1, (10 * i, 70 * i, 14))
    shade(fruit, .06, .6)
    odd = {"fruit": fruit, "apple": apple((.056, .032, 0), 1, (0, 30, -12)), "lemon": lemon((.056, .066, .005), (80, 30, 0)), "kettle": kettle(), "clock": clock(), "mug": shade(mug((0, 0, 0)), .03, .4)}
    dial = [lathe([(.022, 0), (.022, .004), (.0205, .007), (.0195, .02), (.018, .023), (0, .0235)], "#22242a r0.5", turn=(90, 0, 0), sides=24), box((.009, .042, .018), (0, -.021, .02), "#22242a r0.5", r=.0035), box((.0024, .016, .001), (0, .003, .0292), "#f1ede1 r0.5")]
    odd["knob"] = shade(dial, .01, .3)
    odd |= {"towel_blue": towel("#6f93b5", "#efe9dc"), "towel_red": towel("#b5564a", "#efe9dc")}
    export(where + "things.glb", odd)
    if len(sys.argv) > 1:
        for k, one in enumerate(bpy.context.scene.objects):
            if not one.name.startswith("Look"): one.location.x = {"fruit": 0, "apple": 0, "lemon": .3, "kettle": .35, "clock": -.35, "mug": .6, "towel_blue": .85, "towel_red": 1.1}.get(one.name, 0)
        see(sys.argv[1].replace(".png", "_things.png"), (.35, .5, 1.5), (.35, .05, 0), (1100, 500), 40)
    start()
    fronts = {"wide": front(.56, .74), "wider": front(.59, .74), "narrow": front(.43, .74), "upper": front(.53, .6), "tall": front(.68, 1.88, stile=.09), "wardrobe": front(.48, 1.88, stile=.08), "oven": oven_front(), "fridge": fridge_front(), "upper_box": shade(upper(), .1, .5)}
    export(where + "fronts.glb", fronts)
    if len(sys.argv) > 1:
        for one in bpy.context.scene.objects:
            if not one.name.startswith("Look"): one.location.x = {"wide": -1.6, "wider": 9, "narrow": -1, "upper": -.4, "tall": 9, "wardrobe": 9, "oven": .3, "fridge": 1, "upper_box": 1.7}.get(one.name, 9)
        see(sys.argv[1].replace(".png", "_fronts.png"), (-.2, .5, 3.2), (0, 0, 0), (1200, 700), 35)
