"""The great organ's console in the loft, and what an organist keeps beside it. Run cathedral.py, not this.

The keys, knobs, buttons and book are made by game/props/cathedral/organ_console.gd, from the same numbers as here:
x to the right, y up, and +z toward the player. The sounds come from tools/audio/cathedral_organ.py, the pieces from
tools/cathedral/organ_music.py and the printed pages and plates from tools/cathedral/organ_pages.py.
"""
from cathedral_kit import *

O = "cathedral_organ_"
S = "cathedral/organ_"
CONSOLE = (-15.9, MIDDLE)
JAMB_X, JAMB_Y, JAMB_Z, JAMB_TURN = 0.665, 1.055, -0.02, 0.39 # As in organ_console.gd
FELT, EBONY, BONE = "#5a1620 r1", "#15100d r0.4", "#e0d5b8 r0.35"


def frame(w, h, x, y, z, turn=None, t=0.035, deep=0.014, mat=OAK_LOOSE):
    """A raised frame round a panel: x and y are its lower middle."""
    return [b(w, t, deep, x, y, z, mat, r=0.004, turn=turn), b(w, t, deep, x, y + h - t, z, mat, r=0.004, turn=turn),
            b(t, h, deep, x - w / 2 + t / 2, y, z, mat, r=0.004, turn=turn), b(t, h, deep, x + w / 2 - t / 2, y, z, mat, r=0.004, turn=turn)]


def console():
    q = []
    # The lower case, with panels on its back and sides
    q += [b(1.80, 0.09, 0.62, 0, 0, -0.33, DARKOAK, r=0.012), b(1.70, 0.66, 0.50, 0, 0.09, -0.33, OAK_LOOSE), b(1.80, 0.035, 0.60, 0, 0.75, -0.33, DARKOAK, r=0.01)]
    for i in range(3):
        q += frame(0.52, 0.60, (i - 1) * 0.555, 0.12, -0.585)
        q += [b(0.40, 0.48, 0.008, (i - 1) * 0.555, 0.18, -0.583, "#4b3524 r0.6", r=0.003)]
    # The upper case and its cornice
    q += [b(1.62, 0.63, 0.30, 0, 0.785, -0.44, OAK_LOOSE), b(1.72, 0.03, 0.36, 0, 1.415, -0.43, DARKOAK, r=0.01), b(1.78, 0.025, 0.40, 0, 1.445, -0.43, OAK_LOOSE, r=0.01), b(1.64, 0.008, 0.012, 0, 1.40, -0.282, GILT)]
    for i in range(5): # A little blind arcade on the back, seen from the case
        q += [prism(pointed_outline(0.12, 0.34, 0.15, 0.0), 0.012, (i - 2) * 0.30, 0.84, -0.594, "#4b3524 r0.6")]
        q += [cyl(0.02, 0.36, (i - 2.5) * 0.30, 0.84, -0.60, OAK_LOOSE)]
    q += [cyl(0.02, 0.36, 2.5 * 0.30, 0.84, -0.60, OAK_LOOSE)]
    # Side posts, with turned caps
    for side in (-1, 1):
        q += [b(0.055, 1.44, 0.055, side * 0.872, 0, 0.115, OAK_LOOSE, r=0.008), b(0.05, 0.60, 0.40, side * 0.875, 0.75, -0.11, OAK_LOOSE, r=0.008), b(0.05, 0.75, 0.17, side * 0.872, 0, 0.02, OAK_LOOSE, r=0.006)]
        q += [lathe([[0, 0], [0.036, 0], [0.036, 0.012], [0.018, 0.022], [0.03, 0.045], [0.022, 0.07], [0, 0.082]], side * 0.872, 1.44, 0.115, GILT, sides=14)]
        q += [b(0.05, 0.05, 0.42, side * 0.875, 1.35, -0.10, DARKOAK, r=0.01)]
        # The jamb behind the knobs: an oak board, a dark field, a bead round it
        turn = [0, -side * math.degrees(JAMB_TURN), 0]
        out = lambda d: (side * JAMB_X - side * math.sin(JAMB_TURN) * d, JAMB_Z + math.cos(JAMB_TURN) * d)
        x, z = out(-0.018)
        q += [b(0.42, 0.60, 0.034, x, JAMB_Y - 0.30, z, OAK_LOOSE, r=0.006, turn=turn)]
        x, z = out(0.0)
        q += [b(0.375, 0.545, 0.003, x, JAMB_Y - 0.2725, z, "#241811 r0.45", turn=turn)]
        # The slope under the jamb
        q += [b(0.42, 0.035, 0.30, side * 0.665, 0.725, 0.075, OAK_LOOSE, r=0.008)]
    # Between the manuals: cheeks, and the slips below them
    for y, z, tall in ((0.76, 0.30, 0.055), (0.838, 0.205, 0.06), (0.916, 0.11, 0.07)):
        for side in (-1, 1):
            q += [b(0.045, tall, 0.165, side * 0.4495, y - 0.032, z - 0.075, DARKOAK, r=0.008)]
        q += [b(0.93, 0.012, 0.16, 0, y - 0.036, z - 0.078, DARKOAK)]
        if y > 0.8:
            q += [b(0.93, 0.05, 0.012, 0, y - 0.072, z - 0.006, "#241811 r0.45")]
        q += [b(0.852, 0.004, 0.006, 0, y + 0.0095, z - 0.146, FELT)]
    q += [b(0.99, 0.03, 0.37, 0, 0.692, 0.122, OAK_LOOSE, r=0.008), b(0.93, 0.035, 0.02, 0, 0.72, 0.298, DARKOAK, r=0.006)]
    q += [b(0.93, 0.16, 0.03, 0, 0.895, -0.045, "#241811 r0.45"), b(0.93, 0.11, 0.02, 0, 0.965, -0.034, "#241811 r0.45")]
    for side in (-1, 1): # Brackets that carry the keys
        q += [prism([[0, 0], [0.30, 0], [0.30, -0.05], [0.10, -0.16], [0.03, -0.32], [0, -0.32]], 0.05, side * 0.47, 0.692, 0.0, OAK_LOOSE, turn=[0, -90, 0])]
    # The ledge with the pushes, and the board that the book leans on
    q += [b(0.93, 0.050, 0.05, 0, 1.0455, -0.037, "#241811 r0.45", r=0.003), b(0.94, 0.016, 0.115, 0, 1.094, -0.075, DARKOAK, r=0.005), b(0.50, 0.012, 0.012, 0, 1.108, -0.082, BRASS, r=0.004), b(0.86, 0.05, 0.10, 0, 1.045, -0.11, OAK_LOOSE)]
    q += [b(0.86, 0.31, 0.02, 0, 1.092, -0.195, OAK_LOOSE, turn=[-19.5, 0, 0]), b(0.86, 0.30, 0.02, 0, 1.09, -0.285, OAK_LOOSE)]
    for side in (-1, 1):
        q += [cyl(0.012, 0.115, side * 0.325, 1.092, -0.10, BRASS)]
    # The kneeboard, and the frame of the pedals
    q += [b(1.70, 0.60, 0.025, 0, 0.09, -0.07, OAK_LOOSE), *frame(0.60, 0.26, -0.45, 0.40, -0.054), *frame(0.60, 0.26, 0.45, 0.40, -0.054)]
    q += [b(0.36, 0.30, 0.04, 0, 0.13, -0.05, "#15100d r0.9")]
    q += [b(0.03, 0.11, 0.66, side * 0.612, 0, 0.36, OAK_LOOSE, r=0.006) for side in (-1, 1)] + [b(1.25, 0.03, 0.62, 0, 0, 0.36, "#241811 r0.8"), b(1.25, 0.10, 0.03, 0, 0, 0.675, OAK_LOOSE, r=0.006), b(1.25, 0.05, 0.05, 0, 0.115, 0.055, OAK_LOOSE, r=0.008)]
    # The bench: ends cut in a curve, a rail, a leather top on two books of psalms on one side
    for side in (-1, 1):
        q += [prism([[-0.15, 0], [0.15, 0], [0.15, 0.04], [0.09, 0.09], [0.075, 0.30], [0.13, 0.44], [-0.13, 0.44], [-0.075, 0.30], [-0.09, 0.09], [-0.15, 0.04]], 0.04, side * 0.68, 0, 0.77, OAK_LOOSE, turn=[0, 90, 0])]
    q += [b(1.46, 0.035, 0.32, 0, 0.44, 0.77, OAK_LOOSE, r=0.01), b(1.26, 0.035, 0.28, 0, 0.475, 0.77, LEATHER, r=0.014), b(1.36, 0.06, 0.02, 0, 0.27, 0.86, OAK_LOOSE, r=0.005)]
    q += [b(0.94, 0.003, 0.004, 0, 1.0905, -0.0155, GILT)]
    # What the walker meets
    q += [hit(1.80, 1.45, 0.62, 0, 0, -0.33), hit(1.0, 0.36, 0.33, 0, 0.69, 0.12), hit(0.12, 1.4, 0.30, -0.87, 0, 0.06), hit(0.12, 1.4, 0.30, 0.87, 0, 0.06), hit(1.27, 0.12, 0.64, 0, 0, 0.36), hit(1.46, 0.51, 0.32, 0, 0, 0.77)]
    return prop(q, script=S + "console")


def settle():
    """Where the listeners sit, and the page turner between pieces."""
    q = [b(1.66, 0.045, 0.42, 0, 0.415, 0.22, OAK_LOOSE, r=0.012), b(1.66, 0.62, 0.03, 0, 0.44, 0.015, OAK_LOOSE, r=0.008), b(1.74, 0.05, 0.07, 0, 1.05, 0.02, DARKOAK, r=0.015), b(1.60, 0.03, 0.36, 0, 0.455, 0.225, "cathedral_cobalt_loose", r=0.014), b(1.6, 0.30, 0.02, 0, 0.10, 0.08, OAK_LOOSE)]
    for i in range(3):
        q += frame(0.50, 0.50, (i - 1) * 0.53, 0.52, 0.034, t=0.03, deep=0.012)
    for side in (-1, 1):
        q += [b(0.05, 1.08, 0.06, side * 0.845, 0, 0.03, OAK_LOOSE, r=0.008), b(0.05, 0.66, 0.06, side * 0.845, 0, 0.41, OAK_LOOSE, r=0.008), b(0.065, 0.04, 0.46, side * 0.845, 0.66, 0.22, DARKOAK, r=0.014)]
    q += [hit(1.74, 1.05, 0.06, 0, 0, 0.0), hit(1.66, 0.46, 0.42, 0, 0, 0.22)]
    return prop(q, seats=[{"at": [rn((i - 1) * 0.54), 0.485, 0.24], "size": [0.50, 0.92, 0.42]} for i in range(3)])


def cabinet():
    """Music in heaps behind a lattice. Its top is at 0.86."""
    q = [b(1.0, 0.07, 0.40, 0, 0, 0, DARKOAK, r=0.01), b(1.06, 0.035, 0.46, 0, 0.825, 0, DARKOAK, r=0.012), b(0.96, 0.77, 0.02, 0, 0.06, -0.18, OAK_LOOSE)]
    q += [b(0.025, 0.77, 0.36, x, 0.06, 0, OAK_LOOSE) for x in (-0.468, 0, 0.468)] + [b(0.92, 0.02, 0.33, 0, y, -0.01, OAK_LOOSE) for y in (0.32, 0.57)]
    colors, n = ["#5b2a22 r0.8", "#23365e r0.8", "#6b5a3a r0.85", "#2f4a3a r0.8", "#7a6a50 r0.9", "#8b1f28 r0.8", "#3a2f28 r0.8"], 0
    for shelf, y in enumerate((0.075, 0.34, 0.59)):
        for half in (-1, 1):
            x = half * 0.235 - 0.205
            flat = (shelf + (half > 0)) % 2 == 0
            if flat: # A heap of loose scores
                for i in range(5 + shelf):
                    w, t = 0.34 - 0.02 * (n * 7 % 4), 0.014 + 0.006 * (n * 5 % 3)
                    q += [b(w, t, 0.25, x + 0.205 + 0.01 * (n % 3 - 1), y, 0.0 + 0.008 * (n * 3 % 4), colors[n % 7] if n % 3 else PAPER, turn=[0, n * 11 % 9 - 4, 0])]
                    y += t + 0.001
                    n += 1
            else:
                while x < half * 0.235 + 0.17:
                    t = 0.018 + 0.007 * (n * 5 % 4)
                    q += [b(t, 0.175 + 0.012 * (n * 3 % 4), 0.23, x + t / 2, y, 0.0, colors[n % 7])]
                    x += t + 0.0015
                    n += 1
    q += [hit(1.06, 0.86, 0.46, 0, 0, 0)]
    return prop(q)


def candles():
    """A tall iron stand with three candles."""
    q = [lathe([[0, 0], [0.17, 0], [0.17, 0.015], [0.06, 0.05], [0.03, 0.10], [0, 0.10]], 0, 0, 0, IRON), cyl(0.024, 1.42, 0, 0.05, 0, IRON)]
    q += [lathe([[0, 0], [0.028, 0.006], [0.04, 0.03], [0.028, 0.054], [0, 0.06]], 0, y, 0, IRON, sides=12) for y in (0.55, 1.05)]
    q += [tube([[-0.20, 1.50, 0], [-0.17, 1.40, 0], [-0.08, 1.35, 0], [0, 1.33, 0], [0.08, 1.35, 0], [0.17, 1.40, 0], [0.20, 1.50, 0]], 0.009, IRON)]
    for x, y, tall in ((-0.20, 1.50, 0.17), (0, 1.47, 0.24), (0.20, 1.50, 0.12)):
        q += [lathe([[0, 0], [0.02, 0], [0.05, 0.014], [0.052, 0.022], [0, 0.018]], x, y, 0, IRON, sides=14), cyl(0.032, tall, x, y + 0.018, 0, WAX)]
        q += [lathe([[0, 0], [0.0065, 0.009], [0.005, 0.022], [0, 0.042]], x, y + tall + 0.024, 0, FLAME, sides=8), cyl(0.003, 0.012, x, y + tall + 0.016, 0, "#15100d r1")]
    return prop(q + [hit(0.30, 1.75, 0.30, 0, 0, 0)])


def rug():
    q = [b(2.5, 0.008, 2.05, 0, 0, 0, "cathedral_cobalt"), b(2.3, 0.0015, 1.85, 0, 0.008, 0, "#a5833f r0.95"), b(2.24, 0.0015, 1.79, 0, 0.0092, 0, "cathedral_cobalt")]
    return prop(q)


PROPS = {
    O + "console": console(),
    O + "fittings": prop([], script=S + "fittings"),
    O + "settle": settle(), O + "cabinet": cabinet(), O + "candles": candles(), O + "rug": rug(),
    O + "metronome": prop([prism([[-0.055, 0], [0.055, 0], [0.022, 0.205], [-0.022, 0.205]], 0.075, 0, 0.008, -0.012, "#4a2c1e r0.35"), b(0.13, 0.012, 0.12, 0, 0, 0, "#33231a r0.4", r=0.004), b(0.05, 0.012, 0.05, 0, 0.213, -0.012, "#4a2c1e r0.35", r=0.004)], script=S + "metronome"),
}


def place():
    x, z = CONSOLE
    props = on(GALLERIES,
        P("organ_rug", O + "rug", x + 0.45, z, 90), P("organ_console", O + "console", x, z, 90), P("organ_fittings", O + "fittings", x, z, 90),
        P("organ_settle", O + "settle", -16.95, 10.35, 90), P("organ_cabinet", O + "cabinet", -16.75, 6.0, 90),
        P("organ_candles_north", O + "candles", -16.62, 6.95, 90), P("organ_candles_south", O + "candles", -16.62, 9.25, 90),
        P("organ_metronome", O + "metronome", -16.72, 6.33, 78, 0.86),
    )
    props += [paper("organ_notebook", -16.68, 5.98, 86, 0.862, "cathedral_organ/notebook", GALLERIES), paper("organ_card", -16.70, 5.66, 100, 0.862, "cathedral_organ/card", GALLERIES)]
    lights = [glow("organ_glow_north", -16.4, 6.95, 1.95, 1.1, 5.5, storey=GALLERIES), glow("organ_glow_south", -16.4, 9.25, 1.95, 1.1, 5.5, storey=GALLERIES)]
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "console", "level": 77, "at": [-14.15, 1.6, 9.15], "yaw": 62, "pitch": -20},
    {"name": "seat", "level": 77, "at": [-14.9, 1.31, 8.15], "yaw": 90, "pitch": -19, "fov": 60},
    {"name": "loft", "level": 77, "at": [-13.75, 1.67, 5.6], "yaw": 135, "pitch": -10},
    {"name": "left", "level": 77, "at": [-15.25, 1.35, 8.2], "yaw": 60, "pitch": -14, "fov": 45},
    {"name": "cabinet", "level": 77, "at": [-15.5, 1.5, 6.6], "yaw": 65, "pitch": -28},
    {"name": "playing", "level": 77, "at": [-14.9, 1.31, 8.15], "yaw": 90, "pitch": -19, "fov": 60, "station": "Generated/Props/OrganConsole/Station", "use": True, "call": ["play_piece", "hundredth"]},
    {"name": "lesson", "level": 77, "at": [-14.9, 1.31, 8.15], "yaw": 90, "pitch": -19, "fov": 32, "station": "Generated/Props/OrganConsole/Station", "use": True, "call": ["learn_piece", "greensleeves"], "look": [4, -10]},
    {"name": "feet", "level": 77, "at": [-14.9, 1.31, 8.15], "yaw": 90, "pitch": -19, "fov": 60, "station": "Generated/Props/OrganConsole/Station", "use": True, "call": ["learn_piece", "passacaglia"], "look": [0, -36]},
    {"name": "glass", "level": 77, "at": [-14.9, 1.38, 8.25], "yaw": 111, "pitch": 13, "fov": 40},
    {"name": "mirror", "level": 77, "at": [-15.7, 1.75, 8.15], "yaw": 270, "pitch": -4, "fov": 60},
]
