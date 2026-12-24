"""The tiring house, on level 34: where the company keeps the play when nobody plays it.

The north room has the toy theater, the puppets, the prompt-book and the press. The east
room is three bays with half-timbered partitions between them: the wardrobe, the players'
table and the properties. What moves is in game/props/rome/tiring_*.gd.
"""
from rome_kit import *

OAK, DARK, PALE = "#5f3f26 r0.7", "#38241a r0.75", "#9c7a50 r0.8"
RED, BLUE, GREEN = "#7c1f1b r0.65", "#2b4652 r0.7", "#38503a r0.8"
GILT = "#c2933a r0.4 m0.75"
LINEN, PAPER, WOOL = "#d8cbb0 r0.95", "#e4d8b8 r0.9", "#6d5f4e r0.95"
BLACK = "#171210 r0.95"


# --- Helpers

def turned(x, z, h, r, mat, y=0.0, sides=12, solid=False):
    """A turned leg."""
    return lathe([[0, 0], [r * 0.8, 0], [r * 0.9, h * 0.05], [r * 0.6, h * 0.1], [r, h * 0.2], [r * 1.05, h * 0.45], [r * 0.6, h * 0.62], [r * 0.85, h * 0.68], [r * 0.85, h], [0, h]], x, y, z, mat, sides=sides, solid=solid)


def pleats(x0, x1, low, high, z, mat, gap=0.075, r=0.045, flare=0.03, sides=7):
    """Cloth hanging in folds."""
    n = max(2, round((x1 - x0) / gap))
    out = []
    for i in range(n + 1):
        x, near = x0 + (x1 - x0) * i / n, 0.02 * (-1) ** i
        out.append(tube([[0, 0, near + flare * math.sin(i * 1.9)], [0.006 * math.sin(i), (high - low) * 0.5, near * 0.8], [0, high - low, 0]], r, mat, x, low, z, sides=sides))
    return out


def swag(x0, x1, y, drop, z, mat, r=0.05):
    """A cloth looped between two nails."""
    path = [[x0 + (x1 - x0) * i / 10, drop - drop * 4 * (i / 10) * (1 - i / 10), 0.02 * math.sin(i)] for i in range(11)]
    return [tube([[p[0], p[1] - k * r * 0.9 * (1 - abs(2 * i / 10 - 1) ** 2) + 0.001 + 2 * r, p[2] + 0.012 * k] for i, p in enumerate(path)], r * (1 - 0.18 * k), mat, 0, y - drop - 2 * r, z, sides=7) for k in range(3)]


def candle(x, y, z, tall=0.09):
    return [lathe([[0, 0], [0.045, 0], [0.05, 0.01], [0.014, 0.012], [0.016, 0.03], [0, 0.03]], x, y, z, BRONZE, sides=14), cyl(0.022, tall, x, y + 0.025, z, "#efe6cc r0.6")]


def rolls(x, y, z, count, seed=0, long=0.24, r=0.024, wide=0.3):
    """Rolled parts lying in a heap, ends to the front."""
    out = []
    for i in range(count):
        row, k = (0, i) if i < count * 0.6 else (1, i - math.ceil(count * 0.6))
        out.append(b(r * 2, long, r * 2, x - wide / 2 + r + (k + 0.5 * row) * r * 2.1, y + r + row * r * 1.75 - long / 2, z + 0.02 * math.sin(i * 3.1 + seed), [PAPER, LINEN, "#cdb98c r0.9"][(i + seed) % 3], shape="cylinder", turn=[90, 0, 0]))
    return out


def crate(w, h, d, x=0, y=0, z=0, mat=PALE):
    parts = [s(w, h, d, x, y, z, mat)]
    for px in (-1, 1):
        for pz in (-1, 1):
            parts.append(b(0.05, h + 0.01, 0.05, x + px * (w / 2 - 0.015), y, z + pz * (d / 2 - 0.015), OAK))
    return parts + [b(w + 0.03, 0.05, d + 0.03, x, y + h * f, z, OAK) for f in (0.12, 0.8)]


def basket(r, h, x=0, y=0, z=0, fill=None):
    parts = [lathe([[0, 0], [r * 0.75, 0], [r * 0.95, h * 0.5], [r, h * 0.94], [r * 1.06, h * 0.97], [r, h], [r * 0.92, h * 0.94], [r * 0.85, h * 0.6], [0, h * 0.55]], x, y, z, STRAW, sides=18, solid=True)]
    parts += [lathe([[r * (0.8 + 0.18 * f), 0], [r * (0.84 + 0.18 * f), 0.012], [r * (0.8 + 0.18 * f), 0.024]], x, y + h * f, z, "#8f7440 r0.95", sides=18) for f in (0.2, 0.45, 0.7)]
    for i, mat in enumerate(fill or []):
        a = i * 2.4
        parts.append(sph(r * 1.2, h * 0.4, r * 1.1, x + r * 0.32 * math.cos(a), y + h * (0.68 + 0.07 * i), z + r * 0.32 * math.sin(a), mat, sides=12))
    return parts


# --- The building

def panel(w=3.0, h=5.2, brace=1, door=False):
    """A bay of half-timbered wall: dado of boards, lime plaster and oak. Its back is at z = 0."""
    e = w / 2
    parts = [b(w, h - 0.05, 0.03, 0, 0, 0.015, LIME), b(w, 0.95, 0.05, 0, 0.1, 0.025, OAK)]
    parts += [b(0.012, 0.86, 0.004, -e + 0.25 * i + 0.125, 0.14, 0.0515, DARK) for i in range(int(w / 0.25))]
    parts += [b(w, 0.14, 0.09, 0, 0, 0.045, TIMBER), b(w, 0.09, 0.09, 0, 1.03, 0.045, TIMBER), b(w, 0.16, 0.1, 0, 2.95, 0.05, TIMBER), b(w, 0.2, 0.11, 0, h - 0.2, 0.055, TIMBER)]
    parts += [b(0.13, 1.85, 0.085, 0, 1.11, 0.042, TIMBER), b(0.13, h - 3.3, 0.085, -e / 2, 3.1, 0.042, TIMBER), b(0.13, h - 3.3, 0.085, e / 2, 3.1, 0.042, TIMBER)]
    parts += [b(0.12, 1.75, 0.075, sx * e * 0.52, 1.17, 0.038, TIMBER, turn=[0, 0, sx * brace * 36]) for sx in (-1, 1)]
    parts.append(s(0.24, h, 0.16, -e, 0, 0.08, TIMBER))
    return prop(parts, merge=True)


def truss(span):
    """A tie-beam from wall to wall with posts and braces. Its underside is at y = 0."""
    parts = [b(span, 0.3, 0.26, 0, 0, 0, TIMBER)]
    parts += [b(0.18, 0.5, 0.18, x, 0.28, 0, TIMBER) for x in (-span / 4, 0, span / 4)]
    for sx in (-1, 1):
        parts.append(b(0.15, 1.35, 0.15, sx * (span / 2 - 0.5), -0.78, 0, TIMBER, turn=[0, 0, sx * -45]))
        parts += [b(0.11, 0.62, 0.11, sx * span / 4 + d * 0.3, 0.24, 0, TIMBER, turn=[0, 0, d * 40]) for d in (-1, 1)]
    return prop(parts, merge=True)


def partition(length, h=2.6):
    """A half-timbered screen that stops short of the ceiling, plastered on both sides."""
    e, n = length / 2, round(length / 1.25)
    parts = [s(length, h, 0.09, 0, 0, 0, LIME), b(length, 0.16, 0.18, 0, 0, 0, TIMBER), b(length, 0.12, 0.17, 0, 1.0, 0, TIMBER), b(length + 0.1, 0.16, 0.22, 0, h - 0.14, 0, TIMBER), b(length, 0.86, 0.12, 0, 0.15, 0, OAK)]
    for i in range(n + 1):
        parts.append(s(0.2 if i in (0, n) else 0.13, h, 0.19 if i in (0, n) else 0.16, -e + length * i / n, 0, 0, TIMBER))
    for i in range(n):
        x = -e + length * (i + 0.5) / n
        parts.append(b(0.1, 1.62, 0.14, x, 0.99, 0, TIMBER, turn=[0, 0, 34 * (-1) ** i]))
    # Pots, rolls and boxes put up on top of it.
    return prop(parts, merge=True)


def hoop():
    parts = [lathe([[0.5, 0], [0.525, 0], [0.525, 0.05], [0.5, 0.05], [0.5, 0]], 0, 0, 0, IRON, sides=28), b(1.0, 0.035, 0.05, 0, 0.005, 0, IRON), b(0.05, 0.035, 1.0, 0, 0.005, 0, IRON)]
    for i in range(8):
        a = math.tau * i / 8
        parts += [lathe([[0, 0], [0.03, 0], [0.042, 0.02], [0, 0.015]], 0.512 * math.cos(a), 0.05, 0.512 * math.sin(a), IRON, sides=10), cyl(0.026, 0.09 + 0.02 * (i % 3), 0.512 * math.cos(a), 0.06, 0.512 * math.sin(a), "#efe6cc r0.6")]
    parts += [tube([[0.5 * math.cos(a), 0, 0.5 * math.sin(a)], [0, 0.75, 0]], 0.007, IRON, 0, 0.05, 0, sides=5) for a in (0, math.pi / 2, math.pi, 1.5 * math.pi)]
    parts.append(tube([[0, 0, 0], [0, 1.3, 0]], 0.014, "#8a744a r0.95", 0, 0.78, 0, sides=6))
    return prop(parts, script="rome/tiring_hoop", merge=True)


# --- The toy theater

def theater():
    parts = []
    w = 1.56 # Half of the cabinet
    # The cabinet, with room for eighteen drawers.
    parts += [s(2 * w, 0.9, 1.34, 0, 0, -0.77, DARK), b(2 * w + 0.12, 0.1, 1.62, 0, 0, -0.69, OAK), b(2 * w, 0.06, 0.2, 0, 0.84, 0, OAK), b(2 * w, 0.034, 0.2, 0, 0.656, 0, OAK), b(2 * w, 0.4, 0.2, 0, 0.1, 0, OAK)]
    parts += [b(0.03, 0.35, 0.194, (i - 4.5) * 0.322, 0.5, -0.003, OAK) for i in range(10)]
    parts += [b(0.1, 0.8, 0.22, sx * (w - 0.04), 0.1, 0, OAK) for sx in (-1, 1)]
    parts += [b(2 * w + 0.06, 0.022, 0.23, 0, y, 0, GILT, r=0.008) for y in (0.482, 0.868)]
    for i in range(3): # Panels with a gilt border below the drawers.
        x, half = (i - 1) * 1.02, 0.46
        parts += [b(half * 2, 0.27, 0.012, x, 0.155, 0.104, RED if i != 1 else BLUE), *[b(half * 2, 0.014, 0.014, x, y, 0.11, GILT) for y in (0.158, 0.41)], *[b(0.014, 0.26, 0.014, x + sx * (half - 0.007), 0.16, 0.11, GILT) for sx in (-1, 1)]]
        if i != 1:
            parts += [lathe([[0.05, 0], [0.085, 0.004], [0.09, 0.014], [0.07, 0.02], [0.05, 0]], x, 0.284, 0.118, GILT, sides=20, turn=[90, 0, 0]), *[b(0.17, 0.018, 0.012, x + sx * 0.2, 0.28, 0.114, GILT, turn=[0, 0, sx * a]) for sx in (-1, 1) for a in (-24, 0, 24)]]
    # The stage and its apron.
    parts += [b(3.0, 0.04, 1.5, 0, 0.9, -0.68, PLANK), b(2.5, 0.04, 0.16, 0, 0.9, 0.12, PLANK), b(2.52, 0.026, 0.02, 0, 0.907, 0.203, GILT, r=0.008)]
    parts += [b(0.004, 0.002, 1.3, (i - 9.5) * 0.105, 0.9395, -0.6, DARK) for i in range(20)]
    for i in range(9):
        x = (i - 4) * 0.23
        parts += [sph(0.11, 0.06, 0.03, x, 0.92, 0.185, GILT, sides=12), cyl(0.05, 0.012, x, 0.94, 0.13, BRONZE), cyl(0.014, 0.012, x, 0.948, 0.13, "#efe6cc r0.6")]
    # The house: wider above than below, on brackets.
    W = 1.86
    parts += [b(0.05, 1.68, 1.4, sx * (W - 0.025), 0.94, -0.77, RED) for sx in (-1, 1)] + [b(2 * W, 1.7, 0.05, 0, 0.94, -1.46, DARK), b(2 * W + 0.1, 0.05, 1.5, 0, 2.6, -0.76, OAK), b(2 * W, 0.05, 1.42, 0, 0.9, -0.76, OAK)]
    parts += [hit(2 * W, 1.7, 1.4, 0, 0.94, -0.79)]
    parts += [prism([[0, 0], [0.3, 0.3], [0, 0.3]], 0.06, sx * w, 0.6, -0.4 - 0.6 * k, OAK, turn=[0, 0 if sx > 0 else 180, 0]) for sx in (-1, 1) for k in range(2)]
    for sx in (-1, 1):
        x = sx * 1.555 # The panels at the sides, which hide the wings when they are drawn off.
        parts += [b(0.62, 1.66, 0.04, x, 0.94, -0.08, BLUE), *[b(0.62, 0.03, 0.03, x, y, -0.055, GILT) for y in (0.96, 1.2, 2.34)], b(0.025, 1.66, 0.03, sx * 1.85, 0.94, -0.055, GILT)]
        parts += [b(0.13, 1.18, 0.1, sx * 1.075, 0.92, -0.035, RED), b(0.022, 1.13, 0.014, sx * 1.013, 0.94, 0.02, GILT), b(0.022, 1.13, 0.014, sx * 1.13, 0.94, 0.02, GILT)]
        parts += [sph(0.045, 0.045, 0.02, sx * 1.072, 1.02 + 0.13 * k, 0.018, GILT, sides=8) for k in range(8)]
        # A red column with a gilt vine wound up it.
        c = sx * 1.225
        parts += [b(0.17, 0.08, 0.17, c, 0.94, 0.02, GILT), lathe([[0.075, 0], [0.08, 0.02], [0.058, 0.05], [0.052, 0.09], [0.058, 0.5], [0.048, 0.92], [0.062, 0.94], [0.05, 0.96], [0.085, 1.05], [0, 1.05]], c, 1.02, 0.02, "#9a211d r0.45", sides=18)]
        parts.append(tube([[0.06 * math.cos(sx * i * 0.55), 0.1 + i * 0.0205, 0.06 * math.sin(sx * i * 0.55)] for i in range(40)], 0.009, GILT, c, 1.02, 0.02, sides=6))
        parts += [sph(0.035, 0.02, 0.035, c + 0.07 * math.cos(sx * i * 0.55), 1.12 + i * 0.0205, 0.02 + 0.07 * math.sin(sx * i * 0.55), "#4f7a45 r0.6", sides=7) for i in range(2, 40, 4)]
        parts.append(b(0.2, 0.03, 0.2, c, 2.065, 0.02, GILT))
    # Over it: a frieze for the name of the scene, a cornice, a gable with a comet in it.
    parts += [b(2.72, 0.32, 0.1, 0, 2.095, 0.02, "#631613 r0.6"), b(2.74, 0.022, 0.116, 0, 2.1, 0.022, GILT), b(2.74, 0.022, 0.116, 0, 2.375, 0.022, GILT), b(2.9, 0.05, 0.2, 0, 2.41, 0.03, GILT, r=0.015), b(3.0, 0.03, 0.26, 0, 2.46, 0.04, "#9a211d r0.5", r=0.01)]
    parts += [b(0.035, 0.04, 0.05, (i - 17) * 0.08, 2.385, 0.09, GILT) for i in range(35)]
    parts += [prism([[-1.42, 0], [1.42, 0], [0, 0.44]], 0.06, 0, 2.49, 0.0, "#1e3440 r0.6")]
    long = math.hypot(1.46, 0.45)
    parts += [b(long, 0.05, 0.16, sx * 0.73, 2.685, 0.03, GILT, r=0.012, turn=[0, 0, -sx * math.degrees(math.atan2(0.45, 1.46))]) for sx in (-1, 1)]
    star = [[(0.11 if i % 2 == 0 else 0.05) * math.sin(math.tau * i / 16), 0.11 + (0.11 if i % 2 == 0 else 0.05) * math.cos(math.tau * i / 16)] for i in range(16)]
    parts += [prism(star, 0.03, 0.12, 2.56, 0.045, GILT)] + [b(0.55 - 0.1 * abs(k), 0.012, 0.012, -0.24 + 0.05 * abs(k), 2.655 + 0.028 * k, 0.04, GILT, turn=[0, 0, -4 * k]) for k in (-2, -1, 0, 1, 2)]
    parts += [sph(0.022, 0.022, 0.012, x, y, 0.034, GILT, sides=6) for x, y in ((0.5, 2.6), (0.72, 2.56), (0.42, 2.72), (0.95, 2.53), (-0.72, 2.56), (-0.95, 2.53), (0.02, 2.8), (-0.5, 2.71))]
    for x in (-1.42, 0, 1.42): # Urns
        parts.append(lathe([[0, 0], [0.05, 0], [0.05, 0.02], [0.02, 0.04], [0.055, 0.1], [0.06, 0.14], [0.035, 0.17], [0.045, 0.19], [0.02, 0.21], [0.012, 0.26], [0, 0.27]], x, 2.49 if x else 2.95, 0.04, GILT, sides=14))
    # The valance, which never moves.
    for i in range(8):
        x = (i - 3.5) * 0.25
        half = [[0.125 * math.cos(math.pi * (1 + k / 8)), 0.1 + 0.1 * math.sin(math.pi * (1 + k / 8))] for k in range(9)]
        parts += [prism([*half, [0.125, 0.13], [-0.125, 0.13]], 0.02, x, 1.98, -0.045, "#8c1c1a r0.7"), tube([[p[0], p[1], 0] for p in half], 0.008, GILT, x, 1.98, -0.034, sides=5), sph(0.02, 0.04, 0.02, x, 1.955, -0.034, GILT, sides=7)]
    # Arms for the thunder sheet and the wheel.
    parts += [b(0.5, 0.05, 0.05, -1.72, 2.06, 0.02, OAK), b(0.05, 0.05, 0.12, -1.55, 2.06, -0.03, OAK), b(0.05, 0.05, 0.12, -1.9, 2.06, -0.03, OAK), cyl(0.09, 0.05, 1.6, 1.295, 0.0, IRON, turn=[90, 0, 0])]
    parts += [tube([[0, 0, 0], [0, 0.66, 0]], 0.008, "#8a744a r0.95", 1.6, 1.48, 0.0, sides=5), lathe([[0.03, 0], [0.05, 0.005], [0.03, 0.02], [0.05, 0.035], [0.03, 0.04], [0.03, 0]], 1.6, 2.14, -0.02, IRON, sides=14, turn=[90, 0, 0])]
    return prop(parts, script="rome/tiring_theatre", merge=True)


def bench(w=2.0):
    parts = [s(w, 0.05, 0.32, 0, 0.42, 0, OAK, r=0.012), b(w - 0.2, 0.09, 0.03, 0, 0.33, 0.1, OAK), b(w - 0.2, 0.09, 0.03, 0, 0.33, -0.1, OAK)]
    parts += [s(0.05, 0.42, 0.28, sx * (w / 2 - 0.16), 0, 0, OAK) for sx in (-1, 1)] + [b(w - 0.4, 0.05, 0.04, 0, 0.12, 0, DARK)]
    return prop(parts, merge=True, seats=[{"at": [x, 0.47, 0], "size": [0.6, 0.1, 0.34]} for x in (-0.62, 0, 0.62)[:: 1 if w > 1.8 else 2]])


def rack(w, pegs_at=1.66):
    parts = [b(w, 0.16, 0.04, 0, pegs_at - 0.08, 0.02, OAK), b(w + 0.08, 0.035, 0.09, 0, pegs_at + 0.08, 0.045, DARK), b(w, 0.7, 0.012, 0, pegs_at - 0.8, 0.006, "#5a1c19 r0.85")]
    parts += [b(w + 0.08, 0.04, 0.03, 0, pegs_at - 0.84, 0.02, DARK)] + [b(0.05, 0.92, 0.03, sx * (w / 2 + 0.015), pegs_at - 0.82, 0.016, DARK) for sx in (-1, 1)]
    return parts


def workbench():
    parts = [s(1.7, 0.07, 0.62, 0, 0.8, 0, PALE, r=0.01), *[s(0.09, 0.8, 0.09, sx * 0.74, 0, z, OAK) for sx in (-1, 1) for z in (-0.22, 0.22)], b(1.5, 0.04, 0.5, 0, 0.2, 0, OAK), b(1.7, 0.12, 0.03, 0, 0.7, 0.3, OAK), b(1.7, 0.5, 0.03, 0, 0.87, -0.3, OAK)]
    parts += [b(0.16, 0.12, 0.07, -0.62, 0.74, 0.35, OAK), cyl(0.03, 0.16, -0.62, 0.76, 0.4, IRON, turn=[90, 0, 0]), b(0.015, 0.2, 0.015, -0.62, 0.74, 0.47, IRON)]
    # Half a company: heads, arms and legs, with no faces to put on them.
    parts += [sph(0.055, 0.075, 0.06, -0.34 + 0.085 * i, 0.87, 0.1 + 0.03 * (i % 2), "#c99a68 r0.6", sides=12) for i in range(5)]
    parts += [b(0.016, 0.11, 0.016, 0.16 + 0.035 * i, 0.82, 0.12, "#c99a68 r0.6", shape="cylinder", turn=[90, 12 * math.sin(i * 2), 0]) for i in range(7)]
    parts += [lathe([[0, 0], [0.03, 0], [0.034, 0.03], [0.03, 0.045], [0, 0.03]], 0.5 + 0.075 * (i % 3), 0.87, -0.12 + 0.09 * (i // 3), CLAY, sides=12) for i in range(6)] + [cyl(0.05, 0.004, 0.5 + 0.075 * (i % 3), 0.902, -0.12 + 0.09 * (i // 3), ["#8c1f22", "#e8dcc4", "#27407a", "#d6a13a", "#2a1c16", "#3f8a5c"][i] + " r0.4") for i in range(6)]
    parts += [tube([[0, 0, 0], [0.02, 0.16, -0.03]], 0.004, OAK, 0.7, 0.88, -0.2 + 0.02 * i, sides=5) for i in range(3)] + [lathe([[0, 0], [0.035, 0], [0.03, 0.09], [0.026, 0.09], [0, 0.02]], 0.7, 0.87, -0.18, CLAY, sides=12)]
    parts += [b(0.03, 0.22, 0.012, -0.5 + 0.12 * i, 1.08, -0.275, IRON if i % 2 else OAK) for i in range(5)] + [b(0.05, 0.09, 0.03, -0.5 + 0.12 * i, 1.24, -0.27, OAK) for i in range(5)]
    parts += [sph(0.05, 0.012, 0.03, 0.5 * math.sin(i * 2.4), 0.24, 0.2 * math.cos(i * 1.7), PALE, sides=6) for i in range(10)] + basket(0.17, 0.26, 0.45, 0.24, 0.0, [LINEN, RED, BLUE])
    return prop(parts, merge=True)


def desk():
    """The prompter's desk, under tiring_book.gd's book."""
    top = 1.075 - 0.03
    parts = [b(0.72, 0.035, 0.56, 0, top - 0.035, 0.032, OAK, turn=[28, 0, 0]), b(0.72, 0.05, 0.03, 0, top - 0.155, 0.277, OAK, turn=[28, 0, 0])]
    parts += [s(0.6, 0.72, 0.36, 0, 0.1, -0.02, DARK), s(0.7, 0.1, 0.46, 0, 0, -0.02, OAK), b(0.64, 0.04, 0.4, 0, 0.8, -0.02, OAK), b(0.24, 0.52, 0.012, -0.14, 0.18, 0.163, OAK), b(0.24, 0.52, 0.012, 0.14, 0.18, 0.163, OAK), sph(0.025, 0.025, 0.025, 0.05, 0.45, 0.175, GILT, sides=8), sph(0.025, 0.025, 0.025, -0.05, 0.45, 0.175, GILT, sides=8)]
    parts += [b(0.05, 0.14, 0.3, sx * 0.27, 0.8, -0.06, OAK) for sx in (-1, 1)] + [b(0.5, 0.3, 0.03, 0, 0.8, -0.2, OAK)]
    # A shelf at the back for candles and ink.
    parts += [b(0.84, 0.03, 0.14, 0, 1.24, -0.27, OAK), b(0.06, 0.45, 0.06, 0, 0.82, -0.24, OAK)]
    parts += [lathe([[0, 0], [0.03, 0], [0.034, 0.03], [0.012, 0.045], [0.014, 0.055], [0, 0.05]], 0.16, 1.27, -0.27, "#22303a r0.3", sides=12), tube([[0, 0, 0], [0.03, 0.12, -0.01], [0.07, 0.2, -0.02]], 0.004, LINEN, 0.16, 1.31, -0.27, sides=5)]
    return prop(parts, script="rome/tiring_book", merge=True)


def press():
    parts = []
    for sx in (-1, 1):
        parts += [s(0.12, 1.72, 0.15, sx * 0.35, 0, 0, OAK), b(0.2, 0.1, 0.62, sx * 0.35, 0, 0, OAK), b(0.05, 0.82, 0.05, sx * 0.24, 0, 0.62, OAK), b(0.045, 0.045, 1.2, sx * 0.18, 0.832, 0.2, IRON), b(0.05, 0.05, 1.24, sx * 0.24, 0.79, 0.2, OAK)]
        parts += [b(0.04, 1.46, 0.04, sx * 0.72, 0.9, 0.12, OAK), b(0.5, 0.04, 0.04, sx * 0.55, 1.2, 0.02, OAK), b(0.3, 0.04, 0.14, sx * 0.55, 0.9, 0.05, OAK)]
    parts += [b(0.86, 0.17, 0.19, 0, 1.5, 0, OAK), b(0.9, 0.05, 0.23, 0, 1.68, 0, DARK), b(0.58, 0.07, 0.13, 0, 1.29, -0.02, OAK), cyl(0.09, 0.14, 0, 1.38, 0, IRON), b(0.58, 0.06, 0.14, 0, 0.72, 0, OAK), b(1.5, 0.03, 0.03, 0, 2.34, 0.12, OAK)]
    parts += [tube([[-0.72, 0.03, 0], [-0.36, 0.008, 0], [0, 0, 0], [0.36, 0.008, 0], [0.72, 0.03, 0]], 0.004, LINEN, 0, 2.335, 0.17, sides=5)]
    parts += [sph(0.15, 0.12, 0.15, 0.56, 0.98, 0.07, "#221c1a r0.5"), cyl(0.03, 0.14, 0.56, 1.08, 0.07, OAK), b(0.24, 0.12, 0.17, -0.57, 0.94, 0.05, PAPER), hit(0.9, 1.0, 1.1, 0, 0, 0.12)]
    return prop(parts, script="rome/tiring_press", merge=True)


def typecase():
    parts = [b(0.95, 0.05, 0.62, 0, 0.98, 0, OAK, turn=[18, 0, 0]), *[s(0.07, 0.95, 0.07, sx * 0.4, 0, z, OAK) for sx in (-1, 1) for z in (-0.22, 0.2)], b(0.85, 0.05, 0.05, 0, 0.3, 0.2, OAK), b(0.8, 0.03, 0.46, 0, 0.34, 0, OAK)]
    for i in range(8):
        for k in range(5):
            y, z = 1.004 - math.sin(math.radians(18)) * (k - 2) * 0.11, math.cos(math.radians(18)) * (k - 2) * 0.11
            parts += [b(0.098, 0.022, 0.092, (i - 3.5) * 0.112, y + 0.002, z, "#1f1713 r0.9", turn=[18, 0, 0]), b(0.05, 0.02, 0.045, (i - 3.5) * 0.112 + 0.012 * math.sin(i * k), y + 0.008, z, "#8d8a84 r0.5 m0.5", turn=[18, 25 * math.sin(i + k), 0])]
    parts += [b(0.5, 0.14, 0.34, -0.1, 0.37, 0, PAPER), b(0.52, 0.02, 0.36, -0.1, 0.51, 0, OAK)]
    return prop(parts, merge=True)


def pigeonholes(w=1.9, cols=6, rows=4):
    parts = [s(w, 0.62, 0.42, 0, 0, 0, OAK), b(w + 0.06, 0.05, 0.47, 0, 0.62, 0, DARK), b(w, 0.08 + rows * 0.3, 0.03, 0, 0.67, -0.18, DARK), b(w + 0.1, 0.08, 0.44, 0, 0.67 + rows * 0.3, 0.0, OAK), hit(w, rows * 0.3 + 0.7, 0.38, 0, 0, 0)]
    parts += [b(0.025, rows * 0.3, 0.36, -w / 2 + 0.0125 + (w - 0.025) * i / cols, 0.67, 0, OAK) for i in range(cols + 1)] + [b(w, 0.022, 0.36, 0, 0.67 + 0.3 * r, 0, OAK) for r in range(1, rows)]
    for i in range(cols):
        for r in range(rows):
            n = (i * 5 + r * 3) % 7
            parts += rolls(-w / 2 + w * (i + 0.5) / cols, 0.695 + 0.3 * r, 0.02, 3 + n % 6, i + r, wide=w / cols - 0.05)
            parts.append(b(0.12, 0.028, 0.004, -w / 2 + w * (i + 0.5) / cols, 0.672 + 0.3 * r, 0.182, PAPER))
    for i in range(3):
        parts += [b(w / 3 - 0.06, 0.46, 0.014, (i - 1) * w / 3, 0.08, 0.212, DARK), sph(0.03, 0.03, 0.03, (i - 1) * w / 3 + 0.2, 0.32, 0.23, GILT, sides=8)]
    return prop(parts, merge=True)


# --- The wardrobe

def rail(w, high=1.72, script=True):
    parts = [tube([[-w / 2, 0, 0], [w / 2, 0, 0]], 0.018, DARK, 0, high + 0.02, 0)]
    for sx in (-1, 1):
        parts += [s(0.06, high + 0.12, 0.06, sx * w / 2, 0, 0, OAK), b(0.07, 0.07, 0.6, sx * w / 2, 0, 0, OAK), sph(0.09, 0.09, 0.09, sx * w / 2, high + 0.11, 0, GILT, sides=10)]
        parts += [b(0.035, 0.4, 0.035, sx * w / 2, 0.05, d * 0.13, OAK, turn=[-d * 40, 0, 0]) for d in (-1, 1)]
    parts += [b(w, 0.05, 0.04, 0, 0.16, 0, OAK)]
    for i in range(3): # Shoes, which nobody pairs.
        parts += [sph(0.09, 0.07, 0.24, -w / 2 + 0.35 + i * (w - 0.7) / 2 + d * 0.06, 0, 0.12 + 0.05 * math.sin(i + d), ["#4a2f1c", "#6b2a22", "#2a2420"][i] + " r0.6", sides=10) for d in (-1, 1)]
    return prop(parts, script="rome/tiring_rail", merge=True)


def hatboard(w):
    parts = [b(w, 0.14, 0.03, 0, 1.68, 0.015, OAK), b(w + 0.06, 0.03, 0.34, 0, 2.04, 0.17, OAK)] + [b(0.04, 0.24, 0.2, sx * (w / 2 - 0.12), 1.82, 0.1, OAK) for sx in (-1, 1)]
    for i, mat in enumerate(("#8a6a48 r0.9", BLUE, "#7a2f2a r0.9", PALE)): # Boxes of what is out of fashion
        x = -w / 2 + 0.28 + i * (w - 0.56) / 3
        parts += [cyl(0.32, 0.17 + 0.03 * (i % 2), x, 2.07, 0.17, mat), cyl(0.335, 0.04, x, 2.23 + 0.03 * (i % 2), 0.17, mat)]
    return prop(parts, script="rome/tiring_rail", merge=True)


def mirror():
    parts = [s(0.1, 2.16, 0.07, sx * 0.47, 0, 0, OAK) for sx in (-1, 1)] + [b(1.06, 0.12, 0.09, 0, 0.02, 0, OAK), b(1.06, 0.12, 0.09, 0, 2.02, 0, OAK), b(0.9, 1.94, 0.02, 0, 0.12, -0.025, DARK), prism([[-0.5, 0], [0.5, 0], [0.34, 0.1], [0, 0.2], [-0.34, 0.1]], 0.05, 0, 2.14, 0, OAK), sph(0.13, 0.13, 0.05, 0, 2.17, 0.03, GILT)]
    parts += [b(0.1, 0.08, 0.6, sx * 0.47, 0, -0.02, OAK) for sx in (-1, 1)] + [b(0.02, 1.9, 0.02, sx * 0.425, 0.13, 0.04, GILT) for sx in (-1, 1)] + [b(0.85, 0.02, 0.02, 0, y, 0.045, GILT) for y in (0.135, 1.985)] + [hit(1.0, 2.1, 0.1, 0, 0, -0.02)]
    return prop(parts, script="rome/tiring_mirror", merge=True)


def sewing():
    parts = [s(1.9, 0.05, 0.9, 0, 0.84, 0, PALE, r=0.012), *[turned(sx * 0.82, z, 0.84, 0.045, OAK, solid=True) for sx in (-1, 1) for z in (-0.34, 0.34)], b(1.7, 0.05, 0.05, 0, 0.12, -0.34, OAK), b(1.7, 0.05, 0.05, 0, 0.12, 0.34, OAK), hit(1.7, 0.8, 0.8, 0, 0, 0)]
    # Bolts of cloth, a toga half hemmed, shears, thread.
    for i, mat in enumerate((LINEN, BLUE, "#b5852c r0.95", GREEN)):
        parts += [b(0.13, 0.62, 0.13, -0.78 + 0.15 * (i % 3) + 0.075 * (i // 3), 0.895 - 0.62 / 2 + 0.065 + 0.12 * (i // 3), -0.05, mat, shape="cylinder", turn=[90, 0, 0])]
    parts += [b(0.9, 0.012, 0.72, 0.35, 0.89, 0.02, LINEN), b(0.9, 0.013, 0.05, 0.35, 0.8905, 0.36, "#7a2348 r0.9"), *pleats(0.0, 0.8, 0.42, 0.9, 0.46, LINEN, gap=0.09, r=0.05, flare=0.02), b(0.85, 0.05, 0.02, 0.4, 0.46, 0.495, "#7a2348 r0.9")]
    parts += [b(0.16, 0.006, 0.02, 0.0, 0.903, 0.1 + 0.012 * d, IRON, turn=[0, 12 * d, 0]) for d in (-1, 1)] + [lathe([[0.02, 0], [0.026, 0.002], [0.02, 0.006], [0.02, 0]], -0.1, 0.902, 0.1 + 0.03 * d, IRON, sides=12) for d in (-1, 1)]
    parts += [x for i in range(6) for x in (cyl(0.036, 0.05, 0.72 + 0.05 * (i % 3), 0.9, -0.32 + 0.055 * (i // 3), ["#8c1f22", "#27407a", "#d6a13a", "#3f8a5c", "#efe6cc", "#7a2348"][i] + " r0.8"), cyl(0.044, 0.006, 0.72 + 0.05 * (i % 3), 0.95, -0.32 + 0.055 * (i // 3), PALE))] + [sph(0.09, 0.05, 0.09, 0.55, 0.9, -0.3, RED, sides=12)]
    parts += basket(0.24, 0.36, 0.3, 0.0, 0.0, [LINEN, RED, WOOL, "#b5852c r0.95"])
    return prop(parts, merge=True)


def plinthbox():
    parts = [s(0.95, 0.1, 0.72, 0, 0, -0.012, OAK, r=0.01), b(0.76, 0.085, 0.02, 0, 0.008, 0.341, PAPER), b(0.99, 0.02, 0.74, 0, 0.0, -0.012, DARK), hit(0.5, 1.7, 0.4, 0, 0.1, 0)]
    return prop(parts, script="rome/tiring_actor", merge=True)


def stand():
    parts = [s(0.05, 1.05, 0.05, 0, 0, 0, OAK), b(0.5, 0.05, 0.06, 0, 0, 0, OAK), b(0.06, 0.05, 0.5, 0, 0.002, 0, OAK), hit(0.42, 0.55, 0.3, 0, 0.95, 0)] + [b(0.03, 0.24, 0.03, sx * 0.1, 0.03, 0, OAK, turn=[0, 0, sx * 45]) for sx in (-1, 1)]
    return prop(parts, script="rome/tiring_doublet", merge=True)


def chest():
    parts = [s(1.3, 0.56, 0.04, 0, 0, 0.312, "#6b4426 r0.7"), s(1.3, 0.56, 0.04, 0, 0, -0.312, "#5f3a20 r0.7"), *[s(0.04, 0.56, 0.6, sx * 0.63, 0, 0, "#5f3a20 r0.7") for sx in (-1, 1)], b(1.24, 0.22, 0.6, 0, 0.0, 0, DARK)]
    parts += [b(0.05, 0.57, 0.012, x, 0, 0.335, IRON) for x in (-0.6, 0.6)] + [b(1.34, 0.07, 0.68, 0, 0, 0, DARK), b(0.1, 0.13, 0.014, 0, 0.42, 0.334, IRON)]
    parts += [sph(0.55, 0.14, 0.42, x, 0.18, z, mat, sides=12) for x, z, mat in ((-0.3, 0.1, LINEN), (0.15, 0.02, WOOL), (0.4, 0.12, GREEN))]
    parts += [tube([[0, 0, 0], [0.05, 0.02, 0.05], [0.05, 0.02, 0.15], [0, 0, 0.2]], 0.012, IRON, sx * 0.66, 0.34, -0.1) for sx in (1,)]
    return prop(parts, script="rome/tiring_chest", merge=True)


# --- The players' table

def players_table():
    parts = [s(2.7, 0.06, 1.0, 0, 0.72, 0, OAK, r=0.012), *[turned(sx * 1.15, z, 0.72, 0.06, OAK, solid=True) for sx in (-1, 1) for z in (-0.36, 0.36)], *[b(2.3, 0.07, 0.06, 0, 0.1, z, OAK) for z in (-0.36, 0.36)], *[b(0.06, 0.07, 0.7, sx * 1.15, 0.1, 0, OAK) for sx in (-1, 1)], b(2.4, 0.1, 0.8, 0, 0.62, 0, DARK), hit(2.3, 0.7, 0.72, 0, 0, 0)]
    # A runner, bread and cheese, cups, cards, a heap of parts.
    parts += [b(0.5, 0.006, 1.02, 0.1, 0.778, 0, "#5a1c19 r0.95")]
    parts += [lathe([[0, 0], [0.1, 0], [0.13, 0.016], [0.12, 0.018], [0, 0.008]], -0.85, 0.78, -0.18, "#7f7c74 r0.4 m0.7"), sph(0.2, 0.1, 0.13, -0.87, 0.785, -0.18, "#a9743a r0.9", sides=12), lathe([[0, 0], [0.13, 0], [0.13, 0.07], [0, 0.07]], 1.02, 0.78, -0.24, "#d9b45a r0.7", sides=20), b(0.2, 0.004, 0.03, 0.84, 0.782, -0.16, IRON, turn=[0, 30, 0])]
    parts += rolls(0.72, 0.78, 0.28, 7, 2, wide=0.3) + [lathe([[0, 0], [0.035, 0], [0.04, 0.02], [0.034, 0.09], [0.03, 0.09], [0, 0.03]], x, 0.78, z, mat, sides=14) for x, z, mat in ((-1.12, 0.22, CLAY), (-0.6, 0.36, "#7f7c74 r0.4 m0.7"), (1.15, 0.16, CLAY))]
    parts += [lathe([[0, 0], [0.07, 0], [0.09, 0.08], [0.085, 0.16], [0.045, 0.22], [0.055, 0.27], [0.045, 0.27], [0, 0.2]], 1.2, 0.78, -0.02, CLAY, sides=18), tube([[0.05, 0.23, 0], [0.12, 0.22, 0], [0.12, 0.1, 0], [0.085, 0.07, 0]], 0.012, CLAY, 1.2, 0.78, -0.02)]
    parts += [b(0.056, 0.0012, 0.085, -0.4 + 0.07 * i, 0.7825 + 0.0008 * i, -0.32 + 0.02 * math.sin(i * 2), PAPER, turn=[0, 23 * i, 0]) for i in range(6)]
    return prop(parts, merge=True)


def settle():
    parts = [s(2.3, 0.05, 0.5, 0, 0.42, 0, OAK, r=0.01), s(2.3, 1.35, 0.05, 0, 0.02, -0.25, OAK), b(2.36, 0.06, 0.1, 0, 1.36, -0.25, DARK), b(2.2, 0.36, 0.03, 0, 0.05, 0.2, OAK)]
    for sx in (-1, 1):
        parts += [s(0.05, 0.72, 0.5, sx * 1.15, 0, 0, OAK), b(0.07, 0.04, 0.54, sx * 1.15, 0.72, 0, DARK), prism([[-0.24, 0], [-0.04, 0], [-0.24, 0.62]], 0.045, sx * 1.15, 0.74, 0, OAK, turn=[0, -90, 0])]
    parts += [b(0.48, 0.62, 0.014, (i - 1.5) * 0.55, 0.62, -0.22, DARK) for i in range(4)] + [b(0.4, 0.54, 0.014, (i - 1.5) * 0.55, 0.66, -0.216, OAK) for i in range(4)]
    return prop(parts, merge=True, seats=[{"at": [x, 0.47, 0.02], "size": [0.56, 0.1, 0.44]} for x in (-0.76, 0, 0.76)])


def dressing():
    parts = [s(1.5, 0.04, 0.55, 0, 0.74, 0, OAK), *[turned(sx * 0.66, 0.2, 0.74, 0.035, OAK, solid=True) for sx in (-1, 1)], s(1.5, 0.74, 0.03, 0, 0, -0.25, OAK), b(1.52, 0.006, 0.57, 0, 0.78, 0, LINEN), hit(1.4, 0.7, 0.4, 0, 0, -0.05)]
    parts += pleats(-0.74, 0.74, 0.46, 0.78, 0.275, LINEN, gap=0.085, r=0.045, flare=0.015) + [b(1.52, 0.02, 0.02, 0, 0.77, 0.3, "#7a2348 r0.9")]
    # A tin mirror on a foot, for two at a time.
    for x in (-0.36, 0.36):
        parts += [lathe([[0, 0], [0.09, 0], [0.09, 0.012], [0.02, 0.03], [0.014, 0.12], [0, 0.12]], x, 0.786, -0.12, BRONZE, sides=16), lathe([[0, 0], [0.17, 0], [0.18, 0.012], [0.165, 0.022], [0.16, 0.012], [0, 0.012]], x, 1.05, -0.12, BRONZE, sides=28, turn=[80, 0, 0]), lathe([[0, 0], [0.16, 0], [0, 0.004]], x, 1.052, -0.105, "#9ba0a0 r0.32 m0.8", sides=28, turn=[80, 0, 0])]
    # Beards on a line behind it.
    parts += [b(0.04, 1.75, 0.04, sx * 0.73, 0, -0.27, OAK) for sx in (-1, 1)] + [tube([[-0.73, 0.03, 0], [0, 0, 0], [0.73, 0.03, 0]], 0.004, LINEN, 0, 1.68, -0.26, sides=5)]
    for i, mat in enumerate(("#6b4a30", "#8d8a84", "#2a1c16", "#a5532a", "#d8d0bc")):
        x = (i - 2) * 0.27
        parts += [lathe([[0, 0], [0.02, 0.0], [0.05, 0.08], [0.075, 0.15], [0.05, 0.19], [0, 0.19]], x, 1.49, -0.255, mat + " r0.95", sides=9), b(0.012, 0.04, 0.02, x, 1.67, -0.255, PALE)]
    return prop(parts, merge=True)


def cupboard():
    parts = [s(1.3, 0.85, 0.45, 0, 0, 0, OAK), b(1.36, 0.05, 0.5, 0, 0.85, 0, DARK), b(1.3, 1.1, 0.03, 0, 0.9, -0.2, OAK), *[b(0.05, 1.1, 0.3, sx * 0.63, 0.9, -0.07, OAK) for sx in (-1, 1)], *[b(1.24, 0.03, 0.27, 0, y, -0.06, OAK) for y in (1.25, 1.6)], b(1.4, 0.08, 0.38, 0, 2.0, -0.04, DARK), hit(1.3, 2.0, 0.3, 0, 0, -0.06)]
    parts += [b(0.58, 0.66, 0.014, sx * 0.31, 0.1, 0.228, DARK) for sx in (-1, 1)] + [b(0.46, 0.54, 0.014, sx * 0.31, 0.16, 0.232, OAK) for sx in (-1, 1)] + [sph(0.03, 0.03, 0.03, sx * 0.06, 0.45, 0.24, GILT, sides=8) for sx in (-1, 1)]
    parts += [lathe([[0, 0], [0.09, 0], [0.13, 0.014], [0.12, 0.016], [0, 0.006]], -0.42 + 0.28 * i, 1.29, -0.13, "#7f7c74 r0.4 m0.7", sides=18, turn=[74, 0, 0]) for i in range(4)]
    parts += [lathe([[0, 0], [0.035, 0], [0.042, 0.03], [0.036, 0.1], [0.03, 0.1], [0, 0.03]], -0.5 + 0.125 * i, 1.63, -0.04 + 0.03 * (i % 2), [CLAY, "#7f7c74 r0.4 m0.7", GREEN][i % 3], sides=12) for i in range(9)]
    parts += [lathe([[0, 0], [0.08, 0], [0.12, 0.12], [0.1, 0.24], [0.05, 0.3], [0.06, 0.34], [0, 0.34]], -0.42, 0.9, 0.0, CLAY, sides=18), lathe([[0, 0], [0.09, 0], [0.16, 0.08], [0.15, 0.08], [0, 0.02]], 0.05, 0.9, 0.02, CLAY, sides=20), *[sph(0.075, 0.07, 0.075, 0.05 + 0.07 * math.cos(i * 2.1), 0.95 + 0.02 * (i % 2), 0.02 + 0.06 * math.sin(i * 2.1), "#9a3a24 r0.5", sides=10) for i in range(5)]]
    parts += basket(0.17, 0.2, 0.42, 0.9, 0.02, ["#6b1230 r0.6", "#7c1638 r0.6", "#6b1230 r0.6"])
    return prop(parts, merge=True)


# --- The properties

def shelves():
    parts = [b(3.06, 0.06, 0.395, 0, y - 0.06, 0, OAK) for y in (0.86, 1.26, 1.66)] + [s(0.07, 1.9, 0.38, sx * 1.55, 0, 0, OAK) for sx in (-1, 1)] + [b(3.1, 1.75, 0.03, 0, 0.1, -0.2, DARK), b(3.06, 0.06, 0.395, 0, 0.2, 0, OAK), hit(3.1, 1.7, 0.34, 0, 0, -0.02)]
    parts += [b(3.0, 0.05, 0.004, 0, y - 0.055, 0.1985 - 0.002, PAPER) for y in ()]
    # Under them: a drum, helmets, urns for the soothsayer's trade, a ship's beak.
    parts += [cyl(0.44, 0.3, -1.15, 0.26, 0.0, "#7a2f2a r0.6"), cyl(0.46, 0.03, -1.15, 0.27, 0, PALE), cyl(0.46, 0.03, -1.15, 0.54, 0, PALE), cyl(0.43, 0.004, -1.15, 0.57, 0, LINEN)]
    parts += [lathe([[0.13, 0], [0.15, 0.0], [0.135, 0.1], [0.08, 0.17], [0, 0.19]], -0.62 + 0.36 * i, 0.26, 0.02, ["#a8873c r0.4 m0.8", "#8d929a r0.4 m0.8"][i % 2], sides=18) for i in range(3)] + [prism([[-0.12, 0.0], [-0.02, 0.14], [0.12, 0.18], [0.12, 0.26], [-0.04, 0.24], [-0.17, 0.06]], 0.03, -0.62 + 0.36 * i, 0.34, 0.02, "#8c1f22 r0.9", turn=[0, 90, 0]) for i in range(3)]
    parts += [lathe([[0, 0], [0.07, 0], [0.13, 0.14], [0.14, 0.25], [0.07, 0.36], [0.09, 0.41], [0, 0.41]], 0.62 + 0.34 * i, 0.26, 0, [CLAY, "#b9ae98 r0.8"][i % 2], sides=18) for i in range(3)]
    return prop(parts, script="rome/tiring_shelf", merge=True)


def tub():
    parts = [lathe([[0, 0], [0.2, 0], [0.235, 0.25], [0.21, 0.52], [0.195, 0.52], [0.21, 0.25], [0, 0.04]], 0, 0, 0, OAK, sides=18, solid=True)] + [lathe([[r, 0], [r + 0.008, 0], [r + 0.008, 0.04], [r, 0.04], [r, 0]], 0, y, 0, IRON, sides=18) for r, y in ((0.215, 0.08), (0.216, 0.42))]
    for i in range(6): # Spears of lath, and a rolled banner
        a = 1.9 + i * 0.5
        top = [0.2 * math.cos(a), 1.75 + 0.1 * math.sin(i * 2), 0.13 * math.sin(a) - 0.05]
        parts.append(tube([[0.1 * math.cos(a), 0, 0.1 * math.sin(a)], top], 0.012 if i != 2 else 0.03, [PALE, OAK, RED][i % 3], 0, 0.06, 0, sides=7))
        if i != 2:
            parts.append(lathe([[0, 0], [0.012, 0], [0.024, 0.05], [0, 0.17]], top[0], top[1] + 0.05, top[2], "#9ba0a0 r0.4 m0.7", sides=6))
    return prop(parts, script="rome/tiring_tub", merge=True)


def heart():
    parts = [b(0.3, 0.02, 0.2, 0, 0, 0, OAK), *[b(0.3, 0.13, 0.015, 0, 0.02, z, "#5a3a22 r0.7") for z in (-0.0925, 0.0925)], *[b(0.015, 0.13, 0.18, sx * 0.1425, 0.02, 0, "#5a3a22 r0.7") for sx in (-1, 1)], *[b(0.02, 0.152, 0.206, sx * 0.1, 0, 0, IRON) for sx in ()], b(0.26, 0.006, 0.16, 0, 0.02, 0, "#5a1c19 r0.95")]
    return prop(parts, script="rome/tiring_heart", merge=True)


def lutestand():
    parts = [b(0.4, 0.05, 0.05, 0, 0.16, 0.0, OAK), b(0.05, 0.9, 0.05, 0, 0.1, -0.14, OAK, turn=[-8, 0, 0])] + [b(0.04, 0.42, 0.04, sx * 0.17, 0, 0.05, OAK, turn=[-20, 0, 0]) for sx in (-1, 1)] + [b(0.03, 0.06, 0.03, sx * 0.13, 0.2, 0.04, OAK) for sx in (-1, 1)] + [hit(0.4, 0.9, 0.3, 0, 0, 0)]
    return prop(parts, script="rome/tiring_keeper", merge=True)


def rock():
    """Plaster over laths. One side shows how it is done."""
    parts = [sph(1.5, 1.0, 1.0, 0, -0.52, 0, "#8a8478 r0.95", sides=11), sph(0.95, 0.9, 0.8, -0.45, -0.5, 0.12, "#7d776b r0.95", sides=9), sph(0.8, 1.3, 0.62, 0.45, -0.62, -0.18, "#918a7c r0.95", sides=9), s(1.1, 0.44, 0.75, 0, 0, 0, "none"), b(0.56, 0.05, 0.42, -0.02, 0.44, 0.1, "#9a9384 r0.95", r=0.02)]
    parts += [b(0.03, 0.42, 0.03, x, 0, -0.42, PALE, turn=[14, 0, 0]) for x in (-0.3, 0, 0.3)] + [b(0.9, 0.03, 0.03, 0, 0.18, -0.43, PALE)]
    return prop(parts, merge=True, seats=[{"at": [-0.02, 0.49, 0.1], "size": [0.6, 0.1, 0.46]}])


def lion():
    """A lion's skin on a pole, stuffed with straw as far as it goes, from behind. Its head is under a cloth."""
    parts = [s(1.3, 0.09, 0.5, 0, 0, 0, OAK), *[cyl(0.12, 0.09, sx * 0.55, 0, z, DARK, turn=[90, 0, 0]) for sx in (-1, 1) for z in (-0.27, 0.27)]]
    fur, mane = "#b98a45 r0.95", "#6d4220 r0.98"
    parts += [sph(1.05, 0.5, 0.42, -0.05, 0.48, 0, fur), sph(0.5, 0.56, 0.44, -0.42, 0.44, 0, fur), *[lathe([[0, 0], [0.07, 0], [0.075, 0.05], [0.045, 0.1], [0.06, 0.42], [0.08, 0.5], [0, 0.5]], x, 0.09, z, fur, sides=12) for x in (-0.45, 0.36) for z in (-0.13, 0.13)]]
    parts += [sph(0.5, 0.62, 0.56, 0.5, 0.6, 0, mane, sides=14), tube([[0, 0, 0], [-0.2, 0.1, 0], [-0.3, -0.1 + 0.3, 0.05], [-0.38, 0.05, 0.1]], 0.02, fur, -0.62, 0.72, 0), sph(0.1, 0.12, 0.1, -1.0, 0.72, 0.1, mane, sides=9)]
    parts += [lathe([[0.3, 0], [0.33, 0.08], [0.25, 0.3], [0.2, 0.46], [0.08, 0.56], [0, 0.57]], 0.62, 0.68, 0, CANVAS, sides=9), hit(1.3, 1.1, 0.5, 0, 0.09, 0)]
    return prop(parts, merge=True)


def flats():
    """Painted cloths on frames, stacked with their backs out."""
    parts = []
    for i in range(3):
        x, lean, w, h = 0.12 * i - 0.1, -4 - 2 * i, 1.5 - 0.12 * i, 2.7 - 0.25 * i
        z = 0.13 + 0.1 * i
        parts += [b(w, h, 0.012, x, 0.02, z, CANVAS, turn=[lean, 0, 0]), *[b(0.07, h, 0.03, x + sx * (w / 2 - 0.035), 0.02, z + 0.02, PALE, turn=[lean, 0, 0]) for sx in (-1, 1)]]
        parts += [b(w, 0.07, 0.03, x, 0.02 + h * f, z + 0.02 - math.tan(math.radians(-lean)) * h * (f - 0.5), PALE, turn=[lean, 0, 0]) for f in (0.0, 0.5, 0.96)]
    parts.append(hit(1.6, 2.4, 0.4, 0, 0, 0.2))
    return prop(parts, merge=True)


def curtain(w, mat, high=2.9):
    return prop([tube([[-w / 2 - 0.12, 0, 0], [w / 2 + 0.12, 0, 0]], 0.022, DARK, 0, high + 0.02, 0), *[sph(0.08, 0.08, 0.08, sx * (w / 2 + 0.14), high - 0.02, 0, GILT, sides=10) for sx in (-1, 1)], *pleats(-w / 2, w / 2, 0.06, high, 0, mat, gap=0.095, r=0.06, flare=0.03, sides=7),
                 *[b(0.03, 0.05, 0.16, sx * (w / 2 + 0.05), high - 0.01, -0.07, IRON) for sx in (-1, 1)]], merge=True)


def cornerpile():
    parts = [*crate(0.8, 0.5, 0.55), *crate(0.55, 0.36, 0.45, -0.08, 0.5, 0.0, OAK), *basket(0.26, 0.42, 0.72, 0, 0.05, [CRIMSON, LINEN, WOOL])]
    parts += rolls(-0.05, 0.875, 0.05, 6, 3, long=0.5, r=0.035, wide=0.4)
    return prop(parts, merge=True)


def rug(w, d, mat, edge):
    parts = [b(w, 0.012, d, 0, 0, 0, mat), *[b(w - 0.3, 0.003, 0.08, 0, 0.012, sz * (d / 2 - 0.15), edge) for sz in (-1, 1)], *[b(0.08, 0.003, d - 0.3, sx * (w / 2 - 0.15), 0.012, 0, edge) for sx in (-1, 1)]]
    n = int(w / 0.5)
    parts += [b(0.26, 0.003, 0.26, (i - (n - 1) / 2) * 0.46, 0.012, (k - 0.5) * 0.7, edge, turn=[0, 45, 0]) for i in range(n) for k in range(2)] + [b(0.13, 0.004, 0.13, (i - (n - 1) / 2) * 0.46, 0.0125, (k - 0.5) * 0.7, mat, turn=[0, 45, 0]) for i in range(n) for k in range(2)]
    parts += [b(0.012, 0.006, 0.07, -w / 2 + 0.03 + i * (w - 0.06) / 40, 0, sz * (d / 2 + 0.03), LINEN) for i in range(41) for sz in (-1, 1)]
    return prop(parts, merge=True)


def banner(mat, sign, w=0.95, h=1.9):
    """A cloth hung from a beam on a pole, with a device sewn on both sides. Its top is at y = 0."""
    parts = [b(w + 0.2, 0.05, 0.05, 0, -0.05, 0, DARK, shape="box"), *[sph(0.08, 0.08, 0.08, sx * (w / 2 + 0.12), -0.065, 0, GILT, sides=8) for sx in (-1, 1)]]
    parts += [b(w, h, 0.012, 0, -h - 0.05, 0, mat), *[b(w / 5 * 0.96, 0.16, 0.012, (i - 2) * w / 5, -h - 0.19, 0, mat) for i in (0, 2, 4)], b(w, 0.05, 0.018, 0, -h + 0.04, 0, GILT), b(w, 0.05, 0.018, 0, -0.2, 0, GILT)]
    for z in (0.012, -0.012):
        if sign == "sun":
            parts += [cyl(0.34, 0.01, 0, -1.02, z, GILT, turn=[90, 0, 0]), *[b(0.035, 0.17, 0.008, 0.27 * math.sin(math.tau * i / 12), -1.1 + 0.27 * math.cos(math.tau * i / 12), z, GILT, turn=[0, 0, -30 * i]) for i in range(12)]]
        else:
            parts += [sph(0.16, 0.055, 0.012, 0.25 * math.cos(a) * 0.9, -1.0 + 0.29 * math.sin(a), z, GILT, sides=8) for a in [math.tau * i / 14 for i in range(14)]] + [b(0.05, 0.5, 0.008, 0, -1.22, z, "#c4c8cc r0.5 m0.4"), b(0.2, 0.04, 0.012, 0, -0.86, z, GILT), b(0.035, 0.13, 0.012, 0, -0.83, z, DARK)]
    return prop(parts, merge=True)


def paint_table():
    """Where the scenery is painted: a wing half done, pots, brushes, a cloth on the floor."""
    parts = [b(2.2, 0.006, 1.7, 0, 0, 0, CANVAS)] + [sph(0.1 + 0.05 * (i % 3), 0.004, 0.09 + 0.03 * (i % 2), 0.95 * math.sin(i * 2.2), 0.005, 0.7 * math.cos(i * 1.7), ["#27407a", "#8c1f22", "#d6a13a", "#3f7a5c"][i % 4] + " r0.6", sides=9) for i in range(12)]
    # A tall easel with a tree on it, sky behind.
    parts += [s(0.07, 2.5, 0.07, sx * 0.62, 0, -0.42, OAK, turn=[-6, 0, 0]) for sx in (-1, 1)] + [b(1.5, 0.06, 0.1, 0, 0.5, -0.22, OAK), b(1.4, 1.75, 0.03, 0, 0.56, -0.3, "#9db3b5 r0.95", turn=[-6, 0, 0])]
    lean = lambda y: -0.268 - 0.105 * (y - 1.435)
    parts += [b(0.16, 0.8, 0.006, 0.12, 0.62, lean(1.02) , "#5a4028 r0.9", turn=[-6, 0, 3]), b(1.38, 0.26, 0.006, 0, 0.575, lean(0.7), "#7a8a4c r0.95", turn=[-6, 0, 0])]
    parts += [sph(0.4 + 0.1 * (i % 2), 0.34, 0.012, 0.12 + 0.3 * math.cos(i * 1.25), 1.3 + 0.2 * math.sin(i * 1.25), lean(1.47 + 0.2 * math.sin(i * 1.25)) + 0.004 + i * 0.001, ["#3e5c3a r0.95", "#56743f r0.95", "#6b8a48 r0.95"][i % 3], sides=11) for i in range(6)]
    for i, mat in enumerate(("#27407a", "#8c1f22", "#d6a13a", "#3f7a5c", "#e8dcc4")):
        x, z = 0.35 + 0.2 * (i % 3), 0.2 + 0.24 * (i // 3)
        parts += [lathe([[0, 0], [0.08, 0], [0.09, 0.17], [0.083, 0.17], [0.076, 0.13], [0, 0.13]], x, 0.006, z, CLAY, sides=14, solid=True), cyl(0.15, 0.004, x, 0.136, z, mat + " r0.3")]
    parts += [b(0.34, 0.03, 0.24, -0.62, 0.42, 0.3, OAK), *[b(0.04, 0.42, 0.04, -0.62 + sx * 0.13, 0, 0.3 + sz * 0.08, OAK) for sx in (-1, 1) for sz in (-1, 1)], tube([[0, 0, 0], [0.32, 0.02, 0.02]], 0.012, PALE, -0.78, 0.46, 0.27, sides=6), b(0.09, 0.025, 0.05, -0.42, 0.465, 0.29, "#3a2a1c r0.95")]
    return prop(parts, merge=True)


def shields():
    """Three round shields and two spears on a wall."""
    parts = [tube([[-0.95 * d, 0, 0.05], [0.95 * d, 1.5, 0.07]], 0.014, OAK, 0, 0, 0, sides=7) for d in (-1, 1)] + [lathe([[0, 0], [0.016, 0], [0.03, 0.06], [0, 0.22]], 0.95 * d, 1.48, 0.07, "#9ba0a0 r0.4 m0.7", sides=8, turn=[0, 0, -52 * d]) for d in (-1, 1)]
    for x, y, mat in ((-0.62, 0.62, BLUE), (0.62, 0.62, RED), (0, 0.95, "#a8873c r0.45 m0.7")):
        parts += [lathe([[0, 0], [0.33, 0], [0.34, 0.02], [0.3, 0.03], [0.12, 0.08], [0.1, 0.12], [0, 0.14]], x, y - 0.07, 0.15, mat, sides=26, turn=[90, 0, 0]), lathe([[0.31, 0], [0.345, 0.005], [0.345, 0.03], [0.31, 0.035], [0.31, 0]], x, y - 0.0175, 0.1, GILT, sides=26, turn=[90, 0, 0])]
        parts += [sph(0.045, 0.045, 0.03, x + 0.22 * math.cos(math.tau * i / 8), y - 0.02 + 0.22 * math.sin(math.tau * i / 8), 0.135, GILT, sides=7) for i in range(8)]
    return prop(parts, merge=True)


def throne():
    """Caesar's chair: gilt in front, and packing-case behind."""
    parts = [s(0.78, 0.1, 0.72, 0, 0, 0, OAK), s(0.66, 0.34, 0.56, 0, 0.1, -0.02, "#a8822f r0.5 m0.4"), b(0.6, 0.08, 0.52, 0, 0.42, 0.0, "#6d1a18 r0.95", r=0.03), s(0.66, 1.0, 0.07, 0, 0.42, -0.28, "#a8822f r0.5 m0.4"), b(0.5, 0.6, 0.03, 0, 0.6, -0.235, "#6d1a18 r0.95", r=0.012), b(0.7, 1.35, 0.02, 0, 0.08, -0.33, PALE)]
    for sx in (-1, 1):
        parts += [b(0.07, 0.3, 0.07, sx * 0.31, 0.42, 0.2, GILT), b(0.09, 0.05, 0.56, sx * 0.31, 0.7, -0.02, GILT, r=0.015), sph(0.1, 0.1, 0.1, sx * 0.31, 0.7, 0.25, GILT, sides=10), sph(0.11, 0.13, 0.11, sx * 0.29, 1.42, -0.28, GILT, sides=10), b(0.05, 1.3, 0.03, sx * 0.25, 0.1, -0.35, OAK)]
    parts += [lathe([[0.1, 0], [0.13, 0.01], [0.13, 0.03], [0.1, 0.035], [0.1, 0]], 0, 1.42, -0.27, GILT, sides=18, turn=[90, 0, 0])]
    return prop(parts, merge=True, seats=[{"at": [0, 0.5, 0.03], "size": [0.54, 0.1, 0.46]}])


def makers_table():
    """Where the properties are made: glue, plaster hands, half a crown, and beets."""
    parts = [s(2.1, 0.06, 0.8, 0, 0.8, 0, PALE, r=0.01), *[s(0.09, 0.8, 0.09, sx * 0.93, 0, sz * 0.3, OAK) for sx in (-1, 1) for sz in (-1, 1)], b(1.9, 0.04, 0.66, 0, 0.2, 0, OAK), *[b(2.0, 0.1, 0.03, 0, 0.7, sz * 0.36, OAK) for sz in (-1, 1)], hit(1.9, 0.75, 0.66, 0, 0, 0)]
    parts += [lathe([[0, 0], [0.09, 0], [0.12, 0.12], [0.115, 0.16], [0.1, 0.16], [0, 0.1]], -0.75, 0.86, -0.1, IRON, sides=16), tube([[0, 0, 0], [0.06, 0.22, -0.02]], 0.008, PALE, -0.75, 0.95, -0.1, sides=6)]
    parts += [sph(0.1, 0.1, 0.1, -0.35 + 0.1 * (i % 3), 0.86 + 0.07 * (i // 3), 0.12 + 0.05 * (i // 3), "#6b1230 r0.6", sides=10) for i in range(5)] + [tube([[0, 0, 0], [0.02, 0.05, 0.02], [0.06, 0.08, 0.05]], 0.006, "#7c1638 r0.7", -0.35 + 0.1 * i, 0.94, 0.12, sides=5) for i in range(3)]
    parts += [lathe([[0, 0], [0.06, 0], [0.13, 0.07], [0.125, 0.07], [0, 0.02]], -0.02, 0.86, -0.18, CLAY, sides=20), cyl(0.2, 0.004, -0.02, 0.91, -0.18, "#5a0f28 r0.2")]
    parts += [lathe([[0.09, 0], [0.095, 0], [0.095, 0.045], [0.09, 0.045], [0.09, 0]], 0.35, 0.86, 0.1, "#d6a13a r0.4 m0.6", sides=22), b(0.4, 0.002, 0.26, 0.36, 0.86, 0.1, PAPER), *[sph(0.09, 0.05, 0.035, 0.2 + 0.055 * i, 0.862, -0.2 + 0.02 * math.sin(i * 3), "#cfa03a r0.5 m0.5", sides=7) for i in range(6)]]
    parts += [b(0.28, 0.02, 0.035, 0.78, 0.86, 0.15, "#8d8a84 r0.4 m0.7", turn=[0, 25, 0]), cyl(0.035, 0.13, 0.86, 0.87, -0.15, OAK, turn=[0, 0, 90]), b(0.05, 0.05, 0.11, 0.78, 0.86, -0.15, IRON)]
    parts += [*basket(0.24, 0.34, -0.55, 0.24, 0, ["#6b1230 r0.6", "#7c1638 r0.6", "#6b1230 r0.6"]), s(0.5, 0.32, 0.4, 0.15, 0.24, 0, PALE), b(0.52, 0.03, 0.42, 0.15, 0.56, 0, OAK), lathe([[0, 0], [0.1, 0], [0.15, 0.14], [0.13, 0.28], [0.07, 0.3], [0, 0.3]], 0.68, 0.24, 0, CLAY, sides=16)]
    return prop(parts, merge=True)


def ladder(h=3.6):
    parts = [b(0.07, h, 0.05, sx * 0.24, 0, 0.42, OAK, turn=[-12, 0, 0]) for sx in (-1, 1)]
    parts += [b(0.46, 0.04, 0.035, 0, 0.3 + 0.32 * i, 0.42 + (h / 2 - 0.3 - 0.32 * i) * math.sin(math.radians(12)), PALE) for i in range(10)] + [hit(0.55, 1.8, 0.5, 0, 0, 0.6)]
    return prop(parts, merge=True)


def drum():
    """A thunder run's big brother: a great drum on a cradle."""
    parts = [cyl(1.0, 0.7, 0, 0.42, 0, "#7a2f2a r0.6", turn=[90, 0, 0]), *[cyl(1.04, 0.05, 0, 0.745, z, PALE, turn=[90, 0, 0]) for z in (-0.33, 0.33)], *[cyl(0.97, 0.01, 0, 0.765, z, LINEN, turn=[90, 0, 0]) for z in (-0.356, 0.356)], s(0.9, 0.12, 0.6, 0, 0, 0, OAK), *[b(0.09, 0.42, 0.62, sx * 0.4, 0.1, 0, OAK, turn=[0, 0, sx * -30]) for sx in (-1, 1)], hit(0.9, 1.2, 0.7, 0, 0, 0)]
    parts += [b(0.012, 0.012, 0.72, 0.505 * math.cos(math.tau * i / 14), 0.764 + 0.505 * math.sin(math.tau * i / 14), 0, LINEN, turn=[0, 0, 0]) for i in range(14)]
    return prop(parts, merge=True)


def rope():
    parts = [lathe([[0.11, 0], [0.14, 0.03], [0.11, 0.06], [0.08, 0.03], [0.11, 0]], 0, 0.045 * i, 0, "#8a744a r0.95", sides=16) for i in range(4)]
    return prop(parts, merge=True)


REMARK = lambda: prop([], script="rome/tiring_remark")
PROPS = {
    "rome_tiring_panel": panel(), "rome_tiring_panel_short": panel(2.0, brace=-1), "rome_tiring_truss_east": truss(11.7), "rome_tiring_truss_north": truss(9.7),
    "rome_tiring_partition": partition(7.3), "rome_tiring_hoop": hoop(), "rome_tiring_theatre": theater(), "rome_tiring_bench": bench(), "rome_tiring_short_bench": bench(1.5),
    "rome_tiring_rack": prop(rack(2.5), script="rome/tiring_rack", merge=True), "rome_tiring_workbench": workbench(), "rome_tiring_desk": desk(), "rome_tiring_press": press(), "rome_tiring_typecase": typecase(),
    "rome_tiring_pigeonholes": pigeonholes(), "rome_tiring_rail": rail(2.1), "rome_tiring_hatboard": hatboard(2.2), "rome_tiring_mirror": mirror(), "rome_tiring_sewing": sewing(),
    "rome_tiring_actor": plinthbox(), "rome_tiring_doublet": stand(), "rome_tiring_chest": chest(), "rome_tiring_players_table": players_table(), "rome_tiring_settle": settle(),
    "rome_tiring_dressing": dressing(), "rome_tiring_cupboard": cupboard(), "rome_tiring_shelf": shelves(), "rome_tiring_bier": prop([hit(2.0, 0.57, 0.62, 0, 0, 0)], script="rome/tiring_bier"),
    "rome_tiring_tub": tub(), "rome_tiring_heart": heart(), "rome_tiring_lute": lutestand(), "rome_tiring_rock": rock(), "rome_tiring_lion": lion(), "rome_tiring_flats": flats(),
    "rome_tiring_curtain_red": curtain(2.4, CRIMSON), "rome_tiring_curtain_canvas": curtain(1.7, CANVAS), "rome_tiring_curtain_blue": curtain(2.4, "#25405a r0.95"), "rome_tiring_pile": cornerpile(), "rome_tiring_rope": rope(),
    "rome_tiring_rug": rug(3.4, 1.7, "#5d1d1c r0.98", "#b08a48 r0.95"), "rome_tiring_rug_blue": rug(2.6, 1.5, "#24394a r0.98", "#a89468 r0.95"), "rome_tiring_banner_sun": banner("#25405a r0.95", "sun"), "rome_tiring_banner_laurel": banner(CRIMSON, "laurel"), "rome_tiring_easel": paint_table(), "rome_tiring_shields": shields(), "rome_tiring_throne": throne(), "rome_tiring_makers": makers_table(), "rome_tiring_ladder": ladder(), "rome_tiring_drum": drum(),
    "rome_tiring_cushion": prop([], script="rome/tiring_cushion"), "rome_tiring_remark": REMARK(), "rome_tiring_candle": prop([], script="rome/tiring_candle"),
    "rome_tiring_low_table": prop([s(0.5, 0.04, 0.4, 0, 0.6, 0, OAK, r=0.01), *[turned(sx * 0.19, z, 0.6, 0.03, OAK) for sx in (-1, 1) for z in (-0.14, 0.14)], b(0.42, 0.03, 0.32, 0, 0.14, 0, OAK), hit(0.42, 0.6, 0.32, 0, 0, 0)], merge=True),
}


def small(id, x, z, yaw, y, prompt, lines, thing="", **k):
    return P(id, "rome_tiring_remark", x, z, yaw, y, prompt=prompt, lines=lines, **({"thing": thing} if thing else {}), **k)


def notice(id, x, z, yaw, y, text):
    return P(id, "document", x, z, yaw, y, text="rome_tiring/" + text, standing=True, fixed=True)


def place():
    T = "rome_tiring_"
    props = []
    # Half-timbering round both rooms. A panel is 3 m wide, with its post at its left end.
    n = 0
    def wall_of(spots, yaw, kind="panel"):
        nonlocal n
        for x, z in spots:
            n += 1
            props.append(P(f"tiring_panel_{n}", T + kind, x, z, yaw))
    wall_of([(x, -14.85) for x in (-6.35, -3.35, 3.35, 6.35)], 0)
    wall_of([(x, -14.85) for x in (9.6, 12.6, 15.6, 18.35)], 0)
    wall_of([(19.85, z) for z in (-13.35, -10.35, -7.35, -4.35, -1.35, 1.65, 4.65, 7.65, 10.65, 13.35)], -90)
    wall_of([(x, 14.85) for x in (9.6, 12.6, 15.6, 18.35)], 180)
    wall_of([(x, -5.1) for x in (-6.35, -3.35, 3.35, 6.35)], 180)
    wall_of([(0, -5.1), (0, -14.85)], 180)
    props[-1]["yaw"] = 0
    wall_of([(8.1, -11.4)], 90)
    wall_of([(8.1, 7.25)], 90)
    wall_of([(-7.9, -11.4), (7.9, -11.4)], 90)
    props[-1]["yaw"] = -90
    # Beams
    props += [P(f"tiring_beam_{i}", T + "truss_east", 13.98, z, 0, 4.42) for i, z in enumerate((-12.6, -6.5, 4.6, 10.6))]
    props += [P(f"tiring_tie_{i}", T + "truss_north", x, -9.98, 90, 4.42) for i, x in enumerate((-4.0, 4.0))]
    hoops = [(-5.6, -8.6), (0.0, -9.6), (5.6, -9.4), (14.2, -10.0), (16.2, -2.4), (15.2, 8.4), (11.4, 12.4)]
    props += [P(f"tiring_hoop_{i}", T + "hoop", x, z, 0, 3.15) for i, (x, z) in enumerate(hoops)]
    props += [P("tiring_partition_north", T + "partition", 16.2, -6.5), P("tiring_partition_south", T + "partition", 16.2, 4.6)]

    # The toy theater, between its curtains.
    props += [P("tiring_theatre", T + "theatre", 0, -13.2), P("tiring_theatre_curtain_west", T + "curtain_blue", -3.3, -14.6), P("tiring_theatre_curtain_east", T + "curtain_blue", 3.3, -14.6),
              P("tiring_bench", T + "bench", 0, -10.3, 180, rep=None), P("tiring_bench_back", T + "short_bench", -1.9, -9.95, 165), P("tiring_bench_side", T + "short_bench", 1.9, -9.95, 195),
              notice("tiring_toy_card", 1.86, -13.18, 0, 1.75, "toy")]
    props[-1]["at"] = [2.75, -14.4]
    # Puppets and the bench they are mended on.
    props += [P("tiring_rack", T + "rack", -6.34, -14.74, 0, None, None, None, None, hung="caesar,brutus,cassius,antony,portia,calpurnia,soothsayer,casca,poet,lucius", turns=True, high=1.62),
              P("tiring_workbench", T + "workbench", -7.48, -11.9, 90), P("tiring_workbench_candle", T + "candle", -7.62, -12.55, 90, 0.87),
              small("tiring_spare_heads", -7.38, -11.7, 90, 0.87, "Turn over a head", "Smooth on this side too.|Five heads, unpainted. They will do for anybody.|This one has a pencil cross where a mouth might go. Somebody thought better of it.", noise="rome_tiring_wood_1", pitch=1.5, size=[0.2, 0.14, 0.42], at=[0, 0.06, 0]),
              P("tiring_workbench_stool", "rome_stool", -6.8, -11.9, 90)]
    props += [P("tiring_rug", T + "rug", 0, -11.75), P("tiring_banner_0", T + "banner_sun", -4.0, -8.4, 90, 4.4), P("tiring_banner_1", T + "banner_laurel", 4.0, -8.4, 90, 4.4), P("tiring_motto_holder", T + "rope", -4.2, -14.35),
              carve("tiring_motto", 0, -13.075, 0, 0.29, "ALL ROME IN LITTLE", 0.058, material="#efcf82 r0.6", spacing=0.05), P("tiring_easel", T + "easel", -3.9, -11.9, 35), small("tiring_easel_sign", -3.85, -11.85, 35, 1.2, "Touch the painted tree", "Wet. You leave a small green thumbprint, and it makes quite a good bird.|Wet still. It has been drying since the play before.", noise="rome_tiring_ink", pitch=1.4, size=[1.2, 1.2, 0.3], at=[0, 0, -0.2]),
              P("tiring_basket_north", T + "pile", 7.2, -6.35, -90), P("tiring_flats_north", T + "flats", -7.86, -6.2, 90)]
    # The press, and the paper that has come off it.
    props += [P("tiring_press", T + "press", -4.9, -5.75, 180), P("tiring_typecase", T + "typecase", -6.7, -5.65, 180), P("tiring_press_pile", T + "pile", -3.2, -5.6, 180)]
    # The prompter's corner.
    props += [P("tiring_book", T + "desk", 5.4, -12.9), P("tiring_book_candle_0", T + "candle", 5.12, -13.17, 0, 1.27), P("tiring_book_candle_1", T + "candle", 5.7, -13.17, 0, 1.27),
              P("tiring_pigeonholes", T + "pigeonholes", 6.6, -14.55), P("tiring_prompter_stool", "rome_stool", 6.5, -12.6, 70), notice("tiring_rules", 7.72, -11.55, -90, 1.62, "rules"), P("tiring_prompt_rope", T + "rope", 4.3, -14.3)]
    # On the wall that backs onto the elevator: the board, more parts, and a bench under it.
    props += [P("tiring_parts", T + "pigeonholes", 4.6, -5.45, 180), P("tiring_wall_bench", T + "bench", 0.7, -5.4, 180), notice("tiring_cast_wall", 0.35, -5.24, 180, 1.62, "cast"), notice("tiring_rules_two", 1.35, -5.24, 180, 1.62, "rules"),
              P("tiring_wall_curtain", T + "curtain_canvas", -1.5, -5.3, 180)]
    props += [paper("tiring_roll_casca", 4.25, -5.5, 172, 1.99, "rome_tiring/roll_casca")]
    props.pop() # Too high to read there: the rolls are on the players' table.

    # The wardrobe.
    props += [P("tiring_mirror", T + "mirror", 11.5, -14.3), P("tiring_rail_cloaks", T + "rail", 14.2, -14.2, clothes="crimson,holes,blue,mustard,soldier", apart=0.37), P("tiring_rail_gowns", T + "rail", 17.2, -14.2, clothes="toga,green,citizen,sacking,gauze", apart=0.37),
              P("tiring_hats", T + "hatboard", 8.22, -12.0, 90, clothes="laurel,felt,hood,veil,feather,helmet", apart=0.35, high=1.75), P("tiring_actor", T + "actor", 18.7, -11.0, -90), P("tiring_doublet", T + "doublet", 18.9, -8.6, -90),
              P("tiring_chest", T + "chest", 15.6, -7.0, 180), P("tiring_rug_wardrobe", T + "rug_blue", 11.9, -12.7), P("tiring_sewing", T + "sewing", 14.0, -10.9), P("tiring_sewing_stool", "rome_stool", 14.3, -10.1), P("tiring_sewing_candle", T + "candle", 13.75, -11.2, 0, 0.89),
              notice("tiring_wardrobe_list", 19.68, -12.6, -90, 1.6, "wardrobe"), notice("tiring_errors", 13.6, -6.62, 180, 1.55, "errors"), P("tiring_wardrobe_pile", T + "pile", 18.2, -7.05, 180), P("tiring_wardrobe_bench", T + "short_bench", 8.8, -13.1, 90)]
    # The players' table and what is round it.
    props += [P("tiring_players_table", T + "players_table", 16.2, -2.6), P("tiring_players_bench_0", T + "bench", 16.2, -1.75), P("tiring_players_bench_1", T + "bench", 16.2, -3.45, 180),
              paper("tiring_wages", 15.75, -2.45, 8, 0.785, "rome_tiring/wages"), paper("tiring_cast", 16.45, -2.6, -14, 0.787, "rome_tiring/cast"), paper("tiring_casca", 16.9, -2.75, 12, 0.785, "rome_tiring/roll_casca"), paper("tiring_crowd", 17.12, -2.72, -9, 0.785, "rome_tiring/roll_crowd"),
              P("tiring_table_candle_0", T + "candle", 16.05, -2.72, 0, 0.785), P("tiring_table_candle_1", T + "candle", 17.4, -2.3, 0, 0.785),
              small("tiring_tankard", 15.22, -2.5, 30, 0.782, "Drink from the tankard", "Small beer, and flat since 1599.|Better on the second try. Or you are.|It is never quite empty. Nobody has complained.", "tankard", noise="penthouse_sip", tip=0.7, lift=0.12, size=[0.16, 0.18, 0.14], at=[0, 0.07, 0]),
              small("tiring_sweets", 15.95, -2.2, 0, 0.785, "Take a sweet", "Aniseed.|A rose one. It tastes of somebody’s grandmother’s glove.|Sugar over something that was once an almond.|This one is a pearl button. You put it back.", "sweets", noise="rome_tiring_tick", pitch=1.6, size=[0.22, 0.1, 0.22], at=[0, 0.04, 0]),
              small("tiring_purse", 15.5, -2.95, 40, 0.785, "Weigh the purse", "Seventy-five drachmas, all lead. Every citizen gets one, and gives it back at the door.", "purse", noise="rome_tiring_clash", pitch=1.8, lift=0.1, size=[0.22, 0.12, 0.16], at=[0.03, 0.05, 0]),
              P("tiring_dressing", T + "dressing", 19.35, 1.4, -90), P("tiring_dressing_stool", "rome_stool", 18.6, 1.4, 90), P("tiring_dressing_candle_0", T + "candle", 19.42, 0.78, -90, 0.787), P("tiring_dressing_candle_1", T + "candle", 19.42, 2.02, -90, 0.787),
              small("tiring_powder", 19.22, 1.0, -90, 0.787, "Pat on some powder", "White, for ghosts and for senators who have just been told something.|You sneeze. Somewhere, an army takes it for a signal.", "puff", noise="rome_tiring_cloth", pitch=1.7, lift=0.14, size=[0.15, 0.14, 0.15], at=[0, 0.06, 0]),
              small("tiring_pots", 19.25, 1.42, -90, 0.787, "Open the paint pots", "Red for generals, white for ghosts, blue for the cold. There is no black, for eyes. Nobody here has needed it.|A thumbprint in the red. It is about your size.", "pots", noise="rome_tiring_tick", size=[0.28, 0.09, 0.2], at=[0, 0.04, 0.03]),
              small("tiring_beard", 19.18, 1.82, -90, 0.785, "Try the spare beard", "Cassius, Act 5. It tickles and it smells of glue.|It suits you, as far as anybody can tell.", "beard", noise="rome_tiring_cloth", pitch=1.3, lift=0.2, tip=-0.8, size=[0.22, 0.12, 0.26], at=[0, 0.05, 0]),
              small("tiring_call_bell", 19.18, 0.62, -90, 0.787, "Ring the call-bell", "“Beginners, please.” It is only you, so you begin.|You are on in no time at all.|A long way down, on the ground floor, a crowd stops talking. Then it starts again.", "bell", noise="rome_tiring_bell", tip=0.4, lift=0.06, size=[0.13, 0.16, 0.13], at=[0, 0.07, 0]),
              paper("tiring_ivy", 19.3, 2.13, -80, 0.788, "rome_tiring/ivy"),
              P("tiring_settle", T + "settle", 15.6, 4.1, 180), P("tiring_settle_table", T + "low_table", 17.3, 4.05, 180), P("tiring_settle_candle", T + "candle", 17.35, 4.05, 180, 0.64),
              P("tiring_cushion", T + "cushion", 15.6, 4.08, 180, 0.47, spots="-0.78,0,0.02;0.78,0,0.02;-3.0,-0.025,2.68"), P("tiring_cupboard", T + "cupboard", 19.5, -4.4, -90), P("tiring_table_curtain", T + "curtain_red", 19.68, -1.55, -90)]
    # The properties.
    props += [P("tiring_shelf", T + "shelf", 15.2, 14.5, 180), P("tiring_bier", T + "bier", 15.6, 9.4), P("tiring_tub", T + "tub", 18.0, 14.3, 200), P("tiring_heart_table", T + "low_table", 12.4, 14.45, 180), P("tiring_heart", T + "heart", 12.4, 14.45, 180, 0.64),
              P("tiring_lute", T + "lute", 8.5, 8.9, 90, what="lute", at=[0, 0.2, 0.02], lean=-0.14), P("tiring_flats", T + "flats", 8.14, 7.0, 90), P("tiring_rock", T + "rock", 18.2, 7.9, -100), P("tiring_lion", T + "lion", 18.4, 11.0, 75),
              P("tiring_prop_pile", T + "pile", 18.6, 5.2, 0), P("tiring_prop_rope", T + "rope", 10.9, 14.3), P("tiring_prop_pile_south", T + "pile", 9.2, 14.35, 180), P("tiring_prop_bench", T + "bench", 14.6, 5.15),
              small("tiring_rock_sign", 18.1, 7.4, -100, 0.55, "Knock on the rock", "Plaster and laths. Brutus sits on it gently, and so should you.", noise="rome_tiring_wood_0", pitch=1.3, size=[0.3, 0.2, 0.3], at=[0.5, -0.1, 0]),
              small("tiring_lion_sign", 18.4, 11.0, 75, 0.7, "Pat the lion", "Straw. It glared upon Casca, and went surly by.|Its head is under a cloth, so as not to upset the crowd.|Something inside it crackles. A letter, or a mouse, or Act 6.", noise="rome_tiring_cloth", pitch=0.8, size=[1.0, 0.5, 0.5], at=[-0.1, 0.1, 0])]
    props += [P("tiring_shields", T + "shields", 19.68, 13.0, -90, 1.35), P("tiring_shields_west", T + "shields", 8.16, 13.7, 90, 1.35), P("tiring_throne", T + "throne", 12.4, 5.3, 0), P("tiring_makers", T + "makers", 12.6, 9.0, 90), P("tiring_ladder", T + "ladder", 9.0, 5.9, 90), P("tiring_drum", T + "drum", 17.0, 5.6, 0),
              small("tiring_drum_sign", 17.0, 5.6, 0, 0.765, "Strike the great drum", "Alarum. Everyone who is dead may get up.|Excursions. Nobody comes.|You feel it in the floor, and two floors down a crow says something.", noise="rome_tiring_drum", pitch=0.7, size=[0.9, 0.9, 0.1], at=[0, 0, 0.38]),
              small("tiring_beets", 12.6, 9.0, 90, 0.87, "Smell the beets", "Earth and sugar. Three and thirty wounds, at two beets a wound.|One has been nibbled, by a small and unrepentant citizen.", noise="rome_tiring_cloth", pitch=1.8, size=[0.36, 0.2, 0.26], at=[-0.27, 0.07, 0.14]), P("tiring_makers_stool", "rome_stool", 13.4, 9.3, 90), P("tiring_makers_candle", T + "candle", 12.42, 8.3, 90, 0.87),
              P("tiring_banner_2", T + "banner_sun", 11.6, 4.6, 0, 4.4), P("tiring_banner_3", T + "banner_laurel", 11.6, -6.5, 0, 4.4), P("tiring_banner_4", T + "banner_sun", 11.0, 10.6, 0, 4.4), P("tiring_rug_players", T + "rug", 16.2, 1.6), P("tiring_shields_wardrobe", T + "shields", 19.68, -8.6, -90, 1.9), P("tiring_prop_flats", T + "flats", 19.8, 7.3, -90),
              P("tiring_trunk", T + "pile", 18.9, -14.2, 180), P("tiring_wardrobe_flats", T + "flats", 9.3, -14.78, 0)]
    # Names on the beams.
    props += [carve("tiring_sign_wardrobe", 14.6, -6.36, 0, 4.57, "WARDROBE", 0.2, material=GILT), carve("tiring_sign_players", 14.6, 4.46, 180, 4.57, "PLAYERS", 0.2, material=GILT), carve("tiring_sign_properties", 14.6, 4.74, 0, 4.57, "PROPERTIES", 0.2, material=GILT),
              carve("tiring_sign_players_north", 14.6, -6.64, 180, 4.57, "WARDROBE", 0.2, material=GILT)]
    props[-4]["set"]["text"], props[-1]["set"]["text"] = "PLAYERS", "WARDROBE"
    props[-3]["set"]["text"], props[-2]["set"]["text"] = "PLAYERS", "PROPERTIES"
    props += [torch("tiring_torch_0", 8.13, -5.7, 90), torch("tiring_torch_1", 19.73, 9.2, -90), torch("tiring_torch_2", -7.87, -10.0, 90)]
    lights = [glow(f"tiring_glow_{i}", x, z, 2.95, 1.1, 6.5) for i, (x, z) in enumerate(hoops)]
    lights += [glow("tiring_glow_theatre", 0, -11.6, 2.0, 0.8, 4.5), glow("tiring_glow_book", 5.4, -12.7, 1.9, 0.8, 3.8), glow("tiring_glow_press", -4.9, -6.9, 2.2, 0.7, 4), glow("tiring_glow_rack", -6.0, -13.4, 2.1, 0.8, 4), glow("tiring_glow_wall", 1.0, -6.4, 2.2, 0.6, 4),
               glow("tiring_glow_mirror", 11.4, -12.6, 2.3, 0.9, 4.5), glow("tiring_glow_rails", 15.8, -12.8, 2.3, 0.9, 5), glow("tiring_glow_actor", 17.4, -9.8, 2.2, 0.8, 4.5), glow("tiring_glow_table", 16.4, -2.5, 1.5, 0.7, 4), glow("tiring_glow_dressing", 18.9, 1.4, 1.4, 0.8, 3.6),
               glow("tiring_glow_settle", 15.8, 3.0, 2.0, 0.6, 4), glow("tiring_glow_shelf", 15.2, 12.9, 2.2, 1.0, 5), glow("tiring_glow_lion", 18.2, 9.4, 2.4, 0.8, 4.5), glow("tiring_glow_lute", 9.8, 7.8, 2.2, 0.8, 4.5), glow("tiring_glow_landing", 11.4, -6.0, 2.4, 0.7, 4.5)]
    rooms = [room("tiring_north", [-8, -15, 8, -5], TIMBER, TIMBER, 5.2), room("tiring_east", [8, -15, 20, 15], TIMBER, TIMBER, 5.2)]
    return {"rooms": on(3, *rooms), "props": on(3, *props), "lights": on(3, *lights)}


def view(name, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "level": 34, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


def used(name, x, z, yaw, prop):
    return view(name, x, z, yaw, station=f"Generated/Props/{prop}/Station", use=True)


VIEWS = [
    view("north", -6.8, -7.0, -50, 0), view("north_east", 6.9, -6.6, 40, 0), view("theatre", 0, -9.0, 0, 0), used("theatre_use", 0, -11, 0, "TiringTheatre"), view("rack", -5.6, -12.4, 20, -2),
    used("book", 5.4, -12, 0, "TiringBook"), view("book_corner", 4.0, -10.6, -35, -4), view("press", -4.6, -8.2, 180, -2), used("press_use", -4.9, -7, 180, "TiringPress"), view("south_wall", 1.5, -9.0, 180, 0),
    view("wardrobe", 9.3, -8.0, -50, 0), view("mirror", 11.4, -11.9, 0, -3), view("rails", 15.6, -12.3, 0, -4), used("actor", 17, -11, -90, "TiringActor"), view("chest", 15.8, -9.0, 180, -12), view("doublet", 17.2, -9.0, -90, -6), view("hats", 10.2, -11.9, 90, 0),
    view("players", 12.6, 0.4, -50, -4), view("table", 16.2, -1.2, 0, -28), view("dressing", 17.9, 1.4, -90, -12), view("settle", 15.6, 1.4, 180, -8),
    view("properties", 9.6, 5.4, -140, 0), view("shelf", 15.2, 12.2, 180, -3), used("shelf_use", 15, 13, 180, "TiringShelf"), view("bier", 14.2, 11.3, -25, -14), view("lion", 16.2, 10.0, -100, -10), view("lute", 10.8, 8.0, 90, -5),
]
