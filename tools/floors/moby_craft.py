"""The Pequod's trades on level 54: Perth's forge and the carpenter's bench in `forge`, and the
galley, the candle works and the cooperage in `blubber_room`.

Everything that stands still in a part of the ship is one prop, so it shares its materials and
costs few draws. Things that move or can be used are props of their own, with a script. Where a
script adds parts to something still, both take the same measures from the same origin.
"""
import math

from moby_kit import *

COPPER, LEATHER, TIN = "#8f5232 r0.42 m0.75", "#3b2a1d r0.75", "#8b8d8a r0.5 m0.6"
HORN = "#f0a552 g0.8" # A lit lantern's thin horn panes.
GREY, STEEL = "#5a554c r0.9", "#6d7072 r0.45 m0.75"
SOOT = "#0d0c0b r0.95"
S = "moby/craft_"


class Set:
    """Parts and seats from many things, moved into one prop."""

    def __init__(self, x, z):
        self.origin, self.boxes, self.seats, self.models = (x, z), [], [], []

    def _to(self, at, x, z, yaw, y):
        c, n = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
        return [rn(x - self.origin[0] + at[0] * c + at[2] * n), rn(at[1] + y), rn(z - self.origin[1] - at[0] * n + at[2] * c)]

    def add(self, parts, x, z, yaw=0, y=0.0, seats=(), models=()):
        for p in parts:
            p = {**p, "at": self._to(p["at"], x, z, yaw, y)}
            if yaw:
                turn = p.get("turn", [0, 0, 0])
                p["turn"] = [turn[0], turn[1] + yaw, turn[2]]
            self.boxes.append(p)
        for q in seats:
            self.seats.append({**q, "at": self._to(q["at"], x, z, yaw, y), "yaw": q.get("yaw", 0) + yaw})
        for m in models:
            turn = m.get("turn", [0, 0, 0])
            self.models.append({**m, "at": self._to(m["at"], x, z, yaw, y), "turn": [turn[0], turn[1] + yaw, turn[2]]})

    def prop(self):
        return prop(self.boxes, models=self.models or None, merge=True, seats=self.seats)


def bar(a, c, w, mat, d=None, solid=False):
    """A square bar from one point to another."""
    v = [c[i] - a[i] for i in range(3)]
    long, flat = math.dist(a, c), math.hypot(v[0], v[2])
    pitch, yaw = math.degrees(math.atan2(flat, v[1])), math.degrees(math.atan2(v[0], v[2]))
    return b(w, long, d or w, (a[0] + c[0]) / 2, (a[1] + c[1]) / 2 - long / 2, (a[2] + c[2]) / 2, mat, turn=[pitch, yaw, 0], solid=solid)


def moved(parts, x=0, y=0, z=0):
    return [{**p, "at": [rn(p["at"][0] + x), rn(p["at"][1] + y), rn(p["at"][2] + z)]} for p in parts]


def ringed(r, y, n=20): return [[r * math.cos(2 * math.pi * i / n), y, r * math.sin(2 * math.pi * i / n)] for i in range(n + 1)]
def hoop(r, h, x, y, z, mat=IRON, sides=20): return lathe([[r - 0.004, 0], [r, 0], [r, h], [r - 0.004, h]], x, y, z, mat, sides=sides)


# --- Shared things

def lantern(drop=0.35):
    """A ship's lantern with horn panes, hung from y = 0 by a hook `drop` long."""
    y = -drop - 0.3
    parts = [cyl(0.007, drop, 0, -drop, 0, IRON), lathe([[0.012, 0], [0.03, 0.01], [0.075, 0.05], [0.085, 0.06], [0.085, 0.07]], 0, y + 0.23, 0, IRON, sides=12),
             lathe([[0, 0], [0.085, 0], [0.085, 0.03], [0.065, 0.045], [0, 0.045]], 0, y, 0, IRON, sides=12), lathe([[0.058, 0], [0.062, 0.09], [0.058, 0.19]], 0, y + 0.042, 0, HORN, sides=12)]
    parts += [cyl(0.008, 0.2, 0.068 * math.sin(a), y + 0.035, 0.068 * math.cos(a), IRON) for a in (0.8, 2.37, 3.94, 5.5)]
    return parts


def cask(r=0.3, h=0.86, wood=DECK, bung=True):
    bulge = [[r * (0.84 + 0.16 * math.sin(math.pi * i / 8)), h * i / 8] for i in range(9)]
    parts = [lathe([[0, 0.03], [r * 0.8, 0.03], [r * 0.82, 0]] + bulge[0:] + [[r * 0.8, h], [r * 0.8, h - 0.03], [0, h - 0.03]], 0, 0, 0, wood, sides=22, solid=False)]
    for k in (0.03, 0.2, 0.74, 0.92):
        rr = r * (0.84 + 0.16 * math.sin(math.pi * (k + 0.025))) + 0.004
        parts.append(hoop(rr, 0.045, 0, h * k, 0, sides=22))
    if bung:
        parts.append(cyl(0.04, 0.02, 0, h * 0.5 - 0.01, r + 0.0, PINE, turn=[90, 0, 0]))
    return parts


def stanchion(tall=3.62):
    return [s(0.2, tall, 0.2, 0, 0, 0, BEAM), b(0.3, 0.14, 0.3, 0, 0, 0, BEAM), b(0.34, 0.12, 0.34, 0, tall - 0.12, 0, BEAM),
            bar([0, tall - 0.75, 0], [0, tall - 0.02, 0.6], 0.13, BEAM), bar([0, tall - 0.75, 0], [0, tall - 0.02, -0.6], 0.13, BEAM), b(0.215, 0.03, 0.215, 0, 1.2, 0, IRON)]


def beams(xs, z0, z1):
    return [q for x in xs for q in (b(0.26, 0.24, z1 - z0, x, 3.64, (z0 + z1) / 2, BEAM),
                                    prism([[0, 0], [0.12, 0], [0.55, 0.62], [0.55, 0.75], [0, 0.75]], 0.14, x, 2.9, z0 + 0.06, BEAM, turn=[0, -90, 0]),
                                    prism([[0, 0], [0.12, 0], [0.55, 0.62], [0.55, 0.75], [0, 0.75]], 0.14, x, 2.9, z1 - 0.06, BEAM, turn=[0, 90, 0]))]


def stool(h=0.44):
    legs = [bar([0.15 * math.sin(a), 0, 0.15 * math.cos(a)], [0.09 * math.sin(a), h - 0.03, 0.09 * math.cos(a)], 0.03, OAK) for a in (0.5, 2.6, 4.7)]
    return [cyl(0.34, 0.04, 0, h - 0.04, 0, DECK), hit(0.3, h, 0.3, 0, 0, 0), *legs]


STOOL_SEAT = [{"at": [0, 0.44, 0], "size": [0.4, 0.6, 0.4]}]


def bucket(r=0.15, h=0.27, wood=DECK):
    return [lathe([[0, 0], [r * 0.85, 0], [r, h], [r - 0.015, h], [r * 0.82, 0.03], [0, 0.03]], 0, 0, 0, wood, sides=16), hoop(r * 0.9 + 0.004, 0.02, 0, h * 0.25, 0, sides=16), hoop(r * 0.97 + 0.004, 0.02, 0, h * 0.72, 0, sides=16),
            tube([[-r, h, 0], [-r * 0.8, h + 0.12, 0], [0, h + 0.19, 0], [r * 0.8, h + 0.12, 0], [r, h, 0]], 0.007, ROPE)]


def coil(r=0.2, turns=5, thick=0.014):
    pts = []
    for i in range(turns * 14 + 1):
        a = 2 * math.pi * i / 14
        q = r * (0.75 + 0.2 * ((i // 14) % 2)) + 0.01 * math.sin(a * 3)
        pts.append([q * math.cos(a), thick + 0.018 * i / 14, q * math.sin(a)])
    return [tube(pts, thick, ROPE, sides=5)]


def spill(n, w, d, mat, seed=1, size=0.05):
    """Shavings and chips on the floor."""
    out = []
    for i in range(n):
        h = lambda k: (math.sin(seed * 12.9 + i * 78.2 + k * 37.7) * 43758.5) % 1
        out.append(b(size * (0.5 + h(0)), 0.004, size * 0.35, (h(1) - 0.5) * w, 0.001 + 0.004 * h(2), (h(3) - 0.5) * d, mat, turn=[0, rn(h(4) * 180), rn(h(5) * 14)]))
    return out


# --- The smithy. craft_forge.gd stands on the same spot as hearth().

def hearth():
    parts = [s(1.5, 0.72, 0.9, 0, 0, 0, BRICK), b(1.62, 0.07, 1.0, 0, 0.72, 0.02, BRICK),
             s(1.5, 1.0, 0.16, 0, 0.79, -0.38, BRICK), b(0.12, 0.16, 0.76, -0.7, 0.79, 0.0, BRICK), b(0.12, 0.16, 0.76, 0.7, 0.79, 0.0, BRICK), b(1.5, 0.1, 0.1, 0, 0.79, 0.41, BRICK),
             b(1.26, 0.03, 0.72, 0, 0.785, 0, SOOT), b(0.44, 0.34, 0.03, -0.32, 0.2, 0.445, SOOT), b(0.5, 0.04, 0.02, -0.32, 0.55, 0.455, IRON), cyl(0.12, 0.2, 0.55, 0.82, -0.36, IRON, turn=[0, 0, 90])]
    # The hood narrows to the pipe
    tall, mid = 0.82, -0.04
    for wide, deep, yaw in ((1.6, 0.88, 0), (0.88, 1.6, 90), (1.6, 0.88, 180), (0.88, 1.6, -90)):
        lean = math.atan2(deep / 2 - 0.15, tall)
        a = math.radians(yaw)
        out, slant = (deep / 2 + 0.15) / 2 - 0.006, tall / math.cos(lean) # A shape turns about its middle.
        parts.append(prism([[-wide / 2, 0], [wide / 2, 0], [0.15, slant], [-0.15, slant]], 0.012, out * math.sin(a), 1.86 + tall / 2 - slant / 2, mid + out * math.cos(a), IRON, turn=[-math.degrees(lean), yaw, 0]))
    parts += [b(1.66, 0.07, 0.98, 0, 1.8, -0.02, IRON), cyl(0.3, 1.3, 0, 2.62, -0.06, IRON), hoop(0.165, 0.05, 0, 3.1, -0.06), bar([-0.74, 0.86, 0.4], [-0.74, 1.82, 0.4], 0.035, IRON), bar([0.74, 0.86, 0.4], [0.74, 1.82, 0.4], 0.035, IRON),
              cyl(0.018, 1.5, 0, 1.02, 0.455, IRON, turn=[0, 0, 90])] # A rail for tongs along the front
    for i, x in enumerate((-0.6, -0.48, -0.36, 0.42, 0.54)):
        parts += [bar([x, 1.8, 0.47], [x + 0.03, 1.3, 0.47], 0.012, IRON), bar([x + 0.03, 1.8, 0.48], [x, 1.3, 0.48], 0.012, IRON), bar([x, 1.3, 0.475], [x + 0.03, 1.19, 0.475], 0.016, IRON)]
    return parts


def bellows_frame():
    """The frame the bellows hang in. Its lungs and lever are in craft_forge.gd."""
    parts = [hit(0.62, 1.0, 1.1, 0, 0, -0.1)]
    for x in (-0.3, 0.3):
        parts += [b(0.07, 1.5, 0.07, x, 0, 0.35, BEAM), b(0.07, 1.0, 0.07, x, 0, -0.55, BEAM), b(0.07, 0.07, 0.95, x, 0.42, -0.1, BEAM), b(0.07, 0.07, 0.95, x, 0, -0.1, BEAM)]
    return parts + [b(0.67, 0.07, 0.07, 0, 1.45, 0.35, BEAM), b(0.67, 0.07, 0.07, 0, 0.95, -0.55, BEAM), bar([-0.3, 0.6, -0.4], [-0.52, 0.72, -0.4], 0.05, IRON)]


def anvil():
    log = [lathe([[0, 0], [0.27, 0], [0.25, 0.1], [0.235, 0.3], [0.245, 0.5], [0, 0.5]], 0, 0, 0, BEAM, sides=14), hit(0.5, 0.5, 0.5, 0, 0, 0), hoop(0.25, 0.04, 0, 0.42, 0, sides=14)]
    return log + [hit(0.7, 0.27, 0.16, 0, 0.5, 0), b(0.32, 0.05, 0.24, 0, 0.5, 0, IRON), b(0.22, 0.03, 0.18, 0, 0.55, 0, IRON), b(0.17, 0.08, 0.1, 0, 0.57, 0, IRON), prism([[-0.1, 0], [0.1, 0], [0.24, 0.06], [-0.2, 0.06]], 0.12, 0, 0.63, 0, IRON),
                  b(0.44, 0.07, 0.125, 0.02, 0.69, 0, IRON), b(0.4, 0.012, 0.118, 0.03, 0.756, 0, STEEL), lathe([[0, 0], [0.012, 0.01], [0.034, 0.12], [0.05, 0.24], [0, 0.24]], -0.3, 0.605, 0, IRON, sides=12, turn=[0, 0, -94])]


def slack_tub():
    return [lathe([[0, 0], [0.27, 0], [0.3, 0.56], [0.275, 0.56], [0.25, 0.04], [0, 0.04]], 0, 0, 0, DECK, sides=20), hit(0.5, 0.56, 0.5, 0, 0, 0), hoop(0.284, 0.035, 0, 0.12, 0), hoop(0.3, 0.035, 0, 0.42, 0), lathe([[0.27, 0], [0, 0.0001]], 0, 0.42, 0, "#1a2628 r0.06", sides=20)]


def nail_keg():
    parts = [*cask(0.2, 0.52, bung=False), hit(0.36, 0.52, 0.36, 0, 0, 0)]
    # The leathern bag, open, with some of what it held
    parts += [lathe([[0, 0], [0.085, 0], [0.1, 0.04], [0.09, 0.1], [0.05, 0.13], [0.066, 0.16], [0.05, 0.15], [0.03, 0.12]], -0.03, 0.5, 0, LEATHER, sides=14)]
    for i in range(16):
        a, r = i * 2.4, 0.03 + 0.007 * i
        parts.append(b(0.006, 0.03, 0.006, 0.06 + r * math.cos(a) * 0.7, 0.485, r * math.sin(a), STEEL, turn=[86, i * 47, 0]))
    return parts


def horseshoe(r=0.06):
    return tube([[r * math.sin(a * 0.42), r * -math.cos(a * 0.42) * 1.1, 0] for a in range(-6, 7)], 0.008, IRON, sides=5)


def tool_wall():
    """Swages, tongs and hammers on two rails. Faces +Z, against a wall."""
    parts = [b(1.7, 0.08, 0.05, 0, 1.75, 0.025, BEAM), b(1.7, 0.08, 0.05, 0, 1.2, 0.025, BEAM)]
    for i in range(6):
        x = -0.72 + i * 0.16
        l = 0.36 + 0.05 * (i % 3)
        parts += [bar([x - 0.012, 1.78, 0.07], [x + 0.02, 1.78 - l, 0.07], 0.011, IRON), bar([x + 0.022, 1.78, 0.08], [x - 0.012, 1.78 - l, 0.08], 0.011, IRON), b(0.034 + 0.01 * (i % 2), 0.07, 0.02, x + 0.004, 1.74 - l - 0.04, 0.075, IRON)]
    for i in range(4):
        x = 0.32 + i * 0.13
        parts += [cyl(0.026, 0.34, x, 1.42, 0.08, PINE), b(0.05, 0.05, 0.12 + 0.02 * (i % 2), x, 1.74, 0.08, IRON)]
    for i in range(7):
        parts += [b(0.035, 0.12, 0.035, -0.7 + i * 0.22, 1.13, 0.075, STEEL), cyl(0.014, 0.2, -0.7 + i * 0.22, 0.96, 0.075, PINE)]
    for i in range(3):
        parts += [{**horseshoe(0.055), "at": [rn(0.35 + i * 0.16), 1.31, 0.06]}]
    return parts


def stock():
    """Bar iron and a few old pike-heads on two trestles."""
    parts = []
    for x in (-0.55, 0.55):
        parts += [bar([x - 0.0, 0, -0.16], [x, 0.5, 0], 0.05, OAK), bar([x, 0, 0.16], [x, 0.5, 0], 0.05, OAK), b(0.07, 0.06, 0.4, x, 0.5, 0, OAK)]
    for i in range(7):
        parts.append(b(1.7 - 0.1 * (i % 3), 0.02 + 0.006 * (i % 2), 0.024, 0.04 * (i % 3), 0.56 + 0.024 * (i // 5), -0.13 + 0.045 * (i % 5), IRON, turn=[0, (i % 3) - 1, 0]))
    return parts + [hit(1.5, 0.6, 0.36, 0, 0, 0)]


# --- The rack. craft_rack.gd hangs the player's harpoon in the empty place at x = 0.

def pole_iron(x, lean=0.0, wood=PINE, kind=0):
    head = [[[0, 0], [0.012, 0.0], [0.05, -0.03], [0.012, 0.13], [0, 0.16], [-0.012, 0.13], [-0.05, -0.03], [-0.012, 0]], [[-0.008, 0], [0.008, 0], [0.012, 0.03], [0.045, 0.0], [0.0, 0.17], [-0.012, 0.05]], [[-0.01, 0], [0.01, 0], [0.03, 0.05], [0, 0.17], [-0.03, 0.05]]][kind]
    head = [[p[0], p[1] + 0.03] for p in head]
    return [cyl(0.036, 1.35, x, 0.16, 0.09, wood), lathe([[0.021, 0], [0.024, 0.02], [0.02, 0.1], [0.009, 0.16]], x, 1.48, 0.09, IRON, sides=10), cyl(0.016, 0.55, x, 1.62, 0.09, IRON), prism(head, 0.012, x, 2.14, 0.09, STEEL),
            *[hoop(0.022, 0.008, x, 0.55 + 0.03 * i, 0.09, ROPE, sides=8) for i in range(5)], tube([[0, 1.5, 0.02], [0.03, 1.2, 0.03], [0.02, 0.9, 0.025], [0, 0.7, 0.02]], 0.007, ROPE, x, 0, 0.09, sides=5)]


def rack():
    parts = [b(2.9, 0.1, 0.06, 0, 1.3, 0.03, BEAM), b(2.9, 0.1, 0.06, 0, 0.5, 0.03, BEAM), s(2.9, 0.14, 0.24, 0, 0, 0.12, BEAM), b(2.9, 0.02, 0.2, 0, 0.14, 0.12, BOARD)]
    for i, x in enumerate((-1.2, -0.85, -0.5, 0.5, 0.85, 1.2)):
        parts += pole_iron(x, wood=[PINE, OAK, PINE, OAK, PINE, PINE][i], kind=[0, 1, 0, 0, 2, 2][i])
    for x in (-1.2, -0.85, -0.5, 0, 0.5, 0.85, 1.2):
        for y in (0.55, 1.35):
            parts += [b(0.02, 0.03, 0.11, x - 0.034, y, 0.085, IRON), b(0.02, 0.03, 0.11, x + 0.034, y, 0.085, IRON)]
    return parts + [b(0.44, 0.1, 0.012, 0, 1.15, 0.065, PINE), hit(2.9, 2.0, 0.2, 0, 0, 0.1)]


# --- The carpenter's corner

def vice_bench():
    """A long rude ponderous table. Faces +Z. The vices are in craft_bench.gd."""
    parts = [s(3.0, 0.1, 0.72, 0, 0.76, 0, DECK), s(2.8, 0.2, 0.06, 0, 0.56, 0.3, BEAM), b(2.8, 0.06, 0.6, 0, 0.18, 0, BOARD), hit(2.8, 0.6, 0.5, 0, 0.1, 0)]
    for x in (-1.3, 0, 1.3):
        for z in (-0.27, 0.27):
            parts.append(b(0.13, 0.76, 0.13, x, 0, z, BEAM))
    # On the shelf underneath: planks, a glue pot, a box of tree-nails
    parts += [b(1.0, 0.05, 0.2, -0.65, 0.24 + 0.05 * i, -0.1 + 0.03 * i, (PINE, DECK, PINE)[i]) for i in range(3)] + moved(bucket(0.13, 0.2), 0.35, 0.24, 0) + [b(0.42, 0.14, 0.26, 0.85, 0.24, 0, OAK), b(0.38, 0.02, 0.22, 0.85, 0.363, 0, PINE)]
    # On top: chips of ivory, leather straps, pads and screws
    for i in range(5):
        parts.append(b(0.1 + 0.03 * (i % 3), 0.022, 0.06, 0.1 + 0.1 * (i % 2), 0.86 + 0.022 * i, 0.12 - 0.01 * i, BONE, turn=[0, i * 31, 0]))
    parts += [tube([[-0.1, 0.008, 0], [-0.03, 0.02, 0.05], [0.06, 0.008, 0.03], [0.1, 0.02, -0.03], [0.02, 0.012, -0.05]], 0.009, LEATHER, 0.42, 0.86, 0.16, sides=4), lathe([[0, 0], [0.05, 0], [0.055, 0.02], [0.04, 0.035], [0, 0.04]], 0.6, 0.86, 0.2, LEATHER, sides=12)]
    parts += [cyl(0.012, 0.05, 0.48 + 0.035 * i, 0.853, -0.02 + 0.02 * (i % 2), BRASS, turn=[90, i * 40, 0]) for i in range(5)]
    return parts


def bench_wall():
    """The shelf of the carpenter's jobs and his tools behind the bench, against a wall."""
    parts = [b(3.0, 0.035, 0.22, 0, 1.62, 0.11, DECK)] + [b(0.03, 0.16, 0.16, x, 1.46, 0.09, OAK) for x in (-1.35, 0, 1.35)] + [b(3.0, 0.06, 0.04, 0, 1.24, 0.02, BEAM)]
    for i in range(6): # Chisels, in a leather strap
        parts += [cyl(0.026, 0.11, -1.3 + 0.075 * i, 1.28, 0.055, PINE), b(0.012 + 0.004 * i, 0.15, 0.005, -1.3 + 0.075 * i, 1.13, 0.055, STEEL)]
    parts += [b(0.46, 0.03, 0.02, -1.11, 1.25, 0.06, LEATHER)]
    for i in range(3): # Augers
        parts += [cyl(0.024, 0.26, 0.34 + 0.17 * i, 1.11, 0.06, OAK, turn=[0, 0, 90]), cyl(0.012, 0.28 + 0.04 * i, 0.34 + 0.17 * i, 0.95 - 0.04 * i, 0.06, STEEL)]
    parts += [b(0.02, 0.3, 0.02, 0.9, 1.0, 0.05, OAK), b(0.3, 0.02, 0.02, 1.04, 1.0, 0.05, OAK), prism([[-0.12, 0], [0.12, 0], [0, 0.1]], 0.012, 1.22, 1.13, 0.05, BONE)]
    # Odd jobs: belaying pins, a new block, a wooden cup, a top
    for i in range(4):
        parts.append(lathe([[0, 0], [0.012, 0], [0.016, 0.16], [0.025, 0.18], [0.018, 0.24], [0.024, 0.3], [0.014, 0.33], [0, 0.335]], -1.36 + 0.07 * i, 1.655, 0.1, BONE if i == 2 else OAK, sides=10))
    parts += [sph(0.13, 0.18, 0.09, -0.98, 1.655, 0.1, OAK, sides=12), cyl(0.02, 0.1, -0.98, 1.72, 0.1, IRON, turn=[90, 0, 0]), lathe([[0, 0], [0.03, 0], [0.036, 0.07], [0.03, 0.07], [0, 0.02]], 1.33, 1.655, 0.09, OAK, sides=12)]
    return parts


def lathe_bed():
    """A pole lathe. Faces +Z. Its centers are at y 1.06, z 0.02. The work, the cord and the treadle are in craft_lathe.gd."""
    parts = [s(1.7, 0.1, 0.1, 0, 0.8, 0.1, BEAM), s(1.7, 0.1, 0.1, 0, 0.8, -0.1, BEAM), hit(1.6, 0.8, 0.3, 0, 0, 0)]
    for x in (-0.78, 0.78):
        parts += [bar([x, 0, 0.32], [x, 0.82, 0.1], 0.09, BEAM), bar([x, 0, -0.32], [x, 0.82, -0.1], 0.09, BEAM), b(0.07, 0.08, 0.5, x, 0.3, 0, BEAM)]
    for x, side in ((-0.44, 1), (0.44, -1)): # Puppets, with an iron point in each
        parts += [b(0.12, 0.62, 0.09, x, 0.62, 0, OAK), b(0.05, 0.08, 0.3, x, 0.7, 0, OAK), lathe([[0, 0], [0.012, 0.0], [0.012, 0.06], [0, 0.1]], x + side * 0.09, 1.01, 0.02, STEEL, sides=8, turn=[0, 0, -90 * side])]
    parts += [b(0.86, 0.035, 0.05, 0, 0.99, 0.13, OAK), b(0.05, 0.12, 0.12, -0.36, 0.88, 0.12, OAK), b(0.05, 0.12, 0.12, 0.36, 0.88, 0.12, OAK)]
    # The springing pole overhead
    return parts + [bar([-0.9, 3.3, -0.3], [0.0, 2.95, 0.0], 0.05, PINE), bar([-1.3, 3.6, -0.42], [-0.9, 3.3, -0.3], 0.06, PINE), b(0.1, 0.1, 0.5, -1.0, 3.4, -0.3, BEAM)]


def ivory():
    """Slabs and joists of whale ivory, stacked, and half a jaw leaning."""
    parts = [hit(0.6, 0.45, 0.5, 0, 0, 0)]
    for i in range(9):
        parts.append(b(0.62 - 0.05 * (i % 3), 0.055, 0.075, 0.02 * (i % 2), 0.055 * (i // 3), -0.12 + 0.11 * (i % 3), BONE, turn=[0, (i * 7) % 5 - 2, 0], r=0.01))
    parts += [lathe([[0, 0], [0.05, 0.0], [0.046, 0.1], [0.026, 0.2], [0, 0.25]], -0.12, 0.17, 0.05, BONE, sides=12, turn=[0, 40, 84]), lathe([[0, 0], [0.045, 0.0], [0.04, 0.1], [0.02, 0.19], [0, 0.22]], 0.12, 0.17, -0.04, BONE, sides=12, turn=[0, 120, 84])]
    return parts


# --- The galley

def caboose():
    """The cook's iron stove. Faces +Z. Doors, lids and kettle are in craft_galley.gd."""
    parts = [s(1.6, 0.74, 0.8, 0, 0.12, 0, IRON), b(1.7, 0.05, 0.9, 0, 0.86, 0, IRON), b(1.6, 0.12, 0.8, 0, 0, 0, BRICK), b(1.8, 0.03, 1.5, 0, 0, 0.3, TIN),
             b(0.34, 0.26, 0.02, -0.45, 0.34, 0.4, SOOT), b(0.44, 0.4, 0.015, 0.35, 0.28, 0.405, STEEL), b(0.28, 0.03, 0.03, 0.35, 0.6, 0.43, BRASS), hit(1.6, 1.9, 0.1, 0, 0, -0.42),
             b(1.6, 0.9, 0.03, 0, 0.9, -0.42, IRON), b(1.6, 0.03, 0.22, 0, 1.55, -0.33, IRON)]
    for x in (-0.82, 0.82):
        parts.append(b(0.03, 0.1, 0.08, x, 0.86, 0.44, IRON))
    parts += [b(1.66, 0.03, 0.02, 0, 0.95, 0.47, BRASS), cyl(0.24, 2.2, 0.5, 1.6, -0.3, IRON), hoop(0.128, 0.05, 0.5, 2.3, -0.3)]
    # Two coppers let into the top
    for x in (0.02, 0.5):
        parts.append(lathe([[0.17, 0], [0.19, 0.02], [0.19, 0.17], [0.2, 0.18], [0.2, 0.19], [0.178, 0.19], [0.176, 0.02], [0, 0.015]], x, 0.9, -0.02, COPPER, sides=24))
    # What the shelf holds
    parts += [lathe([[0, 0], [0.05, 0], [0.055, 0.12], [0.05, 0.13], [0, 0.13]], -0.65 + 0.14 * i, 1.58, -0.34, (TIN, COPPER, TIN, PINE)[i], sides=14) for i in range(4)]
    parts += [lathe([[0, 0], [0.06, 0], [0.085, 0.06], [0.08, 0.06], [0, 0.012]], 0.02, 1.58 + 0.02 * i, -0.33, PEWTER, sides=16) for i in range(5)]
    return parts


def dresser():
    parts = [s(2.0, 0.06, 0.6, 0, 0.82, 0, DECK), s(1.94, 0.82, 0.54, 0, 0, 0, BOARD), b(2.0, 0.07, 0.03, 0, 0.88, -0.29, DECK)]
    for i in range(3):
        parts += [b(0.6, 0.6, 0.02, -0.64 + 0.64 * i, 0.12, 0.275, OAK), cyl(0.03, 0.03, -0.42 + 0.64 * i, 0.44, 0.29, BRASS, turn=[90, 0, 0])]
    parts += moved([lathe([[0, 0], [0.12, 0], [0.18, 0.09], [0.17, 0.09], [0.11, 0.02], [0, 0.015]], 0, 0, 0, OAK, sides=18), *[sph(0.075, 0.07, 0.075, 0.07 * math.sin(i * 1.3), 0.02 + 0.035 * (i // 5), 0.07 * math.cos(i * 1.3), PINE, sides=10) for i in range(9)]], 0.7, 0.88, -0.05)
    parts += [b(0.4, 0.025, 0.26, -0.55, 0.88, 0.05, PINE), b(0.17, 0.05, 0.004, -0.5, 0.905, 0.06, STEEL, turn=[80, 20, 0]), cyl(0.02, 0.1, -0.38, 0.9, 0.12, OAK, turn=[90, 60, 0])]
    # The crock of slush, a jar of pickled fins and the salt box
    parts += [lathe([[0, 0], [0.08, 0], [0.1, 0.08], [0.09, 0.2], [0.075, 0.23], [0, 0.23]], -0.1, 0.88, -0.12, GREY, sides=16), lathe([[0, 0], [0.07, 0], [0.085, 0.06], [0.08, 0.16], [0.065, 0.18], [0, 0.18]], 0.14, 0.88, -0.1, "#7a5a3a r0.5", sides=16), b(0.16, 0.18, 0.12, -0.88, 0.88, -0.16, OAK), b(0.17, 0.015, 0.14, -0.88, 1.06, -0.15, OAK, turn=[-14, 0, 0])]
    return parts


def mess_table():
    """A plank table with fiddles round its edge, and a bench on each long side."""
    parts = [s(1.6, 0.05, 0.75, 0, 0.7, 0, DECK), b(1.6, 0.03, 0.02, 0, 0.75, 0.365, OAK), b(1.6, 0.03, 0.02, 0, 0.75, -0.365, OAK), b(0.02, 0.03, 0.73, 0.79, 0.75, 0, OAK), b(0.02, 0.03, 0.73, -0.79, 0.75, 0, OAK)]
    for x in (-0.6, 0.6):
        parts += [bar([x, 0, -0.3], [x, 0.7, 0.24], 0.07, BEAM), bar([x, 0, 0.3], [x, 0.7, -0.24], 0.07, BEAM)]
    parts += [b(1.25, 0.08, 0.05, 0, 0.32, 0, BEAM), hit(1.3, 0.7, 0.3, 0, 0, 0)]
    for z in (-0.68, 0.68):
        parts += [s(1.5, 0.045, 0.27, 0, 0.4, z, DECK), b(0.05, 0.4, 0.24, -0.6, 0, z, BEAM), b(0.05, 0.4, 0.24, 0.6, 0, z, BEAM), b(1.2, 0.05, 0.03, 0, 0.2, z, BEAM)]
    # Someone's supper
    parts += moved([lathe([[0, 0], [0.05, 0], [0.08, 0.05], [0.074, 0.05], [0, 0.014]], 0, 0, 0, OAK, sides=16), lathe([[0.071, 0], [0, 0.0001]], 0, 0.042, 0, "#7a5f38 r0.5", sides=16)], 0.4, 0.75, 0.16) + [cyl(0.075, 0.014, 0.52, 0.75, 0.05, PINE), cyl(0.075, 0.014, 0.53, 0.764, 0.055, PINE)]
    parts += [lathe([[0, 0], [0.036, 0], [0.034, 0.09], [0.03, 0.09], [0.03, 0.01], [0, 0.01]], 0.6, 0.75, 0.2, TIN, sides=14), b(0.012, 0.006, 0.14, 0.26, 0.752, 0.17, PEWTER, turn=[0, 12, 0])]
    return parts


MESS_SEATS = [{"at": [x, 0.445, z], "yaw": 0 if z < 0 else 180, "size": [0.7, 0.6, 0.35]} for x in (-0.37, 0.37) for z in (-0.68, 0.68)]


def pot_rail():
    """Pots and ladles that hang from a rail, y = 0 at the rail."""
    parts = [cyl(0.022, 1.5, 0, -0.75, 0, IRON, turn=[0, 0, 90])]
    for x in (-0.7, 0.7):
        parts.append(cyl(0.01, 1.35, x, 0, 0, IRON))
    for i, x in enumerate((-0.55, -0.25, 0.08, 0.38, 0.6)):
        r = (0.11, 0.09, 0.13, 0.05, 0.05)[i]
        if i < 3:
            parts += [lathe([[0, 0], [r * 0.9, 0], [r, 0.08], [r * 0.95, 0.08], [r * 0.86, 0.01], [0, 0.01]], x, -0.42 - r, 0.0, COPPER, sides=18, turn=[86, 0, 0]), b(0.018, 0.34 - r * 0.4, 0.006, x, -0.36 + r * 0.4, 0.0, IRON)]
        else:
            parts += [b(0.012, 0.36, 0.005, x, -0.37, 0, IRON), sph(0.09, 0.06, 0.09, x, -0.43, 0.02, TIN, sides=12)]
    return parts


# --- The port. craft_port.gd has the water, and stands on the same spot.

def port():
    """A trunk through the ship's side with an open port, 1.5 m wide. The side's inner face is at z = 0 and the sea behind it."""
    parts = [s(0.42, 3.62, 0.12, -0.96, 0, -0.06, HULL), s(0.42, 3.62, 0.12, 0.96, 0, -0.06, HULL), s(1.5, 0.42, 0.12, 0, 0, -0.06, HULL), s(1.5, 1.87, 0.12, 0, 1.75, -0.06, HULL),
             b(1.62, 0.07, 0.17, 0, 0.4, -0.055, BEAM), b(1.62, 0.12, 0.26, 0, 1.72, -0.06, BEAM), b(0.12, 1.28, 0.26, -0.78, 0.47, -0.06, BEAM), b(0.12, 1.28, 0.26, 0.78, 0.47, -0.06, BEAM),
             b(0.05, 3.62, 0.86, -1.14, 0, -0.5, HULL), b(0.05, 3.62, 0.86, 1.14, 0, -0.5, HULL),
             b(0.02, 1.9, 0.8, -0.78, 0, -0.52, TAR), b(0.02, 1.9, 0.8, 0.78, 0, -0.52, TAR), b(1.56, 0.02, 0.8, 0, 1.9, -0.52, TAR),
             # The port's lid, triced up inside, with its ring and tackle
             b(1.36, 1.0, 0.08, 0, 1.98, 0.13, BOARD, turn=[-12, 0, 0]), b(0.07, 0.9, 0.02, -0.45, 2.02, 0.18, IRON, turn=[-12, 0, 0]), b(0.07, 0.9, 0.02, 0.45, 2.02, 0.18, IRON, turn=[-12, 0, 0]),
             tube([[0, 2.2, 0.2], [0, 2.5, 0.3], [0, 3.1, 0.34], [0, 3.6, 0.3]], 0.012, ROPE, sides=6), sph(0.1, 0.14, 0.07, 0, 3.02, 0.34, OAK, sides=10)]
    for x in (-1.02, 1.02): # Bolts through the planks
        for y in (0.3, 0.9, 1.5, 2.1, 2.7, 3.3):
            parts.append(cyl(0.035, 0.015, x, y, 0.002, IRON, turn=[90, 0, 0]))
    return parts


# --- The candle works. craft_candles.gd stands on the same spot and knows these measures.

PRESS, KETTLE, VAT, MOLD, BOX = (2.2, 0.0), (0.85, 0.05), (-1.35, 0.1), (-2.3, 1.55), (-0.25, 0.0)


def works():
    x, z = PRESS # A screw press
    parts = [s(0.8, 0.1, 0.6, x, 0.42, z, BEAM), hit(0.8, 0.42, 0.6, x, 0, z), cyl(0.15, 1.75, x - 0.34, 0.1, z, BEAM), cyl(0.15, 1.75, x + 0.34, 0.1, z, BEAM), s(0.95, 0.22, 0.3, x, 1.7, z, BEAM), b(0.7, 0.42, 0.45, x, 0, z, BOARD),
             lathe([[0, 0], [0.24, 0], [0.255, 0.05], [0.235, 0.05], [0.225, 0.015], [0, 0.015]], x, 0.52, z, COPPER, sides=24), prism([[-0.03, 0], [0.03, 0], [0.05, 0.03], [-0.05, 0.03]], 0.16, x, 0.525, z + 0.29, COPPER)]
    x, z = KETTLE # Copper let into a small brick furnace
    parts += [s(0.8, 0.62, 0.62, x, 0, z, BRICK), b(0.86, 0.05, 0.68, x, 0.62, z, BRICK), b(0.24, 0.2, 0.02, x, 0.14, z + 0.31, SOOT), b(0.3, 0.03, 0.03, x, 0.35, z + 0.32, IRON),
              lathe([[0.2, 0], [0.26, 0.04], [0.28, 0.2], [0.3, 0.215], [0.3, 0.225], [0.268, 0.22], [0.25, 0.05], [0, 0.02]], x, 0.67, z, COPPER, sides=28), cyl(0.12, 3.6, x, 0.3, z - 0.37, IRON)]
    x, z = VAT # A tall tin vat between two posts with a cross-bar on pegs
    parts += [s(1.0, 0.05, 0.5, x, 0.32, z, DECK), hit(0.95, 0.32, 0.46, x, 0, z), b(0.84, 0.3, 0.2, x, 0.37, z, TIN), b(0.88, 0.02, 0.24, x, 0.66, z, TIN)]
    for q in (-0.5, 0.5):
        parts += [b(0.06, 1.75, 0.06, x + q, 0, z - 0.14, OAK), b(0.05, 0.05, 0.2, x + q, 1.62, z - 0.05, OAK), b(0.07, 0.32, 0.07, x + q * 0.88, 0, z - 0.15, OAK), b(0.07, 0.32, 0.07, x + q * 0.88, 0, z + 0.15, OAK)]
    parts += [b(1.06, 0.06, 0.06, x, 1.7, z - 0.14, OAK)]
    x, z = MOLD # A bench along the partition, with the tin mold's stand
    parts += [s(0.5, 0.05, 1.3, x, 0.78, z, DECK), hit(0.45, 0.75, 1.2, x, 0, z)] + [b(0.06, 0.78, 0.06, x + q, 0, z + w, OAK) for q in (-0.2, 0.2) for w in (-0.58, 0.58)] + [b(0.44, 0.04, 1.2, x, 0.25, z, BOARD)]
    parts += moved(bucket(0.14, 0.22), x, 0.29, z - 0.3) + moved(coil(0.14, 3, 0.006), x + 0.02, 0.29, z + 0.25) + moved([cyl(0.02, 0.24, 0, 0, 0, PINE), hoop(0.03, 0.12, 0, 0.05, 0, PAPER, sides=12)], x - 0.14, 0.83, z + 0.52)
    x, z = BOX # Where candles are trimmed and laid by
    parts += [s(0.9, 0.05, 0.5, x, 0.78, z, DECK)] + [b(0.06, 0.78, 0.06, x + q, 0, z + w, OAK) for q in (-0.4, 0.4) for w in (-0.2, 0.2)] + [hit(0.85, 0.75, 0.45, x, 0, z), b(0.84, 0.04, 0.44, x, 0.25, z, BOARD),
              b(0.42, 0.015, 0.26, x + 0.18, 0.83, z, PINE), b(0.42, 0.07, 0.012, x + 0.18, 0.83, z + 0.13, PINE), b(0.42, 0.07, 0.012, x + 0.18, 0.83, z - 0.13, PINE), b(0.012, 0.07, 0.26, x + 0.39, 0.83, z, PINE), b(0.012, 0.07, 0.26, x - 0.03, 0.83, z, PINE)]
    return parts + moved([*[b(0.36, 0.09, 0.2, 0.0, 0.29 + 0.1 * i, 0.0, BOARD) for i in range(2)]], x, 0, z)


def bath():
    """A large Constantine's bath of sperm. craft_squeeze.gd fills it."""
    r, h = 0.78, 0.56
    parts = [lathe([[0, 0], [r - 0.02, 0], [r + 0.02, h], [r - 0.03, h], [r - 0.06, 0.05], [0, 0.05]], 0, 0, 0, DECK, sides=36), hoop(r - 0.006, 0.045, 0, 0.1, 0, BRASS, 36), hoop(r + 0.014, 0.045, 0, 0.42, 0, BRASS, 36)]
    for a in range(0, 180, 45):
        parts.append({**hit(1.34, h, 0.62, 0, 0, 0), "turn": [0, a, 0]})
    return parts


def screen():
    """The partition between galley and candle works, along x with its length on z. The galley is on -X."""
    parts = [hit(0.1, 2.3, 2.9, 0, 0, 0)]
    for i in range(12):
        parts.append(b(0.035, 1.9 + 0.02 * (i % 3), 0.225, 0.005 * (i % 2), 0.02, -1.33 + 0.242 * i, BOARD))
    for z in (-1.45, 0, 1.45):
        parts.append(b(0.12, 3.62, 0.12, 0, 0, z, BEAM))
    parts += [b(0.08, 0.1, 2.9, 0, 1.95, 0, BEAM), b(0.08, 0.1, 2.9, 0, 0.9, 0, BEAM), b(0.08, 0.1, 2.9, 0, 2.75, 0, BEAM)]
    parts += [b(0.03, 0.7, 0.03, 0, 2.05, -1.25 + 0.16 * i, OAK) for i in range(16)]
    # Bundles of wicking and finished candles hung by their wicks on the works' side
    parts += [b(0.05, 0.03, 1.2, 0.09, 1.72, -0.72, OAK)]
    for i in range(14):
        parts += [cyl(0.022, 0.2 - 0.01 * (i % 3), 0.1, 1.46, -1.25 + 0.082 * i, BONE), cyl(0.003, 0.09, 0.1, 1.64, -1.25 + 0.082 * i, PAPER)]
    return parts


# --- The cooperage. craft_cooper.gd stands where the new cask does.

def staves(n=18, long=0.95):
    out = []
    for i in range(n):
        out.append(b(long, 0.02, 0.085, 0.03 * ((i * 7) % 5 - 2), 0.021 * (i // 5), -0.2 + 0.1 * (i % 5), (PINE, DECK)[i % 2], turn=[0, (i * 5) % 7 - 3, 0]))
    return out + [hit(0.9, 0.12, 0.5, 0, 0, 0)]


def cooper_wall():
    """Hoops, drivers and adzes on pegs. Against a wall, facing +Z."""
    parts = [b(2.6, 0.08, 0.05, 0, 1.95, 0.025, BEAM), b(2.6, 0.08, 0.05, 0, 1.25, 0.025, BEAM)]
    for i, x in enumerate((-1.05, -0.62, -0.2, 0.2)):
        parts.append(cyl(0.02, 0.16, x, 1.89, 0.08, OAK, turn=[90, 0, 0]))
        for k in range(3 + i % 2):
            r = 0.26 - 0.03 * (i % 3) - 0.008 * k
            parts.append(lathe([[r - 0.004, 0], [r, 0], [r, 0.035], [r - 0.004, 0.035]], x, 1.96 - r, 0.04 + 0.036 * k, IRON, sides=24, turn=[90, 0, 0]))
    for i, x in enumerate((0.55, 0.75, 0.95, 1.15)):
        parts += [cyl(0.028, 0.3, x, 1.68, 0.07, PINE), [b(0.16, 0.05, 0.03, x + 0.03, 1.94, 0.07, STEEL), b(0.12, 0.035, 0.035, x, 1.96, 0.07, IRON), b(0.05, 0.12, 0.03, x, 1.6, 0.07, STEEL), b(0.18, 0.09, 0.012, x + 0.04, 1.9, 0.07, STEEL)][i]]
    parts += [cyl(0.026, 0.26, 0.6 + 0.2 * i, 0.98, 0.07, PINE) for i in range(3)] + [b(0.03, 0.05, 0.08, 0.6 + 0.2 * i, 1.24, 0.07, STEEL) for i in range(3)]
    return parts


def jointer():
    """A cooper's long plane, that stands still while the stave is pushed over it."""
    return [bar([-0.7, 0.62, 0], [0.8, 0.3, 0], 0.14, OAK, 0.11), bar([-0.62, 0, 0.18], [-0.6, 0.58, 0.02], 0.05, OAK), bar([-0.62, 0, -0.18], [-0.6, 0.58, -0.02], 0.05, OAK), bar([0.78, 0, 0], [0.78, 0.3, 0], 0.1, OAK), b(0.05, 0.01, 0.07, -0.05, 0.545, 0, STEEL, turn=[0, 0, -12]), hit(1.5, 0.5, 0.2, 0, 0, 0)]


def spades():
    """The cutting spades, pikes and gaffs of this room, cleaned and put away."""
    parts = [b(2.2, 0.1, 0.06, 0, 1.5, 0.03, BEAM), b(2.2, 0.1, 0.06, 0, 0.45, 0.03, BEAM), b(2.2, 0.08, 0.18, 0, 0, 0.09, BEAM), hit(2.2, 2.2, 0.16, 0, 0, 0.08)]
    for i in range(7):
        x = -0.96 + 0.32 * i
        parts.append(cyl(0.034, 2.0, x, 0.08, 0.1, PINE if i % 2 else OAK))
        if i % 3 == 0:
            parts += [prism([[-0.02, 0], [0.02, 0], [0.028, 0.1], [0.085, 0.16], [0.085, 0.36], [-0.085, 0.36], [-0.085, 0.16], [-0.028, 0.1]], 0.012, x, 2.05, 0.1, STEEL)]
        elif i % 3 == 1:
            parts += [lathe([[0.018, 0], [0.012, 0.1], [0, 0.32]], x, 2.05, 0.1, STEEL, sides=8)]
        else:
            parts += [tube([[0, 0, 0], [0, 0.2, 0], [0.03, 0.27, 0], [0.09, 0.26, 0], [0.12, 0.19, 0], [0.11, 0.13, 0]], 0.009, STEEL, x, 2.05, 0.1, sides=6)]
    return parts


def mincer():
    """The mincer's wooden horse with its tub, scrubbed, and his long black apron on a hook. No more is said of it."""
    parts = [b(0.24, 0.12, 0.9, 0, 0.74, 0, BEAM), *[bar([x * 1.6, 0, z], [x * 0.6, 0.76, z * 0.8], 0.07, BEAM) for x in (-0.13, 0.13) for z in (-0.36, 0.36)], hit(0.4, 0.85, 0.9, 0, 0, 0)]
    parts += [bar([-0.2, 0.9, -0.1], [0.24, 0.885, -0.1], 0.05, STEEL, 0.006), cyl(0.03, 0.14, -0.27, 0.835, -0.1, OAK, turn=[0, 0, 90]), cyl(0.03, 0.14, 0.31, 0.82, -0.1, OAK, turn=[0, 0, 90])]
    return parts


def apron():
    """Hangs from a hook at y = 0, against a wall, facing +Z."""
    folds = [[-0.03, 0], [0.03, 0], [0.16, -0.16], [0.21, -0.5], [0.24, -1.16], [0.12, -1.2], [0.02, -1.15], [-0.1, -1.21], [-0.23, -1.15], [-0.2, -0.5], [-0.15, -0.16]]
    parts = [prism([[p[0], p[1] + 1.22] for p in folds], 0.035, 0, -1.22, 0.06, TAR), *[b(0.02, 0.95, 0.05, x, -1.15, 0.07, TAR, turn=[0, 0, a], r=0.009) for x, a in ((-0.13, 4), (-0.03, -1), (0.08, -3), (0.15, -5))]]
    return parts + [cyl(0.016, 0.12, 0, -0.07, 0.05, IRON, turn=[90, 0, 0])]


def lamp_table():
    """The copper cooler that lamps are filled from, on its bench. craft_lamps.gd has the lamps."""
    parts = [s(1.7, 0.05, 0.6, 0, 0.75, 0, DECK), hit(1.6, 0.72, 0.5, 0, 0, 0), b(1.6, 0.04, 0.5, 0, 0.2, 0, BOARD)] + [b(0.09, 0.75, 0.09, x, 0, z, BEAM) for x in (-0.74, 0.74) for z in (-0.22, 0.22)]
    parts += [lathe([[0, 0], [0.2, 0], [0.21, 0.02], [0.21, 0.4], [0.225, 0.41], [0.2, 0.43], [0.06, 0.5], [0.03, 0.53], [0, 0.53]], -0.55, 0.88, -0.03, COPPER, sides=28), b(0.4, 0.08, 0.36, -0.55, 0.8, -0.03, OAK), hoop(0.215, 0.03, -0.55, 1.0, -0.03, BRASS, 28), hoop(0.215, 0.03, -0.55, 1.2, -0.03, BRASS, 28), cyl(0.026, 0.12, -0.55, 0.9, 0.22, BRASS, turn=[90, 0, 0]), hit(0.4, 0.55, 0.36, -0.55, 0.8, -0.03)]
    return parts + moved(bucket(0.13, 0.22), 0.35, 0.24, 0) + [lathe([[0, 0], [0.09, 0], [0.1, 0.05], [0.094, 0.05], [0, 0.01]], -0.55, 0.8, 0.26, TIN, sides=16)]


def tackle(drop=1.0):
    """A cutting-in block and its great hook, hung from a beam at y = 0."""
    return [tube([[-0.05, -drop, 0], [-0.05, 0, 0]], 0.022, ROPE, sides=6), tube([[0.05, -drop, 0], [0.05, 0, 0]], 0.022, ROPE, sides=6), b(0.2, 0.34, 0.16, 0, -drop - 0.3, 0, OAK, r=0.05), cyl(0.05, 0.2, 0, -drop - 0.24, 0, IRON, turn=[90, 0, 0]),
            tube([[0, -0.3, 0], [0, -0.42, 0], [0.06, -0.5, 0], [0.13, -0.6, 0], [0.09, -0.72, 0], [-0.03, -0.74, 0], [-0.12, -0.64, 0]], 0.024, IRON, 0, -drop, 0, sides=8)]


def trough_edges(x0, z0, x1, z1):
    """A baulk along the foot of the walls."""
    return [b(x1 - x0, 0.16, 0.08, (x0 + x1) / 2, 0, z, BEAM) for z in (z0, z1)]


FORGE, WORKS, BATH, COOPER, PORT, STOVE, BENCH, LATHE, RACK = (18.3, -4.42), (17.0, -14.5), (16.75, -11.85), (18.0, -7.5), (13.05, -14.0), (8.62, -13.1), (14.15, 0.78), (18.0, 0.72), (13.45, -4.92)
smithy, shop, galley, candles, yard = Set(17, -2.5), Set(15.5, 0.5), Set(11, -13), Set(17, -13), Set(16, -7)

smithy.add(hearth(), *FORGE)
smithy.add(bellows_frame(), 19.5, -4.2)
smithy.add(anvil(), 18.1, -2.75)
smithy.add(slack_tub(), 19.05, -2.7)
smithy.add(nail_keg(), 17.15, -3.0, 20)
smithy.add(tool_wall(), 19.92, -2.6, -90)
smithy.add(stock(), 19.35, -1.05, 90)
smithy.add(rack(), *RACK)
smithy.add(stanchion(), 14.6, -2.1)
smithy.add(beams((12.4, 14.6, 17.2), -4.95, 1.25), 0, 0)
smithy.add(lantern(0.5), 14.6, -1.55, y=3.6)
smithy.add(moved(bucket(), 0, 0, 0), 17.45, -3.95)
smithy.add(coil(0.24, 6), 14.95, -2.55)
smithy.add(spill(14, 1.6, 1.0, SOOT, 3, 0.03), 18.1, -2.4)
smithy.add([b(0.7, 0.4, 0.42, 0, 0, 0, RED), b(0.74, 0.06, 0.46, 0, 0.4, 0, RED), hit(0.7, 0.45, 0.42, 0, 0, 0), b(0.76, 0.03, 0.03, 0, 0.36, 0.215, IRON), b(0.09, 0.1, 0.02, 0, 0.32, 0.225, BRASS)], 14.1, -2.1, 90, seats=[{"at": [0, 0.46, 0], "size": [0.6, 0.6, 0.4]}])

shop.add(vice_bench(), *BENCH, 180)
shop.add(bench_wall(), BENCH[0], 1.22, 180)
shop.add(lathe_bed(), *LATHE, 180)
shop.add(ivory(), 19.45, 0.75, 90)
shop.add(stool(), 16.4, 0.35, seats=[{**STOOL_SEAT[0], "yaw": 180}])
shop.add(lantern(0.75), 14.6, 0.25, y=3.6)
shop.add(lantern(0.8), 17.2, 0.0, y=3.6)
shop.add(spill(46, 2.6, 0.9, PINE, 1), 14.2, 0.05)
shop.add(spill(36, 1.6, 0.8, BONE, 2, 0.03), 18.0, 0.15)
shop.add([b(1.5, 0.03, 0.17, 0, 1.55, 0.09, DECK), b(0.03, 0.12, 0.13, -0.6, 1.43, 0.07, OAK), b(0.03, 0.12, 0.13, 0.6, 1.43, 0.07, OAK)], LATHE[0], 1.22, 180)
shop.add([bar([-0.2, 0, 0.28], [-0.14, 1.5, 0.05], 0.03, PINE), b(0.24, 0.13, 0.05, -0.2, 0, 0.3, ROPE, turn=[-10, 0, 0])], 16.75, 1.2, 180)

galley.add(caboose(), *STOVE, 90)
galley.add(dresser(), 10.75, -14.55)
galley.add(mess_table(), 11.35, -12.35, seats=MESS_SEATS)
galley.add(pot_rail(), 10.0, -13.55, y=2.95)
galley.add(port(), *PORT)
galley.add(lantern(1.0), 11.35, -12.35, y=3.62)
galley.add([*cask(0.27, 0.7), hit(0.5, 0.7, 0.5, 0, 0, 0)], 8.55, -11.75)
galley.add([s(0.62, 0.52, 0.42, 0, 0, 0, BOARD), b(0.56, 0.05, 0.36, 0, 0.5, 0, SOOT), *[sph(0.09, 0.07, 0.08, 0.17 * math.sin(i * 2.4), 0.5 + 0.03 * (i % 3), 0.1 * math.cos(i * 2.4), SOOT, sides=6) for i in range(16)]], 8.55, -14.4, 90) # Coal
galley.add(bucket(0.16, 0.28), 12.35, -13.75)

candles.add(works(), *WORKS)
candles.add(bath(), *BATH)
candles.add(screen(), 14.35, -13.4)
candles.add(stool(), BATH[0] - 1.12, BATH[1] - 0.15, 90, seats=STOOL_SEAT)
candles.add(stool(), BATH[0] + 0.75, BATH[1] + 0.95, 218, seats=STOOL_SEAT)
candles.add(lantern(0.95), 16.75, -10.6, y=3.62)
candles.add(lantern(0.7), 18.6, -13.4, y=3.62)
for i, (x, z) in enumerate(((19.45, -12.9), (19.45, -12.2), (19.5, -11.5))):
    candles.add([*cask(0.31, 0.8), hit(0.56, 0.8, 0.56, 0, 0, 0)], x, z, 270 + i * 20)
candles.add([b(0.5, 0.26, 0.36, 0, 0, 0, BOARD), b(0.52, 0.02, 0.38, 0.03, 0.26, 0.02, DECK, turn=[0, 5, 0])], 19.45, -12.55, 90, y=0.8)
candles.add(tackle(0.6), 14.35, -10.4, y=3.62)

yard.add(cooper_wall(), 18.35, -5.1, 180)
yard.add(staves(), 19.25, -5.5, 0)
yard.add(staves(12), 17.95, -5.42, 0)
yard.add(jointer(), 17.3, -9.2, 10)
yard.add([lathe([[0, 0], [0.34, 0], [0.33, 0.12], [0, 0.12]], 0, 0, 0, BEAM, sides=20), hit(0.5, 0.12, 0.5, 0, 0, 0)], *COOPER) # The raising block
yard.add(spades(), 13.0, -5.08, 180)
yard.add(mincer(), 11.75, -5.75, 90)
yard.add(apron(), 14.55, -5.09, 180, y=1.85)
yard.add(lamp_table(), 12.4, -8.1)
yard.add(stanchion(), 11.2, -10.0)
yard.add(stanchion(), 14.35, -8.0)
yard.add(stanchion(), 17.2, -10.0)
yard.add(beams((8.75, 11.2, 14.35, 17.2, 19.7), -14.9, -5.1), 0, 0)
yard.add(lantern(0.8), 11.2, -7.7, y=3.62)
yard.add(lantern(0.7), 17.2, -7.2, y=3.62)
yard.add(tackle(0.9), 14.35, -6.4, y=3.62)
yard.add(coil(0.3, 7, 0.018), 14.7, -8.55)
yard.add(coil(0.22, 5), 11.0, -9.5)
yard.add(bucket(), 14.0, -7.55)
yard.add(spill(50, 2.2, 1.6, PINE, 5), 18.0, -7.0)
yard.add([b(0.5, 0.82, 1.2, 0, 0, 0, BOARD), hit(0.5, 0.82, 1.2, 0, 0, 0), b(0.56, 0.04, 1.3, 0, 0.82, 0, DECK), b(0.02, 0.6, 0.5, -0.26, 0.1, -0.29, OAK), b(0.02, 0.6, 0.5, -0.26, 0.1, 0.29, OAK), cyl(0.03, 0.03, -0.28, 0.42, 0.08, BRASS, turn=[0, 0, 90]), cyl(0.03, 0.03, -0.28, 0.42, -0.08, BRASS, turn=[0, 0, 90])], 19.68, -9.65)

PROPS = {
    "moby_craft_smithy": smithy.prop(), "moby_craft_shop": shop.prop(), "moby_craft_galley": galley.prop(), "moby_craft_works": candles.prop(), "moby_craft_yard": yard.prop(),
    **{f"moby_craft_{name}": prop([], script=S + name) for name in ("forge", "rack", "bench", "lathe", "stove", "port", "candles", "squeeze", "cooper", "samples", "lamps", "holder")},
}

HOLDERS = [ # id, x, z, y, yaw, kind
    ("screen", 14.42, -12.4, 1.55, 90, "sconce"), ("post", 17.31, -10.0, 1.6, 90, "sconce"), ("cask", 19.45, -11.5, 0.78, 0, "dish"), ("trimming", 16.45, -14.5, 0.83, 0, "dish"),
    ("mess", 11.0, -12.4, 0.75, 0, "dish"), ("dresser", 10.75, -14.7, 0.88, 0, "stick"), ("window", 19.65, -9.15, 0.86, 0, "stick"), ("lamps", 13.05, -8.2, 0.8, 0, "dish"),
    ("bench", 15.3, 0.95, 0.86, 180, "dish"), ("anvil_post", 14.6, -1.99, 1.55, 0, "sconce"),
]
LIT = ("mess", "post", "bench") # Candles that are burning when the player first comes.
PAPERS = [ # id, text, x, z, y, yaw, standing
    ("order", "ahab_order", 16.97, -4.897, 1.5, 0, True), ("perth", "perth_note", 19.86, -1.32, 1.02, -90, True), ("leg", "leg_drawing", 16.45, 1.21, 1.55, 180, True), ("jobs", "carpenter_jobs", 13.1, 0.95, 0.865, 175, False),
    ("steps", "candle_steps", 14.44, -11.98, 1.45, 90, True), ("fare", "bill_of_fare", 9.55, -14.86, 1.5, 0, True), ("sermon", "fleece_sermon", 11.85, -14.22, 1.5, 0, True), ("rule", "cooper_rule", 17.2, -9.88, 1.5, 0, True),
    ("lamp_card", "lamp_card", 12.72, -7.86, 0.805, 8, False),
]


def place():
    y = lambda k, at, yaw=0: P("craft_" + k, "moby_craft_" + k, *at, yaw)
    props = [y("smithy", smithy.origin), y("shop", shop.origin), y("galley", galley.origin), y("works", candles.origin), y("yard", yard.origin),
             y("forge", FORGE), y("rack", RACK), y("bench", BENCH, 180), y("lathe", LATHE, 180), y("stove", STOVE, 90), y("port", PORT), y("candles", WORKS), y("squeeze", BATH), y("cooper", COOPER, -90),
             P("craft_samples", "moby_craft_samples", 19.68, -9.65, -90, 0.86), P("craft_lamps", "moby_craft_lamps", 12.4, -8.1)]
    props += [P("craft_holder_" + i, "moby_craft_holder", x, z, yaw, h, style=k, **({"filled": True, "lit": True} if i in LIT else {})) for i, x, z, h, yaw, k in HOLDERS]
    props += [P("craft_paper_" + i, "document", x, z, yaw, h, text="moby_craft/" + t, standing=up) for i, t, x, z, h, yaw, up in PAPERS]
    glow = lambda i, x, z, h, e=0.6, r=5.0, c=OIL: Lt("craft_" + i, x, z, h, (0.2, 0.2), e, r, c, panel=False)
    lights = [glow("post", 14.6, -1.4, 2.75, 0.7), glow("bench", 14.6, 0.05, 2.45, 0.7, 4.0), glow("lathe", 17.2, -0.15, 2.4, 0.6, 4.0), glow("fire", 18.0, -2.9, 1.7, 0.55, 5.5, "#ff9a58"),
              glow("mess", 11.35, -12.35, 2.2, 0.8), glow("stove", 9.7, -13.1, 0.9, 0.4, 3.0, "#ff8a42"), glow("bath", 16.75, -10.6, 2.25, 0.8), glow("press", 18.6, -13.4, 2.5, 0.6),
              glow("lamps", 11.2, -7.7, 2.4, 0.8), glow("yard", 17.2, -7.2, 2.5, 0.8), glow("way", 14.35, -9.4, 2.4, 0.4)]
    return {"props": on(BELOW, *props), "lights": on(BELOW, *lights)}


def view(name, x, z, yaw, pitch=-6, y=1.67, **k): return {"name": name, "level": 54, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


VIEWS = [
    view("smithy", 14.9, -0.6, -52), view("fire", 17.2, -1.5, -32, -16), view("shop", 16.6, -2.4, 150, -8), view("rack", 13.4, -2.6, 0, -4),
    view("bench", 14.2, -0.5, 180, -20), view("lathe", 18.0, -0.6, 180, -14), view("arrive", 9.6, -5.6, -35, -4), view("galley", 13.4, -11.0, 50, -10), view("stove", 10.4, -12.9, 90, -16),
    view("port", 12.9, -12.6, 0, -14), view("works", 15.2, -10.0, -30, -10), view("press", 17.6, -12.7, -25, -14), view("bath", 16.7, -10.2, 0, -35), view("yard", 15.6, -9.3, 235, -8), view("cooper", 16.6, -7.4, 270, -18),
    view("samples", 18.6, -9.6, 270, -16), view("lamps", 12.4, -6.9, 0, -22), view("spades", 13.4, -7.4, 180, -4), view("back", 19.0, -5.6, 45, -6),
]
