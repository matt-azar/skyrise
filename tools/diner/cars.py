#!/usr/bin/env python3
"""Builds the drive-in's cars of the forties and fifties, the way tools/garage/cars.py builds the garage's:
art/models/garage_cars/<model>.glb and an entry in data/garage/models.json for each.

  tools/diner/cars.py [MODEL ...]

Needs numpy and scipy. All makes are invented. None is later than 1957.
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "garage"))
from cars import *

LEAF = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
IVORY = mat("#ece2c8", .38)


def tilt(a): return np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])


class Fifties(Car):
    """A Car with what the fifties add: hooded lamps, bullets, swept panels, round fenders,
    a wraparound windshield and a painted steel dashboard."""

    def __init__(self, name, **k):
        super().__init__(name, open_arches=True, **k)
        # Only the star is looked at from a hand's breadth away. The others are made of about a tenth fewer triangles.
        self.plain = name != "star57"
        if self.plain:
            tube = self.body.tube
            self.body.tube = lambda path, radius, m, sides=6, **o: tube(path, radius, m, sides=max(sides - 2, 4), **o)

    # Outside ------------------------------------------------------------------------------

    def field(self, z0, z1, low, high, m, out=.003, steps=34, rows=7):
        """A field of color between two curves along both sides, cut out around the wheels."""
        lo, hi = curve(low), curve(high)
        zs = np.unique(np.concatenate([np.linspace(z0, z1, steps)] + [[w + self.arch * q for q in np.sin(np.linspace(-1.57, 1.57, 13))] for w in self.wheels]))
        zs = zs[(zs >= z0) & (zs <= z1)]
        for f in (1, -1):
            grid = []
            for z in zs:
                top = float(hi(z)); bottom = min(max(float(lo(z)), self.section(z)[1] + .008), top)
                grid.append([[f * (self.x_at(z, y) + out), y, z] for y in np.linspace(bottom, top, rows)])
            self.body.grid(grid, m, 60.0)

    def pod(self, x, y, r, z, m=PAINT, brow=.10, lens=CLEAR, deep=.30):
        """A headlamp in a hooded, chrome-ringed barrel."""
        s = 1 if z > 0 else -1
        for f in (1, -1):
            at = (f * x, y, z)
            self.body.lathe([[-deep, r * .9], [-deep * .5, r * 1.24], [-.01, r * 1.3]], at, m, "z", 28, s)
            self.body.lathe([[-.01, r * 1.30], [.014, r * 1.31], [.022, r * 1.22], [.012, r * 1.1], [-.03, r * 1.02]], at, CHROME, "z", 28, s)
            self.body.lathe([[-.03, r * 1.02], [-.005, r * .82], [.012, r * .5], [.018, 0]], at, lens, "z", 24, s)
            if brow:
                a = np.linspace(np.radians(18), np.radians(162), 17)
                rows = []
                for t in np.linspace(0, 1, 5):
                    reach = np.sin(np.linspace(0, np.pi, 17)) ** .6 * brow
                    rows.append(np.stack([f * x + np.cos(a) * r * (1.33 - .05 * t), y + np.sin(a) * r * (1.33 - .05 * t), z + s * (-.12 + t * (reach + .12))], 1))
                self.body.grid(rows, m, 60.0)
                self.body.tube(rows[-1], .006, CHROME, sides=6)

    def bullet(self, x, y, r, long, front=True, m=CHROME, tip=None, base=.0):
        """A round-nosed cone on a bumper or a grille."""
        z, s = (self.front, 1) if front else (self.back, -1)
        t, around = np.linspace(0, 1, 6 if self.plain else 9), 16 if self.plain else 22
        for f in (1, -1) if x else (1,):
            self.body.lathe(np.stack([base + long * np.sin(t * np.pi / 2), r * np.cos(t * np.pi / 2) ** .85], 1), (f * x, y, z), m, "z", around, s)
            self.body.lathe([[base - .02, r * 1.1], [base + .008, r * 1.1], [base + .012, r]], (f * x, y, z), CHROME, "z", around, s)
            if tip: self.body.lathe([[base + long * .86, r * .36], [base + long * 1.02, r * .30], [base + long * 1.08, 0]], (f * x, y, z), tip, "z", 16, s)

    def fender(self, z, x0, x1, r, m=PAINT, front=1.0, rear=1.35, up=None, thick=.07, below=.30, foot=.0):
        """A round fender standing out from the body from x0 to x1, over the wheel at z."""
        y = self.radius
        up = up or r
        a = np.concatenate([np.linspace(-.06, np.pi / 2, 14), np.linspace(np.pi / 2, np.pi + .06, 16)[1:]])
        prof = [(0, 1.0), (.55, 1.0), (.78, .985), (.92, .94), (.985, .87), (1.0, .78), (.99, .72)] # Across, and how high.
        for f in (1, -1):
            rows = []
            for q in a:
                reach = r * (front if q < np.pi / 2 else 1 + (rear - 1) * max(-np.cos(q), 0) ** 1.4)
                ends = np.clip(1.15 - abs(q - np.pi / 2) / 2.05, .30, 1) ** .5 # Narrower at both feet.
                edge = x0 + (x1 - x0) * (.55 + .45 * ends)
                rows.append([[f * (x0 + (edge - x0) * u), y + np.sin(q) * (up * (1 - (1 - v) * .75)) if q > 0 and q < np.pi else y + np.sin(q) * r, z + np.cos(q) * reach * (1 - (1 - v) * .55)] for u, v in prof])
            self.body.grid(rows, m, 50.0)
            inner = np.array([row[-1] for row in rows])
            self.body.tube(inner, .009, m, sides=5)
            self.body.grid(np.stack([inner, inner * [0, 1, 1] + [f * x0, 0, 0]], 1), mat("#0a0a0a", .95))

    def spear(self, x, z0, z1, r, up=.0, m=CHROME, wide=1.0):
        """A chrome rocket lying on the hood."""
        n = 14
        for f in (1, -1) if x else (1,):
            rows = []
            for i, z in enumerate(np.linspace(z0, z1, n)):
                t = i / (n - 1); w = r * (np.sin(np.pi * min(t * .9 + .02, 1)) ** .55 if t < .7 else np.sqrt(max(1 - ((t - .7) / .3) ** 2, 0)) * .99 + .004)
                top = self.section(z)[0][-1, 0]
                y = float(self.deck_y(z, min(abs(x) / top, 1))) + up
                a = np.linspace(0, 2 * np.pi, 11)
                rows.append(np.stack([f * x + np.cos(a) * w * wide, y + r * .4 + np.sin(a) * w, a * 0 + z], 1))
            self.body.grid(rows, m, 60.0)

    def chevron(self, y, w, h, front=True, m=CHROME, out=.012):
        z, s = (self.front, 1) if front else (self.back, -1)
        for f in (1, -1):
            a = np.arctan2(h, w)
            self.body.box((np.hypot(w, h), .022, .014), (f * w / 2, y + h / 2, z + s * out), m, .005, [[np.cos(f * a), -np.sin(f * a), 0], [np.sin(f * a), np.cos(f * a), 0], [0, 0, 1]])

    def teeth(self, w, h, y, n, m=CHROME, out=.03, r=.02):
        """Round vertical teeth."""
        for x in np.linspace(-w / 2, w / 2, n):
            self.body.tube([[x, y - h / 2, self.front - .01], [x, y - h / 4, self.front + out], [x, y + h / 4, self.front + out], [x, y + h / 2, self.front - .01]], r, m, sides=7)

    # An open car --------------------------------------------------------------------------

    def open_cabin(self):
        """A windshield that wraps round to the doors, and nothing above it."""
        c = self.k["cabin"]
        base, bow, top, top_bow = c["windshield"][0], c["bow"], c["windshield"][1], c["top_bow"]
        self.wind = c["windshield"]
        us = np.sin(np.linspace(-np.pi / 2, np.pi / 2, 31))
        wb = self.section(base - bow)[0][-1, 0] - c["inset"]
        lower, upper = [], []
        for u in us:
            a = abs(u)
            x = wb * np.sign(u) * (1 - (1 - a) ** 1.0) if a < 1 else wb * u
            z = base - bow * a ** 3.2
            y = float(self.deck(max(z, self.cowl))) * (1 - a ** 4) + float(self.shoulder(z)) * a ** 4 + .004
            lower.append([x, y, z])
            upper.append([c["top_half"] * u, c["height"] - c["crown"] * a ** 2.2, top - top_bow * a ** 2.6])
        lower, upper = np.array(lower), np.array(upper)
        rows = [lerp(lower, upper, t) + np.stack([us * .014 * np.sin(np.pi * t), us * 0, .018 * np.sin(np.pi * t) * (1 - us ** 2)], 1) for t in np.linspace(0, 1, 7)]
        self.glass.grid(rows, GLASS, 60.0)
        rows = np.array(rows)
        self.body.tube(rows[0] + [0, .004, 0], .013, CHROME, sides=7)
        self.body.tube(rows[-1], .0125, CHROME, sides=8, flat=1.25)
        for j in (0, -1): self.body.tube(rows[:, j], .017, CHROME, sides=8)
        # Vent windows behind the posts.
        foot, head = rows[0][-1], rows[-1][-1]
        a, b, cc = foot + [0, .01, -.02], head + [0, -.01, -.02], None
        z1 = foot[2] - .27
        d = np.array([foot[0] + .004, float(self.shoulder(z1)) + .012, z1]); e = np.array([lerp(foot, head, .82)[0], head[1] - .05, z1 - .02])
        for f in (1, -1):
            s = np.array([f, 1, 1])
            self.glass.quad(a * s, b * s, e * s, d * s, GLASS, 2)
            self.body.tube([a * s, d * s, e * s, b * s], .0075, CHROME, sides=6)
        # From the paint in to the upholstery.
        zs = np.linspace(self.rear_deck - .03, base - bow + .02, 26)
        for f in (1, -1):
            sill = []
            for z in zs:
                p = self.section(z)[0][-1]
                sill.append([[f * p[0], p[1], z], [f * (p[0] - .025), p[1] + .006, z], [f * (p[0] - .06), p[1] + .004, z], [f * (p[0] - .087), p[1] - .012, z]])
            self.body.grid(sill, PAINT, 50.0)
            self.body.tube([np.array(q[1]) + [0, .004, 0] for q in sill], .007, CHROME, sides=6)
        rows = []
        for z in np.linspace(base - bow - .03, self.cowl, 12): # The cowl under the curved glass.
            w = self.section(z)[0][-1, 0]
            rows.append([[w * u, float(self.deck_y(max(z, self.cowl), abs(u))) * (1 - u ** 4) + float(self.shoulder(z)) * u ** 4 - .006, z] for u in np.linspace(-1, 1, 31)])
        keep = [] # Only outside the glass.
        self.body.grid(rows[7:], PAINT, 24.0)
        self.along = None

    def inside57(self, paint, cloth, **o):
        """Floor, bench seats in two colors, doors, and a painted dashboard with chrome on it.
        Returns where the usable parts are. The colors are the seat's bolsters and its middle."""
        c = self.k["cabin"]; b = self.body
        CHROME = mat("#cfd2d6", .14, 1.0, INSIDE); BLACK = mat("#111214", .5, 0, INSIDE); GAP = mat("#0a0a0a", .9, 0, INSIDE)
        A, B = mat(paint, .42, 0, INSIDE), mat(cloth, .5, 0, INSIDE)
        seam, carpet = mat(o.get("seam", "#a99f86"), .7, 0, INSIDE), mat(o.get("carpet", "#23504d"), .98, 0, INSIDE)
        steel = mat("#ffffff", .3, .1, INSIDE, "second" if o.get("dash_second") else "paint")
        dash_z = self.wind[0] - c.get("dash_back", .48); back_z = c.get("inside_back", self.rear_deck)
        wide = self.x_at(0, .7) - .08; floor = .27 + c.get("raised", 0.0); lift = c.get("seat_lift", .27)
        inner = lambda z: self.section(z)[0][-1, 0] - .087
        mid, deep = (self.cowl + back_z) / 2, self.cowl - back_z
        ground = lambda z: max(floor, float(self.low(z)) + .03) # The tail sweeps up.
        b.grid([[[x, ground(z), z] for x in np.linspace(-1, 1, 5) * min(wide, self.x_at(z, ground(z)) - .05)] for z in np.linspace(back_z, self.cowl, 14)], carpet, 60.0)
        b.box((wide * 2, .5, .03), (0, floor + .22, self.cowl - .03), carpet)
        b.box((.28, .12, deep - .35), (0, floor + .045, mid - .05), carpet, .05)
        z_end = self.wind[0] - c.get("bow", .1) + (.05 if c.get("open") else -.02)
        for f in (1, -1): # Doors: a padded top, pleats, a chrome strip, and the lower color.
            rows = []
            for z in np.linspace(back_z, max(z_end, dash_z + .1), 22):
                x, y = inner(z), float(self.shoulder(z)) - .012
                rows.append([[f * x, y, z], [f * (x - .014), y - .015, z], [f * (x - .022), y - .05, z], [f * (x - .012), y - .075, z], [f * (x - .012), lerp(y, floor, .5), z], [f * (x - .02), lerp(y, floor, .52), z], [f * min(x - .02, self.x_at(z, ground(z)) - .04), ground(z), z]])
            rows = np.array(rows)
            b.grid(rows[:, :4], A, 60.0); b.grid(rows[:, 3:5], B, 60.0); b.grid(rows[:, 4:], A, 60.0)
            b.tube(rows[:, 4] + [-f * .006, 0, 0], .008, CHROME, sides=6); b.tube(rows[:, 3] + [-f * .004, 0, 0], .005, CHROME, sides=5)
            for z in np.arange(back_z + .06, dash_z + .05, .075): # Pleats
                x, y = inner(z), float(self.shoulder(z)) - .012
                b.box((.004, .5 * (y - floor) - .09, .004), (f * (x - .0125), y - .08 - (.5 * (y - floor) - .09) / 2, z), seam)
            x, zc = inner(0) - .045, dash_z - .60
            top = float(self.shoulder(zc)) - .012
            b.box((.075, .055, .40), (f * (x + .012), top - .25, zc), A, .024); b.box((.08, .010, .36), (f * (x + .011), top - .278, zc), CHROME, .004)
            b.lathe([[0, .026], [.012, .026], [.02, .018], [.022, 0]], (f * (x + .028), top - .36, zc + .33), CHROME, "x", 14, -f)
            b.tube([[f * (x + .008), top - .36, zc + .33], [f * x, top - .335, zc + .27], [f * (x - .004), top - .33, zc + .24]], .0075, CHROME, sides=6)
            b.lathe([[0, .014], [.02, .016], [.03, 0]], (f * (x - .002), top - .33, zc + .235), A, "x", 10, -f)
            b.tube([[f * (x + .012), top - .14, zc + .36], [f * (x - .006), top - .135, zc + .32], [f * (x - .004), top - .13, zc + .24]], .0085, CHROME, sides=6)
        def bench(z, up, tall, w, split=True):
            T = np.array([[1, 0, 0], [0, np.cos(.24), np.sin(.24)], [0, -np.sin(.24), np.cos(.24)]])
            y = floor + up
            on = lambda x, h, out: np.array([x, y + .02 + tall / 2, z - .29]) + T @ np.array([0, h, out])
            b.box((w - .02, .12, .46), (0, y - .13, z), A, .02)
            b.box((w, .18, .54), (0, y, z), A, .07); b.box((w, tall, .17), on(0, 0, 0), A, .07, T)
            b.box((w - .10, .05, .40), (0, y + .074, z + .005), B, .02); b.box((w - .10, tall - .20, .05), on(0, -.03, .075), B, .02, T)
            b.box((w - .05, .012, .012), on(0, tall / 2 - .115, .088), CHROME, .004, T)
            for i in range(1, max(int((w - .1) / .095), 2)): # Pleats
                px = -w / 2 + .05 + (w - .1) * i / max(int((w - .1) / .095), 2)
                b.box((.005, .004, .37), (px, y + .099, z + .005), seam); b.box((.005, tall - .24, .004), on(px, -.03, .100), seam, turn=T)
            for f in (1, -1): b.lathe([[0, .05], [.008, .048], [.012, .03], [.012, 0]], (f * w / 2, y - .02, z - .20), CHROME, "x", 16, f)
        front = dash_z - .66
        bench(front, lift, c.get("seat_tall", .50), wide * 2 - .08)
        if c.get("rear_seat") is not None:
            bench(c["rear_seat"], c.get("rear_lift", .22), c.get("rear_tall", .44), wide * 2 - .16)
            b.box((min(wide, inner(back_z)) * 2, .03, max(c["rear_seat"] - .30 - back_z, .1) + .12), (0, float(self.deck(self.rear_deck)) - .05, back_z + max(c["rear_seat"] - .30 - back_z, .1) / 2), A)
        if c.get("cargo"):
            z0, z1 = c["cargo"]
            b.box((wide * 2 - .06, .04, z1 - z0), (0, floor + .28, (z0 + z1) / 2), carpet)
            for x in np.linspace(-.5, .5, 5): b.box((.025, .012, z1 - z0 - .06), (x, floor + .302, (z0 + z1) / 2), CHROME, .004)
        # Dashboard. Padded top, a rounded painted face with a ribbed chrome band.
        top = float(self.deck(self.cowl)) - .005 + c.get("dash_up", 0.0); half = inner(dash_z) - .005; lean = .19
        prof = [(self.wind[0] - .03, -.012), (dash_z + .14, 0), (dash_z + .03, -.006), (dash_z - .012, -.026), (dash_z - .018, -.045), (dash_z + .008, -.062)]
        xs = np.linspace(-half, half, 15); arch = lambda x: -.02 * abs(x / half) ** 3
        b.grid([[[x, top + y + arch(x), z - .02 * (1 - (x / half) ** 2)] for z, y in prof] for x in xs], A, 60.0)
        face_at = lambda y: dash_z + .035 - (y - .09) * lean
        prof = [(dash_z + .008, -.062), (face_at(.075), -.075), (face_at(.235), -.235), (face_at(.262), -.262), (face_at(.285) + .02, -.285), (dash_z + .3, -.29)]
        b.grid([[[x, top + y + arch(x) * (1 if y > -.07 else 0), z] for z, y in prof] for x in xs], steel, 45.0)
        turn = tilt(lean)
        def face(x, y, out=.004): return [x, top - y, face_at(y) - out]
        def bar(x, y, w, h, m=CHROME, out=.006, thick=.012, r=.004): b.box((w, h, thick), face(x, y, out), m, r, turn)
        for y in (.232, .240, .248): bar(0, y, half * 2 - .06, .0042)
        bar(0, .078, half * 2 - .06, .006)
        wx = c.get("wheel_x", wide * .5)
        dial, radio = face(wx, .165, .012), face(wx - .36, .165, .012)
        bar(wx, .165, .425, .162, CHROME, .001, .02, .009); bar(wx, .165, .405, .148, BLACK, .003, .02, .006)
        rows = [] # The hood over the dials.
        for x in np.linspace(-.235, .235, 13):
            up = .030 * (1 - (abs(x) / .235) ** 2.5)
            rows.append([[wx + x, top - .045 + up * .6 + d, dash_z + .03 - o_] for o_, d in ((0, .012), (.05, .014), (.085, .006), (.09, -.008), (.075, -.018), (0, -.012))])
        b.grid(rows, A, 60.0)
        b.tube([np.array(r[3]) + [0, 0, -.002] for r in rows], .004, CHROME, sides=5)
        bar(wx - .36, .165, .215, .088, CHROME, .001, .02, .008); bar(wx - .36, .165, .19, .066, BLACK, .003, .02, .005)
        for x in (-.128, .128): b.lathe([[0, .017], [.012, .016], [.022, .012], [.030, .011], [.032, 0]], face(wx - .36 + x, .165, .0), CHROME, "z", 14, -1)
        gx = -wide * .58
        for a, bb, w, h in ((0, .062, .37, .004), (0, -.062, .37, .004), (-.185, 0, .004, .124), (.185, 0, .004, .124)): b.box((w, h, .004), face(gx + a, .158 - bb, .001), GAP, turn=turn)
        b.lathe([[0, .017], [.012, .015], [.015, 0]], face(gx, .112, .0), CHROME, "z", 14, -1)
        light, key = face(wx + .247, .15, 0.0), face(wx - .2 - .022, .213, 0.0)
        b.lathe([[0, .014], [.018, .009], [.022, .013], [.032, .011], [.034, 0]], light, CHROME, "z", 12, -1)
        b.lathe([[0, .017], [.01, .015], [.011, .004]], key, CHROME, "z", 12, -1)
        for i in range(9): bar(wx - .36, .118 - .0045 * i, .17, .0018, CHROME, .002, .006, .0008) # The loudspeaker behind the radio.
        # Column, shift lever, pedals.
        slope = c.get("wheel_tilt", .42)
        hub = np.array([wx, top - .105 + c.get("wheel_up", 0.0), dash_z - .2]); axis = np.array([0, np.sin(slope), -np.cos(slope)])
        b.tube([hub - axis * .02, hub - axis * .45], .028, steel, sides=12); b.lathe([[0, 0], [0, .034], [.05, .034], [.05, 0]], hub - [0, .026, -.055], CHROME, "z", 12)
        b.tube([hub - axis * .07, hub - axis * .06 + [-.09, .035, -.01], hub - axis * .05 + [-.19, .07, -.03]], .006, CHROME, sides=6)
        b.lathe([[-.02, 0], [-.012, .012], [.012, .012], [.02, 0]], hub - axis * .05 + [-.195, .072, -.03], A, "x", 10)
        b.tube([hub - axis * .07, hub - axis * .06 + [.10, .01, -.01]], .005, CHROME, sides=6)
        for x, w in ((wx + .13, .06), (wx - .05, .11)): b.box((w, .09, .015), (x, floor + .14, self.cowl - .2), RUBBER, .005); b.box((w + .01, .1, .008), (x, floor + .14, self.cowl - .19), CHROME, .004)
        eye_z = front - .07; eye_y = c.get("eye", min(floor + lift + .085 + .68, c.get("edge", 9) - .11))
        if c.get("open"):
            mirror = [0, top + .115, self.wind[0] - .19]
            b.tube([[0, top - .004, self.wind[0] - .15], [0, top + .06, self.wind[0] - .165], mirror], .006, CHROME, sides=6)
        else:
            mirror = [0, c["edge"] - .02, self.wind[1] - .04]
            b.lathe([[0, .05], [.015, .045], [.02, 0]], (0, c["height"] - .026, (self.wind[1] + c["backlight"][1]) / 2), mat("#d8d2c0", .4, 0, DOME), "y", 14, -1)
            for x in (wx, -wx): b.box((.32, .012, .13), (x, c["edge"] - c.get("droop", (0, .03))[1] * 1.0 - .02, self.wind[1] - .15), A, .005, tilt(-.05)) # Visors.
        b.box((.22, .055, .022), mirror, CHROME, .012); b.box((.205, .043, .004), (0, mirror[1], mirror[2] - .0125), mat("#8d9aa0", .03, 1.0, INSIDE))
        zw = eye_z + .10; p = self.section(zw)[0][-1]
        spec = dict(eye=[wx, eye_y, eye_z], passenger=[-wx, eye_y, eye_z], dial=dial, radio=radio, glove=face(gx, .158), light=light, key=key, lean=lean, wheel=list(map(float, hub)), tilt=slope,
                    mirror=mirror, cabin=[self.wind[0] - .05, back_z], roof=c["height"], window=[p[0] - .02, p[1] + .004, zw], cushion=floor + lift + .099, seat=front, dash=[top, dash_z])
        if not c.get("open"): # The window beside the driver, from its sill to the roof.
            spec["glass"] = [p[0] - c.get("inset", .02), p[1], float(curve(c["roof_half"])(zw)), c["edge"] - .01]
        if c.get("rear_seat") is not None:
            spec["rear"] = [wide * .52, min(floor + c.get("rear_lift", .22) + .085 + .66, c.get("edge", 9) - c.get("rear_head", .13)), c["rear_seat"] - .07]
            spec["rear_cushion"] = floor + c.get("rear_lift", .22) + .099
        return spec


def wheel57(radius, width=.18, white=.72, color=None, style="cap"):
    """Whitewall tire, chrome cover with a colored cone."""
    m = wheel(radius, width, style, .60, white, color)
    h, ri = width / 2, radius * .60
    m.lathe([[h * 1.30, ri * .20], [h * 1.42, ri * .17], [h * 1.5, ri * .08], [h * 1.52, 0]], (0, 0, 0), CHROME if style == "dog" else PAINT, "x", 20)
    return m


def steering57(radius, rim, hub, steps=33):
    """A thin wheel in two colors with a full chrome horn ring."""
    m = Mesh(); chrome = mat("#cfd2d6", .14, 1.0, INSIDE)
    A, B = mat(rim, .3, 0, INSIDE), mat(hub, .35, 0, INSIDE)
    a = np.linspace(0, 2 * np.pi, steps)
    m.tube(np.stack([np.cos(a) * radius, np.sin(a) * radius, a * 0], 1), .0115, A, sides=8, caps=False, up=(0, 0, 1))
    for q in (.10, np.pi - .10):
        d = np.array([np.cos(q), np.sin(q), 0])
        m.tube([d * .03 + [0, 0, -.02], d * radius * .6 + [0, 0, -.012], d * radius], .015, A, sides=7, flat=.45, up=(0, 0, 1))
    m.tube(np.stack([np.cos(a) * radius * .60, np.sin(a) * radius * .60, a * 0 + .006], 1), .0048, chrome, sides=6, caps=False, up=(0, 0, 1))
    for q in (-.5, np.pi + .5, .7, np.pi - .7):
        d = np.array([np.cos(q), np.sin(q), 0]); m.tube([d * .045 + [0, 0, .008], d * radius * .60 + [0, 0, .006]], .0035, chrome, sides=5, up=(0, 0, 1))
    m.lathe([[-.05, .03], [-.02, .058], [0, .055], [.008, .046]], (0, 0, 0), B, "z", 22)
    m.lathe([[.008, .046], [.014, .044], [.018, .030], [.016, .028]], (0, 0, 0), chrome, "z", 22); m.lathe([[.016, .028], [.022, .018], [.024, 0]], (0, 0, 0), mat("#b81f2b", .25, 0, INSIDE), "z", 18)
    return m


# The cars -----------------------------------------------------------------------------------


def star57(hard=False):
    """Corvane Celeste, 1957: a convertible, or a hardtop. Made of chrome and good weather."""
    cabin = dict(windshield=[.98, .72], bow=.50, top_bow=.20, top_half=.74, height=1.275, crown=.035, inset=.055, open=True, seat_lift=.28, seat_tall=.45, rear_seat=-.92, rear_lift=.23, rear_tall=.385,
                 dash_back=.50, wheel_x=.42, wheel_tilt=.40, inside_back=-1.26, eye=1.355)
    if hard:
        cabin = dict(windshield=[.98, .42], backlight=[-1.60, -1.02], height=1.475, edge=1.385, roof_half=[(-1.2, .63), (0, .68), (.5, .67)], bow=.30, droop=(.04, .03), wipers=False,
                     sides=[(0, .03, "chrome"), (.03, .47, "glass"), (.47, .482, "chrome"), (.482, .80, "glass"), (.80, 1, "roof")], inset=.075, rear_width=.90, seat_lift=.26, rear_seat=-.95,
                     dash_back=.50, wheel_x=.42, wheel_tilt=.38, lining="#e6dcc4", inside_back=-1.50)
    c = Fifties("hardtop57" if hard else "star57", length=5.24, half=[(-2.62, .90), (-1.45, .965), (0, .945), (1.45, .965), (2.62, .90)],
            low=[(-2.62, .37), (-1.95, .27), (0, .235), (1.95, .27), (2.62, .35)],
            shoulder=[(-2.62, 1.13), (-2.2, 1.12), (-1.5, 1.035), (-.95, .965), (-.45, .93), (.5, .94), (1.6, .965), (2.62, .95)],
            deck=[(-2.62, .80), (-2.35, .875), (-1.9, .935), (-1.5, .955), (.9, .965), (1.7, .985), (2.25, .965), (2.62, .885)],
            side=[(0, .13), (.04, .085), (.18, .03), (.36, .002), (.50, 0), (.60, .012), (.72, .03), (.86, .034), (.93, .042), (.975, .062), (1, .088)],
            wheels=[-1.45, 1.50], radius=.355, arch=.395, arch_flat=.88, cowl=.98, rear_deck=-1.52, rake=(-.20, -.05), nose_round=(.30, .10), tail_round=(.16, .04), fender=.66, tuck=.13, two_tone_roof=True, cabin=cabin)
    c.shell(); c.cabin() if hard else c.open_cabin()
    spec = c.inside57("#2fa39b" if not hard else "#8f1a22", "#f0e6d0", seam="#b9ad92", carpet="#1f5552" if not hard else "#3a1216")
    b = c.body
    # The cream sweep and the chrome round it.
    high = [(-2.58, .955), (-2.0, .945), (-1.45, .905), (-.8, .855), (.2, .825), (1.15, .82)]
    low = [(-2.58, .64), (-1.9, .66), (-1.0, .665), (-.35, .69), (.3, .765), (1.15, .812)]
    c.field(-2.58, 1.15, low, high, SECOND, .006)
    for y in (high, low): c.arched_strip(-2.59, 1.15, y)
    c.arched_strip(1.10, 2.50, [(1.10, .816), (2.5, .835)], .030)
    c.line_along(-1.02, 1.08, [(-1.02, .295), (1.08, .295)], CHROME, .055, .010)
    for x0 in (.0, .11, .22): # Three little comets on the fender, tails to the back.
        c.line_along(1.98 - x0 - .07, 1.98 - x0, .895, CHROME, .012, .012, steps=5)
    c.line_up(.62); c.line_up(-.62)
    c.deck_line(2.44, .9); c.deck_seam(1.01, 2.44, .78); c.deck_line(-1.66, .74); c.deck_seam(-2.56, -1.66, .74)
    # Nose.
    c.grille(1.28, .20, .625, bars=5, posts=30, frame=.024, m=CHROME)
    b.tube([[x, .625 - .012 * (x / .64) ** 2, c.front + .045 - .02 * (x / .64) ** 2] for x in np.linspace(-.64, .64, 15)], .024, CHROME, sides=8)
    b.lathe([[0, .062], [.03, .060], [.05, .045], [.075, .040], [.09, .02], [.093, 0]], (0, .625, c.front + .03), CHROME, "z", 24); b.lathe([[.070, .036], [.092, .022], [.096, 0]], (0, .625, c.front + .03), mat("#b81f2b", .25), "z", 20)
    c.pod(.745, .795, .092, 2.675, brow=.09)
    c.chevron(.775, .20, .055)
    for x in (.745,): c.lamp(x, .575, .048, m=AMBER, out=.03)
    c.bumper(True, .43, .15, .12, .07, .55); c.bullet(.45, .455, .082, .17, base=.12, tip=None)
    c.bumper(True, .345, .05, .08, .055, .5)
    c.spear(.27, 1.55, 2.34, .024, .004); c.spear(0, 2.12, 2.52, .021, .02)
    b.box((.17, .006, .05), (0, c.deck_y(2.2, 0) + .034, 2.2), CHROME, .002) # Wings of the hood's little rocket.
    # Tail: fins edged in chrome, a red jet in each.
    for f in (1, -1):
        zs = np.linspace(-2.60, -.95, 18)
        b.tube([[f * (c.section(z)[0][-1, 0] - .022), float(c.shoulder(z)) + .002, z] for z in zs], .0105, CHROME, sides=6)
    c.plate((.125, .36, .05), (.795, .915, -.005), CHROME, .022, front=False)
    c.bullet(.795, .985, .044, .10, False, RED, base=.03); c.bullet(.795, .815, .042, .05, False, WHITE, base=.03)
    c.grille_y = None
    for y in (.60, .625, .65, .675, .70): c.plate((1.18, .009, .02), (0, y, .006), CHROME, .003, front=False)
    c.plate((1.24, .15, .010), (0, .65, .001), SECOND, .004, front=False); c.chevron(.76, .16, .045, False)
    c.bumper(False, .45, .15, .12, .07, .60); c.bullet(.56, .47, .078, .10, False, base=.11); c.bumper(False, .365, .05, .08, .055, .5)
    for f in (1, -1): b.lathe([[-.02, .038], [.03, .038], [.034, .030], [-.02, .026]], (f * .56, .37, c.back - .13), CHROME, "z", 16, -1)
    c.handles(-.42, y=.885); c.mirrors(.60, both=False)
    b.tube([[-.80, .96, 1.62], [-.80, 1.85, 1.50]], .0028, STEEL, sides=5); b.lathe([[0, .016], [.02, .010], [.03, .004]], (-.80, .955, 1.62), CHROME, "y", 10)
    b.lathe([[0, .058], [.006, .057], [.008, 0]], (.90, .80, -1.95), PAINT, "x", 20)
    if hard:
        c.along_wipers()
    spec.update(open=not hard, plates=[[0, .43, 2.82], [0, .47, -2.80]], lamps=[[.745, .795, 2.62], [.795, .98, -2.68]], engine=1.70, hood=.985, wipers=c.wipers())
    return c, spec, wheel57(.355, .18), steering57(.215, "#f0e6d0", "#2fa39b" if not hard else "#8f1a22", 33 if hard else 49)


def dome48():
    """Marlow Doyenne, 1948: four doors, round as a loaf."""
    c = Fifties("dome48", length=4.98, half=[(-2.49, .84), (-1.4, .93), (0, .935), (1.4, .93), (2.49, .84)],
            low=[(-2.49, .42), (-1.9, .32), (0, .27), (1.9, .32), (2.49, .42)],
            shoulder=[(-2.49, .76), (-2.1, .90), (-1.5, .995), (-.5, 1.02), (.9, 1.02), (1.7, .985), (2.2, .93), (2.49, .85)],
            deck=[(-2.49, .77), (-2.2, .93), (-1.75, 1.045), (-1.3, 1.10), (.95, 1.135), (1.6, 1.125), (2.1, 1.055), (2.35, .96), (2.49, .87)],
            side=[(0, .10), (.04, .065), (.18, .02), (.40, 0), (.58, .006), (.74, .028), (.88, .065), (.95, .10), (1, .145)],
            wheels=[-1.42, 1.45], radius=.36, arch=.40, arch_flat=.92, cowl=.98, rear_deck=-1.62, rake=(.10, .03), nose_round=(.75, .20), tail_round=(.85, .25), fender=.60, tuck=.14,
            cabin=dict(windshield=[.97, .50], backlight=[-1.60, -.98], height=1.655, edge=1.505, roof_half=[(-1.2, .56), (-.3, .635), (.55, .60)], bow=.16, droop=(.10, .06), wipers=False,
                       sides=[(0, .045, "body"), (.045, .43, "glass"), (.43, .475, "body"), (.475, .80, "glass"), (.80, 1, "body")], inset=.03, rear_width=.80, seat_lift=.30, rear_seat=-1.0, rear_lift=.27, rear_head=.10,
                       dash_back=.42, wheel_x=.40, wheel_tilt=.50, lining="#b9a98a", inside_back=-1.55))
    c.shell(); c.cabin()
    spec = c.inside57("#6b5236", "#9a8460", seam="#57452c", carpet="#33291c")
    b = c.body
    for z in (.70, -.30, -1.12): c.line_up(z, y0=None if z > -1 else .82)
    c.deck_line(2.24, .55); c.deck_seam(1.0, 2.24, .55); c.deck_line(-1.74, .6); c.deck_seam(-2.40, -1.74, .6)
    c.deck_strip(1.02, 2.30, .010); c.deck_strip(-2.40, -1.70, .008)
    c.fender(-1.42, .86, .985, .47, front=1.05, rear=1.5, up=.50); c.fender(1.45, .86, .975, .47, front=1.25, rear=1.25, up=.50)
    c.line_along(-1.0, 1.02, .30, CHROME, .045, .012); c.line_along(-2.0, 1.95, [(-2.0, .74), (0, .80), (1.95, .80)], CHROME, .024, .012)
    # A wide smile of bars.
    for i, (y, w) in enumerate(((.50, 1.12), (.56, 1.20), (.62, 1.16), (.68, 1.02))):
        b.tube([[x, y, c.front + .030 - .16 * abs(x / .62) ** 2.6] for x in np.linspace(-w / 2, w / 2, 17)], .017, CHROME, sides=7)
    c.grille(.94, .24, .59, bars=0, frame=.012, out=-.012)
    b.box((.06, .25, .05), (0, .60, c.front + .02), CHROME, .02)
    c.pod(.665, .80, .088, 2.43, brow=.0, deep=.34)
    for f in (1, -1): b.lathe([[0, .034], [.03, .033], [.045, 0]], (f * .665, .655, 2.40), AMBER, "z", 14)
    c.bumper(True, .44, .13, .10, .08, .60, guards=(.40,)); c.bumper(False, .44, .13, .10, .08, .60, guards=(.40,))
    c.spear(0, 1.95, 2.36, .024, .02)
    for f in (1, -1): b.lathe([[-.03, .052], [.02, .050], [.028, .042]], (f * .66, .72, -2.40), CHROME, "z", 16, -1); b.lathe([[.020, .042], [.040, .026], [.044, 0]], (f * .66, .72, -2.40), RED, "z", 14, -1)
    b.box((.16, .10, .03), (0, .73, c.back - .010), CHROME, .02)
    shield = c.shield_line()
    b.tube(shield, .012, CHROME, sides=6) # The windshield is in two halves.
    c.handles(-.02, -.90, y=.90); c.mirrors(.62, both=False); c.exhaust(-.5, y=.30)
    spec.update(plates=[[0, .44, 2.66], [0, .59, -2.53]], lamps=[[.665, .80, 2.40], [.66, .72, -2.46]], engine=1.6, hood=1.12, wipers=c.wipers())
    return c, spec, wheel57(.36, .17, .55), steering57(.215, "#5a4226", "#3a2a18")


def stepside51():
    """Tolliver Farmhand, 1951. Runs on patience."""
    c = Fifties("stepside51", length=4.86, half=[(-2.43, .70), (-.95, .72), (-.72, .80), (.5, .86), (1.5, .90), (2.43, .84)],
            low=[(-2.43, .50), (-1, .46), (-.6, .36), (1, .36), (2.43, .46)],
            shoulder=[(-2.43, 1.04), (-.8, 1.04), (-.70, 1.13), (.8, 1.13), (1.3, 1.03), (1.9, .98), (2.43, .88)],
            deck=[(-2.43, .72), (.9, 1.24), (1.5, 1.235), (2.0, 1.19), (2.3, 1.09), (2.43, .98)],
            side=[(0, .05), (.05, .025), (.35, .0), (.62, 0), (.76, .02), (.90, .055), (.96, .085), (1, .125)],
            wheels=[-1.40, 1.44], radius=.375, arch=.42, arch_flat=.95, cowl=.90, rear_deck=-.70, rake=(0, .05), nose_round=(.55, .16), tail_round=(.03, .005), fender=.50, bed=True, tuck=.10,
            cabin=dict(windshield=[.87, .52], backlight=[-.66, -.60], height=1.86, edge=1.735, roof_half=[(-.62, .57), (0, .635), (.55, .61)], bow=.12, droop=(.05, .06), wipers=False,
                       sides=[(0, .07, "body"), (.07, .72, "glass"), (.72, 1, "body")], inset=.03, rear_width=.92, dash_back=.32, seat_lift=.36, seat_tall=.48, raised=.13, wheel_x=.38, wheel_tilt=.66, lining="#8d8a78", inside_back=-.62))
    c.shell(); c.cabin()
    spec = c.inside57("#4b4a3c", "#6d5b3e", seam="#3a3122", carpet="#26241d")
    b = c.body; wood = mat("#7a5a36", .8)
    y0, x0 = .72, .69
    for f in (1, -1):
        b.box((.045, 1.03 - y0, 1.66), (f * x0, (1.03 + y0) / 2, -1.585), PAINT); b.tube([[f * x0, 1.045, -.77], [f * x0, 1.045, -2.41]], .024, PAINT, sides=8)
        for z in (-.80, -1.40, -2.0, -2.38): b.box((.05, .30, .05), (f * (x0 + .012), .88, z), PAINT, .012)
        b.box((.20, .035, .26), (f * .80, .50, -.80), BLACK, .01); b.box((.20, .035, .34), (f * .80, .50, -2.17), BLACK, .01) # Steps.
    for x in np.linspace(-.60, .60, 8): b.box((.158, .025, 1.66), (x, y0, -1.585), wood, .004)
    for x in np.linspace(-.515, .515, 7): b.box((.018, .010, 1.66), (x, y0 + .013, -1.585), STEEL)
    b.box((1.36, .32, .04), (0, .88, -.75), PAINT); b.box((1.40, .34, .045), (0, .875, -2.41), PAINT, .012)
    for y in (.80, .95): c.plate((1.2, .02, .02), (0, y, .004), PAINT, .008, front=False)
    for f in (1, -1): b.tube([[f * .69, 1.0, -2.41], [f * .60, .90, -2.44], [f * .69, .80, -2.41]], .006, STEEL, sides=5)
    c.fender(-1.40, .66, .955, .49, front=1.10, rear=1.12, up=.53)
    c.fender(1.44, .84, .965, .49, front=1.28, rear=1.35, up=.55)
    c.line_up(.66); c.line_up(-.44); c.deck_line(2.30, .46); c.deck_seam(.94, 2.30, .46); c.deck_strip(.95, 2.36, .009)
    for i in range(5): c.plate((1.22 - .05 * abs(i - 2), .034, .05), (0, .55 + .072 * i, .012), IVORY, .012)
    c.plate((1.10, .38, .01), (0, .69, .0), BLACK, .003); c.plate((.36, .05, .03), (0, .945, .0), CHROME, .012)
    c.pod(.675, .80, .092, 2.42, brow=0, deep=.36)
    for f in (1, -1): b.lathe([[0, .036], [.025, .034], [.035, 0]], (f * .69, .635, 2.38), AMBER, "z", 14)
    c.bumper(True, .44, .13, .07, .09, .30, m=IVORY)
    b.box((1.30, .13, .05), (0, .50, -2.50), IVORY, .02)
    b.tube([[.80, .74, -2.43], [.80, .76, -2.47]], .012, BLACK); b.lathe([[-.03, .045], [.02, .044], [.026, .038]], (.80, .76, -2.45), BLACK, "z", 14, -1); b.lathe([[.02, .038], [.034, .02], [.036, 0]], (.80, .76, -2.45), RED, "z", 14, -1)
    # What is in the bed: a crate, a coil of rope, a spare.
    b.box((.46, .26, .32), (-.38, y0 + .145, -1.02), mat("#9a7a4c", .85), .004)
    for k in range(3): b.box((.47, .05, .33), (-.38, y0 + .06 + .085 * k, -1.02), mat("#7d6038", .85), .003)
    for k in range(4):
        a = np.linspace(0, 2 * np.pi, 19); b.tube(np.stack([.36 + np.cos(a) * (.17 - .008 * k), a * 0 + y0 + .03 + .032 * k, -1.02 + np.sin(a) * (.17 - .008 * k)], 1), .018, mat("#b59a68", .95), sides=5, caps=False)
    b.lathe([[0, .20], [.02, .34], [.10, .365], [.16, .34], [.17, .20], [.08, .19]], (.10, y0 + .02, -1.95), RUBBER, "y", 26); b.lathe([[.02, .20], [.07, .19], [.06, .06], [.07, 0]], (.10, y0 + .02, -1.95), IVORY, "y", 20)
    c.handles(-.28, y=1.02); c.mirrors(.62); c.exhaust(-.5, y=.36)
    spec.update(plates=[[0, .47, 2.60], [.34, .50, -2.53]], lamps=[[.675, .80, 2.38], [.80, .76, -2.49]], engine=1.55, hood=1.225, wipers=c.wipers())
    return c, spec, wheel57(.375, .17, .0, "#e6dcc4", "dog"), steering57(.22, "#1d1c1a", "#26241f")


def woodie49():
    """Corvane Homestead, 1949: a station wagon with a real wooden body, varnished every spring."""
    c = Fifties("woodie49", length=5.06, half=[(-2.53, .875), (-1.4, .935), (0, .935), (1.45, .94), (2.53, .86)],
            low=[(-2.53, .40), (-1.9, .30), (0, .27), (1.9, .30), (2.53, .40)],
            shoulder=[(-2.53, .985), (-1, 1.0), (.8, 1.0), (1.7, .975), (2.2, .94), (2.53, .87)],
            deck=[(-2.53, .985), (.9, 1.09), (1.6, 1.085), (2.15, 1.02), (2.53, .88)],
            side=[(0, .10), (.04, .06), (.18, .02), (.40, 0), (.62, .004), (.80, .02), (.92, .045), (.97, .07), (1, .10)],
            wheels=[-1.42, 1.46], radius=.36, arch=.40, arch_flat=.92, cowl=.96, rear_deck=-2.46, rake=(.02, .03), nose_round=(.55, .16), tail_round=(.10, .03), fender=.60, tuck=.13,
            cabin=dict(windshield=[.94, .46], backlight=[-2.49, -2.36], height=1.665, edge=1.56, roof_half=[(-2.4, .66), (0, .675), (.5, .64)], bow=.12, droop=(.04, .05), wipers=False,
                       sides=[(0, .035, "body"), (.035, .32, "glass"), (.32, .35, "roof"), (.35, .60, "glass"), (.60, .63, "roof"), (.63, .955, "glass"), (.955, 1, "roof")], inset=.05, rear_width=.94,
                       roof_mat=mat("#c79a55", .45), seat_lift=.29, rear_seat=-1.0, rear_lift=.27, cargo=[-2.42, -1.36], inside_back=-2.42, dash_back=.42, wheel_x=.41, wheel_tilt=.46, lining="#b98f55"))
    c.shell(); c.cabin()
    spec = c.inside57("#7c2f22", "#b98a5a", seam="#5a3a22", carpet="#2c1d14")
    b = c.body
    dark, dark2, pale = mat("#6e3a18", .38, .0), mat("#7d4620", .38), mat("#c79a55", .36)
    # Mahogany panels in an ash frame.
    posts = (.66, .0, -.36, -1.10, -1.90, -2.50)
    c.field(-2.50, .66, .43, .955, dark, .004, 40)
    for i, z in enumerate(np.arange(-2.46, .64, .085)): c.field(z, z + .040, .44, .95, dark2, .0046, 3, 6)
    for y in (.425, .955): c.arched_strip(-2.51, .67, [(-2.51, y), (.67, y)], .052, pale, .018)
    c.arched_strip(-2.51, .67, [(-2.51, .70), (.67, .70)], .036, pale, .016)
    for z in posts: c.frame_post(z, .055, .42, .97, pale)
    b.box((1.52, .46, .03), (0, .70, c.back - .012), dark, .006)
    for y in (.485, .93): b.box((1.58, .055, .045), (0, y, c.back - .018), pale, .01)
    for x in (-.76, -.26, .26, .76): b.box((.05, .47, .042), (x, .71, c.back - .018), pale, .01)
    c.line_up(.68); c.line_up(-.33); c.line_up(-1.12, y0=.80)
    c.deck_line(2.30, .55); c.deck_seam(.99, 2.30, .55); c.deck_strip(1.0, 2.36, .010)
    for i, w in enumerate((1.06, 1.14, 1.10)): b.tube([[x, .52 + .075 * i, c.front + .028 - .10 * abs(x / .6) ** 3] for x in np.linspace(-w / 2, w / 2, 15)], .020, CHROME, sides=7)
    c.grille(1.0, .22, .595, bars=0, posts=12, frame=.012, out=-.010)
    b.lathe([[0, .085], [.02, .083], [.05, .055], [.08, .03], [.085, 0]], (0, .595, c.front + .02), CHROME, "z", 22)
    c.pod(.69, .80, .088, 2.51, brow=.05, deep=.34)
    for f in (1, -1): b.lathe([[0, .034], [.03, .033], [.042, 0]], (f * .70, .655, 2.47), AMBER, "z", 14)
    c.bumper(True, .44, .13, .10, .08, .55, guards=(.38,)); c.bumper(False, .44, .13, .10, .08, .5, guards=(.38,))
    for f in (1, -1): b.lathe([[-.02, .046], [.03, .045], [.036, .038]], (f * .80, .80, c.back - .02), CHROME, "z", 14, -1); b.lathe([[.03, .038], [.05, .02], [.053, 0]], (f * .80, .80, c.back - .02), RED, "z", 14, -1)
    for f in (1, -1): b.tube([[f * .50, 1.66, -2.05], [f * .50, 1.72, -2.0], [f * .50, 1.72, -.45], [f * .50, 1.66, -.40]], .012, CHROME, sides=6)
    for z in np.linspace(-1.9, -.55, 6): b.box((1.02, .018, .06), (0, 1.715, z), pale, .005)
    b.box((.62, .20, .42), (.12, 1.83, -1.45), mat("#7b4a2a", .6), .03); b.box((.635, .022, .43), (.12, 1.85, -1.45), mat("#c9a35c", .5), .004); b.box((.46, .15, .34), (-.10, 1.80, -.88), mat("#39536b", .6), .03) # Bags on the roof.
    b.tube(c.shield_line(), .012, CHROME, sides=6)
    c.handles(-.05, -.86, y=.86); c.mirrors(.62, both=False); c.exhaust(-.5, y=.29)
    spec.update(plates=[[0, .44, 2.70], [0, .60, -2.60]], lamps=[[.69, .80, 2.48], [.80, .80, -2.58]], engine=1.6, hood=1.08, wipers=c.wipers())
    return c, spec, wheel57(.36, .17, .5), steering57(.215, "#e6d6b0", "#7c2f22")


# Small helpers that need the finished loft --------------------------------------------------


def arched_strip(self, z0, z1, y, tall=.022, m=CHROME, out=.012):
    """Like line_along, but it stops at the wheels where it would cross an opening."""
    h = curve(y); zs = np.linspace(z0, z1, 34 if self.plain else 60)
    for f in (1, -1):
        run = []
        for z in list(zs) + [None]:
            if z is not None and float(h(z)) - tall / 2 > self.section(z)[1]:
                c = float(h(z)); q = [(tall / 2, -.002), (tall * .3, out * .85), (0, out), (-tall * .3, out * .85), (-tall / 2, -.002)]
                run.append([[f * (self.x_at(z, c + d) + o), c + d, z] for d, o in q])
            elif run:
                if len(run) > 1: self.body.grid(run, m, 70.0)
                run = []


def frame_post(self, z, wide, y0, y1, m):
    for f in (1, -1):
        ys = np.linspace(max(y0, self.section(z)[1] + .01), y1, 9)
        if ys[0] > y1 - .05: continue
        rows = [[[f * (self.x_at(np.clip(z + d, self.back, self.front), y) + o), y, z + d] for y in ys] for d, o in ((-wide / 2, 0), (-wide * .35, .017), (wide * .35, .017), (wide / 2, 0))]
        self.body.grid(rows, m, 60.0)


def deck_strip(self, z0, z1, r, m=CHROME):
    self.body.tube([[0, float(self.deck_y(z, 0)) + r * .4, z] for z in np.linspace(z0, z1, 14)], r, m, sides=6)


def shield_line(self):
    c = self.k["cabin"]; w = c["windshield"]
    a, b = np.array([0, float(self.deck(w[0])) + .0, w[0]]), np.array([0, c["height"] - 1.35 * c["droop"][1], w[1]])
    return [lerp(a, b, t) + [0, 0, .035 * np.sin(np.pi * t) + .006] for t in np.linspace(0, 1, 7)]


def wipers(self):
    """Where the two wipers turn, which way the glass leans, and how long they are."""
    c = self.k["cabin"]; w = c["windshield"]; high = c["height"] - float(self.deck(w[0]))
    p = 3.2 if c.get("open") else 2
    return dict(at=[[x, float(self.deck(w[0])) + .012, w[0] - c["bow"] * (abs(x) / .85) ** p + .022] for x in (.40, -.28)], lean=float(np.arctan2(w[0] - w[1], high)), long=min(high * .92, .40))


for helper in (arched_strip, frame_post, deck_strip, shield_line, wipers): setattr(Fifties, helper.__name__, helper)
Fifties.along_wipers = lambda self: None

CARS = {"star57": star57, "hardtop57": lambda: star57(True), "dome48": dome48, "stepside51": stepside51, "woodie49": woodie49}

if __name__ == "__main__":
    write(CARS, sys.argv[1:])
