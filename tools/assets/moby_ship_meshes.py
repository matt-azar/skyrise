#!/usr/bin/env python3
"""Builds the Pequod: hull, deck, bulwarks, masts, rigging, sails and whaleboats.

  tools/assets/moby_ship_meshes.py [hull rig sails boat fittings ...]

Writes art/models/moby_ship/*.glb. Needs numpy. +x is forward, +z is starboard, y = 0 is the deck, and
x = 0, z = 0 is x 0, z 9.4 on the floor's plan. The plan is in docs/moby_dick.md.
"""
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from moby_mesh import Mesh, smooth, tint_of, turn, write

MASTS = {"mizzen": -11.2, "main": 0.6, "fore": 7.6}
SEA = -1.2
STERN, SQUARE, TURN, BOW = -17.15, -14.0, 8.0, 14.5 # Transom, where the sides are straight, the stem
HALF = 3.88
RAIL = 1.05
GANGWAY = (-9.0, -7.4) # On the port side, -z
TAR, WALE, SPAR, BLEACHED, OLD = "2c2925", "201d1b", "8f7c62", "a3957f", "6d5c48"
HEMP, TARRED, BONE, IRON, BRASS = "93805c", "3a3024", "cfc3a4", "2b2c2e", "8c7038"
ICE = "e9eef4"
rng = np.random.default_rng(1851)


# The hull's shape

def half(x):
    """From the middle of the deck to the inside of the bulwark."""
    x = np.asarray(x, float)
    aft = 2.94 + (HALF - 2.94) * np.sin(np.clip((x - STERN) / (SQUARE - STERN), 0, 1) * math.pi / 2)
    t = np.clip((x - TURN) / (BOW - TURN), 0, 1)
    return np.where(x < SQUARE, aft, HALF * np.sqrt(np.clip(1 - t ** 2.4, 0, 1)))


def sheer(x):
    """How much higher than amidships the rail is."""
    x = np.asarray(x, float)
    return 0.20 * np.clip((-x - 5) / 12, 0, 1) ** 2 + 0.42 * np.clip((x - 2) / 12.5, 0, 1) ** 2


def stations(fine=1):
    aft = np.linspace(STERN, SQUARE, 6 * fine + 1)
    mid = np.linspace(SQUARE, TURN, 22 * fine + 1)
    u = np.linspace(0, 1, 18 * fine + 1)
    x = np.unique(np.concatenate([aft, mid, GANGWAY, TURN + (BOW - TURN) * (1 - (1 - u) ** 2.2)]).round(4))
    return x


def side(x, side_, out, y):
    """A point `out` from the inside of the bulwark, on the port (-1) or starboard (1) side. Below the
    deck the hull draws in toward stem and sternpost."""
    x = np.asarray(x, float)
    e = 1e-3
    a, b = np.clip(x - e, STERN, BOW), np.clip(x + e, STERN, BOW)
    dx, dz = b - a, half(b) - half(a)
    dx = np.where(x > BOW - 0.004, 0.0, dx)
    dz = np.where(x > BOW - 0.004, -1.0, dz)
    n = np.hypot(dx, dz)
    px, pz = x - dz / n * out, half(x) + dx / n * out
    down = np.clip(-(y + 0.1) / 1.4, 0, 1)
    fore = np.clip((x - 9) / (BOW - 9), 0, 1) ** 1.5
    aft = np.clip((SQUARE + 1 - x) / (SQUARE + 1 - STERN), 0, 1) ** 1.3
    px = px - fore * 0.85 * down ** 1.2 + aft * 2.1 * down ** 1.1
    px = px - np.clip((SQUARE - x) / (SQUARE - STERN), 0, 1) * 0.26 * np.clip(y + 0.2, 0, 2) # The transom rakes.
    pz = pz * (1 - 0.30 * aft * down) * (1 - 0.18 * fore * down)
    return np.stack([px, np.broadcast_to(y, px.shape), pz * side_], -1)


def tilt(y):
    """The hull's fullness: widest at the wales, tumbling home above."""
    return np.interp(y, [-1.6, -1.2, -0.6, -0.3, 0.1, 0.6, 1.05, 1.5], [0.12, 0.23, 0.30, 0.28, 0.2, 0.15, 0.12, 0.11])


def weather(points, base, seed=0):
    """Tints for the hull's planks: weed and salt by the water, streaks, bleached toward the rail."""
    p = np.asarray(points)
    y = p[..., 1]
    n = np.sin(p[..., 0] * 3.1 + seed) * np.sin(p[..., 0] * 1.3 + p[..., 2]) * 0.5 + rng.uniform(-0.5, 0.5, y.shape) * 0.5
    c = np.tile(tint_of(base), (*y.shape, 1)) * (1 + n * 0.22)[..., None]
    salt = np.clip(1 - np.abs(y + 0.85) / 0.22, 0, 1) * np.clip(0.55 + n, 0, 1)
    weed = np.clip((-1.0 - y) / 0.12, 0, 1)
    high = np.clip((y - 0.2) / 1.0, 0, 1)
    c = c * (1 + high * 0.55)[..., None]
    c = c + (tint_of("8d8f8c") - c) * (salt * 0.4)[..., None]
    c = c + (tint_of("2b3524") - c) * (weed * 0.8)[..., None]
    return np.clip(c, 0, 1)


def hull():
    m = Mesh()
    xs = stations()
    low = [-1.6, -1.2, -1.0, -0.8, -0.55, -0.3, -0.05]
    high = [0.02, 0.35, 0.7, 1.05]

    def rows(x, s, ys, extra=0.0):
        out = []
        for y in ys:
            lift = sheer(x) * np.clip((y + 1.0) / 2.05, 0, 1) if y > -1.0 else 0 * x
            q = side(x, s, tilt(y) + extra, y)
            q[:, 1] += lift
            out.append(q)
        return np.array(out)

    def plank_uv(p, s):
        girth = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=2)[:, len(xs) // 3 if p.shape[1] == len(xs) else 0])])
        return np.dstack([p[..., 0], np.repeat(girth[:, None], p.shape[1], 1) * s])

    for s in (-1, 1):
        p = rows(xs, s, low + high[:1])
        m.grid(p, weather(p, TAR), "planks", plank_uv(p, s), flip=s > 0)
        parts = [xs] if s > 0 else [xs[xs <= GANGWAY[0] + 1e-6], xs[xs >= GANGWAY[1] - 1e-6]]
        for x in parts:
            p = rows(x, s, high)
            m.grid(p, weather(p, TAR), "planks", plank_uv(p, s), flip=s > 0)
            # Inside of the bulwark
            q = np.array([side(x, s, -0.0 - 0.0 * y, y) for y in (0.0, 0.4, 0.8, 1.05)])
            for i, y in enumerate((0.0, 0.4, 0.8, 1.05)):
                q[i][:, 1] += sheer(x) * y / 1.05
            c = np.tile(tint_of("7e7564"), (*q.shape[:2], 1)) * (0.82 + 0.25 * rng.random(q.shape[:2]))[..., None]
            m.grid(q, c, "planks", np.dstack([q[..., 0] + 1.7, q[..., 1]]), flip=s < 0)
            band(m, x, s, [(-0.09, RAIL), (0.24, RAIL), (0.24, RAIL + 0.07), (-0.09, RAIL + 0.07)], 1.0, OLD, steps=0.45)
            band(m, x, s, [(0.18, 0.02), (0.235, 0.02), (0.235, 0.13), (0.17, 0.13)], 0.55, WALE) # Sheer strake
            band(m, x, s, [(0.0, 0.0), (-0.17, 0.0), (-0.17, 0.035), (-0.06, 0.11), (0.0, 0.11)], 0.0, "5f5445") # Waterway
        for a, b in ((-0.84, -0.63), (-0.62, -0.42), (-0.41, -0.24)): # The wales
            band(m, xs, s, [(tilt(a) - 0.02, a), (tilt(a) + 0.045, a), (tilt(b) + 0.045, b), (tilt(b) - 0.02, b)], 0.25, WALE)
        # Timber heads, each third one inlaid with ivory
        n = 0
        for x in np.arange(STERN + 0.55, BOW - 0.3, 0.92):
            if s < 0 and GANGWAY[0] - 0.2 < x < GANGWAY[1] + 0.2:
                continue
            at = side(np.array([x]), s, -0.055, 0.0)[0]
            h = RAIL + float(sheer(x))
            yaw = facing(x, s)
            m.box((0.13, h, 0.12), (at[0], h / 2, at[2]), "71624e", basis=yaw)
            n += 1
            if n % 3 == 0:
                f = side(np.array([x]), s, -0.118, 0.0)[0]
                m.box((0.055, 0.055, 0.008), (f[0], h * 0.62, f[2]), BONE, "plain", yaw @ turn(0, 0, 45))
        # Teeth of the sperm whale for pins, all along the rail, "like one continuous jaw"
        for x in teeth(s):
            at = side(np.array([x]), s, 0.075, 0.0)[0]
            y = RAIL + float(sheer(x)) + 0.06
            out = facing(x, s)[:, 2] * -s
            k = rng.uniform(0.85, 1.15)
            m.tooth((at[0], y, at[2]), 0.165 * k, 0.03 * k, (-out[0] * s * 0.035, 0.035 * s))
        snow_on_rail(m, xs, s)
        channels(m, s)
    # Gangway posts
    for x in GANGWAY:
        at = side(np.array([x]), -1, 0.07, 0.0)[0]
        m.box((0.16, RAIL + 0.16, 0.38), (at[0] + (-0.08 if x == GANGWAY[0] else 0.08), (RAIL + 0.16) / 2, at[2]), "5f5140")
        m.ball(0.085, (at[0] + (-0.08 if x == GANGWAY[0] else 0.08), RAIL + 0.23, at[2]), BONE)
    transom(m, rows)
    stem(m)
    return m


def facing(x, s):
    """A turn that puts +z on the inside-to-outside line of the side at x."""
    a, b = side(np.array([x]), s, 0.0, 0.0)[0], side(np.array([x]), s, 0.1, 0.0)[0]
    return turn(0, math.degrees(math.atan2(b[0] - a[0], b[2] - a[2])))


def teeth(s):
    x = STERN + 0.2
    out = []
    while x < BOW - 0.05:
        if not (s < 0 and GANGWAY[0] - 0.24 < x < GANGWAY[1] + 0.24):
            out.append(x)
        # Even steps along the rail, which bends at the bow.
        slope = abs(float(half(x + 0.01) - half(x))) / 0.01
        x += 0.235 / math.hypot(1, min(slope, 8))
    return out


def band(m, xs, s, section, lift, color, material="grain", steps=None):
    """A strip with a square section [out, y] that follows the side. lift is how much of the sheer it takes."""
    if steps:
        xs = np.unique(np.concatenate([xs, np.arange(xs[0], xs[-1], steps)]).round(4))
    rows = []
    for out, y in section:
        q = side(xs, s, out, y)
        q[:, 1] += sheer(xs) * (lift if lift != 1.0 else 1.0)
        rows.append(q)
    rows = np.array(rows)
    for i in range(len(section)):
        a, b = rows[i], rows[(i + 1) % len(section)]
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(a, axis=0), axis=1))])
        wide = np.linalg.norm(np.subtract(section[i], section[(i + 1) % len(section)]))
        uv = np.dstack(np.meshgrid(far, [i * 0.21, i * 0.21 + wide * 2], indexing="ij"))
        m.grid(np.stack([a, b], 1), color, material, uv, flip=s > 0)
    for end in (0, -1): # Close the ends.
        ring = rows[:, end]
        t = [[0, k, k + 1] for k in range(1, len(section) - 1)]
        want = np.array([-1.0 if end == 0 else 1.0, 0, 0])
        if np.cross(ring[1] - ring[0], ring[2] - ring[0]) @ want < 0:
            t = [q[::-1] for q in t]
        m.add(material, ring, t, ring[:, [1, 2]] * 2, color)


def snow_on_rail(m, xs, s):
    """Snow lying along the outer half of the rail in broken lengths."""
    x = STERN + 0.1
    while x < BOW - 0.5:
        long = rng.uniform(0.5, 2.6)
        a, b = x, min(x + long, BOW - 0.35)
        x = b + rng.uniform(0.1, 1.1)
        if s < 0 and b > GANGWAY[0] - 0.3 and a < GANGWAY[1] + 0.3:
            continue
        q = np.arange(a, b, 0.09)
        if len(q) < 4:
            continue
        ends = np.clip(np.minimum(q - a, q[-1] - q) / 0.18, 0, 1) ** 0.5
        tall = (0.025 + 0.02 * np.sin(q * 5.1) + rng.uniform(0, 0.012, len(q))) * ends + 0.002
        rows = []
        for out, up in ((0.10, 0.0), (0.118, 0.8), (0.165, 1.15), (0.215, 0.8), (0.25, -0.25)):
            p = side(q, s, 0.17 + (out - 0.17) * (0.35 + 0.65 * ends), RAIL + 0.068)
            p[:, 1] += sheer(q) + tall * up
            rows.append(p)
        rows = np.array(rows)
        m.grid(rows, ICE, "snow", np.dstack([rows[..., 0], rows[..., 1] + rows[..., 2]]), flip=s > 0)


def channels(m, s):
    """Shelves outside the hull that spread the shrouds, with their chains."""
    for at in MASTS.values():
        a, b = at - 2.0, at + 0.1
        xs = np.array([a, (a + b) / 2, b])
        band(m, xs, s, [(0.15, 0.50), (0.44, 0.50), (0.44, 0.57), (0.15, 0.57)], 0.6, WALE)
        for x in shroud_feet(at):
            top, low = side(np.array([x]), s, 0.40, 0.55)[0], side(np.array([x]), s, 0.345, -0.3)[0]
            m.bar(low, top, 0.035, 0.018, IRON, "plain")
            m.ball(0.035, low, IRON, sides=6)


def transom(m, rows):
    """Her stern, flat across and raked, with an arched taffrail."""
    ys = [-1.6, -1.2, -1.0, -0.8, -0.55, -0.3, -0.05, 0.02, 0.35, 0.7, 1.05]
    x = np.array([STERN])
    edge = np.concatenate([rows(x, 1, ys[:8]), rows(x, 1, ys[8:])])[:, 0]
    across = np.linspace(-1, 1, 15)

    def bulge(q):
        return 0.16 * (1 - q ** 2)

    p = np.array([[(e[0] - bulge(q), e[1], e[2] * q) for q in across] for e in edge])
    m.grid(p, weather(p, TAR, 2), "planks", np.dstack([p[..., 2], p[..., 1]]), flip=False)
    # Taffrail: a carved board that rises to the middle
    top = edge[-1]
    board = np.array([[(top[0] - bulge(q) - 0.02, top[1] + h * (0.10 + 0.26 * (1 - q ** 2) ** 1.5), top[2] * q) for q in across] for h in (0, 1)])
    for off, flip in ((0.0, False), (0.12, True)):
        m.grid(board + (off, 0, 0), "3a332b", uv=np.dstack([board[..., 2], board[..., 1] * 2]), flip=flip)
    cap = np.array([board[1] + (-0.03, 0, 0), board[1] + (0.15, 0, 0)])
    m.grid(np.array([cap[0], cap[0] + (0, 0.05, 0), cap[1] + (0, 0.05, 0), cap[1]]), OLD, uv=np.dstack([np.tile(cap[0][:, 2], (4, 1)), np.tile([[0], [0.1], [0.5], [0.6]], (1, 15))]))
    inside = np.array([[(STERN + 0.10 - 0.26 * y, y, e * float(half(STERN)) * q) for q in across] for y, e in ((0.0, 1.0), (0.6, 1.0), (1.25, 1.0))])
    m.grid(inside, "7e7564", "planks", np.dstack([inside[..., 2], inside[..., 1]]), flip=True)
    # Moldings around the name, and a carved whale over it
    for y in (0.16, 0.86):
        e = side(x, 1, tilt(y), y)[0]
        m.tube([(e[0] - bulge(q) - 0.01, y + 0.2, e[2] * q * 0.99) for q in across], 0.028, "6d5a3c", sides=6)
    e = float(edge[-1][0]) - bulge(0) - 0.05
    whale(m, (e, 1.30, 0), 1.25)
    # Rudder, and its head coming up through the counter
    m.bar((-15.85, -1.6, 0), (-16.75, 0.25, 0), 0.16, 0.55, "26231f", up=(1, 0, 0))
    m.lathe([(0, 0), (0.17, 0), (0.17, 0.62), (0.13, 0.66), (0, 0.66)], (-16.45, 0, 0), "5b4c3a", sides=12)
    for y in (0.16, 0.44):
        m.lathe([(0.176, 0), (0.182, 0.01), (0.182, 0.05), (0.176, 0.06)], (-16.45, y, 0), IRON, "plain", 12)


def whale(m, at, long):
    """A flat carving of a sperm whale in bone, on the taffrail, facing aft."""
    outline = [(-0.5, 0.02), (-0.49, 0.12), (-0.40, 0.155), (-0.2, 0.15), (0.0, 0.135), (0.12, 0.13), (0.16, 0.15), (0.2, 0.12), (0.32, 0.075), (0.42, 0.06), (0.47, 0.12), (0.53, 0.15),
               (0.50, 0.07), (0.53, -0.01), (0.46, 0.015), (0.40, 0.03), (0.25, 0.015), (0.05, -0.005), (-0.15, -0.02), (-0.22, -0.055), (-0.26, -0.015), (-0.34, -0.005), (-0.36, -0.03), (-0.47, -0.025), (-0.48, 0.0)]
    p = np.array(outline) * long
    mid = np.array([(x, np.interp(x, [-0.5 * long, 0.4 * long, 0.53 * long], [0.07 * long, 0.045 * long, 0.07 * long])) for x in p[:, 0]])
    rows = np.array([[(at[0] + d, at[1] + q[1], at[2] + q[0]) for q in mid + (p - mid) * k] for k, d in ((1.0, 0.03), (1.0, -0.005), (0.72, -0.028), (0.0, -0.034))])
    m.grid(rows, BONE, "plain", closed=True, flip=True)
    m.ball(0.012, (at[0] - 0.03, at[1] + 0.045 * long, at[2] - 0.27 * long), "2a2520", sides=6)


def stem(m):
    """Cutwater, billethead, trail boards, bowsprit and catheads."""
    x = float(side(np.array([BOW]), 1, tilt(0.0), 0.0)[0][0])
    # Stem post and the knee that carries the scroll
    m.tube(smooth([(x - 1.0, -1.6, 0), (x - 0.62, -1.1, 0), (x - 0.18, -0.5, 0), (x + 0.02, 0.2, 0), (x + 0.02, 1.35, 0)], 5), 0.15, "241f1b", sides=8)
    knee = smooth([(x - 0.35, -0.75, 0), (x + 0.15, -0.35, 0), (x + 0.62, 0.35, 0), (x + 1.05, 0.95, 0), (x + 1.42, 1.22, 0)], 4)
    m.tube(knee, np.linspace(0.17, 0.09, len(knee)), "2b2520", sides=8)
    m.tube(smooth([(x + 0.0, 0.55, 0), (x + 0.6, 0.72, 0), (x + 1.2, 1.12, 0)], 4), 0.07, "2b2520", sides=6)
    # The billethead: a scroll like a breaking wave, in ivory
    q = np.linspace(0, 2 * math.pi * 1.75, 40)
    r = 0.25 * np.exp(-q * 0.17)
    c = np.array([x + 1.52, 1.42])
    scroll = np.stack([c[0] + r * np.sin(q + 0.6) - 0.0, c[1] - r * np.cos(q + 0.6), 0 * q], 1)
    m.tube(scroll, np.linspace(0.075, 0.03, 40), BONE, "plain", 8, flat=1.7)
    m.ball((0.05, 0.05, 0.1), (c[0], c[1], 0), BONE)
    for s in (-1, 1): # Trail boards with a running vine of bone
        a = side(np.array([BOW - 0.55]), s, 0.30, 0.55)[0]
        path = smooth([a + (0, 0.25, 0), (x + 0.55, 0.88, s * 0.42), (x + 1.25, 1.18, s * 0.09)], 6)
        low = smooth([a + (0, -0.12, 0), (x + 0.5, 0.52, s * 0.36), (x + 1.15, 1.02, s * 0.09)], 6)
        m.grid(np.array([low, path]), "332b23", flip=s < 0)
        m.grid(np.array([low, path]), "332b23", flip=s > 0)
        for line in (low, path):
            m.tube(line, 0.022, "6d5a3c", sides=6)
        n = len(path)
        vine = (low + path) / 2 + (path - low) * (np.sin(np.arange(n) * 1.5) * 0.28)[:, None] + (0, 0, s * 0.02)
        m.tube(smooth(vine, 3), 0.012, BONE, "plain", 5)
        for i in range(1, n - 1, 1):
            m.ball((0.03, 0.02, 0.012), (low[i] + path[i]) / 2 - (path[i] - low[i]) * math.sin(i * 1.5) * 0.18 + (0, 0, s * 0.02), BONE, sides=6)
        # Catheads, with a carved face of ivory, and an anchor stowed on the port one
        c = side(np.array([11.6]), s, -0.6, 0)[0]
        o = side(np.array([12.1]), s, 1.0, 0)[0]
        y = RAIL + float(sheer(11.8)) + 0.2
        m.bar((c[0], y - 0.1, c[2]), (o[0], y + 0.16, o[2]), 0.24, 0.24, "4a3d2f")
        d = (o - c) / np.linalg.norm(o - c)
        m.box((0.16, 0.16, 0.02), o + d * 0.01 + (0, y + 0.16, 0), BONE, "plain", facing(12.0, s) @ turn(0, 0, 45))
        anchor(m, s)
    # Bowsprit and jib-boom, stopping short of the glass
    stick(m, (10.9, 0.62, 0), (16.6, 2.42, 0), 0.24, 0.17)
    stick(m, (14.6, 2.02, 0), (19.45, 3.62, 0), 0.10, 0.055)
    cap = np.array([16.5, 2.55, 0])
    m.box((0.12, 0.62, 0.34), cap, "3a3028", basis=turn(0, 0, 17.5))
    m.bar((16.55, 2.35, 0), (16.7, 1.15, 0), 0.10, 0.07, "4a3d2f") # Dolphin striker
    for a, b in (((16.7, 1.15, 0), (19.3, 3.5, 0)), ((16.7, 1.15, 0), (x + 0.35, -0.1, 0)), ((x + 0.3, 0.1, 0), (16.5, 2.2, 0))):
        m.rope(a, b, 0.022, TARRED)
    m.box((0.5, 0.75, 0.85), (10.95, 0.375, 0), "5b4c3a") # Heel bitts


def anchor(m, s):
    """Hung from its cathead and fished to the rail."""
    base = side(np.array([10.9]), s, 0.62, 0)[0]
    top = side(np.array([12.05]), s, 0.95, 0)[0]
    a, b = np.array([top[0], 0.95, top[2]]), np.array([base[0] - 0.6, 0.15, base[2] - s * 0.08])
    m.bar(a, b, 0.09, 0.11, IRON, "plain")
    d = (b - a) / np.linalg.norm(b - a)
    out = np.cross(d, (0, 1, 0))
    out /= np.linalg.norm(out)
    up = np.cross(out, d)
    arms = [b + up * h + d * g for h, g in ((-0.55, -0.42), (-0.42, -0.16), (0, 0.02), (0.42, -0.16), (0.55, -0.42))]
    m.tube(smooth(arms, 3), 0.055, IRON, "plain", 6)
    for h in (-1, 1):
        m.box((0.2, 0.02, 0.2), b + up * h * 0.47 - d * 0.26, IRON, "plain", np.stack([out, up, d], 1) @ turn(h * 35, 45, 0))
    m.bar(a + out * 0.75 + d * 0.15, a - out * 0.75 + d * 0.15, 0.12, 0.12, "4a3d2f", taper=1)
    m.tube([a - d * 0.1 + (0.09 * math.cos(q), 0.09 * math.sin(q), 0) for q in np.linspace(0, 2 * math.pi, 11)], 0.016, IRON, "plain", 5, caps=False)


def stick(m, a, b, ra, rb, color=SPAR, sides=12, n=8):
    a, b = np.asarray(a, float), np.asarray(b, float)
    t = np.linspace(0, 1, n)
    base = tint_of(color)
    tints = [np.clip(base * k, 0, 1) for k in 1 + rng.uniform(-0.1, 0.1, n)]
    m.tube(a + (b - a) * t[:, None], ra + (rb - ra) * t, tints, sides=sides)


# The deck

def deck():
    """Covers the whole outline, a little above the shell's plain rooms, with a hole for the companion."""
    m = Mesh()
    xs = np.unique(np.concatenate([np.arange(-16.9, 14.2, 0.42), [STERN + 0.05, 14.2, 14.42, -5.8, -1.0, *MASTS.values()]]).round(4))
    zs = np.linspace(-1, 1, 21)

    def strip(x, za, zb, n):
        t = np.linspace(0, 1, n)
        p = np.array([[(q, 0.008, a + (b - a) * k) for k in t] for q, a, b in zip(x, za, zb)])
        edge = half(p[..., 0]) - np.abs(p[..., 2])
        wob = np.sin(p[..., 0] * 2.3) * 0.12 + np.sin(p[..., 0] * 5.9 + p[..., 2] * 3) * 0.08 + rng.uniform(-0.05, 0.05, edge.shape)
        snow = np.clip(1.15 - (edge + wob) / 0.42, 0, 1) * 0.8
        soot = np.exp(-(((p[..., 0] - 4.4) / 1.9) ** 2 + (p[..., 2] / 1.7) ** 2) ** 1.5) * 0.45
        walk = np.exp(-((np.abs(p[..., 2]) - 2.6) / 0.7) ** 2) * 0.10
        c = np.tile(tint_of("a99c86"), (*edge.shape, 1)) * (0.88 + walk - soot + rng.uniform(-0.05, 0.05, edge.shape))[..., None]
        c += (tint_of("eef2f8") * 1.0 - c) * snow[..., None]
        m.grid(p, np.clip(c, 0, 1), "planks", np.dstack([p[..., 0], p[..., 2]]), flip=True)

    h = half(xs) - 0.02
    h[xs < STERN + 0.06] = half(STERN) - 0.02
    aft, mid, fore = xs <= -5.8, (xs >= -5.8) & (xs <= -1.0), xs >= -1.0
    for keep in (aft, fore):
        strip(xs[keep], -h[keep], h[keep], 23)
    strip(xs[mid], -h[mid], np.full(mid.sum(), -0.5), 11)
    strip(xs[mid], np.full(mid.sum(), 0.5), h[mid], 11)
    # Coaming around the companion
    for z in (-0.56, 0.56):
        m.box((5.0, 0.14, 0.1), (-3.4, 0.07, z), "5b4c3a")
    for x in (-5.86, -0.94):
        if x < -5: # People step off the ladder at the high end.
            continue
        m.box((0.1, 0.14, 1.2), (x, 0.07, 0), "5b4c3a")
    return m


# Masts, rigging and yards

def shroud_feet(at):
    return np.linspace(at - 0.2, at - 1.6, 5)


def rail_point(x, s, out=0.30, up=0.1):
    p = side(np.array([x]), s, out, 0.0)[0]
    return np.array([p[0], RAIL + float(sheer(x)) * 1.0 + up, p[2]])


def mast(name):
    at = MASTS[name]
    m = Mesh()
    r = {"main": 0.25, "fore": 0.24, "mizzen": 0.20}[name]
    mist = tint_of("60718a")
    base = tint_of(SPAR)

    def pole(x, a, b, ra, rb, n):
        ys = np.linspace(a, b, n)
        tints = [np.clip(base * k * (1 - f) + mist * f, 0, 1) for k, f in zip(1 + rng.uniform(-0.1, 0.1, n), np.clip((ys - 7.9) / 1.2, 0, 1) * 0.85)]
        m.tube([(x, y, 0) for y in ys], ra + (rb - ra) * np.linspace(0, 1, n), tints, sides=16)

    pole(at, 0.0, 5.55, r, r * 0.8, 12)
    pole(at + 0.33, 4.25, 9.19, r * 0.55, r * 0.34, 12)
    # Coat, bands, woldings and wedges
    m.lathe([(r + 0.13, 0), (r + 0.13, 0.05), (r + 0.09, 0.11), (r + 0.01, 0.13)], (at, 0.008, 0), "4a3d2f", sides=16)
    for y in (0.55, 1.75, 2.35, 3.0, 3.6):
        for k in range(6):
            q = np.linspace(0, 2 * math.pi, 15)
            m.tube(np.stack([at + (r + 0.012) * np.cos(q), np.full(15, y + k * 0.024), (r + 0.012) * np.sin(q)], 1), 0.013, HEMP, "rope", 4, caps=False)
    # Fid, cheeks, trestletrees and the round top
    for s in (-1, 1):
        m.box((0.7, 0.3, 0.09), (at + 0.12, 4.3, s * (r + 0.02)), "5b4c3a")
        m.box((1.5, 0.12, 0.1), (at + 0.05, 4.45, s * (r + 0.02)), "5b4c3a")
    for x in (-0.55, 0.6):
        m.box((0.1, 0.1, 1.7), (at + x, 4.5, 0), "5b4c3a")
    top(m, at)
    m.box((0.62, 0.16, 0.36), (at + 0.16, 5.5, 0), "4a3d2f", taper=0.9) # Cap
    # Crosstrees, and at the main two hoops to stand the watch in
    y = 6.9
    for s in (-1, 1):
        m.box((0.8, 0.07, 0.06), (at + 0.33, y - 0.07, s * 0.14), "5b4c3a")
    for x in (-0.28, 0.0, 0.28):
        m.box((0.075, 0.05, 1.1), (at + 0.33 + x, y - 0.012, 0), "5b4c3a")
    if name == "main":
        for z in (-0.37, 0.37):
            q = np.linspace(0, 2 * math.pi, 25)
            hoop = np.stack([at + 0.33 + 0.27 * np.cos(q), np.full(25, y + 1.18), z + 0.25 * np.sin(q)], 1)
            m.tube(hoop, 0.014, IRON, "plain", 6, caps=False)
            for a in (0.6, 2.54, 3.74, 5.68):
                p = (at + 0.33 + 0.27 * math.cos(a), y + 1.18, z + 0.25 * math.sin(a))
                m.tube([p, (p[0], y, p[2])], 0.009, IRON, "plain", 5, caps=False)
    # Fife rail around the foot, with teeth for pins
    if name != "mizzen":
        x0 = at - 0.62
        for s in (-1, 1):
            m.box((0.1, 0.86, 0.1), (x0, 0.43, s * 0.62), "5b4c3a", taper=0.85)
        m.box((0.1, 0.07, 1.6), (x0, 0.84, 0), OLD)
        for z in np.linspace(-0.68, 0.68, 7):
            m.tooth((x0, 0.86, z), 0.16, 0.03, (-0.02, 0))
            m.tooth((x0, 0.82, z), -0.12, 0.022, (0, 0))
            coil(m, (x0 - 0.055, 0.72, z), 0.09, 0.32)
    return m


def coil(m, at, wide, long, color=HEMP, face=(1, 0, 0)):
    """A line's slack, coiled and hung on its pin."""
    face = np.asarray(face, float)
    across = np.cross(face, (0, 1, 0))
    for k in range(3):
        q = np.linspace(0, 2 * math.pi, 13)
        w, l = wide * rng.uniform(0.75, 1.1) * 0.5, long * rng.uniform(0.85, 1.1) * 0.5
        p = np.outer(np.sin(q) * w * (1 + 0.35 * np.cos(q + math.pi)), across) + np.outer(np.cos(q) * l - l * 0.75, (0, 1, 0)) + np.outer(0.012 * (k - 1) + 0.004 * np.sin(q * 3), face)
        m.tube(p + np.asarray(at, float), 0.009, color, "rope", 4, caps=False)


def top(m, at):
    """The round platform at 4.6 m: planks on a rim, and a low rail but for the ways on and off."""
    y, r = 4.6, 1.0
    n = 32
    q = np.linspace(0, 2 * math.pi, n + 1)[:-1]
    for i in range(10): # Planks across, cut to the circle
        z0, z1 = -r + 2 * r * i / 10, -r + 2 * r * (i + 1) / 10 - 0.012
        a, b = math.sqrt(max(0, r * r - z0 * z0)), math.sqrt(max(0, r * r - z1 * z1))
        for h, flip in ((y, True), (y - 0.055, False)):
            p = np.array([[(at - a, h, z0), (at - b, h, z1)], [(at + a, h, z0), (at + b, h, z1)]])
            m.grid(p, np.tile(tint_of("9a8b74") * rng.uniform(0.85, 1.1), (2, 2, 1)), uv=np.dstack([p[..., 0], p[..., 2] * 2 + i * 0.3]), flip=flip)
    rim = np.array([[(at + (r + d) * math.cos(k), h, (r + d) * math.sin(k)) for d, h in ((-0.07, y + 0.03), (0.02, y + 0.03), (0.02, y - 0.10), (-0.07, y - 0.10))] for k in q])
    rim = np.concatenate([rim, rim[:1]])
    for i in range(4):
        m.grid(np.stack([rim[:, i], rim[:, (i + 1) % 4]], 1), "4a3d2f", flip=False)
    # Rail: from the shrouds round the after side only, and forward
    for a0, a1 in ((130, 230), (-40, 40)):
        q = np.radians(np.linspace(a0, a1, 11))
        ring = np.stack([at + 0.95 * np.cos(q), np.full(11, y + 0.82), 0.95 * np.sin(q)], 1)
        m.tube(ring, 0.022, HEMP, "rope", 6)
        for k in (0, 3, 7, 10):
            m.tube([ring[k] - (0, 0.8, 0), ring[k] + (0, 0.05, 0)], 0.016, IRON, "plain", 6)


def deadeyes(m, foot, way):
    """A pair with their lanyard, at a shroud's foot. Returns where the shroud starts."""
    foot = np.asarray(foot, float)
    low, high = foot + way * 0.07, foot + way * 0.42
    side_ = np.cross(way, (1, 0, 0))
    basis = np.stack([np.array([1.0, 0, 0]), side_ / np.linalg.norm(side_), way], 1) # Lathe axis y -> athwart
    for p in (low, high):
        m.lathe([(0, -0.03), (0.05, -0.03), (0.075, -0.012), (0.075, 0.012), (0.05, 0.03), (0, 0.03)], p, "241f1a", sides=8, basis=basis)
    for k in (-0.035, 0, 0.035):
        m.rope(low + (k, 0, 0) + way * 0.03, high + (k, 0, 0) - way * 0.03, 0.009, HEMP, sides=4)
    return high + way * 0.06


def rig(name):
    """What stands and runs around one mast, as one mesh of rope and blocks."""
    at = MASTS[name]
    m = Mesh()
    up = {"main": 0.0, "fore": 0.0, "mizzen": 0.0}[name]
    for s in (-1, 1):
        feet, heads = [], []
        for i, x in enumerate(shroud_feet(at)):
            foot = rail_point(x, s, 0.24, 0.05)
            a = math.radians(100 + 13 * i) # Around the top's rim, aft of the mast.
            head = np.array([at + 0.98 * math.cos(a), 4.52, s * 0.98 * math.sin(a)])
            way = (head - foot) / np.linalg.norm(head - foot)
            start = deadeyes(m, foot, way)
            m.rope(start, head, 0.022, TARRED, sides=6)
            feet.append(start)
            heads.append(head)
            m.rope(head, (at, 4.15, s * 0.24), 0.018, TARRED) # Futtocks
        ratlines(m, feet, heads, 0.36, 0.95)
        # Topmast shrouds
        lows, highs = [], []
        for i in range(3):
            a = math.radians(105 + 22 * i)
            low = np.array([at + 0.93 * math.cos(a), 4.64, s * 0.93 * math.sin(a)])
            high = np.array([at + 0.33 - 0.12 * i, 6.86, s * (0.50 - 0.03 * i)])
            m.rope(low, high, 0.016, TARRED)
            m.rope(high, (at + 0.33, 8.7, s * 0.06), 0.012, TARRED, sides=4)
            lows.append(low)
            highs.append(high)
        ratlines(m, lows, highs, 0.34, 0.98)
        # Backstays
        for x, y in ((at - 2.35, 9.05), (at - 2.0, 6.8)):
            if x < STERN + 0.4:
                continue
            foot = rail_point(x, s, 0.24, 0.05)
            head = np.array([at + 0.3, y, s * 0.1])
            way = (head - foot) / np.linalg.norm(head - foot)
            m.rope(deadeyes(m, foot, way), head, 0.017, TARRED)
        # Falls to the pins, with their coils
        for k, (x, y, z) in enumerate(((0.35, 5.0, 0.5), (0.9, 3.95, 1.6), (-1.9, 4.4, 0.6))):
            a = at + (0.35, 0.75, -1.85)[k]
            pin = rail_point(a, s, 0.075, 0.12)
            m.rope((at + x, y, s * z), pin, 0.011, HEMP, sag=0.05, sides=4)
            f = facing(a, s)[:, 2]
            coil(m, pin - f * 0.10 + (0, -0.02, 0), 0.16, 0.46, face=f)
    if name != "mizzen": # Lines down the mast to the fife rail
        for z in np.linspace(-0.68, 0.68, 7):
            m.rope((at - 0.62, 0.95, z), (at - 0.1, 4.4, z * 0.35), 0.010, HEMP, sides=4)
    else:
        for z in (-0.16, 0.16):
            m.rope((at - 0.22, 0.9, z), (at - 0.22, 5.2, z * 0.6), 0.010, HEMP, sides=4)
            coil(m, (at - 0.23, 0.92, z), 0.14, 0.4)
    # Stays
    if name == "main":
        stay(m, (0.75, 4.95, 0), (7.35, 2.75, 0), 0.032)
        stay(m, (0.95, 7.0, 0), (7.5, 5.0, 0), 0.018)
        m.rope((0.93, 9.1, 0), (7.9, 7.2, 0), 0.013, TARRED)
    if name == "fore":
        stay(m, (7.75, 4.95, 0), (15.9, 2.5, 0), 0.032)
        stay(m, (7.95, 7.0, 0), (17.6, 3.15, 0), 0.018)
        m.rope((7.93, 9.1, 0), (19.3, 3.72, 0), 0.013, TARRED)
        for s in (-1, 1): # Bowsprit shrouds and a footrope net
            m.rope(rail_point(13.2, s, 0.2, -0.5), (16.5, 2.35, s * 0.12), 0.018, TARRED)
            m.rope((16.5, 2.35, s * 0.16), (19.3, 3.5, s * 0.04), 0.010, TARRED, sag=0.28)
    if name == "mizzen":
        stay(m, (-11.05, 4.95, 0), (0.35, 2.9, 0), 0.026)
        stay(m, (-10.85, 7.0, 0), (0.45, 5.2, 0), 0.016)
        # Spanker boom and gaff belong to her sails, but their lifts stay up
        m.rope((-10.9, 8.9, 0), (-16.2, 5.45, 0), 0.012, TARRED)
        m.rope((-10.9, 8.9, 0), (-13.8, 5.0, 0), 0.012, TARRED)
    return m


def stay(m, a, b, r):
    m.rope(a, b, r, TARRED, sag=0.04, sides=6)
    heart = np.asarray(b, float) + (np.asarray(a, float) - b) * 0.05
    m.ball((0.05, 0.075, 0.05), heart, "241f1a", sides=8)


def ratlines(m, feet, heads, gap, end):
    feet, heads = np.array(feet), np.array(heads)
    long = np.linalg.norm(heads - feet, axis=1).mean()
    for t in np.arange(gap * 0.6, long * end, gap) / long:
        line = feet + (heads - feet) * t
        m.tube(line - np.array([0, 0.012, 0]) * np.array([0, 1, 1, 1, 0][:len(line)] if len(line) == 5 else [0, 1, 0])[:, None], 0.009, HEMP, "rope", 4, caps=False)


# Yards: name, mast, height, half length, thickness, how far forward of the mast
YARDS = [("fore_course", "fore", 3.98, 4.75, 0.105, 0.42), ("fore_topsail", "fore", 6.55, 3.7, 0.08, 0.62), ("fore_topgallant", "fore", 8.45, 2.5, 0.055, 0.5),
         ("main_course", "main", 3.98, 4.95, 0.11, 0.44), ("main_topsail", "main", 6.45, 3.9, 0.085, 0.72),
         ("mizzen_crossjack", "mizzen", 3.98, 4.1, 0.08, 0.38), ("mizzen_topsail", "mizzen", 6.55, 3.1, 0.065, 0.55), ("mizzen_topgallant", "mizzen", 8.45, 2.1, 0.05, 0.45)]
BRACE = 9.0 # Degrees the yards are swung, larboard end forward.


def swung(at, y, ahead):
    """Puts a yard's own frame (x forward, z along it) on the ship."""
    return np.array([MASTS[at] + ahead, y, 0.0]), turn(0, -BRACE)


def yards(name):
    m = Mesh()
    for id, at, y, h, r, ahead in YARDS:
        if at != name:
            continue
        one = Mesh()
        n = 13
        z = np.linspace(-h, h, n)
        fat = r * (1 - 0.55 * np.abs(z / h) ** 2)
        c = tint_of("54483a")
        one.tube([(0, 0, q) for q in z], fat, [np.clip(c * k, 0, 1) for k in 1 + rng.uniform(-0.12, 0.12, n)], sides=10)
        for s in (-1, 1):
            for k in (0.35, 0.72, 0.93):
                one.lathe([(r * 1.02, -0.025), (r * 1.04, 0), (r * 1.02, 0.025)], (0, 0, s * h * k), IRON, "plain", 10, turn(90), scale=(1 - 0.5 * k * k, 1, 1 - 0.5 * k * k))
            foot = [(-0.10, -0.52 - 0.10 * math.sin(k * math.pi * 3) ** 2, s * h * (0.05 + 0.88 * k)) for k in np.linspace(0, 1, 13)]
            one.tube([(-0.02, -0.02, s * h * 0.03)] + foot + [(-0.02, -0.02, s * h * 0.96)], 0.011, HEMP, "rope", 4, caps=False)
            for k in (0.33, 0.66):
                one.rope((0, 0, s * h * (0.05 + 0.88 * k)), (-0.10, -0.52, s * h * (0.05 + 0.88 * k)), 0.008, HEMP, sides=4)
            block(one, (0, 0.14, s * h * 0.95))
            snow_cap(one, s * h * 0.12, s * h * 0.88, r)
        one.box((abs(ahead) - 0.08, 0.05, 0.05), (-ahead / 2, 0, 0), IRON, "plain")
        origin, basis = swung(at, y, ahead)
        m.placed(one, origin, basis)
        # Lifts from the cap, and braces led aft
        for s in (-1, 1):
            tip = origin + basis @ np.array([0, 0.1, s * h * 0.95])
            peak = min(y + 1.6, 9.0)
            m.rope((MASTS[at] + 0.33, peak, s * 0.1), tip, 0.011, TARRED, sides=4)
            aft = {"fore": (MASTS["main"] + 0.5, y + 0.35, s * 0.55), "main": (MASTS["mizzen"] + 0.4, y + 0.3, s * 0.5), "mizzen": (0.2, y + 0.3, s * 0.3)}[at]
            m.rope(tip, aft, 0.010, HEMP, sag=0.18, sides=4)
    return m


def snow_cap(m, a, b, r):
    n = 14
    z = np.linspace(a, b, n)
    tall = np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / 2, 0, 1) * (0.018 + rng.uniform(0, 0.016, n))
    rows = np.array([[(d * r * 0.62, r * k * 0.93 + t * u, q) for d, k, u in ((-1, 0.72, 0), (-0.5, 0.95, 0.9), (0, 1.0, 1.2), (0.5, 0.95, 0.9), (1, 0.72, 0))] for q, t in zip(z, tall)])
    m.grid(rows, ICE, "snow", rows[..., [2, 0]], flip=b < a)


def block(m, at, size=1.0):
    """A pulley of land wood with a sheave of sea-ivory."""
    m.lathe([(0, -0.075), (0.03, -0.066), (0.044, -0.02), (0.044, 0.02), (0.03, 0.066), (0, 0.075)], at, "4a3b2a", sides=8, sharp=60, scale=(0.75 * size, size, size))
    m.lathe([(0, -0.036), (0.034, -0.036), (0.034, 0.036), (0, 0.036)], at, BONE, "plain", 8, turn(0, 0, 90), scale=(size, size, size))


# Sails

def furled(name):
    """Every sail on a mast rolled up on its yard and tied with gaskets."""
    m = Mesh()
    for id, at, y, h, r, ahead in YARDS:
        if at != name:
            continue
        one = Mesh()
        n = 45
        z = np.linspace(-h * 0.9, h * 0.9, n)
        gasket = (np.arange(n) % 5) == 0
        fat = (0.085 + 0.055 * np.exp(-(z / h * 3) ** 2)) * (r / 0.1) ** 0.4 * np.where(gasket, 0.80, 1.0 + 0.1 * np.sin(z * 9)) * np.clip((1 - np.abs(z / h / 0.93)) * 9, 0.35, 1)
        one.tube([(0.09 + 0.015 * math.sin(q * 7), r + 0.06 - (0.02 if g else 0), q) for q, g in zip(z, gasket)], fat, "d5c7a8", "sail", 9)
        for q, f, g in zip(z, fat, gasket):
            if g:
                ring = [(0.045 + (f + r * 0.75) * math.cos(a) * 1.05, r * 0.5 + 0.03 + (f + r * 0.9) * math.sin(a) * 1.02, q + 0.02 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 11)]
                one.tube(ring, 0.012, HEMP, "rope", 4, caps=False)
        origin, basis = swung(at, y, ahead)
        m.placed(one, origin, basis)
    if name == "mizzen": # The spanker brailed up to its gaff
        spars(m)
        a, b = np.array([-11.6, 4.3, 0]), np.array([-15.6, 5.35, 0])
        t = np.linspace(0, 1, 20)[:, None]
        m.tube(a + (b - a) * t - np.array([0, 0.16, 0]), 0.11 * (1 + 0.25 * np.sin(np.arange(20) * 2.4)), "d5c7a8", "sail", 8)
    if name == "fore": # Jibs dropped along the boom
        a, b = np.array([15.2, 2.50, 0]), np.array([18.8, 3.62, 0])
        t = np.linspace(0, 1, 18)[:, None]
        m.tube(a + (b - a) * t, 0.10 * (1 + 0.3 * np.sin(np.arange(18) * 2.4)) * np.linspace(1.2, 0.6, 18), "d5c7a8", "sail", 8)
        for k in range(2, 18, 3):
            c = a + (b - a) * t[k]
            m.tube([c + (0, 0.15 * math.cos(q) - 0.04, 0.13 * math.sin(q)) for q in np.linspace(0, 2 * math.pi, 9)], 0.012, HEMP, "rope", 4, caps=False)
    return m


def spars(m):
    stick(m, (-11.45, 2.35, 0), (-16.7, 2.75, 0), 0.10, 0.06)
    stick(m, (-11.4, 4.35, 0), (-16.3, 5.6, 0), 0.075, 0.045)


def sheet(corners, belly, n=16, k=11, roach=0.0):
    """Sailcloth between head (two points) and foot (two points), blown forward (+x of `belly`)."""
    (ha, hb), (fa, fb) = [np.asarray(q, float) for q in corners[0]], [np.asarray(q, float) for q in corners[1]]
    belly = np.asarray(belly, float)
    p = np.zeros((k, n, 3))
    for i in range(k):
        v = i / (k - 1)
        for j in range(n):
            u = j / (n - 1)
            q = (ha + (hb - ha) * u) * (1 - v) + (fa + (fb - fa) * u) * v
            q = q + belly * math.sin(math.pi * u) ** 0.8 * math.sin(math.pi * min(v * 0.92 + 0.02, 1)) ** 0.8
            q = q + np.array([0, roach * math.sin(math.pi * u) * v ** 2, 0])
            q = q + belly * 0.05 * math.sin(u * 23 + v * 3) * v
            p[i, j] = q
    return p


def cloth(m, p, reefs=True):
    """One sail's sheet with its bolt-ropes and reef points."""
    d = np.linalg.norm(p[:, -1] - p[:, 0], axis=1)
    uv = np.dstack([np.linspace(0, 1, p.shape[1])[None, :] * d.mean() * np.ones((p.shape[0], 1)), np.cumsum(np.concatenate([[0], np.linalg.norm(np.diff(p[:, p.shape[1] // 2], axis=0), axis=1)]))[:, None] * np.ones((1, p.shape[1]))])
    shade = np.tile(tint_of("e2d6bb"), (*p.shape[:2], 1)) * (0.92 + 0.08 * rng.random(p.shape[:2]))[..., None]
    m.grid(p, shade, "sail", uv)
    edge = np.concatenate([p[0], p[1:, -1], p[-1, ::-1][1:], p[::-1, 0][1:]])
    m.tube(edge, 0.016, HEMP, "rope", 4, caps=False)
    if reefs:
        row = max(1, p.shape[0] // 5)
        for j in range(1, p.shape[1] - 1):
            for off in (-0.015, 0.015):
                a = p[row, j] + (off * 1.5, 0, 0)
                m.tube([a, a + (off, -0.1, 0.01), a + (off, -0.2, -0.01)], 0.006, HEMP, "rope", 3, caps=False)


def set_sails():
    """Each sail as a node hung from its yard, so that it can fall open."""
    out = {}
    yard = {id: (at, y, h, r, ahead) for id, at, y, h, r, ahead in YARDS}
    # head yard, foot (half width, height, forward), belly
    plan = {"fore_course": (0.9, 3.9, 2.12, 0.5, 0.45, 0.28), "fore_topsail": (0.88, 4.25, 4.22, 0.45, 0.85, 0.5), "fore_topgallant": (0.86, 3.2, 6.78, 0.2, 0.4, 0.1),
            "main_course": (0.9, 4.1, 2.14, 0.5, 0.45, 0.28), "main_topsail": (0.88, 4.45, 4.22, 0.42, 0.85, 0.5),
            "mizzen_topsail": (0.88, 3.6, 4.2, 0.4, 0.8, 0.5), "mizzen_topgallant": (0.86, 2.7, 6.78, 0.2, 0.35, 0.1)}
    for id, (head, foot, low, ahead2, belly, roach) in plan.items():
        at, y, h, r, ahead = yard[id]
        one = Mesh()
        p = sheet((((0.05, 0, -h * head), (0.05, 0, h * head)), ((ahead2 - ahead + 0.1, low - y, -foot), (ahead2 - ahead + 0.1, low - y, foot))), (belly, 0, 0), roach=roach)
        cloth(one, p)
        for s, j in ((-1, 0), (1, -1)):
            one.rope(p[-1, j], p[-1, j] + (-0.5, -0.12 if low > 3 else -0.5, 0.0), 0.011, HEMP, sides=4)
        m = Mesh()
        origin, basis = swung(at, y - r, ahead)
        m.placed(one, origin, basis)
        out["".join(w.title() for w in id.split("_"))] = (m, origin)
    m = Mesh()
    spars(m)
    p = sheet((((-11.55, 4.32, 0), (-16.0, 5.45, 0)), ((-11.6, 2.52, 0), (-16.4, 2.85, 0))), (0, 0, 0.42), roach=0.0)
    cloth(m, p)
    out["Spanker"] = (m, np.array([-11.5, 4.4, 0]))
    for id, a, b, c, belly in (("Jib", (8.5, 6.75, 0), (17.3, 3.24, 0), (11.6, 2.5, 0.8), 0.45), ("FlyingJib", (9.4, 8.35, 0), (19.1, 3.78, 0), (14.4, 3.7, 0.9), 0.4)):
        a, b, c = (np.asarray(q, float) for q in (a, b, c))
        k, n = 10, 10
        p = np.array([[(a * (1 - v) + (b * u + c * (1 - u)) * v) + np.array([0, 0, belly]) * math.sin(math.pi * v) * math.sin(math.pi * (0.1 + 0.8 * u)) * v for u in np.linspace(1, 0, n)] for v in np.linspace(0.02, 1, k)])
        m = Mesh()
        cloth(m, p, False)
        m.rope(c, rail_point(8.6, 1, 0.075, 0.1), 0.011, HEMP, sag=0.1, sides=4)
        out[id] = (m, b)
    return out


# The plank from the gallery to the main top

def plank():
    m = Mesh()
    a, b = np.array([0.6, 4.24, 3.5 - 9.4]), np.array([0.6, 4.63, -0.9])
    long = np.linalg.norm(b - a)
    basis = turn(math.degrees(-math.asin((b[1] - a[1]) / long)))
    for x in (-0.2, 0.2):
        m.box((0.385, 0.06, long), (a + b) / 2 + (x, -0.03, 0), "97886f", basis=basis)
    for k in np.linspace(0.06, 0.95, 13):
        p = a + (b - a) * k
        m.box((0.72, 0.025, 0.045), p + (0, 0.012, 0), "6d5c48", basis=basis)
    for k in np.linspace(0.06, 0.95, 13)[::3]:
        p = a + (b - a) * k
        m.box((0.92, 0.07, 0.09), p + (0, -0.09, 0), "5b4c3a", basis=basis)
        for s in (-1, 1):
            m.tube([p + (s * 0.43, -0.12, 0), p + (s * 0.43, 0.95, 0)], 0.022, "71624e", sides=7)
            m.ball(0.032, p + (s * 0.43, 0.97, 0), BONE, sides=8)
    for s in (-1, 1):
        for h in (0.5, 0.9):
            ks = np.linspace(0.06, 0.95, 13)[::3]
            for i in range(len(ks) - 1):
                m.rope(a + (b - a) * ks[i] + (s * 0.43, h, 0), a + (b - a) * ks[i + 1] + (s * 0.43, h, 0), 0.016, HEMP, sag=0.05)
            p = a + (b - a) * ks[-1]
            m.rope(p + (s * 0.43, h, 0), (0.6 + s * 0.62, 4.6 + 0.82 * h / 0.9, -0.72), 0.016, HEMP)
    # Slung from the gallery's ceiling side by two ropes to the topmast
    for s in (-1, 1):
        m.rope((0.6 + s * 0.43, 4.42, -3.5), (0.93, 6.7, -0.1), 0.014, TARRED)
    return m


if __name__ == "__main__":
    import moby_ship_boats
    want = sys.argv[1:]

    def go(name):
        return not want or name in want

    if go("hull"):
        write("moby_ship", "hull", {"Hull": hull()}, texel=0.12)
        write("moby_ship", "deck", {"Deck": deck()}, texel=0.12)
        write("moby_ship", "plank", {"Plank": plank()})
    if go("rig"):
        for q in MASTS:
            write("moby_ship", f"mast_{q}", {"Mast": mast(q)})
            write("moby_ship", f"rig_{q}", {"Rig": rig(q), "Yards": yards(q)}, bake=3)
    if go("sails"):
        for q in MASTS:
            write("moby_ship", f"furled_{q}", {"Furled": furled(q)}, bake=3)
        write("moby_ship", "sails", set_sails(), bake=3)
    if go("boat"):
        moby_ship_boats.main()
