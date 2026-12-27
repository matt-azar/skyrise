#!/usr/bin/env python3
"""Small things in Evening Acres: the dinner, the tape recorder, the radio, the mower, boxes, and the desk behind the sky.

  blender-python tools/suburb/models/things.py [picture.png] [only these groups]
"""
from parts import *
from clay import Toy, drop_uvs, leaning, np, soft
from kitchen import plate, mug
from street import move, IRONWORK, GALV

WHERE = "art/models/suburb_things/"
SILVER = "#d4d6d8 r0.3 m0.9"


def standing(w, h, r, z, x=0.0, y=0.0, steps=4):
    return [(x + px, y + py, z) for px, py in rounded(w, h, r, 0, 0, steps)]


def fork(x, z, y=0.0):
    """Cutlery lies along z, its handle toward +z. Bent so that the middle rises."""
    lift = lambda t: y + .003 + .006 * math.sin(math.pi * t)
    handle = []
    for t, w in ((0, .0028), (.05, .0062), (.2, .0055), (.45, .0026), (.6, .0028), (.66, .008), (.72, .0115), (.78, .0118)):
        zz = z + .09 - .18 * t
        handle.append([(x - w, lift(t), zz), (x + w, lift(t), zz), (x + w * .7, lift(t) + .0016, zz), (x - w * .7, lift(t) + .0016, zz)])
    made = [loft(handle, SILVER, low=True, high=True, crease=60)]
    for i in range(4):
        px = x - .0096 + .0064 * i
        made.append(tube([(px, lift(.77) + .0008, z + .09 - .18 * .77), (px, lift(.88) - .001, z + .09 - .18 * .88), (px, lift(1) + .0015, z - .09)], .0013, SILVER, sides=4))
    return made


def knife(x, z, y=0.0):
    rows = []
    for t, w, h in ((0, .004, .002), (.04, .0065, .0035), (.42, .0055, .0035), (.45, .004, .003), (.48, .0085, .0016), (.9, .0085, .0014), (.98, .004, .0012), (1, .001, .001)):
        zz = z + .1 - .2 * t
        rows.append([(x - w * (.6 if t > .45 else 1), y, zz), (x + w, y, zz), (x + w, y + h, zz), (x - w * (.6 if t > .45 else 1), y + h, zz)])
    return [loft(rows, SILVER, low=True, high=True, crease=40)]


def spoon(x, z, y=0.0):
    lift = lambda t: y + .002 + .006 * math.sin(math.pi * min(t, .75) / .75)
    rows = []
    for t, w in ((0, .0028), (.05, .0062), (.2, .0055), (.5, .0024), (.68, .0028), (.74, .0095), (.84, .0145), (.93, .0125), (1, .004)):
        zz, sink = z + .085 - .17 * t, (.0035 if t > .7 and t < 1 else 0)
        rows.append([(x - w, lift(t) + .0012, zz), (x, lift(t) - sink * .4, zz), (x + w, lift(t) + .0012, zz), (x, lift(t) + .0016 - sink, zz)])
    return [loft(rows, SILVER, low=True, high=True, crease=70)]


def _noise(p, grain, seed=0):
    """Soft noise from 0 to 1 at a place."""
    return .5 + .5 * noise.noise(Vector(p) / grain + Vector((seed * 3.7, seed * 1.9, seed * 5.3)))


def _mix(a, b, t):
    t = min(1, max(0, t))
    return Vector(kit._linear(a)) * (1 - t) + Vector(kit._linear(b)) * t


def _leg_of_chicken():
    """A roast leg, thigh and drumstick, lying about .125 long with its bone toward +x."""
    t = Toy((-.75, -.05, -.5), (.95, .55, .5), .0125)
    c = t.clay
    c.egg((-.22, .19, .02), (.34, .19, .27), .05, leaning(0, 12, -4))
    c.chain([[-.05, .19, -.02, .17], [.18, .18, -.1, .165], [.42, .15, -.19, .095], [.56, .13, -.235, .055]], .05)
    c.chain([[.52, .13, -.22, .045], [.7, .115, -.275, .038]], .02)
    c.ball((.74, .13, -.262), .055, .015)
    c.ball((.735, .1, -.305), .05, .015)
    # The fold between thigh and drumstick, and skin that has shrunk back from the bone.
    t.seam(lambda x, y, z: (x - .03) + (z + .02) * .9, .06, .035, only=lambda x, y, z: -z - .02 + x * 0)
    x, y, z = (t.p[..., i] for i in range(3))
    c.field += (.007 * np.sin(x * 31 + 4 * np.sin(z * 17)) * np.sin(z * 27 + 3 * np.sin(y * 19)) * (x < .5)).astype(np.float32)
    c.field += (.004 * np.sin(x * 71 + 5 * np.sin(y * 37)) * np.sin(z * 63) * (x < .55)).astype(np.float32)
    t.skin("ffffff", 2600, .35)
    leg = soft(t.out, dark=.6)

    def roast(at, old):
        far = at.x - at.z * .3
        if far > .0585:  # The bone.
            return _mix("#e9dcc0", "#b98f5c", _noise(at, .008)) * (old.x ** .5)
        up = at.y / .038
        brown = _mix("#d08a3a", "#8c4316", _noise(at, .019, 1) * 1.2 - .15 + .25 * (up - .5))
        brown = brown.lerp(Vector(kit._linear("#4f220d")), .75 * max(0, _noise(at, .0075, 3) - .56) * 3 * min(1, up))
        brown = brown.lerp(Vector(kit._linear("#e8b765")), .5 * max(0, .5 - up))
        return brown * (old.x ** .6)
    return [tint(one, roast) for one in leg]


def _heaped(r, u=None):
    """How high the mash is at a distance from its middle."""
    u = 1 - (r / .0415) ** 1.25 if u is None else u
    return .0235 * math.sin(max(0, min(1, u * 1.12)) * math.pi / 2) ** .75 - .007 * max(0, (u - .62) / .38) ** 1.3


def _mash():
    """A spoonful of mashed potato, with the spoon's ridges, a well of gravy and butter on its way down."""
    n, m, dots, faces = 26, 44, [], []
    for j in range(n + 1):
        u = j / n
        for i in range(m):
            a = math.tau * i / m
            r = .0415 * (1 - u) ** .8 * (1 + .07 * math.sin(3 * a + 1) + .035 * math.sin(7 * a + 2)) if j < n else 0
            ridge = .0013 * math.sin(a * 2 + u * 17) * math.sin(math.pi * u)
            y = _heaped(0, u)
            q = Vector((math.cos(a) * r, y + ridge, math.sin(a) * r))
            q.y += .0016 * noise.noise(q / .006) * min(1, u * 6) + .0012 * noise.noise(q / .0026) * min(1, u * 6)
            dots.append(game(*q))
        if j:
            faces += [((j - 1) * m + i, (j - 1) * m + (i + 1) % m, j * m + (i + 1) % m, j * m + i) for i in range(m)]
    mesh = bpy.data.meshes.new("mash")
    mesh.from_pydata(dots, [], faces)
    heap = sharpen(tidy(kit._add("mash", mesh, "#ffffff r0.5")), 75)
    tint(heap, lambda p, c: _mix("#f3e6bd", "#dcc48a", _noise(p, .006) * .9 - .1 + .35 * (1 - min(1, p.y / .012))))
    # Gravy fills the well and has run over one side.
    ring_ = []
    for q in (1, .93, .8, .65, .5, .35, .2, .0001):
        row = []
        for i in range(30):
            a = math.tau * i / 30
            run = max(0, math.cos(a - .9)) ** 9
            r = (.0145 + .0015 * math.sin(5 * a) + .027 * run) * q
            level = max(.0189, _heaped(r / 1.04) + .0021 * (q < 1) + .0006)
            row.append((math.cos(a) * r, level - (.0025 if q == 1 else 0), math.sin(a) * r))
        ring_.append(row)
    gravy = loft(ring_, "#ffffff r0.3", high=True, crease=80)
    tint(gravy, lambda p, c: _mix("#7a4116", "#4c230b", _noise(p, .009)))
    pat = box((.0125, .0052, .0105), (-.004, .0192, -.002), "#ffffff r0.3", r=.0016, turn=(6, 25, 9))
    tint(pat, lambda p, c: _mix("#f7dc6a", "#eec23f", _noise(p, .006)))
    leaves = []
    for i in range(5, 24):  # Chopped chives.
        a, r = i * 2.4, .008 + .0065 * math.sqrt(i)
        x, z = math.cos(a) * r, math.sin(a) * r
        y = _heaped(r) + .0012
        leaves.append(box((.0036, .0009, .0014), (x, y, z), ("#4c8a2e r0.5", "#6aa03e r0.5")[i % 2], turn=(20 * math.sin(i * 3), i * 67, 25 * math.sin(i * 5))))
    return [heap, gravy, pat, *leaves]


def _greens():
    """Peas and diced carrots, glossy with butter."""
    made = []
    for i in range(52):
        top = i >= 34
        k = i - 34 if top else i
        r, a = .0067 * math.sqrt(k + .4) * (.95 if not top else .92), k * 2.39996 + (1.1 if top else 0)
        s = .0049 + .0005 * math.sin(i * 7.1)
        at = (math.cos(a) * r, (.0052 if not top else .0128) + .0007 * math.sin(i * 3.3), math.sin(a) * r * .92)
        if i % 6 == 2:
            cube = box((.0098, .0086, .009), (at[0], at[1] - .0042, at[2]), "#ffffff r0.3", r=.0016, steps=1, turn=(25 * math.sin(i), i * 40, 20 * math.cos(i * 2)))
            made.append(tint(cube, lambda p, c: _mix("#ef8a2a", "#d2600f", _noise(p, .004, i))))
            continue
        pea = lathe([(0, -s), (s * .6, -s * .8), (s * .95, -s * .31), (s * .95, s * .31), (s * .6, s * .8), (0, s * .96)], "#ffffff r0.3", at, (i * 40, i * 25, i * 70), sides=9, crease=90)
        deep = .5 * math.sin(i * 12.7) + .5
        made.append(tint(pea, lambda p, c: _mix("#7fb23a", "#4b7f22", deep * .8 + .5 * (_noise(p, .004) - .5))))
    return made


def dinner():
    """One place, its plate at the origin, the food in three helpings, and what stands in the middle of the table.
    The side of the table is where the eater sits at +x."""
    made = [plate((0, 0, 0), .122, sides=48)]
    made += [lathe([(.1105, .0168), (.113, .0178), (.1145, .0181)], "#5f9a8c r0.3", sides=48)]
    # Cutlery beside it on a folded napkin. It lies along x, as the eater sits at the side.
    napkin = box((.125, .005, .085), (.0, 0, .185), "#ffffff", r=.002, steps=1)
    made += [cloth(napkin, "#b9c9a8"), cloth(box((.12, .003, .08), (.002, .005, .186), "#ffffff", r=.001, steps=1), "#c3d2b3")]
    right = move(knife(0, 0) + [one for one in spoon(.028, 0)], (.0, .001, -.15), (0, 90, 0))
    left = move(fork(0, 0), (.0, .008, .185), (0, 90, 0))
    made += right + left
    shade(made, .02, .35)
    # A glass of iced tea.
    glass = [lathe([(0, .008), (.0245, .008), (.026, .012), (.0305, .1), (.0315, .1015), (.0325, .1), (.029, .01), (.027, 0), (0, 0)], "#dfeaec r0.05 a0.3", sides=26)]
    glass.append(lathe([(0, .0085), (.0238, .0085), (.0252, .013), (.0284, .0765), (.027, .0772), (0, .0768)], "#7c3a10 r0.05 a0.86", sides=26))
    for i, (x, y, z) in enumerate(((.009, .0655, .006), (-.011, .068, -.003), (.002, .067, -.013))):
        glass.append(box((.0155, .015, .0155), (x, y, z), "#e9f1f2 r0.1 a0.55", r=.003, turn=(14 * i - 9, 37 * i, 11 - 9 * i), steps=1))
    out = {"place": made, "glass": glass}
    # The food, each helping round the plate's middle as dinner.gd turns it.
    def at(bite, r=.045): a = math.tau * bite / 3 + .4; return math.cos(a) * r, math.sin(a) * r
    x, z = at(0)
    sauce = loft([[(math.cos(a) * r * (1 + .1 * math.sin(3 * a) + .06 * math.sin(7 * a + 1)), y, math.sin(a) * r * .86 * (1 + .08 * math.sin(4 * a)) - .004) for a in (math.tau * i / 30 for i in range(30))] for r, y in ((.043, .0002), (.0415, .0022), (.03, .0027), (.0001, .0027))], "#ffffff r0.3", high=True, crease=80)
    tint(sauce, lambda p, c: _mix("#8a4a18", "#5a2a0c", _noise(p, .012)))
    out["food_1"] = shade(move([sauce, *_leg_of_chicken()], (x * .9, .006, z * .9), (0, -38, 0)), .02, .35)
    x, z = at(1)
    out["food_2"] = shade(move(_mash(), (x, .0062, z)), .012, .35)
    x, z = at(2)
    out["food_3"] = shade(move(_greens(), (x, .0066, z)), .009, .55)
    # A pot pie in a green dish with two ears: a crimped edge, glazed crust and juice at the slits.
    dish = [lathe([(0, 0), (.088, 0), (.094, .004), (.128, .04), (.136, .056), (.141, .058), (.142, .063), (.137, .066), (.13, .062), (.122, .045)], "#5f9a8c r0.3", sides=48, crease=60)]
    for s in (-1, 1):
        dish.append(loft([[(s * (.136 + k * .034), .056 + q * .004, w) for k, q, w in ((0, -1, w0), (1, -1, w1), (1, 1, w1), (0, 1, w0))] for w0, w1 in ((-.036, -.026), (-.03, -.02), (.03, .02), (.036, .026))], "#5f9a8c r0.3", low=True, high=True, crease=50))
    turns, rows, slits = 144, 30, [(.047, math.tau * i / 5 + .3) for i in range(5)]
    dots, faces, juice = [], [], {}
    for j in range(rows + 1):
        q = 1 - j / rows
        r = .134 * q
        for i in range(turns):
            a = math.tau * i / turns
            if r > .112:  # Pinched between finger and thumb all the way round.
                k = (r - .112) / .022
                y = .066 + .0085 * math.sin(math.pi * k) + .0042 * math.sin(a * 30) * math.sin(math.pi * min(1, k * 1.1)) - .006 * k * k
                rr = r + .003 * math.sin(a * 30) * k
            else:
                y, rr = .064 + .021 * (1 - (r / .112) ** 2) ** .8 + .0014 * noise.noise(Vector((math.cos(a) * r, 0, math.sin(a) * r)) / .016) + .0007 * noise.noise(Vector((math.cos(a) * r, 0, math.sin(a) * r)) / .005), r
            px, pz = math.cos(a) * rr, math.sin(a) * rr
            wet = 0
            for far, b in slits:
                along, off = px * math.cos(b) + pz * math.sin(b), -px * math.sin(b) + pz * math.cos(b)
                gape = .0062 * max(0, 1 - ((along - far) / .021) ** 2)
                if gape > 0:
                    cut = max(0, 1 - abs(off) / (gape + .0025))
                    y += .0035 * max(0, 1 - abs(abs(off) - gape - .003) / .004) * min(1, gape / .003) - .006 * (abs(off) < gape)
                    wet = max(wet, 1 if abs(off) < gape else .0)
                    wet = max(wet, .35 * max(0, 1 - (abs(off) - gape) / .006) if abs(off) >= gape else wet)
            juice[len(dots)] = wet
            dots.append(game(px, y, pz))
        if j == rows:
            faces.append([(j - 1) * turns + i for i in range(turns)])
        elif j:
            faces += [((j - 1) * turns + i, (j - 1) * turns + (i + 1) % turns, j * turns + (i + 1) % turns, j * turns + i) for i in range(turns)]
    mesh = bpy.data.meshes.new("crust")
    mesh.from_pydata(dots, [], faces)
    crust = kit._add("crust", mesh, "#ffffff r0.5")
    layer = crust.data.color_attributes["Color"]
    for corner in crust.data.loops:
        p = Vector(crust.data.vertices[corner.vertex_index].co)
        p = Vector((p.x, p.z, -p.y))
        r = math.hypot(p.x, p.z)
        high = (p.y - .064) / .018
        brown = _noise(p, .021) * .75 + _noise(p, .007, 2) * .35 + .4 * (r > .112) * max(0, high) + .05 + .12 * high
        tone_ = _mix("#e2ad5c", "#96480f", brown)
        tone_ = tone_.lerp(Vector(kit._linear("#5e2c10")), max(0, _noise(p, .004, 5) - .72) * 2.4)
        layer.data[corner.index].color = (*tone_.lerp(Vector(kit._linear("#8a2f0c")), min(1, juice[corner.vertex_index])), 1)
    modify(crust, "DECIMATE", ratio=.42)
    crust.data.shade_smooth()
    # Rolls in a basket with a cloth, and salt and pepper.
    basket, at_ = [], (0, 0, .43)
    straw = ("#b98a4c r0.9", "#a87a3e r0.9", "#c79a5c r0.9")
    for k in range(7):
        r, y = .058 + .0026 * k, .004 + .0062 * k
        basket.append(tube([(math.cos(a) * (r + .0016 * (-1) ** (i + k)), y, math.sin(a) * (r + .0016 * (-1) ** (i + k))) for i, a in enumerate(math.tau * i / 28 for i in range(29))], .0036, straw[k % 3], sides=5, caps=False))
    basket += [tube([(math.cos(a) * .0745, .047 + .0022 * math.sin(i * 2.1), math.sin(a) * .0745) for i, a in enumerate(math.tau * i / 36 for i in range(37))], .005, straw[0], sides=6, caps=False), lathe([(0, .003), (.06, .003)], straw[1], sides=20)]
    linen = sheet((.19, .19), "#ffffff", (0, .034, 0), parts=(30, 30))
    bend(linen, lambda p: Vector((p.x * (1 - .16 * min(1, math.hypot(p.x, p.z) / .1)), .012 + .036 * min(1, (math.hypot(p.x, p.z) / .068) ** 3) - .55 * max(0, math.hypot(p.x, p.z) - .079) + .0035 * math.sin(math.atan2(p.z, p.x) * 9) * min(1, math.hypot(p.x, p.z) / .06), p.z * (1 - .16 * min(1, math.hypot(p.x, p.z) / .1)))))
    basket.append(cloth(linen, "#efe9da"))
    basket[-1].data.shade_smooth()
    for i in range(5):
        a = math.tau * i / 4 + .5
        x, z, y = (math.cos(a) * .034, math.sin(a) * .034, .016) if i < 4 else (.002, -.003, .042)
        roll = lathe([(0, .0), (.02, .001), (.029, .009), (.0305, .018), (.026, .029), (.015, .0365), (0, .0385)], "#ffffff r0.5", (0, 0, 0), sides=20, crease=90)
        modify(roll, "SUBSURF", levels=1, subdivision_type="SIMPLE")
        bend(roll, lambda p: Vector((p.x * 1.06, p.y - .003 * max(0, 1 - abs(p.x * .8 + p.z * .6) / .005) * max(0, p.y / .038), p.z * .97)))
        rumple(roll, .0012, .012, i)
        tint(roll, lambda p, c: _mix("#efd09a", "#b06a24", p.y / .03 * .85 - .22 + .5 * (_noise(p, .012, i) - .4) + .4 * (p.y > .034)))
        basket += move([roll], (x, y, z), (14 * math.sin(a), 70 * i, -14 * math.cos(a)))
    move(basket, at_)
    shakers = []
    for s, top in ((-1, "#2b2a28 r0.5"), (1, "#c9ccce r0.3 m0.9")):
        x = s * .03
        shakers += [lathe([(0, 0), (.0165, 0), (.018, .003), (.0165, .012), (.0125, .036), (.0135, .043)], "#f3f1ea r0.3", (x, 0, -.43), sides=8, crease=20), lathe([(.0145, .042), (.0148, .05), (.012, .0575), (.005, .0605), (0, .061)], "#c9ccce r0.3 m0.9", (x, 0, -.43), sides=16)]
        shakers += [lathe([(.0009, 0), (0, .0004)], "#1f1d1b r0.5", (x + .0045 * math.cos(a), .0601, -.43 + .0045 * math.sin(a)), sides=5) for a in (math.tau * i / 5 for i in range(5))]
        shakers.append(lathe([(.0148, .02), (.0143, .026)], "#5f9a8c r0.3", (x, 0, -.43), sides=8, crease=20))
    out["dish"] = shade(dish + shakers, .04, .4) + shade([crust] + basket, .02, .45)
    export(WHERE + "dinner.glb", out)
    return {"dish": (.6, 0)}, (.75, .5, .75), (.4, .02, .05)


def desk():
    """The tape recorder and the radio."""
    shell, out = "#d9d3c2 r0.5", {}
    made = [loft([ring(.352, .292, .022, 0), ring(.36, .3, .024, .008), ring(.36, .3, .024, .088), ring(.352, .292, .022, .097), ring(.34, .28, .018, .1)], shell, high=True, crease=45)]
    made += [cut_out(rounded(.332, .175, .012), .004, "#33353a r0.3", (0, .1015, -.045), (-90, 0, 0), r=.001), lathe([(.0135, 0), (.013, .004)], "#1f1d1b r0.9", (-.14, -.004, .11), sides=12)]
    made += [box((.334, .004, .003), (0, .1005, z), STEEL, r=.001, steps=1) for z in (-.134, .044)]
    made += [cut_out([(-.055, 0), (.055, 0), (.04, .022), (-.04, .022)], .02, shell, (0, .114, .022), (-90, 0, 0), r=.003)]  # The heads' cover.
    made += [lathe([(.0045, 0), (.0045, .015), (.006, .017), (0, .018)], STEEL, (s * .052, .103, .012), sides=12) for s in (-1, 1)]
    # The tape runs from reel to reel past the heads.
    made += [box((.0006, .006, .06), (s * .1, .108, -.012), "#4b2f1f r0.3", turn=(0, -s * 38, 0)) for s in (-1, 1)]
    made += [lathe([(.012, 0), (.0115, .009), (.009, .011), (0, .011)], "#22242a r0.5", (x, .1, .1), sides=20) for x in (-.13, -.095)]
    made += [box((.0015, .001, .008), (x, .111, .093), "#f4f1e6 r0.5") for x in (-.13, -.095)]
    made += [cut_out(rounded(.05, .024, .003), .002, "#e9dfb8 r0.5", (-.045, .1015, .1), (-90, 0, 0)), box((.0008, .001, .015), (-.05, .1025, .1), "#b3322c r0.5", turn=(0, 25, 0))]
    made += [cut_out(rounded(.066, .04, .005), .002, "#33353a r0.3", (0, .1002, .1), (-90, 0, 0))]
    made += [tube([(-.155, .05, .15), (-.155, .062, .175), (0, .066, .182), (.155, .062, .175), (.155, .05, .15)], .007, "#5a3a26 r0.5", sides=8, smooth=4)]
    made += [box((.24, .0025, .001), (0, .024 + .0065 * k, .1502), "#4a4038 r0.9") for k in range(4)]
    out["tape"] = shade(made, .03, .4)
    for name, wound in (("reel_full", .068), ("reel_half", .05)):
        reel = [lathe([(.02, .0015), (wound, .0015), (wound, .0068), (.02, .0068)], "#4b2f1f r0.3", sides=32), lathe([(.02, -.001), (.02, .009), (.017, .011), (.007, .011), (.0065, .014), (0, .0145)], shell, sides=20)]
        # Clear flanges, cut with three windows.
        for y in (0, .0078):
            windows = [[(math.cos(a) * r, math.sin(a) * r) for a, r in [(math.tau * k / 3 + b, .034) for b in (.35, .7, 1.05, 1.4, 1.75)] + [(math.tau * k / 3 + b, .063) for b in (1.75, 1.4, 1.05, .7, .35)]] for k in range(3)]
            reel.append(cut_out(circle(.075, sides=36), .001, "#cfd2cf r0.3", (0, y, 0), (-90, 0, 0), holes=windows))
        out[name] = shade(reel, .02, .4)
    out["key"] = shade([loft([ring(.056, .032, .004, -.009), ring(.056, .032, .004, .006), ring(.05, .026, .003, .009)], "#b3322c r0.3", high=True)], .01, .3)
    # The radio: a rounded case with a gold grille, a glass dial and two knobs.
    case = "#6f9a92 r0.3"
    made = [loft([standing(.3, .16, .04, -.06, 0, .1), standing(.326, .186, .05, -.054, 0, .1), standing(.34, .2, .052, -.035, 0, .1), standing(.34, .2, .052, .04, 0, .1), standing(.332, .192, .05, .054, 0, .1), standing(.316, .176, .044, .06, 0, .1), standing(.308, .168, .04, .0565, 0, .1)], case, low=True, crease=60)]
    made.append(cut_out(rounded(.31, .17, .04, 0, .1), .003, "#e9e2cc r0.5", (0, 0, .055)))
    made += [cut_out(rounded(.142, .146, .024, -.075, .1), .003, "#3a322a r0.9", (0, 0, .0565)), *[box((math.sqrt(max(.0001, .071 ** 2 - (max(0, abs(y - .1) - .05)) ** 2 * 6)) * 2, .0055, .005), (-.075, y - .0027, .0605), "#cbb98e r0.3 m0.9", r=.002, steps=1) for y in (.036 + .0128 * k for k in range(11))]]
    made += [frame_round(.152, .156, .1, .0565, [(0, 0), (0, .005), (.004, .006), (.007, .003)], "#cbb98e r0.3 m0.9", -.075)] * 1
    made += [frame_round(.134, .066, .14, .0565, [(0, 0), (0, .006), (.004, .008), (.008, .0065), (.009, .002)], "#cbb98e r0.3 m0.9", .085)]
    for x in (.05, .12):
        made += [lathe([(.021, 0), (.021, .004), (.018, .006), (.0165, .02), (.014, .023), (0, .022)], "#4a3a2c r0.3", (x, .06, .057), (90, 0, 0), sides=20), box((.0018, .008, .001), (x, .066, .0795), "#e9e2cc r0.5")]
    made += [tube([(-.11, .195, -.01), (-.1, .222, -.01), (.1, .222, -.01), (.11, .195, -.01)], .0075, "#4a3a2c r0.3", sides=8, smooth=4)]
    made += [lathe([(.012, 0), (.012, .006)], "#1f1d1b r0.9", (s * .11, -.0, z), sides=10) for s in (-1, 1) for z in (-.03, .03)]
    a, c = Vector((.13, .19, -.05)), Vector((.22, .5, -.055))
    made += [tube([tuple(a.lerp(c, k / 3)), tuple(a.lerp(c, (k + 1) / 3))], r, STEEL, sides=6) for k, r in enumerate((.0032, .0025, .0018))] + [lathe([(0, -.004), (.0035, 0), (0, .004)], STEEL, tuple(c), sides=8)]
    out["radio"] = shade(made, .03, .45)
    export(WHERE + "desk.glb", out)
    return {"tape": (-.3, 0), "reel_full": (-.385, .108), "reel_half": (-.215, .108), "key": (-.3, .1), "radio": (.2, 0)}, (.1, .45, .8), (-.05, .1, 0)


def boxes():
    """Moving boxes: one that opens, cartons taped shut, and what was packed."""
    card, out = (.9, .72, .5), {}
    brown, inside = "#b98f5e r0.9", "#a57f52 r0.9"

    def carton(w, h, d, seed, tape=True):
        body = box((w, h, d), (0, 0, 0), brown, r=.006, steps=2)
        modify(body, "SUBSURF", levels=2, subdivision_type="SIMPLE")
        bend(body, lambda p: Vector((p.x * (1 + .012 * math.sin(math.pi * p.y / h)), p.y - .004 * (p.y > h - .02) * math.cos(p.x * 9), p.z * (1 + .015 * math.sin(math.pi * p.y / h)))))
        rumple(body, .0025, .16, seed)
        made = [body, box((w - .012, .0012, .003), (0, h - .001, 0), "#6e5232 r0.9")]
        if tape:
            made += [box((w + .004, .0011, .05), (0, h - .0002, 0), "#d9c08c r0.3"), *[box((.0012, .09, .05), (s * (w / 2 + .0024), h - .09, 0), "#d9c08c r0.3") for s in (-1, 1)]]
        # Hand holes with a shadow in them.
        for s in (-1, 1):
            made.append(cut_out(rounded(.085, .026, .0129), .0014, "#3c2c1c r0.9", (s * (w / 2 + .0035), h * .72, 0), (0, 90, 0)))
        return made
    a = move(carton(.52, .4, .42, 1), (0, 0, 0))
    b_ = move(carton(.52, .4, .42, 2), (.56, 0, .05))
    c = move(carton(.46, .36, .4, 3), (.2, .4, .02), (0, 8, 0))
    out["cartons"] = shade(a + b_ + c, .1, .5)
    made = []
    for s in (-1, 1):
        for size, at in (((.52, .4, .006), (0, 0, s * .203)), ((.006, .4, .4), (s * .257, 0, 0))):
            wall = box(size, at, brown, r=.002, steps=1)
            made.append(wall)
        made.append(box((.006, .19, .39), (s * (.257 + .055), .21, 0), brown, r=.002, steps=1, turn=(0, 0, -s * 148 + s * 180 * 0)))
        move(made[-1:], (0, 0, 0))
    made = made[:2] + made[3:5]
    made.append(box((.508, .006, .4), (0, .004, 0), inside))
    for s in (-1, 1):  # The two short flaps hang outside.
        flap = box((.006, .19, .385), (0, -.19, 0), brown, r=.002, steps=1)
        made += move([flap], (s * .262, .398, 0), (0, 0, s * 16))
    # Crumpled paper lies in the bottom.
    paper = sheet((.49, .38), "#e9e2d0 r0.9", (0, .1, 0), parts=(22, 17))
    rumple(paper, .07, .07, 4)
    rumple(paper, .03, .03, 6)
    paper.data.set_sharp_from_angle(angle=math.radians(24))
    made.append(paper)
    out["open_box"] = shade(made, .12, .55)
    out["flap"] = [box((.51, .006, .2), (0, -.003, -.1), "#c29a6a r0.9", r=.002, steps=1)]
    small = carton(.26, .2, .21, 5)
    out["small_box"] = shade(small, .05, .4)
    # An alarm clock on two feet, with bells.
    red = "#b5483c r0.3"
    made = [lathe([(.066, -.03), (.072, -.026), (.073, 0), (.072, .026), (.067, .032), (.061, .031), (.059, .024), (0, .024)], red, (0, .085, 0), (90, 0, 0), sides=32), lathe([(.0585, .0242), (0, .0246)], "#f6f1e2 r0.5", (0, .085, 0), (90, 0, 0), sides=32), lathe([(0, -.034), (.05, -.033), (.066, -.03)], STEEL, (0, .085, 0), (90, 0, 0), sides=32)]
    for i in range(12):
        t = math.tau * i / 12
        made.append(box((.0028 if i % 3 == 0 else .0015, .008, .0007), (.049 * math.sin(t), .085 + .049 * math.cos(t) - .004, .0247), IRON, turn=(0, 0, -math.degrees(t))))
    made += [box((.0035, .034, .0012), (-.013, .073 + .005, .0265), IRON, turn=(0, 0, 52)), box((.0025, .046, .0012), (.012, .085 - .0, .0275), IRON, turn=(0, 0, -34)), lathe([(.004, 0), (.003, .002), (0, .003)], STEEL, (0, .085, .027), (90, 0, 0), sides=10)]
    for s in (-1, 1):
        made += [tube([(s * .035, .03, 0), (s * .05, 0, 0)], .005, STEEL, sides=8), lathe([(.024, 0), (.0235, .007), (.017, .015), (.005, .018), (.004, .023), (0, .024)], STEEL, (s * .034, .1535, 0), (0, 0, -s * 22), sides=18), tube([(s * .03, .14, 0), (s * .035, .156, 0)], .003, STEEL, sides=6)]
    made += [tube([(0, .155, 0), (0, .176, 0)], .002, STEEL, sides=6), lathe([(0, -.007), (.006, -.005), (.006, .005), (0, .007)], STEEL, (0, .179, 0), (0, 0, 90), sides=10), tube([(-.028, .172, 0), (-.022, .195, 0), (0, .203, 0), (.022, .195, 0), (.028, .172, 0)], .003, STEEL, sides=6, smooth=4)]
    out["alarm"] = shade(made, .03, .4)
    export(WHERE + "boxes.glb", out)
    return {"cartons": (-1, 0), "open_box": (.6, 0), "flap": (.6, .4), "small_box": (1.2, 0), "alarm": (1.5, 0)}, (.5, 1.2, 2.3), (.3, .25, 0)


def sky():
    """The switch desk behind the sky, one of its levers, and the truck that runs on the rail."""
    green, out = "#5d6a63 r0.5", {}
    made = [loft([standing(1.68, .84, .012, 0, 0, 1.3), standing(1.7, .86, .018, .004, 0, 1.3), standing(1.7, .86, .018, .108, 0, 1.3), standing(1.692, .852, .016, .117, 0, 1.3), standing(1.672, .832, .012, .12, 0, 1.3)], green, high=True, crease=45)]
    made += [lathe([(.009, 0), (.009, .003), (.007, .0055), (0, .006)], STEEL, (sx * .815, 1.3 + sy * .39, .12), (90, 0, 0), sides=12) for sx in (-1, 0, 1) for sy in (-1, 1)]
    made += [box((.0015, .009, .0006), (sx * .815, 1.3 + sy * .39 - .0045, .1262), GAP, turn=(0, 0, 35 * sx + 10)) for sx in (-1, 0, 1) for sy in (-1, 1)]
    made += [cut_out(rounded(1.6, .09, .006, 0, 1.64), .003, "#e8e2cc r0.5", (0, 0, .1215), r=.0008)]
    for i in range(5):
        x = (i - 2) * .3
        made += [cut_out(rounded(.12, .22, .012, x, 1.26), .008, "#22242a r0.5", (0, 0, .124), r=.002, holes=[rounded(.034, .15, .012, x, 1.26)]), box((.034, .15, .001), (x, 1.185, .1205), "#0e0d0c r0.9")]
        made += [lathe([(.005, 0), (.0045, .002), (0, .003)], STEEL, (x + s * .045, 1.26 + t * .095, .128), (90, 0, 0), sides=8) for s in (-1, 1) for t in (-1, 1)]
        made += [cut_out(rounded(.23, .06, .004, x, 1.09), .003, "#e8e2cc r0.5", (0, 0, .1215), r=.0008), lathe([(.026, 0), (.026, .005), (.022, .009), (.0185, .009), (.0185, .003)], STEEL, (x, 1.45, .12), (90, 0, 0), sides=20)]
    made += [cut_out(rounded(.066, .1, .006, .68, .95), .004, "#22242a r0.5", (0, 0, .122), r=.001)]
    for x in (-.6, 0, .6):
        made += [tube([(x, 1.7, .05), (x, 4.5, .05)], .0175, "#8a8f92 r0.3 m0.9", sides=12), lathe([(.03, 0), (.03, .02), (.024, .024), (.024, .04)], "#8a8f92 r0.3 m0.9", (x, 1.73, .05), sides=6)]
        made += [box((.07, .02, .025), (x, y, .02), "#8a8f92 r0.3 m0.9", r=.003, steps=1) for y in (2.2, 3.2, 4.2)]
    # A grille with a hum behind it, low on the left.
    made += [box((.3, .005, .002), (-.55, .915 + .014 * k, .1202), GAP) for k in range(5)]
    out["desk"] = shade(made, .05, .4)
    lever = [lathe([(.018, -.02), (.018, .02)], STEEL, (0, 0, .0), (0, 0, 90), sides=14), box((.02, .012, .085), (0, -.006, .045), BRASS, r=.003, steps=1), lathe([(.013, 0), (.016, .004), (.019, .02), (.0205, .034), (.017, .046), (.008, .052), (0, .053)], "#8c2f2b r0.3", (0, 0, .082), (90, 0, 0), sides=18)]
    out["lever"] = shade(lever, .03, .4)
    cream = "#e8e2cc r0.5"
    made = [loft([ring(.31, .13, .02, .04), ring(.336, .156, .03, .05), ring(.34, .16, .03, .06), ring(.34, .16, .03, .185), ring(.33, .15, .028, .198), ring(.3, .12, .02, .2)], cream, low=True, high=True, crease=50), loft([ring(.343, .163, .03, .1), ring(.346, .166, .031, .103), ring(.346, .166, .031, .127), ring(.343, .163, .03, .13)], "#e5a0a8 r0.5")]
    for x in (-.12, .12):
        made += [lathe([(.012, -.016), (.036, -.016), (.036, -.012), (.03, -.008), (.03, .008), (.036, .012), (.036, .016), (.012, .016)], "#3a3c40 r0.3 m0.9", (x, .035, .0), (90, 0, 0), sides=20)]
    made += [loft([[(r * math.cos(math.tau * i / 28), .12 + r * math.sin(math.tau * i / 28), z) for i in range(28)] for r, z in ((.02, .07), (.024, .1), (.032, .14), (.05, .19), (.08, .24), (.118, .285), (.123, .292), (.118, .294), (.078, .243), (.047, .19), (.02, .12))], GALV, crease=60)]
    made += [lathe([(.004, 0), (.02, .035), (.046, .118), (.05, .12), (.05, .13), (.04, .131)], "#c99a5a r0.9", (0, .198, -.02), sides=20)]
    scoop = lathe([(.044, 0), (.054, .004), (.056, .016), (.05, .044), (.033, .066), (.012, .076), (.004, .083), (0, .083)], "#f3d9dc r0.5", (0, .322, -.02), sides=20, crease=80)
    made.append(rumple(scoop, .004, .02, 1))
    out["truck"] = shade(made, .06, .4)
    out["switch_box"] = shade([loft([standing(.1, .16, .01, -.025), standing(.1, .16, .01, .02), standing(.092, .152, .009, .025)], green, high=True), cut_out(rounded(.03, .062, .004), .003, "#22242a r0.5", (0, 0, .026)), *[lathe([(.004, 0), (0, .002)], STEEL, (0, y, .0265), (90, 0, 0), sides=8) for y in (-.05, .05)], tube([(0, .08, 0), (0, 1.0, 0)], .009, "#8a8f92 r0.3 m0.9", sides=8)], .02, .4)
    export(WHERE + "sky.glb", out)
    return {"desk": (0, 0), "lever": (-.6, 1.26), "truck": (1.4, 1.2), "switch_box": (1.2, 1.3)}, (.7, 1.7, 3.0), (.3, 1.35, 0)


def bench():
    """The workbench in the garage, one of its three drawers, and paint cans."""
    out, tone = {}, (.95, .78, .52)
    made = []
    for i in range(4):
        made.append(board((1.8, .045, .146), (0, .845, -.225 + .15 * i), tone, .005, along="x"))
    for sx in (-1, 1):
        for sz in (-1, 1):
            made.append(board((.085, .845, .085), (sx * .82, 0, sz * .225), tone, .005, along="y"))
        made += [board((.035, .1, .37), (sx * .82, .16, 0), tone, .004, along="z"), board((.035, .12, .37), (sx * .82, .72, 0), tone, .004, along="z")]
        made += [lathe([(.011, 0), (.011, .005), (.006, .006), (.006, .012), (0, .012)], "#6d6f70 r0.3 m0.9", (sx * .82, y, .268), (90, 0, 0), sides=6) for y in (.2, .78)]
    made += [board((1.6, .1, .035), (0, .16, sz * .225), tone, .004, along="x") for sz in (-1, 1)] + [board((1.6, .13, .03), (0, .71, -.225), tone, .004, along="x"), board((1.62, .035, .03), (0, .65, .225), tone, .003, along="x")]
    made += [board((.03, .16, .03), (x, .685, .225), tone, .003, along="y") for x in (-.2775, .2775)]
    for i in range(3):
        made.append(board((1.6, .018, .155), (0, .262, -.165 + .165 * i), (.98, .84, .62), .002, along="x"))
    # Cans of house paint, dripped at the rim.
    for i, tone_ in enumerate(("#a9c0d9", "#f0dfa8", "#a3cdb4", "#e8b8b4")):
        x = -.68 + .2 * i
        made += [lathe([(0, 0), (.078, 0), (.081, .003), (.08, .008), (.08, .132), (.083, .136), (.081, .14)], "#c9ccce r0.3 m0.9", (x, .281, .01), sides=24), lathe([(.0806, .02), (.0806, .11)], f"{tone_} r0.5", (x, .281, .01), sides=24), lathe([(.081, .139), (.074, .14), (.07, .134), (0, .134)], "#c9ccce r0.3 m0.9", (x, .281, .01), sides=24)]
        made += [box((.012, .05 - .012 * (i % 2), .002), (x + .02 * (i % 3 - 1), .368 + .012 * (i % 2), .0905), f"{tone_} r0.5", r=.0008, steps=1), tube([(x - .081, .4, .01), (x - .07, .37, .07), (x, .335, .1), (x + .07, .37, .07), (x + .081, .4, .01)], .0018, STEEL, sides=5, smooth=3)]
    out["bench"] = shade(made, .12, .5)
    fw, fh, deep = .5, .14, .5
    d = [board((fw, fh, .02), (0, -fh / 2, 0), (.62, .46, .3), .004, along="x")]
    d += [board((.012, .1, deep), (s * (fw / 2 - .02), -.05, -deep / 2 - .01), PINE, .001, along="z") for s in (-1, 1)] + [board((fw - .04, .1, .012), (0, -.05, -deep), PINE, .001, along="x"), board((fw - .04, .006, deep), (0, -.05, -deep / 2 - .008), PINE, .0005, along="z")]
    d += [cut_out([(-.045, .012), (.045, .012), (.04, -.012), (.025, -.02), (-.025, -.02), (-.04, -.012)], .004, STEEL, (0, .012, .012), r=.001), tube([(-.036, .012, .012), (-.034, -.004, .034), (0, -.01, .038), (.034, -.004, .034), (.036, .012, .012)], .006, STEEL, sides=8, smooth=4)]
    out["drawer"] = shade(d, .04, .5)
    # What the drawers hold: screwdrivers, forks, keys, papers.
    tools = []
    for k, c in enumerate(("#b3322c r0.3", "#d8a824 r0.3", "#3a7a55 r0.3")):
        x = (k - 1) * .09
        fl = [(.0, 0), (.011, 0), (.0125, .006), (.0125, .07), (.0105, .08), (.006, .088), (.006, .092), (0, .092)]
        h = lathe(fl, c, (x, .0125, -.08), (-90, 0, 0), sides=8, crease=20)
        tools += [h, tube([(x, .0125, -.17), (x, .0125, -.265)], .0032, STEEL, sides=8), box((.009, .0016, .018), (x, .0117, -.273), STEEL, r=.0005, steps=1)]
    out["tools"] = shade(tools, .02, .4)
    forks = []
    for k in range(4):
        forks += fork((k - 3.4) * .036, -.18) + (knife((k + .7) * .036, -.18) if k % 2 else spoon((k + .7) * .036, -.18))
    out["forks"] = shade(forks, .01, .3)
    papers = []
    for k in range(5):
        p = sheet((.2, .27), "#efe8d6 r0.9", (.008 * math.sin(k * 2), .003 + .0028 * k, -.19), (0, 5 * math.sin(k * 3.1), 0), (4, 5))
        rumple(p, .004, .1, k)
        papers.append(p)
    pencil = [lathe([(0, 0), (.0037, .001), (.0037, .135), (.0008, .149), (0, .15)], "#d8a824 r0.5", (-.075, .022, -.1), (2, 100, 90), sides=6, crease=20), lathe([(.0038, 0), (.0038, .01), (.0036, .017), (0, .018)], "#d98d86 r0.9", (-.075, .022, -.1), (2, 100, 90), sides=8)]
    out["papers"] = papers + shade(pencil, .01, .2)
    key = []
    for k in range(4):
        x = (k - 1.5) * .06
        bow_ = lathe([(.0045, -.0012), (.012, -.0012), (.0128, 0), (.012, .0012), (.0045, .0012), (.0045, -.0012)], BRASS, (x, .006, -.11), sides=18)
        key += [bow_, box((.0055, .0022, .042), (x, .0049, -.143), BRASS, r=.0007, steps=1), *[box((.004, .0022, .0045), (x + .0035, .0049, -.15 - .0072 * j), BRASS) for j in range(3 - k % 2)]]
        key += [cut_out([(-.015, -.024), (.015, -.024), (.015, .016), (.008, .024), (-.008, .024), (-.015, .016)], .0014, "#efe8d6 r0.9", (x, .005, -.06), (-90, 0, 0)), tube([(x, .008, -.084), (x + .004, .012, -.092), (x, .008, -.1), (x - .003, .004, -.092), (x, .008, -.084)], .0007, "#b9a27a r0.9", sides=4, smooth=2)]
    out["keys"] = shade(key, .01, .3)
    from furniture import folded
    cloths = folded(.27, .07, .24, "#e7e2d4", (-.29, 0, -.2), 1) + folded(.27, .07, .24, "#a9c0d9", (0, 0, -.2), 2) + folded(.27, .07, .24, "#e7e2d4", (.29, 0, -.2), 3)
    out["cloths"] = shade(cloths, .04, .4)
    out["cloth"] = shade(folded(.27, .07, .24, "#e7e2d4", (-.05, 0, -.18), 1), .04, .3)
    export(WHERE + "bench.glb", out)
    return {"bench": (-.6, 0), "drawer": (.75, .7), "tools": (.8, .2), "forks": (1.2, .2), "keys": (1.6, .2), "papers": (.8, 0), "cloths": (1.5, 0)}, (.4, 1.4, 2.6), (.3, .45, 0)


def model():
    """The street at .045 of its size, for model.gd."""
    import json
    import small_street
    floor = json.loads((Path(__file__).resolve().parents[3] / "data/floors/suburb.json").read_text())
    export(WHERE + "model.glb", small_street.build(floor["props"]))
    drop_uvs(kit.ROOT / WHERE / "model.glb", plain=True)
    return {"table": (0, 0), "house_two": (-.6, .82), "house_four": (0, .82), "house_ten": (.1, .82), "tree": (.6, .82), "figure": (.7, .82)}, (.2, 1.7, 1.6), (0, .8, 0)


GROUPS = {one.__name__: one for one in (dinner, desk, boxes, sky, bench, model)}

if __name__ == "__main__":
    for name in sys.argv[2:] or GROUPS:
        start()
        spots, eye, to = GROUPS[name]()
        if len(sys.argv) > 1 and sys.argv[1] != "-":
            for one in bpy.context.scene.objects:
                if spots and not one.name.startswith("Look"):
                    x, y = spots.get(one.name, (90, 0))
                    one.location = game(x, y, 0)
            see(sys.argv[1].replace(".png", f"_{name}.png"), eye, to, (1100, 700), 38)
