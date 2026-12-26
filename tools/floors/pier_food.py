"""The food of Cloud Pier: four stands on 35, and the Starlight Garden on 38.

Everything that stands still on a storey is one prop, `pier_food_stands` or `pier_food_garden`,
so all of it shares its materials and costs few draws. Each machine is a prop of its own that
only makes what moves; the still parts of it are the functions here with the same name.
"""
import math

from pier_kit import *

STEEL = "#9b9c96 r0.42 m0.65"
SCRIPT = "pier/food_"
A35, A38 = (10.0, 8.0), (10.0, 9.0) # Where the two big props stand.


class Set:
    """Parts and seats from many things, moved into one prop."""

    def __init__(self, origin):
        self.origin, self.boxes, self.seats, self.things = origin, [], [], []

    def _to(self, at, x, z, yaw, y):
        c, n = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        return [rn(x - self.origin[0] + at[0] * c + at[2] * n), rn(at[1] + y), rn(z - self.origin[1] - at[0] * n + at[2] * c)]

    def add(self, parts, x, z, yaw=0, y=0.0, seats=()):
        for p in parts:
            p = {**p, "at": self._to(p["at"], x, z, yaw, y)}
            if yaw:
                turn = p.get("turn", [0, 0, 0])
                p["turn"] = [turn[0], turn[1] + yaw, turn[2]]
            if "thing" in p: # From tools/assets/fair_food.py
                self.things.append([p["thing"], p["at"], p.get("turn", [0, 0, 0]), p["scale"]])
            else:
                self.boxes.append(p)
        for q in seats:
            self.seats.append({**q, "at": self._to(q["at"], x, z, yaw, y), "yaw": q.get("yaw", 0) + yaw})

    def prop(self, script):
        return prop(self.boxes, script=script, merge=True, seats=self.seats)


def ring_path(r, y, n=20, axis="y"):
    pts = [[r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n)] for i in range(n + 1)]
    return [[a, y, c] for a, c in pts] if axis == "y" else [[a, c + r + y, 0] for a, c in pts]


def bar(a, c, w, mat, d=None):
    """A square bar from one point to another."""
    v = [c[i] - a[i] for i in range(3)]
    long = math.dist(a, c)
    flat = math.hypot(v[0], v[2])
    pitch, yaw = math.degrees(math.atan2(flat, v[1])), math.degrees(math.atan2(v[0], v[2]))
    return b(w, long, d or w, (a[0] + c[0]) / 2, (a[1] + c[1]) / 2 - long / 2, (a[2] + c[2]) / 2, mat, turn=[pitch, yaw, 0])


# --- What a stand is furnished with

def deck(width, depth=0.5):
    """More counter behind booth()'s narrow one, for machines."""
    seams = [b(width - 0.14, 0.0016, 0.004, 0, 0.9395 if z < -0.44 else 0.9495, z, DARK) for z in (-0.1, -0.21, -0.33, -0.44, -0.56, -0.7, -0.82)]
    return [s(width - 0.12, 0.06, depth, 0, 0.88, -0.44 - depth / 2, WOOD), b(width - 0.2, 0.85, 0.03, 0, 0.04, -0.44 - depth + 0.05, DARK), *seams]


def name_board(width, color, tall=3.0):
    """Where food_stands.gd and food_garden.gd paint a stand's name, over the awning, and what it sells, on the front."""
    return [b(width, 0.36, 0.05, 0, tall + 0.05, -0.42, color, r=0.012), b(width + 0.05, 0.035, 0.07, 0, tall + 0.4, -0.42, GOLD), b(width + 0.05, 0.035, 0.07, 0, tall + 0.03, -0.42, GOLD),
            b(1.75, 0.15, 0.02, 0, 0.44, 0.012, CREAM), b(1.8, 0.012, 0.022, 0, 0.428, 0.012, GOLD), b(1.8, 0.012, 0.022, 0, 0.59, 0.012, GOLD)]


def shelf(width, x, y, z, goods):
    parts = [b(width, 0.025, 0.2, x, y, z, WOOD), b(0.02, 0.12, 0.16, x - width * 0.4, y - 0.12, z - 0.01, IRON), b(0.02, 0.12, 0.16, x + width * 0.4, y - 0.12, z - 0.01, IRON)]
    return parts + [{**p, "at": [rn(p["at"][0] + x), rn(p["at"][1] + y + 0.025), rn(p["at"][2] + z)]} for p in goods]


def thing(name, x, y, z, turn=(0, 0, 0), scale=1.0):
    """Something from tools/assets/fair_food.py, which sculpted_set.gd draws."""
    return {"thing": name, "at": [x, y, z], "turn": list(turn), "scale": scale}


PAINTS = {CORAL: "coral", TEAL: "teal", BUTTER: "butter", CREAM: "cream"}


def bottle(x, z, mat, h=0.22):
    return [thing("bottle_" + PAINTS[mat], x, 0, z, (0, 25 * math.sin(x * 40), 0), rn(h / 0.22))]


def tin(x, z, mat, h=0.16, w=0.12):
    wide = rn(w / 0.12)
    return [thing("tin_" + PAINTS[mat], x, 0, z, (0, 20 * math.sin(x * 31), 0), [wide, rn(h / 0.16), wide])]


def cups(x, z, n=9, mat=CREAM):
    """A stack of paper cups, upside down."""
    return [lathe([[0.046, 0], [0.034, 0.1], [0, 0.1]], x, 0, z, mat, sides=10)] + [cyl(0.074, 0.006, x, 0.1 + i * 0.013, z, CORAL if i % 2 else mat) for i in range(n)]


def crate(w=0.5, h=0.32, d=0.36):
    parts = [hit(w, h, d, 0, 0, 0), b(w - 0.03, h - 0.04, d - 0.03, 0, 0.01, 0, DARK)]
    for i in range(3):
        for z in (-d / 2, d / 2):
            parts.append(b(w, h / 3 - 0.02, 0.015, 0, i * h / 3 + 0.01, z, WOOD))
        for x in (-w / 2, w / 2):
            parts.append(b(0.015, h / 3 - 0.02, d, x, i * h / 3 + 0.01, 0, WOOD))
    return parts


def hanging_scallop(width, tall=3.0):
    """The end of an awning's edge that has come loose and hangs."""
    return [prism([[-0.07, 0.62], [0.07, 0.62], [0.06, 0.05], [0, 0], [-0.05, 0.09]], 0.01, width / 2 - 0.02, tall - 1.0, 0.54, CREAM, turn=[0, 0, 7])]


def spoked(r, x, y, z, mat, spokes=10):
    parts = [tube(ring_path(r, y, 24, "z"), 0.02, mat, x, 0, z, sides=6), cyl(0.11, 0.07, x, y + r - 0.035, z, GOLD, turn=[90, 0, 0])]
    for i in range(spokes):
        a = 2 * math.pi * i / spokes
        parts.append(b(0.022, r - 0.05, 0.022, x + math.sin(a) * r / 2, y + r + math.cos(a) * r / 2 - (r - 0.05) / 2, z, mat, turn=[0, 0, -math.degrees(a)]))
    return parts


# --- Machines: the parts that never move. The scripts know these measures.

def cotton_candy():
    z, y = -0.36, 0.95
    parts = [
        s(0.6, 0.2, 0.56, 0, y, z - 0.02, RUSTY["coral"], r=0.03),
        b(0.5, 0.12, 0.012, 0, y + 0.04, z + 0.264, STEEL), # Panel
        cyl(0.09, 0.012, -0.14, y + 0.055, z + 0.272, DARK, turn=[90, 0, 0]), cyl(0.074, 0.013, -0.14, y + 0.063, z + 0.274, CREAM, turn=[90, 0, 0]),
        b(0.004, 0.035, 0.004, -0.148, y + 0.066, z + 0.283, CORAL, turn=[0, 0, 28]),
        cyl(0.17, 0.05, 0, y + 0.2, z, IRON),
        lathe([[0.1, 0], [0.17, 0.0], [0.3, 0.06], [0.318, 0.2], [0.332, 0.21], [0.332, 0.22], [0.312, 0.222], [0.3, 0.205], [0.284, 0.08], [0.16, 0.02], [0, 0.016]], 0, y + 0.22, z, STEEL, sides=40),
        b(0.1, 0.05, 0.004, 0.2, y + 0.215, z + 0.258, CREAM, turn=[-12, 38, -8]), # Tape over a split seam.
    ]
    for i in range(4): # Rubber feet and bolts
        parts.append(cyl(0.025, 0.01, -0.21 + 0.14 * i, y + 0.145, z + 0.272, GOLD, turn=[90, 0, 0]))
    for i in range(4): # Where the jars of sugar stand
        parts += [cyl(0.098, 0.015, -0.9 + 0.13 * i, y, -0.62 + 0.03 * (i % 2), STEEL)]
    parts += [cyl(0.02, 0.36, 0.55, y, -0.6, IRON), cyl(0.13, 0.02, 0.55, y, -0.6, IRON)] # Paper cones, nested
    for i in range(9):
        parts.append(lathe([[0.012, 0], [0.036, 0.19], [0.033, 0.19]], 0.55, y + 0.06 + 0.026 * i, -0.6, CREAM if i % 3 else CORAL, sides=12))
    return parts


def popcorn_wagon():
    red, w, d = RUSTY["coral"], 1.5, 0.76
    parts = [
        s(w, 0.46, d, 0, 0.46, 0, red, r=0.02), b(w + 0.06, 0.04, d + 0.06, 0, 0.92, 0, GOLD), b(w + 0.03, 0.03, d + 0.03, 0, 0.45, 0, GOLD),
        b(0.86, 0.3, 0.014, -0.2, 0.54, d / 2 + 0.002, CREAM), b(0.8, 0.24, 0.014, -0.2, 0.57, d / 2 + 0.006, red),
        b(0.86, 0.3, 0.014, -0.2, 0.54, -d / 2 - 0.002, CREAM), b(0.8, 0.24, 0.014, -0.2, 0.57, -d / 2 - 0.006, red),
        b(w, 0.03, d + 0.02, 0, 0.955, 0, STEEL), hit(w, 0.8, 0.02, 0, 0.96, -d / 2),
        s(0.78, 0.03, 0.24, 0.32, 0.932, 0.5, WOOD), bar([0.05, 0.94, 0.58], [0.05, 0.7, 0.4], 0.02, GOLD), bar([0.6, 0.94, 0.58], [0.6, 0.7, 0.4], 0.02, GOLD),
        b(w + 0.16, 0.05, d + 0.16, 0, 1.78, 0, GOLD), b(w + 0.08, 0.07, d + 0.08, 0, 1.83, 0, red), b(w - 0.2, 0.08, d - 0.14, 0, 1.9, 0, "pier_canvas_red"),
        b(w - 0.5, 0.06, d - 0.34, 0, 1.98, 0, red), sph(0.12, 0.12, 0.12, 0, 2.03, 0, GOLD, sides=10),
        b(w - 0.1, 0.02, d - 0.1, 0, 1.755, 0, CREAM),
        # Glass. The serving side is open at the right.
        b(w - 0.08, 0.76, 0.006, 0, 0.99, -d / 2 + 0.02, "glass"), b(0.006, 0.76, d - 0.08, -w / 2 + 0.03, 0.99, 0, "glass"), b(0.006, 0.76, d - 0.08, w / 2 - 0.03, 0.99, 0, "glass"),
        b(0.66, 0.76, 0.006, -0.37, 0.99, d / 2 - 0.02, "glass"),
        # The rod the kettle swings on, and its bracket
        cyl(0.018, 0.2, -0.36, 1.56, 0, STEEL), b(0.05, 0.03, 0.34, -0.36, 1.54, 0, STEEL), b(0.03, 0.17, 0.012, -0.36, 1.4, 0.165, STEEL), b(0.03, 0.17, 0.012, -0.36, 1.4, -0.165, STEEL),
        cyl(0.2, 0.05, -0.36, 1.0, 0, IRON), cyl(0.05, 0.09, -0.36, 0.985, 0, IRON), # Burner
        # The pump of butter
        cyl(0.11, 0.16, 0.6, 0.96, 0.5, STEEL), cyl(0.118, 0.012, 0.6, 1.12, 0.5, GOLD), b(0.07, 0.05, 0.004, 0.6, 1.02, 0.556, CREAM),
        # Handles to push it by
        bar([-0.75, 0.86, 0.3], [-1.02, 0.98, 0.3], 0.03, WOOD), bar([-0.75, 0.86, -0.3], [-1.02, 0.98, -0.3], 0.03, WOOD), cyl(0.035, 0.66, -1.02, 0.65, 0, WOOD, turn=[90, 0, 0]),
        hit(0.3, 0.2, 0.7, -0.9, 0.85, 0),
        s(0.05, 0.46, 0.05, 0.62, 0, 0, IRON), hit(1.4, 0.45, 0.8, 0, 0, 0),
        *bulbs(-w / 2, w / 2, 1.735, d / 2 + 0.06, 0.12),
        *[{**p, "at": [p["at"][0], p["at"][1], d / 2 + 0.085]} for p in scallops(w + 0.14, 1.68, 0, ["pier_canvas_red", CREAM], 0.11, 0.14)],
    ]
    for x in (-w / 2 + 0.03, 0.0, w / 2 - 0.03):
        parts += [b(0.03, 0.8, 0.03, x, 0.97, z, GOLD) for z in (d / 2 - 0.02, -d / 2 + 0.02)]
    for z in (0.44, -0.44):
        parts += spoked(0.36, 0.28, 0, z, BUTTER, 12) + spoked(0.2, -0.52, 0, z, BUTTER, 8)
    parts += [cyl(0.03, 0.9, 0.28, 0.36 - 0.45, 0, IRON, turn=[90, 0, 0]), cyl(0.03, 0.9, -0.52, 0.2 - 0.45, 0, IRON, turn=[90, 0, 0])]
    return parts


def lemonade(): # In the middle of its part of the counter.
    y = 0.95
    parts = [
        # The press: a foot, a post, an arm over it and the cup that holds the lemon
        b(0.2, 0.025, 0.26, 0, y, -0.3, IRON, r=0.01), cyl(0.032, 0.42, 0, y, -0.4, IRON), b(0.05, 0.035, 0.18, 0, y + 0.4, -0.34, IRON, r=0.01),
        b(0.04, 0.03, 0.13, 0, y + 0.19, -0.33, IRON), lathe([[0.02, 0], [0.05, 0.02], [0.058, 0.07], [0.053, 0.07], [0.045, 0.026], [0, 0.02]], 0, y + 0.18, -0.24, STEEL, sides=20),
        cyl(0.012, 0.03, 0, y + 0.155, -0.24, STEEL),
        # Lemons, a board of halves, sugar, ice
        lathe([[0.06, 0], [0.08, 0.004], [0.14, 0.09], [0.146, 0.09], [0.146, 0.098], [0.136, 0.098], [0.076, 0.012], [0, 0.01]], -0.48, y, -0.42, TEAL, sides=20),
        b(0.26, 0.018, 0.17, -0.3, y, -0.14, WOOD),
        lathe([[0.05, 0], [0.056, 0.01], [0.056, 0.1], [0.05, 0.11], [0.044, 0.1], [0.044, 0.02], [0, 0.02]], 0.24, y, -0.16, STEEL, sides=16), cyl(0.088, 0.075, 0.24, y + 0.01, -0.16, CREAM),
        lathe([[0.09, 0], [0.1, 0.0], [0.12, 0.15], [0.127, 0.155], [0.117, 0.16], [0.095, 0.02], [0, 0.02]], 0.48, y, -0.42, STEEL, sides=20), tube([[-0.12, 0.16, 0], [-0.09, 0.24, 0], [0, 0.27, 0], [0.09, 0.24, 0], [0.12, 0.16, 0]], 0.004, IRON, 0.48, y, -0.42),
    ]
    for i, (x, h, z) in enumerate(((0, 0.03, 0), (-0.06, 0.05, 0.03), (0.06, 0.05, 0.02), (0.0, 0.055, -0.06), (0.02, 0.1, 0.02), (-0.04, 0.1, -0.03))):
        parts.append(thing("lemon", -0.48 + x, y + h + 0.033, -0.42 + z, (i * 40, i * 53, 20 * (i % 3 - 1))))
    for x, z in ((-0.36, -0.18), (-0.27, -0.12), (-0.34, -0.09)):
        parts.append(thing("lemon_half", x, y + 0.05, z, (6 * math.sin(x * 50), x * 900, 5)))
    return parts


def soda_fountain():
    y = 0.95
    parts = [
        b(0.84, 0.05, 0.46, 0, y, -0.38, IRON), s(0.8, 0.44, 0.3, 0, y + 0.05, -0.48, RUSTY["teal"], r=0.05), b(0.7, 0.012, 0.13, 0, y + 0.05, -0.24, STEEL),
        b(0.82, 0.03, 0.32, 0, y + 0.29, -0.48, STEEL, r=0.012), b(0.36, 0.13, 0.014, 0, y + 0.335, -0.327, CREAM, r=0.006),
        lathe([[0.1, 0], [0.1, 0.05], [0.07, 0.11], [0.03, 0.14], [0, 0.14]], 0, y + 0.48, -0.48, STEEL, sides=20), sph(0.05, 0.05, 0.05, 0, y + 0.61, -0.48, GOLD, sides=10),
        sph(0.13, 0.1, 0.02, 0.29, y + 0.13, -0.331, DARK, sides=14), sph(0.12, 0.09, 0.026, 0.288, y + 0.134, -0.334, RUSTY["teal"], sides=14), # The dent
    ]
    for x in (-0.26, 0.0, 0.26):
        parts += [cyl(0.05, 0.05, x, y + 0.245, -0.29, STEEL, turn=[90, 0, 0]), tube([[0, 0.05, -0.05], [0, 0.05, 0.02], [0, 0.03, 0.045], [0, 0, 0.045]], 0.013, STEEL, x, y + 0.215, -0.265)]
        parts += [b(0.05, 0.004, 0.01, x + 0.02 * k, y + 0.0625, -0.24, DARK) for k in (-2, -1, 0, 1, 2)]
    return parts


def hot_dogs(): # The grill on the left, a tray to work on in the middle, onions on the right.
    y = 0.95
    gx, gz = -0.78, -0.4
    parts = [
        s(0.66, 0.1, 0.52, gx, y, gz, RUSTY["cream"], r=0.02), b(0.6, 0.05, 0.012, gx, y + 0.025, gz + 0.262, STEEL),
        b(0.03, 0.14, 0.5, gx - 0.31, y + 0.08, gz, STEEL), b(0.03, 0.14, 0.5, gx + 0.31, y + 0.08, gz, STEEL), b(0.58, 0.01, 0.46, gx, y + 0.095, gz, DARK),
        b(0.62, 0.006, 0.34, gx, y + 0.45, gz - 0.02, "glass", turn=[14, 0, 0]), b(0.02, 0.26, 0.02, gx - 0.31, y + 0.2, gz - 0.12, STEEL), b(0.02, 0.26, 0.02, gx + 0.31, y + 0.2, gz - 0.12, STEEL),
        b(0.4, 0.012, 0.2, 0, y, -0.2, STEEL, r=0.005), b(0.36, 0.004, 0.16, 0, y + 0.011, -0.2, CREAM), # Tray and paper
        s(0.46, 0.18, 0.36, 0.1, y, -0.68, RUSTY["teal"], r=0.02), b(0.38, 0.03, 0.28, 0.1, y + 0.17, -0.68, "#c98f4c r0.85"), # Bun box
        s(0.5, 0.1, 0.42, 0.95, y, -0.42, RUSTY["cream"], r=0.02), cyl(0.3, 0.02, 0.95, y + 0.1, -0.42, IRON),
        lathe([[0.13, 0], [0.18, 0.05], [0.186, 0.05], [0.13, 0.008], [0, 0.008]], 0.95, y + 0.12, -0.42, IRON, sides=28), bar([1.12, y + 0.165, -0.32], [1.33, y + 0.2, -0.2], 0.024, WOOD),
        b(0.09, 0.06, 0.014, 0.95, y + 0.02, -0.2, STEEL),
    ]
    for i in range(4):
        parts.append(cyl(0.03, 0.014, gx - 0.2 + 0.13 * i, y + 0.035, gz + 0.27, DARK, turn=[90, 0, 0]))
    for i in range(8): # Rollers
        parts.append(cyl(0.032, 0.58, gx, y + 0.15 - 0.29, gz - 0.2 + 0.057 * i, STEEL, turn=[0, 0, 90]))
    for i in range(8): # Buns
        parts.append(thing("bun", 0.02 + 0.17 * (i % 2), y + 0.185 + 0.03 * (i // 4), -0.77 + 0.06 * (i % 4), (0, 5 * math.sin(i * 2.3), 0), 0.93))
    return parts


def candy_apples():
    y = 0.95
    parts = [
        b(0.42, 0.09, 0.4, 0, y, -0.42, IRON, r=0.02), cyl(0.24, 0.02, 0, y + 0.09, -0.42, DARK),
        lathe([[0.1, 0], [0.15, 0.015], [0.185, 0.07], [0.19, 0.17], [0.2, 0.178], [0.2, 0.184], [0.183, 0.18], [0.176, 0.075], [0.14, 0.03], [0, 0.03]], 0, y + 0.11, -0.42, "#8a5136 r0.5 m0.5", sides=32),
        tube([[-0.2, 0, 0], [-0.25, 0.03, 0], [-0.25, -0.03, 0.0], [-0.2, -0.03, 0]], 0.009, IRON, 0, y + 0.24, -0.42), tube([[0.2, 0, 0], [0.25, 0.03, 0], [0.25, -0.03, 0.0], [0.2, -0.03, 0]], 0.009, IRON, 0, y + 0.24, -0.42),
        b(0.42, 0.014, 0.3, -0.52, y, -0.24, STEEL, r=0.006), b(0.24, 0.02, 0.2, 0.36, y, -0.2, STEEL, r=0.006), b(0.21, 0.012, 0.17, 0.36, y + 0.012, -0.2, "#a9793f r0.9"),
        *[sph(0.012, 0.01, 0.012, 0.36 + 0.09 * math.sin(i * 2.4) * (i / 30) ** 0.5, y + 0.02, -0.2 + 0.07 * math.cos(i * 2.4) * (i / 30) ** 0.5, "#a9793f r0.9", sides=5) for i in range(30)],
    ]
    for i in range(8): # Apples with their sticks up
        x, z = -0.66 + 0.093 * (i % 4), -0.31 + 0.12 * (i // 4)
        parts.append(thing("stick_apple", x, y + 0.013, z, (6 * math.sin(i * 2), i * 77, 6 * math.cos(i * 3))))
    return parts


def taffy_puller():
    y = 0.95
    parts = [
        s(0.74, 0.07, 0.4, 0, y, -0.55, IRON, r=0.02), b(0.6, 0.56, 0.14, 0, y + 0.07, -0.68, RUSTY["teal"], r=0.03), hit(0.7, 0.6, 0.2, 0, y + 0.07, -0.68),
        b(0.66, 0.03, 0.18, 0, y + 0.62, -0.68, GOLD, r=0.01), b(0.3, 0.09, 0.012, 0, y + 0.1, -0.605, CREAM, r=0.005),
        cyl(0.2, 0.2, 0.0, y + 0.66, -0.7, IRON, turn=[90, 0, 0]), b(0.2, 0.04, 0.16, 0, y + 0.645, -0.7, IRON), # Motor
        cyl(0.05, 0.02, 0.0, y + 0.75, -0.585, STEEL, turn=[90, 0, 0]),
        b(0.05, 0.12, 0.03, 0.34, y + 0.2, -0.6, IRON), # Where the lever turns
        b(0.62, 0.012, 0.2, -0.02, y + 0.0, -0.14, STEEL, r=0.005), # Tray for the batches
    ]
    return parts


# --- The Starlight Garden

def table(r=0.42):
    return [cyl(2 * r, 0.03, 0, 0.7075, 0, WOOD), tube(ring_path(r, 0.725, 28), 0.017, TEAL, sides=6), hit(1.4 * r, 0.74, 1.4 * r, 0, 0, 0),
            lathe([[0.16, 0], [0.15, 0.03], [0.05, 0.07], [0.028, 0.14], [0.028, 0.71], [0, 0.71]], 0, 0, 0, IRON, sides=14),
            *[bar([0.05 * math.cos(a), 0.09, 0.05 * math.sin(a)], [0.26 * math.cos(a), 0.012, 0.26 * math.sin(a)], 0.03, IRON) for a in (0.5, 2.6, 4.7)]]


def umbrella(y=2.35, r=1.12, rise=0.42, missing=(), torn=(), lean=0):
    parts = [cyl(0.036, y - 0.7, 0, 0.7, 0, CREAM), sph(0.07, 0.07, 0.07, 0, y + 0.02, 0, GOLD, sides=8)]
    half = math.pi / 8
    long = math.hypot(r * math.cos(half), rise)
    wide = r * math.sin(half)
    lean_down = -math.degrees(math.asin(r * math.cos(half) / long))
    for i in range(8):
        a = 45 * i
        c, n = math.cos(math.radians(a)), math.sin(math.radians(a))
        mid = r * math.cos(half) / 2
        rib = math.radians(a + 22.5)
        parts.append(bar([0, y - 0.01, 0], [math.sin(rib) * r, y - rise - 0.015, math.cos(rib) * r], 0.012, IRON))
        if i in missing:
            continue
        shape = [[-wide, 0], [wide, 0], [0.01, long], [-0.01, long]]
        if i in torn: # Ripped along one rib
            shape = [[-wide, 0], [-wide * 0.1, 0.05], [0.02, 0.24], [wide * 0.22, 0.21], [wide * 0.2, 0.5], [0.05, 0.66], [0.01, long], [-0.01, long]]
        parts.append(prism(shape, 0.005, n * mid, y - rise / 2 - long / 2, c * mid, "pier_canvas_teal", turn=[lean_down, a, 0]))
        edge = r * math.cos(half)
        for k in ((-1, 0, 1) if i not in torn else (-1,)):
            parts.append({**prism([[-wide / 3, 0.09], [wide / 3, 0.09], [wide / 4, 0.02], [0, 0], [-wide / 4, 0.02]], 0.004, n * edge + c * k * wide * 0.66, y - rise - 0.09, c * edge - n * k * wide * 0.66, CREAM if (i + k) % 2 else "pier_canvas_teal"), "turn": [0, a, 0]})
        if i in torn: # What came off hangs from the rib.
            parts.append(prism([[-0.09, 0.62], [0.06, 0.62], [0.09, 0.2], [0.03, 0], [-0.03, 0.16], [-0.08, 0.1]], 0.005, math.sin(rib) * r * 0.86, y - rise - 0.55, math.cos(rib) * r * 0.86, "pier_canvas_teal", turn=[4, a + 30, 6]))
    return parts


def chair(broken=False):
    """A folding chair of thin slats, facing +Z."""
    w = 0.21
    parts = [hit(0.42, 0.44, 0.38, 0, 0, 0), hit(0.4, 0.42, 0.05, 0, 0.44, -0.22)]
    for x in (-w, w):
        parts += [bar([x, 0, 0.19], [x, 0.86, -0.27], 0.022, TEAL), bar([x * 0.9, 0, -0.2], [x * 0.9, 0.44, 0.17], 0.02, TEAL)]
    parts += [bar([-w, 0.12, 0.128], [w, 0.12, 0.128], 0.014, TEAL), bar([-w, 0.1, -0.12], [w, 0.1, -0.12], 0.014, TEAL)]
    for i in range(6):
        if not (broken and i == 3):
            parts.append(b(0.42, 0.014, 0.05, 0, 0.435, 0.165 - 0.064 * i, WOOD))
    for i, y in enumerate((0.6, 0.69, 0.78)):
        z = 0.19 - 0.535 * y + 0.012
        parts.append(b(0.44, 0.06, 0.012, 0, y, z, WOOD if not (broken and i == 1) else CORAL, turn=[-28, 0, 0]))
    return parts


CHAIR_SEAT = [{"at": [0, 0.45, 0.0], "size": [0.46, 0.92, 0.5]}]


def bench(mat=RUSTY["teal"]):
    """A park bench with iron ends, facing +Z."""
    parts = [hit(1.6, 0.44, 0.44, 0, 0, 0.0), hit(1.6, 0.5, 0.06, 0, 0.44, -0.26)]
    for x in (-0.72, 0, 0.72):
        parts += [bar([x, 0, 0.2], [x, 0.41, 0.19], 0.04, IRON), bar([x, 0, -0.24], [x, 0.42, -0.17], 0.04, IRON), bar([x, 0.4, 0.22], [x, 0.4, -0.2], 0.035, IRON), bar([x, 0.4, -0.2], [x, 0.9, -0.31], 0.035, IRON)]
    for x in (-0.74, 0.74):
        parts += [tube([[0, 0.41, 0.2], [0, 0.6, 0.23], [0, 0.65, 0.17], [0, 0.63, -0.1], [0, 0.62, -0.24]], 0.016, IRON, x, 0, 0, sides=6)]
    parts += [b(1.6, 0.025, 0.075, 0, 0.42, 0.18 - 0.095 * i, mat if i != 2 else WOOD) for i in range(4)]
    parts += [b(1.6, 0.085, 0.022, 0, 0.5 + 0.13 * i, -0.21 - 0.027 * i, mat, turn=[-12, 0, 0]) for i in range(3)]
    return parts


BENCH_SEATS = [{"at": [x, 0.45, 0.0], "size": [0.76, 0.95, 0.55]} for x in (-0.4, 0.4)]


def dead_palm(seed, tall=1.5, shoots=1):
    straw, trunk = "#8b744a r0.95", "#5d4a37 r0.95"
    parts = [lathe([[0.17, 0], [0.2, 0.02], [0.25, 0.34], [0.28, 0.35], [0.28, 0.41], [0.25, 0.41], [0.24, 0.36], [0, 0.35]], 0, 0, 0, CORAL, sides=18), hit(0.46, 0.41, 0.46, 0, 0, 0),
             cyl(0.47, 0.01, 0, 0.35, 0, DARK), lathe([[0.075, 0], [0.05, 0.1], [0.055, tall - 0.4], [0.035, tall - 0.33], [0, tall - 0.33]], 0, 0.34, 0, trunk, sides=9)]
    parts += [cyl(0.125 - 0.01 * (i % 2), 0.015, 0, 0.45 + i * 0.09, 0, straw) for i in range(int((tall - 0.5) / 0.09))]

    def leaf(long, wide): # Leaflets along both sides of a rib, many gone
        left, right, n = [], [], 12
        for i in range(n):
            t = (i + 0.5) / n
            w = wide * math.sin(math.pi * (0.2 + 0.75 * t)) * (0.35 if (i * 5 + seed) % 4 == 0 else 1)
            for side, row in ((-1, left), (1, right)):
                row += [[side * 0.006, long * (t - 0.03)], [side * w, long * (t - 0.09)], [side * w * 0.55, long * (t - 0.035)], [side * 0.006, long * (t + 0.012)]]
        return [[0, 0]] + right + [[0.002, long]] + left[::-1]
    for i in range(9):
        a = i * 40 + seed * 17
        c, n = math.cos(math.radians(a)), math.sin(math.radians(a))
        up, down = 0.42 + 0.06 * (i % 3), 0.62 + 0.07 * ((i * 2) % 3)
        out = 0.3 + 0.05 * ((i + seed) % 3)
        rise = math.sqrt(max(up * up - out * out, 0.0004))
        lean = math.degrees(math.asin(min(out / up, 1)))
        parts.append(prism(leaf(up, 0.1), 0.004, n * out / 2, tall + rise / 2 - up / 2, c * out / 2, straw, turn=[lean, a, 0]))
        parts.append(prism([[p[0], down - p[1]] for p in leaf(down, 0.12)], 0.004, n * (out + 0.03), tall + rise - down, c * (out + 0.03), straw, turn=[-5, a, 0]))
    for i in range(shoots):
        parts += [prism([[-0.004, 0], [0.004, 0], [0.018, 0.1], [0, 0.24], [-0.018, 0.1]], 0.003, 0.07 * math.cos(k) + 0.04 * i, 0.36, 0.08 * math.sin(k * 2) + 0.08, "#6f8f45 r0.7", turn=[14 * math.cos(k * 3), k * 80, 16 * math.sin(k * 2)]) for k in range(1, 5)]
    return parts


def bandstand(r=1.45):
    """Eight-sided, open to the west, with a ramp. Its front is -X here."""
    parts, h = [], 0.12
    side = 2 * r * math.tan(math.pi / 8)
    for i in range(4): # An eight-sided slab is four crossed boxes.
        parts.append(b(side, h - 0.002 * i, 2 * r, 0, 0, 0, "pier_boards", turn=[0, 45 * i, 0], solid=True))
    parts += [b(0.76, 0.03, 1.1, -r - 0.33, 0.045, 0, "pier_boards", turn=[0, 0, 8.6], solid=True)]
    R = r / math.cos(math.pi / 8)
    spot = lambda i, k=1.0: (R * k * math.cos(math.radians(22.5 + 45 * i)), R * k * math.sin(math.radians(22.5 + 45 * i)))
    for i in range(8):
        (x, z), (x2, z2) = spot(i, 0.95), spot(i + 1, 0.95)
        parts += [s(0.08, 2.7, 0.08, x, h, z, CREAM), sph(0.13, 0.13, 0.13, x, 2.8, z, GOLD, sides=8), b(0.13, 0.12, 0.13, x, h, z, CORAL)]
        parts.append(bar([x, 2.76, z], [x2, 2.76, z2], 0.1, CREAM, 0.06))
        if i != 3: # Openings: the west side
            long, yaw = math.dist((x, z), (x2, z2)), -math.degrees(math.atan2(z2 - z, x2 - x))
            mx, mz = (x + x2) / 2, (z + z2) / 2
            parts += [b(long, 0.05, 0.05, mx, h + 0.8, mz, TEAL, turn=[0, yaw, 0]), b(long, 0.04, 0.04, mx, h + 0.1, mz, TEAL, turn=[0, yaw, 0]), {**hit(long, 0.9, 0.06, mx, h, mz), "turn": [0, yaw, 0]}]
            for k in range(7):
                if (i, k) not in ((1, 3), (5, 5)):
                    t = (k + 0.5) / 7
                    parts.append(b(0.03, 0.68, 0.03, x + (x2 - x) * t, h + 0.13, z + (z2 - z) * t, CREAM))
        # Bunting that sags from post to post
        for k in range(5):
            t = (k + 0.5) / 5
            yaw = -math.degrees(math.atan2(z2 - z, x2 - x))
            parts.append(prism([[-0.09, 0.2], [0.09, 0.2], [0.0, 0]], 0.004, x + (x2 - x) * t, 2.52 - 0.5 * t * (1 - t), z + (z2 - z) * t, (CORAL, CREAM, TEAL)[(i + k) % 3], turn=[0, yaw, 0]))
        # Roof
        half, rise = math.pi / 8, 0.75
        rr = r * 1.12
        long = math.hypot(rr, rise)
        wide = rr * math.tan(half)
        a = math.radians(45 * i)
        parts.append(prism([[-wide, 0], [wide, 0], [0.01, long], [-0.01, long]], 0.03, math.sin(a) * rr / 2, 2.8 + rise / 2 - long / 2, math.cos(a) * rr / 2, "pier_canvas_red" if i % 2 else CREAM, turn=[-math.degrees(math.asin(rr / long)), 45 * i, 0]))
    parts += [cyl(0.3, 0.16, 0, 3.5, 0, CORAL), sph(0.24, 0.24, 0.24, 0, 3.66, 0, GOLD, sides=12)]
    return parts


def music_stand():
    return [cyl(0.02, 1.0, 0, 0, 0, IRON), *[bar([0, 0.18, 0], [0.2 * math.cos(a), 0.01, 0.2 * math.sin(a)], 0.014, IRON) for a in (0.5, 2.6, 4.7)],
            b(0.46, 0.32, 0.012, 0, 0.98, -0.03, IRON, turn=[-20, 0, 0]), b(0.46, 0.015, 0.05, 0, 0.985, 0.05, IRON)]


def cornet():
    """On its bell on a peg, valves toward +Z."""
    return [lathe([[0.062, 0], [0.045, 0.02], [0.022, 0.07], [0.012, 0.14], [0.009, 0.26]], 0, 0, 0, GOLD, sides=18),
            tube([[0, 0.26, 0], [0, 0.3, 0.01], [0, 0.32, 0.04], [0, 0.3, 0.07], [0, 0.24, 0.075], [0, 0.1, 0.075], [0, 0.07, 0.05], [0, 0.09, 0.03], [0, 0.3, 0.03], [0, 0.36, 0.035]], 0.0075, GOLD, sides=8),
            lathe([[0.006, 0], [0.007, 0.03], [0.013, 0.05]], 0, 0.355, 0.035, STEEL, sides=10),
            *[cyl(0.022, 0.1, x, 0.12, 0.052, GOLD) for x in (-0.024, 0, 0.024)], *[cyl(0.012, 0.03, x, 0.22, 0.052, STEEL) for x in (-0.024, 0, 0.024)]]


def banjo():
    """Leaning back against its stand, strings toward +Z."""
    parts = [cyl(0.28, 0.07, 0, 0.08, 0, WOOD, turn=[90, 0, 0]), cyl(0.265, 0.073, 0, 0.0785, 0, CREAM, turn=[90, 0, 0]),
             b(0.034, 0.5, 0.02, 0, 0.25, 0.02, WOOD), prism([[-0.02, 0], [0.02, 0], [0.035, 0.05], [0.03, 0.13], [0, 0.15], [-0.03, 0.13], [-0.035, 0.05]], 0.016, 0, 0.75, 0.02, WOOD), b(0.05, 0.012, 0.014, 0, 0.09, 0.042, DARK)]
    parts += [b(0.0016, 0.72, 0.0016, -0.012 + 0.008 * i, 0.1, 0.046, STEEL) for i in range(4)] + [b(0.032, 0.002, 0.002, 0, 0.3 + 0.05 * i, 0.031, GOLD) for i in range(9)]
    parts += [cyl(0.016, 0.02, 0.14 * math.cos(math.radians(a)), 0.105 + 0.14 * math.sin(math.radians(a)), 0.036, STEEL, turn=[90, 0, 0]) for a in range(0, 360, 30)]
    return parts


def bass_drum():
    parts = [cyl(0.72, 0.3, 0, 0.21, 0, CORAL, turn=[90, 0, 0]), hit(0.6, 0.7, 0.32, 0, 0, 0), cyl(0.68, 0.306, 0, 0.207, 0, CREAM, turn=[90, 0, 0])]
    parts += [tube(ring_path(0.36, 0, 28, "z"), 0.016, WOOD, 0, 0, z, sides=6) for z in (-0.15, 0.15)]
    parts += [bar([0.372 * math.cos(a), 0.36 + 0.372 * math.sin(a), -0.15], [0.372 * math.cos(a), 0.36 + 0.372 * math.sin(a), 0.15], 0.009, GOLD) for a in [math.radians(18 + 36 * i) for i in range(10)]]
    return parts + [bar([x, 0.1, 0.12], [x * 1.4, 0, 0.26], 0.016, IRON) for x in (-0.28, 0.28)]


def snare():
    return [cyl(0.36, 0.14, 0, 0.66, 0, TEAL), cyl(0.345, 0.006, 0, 0.798, 0, CREAM), *[tube(ring_path(0.18, y, 20), 0.009, STEEL, sides=5) for y in (0.665, 0.8)],
            *[bar([0, 0.4, 0], [0.24 * math.cos(a), 0.0, 0.24 * math.sin(a)], 0.014, IRON) for a in (0.5, 2.6, 4.7)], *[bar([0, 0.4, 0], [0.17 * math.cos(a), 0.66, 0.17 * math.sin(a)], 0.012, IRON) for a in (0.5, 2.6, 4.7)],
            bar([-0.1, 0.815, 0.12], [0.16, 0.815, -0.02], 0.011, WOOD), bar([0.05, 0.82, 0.14], [0.1, 0.82, -0.14], 0.011, WOOD), hit(0.36, 0.8, 0.36, 0, 0, 0)]


def bells(): # Eight steel bars on a stand
    parts = [hit(0.6, 0.86, 0.3, 0, 0, 0), b(0.62, 0.05, 0.05, 0, 0.82, -0.09, WOOD), b(0.62, 0.05, 0.05, 0, 0.82, 0.09, WOOD), b(0.03, 0.05, 0.3, -0.3, 0.82, 0, WOOD), b(0.03, 0.05, 0.3, 0.3, 0.82, 0, WOOD)]
    parts += [bar([x, 0.84, z], [x * 0.7, 0, -z * 1.6], 0.025, WOOD) for x in (-0.27, 0.27) for z in (-0.1, 0.1)]
    return parts


def litter(seed, n, across, along):
    """Wrappers, straws and napkins on the ground."""
    parts = []
    for i in range(n):
        x, z = across * math.sin(i * 2.4 + seed) * ((i * 7 + 3) % n / n), along * math.cos(i * 4.1 + seed) * ((i * 5 + 1) % n / n)
        kind = (i + seed) % 4
        if kind == 0:
            parts.append(prism([[-0.05, 0], [0.04, 0.01], [0.06, 0.07], [0.01, 0.09], [-0.045, 0.075]], 0.002, x, -0.04, z, CREAM, turn=[-86, i * 50, 0]))
        elif kind == 1:
            parts.append(bar([x, 0.006, z], [x + 0.13 * math.cos(i), 0.006, z + 0.13 * math.sin(i)], 0.006, CORAL))
        elif kind == 2:
            parts.append(lathe([[0.034, 0], [0.047, 0.11], [0.044, 0.11], [0.03, 0.01]], x, -0.015, z, CREAM, sides=10, turn=[84, i * 71, 0]))
        else:
            parts.append(prism([[-0.07, 0.01], [0.0, 0], [0.07, 0.02], [0.05, 0.05], [-0.06, 0.055]], 0.003, x, -0.02, z, TEAL if i % 3 else CORAL, turn=[-84, i * 33, 0]))
    return parts


# --- Level 35

CANDY = (12.4, 3.15, 0) # x, z, yaw of each counter's front
WAGON = (7.75, 10.0, -90)
DOGS = (13.0, 9.7, -90)
LEMON = (10.1, 13.15, 180)


def on_counter(where, x, z=0.0):
    """A place on a stand's counter, on the floor's plan."""
    a = math.radians(where[2])
    return where[0] + x * math.cos(a) + z * math.sin(a), where[1] - x * math.sin(a) + z * math.cos(a), where[2]


def stands():
    out = Set(A35)
    out.add(booth(3.0, 1.45) + name_board(2.3, CORAL) + [b(0.44, 0.3, 0.02, 1.06, 1.29, -1.42, WOOD), b(0.4, 0.26, 0.022, 1.06, 1.31, -1.418, DARK)] + deck(3.0) + hanging_scallop(3.0) + cotton_candy(), *CANDY)
    out.add(shelf(1.1, -0.85, 1.75, -1.3, [*tin(-0.4, 0, CORAL), *tin(-0.22, 0, TEAL), *tin(0.0, 0.01, BUTTER), *cups(0.3, 0), *tin(0.45, 0, CORAL, 0.1)]), *CANDY)
    out.add(shelf(1.0, 0.85, 1.75, -1.3, [*bottle(-0.36, 0, CORAL), *bottle(-0.24, 0, TEAL), *bottle(-0.12, 0, BUTTER), *tin(0.2, 0, TEAL, 0.2, 0.16)]), *CANDY)
    out.add(popcorn_wagon(), *WAGON)
    out.add(booth(3.1, 1.45, "red", WALL["butter"]) + name_board(1.7, CORAL) + deck(3.1) + hot_dogs(), *DOGS)
    out.add(shelf(1.4, 0.0, 1.75, -1.3, [*tin(-0.55, 0, BUTTER, 0.22, 0.15), *tin(-0.36, 0, CORAL, 0.22, 0.15), *cups(-0.1, 0), *cups(0.03, 0.01, 6), *bottle(0.3, 0, CORAL), *bottle(0.42, 0, BUTTER)]), *DOGS)
    out.add(booth(3.3, 1.45, "teal", WALL["teal"]) + name_board(2.6, TEAL) + deck(3.3) + hanging_scallop(3.3), *LEMON)
    out.add(lemonade(), *on_counter(LEMON, -0.75))
    out.add(soda_fountain(), *on_counter(LEMON, 0.85))
    out.add(shelf(1.3, -0.6, 1.75, -1.3, [*bottle(-0.5, 0, BUTTER, 0.26), *bottle(-0.38, 0, BUTTER, 0.26), *tin(-0.1, 0, TEAL), *tin(0.1, 0, CREAM), *cups(0.35, 0)]), *LEMON)
    # Somewhere to eat
    for x, z, around in ((10.3, 9.15, (20, 140, 255)), (12.9, 12.6, (60, 175, 300))):
        out.add(table(0.36), x, z)
        for i, a in enumerate(around):
            out.add(chair(i == 1), x + 0.62 * math.sin(math.radians(a)), z + 0.62 * math.cos(math.radians(a)), a + 180 + (9 if i % 2 else -7), seats=CHAIR_SEAT)
    out.add(crate(), 14.25, 11.75, 8)
    out.add(crate(0.42, 0.3, 0.34), 14.22, 11.72, -14, 0.32)
    out.add(litter(1, 9, 1.1, 1.4), 11.4, 10.7)
    out.add(litter(2, 7, 1.2, 0.5), 9.2, 12.3)
    out.add(litter(3, 5, 0.9, 0.4), 12.2, 3.8)
    return out


# --- Level 38

SWEETS = (12.9, 5.75, 0)
BAND = (13.15, 9.75)
TABLES = [ # x, z, chairs, umbrella
    (9.3, 7.0, (15, 130, 250), {"torn": (1,), "missing": (6,)}),
    (7.9, 9.9, (70, 200, 320), {"torn": (4,)}),
    (10.0, 11.6, (0, 95, 215), {"missing": (2, 3), "torn": (7,)}),
    (7.6, 12.9, (50, 170, 290), None),
]
BENCHES = [(10.1, 14.05), (12.4, 14.05)]
FRESH = (7.6, 12.9)
STRINGS = [ # From, to, and how far each sags
    ([6.0, 4.6, 4.4], [14.7, 4.5, 6.9]), ([6.0, 4.5, 7.4], [11.0, 4.4, 4.15]), ([6.0, 4.5, 7.4], [14.7, 4.6, 12.0]),
    ([6.0, 4.6, 10.6], [14.7, 4.5, 6.9]), ([6.0, 4.6, 10.6], [10.6, 4.5, 14.75]), ([14.7, 4.6, 12.0], [6.0, 4.5, 14.75]),
]


def garden():
    out = Set(A38)
    out.add(booth(3.4, 1.45, "teal", WALL["coral"], tall=2.95) + name_board(2.9, TEAL, 2.95) + deck(3.4) + hanging_scallop(3.4, 2.95), *SWEETS)
    out.add(candy_apples(), *on_counter(SWEETS, -0.85))
    out.add(taffy_puller(), *on_counter(SWEETS, 0.85))
    out.add(shelf(1.5, -0.7, 1.75, -1.3, [*tin(-0.6, 0, CORAL, 0.2, 0.15), *tin(-0.42, 0, BUTTER, 0.2, 0.15), *bottle(-0.2, 0, TEAL), *bottle(-0.08, 0, CORAL), *bottle(0.04, 0, BUTTER), *tin(0.4, 0, TEAL, 0.14)]), *SWEETS)
    for x, z, around, top in TABLES:
        out.add(table(), x, z)
        if top:
            out.add(umbrella(**top), x, z, x * 31 % 45)
        for i, a in enumerate(around):
            out.add(chair((i + int(x)) % 3 == 0), x + 0.7 * math.sin(math.radians(a)), z + 0.7 * math.cos(math.radians(a)), a + 180 + (11 if i % 2 else -8), seats=CHAIR_SEAT)
    for x, z in BENCHES:
        out.add(bench(), x, z, 0, seats=BENCH_SEATS)
    out.add(dead_palm(1, 1.55), 6.35, 5.0)
    out.add(dead_palm(2, 1.35, 2), 11.25, 14.5)
    out.add(dead_palm(3, 1.7, 0), 14.4, 7.1)
    out.add(dead_palm(4, 1.3, 1), 14.35, 14.4)
    out.add(dead_palm(5, 1.6, 1), 6.4, 14.4)
    x, z = BAND
    h = 0.12
    out.add(bandstand(), x, z)
    out.add(bass_drum(), x + 0.95, z + 0.05, -90, h)
    out.add(snare(), x + 0.55, z + 0.78, -120, h)
    out.add(bells(), x + 0.4, z - 0.72, -45, h)
    out.add(music_stand(), x - 0.2, z + 0.98, -160, h)
    out.add([cyl(0.03, 0.5, 0, 0, 0, IRON), cyl(0.22, 0.02, 0, 0, 0, IRON)], x - 0.55, z + 0.95, 0, h)
    out.add(cornet(), x - 0.55, z + 0.95, -160, h + 0.46)
    out.add([bar([0, 0, 0.16], [0, 0.6, -0.1], 0.02, IRON), bar([-0.14, 0, -0.2], [0, 0.6, -0.1], 0.02, IRON), bar([0.14, 0, -0.2], [0, 0.6, -0.1], 0.02, IRON), b(0.2, 0.02, 0.1, 0, 0.12, 0.06, IRON)], x - 0.45, z - 1.05, -20, h)
    out.add([{**p, "at": [p["at"][0], p["at"][1], p["at"][2]]} for p in banjo()], x - 0.45, z - 1.02, -20, h + 0.14)
    for a, c in STRINGS:
        path = [[a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t - 1.6 * t * (1 - t), a[2] + (c[2] - a[2]) * t] for t in [i / 10 for i in range(11)]]
        out.add([tube([[p[0] - a[0], p[1], p[2] - a[2]] for p in path], 0.006, DARK, sides=4)], a[0], a[2])
    for i, (lx, lz) in enumerate(((11.0, 4.15), (6.0, 4.4), (6.0, 7.4), (6.0, 10.6), (14.7, 6.9), (14.7, 12.0))): # Poles for the strings
        out.add([cyl(0.05, 4.62, 0, 0, 0, CREAM, solid=True), cyl(0.14, 0.05, 0, 0, 0, IRON), sph(0.09, 0.09, 0.09, 0, 4.6, 0, GOLD, sides=8)], lx, lz)
    out.add(litter(4, 11, 1.8, 1.6), 9.0, 9.0)
    out.add(litter(5, 8, 1.6, 0.6), 11.0, 13.2)
    out.add(litter(6, 6, 1.2, 0.35), 12.4, 6.6)
    return out


STANDS, GARDEN = stands(), garden()
PROPS = {
    "pier_food_stands": STANDS.prop(SCRIPT + "stands"),
    "pier_food_garden": GARDEN.prop(SCRIPT + "garden"),
    "pier_food_goods": prop([], script="sculpted_set"),
    "pier_food_cotton_candy": prop([], script=SCRIPT + "cotton_candy"),
    "pier_food_popcorn": prop([], script=SCRIPT + "popcorn"),
    "pier_food_lemonade": prop([], script=SCRIPT + "lemonade"),
    "pier_food_soda": prop([], script=SCRIPT + "soda"),
    "pier_food_hot_dogs": prop([], script=SCRIPT + "hot_dogs"),
    "pier_food_apples": prop([], script=SCRIPT + "apples"),
    "pier_food_taffy": prop([], script=SCRIPT + "taffy"),
    "pier_food_band": prop([], script=SCRIPT + "band"),
    "pier_food_fireflies": prop([], script=SCRIPT + "fireflies"),
    "pier_food_fresh": prop([], script=SCRIPT + "fresh"),
    # A steel drum for rubbish, with a hole in its lid
    "pier_food_barrel": prop([cyl(0.5, 0.8, 0, 0, 0, RUSTY["teal"]), hit(0.44, 0.95, 0.44, 0, 0, 0), *[tube(ring_path(0.252, y, 24), 0.012, RUSTY["teal"], sides=5) for y in (0.02, 0.27, 0.53, 0.8)],
                              lathe([[0.26, 0], [0.24, 0.1], [0.12, 0.2], [0.11, 0.2], [0.11, 0.16], [0, 0.16]], 0, 0.8, 0, RUSTY["iron"]), b(0.3, 0.13, 0.006, 0, 0.38, 0.25, CREAM)], script=SCRIPT + "barrel", merge=True),
}


def place():
    put = lambda id, kind, where, y=None, **k: P("food_" + id, "pier_food_" + kind, *where, y, **k)
    low = [
        put("stands", "stands", A35), put("goods", "goods", A35, file="pier_food_things", things=STANDS.things), put("cotton_candy", "cotton_candy", CANDY), put("popcorn", "popcorn", WAGON), put("hot_dogs", "hot_dogs", DOGS),
        put("lemonade", "lemonade", on_counter(LEMON, -0.75)), put("soda", "soda", on_counter(LEMON, 0.85)), put("barrel", "barrel", (11.35, 11.75, 150)),
    ]
    x, z = BAND
    high = [
        put("garden", "garden", A38, strings=[[a[0] - A38[0], a[1], a[2] - A38[1], c[0] - A38[0], c[1], c[2] - A38[1]] for a, c in STRINGS]),
        put("goods_38", "goods", A38, file="pier_food_things", things=GARDEN.things),
        put("apples", "apples", on_counter(SWEETS, -0.85)), put("taffy", "taffy", on_counter(SWEETS, 0.85)), put("band", "band", (*BAND, 0), 0.12),
        put("fireflies", "fireflies", (TABLES[1][0] + 0.2, TABLES[1][1] + 0.16, 0), 0.74), put("fresh", "fresh", (*FRESH, 0), 0.74), put("barrel_38", "barrel", (10.75, 5.1, 20)),
        P("food_saved_card", "document", FRESH[0] + 0.24, FRESH[1] - 0.1, 100, 0.742, text="pier_food/saved"),
        P("food_puller_note", "document", *on_counter(SWEETS, 0.85 + 0.72, -0.075)[:2], 0, 1.62, text="pier_food/puller", standing=True, fixed=True),
        P("food_daisy", "document", x - 0.2 - 0.02, z + 0.94, -160, 0.12 + 1.15, text="pier_food/daisy", standing=True),
    ]
    warm = lambda id, x, z, y, e, r: Lt("food_" + id, x, z, y, (0.15, 0.15), e, r, WARM, panel=False)
    return {
        "props": low + on(3, *high),
        "lights": [warm("candy_light", 12.4, 2.6, 2.4, 0.9, 3.2), warm("dogs_light", 13.7, 9.7, 2.4, 0.9, 3.2), warm("lemon_light", 10.1, 13.8, 2.4, 0.9, 3.2), warm("wagon_light", 7.6, 10.0, 2.6, 0.7, 3.0),
                   *on(3, warm("sweets_light", 12.9, 5.2, 2.4, 0.9, 3.2), warm("garden_north", 8.8, 7.0, 3.9, 0.8, 5.0), warm("garden_south", 9.2, 12.4, 3.9, 0.8, 5.0), warm("band_light", 13.15, 9.75, 2.7, 0.8, 3.4))],
    }


def view(name, level, x, z, yaw, pitch=-4, y=1.67, **k):
    return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


def used(name, level, node):
    return view(name, level, 0, 0, 0, 0, station=f"Generated/Props/{node}/Station", use=True)


VIEWS = [
    view("candy", 35, 11.6, 5.2, -14), view("court", 35, 8.6, 5.6, -142), view("wagon", 35, 5.9, 8.9, -115), view("dogs", 35, 11.3, 8.6, -118), view("lemon", 35, 10.9, 11.2, 155, -8),
    used("candy_station", 35, "FoodCottonCandy"), used("popcorn_station", 35, "FoodPopcorn"), used("lemon_station", 35, "FoodLemonade"), used("dogs_station", 35, "FoodHotDogs"), view("soda_close", 35, 9.25, 12.2, 180, -18),
    view("garden", 38, 7.6, 4.6, -145), view("garden_back", 38, 7.0, 14.2, -48, 2), view("garden_view", 38, 11.2, 11.0, 172, -4), view("sweets", 38, 12.6, 7.9, 0), view("bandstand", 38, 10.2, 9.0, -100, 0),
    view("taffy", 38, 13.75, 6.45, 0, -10), used("apples_station", 38, "FoodApples"), view("bells", 38, 13.0, 9.6, -45, -30), view("fresh", 38, 8.3, 12.4, 120, -35), view("jar", 38, 8.5, 9.5, 115, -30),
]
