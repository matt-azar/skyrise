#!/usr/bin/env python3
"""Sculpts what lies on the sea floor of the Moby Dick floor: sand, cliffs, the Pequod's keel from
below, a whale-fall, a stove boat and lost things. Writes game/props/moby/deep_models.glb, and the
picture the water shaders share, art/textures/moby_deep_grain.png.

  tools/moby/deep_models.py [--grain]

Everything is colored at its corners and drawn by game/props/moby/deep_thing.gdshader.
Plan coordinates are the floor's: +x east, +z south, the sand at y = 0.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from deep_places import ROCKS
from deep_shapes import *

ROOT = Path(__file__).resolve().parents[2]
WOOD, DARK_WOOD, OLD_BONE, ROCKY = "#6a5a46", "#3a3128", "#b9ae93", "#4b5350"
RUST, COPPER, BRASS, ROPE, IRON = "#5a3522", "#3f6e62", "#8a7038", "#7d6c4c", "#33312f"
CRUST = linear("#8f8672")
made = {}


def crusted(s, amount=0.5, scale=3.0, seed=3, tint="#7f7a66"):
    """Patches of pale crust, and a darker underside."""
    x, y, z = s.p.T
    k = np.clip(rough(x * scale, y * scale, z * scale, seed) * 2.2 - 1 + amount * 1.6, 0, 1)[:, None] * 0.75
    s.c[:, :3] = s.c[:, :3] * (1 - k) + linear(tint)[:3] * k
    s.shade(lambda p, n: 0.75 + 0.35 * noise(x * 9, y * 9, z * 9, seed + 5) * 0.7 + 0.2 * n[:, 1])
    return s


# The ground --------------------------------------------------------------------------------

def height(x, z):
    """The sand's relief, up to about 10 cm, and level wherever people must step."""
    h = 0.055 + 0.075 * rough(x * 0.33, 0 * x, z * 0.33, 11) + 0.02 * noise(x * 1.1, 0 * x, z * 1.1, 12)
    h = np.clip(h, 0.012, 0.115)
    near = lambda cx, cz, r: np.clip((np.hypot(x - cx, z - cz) - r) / 1.6, 0, 1)
    flat_ = np.minimum.reduce([near(0, 1.3, 1.0), near(-14, 1.3, 1.3), near(15.5, -5, 0.9), near(9.1, 3.0, 1.3), near(9.1, -1, 1.2)])
    h = 0.012 + (h - 0.012) * flat_ ** 0.8
    edge = np.minimum.reduce([20 - np.abs(x), 15 - z])
    return h + 0.16 * np.clip(1 - edge / 1.1, 0, 1) ** 2 * flat_


def sand():
    parts = []
    for x0, z0, x1, z1 in ((-20, 1.3, 20, 15), (8, -5, 20, 1.3)):
        xs, zs = np.linspace(x0, x1, round((x1 - x0) / 0.27) + 1), np.linspace(z0, z1, round((z1 - z0) / 0.27) + 1)
        x, z = np.meshgrid(xs, zs)
        s = sheet(np.stack([x, height(x, z), z], -1), "#8b8069")
        parts.append(face(s, (0, 1, 0)))
    return join(parts)


def face(s, way):
    if (s.n @ np.array(way, float)).mean() < 0:
        s.n, s.f = -s.n, s.f[:, ::-1]
    return s


def cliff(a, b, out, holes, deep, seed, high=5.62, step=0.2):
    """Rock in front of a wall from a to b, standing `deep` out of it. Holes are (from, to, height)."""
    a, b, out = np.array(a, float), np.array(b, float), np.array(out, float)
    long = np.linalg.norm(b - a)
    way = (b - a) / long
    u, y = np.meshgrid(np.linspace(0, long, round(long / step) + 1), np.linspace(0, high, round(high / step) + 1))
    for u0, u1, top in holes: # Bring the grid to the edges of the hole.
        for edge in (u0, u1):
            u = np.where(np.abs(u - edge) < step * 0.5, edge, u)
        y = np.where((np.abs(y - top) < step * 0.5), top, y)
    ledge = np.abs(rough(u * 0.7, y * 1.5, 0 * u, seed, 3))
    d = 0.35 + 0.65 * (1 - ledge * 2.2) + 0.3 * rough(u * 2.1, y * 2.6, 0 * u, seed + 9, 3)
    d = np.clip(d, 0.06, 1.15) * deep
    for u0, u1, top in holes:
        away = np.hypot(np.maximum(np.maximum(u0 - u, u - u1), 0), np.maximum(y - top, 0))
        d = 0.02 + (d - 0.02) * np.clip(away / 0.55, 0, 1) ** 0.7
    points = np.zeros((*u.shape, 3))
    d = d + 0.1 # Clear of the wall behind
    points[..., 0] = a[0] + way[0] * u + out[0] * d
    points[..., 1] = y
    points[..., 2] = a[1] + way[1] * u + out[1] * d
    s = face(sheet(points, ROCKY), (out[0], 0, out[1]))
    mid_u, mid_y = u.reshape(-1)[s.f].mean(1), y.reshape(-1)[s.f].mean(1)
    keep = np.ones(len(s.f), bool)
    for u0, u1, top in holes:
        keep &= ~((mid_u > u0) & (mid_u < u1) & (mid_y < top))
    s.f = s.f[keep]
    s.shade(lambda p, n: (0.45 + 0.75 * np.clip((d.reshape(-1) - 0.1) / deep, 0, 1)) * (1.1 - 0.1 * p[:, 1]))
    return crusted(s, 0.25, 1.6, seed, "#6d5b58")


def boulder(seed, size=(0.6, 0.42, 0.5)):
    def f(x, y, z):
        q = np.sqrt((x / size[0]) ** 2 + (y / size[1]) ** 2 + (z / size[2]) ** 2)
        return (q - 1) * min(size) + 0.16 * rough(x * 2.3, y * 2.8, z * 2.3, seed) + 0.05 * np.abs(noise(x * 7, y * 7, z * 7, seed))
    s = net(f, [-0.95, -0.15, -0.95], [0.95, 0.8, 0.95], 0.1, ROCKY)
    return crusted(s, 0.35, 2.5, seed, "#7a5f5c" if seed % 2 else "#66705c")


def rocks():
    parts = []
    for x, z, kind, size, turn, _ in ROCKS:
        s = [boulder(1), boulder(2, (0.75, 0.3, 0.55)), boulder(3, (0.42, 0.62, 0.45))][kind - 1]
        s = s.size(size).turn(("y", turn)).move(x, 0.1 * size, z)
        s.p[:, 0], s.p[:, 2] = s.p[:, 0].clip(-19.8, 19.8), s.p[:, 2].clip(-4.85, 14.8)
        parts.append(s)
    return join(parts)


# The ship above ------------------------------------------------------------------------------

def hull():
    top, z0, stern, bow = 5.62, 9.4, -16.3, 12.6
    u, v = np.meshgrid(np.linspace(0, 1, 90), np.linspace(-1, 1, 33))
    x = stern + (bow - stern) * u
    b = 2.45 * np.clip(1 - np.abs(2 * u - 0.96) ** 4.5, 0, 1) ** 0.75 + 0.07
    deep = 0.92 * np.clip(1 - np.abs(2 * u - 1) ** 7, 0, 1) ** 0.6 + 0.02
    side = np.sign(v) * np.abs(v) ** 1.15
    y = top - deep * (1 - np.abs(side) ** 2.6)
    lap = (np.abs(v) * 9) % 1
    y -= 0.012 * lap
    s = face(sheet(np.stack([x, y, z0 + side * b], -1), "#33423c"), (0, -1, 0))
    plate = np.floor(u * 40 + np.floor(np.abs(v) * 9) * 0.5) * 13 + np.floor(np.abs(v) * 9) * 7
    s.shade(lambda p, n: (0.55 + 0.8 * _pick(plate) + 0.0 * p[:, 0]) * np.where(lap.reshape(-1) > 0.85, 0.4, 1))
    parts = [crusted(s, 0.3, 1.4, 21, "#7f8b78"),
        crusted(beam((stern - 0.1, 4.62, z0), (bow - 0.9, 4.62, z0), 0.34, 0.34, DARK_WOOD, 0.01), 0.35, 2, 22)]
    parts.append(crusted(beam((bow - 1.0, 4.62, z0), (bow + 0.55, 5.66, z0), 0.3, 0.34, DARK_WOOD, 0.01), 0.35, 2, 23)) # The forefoot
    parts.append(crusted(beam((stern - 0.02, 4.45, z0), (stern - 0.02, 5.62, z0), 0.24, 0.36, DARK_WOOD, 0.01, (1, 0, 0)), 0.35, 2, 24))
    blade = [[0, 0], [-1.05, 0.02], [-1.2, 0.35], [-0.95, 1.2], [0, 1.2]]
    p = np.array([[stern - 0.24 + a, 4.44 + c, z0 + w] for w in (-0.09, 0.09) for a, c in blade])
    f = [[0, 1, 2], [0, 2, 3], [0, 3, 4], [5, 7, 6], [5, 8, 7], [5, 9, 8]] + [q for i in range(5) for q in ([i, i + 5, (i + 1) % 5], [(i + 1) % 5, i + 5, (i + 1) % 5 + 5])]
    parts.append(crusted(outward(flat(p, "#3c4a42", f)), 0.35, 2.5, 25))
    for y in (4.75, 5.2): # The rudder's iron straps
        parts.append(box(0.62, 0.07, 0.24, RUST).move(stern - 0.34, y, z0))
    for i in range(70): # Weed and goose barnacles that hang from her
        a, side_ = rng.uniform(0.06, 0.94), rng.uniform(-0.9, 0.9)
        bx = 2.45 * (1 - abs(2 * a - 0.96) ** 4.5) ** 0.75
        px, pz = stern + (bow - stern) * a, z0 + side_ * bx
        py = top - 0.92 * (1 - abs(2 * a - 1) ** 7) ** 0.6 * (1 - abs(side_) ** 2.6)
        long = rng.uniform(0.12, 0.5)
        q = [[px, py + 0.02, pz], [px + 0.03, py - long / 2, pz + 0.03], [px - 0.03, py - long, pz]]
        parts.append(sweep(q, [0.018, 0.022, 0.004], "#4a5a34" if i % 3 else "#a59b86", 4))
    return join(parts)


def _pick(n):
    q = np.sin(n * 12.9898) * 43758.5453
    return (q - np.floor(q)).reshape(-1)


def link():
    """One link of stud chain, 0.2 m long, upright."""
    a = np.linspace(0, 2 * np.pi, 13)
    ring = np.stack([0.062 * np.cos(a), 0.092 * np.sin(a), 0 * a], 1)
    s = sweep(ring, 0.021, RUST, 6, close=False)
    return s + sweep([[-0.06, 0, 0], [0.06, 0, 0]], 0.013, RUST, 5)


def anchor():
    """An old anchor with a wooden stock, lying with one arm in the sand. The ring is at its origin's end."""
    parts = [sweep([[0, 0, 0], [2.7, 0, 0]], np.array([0.085, 0.12]), IRON, 8)]
    a = np.radians(np.linspace(-62, 62, 13))
    arc = np.stack([2.72 - 1.35 + 1.35 * np.cos(a), 1.35 * np.sin(a), 0 * a], 1)
    parts.append(sweep(arc, 0.055 + 0.075 * np.cos(a) ** 2, IRON, 8))
    for side in (-1, 1):
        tip, way = arc[-1 if side > 0 else 0], np.array([np.cos(np.radians(62)) * -1, side * np.sin(np.radians(62)), 0])
        w = np.array([[0, 0.0, 0.03], [-0.34, 0.17, 0.02], [-0.42, 0.0, 0.03], [0.12, 0.0, 0.03]])
        t = np.array([-0.88, side * 0.47, 0])
        palm = [tip + np.array([0.1, side * 0.02, 0]), tip + t * 0.32 + [0, 0, 0.21], tip + t * 0.52 + [0, 0, 0.17], tip + t * 0.52 - [0, 0, 0.17], tip + t * 0.32 - [0, 0, 0.21]]
        inward = np.array([-0.47, -side * 0.88, 0]) * 0.035
        p = np.array([q + inward * k for k in (0.4, 2.2) for q in palm])
        f = [[0, 1, 2], [0, 2, 3], [0, 3, 4], [5, 7, 6], [5, 8, 7], [5, 9, 8]] + [q for i in range(5) for q in ([i, i + 5, (i + 1) % 5], [(i + 1) % 5, i + 5, (i + 1) % 5 + 5])]
        parts.append(outward(flat(p, IRON, f)))
    for side in (-1, 1): # The stock crosses the arms
        parts.append(beam((0.28, 0, side * 0.02), (0.28, 0, side * 1.25), 0.2, 0.22, DARK_WOOD, 0.012))
        for d in (0.3, 0.75):
            parts.append(box(0.24, 0.25, 0.06, RUST).move(0.28, -0.125, side * d))
    b = np.linspace(0, 2 * np.pi, 17)
    parts.append(sweep(np.stack([-0.17 + 0.2 * np.cos(b), 0 * b, 0.2 * np.sin(b)], 1), 0.03, IRON, 6, close=False))
    s = join(parts)
    # Tip it over: the stock flat on the sand at one end, one arm sunk at the other.
    s = s.turn(("x", 78)).turn(("z", -5)).move(0, 0.24, 0)
    return crusted(s, 0.42, 3, 31, "#8a6a52")


# The whale-fall ------------------------------------------------------------------------------

def bone(s, seed, green=0.25):
    s = crusted(s, green, 2.2, seed, "#5d6a55")
    return s.shade(lambda p, n: 0.62 + 0.38 * np.clip(p[:, 1] / 0.5, 0, 1))


def ribs():
    """Two rows of ribs to walk between, along x, with the backbone fallen beside them."""
    parts = []
    for i in range(9):
        x = -15.9 + i * 0.78
        full = 1 - ((i - 3.4) / 6.6) ** 2
        for side in (-1, 1):
            tall, wide = 2.75 * full, 1.12 + 0.28 * full
            lean = 0.12 * noise(i * 1.7, side * 3.1, 0.5) + 0.1
            path = curve([[x, -0.12, side * wide * 0.96], [x + lean * 0.4, tall * 0.35, side * wide * 1.16], [x + lean, tall * 0.72, side * wide * 0.98],
                          [x + lean * 1.6, tall * 0.94, side * wide * 0.55], [x + lean * 2, tall, side * wide * 0.2]], 6)
            r = np.interp(np.linspace(0, 1, len(path)), [0, 0.3, 0.8, 1], [0.05, 0.078, 0.062, 0.05])
            if (i, side) in ((6, 1), (2, -1)): # Broken off
                cut = 13 if i == 6 else 17
                path, r = path[:cut], r[:cut]
                r[-1] *= 0.5
            parts.append(sweep(path, r, OLD_BONE, 7, 0.62, up=(1, 0, 0)))
    for i in range(13):
        big = 1 - i * 0.045
        x, z = -15.6 + i * 0.72 + rng.uniform(-0.1, 0.1), -2.35 + 0.5 * np.sin(i * 0.6) + rng.uniform(-0.1, 0.1)
        v = [lathe([[0, -0.15], [0.17, -0.15], [0.19, -0.12], [0.15, 0], [0.19, 0.12], [0.17, 0.15], [0, 0.15]], OLD_BONE, 12).turn(("z", 90))]
        v.append(sweep([[0, 0.12, 0], [-0.05, 0.34, 0], [-0.13, 0.55, 0]], [0.07, 0.05, 0.03], OLD_BONE, 6, 0.4, up=(0, 0, 1)))
        for side in (-1, 1):
            v.append(sweep([[0, 0, side * 0.12], [-0.02, 0.0, side * 0.42]], [0.07, 0.035], OLD_BONE, 6, 0.45))
        parts.append(join(v).size(big).turn(("x", rng.uniform(-70, 70))).turn(("y", rng.uniform(-35, 35))).move(x, 0.13 * big, z))
    return bone(join(parts), 41)


def skull():
    """A sperm whale's skull, with the great basin that held the case. The beak points to -x."""
    def f(x, y, z):
        beak = np.sqrt((np.clip((x + 0.5) / 1.75, None, 0) * 1.0) ** 2 * 0 + (z / (0.18 + 0.62 * np.clip((x + 2.2) / 2.2, 0, 1))) ** 2 + ((y - 0.24) / 0.2) ** 2) - 1
        beak = np.maximum(beak * 0.18, np.maximum(-(x + 2.1), x - 0.2))
        dish = ball(x, y, z, (0.0, 0.62, 0), (0.95, 0.95, 1.02))
        hollow = ball(x, y, z, (-0.42, 0.98, 0), (1.0, 0.98, 0.86))
        brain = ball(x, y, z, (0.42, 0.5, 0), (0.5, 0.46, 0.62))
        d = blob(beak, blob(dish, brain, 0.12), 0.18)
        d = np.maximum(d, -hollow)
        for side in (-1, 1): # Eye sockets, and the holes that carried its breath
            d = np.maximum(d, -ball(x, y, z, (-0.28, 0.3, side * 0.98), (0.24, 0.17, 0.2)))
        d = np.maximum(d, -ball(x, y, z, (-0.45, 0.32, 0.16), (0.2, 0.3, 0.09)))
        return d + 0.02 * rough(x * 5, y * 5, z * 5, 6)
    return bone(net(f, [-2.25, -0.1, -1.2], [1.05, 1.75, 1.2], 0.055, OLD_BONE), 43, 0.2)


def jaw():
    """The lower jaw, teeth up. The tip is at -x."""
    parts = []
    for side in (-1, 1):
        path = curve([[-1.9, 0.09, side * 0.07], [-0.6, 0.08, side * 0.12], [0.2, 0.08, side * 0.32], [1.0, 0.14, side * 0.66], [1.35, 0.3, side * 0.78]], 6)
        parts.append(sweep(path, np.interp(np.linspace(0, 1, len(path)), [0, 0.5, 0.85, 1], [0.05, 0.075, 0.12, 0.04]), OLD_BONE, 8))
    b = bone(join(parts), 47)
    teeth = []
    for i in range(19):
        for side in (-1, 1):
            x = -1.85 + i * 0.105
            teeth.append(sweep([[x, 0.1, side * 0.085], [x - 0.004, 0.17, side * 0.1], [x + 0.012, 0.235, side * 0.105]], [0.024, 0.022, 0.003], "#e2d8bd", 6))
    return b + join(teeth)


# The stove boat ------------------------------------------------------------------------------

def boat_at(u, v):
    u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float))
    w = 0.95 * (1 - np.abs(u) ** 2.6) + 0.02
    low = 0.34 * np.abs(u) ** 3
    high = 0.64 + 0.36 * np.abs(u) ** 2.4
    a = np.abs(v) * np.pi / 2
    return np.stack([3.6 * u, low + (high - low) * (1 - np.cos(a)) ** 0.85, w * np.sign(v) * np.sin(a) ** 0.8], -1)


def boat():
    """A whaleboat, 7.2 m long along x, stove in on one side. Upright here. The floor leans it."""
    u, v = np.meshgrid(np.linspace(-1, 1, 84), np.linspace(-1, 1, 45))
    p = boat_at(u, v)
    lap = (np.abs(v) * 8) % 1
    p[..., 2] += np.sign(v) * 0.014 * (1 - lap)
    hole = np.hypot((u - 0.33) * 3.4, (v - 0.55) * 2.0) + 0.3 * noise(u * 14, np.floor(np.abs(v) * 8) * 1.7, 0 * u, 5)
    bite = np.hypot((u + 0.98) * 2.6, (v - 0.8) * 0.9) + 0.25 * noise(u * 17, np.floor(np.abs(v) * 8) * 2.3, 0 * u, 8)
    gone = (hole < 0.62) | (bite < 0.5)
    parts = []
    tone = 0.62 + 0.5 * _pick(np.floor(np.abs(v) * 8) + 20 * (v > 0) + 40 * np.floor(u * 1.7))
    for inner in (0, 1):
        q = p.copy()
        if inner:
            q[..., 1] += 0.024
            q[..., 2] *= 0.972
        s = sheet(q, WOOD if inner else "#7d7663")
        s.f = s.f[~gone.reshape(-1)[s.f].any(1)]
        center = s.p.copy(); center[:, 1] = 0.7; center[:, 2] = 0
        if ((s.n * (s.p - center)).sum(1).mean() < 0) != bool(inner):
            s.n, s.f = -s.n, s.f[:, ::-1]
        s.shade(lambda a, n: tone * np.where(lap.reshape(-1) > 0.86, 0.35, 1))
        parts.append(s)
    for at in np.linspace(-0.82, 0.82, 17): # Steamed frames
        for a, b in ((-1, 0.0), (0.0, 1)):
            vs = np.linspace(a, b, 9)
            if b == 1 and 0.12 < at < 0.5:
                vs = vs[:4 + int(3 * _pick(np.array(at))[0])]
            q = boat_at(at, vs); q[:, 1] += 0.036; q[:, 2] *= 0.95
            parts.append(sweep(q, 0.017, WOOD, 4))
    for side in (-1, 1): # Gunwales
        us = np.linspace(-0.97 if side < 0 else -0.72, 0.97, 30)
        if side > 0:
            for run in (us[us < 0.1], us[us > 0.55]):
                parts.append(sweep(boat_at(run, np.full(len(run), 1.0)), 0.032, DARK_WOOD, 5))
        else:
            parts.append(sweep(boat_at(us, np.full(len(us), -1.0)), 0.032, DARK_WOOD, 5))
    for at in (-0.55, -0.27, 0.02, 0.62): # Thwarts
        e = boat_at(at, np.array([0.72]))[0]
        parts.append(box(0.24, 0.035, 2 * e[2] * 0.98, WOOD, 0.006).move(3.6 * at, 0.42, 0))
        parts.append(box(0.05, 0.3, 0.05, DARK_WOOD).move(3.6 * at, 0.13, 0))
    parts.append(beam((-2.9, 0.09, 0), (2.9, 0.09, 0), 0.12, 0.05, DARK_WOOD))
    parts.append(sweep(curve([[-3.55, 0.3, 0], [-3.68, 0.7, 0], [-3.72, 1.06, 0]], 4), 0.05, DARK_WOOD, 6)) # Stem
    parts.append(sweep(curve([[3.5, 0.3, 0], [3.66, 0.7, 0], [3.7, 1.05, 0]], 4), 0.05, DARK_WOOD, 6))
    parts.append(lathe([[0.07, 0], [0.085, 0.05], [0.07, 0.32], [0.09, 0.34], [0.085, 0.42], [0, 0.43]], DARK_WOOD, 12).move(3.05, 0.72, 0)) # Loggerhead
    parts.append(box(0.9, 0.03, 0.8, WOOD, 0.004).move(3.0, 0.68, 0))
    s = join(parts)
    s = crusted(s, 0.22, 2.4, 51, "#6f745f")
    return s


def oar(long=3.6):
    s = sweep([[0, 0, 0], [long * 0.7, 0, 0]], [0.024, 0.028], WOOD, 7)
    blade = lathe([[0, 0], [0.03, 0.05], [0.075, 0.35], [0.08, 0.9], [0.06, 1.05], [0, 1.08]], "#8a7a5c", 10).size(1, 1, 0.16).turn(("z", -90)).move(long * 0.68, 0, 0)
    return crusted(s + blade, 0.15, 3, 53)


def tub():
    """A line tub with the whale-line still coiled in it."""
    parts = [lathe([[0.29, 0], [0.36, 0.42], [0.335, 0.42], [0.28, 0.24], [0, 0.24]], WOOD, 20)]
    for y, r in ((0.07, 0.307), (0.33, 0.352)):
        parts.append(lathe([[r, y], [r + 0.008, y + 0.004], [r + 0.012, y + 0.045], [r + 0.004, y + 0.05]], RUST, 20))
    a = np.linspace(0, 14 * np.pi, 150)
    r = 0.05 + 0.26 * a / a[-1]
    parts.append(sweep(np.stack([r * np.cos(a), 0.29 + 0.035 * a / a[-1], r * np.sin(a)], 1), 0.017, ROPE, 5))
    a = np.linspace(0, 4 * np.pi, 50)
    parts.append(sweep(np.stack([0.24 * np.cos(a), 0.345 + 0.01 * np.sin(a * 2.3), 0.24 * np.sin(a)], 1), 0.016, ROPE, 5))
    return crusted(join(parts), 0.15, 4, 55)


def run_line(points):
    """The line, from the tub out over the sand."""
    path = curve(points, 14)
    path[:, 0] += 0.05 * np.sin(np.arange(len(path)) * 0.55)
    path[:, 2] += 0.06 * np.sin(np.arange(len(path)) * 0.41)
    low = path[:, 1] < 0
    path[low, 1] = height(path[low, 0], path[low, 2]) + 0.012
    return sweep(path, 0.0165, ROPE, 5)


def iron():
    """A harpoon, point up from its origin's end, 2.2 m."""
    parts = [sweep([[0, 0, 0], [0, 1.25, 0]], [0.022, 0.026], WOOD, 7), sweep([[0, 1.18, 0], [0, 1.34, 0]], [0.03, 0.02], ROPE, 7),
        sweep([[0, 1.3, 0], [0, 2.08, 0]], 0.0085, IRON, 6)]
    head = np.array([[0, 0.2], [0.075, 0.03], [0.05, 0.03], [0.012, 0.07], [0, 0.02], [-0.055, 0.0], [-0.03, 0.06]])
    k = len(head)
    p = np.array([[a, 2.02 + b, w] for w in (-0.006, 0.006) for a, b in head])
    f = [[0, i, i + 1] for i in range(1, k - 1)] + [[k, k + i + 1, k + i] for i in range(1, k - 1)]
    parts.append(flat(p, "#6b6d6c", np.array(f + [q[::-1] for q in f])))
    return join(parts)


def bent_iron():
    """One that has been in him: twisted like a corkscrew."""
    t = np.linspace(0, 1, 40)
    path = np.stack([0.055 * np.sin(t * 22) * t, 1.2 + 0.75 * t, 0.055 * np.cos(t * 22) * t], 1)
    s = sweep([[0, 0, 0], [0, 1.2, 0]], [0.022, 0.026], DARK_WOOD, 7) + sweep(path, 0.0085, RUST, 6)
    return crusted(s, 0.4, 5, 57)


# Lost things ----------------------------------------------------------------------------------

def turned(points, c=DARK_WOOD, sides=12):
    return lathe(points, c, sides)


def table():
    parts = []
    for i in range(4):
        parts.append(box(1.35, 0.035, 0.19, "#5b4330", 0.002).move(0, 0.705, -0.297 + i * 0.198))
    parts.append(box(1.2, 0.09, 0.03, DARK_WOOD).move(0, 0.61, -0.33)); parts.append(box(1.2, 0.09, 0.03, DARK_WOOD).move(0, 0.61, 0.33))
    parts.append(box(0.03, 0.09, 0.66, DARK_WOOD).move(-0.6, 0.61, 0)); parts.append(box(0.03, 0.09, 0.66, DARK_WOOD).move(0.6, 0.61, 0))
    for x in (-0.58, 0.58):
        for z in (-0.31, 0.31):
            parts.append(turned([[0.03, 0], [0.036, 0.06], [0.022, 0.09], [0.034, 0.2], [0.04, 0.34], [0.026, 0.46], [0.04, 0.5], [0.04, 0.7]], DARK_WOOD, 10).move(x, 0, z))
    for side in (-0.385, 0.385): # The rail that keeps plates on a table at sea
        parts.append(box(1.35, 0.025, 0.012, DARK_WOOD).move(0, 0.74, side))
    return crusted(join(parts), 0.12, 3, 61)


def chair():
    """A captain's chair, facing +z, seat 0.45 m up."""
    parts = [box(0.5, 0.045, 0.48, "#5b4330", 0.003).move(0, 0.405, 0)]
    for x in (-0.2, 0.2):
        for z in (-0.19, 0.19):
            parts.append(sweep([[x * 1.2, 0, z * 1.2], [x, 0.41, z]], [0.017, 0.022], DARK_WOOD, 7))
        parts.append(sweep([[x * 1.13, 0.15, -0.21], [x * 1.13, 0.15, 0.21]], 0.012, DARK_WOOD, 6))
    a = np.radians(np.linspace(0, 180, 19))
    arm = np.stack([0.28 * np.cos(a), 0.68 + 0.05 * np.sin(a), 0.16 - 0.4 * np.sin(a)], 1)
    parts.append(sweep(np.concatenate([[[0.27, 0.68, 0.24]], arm, [[-0.27, 0.68, 0.24]]]), 0.026, "#5b4330", 8, 0.7))
    crest = np.radians(np.linspace(40, 140, 11))
    parts.append(sweep(np.stack([0.27 * np.cos(crest), 0 * crest + 0.83, 0.15 - 0.42 * np.sin(crest)], 1), 0.032, "#5b4330", 8, 1.6))
    for q in np.radians(np.linspace(8, 172, 9)):
        parts.append(sweep([[0.2 * np.cos(q), 0.44, 0.1 - 0.29 * np.sin(q)], [0.28 * np.cos(q), 0.69, 0.16 - 0.4 * np.sin(q)], [0.275 * np.cos(q), 0.69 + 0.13 * (np.sin(q) > 0.62), 0.15 - 0.415 * np.sin(q)]], 0.011, DARK_WOOD, 6))
    return crusted(join(parts), 0.12, 3, 63)


def lamp():
    """A brass whale-oil lamp with two wicks."""
    s = lathe([[0, 0], [0.075, 0], [0.078, 0.012], [0.03, 0.03], [0.018, 0.055], [0.026, 0.07], [0.02, 0.085], [0.055, 0.115], [0.062, 0.15], [0.05, 0.18], [0.02, 0.195], [0, 0.197]], BRASS, 18)
    for x in (-0.012, 0.012):
        s = s + sweep([[x, 0.19, 0], [x, 0.222, 0]], 0.0065, BRASS, 6)
    a = np.linspace(-1.9, 1.9, 12)
    return s + sweep(np.stack([-0.062 - 0.035 * np.cos(a), 0.1 + 0.04 * np.sin(a), 0 * a], 1), 0.006, BRASS, 6)


def flame():
    return lathe([[0, 0], [0.007, 0.004], [0.0095, 0.014], [0.006, 0.032], [0, 0.052]], "#ffffff", 8)


def street_lamp():
    """A gas lamp off a Manhattan corner, 3.1 m."""
    parts = [lathe([[0.2, 0], [0.2, 0.08], [0.15, 0.12], [0.13, 0.42], [0.15, 0.46], [0.085, 0.56], [0.066, 0.62], [0.058, 1.2], [0.075, 1.23], [0.075, 1.27], [0.055, 1.3], [0.044, 2.28],
        [0.07, 2.32], [0.07, 2.36], [0.035, 2.42], [0.035, 2.5]], "#2f3c38", 14)]
    for i in range(8): # Fluting on the foot
        a = i * np.pi / 4
        parts.append(sweep([[0.15 * np.cos(a), 0.12, 0.15 * np.sin(a)], [0.135 * np.cos(a), 0.42, 0.135 * np.sin(a)]], 0.012, "#2f3c38", 5))
    parts.append(sweep([[-0.32, 2.2, 0], [0.32, 2.2, 0]], 0.014, "#2f3c38", 6)) # The lamplighter's ladder rest
    low, high, y0, y1 = 0.115, 0.185, 2.52, 2.92
    for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        parts.append(sweep([[sx * low, y0, sz * low], [sx * high, y1, sz * high]], 0.011, "#2f3c38", 5))
    for q, y in ((low, y0), (high, y1)):
        c = [[-q, y, -q], [q, y, -q], [q, y, q], [-q, y, q], [-q, y, -q]]
        parts += [sweep(c[i:i + 2], 0.013, "#2f3c38", 5) for i in range(4)]
    s = high + 0.035
    p = [[-s, 2.92, -s], [s, 2.92, -s], [s, 2.92, s], [-s, 2.92, s], [-0.06, 3.07, -0.06], [0.06, 3.07, -0.06], [0.06, 3.07, 0.06], [-0.06, 3.07, 0.06]]
    f = [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6]] + [q for i in range(4) for q in ([i, i + 4, (i + 1) % 4], [(i + 1) % 4, i + 4, (i + 1) % 4 + 4])]
    parts.append(outward(flat(np.array(p) - [0, 2.99, 0], "#2f3c38", f)).move(0, 2.99, 0))
    parts.append(lathe([[0.05, 3.07], [0.05, 3.1], [0.02, 3.12], [0.025, 3.15], [0, 3.18]], "#2f3c38", 8))
    parts.append(sweep([[0, 2.5, 0], [0, 2.62, 0]], 0.01, BRASS, 6))
    return crusted(join(parts), 0.3, 3, 65, "#6d6f58")


def lamp_glass():
    """The burning gas and its panes, which shine by themselves."""
    low, high, y0, y1 = 0.11, 0.178, 2.53, 2.91
    p = np.array([[-low, y0, -low], [low, y0, -low], [low, y0, low], [-low, y0, low], [-high, y1, -high], [high, y1, -high], [high, y1, high], [-high, y1, high]])
    f = [q for i in range(4) for q in ([i, i + 4, (i + 1) % 4], [(i + 1) % 4, i + 4, (i + 1) % 4 + 4])]
    s = flat(p, "#ffffff", f)
    return s.alpha(lambda q: np.clip((q[:, 1] - y0) / (y1 - y0), 0, 1))


def bell_frame():
    """What is left of a ship's belfry."""
    parts = [beam((-0.42, -0.1, 0), (-0.38, 1.95, 0.02), 0.13, 0.13, DARK_WOOD, 0.012), beam((0.42, -0.1, 0), (0.37, 1.95, -0.02), 0.13, 0.13, DARK_WOOD, 0.012),
        beam((-0.62, 1.93, 0), (0.6, 1.99, 0), 0.15, 0.12, DARK_WOOD, 0.012, (0, 1, 0.01))]
    for side in (-1, 1):
        parts.append(sweep(curve([[side * 0.38, 1.5, 0], [side * 0.3, 1.72, 0], [side * 0.14, 1.9, 0]], 5), 0.04, DARK_WOOD, 6, 0.7))
    parts.append(beam((-1.2, 0.03, 0.35), (1.0, 0.06, -0.3), 0.34, 0.07, WOOD, 0.012)) # The deck she took with her
    parts.append(beam((-1.0, 0.04, -0.25), (1.35, 0.03, 0.28), 0.3, 0.06, WOOD, 0.012))
    return crusted(join(parts), 0.42, 2.6, 67)


def bell():
    """Hangs from its origin."""
    outline = [[0, -0.03], [0.06, -0.035], [0.1, -0.06], [0.125, -0.12], [0.135, -0.24], [0.16, -0.32], [0.205, -0.385], [0.21, -0.4], [0.195, -0.4], [0.14, -0.3], [0.11, -0.12], [0, -0.07]]
    s = lathe(outline[::-1], "#7c7a4c", 24)
    s = s + lathe([[0.02, -0.03], [0.045, 0.0], [0.045, 0.05], [0.02, 0.07], [0, 0.07]], "#7c7a4c", 10)
    return crusted(s, 0.3, 6, 69, "#4f8272")


def clapper():
    return sweep([[0, -0.08, 0], [0, -0.33, 0], [0, -0.36, 0], [0, -0.4, 0]], [0.012, 0.014, 0.04, 0.03], IRON, 8) \
        + sweep(curve([[0, -0.4, 0], [0.01, -0.55, 0.01], [-0.01, -0.74, 0.0]], 4), [*np.full(8, 0.013), 0.024], ROPE, 6)


def chest():
    parts = [box(0.98, 0.42, 0.5, "#51402c", 0.006).move(0, 0.03, 0)]
    s = parts[0]
    s.f = s.f[~((s.n[s.f[:, 0]][:, 1] > 0.9))] # No top
    for w, d, x, z in ((0.9, 0.03, 0, -0.225), (0.9, 0.03, 0, 0.225), (0.03, 0.44, -0.465, 0), (0.03, 0.44, 0.465, 0)): # The wall's thickness
        parts.append(box(w + 0.05, 0.4, d + 0.012, "#46361f").move(x, 0.05, z))
    for x in (-0.36, 0.36):
        parts.append(box(0.06, 0.43, 0.52, RUST).move(x, 0.03, 0))
        s = parts[-1]; s.f = s.f[~((s.n[s.f[:, 0]][:, 1] > 0.9))]
    parts.append(box(0.12, 0.1, 0.02, BRASS).move(0, 0.3, 0.255))
    for side in (-1, 1): # Beckets, the rope handles
        parts.append(sweep(curve([[side * 0.5, 0.33, -0.09], [side * 0.55, 0.24, 0], [side * 0.5, 0.33, 0.09]], 5), 0.014, ROPE, 6))
    return crusted(join(parts), 0.2, 3, 71)


def chest_lid():
    """Turns on its back edge: the origin is the hinge, and it lies toward +z."""
    s = box(1.02, 0.05, 0.54, "#5a4833", 0.004).move(0, 0, 0.27)
    for x in (-0.36, 0.36):
        s = s + box(0.06, 0.058, 0.55, RUST).move(x, -0.002, 0.27)
    s = s + box(0.94, 0.006, 0.44, "#8a7a52").move(0, -0.006, 0.27) # Papered inside
    return crusted(s + box(0.1, 0.09, 0.015, BRASS).move(0, -0.06, 0.545), 0.2, 3, 73)


def hoard():
    """The miser-merman's heap: what goes over the side of ships."""
    parts = [face(sheet(np.stack(np.meshgrid(np.linspace(-0.45, 0.45, 12), [0], np.linspace(-0.21, 0.21, 7), indexing="ij"), -1)[:, 0], "#3a3326"), (0, 1, 0))]
    g = parts[0]
    g.p[:, 1] = 0.3 + 0.07 * np.cos(g.p[:, 0] * 3.2) * np.cos(g.p[:, 2] * 5)
    top = lambda x, z: 0.3 + 0.07 * np.cos(x * 3.2) * np.cos(z * 5)
    tones = [BRASS, "#8f8f8a", "#b0a68a", "#6b4a30", "#3d5a66", "#7a3a2c", "#a08a4a"]
    for i in range(120):
        x, z = rng.uniform(-0.42, 0.42), rng.uniform(-0.18, 0.18)
        kind, c = i % 6, tones[i % 7]
        if kind in (0, 1): # Coins and buttons
            q = lathe([[0, 0], [0.013, 0], [0.013, 0.003], [0, 0.003]], c, 8)
        elif kind == 2: # Beads and marbles
            q = lathe([[0, 0], [0.008, 0.004], [0.01, 0.01], [0.006, 0.018], [0, 0.02]], c, 7)
        elif kind == 3: # Spoons
            q = sweep([[0, 0, 0], [0.09, 0.006, 0], [0.1, 0.004, 0], [0.12, 0.002, 0], [0.135, 0.004, 0]], [0.004, 0.003, 0.012, 0.015, 0.004], "#9a9a92", 6, 0.4)
        elif kind == 4: # Rings and spectacles' rims
            a = np.linspace(0, 2 * np.pi, 10)
            q = sweep(np.stack([0.012 * np.cos(a), 0 * a, 0.012 * np.sin(a)], 1), 0.002, BRASS, 4, close=False)
        else: # Keys
            a = np.linspace(0, 2 * np.pi, 8)
            q = sweep(np.stack([0.011 * np.cos(a), 0 * a, 0.011 * np.sin(a)], 1), 0.003, RUST, 4, close=False) + sweep([[0.011, 0, 0], [0.07, 0, 0]], 0.003, RUST, 4) + box(0.012, 0.004, 0.016, RUST).move(0.062, -0.002, 0.008)
        parts.append(q.turn(("x", rng.uniform(-35, 35))).turn(("y", rng.uniform(0, 360))).move(x, top(x, z) + rng.uniform(0.0, 0.02), z))
    # A watch, a boot buckle, a doll's arm and a teacup stand out of it
    parts.append(lathe([[0, 0], [0.026, 0], [0.028, 0.006], [0.024, 0.012], [0, 0.013]], BRASS, 14).turn(("x", 50)).move(0.12, 0.39, 0.05))
    parts.append(lathe([[0.018, 0], [0.026, 0.01], [0.036, 0.055], [0.034, 0.055], [0.022, 0.012], [0, 0.01]], "#b8b7a6", 14).turn(("z", 38)).move(-0.2, 0.36, 0.03))
    return join(parts)


def crockery():
    parts = []
    plate = [[0, 0.004], [0.06, 0], [0.075, 0.004], [0.118, 0.018], [0.12, 0.021], [0.074, 0.009], [0, 0.008]]
    bowl = [[0, 0], [0.04, 0], [0.042, 0.008], [0.075, 0.035], [0.088, 0.068], [0.084, 0.068], [0.07, 0.038], [0, 0.012]]
    cup = [[0, 0], [0.028, 0], [0.04, 0.03], [0.043, 0.075], [0.04, 0.075], [0.036, 0.03], [0, 0.008]]
    for outline, x, z, tip, tone in ((plate, 0, 0, 12, "#a9a691"), (plate, 0.35, 0.2, 55, "#9fa49b"), (plate, -0.3, 0.38, 8, "#a9a691"), (bowl, 0.12, 0.42, 35, "#7e97a0"), (cup, -0.42, 0.05, 80, "#a9a691"),
                                     (cup, 0.5, -0.18, 20, "#7e97a0"), (bowl, -0.1, -0.35, 170, "#a9a691"), (plate, 0.75, 0.35, 70, "#a9a691")):
        s = lathe(outline, tone, 16)
        parts.append(s.turn(("x", tip)).turn(("y", rng.uniform(0, 360))).move(x, 0.075 + 0.0006 * tip, z))
    s = lathe([[0, 0], [0.075, 0], [0.11, 0.05], [0.115, 0.1], [0.07, 0.16], [0.05, 0.17], [0.045, 0.165], [0, 0.16]], "#5a5f5c", 16)
    s = s + sweep(curve([[0.1, 0.06, 0], [0.17, 0.09, 0], [0.2, 0.15, 0]], 4), 0.016, "#5a5f5c", 6)
    parts.append(s.turn(("z", 65)).move(0.55, 0.14, 0.65)) # The coffee pot
    return crusted(join(parts), 0.15, 9, 75, "#6a705a")


def bottle():
    """Lies along x with its cork in and a letter inside."""
    glass = lathe([[0, 0], [0.036, 0], [0.04, 0.008], [0.04, 0.15], [0.03, 0.185], [0.014, 0.21], [0.013, 0.26], [0.017, 0.262], [0.017, 0.275], [0, 0.275]], "#2e4a35", 14)
    glass.shade(lambda p, n: 0.7 + 1.1 * np.clip(np.sin(p[:, 0] * 90 + 1) * 0.5 + 0.2, 0, 1))
    letter = lathe([[0.041, 0.04], [0.0415, 0.05], [0.0415, 0.13], [0.041, 0.14]], "#c9bd98", 14)
    letter.f = letter.f[np.abs(np.arctan2(letter.p[letter.f[:, 0], 0], letter.p[letter.f[:, 0], 2])) < 1.1]
    cork = lathe([[0.012, 0.27], [0.013, 0.295], [0, 0.295]], "#8a6a45", 8)
    return (glass + letter + cork).turn(("z", -90)).move(-0.14, 0.04, 0)


def board():
    """A stern board off some ship, for carved words. Faces +z, and leans back."""
    s = box(1.1, 0.3, 0.05, "#4f4a3c", 0.015).move(0, 0.42, 0)
    s = s + beam((-0.42, -0.1, -0.05), (-0.42, 0.7, -0.05), 0.07, 0.07, DARK_WOOD, 0.01) + beam((0.4, -0.1, -0.05), (0.42, 0.62, -0.05), 0.07, 0.07, DARK_WOOD, 0.01)
    return crusted(s, 0.1, 3, 77)


def hat():
    """A slouched black hat."""
    a = np.linspace(0, 2 * np.pi, 33)
    r = np.array([0.0, 0.05, 0.085, 0.098, 0.104, 0.108, 0.15, 0.195, 0.2])
    y = np.array([0.115, 0.125, 0.12, 0.1, 0.05, 0.012, 0.004, 0.0, 0.002])
    p = np.zeros((len(r), len(a), 3))
    for i in range(len(r)):
        slouch = 0.03 * np.sin(a * 2 + 0.6) * (r[i] / 0.2) ** 2 + 0.018 * np.sin(a * 3) * (r[i] / 0.2) ** 2
        p[i, :, 0], p[i, :, 2] = 1.08 * r[i] * np.cos(a), r[i] * np.sin(a)
        p[i, :, 1] = y[i] + slouch - (0.03 * np.exp(-(np.sin(a) / 0.35) ** 2) if 0 < i < 3 else 0) - (0.028 if i == 0 else 0) + 0.03
    s = face(sheet(p, "#191715"), (0, 1, 0))
    band = np.stack([1.08 * 0.107 * np.cos(a), 0 * a + 0.05, 0.107 * np.sin(a)], 1)
    return crusted(s + sweep(band, 0.007, "#3a3026", 5, 1.6, close=False), 0.05, 9, 79)


def crab():
    """The present owner of the hat."""
    def f(x, y, z):
        d = ball(x, y, z, (0, 0.05, 0), (0.075, 0.034, 0.06))
        for side in (-1, 1):
            d = blob(d, rod(x, y, z, (side * 0.055, 0.045, 0.045), (side * 0.095, 0.04, 0.085), 0.013), 0.008)
            d = blob(d, ball(x, y, z, (side * 0.075, 0.042, 0.115), (0.02, 0.018, 0.03)), 0.008)
            d = np.minimum(d, rod(x, y, z, (side * 0.022, 0.06, 0.055), (side * 0.026, 0.09, 0.066), 0.0055))
            for i in range(4):
                z0 = 0.03 - i * 0.026
                d = np.minimum(d, rod(x, y, z, (side * 0.06, 0.045, z0), (side * 0.115, 0.075, z0 * 1.6), 0.0065))
                d = np.minimum(d, rod(x, y, z, (side * 0.115, 0.075, z0 * 1.6), (side * 0.145, 0.004, z0 * 2.0), 0.006, 0.0045))
        return d + 0.002 * noise(x * 60, y * 60, z * 60)
    s = net(f, [-0.16, -0.01, -0.1], [0.16, 0.1, 0.16], 0.0062, "#8a4a34")
    return s.shade(lambda p, n: np.where(((p[:, 1] > 0.083) & (np.abs(p[:, 0]) < 0.04) & (p[:, 2] > 0.045))[:, None], 0.05, 1.0) * (0.7 + 0.5 * np.clip(n[:, 1:2], 0, 1)))


def shell():
    """A triton's shell, its mouth toward +z."""
    turns = np.linspace(0, 6.2 * 2 * np.pi, 150)
    g = np.exp(0.105 * (turns - turns[-1]))
    path = np.stack([0.42 * (1 - g) - 0.12, 0.085 * g * np.cos(turns), 0.085 * g * np.sin(turns)], 1)
    s = sweep(path, 0.088 * g + 0.001, "#a08a68", 12, 1.0)
    s.shade(lambda p, n: 0.7 + 0.55 * (np.sin(p[:, 0] * 160) * 0.5 + 0.5) * (np.sin(np.arctan2(p[:, 2], p[:, 1]) * 9 + p[:, 0] * 70) * 0.3 + 0.7))
    way = path[-1] - path[-2]
    way /= np.linalg.norm(way)
    one = np.cross(way, (1, 0, 0)); one /= np.linalg.norm(one)
    two = np.cross(way, one)
    ring = lambda r, out: np.array([path[-1] + way * out + r * (np.cos(a) * one + 1.25 * np.sin(a) * two) for a in np.linspace(0, 2 * np.pi, 19)])
    s = s + sweep(ring(0.084, 0.012), 0.013, "#c4a888", 6, close=False)
    mouth = np.stack([ring(r, out) for r, out in ((0.086, 0.012), (0.066, 0.004), (0.04, -0.002), (0.0, -0.004))])
    m = sheet(mouth, "#9a5a4c")
    if (m.n @ way).mean() < 0:
        m.n, m.f = -m.n, m.f[:, ::-1]
    s = s + m.shade(lambda p, n: 0.05 + 0.95 * np.clip((np.linalg.norm(p - path[-1], axis=1) - 0.035) / 0.05, 0, 1))
    return s.turn(("y", 25)).move(0, 0.13, 0)


def figurehead():
    """A ship's figurehead, half sunk, a woman looking up. Faces +z."""
    def f(x, y, z):
        head = ball(x, y, z, (0, 1.36, 0.05), (0.118, 0.155, 0.135))
        jaw_ = ball(x, y, z, (0, 1.285, 0.085), (0.082, 0.085, 0.09))
        face_ = blob(head, jaw_, 0.05)
        face_ = blob(face_, rod(x, y, z, (0, 1.385, 0.172), (0, 1.325, 0.2), 0.012, 0.02), 0.02) # Nose
        for side in (-1, 1):
            face_ = blob(face_, rod(x, y, z, (side * 0.02, 1.405, 0.165), (side * 0.075, 1.4, 0.14), 0.012), 0.02) # Brow
            face_ = np.maximum(face_, -(ball(x, y, z, (side * 0.044, 1.372, 0.182), (0.026, 0.015, 0.024))))
            face_ = np.minimum(face_, ball(x, y, z, (side * 0.044, 1.371, 0.152), (0.02, 0.016, 0.016)))
            face_ = blob(face_, ball(x, y, z, (side * 0.055, 1.318, 0.138), (0.034, 0.03, 0.026)), 0.03) # Cheek
        face_ = blob(face_, rod(x, y, z, (-0.026, 1.277, 0.166), (0.026, 1.277, 0.166), 0.0095), 0.012)
        face_ = np.maximum(face_, -rod(x, y, z, (-0.032, 1.2775, 0.182), (0.032, 1.2775, 0.182), 0.0055))
        face_ = blob(face_, ball(x, y, z, (0, 1.225, 0.142), (0.03, 0.022, 0.026)), 0.02) # Chin
        hair = blob(ball(x, y, z, (0, 1.43, -0.015), (0.142, 0.12, 0.15)), ball(x, y, z, (0, 1.28, -0.1), (0.13, 0.2, 0.09)), 0.06)
        hair = blob(hair, ball(x, y, z, (0, 1.05, -0.14), (0.15, 0.22, 0.08)), 0.08)
        hair = hair + 0.011 * np.sin(np.arctan2(x, z + 0.02) * 22 + y * 16 + 2 * np.sin(y * 9))
        hair = np.maximum(hair, -ball(x, y, z, (0, 1.32, 0.17), (0.105, 0.135, 0.13)))
        neck = rod(x, y, z, (0, 1.24, 0.02), (0, 1.06, 0.0), 0.058, 0.072)
        chest_ = ball(x, y, z, (0, 0.93, 0.02), (0.235, 0.2, 0.15))
        for side in (-1, 1):
            chest_ = blob(chest_, ball(x, y, z, (side * 0.085, 0.88, 0.12), (0.085, 0.085, 0.08)), 0.05)
            chest_ = blob(chest_, ball(x, y, z, (side * 0.215, 1.0, 0.0), (0.08, 0.08, 0.08)), 0.06)
        skirt = np.sqrt((x / 1.0) ** 2 + ((z + 0.02) / 0.85) ** 2) - (0.165 + 0.20 * np.clip((0.8 - y) / 0.9, 0, 1)) + 0.022 * np.sin(np.arctan2(x, z) * 13 + y * 5) * np.clip((0.85 - y) * 2, 0, 1)
        skirt = np.maximum(skirt, y - 0.86)
        body = blob(blob(chest_, neck, 0.05), skirt, 0.08)
        body = blob(body, rod(x, y, z, (0.27, 0.98, 0), (0.29, 0.74, 0.09), 0.055, 0.045), 0.03) # One arm across, one lost
        body = blob(body, rod(x, y, z, (0.29, 0.74, 0.09), (0.05, 0.83, 0.225), 0.044, 0.03), 0.02)
        body = blob(body, ball(x, y, z, (0.02, 0.85, 0.225), (0.05, 0.035, 0.03)), 0.02)
        return np.minimum(blob(face_, neck, 0.03), np.minimum(hair, body))
    s = net(f, [-0.42, -0.2, -0.4], [0.42, 1.62, 0.4], 0.0185, "#8c7656")
    x, y, z = s.p.T
    hair = (z < 0.03 + 0.5 * np.abs(x)) & (y > 0.9) | (y > 1.45)
    s.c[:, :3] = np.where(hair[:, None] & (rough(x * 6, y * 6, z * 6, 2) > -0.35)[:, None], linear("#5a3f26")[:3], s.c[:, :3])
    s.c[:, :3] = np.where(((y < 1.03) & (rough(x * 5, y * 5, z * 5, 4) > -0.1))[:, None], linear("#37556a")[:3], s.c[:, :3])
    s.shade(lambda p, n: 0.55 + 0.5 * np.clip(n[:, 1] * 0.5 + 0.6, 0, 1))
    return crusted(s, 0.12, 4, 81, "#6d7560").turn(("x", -24)).move(0, -0.08, 0)


def billethead():
    """A carved scroll from another ship's bow."""
    a = np.linspace(0, 3.4 * np.pi, 60)
    r = 0.04 + 0.3 * (a / a[-1]) ** 1.2
    s = sweep(np.stack([r * np.cos(a), 0.55 + r * np.sin(a), 0 * a], 1), 0.03 + 0.045 * a / a[-1], "#8c7a4c", 8, 1.5, up=(0, 0, 1))
    end = np.array([r[-1] * np.cos(a[-1]), 0.55 + r[-1] * np.sin(a[-1]), 0])
    s = s + sweep(curve([end, end + [0.1, -0.25, 0], end + [0.45, -0.6, 0]], 6), 0.09, "#6d5c40", 8, 1.5, up=(0, 0, 1))
    return crusted(s, 0.25, 4, 83)


def orb():
    """What the coral insects have heaved up: a rough globe 1.35 m in radius."""
    def f(x, y, z):
        r = np.sqrt(x * x + y * y + z * z) + 1e-6
        a, b, c = x / r * 1.35, y / r * 1.35, z / r * 1.35
        folds = np.abs(rough(a * 2.6, b * 2.6, c * 2.6, 91, 3))
        plate = np.clip(noise(a * 1.4, b * 3.2, c * 1.4, 95), 0, 1)
        return (r - 1.25 - 0.13 * (1 - np.clip(folds * 3.5, 0, 1)) - 0.12 * plate) * 0.8
    s = net(f, [-1.6] * 3, [1.6] * 3, 0.062, "#8d6f68")
    r = np.linalg.norm(s.p, axis=1)
    high = np.clip((r - 1.2) / 0.25, 0, 1)
    s.c[:, :3] = linear("#3a2c3a")[:3] * (1 - high[:, None]) + linear("#b08a78")[:3] * high[:, None]
    return s.alpha(high)


def loom():
    """The frame that stands under the orb, facing -z, and its warp going up."""
    parts = []
    for side in (-1, 1):
        parts.append(beam((side * 0.62, -0.1, 0), (side * 0.56, 1.35, 0.03), 0.12, 0.12, DARK_WOOD, 0.012))
        parts.append(beam((side * 0.62, -0.1, 0.8), (side * 0.56, 1.1, 0.75), 0.1, 0.1, DARK_WOOD, 0.012))
        parts.append(beam((side * 0.6, 0.32, 0), (side * 0.6, 0.3, 0.8), 0.08, 0.1, DARK_WOOD, 0.012, (0, 1, 0)))
    parts.append(sweep([[-0.7, 1.3, 0.03], [0.7, 1.3, 0.03]], 0.055, WOOD, 8))
    parts.append(sweep([[-0.7, 0.9, 0.75], [0.7, 0.9, 0.75]], 0.055, WOOD, 8))
    s = crusted(join(parts), 0.35, 3, 85)
    threads = []
    for i in range(34):
        x = -0.5 + i / 33.0
        y = 2.95 - 1.15
        threads.append(sweep([[x, 0.93, 0.7], [x, 1.32, 0.05]], 0.0035, "#b9b39a", 3))
        threads.append(sweep([[x, 1.34, 0.03], [x * 1.05, 1.9, 0.25 + 0.1 * np.cos(x * 3)]], [0.0035, 0.002], "#b9b39a", 3))
    return s + join(threads)


def treadle():
    """One pedal: turns at the far end, 0.75 m long toward -z."""
    return crusted(beam((0, 0, 0), (0, 0.0, -0.78), 0.17, 0.035, WOOD, 0.004), 0.2, 4, 87)


def post():
    """The stem of a boat, standing out of the sand, with a loop of rope to hold."""
    s = sweep(curve([[0, -0.1, 0.12], [0, 0.5, 0.03], [0, 1.02, -0.12]], 6), 0.07, WOOD, 8, 0.7, up=(1, 0, 0))
    for y in (0.72, 0.76, 0.8):
        a = np.linspace(0, 2 * np.pi, 13)
        s = s + sweep(np.stack([0.082 * np.cos(a), 0 * a + y, -0.035 + 0.075 * np.sin(a)], 1), 0.014, ROPE, 5, close=False)
    return crusted(s + sweep(curve([[0.05, 0.76, 0.03], [0.11, 0.6, 0.09], [0.0, 0.47, 0.13], [-0.1, 0.6, 0.09], [-0.05, 0.76, 0.03]], 6), 0.014, ROPE, 6), 0.18, 4, 89)


# Things that grow: alpha says how far each corner may sway. -----------------------------------

def kelp(seed):
    dice = np.random.default_rng(seed)
    parts, tall = [], 2.4
    path = np.stack([0.06 * np.sin(np.linspace(0, 5, 9)), np.linspace(0, tall, 9), 0.05 * np.cos(np.linspace(0, 4, 9))], 1)
    parts.append(sweep(path, np.linspace(0.012, 0.005, 9), "#3c4524", 4))
    for i in range(17):
        y = 0.18 + i * 0.13
        a, long, wide = dice.uniform(0, 6.28), dice.uniform(0.3, 0.6) * (1 - 0.35 * y / tall), 0.045
        out, side = np.array([np.cos(a), 0, np.sin(a)]), np.array([-np.sin(a), 0, np.cos(a)])
        rows = []
        for t, w in ((0, 0.15), (0.3, 1), (0.65, 0.9), (1, 0.05)):
            c = np.array([0, y, 0]) + out * long * t + np.array([0, 0.24 * t - 0.42 * t * t * dice.uniform(0.6, 1.2), 0])
            rows.append([c - side * wide * w, c + side * wide * w])
        parts.append(sheet(np.array(rows), ["#4a5228", "#3a4a26", "#5a5630"][i % 3]))
    s = join(parts)
    return s.alpha(lambda p: np.clip(p[:, 1] / tall, 0, 1) ** 1.4 + 0.12 * np.clip(np.hypot(p[:, 0], p[:, 2]) - 0.1, 0, 1))


def grass(seed):
    dice = np.random.default_rng(seed)
    parts = []
    for i in range(9):
        a, r, tall = dice.uniform(0, 6.28), dice.uniform(0, 0.12), dice.uniform(0.22, 0.6)
        side = np.array([np.cos(a), 0, np.sin(a)]) * 0.007
        b = np.array([r * np.cos(a * 3), 0, r * np.sin(a * 3)])
        lean = np.array([dice.uniform(-0.12, 0.12), 0, dice.uniform(-0.12, 0.12)])
        rows = [[b + lean * t * t + [0, tall * t, 0] - side * (1.1 - t), b + lean * t * t + [0, tall * t, 0] + side * (1.1 - t)] for t in (0, 0.5, 1)]
        parts.append(sheet(np.array(rows), "#39482f" if i % 2 else "#4a4f33"))
    return join(parts).alpha(lambda p: np.clip(p[:, 1] / 0.6, 0, 1) ** 1.5)


def sea_pen(seed):
    """A sea pen: a quill of soft lights, 0.55 m."""
    path = curve([[0, -0.03, 0], [0.01, 0.2, 0], [0.05, 0.42, 0], [0.11, 0.56, 0]], 4)
    parts = [sweep(path, np.linspace(0.016, 0.006, len(path)), "#6a4038", 5)]
    for i in range(12):
        t = 0.32 + 0.66 * i / 12
        at = path[int(t * (len(path) - 1))]
        long = 0.15 * np.sin(np.pi * (0.12 + 0.85 * (i + 1) / 13)) + 0.02
        for side in (-1, 1):
            rows = []
            for k, w in ((0, 0.014), (0.5, 0.017), (1, 0.003)):
                c = at + np.array([0.03 * k, 0.075 * k * k + 0.02 * k, side * long * k])
                rows.append([c - [w * 0.4, w, 0], c + [w * 0.4, w, 0]])
            parts.append(sheet(np.array(rows), "#a87a66"))
    return join(parts).alpha(lambda p: np.clip(p[:, 1] / 0.56, 0, 1))


def star(seed):
    def f(x, y, z):
        d = ball(x, y, z, (0, 0.012, 0), (0.035, 0.02, 0.035))
        for i in range(5):
            a = i * 1.2566 + 0.2 * np.sin(i * 7 + seed)
            d = blob(d, rod(x, y * 1.5, z, (0, 0.012, 0), (0.105 * np.cos(a), 0.004, 0.105 * np.sin(a)), 0.02, 0.007), 0.012)
        return d
    return net(f, [-0.13, -0.01, -0.13], [0.13, 0.05, 0.13], 0.011, "#8a4634").shade(lambda p, n: 0.7 + 0.5 * _pick(np.floor(p[:, 0] * 90) + np.floor(p[:, 2] * 90) * 31))


# The picture the shaders share: R clouds, G and B the slope of the sand's ripples, A a net of light. --

def grain():
    from PIL import Image
    from scipy.ndimage import gaussian_filter
    n = 512
    dice = np.random.default_rng(42)
    freq = np.hypot(*np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n))
    def clouds(power, low=1):
        field = np.fft.ifft2(np.fft.fft2(dice.normal(size=(n, n))) * np.where(freq < low, 0, 1 / np.maximum(freq, 1) ** power)).real
        return (field - field.mean()) / field.std()
    y, x = np.mgrid[0:n, 0:n] / n
    warp = clouds(2.4)
    phase = 2 * np.pi * 11 * (y + 0.12 * x * 0) + 2.3 * warp
    ripple = np.where(np.sin(phase) > 0, np.sin(phase), 0.55 * np.sin(phase)) * (0.75 + 0.25 * clouds(1.8))
    ripple = gaussian_filter(ripple, 1.4, mode="wrap")
    dy, dx = (np.roll(ripple, -1, 0) - np.roll(ripple, 1, 0)), (np.roll(ripple, -1, 1) - np.roll(ripple, 1, 1))
    points = dice.uniform(0, 1, (46, 2))
    d = np.sort(np.stack([np.hypot(np.abs((x + 0.03 * warp - a + 0.5) % 1 - 0.5), np.abs((y + 0.03 * clouds(2.6) - b + 0.5) % 1 - 0.5)) for a, b in points]), 0)
    web = np.exp(-((d[1] - d[0]) / 0.022)) * 0.9 + 0.25 * np.exp(-((d[1] - d[0]) / 0.07))
    out = np.stack([0.5 + 0.19 * clouds(1.35), 0.5 + dx * 1.5, 0.5 + dy * 1.5, gaussian_filter(web, 1, mode="wrap")], -1)
    Image.fromarray((out.clip(0, 1) * 255).astype("u1"), "RGBA").save(ROOT / "art/textures/moby_deep_grain.png")


LINE = [[-1.25, 0.36, 6.35], [-1.0, 0.45, 6.6], [-0.65, -1, 7.0], [0.4, -1, 7.2], [1.8, -1, 6.6], [3.4, -1, 7.4], [4.6, -1, 9.0], [3.6, -1, 10.6], [1.8, -1, 11.2], [1.9, -1, 12.4], [4.0, -1, 12.7], [6.0, -1, 13.0], [7.2, -1, 13.7],
        [7.7, 0.35, 14.3], [8.1, 1.25, 15.1]]

if __name__ == "__main__":
    grain()
    if "--grain" in sys.argv:
        sys.exit()
    made = {
        "sand": sand(),
        "cliffs": join([cliff((-20, 1.3), (8.1, 1.3), (0, 1), [(4.72, 7.28, 2.86), (19.28, 20.72, 2.32)], 0.26, 101), cliff((8, -5), (20, -5), (0, 1), [(6.72, 8.28, 2.46)], 0.24, 107), cliff((8, -5), (8, 1.4), (1, 0), [], 0.035, 109)]),
        "hull": hull(), "link": link(), "anchor": anchor(), "ribs": ribs(), "skull": thin(skull(), 0.42), "jaw": jaw(),
        "boat": boat(), "oar": oar(), "tub": tub(), "line": run_line(LINE), "iron": iron(), "bent_iron": bent_iron(),
        "table": table(), "chair": chair(), "lamp": lamp(), "flame": flame(), "street_lamp": street_lamp(), "lamp_glass": lamp_glass(),
        "bell_frame": bell_frame(), "bell": bell(), "clapper": clapper(), "chest": chest(), "chest_lid": chest_lid(), "hoard": hoard(),
        "crockery": crockery(), "bottle": bottle(), "board": board(), "hat": hat(), "crab": thin(crab(), 0.3), "shell": shell(),
        "figurehead": thin(figurehead(), 0.34), "billethead": billethead(), "orb": thin(orb(), 0.55), "loom": loom(), "treadle": treadle(), "post": post(),
        "rocks": thin(rocks(), 0.4), "rock_3": boulder(3, (0.42, 0.62, 0.45)),
        "kelp_1": kelp(1), "kelp_2": kelp(2), "grass": grass(1), "sea_pen": sea_pen(1), "star": thin(star(1), 0.4),
    }
    target = ROOT / "game/props/moby/deep_models.glb"
    save(target, made)
    for name, s in made.items():
        print(f"{name:12} {len(s.f):6} triangles, from {s.p.min(0).round(2)} to {s.p.max(0).round(2)}")
    print(sum(len(s.f) for s in made.values()), "triangles,", target.stat().st_size // 1024, "KB")
