"""The wine cellar (north) and the office that is also the staff room (south)."""
import random

from kit import *

STONE, CHALK, WAX, CORK, BLACK = "stone_dark", "#e9e6da r0.95", "#efe3c4 r0.6", "#a9824e r0.95", "#161616 r0.35"
OAK, OAK_DARK, OLD = "#5f3f26 r0.75", "#3f2918 r0.8", "deep_wood"
S = "restaurant/cellar/"
dice = random.Random(1900)


# --- The vaults: three low barrels side by side, on two rows of piers.

def arc_points(half, low, high, n=14):
    return [[half * math.cos(math.pi * (1 - i / n)), low + (high - low) * math.sin(math.pi * i / n) ** 0.8] for i in range(n + 1)]


def vault(width, crown, spring=2.72, long=11.76, ribs=(-4, -2, 0, 2, 4)):
    """Brick between a low arch and the flat ceiling, along z, with stone ribs under it."""
    half = width / 2
    curve = arc_points(half, spring, crown)
    parts = [prism([[-half, 3.3], *curve, [half, 3.3]], long, 0, 0, 0, BRICK)]
    inner = [[x * (half - 0.13) / half, y - 0.09] for x, y in curve]
    for z in ribs:
        parts.append(prism([*curve, *inner[::-1]], 0.3, 0, 0, z, STONE))
    return prop(parts, merge=True)


def arcade():
    """The wall over a row of piers, 11.9 long, with three arches."""
    outline = [[-5.93, 3.3], [-5.93, 1.8]]
    for left, right in ((-5.85, -2.25), (-1.75, 1.75), (2.25, 5.85)):
        half, middle = (right - left) / 2, (left + right) / 2
        outline += [[middle + x, y] for x, y in arc_points(half, 1.86, 2.6, 16)]
    outline += [[5.93, 1.8], [5.93, 3.3]]
    parts = [prism(outline, 0.4, 0, 0, 0, BRICK)]
    for left, right in ((-5.85, -2.25), (-1.75, 1.75), (2.25, 5.85)): # A ring of stone round each arch, and its keystone.
        half, middle = (right - left) / 2, (left + right) / 2
        ring = arc_points(half, 1.86, 2.6, 16)
        parts.append(prism([[-0.06, 0], [0.06, 0], [0.1, 0.3], [-0.1, 0.3]], 0.46, middle, 2.5, 0, STONE))
        for z in (-0.2, 0.2):
            parts.append(tube([[middle + x, y + 0.02, z] for x, y in ring], 0.035, STONE, sides=6))
    for i in (-1, 1): # A stone in the wall for each end to rest on.
        parts += [prism([[i * 5.95, 1.8], [i * 5.7, 1.8], [i * 5.74, 1.7], [i * 5.86, 1.52], [i * 5.95, 1.46]][::-i], 0.46, 0, 0, 0, STONE), b(0.3, 0.08, 0.52, i * 5.81, 1.79, 0, STONE, r=0.02)]
    return prop(parts, merge=True)


def lining(spans, high, mat, low=0.12):
    """A skin over a wall whose other side has another surface. Spans are (from, to, bottom) along it."""
    return prop([b(z - a, high - (y or low), 0.002, (a + z) / 2, y or low, 0, mat) for a, z, y in spans], merge=True)


def pier():
    return prop([s(0.5, 1.72, 0.5, 0, 0, 0, BRICK), b(0.62, 0.16, 0.62, 0, 0, 0, STONE, r=0.02), b(0.54, 0.05, 0.54, 0, 1.66, 0, STONE, r=0.012), b(0.62, 0.12, 0.62, 0, 1.71, 0, STONE, r=0.03)], merge=True)


def bracket():
    """An iron shelf for a candle. The origin is on the wall, under the candle."""
    return prop([b(0.17, 0.014, 0.17, 0, 0, 0.11, IRON, r=0.004), b(0.05, 0.22, 0.012, 0, -0.17, 0.006, IRON), tube(bend([0, -0.15, 0.01], [0, -0.13, 0.1], [0, -0.06, 0.11], [0, -0.03, 0.06], [0, -0.06, 0.04]), 0.007, IRON, sides=6)], merge=True)


# --- Wine

def bin_(columns, rows, w=0.44, h=0.38, slate=False):
    """The wood of a bin. Its bottles are in bin.gd, with the same measures."""
    wide, tall = columns * w, rows * (h + 0.02)
    parts = [b(wide + 0.08, 0.1, 0.44, 0, 0, 0, OAK_DARK), b(wide, tall, 0.02, 0, 0.1, -0.2, "#171310 r1"), b(wide + 0.12, 0.05, 0.47, 0, 0.1 + tall, 0, OLD, r=0.012), hit(wide + 0.04, tall + 0.1, 0.4, 0, 0, -0.02)]
    parts += [b(0.03, tall, 0.42, (i - columns / 2) * w, 0.1, 0, OLD) for i in range(columns + 1)]
    parts += [b(wide, 0.02, 0.41, 0, 0.08 + i * (h + 0.02), 0, OLD) for i in range(1, rows)]
    if slate:
        parts += [b(0.34, 0.22, 0.02, 0, tall + 0.18, 0, OLD, r=0.005), b(0.3, 0.18, 0.005, 0, tall + 0.2, 0.011, "#20262a r0.9")]
    return parts


def barrel(x, y, z, r=0.32, long=0.86, sides=20, mat=OAK):
    """On its side, along z, with its middle at the point."""
    bulge = [[0, 0.03], [r - 0.055, 0.03], [r - 0.05, 0], [r - 0.03, 0]] + [[r - 0.03 + 0.03 * math.sin(math.pi * i / 6), long * i / 6] for i in range(1, 6)] + [[r - 0.03, long], [r - 0.05, long], [r - 0.055, long - 0.03], [0, long - 0.03]]
    parts = [lathe(bulge, x, y - long / 2, z, mat, sides=sides, turn=[90, 0, 0])]
    for at in (-0.38, -0.2, 0.2, 0.38):
        k = r - 0.03 + 0.03 * math.sin(math.pi * (at / long + 0.5))
        parts.append(lathe([[k - 0.004, 0], [k + 0.005, 0], [k + 0.005, 0.045], [k - 0.004, 0.045]], x, y - 0.0225, z + at, IRON, sides=sides, turn=[90, 0, 0]))
    return parts


def upright(r=0.32, long=0.88):
    bulge = [[0, 0], [r - 0.03, 0]] + [[r - 0.03 + 0.03 * math.sin(math.pi * i / 6), long * i / 6] for i in range(1, 6)] + [[r - 0.03, long], [r - 0.05, long], [r - 0.055, long - 0.02], [0, long - 0.02]]
    parts = [lathe(bulge, 0, 0, 0, OAK, sides=20)]
    for at in (0.05, 0.24, 0.6, 0.79):
        k = r - 0.03 + 0.03 * math.sin(math.pi * at / long)
        parts.append(lathe([[k - 0.004, 0], [k + 0.005, 0], [k + 0.004, 0.045], [k - 0.004, 0.045]], 0, at, 0, IRON, sides=20))
    return parts


def casks():
    parts = [p for x, y in ((-0.76, 0.42), (0, 0.42), (0.76, 0.42), (-0.38, 0.935), (0.38, 0.935)) for p in barrel(x, y, 0)]
    for z in (-0.28, 0.28):
        parts.append(b(2.3, 0.12, 0.12, 0, 0, z, OAK_DARK, r=0.01))
        parts += [prism([[-0.1, 0], [0.1, 0], [0, 0.13]], 0.12, x, 0.11, z, OAK_DARK) for x in (-1.12, -0.38, 0.38, 1.12)]
    parts += [lathe([[0, 0], [0.11, 0], [0.13, 0.2], [0.135, 0.21], [0.12, 0.2], [0.1, 0.02], [0, 0.02]], 0, 0, 0.56, ZINC, sides=16), cyl(0.05, 0.02, 0.38, 1.25, 0, CORK)]
    return prop(parts + [hit(2.3, 0.72, 0.86, 0, 0, 0), hit(1.4, 0.55, 0.86, 0, 0.72, 0)], script=S + "casks", merge=True, lods=True)


def rack():
    parts = []
    for i in (-1, 1):
        parts.append(b(1.0, 1.65, 0.035, 0, -0.045, i * 0.33, OLD, turn=[-24 * i, 0, 0]))
        parts += [b(0.05, 1.72, 0.06, x, -0.08, i * 0.33, OAK_DARK, turn=[-24 * i, 0, 0]) for x in (-0.5, 0.5)]
    parts += [b(1.06, 0.06, 0.1, 0, 1.5, 0, OAK_DARK, r=0.01), hit(1.0, 0.75, 1.1, 0, 0, 0), hit(1.0, 0.8, 0.5, 0, 0.75, 0)]
    return prop(parts, script=S + "rack", merge=True)


def sabrage():
    y = 0.9
    parts = [s(1.8, 0.06, 0.72, 0, y - 0.06, 0, STONE, r=0.015), b(1.62, 0.1, 0.56, 0, y - 0.16, 0, OAK_DARK)]
    for x in (-0.68, 0.68):
        parts += [tube(bend([x, y - 0.12, i * 0.22], [x, 0.5, i * 0.12], [x, 0.22, i * 0.22], [x, 0.0, i * 0.3]), 0.032, OLD, sides=8) for i in (-1, 1)]
    parts += [b(1.3, 0.04, 0.42, 0, 0.18, 0, OAK), hit(1.7, y, 0.6, 0, 0, 0)]
    parts += [lathe([[0, 0], [0.13, 0], [0.15, 0.01], [0.185, 0.19], [0.2, 0.2], [0.18, 0.195], [0.17, 0.12], [0, 0.12]], -0.635, y, -0.035, SILVER, sides=24)]
    for i in range(16): # Ice between the bottles.
        a, r = i * 2.4, 0.04 + 0.1 * (i % 4) / 3
        parts.append(b(0.045, 0.04, 0.045, -0.635 + math.cos(a) * r, y + 0.1 + 0.012 * (i % 3), -0.035 + math.sin(a) * r, "#dff0f4 r0.08 a0.7", r=0.008, turn=[i * 31, i * 47, i * 17]))
    parts += [b(0.5, 0.008, 0.26, 0.05, y, 0.24, LINEN, turn=[0, 6, 0])]
    # The board for the collars.
    parts += [b(1.0, 0.68, 0.02, 0, 1.4, -0.44, OLD, r=0.006), b(0.94, 0.62, 0.004, 0, 1.43, -0.43, "#123c40 r0.8")]
    parts += [tube(bend([-0.5, 1.42, -0.42], [-0.53, 1.75, -0.42], [-0.42, 2.08, -0.42], [0, 2.16, -0.42], [0.42, 2.08, -0.42], [0.53, 1.75, -0.42], [0.5, 1.42, -0.42]), 0.02, GILT, sides=6)]
    parts += [cyl(0.008, 0.03, -0.375 + (i % 6) * 0.15, 1.82 - (i // 6) * 0.13, -0.42, GILT, turn=[90, 0, 0]) for i in range(18)]
    parts += [b(0.13, 0.1, 0.09, x, 0.22, 0.05, OAK, r=0.01) for x in (-0.45, -0.28)] + [lathe([[0, 0], [0.1, 0], [0.13, 0.16], [0.12, 0.16], [0.09, 0.02], [0, 0.02]], 0.35, 0.22, 0, "#9a7440 r0.95", sides=14)]
    return prop(parts, script=S + "sabrage", merge=True)


def tasting():
    y = 0.78
    parts = [b(1.74, 0.03, 0.66, 0, y - 0.03, 0, LINEN, r=0.012), b(1.74, 0.5, 0.012, 0, y - 0.51, 0.325, LINEN), b(0.012, 0.42, 0.65, -0.865, y - 0.43, 0, LINEN), b(0.012, 0.42, 0.65, 0.865, y - 0.43, 0, LINEN), b(1.66, 0.05, 0.6, 0, y - 0.08, 0, OAK_DARK)]
    parts += [b(0.07, y - 0.05, 0.07, x, 0, z, OAK_DARK) for x in (-0.75, 0.75) for z in (-0.22, 0.22)] + [hit(1.74, y, 0.66, 0, 0, 0)]
    # The map's frame, the paper for notes and a crachoir, for those who spit.
    parts += [b(0.92, 0.92, 0.012, 0, 0.99, -0.348, OLD)]
    for i in (-1, 1):
        parts += [b(0.05, 0.94, 0.03, i * 0.445, 0.98, -0.34, OLD, r=0.01), b(0.94, 0.05, 0.03, 0, 1.45 - 0.025 + i * 0.445, -0.34, OLD, r=0.01)]
    parts += [tube(bend([-0.47, 1.6, -0.33], [-0.5, 1.88, -0.33], [-0.3, 2.0, -0.33], [0, 1.96, -0.33], [0.3, 2.0, -0.33], [0.5, 1.88, -0.33], [0.47, 1.6, -0.33]), 0.016, GILT, sides=6)]
    parts += [b(0.35, 0.56, 0.008, 0.68, 1.27, -0.342, "#f0e6cc r0.9"), b(0.12, 0.03, 0.014, 0.68, 1.815, -0.337, GILT, r=0.005)]
    parts += [lathe([[0, 0], [0.05, 0], [0.03, 0.02], [0.06, 0.08], [0.085, 0.15], [0.09, 0.155], [0.075, 0.15], [0.04, 0.07], [0, 0.06]], 0.66, y, 0.02, SILVER, sides=20), b(0.2, 0.012, 0.14, -0.68, y, -0.05, LINEN, r=0.005, turn=[0, 12, 0]), b(0.18, 0.012, 0.12, -0.68, y + 0.012, -0.05, LINEN, r=0.005, turn=[0, 4, 0])]
    return prop(parts, script=S + "tasting", merge=True)


def decanting():
    y = 0.92
    parts = upright(0.32, 0.88) + [lathe([[0, 0], [0.46, 0], [0.475, 0.012], [0.465, 0.04], [0, 0.04]], 0, y - 0.04, 0, OLD, sides=30), hit(0.66, y, 0.66, 0, 0, 0), hit(0.92, 0.04, 0.92, 0, y - 0.04, 0)]
    for x in (-0.2, -0.07): # The cradle that the old bottle lies in.
        parts += [tube(bend([x, y + 0.005, 0.04], [x + 0.02, y + 0.12, 0.04], [x, 1.14 + (x + 0.2) * 0.17, 0.04]), 0.006, GILT, sides=6), tube([[x, 1.19 + (x + 0.2) * 0.17, -0.005], [x, 1.143 + (x + 0.2) * 0.17, 0.02], [x, 1.143 + (x + 0.2) * 0.17, 0.06], [x, 1.19 + (x + 0.2) * 0.17, 0.085]], 0.005, GILT, sides=6)]
    parts += [lathe([[0, 0], [0.05, 0], [0.055, 0.006], [0, 0.008]], -0.135, y, 0.04, GILT, sides=16), b(0.2, 0.006, 0.13, 0.27, y, 0.2, LINEN, turn=[0, -20, 0]), cyl(0.022, 0.045, 0.24, y + 0.006, 0.18, CORK, turn=[0, 0, 80])]
    return prop(parts, script=S + "decanting", merge=True)


def niche():
    parts = [s(1.24, 0.82, 0.5, 0, 0, 0, BRICK), s(0.2, 1.04, 0.5, -0.52, 0.82, 0, BRICK), s(0.2, 1.04, 0.5, 0.52, 0.82, 0, BRICK), s(1.24, 0.42, 0.5, 0, 1.8, 0, BRICK), s(0.84, 1.0, 0.04, 0, 0.82, -0.22, BRICK)]
    parts += [b(1.32, 0.08, 0.56, 0, 2.2, 0, STONE, r=0.02), s(0.84, 0.1, 0.42, 0, 0.82, -0.02, STONE), b(0.5, 0.012, 0.3, 0.05, 0.92, 0, VELVET_, r=0.004)]
    parts += [tube(bend([-0.42, 0.84, 0.255], [-0.45, 1.3, 0.255], [-0.4, 1.8, 0.255], [0, 1.94, 0.255], [0.4, 1.8, 0.255], [0.45, 1.3, 0.255], [0.42, 0.84, 0.255]), 0.028, STONE, sides=8)]
    return prop(parts, script=S + "grille", merge=True)


def lectern():
    return prop([s(0.52, 0.04, 0.44, 0, 1.0, 0, OLD, r=0.01), b(0.44, 0.1, 0.36, 0, 0.9, 0, OLD), *[tube(bend([x, 0.92, z], [x * 0.7, 0.6, z * 0.6], [x * 0.8, 0.25, z * 0.7], [x * 1.1, 0, z * 1.2]), 0.02, OLD, sides=8) for x in (-0.18, 0.18) for z in (-0.14, 0.14)], b(0.28, 0.03, 0.36, 0, 1.04, 0, "#5a1c22 r0.6", r=0.005), hit(0.46, 1.0, 0.38, 0, 0, 0)], merge=True)


def tube_():
    """The speaking tube, on a pier: a brass pipe from the vault down to a mouthpiece."""
    parts = [tube(bend([0, 1.42, 0.07], [0, 1.4, 0.05], [0, 1.6, 0.035], [0.02, 2.0, 0.035], [0, 2.45, 0.035]), 0.016, GILT, sides=8)]
    parts += [lathe([[0.016, 0], [0.018, 0.02], [0.034, 0.05], [0.036, 0.052], [0.028, 0.05], [0, 0.02]], 0, 1.4, 0.09, GILT, sides=18, turn=[90, 0, 0]), b(0.12, 0.05, 0.01, 0, 1.27, 0.006, GILT, r=0.004)]
    parts += [b(0.06, 0.02, 0.05, 0, y, 0.02, GILT, r=0.005) for y in (1.55, 2.1)]
    return prop(parts, script=S + "lucien", merge=True)


def stool():
    parts = [cyl(0.34, 0.035, 0, 0.44, 0, OLD)] + [tube([[0.1 * x, 0.44, 0.1 * z], [0.15 * x, 0, 0.15 * z]], 0.016, OAK_DARK, sides=6) for x in (-1, 1) for z in (-1, 1)]
    return prop([*parts, hit(0.32, 0.47, 0.32, 0, 0, 0)], merge=True, seats=[{"at": [0, 0.475, 0], "size": [0.4, 0.75, 0.4]}])


def corks():
    parts = [lathe([[0, 0], [0.17, 0], [0.2, 0.3], [0.21, 0.31], [0.19, 0.3], [0.18, 0.24], [0, 0.24]], 0, 0, 0, "#8a6636 r0.95", sides=18), hit(0.36, 0.3, 0.36, 0, 0, 0)]
    for i in range(38):
        a, r = i * 2.4, 0.165 * math.sqrt((i % 19) / 19)
        parts.append(b(0.045, 0.022, 0.022, r * math.cos(a), 0.235 + 0.02 * (i // 19) + 0.02 * (1 - r / 0.17), r * math.sin(a), CORK if i % 3 else "#8a5a3a r0.95", r=0.008, turn=[0, i * 53, i * 29 % 60 - 30]))
    return prop(parts, script=S + "remark", merge=True)


def crate():
    parts = [b(0.6, 0.02, 0.4, 0, 0, 0, OAK)] + [b(0.6, 0.09, 0.02, 0, 0.01 + i * 0.1, z, OAK) for i in range(3) for z in (-0.19, 0.19)] + [b(0.02, 0.09, 0.38, x, 0.01 + i * 0.1, 0, OAK) for i in range(3) for x in (-0.29, 0.29)]
    parts += [b(0.55, 0.16, 0.35, 0, 0.02, 0, "#b89a56 r1", r=0.03)] + [lathe([[0, 0], [0.04, 0], [0.043, 0.01], [0.043, 0.15], [0.017, 0.23], [0.017, 0.29], [0, 0.3]], x, 0.12, z, "#26402a r0.3", sides=10, turn=[10 * i, 0, 14 - 9 * i]) for i, (x, z) in enumerate(((-0.18, -0.08), (-0.05, 0.09), (0.12, -0.06), (0.2, 0.1)))]
    return prop([*parts, hit(0.6, 0.31, 0.4, 0, 0, 0)], merge=True)


# --- The office

def desk():
    y = 0.76
    parts = [s(1.38, 0.04, 0.68, 0, 0.72, 0, WOOD, r=0.01), b(1.34, 0.42, 0.02, 0, y, -0.33, WOOD), s(1.38, 0.03, 0.26, 0, 1.19, -0.21, WOOD, r=0.01), b(1.4, 0.05, 0.02, 0, 1.22, -0.33, GILT, r=0.008)]
    for x in (-0.5, 0.5):
        parts += [s(0.36, 0.72, 0.62, x, 0, 0, WOOD), b(0.39, 0.06, 0.66, x, 0, 0, WOOD, r=0.01)]
    side = [[0.34, 0], [-0.34, 0]] + [[-(-0.1 + 0.44 * math.cos(math.radians(a))), 0.03 + 0.41 * math.sin(math.radians(a))] for a in range(0, 91, 10)] + [[0.34, 0.44]]
    parts += [prism(side, 0.03, x, y, 0, WOOD, turn=[0, 90, 0]) for x in (-0.672, 0.672)]
    # Pigeonholes with a night's papers.
    parts += [b(1.28, 0.012, 0.15, 0, y + 0.03 + i * 0.12, -0.215, WOOD) for i in range(4)] + [b(0.012, 0.36, 0.15, -0.63 + i * 0.158, y + 0.03, -0.215, WOOD) for i in range(9)]
    parts += [b(0.11, 0.05 + 0.04 * (i % 2), 0.1, -0.55 + (i % 8) * 0.158, y + 0.042 + (i // 8) * 0.12, -0.2, ("#efe6cf r0.9", "#d9ceb0 r0.9", "#1f6468 r0.8", "#e8c9a4 r0.9")[i * 5 % 4]) for i in range(24) if i % 5]
    parts += [lathe([[0, 0], [0.03, 0], [0.032, 0.03], [0.014, 0.04], [0.015, 0.05], [0, 0.05]], 0.42, y, 0.0, "#1c3a4a r0.1", sides=14), tube([[0.42, y + 0.04, 0], [0.46, y + 0.2, -0.03]], 0.003, "#efe6cf r0.8", sides=5), b(0.5, 0.006, 0.34, -0.02, y, 0.1, "#1f4a3c r0.9", r=0.002)]
    return prop([*parts, hit(1.36, 0.42, 0.2, 0, y, -0.23)], script=S + "desk", merge=True)


def press():
    parts = [s(0.84, 0.05, 0.62, 0, 0.84, 0, WOOD, r=0.012), b(0.78, 0.06, 0.56, 0, 0.78, 0, OAK_DARK)]
    for x in (-0.36, 0.36): # The stand is a cabinet of type.
        parts.append(b(0.05, 0.8, 0.54, x, 0, 0, WOOD))
    parts += [b(0.68, 0.055, 0.5, 0, 0.12 + i * 0.075, 0.0, OAK) for i in range(8)] + [b(0.09, 0.02, 0.012, x, 0.137 + i * 0.075, 0.256, GILT, r=0.004) for i in range(8) for x in (-0.17, 0.17)]
    parts += [b(0.28, 0.03, 0.33, 0, 0.975, 0.195, IRON, r=0.006, turn=[20, 0, 0]), b(0.34, 0.03, 0.4, 0, 0.89, 0.04, IRON, r=0.01)]
    for i in (-1, 1): # Cast sides that curl over, and the wheel.
        parts += [tube(bend([i * 0.17, 0.89, 0.2], [i * 0.17, 0.98, 0.1], [i * 0.17, 1.12, -0.03], [i * 0.17, 1.2, -0.13], [i * 0.17, 1.1, -0.2], [i * 0.17, 0.9, -0.16]), 0.02, IRON, sides=8), tube(bend([i * 0.185, 0.93, 0.1], [i * 0.185, 1.02, 0.02], [i * 0.185, 1.0, -0.08], [i * 0.185, 0.95, -0.05]), 0.007, GILT, sides=6)]
    ring = [[-0.27, 1.06 + 0.15 * math.sin(k * math.pi / 10), -0.08 + 0.15 * math.cos(k * math.pi / 10)] for k in range(21)]
    parts += [tube(ring, 0.014, IRON, sides=8), tube([[-0.28, 1.06, -0.08], [0.26, 1.06, -0.08]], 0.012, STEEL)] + [tube(bend([-0.27, 1.06, -0.08], [-0.27, 1.06 + 0.08 * math.sin(a + 0.4), -0.08 + 0.08 * math.cos(a + 0.4)], [-0.27, 1.06 + 0.15 * math.sin(a), -0.08 + 0.15 * math.cos(a)]), 0.008, IRON, sides=5) for a in (k * math.pi / 2.5 for k in range(5))]
    parts += [cyl(0.13, 0.012, -0.3, 0.89, 0.18, BLACK), cyl(0.07, 0.05, 0.33, 0.89, -0.16, "#14565c r0.3")]
    parts += [tube(bend([-0.52, 2.08, -0.29], [0, 2.02, -0.295], [0.52, 2.08, -0.29]), 0.003, "#cbb892 r1", sides=5), *[lathe([[0, 0], [0.014, 0], [0.01, 0.02], [0, 0.022]], x, 2.075, -0.305, GILT, sides=10, turn=[90, 0, 0]) for x in (-0.52, 0.52)]]
    return prop([*parts, hit(0.8, 0.84, 0.58, 0, 0, 0)], script=S + "press", merge=True)


def clock():
    parts = [b(0.34, 0.92, 0.012, 0, -0.42, 0.006, "#2a1a12 r0.8"), b(0.03, 0.62, 0.075, -0.145, -0.33, 0.04, WOOD_), b(0.03, 0.62, 0.075, 0.145, -0.33, 0.04, WOOD_), b(0.34, 0.04, 0.09, 0, -0.35, 0.045, WOOD_, r=0.01), b(0.32, 0.03, 0.08, 0, 0.115, 0.04, WOOD_, r=0.008)]
    parts += [lathe([[0, 0], [0.165, 0], [0.17, 0.02], [0.155, 0.06], [0.13, 0.068], [0, 0.066]], 0, 0.27, 0.036, WOOD_, sides=30, turn=[90, 0, 0])]
    parts += [tube(bend([i * 0.15, -0.36, 0.05], [i * 0.2, -0.2, 0.05], [i * 0.165, 0.05, 0.05], [i * 0.2, 0.3, 0.05], [i * 0.12, 0.5, 0.05], [0, 0.53, 0.05]), 0.014, GILT, sides=6) for i in (-1, 1)]
    parts += [b(0.035, 0.1, 0.014, 0.03 * i, 0.49 - 0.01 * abs(i), 0.06, GILT, r=0.005, turn=[0, 0, -20 * i]) for i in (-1, 0, 1)]
    return prop(parts, script=S + "clock", merge=True)


def lockers():
    n, w = 7, 0.36
    wide = n * w
    parts = [b(wide, 1.7, 0.02, 0, 0.12, -0.215, PEACOCK), b(wide + 0.03, 0.03, 0.47, 0, 1.8, 0, PEACOCK, r=0.008), b(wide + 0.02, 0.12, 0.44, 0, 0, 0, "#0f4247 r0.5"), b(wide, 0.02, 0.42, 0, 0.12, 0, "#0f4247 r0.5"), hit(wide, 1.82, 0.4, 0, 0, -0.02)]
    parts += [b(0.02, 1.7, 0.42, (i - n / 2) * w, 0.12, 0, PEACOCK) for i in range(n + 1)] + [b(wide, 0.012, 0.4, 0, 1.68, 0, "#0f4247 r0.5")]
    parts += [b(0.34, 0.12, 0.26, -0.9, 1.83, 0, "#7a5230 r0.8", r=0.02), lathe([[0, 0], [0.12, 0], [0.125, 0.09], [0.16, 0.14], [0.15, 0.2], [0, 0.22]], 0.5, 1.83, 0, "#f6f2e6 r0.95", sides=20)]
    return prop(parts, script=S + "lockers", merge=True)


def bookcase():
    parts = [s(1.3, 0.94, 0.58, 0, 0, 0.09, WOOD), b(1.36, 0.035, 0.64, 0, 0.945, 0.1, WOOD, r=0.012), s(1.3, 1.12, 0.02, 0, 0.97, -0.19, WOOD), *[s(0.03, 1.12, 0.3, x, 0.97, -0.05, WOOD) for x in (-0.635, 0.635)], b(1.4, 0.06, 0.38, 0, 2.08, -0.03, WOOD, r=0.02)]
    parts += [b(1.24, 0.025, 0.28, 0, y, -0.05, WOOD) for y in (1.105, 1.44, 1.77)]
    for y, low in ((1.465, 0.2), (1.795, 0.18)): # Everybody else's books.
        x = -0.6
        while x < 0.52:
            w, h = dice.uniform(0.025, 0.06), dice.uniform(low, low + 0.07)
            parts.append(b(w - 0.002, h, 0.17, x + w / 2, y, -0.05, dice.choice(["#5a1c22 r0.7", "#3a4a2c r0.7", "#4b2440 r0.7", "#7a5a30 r0.7", "#2a3350 r0.7", "#8a7a5a r0.8"]), r=0.005))
            x += w
    front = 0.385 # Below, panels with a stem carved in each.
    for x in (-0.32, 0.32):
        parts += [b(0.56, 0.72, 0.012, x, 0.13, front, WOOD, r=0.005), tube(bend([x - 0.2, 0.2, front + 0.01], [x - 0.22, 0.5, front + 0.01], [x, 0.78, front + 0.01], [x + 0.18, 0.62, front + 0.01], [x + 0.05, 0.5, front + 0.01]), 0.01, GILT, sides=5)]
    return prop(parts, script=S + "guide", merge=True)


def stove():
    parts = [b(0.44, 0.7, 0.4, 0, 0.14, 0, IRON, r=0.03), b(0.5, 0.03, 0.5, 0, 0.82, 0, IRON, r=0.01), b(0.48, 0.04, 0.46, 0, 0.12, 0, IRON, r=0.012), b(0.27, 0.25, 0.006, 0, 0.295, 0.199, "#0c0a09 r1"), hit(0.48, 0.85, 0.44, 0, 0, 0)]
    parts += [b(0.32, 0.03, 0.03, 0, 0.265, 0.212, IRON, r=0.005), b(0.32, 0.03, 0.03, 0, 0.545, 0.212, IRON, r=0.005), b(0.2, 0.05, 0.02, 0, 0.18, 0.205, IRON, r=0.005)]
    parts += [tube(bend([x, 0.14, z], [x * 1.25, 0.08, z * 1.25], [x * 1.1, 0, z * 1.1]), 0.02, IRON, sides=6) for x in (-0.19, 0.19) for z in (-0.17, 0.17)]
    parts += [tube([[0.12, 0.84, -0.12], [0.12, 2.3, -0.12], [0.12, 2.42, -0.16], [0.12, 2.46, -0.32]], 0.06, IRON, sides=12), lathe([[0.062, 0], [0.09, 0.004], [0.085, 0.03], [0.062, 0.03]], 0.12, 0.85, -0.12, GILT, sides=16)]
    parts += [tube(bend([i * 0.21, 0.6, 0.206], [i * 0.12, 0.78, 0.206], [i * 0.04, 0.7, 0.206], [i * 0.1, 0.63, 0.206]), 0.007, GILT, sides=5) for i in (-1, 1)]
    return prop(parts, script=S + "stove", merge=True)


def staff_table():
    parts = [s(2.2, 0.05, 0.8, 0, 0.71, 0, OAK, r=0.012), b(2.0, 0.08, 0.62, 0, 0.63, 0, OAK_DARK)] + [tube(bend([x, 0.68, z], [x * 0.97, 0.4, z * 0.85], [x * 1.0, 0, z * 1.05]), 0.035, OAK_DARK, sides=8) for x in (-0.92, 0.92) for z in (-0.28, 0.28)]
    parts += [hit(2.0, 0.7, 0.62, 0, 0, 0), b(0.42, 0.02, 0.24, 0.55, 0.76, 0.12, OAK_DARK, r=0.008, turn=[0, 14, 0]), sph(0.3, 0.13, 0.13, 0.52, 0.775, 0.13, "#b07a3c r0.85"), b(0.24, 0.002, 0.018, 0.72, 0.782, 0.06, STEEL, turn=[0, 30, 0])]
    parts += [lathe([[0, 0], [0.07, 0], [0.085, 0.06], [0.05, 0.16], [0.055, 0.2], [0.048, 0.2], [0.04, 0.16], [0, 0.03]], 0.0, 0.76, -0.12, "#1f6468 r0.25", sides=20), lathe([[0, 0], [0.09, 0.01], [0.13, 0.06], [0.125, 0.06], [0.08, 0.016], [0, 0.012]], -0.2, 0.76, 0.16, CHINA, sides=20)] + [sph(0.075, 0.07, 0.075, -0.2 + x, 0.775, 0.16 + z, c, sides=12) for x, z, c in ((-0.04, 0.02, "#a02a20 r0.4"), (0.04, 0.03, "#8a9a30 r0.4"), (0.0, -0.04, "#a8481e r0.4"))]
    return prop(parts, merge=True)


def bench():
    parts = [s(2.0, 0.045, 0.3, 0, 0.41, 0, OAK, r=0.012)] + [b(0.05, 0.41, 0.26, x, 0, 0, OAK_DARK) for x in (-0.85, 0.85)] + [b(1.7, 0.06, 0.03, 0, 0.16, 0, OAK_DARK)]
    return prop([*parts, hit(1.9, 0.4, 0.26, 0, 0, 0)], merge=True, seats=[{"at": [x, 0.46, 0], "size": [0.56, 0.8, 0.34]} for x in (-0.62, 0, 0.62)])


def cot():
    parts = [b(2.0, 0.05, 0.78, 0, 0.26, 0, IRON), b(1.94, 0.15, 0.76, 0, 0.31, 0, "#e6dcc4 r0.95", r=0.05), b(1.45, 0.05, 0.82, 0.24, 0.43, 0, PEACOCK, r=0.02), b(0.42, 0.1, 0.6, -0.74, 0.45, 0, LINEN, r=0.045), b(0.05, 0.02, 0.82, -0.46, 0.475, 0, LINEN, r=0.008)]
    for x, h in ((-1.0, 0.95), (1.0, 0.75)):
        parts += [tube(bend([x, 0, -0.36], [x, h * 0.6, -0.38], [x, h, -0.2], [x, h * 0.94, 0], [x, h, 0.2], [x, h * 0.6, 0.38], [x, 0, 0.36]), 0.016, IRON, sides=8), tube(bend([x, 0.3, -0.2], [x, h * 0.7, -0.08], [x, h * 0.92, 0]), 0.009, IRON, sides=6), tube(bend([x, 0.3, 0.2], [x, h * 0.7, 0.08], [x, h * 0.92, 0]), 0.009, IRON, sides=6)]
    return prop([*parts, hit(2.0, 0.46, 0.78, 0, 0, 0)], script=S + "remark", merge=True, seats=[{"at": [x, 0.49, 0.18], "size": [0.6, 0.8, 0.5]} for x in (0.0, 0.62)])


def key_cabinet():
    parts = [b(0.5, 0.62, 0.012, 0, -0.31, 0.006, "#5a3a22 r0.8"), *[b(0.02, 0.62, 0.13, x, -0.31, 0.065, WOOD_) for x in (-0.24, 0.24)], *[b(0.5, 0.02, 0.13, 0, y, 0.065, WOOD_) for y in (-0.31, 0.29)]]
    for i in range(10):
        x, y = -0.17 + (i % 5) * 0.085, 0.2 - (i // 5) * 0.2
        parts += [tube([[x, y, 0.012], [x, y - 0.004, 0.03], [x, y + 0.01, 0.036]], 0.0025, GILT, sides=5)]
        if i != 7:
            parts += [lathe([[0.007, 0], [0.012, 0.0], [0.012, 0.003], [0.007, 0.003]], x, y - 0.015, 0.03, STEEL, sides=10, turn=[90, 0, 0]), b(0.005, 0.055, 0.004, x, y - 0.078, 0.03, STEEL), b(0.014, 0.012, 0.003, x + 0.007, y - 0.076, 0.03, STEEL), b(0.024, 0.036, 0.002, x - 0.012, y - 0.06, 0.036, "#e4d8bb r0.9", turn=[0, 0, 12])]
    return prop(parts, script="hinged", merge=True)


def corkboard(w, h, mat=CORK):
    """A board on the wall. The origin is at its middle."""
    parts = [b(w, h, 0.012, 0, -h / 2, 0.006, mat)]
    for i in (-1, 1):
        parts += [b(0.04, h + 0.06, 0.028, i * (w / 2), -h / 2 - 0.03, 0.014, WOOD_, r=0.008), b(w + 0.06, 0.04, 0.028, 0, i * h / 2 - 0.02, 0.014, WOOD_, r=0.008)]
    return parts


def notices():
    return prop(corkboard(1.15, 0.8) + [b(0.16, 0.11, 0.002, 0.42, 0.14, 0.014, "#cfe0dc r0.9", turn=[0, 0, 6]), b(0.12, 0.16, 0.002, 0.44, -0.24, 0.014, "#f1e2b0 r0.9", turn=[0, 0, -5]), sph(0.014, 0.014, 0.014, 0.42, 0.23, 0.018, "#8e1f3a r0.3", sides=8), sph(0.014, 0.014, 0.014, 0.44, -0.1, 0.018, "#1f6468 r0.3", sides=8)], merge=True)


def star_frame():
    parts = [b(0.86, 0.36, 0.014, 0, -0.18, 0.007, "#123c40 r0.7")]
    for i in (-1, 1):
        parts += [tube(bend([i * 0.44, -0.2, 0.015], [i * 0.47, 0, 0.02], [i * 0.42, 0.19, 0.02], [i * 0.2, 0.24, 0.02], [0, 0.21, 0.02]), 0.018, GILT, sides=6), tube(bend([i * 0.44, 0.0, 0.015], [i * 0.45, -0.15, 0.02], [i * 0.3, -0.22, 0.02], [0, -0.2, 0.02]), 0.014, GILT, sides=6)]
    parts.append(b(0.24, 0.3, 0.004, 0.24, -0.15, 0.015, "#0c2a2d r0.9"))
    return prop(parts, script=S + "star", merge=True)


def pendant():
    """Hangs from the ceiling at the origin."""
    return prop([lathe([[0, 0], [0.05, 0], [0.02, 0.05], [0, 0.05]], 0, -0.05, 0, GILT, sides=14), tube([[0, -0.98, 0], [0, -0.03, 0]], 0.006, GILT, sides=6), lathe([[0.2, 0], [0.205, 0.01], [0.17, 0.07], [0.09, 0.13], [0.03, 0.17], [0.03, 0.18], [0, 0.18]], 0, -1.18, 0, "#1f6468 r0.35", sides=28), lathe([[0, 0.178], [0.085, 0.127], [0.165, 0.068], [0.198, 0.0]], 0, -1.182, 0, "#f3e2bc r0.5 g0.5", sides=28)], script=S + "lamp", merge=True)


def drapes():
    parts = [tube(bend([-1.3, 3.0, 0.1], [0, 2.98, 0.12], [1.3, 3.0, 0.1]), 0.018, GILT, sides=8)]
    for i in (-1, 1):
        for k in range(5):
            x = i * (1.0 + k * 0.055)
            parts.append(tube(bend([x, 2.98, 0.1 + 0.03 * (k % 2)], [x + i * 0.04, 1.9, 0.09 + 0.03 * (k % 2)], [i * 1.2 + (x - i * 1.1) * 0.4, 1.15, 0.1], [x + i * 0.03, 0.62, 0.09 + 0.03 * (k % 2)]), 0.045, PLUM, sides=8))
        parts.append(b(0.2, 0.05, 0.12, i * 1.2, 1.13, 0.1, GILT, r=0.02))
    return prop(parts, merge=True)


def plinth():
    """A course of stone along the foot of the cellar's walls. It hides the baseboard. From the middle of the cellar."""
    ends = [(-5.85, -4.85, 5.84, -4.85), (-5.85, -4.85, -5.85, 4.9), (5.84, -4.85, 5.84, -0.05), (5.84, 1.05, 5.84, 4.9), (-5.85, 4.9, -0.475, 4.9), (0.475, 4.9, 5.84, 4.9)]
    return prop([b(max(c - a, 0.06), 0.13, max(d - e, 0.06), (a + c) / 2, 0, (e + d) / 2, STONE) for a, e, c, d in ends], merge=True)


def panel(w):
    """The office's paneling: as in the dining rooms, but plainer, with a rail for pictures high above."""
    parts = [b(w, 0.95, 0.02, 0, 0, 0, WOOD), b(w, 0.05, 0.05, 0, 0.95, 0.012, WOOD, r=0.012), b(w, 0.14, 0.035, 0, 0, 0.008, WOOD), b(w, 0.045, 0.035, 0, 2.95, 0.004, WOOD), b(w * 0.88, 0.02, 0.014, 0, 0.19, 0.014, WOOD)]
    parts += [tube(bend([i * w * 0.44, 0.2, 0.016], [i * w * 0.46, 0.52, 0.016], [i * w * 0.4, 0.8, 0.016], [i * w * 0.2, 0.86, 0.016], [0, 0.76, 0.016], steps=4), 0.012, WOOD, sides=5) for i in (-1, 1)]
    return prop(parts, merge=True)


def low_panel():
    """Under the window."""
    return prop([b(2.1, 0.4, 0.02, 0, 0, 0, WOOD), b(2.1, 0.03, 0.045, 0, 0.4, 0.01, WOOD), b(2.1, 0.14, 0.035, 0, 0, 0.008, WOOD)], merge=True)


def pan(r, h, x, y, z, handle=True, turn=None):
    """A copper pan. Turned, it hangs with its bottom to the room and its handle up."""
    outline = [[0, 0], [r * 0.94, 0], [r, 0.012], [r, h], [r + 0.006, h + 0.004], [r - 0.006, h + 0.002], [r - 0.008, 0.014], [0, 0.01]]
    if turn:
        return [lathe(outline, x, y - h / 2, z, COPPER, sides=20, turn=[-90, 0, 0]), tube([[x, y + r - 0.01, z - h / 2 + 0.02], [x, y + r + 0.05, z - h / 2 + 0.008], [x, y + r + 0.16, z - h / 2 + 0.008]], 0.009, IRON, sides=6)]
    return [lathe(outline, x, y, z, COPPER, sides=20)] + ([tube([[x + r - 0.005, y + h * 0.75, z], [x + r + 0.05, y + h * 0.85, z], [x + r + 0.17, y + h * 0.95, z]], 0.009, IRON, sides=6)] if handle else [])


def cook_shelf():
    """A low bookcase of cookbooks, with the copper that is too good to use on it."""
    w, h = 1.8, 0.86
    parts = [s(w, 0.035, 0.36, 0, h, 0, WOOD, r=0.012), b(w - 0.04, h, 0.015, 0, 0, -0.16, WOOD), b(w, 0.08, 0.3, 0, 0, 0, WOOD), b(w - 0.04, 0.025, 0.3, 0, 0.44, 0, WOOD), *[b(0.035, h, 0.33, x, 0, 0, WOOD) for x in (-0.882, 0, 0.882)], hit(w, h, 0.33, 0, 0, 0)]
    for low in (0.08, 0.465):
        for side in (-1, 1):
            x, end = (-0.86, -0.02) if side < 0 else (0.02, 0.86)
            end -= dice.uniform(0.02, 0.16) # A gap where somebody took one.
            while True:
                thick, tall = dice.uniform(0.022, 0.055), dice.uniform(0.21, 0.32)
                if x + thick > end:
                    break
                parts.append(b(thick - 0.002, tall, 0.2, x + thick / 2, low, 0.02, dice.choice(["#5a1c22 r0.7", "#3a4a2c r0.7", "#8f8260 r0.8", "#7a5a30 r0.7", "#14565c r0.6", "#4b2440 r0.7", "#d9ceb0 r0.9"])))
                if thick > 0.035:
                    parts.append(b(thick - 0.001, 0.012, 0.202, x + thick / 2, low + tall * 0.75, 0.02, GILT))
                x += thick
    top = h + 0.035
    parts += pan(0.13, 0.13, -0.66, top, 0) + pan(0.1, 0.1, -0.3, top, 0.03) + pan(0.16, 0.2, 0.62, top, 0, handle=False)
    parts += [tube(bend([0.62 + i * 0.158, top + 0.12, -0.03], [0.62 + i * 0.2, top + 0.14, -0.02], [0.62 + i * 0.2, top + 0.14, 0.02], [0.62 + i * 0.158, top + 0.12, 0.03], steps=3), 0.007, GILT, sides=5) for i in (-1, 1)]
    parts += [lathe([[0, 0], [0.166, 0], [0.166, 0.008], [0.03, 0.03], [0.012, 0.05], [0.02, 0.07], [0, 0.078]], 0.62, top + 0.202, 0, COPPER, sides=20)]
    parts += [b(0.24, 0.035, 0.18, 0.18, top, 0, "#5a1c22 r0.7", turn=[0, 12, 0]), b(0.2, 0.03, 0.16, 0.18, top + 0.035, 0, "#d9ceb0 r0.9", turn=[0, -8, 0]), lathe([[0, 0], [0.05, 0], [0.055, 0.09], [0.05, 0.09], [0.045, 0.01], [0, 0.01]], 0.19, top + 0.065, 0, CHINA, sides=14)]
    parts += [tube([[0.19 + 0.012 * i, top + 0.08, 0], [0.19 + 0.035 * i, top + 0.28, 0.01 * i]], 0.005, OAK, sides=5) for i in (-1, 0, 1)] + [sph(0.045, 0.06, 0.018, 0.19 + 0.037 * i, top + 0.26, 0.01 * i, OAK, sides=8) for i in (-1, 0, 1)]
    return prop(parts, script=S + "remark", merge=True)


def copper_rail():
    """A shelf of jars over a brass rail, with pans hung on it by size. The origin is on the wall."""
    parts = [b(0.98, 0.03, 0.2, 0, 0.3, 0.1, WOOD), b(0.98, 0.1, 0.02, 0, 0.2, 0.01, WOOD), tube([[-0.47, 0.2, 0.07], [0.47, 0.2, 0.07]], 0.008, GILT, sides=8)]
    parts += [tube(bend([x, 0.05, 0.01], [x, 0.12, 0.04], [x, 0.24, 0.1], [x, 0.3, 0.17], steps=3), 0.011, GILT, sides=6) for x in (-0.46, 0.46)]
    for x, r in ((-0.34, 0.11), (-0.1, 0.09), (0.11, 0.075), (0.28, 0.06), (0.41, 0.045)):
        parts += pan(r, 0.07, x, 0.03 - r, 0.075, turn=True)
    for i, (color, tall) in enumerate((("#8a3a1c r0.9", 0.13), ("#d8c48a r0.9", 0.16), ("#3a2a1c r0.9", 0.13), ("#7a7a3a r0.9", 0.15), ("#e8e0cc r0.9", 0.12))):
        x = -0.38 + i * 0.19
        parts += [cyl(0.095, tall * 0.7, x, 0.335, 0.1, color), lathe([[0.052, 0], [0.054, 0.01], [0.054, tall], [0.04, tall + 0.015]], x, 0.332, 0.1, GLASS, sides=12), cyl(0.085, 0.025, x, 0.345 + tall, 0.1, CORK)]
    return prop(parts, script=S + "remark", merge=True)


def armchair():
    """Worn velvet in a wooden shell, for whoever is on a break."""
    parts = [b(0.6, 0.12, 0.62, 0, 0.22, 0, WOOD_, r=0.03), b(0.54, 0.15, 0.58, 0, 0.32, 0.03, VELVET_, r=0.055), b(0.56, 0.62, 0.13, 0, 0.42, -0.27, VELVET_, r=0.055, turn=[-9, 0, 0])]
    parts += [tube(bend([-0.31, 0.4, -0.27], [-0.32, 0.8, -0.33], [-0.2, 1.06, -0.37], [0, 1.13, -0.38], [0.2, 1.06, -0.37], [0.32, 0.8, -0.33], [0.31, 0.4, -0.27], steps=5), 0.028, WOOD_, sides=8)]
    for i in (-1, 1):
        parts += [b(0.09, 0.3, 0.56, i * 0.32, 0.3, 0.0, VELVET_, r=0.04), tube(bend([i * 0.33, 0.62, -0.3], [i * 0.34, 0.63, 0.1], [i * 0.33, 0.58, 0.3], [i * 0.3, 0.3, 0.29], [i * 0.33, 0, 0.32], steps=5), 0.024, WOOD_, sides=8), tube(bend([i * 0.27, 0.25, -0.26], [i * 0.3, 0, -0.34], steps=4), 0.022, WOOD_, sides=6)]
    return prop([*parts, hit(0.7, 0.46, 0.62, 0, 0, 0), hit(0.6, 0.6, 0.12, 0, 0.46, -0.3)], merge=True, lods=True, seats=[{"at": [0, 0.48, 0.06], "size": [0.54, 1.0, 0.5]}])


def side_table():
    """A little table with a game of dominoes on it, one of them still to play."""
    parts = [lathe([[0, 0], [0.25, 0], [0.262, 0.012], [0.25, 0.026], [0, 0.026]], 0, 0.53, 0, WOOD_, sides=24), cyl(0.3, 0.03, 0, 0.2, 0, WOOD_), hit(0.42, 0.55, 0.42, 0, 0, 0)]
    parts += [tube(bend([0.08 * math.cos(a), 0.54, 0.08 * math.sin(a)], [0.17 * math.cos(a), 0.4, 0.17 * math.sin(a)], [0.12 * math.cos(a), 0.2, 0.12 * math.sin(a)], [0.21 * math.cos(a), 0, 0.21 * math.sin(a)], steps=4), 0.014, WOOD_, sides=6) for a in (0.4, 0.4 + math.tau / 3, 0.4 + math.tau * 2 / 3)]
    for i, (x, z, turn) in enumerate(((-0.13, -0.06, 0), (-0.075, -0.06, 0), (-0.02, -0.06, 0), (0.02, -0.035, 90), (0.02, 0.02, 90), (0.055, 0.06, 0), (0.12, 0.13, 25))):
        parts += [b(0.05, 0.007, 0.025, x, 0.556, z, "#efe8d6 r0.3", turn=[0, turn, 0]), b(0.002, 0.001, 0.021, x, 0.563, z, INK, turn=[0, turn, 0])]
        parts += [b(0.005, 0.001, 0.005, x + (d if not turn else 0), 0.563, z + (d if turn else 0), INK) for d in (-0.013, 0.013) if i < 6]
    return prop(parts, script=S + "remark", merge=True)


def floor_lamp():
    """A brass stem beside the armchairs. Its shade and light are in lamp.gd."""
    parts = [lathe([[0, 0], [0.14, 0], [0.145, 0.015], [0.09, 0.03], [0.03, 0.05], [0.014, 0.1], [0, 0.1]], 0, 0, 0, GILT, sides=20), tube(bend([0, 0.05, 0], [0.015, 0.5, 0], [-0.01, 1.0, 0], [0, 1.52, 0], steps=5), 0.011, GILT, sides=8), hit(0.16, 1.4, 0.16, 0, 0, 0)]
    parts += [lathe([[0.2, 0], [0.205, 0.01], [0.16, 0.09], [0.08, 0.17], [0.045, 0.2], [0, 0.205]], 0, 1.44, 0, PLUM, sides=24), lathe([[0, 0.2], [0.075, 0.168], [0.155, 0.088], [0.198, 0.0]], 0, 1.438, 0, "#f3e2bc r0.5 g0.5", sides=24)]
    return prop(parts, script=S + "lamp", merge=True)


def round_rug():
    rings = ((1.12, PLUM), (1.04, "#c8b27a r0.95"), (0.99, "#1b5f63 r0.95"), (0.66, "#c8b27a r0.95"), (0.62, "#5a2c4e r0.95"), (0.24, "#c8b27a r0.95"), (0.2, "#1b5f63 r0.95"))
    return prop([lathe([[0, 0], [r, 0], [r, 0.003], [0, 0.003]], 0, 0.0015 * i, 0, mat, sides=36) for i, (r, mat) in enumerate(rings)], merge=True)


def picture_frame(w, h):
    """Round something that hangs on the wall. The origin is at its middle, as for a paper."""
    parts = [b(w + 0.05, h + 0.05, 0.008, 0, -h / 2 - 0.025, -0.006, INK)]
    for i in (-1, 1):
        parts += [b(0.03, h + 0.06, 0.03, i * (w / 2 + 0.015), -h / 2 - 0.03, 0.005, GILT), b(w + 0.06, 0.03, 0.03, 0, i * (h / 2 + 0.015) - 0.015, 0.005, GILT)]
    return prop(parts, merge=True)


def staff_pegs():
    """The hooks by the door. The coats are in pegs.gd."""
    parts = [b(1.16, 0.14, 0.025, 0, -0.07, 0.012, WOOD), b(1.2, 0.025, 0.16, 0, 0.09, 0.08, WOOD)]
    parts += [tube(bend([x, 0, 0.02], [x, -0.03, 0.09], [x, -0.02, 0.15], [x, 0.03, 0.17], steps=4), 0.008, GILT, sides=6) for x in (-0.48, -0.16, 0.16, 0.48)]
    parts += [b(0.36, 0.2, 0.15, -0.3, 0.115, 0.08, "#7a5230 r0.9"), b(0.37, 0.05, 0.16, -0.3, 0.29, 0.08, "#6a4526 r0.9"), lathe([[0, 0], [0.1, 0], [0.105, 0.08], [0.14, 0.13], [0.13, 0.18], [0, 0.2]], 0.3, 0.115, 0.08, "#f6f2e6 r0.95", sides=16)]
    return prop(parts, script=S + "pegs", merge=True)


def log_basket():
    parts = [lathe([[0, 0], [0.16, 0], [0.2, 0.26], [0.21, 0.27], [0.19, 0.26], [0.17, 0.12], [0, 0.12]], 0, 0, 0, "#8a6636 r0.95", sides=16), hit(0.34, 0.27, 0.34, 0, 0, 0)]
    parts += [cyl(0.07, 0.34, x, y - 0.17, z, mat, turn=[14 * x / 0.1, 0, 90 - 60 * abs(z) / 0.1]) for x, y, z, mat in ((0, 0.25, -0.05, OAK), (0.02, 0.26, 0.05, "#6f5236 r0.95"), (-0.01, 0.31, 0, OAK_DARK))]
    return prop(parts, merge=True)


def around(name, wall_, spans):
    """Paneling along a wall between its doors, in equal pieces of at most 1.35 m."""
    out = []
    for start, end in spans:
        n = math.ceil((end - start) / 1.35)
        w = (end - start) / n
        kind = f"rest_cellar_panel_{round(w * 1000)}"
        PANELS.setdefault(kind, panel(w))
        for i in range(n):
            at = start + w * (i + 0.5)
            x, z, yaw = {"N": (at, -4.9, 0), "S": (at, 1.198, 180), "W": (-19.848, at, 90), "E": (-8.102, at, -90)}[wall_]
            out.append(P(f"cellar_office_{name}_{len(out) + 1}", kind, x, z, yaw))
    return out


def plain(made):
    """Edges of a few millimeters look the same sharp, and a rounded box costs 25 times a plain one."""
    for part in made.get("boxes", []):
        if part.get("radius", 1) <= 0.008:
            del part["radius"]
    return made


PANELS = {}
PANELING = around("panel_n", "N", [(-19.85, -14.61), (-13.39, -8.1)]) + around("panel_s", "S", [(-19.85, -10.61), (-9.39, -8.1)]) + around("panel_w", "W", [(-4.9, -2.9), (-0.8, 1.2)]) + around("panel_e", "E", [(-4.9, 1.2)])
# The kitchen's tiles are on this wall, and its north wall ends 8 mm inside the room, so this covers both. Below 0 it gets no baseboard.
LINING = wall("cellar_lining_wall", [-8.13, -14.85], [-8.13, -5.1], BRICK, [gap("kitchen", 5.35, 1.1, 2.1)], thickness=0.06)
LINING["bottom"] = -0.01
WALLS = [LINING]

CHALKED = prop([], script=S + "chalk")
PROPS = {
    "rest_cellar_vault_nave": vault(4.3, 3.2), "rest_cellar_vault_north": vault(3.02, 3.12), "rest_cellar_vault_south": vault(2.6, 3.1),
    "rest_cellar_arcade": arcade(), "rest_cellar_pier": pier(), "rest_cellar_bracket": bracket(), "rest_cellar_chalk": CHALKED,
    "rest_cellar_bin": prop(bin_(4, 5), script=S + "bin", merge=True), "rest_cellar_count_bin": prop(bin_(2, 4, slate=True), script=S + "bin", merge=True),
    "rest_cellar_casks": casks(), "rest_cellar_rack": rack(), "rest_cellar_sabrage": sabrage(), "rest_cellar_tasting": tasting(), "rest_cellar_decanting": decanting(),
    "rest_cellar_niche": niche(), "rest_cellar_lectern": lectern(), "rest_cellar_tube": tube_(), "rest_cellar_stool": stool(), "rest_cellar_corks": corks(), "rest_cellar_crate": crate(),
    "rest_cellar_barrel_table": prop([*upright(), hit(0.6, 0.87, 0.6, 0, 0, 0)], merge=True, lods=True), "rest_cellar_wineglass": prop([], script=S + "wineglass"),
    "rest_cellar_desk": desk(), "rest_cellar_press": press(), "rest_cellar_clock": clock(), "rest_cellar_lockers": lockers(), "rest_cellar_bookcase": bookcase(), "rest_cellar_stove": stove(),
    "rest_cellar_staff_table": staff_table(), "rest_cellar_bench": bench(), "rest_cellar_cot": cot(), "rest_cellar_key_cabinet": key_cabinet(), "rest_cellar_notices": notices(),
    "rest_cellar_theories": prop(corkboard(1.36, 0.98), script=S + "theories", merge=True), "rest_cellar_star": star_frame(), "rest_cellar_pendant": pendant(), "rest_cellar_drapes": drapes(),
    "rest_cellar_plinth": plinth(), "rest_cellar_lining_office": lining([(-5.85, -0.475, 0), (-0.475, 0.475, 2.1), (0.475, 5.9, 0)], 3.3, PLASTER),
    "rest_cellar_rug": prop([b(3.1, 0.008, 2.3, 0, 0, 0, CARPET)]), "rest_cellar_round_rug": round_rug(),
    "rest_cellar_low_panel": low_panel(), "rest_cellar_rail": prop([b(1.24, 0.045, 0.035, 0, 0, 0.004, WOOD)]), "rest_cellar_cook_shelf": cook_shelf(), "rest_cellar_copper": copper_rail(), "rest_cellar_armchair": armchair(), "rest_cellar_side_table": side_table(), "rest_cellar_floor_lamp": floor_lamp(),
    "rest_cellar_frame": picture_frame(0.3, 0.38), "rest_cellar_frame_wide": picture_frame(0.42, 0.3), "rest_cellar_pegs": staff_pegs(), "rest_cellar_logs": log_basket(),
    **PANELS,
}
PROPS = {name: plain(made) for name, made in PROPS.items()}


def chalk(id, x, z, yaw, y, text, height=0.12, **k):
    return P(id, "rest_cellar_chalk", x, z, yaw, y, text=text, height=height, **k)


def candle(id, x, z, y, shines=False, tall=0.1):
    return P(id, "haunted_lab_wine_candle", x, z, 0, y, shines=shines, height=tall)


PIERS = [(-16, -11.9), (-12, -11.9), (-16, -7.6), (-12, -7.6)]
PLACES = [
    # The shell of the cellar.
    P("cellar_vault_nave", "rest_cellar_vault_nave", -14, -9.75, 90), P("cellar_vault_north", "rest_cellar_vault_north", -14, -13.38, 90), P("cellar_vault_south", "rest_cellar_vault_south", -14, -6.33, 90),
    P("cellar_arcade_north", "rest_cellar_arcade", -13.96, -11.9), P("cellar_arcade_south", "rest_cellar_arcade", -13.96, -7.6),
    P("cellar_plinth", "rest_cellar_plinth", -14, -10), P("cellar_office_lining", "rest_cellar_lining_office", -14, -4.9),
    *[P(f"cellar_pier_{i + 1}", "rest_cellar_pier", x, z) for i, (x, z) in enumerate(PIERS)],
    *[P(f"cellar_bracket_{i + 1}", "rest_cellar_bracket", x, z + d * 0.25, 0 if d > 0 else 180, 1.32) for i, ((x, z), d) in enumerate(zip(PIERS, (1, 1, -1, -1)))],
    *[candle(f"cellar_candle_{i + 1}", x, z + d * 0.36, 1.334, shines=i in (0, 3), tall=0.08 + 0.02 * i) for i, ((x, z), d) in enumerate(zip(PIERS, (1, 1, -1, -1)))],
    # North aisle: the bins, the barrels and the grille.
    *[P(f"cellar_bin_{i + 1}", "rest_cellar_bin", -17.05 + i * 1.94, -14.62, seed_number=i + 1) for i in range(4)],
    P("cellar_bin_5", "rest_cellar_bin", -19.62, -6.55, 90, seed_number=5), P("cellar_bin_6", "rest_cellar_bin", -12.35, -5.31, 180, seed_number=6),
    P("cellar_count_bin", "rest_cellar_count_bin", -9.66, -14.62, seed_number=9, columns=2, rows=4, counts=True),
    P("cellar_casks", "rest_cellar_casks", -19.36, -13.35, 90), P("cellar_grille", "rest_cellar_niche", -8.33, -13.1, -90),
    P("cellar_rack_1", "rest_cellar_rack", -14.6, -11.95), P("cellar_rack_2", "rest_cellar_rack", -13.4, -11.95, ahead=-1),
    paper("cellar_rack_card", -14.0, -11.95, 0, 1.2, "restaurant_cellar/rack_card", standing=True, fixed=True),
    P("cellar_corks", "rest_cellar_corks", -18.1, -11.2, prompt="Look at the corks", size=[0.4, 0.35, 0.4], at=[0, 0.2, 0], noise="deep_cork", lines=["Every cork since 1900. Lucien can put a name to each.", "One is still warm.", "Four thousand and something. He counts them when he can't sleep."]),
    P("cellar_crate_1", "rest_cellar_crate", -8.55, -11.55, 90), P("cellar_crate_2", "rest_cellar_crate", -18.45, -14.45, 8),
    chalk("cellar_chalk_1", -17.05, -14.39, 0, 2.21, "my mother's side", 0.1), chalk("cellar_chalk_2", -15.11, -14.39, 0, 2.21, "cousins", 0.1), chalk("cellar_chalk_3", -13.17, -14.39, 0, 2.21, "not speaking to 2", 0.1), chalk("cellar_chalk_4", -11.23, -14.39, 0, 2.21, "by marriage", 0.1),
    chalk("cellar_chalk_pier", -15.74, -11.9, 90, 1.5, "IIII IIII II", 0.09, tilt=4.0), chalk("cellar_chalk_wall", -19.84, -8.5, 90, 1.7, "quiet, please.\nthey are thinking", 0.1, tilt=3.0),
    # The nave: the saber at its end, and somewhere to stand with a glass.
    P("cellar_sabrage", "rest_cellar_sabrage", -19.38, -9.75, 90), P("cellar_tube", "rest_cellar_tube", -15.75, -7.6, 90),
    P("cellar_barrel_table", "rest_cellar_barrel_table", -10.2, -11.35), candle("cellar_candle_5", -10.3, -11.4, 0.865), P("cellar_glass_1", "rest_cellar_wineglass", -10.05, -11.25, 0, 0.865),
    P("cellar_stool_1", "rest_cellar_stool", -10.75, -11.2), P("cellar_stool_2", "rest_cellar_stool", -9.65, -11.25),
    # South aisle: tasting, decanting and the book.
    P("cellar_tasting", "rest_cellar_tasting", -17.35, -5.46, 180), paper("cellar_tasting_card", -16.71, -5.54, 170, 0.785, "restaurant_cellar/tasting_card"),
    P("cellar_decanting", "rest_cellar_decanting", -10.35, -5.66, 180), P("cellar_glass_2", "rest_cellar_wineglass", -10.71, -5.8, 0, 0.92), P("cellar_glass_3", "rest_cellar_wineglass", -9.99, -5.8, 0, 0.92),
    P("cellar_lectern", "rest_cellar_lectern", -8.36, -7.0, -90), paper("cellar_book", -8.36, -7.0, -90, 1.074, "restaurant_cellar/cellar_book"),
    P("cellar_web_1", "haunted_lab_web", -19.83, -14.6, 90, 2.7, size=0.6, seed_number=3.0), P("cellar_web_2", "haunted_lab_web", -8.17, -5.2, -90, 2.7, size=0.55, seed_number=7.0, spider=True), P("cellar_web_3", "haunted_lab_web", -15.76, -11.68, 0, 1.86, size=0.35, seed_number=1.0),
    # The office.
    P("cellar_office_desk", "rest_cellar_desk", -17.95, -4.53), P("cellar_office_chair", "rest_chair", -17.95, -3.73, 170), P("cellar_office_keys", "rest_cellar_key_cabinet", -19.3, -4.898, 0, 1.5, door=[0.48, 0.6, 0.02], at=[0, 0, 0.142], material="rest_wood_loose", title="key cabinet"),
    paper("cellar_office_key_note", -19.27, -4.862, 0, 1.31, "restaurant_cellar/key_note", standing=True, fixed=True),
    P("cellar_office_clock", "rest_cellar_clock", -15.72, -4.898, 0, 1.75),
    P("cellar_office_bookcase", "rest_cellar_bookcase", -11.55, -4.655), P("cellar_office_stove", "rest_cellar_stove", -8.75, -4.5, -20),
    P("cellar_office_lockers", "rest_cellar_lockers", -8.37, -2.3, -90), P("cellar_office_notices", "rest_cellar_notices", -8.102, 0.12, -90, 1.55),
    paper("cellar_office_rota", -8.118, -0.18, -90, 1.56, "restaurant_cellar/rota", standing=True, fixed=True), paper("cellar_office_spotting", -8.118, 0.12, -90, 1.57, "restaurant_cellar/spotting", standing=True, fixed=True),
    P("cellar_office_theories", "rest_cellar_theories", -12.05, 1.198, 180, 1.58), P("cellar_office_star", "rest_cellar_star", -13.65, 1.198, 180, 1.75),
    P("cellar_office_press", "rest_cellar_press", -17.1, 0.88, 180), paper("cellar_office_press_card", -16.52, 1.196, 180, 1.45, "restaurant_cellar/press_card", standing=True, fixed=True),
    P("cellar_office_cot", "rest_cellar_cot", -19.4, -1.75, 90, prompt="Look under the pillow", size=[0.44, 0.14, 0.6], at=[-0.74, 0.52, 0], noise="mall_beds_spring", lines=["A napkin folded into a swan. It has been slept on.", "Still a swan.", "A key ring with no keys. The keys are in the cabinet, except one."]),
    P("cellar_office_drapes", "rest_cellar_drapes", -19.84, -1.85, 90),
    P("cellar_office_rug", "rest_cellar_rug", -15.4, -1.75, 0, 0.001), P("cellar_office_table", "rest_cellar_staff_table", -15.4, -1.75), P("cellar_office_bench_1", "rest_cellar_bench", -15.4, -2.43), P("cellar_office_bench_2", "rest_cellar_bench", -15.4, -1.07, 180),
    P("cellar_office_lamp", "rest_cellar_pendant", -15.4, -1.75, 0, 3.29), paper("cellar_office_letters", -16.1, -1.7, 12, 0.762, "restaurant_cellar/letters"),
    P("cellar_office_place", "rest_dish_stand", -15.0, -1.95, 0, 0.761), P("cellar_office_glass_1", "rest_cellar_wineglass", -15.75, -2.0, 0, 0.76), P("cellar_office_glass_2", "rest_cellar_wineglass", -14.6, -1.95, 0, 0.76),
    *PANELING, P("cellar_office_panel_window", "rest_cellar_low_panel", -19.848, -1.85, 90), P("cellar_office_door_n", "rest_door_frame", -14, -4.89), P("cellar_office_door_s", "rest_door_frame", -10, 1.19, 180), P("cellar_office_rail_n", "rest_cellar_rail", -14, -4.9, 0, 2.95), P("cellar_office_rail_s", "rest_cellar_rail", -10, 1.198, 180, 2.95),
    P("cellar_office_cook_shelf", "rest_cellar_cook_shelf", -14.85, 0.98, 180, prompt="Look through the cookbooks", size=[1.7, 0.75, 0.1], at=[0, 0.46, 0.15], noise="page", lines=["\"Soups, volume nine.\" The first eight are upstairs, being used.", "One butter-stained page. The recipe says: until it is right.", "\"Cooking for One.\" The best-worn book on the shelf."]),
    P("cellar_office_copper", "rest_cellar_copper", -12.83, -4.898, 0, 1.6, prompt="Tap the copper", size=[0.96, 0.34, 0.12], at=[0, -0.05, 0.1], noise="hotel_pan", lines=["They ring a scale. The smallest is a little sharp.", "Tinned every spring. By whom, it doesn't say.", "Your face, five times, each one smaller."]),
    P("cellar_office_round_rug", "rest_cellar_round_rug", -11.35, -1.75, 0, 0.001), P("cellar_office_armchair_1", "rest_cellar_armchair", -11.95, -1.95, 110), P("cellar_office_armchair_2", "rest_cellar_armchair", -10.95, -1.05, 165),
    P("cellar_office_dominoes", "rest_cellar_side_table", -11.2, -1.95, 20, prompt="Look at the dominoes", size=[0.46, 0.1, 0.46], at=[0, 0.58, 0], noise="hotel_card", lines=["Gaspard against nobody. Gaspard is losing.", "It is nobody's turn.", "The double blank is missing. Somebody is holding on to it."]),
    P("cellar_office_floor_lamp", "rest_cellar_floor_lamp", -11.8, -1.15, 0, shade=1.5, bright=0.7),
    P("cellar_office_pegs", "rest_cellar_pegs", -8.8, 1.198, 180, 1.86), P("cellar_office_logs", "rest_cellar_logs", -8.42, -3.88, 30),
    P("cellar_office_palm", "rest_foyer_palm", -19.3, 0.68, 40), P("cellar_office_crate_1", "rest_cellar_crate", -18.4, 0.93, 178), P("cellar_office_crate_2", "rest_cellar_crate", -18.43, 0.93, 186, 0.31),
    *[item for name, frame_, x, y in (("butter", "rest_cellar_frame", -16.75, 1.83), ("clean", "rest_cellar_frame_wide", -16.3, 1.62)) for item in (P(f"cellar_office_frame_{name}", frame_, x, -4.888, 0, y), paper(f"cellar_office_{name}", x, -4.884, 0, y, f"restaurant_cellar/{name}", standing=True, fixed=True))],
    P("cellar_office_frame_brigade", "rest_cellar_frame", -10.97, 1.188, 180, 1.7), paper("cellar_office_brigade", -10.97, 1.184, 180, 1.7, "restaurant_cellar/brigade", standing=True, fixed=True),
    P("cellar_office_sconce_1", "rest_sconce", -14.75, 1.2, 180, 1.7), P("cellar_office_sconce_2", "rest_sconce", -9.95, -4.898, 0, 1.75),
]
LIGHTS = [
    glow("cellar_nave_west", -18, -9.75, 2.2, 0.9, 5.5, FIRE), glow("cellar_nave_middle", -14, -9.75, 2.3, 0.8, 5.5), glow("cellar_nave_east", -10, -9.75, 2.2, 0.8, 5.5, FIRE),
    glow("cellar_north_west", -17.6, -13.2, 2.1, 0.8, 4.5, FIRE), glow("cellar_north_middle", -13.6, -13.2, 2.1, 0.7, 4.5), glow("cellar_north_east", -9.6, -13.2, 2.1, 0.8, 4.5, FIRE),
    glow("cellar_south_west", -17.4, -6.7, 2.1, 0.9, 4.5), glow("cellar_south_middle", -14, -6.4, 2.1, 0.6, 4.0), glow("cellar_south_east", -10.2, -6.6, 2.1, 0.8, 4.5, FIRE),
    glow("cellar_office_desk_light", -17.6, -3.5, 2.3, 0.9, 5), glow("cellar_office_table_light", -15.4, -1.75, 1.95, 1.0, 5.5), glow("cellar_office_press_light", -16.6, 0.2, 2.3, 0.8, 4.5),
    glow("cellar_office_middle_light", -11.8, -1.8, 2.5, 1.0, 5.5), glow("cellar_office_stove_light", -9.4, -3.9, 1.2, 0.5, 3, FIRE), glow("cellar_office_day", -19.3, -1.85, 2.0, 0.5, 4, DAY), glow("cellar_office_door_light", -10, 0.4, 2.3, 0.6, 4),
]


def view(name, x, z, yaw, pitch=0, **k):
    return {"name": name, "at": [x, 1.67, z], "yaw": yaw, "pitch": pitch, **k}


def using(name, node, x, z, yaw):
    return view(name, x, z, yaw, -10, station=f"Generated/Props/{node}/Station", use=True)


VIEWS = [
    view("nave", -9, -9.5, 88, 0), view("rack", -14, -8.6, 2, -8), view("north", -9.3, -12.6, 78, -3), view("grille", -10.3, -13.0, -92, -8), view("south", -12.8, -6.6, 75, -4), view("corner", -13.6, -6.7, -60, -4),
    view("office", -9.0, 0.3, 62, -4), view("office_corner", -13.0, -3.9, -128, -6), view("office_hearth", -12.4, 0.5, -40, -6), view("office_wall", -15.3, -0.4, 5, 0), view("office_west", -13.4, -3.6, 118, -6), view("office_east", -15.2, -3.6, -75, -4), view("office_south", -13.6, -2.8, 180, -4),
    view("office_board", -12.05, 0.3, 180, -3), view("office_desk", -18.2, -3.0, 5, -14), view("office_notices", -9.3, 0.0, -90, -5),
    using("use_saber", "CellarSabrage", -18.3, -9.75, 90), using("use_tasting", "CellarTasting", -17.35, -6.6, 180), using("use_decanting", "CellarDecanting", -10.35, -6.7, 180), using("use_press", "CellarOfficePress", -17.1, -0.2, 180),
]
