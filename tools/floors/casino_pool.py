#!/usr/bin/env python3
"""The Oasis Deck and its pool on level 64, and the Porthole bar round the pool's glass on 63.

casino.py reads this. Scripts are in game/props/casino/pool_*.gd. The basin, the ledge round it
and the painted desert are written in the floor's own coordinates and stand at [0, 0].
Heights of the basin count from the floor of 63. LOW, HIGH and LAMPS in pool_water.gdshaderinc
follow the outline here.
"""
from casino_kit import *

PROPS = {}
TILE, SKY_PAINT, NAVY = "casino_pool_tile", "casino_pool_sky", "#0d2140 r0.3"
ADOBE, SAND, CANVAS_A, CANVAS_B = "#b06a4a r0.9", "#c9a06a r0.95", "#e9dcc0 r0.85", "#2a8f8a r0.85"
RATTAN, BAMBOO, SEAT = "#a87b45 r0.8", "#c79a52 r0.6", "#16666b r0.35"
TOP, WATER, LOW = 4.0, 3.9, 1.25 # The deck, the water and the bottom
PANE = (1.5, 3.3) # Bottom and top of the windows
WELL = (11.5, 0.0, 18.0, 10.0)


def add(id, boxes, **more):
    # Merging loses a turned or cut-out shape that comes before a box of the same material.
    PROPS["casino_pool_" + id] = prop(sorted(boxes, key=lambda q: q.get("shape", "box") not in ("box", "cylinder")), **more)


def flat(outline, y0, y1, mat):
    """A slab with this outline in [x, z], from y0 to y1. Its z values must be above 0."""
    far = max(p[1] for p in outline)
    wide = 2 * max(abs(p[0]) for p in outline)
    return {"size": [rn(wide), rn(far), rn(y1 - y0)], "at": [0, rn((y0 + y1) / 2 - rn(far) / 2), rn(rn(far) / 2)], "material": mat, "turn": [90, 0, 0],
            "solid": False, "shape": "prism", "points": [[rn(p[0]), rn(p[1])] for p in outline]}


def flat_at(outline, x, z, y0, y1, mat):
    """The same for a small piece round its own middle: outline values may be below 0."""
    low = min(p[1] for p in outline)
    q = flat([[p[0], p[1] - low + 0.0001] for p in outline], y0, y1, mat)
    q["at"][0], q["at"][2] = rn(x), rn(q["at"][2] + z + low)
    return q


# --- The pool's outline, a kidney

def side_at(z):
    d = (z - 5.0) / 4.65
    if abs(d) >= 1:
        return None
    middle, half = 14.5 + 0.9 * (1 - 2 * d * d), 2.3 * (1 - abs(d) ** 2.6) ** 0.42
    return middle - half, middle + half


def outline(count=52):
    zs = [5.0 - 4.65 * math.cos(math.pi * i / 400) for i in range(401)]
    left = [[(side_at(z) or (13.6, 13.6))[0], z] for z in zs]
    right = [[(side_at(z) or (13.6, 13.6))[1], z] for z in zs]
    path = left + right[-2:0:-1] # From the north tip down the west side, and back up the east.
    path.append(path[0])
    far = [0.0]
    for a, c in zip(path, path[1:]):
        far.append(far[-1] + math.dist(a, c))
    out, j = [], 0
    for i in range(count):
        want = far[-1] * i / count
        while far[j + 1] < want:
            j += 1
        t = (want - far[j]) / (far[j + 1] - far[j])
        out.append([path[j][k] + (path[j + 1][k] - path[j][k]) * t for k in (0, 1)])
    return out


RIM = outline()
N = len(RIM)


def normal(i):
    a, c = RIM[(i - 1) % N], RIM[(i + 1) % N]
    dx, dz = c[0] - a[0], c[1] - a[1]
    long = math.hypot(dx, dz)
    return -dz / long, dx / long # Out of the pool, as the outline runs west side first


def off(i, d):
    i %= N
    n = normal(i)
    return [RIM[i][0] + n[0] * d, RIM[i][1] + n[1] * d]


def band(first, last, a, c):
    """The strip between two distances from the outline, over the sides first to last."""
    return [off(i, a) for i in range(first, last + 1)] + [off(i, c) for i in range(last, first - 1, -1)]


def run(test):
    """The longest row of sides whose middle passes a test, as (first, last corner)."""
    good = [test((RIM[i][0] + RIM[(i + 1) % N][0]) / 2, (RIM[i][1] + RIM[(i + 1) % N][1]) / 2) for i in range(N)]
    best = (0, 0)
    for i in range(N):
        j = 0
        while j < N and good[(i + j) % N]:
            j += 1
        if j > best[1] - best[0]:
            best = (i, i + j)
    return best


WINDOWS = [run(lambda x, z: x < 14.4 and 3.1 < z < 6.7), run(lambda x, z: z > 7.75), run(lambda x, z: x > 15 and 2.9 < z < 6.7)]
CLAM, HEART = (13.25, 8.35), (14.35, 7.1) # Where the mermaid rests, and the middle of the comet on the bottom


def basin():
    q = []
    glass = sorted((a % N, a % N + c - a) for a, c in WINDOWS)
    # The wall, solid between the windows. Tile inside, navy outside.
    here = glass[-1][1] - N
    solid = []
    for a, c in glass:
        solid.append((here, a))
        here = c
    for a, c in solid + glass:
        for y0, y1 in (((0, TOP - 0.002),) if (a, c) in solid else ((0, PANE[0]), (PANE[1], TOP - 0.002))):
            q += [flat(band(a, c, 0, 0.06), max(y0, LOW - 0.1), y1, TILE), flat(band(a, c, 0.06, 0.3), y0, y1, NAVY)]
    for a, c in glass: # Frames of brass, and a thin bar at each corner of the glass
        for y in PANE:
            q.append(flat(band(a, c, 0.10, 0.335), y - 0.025, y + 0.025, BRASS))
        for i in range(a, c + 1):
            x, z = off(i, 0.24)
            q.append(cyl(0.05 if i not in (a, c) else 0.09, PANE[1] - PANE[0], x, PANE[0], z, BRASS))
    q += [flat(RIM, LOW - 0.12, LOW, TILE)]
    # Steps at the north end
    for i in range(7):
        top, front = 3.76 - 0.19 * i, 0.95 + 0.32 * i
        shape = [p for p in RIM if p[1] < front - 0.02]
        a, c = side_at(front)
        first = [p for p in RIM[1:N // 2] if p[1] < front - 0.02]
        last = [p for p in RIM[N // 2:] if p[1] < front - 0.02]
        shape = [RIM[0]] + first + [[a, front], [c, front]] + last
        q.append(flat(shape, max(LOW, top - 0.5) if i < 6 else LOW, top, TILE))
        q.append(b(c - a, 0.01, 0.035, (a + c) / 2, top - 0.004, front - 0.03, "#ecdcb6 r0.4"))
        q.append(hit(c - a, top - 0.22 - LOW, 0.32 if i else 0.9, (a + c) / 2, LOW, front - (0.16 if i else 0.45)))
    rise, long = 1.38, 2.24
    deg, slope = math.degrees(math.atan2(rise, long)), math.hypot(rise, long)
    mid = 0.62 + long / 2, 4.004 - rise / 2
    q.append({**hit(2.3, 0.2, slope, 13.95, mid[1] - 0.1 - 0.1 * math.cos(math.radians(deg)), mid[0] - 0.1 * math.sin(math.radians(deg))), "turn": [rn(deg), 0, 0]})
    q += [tube([[0, 0, 0], [0, 0.9, 0.02], [0, 0.94, 0.12], [0, 0.0, 1.5], [0, -0.5, 1.62], [0, -1.2, 1.62]], 0.022, BRASS, 14.0, TOP, 0.72)]
    # What the player bumps into: the wall, the bottom and the deck round the pool.
    for i in range(N):
        a, c = off(i, 0.16), off(i + 1, 0.16)
        q.append({**hit(math.dist(a, c) + 0.06, TOP, 0.28, (a[0] + c[0]) / 2, 0, (a[1] + c[1]) / 2), "turn": [0, rn(-math.degrees(math.atan2(c[1] - a[1], c[0] - a[0]))), 0]})
    q.append(hit(5.4, 0.3, 9.5, 15.05, LOW - 0.3, 5.0))
    zs = [0, 0.35, 0.42, 0.55, 0.75, 1.0, 1.4] + [1.9 + 0.62 * i for i in range(11)] + [8.6, 9.0, 9.25, 9.45, 9.58, 9.65, 10]
    for z0, z1 in zip(zs, zs[1:]):
        inside = [s for s in (side_at(z0 + (z1 - z0) * k / 6) for k in range(7)) if s]
        if not inside or z0 < 0.35 or z1 > 9.65:
            q.append(hit(6.5, 0.24, z1 - z0, 14.75, 3.76, (z0 + z1) / 2))
            continue
        a, c = min(s[0] for s in inside) - 0.02, max(s[1] for s in inside) + 0.02
        q += [hit(a - 11.5, 0.24, z1 - z0, (a + 11.5) / 2, 3.76, (z0 + z1) / 2), hit(18 - c, 0.24, z1 - z0, (c + 18) / 2, 3.76, (z0 + z1) / 2)]
    # The deck itself, and the bar's ceiling under it, in quarters so that no piece has a hole
    W, NN, E, S = WELL[0] - 0.02, WELL[1] - 0.02, WELL[2] + 0.02, WELL[3] + 0.02 # A little under the floor beside it, to leave no crack
    tips = off(0, 0.12), off(N // 2, 0.12)
    wide = [off(i, 0.12) for i in range(N)] # Its edge is out of sight under the coping.
    west, east = wide[:N // 2 + 1], wide[N // 2:] + [wide[0]]
    for side, x in ((west, W), (east[::-1], E)):
        for cut in (0,):
            shape = [[tips[0][0], NN + 0.0001]] + side + [[tips[1][0], S], [x, S], [x, NN + 0.0001]]
            q += [flat(shape, 3.80, TOP - 0.001, TERRAZZO), flat(shape, 3.745, 3.80, CEILING)]
    for a, c in ((0, N // 2), (N // 2, N)): # Coping
        q += [flat(band(a, c, -0.015, 0.26), TOP - 0.05, TOP + 0.004, "#ecdcb6 r0.45"), flat(band(a, c, 0.26, 0.34), TOP - 0.01, TOP + 0.003, TURQUOISE)]
    q.append(tube([[p[0], 0.03, p[1]] for p in [off(i, -0.012) for i in range(N + 1)]], 0.03, "#ecdcb6 r0.35", 0, TOP - 0.055, 0, sides=8))
    # Skirting and a rail for feet
    q += [flat(band(a, c, 0.3, 0.33), 0, 0.12, BRASS) for a, c in ((0, N // 2), (N // 2, N))]
    q += [flat(band(a, c, 0.3, 0.315), 3.42, 3.47, BRASS) for a, c in ((0, N // 2), (N // 2, N))]
    return q


def ledge():
    """The shelf for drinks that runs round under the glass, with a gap for the mermaid's panel."""
    q = []
    south = min(range(N), key=lambda i: math.dist(RIM[i], (13.62, 9.65)))
    first, last = run(lambda x, z: z > 2.7)
    for a, c in ((first, south - 2), (south + 2, last)):
        q += [flat(band(a, c, 0.3, 0.68), 1.02, 1.06, WALNUT), flat(band(a, c, 0.68, 0.7), 1.0, 1.065, BRASS)]
        q += [flat(band(a, c, 0.3, 0.34), 0.88, 1.02, WALNUT)]
        for i in range(a, c, 2):
            m, o = off(i, 0.33), off(i, 0.62)
            q.append(tube([[m[0], 0, m[1]], [(m[0] + o[0]) / 2, 0.12, (m[1] + o[1]) / 2], [o[0], 0.22, o[1]]], 0.016, BRASS, 0, 0.8, 0))
        for i in range(a, c):
            p, r = off(i, 0.5), off(i + 1, 0.5)
            q.append({**hit(math.dist(p, r), 0.2, 0.36, (p[0] + r[0]) / 2, 0.86, (p[1] + r[1]) / 2), "turn": [0, rn(-math.degrees(math.atan2(r[1] - p[1], r[0] - p[0]))), 0]})
    return q


add("basin", basin(), script="casino/pool_basin")
add("ledge", ledge())


# --- The Porthole, level 63

def stool():
    return [lathe([[0.19, 0], [0.2, 0.012], [0.06, 0.035], [0.028, 0.07], [0.028, 0.5], [0.05, 0.56], [0.13, 0.62], [0.13, 0.64]], 0, 0, 0, BRASS, sides=16),
            lathe([[0.13, 0], [0.19, 0.01], [0.205, 0.05], [0.19, 0.095], [0.1, 0.11], [0, 0.112]], 0, 0.64, 0, SEAT, sides=20), hit(0.34, 0.7, 0.34, 0, 0, 0),
            tube([[0.15 * math.cos(a), 0.0, 0.15 * math.sin(a)] for a in [math.tau * i / 16 for i in range(17)]], 0.009, BRASS, 0, 0.26, 0, sides=6), cyl(0.3, 0.008, 0, 0.255, 0, BRASS)]


add("stool", stool(), seats=[{"at": [0, 0.75, 0], "size": [0.45, 1.0, 0.45]}])


def half_ring(a, c, start=0, stop=180, n=14):
    return arc(0, 0, c, start, stop, n) + arc(0, 0, a, stop, start, n)


def booth():
    """Half a circle of banquette round a table. Open toward -Z, where the glass is."""
    q = [flat_at(half_ring(0.86, 1.36), 0, 0, 0.1, 0.36, WALNUT), flat_at(half_ring(0.9, 1.36), 0, 0, 0, 0.1, INK), flat_at(half_ring(0.82, 1.22), 0, 0, 0.36, 0.47, SEAT)]
    for i in range(9): # The back, in padded channels
        a = math.radians(10 + 20 * i)
        q.append(b(0.45, 0.62, 0.13, 1.25 * math.cos(a), 0.42, 1.25 * math.sin(a), SEAT, r=0.055, turn=[0, rn(90 - math.degrees(a)), 0]))
    q += [flat_at(half_ring(1.2, 1.38), 0, 0, 1.04, 1.08, WALNUT), flat_at(half_ring(1.36, 1.385), 0, 0, 0.1, 1.05, WALNUT)]
    q += [cyl(0.86, 0.035, 0, 0.71, 0, "#0f3b46 r0.2", solid=True), cyl(0.89, 0.025, 0, 0.715, 0, BRASS), cyl(0.07, 0.7, 0, 0, 0, BRASS, solid=True), lathe([[0.26, 0], [0.26, 0.015], [0.05, 0.05], [0, 0.05]], 0, 0, 0, BRASS)]
    q += [hit(0.42, 0.45, 1.0, x, 0, 0.3) for x in (-1.12, 1.12)] + [hit(1.7, 0.45, 0.42, 0, 0, 1.12), hit(2.5, 1.05, 0.14, 0, 0, 1.33)]
    # A lamp made of a glass float in a net
    q += [cyl(0.09, 0.02, 0.0, 0.745, 0.0, BRASS), sph(0.13, 0.13, 0.13, 0, 0.765, 0, "#46c8c2 r0.2 g0.9", sides=14)]
    return q


add("booth", booth(), seats=[{"at": [rn(1.0 * math.cos(math.radians(a))), 0.47, rn(1.0 * math.sin(math.radians(a)))], "yaw": rn(270 - a), "size": [0.6, 1.0, 0.6]} for a in (28, 90, 152)])


def counter():
    """The bar, 7.2 m long, x from -3.6 to 3.6. Guests are at +Z."""
    q = [s(7.2, 1.0, 0.46, 0, 0, 0, "#12324a r0.4"), s(7.3, 0.05, 0.68, 0, 1.0, 0.04, WALNUT, r=0.02), b(7.32, 0.03, 0.70, 0, 1.005, 0.04, BRASS, r=0.012), b(7.2, 0.1, 0.5, 0, 0, 0, INK)]
    for i in range(24): # Ribs of bamboo
        q.append(cyl(0.05, 0.86, -3.45 + i * 0.3, 0.12, 0.235, BAMBOO))
    q += [tube([[-3.5, 0, 0], [3.5, 0, 0]], 0.02, BRASS, 0, 0.16, 0.36)] + [tube([[0, 0, 0], [0, 0, 0.13]], 0.013, BRASS, -3.3 + i * 1.1, 0.16, 0.23) for i in range(7)]
    for i in range(5): # Glowing portholes along the front
        x = -2.85 + i * 1.425
        q += [cyl(0.4, 0.03, x, 0.375, 0.262, BRASS, turn=[90, 0, 0]), cyl(0.31, 0.036, x, 0.372, 0.264, "#1d8f98 r0.3 g0.8", turn=[90, 0, 0])]
    for x in (-3.25, 3.3):
        q += [cyl(0.2, 0.02, x, 1.05, 0.12, "#0f3b46 r0.4")]
    return q


def back_bar():
    """Shelves of bottles behind the bar, under a roof of thatch. The front is +Z."""
    luck = __import__("random").Random(64)
    q = [s(7.0, 2.7, 0.06, 0, 0, -0.2, WALNUT), s(7.0, 0.92, 0.42, 0, 0, 0.0, "#12324a r0.4"), b(7.04, 0.04, 0.46, 0, 0.92, 0.0, WALNUT, r=0.015)]
    q += [b(6.6, 0.86, 0.012, 0, 1.2, -0.165, "#0d4a55 r0.3 g0.35")]
    for y in (1.36, 1.74):
        q += [b(6.6, 0.022, 0.2, 0, y, -0.07, BRASS)]
    for y in (0.96, 1.382, 1.762):
        x = -3.15
        while x < 3.2:
            if abs(x) > 0.5 or y < 1:
                r, h = luck.uniform(0.033, 0.045), luck.uniform(0.17, 0.25)
                color = luck.choice(["#2c7a4a r0.15", "#8a4a1c r0.15", "#c98f2e r0.15", "#d8d2bb r0.12", "#20607c r0.12", "#a33a2c r0.15", "#4b2c1c r0.15"])
                q.append(lathe([[r, 0], [r, h * 0.62], [r * 0.35, h * 0.8], [r * 0.35, h], [0, h]], x, y, -0.07 + luck.uniform(-0.02, 0.03), color, sides=10))
                if luck.random() < 0.6:
                    q.append(cyl(r * 2.06, h * 0.26, x, y + h * 0.18, q[-1]["at"][2], luck.choice([CREAM, CORAL, GOLD, TEAL])))
            x += luck.uniform(0.11, 0.2)
    for i in range(48): # Thatch
        x = -3.5 + i * 0.149
        q.append(b(0.16, 0.5 + luck.uniform(-0.06, 0.06), 0.03, x, 2.2 + luck.uniform(-0.02, 0.02), 0.33, luck.choice([RATTAN, "#b98d52 r0.9", "#94692f r0.9"]), turn=[-32, 0, luck.uniform(-6, 6)]))
    q += [tube([[-3.6, 0, 0], [3.6, 0, 0]], 0.045, BAMBOO, 0, 2.62, 0.18)] + [tube([[0, 0, 0], [0, 1.7, 0]], 0.035, BAMBOO, x, 0.95, 0.17) for x in (-3.42, 3.42)]
    return q


add("counter", counter())
add("back_bar", back_bar())
add("mixer", [b(0.5, 0.012, 0.3, 0, 0, 0.03, "#14302f r0.9", r=0.005), b(0.56, 0.02, 0.2, -0.78, 0, 0.0, WALNUT, r=0.008), b(0.34, 0.03, 0.22, 0.42, 0, 0.02, BRASS, r=0.01)], script="casino/pool_mixer")
add("console", [s(1.25, 0.86, 0.36, 0, 0, 0, "#12324a r0.35"), b(1.3, 0.09, 0.4, 0, 0, 0, INK), b(1.33, 0.05, 0.62, 0, 0.93, 0.0, WALNUT, r=0.02, turn=[17, 0, 0]), b(1.2, 0.02, 0.50, 0, 0.966, 0.0, "#c8d2cc r0.3 m0.5", r=0.008, turn=[17, 0, 0]), hit(1.3, 1.02, 0.5, 0, 0, 0)]
    + [b(0.04, 0.8, 0.02, x, 0.05, 0.185, BRASS) for x in (-0.6, -0.3, 0, 0.3, 0.6)], script="casino/pool_console")
add("mermaid", [], script="casino/pool_mermaid")
add("chip", [], script="casino/pool_chip")
add("floats", [q for i, (x, z, d, c) in enumerate(((-0.5, 0.1, 0.34, "#2fb5a8"), (0.05, -0.2, 0.26, "#e0a040"), (0.45, 0.2, 0.40, "#2a8fc0"), (0.1, 0.42, 0.2, "#d86a50"))) for q in
    (sph(d, d, d, x, -0.55 - i * 0.13 - d / 2, z, c + " r0.15 g0.9", sides=16), tube([[x, -0.55 - i * 0.13 + 1.2 + d / 2 - 0.02, z], [x * 0.5, 1.2, z * 0.5]], 0.005, RATTAN, 0, -1.2, 0, sides=5), cyl(0.05, 0.03, x, -0.57 - i * 0.13 + d / 2, z, BRASS))])


def port_light():
    """A brass porthole on a wall, with the sea behind it that isn't there."""
    q = [cyl(0.74, 0.06, 0, 0.37 - 0.03, 0.03, BRASS, turn=[90, 0, 0]), cyl(0.56, 0.07, 0, 0.37 - 0.035, 0.034, "#0f6d80 r0.2 g0.55", turn=[90, 0, 0]), cyl(0.36, 0.074, 0.02, 0.35 - 0.035, 0.034, "#2aa4ad r0.2 g0.6", turn=[90, 0, 0])]
    q += [cyl(0.045, 0.02, 0.325 * math.cos(a), 0.37 - 0.01 + 0.325 * math.sin(a), 0.066, "#e6c06a r0.3 m0.8", turn=[90, 0, 0]) for a in [math.tau * i / 10 for i in range(10)]]
    return q + [b(0.09, 0.14, 0.06, 0.41, 0.30, 0.04, BRASS, r=0.015)]


add("port_light", port_light())


# --- The deck, level 64

def desert():
    """The painted night: thin panels in front of the walls, rounded in the corners, and a sky."""
    q, h, r = [], 5.16, 1.5
    east, south, west = 19.80, 14.80, -7.86
    q += [b(east - r - (west + r), h, 0.02, (east + west) / 2, 0, south, SKY_PAINT), b(0.02, h, south - r + 4.9, east, 0, (south - r - 4.9) / 2, SKY_PAINT)]
    for z0, z1, y0 in ((1.42, 8.15, 0), (8.15, 9.85, 2.5), (9.85, south - r, 0)):
        q.append(b(0.02, h - y0, z1 - z0, west, y0, (z0 + z1) / 2, SKY_PAINT))
    for x0, x1 in ((-7.86, -2.45), (2.45, 8.0)):
        q.append(b(x1 - x0, h, 0.01, (x0 + x1) / 2, 0, 1.41, SKY_PAINT))
    q.append(b(0.01, h, 6.2, 8.115, 0, -1.85, SKY_PAINT))
    for cx, a0 in ((east - r, 0), (west + r, 90)):
        q.append(flat(arc(cx, south - r, r, a0, a0 + 90, 16) + arc(cx, south - r, r + 0.02, a0 + 90, a0, 16), 0, h, SKY_PAINT))
    q += [b(15.9, 0.02, 13.5, 0.05, h, 8.1, SKY_PAINT), b(11.85, 0.02, 19.75, 13.92, h, 4.95, SKY_PAINT)]
    # A bank of sand along the foot, which hides where the painting meets the floor
    q += [s(24.4, 0.16, 0.3, 5.97, 0, south - 0.17, ADOBE, r=0.05), s(0.3, 0.16, 18.0, east - 0.17, 0, 4.2, ADOBE, r=0.05)]
    for cx, a0 in ((east - r, 0), (west + r, 90)):
        q.append(flat(arc(cx, south - r, r - 0.02, a0, a0 + 90, 10) + arc(cx, south - r, r - 0.32, a0 + 90, a0, 10), 0, 0.16, ADOBE))
        q.append({**hit(2.0, 0.6, 0.3, cx + (0.75 if a0 == 0 else -0.75), 0, south - 0.75), "turn": [0, 45 if a0 == 0 else -45, 0]})
    return q


def adobe():
    """The low wall toward the sign yard, 6.6 m long, with stepped ends and a coping of tile."""
    q = [s(6.6, 0.8, 0.32, 0, 0, 0, ADOBE, r=0.06), b(6.64, 0.05, 0.38, 0, 0.79, 0, "#c8785a r0.7", r=0.02), s(0.5, 1.15, 0.42, -3.1, 0, 0, ADOBE, r=0.07), b(0.56, 0.05, 0.48, -3.1, 1.14, 0, "#c8785a r0.7", r=0.02)]
    q += [b(0.16, 0.16, 0.012, -2.4 + i * 0.6, 0.36, 0.163, (TURQUOISE, GOLD)[i % 2], turn=[0, 0, 45]) for i in range(9)]
    return q + [sph(0.24, 0.24, 0.24, -3.1, 1.19, 0, "#ffd9a0 r0.4 g1.6", sides=14)]


def lounger():
    q = [hit(0.62, 0.36, 1.2, 0, 0, 0.25), hit(0.62, 0.7, 0.5, 0, 0, -0.55)]
    for x in (-0.31, 0.31):
        q += [tube([[0, 0.34, 0.90], [0, 0.32, -0.28], [0, 0.82, -0.84]], 0.018, BRASS, x), tube([[0, 0.33, 0.62], [0, 0.0, 0.74]], 0.015, BRASS, x), tube([[0, 0.32, -0.2], [0, 0.0, -0.34]], 0.015, BRASS, x), tube([[0, 0.56, -0.56], [0, 0.0, -0.70]], 0.013, BRASS, x)]
    q += [tube([[-0.31, 0, 0], [0.31, 0, 0]], 0.016, BRASS, 0, y, z) for y, z in ((0.34, 0.9), (0.82, -0.84))]
    q += [b(0.6, 0.07, 0.38, 0, 0.32, 0.69 - i * 0.385, CANVAS_B if i % 2 else CANVAS_A, r=0.03) for i in range(3)]
    q += [b(0.6, 0.07, 0.37, 0, 0.40 + i * 0.235, -0.40 - i * 0.26, CANVAS_A if i % 2 else CANVAS_B, r=0.03, turn=[42, 0, 0]) for i in range(2)]
    return q + [b(0.42, 0.09, 0.2, 0, 0.77, -0.72, CORAL, r=0.04, turn=[42, 0, 0])]


def cabana():
    """A striped tent, 3 m by 2.2 m, open toward -Z. The curtains are the script's."""
    q = []
    for x in (-1.42, 1.42):
        for z in (-1.02, 1.02):
            q += [cyl(0.07, 2.3, x, 0, z, "#ecdcb6 r0.5", solid=True), sph(0.12, 0.12, 0.12, x, 2.86 if False else 2.28, z, GOLD, sides=10)]
    for i in range(10): # A roof of stripes that rises to a ridge, and a scalloped edge
        x = -1.35 + i * 0.3
        c = (CANVAS_A, CORAL)[i % 2]
        for side in (-1, 1):
            q.append(b(0.302, 0.015, 1.2, x, 2.47, side * 0.55, c, turn=[side * 21, 0, 0]))
            q.append(b(0.29, 0.2, 0.012, x, 2.08, side * 1.11, c)), q.append(cyl(0.29, 0.012, x, 2.074, side * 1.11, c, turn=[90, 0, 0]))
    for i in range(10):
        q.append(b(0.302, 2.2, 0.012, -1.35 + i * 0.3, 0.05, 1.0, (CANVAS_A, CORAL)[i % 2]))
    q += [prism([[-1.05, 0], [1.05, 0], [0, 0.42]], 0.012, x, 2.26, 0, CANVAS_A, turn=[0, 90, 0]) for x in (-1.45, 1.45)]
    q += [hit(3.0, 2.2, 0.08, 0, 0, 1.0), flat_at([[-1.5, -1.1], [1.5, -1.1], [1.5, 1.05], [-1.5, 1.05]], 0, 0, 0, 0.012, "#7e4b34 r0.8")]
    # A daybed across the back
    q += [s(2.3, 0.3, 0.85, 0, 0, 0.52, WALNUT, r=0.02), b(2.26, 0.16, 0.82, 0, 0.29, 0.52, "#1a6a6b r0.9", r=0.06), b(2.2, 0.4, 0.14, 0, 0.45, 0.88, "#1a6a6b r0.9", r=0.06)]
    q += [b(0.42, 0.36, 0.14, x, 0.45, 0.74, c, r=0.06, turn=[-14, t, 0]) for x, c, t in ((-0.85, GOLD, 8), (0.9, CORAL, -9), (0.42, CREAM, 4))]
    q += [sph(0.2, 0.26, 0.2, 0, 1.98, 0, "#ffcf8a r0.4 g1.4", sides=14), tube([[0, 0, 0], [0, 0.35, 0]], 0.006, BRASS, 0, 2.23, 0, sides=5)]
    return q


def table():
    return [cyl(0.5, 0.02, 0, 0.44, 0, "#1f7d7c r0.25", solid=True), cyl(0.52, 0.012, 0, 0.444, 0, BRASS), *splayed_legs(0.46, 0.46, 0.44, BRASS, INK, 7), hit(0.4, 0.44, 0.4, 0, 0, 0)]


def bench():
    """A quarter of the ring round the fire, between two angles from +X toward +Z."""
    q = [flat_at(half_ring(1.45, 1.85, 5, 85, 10), 0, 0, 0.0, 0.40, ADOBE), flat_at(half_ring(1.42, 1.88, 4, 86, 10), 0, 0, 0.40, 0.46, "#8d5038 r0.8")]
    for a in (25, 65):
        q.append(b(0.44, 0.06, 0.38, 1.65 * math.cos(math.radians(a)), 0.46, 1.65 * math.sin(math.radians(a)), (CANVAS_B, CORAL)[a == 65], r=0.028, turn=[0, 90 - a, 0]))
        q.append({**hit(0.6, 0.46, 0.4, 1.65 * math.cos(math.radians(a)), 0, 1.65 * math.sin(math.radians(a))), "turn": [0, 90 - a, 0]})
    return q


def fire():
    luck = __import__("random").Random(5)
    q = [hit(1.15, 0.42, 1.15, 0, 0, 0), lathe([[0.5, 0], [0.62, 0.02], [0.66, 0.36], [0.6, 0.42], [0.5, 0.42], [0.44, 0.3], [0, 0.28]], 0, 0, 0, ADOBE, sides=24)]
    q += [tube([[-0.3, 0.02, 0], [0.3, 0.1, 0]], 0.04, "#2a1c14 r0.95", 0, 0.29, 0, sides=7) | {"turn": [0, rn(luck.uniform(0, 180)), 0]} for i in range(5)]
    return q + [sph(luck.uniform(0.07, 0.12), 0.06, 0.09, 0.4 * math.cos(a), 0.28, 0.4 * math.sin(a), "#4a4038 r0.95", sides=8) for a in [math.tau * i / 12 for i in range(12)]] \
        + [b(0.11, 0.004, 0.11, 0.56 * math.cos(a), 0.421, 0.56 * math.sin(a), (TURQUOISE, GOLD)[i % 2], turn=[0, rn(-math.degrees(a)), 0]) for i, a in enumerate([math.tau * i / 16 for i in range(16)])]


def cactus(tall, arms, bloom=None):
    """A saguaro in a round pot."""
    green = "#3d6b45 r0.8"
    def rib(h, r):
        return [[r * 0.8, 0], [r, 0.08], [r, h - r], [r * 0.8, h - r * 0.4], [0, h]]
    q = [lathe([[0.2, 0], [0.27, 0.3], [0.29, 0.31], [0.29, 0.36], [0.25, 0.36], [0.24, 0.32], [0, 0.32]], 0, 0, 0, ADOBE), hit(0.45, tall * 0.9, 0.45, 0, 0, 0), cyl(0.5, 0.01, 0, 0.32, 0, SAND), lathe(rib(tall, 0.12), 0, 0.3, 0, green, sides=12)]
    for side, at, up in arms:
        q += [tube([[side * 0.08, 0, 0], [side * 0.22, 0.02, 0], [side * 0.29, 0.1, 0], [side * 0.3, 0.2, 0]], 0.075, green, 0, at, 0, sides=10), lathe(rib(up, 0.078), side * 0.3, at + 0.15, 0, green, sides=10)]
        if bloom:
            q += [sph(0.07, 0.05, 0.07, side * 0.3 + 0.05 * math.cos(k * 2.1), at + 0.13 + up, 0.05 * math.sin(k * 2.1), bloom, sides=8) for k in range(3)]
    if bloom:
        q += [sph(0.08, 0.06, 0.08, 0.07 * math.cos(k * 1.6), 0.27 + tall, 0.07 * math.sin(k * 1.6), bloom, sides=8) for k in range(4)]
    return q


add("desert", desert())
add("adobe", adobe())
add("lounger", lounger(), seats=[{"at": [0, 0.38, -0.12], "size": [0.7, 0.75, 1.7]}])
add("warm_lounger", lounger(), script="casino/pool_warm", seats=[{"at": [0, 0.38, -0.12], "size": [0.7, 0.75, 1.7]}])
add("cabana", cabana(), script="casino/pool_cabana", seats=[{"at": [-0.55, 0.45, 0.5], "yaw": 180, "size": [0.95, 0.8, 0.8]}, {"at": [0.55, 0.45, 0.5], "yaw": 180, "size": [0.95, 0.8, 0.8]}])
add("table", table())
add("bench", bench(), seats=[{"at": [rn(1.6 * math.cos(math.radians(a))), 0.52, rn(1.6 * math.sin(math.radians(a)))], "yaw": rn(270 - a), "size": [0.62, 0.8, 0.62]} for a in (25, 65)])
add("fire", fire(), script="casino/pool_fire")
add("cactus_tall", cactus(1.75, [(1, 0.95, 0.55), (-1, 1.15, 0.45)], "#f3e6c8 r0.7"))
add("cactus_small", cactus(0.8, [(1, 0.62, 0.22)], "#e0567a r0.7"))
add("palm", [], script="casino/pool_palm")
add("umbrella", [lathe([[0.26, 0], [0.26, 0.05], [0.06, 0.09], [0.04, 0.12]], 0, 0, 0, "#ecdcb6 r0.5"), cyl(0.045, 2.35, 0, 0.05, 0, "#ecdcb6 r0.5"), hit(0.14, 2.0, 0.14, 0, 0, 0)], script="casino/pool_umbrella")
add("springboard", [hit(0.5, 0.42, 0.9, 0, 0, 0.75)] + [q for x in (-0.2, 0.2) for q in (tube([[0, 0.02, 1.15], [0, 0.42, 1.1]], 0.026, BRASS, x), tube([[0, 0.02, 0.1], [0, 0.42, 0.3], [0, 0.02, 0.5]], 0.026, BRASS, x), b(0.1, 0.012, 0.6, x, 0, 0.3, BRASS), b(0.1, 0.012, 0.12, x, 0, 1.15, BRASS))]
    + [b(0.5, 0.21, 0.26, 0, 0, 1.45, "#ecdcb6 r0.5", r=0.03, solid=True), b(0.44, 0.006, 0.2, 0, 0.21, 1.45, "#12595c r0.9")], script="casino/pool_springboard")
add("ladder", [tube([[x, -1.75, 0.1], [x, 0.0, 0.1], [x, 0.66, 0.1], [x, 0.8, -0.02], [x, 0.82, -0.2], [x, 0.74, -0.36], [x, 0.0, -0.42]], 0.022, BRASS) for x in (-0.25, 0.25)] + [b(0.48, 0.03, 0.08, 0, y, 0.1, "#ecdcb6 r0.5", r=0.012) for y in (-0.45, -0.8, -1.15, -1.5)], script="casino/pool_ladder")
add("raft", [], script="casino/pool_raft")
add("telescope", [hit(0.5, 1.2, 0.5, 0, 0, 0)] + [tube([[0.05 * math.cos(a), 1.12, 0.05 * math.sin(a)], [0.46 * math.cos(a), 0.02, 0.46 * math.sin(a)]], 0.022, WALNUT) for a in (math.radians(d) for d in (90, 210, 330))] + [cyl(0.16, 0.05, 0, 1.1, 0, BRASS), cyl(0.3, 0.02, 0, 0.5, 0, BRASS)], script="casino/pool_telescope")
add("shuffle", [b(8.4, 0.004, 1.5, 0, 0, 0, "#1c5560 r0.35"), b(8.4, 0.003, 0.05, 0, 0.003, 0.75, "#ecdcb6 r0.5"), b(8.4, 0.003, 0.05, 0, 0.003, -0.75, "#ecdcb6 r0.5")], script="casino/pool_shuffle", merge=False)
add("music_box", [hit(0.86, 1.4, 0.5, 0, 0, 0), b(0.78, 0.5, 0.42, 0, 0.14, 0, WALNUT, r=0.03), b(0.84, 0.6, 0.48, 0, 0.62, 0, "#d8573c r0.35", r=0.06), b(0.7, 0.3, 0.02, 0, 0.88, 0.235, "#14121c r0.3"), b(0.72, 0.24, 0.02, 0, 0.64, 0.236, "#e6c06a r0.4 m0.6")]
    + [b(0.7, 0.012, 0.01, 0, 0.66 + i * 0.026, 0.25, INK) for i in range(8)] + splayed_legs(0.7, 0.36, 0.16) + [prism(arc(0, 0, 0.4, 0, 180, 18), 0.4, 0, 1.22, 0, "#ecdcb6 r0.4"), prism(arc(0, 0, 0.32, 0, 180, 18), 0.41, 0, 1.22, 0, "#ffb060 r0.4 g1.0")], script="casino/pool_music_box")
add("towels", [hit(0.9, 1.45, 0.42, 0, 0, 0)] + [b(0.03, 1.45, 0.4, x, 0, 0, BAMBOO, r=0.012) for x in (-0.44, 0.44)] + [b(0.86, 0.025, 0.4, 0, y, 0, BAMBOO) for y in (0.1, 0.5, 0.9, 1.42)] + [b(0.86, 1.35, 0.012, 0, 0.1, -0.19, CANVAS_B)]
    + [b(0.36, 0.075, 0.32, x, y + 0.025 + k * 0.077, 0.01, (CREAM, CORAL, "#2fa39b r0.95")[(k + n) % 3], r=0.03) for n, (x, y) in enumerate(((-0.2, 0.1), (0.2, 0.1), (-0.2, 0.5), (0.2, 0.5))) for k in range(4)], script="casino/pool_towels")
add("ice", [hit(0.9, 0.95, 0.6, 0, 0, 0), hit(0.86, 0.6, 0.3, 0, 0.92, -0.13), b(0.86, 0.9, 0.56, 0, 0, 0, "#ecdcb6 r0.35", r=0.05), b(0.9, 0.05, 0.6, 0, 0.9, 0, CHROME, r=0.02), b(0.86, 0.55, 0.3, 0, 0.95, -0.13, "#2fa39b r0.35", r=0.05), b(0.3, 0.3, 0.02, -0.2, 1.08, 0.025, "#bfe6ea r0.1 g0.5"), b(0.7, 0.1, 0.02, 0, 0.72, 0.285, CORAL)], script="casino/pool_ice")
add("radio", [b(0.24, 0.15, 0.07, 0, 0, 0, "#d8573c r0.35", r=0.02), b(0.11, 0.1, 0.01, -0.045, 0.022, 0.034, "#e6c06a r0.4 m0.6"), tube([[0.09, 0.13, 0], [0.17, 0.42, -0.02]], 0.003, CHROME, sides=5)], script="casino/pool_radio")
add("prints", [], script="casino/pool_prints")
add("starlight", [cyl(0.05, 1.9, 0, 0, 0, BRASS, solid=True), cyl(0.24, 0.03, 0, 0, 0, BRASS), starburst(0.2, 0.02, 0, 1.86, 0, "#ffd68a r0.4 g1.6"), starburst(0.2, 0.02, 0, 1.86, 0, "#ffd68a r0.4 g1.6", turn=[0, 90, 0])])


def place():
    bar, deck = [], []
    bar += [P("pool_basin", "casino_pool_basin", 0, 0, panes=[[[*map(rn, off(i, 0.19))], [*map(rn, off(i + 1, 0.19))]] for a, c in WINDOWS for i in range(a, c)], outline=[[*map(rn, p)] for p in RIM]),
            P("pool_ledge", "casino_pool_ledge", 0, 0), P("pool_mermaid", "casino_pool_mermaid", *CLAM, y=LOW), P("pool_chip", "casino_pool_chip", *HEART, y=LOW)]
    k = 0
    for a, c in WINDOWS: # A stool at every other pane
        for i in range(a + 1, c, 2):
            x, z = off(i, 1.0)
            if math.dist((x, z), (13.6, 10.4)) > 1.25 and not (x < 11.3 and z < 3.1):
                n = normal(i % N)
                k += 1
                bar.append(P(f"pool_stool_{k}", "casino_pool_stool", x, z, rn(math.degrees(math.atan2(-n[0], -n[1])))))
    bar += [P(f"pool_booth_{i + 1}", "casino_pool_booth", x, 13.3) for i, x in enumerate((10.1, 13.6, 17.1))]
    bar += [P("pool_console", "casino_pool_console", 13.6, 10.22), P("pool_counter", "casino_pool_counter", 16.2, -2.2), P("pool_back_bar", "casino_pool_back_bar", 16.3, -4.55), P("pool_mixer", "casino_pool_mixer", 14.6, -2.2, 180, 1.05)]
    bar += [P(f"pool_bar_stool_{i + 1}", "casino_pool_stool", 13.4 + i * 0.95, -1.42, 180) for i in range(6)]
    bar += [P(f"pool_floats_{i + 1}", "casino_pool_floats", x, z, i * 70, 3.72) for i, (x, z) in enumerate(((10.0, 7.0), (10.0, 11.2), (17.6, 11.4), (18.9, 0.6), (18.9, 6.0)))]
    bar += [P(f"pool_port_{i + 1}", "casino_pool_port_light", 19.85, z, 270, 1.5) for i, z in enumerate((2.0, 4.2, 6.4, 8.6))]
    bar += [P(f"pool_port_south_{i + 1}", "casino_pool_port_light", x, 14.85, 180, 1.75) for i, x in enumerate((8.55, 11.85, 15.35, 18.75))]
    bar += [sign("pool_porthole_sign", 8.11, 3.4, 90, 2.62, "THE PORTHOLE", 2.0, 0.5, letters=0.2, style="neon", ink="4fe3e0"), sign("pool_bar_sign", 16.3, -4.2, 0, 2.9, "MIND THE FISH", 1.9, 0.42, letters=0.185, style="neon", ink="ff8f78"),
            sign("pool_show_sign", 13.6, 14.84, 180, 2.75, "MERMAID AT EVERY HOUR", 3.4, 0.5, small="AND BETWEEN THEM, IF YOU WORK THE PANEL", chase=2.0)]
    i = min(range(N // 2), key=lambda i: abs(RIM[i][1] - 1.75) + (99 if RIM[i][0] > 14 else 0))
    n = normal(i)
    bar.append(sign("pool_fishing_sign", *map(rn, off(i, 0.34)), rn(math.degrees(math.atan2(*n))), 1.62, "NO FISHING", 1.3, 0.62, letters=0.165, small="SHE HAS ASKED NICELY", style="neon", ink="ffc14a"))
    bar += [P("pool_menu", "document", 15.6, -2.0, 0, 1.052, text="casino_pool/menu"), P("pool_contract", "document", 19.0, -2.05, 12, 1.052, text="casino_pool/contract"),
            P("pool_booth_note", "document", 13.85, 13.15, 200, 0.747, text="casino_pool/booth"), P("pool_console_card", "document", 12.55, 14.84, 180, 1.35, text="casino_pool/cues", standing=True)]
    # The deck
    deck += [P("pool_desert", "casino_pool_desert", 0, 0), P("pool_adobe", "casino_pool_adobe", 16.5, -4.8), P("pool_springboard", "casino_pool_springboard", 13.6, 9.95), P("pool_raft", "casino_pool_raft", 16.4, 5.0, y=-0.1)]
    i = min(range(N // 2, N), key=lambda i: abs(RIM[i][1] - 7.0))
    n = normal(i)
    deck.append(P("pool_ladder", "casino_pool_ladder", *off(i, 0.02), rn(math.degrees(math.atan2(-n[0], -n[1]))), 0))
    deck += [P(f"pool_lounger_{i + 1}", "casino_pool_lounger", x, -2.4) for i, x in enumerate((13.4, 15.1, 16.9, 18.6))]
    deck += [P("pool_lounger_5", "casino_pool_lounger", 9.7, 4.6, 90), P("pool_warm_lounger", "casino_pool_warm_lounger", 9.7, 7.0, 90)]
    deck += [P("pool_umbrella_1", "casino_pool_umbrella", 14.25, -3.1, stripe="#c8452f"), P("pool_umbrella_2", "casino_pool_umbrella", 17.75, -3.1, stripe="#2a8f8a"), P("pool_umbrella_3", "casino_pool_umbrella", 9.0, 5.8, stripe="#d9a441")]
    deck += [P("pool_table_1", "casino_pool_table", 14.25, -2.3), P("pool_table_2", "casino_pool_table", 17.75, -2.3), P("pool_table_3", "casino_pool_table", 9.9, 5.8)]
    deck += [P("pool_radio", "casino_pool_radio", 17.75, -2.3, 10, 0.46)]
    deck += [P("pool_cabana_1", "casino_pool_cabana", 10.9, 13.55), P("pool_cabana_2", "casino_pool_cabana", 16.6, 13.55)]
    deck += [P("pool_fire", "casino_pool_fire", -4.6, 5.6)] + [P(f"pool_bench_{i + 1}", "casino_pool_bench", -4.6, 5.6, yaw) for i, yaw in enumerate((180, 270, 90))]
    deck += [P("pool_telescope", "casino_pool_telescope", 3.6, 8.2, 193), P("pool_shuffle", "casino_pool_shuffle", -1.6, 12.6), P("pool_music_box", "casino_pool_music_box", 4.1, 1.75), P("pool_ice", "casino_pool_ice", 6.6, 1.8),
             P("pool_towels", "casino_pool_towels", 10.65, -1.0, 90), P("pool_prints", "casino_pool_prints", 0, 0)]
    deck += [P(f"pool_palm_{i + 1}", "casino_pool_palm", x, z, yaw, size=h) for i, (x, z, yaw, h) in enumerate(((-6.9, 2.6, 0, 3.9), (6.9, 9.6, 130, 4.1), (19.0, 11.6, 60, 4.2), (19.0, 1.0, 200, 3.8), (7.0, 13.4, 300, 3.7), (12.2, -3.9, 90, 4.0)))]
    deck += [P("pool_cactus_1", "casino_pool_cactus_tall", -3.4, 1.95, 0), P("pool_cactus_2", "casino_pool_cactus_small", -7.2, 11.0, 40), P("pool_cactus_3", "casino_pool_cactus_tall", 13.75, 14.1, 0), P("pool_cactus_4", "casino_pool_cactus_small", 19.1, 8.4, 0), P("pool_cactus_5", "casino_pool_cactus_small", 19.1, 4.6, 90)]
    deck += [P("pool_rules", "document", 10.65, -1.62, 90, 1.0, text="casino_pool/rules", standing=True), P("pool_dive_note", "document", 9.9, 5.86, 80, 0.462, text="casino_pool/lounger"), P("pool_scope_note", "document", 14.25, -2.3, 20, 0.462, text="casino_pool/scope")]
    deck += [P(f"pool_star_{i + 1}", "casino_pool_starlight", x, z, yaw) for i, (x, z, yaw) in enumerate(((19.3, -1.4, 0), (8.6, 10.9, 45), (3.5, 14.2, 0), (-7.0, 14.0, 45)))]
    L = lambda id, x, z, y, c, e, r, **k: Lt("pool_" + id, x, z, y, (0.25, 0.25), e, r, c, panel=False, **k)
    lights = [L("bar_west", 10.0, 7.0, 2.6, SEA, 1.0, 6), L("bar_southwest", 10.2, 12.4, 2.7, SEA, 0.9, 6), L("bar_south", 14.4, 11.9, 3.2, "#5fc8e0", 0.9, 6), L("bar_southeast", 18.0, 11.6, 2.7, SEA, 0.9, 6), L("bar_east", 18.9, 5.0, 2.7, SEA, 0.8, 6),
              L("bar_counter", 14.6, -2.6, 3.0, WARM, 1.0, 5.5), L("bar_counter_2", 18.0, -2.6, 3.0, WARM, 0.9, 5.5)]
    above = [L("deck_fire", -4.6, 5.6, 1.6, "#ff9a50", 1.3, 7), L("deck_court", -1.0, 11.6, 4.4, "#ffb98a", 1.1, 9), L("deck_middle", 3.2, 6.6, 4.5, DUSK, 1.1, 10), L("deck_west", 9.6, 8.0, 4.2, WARM, 1.0, 8), L("deck_cabanas", 13.8, 12.0, 3.6, WARM, 1.1, 8),
             L("deck_water", 14.9, 5.0, 4.4, SEA, 1.3, 9), L("deck_north", 15.8, -2.2, 3.6, WARM, 1.1, 8), L("deck_east", 18.9, 6.4, 3.4, "#ff9a78", 0.8, 7)]
    return {"props": on(2, *bar) + on(3, *deck), "lights": on(2, *lights) + on(3, *above)}


def v(name, level, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    v("bar_door", 63, 8.9, 3.4, 250, 2), v("bar_south", 63, 17.4, 12.0, 40, 4), v("bar_counter", 63, 11.8, -0.9, 310, 0), v("bar_behind", 63, 14.6, -3.5, 180, -20), v("bar_booth", 63, 13.6, 12.9, 0, 8, y=1.25), v("bar_east", 63, 19.0, 9.0, 40, 3),
    v("deck_arrive", 64, 0, 3.0, 215, 0), v("deck_pool", 64, 9.4, 11.0, 310, -14), v("deck_north", 64, 11.8, -0.2, 200, -10), v("deck_fire", 64, -1.8, 8.8, 45, -6), v("deck_court", 64, 5.0, 12.6, 90, -14), v("deck_cabana", 64, 13.6, 8.0, 180, -2, y=0.5),
    v("deck_east", 64, 18.9, 12.6, 20, -4), v("deck_loungers", 64, 14.8, 0.1, 20, -8),
    v("under", 64, 15.3, 3.6, 150, -14, y=-1.0), v("under_up", 64, 14.6, 6.6, 20, 40, y=-1.6), v("scope", 64, 3.6, 8.2, 0, 0, station="Generated/Props/PoolTelescope/Station", use=True), v("raft", 64, 15.4, 6.6, 0, 0, station="Generated/Props/PoolRaft/Station", use=True),
    v("bar_panel", 63, 13.6, 11.2, 0, 0, station="Generated/Props/PoolConsole/Station", use=True, call=["pull", 2]),
    v("clam", 63, 13.4, 11.4, 5, 4),
]

if __name__ == "__main__":
    print(WINDOWS, [min(p[0] for p in RIM), max(p[0] for p in RIM), min(p[1] for p in RIM), max(p[1] for p in RIM)])
    print([len(PROPS[k]["boxes"]) for k in PROPS], place()["props"][0]["set"]["outline"][:4], side_at(5), side_at(2.9), side_at(7.9))
