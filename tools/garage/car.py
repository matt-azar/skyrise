"""The shapes a car is made of, for cars.py.

A car faces +Z and stands on y = 0, so its driver sits on the +X side. Every car is a
loft of cross-sections with a cabin on top. cars.py holds their measurements.
"""
from pathlib import Path

import numpy as np
from scipy.interpolate import PchipInterpolator

from mesh import Mesh, mat

ROOT = Path(__file__).resolve().parents[2]
PAINT = mat("#ffffff", 0.32, 0.25, slot="paint")
SECOND = mat("#ffffff", 0.36, 0.2, slot="second")
CHROME = mat("#c9ccd0", 0.16, 1.0)
STEEL = mat("#8b8d90", 0.42, 0.9)
BLACK = mat("#0c0c0d", 0.7)
GAP = mat("#050505", 0.95)
RUBBER = mat("#17171a", 0.88)
HEAD, TAIL, STOP, TURN, DOME, BACKUP = 1, 2, 3, 4, 5, 6 # Which lamp a corner belongs to.
INSIDE = 7 # Not a lamp: out of the dust.
CLEAR = mat("#dfe6ea", 0.1, 0.35, HEAD)
RED = mat("#8e0f0c", 0.2, 0.1, TAIL)
AMBER = mat("#c86a10", 0.2, 0.1, TURN)
WHITE = mat("#e8e6dc", 0.2, 0.1, BACKUP)
GLASS = mat("#9fb4b4", 0.05)
RUST = mat("#5a2f1a", 0.95)


def curve(points):
    if np.isscalar(points): return lambda z: np.full(np.shape(z), float(points))
    p = sorted(points)
    f = PchipInterpolator([q[0] for q in p], [q[1] for q in p])
    return lambda z: f(np.clip(z, p[0][0], p[-1][0]))


def lerp(a, b, t): return np.asarray(a) * (1 - t) + np.asarray(b) * t


class Car:
    def __init__(self, name, **k):
        self.name, self.k = name, k
        self.body, self.glass = Mesh(), Mesh()
        self.back, self.front = -k["length"] / 2, k["length"] / 2
        self.half = curve(k["half"]) # Half width at its widest.
        self.low = curve(k["low"]) # Bottom edge of the sides.
        self.shoulder = curve(k["shoulder"]) # Top edge of the sides.
        self.deck = curve(k["deck"]) # Hood and trunk along the middle.
        self.side = np.array(k["side"], float) # [height 0..1, inset]
        self.wheels = k["wheels"] # [rear z, front z]
        self.radius, self.arch = k["radius"], k["arch"]
        self.cowl, self.rear_deck = k["cowl"], k["rear_deck"]
        self.rake = k.get("rake", (0.0, 0.0)) # Lean of the tail and the nose, per meter of height.
        self.body.bend = self.glass.bend = self.lean

    def lean(self, p):
        p = p.copy()
        reach = 0.55
        front = np.clip((p[:, 2] - (self.front - reach)) / reach, 0, 1) ** 1.5
        rear = np.clip(((self.back + reach) - p[:, 2]) / reach, 0, 1) ** 1.5
        p[:, 2] += (p[:, 1] - 0.62) * (front * self.rake[1] - rear * self.rake[0])
        return p

    def taper(self, z):
        """The corners at both ends are round in plan."""
        z = np.asarray(z, float)
        out = np.zeros(z.shape)
        for end, (deep, cut) in ((self.back - z, self.k.get("tail_round", (0.22, 0.07))), (z - self.front, self.k.get("nose_round", (0.25, 0.09)))):
            t = np.clip(1 + end / deep, 0, 1)
            out += cut * (1 - np.sqrt(1 - np.minimum(t, 0.999) ** 2.4))
        return out

    def x_at(self, z, y):
        """Half width of the side at a height."""
        lo, hi = float(self.low(z)), float(self.shoulder(z))
        t = np.clip((np.asarray(y, float) - lo) / (hi - lo), 0, 1)
        return float(self.half(z)) - float(self.taper(z)) - np.interp(t, self.side[:, 0], self.side[:, 1])

    def section(self, z):
        """Points up one side, cut off by the wheel arch."""
        lo, hi = float(self.low(z)), float(self.shoulder(z))
        ys = lo + self.side[:, 0] * (hi - lo)
        cut = lo
        for w in self.wheels:
            d = abs(z - w)
            if d < self.arch:
                a = self.k.get("arch_flat", 1.0)
                cut = max(cut, self.radius + self.arch * a * np.sqrt(max(1 - (d / self.arch) ** 2, 0)))
        ys = np.maximum(ys, min(cut, hi - 0.03))
        return np.array([[self.x_at(z, y), y, z] for y in ys]), cut

    def deck_y(self, z, u):
        """Height of the deck at u = 0 in the middle to 1 at the shoulder."""
        s, d = float(self.shoulder(z)), float(self.deck(z))
        crease = self.k.get("fender", 0.55)
        t = np.clip((u - crease) / (1 - crease), 0, 1)
        return d + (s - d) * t ** 1.6 - 0.012 * (u / max(crease, 0.01)) ** 2 * (u < crease) - 0.012 * (u >= crease) * (1 - t)

    def stations(self):
        z = list(np.arange(self.back, self.front, 0.17)) + [self.front, self.cowl, self.rear_deck]
        for e, s in ((self.back, 1), (self.front, -1)):
            z += [e + s * d for d in (0.0, 0.012, 0.035, 0.075, 0.13, 0.2, 0.28)]
        for w in self.wheels:
            z += [w + self.arch * np.sin(a) for a in np.linspace(-np.pi / 2, np.pi / 2, 15)]
        z += self.k.get("cuts", [])
        z = np.unique(np.round(z, 3))
        keep = [z[0]]
        for q in z[1:]:
            if q - keep[-1] > 0.008: keep.append(q)
        return np.array(keep)

    def shell(self):
        zs = self.stations()
        sides, cuts = zip(*[self.section(z) for z in zs])
        sides = np.array(sides)
        tone = self.k.get("tone_at") # Everything above this row of the side is the second color.
        flip = np.array([-1.0, 1, 1])
        for s in (sides, sides * flip):
            if tone is None:
                self.body.grid(s, PAINT)
            else:
                self.body.grid(s[:, :tone + 1], PAINT); self.body.grid(s[:, tone:], SECOND)
        # The wheel wells.
        dark = mat("#0a0a0a", 0.95)
        for w in self.wheels:
            near = [i for i, z in enumerate(zs) if abs(z - w) <= self.arch + 0.001]
            edge = sides[near, 0]
            for f in (np.ones(3), flip):
                self.body.grid(np.stack([edge * f, (edge - [0.34, 0, 0]) * f], 1), dark)
                inner = edge - [0.34, 0, 0]
                self.body.grid(np.stack([inner * f, inner * f * [1, 0, 1] + [0, 0.2, 0]], 1), dark)
                if self.k.get("arch_trim", True):
                    self.body.tube((edge + [0.004, 0, 0]) * f, 0.009, CHROME if self.k.get("chrome", True) else BLACK, sides=5)
        # Underneath.
        under = np.stack([[[-(p[0, 0] - 0.12), max(0.22, float(self.low(p[0, 2]))), p[0, 2]], [p[0, 0] - 0.12, max(0.22, float(self.low(p[0, 2]))), p[0, 2]]] for p in sides])
        self.body.grid(under, dark)
        runs = [[i for i, z in enumerate(zs)]]
        if self.k.get("open_arches"): # Nothing hangs in front of the wheels.
            runs, was = [], None
            for i, z in enumerate(zs):
                clear = all(abs(z - w) >= self.arch - 0.001 for w in self.wheels)
                if clear: runs = runs[:-1] + [runs[-1] + [i]] if was else runs + [[i]]
                was = clear
        for lip in runs:
            if len(lip) < 2: continue
            for f in (np.ones(3), flip):
                self.body.grid(np.stack([sides[lip, 0] * f, np.stack([sides[lip, 0, 0] - 0.12, np.maximum(self.low(sides[lip, 0, 2]), 0.22), sides[lip, 0, 2]], 1) * f], 1), dark)
        # Hood and trunk.
        us = np.array([1, 0.97, 0.9, 0.8, 0.7, 0.6, 0.55, 0.5, 0.35, 0.18, 0])
        def deck(select, m):
            rows = []
            for z in select:
                top = self.section(z)[0][-1, 0]
                right = [[top * u, self.deck_y(z, u), z] for u in us]
                rows.append(right + [[-p[0], p[1], p[2]] for p in right[-2::-1]])
            self.body.grid(rows, m, crease=24.0)
        hood = self.k.get("hood", PAINT)
        deck([z for z in zs if z >= self.cowl - 0.001], hood)
        if not self.k.get("bed"):
            deck([z for z in zs if z <= self.rear_deck + 0.001], self.k.get("trunk", PAINT))
        # The flat ends.
        for z, m in ((self.back, self.k.get("tail_paint", PAINT)), (self.front, PAINT)):
            s = self.section(z)[0]
            rows = [[[x, p[1], z] for x in np.linspace(-p[0], p[0], 9)] for p in s]
            top = s[-1, 0]
            if not (self.k.get("bed") and z == self.back):
                rows.append([[x, self.deck_y(z, abs(x) / top), z] for x in np.linspace(-top, top, 9)])
            self.body.grid(rows, m, crease=60.0)

    # Lines, chrome and lamps ------------------------------------------------------------

    def line_up(self, z, y0=None, y1=None, m=GAP, wide=0.008, out=0.0022):
        """A door gap up both sides at z."""
        lo = y0 if y0 is not None else float(self.low(z)) + 0.02
        hi = y1 if y1 is not None else float(self.shoulder(z)) - 0.002
        ys = np.unique(np.concatenate([np.linspace(lo, hi, 9), float(self.low(z)) + self.side[:, 0] * (float(self.shoulder(z)) - float(self.low(z)))]))
        ys = ys[(ys >= lo) & (ys <= hi)]
        for f in (1, -1):
            self.body.grid([[[f * (self.x_at(q, y) + out), y, q] for y in ys] for q in (z - wide / 2, z + wide / 2)], m)

    def line_along(self, z0, z1, y, m, tall=0.02, out=0.008, both=True, steps=22):
        """A strip along both sides. `y` is a number or [[z, y], ...]."""
        h = curve(y)
        zs = np.linspace(z0, z1, steps)
        for f in (1, -1) if both else (1,):
            rows = []
            for z in zs:
                c = float(h(z))
                rows.append([[f * (self.x_at(z, c + tall / 2) - 0.002), c + tall / 2, z], [f * (self.x_at(z, c + tall * 0.25) + out), c + tall * 0.25, z],
                             [f * (self.x_at(z, c - tall * 0.25) + out), c - tall * 0.25, z], [f * (self.x_at(z, c - tall / 2) - 0.002), c - tall / 2, z]])
            self.body.grid(rows, m, 60.0)

    def panel_side(self, z0, z1, y0, y1, m, out=0.003, steps=26):
        """A colored field on both sides, such as wood grain."""
        lo, hi = curve(y0), curve(y1)
        for f in (1, -1):
            rows = []
            for z in np.linspace(z0, z1, steps):
                ys = np.linspace(float(lo(z)), float(hi(z)), 8)
                rows.append([[f * (self.x_at(z, y) + out), y, z] for y in ys])
            self.body.grid(rows, m, 60.0)

    def deck_line(self, z, reach=0.93, m=GAP, wide=0.009):
        """A gap across a deck."""
        top = self.section(z)[0][-1, 0]
        us = np.linspace(-reach, reach, 25)
        self.body.grid([[[top * u, self.deck_y(q, abs(u)) + 0.0025, q] for u in us] for q in (z - wide / 2, z + wide / 2)], m)

    def deck_seam(self, z0, z1, u, m=GAP, wide=0.009, up=0.0025, steps=14):
        for f in (1, -1):
            rows = []
            for z in np.linspace(z0, z1, steps):
                top = self.section(z)[0][-1, 0]
                rows.append([[f * top * u + d, float(self.deck_y(z, min(abs(top * u + f * d) / top, 1))) + up, z] for d in (-wide / 2, wide / 2)])
            self.body.grid(rows, m, 60.0)

    def stripe(self, z0, z1, x0, x1, m, up=0.002, steps=24):
        """Paint on a deck."""
        rows = []
        for z in np.linspace(z0, z1, steps):
            top = self.section(z)[0][-1, 0]
            rows.append([[x, float(self.deck_y(z, min(abs(x) / top, 1))) + up, z] for x in np.linspace(x0, x1, 5)])
        self.body.grid(rows, m, 60.0)

    def bumper(self, front, y, tall=0.13, deep=0.09, out=0.08, wrap=0.5, m=CHROME, half=None, guards=(), strip=False):
        end, s = (self.front, 1) if front else (self.back, -1)
        w = (half or float(self.half(end - s * 0.3))) + 0.015
        path = []
        for x in np.linspace(-1, 1, 21):
            path.append([x * (w - 0.10), y, end + s * (out + 0.05 * (1 - x * x))])
        for side in (-1, 1): # Round the corners.
            pts = []
            for a in np.linspace(0, np.pi / 2, 7)[1:]:
                pts.append([side * (w - 0.10 + 0.115 * np.sin(a)), y, end + s * (out - 0.115 * (1 - np.cos(a)))])
            pts.append([side * (w + 0.015), y, end - s * wrap])
            path = path + pts if side == 1 else pts[::-1] + path
        # The section is a flattened D.
        prof = [(-0.5, 0.0), (-0.42, 0.55), (-0.2, 0.95), (0, 1.0), (0.2, 0.95), (0.42, 0.55), (0.5, 0.0), (0.5, -0.3)]
        p = np.array(path); rows = []
        for i in range(len(p)):
            along = p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]
            n = np.cross(along, [0, 1, 0]); n /= np.linalg.norm(n)
            if n @ (p[i] - [0, y, 0]) < 0: n = -n
            rows.append([p[i] + n * deep * q[1] * 0.5 + [0, tall * q[0], 0] for q in prof])
        self.body.grid(rows, m, 60.0)
        if strip:
            rows = []
            for i in range(len(p)):
                along = p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]
                n = np.cross(along, [0, 1, 0]); n /= np.linalg.norm(n)
                if n @ (p[i] - [0, y, 0]) < 0: n = -n
                rows.append([p[i] + n * (deep * 0.5 + o) + [0, h, 0] for h, o in ((-0.025, 0), (-0.018, 0.012), (0.018, 0.012), (0.025, 0))])
            self.body.grid(rows, RUBBER, 60.0)
        for x in guards:
            for f in (1, -1):
                self.body.box((0.07, tall + 0.1, 0.07), (f * x, y + 0.01, end + s * (out + 0.075)), m if not strip else RUBBER, 0.02)

    def lamp(self, x, y, r, front=True, m=CLEAR, out=0.012, bezel=CHROME, deep=0.05, both=True):
        z, s = (self.front, 1) if front else (self.back, -1)
        for f in (1, -1) if both and x else (1,):
            self.body.lathe([[-deep, r * 1.18], [out + 0.012, r * 1.18], [out + 0.016, r * 1.1], [out, r * 1.0]], (f * x, y, z), bezel, "z", 18, s)
            self.body.lathe([[out, r * 1.0], [out + r * 0.13, r * 0.8], [out + r * 0.22, r * 0.45], [out + r * 0.25, 0]], (f * x, y, z), m, "z", 18, s)

    def plate(self, size, at, m, bevel=0.008, both=True, front=True):
        """A block on the nose or tail. at = [x, y, how far out]."""
        z, s = (self.front, 1) if front else (self.back, -1)
        for f in (1, -1) if both and at[0] else (1,):
            self.body.box(size, (f * at[0], at[1], z + s * at[2]), m, bevel)

    def grille(self, w, h, y, bars=6, posts=0, m=CHROME, back=BLACK, frame=0.018, out=0.0, x=0.0):
        z = self.front + out
        self.body.box((w, h, 0.02), (x, y, z), back)
        for sy in (-1, 1): self.body.box((w + frame, frame, 0.05), (x, y + sy * h / 2, z + 0.01), m, 0.006)
        for sx in (-1, 1): self.body.box((frame, h + frame, 0.05), (x + sx * w / 2, y, z + 0.01), m, 0.006)
        for i in range(bars): self.body.box((w, 0.007, 0.02), (x, y - h / 2 + h * (i + 1) / (bars + 1), z + 0.016), m)
        for i in range(posts): self.body.box((0.007, h, 0.02), (x - w / 2 + w * (i + 1) / (posts + 1), y, z + 0.018), m)

    # The cabin ----------------------------------------------------------------------------

    def cabin(self):
        k, c = self.k, self.k["cabin"]
        roof = SECOND if k.get("two_tone_roof") else c.get("roof_mat", PAINT)
        wind, back = c["windshield"], c["backlight"] # Each: [z at the bottom, z at the top]
        high, edge = c["height"], c["edge"] # Of the roof in the middle and along its sides.
        wr = curve(c["roof_half"])
        bow = c.get("bow", 0.12)
        zf, zr = wind[1], back[1]
        def belt(z): # Where the side glass meets the body.
            p = self.section(z)[0][-1]
            return np.array([p[0] - c.get("inset", 0.02), float(self.shoulder(z)) - 0.004, z])
        droop = c.get("droop", (0.03, 0.03))
        def edge_y(z):
            t = np.clip((z - (zr + zf) / 2) / ((zf - zr) / 2), -1, 1)
            return edge - (droop[1] if t > 0 else droop[0]) * abs(t) ** 2.6
        def roof_at(z, u): # u from -1 to 1
            e = edge_y(z)
            crown = (high - edge) + (e - edge) * 0.35
            return [float(wr(z)) * u, e + crown * (1 - abs(u) ** 2.4), z]
        us = np.sin(np.linspace(-np.pi / 2, np.pi / 2, 19))
        def bowed(z, u, front):
            """The ends of the roof curve like the glass below them."""
            t = np.clip((z - zr) / (zf - zr), 0, 1)
            return z - bow * 0.55 * u * u * t ** 3 + bow * 0.55 * u * u * (1 - t) ** 3
        rows = []
        for z in np.linspace(zr, zf, 13):
            rows.append([[*roof_at(z, u)[:2], bowed(z, u, True)] for u in us])
        self.body.grid(rows, roof, 45.0)
        self.body.grid(np.array(rows) * [0.985, 1, 1] - [0, 0.022, 0], mat(c.get("lining", "#b5aa92"), 0.95, 0, INSIDE), 45.0) # Lining.
        front_top, back_top = np.array(rows[-1]), np.array(rows[0])
        # Windshield and rear glass, as grids between two bowed edges.
        def pane(z0, top, sign, half):
            lower = []
            for u in us:
                y = float(self.deck(z0)) + (float(self.shoulder(z0)) - float(self.deck(z0))) * abs(u) ** 3 - 0.004
                lower.append([half * u, y, z0 - sign * bow * u * u])
            lower = np.array(lower); rows = []
            for t in np.linspace(0, 1, 6):
                bulge = np.zeros(3); bulge[2] = sign * 0.035 * np.sin(np.pi * t)
                rows.append(lerp(lower, top, t) + bulge)
            return np.array(rows)
        wf = belt(wind[0] - bow)[0] * 0.985
        shield = pane(wind[0], front_top, 1, wf)
        self.glass.grid(shield, GLASS, 60.0)
        rear_half = belt(max(back[0] + bow, self.back + 0.02))[0] * c.get("rear_width", 0.97)
        rear = pane(back[0], back_top, -1, rear_half)
        if not c.get("blind_back"):
            self.glass.grid(rear, GLASS, 60.0)
        else:
            self.body.grid(rear, PAINT, 60.0)
        trim = CHROME if k.get("chrome", True) else BLACK
        for g in (shield, rear):
            self.body.tube(g[0] + [0, 0.004, 0], 0.013, trim, sides=5)
            self.body.tube(g[-1], 0.012, trim, sides=5)
            for j in (0, -1): self.body.tube(g[:, j], 0.013, trim, sides=5)
        # Sides: pillars and glass between the belt and the roof's edge.
        def along(s): # s = 0 at the windshield, 1 at the rear glass.
            lo_z = wind[0] - bow + (back[0] + bow - wind[0] + bow) * s
            hi_z = lerp(front_top[-1, 2], back_top[-1, 2], s)
            lo = belt(lo_z)
            hi = np.array([float(wr(np.clip(hi_z, zr, zf))), edge_y(hi_z), hi_z])
            if s == 0: lo[0] = wf
            if s == 1: lo[0] = rear_half
            return lo, hi
        def strip(a, b, m, mesh, out=0.0, n=8):
            r = []
            for s in np.linspace(a, b, max(2, int(abs(b - a) * 24) + 1)):
                lo, hi = along(s)
                r.append([lerp(lo, hi, t) + [out + 0.022 * np.sin(np.pi * t), 0, 0] for t in np.linspace(0, 1, n)])
            r = np.array(r)
            mesh.grid(r, m, 60.0); mesh.grid(r * [-1, 1, 1], m, 60.0)
        for a, b, what in c["sides"]:
            m, mesh = {"glass": (GLASS, self.glass), "body": (PAINT if not k.get("pillar_second") else SECOND, self.body), "black": (BLACK, self.body), "chrome": (CHROME, self.body), "roof": (roof, self.body)}[what]
            strip(a, b, m, mesh, 0.0 if what == "glass" else 0.004)
            if what != "glass":
                for s in (a, b):
                    if 0.01 < s < 0.99:
                        lo, hi = along(s)
                        pts = np.array([lerp(lo, hi, t) + [0.006 + 0.022 * np.sin(np.pi * t), 0, 0] for t in np.linspace(0, 1, 5)])
                        for f in (1, -1): self.body.tube(pts * [f, 1, 1], 0.008, trim, sides=5)
        belts = np.array([along(s)[0] for s in np.linspace(0, 1, 24)]) + [0.004, 0.006, 0]
        rails = np.array([along(s)[1] for s in np.linspace(0, 1, 16)]) + [0.006, 0.004, 0]
        for f in (1, -1):
            self.body.tube(belts * [f, 1, 1], 0.011, trim, sides=5)
            self.body.tube(rails * [f, 1, 1], 0.012, trim, sides=5)
        # Sills from the body's shoulder in to the glass.
        zs = np.linspace(back[0] + bow, wind[0] - bow, 20)
        for f in (1, -1):
            rows = []
            for z in zs:
                p = self.section(z)[0][-1]
                rows.append([[f * p[0], p[1], z], [f * (p[0] - 0.09), p[1] - 0.012, z]])
            self.body.grid(rows, PAINT)
        # The body between the glass and the decks.
        for z0, z1, h in ((wind[0] - bow - 0.02, self.cowl, wf), (self.rear_deck, back[0] + bow + 0.02, rear_half)):
            if z1 - z0 < 0.004: continue
            rows = []
            for z in np.linspace(z0, z1, 5):
                top = self.section(z)[0][-1, 0]
                rows.append([[top * u, float(self.deck_y(z, abs(u))) - 0.004, z] for u in np.linspace(-1, 1, 23)])
            self.body.grid(rows, PAINT, 24.0)
        self.along, self.belt, self.wind = along, belt, wind
        # Wipers.
        if c.get("wipers", True):
            for x in (0.08, 0.62):
                a, b = np.array(shield[0][9 + int(x * 8)]), np.array(shield[1][min(9 + int(x * 8) + 5, 18)])
                self.body.tube([a + [0, 0.012, 0.03], lerp(a, b, 0.5) + [0, 0.02, 0.03], b + [0, 0.012, 0.03]], 0.006, BLACK, sides=4)
                a, b = a * [1, 1, 1] - [0.75, 0, 0], b - [0.75, 0, 0]
                self.body.tube([a + [0, 0.014, 0.032], b + [0, 0.02, 0.034]], 0.006, BLACK, sides=4)

    def inside(self):
        """Floor, seats, doors and dashboard. Returns where the usable parts are."""
        k, c = self.k, self.k["cabin"]
        skin, seat, carpet = mat(c.get("trim", "#2a2320"), 0.55, 0, INSIDE), mat(c.get("seat", "#5a2f22"), 0.5, 0, INSIDE), mat(c.get("carpet", "#1d1a18"), 0.98, 0, INSIDE)
        BLACK, CHROME = mat("#0c0c0d", 0.6, 0, INSIDE), mat("#c9ccd0", 0.16, 1.0, INSIDE)
        dash_z = self.wind[0] - c.get("dash_back", 0.42)
        back_z = c.get("inside_back", self.rear_deck)
        wide = self.x_at(0, 0.7) - 0.07
        floor = 0.27 + c.get("raised", 0.0)
        b = self.body
        b.box((wide * 2, 0.03, self.cowl - back_z), (0, floor, (self.cowl + back_z) / 2), carpet)
        b.box((wide * 2, 0.45, 0.03), (0, floor + 0.2, self.cowl - 0.03), carpet) # Firewall.
        b.box((0.3, 0.13, self.cowl - back_z - 0.4), (0, floor + 0.05, (self.cowl + back_z) / 2), carpet, 0.05)
        belt = float(self.shoulder(0.0)) - 0.02
        for f in (1, -1): # Doors.
            rows = []
            for z in np.linspace(back_z, self.wind[0] - 0.02, 18):
                x = self.section(z)[0][-1, 0] - 0.085
                y = float(self.shoulder(z)) - 0.012
                rows.append([[f * (x - 0.0), y, z], [f * (x - 0.012), y - 0.02, z], [f * (x - 0.015), lerp(y, floor, 0.45), z], [f * (x - 0.02), lerp(y, floor, 0.46), z], [f * (x - 0.015), floor, z]])
            rows = np.array(rows)
            b.grid(rows[:, :3], seat, 60.0); b.grid(rows[:, 2:], skin, 60.0)
            x = self.section(0)[0][-1, 0] - 0.13
            zc = dash_z - 0.62
            b.box((0.07, 0.05, 0.42), (f * x, belt - 0.2, zc), skin, 0.02) # Arm rest.
            b.box((0.02, 0.02, 0.1), (f * (x + 0.01), belt - 0.1, zc + 0.24), CHROME, 0.006)
            b.lathe([[0, 0.022], [0.02, 0.022], [0.025, 0]], (f * (x + 0.02), belt - 0.26, zc + 0.3), CHROME, "x", 10, -f)
            b.tube([[f * x, belt - 0.26, zc + 0.3], [f * x, belt - 0.2, zc + 0.22]], 0.008, CHROME, sides=5)
        def bench(z, lift, tall, buckets=False, width=None):
            w = (width or wide * 2 - 0.1)
            spots = [(w / 4 + 0.05, w / 2 - 0.16), (-w / 4 - 0.05, w / 2 - 0.16)] if buckets else [(0, w)]
            lean = np.array([[1, 0, 0], [0, np.cos(0.24), np.sin(0.24)], [0, -np.sin(0.24), np.cos(0.24)]])
            for x, ww in spots:
                b.box((ww, 0.17, 0.52), (x, floor + lift, z), seat, 0.05)
                b.box((ww, 0.1, 0.44), (x, floor + lift - 0.13, z), skin, 0.02)
                b.box((ww, tall, 0.15), (x, floor + lift + tall / 2 + 0.02, z - 0.29), seat, 0.05, lean)
                n = max(int(ww / 0.11), 2)
                for i in range(1, n): # Pleats.
                    px = x - ww / 2 + ww * i / n
                    b.box((0.006, 0.004, 0.44), (px, floor + lift + 0.086, z), GAP)
                    b.box((0.006, tall - 0.12, 0.004), (px, floor + lift + tall / 2 + 0.0355, z - 0.212), GAP, turn=lean)
        front_seat = dash_z - 0.66
        bench(front_seat, c.get("seat_lift", 0.22), c.get("seat_tall", 0.52), c.get("buckets", False))
        if c.get("rear_seat") is not None:
            bench(c["rear_seat"], 0.2, 0.46, width=wide * 2 - 0.2)
            shelf = back_z
            b.box((wide * 2, 0.03, 0.4), (0, float(self.deck(self.rear_deck)) - 0.05, self.rear_deck + 0.12), skin)
        if c.get("cargo"):
            z0, z1 = c["cargo"]
            b.box((wide * 2 - 0.06, 0.04, z1 - z0), (0, floor + 0.28, (z0 + z1) / 2), carpet)
            b.box((wide * 2 - 0.06, 0.28, 0.03), (0, floor + 0.14, z1), carpet)
        # Dashboard: a padded top, a face that leans back, and a hood over the dials.
        top = float(self.deck(self.cowl)) - 0.005 + c.get("dash_up", 0.0)
        half = self.section(dash_z)[0][-1, 0] - 0.095
        shape = [(self.wind[0] - 0.03, top - 0.01), (dash_z + 0.12, top + 0.0), (dash_z + 0.02, top - 0.015), (dash_z, top - 0.045), (dash_z + 0.035, top - 0.09), (dash_z + 0.001, top - 0.27), (dash_z + 0.05, top - 0.31), (dash_z + 0.3, top - 0.3)]
        b.grid([[[x, y, z] for z, y in shape] for x in np.linspace(-half, half, 9)], skin, 45.0)
        lean = 0.19 # Of the face.
        def face(x, y, out=0.004): # A point on the dashboard's face, y below its top.
            return [x, top - y, dash_z + 0.035 - (y - 0.09) * lean - out]
        turn = np.array([[1, 0, 0], [0, np.cos(lean), -np.sin(lean)], [0, np.sin(lean), np.cos(lean)]])
        b.box((half * 2 - 0.1, 0.012, 0.012), face(0, 0.095, 0.006), CHROME, 0.004, turn)
        b.box((half * 2 - 0.1, 0.008, 0.01), face(0, 0.255, 0.006), CHROME, 0.003, turn)
        wheel_x = c.get("wheel_x", wide * 0.5)
        dial = face(wheel_x, 0.165, 0.012)
        b.box((0.42, 0.155, 0.02), face(wheel_x, 0.165, 0.0), BLACK, 0.008, turn)
        b.box((0.46, 0.018, 0.09), (wheel_x, top - 0.072, dash_z - 0.02), skin, 0.008) # Hood.
        radio = face(wheel_x - 0.36, 0.165, 0.012)
        b.box((0.2, 0.075, 0.02), face(wheel_x - 0.36, 0.165, 0.0), BLACK, 0.006, turn)
        for x in (-0.115, 0.115): b.lathe([[0, 0.014], [0.03, 0.012], [0.032, 0]], face(wheel_x - 0.36 + x, 0.165, 0.0), CHROME, "z", 10, -1)
        glove = [-wide * 0.55, 0.17]
        for a, bb, w, h in ((0, 0.075, 0.36, 0.006), (0, -0.075, 0.36, 0.006), (-0.18, 0, 0.006, 0.15), (0.18, 0, 0.006, 0.15)):
            b.box((w, h, 0.004), face(glove[0] + a, glove[1] - bb, 0.001), GAP, turn=turn)
        b.lathe([[0, 0.016], [0.014, 0.014], [0.016, 0]], face(glove[0], 0.112, 0.0), CHROME, "z", 10, -1)
        light = face(wheel_x + 0.245, 0.15, 0.0)
        b.lathe([[0, 0.013], [0.028, 0.011], [0.03, 0]], light, CHROME, "z", 10, -1)
        key = face(wheel_x - 0.2, 0.225, 0.0)
        b.lathe([[0, 0.016], [0.01, 0.015], [0.011, 0.004]], key, CHROME, "z", 10, -1)
        # Column, pedals and mirror.
        tilt = c.get("wheel_tilt", 0.42)
        hub = np.array([wheel_x, top - 0.105 + c.get("wheel_up", 0.0), dash_z - 0.2])
        axis = np.array([0, np.sin(tilt), -np.cos(tilt)])
        b.tube([hub - axis * 0.02, hub - axis * 0.45], 0.03, skin, sides=8)
        for x, w in ((wheel_x + 0.02, 0.11), (wheel_x - 0.16, 0.05)):
            b.box((w, 0.09, 0.015), (x, floor + 0.12, self.cowl - 0.2), RUBBER, 0.005)
        roof_z = self.wind[1] + 0.02
        mirror = [0, c["edge"] - 0.02, roof_z - 0.06]
        b.box((0.24, 0.06, 0.02), mirror, BLACK, 0.01)
        b.box((0.225, 0.048, 0.004), (0, mirror[1], mirror[2] - 0.011), CHROME)
        b.lathe([[0, 0.05], [0.015, 0.045], [0.02, 0]], (0, c["height"] - 0.026, (self.wind[1] + c["backlight"][1]) / 2), mat("#d8d2c0", 0.4, 0, DOME), "y", 12, -1)
        eye_z = front_seat - 0.07
        eye_y = min(floor + c.get("seat_lift", 0.22) + 0.085 + 0.66, c["edge"] - 0.1)
        return dict(eye=[wheel_x, eye_y, eye_z], passenger=[-wheel_x, eye_y, eye_z], dial=dial, radio=radio, glove=face(glove[0], glove[1]), light=light, key=key, lean=lean,
                    wheel=list(map(float, hub)), tilt=tilt, mirror=mirror, cabin=[self.wind[0] - 0.05, c.get("inside_back", self.rear_deck)], roof=c["height"])

    def mirrors(self, z=None, both=True):
        z = z if z is not None else self.wind[0] - 0.32
        p = self.section(z)[0][-1]
        for f in (1, -1) if both else (1,):
            self.body.tube([[f * (p[0] - 0.02), p[1] - 0.01, z], [f * (p[0] + 0.05), p[1] + 0.07, z + 0.01]], 0.008, CHROME, sides=5)
            self.body.lathe([[-0.045, 0], [-0.04, 0.03], [-0.02, 0.055], [0.02, 0.062], [0.021, 0.055]], (f * (p[0] + 0.075), p[1] + 0.095, z), CHROME, "z", 14, -1)
            self.body.lathe([[0.018, 0.056], [0.0185, 0]], (f * (p[0] + 0.075), p[1] + 0.095, z), mat("#8d9aa0", 0.03, 1.0), "z", 14, -1)

    def handles(self, *zs, y=None):
        for z in zs:
            h = y if y is not None else float(self.shoulder(z)) - 0.09
            x = self.x_at(z, h)
            for f in (1, -1):
                self.body.box((0.03, 0.022, 0.15), (f * (x + 0.024), h, z), CHROME, 0.008)
                self.body.box((0.03, 0.03, 0.03), (f * (x + 0.008), h, z + 0.055), CHROME, 0.006)
                self.body.lathe([[0, 0.012], [0.006, 0.011], [0.007, 0]], (f * (x + 0.003), h - 0.05, z + 0.055), CHROME, "x", 8, f)

    def exhaust(self, *xs, y=0.24):
        for x in xs:
            self.body.lathe([[0.55, 0.026], [-0.03, 0.026], [-0.03, 0.021], [0.1, 0.021]], (x, y, self.back + 0.02), STEEL, "z", 10, 1)


def wheel(radius, width=0.19, style="cap", rim=0.63, white=0.0, color=None):
    """A wheel whose outer face looks along +X, centred on its hub."""
    m = Mesh()
    r, h = radius, width / 2
    ri = r * rim
    m.lathe([[-h * 0.7, ri * 0.98], [-h, ri * 1.1], [-h, r * 0.93], [-h * 0.8, r * 0.985], [-h * 0.5, r], [h * 0.5, r], [h * 0.8, r * 0.985], [h, r * 0.93]], (0, 0, 0), RUBBER, "x", 28)
    band = ri * 1.1 + (r * 0.93 - ri * 1.1) * 0.75
    if white:
        m.lathe([[h, r * 0.93], [h + 0.003, band]], (0, 0, 0), RUBBER, "x", 28)
        m.lathe([[h + 0.003, band], [h + 0.003, band - (band - ri * 1.1) * white]], (0, 0, 0), mat("#d8d4c4", 0.7), "x", 28)
        m.lathe([[h + 0.003, band - (band - ri * 1.1) * white], [h, ri * 1.08], [h * 0.75, ri * 0.98]], (0, 0, 0), RUBBER, "x", 28)
    else:
        m.lathe([[h, r * 0.93], [h, ri * 1.08], [h * 0.75, ri * 0.98]], (0, 0, 0), RUBBER, "x", 28)
    m.lathe([[-h * 0.7, ri], [-h * 0.7, 0]], (0, 0, 0), BLACK, "x", 20)
    face = mat(color, 0.4, 0.3) if color else PAINT
    if style == "cap": # A full chrome cover.
        m.lathe([[h * 0.75, ri], [h * 0.95, ri * 0.97], [h * 0.9, ri * 0.8], [h * 0.75, ri * 0.72], [h * 0.8, ri * 0.45], [h * 1.15, ri * 0.3], [h * 1.3, ri * 0.12], [h * 1.32, 0]], (0, 0, 0), CHROME, "x", 28)
        for i in range(16):
            a = i * np.pi / 8
            m.box((0.006, 0.02, ri * 0.2), (h * 0.88, np.cos(a) * ri * 0.87, np.sin(a) * ri * 0.87), GAP, turn=[[1, 0, 0], [0, np.cos(a + np.pi / 2), -np.sin(a + np.pi / 2)], [0, np.sin(a + np.pi / 2), np.cos(a + np.pi / 2)]])
    elif style == "dog": # A painted steel wheel with a small cap.
        m.lathe([[h * 0.75, ri], [h * 0.85, ri * 0.95], [h * 0.35, ri * 0.86], [h * 0.2, ri * 0.72], [h * 0.55, ri * 0.5], [h * 0.5, ri * 0.42]], (0, 0, 0), face, "x", 28)
        m.lathe([[h * 0.5, ri * 0.44], [h * 0.8, ri * 0.4], [h * 1.0, ri * 0.2], [h * 1.03, 0]], (0, 0, 0), CHROME, "x", 24)
        for i in range(8):
            a = i * np.pi / 4
            m.box((0.01, ri * 0.13, ri * 0.13), (h * 0.24, np.cos(a) * ri * 0.75, np.sin(a) * ri * 0.75), GAP, turn=[[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    else: # Five spokes, with a bright rim.
        m.lathe([[h * 0.75, ri], [h * 0.95, ri * 0.97], [h * 0.9, ri * 0.9], [-h * 0.3, ri * 0.85], [-h * 0.6, ri * 0.8]], (0, 0, 0), CHROME, "x", 28)
        for i in range(5):
            a = i * 2 * np.pi / 5
            t = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
            m.box((0.045, ri * 0.72, ri * 0.3), t @ [h * 0.35, ri * 0.5, 0], mat("#6d7076", 0.35, 0.8), 0.014, t)
        m.lathe([[h * 0.3, ri * 0.32], [h * 0.75, ri * 0.28], [h * 0.95, ri * 0.16], [h * 0.95, 0]], (0, 0, 0), CHROME, "x", 20)
    return m


def steering(radius=0.2, spokes=2, color="#1a1614", wood=False):
    """A steering wheel in its own XY plane. The driver looks at it along -Z."""
    m = Mesh()
    a = np.linspace(0, 2 * np.pi, 33)
    rim = mat("#5a3218", 0.35, 0, INSIDE) if wood else mat(color, 0.4, 0, INSIDE)
    CHROME = mat("#c9ccd0", 0.16, 1.0, INSIDE)
    m.tube(np.stack([np.cos(a) * radius, np.sin(a) * radius, a * 0], 1), 0.0125, rim, sides=8, caps=False, up=(0, 0, 1))
    angles = [0.12, np.pi - 0.12] if spokes == 2 else [0, np.pi, -np.pi / 2]
    for q in angles:
        d = np.array([np.cos(q), np.sin(q), 0])
        m.tube([d * 0.03 + [0, 0, -0.02], d * radius * 0.6 + [0, 0, -0.012], d * radius], 0.014, CHROME if spokes == 3 or not wood else rim, sides=6, flat=0.45, up=(0, 0, 1))
    m.lathe([[-0.05, 0.03], [-0.02, 0.055], [0.0, 0.05], [0.012, 0.03], [0.014, 0]], (0, 0, 0), mat(color, 0.4, 0, INSIDE), "z", 18)
    if spokes == 2: # A chrome horn ring.
        a = np.linspace(-np.pi * 0.9, -np.pi * 0.1, 17)
        m.tube(np.stack([np.cos(a) * radius * 0.62, np.sin(a) * radius * 0.62, a * 0 + 0.004], 1), 0.005, CHROME, sides=5, up=(0, 0, 1))
    return m
