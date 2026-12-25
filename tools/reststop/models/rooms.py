#!/usr/bin/env python3
"""The furniture of the motel's rooms and baths, in art/models/reststop_<thing>/.

  rooms.py [look] [bed stand dresser tv seats air bath trim mat lamp drapes picture]

Fronts face +Z, except the beds, whose heads are at -Z.
"""
from motel_parts import *
from motel_parts import _add

SPREAD = "reststop_spread #1c6f6c"
LINEN = "reststop_linen #dde2dc"
RUST = "reststop_pile #d1602a"
TWEED = "reststop_pile #22807c"


def loft(rings, finish, cap=(True, True), crease=35):
    """A skin over outlines of the same number of places, from first to last."""
    n = len(rings[0])
    dots = [tuple(game(*p)) for ring in rings for p in ring]
    faces = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(rings) - 1) for k in range(n)]
    if cap[0]:
        faces.append(tuple(range(n)))
    if cap[1]:
        faces.append(tuple(range((len(rings) - 1) * n, len(rings) * n)))
    mesh = bpy.data.meshes.new("loft")
    mesh.from_pydata(dots, [], faces)
    made = _add("loft", mesh, finish)
    tidy(made)
    return sharpen(made, crease)


def flat(outline, y):
    return [(x, y, z) for x, z in outline]


def leg(x, z, height, finish=WALNUT, top=.017, foot=.0095, splay=.03, y=0):
    """Tapered and splayed, with a brass foot."""
    out_x, out_z = math.copysign(splay, x), math.copysign(splay * .7, z)
    ring = lambda r, h: [(x + out_x * (1 - h / height) + r * math.cos(math.tau * i / 12), y + h, z + out_z * (1 - h / height) + r * math.sin(math.tau * i / 12)) for i in range(12)]
    return [loft([ring(foot + .001, .028), ring(top, height)], finish), loft([ring(foot * .9, 0), ring(foot + .0018, .003), ring(foot + .0022, .030)], BRASS)]


def cushion(size, at, finish, puff=.02, r=.03, turn=(0, 0, 0), piping=True, wrinkle=.003, seed=1, parts=8):
    """A soft block, `at` the middle of its underside, with piping round its two seams."""
    w, h, d = size
    bpy.ops.mesh.primitive_cube_add(size=1)
    mesh = bpy.context.object.data.copy()
    bpy.data.objects.remove(bpy.context.object)
    thing = _add("cushion", mesh, finish)
    thing.data.transform(Matrix.Diagonal((w, d, h, 1)))
    grid = bmesh.new()
    grid.from_mesh(thing.data)
    bmesh.ops.subdivide_edges(grid, edges=grid.edges, cuts=parts, use_grid_fill=True)
    for dot in grid.verts:
        x, z, y = dot.co
        u, v, t = 2 * x / w, 2 * z / d, 2 * y / h
        # Rounds the edges, then fills it out where nothing holds it.
        inner = Vector((min(max(x, -w / 2 + r), w / 2 - r), min(max(z, -d / 2 + r), d / 2 - r), min(max(y, -h / 2 + r), h / 2 - r)))
        off = Vector((x, z, y)) - inner
        if off.length > 1e-6:
            off = off.normalized() * r
        dot.co = inner + off
        dot.co.z += math.copysign(puff, t) * abs(t) ** 3 * (1 - u ** 4) * (1 - v ** 4) if h < min(w, d) else 0
        dot.co.y += math.copysign(puff, v) * abs(v) ** 3 * (1 - u ** 4) * (1 - t ** 4) if d <= min(w, h) else 0
    grid.to_mesh(thing.data)
    grid.free()
    lay(thing)
    thing.data.shade_smooth()
    rumple(thing, wrinkle, .11, seed)
    out = [thing]
    if piping:
        c = r * .55
        if h < min(w, d):
            loops = [[(x, y, z) for x, z in rounded(w - .002, d - .002, r + .01, steps=4)] for y in (-h / 2 + c, h / 2 - c)]
        else:
            loops = [[(x, y, z) for x, y in rounded(w - .002, h - .002, r + .01, steps=4)] for z in (-d / 2 + c, d / 2 - c)]
        for loop in loops:
            out.append(tube(loop + loop[:1], .0042, finish, sides=6, caps=False))
    place = Matrix.Translation(game(*at)) @ turned(*turn) @ Matrix.Translation(game(0, h / 2, 0))
    for one in out:
        one.matrix_world = place @ one.matrix_world
    bpy.context.view_layer.update()
    return out


def pillow(at, turn=(0, 0, 0), size=(.62, .40), high=.075, dent=0.0, seed=1):
    """A pillow in its case, with a hem at the open end."""
    w, d = size
    faces = []
    for up in (1, -1):
        one = sheet((w, d), LINEN, parts=(18, 12))
        lay(one)

        def fill(p):
            u, v = 2 * p.x / w, 2 * p.z / d
            swell = max(0.0, (1 - abs(u) ** 3.2) * (1 - abs(v) ** 3.2)) ** .55
            pinch = 1 - .06 * (abs(u) ** 4) * (1 - v * v) - .0
            rise = high * swell * (1 if up > 0 else .55)
            rise += .010 * swell * noise.noise(Vector((p.x * 7 + seed * 5, p.z * 9, up * 3)))
            rise += .006 * (1 - swell) * math.sin(math.atan2(v, u) * 13 + seed) * (1 if up > 0 else -1)
            if up > 0 and dent:
                rise -= dent * math.exp(-((p.x + .03) ** 2 / .020 + (p.z - .01) ** 2 / .010))
            return Vector((p.x * (1 - .05 * v * v * abs(u)), up * rise, p.z * pinch))
        bend(one, fill)
        faces.append(one)
    whole = tidy(join(faces))
    whole.data.shade_smooth()
    whole.matrix_world = Matrix.Translation(game(*at)) @ turned(*turn)
    bpy.context.view_layer.update()
    return [whole]


# --- Beds

def bed_frame():
    """Mattress, box spring, legs and the padded headboard at z = -1.03."""
    out = [box((1.49, .20, 1.98), (0, .30, 0), "reststop_linen #d6dbd4", r=.045, steps=3), box((1.47, .19, 1.96), (0, .105, 0), "reststop_linen #8f9a94", r=.012)]
    out += [part for x in (-.62, .62) for z in (-.82, .86) for part in leg(x, z, .11, splay=0)]
    board = along(box((1.70, .46, .032), (0, .59, -1.036), WALNUT, r=.010))
    out.append(board)
    out += [box((.075, 1.02, .045), (s * .795, 0, -1.036), WALNUT, r=.008) for s in (-1, 1)]
    out.append(along(box((1.70, .035, .058), (0, 1.03, -1.034), WALNUT, r=.012)))
    # Six stuffed channels with their buttons.
    for i in range(6):
        x = -.625 + i * .25
        out += cushion((.247, .31, .050), (x, .665, -1.005), "#157f7c r0.5", puff=.012, r=.018, piping=False, wrinkle=.0008, parts=4)
    return out


def bedspread(parts=(46, 40)):
    """Falls over a stand-in for the mattress and hangs at both sides and the foot."""
    block = box((1.51, .50, 2.0), (0, .012, 0), "#888888 r1", r=.035, steps=3)
    ground = box((4, .1, 4), (0, -.09, 0), "#888888 r1")
    cloth = sheet((2.30, 1.86), SPREAD, (0, .535, .50), parts=parts)
    lay(cloth)
    drape([cloth], [block, ground], 1.8, stiff=3.0, thick=.007)
    bpy.data.objects.remove(block)
    bpy.data.objects.remove(ground)
    return [cloth]


def bed():
    out = bed_frame() + bedspread()
    # The sheet turned down over the edge of the spread.
    over = [(-.782, .27), (-.779, .36), (-.777, .47), (-.768, .512), (-.745, .534), (-.70, .539)] + [(x / 10, .539) for x in range(-6, 7)]
    over += [(-x, y) for x, y in over[:6][::-1]]
    band = sheet((1, 1), LINEN, parts=(len(over) - 1, 6))
    lay(band)
    depths = ((-.565, .985, .022), (-.56, .998, .006), (-.50, 1, .001), (-.43, 1, 0), (-.35, 1, .001), (-.300, .998, .003), (-.295, .990, .012))

    def folded(p):
        x, y = over[round((p.x + .5) * (len(over) - 1))]
        z, k, drop = depths[round((p.z + .5) * 6)]
        return Vector((x * k, y - drop, z))
    bend(band, folded)
    band.data.shade_smooth()
    out.append(rumple(band, .004, .10, 4))
    out += pillow((-.36, .525, -.74), (9, 3, 0), seed=1) + pillow((.36, .525, -.74), (9, -2, 0), seed=2)
    return out


def bed_slept():
    out = bed_frame()
    under = sheet((1.46, 1.94), LINEN, (0, .513, 0), parts=(18, 22))
    lay(under)
    out.append(rumple(under, .010, .15, 6))
    block = box((1.51, .50, 2.0), (0, .010, 0), "#888888 r1", r=.035, steps=3)
    ground = box((4, .1, 4), (0, -.09, 0), "#888888 r1")
    # Pushed back in ridges toward the foot and off one side.
    cloth = sheet((2.1, 2.0), SPREAD, parts=(45, 45))
    lay(cloth)

    def thrown(p):
        back = max(0.0, -.30 - p.z + .55 * p.x)
        x, z = p.x * .95 + .10 + .10 * back, .46 + p.z * .76 + back * 1.25
        ridge = .040 * math.sin(p.z * 15 + 1.5 * math.sin(p.x * 2.1) + 1.3 * p.x) * (.4 + .6 * math.exp(-(p.z + .3) ** 2 / .3))
        return Vector((x, .60 + ridge + .10 * min(back, .8), z))
    bend(cloth, thrown)
    drape([cloth], [block, ground], 2.0, stiff=.7, thick=.010)
    for one in (block, ground):
        bpy.data.objects.remove(one)
    out.append(cloth)
    out += pillow((-.38, .525, -.70), (5, 15, 0), dent=.0, seed=3) + pillow((.36, .525, -.76), (4, -3, 0), dent=.045, seed=4)
    return out


# --- Case goods

def pull(x, y, z, wide=.11):
    """A bent bar on two posts."""
    return [tube([(x - wide / 2, y, z), (x - wide / 2, y, z + .017), (x - wide / 2 + .008, y, z + .022), (x + wide / 2 - .008, y, z + .022), (x + wide / 2, y, z + .017), (x + wide / 2, y, z)], .0038, CHROME, sides=8)] \
        + [lathe([(0, 0), (.0075, 0), (.0065, .0025), (0, .0025)], CHROME, (q, y, z), (90, 0, 0), sides=12) for q in (x - wide / 2, x + wide / 2)]


def stand():
    out = [box((.018, .37, .36), (s * .218, .13, -.005), WALNUT, r=.003) for s in (-1, 1)]
    out += [along(box((.42, .016, .355), (0, y, -.007), WALNUT, r=.002)) for y in (.14, .305)] + [along(box((.42, .35, .010), (0, .14, -.178), WALNUT))]
    out.append(along(box((.50, .032, .42), (0, .503, 0), WALNUT, r=.009, steps=3)))
    out += [part for x in (-.19, .19) for z in (-.145, .145) for part in leg(x, z, .135)]
    # In the script's drawer, whose origin is at y = .40.
    drawer = [along(box((.408, .172, .018), (0, -.078, .184), PALE, r=.004))] + pull(0, 0, .193, .09)
    inside = "reststop_veneer #b58a5e"
    drawer += [box((.010, .085, .33), (s * .188, -.065, .012), inside) for s in (-1, 1)] + [along(box((.37, .085, .010), (0, -.065, -.150), inside)), along(box((.376, .008, .33), (0, -.066, .012), inside))]
    # A book bound in cloth: boards, a round spine and the block of its pages.
    book = [box((.206, .0028, .262), (0, y, 0), "#12605e r0.5", r=.001) for y in (0, .0222)] + [tube([(-.1025, .0125, -.131), (-.1025, .0125, .131)], .0118, "#12605e r0.5", sides=12), box((.196, .0195, .250), (.002, .0028, 0), "#ddd5bd r0.5")]
    for one in book:
        one.matrix_world = Matrix.Translation(game(0, -.050, .05)) @ one.matrix_world
    # A clock with leaves that turn over.
    clock = [cut_out([(-.070, 0), (.070, 0), (.085, .012), (.085, .070), (.074, .084), (-.074, .084), (-.085, .070), (-.085, .012)], .088, "#ddd8c8 r0.5", r=.006)]
    clock += [trim([(-.071, .016, .043), (.071, .016, .043), (.071, .072, .043), (-.071, .072, .043)], [(.004, 0), (.004, .004), (0, .005), (-.003, .001), (-.003, 0)], CHROME, closed=True), box((.144, .058, .002), (0, .015, .0425), "#0c0f10 r0.5")]
    clock += [box((.0015, .050, .0022), (x, .019, .0428), "#2a2e2e r0.5") for x in (-.018, .026)] + [lathe([(0, 0), (.007, 0), (.0065, .010), (0, .010)], CHROME, (.086, .045, 0), (0, 0, -90), sides=12)]
    return {"stand": far(out), "drawer": far(drawer), "book": far(book), "clock": far(clock)}


def dresser():
    w, d = 1.16, .46
    out = [box((.020, .475, d - .02), (s * (w / 2 - .012), .115, -.005), WALNUT, r=.003) for s in (-1, 1)]
    out += [along(box((w, .028, d + .01), (0, .592, 0), WALNUT, r=.008, steps=3)), along(box((w - .03, .020, d - .025), (0, .115, -.004), WALNUT, r=.002)), along(box((w - .04, .47, .012), (0, .118, -.215), WALNUT))]
    out += [box((.018, .45, d - .04), (0, .135, -.010), WALNUT), along(box((w - .04, .016, .02), (0, .354, .205), WALNUT))]
    out += [part for x in (-.50, .50) for z in (-.17, .17) for part in leg(x, z, .118)]
    for x in (-.283, .283):
        for y in (.140, .374):
            out.append(along(box((.542, .210, .020), (x, y, .215), PALE, r=.004)))
            out += pull(x, y + .125, .225, .15)
    out.append(plain(box((w - .05, .44, .30), (0, .14, .04), "#120d0a r0.5")))
    return {"dresser": far(out)}


def tv():
    """A tabletop set of 1965. The script's glass is 46 by 35 cm around (-.07, .27)."""
    cx, cy = -.07, .27
    case = [cut_out(rounded(.66, .445, .030, 0, .2525), .30, WALNUT, (0, 0, .050), r=.006)]
    along(case[0])
    case.append(loft([[(x, y, z) for x, y in rounded(w, h, .03, 0, .25)] for w, h, z in ((.62, .40, -.10), (.56, .36, -.16), (.34, .24, -.200), (.30, .20, -.206))], "#221d1a r0.5"))
    case += [box((.26, .006, .003), (0, .33 - i * .016, -.158 - i * .0012), "#0d0b0a r0.5", turn=(0, 0, 0)) for i in range(4)]
    # A bright frame around the front, and the mask around the tube.
    case.append(trim([(x, y, .200) for x, y in rounded(.655, .440, .029, 0, .2525)], [(.002, 0), (.002, .010), (-.006, .013), (-.011, .008), (-.011, 0)], CHROME, closed=True))
    case.append(cut_out(rounded(.488, .418, .020, cx, .2525), .012, "#1a1c1c r0.5", (0, 0, .2025), r=.002, holes=[rounded(.440, .332, .062, cx, cy, steps=6)]))
    case.append(trim([(x, y, .2085) for x, y in rounded(.440, .332, .062, cx, cy, steps=6)], [(.010, 0), (.007, .004), (0, .0035), (-.006, -.006), (0, -.008)], "#3b4040 r0.5", closed=True))
    # The panel at the right with its grille.
    px = .2475
    case.append(cut_out(rounded(.138, .418, .012, px, .2525), .010, "#aab0ae r0.28 m1", (0, 0, .2030), r=.0015))
    case += [box((.100, .0055, .004), (px, .062 + i * .0125, .2065), "#15181a r0.5", r=.0012, steps=1) for i in range(8)]
    case += [lathe([(0, 0), (.029, 0), (.029, .002), (.026, .003), (0, .003)], "#20262a r0.5", (.25, .36, .208), (90, 0, 0), sides=32), box((.052, .034, .003), (.25, .398, .2075), "#15181a r0.5", r=.001)]
    case += [lathe([(0, 0), (.011, 0), (.010, .012), (.0085, .0135), (0, .0135)], "#d8d4c6 r0.5", (px + q, .285, .208), (90, 0, 0), sides=16) for q in (-.030, .030)]
    case += [lathe([(0, 0), (.018, 0), (.018, .002), (.0145, .004), (.0135, .018), (.0125, .020), (0, .0205)], CHROME, (.25, .20, .208), (90, 0, 0), sides=24)]
    case += [lathe([(0, 0), (.014, 0), (.012, .030), (0, .030)], RUBBER, (x, 0, z), sides=12) for x in (-.27, .27) for z in (-.05, .15)]
    # The ears.
    case.append(lathe([(0, 0), (.055, 0), (.054, .010), (.040, .024), (.018, .032), (0, .033)], "#1a1c1c r0.5", (0, .474, -.02), sides=28))
    for q in (-1, 1):
        a, b_ = Vector((q * .012, .500, -.02)), Vector((q * .20, .86, -.075))
        case += [tube([tuple(a.lerp(b_, s)), tuple(a.lerp(b_, e))], r, CHROME, sides=8) for s, e, r in ((0, .40, .0034), (.38, .72, .0025), (.70, 1, .0017))]
        case += [lathe([(0, -.005), (.0038, -.003), (.0048, 0), (.0038, .003), (0, .005)], CHROME, tuple(b_), sides=10), lathe([(0, -.007), (.0065, -.004), (.0065, .004), (0, .007)], CHROME, tuple(a), sides=12)]
    glass = sheet((.462, .352), "#101414 r0.1", parts=(16, 12))
    lay(glass)
    for loop in glass.data.uv_layers.active.data:
        loop.uv = (loop.uv[0] / .462 + .5, loop.uv[1] / .352 + .5)
    bend(glass, lambda p: Vector((p.x + cx, cy - p.z, .2145 - .0060 * ((p.x / .231) ** 2 + (p.z / .176) ** 2))))
    turn_knob = [lathe([(0, 0), (.0215, 0), (.0215, .003), (.0190, .005), (.0175, .016), (.0165, .018), (0, .0185)], "#c9c4b4 r0.5", (0, 0, 0), (90, 0, 0), sides=32), box((.0035, .017, .0015), (0, 0, .0185), "#c8421c r0.5")]
    return {"case": far(case, reach=.03), "glass": [sharpen(tidy(glass), 180)], "knob": far(turn_knob, reach=.02)}


# --- Seats

def chair():
    out = cushion((.50, .095, .48), (0, .365, .02), RUST, puff=.018, r=.030, seed=3, parts=6)
    out += cushion((.50, .43, .085), (0, .445, -.205), RUST, puff=.016, r=.030, turn=(-11, 0, 0), seed=5, parts=6)
    out += [button for x in (-.12, .12) for button in [lathe([(0, 0), (.011, 0), (.009, .006), (0, .008)], RUST, (x, .665, -.196), (79, 0, 0), sides=10)]]
    # A bent frame under the seat and up the back.
    out += [along(box((.46, .035, .035), (0, .328, z), WALNUT, r=.006)) for z in (-.165, .20)] + [box((.034, .036, .37), (s * .213, .328, .018), WALNUT, r=.006) for s in (-1, 1)]
    out += [part for x in (-.205, .205) for z in (-.165, .200) for part in leg(x, z, .345, splay=.035)]
    out += [loft([[(s * .19 + a * .013, y, z + b_ * .009) for a, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, z in ((.33, -.18), (.46, -.262), (.82, -.330))], WALNUT, crease=60) for s in (-1, 1)]
    return {"chair": far(out, .06)}


def table():
    out = [lathe([(0, 0), (.176, 0), (.176, .006), (.150, .014), (.085, .030), (.040, .060), (.024, .13), (.021, .28), (.026, .42), (.055, .502), (0, .505)], "#e3e4dc r0.5", sides=36)]
    out.append(cut_out(rounded(.50, .50, .055, steps=8), .026, WALNUT, (0, .517, 0), (90, 0, 0), r=.004))
    out.append(trim([(x, .5085, z) for x, z in rounded(.50, .50, .055, steps=8)], [(-.001, 0), (.0022, .002), (.0022, .015), (-.001, .017)], STEEL, up=(0, 1, 0), closed=True))
    return {"table": far(out)}


# --- Air conditioner

def air():
    skin = "#c3c6bd r0.5"
    w = 1.0
    out = [box((w, .052, .165), (0, .010, -.010), "#6c7371 r0.5", r=.004)]
    # The front sits forward of the case, with a grille along the top that blows up and out.
    profile = [(-.10, .060), (.078, .060), (.092, .072), (.098, .100), (.098, .395), (.090, .412), (.052, .468), (.030, .555), (.018, .562), (-.10, .562)]
    out.append(loft([[(x, y, z) for z, y in profile] for x in (-w / 2, w / 2)], skin, crease=30))
    out += [loft([[(x + s * (.002 if edge else 0), .06 + (y - .06) * k + (1 - k) * .20, z * k) for z, y in profile] for edge, k in ((0, 1.0), (1, .965))], skin) for s, x in ((-1, -w / 2), (1, w / 2))]
    out += [box((.86, .0072, .012), (0, .125 + i * .0245, .096), "#59605e r0.5", r=.0015, steps=1) for i in range(10)]
    out += [box((.012, .27, .013), (x, .115, .0958), skin, r=.002, steps=1) for x in (-.22, 0, .22)]
    slope = -14
    out.append(box((.70, .074, .003), (-.11, .475, .0525), "#1b2021 r0.5", turn=(slope, 0, 0)))
    out += [box((.0055, .078, .010), (-.44 + i * .0275, .473, .0560), skin, r=.0012, steps=1, turn=(slope, 0, 0)) for i in range(25)]
    out += [box((.71, .006, .012), (-.11, y, .0560 - (y - .473) * .25), skin, r=.002, turn=(slope, 0, 0)) for y in (.470, .546)]
    # The door over the controls, ajar enough to show its two dials.
    out.append(box((.165, .078, .006), (.355, .473, .0535), "#3a4040 r0.5", r=.002, turn=(slope, 0, 0)))
    for x, c in ((.315, "#c8421c r0.5"), (.392, "#d8d8cc r0.5")):
        out += [lathe([(0, 0), (.019, 0), (.0175, .014), (.0155, .016), (0, .0165)], "#cfcfc4 r0.5", (x, .512, .0455), (76, 0, 0), sides=24), box((.003, .014, .002), (x, .509, .0626), c, turn=(slope, 0, 0))]
    out += screws([(s * .475, y, .0985) for s in (-1, 1) for y in (.085, .375)], STEEL)
    return {"air": far(out, .03)}


# --- The bath

def bath():
    white = "#e6eae6 r0.14"
    outer = lambda w, d, r, x=0: rounded(w, d, r, x, 0, steps=7)
    rings = [flat(outer(1.60, .70, .012), 0), flat(outer(1.60, .70, .012), .43), flat(outer(1.615, .725, .014), .452), flat(outer(1.62, .735, .016), .485), flat(outer(1.612, .727, .020), .500),
             flat(outer(1.44, .575, .13, .015), .502), flat(outer(1.415, .550, .125, .015), .492), flat(outer(1.36, .50, .12, .012), .30), flat(outer(1.24, .43, .11, .005), .13), flat(outer(1.12, .33, .09, 0), .085), flat(outer(.4, .1, .04, 0), .076)]
    tub = [loft(rings, white, cap=(False, True), crease=50)]
    tub += [box((1.40, .33, .006), (0, .05, .3505), white, r=.0028, steps=1)]
    fittings = [lathe([(0, 0), (.032, 0), (.030, .004), (.012, .006), (0, .004)], CHROME, (-.45, .0785, 0), sides=24), lathe([(0, 0), (.036, 0), (.034, .006), (0, .008)], CHROME, (-.672, .36, 0), (0, 0, -80), sides=24)]
    # On the end wall: a spout, two taps, the arm and the head.
    wall = -.80
    fittings += [loft([[(x, y + r * math.sin(math.tau * i / 14) * k, r * math.cos(math.tau * i / 14)) for i in range(14)] for x, y, r, k in ((wall, .665, .030, 1), (wall + .008, .665, .028, 1), (wall + .012, .665, .021, 1), (wall + .09, .660, .021, .95), (wall + .125, .648, .021, .9), (wall + .135, .640, .016, .8))], CHROME)]
    for z in (-.10, .10):
        fittings += [lathe([(0, 0), (.032, 0), (.030, .008), (.016, .016), (.013, .040), (.017, .043), (.017, .050), (.010, .055), (0, .055)], CHROME, (wall, .92, z), (0, 0, -90), sides=24)]
        fittings += [tube([(wall + .047, .92 - .030 * c, z - .030 * s_), (wall + .047, .92 + .030 * c, z + .030 * s_)], .0062, CHROME, sides=10) for c, s_ in ((math.cos(.5), math.sin(.5)), (-math.sin(.5), math.cos(.5)))]
    fittings += [lathe([(0, 0), (.028, 0), (.024, .006), (.012, .012), (0, .012)], CHROME, (wall, 1.98, 0), (0, 0, -90), sides=24), tube([(wall, 1.98, 0), (wall + .10, 2.02, 0), (wall + .18, 2.02, 0), (wall + .235, 1.985, 0)], .0095, CHROME, sides=12, smooth=5)]
    fittings += [lathe([(0, 0), (.036, 0), (.040, .006), (.037, .014), (.018, .040), (.014, .056), (0, .058)], CHROME, (-.548, 1.948, 0), (0, 0, 28), sides=28)]
    # The rod and its flanges.
    fittings += [tube([(-.80, 1.95, .36), (.80, 1.95, .36)], .0125, CHROME, sides=14)] + [lathe([(0, 0), (.030, 0), (.028, .006), (.017, .012), (.017, .020), (0, .020)], CHROME, (s * .80, 1.95, .36), (0, 0, s * 90), sides=24) for s in (-1, 1)]
    # A soap dish let into the tile.
    fittings += [box((.17, .11, .012), (.25, .80, -.355), white, r=.005), box((.14, .012, .06), (.25, .815, -.330), white, r=.005), box((.14, .024, .008), (.25, .815, -.302), white, r=.003)]
    # One meter of curtain with its rings, stretched by the script.
    folds = 13
    cloth = sheet((1.0, 1.60), "#2aa09c r0.55 a0.88", parts=(folds * 7, 8))
    lay(cloth)
    bend(cloth, lambda p: Vector((p.x - .5 + .010 * math.sin(p.x * 23), 1.12 - p.z, (.017 + .010 * (p.z + .8)) * math.sin(math.tau * folds * p.x + .7 * math.sin(p.x * 11 + p.z * 1.3)))))
    rings = [tube([(-(i + .5) / folds, 1.94 + .021 * math.cos(math.tau * k / 10), .021 * math.sin(math.tau * k / 10)) for k in range(11)], .0022, CHROME, sides=4, caps=False) for i in range(folds)]
    hem = [box((1.0, .035, .0035), (-.5, 1.885, 0), "#e6eae6 r0.5")]
    return {"tub": far(tub, .06), "fittings": far(fittings, .04), "curtain": [sharpen(tidy(cloth), 180)] + rings}


def mirror():
    """A medicine cabinet with a tube above it. The mirror is 60 by 75 cm from the origin up."""
    out = [box((.64, .79, .024), (0, -.02, .000), "#d8dcd8 r0.5", r=.003)]
    ring = [(-.30, 0, .012), (.30, 0, .012), (.30, .75, .012), (-.30, .75, .012)]
    out.append(trim(ring, [(.014, 0), (.014, .008), (.008, .013), (.001, .011), (-.004, .003), (-.004, 0)], CHROME, closed=True))
    glass = [plain(box((.60, .75, .003), (0, 0, .0125), "#dfe8ea r0.03 m1"))]
    out += [box((.60, .055, .045), (0, .79, .010), "#d8dcd8 r0.5", r=.006)] + [lathe([(0, 0), (.022, 0), (.022, .028), (0, .030)], CHROME, (s * .285, .815, .055), (0, 0, s * 90), sides=20) for s in (-1, 1)]
    lit = [tube([(-.262, .815, .055), (.262, .815, .055)], .0165, "#f4f8f4 r0.4 g1.8", sides=16)]
    return {"mirror": far(out), "glass": glass, "tube": lit}


# --- Small things

def lamp():
    base = lathe([(0, 0), (.072, 0), (.076, .006), (.074, .014), (.050, .024), (.036, .040), (.040, .062), (.058, .092), (.068, .130), (.066, .165), (.050, .205), (.030, .235), (.020, .250), (.022, .256), (.016, .262), (0, .262)], "#147f7b r0.14", sides=40)
    rings = [lathe([(.0745, .0125), (.078, .010), (.078, .003), (.0745, 0)], BRASS, sides=40), lathe([(0, .258), (.021, .258), (.021, .266), (.009, .270), (.008, .330), (.014, .334), (.015, .380), (.011, .388), (0, .388)], BRASS, sides=20)]
    harp = [tube([(-.012, .335, 0), (-.050, .37, 0), (-.052, .44, 0), (-.020, .515, 0), (0, .522, 0), (.020, .515, 0), (.052, .44, 0), (.050, .37, 0), (.012, .335, 0)], .0018, BRASS, sides=6), lathe([(0, 0), (.005, 0), (.007, .008), (.003, .013), (0, .016)], BRASS, (0, .523, 0), sides=12)]
    bulb = [lathe([(0, 0), (.013, 0), (.014, .012), (.027, .040), (.029, .058), (.022, .078), (0, .086)], "#f6efe0 r0.5", (0, .385, 0), sides=20)]
    # Around the script's bulb at y = .42.
    shade_ = [lathe([(.143, -.112), (.101, .112), (.0995, .112), (.1415, -.112), (.143, -.112)], "reststop_linen #efe0c0", (0, 0, 0), sides=48, crease=50)]
    lay(shade_[0])
    shade_ += [lathe([(r - .002, y - .005), (r + .0014, y - .005), (r + .0014, y + .005), (r - .002, y + .005)], "reststop_linen #cdb98f", sides=48) for r, y in ((.142, -.107), (.102, .107))]
    return {"lamp": far([base] + rings + harp + bulb), "shade": shade_}


def drapes():
    """One meter of lined curtain from its heading at y = .81 down to -.81. The script stretches it."""
    folds = 9
    cloth = sheet((1.0, 1.62), "reststop_linen #1f7572", parts=(folds * 8, 12))
    lay(cloth)

    def hang(p):
        down = p.z / 1.62 + .5
        phase = math.tau * folds * p.x
        # Pinched in threes at the top, and looser below.
        tight = max(0.0, 1 - down * 9)
        wave = math.sin(phase) * (1 - tight) + tight * (.8 if math.sin(phase) > .2 else -.4)
        drift = .35 * down * math.sin(p.x * 13 + 1) + .25 * down * math.sin(p.x * 29)
        return Vector((p.x + .5 + .012 * down * math.sin(p.x * 17 + down * 2), -p.z, (.022 + .012 * down) * (wave + drift * .4)))
    bend(cloth, hang)
    rod = [tube([(-.97, .845, 0), (.97, .845, 0)], .0125, BRASS, sides=14)] + [lathe([(0, 0), (.013, 0), (.013, .006), (.009, .010), (.017, .020), (.020, .031), (.014, .043), (0, .048)], BRASS, (s * .97, .845, 0), (0, 0, -s * 90), sides=18) for s in (-1, 1)]
    rod += [part for s in (-1, 0, 1) for part in (tube([(s * .90, .845, 0), (s * .90, .845, -.055)], .006, BRASS, sides=8), box((.022, .055, .004), (s * .90, .818, -.055), BRASS, r=.0015))]
    return {"half": far([cloth], .05), "rod": rod}


def picture():
    frame_ = trim([(-.45, 0, 0), (.45, 0, 0), (.45, .60, 0), (-.45, .60, 0)], [(0, 0), (0, .020), (-.004, .026), (-.012, .027), (-.020, .020), (-.030, .018), (-.034, .010), (-.034, 0)], WALNUT, closed=True)
    slip = trim([(-.416, .034, 0), (.416, .034, 0), (.416, .566, 0), (-.416, .566, 0)], [(.002, 0), (.002, .013), (-.010, .010), (-.012, .008), (-.012, 0)], "#d8ccaa r0.5", closed=True)
    art = sheet((.812, .512), "reststop_dusk", (0, 0, 0), parts=(1, 1))
    lay(art)
    for loop in art.data.uv_layers.active.data:
        loop.uv = (loop.uv[0] / .812 + .5, loop.uv[1] / .512 + .5)
    bend(art, lambda p: Vector((p.x, .30 - p.z, .0085)))
    return {"picture": far([frame_, slip], .02) + [art]}


def mat():
    """Coir in a rubber tray, with one corner lifted."""
    lift = lambda x, z: .012 * max(0.0, (x / .375 + z / .225) / 2 - .62) / .38 * 1.6
    nap = sheet((.705, .405), "reststop_coir #ffffff", (0, .0135, 0), parts=(44, 26))
    lay(nap)
    rumple(nap, .0030, .012, 2)

    def worn(p):
        # Trodden flat in two places, and falling away at the edge.
        step_ = max(math.exp(-(((p.x - s * .13) / .11) ** 2 + ((p.z - .02) / .15) ** 2)) for s in (-1, 1))
        edge = max(abs(p.x) / .3525, abs(p.z) / .2025)
        return Vector((p.x, p.y - .0025 * step_ - (.006 if edge > .985 else 0) + lift(p.x, p.z), p.z))
    bend(nap, worn)

    def color(place, now):
        step_ = max(math.exp(-(((place.x - s * .13) / .11) ** 2 + ((place.z - .02) / .15) ** 2)) for s in (-1, 1))
        return tuple(c * (1 - .30 * step_) for c in now)
    tint(nap, color)
    nap.data.shade_smooth()
    path = [(x, 0, z) for x, z in rounded(.75, .45, .022, steps=4)]
    more = []
    for (x1, _, z1), (x2, _, z2) in zip(path, path[1:] + path[:1]):
        parts = max(1, round(math.hypot(x2 - x1, z2 - z1) / .06))
        more += [(x1 + (x2 - x1) * i / parts, 0, z1 + (z2 - z1) * i / parts) for i in range(parts)]
    edge = trim(more, [(0, .0005), (0, .006), (-.004, .0118), (-.012, .0142), (-.021, .0142), (-.026, .009), (-.026, .0005)], "#121617 r0.5", up=(0, 1, 0), closed=True)
    bend(edge, lambda p: Vector((p.x, p.y + lift(p.x, p.z), p.z)))
    return {"mat": [nap, edge]}


def wall_lamp():
    """A jelly jar in its cage on a round box, with conduit up the wall."""
    cast = "#3c4646 r0.5 m0.6"
    out = [lathe([(0, 0), (.062, 0), (.062, .020), (.057, .026), (.030, .030), (0, .030)], cast, (0, .08, -.025), (90, 0, 0), sides=28)]
    out += [loft([[(.024 * math.cos(math.tau * i / 14), .08 + y + .024 * math.sin(math.tau * i / 14) * math.cos(a), z - .024 * math.sin(math.tau * i / 14) * math.sin(a)) for i in range(14)] for y, z, a in ((0, 0, 0), (0, .050, .3), (-.010, .078, .95), (-.026, .088, 1.5))], cast)]
    out.append(lathe([(0, .0), (.030, .0), (.047, -.010), (.050, -.020), (.050, -.034), (.046, -.034), (.046, -.022), (0, -.018)], cast, (0, .062, .088), sides=28))
    glass = [lathe([(.036, 0), (.040, -.010), (.0425, -.050), (.040, -.085), (.030, -.104), (.012, -.113), (0, -.114)], "#ffe2b0 r0.4 g2.4", (0, .038, .088), sides=20)]
    for i in range(6):
        a = math.tau * i / 6
        c, s_ = math.cos(a), math.sin(a)
        out.append(tube([(.049 * c, .032, .088 + .049 * s_), (.051 * c, -.045, .088 + .051 * s_), (.034 * c, -.082, .088 + .034 * s_), (.006 * c, -.092, .088 + .006 * s_)], .0024, cast, sides=6))
    out.append(tube([(.0505 * math.cos(math.tau * i / 24), -.012, .088 + .0505 * math.sin(math.tau * i / 24)) for i in range(25)], .0024, cast, sides=6, caps=False))
    out.append(lathe([(0, 0), (.007, 0), (.005, -.007), (0, -.009)], cast, (0, -.090, .088), sides=12))
    pipe = "#8d9897 r0.5 m0.6"
    out += [tube([(0, .135, -.013), (0, 1.70, -.013)], .0095, pipe, sides=10), lathe([(.0095, 0), (.0145, .001), (.0145, .020), (.0095, .024)], pipe, (0, .138, -.013), sides=14)]
    for y in (.55, 1.25):
        out += [box((.052, .018, .0025), (0, y, -.0238), pipe), tube([(-.0115, y + .009, -.024), (-.0115, y + .009, -.010), (0, y + .009, -.0005), (.0115, y + .009, -.010), (.0115, y + .009, -.024)], .0022, pipe, sides=6)] + screws([(s * .020, y + .009, -.0225) for s in (-1, 1)], STEEL)
    return {"lamp": far(out, .03), "glass": glass}


def fittings():
    """What walls have: an outlet with its two sockets, and an exhaust vent. Both stand on z = 0."""
    ivory = "#ddd8c6 r0.5"
    outlet = [cut_out(rounded(.070, .115, .006, steps=3), .005, ivory, (0, 0, .0025), r=.0018), screw((0, 0, .005), STEEL, size=.0028)]
    for y in (-.0195, .0195):
        outlet.append(cut_out(rounded(.034, .028, .010, 0, y, steps=4), .002, ivory, (0, 0, .0056), r=.0006))
        outlet += [box((.0018, .0075, .0006), (s * .0062, y - .0018, .0067), "#14181a r0.5") for s in (-1, 1)] + [lathe([(0, 0), (.0022, .0002)][::-1], "#14181a r0.5", (0, y - .0085, .0069), (90, 0, 0), sides=8)]
    steel = "reststop_enamel #b9c0ba"
    ring = [(-.16, -.13, 0), (.16, -.13, 0), (.16, .13, 0), (-.16, .13, 0)]
    vent = [trim(ring, [(0, 0), (0, .005), (-.004, .012), (-.022, .015), (-.027, .009), (-.027, 0)], steel, closed=True), box((.28, .22, .002), (0, -.11, .001), "#14181a r0.5")]
    vent += [box((.27, .022, .0016), (0, -.108 + i * .0262, .0085), steel, turn=(-38, 0, 0)) for i in range(8)]
    vent += screws([(s * .148, t * .118, .0125) for s in (-1, 1) for t in (-1, 1)], STEEL)
    return {"outlet": far(outlet, .01), "vent": far(vent, .03)}


JOBS = {
    "fittings": fittings, "bed": lambda: {"bed": far(bed(), .10, .5)}, "bed_slept": lambda: {"bed": far(bed_slept(), .10, .5)}, "stand": stand, "dresser": dresser, "tv": tv, "chair": chair, "table": table, "air": air,
    "bath": bath, "mirror": mirror, "lamp": lamp, "drapes": drapes, "picture": picture, "mat": mat, "wall_lamp": wall_lamp,
}
VIEWS = {  # From where, at what, and how near.
    "fittings": ((.25, .2, .6), (0, 0, 0), 45),
    "bed": ((1.9, 1.7, 1.9), (0, .4, 0), 40), "bed_slept": ((1.9, 1.7, 1.9), (0, .4, 0), 40), "stand": ((.55, .85, 1.1), (0, .3, 0), 50), "dresser": ((1.0, 1.2, 1.9), (0, .3, 0), 50), "tv": ((.55, .65, 1.1), (0, .33, 0), 45),
    "chair": ((.8, .95, 1.3), (0, .38, 0), 50), "table": ((.7, .95, 1.0), (0, .25, 0), 50), "air": ((.7, .85, 1.1), (0, .3, 0), 45), "bath": ((.9, 2.0, 2.2), (-.1, .9, 0), 32), "mirror": ((.6, .6, 1.3), (0, .4, 0), 45),
    "lamp": ((.4, .6, .8), (0, .25, 0), 50), "drapes": ((.4, .3, 2.2), (0, 0, 0), 40), "picture": ((.4, .4, 1.2), (0, .3, 0), 45), "mat": ((.35, .45, .6), (0, 0, 0), 50), "wall_lamp": ((.25, .15, .5), (0, 0, .05), 45),
}

if __name__ == "__main__":
    asked = [a for a in sys.argv[1:] if a in JOBS] or list(JOBS)
    for name in asked:
        start()
        made = JOBS[name]()
        if "look" in sys.argv:
            print(name, triangles([t for things in made.values() for t in things]), "triangles")
            for part, away in {"knob": (.25, .36, .208), "drawer": (0, .40, 0), "clock": (-.1, .535, -.08), "book": (0, .40, .15), "shade": (0, .42, 0)}.items():
                for thing in made.get(part, []):
                    thing.matrix_world = Matrix.Translation(game(*away)) @ thing.matrix_world
            eye, to, zoom = VIEWS[name]
            look(f"/tmp/liminal/rs/r_{name}.png", eye, to, (400, 320), zoom)
        else:
            export(OUT % (name, name), made, baked=name in ("bed", "bed_slept", "dresser", "bath"))
