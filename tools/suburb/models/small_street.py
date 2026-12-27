"""The street in the sales office, at .045 of its size. things.py exports it.

Sizes and places are the real street's, in meters, wherever `k` is used. model.gd paints the walls, which are nodes
of their own, and puts the lit windows in front of the panes.
"""
import numpy as np

from parts import *

k = .045
TOP = .806
TRIM, DARK, WALK, ASPHALT = "#f3f0e7 r0.5", "#39424e r0.3", "#b9b6ae r0.9", "#4a4c50 r0.9"
BRICKS = ("#9c4a38", "#8a3e30", "#a85a44", "#7d3b30")


class Bits:
    """Many small plain pieces in one mesh, each with a color of its own."""
    def __init__(self):
        self.dots, self.faces, self.colors = [], [], []

    def solid(self, dots, faces, color):
        first, middle = len(self.dots), sum((Vector(d) for d in dots), Vector()) / len(dots)
        faces = [f if self._out([Vector(dots[i]) for i in f], middle) else tuple(f)[::-1] for f in faces]
        self.dots += [game(*d) for d in dots]
        self.faces += [[first + i for i in f] for f in faces]
        self.colors += [Vector(kit._linear(color.split()[0])) if isinstance(color, str) else Vector(color)] * len(faces)

    @staticmethod
    def _out(face, middle):
        return (face[1] - face[0]).cross(face[2] - face[0]).dot(face[0] - middle) > 0

    def box(self, size, at, color, spin=None, sides=(1, 2, 3, 4, 5)):
        """`at` is the middle of its underside, which isn't drawn, and `spin` turns it about that."""
        w, h, d = (v / 2 for v in size)
        dots = [Vector((sx * w, h + sy * h, sz * d)) for sy in (-1, 1) for sz in (-1, 1) for sx in (-1, 1)]
        if spin:
            dots = [spin @ p for p in dots]
        faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        self.solid([tuple(p + Vector(at)) for p in dots], [faces[i] for i in sides], color)

    def rod(self, a, b, r, color, sides=5):
        a, b = Vector(a), Vector(b)
        way = (b - a).normalized()
        x = way.orthogonal().normalized()
        y = way.cross(x)
        dots = [tuple(end + (x * math.cos(q) + y * math.sin(q)) * r) for end in (a, b) for q in (math.tau * i / sides for i in range(sides))]
        self.solid(dots, [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)] + [tuple(range(sides))[::-1], tuple(range(sides, 2 * sides))], color)

    def made(self, finish="#ffffff r0.9"):
        mesh = bpy.data.meshes.new("bits")
        mesh.from_pydata(self.dots, [], self.faces)
        thing = kit._add("bits", mesh, finish, smooth=False)
        layer = mesh.color_attributes["Color"]
        for face, color in zip(mesh.polygons, self.colors):
            for corner in face.loop_indices:
                layer.data[corner].color = (*color, 1)
        return thing


def about(axis, angle):
    return Matrix.Rotation(math.radians(angle), 3, axis)


def leafy(clumps, greens, leaf, count, seed):
    """Leaves as a model maker has them: crumbs of foam stuck all over some round clumps."""
    rng, bits = np.random.default_rng(seed), Bits()
    for x, y, z, r in clumps:
        for i in range(max(12, int(count * (r / clumps[0][3]) ** 2))):
            h = 1 - 2 * (i + .5) / max(12, int(count * (r / clumps[0][3]) ** 2))
            a = i * 2.39996 + seed
            out = Vector((math.cos(a) * math.sqrt(1 - h * h), h, math.sin(a) * math.sqrt(1 - h * h)))
            at = Vector((x, y, z)) + out * r * (.86 + .24 * rng.random())
            size = leaf * (.7 + .7 * rng.random())
            side = out.orthogonal().normalized()
            side.rotate(Matrix.Rotation(rng.random() * 6.3, 3, out))
            up = out.cross(side)
            tone = Vector(kit._linear(greens[int(rng.random() * len(greens))])) * (.62 + .3 * (h + 1) / 2 + .3 * rng.random())
            low = at - out * size * .7
            tips = [at + side * size, at + up * size * .9 - side * size * .3, at - side * size * .8 - up * size * .4, at - up * size + side * size * .3]
            peak = at + out * size * .55
            bits.solid([tuple(p) for p in (peak, *tips, low)], [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1)], tone)
        core = lathe([(r * .86 * math.sin(math.pi * j / 6), -r * .86 * math.cos(math.pi * j / 6)) for j in range(7)], greens[0] + " r0.9", (x, y, z), sides=10, crease=90)
        yield tint(core, lambda p, c: c * .42)
    yield bits.made()


def house(w, d, rise, shutters, front, base=True):
    """A house whose front faces +z. Gives its walls, white for the game to paint, and its roof and trim."""
    tall, over = 5.5 * k, .4 * k
    W, D = w * k / 2, d * k / 2
    walls, bits, roof = Bits(), Bits(), Bits()
    slope = rise / (D + over)
    # Lapped boards: each leans out over the one below.
    lap, out = .2 * k, .0011
    n = round(tall / lap)
    for i in range(n):
        y0, y1 = tall * i / n, tall * (i + 1) / n
        ring_ = [(-W, -D), (W, -D), (W, D), (-W, D)]
        for a in range(4):
            (ax, az), (bx, bz) = ring_[a], ring_[(a + 1) % 4]
            nx, nz = (bz - az, ax - bx)
            size = math.hypot(nx, nz)
            nx, nz = nx / size * out, nz / size * out
            tone = (1 - .05 * ((i * 7 + a) % 3) / 2,) * 3
            walls.solid([(ax + nx, y0, az + nz), (bx + nx, y0, bz + nz), (bx, y1, bz), (ax, y1, az), (ax, y0, az), (bx, y0, bz)], [(0, 1, 2, 3), (0, 4, 5, 1)], tone)
    m = max(1, round((D * slope) / lap))
    for s in (-1, 1):  # The gables, and a vent in each.
        for i in range(m):
            z0, z1 = D * (1 - i / m), D * (1 - (i + 1) / m)
            y0, y1 = tall + D * slope * i / m, tall + D * slope * (i + 1) / m
            walls.solid([(s * (W + out), y0, -z0), (s * (W + out), y0, z0), (s * W, y1, z1), (s * W, y1, -z1), (s * W, y0, -z0), (s * W, y0, z0)], [(0, 1, 2, 3), (0, 4, 5, 1)], (1 - .05 * (i % 3) / 2,) * 3)
        if rise > .05:
            y = tall + rise * .42
            bits.box((.0045, .021, .017), (s * (W + .001), y, 0), TRIM)
            for i in range(5):
                bits.box((.0055, .0012, .0125), (s * (W + .001), y + .003 + .0034 * i, 0), "#8e8c86")
    # The roof is laid in courses of separate shingles.
    rng = np.random.default_rng(int(w * 10))
    long = math.hypot(D + over, rise)
    courses, wide = round(long / .0113), .0155
    lean = math.degrees(math.atan2(rise, D + over))
    greys = [Vector(kit._linear(c)) for c in ("#6d6a72", "#625f68", "#78757f", "#6a6468", "#5b5a63")]
    for s in (-1, 1):
        spin = about("X", s * (lean - 2.2))
        for i in range(courses):
            t = (i + .5) / courses
            y, z = tall + rise * (1 - t) - .0052, s * (D + over) * t
            x = -(W + over)
            first = True
            while x < W + over - .0001:
                step = min(W + over - x, wide * (.75 + .5 * rng.random()) * (.5 if first and i % 2 else 1))
                first = False
                roof.box((step - .0005, .0034, long / courses + .003), (x + step / 2, y + .0004 * rng.random(), z), greys[int(rng.random() * 5)] * (.86 + .28 * rng.random()), spin, (1, 3 if s > 0 else 2))
                x += step
        roof.box((2 * (W + over) - .001, .003, long - .004), (0, tall + rise / 2 - .0088, s * (D + over) / 2), "#4a474e", about("X", s * lean))
        # The gutter with its pipes down the corners, the soffit and the boards along the gables.
        edge = s * (D + over)
        bits.box((2 * (W + over), .0062, .0018), (0, tall - .0085, edge - s * .0015), TRIM)
        bits.rod((-(W + over), tall - .0045, edge + s * .0016), (W + over, tall - .0045, edge + s * .0016), .0027, "#e4e2da", 6)
        bits.box((2 * (W + over), .0015, over), (0, tall - .0085, s * (D + over / 2)), TRIM)
        for e in (-1, 1):
            x = e * (W - .006)
            bits.rod((x, tall - .006, edge), (x, tall - .017, s * (D + .003)), .0016, "#e4e2da")
            bits.rod((x, tall - .017, s * (D + .003)), (x, .004, s * (D + .003)), .0016, "#e4e2da")
            bits.rod((x, .004, s * (D + .003)), (x, .0018, s * (D + .012)), .0016, "#e4e2da")
            bits.box((.0026, .0075, long), (e * (W + over), tall + rise / 2 - .0088, s * (D + over) / 2), TRIM, about("X", s * lean))
            bits.box((.0062, tall - .006, .0062), (e * W, 0, s * D), TRIM)
        bits.box((2 * W + .005, .0062, .0044), (0, 2.86 * k, s * D), TRIM)
        bits.box((.0044, .0062, 2 * D + .005), (s * W, 2.86 * k, 0), TRIM)
    x = -(W + over)
    while x < W + over - .001:
        for s in (-1, 1):
            roof.box((.0138, .0016, .0085), (x + .007, tall + rise - .0026, s * .0034), greys[int(rng.random() * 5)] * .95, about("X", s * lean), (1, 3 if s > 0 else 2, 5))
        x += .0142
    if base:  # A brick foot under the boards.
        for s in (-1, 1):
            courses_ = 2
            for c in range(courses_):
                for along, half, far in (("x", W, D), ("z", D, W)):
                    count = round(2 * half / .0105)
                    for i in range(count):
                        q = -half + 2 * half * (i + .5 * (c % 2) + .25) / count
                        size, at = (2 * half / count - .0007, .0036, .0042), (q, .0042 * c, s * far)
                        bits.box(size if along == "x" else size[::-1], at if along == "x" else at[::-1], Vector(kit._linear(BRICKS[(i * 3 + c) % 4])), None, (1, (3 if s > 0 else 2) if along == "x" else (5 if s > 0 else 4)))
    front(bits, W, D, shutters)
    return shade([walls.made("#ffffff r0.5")], .012, .35), shade([roof.made(), bits.made("#ffffff r0.5")], .014, .5)


def opening(bits, x, y, w, h, z, shutters=None, curtain=None, glass=True):
    """A sash window with its frame, sill, head and perhaps shutters, `z` in from the front or back."""
    s = 1 if z > 0 else -1
    if glass:
        bits.box((w * k, h * k, .0016), (x * k, y * k, z), DARK)
        if curtain:
            for e in (-1, 1):
                for i in range(3):
                    bits.box((w * k * .1, h * k, .0008 + .0006 * (i % 2)), ((x + e * w * (.45 - .1 * i)) * k, y * k, z + s * .0009), curtain)
    for e in (-1, 1):
        bits.box((.1 * k, (h + .1) * k, .1 * k), ((x + e * (w / 2 + .05)) * k, (y - .05) * k, z + s * .0005), TRIM)
    bits.box(((w + .32) * k, .09 * k, .2 * k), (x * k, (y - .1) * k, z + s * .001), TRIM)
    bits.box(((w + .26) * k, .11 * k, .13 * k), (x * k, (y + h) * k, z + s * .0005), TRIM)
    bits.box(((w + .34) * k, .04 * k, .19 * k), (x * k, (y + h + .11) * k, z + s * .0005), TRIM)
    bits.box((w * k, .06 * k, .07 * k), (x * k, (y + h / 2) * k, z + s * .0014), TRIM)
    for e in (-1, 1):
        bits.box((w * k, .045 * k, .06 * k), (x * k, (y if e < 0 else y + h - .045) * k, z + s * .0012), TRIM)
        bits.box((.0011, h * k, .06 * k), ((x + e * w / 6) * k, y * k, z + s * .0009), TRIM)
    for e in (.25, .75):
        bits.box((w * k, .0011, .06 * k), (x * k, (y + h * e) * k, z + s * .0009), TRIM)
    if shutters:
        for e in (-1, 1):
            cx = (x + e * (w / 2 + .31)) * k
            for q in (-1, 1):
                bits.box((.06 * k, (h + .1) * k, .075 * k), (cx + q * .15 * k, (y - .05) * k, z + s * .0004), shutters)
            for q in (-.05, h / 2 - .03, h - .01):
                bits.box((.3 * k, .07 * k, .075 * k), (cx, (y + q) * k, z + s * .0004), shutters)
            n = 8
            for i in range(n):
                bits.box((.25 * k, .0032, .0009), (cx, (y + (h - .02) * (i + .3) / n) * k, z + s * .0012), Vector(kit._linear(shutters)) * .8, about("X", -28 * s), (3 if s > 0 else 2, 1))


def door(bits, x, w, h, z, color, steps=2):
    f = z
    bits.box((w * k, h * k, .0022), (x * k, 0, f), color)
    for px in (-1, 1):
        for y, tall in ((.2, .62), (.95, .55), (1.62, .3)):
            bits.box((w * .32 * k, tall * k, .0012), ((x + px * w * .21) * k, y * k, f + .0014), Vector(kit._linear(color)) * 1.25)
            bits.box((w * .25 * k, (tall - .08) * k, .0016), ((x + px * w * .21) * k, (y + .04) * k, f + .0014), color)
        bits.box((.12 * k, h * k, .13 * k), ((x + px * (w / 2 + .06)) * k, 0, f + .001), TRIM)
    bits.box(((w + .3) * k, .16 * k, .15 * k), (x * k, h * k, f + .001), TRIM)
    bits.box((.0022, .0022, .0022), ((x + w * .39) * k, 1 * k, f + .003), "#c9a040")
    for i in range(steps):
        bits.box(((w + .9 - .3 * i) * k, .004, (.9 - .3 * i) * k), (x * k, .0038 * i - .002, f + (.45 - .15 * i) * k), "#c4c0b6")


def chimney(bits, x, z, base, top, wide=.019, deep=.0145):
    y, c = base, 0
    while y < top:
        for sx, sz, along in ((0, 1, "x"), (0, -1, "x"), (1, 0, "z"), (-1, 0, "z")):
            for i in range(3 if c % 2 else 2):
                n = 3 if c % 2 else 2
                span = wide if along == "x" else deep
                q = -span / 2 + span * (i + .5) / n
                size = (span / n - .0005, .0032, .003)
                at = (x + (q if along == "x" else sx * deep * 0 + sx * (wide / 2 - .0014)), y, z + (sz * (deep / 2 - .0014) if along == "x" else q))
                bits.box(size if along == "x" else size[::-1], at, BRICKS[(c * 5 + i * 3 + int(sx + 2 * sz)) % 4])
        y, c = y + .0037, c + 1
    bits.box((wide - .003, top - base, deep - .003), (x, base, z), "#b7aa9a")
    bits.box((wide + .004, .0036, deep + .004), (x, top, z), "#b9b4a8")
    for e in (-1, 1):
        bits.rod((x + e * .0045, top + .003, z), (x + e * .0045, top + .012, z), .0032, "#a5583c", 8)
        bits.rod((x + e * .0045, top + .0118, z), (x + e * .0045, top + .0122, z), .0022, "#231d1a", 8)


def hollis(bits, W, D, shutters):
    f = D + .0012
    for x in (3, -3): opening(bits, x, .7, 1.2, 1.4, f, shutters, glass=False)
    for x in (3, 0, -3): opening(bits, x, 3.7, 1.2, 1.3, f, shutters, glass=False)
    door(bits, .5, .95, 2.1, f, "#8c2f2b", 0)
    # The porch: two posts on a step, under a small gable of its own.
    bits.box((2.1 * k, .1 * k, 1.3 * k), (.5 * k, 2.42 * k, D + .68 * k), TRIM)
    bits.box((1.9 * k, .006, 1.3 * k), (.5 * k, -.002, D + .65 * k), "#c4c0b6")
    bits.box((1.3 * k, .003, .4 * k), (.5 * k, -.002, D + 1.5 * k), "#c4c0b6")
    x, y, front = .5 * k, 2.52 * k, D + 1.33 * k
    bits.solid([(x - 1.05 * k, y, front - .002), (x + 1.05 * k, y, front - .002), (x, y + .42 * k, front - .002), (x - 1.05 * k, y, front - .004), (x + 1.05 * k, y, front - .004), (x, y + .42 * k, front - .004)], [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1)], TRIM)
    for s in (-1, 1):
        for i in range(5):
            for j in range(6):
                bits.box((.0112, .0022, .0112), (x + s * (.97 - .22 * i) * k, y + (.03 + .086 * i) * k, D + (.12 + .23 * j) * k), Vector(kit._linear("#6d6a72")) * (.8 + .1 * ((i * 3 + j * 5) % 4)), about("Z", -s * 19))
        px = (.5 + s * .85) * k
        bits.rod((px, 0, D + 1.18 * k), (px, 2.42 * k, D + 1.18 * k), .0031, TRIM, 8)
        for y_, r in ((0, .0046), (2.33 * k, .0046)):
            bits.box((r * 2, .004, r * 2), (px, y_, D + 1.18 * k), TRIM)
    bits.box((.004, .007, .004), (1.35 * k, 1.75 * k, D + .1 * k), "#ffe9b8")
    for x in (2.2, -2.2):  # The back.
        for y in (.75, 3.7): opening(bits, x, y, 1.2, 1.3, -f, None, "#ddd8c8")
    bits.box((.9 * k, 2.05 * k, .002), (0, 0, -f), "#e8e4d8")
    bits.box((.55 * k, .8 * k, .0028), (0, 1.05 * k, -f), DARK)
    bits.box((1.3 * k, .006, .8 * k), (0, -.001, -D - .4 * k), "#c4c0b6")
    for s in (-1, 1):  # The sides.
        for y in (.75, 3.7):
            for z in (-1.9, 1.9):
                side(bits, s, W, z, y, 1.0, 1.25)
    chimney(bits, W * .55, -D * .3, 5.5 * k + .03, 5.5 * k + .096)


def side(bits, s, W, z, y, w, h, color="#ddd8c8"):
    """A window in a side wall."""
    one = Bits()
    opening(one, 0, y, w, h, .0012, None, color)
    turn = about("Y", 90 * s)
    for dot in range(len(one.dots)):
        p = one.dots[dot]
        q = turn @ Vector((p[0], p[2], -p[1]))
        one.dots[dot] = game(q.x + s * W, q.y, q.z + z * k)
    first = len(bits.dots)
    bits.dots += one.dots
    bits.faces += [[first + i for i in f] for f in one.faces]
    bits.colors += one.colors


def office(bits, W, D, shutters):
    f = D + .0012
    for i in range(6): opening(bits, -1 + i * 1.44, 3.7, 1.1, 1.3, f, None, ("#ddd8c8", None)[i % 2])
    opening(bits, -4.6, 3.7, 1.1, 1.3, f, None, "#ddd8c8")
    opening(bits, 1.2, 1.2, 1.0, 1.6, f, glass=False)
    opening(bits, 4.6, .8, .9, 1.3, f)
    door(bits, 2.75, .95, 2.1, f, "#33506b", 0)
    # The garage, with its door in panels.
    for i in range(4):
        bits.box((2.8 * k, .55 * k, .002), (-4.6 * k, .56 * i * k, f - .0004), "#e4e1d8")
        for j in range(4):
            glass = i == 3
            bits.box((.52 * k, .32 * k, .003), ((-5.65 + .7 * j) * k, (.11 + .56 * i) * k, f - .0002), DARK if glass else "#f6f4ee")
    for s in (-1, 1):
        bits.box((.13 * k, 2.3 * k, .13 * k), ((-4.6 + s * 1.46) * k, 0, f), TRIM)
    bits.box((3.2 * k, .16 * k, .15 * k), (-4.6 * k, 2.26 * k, f), TRIM)
    # The porch along the front, floored in boards, with a rail and the office's sign.
    bits.box((9.3 * k, .12 * k, 1.15 * k), (2.6 * k, 2.6 * k, D + .5 * k), TRIM)
    for i in range(33):
        bits.box((.0118, .0028, 1.28 * k), ((-1.95 + .284 * i) * k, 2.76 * k, D + .56 * k), Vector(kit._linear("#6d6a72")) * (.8 + .1 * (i * 7 % 5)), about("X", 5))
    for i in range(8):
        bits.box((9.3 * k, .005, .135 * k), (2.6 * k, -.001, D + (.09 + .145 * i) * k), Vector(kit._linear("#a9a396")) * (.9 + .06 * (i % 3)))
    for x in (-1.92, 1.92, 4.55, 7.12):
        bits.box((.13 * k, 2.6 * k, .13 * k), (x * k, 0, D + .97 * k), TRIM)
        for y in (.004, 2.44 * k):
            bits.box((.2 * k, .1 * k, .2 * k), (x * k, y, D + .97 * k), TRIM)
    for a, b in ((-1.92, 1.92), (4.55, 7.12)):
        for y in (.18, .86):
            bits.box(((b - a) * k, .06 * k, .06 * k), ((a + b) / 2 * k, y * k, D + .97 * k), TRIM)
        n = round((b - a) / .16)
        for i in range(1, n):
            bits.box((.0014, .7 * k, .0014), ((a + (b - a) * i / n) * k, .2 * k, D + .97 * k), TRIM)
    bits.box((2.7 * k, .48 * k, .03 * k), (4.3 * k, 2.62 * k, D + 1.09 * k), TRIM)
    bits.box((2.6 * k, .4 * k, .04 * k), (4.3 * k, 2.66 * k, D + 1.1 * k), "#8c2f2b")
    for i, wide in enumerate((.28, .2, .24, .22, .3, .16, .24)):  # Letters too small to read.
        bits.box((wide * .7 * k, .15 * k, .05 * k), ((3.3 + .33 * i) * k, 2.8 * k, D + 1.105 * k), "#f3e6c4")
    for x in (-4, 0, 4):
        opening(bits, x, 3.7, 1.2, 1.3, -f, None, "#ddd8c8")
        opening(bits, x + .6, .8, 1.2, 1.3, -f, None, "#ddd8c8")
    for s in (-1, 1):
        for y in (.75, 3.7): side(bits, s, W, -1.2, y, 1.0, 1.25)
    chimney(bits, W * .62, -D * .35, 5.5 * k + .03, 5.5 * k + .098, .023, .017)
    bits.box((.02, .012, .013), (-W - .012, -.002, -D * .4), "#b6b8ba")  # The cooling machine on its slab.
    for i in range(6):
        bits.box((.0165, .0008, .0136), (-W - .012, .0005 + .0017 * i, -D * .4), "#74787c")


def ten(bits, W, D, shutters):
    f = D + .0012
    for x, y in ((3, .7), (-3, .7), (3, 3.7), (0, 3.7), (-3, 3.7)): opening(bits, x, y, 1.2, 1.4 if y < 1 else 1.3, f, shutters, "#ddd8c8")
    opening(bits, 1.2, 1.2, 1.0, 1.6, f, glass=False)
    door(bits, -.4, .95, 2.1, f, "#4a5670", 2)
    # The back is bare: studs, and the braces that keep it up.
    for i in range(12):
        bits.box((.0028, 5.4 * k, .0028), (-W + .003 + (2 * W - .006) * i / 11, 0, -D - .0016), "#c9a271")
    for y in (.02, 2.7, 5.2):
        bits.box((2 * W, .0028, .003), (0, y * k, -D - .0018), "#bd9666")
    for x in (-4.6, -2, 1.4, 4.6):
        bits.rod((x * k, 3.9 * k, -D - .002), (x * k, 0, -D - 2.2 * k), .0019, "#c9a271", 4)
        bits.rod((x * k, .2 * k, -D - .002), (x * k, .2 * k, -D - 2 * k), .0016, "#c9a271", 4)
        bits.box((.005, .006, .008), (x * k, -.001, -D - 2.3 * k), "#c9a271")


def ground():
    """The table, its turf and streets, and everything small in the yards."""
    def at(x, z, y=0.0): return (x * k, TOP + y, z * k)
    made = [box((1.96, .035, 1.5), (0, .765, 0), "#ffffff", r=.008), box((1.99, .016, 1.53), (0, .752, 0), "#ffffff", r=.006)]
    made += [box((1.8, .09, .022), (0, .665, s * .66), "#ffffff", r=.003, steps=1) for s in (-1, 1)] + [box((.022, .09, 1.3), (s * .9, .665, 0), "#ffffff", r=.003, steps=1) for s in (-1, 1)]
    for sx in (-1, 1):
        for sz in (-1, 1):
            made.append(loft([ring(.036, .036, .005, 0, sx * .9, sz * .66, 2), ring(.034, .034, .005, .1, sx * .9, sz * .66, 2), ring(.05, .05, .007, .56, sx * .9, sz * .66, 2), ring(.066, .066, .008, .575, sx * .9, sz * .66, 2), ring(.066, .066, .008, .752, sx * .9, sz * .66, 2)], "#ffffff"))
        made.append(box((.05, .03, 1.28), (sx * .9, .16, 0), "#ffffff", r=.005))
    made = [wood(one, WALNUT) for one in made]
    made += [box((1.9, .018, .018), (0, .797, s * .712), "#c9a254 r0.5", r=.003, steps=1) for s in (-1, 1)] + [box((.018, .018, 1.424), (s * .942, .797, 0), "#c9a254 r0.5", r=.003, steps=1) for s in (-1, 1)]
    # Turf of flock, thin in places and mown in stripes.
    turf = sheet((1.87, 1.41), "#ffffff r0.9", (0, .8052, 0), parts=(96, 72))
    rumple(turf, .0012, .05, 3)
    rumple(turf, .0011, .011, 5)
    cloth(turf, "#ffffff", 1.4)
    fair, deep, dry = (Vector(kit._linear(c)) for c in ("#7fae52", "#4f8637", "#9a9a58"))

    def grass(p, c):
        broad, fine = noise.noise(p / .11), noise.noise(p / .009)
        stripe = .5 + .5 * math.tanh(6 * math.sin(p.x * 95))
        return fair.lerp(deep, min(1, max(0, .42 + .3 * broad + .45 * fine + .16 * stripe))).lerp(dry, max(0, noise.noise(p / .07 + Vector((9, 0, 4))) - .28) * 1.2)
    made.append(tint(turf, grass))

    def grain(p, c): return c * (.86 + .24 * (.5 + .5 * noise.noise(p / .0035)) + .12 * noise.noise(p / .03))
    # The street with its curb, and the center line.
    def round_(outline, finish): return lathe(outline, finish, at(-.4, 7.9), sides=56)
    street = [round_([(3.72 * k, -.002), (3.72 * k, .0062), (3.68 * k, .0068), (3.58 * k, .0068), (3.54 * k, .006), (3.54 * k, .002)], WALK)]
    road = round_([(3.55 * k, .0036), (3 * k, .0044), (2 * k, .005), (1 * k, .0052), (0, .0053)], ASPHALT)
    street += [box((.18 * k, .0085, 4.4 * k), at(.3 + s * 2.3, 13.2, -.0018), WALK, r=.0012, steps=1) for s in (-1, 1)]
    lane = sheet((4.42 * k, 4.6 * k), ASPHALT, at(.3, 13.1, .0044), parts=(12, 12))
    made += [tint(one, grain) for one in (*street, road, lane)]
    bits = Bits()
    for i in range(4):
        bits.box((.11 * k, .0006, .6 * k), at(.3, 11.6 + 1.05 * i, .0044), "#e9d27a")
    bits.rod(at(-.4, 7.9, .0045), at(-.4, 7.9, .0058), .3 * k, "#6b6660", 14)  # A manhole.
    for i in range(7):
        bits.box((.5 * k, .0007, .02 * k), at(-.4, 7.68 + .073 * i, .0056), "#3c3a38")

    def slabs(x0, z0, x1, z1, step=.8, tone=WALK, high=.006):
        """A walk of separate slabs."""
        nx, nz = max(1, round((x1 - x0) / step)), max(1, round((z1 - z0) / step))
        w, d = (x1 - x0) / nx, (z1 - z0) / nz
        for i in range(nx):
            for j in range(nz):
                bits.box((w * k - .0009, high, d * k - .0009), at(x0 + (i + .5) * w, z0 + (j + .5) * d, -.0014 + .0004 * ((i * 3 + j * 5) % 3)), Vector(kit._linear(tone.split()[0])) * (.92 + .05 * ((i * 7 + j * 3) % 4)))
    slabs(-11 + 1.7, 7.6, -3.9, 8.4)
    slabs(3.1, 8.6, 11 - 1.7, 9.4)
    slabs(2.3, 2.95, 3.2, 4.6)
    slabs(-6.1, 2.95, -3.1, 5.4, 1.5)
    slabs(-3.1, 4.0, 2.3, 4.7, .75)

    def pickets(x0, z0, x1, z1):
        long = math.dist((x0, z0), (x1, z1))
        ux, uz = (x1 - x0) / long, (z1 - z0) / long
        n = round(long / .19)
        for i in range(n + 1):
            x, z = x0 + ux * long * i / n, z0 + uz * long * i / n
            post = i % 10 == 0
            size, high = (.0042 if post else .0052), (1.08 if post else .92) * k
            thin = size if post else .0014
            bits.box((size if ux else thin, high, thin if ux else size), at(x, z), TRIM)
            if not post:
                w, t = (size / 2, thin / 2) if ux else (thin / 2, size / 2)
                base = [(x * k + sx * w, TOP + high, z * k + sz * t) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                bits.solid([*base, (x * k, TOP + high + .003, z * k)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], TRIM)
        for y in (.25, .7):
            bits.box((max(long * abs(ux) * k, .002), .07 * k, max(long * abs(uz) * k, .002)), (((x0 + x1) / 2) * k + (.0014 if uz else 0), TOP + y * k, ((z0 + z1) / 2) * k + (.0014 if ux else 0)), TRIM)
    for run in ((-11, -4.4, -11, 1.4), (-19.6, -10.6, -14.8, -10.6), (-14.8, -14.9, -14.8, -10.6)): pickets(*run)

    for x, z in ((-4.75, 5.2), (4.9, 11.6), (-6.4, -9.1), (9.2, -9.2)):  # Lamps.
        made += [lathe([(.0044, 0), (.0044, .004), (.0026, .008), (.0017, .012), (.0015, 2.75 * k), (.0024, 2.8 * k), (.0036, 2.86 * k), (.0036, 2.88 * k)], IRON, at(x, z), sides=8),
            lathe([(.0036, 0), (.0056, .013), (0, .0132)], "#fff2d8 r0.3", at(x, z, 2.88 * k), sides=6), lathe([(.0052, .012), (.0074, .013), (.0045, .0185), (.0016, .0205), (.0014, .023), (0, .0245)], IRON, at(x, z, 2.88 * k), sides=6)]
    for x, z, yaw in ((2.75, 3.4, 0), (-5.55, 9.15, 90), (5.3, 7.85, 270), (3.4, -8.95, 0)):  # Mailboxes.
        turn = about("Y", yaw)
        def put(size, p, color): bits.box(size, Vector(at(x, z)) + turn @ Vector(p), color, turn)
        put((.0036, .05, .0036), (0, 0, 0), TRIM)
        made.append(cut_out([(-.0052, 0), (.0052, 0), (.0052, .006), (.0044, .0092), (.0022, .0112), (0, .0118), (-.0022, .0112), (-.0044, .0092), (-.0052, .006)], .021, "#56606a r0.3", at(x, z, .05), (0, yaw, 0)))
        put((.0011, .0085, .0011), (.006, .054, -.003), "#c03a2c")
        put((.0011, .0034, .0052), (.006, .0605, -.001), "#c03a2c")
    # A sign on the lawn.
    turn = about("Y", 100)
    base = Vector(at(-6.6, 6.5))
    for size, p, color in (((.0035, .07, .0035), (-.016, 0, 0), TRIM), ((.046, .0035, .0032), (.004, .0605, 0), TRIM), ((.034, .027, .0016), (.006, .03, 0), "#f4f0e2"), ((.027, .0052, .0022), (.006, .046, 0), "#8c2f2b"), ((.022, .003, .0022), (.006, .0395, 0), "#2b2d33"), ((.018, .0022, .0022), (.006, .035, 0), "#2b2d33"), ((.0006, .004, .0006), (-.006, .0567, 0), "#6b6b6b"), ((.0006, .004, .0006), (.018, .0567, 0), "#6b6b6b")):
        bits.box(size, base + turn @ Vector(p), color, turn)
    # The swings.
    turn = about("Y", 30)
    def swing(p): return tuple(Vector(at(-12.6, -12.2)) + turn @ Vector(p))
    for e in (-1, 1):
        for s in (-1, 1):
            bits.rod(swing((e * .062, 0, s * .036)), swing((e * .055, .098, 0)), .0021, "#c0483a", 6)
        bits.rod(swing((e * .0595, .04, -.022)), swing((e * .0595, .04, .022)), .0014, "#c0483a", 6)
        for q in (-1, 1):
            bits.rod(swing((e * .024 + q * .0085, .098, 0)), swing((e * .024 + q * .0085, .026, .012 * e)), .0006, "#b9bcc0", 4)
        bits.box((.021, .0022, .009), swing((e * .024, .024, .012 * e)), "#3f6fa3", turn)
    bits.rod(swing((-.06, .098, 0)), swing((.06, .098, 0)), .0024, "#c0483a", 6)
    # The clothesline with the day's wash.
    wash = at(-13.4, -5.9)
    bits.rod(wash, tuple(Vector(wash) + Vector((0, 2.0 * k, 0))), .0017, "#b9bcc0", 6)
    for i in range(4):
        a = math.tau * i / 4
        end = Vector((math.sin(a) * 1.4 * k, 2.0 * k, math.cos(a) * 1.4 * k))
        bits.rod(tuple(Vector(wash) + Vector((0, 1.55 * k, 0))), tuple(Vector(wash) + end), .0009, "#b9bcc0", 4)
        for q in (.5, .75, 1):
            nxt = Vector((math.sin(a + math.tau / 4) * 1.4 * k * q, 0, math.cos(a + math.tau / 4) * 1.4 * k * q))
            bits.rod(tuple(Vector(wash) + Vector((end.x * q, 1.93 * k, end.z * q))), tuple(Vector(wash) + nxt + Vector((0, 1.93 * k, 0))), .0004, "#e8ece8", 3)
    linen = []
    for i, (t, w, h, color) in enumerate(((.14, .02, .034, "#f1efe8"), (.45, .024, .03, "#a9c0d9"), (.8, .018, .026, "#e8b8b4"), (.3, .026, .036, "#f1efe8"), (.68, .02, .022, "#edd277"))):
        a, b = (Vector((1.4 * k, 0, 0)), Vector((0, 0, 1.4 * k))) if i < 3 else (Vector((0, 0, 1.4 * k)), Vector((-1.4 * k, 0, 0)))
        p = Vector(wash) + a.lerp(b, t) + Vector((0, 1.93 * k - h, 0))
        yaw = math.degrees(math.atan2(-(b - a).z, (b - a).x))
        one = cut_out([(-w / 2 + w * j / 10, 0) for j in range(11)] + [(w / 2 - w * j / 10, h) for j in range(11)], .0006, color + " r0.9", tuple(p), (0, yaw, 0))
        bend(one, lambda q, h=h, i=i: Vector((q.x, q.y, q.z + .0022 * math.sin(q.x * 620 + i) * (1 - q.y / h))))
        linen.append(one)
    made += linen
    # The dog's house.
    spot, turn = Vector(at(-17.9, -13.6)), about("Y", 20)
    bits.box((.036, .03, .042), spot, "#b8453a", turn)
    bits.box((.017, .022, .0432), spot + turn @ Vector((0, .0008, .0004)), "#1f1a18", turn)
    bits.solid([tuple(spot + turn @ Vector(p)) for p in ((-.018, .03, .021), (.018, .03, .021), (0, .046, .021), (-.018, .03, -.021), (.018, .03, -.021), (0, .046, -.021))], [(0, 1, 2), (3, 5, 4), (0, 2, 5, 3), (1, 4, 5, 2)], "#b8453a")
    for s in (-1, 1):
        for i in range(4):
            bits.box((.0078, .0016, .051), spot + turn @ Vector((s * (.0195 - .0056 * i), .028 + .0051 * i, 0)), "#5d5a62" if i % 2 else "#6d6a72", turn @ about("Z", -s * 42))
    # The house that is still bare studs.
    def stud(size, x, y, z, color="#d0ab78"): bits.box(tuple(v * k for v in size), at(11 + z, -2.1 + x, y * k), color)
    slab = (5.2, 4.2)
    stud((slab[1] + .3, .1, slab[0] + .3), 0, 0, 0, "#b9b6ae")
    for y in (.1, 2.5, 2.58):
        for s in (-1, 1):
            stud((.1, .08, slab[0]), 0, y, s * slab[1] / 2)
            stud((slab[1], .08, .1), s * slab[0] / 2, y, 0)
    for s in (-1, 1):
        for i in range(12):
            stud((.09, 2.4, .05), -slab[0] / 2 + slab[0] * i / 11, .12, s * slab[1] / 2, ("#d0ab78", "#c49c68", "#dab98a")[i % 3])
        for i in range(1, 9):
            stud((.05, 2.4, .09), s * slab[0] / 2, .12, -slab[1] / 2 + slab[1] * i / 9, ("#c49c68", "#dab98a", "#d0ab78")[i % 3])
    for i in range(9):
        x = -2.1 + (-slab[0] / 2 + slab[0] * i / 8)
        for s in (-1, 1):
            bits.rod(at(11 + s * (slab[1] / 2 + .3), x, 2.55 * k), at(11, x, 4.0 * k), .0017, "#d0ab78", 4)
        bits.rod(at(11 - slab[1] / 2, x, 2.64 * k), at(11 + slab[1] / 2, x, 2.64 * k), .0015, "#c49c68", 4)
    bits.rod(at(11, -2.1 - slab[0] / 2, 4 * k), at(11, -2.1 + slab[0] / 2, 4 * k), .0021, "#c49c68", 4)
    for i in range(5):  # Boards waiting beside it.
        bits.box((.09, .0022, .0058), at(12.9 - .02 * i, 1.6 + .02 * (i % 2), .0024 * i - .0003), ("#d0ab78", "#dab98a")[i % 2], about("Y", 3 * (i % 3)))
    # The lemonade stand on the corner.
    lemon = next(((p["at"], p.get("yaw", 0)) for p in PLACES if p["kind"] == "suburb_lemonade"), None)
    if lemon:
        spot, turn = Vector(at(*lemon[0])), about("Y", lemon[1])
        for size, p, color in (((.058, .034, .02), (0, 0, 0), "#edd277"), ((.061, .0018, .024), (0, .034, 0), "#f2ecdb"), ((.061, .006, .0006), (0, .029, .0122), "#b8453a"), ((.0024, .072, .0024), (-.028, 0, .012), "#c9a271"), ((.0024, .072, .0024), (.028, 0, .012), "#c9a271"), ((.062, .0135, .0014), (0, .058, .0138), "#edd277"), ((.043, .0045, .0018), (0, .0625, .0141), "#b8453a"), ((.005, .008, .005), (0, .0358, 0), "#f0d75a")):
            bits.box(size, spot + turn @ Vector(p), color, turn)
    greens = ("#3f7431", "#4a8238", "#366829", "#56903f")
    for a, z in ((-1, 4.4), (-1, 6.6), (-1, 10.4), (-1, 12.6), (1, 4.4), (1, 6.4), (1, 10.6), (1, 12.6)):  # Hedges.
        made += leafy([(a * 10.5 * k, TOP + .012, (z - .5 + .33 * i) * k, .0135) for i in range(4)], greens, .0042, 42, int(z * 3))
    rng = np.random.default_rng(4)
    flowers = Bits()  # Flower beds under the office's porch and along the walks.
    for x0, x1, z in ((-1.7, 1.8, 3.32), (4.4, 7.2, 3.32), (-9.2, -6.2, 8.75), (-9.2, -6.2, 7.25), (6.2, 9.2, 9.75), (6.2, 9.2, 8.25)):
        flowers.box(((x1 - x0) * k, .0024, .3 * k), at((x0 + x1) / 2, z, -.0004), "#5a4632")
        for i in range(int((x1 - x0) * 9)):
            x, q = x0 + (x1 - x0) * rng.random(), z + .26 * (rng.random() - .5)
            high = .004 + .005 * rng.random()
            flowers.box((.0034, high, .0034), at(x, q), greens[i % 4], about("Y", 90 * rng.random()))
            flowers.box((.003, .0022, .003), at(x, q, high), ("#d8483c", "#f0cf4a", "#f3f0e7", "#c86fa8")[int(rng.random() * 4)], about("Y", 90 * rng.random()))
    return shade([*made, bits.made("#ffffff r0.5"), flowers.made()], .03, .5)


def person():
    """The little figure in red: a turned peg with arms, in a coat."""
    red = "#c8322a r0.3"
    got = [lathe([(0, 0), (.0135, 0), (.0142, .0012), (.0135, .0026), (.0075, .0034), (0, .0036)], "#2b2d33 r0.3", sides=24),
        *[loft([oval(w, d, y, s * .0034, z, 12) for y, w, d, z in ((.0034, .0062, .0115, .0015), (.0052, .0062, .0105, .001), (.0066, .0044, .005, -.001), (.018, .0052, .0058, 0), (.0285, .0068, .0074, 0))], "#3a4a66 r0.5", low=True, high=True, crease=70) for s in (-1, 1)],
        loft([oval(w, d, y, 0, 0, 20) for y, w, d in ((.0225, .0172, .0132), (.024, .0178, .0138), (.032, .0146, .0112), (.04, .0166, .0118), (.0455, .0176, .0112), (.0482, .0135, .0095), (.0496, .0065, .006))], red, low=True, high=True, crease=70),
        *[tube([(s * .0082, .0455, 0), (s * .0112, .039, .0006), (s * .0118, .0322, .0018), (s * .0108, .0268, .0042)], .0026, red, sides=9, smooth=3) for s in (-1, 1)],
        *[lathe([(0, -.0022), (.0018, -.0013), (.0022, 0), (.0018, .0013), (0, .0022)], "#e0b090 r0.5", (s * .0106, .0252, .005), sides=9, crease=90) for s in (-1, 1)],
        lathe([(0, .049), (.0028, .0495), (.0028, .051), (.005, .0535), (.0062, .0572), (.006, .061), (.0042, .0642), (0, .0656)], "#e0b090 r0.5", sides=18, crease=90),
        lathe([(.0066, .0592), (.0092, .0596), (.0094, .0602), (.0066, .0608), (.0064, .0635), (.0052, .067), (0, .0678)], red, (0, 0, -.0002), sides=20, crease=50)]
    return shade(got, .008, .45)


PLACES = []


def build(places):
    """Every node of the model. `places` is the floor's list of props."""
    PLACES[:] = places
    out = {"table": ground()}
    out["walls_two"], out["house_two"] = house(9.8, 8.4, .075, "#59463f", hollis)
    out["walls_four"], out["house_four"] = house(14.4, 7.5, .075, None, office)
    out["walls_ten"], out["house_ten"] = house(9.8, 1.0, .03, "#4a5670", ten, base=False)
    clumps = [(0, .128, 0, .036), (.026, .112, .012, .026), (-.025, .116, .016, .027), (.004, .108, -.029, .026), (-.012, .152, -.006, .025), (.014, .148, .008, .022), (-.022, .102, -.018, .02)]
    trunk = [tube([(0, 0, 0), (.0015, .03, .001), (.0005, .07, 0), (0, .115, 0)], .0045, "#6a4e36 r0.9", sides=8), lathe([(.0085, 0), (.0055, .004), (.0044, .01)], "#6a4e36 r0.9", sides=8)]
    trunk += [tube([(0, .055 + .008 * i, 0), (.012 * math.cos(a), .078 + .008 * i, .012 * math.sin(a)), (.023 * math.cos(a), .105, .023 * math.sin(a))], .0021, "#6a4e36 r0.9", sides=5) for i, a in enumerate((.5, 2.6, 4.7))]
    out["tree"] = shade([*leafy(clumps, ("#4f8a3c", "#467e35", "#5f9846", "#6fa552"), .0062, 130, 2), *trunk], .03, .5)
    out["figure"] = person()
    return out
