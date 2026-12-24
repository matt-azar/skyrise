"""The things in the white room, for moby_bower_models.py. All are white: a point's color is only
how deep in a fold it lies. The room's own origin is its middle on the floor, at 14, -10.
"""
import numpy as np

from moby_bower_kit import *

CHALK = np.array([0.80, 0.80, 0.79])
WOOL, SALT, IVORY = CHALK * 0.98, CHALK * 1.04, np.array([0.78, 0.75, 0.68])
rng = np.random.default_rng(42)
WEST, EAST, NORTH, SOUTH, HIGH = -5.88, 5.83, -4.83, 4.88, 5.48


def soft(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def shell():
    """Walls that curve into the floor and the ceiling, so that the room has no edges to find."""
    turn = 1.1
    plan = []
    corners = [(WEST, NORTH), (EAST, NORTH), (EAST, SOUTH), (WEST, SOUTH)]
    for k in range(4):
        a, b = np.array(corners[k]), np.array(corners[(k + 1) % 4])
        along = (b - a) / np.linalg.norm(b - a)
        inward = np.array([-along[1], along[0]])
        long = np.linalg.norm(b - a)
        for s in np.concatenate([np.linspace(turn, long - turn, 40)]):
            plan.append((a + along * s, inward))
        c = b - along * turn + inward * turn
        for q in np.linspace(0, np.pi / 2, 10)[1:-1]:
            way = -inward * np.cos(q) + along * np.sin(q)
            plan.append((c + way * turn, -way))
    doors = [((WEST, 1.5), (0, 1), 0.70, 2.4), ((1.5, SOUTH), (1, 0), 0.70, 2.4)]
    # Points exactly at the doors' sides make clean edges.
    extra = []
    for (cx, cz), way, half, _ in doors:
        for s in (-half - 0.001, -half + 0.001, half - 0.001, half + 0.001):
            at = np.array((cx, cz)) + np.array(way) * s
            extra.append((at, np.array((1, 0)) if way[1] else np.array((0, -1))))
    plan += extra
    middle = np.array((0.0, 0.0))
    plan.sort(key=lambda e: np.arctan2(e[0][1], e[0][0]))
    plan.append(plan[0])
    low = np.concatenate([np.linspace(0, 1, 9), [1.0]])
    rows, holes = [], []
    for at, inward in plan:
        near, hole = 9.0, 0.0
        for (cx, cz), way, half, tall in doors:
            s = (at - (cx, cz)) @ np.array(way)
            if abs((at - (cx, cz)) @ np.array((way[1], way[0]))) < 0.05:
                near = min(near, abs(s) - half)
                if abs(s) < half:
                    hole = tall
        r = 0.62 * soft(0.05, 0.7, near)
        line = []
        for q in np.linspace(0, np.pi / 2, 9):
            line.append((*(at + inward * r * (1 - np.sin(q))), 0.012 + r * (1 - np.cos(q))))
        if hole:
            line = [(*at, hole)] * 9
        line.append((*at, max(2.4, hole)))
        for q in np.linspace(0, np.pi / 2, 9):
            line.append((*(at + inward * 0.9 * (1 - np.cos(q))), HIGH - 0.9 + 0.9 * np.sin(q)))
        rows.append([(x, y, z) for x, z, y in line])
    walls = grid_sheet(np.array(rows), CHALK)
    p, n, c, u, t = walls
    face = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    t = t[np.linalg.norm(face, axis=1) > 1e-7]
    if np.sum(n[:, 0] * -p[:, 0] + n[:, 2] * -p[:, 2]) < 0:
        n, t = -n, t[:, ::-1]
    walls = (p, n, c, u, t)
    parts = [walls]
    for y, up in ((0.012, 1), (HIGH, -1)):
        xs, zs = np.linspace(WEST, EAST, 13), np.linspace(NORTH, SOUTH, 11)
        s = grid_sheet(np.array([[(x, y, z) for x in xs] for z in zs]), CHALK)
        if s[1][0][1] * up < 0:
            s = (s[0], -s[1], s[2], s[3], s[4][:, ::-1])
        parts.append(s)
    return join(parts)


def saddle():
    """On its stand, its seat 1.18 m up and the pommel toward +z."""
    parts = []
    zs = np.linspace(-0.335, 0.335, 37)
    wide = np.interp(zs, [-0.335, -0.29, -0.2, -0.05, 0.12, 0.26, 0.335], [0.09, 0.175, 0.20, 0.165, 0.125, 0.115, 0.07])
    high = np.interp(zs, [-0.335, -0.30, -0.22, -0.10, 0.0, 0.12, 0.22, 0.28, 0.335], [1.25, 1.30, 1.22, 1.165, 1.155, 1.17, 1.22, 1.255, 1.20])
    foot = np.interp(zs, [-0.335, -0.26, -0.17, -0.10, -0.03, 0.08, 0.19, 0.26, 0.30, 0.335], [0.99, 0.90, 0.82, 0.58, 0.45, 0.42, 0.45, 0.58, 0.84, 0.98])
    ts = np.linspace(-1, 1, 45)
    for deep in (0.0, 0.016):
        rows = []
        for k, z in enumerate(zs):
            line = []
            for q in ts:
                a, s = abs(q), np.sign(q)
                if a < 0.5: # The seat, cupped, and rolled at the pommel and the cantle
                    b = np.pi / 2 * a / 0.5
                    x, y = wide[k] * np.sin(b), high[k] - (high[k] - 1.0) * (1 - np.cos(b)) ** 1.25 + 0.012 * np.sin(b * 2) ** 2
                else: # The skirt and the flap below it, which stand away from the flank
                    b = (a - 0.5) / 0.5
                    y = 1.0 + (foot[k] - 1.0) * b
                    x = wide[k] + (0.335 - wide[k]) * np.sin(np.clip((1.0 - y) / 0.17, 0, 1) * np.pi / 2) + 0.05 * (1.0 - y) + 0.014 * np.exp(-((z - 0.20 - 0.1 * (1 - y)) / 0.045) ** 2) * (b > 0.15)
                    if abs(b - 0.32) < 0.035 or abs(b - 0.92) < 0.03:
                        x -= 0.005 # Seams
                line.append((s * (x - deep), y - deep * (a < 0.6), z * (1 - deep * 1.2)))
            rows.append(line)
        cloth = grid_sheet(np.array(rows), CHALK * (1.0 if deep == 0 else 0.7))
        if (cloth[1][18 * 45 + 22][1] > 0) != (deep == 0):
            cloth = (cloth[0], -cloth[1], cloth[2], cloth[3], cloth[4][:, ::-1])
        parts.append(cloth)
    for s in (-1, 1):
        parts.append(rod([(s * 0.335, 0.98, 0.05), (s * 0.372, 0.62, 0.08), (s * 0.385, 0.38, 0.09)], 0.016, CHALK, 6, 0.3, (s, 0, 0)))
        ring = [(s * 0.385 , 0.36 - 0.13 * np.sin(q) ** 0.7 * (q < np.pi) - 0.0, 0.09 + 0.062 * np.cos(q)) for q in np.linspace(0, np.pi, 11)]
        parts.append(rod([(s * 0.385, 0.385, 0.09), *ring[::-1], (s * 0.385, 0.385, 0.09)], 0.008, IVORY, 6))
        parts.append(block((0.10, 0.012, 0.115), (s * 0.385, 0.232, 0.09), IVORY))
    # The stand: a rounded beam on two crossed pairs of legs
    parts.append(rod([(0, 0.98, -0.34), (0, 0.98, 0.34)], 0.13, CHALK * 0.9, 14))
    for z in (-0.27, 0.27):
        for s in (-1, 1):
            parts.append(rod([(s * 0.36, 0.0, z * 1.35), (s * 0.05, 0.95, z)], 0.028, CHALK * 0.9, 8))
        parts.append(rod([(-0.25, 0.34, z * 1.26), (0.25, 0.34, z * 1.26)], 0.018, CHALK * 0.9, 7))
    return join(parts)


def albatross():
    """In flight, 3.3 m from tip to tip, the bill toward +z. Its origin is in the breast."""
    s = 1.0

    def body(p):
        d = chain(p, bend([(0, 0.0, -0.46), (0, 0.0, -0.18), (0, -0.01, 0.12), (0, 0.045, 0.36), (0, 0.085, 0.47)], 4), np.interp(np.linspace(0, 1, 17), [0, 0.25, 0.5, 0.62, 0.8, 1], [0.03, 0.115, 0.145, 0.13, 0.08, 0.064]), 0.04)
        d = smin(d, ball(p, (0, 0.10, 0.52), (0.062, 0.062, 0.085)), 0.03)
        bill = chain(p, [(0, 0.092, 0.58), (0, 0.082, 0.68), (0, 0.072, 0.735), (0, 0.042, 0.752)], [0.026, 0.018, 0.017, 0.007], 0.012, (0.8, 1, 1))
        d = smin(d, bill, 0.012)
        for q in (-1, 1):
            d = cut(d, ball(p, (q * 0.05, 0.118, 0.555), (0.012, 0.010, 0.012)), 0.006)
            d = cut(d, bar(p, (q * 0.02, 0.078, 0.59), (q * 0.016, 0.066, 0.70), 0.002, 0.002), 0.003)
        tail = ball(p, (0, -0.005, -0.53), (0.085, 0.012, 0.13))
        return smin(d, tail, 0.05)
    parts = [skin(body, (-0.25, -0.22, -0.72), (0.25, 0.24, 0.80), 0.0125, 4200, "#ffffff", 0.03, 0.5)]
    parts[0] = (parts[0][0], parts[0][1], parts[0][2] * CHALK * 1.05, *parts[0][3:])
    # Each wing is a skin of feathers from the shoulder, up to the elbow and out to the tip
    along = np.linspace(0, 1, 34)
    for q in (-1, 1):
        x = np.interp(along, [0, 0.22, 0.5, 1], [0.06, 0.42, 0.92, 1.66])
        y = np.interp(along, [0, 0.22, 0.5, 0.8, 1], [0.05, 0.15, 0.17, 0.12, 0.03])
        front = np.interp(along, [0, 0.22, 0.5, 0.8, 1], [0.18, 0.22, 0.27, 0.12, -0.10])
        chord = np.interp(along, [0, 0.1, 0.5, 0.85, 1], [0.27, 0.27, 0.21, 0.13, 0.02])
        for face in (1, -1):
            rows = []
            for k in range(34):
                cs = np.linspace(0, 1, 13)
                thick = 0.030 * np.interp(along[k], [0, 1], [1.2, 0.15]) * np.sin(np.pi * np.clip(cs, 0, 1) ** 0.55)
                notch = 1 + 0.045 * np.sin(k * np.pi) + (0.05 if k % 2 else -0.02) * (along[k] > 0.12)
                feather = 0.0035 * np.sin(k * np.pi / 1 + np.pi / 2) * (cs > 0.35)
                rows.append([(q * x[k], y[k] + face * thick[j] - 0.10 * chord[k] * cs[j] ** 2 + face * feather[j], front[k] - chord[k] * cs[j] * (notch if j == 12 else 1)) for j in range(13)])
            shade = np.array([[CHALK * (1.05 if (k % 2) else 0.93) * (0.9 if face < 0 else 1) * (0.94 if j in (5, 9) else 1) for j in range(13)] for k in range(34)])
            w = grid_sheet(np.array(rows), shade)
            if np.mean(w[1][:, 1]) * face < 0:
                w = (w[0], -w[1], w[2], w[3], w[4][:, ::-1])
            parts.append(w)
        parts.append(rod([(q * 0.04, -0.10, -0.30), (q * 0.05, -0.105, -0.48)], 0.012, IVORY, 6))
        parts.append(rod([(q * 0.05, -0.105, -0.48), (q * 0.055, -0.10, -0.60)], 0.03, IVORY * 0.95, 7, 0.2))
    a = np.linspace(0, 2 * np.pi, 15)
    parts.append(rod(np.stack([0.078 * np.cos(a), 0.045 + 0.086 * np.sin(a), 0.385 - 0.02 * np.sin(a)], -1), 0.004, IVORY * 0.8, 5, cap=False))
    parts.append(block((0.10, 0.065, 0.006), (0, -0.075, 0.41), IVORY * 0.85))
    return join(parts)


def veil():
    """A bride's veil over nothing, 1.7 m high, with a circlet of small flowers."""
    a = np.linspace(0, 2 * np.pi, 97)
    rows = []
    for t in np.linspace(0, 1, 26):
        y = 1.70 - 0.012 - 1.66 * t ** 1.05
        r = 0.095 * np.sqrt(np.clip(t / 0.05, 0, 1)) + 0.02 * soft(0.05, 0.12, t) - 0.022 * np.exp(-((t - 0.15) / 0.03) ** 2) + 0.13 * soft(0.15, 0.30, t) + 0.16 * soft(0.35, 1.0, t)
        deep = 0.036 * soft(0.12, 0.55, t) + 0.012 * soft(0.7, 1, t)
        fold = np.sin(a * 11 + 1.3 * np.sin(a * 2 + t)) * 0.7 + np.sin(a * 19 + t * 2) * 0.35
        rr = r + deep * fold
        train = 0.34 * soft(0.62, 1.0, t) * np.clip(-np.sin(a), 0, 1) ** 1.5
        rows.append(np.stack([rr * np.cos(a) * 0.95, np.full_like(a, max(y, 0.016)) , (rr + train) * np.sin(a) * 0.85 - 0.0], -1))
    rows = np.array(rows)
    shade = np.array([[CHALK * (0.92 + 0.13 * np.sin(q * 11 + 1.3 * np.sin(q * 2 + t)) * soft(0.1, 0.5, t)) for q in a] for t in np.linspace(0, 1, 26)])
    cloth = grid_sheet(rows, shade)
    if np.sum(cloth[1] * (cloth[0] - [0, 0.8, 0])) < 0:
        cloth = (cloth[0], -cloth[1], cloth[2], cloth[3], cloth[4][:, ::-1])
    crown = []
    for q in np.linspace(0, 2 * np.pi, 16)[:-1]:
        crown.append(moved(flower(0.03, 5, 1), spin(90 - 25, 0, 0) @ np.eye(3), (0, 0, 0)))
        crown[-1] = moved(crown[-1], spin(0, 90 - np.degrees(q), 0), (0.112 * np.cos(q), 1.60, 0.10 * np.sin(q)))
    stand = join([rod([(0, 0.0, 0), (0, 1.52, 0)], 0.016, CHALK * 0.8, 8), turned([(0, 0.0), (0.17, 0.0), (0.17, 0.02), (0.03, 0.045), (0.0, 0.05)], CHALK * 0.85, 20), turned([(0, 1.50), (0.05, 1.505), (0.075, 1.56), (0.07, 1.63), (0.0, 1.67)], CHALK * 0.9, 16)])
    return cloth, join(crown), stand


def flower(size, petals, rings):
    """A japonica: rounded petals in rings, facing +y."""
    parts = []
    for ring in range(rings):
        open_ = 1 - ring / rings
        for k in range(petals - (ring > 1)):
            q = 2 * np.pi * (k + 0.5 * (ring % 2)) / (petals - (ring > 1)) + ring * 0.3
            rows = []
            for t in np.linspace(0, 1, 5):
                out = size * (0.12 + open_ * t * 0.95)
                up = size * (0.10 * ring + (0.75 - 0.6 * open_) * t + 0.30 * t * t * (1 - open_) - 0.12 * open_ * soft(0.7, 1, t))
                wide = size * (0.22 + 0.42 * open_) * np.sin(np.pi * (0.16 + 0.70 * t)) ** 0.7
                rows.append([(out, up + 0.35 * wide * v * v, wide * v) for v in (-1, -0.5, 0, 0.5, 1)])
            shade = np.array([[CHALK * (0.72 + 0.36 * t) for _ in range(5)] for t in np.linspace(0, 1, 5)])
            s = grid_sheet(np.array(rows), shade)
            if np.mean(s[1][:, 1]) < 0:
                s = (s[0], -s[1], s[2], s[3], s[4][:, ::-1])
            parts.append(moved(s, spin(0, -np.degrees(q), 0)))
    parts.append(moved(turned([(0, 0), (0.10, 0.10), (0.07, 0.3), (0, 0.36)], IVORY * 0.95, 8), None, (0, size * 0.18, 0), size))
    return join(parts)


def japonicas():
    """Seven in a tall white vase, with leaves as white as they are."""
    vase = turned([(0, 0.0), (0.055, 0.0), (0.06, 0.012), (0.045, 0.03), (0.085, 0.13), (0.095, 0.19), (0.06, 0.28), (0.042, 0.315), (0.058, 0.345), (0.052, 0.345), (0.036, 0.315), (0.0, 0.25)], CHALK * 1.02, 28)
    parts = [vase]
    heads = []
    for k in range(7):
        q = k * 2.4
        far = 0.05 + 0.035 * k ** 0.7 if k else 0.0
        top = np.array([far * 1.5 * np.cos(q), 0.60 - 0.028 * k + (0.03 if k % 2 else 0), far * 1.5 * np.sin(q)])
        parts.append(rod(bend([(0, 0.24, 0), (top[0] * 0.3, 0.42, top[2] * 0.3), top], 3), 0.005, CHALK * 0.8, 5))
        face = np.array([np.cos(q) * min(1, far * 7), 0.9, np.sin(q) * min(1, far * 7)])
        face /= np.linalg.norm(face)
        side = np.cross(face, [0.1, 0.2, 1]); side /= np.linalg.norm(side)
        heads.append((np.stack([side, face, np.cross(side, face)], -1), top))
        for j in range(2):
            w = q + 1.0 + j * 2.2
            root = top * np.array([0.5, 0, 0.5]) + np.array([0, 0.40 + 0.05 * j, 0])
            leaf = np.array([[(0.105 * t, 0.03 * np.sin(np.pi * t) - 0.02 * t + 0.012 * abs(v), 0.03 * np.sin(np.pi * min(t * 0.92 + 0.08, 1)) * v) for v in (-1, 0, 1)] for t in np.linspace(0, 1, 6)])
            s = grid_sheet(leaf, CHALK * 0.86)
            if np.mean(s[1][:, 1]) < 0:
                s = (s[0], -s[1], s[2], s[3], s[4][:, ::-1])
            parts.append(moved(s, spin(0, -np.degrees(w), 0), root))
    bloom = flower(0.062, 6, 4)
    parts += [moved(bloom, m, at) for m, at in heads[1:]]
    m, at = heads[0]
    return join(parts), moved(bloom, m, at)


def robe():
    """A white buffalo robe over a rail 1.7 m up: woolly in front, with the shape of the hide."""
    parts = []

    def hide(p):
        x, y, z = p.T
        wide = np.interp(y, [0.28, 0.42, 0.55, 0.9, 1.3, 1.5, 1.75], [0.28, 0.62, 0.52, 0.55, 0.60, 0.72, 0.66]) + 0.02 * np.sin(y * 23) + 0.015 * np.sin(y * 41 + 2)
        wave = 0.05 * np.sin(x * 5.5 + 0.7) * soft(1.6, 0.6, y)
        front = np.maximum(np.maximum(np.abs(z - 0.055 - wave) - 0.030, np.abs(x) - wide), np.maximum(0.28 + 0.06 * np.cos(x * 9) - y, y - 1.72))
        back = np.maximum(np.maximum(np.abs(z + 0.055) - 0.012, np.abs(x) - 0.64), np.maximum(1.15 - y, y - 1.72))
        over = np.maximum(np.abs(np.sqrt((y - 1.70) ** 2 + z * z) - 0.055) - 0.022, np.maximum(np.abs(x) - 0.66, 1.69 - y))
        d = smin(smin(front, back, 0.02), over, 0.02)
        curl = np.sin(x * 47 + 3 * np.sin(y * 13)) * np.sin(y * 52 + 3 * np.sin(x * 17)) + 0.6 * np.sin(x * 83 + y * 31) * np.sin(y * 77 - x * 20)
        return d - 0.013 * curl * soft(0.0, 0.05, z) - 0.012 * speckle(p, 9, 2) * soft(0.0, 0.05, z)
    s = skin(hide, (-0.85, 0.15, -0.16), (0.85, 1.85, 0.20), 0.0155, 9500, "#ffffff", 0.022, 0.6)
    s = (s[0], s[1], s[2] * WOOL, *s[3:])
    free = soft(1.6, 0.3, s[0][:, 1])
    cloth = (s[0], s[1], np.hstack([s[2], free[:, None]]), s[3], s[4])
    for x in (-0.95, 0.95):
        parts.append(rod([(x, 0, 0), (x, 1.80, 0)], 0.028, CHALK * 0.9, 9))
        parts.append(rod([(x, 0.02, -0.26), (x, 0.30, 0), (x, 0.02, 0.26)], 0.02, CHALK * 0.9, 7))
        parts.append(moved(turned([(0, 0), (0.035, 0.0), (0.042, 0.03), (0.02, 0.06), (0, 0.065)], CHALK, 12), None, (x, 1.79, 0)))
    parts.append(rod([(-1.0, 1.70, 0), (1.0, 1.70, 0)], 0.026, CHALK * 0.92, 10))
    return cloth, join(parts)


def colt():
    """A young foal of about a month, 1.05 m at the shoulder, looking back along itself. Faces +x."""
    def field(p):
        d = bar(p, (-0.27, 0.78, 0), (0.25, 0.80, 0), 0.135, 0.13, (1, 1, 0.82))
        d = smin(d, ball(p, (-0.31, 0.80, 0), (0.17, 0.17, 0.125)), 0.07)
        d = smin(d, ball(p, (0.27, 0.78, 0), (0.15, 0.18, 0.11)), 0.06)
        d = smin(d, chain(p, bend([(0.27, 0.85, 0), (0.38, 0.96, 0.015), (0.45, 1.06, 0.035), (0.485, 1.14, 0.055)], 3), np.linspace(0.125, 0.080, 10), 0.03, (1, 1, 0.75)), 0.06)
        d = smin(d, chain(p, [(0.48, 1.175, 0.055), (0.62, 1.085, 0.13), (0.725, 1.00, 0.19)], [0.078, 0.056, 0.046], 0.03), 0.03)
        d = smin(d, ball(p, (0.535, 1.115, 0.085), (0.080, 0.080, 0.062)), 0.03)
        for s in (-1, 1):
            ear = bar(p, (0.455 + 0.02 * s, 1.225, 0.045 + 0.04 * s), (0.435 + 0.035 * s, 1.335, 0.03 + 0.065 * s), 0.028, 0.012, (0.8, 1, 1))
            d = smin(d, ear, 0.014)
            d = cut(d, ball(p, (0.572 + 0.030 * s, 1.150, 0.108 + 0.052 * s), 0.012), 0.006)
            fore = chain(p, [(0.27, 0.72, 0.075 * s), (0.275 + 0.02 * s, 0.48, 0.075 * s), (0.27 + 0.03 * s, 0.24, 0.08 * s), (0.27 + 0.05 * s, 0.075, 0.085 * s)], [0.062, 0.036, 0.026, 0.024], 0.02)
            fore = smin(fore, ball(p, (0.273 + 0.02 * s, 0.47, 0.075 * s), (0.036, 0.045, 0.034)), 0.015)
            fore = smin(fore, bar(p, (0.27 + 0.05 * s, 0.075, 0.085 * s), (0.305 + 0.05 * s, 0.022, 0.085 * s), 0.026, 0.036), 0.012)
            hind = chain(p, [(-0.34, 0.74, 0.07 * s), (-0.30 + 0.02 * s, 0.56, 0.085 * s), (-0.42 - 0.03 * s, 0.40, 0.08 * s), (-0.39 - 0.04 * s, 0.20, 0.08 * s), (-0.375 - 0.05 * s, 0.075, 0.085 * s)], [0.10, 0.058, 0.034, 0.026, 0.024], 0.025)
            hind = smin(hind, bar(p, (-0.375 - 0.05 * s, 0.075, 0.085 * s), (-0.34 - 0.05 * s, 0.022, 0.085 * s), 0.026, 0.036), 0.012)
            d = smin(smin(d, fore, 0.035), hind, 0.04)
        d = np.maximum(d, 0.0 - p[:, 1])
        mane = chain(p, bend([(0.235, 0.975, 0), (0.32, 1.065, 0.01), (0.385, 1.16, 0.03), (0.44, 1.25, 0.045)], 3), np.interp(np.linspace(0, 1, 10), [0, 0.5, 1], [0.02, 0.036, 0.022]), 0.02, (1, 1, 0.42))
        d = smin(d, mane + 0.0025 * np.sin(p[:, 1] * 150 + p[:, 0] * 60), 0.012) # A short brush of a mane
        d = smin(d, chain(p, bend([(-0.44, 0.88, 0), (-0.53, 0.84, 0.01), (-0.57, 0.70, 0.02), (-0.55, 0.55, 0.02)], 3), np.interp(np.linspace(0, 1, 10), [0, 0.5, 1], [0.022, 0.032, 0.012]), 0.02), 0.02)
        return d + 0.0014 * speckle(p, 70, 5)
    s = skin(field, (-0.68, -0.01, -0.22), (0.80, 1.50, 0.32), 0.0145, 8000, "#ffffff", 0.03, 0.5)
    base = block((1.15, 0.05, 0.46), (-0.05, -0.025, 0), CHALK * 0.9)
    return join([(s[0], s[1], s[2] * CHALK, *s[3:]), base])


def chair():
    """An armchair all of fleece."""
    def field(p):
        x, y, z = p.T
        def cushion(at, size, r):
            q = np.abs(p - np.array(at)) - np.array(size) + r
            return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
        d = cushion((0, 0.27, 0.02), (0.36, 0.16, 0.36), 0.10)
        lean = p.copy(); lean[:, 2] = z + 0.22 * (y - 0.4)
        q = np.abs(lean - np.array((0, 0.66, -0.30))) - np.array((0.40, 0.42, 0.10)) + 0.095
        d = smin(d, np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - 0.095, 0.06)
        for s in (-1, 1):
            d = smin(d, cushion((s * 0.40, 0.36, 0.0), (0.10, 0.25, 0.37), 0.095), 0.03)
        curl = np.sin(x * 61 + 4 * np.sin(y * 19 + z * 9)) * np.sin(y * 66 + z * 20 + 3 * np.sin(x * 23)) * np.sin(z * 63 + 3 * np.sin(x * 21)) 
        return d - 0.008 * curl - 0.006 * speckle(p, 34, 7)
    s = skin(field, (-0.56, 0.05, -0.62), (0.56, 1.16, 0.46), 0.0165, 7000, "#ffffff", 0.025, 0.6)
    feet = [rod([(x, 0, z), (x, 0.14, z)], [0.02, 0.028], CHALK * 0.85, 8) for x in (-0.36, 0.36) for z in (-0.30, 0.28)]
    return join([(s[0], s[1], s[2] * WOOL, *s[3:]), *feet])


def basin():
    """The basin of the milky sea: a shallow bowl of marble, 2.7 m across and 0.62 m high."""
    return turned([(0.0, 0.0), (0.62, 0.0), (0.62, 0.0), (0.64, 0.05), (0.52, 0.09), (0.46, 0.15), (0.52, 0.24), (0.9, 0.36), (1.25, 0.47), (1.34, 0.56), (1.355, 0.60), (1.335, 0.625), (1.29, 0.625), (1.262, 0.60), (1.25, 0.54), (1.1, 0.47), (0.0, 0.44)], CHALK * 1.02, 64)


def sea():
    """The sea in it: a disc of rings that its shader lifts into waves."""
    a = np.linspace(0, 2 * np.pi, 72, endpoint=False)
    rows = np.array([[(r * np.cos(q), 0.0, r * np.sin(q)) for q in a] for r in np.linspace(0.02, 1.262, 26)])
    s = grid_sheet(rows, CHALK, closed=True)
    return (s[0], np.tile([0.0, 1.0, 0.0], (len(s[0]), 1)), *s[2:]) if s[1][0][1] > 0 else (s[0], np.tile([0.0, 1.0, 0.0], (len(s[0]), 1)), s[2], s[3], s[4][:, ::-1])


def furniture():
    lectern = join([turned([(0, 0), (0.24, 0), (0.24, 0.03), (0.10, 0.07), (0.05, 0.12), (0.045, 0.5), (0.065, 0.54), (0.045, 0.58), (0.04, 1.0), (0.0, 1.0)], CHALK * 0.92, 24),
                    moved(block((0.66, 0.03, 0.46), (0, 0, 0), CHALK * 0.96), spin(24, 0, 0), (0, 1.05, 0)), moved(block((0.66, 0.045, 0.02), (0, 0.03, 0.225), CHALK * 0.96), spin(24, 0, 0), (0, 1.05, 0))])
    easel = join([rod([(-0.42, 0, 0.12), (-0.05, 2.0, -0.14)], 0.02, CHALK * 0.9, 6), rod([(0.42, 0, 0.12), (0.05, 2.0, -0.14)], 0.02, CHALK * 0.9, 6), rod([(0, 0, -0.75), (0, 1.9, -0.16)], 0.02, CHALK * 0.9, 6),
                  moved(block((1.0, 0.035, 0.09), (0, 0, 0), CHALK * 0.94), spin(-7, 0, 0), (0, 0.80, 0.055)), block((0.62, 0.03, 0.03), (0, 0.45, 0.06), CHALK * 0.9)])
    table = turned([(0, 0), (0.17, 0), (0.17, 0.02), (0.05, 0.05), (0.032, 0.12), (0.032, 0.50), (0.06, 0.545), (0.27, 0.555), (0.28, 0.57), (0.28, 0.585), (0.27, 0.595), (0.0, 0.595)], CHALK, 32)
    stand = turned([(0, 0), (0.2, 0), (0.2, 0.05), (0.17, 0.08), (0.15, 0.12), (0.135, 0.80), (0.15, 0.86), (0.19, 0.89), (0.20, 0.93), (0.20, 0.95), (0.0, 0.95)], CHALK * 1.03, 28)
    staff = join([rod([(0, 0, 0), (0, 4.6, 0)], [0.04, 0.026], CHALK * 0.95, 10), turned([(0, 0), (0.24, 0), (0.24, 0.06), (0.09, 0.12), (0.06, 0.25), (0.0, 0.25)], CHALK * 0.95, 20), turned([(0, 4.6), (0.05, 4.61), (0.055, 4.65), (0.03, 4.70), (0, 4.71)], CHALK, 14),
                  rod([(0.062, 1.05, 0.0), (0.045, 4.5, 0)], 0.005, CHALK * 0.8, 5), rod([(0.062, 1.05, 0.05), (0.045, 4.5, 0.03)], 0.005, CHALK * 0.8, 5), rod([(0.0, 1.0, 0.09), (0.05, 1.05, 0.05), (0.06, 1.14, 0.03)], 0.012, CHALK * 0.8, 6)])
    bowl = join([turned([(0, 0), (0.06, 0), (0.065, 0.012), (0.13, 0.05), (0.15, 0.085), (0.143, 0.088), (0.12, 0.055), (0.0, 0.03)], CHALK, 28), *[moved(pebble(), spin(rng.uniform(0, 180), rng.uniform(0, 180)), (r * np.cos(q), 0.055 + 0.02 * (r < 0.05), r * np.sin(q)), rng.uniform(0.8, 1.2)) for r, q in [(0.0, 0), *[(0.05, k * 1.2) for k in range(5)], *[(0.092, k * 0.72 + 0.3) for k in range(9)]]]])
    return lectern, easel, table, stand, staff, bowl


def pebble():
    return moved(turned([(0.0, -0.5), (0.35, -0.38), (0.5, 0.0), (0.35, 0.36), (0.0, 0.5)], SALT, 9), None, (0, 0, 0), (0.036, 0.02, 0.028))


def hills():
    """What stands in the snow globe: three of the White Hills, 6 cm high, and their snow."""
    xs = np.linspace(-1, 1, 33)
    x, z = np.meshgrid(xs, xs)
    r = np.sqrt(x * x + z * z)
    h = sum(a * np.clip(1 - np.hypot(x - cx, z - cz) / w, 0, 1) ** 1.15 for a, cx, cz, w in ((0.85, -0.1, -0.1, 0.8), (0.55, 0.45, 0.1, 0.5), (0.5, -0.55, 0.15, 0.45), (0.3, 0.1, 0.5, 0.4)))
    h = h * (1 + 0.16 * np.sin(np.arctan2(z + 0.1, x + 0.1) * 9 + r * 4)) * np.clip((1 - r) / 0.12, 0, 1)
    shade = CHALK[None, None] * (0.72 + 0.5 * h)[..., None]
    s = grid_sheet(np.stack([x * 0.048 / np.maximum(1, r / 1.0), h * 0.058, z * 0.048 / np.maximum(1, r / 1.0)], -1), shade)
    if np.mean(s[1][:, 1]) < 0:
        s = (s[0], -s[1], s[2], s[3], s[4][:, ::-1])
    foot = turned([(0, -0.045), (0.052, -0.045), (0.054, -0.038), (0.045, -0.03), (0.046, -0.010), (0.050, 0.0), (0.0, 0.0)], CHALK * 0.95, 28)
    return s, foot


def paw():
    """A polar bear's print, pressed into the salt: a raised edge around a dark hollow, 0.3 m long."""
    xs = np.linspace(-0.2, 0.2, 31)
    x, z = np.meshgrid(xs, xs)
    d = np.minimum(np.hypot(x / 0.125, (z - 0.05) / 0.075) - 1, np.hypot(x / 0.10, (z - 0.075) / 0.07) - 1) * 0.08
    for k in range(5):
        a = -0.62 + 0.31 * k
        d = np.minimum(d, (np.hypot((x - 0.145 * np.sin(a)) / 0.024, (z + 0.095 * np.cos(a) - 0.01) / 0.032) - 1) * 0.028)
        d = np.minimum(d, np.hypot(x - 0.165 * np.sin(a), z + 0.150 * np.cos(a) - 0.012) - 0.006)
    fade = soft(0.2, 0.14, np.hypot(x, z))
    y = (0.016 * np.exp(-((d - 0.012) / 0.014) ** 2) + 0.001) * fade
    dark = np.clip(1 - soft(-0.02, 0.008, d) * 1.0, 0, 1)
    s = grid_sheet(np.stack([x, y, z], -1), (CHALK[None, None] * (1 - 0.55 * dark)[..., None]))
    if np.mean(s[1][:, 1]) < 0:
        s = (s[0], -s[1], s[2], s[3], s[4][:, ::-1])
    keep = [q for q in s[4] if fade.reshape(-1)[q].max() > 0.05]
    return s[0], s[1], s[2], s[3], np.array(keep, np.uint32)


def flag():
    """A white flag, its hoist at x = 0. Alpha is how freely a point flies."""
    xs, ys = np.linspace(0, 1.35, 22), np.linspace(-0.42, 0.42, 9)
    s = grid_sheet(np.array([[(x, y, 0) for x in xs] for y in ys]), CHALK * 1.03)
    return s[0], s[1], np.hstack([s[2], (s[0][:, :1] / 1.35)]), s[3], s[4]


def music_box():
    """Walnut-sized works under a lid: the box, and the comb and drum inside it."""
    case = join([block((0.20, 0.012, 0.14), (0, 0.006, 0), CHALK), block((0.20, 0.07, 0.010), (0, 0.045, 0.065), CHALK), block((0.20, 0.07, 0.010), (0, 0.045, -0.065), CHALK), block((0.010, 0.07, 0.12), (0.095, 0.045, 0), CHALK), block((0.010, 0.07, 0.12), (-0.095, 0.045, 0), CHALK),
                 *[block((0.0065, 0.004, 0.045 - 0.0012 * k), (-0.055 + 0.0088 * k, 0.05, 0.026), IVORY * (0.9 if k % 2 else 1)) for k in range(13)]])
    pins = [moved(block((0.0025, 0.004, 0.0025), (0, 0, 0), IVORY * 0.7), spin(np.degrees(q), 0, 0), (-0.055 + 0.0088 * rng.integers(13), 0.0215 * np.cos(q), 0.0215 * np.sin(q))) for q in np.linspace(0, 6.1, 44)]
    drum = join([rod([(-0.065, 0, 0), (0.065, 0, 0)], 0.02, IVORY * 0.9, 18), *pins])
    return case, drum


def drifts():
    """Salt blown into the corners, and two blocks of it to sit on."""
    xs, zs = np.linspace(WEST + 0.05, EAST - 0.05, 90), np.linspace(NORTH + 0.05, SOUTH - 0.05, 76)
    x, z = np.meshgrid(xs, zs)
    h = np.zeros_like(x)
    for cx, cz, r, a in ((-5.6, -4.6, 2.0, 0.55), (5.6, -4.5, 1.7, 0.42), (5.6, 4.7, 1.5, 0.35), (-5.7, 4.7, 1.6, 0.40), (0.2, -4.9, 1.5, 0.16), (5.8, 0.4, 1.4, 0.14)):
        d = np.hypot(x - cx, z - cz) / r
        h += a * np.clip(1 - d, 0, 1) ** 1.8 * (1 + 0.12 * np.sin(x * 7 + z * 5))
    s = grid_sheet(np.stack([x, h - 0.002 + 0.004 * np.sin(x * 23) * np.sin(z * 19) * (h > 0.01), z], -1), SALT)
    if np.mean(s[1][:, 1]) < 0:
        s = (s[0], -s[1], s[2], s[3], s[4][:, ::-1])
    t = s[4][(s[0][s[4]][:, :, 1].max(1) > 0.013)]
    used = np.unique(t)
    where = np.zeros(len(s[0]), np.uint32); where[used] = np.arange(len(used))
    return s[0][used], s[1][used], s[2][used], s[3][used], where[t]


def salt_block():
    def field(p):
        q = np.abs(p - np.array((0, 0.22, 0))) - np.array((0.25, 0.215, 0.20)) + 0.03
        d = np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - 0.03
        for way, far in (((1, 1, 0.3), 0.36), ((-1, 0.8, 1), 0.47), ((0.3, 1, -1), 0.40)):
            w = np.array(way) / np.linalg.norm(way)
            d = np.maximum(d, (p - np.array((0, 0.22, 0))) @ w - far * 0.88)
        d = smin(d, ball(p, (0, 0.47, 0), (0.2, 0.02, 0.16)) + 0.05, 0.01)
        return d + 0.004 * speckle(p, 30, 3) + 0.0025 * speckle(p, 90, 4)
    s = skin(field, (-0.3, -0.02, -0.26), (0.3, 0.5, 0.26), 0.0165, 1600, "#ffffff", 0.03, 0.4)
    return s[0], s[1], s[2] * SALT, s[3], s[4]


def make():
    from moby_bower_models import OUT
    cloth, crown, form = veil()
    hide, rail = robe()
    lectern, easel, table, stand, staff, bowl = furniture()
    flowers, loose = japonicas()
    white_hills, globe_foot = hills()
    case, drum = music_box()
    write(OUT / "bower_white.glb", {"shell": shell(), "drifts": drifts(), "saddle": saddle(), "albatross": albatross(), "veil": cloth, "crown": crown, "form": form, "japonicas": flowers, "bloom": loose, "robe": hide, "rail": rail,
                                    "colt": colt(), "chair": chair(), "basin": basin(), "sea": sea(), "lectern": lectern, "easel": easel, "table": table, "stand": stand, "staff": staff, "bowl": bowl, "pebble": pebble(),
                                    "hills": white_hills, "globe_foot": globe_foot, "paw": paw(), "flag": flag(), "music_case": case, "music_drum": drum, "salt": salt_block()})
