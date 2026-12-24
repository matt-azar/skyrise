"""The recording booth behind the stage: a homemade studio of 1947. The lathe that cuts a record, the
mixing desk under the window on the stage, the machine that plays it back, and the rack that keeps it.
What moves is in game/props/jazz_club/booth/.
"""
import random

from jazz_kit import *

dice = random.Random(47)
S = "jazz_club/booth/"
WRINKLE, DARKNAVY = "#222b47 r0.72 m0.15", "#141a2e r0.7"
STEEL, CASTING = "#8f959a r0.32 m0.9", "#3b4348 r0.5 m0.45"
BAKELITE, FELT, CARD = "#17130f r0.24", "#1b2745 r0.95", "#e8dcbc r0.85"
CORK, QUILT, PLY = "#a27a4e r0.95", "#3a4568 r0.95", "#b98f5c r0.55"
PULP = "#b49a70 r0.92" # Plain cardboard.


def rodx(d, long, x, y, z, mat, **k):
    """A round bar along x with its middle at a point."""
    return cyl(d, long, x, y - long / 2, z, mat, turn=[0, 0, 90], **k)


def rodz(d, long, x, y, z, mat, **k):
    return cyl(d, long, x, y - long / 2, z, mat, turn=[90, 0, 0], **k)


def screws(points, mat=STEEL, d=0.012):
    return [rodz(d, 0.004, x, y, z, mat) for x, y, z in points]


def trim(w, h, x, y, z, mat=COPPER_PAINT, t=0.008):
    """A thin raised frame on a face toward +Z."""
    return [b(w, t, 0.005, x, y, z, mat), b(w, t, 0.005, x, y + h - t, z, mat), b(t, h, 0.005, x - w / 2 + t / 2, y, z, mat), b(t, h, 0.005, x + w / 2 - t / 2, y, z, mat)]


def legs(w, d, h, mat=WOOD, t=0.05):
    return [lathe([[t * 0.32, 0], [t * 0.36, 0.02], [t * 0.5, h * 0.75], [t * 0.52, h]], x, 0, z, mat, sides=10) for x in (-w / 2, w / 2) for z in (-d / 2, d / 2)]


def grille(w, h, x, y, z, n=9):
    """A speaker behind cloth, with bars in front like a radio's."""
    parts = [b(w, h, 0.004, x, y, z, "#5b4a33 r0.98")]
    return parts + [b(0.012, h, 0.012, x - w / 2 + w * (i + 0.5) / n, y, z + 0.004, WOOD_LOOSE) for i in range(n)]


# --- The mixing desk. The sitter faces -Z and the stage.

def console():
    parts = [hit(1.9, 0.74, 0.62, 0, 0, -0.08), hit(1.62, 0.42, 0.2, 0, 0.74, -0.3)]
    for k in (-1, 1):
        parts += [b(0.4, 0.68, 0.56, k * 0.72, 0.02, -0.1, WRINKLE, r=0.012), b(0.42, 0.03, 0.58, k * 0.72, 0, -0.1, BLACK)]
        parts += [b(0.004, 0.006, 0.24, k * 0.921, 0.42 + i * 0.022, -0.1, BLACK) for i in range(7)] # Louvers, for the heat of the tubes.
    parts += [b(1.9, 0.042, 0.72, 0, 0.7, -0.06, WOOD, r=0.012), b(1.9, 0.012, 0.012, 0, 0.715, 0.302, COPPER_PAINT), b(1.0, 0.42, 0.02, 0, 0.26, -0.34, DARKNAVY)]
    parts += [b(1.1, 0.03, 0.05, 0, 0.14, -0.1, COPPER_PAINT, r=0.012)] # To put feet on.
    # The sloped panel's case, and the bridge that holds the meter.
    side = [[-0.2, 0], [0.2, 0], [0.2, 0.03], [-0.17, 0.165], [-0.2, 0.165]]
    parts += [prism(side, 0.022, k * 0.762, 0.742, -0.02, WOOD_LOOSE, turn=[0, -90, 0]) for k in (-1, 1)]
    parts += [b(1.5, 0.012, 0.385, 0, 0.826, -0.005, WRINKLE, turn=[20.0, 0, 0]), b(1.5, 0.05, 0.012, 0, 0.742, 0.17, WOOD_LOOSE)]
    parts += [b(1.62, 0.3, 0.17, 0, 0.88, -0.3, WRINKLE, r=0.012), b(1.62, 0.14, 0.16, 0, 0.742, -0.3, WRINKLE), b(1.66, 0.022, 0.2, 0, 1.178, -0.3, WOOD, r=0.008), b(1.6, 0.006, 0.004, 0, 0.9, -0.214, COPPER_PAINT), b(1.6, 0.006, 0.004, 0, 1.158, -0.214, COPPER_PAINT)]
    parts += [b(0.44, 0.25, 0.03, 0, 0.905, -0.215, BAKELITE, r=0.012)] # Round the meter.
    parts += [q for q in grille(0.32, 0.2, -0.58, 0.93, -0.213, 9)] + trim(0.35, 0.23, -0.58, 0.915, -0.212)
    for row in range(4): # The jack field, with three cords left in.
        parts += [b(0.36, 0.034, 0.006, 0.56, 0.93 + row * 0.052, -0.213, BAKELITE)]
        parts += [rodz(0.012, 0.004, 0.56 - 0.155 + i * 0.0282, 0.947 + row * 0.052, -0.208, BRASS_PAINT) for i in range(12)]
    for a, c, mat in (((0.43, 1), (0.57, 3), "#7a2f26 r0.6"), ((0.49, 0), (0.66, 2), "#c9b88a r0.7"), ((0.6, 0), (0.69, 3), "#2d4a35 r0.6")):
        x1, y1, x2, y2 = a[0], 0.947 + a[1] * 0.052, c[0], 0.947 + c[1] * 0.052
        parts += [rodz(0.013, 0.04, x1, y1, -0.19, mat), rodz(0.013, 0.04, x2, y2, -0.19, mat)]
        parts.append(tube([[x1, y1, -0.17], [x1 + 0.01, y1 - 0.05, -0.145], [(x1 + x2) / 2, min(y1, y2) - 0.1, -0.13], [x2 - 0.01, y2 - 0.06, -0.145], [x2, y2, -0.17]], 0.0045, mat, sides=6))
    parts += [b(0.17, 0.004, 0.24, 0.86, 0.742, 0.12, CARD, turn=[0, 8, 0]), b(0.17, 0.004, 0.24, 0.85, 0.745, 0.11, "#d9cba6 r0.85", turn=[0, -5, 0])] # A pad for timings.
    parts += [cyl(0.008, 0.16, 0.86, 0.68, 0.12, "#c8a23c r0.5", turn=[90, 30, 0])]
    # The talkback microphone, on a bent neck.
    parts += [lathe([[0, 0], [0.055, 0], [0.055, 0.012], [0.03, 0.022], [0.012, 0.03], [0, 0.03]], -0.86, 0.742, 0.1, BAKELITE), tube([[0, 0.02, 0], [0, 0.17, -0.02], [0.01, 0.27, 0.0], [0.02, 0.3, 0.05]], 0.007, NICKEL, x=-0.86, y=0.742, z=0.1),
              rodz(0.06, 0.05, -0.84, 1.045, 0.175, NICKEL), rodz(0.062, 0.012, -0.84, 1.045, 0.175, BAKELITE), sph(0.056, 0.056, 0.03, -0.84, 1.017, 0.2, "#6d7276 r0.5 m0.8", sides=12), rodz(0.012, 0.01, -0.86, 0.768, 0.155, CORAL)]
    return prop(parts, script=S + "console")


# --- The lathe. The disc's middle is at (0, 0.86, 0.06), and the head travels along x.

def lathe_cabinet():
    parts = [hit(1.04, 0.8, 0.64, 0, 0, 0), b(1.0, 0.66, 0.58, 0, 0.06, 0, WRINKLE, r=0.012), b(0.94, 0.06, 0.52, 0, 0, 0, BLACK), b(1.04, 0.028, 0.64, 0, 0.72, 0, WOOD, r=0.01)]
    for k in (-1, 1):
        parts += [b(0.004, 0.5, 0.44, k * 0.502, 0.14, 0, DARKNAVY)]
    parts += [b(0.96, 0.05, 0.58, 0, 0.748, 0, CASTING, r=0.016), b(0.97, 0.008, 0.59, 0, 0.754, 0, COPPER_PAINT)]
    parts += [lathe([[0, 0], [0.225, 0], [0.232, 0.012], [0.225, 0.02], [0, 0.02]], 0, 0.796, 0.06, CASTING, sides=40)] # A well for the platter.
    # Two posts, the guide rails between them, and the gears that turn the screw.
    for x in (-0.37, 0.37):
        parts += [lathe([[0.05, 0], [0.05, 0.015], [0.034, 0.03], [0.026, 0.05], [0.024, 0.19], [0.032, 0.2], [0.032, 0.262], [0.02, 0.272], [0, 0.274]], x, 0.798, 0.0, CASTING, sides=18), b(0.05, 0.06, 0.16, x, 0.99, 0.02, CASTING, r=0.01)]
    parts += [rodx(0.02, 0.74, 0, 1.035, 0.075, STEEL), rodx(0.014, 0.74, 0, 0.998, -0.035, STEEL)]
    parts += [b(0.11, 0.15, 0.17, -0.44, 0.94, 0.02, CASTING, r=0.018), b(0.04, 0.1, 0.05, -0.44, 0.84, 0.0, CASTING), rodz(0.1, 0.012, -0.44, 1.02, 0.112, COPPER_PAINT), rodz(0.07, 0.014, -0.44, 1.02, 0.113, CASTING)]
    parts += [b(0.13, 0.034, 0.004, -0.38, 0.755, 0.292, BRASS_PAINT)]
    # The jar that catches the thread. Its hose is made in the script.
    parts += [lathe([[0, 0], [0.058, 0], [0.062, 0.01], [0.062, 0.02], [0, 0.02]], 0.4, 0.796, -0.2, CASTING, sides=20), lathe([[0.05, 0.16], [0.064, 0.162], [0.064, 0.182], [0.02, 0.192], [0.016, 0.214], [0, 0.214]], 0.4, 0.796, -0.2, COPPER_PAINT, sides=20)]
    # The microscope's post. It swings, so the rest is in the script.
    parts += [lathe([[0.032, 0], [0.032, 0.012], [0.012, 0.022], [0.012, 0.16], [0, 0.162]], 0.3, 0.798, 0.24, BRASS_PAINT, sides=14)]
    # A soft brush, a stub of chalk and a stopwatch on the bed.
    parts += [cyl(0.014, 0.1, -0.43, 0.76, 0.22, WOOD_LOOSE, turn=[90, 12, 0]), cyl(0.02, 0.035, -0.421, 0.79, 0.262, "#d9c9a0 r0.95", turn=[90, 12, 0]), rodz(0.004, 0.002, -0.3, 0.8, 0.25, BRASS_PAINT),
              lathe([[0, 0], [0.026, 0], [0.028, 0.004], [0.026, 0.01], [0, 0.011]], -0.33, 0.798, 0.245, NICKEL, sides=20), lathe([[0, 0], [0.022, 0], [0, 0.0006]], -0.33, 0.809, 0.245, IVORY, sides=20)]
    return prop(parts, script=S + "lathe")


def player_cabinet():
    parts = [hit(0.64, 0.8, 0.56, 0, 0, 0), *legs(0.54, 0.44, 0.16), b(0.64, 0.62, 0.54, 0, 0.14, 0, WOOD, r=0.02), b(0.66, 0.03, 0.56, 0, 0.75, 0, WOOD, r=0.012)]
    parts += grille(0.46, 0.4, 0, 0.24, 0.272, 11) + trim(0.5, 0.44, 0, 0.22, 0.274)
    parts += [b(0.58, 0.012, 0.48, 0, 0.78, 0, FELT), b(0.6, 0.03, 0.012, 0, 0.78, 0.262, WOOD_LOOSE), b(0.6, 0.03, 0.012, 0, 0.78, -0.262, WOOD_LOOSE), b(0.012, 0.03, 0.5, -0.306, 0.78, 0, WOOD_LOOSE), b(0.012, 0.03, 0.5, 0.306, 0.78, 0, WOOD_LOOSE)]
    parts += [lathe([[0.024, 0], [0.024, 0.02], [0.014, 0.03], [0.014, 0.062], [0, 0.064]], 0.2, 0.792, -0.17, NICKEL, sides=16), b(0.016, 0.05, 0.03, 0.24, 0.792, 0.09, NICKEL, r=0.004)]
    parts += [lathe([[0, 0], [0.02, 0], [0.028, 0.02], [0.026, 0.02], [0.018, 0.004], [0, 0.003]], 0.24, 0.792, 0.2, COPPER_PAINT, sides=16)] # A cup for old needles.
    return prop(parts, script=S + "turntable")


# --- The rack for the player's own discs, on the north wall, over a cabinet of blanks.

def rack():
    parts = [hit(1.5, 0.8, 0.4, 0, 0, 0.02), b(1.5, 0.72, 0.38, 0, 0.05, 0.02, WOOD, r=0.012), b(1.44, 0.05, 0.34, 0, 0, 0.02, BLACK), b(1.54, 0.03, 0.42, 0, 0.77, 0.02, WOOD, r=0.01)]
    for i, x in enumerate((-0.5, 0, 0.5)):
        parts += [b(0.015, 0.68, 0.004, x + 0.25, 0.07, 0.211, WOOD_LOOSE)] if i < 2 else []
    parts += [b(1.02, 1.12, 0.02, -0.26, 0.9, -0.165, FELT), *trim(1.06, 1.16, -0.26, 0.88, -0.152, WOOD_LOOSE, 0.024)]
    for row in range(3):
        y = 0.95 + row * 0.35
        parts += [b(0.96, 0.02, 0.05, -0.26, y, -0.13, WOOD_LOOSE, r=0.004), b(0.96, 0.022, 0.006, -0.26, y + 0.006, -0.103, COPPER_PAINT), b(0.004, 0.02, 0.05, -0.42, y, -0.13, COPPER_PAINT), b(0.004, 0.02, 0.05, -0.1, y, -0.13, COPPER_PAINT)]
    # Flat boxes of blanks on top, and a pot of paste and a brush for labels.
    parts += [b(0.29, 0.024, 0.29, -0.52, 0.8 + i * 0.025, 0.03, (PULP, "#8f9a8a r0.9", PULP)[i], turn=[0, (4, -6, 11)[i], 0]) for i in range(3)]
    parts += [lathe([[0, 0], [0.03, 0], [0.032, 0.045], [0.026, 0.05], [0.026, 0.056], [0, 0.056]], 0.0, 0.8, 0.08, "#c9c2a8 r0.4", sides=14), cyl(0.008, 0.11, 0.0, 0.835, 0.08, WOOD_LOOSE, turn=[14, 0, 9])]
    parts += [b(0.12, 0.012, 0.09, -0.16, 0.8, 0.08, "#efe6cc r0.85", turn=[0, 9, 0]), b(0.12, 0.004, 0.09, -0.155, 0.812, 0.08, CORAL, turn=[0, 4, 0])]
    return prop(parts, script=S + "rack")


def masters():
    """Shelves to the ceiling of the club's own master discs, on edge in brown paper."""
    w, h, d = 1.7, 2.3, 0.34
    r = random.Random(1347)
    parts = [hit(w, h, d, 0, 0, 0), b(w, 0.09, d, 0, 0, 0, WOOD), b(w, h - 0.09, 0.02, 0, 0.09, -d / 2 + 0.01, "#2b1b12 r0.85"), b(w + 0.08, 0.05, d + 0.05, 0, h, 0, WOOD, r=0.01)]
    parts += [b(0.035, h - 0.09, d, -w / 2 + (w - 0.035) * i / 3 + 0.0175, 0.09, 0, WOOD) for i in range(4)]
    levels = [0.09, 0.47, 0.85, 1.23, 1.61, 1.99]
    parts += [b(w, 0.024, d, 0, y, 0, WOOD) for y in levels[1:]]
    papers = ["#a98a5c r0.92", "#b89a6a r0.92", "#96794f r0.92", "#c2a97c r0.9", "#8a6f4a r0.92", "#6f7c74 r0.9", "#8c4a3c r0.9"]
    for bay in range(3):
        left = -w / 2 + (w - 0.035) * bay / 3 + 0.045
        right = left + (w - 0.035) / 3 - 0.05
        for k, y in enumerate(levels):
            if (bay, k) in ((1, 3), (1, 2)): # Where the ones to read stand, made in the script.
                continue
            x = left
            stop_at = right - r.choice([0, 0, 0.05, 0.16])
            tall = 0.27 if k < 5 else 0.24
            while x < stop_at:
                t = r.uniform(0.005, 0.011)
                parts.append(b(t, tall - r.uniform(0, 0.012), 0.26, x + t / 2, y + 0.024, 0.02 + r.uniform(-0.012, 0.012), r.choices(papers, [5, 5, 4, 4, 3, 1, 1])[0]))
                if r.random() < 0.3:
                    parts.append(b(t * 0.8, 0.03, 0.002, x + t / 2, y + 0.16, 0.156, CARD))
                x += t + r.uniform(0.0004, 0.002)
        parts.append(b(0.12, 0.028, 0.003, (left + right) / 2, levels[2] - 0.002, d / 2 + 0.001, BRASS_PAINT))
    return prop(parts, script=S + "masters")


# --- The repair bench

def bench():
    parts = [hit(1.3, 0.8, 0.52, 0, 0, 0), b(1.3, 0.05, 0.56, 0, 0.76, 0, WOOD, r=0.006), b(1.22, 0.03, 0.46, 0, 0.18, 0, WOOD)]
    parts += [b(0.06, 0.76, 0.06, x, 0, z, WOOD) for x in (-0.58, 0.58) for z in (-0.2, 0.2)] + [b(1.16, 0.09, 0.02, 0, 0.67, 0.22, WOOD)]
    # Pegboard with tools hung where their outlines are.
    parts += [b(1.26, 0.62, 0.015, 0, 1.12, -0.262, PLY), *trim(1.28, 0.64, 0, 1.11, -0.252, WOOD_LOOSE, 0.02)]
    for i, (x, long) in enumerate(((-0.52, 0.2), (-0.46, 0.17), (-0.4, 0.14), (-0.34, 0.12))): # Screwdrivers.
        parts += [cyl(0.022, 0.075, x, 1.6 - 0.075, -0.235, ("#8c2f22 r0.3", "#c8953a r0.3", "#2d4a35 r0.3", "#8c2f22 r0.3")[i]), cyl(0.006, long, x, 1.525 - long, -0.235, STEEL)]
    for x, a in ((-0.2, 9), (-0.08, 7)): # Pliers.
        parts += [b(0.012, 0.13, 0.01, x - 0.014, 1.38, -0.235, "#7a2f26 r0.6", turn=[0, 0, -a]), b(0.012, 0.13, 0.01, x + 0.014, 1.38, -0.235, "#7a2f26 r0.6", turn=[0, 0, a]), rodz(0.022, 0.014, x, 1.51, -0.235, STEEL), b(0.02, 0.05, 0.01, x, 1.52, -0.235, STEEL, r=0.004)]
    for i in range(3): # Coils of wire.
        ring_ = [[0.052 * math.cos(math.tau * j / 14), 0.052 * math.sin(math.tau * j / 14) + 0.052, 0] for j in range(15)]
        parts.append(tube(ring_, 0.011, ("#7a2f26 r0.7", "#23272f r0.7", "#b8a06a r0.7")[i], x=0.12 + i * 0.14, y=1.48, z=-0.225, sides=6))
        parts.append(rodz(0.012, 0.05, 0.12 + i * 0.14, 1.585, -0.24, STEEL))
    # Cartons of tubes below and on the bench.
    for i in range(15):
        parts.append(b(0.05, 0.1, 0.05, -0.5 + (i % 8) * 0.055, 0.21 + (i // 8) * 0.102, 0.0, ("#d8c49a r0.85", "#c25a42 r0.85", "#2b3a63 r0.85")[(i * 7) % 3], turn=[0, r_ if (r_ := (i * 37) % 9 - 4) else 1, 0]))
    parts += [b(0.4, 0.2, 0.3, 0.3, 0.21, 0, PULP, r=0.004), b(0.42, 0.012, 0.32, 0.3, 0.41, 0, PULP, turn=[0, 3, 0])]
    # The chassis being mended: sockets, transformers and knobs. Its tubes are made in the script.
    parts += [b(0.6, 0.07, 0.26, -0.22, 0.815, -0.06, "#7d8488 r0.4 m0.7", r=0.006), b(0.6, 0.006, 0.27, -0.22, 0.812, -0.06, BLACK), b(0.09, 0.1, 0.09, -0.46, 0.885, -0.08, BLACK, r=0.006), b(0.1, 0.02, 0.1, -0.46, 0.925, -0.08, "#5a4632 r0.7"), b(0.07, 0.08, 0.08, -0.36, 0.885, -0.08, BLACK, r=0.006)]
    parts += [cyl(0.036, 0.006, -0.27 + i * 0.075, 0.885, -0.07, BAKELITE) for i in range(5)]
    parts += [rodz(0.03, 0.02, -0.44 + i * 0.09, 0.85, 0.08, BAKELITE) for i in range(3)] + [b(0.16, 0.05, 0.004, -0.06, 0.825, 0.072, CARD)]
    # The iron's stand, solder and a tin.
    helix = [[0.018 * math.cos(math.tau * j / 8), 0.018 * math.sin(math.tau * j / 8), -0.045 + j * 0.0032] for j in range(29)]
    helix = [[p[0], p[1] + 0.02, p[2]] for p in helix]
    parts += [b(0.12, 0.012, 0.14, 0.32, 0.812, 0.08, IRON, r=0.004), tube(helix, 0.0026, STEEL, x=0.32, y=0.845, z=0.08, sides=5), b(0.02, 0.05, 0.006, 0.32, 0.822, 0.13, STEEL)]
    parts += [lathe([[0, 0], [0.03, 0], [0.03, 0.004], [0.014, 0.005], [0.014, 0.034], [0.03, 0.035], [0.03, 0.039], [0, 0.039]], 0.46, 0.81, 0.12, "#a9adaf r0.4 m0.7", sides=16), lathe([[0, 0], [0.032, 0], [0.032, 0.02], [0, 0.021]], 0.54, 0.81, 0.02, COPPER_PAINT, sides=16)]
    # A lamp to work by.
    parts += [lathe([[0.06, 0], [0.06, 0.014], [0.012, 0.024], [0, 0.024]], 0.55, 0.81, -0.17, NAVY, sides=18), tube([[0, 0.02, 0], [0.02, 0.28, 0.0], [-0.1, 0.45, 0.06], [-0.2, 0.42, 0.1]], 0.008, COPPER_PAINT, x=0.55, y=0.81, z=-0.17),
              lathe([[0.075, 0], [0.078, 0.002], [0.03, 0.075], [0.016, 0.09], [0, 0.092]], 0.34, 1.15, -0.06, CORAL, sides=20, turn=[8, 0, 10]), sph(0.045, 0.045, 0.045, 0.342, 1.158, -0.058, "#ffd9a0 g2.2", sides=10)]
    return prop(parts, script=S + "bench")


# --- Smaller things

def wire_table():
    parts = [hit(0.72, 0.78, 0.44, 0, 0, 0), *legs(0.62, 0.34, 0.7), b(0.72, 0.03, 0.46, 0, 0.7, 0, WOOD, r=0.008), b(0.62, 0.06, 0.36, 0, 0.64, 0, WOOD), b(0.6, 0.02, 0.34, 0, 0.2, 0, WOOD)]
    parts += [b(0.42, 0.12, 0.3, -0.1, 0.73, 0, OXHIDE, r=0.015), b(0.4, 0.012, 0.28, -0.1, 0.846, 0, "#2b2f36 r0.5 m0.4", r=0.004), *[b(0.03, 0.03, 0.03, -0.1 + kx * 0.2, 0.73 + ky * 0.092, kz * 0.137, BRASS_PAINT, r=0.006) for kx in (-1, 1) for ky in (0, 1) for kz in (-1, 1)]]
    parts += [b(0.42, 0.2, 0.03, -0.1, 0.86, -0.17, OXHIDE, r=0.01, turn=[-14, 0, 0])] # The lid, propped back.
    for i, x in enumerate((0.2, 0.28)): # Spools in their boxes.
        parts += [b(0.075, 0.03, 0.075, x, 0.73, -0.1, (CARD, CORAL)[i], turn=[0, 7 - i * 15, 0]), b(0.075, 0.03, 0.075, x + 0.005, 0.761, -0.1, ("#7f8f86 r0.85", CARD)[i], turn=[0, -9 + i * 14, 0])]
    parts += [b(0.4, 0.26, 0.26, 0.02, 0.22, 0, "#5a4a3a r0.85", r=0.006)] + [b(0.02, 0.25, 0.22, -0.15 + i * 0.024, 0.225, 0.03, PULP) for i in range(0)]
    return prop(parts, script=S + "wire_recorder")


def couch():
    w, m = 2.0, LEATHER
    parts = [hit(w, 0.44, 0.72, 0, 0, 0.02), hit(w, 0.8, 0.18, 0, 0, -0.34), b(w - 0.1, 0.2, 0.78, 0, 0.1, 0.0, m, r=0.03), *[lathe([[0.022, 0], [0.03, 0.02], [0.034, 0.1]], x, 0, z, WOOD, sides=10) for x in (-0.88, 0.88) for z in (-0.32, 0.33)]]
    parts += [b(0.6, 0.17, 0.62, x, 0.29, 0.06, m, r=0.05) for x in (-0.6, 0, 0.6)]
    parts += [b(0.6, 0.42, 0.16, x, 0.42, -0.28, m, r=0.06, turn=[-9, 0, 0]) for x in (-0.6, 0, 0.6)] + [b(w - 0.06, 0.6, 0.12, 0, 0.24, -0.38, m, r=0.05)]
    parts += [q for k in (-1, 1) for q in (b(0.16, 0.36, 0.76, k * 0.96, 0.14, 0.0, m, r=0.05), cyl(0.18, 0.76, k * 0.96, 0.52 - 0.38, 0.0, m, turn=[90, 0, 0]), rodz(0.13, 0.01, k * 0.96, 0.52, 0.383, m), rodz(0.03, 0.016, k * 0.96, 0.52, 0.386, COPPER_PAINT))]
    parts += [sph(0.014, 0.014, 0.008, x + dx, 0.62 + (i % 2) * 0.12, -0.196 - (i % 2) * 0.018, COPPER_PAINT, sides=6) for x in (-0.6, 0, 0.6) for i, dx in enumerate((-0.17, -0.06, 0.06, 0.17))]
    # A blanket and a folded coat for a pillow: somebody slept here between takes.
    parts += [b(0.62, 0.035, 0.6, 0.62, 0.45, 0.08, CORAL, r=0.016), b(0.5, 0.03, 0.03, 0.62, 0.47, 0.382, IVORY, r=0.01), b(0.62, 0.2, 0.03, 0.62, 0.28, 0.375, CORAL, r=0.014)]
    return prop(parts, seats=[{"at": [x, 0.47, 0.12], "size": [0.58, 0.9, 0.7]} for x in (-0.6, 0, 0.6)])


def stool():
    parts = [hit(0.36, 0.6, 0.36, 0, 0, 0), lathe([[0, 0], [0.18, 0], [0.19, 0.02], [0.185, 0.05], [0.16, 0.065], [0, 0.07]], 0, 0.55, 0, LEATHER, sides=24), lathe([[0.188, 0], [0.192, 0.006], [0.188, 0.012]], 0, 0.548, 0, COPPER_PAINT, sides=24), cyl(0.036, 0.4, 0, 0.15, 0, NICKEL), cyl(0.07, 0.05, 0, 0.5, 0, IRON)]
    for i in range(4):
        a = math.tau * (i + 0.5) / 4
        parts += [tube([[0, 0.22, 0], [math.cos(a) * 0.09, 0.19, math.sin(a) * 0.09], [math.cos(a) * 0.21, 0.02, math.sin(a) * 0.21]], 0.012, IRON, sides=7), sph(0.03, 0.03, 0.03, math.cos(a) * 0.21, 0, math.sin(a) * 0.21, BAKELITE, sides=8)]
    parts.append(tube([[0.15 * math.cos(math.tau * j / 16), 0.24, 0.15 * math.sin(math.tau * j / 16)] for j in range(17)], 0.008, NICKEL, sides=6))
    parts += [rodx(0.01, 0.3, 0, 0.24, 0, NICKEL), rodz(0.01, 0.3, 0, 0.24, 0, NICKEL)]
    return prop(parts, seats=[{"at": [0, 0.62, 0], "yaw": 180, "size": [0.36, 0.7, 0.36]}])


def ashtray():
    parts = [hit(0.22, 0.6, 0.22, 0, 0, 0), lathe([[0, 0], [0.12, 0], [0.125, 0.012], [0.05, 0.03], [0.014, 0.05], [0.012, 0.3], [0.02, 0.32], [0.012, 0.34], [0.012, 0.54], [0.03, 0.56], [0.09, 0.565], [0.1, 0.59], [0.094, 0.592], [0.075, 0.575], [0, 0.572]], 0, 0, 0, COPPER_PAINT, sides=22), lathe([[0, 0], [0.07, 0], [0, 0.004]], 0, 0.573, 0, "#6b6660 r1", sides=18)]
    for i, (x, z, a) in enumerate(((0.02, 0.03, 20), (-0.03, 0.01, 100), (0.03, -0.03, 60))):
        parts += [cyl(0.008, 0.03, x, 0.566, z, IVORY, turn=[78, a, 0]), ]
    parts += [cyl(0.009, 0.05, 0.075, 0.572, 0.02, IVORY, turn=[0, 0, 74]), b(0.045, 0.006, 0.04, -0.06, 0.593, 0.04, NAVY, turn=[0, 30, 0])]
    return prop(parts)


def quilt(w, h):
    """A moving blanket nailed to a frame, which is what a studio's wall is when nobody pays for one."""
    parts = [b(w, h, 0.03, 0, 0, 0.015, QUILT, r=0.012), *trim(w + 0.02, h + 0.02, 0, -0.01, 0.03, WOOD_LOOSE, 0.03)]
    nx, ny = max(round(w / 0.24), 1), max(round(h / 0.24), 1)
    for i in range(nx):
        for j in range(ny):
            cw, ch = (w - 0.06) / nx, (h - 0.06) / ny
            parts.append(b(cw - 0.012, ch - 0.012, 0.045, -w / 2 + 0.03 + cw * (i + 0.5), 0.03 + ch * j + 0.006, 0.026, QUILT, r=0.02))
    return prop(parts, merge=True)


def bows(w, h, n=3):
    """Bent plywood, standing out from the wall in half rounds, to scatter the sound."""
    each = w / n
    arc_ = [[each / 2 * math.cos(math.pi * i / 12), 0.17 * math.sin(math.pi * i / 12)] for i in range(13)]
    parts = []
    for i in range(n):
        x = -w / 2 + each * (i + 0.5)
        parts.append(prism([[-each / 2, 0], *[[p[0], p[1]] for p in reversed(arc_)][1:-1], [each / 2, 0]], h, x, h / 2 - 0.085, 0.085, PLY, turn=[90, 0, 0]))
        parts += [b(0.014, h, 0.014, x + k * each / 2, 0, 0.007, WOOD_LOOSE) for k in (-1, 1)]
    return prop(parts, merge=True)


def cork_ceiling():
    return prop([b(1.16, 0.03, 1.16, x, 0, z, CORK, r=0.008) for x in (-0.6, 0.6) for z in (-0.6, 0.6)] + [b(2.42, 0.04, 0.03, 0, -0.008, k * 1.21, WOOD_LOOSE) for k in (-1, 1)] + [b(0.03, 0.04, 2.42, k * 1.21, -0.008, 0, WOOD_LOOSE) for k in (-1, 1)], merge=True)


def hanging_lamp(drop=0.9):
    """A coral shade on a cord. The origin is on the ceiling."""
    shade = [[0.17, 0], [0.175, 0.004], [0.06, 0.13], [0.03, 0.15], [0, 0.152]]
    return prop([cyl(0.09, 0.02, 0, -0.02, 0, COPPER_PAINT), cyl(0.008, drop, 0, -drop, 0, BLACK), lathe(shade, 0, -drop - 0.13, 0, CORAL, sides=26), lathe([[0.168, 0], [0.05, 0.12], [0, 0.121]][::-1], 0, -drop - 0.128, 0, SHADE, sides=26), sph(0.06, 0.08, 0.06, 0, -drop - 0.1, 0, "#ffdcae g2.6", sides=12), cyl(0.05, 0.05, 0, -drop + 0.02, 0, COPPER_PAINT)], merge=True)


def clock():
    """Every clock here says 1:47."""
    r = 0.16
    parts = [rodz(r * 2 + 0.05, 0.05, 0, 0, 0.025, WOOD_LOOSE), rodz(r * 2 + 0.02, 0.012, 0, 0, 0.052, COPPER_PAINT), rodz(r * 2, 0.008, 0, 0, 0.056, IVORY)]
    for i in range(12):
        a = math.tau * i / 12
        long = 0.034 if i % 3 == 0 else 0.02
        parts.append(b(0.007 if i % 3 == 0 else 0.004, long, 0.002, math.sin(a) * (r - 0.03), math.cos(a) * (r - 0.03) - long / 2, 0.061, BLACK, turn=[0, 0, -math.degrees(a)]))
    for a, long, wide, z in ((360 * (1 + 47 / 60) / 12, 0.085, 0.01, 0.064), (47 * 6, 0.125, 0.007, 0.067)):
        q = math.radians(a)
        parts.append(b(wide, long, 0.002, math.sin(q) * long * 0.42, math.cos(q) * long * 0.42 - long / 2, z, BLACK, turn=[0, 0, -a]))
    parts.append(rodz(0.018, 0.008, 0, 0, 0.068, COPPER_PAINT))
    return prop(parts, merge=True)


def scrap():
    """A barrel for discs that didn't come out."""
    parts = [hit(0.32, 0.5, 0.32, 0, 0, 0), lathe([[0.13, 0], [0.15, 0.2], [0.155, 0.48], [0.16, 0.5], [0.148, 0.5], [0.142, 0.2], [0.12, 0.02], [0, 0.02]], 0, 0, 0, CASTING, sides=22), *[lathe([[q, 0], [q + 0.006, 0.006], [q, 0.012]], 0, y, 0, COPPER_PAINT, sides=22) for y, q in ((0.08, 0.139), (0.4, 0.153))]]
    parts += [cyl(0.24, 0.003, x, y, z, "#0c0b0d r0.25", turn=[a, c, 0]) for x, y, z, a, c in ((0.0, 0.4, 0.0, 70, 20), (0.02, 0.42, -0.02, 62, 80), (-0.03, 0.4, 0.02, 80, 140))]
    parts += [b(0.16, 0.11, 0.003, 0, 0.25, 0.153, CARD, turn=[-3, 0, 0])]
    return prop(parts, script=S + "scrap")


PROPS = {
    "jazz_booth_console": console(), "jazz_booth_lathe": lathe_cabinet(), "jazz_booth_player": player_cabinet(), "jazz_booth_rack": rack(), "jazz_booth_masters": masters(), "jazz_booth_bench": bench(),
    "jazz_booth_wire": wire_table(), "jazz_booth_couch": couch(), "jazz_booth_stool": stool(), "jazz_booth_ashtray": ashtray(), "jazz_booth_scrap": scrap(), "jazz_booth_clock": clock(),
    "jazz_booth_quilt": quilt(1.5, 1.9), "jazz_booth_quilt_wide": quilt(2.0, 0.95), "jazz_booth_bows": bows(1.8, 0.95), "jazz_booth_cork": cork_ceiling(), "jazz_booth_hanging": hanging_lamp(),
    "jazz_booth_remote": prop([b(0.44, 0.56, 0.12, 0, -0.28, 0.06, WRINKLE, r=0.012), *trim(0.4, 0.52, 0, -0.26, 0.122), b(0.3, 0.05, 0.004, 0, 0.17, 0.122, BRASS_PAINT), b(0.08, 0.05, 0.1, 0.1, -0.36, 0.05, BLACK), tube([[0, 0, 0], [0.02, -0.4, 0.0], [0.03, -1.0, 0.0]], 0.012, BLACK, x=-0.12, y=-0.28, z=0.03), *[q for q in grille(0.18, 0.1, -0.08, -0.22, 0.121, 7)]], script=S + "remote"),
    "jazz_booth_sign": prop([b(0.62, 0.2, 0.09, 0, -0.1, 0.045, IRON, r=0.012), *[b(0.03, 0.06, 0.05, k * 0.2, 0.09, 0.03, IRON) for k in (-1, 1)]], script=S + "sign"),
    "jazz_booth_picture": prop([], script=S + "picture"),
    "jazz_booth_curtain": prop([], script="penthouse/bedroom_curtains"),
    "jazz_booth_rug": prop([b(2.6, 0.012, 1.9, 0, 0, 0, "#22305a r0.98"), b(2.4, 0.014, 1.7, 0, 0, 0, "#c9b48c r0.98"), b(2.34, 0.016, 1.64, 0, 0, 0, "#22305a r0.98"), *[b(0.5, 0.018, 0.5, x, 0, 0, "#b8604a r0.98", turn=[0, 45, 0]) for x in (-0.7, 0, 0.7)]]),
}


def place():
    props = [
        P("booth_console", "jazz_booth_console", 8.53, 11.3, 90), P("booth_stool", "jazz_booth_stool", 9.5, 11.3, 90),
        P("booth_lathe", "jazz_booth_lathe", 8.46, 13.0, 90), P("booth_player", "jazz_booth_player", 8.42, 14.15, 90),
        P("booth_rack", "jazz_booth_rack", 9.45, 9.76), P("booth_scrap", "jazz_booth_scrap", 8.36, 9.98),
        P("booth_masters", "jazz_booth_masters", 13.74, 10.95, -90), P("booth_bench", "jazz_booth_bench", 12.45, 9.86),
        P("booth_wire", "jazz_booth_wire", 11.4, 14.42, 180), P("booth_couch", "jazz_booth_couch", 13.46, 13.2, -90), P("booth_ashtray", "jazz_booth_ashtray", 13.68, 12.02), P("booth_ashtray_desk", "jazz_booth_ashtray", 9.0, 12.35),
        P("booth_remote", "jazz_booth_remote", 8.06, 10.02, 90, 1.5),
        P("booth_curtain", "jazz_booth_curtain", 11.4, 14.79, 180, windows=2, window_step=2.5, height=3.35, material="jazz_velvet_loose", drawn=True, cord_at=-2.35),
        P("booth_sign", "jazz_booth_sign", 8.07, 12.2, 90, 2.85), P("booth_sign_door", "jazz_booth_sign", 11.0, 9.43, 180, 2.4), P("booth_sign_stage", "jazz_booth_sign", 7.93, 12.2, -90, 2.85),
        P("booth_clock", "jazz_booth_clock", 13.0, 9.57, 0, 2.55),
        P("booth_quilt_east", "jazz_booth_quilt_wide", 13.93, 13.2, -90, 2.3), P("booth_bows", "jazz_booth_bows", 9.4, 9.56, 0, 2.35), P("booth_cork", "jazz_booth_cork", 10.9, 12.3, 0, 3.55),
        P("booth_photo_studio", "jazz_booth_picture", 13.93, 14.08, -90, 1.6, picture="studio", width=0.6), P("booth_photo_singers", "jazz_booth_picture", 13.93, 13.2, -90, 1.6, picture="singers", width=0.6), P("booth_photo_accordion", "jazz_booth_picture", 13.93, 12.32, -90, 1.6, picture="accordion", width=0.6),
        P("booth_hanging", "jazz_booth_hanging", 10.9, 12.2, 0, 3.55), P("booth_rug", "jazz_booth_rug", 11.1, 12.2, 90),
        paper("booth_note_lathe", 8.32, 13.47, 74, 0.8, "jazz_booth/how"), paper("booth_note_couch", 13.5, 12.55, -110, 0.475, "jazz_booth/payroll"),
        paper("booth_note_bench", 12.92, 10.02, -8, 0.815, "jazz_booth/repairs"), paper("booth_note_door", 11.74, 9.57, 0, 1.55, "jazz_booth/rules", standing=True, fixed=True),
        paper("booth_note_table", 11.1, 14.34, 170, 0.735, "jazz_booth/names"),
    ]
    lights = [glow("booth_glow_lamp", 10.9, 12.2, 2.3, 1.3, 7, LAMP), glow("booth_glow_desk", 8.9, 11.3, 1.5, 0.45, 3.5, BULB), glow("booth_glow_lathe", 8.9, 13.2, 1.6, 0.5, 3.5, BULB), glow("booth_glow_bench", 12.75, 10.2, 1.3, 0.5, 3.0, LAMP), glow("booth_glow_couch", 13.0, 12.9, 2.2, 0.4, 4.0, LAMP)]
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "room", "at": [11.3, 1.67, 10.0], "yaw": 150, "pitch": -10},
    {"name": "desk", "at": [10.3, 1.67, 12.3], "yaw": 72, "pitch": -16},
    {"name": "lathe", "at": [9.35, 1.62, 13.1], "yaw": 95, "pitch": -36},
    {"name": "player", "at": [9.6, 1.6, 13.7], "yaw": 112, "pitch": -24},
    {"name": "rack", "at": [9.8, 1.6, 11.6], "yaw": 12, "pitch": -6},
    {"name": "bench", "at": [12.3, 1.62, 11.2], "yaw": -8, "pitch": -20},
    {"name": "couch", "at": [10.6, 1.67, 12.0], "yaw": -100, "pitch": -8},
    {"name": "wire", "at": [11.4, 1.6, 13.3], "yaw": 180, "pitch": -22},
    {"name": "cutting", "at": [9.35, 1.62, 13.1], "yaw": 95, "pitch": -36, "station": "Generated/Props/BoothLathe/Station", "use": True},
    {"name": "mixing", "at": [9.6, 1.62, 11.3], "yaw": 90, "pitch": -30, "station": "Generated/Props/BoothConsole/Station", "use": True},
]
