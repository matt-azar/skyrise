"""What lies on the tables of the thirteenth floor, what the surveyor carries, and the bucket."""
from parts import *

CASE = "#3a3a34 r0.4"
FOAM = "#57523f r1.0"
STEEL = "#9a978a r0.35 m0.6"


def case():
    """The lower half of a surveyor's case, 0.56 by 0.36, with places cut in its foam."""
    made = [pressed((.560, .360), [(.012, .000), (.004, .003), (.001, .010), (0, .020), (0, .080), (-.003, .0815), (-.003, .0890), (0, .0900), (.0085, .0900), (.0100, .0880), (.0100, .070)], CASE, (0, 0, 0), LYING, r=.026, steps=4)]
    for x in (-.17, .17): # Ribs under the rim, as moulded cases have.
        for side in (-1, 1):
            made.append(box((.030, .060, .006), (x, .014, side * .1805), CASE, r=.002, steps=1))
    holes = [rounded(.066, .142, .010, -.19, -.03, steps=2), circle(.0565, 0, -.05, 28), rounded(.052, .044, .008, .17, -.05, steps=2)]
    top = cut_out(rounded(.538, .338, .018, steps=3), .014, FOAM, (0, .079, 0), LYING, holes=holes)
    made.append(top)
    made.append(pressed((.538, .338), [(0, .0715), (0, .0725)], "#454131 r1.0", (0, 0, 0), LYING, r=.018, open_back=True))
    # A handle in the middle of the front, and a latch at each side of it.
    grip = [(-.062, .052, .184), (-.062, .050, .200), (-.050, .049, .207), (.050, .049, .207), (.062, .050, .200), (.062, .052, .184)]
    made.append(tube(grip, .0070, "#26251f r0.4", sides=10, smooth=3))
    for x in (-.062, .062):
        made.append(box((.018, .026, .010), (x, .039, .183), CASE, r=.003, steps=1))
    for x in (-.17, .17):
        made.append(box((.042, .038, .0060), (x, .048, .1845), STEEL, r=.0015, steps=1))
        made.append(box((.030, .012, .0050), (x, .050, .1885), STEEL, r=.0015, steps=1, turn=(-14, 0, 0)))
        made.append(tube([(x - .012, .070, .189), (x - .012, .0885, .1895), (x + .012, .0885, .1895), (x + .012, .070, .189)], .0012, STEEL, sides=5))
    for x in (-.19, 0, .19):
        made.append(lathe([(0, 0), (.0042, 0), (.0042, .070), (0, .070)], STEEL, (x - .035, .0905, -.1845), (0, 0, -90), sides=10))
    return shade(made, reach=.04, strength=.6, rays=16)


def lid():
    """From its hinge up, open toward the front."""
    made = [pressed((.560, .360), [(.012, -.050), (.004, -.047), (.001, -.040), (0, -.030), (0, -.009), (-.003, -.0075), (-.003, -.0005), (0, 0), (.0085, 0), (.0100, -.002), (.0100, -.016)], CASE, (0, .180, 0), r=.026, steps=4)]
    made.append(pressed((.538, .338), [(0, -.022), (0, -.0145), (.003, -.0130)], FOAM, (0, .180, 0), r=.018, open_back=True))
    for x in (-.17, .17):
        made.append(box((.034, .012, .005), (x, .358, -.012), STEEL, r=.001, steps=1))
    return shade(made, reach=.04, strength=.5, rays=16)


def measure():
    """A laser measure lying on its back. Its light comes out at the far end, -z."""
    yellow, grip = "#c8861e r0.45", "#26241f r0.8"
    made = [pressed((.0555, .130), [(.005, .002), (.001, .004), (0, .008), (0, .020), (.0012, .0245), (.004, .0270), (.007, .0278)], yellow, (0, 0, 0), LYING, r=.011, steps=4)]
    for side in (-1, 1): # Rubber along its sides.
        path = [(side * .0262, .0145, z) for z in (-.040, .050)]
        made.append(tube(path, .0062, grip, sides=8))
        for i in range(7):
            made.append(box((.0016, .010, .0022), (side * .0323, .0095, -.004 + i * .007), grip))
    made.append(pressed((.0460, .0400), [(0, .0272), (0, .0284), (.0010, .0289), (.0022, .0289), (.0030, .0281)], grip, (0, 0, -.030), LYING, r=.004, open_back=True))
    made.append(pressed((.0410, .0350), [(0, .0278), (.0003, .0283)], "#9aa777 r0.3 g0.35", (0, 0, -.030), LYING, r=.002, open_back=True))
    made.append(pressed((.0200, .0200), [(0, .0272), (.0006, .0300), (.0022, .0308), (.0060, .0304)], "#a02a18 r0.45", (0, 0, .012), LYING, r=.008, steps=4, open_back=True))
    for x in (-.0135, .0135):
        for z in (.034, .046):
            made.append(pressed((.0130, .0078), [(0, .0272), (.0005, .0288), (.0018, .0293)], grip, (x, 0, z), LYING, r=.0030, steps=2, open_back=True))
    for x, radius in ((-.012, .0060), (.012, .0040)): # Two lenses in the end.
        made.append(lathe([(radius + .0015, 0), (radius + .0015, .0012), (radius, .0012), (radius * .9, -.0002), (0, .0004)], "#15171c r0.45", (x, .0150, -.0648), (-90, 0, 0), sides=14))
    return shade(made, reach=.012, strength=.5, rays=16)


def tape():
    """A roll of masking tape lying flat, its end folded over to find it by."""
    rings = [(.0362, .0008)]
    for i in range(4):
        radius = .0385 + i * .0040
        rings += [(radius - .0007, .0010 + .0003 * (i % 2)), (radius, .0013)]
    side = rings + [(.0520, .0012), (.0525, .0020), (.0525, .0250), (.0520, .0258)]
    roll = lathe(side + [(r, .0268 - h) for r, h in reversed(rings)], "#e2d3a0 r0.8", sides=36, crease=50)
    core = lathe([(.0333, 0), (.0364, 0), (.0364, .0268), (.0333, .0268), (.0333, 0)], "#8a6a40 r0.8", sides=28, crease=40)
    dots, faces = [], []
    for i in range(6): # The loose end leaves the roll.
        a = .20 + i * .06
        out = .0527 + .0016 * (i / 5) ** 2 * 2
        dots += [(out * math.cos(a), .0014, out * math.sin(a)), (out * math.cos(a), .0254, out * math.sin(a))]
    faces = [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(5)]
    end = mesh_of(dots, faces, "#d8c790 r0.8", crease=80)
    modify(end, "SOLIDIFY", thickness=.0005, offset=1)
    return shade([roll, core, end], reach=.012, strength=.45, rays=16)


def night_light():
    """The plug, upright around its own middle, its pins at the back."""
    ivory = "#e9e2c8 r0.4"
    made = [pressed((.042, .050), [(.002, -.019), (0, -.017), (0, -.001), (.0015, .0045), (.005, .0070), (.010, .0076)], ivory, (0, -.018, 0), r=.009, steps=4)]
    made.append(box((.030, .012, .0170), (0, .004, -.004), ivory, r=.003, steps=2))
    for x in (-.0064, .0064):
        made.append(box((.0015, .0065, .016), (x, -.021, -.026), STEEL.replace("r0.35", "r0.4")))
    made.append(facing([(.0040, .007), (.0040, .0092), (.0030, .0100), (0, .0102)], "#c9bd98 r0.4", (0, -.030, 0), sides=14)) # The dial of its sensor.
    return shade(made, reach=.012, strength=.4, rays=12)


def night_shade():
    """A fluted shell over the bulb."""
    n, dots, faces = 13, [], []
    levels = 7
    for j in range(levels + 1):
        t = j / levels
        for i in range(n * 2 + 1):
            a = math.pi * (i / (n * 2)) - math.pi / 2
            radius = (.0265 - .0065 * t ** 2) * (1 + (.045 if i % 2 else -.02) * (1 - .5 * t))
            high = -.002 + .058 * t
            if j == levels:
                radius *= .55
            dots.append((radius * math.sin(a), high - .004 * (1 - math.cos(a)) * t, -.006 + radius * .95 * math.cos(a)))
    wide = n * 2 + 1
    faces = [(j * wide + i, j * wide + i + 1, (j + 1) * wide + i + 1, (j + 1) * wide + i) for j in range(levels) for i in range(n * 2)]
    top = len(dots)
    faces.append(tuple(range(levels * wide, levels * wide + wide)))
    return [mesh_of(dots, faces, "#ffffff r0.4", crease=70)]


def clipboard():
    """0.30 by 0.25, its clip along the far side."""
    made = [pressed((.300, .250), [(.0008, 0), (0, .0010), (0, .0050), (.0010, .0060)], "#6e4c2c r0.6", (0, 0, 0), LYING, r=.012, steps=4)]
    made.append(pressed((.120, .026), [(0, .0060), (0, .0068), (.0005, .0072)], STEEL, (0, 0, -.112), LYING, r=.003, open_back=True))
    # The jaw, bent from one sheet, and the spring it turns on.
    jaw = [(-.0135, .0072), (-.0125, .0072), (-.0045, .0118), (.0010, .0128), (.0060, .0118), (.0125, .0078), (.0128, .0066), (.0118, .0066), (.0050, .0106), (.0005, .0116), (-.0040, .0106), (-.0120, .0062)]
    dots = [(x, y, -.108 - z) for x in (-.052, .052) for z, y in jaw]
    n = len(jaw)
    made.append(mesh_of(dots, [(j, (j + 1) % n, n + (j + 1) % n, n + j) for j in range(n)] + [tuple(range(n)), tuple(range(n, 2 * n))], STEEL, crease=30))
    made.append(tube([(-.030, .0098, -.111), (.030, .0098, -.111)], .0030, STEEL, sides=8))
    made.append(pressed((.040, .016), [(0, .0118), (0, .0126), (.0005, .0130)], STEEL, (0, 0, -.123), (-78, 0, 0), r=.005, open_back=True))
    for x in (-.044, .044):
        made.append(lathe([(.0030, .0070), (.0028, .0080), (.0015, .0084), (0, .0085)], STEEL, (x, 0, -.103), sides=10))
    return shade(made, reach=.02, strength=.5, rays=16)


def pencil(finish="#c79a28 r0.4"):
    """Lying along z, its point toward -z."""
    made = [lathe([(.0012, -.074), (.0036, -.063), (.0036, .064), (0, .064)], finish, (0, 0, 0), (90, 0, 0), sides=6, crease=20)]
    made.append(lathe([(.0004, -.0775), (.0012, -.0740)], "#2a2a2c r0.4", (0, 0, 0), (90, 0, 0), sides=6))
    made.append(lathe([(.0013, -.0742), (.0033, -.0652)], "#d8b888 r0.4", (0, 0, 0), (90, 0, 0), sides=8))
    made.append(lathe([(.0037, .063), (.0039, .065), (.0035, .067), (.0039, .069), (.0035, .071), (.0038, .073)], "#b8b09a r0.4", (0, 0, 0), (90, 0, 0), sides=10))
    made.append(lathe([(.0035, .073), (.0035, .079), (.0027, .0805), (0, .081)], "#b06a5c r0.4", (0, 0, 0), (90, 0, 0), sides=10))
    return made


def _leaves(x):
    """How high an open book's paper stands, this far from its middle."""
    u = min(1, abs(x) / .2125)
    return .0205 + .0112 * min(1, u / .16) ** .5 * (1 - .52 * u ** 1.6) - .0035 * u


def guest_book():
    made = [pressed((.222, .310), [(.001, 0), (0, .0010), (0, .0050), (.001, .0060)], "#5a2a20 r0.6", (side * .1135, .0005, 0), LYING, r=.005, steps=2) for side in (-1, 1)]
    made.append(box((.012, .0035, .309), (0, .0005, 0), "#4a2019 r0.6", r=.001, steps=1))
    xs = [s * .2125 * t for s in (-1, 1) for t in ((1, .85, .7, .5, .35, .22, .14, .08, .03) if s < 0 else (0, .03, .08, .14, .22, .35, .5, .7, .85, 1))]
    dots, faces, n = [], [], len(xs)
    for z in (-.144, .144): # The block of paper, and its cut edges.
        dots += [(x, _leaves(x) - .0004, z) for x in xs] + [(x, .0065, z) for x in xs]
    for i in range(n - 1):
        faces += [(i, i + 1, 2 * n + i + 1, 2 * n + i), (i, i + 1, n + i + 1, n + i), (2 * n + i, 2 * n + i + 1, 3 * n + i + 1, 3 * n + i)]
    faces += [(0, n, 3 * n, 2 * n), (n - 1, 2 * n - 1, 4 * n - 1, 3 * n - 1)]
    block = mesh_of(dots, faces, "#e6dcc0 r0.95", crease=40)
    tint(block, lambda at, c: c * (.80 if at.y < .012 else 1))
    made.append(block)
    ribbon = [(.004, .0265, -.144), (.006, .022, -.150), (.008, .006, -.158), (.012, .002, -.172), (.015, .0012, -.185)]
    made += [tube(ribbon, .0014, "#7a2a18 r0.95", sides=4, smooth=2)]
    return shade(made, reach=.03, strength=.45, rays=12)


def book_page():
    """The writing goes on this, right across both pages."""
    face = sheet((.42, .28), "#ffffff r0.9", parts=(40, 2))
    bend(face, lambda p: Vector((p.x, _leaves(p.x) + .0002, p.z)))
    tint(face, lambda at, c: Vector((1, .99, .97)) * (1 - .30 * math.exp(-abs(at.x) / .007)))
    layer = face.data.uv_layers.active or face.data.uv_layers.new(name="UVMap")
    for corner in face.data.loops:
        at = face.data.vertices[corner.vertex_index].co
        layer.data[corner.index].uv = (at.x / .42 + .5, at.y / .28 + .5)
    return [face]


def pen():
    navy, gold = "#1c2a48 r0.35", "#a08a50 r0.35 m0.6"
    made = [lathe([(0, -.0755), (.0008, -.0750), (.0024, -.0650), (.0042, -.0560), (.0047, -.0300), (.0048, .0050), (.0048, .0080)], navy, (0, 0, 0), (90, 0, 0), sides=14)]
    made.append(lathe([(.0048, .0070), (.0052, .0075), (.0052, .0105), (.0048, .0110)], gold, (0, 0, 0), (90, 0, 0), sides=14))
    made.append(lathe([(.0049, .0110), (.0049, .0680), (.0038, .0730), (0, .0742)], navy, (0, 0, 0), (90, 0, 0), sides=14))
    made.append(tube([(0, .0040, .069), (0, .0068, .066), (0, .0066, .040), (0, .0052, .034)], .0009, gold, sides=5))
    return made


def samples():
    """The book the wallpapers are bound in. The loose sheet on top is laid there by the script."""
    cloth = "#5b4630 r0.8"
    made = [pressed((.372, .280), [(.001, 0), (0, .001), (0, .0040), (.001, .0050)], cloth, (0, 0, 0), LYING, r=.006, steps=2)]
    dice = __import__("random").Random(5)
    tones = ["#cdb768", "#bda655", "#d6c480", "#c2ab5c", "#d0bd74", "#b8a04e", "#cfba6c", "#c8b264"]
    for i, tone in enumerate(tones): # The rest of the samples, not quite square to each other.
        lay_ = pressed((.345 - .001 * (i % 3), .252), [(0, 0), (0, .0032), (.0003, .0036)], tone + " r0.8", (dice.uniform(-.0015, .0015), .0050 + i * .0042, .001 + dice.uniform(-.0018, .0018)), (-90, dice.uniform(-.5, .5), 0), r=.001, steps=1)
        made.append(lay_)
    made.append(pressed((.350, .030), [(0, 0), (0, .0034), (.0015, .0048)], cloth, (0, .0385, -.120), LYING, r=.003, steps=2)) # Bound along the far side.
    for x in (-.11, .11):
        made.append(lathe([(.0070, 0), (.0070, .0010), (.0055, .0022), (0, .0026)], "#a08a50 r0.35 m0.6", (x, .0432, -.120), sides=16))
        made.append(box((.0100, .0003, .0010), (x, .0457, -.120), "#4a3c1c r0.35 m0.6"))
    strap = [(-.050, .012, -.140), (-.045, .013, -.158), (-.020, .014, -.168), (.020, .014, -.168), (.045, .013, -.158), (.050, .012, -.140)]
    made.append(tube(strap, .0048, cloth, sides=8, smooth=3))
    return shade(made, reach=.02, strength=.45, rays=12)


def sample_card():
    return [pressed((.150, .050), [(0, 0), (.0003, .0008)], "#efe8cf r0.9", (0, 0, 0), LYING, r=.004, steps=3)]


def player():
    """A cassette player of the flat kind, 0.21 by 0.13, with a tape in it."""
    black, chrome = "#2b2a27 r0.45", "#8c8570 r0.35 m0.3"
    made = [pressed((.210, .130), [(.004, 0), (.001, .002), (0, .006), (0, .032), (.0012, .0380), (.0035, .0415), (.007, .0424)], black, (0, 0, 0), LYING, r=.012, steps=4)]
    made.append(pressed((.130, .078), [(0, .0415), (0, .0444), (.0012, .0456), (.0060, .0456), (.0072, .0440), (.0075, .0420)], chrome, (-.035, 0, -.014), LYING, r=.006, open_back=True))
    # The tape: its shell, the paper on it, and the window with two hubs.
    made.append(pressed((.1000, .0600), [(0, .0425), (0, .0452), (.0008, .0460)], "#3a362e r0.45", (-.035, 0, -.0135), LYING, r=.003, open_back=True))
    made.append(pressed((.0900, .0400), [(0, .0458), (.0002, .0464)], "#e2d2a0 r0.6", (-.035, 0, -.0150), LYING, r=.003, open_back=True))
    made.append(pressed((.0640, .0130), [(0, .0462), (.0004, .0467)], "#1a1916 r0.45", (-.035, 0, -.0120), LYING, r=.0055, open_back=True))
    for x in (-.057, -.013):
        made.append(lathe([(.0052, .0466), (.0052, .0470), (.0060, .0470), (.0060, .0465)], "#efe8cf r0.6", (x, 0, -.012), sides=14))
    made.append(box((.0800, .0006, .0008), (-.035, .0462, -.0305), "#a02a18 r0.6"))
    # Keys along the front, one of them red.
    made.append(pressed((.1120, .0210), [(0, .0420), (.0010, .0408)], "#15140f r0.45", (-.036, 0, .0455), LYING, r=.002, steps=1, open_back=True))
    for i in range(4):
        x = -.075 + i * .026
        key = pressed((.0238, .0175), [(0, .0410), (.0002, .0490), (.0014, .0508), (.0040, .0506)], ("#b9b194" if i != 1 else "#a02a18") + " r0.45", (x, 0, .0455), LYING, r=.0022, steps=2, open_back=True)
        made.append(key)
    # The speaker behind its slots, a volume wheel and a jack.
    made.append(pressed((.0480, .0700), [(0, .0422), (.0008, .0432), (.0022, .0432), (.0030, .0424)], black, (.0745, 0, -.018), LYING, r=.005, open_back=True))
    made.append(lathe([(0, -.004), (.0095, -.004), (.0100, -.0034), (.0100, .0034), (.0095, .004), (0, .004)], chrome, (.1000, .0245, .030), (0, 0, 90), sides=24))
    made.append(facing([(.0042, .0650), (.0042, .0656), (.0022, .0656), (.0020, .0630), (0, .0630)], chrome, (.070, .022, 0), sides=12))
    # The handle, folded down along the back.
    grip = [(-.092, .024, -.066), (-.092, .026, -.076), (-.080, .027, -.080), (.080, .027, -.080), (.092, .026, -.076), (.092, .024, -.066)]
    made.append(tube(grip, .0042, black, sides=8, smooth=2))
    slots = [box((.0380, .0005, .0026), (.0745, .0424, -.0455 + i * .0066), "#0c0b0a r0.45") for i in range(9)]
    return shade(made, reach=.015, strength=.5, rays=16) + slots


def wheel():
    made = [box((.0092, .0006, .0014), (0, 0, 0), "#efe8cf r0.6", turn=(0, i * 60, 0)) for i in range(3)]
    made.append(lathe([(0, 0), (.0016, 0), (.0016, .0009), (0, .0010)], "#1a1916 r0.6", sides=8))
    return made


def bucket():
    """A galvanized pail, its handle resting toward the front."""
    zinc = "#97947f r0.4 m0.6"
    slope = lambda h: .105 + .035 * h / .27
    out = [(0, .0045), (.095, .0045), (.0965, 0), (.1040, 0), (.1055, .004)]
    for h in (.055, .20): # Two pressed ribs.
        out += [(slope(h - .007), h - .007), (slope(h) + .0032, h - .002), (slope(h) + .0032, h + .002), (slope(h + .007), h + .007)]
    out += [(slope(.262), .262), (.1435, .2640), (.1462, .2675), (.1462, .2715), (.1435, .2745), (.1405, .2720), (.1385, .262), (.1040, .008), (0, .008)]
    made = [lathe(out, zinc, sides=40, crease=45)]
    seam = [(.1052 + .035 * t, .006 + .255 * t, 0) for t in (0, 1)]
    made.append(tube(seam, .0016, zinc, sides=5))
    made[-1].matrix_world = turned(0, 130, 0) @ made[-1].matrix_world
    bail = [(-.1505, .238, 0), (-.150, .232, .03), (-.128, .2185, .098), (-.075, .2050, .148), (0, .1990, .168), (.075, .2050, .148), (.128, .2185, .098), (.150, .232, .03), (.1505, .238, 0)]
    made.append(tube(bail, .0024, "#6b685a r0.4 m0.6", sides=6, smooth=3))
    made.append(tube([(-.045, .2012, .1605), (0, .1995, .168), (.045, .2012, .1605)], .0078, "#7a5a38 r0.4", sides=10, smooth=3)) # A wooden grip.
    for side in (-1, 1): # Ears, riveted on.
        made.append(pressed((.030, .034), [(0, 0), (.0002, .0014), (.0010, .0022)], zinc, (side * .1395, .238, 0), (0, side * 90, 0), r=.010, steps=3))
        for z in (-.009, .009):
            made.append(lathe([(.0028, 0), (.0022, .0016), (0, .0020)], zinc, (side * .1412, .228, z), (0, 0, -90 * side), sides=8))
    bpy.context.view_layer.update()
    return shade(made, reach=.07, strength=.65, rays=20)


def water():
    return [lathe([(0, .1020), (.1100, .1020), (.1172, .1024), (.1185, .1034)], "#6e6a48 r0.05 m0.3", sides=36)]


if __name__ == "__main__":
    start()
    kept = export("art/models/yellow_desk/desk.glb", {
        "case": case(), "lid": lid(), "measure": measure(), "tape": tape(), "night_light": night_light(), "night_shade": night_shade(), "clipboard": clipboard(), "pencil": pencil(),
        "book": guest_book(), "page": book_page(), "pen": pen(), "samples": samples(), "sample_card": sample_card(), "player": player(), "wheel": wheel(), "bucket": bucket(), "water": water()})
    if "--look" in sys.argv:
        put = {"case": (0, 0, 0), "lid": (0, .09, -.18), "measure": (-.19, .075, .03), "tape": (0, .075, .05), "night_light": (.17, .118, .05), "night_shade": (.17, .118, .05), "clipboard": (-.55, 0, .05), "pencil": (-.40, .006, .05),
               "book": (.62, 0, 0), "page": (.62, .0004, 0), "pen": (.9, .005, 0), "samples": (-.95, 0, 0), "sample_card": (-.90, .046, .08), "player": (.30, 0, .42), "bucket": (-.45, 0, .55), "water": (-.45, 0, .55)}
        for id, at in put.items():
            bpy.data.objects[id].location = game(*at)
        bpy.data.objects["wheel"].location = game(.243, .0468, .408)
        look("out/look_desk.png", (0, 1.2, 1.5), (0, .08, .12), (1400, 900), 38)
        look("out/look_case.png", (.05, .55, .5), (0, .09, 0), (1000, 750), 42)
        look("out/look_player.png", (.32, .3, .68), (.30, .03, .42), (1000, 750), 48)
