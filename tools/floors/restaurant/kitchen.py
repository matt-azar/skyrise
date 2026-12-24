"""The kitchen, a brigade's of 1900 in copper, black iron and white tile, and the passage
where the waiters come and go.

Tops are at 0.9. The great range is an island, and the two dishes cooked on it are props of
their own that share its origin (RANGE), so their scripts count from the same place.
"""
from kit import *

rounded = b


def b(*a, r=None, **k):
    """A rounded box draws 40 times what a plain one does, so a round too small to see is left out."""
    return rounded(*a, r=r if r and r >= 0.009 else None, **k)


RANGE = (0.3, -10.3)
BLACK, POLISHED = "#17181a r0.42 m0.55", "#34363a r0.3 m0.85"
BRASS, MARBLE, OAK = "#c2994a r0.25 m0.9", "#e9e5dc r0.16", "#a57f50 r0.62"
TIN, CLAY, DUTCH = "#c3c1b8 r0.4 m0.7", "#a85c3a r0.75", "#23606a r0.2"
STONE, BONE = "#cfc9bb r0.5", "#e8dfc8 r0.45"


def script(name):
    """The script of a prop here, once it has been written."""
    return {"script": f"restaurant/kitchen/{name}"} if (R / f"game/props/restaurant/kitchen/{name}.gd").exists() else {}


# --- Pots and pans

def pot(x, y, z, r, h, lid=False, mat=COPPER, handles=True, sides=22):
    """A copper pot, tinned inside, with two brass ears."""
    out = [lathe([[0, 0], [r * 0.97, 0], [r, 0.008], [r, h], [r + 0.006, h + 0.005]], x, y, z, mat, sides=sides),
           lathe([[0, 0.006], [r * 0.95, 0.006], [r * 0.95, h - 0.002], [r + 0.004, h + 0.004]][::-1], x, y, z, TIN, sides=sides)]
    if handles:
        out += [tube(bend([i * r, h * 0.72, -0.05], [i * (r + 0.045), h * 0.76, -0.035], [i * (r + 0.045), h * 0.76, 0.035], [i * r, h * 0.72, 0.05], steps=3), 0.007, BRASS, x, y, z, sides=6) for i in (-1, 1)]
    if lid:
        out += lid_of(x, y + h + 0.004, z, r + 0.008, mat, sides)
    return out


def lid_of(x, y, z, r, mat=COPPER, sides=22):
    return [lathe([[r - 0.002, 0], [r, 0.006], [r * 0.9, 0.013], [r * 0.4, 0.022], [0, 0.024]], x, y, z, mat, sides=sides),
            tube(bend([-0.04, 0.02, 0], [-0.03, 0.045, 0], [0.03, 0.045, 0], [0.04, 0.02, 0], steps=3), 0.006, BRASS, x, y, z, sides=6)]


def saucepan(x, y, z, r, h, yaw=0, lid=False):
    a = math.radians(yaw)
    way = lambda d, up: [d * math.sin(a), up, d * math.cos(a)]
    return pot(x, y, z, r, h, lid, handles=False) + [tube([way(r, h * 0.75), way(r + 0.05, h * 0.85), way(r * 1.4 + 0.17, h * 0.85 + 0.03)], 0.008, IRON, x, y, z, sides=6)]


def hung(x, y, z, r, h=None, side=1):
    """A pan hanging from a hook at y by a hole in its handle, with its inside showing on `side`."""
    h = h or r * 0.45
    long = 0.14 + r * 0.55
    cy, turn = y - long - r, [90 * side, 0, 0]
    return [lathe([[0, 0], [r * 0.9, 0], [r, 0.012], [r * 1.0, h], [r * 0.965, h]], x, cy - h / 2, z, COPPER, sides=20, turn=turn),
            lathe([[r * 0.967, h - 0.013], [r * 0.88, 0], [0, 0]], x, cy - (h - 0.013) / 2, z + side * 0.006, TIN, sides=20, turn=turn),
            b(0.02, long, 0.006, x, cy + r - 0.01, z + side * h * 0.35, IRON), tube([[0, 0, 0], [0, 0.025, 0.012], [0, 0.04, 0], [0, 0.03, -0.012]], 0.004, IRON, x, y - 0.012, z + side * h * 0.35, sides=5)]


def mould(x, y, z, r, h, kind=0):
    """A copper mould for jellies: a fluted tower in one of three shapes."""
    shapes = ([[r, 0], [r * 0.96, h * 0.4], [r * 0.7, h * 0.44], [r * 0.68, h * 0.72], [r * 0.4, h * 0.76], [r * 0.34, h], [0, h]],
              [[r, 0], [r * 1.02, h * 0.1], [r * 0.95, h * 0.6], [r * 0.6, h * 0.95], [r * 0.2, h], [0, h * 0.94]],
              [[r, 0], [r * 0.9, h * 0.25], [r * 0.95, h * 0.3], [r * 0.7, h * 0.55], [r * 0.74, h * 0.6], [r * 0.35, h * 0.9], [0, h]])
    out = [lathe(shapes[kind % 3], x, y, z, COPPER, sides=14)]
    n = 7
    out += [sph(r * 0.34, h * 0.5, r * 0.34, x + r * 0.78 * math.cos(math.tau * i / n), y + h * 0.02, z + r * 0.78 * math.sin(math.tau * i / n), COPPER, sides=7) for i in range(n)] if kind % 2 == 0 else []
    return out


def jar(x, y, z, r=0.045, h=0.12, mat=CHINA, label=None):
    out = [lathe([[0, 0], [r * 0.9, 0], [r, 0.01], [r, h * 0.82], [r * 0.8, h * 0.92], [r * 0.86, h * 0.95], [r * 0.6, h * 1.02], [0, h * 1.05]], x, y, z, mat, sides=14), sph(r * 0.4, r * 0.4, r * 0.4, x, y + h * 1.03, z, GILT, sides=8)]
    if label:
        out.append(lathe([[r + 0.001, h * 0.3], [r + 0.001, h * 0.62]], x, y, z, label, sides=14))
    return out


def bottle(x, y, z, r=0.036, h=0.28, mat="#20341f r0.12"):
    return [lathe([[0, 0], [r, 0], [r, h * 0.58], [r * 0.4, h * 0.76], [r * 0.36, h], [0, h]], x, y, z, mat, sides=12), lathe([[r + 0.001, h * 0.16], [r + 0.001, h * 0.42]], x, y, z, CREAM, sides=12), cyl(r * 0.8, h * 0.05, x, y + h, z, "#a8825a r0.9")]


def bowl(x, y, z, r, h, mat=CHINA, sides=20):
    return [lathe([[0, 0], [r * 0.45, 0], [r * 0.5, 0.008], [r * 0.85, h * 0.5], [r, h], [r * 0.95, h], [r * 0.8, h * 0.52], [r * 0.4, 0.02], [0, 0.016]], x, y, z, mat, sides=sides)]


def heap(x, y, z, r, n, size, mats, squash=0.9, seed=0):
    """Round things in a heap."""
    out = []
    for i in range(n):
        k = i + seed
        d = r * math.sqrt((i + 0.5) / n)
        out.append(sph(size, size * squash, size, x + d * math.cos(k * 2.4), y + (1 - d / r) * size * 0.8, z + d * math.sin(k * 2.4), mats[k % len(mats)], sides=9))
    return out


def carrots(x, y, z, n, long=0.2, mat="#d9762c r0.6"):
    out = []
    for i in range(n):
        out += [lathe([[0, 0], [0.006, 0.01], [0.02, long * 0.9], [0.016, long], [0, long + 0.004]], x + (i % 4 - 1.5) * 0.045, y + 0.02 + 0.03 * (i // 4) - long / 2, z + 0.01 * (i % 2), mat, sides=8, turn=[90, (i * 37) % 23 - 11, 0]),
                b(0.012, 0.07, 0.004, x + (i % 4 - 1.5) * 0.045, y + 0.02 + 0.03 * (i // 4), z + long / 2 + 0.03, "#4f7d32 r0.8", turn=[70, (i * 37) % 23 - 11, 0])]
    return out


def leeks(x, y, z, n):
    return [q for i in range(n) for q in (cyl(0.034, 0.24, x + i * 0.042, y - 0.1, z, "#e9ecd2 r0.5", turn=[90, 4 * (i % 3) - 4, 0]), b(0.075, 0.012, 0.18, x + i * 0.042, y + 0.012, z - 0.2, "#4d7a3e r0.7", r=0.005, turn=[-6, 4 * (i % 3) - 4, 6 * (i % 2)]))]


def basket(x, y, z, r, h):
    m = "#9a7443 r0.9"
    out = [lathe([[0, 0], [r * 0.8, 0], [r, h], [r * 0.96, h], [r * 0.77, 0.012], [0, 0.012]], x, y, z, m, sides=16)]
    return out + [lathe(arc(r * (0.8 + 0.2 * k), h * k, 0.008, -90, 90, 4), x, y, z, "#7f5c34 r0.9", sides=16) for k in (0.05, 0.35, 0.65, 0.98)]


def tins(x, y, z, n, step=0.12, r=0.045, h=0.13):
    colors = [DUTCH, "#8c2f24 r0.4", "#c79a3e r0.4", "#e4d8bb r0.5"]
    return [q for i in range(n) for q in jar(x + i * step, y, z, r, h * (1 + 0.12 * (i % 3)), colors[i % 4], CREAM if i % 4 != 3 else GILT)]


def legs(w, d, h, mat, t=0.06):
    return [b(t, h, t, i * (w / 2 - t / 2 - 0.02), 0, j * (d / 2 - t / 2 - 0.02), mat, r=0.008) for i in (-1, 1) for j in (-1, 1)]


# --- The great range

def piano():
    """Black iron with brass edges, marble at both ends, and three ovens on each side."""
    W, D, T = 3.8, 1.4, 0.9
    out = [hit(5.4, T, D, 0, 0, 0), b(W, 0.05, D - 0.1, 0, 0.1, 0, BLACK), b(W - 0.2, 0.1, D - 0.3, 0, 0, 0, IRON), b(W, 0.02, D - 0.04, 0, 0.68, 0, BLACK), b(W - 0.1, 0.55, 0.04, 0, 0.14, 0, BLACK),
           b(W + 0.04, 0.05, D + 0.06, 0, T - 0.05, 0, POLISHED, r=0.012)]
    for x in (-1.75, -0.62, 0.62, 1.75):
        out.append(b(0.3, 0.6, D, x, 0.1, 0, BLACK, r=0.01))
    for j in (-1, 1):
        z = j * D / 2
        out += [b(W, 0.15, 0.03, 0, 0.7, z - j * 0.015, BLACK), b(W, 0.022, 0.012, 0, 0.69, z + j * 0.004, BRASS), b(W, 0.022, 0.012, 0, 0.13, z + j * 0.004, BRASS)]
        # The rail for cloths, all the way along.
        out += [tube([[-2.66, 0.83, 0], [2.66, 0.83, 0]], 0.014, BRASS, 0, 0, z + j * 0.1, sides=8)]
        out += [tube([[0, 0.83, 0], [0, 0.83, -j * 0.1]], 0.009, BRASS, x, 0, z + j * 0.1, sides=6) for x in (-2.6, -1.75, -0.62, 0.62, 1.75, 2.6)]
        out += [sph(0.045, 0.045, 0.045, i * 2.67, 0.808, z + j * 0.1, BRASS, sides=10) for i in (-1, 1)]
        for x, w, m in ((-2.25, 0.3, LINEN), (0.62, 0.26, LINEN), (2.2, 0.34, "#2a6166 r0.95")) if j > 0 else ((-0.62, 0.3, LINEN), (1.75, 0.28, "#2a6166 r0.95")):
            out += [b(w, 0.36, 0.01, x, 0.475, z + j * 0.118, m, r=0.004), b(w, 0.24, 0.01, x, 0.595, z + j * 0.082, m, r=0.004), b(w, 0.03, 0.045, x, 0.822, z + j * 0.1, m, r=0.013)]
        # Lilies in brass on the iron between the ovens.
        for x in (-0.62, 0.62):
            out += [b(0.02, 0.13, 0.008, x + 0.022 * i, 0.36 - 0.01 * abs(i), z + j * 0.004, BRASS, r=0.004, turn=[0, 0, -20 * i]) for i in (-1, 0, 1)] + [tube(bend([0, 0.2, 0], [0.03, 0.28, 0], [0, 0.37, 0], steps=3), 0.005, BRASS, x, 0, z + j * 0.004, sides=5)]
    for i in (-1, 1): # The marble ends, on iron legs with a shelf.
        x = i * 2.31
        out += [b(0.78, 0.045, D + 0.04, x, T - 0.045, 0, MARBLE, r=0.01), b(0.72, 0.08, D - 0.1, x, T - 0.125, 0, BLACK), b(0.7, 0.03, D - 0.12, x, 0.22, 0, OAK)]
        out += [lathe([[0, 0], [0.03, 0], [0.034, 0.03], [0.018, 0.08], [0.024, 0.4], [0.018, 0.7], [0.03, 0.78], [0, 0.78]], i * 2.62, 0, j * 0.6, BLACK, sides=10) for j in (-1, 1)]
        for k in range(3):
            out += pot(x, 0.25, -0.42 + k * 0.42, 0.14 - 0.015 * k, 0.2 + 0.03 * k, k % 2 == 0, sides=16)
    # The solid plate in the middle, in rings: hottest at its heart.
    out.append(b(1.42, 0.008, 1.2, 0, T, 0, "#26272a r0.36 m0.8", r=0.003))
    for r in (0.12, 0.24, 0.37, 0.52):
        out.append(lathe([[r - 0.008, 0], [r - 0.004, 0.003], [r + 0.004, 0.003], [r + 0.008, 0]], 0, T + 0.007, 0, "#0c0c0d r0.8", sides=30))
    for x, z in ((-1.35, 0.34), (-1.35, -0.34), (1.35, 0.34), (1.35, -0.34)): # Gas rings under iron trivets.
        out += [lathe([[0.2, 0], [0.235, 0], [0.235, 0.03], [0.225, 0.034], [0.2, 0.03]], x, T, z, IRON, sides=24), lathe([[0.05, 0], [0.085, 0], [0.085, 0.014], [0.05, 0.014]], x, T, z, BRASS, sides=18)]
        out += [b(0.15, 0.012, 0.016, x + 0.15 * math.cos(a), T + 0.022, z + 0.15 * math.sin(a), IRON, turn=[0, -math.degrees(a), 0]) for a in (math.pi / 4 + k * math.pi / 2 for k in range(4))]
    # What is keeping warm on the plate.
    out += saucepan(-0.5, T + 0.01, 0.32, 0.09, 0.1, -20, True) + saucepan(-0.22, T + 0.01, 0.42, 0.07, 0.08, 15, True) + pot(0.45, T + 0.01, -0.3, 0.17, 0.22, True) + pot(-0.38, T + 0.01, -0.32, 0.2, 0.16, True) + saucepan(0.42, T + 0.01, 0.36, 0.1, 0.11, 30)
    out += [cyl(0.19, 0.003, 0.42, T + 0.095, 0.36, "#5a2f1c r0.18")]
    return out


def rack():
    """The iron frame over the range, hung with copper."""
    out = [tube([[i * 2.2, 2.62, 0], [i * 2.2, 3.28, 0]], 0.012, BLACK, 0, 0, z, sides=6) for i in (-1, 1) for z in (-0.4, 0.4)]
    for z in (-0.4, 0, 0.4):
        out += [b(4.7, 0.045, 0.012, 0, 2.6, z, BLACK)]
    for x in (-2.2, -0.75, 0.75, 2.2):
        out += [b(0.012, 0.045, 0.9, x, 2.6, 0, BLACK)]
    for i in (-1, 1): # Curled ends, and a brass gallery.
        for z in (-0.4, 0.4):
            out += [tube(bend([i * 2.35, 2.62, 0], [i * 2.5, 2.66, 0], [i * 2.52, 2.78, 0], [i * 2.42, 2.8, 0], [i * 2.41, 2.72, 0], steps=4), 0.01, BLACK, 0, 0, z, sides=6)]
    for z in (-0.44, 0.44):
        out += [tube([[-2.36, 2.72, 0], [2.36, 2.72, 0]], 0.008, BRASS, 0, 0, z, sides=6)] + [tube([[0, 2.62, 0], [0, 2.72, 0]], 0.006, BRASS, -2.2 + k * 0.63, 0, z, sides=5) for k in range(8)]
    sizes = [0.15, 0.09, 0.12, 0.07, 0.13, 0.1, 0.16, 0.08, 0.11, 0.14, 0.075, 0.12, 0.1, 0.15]
    for row, z in enumerate((-0.4, 0.4)):
        x = -2.22
        for k, r in enumerate(sizes if row else sizes[::-1]):
            out += hung(x + r + 0.0, 2.6, z, r, side=1 if row else -1)
            x += r * 2 + 0.09
    for k in range(9): # Ladles, skimmers and whisks down the middle.
        x = -1.9 + k * 0.47
        if k % 3 == 0:
            out += [b(0.012, 0.36, 0.004, x, 2.24, 0, TIN), lathe([[0, 0], [0.03, 0.006], [0.045, 0.03], [0.042, 0.03], [0, 0.006]], x, 2.2, 0.03, TIN, sides=12)]
        elif k % 3 == 1:
            out += [b(0.012, 0.36, 0.004, x, 2.24, 0, BRASS), lathe([[0, 0], [0.06, 0.004], [0.062, 0.008], [0, 0.006]], x, 2.18, 0, BRASS, sides=14, turn=[80, 0, 0])]
        else:
            out += [cyl(0.014, 0.16, x, 2.44, 0, TIN)] + [tube(bend([0, 0.2, 0], [0.035 * math.cos(a), 0.08, 0.035 * math.sin(a)], [0, 0, 0], [-0.035 * math.cos(a), 0.08, -0.035 * math.sin(a)], [0, 0.2, 0], steps=4), 0.0015, TIN, x, 2.24, 0, sides=4) for a in (0, 1.05, 2.1)]
    # Lids, stacked on top.
    for k in range(6):
        out += lid_of(-1.5 + k * 0.6, 2.65 + 0.004 * k, 0.2 if k % 2 else -0.2, 0.13 + 0.015 * (k % 3), sides=16)
    return out


# --- Along the walls

def bench(w, d=0.66, top=MARBLE, body=WOOD_, back=True):
    """A cupboard with a marble top. Its doors are hung by a script."""
    out = [hit(w, 0.9, d, 0, 0, 0), b(w - 0.06, 0.08, d - 0.08, 0, 0, -0.02, IRON), b(w, 0.045, d + 0.03, 0, 0.855, 0.01, top, r=0.01),
           b(w - 0.02, 0.02, d - 0.04, 0, 0.08, 0, body), b(0.03, 0.78, d - 0.04, -w / 2 + 0.025, 0.08, 0, body), b(0.03, 0.78, d - 0.04, w / 2 - 0.025, 0.08, 0, body), b(w - 0.02, 0.78, 0.02, 0, 0.08, -d / 2 + 0.03, body), b(w - 0.02, 0.05, 0.03, 0, 0.8, d / 2 - 0.035, body),
           b(w - 0.06, 0.02, d - 0.1, 0, 0.42, -0.02, body)]
    if back:
        out.append(b(w, 0.12, 0.025, 0, 0.9, -d / 2 + 0.013, top, r=0.005))
    return out


def fronts(w, n, d=0.66, drawers=0):
    """The `doors` of a bench: n cupboard doors, with a row of drawers over them if asked."""
    step, out = (w - 0.06) / n, []
    for i in range(n):
        x = -w / 2 + 0.03 + step * (i + 0.5)
        if drawers:
            out.append(f"O {x:.3f} 0.705 {d / 2 - 0.02:.3f} {step - 0.02:.3f} 0.17")
        h = 0.5 if drawers else 0.69
        out.append(f"{'LR'[i % 2]} {x:.3f} {0.1 + h / 2:.3f} {d / 2 - 0.02:.3f} {step - 0.02:.3f} {h:.2f}")
    return "; ".join(out)


def sink():
    """Two deep zinc tubs in an oak frame, with a ribbed draining board on each side."""
    w, d = 3.2, 0.7
    out = [hit(w, 0.9, d, 0, 0, 0), *legs(w, d, 0.86, OAK, 0.09), b(w, 0.12, 0.03, 0, 0.75, d / 2 - 0.02, OAK), b(w, 0.42, 0.025, 0, 0.88, -d / 2 + 0.012, ZINC, r=0.006), b(w - 0.1, 0.03, d - 0.12, 0, 0.18, 0, OAK)]
    for x, dw in ((-1.1, 1.0), (1.1, 1.0)):
        out += [b(dw, 0.035, d, x, 0.865, 0, OAK, r=0.006)] + [b(dw - 0.08, 0.006, 0.014, x, 0.9, -0.24 + 0.075 * k, OAK, r=0.002) for k in range(7)]
    for x in (-0.3, 0.3): # Tubs open at the top.
        out += [b(0.58, 0.02, d - 0.04, x, 0.46, 0, ZINC), b(0.02, 0.44, d - 0.04, x - 0.29, 0.46, 0, ZINC), b(0.02, 0.44, d - 0.04, x + 0.29, 0.46, 0, ZINC), b(0.6, 0.44, 0.02, x, 0.46, d / 2 - 0.03, ZINC), b(0.6, 0.44, 0.02, x, 0.46, -d / 2 + 0.03, ZINC), b(0.62, 0.02, 0.05, x, 0.885, d / 2 - 0.035, ZINC, r=0.008)]
        out += [tube([[0, 0.46, 0], [0, 0.2, 0], [0, 0.12, -0.1], [0, 0.16, -0.3]], 0.022, "#5a5f60 r0.5 m0.6", x, 0, -0.05, sides=8)]
    out += pot(-1.25, 0.21, 0, 0.17, 0.24, sides=16) + pot(-0.8, 0.21, 0.02, 0.13, 0.16, sides=16) + [lathe([[0, 0], [0.13, 0], [0.16, 0.26], [0.15, 0.26], [0.12, 0.015], [0, 0.015]], 0.95, 0.21, 0, ZINC, sides=16)]
    out += heap(1.3, 0.21, 0.02, 0.09, 6, 0.09, ["#e7dfc4 r0.8", "#d8c9a0 r0.85"], 0.55)
    return out


def plate_rack():
    """A tall oak rack on the wall, full of plates on edge."""
    w, out = 1.9, []
    for i in (-1, 1):
        out.append(b(0.035, 1.35, 0.3, i * (w / 2 - 0.018), 1.0, 0.15, OAK, r=0.006))
    for y in (1.0, 1.45, 1.9):
        out += [b(w, 0.022, 0.03, 0, y, 0.05, OAK), b(w, 0.022, 0.03, 0, y, 0.26, OAK)]
        for k in range(17):
            out.append(cyl(0.01, 0.4, -0.86 + k * 0.1075, y + 0.02, 0.28, OAK))
        out += [lathe([[0, 0], [0.075, 0], [0.135, 0.018], [0.137, 0.022], [0.08, 0.01], [0, 0.008]], -0.81 + k * 0.1075, y + 0.15, 0.155, CHINA if (k + int(y * 10)) % 5 else "#dfe7e2 r0.2", sides=18, turn=[0, 0, 84]) for k in range(16) if (k * 7 + int(y * 10)) % 11]
    out += [b(w + 0.06, 0.05, 0.34, 0, 2.35, 0.17, OAK, r=0.015), hit(w, 1.4, 0.3, 0, 1.0, 0.15)]
    for k in range(5):
        out += jar(-0.7 + k * 0.35, 2.4, 0.16, 0.07, 0.17, [DUTCH, CHINA][k % 2])
    return out


def shelves(w, h=2.2, d=0.42, what=0):
    """Open shelves with copper on them. `what` picks how they are filled."""
    out = [hit(w, h, d, 0, 0, 0), b(0.035, h, d, -w / 2 + 0.018, 0, 0, WOOD_, r=0.006), b(0.035, h, d, w / 2 - 0.018, 0, 0, WOOD_, r=0.006), b(w - 0.04, h - 0.1, 0.012, 0, 0.05, -d / 2 + 0.006, WOOD_), b(w + 0.08, 0.05, d + 0.05, 0, h, 0.01, WOOD_, r=0.015)]
    ys = [0.1, 0.58, 1.02, 1.42, 1.8]
    for y in ys:
        out.append(b(w - 0.06, 0.025, d - 0.02, 0, y - 0.025, 0, WOOD_))
    out += [tube(bend([-w / 2 + 0.05, h, 0], [-w / 4, h + 0.1, 0], [0, h + 0.2, 0], [w / 4, h + 0.1, 0], [w / 2 - 0.05, h, 0], steps=5), 0.018, WOOD_, 0, 0.05, d / 2 - 0.02, sides=6)]
    out += [b(0.03, 0.1, 0.012, 0.028 * i, h + 0.12 - 0.012 * abs(i), d / 2, GILT, r=0.005, turn=[0, 0, -24 * i]) for i in (-1, 0, 1)]
    n = int((w - 0.2) / 0.27)
    for row, y in enumerate(ys):
        for k in range(n):
            x = (k - (n - 1) / 2) * (w - 0.24) / max(n - 1, 1) * 0.94
            if row == 0:
                out += pot(x, y, 0.0, 0.115, 0.2 + 0.03 * (k % 2), k % 2 == 0, sides=16)
            elif what == 0:
                out += mould(x, y, 0.02, 0.1 - 0.006 * row, 0.16 + 0.025 * ((k + row) % 3), k + row) if row < 4 else jar(x, y, 0, 0.07, 0.18, [CHINA, DUTCH][k % 2], CREAM)
            elif row in (1, 2):
                out += [lathe([[0, 0], [0.075, 0], [0.12, 0.016], [0.122, 0.02], [0, 0.02]], x, y + 0.021 * j, 0, CHINA if j % 6 else DUTCH, sides=16) for j in range(5 + (k * 3 + row) % 6)]
            elif row == 3:
                out += bowl(x, y, 0, 0.1, 0.09, CHINA, 16) + (bowl(x, y + 0.035, 0, 0.1, 0.09, CHINA, 16) if k % 2 else [])
            else:
                out += lathe_tureen(x, y, 0, 0.1)
    return out


def lathe_tureen(x, y, z, r):
    return [lathe([[0, 0], [r * 0.55, 0], [r * 0.5, 0.02], [r * 0.95, 0.06], [r, 0.1], [r * 0.9, 0.125], [r * 0.5, 0.16], [0, 0.17]], x, y, z, CHINA, sides=18), lathe([[r * 1.001, 0.092], [r * 1.02, 0.1], [r * 0.96, 0.112]], x, y, z, DUTCH, sides=18), sph(0.03, 0.03, 0.03, x, y + 0.165, z, GILT, sides=8)]


def ice_box():
    """An oak ice chest with nickel hinges. Its doors are hung by a script."""
    w, h, d = 1.4, 1.6, 0.62
    out = [hit(w, h, d, 0, 0, 0), b(w, 0.09, d, 0, 0, 0, OAK, r=0.01), b(w + 0.06, 0.05, d + 0.05, 0, h - 0.05, 0.01, OAK, r=0.015), b(0.05, h - 0.1, d - 0.03, -w / 2 + 0.025, 0.07, -0.01, OAK), b(0.05, h - 0.1, d - 0.03, w / 2 - 0.025, 0.07, -0.01, OAK), b(w - 0.05, h - 0.1, 0.03, 0, 0.07, -d / 2 + 0.03, ZINC), b(0.05, h - 0.1, d - 0.05, 0, 0.07, -0.02, OAK)]
    for y in (0.09, 0.55, 1.0):
        out.append(b(w - 0.08, 0.02, d - 0.08, 0, y, -0.01, ZINC))
    out += [b(0.26, 0.2, 0.26, -0.36, 1.02, 0, "#dff0f2 r0.05 a0.6", r=0.02), *heap(0.34, 1.02, 0.02, 0.12, 8, 0.07, ["#e9d9b8 r0.5"], 0.8), *[lathe([[0, 0], [0.05, 0], [0.055, 0.16], [0.03, 0.2], [0.034, 0.23], [0, 0.23]], 0.16 + 0.13 * k, 0.57, 0.02, CHINA, sides=14) for k in range(4)],
            b(0.3, 0.08, 0.16, -0.36, 0.57, 0.02, "#f1d878 r0.4", r=0.015), *heap(-0.36, 0.11, 0.0, 0.18, 8, 0.12, ["#5a8a3c r0.8", "#7ea34e r0.8", "#d8dcc0 r0.7"]), *leeks(0.18, 0.13, 0.06, 5)]
    out += tins(-0.5, h, -0.05, 5, 0.16, 0.055, 0.16) + basket(0.42, h, 0, 0.17, 0.16) + heap(0.42, h + 0.1, 0, 0.12, 9, 0.075, ["#efe6d2 r0.6", "#d9c4a0 r0.6"])
    return out


def larder_heap():
    """Sacks, crates and strings of onions by the wall."""
    out = [hit(1.7, 0.6, 0.55, 0, 0, 0)]
    for x, r, m in ((-0.6, 0.24, "#cbb894 r0.95"), (-0.12, 0.21, "#d6c7a6 r0.95")):
        out += [lathe([[0, 0], [r * 0.85, 0], [r, 0.08], [r * 0.98, 0.3], [r * 0.8, 0.44], [r * 0.95, 0.52], [r * 1.0, 0.55], [r * 0.85, 0.54], [r * 0.7, 0.45]], x, 0, 0, m, sides=16)]
    out += heap(-0.6, 0.42, 0, 0.15, 14, 0.07, ["#c9a56a r0.8", "#b8925a r0.8"]) + [sph(0.34, 0.12, 0.34, -0.12, 0.4, 0, "#f3eee2 r0.95", sides=14)]
    for z in (-0.13, 0.13): # A crate of apples on another.
        out += [b(0.62, 0.06, 0.012, 0.48, y, z * 2, OAK) for y in (0.02, 0.1, 0.18, 0.28, 0.36)]
    out += [b(0.012, 0.44, 0.5, 0.48 + i * 0.31, 0, 0, OAK) for i in (-1, 1)] + [b(0.6, 0.02, 0.5, 0.48, y, 0, OAK) for y in (0.02, 0.26)]
    out += heap(0.48, 0.28, 0, 0.22, 16, 0.085, ["#a83226 r0.4", "#c9a23c r0.45", "#8f9a3c r0.45"])
    for i, x in enumerate((-0.45, 0.0, 0.45)): # Onions and garlic on strings.
        out += [tube([[0, 0.98, 0], [0, 1.95, 0]], 0.004, "#b79a66 r0.9", x, 0, -0.24, sides=5)] + [sph(*(0.075 if i != 1 else 0.052,) * 3, x + 0.035 * math.cos(k * 2.2), 1.0 + k * 0.07, -0.215 + 0.03 * math.sin(k * 2.2), ["#a8512c r0.45", "#eee4d4 r0.6", "#7a2f3c r0.45"][i], sides=9) for k in range(11)]
    out += [b(1.3, 0.035, 0.03, 0, 1.94, -0.25, OAK, r=0.008)]
    return out


def chopping_bench():
    w = 2.5
    out = bench(w, top="#c69b66 r0.55")
    out += basket(-0.95, 0.9, -0.02, 0.2, 0.13) + carrots(-0.95, 0.96, 0.0, 7) + basket(-0.5, 0.9, -0.17, 0.13, 0.1) + heap(-0.5, 0.94, -0.17, 0.09, 8, 0.055, ["#efe6cf r0.5", "#b9783c r0.5"])
    return out


def mortar_block():
    """A marble mortar the size of a font, on a length of tree."""
    bark = "#5c4129 r0.95"
    return [hit(0.5, 0.86, 0.5, 0, 0, 0), lathe([[0, 0], [0.27, 0], [0.25, 0.05], [0.235, 0.3], [0.25, 0.54], [0, 0.54]], 0, 0, 0, bark, sides=11), lathe([[0, 0], [0.24, 0], [0, 0.004]], 0, 0.54, 0, "#b98f5c r0.8", sides=11),
            lathe([[0, 0], [0.14, 0], [0.15, 0.03], [0.12, 0.06], [0.2, 0.17], [0.235, 0.32], [0.24, 0.33], [0.2, 0.335], [0.185, 0.31], [0.14, 0.17], [0.06, 0.12], [0, 0.115]], 0, 0.545, 0, MARBLE, sides=26),
            *[b(0.1, 0.05, 0.07, 0.235 * math.cos(a), 0.8, 0.235 * math.sin(a), MARBLE, r=0.02, turn=[0, -math.degrees(a), 0]) for a in (0.8, 2.37, 3.94, 5.5)]]


def spice_wall():
    """Two rails for spice jars, which a script fills."""
    out = [b(1.5, 0.03, 0.14, 0, y, 0.08, WOOD_, r=0.006) for y in (1.3, 1.62)] + [b(1.5, 0.72, 0.015, 0, 1.27, 0.0, WOOD_)]
    out += [tube(bend([-0.75, 1.99, 0], [-0.4, 2.07, 0], [0, 2.13, 0], [0.4, 2.07, 0], [0.75, 1.99, 0], steps=5), 0.016, WOOD_, 0, 0, 0.01, sides=6)] + [b(0.025, 0.09, 0.012, 0.026 * i, 2.06 - 0.01 * abs(i), 0.02, GILT, r=0.005, turn=[0, 0, -24 * i]) for i in (-1, 0, 1)]
    return out + [tube([[-0.74, y, 0], [0.74, y, 0]], 0.004, BRASS, 0, 0, 0.148, sides=5) for y in (1.37, 1.69)] + [b(0.012, 0.7, 0.14, i * 0.745, 1.27, 0.07, WOOD_) for i in (-1, 1)]


def sauce_bench():
    out = bench(2.4)
    out += [b(2.3, 0.03, 0.17, 0, y, -0.24, WOOD_, r=0.006) for y in (1.3, 1.6)] + [b(0.02, 0.66, 0.17, i * 1.15, 1.02, -0.24, WOOD_, r=0.005) for i in (-1, 1)] + [b(2.36, 0.03, 0.19, 0, 1.9, -0.23, WOOD_, r=0.008)]
    out += [tube([[-1.14, y, 0], [1.14, y, 0]], 0.004, BRASS, 0, 0, -0.158, sides=5) for y in (1.36, 1.66)]
    return out


def table_center():
    """The long table in the middle of things: oak legs, a marble top and a shelf of bowls."""
    w, d = 2.6, 0.95
    out = [hit(w, 0.9, d, 0, 0, 0), *legs(w, d, 0.86, WOOD_, 0.09), b(w, 0.05, d, 0, 0.85, 0, MARBLE, r=0.012), b(w - 0.1, 0.1, d - 0.12, 0, 0.75, 0, WOOD_), b(w - 0.14, 0.03, d - 0.16, 0, 0.24, 0, WOOD_)]
    for k in range(5):
        out += bowl(-0.95 + k * 0.48, 0.27, 0.1 * (-1) ** k, 0.19 - 0.012 * k, 0.15, [CHINA, COPPER, "#c8a26a r0.6"][k % 3], 18)
    out += bowl(-0.95, 0.9, -0.2, 0.17, 0.11, "#c8a26a r0.6") + heap(-0.95, 0.95, -0.2, 0.11, 13, 0.06, ["#e8cda4 r0.5", "#d8b088 r0.5", "#f1e2c8 r0.5"], 1.1)
    out += basket(-0.5, 0.9, -0.24, 0.15, 0.1) + heap(-0.5, 0.95, -0.24, 0.1, 9, 0.07, ["#c23a24 r0.25", "#d1492c r0.25"], 0.85)
    out += leeks(0.52, 0.915, 0.1, 6) + bottle(1.02, 0.9, -0.3) + bottle(1.12, 0.9, -0.22, mat="#b7a24a r0.1") + bottle(1.14, 0.9, -0.35, 0.03, 0.24, "#3a1420 r0.12")
    out += [lathe([[0, 0], [0.09, 0], [0.1, 0.02], [0.03, 0.05], [0.03, 0.14], [0.16, 0.16], [0.165, 0.18], [0, 0.17]], 0.1, 0.9, -0.28, CHINA, sides=20), b(0.12, 0.07, 0.09, 0.1, 1.07, -0.28, "#f1d878 r0.4", r=0.01), b(0.02, 0.055, 0.09, 0.19, 1.071, -0.27, "#f1d878 r0.4", r=0.006, turn=[0, 12, 0])]
    return out


def desk():
    """Where the chef writes: a high desk with a sloping lid, a spike of bills and a lamp."""
    w = 1.0
    out = [hit(w, 1.05, 0.5, 0, 0, 0), *legs(w, 0.5, 0.95, WOOD_, 0.05), b(w, 0.14, 0.5, 0, 0.88, 0, WOOD_, r=0.01), b(w - 0.04, 0.02, 0.44, 0, 1.03, 0.03, WOOD_, turn=[9, 0, 0]), b(w, 0.03, 0.12, 0, 1.065, -0.19, WOOD_, r=0.006), b(w - 0.1, 0.02, 0.4, 0, 0.3, 0, WOOD_)]
    out += [cyl(0.09, 0.012, 0.36, 1.095, -0.2, IRON), cyl(0.006, 0.17, 0.36, 1.1, -0.2, TIN)] + [b(0.07, 0.002, 0.1, 0.36, 1.125 + 0.012 * k, -0.2, CREAM, turn=[4 * (-1) ** k, k * 31, 3]) for k in range(5)]
    out += [lathe([[0, 0], [0.028, 0], [0.03, 0.03], [0.012, 0.045], [0.014, 0.05], [0, 0.05]], 0.24, 1.095, -0.2, "#1c2b40 r0.1", sides=12), tube([[0, 0.04, 0], [0.03, 0.2, 0.02]], 0.0035, "#e8e2d0 r0.6", 0.24, 1.09, -0.2, sides=5)]
    for k, m in enumerate((PEACOCK, "#6a2c24 r0.7", "#b79a5a r0.7", "#26342a r0.7", PLUM)):
        out.append(b(0.24, 0.045, 0.32, -0.25 + 0.012 * (k % 3), 0.32 + 0.046 * k, 0, m, r=0.004, turn=[0, 5 * (k % 3) - 4, 0]))
    return out


def staff_table():
    out = [hit(1.5, 0.76, 0.75, 0, 0, 0), *legs(1.5, 0.75, 0.72, OAK, 0.07), b(1.5, 0.04, 0.75, 0, 0.72, 0, OAK, r=0.01), b(1.34, 0.08, 0.6, 0, 0.64, 0, OAK)]
    for x in (-0.45, 0.45):
        out += [lathe([[0, 0], [0.075, 0], [0.125, 0.018], [0.127, 0.022], [0.08, 0.01], [0, 0.008]], x, 0.76, 0.16, CHINA, sides=20), *bowl(x, 0.77, 0.16, 0.075, 0.05, CHINA, 16), cyl(0.125, 0.002, x, 0.805, 0.16, "#b8782c r0.15"), b(0.012, 0.003, 0.18, x + 0.17, 0.761, 0.16, SILVER)]
    out += [b(0.1, 0.07, 0.34, 0, 0.765, -0.12, "#b9783a r0.8", r=0.034, turn=[0, 62, 0]), *bottle(0.3, 0.76, -0.22, 0.04, 0.3, "#1f3324 r0.12"), *[lathe([[0, 0], [0.026, 0], [0.03, 0.09], [0.027, 0.09], [0.023, 0.006], [0, 0.006]], 0.12 + 0.62 * i, 0.76, 0.02, GLASS, sides=12) for i in (-1, 0.4)]]
    return out


def stool():
    return prop([lathe([[0, 0], [0.16, 0], [0.175, 0.012], [0.17, 0.04], [0, 0.034]], 0, 0.58, 0, WOOD_, sides=18), *[tube([[0.17 * math.cos(a), 0, 0.17 * math.sin(a)], [0.1 * math.cos(a), 0.59, 0.1 * math.sin(a)]], 0.015, WOOD_, sides=6) for a in (0.8, 2.37, 3.94, 5.5)], lathe(arc(0.138, 0.25, 0.008, -90, 90, 4), 0, 0, 0, BRASS, sides=18), hit(0.3, 0.6, 0.3, 0, 0, 0)], merge=True, seats=[{"at": [0, 0.62, 0], "size": [0.36, 0.8, 0.36]}])


def globe():
    """An opal globe on a brass stem, as gaslight looks once it has been to school."""
    out = [tube([[0, 2.62, 0], [0, 3.29, 0]], 0.009, BRASS, sides=6), lathe([[0.02, 0.03], [0.07, 0.0], [0.075, 0.0], [0, 0.05]][::-1], 0, 3.24, 0, BRASS, sides=14), lathe([[0, 0], [0.05, 0.004], [0.115, 0.05], [0.14, 0.12], [0.115, 0.2], [0.055, 0.235], [0, 0.236]], 0, 2.36, 0, OPAL, sides=18), lathe([[0.062, 0], [0.066, 0.02], [0.03, 0.05], [0.012, 0.07]], 0, 2.58, 0, BRASS, sides=14)]
    return out + [tube(bend([0.01, 2.66, 0], [0.09 * i, 2.72, 0], [0.13 * i, 2.64, 0], [0.09 * i, 2.58, 0], steps=4), 0.005, BRASS, sides=5) for i in (-1, 1)]


def band(w):
    """A stripe of peacock tiles with a gilt line, for the foot of the white ones."""
    out = [b(w, 0.95, 0.012, 0, 0.12, 0, "#dfe6dc r0.2"), b(w, 0.12, 0.036, 0, 0, 0.002, DUTCH), b(w, 0.09, 0.018, 0, 1.07, 0.002, DUTCH), b(w, 0.018, 0.026, 0, 1.16, 0.002, CREAM, r=0.006), b(w, 0.014, 0.02, 0, 1.056, 0.002, "#c9a45a r0.3")]
    n = max(1, round(w / 0.25))
    for i in range(n): # A bud on every tile.
        x = -w / 2 + w * (i + 0.5) / n
        out += [b(0.012, 0.05, 0.006, x + 0.014 * k, 1.087 - 0.006 * abs(k), 0.012, "#d9c78e r0.3", turn=[0, 0, -26 * k]) for k in (-1, 0, 1)]
    return prop(out, merge=True)


# --- The passage

def silver_bench():
    w = 1.8
    out = bench(w, 0.56, "#4d6b52 r0.95")
    out += [b(w, 0.02, 0.56, 0, 0.89, 0, WOOD_, r=0.004)]
    out += [lathe([[0, 0], [0.04, 0], [0.042, 0.05], [0.036, 0.055], [0, 0.056]], -0.72, 0.91, -0.12, "#7d2c26 r0.3", sides=14), lathe([[0, 0], [0.03, 0], [0.032, 0.1], [0.012, 0.13], [0, 0.13]], -0.6, 0.91, -0.18, "#3b5f7a r0.1", sides=12)]
    for k in range(7): # Forks and spoons, done already.
        out += [b(0.01, 0.004, 0.13, 0.52 + 0.032 * k, 0.912, 0.0, SILVER), sph(0.022, 0.008, 0.04, 0.52 + 0.032 * k, 0.909, -0.08, SILVER, sides=8)]
    out += [lathe([[0, 0], [0.05, 0], [0.03, 0.02], [0.014, 0.05], [0.018, 0.14], [0.012, 0.2], [0.03, 0.22], [0, 0.23]], 0.6 + 0.16 * i, 0.91, -0.19, SILVER, sides=14) for i in range(2)]
    # A shelf above, with coffee pots and a cloche or two.
    out += [b(w, 0.03, 0.24, 0, 1.55, -0.15, WOOD_, r=0.008)] + [tube(bend([i * 0.7, 1.35, -0.26], [i * 0.7, 1.42, -0.2], [i * 0.7, 1.55, -0.08], steps=4), 0.012, BRASS, sides=6) for i in (-1, 1)]
    for x in (-0.62, 0.1):
        out += [lathe([[0, 0], [0.05, 0], [0.045, 0.015], [0.07, 0.06], [0.05, 0.13], [0.035, 0.18], [0.04, 0.19], [0.015, 0.22], [0, 0.24]], x, 1.58, -0.15, SILVER, sides=18), tube(bend([0.06, 0.05, 0], [0.11, 0.1, 0], [0.12, 0.17, 0], steps=4), 0.009, SILVER, x, 1.58, -0.15, sides=6), tube(bend([-0.045, 0.16, 0], [-0.1, 0.15, 0], [-0.1, 0.07, 0], [-0.06, 0.05, 0], steps=4), 0.006, WOOD_, x, 1.58, -0.15, sides=6)]
    for x in (-0.28, 0.5):
        out += [lathe([[0.13, 0], [0.135, 0.01], [0.12, 0.07], [0.07, 0.12], [0, 0.135]], x, 1.58, -0.14, SILVER, sides=22), sph(0.03, 0.03, 0.03, x, 1.712, -0.14, SILVER, sides=8)]
    return out


def coat_rail():
    """A walnut board of brass hooks over a shelf. A script hangs the aprons and the gloves."""
    w = 1.25
    out = [b(w, 0.2, 0.025, 0, 1.68, 0.0, WOOD_, r=0.01), b(w, 0.03, 0.2, 0, 1.9, 0.08, WOOD_, r=0.008), b(w, 0.03, 0.26, 0, 0.42, 0.12, WOOD_, r=0.008), hit(w, 0.45, 0.26, 0, 0, 0.12)]
    out += [b(0.03, 0.42, 0.24, i * (w / 2 - 0.05), 0, 0.12, WOOD_) for i in (-1, 1)]
    out += [tube(bend([0, 1.76, 0.01], [0, 1.72, 0.07], [0, 1.78, 0.09], steps=4), 0.006, BRASS, -0.48 + 0.24 * k, 0, 0, sides=6) for k in range(5)]
    for k, x in enumerate((-0.4, -0.12, 0.2, 0.45)): # Shoes, very clean.
        out += [q for i in (-1, 1) for q in (b(0.075, 0.05, 0.22, x + i * 0.045, 0.02 + 0.0, 0.12, "#121112 r0.15", r=0.022), b(0.07, 0.06, 0.1, x + i * 0.045, 0.04, 0.06, "#121112 r0.15", r=0.025))]
    out += [lathe([[0.1, 0], [0.105, 0.005], [0.08, 0.02], [0.08, 0.1], [0, 0.105]], x, 1.93, 0.08, "#17161a r0.7", sides=16) for x in (-0.4, 0.42)]
    return out


def warmer():
    """A copper cabinet over a spirit lamp, for plates. A script hangs its doors."""
    w, h, d = 1.0, 1.0, 0.5
    out = [hit(w, h + 0.05, d, 0, 0, 0), *[lathe([[0, 0], [0.025, 0], [0.015, 0.05], [0.02, 0.12], [0.03, 0.14], [0, 0.14]], i * 0.42, 0, j * 0.18, BRASS, sides=10) for i in (-1, 1) for j in (-1, 1)],
           b(w, 0.03, d, 0, 0.14, 0, COPPER), b(w + 0.04, 0.03, d + 0.03, 0, h, 0, COPPER, r=0.012), b(0.02, h - 0.17, d, -w / 2 + 0.01, 0.17, 0, COPPER), b(0.02, h - 0.17, d, w / 2 - 0.01, 0.17, 0, COPPER), b(w, h - 0.17, 0.02, 0, 0.17, -d / 2 + 0.01, COPPER), b(w - 0.04, 0.012, d - 0.04, 0, 0.58, 0, TIN)]
    out += [lathe([[0, 0], [0.075, 0], [0.135, 0.018], [0.137, 0.022], [0, 0.02]], x, y + 0.02 * k, 0, CHINA if k % 5 else DUTCH, sides=18) for x in (-0.25, 0.25) for y, n in ((0.18, 13), (0.6, 11)) for k in range(n)]
    out += [tube([[-w / 2, h + 0.1, 0], [w / 2, h + 0.1, 0]], 0.008, BRASS, 0, 0, z, sides=6) for z in (-0.22, 0.22)] + [tube([[0, h, 0], [0, h + 0.1, 0]], 0.006, BRASS, x, 0, z, sides=5) for x in (-0.48, 0, 0.48) for z in (-0.22, 0.22)]
    return out


def bell_board():
    """Bells on springs under the names of the rooms. A script hangs the bells."""
    w = 2.0
    return [b(w, 0.34, 0.03, 0, 2.05, 0, WOOD_, r=0.01), tube(bend([-w / 2, 2.4, 0], [-0.5, 2.47, 0], [0, 2.52, 0], [0.5, 2.47, 0], [w / 2, 2.4, 0], steps=5), 0.016, WOOD_, 0, 0, 0.005, sides=6), *[b(0.025, 0.08, 0.012, 0.026 * i, 2.46 - 0.01 * abs(i), 0.015, GILT, r=0.005, turn=[0, 0, -24 * i]) for i in (-1, 0, 1)]]


def waiters_mirror():
    return prop([b(0.54, 0.98, 0.012, 0, 1.12, 0.01, MIRROR), *[{**q, "at": [q["at"][0], rn(q["at"][1] + 1.1), rn(q["at"][2] + 0.01)]} for q in frame(0.5, 1.0, GILT, 0.03, 0.022)], b(0.62, 0.05, 0.05, 0, 1.08, 0.015, GILT, r=0.015)], merge=True, **script("mirror"))


def pass_counter():
    """Oak and copper with a brass top, and a gantry for the lamps and the ticket rail."""
    w, d = 3.2, 0.8
    out = [hit(w, 0.95, d, 0, 0, 0), b(w - 0.1, 0.1, d - 0.12, 0, 0, 0, IRON), b(w, 0.8, d - 0.04, 0, 0.1, 0, WOOD_, r=0.01), b(w + 0.08, 0.045, d + 0.06, 0, 0.905, 0, BRASS, r=0.014)]
    for j in (-1, 1):
        for x in (-1.2, -0.4, 0.4, 1.2):
            out += [b(0.68, 0.6, 0.02, x, 0.2, j * (d / 2 - 0.015), COPPER, r=0.005), tube(bend([-0.26, 0.28, 0], [-0.28, 0.5, 0], [-0.14, 0.7, 0], [0, 0.6, 0], [0.14, 0.7, 0], [0.28, 0.5, 0], [0.26, 0.28, 0], steps=4), 0.009, BRASS, x, 0, j * (d / 2), sides=5)]
    for i in (-1, 1):
        out += [lathe([[0, 0], [0.05, 0], [0.03, 0.03], [0.018, 0.08], [0.016, 0.6], [0.022, 0.62], [0.016, 0.64], [0.016, 1.12], [0, 1.12]], i * 1.5, 0.95, -0.2, BRASS, sides=12), hit(0.05, 1.2, 0.05, i * 1.5, 0.95, -0.2)]
    out += [b(3.12, 0.035, 0.34, 0, 2.03, -0.1, WOOD_, r=0.01), tube([[-1.5, 1.98, 0], [1.5, 1.98, 0]], 0.014, BRASS, 0, 0, 0.0, sides=8), b(3.0, 0.07, 0.02, 0, 1.93, -0.27, SILVER, r=0.006)]
    for k in range(9): # Plates and sauce boats up on the gantry, out of the way.
        x = -1.3 + k * 0.33
        out += [lathe([[0, 0], [0.075, 0], [0.13, 0.016], [0.132, 0.02], [0, 0.02]], x, 2.067 + 0.02 * j, -0.1, CHINA if j % 4 else DUTCH, sides=16) for j in range(3 + k % 3)] if k % 2 == 0 else lathe_tureen(x, 2.067, -0.1, 0.1)
    return out


# --- What fills the corners

CABBAGE, SLAT = ["#6f9a52 r0.8", "#86ab62 r0.8", "#7a4a6a r0.75"], "#b08a58 r0.85"


def slats(w, h, d, x, y, z):
    """An open crate."""
    out = [b(w, 0.015, d, x, y, z, SLAT)] + [b(0.03, h, 0.03, x + i * (w / 2 - 0.02), y, z + j * (d / 2 - 0.02), SLAT) for i in (-1, 1) for j in (-1, 1)]
    for k in range(3):
        at = y + 0.01 + k * h / 3
        out += [b(w, h / 3 - 0.02, 0.012, x, at, z + j * d / 2, SLAT) for j in (-1, 1)] + [b(0.012, h / 3 - 0.02, d, x + i * w / 2, at, z, SLAT) for i in (-1, 1)]
    return out


def crate_stack():
    """What came up from the market this morning."""
    out = slats(0.62, 0.3, 0.42, -0.34, 0, 0) + slats(0.62, 0.3, 0.42, -0.32, 0.31, 0.01) + slats(0.62, 0.3, 0.42, 0.36, 0, 0.02) + [hit(1.35, 0.62, 0.45, 0, 0, 0)]
    out += [b(0.58, 0.2, 0.38, -0.34, 0.05, 0, "#5d6b3a r0.95")] # A lining of straw and leaves hides how little is in the lowest.
    out += heap(-0.32, 0.48, 0.01, 0.17, 8, 0.17, CABBAGE, 0.85) + heap(0.36, 0.14, 0.02, 0.19, 15, 0.1, ["#c9a35c r0.85", "#b8904c r0.85"], 0.8)
    return out + leeks(0.22, 0.285, 0.06, 7)


def low_shelf():
    """Low open shelves for the big coppers. A blackboard hangs over them."""
    w, h, d = 1.7, 0.98, 0.42
    out = [hit(w, h, d, 0, 0, 0), *[b(0.04, h, d, i * (w / 2 - 0.02), 0, 0, WOOD_, r=0.006) for i in (-1, 1)], b(w + 0.06, 0.04, d + 0.03, 0, h - 0.04, 0, WOOD_, r=0.012), b(w - 0.06, h - 0.1, 0.012, 0, 0.05, -d / 2 + 0.008, WOOD_)]
    out += [b(w - 0.06, 0.03, d - 0.02, 0, y, 0, WOOD_) for y in (0.08, 0.53)]
    for k in range(4):
        out += pot(-0.6 + k * 0.4, 0.11, 0, 0.155 - 0.008 * (k % 3), 0.27 - 0.03 * (k % 2), k != 2, sides=18)
    for k in range(5):
        out += saucepan(-0.64 + k * 0.32, 0.56, 0.01, 0.12 - 0.006 * k, 0.13, 90, k % 2 == 0) if k < 3 else mould(-0.64 + k * 0.32, 0.56, 0, 0.12, 0.22, k)
    out += bowl(-0.5, h, 0, 0.18, 0.13, COPPER) + bowl(-0.5, h + 0.045, 0, 0.18, 0.13, COPPER) + mould(0.08, h, 0, 0.1, 0.17, 1) + mould(0.34, h, 0, 0.085, 0.13, 2)
    return out + [lid for k in range(4) for lid in lid_of(0.65, h + 0.014 * k, 0, 0.15 - 0.012 * k, sides=18)[:2 if k == 3 else 1]]


def bins():
    """Oak barrels of flour and salt, with a scoop, and a basket of loaves."""
    out = [hit(1.6, 0.68, 0.5, 0, 0, 0)]
    for x, r, h, m in ((-0.52, 0.25, 0.68, "#f3eee2 r0.95"), (0.02, 0.22, 0.58, "#e3ded6 r0.7")):
        out += [lathe([[0, 0], [r * 0.82, 0], [r, h * 0.5], [r * 0.84, h], [r * 0.78, h], [r * 0.78, h - 0.05], [0, h - 0.03]], x, 0, 0, "#8a6238 r0.8", sides=18), cyl(r * 1.54, 0.012, x, h - 0.05, 0, m)]
        out += [lathe([[r * q, 0], [r * q + 0.006, 0.004], [r * q + 0.006, 0.03], [r * q, 0.034]], x, h * y - 0.017, 0, IRON, sides=18) for y, q in ((0.12, 0.88), (0.3, 0.955), (0.7, 0.955), (0.88, 0.89))]
        out += [sph(r * 1.1, 0.09, r * 1.1, x, h - 0.075, 0, m, sides=14)]
    out += [cyl(0.02, 0.16, 0.06, 0.62, 0.03, OAK, turn=[52, 25, 0]), lathe([[0, 0], [0.04, 0.005], [0.045, 0.1], [0.04, 0.1], [0, 0.01]], 0.03, 0.55, -0.04, TIN, sides=12, turn=[52, 25, 0])]
    out += basket(0.52, 0, 0, 0.22, 0.42) + [q for k in range(5) for q in (b(0.075, 0.62 + 0.05 * (k % 3), 0.075, 0.44 + 0.045 * k, 0.05, -0.05 + 0.05 * (k % 3), "#bd8142 r0.8", r=0.036, turn=[5 * (k % 3) - 5, k * 20, 7 - 4 * k]),)]
    return out


def butcher():
    """A block of end grain, worn hollow, with a cleaver left standing in it."""
    w, d = 1.9, 0.85
    out = [hit(w, 0.9, d, 0, 0, 0), b(w, 0.2, d, 0, 0.7, 0, "#c0935c r0.7", r=0.02), *[b(0.012, 0.202, d + 0.004, -w / 2 + 0.19 * k, 0.699, 0, "#8f6638 r0.8") for k in range(1, 10)], *legs(w - 0.06, d - 0.04, 0.7, OAK, 0.13), b(w - 0.16, 0.03, d - 0.14, 0, 0.2, 0, OAK)]
    out += [b(w + 0.01, 0.025, d + 0.01, 0, y, 0, IRON, r=0.003) for y in (0.73, 0.845)]
    out += [b(0.26, 0.15, 0.007, 0.5, 0.88, 0.12, STEEL, turn=[0, 24, 9]), cyl(0.032, 0.17, 0.7, 0.925, 0.03, "#2b1a10 r0.5", turn=[0, 24, -81])]
    # A ham with the first slices off, bread, and a pumpkin that is too big for anything.
    out += [b(0.52, 0.025, 0.3, -0.42, 0.9, 0.12, "#a5794b r0.75", r=0.01), lathe([[0, 0], [0.085, 0], [0.105, 0.05], [0.1, 0.14], [0.06, 0.25], [0.032, 0.33], [0.026, 0.4], [0, 0.4]], -0.42, 0.82, 0.12, "#9a5a34 r0.5", sides=18, turn=[0, 0, -96]), cyl(0.165, 0.004, -0.621, 1.039, 0.12, "#c96a62 r0.4", turn=[0, 0, 84]), sph(0.045, 0.045, 0.045, -0.215, 0.976, 0.12, BONE, sides=8), *[cyl(0.13, 0.004, -0.6 + 0.02 * k, 0.926 + 0.004 * k, 0.24, "#c96a62 r0.4") for k in range(3)]]
    out += [sph(0.14, 0.24, 0.2, 0.06 + 0.06 * math.cos(k * math.tau / 8), 0.9, -0.17 + 0.06 * math.sin(k * math.tau / 8), "#d0762c r0.6", sides=10) for k in range(8)] + [cyl(0.03, 0.07, 0.06, 1.12, -0.17, "#6d7a3e r0.8", turn=[12, 0, 8])]
    out += basket(-0.6, 0.23, 0, 0.24, 0.2) + heap(-0.6, 0.33, 0, 0.17, 12, 0.1, ["#7a2f3c r0.4", "#a8512c r0.45"]) + pot(0.02, 0.23, 0, 0.19, 0.26, True) + basket(0.6, 0.23, 0, 0.24, 0.2) + heap(0.6, 0.32, 0, 0.15, 6, 0.16, CABBAGE, 0.85)
    return out


def settle():
    """A bench with a back, where the brigade waits to be shouted at."""
    w = 1.6
    out = [hit(w, 0.46, 0.42, 0, 0, 0), hit(w, 0.95, 0.05, 0, 0, -0.2), b(w, 0.04, 0.42, 0, 0.42, 0, WOOD_, r=0.012), b(w - 0.1, 0.07, 0.03, 0, 0.35, 0.16, WOOD_), b(w, 0.08, 0.035, 0, 0.87, -0.2, WOOD_, r=0.014)]
    out += [b(0.05, 0.9 if j < 0 else 0.42, 0.05, i * (w / 2 - 0.04), 0, j * 0.18 - (0.01 if j < 0 else 0), WOOD_, r=0.01) for i in (-1, 1) for j in (-1, 1)]
    out += [tube(bend([x - 0.1, 0.46, -0.2], [x - 0.02, 0.6, -0.2], [x - 0.1, 0.74, -0.2], [x, 0.88, -0.2]), 0.011, WOOD_, sides=6) for x in (-0.54, -0.18, 0.18, 0.54)] + [tube(bend([x + 0.1, 0.46, -0.2], [x + 0.02, 0.6, -0.2], [x + 0.1, 0.74, -0.2], [x, 0.88, -0.2]), 0.011, WOOD_, sides=6) for x in (-0.54, -0.18, 0.18, 0.54)]
    out += [b(0.34, 0.03, 0.26, 0.6, 0.46, 0.02, LINEN, r=0.012), b(0.33, 0.025, 0.25, 0.605, 0.488, 0.02, "#2a6166 r0.95", r=0.01)]
    return prop(out, merge=True, lods=True, seats=[{"at": [x, 0.46, 0.03], "size": [0.5, 0.9, 0.42]} for x in (-0.5, 0.05)])


def milk_cans():
    out = [hit(0.72, 0.6, 0.36, 0, 0, 0)]
    for x, k in ((-0.19, 1.0), (0.18, 0.86)):
        out += [lathe([[0, 0], [0.15 * k, 0], [0.155 * k, 0.02], [0.15 * k, 0.36 * k], [0.09 * k, 0.47 * k], [0.09 * k, 0.55 * k], [0.12 * k, 0.56 * k], [0.12 * k, 0.6 * k], [0.03, 0.62 * k], [0, 0.62 * k]], x, 0, 0, ZINC, sides=22), lathe([[0.152 * k, 0], [0.158 * k, 0.005], [0.158 * k, 0.03], [0.152 * k, 0.035]], x, 0.1, 0, BRASS, sides=22)]
        out += [tube(bend([i * 0.1 * k, 0.5 * k, 0], [i * 0.17 * k, 0.5 * k, 0], [i * 0.165 * k, 0.38 * k, 0], [i * 0.145 * k, 0.37 * k, 0], steps=3), 0.009, ZINC, x, 0, 0, sides=6) for i in (-1, 1)]
    return out


def lid_rail():
    """Copper lids on a brass rail, in order of size. The origin is on the wall, at the rail."""
    out = [tube([[-0.56, 0, 0.05], [0.56, 0, 0.05]], 0.009, BRASS, sides=6)] + [b(0.02, 0.05, 0.055, i * 0.5, -0.025, 0.025, BRASS, r=0.005) for i in (-1, 1)]
    x = -0.52
    for k in range(5):
        r = 0.13 - 0.014 * k
        out += [lathe([[r - 0.002, 0], [r, 0.006], [r * 0.9, 0.013], [r * 0.4, 0.024], [0, 0.026]], x + r, -0.075 - r, 0.03, COPPER, sides=20, turn=[90, 0, 0]), tube(bend([-0.035, 0, 0.05], [-0.03, 0, 0.08], [0.03, 0, 0.08], [0.035, 0, 0.05], steps=3), 0.006, BRASS, x + r, -0.075 - r, 0, sides=6), tube([[0, 0, 0.055], [0, -0.085, 0.045]], 0.004, IRON, x + r, 0, 0, sides=5)]
        x += r * 2 + 0.02
    return out


def brooms():
    """A rail of brooms, a mop in its pail, and a dustpan. The origin is on the wall."""
    out = [b(1.0, 0.07, 0.025, 0, 1.42, 0.02, WOOD_, r=0.008), hit(0.95, 0.4, 0.25, 0, 0, 0.15)]
    for x, m, wide in ((-0.38, "#b98f4c r0.95", 0.26), (-0.06, "#3a2c22 r0.95", 0.32)):
        out += [cyl(0.024, 1.35, x, 0.17, 0.1, OAK), b(wide, 0.05, 0.07, x, 0.15, 0.1, WOOD_, r=0.012), b(wide - 0.02, 0.15, 0.055, x, 0.003, 0.1, m, r=0.01), b(0.05, 0.05, 0.07, x, 1.43, 0.06, BRASS, r=0.01)]
    out += [lathe([[0, 0], [0.12, 0], [0.155, 0.26], [0.16, 0.265], [0.146, 0.26], [0.115, 0.012], [0, 0.012]], 0.32, 0, 0.18, ZINC, sides=18), cyl(0.024, 1.3, 0.32, 0.18, 0.15, OAK, turn=[-3, 0, 0]), *[tube(bend([0, 0.34, 0], [0.05 * math.cos(a), 0.3, 0.05 * math.sin(a)], [0.09 * math.cos(a), 0.12, 0.09 * math.sin(a)], steps=3), 0.012, "#d8d0bd r0.95", 0.32, 0, 0.17, sides=5) for a in (k * math.tau / 11 for k in range(11))]]
    return out + [b(0.22, 0.2, 0.012, 0.13, 1.08, 0.03, "#8c2f24 r0.4", r=0.004), b(0.03, 0.14, 0.02, 0.13, 1.28, 0.03, "#8c2f24 r0.4", r=0.008)]


def console():
    """A narrow shelf in the passage: carafes, napkins and candlesticks, ready to be taken."""
    w, d = 1.5, 0.3
    out = [hit(w, 0.88, d, 0, 0, 0), b(w, 0.035, d, 0, 0.845, 0, MARBLE, r=0.01), b(w - 0.06, 0.07, d - 0.05, 0, 0.775, 0, WOOD_, r=0.006), b(w - 0.12, 0.025, d - 0.06, 0, 0.2, 0, WOOD_, r=0.006)]
    out += [tube(bend([i * (w / 2 - 0.05), 0, j * 0.1], [i * (w / 2 - 0.1), 0.25, j * 0.08], [i * (w / 2 - 0.03), 0.6, j * 0.1], [i * (w / 2 - 0.08), 0.8, j * 0.1]), 0.02, WOOD_, sides=8) for i in (-1, 1) for j in (-1, 1)]
    for k in range(3): # Carafes of water.
        x = -0.6 + 0.15 * k
        out += [lathe([[0, 0], [0.05, 0], [0.058, 0.05], [0.045, 0.11], [0.02, 0.15], [0.02, 0.2], [0.03, 0.225], [0, 0.225]], x, 0.88, 0.04 * (-1) ** k, GLASS, sides=16), lathe([[0, 0], [0.046, 0], [0.053, 0.05], [0.042, 0.1], [0, 0.1]], x, 0.886, 0.04 * (-1) ** k, "#cfe4e6 r0.05 a0.5", sides=14)]
    out += [b(0.2, 0.012, 0.2, -0.05, 0.88 + 0.013 * k, 0, LINEN, r=0.005, turn=[0, 3 * (k % 3) - 3, 0]) for k in range(9)]
    for x in (0.22, 0.36): # Candlesticks.
        out += [lathe([[0, 0], [0.045, 0], [0.03, 0.015], [0.012, 0.04], [0.016, 0.11], [0.01, 0.16], [0.024, 0.175], [0, 0.18]], x, 0.88, 0, SILVER, sides=14), cyl(0.02, 0.16 if x < 0.3 else 0.09, x, 1.055, 0, "#f3ead4 r0.6")]
    out += [lathe([[0, 0], [0.09, 0], [0.115, 0.13], [0.12, 0.2], [0.112, 0.2], [0.085, 0.01], [0, 0.01]], 0.59, 0.88, 0, SILVER, sides=22)]
    for k in range(4): # Tureens and stacked plates below.
        x = -0.51 + k * 0.34
        out += lathe_tureen(x, 0.225, 0, 0.115) if k % 2 else [lathe([[0, 0], [0.075, 0], [0.12, 0.016], [0.122, 0.02], [0, 0.02]], x, 0.225 + 0.021 * j, 0, CHINA if j % 5 else DUTCH, sides=16) for j in range(9)]
    return out


def tray_stand():
    """Trays on edge in an oak rack, and two folding stands for them."""
    out = [hit(1.1, 0.85, 0.3, 0, 0, 0), b(0.76, 0.03, 0.28, -0.16, 0.12, 0, OAK), *[b(0.035, 0.7, 0.28, x, 0, 0, OAK, r=0.006) for x in (-0.54, 0.22)], b(0.76, 0.03, 0.03, -0.16, 0.62, -0.12, OAK), b(0.76, 0.03, 0.03, -0.16, 0.4, 0.12, OAK)]
    for k in range(4):
        out += [lathe([[0, 0], [0.26, 0], [0.285, 0.018], [0.288, 0.024], [0.255, 0.01], [0, 0.008]], -0.16, 0.44, -0.07 + 0.05 * k, SILVER if k % 2 == 0 else BRASS, sides=26, turn=[79, 0, 0])]
    for k in range(2):
        x = 0.36 + 0.13 * k
        out += [tube([[x - 0.02, 0, 0.1], [x + 0.02, 0.84, -0.09]], 0.012, WOOD_, sides=6), tube([[x + 0.03, 0, 0.08], [x - 0.01, 0.84, -0.12]], 0.012, WOOD_, sides=6), b(0.09, 0.02, 0.02, x, 0.8, -0.1, WOOD_), b(0.05, 0.006, 0.16, x + 0.01, 0.82, -0.05, PEACOCK, turn=[62, 0, 0])]
    return out


def platters():
    """Fish platters on a plate rail, too good to use. The origin is on the wall, at the rail."""
    out = [b(1.9, 0.03, 0.13, 0, 0, 0.065, WOOD_, r=0.008), b(1.9, 0.02, 0.015, 0, 0.03, 0.12, WOOD_, r=0.004), *[tube(bend([x, -0.16, 0.01], [x, -0.12, 0.05], [x, -0.01, 0.1], steps=4), 0.011, BRASS, sides=6) for x in (-0.75, 0.75)]]
    for k in range(5):
        x, r = -0.74 + 0.37 * k, 0.165 if k % 2 == 0 else 0.13
        m = SILVER if k % 2 == 0 else CHINA
        out += [lathe([[0, 0], [r * 0.62, 0], [r * 0.97, 0.016], [r, 0.022], [r * 0.66, 0.01], [0, 0.008]], x, 0.032 + r * 0.98, 0.045, m, sides=26, turn=[80, 0, 0])]
        if m == CHINA:
            out += [lathe([[r * 0.84, 0.0165], [r * 0.95, 0.0215]][::-1], x, 0.032 + r * 0.98, 0.047, DUTCH, sides=26, turn=[80, 0, 0])]
    return out


def hamper():
    m = "#a9824d r0.9"
    out = [hit(0.66, 0.72, 0.48, 0, 0, 0), b(0.62, 0.62, 0.44, 0, 0.03, 0, m, r=0.03), b(0.67, 0.06, 0.49, 0, 0.65, 0, m, r=0.02)]
    out += [b(0.635 + 0.004 * (k % 2), 0.02, 0.455 + 0.004 * (k % 2), 0, 0.06 + 0.052 * k, 0, "#8a6536 r0.9", r=0.008) for k in range(11)]
    return out + [b(0.03, 0.62, 0.02, x, 0.03, 0.225, "#8a6536 r0.9", r=0.006) for x in (-0.24, -0.08, 0.08, 0.24)] + [b(0.2, 0.012, 0.16, 0.2, 0.64, 0.2, LINEN, r=0.005, turn=[14, 0, 0]), b(0.18, 0.2, 0.012, 0.2, 0.46, 0.258, LINEN, r=0.005), b(0.08, 0.05, 0.03, -0.1, 0.62, 0.245, BRASS, r=0.008)]


def fire_buckets():
    out = [b(0.72, 0.09, 0.025, 0, 0.3, 0.02, WOOD_, r=0.008)]
    for x in (-0.19, 0.19):
        out += [lathe([[0, 0], [0.09, 0], [0.125, 0.22], [0.13, 0.225], [0.118, 0.22], [0.085, 0.012], [0, 0.012]], x, 0, 0.15, "#a32a20 r0.35", sides=18), cyl(0.21, 0.01, x, 0.185, 0.15, "#c8b07c r0.95"), tube(bend([-0.12, 0.215, 0.15], [-0.08, 0.31, 0.1], [0, 0.34, 0.06], [0.08, 0.31, 0.1], [0.12, 0.215, 0.15], steps=4), 0.005, IRON, x, 0, 0, sides=5), b(0.02, 0.05, 0.05, x, 0.315, 0.05, BRASS, r=0.006)]
    return out + [cyl(0.018, 0.07, 0.21, 0.19, 0.17, "#5a3a22 r0.9", turn=[24, 0, 40])]


REMARK = "restaurant/cellar/remark" # Something handled for a moment, with a few words about it.


def few_words(prompt, size, at, noise, *lines):
    return dict(prompt=prompt, size=size, at=at, noise=noise, lines=list(lines))


PROPS = {
    "rest_kitchen_range": prop(piano(), merge=True, lods=True, **script("range")),
    "rest_kitchen_rack": prop(rack(), merge=True, lods=True),
    "rest_kitchen_consomme": prop([], **script("consomme")), "rest_kitchen_sole": prop([], **script("sole")),
    "rest_kitchen_sink": prop(sink(), merge=True, lods=True, **script("sink")),
    "rest_kitchen_plate_rack": prop(plate_rack(), merge=True, lods=True),
    "rest_kitchen_moulds": prop(shelves(1.6), merge=True, lods=True), "rest_kitchen_china": prop(shelves(1.9, what=1), merge=True, lods=True),
    "rest_kitchen_ice_box": prop(ice_box(), merge=True, lods=True, script="hotel/kitchen_doors"), "rest_kitchen_sacks": prop(larder_heap(), merge=True, lods=True),
    "rest_kitchen_board": prop(chopping_bench(), merge=True, lods=True, **script("board")), "rest_kitchen_mortar": prop(mortar_block(), merge=True, **script("mortar")),
    "rest_kitchen_doors": prop([], script="hotel/kitchen_doors"),
    "rest_kitchen_bench": prop(bench(1.8), merge=True, script="hotel/kitchen_doors"), "rest_kitchen_spice_bench": prop(bench(1.7), merge=True, script="hotel/kitchen_doors"),
    "rest_kitchen_spices": prop(spice_wall(), merge=True, **script("spices")), "rest_kitchen_sauces": prop(sauce_bench(), merge=True, **script("sauces")),
    "rest_kitchen_knives": prop([b(1.1, 0.09, 0.03, 0, 0, 0.015, WOOD_, r=0.008), b(1.06, 0.02, 0.012, 0, 0.035, 0.036, BRASS)], merge=True, **script("knives")),
    "rest_kitchen_grinder": prop([], **script("grinder")), "rest_kitchen_scale": prop([], **script("scale")),
    "rest_kitchen_table": prop(table_center(), merge=True, lods=True), "rest_kitchen_stool": stool(), "rest_kitchen_staff_table": prop(staff_table(), merge=True, lods=True),
    "rest_kitchen_desk": prop(desk(), merge=True, lods=True), "rest_kitchen_tube": prop([], **script("tube")), "rest_kitchen_slate": prop([], **script("slate")), "rest_kitchen_clock": prop([], **script("clock")),
    "rest_kitchen_pass": prop(pass_counter(), merge=True, lods=True, **script("pass")), "rest_kitchen_globe": prop(globe(), merge=True, lods=True),
    **{f"rest_kitchen_band_{round(w * 100)}": band(w) for w in (1, 2, 1.4)},
    "rest_kitchen_silver": prop(silver_bench(), merge=True, lods=True, **script("silver")), "rest_kitchen_aprons": prop(coat_rail(), merge=True, **script("aprons")),
    "rest_kitchen_warmer": prop(warmer(), merge=True, lods=True, **script("warmer")), "rest_kitchen_bells": prop(bell_board(), merge=True, **script("bells")),
    "rest_kitchen_mirror": waiters_mirror(), "rest_kitchen_sign": prop([], **script("sign")),
    "rest_kitchen_crates": prop(crate_stack(), merge=True, lods=True), "rest_kitchen_low_shelf": prop(low_shelf(), merge=True, lods=True), "rest_kitchen_bins": prop(bins(), merge=True, lods=True),
    "rest_kitchen_butcher": prop(butcher(), merge=True, lods=True), "rest_kitchen_settle": settle(), "rest_kitchen_milk_cans": prop(milk_cans(), merge=True, lods=True, script=REMARK), "rest_kitchen_lids": prop(lid_rail(), merge=True, lods=True),
    "rest_kitchen_brooms": prop(brooms(), merge=True, lods=True, script=REMARK), "rest_kitchen_console": prop(console(), merge=True, lods=True), "rest_kitchen_trays": prop(tray_stand(), merge=True, lods=True, script=REMARK),
    "rest_kitchen_platters": prop(platters(), merge=True, lods=True), "rest_kitchen_hamper": prop(hamper(), merge=True, script=REMARK), "rest_kitchen_buckets": prop(fire_buckets(), merge=True, script=REMARK),
}

N, S, W, E = -14.84, -5.1, -7.9, 11.9 # The faces of the kitchen's walls.
CUP = dict(material="rest_wood_loose", title="cupboard")


def bands(id, along, a, z, yaw, *widths):
    """Tiles side by side from a, along x or z."""
    out = []
    for i, w in enumerate(widths):
        mid = a + w / 2
        out.append(P(f"kitchen_band_{id}_{i}", f"rest_kitchen_band_{round(w * 100)}", *((mid, z) if along == "x" else (z, mid)), yaw))
        a += w
    return out


PLACES = [
    P("kitchen_range", "rest_kitchen_range", *RANGE), P("kitchen_rack", "rest_kitchen_rack", *RANGE), P("kitchen_consomme", "rest_kitchen_consomme", *RANGE), P("kitchen_sole", "rest_kitchen_sole", *RANGE),
    # The north wall, from the scullery to the staff's table.
    P("kitchen_sink", "rest_kitchen_sink", -5.5, -14.48), P("kitchen_board", "rest_kitchen_board", -2.55, -14.5), P("kitchen_board_doors", "rest_kitchen_doors", -2.55, -14.5, doors=fronts(2.5, 3), **CUP),
    P("kitchen_knives", "rest_kitchen_knives", -3.25, N, y=1.5), P("kitchen_mortar", "rest_kitchen_mortar", -0.7, -14.4), P("kitchen_sauces", "rest_kitchen_sauces", 1.0, -14.5), P("kitchen_sauce_doors", "rest_kitchen_doors", 1.0, -14.5, doors=fronts(2.4, 4), **CUP),
    P("kitchen_bench", "rest_kitchen_bench", 3.25, -14.5, doors=fronts(1.8, 3, drawers=1), inside="Skewers, twine and a cork. The cork is labeled.|Paper frills for cutlets that nobody ordered.|Eleven thimbles. Ivy darns the cloths.", **CUP),
    P("kitchen_grinder", "rest_kitchen_grinder", 2.8, -14.55, y=0.9), P("kitchen_scale", "rest_kitchen_scale", 3.65, -14.5, y=0.9),
    P("kitchen_spice_bench", "rest_kitchen_spice_bench", 5.75, -14.5, doors=fronts(1.7, 2, drawers=1), inside="Nutmegs, and a grater worn thin in the middle.|Vanilla. Sixty pods, in a bed of sugar.", **CUP), P("kitchen_spices", "rest_kitchen_spices", 5.75, N),
    P("kitchen_staff_table", "rest_kitchen_staff_table", 8.2, -14.0), P("kitchen_stool_a", "rest_kitchen_stool", 7.75, -13.3), P("kitchen_stool_b", "rest_kitchen_stool", 8.65, -13.3, yaw=20), P("kitchen_moulds", "rest_kitchen_moulds", 10.6, -14.58),
    # The south wall.
    P("kitchen_china", "rest_kitchen_china", -6.7, -5.38, 180), P("kitchen_sacks", "rest_kitchen_sacks", -4.3, -5.45, 180), P("kitchen_moulds_b", "rest_kitchen_moulds", -2.2, -5.38, 180),
    P("kitchen_ice_box", "rest_kitchen_ice_box", 0.2, -5.42, 180, doors="L -0.34 0.32 0.3 0.62 0.42; R 0.34 0.32 0.3 0.62 0.42; L -0.34 0.78 0.3 0.62 0.42; R 0.34 0.78 0.3 0.62 0.42; L -0.34 1.28 0.3 0.62 0.5; R 0.34 1.28 0.3 0.62 0.5", material="#a57f50 r0.62", title="ice chest"),
    P("kitchen_desk", "rest_kitchen_desk", 2.4, -5.36, 180), P("kitchen_tube", "rest_kitchen_tube", 3.35, S, 180, y=1.5), P("kitchen_slate", "rest_kitchen_slate", 6.2, S, 180, y=1.75), P("kitchen_clock", "rest_kitchen_clock", 8.3, S, 180, y=2.45),
    P("kitchen_plate_rack", "rest_kitchen_plate_rack", W + 0.02, -12.4, 90),
    P("kitchen_table", "rest_kitchen_table", -3.4, -7.55), P("kitchen_stool_c", "rest_kitchen_stool", -4.0, -6.8, yaw=30), P("kitchen_stool_d", "rest_kitchen_stool", -2.7, -8.32),
    P("kitchen_pass", "rest_kitchen_pass", 6.1, -7.9),
    *[P(f"kitchen_globe_{i}", "rest_kitchen_globe", x, z) for i, (x, z) in enumerate([(-5.5, -12.8), (-1.2, -13.0), (3.4, -13.0), (8.0, -12.4), (-5.6, -7.4), (-1.0, -7.6), (3.4, -7.4), (9.2, -7.2), (10, -3.0), (10, 0.4), (10, 3.9)])],
    *bands("s", "x", -8, S, 180, *[2] * 8, 1.4), *bands("n", "x", -8, N, 0, *[2] * 10), *bands("w1", "z", -15, W, 90, 2, 2), *bands("w2", "z", -8, W, 90, 2, 1), *bands("e1", "z", -15, E, -90, 2, 2, 1), *bands("e2", "z", -7.4, E, -90, 1.4, 1),
    # Things to read.
    paper("kitchen_cookbook", 2.4, -5.42, 180, 1.075, "restaurant_kitchen/cookbook"), paper("kitchen_rota", 9.4, N + 0.02, 0, 1.62, "restaurant_kitchen/rota", standing=True, fixed=True),
    paper("kitchen_slip_a", -4.3, N + 0.02, 0, 1.52, "restaurant_kitchen/ivy_1", standing=True), paper("kitchen_slip_b", -4.05, N + 0.02, 0, 1.75, "restaurant_kitchen/ivy_2", standing=True), paper("kitchen_slip_c", -6.75, N + 0.02, 0, 1.56, "restaurant_kitchen/ivy_3", standing=True),
    paper("kitchen_chart", 1.0, N + 0.02, 0, 2.2, "restaurant_kitchen/sauces", standing=True, fixed=True),
    # The passage. Its west side is furnished and its east side is kept clear.
    P("kitchen_aprons", "rest_kitchen_aprons", 8.11, -3.5, 90), P("kitchen_silver", "rest_kitchen_silver", 8.38, -1.75, 90), P("kitchen_silver_doors", "rest_kitchen_doors", 8.38, -1.75, 90, doors=fronts(1.8, 3, 0.56), **CUP), P("kitchen_warmer", "rest_kitchen_warmer", 8.36, 0.0, 90), P("kitchen_mirror", "rest_kitchen_mirror", 8.12, 1.95, 90),
    P("kitchen_bells", "rest_kitchen_bells", 11.9, 1.1, -90), P("kitchen_sign_out", "rest_kitchen_sign", 10, 5.4, 180, y=2.42, text="SORTIE"), P("kitchen_sign_in", "rest_kitchen_sign", 10, 5.6, 0, y=2.42, text="ENTRÉE"), P("kitchen_sign_kitchen", "rest_kitchen_sign", 10, -4.9, 0, y=2.42, text="CUISINE"), P("kitchen_sign_room", "rest_kitchen_sign", 10, -5.1, 180, y=2.42, text="SALLE"),
    paper("kitchen_manners", 11.88, -3.7, -90, 1.6, "restaurant_kitchen/manners", standing=True, fixed=True),
    *bands("p1", "z", -5, 8.1, 90, 2, 2, 2, 1.4), *bands("p2", "z", -5, E, -90, 2, 1), *bands("p3", "z", -0.8, E, -90, 2, 2),
    # The south wall's east half, and the corner by the way out.
    P("kitchen_low_shelf", "rest_kitchen_low_shelf", 6.2, S - 0.25, 180), P("kitchen_crates", "rest_kitchen_crates", 8.25, S - 0.27, 180), P("kitchen_bins", "rest_kitchen_bins", W + 0.32, -6.95, 90),
    P("kitchen_brooms", "rest_kitchen_brooms", 11.3, S - 0.03, 180, **few_words("Sweep a little", [0.4, 1.0, 0.24], [-0.22, 0.9, 0.1], "bowling_sweep", "Nothing. The floor was clean already.", "One crumb. It was not there before.", "The brooms hang in order of rank.")),
    # The butcher's block in the open floor, under hams and herbs, and the east wall.
    P("kitchen_butcher", "rest_kitchen_butcher", 7.4, -10.9), P("kitchen_gantry", "rest_larder_gantry", 7.4, -10.9),
    *[P(f"kitchen_hung_{n}", "rest_larder_hanging", 7.4 + x, -10.9, yaw, 2.6, what=w) for n, x, w, yaw in (("ham", -0.98, "ham", 60), ("bay", -0.62, "bay", 0), ("sausage", -0.2, "sausage", 30), ("thyme", 0.22, "thyme", 80), ("garlic", 0.6, "garlic", 0), ("ham_b", 0.98, "ham", 200))],
    P("kitchen_settle", "rest_kitchen_settle", E - 0.27, -12.2, -90), P("kitchen_lids_a", "rest_kitchen_lids", E, -13.65, -90, 1.8), P("kitchen_lids_b", "rest_kitchen_lids", E, -10.65, -90, 1.8), P("kitchen_lids_c", "rest_kitchen_lids", W, -10.72, 90, 1.8),
    P("kitchen_milk_cans", "rest_kitchen_milk_cans", E - 0.24, -10.65, -90, **few_words("Knock on a can", [0.76, 0.66, 0.42], [0, 0.32, 0.01], "hotel_cloche", "Full. It comes up at five, and nobody has seen who brings it.", "Milk. For the sauces, and for a cat.")),
    # The passage's east side, kept shallow, and its south corners.
    P("kitchen_console", "rest_kitchen_console", E - 0.2, 1.1, -90), P("kitchen_trays", "rest_kitchen_trays", E - 0.2, -3.3, -90, **few_words("Balance a tray", [0.76, 0.76, 0.36], [-0.16, 0.5, 0.01], "hotel_cloche", "Three fingers, shoulder high. Nobody applauds.", "It is heavier when it is empty.", "There. You have been promoted, and then forgiven.")),
    P("kitchen_buckets", "rest_kitchen_buckets", E, -4.5, -90, 1.3, **few_words("Fire buckets", [0.7, 0.36, 0.26], [0, 0.17, 0.13], "restaurant_kitchen_rub", "Sand. And the end of a good cigar.", "Not for the crêpes. The crêpes are supposed to do that.")),
    P("kitchen_platters_a", "rest_kitchen_platters", E, -3.3, -90, 2.1), P("kitchen_platters_b", "rest_kitchen_platters", 8.1, -1.75, 90, 2.1), P("kitchen_clock_b", "rest_kitchen_clock", 8.1, 1.05, 90, 2.35),
    P("kitchen_hamper", "rest_kitchen_hamper", 8.55, 5.08, 180, **few_words("Lift the lid", [0.66, 0.2, 0.48], [0, 0.66, 0.02], "airport_cloth", "Napkins. One is still folded into a swan.", "Forty napkins, for one guest. He must cry at the duck.", "Ivy takes them down at midnight. They come back warm.")),
    P("kitchen_chair", "rest_chair", 11.42, 4.92, 215),
]
LIGHTS = [
    *[glow(f"kitchen_globe_{i}", x, z, 2.3, e, r) for i, (x, z, e, r) in enumerate([(-5.5, -12.8, 0.8, 6), (-1.2, -13.0, 0.85, 6), (3.4, -13.0, 0.85, 6), (8.0, -12.4, 0.8, 6), (-5.6, -7.4, 0.8, 6), (-1.0, -7.6, 0.85, 6), (3.4, -7.4, 0.8, 6), (9.2, -7.2, 0.8, 5), (10, -3.0, 0.7, 5), (10, 0.4, 0.7, 5), (10, 3.9, 0.7, 5)])],
    *[glow(f"kitchen_window_{i}", x, -14.3, 2.2, 0.5, 4, DAY) for i, x in enumerate((-5.5, -1, 3.5, 8))],
    glow("kitchen_fire", *RANGE, 1.9, 0.6, 4, FIRE),
]
VIEWS = [
    {"name": "wide", "at": [-7.2, 1.67, -5.9], "yaw": -48, "pitch": -5}, {"name": "range", "at": [0.3, 1.67, -7.6], "yaw": 0, "pitch": -8}, {"name": "stoves", "at": [2.4, 1.67, -8.6], "yaw": 48, "pitch": -22},
    {"name": "pass", "at": [4.6, 1.67, -10.6], "yaw": -145, "pitch": -8}, {"name": "scullery", "at": [-3.2, 1.67, -12.4], "yaw": 55, "pitch": -12}, {"name": "saucier", "at": [1.2, 1.67, -12.3], "yaw": 10, "pitch": -8},
    {"name": "north", "at": [9.8, 1.67, -11.2], "yaw": 55, "pitch": -6}, {"name": "south", "at": [-0.6, 1.67, -8.6], "yaw": 180, "pitch": -6}, {"name": "desk", "at": [4.4, 1.67, -7.2], "yaw": 160, "pitch": -6}, {"name": "passage", "at": [11.3, 1.67, 4.8], "yaw": 22, "pitch": -6}, {"name": "silver", "at": [10.6, 1.67, -0.9], "yaw": 70, "pitch": -14},
]
VIEWS += [{"name": "block", "at": [4.6, 1.67, -12.4], "yaw": -118, "pitch": -6}, {"name": "block_near", "at": [7.6, 1.67, -9.2], "yaw": 5, "pitch": -24}, {"name": "east", "at": [8.9, 1.67, -9.3], "yaw": -48, "pitch": -8}, {"name": "corner", "at": [7.6, 1.67, -7.0], "yaw": 195, "pitch": -12}, {"name": "west", "at": [-5.2, 1.67, -8.6], "yaw": 105, "pitch": -10},
          {"name": "passage_east", "at": [9.3, 1.67, -0.9], "yaw": -110, "pitch": -8}, {"name": "passage_trays", "at": [9.6, 1.67, -1.9], "yaw": -50, "pitch": -8}, {"name": "passage_south", "at": [10.0, 1.67, 1.6], "yaw": 180, "pitch": -14}]
VIEWS += [{"name": "at_" + job.lower(), "at": [0, 0, 0], "yaw": 0, "pitch": 0, "station": f"Generated/Props/Kitchen{job}/Station", "use": True} for job in ("Consomme", "Sole", "Sauces", "Board", "Sink", "Silver")]
