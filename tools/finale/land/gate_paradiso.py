"""The gate and the slab of Paradiso, for gates.py. Nothing here is carved from distances: each molding, column,
star and ray is a mesh of its own, all gold or all lapis. So the border between the two is as clean as the shape itself.

The gate is built as its right half and turned over for the left one. A place on the arch is given by how far
along it is (`s`, up the side and then round), how far out from the middle of the opening (`h`), and z.
Ornaments are drawn on a flat sheet (u, v, and w out of it), and a function lays the sheet on the gate.
"""
import numpy as np

SPRING = 1.7 # Where the arch begins.
TAU = 2 * np.pi
ORDERS = [(0.86, -0.06), (1.06, 0.08), (1.26, 0.2)] # The steps of the arch: how far out, and where its front is.
GOLD, LAPIS = 1.0, 0.0


class Work:
    """Collects parts. A point belongs to one part, so its normal and its paint are never shared with another."""

    def __init__(self):
        self.points, self.normals, self.paint, self.faces, self.count = [], [], [], [], 0

    def add(self, p, f, gold):
        p, f = np.asarray(p, float), np.asarray(f)
        a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
        cross = np.cross(b - a, c - a)
        keep = np.linalg.norm(cross, axis=1) > 1e-9
        f, cross = f[keep], cross[keep]
        n = np.zeros_like(p)
        for i in range(3):
            np.add.at(n, f[:, i], cross)
        used, back = np.unique(f, return_inverse=True)
        p, n, f = p[used], n[used], back.reshape(-1, 3)
        self.points.append(p)
        self.normals.append(n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12))
        self.paint.append(np.full(len(p), gold))
        self.faces.append(f + self.count)
        self.count += len(p)

    def grid(self, p, gold, round_=False, along=False, keep=None):
        """A sheet of points [i, j]. It faces the way of i crossed with j. `round_` closes j, and `along` closes i."""
        a, b = p.shape[:2]
        i, j = np.meshgrid(np.arange(a if along else a - 1), np.arange(b if round_ else b - 1), indexing="ij")
        i, j = i.ravel(), j.ravel()
        k, m = (i + 1) % a, (j + 1) % b
        q = [i * b + j, k * b + j, k * b + m, i * b + m]
        p = p.reshape(-1, 3)
        if keep is not None:
            seen = keep((p[q[0]] + p[q[1]] + p[q[2]] + p[q[3]]) / 4)
            q = [c[seen] for c in q]
        self.add(p, np.concatenate([np.column_stack([q[0], q[1], q[2]]), np.column_stack([q[0], q[2], q[3]])]), gold)

    def loose(self, corners, gold):
        """Flat triangles [n, 3, 3], with sharp edges."""
        self.add(corners.reshape(-1, 3), np.arange(len(corners) * 3).reshape(-1, 3), gold)

    def all(self):
        return np.concatenate(self.points), np.concatenate(self.normals), np.concatenate(self.paint), np.concatenate(self.faces)

    def both(self, middle):
        """This half, the same turned over, and what stands in the middle."""
        p, n, g, f = self.all()
        q, m, h, e = middle.all()
        over = np.array([-1.0, 1, 1])
        return (np.concatenate([p, p * over, q]), np.concatenate([n, n * over, m]), np.concatenate([g, g, h]),
                np.concatenate([f, f[:, ::-1] + len(p), e + 2 * len(p)]))


# --- The arch -------------------------------------------------------------------------------------------

def on_arch(turn, h, z):
    """`turn` below 0 is so many meters down the side, above 0 an angle from the spring to the top."""
    a = np.clip(turn, 0, None)
    return np.stack(np.broadcast_arrays(np.cos(a) * h, SPRING + np.sin(a) * h + np.clip(turn, None, 0), z), -1)


def steps(low, side=0.35, turns=24):
    return np.concatenate([np.linspace(low - SPRING, 0, max(1, round((SPRING - low) / side)) + 1), np.linspace(0, np.pi / 2, turns + 1)[1:]])


def sweep(work, profile, gold, low=0.3, turns=24, side=0.35):
    """A molding along the arch. The profile is (h, z), from the outer side over the front to the opening."""
    t = steps(low, side, turns)[:, None]
    profile = np.array(profile, float)
    work.grid(on_arch(t, profile[None, :, 0], profile[None, :, 1]), gold)


def flats(work, profile, gold, longest=0.4, **more):
    """The same with a sharp edge at each point of the profile."""
    for a, b in zip(profile[:-1], profile[1:]):
        n = max(1, int(np.ceil(np.hypot(b[0] - a[0], b[1] - a[1]) / longest)))
        sweep(work, np.linspace(a, b, n + 1), gold, **more)


def roll(h, z, r, start, end, n):
    """Part of a round bar, as a profile. 0 degrees is outward, 90 is to the front."""
    a = np.radians(np.linspace(start, end, n + 1))
    return np.column_stack([h + np.cos(a) * r, z + np.sin(a) * r])


def sheet(base, z=0.0, way="out"):
    """Lays (s, v, w) on the arch. s is in meters along it at `base` from its middle, from the floor up."""
    def lay(s, v, w):
        turn = np.where(s < SPRING, s - SPRING, (s - SPRING) / base)
        if way == "out": # The outer side. v is z.
            return on_arch(turn, base + w, v)
        if way == "in": # The side in the opening. v is -z.
            return on_arch(turn, base - w, -v)
        if way == "front": # v is toward the opening.
            return on_arch(turn, base - v, z + w)
        return on_arch(turn, base + v, z - w) # The back.
    return lay


# --- Ornaments ------------------------------------------------------------------------------------------

def star(work, lay, at, points, r, inner, high, turn=0.0, lift=0.002):
    a = turn + np.arange(points * 2) * np.pi / points + np.pi / 2
    far = np.where(np.arange(points * 2) % 2 == 0, r, inner)
    u, v = at[0] + np.cos(a) * far, at[1] + np.sin(a) * far
    edge = lay(u, v, np.full(len(u), lift))
    top = np.broadcast_to(lay(np.array([at[0]]), np.array([at[1]]), np.array([high])), edge.shape)
    work.loose(np.stack([top, edge, np.roll(edge, -1, 0)], 1), GOLD)


def ring(work, lay, at, r, thick, around=None, across=None):
    around, across = around or int(16 + 60 * r), across or (4 if thick > 0.0135 else 3)
    a, b = np.arange(around) / around * TAU, np.linspace(np.pi, 0, across + 1)
    far = r - np.cos(b)[None, :] * thick
    work.grid(lay(at[0] + np.cos(a)[:, None] * far, at[1] + np.sin(a)[:, None] * far, np.broadcast_to(np.sin(b)[None, :] * thick, (around, across + 1))), GOLD, along=True)


def dome(work, lay, at, r, high=None, around=8, up=2, gold=GOLD):
    a, b = np.arange(around) / around * TAU, np.linspace(0, np.pi / 2, up + 1)
    far = np.cos(b)[:, None] * r
    work.grid(lay(at[0] + np.cos(a)[None] * far, at[1] + np.sin(a)[None] * far, np.broadcast_to(np.sin(b)[:, None] * (high or r), (up + 1, around))).swapaxes(0, 1), gold, along=True)


def bar(work, lay, a, b, profile, piece=0.14):
    """A straight molding from a to b, both along u or both along v. The profile is (aside, w)."""
    a, b = np.array(a, float), np.array(b, float)
    far = np.linalg.norm(b - a)
    way = (b - a) / far
    aside = np.array([way[1], -way[0]])
    t = np.linspace(0, far, max(1, int(np.ceil(far / piece))) + 1)
    for part in profile:
        part = np.array(part, float)
        u = a[0] + way[0] * t[:, None] + aside[0] * part[None, :, 0]
        v = a[1] + way[1] * t[:, None] + aside[1] * part[None, :, 0]
        work.grid(lay(u, v, np.broadcast_to(part[None, :, 1], u.shape))[:, ::-1], GOLD)


def bead_of(r, n=3):
    a = np.linspace(np.pi, 0, n + 1)
    return [np.column_stack([np.cos(a) * r, np.sin(a) * r])]


def rib(half, high):
    """A rib with a round back between two flat edges."""
    a = np.linspace(np.pi, 0, 5)
    wide = half * 0.62
    low = high * 0.42
    return [[(-half, 0), (-half, low)], [(-half, low), (-wide, low)], np.column_stack([np.cos(a) * wide, low + np.sin(a) * (high - low)]), [(wide, low), (half, low)], [(half, low), (half, 0)]]


def frame(work, lay, low, high, r):
    (a, b), (c, d) = low, high
    for start, end in (((a, b), (c, b)), ((c, b), (c, d)), ((c, d), (a, d)), ((a, d), (a, b))):
        bar(work, lay, start, end, bead_of(r))
    for at in ((a, b), (c, b), (c, d), (a, d)): # Knobs over the corners.
        dome(work, lay, at, r * 1.9, r * 1.7, 6, 1)


def crescent(work, lay, at, r, turn):
    a = np.linspace(-2.3, 2.3, 19)
    outer = np.column_stack([np.cos(a), np.sin(a)]) * r
    reach = np.cos(a / 2.3 * np.pi / 2)
    inner = outer * (1 - 0.62 * reach)[:, None] + np.array([0.1 * r, 0]) * reach[:, None]
    ridge = outer * 0.62 + inner * 0.38
    c, s = np.cos(turn), np.sin(turn)
    p = np.stack([outer, ridge, inner], 1) @ np.array([[c, s], [-s, c]]) + np.array(at)
    w = np.stack([0 * a, 0.03 * reach, 0 * a], 1) + 0.003
    q = lay(p[..., 0], p[..., 1], w)
    work.grid(q[:, :2], GOLD)
    work.grid(q[:, 1:], GOLD)


def small_stars(work, lay, low, high, taken, apart=0.105, seed=1):
    """Fills what is left of a panel. `taken` are circles (u, v, r) that already hold something."""
    chance = np.random.default_rng(seed)
    across, up = max(1, round((high[0] - low[0]) / apart)), max(1, round((high[1] - low[1]) / apart))
    for i in range(across + 1):
        for j in range(up + 1):
            if (i + j) % 2:
                continue
            u = low[0] + (high[0] - low[0]) * i / across
            v = low[1] + (high[1] - low[1]) * j / up
            if any(np.hypot(u - x, v - y) < r for x, y, r in taken):
                continue
            r = chance.choice([0.013, 0.017, 0.024])
            star(work, lay, (u, v), 5, r, r * 0.42, r * 0.4, chance.uniform(0, 1))


def sun(work, lay, at, r, flames=8):
    """Straight rays before others, round a boss."""
    star(work, lay, at, flames, r * 0.8, r * 0.36, r * 0.055, np.pi / flames)
    star(work, lay, at, flames, r, r * 0.34, r * 0.1)
    ring(work, lay, at, r * 0.31, r * 0.035)
    dome(work, lay, at, r * 0.25, min(r * 0.19, 0.054), 16, 4)


def panel(work, lay, low, high, r, moon=None, seed=1):
    """One field of lapis: a thin frame, a sun or a moon in rings, and stars."""
    at = ((low[0] + high[0]) / 2, (low[1] + high[1]) / 2)
    inside = 0.05
    a, b = (low[0] + inside, low[1] + inside), (high[0] - inside, high[1] - inside)
    frame(work, lay, a, b, 0.008)
    ring(work, lay, at, r, 0.013)
    ring(work, lay, at, r * 0.89, 0.006)
    if moon is None:
        sun(work, lay, at, r * 0.8)
    else:
        crescent(work, lay, at, r * 0.6, moon)
        way = (at[0] + np.cos(moon + np.pi) * r * 0.1 * -1, at[1] - np.sin(moon + np.pi) * r * 0.1)
        star(work, lay, way, 8, r * 0.27, r * 0.09, 0.022)
        for k in range(12):
            t = k * TAU / 12
            dome(work, lay, (at[0] + np.cos(t) * r * 0.76, at[1] + np.sin(t) * r * 0.76), 0.012, None, 6, 1)
    taken = [(*at, r + 0.05)]
    for u in (a[0] + 0.09, b[0] - 0.09):
        for v in (a[1] + 0.09, b[1] - 0.09):
            star(work, lay, (u, v), 8, 0.05, 0.017, 0.016)
            taken.append((u, v, 0.085))
    small_stars(work, lay, (a[0] + 0.045, a[1] + 0.045), (b[0] - 0.045, b[1] - 0.045), taken, seed=seed)


# --- The columns ----------------------------------------------------------------------------------------

def in_sight(half, front, shaft=False):
    """Leaves out what is inside the step a column stands in, and of a shaft what its capital hides."""
    def seen(p):
        h = np.where(p[:, 1] > SPRING, np.hypot(p[:, 0], p[:, 1] - SPRING), p[:, 0])
        return (h < half + 0.004) & (p[:, 2] > front - 0.004) & ~(shaft & (p[:, 1] > 1.52) & (p[:, 1] < 1.66) & (p[:, 0] > half - 0.2))
    return seen


def fine_steps(low, middle, piece):
    t = steps(low, piece, max(1, round(np.pi / 2 * middle / piece)))
    return t, np.where(t < 0, t, t * middle)


def rope(work, half, front, pitch=0.8):
    """Four strands of gold. Each is a sheet of its own along the twist, so the grooves between them are sharp."""
    middle, z = half - 0.075, front + 0.06
    t, s = fine_steps(0.42, middle, 0.044)
    away, thick = 0.044, 0.034 # A strand from the middle of the rope, and its own radius.
    edge = np.pi - np.arcsin(away * np.sin(np.pi / 4) / thick) - np.pi / 4 # Where two strands meet, seen from a strand's middle.
    a = np.linspace(-1, 1, 6) * (np.pi - edge)
    x, y = away + np.cos(a) * thick, np.sin(a) * thick
    far, off = np.hypot(x, y), np.arctan2(y, x)
    for k in range(4):
        angle = off[None] + s[:, None] * TAU / pitch + k * TAU / 4
        work.grid(on_arch(t[:, None], middle + np.cos(angle) * far, z + np.sin(angle) * far), GOLD, keep=in_sight(half, front, True))


def ribboned(work, half, front, r=0.069, pitch=0.62):
    """A shaft of lapis with two bands of gold wound round it."""
    middle, z = half - 0.075, front + 0.06
    seen = in_sight(half, front, True)
    sweep(work, roll(middle, z, r, -60, 150, 9), LAPIS, 0.42, 28)
    t, s = fine_steps(0.42, middle, 0.046)
    for band in range(2):
        for part in ([(-0.30, -0.002), (-0.26, 0.007)], [(-0.26, 0.007), (0, 0.012), (0.26, 0.007)], [(0.26, 0.007), (0.30, -0.002)]):
            part = np.array(part)
            angle = part[None, :, 0] + s[:, None] * TAU / pitch + band * np.pi
            far = r + part[None, :, 1]
            work.grid(on_arch(t[:, None], middle + np.cos(angle) * far, z + np.sin(angle) * far), GOLD, keep=seen)


def turned(work, x, z, profile, leaves=None, around=18, keep=None):
    """Something spun on an upright axis. `leaves(angle, y)` moves its points out and up."""
    profile = np.array(profile, float)
    a = np.arange(around) / around * TAU
    far, up = np.broadcast_arrays(profile[None, :, 0], profile[None, :, 1], a[:, None])[:2]
    if leaves:
        more, higher = leaves(a[:, None], up)
        far, up = far + more, up + higher
    work.grid(np.stack([x + np.cos(a)[:, None] * far, up, z + np.sin(a)[:, None] * far], -1)[::-1], GOLD, along=True, keep=keep)


def block(work, low, high, gold=GOLD):
    (a, b, c), (d, e, f) = low, high
    for o, i, j in (((a, b, f), (d - a, 0, 0), (0, e - b, 0)), ((d, b, c), (a - d, 0, 0), (0, e - b, 0)), ((d, b, f), (0, 0, c - f), (0, e - b, 0)),
                    ((a, b, c), (0, 0, f - c), (0, e - b, 0)), ((a, e, f), (d - a, 0, 0), (0, 0, c - f)), ((a, b, c), (d - a, 0, 0), (0, 0, f - c))):
        o, i, j = (np.array(k, float) for k in (o, i, j))
        work.add([o, o + i, o + i + j, o + j], [[0, 1, 2], [0, 2, 3]], gold)


def ends(work, half, front):
    """The base and the capital of a column."""
    x, z = half - 0.075, front + 0.06
    a = np.linspace(-np.pi / 2, np.pi / 2, 4)
    seen = in_sight(half, front)
    torus = lambda r, y, thick: [(r + np.cos(b) * thick, y + np.sin(b) * thick) for b in a]
    turned(work, x, z, [*torus(0.068, 0.34, 0.02), (0.073, 0.367), (0.07, 0.378), (0.072, 0.388), *torus(0.066, 0.402, 0.014), (0.066, 0.43)], keep=seen)
    turned(work, x, z, [(0.066, 1.485), *torus(0.066, 1.505, 0.012), (0.066, 1.52)], keep=seen)
    # Two rows of leaves that bend out at their tips. The first column must not narrow the opening.
    wider = 0.0 if half < 1 else 0.008
    for low, high, turn, wide in ((1.515, 1.60, 0.0, 0.004), (1.565, 1.664, np.pi / 8, 0.005 + wider * 1.5)):
        rows = [(0.078 + wide * k ** 2.5, low + (high - low) * k) for k in (0, 0.45, 0.8, 1.0)] + [(0.068, high - 0.008)]

        def leaf(t, y):
            k = np.clip((y - low) / (high - low), 0, 1)
            fold = np.abs(np.cos((t + turn) * 4)) ** 0.7 # 1 on the back of a leaf, 0 between two.
            return (fold - 0.5) * 0.018 * np.clip(k * 3, 0.3, 1), (fold - 1) * 0.030 * k ** 3
        turned(work, x, z, rows, leaf, 32, seen)
    r = 0.085 + wider
    for low, high, far in ((1.662, 1.674, r - 0.008), (1.674, 1.700, r), (1.700, 1.712, r - 0.006)):
        block(work, (x - far, low, z - far), (x + far, high, z + far))


# --- The foot -------------------------------------------------------------------------------------------

FOOT = [(0.70, -1.385), (0.70, 0.09), (0.885, 0.09), (0.885, 0.23), (1.085, 0.23), (1.085, 0.35), (1.285, 0.35), (1.285, 0.42), (1.62, 0.42), (1.62, -1.45), (0.0, -1.45)]


def foot(work):
    corners = np.array(FOOT)
    way = np.diff(corners, axis=0)
    long = np.linalg.norm(way, axis=1)
    way /= long[:, None]
    out = np.column_stack([-way[:, 1], way[:, 0]]) # The way it goes, crossed with up.
    before, after = np.vstack([np.zeros(2), out]), np.vstack([out, np.zeros(2)])
    a = np.linspace(np.pi / 2, -np.pi / 2, 5)
    layers = [(GOLD, [(0, -0.1), (0, 0.035)]), (GOLD, [(0, 0.035), (0.004, 0.045), (0.012, 0.052), (0.016, 0.065)]),
              (LAPIS, [(0.0165, 0.06), (0.0165, 0.25)]), (GOLD, [(0.018, 0.242), (0.013, 0.243), (0.0105, 0.249), (0.013, 0.255), (0.013, 0.258), (0.008, 0.270), (0, 0.276)]),
              (GOLD, [(0, 0.276), (0, 0.312)]), (GOLD, [(0, 0.312), (0.008, 0.32)])]
    for gold, profile in layers:
        profile = np.array(profile)
        put = corners[:, None] - (before + after)[:, None] * profile[None, :, :1]
        p = np.stack([put[..., 0], np.broadcast_to(profile[None, :, 1], put.shape[:2]), put[..., 1]], -1)
        for i in range(len(corners) - 1):
            t = np.linspace(0, 1, max(1, int(np.ceil(long[i] / 0.35))) + 1)[:, None, None]
            work.grid(p[i][None] * (1 - t) + p[i + 1][None] * t, gold)
    for i in range(len(corners) - 1):
        if long[i] < 0.13:
            continue
        start, along_, o = corners[i], way[i], out[i]
        lay = lambda u, v, w: np.stack([start[0] + along_[0] * u + o[0] * (w - 0.0165), v, start[1] + along_[1] * u + o[1] * (w - 0.0165)], -1)
        middle_edge = i == len(corners) - 2
        far = long[i]
        n = max(1, round(far / 0.15 - 0.3))
        for k in range(n):
            u = far * (k + 0.5) / n
            star(work, lay, (u, 0.152), 4 if k % 2 == n // 2 % 2 or middle_edge and k % 2 else 8, 0.052, 0.018, 0.013)
            if k:
                dome(work, lay, (far * k / n, 0.152), 0.009, None, 6, 1)
    y = 0.3195
    for x0, x1, z1 in ((0.70, 0.885, 0.09), (0.885, 1.085, 0.23), (1.085, 1.285, 0.35), (1.285, 1.62, 0.42)):
        for z0, z2 in ((-1.449, -0.9), (-0.9, -0.3), (-0.3, z1 - 0.004)):
            x2 = x1 - (0.006 if x1 == 1.62 else 0)
            work.add([(x0, y, z2), (x2, y, z2), (x2, y, z0), (x0, y, z0)], [[0, 1, 2], [0, 2, 3]], GOLD)


# --- The gate -------------------------------------------------------------------------------------------

def rays(work, middle):
    """The painter's sun: straight rays, and between them shorter ones that wave and end in a pearl."""
    for n in range(15):
        to = middle if n == 0 else work
        turn = np.pi / 2 - n * np.pi / 28
        tall = 0.62 if n % 2 == 0 else 0.385
        q = np.linspace(0, 1, 4 if n % 2 == 0 else 11)
        o = -0.05 + (tall + 0.05) * q
        wide = 0.074 * np.clip(1 - o / tall, 0, 1) + (0.006 if n % 2 else 0)
        wide = np.minimum(wide, 0.074)
        thick = 0.045 * (1 - 0.75 * q)
        middle_line = 0.03 * np.sin(np.maximum(o, 0) * 14) * (n % 2)
        edges = [(middle_line + wide, 0 * q), (middle_line, thick), (middle_line - wide, 0 * q), (middle_line, -thick)]
        out, side = np.array([np.cos(turn), np.sin(turn), 0]), np.array([np.sin(turn), -np.cos(turn), 0])
        lines = [np.array([0, SPRING, -0.1]) + out * (1.5 + o)[:, None] + side * u[:, None] + np.array([0, 0, 1.0]) * w[:, None] for u, w in edges]
        for k in range(4):
            to.grid(np.stack([lines[k], lines[(k + 1) % 4]], 1)[:, ::-1][::-1], GOLD)
        if n % 2:
            at = np.array([0, SPRING, -0.1]) + out * (1.5 + tall + 0.008) + side * middle_line[-1]
            a, b = np.arange(8) / 8 * TAU, np.linspace(-np.pi / 2, np.pi / 2, 5)
            ball = np.stack([np.cos(a)[:, None] * np.cos(b), np.sin(a)[:, None] * np.cos(b), np.broadcast_to(np.sin(b), (8, 5))], -1)
            to.grid(at + ball * 0.022, GOLD, along=True)


def gate():
    work, middle = Work(), Work()
    # The stone, from the outer side over the front into the opening.
    flats(work, [(1.46, -1.40), (1.46, 0.23)], LAPIS)
    flats(work, [(1.5, 0.30), (1.26, 0.30), (1.26, 0.2), (1.06, 0.2), (1.06, 0.08), (0.86, 0.08), (0.86, -0.06), (0.70, -0.06), (0.70, -0.42)], LAPIS)
    flats(work, [(0.72, -0.42), (0.72, -1.385)], LAPIS)
    flats(work, [(0.735, -1.41), (1.47, -1.41)], LAPIS, longest=0.25)
    # The front.
    sweep(work, roll(1.53, 0.24, 0.075, -180, 190, 12), GOLD, turns=30)
    for h, z in ((1.253, 0.294), (1.053, 0.194), (0.853, 0.074)):
        sweep(work, roll(h + 0.004, z - 0.004, 0.014, -30, 210, 5), GOLD, turns=24)
    sweep(work, roll(0.711, -0.071, 0.012, 0, 270, 5), GOLD, turns=24)
    for h, r in ((1.286, 0.010), (1.303, 0.005), (1.418, 0.010)):
        sweep(work, roll(h, 0.30, r, 0, 180, 3), GOLD, turns=24)
    face = sheet(1.352, 0.30, "front")
    whole = SPRING + 1.352 * np.pi / 2
    n = round((whole - 0.36) / 0.13)
    for k in range(n):
        s = whole - (k + 0.5) * (whole - 0.36) / n
        dome(work, face, (s, 0), 0.042, 0.042, 10, 3)
        if k:
            for v in (-0.03, 0.03):
                dome(work, face, (s + (whole - 0.36) / n / 2, v), 0.010, None, 6, 1)
    for i, (half, front) in enumerate(ORDERS):
        ribboned(work, half, front) if i == 1 else rope(work, half, front)
        ends(work, half, front)
    rays(work, middle)
    # The sides and the top: panels between ribs, all inside the old outline.
    out = sheet(1.46)
    quarter = 1.46 * np.pi / 2
    top = SPRING + quarter
    strong = rib(0.03, 0.04)
    for z, r in ((0.128, strong), (-0.235, strong)):
        bar(work, out, (0.3, z), (SPRING, z), r, 0.3)
        bar(work, out, (SPRING, z), (top, z), r, 0.1)
    sweep(work, roll(1.47, -1.42, 0.03, -190, 80, 12), GOLD, turns=24)
    crossing = [0.345, SPRING, SPRING + quarter / 3, SPRING + quarter * 2 / 3, top]
    for s in crossing:
        bar(middle if s == top else work, out, (s, -1.41), (s, -0.235), strong, 0.6)
    for k in range(4):
        low, high = crossing[k] + 0.03, crossing[k + 1] - 0.03
        panel(work, out, (low, -1.385), (high, -0.265), 0.40 if k == 0 else 0.29, None if k % 2 == 0 else np.pi * 0.75, seed=k + 3)
    for k in range(8): # Under the lowest ray.
        star(work, out, (0.44 + k * 0.16, -0.053), *((8, 0.05, 0.017, 0.016) if k % 2 == 0 else (5, 0.03, 0.012, 0.01)))
        for z in (-0.135, 0.03):
            star(work, out, (0.52 + k * 0.16 if k < 7 else 0.36, z), 5, 0.016, 0.007, 0.006)
    # In the opening.
    within = sheet(0.72, way="in")
    quarter = 0.72 * np.pi / 2
    top = SPRING + quarter
    fine = rib(0.022, 0.02)
    for z in (-0.44, -1.35):
        bar(work, within, (0.3, -z), (SPRING, -z), fine, 0.3)
        bar(work, within, (SPRING, -z), (top, -z), fine, 0.06)
    crossing = [0.34, SPRING, SPRING + quarter / 2, top]
    for s in crossing:
        bar(middle if s == top else work, within, (s, 0.44), (s, 1.35), fine, 0.6)
    for k in range(3):
        panel(work, within, (crossing[k] + 0.022, 0.462), (crossing[k + 1] - 0.022, 1.328), 0.30 if k == 0 else 0.17, None if k != 1 else np.pi / 4, seed=k + 11)
    lip = sheet(0.70, way="in")
    long = SPRING + 0.70 * np.pi / 2 - 0.36
    for k in range(15):
        s = 0.36 + long * (k + 0.5) / 15
        star(work, lip, (s, 0.158), *((4, 0.034, 0.012, 0.008) if k % 2 else (5, 0.018, 0.008, 0.006)))
    back(work, middle)
    foot(work)
    middle.add([(-0.72, 0.3195, -1.385), (0.72, 0.3195, -1.385), (0.72, 0.3195, -1.449), (-0.72, 0.3195, -1.449)], [[0, 1, 2], [0, 2, 3]], GOLD) # The sill of the door behind.
    return work.both(middle)


def back(work, middle):
    """Behind: a ring of stars round a door that is only carved."""
    for h, z, r in ((0.745, -1.41, 0.034), (0.905, -1.41, 0.011), (1.375, -1.41, 0.013), (1.405, -1.41, 0.007)):
        sweep(work, roll(h, z, r, -180, 0, 6 if r > 0.02 else 3), GOLD, turns=24)
    half = work
    band = sheet(1.14, -1.41, "back")
    whole = SPRING + 1.14 * np.pi / 2
    n = 12
    for k in range(n):
        s = whole - k * (whole - 0.44) / (n - 1)
        big = k % 2 == 0
        work = middle if k == 0 else half
        star(work, band, (s, 0), *((8, 0.115, 0.04, 0.028) if big else (5, 0.05, 0.021, 0.014)))
        if big:
            ring(work, band, (s, 0), 0.142, 0.008)
        else:
            for u, v in ((0, 0.135), (0, -0.135)):
                star(work, band, (s + u, v), 5, 0.026, 0.011, 0.009)
    work = half
    row = sheet(0.84, -1.41, "back")
    whole = SPRING + 0.84 * np.pi / 2
    n = round((whole - 0.34) / 0.085)
    for k in range(n):
        dome(work, row, (whole - (k + 0.5) * (whole - 0.34) / n, 0), 0.026, 0.024, 8, 2)
    # The door. It is turned round, so its u goes to the west.
    door = lambda u, v, w: np.stack(np.broadcast_arrays(-u, v, -1.395 - w), -1)
    x, y = np.linspace(0, 0.76, 4), np.linspace(0.3, SPRING, 7)
    work.grid(door(-x[:, None], np.broadcast_to(y, (4, 7)), 0.0)[::-1], LAPIS)
    a, r = np.linspace(0, np.pi / 2, 13), np.linspace(0, 0.76, 4)
    work.grid(door(-np.cos(a)[:, None] * r, SPRING + np.sin(a)[:, None] * r, 0.0), LAPIS)
    at = (0, 1.62)
    ring(middle, door, at, 0.60, 0.016)
    ring(middle, door, at, 0.555, 0.007)
    ring(middle, door, at, 0.44, 0.010)
    for k in range(24):
        t = k * TAU / 24
        star(middle, door, (np.cos(t) * 0.498, at[1] + np.sin(t) * 0.498), 5, *((0.03, 0.012, 0.01) if k % 2 == 0 else (0.016, 0.007, 0.006)), t - np.pi / 2)
    star(middle, door, at, 16, 0.41, 0.17, 0.012, np.pi / 16)
    sun(middle, door, at, 0.36, 12)
    bar(middle, door, (-0.73, 0.955), (0.73, 0.955), rib(0.026, 0.03), 0.2)
    bar(middle, door, (-0.73, 0.335), (0.73, 0.335), rib(0.02, 0.025), 0.2)
    frame(middle, door, (-0.655, 0.40), (0.655, 0.885), 0.009)
    taken = []
    for u in (-0.42, 0, 0.42):
        ring(middle, door, (u, 0.642), 0.17, 0.009)
        if u:
            crescent(middle, door, (u, 0.642), 0.115, 0.0 if u < 0 else np.pi)
            star(middle, door, (u + (0.03 if u < 0 else -0.03), 0.642), 8, 0.05, 0.017, 0.015)
        else:
            star(middle, door, (u, 0.642), 8, 0.14, 0.048, 0.03)
        taken.append((u, 0.642, 0.2))
    small_stars(middle, door, (-0.61, 0.44), (0.61, 0.845), taken, 0.07, 5)


# --- The slab -------------------------------------------------------------------------------------------

ORBITS = [0.05, 0.12, 0.19, 0.26, 0.33, 0.4, 0.47, 0.54, 0.61]


def slab():
    """The nine heavens as rings, a star on each, over a field of small stars."""
    work = Work()
    front = 0.03
    flat = lambda u, v, w: np.stack(np.broadcast_arrays(u, v, front + w), -1)
    x, y = np.linspace(-0.72, 0.72, 9), np.linspace(0, 2.42, 14)
    work.grid(flat(x[:, None], y[None], 0.0), LAPIS)
    work.add([(0.72, 0, -0.08), (-0.72, 0, -0.08), (-0.72, 2.42, -0.08), (0.72, 2.42, -0.08)], [[0, 1, 2], [0, 2, 3]], LAPIS)
    for a, b in (((0.72, 0), (0.72, 2.42)), ((0.72, 2.42), (-0.72, 2.42)), ((-0.72, 2.42), (-0.72, 0)), ((-0.72, 0), (0.72, 0))):
        work.add([(*a, front), (*a, -0.08), (*b, -0.08), (*b, front)], [[0, 1, 2], [0, 2, 3]], LAPIS)
    at = (0, 1.55)
    for i, r in enumerate(ORBITS):
        ring(work, flat, at, r, 0.013 if i == 8 else 0.009, int(24 + 70 * r), 4)
        if i == 0:
            continue
        a = 2.4 * i + 0.6
        spot = (np.cos(a) * r, at[1] + np.sin(a) * r)
        if i == 8:
            star(work, flat, spot, 8, 0.05, 0.02, 0.03, a - np.pi / 2)
        else:
            dome(work, flat, spot, 0.026, None, 14, 5)
            ring(work, flat, spot, 0.034, 0.004)
    sun(work, flat, at, 0.046)
    for k in range(120): # The last two heavens are marked like a dial.
        t = k * TAU / 120
        far = 0.034 if k % 10 == 0 else 0.018 if k % 5 == 0 else 0.010
        star_at = lambda u, v, w: flat(np.cos(t) * (0.592 - u) - np.sin(t) * v, at[1] + np.sin(t) * (0.592 - u) + np.cos(t) * v, w)
        half = 0.0035
        u, v = np.array([[0, far], [0, far]]).T, np.array([[-half, -half], [half, half]]).T
        ridge = flat(np.cos(t) * (0.592 - np.array([0, far])), at[1] + np.sin(t) * (0.592 - np.array([0, far])), 0.006)
        left, right = star_at(u[:, 0], v[:, 0], 0.001), star_at(u[:, 1], v[:, 1], 0.001)
        tris = [(left[0], left[1], ridge[1]), (left[0], ridge[1], ridge[0]), (ridge[0], ridge[1], right[1]), (ridge[0], right[1], right[0])]
        work.loose(np.array(tris)[:, ::-1], GOLD)
    # A border that follows the doorway. What is beyond it is behind the arch.
    edge = lambda h, r, n: [np.column_stack([h + np.cos(b) * r, front + np.sin(b) * r]) for b in [np.linspace(0, np.pi, n + 1)]][0]
    for h, r, low in ((0.665, 0.016, 0.05), (0.638, 0.007, 0.077)):
        t = steps(low, 0.2, 28)
        profile = edge(h, r, 6 if r > 0.01 else 4)
        p = on_arch(t[:, None], profile[None, :, 0], profile[None, :, 1])
        work.grid(p, GOLD)
        work.grid((p * [-1, 1, 1])[::-1], GOLD)
        bar(work, flat, (-h, low), (h, low), bead_of(r), 0.7)
        for x in (-h, h):
            dome(work, flat, (x, low), r * 1.7, r * 1.6, 10, 3)
    # Below the heavens: a ring for the shadow of the earth, among stars.
    chance = np.random.default_rng(9)
    big = [(0, 0.44, 0.105), (-0.40, 0.62, 0.062), (0.40, 0.62, 0.062), (-0.38, 0.25, 0.062), (0.38, 0.25, 0.062), (0, 0.76, 0.045), (0, 0.17, 0.045)]
    for x, y, r in big:
        star(work, flat, (x, y), 8, r, r * 0.33, r * 0.26)
        if r > 0.1:
            ring(work, flat, (x, y), 0.135, 0.009)
            ring(work, flat, (x, y), 0.158, 0.004)
    for i in range(-8, 9):
        for j in range(1, 32):
            if (i + j) % 2:
                continue
            x, y = i * 0.074, 0.055 + j * 0.0735
            inside = np.hypot(x, y - at[1]) > 0.665 and (abs(x) if y < SPRING else np.hypot(x, y - SPRING)) < 0.605 and y > 0.11
            if inside and all(np.hypot(x - a, y - b) > c + (0.085 if c > 0.1 else 0.03) for a, b, c in big):
                r = chance.choice([0.012, 0.016, 0.023])
                star(work, flat, (x, y), 5, r, r * 0.42, r * 0.4, chance.uniform(0, 1))
    return work.all()


# --- Light and file -------------------------------------------------------------------------------------

def openness(p, n, f, samples=700000):
    """How much each point can see, from how near other surfaces are along its normal. As in rock.carve()."""
    from scipy.spatial import cKDTree
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    dice = np.random.default_rng(4)
    which = dice.choice(len(f), samples, p=area / area.sum())
    u, v = dice.random(samples), dice.random(samples)
    over = u + v > 1
    u[over], v[over] = 1 - u[over], 1 - v[over]
    tree = cKDTree(a[which] + (b - a)[which] * u[:, None] + (c - a)[which] * v[:, None])
    result = np.ones(len(p))
    for reach, amount in ((0.05, 0.12), (0.25, 0.2), (0.7, 0.24), (1.8, 0.24), (4.5, 0.2)):
        near = tree.query(p + n * reach, workers=-1)[0]
        result -= amount * np.clip(1 - near / reach - 0.02 / reach * (reach < 0.1), 0, 1)
    return np.clip(result, 0.02, 1)


def make(name, parts, write):
    p, n, gold, f = parts
    color = np.zeros((len(p), 4))
    color[:, 0] = openness(p, n, f)
    color[:, 3] = gold
    size = write(name, [("part_0_0", p, n, color, f)])
    print(f"{name}: {len(f)} triangles, {len(p)} points, {size // 1024} KB, from {p.min(0).round(3)} to {p.max(0).round(3)}")
