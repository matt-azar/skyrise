"""The Capitol on the Ides of March: Caesar's chair at the foot of Pompey's statue, the senators' benches,
and the portents of the night before. The still parts are here; what moves is in game/props/rome/capitol_*.gd.

The room is 15.8 by 9.75 m inside its walls and 7.05 m to the coffers. The chair faces south down its middle,
over a star in the floor and under the oculus, where the way between the two doors crosses.
"""
from rome_kit import *

RED_M, GREEN_M, GOLD_M, DARK_M = "rome_capitol_red", "rome_capitol_green", "rome_capitol_gold", "rome_capitol_dark"
W, E_, N, S = -7.9, 7.9, -14.85, -5.1 # The faces of the walls
CROSS = -8.35 # The middle of the star and of the oculus
DAIS, DAIS_FRONT = 0.36, -10.95
SPRING, SOFFIT = 6.25, 7.05 # Under the entablature, and under the coffers
OCULUS = 1.3
BANK_X, BANK_Z = 4.2, -12.25
ROWS = [(0.16, 0.0, 1.15), (0.52, 1.15, 2.35), (0.88, 2.35, 3.65)] # Height of the floor, front and back of each tier
PAPYRUS = "#d9c79c r0.95"


def slab(points, thick, x, y, z, mat, **k):
    """A cut-out lying flat, with its underside at y. Points are [x, z]."""
    h = max(p[1] for p in points)
    return prism(points, thick, x, y + thick / 2 - h / 2, z + h / 2, mat, turn=[90, 0, 0], **k)


def flat(w, d, x, z, mat, y=0.0, h=0.004):
    return b(w, h, d, x, y, z, mat)


# --- Columns

def tall_column(h=SPRING, r=0.31):
    parts = [s(0.92, 0.14, 0.92, 0, 0, 0, MARBLE), lathe([[0.44, 0], [0.46, 0.05], [0.43, 0.1], [0.37, 0.13], [0.36, 0.17], [0.4, 0.21], [0.39, 0.26], [0.33, 0.29], [0.33, 0.33]], 0, 0.14, 0, MARBLE, sides=28),
             slab(ngon(r, 18, 0.032), h - 1.13, 0, 0.45, 0, MARBLE), hit(0.6, h, 0.6, 0, 0, 0)]
    top = h - 0.68
    parts += [lathe([[r - 0.02, 0], [r + 0.035, 0.02], [r + 0.03, 0.055], [r - 0.035, 0.07], [r - 0.03, 0.3], [r + 0.02, 0.46], [r + 0.12, 0.58], [0, 0.58]], 0, top, 0, MARBLE, sides=28)]
    leaf = [[-0.075, 0], [-0.095, 0.1], [-0.07, 0.2], [-0.03, 0.27], [0.03, 0.27], [0.07, 0.2], [0.095, 0.1], [0.075, 0]]
    for ring, (y, off, out) in enumerate(((0.06, 0, 0.005), (0.24, 22.5, 0.02))):
        for i in range(8):
            a = math.radians(i * 45 + off)
            q = r + out
            parts += [prism(leaf, 0.035, math.sin(a) * q, top + y, math.cos(a) * q, MARBLE, turn=[13, i * 45 + off, 0]),
                      sph(0.11, 0.06, 0.08, math.sin(a) * (q + 0.055), top + y + 0.235, math.cos(a) * (q + 0.055), MARBLE, sides=8)]
    for i in range(4):
        a = math.radians(45 + i * 90)
        x, z = math.sin(a), math.cos(a)
        parts += [cyl(0.17, 0.07, x * 0.46, top + 0.4, z * 0.46, MARBLE), tube([[x * 0.3, top + 0.3, z * 0.3], [x * 0.38, top + 0.46, z * 0.38], [x * 0.5, top + 0.55, z * 0.5], [x * 0.54, top + 0.47, z * 0.54], [x * 0.47, top + 0.43, z * 0.47]], 0.035, MARBLE, sides=6)]
    parts += [b(0.9, 0.1, 0.9, 0, h - 0.1, 0, MARBLE, r=0.02), sph(0.13, 0.13, 0.13, 0, h - 0.13, 0.42, GOLD, sides=10)]
    return parts


# --- Walls

def on_wall(side, u, y, out, w, h, d, mat, **k):
    """A box w wide along a wall and d deep, with its back `out` from the wall's face."""
    q = out + d / 2
    if side in "ns":
        return b(w, h, d, u, y, N + q if side == "n" else S - q, mat, **k)
    return b(d, h, w, W + q if side == "w" else E_ - q, y, u, mat, **k)


def rosette(side, u, y, size=0.5):
    """A gilded wreath on dark marble."""
    def at(turn, far, out):
        v = u + math.cos(turn) * far
        x, z = {"n": (v, N + out), "s": (v, S - out), "w": (W + out, v), "e": (E_ - out, v)}[side]
        return [rn(x), rn(y + math.sin(turn) * far), rn(z)]
    parts = [tube([at(i / 24 * math.tau, size * f, 0.065) for i in range(25)], 0.011, GOLD, sides=5) for f in (0.4, 0.53)]
    for i in range(20): # Leaves, two by two, and a boss in the middle
        x, h, z = at(i / 20 * math.tau, size * (0.43 if i % 2 else 0.37), 0.07)
        parts.append(sph(*((0.1, 0.075, 0.04) if side in "ns" else (0.04, 0.075, 0.1)), x, h - 0.037, z, GOLD, sides=7))
    x, h, z = at(0, 0, 0.065)
    return parts + [sph(*((0.16, 0.16, 0.06) if side in "ns" else (0.06, 0.16, 0.16)), x, h - 0.08, z, GOLD, sides=12)]


def panel(side, u, w, low, high, face, frame=MARBLE):
    """A framed slab of colored marble."""
    t = 0.09
    return [on_wall(side, u, low, 0.0, w, high - low, 0.03, face), on_wall(side, u, low, 0.03, w, t, 0.025, frame), on_wall(side, u, high - t, 0.03, w, t, 0.025, frame),
            on_wall(side, u - w / 2 + t / 2, low + t, 0.03, t, high - low - 2 * t, 0.025, frame), on_wall(side, u + w / 2 - t / 2, low + t, 0.03, t, high - low - 2 * t, 0.025, frame)]


def run(side, a, c, piers, gap_=None, low_faces=(GREEN_M, GOLD_M), seen_from=0.0):
    """One wall between a and c, with pilasters at `piers` and panels between them."""
    parts = []
    spans = [(a, c)] if gap_ is None else [(a, gap_[0]), (gap_[1], c)]
    for u0, u1 in spans:
        mid, w = (u0 + u1) / 2, u1 - u0
        parts += [on_wall(side, mid, 0, 0, w, 0.36, 0.07, DARK_M), on_wall(side, mid, 0.36, 0, w, 0.06, 0.09, MARBLE)]
    parts += [on_wall(side, (a + c) / 2, 3.12, 0, c - a, 0.09, 0.08, MARBLE), on_wall(side, (a + c) / 2, 3.21, 0, c - a, 0.12, 0.13, MARBLE)]
    for u in piers:
        if gap_ is None or not gap_[0] - 0.2 < u < gap_[1] + 0.2:
            parts += [on_wall(side, u, 0.42, 0, 0.5, 2.7, 0.1, MARBLE), on_wall(side, u, 0, 0, 0.62, 0.42, 0.13, MARBLE)]
        parts += [on_wall(side, u, 3.33, 0, 0.5, 2.55, 0.1, MARBLE), on_wall(side, u, 5.88, 0, 0.6, 0.12, 0.16, MARBLE), on_wall(side, u, 6.0, 0, 0.72, 0.25, 0.22, MARBLE, r=0.03), on_wall(side, u, 6.02, 0.2, 0.2, 0.2, 0.05, GOLD, r=0.02)]
    edges = [a] + list(piers) + [c]
    for i, (u0, u1) in enumerate(zip(edges, edges[1:])):
        lo, hi = u0 + (0.25 if u0 in piers else 0), u1 - (0.25 if u1 in piers else 0)
        w, mid = hi - lo, (lo + hi) / 2
        if w < 0.45:
            continue
        crossed = gap_ is not None and lo < gap_[1] and hi > gap_[0]
        if not crossed:
            parts += panel(side, mid, w - 0.16, 0.55, 3.0, low_faces[i % len(low_faces)])
        parts += panel(side, mid, w - 0.16, 3.5, 6.05, (RED_M, DARK_M)[i % 2])
        if w > 1.2:
            parts += [on_wall(side, mid, 4.15, 0.03, 0.95, 1.25, 0.03, MARBLE, r=0.012)] + rosette(side, mid, 4.8, 0.8)
    return parts


def entablature():
    """Architrave, frieze and cornice round the room, stepping out over the columns."""
    parts = []
    for side, a, c in (("n", W, E_), ("s", W, E_), ("w", N, S), ("e", N, S)):
        mid, w = (a + c) / 2, c - a
        parts += [on_wall(side, mid, SPRING, 0, w, 0.13, 0.36, MARBLE), on_wall(side, mid, SPRING + 0.13, 0, w, 0.07, 0.4, MARBLE), on_wall(side, mid, SPRING + 0.2, 0, w, 0.34, 0.35, RED_M),
                  on_wall(side, mid, SPRING + 0.54, 0, w, 0.08, 0.42, MARBLE), on_wall(side, mid, SPRING + 0.66, 0, w, 0.16, 0.62, MARBLE), on_wall(side, mid, SPRING + 0.62, 0, w, 0.04, 0.5, GOLD)]
        count = int(w / 0.3)
        parts += [on_wall(side, a + (i + 0.5) * w / count, SPRING + 0.56, 0.42, 0.13, 0.1, 0.12, MARBLE) for i in range(count)]
    for side, u in [("s", x) for x in SOUTH] + [("n", x) for x in NORTH]:
        parts += [on_wall(side, u, SPRING, 0, 0.8, 0.2, 0.98, MARBLE), on_wall(side, u, SPRING + 0.2, 0, 0.76, 0.34, 0.95, MARBLE), on_wall(side, u, SPRING + 0.54, 0, 0.9, 0.12, 1.03, MARBLE), on_wall(side, u, SPRING + 0.66, 0, 1.0, 0.14, 1.12, MARBLE)]
    return parts


SOUTH, NORTH = (-6.05, -1.9, 1.9, 6.05), (-2.4, 2.4)
GAP = (-9.52, -7.28) # The way through the west and east walls

walls = (run("n", W, E_, (-7.35, -4.2, 4.2, 7.35), low_faces=(RED_M, GREEN_M, GOLD_M, GREEN_M, RED_M)) + run("s", W, E_, (-7.55, 7.55), low_faces=(GREEN_M, GOLD_M, GREEN_M))
         + run("w", N, S, (-14.4, -12.1, -9.8, -7.0), GAP, (GOLD_M, GREEN_M, GOLD_M, GREEN_M, RED_M)) + run("e", N, S, (-14.4, -12.1, -9.8, -7.0), GAP, (GOLD_M, GREEN_M, GOLD_M, GREEN_M, RED_M)))
for _side in "we": # The door cases
    walls += [on_wall(_side, u, 0, 0, 0.2, 2.95, 0.12, DARK_M) for u in (GAP[0] - 0.02, GAP[1] + 0.02)] + [on_wall(_side, -8.4, 2.92, 0, 2.7, 0.2, 0.2, DARK_M)]


# --- The ceiling: coffers round an open eye

def coffers():
    """Built round the oculus. y 0 is the soffit."""
    nx, nz = 10, 6
    cx, cz = (E_ - W) / nx, (S - N) / nz
    x0, z0 = W, N - CROSS
    parts = []
    hole = lambda i, k: i in (4, 5) and k in (3, 4)
    for i in range(nx + 1):
        x = x0 + i * cx
        for k in range(nz):
            if not (i == 5 and k in (3, 4)):
                parts.append(b(0.32, 0.4, cz, x, 0, z0 + (k + 0.5) * cz, MARBLE))
    for k in range(nz + 1):
        for i in range(nx):
            if not (k == 4 and i in (4, 5)):
                parts.append(b(cx - 0.32, 0.4, 0.32, x0 + (i + 0.5) * cx, 0, z0 + k * cz, MARBLE))
    for i in range(nx):
        for k in range(nz):
            if hole(i, k):
                continue
            x, z = x0 + (i + 0.5) * cx, z0 + (k + 0.5) * cz
            w, d = cx - 0.32, cz - 0.32
            parts += [b(w, 0.12, 0.12, x, 0.16, z + q * (d / 2 - 0.06), MARBLE) for q in (-1, 1)] + [b(0.12, 0.12, d - 0.24, x + q * (w / 2 - 0.06), 0.16, z, MARBLE) for q in (-1, 1)]
            parts += [b(w, 0.03, d, x, 0.36, z, RED_M if (i + k) % 2 else DARK_M), lathe([[0, 0], [0.05, 0.02], [0.09, 0.07], [0.19, 0.05], [0.22, 0.1], [0.1, 0.16]], x, 0.22, z, GOLD, sides=10)]
    h = [cx, cz]
    for sx in (-1, 1):
        for sz in (-1, 1):
            parts.append(slab([[sx * OCULUS * math.cos(t), sz * OCULUS * math.sin(t)] for t in [math.pi / 2 * j / 12 for j in range(13)]] + [[0, sz * h[1]], [sx * h[0], sz * h[1]], [sx * h[0], 0]], 0.1, 0, 0.0, 0, MARBLE))
    parts += [lathe([[OCULUS, 0.66], [OCULUS, 0.0]], 0, 0, 0, MARBLE, sides=48), lathe([[OCULUS + 0.16, 0.05], [OCULUS + 0.16, -0.0], [OCULUS + 0.14, 0.0]], 0, -0.05, 0, GOLD, sides=48),
              lathe([[OCULUS, 0.05], [OCULUS, 0.0], [OCULUS + 0.16, 0.0], [OCULUS + 0.16, 0.05]], 0, -0.05, 0, GOLD, sides=48)]
    parts += [sph(0.09, 0.07, 0.09, (OCULUS + 0.32) * math.cos(i * math.tau / 24), -0.035, (OCULUS + 0.32) * math.sin(i * math.tau / 24), GOLD, sides=8) for i in range(24) if abs(math.cos(i * math.tau / 24)) * (OCULUS + 0.32) < cx - 0.18 and abs(math.sin(i * math.tau / 24)) * (OCULUS + 0.32) < cz - 0.18]
    return parts


# --- The floor

def paving():
    parts = [cyl(4.36, 0.006, 0, 0, CROSS, "rome_capitol_medallion")]
    x, z0, z1 = 3.95, -10.2, -6.5
    for w, mat, h in ((0.34, DARK_M, 0.003), (0.2, GOLD_M, 0.004)):
        parts += [flat(2 * x + w, w, 0, z, mat, h=h) for z in (z0, z1)] + [flat(w, z1 - z0 - w, q * x, (z0 + z1) / 2, mat, h=h) for q in (-1, 1)]
    for q in (-1, 1): # Red and green stone toward each door
        for i in range(3):
            parts += [slab([[-0.55, 0], [0, -0.75], [0.55, 0], [0, 0.75]], 0.004, q * (4.95 + i * 1.2), 0, -8.4, (RED_M, GREEN_M)[i % 2])]
        parts += [slab([[-0.4, 0], [0, -0.4], [0.4, 0], [0, 0.4]], 0.004, q * 3.05, 0, z, RED_M) for z in (-9.75, -6.95)]
    return parts


# --- Tiers of benches. The front faces +Z and x runs along the benches.

def bank():
    parts, seats = [], []
    for side in (-1, 1):
        mid = side * 1.45
        for i, (y, a, c) in enumerate(ROWS):
            parts += [s(2.0, y, c - a, mid, 0, -(a + c) / 2, MARBLE), b(2.0, 0.045, 0.05, mid, y - 0.045, -a + 0.015, MARBLE, r=0.012)]
            z = -(c - 0.23)
            parts += [s(1.9, 0.07, 0.46, mid, y + 0.38, z, MARBLE, r=0.02), s(1.82, 0.38, 0.32, mid, y, z - 0.02, MARBLE), *[b(0.13, 0.38, 0.4, mid + q * 0.86, y, z, DARK_M, r=0.015) for q in (-1, 1)]]
            for k in range(3):
                seats.append({"at": [rn(mid + (k - 1) * 0.63), rn(y + 0.46), rn(z)], "size": [0.62, rn(y + 0.5), 0.46]})
                if (i * 7 + k * 5 + side) % 4 != 0:
                    parts.append(b(0.5, 0.05, 0.4, mid + (k - 1) * 0.63, y + 0.45, z, ("#8d8470 r1", "#7b7263 r1", "#97885f r1")[(i + k) % 3], r=0.024))
    steps = 5
    for i in range(steps): # The way up the middle, a ramp underfoot
        h = 0.88 * (i + 1) / steps
        parts.append(b(0.9, h, 3.65 - i * 0.5, 0, 0, -(3.65 + i * 0.5) / 2, "rome_marble"))
        parts.append(b(0.9, 0.02, 0.05, 0, h - 0.02, -i * 0.5 + 0.012, DARK_M))
    rise, long = 0.88, 2.5
    tilt = math.atan2(rise, long)
    length = math.hypot(rise, long) + 0.1
    y, z = rise / 2 - 0.05 * math.cos(tilt), 0.5 - long / 2 - 0.05 * math.sin(tilt)
    parts += [hit(0.9, 0.1, length, 0, y - 0.05, z) | {"turn": [rn(math.degrees(tilt)), 0, 0]}, hit(0.9, 0.88, 1.6, 0, 0, -2.86)]
    side = [[-0.06, 0], [3.65, 0], [3.65, 1.75], [2.5, 1.75], [2.3, 1.62], [0.25, 0.92], [-0.06, 0.92]]
    for q in (-1, 1):
        parts += [prism(side, 0.16, q * 2.53, 0, 0, MARBLE, turn=[0, 90, 0]), *[hit(0.16, h, w, q * 2.53, 0, -m) for h, w, m in ((0.95, 1.3, 0.6), (1.4, 1.2, 1.8), (1.75, 1.3, 3.0))],
                  *[b(0.2, 0.05, w, q * 2.53, y, -m, DARK_M, turn=[t, 0, 0], r=0.015) for y, w, m, t in ((0.92, 0.34, 0.1, 0), (1.25, 2.17, 1.28, 18.85), (1.75, 1.2, 3.07, 0))]]
    return prop(parts, seats=seats)


PROPS = {
    "rome_capitol_column": prop(tall_column()),
    "rome_capitol_walls": prop(walls),
    "rome_capitol_entablature": prop(entablature()),
    "rome_capitol_coffers": prop(coffers()),
    "rome_capitol_paving": prop(paving()),
    "rome_capitol_bank": bank(),
}

# The dais, with Pompey on it. The origin is on the floor in the middle of its front edge.
_deep = DAIS_FRONT - N
PROPS["rome_capitol_dais"] = prop([
    s(5.8, DAIS, _deep, 0, 0, -_deep / 2, MARBLE), *[b(5.8 if i == 0 else 4.2, DAIS / 3 * (3 - i) - 0.0, 0.3 * i + 0.02, 0, 0, 0.15 * i, MARBLE) for i in (1, 2)], b(5.84, 0.05, 0.05, 0, DAIS - 0.05, 0.01, GOLD_M),
    *[b(4.24, 0.03, 0.03, 0, DAIS / 3 * (3 - i) - 0.03, 0.3 * i + 0.015, GOLD_M) for i in (1, 2)],
    hit(4.2, 0.1, 1.05, 0, 0.084, 0.431) | {"turn": [rn(math.degrees(math.atan2(DAIS, 0.9))), 0, 0]},
    # A border of colored stone, and a red slab for the chair
    flat(1.7, 1.15, 0, -0.78, RED_M, DAIS), flat(1.86, 1.31, 0, -0.78, GOLD_M, DAIS, 0.003), *[flat(1.3, 0.12, q * 2.05, -0.25, GREEN_M, DAIS) for q in (-1, 1)]])
PROPS["rome_capitol_pompey"] = prop([
    s(2.3, 1.5, 2.36, 0, 0, 0, MARBLE), b(2.46, 0.16, 2.5, 0, 0, 0, DARK_M, r=0.03), b(2.42, 0.1, 2.46, 0, 0.16, 0, MARBLE, r=0.04), b(2.44, 0.08, 2.48, 0, 1.36, 0, MARBLE, r=0.03), b(2.52, 0.09, 2.54, 0, 1.44, 0, MARBLE, r=0.03),
    b(1.8, 0.74, 0.03, 0, 0.42, 1.18, DARK_M), b(1.92, 0.06, 0.05, 0, 0.36, 1.19, GOLD, r=0.02), b(1.92, 0.06, 0.05, 0, 1.16, 1.19, GOLD, r=0.02), *[b(0.06, 0.8, 0.05, q * 0.93, 0.39, 1.19, GOLD, r=0.02) for q in (-1, 1)], hit(1.4, 3.6, 1.4, 0, 1.5, 0)],
    models=[{"scene": "res://art/models/rome_standing/rome_standing.glb", "at": [0.06, 1.52, -0.08], "scale": 2.0}])


# --- The chair

def chair():
    parts = []
    ivory = "#d9cba8 r0.45"
    for z in (-0.2, 0.2): # Crossed legs, curved like horns
        for q in (-1, 1):
            parts.append(tube([[q * 0.36, 0.0, z], [q * 0.33, 0.05, z], [q * 0.2, 0.15, z], [0, 0.27, z], [-q * 0.24, 0.36, z], [-q * 0.34, 0.45, z], [-q * 0.36, 0.52, z]], 0.026, GOLD, sides=10))
            parts += [sph(0.09, 0.05, 0.11, q * 0.37, 0, z, GOLD, sides=10), sph(0.075, 0.075, 0.075, q * 0.36, 0.5, z, GOLD, sides=10)]
        parts += [sph(0.11, 0.11, 0.07, 0, 0.215, z, GOLD, sides=14), sph(0.05, 0.05, 0.04, 0, 0.245, z + (0.035 if z > 0 else -0.035), CRIMSON, sides=10)]
    parts += [tube([[0, 0.27, -0.2], [0, 0.27, 0.2]], 0.018, GOLD), *[b(0.05, 0.045, 0.46, q * 0.35, 0.47, 0, ivory, r=0.014) for q in (-1, 1)], *[tube([[q * 0.36, 0.535, -0.2], [q * 0.38, 0.72, -0.2], [q * 0.37, 0.76, 0.0], [q * 0.38, 0.71, 0.2], [q * 0.36, 0.535, 0.2]], 0.018, GOLD, sides=8) for q in (-1, 1)],
              b(0.68, 0.03, 0.4, 0, 0.47, 0, ivory, r=0.01), b(0.64, 0.07, 0.4, 0, 0.5, 0, CRIMSON, r=0.034), hit(0.76, 0.56, 0.46, 0, 0, 0)]
    return parts


PROPS["rome_capitol_chair"] = prop(chair(), script="rome/capitol_chair")
PROPS["rome_capitol_mantle"] = prop([], script="rome/capitol_mantle")
PROPS["rome_capitol_blades"] = prop([], script="rome/capitol_blades")
PROPS["rome_capitol_stain"] = prop([], script="rome/capitol_stain")
PROPS["rome_capitol_basin"] = prop([
    lathe([[0, 0], [0.13, 0], [0.12, 0.03], [0.05, 0.07], [0.045, 0.3], [0.09, 0.38], [0.24, 0.45], [0.28, 0.54], [0.29, 0.56], [0.27, 0.56], [0.22, 0.48], [0, 0.46]], 0, 0, 0, BRONZE, sides=28), hit(0.42, 0.55, 0.42, 0, 0, 0)], script="rome/capitol_basin")


# --- The oculus and its shutters

PROPS["rome_capitol_oculus"] = prop([], script="rome/capitol_oculus")
PROPS["rome_capitol_star"] = prop([], script="rome/capitol_star")


# --- The bronze door, and what is behind it. The front faces +Z; the wall is at z = 0.

def portal():
    parts = [*[s(0.42, 3.1, 0.6, q * 1.06, 0, 0.3, MARBLE) for q in (-1, 1)], b(2.7, 0.14, 0.72, 0, 3.1, 0.34, MARBLE), b(2.5, 0.34, 0.62, 0, 3.24, 0.31, RED_M), b(2.8, 0.1, 0.78, 0, 3.58, 0.37, MARBLE), b(2.9, 0.07, 0.84, 0, 3.68, 0.4, MARBLE),
             prism([[-1.45, 0], [1.45, 0], [0, 0.62]], 0.56, 0, 3.75, 0.28, MARBLE), *[b(1.62, 0.09, 0.8, q * 0.74, 4.0, 0.38, MARBLE, turn=[0, 0, -q * 23.2]) for q in (-1, 1)], hit(2.6, 1.2, 0.5, 0, 3.1, 0.25),
             b(1.72, 3.0, 0.03, 0, 0, 0.02, DARKWOOD), hit(1.7, 3.1, 0.42, 0, 0, 0.21), b(1.72, 0.1, 0.56, 0, 3.0, 0.3, MARBLE), b(1.7, 0.05, 0.6, 0, 0, 0.3, DARK_M),
             *[on_leaf for q in (-1, 1) for on_leaf in (b(0.2, 0.5, 0.03, q * 1.06, 0.35, 0.6, GOLD_M), b(0.2, 1.9, 0.03, q * 1.06, 1.0, 0.6, RED_M))]]
    import random
    dice = random.Random(3)
    for y in (0.62, 1.2, 1.78, 2.36): # Shelves, all full
        parts.append(b(1.64, 0.03, 0.36, 0, y, 0.21, DARKWOOD))
    for shelf in (0.05, 0.65, 1.23, 1.81, 2.39):
        room_ = 0.54
        for row in range(6):
            for i in range(17):
                r = dice.uniform(0.036, 0.044)
                x, y = -0.77 + i * 0.094 + (row % 2) * 0.04, shelf + row * 0.084
                if y + 0.09 < shelf + room_ and x < 0.8:
                    z = 0.36 + dice.uniform(-0.05, 0.04)
                    parts.append(cyl(r * 2, 0.02, x, y + r - 0.01, z, dice.choice((PAPYRUS, "#cdb888 r0.95", "#e0d2ac r0.95")), turn=[90, 0, 0]))
                    if dice.random() < 0.2:
                        parts.append(cyl(0.016, 0.05, x, y + r - 0.025, z + 0.03, WAX, turn=[90, 0, 0]))
        parts.append(b(1.62, room_ - 0.05, 0.02, 0, shelf, 0.27, "#6d5c3c r1"))
    return parts


PROPS["rome_capitol_door"] = prop(portal(), script="rome/capitol_door")


# --- Business

def scrolls(x, y, z, count, yaw=0, long=0.26):
    parts = []
    for i in range(count):
        row = 0 if i < (count + 1) // 2 + (count > 3) else 1
        k = i if row == 0 else i - ((count + 1) // 2 + (count > 3)) + 0.5
        a = math.radians(yaw)
        off = (k - count / 4) * 0.055
        parts += [cyl(0.05, long, x + off * math.cos(a), y + 0.025 + row * 0.044 - long / 2, z - off * math.sin(a), (PAPYRUS, "#cdb888 r0.95")[i % 2], turn=[90, yaw, 0])]
        parts += [cyl(0.052, 0.02, x + off * math.cos(a), y + 0.025 + row * 0.044 - 0.01, z - off * math.sin(a), WAX, turn=[90, yaw, 0])] if i % 3 == 0 else []
    return parts


def desk(w, d=0.72):
    """A marble table on two carved ends."""
    return [s(w, 0.07, d, 0, 0.73, 0, MARBLE, r=0.02), *[s(0.14, 0.73, d - 0.12, q * (w / 2 - 0.22), 0, 0, DARK_M, r=0.02) for q in (-1, 1)], *[b(0.2, 0.08, d - 0.04, q * (w / 2 - 0.22), 0, 0, MARBLE, r=0.02) for q in (-1, 1)],
            *[b(0.18, 0.06, d - 0.06, q * (w / 2 - 0.22), 0.67, 0, MARBLE, r=0.02) for q in (-1, 1)]]


PROPS["rome_capitol_desk"] = prop([
    *desk(1.9), *scrolls(-0.68, 0.8, -0.1, 7, 12), *scrolls(0.75, 0.8, -0.2, 3, -20),
    # Ink, pens and a pile of wax tablets
    lathe([[0, 0], [0.035, 0], [0.04, 0.03], [0.022, 0.05], [0.024, 0.056], [0.016, 0.05], [0, 0.04]], 0.38, 0.8, -0.2, CLAY, sides=14), tube([[0.4, 0.8, -0.21], [0.47, 0.97, -0.26]], 0.004, STRAW, sides=5),
    *[b(0.24, 0.018, 0.17, -0.02 + 0.02 * i, 0.8 + i * 0.02, -0.24, (WOOD, DARKWOOD)[i % 2], turn=[0, i * 9 - 8, 0], r=0.005) for i in range(4)], b(0.19, 0.003, 0.12, 0.04, 0.88, -0.24, "#2a2320 r0.4", turn=[0, 19, 0])])
PROPS["rome_capitol_vote"] = prop([*desk(1.8, 0.8), b(1.0, 0.03, 0.42, 0, 0.8, 0.16, DARKWOOD, r=0.01), *[b(1.0, 0.045, 0.02, 0, 0.8, 0.16 + q * 0.21, DARKWOOD) for q in (-1, 1)], *[b(0.02, 0.045, 0.42, q * 0.5, 0.8, 0.16, DARKWOOD) for q in (-1, 1)],
                                   *[lathe([[0, 0], [0.06, 0], [0.065, 0.015], [0.11, 0.05], [0.125, 0.075], [0.118, 0.075], [0.09, 0.045], [0, 0.03]], q * 0.7, 0.8, 0.12, BRONZE, sides=20) for q in (-1, 1)]], script="rome/capitol_vote")
PROPS["rome_capitol_lectern"] = prop([b(0.5, 0.1, 0.44, 0, 0, 0, MARBLE, r=0.02), lathe([[0.12, 0], [0.1, 0.06], [0.065, 0.12], [0.06, 0.6], [0.09, 0.7], [0.14, 0.78], [0, 0.78]], 0, 0.1, 0, BRONZE, sides=18), b(0.66, 0.035, 0.5, 0, 0.92, 0.0, DARKWOOD, turn=[24, 0, 0], r=0.01),
                                      b(0.66, 0.04, 0.03, 0, 0.83, 0.235, DARKWOOD, turn=[24, 0, 0], r=0.008), hit(0.5, 0.8, 0.44, 0, 0, 0),
                                      # A raised edge round the desk, a brass lip, a block under it and rings on the stem.
                                      *[b(0.026, 0.03, 0.48, q * 0.318, 0.938, 0.002, WOOD, turn=[24, 0, 0], r=0.01) for q in (-1, 1)],
                                      b(0.66, 0.03, 0.028, 0, 1.029, -0.229, WOOD, turn=[24, 0, 0], r=0.01), b(0.6, 0.014, 0.012, 0, 0.86, 0.24, BRONZE, turn=[24, 0, 0], r=0.004),
                                      b(0.3, 0.05, 0.3, 0, 0.87, 0.0, DARKWOOD, turn=[24, 0, 0], r=0.012),
                                      *[lathe([[w, 0], [w + 0.022, 0.015], [w, 0.03]], 0, y, 0, GOLD, sides=18) for w, y in ((0.085, 0.17), (0.064, 0.66))]])
for _book in ("register", "portents", "record"): # Paper is a scene of its own: a Document is not a solid thing.
    PROPS["rome_capitol_" + _book] = {"scene": f"res://game/props/rome/capitol_{_book}.tscn", "boxes": []}
PROPS["rome_capitol_rest"] = prop([b(1.66, 1.02, 0.17, 0, 0, -0.045, DARKWOOD, r=0.01), b(1.76, 0.07, 0.08, 0, 1.0, 0.03, WOOD, r=0.015), b(1.76, 0.07, 0.08, 0, -0.05, 0.03, WOOD, r=0.015), *[b(1.56, 0.03, 0.05, 0, y, 0.05, WOOD, r=0.01) for y in (0.42, 0.88)]], script="rome/capitol_rest")
PROPS["rome_capitol_capsa"] = prop([cyl(0.3, 0.36, 0, 0, 0, "#5a3a22 r0.75", solid=True), cyl(0.31, 0.03, 0, 0.02, 0, BRONZE), cyl(0.31, 0.03, 0, 0.3, 0, BRONZE), *[tube([[0.152 * math.cos(a), 0.05, 0.152 * math.sin(a)], [0.152 * math.cos(a), 0.31, 0.152 * math.sin(a)]], 0.008, DARKWOOD, sides=5) for a in (0.4, 2.7, 4.4)],
    # Stitching round the hoops, their studs, a strap with its buckle and a loop to carry it by.
    *[tube([[0.152 * math.cos(math.tau * i / 24), y, 0.152 * math.sin(math.tau * i / 24)] for i in range(25)], 0.0022, "#c9a870 r0.9", sides=4) for y in (0.012, 0.062, 0.292, 0.342)],
    *[sph(0.016, 0.016, 0.016, 0.156 * math.cos(math.tau * i / 10), y, 0.156 * math.sin(math.tau * i / 10), GOLD, sides=8) for i in range(10) for y in (0.027, 0.307)],
    b(0.04, 0.3, 0.008, 0, 0.04, 0.153, DARKWOOD), tube([[-0.024, 0.19, 0.162], [0.024, 0.19, 0.162], [0.024, 0.235, 0.162], [-0.024, 0.235, 0.162], [-0.024, 0.19, 0.162]], 0.005, GOLD, sides=6), cyl(0.006, 0.05, 0, 0.19, 0.163, GOLD),
    tube([[-0.155, 0.3, 0], [-0.21, 0.27, 0], [-0.222, 0.19, 0], [-0.2, 0.1, 0], [-0.155, 0.07, 0]], 0.011, DARKWOOD, sides=6)], script="rome/capitol_capsa")


# --- Portents

PROPS["rome_capitol_lion"] = prop([], script="rome/capitol_lion")
PROPS["rome_capitol_clock"] = prop([
    s(0.72, 0.5, 0.5, 0, 0, 0.27, DARK_M, r=0.02), b(0.8, 0.06, 0.56, 0, 0.48, 0.29, MARBLE, r=0.02), lathe([[0.2, 0], [0.22, 0.03], [0.21, 0.06], [0.21, 0.62], [0.225, 0.64], [0.225, 0.68], [0.19, 0.68]], 0, 0.54, 0.3, BRONZE, sides=28), cyl(0.38, 0.01, 0, 1.18, 0.3, "#26363c r0.05"), hit(0.5, 0.8, 0.5, 0, 0.5, 0.27),
    b(0.98, 1.3, 0.1, 0, 1.28, 0.06, MARBLE, r=0.02), *[lathe([[0.05, 0], [0.04, 0.05], [0.04, 0.95], [0.055, 1.0], [0.055, 1.05]], q * 0.46, 1.3, 0.13, GOLD_M, sides=14) for q in (-1, 1)], b(1.12, 0.08, 0.26, 0, 2.36, 0.12, MARBLE, r=0.02), prism([[-0.56, 0], [0.56, 0], [0.3, 0.13], [-0.3, 0.13]], 0.2, 0, 2.44, 0.11, MARBLE),
    tube([[0.46, 2.36, 0.2], [0.46, 1.44, 0.2], [0.42, 1.38, 0.22], [0.14, 1.36, 0.3], [0.07, 1.33, 0.3], [0.05, 1.24, 0.3]], 0.016, BRONZE)], script="rome/capitol_clock")
PROPS["rome_capitol_pedestal"] = prop([*plinth(0.42, 0.95, 0.42, DARK_M)])
PROPS["rome_capitol_hand"] = prop([], script="rome/capitol_hand")
PROPS["rome_capitol_lantern"] = prop([
    cyl(0.44, 0.03, 0, 0, 0, BRONZE), *[tube([[0.24 * math.cos(a), 0, 0.24 * math.sin(a)], [0.24 * math.cos(a), 0.62, 0.24 * math.sin(a)], [0.0, 0.8, 0.0]], 0.009, BRONZE, sides=6) for a in (0.785, 2.356, 3.927, 5.498)],
    tube([[0.07 * math.cos(a), 0.83 + 0.07 * math.sin(a), 0] for a in [i / 12 * math.tau for i in range(13)]], 0.009, BRONZE, sides=6)], script="rome/capitol_lantern")


# --- Clutter

PROPS["rome_capitol_litter"] = prop([*scrolls(0, 0, 0, 3, 35), *scrolls(0.42, 0, 0.2, 1, -60), b(0.24, 0.018, 0.17, -0.34, 0, 0.12, WOOD, turn=[0, 24, 0], r=0.005), b(0.19, 0.003, 0.12, -0.34, 0.018, 0.12, "#2a2320 r0.4", turn=[0, 24, 0])])


def place():
    q = lambda id, kind, *a, **k: P("capitol_" + id, "rome_capitol_" + kind, *a, **k)
    d = lambda id, text, x, z, yaw, y, **k: P("capitol_" + id, "document", x, z, yaw, y, text="rome_capitol/" + text, **k)
    props = [q("walls", "walls", 0, 0), q("entablature", "entablature", 0, 0), q("coffers", "coffers", 0, CROSS, 0, SOFFIT), q("paving", "paving", 0, 0),
             *[q(f"column_s{i}", "column", x, -5.65, 180) for i, x in enumerate(SOUTH)], *[q(f"column_n{i}", "column", x, -14.35, 0) for i, x in enumerate(NORTH)],
             q("bank_west", "bank", -BANK_X, BANK_Z, 90), q("bank_east", "bank", BANK_X, BANK_Z, -90), q("dais", "dais", 0, DAIS_FRONT), q("pompey", "pompey", 0, -13.62, 0, DAIS),
             P("capitol_pompey_name", "rome_letters", 0, -12.415, 0, DAIS + 0.78, text="CN POMPEIVS MAGNVS", height=0.135, material=GOLD, spacing=0.06, depth=0.012, font="serif_bold")]
    props += [carve("capitol_frieze_north", 0, N + 0.35, 0, SPRING + 0.37, "SENATVS  POPVLVSQVE  ROMANVS", 0.24, 0, GOLD, depth=0.02), carve("capitol_frieze_south", 0, S - 0.35, 180, SPRING + 0.37, "WHAT  IS  NOW  AMISS", 0.24, 0, GOLD, depth=0.02),
              carve("capitol_petitions", 0, S - 0.62, 180, 3.41, "PETITIONES", 0.2, 0, GOLD, depth=0.015)]
    # Caesar's place
    props += [q("chair", "chair", 0, -11.75, 0, DAIS), q("mantle", "mantle", 1.72, -11.85, 0, DAIS), q("blades", "blades", 0, -11.13, 0, DAIS), q("stain", "stain", -0.62, -12.44, 0, DAIS), q("basin", "basin", -2.35, -11.75, 0, DAIS)]
    # The sky
    props += [q("oculus", "oculus", 0, CROSS, 0, SOFFIT), q("star", "star", 0, CROSS)]
    # South side: the door, the vote, the clerk, the clock and the daggers
    props += [q("door", "door", 0, S, 180), q("vote", "vote", -3.98, -5.72, 180), q("desk", "desk", 3.98, -6.12, 180), P("capitol_clerk_stool", "rome_stool", 3.98, -5.5, 180),
              q("record", "record", 3.98, -6.22, 180, 0.803), q("clock", "clock", W, -6.15, 90), q("rest", "rest", E_ - 0.13, -6.15, -90, 1.0),
              P("capitol_desk_lamp", "rome_oil_lamp", 3.28, -6.12, 150, 0.8), P("capitol_vote_lamp", "rome_oil_lamp", -4.72, -5.55, 200, 0.8)]
    # The two books, and the wonders
    props += [q("lectern_west", "lectern", -3.55, -14.3), q("portents", "portents", -3.55, -14.3), q("lectern_east", "lectern", 3.55, -14.3), q("register", "register", 3.55, -14.3),
              P("capitol_lamp_west", "rome_lamp_stand", -3.02, -14.55), P("capitol_lamp_east", "rome_lamp_stand", 3.02, -14.55), q("lion", "lion", 0, 0),
              q("hand_pedestal", "pedestal", 2.45, -13.1, 0, DAIS), q("hand", "hand", 2.45, -13.1, 0, DAIS + 0.95), q("lantern_pedestal", "pedestal", -2.45, -13.1, 0, DAIS), q("lantern", "lantern", -2.45, -13.1, 0, DAIS + 0.95)]
    # Scroll cases, and papers left on the benches
    row = lambda i: ROWS[i][0]
    props += [q("capsa_brutus", "capsa", -4.55, -10.35, 60, row(0), holds="dagger"), q("capsa_cinna", "capsa", 4.6, -14.0, -40, row(0), holds="scroll", text="rome_capitol/cinna"), q("capsa_clerk", "capsa", 5.2, -5.6, 200, 0, holds="scroll", text="rome_capitol/absent"),
              q("litter_west", "litter", -6.15, -13.6, 90, row(1) + 0.46), q("litter_east", "litter", 7.45, -10.6, -90, row(2) + 0.46), q("litter_floor", "litter", 4.4, -5.6, 100, 0)]
    props += [d("order", "order", -5.12, -13.5, 84, row(0) + 0.503), d("seating", "seating", 5.12, -10.9, -97, row(0) + 0.503), d("roll", "roll", 4.6, -6.08, 170, 0.806), d("drains", "drains", 7.48, -13.0, -80, row(2) + 0.503),
              d("clock_card", "clock", W + 0.07, -5.45, 90, 1.5, standing=True, fixed=True), d("rest_card", "rest", E_ - 0.07, -6.15, -90, 0.72, standing=True, fixed=True), d("vote_card", "vote", -2.95, S - 0.07, 180, 1.45, standing=True, fixed=True)]
    # Torches on the columns and high on the side walls
    lights = []
    flames = [(x, -5.65 - 0.33, 180, 2.35) for x in SOUTH] + [(x, -14.35 + 0.33, 0, 2.9) for x in NORTH] + [(W + 0.1, z, 90, 3.6) for z in (-14.4, -12.1, -9.8)] + [(E_ - 0.1, z, -90, 3.6) for z in (-14.4, -12.1, -9.8)]
    for i, (x, z, yaw, y) in enumerate(flames):
        props.append(P(f"capitol_torch_{i}", "rome_torch", x, z, yaw, y))
        a = math.radians(yaw)
        if i not in (6, 9):
            lights.append(glow(f"capitol_glow_{i}", x + math.sin(a) * 0.4, z + math.cos(a) * 0.4, y + 0.45, 0.95, 5.5))
    lights += [glow("capitol_glow_books_west", -3.4, -13.9, 1.75, 0.5, 3.0), glow("capitol_glow_books_east", 3.4, -13.9, 1.75, 0.5, 3.0),
               glow("capitol_glow_pompey", 0, -11.6, 3.4, 0.5, 5.0, "#ffd0a0"), Lt("capitol_eye", 0, CROSS, 6.6, (0.3, 0.3), 5.0, 8.5, MOON, panel=False, spot=24, pitch=-90)]
    return {"rooms": on(1, room("capitol_room", [-8, -15, 8, -5], MOSAIC, SKY, 7.75)), "props": on(1, *[{k: v for k, v in p.items() if k != "storey"} for p in props]), "lights": on(1, *lights)}


def view(name, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "level": 32, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    view("west_door", -7.3, -8.4, -90, 2), view("south", 0, -6.4, 0, 6), view("from_chair", 0, -10.6, 180, 4, 2.0), view("up", -2.6, -7.2, -60, 40), view("vote", -3.98, -7.3, 180, -8), view("clerk", 3.98, -7.5, 180, -12), view("clock", -6.3, -6.5, 100, 2),
    view("rest", 6.5, -6.6, -70, -4), view("books_west", -3.55, -13.35, 0, -22), view("books_east", 3.55, -13.35, 0, -22), view("stain", -1.9, -11.3, -40, -35, 2.03), view("hand", 2.4, -12.1, 0, -14, 2.03), view("lantern", -2.4, -12.1, 0, -10, 2.03),
    view("lion", -5.0, -8.2, 45, -8), view("door", 0, -7.4, 180, 2), view("bank", 3.0, -9.6, -50, -2), view("top_seat", 7.5, -10.5, 70, -10, 2.1),
    view("sitting", 0, -10.8, 180, 0, station="Generated/Props/CapitolChair/Station", use=True), view("thunder", 0, -7.6, 0, 0, station="Generated/Props/CapitolStar/Station", use=True),
]
