"""The room of Cornelius Vane, who wrote everything the band plays. A sloping desk with four empty
bars on it, the upright beside it, a wall of parts, and a drawer with thirty-one Tuesdays in it. It
has no window, so it is all lamps, paper and wood. What moves is in game/props/jazz_club/desk/.
"""
import random

from jazz_booth import BAKELITE, CARD, CASTING, CORK, FELT, PULP, STEEL, grille, legs, rodx, rodz, trim
from jazz_kit import *

S = "jazz_club/desk/"
SHEET = "#efe6cf r0.9"
SHEETS = [SHEET, "#e6dabd r0.9", "#f3ecd8 r0.9", "#dccfae r0.9"]
SLOPE, BOARD = 24.0, (-0.2, 0.9, 0.02) # The board's tilt, and the middle of its top. desk/sheet.gd has the same.


def sloped(w, h, d, x, y, z, mat, **k):
    """A box lying on the board. x is across, y up from its face, z down the slope, all from its middle."""
    a = math.radians(SLOPE)
    up, along = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a)) # (y, z)
    m = y + h / 2
    return b(w, h, d, BOARD[0] + x, BOARD[1] + up[0] * m + along[0] * z - h / 2, BOARD[2] + up[1] * m + along[1] * z, mat, turn=[SLOPE, 0, 0], **k)


def staves(w, n, x, y, z, mat="#5b5148 r0.9"):
    """The lines of a sheet of music on a board or a wall, facing +Z."""
    return [b(w, 0.0008, 0.0006, x, y - i * 0.016 - j * 0.0024, z, mat) for i in range(n) for j in range(5)]


def desk():
    parts = [hit(1.8, 0.78, 0.62, 0, 0, 0.0), hit(1.3, 0.2, 0.34, -0.2, 0.78, -0.14)]
    parts += [sloped(1.34, 0.03, 0.8, 0, -0.03, 0, WOOD, r=0.008), sloped(1.3, 0.035, 0.022, 0, 0, 0.375, WOOD_LOOSE), sloped(1.3, 0.004, 0.004, 0, 0.033, 0.36, COPPER_PAINT)]
    parts += [sloped(1.22, 0.004, 0.72, 0, 0, -0.01, FELT)]
    for x in (-0.82, 0.42): # Two iron-braced ends hold the board.
        parts += [b(0.05, 0.74, 0.06, x, 0, -0.26, WOOD), b(0.05, 0.62, 0.06, x, 0, 0.26, WOOD), b(0.05, 0.06, 0.66, x, 0.1, 0, WOOD), b(0.05, 0.06, 0.6, x, 0.6, 0, WOOD), b(0.03, 0.44, 0.04, x, 0.66, -0.29, WOOD_LOOSE), b(0.012, 0.6, 0.02, x, 0.15, 0.0, IRON, turn=[42, 0, 0])]
    parts += [b(1.24, 0.03, 0.3, -0.2, 0.12, -0.1, WOOD), b(1.2, 0.07, 0.02, -0.2, 0.62, -0.27, WOOD)]
    # A flat top beside it, with a cupboard under it.
    parts += [b(0.44, 0.76, 0.56, 0.68, 0.02, 0, WOOD, r=0.01), b(0.48, 0.03, 0.62, 0.67, 0.78, 0, WOOD, r=0.01)]
    r = random.Random(3)
    for i in range(22): # Reams of paper on the rung below.
        parts.append(b(0.24, r.uniform(0.004, 0.012), 0.3, -0.55 + (i % 3) * 0.33 + r.uniform(-0.01, 0.01), 0.15 + (i // 3) * 0.012, -0.1, r.choice(SHEETS), turn=[0, r.uniform(-6, 6), 0]))
    # Pencils in a mug. The fork, the sharpener and the lamp are in the script.
    parts += [lathe([[0.036, 0], [0.04, 0.006], [0.04, 0.09], [0.036, 0.09], [0.034, 0.01], [0, 0.01]], 0.8, 0.81, -0.2, NAVY, sides=18), tube([[0.04, 0.07, 0], [0.066, 0.066, 0], [0.066, 0.03, 0], [0.04, 0.024, 0]], 0.005, NAVY, x=0.8, y=0.81, z=-0.2)]
    for i, c in enumerate(("#c8a23c r0.5", "#a8321f r0.5", "#c8a23c r0.5", "#2b3a63 r0.5", "#c8a23c r0.5")):
        a = i * 1.26
        parts += [cyl(0.0075, 0.17, 0.8 + 0.016 * math.cos(a), 0.83, -0.2 + 0.016 * math.sin(a), c, turn=[7 * math.sin(a), 0, -7 * math.cos(a)])]
    parts += [b(0.05, 0.016, 0.026, 0.56, 0.81, 0.2, "#d58a7a r0.95", r=0.005, turn=[0, 20, 0]), b(0.12, 0.024, 0.16, 0.56, 0.81, -0.18, "#23325a r0.8", turn=[0, 6, 0]), b(0.112, 0.02, 0.152, 0.562, 0.812, -0.18, SHEET, turn=[0, 6, 0])]
    parts += [lathe([[0.022, 0], [0.028, 0.006], [0.028, 0.03], [0.014, 0.04], [0.014, 0.05], [0, 0.05]], 0.69, 0.81, -0.23, "#141a2e r0.1", sides=14)] # Ink.
    return prop(parts, script=S + "desk")


def shelves():
    """A wall of parts in pigeonholes, one tune to a hole. Those to read are made in the script."""
    w, h, d = 2.0, 2.35, 0.36
    r = random.Random(1920)
    parts = [hit(w, h, d, 0, 0, 0), b(w, 0.09, d, 0, 0, 0, WOOD), b(w, h - 0.09, 0.02, 0, 0.09, -d / 2 + 0.01, "#2b1b12 r0.85"), b(w + 0.08, 0.05, d + 0.05, 0, h, 0, WOOD, r=0.01)]
    cols, rows = 5, 9
    cw, rh = (w - 0.03) / cols, (h - 0.12) / rows
    parts += [b(0.026, h - 0.09, d, -w / 2 + 0.015 + cw * i, 0.09, 0, WOOD) for i in range(cols + 1)] + [b(w, 0.018, d, 0, 0.09 + rh * k, 0, WOOD) for k in range(1, rows)]
    for c in range(cols):
        for k in range(rows):
            if k == 5 and c in (1, 2, 3):
                continue
            x, y = -w / 2 + 0.015 + cw * (c + 0.5), 0.108 + rh * k
            left = rh - 0.035
            top = r.choice([0.25, 0.5, 0.7, 0.9, 1.0]) * left
            q = 0
            while q < top:
                t = r.uniform(0.006, 0.02)
                parts.append(b(cw - 0.06, t, 0.28, x + r.uniform(-0.01, 0.01), y + q, 0.02 + r.uniform(-0.015, 0.02), r.choice(SHEETS + ["#c9a878 r0.9", "#a9b4a6 r0.9", "#c98a72 r0.9"]), turn=[0, r.uniform(-2, 2), 0]))
                q += t + 0.001
            parts.append(b(0.13, 0.018, 0.002, x, 0.09 + rh * k, d / 2 + 0.001, CARD))
    return prop(parts, script=S + "scores")


def flat_file():
    """Wide shallow drawers for scores. The top one is made in the script."""
    w, h, d = 1.1, 0.92, 0.6
    parts = [hit(w, h, d, 0, 0, 0), b(w, 0.09, d - 0.04, 0, 0, 0, WOOD), b(w, 0.67, d - 0.02, 0, 0.08, 0, WOOD), b(0.03, 0.16, d - 0.02, -w / 2 + 0.015, 0.74, 0, WOOD), b(0.03, 0.16, d - 0.02, w / 2 - 0.015, 0.74, 0, WOOD), b(w, 0.16, 0.03, 0, 0.74, -d / 2 + 0.025, WOOD), b(w + 0.05, 0.03, d + 0.04, 0, h - 0.03, 0, WOOD, r=0.01)]
    return prop(parts, script=S + "tuesdays")


def tray():
    """Coffee that is still hot, on an electric ring."""
    parts = [b(0.42, 0.012, 0.28, 0, 0, 0, NAVY, r=0.005), *[b(0.42, 0.012, 0.008, 0, 0.01, k * 0.136, COPPER_PAINT) for k in (-1, 1)], *[b(0.008, 0.012, 0.28, k * 0.206, 0.01, 0, COPPER_PAINT) for k in (-1, 1)]]
    parts += [lathe([[0.07, 0], [0.074, 0.02], [0.06, 0.026], [0, 0.026]], -0.1, 0.012, 0, IRON, sides=20), cyl(0.09, 0.004, -0.1, 0.037, 0, "#c0442a r0.6 g0.7")]
    parts += [lathe([[0.012, 0.004], [0.016, 0.05], [0, 0.05]], 0.16, 0.012, -0.08, IVORY, sides=12), b(0.05, 0.05, 0.05, 0.17, 0.012, 0.09, "#f3efe4 r0.8", r=0.004), lathe([[0.03, 0], [0.034, 0.04], [0.031, 0.04], [0.026, 0.006], [0, 0.006]], 0.17, 0.012, 0.0, "#c9d6d8 r0.1", sides=14)]
    return prop(parts, script=S + "coffee")


def blackboard():
    w, h = 1.7, 1.15
    parts = [b(w, h, 0.018, 0, 0, 0.01, "#1f2f2a r0.92"), *[b(w + 0.1, 0.05, 0.035, 0, y, 0.018, WOOD_LOOSE, r=0.006) for y in (-0.05, h)], *[b(0.05, h, 0.035, k * (w / 2 + 0.025), 0, 0.018, WOOD_LOOSE, r=0.006) for k in (-1, 1)], b(w, 0.014, 0.075, 0, -0.05, 0.055, WOOD_LOOSE)]
    parts += [cyl(0.011, 0.06, -0.3 + i * 0.09, -0.066, 0.07, ("#efece2 r0.95", "#efece2 r0.95", "#d9694f r0.95")[i], turn=[90, 60 + i * 20, 0]) for i in range(3)] + [b(0.13, 0.035, 0.045, 0.4, -0.036, 0.062, WOOD_LOOSE, r=0.006), b(0.13, 0.014, 0.045, 0.4, -0.036, 0.062, "#8d8a84 r1")]
    return prop(parts, script=S + "blackboard")


def corkboard():
    w, h = 1.5, 1.0
    r = random.Random(44)
    parts = [b(w, h, 0.02, 0, 0, 0.01, CORK), *[b(w + 0.08, 0.04, 0.03, 0, y, 0.015, WOOD_LOOSE, r=0.006) for y in (-0.04, h)], *[b(0.04, h, 0.03, k * (w / 2 + 0.02), 0, 0.015, WOOD_LOOSE, r=0.006) for k in (-1, 1)]]
    for i in range(24): # Scraps under the ones that can be read.
        x, y, a = r.uniform(-0.66, 0.66), r.uniform(0.04, 0.82), r.uniform(-12, 12)
        q, t = r.uniform(0.07, 0.18), r.uniform(0.06, 0.15)
        mat = r.choice(SHEETS + ["#d9a08a r0.9", "#a9b8c4 r0.9", "#d8c27a r0.9"])
        parts += [b(q, t, 0.0012, x, y, 0.0212 + i * 0.0003, mat, turn=[0, 0, a])]
        if i % 3 == 0:
            parts += staves(q * 0.84, 2, x, y + t * 0.75, 0.023 + i * 0.0003)
        parts.append(sph(0.011, 0.011, 0.008, x, y + t - 0.012, 0.027 + i * 0.0003, r.choice([CORAL, COPPER_PAINT, "#2b3a63 r0.4"]), sides=7))
    parts += [tube([[-0.6, 0.86, 0.034], [-0.2, 0.78, 0.036], [0.15, 0.83, 0.036], [0.62, 0.74, 0.034]], 0.0014, "#a8321f r0.8", sides=4)] # A red thread from one idea to another.
    return prop(parts, merge=True)


def cot():
    w, d = 1.95, 0.74
    parts = [hit(w, 0.42, d, 0, 0, 0), *[tube([[k * 0.86, 0, -0.33], [k * 0.86, 0.36, 0.33]], 0.015, WOOD_LOOSE, sides=6) for k in (-1, 0, 1)], *[tube([[k * 0.86, 0, 0.33], [k * 0.86, 0.36, -0.33]], 0.015, WOOD_LOOSE, sides=6) for k in (-1, 0, 1)]]
    parts += [*[rodx(0.034, w, 0, 0.365, k * 0.34, WOOD_LOOSE) for k in (-1, 1)], b(w - 0.04, 0.02, d - 0.06, 0, 0.35, 0, "#8b8a72 r0.95"), b(w - 0.1, 0.07, d - 0.08, 0, 0.37, 0, IVORY, r=0.03)]
    parts += [b(1.2, 0.03, d - 0.02, 0.32, 0.435, 0, NAVY, r=0.014), b(1.2, 0.16, 0.02, 0.32, 0.3, d / 2 - 0.02, NAVY, r=0.008), b(0.09, 0.034, d - 0.02, -0.2, 0.435, 0, CORAL, r=0.014), b(0.4, 0.1, 0.5, -0.72, 0.43, 0, "#ece4d0 r0.95", r=0.045), b(0.19, 0.006, 0.26, 0.4, 0.468, 0.05, SHEET, turn=[0, 24, 0]), b(0.19, 0.003, 0.26, 0.43, 0.474, 0.02, SHEETS[1], turn=[0, 9, 0])]
    return prop(parts, seats=[{"at": [x, 0.47, 0.1], "size": [0.6, 0.9, 0.72]} for x in (-0.4, 0.35)])


def coat_stand():
    parts = [hit(0.34, 1.75, 0.34, 0, 0, 0), lathe([[0.02, 0.1], [0.026, 0.3], [0.018, 0.34], [0.018, 1.2], [0.026, 1.24], [0.016, 1.3], [0.016, 1.74], [0.026, 1.77], [0.018, 1.8], [0, 1.82]], 0, 0, 0, WOOD_LOOSE, sides=14)]
    for i in range(4):
        a = math.tau * i / 4 + 0.4
        x, z = math.cos(a), math.sin(a)
        parts += [tube([[0, 0.16, 0], [x * 0.1, 0.15, z * 0.1], [x * 0.2, 0.02, z * 0.2], [x * 0.23, 0.02, z * 0.23]], 0.013, WOOD_LOOSE, sides=7), tube([[0, 1.6, 0], [x * 0.1, 1.6, z * 0.1], [x * 0.15, 1.68, z * 0.15]], 0.009, WOOD_LOOSE, sides=6), sph(0.024, 0.024, 0.024, x * 0.15, 1.675, z * 0.15, COPPER_PAINT, sides=8)]
    # A gray coat with a scarf in its sleeve, and a hat.
    a = 0.4
    cx, cz = math.cos(a) * 0.16, math.sin(a) * 0.16
    gray = "#5a5f6a r0.95"
    parts += [lathe([[0.17, 0], [0.165, 0.3], [0.13, 0.7], [0.14, 0.86], [0.1, 0.95], [0.04, 1.0], [0, 1.0]], cx, 0.62, cz, gray, sides=16), *[tube([[k * 0.11, 0.9, 0], [k * 0.17, 0.6, 0.03], [k * 0.15, 0.3, 0.05]], 0.045, gray, x=cx, y=0.62, z=cz, sides=9) for k in (-1, 1)], b(0.1, 0.4, 0.02, cx, 1.06, cz + 0.15, CORAL, r=0.008, turn=[-4, 0, 3]),
              *[sph(0.02, 0.02, 0.01, cx, 0.85 + i * 0.12, cz + 0.152 - i * 0.012, BAKELITE, sides=8) for i in range(3)]]
    hx, hz = math.cos(a + math.tau / 2) * 0.13, math.sin(a + math.tau / 2) * 0.13
    parts += [lathe([[0.0, 0], [0.15, 0.004], [0.155, 0.012], [0.09, 0.012], [0.082, 0.1], [0.05, 0.112], [0, 0.1]], hx, 1.68, hz, "#3b4358 r0.95", sides=22, turn=[8, 0, 6]), lathe([[0.0915, 0], [0.0905, 0.022]], hx, 1.692, hz, BAKELITE, sides=22, turn=[8, 0, 6])]
    return prop(parts, script=S + "coat")


def bin_():
    r = random.Random(5)
    parts = [hit(0.3, 0.36, 0.3, 0, 0, 0), lathe([[0.11, 0], [0.145, 0.34], [0.15, 0.35], [0.143, 0.35], [0.105, 0.012], [0, 0.012]], 0, 0, 0, "#8a6a48 r0.9", sides=20), *[lathe([[q, 0], [q + 0.005, 0.005], [q, 0.01]], 0, y, 0, WOOD_LOOSE, sides=20) for y, q in ((0.04, 0.115), (0.18, 0.129), (0.33, 0.1445))]]
    for i in range(17):
        a, q = r.uniform(0, math.tau), r.uniform(0, 0.095)
        t = r.uniform(0.055, 0.08)
        x, y, z = q * math.cos(a), 0.24 + r.uniform(0, 0.12), q * math.sin(a)
        if i > 13: # Three that missed.
            x, y, z = ((0.24, 0, 0.08), (0.2, 0, -0.16), (-0.13, 0, 0.23))[i - 14]
        parts.append(sph(t, t * 0.85, t, x, y, z, r.choice(SHEETS), sides=6))
    return prop(parts, script=S + "bin")


def wheel():
    """The chord wheel's back board. The wheel is in the script."""
    return prop([b(0.7, 0.92, 0.02, 0, -0.52, 0.01, WOOD_LOOSE, r=0.01), *trim(0.66, 0.88, 0, -0.5, 0.021), b(0.52, 0.12, 0.006, 0, -0.45, 0.022, SHEET)], script=S + "wheel")


def bentwood():
    parts = [hit(0.4, 0.45, 0.4, 0, 0, 0), lathe([[0, 0], [0.2, 0], [0.21, 0.014], [0.2, 0.03], [0, 0.026]], 0, 0.435, 0, WOOD_LOOSE, sides=24), lathe([[0.16, 0], [0.17, 0.008], [0.16, 0.016]], 0, 0.2, 0, WOOD_LOOSE, sides=22)]
    parts += [tube([[k * 0.13, 0.44, z * 0.13], [k * 0.155, 0.2, z * 0.155], [k * 0.19, 0, z * 0.19]], 0.014, WOOD_LOOSE, sides=8) for k in (-1, 1) for z in (-1, 1)]
    parts += [tube([[-0.17, 0.44, -0.12], [-0.19, 0.7, -0.19], [-0.14, 0.88, -0.23], [0, 0.93, -0.24], [0.14, 0.88, -0.23], [0.19, 0.7, -0.19], [0.17, 0.44, -0.12]], 0.013, WOOD_LOOSE, sides=8), tube([[-0.09, 0.45, -0.15], [-0.1, 0.65, -0.2], [0, 0.78, -0.225], [0.1, 0.65, -0.2], [0.09, 0.45, -0.15]], 0.01, WOOD_LOOSE, sides=7)]
    return prop(parts, seats=[{"at": [0, 0.465, 0], "size": [0.42, 0.9, 0.42]}])


def metronome():
    face = lambda w1, w2, h: [[-w1, 0], [w1, 0], [w2, h], [-w2, h]]
    return prop([hit(0.12, 0.05, 0.11, 0, 0, 0), b(0.14, 0.02, 0.13, 0, 0, 0, WOOD_LOOSE, r=0.004), b(0.125, 0.02, 0.115, 0, 0.02, 0, WOOD_LOOSE, r=0.004), prism(face(0.055, 0.022, 0.22), 0.075, 0, 0.04, -0.005, WOOD_LOOSE), b(0.05, 0.018, 0.08, 0, 0.258, -0.005, WOOD_LOOSE, r=0.004), prism(face(0.036, 0.014, 0.18), 0.004, 0, 0.055, 0.034, "#d8c89c r0.5"), b(0.14, 0.003, 0.13, 0, 0.019, 0, COPPER_PAINT), *[b(0.018, 0.0012, 0.001, 0, 0.085 + i * 0.016, 0.0366, BAKELITE) for i in range(9)]], script="penthouse/listening_metronome")


def floor_lamp():
    return prop([hit(0.26, 1.3, 0.26, 0, 0, 0), lathe([[0.14, 0], [0.145, 0.012], [0.1, 0.024], [0.014, 0.04], [0.012, 1.42], [0, 1.43]], 0, 0, 0, COPPER_PAINT, sides=22), lathe([[0.2, 0], [0.205, 0.004], [0.11, 0.24], [0.105, 0.244]], 0, 1.34, 0, SHADE, sides=26), sph(0.06, 0.08, 0.06, 0, 1.42, 0, "#ffdcae g2.4", sides=10), *[lathe([[0.206, 0], [0.209, 0.004], [0.204, 0.01]], 0, 1.336, 0, COPPER_PAINT, sides=26)]], merge=True)


PROPS = {
    "jazz_desk_table": desk(), "jazz_desk_scores": shelves(), "jazz_desk_file": flat_file(), "jazz_desk_tray": tray(), "jazz_desk_blackboard": blackboard(), "jazz_desk_cork": corkboard(), "jazz_desk_cot": cot(),
    "jazz_desk_coat": coat_stand(), "jazz_desk_bin": bin_(), "jazz_desk_wheel": wheel(), "jazz_desk_chair": bentwood(), "jazz_desk_metronome": metronome(), "jazz_desk_lamp": floor_lamp(),
    "jazz_desk_piano": prop(scene="res://game/music/upright_piano.tscn"),
    "jazz_desk_picture": prop([], script="jazz_club/booth/picture"),
    "jazz_desk_rug": prop([b(2.2, 0.012, 1.6, 0, 0, 0, "#6a2f2a r0.98"), b(2.02, 0.014, 1.42, 0, 0, 0, "#c9b48c r0.98"), b(1.96, 0.016, 1.36, 0, 0, 0, "#6a2f2a r0.98"), *[b(0.3, 0.018, 0.3, x, 0, z, "#c9b48c r0.98", turn=[0, 45, 0]) for x in (-0.6, 0, 0.6) for z in (-0.3, 0.3)]]),
}


def place():
    props = [
        P("desk_table", "jazz_desk_table", 13.35, -5.46), P("desk_chair", "jazz_desk_chair", 14.42, -4.62, 215),
        P("desk_piano", "jazz_desk_piano", 11.02, -5.58, 0, rolls=["entertainer", "gymnopedie_1"], maker="Vesper & Sons", player_piano=True),
        P("desk_metronome", "jazz_desk_metronome", 11.52, -5.66, -8, 1.36), P("desk_wheel", "jazz_desk_wheel", 12.12, -5.94, 0, 1.75), P("desk_bin", "jazz_desk_bin", 12.13, -4.85),
        P("desk_scores", "jazz_desk_scores", 10.24, -2.55, 90), P("desk_tuesdays", "jazz_desk_file", 14.62, -3.35, -90), P("desk_coffee", "jazz_desk_tray", 14.64, -3.06, -90, 0.92),
        P("desk_blackboard", "jazz_desk_blackboard", 14.945, -1.5, -90, 1.0), P("desk_cork", "jazz_desk_cork", 14.1, 1.24, 180, 1.05), P("desk_cot", "jazz_desk_cot", 10.46, 0.22, 90), P("desk_coat", "jazz_desk_coat", 14.66, 0.2),
        P("desk_lamp", "jazz_desk_lamp", 10.3, -1.12), P("desk_hanging", "jazz_booth_hanging", 12.6, -2.6, 0, 3.6), P("desk_rug", "jazz_desk_rug", 12.5, -2.6, 90), P("desk_clock", "jazz_booth_clock", 13.35, -5.94, 0, 2.3),
        P("desk_photo_manuscript", "jazz_desk_picture", 14.93, -4.62, -90, 1.7, picture="manuscript", folder="jazz_desk", width=0.44), P("desk_photo_pencil", "jazz_desk_picture", 14.93, -5.3, -90, 1.7, picture="pencil", folder="jazz_desk", width=0.44), P("desk_photo_minton", "jazz_desk_picture", 10.07, 0.22, 90, 1.7, picture="minton", folder="jazz_desk", width=0.62),
        paper("desk_letter_1", 14.55, -3.78, -96, 0.923, "jazz_desk/letter_whitlock"), paper("desk_letter_2", 14.72, -3.62, -74, 0.923, "jazz_desk/letter_delacourt"), paper("desk_letter_3", 14.46, -3.52, -110, 0.923, "jazz_desk/letter_pruitt"),
        paper("desk_pin_rules", 14.56, 1.205, 180, 1.72, "jazz_desk/rules", standing=True, fixed=True), paper("desk_pin_teddy", 14.18, 1.205, 180, 1.76, "jazz_desk/teddy", standing=True, fixed=True),
        paper("desk_pin_a", 13.78, 1.205, 180, 1.7, "jazz_desk/key_of_a", standing=True, fixed=True), paper("desk_pin_riff", 14.0, 1.205, 180, 1.35, "jazz_desk/riff_wanted", standing=True, fixed=True), paper("desk_pin_gus", 14.44, 1.205, 180, 1.33, "jazz_desk/gus", standing=True, fixed=True),
        paper("desk_cot_note", 10.42, 0.62, 100, 0.482, "jazz_desk/cot"),
    ]
    lights = [glow("desk_glow_hanging", 12.6, -2.6, 2.3, 1.3, 7, LAMP), glow("desk_glow_desk", 13.1, -5.2, 1.6, 0.6, 3.5, BULB), glow("desk_glow_lamp", 10.6, -1.1, 1.5, 0.7, 4.0, LAMP), glow("desk_glow_piano", 11.0, -5.1, 1.5, 0.4, 3.0, LAMP), glow("desk_glow_door", 13.4, 0.5, 2.4, 0.4, 4.0, LAMP)]
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "room", "at": [12.4, 1.67, 0.4], "yaw": 0, "pitch": -10},
    {"name": "sheet", "at": [13.15, 1.67, -4.4], "yaw": 0, "pitch": -34, "station": "Generated/Props/DeskTable/Sheet", "use": True},
    {"name": "table", "at": [13.3, 1.67, -4.2], "yaw": -4, "pitch": -26},
    {"name": "west", "at": [13.6, 1.67, -2.6], "yaw": 78, "pitch": -8},
    {"name": "east", "at": [11.2, 1.67, -2.4], "yaw": -96, "pitch": -8},
    {"name": "south", "at": [12.2, 1.67, -3.0], "yaw": 200, "pitch": -8},
    {"name": "tuesdays", "at": [13.5, 1.6, -3.35], "yaw": -90, "pitch": -30, "station": "Generated/Props/DeskTuesdays/Station", "use": True},
]
