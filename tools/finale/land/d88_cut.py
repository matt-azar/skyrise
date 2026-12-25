"""The straight and turned stonework of Mercury's hall: a bay of the drum, the throne and the place to kneel.
Each is drawn exactly, edge by edge, and `*_place` describes the same thing once more as a distance, from which
its light is worked out. d88.py runs this.

Everything here is laid out flat first: x along the wall, y up and z out of it, and `Cut.done` bends it round.
"""
from d88 import *

HALF = np.radians(3.75) * WALL # Of a bay.


def unrolled(p):
    """Along the wall, up, and out of it toward the middle."""
    r = np.hypot(p[:, 0], p[:, 2])
    return np.arctan2(p[:, 0], -p[:, 2]) * WALL, p[:, 1], WALL - r


def bay_place(p):
    x, y, z = unrolled(p)
    fold = np.abs((x + HALF) % (2 * HALF) - HALF) # Its neighbors are its mirror image.
    spring = 3.3
    o = np.where(y > spring, np.hypot(x, y - spring), np.abs(x))
    o = np.where(np.abs(x) > HALF, np.where(y > spring, np.hypot(2 * HALF - np.abs(x), y - spring), 2 * HALF - np.abs(x)), o)
    d = np.maximum(z + 0.12, y - 5.2)
    d = np.maximum(d, -np.maximum(np.maximum(o - 1.5, -0.32 - z), 0.6 - y)) # The first step.
    back = np.minimum((z + 0.2) * 1.12, 0)
    up = np.maximum(y - spring, 0)
    fan = np.arctan2(fold, np.maximum(y - spring, 0.001))
    shell = np.where(y > spring, 0.11 * (np.abs(np.cos(fan * 10)) - 1) * np.clip(np.hypot(fold, up) / 0.8, 0, 1), 0)
    hollow = np.sqrt(fold ** 2 + up ** 2 + back ** 2) - 1.31 - shell
    d = np.maximum(d, -np.maximum(np.where(z > -0.2, o - 1.31, hollow), 0.6 - y))
    d = np.minimum(d, np.hypot(np.hypot(fold, back) - 1.31, y - spring) - 0.045 + 100 * (z > -0.2))
    d = np.minimum(d, np.hypot(o - 1.4, z + 0.27) - 0.05 + 100 * (y < 0.62)) # Beads round the edge.
    band = np.maximum(np.maximum(np.abs(np.hypot(fold, y - spring) - 1.61) - 0.105, z - 0.06), spring - y)
    d = np.minimum(d, np.maximum(band, -0.4 - z))
    d = np.minimum(d, np.hypot(np.hypot(fold, y - spring) - 1.7, z - 0.06) - 0.045 + 100 * (y < spring))
    # The bench that all stands on. What shows of it is spun with the drum, in hall().
    d = np.minimum(d, np.maximum(z - 0.24, y - 0.45))
    # Two slender columns on each side, before the wall.
    cx, cz = fold - 1.6, z - 0.1
    r = np.hypot(cx, cz)
    twist = 0.012 * np.cos(np.arctan2(cz, cx) * 4 + y * 7)
    d = np.minimum(d, np.maximum(r - 0.082 - twist, np.maximum(0.5 - y, y - 2.9)))
    for h, wide, high in ((0.56, 0.135, 0.045), (0.64, 0.115, 0.03), (2.72, 0.11, 0.028)):
        d = np.minimum(d, np.hypot(np.maximum(r - wide + high, 0), y - h) - high)
    leaf = 0.03 * np.cos(np.arctan2(cz, cx) * 8) * np.clip((y - 2.8) / 0.25, 0, 1)
    bell = r - 0.085 - 0.085 * np.clip((y - 2.76) / 0.32, 0, 1) ** 2 - leaf
    d = np.minimum(d, np.maximum(bell, np.maximum(2.74 - y, y - 3.1)))
    square = np.maximum(np.abs(fold - HALF) - 0.36, np.abs(z - 0.02) - 0.26)
    d = np.minimum(d, np.maximum(square, np.maximum(3.09 - y, y - 3.3)))
    # A star in a ring above the columns.
    q, h = fold - HALF, y - 4.72
    ring_, turn = np.hypot(q, h), np.arctan2(q, h)
    d = np.minimum(d, np.hypot(ring_ - 0.21, z + 0.12) - 0.03)
    d = np.minimum(d, np.maximum(ring_ - 0.095 - 0.055 * np.cos(turn * 8), np.abs(z + 0.12) - 0.035))
    return d * 0.8


def throne_place(p):
    """The place of honor: a tall niche that breaks through the frieze, on three steps."""
    x, y, z = unrolled(p)
    a = np.abs(x)
    spring = 4.72
    d = np.maximum(np.maximum(z + 0.12, y - 8.0), a - 5.25)
    o = np.where(y > spring, np.hypot(a, y - spring), a)
    for half, deep in ((3.0, -0.3), (2.8, -0.55)):
        d = np.maximum(d, -np.maximum(np.maximum(o - half, deep - z), 0.6 - y))
    back = np.minimum((z + 0.45) * 1.25, 0)
    up = np.maximum(y - spring, 0)
    fan = np.arctan2(a, np.maximum(y - spring, 0.001))
    shell = np.where(y > spring, 0.2 * (np.abs(np.cos(fan * 13)) - 1) * np.clip(np.hypot(a, up) / 1.6, 0, 1), 0)
    d = np.maximum(d, -np.maximum(np.where(z > -0.45, o - 2.6, np.sqrt(a ** 2 + up ** 2 + back ** 2) - 2.6 - shell), 0.6 - y))
    for half, front, r in ((2.7, -0.5, 0.07), (2.9, -0.25, 0.07), (3.12, -0.1, 0.09)):
        d = np.minimum(d, np.hypot(o - half, z - front) - r + 100 * (y < 0.62))
    # Rays over the arch.
    q = np.hypot(a, y - spring)
    ray = (fan / np.pi * 30 + 0.5) % 1 - 0.5
    long_ = np.where(np.round(fan / np.pi * 30) % 2 == 0, 0.75, 0.45)
    d = np.minimum(d, np.maximum(np.maximum(np.abs(ray) * q * np.pi / 30 - 0.11 * np.clip(1 - (q - 3.2) / long_, 0, 1), np.abs(z + 0.1) - 0.045), np.maximum(3.18 - q, spring - y)) * 0.8)
    for step, (front, top, wide) in enumerate(((2.3, 0.18, 4.4), (1.9, 0.36, 4.0), (1.5, 0.54, 3.6))):
        d = np.minimum(d, np.maximum(np.maximum(np.maximum(z - front, y - top), a - wide), -3 - z))
    d = np.minimum(d, box(np.column_stack([x, y, z]), (-1.75, 0.4, -1.6), (1.75, 1.15, 1.05), 0.03))
    d = np.minimum(d, np.maximum(z - 0.36, y - 0.5))
    d = np.minimum(d, box(np.column_stack([a, y, z]), (4.93, 5.1, -0.6), (5.41, 8.0, 0.3))) # The piers that the cornices end on.
    d = np.minimum(d, box(np.column_stack([a, y, z]), (4.93, 0.4, -0.6), (5.41, 5.1, -0.03)))
    for cx0 in (3.5, 4.85):
        r = np.hypot(a - cx0, z - 0.12)
        twist = 0.02 * np.cos(np.arctan2(z - 0.12, a - cx0) * 6 + y * 4)
        d = np.minimum(d, np.maximum(r - 0.15 - twist, np.maximum(0.4 - y, y - 4.6)))
        for h, wide, high in ((0.52, 0.25, 0.08), (0.68, 0.21, 0.05), (4.3, 0.19, 0.045)):
            d = np.minimum(d, np.hypot(np.maximum(r - wide + high, 0), y - h) - high)
        bell = r - 0.15 - 0.17 * np.clip((y - 4.34) / 0.5, 0, 1) ** 2 - 0.05 * np.cos(np.arctan2(z - 0.12, a - cx0) * 8) * np.clip((y - 4.4) / 0.4, 0, 1)
        d = np.minimum(d, np.maximum(bell, np.maximum(4.32 - y, y - 4.8)))
    d = np.minimum(d, np.maximum(np.maximum(np.abs(a - 4.29) - 1.14, np.abs(z - 0.05) - 0.34), np.maximum(4.79 - y, y - 5.1)))
    # Between the columns, a panel with circles in it, and one above.
    for cy in (1.6, 2.6, 3.6):
        ring_ = np.hypot(a - 4.18, y - cy)
        for r in (0.42, 0.26, 0.08):
            d = np.minimum(d, np.hypot(ring_ - r, z + 0.12) - 0.03)
    return d * 0.8


TONGUE = 17.7 # The middle of the place to kneel.


def worn(x, q):
    """How high its stone is over the water: lower where knees have been."""
    y = 0.2 - 0.02 * np.exp(-((x / 0.5) ** 2 + ((q + 0.5) / 0.45) ** 2))
    for side in (-1, 1):
        y = y - 0.024 * np.exp(-((x - side * 0.18) / 0.1) ** 2 - ((q + 0.52) / 0.26) ** 2)
    return y


def kneel_place(p):
    x, y, q = p[:, 0], p[:, 1] - WATER, p[:, 2] - TONGUE
    return np.maximum(np.hypot(x, q) - 1.525, y - worn(x, q)) * 0.8


class Cut:
    """Surfaces with their own normals, each of one kind. `fine` below 1 gives the same with fewer sides."""

    def __init__(self, fine=1.0):
        self.fine, self.parts = fine, []

    def of(self, count, least=2):
        return max(least, int(round(count * self.fine)))

    def put(self, p, n, kind, closed=False):
        """A sheet through rows of points with their normals, (rows, columns, 3)."""
        p, n = np.asarray(p, float), np.asarray(n, float)
        rows, columns, _ = p.shape
        i, k = np.meshgrid(np.arange(rows - 1), np.arange(columns if closed else columns - 1), indexing="ij")
        a, b = (i * columns + k).ravel(), (i * columns + (k + 1) % columns).ravel()
        f = np.concatenate([np.stack([a, b, b + columns], -1), np.stack([a, b + columns, a + columns], -1)])
        p, n = p.reshape(-1, 3), n.reshape(-1, 3)
        across = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
        whole = np.linalg.norm(across, axis=1) > 1e-9
        f, across = f[whole], across[whole]
        wrong = (across * n[f].sum(1)).sum(1) < 0
        f[wrong] = f[wrong][:, ::-1]
        self.parts.append((p, n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9), kind, f))
        return self

    def sheet(self, p, kind, toward, closed=False):
        """The same with normals worked out from the points. `toward` is a way it faces, one or for each point."""
        p = np.asarray(p, float)
        def slope(axis, round_):
            if round_:
                return np.roll(p, -1, axis) - np.roll(p, 1, axis)
            return np.gradient(p, axis=axis)
        n = np.cross(slope(0, False), slope(1, closed))
        weak = np.linalg.norm(n, axis=2) < 1e-9
        n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
        toward = np.broadcast_to(np.asarray(toward, float), p.shape)
        n = np.where(weak[..., None], toward, n * np.where((n * toward).sum(2, keepdims=True) < 0, -1, 1))
        return self.put(p, n, kind, closed)

    # An arch: up one side from y0, round over `spring`, and down the other. Outlines beside it are [o, z], o from its middle.

    def way(self, y0, spring, turns, ups=4):
        """Points of the way as (a unit from the middle, the place that is measured from)."""
        up = np.linspace(y0, spring, self.of(ups) + 1)[:-1]
        t = np.linspace(np.pi / 2, -np.pi / 2, self.of(turns, 8) + 1)
        side = np.concatenate([np.tile([1.0, 0.0], (len(up), 1)), np.stack([np.sin(t), np.cos(t)], 1), np.tile([-1.0, 0.0], (len(up), 1))])
        base = np.concatenate([up, np.full(len(t), spring), up[::-1]])
        return side, base

    def arch(self, outline, kind, y0, spring, turns=26, ups=4, toward=None):
        """Sweeps straight pieces of an outline. Each keeps its edges."""
        side, base = self.way(y0, spring, turns, ups)
        o = np.asarray(outline, float)
        for (o0, z0), (o1, z1) in zip(o[:-1], o[1:]):
            q = np.linspace([o0, z0], [o1, z1], 2)
            n = np.array([z1 - z0, o0 - o1]) # Out of the wall, or to the middle, as an outline goes that runs inward.
            p = np.stack([side[:, None, 0] * q[None, :, 0], base[:, None] + side[:, None, 1] * q[None, :, 0], np.broadcast_to(q[None, :, 1], (len(side), 2))], -1)
            m = np.stack([side[:, 0] * n[0], side[:, 1] * n[0], np.full(len(side), n[1])], -1)
            self.put(p, np.repeat(m[:, None], 2, 1), kind)
        return self

    def roll(self, o, z, r, kind, y0, spring, turns=26, sides=8, ups=4, rope=0):
        """A round molding along the arch. `rope` winds it of three strands, so many times round in all."""
        side, base = self.way(y0, spring, turns, ups)
        k = self.of(sides, 5)
        a = np.arange(k) * 2 * np.pi / k
        far = np.arange(len(side))[:, None] / (len(side) - 1)
        q = r * (1 + (0.2 * (np.abs(np.cos(1.5 * a)) - 0.6)[None] if rope else 0.0 * far))
        a = a[None] + far * rope * 2 * np.pi # Its rows go round with the strands.
        q = np.broadcast_to(q, a.shape)
        out, up = o + q * np.cos(a), z + q * np.sin(a)
        p = np.stack([side[:, None, 0] * out, base[:, None] + side[:, None, 1] * out, up], -1)
        toward = np.stack([side[:, None, 0] * np.cos(a), side[:, None, 1] * np.cos(a), np.sin(a)], -1)
        return self.sheet(p, kind, toward, True)

    def wall(self, inner, wide, spring, y0, top, z, kinds, turns=26):
        """The wall about an arch: `kinds` below where it springs, and above."""
        for s in (-1, 1):
            x, y = np.linspace(inner, wide, self.of(3) + 1), np.linspace(y0, spring, self.of(5) + 1)
            p = np.stack(np.broadcast_arrays(s * x[None], y[:, None], z), -1)
            self.put(p, np.broadcast_to([0, 0, 1.0], p.shape), kinds[0])
        corner = np.arctan2(wide, top - spring)
        t = np.unique(np.concatenate([np.linspace(-np.pi / 2, np.pi / 2, self.of(turns, 8) + 1), [-corner, corner]]))
        far = np.minimum(wide / np.maximum(np.abs(np.sin(t)), 1e-6), (top - spring) / np.maximum(np.cos(t), 1e-6))
        r = inner + (far - inner)[None] * np.linspace(0, 1, self.of(4) + 1)[:, None]
        p = np.stack([np.sin(t) * r, spring + np.cos(t) * r, np.full(r.shape, z)], -1)
        return self.put(p, np.broadcast_to([0, 0, 1.0], p.shape), kinds[1])

    def niche(self, r, start, flat, z0, y0, spring, lobes, ridge, turns=16):
        """A round hollow behind an arch, with a fluted shell over it. It begins at `start` and goes r / flat deep from z0."""
        first = np.arcsin((start - z0) * -flat / r)
        a = np.linspace(first, np.pi - first, self.of(turns, 8) + 1)
        y = np.linspace(y0, spring, self.of(5) + 1)
        p = np.stack(np.broadcast_arrays(np.cos(a)[None] * r, y[:, None], z0 - np.sin(a)[None] * r / flat), -1)
        self.sheet(p, LAPIS, np.stack(np.broadcast_arrays(-np.cos(a)[None], y[:, None] * 0, np.sin(a)[None]), -1))
        fan = np.linspace(-np.pi / 2, np.pi / 2, lobes * self.of(6, 4) + 1)
        def at_(low):
            q = r * np.cos(low)
            big = r + ridge * (np.abs(np.cos(fan * lobes))[None] - 1) * np.clip(q / (r * 0.6), 0, 1)[:, None]
            return np.stack([big * np.cos(low)[:, None] * np.sin(fan)[None], spring + big * np.cos(low)[:, None] * np.cos(fan)[None], z0 - big * np.sin(low)[:, None] / flat], -1)
        p = at_(np.linspace(first, np.pi / 2, self.of(8, 5) + 1))
        self.sheet(p, SILVER, np.array([0, spring, z0]) - p)
        ring_ = np.stack([np.sin(fan) * (r + 0.06), spring + np.cos(fan) * (r + 0.06), np.full(len(fan), start)], -1)
        p = np.stack([ring_, np.column_stack([p[0, :, :2], np.full(len(fan), start)])])
        self.put(p, np.broadcast_to([0, 0, 1.0], p.shape), LAPIS)
        # Where it springs, a bar runs round.
        k = self.of(6, 4)
        b = np.arange(k) * 2 * np.pi / k
        a = np.linspace(first, np.pi - first, self.of(turns + 4, 8) + 1)
        way = np.stack([np.cos(a), 0 * a, -np.sin(a)], -1)
        p = (way * (r, 0, r / flat))[:, None] + np.array([0, spring, z0]) + 0.045 * (np.cos(b)[None, :, None] * way[:, None] + np.sin(b)[None, :, None] * np.array([0, 1.0, 0]))
        self.sheet(p, GOLD, np.cos(b)[None, :, None] * way[:, None] + np.sin(b)[None, :, None] * np.array([0, 1.0, 0]), True)
        # Its floor, up to a rounded edge.
        front = -0.12
        x = np.linspace(-1, 1, self.of(turns, 8) + 1)
        edge = np.stack([x * (r + 0.16), np.full(len(x), y0), np.full(len(x), front - 0.03)], -1)
        a = np.pi - np.linspace(first, np.pi - first, len(x))
        back = np.stack([np.cos(a) * r, np.full(len(x), y0), z0 - np.sin(a) * r / flat], -1)
        middle = np.stack([x * (r + 0.16), np.full(len(x), y0), np.full(len(x), start)], -1)
        for p in (np.stack([edge, middle]), np.stack([middle * [r * np.cos(first) / (r + 0.16), 1, 1], back])):
            self.put(p, np.broadcast_to([0, 1.0, 0], p.shape), STONE)
        p = np.stack([np.stack([x * (r + 0.16), np.full(len(x), y0 + h), np.full(len(x), front - o)], -1) for h, o in ((-0.12, 0), (-0.03, 0), (-0.009, 0.009), (0, 0.03))])
        n = np.stack([np.tile(m, (len(x), 1)) for m in ((0, 0, 1.0), (0, 0.2, 1.0), (0, 1.0, 1.0), (0, 1.0, 0.2))])
        return self.put(p, n, STONE)

    # Blocks: a plan with rounded corners, open at the back, and an outline of [out, y] that runs round it.

    def plan(self, x0, x1, z0, z1, c, ends, long_=8):
        """Points and which way each faces. `ends` says whether it has a left and a right side."""
        p, n = [], []
        def side(a, b, out, count):
            for t in np.linspace(0, 1, count + 1):
                p.append(np.array(a) + (np.array(b) - np.array(a)) * t)
                n.append(out)
        turn = np.linspace(0, np.pi / 2, self.of(3, 2) + 1)[1:-1]
        if ends[1]:
            side((x1, z0), (x1, z1 - c), (1, 0), 2)
            for t in turn:
                p.append(np.array([x1 - c + c * np.cos(t), z1 - c + c * np.sin(t)]))
                n.append((np.cos(t), np.sin(t)))
        side((x1 - c * ends[1], z1), (x0 + c * ends[0], z1), (0, 1), self.of(long_, 1))
        if ends[0]:
            for t in turn:
                p.append(np.array([x0 + c - c * np.sin(t), z1 - c + c * np.cos(t)]))
                n.append((-np.sin(t), np.cos(t)))
            side((x0, z1 - c), (x0, z0), (-1, 0), 2)
        return np.array(p), np.array(n, float)

    def block(self, x0, x1, z0, z1, runs, c=0.015, ends=(True, True), lid=0.0, under=False, long_=8, lid_kind=STONE):
        """`runs` are (kind, [(out, y), ...]) from the bottom up, each smooth in itself. `lid` is how far the top reaches in."""
        p, n = self.plan(x0, x1, z0, z1, c, ends, long_)
        for kind, run in runs:
            q = np.asarray(run, float)
            way = np.gradient(q, axis=0)
            flat = np.stack([way[:, 1], -way[:, 0]], 1)
            flat /= np.linalg.norm(flat, axis=1, keepdims=True)
            at_ = p[None] + n[None] * q[:, None, :1]
            points = np.stack([at_[..., 0], np.broadcast_to(q[:, None, 1], at_.shape[:2]), at_[..., 1]], -1)
            facing = np.stack([n[None, :, 0] * flat[:, None, 0], np.broadcast_to(flat[:, None, 1], at_.shape[:2]), n[None, :, 1] * flat[:, None, 0]], -1)
            self.put(points, facing, kind)
        for wanted, (out, y), up in ((lid, runs[-1][1][-1], 1.0), (0.6 if under else 0, runs[0][1][0], -1.0)):
            if wanted:
                a = p + n * out
                low, high = np.array([x0 + (wanted if ends[0] else 0), z0]), np.array([x1 - (wanted if ends[1] else 0), z1 - wanted])
                low, high = np.minimum(low, (low + high) / 2), np.maximum(high, (low + high) / 2)
                b = np.clip(a, low, high)
                points = np.stack([np.stack([q[:, 0], np.full(len(q), y), q[:, 1]], -1) for q in (a, a + (b - a) * 0.35, b)])
                self.put(points, np.broadcast_to([0, up, 0], points.shape), lid_kind if up > 0 else STONE)
        return self

    # Columns.

    def turned(self, x, z, outline, kind, sides=16, wave=None, winds=0.0):
        """An outline of [r, y], bottom to top on the outside, about an upright line. `wave(a, y, t)` is added to its
        radius, and `winds` turns that with the height, in radians for each meter."""
        k = self.of(sides, 7)
        a = np.arange(k) * 2 * np.pi / k
        q = np.asarray(outline, float)
        r = q[:, :1] + (wave(a[None], q[:, 1:], np.linspace(0, 1, len(q))[:, None]) if wave else np.zeros((1, k)))
        a = a[None] + q[:, 1:] * winds
        p = np.stack([x + np.cos(a) * r, np.broadcast_to(q[:, 1:], r.shape), z + np.sin(a) * r], -1)
        way = np.gradient(q, axis=0)
        toward = np.stack([np.cos(a) * way[:, 1:], np.broadcast_to(-way[:, :1], r.shape), np.sin(a) * way[:, 1:]], -1)
        return self.sheet(p, kind, toward, True)

    def ring(self, x, z, y, r, thick, kind=GOLD, sides=13):
        b = np.linspace(-np.pi / 2, np.pi / 2, self.of(4, 3) + 1)
        return self.turned(x, z, np.stack([r - thick + np.cos(b) * thick, y + np.sin(b) * thick], 1), kind, sides)

    def column(self, x, z, r, low, high, flutes, winds=0.0):
        """From the top of its plinth to the bottom of what it carries: rings, a fluted shaft and a head of leaves."""
        s = r / 0.082
        self.ring(x, z, low + 0.036 * s, 1.62 * r, 0.036 * s).ring(x, z, low + 0.088 * s, 1.27 * r, 0.018 * s).ring(x, z, low + 0.125 * s, 1.36 * r, 0.022 * s)
        head = 0.36 * s
        t = np.linspace(0, 1, self.of(16 if winds else 3, 3) + 1)
        shaft = np.stack([r * (1.04 - 0.13 * t ** 2), low + 0.13 * s + t * (high - head - low - 0.13 * s)], 1)
        self.turned(x, z, shaft, SILVER, flutes * 4, lambda a, y, t: 0.17 * r * (np.abs(np.cos(a * flutes / 2)) ** 0.8 - 0.75) * (-1 if winds == 0 else 1), winds)
        self.ring(x, z, high - head - 0.005, 1.32 * r, 0.024 * s)
        for first, last, out, way in ((0.0, 0.62, 0.85, 0.0), (0.2, 1.0, 1.25, np.pi / 8)):
            t = np.linspace(0, 1, self.of(5, 4) + 1)
            y = high - head + (first + (last - first) * (t - 0.16 * np.clip((t - 0.7) / 0.3, 0, 1) ** 2)) * head # The tips turn over.
            bell = r * (1.02 + 0.3 * first) + r * out * t ** 2.4
            self.turned(x, z, np.stack([bell, y], 1), GOLD, 24, lambda a, y_, q: 0.34 * r * np.cos((a + way) * 8) * np.clip(q * 1.4 - 0.1, 0, 1))
        return self

    def hoop(self, x, y, z, r, thick, kind=GOLD, turns=20):
        """A ring lying on the wall."""
        a = np.linspace(0, 2 * np.pi, self.of(turns, 10), endpoint=False)
        b = np.linspace(-0.25, np.pi + 0.25, self.of(5, 3) + 1)
        way = np.stack([np.sin(a), np.cos(a), 0 * a], -1)
        out = np.cos(b)[:, None, None] * way[None] + np.sin(b)[:, None, None] * np.array([0, 0, 1.0])
        return self.sheet(np.array([x, y, z]) + way[None] * r + out * thick, kind, out, True)

    def disc(self, x, y, z, r, kind, turns=24):
        a = np.linspace(0, 2 * np.pi, self.of(turns, 10), endpoint=False)
        p = np.array([x, y, z]) + np.array([0.001, r / 2, r])[:, None, None] * np.stack([np.sin(a), np.cos(a), 0 * a], -1)[None]
        return self.put(p, np.broadcast_to([0, 0, 1.0], p.shape), kind, True)

    def star(self, x, y, z, r, deep, kind=GOLD, points=8, waist=0.42):
        """With ridges, on the wall."""
        a = np.arange(points * 2) * np.pi / points
        q = np.where(np.arange(points * 2) % 2 == 0, r, r * waist)
        rim, top = np.stack([x + np.sin(a) * q, y + np.cos(a) * q, np.full(len(a), z)], -1), np.array([x, y, z + deep])
        for i in range(points * 2):
            p = np.stack([rim[i], rim[(i + 1) % (points * 2)], top])
            n = np.cross(p[1] - p[0], p[2] - p[0])
            self.parts.append((p, np.tile(n / np.linalg.norm(n) * np.sign(n[2]), (3, 1)), kind, np.array([[0, 1, 2]] if n[2] > 0 else [[0, 2, 1]])))
        return self

    def done(self, place):
        """Bent round the hall, with its light."""
        v, n, c, f, start = [], [], [], [], 0
        for p, q, kind, tri in self.parts:
            v.append(p)
            n.append(q)
            c.append(np.tile(kind, (len(p), 1)))
            f.append(tri + start)
            start += len(p)
        p, q, kind, f = np.concatenate(v), np.concatenate(n), np.concatenate(c), np.concatenate(f)
        a, far = p[:, 0] / WALL, WALL - p[:, 2]
        v = np.stack([np.sin(a) * far, p[:, 1], -np.cos(a) * far], 1)
        along = q[:, 0] * WALL / far
        n = np.stack([along * np.cos(a) - q[:, 2] * np.sin(a), q[:, 1], along * np.sin(a) + q[:, 2] * np.cos(a)], 1)
        n /= np.linalg.norm(n, axis=1, keepdims=True)
        open_, seen = light_of(place, v, n, 0.03)
        return v, n, color(open_, seen, kind), f


def bay_of(fine):
    m, spring = Cut(fine), 3.3
    m.wall(1.5, HALF, spring, 0.45, 5.2, -0.12, (STONE, STONE))
    m.arch([(1.5, -0.12), (1.5, -0.32), (1.36, -0.32)], STONE, 0.5, spring)
    # Round the arch: two flat bands and a roll.
    m.arch([(1.725, -0.12), (1.69, 0.03), (1.6, 0.03), (1.6, 0.06), (1.5, 0.06), (1.5, -0.12)], STONE, spring, spring, ups=0)
    m.roll(1.68, 0.045, 0.042, GOLD, spring, spring, ups=0)
    m.roll(1.4, -0.27, 0.05, GOLD, 0.6, spring)
    m.niche(1.31, -0.32, 1.12, -0.2, 0.6, spring, 10, 0.11)
    for s in (-1, 1):
        ends = (True, False) if s > 0 else (False, True)
        x0, x1 = sorted((s * 1.415, s * HALF))
        m.block(x0, x1, -0.12, 0.28, [(STONE, [(0, 0.5), (0, 0.55)]), (STONE, [(0, 0.55), (-0.012, 0.562)])], ends=ends, lid=0.15, long_=2)
        m.column(s * 1.6, 0.1, 0.082, 0.56, 3.09, 9)
        x0, x1 = sorted((s * 1.39, s * HALF))
        m.block(x0, x1, -0.3, 0.27, [(STONE, [(-0.03, 3.09), (-0.03, 3.13)]), (STONE, [(-0.03, 3.13), (-0.022, 3.165), (0.0, 3.19)]), (STONE, [(0, 3.19), (0.012, 3.19)]), (STONE, [(0.012, 3.19), (0.012, 3.285), (0.0, 3.3)])], ends=ends, lid=0.4, under=True, long_=2)
        m.hoop(s * HALF, 4.72, -0.12, 0.21, 0.03)
    # The rings and stars stand between two bays, and each has a half of them.
    m.star(HALF, 4.72, -0.12, 0.15, 0.05).star(-HALF, 4.72, -0.12, 0.15, 0.05)
    return m


def halved(m):
    """Leaves out what lies beyond the bay."""
    m.parts = [(p, n, kind, f[np.abs(p[f][:, :, 0].mean(1)) < HALF + 1e-6]) for p, n, kind, f in m.parts]
    return m


def bay():
    made = [halved(bay_of(fine)).done(bay_place) for fine in (1.0, 0.5)]
    write("d88_bay", [("fine", *made[0]), ("plain", *made[1])])
    print("bay", len(made[0][3]), len(made[1][3]))


def throne_of(fine):
    m, spring = Cut(fine), 4.72
    m.wall(3.0, 4.95, spring, 0.45, 8.0, -0.12, (STONE, LAPIS), 44)
    m.arch([(3.0, -0.12), (3.0, -0.3), (2.8, -0.3), (2.8, -0.55), (2.66, -0.55)], STONE, 0.5, spring, 44)
    m.roll(2.7, -0.5, 0.07, GOLD, 0.6, spring, 44).roll(3.12, -0.1, 0.09, GOLD, 0.5, spring, 44)
    m.roll(2.9, -0.25, 0.08, GOLD, 0.5, spring, 120 if fine == 1 else 60, 12, 48 if fine == 1 else 4, rope=26 if fine == 1 else 0)
    m.niche(2.6, -0.55, 1.25, -0.45, 0.6, spring, 13, 0.2, 28)
    # Rays, long and short, each with a ridge.
    for i in range(-15, 16):
        a, last, wide = np.pi * i / 30, 3.93 if i % 2 == 0 else 3.63, 0.12 if i % 2 == 0 else 0.09
        last = min(last, 3.17 / np.cos(a)) # Those at the top end below the cornice.
        if last < 3.3:
            continue
        w, s = np.array([np.sin(a), np.cos(a), 0]), np.array([np.cos(a), -np.sin(a), 0])
        o = np.array([0, spring, 0])
        for side in (-1, 1):
            p = np.array([[o + w * 3.17 + s * side * wide + [0, 0, -0.12], o + w * 3.17 + [0, 0, -0.03]], [o + w * last + [0, 0, -0.12], o + w * last + [0, 0, -0.115]]])
            m.sheet(p, GOLD, s * side + [0, 0, 1.0])
    # Three steps, each with a rounded edge and a thread of gold under it.
    y = 0.0
    for front, top, wide, back in ((2.3, 0.18, 4.4, 0.3), (1.9, 0.36, 4.0, 0.3), (1.5, 0.54, 3.6, -0.12)):
        e = top - 0.05
        m.block(-wide, wide, back, front, [(STONE, [(-0.03, y), (-0.03, e - 0.022)]), (GOLD, [(-0.03, e - 0.022), (-0.012, e - 0.011), (-0.012, e)]), (STONE, [(-0.012, e), (0.0, e)]), (STONE, [(0, e), (0, top - 0.018), (-0.005, top - 0.005), (-0.018, top)])],
                c=0.05, lid=0.46 if back > 0 else 1.7, long_=28)
        y = top
    # What Justinian sits on.
    m.block(-1.75, 1.75, -1.6, 1.05, [(STONE, [(0.05, 0.54), (0.05, 0.61)]), (GOLD, [(0.05, 0.61), (0.04, 0.63), (0.015, 0.64)]), (STONE, [(0, 0.64), (0, 1.03)]), (GOLD, [(0, 1.03), (0.02, 1.035), (0.03, 1.05)]), (STONE, [(0.03, 1.05), (0.055, 1.05)]), (STONE, [(0.055, 1.05), (0.055, 1.135), (0.04, 1.15)])],
            c=0.04, lid=1.75, long_=12)
    for s in (-1, 1):
        for cx in (3.5, 4.85):
            m.block(s * cx - 0.27, s * cx + 0.27, -0.15, 0.39, [(STONE, [(0, 0.5), (0, 0.6)]), (STONE, [(0, 0.6), (-0.018, 0.618)])], c=0.02, lid=0.27, long_=2)
            m.column(s * cx, 0.12, 0.15, 0.615, 4.79, 6, 2.6 * s)
        x0, x1 = sorted((s * 3.15, s * 5.43))
        m.block(x0, x1, -0.5, 0.36, [(STONE, [(-0.03, 4.79), (-0.03, 4.86)]), (GOLD, [(-0.03, 4.86), (-0.02, 4.875), (-0.005, 4.88)]), (STONE, [(-0.005, 4.88), (-0.005, 4.98)]), (STONE, [(-0.005, 4.98), (0.005, 5.015), (0.035, 5.035)]), (STONE, [(0.035, 5.035), (0.035, 5.085), (0.02, 5.1)])], lid=0.43, under=True, long_=8)
        # The panel between the columns: circles in a frame.
        x, z = s * 4.18, -0.12
        for cy in (1.6, 2.6, 3.6):
            m.disc(x, cy, z + 0.006, 0.42, LAPIS, 32)
            for r, thick in ((0.42, 0.03), (0.26, 0.018)):
                m.hoop(x, cy, z, r, thick, GOLD, 40)
            m.star(x, cy, z + 0.006, 0.17, 0.05, GOLD, 12)
        for (xa, ya), (xb, yb), out in (((-0.48, 1.0), (-0.48, 4.2), (1, 0)), ((0.48, 1.0), (0.48, 4.2), (1, 0)), ((-0.5, 1.0), (0.5, 1.0), (0, 1)), ((-0.5, 4.2), (0.5, 4.2), (0, 1))):
            b, t = np.linspace(0, np.pi, 5), np.linspace(0, 1, m.of(8) + 1)
            way = np.cos(b)[None, :, None] * np.array([*out, 0.0]) + np.sin(b)[None, :, None] * np.array([0, 0, 1.0])
            p = np.array([x + xa, ya, z]) + t[:, None, None] * np.array([xb - xa, yb - ya, 0]) + way * 0.022
            m.sheet(p, GOLD, np.broadcast_to(way, p.shape))
        # A pier, on which the cornices of the drum end.
        x0, x1 = sorted((s * 4.93, s * 5.41))
        m.block(x0, x1, -0.5, -0.03, [(STONE, [(0, 0.5), (0, 2.6), (0, 4.8)])], long_=2)
        m.block(x0, x1, -0.5, 0.3, [(STONE, [(0.03, 5.1), (0.03, 5.2)]), (GOLD, [(0.03, 5.2), (0.02, 5.22), (0, 5.23)]), (STONE, [(0, 5.23), (0, 6.5), (0, 7.76)]), (GOLD, [(0, 7.76), (0.02, 7.77), (0.03, 7.79)]), (STONE, [(0.03, 7.79), (0.03, 8.04)])], long_=2)
        for h in (5.75, 6.5, 7.25):
            m.disc(s * 5.17, h, 0.302, 0.17, LAPIS, 24).hoop(s * 5.17, h, 0.3, 0.17, 0.016).star(s * 5.17, h, 0.304, 0.12, 0.03)
    return m


def throne():
    made = [throne_of(fine).done(throne_place) for fine in (1.0, 0.5)]
    solid = trimesh.util.concatenate([block((-1.8, 0.0, -28), (1.8, 6.0, -25.2)), block((-3.4, 0.0, -27), (3.4, 0.54, -24.9))])
    ramp = mesh([[-4.4, 0, -23.6], [4.4, 0, -23.6], [3.4, 0.54, -24.9], [-3.4, 0.54, -24.9], [-5.2, 0, -25.2], [5.2, 0, -25.2]], [[0, 1, 2], [0, 2, 3], [4, 0, 3], [1, 5, 2]])
    if ramp.face_normals[0][1] < 0:
        ramp = mesh(ramp.vertices, ramp.faces[:, ::-1])
    solid = trimesh.util.concatenate([solid, double(ramp)])
    write("d88_throne", [("fine", *made[0]), ("plain", *made[1]), ("solid", solid.vertices, None, None, solid.faces)])
    print("throne", len(made[0][3]), len(made[1][3]))


def kneel():
    """A round tongue of stone that reaches out into the pond, with two hollows worn by knees. It is laid out where it stands."""
    r, a = np.concatenate([np.linspace(0.001, 0.98, 30), [1.15, 1.3, 1.46]]), np.linspace(0, 2 * np.pi, 96, endpoint=False)
    x, q = r[:, None] * np.sin(a)[None], r[:, None] * np.cos(a)[None]
    e = 0.02
    n = np.stack([worn(x - e, q) - worn(x + e, q), np.full(x.shape, 2 * e), worn(x, q - e) - worn(x, q + e)], -1)
    way = np.stack([np.sin(a), 0 * a, np.cos(a)], -1)
    m = Cut()
    m.put(np.stack([x, WATER + worn(x, q), TONGUE + q], -1), n, STONE, True)
    def round_(outline, kind):
        o = np.asarray(outline, float)
        slope = np.gradient(o, axis=0)
        p = np.array([0, WATER, TONGUE]) + way[None] * o[:, None, :1] + o[:, None, 1:] * np.array([0, 1.0, 0])
        m.put(p, way[None] * slope[:, None, 1:] - slope[:, None, :1] * np.array([0, 1.0, 0]), kind, True)
    b = np.linspace(-0.6, np.pi, 11)
    round_([(1.5 + 0.055 * np.cos(t), 0.172 + 0.055 * np.sin(t)) for t in b], GOLD)
    round_([(1.525, -0.01), (1.525, 0.15)], LAPIS)
    round_([(1.525, 0.012), (1.54, 0.02), (1.525, 0.03)], GOLD)
    v, n, c, f = (np.concatenate(q) for q in zip(*[(p, n, np.tile(kind, (len(p), 1)), f) for p, n, kind, f in m.parts]))
    f = np.concatenate([part[3] + start for part, start in zip(m.parts, np.cumsum([0] + [len(part[0]) for part in m.parts]))])
    f = f[(np.hypot(v[f][:, :, 0], v[f][:, :, 2]).min(1) < 18.56)] # The next step of the shore lies over the rest.
    open_, seen = light_of(kneel_place, v, n, 0.02)
    flat = at(np.linspace(0, 360, 25)[:-1], 1.5, WATER + 0.18) + [0, 0, TONGUE]
    low = at(np.linspace(0, 360, 25)[:-1], 2.9, WATER - 0.43) + [0, 0, TONGUE]
    solid = grid(np.stack([flat, low]), True)
    lid = mesh(np.concatenate([flat, [[0, WATER + 0.17, TONGUE]]]), [[i, (i + 1) % 24, 24] for i in range(24)])
    solid = double(trimesh.util.concatenate([solid, lid]))
    write("d88_kneel", [("part_0", v, n, color(open_, seen, c), f), ("solid", solid.vertices, None, None, solid.faces)])
    print("kneel", len(f))
