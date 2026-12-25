#!/usr/bin/env python3
"""The furniture of the motel's office, in art/models/reststop_<thing>/.

  office.py [look] [desk register key_board key switches pigeonholes sofa plant bucket]
"""
import random

from rooms import *
from motel_parts import _add, _linear

FELT = "reststop_pile #173735"


def desk():
    """The counter, 3.2 m long. Guests stand at +Z, the clerk at -Z."""
    out = [plain(box((3.18, .92, .50), (0, .08, .035), PALE, r=.002)), box((3.12, .085, .47), (0, 0, .025), "#15191b r0.5")]
    # Panels of veneer between battens, with a rail above and below.
    for i in range(5):
        x = -1.272 + i * .636
        out.append(plain(box((.600, .70, .012), (x, .175, .287), PALE, r=.002)))
    for i in range(6):
        out.append(box((.036, .92, .024), (-1.59 + i * .636, .08, .290), WALNUT, r=.005))
    out += [along(box((3.2, tall, .026), (0, y, .291), WALNUT, r=.005)) for y, tall in ((.08, .095), (.875, .125))]
    # Laminate with a ribbed metal edge.
    top = "#12605e r0.5"
    out.append(plain(box((3.232, .030, .692), (0, 1.020, 0), top, r=.004)))
    out.append(trim([(-1.616, 1.002, .346), (1.616, 1.002, .346), (1.616, 1.002, -.346), (-1.616, 1.002, -.346)][::-1], [(-.012, 0), (.002, 0), (.004, .004), (.002, .010), (.004, .016), (.002, .022), (.004, .028), (.004, .034), (.002, .040), (-.004, .046), (-.012, .047)][::-1], STEEL, up=(0, 1, 0), closed=True))
    # The clerk's side: open shelves and three drawers.
    out += [plain(box((3.14, .90, .004), (0, .09, -.217), "#2c1c12 r0.5"))]
    out += [box((.022, .92, .085), (x, .08, -.255), WALNUT, r=.003) for x in (-1.59, -.60, .40, 1.59)] + [along(box((3.18, .024, .085), (0, y, -.255), WALNUT, r=.003)) for y in (.08, .975)]
    out += [along(box((.97, .022, .080), (x, .50, -.252), PALE, r=.003)) for x in [-1.095]] + [along(box((1.17, .022, .080), (.995, .50, -.252), PALE, r=.003))]
    for i in range(3):
        out.append(along(box((.968, .272, .020), (-.10, .122 + i * .285, -.288), PALE, r=.004)))
        for part in pull(0, 0, 0, .14):
            part.matrix_world = Matrix.Translation(game(-.10, .30 + i * .285, -.298)) @ turned(0, 180, 0) @ part.matrix_world
            out.append(part)
    return {"desk": far(out, .05)}


def register():
    """An open ledger whose right-hand page lies flat at y = .027 for the script to print."""
    cover = [box((.46, .004, .335), (0, 0, 0), "#1b3331 r0.5", r=.0018)]
    pages = []
    leaf_edge = lambda q: .0268 - .013 * max(0.0, (abs(q) - .150) / .07) ** 2 - .004 * math.exp(-((q + .214) / .012) ** 2)
    ring = [(-.216 + .432 * i / 24) for i in range(25)]
    pages.append(loft([[(x, .004, -.155) for x in ring] + [(x, leaf_edge(x), -.155) for x in ring[::-1]], [(x, .004, .155) for x in ring] + [(x, leaf_edge(x), .155) for x in ring[::-1]]], "#e3ddc8 r0.5", crease=40))
    lines = [box((.003, .0006, .312), (s * .2165, .006 + i * .003, 0), "#b9b29a r0.5") for s in (-1, 1) for i in range(3)]
    ribbon = [loft([[(.060, .0269, -.14), (.068, .0269, -.14)], [(.060, .0269, .150), (.068, .0269, .150)], [(.062, .018, .166), (.070, .018, .166)], [(.066, .002, .185), (.074, .002, .185)]], "#a8481c r0.5", cap=(False, False))]
    pen = [tube([(.262, .006, -.09), (.258, .006, .045)], .0045, "#12605e r0.5", sides=10), lathe([(.0045, 0), (.0012, .016), (0, .017)], CHROME, (.258, .006, .045), (90, 0, 0), sides=10)]
    corners = [box((.030, .0052, .030), (s * .216, -.0004, t * .153), BRASS, r=.0012) for s in (-1, 1) for t in (-1, 1)]
    return {"book": far(cover + pages + lines + ribbon + pen + corners, .02)}


ROOMS = [((i % 4 - 1.5) * .15, .2 - (i // 4) * .24) for i in range(8)]


def key_board():
    """Middle at y = 0, as the script counts."""
    out = [along(box((.70, .54, .014), (0, -.27, 0), WALNUT)), trim([(-.36, -.28, 0), (.36, -.28, 0), (.36, .28, 0), (-.36, .28, 0)], [(0, -.006), (0, .018), (-.005, .023), (-.014, .024), (-.022, .017), (-.028, .015), (-.028, -.006)], WALNUT, closed=True)]
    out.append(plain(box((.67, .51, .004), (0, -.255, .0075), FELT)))
    for x, y in ROOMS:
        out.append(cut_out(rounded(.060, .030, .006, x, y + .055, steps=3), .0022, "#d9d4c0 r0.5", (0, 0, .0125), r=.0007))
        out += screws([(x + s * .0245, y + .055, .0136) for s in (-1, 1)], BRASS, size=.0018)
        out += [lathe([(0, 0), (.0085, 0), (.0075, .002), (.003, .003), (0, .003)], BRASS, (x, y + .034, .0115), (90, 0, 0), sides=12)]
        out.append(tube([(x, y + .034, .012), (x, y + .034, .026), (x, y + .022, .034), (x, y + .018, .042), (x, y + .027, .049), (x, y + .034, .048)], .0021, BRASS, sides=7))
    return {"board": far(out, .03)}


def key():
    """A lozenge of turquoise plastic, a ring and a brass key. Lies on y = 0, the key toward -Z."""
    fob = cut_out([(0, -.047), (.0255, -.004), (.0255, .004), (0, .047), (-.0255, .004), (-.0255, -.004)], .0062, "#13827e r0.5", (0, .0100, .030), (90, 0, 0), r=.0018, holes=[circle(.0032, 0, -.031, 12)])
    ring = [tube([(.0125 * math.cos(math.tau * i / 18), .010 + .0025 * math.sin(math.tau * i / 18), -.0115 + .0125 * math.sin(math.tau * i / 18)) for i in range(19)], .0010, CHROME, sides=6, caps=False)]
    teeth = [(.0040, -.040), (.0040, -.046), (.0024, -.048), (.0036, -.051), (.0014, -.054), (.0034, -.057), (.0020, -.060), (.0030, -.063), (0, -.0665)]
    outline = [(-.0040, -.0645), (-.0040, -.037), (-.0060, -.036), (-.0105, -.032), (-.0125, -.026), (-.0105, -.020), (-.0060, -.0165), (.0060, -.0165), (.0105, -.020), (.0125, -.026), (.0105, -.032), (.0060, -.036)] + teeth
    blade = cut_out([(x, -z) for x, z in outline], .0022, "#c2a35c r0.28 m1", (0, .0095, 0), (-90, 0, 0), r=.0004, holes=[circle(.0030, 0, .0215, 10)])
    groove = box((.0012, .0004, .024), (.0004, .0106, -.050), "#6d5526 r0.28 m1")
    # On its hook the key hangs beside the fob, from the same ring.
    middle = Matrix.Translation(game(0, 0, -.014))
    side = middle @ turned(0, 140, 0) @ middle.inverted()
    hung = []
    for one in [fob, blade, groove] + ring:
        other = one.copy()
        other.data = one.data.copy()
        bpy.context.collection.objects.link(other)
        if one in (blade, groove):
            other.matrix_world = side @ one.matrix_world
        hung.append(other)
    key_, hung = far([fob, blade, groove] + ring, .012), far(hung, .012)
    return {"key": key_, "hung": hung}


def switches():
    """A steel box on the paneling, its conduit rising from it."""
    out = [box((.36, .20, .028), (0, -.10, .001), "#a4adab r0.28 m1", r=.004), box((.340, .180, .002), (0, -.09, .015), "#b7bebb r0.28 m1", r=.0008, steps=1)]
    out += screws([(s * .160, t * .080, .0168) for s in (-1, 1) for t in (-1, 1)], STEEL)
    for i in range(3):
        x = (i - 1) * .11
        out += [lathe([(0, 0), (.0135, 0), (.0135, .0015), (.010, .003), (.0092, .009), (.0065, .010), (0, .008)], CHROME, (x, 0, .0165), (90, 0, 0), sides=20), lathe([(0, 0), (.0105, 0), (.0105, .003), (.008, .0045), (0, .003)], CHROME, (x, .055, .0165), (90, 0, 0), sides=18)]
        out.append(cut_out(rounded(.082, .031, .003, x, -.0555, steps=2), .0012, "#d9d4c0 r0.5", (0, 0, .0172), r=.0004))
    out += [tube([(.12, .10, -.004), (.12, 1.38, -.004)], .0095, "#8d9897 r0.5 m0.6", sides=10), lathe([(.0095, 0), (.0150, .001), (.0150, .016), (.0095, .020)], "#8d9897 r0.5 m0.6", (.12, .10, -.004), sides=14)]
    lever = [lathe([(0, 0), (.0042, 0), (.0034, .010), (.0050, .024), (.0062, .032), (.0050, .038), (0, .040)], "#e2ded0 r0.5", (0, 0, 0), (90, 0, 0), sides=14)]
    return {"panel": far(out, .02), "lever": lever}


def pigeonholes():
    """Twelve boxes, .82 by .54, from the wall at z = 0 out to .20."""
    out = [plain(along(box((.80, .53, .006), (0, .005, .004), "reststop_veneer #3e281a")))]
    out += [box((.013, .515, .188), (-.4 + i * .2, .012, .100), WALNUT, r=.002) for i in (1, 2, 3)] + [box((.018, .54, .205), (s * .403, 0, .1035), WALNUT, r=.004) for s in (-1, 1)]
    out += [along(box((.80, .012, .188), (0, i * .176 - .001, .100), WALNUT, r=.002)) for i in (1, 2)] + [along(box((.824, .020, .208), (0, y, .1045), WALNUT, r=.005)) for y in (-.006, .528)]
    # Label holders under the openings.
    for i in range(12):
        x, y = -.3 + (i % 4) * .2, .001 + (i // 4) * .176
        out += [box((.044, .0095, .0010), (x, y + .0005, .1955 if i > 3 else .2095), "#dcd6c2 r0.5"), box((.050, .0014, .0022), (x, y - .0008, .1955 if i > 3 else .2095), BRASS)]
    # A few letters, each with its flap and stamp.
    for x, y, tone, t in ((-.3, .1815, "#e8e4d6", 5), (.3, .3575, "#c8d8d4", -8), (.1, .0145, "#e8d8b0", 12), (.3, .0145, "#e8e4d6", 3)):
        spot = Matrix.Translation(game(x, y, .100)) @ turned(0, t, 0)
        made = [box((.130, .0022, .150), (0, 0, 0), tone + " r0.5", r=.0008, steps=1), box((.128, .0018, .148), (.004, .0023, .003), tone + " r0.5", r=.0008, steps=1), box((.018, .0003, .022), (.050, .0042, .058), "#3d7f86 r0.5")]
        for one in made:
            one.matrix_world = spot @ one.matrix_world
        out += made
    return {"boxes": far(out, .07, .6)}


def sofa():
    out = [along(box((1.52, .055, .60), (0, .155, .0), WALNUT, r=.010))]
    out += [part for x in (-.68, .68) for z in (-.24, .24) for part in leg(x, z, .160, splay=.045)]
    out += cushion((1.52, .13, .62), (0, .205, .01), TWEED, puff=.006, r=.025, seed=2, parts=6)
    for i, x in enumerate((-.372, .372)):
        out += cushion((.735, .125, .62), (x, .325, .045), TWEED, puff=.028, r=.035, seed=4 + i, wrinkle=.006, parts=7)
        out += cushion((.735, .40, .15), (x, .435, -.250), TWEED, puff=.030, r=.040, turn=(-11, 0, 0), seed=8 + i, wrinkle=.006, parts=7)
    out += cushion((1.66, .50, .10), (0, .250, -.325), TWEED, puff=.004, r=.030, turn=(-7, 0, 0), seed=12, parts=5)
    for s in (-1, 1):
        # Slim arms under a wooden rest.
        out += cushion((.105, .345, .66), (s * .812, .205, -.005), TWEED, puff=.006, r=.028, piping=False, seed=14, parts=5)
        out.append(along(box((.098, .026, .66), (s * .812, .552, .005), WALNUT, r=.011, steps=3)))
        out[-1].data.uv_layers.active.data.foreach_set("uv", [c for loop in out[-1].data.uv_layers.active.data for c in (loop.uv[1], loop.uv[0])])
    return {"sofa": far(out, .10, .5)}


def plant():
    """A snake plant in a glazed pot."""
    pot = [lathe([(0, 0), (.120, 0), (.128, .006), (.150, .12), (.172, .262), (.180, .270), (.182, .300), (.176, .306), (.164, .302), (.160, .262), (0, .262)], "#c25a22 r0.5", sides=36), lathe([(0, 0), (.150, 0), (.156, .004), (.156, .014), (.148, .014), (.140, .008), (0, .008)], "#a94c1b r0.5", (0, -.0005, 0), sides=36)]
    soil = [rumple(lathe([(0, .272), (.05, .275), (.10, .272), (.161, .268)], "#1f1812 r0.5", sides=24), .010, .03, 3)]
    out = pot + soil
    dice = random.Random(7)
    for i in range(17):
        a, away = i * 2.4, .018 + .105 * math.sqrt(i / 17)
        tall, wide = dice.uniform(.42, .86) * (1.05 - .25 * i / 17), dice.uniform(.026, .038)
        lean, twist, face = dice.uniform(.05, .20) + i * .008, dice.uniform(-.9, .9), dice.uniform(0, 6.3)
        rows, dots, faces = 10, [], []
        for r in range(rows):
            t = r / (rows - 1)
            half = wide * (.62 + .9 * t - 1.0 * t * t) * (1 - t ** 7) + .0008
            x, z = away * math.cos(a) + lean * tall * t * t * math.cos(a), away * math.sin(a) + lean * tall * t * t * math.sin(a)
            turn_ = face + twist * t
            for k in (-1, -.72, 0, .72, 1):
                cup = .30 * half * k * k
                dots.append(tuple(game(x + half * k * math.cos(turn_) - cup * math.sin(turn_), .262 + tall * t, z + half * k * math.sin(turn_) + cup * math.cos(turn_))))
        for r in range(rows - 1):
            faces += [(r * 5 + k, r * 5 + k + 1, r * 5 + k + 6, r * 5 + k + 5) for k in range(4)]
        mesh = bpy.data.meshes.new("leaf")
        mesh.from_pydata(dots, [], faces)
        blade = _add("leaf", mesh, "#24482f r0.5")
        light, edge, pale = _linear("#2c5638"), _linear("#a8a24e"), _linear("#5f7f57")
        layer = blade.data.color_attributes["Color"]
        for loop in blade.data.loops:
            row, k = divmod(loop.vertex_index, 5)
            tone = edge if k in (0, 4) else [p + (q - p) * (.5 + .5 * math.sin(row * 3.0 + k * 1.1 + i)) ** 2 * .6 for p, q in zip(light, pale)]
            layer.data[loop.index].color = (*tone, 1)
        modify(blade, "SOLIDIFY", thickness=.0022, offset=0)
        out.append(blade)
    return {"plant": far(out, .10, .6)}


def bucket():
    """Wood-grain vinyl between two bright bands, a rim that turns out, and two ears."""
    wall = lathe([(0, 0), (.070, 0), (.0745, .004), (.0765, .018), (.0930, .150), (.0945, .158)], "reststop_veneer #7a4c2c", sides=36)
    inside = lathe([(.0935, .170), (.0880, .168), (.0720, .012), (0, .010)], "#ded9c8 r0.5", sides=36)
    bands = [lathe([(r - .001, y), (r + .0016, y + .001), (r + .0016 + g, y + h - .001), (r - .001 + g, y + h)], CHROME, sides=36) for r, y, h, g in ((.0752, .010, .012, .0014), (.0905, .134, .010, .0012))]
    bands.append(lathe([(.0925, .154), (.0965, .157), (.0985, .166), (.0975, .173), (.0935, .175), (.0885, .172), (.0880, .166)], CHROME, sides=36))
    ears = [part for s in (-1, 1) for part in (tube([(s * .093, .148, -.026), (s * .106, .146, -.022), (s * .114, .145, 0), (s * .106, .146, .022), (s * .093, .148, .026)], .0032, CHROME, sides=8, smooth=4),)]
    return {"bucket": far([wall, inside] + bands + ears, .05)}


JOBS = {name: globals()[name] for name in ("desk", "register", "key_board", "key", "switches", "pigeonholes", "sofa", "plant", "bucket")}
VIEWS = {
    "desk": ((1.4, 1.9, 2.6), (0, .5, 0), 32), "register": ((.25, .35, .45), (0, 0, 0), 50), "key_board": ((.35, .25, .9), (0, 0, 0), 45), "key": ((.05, .14, .08), (0, .01, -.01), 50), "switches": ((.2, .2, .45), (0, .02, 0), 45),
    "pigeonholes": ((.35, .5, .9), (0, .26, .1), 45), "sofa": ((1.2, 1.2, 1.9), (0, .4, 0), 42), "plant": ((.8, 1.1, 1.6), (0, .55, 0), 42), "bucket": ((.2, .3, .35), (0, .08, 0), 45),
}

if __name__ == "__main__":
    for name in [a for a in sys.argv[1:] if a in JOBS] or list(JOBS):
        start()
        made = JOBS[name]()
        if "look" in sys.argv:
            print(name, triangles([t for things in made.values() for t in things]), "triangles")
            eye, to, zoom = VIEWS[name]
            look(f"/tmp/liminal/rs/r_{name}.png", eye, to, (400, 320), zoom)
        else:
            export(OUT % (name, name), made, baked=name in ("desk", "sofa", "pigeonholes"))
