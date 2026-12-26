#!/usr/bin/env python3
"""Shapes the hospital's small things into art/models/hospital_things/.

  python3 tools/hospital/things.py [--look FILE.jpg NAME ...]

Things stand on y = 0 and face +Z. The tap's origin is the mouth of its spout, as in game/props/tap.gd.
"""
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "blender"))
from clay import *

COBALT, OXBLOOD, STEEL, BRASS = "#1c3580", "#6a2018", "#b9bcbc r0.2 m0.9", "#b58a3e r0.35 m0.9"
WHITE, BLACK = "#ece9de r0.2", "#1c1a19 r0.35"


def tap():
    """A swan-necked mixer tap with cross handles."""
    def at(x, y, z): return (x, y - .2, z - .16)
    foot = [(0, 0), (.027, 0), (.027, .004), (.021, .012), (.0165, .02), (.0165, .034), (.019, .036), (.019, .042), (.0135, .046), (.0125, .06), (0, .06)]
    things = [lathe(foot, STEEL, at(0, 0, 0), sides=20)]
    neck = [(0, .05, 0), (0, .16, 0)] + [(0, .205 + .075 * math.sin(a), .08 - .08 * math.cos(a)) for a in [math.pi * i / 9 for i in range(1, 10)]]
    things.append(tube([at(*p) for p in neck], .0115, STEEL, sides=12, smooth=0))
    things.append(lathe([(.0135, 0), (.0145, .002), (.0145, .014), (.0118, .017)], STEEL, at(0, .194, .16), sides=16))
    # The bridge between the valves
    things.append(tube([at(-.1, .04, 0), at(.1, .04, 0)], .0085, STEEL, sides=10))
    for s, color in ((-1, "#b03022 r0.2"), (1, "#24489c r0.2")):
        things.append(lathe([(0, 0), (.022, 0), (.022, .004), (.016, .011), (.0135, .018), (.0135, .05), (.0155, .052), (.0155, .058), (.009, .063), (.0065, .066), (.0065, .076), (0, .076)], STEEL, at(s * .1, 0, 0), sides=16))
        for a in range(4):
            turn = math.radians(90 * a + 45 + 12 * s)
            out = (math.cos(turn), math.sin(turn))
            things.append(lathe([(0, 0), (.0042, 0), (.0042, .016), (.0062, .02), (.0068, .025), (.005, .03), (0, .031)], STEEL, at(s * .1 + out[0] * .004, .0745, out[1] * .004), (90 * out[1], 0, -90 * out[0]) if abs(out[0]) < .01 else (0, -math.degrees(turn), -90), 8))
        things.append(lathe([(0, 0), (.0105, 0), (.0105, .009), (0, .009)], STEEL, at(s * .1, .069, 0), sides=14))
        things.append(lathe([(0, 0), (.0085, 0), (.007, .003), (0, .004)], WHITE, at(s * .1, .078, 0), sides=14))
        things.append(lathe([(0, 0), (.003, 0), (0, .0008)], color, at(s * .1, .0816, 0), sides=8))
    return things


def typewriter(wide, front, back, top, keys, paint_, strike, places, deep=.031):
    """The case of an office typewriter, open where the keys and the carriage of the script are.
    `keys` are the places (z, y) of the first and last row. `strike` is where the type hits, (z, y), and `places(row)` says where the keys of a row are across."""
    (z0, y0), (z1, y1) = keys
    outline = [(back, .014), (front, .014), (front + .004, .03), (front - .004, y1 - .026), (z1 + deep + .004, y1 - .022), (z0 - .004, y0 + .004), (z0 - .03, top), (strike[0] - .045, top), (back + .004, top - .012)]
    case = cut_out([(-z, y) for z, y in outline][::-1], wide, paint_, r=.009, turn=(0, 90, 0))
    case.data.transform(case.matrix_world)
    case.matrix_world = Matrix.Identity(4)
    well = [(z1 + deep, .034), (z1 + deep, y1 + .06), (z0 - .02, y0 + .08), (z0 - .022, .05)]
    holes = [cut_out([(-z, y) for z, y in well], wide - .044, paint_, turn=(0, 90, 0))]
    # A round mouth for the type bars, and a trough for the roller
    holes.append(lathe([(0, 0), (.062, 0), (.066, .08), (0, .08)], paint_, (0, top - .035, strike[0] + .002), sides=28))
    holes.append(box((wide - .02, .05, .055), (0, top - .018, strike[0] - .022), paint_))
    for hole in holes:
        modify(case, "BOOLEAN", operation="DIFFERENCE", object=hole, solver="EXACT")
        bpy.data.objects.remove(hole)
    tidy(case)
    sharpen(case, 32)
    paint(case, paint_)
    things = [case]
    dark = "#15130f r0.75"
    things.append(cut_out([(-z, y) for z, y in [(z1 + deep - .001, .0345), (z0 - .021, .0505), (z0 - .021, .049), (z1 + deep - .001, .033)]], wide - .046, dark, turn=(0, 90, 0)))
    # A lever under every key
    for row in range(4):
        z, y = z0 + (z1 - z0) * row / 3, y0 + (y1 - y0) * row / 3
        for x in places(row):
            things.append(tube([(x, .04, z - .03), (x, y - .016, z - .004), (x, y - .002, z)], .0018, STEEL, sides=3, caps=False))
    # The basket: type bars in a fan
    count = 26
    for i in range(count):
        a = math.radians(-74 + 148 * i / (count - 1))
        rim, low = (.058 * math.sin(a), top - .012, strike[0] + .002 + .05 * math.cos(a) + .006), (.02 * math.sin(a), top - .032, strike[0] + .012)
        things.append(tube([low, rim], .0011, STEEL, sides=4, caps=False))
    things.append(tube([(.0635 * math.sin(math.radians(a)), top + .001, strike[0] + .002 + .0635 * math.cos(math.radians(a))) for a in range(-90, 91, 12)], .0028, STEEL, sides=6))
    # Ribbon spools under round lids
    for s in (-1, 1):
        things.append(lathe([(0, 0), (.033, 0), (.034, .003), (.032, .008), (.012, .01), (0, .01)], paint_, (s * min(.105, wide * .33), top - .001, strike[0] + .03), sides=24))
        things.append(lathe([(0, 0), (.006, 0), (.006, .004), (0, .005)], STEEL, (s * min(.105, wide * .33), top + .009, strike[0] + .03), sides=10))
        # Side levers and rubber feet
        things.append(lathe([(0, 0), (.007, 0), (.007, .01), (0, .012)], BLACK, (s * (wide / 2 - .001), (top + y0) * .42, z0 - .02), (0, 0, -90 * s), 10))
        for z in (front - .03, back + .03):
            things.append(lathe([(0, 0), (.015, 0), (.013, .016), (0, .016)], "#1c1a19 r0.75", (s * (wide / 2 - .03), 0, z), sides=12))
    things.append(box((wide - .03, .004, .004), (0, y1 - .029, front + .0005), STEEL, .0015))
    # Shift and tabulator keys at the ends of the rows
    for s in (-1, 1):
        for k in (0, 1):
            t = .3 + k * .62
            things.append(box((.017, .005, .013), (s * (wide / 2 - .032), y0 + (y1 - y0) * t - .004, z0 + (z1 - z0) * t), "#3a3c40 r0.35", .002))
    shade(things, .06, .55)
    return things


def yarn(color, seed):
    """A ball of wool, 0.1 across, wound over and over."""
    dice = random.Random(seed)
    core = lathe([(0, .0012)] + [(.0488 * math.sin(a), .05 - .0488 * math.cos(a)) for a in [math.pi * i / 9 for i in range(1, 9)]] + [(0, .0988)], f"#{color} r0.95", sides=14)
    tint(core, lambda at, old: Vector(old) * .45)
    things = [core]
    for bundle in range(5):
        way = Vector([dice.gauss(0, 1) for _ in range(3)]).normalized()
        side = way.orthogonal().normalized()
        up = way.cross(side)
        for strand in range(5):
            off = (strand - 2) * .0098 + dice.uniform(-.001, .001)
            r = math.sqrt(max(.0485 ** 2 - off ** 2, 0)) + .0008 * bundle * .4
            # Loops cross at a slant, so none lies quite level with the next.
            spots = []
            for i in range(10):
                a = math.tau * i / 9
                p = side * math.cos(a) * r + up * math.sin(a) * r + way * (off + .003 * math.sin(a * 2 + bundle))
                spots.append((p.x, p.y + .05, p.z))
            line = tube(spots, .0042, f"#{color} r0.95", sides=3, smooth=0, caps=False)
            light = dice.uniform(.8, 1.08)
            tint(line, lambda at, old: Vector(old) * light)
            things.append(line)
    # Only what can be seen
    whole = join(things)
    end = tube([(.03, .012, .036), (.045, .004, .05), (.075, .003, .045), (.085, .003, .02), (.07, .003, .0)], .0026, f"#{color} r0.95", sides=5, smooth=3)
    shade([whole], .012, .55)
    return [whole, end]


def basket(bottom=.13, top=.18, high=.17, color="9a6c38"):
    """A round willow basket, woven, with a plaited rim."""
    dice = random.Random(3)
    stakes, rows = 22, 10
    at = lambda h: bottom + (top - bottom) * (h / high) ** .75
    things = [lathe([(0, 0), (bottom, 0), (bottom, .008), (0, .01)], f"#7a5228 r0.75", sides=stakes)]
    for i in range(stakes):
        a = math.tau * i / stakes
        things.append(tube([(at(h) * math.sin(a), h, at(h) * math.cos(a)) for h in (.003, high * .3, high * .65, high)], .0034, "#7a5228 r0.75", sides=3, caps=False))
    for row in range(rows):
        h = .012 + (high - .02) * row / (rows - 1)
        spots = []
        for i in range(stakes * 2 + 1):
            a = math.tau * i / (stakes * 2)
            weave = .0052 * math.cos(math.pi * (i / 2 + row)) if i % 2 == 0 else 0
            r = at(h) + weave
            spots.append((r * math.sin(a), h, r * math.cos(a)))
        band = tube(spots, .0072, f"#{color} r0.75", sides=4, caps=False)
        tone_ = dice.uniform(.82, 1.12)
        tint(band, lambda p, old: Vector(old) * tone_ * (.92 + .16 * noise.noise(p * 60)))
        things.append(band)
    for k in range(2): # The rim, two rods twisted
        spots = [((top + .004 * math.cos(i * .9 + k * math.pi)) * math.sin(math.tau * i / 48), high + .003 + .004 * math.sin(i * .9 + k * math.pi), (top + .004 * math.cos(i * .9 + k * math.pi)) * math.cos(math.tau * i / 48)) for i in range(49)]
        things.append(tube(spots, .0065, "#8a5e30 r0.75", sides=5, caps=False))
    shade(things, .05, .5)
    return things


def pig():
    """Dr. Pym without his head: 0.2 long, on his feet, facing +Z."""
    t = Toy((-.85, -.05, -1.25), (.85, 1.25, 1.0), .028)
    c = t.clay
    c.egg((0, .5, .25), (.52, .46, .55), .1)
    c.egg((0, .54, -.38), (.6, .52, .66), .15)
    for s in (-1, 1):
        c.egg((.42 * s, .3, -.55), (.22, .27, .34), .1)
        c.chain([[.3 * s, .25, .5, .1], [.31 * s, .07, .58, .07], [.31 * s, .05, .72, .055]], .04, .8, (0, 1, 0))
        c.chain([[.42 * s, .12, -.45, .09], [.45 * s, .055, -.3, .07], [.46 * s, .05, -.14, .05]], .04, .8, (0, 1, 0))
    fur(t, 1.0)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    t.mark(lambda x, y, z: z - .02 + .1 * np.sin(x * 7 + 1) + .06 * np.sin(y * 13), "eadcc0", .05)
    t.mark(lambda x, y, z: -.62 - z + .08 * np.sin(x * 9) + .05 * np.sin(y * 11 + 2) + .25 * (x - .1), "2a1e18", .05)
    t.mark(lambda x, y, z: .11 - y, "d89a88", .03)
    t.skin("9c5228", 1500, .95)
    return t.out


def fur(t, size, toward=(0, -.35, -1)):
    """Raises tufts that lie the way the fur grows."""
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    a = np.sin((x * 21 + np.sin(z * 9) * 1.2) / size) * np.sin((z * 9 + y * 7 + np.sin(x * 14) * 1.3) / size)
    b = np.sin((y * 23 + np.sin(z * 8 + 1) * 1.4) / size) * np.sin((z * 10 - x * 6 + np.sin(y * 12) * 1.2) / size)
    t.clay.field += (.022 * size * a + .018 * size * b).astype(np.float32)


def pig_head():
    """Its origin is where it joins the body, at 0.056 up and 0.066 forward."""
    t = Toy((-.6, -.5, -.45), (.6, .75, .95), .024)
    c = t.clay
    c.egg((0, .08, .02), (.41, .38, .42), .1)
    c.egg((0, .06, .38), (.29, .29, .4), .16)
    c.egg((0, -.04, .6), (.2, .19, .19), .1)
    for s in (-1, 1):
        c.egg((.2 * s, -.06, .45), (.17, .17, .24), .1)
        c.egg((.29 * s, .17, .38), (.09, .09, .1), .04, carve=True)
    fur(t, .8)
    t.clay.chain([[0, .4, .3, .08], [.03, .47, .16, .08], [.07, .5, -.02, .04]], .09)
    t.clay.chain([[-.03, .4, .28, .08], [-.09, .46, .12, .07], [-.17, .46, -.02, .035]], .09)
    blaze = lambda x, y, z: .085 + .1 * np.clip(z - .3, 0, 1) + .03 * np.sin(z * 15) - np.abs(x)
    t.mark(blaze, "eadcc0", .04)
    t.mark(lambda x, y, z: .19 - np.sqrt(x ** 2 + (y + .06) ** 2) * .9 + .3 * (z - .62), "eadcc0", .05)
    t.mark(lambda x, y, z: .085 - np.sqrt((x / 1.2) ** 2 + (y - .03) ** 2 + (z - .8) ** 2), "c8877a", .02)
    t.skin("9c5228", 1000, .95)
    for s in (-1, 1):
        t.eye((.315 * s, .17, .4), .085, "0e0908", out=.05, rough=.2, sides=10)
        t.thread([(.02 * s, -.04, .8), (.07 * s, -.09, .76), (.12 * s, -.09, .68)], .012, "6a3a30")
        t.eye((.035 * s, .05, .82), .018, "5a2c26", out=-.4, rough=.5, sides=6)
    return t.out


def pig_ear(color):
    """A crumpled petal with its foot at the origin, facing +Z."""
    t = Toy((-.3, -.08, -.2), (.3, .42, .25), .018)
    x, y, z = t.p[..., 0], t.p[..., 1], t.p[..., 2]
    half = np.interp(y, [-.05, .03, .15, .26, .33, .35], [.04, .12, .175, .15, .07, 0])
    cup = .5 * x ** 2 + .05 * np.sin(y * 14)
    t.clay.field = np.maximum(np.abs(z - cup) - .028, (np.abs(x) - half) * .8).astype(np.float32)
    t.mark(lambda x, y, z: np.minimum(z - .5 * x ** 2 - .05 * np.sin(y * 14) - .01, .12 - np.sqrt(x ** 2 + ((y - .15) * .8) ** 2)), "d8978a", .015)
    t.skin(color, 220, .95)
    return t.out


def lettuce(green="7ea63e", rib="dbe3b0", frill_=1.0):
    """One leaf, 0.09 long from the origin toward +Z, frilled."""
    m = toys.Mesh()
    rows = []
    for i in range(11):
        u = i / 10
        half = (.05 + .36 * math.sin(min(1, u * 1.12) * math.pi * .86) ** .8) * (1 - .45 * u ** 6)
        row = []
        for j in range(9):
            v = j / 4 - 1
            frill = .075 * frill_ * abs(v) ** 2.5 * math.sin(u * 23 + v * 4)
            row.append((v * half + .02 * math.sin(u * 17) * abs(v), .1 + .13 * math.sin(u * math.pi) + .07 * v * v + frill, u * .92 * (1 + .04 * math.cos(v * 9))))
        rows.append(row)
    for flip in (False, True):
        m.grid(rows, tone(green), .5, flip=flip)
    p, c = m.p, m.c
    for spots, colors in zip(p, c):
        pale = np.clip(1 - np.abs(spots[:, 0]) / .055, 0, 1)[:, None] * np.clip(1.2 - spots[:, 2:3], 0, 1)
        colors[:, :3] = colors[:, :3] * (1 - pale) + tone(rib) * pale
        colors[:, :3] *= (.82 + .3 * np.clip(np.hypot(spots[:, 0], spots[:, 2] - .4), 0, 1))[:, None]
    return m


def petal_ring(m, at, basis, count, inner, outer, width, lift, color, twist=0.0, cup=0.0, rough=.75):
    for i in range(count):
        a = math.tau * i / count + twist
        rows = []
        for k, u in enumerate((0, .55, 1)):
            r = inner + (outer - inner) * u
            half = width * (.35, 1, .5 if rough > .5 else 1.1)[k] / 2
            mid = np.array([math.sin(a) * r, lift * u + cup * u * u, math.cos(a) * r])
            along = np.array([math.cos(a), 0, -math.sin(a)])
            inward = np.array([-math.sin(a), 0, -math.cos(a)]) * (.05 if k == 2 and rough == .5 else 0)
            rows.append([at + basis @ (mid - along * half), at + basis @ (mid + inward + (0, -.012 * (k > 0), 0)), at + basis @ (mid + along * half)])
        for flip in (False, True):
            m.grid(rows, tone(color), rough, flip=flip)


def posy():
    """Flowers for the ward's vase, standing on the ends of their stems, 0.34 tall."""
    dice = random.Random(8)
    m = toys.Mesh()
    kinds = ["daisy", "carnation", "corn", "daisy", "carnation", "daisy", "corn", "carnation", "daisy", "corn", "carnation"]
    for i, kind in enumerate(kinds):
        a = i * 2.4
        out = .25 + 1.05 * math.sqrt(i / len(kinds))
        high = 3.35 - .75 * (i / len(kinds)) + dice.uniform(-.18, .18)
        head = np.array([math.sin(a) * out, high, math.cos(a) * out])
        up = np.array([math.sin(a) * .5 * out, 1, math.cos(a) * .5 * out + .15])
        up /= np.linalg.norm(up)
        side = np.cross(up, [0, 0, 1.]); side /= np.linalg.norm(side)
        basis = np.stack([side, up, np.cross(side, up)], 1)
        m.tube(curve([(-head[0] * .12, 0, -head[2] * .12), (head[0] * .12, high * .5, head[2] * .12), tuple(head - up * .05)], 5), [.03, .026], tone("47703a"), .75, 5)
        if kind == "daisy":
            petal_ring(m, head, basis, 13, .1, .37, .1, .02, "f2eee0", cup=-.05)
            m.ball(head + up * .03, .12, tone("dca32c"), .95, 8, (1, .55, 1))
        elif kind == "corn":
            petal_ring(m, head, basis, 9, .04, .3, .13, .12, "2c50b8", cup=.05)
            petal_ring(m, head + up * .05, basis, 6, .02, .15, .08, .14, "1e3890", .3)
        else:
            tones = ("e9a9a4", "f0bdb6", "f4cdc6")
            for ring, (count, r, lift) in enumerate(((8, .28, .03), (7, .22, .13), (5, .14, .2))):
                petal_ring(m, head + up * .03 * ring, basis, count, .02, r, .24 - .04 * ring, lift, tones[ring], ring * .5 + i, .05, .5)
            m.ball(head - up * .06, .1, tone("5a7f48"), .75, 7, (1, 1.2, 1))
        # A leaf on every stem
        low = high * dice.uniform(.45, .62)
        b = a + dice.uniform(-1, 1)
        root = np.array([head[0] * .15, low, head[2] * .15])
        way = np.array([math.sin(b), 0, math.cos(b)])
        across = np.array([math.cos(b), 0, -math.sin(b)])
        rows = [[root + way * u * .62 + (0, .3 * u - .32 * u * u, 0) + across * h * w for w in (-1, 0, 1)] for u, h in ((0, .015), (.3, .075), (.65, .07), (1, .008))]
        for row in rows:
            row[1] = row[1] - np.array([0, .02, 0])
        for flip in (False, True):
            m.grid(rows, tone("4f7c40"), .75, flip=flip)
    return m


def fern():
    """A potted fern's fronds, spreading from the origin, 0.42 across."""
    m = toys.Mesh()
    for i in range(15):
        a = i * 2.4
        inner = i / 15
        reach, high = 1.15 + .95 * inner, 1.75 - 1.1 * inner
        way, across = np.array([math.sin(a), 0, math.cos(a)]), np.array([math.cos(a), 0, -math.sin(a)])
        spine = [way * (.08 + reach * u) + np.array([0, high * math.sin(min(1, u * 1.25) * math.pi * .62) - .5 * inner * u ** 3, 0]) for u in np.linspace(0, 1, 9)]
        m.tube(spine, [.022, .008], tone("5a7a34"), .75, 4)
        for k in range(1, 9):
            u = k / 8
            long = .3 * math.sin(min(1, .22 + u * .86) * math.pi) + .04
            ahead = spine[k] - spine[k - 1]
            for s in (-1, 1):
                foot = spine[k] - ahead * .3
                tip = foot + across * s * long + ahead * .55 - (0, .06, 0)
                mid = (foot + tip) / 2 + (0, .035, 0)
                wide = ahead * .3
                shade_ = .8 + .3 * u
                color = tone("4f8038") * shade_
                m.grid([[foot, foot + ahead * .1], [mid - wide * .7, mid + wide], [tip, tip + ahead * .02]], color, .75)
                m.grid([[foot, foot + ahead * .1], [mid - wide * .7, mid + wide], [tip, tip + ahead * .02]], color * .85, .75, flip=True)
    return m


MAKE = {
    "tap": tap,
    "typewriter": lambda: typewriter(.36, .19, -.14, .118, ((.075, .119), (.147, .083)), COBALT + " r0.35", (-.035, .155), lambda row: [(i - 5) * .0225 + row * .006 for i in range(11 - row % 2)]),
    "typewriter_tape": lambda: typewriter(.5, .222, -.2, .165, ((.068, .127), (.179, .094)), COBALT + " r0.35", (-.03, .2), lambda row: [-.19 + i * .036 + row * .006 for i in range(11)]),
    "yarn_blue": lambda: yarn("23408f", 1), "yarn_red": lambda: yarn("8a2a20", 2), "yarn_gold": lambda: yarn("c8973a", 3), "yarn_cream": lambda: yarn("e2d9c2", 4),
    "basket": basket,
    "pig": lambda: soft(pig()), "pig_head": lambda: soft(pig_head()), "pig_ear_dark": lambda: soft(pig_ear("2a1e18")), "pig_ear_red": lambda: soft(pig_ear("9c5228")),
    "lettuce": lambda: soft(lettuce()), "spinach": lambda: soft(lettuce("2f5a22", "6f9448", .4)),
    "posy": lambda: soft(posy(), most=2300), "fern": lambda: soft(fern()),
}


if __name__ == "__main__":
    start()
    words = sys.argv[1:]
    looks = words.index("--look") if "--look" in words else -1
    chosen = words[looks + 2:] if looks >= 0 else []
    nodes = {name: make() for name, make in MAKE.items() if not chosen or any(c in name for c in chosen)}
    if looks >= 0:
        sheet_of(nodes, words[looks + 1], 5, 400)
    else:
        pack("art/models/tap", {"tap": nodes.pop("tap")}, "A mixer tap with cross handles", "tools/hospital/things.py")
        pack("art/models/hospital_things", nodes, "The hospital's typewriters, wool, flowers and guinea pig", "tools/hospital/things.py")
