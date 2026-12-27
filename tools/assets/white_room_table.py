#!/usr/bin/env python3
"""Shapes what is on the white room's tables, and the soft parts of its bed.

    python3 tools/assets/white_room_table.py            # writes art/models/white_room_table/
    python3 tools/assets/white_room_table.py --look     # draws them to out/look/white_room_table.jpg

Food and cutlery are at their real size. The second try shows some of them two and a half times as large, so they are
cut finely enough for that. Scripts take them with MadeModel, and tools/floors/made_things.py puts them among boxes.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent / "blender"), str(HERE.parent / "suburb/models")]
ASKED = sys.argv[1:]
from clay import *  # noqa: F403
import bmesh  # After Blender's own module.
import parts
from parts import loft, molding, oval

SILVER, GOLD = "#d2d4d3 r0.2 m0.9", "#b8995a r0.35 m0.9"
QUILT, LINEN = "#6f8f78", "#eef0ec"
FOLDER = "art/models/white_room_table"


def grain(p, size, seed=0):
    return .5 + .5 * noise.noise(Vector(p) / size + Vector((seed * 7.7, seed * 1.3, seed * 4.1)))


def mix(a, b, t):
    a, b = (Vector(kit._linear(c)) if isinstance(c, str) else c for c in (a, b))
    return a.lerp(b, min(1, max(0, t)))


def field(columns, rows, how, finish, close=False, flip=False, folds=0):
    """A surface from how(u, v), both from 0 to 1. `close` joins its sides. With `folds`, its triangles meet along
    diamonds that many squares wide, so that quilting has clean seams."""
    n = columns if close else columns + 1
    dots = [game(*how(i / columns, j / rows)) for j in range(rows + 1) for i in range(n)]
    faces = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(rows) for i in range(columns)]
    if folds:
        faces = [t for f in faces for i, j in [(f[0] % n, f[0] // n)] for t in ((f[:3], (f[0], *f[2:])) if (i - j) % folds == 0 or ((i + j + 1) % folds and (i + j) % 2) else (f[1:], (f[3], f[0], f[1])))]
    mesh = bpy.data.meshes.new("field")
    mesh.from_pydata(dots, [], [f[::-1] for f in faces] if flip else faces)
    return kit._add("field", mesh, finish)


# --- A pear, whole and with one to five bites taken from its +X side

BITES = [((.36, .3, .06), .19), ((.33, .52, -.1), .17), ((.35, .24, -.22), .17), ((.22, .4, .02), .2), ((.2, .66, .06), .15)]


def pear(bites, most=3000):
    t = Toy((-.55, -.05, -.55), (.55, 1.05, .55), .0125 if bites else .016)
    c = t.clay
    # Fuller on one side, with a neck that leans.
    c.chain([[.0, .33, .0, .335], [.012, .42, .006, .33], [.018, .6, .0, .225], [.004, .76, -.012, .165], [-.012, .86, -.02, .125]], .06)
    c.egg((-.03, .29, .03), (.37, .28, .36), .08)
    x, y, z = (t.p[..., i] for i in range(3))
    r = np.hypot(x, z)
    c.field += (.05 * np.exp(-(r / .07) ** 2) * (y < .3) + .03 * np.exp(-(np.hypot(x + .012, z + .02) / .04) ** 2) * (y > .7)).astype(np.float32)
    a = np.arctan2(z, x)
    c.field += (.006 * np.cos(5 * a + .6) * np.clip(1 - y / .5, 0, 1) + .005 * np.sin(3 * a + y * 5)).astype(np.float32)
    dents = []
    for at, size in BITES[:bites]:
        at = np.array(at)
        out = np.array([1, 0, at[2] * 1.1])
        side = np.cross(out / np.linalg.norm(out), [0, 1, 0])
        for k in range(-3, 4):  # The mark of each tooth.
            for up in (-1, 1):
                q = at + side * k * size * .24 + np.array([0, up * size * (.52 - .035 * k * k), 0]) + out * size * .3
                c.ball(tuple(q), size * .34, .012, carve=True)
                dents.append((q, size * .34))
        c.egg(tuple(at + out * size * .3), (size * .62, size * .62, size * .95), .02, carve=True)
        dents.append((at + out * size * .3, size * .72))
    t.skin("ffffff", 5200 if bites else most, .5)
    skin = soft(t.out, dark=.55, most=5200 if bites else most)

    def peel(p, old):
        shade_ = old.x ** .7
        q = np.array(p) * 10
        for at, size in dents:
            if np.linalg.norm((q - at) * (1, 1, .8)) < size * 1.09:
                deep = min(1, max(0, (.3 - math.hypot(q[0], q[2])) / .2))
                flesh = mix("#f4ecca", "#e6d49a", .7 * grain(p, .0035) * deep + .25 * grain(p, .0011))
                return flesh * (.72 + .28 * shade_)
        up = p.y / .09
        base = mix("#b9bb58", "#8f9f41", 1.3 * grain(p, .024, 1) - .25)
        base = base.lerp(Vector(kit._linear("#d0b953")), .5 * max(0, grain(p, .034, 5) - .4) * 2)
        blush = max(0, .5 + .7 * math.sin(math.atan2(p.z, p.x) * 1 + 2.4) - .35) * min(1, max(0, 1.1 - abs(up - .38) * 1.6))
        base = base.lerp(Vector(kit._linear("#b3673c")), min(.6, blush * (.5 + .6 * grain(p, .008, 2))))
        base = base.lerp(Vector(kit._linear("#7a6a35")), .55 * max(0, 1 - math.hypot(p.x, p.z) / .009) * (up > .8 or up < .2))
        if grain(p, .0013, 3) > .76:  # Freckles.
            base = base.lerp(Vector(kit._linear("#7d6c33")), .55)
        return base * shade_
    for one in skin:
        tint(one, peel)
    stem = tube([(-.0012, .0925, -.002), (-.0008, .0985, -.0022), (.0012, .105, -.001), (.0048, .111, .001)], .00135, "#5a4128 r0.75", sides=8 if most > 999 else 4, smooth=3 if most > 999 else 0)
    for dot in stem.data.vertices:
        dot.co += dot.normal * .0005 * max(0, (dot.co.z - .106) / .005)
    return skin + [tint(stem, lambda p, c: c * (.6 + .7 * grain(p, .0014)))]


# --- Silver

def lying(rows, finish=SILVER, n=20, crease=75):
    """A handle or a blade along z, from rows of (z, half width, thickness, middle's height)."""
    rings_ = [[(math.cos(q) * w, y + math.sin(q) * h / 2 * (1 + .25 * math.cos(q * 2)), z) for q in (math.tau * i / n for i in range(n))] for z, w, h, y in rows]
    return loft(rings_, finish, low=True, high=True, crease=crease)


def eased(rows, steps=5):
    from bpy import context  # noqa: F401
    out = []
    for i in range(len(rows) - 1):
        a, b, c, d = rows[max(i - 1, 0)], rows[i], rows[i + 1], rows[min(i + 2, len(rows) - 1)]
        for k in range(steps):
            t = k / steps
            out.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3) for p, q, r, s in zip(a, b, c, d)))
    return out + [rows[-1]]


HANDLE = [(-.112, .0045, .0012, .0032), (-.108, .0088, .0022, .0034), (-.098, .0104, .0026, .0042), (-.085, .0092, .0028, .0058), (-.06, .0058, .003, .0086), (-.03, .0035, .0032, .0108), (-.005, .0029, .0034, .0108)]


def engraved(p):
    """A line and a small leaf cut into the end of a handle."""
    end = (p.z + .098) / .02
    line = abs(math.hypot(p.x / .0072, end * .8) - 1) < .1 and p.z < -.082
    leaf = abs(abs(p.x) - .0032 * math.sin(max(0, min(1, (p.z + .108) / .022)) * math.pi)) < .0005 and -.108 < p.z < -.086
    return line or leaf


def silver(things):
    def worn(p, c):
        k = c * (.93 + .1 * grain(p, .012))
        return k * .5 if engraved(p) else k
    return shade([tint(one, worn) for one in things], .012, .5)


def spoon():
    """.19 long, its bowl toward +Z."""
    handle = lying(eased([*HANDLE, (.018, .0036, .0034, .0075), (.03, .0055, .003, .0054)]), n=18)
    # The bowl: a shell, deepest behind its middle.
    n, m, top, low = 36, 12, [], []
    dots, faces = [], []
    z0, long = .0545, .032
    def rim(a):
        c, s = math.cos(a), math.sin(a)
        return s * .0212 * (1 - .13 * c), z0 + c * long * (1 if c > 0 else .98)
    for face in (0, 1):
        for j in range(m + 1):
            q = j / m
            for i in range(n):
                x, z = rim(math.tau * i / n)
                x, z = x * q, z0 - .002 + (z - z0 + .002) * q
                y = .0078 - .0072 * (1 - q ** 2.3) + (.0011 if face else 0) * (1 - q ** 9)
                dots.append(game(x, y + .0008 * (1 - ((z - z0) / long) ** 2) * q ** 4, z))
        first = face * (m + 1) * n
        for j in range(m):
            for i in range(n):
                f = (first + j * n + i, first + j * n + (i + 1) % n, first + (j + 1) * n + (i + 1) % n, first + (j + 1) * n + i)
                faces.append(f if face else f[::-1])
    edge = [(m * n + i, m * n + (i + 1) % n, (m + 1) * n + m * n + (i + 1) % n, (m + 1) * n + m * n + i) for i in range(n)]
    mesh = bpy.data.meshes.new("bowl")
    mesh.from_pydata(dots, [], faces + edge)
    bowl = kit._add("bowl", mesh, SILVER)
    tidy(bowl)
    grid = bmesh.new()
    grid.from_mesh(bowl.data)
    bmesh.ops.recalc_face_normals(grid, faces=grid.faces[:])
    grid.to_mesh(bowl.data)
    grid.free()
    return silver([handle, sharpen(bowl, 70)])


def fork():
    handle = lying(eased([*HANDLE, (.014, .0036, .003, .0076), (.028, .0088, .0022, .0044), (.042, .0122, .002, .003), (.05, .0123, .002, .0032)]), n=18)
    made = [handle]
    for i in range(4):
        x = -.0098 + .0098 * 2 / 3 * i
        made.append(lying(eased([(.047, .0023, .002, .0032), (.066, .0021, .0019, .0046), (.082, .0017, .0016, .0072), (.092, .0006, .0008, .0098)], 3), n=8))
        made[-1].matrix_world = Matrix.Translation(game(x, 0, 0))
    bpy.context.view_layer.update()
    return silver(made)


def knife():
    grip = lying(eased([(-.112, .005, .003, .0045), (-.108, .009, .0058, .0045), (-.095, .0092, .007, .0045), (-.05, .0072, .0066, .0045), (-.012, .0066, .0066, .0045), (-.006, .0084, .0072, .0045), (-.001, .0084, .0072, .0045), (.004, .006, .0044, .0045)], 3), n=18)
    rows = []
    for z, a, b, h in ((.003, -.006, .006, .003), (.02, -.0082, .0062, .0022), (.07, -.0104, .0064, .002), (.1, -.0098, .0062, .0018), (.112, -.006, .0056, .0015), (.118, .0006, .004, .001)):
        rows.append([(a, .0045, z), ((a + b) / 2, .0045 + h * .4, z), (b, .0045 + h / 2, z), (b, .0045 - h / 2, z), ((a + b) / 2, .0045 - h * .4, z)])
    return silver([grip, loft(rows, "#d9dbdb r0.2 m0.9", low=True, high=True, crease=28)])


# --- Dinner

def beef():
    """A slice of roast beef, .095 by .06, lying flat: pink in the middle and dark at its edge."""
    def how(face):
        def spot(u, v):
            a, q = math.tau * u, v ** .8
            r = 1 + .08 * math.sin(2 * a + .6) + .05 * math.sin(3 * a + 2) + .03 * math.sin(7 * a)
            x, z = math.cos(a) * .046 * r * q, math.sin(a) * .029 * r * q
            y = .0095 * (1 - max(0, (q - .86) / .14) ** 2 * .5) if face else .0095 * .5 * max(0, (q - .86) / .14) ** 2
            return x, y + .003 * math.sin(x * 60 + 1) + .0009 * noise.noise(Vector((x, 0, z)) / .006), z
        return spot
    made = [field(28, 8, how(1), "#ffffff r0.35", close=True), field(28, 3, how(0), "#ffffff r0.35", close=True, flip=True)]
    def meat(p, c):
        a = math.atan2(p.z / .029, p.x / .046)
        r = 1 + .08 * math.sin(2 * a + .6) + .05 * math.sin(3 * a + 2) + .03 * math.sin(7 * a)
        q = math.hypot(p.x / .046, p.z / .029) / r
        inside = mix("#b9655c", "#96433d", 1.2 * grain((p.x * .5, 0, p.z * 2.2), .006, 1) - .1)
        inside = inside.lerp(Vector(kit._linear("#d9a493")), .8 * max(0, grain((p.x * .4, 0, p.z * 2), .0045, 4) - .66) * 3)
        return inside.lerp(mix("#7c4a30", "#4a2513", grain(p, .004, 2)), min(1, max(0, (q - .74) * 5)))
    fat = tube([(math.cos(a) * .0455 * (1 + .08 * math.sin(2 * a + .6) + .05 * math.sin(3 * a + 2)), .0052 + .003 * math.sin(math.cos(a) * 2.7 + 1), math.sin(a) * .0288 * (1 + .08 * math.sin(2 * a + .6) + .05 * math.sin(3 * a + 2))) for a in (.4 + 2.2 * i / 14 for i in range(15))], .0034, "#e2c496 r0.35", sides=7)
    return shade([*(tint(one, meat) for one in made), fat], .01, .3)


def gravy():
    def spot(u, v):
        a = math.tau * u
        r = 1 + .14 * math.sin(2 * a + 1) + .1 * math.sin(3 * a) + .05 * math.sin(7 * a)
        return math.cos(a) * .078 * r * v, .0022 * (1 - v ** 6), math.sin(a) * .062 * r * v
    return [tint(field(48, 6, spot, "#ffffff r0.2", close=True), lambda p, c: mix("#5e3216", "#3c1c0b", grain(p, .02)))]


def potato():
    t = Toy((-.3, -.05, -.25), (.3, .4, .25), .016)
    t.clay.egg((0, .15, 0), (.21, .15, .165), .02)
    x, y, z = (t.p[..., i] for i in range(3))
    # Cut to a point here and there with a knife, then roasted.
    for i in range(7):
        a = i * 2.4
        n = np.array([math.cos(a), .35 * math.sin(i * 1.7), math.sin(a)])
        n = n / np.linalg.norm(n)
        t.clay.field[...] = np.maximum(t.clay.field, (x * n[0] + (y - .15) * n[1] + z * n[2]) - .155).astype(np.float32)
    t.clay.field += (.006 * np.sin(x * 60 + 3 * np.sin(z * 40)) * np.sin(z * 55 + y * 30)).astype(np.float32)
    t.skin("ffffff", 420, .5)
    def crisp(p, c):
        edge = 1 - c.x
        return mix("#e0b45c", "#b57428", 1.4 * grain(p, .008, 2) - .3).lerp(Vector(kit._linear("#8a4a17")), max(0, grain(p, .004, 5) - .62) * 2.2) * (c.x ** .6) * (1 - .1 * edge)
    return [tint(one, crisp) for one in soft(t.out, dark=.5)]


def carrot():
    """A small whole carrot along x, .062 long."""
    rows = [(-.031, .001), (-.029, .0032), (-.022, .0042), (-.005, .0058), (.018, .0072), (.026, .007), (.0285, .0046), (.0292, .002)]
    thing = lathe([(0, -.0312), *[(r, x) for x, r in rows], (0, .0288)], "#ffffff r0.35", (0, .0068, 0), (0, 0, -90), sides=16, crease=80)
    modify(thing, "SUBSURF", levels=1, subdivision_type="SIMPLE")
    rumple(thing, .0006, .006, 2)
    tint(thing, lambda p, c: mix("#e0812f", "#c8621b", grain(p, .007)) * (.82 if math.sin(p.x * 1500 + 3 * math.sin(p.x * 420)) > .93 else 1))
    tops = [tube([(.0285, .0068, 0), (.0325, .0075 + .0012 * math.sin(i * 2), .0022 * math.cos(i * 2.1))], .0009, "#6f8f3c r0.5", sides=5) for i in range(3)]
    return shade([thing, *tops], .01, .3)


def pea(at, r=.0052, seed=0):
    one = lathe([(r * math.sin(math.pi * j / 6), -r * math.cos(math.pi * j / 6)) for j in range(7)], "#ffffff r0.35", at, (40 * seed, 70 * seed, 0), sides=10, crease=100)
    rumple(one, .0005, .004, seed)
    green = mix("#7da53a", "#5f8a2b", (seed * .37) % 1)
    return tint(one, lambda p, c: green * (.8 + .3 * grain(p, .003, seed)))


def peas(stuck):
    if not stuck:
        return shade([pea((0, .0052, 0), seed=1), pea((.0096, .005, .004), seed=2), pea((.002, .005, .0098), seed=3)], .008, .45)
    made, rng = [], np.random.default_rng(3)
    for i in range(52):
        out = .0063 * math.sqrt(i * 1.05)
        a = i * 2.39996
        made.append(pea((math.sin(a) * out * .86, .005 + max(0, .021 - out * .5) + .0012 * rng.random(), math.cos(a) * out * .62), .0052 + .0005 * rng.random(), i))
    body = lathe([(0, .021), (.014, .019), (.028, .01), (.036, .001), (0, 0)][::-1], "#4e7424 r0.35", sides=20, crease=90)
    body.scale.y = .68
    bpy.context.view_layer.update()
    return shade([*made, body], .01, .55)


def tart():
    """A quarter of a small pear tart, its point at the origin, reaching to +x and -z."""
    r, made = .044, []
    def crust(v, u):
        """Up the fluted outside, over the rim and down inside."""
        a = -math.pi / 2 * u
        flute = 1 + .028 * math.sin(a * 44)
        path = [(.8, 0), (.92, .004), (.985, .011), (1.0, .0152), (.965, .0165), (.93, .0145), (.9, .0105)]
        k = v * (len(path) - 1)
        i = min(int(k), len(path) - 2)
        q, y = (path[i][n] + (path[i + 1][n] - path[i][n]) * (k - i) for n in (0, 1))
        return math.cos(a) * r * q * (flute if v < .7 else 1), y, math.sin(a) * r * q * (flute if v < .7 else 1)
    made.append(tint(field(12, 44, crust, "#ffffff r0.75"), lambda p, c: mix("#dba75a", "#a8662a", 1.3 * grain(p, .005) - .2 + .3 * (p.y > .014))))
    def custard(u, v):
        a, q = -math.pi / 2 * u, r * .92 * v
        return math.cos(a) * q, .0108 + .0006 * noise.noise(Vector((math.cos(a) * q, 0, math.sin(a) * q)) / .006), math.sin(a) * q
    made.append(tint(field(12, 8, custard, "#ffffff r0.2", flip=False), lambda p, c: mix("#efcf74", "#d99a3c", grain(p, .008, 3) * 1.2 - .1)))
    for a, b in (((0, 0), (1, 0)), ((0, 1), (0, 0))):  # The cut sides: crust below, custard above.
        side = [(0, 0), (.8 * r, 0), (.92 * r, .004), (r, .0152), (.93 * r, .0145), (.9 * r, .0108), (0, .0108)]
        dots = [((x if a == (0, 0) and b == (1, 0) else 0), y, 0 if a == (0, 0) and b == (1, 0) else -x) for x, y in side]
        mesh = bpy.data.meshes.new("cut")
        face = tuple(range(len(dots)))
        mesh.from_pydata([game(*d) for d in dots], [], [face if b == (1, 0) else face[::-1]])
        made.append(tint(kit._add("cut", mesh, "#ffffff r0.75", smooth=False), lambda p, c: mix("#d9a45a", "#f0d88c", (p.y - .003) * 600)))
    # Half a pear, sliced across and fanned, with a glaze.
    for i in range(9):
        t = i / 8
        q = .008 + .028 * t
        w = .0032 + .0085 * math.sin(math.pi * (.18 + .7 * t)) ** 1.2
        a = -math.pi / 4
        slice_ = lathe([(0, .0052), (w * .5, .0048), (w * .85, .0032), (w, .0005), (0, 0)][::-1], "#ffffff r0.2", (math.cos(a) * q, .0112, math.sin(a) * q), (0, 45, 0), sides=14, crease=80)
        slice_.matrix_world = slice_.matrix_world @ Matrix.Diagonal((.34, 1, 1, 1)) @ turned(0, 0, 0)
        made.append(tint(slice_, lambda p, c, i=i: mix("#f0dca0", "#c98d3e", max(0, (p.y - .0135) * 260) * grain(p, .003, i) * 1.4)))
    bpy.context.view_layer.update()
    return shade(made, .008, .4)


def bread():
    """A slice of white bread standing on its edge, facing Z, .064 wide and .054 high about its middle."""
    out = [(-.022, -.0265), (0, -.0265), (.022, -.0265), (.0262, -.0245), (.0272, -.019), (.0265, .002), (.03, .012), (.028, .021), (.018, .026), (0, .0275), (-.018, .026), (-.028, .021), (-.03, .012), (-.0265, .002), (-.0272, -.019), (-.0262, -.0245)]
    edge = []
    for i in range(len(out)):
        a, b, c, d = (out[(i + k) % len(out)] for k in (-1, 0, 1, 2))
        for s in range(3):
            t = s / 3
            edge.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - u) * t * t + (3 * q - p - 3 * r + u) * t ** 3) for p, q, r, u in zip(a, b, c, d)))
    n, made = len(edge), []
    for side in (-1, 1):
        def crumb(u, v, side=side):
            x, y = edge[round(u * n) % n]
            q = v * .955
            return x * q, y * q, side * (.0062 + .0007 * noise.noise(Vector((x * q, y * q, side)) / .004))
        made.append(tint(field(n, 9, crumb, "#ffffff r0.95", close=True, flip=side > 0), lambda p, c: mix("#f6ecd2", "#e0cda4", 1.6 * max(0, grain(p, .0028, 4) - .45) + .3 * grain(p, .012))))
    def crust(u, v):
        x, y = edge[round(u * n) % n]
        q = .955 + .045 * math.sin(math.pi * v) ** .5
        return x * q, y * q, -.0062 + .0124 * v
    made.append(tint(field(n, 5, crust, "#ffffff r0.75", close=True), lambda p, c: mix("#c98f48", "#8d5320", 1.3 * grain(p, .012) - .2 + .35 * (p.y > .015))))
    for one in made:
        grid = bmesh.new()
        grid.from_mesh(one.data)
        bmesh.ops.remove_doubles(grid, verts=grid.verts[:], dist=.00001)
        grid.to_mesh(one.data)
        grid.free()
    return shade(made, .006, .2)


def napkin():
    """A damask napkin folded in three, .09 by .17, with a corner turned back."""
    made = []
    for i, (w, d, y, turn) in enumerate(((.09, .17, 0, 0), (.0885, .168, .0028, 1.2), (.087, .165, .0056, -.8))):
        leaf_ = box((w, .0034, d), (0, y, 0), LINEN + " r0.95", r=.0016, steps=2, turn=(0, turn, 0))
        modify(leaf_, "SUBSURF", levels=1, subdivision_type="SIMPLE")
        rumple(leaf_, .0011, .03, i)
        made.append(leaf_)
    for s in (-1, 1):  # A hem along both long sides.
        made.append(tube([(s * .0395, .0092 + .0003 * math.sin(i), -.08 + .16 * i / 12) for i in range(13)], .0006, "#dcdfd9 r0.95", sides=5))
    def damask(p, c):
        return c * (.965 + .05 * (math.sin(p.x * 700) * math.sin(p.z * 700) > 0) * (abs(p.x) < .036))
    return shade([tint(one, damask) for one in made], .012, .4)


def bowlful(kind):
    """What is in a soup bowl .061 wide at its top. The origin is its surface."""
    r = .06
    def spot(u, v):
        a = math.tau * u
        x, z = math.cos(a) * r * v, math.sin(a) * r * v
        if kind == "broth":
            return x, .0006 * v ** 8, z
        heap = {"mash": .012, "custard": .003}[kind]
        y = heap * (1 - v ** 2.4) - .001
        if kind == "mash":
            y += .0022 * math.sin(a * 2 + v * 16) * math.sin(math.pi * v) + .0016 * noise.noise(Vector((x, 0, z)) / .005)
        else:
            y += .0009 * math.sin(a + v * 20) * math.exp(-v * 3)
        return x, y, z
    top = field(36, 10, spot, "#ffffff r%s" % {"broth": .2, "mash": .75, "custard": .2}[kind], close=True)
    if kind == "broth":
        def soup(p, c): return mix("#d3a750", "#b98634", grain(p, .02)) * (1.12 if abs(grain(p, .007, 3) - .6) < .02 else 1)
        made = [tint(top, soup)]
        for i in range(9):  # Chives and rounds of carrot.
            a, q = i * 2.4, .045 * math.sqrt((i + .5) / 9)
            at = (math.cos(a) * q, .0004, math.sin(a) * q)
            made.append(lathe([(0, .0009), (.0032, .0008), (.0036, 0)][::-1], "#dd8632 r0.35", at, sides=12) if i % 3 == 0 else tube([(at[0], .0008, at[2]), (at[0] + .003, .0008, at[2] + .002)], .0011, "#5c8a35 r0.5", sides=6))
        return made
    if kind == "mash":
        return shade([tint(top, lambda p, c: mix("#f1e6c2", "#e0cf9b", grain(p, .006) * 1.1 - .1)), box((.013, .006, .012), (.002, .0088, .001), "#f0d264 r0.35", r=.002, turn=(6, 25, 4))], .012, .4)
    def skin(p, c):
        k = max(0, grain(p, .009, 2) - .52) * 2.2
        return mix("#eccd6a", "#c98a30", k)
    nutmeg = [box((.0011, .0005, .0008), (math.cos(i * 2.4) * .04 * math.sqrt(i / 40), .0022 * (1 - (i / 40) ** 1.2), math.sin(i * 2.4) * .04 * math.sqrt(i / 40)), "#6d4522 r0.75", turn=(0, 50 * i, 0)) for i in range(40)]
    return [tint(top, skin), *nutmeg]


# --- The bed

def buttoned(w, h, columns, rows, deep=.034):
    """Cloth drawn in by buttons in diamonds. It stands upright from y = 0 and faces +Z, its back at z = 0."""
    dx, dy, edge = w / columns, h / rows, .03
    def high(x, y):
        # Between the folds, which run from button to button, the stuffing swells.
        u, v = x / dx + (y / dy - .5) * .5 * 2, x / dx - (y / dy - .5) * .5 * 2
        fu, fv = abs(math.sin(math.pi * u)), abs(math.sin(math.pi * v))
        swell = (fu * fv) ** .42 * .62 + .38 * min(fu, fv) ** .8
        side = min((w / 2 - abs(x)) / edge, y / edge, (h - y) / edge)
        rim = math.sin(min(1, max(0, side)) * math.pi / 2) ** .6
        return (.012 + deep * swell) * rim
    thing = field(columns * 10, rows * 10, lambda u, v: ((u - .5) * w, v * h, high((u - .5) * w, v * h)), QUILT + " r0.75", folds=10)
    def cloth_(p, c):
        k = min(1, high(p.x, p.y) / (deep + .012))
        return c * (.5 + .56 * k) * (.96 + .08 * grain((p.x, p.y * 6, p.z), .01))
    made = [tint(thing, cloth_)]
    for i in range(-columns - rows, columns + rows + 1):
        for j in range(-columns - rows, columns + rows + 1):
            # Where both folds meet: u and v are whole.
            x, y = (i + j) / 2 * dx, ((i - j) / 2 + .5) * dy
            if abs(x) < w / 2 - .05 and .05 < y < h - .05:
                made.append(lathe([(.0125, 0), (.0122, .004), (.0085, .0075), (0, .009)], GOLD, (x, y, .0105), (90, 0, 0), sides=9, crease=70))
    cord = [(-w / 2, .004), (w / 2, .004), (w / 2, h - .004), (-w / 2, h - .004), (-w / 2, .004)]
    made.append(tube([(x, y, .006) for x, y in cord], .0065, GOLD, sides=8))
    return made


def pillow():
    """.72 wide, .17 high and .44 deep, with a flange and a dent where a head has been."""
    t = Toy((-4, -.3, -2.6), (4, 2, 2.6), .06)
    t.clay.egg((0, .78, 0), (3.5, .82, 2.05), .1)
    x, y, z = (t.p[..., i] for i in range(3))
    sx, sz = np.abs(x) / 3.45, np.abs(z) / 2.05
    full = np.clip(1 - sx ** 3.2, 0, 1) ** .55 * np.clip(1 - sz ** 3.2, 0, 1) ** .55
    body = np.maximum(np.abs(y - .75) - (.05 + .84 * full), np.maximum(np.abs(x) - 3.5, np.abs(z) - 2.1))
    t.clay.field[...] = (body * .7).astype(np.float32)
    t.clay.field += (.16 * np.exp(-((x / 1.5) ** 2 + ((z - .1) / 1.0) ** 2)) * (y > .75)).astype(np.float32)
    corner = np.exp(-(((np.abs(x) - 3.1) / .9) ** 2 + ((np.abs(z) - 1.75) / .8) ** 2))
    t.clay.field += ((.04 + .05 * corner) * np.sin(np.arctan2(np.abs(z) - .7, np.abs(x) - 2.2) * 11) * corner).astype(np.float32)
    t.clay.field += (.03 * np.sin(x * 2.3 + 1.4 * np.sin(z * 1.9)) * np.sin(z * 3.1 + x * .7)).astype(np.float32)
    t.skin("eef0ec", 2000, .95)
    made = soft(t.out, dark=.62)
    path = [(px, .0755, pz) for px, pz in rounded(.7, .42, .03, 0, 0, 4)]
    return made + [tube([*path, path[0]], .003, "#dfe3dd r0.95", sides=6)]


def cover():
    """The quilted cover over the lower part of the bed: 1.98 wide, from z = -.41 to .99 about the bed's middle, its top
    .665 over the floor, hanging to .3. A band of the sheet is folded over its upper edge."""
    top, low, half, z0, z1, r = .665, .29175, .99, -.41, 1.003333, .05
    flat = half - r
    long = 2 * flat + math.pi * r + 2 * (top - r - low)
    long = round(long / .16 * 6) * .16 / 6
    def across(q):
        """A point on the way over the bed, from one hem to the other."""
        s = q * long
        hang = top - r - low
        if s < hang: return -half, low + s, (-1, 0)
        s -= hang
        if s < math.pi * r / 2:
            a = s / r
            return -flat - r * math.cos(a), top - r + r * math.sin(a), (-math.cos(a), math.sin(a))
        s -= math.pi * r / 2
        if s < 2 * flat: return -flat + s, top, (0, 1)
        s -= 2 * flat
        if s < math.pi * r / 2:
            a = s / r
            return flat + r * math.sin(a), top - r + r * math.cos(a), (math.sin(a), math.cos(a))
        return half, top - r - (s - math.pi * r / 2), (1, 0)
    def hung(x, y, z):
        """How far the hanging sides stand out in folds. They pass outside the bed's frame, which is 1.0 from the middle and .36 high."""
        down = max(0, (top - r - y) / (top - r - low))
        clear = min(1, down / .65)
        return down * (.014 + .014 * math.sin(z * 17 + 2 * math.sin(z * 5) + (2 if x > 0 else 0))) + .036 * clear * clear * (3 - 2 * clear)
    def puff(s, z):
        """Quilted in diamonds .16 wide."""
        u, v = (s + long / 2 + z - z0) / .16, (s + long / 2 - z + z0) / .16
        a, b = abs(math.sin(math.pi * u)), abs(math.sin(math.pi * v))
        return min(a, b) ** .5
    def spot(u, v):
        x, y, (nx, ny) = across(u)
        z = z0 + (z1 - z0) * v
        s = (u - .5) * long
        out = .013 * puff(s, z) + .012 * noise.noise(Vector((s, z, 0)) / .22)
        out += hung(x, y, z)
        end = min(1, min(v, 1 - v) * 40)
        return x + nx * (out * end), y + ny * (out * end) - .014 * (1 - end), z
    thing = field(round(long / .16 * 6), 53, spot, QUILT + " r0.75", flip=True, folds=6)
    def stitched(p, c):
        s = p.x if p.y > top - r else math.copysign(flat + math.pi * r / 2 + (top - r - p.y), p.x)
        return c * (.62 + .42 * min(1, puff(s, p.z) * 1.4)) * (.95 + .1 * grain(p, .012))
    made = [tint(thing, stitched)]
    hem = lambda side: tube([(side * (half + .003 + hung(side, low, z)), low, z) for z in (z0 + (z1 - z0) * i / 48 for i in range(49))], .006, "#5f7d68 r0.75", sides=6)
    made += [hem(-1), hem(1)]
    def fold(u, v):  # The sheet turned down over it.
        q = .012 + u * .976
        x, y, (nx, ny) = across(q)
        z = z0 - .045 + .27 * v
        out = .017 + .012 * math.sin(math.pi * min(1, v * 6) / 2) * (1 if v < .5 else math.sin(math.pi * min(1, (1 - v) * 9) / 2)) + .005 * noise.noise(Vector((q * 9, v * 2, 3))) + .003 * math.sin(q * 90 + 4 * v) + hung(x, y, z) * 1.15
        return x + nx * out, y + ny * out, z
    linen = field(110, 14, fold, LINEN + " r0.95", flip=True)
    modify(linen, "DECIMATE", ratio=.5)
    made.append(tint(linen, lambda p, c: c * (.8 if abs(p.z - (z0 + .195)) < .004 else 1)))
    return shade(made, .03, .35)


def sleeper():
    """Somebody under the cover, on one side with their knees drawn up a little. The head is toward -Z."""
    t = Toy((-3.2, -.6, -7), (3.2, 2.6, 8), .09)
    c = t.clay
    c.egg((0, .3, -3.4), (2.3, 1.55, 2.5), .5)
    c.egg((.25, .3, .4), (2.0, 1.55, 3.0), .7)
    c.chain([[.3, .3, 1.5, 1.2], [1.0, .3, 3.0, 1.0], [.3, .2, 5.0, .8], [.1, .2, 6.0, .85]], .7)
    x, y, z = (t.p[..., i] for i in range(3))
    c.field += (.09 * np.sin(z * 1.7 + 1.1 * np.sin(x * 1.3)) * np.clip(np.abs(x), 0, 1.4) + .05 * np.sin(x * 2.2 + z * 2.9)).astype(np.float32)
    c.field[...] = np.maximum(c.field, -y - .1).astype(np.float32)
    t.skin(QUILT.strip("#"), 1500, .75)
    return soft(t.out, dark=.6)


def screw():
    """A gilt screw .07 across, facing +Z."""
    return shade([lathe([(.035, 0), (.035, .006), (.026, .013), (.012, .016), (0, .0165)], GOLD, (0, 0, 0), (90, 0, 0), sides=28), box((.056, .0062, .003), (0, -.0031, .0152), "#3b3426 r0.75", turn=(0, 0, 24))], .01, .4)


def shawl():
    """A knitted shawl over the oval back of an armchair, in the chair's own place, with a fringe."""
    wool = "#b9a98c r0.95"
    def spot(across, along, lift=0.0):
        x = (across - .5) * .66
        top = .752 + .295 * math.sqrt(max(0, 1 - (x / .345) ** 2))
        # Longer at one side in front, as if it has slipped.
        down = abs(along - .42) * (1.02 + .22 * (across - .5) * (1 if along < .42 else -1))
        front = along < .42
        fall = min(1, max(0, (down - .02) / .3))
        fold = (.017 * math.sin(across * 19 + 1.2 * down) + .008 * math.sin(across * 41 + 2)) * fall
        over = .1 * min(1, down / .05)
        y = top - max(0, down - .03) + .014 * max(0, 1 - down / .05)
        lean = -.285 - (y - .46) * .249
        z = lean + (over + fold + lift if front else -over * .55 + fold - lift)
        return x * (1 + .1 * down) + .008 * math.sin(y * 30) * fall, y, z
    outer, inner = field(56, 44, lambda u, v: spot(u, v, .004), wool, flip=True), field(28, 22, lambda u, v: spot(u, v, -.003), wool)
    def knit(p, c):
        rib = math.sin(p.x * 330 + 2 * math.sin(p.y * 210))
        band = min(abs(p.y - .66), abs(p.y - .7)) < .009
        return c * (.8 + .16 * rib + .1 * grain(p, .01)) * (.72 if band else 1)
    made = [tint(outer, knit), tint(inner, knit)]
    for end in (0, 1):
        for i in range(27):
            u = (i + .5) / 27
            x, y, z = spot(u, end)
            a, b = .004 * math.sin(i * 2.7), .006 * math.cos(i * 1.9)
            made.append(tube([(x, y + .004, z), (x + a, y - .018, z + b * .5), (x + a * 2, y - .045 - .006 * math.sin(i), z + b)], .0032, "#a99a7e r0.95", sides=5))
    return shade(made, .03, .45)


COVERS = {"brown": "#5d4a3c", "green": "#46594c", "red": "#7a3f38", "blue": "#3f4c5c", "ochre": "#a08a5c", "gray": "#6f6a62"}


def big_book(cloth_):
    """A closed book for the giants, 1 by .2 by .5, lying down with its spine to +Z. Bands, gilt lines and the edges of its leaves show."""
    made, w, h, d, t = [], 1.0, .2, .5, .013
    for y in (0, h - t):
        made.append(box((w, t, d - .02), (0, y, -.01), cloth_ + " r0.75", r=.004, steps=1))
    # The spine is round, with a groove beside it.
    path = [(-.5 + .035 * 0, 0)]
    rows = []
    for x in (-w / 2, w / 2):
        rows.append([(x, h / 2 - math.cos(a) * h / 2 * .995, d / 2 - .035 + .035 * math.sin(a)) for a in (math.pi * i / 8 for i in range(9))] + [(x, h - t, d / 2 - .05), (x, t, d / 2 - .05)])
    made.append(loft(rows, cloth_ + " r0.75", low=True, high=True, crease=40))
    for x in (-.34, -.12, .12, .34):
        made.append(tube([(x, h / 2 - math.cos(a) * h * .492, d / 2 - .035 + .0355 * math.sin(a)) for a in (math.pi * (.06 + .88 * i / 6) for i in range(7))], .0075, cloth_ + " r0.75", sides=4))
        for e in (-.018, .018):
            made.append(tube([(x + e, h / 2 - math.cos(a) * h * .499, d / 2 - .035 + .0352 * math.sin(a)) for a in (math.pi * (.08 + .84 * i / 5) for i in range(6))], .0018, GOLD, sides=3, caps=False))
    made.append(box((.12, .06, .003), (.23, h / 2 - .03, d / 2 - .0012), GOLD, r=.001, steps=1))
    # Leaves, whose edges are a little uneven.
    leaves = 5
    for i in range(leaves):
        y = t + (h - 2 * t) * i / leaves
        made.append(box((w - .05 - .004 * math.sin(i * 2.3), (h - 2 * t) / leaves + .0002, d - .075 - .004 * math.cos(i * 1.7)), (.001 * math.sin(i), y, -.012), ("#ece4cf r0.95", "#e2d8bf r0.95")[i % 2]))
    for s in (-1, 1):
        for y in (.0005, h - .0025):
            for a, b in (((w - .07) , .002),):
                made.append(box((a, .002, b), (0, y if y > .1 else -.0004, s * (d / 2 - .06)), GOLD))
    return shade([tint(one, lambda p, c: c * (.9 + .16 * grain(p, .02))) for one in made], .03, .45)


def lever():
    """A door's lever, 40 centimeters long, turning about z at the origin: a rose, a neck, and a handle that ends in a scroll."""
    rose = lathe([(.095, 0), (.095, .008), (.088, .014), (.08, .013), (.074, .02), (.058, .03), (.05, .042), (.036, .05), (.032, .1), (.036, .106), (.036, .118), (.03, .124), (0, .126)], GOLD, (0, 0, 0), (90, 0, 0), sides=40, crease=35)
    beads = [lathe([(.0052 * math.sin(math.pi * j / 6), -.0052 * math.cos(math.pi * j / 6)) for j in range(7)], GOLD, (math.cos(a) * .0835, math.sin(a) * .0835, .014), sides=8, crease=100) for a in (math.tau * i / 30 for i in range(30))]
    path = eased([(0, 0, .13, .034), (.03, .002, .162, .033), (.09, .012, .172, .03), (.17, .016, .172, .029), (.25, .004, .172, .027), (.32, -.024, .172, .024), (.375, -.06, .17, .021), (.395, -.1, .168, .018), (.375, -.128, .168, .0155), (.345, -.124, .168, .013), (.338, -.102, .168, .0115), (.352, -.09, .168, .013)], 5)
    rings_ = []
    for i, (x, y, z, r) in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        way = Vector((b[0] - a[0], b[1] - a[1], b[2] - a[2])).normalized()
        side = way.cross(Vector((0, 0, 1)) if abs(way.z) < .9 else Vector((0, 1, 0))).normalized()
        up = side.cross(way)
        rings_.append([tuple(Vector((x, y, z)) + side * math.cos(q) * r + up * math.sin(q) * r * .82) for q in (math.tau * k / 18 for k in range(18))])
    arm = loft(rings_, GOLD, low=True, high=True, crease=60)
    eye = lathe([(.0165 * math.sin(math.pi * j / 8), -.0165 * math.cos(math.pi * j / 8)) for j in range(9)], GOLD, (.354, -.095, .168), sides=16, crease=100)
    return shade([rose, *beads, arm, eye], .03, .55)


def plate():
    """The plate behind the lever, .26 by .95, its middle at the origin and its back at z = 0. The keyhole is .3 below."""
    white = "#e6e8e0 r0.5"
    def outline(w, h):
        """Square sides, with a curved crown at the top and the bottom."""
        half = [(w / 2, h / 2 - .1), (w / 2 - .012, h / 2 - .075), (w / 2 - .04, h / 2 - .066), (w / 2 - .06, h / 2 - .03), (w / 2 - .092, h / 2 - .008), (0, h / 2)]
        right = half + [(-x, y) for x, y in half[-2::-1]]
        return [(x, -y) for x, y in right][::-1] + right[::-1] if False else [(x, y) for x, y in right] + [(-x, -y) for x, y in right]
    made = [cut_out(outline(.27, .97), .03, white, (0, 0, .015), r=.006), cut_out(outline(.215, .9), .02, GOLD, (0, 0, .032), r=.005), cut_out(outline(.165, .8), .008, "#a5894f r0.35 m0.9", (0, 0, .043), r=.003)]
    for y in (-.4, .4):  # Screws with their slots.
        made += [lathe([(.0165, 0), (.0165, .003), (.012, .0065), (0, .0075)], GOLD, (0, y, .042), (90, 0, 0), sides=20), box((.026, .003, .0016), (0, y - .0015, .0492), "#3b3426 r0.75", turn=(0, 0, 32 if y > 0 else -18))]
    key = [(math.cos(a) * .026, math.sin(a) * .026 + .02) for a in (math.radians(-60 + 300 * i / 18) for i in range(19))] + [(-.021, -.055), (.021, -.055)]
    made.append(cut_out([(x * 1.45, y * 1.3) for x, y in key], .012, GOLD, (0, -.3, .05), r=.003))
    made.append(cut_out(key, .003, "#14161a r0.75", (0, -.3, .0573)))
    return shade(made, .03, .5)


NODES = {
    "pear": lambda: pear(0), "pear_far": lambda: pear(0, 420), **{f"pear_{i}": (lambda i=i: pear(i)) for i in range(1, 6)},
    "spoon": spoon, "fork": fork, "knife": knife,
    "beef": beef, "gravy": gravy, "potato": potato, "carrot": carrot, "peas_stuck": lambda: peas(True), "peas": lambda: peas(False), "tart": tart, "bread": bread, "napkin": napkin,
    "broth": lambda: bowlful("broth"), "mash": lambda: bowlful("mash"), "custard": lambda: bowlful("custard"),
    "headboard": lambda: buttoned(1.86, .66, 7, 3), "footboard": lambda: buttoned(1.86, .34, 7, 2, .028), "pillow": pillow, "cover": cover, "shawl": shawl,
    "sleeper": sleeper, "screw": screw, "lever": lever, "plate": plate,
    **{f"big_book_{name}": (lambda c=c: big_book(c)) for name, c in COVERS.items()},
}

if __name__ == "__main__":
    start()
    only = [a for a in ASKED if not a.startswith("-")]
    nodes = {name: make() for name, make in NODES.items() if not only or name in only}
    if "--look" in ASKED:
        sheet_of(nodes, ROOT / "out/look/white_room_table.jpg")
    else:
        pack(FOLDER, nodes, "Food, silver, bedding, giant books and door furniture of the white room", "tools/assets/white_room_table.py")
