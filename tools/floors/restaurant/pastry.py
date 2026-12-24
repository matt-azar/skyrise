"""The pastry kitchen, Bettine's: marble, copper, a deck oven in cream enamel, and pale
blue-green paint with flour on it. Scripts are in game/props/restaurant/pastry/."""
from kit import *

PAINT, PAINT_DARK = "#a9c9bd r0.5", "#7fa89c r0.5"
ENAMEL, ENAMEL_IN, BRASS = "#eadfc2 r0.25", "#26221f r0.8", "#b8924a r0.3 m0.85"
MARBLE, WOODEN = "hotel_marble_white", "#c39a66 r0.7"
FLOUR, SUGAR, CHOCOLATE = "#f6f1e6 r0.95", "#faf6ec r0.6", "#3b2014 r0.3"
TOP = 0.9


def legs(w, d, h, mat=PAINT):
    """Four bent legs."""
    return [tube(bend([i * (w / 2 - 0.02), 0, j * (d / 2 - 0.02)], [i * (w / 2 - 0.1), h * 0.3, j * (d / 2 - 0.08)], [i * (w / 2 - 0.05), h * 0.75, j * (d / 2 - 0.05)], [i * (w / 2 - 0.05), h, j * (d / 2 - 0.05)]), 0.03, mat, sides=8) for i in (-1, 1) for j in (-1, 1)]


def bench(w, d=0.75, bays=3):
    """A cupboard under a marble slab, w long, with its back to the wall."""
    parts = [b(w - 0.08, 0.74, d - 0.1, 0, 0.1, -0.02, PAINT), b(w - 0.2, 0.1, d - 0.2, 0, 0, -0.04, PAINT_DARK), b(w, 0.04, d, 0, 0.86, 0, MARBLE, r=0.012), b(w, 0.14, 0.02, 0, 0.9, -d / 2 + 0.01, MARBLE)]
    each = (w - 0.12) / bays
    front = d / 2 - 0.066
    for i in range(bays):
        x = -w / 2 + 0.06 + each * (i + 0.5)
        parts += [b(each - 0.05, 0.5, 0.014, x, 0.14, front, PAINT_DARK, r=0.006), b(each - 0.13, 0.42, 0.018, x, 0.18, front, PAINT, r=0.008), b(each - 0.05, 0.13, 0.02, x, 0.69, front, PAINT_DARK, r=0.006)]
        q = each * 0.34
        parts.append(tube(bend([x - q, 0.24, front + 0.01], [x - q * 1.05, 0.42, front + 0.01], [x - q * 0.6, 0.54, front + 0.01], [x, 0.5, front + 0.01], [x + q * 0.6, 0.54, front + 0.01], [x + q * 1.05, 0.42, front + 0.01], [x + q, 0.24, front + 0.01]), 0.006, BRASS, sides=5))
        parts += [sph(0.024, 0.024, 0.024, x, 0.36, front + 0.018, BRASS, sides=8), b(0.1, 0.014, 0.016, x, 0.75, front + 0.022, BRASS, r=0.006)]
    parts.append(hit(w, 0.9, d, 0, 0, 0))
    return parts


def jar(x, y, z, fill, h=0.17, r=0.05):
    return [lathe([[0, 0], [r * 0.92, 0], [r, 0.01], [r, h * 0.86], [r * 0.8, h], [0, h]], x, y, z, GLASS, sides=12), cyl(r * 1.86, h * 0.62, x, y + 0.006, z, fill), cyl(r * 1.5, 0.02, x, y + h, z, "#a5794b r0.8")]


def bowl(r, h, x, y, z, mat, fill=None):
    parts = [lathe([[0, 0], [r * 0.42, 0], [r * 0.8, h * 0.32], [r * 0.98, h * 0.8], [r * 1.03, h], [r * 0.96, h], [r * 0.9, h * 0.75], [r * 0.72, h * 0.34], [r * 0.38, h * 0.08], [0, h * 0.08]], x, y, z, mat, sides=24)]
    return parts + ([lathe([[r * 0.86, 0], [r * 0.6, h * 0.12], [0, h * 0.2]], x, y + h * 0.62, z, fill, sides=18)] if fill else [])


def pan(r, h, x, y, z, turn=0):
    """A copper sugar pan with a brass handle."""
    a = math.radians(turn)
    return [lathe([[0, 0], [r * 0.94, 0], [r, 0.01], [r, h], [r * 1.05, h + 0.004], [r * 0.95, h], [r * 0.94, 0.012], [0, 0.01]], x, y, z, COPPER, sides=20),
            tube([[r * math.cos(a), h * 0.75, r * math.sin(a)], [(r + 0.07) * math.cos(a), h * 0.9, (r + 0.07) * math.sin(a)], [(r + 0.2) * math.cos(a), h * 0.98, (r + 0.2) * math.sin(a)]], 0.009, BRASS, x, y, z, sides=6)]


def oven():
    """Two decks behind doors that the script hangs. The openings are real."""
    z, d = 0, 0.9
    parts = [b(1.9, 0.14, 0.8, 0, 0, 0, IRON), b(1.9, 0.3, d, 0, 0.12, 0, ENAMEL, r=0.02), b(1.9, 0.14, d, 0, 0.84, 0, ENAMEL, r=0.012), b(1.9, 0.5, d, 0, 1.44, 0, ENAMEL, r=0.02),
             b(0.12, 1.04, d - 0.01, -0.89, 0.41, 0, ENAMEL), b(0.7, 1.04, d - 0.01, 0.6, 0.41, 0, ENAMEL), b(1.6, 1.04, 0.1, -0.05, 0.41, -0.385, ENAMEL_IN)]
    for y, h in ((0.42, 0.42), (0.98, 0.46)): # The linings.
        parts += [b(1.08, 0.006, 0.76, -0.29, y, 0.02, ENAMEL_IN), b(1.08, 0.006, 0.76, -0.29, y + h - 0.007, 0.02, ENAMEL_IN), b(0.006, h, 0.76, -0.827, y, 0.02, ENAMEL_IN), b(0.006, h, 0.76, 0.247, y, 0.02, ENAMEL_IN)]
        parts += [b(1.06, 0.008, 0.012, -0.29, y + 0.05, -0.3 + 0.07 * i, IRON) for i in range(10)]
    front = d / 2
    parts += [b(1.98, 0.05, d + 0.08, 0, 1.92, 0, BRASS, r=0.02), b(1.94, 0.025, d + 0.04, 0, 1.45, 0, BRASS, r=0.01), b(1.94, 0.025, d + 0.04, 0, 0.9, 0, BRASS, r=0.01), b(1.94, 0.025, d + 0.04, 0, 0.36, 0, BRASS, r=0.01)]
    for i in (-1, 1): # Lilies of brass climb the front.
        parts.append(tube(bend([i * 0.92, 0.14, front + 0.012], [i * 0.9, 0.7, front + 0.012], [i * 0.93, 1.2, front + 0.012], [i * 0.84, 1.62, front + 0.012], [i * 0.5, 1.78, front + 0.012], [i * 0.24, 1.7, front + 0.012], [i * 0.3, 1.6, front + 0.012]), 0.011, BRASS, sides=6))
        parts += [b(0.022, 0.08, 0.012, i * 0.26 + 0.024 * k, 1.57 - 0.006 * abs(k), front + 0.014, BRASS, r=0.005, turn=[0, 0, -26 * k]) for k in (-1, 0, 1)]
    parts += [cyl(0.42, 0.62, 0.55, 1.97, -0.15, IRON), cyl(0.2, 0.8, 0.55, 2.5, -0.15, IRON), cyl(0.24, 0.03, 0.55, 2.56, -0.15, BRASS)] # The flue.
    parts += [cyl(0.2, 0.02, 0.6, 1.1, front + 0.004, BRASS, turn=[90, 0, 0]), cyl(0.17, 0.022, 0.6, 1.1, front + 0.006, CHINA, turn=[90, 0, 0])]
    # The firebox, with a slot that glows.
    parts += [b(0.44, 0.34, 0.03, 0.6, 0.46, front, IRON, r=0.01), *[b(0.3, 0.012, 0.01, 0.6, 0.55 + 0.045 * i, front + 0.014, "#ff8a3a r1 g2.2") for i in range(3)], b(0.03, 0.12, 0.03, 0.42, 0.57, front + 0.025, BRASS, r=0.01)]
    parts += [hit(1.9, 0.98, d, 0, 0, 0), hit(1.9, 0.5, d, 0, 1.44, 0), hit(0.7, 0.5, d, 0.6, 0.96, 0), hit(1.9, 0.5, 0.1, 0, 0.96, -0.4)]
    return prop(parts, merge=True, lods=True, script="restaurant/pastry/oven")


def souffle_bench():
    top = TOP
    parts = bench(2.6, 0.75, 4)
    parts += bowl(0.13, 0.1, -0.47, top, 0.02, CHINA, "#efcf74 r0.4") # The base, made this morning.
    parts += [tube([[0, 0.06, 0], [0.1, 0.16, 0.02], [0.17, 0.23, 0.03]], 0.008, WOODEN, -0.47, top, 0.02, sides=6)]
    parts += [sph(0.045, 0.058, 0.045, -0.9 + 0.055 * (i % 4), top + 0.012 + 0.02 * (i // 4), -0.12 + 0.05 * (i // 4), "#ead2b2 r0.6", sides=12) for i in range(8)] + [b(0.3, 0.02, 0.18, -0.82, top, -0.1, WOODEN, r=0.008)]
    parts += [b(0.13, 0.008, 0.2, -0.86, top, 0.2, CHINA, r=0.004), b(0.06, 0.035, 0.11, -0.86, top + 0.008, 0.2, "#f2d880 r0.5", r=0.008)] # Butter.
    parts += [*jar(0.86, top, -0.22, SUGAR), *jar(0.99, top, -0.2, FLOUR, 0.22), *jar(1.13, top, -0.22, "#6b4a2e r0.8", 0.14)]
    parts += [lathe([[0.066, 0], [0.074, 0.002], [0.075, 0.062], [0.079, 0.066], [0.068, 0.066], [0.066, 0.01], [0, 0.01]], 0.8 + 0.17 * (i % 2), top + 0.067 * (i // 2), 0.12, CHINA, sides=24) for i in range(4)]
    parts += [lathe([[0, 0], [0.1, 0], [0.105, 0.012], [0.1, 0.024], [0, 0.024]], 0, top, 0.06, "#e8e0d0 r0.9", sides=24)] # A cloth ring keeps the bowl still.
    return prop(parts, merge=True, lods=True, script="restaurant/pastry/souffle")


def sugar_bench():
    top = TOP
    parts = bench(2.2, 0.75, 3)
    parts += [cyl(0.15, 0.05, -0.72, top, -0.05, BRASS), *[tube([[0.09 * math.cos(a), 0, 0.09 * math.sin(a)], [0.07 * math.cos(a), 0.1, 0.07 * math.sin(a)]], 0.006, IRON, -0.72, top, -0.05, sides=5) for a in (0.5, 2.6, 4.7)], cyl(0.2, 0.008, -0.72, top + 0.1, -0.05, IRON), *pan(0.1, 0.1, -0.72, top + 0.108, -0.05, 60), cyl(0.186, 0.004, -0.72, top + 0.17, -0.05, "#d98c2c r0.1")]
    parts += [*jar(-0.98, top, -0.24, SUGAR, 0.24, 0.06), *jar(0.92, top, -0.24, "#e58a92 r0.5", 0.13), *jar(1.03, top, -0.22, "#8fc0a8 r0.5", 0.13)]
    parts += [b(0.6, 0.006, 0.44, 0, top, 0.09, "#cfd8d2 r0.35", r=0.003)] # A silk mat.
    # The lamp's stem. Its shade is hung by the script.
    parts += [cyl(0.13, 0.02, 0.38, top, -0.24, BRASS), tube(bend([0.38, 0.02, -0.24], [0.42, 0.22, -0.24], [0.36, 0.42, -0.22], [0.2, 0.53, -0.14], [0.09, 0.5, -0.06]), 0.009, BRASS, 0, top, 0)]
    parts += [tube([[0, 0, 0], [0.2, 0, 0.05]], 0.007, STEEL, 0.62, top + 0.008, 0.16), b(0.05, 0.004, 0.09, 0.62, top, 0.24, STEEL)]
    return prop(parts, merge=True, lods=True, script="restaurant/pastry/sugar")


def chocolate_bench():
    top = TOP
    parts = bench(2.2, 0.75, 3)
    parts += [cyl(0.26, 0.06, -0.74, top, -0.04, IRON), *pan(0.12, 0.09, -0.74, top + 0.06, -0.04, 200), *bowl(0.11, 0.08, -0.74, top + 0.1, -0.04, COPPER), cyl(0.18, 0.004, -0.74, top + 0.158, -0.04, CHOCOLATE)]
    for i, mat in enumerate(("#b98a50 r0.8", "#e08a2a r0.5", "#4a2c1c r0.6", "#8f1f2c r0.4")):
        parts += bowl(0.045, 0.04, 0.62 + 0.11 * i, top, -0.24, CHINA, mat)
    parts += [b(0.16, 0.03, 0.09, -0.95, top + 0.03 * i, -0.24, CHOCOLATE, r=0.004, turn=[0, 6 * i, 0]) for i in range(3)]
    parts += [b(0.44, 0.015, 0.26, 0.76, top, 0.12, CHINA, r=0.007), b(0.4, 0.004, 0.22, 0.76, top + 0.014, 0.12, "#f7f2e6 r0.9")] # The tray they are knocked out on.
    return prop(parts, merge=True, lods=True, script="restaurant/pastry/chocolate")


def island():
    parts = [b(3.2, 0.05, 1.2, 0, 0.85, 0, MARBLE, r=0.016), b(3.0, 0.16, 1.08, 0, 0.69, 0, PAINT), b(2.9, 0.03, 0.9, 0, 0.2, 0, PAINT_DARK, r=0.01), *legs(3.1, 1.1, 0.72), hit(3.2, 0.9, 1.08, 0, 0, 0)]
    for j in (-1, 1):
        parts.append(tube(bend([-1.45, 0.66, j * 0.54], [-0.9, 0.58, j * 0.54], [0, 0.66, j * 0.54], [0.9, 0.58, j * 0.54], [1.45, 0.66, j * 0.54]), 0.014, PAINT_DARK, sides=6))
    parts += [*bowl(0.2, 0.15, -1.1, 0.23, 0, COPPER), *bowl(0.16, 0.12, -0.6, 0.23, 0.1, CHINA), *pan(0.13, 0.14, -0.1, 0.23, 0, 100), *pan(0.11, 0.12, 0.35, 0.23, 0.05, 80)]
    parts += [lathe([[0, 0], [0.13, 0], [0.17, 0.1], [0.17, 0.32], [0.15, 0.4], [0, 0.4]], 0.95, 0.23, 0, "#e8dcc4 r0.95", sides=14), tube([[-0.06, 0, 0], [0, 0.05, 0.01], [0.06, 0, 0]], 0.03, "#e8dcc4 r0.95", 0.95, 0.62, 0)] # A sack of flour.
    return prop(parts, merge=True, lods=True, script="restaurant/pastry/drawers")


def tower_table():
    parts = [lathe([[0, 0.05], [0.6, 0.05], [0.62, 0.02], [0.6, 0], [0, 0]][::-1], 0, 0.85, 0, MARBLE, sides=36), cyl(0.9, 0.05, 0, 0.8, 0, PAINT), hit(1.1, 0.9, 1.1, 0, 0, 0)]
    for k in range(3):
        a = 2 * math.pi * k / 3 + math.pi / 6
        parts.append(tube(bend([0.46 * math.cos(a), 0, 0.46 * math.sin(a)], [0.3 * math.cos(a), 0.12, 0.3 * math.sin(a)], [0.08 * math.cos(a), 0.4, 0.08 * math.sin(a)], [0.2 * math.cos(a), 0.68, 0.2 * math.sin(a)], [0.4 * math.cos(a), 0.82, 0.4 * math.sin(a)]), 0.024, IRON, sides=8))
    parts += [cyl(0.14, 0.04, -0.38, 0.9, 0.1, IRON), *pan(0.085, 0.07, -0.38, 0.94, 0.1, 150), cyl(0.155, 0.004, -0.38, 0.985, 0.1, "#b8661c r0.08")]
    return prop(parts, merge=True, lods=True, script="restaurant/pastry/tower")


def pendant():
    """Three opal lilies hang from one stem. The origin is at the ceiling."""
    parts = [lathe([[0, 0], [0.03, 0], [0.09, 0.03], [0.1, 0.05], [0, 0.05]], 0, -0.05, 0, BRASS, sides=14), cyl(0.014, 0.42, 0, -0.45, 0, BRASS)]
    for k in range(3):
        a = 2 * math.pi * k / 3
        c, s_ = math.cos(a), math.sin(a)
        parts += [b(0.6, 0.6, 0.6, 0, -1.0, 0, BRASS, r=0.008, shape="tube", sides=6, points=[[rn(q) for q in p] for p in bend([0, 0.55, 0], [0.1 * c, 0.42, 0.1 * s_], [0.24 * c, 0.52, 0.24 * s_], [0.27 * c, 0.4, 0.27 * s_])]),
                  lathe([[0.075, 0], [0.05, 0.04], [0.036, 0.09], [0.022, 0.13], [0, 0.135]], 0.27 * c, -0.72, 0.27 * s_, OPAL, sides=14)]
    return prop(parts, merge=True)


def rack():
    """Tins, molds and trays of things that are cooling."""
    parts = [b(0.03, 1.9, 0.03, i * 0.5, 0, j * 0.22, IRON) for i in (-1, 1) for j in (-1, 1)]
    for y in (0.15, 0.55, 0.95, 1.3, 1.62):
        parts += [b(1.0, 0.012, 0.46, 0, y, 0, STEEL), b(1.0, 0.03, 0.01, 0, y, 0.23, STEEL)]
    for i in range(3): # Fluted molds of copper.
        x = -0.32 + 0.32 * i
        parts.append(lathe([[0.12, 0], [0.115, 0.03], [0.1, 0.07], [0.085, 0.075], [0.075, 0.12], [0.05, 0.125], [0.045, 0.09], [0, 0.09]], x, 0.165, 0, COPPER, sides=10 + 4 * i))
        parts.append(lathe([[0.1, 0], [0.12, 0.09], [0.125, 0.09], [0.13, 0.095], [0, 0.092]], x, 0.565, 0, STEEL, sides=16))
        parts.append(lathe([[0, 0], [0.12, 0], [0.14, 0.04], [0.144, 0.04], [0.146, 0.044], [0, 0.043]], x, 0.67, 0, COPPER, sides=12))
    for i in range(3):
        for j in range(5):
            parts.append(lathe([[0.03, 0], [0.032, 0.008], [0.024, 0.018], [0.025, 0.024], [0.015, 0.034], [0.014, 0.038], [0, 0.056]], -0.38 + 0.19 * j, 1.312, -0.14 + 0.14 * i, "#f7ecdc r0.7", sides=9)) # Meringues.
            if i < 2:
                parts.append(sph(0.055, 0.03, 0.085, -0.38 + 0.19 * j, 1.632, -0.1 + 0.18 * i, "#d9a050 r0.7", sides=9)) # Madeleines.
    parts += [cyl(0.1 + 0.03 * i, 0.05, -0.36 + 0.24 * i, 0.962, 0, ["#c9c8c2 r0.3 m0.8", COPPER, STEEL, BRASS][i]) for i in range(4)]
    parts.append(hit(1.04, 1.9, 0.48, 0, 0, 0))
    return prop(parts, merge=True, lods=True, script="restaurant/pastry/rack")


def dresser():
    """Cake stands on marble, under a shelf with a mirror."""
    parts = bench(2.3, 0.6, 3)
    parts += [b(2.1, 0.6, 0.02, 0, 1.05, -0.28, WOOD_), b(1.9, 0.44, 0.01, 0, 1.13, -0.267, MIRROR), b(2.2, 0.03, 0.2, 0, 1.68, -0.2, WOOD_, r=0.01)]
    for i in (-1, 1):
        parts.append(tube(bend([i * 1.08, 0.9, -0.24], [i * 1.12, 1.2, -0.24], [i * 1.04, 1.55, -0.24], [i * 1.1, 1.78, -0.24], [i * 0.8, 1.95, -0.24], [i * 0.3, 1.93, -0.24], [0, 2.02, -0.24]), 0.02, WOOD_, sides=8))
    parts += [b(0.05, 0.15, 0.018, 0.045 * i, 1.96 - 0.012 * abs(i), -0.24, GILT, r=0.008, turn=[0, 0, -22 * i]) for i in (-2, -1, 0, 1, 2)]
    for i, (x, r, h) in enumerate(((-0.78, 0.16, 0.16), (-0.33, 0.16, 0.24), (0.14, 0.16, 0.16))):
        parts.append(lathe([[0, 0], [0.07, 0], [0.072, 0.008], [0.02, 0.03], [0.014, h * 0.6], [0.03, h - 0.02], [r, h - 0.01], [r * 1.02, h + 0.004], [0, h]], x, 0.9, 0.02, CHINA, sides=28))
        parts.append(lathe([[r * 0.97, h + 0.0036], [r * 1.0, h + 0.0046]], x, 0.9, 0.02, "#1f6468 r0.35", sides=28))
    for i in range(6):
        parts.append(cyl(0.045, 0.05, -0.9 + 0.12 * i, 1.71, -0.18, [CHINA, PAINT, COPPER][i % 3]))
    return prop(parts, merge=True, lods=True, script="restaurant/pastry/stands")


def cabinet():
    """A low cupboard for the cake nobody has signed for, with shelves of glass above."""
    parts = bench(1.9, 0.6, 2)
    for y in (1.3, 1.62):
        parts += [b(1.8, 0.012, 0.26, 0, y, -0.16, "#c4e2d8 r0.05 a0.6"), b(1.82, 0.018, 0.012, 0, y - 0.003, -0.028, BRASS)]
        parts += [tube(bend([i * 0.8, y - 0.16, -0.27], [i * 0.8, y - 0.13, -0.18], [i * 0.8, y - 0.02, -0.1], [i * 0.8, y - 0.004, -0.04]), 0.008, BRASS, sides=5) for i in (-1, 1)]
    return prop(parts, merge=True, script="restaurant/pastry/shelf")


def sink():
    parts = [b(1.0, 0.03, 0.55, 0, 0.42, -0.02, PAINT_DARK), *legs(0.96, 0.5, 0.75, PAINT), hit(1.0, 0.9, 0.55, 0, 0, 0)]
    parts += [b(1.0, 0.24, 0.02, 0, 0.66, 0.255, COPPER, r=0.008), b(1.0, 0.24, 0.02, 0, 0.66, -0.255, COPPER, r=0.008), b(0.02, 0.24, 0.52, -0.49, 0.66, 0, COPPER, r=0.008), b(0.02, 0.24, 0.52, 0.49, 0.66, 0, COPPER, r=0.008), b(0.98, 0.015, 0.52, 0, 0.7, 0, COPPER)]
    parts += [*bowl(0.13, 0.1, -0.24, 0.72, 0.02, COPPER), *pan(0.09, 0.08, -0.25, 0.45, 0, 80), b(0.09, 0.03, 0.06, 0.4, 0.9, -0.24, "#e9e2c8 r0.5", r=0.012)]
    return prop(parts, merge=True, script="tap")


def pans():
    """A rail of copper on the wall. The origin is at the wall's foot."""
    parts = [tube([[-0.7, 0, 0.05], [0.7, 0, 0.05]], 0.012, BRASS, 0, 1.95, 0), *[b(0.02, 0.02, 0.06, 0.6 * i, 1.94, 0.02, BRASS) for i in (-1, 0, 1)]]
    return prop(parts, merge=True, script="restaurant/pastry/pans")


def icebox():
    parts = [b(0.9, 0.1, 0.62, 0, 0, 0, WOOD_), b(0.9, 0.04, 0.66, 0, 1.4, 0, WOOD_, r=0.012), b(0.04, 1.3, 0.62, -0.43, 0.1, 0, WOOD_), b(0.04, 1.3, 0.62, 0.43, 0.1, 0, WOOD_), b(0.9, 1.3, 0.04, 0, 0.1, -0.29, WOOD_), b(0.82, 0.03, 0.58, 0, 0.98, 0, ZINC), b(0.82, 0.01, 0.5, 0, 0.55, 0, STEEL), b(0.82, 0.01, 0.58, 0, 0.1, 0, ZINC)]
    parts += [b(0.52, 0.3, 0.36, 0, 1.01, -0.04, "#d9eef2 r0.08 a0.7", r=0.03)]
    parts += [b(0.18, 0.05, 0.09, -0.24 + 0.03 * i, 0.56 + 0.05 * i, -0.05, "#f2d880 r0.5", r=0.008) for i in range(3)]
    parts += [lathe([[0, 0], [0.05, 0], [0.055, 0.01], [0.055, 0.14], [0.03, 0.19], [0.033, 0.21], [0, 0.21]], 0.12 + 0.13 * i, 0.56, -0.05, "#f4efe2 r0.2", sides=14) for i in range(2)]
    parts += [sph(0.05, 0.065, 0.05, -0.3 + 0.06 * i, 0.12, 0.05 * (i % 3), "#ead2b2 r0.6", sides=10) for i in range(9)]
    parts += [hit(0.9, 0.12, 0.62, 0, 0, 0), hit(0.9, 0.06, 0.62, 0, 1.39, 0), hit(0.05, 1.4, 0.62, -0.43, 0, 0), hit(0.05, 1.4, 0.62, 0.43, 0, 0), hit(0.9, 1.4, 0.05, 0, 0, -0.29), hit(0.82, 0.03, 0.58, 0, 0.98, 0), cyl(0.05, 0.02, 0, 0.06, 0.32, BRASS)]
    return prop(parts, merge=True, script="restaurant/pastry/icebox")


def sacks():
    """Flour, and one of sugar, slumped in a corner."""
    parts = []
    for x, y, z, r, h, turn, mat in ((0, 0, 0, 0.2, 0.52, 0, "#e8dcc4 r0.95"), (0.4, 0, -0.03, 0.19, 0.48, 0, "#dfd0b4 r0.95"), (0.2, 0.0, 0.3, 0.17, 0.4, 0, "#eee6d4 r0.95")):
        parts += [lathe([[0, 0], [r * 0.8, 0], [r, h * 0.12], [r * 1.02, h * 0.5], [r * 0.88, h * 0.78], [r * 0.4, h * 0.9], [r * 0.3, h * 0.94], [r * 0.5, h], [0, h]], x, y, z, mat, sides=14),
                  tube([[r * 0.33 * math.cos(a), 0, r * 0.33 * math.sin(a)] for a in (0, 1, 2, 3, 4, 5, 6.28)], 0.008, "#1f6468 r0.8", x, y + h * 0.93, z, sides=5), hit(r * 1.8, h, r * 1.8, x, y, z)]
    return prop(parts, merge=True, lods=True)


def stool():
    parts = [lathe([[0, 0], [0.17, 0], [0.18, 0.015], [0.17, 0.035], [0, 0.03]], 0, 0.6, 0, WOOD_, sides=20)]
    parts += [tube(bend([0.2 * math.cos(a), 0, 0.2 * math.sin(a)], [0.13 * math.cos(a), 0.25, 0.13 * math.sin(a)], [0.15 * math.cos(a), 0.6, 0.15 * math.sin(a)]), 0.013, IRON, sides=6) for a in (0.8, 2.37, 3.94, 5.5)]
    parts += [hit(0.34, 0.63, 0.34, 0, 0, 0)]
    return prop(parts, merge=True, seats=[{"at": [0, 0.63, 0], "size": [0.4, 0.9, 0.4]}])


PROPS = {
    "rest_pastry_oven": oven(), "rest_pastry_souffle": souffle_bench(), "rest_pastry_sugar": sugar_bench(), "rest_pastry_chocolate": chocolate_bench(),
    "rest_pastry_island": island(), "rest_pastry_tower": tower_table(), "rest_pastry_pendant": pendant(), "rest_pastry_rack": rack(), "rest_pastry_dresser": dresser(),
    "rest_pastry_cabinet": cabinet(), "rest_pastry_sink": sink(), "rest_pastry_pans": pans(), "rest_pastry_icebox": icebox(), "rest_pastry_stool": stool(), "rest_pastry_sacks": sacks(),
    "rest_pastry_dough": prop([], script="restaurant/pastry/dough"), "rest_pastry_piping": prop([], script="restaurant/pastry/piping"),
    "rest_pastry_scale": prop([], script="restaurant/pastry/scale"), "rest_pastry_bird": prop([], script="restaurant/pastry/bird"), "rest_pastry_birthday": prop([], script="restaurant/pastry/birthday"),
}

LOW = 3.3
PLACES = [
    P("pastry_oven", "rest_pastry_oven", 12.56, -12.4, 90), P("pastry_souffle", "rest_pastry_souffle", 15.9, -14.45),
    P("pastry_sugar", "rest_pastry_sugar", 19.45, -8.4, -90), P("pastry_chocolate", "rest_pastry_chocolate", 19.45, -12.4, -90),
    P("pastry_tower", "rest_pastry_tower", 16.1, -12.1), P("pastry_island", "rest_pastry_island", 15.9, -9.7),
    P("pastry_dough", "rest_pastry_dough", 15.1, -9.45, 0, TOP), P("pastry_piping", "rest_pastry_piping", 16.75, -9.4, 0, TOP), P("pastry_scale", "rest_pastry_scale", 16.6, -10.05, 180, TOP),
    P("pastry_rack", "rest_pastry_rack", 13.6, -14.55), P("pastry_sink", "rest_pastry_sink", 18.3, -14.5, spout=[0.15, 1.02, -0.02], fall=0.26),
    P("pastry_icebox", "rest_pastry_icebox", 19.5, -10.4, -90), P("pastry_dresser", "rest_pastry_dresser", 13.95, -5.42, 180), P("pastry_cabinet", "rest_pastry_cabinet", 18.5, -5.42, 180),
    P("pastry_bird", "rest_pastry_bird", 13.2, -5.45, 180, TOP), P("pastry_birthday", "rest_pastry_birthday", 18.7, -5.45, 180, TOP),
    P("pastry_sacks_1", "rest_pastry_sacks", 19.4, -14.5, 200), P("pastry_sacks_2", "rest_pastry_sacks", 12.45, -5.45, 90),
    P("pastry_pans", "rest_pastry_pans", 12.09, -10.65, 90),
    P("pastry_stool_1", "rest_pastry_stool", 14.6, -10.75), P("pastry_stool_2", "rest_pastry_stool", 18.0, -9.5),
    *[P(f"pastry_pendant_{i + 1}", "rest_pastry_pendant", x, z, 0, LOW) for i, (x, z) in enumerate(((14.7, -9.7), (17.1, -9.7), (16.1, -13.1), (18.3, -12.4), (18.2, -7.0), (13.9, -6.7)))],
    paper("pastry_book", 15.95, -9.95, 8, TOP, "restaurant_pastry/book"), paper("pastry_note_souffle", 14.85, -14.35, 10, TOP, "restaurant_pastry/whisk"),
    paper("pastry_note_sugar", 19.3, -7.6, -96, TOP, "restaurant_pastry/sugar"), paper("pastry_note_chocolate", 19.25, -13.3, -84, TOP, "restaurant_pastry/chocolate"),
    paper("pastry_note_nobody", 14.35, -5.3, 176, TOP, "restaurant_pastry/plates"), paper("pastry_card_seven", 18.25, -5.3, 184, TOP, "restaurant_pastry/seven"),
    paper("pastry_sign_oven", 13.035, -12.4, 90, 1.61, "restaurant_pastry/oven", standing=True), paper("pastry_sign_tower", 16.45, -11.75, 0, TOP, "restaurant_pastry/tower"),
]
LIGHTS = [
    glow("pastry_glow_1", 14.7, -9.7, 2.4, 0.9, 6), glow("pastry_glow_2", 17.1, -9.7, 2.4, 0.9, 6), glow("pastry_glow_3", 16.1, -13.1, 2.4, 0.9, 6), glow("pastry_glow_4", 18.3, -12.4, 2.4, 0.7, 5),
    glow("pastry_glow_5", 18.2, -7.0, 2.4, 0.8, 5), glow("pastry_glow_6", 13.9, -6.7, 2.4, 0.8, 5), glow("pastry_glow_oven", 13.6, -12.4, 1.5, 0.6, 4),
    glow("pastry_day_1", 16, -14.4, 2.1, 0.5, 4, DAY), glow("pastry_day_2", 19.4, -12.5, 2.1, 0.5, 4, DAY), glow("pastry_day_3", 19.4, -8, 2.1, 0.5, 4, DAY),
]


def view(name, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


def using(name, node, x, z, yaw):
    return view(name, x, z, yaw, -20, station=f"Generated/Props/{node}/Station", use=True)


VIEWS = [
    view("wide", 12.7, -7.3, -38, -8), view("back", 18.9, -14.0, 142, -8), view("east", 14.2, -13.4, -115, -8), view("south", 17.6, -11.0, 158, -10),
    view("ovens", 14.9, -12.2, 90, -6), view("table", 15.7, -7.9, 0, -30), view("cabinet", 18.4, -6.7, 180, -6), view("glass", 13.95, -12.1, 90, -14), view("dresser", 13.9, -7.2, 180, -8),
    using("souffle", "PastrySouffle", 15.9, -13.3, 0), using("sugar", "PastrySugar", 18.3, -8.4, -90), using("tower", "PastryTower", 16.1, -10.95, 0), using("chocolate", "PastryChocolate", 18.3, -12.4, -90),
]
