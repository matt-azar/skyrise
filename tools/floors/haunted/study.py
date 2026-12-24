"""The library, the bookcase that is a door, and Adelaide's study behind it."""
import math

from floor_kit import *

WOOD, IRON, BRASS, PLUM, GREEN = "haunted_wood", "haunted_iron", "haunted_brass", "haunted_velvet_plum", "haunted_velvet_green"
DARK, PAPER, LEATHER = "#1a100a r0.6", "#d8cba8 r0.95", "#3a1418 r0.45"
S = "haunted/study/"
ROWS = [0.14, 0.49, 0.84, 1.19, 1.54, 1.89, 2.4, 2.76, 3.12] # As in library_shelves.gd.
CASE = 1.12


def flutes(x, low, high, z, wide=0.05):
    return [b(0.008, high - low, 0.006, x + (i - 1) * wide / 3, low, z, DARK) for i in range(3)]


def case(wide=CASE, low=0, high=3.44, back=-0.17, post=0.03, crown=True):
    """A bookcase frame. Books stand from x -0.53 to 0.53, whatever its width."""
    front, parts = 0.17, []
    deep, mid = front - back, (front + back) / 2
    if low == 0:
        parts += [b(wide, 0.1, deep + 0.012, 0, 0, mid + 0.006, WOOD, r=0.008), b(wide, 0.04, deep, 0, 0.1, mid, WOOD)]
    parts.append(b(wide, high - max(low, 0.1), 0.02, 0, max(low, 0.1), back + 0.01, WOOD))
    for side in (-1, 1):
        x, w = side * (wide / 2 - post), post * 2
        if post > 0.05:
            x, w = side * (wide / 2 - (wide / 2 - 0.535) / 2), wide / 2 - 0.535
        parts.append(b(w, high - max(low, 0.14), deep, x, max(low, 0.14), mid, WOOD))
        parts += flutes(x, max(low + 0.05, 0.24), high - 0.12, front + 0.001, min(w, 0.06))
        parts.append(b(w + 0.006, 0.07, 0.014, x, max(low, 0.14), front + 0.004, WOOD, r=0.004))
    for y in ROWS:
        if max(low, 0.2) < y - 0.02 and y < high - 0.1:
            parts += [b(1.075, 0.022, deep - 0.035, 0, y - 0.022, mid - 0.012, WOOD, r=0.004)]
    if low == 0 and crown: # A cornice over the tall part, and a rail between.
        parts += [b(wide, 0.13, deep - 0.02, 0, 2.24, mid, WOOD), b(wide, 0.03, deep, 0, 2.37, mid, WOOD, r=0.005)]
    if crown:
        parts += [b(wide, 0.05, deep + 0.03, 0, high - 0.02, mid + 0.015, WOOD, r=0.006), b(wide, 0.045, deep + 0.07, 0, high + 0.015, mid + 0.035, WOOD, r=0.006),
            tube([[-wide / 2, 0, 0], [wide / 2, 0, 0]], 0.009, BRASS, y=2.305, z=0.208)]
        n = round(wide / 0.08)
        parts += [b(0.03, 0.03, 0.02, (i - (n - 1) / 2) * wide / n, high - 0.05, front + 0.006, WOOD) for i in range(n)]
        for x in (-wide / 2 + 0.05, wide / 2 - 0.05):
            parts.append(b(0.018, 0.03, 0.05, x, 2.29, 0.185, BRASS, r=0.004))
    return parts


def leg(x, z, h, r=0.03, mat=WOOD, y=0):
    """A turned leg."""
    k = [(0.5, 0), (0.75, 0.02), (0.9, 0.05), (0.55, 0.09), (0.45, 0.12), (0.7, 0.2), (0.85, 0.34), (0.95, 0.5), (0.8, 0.62), (0.5, 0.68), (0.8, 0.71), (0.8, 0.74), (0.5, 0.77), (1, 0.8), (1, 1)]
    return lathe([[0, 0]] + [[r * a, h * q] for a, q in k] + [[0, h]], x, y, z, mat, sides=14)


def frame_top(w, d, y, t=0.04, mat=WOOD):
    return [b(w, t, d, 0, y - t, 0, mat, r=0.01), b(w - 0.05, 0.02, d - 0.05, 0, y - t - 0.018, 0, mat, r=0.006)]


def desk():
    w, d, h = 1.9, 0.95, 0.78
    parts = frame_top(w, d, h) + [b(w - 0.16, 0.004, d - 0.16, 0, h, 0, LEATHER), b(w - 0.13, 0.002, d - 0.13, 0, h, 0, BRASS)]
    for side in (-1, 1): # Two pedestals, open where the drawers go.
        x = side * 0.68
        parts += [s(0.46, 0.07, d - 0.1, x, 0, 0, WOOD, r=0.008), b(0.45, 0.64, 0.02, x, 0.07, -0.39, WOOD), b(0.44, 0.02, d - 0.16, x, 0.07, 0, WOOD)]
        for q in (-1, 1):
            parts.append(b(0.025, 0.65, d - 0.14, x + q * 0.212, 0.07, 0, WOOD))
        for i in range(4):
            parts.append(b(0.42, 0.014, 0.03, x, 0.085 + i * 0.205 if i < 3 else 0.7, 0.385, WOOD))
        parts += [b(0.36, 0.5, 0.012, x, 0.14, -0.404, WOOD, r=0.004), b(0.3, 0.44, 0.016, x, 0.17, -0.406, WOOD, r=0.004)]
        parts.append(hit(0.46, h, d - 0.05, x, 0, 0))
    parts += [b(0.92, 0.5, 0.02, 0, 0.24, -0.3, WOOD), b(0.92, 0.09, 0.02, 0, 0.64, 0.38, WOOD), hit(w, 0.06, d, 0, h - 0.06, 0), hit(0.92, 0.6, 0.06, 0, 0.15, -0.3)]
    # Blotter, papers and a brass tray, at the sides of the book.
    parts += [b(0.3, 0.006, 0.22, -0.62, h, 0.12, "#33402f r0.95", turn=[0, 6, 0]), b(0.21, 0.003, 0.28, -0.62, h + 0.006, 0.1, PAPER, turn=[0, -9, 0]), b(0.21, 0.003, 0.28, -0.6, h + 0.009, 0.12, PAPER, turn=[0, 5, 0])]
    parts += [lathe([[0, 0], [0.05, 0], [0.055, 0.012], [0.05, 0.012], [0.045, 0.004], [0, 0.004]], 0.45, h, 0.3, BRASS), sph(0.035, 0.025, 0.035, 0.45, h + 0.004, 0.3, "#6a1f2c r0.3")]
    return parts


def armchair(cloth):
    """A wing chair on turned feet, with buttons in its back. Faces +Z."""
    parts = [lathe([[0, 0], [0.02, 0], [0.03, 0.03], [0.022, 0.05], [0.034, 0.11], [0, 0.11]], x, 0, z, WOOD, sides=12) for x in (-0.33, 0.33) for z in (0.3, -0.3)]
    parts += [b(0.8, 0.07, 0.74, 0, 0.1, 0, WOOD, r=0.015), b(0.78, 0.14, 0.72, 0, 0.16, 0, cloth, r=0.05), b(0.54, 0.17, 0.6, 0, 0.29, 0.07, cloth, r=0.07)]
    for side in (-1, 1):
        parts += [b(0.15, 0.4, 0.62, side * 0.345, 0.2, 0.04, cloth, r=0.06), b(0.17, 0.12, 0.6, side * 0.355, 0.53, 0.05, cloth, r=0.058),
            b(0.1, 0.58, 0.27, side * 0.345, 0.56, -0.19, cloth, r=0.048, turn=[-5, side * -9, 0]), cyl(0.11, 0.012, side * 0.355, 0.584, 0.35, BRASS, turn=[90, 0, 0])]
    parts += [b(0.74, 0.9, 0.17, 0, 0.27, -0.3, cloth, r=0.075, turn=[-8, 0, 0]), b(0.6, 0.12, 0.14, 0, 1.1, -0.365, cloth, r=0.055, turn=[-8, 0, 0])]
    for row in range(4):
        for i in range(4 - row % 2):
            parts.append(sph(0.022, 0.022, 0.012, (i - (3 - row % 2) / 2) * 0.14, 0.58 + row * 0.13, -0.222 - row * 0.0183, "#24101a r0.8", sides=8))
    parts += [hit(0.8, 0.44, 0.74, 0, 0, 0), hit(0.8, 0.75, 0.2, 0, 0.4, -0.32), hit(0.14, 0.24, 0.6, -0.35, 0.4, 0.04), hit(0.14, 0.24, 0.6, 0.35, 0.4, 0.04)]
    return parts


def desk_chair(cloth):
    """A round-backed desk chair with turned legs. Faces +Z."""
    parts = [leg(x, z, 0.43, 0.026) for x in (-0.22, 0.22) for z in (-0.2, 0.22)]
    parts += [b(0.54, 0.06, 0.52, 0, 0.41, 0, WOOD, r=0.02), b(0.48, 0.07, 0.46, 0, 0.44, 0.01, cloth, r=0.032)]
    arc_pts = [[0.27 * math.sin(a), 0.74 - 0.03 * math.cos(a), -0.02 - 0.24 * math.cos(a)] for a in [math.radians(-100 + 20 * i) for i in range(11)]]
    parts.append(tube(arc_pts, 0.024, WOOD, sides=10))
    for i in range(1, 10):
        x, y, z = arc_pts[i]
        parts.append(tube([[x * 0.86, 0.45, z * 0.86 + 0.01], [x * 0.9, 0.6, z * 0.93], [x, y, z]], 0.01, WOOD))
    parts += [hit(0.54, 0.47, 0.52, 0, 0, 0), hit(0.5, 0.3, 0.07, 0, 0.45, -0.25)]
    return parts


def fireplace():
    """A slate fireplace in a paneled chimney breast 2 m wide. Its back is on the wall, the room at +Z."""
    SLATE, TILE_ = "#23242a r0.35", "#3d2438 r0.25"
    p = [s(0.62, 3.46, 0.42, side * 0.69, 0, 0.11, WOOD) for side in (-1, 1)] + [s(0.76, 2.36, 0.42, 0, 1.1, 0.11, WOOD)]
    p += [s(0.76, 1.1, 0.03, 0, 0, -0.085, "#120e0c r1"), b(0.78, 0.03, 0.44, 0, 0, 0.12, "#120e0c r1")]
    for side in (-1, 1): # Slate piers with a moth and lily tile set in each.
        x = side * 0.62
        p += [s(0.34, 0.14, 0.12, x, 0, 0.37, SLATE, r=0.008), s(0.29, 0.88, 0.09, x, 0.14, 0.355, SLATE, r=0.008), b(0.33, 0.07, 0.13, x, 1.02, 0.37, SLATE, r=0.012)]
        for i in range(4):
            y = 0.2 + i * 0.2
            p.append(b(0.17, 0.17, 0.008, x, y, 0.402, TILE_, r=0.003))
            if i % 2: # A moth.
                p += [sph(0.06, 0.05, 0.006, x + q * 0.036, y + 0.07, 0.408, "#c9b88a r0.3", sides=10) for q in (-1, 1)] + [sph(0.016, 0.07, 0.01, x, y + 0.05, 0.409, "#8a7446 r0.3", sides=8)]
            else: # A lily.
                p += [sph(0.022, 0.075, 0.006, x + q * 0.022, y + 0.07, 0.408, "#d8d2bc r0.3", sides=8) for q in (-1, 0, 1)] + [b(0.006, 0.07, 0.004, x, y + 0.015, 0.408, "#5a7048 r0.4")]
        p += [b(0.06, 0.96, 0.05, side * 0.41, 0.03, 0.34, BRASS, r=0.012)]
    p += [s(1.62, 0.16, 0.12, 0, 0.98, 0.37, SLATE, r=0.01), b(0.8, 0.05, 0.06, 0, 0.96, 0.35, BRASS, r=0.012)]
    p += [b(0.5, 0.09, 0.006, 0, 1.015, 0.4325, TILE_, r=0.002)]
    p += [b(1.86, 0.03, 0.3, 0, 1.14, 0.41, SLATE, r=0.008), s(1.96, 0.045, 0.36, 0, 1.17, 0.42, SLATE, r=0.014)] # The mantel.
    p += [s(1.9, 0.05, 0.62, 0, 0, 0.62, SLATE, r=0.01)] # The hearth.
    # Panels and a cornice on the breast.
    p += [b(1.96, 0.12, 0.06, 0, 3.34, 0.33, WOOD, r=0.01), b(1.9, 0.03, 0.02, 0, 1.3, 0.325, WOOD), b(1.9, 0.03, 0.02, 0, 3.2, 0.325, WOOD)]
    p += [b(0.05, 1.9, 0.02, side * 0.93, 1.3, 0.325, WOOD) for side in (-1, 1)] + [b(0.03, 1.9, 0.02, side * 0.6, 1.3, 0.325, WOOD) for side in (-1, 1)]
    # A basket grate, a fender and tools.
    for i in range(11):
        x = (i - 5) * 0.055
        p.append(tube([[x, 0.2, 0.17], [x * 1.05, 0.33, 0.2], [x * 1.1, 0.38, 0.215]], 0.006, IRON))
    p += [tube([[-0.32, y, z], [0.32, y, z]], 0.009, IRON) for y, z in ((0.2, 0.17), (0.38, 0.215), (0.2, 0.0))]
    p += [b(0.6, 0.02, 0.24, 0, 0.19, 0.07, IRON)] + [b(0.025, 0.2, 0.025, x, 0.03, z, IRON) for x in (-0.28, 0.28) for z in (0.0, 0.17)]
    p += [tube([[-0.62, 0.13, 0.46], [-0.62, 0.13, 0.84], [-0.5, 0.13, 0.88], [0.5, 0.13, 0.88], [0.62, 0.13, 0.84], [0.62, 0.13, 0.46]], 0.012, BRASS, y=0.05)]
    p += [tube([[x, 0.0, 0.88], [x, 0.13, 0.88]], 0.006, BRASS, y=0.05) for x in [(i - 6) * 0.08 for i in range(13)]]
    p += [lathe([[0, 0], [0.09, 0], [0.08, 0.02], [0.014, 0.03], [0.012, 0.6], [0.02, 0.63], [0, 0.65]], -0.78, 0.05, 0.62, BRASS)]
    for i, (dx, dz) in enumerate(((0.05, 0), (-0.03, 0.045), (-0.03, -0.045))):
        p += [tube([[dx, 0.1, dz], [dx * 0.9, 0.56, dz * 0.9]], 0.006, IRON, x=-0.78, y=0.05, z=0.62), sph(0.026, 0.03, 0.026, -0.78 + dx * 0.9, 0.6, 0.62 + dz * 0.9, BRASS, sides=10)]
    p += [lathe([[0, 0], [0.1, 0], [0.14, 0.05], [0.15, 0.24], [0.142, 0.24], [0.13, 0.06], [0, 0.03]], 0.8, 0.05, 0.62, BRASS)]
    p += [sph(0.09, 0.07, 0.08, 0.8 + 0.06 * math.sin(i * 2.4), 0.2, 0.62 + 0.06 * math.cos(i * 2.4), "#15110f r0.8", sides=7) for i in range(6)]
    # On the mantel: vases with dried lilies, and a small coffin for matches.
    for side in (-1, 1):
        x = side * 0.8
        p.append(lathe([[0, 0], [0.04, 0], [0.045, 0.01], [0.03, 0.03], [0.06, 0.1], [0.065, 0.15], [0.03, 0.22], [0.04, 0.25], [0.034, 0.25], [0.025, 0.22], [0, 0.2]], x, 1.215, 0.42, "#3d2438 r0.2"))
        for i in range(5):
            a = i * 1.257
            top = [0.09 * math.cos(a), 0.4 + 0.05 * (i % 3), 0.07 * math.sin(a)]
            p += [tube([[0, 0.15, 0], [top[0] * 0.5, 0.32, top[2] * 0.5], top], 0.003, "#4a4a2c r0.9", x=x, y=1.215, z=0.42, sides=5),
                lathe([[0, 0], [0.008, 0.01], [0.012, 0.045], [0.034, 0.07], [0.03, 0.068], [0.008, 0.04], [0, 0.03]], x + top[0], 1.215 + top[1] - 0.01, 0.42 + top[2], "#a89a78 r0.95", sides=8)]
    p.append(prism([[-0.03, 0], [0.03, 0], [0.05, 0.08], [0.03, 0.14], [-0.03, 0.14], [-0.05, 0.08]], 0.045, 0.42, 1.24, 0.47, WOOD, turn=[-90, 0, 0]))
    return p


def pedestal():
    p = [s(0.34, 0.09, 0.34, 0, 0, 0, WOOD, r=0.012), b(0.3, 0.05, 0.3, 0, 0.09, 0, WOOD, r=0.02), s(0.25, 0.78, 0.25, 0, 0.14, 0, WOOD), s(0.36, 0.05, 0.36, 0, 0.99, 0, WOOD, r=0.014), b(0.31, 0.06, 0.31, 0, 0.94, 0, WOOD, r=0.02)]
    p += [b(0.33, 0.17, 0.33, 0, 0.77, 0, WOOD, r=0.008), b(0.018, 0.55, 0.018, -0.1, 0.18, 0.125, WOOD, r=0.006), b(0.018, 0.55, 0.018, 0.1, 0.18, 0.125, WOOD, r=0.006), b(0.16, 0.5, 0.01, 0, 0.2, 0.126, WOOD, r=0.004)]
    return p + [hit(0.34, 1.6, 0.34, 0, 0, 0)]


def globe_stand():
    y, p = 0.86, []
    ring = [[0.345 * math.cos(a), 0, 0.345 * math.sin(a)] for a in [i * math.tau / 24 for i in range(25)]]
    p.append(tube(ring, 0.016, WOOD, y=y))
    arc_ = [[0.318 * math.sin(a), 0.318 * math.cos(a), 0] for a in [math.radians(-168 + 14 * i) for i in range(25)]]
    p.append(tube([[q[0] * 0.98 + q[1] * 0.2, q[1] * 0.98 - q[0] * 0.2 + 0, 0] for q in arc_], 0.007, BRASS, y=y))
    for i in range(4):
        a = math.radians(45 + 90 * i)
        x, z = math.cos(a), math.sin(a)
        p.append(tube([[x * 0.345, 0.84, z * 0.345], [x * 0.33, 0.6, z * 0.33], [x * 0.24, 0.32, z * 0.24], [x * 0.3, 0.1, z * 0.3], [x * 0.34, 0.015, z * 0.34]], 0.018, WOOD))
    p += [lathe([[0, 0], [0.03, 0.01], [0.22, 0.02], [0.23, 0.035], [0.05, 0.05], [0.03, 0.12], [0, 0.14]], 0, 0.3, 0, WOOD), tube([[0, 0.4, 0], [0, 0.545, 0]], 0.012, BRASS), hit(0.62, 1.1, 0.62, 0, 0, 0)]
    return p


def owl_stand():
    p = [lathe([[0, 0], [0.17, 0], [0.18, 0.015], [0.12, 0.04], [0.04, 0.07], [0.022, 0.12], [0.028, 0.3], [0.018, 0.34], [0.018, 0.9], [0.03, 0.93], [0.02, 0.96], [0, 0.98]], 0, 0, 0, WOOD)]
    p += [tube([[-0.2, 1.125, 0.012], [-0.1, 1.105, 0], [0.02, 1.108, 0.005], [0.12, 1.12, 0], [0.24, 1.15, -0.01]], 0.018, "#4a3a28 r1"), tube([[0.12, 1.12, 0], [0.17, 1.17, 0.03], [0.2, 1.24, 0.05]], 0.009, "#4a3a28 r1"), tube([[0, 0.95, 0], [0.01, 1.03, 0.01], [0, 1.105, 0]], 0.014, "#4a3a28 r1")]
    p += [b(0.13, 0.045, 0.004, 0, 0.72, 0.02, BRASS, r=0.001), hit(0.24, 1.6, 0.24, 0, 0, 0)]
    return p


def cabinet():
    """The cabinet of curiosities: nine drawers under a glass case. The room is at +Z."""
    w, d = 1.5, 0.48
    p = [s(w, 0.1, d, 0, 0, 0, WOOD, r=0.01), b(w, 0.02, d - 0.02, 0, 0.1, -0.01, WOOD), b(w - 0.02, 0.86, 0.02, 0, 0.1, -d / 2 + 0.02, WOOD)]
    p += [b(0.03, 0.84, d - 0.02, x, 0.1, -0.01, WOOD) for x in (-w / 2 + 0.015, -0.245, 0.245, w / 2 - 0.015)]
    p += [b(w - 0.03, 0.016, 0.03, 0, 0.1 + i * 0.277, d / 2 - 0.03, WOOD) for i in range(4)]
    p += [b(w + 0.04, 0.035, d + 0.04, 0, 0.94, 0, WOOD, r=0.01), hit(w, 0.97, d, 0, 0, 0)]
    # The glass case above, with a shelf of odd things.
    p += [b(w - 0.02, 0.03, d - 0.1, 0, 0.975, -0.03, PLUM), b(w - 0.02, 0.95, 0.015, 0, 0.975, -d / 2 + 0.03, WOOD)]
    p += [b(0.03, 0.95, 0.03, x, 0.975, z, WOOD, r=0.006) for x in (-w / 2 + 0.03, w / 2 - 0.03) for z in (0.17, -0.2)] + [b(w, 0.05, d - 0.05, 0, 1.92, -0.02, WOOD, r=0.012), b(w - 0.1, 0.05, d - 0.14, 0, 1.965, -0.03, WOOD, r=0.02)]
    p += [b(w - 0.06, 0.91, 0.004, 0, 1.0, 0.17, "#a8c0b8 r0.05 a0.1"), b(w - 0.06, 0.012, 0.3, 0, 1.45, -0.04, "#a8c0b8 r0.05 a0.22"), b(0.02, 0.92, 0.02, 0, 0.99, 0.172, WOOD), hit(w, 1.0, d - 0.06, 0, 0.98, -0.02)]
    # Bell jar with a dried lily, a jar of buttons, a wax hand, small coffins in order of size.
    p += [lathe([[0, 0], [0.09, 0], [0.092, 0.02], [0, 0.02]], -0.52, 1.005, -0.03, WOOD), lathe([[0.075, 0], [0.075, 0.2], [0.05, 0.27], [0, 0.295]], -0.52, 1.025, -0.03, "#c8d8d0 r0.05 a0.14"),
        tube([[0, 0, 0], [0.01, 0.1, 0], [-0.01, 0.17, 0.01]], 0.003, "#4a4a2c r0.9", x=-0.52, y=1.025, z=-0.03), lathe([[0, 0], [0.008, 0.01], [0.014, 0.04], [0.036, 0.06], [0.03, 0.06], [0, 0.03]], -0.53, 1.185, -0.02, "#b8a884 r0.95", sides=9)]
    for i in range(5):
        k = 0.055 + i * 0.022
        p.append(prism([[-0.2 * k, 0], [0.2 * k, 0], [0.32 * k, 0.68 * k], [0.2 * k, k], [-0.2 * k, k], [-0.32 * k, 0.68 * k]], 0.3 * k, -0.24 + i * 0.105, 1.465, -0.08, WOOD if i % 2 else "#2a2024 r0.4"))
    p += [lathe([[0.045, 0], [0.048, 0.1], [0.03, 0.12], [0.032, 0.14]], 0.47, 1.465, -0.04, "#c8d8d0 r0.05 a0.2"), lathe([[0, 0], [0.043, 0], [0.044, 0.07], [0, 0.08]], 0.47, 1.467, -0.04, "#6a5a44 r0.6"), lathe([[0, 0], [0.035, 0], [0.035, 0.02], [0, 0.025]], 0.47, 1.6, -0.04, BRASS)]
    p += [lathe([[0, 0], [0.034, 0], [0.026, 0.06], [0.03, 0.09], [0, 0.1]], 0.16, 1.005, -0.03, "#d6c4a0 r0.45", sides=14), sph(0.075, 0.085, 0.035, 0.16, 1.09, -0.03, "#d6c4a0 r0.45")]
    p += [tube([[(i - 1.5) * 0.018, 0.1, 0], [(i - 1.5) * 0.021, 0.16 + 0.008 * (1 if i in (1, 2) else 0), 0.004], [(i - 1.5) * 0.021, 0.2 + 0.012 * (1 if i in (1, 2) else 0), 0.016]], 0.0085, "#d6c4a0 r0.45", x=0.16, y=1.045, z=-0.03) for i in range(4)] + [tube([[0.028, 0.05, 0], [0.052, 0.09, 0.012], [0.056, 0.12, 0.02]], 0.0085, "#d6c4a0 r0.45", x=0.16, y=1.045, z=-0.03)]
    return p


def lectern():
    p = [lathe([[0, 0], [0.2, 0], [0.21, 0.02], [0.1, 0.05], [0.05, 0.08], [0.035, 0.14], [0.05, 0.3], [0.03, 0.42], [0.03, 0.8], [0.055, 0.84], [0.03, 0.9], [0, 0.95]], 0, 0, 0, WOOD)]
    p += [b(0.56, 0.025, 0.4, 0, 1.0, 0, WOOD, r=0.008, turn=[24, 0, 0]), b(0.52, 0.03, 0.022, 0, 0.935, 0.18, WOOD, r=0.006, turn=[24, 0, 0]), hit(0.42, 1.05, 0.34, 0, 0, 0)]
    return p


def rug(w, d, cloth, line):
    p = [b(w, 0.008, d, 0, 0, 0, cloth)]
    for inset, wide in ((0.08, 0.05), (0.2, 0.02), (0.26, 0.012)):
        for side in (-1, 1):
            p += [b(w - 2 * inset, 0.0012, wide, 0, 0.0078, side * (d / 2 - inset), line), b(wide, 0.0012, d - 2 * inset, side * (w / 2 - inset), 0.0078, 0, line)]
    n, m = int((w - 0.7) / 0.34), int((d - 0.7) / 0.34)
    for i in range(n):
        for j in range(m):
            x, z = (i - (n - 1) / 2) * 0.34, (j - (m - 1) / 2) * 0.34
            p.append(b(0.1, 0.0012, 0.1, x, 0.0078, z, line if (i + j) % 2 else "#2a3a34 r1", turn=[0, 45, 0]))
    for i in range(int(w / 0.03)): # Fringe at both ends.
        p += [b(0.008, 0.004, 0.05, -w / 2 + 0.015 + i * 0.03, 0, side * (d / 2 + 0.022), "#8a7a58 r1") for side in (-1, 1)]
    return p


def side_table(r=0.26, h=0.66):
    p = [lathe([[0, 0], [r - 0.02, 0], [r, 0.01], [r - 0.004, 0.024], [0, 0.024]], 0, h - 0.024, 0, WOOD), lathe([[0, 0], [0.02, 0], [0.035, 0.08], [0.022, 0.2], [0.03, 0.3], [0.018, 0.36], [0.04, h - 0.16], [0, h - 0.16]], 0, 0.13, 0, WOOD)]
    for i in range(3):
        a = math.radians(90 + 120 * i)
        p.append(tube([[0.02 * math.cos(a), 0.2, 0.02 * math.sin(a)], [0.12 * math.cos(a), 0.17, 0.12 * math.sin(a)], [0.2 * math.cos(a), 0.05, 0.2 * math.sin(a)], [0.24 * math.cos(a), 0.015, 0.24 * math.sin(a)]], 0.015, WOOD))
    return p + [hit(r * 1.6, h, r * 1.6, 0, 0, 0)]


def map_table():
    w, d, h = 1.35, 0.95, 0.82
    p = frame_top(w, d, h) + [leg(x, z, h - 0.12, 0.042) for x in (-0.57, 0.57) for z in (-0.37, 0.37)]
    p += [b(w - 0.12, 0.09, 0.025, 0, h - 0.15, z, WOOD) for z in (-0.4, 0.4)] + [b(0.025, 0.09, d - 0.16, x, h - 0.15, 0, WOOD) for x in (-0.6, 0.6)]
    p += [b(w - 0.2, 0.025, d - 0.2, 0, 0.16, 0, WOOD, r=0.006), hit(w, h, d, 0, 0, 0)]
    for i in range(6): # Rolled maps on the shelf below.
        p.append(cyl(0.05, 0.6 + 0.07 * (i % 3), -0.36 + i * 0.13, 0.185, 0, PAPER if i % 2 else "#c4b48c r0.95", turn=[90, 0, 0]))
    return p


def slate():
    p = [b(0.44, 0.012, 0.3, 0, 0.022, 0, "#23282a r0.85")]
    for side in (-1, 1):
        p += [b(0.52, 0.03, 0.04, 0, 0.012, side * 0.17, WOOD, r=0.008), b(0.04, 0.03, 0.34, side * 0.24, 0.012, 0, WOOD, r=0.008), b(0.025, 0.014, 0.3, side * 0.18, 0, 0, WOOD)]
    return p


def gasolier():
    p = [lathe([[0, 0], [0.03, 0], [0.09, 0.03], [0.1, 0.05], [0, 0.05]], 0, -0.05, 0, BRASS), tube([[0, -0.05, 0], [0, -0.86, 0]], 0.011, BRASS), lathe([[0, 0], [0.02, 0.02], [0.05, 0.06], [0.055, 0.1], [0.02, 0.15], [0.03, 0.18], [0.012, 0.2], [0, 0.2]], 0, -1.0, 0, BRASS)]
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        x, z = math.sin(a), math.cos(a)
        p += [tube([[x * r, y, z * r] for r, y in ((0.03, -0.92), (0.14, -0.99), (0.28, -0.98), (0.38, -0.9), (0.42, -0.83), (0.42, -0.72))], 0.009, BRASS), tube([[x * r, y, z * r] for r, y in ((0.02, -0.45), (0.1, -0.52), (0.18, -0.68), (0.28, -0.86), (0.33, -0.94))], 0.006, BRASS),
            lathe([[0, 0], [0.03, 0], [0.034, 0.008], [0.012, 0.014], [0.01, 0.04], [0, 0.04]], x * 0.42, -0.75, z * 0.42, BRASS), lathe([[0.03, 0], [0.055, 0.05], [0.06, 0.1], [0.075, 0.13]], x * 0.42, -0.73, z * 0.42, "#e8dcc0 r0.2 a0.22", sides=16)]
    return p


def books_stack(n, seed):
    p, y = [], 0
    for i in range(n):
        t, w, d = 0.028 + 0.012 * ((i * 7 + seed) % 3), 0.15 + 0.02 * ((i * 5 + seed) % 3), 0.21 + 0.015 * ((i * 3 + seed) % 3)
        c = ["#3a1c28", "#24352c", "#4a3420", "#2a3040", "#5a2620", "#6b4c2c"][(i * 5 + seed) % 6] + " r0.75"
        turn = [0, 16 * math.sin(i * 2.7 + seed), 0]
        p += [b(w, t, d, 0, y, 0, c, r=0.004, turn=turn), b(w - 0.012, t - 0.01, d + 0.002, 0.004, y + 0.005, 0, PAPER, turn=turn)]
        y += t
    return p


def cobweb(size=0.5):
    """Threads across a corner: the walls run along +X and +Y from the origin."""
    p, n = [], 6
    ends = [(size * math.cos(a), size * math.sin(a)) for a in [math.radians(4 + 82 * i / (n - 1)) for i in range(n)]]
    mat = "#b8b8b0 r1 a0.35"
    p += [tube([[0, 0, 0], [x, y, 0.02 * math.sin(i * 2)]], 0.0011, mat, sides=3) for i, (x, y) in enumerate(ends)]
    for ring in (0.3, 0.48, 0.66, 0.84):
        for (ax, ay), (bx, by) in zip(ends, ends[1:]):
            p.append(tube([[ax * ring, ay * ring, 0], [(ax + bx) / 2 * ring * 0.9, (ay + by) / 2 * ring * 0.9, 0.004], [bx * ring, by * ring, 0]], 0.001, mat, sides=3))
    return p


# --- The study behind the bookcase


def war_desk():
    w, d, h = 1.7, 0.75, 0.77
    p = [b(w, 0.045, d, 0, h - 0.045, 0, WOOD, r=0.008)] + [leg(x, z, h - 0.14, 0.036) for x in (-0.78, 0.78) for z in (-0.31, 0.31)]
    p += [b(w - 0.1, 0.12, 0.022, 0, h - 0.165, -0.32, WOOD), b(0.022, 0.12, d - 0.12, -0.8, h - 0.165, 0, WOOD), b(0.022, 0.12, d - 0.12, 0.8, h - 0.165, 0, WOOD), b(w - 0.1, 0.014, 0.022, 0, h - 0.17, 0.33, WOOD), hit(w, h, d, 0, 0, 0)]
    return p


def dictaphone():
    p = [b(0.42, 0.13, 0.26, -0.02, 0, 0, WOOD, r=0.008), b(0.46, 0.016, 0.3, -0.02, 0, 0, WOOD, r=0.006), b(0.38, 0.012, 0.22, -0.02, 0.13, 0, IRON), b(0.025, 0.12, 0.05, -0.14, 0.135, 0.02, BRASS, r=0.008), b(0.025, 0.12, 0.05, 0.1, 0.135, 0.02, BRASS, r=0.008)]
    p += [tube([[-0.14, 0.3, 0.02], [0.1, 0.3, 0.02]], 0.007, BRASS), tube([[-0.02, 0.29, 0.0], [-0.02, 0.36, -0.03], [-0.04, 0.44, 0.0]], 0.014, BRASS)]
    p.append(lathe([[0.014, 0], [0.018, 0.06], [0.035, 0.14], [0.075, 0.21], [0.13, 0.25], [0.127, 0.25], [0.07, 0.2], [0.03, 0.13], [0.012, 0.06]], -0.05, 0.42, 0.0, BRASS, turn=[50, -16, 0]))
    p += [tube([[-0.235, 0.07, 0], [-0.27, 0.07, 0], [-0.275, 0.0, 0]], 0.006, IRON, y=0.03), cyl(0.02, 0.05, -0.3, 0.02, 0, WOOD, turn=[0, 0, 90])]
    p += [b(0.42, 0.02, 0.11, 0.486, 0, 0.02, WOOD, r=0.004), b(0.42, 0.05, 0.012, 0.486, 0, 0.076, WOOD, r=0.003)] + [cyl(0.034, 0.05, 0.33 + i * 0.078, 0.02, 0.02, WOOD) for i in range(5)]
    return p


def board():
    """A pin board for clippings, with strings between them. The wall is at -Z."""
    p = [b(2.2, 1.45, 0.02, 0, 0, 0.01, "#8a6a44 r1")]
    p += [b(2.28, 0.05, 0.035, 0, y, 0.018, WOOD, r=0.008) for y in (-0.03, 1.43)] + [b(0.05, 1.5, 0.035, x, -0.03, 0.018, WOOD, r=0.008) for x in (-1.12, 1.12)]
    knots = [(-0.85, 1.2), (-0.35, 1.2), (0.2, 1.22), (0.72, 1.18), (-0.85, 0.62), (-0.3, 0.55), (0.35, 0.6), (0.85, 0.55), (-0.02, 0.86)]
    for i, j in ((0, 8), (1, 8), (2, 8), (3, 8), (4, 8), (5, 8), (6, 8), (7, 8), (0, 1), (2, 3), (3, 7)):
        (ax, ay), (bx, by) = knots[i], knots[j]
        p.append(tube([[ax, ay, 0.04], [(ax + bx) / 2, (ay + by) / 2 - 0.02, 0.046], [bx, by, 0.04]], 0.0016, "#8a1f1c r0.8", sides=4))
    p += [sph(0.018, 0.018, 0.018, x, y - 0.009, 0.036, "#a02820 r0.3" if k != 8 else BRASS, sides=9) for k, (x, y) in enumerate(knots)]
    # A photograph of the house in the middle, cut from cardboard.
    p += [b(0.34, 0.25, 0.004, -0.02, 0.64, 0.024, "#cbbd98 r0.8"), b(0.3, 0.21, 0.003, -0.02, 0.66, 0.0265, "#4a4238 r0.7"), b(0.15, 0.08, 0.002, -0.02, 0.68, 0.0285, "#b8ac90 r0.8"), prism([[-0.085, 0], [0.085, 0], [0.05, 0.035], [-0.05, 0.035]], 0.002, -0.02, 0.76, 0.0285, "#2a2624 r0.8"), b(0.05, 0.11, 0.002, -0.02, 0.68, 0.0295, "#b8ac90 r0.8"), prism([[-0.032, 0], [0.032, 0], [0, 0.035]], 0.002, -0.02, 0.79, 0.0295, "#2a2624 r0.8")]
    return p


def safe():
    G = "#1c2a24 r0.4 m0.5"
    p = [s(0.68, 0.06, 0.54, 0, 0, 0, IRON), s(0.66, 0.12, 0.5, 0, 0.06, 0, G, r=0.01), s(0.66, 0.1, 0.5, 0, 0.95, 0, G, r=0.012), s(0.66, 0.8, 0.05, 0, 0.17, -0.225, G)]
    p += [s(0.06, 0.8, 0.5, side * 0.3, 0.17, 0, G) for side in (-1, 1)] + [b(0.54, 0.01, 0.42, 0, 0.64, -0.01, WOOD), b(0.54, 0.01, 0.42, 0, 0.185, -0.01, "#3a1c28 r0.9"), b(0.56, 0.003, 0.004, 0, 1.0, 0.2505, BRASS), s(0.54, 0.7, 0.04, 0, 0.25, 0.23, "none")]
    p.pop()
    return p + books_on(0.16, 0.19, -0.1)


def books_on(x, y, z):
    return [b(0.1, 0.03, 0.14, x, y, z, "#24352c r0.8"), b(0.1, 0.03, 0.14, x + 0.004, y + 0.03, z, "#4a1c20 r0.8", turn=[0, 6, 0])]


def tower_table():
    p = [b(0.78, 0.05, 0.72, 0, 0.73, 0, WOOD, r=0.01)] + [leg(x, z, 0.6, 0.035) for x in (-0.32, 0.32) for z in (-0.29, 0.29)]
    p += [b(0.7, 0.14, 0.64, 0, 0.59, 0, WOOD, r=0.006), hit(0.78, 0.78, 0.72, 0, 0, 0), hit(0.34, 1.0, 0.3, 0, 0.78, 0)]
    for i in range(9): # Lots around the tower's foot, sold and cleared.
        x, z = (i % 3 - 1) * 0.25, (i // 3 - 1) * 0.23
        if i != 4:
            p.append(b(0.2, 0.004, 0.18, x, 0.78, z, "#6a5a40 r1" if i % 2 else "#5a4c38 r1"))
    p += [b(0.05, 0.022, 0.03, 0.27, 0.784, 0.2, "#8a1f1c r0.6"), b(0.016, 0.11, 0.016, -0.27, 0.784, 0.18, IRON), tube([[-0.27, 0.11, 0.18], [-0.16, 0.12, 0.14]], 0.004, IRON, y=0.784)]
    return p


def cot():
    """An iron cot with a rug on it, along X. The wall is at -Z."""
    p = []
    for x in (-0.92, 0.92):
        p += [tube([[x, 0, -0.36], [x, 0.78, -0.36], [x, 0.86, -0.26], [x, 0.88, 0], [x, 0.86, 0.26], [x, 0.78, 0.36], [x, 0, 0.36]], 0.014, IRON)]
        p += [tube([[x, 0.3, z], [x, 0.86, z]], 0.007, IRON) for z in (-0.18, 0, 0.18)] + [tube([[x, 0.36, -0.36], [x, 0.36, 0.36]], 0.012, IRON)]
    p += [b(1.8, 0.03, 0.7, 0, 0.32, 0, IRON), b(1.8, 0.14, 0.7, 0, 0.35, 0, "#8a8068 r1", r=0.05), b(0.36, 0.1, 0.52, -0.68, 0.47, 0, "#c8bfa8 r1", r=0.045), b(1.1, 0.05, 0.74, 0.32, 0.45, 0, GREEN, r=0.02), b(1.1, 0.2, 0.02, 0.32, 0.27, 0.365, GREEN, r=0.008), hit(1.86, 0.5, 0.74, 0, 0, 0)]
    return p


def tubes():
    p = [b(0.62, 0.34, 0.03, 0, -0.17, 0, WOOD, r=0.01)]
    for i in range(3):
        x = (i - 1) * 0.17
        p += [lathe([[0.02, 0], [0.045, 0.004], [0.045, 0.012], [0.022, 0.03], [0.02, 0.06], [0.034, 0.075], [0.03, 0.08], [0.016, 0.07]], x, 0, 0.012, BRASS, turn=[90, 0, 0]), tube([[x, 0, 0.012], [x, 0.3, 0.012], [x * 0.7, 0.5, 0.012], [x * 0.7, 1.3, 0.012]], 0.017, BRASS)]
    p += [b(0.42, 0.02, 0.02, 0, 0.7, 0.012, BRASS, r=0.004), b(0.42, 0.02, 0.02, 0, 1.15, 0.012, BRASS, r=0.004)]
    return p


def ear():
    p = [cyl(0.1, 0.02, 0, -0.01, 0.01, BRASS, turn=[90, 0, 0]), tube([[0, 0, 0.02], [0, 0, 0.12], [0, 0.02, 0.18]], 0.008, BRASS)]
    p.append(lathe([[0.09, 0], [0.085, 0.01], [0.05, 0.06], [0.028, 0.14], [0.018, 0.24], [0.016, 0.3], [0.024, 0.31], [0.02, 0.32], [0.01, 0.3], [0.012, 0.2], [0.04, 0.06], [0.078, 0.01]], 0, 0, 0.012, "#8a6a34 r0.4 m0.8", turn=[78, 12, 0]))
    return p


def opening():
    """The frame around the opening, on the study's side. The wall is at -Z."""
    p = [b(0.11, 2.12, 0.035, side * 0.555, 0, 0.018, WOOD, r=0.006) for side in (-1, 1)] + [b(1.28, 0.13, 0.045, 0, 2.1, 0.022, WOOD, r=0.006), b(1.34, 0.03, 0.06, 0, 2.23, 0.03, WOOD, r=0.006)]
    p += [b(0.008, 2.1, 0.17, side * 0.503, 0, -0.085, WOOD) for side in (-1, 1)] + [b(1.0, 0.008, 0.17, 0, 2.095, -0.085, WOOD)]
    return p


def crates():
    p = []
    for x, y, z, w, h, d, t in ((0, 0, 0, 0.5, 0.34, 0.4, 0), (0.02, 0.34, 0.01, 0.42, 0.28, 0.34, 7)):
        p.append(s(w, h, d, x, y, z, "#6a5232 r0.9", turn=[0, t, 0] if t else None))
        for side in (-1, 1):
            p += [b(w + 0.01, 0.05, 0.012, x, y + k, z + side * (d / 2 + 0.004), "#7a6240 r0.9", turn=[0, t, 0] if t else None) for k in (0.02, h - 0.07)]
    p += [cyl(0.05, 0.9, -0.16 + i * 0.055, 0.62, 0.02, PAPER if i % 2 else "#2c4c74 r0.9", turn=[4 * i - 5, 0, 7 * i - 9]) for i in range(3)]
    return p


KINDS = [("shells", "Sea things, labeled \"From a customer.\" He had been to sea. For a while."), ("moths", "Moths, pinned and dated. They look annoyed."), ("eyes", "Glass eyes, in pairs. One pair is a three."),
    ("hair", "Brooches with hair in them. Every one was somebody's favorite."), ("moth_live", "Two moths are pinned. The one in the middle is only being polite."), ("keys", "Keys to houses that are gone. \"Just in case,\" says the label."),
    ("plates", "Coffin plates, engraved in advance. One is not finished. One says RESERVED."), ("letters", "Thank-you letters from the bereaved. A few are from the deceased."), ("sweets", "Licorice and mint. Eleven left.")]
CABINET = [[(i % 3 - 1) * 0.49, 0.8 - (i // 3) * 0.277, 0.225, 0.445, 0.24, 0.4, kind, said] for i, (kind, said) in enumerate(KINDS)]
DESK = [[side * 0.68, 0.605 - i * 0.205, 0.39, 0.385, 0.18, 0.62, kind, said] for (side, i, kind, said) in (
    (-1, 0, "pens", "Pens. The black one is still warm."), (-1, 1, "cards", "Black-edged cards and sealing wax. The edges get thinner toward the back, for getting over it."), (-1, 2, "letters", "Letters from the building company, unopened after the ninth."),
    (1, 0, "keys", "Keys. None of them is the key to the bookcase. It has no key."), (1, 1, "sweets", "More of Pip's."), (1, 2, "moths", "Moths, waiting to be put away."))]

PROPS = {
    "haunted_study_case": prop(case() + [hit(CASE, 3.42, 0.285, 0, 0, -0.0275)], script=S + "case", merge=True),
    "haunted_study_leaf": prop(case(1.356, 0, 2.285, -0.09, 0.09, crown=False) + [b(1.356, 0.055, 0.26, 0, 2.23, 0.04, WOOD), b(0.02, 0.16, 0.02, 0.35, 0.98, -0.115, BRASS, r=0.005), b(0.05, 0.03, 0.03, 0.35, 0.97, -0.1, BRASS, r=0.005), b(0.05, 0.03, 0.03, 0.35, 1.12, -0.1, BRASS, r=0.005)]
        + [b(0.08, 2.1, 0.02, x, 0.12, -0.1, WOOD, r=0.004) for x in (-0.6, -0.2, 0.2, 0.6)] + [b(1.3, 0.08, 0.022, 0, y, -0.102, WOOD, r=0.004) for y in (0.2, 1.9)], merge=True),
    "haunted_study_door": prop(case(CASE + 0.24, 2.29, 3.44, -0.17, 0.09) + [b(1.36, 0.05, 0.34, 0, 2.292, 0, WOOD)], script=S + "bookcase", merge=True),
    "haunted_study_ladder": prop([b(0.02, 0.02, 0.02, 0, 2.29, 0.2, BRASS)], script=S + "ladder"),
    "haunted_study_clock": prop([hit(0.6, 2.2, 0.36, 0, 0, 0)], script=S + "clock"),
    "haunted_study_desk": prop(desk(), script=S + "drawers", merge=True),
    "haunted_study_daybook": prop([], script=S + "daybook"),
    "haunted_study_desk_chair": prop(desk_chair(LEATHER), merge=True, seats=[{"at": [0, 0.51, 0.02], "size": [0.55, 0.9, 0.55]}]),
    "haunted_study_armchair": prop(armchair(PLUM), merge=True, seats=[{"at": [0, 0.46, 0.08], "size": [0.8, 1.0, 0.8]}]),
    "haunted_study_fireplace": prop(fireplace(), script=S + "fire", merge=True),
    "haunted_study_bust": prop(pedestal(), script=S + "bust", merge=True),
    "haunted_study_globe": prop(globe_stand(), script=S + "globe", merge=True),
    "haunted_study_owl": prop(owl_stand(), script=S + "owl", merge=True),
    "haunted_study_cabinet": prop(cabinet(), script=S + "drawers", merge=True),
    "haunted_study_lectern": prop(lectern(), merge=True),
    "haunted_study_rug": prop(rug(3.0, 2.3, "#3a1626 r1", "#8a6a3a r1"), merge=True),
    "haunted_study_runner": prop(rug(2.2, 1.5, "#22302a r1", "#8a6a3a r1"), merge=True),
    "haunted_study_side_table": prop(side_table(), merge=True),
    "haunted_study_slate_table": prop(side_table(0.33, 0.68), merge=True),
    "haunted_study_map_table": prop(map_table(), merge=True),
    "haunted_study_map": prop([], script=S + "map"),
    "haunted_study_slate": prop(slate(), script=S + "slate", merge=True),
    "haunted_study_flier": prop([], script=S + "flier"),
    "haunted_study_gasolier": prop(gasolier(), script=S + "gasolier", merge=True),
    "haunted_study_lamp": prop([], script=S + "lamp"),
    "haunted_study_book": prop([], script=S + "book"),
    "haunted_study_writing": prop([], script=S + "writing"),
    "haunted_study_print": prop([], script=S + "print"),
    "haunted_study_curtains": prop([], script="hotel/curtains"),
    "haunted_study_stack": prop(books_stack(6, 2), merge=True),
    "haunted_study_stack_low": prop(books_stack(3, 5), merge=True),
    "haunted_study_stack_tall": prop(books_stack(11, 1), merge=True),
    "haunted_study_cobweb": prop(cobweb(), merge=True),
    "haunted_study_opening": prop(opening(), merge=True),
    "haunted_study_war_desk": prop(war_desk(), merge=True),
    "haunted_study_cylinders": prop(dictaphone(), script=S + "cylinders", merge=True),
    "haunted_study_offers": prop([], script=S + "offers"),
    "haunted_study_board": prop(board(), merge=True),
    "haunted_study_safe": prop(safe(), script=S + "safe", merge=True),
    "haunted_study_tower": prop(tower_table(), script=S + "tower", merge=True),
    "haunted_study_periscope": prop([cyl(0.2, 0.03, 0, 2.77, 0, BRASS)], script=S + "periscope"),
    "haunted_study_tubes": prop(tubes(), script=S + "speaking", merge=True),
    "haunted_study_ear": prop(ear(), script=S + "ear", merge=True),
    "haunted_study_cot": prop(cot(), merge=True, seats=[{"at": [0.3, 0.52, 0.05], "size": [1.3, 0.8, 0.8]}]),
    "haunted_study_crates": prop(crates(), merge=True),
}

K, D = "haunted_study_", "haunted_study/"


def shelf(id, x, z, yaw, number, slips=(), reads=(), gaps=()):
    more = {k: list(map(list, v)) for k, v in (("slips", slips), ("reads", reads), ("gaps", gaps)) if v}
    return P("study_case_" + id, K + "case", x, z, yaw, number=number, **more)


def bust(id, x, z, yaw, who, motto, target, start, **k):
    return P("study_bust_" + id, K + "bust", x, z, yaw, who=who, motto=motto, target=list(target), start=start, **k)


R, G_, B_, T_, O = "#5a1f1c", "#1f3a30", "#2a3a52", "#4a3420", "#8a6a3e"
FIRE, CLOCK, WINDOW, OWL = (-17.3, 4.7), (-12.3, -4.22), (-20.0, 0.0), (-17.2, -1.4)
LIBRARY = [
    shelf("north_1", -16.69, -4.73, 0, 201, [["Ladders I Have Trusted", 3, -0.3, T_], ["The Patient Mortgage", 4, 0.3, R]], [[D + "etiquette", "Grief, and What to Wear", 3, 0.1, "#1c1a1a"]]),
    shelf("north_2", -15.57, -4.73, 0, 202, [["Bells for the Buried", 4, -0.2, B_], ["Is It Raining in Here?", 2, 0.25, G_]], [[D + "lastwords", "Last Words, Corrected", 3, -0.1, "#4a3420"]]),
    shelf("north_3", -14.45, -4.73, 0, 203, [["A Child's First Lawsuit", 3, 0.3, R], ["Weeping Made Easy", 4, 0.1, T_]], [[D + "lodger", "The Last Lodger", 6, -0.1, "#1f3a30"]]),
    shelf("north_4", -13.33, -4.73, 0, 204, [["Dust: Its Care and Feeding", 4, -0.3, O], ["The Widow's Arithmetic", 3, 0.2, B_]]),
    shelf("east_1", -12.27, -3.24, -90, 205, [["What the Bricks Heard", 4, 0.2, R]], [[D + "stones", "Verses for Stones", 3, -0.15, "#6b4c2c"]]),
    shelf("east_2", -12.27, -0.76, -90, 206, [["Mice of Good Family", 3, -0.3, G_], ["On Closing Doors", 2, 0.1, T_]], [[D + "philosophers", "Philosophers", 4, 0.2, "#2a3a52"]]),
    shelf("east_3", -12.27, 0.36, -90, 207, [["The Lamp Was Already Lit", 4, 0.15, R], ["Seven Uses for an Eighth Chair", 3, 0.25, O]], [[D + "hours", "The Household, by the Hour", 3, -0.2, "#5a1f1c"]]),
    shelf("east_4", -12.27, 1.48, -90, 208, [["Polite Fires", 3, 0.0, T_]]),
    shelf("west_1", -19.655, -3.3, 90, 209, [["Knots for Shrouds", 3, 0.2, B_], ["The Second-Best Handles", 4, -0.25, G_]], [[D + "wakes", "Cooking for Wakes", 4, 0.15, "#6e2c22"]]),
    shelf("west_2", -19.655, -2.18, 90, 210, [["You Again", 4, 0.0, R], ["Soup for the Departed", 2, -0.2, O]], [[D + "house", "The House That Would Not", 3, 0.12, "#3a1c28"]]),
    shelf("south_1", -18.86, 4.73, 180, 211, [["Portraits with the Eyes Shut", 3, -0.2, B_]]),
    shelf("south_2", -15.74, 4.73, 180, 212, [["Drafts, and Who They Were", 4, 0.2, T_], ["Not That Drawer", 3, 0.3, R]]),
    P("study_bookcase", K + "door", -12.27, -2, -90),
    P("study_ladder", K + "ladder", -15.01, -4.73, 0, reach=1.95, start=-0.7),
    P("study_long_clock", K + "clock", -12.32, -4.22, -90),
    bust("heraclitus", -12.5, 4.42, -135, "Heraclitus", "who held that all things are fire", FIRE, 5, stone="#4c4034 r0.35 m0.7"),
    bust("seneca", -19.5, 1.24, 90, "Seneca", "who said we have time enough", CLOCK, 5),
    bust("thales", -12.38, 2.27, -90, "Thales", "who fell down a well, looking up", WINDOW, 3, stone="#26282a r0.28"),
    bust("minerva", -19.5, -1.24, 90, "Minerva", "who never went out without her owl", OWL, 4, helmet=True),
    P("study_owl", K + "owl", *OWL, 35),
    P("study_globe", K + "globe", -19.0, 0, 90),
    P("study_desk", K + "desk", -15.4, -1.35, 180, drawers=DESK),
    P("study_daybook", K + "daybook", -15.4, -1.42, 180, y=0.79),
    P("study_desk_chair", K + "desk_chair", -15.4, -2.3, 0),
    P("study_desk_lamp", K + "lamp", -14.75, -1.6, 0, y=0.78),
    P("study_card", "document", -15.95, -1.1, 180, y=0.795, text=D + "card"),
    P("study_desk_stack", K + "stack_low", -16.15, -1.62, 12, y=0.78),
    P("study_no", K + "book", -14.72, -1.12, 180, y=0.785, text=D + "no", title="How to Say No", cloth="#1c1a1a"),
    P("study_rug_desk", K + "runner", -15.4, -1.5, 0, scale=1.3),
    P("study_rug_fire", K + "rug", -17.2, 2.35, 0),
    P("study_fireplace", K + "fireplace", -17.3, 4.8, 180),
    P("study_portrait", K + "print", -17.3, 4.475, 180, y=2.3, picture="portrait.jpg", width=0.82, height=0.985, title="Miss A. Merrow, 1899", prompt="Look at the portrait", note="Miss A. Merrow, 1899. She did not want it painted, and it shows."),
    P("study_armchair_1", K + "armchair", -18.0, 2.75, 22),
    P("study_armchair_2", K + "armchair", -16.45, 2.75, -24),
    P("study_chair_table", K + "side_table", -17.22, 2.35, 0),
    P("study_chair_candle", "haunted_house_candle", -17.12, 2.28, 0, y=0.66),
    P("study_haunted", K + "book", -17.3, 2.42, 160, y=0.66, text=D + "haunted", title="On Being Haunted", cloth="#2a3a34"),
    P("study_slate_table", K + "slate_table", -15.3, 3.05, 0),
    P("study_slate", K + "slate", -15.3, 3.05, 0, y=0.68),
    P("study_cabinet", K + "cabinet", -19.6, 2.72, 90, drawers=CABINET),
    P("study_moths", K + "book", -19.6, 2.45, 90, y=2.015, text=D + "moths", title="The Moths of This House", cloth="#5a4a34"),
    P("study_map_table", K + "map_table", -14.8, 1.25, 0),
    P("study_map", K + "map", -14.8, 1.25, 0, y=0.82),
    P("study_lectern", K + "lectern", -12.75, 3.22, -90),
    P("study_atlas", K + "book", -12.762, 3.22, -90, y=1.032, text=D + "atlas", title="Atlas", cloth="#24352c", lies_open=True),
    P("study_gasolier", K + "gasolier", -16.2, 0.5, 0, y=3.5),
    P("study_flier", K + "flier", -14.35, 1.02, 30, y=0.822, perches=[[-14.35, 0.822, 0.95, 30], [-18.0, 0.47, 2.8, 200], [-16.72, 1.217, 4.36, 170], [-15.75, 0.785, -0.98, -20], [-16.45, 0.47, 2.8, 150], [-12.6, 1.29, 4.42, 0]]),
    P("study_curtains_west", K + "curtains", -19.85, 0, 90, width=1.9, height=2.85, material=GREEN),
    P("study_curtains_east", K + "curtains", -12.075, 3.2, -90, width=1.7, height=2.85, material=GREEN),
    P("study_bracket_1", "haunted_house_bracket", -14.92, 4.925, 180, y=1.75),
    P("study_bracket_2", "haunted_house_bracket", -19.85, -4.35, 90, y=1.75),
    P("study_writing", K + "writing", -12.07, 4.45, -90, y=2.55, text="she will not ask.\nsit with her\nuntil it strikes", height=0.1, prints=2),
    P("study_stack_1", K + "stack_tall", -19.55, 4.62, 20),
    P("study_stack_2", K + "stack", -17.0, -4.0, -15),
    P("study_stack_3", K + "stack", -14.85, 1.95, 40),
    P("study_web_1", K + "cobweb", -19.84, -4.9, 0, y=3.35, scale=1.3),
    P("study_web_2", K + "cobweb", -12.08, 4.9, 180, y=3.35, scale=1.2),
]
STUDY = [
    P("study_opening", K + "opening", -11.925, -2, 90),
    P("study_war_desk", K + "war_desk", -10.0, -4.5, 0),
    P("study_war_chair", K + "desk_chair", -10.0, -3.72, 180),
    P("study_cylinders", K + "cylinders", -10.52, -4.62, 0, y=0.77),
    P("study_war_lamp", K + "lamp", -9.62, -4.68, 0, y=0.77, energy=0.8),
    P("study_safe_note", "document", -9.63, -4.34, 0, y=0.775, text=D + "safe_note"),
    P("study_offers", K + "offers", -9.98, -4.32, 0, y=0.77, scale=0.8),
    P("study_plan", K + "print", -10.25, -4.92, 0, y=1.85, picture="plan.jpg", width=1.0, height=0.75, frame="pins", prompt="Look at the plan", note="The plan of the sixty-fifth floor. They have drawn everything but the house."),
    P("study_section", K + "print", -9.1, -4.92, 0, y=1.85, picture="section.jpg", width=0.66, height=0.953, frame="pins", prompt="Look at the plan", note="The tower, cut in half. The house is where the sixty-fifth floor should be."),
    P("study_board", K + "board", -8.08, -2.75, -90, y=0.95),
    P("study_clip_block", "document", -8.12, -3.6, -90, y=2.0, text=D + "clip_block", standing=True),
    P("study_clip_yacht", "document", -8.12, -3.1, -90, y=2.01, text=D + "clip_yacht", standing=True),
    P("study_clip_up", "document", -8.12, -2.55, -90, y=2.02, text=D + "clip_up", standing=True),
    P("study_clip_end", "document", -8.12, -2.03, -90, y=2.02, text=D + "clip_end", standing=True),
    P("study_offer_1", "document", -8.12, -3.6, -90, y=1.42, text=D + "offer_1", standing=True),
    P("study_offer_30", "document", -8.12, -3.1, -90, y=1.35, text=D + "offer_30", standing=True),
    P("study_vane", "document", -8.12, -2.4, -90, y=1.4, text=D + "vane", standing=True),
    P("study_tally", "document", -8.12, -1.93, -90, y=1.4, text=D + "tally", standing=True),
    P("study_ear", K + "ear", -8.075, -1.0, -90, y=1.45),
    P("study_tower", K + "tower", -8.55, 0.55, -90),
    P("study_periscope", K + "periscope", -10.05, 0.98, 180),
    P("study_tubes", K + "tubes", -11.925, -0.95, 90, y=1.45),
    P("study_cot", K + "cot", -11.5, 0.28, 90),
    P("study_verse", "document", -11.92, 0.5, 90, y=1.75, text=D + "wall_verse", standing=True),
    P("study_safe", K + "safe", -11.62, -3.55, 90),
    P("study_numbers", K + "writing", -11.92, -3.55, 90, y=1.65, text="17   31   65", height=0.11, reach=3.4),
    P("study_safe_stack", K + "stack_low", -11.7, -3.45, 80, y=1.052),
    P("study_crates", K + "crates", -8.5, -4.62, 0),
    P("study_bracket_3", "haunted_house_bracket", -11.925, -2.9, 90, y=1.8, shines=True, energy=0.7),
    P("study_bracket_4", "haunted_house_bracket", -9.3, 1.225, 180, y=1.8, shines=True, energy=0.7),
    P("study_rug_war", K + "runner", -10.0, -1.9, 90),
    P("study_trunk_stack", K + "stack", -9.15, 1.08, 15),
]
PLACED = on(1, *LIBRARY, *STUDY)

WARM, FIRELIGHT = "#ffb469", "#ff9448"
LIGHTS = on(1,
    Lt("study_glow_gas", -16.2, 0.5, 2.6, e=0.55, r=7, c=WARM, panel=False),
    Lt("study_glow_fire", -17.3, 3.7, 0.7, e=0.6, r=5.5, c=FIRELIGHT, panel=False),
    Lt("study_glow_desk", -14.8, -1.7, 1.35, e=0.3, r=4.5, c=WARM, panel=False),
    Lt("study_glow_door", -14.92, 4.6, 1.95, e=0.3, r=4.5, c=WARM, panel=False),
    Lt("study_glow_corner", -19.5, -4.3, 1.95, e=0.3, r=4.5, c=WARM, panel=False),
    Lt("study_glow_lamp", -9.62, -4.4, 1.35, e=0.4, r=4.5, c=WARM, panel=False),
    Lt("study_glow_bracket", -11.6, -2.9, 2.0, e=0.35, r=5, c=WARM, panel=False),
    Lt("study_glow_south", -9.4, 0.8, 1.9, e=0.35, r=5, c=WARM, panel=False),
)

V = lambda name, x, z, yaw, pitch=0, fov=75, **k: {"name": "haunted_study_" + name, "level": 66, "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch, "fov": fov, **k}
VIEWS = [V("library", -13.0, 4.0, 38, -8), V("fire", -14.2, -0.4, 142, -8), V("secret", -11.4, -1.6, -60, -8)]
