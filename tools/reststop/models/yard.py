#!/usr/bin/env python3
"""The rest stop's pool, field and roof. Run with Blender's Python: [DIR to draw into] [names]."""
from parts import *

ALU = "#c3cacb r0.35 m0.8"
PALE = "#c4ccca" # Paint on the boards of the field.
WEB = ("#dfe6e4 r0.55", "#12908c r0.55")


def pool():
    """The water is 8 by 4 at y = .012, made by pool.gd. The edge is low enough to step on."""
    out = []
    dice = __import__("random").Random(8)
    nose = [(-.215, -.02), (.150, -.02), (.170, .022), (.176, .040), (.170, .058), (.152, .068), (-.200, .070), (-.212, .062), (-.215, .050)]
    # Cast stones with a rolled inner edge, and dark joints between them.
    for q in (1, -1):
        for i in range(14):
            stone = profile([(z, y) for z, y in nose], .608, "reststop_coping", closed=True, smooth=40)
            out += moved([stone], (-4.03 + i * .62, 0, -2.14 * q), (0, 0 if q > 0 else 180, 0))
        for i in range(6):
            stone = profile([(z, y) for z, y in nose], .638, "reststop_coping", closed=True, smooth=40)
            out += moved([stone], (-4.14 * q, 0, -1.6275 + i * .651), (0, 90 if q > 0 else -90, 0))
    for thing in out:
        tone = dice.uniform(.90, 1.06)
        thing.data.color_attributes.remove(thing.data.color_attributes["Color"])
        layer = thing.data.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        for dot in layer.data:
            dot.color = (tone, tone, tone * .99, 1)
    joint = [box((8.70, .060, .30), (0, -.002, q * 2.155), "#59625f r0.55") for q in (1, -1)] + [box((.30, .060, 3.95), (q * 4.155, -.002, 0), "#59625f r0.55") for q in (1, -1)]
    # Tiles along the water's edge.
    tile = [box((8.0, .060, .010), (0, -.006, q * 1.997), "tile_teal") for q in (1, -1)] + [box((.010, .060, 4.0), (q * 3.997, -.006, 0), "tile_teal") for q in (1, -1)]
    # The ladder: two rails bent like canes, standing in flanges, with treads that go under.
    rail = []
    for x in (-3.25, -2.75):
        rail += [tube([(x, -.02, 1.86), (x, .50, 1.86), (x, .80, 1.90), (x, .86, 2.08), (x, .80, 2.28), (x, .50, 2.36), (x, .06, 2.38)], .021, CHROME, sides=12, smooth=4)]
        rail += [lathe([(.050, 0), (.050, .006), (.034, .016), (.022, .020)], CHROME, (x, .070, 2.38), sides=18)]
    # A post for the light's switch, and a round lid over the skimmer.
    post = [lathe([(.075, 0), (.075, .010), (.040, .016), (.032, .03), (.030, 1.16), (.036, 1.165), (.036, 1.185), (0, 1.195)], ALU, (4.9, 0, 3.28), sides=16)]
    post += [box((.13, .185, .075), (4.9, 1.008, 3.348), "#8a9496 r0.35 m0.8", r=.010, steps=2), frame(.115, .170, .006, .004, DULL, (4.9, 1.10, 3.3865), corner=.010, r=0, steps=1)] + screws([(4.9, 1.10 + d, 3.386) for d in (-.070, .070)], radius=.005)
    post += [limb([(4.9, .02, 3.322), (4.9, 1.02, 3.322)], [.010, .010], DULL, sides=8)]
    lid = [lathe([(.125, 0), (.125, .004), (.115, .007), (0, .007)], "#d9dedb r0.55", (3.0, .069, 2.17), sides=24), lathe([(.012, .007), (.010, .0085), (0, .008)], "#7d8482 r0.55", (3.05, .069, 2.17), sides=8)]
    return {"Edge": out + joint + tile + rail + post + lid}


def ring_():
    """A life ring with a rope through its four bands."""
    out = [lathe([(.35 + .108 * math.cos(a), .062 * math.sin(a)) for a in [math.tau * i / 14 - math.pi / 2 for i in range(15)]], "#e4e8e4 r0.35 m0.2", sides=36, crease=180)]
    for k in range(4):
        a = math.tau * k / 4 + .4
        band = [(.35 + .112 * math.cos(b), .066 * math.sin(b)) for b in [math.tau * i / 14 for i in range(14)]]
        points = [((r * math.cos(a + d)), y, r * math.sin(a + d)) for d in (-.11, 0, .11) for r, y in band]
        out += [solid(points, [(j + i, j + (i + 1) % 14, j + 14 + (i + 1) % 14, j + 14 + i) for j in (0, 14) for i in range(14)], "#d8501c r0.35 m0.2", smooth=180)]
        rope = [((.468 + .035 * math.sin(math.pi * t)) * math.cos(a + math.tau / 4 * t), .010 - .020 * math.sin(math.pi * t), (.468 + .035 * math.sin(math.pi * t)) * math.sin(a + math.tau / 4 * t)) for t in [i / 8 for i in range(9)]]
        out += [tube(rope, .006, "#d8d2be r0.55", sides=6)]
    return {"Ring": out}


def lounger():
    """A chaise of tube and vinyl straps. The seat's top is at .34, and the back leans at 32 degrees behind z = -.30."""
    lean = math.radians(32)
    back = lambda t: (.335 + t * math.sin(lean), -.30 - t * math.cos(lean))
    out = []
    for x in (-.31, .31):
        y1, z1 = back(.74)
        out += [tube([(x, .325, .90), (x, .325, -.28), (x, back(.05)[0] - .008, back(.05)[1]), (x, y1, z1)], .0135, ALU, sides=10)]
        out += [tube([(x, .32, .72), (x * 1.02, .16, .76), (x * 1.02, .013, .72)], .0125, ALU, sides=8, smooth=3)]
        out += [tube([(x, .32, -.18), (x * 1.02, .16, -.22), (x * 1.02, .013, -.18)], .0125, ALU, sides=8, smooth=3)]
        out += [lathe([(.016, 0), (.016, .030), (0, .032)], BLACK, (x * 1.02, 0, z), sides=10) for z in (.72, -.18)]
        # A stay that holds the back up, on a notched bar.
        out += [tube([(x * .96, back(.40)[0], back(.40)[1]), (x * .96, .20, back(.40)[1] - .02), (x * .96, .20, -.20)], .008, ALU, sides=8)]
    y1, z1 = back(.74)
    out += [tube([(-.31, .325, .90), (.31, .325, .90)], .0135, ALU, sides=10), tube([(-.31, y1, z1), (.31, y1, z1)], .0135, ALU, sides=10), tube([(-.31, .19, .74), (.31, .19, .74)], .010, ALU, sides=8), tube([(-.31, .19, -.20), (.31, .19, -.20)], .010, ALU, sides=8)]
    # Straps go round the tubes and dip a little between them.
    def strap(y, z, tilt, tone):
        section = 9
        points = []
        for face in (0, 1):
            for i in range(section + 1):
                t = 2 * i / section - 1
                dip = -.012 * (1 - t * t) + (.004 if face == 0 else .001)
                for d in (-.0215, .0215):
                    ty, tz = dip + .013 * (1 if abs(t) < 1 else .2), d
                    points.append((t * .327, y + ty * math.cos(tilt) + tz * math.sin(tilt), z - ty * math.sin(tilt) + tz * math.cos(tilt)))
        m, k = 2, (section + 1) * 2
        faces = [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(section)] + [(k + i * 2 + 2, k + i * 2 + 3, k + i * 2 + 1, k + i * 2) for i in range(section)]
        faces += [(i * 2 + d, i * 2 + 2 + d, k + i * 2 + 2 + d, k + i * 2 + d) for i in range(section) for d in (0, 1)]
        return solid(points, faces, tone, smooth=30)
    for i in range(23):
        z = .865 - i * .0505
        out += [strap(.325, z, 0, WEB[1] if i in (4, 5, 13, 14) else WEB[0])]
    for i in range(13):
        y, z = back(.07 + i * .0515)
        out += [strap(y - .010, z, -lean, WEB[1] if i in (5, 6) else WEB[0])]
    return {"Lounger": shade(out, reach=.05, strength=.45, rays=8)}


def lawn_chair():
    """A folding chair of flat tube with woven webbing. Its seat is at .39."""
    out = []
    for x in (-.28, .28):
        out += [tube([(x, .012, .33), (x, .40, .235), (x, .60, .205), (x, .608, .17)], .0125, ALU, sides=8, smooth=3)]
        out += [tube([(x, .608, .20), (x, .612, .0), (x, .606, -.31)], .0115, ALU, sides=8)]
        out += [box((.042, .018, .40), (x, .612, -.045), "#e4e0d2 r0.55", r=.008, steps=2)] # The arm.
        out += [tube([(x * .93, .012, -.36), (x * .93, .37, -.215), (x * .93, .385, .20)], .0115, ALU, sides=8, smooth=3)]
        out += [tube([(x * .93, .37, -.20), (x * .93, .62, -.285), (x * .93, .925, -.375)], .0115, ALU, sides=8)]
        out += [lathe([(.010, 0), (.010, .010), (0, .012)], DULL, (x * 1.045, y, z), (0, 0, -90 if x > 0 else 90), sides=8) for y, z in ((.40, .235), (.606, -.29))]
    out += [tube([(-.28, .016, .33), (.28, .016, .33)], .0115, ALU, sides=8), tube([(-.26, .016, -.36), (.26, .016, -.36)], .0115, ALU, sides=8), tube([(-.26, .925, -.375), (.26, .925, -.375)], .0115, ALU, sides=8), tube([(-.26, .385, .21), (.26, .385, .21)], .0115, ALU, sides=8), tube([(-.26, .375, -.195), (.26, .375, -.195)], .010, ALU, sides=8)]
    def web(place, u0, u1, v0, v1, across, k, tone, first, step):
        """A band over the frame, `place(u, v, up)` in meters, that goes over and under those it crosses from `first`, each a `step` on."""
        steps = 16 if across else 2 * round((v1 - v0) / step)
        points = []
        for i in range(steps + 1):
            t = i / steps
            along = u0 + (u1 - u0) * t if across else v0 + (v1 - v0) * t
            up = .0026 * math.cos(math.pi * ((along - first) / step + k + across))
            for d in (-.0225, .0225):
                u, v = (u0 + (u1 - u0) * t, v0 + d) if across else (u0 + d, v0 + (v1 - v0) * t)
                points.append(place(u, v, up))
        return solid(points, [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(steps)], tone, smooth=180, close=False)
    sag = lambda u, v, w, h: -.016 * (1 - (u / w) ** 2) * max(0, 1 - ((v - h) / h) ** 2)
    seat = lambda u, v, up: (u, .3995 + sag(u, v, .26, .20) + up, .21 - v)
    lean = math.atan2(.375 - .20, .925 - .37)
    rest = lambda u, v, up: (u, .385 + v * math.cos(lean) + (up + sag(u, v, .26, .27)) * math.sin(lean), -.188 - v * math.sin(lean) + (up + sag(u, v, .26, .27)) * math.cos(lean))
    for i in range(8):
        x = -.2065 + i * .059
        out += [web(seat, x, x, .0, .405, False, i, WEB[i % 2], .045, .063), web(rest, x, x, .0, .56, False, i, WEB[i % 2], .055, .064)]
    for i in range(6):
        out += [web(seat, -.27, .27, .045 + i * .063, 0, True, i, WEB[(i // 2) % 2], -.2065, .059)]
    for i in range(8):
        out += [web(rest, -.27, .27, .055 + i * .064, 0, True, i, WEB[(i // 2) % 2], -.2065, .059)]
    return {"Chair": shade(out, reach=.05, strength=.4, rays=8)}


def fence():
    """Two meters of ranch fence that join end to end. A post stands at x = -.5 and one at .5."""
    out = []
    for i, x in enumerate((-.5, .5)):
        out += [wood(bevel(solid([(x + a * .046, y, c * .046) for y in (-.05, 1.0) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))] + [(x, 1.035, 0)], [(0, 1, 2, 3), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 8), (5, 6, 8), (6, 7, 8), (7, 4, 8)], "#ffffff"), .005, 1), PALE, i, along=3)]
    for k, y in enumerate((.40, .76)):
        out += [board((2.0, .125, .032), (0, y, .060), PALE, 4 + k, r=.004)]
        out += screws([(x + a, y + .0625 + b, .0755) for x in (-.5, .5) for a, b in ((-.018, .03), (.018, -.03))], DULL, .006)
    return {"Fence": shade(out, reach=.06, strength=.45, rays=8)}


def telescope():
    """A coin telescope. The `Head` turns around (0, 1.36, 0) and looks toward -Z."""
    teal = "#0f7a78 r0.35 m0.2"
    out = [lathe([(.20, 0), (.20, .018), (.185, .030), (.110, .045), (.085, .075), (.070, .12), (.062, .30), (.058, .84), (.070, .855)], teal, sides=24)]
    out += bolts([(.160 * math.cos(a), .030, .160 * math.sin(a)) for a in (.785, 2.356, 3.927, 5.498)], radius=.014, height=.012)
    out += [lathe([(.063, .50), (.067, .505), (.067, .52), (.063, .525)], CHROME, sides=24)]
    # The coin box.
    out += [box((.165, .235, .150), (0, .850, .034), STEEL, r=.022, steps=2), panel(.120, .180, .006, "#8f999b r0.35 m0.8", (0, .968, .110), corner=.014, r=.002)]
    out += [panel(.050, .060, .010, CHROME, (0, .998, .114), corner=.010, r=.003), box((.0045, .034, .003), (0, .981, .1185), BLACK), lathe([(.012, 0), (.012, .006), (.008, .009), (0, .009)], CHROME, (0, .915, .112), (90, 0, 0), sides=14)]
    # The neck and the yoke.
    out += [lathe([(.045, 1.075), (.050, 1.085), (.044, 1.10), (.040, 1.155), (.052, 1.165), (.052, 1.185), (0, 1.187)], teal, sides=20)]
    for x in (-.135, .135):
        out += [limb([(0, 1.178, 0), (x * .7, 1.186, 0), (x, 1.225, 0), (x, 1.36, 0)], [.020, .020, .019, .024], teal, sides=10)]
        out += [lathe([(.030, 0), (.030, .012), (.022, .018), (0, .019)], CHROME, (x + math.copysign(.012, x), 1.36, 0), (0, 0, -90 if x > 0 else 90), sides=16)]
    shade(out, reach=.05, strength=.45, rays=10)
    # The head: a fat body with a hood over its lens, and an eyepiece with a rubber cup.
    head = [lathe([(0, -.262), (.086, -.262), (.094, -.258), (.094, -.240), (.100, -.236), (.112, -.225), (.116, -.10), (.116, .085), (.108, .115), (.082, .150), (.060, .165), (.054, .175)], teal, turn=(90, 0, 0), sides=28)]
    head += [lathe([(.099, -.30), (.105, -.30), (.105, -.215), (.099, -.215)], teal, turn=(90, 0, 0), sides=28, crease=60)]
    head += [lathe([(.117, y), (.121, y + .003), (.121, y + .012), (.117, y + .015)], CHROME, turn=(90, 0, 0), sides=28) for y in (-.125, .075)]
    head += [lathe([(.050, .172), (.050, .205), (.044, .208), (.044, .214), (.052, .218), (.050, .236), (.036, .244), (.028, .236), (.026, .200), (0, .200)], BLACK, turn=(90, 0, 0), sides=20)]
    head += [tube([(q * .055, -.10, .10), (q * .085, -.135, .165), (q * .088, -.145, .235)], .0095, CHROME, sides=8) for q in (-1, 1)] # Two handles to turn it with.
    head += [tube([(q * .088, -.143, .175), (q * .088, -.146, .245)], .0135, BLACK, sides=8) for q in (-1, 1)]
    head += [box((.020, .022, .13), (0, .112, -.03), teal, r=.005, steps=1)]
    shade(head, reach=.05, strength=.45, rays=10)
    return {"Stand": out, "Head": head}


def vista_frame():
    out = []
    tone = "#6a4628"
    for q in (-1, 1):
        out += [board((.085, 1.62, .16), (q * .790, .0, -.02), tone, 3 + q, r=.005)]
    out += [board((1.50, .072, .16), (0, 1.03, -.02), tone, 7, r=.005), board((1.50, .072, .16), (0, 1.548, -.02), tone, 8, r=.005), board((1.74, .030, .20), (0, 1.62, -.02), tone, 9, r=.006)]
    out += [board((1.50, .09, .05), (0, .42, -.03), tone, 10, r=.005)]
    out += [frame(1.504, .452, .012, .016, "#2a1c12 r0.55", (0, 1.325, .046), corner=.003, r=0, steps=1)]
    out += [box((1.6, .54, .010), (0, 1.06, -.080), "#0a1014 r0.55")]
    out += bolts([(q * .790, y, .062) for q in (-1, 1) for y in (1.066, 1.584)], DULL, .010, .006, (90, 0, 0))
    return {"Frame": shade(out, reach=.06, strength=.45, rays=8)}


def string_lights():
    """Six meters of lamps between three posts. The lamps are where the props' data had them."""
    out, glow = [], []
    for x in (-3, 0, 3):
        out += [lathe([(.024, .02), (.022, 2.29), (.030, 2.30), (.030, 2.32), (0, 2.335)], ALU, (x, 0, 0), sides=12), lathe([(.11, 0), (.11, .010), (.05, .018), (.034, .10), (.026, .105)], DULL, (x, 0, 0), sides=16)]
        out += bolts([(x + .085 * math.cos(a), .010, .085 * math.sin(a)) for a in (.8, 2.9, 5.0)], radius=.008, height=.008)
        out += [tube([(x, 2.255, .020), (x, 2.262, .045), (x, 2.285, .045), (x, 2.29, .030)], .004, DULL, sides=6)]
    for x0 in (-3, 0):
        sag = lambda t: 2.27 - 1.2 * t * (1 - t)
        out += [tube([(x0 + 3 * i / 20, sag(i / 20), .012 * math.sin(math.pi * i / 20)) for i in range(21)], .0052, BLACK, sides=5)]
        for t, tone in ((.15, "#ffd8a0 r0.4 g3"), (.32, "#ff9a50 r0.4 g2.6"), (.5, "#ffd8a0 r0.4 g3"), (.68, "#5ae0d4 r0.4 g2.4"), (.85, "#ffd8a0 r0.4 g3")):
            at = (x0 + 3 * t, sag(t), 0)
            out += [lathe([(.012, -.052), (.0165, -.048), (.0165, -.012), (.010, -.002), (.007, .008), (0, .009)], BLACK, at, sides=12)]
            glow += [lathe([(0, -.142), (.018, -.139), (.031, -.124), (.036, -.104), (.032, -.082), (.021, -.064), (.013, -.052)], tone, at, sides=14)]
    return {"Lights": out + glow}


def vent():
    """A fan in a louvered housing on a curb, under a spun cap."""
    zinc, dark = "#8b9597 r0.35 m0.8", "#3a4244 r0.55"
    out = [box((.98, .16, .98), (0, 0, 0), "#4a5052 r0.55", r=.02, steps=1), ring(rounded(.98, .98, .02, steps=1), [(-.05, .172), (.020, .160), (.030, .120), (.026, .118)], zinc)]
    out += [box((.83, .46, .83), (0, .165, 0), dark)]
    for x in (-.44, .44):
        for z in (-.44, .44):
            out += [box((.05, .50, .05), (x, .155, z), zinc, r=.004, steps=1)]
    for turn in range(4):
        out += moved([box((.84, .062, .006), (0, .185 + i * .062, .448), zinc, turn=(-38, 0, 0)) for i in range(7)], (0, 0, 0), (0, turn * 90, 0))
    out += [box((.96, .030, .96), (0, .640, 0), zinc, r=.008, steps=1)]
    out += [lathe([(.30, .668), (.30, .74), (.29, .745)], zinc, sides=28), lathe([(.24, .755), (.40, .745), (.415, .752), (.41, .765), (.36, .815), (.25, .850), (.10, .866), (0, .870)], zinc, sides=32)]
    out += [box((.02, .10, .02), (.33 * math.cos(a), .665, .33 * math.sin(a)), dark) for a in (.8, 2.37, 3.94, 5.5)]
    out += screws([(x, .655, z) for x in (-.40, 0, .40) for z in (.4805, -.4805)], radius=.006)
    out += [limb([(.47, .02, -.30), (.52, .02, -.30), (.56, .05, -.30), (.56, .30, -.30), (.53, .34, -.30), (.46, .34, -.30)], [.012] * 6, DULL, sides=6)]
    return {"Vent": shade(out, reach=.07, strength=.5, rays=8)}


def antenna():
    """A television antenna on a mast, held by a foot and three wires."""
    out = [lathe([(.022, .02), (.022, 1.40), (.018, 1.41), (.018, 2.58), (0, 2.585)], ALU, sides=10), box((.26, .015, .26), (0, 0, 0), DULL, r=.003, steps=1), lathe([(.045, .015), (.030, .07), (.024, .075)], DULL, sides=12)]
    out += bolts([(a, .015, c) for a in (-.10, .10) for c in (-.10, .10)], radius=.010)
    out += [tube([(0, 2.1, -.62), (0, 2.1, .62)], .0095, ALU, sides=8), box((.05, .07, .07), (0, 2.065, 0), DULL, r=.006, steps=1), tube([(-.035, 2.12, .02), (-.035, 2.12, -.02)], .005, DULL, sides=6)]
    for i in range(9):
        half = .66 - i * .052
        z = -.58 + i * .145
        out += [tube([(-half, 2.1, z), (half, 2.1, z)], .0048, ALU, sides=6), box((.045, .020, .022), (0, 2.098, z), BLACK, r=.003, steps=1)]
    out += [tube([(-.22, 2.13, .10), (-.22, 2.07, .10), (.22, 2.07, .10), (.22, 2.13, .10), (-.22, 2.13, .10)], .004, ALU, sides=6)]
    for a in (.5, 2.6, 4.7): # The wires.
        out += [tube([(.02 * math.cos(a), 1.38, .02 * math.sin(a)), (.85 * math.cos(a), .02, .85 * math.sin(a))], .0022, DULL, sides=4), lathe([(.020, 0), (.016, .022), (0, .024)], DULL, (.85 * math.cos(a), 0, .85 * math.sin(a)), sides=8)]
    out += [tube([(0, 2.07, .10), (.03, 1.98, .04), (.026, 1.4, .0), (.028, .6, 0), (.030, .1, .0), (.12, .012, .06), (.45, .008, .20)], .0045, BLACK, sides=5, smooth=2)]
    red = [lathe([(.020, 2.585), (.022, 2.60), (.020, 2.632), (.010, 2.645), (0, 2.647)], "#ff3020 r0.4 g3", sides=12)]
    out += [lathe([(.024, 2.572), (.024, 2.588), (0, 2.589)], BLACK, sides=12)]
    return {"Antenna": out + red}


def parapet():
    """Two meters of the roof's low wall that join end to end, with its metal cap."""
    zinc = "#77827f r0.35 m0.8"
    out = [box((2.0, .43, .20), (0, 0, 0), "reststop_stucco")]
    cap = [(-.128, .372), (-.140, .366), (-.142, .372), (-.136, .392), (-.136, .446), (-.130, .452), (.130, .462), (.136, .458), (.136, .392), (.142, .372), (.140, .366), (.128, .372)]
    out += [profile(cap, 2.0, zinc, smooth=30)]
    out += [profile([(z * 1.022, y + .003) for z, y in cap], .11, zinc, (-.94, 0, 0), smooth=30)] # The lap at each joint.
    out += screws([(x, .395, .1365) for x in (-.5, .1, .7)], zinc, .007)
    out += [profile([(.100, .0), (.150, .0), (.1005, .09)], 2.0, "#33393a r0.55", smooth=20)] # Tar where it meets the roof.
    return {"Parapet": out}


VIEWS = {
    "pool": [((-1.2, 1.4, 4.4), (-2.9, .2, 2.0), 45), ((5.6, 1.4, 4.4), (4.4, .3, 2.8), 40)], "ring": [((.6, .5, .8), (0, 0, 0), 45)], "lounger": [((1.3, 1.1, 1.7), (0, .35, -.05), 42)], "lawn_chair": [((.8, 1.0, 1.4), (0, .45, 0), 42), ((-.9, .9, -1.2), (0, .45, 0), 42)],
    "fence": [((1.0, 1.2, 1.9), (0, .5, 0), 42)], "telescope": [((.6, 1.6, 1.1), (0, 1.15, 0), 42), ((1.0, 1.5, -1.4), (0, .9, 0), 40)], "vista_frame": [((1.0, 1.5, 2.2), (0, .95, 0), 40)], "string_lights": [((.5, 2.0, 2.2), (-.6, 2.0, 0), 38)],
    "vent": [((1.2, 1.2, 1.7), (0, .4, 0), 42)], "antenna": [((1.4, 2.0, 2.4), (0, 1.5, 0), 38)], "parapet": [((1.2, 1.0, 1.4), (0, .25, 0), 42)],
}

if __name__ == "__main__":
    names = {n: ((lambda n=n: globals()["ring_" if n == "ring" else n])(), n != "ring") for n in VIEWS}
    run(names, VIEWS)
