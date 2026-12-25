#!/usr/bin/env python3
"""The Bureau's seats: the molded shell, the steel beam it is bolted to, the children's chair and the clerks' chair.

  blender-python tools/waiting/models/seating.py [folder for pictures]
"""
from parts import *

# The shell from its front lip to the top of its back: (forward, up, half its width, how much its edges rise or come forward).
BEND = [(.240, .390, .180, 0), (.243, .402, .198, 0), (.238, .419, .212, .002), (.222, .433, .222, .007), (.19, .440, .23, .014), (.14, .437, .236, .021), (.08, .430, .24, .026),
        (.02, .425, .242, .029), (-.04, .424, .242, .031), (-.1, .429, .241, .033), (-.148, .441, .24, .036), (-.183, .463, .238, .042), (-.206, .497, .236, .05), (-.22, .54, .235, .056),
        (-.23, .59, .234, .055), (-.24, .645, .232, .05), (-.25, .7, .228, .042), (-.259, .75, .222, .032), (-.267, .79, .211, .02), (-.274, .812, .197, .01), (-.283, .822, .186, .004), (-.293, .82, .182, .002)]


def shell(finish="#ffffff r0.3", wide=1.0, tall=1.0):
    """One sheet of plastic, bent once, with a rolled lip all round and a slot to lift it by."""
    across, dots, faces = 14, [], []
    rows = len(BEND)
    for v, (z, y, half, rise) in enumerate(BEND):
        back = min(max((v - 8) / 5, 0), 1)
        for u in range(across + 3): # One more on each side for the lip.
            x = max(-1, min(1, (u - 1) / across * 2 - 1))
            curl = abs(x) ** 2.6
            px, py, pz = x * half * wide, y + curl * rise * (1 - back), z + curl * rise * back
            if u in (0, across + 2): # The edge rolls out and away.
                ends = min(1, v / 3, (rows - 1 - v) / 3)
                px += math.copysign(.0045, x) * ends
                py -= .012 * (1 - back) * ends
                pz -= .012 * back * ends
            dots.append(game(px, py * tall, pz))
    n = across + 3
    for v in range(rows - 1):
        for u in range(n - 1):
            faces.append((v * n + u, v * n + u + 1, (v + 1) * n + u + 1, (v + 1) * n + u))
    mesh = bpy.data.meshes.new("shell")
    mesh.from_pydata(dots, [], faces)
    thing = kit._add("shell", mesh, finish)
    thing.data.shade_smooth()
    return thing


def scuffs(at, color):
    """Paler where people sit and lean."""
    seat = math.exp(-((at.x / .13) ** 2 + ((at.z - .02) / .12) ** 2)) if at.y < .47 else 0
    back = math.exp(-((at.x / .12) ** 2 + ((at.y - .68) / .08) ** 2)) if at.y > .5 else 0
    grey = 1 - .06 * (seat + back)
    under = .82 if at.y < .41 else 1
    return color * grey * under


def beam():
    made = [box((2.9, .06, .06), (0, .3, -.02), STEEL, r=.006)]
    for side in (-1, 1):
        made.append(box((.006, .066, .066), (side * 1.452, .297, -.02), BLACK, r=.003))
        x = side * .87
        # A pedestal: a cast foot, thicker in its middle, a tapered post and a clamp under the beam.
        foot = loft([face(.05, .012, .005, -.27, x, .02, 2), face(.062, .018, .007, -.262, x, .023, 2), face(.066, .024, .009, -.2, x, .026, 2), face(.074, .046, .012, -.06, x, .036, 2), face(.074, .046, .012, .02, x, .036, 2),
                     face(.066, .024, .009, .17, x, .026, 2), face(.062, .018, .007, .215, x, .023, 2), face(.05, .012, .005, .223, x, .02, 2)], STEEL)
        made.append(foot)
        made += [lathe([(.016, 0), (.019, .003), (.019, .009), (.008, .011), (.008, .02)], RUBBER, (x, 0, z), sides=10) for z in (-.235, .19)]
        made.append(loft([ring(.056, .056, .012, .05, x, -.02, 2), ring(.05, .05, .012, .08, x, -.02, 2), ring(.05, .05, .012, .27, x, -.02, 2), ring(.07, .062, .012, .288, x, -.02, 2), ring(.12, .068, .006, .294, x, -.02, 2), ring(.12, .068, .006, .301, x, -.02, 2)], STEEL))
        made += [t for k in (-1, 1) for t in [lathe([(.008, 0), (.008, .006), (.0065, .007), (0, .007)], CHROME, (x + k * .046, .2935, -.02), (180, 0, 0), sides=6, crease=20)]]
    for i in range(5):
        x = (i - 2) * .58
        # A saddle over the beam and two arms that spread to the shell.
        made.append(box((.1, .012, .078), (x, .358, -.02), STEEL, r=.003, steps=1))
        for s in (-1, 1):
            made.append(tube([(x + s * .04, .366, .02), (x + s * .09, .386, .09), (x + s * .125, .417, .14)], .009, STEEL, sides=6, smooth=2))
            made.append(tube([(x + s * .04, .366, -.05), (x + s * .09, .384, -.09), (x + s * .125, .419, -.12)], .009, STEEL, sides=6, smooth=2))
    return made


def small_chair():
    """The same kind of shell for a child, on bent chrome legs."""
    seat = shell(ORANGE)
    seat.matrix_world = Matrix.Translation(game(0, .012, -.002)) @ Matrix.Diagonal((.64, .62, .655, 1))
    bpy.context.view_layer.update()
    seat = modify(seat, "SOLIDIFY", thickness=.005, offset=-1)
    made = [seat]
    for s in (-1, 1):
        x = s * .115
        made.append(tube([(x * 1.28, .006, .135), (x, .24, .09), (x, .262, .05), (x, .262, -.06), (x, .24, -.09), (x * 1.28, .006, -.15)], .0075, CHROME, sides=8, smooth=4))
        made += [lathe([(.009, 0), (.0115, .002), (.0115, .016), (.0085, .02)], RUBBER, (x * 1.28, 0, z), sides=10) for z in (.135, -.15)]
    made += [tube([(-.115, .262, z), (.115, .262, z)], .006, CHROME, sides=6) for z in (.05, -.06)]
    return made


def clerk_chair(cloth):
    """An office chair of its time: two cushions with piping, a bent spine and a five-star foot on casters. It faces -z."""
    def cushion(w, h, d, r, at, turn, crown):
        def level(k, inset):
            return ring(w - 2 * inset, d - 2 * inset, r, k, steps=5)
        pad = loft([level(0, .028), level(.008, .008), level(h * .4, 0), level(h * .66, 0), level(h * .88, .012), level(h * .97, .035), level(h * 1.02 + crown * .6, .09), level(h * 1.03 + crown, .16)], cloth, crease=70)
        pipe = tube([(x, h * .52, z) for x, _, z in ring(w + .004, d + .004, r, 0, steps=5)] + [(ring(w + .004, d + .004, r, 0, steps=5)[0][0], h * .52, ring(w + .004, d + .004, r, 0, steps=5)[0][2])], .0045, "#1f1a15 r0.5", sides=5, caps=False)
        for thing in (pad, pipe):
            thing.data.shade_smooth()
        lay(pad)
        return place([pad, pipe], at, turn)
    made = cushion(.5, .075, .48, .1, (0, .455, 0), (0, 0, 0), .012)
    made += cushion(.43, .065, .36, .11, (0, .81, .262), (-83, 0, 0), .012)
    # Hard shells under and behind the cushions.
    made.append(loft([ring(.3, .3, .06, .425, steps=3), ring(.42, .4, .08, .437, steps=3), ring(.46, .44, .09, .458, steps=3)], BLACK))
    made.append(place(loft([ring(.24, .18, .05, 0, steps=3), ring(.37, .3, .09, .012, steps=3), ring(.4, .33, .1, .03, steps=3)], BLACK), (0, .815, .292), (-83, 0, 0))[0])
    made.append(tube([(0, .425, .08), (0, .42, .22), (0, .45, .31), (0, .58, .335), (0, .8, .3)], .017, BLACK, sides=8, smooth=4))
    made.append(lathe([(.034, .12), (.034, .2), (.024, .205), (.024, .33), (.02, .335), (.02, .43)], CHROME, sides=16))
    made.append(lathe([(.02, .075), (.045, .08), (.05, .1), (.045, .125), (.034, .13)], BLACK, sides=16))
    made.append(tube([(.02, .415, 0), (.2, .41, -.02), (.235, .405, -.02)], .006, CHROME, sides=6))
    made.append(ball(.016, (.24, .405, -.02), BLACK, sides=8, rows=5))
    for i in range(5):
        a = math.tau * i / 5 + math.pi / 2
        leg = [loft([face(.044, .04, .012, .03, 0, .1, 2), face(.038, .034, .01, .12, 0, .096, 2), face(.028, .02, .008, .275, 0, .082, 2), face(.02, .012, .005, .285, 0, .08, 2)], CHROME),
               lathe([(.006, .045), (.006, .08)], STEEL, (0, 0, .27), sides=6)]
        for s in (-1, 1):
            leg.append(lathe([(.004, -.008), (.02, -.008), (.0255, -.005), (.0255, .005), (.02, .008), (.004, .008)], BLACK, (s * .012, .026, .285), (0, 0, 90), sides=12))
        leg.append(loft([oval(.022, .046, .02, 0, .28, 8), oval(.024, .056, .045, 0, .28, 8), oval(.014, .03, .057, 0, .277, 8)], BLACK))
        made += place(leg, (0, 0, 0), (0, math.degrees(a), 0))
    return made


if __name__ == "__main__":
    folder = pictures()
    start()
    one = tint(shell(), scuffs)
    if folder:
        paint(one, ORANGE)
        rest = beam()
        shade([one, *rest], .06, .5)
        see(folder + "/chair.png", (.9, 1.1, 1.3), (0, .5, 0), zoom=45)
        see(folder + "/chair_low.png", (-1.2, .45, -1.1), (-.6, .4, 0), zoom=35)
        start()
        small_chair()
        see(folder + "/small.png", (.6, .7, .9), (0, .28, 0), zoom=50)
        start()
        clerk_chair("#5a4632 r0.9")
        see(folder + "/clerk.png", (.9, 1.1, 1.3), (0, .5, 0), zoom=45)
        see(folder + "/clerk_front.png", (-.9, 1.2, -1.2), (0, .5, 0), zoom=45)
        start()
        one = tint(shell(), scuffs)
    export("seats/shell", {"shell": [one]})
    start()
    export("seats", {"beam": beam()})
    start()
    export("small_chair", {"small_chair": small_chair()})
    for color in ("brown", "rust", "mustard"):
        start()
        export("chair_" + color, {"chair": clerk_chair("office80_fabric_" + color)})
