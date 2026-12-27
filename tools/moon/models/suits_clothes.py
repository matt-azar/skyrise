#!/usr/bin/env python3
"""Sews what the crew left on their hangers into art/models/moon_suitroom/clothes.glb.

  python3 tools/moon/models/suits_clothes.py [--look]

Two flight jackets, "jacket" and "jacket_2", and two cotton coveralls, "liner" and "liner_2". Each is thin cloth
that hangs from the hanger at the origin and faces +Z. Their colors only shade, because MoonSuitsModels dyes
them. Run apart.py on the file afterwards.
"""
from suits_kit import *

SEAM, PALE, DEEP = .50, 1.0, .10  # Shades of the cloth: a seam, what is laid on, and the inside.
SHOULDER = [(-.165, .212, .100), (-.12, .213, .092), (-.082, .206, .078), (-.058, .186, .064), (-.034, .142, .056), (-.014, .098, .053), (0, .072, .050)]


def rise(low, high, v):
    t = max(0.0, min(1.0, (v - low) / (high - low)))
    return t * t * (3 - 2 * t)


def sheet(rings, shades, closed=True, caps=()):
    """Cloth through rows of points, each with its shade. `caps` close the first or the last row."""
    n = len(rings[0])
    points = [tuple(p) for ring in rings for p in ring]
    faces = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(rings) - 1) for i in range(n if closed else n - 1)]
    faces += [tuple(range(n))[::-1]] * (0 in caps) + [tuple(range(len(points) - n, len(points)))] * (1 in caps)
    data = bpy.data.meshes.new("cloth")
    data.from_pydata([game(*p) for p in points], [], faces)
    thing = kit._add("cloth", data, C_ + "#ffffff")
    data = thing.data
    shade_of = [s for row in shades for s in (row if isinstance(row, (list, tuple)) else [row] * n)]
    layer = data.color_attributes["Color"]
    for corner in data.loops:
        c = shade_of[corner.vertex_index]
        layer.data[corner.index].color = (c, c, c, 1)
    return thing


class Trunk:
    """The cloth round the body. `rows` are (y, half width, half depth) from the hem up to the shoulders."""

    def __init__(self, rows, fold, waves, seed, around=36, gathers=()):
        self.rows, self.fold, self.waves, self.seed, self.around, self.gathers = rows + SHOULDER, fold, waves, seed, around, gathers

    def size(self, y):
        for (a, w, d), (b, w2, d2) in zip(self.rows, self.rows[1:]):
            if y <= b:
                t = max(0.0, (y - a) / (b - a))
                return w + (w2 - w) * t, d + (d2 - d) * t
        return self.rows[-1][1:]

    def wave(self, a, y):
        """Folds that fall from the shoulders and grow on the way down, and gathers beside a belt."""
        low = self.rows[0][0]
        hang = max(0.0, min(1.0, (-.14 - y) / (-.14 - low)))
        soft = math.sin(a * self.waves + self.seed + y * 1.1) + .45 * math.sin(a * (self.waves * 2 + 1) + self.seed * 2.3 - y * 2)
        out = self.fold * hang ** .7 * soft * (.75 + .25 * abs(math.sin(a)))
        for level, reach, much in self.gathers:
            near_ = math.exp(-((y - level) / reach) ** 2)
            out += much * near_ * math.sin(a * 17 + self.seed + 2 * math.sin(a * 3 + self.seed))
        # Two soft pulls run from each shoulder toward the middle of the chest.
        pull = math.sin((y + abs(math.sin(a)) * .10) * 42 + self.seed) * math.exp(-((y + .24) / .09) ** 2)
        return out + .0022 * pull * abs(math.sin(a * 2))

    def at(self, a, y, off=0.0):
        w, d = self.size(y)
        k = self.wave(a, y) + off
        s, c = math.sin(a), math.cos(a)
        # Flat in front and behind, so that it is a coat and not a barrel.
        return (math.copysign(abs(s) ** .9, s) * w + s * k, y, math.copysign(abs(c) ** .62, c) * d + c * k)

    def across(self, x, y):
        """The angle in front at which the cloth is `x` meters from the middle."""
        return math.copysign(math.asin(min(1.0, abs(x) / self.size(y)[0]) ** (1 / .9)), x)

    def front(self, x, y, off=0.0):
        return self.at(self.across(x, y), y, off)

    def shade(self, a, y):
        return .93 * (.64 + .36 * rise(-self.fold * 1.2, self.fold * .9, self.wave(a, y)))

    def cloth(self, low, step=.046, hem=True):
        ys = {r[0] for r in self.rows if r[0] >= low} | {low}
        count = round((SHOULDER[0][0] - low) / step)
        ys |= {y for y in (low + (SHOULDER[0][0] - low) * i / count for i in range(count)) if min(abs(y - known) for known in ys) > step * .6}
        ys = sorted(ys)
        angles = [math.tau * i / self.around for i in range(self.around)]
        rings, shades = [[self.at(a, y) for a in angles] for y in ys], [[self.shade(a, y) for a in angles] for y in ys]
        if hem:
            rings.insert(0, [(p[0] * .95, p[1] + .03, p[2] * .92) for p in rings[0]])
            shades.insert(0, DEEP)
        neck = [(p[0] * .93, p[1] - .004, p[2] * .93) for p in rings[-1]]
        return sheet(rings + [neck], shades + [DEEP], caps=(0, 1) if hem else (1,))

    def laid(self, spine, wide, off=.0035, shade_=PALE, thick=.0025, cut=1):
        """A piece sewn on the front along (x, y) places, `wide` to each side, with edges that turn in."""
        rows, edges = [], []
        for i, (x, y) in enumerate(spine):
            x0, y0 = spine[max(i - 1, 0)]
            x1, y1 = spine[min(i + 1, len(spine) - 1)]
            long = math.hypot(x1 - x0, y1 - y0)
            nx, ny = -(y1 - y0) / long, (x1 - x0) / long
            w = wide[i] if isinstance(wide, (list, tuple)) else wide
            row = [self.front(x - nx * w, y - ny * w, off - thick)]
            row += [self.front(x + nx * w * u, y + ny * w * u, off) for u in [-1 + 2 * k / cut for k in range(cut + 1)]]
            rows.append(row + [self.front(x + nx * w, y + ny * w, off - thick)])
        # Its ends turn in too.
        def end(i, j):
            x, y = spine[i][0] * 1.02 - spine[j][0] * .02, spine[i][1] * 1.02 - spine[j][1] * .02
            return [(p[0], p[1], p[2] - thick) for p in rows[i]]
        rows = [end(0, 1)] + rows + [end(-1, -2)]
        n = len(rows[0])
        shades = [[SEAM] + [shade_] * (n - 2) + [SEAM] for _ in rows]
        shades[0] = shades[-1] = [SEAM] * n
        return outward(sheet(rows, shades, closed=False))

    def stitch(self, places, off=.0022, wide=.0016, shade_=SEAM):
        """A thin line sewn along (angle, y) places."""
        p = [self.at(a, y, off) for a, y in places]
        up = all(abs(places[0][1] - y) < 1e-6 for _, y in places)
        rows = [[(q[0] - (0 if up else wide), q[1] - (wide if up else 0), q[2]), (q[0] + (0 if up else wide), q[1] + (wide if up else 0), q[2])] for q in p]
        return outward(sheet(rows, [shade_] * len(rows), closed=False))


def welded(things):
    """Trunk and legs as one cloth, without an edge where they meet."""
    whole = kit.join(things)
    grid = bmesh.new()
    grid.from_mesh(whole.data)
    bmesh.ops.remove_doubles(grid, verts=grid.verts[:], dist=.0004)
    grid.to_mesh(whole.data)
    grid.free()
    whole.data.shade_smooth()
    return whole


def outward(thing):
    """Turns an open piece so that it looks away from the body."""
    data = thing.data
    data.update()
    if sum(f.normal.x * f.center.x + f.normal.y * f.center.y * 1.6 for f in data.polygons) < 0:
        data.flip_normals()
    return thing


class Arm:
    """A sleeve that hangs from the shoulder. `path` is (x, y, z, radius) for the right side of the picture."""

    def __init__(self, side, path, seed, fold=.0072, around=12, flat=.76):
        self.side, self.seed, self.fold, self.around, self.flat = side, seed, fold, around, flat
        p = [Vector(q[:3]) for q in path]
        far = [0.0]
        for a, b in zip(p, p[1:]):
            far.append(far[-1] + (b - a).length)
        self.long, self.p, self.r, self.far = far[-1], p, [q[3] for q in path], far

    def middle(self, d):
        """The middle of the sleeve and its radius `d` meters along, on a smooth line."""
        i = max(0, min(len(self.p) - 2, sum(d >= f for f in self.far) - 1))
        t = (d - self.far[i]) / (self.far[i + 1] - self.far[i])
        q = [self.p[max(i - 1, 0)], self.p[i], self.p[i + 1], self.p[min(i + 2, len(self.p) - 1)]]
        at = .5 * (2 * q[1] + (q[2] - q[0]) * t + (2 * q[0] - 5 * q[1] + 4 * q[2] - q[3]) * t ** 2 + (3 * q[1] - q[0] - 3 * q[2] + q[3]) * t ** 3)
        return at, self.r[i] + (self.r[i + 1] - self.r[i]) * t

    def crease(self, a, d):
        """The elbow's slanting creases inside the bend, and long folds everywhere else."""
        elbow = math.exp(-((d - self.long * .52) / .085) ** 2)
        cuff = math.exp(-((d - self.long * .92) / .05) ** 2)
        slant = math.sin(d * 105 + 1.3 * math.sin(a + self.seed) + self.seed)
        return self.fold * ((.8 * elbow * (.6 + .4 * math.cos(a)) + .5 * cuff) * slant + .55 * math.sin(a * 3 + self.seed + d * 5))

    def at(self, a, d, off=0.0):
        """A place on the sleeve: `a` is 0 outward and a quarter turn at the front."""
        at, r = self.middle(d)
        ahead, behind = self.middle(min(d + .01, self.long))[0], self.middle(max(d - .01, 0))[0]
        along = (ahead - behind).normalized()
        out = Vector((-along.y, along.x, 0)).normalized()
        front = out.cross(along).normalized()
        front = front if front.z > 0 else -front
        k = r + self.crease(a, d) + off
        q = at + out * k * math.cos(a) + front * k * self.flat * math.sin(a)
        return (self.side * q.x, q.y, q.z)

    def cloth(self, rows=14):
        d = [self.long * i / rows for i in range(rows + 1)]
        angles = [math.tau * i / self.around for i in range(self.around)]
        rings = [[self.at(a, e) for a in angles] for e in d]
        shades = [[.93 * (.72 + .28 * rise(-self.fold, self.fold * .7, self.crease(a, e))) for a in angles] for e in d]
        c = self.middle(self.long)[0]
        rings.append([(self.side * c.x + (p[0] - self.side * c.x) * .86, p[1] + .03, c.z + (p[2] - c.z) * .86) for p in rings[-1]])
        return facing(sheet(rings, shades + [DEEP], caps=(1,)), self)

    def ring(self, low, high, off, shade_=PALE, ribs=0):
        """A band round the sleeve from `low` to `high` meters along it, knitted where it has `ribs`."""
        n = ribs * 2 if ribs else self.around
        angles = [math.tau * i / n for i in range(n)]
        lift = [off + (.0014 if i % 2 else -.0014) if ribs else off for i in range(n)]
        tone_ = [(.86 if i % 2 else .52) if ribs else shade_ for i in range(n)]
        rows = [[self.at(a, e, k + more) for a, k in zip(angles, lift)] for e, more in ((low, -.006), (low + .003, 0), (high - .003, 0), (high, -.006))]
        return facing(sheet(rows, [[t * .6 for t in tone_], tone_, tone_, [t * .6 for t in tone_]]), self)

    def laid(self, a, low, high, half, off=.004, shade_=PALE):
        """A flat piece on the sleeve, `half` a radian to each side of `a`."""
        rows = [[self.at(a + half * u, e, off - drop) for u, drop in ((-1, .004), (-1, 0), (0, .0008), (1, 0), (1, .004))] for e in (low, (low + high) / 2, high)]
        rows = [[self.at(a + half * u, low, off - .004) for u in (-1, -1, 0, 1, 1)]] + rows + [[self.at(a + half * u, high, off - .004) for u in (-1, -1, 0, 1, 1)]]
        return facing(sheet(rows, [SEAM] + [[SEAM, shade_, shade_, shade_, SEAM]] * 3 + [SEAM], closed=False), self)


def facing(thing, arm):
    """Turns a piece of a sleeve so that it looks away from the sleeve's middle."""
    total = 0.0
    thing.data.update()
    for f in thing.data.polygons:
        at = Vector((arm.side * f.center.x, f.center.z, -f.center.y))
        near_ = min((arm.middle(arm.long * i / 10)[0] for i in range(11)), key=lambda c: (c - at).length)
        away = at - near_
        total += (f.normal.x * arm.side * away.x + f.normal.z * away.y - f.normal.y * away.z) * f.area
    if total < 0:
        thing.data.flip_normals()
    return thing


def stand(trunk, tall=.040, gap=.18, lean=.006, knit=False):
    """A collar that stands round the neck and is open in front."""
    n = 36 if knit else 18
    angles = [gap + (math.tau - gap * 2) * i / n for i in range(n + 1)]
    def row(up, off):
        out = []
        for i, a in enumerate(angles):
            x, _, z = trunk.at(a, -.006, off + (.0012 * (-1) ** i if knit and off > 0 else 0))
            out.append((x, -.008 + up * (1 - .22 * rise(.45, .95, math.cos(a))), z - .004 * (up / .04)))
        return out
    rib = [(.86 if i % 2 else .55) if knit else .95 for i in range(n + 1)]
    rows = [row(-.006, .003), row(tall * .5, .004 + lean * .3), row(tall, .002 + lean * .6), row(tall, -.003 + lean * .6), row(tall * .4, -.005), row(-.004, -.006)]
    return outward(sheet(rows, [[r * .6 for r in rib], rib, rib, .8, .35, DEEP], closed=False))


def fallen(trunk, side):
    """Half of a shirt collar, folded down from the neck to a point in front."""
    steps = 7
    rows = []
    for i in range(steps + 1):
        t = i / steps
        a = side * (.10 + (math.pi - .10) * t)
        fold = trunk.at(a, -.004, .004)
        long = .034 + .030 * (1 - t) ** 2.2
        low = trunk.at(a * (1 - .0 * t) + side * .30 * (1 - t) ** 2, -.004 - long * .72, .008)
        up = .020 + .010 * t
        inner = (fold[0] * .93, fold[1] - .012, fold[2] * .93)
        top = (fold[0], fold[1] + up * .9, fold[2] - .002)
        mid = tuple((p + q) / 2 + k for p, q, k in zip((fold[0], fold[1] + up, fold[2]), low, (side * .004 * abs(math.sin(a)), .006, .006 * math.cos(a))))
        under = tuple(k * s for k, s in zip(low, (.985, 1.0, .985)))
        rows.append([inner, top, mid, low, (under[0], under[1] + .004, under[2])])
    return outward(sheet(rows, [[DEEP, .97, .97, .92, SEAM]] * (steps + 1), closed=False))


def zipper(trunk, top, low, wide=.0045, slider=None):
    """Two tapes and a row of teeth, with the slider and its pull."""
    ys = [top + (low - top) * i / 14 for i in range(15)]
    out = [trunk.laid([(0, y) for y in ys], .013, .0046, .72), trunk.laid([(0, y) for y in ys], wide * .55, .0062, .30, .0015)]
    x, y, z = trunk.front(0, slider or top - .012, .0080)
    out += [box((.009, .013, .004), (x, y - .0065, z), C_ + "#ffffff"), box((.005, .024, .002), (x + .001, y - .034, z + .0015), C_ + "#ffffff")]
    return out


def sleeves(trunk, seeds, long, wide=1.0, end=.043):
    paths = []
    for side, seed in zip((1, -1), seeds):
        sway = .010 * math.sin(seed * 3)
        path = [(.148, -.104, 0, .050 * wide), (.194, -.120, 0, .061 * wide), (.232, -.172, .001, .065 * wide), (.248, -.255, .004, .062 * wide)]
        if long > .5:
            path += [(.256 + sway * .3, -.36, .010, .056 * wide), (.258 + sway * .6, -.46, .020, .052 * wide), (.256 + sway, -long + .05, .034, .049 * wide)]
        paths.append(Arm(side, path + [(.254 + sway, -long, .040 if long > .5 else .008, end)], seed))
    return paths


def jacket(seed=1.0, patch=False):
    """A flight jacket: stand collar, zip, slash pockets, a pen pocket on the sleeve, knitted cuffs and hem."""
    trunk = Trunk([(-.66, .180, .086), (-.622, .186, .094), (-.600, .214, .116), (-.55, .222, .118), (-.42, .218, .110), (-.28, .213, .104)], .0125, 4, seed, gathers=((-.598, .028, .0035),))
    out = [trunk.cloth(-.60)]
    n = 64 # The knitted hem. It draws the cloth in.
    angles = [math.tau * i / n for i in range(n)]
    def knit(y, off):
        w, d = trunk.size(y)
        rows = []
        for i, a in enumerate(angles):
            s, c = math.sin(a), math.cos(a)
            k = off + (.002 if i % 2 else -.002)
            rows.append((math.copysign(abs(s) ** .9, s) * w + s * k, y, math.copysign(abs(c) ** .62, c) * d + c * k))
        return rows
    ribs = [.86 if i % 2 else .52 for i in range(n)]
    low = knit(-.664, -.002)
    out.append(sheet([[(p[0] * .95, p[1] + .03, p[2] * .93) for p in low], low, knit(-.655, .002), knit(-.612, .002), knit(-.594, -.004)], [DEEP, [r * .7 for r in ribs], ribs, ribs, [r * .6 for r in ribs]], caps=(0,)))
    out.append(stand(trunk, .042, .16, knit=patch))
    out += zipper(trunk, -.004 if not patch else -.05, -.592)
    for s in (1, -1):
        out.append(trunk.laid([(s * .024, y) for y in (-.03, -.1, -.2, -.3, -.4, -.5, -.585)], .0010, .0022, SEAM, .001))
        out.append(trunk.laid([(s * .098, -.395), (s * .124, -.445), (s * .150, -.500)], .0115, .0055, PALE, .004)) # The welt of a slash pocket.
        out.append(trunk.laid([(s * .0865, -.402), (s * .1125, -.452), (s * .138, -.506)], .0022, .0030, .22, .002)) # Its mouth.
        out.append(trunk.stitch([(s * a, -.205) for a in (.18, .4, .6, .8, 1.0, 1.2)])) # The yoke.
        out.append(trunk.stitch([(s * 1.5, y) for y in (-.60, -.5, -.4, -.3, -.2)]))
    out.append(trunk.stitch([(math.pi + a, -.19) for a in (-1.2, -.8, -.4, 0, .4, .8, 1.2)]))
    if patch: # The second one has a pocket with a flap on its chest.
        out += [trunk.laid([(.102, -.34), (.102, -.29), (.102, -.245)], .042, .0045, .92, .004, 3), trunk.laid([(.102, -.272), (.102, -.255), (.102, -.238)], .0445, .0085, PALE, .005, 3)]
    else:
        out.append(trunk.laid([(.062, -.252), (.1, -.252), (.138, -.252)], .0165, .0035, .97, .003)) # A name tape.
    for arm in sleeves(trunk, (seed, seed + 1.7), .575):
        out += [arm.cloth(), arm.ring(arm.long - .004, arm.long + .0, .001, SEAM)]
        out.append(cuff(arm))
        out.append(arm.ring(.082, .086, .0022, SEAM)) # Where it is set in.
        if arm.side == 1: # Two pens stand in the pocket on the left sleeve.
            out += [arm.laid(.35, .20, .30, .52, .0045, .97), arm.laid(.35, .192, .206, .56, .0085)]
            out += [arm.laid(.35, .206, .30, .02, .0062, SEAM)]
            for turn in (.12, .58):
                a, b = arm.at(turn, .165, .006), arm.at(turn, .205, .006)
                out.append(tube([a, b], .0035, C_ + "#d8d8d8", sides=6))
    return {"": out}


def cuff(arm):
    """A knitted cuff that carries on below the sleeve."""
    c, r = arm.middle(arm.long)
    along = (c - arm.middle(arm.long - .02)[0]).normalized()
    n = 24
    rows, shades = [], []
    ribs = [.86 if i % 2 else .52 for i in range(n)]
    for d, k, tone_ in ((-.012, .044, .5), (0, .0400, 1), (.052, .0385, 1), (.058, .0365, .6), (.030, .0330, 0)):
        at = c + along * d
        rows.append([(arm.side * (at.x + (k + (.0012 if i % 2 else -.0012)) * math.cos(math.tau * i / n)), at.y, at.z + (k + (.0012 if i % 2 else -.0012)) * .78 * math.sin(math.tau * i / n)) for i in range(n)])
        shades.append([t * tone_ for t in ribs] if tone_ else DEEP)
    thing = sheet(rows, shades, caps=(1,))
    thing.data.update()
    if thing.data.polygons[n * 1].normal.x * arm.side < 0: # The second row's first face looks outward.
        thing.data.flip_normals()
    return thing


class Leg:
    """A trouser leg. Its top is half of the trunk's lowest row and the seam between the legs."""

    def __init__(self, trunk, side, fork, low, seed):
        self.trunk, self.side, self.fork, self.low, self.seed = trunk, side, fork, low, seed
        self.half = trunk.around // 2
        self.inner = 7

    def fold(self, u, y):
        """Long folds that fall straight. `u` runs from the front by the outside to the back, then in between."""
        t = (self.fork - y) / (self.fork - self.low)
        a = math.tau * u
        return (.0125 * t ** .5 * math.sin(a * 3 + self.seed) + .0055 * t ** .6 * math.sin(a * 7 + self.seed * 2 + y * 2.5)) * (1 - .25 * t)

    def at(self, u, y, off=0.0):
        t = (self.fork - y) / (self.fork - self.low)
        share = self.half / (self.half + self.inner)
        # The top row, just as the trunk ends.
        if u <= share:
            top = self.trunk.at(self.side * math.pi * u / share, self.fork)
        else:
            k = (u - share) / (1 - share)
            b, f = self.trunk.at(math.pi, self.fork), self.trunk.at(0, self.fork)
            top = (0, self.fork - .012 * math.sin(math.pi * k), b[2] + (f[2] - b[2]) * k)
        # Farther down it is a flat tube with a crease in front and behind.
        a = math.pi * u / share * .82 + .28 if u <= share else .28 + math.pi * .82 + (math.tau - math.pi * .82) * (u - share) / (1 - share)
        wide, deep = .098 - .018 * t, .082 - .020 * t
        k = self.fold(u, y) + off
        s, c = math.sin(a), math.cos(a)
        middle = .103 + .010 * t
        sharp = .010 * (max(0, c) ** 14 + max(0, -c) ** 14) * rise(.1, .4, t)
        tube_ = (self.side * (middle + s * (wide + k)), y, c * (deep + k + sharp))
        between = max(0.0, u - share) / (1 - share)
        far = rise(0, .30 - .15 * math.sin(math.pi * between), t) # The seam between the legs parts first.
        return tuple(p + (q - p) * far for p, q in zip((top[0] + self.side * abs(math.sin(math.pi * min(u / share, 1))) * off, y if u <= share else y + (top[1] - self.fork) * (1 - far), top[2] + math.cos(math.pi * min(u / share, 1)) * off), tube_))

    def cloth(self, rows=12):
        n = self.half + self.inner
        ys = [self.fork + (self.low - self.fork) * (i / rows) ** 1.12 for i in range(rows + 1)]
        rings = [[self.at(i / n, y) for i in range(n)] for y in ys]
        def tone_(i, y): # It begins with the trunk's own shade.
            t = rise(0, .3, (self.fork - y) / (self.fork - self.low))
            above = self.trunk.shade(self.side * math.pi * min(1, i / self.half), self.fork)
            return above * (1 - t) + .93 * (.64 + .36 * rise(-.014, .011, self.fold(i / n, y))) * t
        shades = [[tone_(i, y) for i in range(n)] for y in ys]
        mid = [sum(p[k] for p in rings[-1]) / n for k in range(3)]
        rings.append([(mid[0] + (p[0] - mid[0]) * .93, p[1] + .05, mid[2] + (p[2] - mid[2]) * .93) for p in rings[-1]])
        return self.face(sheet(rings, shades + [DEEP], caps=(1,)))

    def face(self, thing):
        total = 0.0
        thing.data.update()
        for f in thing.data.polygons:
            total += (f.normal.x * (f.center.x - self.side * .105) + f.normal.y * f.center.y) * f.area
        if total < 0:
            thing.data.flip_normals()
        return thing

    def ring(self, y, half, off=.002, shade_=SEAM):
        n = self.half + self.inner
        rows = [[self.at(i / n, y + d, off - drop) for i in range(n)] for d, drop in ((half, .004), (half * .8, 0), (-half * .8, 0), (-half, .004))]
        return self.face(sheet(rows, [SEAM, shade_, shade_, SEAM]))

    def laid(self, low_u, high_u, y0, y1, off=.004, shade_=PALE, cut=3):
        """A pocket on the leg between two shares of the way round."""
        us = [low_u] + [low_u + (high_u - low_u) * k / cut for k in range(cut + 1)] + [high_u]
        ys = [y0, y0, (y0 + y1) / 2, y1, y1]
        rows = [[self.at(u, y, off - (.005 if i in (0, len(us) - 1) or j in (0, 4) else 0)) for i, u in enumerate(us)] for j, y in enumerate(ys)]
        shades = [[SEAM if i in (0, len(us) - 1) or j in (0, 4) else shade_ for i in range(len(us))] for j in range(5)]
        return self.face(sheet(rows, shades, closed=False))


def coverall(seed=2.0, rolled=False):
    """A cotton coverall: shirt collar, zip, chest pockets, belt and two trouser legs."""
    fork, low, waist = -.700, -1.300, -.455
    trunk = Trunk([(fork, .196, .094), (-.62, .198, .098), (-.53, .188, .094), (waist, .172, .084), (-.38, .190, .094), (-.28, .206, .099)], .0115, 4, seed, gathers=((waist - .035, .030, .0035), (waist + .035, .030, .0030)))
    whole, out = [trunk.cloth(fork, hem=False)], []
    for side in (1, -1):
        leg = Leg(trunk, side, fork, low, seed + side)
        whole.append(leg.cloth())
        out.append(leg.ring(low + .026, .0014))
        if not rolled or side == 1:
            out += [leg.laid(.12, .36, -.965, -.845, .0045, .93), leg.laid(.112, .368, -.872, -.835, .0085)] # A pocket on the thigh, with its flap.
        out.append(leg.laid(.352, .358, low + .02, fork - .02, .0018, SEAM, 1))
        out.append(fallen(trunk, side))
        x = side * .098
        out += [trunk.laid([(x, -.345), (x, -.29), (x, -.235)], .044, .0045, .93, .004, 3)] # A chest pocket.
        if rolled: # Closed by a slanted zip instead of a flap.
            out += [trunk.laid([(x - side * .036, -.238), (x - side * .012, -.246), (x + side * .012, -.254), (x + side * .036, -.262)], .0045, .0085, .32, .004)]
        else:
            out += [trunk.laid([(x, -.266), (x, -.248), (x, -.230)], .0465, .0085, PALE, .005, 3)]
            bx, by, bz = trunk.front(x, -.256, .009)
            out.append(lathe([(.005, 0), (.0045, .0015), (0, .001)], C_ + "#8c8c8c", (bx, by, bz), FRONT, sides=8))
        out.append(trunk.laid([(side * .095, -.500), (side * .128, -.545), (side * .150, -.600)], .0050, .0040, .97, .003)) # A slash pocket at the hip.
        out.append(trunk.stitch([(side * a, -.195) for a in (.18, .4, .6, .8, 1.0, 1.2)]))
        out.append(trunk.stitch([(side * 1.5, y) for y in (fork + .02, -.6, -.52, -.42, -.32, -.2)]))
    out.append(welded(whole))
    out.append(trunk.stitch([(math.pi + a, -.185) for a in (-1.2, -.8, -.4, 0, .4, .8, 1.2)]))
    out += zipper(trunk, -.022 if not rolled else -.07, -.665)
    n = 36 # The belt, its loops and its buckle.
    angles = [math.tau * i / n for i in range(n)]
    belt = [[trunk.at(a, waist + d, off) for a in angles] for d, off in ((-.0195, 0), (-.0185, .008), (0, .0092), (.0185, .008), (.0195, 0))]
    out.append(sheet(belt, [SEAM, .97, .97, .97, SEAM]))
    for a in (.55, -.55, 1.45, -1.45, 2.5, -2.5):
        rows = [[trunk.at(a + side * .030, waist + d, off) for side in (-1, 1)] for d, off in ((-.027, .001), (-.024, .012), (.024, .012), (.027, .001))]
        out.append(outward(sheet(rows, [SEAM, PALE, PALE, SEAM], closed=False)))
    x, y, z = trunk.front(0, waist, .0125)
    out += [box((w, h, .004), (x + dx, y + dy - h / 2, z), C_ + "#c4c4c4") for w, h, dx, dy in ((.050, .006, 0, .0215), (.050, .006, 0, -.0215), (.006, .043, -.022, 0), (.006, .043, .022, 0), (.004, .040, .004, 0))]
    for arm in sleeves(trunk, (seed + .4, seed + 2.6), .37 if rolled else .60, .97, .060 if rolled else .044):
        out += [arm.cloth(8 if rolled else 14), arm.ring(.082, .086, .0022, SEAM)]
        if rolled: # The sleeves were turned up to the elbow.
            out += [arm.ring(arm.long - .052, arm.long + 0, .0075, .97), arm.ring(arm.long - .044, arm.long + 0, .0115, .90)]
        else:
            out += [arm.ring(arm.long - .050, arm.long, .0035, .97)]
            bx, by, bz = arm.at(1.2, arm.long - .025, .0040)
            out.append(lathe([(.005, 0), (.0045, .0015), (0, .001)], C_ + "#8c8c8c", (bx, by, bz), FRONT, sides=8))
    return {"": out}


def clothes():
    made = {"jacket": jacket(1.0), "jacket_2": jacket(3.4, True), "liner": coverall(2.0), "liner_2": coverall(4.1, True)}
    if "--look" in sys.argv: # Side by side to be looked at.
        for i, nodes in enumerate(made.values()):
            for t in nodes[""]:
                t.matrix_world = Matrix.Translation(game((i - 1.5) * .72, 0, 0)) @ t.matrix_world
        bpy.context.view_layer.update()
    return {name: nodes[""] for name, nodes in made.items()}


if __name__ == "__main__":
    make({"clothes": (clothes, [((0, -.45, 4.2), (0, -.62, 0), 45), ((-.2, -.15, 1.9), (-.72, -.34, 0), 45), ((1.3, -.3, 2.0), (.72, -.62, 0), 45), ((-1.6, .2, -3.4), (0, -.62, 0), 45)])}, "moon_suitroom")
