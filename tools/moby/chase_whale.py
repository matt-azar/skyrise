#!/usr/bin/env python3
"""Sculpts the white whale: art/models/moby_chase/whale.glb and the relief of his skin, whale_skin.webp.

  tools/moby/chase_whale.py

He is 24 m long and faces -Z, with the middle of his body at the origin: the forehead is at z -10
and the flukes end at +14. game/props/moby/chase_whale.gdshader bends him.
Vertex color: red is how much a point moves with the jaw, green with a flipper, blue the stuff
(0 skin, 0.2 mouth, 0.4 tooth, 0.6 iron, 0.8 rope, 1 eye), alpha the shade in folds.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates

from chase_glb import Mesh, grid, tube, turned, write

OUT = Path(__file__).resolve().parents[2] / "art/models/moby_chase"
NOSE = -10.0
SKIN, MOUTH, TOOTH, IRON, ROPE, EYE = 0.0, 0.2, 0.4, 0.6, 0.8, 1.0
dice = np.random.default_rng(135)


def curve(*points):
    x, y = zip(*points)
    return PchipInterpolator(x, y)


# Along the body, by meters from the forehead.
top = curve((0, 1.95), (1, 2.12), (3, 2.2), (5.5, 2.12), (7, 2.02), (9, 2.2), (12, 2.3), (14, 2.12), (16, 1.72), (18, 1.18), (20, 0.72), (21.5, 0.46), (23, 0.2))
low = curve((0, -0.55), (1, -0.78), (3, -0.98), (5, -1.28), (6.5, -1.78), (8, -2.18), (10, -2.4), (12, -2.36), (14, -2.05), (16, -1.5), (18, -0.94), (20, -0.55), (21.5, -0.36), (23, -0.12))
wide = curve((0, 1.32), (1, 1.42), (3, 1.55), (5, 1.68), (6.5, 1.82), (8, 2.05), (10, 2.28), (12, 2.22), (14, 1.82), (16, 1.26), (18, 0.74), (20, 0.4), (21.5, 0.27), (23, 0.16))
square = curve((0, 3.2), (3, 3.1), (6, 2.6), (9, 2.15), (14, 2.0), (18, 1.9), (23, 2.0))  # How square the section is
pinch = curve((0, 0.62), (3, 0.58), (5.5, 0.5), (7.5, 0.16), (9, 0.0), (23, 0.0))  # How narrow the underside of the head is


def bump(x, middle, spread):
    return np.exp(-((x - middle) / spread) ** 2)


HUMP = 14.9
KNUCKLES = [(16.75, 0.30, 0.42), (17.75, 0.24, 0.36), (18.65, 0.19, 0.32), (19.45, 0.14, 0.28), (20.15, 0.10, 0.25)]


def body_point(s, a):
    """A point on him, `s` meters from the forehead and at angle `a` (0 is his left side as he swims, 90 his back)."""
    cap = np.clip(s / 1.5, 0, 1)
    round_ = (1 - (1 - cap) ** 2.9) ** (1 / 2.9)  # The blunt forehead
    n = square(s)
    c, d = np.cos(a), np.sin(a)
    x = np.sign(c) * np.abs(c) ** (2 / n)
    y = np.sign(d) * np.abs(d) ** (2 / n)
    t, l = top(s), low(s)
    mid = t * 0.42 + l * 0.58  # His widest is a little below the middle
    high = np.where(y > 0, t - mid, mid - l)
    x = x * (1 - pinch(s) * np.clip(-y, 0, 1) ** 1.6)
    # The cap draws in toward a point above the middle, so the forehead overhangs.
    centre = mid + (t - mid) * 0.34
    px = x * wide(s) * round_
    py = centre + (mid + y * high - centre) * round_
    back = np.clip(y, 0, 1)
    ridge = np.exp(-(px / 0.62) ** 2) * back
    # The hump: steep behind, sloping in front, pyramid-shaped.
    q = s - HUMP
    shape = np.where(q < 0, np.clip(1 + q / 2.5, 0, 1) ** 1.5, np.clip(1 - q / 1.35, 0, 1) ** 1.25)
    shape = shape * (1 - 0.12 * bump(q, 0, 0.25))
    py += 2.1 * shape * np.exp(-(np.abs(px) / (0.30 + 0.75 * (1 - shape))) ** 1.7) * back
    px = px * (1 + 0.10 * shape * back)
    for at, size, spread in KNUCKLES:
        py += size * bump(s, at, spread) * ridge
    # Brow and the bulge around the eye, the corner of the mouth, and the throat's grooves.
    side = np.sign(c)
    for at, h, r, out in ((6.1, -0.72, 0.62, 0.17), (6.75, -1.0, 0.42, -0.12), (7.35, -0.86, 0.55, 0.12), (5.2, -0.2, 1.1, -0.10), (2.4, 1.0, 1.5, 0.06)):
        px += side * out * np.exp(-((s - at) ** 2 + (py - h) ** 2) / r ** 2) * (np.abs(c) > 0.2)
    # A shallow furrow down each side of the head's top, and the blowhole's lip, forward and to his left.
    py -= 0.07 * np.exp(-((np.abs(px) - 0.85) / 0.22) ** 2) * back * bump(s, 2.8, 2.6)
    hole = np.hypot((s - 0.95) / 0.55, (px + 0.62) / 0.26)
    py += (0.10 * np.exp(-((hole - 1.05) / 0.4) ** 2) - 0.10 * np.exp(-(hole / 0.55) ** 2)) * back
    # Old age: he is not smooth.
    lump = 0.035 * np.sin(s * 1.7 + 2.1 * np.sin(a * 2)) + 0.025 * np.sin(s * 3.1 + a * 3) + 0.03 * np.sin(s * 5.3) * np.clip((s - 8) / 4, 0, 1) * (1 - np.abs(d))
    px += c * lump * round_
    py += d * lump * round_ * 0.6
    z = NOSE + s + (1 - round_) * 0.0
    # The upper lip leans forward of the chin.
    z = z - 0.45 * np.clip((py + 0.4) / 2.4, -0.4, 1) * (1 - cap)
    return px, py, z


def lay_body(mesh):
    s = np.concatenate([[0, 0.012, 0.04, 0.09, 0.16, 0.26, 0.38, 0.52, 0.68, 0.86, 1.06, 1.28], np.arange(1.5, 13, 0.24), np.arange(13, 17, 0.13), np.arange(17, 22.8, 0.19)])
    around = 72
    a = np.linspace(-np.pi / 2, 1.5 * np.pi, around + 1)  # The seam is under him
    ss, aa = np.meshgrid(s, a, indexing="ij")
    x, y, z = body_point(ss, aa)
    p = np.stack([x, y, z], -1).reshape(-1, 3)
    uv = np.stack([(aa + np.pi / 2) / (2 * np.pi), ss / 24], -1).reshape(-1, 2)
    under = np.clip(-(np.sin(aa) + 0.72) / 0.12, 0, 1) * (ss > 0.9) * (ss < 6.6)
    color = np.zeros((len(p), 4))
    color[:, 2] = (under * MOUTH).reshape(-1)
    # Shade under the jaw's root, behind the flippers and around the hump's foot.
    fold = 1 - 0.55 * under - 0.35 * np.exp(-((ss - 6.7) ** 2 + (y + 1.0) ** 2) / 0.12)
    color[:, 3] = np.clip(fold, 0, 1).reshape(-1)
    mesh.add(p, grid(len(s), around + 1, flip=True), uv, color)


def lay_flat(mesh, outline, thick, place, color, uv_at, rows=16, across=13):
    """A fin: `outline(t)` gives the leading and trailing edge at t from root to tip, `place` puts it on him."""
    sheets = []
    for side in (1, -1):
        rows_ = []
        for t in np.linspace(0, 1, rows):
            lead, trail = outline(t)
            q = (1 - np.cos(np.linspace(0, np.pi, across))) / 2
            foil = 0.5 * thick(t) * 2.6 * (np.sqrt(q + 1e-6) * 0.74 - 0.42 * q - 0.5 * q ** 2 + 0.32 * q ** 3 - 0.14 * q ** 4)
            foil[[0, -1]] = 0
            rows_.append(np.stack([np.full(across, t), side * foil, lead + (trail - lead) * q], -1))
        sheets.append(np.array(rows_))
    for side, sheet in zip((1, -1), sheets):
        flat = sheet.reshape(-1, 3)
        mesh.add(place(flat), grid(rows, across, flip=side < 0), uv_at(flat), color)


def lay_flukes(mesh):
    def outline(t):
        lead = 20.35 + 2.55 * t ** 1.35 + 0.35 * np.sin(np.pi * t)
        trail = 23.05 + 0.62 * np.sin(np.pi * min(t * 1.25, 1)) * 0.9 - 0.42 * np.exp(-(t / 0.07) ** 2) + 0.2 * t
        return lead, max(trail, lead + 0.02)

    for side in (1, -1):
        def place(f):
            x = f[:, 0] * 3.35
            tatter = 0.05 * np.sin(x * 9 + side) + 0.12 * np.exp(-((x - 2.1 - 0.3 * side) / 0.12) ** 2)  # Torn, as old flukes are
            z = NOSE + f[:, 2] - tatter * np.clip((f[:, 2] - 22.6) / 0.6, 0, 1)
            y = f[:, 1] + 0.05 - 0.10 * x + 0.025 * x ** 2
            return np.stack([side * x, y, z], -1)[:, :]

        flip = Mesh()
        lay_flat(flip, outline, lambda t: 0.42 * (1 - t) ** 0.8 + 0.05, place, (0, 0, SKIN, 1),
                 lambda f: np.stack([0.5 + 0.12 * f[:, 0] * side, f[:, 2] / 24], -1), 18, 13)
        p, n, uv, c, t = flip.arrays()
        t = t if side < 0 else t[:, ::-1]
        mesh.add(p, t, uv, c)


def lay_flippers(mesh):
    for side in (1, -1):
        def outline(t):
            return -0.62 + 0.5 * t ** 1.6, 0.62 - 0.35 * t ** 2 - 0.25 * t ** 8

        def place(f):
            q = np.stack([f[:, 0] * 2.0, f[:, 1], f[:, 2]], -1)
            q = turned(q, "y", -34)
            q = turned(q, "z", -38)
            q += [1.72, -1.42, NOSE + 8.5]
            return q * [side, 1, 1]

        flip = Mesh()
        lay_flat(flip, outline, lambda t: 0.3 * (1 - t) ** 0.7 + 0.05, place, (0, 1, SKIN, 0.92),
                 lambda f: np.stack([0.2 + 0.1 * f[:, 0], 0.36 + f[:, 2] * 0.04], -1), 10, 11)
        p, n, uv, c, t = flip.arrays()
        c[:, 1] = np.clip((np.abs(p[:, 0]) - 1.6) / 1.6, 0, 1)
        mesh.add(p, t if side < 0 else t[:, ::-1], uv, c)


def jaw_line(s):
    """The middle of the lower jaw: a sickle, wrenched to his right."""
    bend = np.clip((5.2 - s) / 4.2, 0, 1)
    return np.stack([0.62 * bend ** 2.2, low(np.maximum(s, 1.0)) - 0.13 - 0.05 * bend + 0.42 * np.clip((s - 5.2) / 1.7, 0, 1), NOSE + s], -1)


def lay_jaw(mesh):
    s = np.linspace(0.95, 6.9, 34)
    a = np.linspace(0, 2 * np.pi, 21)
    ss, aa = np.meshgrid(s, a, indexing="ij")
    middle = jaw_line(ss.reshape(-1)).reshape(*ss.shape, 3)
    half = curve((0.95, 0.15), (1.2, 0.24), (3.5, 0.27), (4.9, 0.42), (6, 0.72), (6.9, 0.8))(ss)
    deep = curve((0.95, 0.12), (1.3, 0.22), (4, 0.28), (5.5, 0.42), (6.9, 0.36))(ss)
    c, d = np.cos(aa), np.sin(aa)
    x = np.sign(c) * np.abs(c) ** 0.85 * half
    y = np.where(d > 0, np.abs(d) ** 1.6 * 0.10, -np.abs(d) ** 0.9 * deep)
    y -= np.where(d > 0, 0.16 * np.exp(-(x / (half * 0.5)) ** 2) * np.clip((ss - 4) / 2, 0, 1), 0)
    p = middle + np.stack([x, y, 0 * x], -1)
    color = np.zeros((p[..., 0].size, 4))
    color[:, 0] = 1
    color[:, 2] = np.where(d.reshape(-1) > 0.05, MOUTH, SKIN)
    color[:, 3] = np.clip(1 - 0.4 * np.clip((ss - 5.6) / 1.2, 0, 1), 0, 1).reshape(-1)
    uv = np.stack([aa / (2 * np.pi), ss / 24], -1).reshape(-1, 2)
    mesh.add(p.reshape(-1, 3), grid(len(s), len(a), flip=True), uv, color)
    end = jaw_line(np.array([0.95]))[0]
    ring = p[0]
    mesh.add(np.concatenate([ring, [end + [0, -0.02, -0.07]]]), [(j, j + 1, len(ring)) for j in range(len(ring) - 1)], None, (1, 0, SKIN, 1))
    # "Two long crooked rows of white, glistening teeth"
    for side in (1, -1):
        for i, at in enumerate(np.linspace(1.12, 5.15, 21)):
            if (side, i) in ((1, 6), (-1, 13), (1, 17)):  # Three are missing
                continue
            root = jaw_line(np.array([at]))[0]
            w = float(curve((0.95, 0.12), (1.2, 0.17), (3.5, 0.2), (5.2, 0.32))(at))
            tall = (0.2 + 0.09 * np.sin(np.pi * i / 20)) * dice.uniform(0.82, 1.12)
            lean, back = side * dice.uniform(0.03, 0.09), dice.uniform(0.02, 0.07)
            k = np.linspace(0, 1, 6)
            path = root + np.stack([side * w + lean * k ** 1.5, 0.03 + tall * k, back * k ** 2], -1)
            thick = np.array([0.062, 0.066, 0.06, 0.047, 0.027, 0.006]) * (0.85 + 0.3 * np.sin(np.pi * i / 20))
            q, t = tube(path, thick, 7)
            mesh.add(q, t, None, (1, 0, TOOTH, 1))


def lay_eyes(mesh):
    def side_at(s, y, turn=False):
        a = np.linspace(-1.35, 0.5, 700)
        q = np.stack(body_point(np.full(700, s), a), -1)
        i = np.argmin(np.abs(q[:, 1] - y))
        return (q[i], (a[i] + np.pi / 2) / (2 * np.pi)) if turn else q[i]

    at = side_at(6.72, -0.98)
    along, up = side_at(6.95, -0.98) - side_at(6.49, -0.98), side_at(6.72, -0.78) - side_at(6.72, -1.18)
    along /= np.linalg.norm(along)
    out = np.cross(up, along)
    out /= np.linalg.norm(out)
    up = np.cross(along, out)
    print("his eye is at", (at + out * 0.05).round(2))
    for side in (1, -1):
        def place(q):
            return (at + q[:, :1] * out + q[:, 1:2] * up + q[:, 2:] * along) * [side, 1, 1]

        r = 0.135
        u, v = np.meshgrid(np.linspace(0, np.pi, 13), np.linspace(0, 2 * np.pi, 21), indexing="ij")
        q = np.stack([np.sin(u) * np.cos(v), np.cos(u), np.sin(u) * np.sin(v)], -1).reshape(-1, 3) * r
        t = grid(13, 21)
        mesh.add(place(q - [0.055, 0, 0]), t if side > 0 else t[:, ::-1], np.stack([q[:, 2] / r, q[:, 1] / r], -1), (0, 0, EYE, 1))
        # Lids and folds: a finer patch of his skin laid over the coarse one
        rings, sectors = 26, 48
        f, g = np.meshgrid(np.linspace(0, 1, rings), np.linspace(0, 2 * np.pi, sectors + 1), indexing="ij")
        slot = np.stack([0.108 * np.cos(g), 0.066 * np.sin(g) + 0.012 * np.cos(g) ** 2], -1)
        far = np.stack([0.33 * np.cos(g), 0.27 * np.sin(g)], -1)
        flat = slot + (far - slot) * (f ** 1.1)[..., None]
        d = f * 0.24
        lift = 0.052 * np.exp(-((d - 0.045) / 0.05) ** 2) - 0.02 * np.exp(-((d - 0.115) / 0.02) ** 2) + 0.030 * np.exp(-((d - 0.165) / 0.035) ** 2)
        lift += 0.016 * np.exp(-((d - 0.27) / 0.04) ** 2) + 0.022 - 0.07 * np.clip((f - 0.7) / 0.3, 0, 1) ** 1.5
        lift *= 1 + 0.35 * np.clip(np.sin(g), -0.6, 1) * (d < 0.3)
        lift = np.where(d < 0.012, 0.0, lift)
        crow = 0.010 * np.sin(g * 9 + d * 30) * np.clip((d - 0.1) / 0.1, 0, 1) * np.clip((0.5 - d) / 0.2, 0, 1)
        spots, coords = [], []
        for (l, h), up_ in zip(flat.reshape(-1, 2), (lift + crow).reshape(-1)):
            s = 6.72 + l
            on_him, around = side_at(s, -0.98 + h, True)
            spots.append(on_him + out * up_)
            coords.append([around, s / 24])
        q = np.array(spots) * [side, 1, 1]
        shade = (1 - 0.45 * np.exp(-(d / 0.03) ** 2) - 0.35 * np.exp(-((d - 0.115) / 0.03) ** 2)).reshape(-1)
        shade *= 1 - 0.35 * np.exp(-((q[:, 2] - NOSE - 6.7) ** 2 + (q[:, 1] + 1.0) ** 2) / 0.12)
        color = np.stack([0 * shade, 0 * shade, 0 * shade, shade], -1)
        mesh.add(q, grid(rings, sectors + 1, flip=side < 0), np.array(coords), color)


def surface(s, x, back=True):
    best = min((abs(body_point(np.array([s]), np.array([a]))[0][0] - x), a) for a in np.linspace(0.05, np.pi - 0.05, 600))
    q = body_point(np.array([s]), np.array([best[1]]))
    return np.array([q[0][0], q[1][0], q[2][0]])


def lay_irons(mesh):
    """Old harpoons "like the quilled seams of an old hide", twisted like corkscrews, and the shattered pole."""
    for s, x, lean, turnaway, long_, twist in ((13.0, -1.05, 38, 20, 1.0, 2.2), (12.2, 0.8, -30, -35, 1.25, 1.4), (16.6, 0.42, -48, 60, 0.8, 3.0), (10.4, -1.35, 55, -15, 1.1, 1.8), (15.5, -0.7, 60, 100, 0.7, 2.6)):
        k = np.linspace(-0.12, 1, 40)
        curl = 0.075 * np.clip(k, 0, 1) * (1 - 0.4 * k)
        path = np.stack([curl * np.cos(k * twist * 2 * np.pi) + 0.10 * k ** 2, k * long_, curl * np.sin(k * twist * 2 * np.pi)], -1)
        path = turned(turned(path, "z", lean), "y", turnaway) + surface(s, x)
        q, t = tube(path, np.where(k > 0.86, 0.034, 0.017), 6)
        mesh.add(q, t, None, (0, 0, IRON, 1))
        # A rag of old line from its socket, lying down his side
        end = path[-1]
        drop = np.linspace(0, 1, 14)
        rag = end + np.stack([np.sign(x) * 0.35 * drop, -0.5 * drop ** 0.7 * long_, 1.5 * drop ** 1.2 + 0.05 * np.sin(drop * 9)], -1)
        q, t = tube(rag, 0.014, 5)
        mesh.add(q, t, None, (0, 0, ROPE, 1))
    foot = surface(12.6, 0.12) - [0, 0.15, 0]
    pole = foot + np.linspace(0, 1, 10)[:, None] * [-0.35, 3.0, 0.75]
    q, t = tube(pole, np.linspace(0.034, 0.03, 10), 8)
    mesh.add(q, t, None, (0, 0, ROPE, 0.8))
    for j in range(4):  # Shattered
        a = j * 1.7
        tip = pole[-1] + [0.02 * np.cos(a), 0, 0.02 * np.sin(a)]
        q, t = tube(np.array([tip - [0, 0.1, 0], tip + [0.02 * np.cos(a), 0.10 + 0.05 * j, 0.02 * np.sin(a)]]), [0.014, 0.002], 5)
        mesh.add(q, t, None, (0, 0, ROPE, 1))


def octaves(shape, cells, seed, count=4, wrap=True):
    """Smooth noise from 0 to 1, that repeats across."""
    r = np.random.default_rng(seed)
    out, size = np.zeros(shape), 1.0
    for o in range(count):
        cy, cx = max(2, int(cells[0] * 2 ** o)), max(2, int(cells[1] * 2 ** o))
        small = r.random((cy, cx))
        yy = np.linspace(0, cy - 1, shape[0])[:, None] * np.ones(shape[1])
        xx = np.linspace(0, cx, shape[1], endpoint=False)[None, :] * np.ones((shape[0], 1))
        out += size * map_coordinates(small, [yy, xx], order=3, mode="grid-wrap")
        size *= 0.5
    out -= out.min()
    return out / out.max()


def paint_skin():
    """Red and green are the slope of the skin, blue its shade. Across is around him, down is along him."""
    H, W = 2048, 1024
    v, u = np.meshgrid(np.linspace(0, 24, H), np.linspace(0, 1, W, endpoint=False), indexing="ij")
    a = u * 2 * np.pi - np.pi / 2
    girth = 2 * np.pi * np.clip(wide(np.clip(v, 0, 23)), 0.4, 3)
    n1, n2, n3 = octaves((H, W), (10, 5), 1), octaves((H, W), (22, 9), 2), octaves((H, W), (90, 50), 3)
    height = 0.012 * n3
    behind = np.clip((v - 6.5) / 3, 0, 1)
    # The body is corrugated in long shriveled ripples that run along him.
    phase = u * 46 + 2.6 * n1 + 1.5 * n2
    ripple = np.abs(np.sin(np.pi * phase)) ** 0.7
    height += 0.050 * ripple * behind * (0.35 + 0.65 * n2) * np.clip((22 - v) / 5, 0.15, 1)
    cross = np.abs(np.sin(np.pi * (v * 1.5 + 2.2 * n1 + 1.1 * n2))) ** 0.6
    height += 0.022 * cross * behind * n1
    # The forehead is pleated: deep creases that bow around the front.
    front = np.clip((7.5 - v) / 2, 0, 1)
    fold = v * 1.9 + 1.3 * np.cos(2 * (a - np.pi / 2)) + 1.7 * n1 + 0.8 * n2
    crease = 1 - np.exp(-(np.abs((fold % 1) - 0.5) / 0.09) ** 1.3)
    height += 0.036 * crease * front * (0.3 + 0.7 * n2)
    long_ = u * 30 + 3.2 * n2 + 2 * n1
    crease = 1 - np.exp(-(np.abs((long_ % 1) - 0.5) / 0.07) ** 1.3)
    height += 0.018 * crease * front * n1
    shade = 0.80 + 0.16 * n1 - 0.10 * n2 + 0.05 * n3
    # "So streaked, and spotted, and marbled with the same shrouded hue"
    marble = np.abs(np.sin(np.pi * (u * 7 + v * 0.35 + 3.4 * n1 + 1.8 * n2))) ** 0.5
    shade -= 0.13 * (1 - marble) * (0.4 + 0.6 * behind)
    pix_v, pix_u = 24 / H, 1 / W

    def scratch(s0, u0, angle, length, width, deep, bow=0.0):
        nonlocal height, shade
        k = np.linspace(0, 1, int(length / pix_v * 1.6) + 2)
        way = angle + bow * (k - 0.5)
        dv, du = np.cos(way) * length / len(k), np.sin(way) * length / len(k)
        vv, uu = s0 + np.cumsum(dv), u0 + np.cumsum(du) / float(girth[min(H - 1, max(0, int(s0 / pix_v))), 0])
        r = max(2, int(width * 2.5 / pix_v))
        for q, (cv, cu) in enumerate(zip(vv, uu)):
            i = int(cv / pix_v)
            if not r < i < H - r:
                continue
            taper = np.sin(np.pi * min(max(k[q], 0.02), 0.98)) ** 0.4
            g = float(girth[i, 0])
            ru = max(1, int(r * pix_v / g / pix_u))
            ii = np.arange(i - r, i + r + 1)
            jj = np.arange(int(cu / pix_u) - ru, int(cu / pix_u) + ru + 1)
            d = np.hypot((ii[:, None] * pix_v - cv), (jj[None, :] * pix_u - cu) * g)
            cut = np.exp(-(d / (width * taper)) ** 2)
            box = np.ix_(ii, jj % W)
            deepest[box] = np.maximum(deepest[box], cut * deep)
            whiten[box] = np.maximum(whiten[box], cut)

    deepest, whiten = np.zeros((H, W)), np.zeros((H, W))
    for _ in range(42):  # Teeth of other bulls, in rakes of parallel lines
        s0, u0, way = dice.uniform(0.8, 9) if dice.random() < 0.7 else dice.uniform(9, 21), dice.uniform(0.15, 0.85), dice.uniform(-1.2, 1.2)
        for k in range(dice.integers(1, 5)):
            scratch(s0 + 0.13 * k, u0 + 0.012 * k, way, dice.uniform(0.8, 2.8), dice.uniform(0.012, 0.022), 0.03, dice.uniform(-0.5, 0.5))
    for s0, u0, way, length in ((9.2, 0.33, 0.9, 3.2), (12.5, 0.68, -0.7, 2.6), (2.0, 0.62, 1.5, 2.2), (15.5, 0.40, 0.4, 1.8)):  # Lances
        scratch(s0, u0, way, length, 0.05, 0.075, 0.5)
    rings = np.zeros((H, W))
    for _ in range(230):  # Rings from the suckers of squid, thickest about the mouth
        cv, cu = abs(dice.normal(0, 2.6)) + 0.4, (dice.choice([0.2, 0.8]) + dice.normal(0, 0.10)) % 1
        r = dice.uniform(0.03, 0.085)
        i, g = int(cv / pix_v), float(girth[int(cv / pix_v), 0])
        ri, rj = int(1.6 * r / pix_v), int(1.6 * r / g / pix_u) + 1
        ii, jj = np.arange(max(0, i - ri), min(H, i + ri)), np.arange(int(cu / pix_u) - rj, int(cu / pix_u) + rj)
        d = np.hypot(ii[:, None] * pix_v - cv, (jj[None, :] * pix_u - cu) * g)
        box = np.ix_(ii, jj % W)
        rings[box] = np.maximum(rings[box], np.exp(-((d - r) / 0.012) ** 2))
    height += -deepest - 0.016 * rings
    shade += 0.16 * whiten - 0.13 * rings
    height = gaussian_filter(height, (0.7, 0.7), mode=("nearest", "wrap"))
    wide_view = gaussian_filter(height, (14, 9), mode=("nearest", "wrap"))
    shade += np.clip((height - wide_view) * 5.5, -0.30, 0.12)
    slope_v = np.gradient(height, axis=0) / pix_v
    slope_u = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / 2 / (pix_u * girth)
    # As a texture in Godot's sense: x along +U, y along -V.
    m = np.sqrt(1 + slope_u ** 2 + slope_v ** 2)
    red, green = 0.5 - 0.5 * slope_u / m, 0.5 + 0.5 * slope_v / m
    picture = np.stack([red, green, np.clip(shade, 0, 1)], -1)
    Image.fromarray((np.clip(picture, 0, 1) * 255 + 0.5).astype("u1")).save(OUT / "whale_skin.webp", quality=90, method=6)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    whale = Mesh()
    for lay in (lay_body, lay_flukes, lay_flippers, lay_jaw, lay_eyes, lay_irons):
        lay(whale)
    write(OUT / "whale.glb", {"Whale": whale})
    paint_skin()
