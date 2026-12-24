"""Pip's nursery, upstairs in the Merrow House. Its doll room is in nursery_dolls.py and the bathroom in nursery_bath.py."""
import math

from floor_kit import *

BRASS, IRON, WOOD, BONE = "haunted_brass", "haunted_iron", "haunted_wood", "haunted_bone"
RED, BLUE, OCHRE, GREEN, CREAM = "#7a2622 r0.55", "#28455a r0.55", "#a8802e r0.55", "#2c4a34 r0.55", "#d8ccb0 r0.8"
CEILING = 3.3
W, E, N, S = -19.85, -12.075, 5.075, 14.85 # Faces of the walls.


def leg(x, z, high, wide=0.05, mat=WOOD, y=0):
    """A turned leg."""
    w = wide / 2
    return lathe([[0, 0], [w * 0.55, 0], [w * 0.7, high * 0.03], [w * 0.5, high * 0.1], [w * 0.75, high * 0.3], [w * 0.95, high * 0.55], [w * 0.6, high * 0.68], [w, high * 0.72], [w * 0.6, high * 0.77], [w, high * 0.8], [w, high], [0, high]], x, y, z, mat, sides=14)


def legs(wide, deep, high, thick=0.05, mat=WOOD):
    return [leg(sx * wide / 2, sz * deep / 2, high, thick, mat) for sx in (-1, 1) for sz in (-1, 1)]


def table(wide, deep, high, mat=WOOD, thick=0.05):
    top = 0.028
    return [s(wide, top, deep, 0, high - top, 0, mat, r=0.01), b(wide - 0.1, 0.07, deep - 0.1, 0, high - top - 0.07, 0, mat, r=0.006), *legs(wide - 0.13, deep - 0.13, high - top - 0.07, thick, mat)]


def rug(wide, deep, main, line, field):
    """A pile rug with borders, a medallion and a fringe."""
    out = [b(wide, 0.008, deep, 0, 0, 0, main), b(wide - 0.16, 0.002, deep - 0.16, 0, 0.008, 0, line), b(wide - 0.22, 0.002, deep - 0.22, 0, 0.0095, 0, field),
           b(wide - 0.52, 0.002, deep - 0.52, 0, 0.011, 0, line), b(wide - 0.56, 0.002, deep - 0.56, 0, 0.0125, 0, main)]
    for k, (size, mat) in enumerate(((0.9, line), (0.82, field), (0.5, line), (0.44, main))):
        half = size * min(wide, deep) / 2 * 0.72
        out.append(b(half * 1.42, 0.002, half * 1.42, 0, 0.014 + k * 0.0012, 0, mat, turn=[0, 45, 0]))
    n = int(deep / 0.05)
    for side in (-1, 1):
        out += [b(0.07, 0.004, 0.016, side * (wide / 2 + 0.03), 0, (i + 0.5) * deep / n - deep / 2, "#b8a884 r1") for i in range(n)]
        for i in range(int(wide / 0.4)):
            out.append(b(0.12, 0.002, 0.12, (i + 0.5) * 0.4 - int(wide / 0.4) * 0.2, 0.0115, side * (deep / 2 - 0.185), line, turn=[0, 45, 0]))
    return out


def web(reach, seed=1):
    """A cobweb across a corner. Its origin is the corner, up under the ceiling; it hangs into +X and +Z."""
    out, ends = [], []
    for i in range(6):
        a = math.radians(4 + i * 16.4)
        far = reach * (0.85 + 0.25 * math.sin(seed * 5 + i * 2.1))
        ends.append((math.cos(a) * far, -0.32 * far * math.sin(math.radians(i * 36)) - 0.02, math.sin(a) * far))
        out.append(tube([[0, 0, 0], [ends[-1][0] * 0.5, ends[-1][1] * 0.6, ends[-1][2] * 0.5], list(ends[-1])], 0.0011, "#b8b4a8 r1", y=0, sides=3))
    for ring in (0.25, 0.42, 0.58, 0.74, 0.9):
        path = []
        for i, q in enumerate(ends):
            path.append([c * ring for c in q])
            if i < 5:
                path.append([(q[k] + ends[i + 1][k]) / 2 * ring * 0.93 - (0.015 if k == 1 else 0) for k in range(3)])
        out.append(tube(path, 0.001, "#b8b4a8 r1", sides=3))
    return [{**q, "solid": False} for q in out]


def child_bed():
    """An iron bedstead, 1.75 m long, with its head at +X and its side to +Z. An arm holds the mobile over it."""
    out = [hit(1.75, 0.5, 0.86, 0, 0, 0)]
    iron = "#22262a r0.45 m0.6"
    for end, high in ((0.87, 1.12), (-0.87, 0.82)):
        for z in (-0.41, 0.41):
            out += [tube([[end, 0, z], [end, high, z]], 0.017, iron), sph(0.055, 0.055, 0.055, end, high, z, BRASS), sph(0.045, 0.03, 0.045, end, 0, z, iron)]
        out.append(tube([[end, high - 0.1, -0.41], [end, high + 0.07, -0.22], [end, high + 0.12, 0], [end, high + 0.07, 0.22], [end, high - 0.1, 0.41]], 0.012, iron))
        out.append(tube([[end, 0.46, -0.41], [end, 0.46, 0.41]], 0.011, iron))
        for i in range(5):
            z = (i - 2) * 0.13
            top = high + 0.11 - abs(i - 2) * 0.045
            out.append(tube([[end, 0.46, z], [end, top, z]], 0.006, iron))
            out.append(sph(0.026, 0.026, 0.026, end, 0.7, z, BRASS, sides=10))
    out += [b(1.72, 0.03, 0.8, 0, 0.32, 0, iron), b(1.7, 0.16, 0.82, 0, 0.345, 0, "#b8ac94 r1", r=0.05), b(1.2, 0.045, 0.88, -0.2, 0.485, 0, "#5a4a62 r1", r=0.02),
            b(0.3, 0.05, 0.885, 0.48, 0.488, 0, "#d8d0bc r1", r=0.02), b(0.36, 0.11, 0.62, 0.65, 0.5, 0, "#ddd6c4 r1", r=0.05)]
    patches = ["#7a4a4c r1", "#4a5a6a r1", "#8a7a4e r1", "#4c5c48 r1", "#6e5a72 r1", "#8c6a52 r1"]
    for i in range(8):
        for j in range(5):
            out.append(b(0.142, 0.003, 0.158, -0.725 + i * 0.148, 0.5285, (j - 2) * 0.165, patches[(i * 5 + j * 3 + i * j) % 6], r=0.0014))
    out.append(tube([[0.87, 1.0, -0.36], [0.87, 1.7, -0.36], [0.84, 2.1, -0.33], [0.65, 2.32, -0.24], [0.35, 2.38, -0.1], [0.1, 2.36, 0]], 0.009, iron))
    return out


def toy_shelf():
    """Low open shelves, 1.9 m wide, with yesterday's toys on them. The top is at 0.9."""
    out = [hit(1.9, 0.9, 0.34, 0, 0, 0), b(1.94, 0.03, 0.37, 0, 0.87, 0, WOOD, r=0.008), b(1.9, 0.09, 0.33, 0, 0, 0, WOOD), b(1.86, 0.78, 0.012, 0, 0.09, -0.16, "#28333c r0.9")]
    for x in (-0.935, -0.31, 0.31, 0.935):
        out.append(b(0.025, 0.79, 0.33, x, 0.085, 0, WOOD))
    out.append(b(1.86, 0.02, 0.32, 0, 0.47, 0, WOOD))
    # Picture books, some of them leaning.
    covers = [RED, BLUE, OCHRE, GREEN, "#4c3450 r0.7", "#3a2c24 r0.7", CREAM]
    x = -0.9
    for i in range(12):
        thick, high = 0.022 + 0.014 * ((i * 7) % 4) / 3, 0.2 + 0.07 * ((i * 5) % 6) / 5
        out.append(b(thick, high, 0.17, x + thick / 2, 0.491, 0.02, covers[(i * 3) % 7], r=0.003))
        out.append(b(thick + 0.001, 0.008, 0.171, x + thick / 2, 0.491 + high * 0.8, 0.02, BRASS))
        x += thick + 0.002
    out.append(b(0.03, 0.24, 0.17, x + 0.05, 0.495, 0.02, RED, r=0.003, turn=[0, 0, 17]))
    # A Noah's ark, and a short queue.
    out += [prism([[-0.2, 0.06], [-0.15, 0], [0.15, 0], [0.2, 0.06], [0.17, 0.07], [-0.17, 0.07]], 0.12, 0.0, 0.491, -0.03, OCHRE), b(0.18, 0.08, 0.09, 0, 0.561, -0.03, CREAM), prism([[-0.11, 0], [0.11, 0], [0, 0.06]], 0.11, 0, 0.641, -0.03, RED)]
    for i in range(6):
        out += [sph(0.036, 0.022, 0.016, -0.24 + i * 0.05 + (0.24 if i > 2 else 0), 0.505, 0.1, [CREAM, "#3a2c24 r0.8", OCHRE][i // 2], sides=8), b(0.026, 0.016, 0.01, -0.24 + i * 0.05 + (0.24 if i > 2 else 0), 0.491, 0.1, "#3a2c24 r0.8")]
        out.append(sph(0.014, 0.018, 0.012, -0.222 + i * 0.05 + (0.24 if i > 2 else 0), 0.518, 0.1, [CREAM, "#3a2c24 r0.8", OCHRE][i // 2], sides=8))
    # Tin soldiers in mourning, one lying down.
    for i in range(7):
        x = 0.42 + i * 0.07
        if i != 4:
            out += [lathe([[0, 0], [0.014, 0], [0.014, 0.004], [0.008, 0.006], [0.01, 0.04], [0.013, 0.06], [0.006, 0.068], [0, 0.068]], x, 0.491, 0.06, "#1c1c22 r0.4 m0.5", sides=10), sph(0.015, 0.017, 0.015, x, 0.557, 0.06, "#d8b494 r0.6", sides=8), cyl(0.013, 0.022, x, 0.571, 0.06, RED)]
    out += [cyl(0.02, 0.07, 0.7, 0.502, 0.1, "#1c1c22 r0.4 m0.5", turn=[0, 0, 84])]
    # Below: skittles, a drum, a ball and a ship.
    for i in range(6):
        out.append(lathe([[0, 0], [0.02, 0], [0.027, 0.05], [0.016, 0.1], [0.012, 0.12], [0.019, 0.14], [0.014, 0.162], [0, 0.166]], -0.84 + (i % 3) * 0.075 + (i // 3) * 0.035, 0.09, -0.04 + (i // 3) * 0.08, [CREAM, RED][i % 2], sides=12))
    out += [cyl(0.24, 0.17, -0.48, 0.09, 0.02, RED), cyl(0.25, 0.016, -0.48, 0.09, 0.02, BRASS), cyl(0.25, 0.016, -0.48, 0.244, 0.02, BRASS), cyl(0.235, 0.004, -0.48, 0.26, 0.02, CREAM)]
    for i in range(10):
        a = math.tau * i / 10
        out.append(tube([[-0.48 + 0.122 * math.cos(a), 0.105, 0.02 + 0.122 * math.sin(a)], [-0.48 + 0.122 * math.cos(a + 0.314), 0.245, 0.02 + 0.122 * math.sin(a + 0.314)]], 0.002, CREAM, sides=4))
    out += [prism([[-0.21, 0.09], [-0.15, 0], [0.13, 0], [0.24, 0.1]], 0.09, 0.0, 0.1, 0.0, "#3a2c24 r0.6"), cyl(0.008, 0.26, 0.04, 0.17, 0, WOOD), cyl(0.007, 0.2, -0.09, 0.17, 0, WOOD), prism([[-0.0, 0], [0.13, 0.02], [0.0, 0.2]], 0.003, 0.05, 0.2, 0, CREAM), prism([[-0.1, 0.0], [0.0, 0], [0.0, 0.15]], 0.003, -0.095, 0.2, 0, CREAM), b(0.22, 0.012, 0.06, 0, 0.09, 0, WOOD)]
    for i in range(5):
        out.append(sph(0.13 - 0.0002 * i, 0.13, 0.13, 0.46, 0.09, 0.03, [RED, CREAM, BLUE, CREAM, RED][i], sides=20) if i == 0 else cyl(0.131 - abs(i - 2.5) * 0.006, 0.012, 0.46, 0.115 + i * 0.016, 0.03, [RED, CREAM, BLUE, CREAM, RED][i]))
    out += [b(0.2, 0.05, 0.22, 0.75, 0.09, 0.0, CREAM, r=0.004), b(0.19, 0.045, 0.21, 0.745, 0.14, 0.005, GREEN, r=0.004, turn=[0, 6, 0]), b(0.17, 0.04, 0.2, 0.755, 0.185, 0, BLUE, r=0.004, turn=[0, -9, 0])]
    return out


def booth():
    """The puppet booth, 1.15 m wide: striped cloth below, and a proscenium with a scalloped canopy. The stage board is at 0.95."""
    out = [hit(1.15, 0.95, 0.5, 0, 0, 0), b(1.15, 0.03, 0.5, 0, 0.92, 0, WOOD, r=0.006), b(1.15, 0.08, 0.5, 0, 0, 0, WOOD), b(1.1, 2.1, 0.02, 0, 0, -0.24, "#3a2430 r0.9")]
    for side in (-1, 1):
        out.append(b(0.045, 2.1, 0.045, side * 0.55, 0, 0.22, WOOD, r=0.006))
        for i in range(8):
            out.append(b(0.008, 0.86, 0.058, side * 0.565, 0.08, -0.2 + i * 0.056, [RED, CREAM][i % 2]))
            out.append(b(0.008, 1.1, 0.058, side * 0.565, 0.95, -0.2 + i * 0.056, [RED, CREAM][i % 2]))
        out.append(sph(0.07, 0.07, 0.07, side * 0.55, 2.1, 0.22, BRASS))
    out += [b(1.16, 0.2, 0.03, 0, 1.86, 0.235, RED), b(1.2, 0.035, 0.05, 0, 2.05, 0.235, WOOD, r=0.008), b(1.2, 0.02, 0.05, 0, 1.85, 0.235, BRASS, r=0.006), b(1.12, 0.02, 0.48, 0, 2.07, 0, "#3a2430 r0.9")]
    for i in range(9):
        out.append(cyl(0.128, 0.012, (i - 4) * 0.128, 1.79 + 0.064, 0.24, [RED, CREAM][i % 2], turn=[90, 0, 0]))
    return out


def mantel():
    """A small painted mantelpiece with a cast iron grate. The grate's middle is at [0, 0.24, 0.02]."""
    paint = "#4a4f50 r0.6"
    out = [s(0.24, 1.08, 0.24, -0.5, 0, 0, paint, r=0.008), s(0.24, 1.08, 0.24, 0.5, 0, 0, paint, r=0.008), s(0.78, 0.36, 0.24, 0, 0.72, 0, paint, r=0.008), s(1.42, 0.04, 0.32, 0, 1.1, 0.03, paint, r=0.012), b(1.32, 0.03, 0.27, 0, 1.075, 0.01, paint, r=0.01),
           b(0.78, 0.74, 0.02, 0, 0, -0.1, "#100e0e r1"), s(1.3, 0.05, 0.42, 0, 0, 0.29, "haunted_slates", r=0.01), hit(0.76, 0.72, 0.12, 0, 0, 0.05)]
    for side in (-1, 1):
        out += [b(0.14, 0.62, 0.012, side * 0.5, 0.26, 0.122, paint, r=0.005), b(0.26, 0.14, 0.26, side * 0.5, 0, 0.005, paint, r=0.01), b(0.26, 0.05, 0.26, side * 0.5, 0.99, 0.005, paint, r=0.01),
                b(0.07, 0.72, 0.03, side * 0.35, 0, 0.1, IRON, r=0.006), sph(0.07, 0.07, 0.02, side * 0.5, 0.915, 0.126, BRASS)]
        for i in range(4): # Tiles with lilies.
            out.append(b(0.075, 0.075, 0.006, side * 0.35, 0.12 + i * 0.15, 0.118, ["#3a5888 r0.2", "#c8c0a8 r0.2"][i % 2], r=0.002))
    out += [b(0.72, 0.09, 0.03, 0, 0.64, 0.1, IRON, r=0.006), prism([[-0.3, 0], [0.3, 0], [0.24, 0.07], [0, 0.11], [-0.24, 0.07]], 0.05, 0, 0.55, 0.1, IRON), prism([[-0.2, 0], [0, -0.05], [0.2, 0], [0.13, 0.12], [0, 0.17], [-0.13, 0.12]], 0.012, 0, 0.83, 0.122, paint)]
    # A tall fender, as nurseries have.
    rail = [[-0.62, 0, 0.12], [-0.62, 0, 0.46], [0.62, 0, 0.46], [0.62, 0, 0.12]]
    for y, r in ((0.07, 0.008), (0.62, 0.013), (0.35, 0.005)):
        out.append(tube([[q[0], y, q[2]] for q in rail], r, BRASS))
    for i in range(21):
        out.append(tube([[-0.6 + i * 0.06, 0.05, 0.46], [-0.6 + i * 0.06, 0.62, 0.46]], 0.0028, BRASS, sides=5))
    for i in range(5):
        for side in (-1, 1):
            out.append(tube([[side * 0.62, 0.05, 0.16 + i * 0.06], [side * 0.62, 0.62, 0.16 + i * 0.06]], 0.0028, BRASS, sides=5))
    out.append(hit(1.26, 0.64, 0.06, 0, 0, 0.45))
    # On the shelf: two dogs, not looking at each other, and stockings hung to air.
    for side in (-1, 1):
        out += [sph(0.07, 0.1, 0.09, side * 0.55, 1.14, 0.04, "#e0d8c4 r0.25"), sph(0.06, 0.06, 0.07, side * 0.55, 1.225, 0.06, "#e0d8c4 r0.25"), sph(0.022, 0.05, 0.03, side * 0.55 - 0.03, 1.225, 0.055, "#6a4428 r0.3"), sph(0.022, 0.05, 0.03, side * 0.55 + 0.03, 1.225, 0.055, "#6a4428 r0.3"), sph(0.014, 0.01, 0.012, side * 0.55, 1.248, 0.095, "#14100e r0.3")]
    return out


def wardrobe():
    """A child's wardrobe, 1.2 by 2.05 m, open in front for its doors. Eight small dresses hang in it."""
    out = [hit(1.2, 2.05, 0.04, 0, 0, -0.26), hit(0.05, 2.05, 0.54, -0.575, 0, 0), hit(0.05, 2.05, 0.54, 0.575, 0, 0), hit(1.2, 0.14, 0.54, 0, 0, 0),
           b(1.16, 1.95, 0.02, 0, 0.08, -0.26, WOOD), b(0.05, 1.95, 0.54, -0.555, 0.06, 0, WOOD, r=0.006), b(0.05, 1.95, 0.54, 0.555, 0.06, 0, WOOD, r=0.006), b(1.1, 0.03, 0.5, 0, 0.12, 0, WOOD), b(1.16, 0.09, 0.53, 0, 0.05, 0, WOOD, r=0.006),
           b(1.16, 0.05, 0.54, 0, 1.95, 0, WOOD), b(1.24, 0.03, 0.59, 0, 2.0, 0.01, WOOD, r=0.01), b(1.3, 0.035, 0.63, 0, 2.03, 0.015, WOOD, r=0.014), prism([[-0.5, 0], [0.5, 0], [0.42, 0.06], [0.16, 0.1], [0, 0.19], [-0.16, 0.1], [-0.42, 0.06]], 0.04, 0, 2.06, 0.26, WOOD),
           tube([[-0.53, 1.82, -0.02], [0.53, 1.82, -0.02]], 0.011, BRASS)]
    for x in (-0.52, 0.52):
        for z in (-0.2, 0.22):
            out.append(sph(0.08, 0.07, 0.08, x, 0, z, WOOD))
    colors = ["#e0d8c4 r1", "#17151a r1", "#5c6e80 r1", "#17151a r1", "#8a5a5e r1", "#e0d8c4 r1", "#17151a r1", "#17151a r1"]
    for i, color in enumerate(colors): # They get longer from left to right.
        x, long = -0.46 + i * 0.131, 0.62 + i * 0.09
        out += [tube([[x, 1.82, -0.02], [x, 1.76, -0.02]], 0.003, IRON, sides=5), b(0.03, 0.04, 0.24, x, 1.73, -0.02, color, r=0.014), b(0.05, 0.2, 0.22, x, 1.55, -0.02, color, r=0.022), b(0.028, 0.24, 0.05, x, 1.5, 0.12, color, r=0.012, turn=[-8, 0, 0]),
                b(0.066, long - 0.16, 0.27, x, 1.74 - long, -0.02, color, r=0.024), b(0.07, 0.018, 0.28, x, 1.75 - long, -0.02, CREAM, r=0.006)]
    for i in range(3): # Boots, in three sizes.
        for side in (-1, 1):
            out += [b(0.05, 0.03, 0.12 + i * 0.012, -0.35 + i * 0.32 + side * 0.035, 0.15, 0.05, "#17130f r0.3", r=0.012), cyl(0.05, 0.08 + i * 0.01, -0.35 + i * 0.32 + side * 0.035, 0.165, 0.02, "#17130f r0.3")]
    return out


def window_seat():
    """A chest under a window, 1.24 m wide, with a cushion at 0.47. Its doors are in front."""
    out = [hit(1.24, 0.42, 0.04, 0, 0, -0.2), hit(1.24, 0.06, 0.48, 0, 0.36, 0), hit(0.05, 0.4, 0.46, -0.595, 0, 0), hit(0.05, 0.4, 0.46, 0.595, 0, 0),
           b(0.05, 0.4, 0.46, -0.595, 0, 0, WOOD, r=0.006), b(0.05, 0.4, 0.46, 0.595, 0, 0, WOOD, r=0.006), b(1.2, 0.03, 0.44, 0, 0, 0, WOOD), b(1.28, 0.03, 0.5, 0, 0.385, 0, WOOD, r=0.01), b(1.24, 0.38, 0.015, 0, 0, -0.22, "#1a1512 r0.9"),
           b(1.2, 0.075, 0.44, 0, 0.412, 0, "haunted_velvet_plum", r=0.03), b(0.36, 0.3, 0.12, -0.4, 0.48, -0.12, "#8a7a4e r1", r=0.055, turn=[-18, 14, 0]), b(0.32, 0.28, 0.11, 0.42, 0.48, -0.13, "#4c5c6a r1", r=0.05, turn=[-20, -12, 4])]
    for i in range(3):
        out.append(sph(0.02, 0.012, 0.02, -0.4 + i * 0.4, 0.483, 0.03, "#2c1830 r0.8", sides=8))
    return out


def toy_chest():
    """The bottom of a painted chest, 0.9 m wide and 0.42 high. Its lid is the hiding place."""
    paint = "#36505a r0.6"
    out = [hit(0.9, 0.42, 0.04, 0, 0, -0.22), hit(0.9, 0.42, 0.04, 0, 0, 0.22), hit(0.04, 0.42, 0.46, -0.43, 0, 0), hit(0.04, 0.42, 0.46, 0.43, 0, 0),
           b(0.9, 0.36, 0.022, 0, 0.05, -0.215, paint), b(0.9, 0.36, 0.022, 0, 0.05, 0.215, paint), b(0.022, 0.36, 0.44, -0.44, 0.05, 0, paint), b(0.022, 0.36, 0.44, 0.44, 0.05, 0, paint), b(0.88, 0.02, 0.43, 0, 0.05, 0, "#1a1512 r1"), b(0.94, 0.05, 0.49, 0, 0.0, 0, WOOD, r=0.01)]
    for side in (-1, 1):
        out += [b(0.035, 0.37, 0.006, side * 0.29, 0.045, 0.229, BRASS), tube([[side * 0.455, 0.27, -0.06], [side * 0.49, 0.22, -0.05], [side * 0.49, 0.22, 0.05], [side * 0.455, 0.27, 0.06]], 0.007, IRON)]
    out += [prism([[0, 0], [0.05, 0.05], [0.09, 0.03], [0.07, 0.1], [0.02, 0.1], [0, 0.16], [-0.02, 0.1], [-0.07, 0.1], [-0.09, 0.03], [-0.05, 0.05]], 0.004, 0, 0.14, 0.229, CREAM)]
    # A bear with one ear, some bricks and a paper hat, for when she is not in.
    out += [sph(0.2, 0.2, 0.17, -0.2, 0.07, 0, "#7a5a3a r1"), sph(0.15, 0.14, 0.14, -0.2, 0.24, 0.01, "#7a5a3a r1"), sph(0.05, 0.05, 0.03, -0.255, 0.345, 0, "#7a5a3a r1"), sph(0.06, 0.05, 0.05, -0.2, 0.27, 0.07, "#a08058 r1"), sph(0.014, 0.014, 0.01, -0.225, 0.325, 0.068, "#0c0a0a r0.1"), sph(0.014, 0.014, 0.01, -0.175, 0.325, 0.068, "#0c0a0a r0.1")]
    out += [b(0.09, 0.09, 0.09, 0.05 + i * 0.1, 0.07, -0.05 + (i % 2) * 0.1, [RED, OCHRE, BLUE][i], turn=[0, i * 25, 0]) for i in range(3)]
    return out


def post():
    """The counting post: an old newel, padded at the height of a forehead. Its tallies go on the front."""
    out = [s(0.15, 1.72, 0.15, 0, 0.12, 0, WOOD, r=0.008), s(0.42, 0.07, 0.42, 0, 0, 0, WOOD, r=0.02), b(0.3, 0.06, 0.3, 0, 0.065, 0, WOOD, r=0.02), b(0.21, 0.03, 0.21, 0, 1.82, 0, WOOD, r=0.01), b(0.18, 0.02, 0.18, 0, 1.85, 0, WOOD, r=0.008),
           lathe([[0, 0], [0.05, 0], [0.035, 0.02], [0.06, 0.05], [0.078, 0.1], [0.06, 0.15], [0.02, 0.175], [0, 0.18]], 0, 1.86, 0, WOOD), b(0.158, 0.22, 0.03, 0, 1.42, 0.078, "haunted_velvet_plum", r=0.014), b(0.17, 0.012, 0.17, 0, 1.4, 0, BRASS, r=0.004), b(0.17, 0.012, 0.17, 0, 1.65, 0, BRASS, r=0.004)]
    for x in (-0.055, 0.055):
        out.append(b(0.012, 0.9, 0.004, x, 0.3, 0.0755, "#120c0a r0.5"))
    for i, (x, y) in enumerate(((-0.04, 0.62), (0.03, 0.75), (-0.02, 0.84))): # Lilies cut with a pocket knife.
        out.append(prism([[0, 0], [0.012, 0.016], [0.02, 0.034], [0.006, 0.026], [0, 0.04], [-0.006, 0.026], [-0.02, 0.034], [-0.012, 0.016]], 0.002, x * 0.6, y, 0.0755, "#9a7448 r0.8"))
    return out


def marble_frame():
    return [q for side in (-1, 1) for q in (b(0.05, 1.5, 0.035, side * 0.65, -0.75, 0.0175, WOOD, r=0.008), b(1.35, 0.05, 0.04, 0, side * 0.725 - 0.025, 0.02, WOOD, r=0.008), sph(0.06, 0.06, 0.04, side * 0.65, 0.68, 0.03, BRASS))]


def small_chair():
    """A child's ladder-back chair. A grown person can just sit on it."""
    out = [s(0.34, 0.03, 0.32, 0, 0.32, 0, WOOD, r=0.012), hit(0.32, 0.32, 0.3, 0, 0, 0)]
    for x in (-0.14, 0.14):
        out += [leg(x, 0.13, 0.32, 0.036), tube([[x, 0, -0.13], [x, 0.34, -0.14], [x, 0.74, -0.19]], 0.014, WOOD), sph(0.035, 0.04, 0.035, x, 0.73, -0.19, WOOD, sides=10)]
        out.append(tube([[x, 0.14, -0.13], [x, 0.14, 0.13]], 0.008, WOOD, sides=6))
    out += [b(0.27, 0.045, 0.012, 0, 0.46 + i * 0.1, -0.155 - i * 0.013, WOOD, r=0.005) for i in range(3)]
    return out


def round_table():
    out = [cyl(0.5, 0.025, 0, 0.62, 0, WOOD, solid=True), cyl(0.46, 0.02, 0, 0.602, 0, WOOD), lathe([[0, 0], [0.05, 0], [0.03, 0.04], [0.045, 0.14], [0.02, 0.24], [0.03, 0.28], [0.02, 0.32], [0.05, 0.41], [0, 0.41]], 0, 0.2, 0, WOOD)]
    for i in range(3):
        a = math.tau * i / 3 + 0.5
        c, d = math.cos(a), math.sin(a)
        out.append(tube([[c * 0.02, 0.25, d * 0.02], [c * 0.1, 0.2, d * 0.1], [c * 0.17, 0.06, d * 0.17], [c * 0.23, 0.02, d * 0.23]], 0.016, WOOD))
    out += [cyl(0.44, 0.003, 0, 0.6455, 0, "#d8d0bc r1")]
    return out


PROPS = {
    "haunted_nursery_bed": prop(child_bed(), seats=[{"at": [-0.1, 0.53, 0.25], "size": [1.2, 0.6, 0.4]}]),
    "haunted_nursery_hideaway": prop(script="haunted/nursery/hideaway"),
    "haunted_nursery_mobile": prop(script="haunted/nursery/mobile"),
    "haunted_nursery_nightstand": prop(models=[model("ClassicNightstand_01")], boxes=[hit(0.54, 0.69, 0.4, 0, 0, 0)]),
    "haunted_nursery_night_light": prop(script="haunted/nursery/night_light"),
    "haunted_nursery_toys": prop(toy_shelf()),
    "haunted_nursery_jack_box": prop(script="haunted/nursery/jack_box"),
    "haunted_nursery_top": prop(script="haunted/nursery/top"),
    "haunted_nursery_kaleidoscope": prop(script="haunted/nursery/kaleidoscope"),
    "haunted_nursery_phone": prop(script="haunted/nursery/toy_phone"),
    "haunted_nursery_booth": prop(booth()),
    "haunted_nursery_theater": prop(script="haunted/nursery/toy_theater"),
    "haunted_nursery_fire": prop(mantel(), script="haunted/nursery/fire"),
    "haunted_nursery_wardrobe": prop(wardrobe()),
    "haunted_nursery_heights": prop(script="haunted/nursery/height_marks"),
    "haunted_nursery_horse": prop(script="haunted/nursery/rocking_horse"),
    "haunted_nursery_marbles": prop(marble_frame(), script="haunted/nursery/marble_run"),
    "haunted_nursery_window_seat": prop(window_seat(), seats=[{"at": [0, 0.5, 0.02], "size": [1.2, 0.7, 0.42]}]),
    "haunted_nursery_chalkboard": prop(script="haunted/nursery/chalkboard"),
    "haunted_nursery_rocker": prop(models=[model("Rockingchair_01", y=-0.1)], boxes=[hit(0.6, 0.4, 0.6, 0, 0, 0), b(0.44, 0.05, 0.42, 0, 0.405, 0.03, "#5a4a62 r1", r=0.022)], seats=[{"at": [0, 0.45, 0.05], "size": [0.55, 0.8, 0.5]}]),
    "haunted_nursery_side_table": prop(round_table()),
    "haunted_nursery_chest": prop(toy_chest()),
    "haunted_nursery_rug": prop(rug(3.9, 2.9, "#3c2430 r1", "#a08850 r1", "#24333e r1")),
    "haunted_nursery_train": prop(script="haunted/nursery/train"),
    "haunted_nursery_low_table": prop(table(1.05, 0.6, 0.5)),
    "haunted_nursery_small_chair": prop(small_chair(), seats=[{"at": [0, 0.36, 0], "size": [0.34, 0.5, 0.32]}]),
    "haunted_nursery_blocks": prop(script="haunted/nursery/blocks"),
    "haunted_nursery_post": prop(post(), script="haunted/nursery/hide_seek"),
    "haunted_nursery_silhouette": prop(script="haunted/nursery/silhouette"),
    "haunted_nursery_veiled": prop(script="haunted/nursery/veiled"),
    "haunted_nursery_curtains": prop(script="hotel/curtains"),
    "haunted_nursery_web": prop(web(0.55)),
    "haunted_nursery_web_big": prop(web(0.85, 3)),
}


def hide(id, x, z, yaw, spot, room, style, title, size, at, material, ghost_at, peep, line, ghost_yaw=0.0):
    """A hiding place in front of something. Its moving part closes that thing."""
    return P(id, "haunted_nursery_hideaway", x, z, yaw, spot=spot, room=room, style=style, title=title, size=size, at=at, material=material, ghost_at=ghost_at, peep=peep, line=line, ghost_yaw=ghost_yaw)


BED = (-18.95, 6.05)
PLACED = on(2,
    P("nursery_bed", "haunted_nursery_bed", *BED, 90),
    hide("nursery_under_bed", *BED, 90, "bed", "nursery", "flap", "Look under the bed", [1.62, 0.33, 0.02], [0, 0.17, 0.41], "#cfc6b0 r1", [-0.3, 0, 0.62], [0.2, 0.0, 0.43], "A slipper, and dust shaped like somebody lying down."),
    P("nursery_mobile", "haunted_nursery_mobile", BED[0], BED[1] - 0.1, y=2.36),
    P("nursery_nightstand", "haunted_nursery_nightstand", -18.05, N + 0.23),
    P("nursery_night_light", "haunted_nursery_night_light", -18.05, N + 0.22, y=0.7),
    P("nursery_toys", "haunted_nursery_toys", -16.35, N + 0.19),
    P("nursery_jack", "haunted_nursery_jack_box", -15.75, N + 0.19, -14, y=0.9),
    P("nursery_top", "haunted_nursery_top", -16.2, N + 0.2, y=0.9),
    P("nursery_kaleidoscope", "haunted_nursery_kaleidoscope", -16.6, N + 0.16, y=0.9),
    P("nursery_phone", "haunted_nursery_phone", -17.05, N + 0.17, 12, y=0.9),
    P("nursery_silhouette_josiah", "haunted_nursery_silhouette", -17.0, N, y=1.72, who="josiah", title="J. Merrow, Undertaker"),
    P("nursery_silhouette_adelaide", "haunted_nursery_silhouette", -16.35, N, y=1.84, who="adelaide", title="Aunt Adelaide"),
    P("nursery_silhouette_ambrose", "haunted_nursery_silhouette", -15.7, N, y=1.72, who="ambrose", title="Uncle Ambrose, holding still"),
    P("nursery_silhouette_pip", "haunted_nursery_silhouette", E, 9.95, -90, y=1.68, who="pip", title="Philippa, aged seven"),
    P("nursery_rules", "document", -14.65, N + 0.012, y=1.42, text="haunted_nursery/rules", standing=True, fixed=True),
    P("nursery_booth", "haunted_nursery_booth", E - 0.27, 8.25, -90),
    hide("nursery_behind_booth", E - 0.27, 8.25, -90, "booth", "nursery", "curtain", "Look inside the puppet booth", [1.04, 0.84, 0.02], [0, 0.5, 0.25], "#6a2430 r1", [0, 0, 0.55], [0.3, 0.0, 0.3], "Two puppets, hanging by the neck. They were only put away."),
    P("nursery_theater", "haunted_nursery_theater", E - 0.27 - 0.2, 8.25, -90, y=0.95),
    P("nursery_fire", "haunted_nursery_fire", E - 0.13, 9.95, -90),
    P("nursery_wardrobe", "haunted_nursery_wardrobe", E - 0.29, 11.5, -90),
    hide("nursery_in_wardrobe", E - 0.29, 11.5, -90, "wardrobe", "nursery", "doors", "Look in the wardrobe", [1.06, 1.8, 0.024], [0, 1.04, 0.262], WOOD, [0, 0.15, 0.1], [0.24, 0.02, 0.3], "Eight small dresses. Each is a size bigger than the last."),
    P("nursery_heights", "haunted_nursery_heights", E, 12.62, -90),
    P("nursery_horse", "haunted_nursery_horse", -18.35, 8.75, 62),
    P("nursery_marbles", "haunted_nursery_marbles", W, 10.0, 90, y=1.3),
    P("nursery_window_seat", "haunted_nursery_window_seat", W + 0.25, 12.0, 90),
    hide("nursery_in_window_seat", W + 0.25, 12.0, 90, "window_seat", "nursery", "doors", "Look in the window seat", [1.13, 0.34, 0.02], [0, 0.205, 0.232], WOOD, [0, 0, 0.6], [0.3, 0.0, 0.26], "Half a sandwich, wrapped in a page about sandwiches."),
    P("nursery_chalkboard", "haunted_nursery_chalkboard", -16.0, S, 180, y=1.38),
    P("nursery_rocker", "haunted_nursery_rocker", -18.75, 13.75, 135),
    P("nursery_side_table", "haunted_nursery_side_table", -17.75, 14.3),
    P("nursery_alphabet", "document", -17.68, 14.22, 168, y=0.65, text="haunted_nursery/alphabet"),
    P("nursery_book", "document", -17.9, 14.42, 200, y=0.65, text="haunted_nursery/nanny"),
    P("nursery_chest", "haunted_nursery_chest", -13.95, S - 0.3, 180),
    hide("nursery_in_chest", -13.95, S - 0.3, 180, "chest", "nursery", "lid", "Look in the toy chest", [0.92, 0.05, 0.47], [0, 0.44, 0], "#36505a r0.6", [0, 0, 0.62], [0.25, 0.0, 0.27], "A bear with one ear. He says nothing, loyally."),
    P("nursery_rug", "haunted_nursery_rug", -16.0, 9.9, 90),
    P("nursery_train", "haunted_nursery_train", -16.05, 9.1, 90, y=0.018),
    P("nursery_low_table", "haunted_nursery_low_table", -16.1, 12.0),
    P("nursery_small_chair_1", "haunted_nursery_small_chair", -16.35, 11.5, 8),
    P("nursery_small_chair_2", "haunted_nursery_small_chair", -15.6, 12.55, 196),
    P("nursery_blocks", "haunted_nursery_blocks", -16.1, 12.05, y=0.5),
    P("nursery_post", "haunted_nursery_post", -14.2, 10.6),
    *[P(f"nursery_curtain_{i + 1}", "haunted_nursery_curtains", x, z, yaw, width=1.75, height=3.0, material="haunted_velvet_plum", shut=shut) for i, (x, z, yaw, shut) in enumerate(((W, 8.0, 90, False), (W, 12.0, 90, False), (-18.0, S, 180, False), (-14.0, S, 180, False)))],
    P("nursery_bracket_1", "haunted_house_bracket", E, 7.35, -90, y=1.8, lit=True),
    P("nursery_bracket_2", "haunted_house_bracket", W, 13.7, 90, y=1.75, lit=True),
    P("nursery_bracket_3", "haunted_house_bracket", -17.15, S, 180, y=1.85, lit=True),
    P("nursery_mantel_candle", "haunted_house_candle", E - 0.12, 9.62, y=1.14, height=0.09),
    P("nursery_web_1", "haunted_nursery_web_big", W + 0.01, N + 0.01, y=CEILING - 0.14),
    P("nursery_web_2", "haunted_nursery_web", E - 0.01, S - 0.01, 180, y=CEILING - 0.14),
    P("nursery_picture", "hotel_painting", BED[0], N, y=1.75, work="saddle_horse", long=0.72),
    P("nursery_veiled_words", "haunted_nursery_veiled", W, 6.9, 90, y=1.15, text="I am never\nunder the bed twice", height=0.075),
    P("nursery_veiled_hands", "haunted_nursery_veiled", E, 7.0, -90, y=0.95, hands=6),
)
WARM = "#ffb469"
LIGHTS = on(2,
    Lt("nursery_glow_1", E - 0.35, 7.35, 2.0, e=0.45, r=5.5, c=WARM, panel=False),
    Lt("nursery_glow_2", W + 0.35, 13.7, 2.0, e=0.5, r=6, c=WARM, panel=False),
    Lt("nursery_glow_3", -17.15, S - 0.35, 2.1, e=0.45, r=6, c=WARM, panel=False),
    Lt("nursery_glow_night", -18.0, 5.6, 1.1, e=0.35, r=5, c="#ffbc78", panel=False),
    Lt("nursery_glow_fire", -12.9, 9.95, 0.5, e=0.45, r=5, c="#ff8a40", panel=False),
)
VIEWS = [{"name": "haunted_nursery", "level": 67, "at": [-12.7, 1.67, 14.3], "yaw": 48, "pitch": -8, "fov": 80}, {"name": "haunted_nursery_east", "level": 67, "at": [-19.0, 1.67, 9.6], "yaw": -92, "pitch": -8, "fov": 80}]
