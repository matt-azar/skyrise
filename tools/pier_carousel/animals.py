#!/usr/bin/env python3
"""Carves the Grand Carousel's animals and chariots into art/models/pier_carousel/<name>.glb.

  tools/pier_carousel/animals.py [NAME ...] [--sketch DIR]

The pole goes through the origin, which is in the middle of the body's height. Animals look
toward -Z, and their finer side, which people see from outside, is +X.
Below, f is forward, u is up and x is outward.
"""
import sys
from sculpt import *

WHITE, BONE = rgb("e4dac6"), rgb("cdbd9c")
GOLD, BRASS, TOOTH, RED = rgb("b8924a"), rgb("b99a5c"), rgb("ddcfae"), rgb("8f2f2a")
STEP = 0.0075


def P(f, u, x=0.0):
    return np.array([x, u, -f], float)


def swing(angle):
    """The way a bone points, in degrees forward from straight down."""
    a = math.radians(angle)
    return P(math.sin(a), -math.cos(a))


class Beast:
    """One animal: its body, what it wears, and the finished mesh."""

    def __init__(self, coat, low=(-0.3, -0.95, -1.0), high=(0.3, 0.95, 0.95)):
        self.body, self.mesh, self.coat = Clay(low, high, STEP), Mesh(), coat
        self.marks = [] # (function of points, color): paint over the coat.
        self.hidden = np.full_like(self.body.field, 1.0) # What the saddle and blanket cover.

    def ground(self, points):
        """f, u and x of points."""
        return -points[..., 2], points[..., 1], points[..., 0]

    def skin(self, faces):
        def shade(p, n):
            c = np.tile(self.coat, (len(p), 1))
            for where, color in self.marks:
                w = np.clip(where(p), 0, 1)[:, None]
                c = c * (1 - w) + np.asarray(color) * w
            return c
        self.mesh.surface(self.body, self.coat, faces=faces, shade=shade, under=self.hidden)

    def wear(self, region, thick, color, kind=LEATHER, faces=500):
        """Something thin that lies on the body wherever `region` is below 0."""
        if not hasattr(self, "_p"):
            self._p = self.body.points()
        f, u, x = self.ground(self._p)
        zone = region(f, u, x)
        out = np.maximum(np.maximum(self.body.field - thick, zone), -self.body.field - 0.012)
        self.mesh.surface(self.body, color, kind, faces, out.astype(np.float32), over=self.body.field)

    def eye(self, at, r, out, color=rgb("2a1509")):
        """A glass eye in a painted lid."""
        out = unit(out)
        at = np.array(at)
        self.mesh.ball(at, r, rgb("d8cdb4"), GLASS, 8)
        self.mesh.ball(at + out * r * 0.45, r * 0.72, color, GLASS, 8)
        side = unit(np.cross(out, [0, 1, 0]))
        up = np.cross(side, out)
        ring = [at + (side * math.cos(a) * 1.15 + up * math.sin(a) * 0.85) * r + out * r * 0.45 for a in np.linspace(0, math.tau, 13)]
        self.mesh.tube(ring, r * 0.2, self.coat * 0.45, PAINT, 5, open_=0.9)

    def jewel(self, at, r, color):
        out = self.body.slope(np.array([at]))[0]
        at = self.body.hug([at], 0.009)[0]
        self.mesh.ball(at, r * 1.45, GOLD, GILT, 6, squash=(0.6, 1, 1) if abs(out[0]) > 0.6 else (1, 1, 0.6))
        self.mesh.ball(at + out * r * 0.55, r, color, GLASS, 6)

    def saddle(self, seat, blanket, trim, f=-0.13, top=0.16, half=0.17, down=0.09):
        """A saddle whose seat is at f, on a blanket with a gold hem."""
        low = top - 0.29 - down
        hem = lambda F, U, X: np.maximum(np.abs(F - f) - (half + 0.075) - 0.02 * np.cos(U * 46), np.maximum(low + 0.035 * np.abs(np.sin((F - f) * 21)) - U, U - top - 0.16))
        self.wear(hem, 0.014, blanket, PAINT, 700)
        self.hidden = np.minimum(self.hidden, hem(*self.ground(self._p)) + 0.02)
        self.wear(lambda F, U, X: np.maximum(hem(F, U, X), -hem(F, U, X) - 0.022), 0.02, trim, GILT, 520)
        flap = lambda F, U, X: np.minimum(np.hypot((F - f) / half, np.maximum(top - 0.05 - U, 0) / 0.21) - 1, 9) * half
        swell = lambda F: 0.03 + 0.055 * np.exp(-((F - f + half * 0.95) / 0.045) ** 2) + 0.045 * np.exp(-((F - f - half * 0.9) / 0.035) ** 2)
        self._seat(flap, swell, seat, top)
        self.wear(lambda F, U, X: np.maximum(np.abs(F - f - 0.05) - 0.02, -0.32 - U), 0.008, seat * 0.6, LEATHER, 260) # Girth
        for s in (-1, 1): # Stirrups
            a = self.body.hug([P(f + 0.06, top - 0.1, s * 0.12), P(f + 0.07, top - 0.2, s * 0.17), P(f + 0.08, top - 0.32, s * 0.19)], 0.034)
            a[2][0] = a[1][0] + s * 0.012
            self.mesh.tube(a, 0.009, seat * 0.55, LEATHER, 5)
            c = a[2]
            self.mesh.tube([c + P(math.sin(t) * 0.045, -0.05 + math.cos(t) * 0.05) for t in np.linspace(-2.2, 2.2, 9)], 0.006, BRASS, GILT, 4)
            self.mesh.box((0.05, 0.012, 0.085), c + P(0, -0.085), BRASS * 0.8, GILT, 0.004)

    def _seat(self, flap, swell, color, top):
        F, U, X = self.ground(self._p if hasattr(self, "_p") else self.body.points())
        out = np.maximum(np.maximum(self.body.field - swell(F) * np.clip((U - top + 0.2) / 0.16, 0.8, 1), flap(F, U, X)), -self.body.field - 0.012)
        # Rounded edges: look a little inside the sharp field.
        from scipy.ndimage import gaussian_filter
        self.mesh.surface(self.body, color, LEATHER, 1000, gaussian_filter(out.astype(np.float32), 0.9), over=self.body.field)

    def finish(self, name, faces):
        self.skin(faces)
        self.pole()
        return self.mesh

    pole_top = 2.05 # From the origin up to the crank.

    def pole(self, bottom=-1.32):
        """A twisted brass pole. It turns three leaves around as it climbs."""
        sleeve, top = 0.3, self.pole_top
        rows = []
        for h in np.linspace(sleeve, top - 0.3, 42):
            rows.append([(math.cos(a) * r, h, math.sin(a) * r) for a in np.arange(9) / 9 * math.tau
                         for r in [0.0185 + 0.0055 * math.cos(3 * (a - h * 17))]])
        self.mesh.grid(rows, BRASS, GILT, ring=True, rub=0.7, flip=True)
        self.mesh.tube([(0, top - 0.31, 0), (0, top, 0)], 0.018, rgb("55504a"), GILT, 8)
        self.mesh.tube([(0, bottom, 0), (0, sleeve + 0.01, 0)], 0.022, BRASS, GILT, 9)
        for h in (sleeve, top - 0.3):
            self.mesh.turned([[0.022, -0.02], [0.034, -0.008], [0.034, 0.008], [0.022, 0.02]], GOLD, GILT, 10, (0, h, 0))


# --- Horses

def leg(clay, hip, knee, angles, fore, x, coat_out, thin=1.0):
    """From the shoulder or hip down. `angles` point the forearm, the cannon and the pastern."""
    long = (0.225, 0.165, 0.075) if fore else (0.235, 0.205, 0.075)
    a = np.array(hip)
    b = np.array(knee)
    clay.bone(a, b, 0.098 if fore else 0.125, 0.066 if fore else 0.082, 0.07, 0.72)
    c = b + swing(angles[0]) * long[0]
    clay.bone(b, c, (0.062 if fore else 0.075) * thin, 0.036 * thin, 0.035)
    d = c + swing(angles[1]) * long[1]
    if fore:
        clay.ball(c, 0.043, 0.02)
    else: # The point of the hock
        clay.bone(c - swing(angles[0]) * 0.02 - swing(angles[0] + 90) * 0.018, c, 0.03, 0.042, 0.02)
    clay.bone(c, d, 0.032 * thin, 0.026, 0.015)
    back = unit(swing(angles[1] - 90))
    clay.bone(c + back * 0.014, d + back * 0.018, 0.016, 0.02, 0.012) # Tendon
    clay.ball(d, 0.036, 0.02)
    e = d + swing(angles[2]) * long[2]
    clay.bone(d, e, 0.028, 0.034, 0.012)
    coat_out.append((d, e, swing(angles[2])))


POSES = {
    # Forearm, cannon and pastern of each leg, neck points (f, u), head angle below level, and mouth.
    "leap": {"fore": [(78, -62, -95), (48, -82, -110)], "hind": [(-62, -40, -72), (-30, 6, -36)], "neck": [(0.27, 0.10), (0.425, 0.26), (0.50, 0.44), (0.485, 0.565)], "head": 50, "open": 0.022},
    "star": {"fore": [(66, -40, -80), (84, -70, -100)], "hind": [(-36, 0, -40), (-66, -48, -78)], "neck": [(0.27, 0.11), (0.405, 0.30), (0.45, 0.49), (0.43, 0.62)], "head": 20, "open": 0.034},
    "tuck": {"fore": [(60, -88, -118), (74, -76, -104)], "hind": [(-28, 22, -26), (-54, -14, -52)], "neck": [(0.27, 0.10), (0.43, 0.25), (0.545, 0.41), (0.56, 0.51)], "head": 68, "open": 0.012},
    "stretch": {"fore": [(88, 52, 38), (70, 20, -20)], "hind": [(-70, -56, -84), (-46, -24, -58)], "neck": [(0.27, 0.10), (0.44, 0.24), (0.575, 0.36), (0.63, 0.43)], "head": 30, "open": 0.028},
}


def forehand(beast, pose, shoulders=0.0):
    """Chest, neck and head, which the hippocampus has too. Returns the head's own axes."""
    c = beast.body
    c.ball(P(0.255, 0.01), 0.168, 0.05, 0.92)
    neck = pose["neck"]
    c.chain([[0, u, -f, r] for (f, u), r in zip(neck, (0.158, 0.122, 0.092, 0.074))], 0.05, 0.66)
    crest = [(f - 0.055 * math.sin(i), u + 0.03 * i) for i, (f, u) in enumerate(neck)]
    c.chain([[0, u + 0.02, -f + 0.055, r] for (f, u), r in zip(neck, (0.09, 0.066, 0.052, 0.045))], 0.04, 0.45) # The crest
    for s in (-1, 1):
        c.bone(P(neck[0][0] + 0.07, neck[0][1] - 0.02, s * 0.075), P(neck[2][0] + 0.03, neck[2][1] - 0.02, s * 0.04), 0.035, 0.022, 0.05) # Muscle down the neck
        c.egg(P(0.24, 0.02, s * 0.105), (0.05, 0.13, 0.085), 0.05) # Shoulder blade
        c.egg(P(0.335, -0.035, s * 0.06), (0.06, 0.08, 0.06), 0.03) # Breast
    # The head. It turns a little outward, to be looked at.
    a, yaw = math.radians(pose["head"]), math.radians(pose.get("turn", 12))
    ahead = P(math.cos(yaw), 0, math.sin(yaw))
    S = P(-math.sin(yaw), 0, math.cos(yaw))
    L, D = ahead * math.cos(a) - np.array([0, 1, 0]) * math.sin(a), ahead * math.sin(a) + np.array([0, 1, 0]) * math.cos(a)
    poll = P(*neck[-1])
    big = 1.1
    L, D, S = L * big, D * big, S * big # Sizes along the head are measured in these.
    H = lambda l, d, s=0.0: poll + L * l + D * d + S * s
    gape = pose["open"]
    c.ball(H(0.03, 0.0), 0.074, 0.04, 0.78, S)
    c.bone(H(0.06, 0.018), H(0.2, 0.004), 0.06, 0.044, 0.035, 0.74, S)
    c.bone(H(0.2, 0.004), H(0.325, -0.004), 0.044, 0.037, 0.03, 0.74, S)
    c.ball(H(0.345, -0.008), 0.042, 0.025, 0.86, S)
    c.ball(H(0.372, -0.028), 0.024, 0.02, 1.1, S)
    for s in (-1, 1):
        c.egg(H(0.115, -0.06, s * 0.026), (0.026, 0.066, 0.078), 0.02, [S, D, L]) # Cheek
        c.bone(H(0.09, 0.034, s * 0.043), H(0.15, 0.022, s * 0.04), 0.013, 0.009, 0.014) # Brow
        c.bone(H(0.17, -0.02, s * 0.036), H(0.27, -0.022, s * 0.028), 0.007, 0.004, 0.02) # Cheekbone
        c.ball(H(0.355, 0.012, s * 0.026), 0.02, 0.014)
    c.bone(H(0.14, -0.1), H(0.315, -0.07 - gape), 0.034, 0.02, 0.03, 0.85, S)
    c.ball(H(0.33, -0.074 - gape), 0.022, 0.012, 1.0, S)
    c.bone(H(0.235, -0.05 - gape * 0.4), H(0.42, -0.053 - gape * 0.6), 0.004, 0.006 + gape * 0.55, 0.01, 6.0, S, carve=True)
    for s in (-1, 1):
        c.bone(H(0.356, 0.014, s * 0.05), H(0.366, 0.004, s * 0.032), 0.0125, 0.006, 0.006, carve=True)
        c.ball(H(0.118, 0.016, s * 0.064), 0.021, 0.012, carve=True)
        up = unit(D * 0.9 - L * 0.55 + S * s * 0.18)
        root = H(-0.015, 0.05, s * 0.036)
        c.bone(root, root + up * 0.062, 0.0235, 0.0225, 0.015, 0.8, S)
        c.bone(root + up * 0.06, root + up * 0.115, 0.0225, 0.004, 0.012, 0.8, S)
        c.bone(root + up * 0.035 + (L + S * s) * 0.017, root + up * 0.088 + (L + S * s) * 0.01, 0.012, 0.005, 0.006, carve=True)
    for s in (-1, 1):
        beast.eye(H(0.118, 0.016, s * 0.047), 0.0195, S * s + D * 0.15 + L * 0.15)
    m = beast.mesh
    m.box((0.036, 0.013, 0.05), H(0.342, -0.04), TOOTH, GLASS, 0.004, np.stack([S, D, L], 1), open_=0.8)
    m.box((0.032, 0.012, 0.046), H(0.33, -0.054 - gape), TOOTH, GLASS, 0.004, np.stack([S, D, L], 1), open_=0.8)
    m.bone = None
    m.tube([H(0.24, -0.06 - gape * 0.4), H(0.3, -0.05 - gape * 0.55), H(0.345, -0.047 - gape * 0.7)], [0.014, 0.016, 0.008], RED * 0.9, GLASS, 6, 2, open_=0.6)
    beast.head = (H, L, D, S, gape, poll)
    dark = beast.coat * 0.42 + rgb("4a3a34") * 0.2
    beast.marks.append((lambda p: (((p - poll) @ L) - 0.27) / 0.09 * (np.linalg.norm(p - poll, axis=1) < 0.47), dark if beast.coat.mean() < 0.75 else rgb("a98d84")))
    beast.marks.append((lambda p: 1.6 - np.linalg.norm((p - H(0.36, 0.008)) @ np.stack([L, D, S * 0.6], 1), axis=1) / 0.017, dark * 0.6))
    return H


def bridle(beast, color, gem):
    H, L, D, S, gape, poll = beast.head
    points = beast._p
    q = points - poll.astype(np.float32)
    l, d, s = q @ L.astype(np.float32), q @ D.astype(np.float32), q @ S.astype(np.float32)
    near = np.linalg.norm(q, axis=-1) - 0.42
    put = lambda zone, t, faces: beast.wear(lambda f, u, x: np.maximum(zone, near), t, color, LEATHER, faces)
    put(np.maximum(np.abs(l - 0.225) - 0.0105, np.abs(s) - 0.08), 0.007, 240) # Noseband
    put(np.maximum(np.abs(l - 0.02 + 0.45 * d) - 0.011, d + l * 0.2 - 0.3), 0.007, 260) # Crown and throat
    put(np.maximum(np.maximum(np.abs(l - 0.072) - 0.0095, 0.02 - d), np.abs(s) - 0.07), 0.007, 120) # Browband
    put(np.maximum(np.maximum(np.abs(d + 0.035 + 0.12 * (l - 0.05)) - 0.0085, np.abs(l - 0.15) - 0.1), 0.012 - np.abs(s)), 0.007, 260) # Cheek straps
    beast.jewel(H(0.075, 0.045), 0.013, gem)
    reins = []
    for side in (-1, 1):
        beast.jewel(H(0.225, -0.045, side * 0.04), 0.009, GOLD)
        ring = H(0.268, -0.062 - gape * 0.4, side * 0.047)
        beast.mesh.tube([ring + (L * math.cos(a) + D * math.sin(a)) * 0.019 for a in np.linspace(0, math.tau, 11)], 0.004, BRASS, GILT, 5)
        reins.append(ring)
    beast.mesh.tube([reins[0], reins[1]], 0.006, BRASS, GILT, 5)
    for ring, side in zip(reins, (-1, 1)):
        hold = P(0.025, 0.23, side * 0.03)
        way = [ring + (hold - ring) * t + np.array([side * 0.075 * math.sin(t * math.pi), -0.07 * math.sin(t * math.pi), 0]) for t in np.linspace(0, 1, 9)]
        beast.mesh.tube(beast.body.hug(way, 0.011), 0.0065, color, LEATHER, 5, 2)


def mane(beast, color, side=1, wild=1.0, locks=15, seed=0, pose=None):
    """Two rows of carved locks from the poll to the withers, and a forelock."""
    dice = np.random.default_rng(seed)
    c = beast.body
    top = pose["neck"][3]
    middle = curve([(top[0] + 0.015, top[1] + 0.06)] + [(f, u) for f, u in pose["neck"][::-1]] + [(0.16, 0.0)], 8)
    middle = middle[: int(len(middle) * 0.86)]
    crest = []
    for i, (f, u) in enumerate(middle): # Come in from behind until the neck is there.
        along = middle[min(i + 1, len(middle) - 1)] - middle[max(i - 1, 0)]
        back = unit(P(*(np.array([along[1], -along[0]]) if along[1] < 0 else np.array([-1.0, 0.6]))))
        at = P(f, u) + back * 0.24
        for _ in range(30):
            at = at - back * min(max(float(c.at(at[None])[0]), 0) * 0.8, 0.02)
        crest.append((-at[2], at[1]))
    neck = np.array(crest)
    for row in (0, 1):
        for i in range(locks):
            t = (i + 0.5 * row + 0.1) / locks
            f, u = [np.interp(t * (len(neck) - 1), np.arange(len(neck)), neck[:, k]) for k in (0, 1)]
            long = (0.235 if row == 0 else 0.15) * (0.75 + 0.5 * math.sin(math.pi * min(t + 0.2, 1))) * dice.uniform(0.85, 1.15)
            sweep = wild * dice.uniform(0.02, 0.4)
            root = np.array([0.0, u, -f])
            path = [root + np.array([-0.012 * side, -0.02, 0])]
            for q in (0.12, 0.35, 0.6, 0.82, 1.0):
                wave = 0.018 * math.sin(q * 6.5 + i * 0.9 + row)
                path.append(root + np.array([side * (0.055 * math.sin(min(q * 3, 1.57)) + 0.05 * q + 0.014 * (1 - row)), 0.024 * math.sin(min(q * 6, 3.1)) - long * q * (1.05 - 0.35 * sweep), (long * q ** 1.3 * sweep + wave - 0.03 * math.sin(q * 2.2))]))
            path = np.vstack([path[:1], c.hug(path[1:], 0.012 + 0.013 * row)])
            out = c.slope(path)
            out[0] = [side * 0.3, 1, 0]
            beast.mesh.lock(path, dice.uniform(0.058, 0.074), 0.03, color * dice.uniform(0.85, 1.1), out, clay=c, steps=2, sides=5)
    for i in range(locks): # A short row over the crest, so that a rider sees no bare neck
        t = (i + 0.3) / locks
        f, u = [np.interp(t * (len(neck) - 1), np.arange(len(neck)), neck[:, k]) for k in (0, 1)]
        long = dice.uniform(0.07, 0.11)
        path = c.hug([P(f + 0.01, u, 0.03 * side), P(f, u, -0.012 * side), P(f - 0.015, u - long * 0.5, -0.05 * side), P(f - 0.05, u - long, -0.062 * side)], 0.014)
        beast.mesh.lock(path, 0.072, 0.024, color * dice.uniform(0.85, 1.08), c.slope(path), clay=c, steps=2, sides=5)
    H, L, D, S, _, _ = beast.head
    for i in range(6):
        s = (i - 2.5) / 2.5
        path = [H(-0.045, 0.06, s * 0.012), H(-0.005, 0.088, s * 0.02), H(0.045, 0.078, s * 0.03), H(0.095, 0.058, s * 0.036 + 0.006), H(0.135 + 0.02 * math.cos(i * 2), 0.046, s * 0.03 + 0.012)]
        beast.mesh.lock(path, 0.03, 0.018, color * dice.uniform(0.88, 1.08), D, clay=c, steps=1, sides=5)


def tail(beast, color, dock=(-0.52, 0.09), seed=0, up=1.0, locks=9):
    dice = np.random.default_rng(seed + 50)
    for i in range(locks):
        a = i / locks * math.tau
        w, v = math.cos(a) * 0.038, math.sin(a) * 0.034
        long = dice.uniform(0.8, 1.08)
        path = [P(dock[0] + 0.05, dock[1] - 0.005, w * 0.3)]
        for t, (f, u) in zip((0.2, 0.42, 0.66, 0.84, 1.0), ((-0.05, 0.05 * up), (-0.145, 0.02), (-0.215, -0.14), (-0.245, -0.31), (-0.35, -0.43))):
            fat = 0.45 + math.sin(t * 2.6) * 1.0
            path.append(P(dock[0] + f * long - v * fat * 0.8, dock[1] + u * long + v * fat * 0.7, w * fat + 0.012 * math.sin(t * 7 + i)))
        out = [p - np.mean([P(dock[0] + 0.05, dock[1]), P(dock[0] - 0.22, dock[1] - 0.25)], 0) for p in path]
        out = [unit(np.array([math.cos(a), math.sin(a) * 0.6, math.sin(a) * 0.8]) + 1e-3) for _ in path]
        beast.mesh.lock(path, 0.056, 0.034, color * dice.uniform(0.82, 1.1), out, clay=None, steps=2, sides=5)


def horse(coat, hair, seat, cloth, strap, gem, pose="leap", dapple=0.0, socks=None, blaze=False, turn=12, side=1, seed=0, breast="jewels", hoof=rgb("3b332c")):
    pose = {**POSES[pose], "turn": turn}
    it = Beast(coat, (-0.27, -0.72, -1.06), (0.33, 0.88, 0.76))
    c = it.body
    c.bone(P(0.2, 0.0), P(-0.24, 0.005), 0.172, 0.162, 0.05, 0.98)
    c.egg(P(-0.02, -0.055), (0.158, 0.14, 0.26), 0.05) # Belly
    c.ball(P(-0.375, 0.035), 0.158, 0.06, 0.98)
    c.bone(P(0.12, 0.12), P(-0.4, 0.13), 0.06, 0.07, 0.06, 0.8) # Back
    c.bone(P(-0.5, 0.1), P(-0.56, 0.1), 0.045, 0.025, 0.03)
    for s in (-1, 1):
        c.egg(P(-0.36, 0.03, s * 0.08), (0.085, 0.125, 0.125), 0.045) # Haunch
    ends = []
    for s, angles in zip((1, -1), pose["fore"]):
        up = math.radians(angles[0] * 0.45 + 6)
        leg(c, P(0.235, -0.04, s * 0.095), P(0.235 + 0.135 * math.sin(up), -0.04 - 0.135 * math.cos(up), s * 0.092), angles, True, s, ends)
    for s, angles in zip((1, -1), pose["hind"]):
        leg(c, P(-0.375, -0.02, s * 0.085), P(-0.31 - 0.02 * (angles[0] < -40), -0.175, s * 0.1), angles, False, s, ends)
    forehand(it, pose)
    if socks is not None:
        for d, e, way in ends:
            it.marks.append((lambda p, d=d, way=way: ((p - d) @ way + 0.085) / 0.012 * (np.linalg.norm(p - d, axis=1) < 0.17), socks))
    if dapple:
        dice = np.random.default_rng(seed + 9)
        spots = np.stack([dice.uniform(-0.3, 0.3, 260), dice.uniform(-0.25, 0.3, 260), dice.uniform(-0.45, 0.56, 260)], 1)
        spots = it.body.hug(spots[np.abs(c.at(spots)) < 0.06], 0.0)
        def dots(p):
            from scipy.spatial import cKDTree
            near, _ = cKDTree(spots).query(p)
            return np.clip(1.5 - near / 0.022, 0, 1) * dapple
        it.marks.insert(0, (dots, WHITE))
    if blaze:
        H, L, D, S, _, poll = it.head
        it.marks.append((lambda p: np.clip((0.014 - np.abs((p - poll) @ S)) / 0.006, 0, 1) * (((p - poll) @ D) > 0.0) * (((p - poll) @ L) > 0.05), WHITE))
        # Hooves, with an iron shoe
    for d, e, way in ends:
        ahead = unit(np.cross([1, 0, 0], way)) * -1
        rows = []
        for t, r in ((0.0, 0.034), (0.012, 0.041), (0.05, 0.051), (0.052, 0.049)):
            rows.append([e + way * (t - 0.004) + (np.array([1.0, 0, 0]) * math.cos(a) + ahead * (math.sin(a) + 0.12)) * r for a in np.arange(12) / 12 * math.tau])
        rows += [[e + way * 0.046 + ahead * 0.005] * 12]
        it.mesh.grid(rows, hoof, GLASS * 0.0 + PAINT, ring=True, clay=None, flip=np.cross([1, 0, 0], ahead) @ way > 0)
    it.saddle(seat, cloth, GOLD)
    band = lambda f, u, x: np.maximum(np.abs(u - 0.0 - (0.32 - f) * 0.42) - 0.017, 0.045 - f)
    it.wear(band, 0.009, strap, LEATHER, 300)
    if breast == "jewels":
        for k in range(5):
            for s in (-1, 1):
                f = 0.4 - 0.066 * k
                it.jewel(P(f, (0.32 - f) * 0.42, s * (0.035 + 0.045 * k if k < 3 else 0.15)), 0.011, gem)
    elif breast == "tassels":
        for k in range(7):
            f = 0.395 - 0.045 * k
            at = it.body.hug([P(f, (0.32 - f) * 0.42 - 0.02, min(0.03 + 0.045 * k, 0.16))], 0.016)[0]
            it.mesh.lock([at, at + (0.004, -0.035, 0), at + (0.0, -0.075, 0)], 0.03, 0.018, gem, [1, 0, 0], PAINT, steps=2, root=0.5)
            it.mesh.ball(at, 0.012, GOLD, GILT, 6)
    else: # A garland
        dice = np.random.default_rng(seed)
        for k in range(8):
            f = 0.41 - 0.046 * k
            at = it.body.hug([P(f, (0.32 - f) * 0.42 + 0.012 * math.sin(k * 2.4), min(0.02 + 0.042 * k, 0.17))], 0.018)[0]
            tone = (gem, WHITE, rgb("c07b72"))[k % 3]
            out = it.body.slope(np.array([at]))[0]
            for q in range(4): # Petals
                w = unit(np.cross(out, [0.2, 1, 0.1])) * math.cos(q * 1.571) + unit(np.cross(out, np.cross(out, [0.2, 1, 0.1]))) * math.sin(q * 1.571)
                it.mesh.ball(at + w * 0.016, 0.0165, tone * dice.uniform(0.85, 1.05), PAINT, 5)
            it.mesh.ball(at + out * 0.013, 0.01, GOLD, PAINT, 5)
    it.wear(lambda f, u, x: np.maximum(np.maximum(np.abs(x) - 0.013, f + 0.33), 0.04 - u), 0.008, strap, LEATHER, 160) # Crupper
    bridle(it, strap, gem)
    mane(it, hair, side, 1.0, 11, seed, pose)
    tail(it, hair, seed=seed)
    it.skin(3400)
    it.pole()
    return it.mesh


def fishtail(beast, spine, scales, edge, fins, seed=0):
    """A scaly tail through [f, u, radius] points, with a fluke at the end."""
    c = beast.body
    c.chain([[0, u, -f, r] for f, u, r in spine], 0.05, 0.9)
    tip, before = P(*spine[-1][:2]), P(*spine[-2][:2])
    way = unit(tip - before)
    up = unit(np.cross([1, 0, 0], way))
    for s in (-1, 1):
        base = [tip - way * 0.03 + up * s * 0.012 * k for k in range(5)]
        tips = [tip + (way * math.cos(a) + up * s * math.sin(a)) * r + np.array([0.03 * k, 0, 0]) for k, (a, r) in enumerate(((0.12, 0.16), (0.38, 0.23), (0.62, 0.29), (0.85, 0.32), (1.12, 0.27)))]
        beast.mesh.fan(base, tips, scales * 0.9, fins, 0.02, 0.02)


def scale_marks(beast, where, tone, size=0.05):
    """Paints rows of overlapping scales wherever `where` is above 0."""
    def shade(p):
        f, u, x = -p[:, 2], p[:, 1], p[:, 0]
        around = np.arctan2(u, np.abs(x) + 0.02) * 0.16
        row = np.floor(f / size * 1.6)
        a = (around / size + (row % 2) * 0.5) % 1 - 0.5
        b = (f / size * 1.6) % 1
        return np.clip((np.hypot(a, b * 0.62) - 0.42) * 9, 0, 1) * np.clip(where(p), 0, 1) * 0.75
    beast.marks.append((shade, tone))


def hippocampus(coat, hair, scales, fin, seat, cloth, strap, gem, pose="leap", seed=0):
    pose = {**POSES[pose], "turn": 14}
    it = Beast(coat, (-0.27, -0.85, -1.06), (0.33, 0.88, 1.02))
    c = it.body
    c.bone(P(0.2, 0.0), P(-0.2, 0.0), 0.172, 0.155, 0.05, 0.98)
    ends = []
    for s, angles in zip((1, -1), pose["fore"]):
        up = math.radians(angles[0] * 0.45 + 6)
        leg(c, P(0.235, -0.04, s * 0.095), P(0.235 + 0.135 * math.sin(up), -0.04 - 0.135 * math.cos(up), s * 0.092), angles, True, s, ends)
    spine = [(-0.16, 0.0, 0.155), (-0.36, -0.03, 0.14), (-0.56, -0.13, 0.108), (-0.68, -0.31, 0.08), (-0.63, -0.5, 0.058), (-0.72, -0.62, 0.042), (-0.85, -0.56, 0.026)]
    fishtail(it, spine, scales, fin, fin)
    forehand(it, pose)
    fishy = lambda p: (-0.12 + p[:, 2]) / 0.1
    it.marks.append((fishy, scales))
    scale_marks(it, lambda p: (p[:, 2] - 0.18) / 0.05, scales * 0.45 + fin * 0.2)
    belly = lambda p: np.clip((np.abs(p[:, 0]) < 0.04) * fishy(p), 0, 1) * (p[:, 1] < -0.1)
    it.marks.append((belly, BONE))
    for d, e, way in ends: # Webbed feet instead of hooves
        ahead = unit(np.cross(way, [1, 0, 0]))
        it.mesh.fan([e - way * 0.03 + np.array([x * 0.018, 0, 0]) for x in (-1, -0.4, 0.4, 1)], [e + way * r + np.array([x * 0.075, 0, 0]) for x, r in ((-1, 0.075), (-0.4, 0.11), (0.4, 0.11), (1, 0.075))], scales, fin, 0.012, 0.03, across=3)
    line = curve([(f, u + r * 0.9) for f, u, r in spine[1:4]], 4)
    it.mesh.fan([P(f + 0.0, u - 0.02) for f, u in line[::2]], [P(f - 0.09, u + 0.10 - 0.012 * k) for k, (f, u) in enumerate(line[::2])], scales, fin, 0.012, 0.014)
    it.saddle(seat, cloth, GOLD, half=0.16)
    band = lambda f, u, x: np.maximum(np.abs(u - (0.32 - f) * 0.42) - 0.017, 0.045 - f)
    it.wear(band, 0.009, strap, LEATHER, 300)
    for k in range(4):
        for s in (-1, 1):
            f = 0.4 - 0.066 * k
            it.jewel(P(f, (0.32 - f) * 0.42, s * (0.035 + 0.045 * k)), 0.011, gem)
    bridle(it, strap, gem)
    mane(it, hair, 1, 1.25, 11, seed, pose)
    it.skin(3800)
    it.pole()
    return it.mesh


def sea_horse(coat, dark, fin, seat, cloth, gem):
    """It rides upright, with its tail curled under."""
    it = Beast(coat, (-0.24, -0.92, -0.72), (0.24, 0.98, 0.72))
    c = it.body
    spine = [(0.20, 0.66, 0.062), (0.235, 0.52, 0.07), (0.22, 0.38, 0.088), (0.245, 0.2, 0.14), (0.17, 0.0, 0.172), (0.0, -0.05, 0.162), (-0.21, -0.05, 0.145), (-0.37, -0.15, 0.115),
             (-0.42, -0.38, 0.078), (-0.28, -0.56, 0.058), (-0.1, -0.6, 0.046), (0.02, -0.52, 0.037), (0.0, -0.42, 0.03), (-0.08, -0.42, 0.024), (-0.09, -0.48, 0.016)]
    c.chain([[0, u, -f, r] for f, u, r in spine], 0.03, 0.88, steps=4)
    c.bone(P(-0.02, 0.09), P(-0.28, 0.02), 0.07, 0.07, 0.07, 0.8) # A back to sit on
    line = curve(spine, 7)
    long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line[:, :2], axis=0), axis=1))])
    at = 0.16
    while at < long[-1] - 0.05: # Bony rings
        f, u, r = [np.interp(at, long, line[:, k]) for k in range(3)]
        f2, u2 = [np.interp(at + 0.01, long, line[:, k]) for k in range(2)]
        way = unit(P(f2 - f, u2 - u))
        if not (-0.3 < f < 0.1 and -0.2 < u < 0.15): # Smooth under the saddle
            c.egg(P(f, u), (r * 0.93, r + 0.011, 0.014), 0.014, [[1, 0, 0], np.cross(way, [1, 0, 0]), way])
        at += max(0.03, r * 0.42)
    c.ball(P(0.23, 0.68), 0.082, 0.04, 0.8)
    c.bone(P(0.28, 0.67), P(0.45, 0.6), 0.046, 0.026, 0.035, 0.85) # Snout
    c.ball(P(0.465, 0.594), 0.033, 0.015, 0.9)
    c.ball(P(0.497, 0.585), 0.014, 0.008, carve=True)
    for s in (-1, 1):
        c.bone(P(0.27, 0.735, s * 0.05), P(0.32, 0.705, s * 0.044), 0.014, 0.01, 0.014)
        c.egg(P(0.19, 0.64, s * 0.05), (0.022, 0.05, 0.04), 0.012) # Gill
        c.ball(P(0.27, 0.695, s * 0.075), 0.021, 0.01, carve=True)
        it.eye(P(0.27, 0.695, s * 0.057), 0.021, [s, 0.1, -0.15], rgb("1c1a10"))
    for k, (f, u, h) in enumerate(((0.26, 0.755, 0.05), (0.22, 0.765, 0.085), (0.17, 0.755, 0.095), (0.125, 0.73, 0.07))): # Crown
        c.bone(P(f, u - 0.02), P(f - 0.035, u + h), 0.022, 0.006, 0.02)
    it.marks.append((lambda p: np.clip(np.abs(p[:, 0]) * -14 + 1.2, 0, 1) * (-p[:, 2] - 0.1) * 6, BONE))
    it.marks.append((lambda p: np.clip((np.sin(p[:, 1] * 55) * np.sin(p[:, 2] * 47) - 0.55) * 4, 0, 1) * 0.7, dark))
    ridge = curve([(0.13, 0.66), (0.13, 0.5), (0.1, 0.34), (0.06, 0.2), (-0.02, 0.12)], 3)
    it.mesh.fan([P(f + 0.03, u) for f, u in ridge], [P(f - 0.085 + 0.015 * (k % 2), u + 0.035) for k, (f, u) in enumerate(ridge)], coat * 0.8, fin, 0.014, 0.014)
    for s in (-1, 1):
        it.mesh.fan([P(0.2, 0.3 - 0.035 * k, s * 0.1) for k in range(5)], [P(0.1 - 0.02 * math.sin(k), 0.39 - 0.075 * k, s * (0.2 + 0.01 * k)) for k in range(5)], coat * 0.8, fin, 0.012, 0.012)
    it.saddle(seat, cloth, GOLD, f=-0.12, top=0.11, half=0.135, down=-0.02)
    it.wear(lambda f, u, x: np.maximum(np.abs(u - 0.33 - (f - 0.2) * 0.4) - 0.016, 0.42 - 9 * 0 - u - 0.5), 0.009, seat * 0.6, LEATHER, 240)
    it.jewel(P(0.31, 0.37), 0.018, gem)
    for s in (-1, 1):
        way = [P(0.42, 0.6, s * 0.03), P(0.3, 0.52, s * 0.09), P(0.15, 0.38, s * 0.11), P(0.03, 0.2, s * 0.03)]
        it.mesh.tube(c.hug(way, 0.01), 0.0065, seat * 0.6, LEATHER, 5, 3)
    it.skin(4600)
    it.pole()
    return it.mesh


def fish(coat, back, fin, seat, cloth, gem):
    """A stout, pleased fish."""
    it = Beast(coat, (-0.26, -0.5, -0.82), (0.26, 0.52, 0.8))
    c = it.body
    c.chain([[0, u, -f, r] for f, u, r in ((0.6, 0.0, 0.075), (0.48, 0.02, 0.15), (0.28, 0.02, 0.215), (0.02, 0.0, 0.235), (-0.25, 0.0, 0.18), (-0.46, 0.02, 0.1), (-0.6, 0.04, 0.062))], 0.05, 0.72)
    for y, r in ((0.028, 0.026), (-0.035, 0.028)): # Lips
        c.chain([[x, y + 0.008 * math.cos(x * 30), -(0.665 - abs(x) * 0.9), r] for x in (-0.07, -0.035, 0, 0.035, 0.07)], 0.015)
    c.bone(P(0.6, -0.004), P(0.74, -0.004), 0.012, 0.026, 0.01, 2.6, carve=True)
    for s in (-1, 1):
        c.chain([[s * x, u, -f, 0.016] for f, u, x in ((0.38, 0.14, 0.1), (0.31, 0.06, 0.15), (0.3, -0.04, 0.155), (0.36, -0.13, 0.115))], 0.02) # Gill plate
        c.egg(P(0.42, 0.0, s * 0.105), (0.035, 0.1, 0.09), 0.03)
        c.ball(P(0.485, 0.09, s * 0.115), 0.034, 0.015, carve=True)
        it.eye(P(0.485, 0.09, s * 0.09), 0.034, [s, 0.15, -0.25], rgb("171310"))
    it.marks += [(lambda p: (p[:, 1] - 0.02) / 0.16, back), (lambda p: (-0.07 - p[:, 1]) / 0.09, BONE)]
    scale_marks(it, lambda p: (p[:, 2] + 0.28) / 0.03, back * 0.55, 0.062)
    it.marks.append((lambda p: ((-p[:, 2]) - 0.615) / 0.02 * (np.abs(p[:, 1]) < 0.06), rgb("9c4f45")))
    m = it.mesh
    top = [(0.27, 0.215), (0.2, 0.235), (0.13, 0.24), (0.07, 0.24)]
    m.fan([P(f, u - 0.03) for f, u in top], [P(f - 0.06, u + h) for (f, u), h in zip(top, (0.09, 0.14, 0.15, 0.13))], back, fin, 0.016, 0.018)
    rear = [(-0.36, 0.13), (-0.42, 0.105), (-0.48, 0.09), (-0.53, 0.08)]
    m.fan([P(f, u - 0.03) for f, u in rear], [P(f - 0.09, u + h) for (f, u), h in zip(rear, (0.1, 0.09, 0.07, 0.05))], back, fin, 0.012, 0.014)
    for way in (-1, 1): # Tail
        m.fan([P(-0.57, 0.04 + way * 0.012 * k) for k in range(6)], [P(-0.62 - r * math.cos(a), 0.04 + way * r * math.sin(a), 0.035 * math.sin(k)) for k, (a, r) in enumerate(((0.05, 0.09), (0.3, 0.12), (0.6, 0.17), (0.88, 0.24), (1.08, 0.3), (1.28, 0.31)))], back, fin, 0.02, 0.022)
    for s in (-1, 1):
        m.fan([P(0.26, -0.04 - 0.02 * k, s * 0.14) for k in range(5)], [P(0.1 - 0.01 * k, -0.02 - 0.075 * k, s * (0.25 - 0.015 * k)) for k in range(5)], coat * 0.85, fin, 0.014, 0.016)
        m.fan([P(0.16 - 0.025 * k, -0.2, s * 0.05) for k in range(4)], [P(0.04 - 0.035 * k, -0.33 + 0.02 * k, s * 0.1) for k in range(4)], coat * 0.85, fin, 0.012, 0.014)
    it.saddle(seat, cloth, GOLD, f=-0.15, top=0.21, half=0.155, down=0.06)
    band = lambda f, u, x: np.maximum(np.abs(f - 0.535 - 0.0 * u) - 0.014, 0)
    it.wear(band, 0.008, seat * 0.6, LEATHER, 260)
    for s in (-1, 1):
        it.mesh.tube(c.hug([P(0.535, 0.03, s * 0.12), P(0.4, 0.17, s * 0.12), P(0.2, 0.25, s * 0.07), P(0.02, 0.27, s * 0.02)], 0.011), 0.0065, seat * 0.6, LEATHER, 5, 3)
        it.jewel(P(0.535, 0.02, s * 0.12), 0.014, gem)
    it.skin(4000)
    it.pole()
    return it.mesh


def gull(coat, wing, tips, beak, seat, cloth, gem):
    it = Beast(coat, (-0.36, -0.45, -0.86), (0.36, 0.72, 0.82))
    c = it.body
    c.chain([[0, u, -f, r] for f, u, r in ((0.3, 0.03, 0.15), (0.12, -0.01, 0.19), (-0.12, -0.01, 0.175), (-0.34, 0.03, 0.115), (-0.5, 0.07, 0.06))], 0.05, 0.86)
    c.chain([[0, u, -f, r] for f, u, r in ((0.27, 0.12, 0.13), (0.35, 0.28, 0.092), (0.375, 0.42, 0.075))], 0.06, 0.92)
    c.egg(P(0.42, 0.485), (0.082, 0.088, 0.112), 0.04)
    c.bone(P(0.5, 0.48), P(0.64, 0.462), 0.036, 0.022, 0.02, 0.75) # Beak
    c.bone(P(0.64, 0.462), P(0.685, 0.42), 0.023, 0.007, 0.012, 0.75)
    c.bone(P(0.5, 0.44), P(0.63, 0.425), 0.024, 0.014, 0.012, 0.75)
    c.bone(P(0.515, 0.455), P(0.72, 0.435), 0.002, 0.007, 0.004, 8.0, carve=True)
    c.egg(P(0.645, 0.405), (0.012, 0.016, 0.018), 0.01)
    for s in (-1, 1):
        c.bone(P(0.42, 0.535, s * 0.066), P(0.49, 0.515, s * 0.046), 0.014, 0.008, 0.014)
        c.ball(P(0.455, 0.505, s * 0.086), 0.022, 0.01, carve=True)
        it.eye(P(0.455, 0.505, s * 0.066), 0.021, [s, 0.05, -0.3], rgb("33260a"))
        c.bone(P(-0.02, -0.15, s * 0.07), P(-0.16, -0.26, s * 0.075), 0.035, 0.018, 0.03)
        c.bone(P(-0.16, -0.26, s * 0.075), P(-0.31, -0.24, s * 0.075), 0.016, 0.014, 0.01)
        c.egg(P(0.17, 0.06, s * 0.17), (0.035, 0.09, 0.12), 0.04) # Shoulder of the wing
    it.marks.append((lambda p: ((-p[:, 2]) - 0.508) / 0.012, beak))
    it.marks.append((lambda p: 1.5 - np.linalg.norm(p - P(0.645, 0.405), axis=1) / 0.022, RED))
    it.marks.append((lambda p: (p[:, 2] - 0.02) / 0.03 * (p[:, 1] < -0.21), beak))
    m = it.mesh
    for s in (-1, 1):
        for row, (n, long, wide, start, low, out) in enumerate(((7, 0.6, 0.085, 0.1, -0.11, 0.205), (6, 0.4, 0.08, 0.18, -0.08, 0.224), (6, 0.26, 0.075, 0.24, -0.06, 0.238), (5, 0.15, 0.065, 0.27, -0.04, 0.243))):
            for i in range(n):
                t = i / (n - 1)
                root = P(start - 0.03 * t, low + 0.19 * t * (1 - row * 0.12), s * (out - 0.04 * t))
                end = root + P(-long * (0.72 + 0.28 * t), -0.03 + 0.07 * t + 0.02 * row, s * (0.0 - 0.05 * t))
                mid = (root + end) / 2 + np.array([s * 0.03, -0.012, 0])
                tone = wing * (1.0 + 0.08 * row) if row or t < 0.25 else wing * 0.9
                m.lock([root, (root * 2 + mid) / 3, mid, (mid + end * 2) / 3, end], wide, 0.026, tone if row else tone * 0.7 + tips * 0.3, [s, 0.35, 0], steps=2, root=0.75, clay=None)
        foot = P(-0.31, -0.24, s * 0.075)
        m.fan([foot + P(0, 0.0, x * 0.008) for x in (-1, 0, 1)], [foot + P(-r, -0.02, x * 0.055) for x, r in ((-1, 0.1), (0, 0.125), (1, 0.1))], beak, beak * 0.8, 0.012, 0.016, across=3)
    for i in range(9):
        t = (i - 4) / 4
        m.lock([P(-0.44, 0.075, t * 0.03), P(-0.56, 0.095 - 0.01 * abs(t), t * 0.075), P(-0.72 + 0.03 * abs(t), 0.1, t * 0.14)], 0.07, 0.016, coat * 0.95 if i % 2 else coat * 0.85, [0, 1, 0], steps=3)
    it.saddle(seat, cloth, GOLD, f=-0.13, top=0.16, half=0.15, down=0.02)
    it.wear(lambda f, u, x: np.maximum(np.abs(u - 0.28 - (f - 0.3) * 0.3) - 0.016, 0.1 - f), 0.009, seat * 0.6, LEATHER, 260)
    it.jewel(P(0.46, 0.31), 0.016, gem)
    for s in (-1, 1):
        it.mesh.tube(c.hug([P(0.4, 0.3, s * 0.1), P(0.22, 0.27, s * 0.13), P(0.04, 0.24, s * 0.04)], 0.011), 0.0065, seat * 0.6, LEATHER, 5, 3)
    it.skin(3600)
    it.pole()
    return it.mesh


# --- Chariots

def chariot(paint, trim, velvet):
    """A sea serpent's coil on each side of two benches. Its floor is at 0, and it is 1.3 m wide."""
    m = Mesh()
    from skimage.draw import polygon2mask
    from scipy.ndimage import distance_transform_edt, gaussian_filter
    outline = curve([(-0.92, 0.03), (-0.98, 0.35), (-0.9, 0.72), (-0.72, 0.84), (-0.56, 0.7), (-0.42, 0.5), (-0.2, 0.45), (0.0, 0.52), (0.18, 0.7), (0.34, 0.92), (0.5, 1.02), (0.62, 0.93),
                     (0.6, 0.76), (0.7, 0.66), (0.9, 0.62), (1.0, 0.45), (0.96, 0.2), (0.86, 0.03), (0.0, 0.0)], 5)
    step = 0.0125
    clay = Clay((-0.1, -0.06, -1.12), (0.1, 1.14, 1.12), step)
    shape_ = clay.size[1:]
    mask = polygon2mask(tuple(shape_), np.stack([(outline[:, 1] + 0.06) / step, (-outline[:, 0] + 1.12) / step], 1))
    flat = (distance_transform_edt(~mask) - distance_transform_edt(mask)) * step
    flat = gaussian_filter(flat, 1.0)
    x = np.abs(clay.axes[0])[:, None, None]
    clay.field = np.maximum(flat[None], x - 0.022 - np.minimum(np.maximum(-flat, 0), 0.05)[None] * 0.25).astype(np.float32)
    def scroll(cf, cu, r, turns, start, thick, way=1):
        line = []
        for t in np.linspace(0, 1, 26):
            a = start + way * t * turns * math.tau
            rr = r * (1 - 0.88 * t)
            line.append([0, cu + rr * math.sin(a), -(cf + rr * math.cos(a)), thick * (1 - 0.45 * t)])
        for a, b in zip(line, line[1:]):
            for s in (-1, 1):
                clay.bone([s * 0.03, a[1], a[2]], [s * 0.03, b[1], b[2]], a[3], b[3], 0.012)
    scroll(-0.68, 0.42, 0.26, 1.7, 1.9, 0.032)
    scroll(0.72, 0.33, 0.24, 1.6, 0.3, 0.03, -1)
    scroll(0.12, 0.27, 0.19, 1.5, 2.6, 0.026, -1)
    for s in (-1, 1):
        clay.ball([s * 0.04, 0.9, -0.5], 0.02, 0.01)
        for k in range(7): # Waves along the bottom
            f = -0.8 + k * 0.27
            clay.chain([[s * 0.034, 0.05, -f, 0.018], [s * 0.034, 0.12, -(f + 0.07), 0.016], [s * 0.034, 0.1, -(f + 0.15), 0.012], [s * 0.034, 0.055, -(f + 0.13), 0.008]], 0.01, steps=2)
    def shade(p, n):
        d = np.interp(np.zeros(1), [0], [0]) # Raised carving is gilt, the board is painted.
        raised = np.abs(p[:, 0]) > 0.0405
        low = np.clip(p[:, 1] / 0.9, 0, 1)[:, None]
        c = paint * (0.75 + 0.3 * low)
        c = np.where(raised[:, None], trim, c)
        return np.hstack([c, np.where(raised, GILT, PAINT)[:, None]])
    side = Mesh()
    side.surface(clay, paint, faces=2600, shade=shade)
    for x in (-0.62, 0.62):
        m.place(side, (x, 0, 0))
    wood = rgb("6d4a30")
    m.box((1.22, 0.05, 1.7), (0, 0.045, 0), rgb("5d4632"), bevel=0.01)
    for z, back in ((0.52, 1), (-0.52, -1)): # Benches that face each other
        m.box((1.2, 0.34, 0.36), (0, 0.22, z), wood, bevel=0.012, open_=0.7)
        lean = math.radians(12) * back
        turn = np.array([[1, 0, 0], [0, math.cos(lean), -math.sin(lean)], [0, math.sin(lean), math.cos(lean)]])
        m.box((1.2, 0.56 if back > 0 else 0.42, 0.045), (0, 0.66 if back > 0 else 0.58, z + 0.245 * back), wood, bevel=0.012, turn=turn)
        clay2 = Clay((-0.62, -0.09, -0.24), (0.62, 0.09, 0.24), 0.0125)
        p = clay2.points()
        q = np.abs(p) - np.array([0.57, 0.035, 0.175])
        clay2.field = (np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - 0.03).astype(np.float32)
        for x in np.linspace(-0.45, 0.45, 5):
            for w in (-0.09, 0.09):
                clay2.ball((x, 0.09, w), 0.03, 0.05, carve=True)
        cushion = Mesh()
        cushion.surface(clay2, velvet, LEATHER, 700)
        m.place(cushion, (0, 0.44, z - 0.02 * back))
        up = Mesh()
        up.surface(clay2, velvet * 0.92, LEATHER, 500)
        pts, nrm, col, uv, f = up.all()
        stand = turn @ np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]]) @ np.diag([1, 1 if back > 0 else -1, 1 if back > 0 else -1])
        m.add(pts @ stand.T * (1, 1, 1) + np.array([0, 0.72 if back > 0 else 0.67, z + 0.2 * back]), nrm @ stand.T, col, uv, f)
    for x in (-0.5, 0.5):
        m.tube([(x, 0.9, -0.76), (x, 0.96, -0.76)], 0.01, BRASS, GILT, 6)
    m.tube([(-0.6, 0.86, -0.8), (0.6, 0.86, -0.8)], 0.016, BRASS, GILT, 8, caps=True)
    return m


c = rgb
INNER = ("horse_4", "horse_5", "horse_6", "horse_7", "horse_8", "horse_gray", "hippocampus_1", "sea_horse_1", "gull") # In the row that is seen less.
MAKE = {
    "horse_0": lambda: horse(WHITE, c("8d7a58"), c("7b2f28"), c("3f6f6b"), c("6d2f27"), c("a02c2c"), "leap", socks=None, turn=14, seed=1, breast="roses"),
    "horse_1": lambda: horse(c("4a352a"), c("1f1a18"), c("8a4a2a"), c("9a3f38"), c("3a2018"), c("2c6f74"), "star", socks=WHITE, blaze=True, turn=10, seed=2),
    "horse_2": lambda: horse(c("a99f93"), c("d8ceb8"), c("35495e"), c("b58a45"), c("42261c"), c("c8842e"), "stretch", dapple=0.75, turn=8, seed=3, breast="tassels"),
    "horse_3": lambda: horse(c("8c4f2f"), c("d3b57e"), c("2f4f49"), c("d0c1a0"), c("5b2a20"), c("3d6a9a"), "tuck", socks=WHITE, blaze=True, turn=16, seed=4, breast="roses"),
    "horse_4": lambda: horse(c("2b2a2e"), c("6e6a68"), c("8f2f2a"), c("c79a4c"), c("8f2f2a"), c("d9c9a0"), "leap", turn=10, seed=5, breast="tassels"),
    "horse_5": lambda: horse(c("c9a874"), c("efe3c8"), c("5a3322"), c("35495e"), c("5a3322"), c("a02c2c"), "star", turn=12, seed=6),
    "horse_6": lambda: horse(c("ddd2be"), c("a05a38"), c("3f5f3f"), c("a8503f"), c("3b2a20"), c("2c6f74"), "stretch", dapple=0.0, turn=12, seed=7),
    "horse_7": lambda: horse(c("74594a"), c("3a2c26"), c("a07c45"), c("4b7f79"), c("332019"), c("a02c2c"), "tuck", blaze=True, turn=8, seed=8, breast="tassels"),
    "horse_8": lambda: horse(c("6b2f22"), c("e0c48c"), c("2b3a4a"), c("4b7f79"), c("1f1a18"), c("d28a3a"), "star", socks=c("2a211c"), turn=10, seed=10, breast="roses"),
    # The one that never stays where it was.
    "horse_gray": lambda: horse(c("b9b8b2"), c("f0eadc"), c("6b6f73"), c("56606a"), c("4a4d50"), c("86b4bd"), "leap", dapple=0.9, turn=22, seed=9, breast="roses", hoof=c("6a645c")),
    "hippocampus": lambda: hippocampus(c("5c9089"), c("d6c69c"), c("3d6f78"), c("c98a5a"), c("7b2f28"), c("cdbd9c"), c("6d2f27"), c("d28a3a"), "leap", seed=11),
    "hippocampus_1": lambda: hippocampus(c("c9b48c"), c("7a4a38"), c("a8604a"), c("d9c08a"), c("2f4f49"), c("35495e"), c("4a2a20"), c("2c6f74"), "star", seed=12),
    "sea_horse": lambda: sea_horse(c("c07a4a"), c("7d3b2b"), c("e0c081"), c("35495e"), c("4b7f79"), c("2c6f74")),
    "sea_horse_1": lambda: sea_horse(c("7f9a86"), c("40605a"), c("d6b98a"), c("7b2f28"), c("a8503f"), c("a02c2c")),
    "fish": lambda: fish(c("c99a4e"), c("a8503f"), c("e0c897"), c("2f4f49"), c("35495e"), c("2c6f74")),
    "gull": lambda: gull(WHITE, c("8d979c"), c("2f3236"), c("d0913a"), c("7b2f28"), c("4b7f79"), c("a02c2c")),
    "chariot": lambda: chariot(c("4b7f79"), GOLD, c("7b2a2c")),
}

if __name__ == "__main__":
    words = sys.argv[1:]
    folder = words[words.index("--sketch") + 1] if "--sketch" in words else None
    if folder:
        words = words[:words.index("--sketch")]
    for name in words or MAKE:
        Mesh.detail = 0.6 if name in INNER else 0.9
        Beast.pole_top = 2.5 if name in INNER else 2.05
        made = MAKE[name]()
        write(name, {name: made})
        if folder:
            sketch([made], f"{folder}/{name}.png", 62, 8, 800, 1.05, (0, 0.05, 0))
