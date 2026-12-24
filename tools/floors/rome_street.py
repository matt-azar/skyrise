"""The street, level 31: scenes 1.1 and 3.3. A cobbler, a cookshop, a baker, a barber and a poet.

The street winds north from a dead end past the cookshop, opens at the fountain, squeezes under an
arch by Cinna's door and ends in a court hung with washing. Shops are real rooms behind their walls,
and `Front` dresses the outside of a wall. Scripts are in game/props/rome/street_*.gd.
"""
import random

from rome_kit import *

S = "rome/street_"
TILES = ["#a4552f r0.85", "#96492a r0.88", "#b0623a r0.85", "#8a4428 r0.9"]
BEAM, GREEN, BLUE = "#4a3222 r0.8", "#4f6250 r0.8", "#4c6476 r0.8"
BRICK, GROUT = "#8e4a33 r0.9", "#b8a88c r0.95"
WARM = "#ffb35c g1.3" # Lamplight behind a window.
DARK = "#17110e r1"
LINEN = "#d9cba8 r0.95"
dice = random.Random(31)

PROPS, FRONTS = {}, []
YAWS = {"n": 180, "s": 0, "e": 90, "w": -90}


# --- Outsides

def tile_roof(w, deep, drop, x, y, z, seed=0):
    """A pent roof of clay tiles: high at the wall (z), low at its edge. `y` is its height at the wall."""
    slope = math.degrees(math.atan2(drop, deep))
    long = math.hypot(drop, deep)
    parts = [b(w, 0.03, long, x, y - drop / 2 - 0.05, z + deep / 2, TILES[1], turn=[slope, 0, 0])]
    n = max(round(w / 0.21), 2)
    rows = max(round(long / 0.36), 1)
    for i in range(n):
        cx = x - w / 2 + w * (i + 0.5) / n
        for r in range(rows): # Each cover tile lies on the one below.
            a, c = r / rows, min((r + 1) / rows + 0.02, 1.02)
            up = lambda t: y - drop * t + 0.0
            parts.append(tube([[0, up(a) - 0.012, z + deep * a], [0, up(c) + 0.012, z + deep * c]], 0.056, TILES[(i * 7 + r * 3 + seed) % 4], x=cx, sides=7))
    return parts


def planks(w, h, x, y, z, mat, n=5, deep=0.03):
    return [b(w / n - 0.006, h, deep, x - w / 2 + w * (i + 0.5) / n, y, z, mat) for i in range(n)]


def brick_patch(x, y, w, h, z, seed):
    """Plaster fallen off, with the bricks showing."""
    r = random.Random(seed)
    n = 13
    pts = [[(w / 2) * math.cos(2 * math.pi * i / n) * r.uniform(0.72, 1.05), h / 2 + (h / 2) * math.sin(2 * math.pi * i / n) * r.uniform(0.72, 1.0)] for i in range(n)]
    parts = [prism(pts, 0.012, x, y, z, GROUT)]
    rows = int(h / 0.075)
    for k in range(rows):
        cy = (k + 0.5) * 0.075
        t = min(abs(cy - h / 2) / (h / 2), 1)
        half = w / 2 * math.sqrt(max(1 - t * t, 0)) * 0.86
        cx = -half + r.uniform(0, 0.05)
        while cx < half - 0.06:
            long = min(r.uniform(0.15, 0.23), half - cx)
            if long > 0.05:
                parts.append(b(long - 0.012, 0.06, 0.014, x + cx + long / 2, y + cy - 0.03, z + 0.006, r.choice([BRICK, "#7d3f2c r0.9", "#9c5a3e r0.9"])))
            cx += long
    return parts


def ivy(x, y0, y1, w, z, seed, thick=1.0):
    r = random.Random(seed)
    parts = []
    for k in range(3):
        cx, pts = x + r.uniform(-w / 3, w / 3), []
        for i in range(7):
            pts.append([cx + r.uniform(-0.07, 0.07), y0 + (y1 - y0) * i / 6, 0.01])
        parts.append(tube(pts, 0.008, "#4a3a28 r0.9", z=z, sides=5))
    for i in range(int(95 * thick)):
        t = r.random() ** 0.8
        size = r.uniform(0.05, 0.1)
        parts.append(b(size, size, 0.004, x + r.gauss(0, w / 3.2) * (1.1 - 0.5 * abs(t - 0.6)), y0 + (y1 - y0) * t, z + r.uniform(0.015, 0.06), r.choice(["#3d5230 r0.7", "#4b6338 r0.7", "#2f4229 r0.7", "#5d7140 r0.7"]),
                       turn=[r.uniform(-40, 30), r.uniform(-45, 45), 45 + r.uniform(-20, 20)]))
    return parts


def pot_plant(x, y, z, kind, scale=1.0, seed=0):
    r = random.Random(seed)
    k = scale
    parts = [lathe([[0, 0], [0.07 * k, 0], [0.1 * k, 0.15 * k], [0.115 * k, 0.155 * k], [0.115 * k, 0.18 * k], [0.095 * k, 0.18 * k], [0.09 * k, 0.16 * k], [0, 0.16 * k]], x, y, z, CLAY, sides=14)]
    for i in range(26):
        a, h = r.uniform(0, 6.28), r.uniform(0.02, 0.24) * k
        o = r.uniform(0.01, 0.1) * k
        c = r.choice(["#46603a r0.7", "#58743f r0.7", "#39502f r0.7"])
        parts.append(b(0.05 * k, 0.05 * k, 0.004, x + math.cos(a) * o, y + 0.16 * k + h, z + math.sin(a) * o, c, turn=[r.uniform(-60, 60), r.uniform(0, 360), 45]))
    if kind == "red":
        for i in range(9):
            a, o = r.uniform(0, 6.28), r.uniform(0.02, 0.11) * k
            parts.append(sph(0.035 * k, 0.03 * k, 0.035 * k, x + math.cos(a) * o, y + (0.26 + r.uniform(0, 0.12)) * k, z + math.sin(a) * o, "#a5281f r0.6", sides=6))
    return parts


class Front:
    """The outside of a wall. `side` is the way it faces, `plane` where its surface is, and places along it are
    given in the floor's own x or z."""

    def __init__(self, name, side, plane, a, c):
        self.name, self.side, self.a, self.c = name, side, a, c
        mid = (a + c) / 2
        self.at = (plane, mid) if side in "ew" else (mid, plane)
        self.way = {"n": -1, "s": 1, "e": -1, "w": 1}[side]
        self.mid, self.w, self.parts, self.extra = mid, c - a, [], []

    def u(self, along):
        return (along - self.mid) * self.way

    def world(self, along, out):
        d = {"n": (0, -1), "s": (0, 1), "e": (1, 0), "w": (-1, 0)}[self.side]
        return (self.at[0] + d[0] * out, along) if self.side in "ew" else (along, self.at[1] + d[1] * out)

    def put(self, id, kind, along, out=0.0, y=None, **k):
        """A prop of its own on this front, such as shutters or a knocker."""
        x, z = self.world(along, out)
        self.extra.append(P("street_" + id, kind, x, z, YAWS[self.side], y, **k))
        return self

    def spans(self, holes):
        """The wall between its openings, each (middle, width)."""
        edges, start = [], self.a
        for m, w in sorted(holes):
            edges.append((start, m - w / 2))
            start = m + w / 2
        return [(p, q) for p, q in edges + [(start, self.c)] if q - p > 0.03]

    def dado(self, holes=(), h=1.12, mat="#7a2e24 r0.8", line="#d8c49a r0.8"):
        for p, q in self.spans(holes):
            m, w = self.u((p + q) / 2), q - p
            self.parts += [b(w, h, 0.016, m, 0, 0.008, mat), b(w, 0.03, 0.02, m, h, 0.01, line), b(w, 0.24, 0.05, m, 0, 0.025, "#8f8371 r0.95", r=0.012)]
        return self

    def course(self, y=2.62, out=0.09, mat="#c9b896 r0.9"):
        self.parts += [b(self.w, 0.07, out, 0, y, out / 2, mat, r=0.01), b(self.w, 0.05, out * 0.6, 0, y - 0.05, out * 0.3, mat)]
        return self

    def eave(self, out=0.55, y=3.72):
        self.parts += tile_roof(self.w, out, 0.2, 0, y, 0, seed=len(self.name))
        n = max(round(self.w / 0.55), 2)
        for i in range(n):
            self.parts.append(b(0.07, 0.09, out - 0.06, -self.w / 2 + self.w * (i + 0.5) / n, y - 0.27, out / 2 - 0.02, BEAM, turn=[12, 0, 0]))
        return self

    def awning(self, along, w, y=2.62, deep=0.85, drop=0.32):
        x = self.u(along)
        self.parts += tile_roof(w, deep, drop, x, y, 0, seed=len(self.parts))
        for side in (-1, 1):
            sx = x + side * (w / 2 - 0.12)
            self.parts += [b(0.07, 0.07, deep - 0.06, sx, y - drop - 0.12, deep / 2, BEAM), tube([[0, y - drop - 0.6, 0.03], [0, y - drop - 0.12, deep - 0.16]], 0.03, BEAM, x=sx, sides=6), b(0.09, 0.75, 0.05, sx, y - drop - 0.72, 0.025, BEAM)]
        return self

    def frame(self, along, w, h, mat="#b9ab90 r0.9", step=True):
        """Stone round a doorway."""
        x = self.u(along)
        self.parts += [*[b(0.15, h, 0.07, x + side * (w / 2 + 0.06), 0, 0.03, mat, r=0.012) for side in (-1, 1)], b(w + 0.44, 0.17, 0.1, x, h, 0.045, mat, r=0.014), b(w + 0.5, 0.05, 0.14, x, h + 0.17, 0.06, mat, r=0.012)]
        if step:
            self.parts += [b(w + 0.2, 0.035, 0.36, x, 0, 0.08, "#a59a84 r0.9", r=0.015)]
        return self

    def shut_door(self, along, w=0.95, h=2.1, paint=GREEN):
        x = self.u(along)
        self.frame(along, w, h)
        self.parts += [b(w, h, 0.02, x, 0, 0.005, DARK), *planks(w - 0.03, h - 0.04, x, 0.035, 0.03, paint, 5)]
        for y in (0.35, 1.72):
            self.parts += [b(w - 0.06, 0.06, 0.012, x, y, 0.05, IRON)] + [sph(0.03, 0.03, 0.02, x + (i - 2) * w / 5.2, y + 0.015, 0.055, IRON, sides=6) for i in range(5)]
        return self

    def window(self, along, y, w, h, lit=True, shutters=None, name=None, paint=GREEN, open=True):
        """A small window high or low, with a grille or shutters that work."""
        x = self.u(along)
        self.parts += [b(w, h, 0.012, x, y, 0.004, WARM if lit else DARK), b(w + 0.18, 0.09, 0.13, x, y - 0.09, 0.05, "#b9ab90 r0.9", r=0.012), b(w + 0.14, 0.09, 0.07, x, y + h, 0.03, BEAM),
                       *[b(0.06, h, 0.05, x + side * (w / 2 + 0.03), y, 0.022, BEAM) for side in (-1, 1)],
                       *[b(0.018, h, 0.018, x - w / 2 + w * (i + 1) / 4, y, 0.02, IRON) for i in range(3)], b(w, 0.018, 0.018, x, y + h / 2, 0.02, IRON)]
        if shutters:
            self.put(shutters, "rome_street_shutters", along, 0.0, y, size=[rn(w + 0.06), h], open=open, paint=paint)
        return self

    def balcony(self, along, w, y=2.68, deep=0.62, cloth=None, plants=2, seed=0):
        x = self.u(along)
        p = [b(w, 0.09, deep, x, y, deep / 2, BEAM), b(w + 0.04, 0.05, 0.06, x, y + 0.72, deep - 0.03, BEAM, r=0.012), b(w + 0.04, 0.04, 0.05, x, y + 0.14, deep - 0.03, BEAM)]
        n = max(round(w / 0.15), 3)
        p += [b(0.03, 0.62, 0.03, x - w / 2 + 0.03 + (w - 0.06) * i / n, y + 0.12, deep - 0.03, WOOD) for i in range(n + 1)]
        p += [b(0.05, 0.05, deep, x + side * w / 2, y + 0.72, deep / 2, BEAM) for side in (-1, 1)] + [b(0.03, 0.62, 0.03, x + side * w / 2, y + 0.12, deep * t, WOOD) for side in (-1, 1) for t in (0.25, 0.55)]
        for i in range(max(round(w / 0.8), 2)): # Beams that hold it up.
            bx = x - w / 2 + 0.12 + (w - 0.24) * i / (max(round(w / 0.8), 2) - 1)
            p += [b(0.09, 0.1, deep + 0.04, bx, y - 0.1, deep / 2, BEAM), tube([[0, y - 0.5, 0.02], [0, y - 0.1, deep * 0.72]], 0.03, BEAM, x=bx, sides=6)]
        p += [b(0.8, 0.72, 0.015, x, y + 0.09, 0.008, DARK), *planks(0.78, 0.7, x, y + 0.09, 0.02, BLUE, 6, 0.02)]
        for i in range(plants):
            p += pot_plant(x - w / 2 + 0.2 + (w - 0.4) * (i / max(plants - 1, 1)), y + 0.09, deep - 0.2, "red" if (i + seed) % 2 else "green", 1.0, seed * 10 + i)
        if cloth: # A rug hung over the rail.
            p += [b(0.7, 0.03, 0.12, x + 0.1, y + 0.76, deep - 0.03, cloth, r=0.012), b(0.7, 0.62, 0.02, x + 0.1, y + 0.16, deep + 0.03, cloth), *[b(0.72, 0.03, 0.024, x + 0.1, y + 0.2 + 0.16 * i, deep + 0.03, "#c9a25c r0.9") for i in range(3)]]
        self.parts += p
        return self

    def sign(self, id, along, y, text, height=0.2, color="#8c1f17", **k):
        return self.put(id, "rome_street_painted", along, 0.0, y, text=text, height=height, color=color, **k)

    def add(self, *parts):
        self.parts += parts
        return self

    def done(self):
        PROPS["rome_street_front_" + self.name] = prop(self.parts, merge=True)
        FRONTS.extend([P("street_front_" + self.name, "rome_street_front_" + self.name, *self.at, YAWS[self.side]), *self.extra])


# --- The plan. Walls are 0.2 thick, so a front is 0.1 out from its line.

COOK, COBBLER, BAKER, CINNA, BARBER = [-20, 8.6, -13.4, 15], [-20, 2.6, -14.4, 8.6], [-20, -3.4, -15.4, 2.6], [-17.6, -9.4, -13, -3.4], [-10.6, 4.9, -8, 7.7]
LOW = 2.95 # Shop ceilings.


def rooms():
    out = [("south", [-13.4, 9.7, -8, 13]), ("south_end", [-13.4, 13, -10.6, 15]), ("south_way", [-13.4, 8.6, -10.6, 9.7]), ("middle", [-14.4, 4.9, -10.6, 8.6]), ("crossing", [-14.4, 2.6, -8, 4.9]),
           ("fountain_south", [-15.4, 1.2, -8, 2.6]), ("fountain", [-15.4, -2.4, -9.2, 1.2]), ("fountain_north", [-15.4, -3.4, -10.4, -2.4]), ("neck", [-13, -6.6, -10.4, -3.4]), ("bend", [-13, -9.4, -8, -6.6]), ("court", [-20, -15, -8, -9.4])]
    return [room("street_" + id, r, PAVING, SKY) for id, r in out] + [
        {**room("street_cookshop", COOK, SLABS, TIMBER), "height": LOW}, {**room("street_cobbler_shop", COBBLER, EARTH, TIMBER), "height": LOW}, {**room("street_bakery", BAKER, PAVING, TIMBER), "height": LOW},
        {**room("street_poet", CINNA, TIMBER, TIMBER), "height": LOW}, {**room("street_barber_shop", BARBER, SLABS, TIMBER), "height": LOW}]


def walls():
    w = lambda id, a, c, mat, *holes: wall("street_wall_" + id, a, c, mat, list(holes) or None)
    return [
        w("cook_front", [-13.4, 8.6], [-13.4, 15], OCHRE, gap("counter", 2.2, 3.2, 2.35), gap("door", 5.2, 1.1, 2.2)),
        w("cook_north", [-20, 8.6], [-13.4, 8.6], OCHRE),
        w("cobbler_front", [-14.4, 2.6], [-14.4, 8.6], LIME, gap("door", 1.3, 1.1, 2.2), gap("window", 4.1, 2.4, 2.3)),
        w("cobbler_north", [-20, 2.6], [-14.4, 2.6], LIME),
        w("baker_front", [-15.4, -3.4], [-15.4, 2.6], RED, gap("door", 1.2, 1.2, 2.2), gap("hatch", 4.0, 2.2, 2.3)),
        w("baker_north", [-20, -3.4], [-13, -3.4], OCHRE),
        w("poet_front", [-13, -9.4], [-13, -3.4], OCHRE, gap("door", 4.4, 1.1, 2.15)),
        w("poet_back", [-17.6, -9.4], [-17.6, -3.4], LIME),
        w("poet_north", [-20, -9.4], [-13, -9.4], LIME),
        w("end_front", [-10.6, 13], [-10.6, 15], LIME), w("end_side", [-10.6, 13], [-8, 13], LIME),
        w("barber_front", [-10.6, 4.9], [-10.6, 9.7], OCHRE, gap("shop", 1.4, 2.3, 2.45)), w("barber_north", [-10.6, 4.9], [-8, 4.9], OCHRE), w("barber_south", [-10.6, 9.7], [-8, 9.7], OCHRE), w("barber_in", [-10.6, 7.7], [-8, 7.7], LIME),
        w("east_south", [-9.2, 1.2], [-8, 1.2], RED), w("east_front", [-9.2, -2.4], [-9.2, 1.2], RED), w("east_step", [-10.4, -2.4], [-9.2, -2.4], RED), w("east_neck", [-10.4, -6.6], [-10.4, -2.4], LIME), w("east_north", [-10.4, -6.6], [-8, -6.6], LIME),
    ]


def fronts():
    f = Front("cook", "e", -13.3, 8.6, 15)
    f.dado([(10.8, 3.2), (13.8, 1.1)]).course().eave().awning(10.8, 3.7, 2.72, 0.8).frame(13.8, 1.1, 2.2)
    f.window(13.8, 2.86, 0.6, 0.45).sign("sign_cook", 10.8, 3.02, "HOT FOOD  ·  COLD LOOKS", 0.17).put("menu", "document", 9.0, 0.012, 1.55, text="rome_street/menu", standing=True)
    f.add(*brick_patch(f.u(14.7), 0.2, 0.42, 0.7, 0.012, 3)).done()

    f = Front("cook_end", "n", 8.5, -14.3, -13.4) # The corner that stands out past the cobbler's.
    f.dado().course().eave().window(-13.85, 1.35, 0.4, 0.55).done()

    f = Front("cobbler", "e", -14.3, 2.6, 8.6)
    f.dado([(3.9, 1.1), (6.7, 2.4)], mat="#8a7a58 r0.85").course(2.66).eave(0.6).awning(6.7, 2.8, 2.72, 0.75).frame(3.9, 1.1, 2.2)
    f.window(3.6, 2.86, 0.55, 0.42).sign("sign_cobbler", 6.7, 3.05, "A MENDER OF BAD SOLES", 0.17, "#5b2119").put("boot", "rome_street_boot_sign", 4.95, 0, 2.2)
    f.add(*brick_patch(f.u(8.2), 0.55, 0.5, 0.8, 0.012, 5), *ivy(f.u(2.95), 0.0, 3.3, 0.5, 0.0, 6)).done()

    f = Front("cobbler_corner", "n", 2.5, -15.3, -14.4)
    f.dado(mat="#8a7a58 r0.85").course(2.66).eave().window(-14.85, 1.4, 0.4, 0.55, lit=False).done()

    f = Front("baker", "e", -15.3, -3.4, 2.6)
    f.dado([(-2.2, 1.2), (0.6, 2.2)], mat="#5f2219 r0.8").course(2.62).eave().awning(0.6, 2.7, 2.7, 0.75).frame(-2.2, 1.2, 2.2)
    f.balcony(-2.1, 1.5, 2.74, 0.6, seed=2, plants=2).sign("sign_baker", 0.6, 3.02, "BREAD", 0.26, "#e0cda0")
    f.add(*brick_patch(f.u(-1.05), 0.9, 0.5, 0.6, 0.012, 8)).done()

    f = Front("poet_corner", "s", -3.3, -15.4, -13)
    f.dado().course().eave().window(-14.3, 1.35, 0.6, 0.75, shutters="shutters_corner", paint=BLUE).sign("graffiti_caesar", -13.75, 2.2, "Caesar\nwas here", 0.13, "#3a2a22", font="hand", turn=4)
    f.add(*ivy(f.u(-15.1), 0, 3.4, 0.6, 0.0, 12)).done()

    f = Front("poet", "e", -12.9, -9.4, -3.4)
    f.dado([(-5.0, 1.1)]).course().eave(0.45).frame(-5.0, 1.1, 2.15).window(-7.9, 1.3, 0.7, 0.85, shutters="shutters_poet", paint="#6b3a2c r0.8")
    f.window(-4.0, 2.86, 0.5, 0.42).sign("graffiti_poet", -6.3, 1.72, "bad verses\nthis way", 0.12, "#2c2420", font="hand", turn=-3)
    f.add(*brick_patch(f.u(-8.85), 0.3, 0.55, 0.9, 0.012, 14)).done()

    f = Front("poet_court", "n", -9.5, -20, -13)
    f.dado(mat="#8a7a58 r0.85").course().eave().window(-14.4, 1.35, 0.7, 0.85, lit=False, shutters="shutters_court", paint=GREEN, open=False).window(-16.6, 2.86, 0.5, 0.42)
    f.add(*brick_patch(f.u(-15.7), 0.8, 0.8, 0.7, 0.012, 21), *ivy(f.u(-13.4), 0, 3.4, 0.6, 0.0, 22)).done()

    f = Front("end_front", "w", -10.7, 13, 15)
    f.dado().course().eave(0.45).window(14.3, 2.86, 0.5, 0.42).window(13.9, 1.35, 0.6, 0.7, lit=False, shutters="shutters_end", paint=BLUE).done()
    f = Front("end_side", "n", 12.9, -10.6, -8)
    f.dado().course().eave(0.45).window(-9.9, 2.86, 0.5, 0.42).sign("election_1", -9.3, 1.95, "THE LAUNDERERS\nARE FOR BRVTVS", 0.17).sign("election_2", -9.3, 1.42, "the ironers are not", 0.1, "#2c2420", font="hand", turn=2)
    f.done()

    f = Front("barber", "w", -10.7, 4.9, 9.7)
    f.dado([(6.3, 2.3)]).course().eave(0.6).awning(6.3, 2.6, 2.74, 0.6, 0.2).sign("sign_barber", 6.3, 3.13, "BARBER", 0.22)
    f.balcony(8.7, 1.5, 2.72, 0.6, cloth=CRIMSON, seed=5).add(*brick_patch(f.u(5.02), 1.5, 0.2, 0.6, 0.012, 24)).done()
    f = Front("barber_north", "n", 4.8, -10.6, -8)
    f.dado().course().eave(0.4).window(-9.4, 1.35, 0.6, 0.75, shutters="shutters_barber", paint=GREEN).add(*ivy(f.u(-10.3), 0, 3.2, 0.4, 0.0, 26)).done()
    f = Front("barber_south", "s", 9.8, -10.6, -8)
    f.dado().course().eave(0.4).window(-9.0, 1.4, 0.5, 0.65, lit=False).sign("graffiti_dice", -10.0, 1.75, "Four dogs again.\nI curse this step.", 0.1, "#2c2420", font="hand", turn=-2).done()

    f = Front("east", "w", -9.3, -2.4, 1.2)
    f.dado().course().eave().shut_door(-0.3, paint=BLUE).put("knocker_piazza", "rome_street_knocker", -0.3, 0.045, who="piazza").window(0.75, 1.5, 0.45, 0.6)
    f.balcony(-0.6, 2.2, 2.72, 0.6, seed=8, plants=3).done()
    f = Front("east_south", "s", 1.3, -9.3, -8)
    f.dado().course().eave(0.4).add(*brick_patch(f.u(-8.7), 0.9, 0.7, 0.9, 0.012, 31)).done()
    f = Front("east_neck", "w", -10.5, -6.6, -2.4)
    f.dado(mat="#8a7a58 r0.85").course().eave(0.45).shut_door(-3.4, paint="#6b3a2c r0.8").put("knocker_neck", "rome_street_knocker", -3.4, 0.045, who="neck")
    f.window(-4.9, 1.4, 0.55, 0.7, shutters="shutters_neck", paint=GREEN).done()
    f = Front("east_step", "s", -2.3, -10.4, -9.3)
    f.dado(mat="#8a7a58 r0.85").course().eave(0.4).done()
    f = Front("east_north", "n", -6.7, -10.4, -8)
    f.dado(mat="#8a7a58 r0.85").course().eave(0.4).window(-9.2, 1.4, 0.6, 0.7, lit=False).add(*brick_patch(f.u(-9.95), 0.5, 0.5, 0.9, 0.012, 33)).done()

    f = Front("dead_end", "n", 14.85, -13.3, -10.7)
    f.course().eave(0.4).shut_door(-12.0, paint=GREEN).put("knocker_corner", "rome_street_knocker", -12.0, 0.045, who="corner").window(-12.95, 1.5, 0.4, 0.6).done()
    f = Front("court", "s", -14.85, -20, -8)
    f.dado([(-14, 3.0)]).course(2.7).eave().shut_door(-10.4, paint="#6b3a2c r0.8").put("knocker_court", "rome_street_knocker", -10.4, 0.045, who="court").window(-11.7, 1.4, 0.6, 0.75, shutters="shutters_north", paint=BLUE)
    f.balcony(-10.6, 2.0, 2.76, 0.6, seed=14, plants=3).add(b(3.0, 1.75, 0.02, f.u(-14), 0.55, 0.0, "#d9cfb8 r0.95"), b(3.06, 0.04, 0.03, f.u(-14), 0.52, 0.01, "#7a2e24 r0.8"), b(3.06, 0.04, 0.03, f.u(-14), 2.3, 0.01, "#7a2e24 r0.8")).done()
    f = Front("court_east", "w", -8.1, -15, -9.5)
    f.dado().course().eave(0.45).window(-12.4, 1.4, 0.6, 0.75, shutters="shutters_east", paint=GREEN).sign("graffiti_ivy", -11.1, 1.7, "nobody lives here\nI asked them all", 0.1, "#2c2420", font="hand", turn=3)
    f.add(*brick_patch(f.u(-13.8), 0.3, 0.8, 1.0, 0.012, 41)).done()
    f = Front("court_west", "e", -19.85, -15, -9.5)
    f.course().eave(0.45).done()


# --- Furniture

def shelf(w, y, z=0.14, deep=0.26, mat=WOOD):
    return [b(w, 0.035, deep, 0, y, z, mat, r=0.006), *[b(0.035, 0.16, deep - 0.05, x, y - 0.16, z - 0.02, mat) for x in (-w / 2 + 0.12, w / 2 - 0.12)]]


def jar(x, y, z, r=0.07, h=0.18, mat=CLAY, lid=True):
    parts = [lathe([[0, 0], [r * 0.6, 0], [r, h * 0.4], [r * 0.95, h * 0.62], [r * 0.6, h * 0.85], [r * 0.68, h], [0, h * 0.96]], x, y, z, mat, sides=14)]
    return parts + ([cyl(r * 1.3, 0.012, x, y + h, z, WOOD)] if lid else [])


def loaf(x, y, z, r=0.1, mat="#a8702f r0.8"):
    return [lathe([[0, 0], [r, 0], [r * 1.04, r * 0.25], [r * 0.85, r * 0.52], [0, r * 0.66]], x, y, z, mat, sides=16),
            *[b(r * 1.9, 0.006, 0.008, x, y + r * 0.6, z, "#6d4418 r0.9", turn=[0, 45 * k, 0]) for k in range(4)]]


def basket(x, y, z, r=0.17, h=0.2, mat="#a5824c r0.95"):
    parts = [lathe([[0, 0], [r * 0.8, 0], [r, h], [r * 0.93, h], [r * 0.74, 0.02], [0, 0.02]], x, y, z, mat, sides=16), lathe([[r * 1.0, 0], [r * 1.05, 0.012], [r, 0.024], [r * 0.95, 0.012]], x, y + h - 0.02, z, "#8a6a3a r0.95", sides=16)]
    return parts + [lathe([[(0.8 + 0.2 * k / 4) * r + 0.004, 0], [(0.8 + 0.2 * k / 4) * r + 0.008, 0.01], [(0.8 + 0.2 * k / 4) * r + 0.004, 0.02]], x, y + h * k / 4.4, z, "#8a6a3a r0.95", sides=16) for k in range(1, 4)]


def sack(x, y, z, k=1.0, mat=LINEN, turn=0):
    return [b(0.4 * k, 0.5 * k, 0.32 * k, x, y, z, mat, shape="sphere", turn=[0, turn, 0]), b(0.3 * k, 0.4 * k, 0.26 * k, x, y, z, mat, r=0.09 * k, turn=[0, turn, 0]), lathe([[0.03 * k, 0], [0.09 * k, 0.09 * k], [0, 0.06 * k]], x, y + 0.45 * k, z, mat, sides=9), cyl(0.09 * k, 0.02, x, y + 0.45 * k, z, "#7a5a34 r0.9")]


def scroll(x, y, z, long=0.26, r=0.022, turn=(0, 0, 90), mat="#dccba0 r0.95"):
    return [cyl(r * 2, long, x, y, z, mat, turn=list(turn))]


def furniture():
    # The cobbler's
    PROPS["rome_street_bench"] = prop([s(1.7, 0.07, 0.72, 0, 0.735, 0, WOOD, r=0.015), *[s(0.09, 0.735, 0.09, x, 0, z, WOOD) for x in (-0.76, 0.76) for z in (-0.28, 0.28)], b(1.5, 0.06, 0.05, 0, 0.25, -0.28, WOOD), b(1.62, 0.09, 0.03, 0, 0.655, 0.32, WOOD),
        b(1.66, 0.1, 0.025, 0, 0.805, -0.345, WOOD), # An iron foot to work on
        b(0.2, 0.035, 0.16, 0, 0.805, 0, DARKWOOD, r=0.01), cyl(0.045, 0.05, 0, 0.84, 0, IRON), *lathe_foot(),
        *basket(0.62, 0.805, -0.12, 0.1, 0.1), *[b(r_, 0.004, r_ * 0.6, 0.62 + dice.uniform(-0.05, 0.05), 0.88 + 0.008 * i, -0.12 + dice.uniform(-0.04, 0.04), m, turn=[dice.uniform(-20, 20), dice.uniform(0, 180), dice.uniform(-20, 20)]) for i, (r_, m) in enumerate([(0.09, "#6b4226 r0.7"), (0.08, "#a2703f r0.65"), (0.1, "#3a2a22 r0.7"), (0.07, "#6d1719 r0.6")] * 2)],
        lathe([[0, 0], [0.04, 0], [0.045, 0.05], [0.038, 0.05], [0.035, 0.01], [0, 0.01]], 0.44, 0.805, -0.1, CLAY, sides=14), cyl(0.07, 0.006, 0.44, 0.84, -0.1, "#a8894e r0.35 m0.8"),
        *[lathe([[0, 0], [0.03, 0], [0.03, 0.006], [0.012, 0.01], [0.012, 0.05], [0.03, 0.054], [0.03, 0.06], [0, 0.06]], -0.6 + 0.08 * i, 0.805, -0.2, c, sides=12) for i, c in enumerate(("#e6d9b4 r0.8", "#6b4226 r0.8", "#7c1d20 r0.8"))],
        lathe([[0, 0], [0.05, 0], [0.055, 0.035], [0, 0.04]], -0.64, 0.805, 0.02, "#c9a03c r0.4", sides=14)], script=S + "cobbler", merge=True)
    PROPS["rome_street_shoe_rack"] = prop([*[s(0.05, 1.5, 0.36, x, 0, 0.05, WOOD) for x in (-1.0, 1.0)], *[s(1.98, 0.035, 0.36, 0, y - 0.035, 0.05, WOOD) for y in (0.2, 0.62, 1.16)], b(2.06, 0.05, 0.4, 0, 1.5, 0.05, WOOD, r=0.01), b(1.98, 1.5, 0.02, 0, 0, -0.13, DARKWOOD),
        *[p for i in range(5) for p in lasts(-0.75 + 0.37 * i, 0.2, 0.05)], *basket(-0.7, 1.55, 0.05, 0.16, 0.18), *basket(0.72, 1.55, 0.05, 0.13, 0.24), *[cyl(0.09, 0.36, x, 1.555, 0.0, m, turn=[90, 0, 0]) for x, m in ((-0.2, "#6b4226 r0.7"), (-0.08, "#a2703f r0.65"), (0.06, "#3a2a22 r0.7"))]], script=S + "shoe_rack", merge=True)
    PROPS["rome_street_rail"] = prop([b(2.3, 0.07, 0.035, 0, 0.0, 0.018, WOOD, r=0.01), *[tube([[0, 0.04, 0.02], [0, 0.03, 0.09], [0, 0.055, 0.105]], 0.008, IRON, x=(i - 2.5) * 0.34) for i in range(6)]], merge=True)
    PROPS["rome_street_boot_sign"] = prop([tube([[0, 0.55, 0], [0, 0.55, 0.62]], 0.018, IRON), tube([[0, 0.25, 0.01], [0, 0.42, 0.2], [0, 0.54, 0.4]], 0.012, IRON), *[tube([[0, 0.54, z], [0, 0.4, z]], 0.006, IRON) for z in (0.24, 0.5)],
        b(0.05, 0.02, 0.4, 0, 0.0, 0.36, DARKWOOD, r=0.008), prism([[-0.2, 0], [-0.2, 0.1], [-0.11, 0.15], [0.02, 0.2], [0.05, 0.4], [0.2, 0.4], [0.19, 0.2], [0.2, 0]], 0.055, 0, 0.02, 0.36, "#7c2f25 r0.6", turn=[0, 90, 0])], merge=True)
    PROPS["rome_street_sill"] = prop([s(2.4, 0.86, 0.24, 0, 0, 0, "#b5a583 r0.9"), s(2.46, 0.05, 0.36, 0, 0.86, 0, WOOD, r=0.01), *[b(0.1, 0.09, 0.09, x, 0.77, 0.15, WOOD) for x in (-0.9, 0, 0.9)]], merge=True)
    PROPS["rome_street_hides"] = prop([b(1.9, 0.05, 0.05, 0, 1.95, 0.12, BEAM), *[b(0.05, 0.05, 0.14, x, 1.95, 0.06, BEAM) for x in (-0.85, 0.85)],
        *[p for i, (x, m, w_, h_) in enumerate(((-0.62, "#6b4226 r0.7", 0.5, 1.15), (0.0, "#a2703f r0.65", 0.44, 0.95), (0.6, "#6d1719 r0.6", 0.42, 1.05))) for p in hide(x, 1.98, 0.13 + 0.02 * i, w_, h_, m, i)]], merge=True)
    PROPS["rome_street_cobbler_table"] = prop([s(1.1, 0.05, 0.55, 0, 0.7, 0, WOOD, r=0.01), *[s(0.07, 0.7, 0.07, x, 0, z, WOOD) for x in (-0.46, 0.46) for z in (-0.2, 0.2)], *jar(-0.4, 0.75, -0.12), *jar(-0.24, 0.75, -0.16, 0.05, 0.12), *loaf(0.36, 0.75, -0.08, 0.09), lathe([[0, 0], [0.03, 0], [0.04, 0.08], [0.035, 0.08], [0, 0.01]], 0.18, 0.75, -0.15, CLAY, sides=12)], merge=True)
    PROPS["rome_street_apron"] = prop([b(0.3, 0.05, 0.025, 0, 1.75, 0.012, WOOD), cyl(0.02, 0.07, 0, 1.72, 0.05, WOOD, turn=[90, 0, 0]), tube([[-0.13, 1.45, 0.05], [0, 1.76, 0.05], [0.13, 1.45, 0.05]], 0.008, "#4a2f1c r0.7"),
        prism([[-0.14, 0.55], [0.14, 0.55], [0.17, 0.42], [0.26, 0.36], [0.24, 0.02], [0.1, 0], [-0.12, 0.012], [-0.25, 0.03], [-0.26, 0.36], [-0.17, 0.42]], 0.012, 0, 0.9, 0.05, "#5e3a20 r0.75"), b(0.2, 0.13, 0.012, 0, 1.02, 0.06, "#4a2f1c r0.75"),
        b(0.03, 0.6, 0.008, 0.33, 1.1, 0.02, "#b98a4a r0.6")], script=S + "apron", merge=True)
    # The cookshop
    PROPS["rome_street_counter"] = prop(counter(), script=S + "counter", merge=True)
    PROPS["rome_street_hearth"] = prop(hearth(), script=S + "pot", merge=True)
    PROPS["rome_street_cook_shelves"] = prop([*shelf(1.7, 1.25), *shelf(1.7, 1.62), *shelf(1.7, 2.0), *[p for i in range(6) for p in jar(-0.7 + 0.28 * i, 1.655, 0.14, 0.07 + 0.012 * (i % 3), 0.17 + 0.03 * (i % 2), [CLAY, "#8d4630 r0.45", "#b98b5c r0.85"][i % 3])],
        *[lathe([[0, 0.01 * k], [0.05, 0.01 * k], [0.09, 0.04 + 0.01 * k], [0.085, 0.045 + 0.01 * k], [0, 0.02 + 0.01 * k]], -0.6 + 0.24 * i, 1.285 + 0.018 * k, 0.14, CLAY, sides=14) for i in range(3) for k in range(4)], *[p for i in range(5) for p in cup_(0.12 + 0.14 * i, 1.285, 0.13)],
        *[p for i in range(3) for p in jar(-0.55 + 0.5 * i, 2.035, 0.14, 0.11, 0.26, ["#b98b5c r0.85", CLAY, "#8d4630 r0.45"][i])]], merge=True)
    PROPS["rome_street_sausages"] = prop([b(1.6, 0.04, 0.04, 0, 0, 0, BEAM), *[p for i in range(5) for p in (tube([[0, 0.0, 0], [0.02, -0.08, 0], [0, -0.16, 0.02], [-0.03, -0.26, 0]], 0.02, "#7a3222 r0.4", x=-0.62 + 0.14 * i, y=0.02),)], *[sph(0.07, 0.075, 0.07, 0.15 + 0.02 * (i % 2), -0.1 - 0.06 * i, 0.02 * (i % 3), "#d8c08a r0.5", sides=8) for i in range(6)],
        *[b(0.03, 0.26, 0.03, 0.4 + 0.035 * i, -0.3, 0, "#6d7d45 r0.8", turn=[0, 0, -8 + 5 * i]) for i in range(5)], b(0.04, 0.3, 0.02, -0.7, 0.02, 0, IRON), b(0.04, 0.3, 0.02, 0.7, 0.02, 0, IRON)], merge=True)
    PROPS["rome_street_shrine"] = prop([b(0.7, 0.07, 0.2, 0, 0, 0.1, "#c9b896 r0.8", r=0.01), b(0.6, 0.78, 0.02, 0, 0.07, 0.01, "#5f2219 r0.8"), *[lathe([[0, 0], [0.04, 0], [0.028, 0.03], [0.026, 0.56], [0.04, 0.6], [0, 0.6]], x, 0.07, 0.14, "#d8ccb0 r0.7", sides=12) for x in (-0.28, 0.28)],
        prism([[-0.38, 0], [0.38, 0], [0, 0.22]], 0.2, 0, 0.7, 0.1, "#d8ccb0 r0.7"), b(0.7, 0.05, 0.2, 0, 0.66, 0.1, "#d8ccb0 r0.7"), tube([[-0.2, 0.12, 0], [-0.1, 0.2, 0], [0, 0.14, 0], [0.1, 0.22, 0], [0.19, 0.16, 0]], 0.014, "#5c7a3a r0.6", y=0.07, z=0.03), sph(0.05, 0.04, 0.02, 0.2, 0.225, 0.03, "#5c7a3a r0.6", sides=8), *jar(0.1, 0.07, 0.1, 0.03, 0.07)], merge=True)
    PROPS["rome_street_painted"] = prop([], script=S + "painted")
    PROPS["rome_street_shutters"] = prop([], script=S + "shutters")
    PROPS["rome_street_knocker"] = prop([], script=S + "knocker")
    PROPS["rome_street_cat"] = prop([], script=S + "cat")
    # The bakery
    PROPS["rome_street_oven"] = prop(oven(), script=S + "oven", merge=True)
    PROPS["rome_street_dough_table"] = prop([s(1.5, 0.07, 0.72, 0, 0.8, 0, WOOD, r=0.015), *[s(0.09, 0.8, 0.09, x, 0, z, WOOD) for x in (-0.66, 0.66) for z in (-0.27, 0.27)], b(1.3, 0.04, 0.6, 0, 0.22, 0, WOOD), *sack(-0.4, 0.26, 0, 0.7), *sack(0.05, 0.26, 0.02, 0.62, "#cbbb94 r0.95", 30), *basket(0.45, 0.26, 0, 0.17, 0.2),
        cyl(0.5, 0.004, 0, 0.87, 0.06, "#e8dfca r1"), *[sph(0.13, 0.09, 0.13, -0.6 + 0.14 * i, 0.87, -0.22, "#e2d5b6 r0.7", sides=12) for i in range(3)], *jar(0.62, 0.87, -0.2, 0.06, 0.15), lathe([[0, 0], [0.07, 0], [0.12, 0.07], [0.115, 0.07], [0.07, 0.01], [0, 0.01]], -0.52, 0.87, 0.14, CLAY, sides=16), cyl(0.2, 0.004, -0.52, 0.925, 0.14, "#efe8d6 r1")], script=S + "dough", merge=True)
    PROPS["rome_street_mill"] = prop([cyl(1.24, 0.34, 0, 0, 0, "#8f8371 r0.95", solid=True), lathe([[0.6, 0], [0.62, 0.04], [0.56, 0.04]], 0, 0.33, 0, "#6d5a44 r0.8", sides=28), lathe([[0, 0], [0.36, 0], [0.3, 0.12], [0.09, 0.3], [0, 0.3]], 0, 0.34, 0, "#5d5852 r0.95"), hit(0.8, 1.2, 0.8, 0, 0, 0)], script=S + "mill", merge=True)
    PROPS["rome_street_hatch"] = prop([s(2.2, 0.86, 0.24, 0, 0, 0, "#8a4a38 r0.9"), s(2.26, 0.05, 0.42, 0, 0.86, 0, "#c9b896 r0.8", r=0.012), *loaf(-0.8, 0.91, 0.02, 0.115), *loaf(-0.55, 0.91, -0.04, 0.11, "#b98140 r0.8"), *loaf(-0.68, 0.98, 0.0, 0.105, "#9a6228 r0.8"), *basket(0.72, 0.91, 0, 0.17, 0.12), *[p for i in range(4) for p in loaf(0.72 + 0.08 * math.cos(i * 1.57), 0.99 + 0.02 * (i % 2), 0.08 * math.sin(i * 1.57), 0.065, ["#a8702f r0.8", "#c08a48 r0.8"][i % 2])]], merge=True)
    PROPS["rome_street_bread_shelf"] = prop([*shelf(1.5, 0.75, 0.17, 0.32), *shelf(1.5, 1.2, 0.17, 0.32), *shelf(1.5, 1.65, 0.17, 0.32), *[p for i in range(5) for k, y in enumerate((0.785, 1.235)) for p in loaf(-0.58 + 0.29 * i, y, 0.17, 0.105 + 0.008 * ((i + k) % 2), ["#a8702f r0.8", "#b98140 r0.8", "#96602a r0.8"][(i + k) % 3])], *sack(-0.4, 1.685, 0.17, 0.5), *jar(0.1, 1.685, 0.17, 0.1, 0.22), *jar(0.4, 1.685, 0.17, 0.08, 0.26, "#8d4630 r0.45")], merge=True)
    PROPS["rome_street_sacks"] = prop([*sack(0, 0, 0, 1.15), *sack(0.42, 0, 0.08, 1.05, "#cbbb94 r0.95", 40), *sack(0.18, 0, 0.38, 0.95, LINEN, 80), *sack(0.2, 0.42, 0.08, 0.9, "#d2c39e r0.95", 120), hit(0.8, 0.8, 0.6, 0.2, 0, 0.12)], merge=True)
    PROPS["rome_street_peel"] = prop([tube([[0, 0.02, 0.12], [0, 1.5, 0.04]], 0.016, WOOD), b(0.3, 0.42, 0.018, 0, 1.45, 0.045, WOOD, r=0.008, turn=[-3, 0, 0]), tube([[0.4, 0.02, 0.14], [0.4, 1.4, 0.04]], 0.014, WOOD), b(0.4, 0.09, 0.05, 0.4, 1.38, 0.05, IRON, r=0.01)], merge=True)
    # Cinna's room
    PROPS["rome_street_desk"] = prop([s(1.25, 0.05, 0.62, 0, 0.72, 0, WOOD, r=0.01), *[s(0.06, 0.72, 0.56, x, 0, 0, WOOD) for x in (-0.56, 0.56)], b(1.1, 0.08, 0.03, 0, 0.35, -0.2, WOOD), b(1.2, 0.3, 0.025, 0, 0.77, -0.3, WOOD), *[b(0.02, 0.26, 0.2, -0.5 + 0.2 * i, 0.77, -0.2, WOOD) for i in range(6)], b(1.2, 0.02, 0.22, 0, 1.03, -0.2, WOOD),
        *[p for i in range(5) for k in range(4) for p in scroll(-0.4 + 0.2 * i + (0.045 if k % 2 else -0.045), 0.68 + 0.045 * (k // 2) + 0.02, -0.18, 0.2, 0.02, (90, 0, 0), ["#dccba0 r0.95", "#e6d9b4 r0.95", "#cdb98a r0.95"][(i + k) % 3])], *[b(0.21, 0.004, 0.28, x, 0.772 + 0.004 * i, z, m, turn=[0, a, 0]) for i, (x, z, a, m) in enumerate(((-0.44, 0.12, 12, "#e4d6b2 r0.95"), (-0.42, 0.1, -20, "#d8c8a0 r0.95"), (0.45, 0.06, 70, "#e4d6b2 r0.95")))],
        lathe([[0, 0], [0.035, 0], [0.04, 0.03], [0.02, 0.045], [0.022, 0.05], [0.014, 0.05], [0, 0.02]], 0.3, 0.77, -0.06, "#2c2420 r0.4", sides=14)], script=S + "verse", merge=True)
    PROPS["rome_street_bed"] = prop([s(1.95, 0.07, 0.86, 0, 0.3, 0, WOOD), *[b(0.08, h, 0.08, x, 0, z, WOOD, r=0.01) for x, h in ((-0.95, 0.85), (0.95, 0.5)) for z in (-0.4, 0.4)], b(0.04, 0.35, 0.76, -0.95, 0.42, 0, WOOD), b(1.84, 0.12, 0.8, 0, 0.37, 0, LINEN, r=0.05), b(1.2, 0.05, 0.86, 0.32, 0.455, 0, "#6d6650 r0.95", r=0.022), b(0.34, 0.24, 0.02, 0.4, 0.27, 0.425, "#6d6650 r0.95"), b(0.4, 0.13, 0.6, -0.68, 0.46, 0, "#d9cba8 r0.95", r=0.06, turn=[0, 6, 8]),
        *[b(0.21, 0.002, 0.28, x, 0.507, z, "#e4d6b2 r0.95", turn=[0, a, 0]) for x, z, a in ((0.3, 0.1, 20), (0.6, -0.15, 75), (0.05, -0.2, -30))]], script=S + "bed", merge=True)
    PROPS["rome_street_feast"] = prop([s(1.6, 0.05, 0.7, 0, 0.71, 0, WOOD, r=0.012), *[s(0.07, 0.71, 0.07, x, 0, z, WOOD) for x in (-0.7, 0.7) for z in (-0.26, 0.26)], b(1.4, 0.07, 0.03, 0, 0.58, 0.28, WOOD)], script=S + "feast", merge=True)
    PROPS["rome_street_door"] = prop([b(1.1, 0.06, 0.2, 0, 2.13, 0, BEAM)], script=S + "door")
    PROPS["rome_street_papers"] = prop(papers(), merge=True)
    PROPS["rome_street_pinned"] = prop(pinned(), merge=True)
    PROPS["rome_street_scrolls"] = prop([*[b(0.03, 1.9, 0.3, x, 0, 0.15, WOOD) for x in (-0.6, 0, 0.6)], *[b(1.2, 0.03, 0.3, 0, y, 0.15, WOOD) for y in (0.05, 0.5, 0.95, 1.4, 1.87)], b(1.2, 1.9, 0.015, 0, 0, 0.008, DARKWOOD), hit(1.24, 1.9, 0.3, 0, 0, 0.15),
        *[p for sx in (-0.3, 0.3) for r_, y in enumerate((0.08, 0.53, 0.98, 1.43)) for p in heap(sx, y, r_ + (4 if sx > 0 else 0))]], merge=True)
    # The barber's
    PROPS["rome_street_barber"] = prop([s(0.42, 0.06, 0.38, 0, 0.42, 0, WOOD, r=0.015), *[b(0.05, 0.43, 0.05, x, 0, z, WOOD, r=0.01) for x in (-0.16, 0.16) for z in (-0.14, 0.14)], b(0.36, 0.035, 0.32, 0, 0.48, 0, CRIMSON, r=0.016), # The shelf behind
        s(1.9, 0.05, 0.3, 0, 0.87, -0.98, WOOD, r=0.01), *[s(0.05, 0.87, 0.26, x, 0, -0.98, WOOD) for x in (-0.88, 0.88)], *jar(-0.8, 0.92, -1.0, 0.05, 0.14, "#8d4630 r0.45"), *jar(-0.66, 0.92, -0.98, 0.04, 0.1), *jar(-0.54, 0.92, -1.02, 0.045, 0.17, "#b98b5c r0.85"),
        lathe([[0, 0.01], [0.09, 0], [0.16, 0.06], [0.17, 0.075], [0.155, 0.07], [0.09, 0.012], [0, 0.015]], -0.2, 0.92, -0.96, BRONZE), cyl(0.28, 0.003, -0.2, 0.965, -0.96, "#8fa3a8 r0.08"), b(0.34, 0.025, 0.22, 0.22, 0.92, -0.98, LINEN, r=0.01), b(0.32, 0.025, 0.21, 0.22, 0.945, -0.985, "#cbbb94 r0.95", r=0.01), b(0.16, 0.006, 0.05, 0.22, 0.972, -0.96, "#d8c08a r0.5"), *[b(0.003, 0.006, 0.03, 0.145 + 0.01 * i, 0.972, -0.925, "#d8c08a r0.5") for i in range(16)]],
        script=S + "barber", merge=True, seats=[{"at": [0, 0.515, 0], "size": [0.46, 1.0, 0.44]}])
    # The street
    PROPS["rome_street_fountain"] = prop(fountain(), models=[model("lion_head", 0, 0.76, -0.22, scale=0.85)], script=S + "fountain", merge=True)
    PROPS["rome_street_step"] = prop([s(1.2, 0.18, 0.62, 0, 0, 0, "#a59a84 r0.9", r=0.02), s(1.1, 0.12, 0.5, 0, 0.18, -0.04, "#b1a68f r0.9", r=0.02)], script=S + "bones", merge=True)
    PROPS["rome_street_image"] = prop([*plinth(0.46, 1.05, 0.46), b(0.3, 0.08, 0.012, 0, 0.62, 0.236, "#7a5a30 r0.42 m0.85"), hit(0.4, 0.6, 0.34, 0, 1.05, 0)], models=[{"scene": "res://art/models/rome_bust/rome_bust.glb", "at": [0, 1.05, 0]}], script=S + "image", merge=True)
    PROPS["rome_street_washing"] = prop([s(0.11, 2.75, 0.11, x, 0, 0, BEAM) for x in (-3.86, 3.62)] + [b(0.34, 0.07, 0.07, x, 2.39, 0, BEAM) for x in (-3.75, 3.72)] + basket(4.0, 0, 0.35, 0.24, 0.26) + [b(0.3, 0.12, 0.26, 4.0, 0.2, 0.35, "#e2d6ba r0.95", r=0.05, turn=[0, 20, 6]), b(0.2, 0.08, 0.2, 4.05, 0.3, 0.33, "#d8a097 r0.95", r=0.035)], script=S + "washing", merge=True)
    PROPS["rome_street_painter"] = prop([lathe([[0, 0], [0.09, 0], [0.11, 0.18], [0.1, 0.18], [0.085, 0.02], [0, 0.02]], 1.42, 0, 0.35, CLAY, sides=16), cyl(0.19, 0.004, 1.42, 0.15, 0.35, "#8c1f17 r0.4"), tube([[0, 0.12, 0], [0.1, 0.36, 0.02]], 0.009, WOOD, x=1.42, z=0.35), lathe([[0, 0], [0.1, 0], [0.12, 0.2], [0.11, 0.2], [0.095, 0.02], [0, 0.02]], 1.72, 0, 0.3, "#8f8371 r0.9", sides=16), cyl(0.2, 0.004, 1.72, 0.17, 0.3, "#e4dcc8 r0.7")], script=S + "painter", merge=True)
    PROPS["rome_street_board"] = prop([b(1.5, 1.0, 0.03, 0, 1.15, 0.015, WOOD), *[b(1.5, 0.05, 0.05, 0, y, 0.03, BEAM) for y in (1.12, 2.13)], *[b(0.05, 1.06, 0.05, x, 1.12, 0.03, BEAM) for x in (-0.75, 0.75)], *tile_roof(1.66, 0.26, 0.09, 0, 2.3, 0)], merge=True)
    PROPS["rome_street_cart"] = prop(cart(), merge=True)
    PROPS["rome_street_arch"] = prop([prism([[-1.3, 0], [-1.3, 1.5], [1.3, 1.5], [1.3, 0], *[[1.2 * math.cos(math.pi * i / 16), 0.95 * math.sin(math.pi * i / 16)] for i in range(17)]], 0.6, 0, 2.2, 0, "#b8a07c r0.9"),
        *[b(0.16, 0.19, 0.66, 1.275 * math.cos(math.pi * (i + 0.5) / 11), 2.16 + 1.03 * math.sin(math.pi * (i + 0.5) / 11), 0, ["#a89a82 r0.9", "#b9ab90 r0.9"][i % 2], turn=[0, 0, math.degrees(math.atan2(0.98 * math.sin(math.pi * (i + 0.5) / 11), 1.2 * math.cos(math.pi * (i + 0.5) / 11))) - 90], r=0.01) for i in range(11)],
        *[b(0.2, 0.1, 0.7, x, 2.12, 0, "#b9ab90 r0.9", r=0.01) for x in (-1.2, 1.2)], *[b(0.12, 2.12, 0.6, x, 0, 0, "#a89a82 r0.9", solid=True) for x in (-1.24, 1.24)], *ivy(0.75, 2.6, 3.7, 0.7, 0.29, 51, 0.8)], merge=True)
    PROPS["rome_street_stones"] = prop([p for i in range(4) for p in (b(0.55, 0.055, 0.34, -1.05 + 0.7 * i, 0, dice.uniform(-0.05, 0.05), "#8f8676 r0.95", r=0.02, turn=[0, dice.uniform(-6, 6), 0]),)], merge=True)
    PROPS["rome_street_pots"] = prop([*pot_plant(0, 0, 0, "red", 1.7, 61), *pot_plant(0.42, 0, 0.1, "green", 1.3, 62), hit(0.7, 0.4, 0.4, 0.2, 0, 0.05)], merge=True)
    PROPS["rome_street_crates"] = prop([hit(0.86, 0.36, 0.44, 0, 0, 0), hit(0.5, 0.34, 0.4, 0.05, 0.36, 0), *cabbages(0.02, 0.6, 0)], models=[model("wooden_crate_01", only=["wooden_crate_01"]), model("wooden_crate_01", 0.02, 0.33, 0, 8, 0.8, only=["wooden_crate_01"])], merge=True)
    PROPS["rome_street_overhead"] = prop(overhead(), merge=True)
    PROPS["rome_street_lean_to"] = prop([*[s(0.12, 2.2, 0.12, x, 0, 2.2, BEAM) for x in (-1.6, 1.6)], b(3.5, 0.12, 0.12, 0, 2.2, 2.2, BEAM), *[b(0.08, 0.08, 2.4, x, 2.42, 1.15, BEAM, turn=[8, 0, 0]) for x in (-1.5, -0.5, 0.5, 1.5)], *tile_roof(3.6, 2.5, 0.42, 0, 2.9, 0),
        *[b(dice.uniform(0.2, 0.4), 0.004, 0.012, dice.uniform(-1.6, 1.6), 0.002 + 0.002 * (i % 4), dice.uniform(0.1, 2.0), STRAW, turn=[0, dice.uniform(0, 180), 0]) for i in range(130)], b(0.95, 0.42, 0.5, -1.05, 0, 0.35, STRAW, r=0.06, solid=True), b(0.9, 0.4, 0.46, -1.0, 0.42, 0.33, "#a88c50 r0.95", r=0.06)], merge=True)


def lathe_foot():
    """The iron foot under the shoe."""
    return [b(0.2, 0.014, 0.05, 0, 0.885, 0, IRON, r=0.006)]


def lasts(x, y, z):
    """A pair of wooden feet."""
    return [p for side in (-0.05, 0.05) for p in (b(0.075, 0.07, 0.24, x + side, y, z, "#b98a4a r0.6", r=0.032), b(0.06, 0.13, 0.09, x + side, y + 0.02, z - 0.07, "#b98a4a r0.6", r=0.026))]


def hide(x, y, z, w, h, mat, seed):
    r = random.Random(seed + 70)
    left = [[-w / 2 + r.uniform(-0.03, 0.05), -h * i / 6] for i in range(7)]
    right = [[w / 2 - r.uniform(-0.03, 0.05), -h * i / 6] for i in range(7)]
    left[5][0] -= 0.05; right[5][0] += 0.05
    pts = [[p[0], p[1] + h] for p in left] + [[0, h * 0.09]] + [[p[0], p[1] + h] for p in reversed(right)]
    return [prism(pts, 0.01, x, y - h, z, mat), b(w * 0.92, 0.03, 0.06, x, y - 0.015, z, mat, r=0.012)]


def cup_(x, y, z):
    return [lathe([[0, 0], [0.028, 0], [0.024, 0.012], [0.038, 0.035], [0.042, 0.085], [0.037, 0.085], [0.03, 0.03], [0, 0.02]], x, y, z, CLAY, sides=12)]


def counter():
    top, w, d = 0.95, 3.2, 0.74
    parts = [s(w, top - 0.05, d - 0.08, 0, 0, 0, "#8a3a2c r0.85"), b(w, 0.2, d - 0.04, 0, 0, 0, "#6b5f4e r0.95")]
    holes = [(-1.15, 0.16), (-0.45, 0.13), (0.25, 0.13)]
    # A top of odd bits of marble, with round mouths in it.
    r, x = random.Random(5), -w / 2
    while x < w / 2 - 0.01:
        long = min(r.uniform(0.18, 0.34), w / 2 - x)
        for z, deep in ((-d / 4, d / 2), (d / 4, d / 2)):
            parts.append(b(long - 0.006, 0.05, deep - 0.006, x + long / 2, top - 0.05, z, r.choice(["#d9d0bd r0.35", "#bfb39c r0.4", "#8e9a8a r0.35", "#b88d7a r0.4", "#9a958c r0.35", "#e2dac8 r0.35"])))
        x += long
    parts.append(hit(w, 0.05, d, 0, top - 0.05, 0))
    for (x, rad), fill in zip(holes, ("#7a4a20 r0.3", "#3c0a14 r0.12", "#4a4a24 r0.35")):
        parts += [lathe([[rad, 0], [rad + 0.05, 0.0], [rad + 0.055, 0.016], [rad + 0.02, 0.03], [rad, 0.022]], x, top - 0.002, 0, CLAY, sides=26), cyl(rad * 2.02, 0.003, x, top + 0.004, 0, fill)]
    parts += [sph(0.024, 0.02, 0.028, 0.25 + math.cos(i * 2.4) * 0.11 * math.sqrt(i / 30), top + 0.001, math.sin(i * 2.4) * 0.11 * math.sqrt(i / 30), ["#3a3b1c r0.3", "#5b6128 r0.3", "#2a1a22 r0.3"][i % 3], sides=7) for i in range(30)]
    for i in range(3): # Painted panels, seen from the street.
        parts += [b(0.86, 0.5, 0.012, -1.02 + 1.02 * i, 0.3, d / 2 - 0.036, ["#c9a25c r0.85", "#5f2219 r0.8", "#c9a25c r0.85"][i]), b(0.8, 0.44, 0.014, -1.02 + 1.02 * i, 0.33, d / 2 - 0.035, ["#7d3226 r0.85", "#c9a25c r0.85", "#7d3226 r0.85"][i])]
    parts += [*painted_jug(-1.02, 0.36, d / 2 - 0.026), *painted_fish(0, 0.5, d / 2 - 0.026), *painted_jug(1.02, 0.36, d / 2 - 0.026)]
    # The washing tub at the end
    parts += [lathe([[0, 0], [0.13, 0], [0.18, 0.1], [0.165, 0.1], [0.12, 0.015], [0, 0.015]], 1.32, top, 0, WOOD, sides=20), cyl(0.31, 0.003, 1.32, top + 0.07, 0, "#7f8f92 r0.08"), lathe([[0, 0], [0.05, 0], [0.09, 0.03], [0.085, 0.035], [0, 0.012]], 1.36, top + 0.055, 0.02, CLAY, sides=14, turn=[24, 0, 10])]
    return parts


def painted_jug(x, y, z):
    return [prism([[-0.05, 0], [0.05, 0], [0.1, 0.13], [0.09, 0.2], [0.035, 0.26], [0.05, 0.33], [-0.05, 0.33], [-0.035, 0.26], [-0.09, 0.2], [-0.1, 0.13]], 0.004, x, y, z, "#e0cda0 r0.85")]


def painted_fish(x, y, z):
    pts = [[-0.24 + 0.4 * i / 10, 0.09 + 0.075 * math.sin(math.pi * i / 10)] for i in range(11)] + [[0.26, 0.16], [0.23, 0.09], [0.26, 0.02]] + [[0.16 - 0.4 * i / 10, 0.09 - 0.065 * math.sin(math.pi * i / 10)] for i in range(1, 10)]
    return [prism(pts, 0.004, x, y - 0.06, z, "#33464a r0.85"), sph(0.02, 0.02, 0.006, x - 0.17, y + 0.03, z + 0.002, "#e0cda0 r0.85", sides=8)]


def hearth():
    """A raised brick hearth with a pot on a trivet, and shelves of goods beside it. The pot is at x -0.35."""
    parts = [s(2.6, 0.72, 0.7, 0, 0, -0.02, "#8a4a38 r0.95"), s(2.66, 0.08, 0.78, 0, 0.72, 0.0, "#a59a84 r0.9", r=0.012), hit(0.5, 0.42, 0.5, -0.35, 0.8, 0.1)]
    r = random.Random(9)
    for k in range(8):
        for i in range(12):
            parts.append(b(0.205, 0.075, 0.01, -1.19 + 0.216 * i + (0.05 if k % 2 else -0.05) , 0.02 + 0.087 * k, 0.335, r.choice([BRICK, "#7d3f2c r0.9", "#9c5a3e r0.9"])))
    for x in (-0.9, 0.5): # Two arches for firewood
        parts += [prism([[-0.24, 0], [0.24, 0], *[[0.24 * math.cos(math.pi * i / 10), 0.28 + 0.2 * math.sin(math.pi * i / 10)] for i in range(11)]], 0.03, x, 0.05, 0.335, DARK), *[cyl(0.075, 0.1, x - 0.14 + 0.09 * i, 0.03 + (0.07 if i % 2 else 0), 0.35, ["#5f4429 r0.9", "#73542f r0.9"][i % 2], turn=[90, 0, 0]) for i in range(4)]]
    parts += [sph(0.5, 0.07, 0.4, -0.35, 0.78, 0.12, "#ff5a1c g1.4", sides=14), *[cyl(0.05, 0.34, -0.35 + 0.1 * math.cos(a), 0.66, 0.12 + 0.1 * math.sin(a), "#2c211b r1", turn=[80, math.degrees(a), 0]) for a in (0.3, 1.7, 2.9, 4.4)]]
    parts += [tube([[0.24 * math.cos(a), 0.0, 0.24 * math.sin(a)], [0.2 * math.cos(a), 0.2, 0.2 * math.sin(a)]], 0.012, IRON, x=-0.35, y=0.8, z=0.12, sides=6) for a in (0.6, 2.7, 4.8)]
    parts += [lathe([[0, 0], [0.16, 0.01], [0.25, 0.1], [0.25, 0.2], [0.22, 0.25], [0.245, 0.27], [0.225, 0.27], [0.2, 0.24], [0, 0.2]], -0.35, 0.98, 0.12, "#4a3f36 r0.55 m0.5", sides=28), *[tube([[0.24 * i, 0.22, 0], [0.31 * i, 0.24, 0], [0.31 * i, 0.16, 0], [0.24 * i, 0.15, 0]], 0.01, IRON, x=-0.35, y=0.98, z=0.12) for i in (-1, 1)]]
    # Goods, in two rows of three on stepped shelves
    parts += [s(1.0, 0.2, 0.3, 0.72, 0.8, -0.02, WOOD), s(1.0, 0.04, 0.24, 0.72, 1.38, -0.1, WOOD), *[b(0.04, 0.62, 0.22, x, 0.8, -0.12, WOOD) for x in (0.22, 1.22)]]
    parts += basket(0.42, 1.0, 0.0, 0.11, 0.1) + [sph(0.075, 0.08, 0.075, 0.42 + 0.05 * math.cos(i * 1.6), 1.07 + 0.03 * (i > 3), 0.05 * math.sin(i * 1.6), "#c08a4a r0.4", sides=10) for i in range(5)]
    parts += [lathe([[0, 0], [0.06, 0], [0.11, 0.07], [0.1, 0.07], [0, 0.05]], 0.72, 1.0, 0.0, CLAY, sides=16), sph(0.17, 0.05, 0.17, 0.72, 1.035, 0.0, "#8c5a2c r0.7", sides=12)]
    parts += [lathe([[0, 0], [0.07, 0], [0.12, 0.03], [0.11, 0.035], [0, 0.015]], 1.02, 1.0, 0.0, "#8d4630 r0.45", sides=16), *[tube([[-0.07, 0, 0], [0, 0.012, 0.02 * (i - 1)], [0.07, 0, 0]], 0.02, "#7a3222 r0.4", x=1.02, y=1.045 + 0.01 * i, z=-0.03 + 0.035 * i) for i in range(3)]]
    parts += [*jar(0.42, 1.42, -0.1, 0.06, 0.2, "#4a3a2c r0.5"), *jar(0.72, 1.42, -0.1, 0.075, 0.16, "#c98a2c r0.35"), lathe([[0, 0], [0.05, 0], [0.075, 0.05], [0.068, 0.05], [0, 0.03]], 1.02, 1.42, -0.1, CLAY, sides=14), sph(0.11, 0.04, 0.11, 1.02, 1.445, -0.1, "#221c18 r0.8", sides=10)]
    # A plaster hood
    parts += [prism([[-0.75, 0], [0.75, 0], [0.3, 0.95], [-0.3, 0.95]], 0.62, -0.35, 2.0, -0.02, "#c9b48c r0.95"), b(1.6, 0.09, 0.7, -0.35, 1.94, -0.02, BEAM), *[tube([[0, 0, 0], [0, -0.16, 0]], 0.006, IRON, x=x, y=1.94, z=0.3, sides=5) for x in (-0.95, -0.75, 0.05)],
              lathe([[0, 0], [0.09, 0.0], [0.1, 0.05], [0.09, 0.05], [0, 0.01]], -0.95, 1.7, 0.32, BRONZE, sides=16, turn=[80, 0, 0]), lathe([[0, 0], [0.07, 0.0], [0.08, 0.05], [0.07, 0.05], [0, 0.01]], -0.75, 1.72, 0.32, BRONZE, sides=16, turn=[80, 0, 0])]
    return parts


def oven():
    """A big domed bread oven with its mouth toward +Z. Its floor is at 0.98."""
    parts = [s(1.9, 0.9, 1.4, 0, 0, -0.1, "#8a4a38 r0.95"), s(2.0, 0.08, 1.5, 0, 0.9, -0.08, "#a59a84 r0.9", r=0.012)]
    r = random.Random(12)
    for k in range(10):
        for i in range(9):
            parts.append(b(0.2, 0.075, 0.01, -0.84 + 0.21 * i + (0.045 if k % 2 else -0.045), 0.02 + 0.087 * k, 0.605, r.choice([BRICK, "#7d3f2c r0.9", "#9c5a3e r0.9"])))
    parts += [prism([[-0.3, 0], [0.3, 0], *[[0.3 * math.cos(math.pi * i / 10), 0.34 + 0.2 * math.sin(math.pi * i / 10)] for i in range(11)]], 0.03, 0, 0.12, 0.61, DARK), *[cyl(0.09, 0.12, -0.2 + 0.1 * (i % 5), 0.09 + 0.08 * (i // 5), 0.63, ["#5f4429 r0.9", "#73542f r0.9", "#50381f r0.9"][i % 3], turn=[90, 0, 0]) for i in range(9)]]
    # The dome: slices with the mouth cut from the front one
    mouth = [[0.36 * math.cos(math.pi * i / 12), 0.2 + 0.3 * math.sin(math.pi * i / 12)] for i in range(13)]
    for i, (z, half, tall) in enumerate(((0.45, 0.64, 0.8), (0.33, 0.73, 0.91), (0.2, 0.8, 0.99), (0.07, 0.84, 1.04), (-0.06, 0.85, 1.06), (-0.19, 0.84, 1.05), (-0.32, 0.81, 1.01), (-0.45, 0.75, 0.94), (-0.58, 0.64, 0.82), (-0.7, 0.46, 0.62))):
        out = [[half * math.cos(math.pi * i / 18), tall * math.sin(math.pi * i / 18) ** 0.8] for i in range(19)]
        parts.append(prism([[0.36, 0]] + out + [[-0.36, 0]] + mouth[::-1] if i < 5 else out, 0.131, 0, 0.98, z, "#c7ae84 r0.95"))
    parts += [hit(1.6, 1.05, 0.9, 0, 0.98, -0.3), hit(0.42, 0.7, 0.4, -0.6, 0.98, 0.3), hit(0.42, 0.7, 0.4, 0.6, 0.98, 0.3), hit(0.8, 0.45, 0.35, 0, 1.52, 0.3)]
    parts += [b(0.72, 0.012, 0.9, 0, 0.978, 0.1, "#3a2c24 r0.95"), sph(0.3, 0.09, 0.4, -0.26, 0.97, -0.02, "#ff5a1c g1.6", sides=10), sph(0.3, 0.09, 0.4, 0.26, 0.97, -0.04, "#ff5a1c g1.6", sides=10), b(0.74, 0.56, 0.02, 0, 0.98, -0.12, "#5a2010 g0.35")]
    for i in range(9): # Bricks round the mouth
        a = math.pi * (i + 0.5) / 9
        parts.append(b(0.12, 0.16, 0.12, 0.42 * math.cos(a), 1.1 + 0.36 * math.sin(a), 0.5, [BRICK, "#9c5a3e r0.9"][i % 2], turn=[0, 0, math.degrees(math.atan2(0.3 * math.sin(a), 0.36 * math.cos(a))) - 90], r=0.01))
    parts += [*[b(0.12, 0.2, 0.12, x, 0.98, 0.5, BRICK, r=0.01) for x in (-0.43, 0.43)], lathe([[0.2, 0], [0.16, 0.5], [0.16, 0.95], [0, 0.95]], 0, 1.95, -0.3, "#b59c74 r0.95", sides=16)]
    return parts


def paper_(x, y, z, a, mat="#e4d6b2 r0.95", w=0.2, h=0.27, tilt=0):
    return b(w, 0.002, h, x, y, z, mat, turn=[tilt, a, 0])


def papers():
    """Everywhere on the floor of Cinna's room, 4.4 by 5.8 m."""
    r, parts = random.Random(77), []
    shades = ["#e4d6b2 r0.95", "#d8c8a0 r0.95", "#ece2c6 r0.95", "#cdb98a r0.95"]
    for i in range(95):
        x, z = r.uniform(-2.1, 2.1), r.uniform(-2.8, 2.8)
        if x > 0.9 and 1.0 < z < 2.6 and r.random() < 0.7: # Fewer by the door.
            continue
        a, m = r.uniform(0, 360), r.choice(shades)
        parts.append(paper_(x, 0.002 + 0.0007 * (i % 9), z, a, m))
        if i % 2: # A few lines of ink
            c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a))
            for k in range(6):
                d = -0.1 + 0.032 * k
                parts.append(b(r.uniform(0.08, 0.15), 0.001, 0.005, x + s_ * d, 0.0045 + 0.0007 * (i % 9), z + c * d, INK, turn=[0, a, 0]))
    for i in range(26):
        x, z, k = r.uniform(-2.0, 1.9), r.choice([r.uniform(-2.7, -0.6), r.uniform(-2.7, 2.7)]), r.uniform(0.05, 0.085)
        parts += [b(k, k * 0.85, k, x, 0, z, r.choice(shades), turn=[r.uniform(0, 60), r.uniform(0, 90), r.uniform(0, 60)], shape="sphere", sides=5)]
    for x, z, n in ((-1.75, 0.75, 16), (-1.4, 2.35, 24), (1.8, -0.35, 20)):
        parts += [paper_(x + r.uniform(-0.02, 0.02), 0.012 * i, z + r.uniform(-0.02, 0.02), r.uniform(-14, 14), shades[i % 4], h=0.28) for i in range(n)]
        parts += [b(0.2, 0.012 * n, 0.27, x, 0, z, "#d0c098 r0.95")]
    return parts


def pinned():
    """Drafts on a wall 2.4 m wide, with a string of lines joining them."""
    r, parts = random.Random(78), []
    for i in range(21):
        x, y = -1.05 + 0.35 * (i % 7) + r.uniform(-0.05, 0.05), 1.05 + 0.42 * (i // 7) + r.uniform(-0.06, 0.06)
        a, m = r.uniform(-9, 9), r.choice(["#e4d6b2 r0.95", "#d8c8a0 r0.95", "#ece2c6 r0.95"])
        parts += [b(0.2, 0.27, 0.002, x, y, 0.004 + 0.0012 * (i % 4), m, turn=[r.uniform(0, 3), 0, a]), sph(0.014, 0.014, 0.01, x, y + 0.24, 0.012, WAX, sides=6)]
        parts += [b(r.uniform(0.08, 0.15), 0.005, 0.001, x + math.sin(math.radians(-a)) * (0.135 - 0.03 * k - 0.05), y + 0.21 - 0.03 * k, 0.0085 + 0.0004 * (i % 4), "#a5281f r0.9" if r.random() < 0.12 else INK, turn=[0, 0, a]) for k in range(6)]
    return parts


def heap(x, y, seed):
    r = random.Random(seed + 90)
    return [p for i in range(9) for p in (cyl(0.055, 0.27, x - 0.2 + 0.1 * (i % 5) + (0.05 if i > 4 else 0), y - 0.11 + (0.05 if i > 4 else 0), 0.16, r.choice(["#dccba0 r0.95", "#e6d9b4 r0.95", "#c4ad7a r0.95", "#7c2f25 r0.8"]), turn=[90, 0, 0]),)]


def fountain():
    """A square trough of old stone with a lion's head on a post. The street goes round it."""
    stone, worn = "#9b917f r0.92", "#aba08b r0.85"
    parts = [s(1.5, 0.12, 1.24, 0, 0, 0.22, stone, r=0.03), *[s(0.16, 0.56, 1.0, x, 0.1, 0.22, worn, r=0.03) for x in (-0.6, 0.6)], *[s(1.36, 0.56, 0.16, 0, 0.1, z, worn, r=0.03) for z in (-0.2, 0.64)], b(1.1, 0.02, 0.8, 0, 0.12, 0.22, "#4a4f48 r0.9"), b(1.06, 0.004, 0.72, 0, 0.5, 0.22, "#4f6a70 r0.04"),
             s(0.52, 1.5, 0.24, 0, 0, -0.34, stone, r=0.025), b(0.66, 0.1, 0.36, 0, 1.46, -0.34, worn, r=0.02), prism([[-0.3, 0], [0.3, 0], [0, 0.16]], 0.3, 0, 1.56, -0.34, worn), tube([[0, 0.98, -0.12], [0, 0.985, 0.0]], 0.017, BRONZE)]
    parts += [b(0.18, 0.12, 0.004, dice.uniform(-0.5, 0.5), dice.uniform(0.1, 0.4), 0.722, "#5d6b45 r0.95", turn=[0, 0, dice.uniform(0, 90)], shape="sphere", sides=8) for _ in range(9)]
    return parts + [b(0.5, 0.06, 0.14, x, 0.655, 0.64, worn, r=0.025) for x in (-0.36, 0.36)]


def cart():
    """A two-wheeled handcart with jars in straw."""
    parts = [s(1.5, 0.05, 0.86, 0, 0.62, 0, WOOD), *[b(1.5, 0.2, 0.035, 0, 0.67, z, WOOD) for z in (-0.42, 0.42)], b(0.035, 0.2, 0.86, -0.74, 0.67, 0, WOOD), *[tube([[0.6, 0.63, 0], [1.5, 0.5, 0], [1.75, 0.46, 0]], 0.028, WOOD, z=z) for z in (-0.36, 0.36)], b(0.05, 0.5, 0.05, 1.5, 0, 0.36, WOOD), b(0.05, 0.5, 0.05, 1.5, 0, -0.36, WOOD), b(1.35, 0.1, 0.78, -0.02, 0.66, 0, STRAW, r=0.03),
             hit(1.0, 0.6, 0.86, -0.1, 0, 0)]
    for z in (-0.52, 0.52):
        parts += [lathe([[0.36, 0], [0.42, 0.0], [0.42, 0.05], [0.36, 0.05]], -0.12, 0.395, z, DARKWOOD, sides=26, turn=[90, 0, 0]), cyl(0.13, 0.12, -0.12, 0.36, z, DARKWOOD, turn=[90, 0, 0]), *[b(0.035, 0.74, 0.03, -0.12, 0.05, z, WOOD, turn=[0, 0, 30 * k]) for k in range(6)]]
    for i, x in enumerate((-0.52, -0.12, 0.28)):
        parts += [lathe([[0, 0], [0.05, 0.02], [0.13, 0.2], [0.14, 0.32], [0.06, 0.44], [0.05, 0.56], [0.07, 0.58], [0, 0.57]], x, 0.72, 0.12 - 0.2 * (i % 2), [CLAY, "#b98b5c r0.85", "#8d4630 r0.6"][i], sides=16, turn=[8, 0, -6 + 8 * i])]
    return parts


def cabbages(x, y, z):
    return [q for i in range(5) for q in (sph(0.2, 0.17, 0.2, x - 0.16 + 0.16 * (i % 3), y + 0.04 * (i // 3), z - 0.06 + 0.13 * (i // 3), ["#6d8a4c r0.7", "#7d9a5a r0.7", "#5d7a44 r0.7"][i % 3], sides=9),)]


def overhead():
    """Lines of washing high across the street, out of reach. Laid from x -1.9 to 1.9."""
    parts = [tube([[-1.95, 0.1, 0], [-0.9, 0.02, 0], [0, 0, 0], [0.9, 0.02, 0], [1.95, 0.1, 0]], 0.006, "#b79a5c r0.95")]
    for x, w, h, m in ((-1.35, 0.5, 0.62, LINEN), (-0.7, 0.6, 0.5, "#b7a27a r0.95"), (0.05, 0.62, 0.72, "#d9cba8 r0.95"), (0.75, 0.4, 0.5, "#8f9aa0 r0.95"), (1.35, 0.5, 0.6, "#cbbb94 r0.95")):
        n = 8
        parts += [b(w / n + 0.004, h, 0.006, x - w / 2 + w * (i + 0.5) / n, 0.02 - h, 0.018 * math.sin(i * 2.1 + x), m, turn=[0, 28 * math.cos(i * 2.1 + x), 0]) for i in range(n)]
        parts += [b(0.014, 0.07, 0.022, x + side * w * 0.4, -0.01, 0, WOOD) for side in (-1, 1)]
    return parts


# --- Where everything stands

def place():
    PROPS.clear(); FRONTS.clear()
    furniture()
    fronts()
    props = list(FRONTS)
    # The cobbler's shop
    props += [
        P("street_cobbler", "rome_street_bench", -14.92, 6.7, -90), P("street_cobbler_sill", "rome_street_sill", -14.4, 6.7, 90),
        P("street_shoe_rack", "rome_street_shoe_rack", -17.2, 8.33, 180, rail=[0.1, 1.72, 5.61], rail_yaw=180), P("street_shoe_rail", "rome_street_rail", -17.3, 2.71, 0, 1.72),
        P("street_hides", "rome_street_hides", -19.84, 5.0, 90), P("street_cobbler_table", "rome_street_cobbler_table", -19.4, 7.3, 90), P("street_apron", "rome_street_apron", -15.45, 2.71, 0),
        P("street_cobbler_stool", "rome_stool", -18.7, 7.3, 90), P("street_cobbler_lamp", "rome_oil_lamp", -19.45, 7.35, 60, 0.75), P("street_cobbler_brazier", "rome_brazier", -19.2, 3.5), P("street_cobbler_stand", "rome_lamp_stand", -15.2, 5.0),
        P("street_ledger", "document", -19.35, 6.95, 90, 0.752, text="rome_street/ledger"), torch("street_cobbler_torch", -15.7, 8.49, 180),
    ]
    # The cookshop
    props += [
        P("street_counter", "rome_street_counter", -13.4, 10.8, 90), P("street_hearth", "rome_street_hearth", -17.1, 9.06, 0), P("street_cook_shelves", "rome_street_cook_shelves", -14.75, 8.71, 0), P("street_sausages", "rome_street_sausages", -15.1, 11.6, 90, 2.5),
        P("street_cook_table_1", "rome_table", -18.7, 11.9, 90), P("street_cook_table_2", "rome_table", -16.6, 14.1, 0), P("street_cook_shrine", "rome_street_shrine", -19.84, 10.2, 90, 1.4),
        *[P(f"street_cook_stool_{i}", "rome_stool", x, z, yaw) for i, (x, z, yaw) in enumerate(((-19.35, 11.6, 90), (-19.35, 12.3, 90), (-18.05, 11.6, -90), (-18.05, 12.3, -90), (-17.0, 13.45, 0), (-16.2, 13.45, 0)))],
        P("street_cook_lamp_1", "rome_oil_lamp", -18.7, 11.95, 20, 0.76), P("street_cook_lamp_2", "rome_oil_lamp", -16.6, 14.15, 160, 0.76), P("street_cook_amphora_1", "rome_amphora", -19.5, 14.5), P("street_cook_amphora_2", "rome_amphora", -19.05, 14.6, 40), P("street_cook_amphora_3", "rome_amphora", -19.55, 14.05, 80),
        torch("street_cook_torch_1", -19.84, 13.4, 90), torch("street_cook_torch_2", -14.5, 14.84, 180), P("street_shrine_lamp", "rome_oil_lamp", -19.75, 10.12, 90, 1.47),
        P("street_cat", "rome_street_cat", -13.4, 10.02, 0, 0.0),
    ]
    # The bakery
    props += [
        P("street_oven", "rome_street_oven", -19.05, 0.8, 90), P("street_dough", "rome_street_dough_table", -17.3, -2.93, 0), P("street_mill", "rome_street_mill", -19.1, -2.5), P("street_hatch", "rome_street_hatch", -15.4, 0.6, 90),
        P("street_bread_shelf", "rome_street_bread_shelf", -16.9, 2.49, 180), P("street_sacks", "rome_street_sacks", -19.4, 2.1, 90), P("street_peel", "rome_street_peel", -18.55, 2.44, 180), P("street_baker_note", "document", -16.35, -3.285, 0, 1.55, text="rome_street/baker", standing=True),
        torch("street_baker_torch", -17.6, -3.29, 0),
    ]
    # Cinna's room
    props += [
        P("street_door", "rome_street_door", -13.0, -5.0, -90), P("street_verse", "rome_street_desk", -13.45, -7.7, -90), P("street_poet_stool", "rome_stool", -14.9, -8.75, 20), P("street_bed", "rome_street_bed", -16.45, -8.85, 0), P("street_feast", "rome_street_feast", -15.9, -4.7, 180),
        P("street_papers", "rome_street_papers", -15.3, -6.4, 0), P("street_pinned", "rome_street_pinned", -17.49, -6.4, 90), P("street_scrolls", "rome_street_scrolls", -14.2, -9.29, 0), P("street_rhymes", "document", -13.5, -8.2, -70, 0.785, text="rome_street/rhymes"),
        P("street_publisher", "document", -16.6, -4.65, 165, 0.762, text="rome_street/publisher"), P("street_poet_lamp", "rome_oil_lamp", -13.3, -7.25, -100, 0.772), P("street_poet_lamp_2", "rome_oil_lamp", -15.25, -4.75, 180, 0.762), P("street_poet_stand", "rome_lamp_stand", -17.15, -7.75),
    ]
    # The barber's
    props += [P("street_barber", "rome_street_barber", -9.35, 6.3, -90), P("street_barber_prices", "document", -8.11, 5.7, -90, 1.6, text="rome_street/barber", standing=True), P("street_barber_lamp", "rome_oil_lamp", -8.35, 7.0, -90, 0.92), torch("street_barber_torch", -9.0, 7.59, 180)]
    # The street, from south to north
    props += [
        P("street_bones", "rome_street_step", -11.03, 14.0, -90), P("street_end_pots", "rome_street_pots", -9.9, 12.62, 180), P("street_crates", "rome_street_crates", -11.0, 9.2, 90),
        torch("street_torch_cook", -13.29, 12.65, 90), torch("street_torch_end", -10.71, 13.2, -90), P("street_overhead_1", "rome_street_overhead", -12.0, 9.3, 0, 3.25),
        P("street_board", "rome_street_board", -10.7, 8.75, -90), P("street_notice_1", "document", -10.745, 9.13, -90, 1.68, text="rome_street/holiday", standing=True), P("street_notice_2", "document", -10.745, 8.72, -90, 1.66, text="rome_street/triumph", standing=True), P("street_notice_3", "document", -10.745, 8.33, -90, 1.82, text="rome_street/lost", standing=True), P("street_notice_4", "document", -10.745, 8.33, -90, 1.5, text="rome_street/room", standing=True),
        P("street_stones_1", "rome_street_stones", -12.5, 5.0, 0), P("street_middle_bench", "rome_bench", -11.3, 2.0, 180),
        P("street_overhead_2", "rome_street_overhead", -12.5, 4.7, 0, 3.25), torch("street_torch_cobbler", -14.29, 4.72, 90), torch("street_torch_barber", -10.71, 7.6, -90),
        P("street_fountain", "rome_street_fountain", -12.6, -1.0, 0), P("street_image_1", "rome_street_image", -9.62, -1.9, -90), P("street_piazza_pots", "rome_street_pots", -14.95, -3.0, 0), torch("street_torch_baker", -15.29, -1.3, 90), torch("street_torch_east", -9.31, 0.3, -90),
        P("street_amphora_1", "rome_amphora", -15.0, 2.15, 30), P("street_amphora_2", "rome_amphora", -14.72, 1.95, 70),
        P("street_arch", "rome_street_arch", -11.7, -6.3, 0), P("street_stones_2", "rome_street_stones", -11.7, -3.0, 0), torch("street_torch_poet", -12.89, -5.85, 90), torch("street_torch_neck", -10.51, -5.75, -90),
        P("street_image_2", "rome_street_image", -18.6, -9.85, 180), P("street_washing", "rome_street_washing", -14.4, -11.7, 0), P("street_painter", "rome_street_painter", -14.0, -14.84, 0), P("street_lean_to", "rome_street_lean_to", -18.1, -14.84, 0), P("street_cart", "rome_street_cart", -17.9, -13.8, 0),
        P("street_court_bench", "rome_bench", -8.5, -12.4, -90), P("street_court_bench_2", "rome_bench", -15.6, -9.95, 180), P("street_court_pots", "rome_street_pots", -9.0, -14.4, 0), torch("street_torch_court_1", -15.8, -14.84, 0), torch("street_torch_court_2", -17.3, -9.51, 180), torch("street_torch_bend", -8.11, -10.4, -90),
        P("street_court_amphora", "rome_amphora", -8.5, -10.9, 10),
    ]
    g = lambda id, x, z, y=2.2, e=0.9, r=5.5, c=FIRE: glow("street_glow_" + id, x, z, y, e, r, c)
    lights = [g("cobbler_window", -15.6, 6.7, 2.4, 0.8), g("cobbler_rack", -16.8, 7.2, 2.3, 0.9), g("cobbler_fire", -18.9, 3.9, 1.6, 0.8, 4.5), g("cobbler_rail", -16.6, 3.9, 2.2, 0.5, 4),
              g("cook_counter", -14.6, 10.8, 2.5, 0.8), g("cook_hearth", -17.4, 10.0, 1.7, 1.0, 5), g("cook_tables", -18.6, 13.0, 2.2, 0.8), g("cook_south", -15.4, 14.0, 2.2, 0.7, 4.5),
              g("oven", -17.8, 0.8, 1.5, 1.1, 5, "#ff9248"), g("baker_table", -17.2, -2.2, 2.2, 0.8, 4.5), g("baker_hatch", -16.0, 0.7, 2.4, 0.5, 4), g("poet_desk", -14.0, -7.6, 1.7, 0.7, 4.5), g("poet_table", -15.6, -4.9, 1.6, 0.6, 4), g("poet_bed", -16.7, -7.4, 1.8, 0.6, 4),
              g("barber", -9.2, 6.6, 2.3, 0.8, 4.5), g("end", -11.3, 13.4, 2.3, 0.7), g("cook_street", -12.7, 12.2, 2.3, 0.8), g("board", -11.4, 8.2, 2.3, 0.7), g("cobbler_street", -13.6, 4.9, 2.3, 0.8), g("piazza_west", -14.6, -1.2, 2.3, 0.8), g("piazza_east", -9.9, 0.2, 2.3, 0.8),
              g("neck", -11.7, -4.8, 2.3, 0.8, 5), g("bend", -9.0, -10.2, 2.3, 0.7), g("court_north", -14.6, -13.7, 2.3, 0.9), g("court_west", -17.2, -10.3, 2.3, 0.8), g("lean_to", -17.4, -13.2, 1.9, 0.35, 4)]
    return {"rooms": rooms(), "walls": walls(), "props": props, "lights": lights}


def view(name, x, z, yaw, pitch=0, y=1.67, **k):
    return {"name": name, "level": 31, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}


def using(name, node, **k):
    return {"name": name, "level": 31, "at": [-12, 1.67, 8], "yaw": 0, "pitch": 0, "station": f"Generated/Props/{node}/Station", "use": True, **k}


VIEWS = [
    view("entry_south", -8.8, 11.5, 80, 2), view("south_to_north", -12.2, 11.5, -8, 4), view("dead_end", -12.2, 10.4, 180, 0), view("middle", -12.6, 8.4, 5, 4), view("cobbler_out", -11.4, 6.0, 80, 3), view("barber", -12.6, 6.3, -90, 0),
    view("board", -12.2, 8.75, -90, 3), view("piazza", -11.4, 3.6, 12, 0), view("piazza_back", -11.5, -2.8, 170, 2), view("neck", -11.8, -2.6, 5, 2), view("court", -9.0, -9.9, 60, 2), view("court_back", -18.9, -12.2, -80, 0), view("court_north", -13.4, -10.4, 0, 0),
    view("cobbler_in", -18.6, 3.4, -140, -8), view("cobbler_rack", -17.2, 5.4, 180, -10), view("cobbler_rail", -17.3, 5.6, 0, 0), view("cook_in", -14.6, 13.6, 60, -5), view("cook_back", -18.9, 14.0, -40, -8), view("cook_counter", -12.4, 10.9, 90, -30), view("cook_hearth", -16.9, 10.6, 5, -16),
    view("baker_in", -15.9, -2.2, 60, -8), view("baker_oven", -17.2, 0.8, 90, -14), view("poet_in", -13.7, -5.0, 60, -10), view("door_in", -14.6, -5.3, -90, 0), view("oven_close", -17.9, 0.8, 90, -22), view("poet_back", -17.0, -6.2, -110, -8), view("fountain", -12.6, 0.9, 0, -14), view("bones", -12.1, 14.0, -90, -35), view("image", -10.9, -1.9, -90, -8), view("cat", -14.3, 10.1, -90, -40),
    using("cobbler_use", "StreetCobbler"), using("verse_use", "StreetVerse"), using("bones_use", "StreetBones"), using("dough_use", "StreetDough"), using("painter_use", "StreetPainter"),
]
