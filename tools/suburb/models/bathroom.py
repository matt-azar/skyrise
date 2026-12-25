#!/usr/bin/env python3
"""The bathrooms of Evening Acres, their taps, and the wall telephone.

  blender-python tools/suburb/models/bathroom.py [picture.png]
"""
from parts import *
from furniture import folded

WHERE = "art/models/suburb_bathroom/"


def toilet():
    """The water stands at .3, .14 in front of the origin; toilet.gd moves it."""
    made, z = [], .14
    # The foot and the bowl in one, longer toward the front.
    out = [(.2, .3, 0, -.02), (.205, .31, .012, -.02), (.19, .285, .03, -.02), (.165, .245, .09, -.015), (.165, .24, .15, 0), (.2, .28, .2, .06), (.27, .34, .26, .11), (.335, .4, .32, .132), (.362, .432, .36, .14), (.368, .438, .378, .14), (.362, .432, .39, .14), (.34, .41, .392, .14), (.29, .355, .389, .14), (.275, .34, .37, .14), (.262, .32, .33, .14), (.245, .29, .295, .14), (.19, .22, .24, .135), (.11, .12, .2, .12), (.0, .0, .185, .12)]
    made.append(loft([oval(max(w, .002), max(d, .002), y, 0, c, 32, .06) for w, d, y, c in out], CHINA, low=True, crease=60))
    # The shelf under the tank, and the bolts' caps.
    made.append(loft([ring(.19, .2, .05, .16, 0, -.14), ring(.24, .24, .05, .3, 0, -.13), ring(.3, .26, .04, .375, 0, -.13), ring(.3, .26, .04, .39, 0, -.13), ring(.29, .25, .04, .393, 0, -.13)], CHINA, high=True))
    made += [lathe([(.014, 0), (.013, .01), (.007, .016), (0, .017)], CHINA, (s * .095, .012, .02), sides=12) for s in (-1, 1)]
    # The tank widens upward under a lid with a soft edge.
    made.append(loft([ring(.4, .15, .03, .395, 0, -.2), ring(.415, .165, .035, .41, 0, -.2), ring(.44, .18, .035, .72, 0, -.2)], CHINA, low=True))
    made.append(loft([ring(.452, .192, .036, .718, 0, -.2), ring(.46, .2, .038, .724, 0, -.2), ring(.46, .2, .038, .744, 0, -.2), ring(.45, .19, .036, .755, 0, -.2), ring(.41, .15, .03, .7585, 0, -.2)], CHINA, low=True, high=True))
    # Seat down, lid up against the tank.
    seat = "#f7f5ef r0.3"
    outer = [oval(.372, .43, y, 0, .145, 32, .06) for y in (.394, .398, .412, .417)]
    made.append(loft([oval(.25, .29, .396, 0, .15, 32, .06), oval(.36, .42, .395, 0, .145, 32, .06), oval(.374, .434, .4, 0, .145, 32, .06), oval(.374, .434, .41, 0, .145, 32, .06), oval(.355, .414, .418, 0, .145, 32, .06), oval(.27, .315, .417, 0, .15, 32, .06), oval(.25, .29, .409, 0, .15, 32, .06), oval(.25, .29, .396, 0, .15, 32, .06)], seat, crease=60))
    lid = loft([oval(k * .372, k * .42, y, 0, 0, 32, .06) for k, y in ((.97, 0), (1, .003), (1, .012), (.97, .017), (.8, .02), (.3, .022))], seat, (0, .625, -.076), (-82, 0, 0), low=True, high=True, crease=60)
    made.append(lid)
    made += [lathe([(0, -.022), (.009, -.022), (.009, .022), (0, .022)], STEEL, (s * .075, .412, -.062), (0, 0, 90), sides=12) for s in (-1, 1)]
    # The lever, and the pipe that fills it.
    made += [lathe([(.016, 0), (.016, .004), (.009, .008), (.009, .016), (0, .017)], STEEL, (-.155, .67, -.112), (90, 0, 0), sides=16), tube([(-.155, .67, -.099), (-.13, .668, -.093), (-.09, .66, -.09)], .0055, STEEL, sides=8, smooth=2)]
    made += [tube([(-.15, .41, -.22), (-.15, .3, -.22), (-.16, .2, -.24), (-.16, .16, -.29)], .006, STEEL, sides=8, smooth=3), lathe([(.02, 0), (.018, .004), (0, .005)], STEEL, (-.16, .16, -.297), (90, 0, 0), sides=14)]
    shade(made, .1, .5)
    # The paper beside it, on its holder.
    made += [lathe([(.02, -.052), (.052, -.052), (.053, -.05), (.053, .05), (.052, .052), (.02, .052), (.02, -.052)], "#f4f2ec r0.9", (.45, .65, .1), (0, 0, 90), sides=24), tube([(.39, .65, .1), (.51, .65, .1)], .009, STEEL, sides=10)]
    return made


def basin():
    """A bowl on a pedestal: .62 wide, its rim at .86 and its back to the wall at -z."""
    made = []
    made.append(loft([ring(.05, .05, .02, .80, 0, .01, 6), ring(.24, .2, .08, .735, 0, .0, 6), ring(.4, .32, .12, .765, 0, 0, 6), ring(.56, .42, .13, .815, 0, 0, 6), ring(.612, .456, .13, .838, 0, 0, 6), ring(.62, .462, .13, .85, 0, 0, 6), ring(.612, .456, .128, .8605, 0, 0, 6), ring(.58, .425, .12, .863, 0, 0, 6),
                      ring(.45, .285, .12, .857, 0, .035, 6), ring(.435, .27, .115, .848, 0, .035, 6), ring(.41, .245, .11, .81, 0, .035, 6), ring(.34, .19, .09, .765, 0, .035, 6), ring(.18, .1, .045, .744, 0, .035, 6), ring(.05, .05, .024, .741, 0, .035, 6), ring(.042, .042, .02, .737, 0, .035, 6)][1:], CHINA, high=True, crease=60))
    made.append(box((.5, .05, .025), (0, .855, -.215), CHINA, r=.012))
    made += [lathe([(.026, 0), (.024, .002), (.02, .0015), (.018, -.003)], STEEL, (0, .7405, .035), sides=18), lathe([(.016, 0), (.014, .004), (0, .006)], STEEL, (0, .738, .035), sides=14)]
    made += [lathe([(0, 0), (.13, 0), (.132, .012), (.12, .03), (.085, .07), (.068, .2), (.068, .5), (.082, .64), (.12, .745)], CHINA, (0, 0, -.02), sides=28, crease=60)]
    made += [lathe([(.012, 0), (.011, .002), (0, .0022)], DARK, (0, .815, -.0905), (70, 0, 0), sides=12)]
    return shade(made, .12, .5)


def cross_tap(at, letter):
    x, y, z = at
    made = [lathe([(.024, 0), (.024, .004), (.017, .01), (.012, .02), (.012, .032), (.015, .035), (.015, .044), (.0, .047)], STEEL, at, sides=16)]
    for a in (0, 90):
        r = math.radians(a + 20)
        d = Vector((math.cos(r), 0, math.sin(r))) * .026
        made.append(tube([(x - d.x, y + .04, z - d.z), (x + d.x, y + .04, z + d.z)], .0052, STEEL, sides=8))
        made += [lathe([(0, -.007), (.005, -.005), (.007, 0), (.005, .005), (0, .007)], STEEL, (x + s * d.x, y + .04, z + s * d.z), sides=8) for s in (-1, 1)]
    made.append(lathe([(.009, 0), (.008, .002), (0, .003)], "#b5382c r0.3 m0.9" if letter == "hot" else "#4d7ab5 r0.3 m0.9", (x, y + .046, z), sides=12))
    return made


def tap(low, back, high):
    """Its mouth is at the origin. It stands `low` below that and `back` behind."""
    made = [loft([ring(.27, .05, .02, 0, 0, 0), ring(.27, .05, .02, .008, 0, 0), ring(.25, .036, .016, .016, 0, 0)], STEEL, (0, -low, -back), high=True)]
    made += [lathe([(.022, 0), (.02, .012), (.013, .02), (.0125, .03)], STEEL, (0, -low + .01, -back), sides=16)]
    made.append(tube([(0, -low + .02, -back), (0, high * .7, -back), (0, high, -back * .72), (0, high, -back * .28), (0, high * .5, -.004), (0, .012, 0)], .0105, STEEL, sides=12, smooth=5))
    made.append(lathe([(.0135, .02), (.0135, .002), (.0115, 0), (.0085, .001)], STEEL, sides=14))
    made += cross_tap((-.1, -low + .012, -back), "hot") + cross_tap((.1, -low + .012, -back), "cold")
    return shade(made, .03, .4)


def bath():
    """1.5 by .7, its rim at .5. The taps are at -x, and the water lies between .12 and .34."""
    made = [loft([ring(1.44, .64, .06, 0, 0, 0, 6), ring(1.44, .64, .06, .05, 0, 0, 6), ring(1.46, .66, .06, .055, 0, 0, 6), ring(1.46, .66, .06, .44, 0, 0, 6), ring(1.49, .69, .06, .45, 0, 0, 6), ring(1.5, .7, .06, .465, 0, 0, 6), ring(1.5, .7, .06, .49, 0, 0, 6), ring(1.485, .685, .055, .5, 0, 0, 6),
                  ring(1.36, .58, .14, .497, .01, 0, 6), ring(1.34, .56, .14, .485, .01, 0, 6), ring(1.31, .54, .14, .35, .01, 0, 6), ring(1.24, .49, .14, .15, .0, 0, 6), ring(1.12, .42, .13, .1, -.02, 0, 6), ring(.9, .3, .1, .09, -.06, 0, 6)], CHINA, high=True, crease=60)]
    # Pipes over the end, with a spout and two taps.
    made += [box((.03, .1, .3), (-.735, .5, 0), CHINA, r=.01)]
    made += [lathe([(.028, 0), (.026, .005), (.018, .009)], STEEL, (-.721, .62, 0), (0, 0, -90), sides=18), tube([(-.72, .62, 0), (-.64, .622, 0), (-.592, .618, 0), (-.58, .585, 0)], .0165, STEEL, sides=14, smooth=5)]
    for s, hot in ((-1, "hot"), (1, "cold")):
        for one in cross_tap((0, 0, 0), hot):
            one.matrix_world = Matrix.Translation(game(-.72, .64, s * .11)) @ turned(0, 0, -90) @ one.matrix_world
            made.append(one)
    bpy.context.view_layer.update()
    made += [lathe([(.034, 0), (.033, .005), (.026, .007), (0, .007)], STEEL, (-.638, .415, 0), (0, 0, -84), sides=20), *[lathe([(.005, 0), (.004, .0015), (0, .002)], DARK, (-.63, .415 + .014 * math.sin(a), .014 * math.cos(a)), (0, 0, -84), sides=8) for a in (0, 2.1, 4.2)]]
    made += [lathe([(.026, 0), (.024, .003), (.018, .001), (0, .001)], STEEL, (-.44, .092, .06), sides=18), lathe([(.017, 0), (.017, .009), (.012, .013), (.003, .014), (.003, .02), (0, .02)], "#2c2c2c r0.5", (-.44, .093, .06), sides=16)]
    chain = [(-.632, .4, .03), (-.61, .3, .05), (-.56, .16, .07), (-.5, .115, .08), (-.44, .115, .06)]
    made.append(tube(chain, .0016, STEEL, sides=5, smooth=5))
    # A mat's worth of soap.
    made += [box((.075, .022, .05), (.55, .5, -.3), "#e9d2c4 r0.5", r=.01)]
    return shade(made, .12, .5)


def linen():
    """A closet .7 by 1.9 by .42, open at the front, with towels on three shelves."""
    w, h, d = .7, 1.9, .42
    made = [box((.018, h, d), (s * (w / 2 - .009), 0, 0), WHITE, r=.002, steps=1) for s in (-1, 1)] + [box((w - .03, .018, d - .01), (0, y, 0), WHITE) for y in (0.05, h - .02)] + [box((w - .03, h, .008), (0, 0, -d / 2 + .004), WHITE), box((w - .03, .05, .02), (0, 0, d / 2 - .02), WHITE), box((w + .03, .02, d + .02), (0, h - .012, .004), WHITE, r=.005)]
    made += [box((w - .036, .016, d - .04), (0, y, -.012), WHITE, r=.002, steps=1) for y in (.5, .95, 1.4)]
    k = 0
    for y in (.518, .968, 1.418, .07):
        for x, colors in ((-.165, ("#a9c0d9", "#a9c0d9", "#dfe7ee")), (.165, ("#f1efe8", "#e3d5b8", "#f1efe8"))):
            for i in range(3 if y < 1.4 else 2):
                # Each is folded in two, its round edge to the front.
                made += [cloth(box((.28 - .006 * ((k + n) % 2), .031, .29 - .005 * (k % 3)), (x + .003 * (k % 3 - 1), y + .031 * n + .062 * i, -.01), "#ffffff", r=.0145, turn=(0, (k * 2 + n) % 3 - 1, 0)), colors[i]) for n in (0, 1)]
                k += 1
    return shade(made, .1, .55)


def cabinet():
    """A medicine cabinet .5 by .6 by .16, open at the front, and its mirror, hinged on its left."""
    w, h, d = .5, .6, .16
    made = [box((.012, h, d), (s * (w / 2 - .006), 0, 0), WHITE, r=.002, steps=1) for s in (-1, 1)] + [box((w - .02, .012, d), (0, y, 0), WHITE) for y in (0, h - .012)] + [box((w - .02, h, .005), (0, 0, -d / 2 + .003), WHITE)]
    made += [box((w - .026, .006, d - .03), (0, y, -.008), "#cfdcdc r0.3", r=.001, steps=1) for y in (.2, .4)]
    def jar(x, y, r, tall, color, cap): return [lathe([(0, 0), (r, 0), (r * 1.03, .004), (r * 1.03, tall - .006), (r * .7, tall), (r * .62, tall + .004)], color, (x, y, -.01), sides=14), lathe([(r * .7, tall + .002), (r * .72, tall + .004), (r * .72, tall + .02), (0, tall + .022)], cap, (x, y, -.01), sides=14)]
    for args in ((-.17, .206, .02, .07, "#7a4a24 r0.3", "#f1ede1 r0.5"), (-.11, .206, .02, .07, "#7a4a24 r0.3", "#f1ede1 r0.5"), (.0, .206, .032, .05, "#e8ecee r0.3", "#4d7ab5 r0.5"), (.14, .206, .024, .1, "#5f9a8c r0.3", "#e8e4d6 r0.5"), (-.15, .406, .03, .06, "#f1efe8 r0.3", "#c98a7d r0.5"), (.1, .406, .021, .11, "#c9d8dc r0.3", "#c9a254 r0.3 m0.9"), (-.14, .012, .026, .12, "#e6ecea r0.3", "#8c2f2b r0.5"), (.12, .012, .034, .07, "#d9c8a4 r0.5", "#d9c8a4 r0.5")):
        made += jar(*args)
    made += [lathe([(0, 0), (.03, 0), (.033, .08), (.031, .08), (.028, .005), (0, .005)], "#a9c0d9 r0.3", (0, .012, 0), sides=16)] + [tube([(0, .02, .0), (.02 * s, .16, .012 * s)], .003, c, sides=5) for s, c in ((-1, "#c23a26 r0.3"), (1, "#f1ede1 r0.3"))]
    shade(made, .07, .5)
    mw, mh = .48, .58
    door = [box((mw, mh, .012), (0, -mh / 2, -.004), WHITE, r=.002, steps=1), frame_round(mw, mh, 0, 0, [(0, .004), (0, .009), (.004, .012), (.018, .012), (.022, .0095), (.024, .0065)], STEEL)]
    door += [box((.012, .05, .02), (mw / 2 - .006, -.025, .01), STEEL, r=.004)]
    mirror = [loft([[(px, py, z) for px, py in rounded(mw - .046, mh - .046, .002, 0, 0, 1)] for z in (.005, .0072)], "#dfe8ea r0.3 m0.9", high=True)]
    return made, shade(door, .02, .4), mirror


def telephone():
    """A wall telephone of 1960 with buttons, its receiver, and the cord as it hangs."""
    ivory = "#dcc98f r0.3"
    def standing(w, h, r, z, y=0.0): return [(px, y + py, z) for px, py in rounded(w, h, r, 0, 0, 5)]
    made = [loft([standing(.168, .228, .02, 0), standing(.172, .232, .022, .004), standing(.168, .226, .024, .032), standing(.156, .212, .024, .046), standing(.146, .2, .022, .0495)], ivory, high=True, crease=50)]
    made.append(frame_round(.13, .145, -.0325, .0494, [(0, 0), (.002, .0012), (.004, .0012), (.005, -.0002)], "#c7b47c r0.3"))
    # The cradle: two ears with a hook in each.
    for s in (-1, 1):
        made.append(loft([ring(.036, .03, .01, .07, s * .046, .05), ring(.034, .034, .012, .095, s * .046, .058), ring(.03, .04, .012, .112, s * .046, .066), ring(.02, .03, .01, .118, s * .046, .068)], ivory, high=True))
        made.append(box((.016, .02, .006), (s * .046, .074, .078), STEEL, r=.002, steps=1))
    keys = []
    for i in range(12):
        x, y = ((i % 3) - 1) * .038, .015 - (i // 3) * .032
        keys.append(loft([standing(.029, .0235, .005, .049, 0), standing(.028, .0225, .005, .0535, 0), standing(.0255, .02, .005, .0565, 0), standing(.018, .013, .004, .0568, 0)], "#f4efdf r0.3", (x, y, 0), high=True))
        made.append(box((.032, .0265, .0006), (x, y - .01325, .0493), "#4a4032 r0.5"))
    made += keys + [box((.052, .019, .0012), (0, .044, .0494), "#f1ead8 r0.5", r=.0004, steps=1)]
    made.append(lathe([(.006, 0), (.006, .006), (.004, .008)], "#3a3428 r0.5", (-.072, .058, .0), (0, 0, 0), sides=8))
    shade(made, .03, .5)
    # The receiver lies across; its cups look back at the cradle.
    bar = [(-.092, -.012, .002), (-.078, .008, .007), (-.045, .019, .009), (0, .0225, .0095), (.045, .019, .009), (.078, .008, .007), (.092, -.012, .002)]
    rings = []
    for k, (x, y, z) in enumerate(bar):
        wide = [.02, .0165, .0135, .0125, .0135, .0165, .02][k]
        rings.append([(x + (.003 * math.sin(a) * (k - 3)) , y + wide * .72 * math.sin(a), z + wide * math.cos(a)) for a in (math.tau * i / 12 for i in range(12))])
    hand = [loft(rings, ivory, low=True, high=True, crease=70)]
    for s in (-1, 1):
        hand.append(lathe([(0, -.022), (.019, -.022), (.0265, -.019), (.029, -.012), (.0285, -.002), (.024, .006), (.012, .01), (0, .011)], ivory, (s * .092, -.017, .002), (0, 0, -s * 8), sides=22, crease=60))
        hand += [lathe([(.0018, 0), (0, .0002)], "#3a3428 r0.5", (s * .092 + .009 * math.cos(a), -.0394, .002 + .009 * math.sin(a)), (180, 0, 0), sides=5) for a in (math.tau * i / 6 for i in range(6))]
    shade(hand, .025, .4)
    # A coiled cord.
    points = []
    for i in range(0, 361):
        t = i / 360
        base = Vector((-.082 - .055 * math.sin(math.pi * t), .055 - .36 * math.sin(math.pi * t) ** .8 + .02 * t, .03 + .02 * math.sin(math.pi * t)))
        a = i * .9
        points.append(tuple(base + Vector((math.cos(a) * .0062, 0, math.sin(a) * .0062))))
    cord = [tube(points, .0019, "#c7b47c r0.5", sides=4, caps=False)]
    return made, hand, cord


if __name__ == "__main__":
    start()
    where = {"toilet": -1.9, "basin": -1.1, "bath": 0, "linen": 1.4, "cabinet": 2.1, "cabinet_door": 2.1, "cabinet_mirror": 2.1, "tap": -1.1}
    body, door, mirror = cabinet()
    export(WHERE + "bathroom.glb", {"toilet": toilet(), "basin": basin(), "bath": bath(), "linen": linen(), "cabinet": body, "cabinet_door": door, "cabinet_mirror": mirror, "kitchen_tap": tap(.2, .16, .12), "tap": tap(.158, .16, .06)})
    if len(sys.argv) > 1:
        for one in bpy.context.scene.objects:
            if one.name in where:
                one.location = game(where[one.name], {"cabinet": 1.0, "cabinet_door": .55, "cabinet_mirror": .55, "tap": 1.02}.get(one.name, 0), 0)
        bpy.data.objects["kitchen_tap"].location = game(-1.9, 1.3, 0)
        see(sys.argv[1], (-.5, 1.9, 3.6), (0, .6, 0), (1200, 700), 32)
    start()
    base, hand, cord = telephone()
    export(WHERE + "telephone.glb", {"telephone": base, "receiver": hand, "cord": cord})
    if len(sys.argv) > 1:
        bpy.data.objects["receiver"].location = game(0, .1, .085)
        see(sys.argv[1].replace(".png", "_phone.png"), (.2, .15, .6), (0, -.02, .03), (800, 700), 45)
