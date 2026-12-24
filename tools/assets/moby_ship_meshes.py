#!/usr/bin/env python3
"""Builds the Pequod: hull, deck, bulwarks, masts, rigging, sails and whaleboats.

  tools/assets/moby_ship_meshes.py [hull rig sails fittings boat]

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
ICE = "d3dbe4"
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
        m.ball(0.085, (at[0] + (-0.08 if x == GANGWAY[0] else 0.08), RAIL + 0.23, at[2]), BONE, sides=18)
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
    m.grid(p, weather(p, TAR, 2), "planks", np.dstack([p[..., 2], p[..., 1]]), flip=True)
    # Taffrail: a carved board that rises to the middle
    top = edge[-1]
    board = np.array([[(top[0] - bulge(q) - 0.02, top[1] + h * (0.10 + 0.26 * (1 - q ** 2) ** 1.5), top[2] * q) for q in across] for h in (0, 1)])
    for off, flip in ((0.0, True), (0.12, False)):
        m.grid(board + (off, 0, 0), "3a332b", uv=np.dstack([board[..., 2], board[..., 1] * 2]), flip=flip)
    cap = np.array([board[1] + (-0.03, 0, 0), board[1] + (0.15, 0, 0)])
    m.grid(np.array([cap[0], cap[0] + (0, 0.05, 0), cap[1] + (0, 0.05, 0), cap[1]]), OLD, uv=np.dstack([np.tile(cap[0][:, 2], (4, 1)), np.tile([[0], [0.1], [0.5], [0.6]], (1, 15))]))
    inside = np.array([[(STERN + 0.10 - 0.26 * y, y, e * float(half(STERN)) * q) for q in across] for y, e in ((0.0, 1.0), (0.6, 1.0), (top[1] + 0.01, 1.0))])
    m.grid(inside, "7e7564", "planks", np.dstack([inside[..., 2], inside[..., 1]]), flip=False)
    shelf = np.array([inside[-1], board[0] + (0.12, 0, 0)])
    shelf[..., 1] = top[1] + 0.01
    m.grid(shelf, OLD, uv=np.dstack([shelf[..., 2], shelf[..., 0]]))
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
    m.grid(rows, BONE, "plain", closed=True)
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
            m.ball(0.032, p + (s * 0.43, 0.97, 0), BONE, sides=14)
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


# The quay and what holds her to it

QUAY = 4.4 - 9.4


def quay():
    """The wharf's face under its edge, its piles, the fenders and her mooring lines."""
    m = Mesh()
    for i in range(7): # Planks along it, dark and wet lower down
        y = -0.16 - i * 0.2
        wet = i / 6
        x = -20.0
        while x < 20:
            long = min(rng.uniform(3, 6), 20 - x)
            c = tint_of("6a5f50") * (1 - wet * 0.62) * rng.uniform(0.85, 1.12)
            c = c + (tint_of("2f3a2a") - c) * max(0, wet - 0.55)
            m.box((long - 0.015, 0.185, 0.05), (x + long / 2, y - 0.09, QUAY + 0.02), "".join(f"{int(min(1, v) * 255):02x}" for v in c))
            x += long
    m.box((40, 0.16, 0.16), (0, -0.09, QUAY + 0.08), "7a6e5c")
    for k, x in enumerate(np.arange(-19.2, 19.9, 2.4)):
        tall = x in ()
        weed = [tint_of("6b5f50"), tint_of("574d40"), tint_of("3a3a2c"), tint_of("232a1f"), tint_of("1a1f19")]
        m.tube([(x, 0.03, QUAY + 0.24), (x, -0.4, QUAY + 0.24), (x, -0.85, QUAY + 0.24), (x, -1.1, QUAY + 0.24), (x, -1.6, QUAY + 0.24)], 0.15, weed, sides=10)
        m.lathe([(0.152, 0), (0.15, 0.03), (0.09, 0.06), (0, 0.07)], (x, 0.02, QUAY + 0.24), ICE, "snow", 10, sharp=80)
        for j in range(5): # Barnacles
            a = rng.uniform(0, 2 * math.pi)
            m.ball(rng.uniform(0.012, 0.028), (x + 0.15 * math.cos(a), rng.uniform(-1.15, -0.8), QUAY + 0.24 + 0.15 * math.sin(a)), "8f8a78", sides=5)
    # Posts for her lines, standing clear of the wharf's rail
    posts = (-17.4, -13.0, 2.0, 12.2, 17.2)
    chocks = (-15.6, -14.2, -2.6, 10.2, 12.4)
    for x, c in zip(posts, chocks):
        z = QUAY + 0.30
        m.lathe([(0.17, -1.5), (0.17, 0.62), (0.21, 0.66), (0.21, 0.74), (0.15, 0.80), (0, 0.82)], (x, 0, z), "5b4f40", sides=12, sharp=30)
        m.lathe([(0.15, 0.0), (0.13, 0.04), (0, 0.06)], (x, 0.79, z), ICE, "snow", 10, sharp=80)
        for k in range(4):
            q = np.linspace(0, 2 * math.pi, 15)
            m.tube(np.stack([x + 0.19 * np.cos(q), np.full(15, 0.28 + k * 0.05) + 0.01 * np.sin(q), z + 0.19 * np.sin(q)], 1), 0.026, HEMP, "rope", 6, caps=False)
        end = rail_point(c, -1, 0.10, 0.03)
        m.rope((x, 0.4, z + 0.19), end, 0.026, HEMP, sag=0.16, sides=6, steps=12)
        ring = side(np.array([c]), -1, 0.13, 0)[0]
        m.box((0.34, 0.1, 0.12), (ring[0], end[1] + 0.02, ring[2]), IRON, "plain", facing(c, -1))
    # Fenders between her and the wharf
    for x in (-11.8, -6.5, -1.2, 6.2):
        p = side(np.array([x]), -1, 0.46, 0)[0]
        m.lathe([(0, -0.95), (0.09, -0.93), (0.13, -0.8), (0.13, -0.25), (0.09, -0.12), (0, -0.1)], (p[0], 0, p[2]), "6b5a40", "rope", 10, sharp=60)
        for y in (-0.75, -0.52, -0.3):
            m.lathe([(0.135, y), (0.142, y + 0.02), (0.135, y + 0.04)], (p[0], 0, p[2]), TARRED, "rope", 10)
        m.rope((p[0], -0.1, p[2]), rail_point(x, -1, 0.13, 0.05), 0.014, HEMP)
    return m


def beard():
    """Weed and ice at her bows, and icicles where she drips: they "looked bearded"."""
    m = Mesh()
    for s in (-1, 1):
        for x in np.concatenate([np.arange(9.5, 14.4, 0.10)]):
            k = np.clip((x - 9) / 5, 0, 1)
            if rng.random() > 0.35 + 0.6 * k:
                continue
            y = -0.26 + float(sheer(x)) * 0.25
            p = side(np.array([x]), s, 0.33, y)[0]
            long = rng.uniform(0.06, 0.34) * (0.5 + k)
            m.tube([(p[0], y, p[2]), (p[0] + rng.uniform(-0.01, 0.01), y - long * 0.5, p[2]), (p[0], y - long, p[2])], [0.017, 0.011, 0.002], "dbe6ef", "plain", 5, caps=False)
        for x in np.arange(-16, 9, 0.31):
            if rng.random() < 0.5:
                continue
            y = 0.02 + float(sheer(x)) * 0.55
            p = side(np.array([x]), s, 0.225, y)[0]
            long = rng.uniform(0.03, 0.15)
            m.tube([(p[0], y, p[2]), (p[0], y - long, p[2])], [0.011, 0.002], "dbe6ef", "plain", 4, caps=False)
    for t in np.linspace(0.1, 0.95, 22): # Along the jib-boom and bowsprit
        x = 13.2 + 6.0 * t
        y = np.interp(x, [13.2, 16.6, 19.45], [1.16, 2.2, 3.53])
        long = rng.uniform(0.05, 0.24)
        m.tube([(x, y, 0), (x, y - long, 0)], [0.013, 0.002], "dbe6ef", "plain", 5, caps=False)
    for k in range(34): # Weed on the stem
        a = rng.uniform(-1, 1)
        x, y = 14.35 - abs(a) * 0.4, rng.uniform(-0.75, -0.35)
        long = rng.uniform(0.2, 0.55)
        path = smooth([(x + 0.1, y, a * 0.5), (x + 0.13, y - long * 0.5, a * 0.52 + rng.uniform(-0.04, 0.04)), (x + 0.08, max(y - long, -1.25), a * 0.5 + rng.uniform(-0.06, 0.06))], 3)
        m.tube(path, np.linspace(0.016, 0.005, len(path)), "39402c", "rope", 4, caps=False)
    return m


BOATS = {"South1": (-10, 1), "South2": (-2, 1), "South3": (6, 1), "North": (4, -1)} # Along the ship, and which side


def davits():
    """Wooden davits, tackles and cranes for four boats."""
    m = Mesh()
    for x, s in BOATS.values():
        z = 4.73 * s if s > 0 else -4.72
        up = 0.62 if s > 0 else 2.34
        for d in (-2.45, 2.45):
            a = side(np.array([x + d]), s, 0.17, 0)[0]
            foot = a[2]
            head = up + 1.85
            path = smooth([(x + d, -0.35, foot + s * 0.08), (x + d, 1.2, foot + s * 0.02), (x + d, head - 0.35, foot + s * 0.06), (x + d, head, foot + s * 0.42), (x + d, head + 0.05, z)], 5)
            m.tube(path, np.linspace(0.085, 0.06, len(path)), "4f4234", sides=8)
            m.ball(0.075, path[-1], BONE, sides=14)
            for k in (-0.03, 0.0, 0.03):
                m.rope((x + d + k, head - 0.02, z), (x + d + k, up + 0.75, z), 0.009, HEMP, sides=4)
            block(m, (x + d, head - 0.1, z), 1.25)
            block(m, (x + d, up + 0.72, z), 1.25)
            m.rope((x + d, up + 0.66, z), (x + d, up + 0.33, z), 0.014, HEMP)
            m.rope((x + d + 0.02, head - 0.1, z), rail_point(x + d + 0.12, s, 0.07, 0.1), 0.011, HEMP, sag=0.04, sides=4)
            f = facing(x + d, s)[:, 2]
            pin = rail_point(x + d + 0.12, s, -0.02, 0.08)
            coil(m, pin - f * 0.02, 0.17, 0.5, face=f)
            if s > 0: # The crane she rests on
                m.bar((x + d, 0.38, foot), (x + d, 0.38, z + 0.42), 0.07, 0.06, "4f4234")
                m.bar((x + d, -0.15, foot + 0.1), (x + d, 0.36, z + 0.2), 0.05, 0.05, "4f4234")
        m.bar((x - 2.45, up + 1.86, z), (x + 2.45, up + 1.86, z), 0.05, 0.05, "5b4c3a")
        snow = np.array([[(q, up + 1.888 + 0.03 * h * min(1, (2.4 - abs(q - x)) * 3), z + w) for w, h in ((-0.026, 0), (0, 1), (0.026, 0))] for q in np.linspace(x - 2.4, x + 2.4, 30)])
        m.grid(snow, ICE, "snow")
    return m


def wigwam():
    """Captain Peleg's: slabs of black whalebone, ten feet high, open toward the bows."""
    m = Mesh()
    n = 26
    for i in range(n):
        a = math.radians(38 + (322 - 38) * i / (n - 1)) # The gap is at +x
        r = 1.12 + rng.uniform(-0.03, 0.03)
        ca, sa = math.cos(a), math.sin(a)
        pts = smooth([(r * ca, 0, r * sa), (r * 0.86 * ca, 0.9, r * 0.86 * sa), (r * 0.47 * ca, 1.95, r * 0.47 * sa), (0.06 * ca, 2.75, 0.06 * sa), (-0.10 * ca, 3.05, -0.10 * sa)], 5)
        w = np.interp(np.arange(len(pts)), [0, 10, 15, 20], [0.17, 0.12, 0.05, 0.03])
        across = np.array([-sa, 0, ca])
        out = np.array([ca, 0.35, sa]) * 0.012
        light = rng.uniform(0.75, 1.3)
        shade = "%02x%02x%02x" % tuple(int(v * light) for v in (74, 70, 67))
        q = np.array([[p - across * v, p + out * 1.6, p + across * v] for p, v in zip(pts, w)])
        m.grid(q, shade, "grain")
        m.grid(q - out * 1.2, "3d3733", "grain", flip=True)
    for y, r in ((0.55, 1.095), (1.15, 0.935), (1.75, 0.665), (2.3, 0.375)):
        q = np.radians(np.linspace(38, 322, 25))
        m.tube(np.stack([r * np.cos(q), np.full(25, y) + 0.01 * np.sin(q * 9), r * np.sin(q)], 1), 0.018, HEMP, "rope", 5)
    for k in range(60): # "loose hairy fibres waved to and fro like the top-knot"
        a = rng.uniform(0, 2 * math.pi)
        b = np.array([math.cos(a), 0, math.sin(a)])
        o = np.array([rng.uniform(-0.03, 0.03), rng.uniform(2.72, 2.95), rng.uniform(-0.03, 0.03)])
        l = rng.uniform(0.2, 0.42)
        m.tube([o, o + b * 0.08 + (0, l * 0.7, 0), o + b * (0.16 + l * 0.3) + (0.05, l * 0.72, 0)], [0.005, 0.004, 0.002], "3c3733", "rope", 3, caps=False)
    m.tube([(0.90, 0, 0.68), (0.36, 2.0, 0.25)], 0.03, "4f4234", sides=6)
    m.tube([(0.90, 0, -0.68), (0.36, 2.0, -0.25)], 0.03, "4f4234", sides=6)
    # The oaken chair, "wriggling all over with curious carving", with a seat of laced whalebone
    for x in (-0.55, -0.05):
        for z in (-0.25, 0.25):
            h = 1.15 if x < -0.3 else 0.68
            m.lathe([(0.028, 0), (0.036, 0.05), (0.022, 0.10), (0.036, 0.2), (0.024, 0.27), (0.036, 0.36), (0.028, 0.42), (0.03, h * 0.8), (0.022, h * 0.9), (0.034, h), (0, h + 0.03)], (x, 0, z), "5a3f28", sides=9, sharp=80)
    for z in (-0.25, 0.25):
        m.tube(smooth([(-0.55, 0.66, z), (-0.3, 0.71, z), (-0.05, 0.69, z), (0.04, 0.64, z)], 4), 0.026, "5a3f28", sides=7)
        m.bar((-0.55, 0.42, z), (-0.05, 0.42, z), 0.05, 0.05, "5a3f28")
    for x in (-0.55, -0.05):
        m.bar((x, 0.42, -0.25), (x, 0.42, 0.25), 0.05, 0.05, "5a3f28")
        m.bar((x, 0.18, -0.25), (x, 0.18, 0.25), 0.03, 0.03, "5a3f28")
    for i in range(7):
        k = -0.21 + i * 0.07
        m.box((0.48, 0.008, 0.05), (-0.3, 0.446 + 0.004 * (i % 2), k), "2b2826")
        m.box((0.05, 0.008, 0.48), (-0.51 + i * 0.07, 0.452 - 0.004 * (i % 2), 0), "332f2c")
    for i in range(5): # Back: serpentine splats and a carved crest
        z = -0.17 + i * 0.085
        m.tube([(-0.56, 0.44 + 0.13 * k, z + 0.022 * math.sin(k * 1.9 + i)) for k in range(6)], 0.013, "5a3f28", sides=6)
    m.tube(smooth([(-0.56, 1.08, -0.27), (-0.56, 1.17, -0.12), (-0.56, 1.13, 0), (-0.56, 1.17, 0.12), (-0.56, 1.08, 0.27)], 5), 0.034, "5a3f28", sides=7)
    m.ball((0.02, 0.045, 0.045), (-0.525, 1.14, 0), BONE)
    return m


def tiller():
    """The long narrow lower jaw of a sperm whale, 2.2 m, with its origin at the rudder head and its tip forward."""
    m = Mesh()
    bone = "c9bb98"
    for s in (-1, 1): # The two rami, spread aft where they hinged, joined forward
        path = smooth([(-0.05, 0.10, s * 0.21), (0.25, 0.08, s * 0.17), (0.62, 0.10, s * 0.085), (0.95, 0.15, s * 0.034), (1.5, 0.25, s * 0.026), (2.12, 0.37, s * 0.022)], 5)
        r = np.interp(np.arange(len(path)) / (len(path) - 1), [0, 0.08, 0.35, 0.6, 1], [0.045, 0.07, 0.052, 0.040, 0.026])
        m.tube(path, r, bone, "plain", 9, flat=1.35)
        for k in range(17):
            f = 0.98 - k * 0.055
            i = f * (len(path) - 1)
            p = path[int(i)] + (path[min(int(i) + 1, len(path) - 1)] - path[int(i)]) * (i % 1)
            if p[0] < 0.62:
                break
            h = 0.075 * (0.65 + 0.5 * math.sin(math.pi * min(1, k / 13 + 0.15)))
            m.tooth(p + (0, 0.022, s * 0.012), h, 0.0135, (-0.015, s * 0.028), "ddd2b4", 6)
    m.ball((0.05, 0.04, 0.045), (2.13, 0.372, 0), bone, sides=10)
    # Where the helmsman's hands have been
    for x in (1.82, 1.86, 1.90, 1.94, 1.98):
        y = 0.25 + (x - 1.5) * 0.194
        m.tube([(x, y + 0.045 * math.cos(q), 0.056 * math.sin(q)) for q in np.linspace(0, 2 * math.pi, 13)], 0.012, HEMP, "rope", 5, caps=False)
    m.box((0.34, 0.1, 0.52), (0.02, 0.09, 0), "4a3b2c")
    for z in (-0.2, 0.2):
        m.box((0.36, 0.02, 0.05), (0.02, 0.15, z), IRON, "plain")
    # Scrimshaw: a line of little ships and whales along her cheek
    for s in (-1, 1):
        for k in range(6):
            m.ball((0.028, 0.006, 0.003), (1.05 + k * 0.12, 0.165 + k * 0.021, s * 0.080 - s * k * 0.003), "3a3024", sides=6)
    return m


def binnacle():
    """Two carved posts and a rail, with the compass bowl hung between them in gimbals, and a hood."""
    m = Mesh()
    for z in (-0.24, 0.24):
        m.lathe([(0.075, 0), (0.075, 0.08), (0.045, 0.12), (0.055, 0.3), (0.035, 0.42), (0.055, 0.6), (0.04, 0.72), (0.05, 0.95), (0.03, 1.0), (0.05, 1.06), (0, 1.1)], (0, 0, z), "5a4430", sides=12, sharp=60)
        m.ball(0.045, (0, 1.12, z), BONE, sides=18)
    m.box((0.34, 0.07, 0.68), (0, 0.035, 0), "4a3b2c")
    m.box((0.30, 0.035, 0.44), (0, 0.55, 0), "5a4430")
    m.box((0.05, 0.06, 0.44), (0, 0.24, 0), "4a3b2c")
    q = np.linspace(0, 2 * math.pi, 25)
    m.tube(np.stack([0.185 * np.cos(q), np.full(25, 0.93), 0.185 * np.sin(q)], 1), 0.010, BRASS, "plain", 6, caps=False)
    for z in (-1, 1):
        m.tube([(0, 0.93, z * 0.18), (0, 0.93, z * 0.215)], 0.012, BRASS, "plain", 6)
    m.lathe([(0, 0.76), (0.09, 0.77), (0.145, 0.82), (0.165, 0.89), (0.168, 0.945), (0.152, 0.945), (0.150, 0.925)], (0, 0, 0), BRASS, "plain", 24, sharp=50)
    m.box((0.02, 0.008, 0.006), (0.140, 0.932, 0), "15130f", "plain") # Lubber's line
    m.ball(0.05, (0, 0.78, 0), IRON, sides=10)
    return m


def bell():
    """The bell alone, hung from its crown at the origin."""
    m = Mesh()
    m.lathe([(0.02, 0.0), (0.05, -0.012), (0.075, -0.04), (0.085, -0.10), (0.098, -0.17), (0.125, -0.225), (0.148, -0.25), (0.15, -0.262), (0.138, -0.262), (0.1, -0.20), (0.07, -0.05), (0.0, -0.02)][::-1], (0, 0, 0), "8a6a34", "plain", 24, sharp=60)
    for y, r in ((-0.075, 0.084), (-0.185, 0.106), (-0.235, 0.134)):
        m.lathe([(r, y - 0.005), (r + 0.004, y), (r, y + 0.005)], (0, 0, 0), "a07d42", "plain", 24)
    m.tube([(0, 0.0, -0.03), (0, 0.045, -0.025), (0, 0.055, 0), (0, 0.045, 0.025), (0, 0.0, 0.03)], 0.011, "8a6a34", "plain", 6)
    return m


def clapper():
    m = Mesh()
    m.tube([(0, 0, 0), (0, -0.2, 0)], 0.008, IRON, "plain", 6)
    m.ball(0.028, (0, -0.215, 0), IRON, sides=10)
    m.tube(smooth([(0, -0.24, 0), (0.004, -0.34, 0), (-0.004, -0.46, 0), (0, -0.56, 0)], 4), 0.011, HEMP, "rope", 6)
    for y in (-0.28, -0.4, -0.54):
        m.ball((0.02, 0.018, 0.02), (0, y, 0), "7a6646", "rope", 7)
    return m


def bracket():
    """What holds the bell to the mast: a whale's rib and an iron strap. Its origin is where the bell hangs."""
    m = Mesh()
    m.tube(smooth([(-0.30, -0.36, 0), (-0.22, -0.12, 0), (-0.08, 0.10, 0), (0.05, 0.13, 0), (0.12, 0.07, 0)], 5), np.linspace(0.035, 0.018, 21), BONE, "plain", 8, flat=1.4)
    m.tube([(0, 0.05, 0), (0, 0.12, 0)], 0.012, IRON, "plain", 6)
    return m


def lantern():
    """A tin and horn deck lantern, 0.3 m tall, hung from its ring at the origin."""
    m = Mesh()
    q = np.linspace(0, 2 * math.pi, 13)
    m.tube(np.stack([0.035 * np.cos(q), 0.035 * np.sin(q) - 0.035, 0 * q], 1), 0.005, IRON, "plain", 5, caps=False)
    m.lathe([(0.0, -0.075), (0.03, -0.08), (0.035, -0.11), (0.085, -0.15), (0.092, -0.165), (0.078, -0.165)][::-1], (0, 0, 0), "3a3a38", "plain", 12, sharp=30)
    m.lathe([(0.08, -0.40), (0.092, -0.40), (0.092, -0.365), (0.078, -0.36), (0, -0.36)], (0, 0, 0), "3a3a38", "plain", 12, sharp=30)
    m.lathe([(0, -0.40), (0.08, -0.40)], (0, 0, 0), "2b2b2a", "plain", 12)
    for k in range(6):
        a = math.pi / 6 + k * math.pi / 3
        m.tube([(0.082 * math.cos(a), -0.37, 0.082 * math.sin(a)), (0.082 * math.cos(a), -0.16, 0.082 * math.sin(a))], 0.005, "3a3a38", "plain", 4, caps=False)
    for y in (-0.30, -0.23):
        m.tube(np.stack([0.084 * np.cos(q), np.full(13, y), 0.084 * np.sin(q)], 1), 0.003, "3a3a38", "plain", 4, caps=False)
    m.lathe([(0, -0.362), (0.035, -0.362), (0.03, -0.32), (0.012, -0.315), (0.010, -0.295), (0, -0.295)], (0, 0, 0), BRASS, "plain", 10, sharp=30)
    return m


def reel():
    """The log reel's drum with its line and knots, lying along z, turning about z."""
    m = Mesh()
    for z in (-0.17, 0.17):
        for k in range(3):
            m.box((0.30, 0.03, 0.014), (0, 0, z), "7a6448", basis=turn(0, 0, 60 * k))
    for k in range(6):
        a = k * math.pi / 3
        m.tube([(0.115 * math.cos(a), 0.115 * math.sin(a), -0.18), (0.115 * math.cos(a), 0.115 * math.sin(a), 0.18)], 0.011, "7a6448", sides=5)
    m.tube([(0, 0, -0.36), (0, 0, -0.18), (0, 0, 0.18), (0, 0, 0.36)], [0.017, 0.02, 0.02, 0.017], "6d5840", sides=8)
    q = np.linspace(0, 2 * math.pi * 19, 19 * 9)
    r = 0.118 + 0.012 * np.abs(np.sin(q / 19))
    m.tube(np.stack([r * np.cos(q), r * np.sin(q), -0.15 + 0.3 * q / q[-1]], 1), 0.0095, "8b7a5a", "rope", 4, caps=False)
    for k in range(5):
        a = 1.3 * k
        m.box((0.012, 0.05, 0.02), (0.135 * math.cos(a), 0.135 * math.sin(a), -0.11 + k * 0.055), "7c2f26" if k % 2 else "d0c6ae", "plain", turn(0, 0, 57 * k))
    return m


def chip():
    """The log itself: a quadrant of board weighted along its curve."""
    m = Mesh()
    q = np.linspace(-math.pi * 0.75, -math.pi * 0.25, 9)
    p = np.vstack([[0, 0], np.stack([np.cos(q), np.sin(q)], 1) * 0.17]) + [0, 0.1]
    for z, f in ((0.007, 1), (-0.007, -1)):
        t = [[0, k, k + 1][::f] for k in range(1, 9)]
        m.add("grain", np.column_stack([p, np.full(len(p), z)]), t, p, "8a7354")
    ring = np.array([[(a[0], a[1], z) for z in (-0.007, 0.007)] for a in np.vstack([p, p[:1]])])
    m.grid(ring, "5b4c3a", flip=True)
    m.tube(np.column_stack([p[1:], np.zeros(9)]), 0.011, "4a4d50", "plain", 5)
    for a in (1, 9, 0):
        m.rope((p[a][0] * 0.85, 0.1 + (p[a][1] - 0.1) * 0.85, 0), (0, 0.02, 0.24), 0.004, HEMP, sides=3)
    return m


def floes():
    """Three cakes of river ice."""
    out = {}
    for i, (n, r) in enumerate(((9, 0.55), (11, 0.85), (8, 0.34))):
        m = Mesh()
        a = np.sort(np.linspace(0, 2 * math.pi, n + 1)[:-1] + rng.uniform(-0.2, 0.2, n))
        far = r * rng.uniform(0.75, 1.15, n)
        rows = [[(f * s * math.cos(q), y + rng.uniform(-0.006, 0.006), f * s * math.sin(q)) for q, f in zip(a, far)] for s, y in ((0.0, 0.05), (0.5, 0.05), (0.9, 0.042), (1.0, 0.02))]
        rows = np.array(rows)
        m.grid(rows, "dfe7ee", "snow", rows[..., [0, 2]], closed=True, flip=True)
        edge = np.array([rows[-1], rows[-1] * (1.02, 1, 1.02) - (0, 0.09, 0)])
        m.grid(edge, "7fa0ad", "plain", closed=True, flip=True)
        out[f"Floe{i + 1}"] = m
    return out


def fittings():
    parts = {"quay": quay(), "beard": beard(), "davits": davits(), "wigwam": wigwam(), "binnacle": binnacle(), "bracket": bracket()}
    for id, mesh in parts.items():
        write("moby_ship", id, {id.title(): mesh}, bake=2 if id in ("quay", "wigwam") else 3)
    write("moby_ship", "gear", {"Tiller": tiller(), "Bell": bell(), "Clapper": clapper(), "Lantern": lantern(), "Reel": reel(), "Chip": chip(), **floes()}, bake=3)


if __name__ == "__main__":
    import moby_ship_boats
    want = sys.argv[1:]

    def go(name):
        globals()["rng"] = np.random.default_rng(len(name) * 100 + ord(name[0])) # Each file comes out the same alone.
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
    if go("fittings"):
        fittings()
    if go("boat"):
        moby_ship_boats.main()
