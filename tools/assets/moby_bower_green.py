"""The living half of the bower, for moby_bower_models.py: vines over the bones, blossoms, eight
palms and their fronds, ferns along the walls, the walls and sky of leaves, and the ground.

Points carry how far they sway in the color's alpha. Its origin is the skeleton's.
"""
import numpy as np

import moby_bower_models as whale
from moby_bower_kit import *

rng = np.random.default_rng(102)
WEST, EAST, NORTH, SOUTH, HIGH = -7.86, 7.86, -3.42, 6.24, 5.5 # The walls' faces from the skeleton
GREENS = [tint(c) for c in ("#3f6a22", "#58852c", "#2f5a2a", "#6f9a38", "#456f1f")]
FLOWERS = [tint(c) for c in ("#c4492f", "#d98a2e", "#8a3f7a", "#c96a78")]
STEM = tint("#4a4a22")


def colored(shape, sway):
    p, n, c, u, t = shape
    s = np.broadcast_to(np.asarray(sway, float), len(p))
    return p, n, np.hstack([c[:, :3], s[:, None]]), u, t


def leaf_mesh(outline, fold=0.18, curl=0.2):
    """A leaf from (along, half width) points: two rows of faces folded on the midrib, along +x."""
    o = np.array(outline, float)
    mid = np.stack([o[:, 0], -curl * o[:, 0] ** 2, 0 * o[:, 0]], -1)
    left = mid + np.stack([0 * o[:, 0], fold * o[:, 1], o[:, 1]], -1)
    right = mid + np.stack([0 * o[:, 0], fold * o[:, 1], -o[:, 1]], -1)
    k = len(o)
    p = np.vstack([left, mid, right])
    n = np.vstack([np.tile([0, 1, -0.45], (k, 1)), np.tile([0, 1, 0.0], (k, 1)), np.tile([0, 1, 0.45], (k, 1))])
    n /= np.linalg.norm(n, axis=1, keepdims=True)
    t = []
    for a in range(k - 1):
        for r in (0, k):
            quad = [[r + a, r + a + 1, r + k + a + 1], [r + a, r + k + a + 1, r + k + a]]
            t += [q for q in quad if np.linalg.norm(np.cross(p[q[1]] - p[q[0]], p[q[2]] - p[q[0]])) > 1e-7]
    shade = np.concatenate([np.full(k, 1.0), np.full(k, 0.72), np.full(k, 0.9)])
    return p, n, shade, np.array(t, np.uint32)


HEART = leaf_mesh([(0, 0.0), (0.12, 0.40), (0.55, 0.34), (1.0, 0.0)])
BLADE = leaf_mesh([(0, 0.02), (0.5, 0.095), (1.0, 0.0)], 0.3, 0.35)
BANANA = leaf_mesh([(0, 0.02), (0.12, 0.13), (0.4, 0.19), (0.75, 0.15), (1.0, 0.0)], 0.35, 0.42)
PETAL = leaf_mesh([(0, 0.05), (0.6, 0.34), (1.0, 0.12)], 0.2, -0.35)


class Heap:
    """Gathers copies of leaves into one mesh."""
    def __init__(self):
        self.parts, self.first = [], 0

    def add(self, leaf, at, along, up, size, color, sway):
        p, n, shade, t = leaf
        along = np.asarray(along, float); along = along / (np.linalg.norm(along) + 1e-9)
        side = np.cross(along, up)
        if np.linalg.norm(side) < 1e-3:
            side = np.cross(along, [0.3, 0.9, 0.2])
        side /= np.linalg.norm(side)
        m = np.stack([along, np.cross(side, along), side], -1)
        q = (p * size) @ m.T + np.asarray(at)
        c = np.hstack([np.outer(shade, color), (sway * (0.35 + 0.65 * p[:, :1]))])
        self.parts.append((q, n @ m.T, c, np.zeros((len(q), 2)), t))

    def done(self):
        return join(self.parts)


def vine(heap, stems, path, thick, leaves, big, sway, wander=0.0, flowers=0.0, colors=(0, 1, 2, 3, 4)):
    path = np.array(bend(path, 3)) if len(path) < 14 else np.asarray(path, float)
    if wander:
        path = path + np.cumsum(rng.normal(size=path.shape) * wander, axis=0) * np.sin(np.linspace(0, np.pi, len(path)))[:, None]
    s = np.linspace(0, 1, len(path))
    hold = np.interp(s, [0, 1], sway) if np.ndim(sway) else np.full(len(s), sway)
    stems.append(colored(rod(path, thick * np.linspace(1, 0.5, len(path)), STEM * rng.uniform(0.7, 1.3), 4, cap=False), np.repeat(hold, 4)))
    for _ in range(leaves):
        t = rng.uniform(0.02, 1)
        at = np.array([np.interp(t, s, path[:, k]) for k in range(3)])
        way = rng.normal(size=3) + np.array([0, -0.35, 0])
        heap.add(HEART, at + way / np.linalg.norm(way) * thick, way, [0, 1, 0], big * rng.uniform(0.6, 1.25), GREENS[rng.choice(colors)] * rng.uniform(0.7, 1.35), np.interp(t, s, hold) + 0.25)
        if rng.random() < flowers:
            blossom(heap, at, way + np.array([0, 0.6, 0]), big * rng.uniform(0.35, 0.55), FLOWERS[rng.integers(len(FLOWERS))], np.interp(t, s, hold))


def blossom(heap, at, face, size, color, sway):
    face = np.asarray(face, float) / np.linalg.norm(face)
    a = np.cross(face, [0.21, 0.4, 0.9]); a /= np.linalg.norm(a)
    b = np.cross(face, a)
    turn = rng.uniform(0, 6)
    for k in range(5):
        q = turn + k * 2 * np.pi / 5
        way = np.cos(q) * a + np.sin(q) * b
        heap.add(PETAL, at + face * size * 0.3, way + face * 0.35, face, size, color * rng.uniform(0.85, 1.15), sway)
    heap.add(PETAL, at + face * size * 0.3, face + a * 0.2, a, size * 0.55, tint("#d9b23c"), sway)


def on_bones():
    heap, stems = Heap(), []
    for i in range(10):
        for side in (-1, 1):
            if (i, side) in ((0, 1), (4, 1), (7, 1), (2, -1), (8, -1)):
                continue # Some are left bare, or nobody would see that it is a whale.
            path = whale.rib_path(i, side)
            far = rng.uniform(0.45, 1.0)
            k = np.linspace(0, far * (len(path) - 1), 18)
            on = np.stack([np.interp(k, np.arange(len(path)), path[:, a]) for a in range(3)], -1)
            q = k * rng.uniform(0.9, 1.4) + rng.uniform(0, 6)
            on = on + 0.075 * np.stack([np.cos(q), 0.3 * np.sin(q), np.sin(q)], -1)
            vine(heap, stems, on, 0.011, int(34 * far), 0.14, 0.12, 0, 0.12)
    s = np.linspace(0.3, whale.LENGTH - 0.6, 56)
    for lap in range(3):
        on = np.array([whale.on_spine(q)[0] for q in s])
        size = np.interp(s, [0, 4, 6, 10.5], [0.3, 0.55, 0.55, 0.12])
        q = s * (1.9 + lap * 0.5) + lap * 2.1
        on = on + np.stack([0 * s, size * (0.35 + 0.75 * np.abs(np.sin(q))), size * 0.8 * np.cos(q)], -1)
        vine(heap, stems, on, 0.016, 180, 0.17, 0.08, 0, 0.10)
    pole = np.array([(x, 4.2 + 0.10 * np.sin(x * 5), 0.10 * np.cos(x * 5)) for x in np.linspace(-3.8, 4.5, 44)])
    vine(heap, stems, pole, 0.018, 300, 0.18, 0.12, 0, 0.12)
    for _ in range(26): # Tendrils that hang from the ridge pole and the spine
        x, z = rng.uniform(-3.6, 5.5), rng.normal() * 0.35
        top = 4.15 if x < 4.3 else 3.2
        long = rng.uniform(0.5, 1.5) if abs(z) > 0.28 else rng.uniform(0.3, 0.8)
        vine(heap, stems, [(x, top, z), (x + rng.normal() * 0.1, top - long * 0.5, z * 1.3), (x + rng.normal() * 0.15, top - long, z * 1.4)], 0.006, int(16 * long), 0.11, (0.1, 1.0), 0, 0.14)
    # Over the crown of the skull, down one cheek and along the snout
    crown = [(-4.9, 2.35, 1.02), (-4.2, 2.86, 0.92), (-3.6, 3.03, 0.5), (-3.44, 2.98, 0), (-3.6, 3.05, -0.5), (-4.2, 2.86, -0.95), (-5.0, 2.2, -1.02)]
    vine(heap, stems, crown, 0.02, 95, 0.12, 0.08, 0, 0.12)
    vine(heap, stems, [(-3.7, 3.0, -0.6), (-3.34, 2.6, -0.62), (-3.28, 1.8, -0.7), (-3.35, 0.9, -0.75)], 0.014, 40, 0.11, 0.15, 0, 0.1)
    vine(heap, stems, [(-4.6, 0.02, 1.35), (-4.6, 0.7, 1.2), (-4.4, 1.5, 1.12), (-4.3, 2.3, 1.08), (-4.1, 2.8, 0.98)], 0.016, 42, 0.12, 0.1, 0, 0.12)
    vine(heap, stems, [(-7.1, 1.25, 0.1), (-6.4, 1.4, 0.3), (-5.8, 1.42, -0.1), (-5.2, 1.6, -0.3)], 0.012, 22, 0.09, 0.05, 0, 0.12)
    for x in (3.55, 5.05, 6.2):
        at, _ = whale.on_spine(np.interp(x, whale.SPINE[:, 0], whale._far))
        turn = np.linspace(0, 14, 30)
        vine(heap, stems, np.stack([x + 0.075 * np.cos(turn), turn / 14 * at[1], at[2] + 0.075 * np.sin(turn)], -1), 0.009, 34, 0.09, 0.1, 0, 0.1)
    return join([heap.done(), *stems])


PALMS = [(-7.2, -3.0), (-2.7, -3.05), (2.9, -3.05), (7.2, -2.7), (-7.2, 5.6), (-2.2, 5.75), (3.0, 5.75), (7.2, 5.6)]


def palms():
    trunks, heap = [], Heap()
    bark, scar = tint("#6a5a42"), tint("#3e3324")
    for k, (x, z) in enumerate(PALMS):
        lean = rng.normal(size=2) * 0.14
        y = np.repeat(np.linspace(0, 5.45, 26), 2)[1:-1]
        r = 0.155 - 0.05 * y / 5.5 + 0.10 * np.exp(-y * 3.2) + np.tile([0.012, -0.004], 25)
        path = np.stack([x + lean[0] * (y / 5) ** 2, y, z + lean[1] * (y / 5) ** 2], -1)
        c = np.repeat(np.array([bark if j % 2 else scar for j in range(len(y))]) * rng.uniform(0.85, 1.15), 11, 0)
        trunks.append(rod(path, r, c, 11, cap=False))
        top = path[-1] - np.array([0, 0.75, 0])
        for f in range(15):
            a = f * 2.39996 + k
            out = np.array([np.cos(a), 0, np.sin(a)])
            long = rng.uniform(1.7, 2.7)
            up = rng.uniform(0.15, 0.95)
            t = np.linspace(0, 1, 9)
            rib = top + np.outer(t * long, out) + np.outer(up * np.sin(t * 2.2) * 0.8 - t ** 2 * long * 0.36, [0, 1, 0])
            rib[:, 0] = np.clip(rib[:, 0], WEST + 0.03, EAST - 0.03)
            rib[:, 1] = np.minimum(rib[:, 1], HIGH - 0.08)
            rib[:, 2] = np.clip(rib[:, 2], NORTH + 0.03, SOUTH - 0.03)
            color = GREENS[rng.integers(5)] * rng.uniform(0.7, 1.2)
            trunks.append(rod(rib, np.linspace(0.022, 0.005, 9), color * 0.9, 3, cap=False))
            for j in range(1, 9):
                along = rib[min(j + 1, 8)] - rib[j - 1]
                along /= np.linalg.norm(along)
                side = np.cross(along, [0, 1, 0]); side /= np.linalg.norm(side) + 1e-9
                for q in (-1, 1):
                    for half in (0, 0.5):
                        at = rib[j] * (1 - half) + rib[j - 1] * half
                        size = 0.62 * np.sin(np.pi * (0.12 + 0.8 * (j - half) / 9)) + 0.08
                        if min(at[0] - WEST, EAST - at[0], at[2] - NORTH, SOUTH - at[2]) < size * 0.6:
                            size *= 0.55
                        heap.add(BLADE, at, side * q + along * 0.75 + np.array([0, -0.45, 0]), [0, 1, 0], size, color * rng.uniform(0.8, 1.2), 0.5)
    return join([(*s[:2], np.hstack([s[2], np.zeros((len(s[0]), 1))]), *s[3:]) for s in trunks]), heap.done()


def ferns():
    """Along the foot of the walls, thick in the corners and clear of the two ways in."""
    heap = Heap()

    def clear(x, z):
        return (abs(z - 2.9) < 1.35 and abs(x) > 6.4) or (z > 4.6 and 1.9 < x < 6.6) or (z > 4.4 and -6.6 < x < -3.2)

    spots = []
    for x in np.arange(WEST + 0.3, EAST - 0.2, 0.52):
        spots += [(x + rng.normal() * 0.08, NORTH + rng.uniform(0.18, 0.4)), (x + rng.normal() * 0.08, SOUTH - rng.uniform(0.16, 0.32))]
    for z in np.arange(NORTH + 0.4, SOUTH - 0.2, 0.55):
        spots += [(WEST + rng.uniform(0.18, 0.35), z), (EAST - rng.uniform(0.18, 0.35), z)]
    for x, z in spots:
        if clear(x, z):
            continue
        tall = rng.uniform(0.35, 0.75)
        color = GREENS[rng.integers(5)] * rng.uniform(0.6, 1.1)
        for f in range(rng.integers(6, 10)):
            a = rng.uniform(0, 6.283)
            heap.add(BLADE, (x, 0.0, z), (np.cos(a) * 0.55, rng.uniform(0.7, 1.4), np.sin(a) * 0.55), [np.cos(a), 0, np.sin(a)], tall * rng.uniform(0.9, 1.6), color * rng.uniform(0.8, 1.2), 0.5)
        if rng.random() < 0.3:
            blossom(heap, np.array([x, tall * 0.9, z]), rng.normal(size=3) * 0.5 + [0, 1, 0], 0.075, FLOWERS[rng.integers(4)], 0.5)
    for x, z, n in ((-6.9, -2.5, 8), (6.9, -2.6, 8), (-4.9, -3.0, 6), (0.4, -3.05, 6), (5.0, -3.0, 6), (6.95, 5.0, 6), (-7.1, 4.9, 6), (-2.9, 5.5, 5), (1.2, 5.75, 5), (7.2, 0.9, 5), (-7.2, 1.0, 5)):
        for f in range(n):
            a = rng.uniform(0, 6.283)
            size = rng.uniform(0.9, 1.7)
            way = np.array([np.cos(a) * 0.5, rng.uniform(0.8, 1.6), np.sin(a) * 0.5])
            foot = np.array([x, 0, z]) + way * 0.35
            heap.add(BANANA, foot, way, [-np.cos(a), 0.4, -np.sin(a)], size, GREENS[rng.integers(5)] * rng.uniform(0.6, 1.0), 0.6)
            heap.parts.append(colored(rod([(x, 0, z), foot], [0.02, 0.012], GREENS[1], 5, cap=False), 0.1))
    return heap.done()


def wall_hangings():
    """Loose leaves and creepers in front of the painted thicket, so that it has an edge."""
    heap, stems = Heap(), []
    for _ in range(620):
        wall = rng.integers(4)
        y = rng.uniform(0.5, 5.2)
        if wall < 2:
            x, z, out = rng.uniform(WEST, EAST), (NORTH, SOUTH)[wall], (0, 0, (1, -1)[wall])
        else:
            x, z, out = (WEST, EAST)[wall - 2], rng.uniform(NORTH, SOUTH), ((1, -1)[wall - 2], 0, 0)
            if abs(z - 2.9) < 1.15 and y < 3.0:
                continue
        way = np.array(out) * rng.uniform(0.3, 1.0) + rng.normal(size=3) * 0.45 + np.array([0, -0.5, 0])
        heap.add(HEART, (x, y, z), way, out, rng.uniform(0.16, 0.36), GREENS[rng.integers(5)] * rng.uniform(0.35, 0.95), 0.35)
    # Around the two ways in, thick
    for wall, x in ((1, WEST + 0.03), (-1, EAST - 0.03)):
        half = 0.98 if wall > 0 else 0.8
        high = 2.68 if wall > 0 else 2.48
        for lap in range(3):
            arch = [(x + wall * 0.04 * lap, 0.0, 2.9 - half - 0.06 * lap), (x + wall * 0.05, high * 0.6, 2.9 - half - 0.1), (x + wall * 0.05, high + 0.1, 2.9 - half * 0.6), (x + wall * 0.06, high + 0.18, 2.9),
                    (x + wall * 0.05, high + 0.1, 2.9 + half * 0.6), (x + wall * 0.05, high * 0.6, 2.9 + half + 0.1), (x + wall * 0.04 * lap, 0.0, 2.9 + half + 0.06 * lap)]
            vine(heap, stems, arch, 0.018, 85, 0.17, 0.15, 0.004, 0.08)
    return join([heap.done(), *stems])


def shell():
    """The painted thicket on the walls, the roof of leaves and the woven ground. UVs are meters."""
    def panel(a, b, low, high):
        a, b = np.array(a, float), np.array(b, float)
        long = np.linalg.norm(b - a)
        rows = np.array([[(*(a + (b - a) * t)[[0]], y, (a + (b - a) * t)[1]) for t in np.linspace(0, 1, max(2, int(long)))] for y in np.linspace(low, high, 3)])
        first = a[0] if abs(a[0] - b[0]) > 0.01 else a[1]
        sign = 1 if (b - a).sum() > 0 else -1
        uv = np.array([[(first + sign * long * t, y) for t in np.linspace(0, 1, max(2, int(long)))] for y in np.linspace(low, high, 3)])
        return grid_sheet(rows, [1, 1, 1], uv)

    def facing(shape, into):
        p, n, c, u, t = shape
        return (p, -n, c, u, t[:, ::-1]) if (n[0] @ np.array(into)) < 0 else shape

    walls = [facing(panel((WEST, NORTH), (EAST, NORTH), 0, HIGH), (0, 0, 1)), facing(panel((WEST, SOUTH), (EAST, SOUTH), 0, HIGH), (0, 0, -1))]
    for x, into, half, high in ((WEST, (1, 0, 0), 0.9, 2.6), (EAST, (-1, 0, 0), 0.7, 2.4)):
        walls += [facing(panel((x, NORTH), (x, 2.9 - half), 0, HIGH), into), facing(panel((x, 2.9 + half), (x, SOUTH), 0, HIGH), into), facing(panel((x, 2.9 - half), (x, 2.9 + half), high, HIGH), into)]

    def flat(y, into):
        xs, zs = np.linspace(WEST, EAST, 9), np.linspace(NORTH, SOUTH, 6)
        rows = np.array([[(x, y, z) for x in xs] for z in zs])
        return facing(grid_sheet(rows, [1, 1, 1], np.array([[(x, z) for x in xs] for z in zs])), (0, into, 0))
    return join(walls), flat(HIGH, -1), flat(0.012, 1)


def canoe():
    """A small carved canoe with its outrigger, on two rests."""
    red, dark, pale, pearl = tint("#6e3222"), tint("#33241a"), tint("#a8875a"), tint("#b9c6be")
    parts = []
    s = np.linspace(-1, 1, 21)
    half = 0.21 * (1 - np.abs(s) ** 3.2) + 0.012
    keel = 0.34 + 0.42 * np.abs(s) ** 4
    rim = 0.66 + 0.5 * np.abs(s) ** 5
    for inner in (0, 1):
        rows = []
        for k in range(21):
            a = np.linspace(-np.pi / 2, np.pi / 2, 11)
            w, low = half[k] - 0.018 * inner, keel[k] + 0.03 * inner
            rows.append([(s[k] * 1.7, rim[k] - (rim[k] - low) * np.cos(q) ** 0.7, max(w, 0.002) * np.sin(q)) for q in a])
        c = np.array([[(pale if inner else (dark if j in (1, 9) and k % 2 else red)) for j in range(11)] for k in range(21)])
        shape = grid_sheet(np.array(rows), c)
        p, n, col, u, t = shape
        if (n[10 * 11 + 5][1] > 0) != bool(inner):
            shape = (p, -n, col, u, t[:, ::-1])
        parts.append(shape)
    parts += [rod([(-1.0, 0.70, -0.25), (-1.0, 0.72, 0.5), (-1.0, 0.45, 0.85)], 0.018, WOOD_TONE, 7), rod([(0.8, 0.70, -0.25), (0.8, 0.72, 0.5), (0.8, 0.45, 0.85)], 0.018, WOOD_TONE, 7),
              rod([(-1.6, 0.46, 0.85), (-1.4, 0.42, 0.85), (1.1, 0.42, 0.85), (1.4, 0.47, 0.85)], [0.02, 0.045, 0.045, 0.02], pale, 8)]
    for x in (-0.9, 0.9):
        for q in (-1, 1):
            parts.append(rod([(x, 0, q * 0.26), (x, 0.52, -q * 0.24)], 0.028, dark, 7))
    for q in (-1, 1): # Shell let into the stem and stern
        for k in range(5):
            x = q * (1.28 + 0.07 * k)
            y = np.interp(abs(x) / 1.7, np.linspace(0, 1, 11), rim[10:]) - 0.09
            for f in (-1, 1):
                w = np.interp(abs(x) / 1.7, np.linspace(0, 1, 11), half[10:]) + 0.003
                parts.append(moved(turned([(0, 0), (0.02, 0), (0.017, 0.004), (0, 0.004)], pearl, 8), spin(90 * f, 0, 0), (x, y, f * w)))
    return join(parts)


WOOD_TONE = tint("#6a5238")


def loom():
    """The frame a sword-mat is woven on, 1.5 m wide. The cloth is drawn by its script."""
    wood, dark, yarn = tint("#7a5f40"), tint("#4e3b28"), tint("#b7a277")
    parts = []
    for x in (-0.78, 0.78):
        parts += [rod([(x, 0, 0.30), (x, 1.95, -0.22)], [0.045, 0.036], wood, 9), rod([(x, 0, -0.42), (x, 1.2, -0.02)], [0.04, 0.032], wood, 9)]
        for y, z in ((0.62, 0.135), (1.80, -0.18), (1.08, -0.03)):
            for k in range(4):
                a = np.linspace(0, 2 * np.pi, 9)
                parts.append(rod(np.stack([x + 0.052 * np.cos(a), y - 0.03 + 0.02 * k + 0 * a, z + 0.055 * np.sin(a)], -1), 0.008, ROPE_TONE, 4, cap=False))
    parts += [rod([(-0.95, 0.62, 0.17), (0.95, 0.62, 0.17)], 0.042, dark, 10), rod([(-0.95, 1.80, -0.22), (0.95, 1.80, -0.22)], 0.042, dark, 10), rod([(-0.84, 0.16, -0.30), (0.84, 0.16, -0.30)], 0.03, wood, 8)]
    for q in (-0.95, 0.95): # The ends of the beams are whales' tails.
        for y, z in ((0.62, 0.17), (1.80, -0.22)):
            f = np.sign(q)
            for w in (-1, 1):
                parts.append(rod([(q, y, z), (q + f * 0.07, y + w * 0.02, z), (q + f * 0.10, y + w * 0.085, z)], [0.028, 0.026, 0.004], dark, 6, 0.6, (0, 0, 1)))
    return join(parts)


def tools():
    """The shuttle and the sword, along x with the origin in the middle, and a cut rod standing up."""
    pale, dark, green, yarn = tint("#b08e5a"), tint("#4a3524"), tint("#6f9a3a"), tint("#b7a277")
    shuttle = rod([(-0.15, 0, 0), (-0.09, 0, 0), (0, 0.004, 0), (0.09, 0, 0), (0.15, 0, 0)], [0.004, 0.02, 0.026, 0.02, 0.004], pale, 10, 0.55)
    wound = rod([(x, 0.011, 0.007 * (-1) ** k) for k, x in enumerate(np.linspace(-0.07, 0.07, 23))], 0.008, yarn, 5)
    sword = join([rod([(-0.62, 0, 0), (-0.50, 0, 0), (0.42, 0, 0), (0.50, 0, 0)], [0.01, 0.04, 0.045, 0.04], dark, 10, 0.24), rod([(0.50, 0, 0), (0.66, 0, 0), (0.70, 0, 0)], [0.018, 0.02, 0.026], pale, 9)])
    y = np.array([0, 0.30, 0.31, 0.32, 0.62, 0.63, 0.64, 0.95, 0.96, 0.97, 1.27, 1.28, 1.29, 1.55, 1.8])
    r = np.array([1, 1, 1.35, 1, 0.98, 1.3, 0.96, 0.94, 1.25, 0.92, 0.88, 1.15, 0.86, 0.8, 0.5]) * 0.012
    rods = [rod(np.stack([0.004 * np.sin(y * 4), y, 0.004 * np.cos(y * 3)], -1), r, green, 8)]
    heap = Heap()
    for a, q in ((0.96, 0), (1.28, 2), (1.6, 4), (1.75, 1)):
        heap.add(BLADE, (0, a, 0), (np.cos(q), 0.9, np.sin(q)), [0, 1, 0], 0.22, GREENS[1], 0.0)
    leaves = heap.done()
    return join([shuttle, wound]), sword, join([rods[0], (*leaves[:2], leaves[2][:, :3], *leaves[3:])])


ROPE_TONE = tint("#8f7a55")


def clump():
    """Green rods growing, to cut one from."""
    parts, heap = [], Heap()
    for k in range(13):
        a, far = rng.uniform(0, 6.28), rng.uniform(0.02, 0.24)
        x, z = far * np.cos(a), far * np.sin(a)
        tall = rng.uniform(1.7, 3.2)
        y = np.linspace(0, tall, 16)
        path = np.stack([x * (1 + 0.5 * y), y, z * (1 + 0.5 * y)], -1)
        r = rng.uniform(0.012, 0.02) * np.where(np.arange(16) % 2, 1.18, 1.0) * np.linspace(1, 0.55, 16)
        parts.append(colored(rod(path, r, GREENS[rng.choice([1, 3])] * rng.uniform(0.8, 1.3), 7, cap=False), np.repeat(np.linspace(0, 0.4, 16), 7)))
        for j in range(5, 16, 1):
            q = rng.uniform(0, 6.28)
            heap.add(BLADE, path[j], (np.cos(q), rng.uniform(-0.2, 0.5), np.sin(q)), [0, 1, 0], rng.uniform(0.2, 0.36), GREENS[rng.integers(5)] * rng.uniform(0.8, 1.2), 0.6)
    return join([heap.done(), *parts])


def arm():
    """A right arm of pasted paper, half as large again as life, to copy figures onto. It lies
    along x with the hand to the east. Its skin has UVs, along the arm and around it."""
    s = np.linspace(0, 1, 26)
    r = np.interp(s, [0, 0.1, 0.38, 0.5, 0.62, 0.9, 1], [0.088, 0.094, 0.082, 0.068, 0.078, 0.052, 0.050])
    a = np.linspace(-np.pi, np.pi, 25)
    pts = np.array([[(x * 0.95, r[k] * 0.92 * np.cos(q), -r[k] * np.sin(q)) for q in a] for k, x in enumerate(s)])
    uv = np.array([[(x, (np.pi - q) / (2 * np.pi)) for q in a] for x in s])
    skin_ = grid_sheet(pts, [1, 1, 1], uv)
    p, n, c, u, t = skin_
    mid = p - np.stack([p[:, 0], 0 * p[:, 0], 0 * p[:, 0]], -1)
    if np.sum(mid * n) < 0:
        skin_ = (p, -n, c, u, t[:, ::-1])

    def hand(p):
        d = bar(p, (0.93, 0, 0), (1.0, 0, 0), 0.048, 0.052, (1, 0.8, 1))
        d = smin(d, bar(p, (1.02, 0, -0.035), (1.09, -0.002, 0.03), 0.045, 0.042, (1, 0.6, 1)), 0.03)
        for k, (z, long) in enumerate(((-0.058, 0.105), (-0.02, 0.125), (0.018, 0.115), (0.052, 0.09))):
            d = smin(d, chain(p, [(1.09, 0.005, z), (1.09 + long * 0.5, 0.012, z * 1.08), (1.09 + long, -0.012, z * 1.12)], [0.021, 0.018, 0.014], 0.006), 0.012)
        return smin(d, chain(p, [(1.0, -0.005, -0.055), (1.05, 0.0, -0.105), (1.11, -0.004, -0.125)], [0.026, 0.021, 0.016], 0.01), 0.018)
    return skin_, skin(hand, (0.90, -0.09, -0.17), (1.26, 0.09, 0.12), 0.0065, 2600, lambda p, n: tint("#c9b48c") * (0.92 + 0.1 * speckle(p, 60, 3))[:, None], 0.02, 0.5)


def make():
    walls, sky, ground = shell()
    trunks, fronds = palms()
    skin_, hand = arm()
    shuttle, sword, stick = tools()
    parts = {"vines": on_bones(), "trunks": trunks, "fronds": fronds, "ferns": ferns(), "creepers": wall_hangings()}
    for name, (p, *rest) in parts.items(): # No leaf goes through a wall into the next room.
        parts[name] = (np.clip(p, (WEST - 0.03, -1, NORTH + 0.005), (EAST + 0.03, HIGH, SOUTH + 0.03)), *rest)
    write(whale.OUT / "bower_green.glb", {**parts, "walls": walls, "sky": sky, "canoe": canoe(), "loom": loom(), "shuttle": shuttle, "sword": sword, "rod": stick, "clump": clump(), "arm": skin_, "hand": hand}, {"walls", "sky", "arm"})
