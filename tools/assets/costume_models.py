#!/usr/bin/env python3
"""Shapes what a wardrobe is full of: wigs, the canvas heads they stand on, heeled shoes.

  tools/assets/costume_models.py [NAME...]    Makes all of it, or some, as art/models/costume_NAME/

The hair and the leather are white with a roughness of 0.31, for TintedModel to color. A wig's
origin is the middle of the head, which faces +Z. The colors are in the points; there are no pictures.
"""
from food_models import *

COSTUME = {}
SHELL = 0.31
HEAD = (0.078, 0.114, 0.094)


def costume(description):
    def keep(make):
        COSTUME[make.__name__] = (make, description)
        return make
    return keep


def turned(a):
    """How far the angle `a` is from the face, from 0 to 1 at the back."""
    return abs((a + math.pi) % math.tau - math.pi) / math.pi


def wig(hem, far, sweep=lambda a, y: 0.0, columns=52, rows=15, strand=0.004, fine=13, tall=1.0, seed=0, extra=None):
    """Hair combed from the crown down to `hem(a)`, `far(a, y, t)` off the head. The angle `a` is 0 at the face."""
    rx, ry, rz = (q + 0.004 for q in HEAD)
    points, faces, colors = [], [], []
    ways = [math.tau * i / columns for i in range(columns)]
    for j in range(rows + 1):
        for a in ways:
            low = hem(a)
            end = math.acos(max(-0.0, min(0.95, low / ry))) if low > 0 else math.pi / 2
            drop = max(0.0, -low)
            whole = end * 0.1 + drop
            t = j / rows
            s = t * whole
            phi = min(s / 0.1, end)
            y = ry * math.cos(phi) if s <= end * 0.1 else -(s - end * 0.1)
            b = a + sweep(a, y) * math.sin(min(phi * 1.5, math.pi / 2))
            lock = noise.noise(Vector((math.sin(a) * fine / 3, math.cos(a) * fine / 3, y * 5 + seed)))
            thin = noise.noise(Vector((math.sin(a) * fine, math.cos(a) * fine, y * 9 + seed)))
            out = far(a, y, t) + strand * lock * min(1, phi * 1.2)
            r = math.sin(phi) ** 0.74 # Rounder on top than an egg.
            up = y * (tall if y > 0 else 1) + out * math.cos(phi)
            points.append(((rx * r + out * r) * math.sin(b), up, (rz * r + out * r) * math.cos(b) - 0.008))
            colors.append(0.7 + 0.55 * lock + 1.1 * thin)
    for i in range(columns): # The hem turns in under itself, and is dark there.
        x, y, z = points[rows * columns + i]
        points.append((x * 0.86, y + 0.006, (z + 0.008) * 0.86 - 0.008))
        colors.append(0.12)
    count = rows + 2
    for j in range(count - 1):
        for i in range(columns):
            n = (i + 1) % columns
            faces.append((j * columns + i, (j + 1) * columns + i, (j + 1) * columns + n, j * columns + n))
    it = mesh(points, faces, "hair", 80)
    shades = {tuple(round_(q, 5) for q in p): c for p, c in zip(points, colors)}
    data = it.data
    data.update()
    kinds = [shades.get(tuple(round_(q, 5) for q in v.co), 0.7) for v in data.vertices]
    order = iter(kinds)
    tint(it, lambda p, n: [min(1.0, max(0.1, next(order)))] * 3, SHELL)
    return it


def curl(at, long, wide, turn, turns=1.6):
    """A roller curl lying along x: a rolled strip."""
    def point(j, i):
        a = math.tau * turns * j
        r = wide / 2 * (0.35 + 0.65 * j)
        return ((i - 0.5) * long * (0.8 + 0.2 * j), r * math.sin(a), r * math.cos(a))
    it = skin(13, 3, point, False)
    tint(it, lambda p, n: [0.45 + 0.5 * step(0.2, 1.0, math.hypot(p.y, p.z) / (wide / 2)) + 0.12 * math.sin(p.x * 900)] * 3, SHELL)
    return place(it, at, turn)


@costume("A bobbed wig with a fringe, to color")
def wig_bob():
    def hem(a):
        f = turned(a)
        return 0.062 - 0.2 * step(0.23, 0.31, f) + 0.02 * step(0.6, 1, f)
    wig(hem, lambda a, y, t: 0.011 + 0.02 * step(0.05, -0.09, y) * step(0.2, 0.5, turned(a)) - 0.012 * step(-0.11, -0.14, y), seed=1)


@costume("A wavy wig, parted at the side, to color")
def wig_wave():
    def hem(a):
        f = turned(a - 0.12)
        return 0.088 - 0.28 * step(0.1, 0.34, f)
    def far(a, y, t):
        return 0.014 + 0.018 * step(0.06, -0.12, y) + 0.0085 * math.sin(y * 78 + 0.8 * math.sin(2 * a)) * step(0.09, 0.02, y)
    wig(hem, far, lambda a, y: 0.12 * math.sin(y * 78 + 1.2), rows=24, columns=48, strand=0.006, seed=2)


@costume("A set and curled wig, to color")
def wig_set():
    def hem(a):
        return 0.085 - 0.135 * step(0.16, 0.36, turned(a)) - 0.03 * step(0.6, 1, turned(a))
    wig(hem, lambda a, y, t: 0.006, columns=30, rows=8, seed=3)
    for row, (up, n, wide, lift) in enumerate(((0.128, 1, 0.044, 0), (0.108, 6, 0.042, 0), (0.07, 9, 0.042, 0.5), (0.025, 9, 0.04, 0), (-0.022, 8, 0.038, 0.5), (-0.06, 6, 0.036, 0))):
        for i in range(n):
            if n == 1:
                a, r = 0, 0
            elif up > 0.06:
                a, r = math.tau * (i + lift) / n, math.sqrt(max(0, 1 - (up / 0.128) ** 2))
            else: # Not over the face.
                a, r = 1.05 + (math.tau - 2.1) * i / (n - 1), math.sqrt(1 - (up / 0.128) ** 2)
            curl(((HEAD[0] + 0.012) * r * math.sin(a), up, (HEAD[2] + 0.012) * r * math.cos(a) - 0.008), 0.05, wide, (R(-10, 10) + 30, math.degrees(a) + R(-14, 14), R(-9, 9)))


@costume("A long straight wig with a straight fringe, to color")
def wig_fringe():
    def hem(a):
        return 0.04 - 0.29 * step(0.24, 0.3, turned(a))
    wig(hem, lambda a, y, t: 0.01 + 0.012 * step(0.05, -0.06, y) * step(0.2, 0.4, turned(a)), columns=60, rows=16, strand=0.0035, fine=19, seed=4)


@costume("A beehive wig, to color")
def wig_beehive():
    def hem(a):
        return 0.082 - 0.12 * step(0.14, 0.38, turned(a)) - 0.05 * step(0.55, 1, turned(a))
    wig(hem, lambda a, y, t: 0.012 + 0.03 * step(0.0, 0.09, y) * (1 - 0.35 * step(0.1, 0.118, y)), lambda a, y: 9 * y, columns=52, rows=22, strand=0.007, fine=9, tall=1.95, seed=5)


@costume("A wig with a flip at its ends, to color")
def wig_flip():
    def hem(a):
        return 0.07 - 0.2 * step(0.2, 0.34, turned(a))
    def far(a, y, t):
        side = step(0.18, 0.4, turned(a))
        return 0.022 + 0.014 * step(0.02, 0.1, y) + side * (0.012 * step(0.03, -0.05, y) - 0.014 * step(-0.02, -0.08, y) + 0.062 * step(-0.085, -0.135, y) ** 1.5)
    wig(hem, far, columns=54, rows=20, strand=0.005, tall=1.1, seed=6)


@costume("A round bubble wig, to color")
def wig_bubble():
    def hem(a):
        return 0.066 - 0.14 * step(0.17, 0.36, turned(a))
    wig(hem, lambda a, y, t: 0.044 - 0.03 * step(0.86, 1.0, t) - 0.008 * step(0.2, 0.0, turned(a)), columns=52, rows=17, strand=0.007, fine=8, seed=7)


@costume("A canvas head and neck for wigs, facing +Z. The origin is the middle of the head")
def head():
    canvas = mottled("#cfc4ac", "#e0d6c0", 0.012, 3)

    def face(way):
        x, y, z = way
        far = 1.0
        if z > 0:
            bump = lambda cx, cy, wide, high, q: q * math.exp(-((x - cx) / wide) ** 2 - ((y - cy) / high) ** 2) * step(0, 0.4, z)
            far += bump(0, -0.12, 0.09, 0.2, 0.17) + bump(0, -0.22, 0.15, 0.08, 0.07) # The nose
            far += sum(bump(side * 0.36, 0.1, 0.2, 0.13, -0.085) + bump(side * 0.5, -0.22, 0.22, 0.2, 0.035) for side in (-1, 1)) # Eyes and cheeks
            far += bump(0, 0.26, 0.6, 0.12, 0.035) + bump(0, -0.5, 0.25, 0.07, 0.06) + bump(0, -0.62, 0.2, 0.05, 0.045) + bump(0, -0.85, 0.3, 0.16, 0.07)
        if y < -0.1:
            far *= 1 - 0.1 * step(0.35, 1.0, abs(x)) * step(-0.1, -0.8, y)
        return far
    it = ball([2 * q for q in HEAD], (0, 0, 0), 32, 24, change=face)
    tint(it, canvas, 0.95)
    tint(lathe([(0.0, -0.148), (0.05, -0.148), (0.053, -0.142), (0.046, -0.12), (0.043, -0.09), (0.047, -0.05)], (0, 0, -0.014), 18), canvas, 0.95)
    for x in (0,): # The seam from the crown to the back of the neck.
        tint(tube([(x, 0.1142 * math.cos(q) + 0.0006, -0.0946 * math.sin(q)) for q in (0.0, 0.35, 0.7, 1.05, 1.4, 1.75, 2.1)], 0.0011, 4), "#a79f8d", 0.9)


def upper(zs, sole, wide, wall, closed, half, color, rough, thick, inside):
    """A shoe's leather, from its heel to its toe at each of `zs`."""
    stations = len(zs) - 1
    points, faces, shades = [], [], []
    across = 2 * half + 1
    for layer in (0, 1): # Outside, then inside.
        for z in zs:
            w, s, h, c = max(0.0006, wide(z) - layer * thick), sole(z) + layer * thick, wall(z) - layer * (0.0004 + 1.3 * thick * closed(z)), closed(z)
            for i in range(across):
                u = abs(i - half) / half # 0 under the foot, 1 at the rim.
                side = 1 if i >= half else -1
                if u <= 0.4:
                    x, y = w * u / 0.4 * 0.94, 0
                else:
                    v = (u - 0.4) / 0.6
                    arch = math.pi / 2 * v
                    x = w * ((1 - c) * (1 - 0.06 * v) + c * math.cos(arch))
                    y = h * ((1 - c) * v + c * math.sin(arch))
                points.append((side * x, s + y, z))
                shades.append(layer)
    row = lambda layer, j: (layer * (stations + 1) + j) * across
    for j in range(stations):
        for i in range(across - 1):
            a, b_ = row(0, j) + i, row(0, j + 1) + i
            faces.append((a, a + 1, b_ + 1, b_))
            if closed(zs[j]) < 0.99:
                a, b_ = row(1, j) + i, row(1, j + 1) + i
                faces.append((a, b_, b_ + 1, a + 1))
        if closed(zs[j]) < 0.99:
            for i in (0, across - 1): # The rim.
                q = (row(0, j) + i, row(0, j + 1) + i, row(1, j + 1) + i, row(1, j) + i)
                faces.append(q if i == 0 else q[::-1])
    it = mesh(points, faces, "pump", 60)
    order = iter([color if rgb(color) and not layer else inside for layer in shades]) if len(it.data.vertices) == len(points) else None
    tint(it, (lambda p, n: next(order)) if order else color, rough)
    return it


def pump(at=(0, 0, 0), yaw=0, color="#ffffff", stations=13, half=6, rough=SHELL, thick=0.0025, inside="#c9a27a"):
    """A pointed shoe with a high heel, 0.24 long, its toe toward +Z."""
    def sole(z): # How high the sole is.
        return 0.004 + 0.078 * step(0.035, -0.075, z) + 0.006 * step(0.08, 0.12, z)

    def wide(z):
        q = (z + 0.12) / 0.24
        ends = min(1, math.sqrt(max(0, q / 0.09))) * math.sqrt(max(0.0, min(1, (1 - q) / 0.3)))
        return (0.022 + 0.014 * math.exp(-((q - 0.68) / 0.2) ** 2) + 0.004 * math.exp(-((q - 0.12) / 0.12) ** 2)) * ends + 0.0008

    def wall(z): # How high the leather stands off the sole.
        return 0.052 * step(-0.02, -0.115, z) + 0.017 + 0.02 * step(0.035, 0.07, z) - 0.028 * step(0.075, 0.12, z)

    def closed(z): # 0 where the foot goes in, 1 over the toes.
        return step(0.022, 0.066, z)
    zs = [-0.12, -0.116, -0.105, -0.085, -0.06, -0.035, -0.01, 0.01, 0.022, 0.029, 0.036, 0.043, 0.05, 0.057, 0.066, 0.085, 0.1, 0.112, 0.12]
    zs = zs if stations > 10 else [-0.12, -0.112, -0.085, -0.035, 0.01, 0.03, 0.045, 0.066, 0.095, 0.12]
    stations = len(zs) - 1
    it = upper(zs, sole, wide, wall, closed, half, color, rough, thick, inside)
    heel = skin(4, 8, lambda j, i: (
        -(0.0195 - 0.0135 * j ** 0.6) * math.sin(math.tau * i), sole(-0.092) * (1 - j) + 0.004 * (1 - j),
        -0.094 - 0.008 * j + (0.0215 - 0.0155 * j ** 0.6) * math.cos(math.tau * i)))
    tint(heel, lambda p, n: color if p.y > 0.006 else "#2a211c", rough)
    for part in (it, heel):
        place(part, at, (0, yaw, 0))


@costume("A heeled shoe, to color, 0.24 long with its toe at +Z")
def pump_shoe():
    pump()


@costume("A laced leather shoe, to color, 0.27 long with its toe at +Z")
def oxford():
    zs = [-0.13, -0.127, -0.118, -0.1, -0.075, -0.05, -0.025, -0.012, -0.004, 0.004, 0.012, 0.021, 0.03, 0.05, 0.075, 0.1, 0.12, 0.13, 0.135, 0.138]

    def sole(z):
        return 0.008 + 0.016 * step(-0.025, -0.055, z) + 0.006 * step(0.09, 0.138, z)

    def wide(z):
        q = (z + 0.13) / 0.268
        ends = min(1, math.sqrt(max(0, q / 0.13))) * math.sqrt(max(0.0, min(1, 1 - max(0, (q - 0.72) / 0.28) ** 2.2)))
        return (0.027 + 0.014 * math.exp(-((q - 0.68) / 0.2) ** 2) + 0.004 * math.exp(-((q - 0.12) / 0.15) ** 2)) * ends + 0.0008

    def wall(z):
        high = 0.042 + 0.016 * step(0.03, -0.02, z) - 0.008 * math.exp(-((z + 0.07) / 0.03) ** 2) - 0.014 * step(0.05, 0.13, z)
        return high * math.sqrt(max(0.02, 1 - max(0, (z - 0.108) / 0.0302) ** 2))
    upper(zs, sole, wide, wall, lambda z: step(-0.014, 0.03, z), 8, "#ffffff", SHELL, 0.003, "#8a6a4c")
    for low, high, start_, end, out in ((0, 0.0085, -0.133, 0.141, 0.004), (-0.001, 0.0245, -0.133, -0.045, 0.003)): # Sole and heel
        def rim(j, i, low=low, high=high, start_=start_, end=end, out=out):
            i = 1 - i
            half_way = i * 2 if i < 0.5 else 2 - i * 2
            z = start_ + (end - start_) * (0.5 - 0.5 * math.cos(math.pi * half_way))
            lift = 0.006 * step(0.09, 0.138, z) + (0.0155 * step(-0.025, -0.055, z) if end > 0 else 0)
            return ((1 if i < 0.5 else -1) * (wide(max(-0.1295, min(0.1375, z))) + (out if 0.002 < half_way < 0.998 else 0)), lift + (low if j == 0 else high), z)
        tint(skin(1, 32, rim), "#1b1512", 0.6)
        ring = [rim(0, i / 32) for i in range(32)]
        tint(mesh(ring, [tuple(range(32))], "under"), "#1b1512", 0.6)
    def tongue(j, i):
        z = 0.032 - 0.062 * j
        x = (i - 0.5) * 2
        return (x * (0.012 + 0.008 * j), sole(z) + wall(z) - 0.0045 + 0.007 * j - 0.005 * x * x, z)
    tint(skin(5, 4, tongue, False), "#e8e8e8", SHELL)
    for k in range(4): # Laces
        z = 0.002 + 0.0135 * k
        top = sole(z) + wall(z)
        tint(tube([(-0.017, top - 0.006, z + 0.002), (-0.006, top + 0.0015, z), (0.006, top + 0.0015, z), (0.017, top - 0.006, z + 0.002)], 0.0016, 5, steps=2), "#2a221e", 0.8)


@costume("Eighteen pairs of heeled shoes on a rack's three shelves, 0.3 apart")
def rack_shoes():
    colors = ("#d8a648", "#b41f35", "#c9cdd2", "#2b9189", "#22222c")
    for row in range(3):
        for i in range(6):
            for side in (-1, 1):
                pump((-0.8 + 0.32 * i + side * 0.045 + R(-0.006, 0.006), 0.3 * row, R(-0.012, 0.012)), side * 4 + R(-4, 4), colors[(i + row * 2) % 5], 9, 4, 0.28, inside="#b9936c")


@costume("A cocktail table's coral-banded cloth, 0.84 m across at the top")
def cloth_table():
    show_cloth(0.4, 12)


@costume("A banquette table's coral-banded cloth, 1.04 m across at the top")
def cloth_booth():
    show_cloth(0.5, 15)


def show_cloth(r, count):
    from table_cloths import folds
    top, drop = 0.741, 0.25
    rows = (0.0, 0.008, 0.03, 0.08, 0.15, 0.2, 0.204, 0.25)

    def side(j, i):
        a, down = -math.tau * i, rows[round_(j * (len(rows) - 1))]
        out = 0.006 * min(1, down / 0.008) + 0.045 * folds(a, count, r) * min(1, down / 0.2) ** 0.8
        return ((r + out) * math.sin(a), top - down, (r + out) * math.cos(a))
    tint(skin(len(rows) - 1, count * 7, side), lambda p, n: "#e5614d" if p.y < top - 0.202 else "#f3ecdd", 0.95)
    tint(skin(1, count * 7, lambda j, i: (r * (1 - j) * math.sin(math.tau * i), top, r * (1 - j) * math.cos(math.tau * i))), "#f3ecdd", 0.95)


if __name__ == "__main__":
    for name in sys.argv[1:] or COSTUME:
        function, about = COSTUME[name]
        start(sum(map(ord, name)))
        function()
        save("costume_" + name, about, made_by="tools/assets/costume_models.py")
