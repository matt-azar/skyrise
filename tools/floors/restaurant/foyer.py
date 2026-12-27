"""The foyer, the cloakroom and the washroom of Personne."""
import random

from kit import *
from shell import dado

random.seed(1900)
MARBLE, VEIN = "hotel_marble_white", "hotel_marble_cream"
CERAMIC, LEAF, LEAF_2 = "#1b6a6e r0.18", "#2f5230 r0.55", "#43683a r0.55"
CARD, BRASS = "#efe6cc r0.85", "#b99a55 r0.28 m0.9"
FACE = 0.105 # From a wall's middle line to its face.


# --- Shapes used more than once


def lily(x, y, z, size, mat=OPAL, turn=None):
    """An opal lily shade that opens upward."""
    return lathe([[0, 0], [size * 0.3, 0], [size * 0.42, size * 0.35], [size * 0.44, size * 0.8], [size * 0.62, size * 1.2], [size, size * 1.55], [size * 0.96, size * 1.56], [size * 0.5, size * 1.15], [size * 0.34, size * 0.7], [0, size * 0.3]], x, y, z, mat, sides=10, turn=turn)


def fleuron(x, y, z, size, mat=GILT):
    """Five gilt petals, flat on a front."""
    petal = [[-0.05 * size, 0], [0.05 * size, 0], [0.13 * size, size * 0.6], [0.08 * size, size * 0.9], [0, size], [-0.08 * size, size * 0.9], [-0.13 * size, size * 0.6]]
    return [prism(petal, 0.012, x + 0.24 * size * i, y - 0.06 * size * abs(i), z + 0.002 * (2 - abs(i)), mat, turn=[0, 0, -24 * i]) for i in (-2, -1, 0, 1, 2)]


def plain(made):
    """Edges of a few millimeters look the same sharp, and a rounded box costs 25 times a plain one."""
    for part in made.get("boxes", []):
        if part.get("radius", 1) <= 0.008:
            del part["radius"]
    return made


def whip(points, thick, mat=GILT, x=0, y=0, z=0, sides=6):
    return tube(bend(*points), thick, mat, x=x, y=y, z=z, sides=sides)


def ring(r, thick, x, y, z, mat, sides=24, turn=None):
    """A flat gilt ring, lying down unless turned."""
    return lathe([[r - thick, 0], [r, 0], [r, thick], [r - thick, thick], [r - thick, 0]], x, y, z, mat, sides=sides, turn=turn)


def palm(fronds=11, tall=1.75):
    """A parlor palm in a peacock jardiniere on a stand of three stems."""
    parts = [lathe([[0, 0], [0.13, 0], [0.17, 0.05], [0.235, 0.2], [0.225, 0.3], [0.19, 0.36], [0.215, 0.4], [0.2, 0.4], [0.17, 0.35], [0, 0.35]], 0, 0.28, 0, CERAMIC),
             ring(0.222, 0.018, 0, 0.665, 0, GILT), ring(0.16, 0.02, 0, 0.27, 0, GILT), cyl(0.35, 0.02, 0, 0.62, 0, "#2a1d14 r1")]
    for k in range(3):
        t = math.tau * k / 3 + 0.5
        c, q = math.cos(t), math.sin(t)
        parts.append(whip([[0.24 * c, 0, 0.24 * q], [0.15 * c, 0.1, 0.15 * q], [0.13 * c, 0.2, 0.13 * q], [0.24 * c, 0.42, 0.24 * q], [0.27 * c, 0.52, 0.27 * q]], 0.014, BRONZE))
        parts.append(lathe([[0, 0], [0.03, 0], [0.024, 0.02], [0, 0.022]], 0.24 * c, 0, 0.24 * q, BRONZE, sides=8))
    for k in range(fronds):
        t = math.tau * k * 0.382 + random.uniform(-0.15, 0.15)
        reach, high = random.uniform(0.34, 0.52), random.uniform(0.72, 1.0) * (tall - 0.64)
        c, q = math.cos(t), math.sin(t)
        spine = bend([0, 0.62, 0], [0.1 * reach * c, 0.62 + high * 0.6, 0.1 * reach * q], [0.45 * reach * c, 0.62 + high * 0.97, 0.45 * reach * q], [0.85 * reach * c, 0.62 + high * 0.92, 0.85 * reach * q], [1.1 * reach * c, 0.62 + high * 0.7, 1.1 * reach * q], steps=5)
        parts.append(tube(spine, 0.006, LEAF, sides=4))
        for i in range(8, len(spine), 1):
            x, y, z = spine[i]
            share = (i - 8) / (len(spine) - 8)
            long = 0.25 * math.sin(math.pi * (0.22 + 0.7 * share))
            for side in (-1, 1):
                yaw = -math.degrees(t) + 90 + side * 62
                # Each leaflet is a thin blade whose foot is on the spine and which droops.
                tilt = 104
                a, e = math.radians(yaw), math.radians(tilt)
                mid = (long / 2 * math.sin(e) * math.sin(a), long / 2 * math.cos(e), long / 2 * math.sin(e) * math.cos(a))
                parts.append(prism([[0, 0], [-0.016, long * 0.35], [0, long], [0.016, long * 0.35]], 0.002, x + mid[0], y + mid[1] - long / 2, z + mid[2], LEAF if (i + k) % 2 else LEAF_2, turn=[tilt, yaw, 0]))
    return prop([*parts, hit(0.42, 0.95, 0.42, 0, 0, 0)], merge=True, lods=True)


def banquette(w=2.0):
    """A waiting seat of peacock velvet in a wooden shell that rises to a lily."""
    parts = [b(w, 0.1, 0.52, 0, 0.26, 0.02, WOOD, r=0.03), b(w - 0.1, 0.14, 0.52, 0, 0.34, 0.03, VELVET, r=0.06),
             b(w - 0.16, 0.46, 0.11, 0, 0.5, -0.19, VELVET, r=0.05, turn=[-7, 0, 0])]
    parts.append(whip([[-w / 2, 0.5, -0.2], [-w / 2 + 0.05, 0.86, -0.25], [-w * 0.32, 0.99, -0.25], [-w * 0.12, 1.02, -0.25], [0, 1.12, -0.25], [w * 0.12, 1.02, -0.25], [w * 0.32, 0.99, -0.25], [w / 2 - 0.05, 0.86, -0.25], [w / 2, 0.5, -0.2]], 0.026, WOOD, sides=8))
    for i in (-1, 1):
        parts += [whip([[i * (w / 2 - 0.02), 0, 0.24], [i * (w / 2 - 0.07), 0.15, 0.2], [i * (w / 2 - 0.03), 0.4, 0.2], [i * (w / 2 + 0.01), 0.58, 0.24], [i * (w / 2), 0.68, 0.1], [i * (w / 2), 0.66, -0.1], [i * w / 2, 0.62, -0.2]], 0.024, WOOD, sides=8),
                  whip([[i * (w / 2 - 0.02), 0, -0.2], [i * (w / 2 - 0.05), 0.3, -0.2], [i * w / 2, 0.62, -0.2]], 0.024, WOOD, sides=8),
                  whip([[i * w * 0.4, 0.27, 0.27], [i * w * 0.25, 0.22, 0.28], [i * 0.1, 0.25, 0.28], [0, 0.3, 0.28]], 0.011, GILT)]
    for i in range(7): # Buttons hold the velvet down.
        parts.append(sph(0.026, 0.026, 0.014, (i - 3) * (w - 0.4) / 6, 0.7 + 0.04 * (i % 2), -0.128, GILT, sides=8))
    parts += fleuron(0, 1.03, -0.235, 0.12)
    parts += [hit(w, 0.48, 0.54, 0, 0, 0.0), hit(w, 0.55, 0.1, 0, 0.48, -0.22)]
    return prop(parts, merge=True, lods=True, seats=[{"at": [x, 0.49, 0.06], "size": [w / 2 - 0.04, 1.0, 0.55]} for x in (-w / 4, w / 4)])


def torchere():
    """A bronze stem as tall as a guest, with five lilies alight on it."""
    parts = [lathe([[0, 0], [0.17, 0], [0.175, 0.03], [0.1, 0.07], [0.05, 0.16], [0.03, 0.3], [0.024, 1.0], [0.034, 1.35], [0, 1.4]], 0, 0, 0, BRONZE, sides=16)]
    for k in range(5):
        t = math.tau * k / 5 + 0.3
        c, q, far, top = math.cos(t), math.sin(t), 0.17 + 0.04 * (k % 2), 1.72 + 0.12 * ((k * 2) % 5) / 2
        parts += [whip([[0.05 * c, 0.05, 0.05 * q], [0.035 * c, 0.7, 0.035 * q], [0.05 * c, 1.25, 0.05 * q], [far * 0.8 * c, 1.55, far * 0.8 * q], [far * c, top, far * q]], 0.01, GILT), lily(far * c, top - 0.01, far * q, 0.062)]
        parts.append(b(0.06, 0.24, 0.008, 0.075 * c, 0.42 + 0.17 * k, 0.075 * q, GILT, r=0.004, turn=[0, -math.degrees(t) + 90, 14]))
    parts += [lily(0, 2.0, 0, 0.085), whip([[0, 1.3, 0], [0.02, 1.7, 0.01], [0, 2.01, 0]], 0.012, GILT), hit(0.26, 1.5, 0.26, 0, 0, 0)]
    return prop(parts, merge=True, lods=True)


def ceiling_lamp():
    """Stems hang from the ceiling and turn up again into lilies. The origin is on the ceiling."""
    parts = [lathe([[0, 0], [0.03, 0], [0.09, 0.03], [0.16, 0.05], [0.16, 0.06], [0, 0.06]], 0, -0.06, 0, GILT), lathe([[0, 0], [0.018, 0.02], [0.05, 0.07], [0.02, 0.12], [0.014, 0.6], [0, 0.6]], 0, -0.66, 0, GILT, sides=14)]
    for k in range(8):
        t = math.tau * k / 8
        c, q, far, low = math.cos(t), math.sin(t), 0.44 if k % 2 else 0.27, 0.52 if k % 2 else 0.68
        parts += [whip([[0.02 * c, -0.2, 0.02 * q], [far * 0.5 * c, -low - 0.05, far * 0.5 * q], [far * 0.9 * c, -low - 0.06, far * 0.9 * q], [far * c, -low + 0.03, far * q]], 0.009, GILT), lily(far * c, -low + 0.02, far * q, 0.07)]
    return prop(parts, merge=True, lods=True)


def console():
    """The Guide's plaque, over a marble shelf for the guest book."""
    parts = [b(1.0, 0.035, 0.4, 0, 0.825, 0, VEIN, r=0.012), b(0.92, 0.07, 0.34, 0, 0.755, -0.01, WOOD, r=0.02)]
    for i in (-1, 1):
        parts.append(whip([[i * 0.44, 0.78, 0.13], [i * 0.47, 0.6, 0.17], [i * 0.36, 0.34, 0.06], [i * 0.3, 0.14, 0.0], [i * 0.36, 0, 0.07]], 0.024, WOOD, sides=8))
        parts.append(whip([[i * 0.36, 0.34, 0.06], [i * 0.2, 0.42, 0.0], [i * 0.06, 0.3, -0.06], [0, 0.16, -0.08]], 0.014, GILT))
    parts += [*fleuron(0, 0.7, 0.165, 0.11), hit(1.0, 0.86, 0.4, 0, 0, 0)]
    # The plaque, held by a frame of stems.
    parts += [b(0.66, 0.86, 0.02, 0, 1.24, -0.185, WOOD, r=0.008), b(0.58, 0.76, 0.016, 0, 1.29, -0.17, BRASS, r=0.007)]
    parts += [whip([[i * 0.3, 1.2, -0.165], [i * 0.37, 1.4, -0.165], [i * 0.33, 1.8, -0.165], [i * 0.38, 2.05, -0.165], [i * 0.2, 2.17, -0.165], [0, 2.14, -0.165]], 0.017, GILT) for i in (-1, 1)]
    return prop([*parts, *fleuron(0, 2.13, -0.16, 0.13)], script="restaurant/foyer/plaque", merge=True)


def desk():
    """Anselme's stand: a curved desk with the plan of the dining room over it."""
    w = 1.92
    parts = [b(w - 0.1, 0.84, 0.36, 0, 0.08, -0.05, WOOD, r=0.05), b(w - 0.2, 0.08, 0.32, 0, 0, -0.05, WOOD), b(w, 0.045, 0.5, 0, 0.935, 0, WOOD, r=0.02), b(w - 0.06, 0.02, 0.46, 0, 0.965, 0, PEACOCK, r=0.008)]
    for x in (-0.6, 0, 0.6):
        parts += [whip([[x - 0.25, 0.14, 0.135], [x - 0.27, 0.45, 0.14], [x - 0.2, 0.78, 0.14], [x, 0.86, 0.14], [x + 0.2, 0.78, 0.14], [x + 0.27, 0.45, 0.14], [x + 0.25, 0.14, 0.135]], 0.013, WOOD), whip([[x, 0.14, 0.14], [x - 0.05, 0.3, 0.145], [x + 0.05, 0.46, 0.145], [x, 0.58, 0.145]], 0.008, GILT), *fleuron(x, 0.56, 0.14, 0.13)]
    parts += [whip([[i * (w / 2 - 0.05), 0, 0.12], [i * (w / 2 - 0.02), 0.4, 0.14], [i * (w / 2 - 0.06), 0.75, 0.16], [i * (w / 2 + 0.0), 0.94, 0.21]], 0.026, WOOD, sides=8) for i in (-1, 1)]
    # The board on the wall.
    parts += [b(1.9, 1.02, 0.03, 0, 1.13, -0.235, WOOD, r=0.012), b(1.82, 0.94, 0.012, 0, 1.17, -0.216, PEACOCK), b(1.24, 0.5, 0.008, -0.27, 1.56, -0.208, CARD), b(0.5, 0.86, 0.008, 0.645, 1.21, -0.208, CARD)]
    parts += [whip([[0.95 * i, 1.1, -0.205], [0.99 * i, 1.4, -0.205], [0.95 * i, 2.0, -0.205], [0.9 * i, 2.2, -0.205], [0.4 * i, 2.19, -0.205], [0, 2.26, -0.205]], 0.022, WOOD, sides=8) for i in (-1, 1)] + fleuron(0, 2.2, -0.195, 0.15)
    for y in (1.37, 1.265): # Two ledges for the name cards.
        parts.append(b(1.2, 0.012, 0.022, -0.27, y - 0.012, -0.2, GILT, r=0.004))
    parts += [hit(w, 0.98, 0.5, 0, 0, 0), hit(1.9, 1.05, 0.05, 0, 1.13, -0.23)]
    return prop(parts, script="restaurant/foyer/desk", merge=True)


def phone():
    """A candlestick telephone. The receiver and its hook are made by the script."""
    return prop([lathe([[0, 0], [0.066, 0], [0.068, 0.014], [0.05, 0.026], [0.02, 0.036], [0.014, 0.06], [0.0125, 0.2], [0.018, 0.225], [0.0, 0.235]], 0, 0, 0, BRASS, sides=20),
                 lathe([[0, 0], [0.026, 0.002], [0.026, 0.03], [0, 0.034]], 0, 0.232, 0.0, INK, sides=16, turn=[72, 0, 0]),
                 lathe([[0, 0], [0.012, 0], [0.016, 0.02], [0.036, 0.045], [0.034, 0.046], [0.012, 0.026], [0, 0.025]], 0, 0.236, 0.036, INK, sides=16, turn=[72, 0, 0]),
                 ring(0.052, 0.004, 0, 0.026, 0, INK)], script="restaurant/foyer/phone", merge=True)


def mirror(w, h, foot):
    return prop([b(w, h, 0.012, 0, foot, 0, MIRROR), *[{**q, "at": [q["at"][0], rn(q["at"][1] + foot), q["at"][2]]} for q in frame(w - 0.02, h - 0.02, thick=0.034)],
                 whip([[-w / 2, 0, 0], [-w / 4, -0.05, 0], [0, -0.015, 0], [w / 4, -0.05, 0], [w / 2, 0, 0]], 0.028, WOOD, y=foot + 0.0)], merge=True)


def menu_case():
    parts = [b(0.6, 0.9, 0.05, 0, 1.12, 0.01, WOOD, r=0.015), b(0.5, 0.78, 0.006, 0, 1.18, 0.036, CARD), whip([[-0.26, 2.02, 0.03], [-0.2, 2.12, 0.08], [0, 2.17, 0.12], [0.2, 2.12, 0.08], [0.26, 2.02, 0.03]], 0.012, GILT)]
    for i in (-1, 1):
        parts += [whip([[i * 0.29, 1.1, 0.04], [i * 0.33, 1.3, 0.04], [i * 0.29, 1.7, 0.04], [i * 0.32, 2.0, 0.04], [i * 0.16, 2.09, 0.04], [0, 2.05, 0.04]], 0.02, WOOD, sides=8), lily(i * 0.1, 2.15, 0.12, 0.045, turn=[180, 0, 0])]
    return prop([*parts, *fleuron(0, 2.1, 0.05, 0.1)], script="restaurant/foyer/menu_case", merge=True)


def speaking_tube():
    parts = [b(0.22, 0.34, 0.02, 0, 1.3, 0, WOOD, r=0.008), lathe([[0, 0], [0.02, 0], [0.022, 0.05], [0.05, 0.1], [0.052, 0.11], [0.04, 0.1], [0.014, 0.06], [0, 0.06]], 0, 1.46, 0.09, BRASS, sides=18, turn=[70, 0, 0]),
             whip([[0, 1.5, 0.06], [0, 1.44, 0.05], [0, 1.3, 0.025], [0.015, 0.9, 0.02], [0, 0.5, 0.02], [0, 0.02, 0.02]], 0.016, BRASS, sides=8), b(0.16, 0.05, 0.004, 0, 1.33, 0.012, BRASS, r=0.002)]
    return prop([*parts, *fleuron(0, 1.58, 0.012, 0.09)], script="restaurant/foyer/tube", merge=True)


def umbrella_stand():
    parts = [lathe([[0, 0], [0.13, 0], [0.14, 0.02], [0.13, 0.04], [0, 0.04]], 0, 0, 0, BRONZE), ring(0.135, 0.014, 0, 0.55, 0, GILT), ring(0.115, 0.012, 0, 0.3, 0, BRONZE)]
    for k in range(7):
        t = math.tau * k / 7
        c, q = math.cos(t), math.sin(t)
        parts.append(whip([[0.125 * c, 0.03, 0.125 * q], [0.1 * math.cos(t + 0.3), 0.2, 0.1 * math.sin(t + 0.3)], [0.115 * math.cos(t + 0.1), 0.4, 0.115 * math.sin(t + 0.1)], [0.128 * c, 0.56, 0.128 * q], [0.165 * c, 0.64, 0.165 * q]], 0.009, BRONZE))
    return prop([*parts, hit(0.28, 0.6, 0.28, 0, 0, 0)], script="hotel/umbrella_stand", merge=True)


def lift_frame():
    """Stems round the elevator's opening, under a peacock's tail."""
    parts = frame(1.42, 2.6, thick=0.04, leaves=False)
    for i in range(-5, 6):
        t = math.radians(i * 15)
        x, y, long = math.sin(t), math.cos(t), 0.62 - 0.012 * abs(i)
        parts.append(whip([[0.06 * x, 2.84 + 0.06 * y, 0.0], [long * 0.5 * x, 2.84 + long * 0.5 * y, 0.015], [long * x, 2.84 + long * y, 0.0]], 0.006, GILT, sides=5))
        for r, d, mat in ((0.058, 0.004, GILT), (0.045, 0.008, "#1f7a78 r0.25"), (0.024, 0.012, "#122c50 r0.2")):
            parts.append(lathe([[0, 0], [r, 0], [r * 0.96, d], [0, d * 1.3]], long * x, 2.84 + long * y, 0.012, mat, sides=14, turn=[90, 0, 0]))
    return prop(parts, merge=True, lods=True)


# --- The cloakroom


def hatch():
    """The counter through the hatch. +Z is the guests' side."""
    parts = [b(1.78, 0.032, 0.62, 0, 1.0, -0.12, WOOD, r=0.012), b(1.74, 0.07, 0.03, 0, 0.93, 0.165, WOOD, r=0.01), b(1.6, 0.92, 0.36, 0, 0, -0.29, WOOD, r=0.02)]
    parts += [{**q, "at": [q["at"][0], rn(q["at"][1] + 1.0), rn(q["at"][2] + 0.11)]} for q in frame(1.7, 1.27, thick=0.034)]
    # A roll of tickets, a dish of pins and a jar of odd buttons.
    parts += [lathe([[0.012, 0], [0.045, 0], [0.045, 0.03], [0.012, 0.03], [0.012, 0]], 0.62, 1.05, -0.3, "#d8a24a r0.8", sides=20, turn=[90, 0, 0]), b(0.05, 0.02, 0.04, 0.62, 1.03, -0.3, BRASS, r=0.004), b(0.032, 0.0015, 0.09, 0.62, 1.031, -0.25, "#d8a24a r0.8"),
              lathe([[0, 0], [0.045, 0], [0.05, 0.02], [0.05, 0.11], [0.04, 0.13], [0.04, 0.15], [0, 0.15]], -0.66, 1.03, -0.32, GLASS, sides=16)]
    parts += [sph(0.022, 0.009, 0.022, -0.66 + 0.026 * math.cos(k * 2.4), 1.036 + 0.006 * k, -0.32 + 0.026 * math.sin(k * 2.4), ("#c9b27a r0.4", "#7a2a22 r0.4", "#e8e2d0 r0.3", "#1f6468 r0.3")[k % 4], sides=8) for k in range(14)]
    parts += [hit(1.78, 0.03, 0.62, 0, 1.0, -0.12), hit(1.6, 1.0, 0.36, 0, 0, -0.29)]
    return prop(parts, script="restaurant/foyer/hatch", merge=True)


def loop_path(half, r, y, n=10):
    out = [[-half, y, r], [half, y, r]]
    out += [[half + r * math.sin(math.pi * i / n), y, r * math.cos(math.pi * i / n)] for i in range(1, n)]
    out += [[half, y, -r], [-half, y, -r]]
    out += [[-half - r * math.sin(math.pi * i / n), y, -r * math.cos(math.pi * i / n)] for i in range(1, n)]
    return out + [[-half, y, r]]


def rail():
    """The turning rail. Coats go round on it, in front along +Z and back along the wall."""
    parts = [tube(loop_path(1.35, 0.3, 1.9), 0.016, BRASS), tube(loop_path(1.35, 0.3, 1.97), 0.01, GILT, sides=6)]
    for x in (-1.35, 0, 1.35): # It hangs from the ceiling, so the floor below stays free.
        parts += [whip([[x, 3.68, 0], [x, 2.6, 0], [x, 2.2, 0], [x, 2.02, 0.12], [x, 1.94, 0.28]], 0.014, GILT), whip([[x, 2.4, 0], [x, 2.12, -0.05], [x, 1.94, -0.28]], 0.011, GILT), lathe([[0, 0], [0.05, 0], [0.07, 0.03], [0, 0.03]], x, 3.67, 0, GILT, sides=14)]
    parts += [lathe([[0, 0], [0.09, 0], [0.09, 0.02], [0.03, 0.06], [0.022, 0.2], [0.02, 1.0], [0, 1.02]], 1.92, 0, 0.42, IRON, sides=14), whip([[1.92, 1.0, 0.42], [1.9, 1.5, 0.36], [1.78, 1.85, 0.2], [1.64, 1.93, 0.05]], 0.016, IRON), b(0.12, 0.14, 0.1, 1.92, 0.96, 0.42, IRON, r=0.02), hit(0.12, 1.1, 0.12, 1.92, 0, 0.42), hit(3.3, 1.2, 0.72, 0, 0.7, 0)]
    return prop(parts, script="restaurant/foyer/rail", merge=True)


def pegs():
    """Nine numbered hooks for guests who come every night, over a bench."""
    parts = [b(1.9, 0.2, 0.03, 0, 1.66, 0, WOOD, r=0.01), b(1.94, 0.03, 0.16, 0, 1.87, 0.06, WOOD, r=0.01), b(1.8, 0.05, 0.34, 0, 0.42, 0.18, WOOD, r=0.02), b(1.7, 0.04, 0.3, 0, 0.465, 0.18, VELVET, r=0.018)]
    for k in range(9):
        x = -0.8 + 0.2 * k
        parts += [whip([[x, 1.74, 0.01], [x, 1.71, 0.05], [x, 1.70, 0.085], [x, 1.735, 0.1]], 0.007, BRASS), whip([[x, 1.76, 0.01], [x, 1.8, 0.07], [x, 1.84, 0.11]], 0.007, BRASS), sph(0.02, 0.02, 0.02, x, 1.83, 0.11, BRASS, sides=8)]
    parts += [whip([[i * 0.82, 0, 0.3], [i * 0.78, 0.2, 0.27], [i * 0.82, 0.43, 0.29]], 0.018, WOOD) for i in (-1, 1)] + [whip([[i * 0.82, 0, 0.06], [i * 0.8, 0.43, 0.06]], 0.018, WOOD) for i in (-1, 1)]
    parts += [hit(1.8, 0.48, 0.36, 0, 0, 0.18)]
    return prop(parts, script="restaurant/foyer/pegs", merge=True, seats=[{"at": [x, 0.5, 0.2], "size": [0.8, 0.95, 0.36]} for x in (-0.44, 0.44)])


def hat_cabinet():
    """A cabinet of lost things under a shelf of hats, with a glass to try them on in."""
    w = 2.3
    parts = [b(w, 0.82, 0.38, 0, 0.06, 0, WOOD, r=0.02), b(w - 0.1, 0.06, 0.34, 0, 0, -0.01, WOOD), b(w + 0.06, 0.035, 0.44, 0, 0.88, 0.01, WOOD, r=0.014), b(w - 0.3, 0.72, 0.012, 0, 1.14, -0.18, MIRROR)]
    parts += [{**q, "at": [q["at"][0], rn(q["at"][1] + 1.14), rn(q["at"][2] - 0.17)]} for q in frame(w - 0.34, 0.7, thick=0.026)]
    parts += [hit(w, 0.91, 0.42, 0, 0, 0)]
    return prop(parts, script="restaurant/foyer/lost", merge=True)


def hat_boxes():
    parts = []
    for y, d, h, x, z, mat, band in ((0, 0.46, 0.26, 0, 0, "#d8c6a0 r0.8", PLUM), (0.27, 0.4, 0.22, 0.02, 0.01, "#1f6468 r0.7", GILT), (0.5, 0.34, 0.2, -0.02, 0.0, "#e8dcc4 r0.8", "#7a2a3a r0.7"), (0.71, 0.24, 0.13, 0.02, 0.02, PLUM, GILT)):
        parts += [cyl(d, h, x, y, z, mat), cyl(d + 0.014, 0.06, x, y + h - 0.05, z, mat), cyl(d + 0.018, 0.014, x, y + h - 0.05, z, band), b(0.02, h - 0.05, d + 0.006, x, y, z, band)]
    return prop([*parts, hit(0.46, 0.84, 0.46, 0, 0, 0)], merge=True)


def stool(h=0.62):
    parts = [lathe([[0, 0], [0.16, 0], [0.18, 0.03], [0.16, 0.06], [0, 0.075]], 0, h - 0.07, 0, VELVET_), lathe([[0, 0], [0.165, 0], [0.17, 0.02], [0, 0.02]], 0, h - 0.09, 0, WOOD_)]
    parts += [whip([[0.19 * math.cos(t), 0, 0.19 * math.sin(t)], [0.12 * math.cos(t), h * 0.5, 0.12 * math.sin(t)], [0.14 * math.cos(t), h - 0.08, 0.14 * math.sin(t)]], 0.014, WOOD_) for t in (math.pi / 4 + math.pi / 2 * k for k in range(4))]
    return prop([*parts, ring(0.15, 0.012, 0, h * 0.3, 0, WOOD_), hit(0.32, h, 0.32, 0, 0, 0)], merge=True, seats=[{"at": [0, h, 0], "size": [0.4, h + 0.35, 0.4]}])


# --- The washroom


def tiles(w, h=1.16):
    parts = [b(w, h, 0.02, 0, 0, 0, TILE), b(w, 0.11, 0.026, 0, h - 0.15, 0, CERAMIC), b(w, 0.035, 0.045, 0, h, 0.004, CERAMIC, r=0.012), b(w, 0.16, 0.034, 0, 0, 0, CERAMIC, r=0.006)]
    for i in range(round(w / 0.25)):
        x = -w / 2 + 0.125 + 0.25 * i
        parts += [b(0.012, 0.075, 0.006, x + 0.016 * k, h - 0.135 - 0.006 * abs(k), 0.015, GILT if k == 0 else "#e8dcb8 r0.3", r=0.003, turn=[0, 0, -26 * k]) for k in (-1, 0, 1)]
    return prop(parts, merge=True)


def basins():
    """Three marble bowls on one long slab. The taps are props of their own."""
    parts = [b(3.7, 0.05, 0.56, 0, 0.81, 0, MARBLE, r=0.018), b(3.7, 0.12, 0.03, 0, 0.86, -0.265, MARBLE, r=0.008), b(3.5, 0.09, 0.44, 0, 0.72, -0.03, WOOD, r=0.02)]
    for x in (-1.2, 0, 1.2):
        parts += [lathe([[0.05, 0], [0.13, 0.004], [0.195, 0.05], [0.21, 0.098], [0.2, 0.1], [0.18, 0.055], [0.11, 0.018], [0, 0.014]], x, 0.86, 0.06, MARBLE, sides=28), cyl(0.036, 0.004, x, 0.875, 0.06, BRASS), lathe([[0, 0], [0.032, 0], [0.036, 0.012], [0.03, 0.026], [0, 0.028]], x + 0.33, 0.86, 0.1, "#dcd3a4 r0.5", sides=14)]
    for x in (-1.75, -0.6, 0.6, 1.75):
        parts += [whip([[x, 0.76, 0.16], [x, 0.6, 0.21], [x, 0.3, 0.1], [x, 0.1, 0.06], [x, 0, 0.12]], 0.026, WOOD, sides=8), whip([[x, 0.74, -0.2], [x, 0, -0.2]], 0.024, WOOD, sides=8)]
    parts += [whip([[a, 0.7, 0.18], [a + 0.25, 0.62, 0.19], [a + 0.58, 0.72, 0.19], [a + 0.9, 0.62, 0.19], [a + 1.15, 0.7, 0.18]], 0.012, GILT) for a in (-1.75, -0.575, 0.6)]
    return prop([*parts, hit(3.7, 0.86, 0.56, 0, 0, 0)], merge=True)


def stalls():
    """Three closets of wood and opal glass. Their doors are props of their own."""
    parts, high, deep = [], 2.15, 1.52
    for k in range(4):
        x = -1.47 + 0.98 * k
        if k: # The first has the wall of the room.
            parts += [s(0.035, high - 0.12, deep, x, 0.12, 0, WOOD, r=0.008), b(0.05, 0.05, deep + 0.04, x, high, 0, WOOD, r=0.016)]
        parts += [s(0.16, high, 0.045, x if k not in (0, 3) else x + (0.06 if k == 0 else -0.06), 0, deep / 2, WOOD, r=0.01), whip([[x, 0, 0.78], [x - 0.02, 0.8, 0.79], [x + 0.02, 1.7, 0.79], [x, 2.3, 0.79]], 0.018, GILT), lily(x, 2.28, 0.79, 0.05)]
    for k in range(3):
        x = -0.98 + 0.98 * k
        parts += [b(0.98, 0.1, 0.045, x, high - 0.02, deep / 2, WOOD, r=0.01), whip([[x - 0.42, 2.2, 0.77], [x - 0.2, 2.3, 0.77], [x, 2.38, 0.77], [x + 0.2, 2.3, 0.77], [x + 0.42, 2.2, 0.77]], 0.016, WOOD), *fleuron(x, 2.3, 0.78, 0.1)]
        # Linen paper in a holder within reach.
        parts += [cyl(0.1, 0.1, x + 0.4, 0.72, -0.12, "#f4eee0 r0.9", turn=[90, 0, 0]), whip([[x + 0.46, 0.86, -0.12], [x + 0.42, 0.86, -0.12], [x + 0.4, 0.78, -0.12]], 0.006, BRASS)]
    return prop(parts, script="restaurant/foyer/stalls", merge=True)


def toilet():
    return prop([hit(0.34, 0.42, 0.6, 0, 0, -0.01), b(0.46, 0.34, 0.17, 0, 1.76, -0.245, WOOD_, r=0.02), b(0.47, 0.012, 0.18, 0, 2.06, -0.245, GILT), b(0.47, 0.012, 0.18, 0, 1.79, -0.245, GILT), *fleuron(0, 1.86, -0.155, 0.12),
                 b(0.02, 0.2, 0.12, -0.18, 1.58, -0.27, BRASS), b(0.02, 0.2, 0.12, 0.18, 1.58, -0.27, BRASS), cyl(0.045, 1.42, 0, 0.36, -0.27, BRASS), b(0.2, 0.012, 0.02, 0.1, 1.785, -0.2, BRASS)], script="hotel/room_toilet", merge=True)


def dresser():
    """The perfume table, with a glass in three leaves."""
    parts = [b(1.24, 0.035, 0.44, 0, 0.74, 0, MARBLE, r=0.014), b(1.14, 0.1, 0.36, 0, 0.64, -0.02, WOOD, r=0.02), b(0.46, 0.7, 0.012, 0, 0.86, -0.17, MIRROR)]
    parts += [{**q, "at": [q["at"][0], rn(q["at"][1] + 0.86), rn(q["at"][2] - 0.165)]} for q in frame(0.44, 0.68, thick=0.018)]
    for i in (-1, 1):
        parts += [b(0.3, 0.56, 0.01, i * 0.41, 0.88, -0.12, MIRROR, turn=[0, -22 * i, 0]), whip([[i * 0.54, 0.8, -0.06], [i * 0.565, 1.1, -0.06], [i * 0.53, 1.44, -0.06], [i * 0.4, 1.5, -0.11], [i * 0.27, 1.46, -0.16]], 0.016, WOOD), whip([[i * 0.52, 0.66, 0.14], [i * 0.54, 0.4, 0.18], [i * 0.46, 0.15, 0.1], [i * 0.5, 0, 0.16]], 0.02, WOOD, sides=8), whip([[i * 0.5, 0.66, -0.17], [i * 0.5, 0, -0.17]], 0.02, WOOD)]
    parts += [lathe([[0, 0], [0.42, 0], [0.42, 0.008], [0, 0.008]], 0, 0.775, 0.06, SILVER, sides=4), hit(1.24, 0.78, 0.44, 0, 0, 0)]
    parts = [q for q in parts if q.get("sides") != 4]
    parts += [b(1.0, 0.008, 0.2, 0, 0.775, 0.08, SILVER, r=0.003)]
    return prop(parts, script="restaurant/foyer/perfume", merge=True)


def attendant():
    """The attendant's table: linen, a hamper and the dish for tips."""
    parts = [b(0.86, 0.03, 0.42, 0, 0.77, 0, MARBLE, r=0.012), b(0.78, 0.08, 0.34, 0, 0.69, 0, WOOD, r=0.02)]
    parts += [whip([[i * 0.36, 0.7, k * 0.13], [i * 0.38, 0.4, k * 0.16], [i * 0.32, 0.15, k * 0.1], [i * 0.36, 0, k * 0.14]], 0.018, WOOD) for i in (-1, 1) for k in (-1, 1)]
    parts += [lathe([[0, 0], [0.13, 0], [0.16, 0.3], [0.165, 0.34], [0.15, 0.34], [0.145, 0.3], [0.12, 0.03], [0, 0.03]], 0.12, 0.0, 0, "#a98a5a r0.9", sides=18), ring(0.167, 0.02, 0.12, 0.33, 0, "#7a5c34 r0.9")]
    parts += [lathe([[0, 0], [0.05, 0], [0.085, 0.012], [0.09, 0.018], [0.082, 0.015], [0, 0.006]], 0.24, 0.8, 0.08, SILVER, sides=20), hit(0.86, 0.8, 0.42, 0, 0, 0)]
    return prop(parts, script="restaurant/foyer/attendant", merge=True)


def scale():
    """A penny scale in the shape of a lily: the pillar is its stem, the dial its flower."""
    parts = [b(0.46, 0.08, 0.56, 0, 0, 0.08, IRON, r=0.02), b(0.36, 0.015, 0.36, 0, 0.08, 0.14, "#2a2622 r0.95", r=0.005), lathe([[0, 0], [0.12, 0], [0.1, 0.06], [0.055, 0.2], [0.045, 0.7], [0.07, 1.0], [0.1, 1.1], [0, 1.12]], 0, 0.07, -0.1, CERAMIC, sides=20),
             lathe([[0, 0], [0.2, 0], [0.215, 0.02], [0.215, 0.1], [0.18, 0.13], [0, 0.13]], 0, 1.27, -0.1, GILT, sides=32, turn=[90, 0, 0]), lathe([[0, 0], [0.178, 0], [0.178, 0.003], [0, 0.003]], 0, 1.3335, -0.0335, CARD, sides=32, turn=[90, 0, 0])]
    parts += [whip([[i * 0.04, 0.3, -0.06], [i * 0.16, 0.6, -0.05], [i * 0.08, 0.95, -0.05], [i * 0.2, 1.13, -0.06], [i * 0.26, 1.34, -0.08], [i * 0.17, 1.55, -0.08], [0, 1.6, -0.08]], 0.014, GILT) for i in (-1, 1)]
    parts += [*fleuron(0, 1.54, -0.06, 0.15), b(0.13, 0.05, 0.05, 0, 0.98, 0.0, BRASS, r=0.01), b(0.1, 0.006, 0.004, 0, 1.0, 0.026, INK)]
    return prop([*parts, hit(0.46, 0.08, 0.56, 0, 0, 0.08), hit(0.3, 1.5, 0.2, 0, 0.08, -0.12)], script="restaurant/foyer/scale", merge=True)


def shoeshine():
    """A throne on a step, with two bronze soles to put one's shoes on."""
    parts = [s(0.86, 0.24, 0.94, 0, 0, 0, WOOD, r=0.015), b(0.9, 0.025, 0.98, 0, 0.24, 0, CARPET, r=0.008), b(0.62, 0.42, 0.44, 0, 0.26, -0.2, WOOD, r=0.03), b(0.58, 0.1, 0.46, 0, 0.68, -0.18, VELVET, r=0.04), b(0.56, 0.62, 0.1, 0, 0.82, -0.4, VELVET, r=0.04, turn=[-6, 0, 0])]
    parts += [whip([[i * 0.31, 0.3, -0.42], [i * 0.33, 0.8, -0.42], [i * 0.3, 1.4, -0.47], [i * 0.14, 1.52, -0.48], [0, 1.6, -0.48]], 0.024, WOOD, sides=8) for i in (-1, 1)] + [whip([[i * 0.33, 0.3, 0.04], [i * 0.36, 0.75, 0.06], [i * 0.34, 0.96, 0.0], [i * 0.33, 0.95, -0.4]], 0.022, WOOD, sides=8) for i in (-1, 1)]
    for i in (-1, 1):
        parts += [whip([[i * 0.13, 0.26, 0.24], [i * 0.13, 0.38, 0.27], [i * 0.13, 0.46, 0.27]], 0.016, BRONZE), b(0.075, 0.018, 0.24, i * 0.13, 0.46, 0.28, BRONZE, r=0.008, turn=[12, 0, 0])]
    parts += [*fleuron(0, 1.5, -0.45, 0.14), b(0.18, 0.13, 0.14, 0.31, 0.265, 0.34, WOOD_, r=0.01), hit(0.64, 0.72, 0.46, 0, 0.26, -0.2), hit(0.62, 0.75, 0.1, 0, 0.8, -0.42)]
    return prop(parts, script="restaurant/foyer/shoeshine", merge=True, seats=[{"at": [0, 0.79, -0.14], "size": [0.6, 1.5, 0.5]}])


PROPS = {
    "rest_foyer_dado_70": dado(0.7), "rest_foyer_dado_75": dado(0.75), "rest_foyer_dado_90": dado(0.9),
    "rest_foyer_palm": palm(), "rest_foyer_banquette": banquette(), "rest_foyer_torchere": torchere(), "rest_foyer_lamp": ceiling_lamp(), "rest_foyer_lift_frame": lift_frame(),
    "rest_foyer_sign": prop([], script="restaurant/foyer/sign"),
    "rest_foyer_console": console(), "rest_foyer_guest_book": prop([], script="restaurant/foyer/guest_book"), "rest_foyer_desk": desk(), "rest_foyer_phone": phone(), "rest_foyer_book": prop([], script="restaurant/foyer/book"),
    "rest_foyer_bell": prop([], script="restaurant/foyer/bell"), "rest_foyer_mirror": mirror(0.95, 1.8, 0.34), "rest_foyer_menu_case": menu_case(), "rest_foyer_tube": speaking_tube(), "rest_foyer_umbrellas": umbrella_stand(),
    "rest_foyer_plaster": prop([b(1.9, 2.72, 0.006, 0, 0, 0, PLASTER)]), "rest_foyer_hatch": hatch(), "rest_foyer_rail": rail(), "rest_foyer_pegs": pegs(), "rest_foyer_hat_cabinet": hat_cabinet(), "rest_foyer_hat": prop([], script="restaurant/foyer/hat"), "rest_foyer_hat_boxes": hat_boxes(), "rest_foyer_stool": stool(),
    "rest_foyer_tiles_100": tiles(1.0), "rest_foyer_tiles_200": tiles(2.0), "rest_foyer_basins": basins(), "rest_foyer_tap": prop([], script="tap"), "rest_foyer_long_mirror": mirror(3.6, 1.25, 1.1),
    "rest_foyer_stalls": stalls(), "rest_foyer_toilet": toilet(), "rest_foyer_dresser": dresser(), "rest_foyer_attendant": attendant(), "rest_foyer_scale": scale(), "rest_foyer_shoeshine": shoeshine(), "rest_foyer_low_stool": stool(0.46),
}
PROPS = {name: plain(made) for name, made in PROPS.items()}


def facing(wall_, along, off=0.0):
    """Where something stands on a wall: x, z and yaw, `off` meters into the room from its face."""
    line, way = {"N": (1.3, 1), "S": (5.5, -1), "W": (-6, 1), "E": (8, -1), "cN": (1.3, 1), "cS": (5.5, -1), "cW": (-12, 1), "cE": (-6, -1), "wN": (1.3, 1), "wS": (5.5, -1), "wW": (-19.95, 1), "wE": (-12, -1)}[wall_]
    at = line + way * (FACE + off)
    return (along, at, 0 if way > 0 else 180) if wall_[-1] in "NS" else (at, along, 90 * way)


def on_wall(id, kind, wall_, along, y=None, off=0.0, **k):
    x, z, yaw = facing(wall_, along, off)
    return P(id, kind, x, z, yaw, y, **k)


def run(id, wall_, start, *kinds):
    """Paneling side by side along a wall, from `start` on."""
    out = []
    for i, kind in enumerate(kinds):
        w = int(kind.rsplit("_", 1)[1]) / 100
        out.append(on_wall(f"{id}_{i + 1}", kind, wall_, start + w / 2))
        start += w
    return out


D1, D70, D75, D90, T1, T2 = "rest_dado_100", "rest_foyer_dado_70", "rest_foyer_dado_75", "rest_foyer_dado_90", "rest_foyer_tiles_100", "rest_foyer_tiles_200"

PLACES = [
    # The foyer
    *run("foyer_dado_n", "N", -5.9, D1, D1, D1, D1, D1), *run("foyer_dado_ne", "N", 0.9, *[D1] * 7), *run("foyer_dado_s", "S", -5.9, D1, D1, D1, D70), *run("foyer_dado_se", "S", 2.2, D70, *[D1] * 5),
    *run("foyer_dado_w", "W", 1.4, D1, D1, D90), *run("foyer_dado_e", "E", 1.4, D75, D75), *run("foyer_dado_e2", "E", 3.89, D75, D75),
    on_wall("foyer_cloak_plaster", "rest_foyer_plaster", "cN", -7.05, 0.97, off=-0.003), # The elevator's wall wears the foyer's paper. Here it is plain, as beside it.
    P("foyer_sign", "rest_foyer_sign", 0, 5.39, 180, 3.34),
    P("foyer_lift_frame", "rest_foyer_lift_frame", 0, 1.42, 0),
    P("foyer_torchere_w", "rest_foyer_torchere", -2.52, 5.17, 180), P("foyer_torchere_e", "rest_foyer_torchere", 2.52, 5.17, 160),
    on_wall("foyer_desk", "rest_foyer_desk", "S", -3.8, off=0.255), P("foyer_phone", "rest_foyer_phone", -3.02, 5.1, 170, 0.985), P("foyer_book", "rest_foyer_book", -3.72, 5.06, 180, 0.985), P("foyer_bell", "rest_foyer_bell", -4.35, 5.02, 180, 0.985),
    on_wall("foyer_console", "rest_foyer_console", "S", 3.4, off=0.205), P("foyer_guest_book", "rest_foyer_guest_book", 3.62, 5.17, 180, 0.86),
    on_wall("foyer_banquette_s", "rest_foyer_banquette", "S", 5.35, off=0.3), P("foyer_palm_se", "rest_foyer_palm", 7.35, 4.95, 0),
    on_wall("foyer_banquette_n", "rest_foyer_banquette", "N", 5.75, off=0.3), P("foyer_palm_ne", "rest_foyer_palm", 7.4, 1.85, 130), on_wall("foyer_mirror", "rest_foyer_mirror", "N", 2.75, off=0.03), P("foyer_umbrellas", "rest_foyer_umbrellas", 1.9, 1.62, 20),
    on_wall("foyer_menu", "rest_foyer_menu_case", "N", 4.05, off=0.0),
    P("foyer_palm_nw", "rest_foyer_palm", -1.95, 1.85, 220), on_wall("foyer_banquette_w", "rest_foyer_banquette", "N", -3.4, off=0.3), on_wall("foyer_tube", "rest_foyer_tube", "N", -4.85, off=0.045),
    on_wall("foyer_sconce_nw", "rest_sconce", "N", -3.4, 1.7), on_wall("foyer_sconce_ne", "rest_sconce", "N", 5.75, 1.7), on_wall("foyer_sconce_e", "rest_sconce", "E", 2.2, 1.7), on_wall("foyer_sconce_e2", "rest_sconce", "E", 4.6, 1.7),
    *[P(f"foyer_lamp_{i + 1}", "rest_foyer_lamp", x, 3.4, 20 * i, 3.7) for i, x in enumerate((-3.6, 3.6, 6.6))],
    on_wall("foyer_frame_e", "rest_door_frame", "E", 3.4), on_wall("foyer_frame_w", "rest_door_frame", "W", 4.75),
    # The cloakroom
    P("foyer_hatch", "rest_foyer_hatch", -6, 2.65, 90),
    *run("foyer_cloak_dado_w", "cW", 1.4, D1, D1, D1, D1), *run("foyer_cloak_dado_s", "cS", -11.9, *[D1] * 5, D75), *run("foyer_cloak_dado_n", "cN", -9.4, *[D1] * 3), *run("foyer_cloak_dado_n2", "cN", -11.75, D1),
    on_wall("foyer_rail", "rest_foyer_rail", "cS", -9.6, off=0.62), on_wall("foyer_pegs", "rest_foyer_pegs", "cW", 2.95, off=0.03), on_wall("foyer_hat_cabinet", "rest_foyer_hat_cabinet", "cN", -8.05, off=0.23),
    *[P(f"foyer_hat_{sort}", "rest_foyer_hat", x, 1.68, yaw, 0.915, sort=sort) for x, yaw, sort in ((-9.0, 14, "top"), (-8.62, -10, "boater"), (-8.24, 20, "plume"), (-7.86, -8, "bowler"), (-7.48, 10, "toque"), (-7.12, -20, "diver"))],
    P("foyer_hat_boxes", "rest_foyer_hat_boxes", -11.55, 1.76, 25), P("foyer_rose_stool", "rest_foyer_stool", -7.02, 3.1, 0), P("foyer_cloak_lamp", "rest_foyer_lamp", -8.9, 2.9, 0, 3.7),
    paper("foyer_rose_note", -6.34, 2.36, 95, 1.033, "restaurant_foyer/rose_notes"), paper("foyer_rose_ivy", -6.36, 3.02, 78, 1.033, "restaurant_foyer/rose_ivy"),
    on_wall("foyer_cloak_sconce", "rest_sconce", "cW", 4.35, 1.7), on_wall("foyer_cloak_frame", "rest_door_frame", "cE", 4.75), on_wall("foyer_cloak_frame_n", "rest_door_frame", "cN", -10),
    # The washroom
    *run("foyer_tiles_n", "wN", -16.9, T2, T2), *run("foyer_tiles_s", "wS", -19.85, T2, T2, T1), *run("foyer_tiles_s2", "wS", -13.4, T1), *run("foyer_tiles_w", "wW", 3.0, T1, T1), *run("foyer_tiles_e", "wE", 1.4, T2, T2),
    on_wall("foyer_basins", "rest_foyer_basins", "wN", -14.5, off=0.29), on_wall("foyer_long_mirror", "rest_foyer_long_mirror", "wN", -14.5, off=0.035),
    *[P(f"foyer_tap_{i + 1}", "rest_foyer_tap", -14.5 + x, 1.7, 0, spout=[0, 1.06, 0.05], fall=0.17) for i, x in enumerate((-1.2, 0, 1.2))],
    P("foyer_stalls", "rest_foyer_stalls", -18.37, 2.17, 0), *[P(f"foyer_toilet_{i + 1}", "rest_foyer_toilet", -19.35 + 0.98 * i, 1.75, 0) for i in range(3)],
    on_wall("foyer_dresser", "rest_foyer_dresser", "wE", 3.05, off=0.23), P("foyer_dresser_stool", "rest_foyer_low_stool", -12.98, 3.05, 0), on_wall("foyer_attendant", "rest_foyer_attendant", "wE", 4.65, off=0.22),
    on_wall("foyer_scale", "rest_foyer_scale", "wS", -15.15, off=0.26), on_wall("foyer_shoeshine", "rest_foyer_shoeshine", "wS", -17.5, off=0.5), P("foyer_wash_palm", "rest_foyer_palm", -19.35, 4.95, 60),
    on_wall("foyer_wash_frame", "rest_door_frame", "wS", -14), on_wall("foyer_wash_sconce_1", "rest_sconce", "wN", -16.62, 1.75), on_wall("foyer_wash_sconce_2", "rest_sconce", "wN", -12.4, 1.75), on_wall("foyer_wash_sconce_3", "rest_sconce", "wS", -18.4, 1.9), on_wall("foyer_wash_sconce_4", "rest_sconce", "wE", 3.95, 1.75),
    P("foyer_wash_lamp_1", "rest_foyer_lamp", -14.3, 3.4, 10, 3.7), P("foyer_wash_lamp_2", "rest_foyer_lamp", -17.8, 3.8, 0, 3.7),
]

LIGHTS = [
    glow("foyer_west", -3.7, 3.5, 2.6, 0.95), glow("foyer_east", 3.7, 3.5, 2.6, 0.95), glow("foyer_far_east", 6.7, 3.4, 2.6, 0.7, 5), glow("foyer_door", 0, 4.6, 3.1, 0.6, 4),
    glow("foyer_cloak", -8.9, 2.8, 2.6, 1.0), glow("foyer_cloak_counter", -6.9, 3.2, 2.3, 0.6, 4), glow("foyer_wash", -14.3, 3.3, 2.6, 1.0), glow("foyer_wash_west", -17.8, 3.8, 2.6, 0.9), glow("foyer_closets", -18.4, 2.3, 2.9, 0.5, 4),
]


def view(name, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    view("arrival", 0, 1.9, 180, 4), view("west", 1.2, 3.4, 75), view("east", -1.5, 3.4, -80), view("desk", -3.8, 3.7, 180, -6), view("plaque", 3.4, 3.7, 180, -2), view("north", 3.2, 4.8, 20, 0),
    view("cloakroom", -7.0, 4.7, 60, -4), view("coats", -9.6, 2.6, 180, -6), view("hats", -8.2, 3.5, 5, -8), view("hatch", -4.4, 2.7, 90, -4), view("washroom", -12.7, 5.0, 60, -5), view("washroom_east", -18.6, 3.6, -80, -4), view("shoeshine", -16.4, 2.7, 165, -6),
    view("seating", -3.8, 3.7, 180, 0, station="Generated/Props/FoyerDesk/Station", use=True), view("brushing", -9.6, 2.6, 180, 0, station="Generated/Props/FoyerRail/Station", use=True),
]
