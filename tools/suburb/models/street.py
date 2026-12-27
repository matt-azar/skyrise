#!/usr/bin/env python3
"""What stands along the street of Evening Acres, in the yards, in the garage and behind the sky.

  blender-python tools/suburb/models/street.py [picture.png] [only these groups]
"""
from parts import *
import bmesh  # After Blender's own module.

WHERE = "art/models/suburb_street/"
IRONWORK = "#22242a r0.5"
GALV = "#c8ccce r0.3 m0.9"


def move(things, at=(0, 0, 0), turn=(0, 0, 0)):
    for one in things:
        one.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn) @ one.matrix_world
    bpy.context.view_layer.update()
    return things


def lamp_head(y):
    """A lantern of four panes between iron bars, its middle at height y. The glass is apart."""
    made = []
    made += [lathe([(.02, -.2), (.034, -.18), (.03, -.165), (.05, -.15), (.062, -.135), (.062, -.125), (.03, -.12), (0, -.12)], IRONWORK, (0, y, 0), sides=16)]
    for i in range(4):
        a = math.tau * (i + .5) / 4
        cx, cz = math.cos(a), math.sin(a)
        made.append(tube([(cx * .064, y - .128, cz * .064), (cx * .118, y + .075, cz * .118)], .0055, IRONWORK, sides=6))
        made.append(lathe([(0, -.01), (.007, -.006), (.009, 0), (.005, .008), (0, .02)], IRONWORK, (cx * .124, y + .088, cz * .124), sides=8))
    def square(r, at): return [(r * math.cos(math.tau * (i + .5) / 4), at, r * math.sin(math.tau * (i + .5) / 4)) for i in range(4)]
    made += [loft([square(.128, y + .072), square(.134, y + .078), square(.134, y + .086), square(.12, y + .092), square(.07, y + .135), square(.052, y + .145), square(.052, y + .17), square(.06, y + .176), square(.034, y + .2)], IRONWORK, low=True, high=True, crease=20)]
    made.append(lathe([(.02, .195), (.01, .207), (.009, .215), (.016, .226), (.016, .236), (.006, .25), (0, .262)], IRONWORK, (0, y, 0), sides=12))
    made.append(loft([square(.074, y - .126), square(.074, y - .118)], IRONWORK, high=True, crease=20))
    glass = [loft([square(.061, y - .12), square(.112, y + .074)], "#f6ead0 r0.3", crease=20)]
    return made, glass


def lantern():
    head, glass = lamp_head(3.05)
    made = head
    # A fluted post on a stepped foot, bolted down.
    made.append(lathe([(.13, 0), (.13, .03), (.118, .045), (.112, .05), (.112, .12), (.1, .14), (.085, .155), (.08, .42), (.088, .44), (.088, .465), (.07, .49), (.052, .52)], IRONWORK, sides=24))
    rings = []
    for h, r in ((.5, .05), (1.2, .044), (2.1, .037), (2.72, .032)):
        rings.append([(r * (1 if i % 2 else .86) * math.cos(math.tau * i / 24), h, r * (1 if i % 2 else .86) * math.sin(math.tau * i / 24)) for i in range(24)])
    made.append(loft(rings, IRONWORK, crease=25))
    made.append(lathe([(.034, 2.7), (.05, 2.72), (.052, 2.74), (.04, 2.76), (.03, 2.8), (.03, 2.84), (.042, 2.86), (.024, 2.88)], IRONWORK, sides=18))
    made += [lathe([(.012, 0), (.012, .012), (.006, .016), (.006, .024), (0, .025)], IRONWORK, (.117 * math.cos(a), .03, .117 * math.sin(a)), sides=6) for a in (.8, 2.37, 3.94, 5.5)]
    # The bar to rest a ladder on.
    made += [tube([(-.24, 2.55, 0), (.24, 2.55, 0)], .011, IRONWORK, sides=10)] + [lathe([(0, -.022), (.012, -.015), (.018, 0), (.012, .015), (0, .022)], IRONWORK, (s * .25, 2.55, 0), sides=10) for s in (-1, 1)] + [lathe([(.036, 0), (.044, .008), (.044, .03), (.036, .038)], IRONWORK, (0, 2.531, 0), sides=14)]
    # Beside a door: a plate, a scroll, and the same lantern smaller.
    small, small_glass = lamp_head(0)
    for one in small + small_glass:
        one.matrix_world = Matrix.Translation(game(0, 0, .15)) @ Matrix.Scale(.95, 4) @ one.matrix_world
    bpy.context.view_layer.update()
    small += [cut_out(rounded(.095, .19, .03, 0, 0), .014, IRONWORK, (0, .02, .007), r=.005), tube([(0, .06, .01), (0, .04, .06), (0, -.1, .05), (0, -.2, .09), (0, -.215, .13), (0, -.19, .15)], .009, IRONWORK, sides=8, smooth=5), tube([(0, .0, .012), (0, -.03, .045), (0, -.075, .05)], .006, IRONWORK, sides=7, smooth=4)]
    small += [lathe([(.006, 0), (.005, .004), (0, .005)], IRONWORK, (0, y, .014), (90, 0, 0), sides=8) for y in (.095, -.055)]
    export(WHERE + "lantern.glb", {"post": shade(made, .05, .4), "post_glass": glass, "porch": shade(small, .04, .4), "porch_glass": small_glass})
    return {"post": (0, -1.9), "post_glass": (0, -1.9), "porch": (.5, 1), "porch_glass": (.5, 1)}, (.4, 1.3, 1.9), (.2, 1.0, 0)


def mailbox():
    """A rural mailbox. The door and the flag turn, and are at the places the script turns them round."""
    tin, made = "#e9e6dd r0.3", []
    def arch(w, h, z, y=.952, n=9): return [(w / 2, y, z), *[(w / 2 * math.cos(math.pi * i / n), y + h - w / 2 * .9 + w / 2 * .9 * math.sin(math.pi * i / n), z) for i in range(n + 1)], (-w / 2, y, z)]
    outer = [arch(.196, .195, z) for z in (-.215, .232)]
    inner = [arch(.19, .19, z, .954) for z in (.232, -.21)]
    made.append(loft(outer + inner, tin, high=True, crease=35))
    made.append(loft([arch(.196, .195, -.215), arch(.186, .186, -.2155, .956)], tin, high=True, crease=35))
    for z in (-.19, .19):  # Ribs rolled into the tin.
        made.append(loft([arch(.196, .195, z - .006), arch(.203, .199, z - .003, .951), arch(.203, .199, z + .003, .951), arch(.196, .195, z + .006)], tin, crease=60))
    made += [box((.17, .022, .4), (0, .93, 0), GLOSS_, r=.004, steps=1)]
    # The post: square with clipped corners, an arm and a brace.
    made += [loft([ring(.09, .09, .012, 0, 0, -.05, 1), ring(.09, .09, .012, .93, 0, -.05, 1)], GLOSS_), box((.07, .07, .3), (0, .86, .02), GLOSS_, r=.006, steps=1)]
    made.append(cut_out([(.0, 0), (.16, .2), (.16, .24), (.115, .24), (-.0, .075)], .04, GLOSS_, (0, .62, -.005), (0, -90, 0), r=.004))
    made += [lathe([(.006, 0), (.005, .003), (0, .004)], GALV, (s * .046, y, -.05), (0, 0, -90 * s), sides=8) for s in (-1, 1) for y in (.72, .885)]
    made.append(box((.15, .012, .15), (0, 0, -.05), "#b9b4a8 r0.9", r=.004))
    face = [(.0985, 0), *[(.0985 * math.cos(math.pi * i / 10), .1075 + .0915 * math.sin(math.pi * i / 10)) for i in range(11)], (-.0985, 0)]
    inner_face = [(x * .8, .02 + y * .8) for x, y in face]
    door = [cut_out(face, .006, tin, (0, .012, 0), r=.002), cut_out(inner_face, .004, tin, (0, .012, .004), r=.0018), box((.03, .008, .006), (0, .176, .003), GALV, r=.002, steps=1), tube([(-.014, .185, .004), (-.014, .182, .022), (0, .178, .027), (.014, .182, .022), (.014, .185, .004)], .003, GALV, sides=7, smooth=3)]
    door += [lathe([(0, -.09), (.004, -.09), (.004, .09), (0, .09)], GALV, (0, .008, -.004), (0, 0, 90), sides=8)]
    red = "#b3322c r0.5"
    flag = [cut_out([(-.008, -.012), (.008, -.012), (.0085, .115), (.062, .118), (.066, .124), (.066, .168), (.06, .173), (-.008, .172)], .004, red, (0, 0, 0), (0, -90, 0), r=.0012), lathe([(.012, 0), (.011, .003), (.005, .005), (0, .005)], GALV, (.001, 0, 0), (0, 0, -90), sides=14)]
    export(WHERE + "mailbox.glb", {"mailbox": shade(made, .06, .45), "door": shade(door, .02, .4), "flag": shade(flag, .02, .3)})
    return {"mailbox": (0, 0), "door": (.35, .9), "flag": (.103, 1.06)}, (.7, 1.4, 1.1), (.05, .85, 0)


GLOSS_ = "#f3f0e7 r0.5"


def signs():
    white, red, out = "#f4f1e6 r0.5", "#8c2f2b r0.5", {}
    made = [loft([ring(.09, .09, .01, 0, -.42, 0, 1), ring(.09, .09, .01, 1.7, -.42, 0, 1)], GLOSS_), box((.115, .018, .115), (-.42, 1.7, 0), GLOSS_, r=.005, steps=1), loft([ring(.09, .09, .008, 1.718, -.42, 0, 1), ring(.012, .012, .004, 1.765, -.42, 0, 1)], GLOSS_, high=True), box((.94, .065, .055), (.06, 1.55, 0), GLOSS_, r=.006, steps=1), loft([ring(.06, .05, .01, .0, 0, 0, 1), ring(.02, .02, .006, .03, 0, 0, 1)], GLOSS_, (.53, 1.5825, 0), (0, 0, -90), high=True)]
    made.append(cut_out([(0, 0), (.13, .15), (.13, .17), (.1, .17), (0, .055)], .035, GLOSS_, (-.375, 1.385, 0), r=.003))
    made += [cut_out(rounded(.68, .47, .018), .018, white, (.06, 1.235, 0), r=.003)]
    made += [frame_round(.68, .47, 1.235, z, [(.012, .0002), (.012, .0014), (.024, .0014), (.024, .0002)], red, .06) for z in (.009,)]
    for x in (-.2, .32):
        made += [lathe([(.006, 0), (.005, .003)], GALV, (x, 1.545, 0), sides=8), *[tube([(x + .006 * math.cos(a), 1.545 - .016 * k + .009 * math.sin(a), .0 if k % 2 else .006 * math.cos(a)) for a in (math.tau * i / 8 for i in range(9))], .0014, GALV, sides=5) for k in range(5)]]
    # A pocket for brochures on the post.
    made += [box((.24, .02, .32), (-.42, .99, .18), red, r=.004, steps=1), box((.24, .1, .012), (-.42, .99, .335), red, r=.004, steps=1), *[box((.012, .1, .32), (-.42 + s * .114, .99, .18), red, r=.004, steps=1) for s in (-1, 1)]]
    out["for_sale"] = shade(made, .06, .4)
    made = [box((2.6, .5, .035), (0, 0, 0), white, r=.004, steps=1)]
    made.append(frame_round(2.68, .56, .25, .0, [(0, -.02), (0, .024), (.006, .03), (.018, .032), (.026, .028), (.034, .0205)], red))
    made += [tube([(x, .52, 0), (x, .6, 0)], .006, IRONWORK, sides=6) for x in (-1.1, 1.1)]
    out["board"] = shade(made, .05, .4)
    made = []
    for s in (-1, 1):
        half = [cut_out(rounded(.62, .95, .02, 0, .475), .016, white, r=.002), *[box((.045, 1.06, .024), (k * .3, -.06, -.011), "#ffffff", r=.004, steps=1) for k in (-1, 1)], box((.6, .045, .024), (0, .93, -.011), "#ffffff", r=.004, steps=1), box((.6, .04, .024), (0, .03, -.011), "#ffffff", r=.004, steps=1)]
        for one in half[1:]:
            wood(one, (.86, .66, .45))
        made += move(move(half, (0, 0, 0), (-10, 0, 0)), (0, .06, .2 * s), (0, 0 if s > 0 else 180, 0))
    made += [tube([(k * .27, .35, .135), (k * .27, .33, 0), (k * .27, .35, -.135)], .002, GALV, sides=5) for k in (-1, 1)] + [lathe([(0, -.02), (.005, -.02), (.005, .02), (0, .02)], GALV, (k * .25, .995, 0), (0, 0, 90), sides=8) for k in (-1, 1)]
    out["easel"] = shade(made, .05, .4)
    export(WHERE + "signs.glb", out)
    return {"for_sale": (-.6, 0), "board": (1, 1.4), "easel": (.9, 0)}, (.6, 1.5, 3.4), (.4, .9, 0)


def tricycle():
    """Its frame, the part that steers (from the origin of its pivot), and a wheel lying on its side."""
    red, cream = "#b3322c r0.3", "#f1efe8 r0.5"
    frame_ = [tube([(0, .44, .2), (0, .43, .12), (0, .34, .03), (0, .24, -.1), (0, .2, -.2), (0, .185, -.27)], .0185, red, sides=12, smooth=5), lathe([(.024, -.05), (.026, -.045), (.026, .045), (.024, .05)], red, (0, .435, .214), (-8, 0, 0), sides=14)]
    frame_ += [tube([(-.215, .12, -.28), (.215, .12, -.28)], .009, GALV, sides=10)] + [tube([(0, .24, -.12), (s * .06, .19, -.2), (s * .13, .13, -.27)], .009, red, sides=8, smooth=4) for s in (-1, 1)]
    step = cut_out(rounded(.3, .13, .03), .012, red, (0, .186, -.3), (90, 0, 0), r=.005)
    frame_ += [step, *[box((.22, .003, .006), (0, .192, -.34 + .02 * i), "#1f1d1b r0.9") for i in range(5)]]
    # The saddle: wide behind, narrow in front, on a post with a spring.
    n = 20
    saddle = []
    for k, y in ((.86, .0), (1, .014), (1, .026), (.9, .04), (.5, .046)):
        saddle.append([(k * (.1 if math.sin(a) < 0 else .1 - .062 * math.sin(a)) * math.cos(a), .355 + y - .012 * (math.sin(a) > .3) * 0 - .008 * math.cos(a) ** 2 * (k > .8), -.12 + k * .115 * math.sin(a)) for a in (math.tau * i / n for i in range(n))])
    frame_ += [loft(saddle, "#22242a r0.5", low=True, high=True, crease=70), tube([(0, .24, -.095), (0, .36, -.115)], .011, GALV, sides=10), lathe([(.017, 0), (.017, .02)], GALV, (0, .27, -.1), sides=12)]
    bar = [tube([(0, .4, -.03), (0, .56, -.05)], .012, GALV, sides=10), tube([(-.2, .56, -.15), (-.17, .59, -.11), (-.09, .6, -.055), (0, .585, -.05), (.09, .6, -.055), (.17, .59, -.11), (.2, .56, -.15)], .0095, GALV, sides=10, smooth=4), lathe([(.018, 0), (.02, .01), (.016, .026), (0, .03)], GALV, (0, .565, -.05), sides=12)]
    # The fork: two flat blades from a crown.
    bar += [box((.09, .02, .03), (0, .385, -.03), red, r=.007)]
    for s in (-1, 1):
        bar += [tube([(s * .04, .39, -.028), (s * .042, .3, -.01), (s * .042, .17, .02)], .0085, red, sides=8, smooth=3), lathe([(.013, 0), (.013, .008), (.008, .014), (0, .015)], GALV, (s * .046, .17, .02), (0, 0, -90 * s), sides=10)]
        grip = lathe([(.0125, 0), (.015, .004), (.0145, .02), (.016, .03), (.0145, .04), (.016, .05), (.0145, .06), (.016, .075), (.013, .082), (0, .083)], cream, sides=12)
        way = Vector((s * .035, -.028, -.045)).normalized()
        grip.matrix_world = Matrix.Translation(game(s * .19, .568, -.137)) @ game(*way).to_track_quat("Z", "Y").to_matrix().to_4x4()
        bar.append(grip)
        for k in range(7):
            a = k * 1.1
            end = (s * .232 + .02 * math.cos(a) * (k % 3) / 2 + s * .012, .43 + .012 * (k % 3), -.215 + .025 * math.sin(a))
            bar.append(tube([(s * .225, .54, -.182), (s * .24, .51, -.2), end], .0014, ("#d8a824 r0.5", "#a9c0d9 r0.5", "#b3322c r0.5")[k % 3], sides=4, smooth=2))
        # Pedals on a crank.
        bar += [tube([(s * .035, .17, .02), (s * .06, .17, .02), (s * .065, .17 + s * .055, .02), (s * .11, .17 + s * .055, .02)], .005, GALV, sides=7, smooth=2), box((.055, .018, .04), (s * .1, .161 + s * .055, .02), "#22242a r0.5", r=.006)]
    bar += [lathe([(.026, 0), (.027, .004), (.025, .014), (.016, .023), (.004, .026), (.004, .03), (0, .031)], GALV, (.075, .607, -.055), sides=18), box((.006, .012, .024), (.096, .607, -.04), GALV, r=.002, steps=1)]
    fender = []
    for k in range(9):
        a = math.radians(20 + 125 * k / 8)
        fender.append([(px, .17 + (.19 + .006 * (1 - (px / .026) ** 2)) * math.sin(a), .02 + (.19 + .006 * (1 - (px / .026) ** 2)) * math.cos(a)) for px in (-.028, -.02, 0, .02, .028, .02, 0, -.02)])
    bar.append(loft(fender, red, crease=70))
    wheels = {}
    for name, r in (("wheel_front", .17), ("wheel_back", .12)):
        w = [lathe([(r - .03, -.011), (r - .012, -.013), (r - .003, -.008), (r, 0), (r - .003, .008), (r - .012, .013), (r - .03, .011)], "#22242a r0.9", sides=28, crease=60), lathe([(r - .031, -.011), (r - .036, -.008), (r - .038, 0), (r - .036, .008), (r - .031, .011)], cream, sides=28, crease=60)]
        w += [lathe([(0, -.024), (.012, -.024), (.012, -.016), (.02, -.014), (.02, .014), (.012, .016), (.012, .024), (0, .024)], GALV, sides=14)]
        for i in range(12):
            a = math.tau * i / 12
            w.append(tube([(.018 * math.cos(a + .3), .009 * (-1) ** i, .018 * math.sin(a + .3)), ((r - .037) * math.cos(a), 0, (r - .037) * math.sin(a))], .0013, GALV, sides=4))
        wheels[name] = shade(w, .02, .4)
    export(WHERE + "tricycle.glb", {"frame": shade(frame_, .05, .45), "bar": shade(bar, .05, .45), **wheels})
    move([bpy.data.objects["bar"]], (0, 0, .24), (0, 20, 0))
    move([bpy.data.objects["wheel_front"]], (0, .17, .26), (0, 20, 90))
    move([bpy.data.objects["wheel_back"]], (.2, .12, -.28), (0, 0, 90))
    return None, (.9, .8, 1.1), (0, .3, 0)


def yard():
    """The swings, the doghouse, the clothesline, the sprinkler, the lemonade stand and the sawhorse."""
    red, out, hook = "#b5483c r0.5", {}, 2.02
    made = []
    for s in (-1, 1):
        made += [tube([(s * 1.55, 0, k * .85), (s * 1.4, hook + .05, k * .02)], .024, red, sides=12) for k in (-1, 1)]
        made += [tube([(s * 1.512, .55, -.62), (s * 1.512, .55, .62)], .016, red, sides=10)] + [lathe([(.021, -.02), (.021, .02)], GALV, (s * 1.512, .55, k * .625), (90, 0, 0), sides=10) for k in (-1, 1)]
        made += [lathe([(.045, 0), (.045, .01), (.03, .016)], "#8e9296 r0.5", (s * 1.55, 0, k * .85), sides=14) for k in (-1, 1)]
        made += [box((.09, .1, .1), (s * 1.4, hook + .0, 0), red, r=.012)]
    made.append(tube([(-1.46, hook + .05, 0), (1.46, hook + .05, 0)], .028, red, sides=14))
    for i in (0, 1):
        for s in (-1, 1):
            x = -.62 + 1.24 * i + s * .2
            made += [lathe([(.031, -.014), (.034, -.012), (.034, .012), (.031, .014)], GALV, (x, hook + .05, 0), (0, 0, 90), sides=16), tube([(x, hook + .02, -.008), (x, hook - .0, -.012), (x, hook - .012, 0), (x, hook - .0, .012), (x, hook + .02, .008)], .004, GALV, sides=6, smooth=3)]
    out["swings"] = shade(made, .08, .4)
    # One swing: chains and a seat, hung from the origin.
    made, low = [], -1.58
    for s in (-1, 1):
        links = 34
        for k in range(links):
            y = -.012 - (1.5 - .012) * (k + .5) / links
            l = .029
            path = [(0, y + l, 0), (.0085, y + l * .7, 0), (.0085, y - l * .7, 0), (0, y - l, 0), (-.0085, y - l * .7, 0), (-.0085, y + l * .7, 0), (0, y + l, 0)]
            if k % 2:
                path = [(0, py, px) for px, py, pz in path]
            made.append(tube([(s * .2 + px, py, pz) for px, py, pz in path], .0026, "#9a9ea2 r0.3 m0.9", sides=4, caps=False))
        made += [tube([(s * .2, -1.5, 0), (s * .2, low + .05, .06), (s * .2, low, .062)], .005, "#9a9ea2 r0.3 m0.9", sides=6), tube([(s * .2, -1.5, 0), (s * .2, low + .05, -.06), (s * .2, low, -.062)], .005, "#9a9ea2 r0.3 m0.9", sides=6)]
    seat = []
    for i in range(11):
        u = i / 5 - 1
        sag = .02 * (1 - u * u)
        seat.append([(u * .23, low - sag + y, z) for y, z in ((0, -.085), (.012, -.088), (.02, -.08), (.018, 0), (.02, .08), (.012, .088), (0, .085), (-.004, 0))])
    made.append(loft(seat, "#2e3a52 r0.5", low=True, high=True))
    out["swing"] = shade(made, .03, .4)
    # The doghouse: lapped boards, a shingled roof with an edge, and a cushion.
    mint, made = "#a3cdb4 r0.5", []
    for s in (-1, 1):
        for k in range(6):
            made.append(box((.016, .1, .88), (s * (.365 + .004), .04 + .09 * k, 0), mint, r=.003, steps=1, turn=(0, 0, -s * 4)))
        made += [box((.045, .54, .045), (s * .365, .03, z), GLOSS_, r=.003, steps=1) for z in (-.44, .44)]
    for k in range(6):
        made.append(box((.72, .1, .016), (0, .04 + .09 * k, -.445), mint, r=.003, steps=1, turn=(4, 0, 0)))
    arch = [(.18 * math.cos(math.pi * i / 12), .3 + .17 * math.sin(math.pi * i / 12)) for i in range(13)]
    front = [(-.375, 0), (-.18, 0), *arch[::-1], (.18, 0), (.375, 0), (.375, .56), (0, .83), (-.375, .56)]
    made.append(cut_out(front, .026, mint, (0, .02, .44), r=.002))
    band = [(x * 1.18, .3 + (y - .3) * 1.18 if y > .3 else y) for x, y in arch]
    made.append(cut_out([(-.2124, 0), *band[::-1], (.2124, 0), (.18, 0), *arch, (-.18, 0)], .014, GLOSS_, (0, .02, .46), r=.002))
    made.append(cut_out([(-.375, .56), (.375, .56), (0, .83)], .02, mint, (0, .02, -.44)))
    made += [box((.76, .035, .94), (0, .015, 0), "#8d7352 r0.9", r=.004, steps=1), box((.66, .5, .004), (0, .06, -.43), "#7c5c3e r0.9")]
    for s in (-1, 1):
        lean = -s * math.degrees(math.atan2(.27, .375))
        made += [box((.55, .016, 1.06), (s * .21, .708, 0), "#8d7352 r0.9", turn=(0, 0, lean))]
        for k in range(5):  # Courses of shingles.
            t = (k + .5) / 5
            for j in range(9):
                made.append(box((.135, .009, 1.08 / 9 - .004), (s * (.47 - .46 * t), .555 + .33 * t + .008, -.54 + 1.08 * (j + .5) / 9 + (.02 if k % 2 else -.02) * (0 < j < 8)), ("#6d6a72 r0.9", "#64616a r0.9", "#76737b r0.9")[(j * 7 + k * 3) % 3], turn=(0, 0, lean + s * -3)))
        made += [box((.56, .035, .02), (s * .21, .688, z), GLOSS_, r=.003, steps=1, turn=(0, 0, lean)) for z in (-.535, .535)]
    made.append(box((.1, .012, 1.08), (0, .888, 0), "#64616a r0.9", r=.004, steps=1))
    from furniture import seat_cushion
    made += seat_cushion(.58, .07, .7, (0, .1, 0), "#b5483c", (0, 0, 0), .5)
    out["doghouse"] = shade(made, .12, .5)
    out["bowl"] = shade([lathe([(0, .012), (.09, .012), (.096, .04), (.099, .072), (.104, .078), (.109, .073), (.112, .04), (.126, .004), (.122, 0), (.09, .003)], "#c9d2d6 r0.3 m0.9", sides=32, crease=50)], .04, .4)
    coil = [(math.cos(a) * r, .012 + h, math.sin(a) * r) for a, r, h in ((i * .33, .1 + .0009 * i + .012 * math.sin(i * .21), .0011 * i * (.8 + .2 * math.sin(i))) for i in range(70))]
    leash = [tube(coil + [(.2, .012, .06), (.26, .01, .02)], .0062, "#8c2f2b r0.9", sides=6, smooth=2), tube([(.26, .01, .02), (.275, .01, .012), (.3, .01, .02), (.302, .01, .034), (.285, .01, .038), (.265, .01, .026)], .003, GALV, sides=6, smooth=2), lathe([(.006, 0), (.006, .014)], GALV, (.252, .004, .02), sides=8)]
    out["leash"] = shade(leash, .03, .4)
    export(WHERE + "yard.glb", out)
    return {"swings": (-1.6, 0), "swing": (-2.22, 2.02), "doghouse": (1.2, 0), "bowl": (1.95, 0), "leash": (.5, 0)}, (.6, 1.6, 4.6), (.0, .8, 0)


def _painted(size, at, color, seed, turn=(0, 0, 0), along="x"):
    """A board with a coat of paint that has worn through to the wood along its edges and at some knots."""
    thing = board(size, (0, 0, 0), (1, 1, 1), .004, along=along)
    long = max(size)
    cuts = [min(30, max(1, round(s / .034))) for s in size]
    grid = bmesh.new()
    grid.from_mesh(thing.data)
    for k, (axis, n) in enumerate(((Vector((1, 0, 0)), cuts[0]), (Vector((0, 0, 1)), cuts[1]), (Vector((0, 1, 0)), cuts[2]))):
        for i in range(1, n):
            where = axis * (size[(0, 1, 2)[k]] * (i / n - (.5 if k != 1 else 0)))
            bmesh.ops.bisect_plane(grid, geom=grid.verts[:] + grid.edges[:] + grid.faces[:], plane_co=where, plane_no=axis)
    grid.to_mesh(thing.data)
    grid.free()
    paint(thing, "suburb_old_paint")
    coat, bare = Vector(kit._linear(color)), Vector((.21, .13, .075))
    away = Vector((seed * 5.1, seed * 2.3, seed * 9.7))

    def worn(p, old):
        q = [abs(v) for v in (p.x / size[0] * 2, p.y / size[1] * 2 - 1, p.z / size[2] * 2)]
        edge = max(sorted(q)[1] - .93, 0) * 9
        streak = noise.noise(Vector((p.x * (3 if along == "x" else 30), p.y * (3 if along == "y" else 30), p.z * (3 if along == "z" else 30))) + away)
        spot = noise.noise(p * 11 + away)
        gone = min(1, max(0, (edge * .5 + streak * .75 + spot * .45 - .5) * 3.2))
        tone = .93 + .12 * streak
        return coat * tone * (1 - gone) + bare * (1 + .5 * streak) * gone
    tint(thing, worn)
    thing.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn)
    bpy.context.view_layer.update()
    return thing


def _nail(at, turn=(90, 0, 0)):
    return lathe([(.0052, 0), (.0046, .0014), (0, .0018)], "#6a5a4c r0.5", at, turn, sides=6)


def _lemon(at, turn=(0, 0, 0), s=1.0, seed=0, finish="#ffffff r0.5"):
    """A whole lemon lying on its side along x: its nipple, its stalk end and pores in the peel."""
    row = [(0, -.0385), (.0035, -.038), (.0075, -.0345), (.0155, -.029), (.0225, -.019), (.0262, -.006), (.0265, .006), (.0225, .019), (.0145, .029), (.0078, .0345), (.0052, .0385), (.0032, .0415), (0, .0422)]
    fruit = lathe([(r * s, h * s) for r, h in row], finish, sides=26, crease=90)
    modify(fruit, "SUBSURF", levels=1, subdivision_type="SIMPLE")
    rumple(fruit, .0011 * s, .017, seed)
    rumple(fruit, .0007 * s, .0032, seed + 3)
    fair, deep, green = (Vector(kit._linear(c)) for c in ("#f7d93c", "#e3ac14", "#b9b63a"))
    away = Vector((seed * 3.1, seed, 0))

    def peel(p, c):
        k = .5 + .5 * noise.noise(p / .013 + away)
        end = max(0, (abs(p.y) - .027 * s) / (.013 * s))
        return fair.lerp(deep, .55 * k).lerp(green, .45 * min(1, end)) * (1 - .22 * max(0, noise.noise(p / .0036 + away)))
    tint(fruit, peel)
    modify(fruit, "DECIMATE", ratio=.45)
    fruit.matrix_world = Matrix.Translation(game(at[0], at[1] + .0262 * s, at[2])) @ turned(*turn) @ turned(0, 0, 90)
    bpy.context.view_layer.update()
    return fruit


def _cut_lemon(at, turn=(0, 0, 0), thick=.0045, r=.026, half=False):
    """A slice of lemon lying flat, or half a lemon with its cut face up."""
    pith, flesh = "#fbf3cf r0.5", "#f3d95a r0.3"
    if half:
        made = [_lemon((0, 0, 0), s=1.0, seed=7)]
        grid = bmesh.new()
        whole = made[0]
        whole.matrix_world = turned(0, 0, 0)
        grid.from_mesh(whole.data)
        bmesh.ops.bisect_plane(grid, geom=grid.verts[:] + grid.edges[:] + grid.faces[:], plane_co=(0, 0, 0), plane_no=(0, 0, 1), clear_outer=True)
        grid.to_mesh(whole.data)
        grid.free()
        base, top = -.036, 0
        whole.matrix_world = Matrix.Translation(game(0, 0, 0))
    else:
        made = [lathe([(0, 0), (r * .97, 0), (r, thick * .5), (r * .97, thick), (r * .9, thick)], "#f0c728 r0.5", sides=20, crease=60)]
        base, top = 0, thick
    faces = (top + .0004,) if half else (top + .0004, -.0004)
    for y in faces[:1]:
        way = 1 if y > thick / 2 or half else -1
        disk = [(0, 0), (r * .955, 0)] if way < 0 else [(r * .955, 0), (0, 0)]
        made.append(lathe(disk, pith, (0, y, 0), sides=20))
        for i in range(9):
            a, wide = math.tau * i / 9 + .2, math.tau / 9 * .5 - .055
            edge = [(math.cos(a) * r * .13, math.sin(a) * r * .13)] + [(math.cos(a + wide * t) * r * (.8 + .05 * (1 - abs(t))), math.sin(a + wide * t) * r * (.8 + .05 * (1 - abs(t)))) for t in (-1, -.6, 0, .6, 1)]
            seg = cut_out(edge, .0012, flesh, (0, y, 0), (-90, 0, 0))
            tint(seg, lambda p, c: c * (.86 + .3 * abs(noise.noise(p / .0035))))
            made.append(seg)
    lift = .036 * .9 if half else 0
    for one in made:
        one.matrix_world = Matrix.Translation(game(at[0], at[1] + lift, at[2])) @ turned(*turn) @ one.matrix_world
    bpy.context.view_layer.update()
    return made


def _stand():
    """Facing +z, with the seller behind it. lemonade.gd puts the jar, the pitcher and the cups on it."""
    cream, yellow, red = "#f2ecdb", "#edd277", "#b8453a"
    made = [_painted((1.3 + .012 * math.sin(i * 5), .022, .162), (.004 * math.sin(i * 3), .755 + .0006 * i, -.167 + .167 * i), cream, i, (0, .15 * math.sin(i * 7), 0)) for i in range(3)]
    made += [_nail((s * .605, .7765, -.167 + .167 * i + q), (0, 0, 0)) for s in (-1, 1) for i in range(3) for q in (-.045, .045)]
    made += [_painted((1.24, .16, .018), (0, .06 + .168 * i, .232), yellow, 10 + i, (0, 0, .35 * math.sin(i * 2.3))) for i in range(4)]
    for s in (-1, 1):
        made += [board((.045, 1.6 if z > 0 else .755, .035), (s * .618, 0, z), PINE, .004, along="y") for z in (.262, -.2)]
        made += [board((.03, .06, .42), (s * .605, .68, .02), PINE, .003, along="z"), board((.03, .06, .42), (s * .605, .12, .02), PINE, .003, along="z")]
        made += [_nail((s * (.6 - .02 * q), .11 + .168 * i + .05 * q, .2415)) for i in range(4) for q in (0, 1)]
        made += [_nail((s * .618, y, .2795)) for y in (.19, .71)]
    # The sign is two boards on battens, with their screws through to the back.
    made += [_painted((1.36, .145, .018), (0, 1.28 + .152 * i, .292), yellow, 20 + i, (0, 0, .3 * (-1) ** i)) for i in (0, 1)]
    made += [board((.05, .27, .016), (x, 1.29, .275), PINE, .003, along="y") for x in (-.3, .3)]
    made += [_nail((x + q, y, .2668), (-90, 0, 0)) for x in (-.3, .3) for y in (1.33, 1.38, 1.48, 1.53) for q in (-.012, .012)]
    # A scalloped edge along the counter, pinned at the top.
    scallop = [(-.65, .0)] + [(-.65 + 1.3 * i / 130, -.05 - .034 * abs(math.sin(math.pi * i / 13))) for i in range(131)] + [(.65, 0)]
    frill = cut_out(scallop, .003, "#ffffff", (0, .776, .258))
    modify(frill, "REMESH", mode="VOXEL", voxel_size=.0065)
    modify(frill, "DECIMATE", ratio=.3)
    bend(frill, lambda p: Vector((p.x, p.y, p.z + (.004 * math.sin(p.x * 29) + .003 * math.sin(p.x * 61 + 1)) * min(1, -p.y * 14))))
    made.append(cloth(frill, red))
    # A shelf under the counter for a crate of lemons, and a bucket's worth of sugar.
    made += [board((1.2, .018, .1), (0, .18, -.12 + .11 * i), PINE, .002, along="x") for i in range(3)]
    for z in (-.15, .1):
        made += [board((.5, .05, .01), (-.28, .2 + .062 * k, z), (.98, .82, .58), .002, along="x") for k in range(3)]
    for x in (-.525, -.035):
        made += [board((.012, .18, .25), (x, .2, -.025), (.98, .82, .58), .002, along="z")]
    for i in range(18):
        a = i * 2.39996
        made.append(_lemon((-.28 + .19 * math.cos(a) * math.sqrt((i % 9 + .5) / 9), .3 + .03 * (i // 9), -.025 + .085 * math.sin(a) * math.sqrt((i % 9 + .5) / 9)), (40 * math.sin(i), 77 * i, 30 * math.cos(i * 3)), 1.0, i))
        modify(made[-1], "DECIMATE", ratio=.11)
    sack = lathe([(.0, 0), (.075, .002), (.095, .03), (.098, .09), (.09, .15), (.062, .185), (.03, .2), (.034, .214), (.05, .235), (.044, .236), (.02, .212), (0, .21)], "#ffffff", (.32, .198, -.02), sides=30, crease=80)
    modify(sack, "SUBSURF", levels=1, subdivision_type="SIMPLE")
    rumple(sack, .012, .06, 2)
    rumple(sack, .005, .02, 5)
    made += [cloth(sack, "#e9e1cd"), tube([(.32 + .031 * math.cos(a), .4, -.02 + .031 * math.sin(a)) for a in (math.tau * i / 14 for i in range(15))], .0035, "#a98a58 r0.9", sides=5)]
    # On the counter: a board with a lemon being cut, more lemons, a saucer of slices and paper napkins under a stone.
    top = .778
    chop = board((.25, .014, .17), (0, 0, 0), (.62, .4, .22), .006, along="x")
    made += move([chop], (.2, top, -.135), (0, 7, 0))
    made += [_lemon((.262, top + .014, -.165), (0, 35, 0), 1.0, 31), *_cut_lemon((.165, top + .014, -.16), (0, 0, 0), half=True), *_cut_lemon((.205, top + .0144, -.1), (0, 20, 0)), *_cut_lemon((.226, top + .0172, -.112), (0, 75, -11))]
    blade = loft([[(x, y, z) for y, z in ((0, -w), (.0012, -w * .2), (.0016, w), (0, w))] for x, w in ((0, .0085), (.07, .0082), (.1, .006), (.115, .0006))], "#d4d6d8 r0.3 m0.9", low=True, high=True, crease=20)
    grip = loft([[(x, .0045 + math.sin(a) * h, math.cos(a) * w) for a in (math.tau * i / 12 for i in range(12))] for x, w, h in ((-.095, .003, .002), (-.092, .008, .0045), (-.05, .0078, .0048), (-.01, .0095, .0045), (.002, .0088, .003))], "#6b3a22 r0.5", low=True, high=True, crease=50)
    made += move([blade, grip], (.14, top + .015, -.095), (0, 14, 0))
    for i, (x, z, a) in enumerate(((-.58, -.17, 20), (-.52, -.2, 110), (-.6, -.105, 70), (-.545, -.135, 160))):
        made.append(_lemon((x, top + (.032 if i == 3 else 0), z), (0, a, 8 if i == 3 else 0), 1.0, 40 + i))
    saucer = lathe([(0, .002), (.034, .002), (.038, 0), (.042, .002), (.072, .012), (.0735, .0138), (.071, .014), (.04, .006), (0, .0055)], "#dfe9ea r0.3", (-.2, top, -.165), sides=36, crease=60)
    made.append(saucer)
    for i in range(5):
        a = i * 1.25
        made += _cut_lemon((-.2 + .024 * math.cos(a), top + .0072 + .0036 * i, -.165 + .024 * math.sin(a)), (5 * math.sin(i * 2), 40 * i, 9 * math.cos(i)))
    for i in range(9):
        made.append(cloth(box((.115, .0022, .115), (-.4, top + .0021 * i, -.185), "#ffffff", r=.0008, steps=1, turn=(0, 5 * math.sin(i * 2.7), 0)), ("#f3efe4", "#eadfca")[i % 2]))
    stone = lathe([(0, 0), (.022, .001), (.031, .01), (.027, .021), (.012, .027), (0, .028)], "#8b8a84 r0.9", (-.395, top + .019, -.187), sides=20, crease=90)
    rumple(stone, .005, .025, 4)
    made.append(tint(stone, lambda p, c: c * (.8 + .5 * (.5 + .5 * noise.noise(p / .006)))))
    # A ring or two where wet cups have stood.
    made += [lathe([(.0245, 0), (.0275, .0002)][::-1], "#d9c9a4 r0.5", (x, top + .0012, z), sides=26) for x, z in ((-.06, .17), (-.3, .1), (.27, .16))]
    return shade(made, .06, .5)


def lawn():
    """The clothesline and what hangs on it, the sprinkler, the lemonade stand, the sawhorse."""
    out = {}
    arms, high = 1.45, 1.95
    out["pole"] = shade([tube([(0, 0, 0), (0, 1.3, 0)], .024, GALV, sides=14), tube([(0, 1.3, 0), (0, high + .12, 0)], .02, GALV, sides=14), lathe([(.028, 0), (.03, .01), (.03, .05), (.026, .06)], "#4d7ab5 r0.5", (0, 1.27, 0), sides=14), lathe([(.07, 0), (.07, .012), (.034, .03), (.028, .05)], "#b9b4a8 r0.9", sides=18), lathe([(.022, 0), (.024, .008), (.016, .02), (0, .026)], "#4d7ab5 r0.5", (0, high + .12, 0), sides=12)], .05, .4)
    top = [lathe([(.026, -.03), (.04, -.025), (.04, .025), (.026, .03)], "#4d7ab5 r0.5", (0, -.46, 0), sides=16), lathe([(.026, -.03), (.036, -.025), (.036, .025), (.026, .03)], "#4d7ab5 r0.5", (0, .06, 0), sides=16)]
    for i in range(4):
        a = math.tau * i / 4
        way = Vector((math.sin(a), 0, math.cos(a)))
        far = way * arms + Vector((0, .08, 0))
        top += [tube([tuple(way * .03 + Vector((0, -.45, 0))), tuple(far)], .0115, GALV, sides=8), tube([tuple(way * .03 + Vector((0, .06, 0))), tuple(way * .62 + Vector((0, -.22, 0)))], .007, GALV, sides=6), lathe([(0, -.014), (.014, -.01), (.014, .012), (0, .016)], "#4d7ab5 r0.5", tuple(far), sides=10)]
        b2 = a + math.tau / 4
        nxt = Vector((math.sin(b2), 0, math.cos(b2)))
        for line in range(4):
            k = arms * (.4 + .18 * line)
            p, q, lift = way * k, nxt * k, Vector((0, .02 * line, 0))
            top.append(tube([tuple(p + lift + (q - p) * t - Vector((0, .12 * t * (1 - t), 0))) for t in (j / 6 for j in range(7))], .0026, "#e8ece8 r0.9", sides=4))
    out["line_top"] = shade(top, .04, .35)
    # A shirt pegged by its hem... by its shoulders, as the script has it: the line is at the origin.
    from furniture import tuple_dark
    outline = [(-.17, -.62), (.17, -.62), (.185, -.16), (.31, -.42), (.4, -.38), (.29, -.12), (.2, .0), (.075, .012), (.05, -.02), (0, -.035), (-.05, -.02), (-.075, .012), (-.2, 0), (-.29, -.12), (-.4, -.38), (-.31, -.42), (-.185, -.16)]
    shirt = cut_out(outline, .004, "#ffffff")
    modify(shirt, "REMESH", mode="VOXEL", voxel_size=.0125)
    modify(shirt, "DECIMATE", ratio=.32)

    def hang(p):
        fall = max(0, -p.y)
        wave = .02 * math.sin(p.x * 26 + 1) * min(1, fall * 3) + .009 * math.sin(p.x * 47 + p.y * 9) * min(1, fall * 4) + .012 * math.sin(p.y * 8 + 1) * fall
        side = 1 if p.z > 0 else -1
        belly = .014 * max(0, 1 - (p.x / .19) ** 2) * min(1, fall * 5)
        return Vector((p.x * (1 - .05 * fall), p.y, p.z * .7 + wave + side * belly))
    bend(shirt, hang)
    shirt.data.shade_smooth()
    white = "#f1efe8"
    made = [cloth(shirt, white)]
    front = lambda x, y: .02 * math.sin(x * 26 + 1) * min(1, -y * 3) + .009 * math.sin(x * 47 + y * 9) * min(1, -y * 4) + .012 * math.sin(y * 8 + 1) * -y + .014 * min(1, -y * 5) + .0035
    made.append(cloth(tube([(0, y, front(0, y) - .002) for y in (-.04 - .058 * i for i in range(11))], .0045, "#ffffff", sides=5), tuple_dark(white, .95)))
    made += [lathe([(.0052, 0), (.005, .0015), (0, .002)], "#d8d4c8 r0.3", (0, -.09 - .1 * k, front(0, -.09 - .1 * k) + .0025), (90, 0, 0), sides=8) for k in range(5)]
    for s in (-1, 1):  # The collar's points, and a pocket.
        flap = cut_out([(0, 0), (.072 * s, .034), (.082 * s, .002), (.05 * s, -.05)] if s > 0 else [(0, 0), (-.05, -.05), (-.082, .002), (-.072, .034)], .003, "#ffffff", (0, -.028, .009), (-12, 0, 0), r=.001)
        made.append(cloth(flap, tuple_dark(white, .97)))
        peg = [board((.0085, .066, .009), (s * .15, -.03, z), (.95, .72, .46), .002, along="y") for z in (-.006, .006)] + [tube([(s * .15 - .006, .008, 0), (s * .15 + .006, .008, 0)], .006, GALV, sides=7)]
        made += peg
    out["shirt"] = shade(made, .03, .45)
    from furniture import folded
    taken = folded(.27, .045, .22, white)
    taken += [cloth(tube([(-.05, .05, -.02), (-.055, .058, -.075), (0, .062, -.095), (.055, .058, -.075), (.05, .05, -.02)], .008, "#ffffff", sides=6, smooth=3), tuple_dark(white, .96))] + [lathe([(.0052, 0), (.005, .0015), (0, .002)], "#d8d4c8 r0.3", (0, .0475, -.0 + .035 * k), sides=8) for k in range(3)]
    out["shirt_folded"] = shade(taken, .03, .4)
    # The sprinkler: a ring for a foot, a post and a two-armed head; and the timer on its tap.
    green = "#3a7a55 r0.3"
    foot = [lathe([(.1, .0), (.104, .006), (.1, .014), (.09, .014), (.086, .006), (.09, 0)], green, sides=28)] + [box((.19, .008, .014), (0, .004, 0), green, r=.003, steps=1, turn=(0, a, 0)) for a in (0, 60, 120)]
    foot += [lathe([(.03, .004), (.03, .02), (.02, .03), (.013, .06), (.013, .15), (.018, .155), (.018, .172), (.01, .178)], BRASS, sides=16), tube([(0, .018, 0), (.0, .02, .06), (0, .022, .13)], .012, BRASS, sides=10)]
    out["sprinkler"] = shade(foot, .04, .4)
    head = [lathe([(.016, -.012), (.019, -.006), (.019, .01), (.012, .02), (0, .022)], BRASS, sides=14)]
    for s in (-1, 1):
        head += [tube([(0, 0, 0), (0, .006, s * .05), (s * .008, .016, s * .078), (s * .02, .024, s * .09)], .0055, BRASS, sides=8, smooth=3), lathe([(.0075, 0), (.0075, .01), (.004, .014), (.003, .012), (0, .012)], BRASS, (s * .0185, .0225, s * .0885), (45 * s, 35 * s, 0), sides=10)]
    out["sprinkler_head"] = shade(head, .03, .4)
    ivory = "#e8e4d6 r0.3"
    timer = [loft([[(px, py, z) for px, py in rounded(w, h, .022, 0, 0, 4)] for w, h, z in ((.11, .15, 0), (.125, .165, .006), (.13, .17, .02), (.13, .17, .05), (.122, .162, .064), (.108, .148, .07))], ivory, high=True, crease=50), lathe([(.05, .07), (.05, .0735), (.047, .075), (0, .075)], STEEL, (0, .01, 0), (90, 0, 0), sides=28)]
    timer[-1].matrix_world = Matrix.Translation(game(0, .01, 0)) @ turned(90, 0, 0)
    timer += [tube([(0, .08, .035), (0, .13, .035), (0, .15, .02), (0, .15, -.02)], .012, BRASS, sides=10, smooth=3), lathe([(.018, 0), (.018, .022)], BRASS, (0, -.108, .035), sides=6)]
    for k in range(9):
        a = math.radians(-150 + 37.5 * k)
        timer.append(box((.0016, .006, .0006), (.043 * math.sin(a), .01 + .043 * math.cos(a) - .003, .0752), IRON, turn=(0, 0, -math.degrees(a))))
    out["timer"] = shade(timer, .03, .4)
    dial = [lathe([(.036, -.004), (.036, .003), (.033, .006), (.018, .007), (0, .007)], green, (0, 0, 0), (90, 0, 0), sides=24), loft([ring(.064, .014, .006, 0, 0, 0, 2), ring(.06, .01, .004, .016, 0, 0, 2)], green, (0, 0, .005), (90, 0, 90), high=True), box((.004, .012, .002), (0, .017, .0205), "#f4f0e4 r0.5")]
    out["timer_dial"] = shade(dial, .02, .4)
    # The lemonade stand: old boards, painted once by hand, and what is laid out on it.
    out["stand"] = _stand()
    # A sawhorse.
    made = [board((1.1, .088, .04), (0, .66, 0), PINE, .003, along="x")]
    for x in (-.42, .42):
        for s in (-1, 1):
            leg_ = board((.088, .74, .022), (0, -.0, 0), PINE, .003, along="y")
            leg_.matrix_world = Matrix.Translation(game(x, .0, s * .25)) @ turned(-s * 17.5, 0, 0)
            made.append(leg_)
        made.append(wood(cut_out([(-.15, 0), (.15, 0), (.075, .22), (-.075, .22)], .012, "#ffffff", (x + .05, .4, 0), (0, 90, 0)), (.95, .8, .55), "x"))
    bpy.context.view_layer.update()
    out["sawhorse"] = shade(made, .08, .45)
    export(WHERE + "lawn.glb", out)
    return {"pole": (-1.7, 0), "line_top": (-1.7, 1.95), "shirt": (.3, 1.3), "shirt_folded": (.35, 0), "sprinkler": (0, 0), "sprinkler_head": (0, .19), "timer": (-.2, .8), "timer_dial": (.05, .8), "stand": (1.6, 0), "sawhorse": (3, 0)}, (.6, 1.6, 4.4), (.6, .8, 0)


def mower():
    """A gas mower, a wheel's middle .1 up and its handle toward +z. mower.gd says where hands go."""
    red, black, cream, ALLOY = "#b3322c r0.3", "#22242a r0.5", "#d8d4c8 r0.5", "#a9acae r0.3 m0.9"
    def plan(grow, y):
        # Round in front, square behind.
        out = [(-.2 - grow, .3 + grow), (-.235 - grow, .26 + grow)]
        out += [((.24 + grow) * math.cos(a) * (1 if abs(math.cos(a)) < .92 else 1), -.07 + (.235 + grow) * math.sin(a)) for a in (math.pi + math.pi * i / 18 for i in range(19))]
        out += [(.235 + grow, .26 + grow), (.2 + grow, .3 + grow)]
        return [(x, y, z) for x, z in out]
    made = [loft([plan(.006, .125), plan(.012, .128), plan(.012, .138), plan(0, .146), plan(0, .235), plan(-.012, .256), plan(-.045, .272), plan(-.1, .278), plan(-.108, .287), plan(-.13, .29)], red, high=True, crease=40)]
    made.append(loft([plan(.004, .126), plan(-.008, .127), plan(-.008, .235)], black, crease=60))
    # The chute at the side, with its flap.
    made.append(loft([[(.2, .15, -.12), (.2, .15, .09), (.2, .25, .08), (.2, .25, -.11)], [(.285, .135, -.13), (.285, .135, .1), (.285, .2, .1), (.285, .2, -.13)], [(.31, .13, -.13), (.31, .13, .1), (.31, .165, .1), (.31, .165, -.13)]], red, high=True, crease=30))
    # The engine: a foot, a finned cylinder toward the front, a shroud over the flywheel and a screen on top.
    made += [lathe([(.075, 0), (.09, .004), (.09, .02), (.078, .026), (.078, .06)], ALLOY, (0, .286, .02), sides=24)]
    for i in range(7):
        made.append(box((.1, .066, .0035), (0, .3, -.07 - .012 * i), ALLOY, r=.001, steps=1))
    made += [box((.075, .05, .085), (0, .308, -.105), ALLOY, r=.006), tube([(0, .333, -.147), (0, .333, -.182)], .0085, cream, sides=10), lathe([(.011, 0), (.012, .006), (.012, .022), (.007, .03)], black, (0, .333, -.172), (-90, 0, 0), sides=10)]
    made.append(tube([(0, .334, -.19), (.03, .35, -.185), (.065, .36, -.13), (.07, .355, -.06)], .0035, black, sides=6, smooth=4))
    made += [lathe([(.1, .0), (.112, .006), (.114, .05), (.106, .064), (.088, .07), (.084, .078), (.06, .0835)], cream, (0, .33, .02), sides=32), lathe([(.06, .083), (.05, .078), (.02, .078), (.016, .084), (.0, .085)], black, (0, .33, .02), sides=24)]
    made += [box((.004, .003, .05), (.036 * math.sin(a), .409, .02 + .036 * math.cos(a)), black, turn=(0, math.degrees(a), 0)) for a in (math.tau * i / 14 for i in range(14))]
    # The tank with its cap, the muffler, the carburetor's filter and the starter's grip.
    made += [box((.075, .072, .15), (.128, .305, .05), red, r=.022, steps=3), lathe([(.02, 0), (.021, .004), (.021, .014), (.016, .018), (0, .019)], black, (.128, .376, .075), sides=16)]
    made += [box((.05, .055, .085), (-.115, .305, -.05), "#5a4c42 r0.9", r=.01), *[box((.003, .032, .004), (-.141, .316, -.078 + .013 * i), black) for i in range(5)]]
    made += [lathe([(.032, 0), (.034, .006), (.034, .04), (.028, .046), (0, .048)], black, (.1, .335, -.06), sides=18), lathe([(.004, 0), (.004, .01)], ALLOY, (.1, .382, -.06), sides=8)]
    made += [box((.05, .02, .02), (-.13, .4, .05), black, r=.008), tube([(-.13, .41, .05), (-.105, .39, .045)], .003, cream, sides=6)]
    made += [lathe([(.007, 0), (.006, .004), (0, .005)], ALLOY, (.088 * math.cos(a), .4, .02 + .088 * math.sin(a)), sides=6) for a in (.6, 2.2, 3.8, 5.4)]
    # Wheels with tread, a hub and a bolt.
    for s in (-1, 1):
        for z in (-.24, .24):
            tire = [lathe([(.06, -.02), (.088, -.024), (.097, -.02), (.1, -.012), (.1, .012), (.097, .02), (.088, .024), (.06, .02)], "#22242a r0.9", sides=28, crease=40)]
            tire += [box((.007, .006, .046), (.0985 * math.sin(a), .0985 * math.cos(a) - .003, 0), "#22242a r0.9", turn=(0, 0, -math.degrees(a))) for a in (math.tau * i / 20 for i in range(20))]
            for one in tire[1:]:
                one.matrix_world = turned(90, 0, 0) @ one.matrix_world
            hub = [lathe([(.061, .016), (.052, .012), (.046, .02), (.02, .026), (.017, .032), (0, .033)], cream, sides=20), lathe([(.009, .032), (.009, .038), (0, .039)], ALLOY, sides=6), lathe([(.061, -.018), (0, -.018)], cream, sides=20)]
            made += move(tire + hub, (s * .27, .1, z), (0, 0, -90 * s))
        made += [box((.012, .06, .05), (s * .243, .1, z), ALLOY, r=.004, steps=1) for z in (-.2, .24)]
    # The handle: two bent tubes on brackets, a crossbar, a rubber grip and the throttle with its cable.
    steel, up = "#c8ccce r0.3 m0.9", [(-.2, .22, .27), (-.2, .62, .53), (-.2, .92, .72), (-.185, .965, .75), (-.14, .98, .76), (.14, .98, .76), (.185, .965, .75), (.2, .92, .72), (.2, .62, .53), (.2, .22, .27)]
    made += [tube(up, .0115, steel, sides=12), tube([(-.14, .98, .76), (.14, .98, .76)], .0165, "#22242a r0.9", sides=14), tube([(-.2, .6, .517), (.2, .6, .517)], .008, steel, sides=8)]
    made += [lathe([(.0175, -.003), (.0195, 0), (.0175, .003)], "#22242a r0.9", (-.13 + .02 * i, .98, .76), (0, 0, 90), sides=12) for i in range(14)]
    for s in (-1, 1):
        made += [box((.016, .07, .05), (s * .212, .205, .262), red, r=.004, steps=1), lathe([(.01, 0), (.01, .006), (0, .008)], steel, (s * .2, .235, .285), (0, 0, -90 * s), sides=8), lathe([(0, 0), (.012, .001), (.015, .01), (.005, .016), (.005, .026)], black, (s * .211, .6, .517), (0, 0, -90 * s), sides=10)]
    made += [box((.03, .05, .035), (.19, .84, .67), black, r=.006, turn=(-32, 0, 0)), box((.006, .034, .01), (.175, .885, .69), red, r=.002, steps=1, turn=(-60, 0, 0)), tube([(.19, .84, .66), (.185, .7, .575), (.19, .5, .44), (.17, .4, .28), (.12, .36, .1)], .0035, black, sides=6, smooth=4)]
    export(WHERE + "mower.glb", {"mower": shade(made, .08, .5)})
    return {"mower": (0, 0)}, (1.0, 1.0, 1.0), (0, .42, .12)


def lemonade():
    """The jar and the pitcher, of glass, what is in the pitcher, and a paper cup."""
    cream = "#f7f4ec r0.5"
    jar = [lathe([(0, .004), (.046, .004), (.05, 0), (.055, .006), (.057, .02), (.057, .095), (.05, .112), (.046, .118), (.046, .124), (.05, .126), (.05, .131), (.046, .135), (.043, .131), (.043, .115), (.053, .094), (.053, .02), (.046, .01), (0, .01)], "glass", sides=36, crease=70)]
    # The jar's thread, and a paper label tied round its neck.
    jar += [tube([(.0475 * math.cos(a), .1195 + .003 * a / math.tau, .0475 * math.sin(a)) for a in (math.tau * i / 28 for i in range(43))], .0012, "glass", sides=5)]
    label = loft([[(.0582 * math.sin(a), y, .0582 * math.cos(a)) for a in (-.62 + 1.24 * i / 14 for i in range(15))] for y in (.036, .078)], "#f1e7c9 r0.9", crease=80)
    jar += [label, tube([(.0495 * math.cos(a), .1135, .0495 * math.sin(a)) for a in (math.tau * i / 24 for i in range(25))], .0016, "#b9935a r0.9", sides=5)]
    # A pitcher pressed with flutes, a thick foot and a rolled lip.
    outline = [(.0, .006), (.056, .006), (.06, 0), (.068, .004), (.071, .012), (.077, .035), (.0785, .06), (.071, .12), (.063, .17), (.0615, .195), (.067, .226), (.0685, .23), (.067, .2335), (.063, .23), (.057, .195), (.058, .168), (.066, .119), (.073, .06), (.072, .036), (.062, .016), (0, .015)]
    pitcher = lathe(outline, "glass", sides=72, crease=70)

    def lip(p):
        far = math.hypot(p.x, p.z)
        if far > .0665 and p.y < .15:
            a = math.atan2(p.z, p.x)
            p = p * (1 - .022 * abs(math.sin(a * 12)) * min(1, (.15 - p.y) / .03) * min(1, p.y / .012)) + Vector((0, p.y * .022 * abs(math.sin(a * 12)) * min(1, (.15 - p.y) / .03) * min(1, p.y / .012), 0))
        k = max(0, (p.y - .185) / .045) * max(0, p.x / .066) ** 6
        return Vector((p.x + .024 * k, p.y + .004 * k, p.z))
    bend(pitcher, lip)
    grip = tube([(-.058, .195, 0), (-.085, .205, 0), (-.118, .19, 0), (-.122, .14, 0), (-.1, .09, 0), (-.074, .068, 0)], .0085, "glass", sides=14, smooth=5)
    # Lemonade with cubes of ice, slices and a sprig of mint, still full to two thirds.
    full = [lathe([(0, 0), (.0612, .0005), (.071, .021), (.072, .045), (.0655, .102), (.0605, .1395), (.059, .1405), (0, .1405)], "#ecd060 r0.05 a0.62", (0, .0155, 0), sides=40, crease=60)]
    for i in range(7):
        a, r = i * 2.4, .013 + .0125 * math.sqrt(i)
        full.append(box((.021, .02, .021), (math.cos(a) * r, .1425 + .003 * math.sin(i * 2) - .004 * (i % 2), math.sin(a) * r), "#eef5f4 r0.05 a0.5", r=.004, turn=(17 * math.sin(i), 50 * i, 15 * math.cos(i * 2))))
    for i, (x, y, z, lean) in enumerate(((.03, .147, .02, 24), (-.026, .149, -.024, -20), (.046, .085, -.02, 82), (-.03, .07, .046, 78), (.004, .05, .062, 84))):
        full += _cut_lemon((x, y, z), (lean, 55 * i + 20, 10), .0042, .0245)
    for i in range(6):
        a = i * 1.1
        leaf = loft([[(w, .0015 * math.sin(math.pi * t) + abs(k) * .002, t * .028) for k, w in ((-1, -wide), (0, 0), (1, wide))] + [(0, -.0004, t * .028)] for t, wide in ((0, .001), (.3, .0075), (.65, .0085), (1, .0005))], "#4f8a34 r0.5", crease=80)
        full += move([leaf], (-.006, .1605 + .003 * i, .012), (-30 + 8 * i, 60 * i, 0))
    full.append(tube([(-.006, .14, .012), (-.007, .165, .013), (-.004, .182, .012)], .0014, "#5d8f3e r0.5", sides=6))
    cup = [lathe([(0, .005), (.0255, .005), (.026, 0), (.0275, 0), (.037, .09), (.0385, .092), (.038, .095), (.036, .094), (.0355, .09), (.0265, .008), (0, .008)], cream, sides=30, crease=60), lathe([(.0295, .016), (.03, .0215), (.0296, .0215)], "#5f9a8c r0.5", sides=30), lathe([(.0322, .04), (.0352, .0675), (.0348, .0675)], "#ecc84a r0.5", sides=30)]
    export(WHERE + "lemonade.glb", {"jar": jar, "pitcher": [pitcher, grip], "full": full, "cup": cup})
    return {"jar": (.2, 0), "pitcher": (0, 0), "full": (0, 0), "cup": (-.2, 0)}, (.1, .35, .6), (.05, .1, 0)


def tree():
    """The trunk and the branches of a tree 3.9 tall, on its cross of boards. tree.gd hangs the leaves."""
    def limb(points, radii, sides=12, seed=0, flare=0):
        rings = []
        for k, (at, r) in enumerate(zip(points, radii)):
            before, after = Vector(points[max(k - 1, 0)]), Vector(points[min(k + 1, len(points) - 1)])
            way = (after - before).normalized()
            across = way.cross(Vector((0, 0, 1)) if abs(way.z) < .8 else Vector((1, 0, 0))).normalized()
            up = way.cross(across)
            ring_ = []
            for i in range(sides):
                a = math.tau * i / sides
                knobby = 1 + .07 * math.sin(3 * a + k * .7 + seed) + .05 * math.sin(5 * a - k * 1.1 + seed) + (flare * max(0, math.sin(4 * a + seed)) if k == 0 else flare * .35 * max(0, math.sin(4 * a + seed)) if k == 1 else 0)
                ring_.append(tuple(Vector(at) + (across * math.cos(a) + up * math.sin(a)) * r * knobby))
            rings.append(ring_)
        thing = loft(rings, "museum_bark", high=True, crease=80)
        if sum(p.normal.dot(p.center) for p in thing.data.polygons if False) < 0:
            thing.data.flip_normals()
        return thing
    made = [limb([(0, .0, 0), (.0, .07, 0), (.004, .2, .003), (.015, .6, .01), (.022, 1.1, .012), (.008, 1.6, .004), (-.02, 2.1, .0), (-.03, 2.6, .01), (-.02, 3.1, .0)], [.115, .088, .072, .064, .06, .055, .044, .03, .012], 16, 0, .5)]
    for i in range(6):
        a, low = math.tau * i / 6 + .3 * math.sin(i * 2.3), 1.38 + .13 * i
        far, high = .5 + .1 * math.sin(i * 1.7), low + .62 + .12 * math.cos(i * 3)
        c, s = math.cos(a), math.sin(a)
        joint = (c * far * .42, low + .2, s * far * .42)
        made.append(limb([(0, low, 0), (c * far * .18, low + .06, s * far * .18), joint, (c * far * .75, (low + high) / 2 + .12, s * far * .75), (c * far, high, s * far)], [.036, .03, .023, .016, .006], 9, i))
        b_ = a + .6 * (-1) ** i
        made.append(limb([joint, (joint[0] + .14 * math.cos(b_), low + .33, joint[2] + .14 * math.sin(b_)), (joint[0] + .3 * math.cos(b_), low + .52, joint[2] + .3 * math.sin(b_))], [.017, .012, .005], 7, i + 3))
    made += [box((.52, .03, .09), (0, .0, 0), "#7c6242 r0.9", r=.004, steps=1, turn=(0, 45, 0)), box((.52, .03, .09), (0, .001, 0), "#8a6d4a r0.9", r=.004, steps=1, turn=(0, -45, 0))]
    export(WHERE + "tree.glb", {"trunk": shade(made, .1, .4)})
    return {"trunk": (0, 0)}, (1.6, 1.6, 3.6), (0, 1.5, 0)


GROUPS = {one.__name__: one for one in (lantern, mailbox, signs, tricycle, yard, lawn, mower, lemonade, tree)}

if __name__ == "__main__":
    for name in sys.argv[2:] or GROUPS:
        start()
        spots, eye, to = GROUPS[name]()
        if len(sys.argv) > 1 and sys.argv[1] != "-":
            for one in bpy.context.scene.objects:
                if spots is not None and not one.name.startswith("Look"):
                    x, y = spots.get(one.name, (90, 0))
                    one.location = game(x, y, 0)
            see(sys.argv[1].replace(".png", f"_{name}.png"), eye, to, (1100, 700), 38)
