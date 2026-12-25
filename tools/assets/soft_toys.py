#!/usr/bin/env python3
"""Sews the plush toys: the pier's claw machine and prize counter, and the aquarium's shop.

  tools/assets/soft_toys.py [pier] [aquarium] [--sketch DIR]

Shapes come from the carousel's sculptor (tools/pier_carousel/sculpt.py), modeled ten times too
large. Every point carries its color, with the shade of the folds in it. For the pier its texture
coordinates are roughness and metal, as PierRollingMold writes them. Needs numpy, scipy,
scikit-image and fast-simplification.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/pier_carousel"))
import sculpt
from sculpt import *

BIG = 10.0
INK = "17120f"


def tone(color):
    return rgb(color.lstrip("#")) if isinstance(color, str) else np.asarray(color, float)


def turned(x=0, y=0, z=0):
    """Rows of axes for Clay.egg, leaning by degrees about x, y and z."""
    a, b, c = (math.radians(v) for v in (x, y, z))
    rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return (ry @ rx @ rz).T


class Toy:
    """Cloth over stuffing. Everything is in centimeters times ten: 1.0 is 10 cm."""

    def __init__(self, low, high, step=0.013):
        self.clay, self.out, self.marks = Clay(low, high, step), Mesh(), []
        self._p = None

    @property
    def p(self):
        if self._p is None:
            self._p = self.clay.points()
        return self._p

    def both(self, make):
        for side in (-1, 1):
            make(side)

    def seam(self, where, width=0.035, depth=0.022, only=None, pucker=0.0):
        """Pulls the cloth in along where(x, y, z) = 0."""
        x, y, z = self.p[..., 0], self.p[..., 1], self.p[..., 2]
        pull = np.clip(1 - np.abs(where(x, y, z)) / width, 0, 1) ** 2 * depth
        if pucker:
            pull = pull * (1 + pucker * np.sin((x + y + z) * 34))
        if only is not None:
            pull = pull * np.clip(only(x, y, z) * 12, 0, 1)
        self.clay.field += pull.astype(np.float32)

    def mark(self, where, color, soft=0.02):
        """Another color wherever where(x, y, z) is above 0."""
        self.marks.append((where, tone(color), soft))

    def _tones(self, color):
        def shade(p, n):
            c = np.tile(tone(color), (len(p), 1))
            for where, other, soft in self.marks:
                w = np.clip(where(*p.T) / soft + 0.5, 0, 1)[:, None]
                c = c * (1 - w) + other * w
            return c
        return shade

    def skin(self, color, faces, rough=1.0):
        self.clay_color = color
        self.out.surface(self.clay, tone(color), rough, faces, shade=self._tones(color))

    def patch(self, region, color, thick=0.012, faces=160, rough=1.0):
        """A piece sewn on where region(x, y, z) is below 0."""
        zone = region(self.p[..., 0], self.p[..., 1], self.p[..., 2])
        field = np.maximum(np.maximum(self.clay.field - thick, zone), -self.clay.field - 0.02).astype(np.float32)
        self.out.surface(self.clay, tone(color), rough, faces, field, over=self.clay.field)

    def eye(self, at, size, color=INK, ring=None, out=0.25, rough=0.12, sides=10):
        """A button eye set into the cloth."""
        at = np.array(at, float)
        for _ in range(12):
            at = at - self.clay.slope(at[None])[0] * self.clay.at(at[None])[0]
        n = self.clay.slope(at[None])[0]
        if ring:
            self.out.ball(at + n * size * 0.05, size * 1.55, tone(ring), 0.85, sides, squash=(1, 1, 0.45) if abs(n[2]) > 0.7 else (0.45, 1, 1))
        self.out.ball(at + n * size * (out + (0.35 if ring else 0)), size, tone(color), rough, sides)
        if sides > 6:
            self.out.ball(at + n * size * (out + (0.35 if ring else 0)) + np.array([0.25, 0.45, 0.82]) * size * 0.72, size * 0.27, tone("f4f0e6"), 0.3, 6)

    def thread(self, path, radius, color, rough=0.9, hug=True):
        path = curve(path, 4)
        if hug:
            path = self.clay.hug(path, radius * 0.4)
        self.out.tube(path, [radius], tone(color), rough, 5, caps=True)

    def stitches(self, path, radius, color, count):
        """Short threads across a line, as if mended by hand."""
        line = curve(path, 8)
        line = line[np.linspace(0, len(line) - 1, count).astype(int)]
        for i, at in enumerate(line):
            along = unit(line[min(i + 1, count - 1)] - line[max(i - 1, 0)])
            n = self.clay.slope(at[None])[0]
            side = np.cross(along, n) * radius * 6
            self.out.tube(self.clay.hug(np.array([at - side, at, at + side]), radius * 0.5), [radius], tone(color), 0.9, 4, caps=True)


# --- The claw machine

def rabbit(fur="b8a48e", pale="ded2be", faces=1500):
    t = Toy((-0.75, -0.05, -0.6), (0.75, 2.2, 0.75))
    c = t.clay
    c.egg((0, 0.43, 0), (0.42, 0.45, 0.37), 0.05)
    c.egg((0, 1.08, 0.05), (0.36, 0.33, 0.33), 0.06)
    c.egg((0, 0.99, 0.29), (0.17, 0.13, 0.12), 0.08)
    c.ball((0, 0.3, -0.42), 0.13, 0.05)
    def limbs(s):
        c.egg((0.25 * s, 0.13, 0.32), (0.15, 0.13, 0.27), 0.05, turned(0, 14 * s))
        c.chain([[0.3 * s, 0.76, 0.05, 0.1], [0.43 * s, 0.6, 0.15, 0.1], [0.4 * s, 0.42, 0.3, 0.11]], 0.04)
        if s < 0:
            c.chain([[-0.15, 1.3, 0, 0.09], [-0.2, 1.6, -0.02, 0.135], [-0.24, 1.9, -0.05, 0.11], [-0.25, 2.05, -0.05, 0.05]], 0.04, 0.5, (0, 0, 1))
        else: # One ear has flopped over.
            c.chain([[0.15, 1.3, 0, 0.09], [0.26, 1.6, -0.02, 0.13], [0.45, 1.69, 0.03, 0.13], [0.62, 1.52, 0.07, 0.12], [0.67, 1.38, 0.08, 0.05]], 0.04, 0.55, (0, 0, 1))
    t.both(limbs)
    t.seam(lambda x, y, z: x, only=lambda x, y, z: np.where(y < 0.75, z, -z - 0.05))
    t.seam(lambda x, y, z: y - 0.76, 0.05, 0.03)
    t.mark(lambda x, y, z: np.where((y > 1.42) & (z > 0.0 + 0.05 * (x > 0.3)), 0.075 - np.abs(np.where(x < 0, x + 0.21, np.minimum(np.abs(x - 0.24), np.abs(y - 1.6) + 0.0))), -1), "c99a8c", 0.03)
    t.skin(fur, faces)
    t.patch(lambda x, y, z: np.sqrt((x / 0.24) ** 2 + ((y - 0.4) / 0.27) ** 2) * 0.24 - 0.24 + (z < 0.1) * 9, pale, faces=faces // 12)
    for s in (-1, 1):
        t.patch(lambda x, y, z: np.sqrt((x - 0.29 * s) ** 2 + ((y - 0.13)) ** 2) - 0.085 + (z < 0.42) * 9, pale, faces=30)
        t.eye((0.17 * s, 1.15, 0.4), 0.05)
    t.out.ball((0, 1.05, 0.415), 0.045, tone("a85a50"), 0.7, 8, (1.25, 0.8, 0.8))
    t.thread([(0, 1.02, 0.45), (0, 0.95, 0.45), (-0.07, 0.915, 0.42)], 0.01, "4a332a")
    t.thread([(0, 0.95, 0.45), (0.07, 0.915, 0.42)], 0.01, "4a332a")
    return t.out


def whale(fur="55717f", pale="cdc7b6", faces=1500):
    t = Toy((-0.95, -0.05, -1.5), (0.95, 1.25, 0.85))
    c = t.clay
    c.egg((0, 0.42, 0.08), (0.5, 0.43, 0.63), 0.05)
    c.chain([[0, 0.42, -0.35, 0.33], [0, 0.55, -0.72, 0.18], [0, 0.78, -1.0, 0.1]], 0.12)
    def fins(s):
        c.chain([[0.02 * s, 0.8, -1.02, 0.1], [0.25 * s, 0.92, -1.14, 0.14], [0.46 * s, 0.97, -1.28, 0.05]], 0.05, 0.42, (0, 1, 0.2))
        c.chain([[0.42 * s, 0.3, 0.12, 0.09], [0.62 * s, 0.2, 0.02, 0.12], [0.78 * s, 0.13, -0.12, 0.05]], 0.05, 0.4, (0.35 * s, 0.93, 0))
    t.both(fins)
    t.seam(lambda x, y, z: x, only=lambda x, y, z: y - 0.45)
    belly = lambda x, y, z: 0.33 - 0.1 * np.clip(-z, 0, 1) - y + 0.04 * np.clip(z, 0, 1)
    t.seam(belly, 0.03, 0.02, only=lambda x, y, z: (np.abs(x) < 0.47) * (z > -0.75) * 1.0)
    for k in range(-3, 4):
        t.seam(lambda x, y, z: x - k * 0.1, 0.03, 0.016, only=lambda x, y, z: belly(x, y, z) * (z > -0.2))
    t.mark(lambda x, y, z: np.where((np.abs(x) < 0.44) & (z > -0.8), belly(x, y, z), -1), pale, 0.02)
    t.skin(fur, faces)
    for s in (-1, 1):
        t.eye((0.45 * s, 0.5, 0.36), 0.042)
        t.thread([(0.47 * s, 0.33, 0.33), (0.36 * s, 0.35, 0.52), (0.2 * s, 0.42, 0.64), (0, 0.44, 0.7)], 0.012, "2e3c44")
    t.out.ball((0, 0.845, 0.18), 0.04, tone("2e3c44"), 0.9, 6, (1.4, 0.35, 1))
    return t.out


def octopus(skin="a2594c", under="cf9d88", size=1.0, faces=1900, eyes="dcd2bb", lean=0.0):
    t = Toy((-1.25, -0.05, -1.25), (1.25, 1.45, 1.25), 0.016)
    c = t.clay
    c.egg((0, 0.84, -0.03 - lean), (0.46, 0.5, 0.45), 0.05, turned(-8))
    c.egg((0, 0.45, 0), (0.3, 0.2, 0.3), 0.1)
    for i in range(8):
        a = math.tau * (i + 0.5) / 8
        w = np.array([math.sin(a), 0, math.cos(a)])
        off = np.array([math.cos(a), 0, -math.sin(a)]) * (0.12 if i % 2 else -0.1)
        curl = 0.1 * (i % 3)
        c.chain([[*(w * 0.18 + (0, 0.4, 0)), 0.14], [*(w * 0.45 + (0, 0.2, 0)), 0.135], [*(w * 0.72 + off * 0.5 + (0, 0.115, 0)), 0.112], [*(w * 0.95 + off + (0, 0.13 + curl * 0.3, 0)), 0.09],
                 [*(w * 0.98 + off * 1.7 + (0, 0.28 + curl, 0)), 0.065], [*(w * 0.85 + off * 1.9 + (0, 0.33 + curl, 0)), 0.045]], 0.035)
    for k in range(4):
        a = math.radians(45 * k + 0)
        t.seam(lambda x, y, z: x * math.cos(a) - z * math.sin(a), 0.03, 0.02, only=lambda x, y, z: y - 0.5)
    t.mark(lambda x, y, z: np.where(np.hypot(x, z) > 0.3, np.sin(np.hypot(x, z) * 42) * 0.02 - 0.012 + (y < 0.09) * 0.03 - (y > 0.12) * 0.2, -1), under, 0.03)
    t.skin(skin, faces)
    for s in (-1, 1):
        t.eye((0.19 * s, 0.86, 0.5), 0.062, ring=eyes)
    t.thread([(-0.1, 0.64, 0.5), (0, 0.595, 0.5), (0.1, 0.64, 0.5)], 0.013, "4a221a")
    return t.out


def cub(fur="8a6444", pale="c2a47e", faces=1600, patch=True):
    t = Toy((-0.75, -0.05, -0.55), (0.75, 1.75, 0.75))
    c = t.clay
    c.egg((0, 0.44, 0), (0.43, 0.45, 0.37), 0.05)
    c.egg((0, 1.12, 0.04), (0.41, 0.36, 0.34), 0.05)
    c.egg((0, 1.03, 0.32), (0.18, 0.14, 0.14), 0.06)
    def limbs(s):
        c.egg((0.31 * s, 1.44, 0), (0.15, 0.15, 0.08), 0.03)
        c.egg((0.3 * s, 1.44, 0.075), (0.085, 0.09, 0.035), 0.02, carve=True)
        c.chain([[0.24 * s, 0.2, 0.15, 0.17], [0.31 * s, 0.17, 0.36, 0.15], [0.34 * s, 0.17, 0.5, 0.155]], 0.04)
        c.chain([[0.33 * s, 0.76, 0.03, 0.11], [0.47 * s, 0.6, 0.14, 0.12], [0.45 * s, 0.42, 0.3, 0.125]], 0.04)
    t.both(limbs)
    t.seam(lambda x, y, z: x, only=lambda x, y, z: np.where(y < 0.78, z, z * 1.0))
    t.seam(lambda x, y, z: y - 0.79, 0.05, 0.03)
    t.mark(lambda x, y, z: 0.19 - np.sqrt(x * x + ((y - 1.03) * 1.25) ** 2) - (z < 0.24) * 1, pale, 0.02)
    t.mark(lambda x, y, z: 0.1 - np.sqrt((np.abs(x) - 0.3) ** 2 + (y - 1.44) ** 2) - (z < 0.01) * 1, pale, 0.02)
    t.skin(fur, faces)
    for s in (-1, 1):
        t.patch(lambda x, y, z: np.hypot(x - 0.34 * s, y - 0.17) - 0.1 + (z < 0.52) * 9, pale, faces=30)
        t.eye((0.16 * s, 1.18, 0.36), 0.046)
    if patch:
        t.patch(lambda x, y, z: np.maximum(np.abs((x + 0.2) + (y - 0.56) * 0.3), np.abs((y - 0.56) - (x + 0.2) * 0.3)) - 0.11 + (z < 0) * 9, "a8503f", 0.014, 70)
        t.stitches([(-0.31, 0.7, 0.3), (-0.09, 0.66, 0.35)], 0.008, "e4d6ba", 5)
        t.stitches([(-0.31, 0.45, 0.33), (-0.09, 0.42, 0.37)], 0.008, "e4d6ba", 5)
    t.out.ball((0, 1.1, 0.445), 0.055, tone("241a14"), 0.45, 9, (1.3, 0.85, 0.75))
    t.thread([(0, 1.06, 0.47), (0, 0.98, 0.47), (-0.09, 0.93, 0.43)], 0.011, "241a14")
    t.thread([(0, 0.98, 0.47), (0.09, 0.93, 0.43)], 0.011, "241a14")
    return t.out


def ball():
    t = Toy((-0.7, -0.05, -0.7), (0.7, 1.25, 0.7), 0.014)
    t.clay.egg((0, 0.6, 0), (0.6, 0.59, 0.6))
    for k in range(3):
        a = math.radians(60 * k + 30)
        t.seam(lambda x, y, z: x * math.cos(a) - z * math.sin(a), 0.09, 0.05, pucker=0.25)
    colors = ["a8503f", "cfc0a0", "4b7f79"]
    def shade(p, n):
        way = np.floor((np.degrees(np.arctan2(p[:, 0], p[:, 2])) + 30) / 60).astype(int) % 3
        c = np.array([tone(v) for v in colors])[way]
        cap = np.clip((0.16 - np.hypot(p[:, 0], p[:, 2])) / 0.02 + 0.5, 0, 1)[:, None]
        return c * (1 - cap) + tone("c9a05a") * cap
    # One surface for each panel, so that their edges are clean.
    for k in range(6):
        a, b = math.radians(60 * k - 30), math.radians(60 * k + 30)
        zone = np.maximum(-(t.p[..., 0] * math.cos(a) - t.p[..., 2] * math.sin(a)), t.p[..., 0] * math.cos(b) - t.p[..., 2] * math.sin(b))
        t.out.surface(t.clay, tone(colors[k % 3]), 1.0, 230, np.maximum(t.clay.field, zone).astype(np.float32), under=np.where(t.clay.field < -0.03, -1, 1).astype(np.float32))
    for y in (0.045, 1.155):
        t.out.ball((0, y, 0), 0.13, tone("c9a05a"), 1.0, 10, (1, 0.3, 1))
    return t.out


def starfish():
    t = Toy((-0.85, -0.08, -0.35), (0.85, 1.6, 0.4))
    c = t.clay
    for i in range(5):
        a = math.radians(72 * i)
        w = np.array([math.sin(a), math.cos(a), 0])
        c.chain([[*(w * 0.1 + (0, 0.7, 0)), 0.27], [*(w * 0.4 + (0, 0.7, 0)), 0.2], [*(w * 0.72 + (0, 0.7, 0.02)), 0.1]], 0.1, 0.72, (0, 0, 1))
    ridge = lambda i: (lambda x, y, z: x * math.cos(math.radians(72 * i)) - (y - 0.7) * math.sin(math.radians(72 * i)))
    for i in range(5):
        a = math.radians(72 * i)
        t.seam(ridge(i), 0.03, 0.016, only=lambda x, y, z: (z > 0) * (x * math.sin(a) + (y - 0.7) * math.cos(a) - 0.24))
    t.seam(lambda x, y, z: z, 0.03, 0.02)
    t.skin("bf8445", 1500)
    for i in range(5):
        a = math.radians(72 * i)
        for k, far in enumerate((0.3, 0.46, 0.62)):
            for s in (-1, 1):
                at = np.array([math.sin(a) * far + math.cos(a) * s * (0.1 - 0.025 * k), 0.7 + math.cos(a) * far - math.sin(a) * s * (0.1 - 0.025 * k), 0.3])
                for _ in range(8):
                    at -= c.slope(at[None])[0] * c.at(at[None])[0]
                t.out.ball(at, 0.028 - 0.004 * k, tone("e6c78c"), 1.0, 5)
    for s in (-1, 1):
        t.eye((0.11 * s, 0.77, 0.25), 0.04)
    t.thread([(-0.08, 0.64, 0.25), (0, 0.6, 0.25), (0.08, 0.64, 0.25)], 0.011, "5a3418")
    return t.out


# --- The prize counter

def gull(fur="d8d0be", wing="868c8e", faces=1500):
    t = Toy((-1.1, -0.05, -1.5), (1.1, 2.1, 1.3), 0.018)
    c = t.clay
    c.egg((0, 0.64, 0.02), (0.62, 0.6, 0.8), 0.1, turned(-12))
    c.egg((0, 1.5, 0.45), (0.42, 0.42, 0.42), 0.12)
    c.bone((0, 0.95, 0.35), (0, 1.35, 0.42), 0.45, 0.35, 0.12)
    c.chain([[0, 0.72, -0.6, 0.3], [0, 0.78, -1.0, 0.22], [0, 0.82, -1.35, 0.1]], 0.1, 0.45, (0, 1, 0))
    t.seam(lambda x, y, z: x, 0.04, 0.025, only=lambda x, y, z: z - 0.2)
    t.skin(fur, faces)
    # Wings, sewn on
    for s in (-1, 1):
        w = Toy((-1.1, 0.1, -1.4), (1.1, 1.5, 0.7), 0.018)
        w.clay.chain([[0.56 * s, 0.95, 0.35, 0.22], [0.64 * s, 0.85, -0.1, 0.36], [0.58 * s, 0.82, -0.65, 0.26], [0.4 * s, 0.88, -1.15, 0.09]], 0.08, 0.34, (0.97 * s, 0.2, 0))
        for k in range(3):
            w.seam(lambda x, y, z: y - 0.62 - 0.14 * k - (z + 0.4) * -0.12, 0.035, 0.022, only=lambda x, y, z: -0.1 - z)
        w.mark(lambda x, y, z: -0.78 - z, "3a3d40", 0.03)
        w.skin(wing, faces // 3)
        t.out.place(w.out)
        c.field[...] = c.field
        t.eye((0.3 * s, 1.6, 0.72), 0.06, ring="e9dcae")
        f = Toy((-0.8, -0.05, 0.1), (0.8, 0.3, 1.1), 0.014)
        for toe in (-1, 0, 1):
            f.clay.chain([[0.3 * s, 0.17, 0.3, 0.13], [(0.3 + 0.08 * toe) * s, 0.1, 0.62, 0.1], [(0.3 + 0.15 * toe) * s, 0.07, 0.84, 0.07]], 0.08, 0.75, (0, 1, 0))
        f.skin("c98a35", faces // 6)
        t.out.place(f.out)
    b = Toy((-0.4, 1.1, 0.6), (0.4, 1.8, 1.5), 0.012)
    b.clay.chain([[0, 1.48, 0.72, 0.16], [0, 1.46, 0.98, 0.125], [0, 1.4, 1.2, 0.09], [0, 1.3, 1.28, 0.04]], 0.03, 0.75, (1, 0, 0))
    b.seam(lambda x, y, z: y - 1.42 + (z - 0.9) * 0.1, 0.03, 0.025)
    b.mark(lambda x, y, z: 0.045 - np.sqrt((y - 1.36) ** 2 + (z - 1.14) ** 2), "a8382a", 0.02)
    b.skin("d0943c", faces // 6)
    t.out.place(b.out)
    return t.out


def bear_body(size=1.0):
    t = Toy((-3.2, -0.1, -2.0), (3.2, 4.4, 3.6), 0.05)
    c = t.clay
    c.egg((0, 1.95, 0), (1.75, 2.05, 1.55), 0.2)
    c.bone((0, 3.4, 0.05), (0, 4.0, 0.08), 0.95, 0.8, 0.3)
    def limbs(s):
        c.chain([[0.95 * s, 0.75, 0.6, 0.75], [1.3 * s, 0.68, 1.6, 0.64], [1.55 * s, 0.7, 2.5, 0.6]], 0.15)
        c.egg((1.62 * s, 0.82, 2.72), (0.62, 0.72, 0.4), 0.15, turned(-6, 16 * s))
        c.chain([[1.3 * s, 3.2, 0.2, 0.5], [1.95 * s, 2.7, 0.6, 0.55], [2.15 * s, 2.0, 1.25, 0.52], [1.95 * s, 1.6, 1.75, 0.5]], 0.15)
    t.both(limbs)
    t.seam(lambda x, y, z: x, 0.12, 0.09, only=lambda x, y, z: z - 0.3)
    for s in (-1, 1):
        t.seam(lambda x, y, z: x * s - 1.28 + (y - 2.6) * 0.08, 0.1, 0.08, only=lambda x, y, z: y - 2.3)
        t.seam(lambda x, y, z: z - 0.95 - (x * s - 1.2) * 0.3, 0.1, 0.07, only=lambda x, y, z: (y < 1.35) * (x * s - 0.75))
    t.skin("7a5c42", 2600)
    t.patch(lambda x, y, z: np.sqrt((x / 1.12) ** 2 + ((y - 1.95) / 1.35) ** 2) * 1.1 - 1.1 + (z < 0.4) * 9 + (np.abs(x) > np.where(y < 1.5, 0.5, 1.13)) * 9, "ab8f6e", 0.1, 420)
    for s in (-1, 1):
        t.patch(lambda x, y, z: np.sqrt(((x - 1.68 * s) / 0.46) ** 2 + ((y - 0.84) / 0.54) ** 2) * 0.5 - 0.5 + (z < 2.6) * 9, "ab8f6e", 0.08, 130)
    # A ribbon that was red, and its bow.
    around = np.arange(25) / 24 * math.tau
    band = [[(math.sin(a) * r, 3.72 + 0.06 * math.sin(a * 3) + h, 0.07 + math.cos(a) * r) for a in around] for r, h in ((0.98, -0.19), (1.06, -0.17), (1.09, 0), (1.05, 0.17), (0.97, 0.19))]
    t.out.grid(band, tone("8f3d31"), 0.8, open_=0.95)
    ring = Toy((-1.5, 3.3, 0.6), (1.5, 4.4, 2.0), 0.03)
    def bow(s):
        ring.clay.chain([[0.1 * s, 3.65, 1.14, 0.1], [0.45 * s, 3.85, 1.25, 0.26], [0.85 * s, 3.8, 1.17, 0.27]], 0.05, 0.42, (0, 0, 1))
        ring.clay.egg((0.62 * s, 3.8, 1.32), (0.2, 0.12, 0.12), 0.05, carve=True)
    ring.both(bow)
    ring.clay.egg((0, 3.66, 1.18), (0.16, 0.17, 0.14), 0.03)
    ring.skin("8f3d31", 700, 0.8)
    t.out.place(ring.out)
    for s in (-1, 1):
        rows = [[(s * (0.05 + 0.13 * k) + s * w, 3.55 - 0.32 * k, 1.27 + 0.1 * math.sin(k * 1.6) + (0.0 if s > 0 else 0.03)) for w in (-0.02, 0.12, 0.26)] for k in range(5)]
        rows[-1][1] = (rows[-1][1][0], rows[-1][1][1] + 0.12, rows[-1][1][2])
        for flip in (False, True):
            t.out.grid(rows, tone("84372c"), 0.8, flip=flip)
    t.stitches([(0.95, 2.95, 1.2), (1.02, 2.4, 1.32), (0.96, 1.9, 1.4)], 0.03, "2a2320", 7) # Somebody sewed him up again.
    return t.out


def bear_head():
    t = Toy((-1.9, -0.4, -1.5), (1.9, 3.1, 2.1), 0.036)
    c = t.clay
    c.egg((0, 1.2, 0), (1.42, 1.28, 1.22), 0.1)
    c.egg((0, 0.85, 1.0), (0.66, 0.52, 0.62), 0.16)
    def sides(s):
        c.egg((0.62 * s, 0.75, 0.62), (0.6, 0.5, 0.5), 0.2)
        c.egg((1.08 * s, 2.3, -0.05), (0.5, 0.5, 0.26), 0.1, turned(0, 0, -12 * s))
        c.egg((1.05 * s, 2.32, 0.24), (0.3, 0.32, 0.14), 0.06, carve=True)
        c.egg((0.52 * s, 1.52, 1.18), (0.2, 0.2, 0.16), 0.15, carve=True) # Hollows for the eyes
    t.both(sides)
    t.seam(lambda x, y, z: x, 0.07, 0.05, only=lambda x, y, z: z - 0.1)
    t.seam(lambda x, y, z: np.abs(x) - 0.72 - (y - 1.6) * 0.25, 0.07, 0.045, only=lambda x, y, z: y - 1.75)
    muzzle = lambda x, y, z: np.sqrt((x / 0.68) ** 2 + ((y - 0.84) / 0.55) ** 2 + ((z - 1.05) / 0.72) ** 2) - 1
    t.seam(muzzle, 0.05, 0.05, only=lambda x, y, z: z - 0.6)
    t.mark(lambda x, y, z: -muzzle(x, y, z) * 0.5 - (z < 0.6) * 1, "ab8f6e", 0.03)
    t.mark(lambda x, y, z: 0.31 - np.sqrt((np.abs(x) - 1.05) ** 2 + (y - 2.32) ** 2) - (z < 0.0) * 1, "ab8f6e", 0.03)
    t.skin("7a5c42", 2300)
    n = Toy((-0.4, 0.9, 1.3), (0.4, 1.4, 1.9), 0.016)
    n.clay.egg((0, 1.14, 1.56), (0.24, 0.14, 0.13), 0.04)
    n.clay.egg((0, 1.04, 1.58), (0.1, 0.12, 0.1), 0.1)
    n.skin("241a14", 200, 0.42)
    t.out.place(n.out)
    t.thread([(0, 0.98, 1.68), (0, 0.72, 1.66), (-0.26, 0.56, 1.5), (-0.42, 0.62, 1.38)], 0.03, "241a14")
    t.thread([(0, 0.72, 1.66), (0.26, 0.56, 1.5), (0.42, 0.62, 1.38)], 0.03, "241a14")
    t.eye((-0.52, 1.52, 1.2), 0.145, "4a2a12")
    # A coat button for the other eye.
    at = np.array([[0.52, 1.52, 1.2]])
    for _ in range(12):
        at = at - c.slope(at) * c.at(at)[:, None]
    n_ = c.slope(at)[0]
    m = Mesh()
    m.turned([(0, 0), (0.15, 0), (0.165, 0.03), (0.15, 0.06), (0.115, 0.045), (0, 0.045)], tone("23262b"), 0.25, 16)
    across = unit(np.cross([0, 1, 0], n_))
    turn = np.stack([across, n_, np.cross(across, n_)], 1)
    p, n2, col, u, f = m.all()
    t.out.add(p @ turn.T + at[0], n2 @ turn.T, col, u, f)
    for a in (-1, 1):
        t.out.tube([at[0] + turn @ np.array([0.05 * a, 0.055, -0.05 * a]), at[0] + turn @ np.array([-0.05 * a, 0.055, 0.05 * a]) + n_ * 0.004 * a], [0.012], tone("b9a888"), 0.9, 4, caps=True)
    return t.out


# --- The midway's stalls, where they hang by the dozen. Their fur is gray, to be tinted.

FUR, PALE = "b4b4b4", "ffffff"


def stall_bear():
    return cub(FUR, PALE, 640, False)


def stall_rabbit():
    return rabbit(FUR, PALE, 640)


def stall_whale():
    return whale(FUR, PALE, 640)


def stall_gull():
    return gull(PALE, "a0a4a6", 560)


def stall_elephant():
    t = Toy((-1.1, -0.05, -0.75), (1.1, 1.75, 1.15), 0.017)
    c = t.clay
    c.egg((0, 0.5, 0), (0.5, 0.5, 0.45), 0.05)
    c.egg((0, 1.17, 0.12), (0.42, 0.4, 0.38), 0.07)
    c.chain([[0, 1.08, 0.42, 0.17], [0, 0.86, 0.62, 0.135], [0, 0.62, 0.68, 0.115], [0, 0.5, 0.82, 0.1], [0, 0.6, 0.93, 0.085]], 0.08)
    def limbs(s):
        c.chain([[0.28 * s, 0.22, 0.2, 0.2], [0.36 * s, 0.19, 0.48, 0.17], [0.38 * s, 0.19, 0.62, 0.18]], 0.04)
        c.chain([[0.4 * s, 0.8, 0.08, 0.13], [0.53 * s, 0.6, 0.22, 0.14], [0.47 * s, 0.42, 0.4, 0.15]], 0.04)
        c.chain([[0.36 * s, 1.25, 0.03, 0.2], [0.66 * s, 1.24, -0.04, 0.33], [0.74 * s, 1.08, -0.05, 0.27]], 0.05, 0.28, (0.25 * s, 0, 0.97))
    t.both(limbs)
    t.seam(lambda x, y, z: x, only=lambda x, y, z: np.where(y < 0.8, z, -z))
    for k in range(4):
        t.seam(lambda x, y, z: y + z * 0.5 - 0.88 - 0.11 * k, 0.03, 0.025, only=lambda x, y, z: (z - 0.5) * (np.abs(x) < 0.25))
    t.mark(lambda x, y, z: 0.24 - np.sqrt((np.abs(x) - 0.68) ** 2 + (y - 1.17) ** 2) - (z < 0.0) * 1, PALE, 0.03)
    t.skin(FUR, 700)
    for s in (-1, 1):
        t.patch(lambda x, y, z: np.hypot(x - 0.38 * s, y - 0.19) - 0.12 + (z < 0.65) * 9, PALE, faces=30)
        t.eye((0.2 * s, 1.27, 0.45), 0.045)
    return t.out


# --- The duck pond and the gulls to hit, which are tin

def duck():
    """Tin whose paint has seen many summers. It floats with its keel at 0."""
    t = Toy((-0.65, -0.2, -0.95), (0.65, 1.45, 1.05), 0.014)
    c = t.clay
    c.egg((0, 0.24, -0.02), (0.46, 0.34, 0.66), 0.06)
    c.chain([[0, 0.38, -0.4, 0.26], [0, 0.56, -0.66, 0.13], [0, 0.72, -0.8, 0.05]], 0.12, 0.8, (0, 1, 0))
    c.bone((0, 0.45, 0.24), (0, 0.85, 0.3), 0.25, 0.2, 0.14)
    c.egg((0, 1.0, 0.31), (0.3, 0.29, 0.32), 0.05)
    c.field = np.maximum(c.field, -0.09 - t.p[..., 1]) # A flat keel
    t._p = None
    t.seam(lambda x, y, z: x, 0.02, 0.012)
    def wing(s):
        c.egg((0.42 * s, 0.4, -0.12), (0.1, 0.23, 0.42), 0.03, turned(10, 6 * s, -10 * s))
        for k in range(3):
            t.seam(lambda x, y, z: y - 0.3 - 0.1 * k + (z + 0.2) * 0.35, 0.025, 0.02, only=lambda x, y, z: (np.abs(x) - 0.36) * (z < -0.05) * (z > -0.55))
    t.both(wing)
    t.mark(lambda x, y, z: (np.abs(x) - 0.43) - (np.abs(z + 0.14) > 0.42) * 1 - (y < 0.16) * 1, "a87d2c", 0.03)
    t.mark(lambda x, y, z: -0.02 - y, "a87d2c", 0.05)
    t.skin("d0a540", 1150, 0.45)
    b = Toy((-0.3, 0.8, 0.4), (0.3, 1.1, 1.0), 0.01)
    b.clay.egg((0, 0.97, 0.63), (0.19, 0.06, 0.24), 0.02, turned(-6))
    b.clay.egg((0, 0.9, 0.6), (0.14, 0.04, 0.19), 0.01, turned(4))
    b.clay.ball((0, 0.99, 0.55), 0.09, 0.06)
    b.skin("bf6a30", 240, 0.5)
    t.out.place(b.out)
    for s in (-1, 1):
        t.eye((0.19 * s, 1.08, 0.54), 0.036, ring="e6ddc8", rough=0.3)
    t.out.turned([(0, -0.1), (0.32, -0.1), (0.32, -0.07), (0, -0.07)], tone("d8cfb8"), 0.6, 18) # Where the number is
    t.out.tube([(math.sin(a) * 0.19, 1.45 + math.cos(a) * 0.19, 0.28) for a in np.arange(15) / 14 * math.tau], [0.024], tone("8d8a80"), 0.35, 6)
    return t.out


def pop_gull(fry=False, hit=False):
    t = Toy((-0.95, -2.1, -0.9), (0.95, 2.0, 1.0), 0.02)
    c = t.clay
    c.chain([[0, -2.0, 0, 0.5], [0, -0.9, 0, 0.62], [0, 0, 0, 0.56], [0, 0.75, 0.02, 0.36], [0, 1.2, 0.05, 0.33]], 0.05)
    c.egg((0, 1.42, 0.09), (0.43, 0.41, 0.47), 0.1)
    def sides(s):
        c.egg((0.55 * s, -0.25, -0.16), (0.16, 0.85, 0.44), 0.03, turned(10, 0, 4 * s))
        c.egg((0.3 * s, 1.68, 0.36), (0.2, 0.05, 0.12), 0.06, turned(0, 25 * s, 20 * s)) # Brows
        c.egg((0.27 * s, 1.55, 0.5), (0.14, 0.12, 0.09), 0.08, carve=True)
    t.both(sides)
    for k in range(4):
        t.seam(lambda x, y, z: y + 0.95 - 0.22 * k - z * 0.9, 0.05, 0.04, only=lambda x, y, z: (np.abs(x) - 0.56) * (y < 0.1))
    t.mark(lambda x, y, z: (np.abs(x) - 0.5) - (y > 0.52) * 1 - (z > 0.27) * 1 - (y < -1.1) * 1, "7f888b", 0.04)
    t.mark(lambda x, y, z: np.minimum((np.abs(x) - 0.5), -0.62 - y) - (z > 0.27) * 1 - (y < -1.1) * 1, "2f3235", 0.04)
    t.skin("dcd6c6", 1150, 0.55)
    b = Toy((-0.35, 0.8, 0.3), (0.35, 1.75, 1.35), 0.014)
    b.clay.chain([[0, 1.43, 0.42, 0.2], [0, 1.42, 0.8, 0.13], [0, 1.36, 1.08, 0.1], [0, 1.24, 1.16, 0.045]], 0.03, 0.75, (1, 0, 0))
    b.clay.chain([[0, 1.22, 0.4, 0.13], [0, 1.2 - 0.25 * hit, 0.7, 0.1], [0, 1.18 - 0.42 * hit, 0.94, 0.05]], 0.02, 0.85, (1, 0, 0))
    b.mark(lambda x, y, z: 0.06 - np.sqrt((y - (1.18 - 0.3 * hit)) ** 2 + (z - 0.86) ** 2), "a8382a", 0.02)
    b.skin("d0933a", 260, 0.5)
    t.out.place(b.out)
    for s in (-1, 1):
        if hit: # Two little crosses
            for turn in (1, -1):
                t.thread([(0.27 * s - 0.1, 1.56 - 0.1 * turn, 0.5), (0.27 * s, 1.56, 0.52), (0.27 * s + 0.1, 1.56 + 0.1 * turn, 0.5)], 0.025, "1d1a18")
        else:
            t.eye((0.27 * s, 1.55, 0.45), 0.055, ring="dcb53e", rough=0.2)
    if fry:
        t.out.box((0.95, 0.1, 0.1), (0, 1.3, 0.9), tone("dcae55"), 0.7, 0.025, [[0.99, 0, 0.14], [0, 1, 0], [-0.14, 0, 0.99]])
        t.out.box((0.88, 0.1, 0.1), (0.05, 1.25, 0.78), tone("cf9c42"), 0.7, 0.025, [[0.97, 0.05, -0.2], [0, 1, 0], [0.2, 0, 0.97]])
    return t.out


def frog():
    """Tin, with a good spring."""
    t = Toy((-0.5, -0.02, -0.55), (0.5, 0.6, 0.55), 0.009)
    c = t.clay
    c.egg((0, 0.2, -0.05), (0.25, 0.16, 0.32), 0.04, turned(-14))
    c.egg((0, 0.28, 0.24), (0.21, 0.13, 0.18), 0.06, turned(-6))
    def limbs(s):
        c.ball((0.12 * s, 0.41, 0.24), 0.075, 0.04)
        c.chain([[0.2 * s, 0.15, -0.2, 0.1], [0.32 * s, 0.17, 0.02, 0.075], [0.3 * s, 0.05, -0.18, 0.05], [0.36 * s, 0.035, 0.02, 0.05], [0.4 * s, 0.03, 0.1, 0.035]], 0.02)
        c.chain([[0.17 * s, 0.2, 0.2, 0.065], [0.24 * s, 0.1, 0.27, 0.045], [0.25 * s, 0.035, 0.36, 0.045]], 0.02)
    t.both(limbs)
    t.seam(lambda x, y, z: y - 0.245 + 0.04 * np.abs(x) * 3, 0.018, 0.02, only=lambda x, y, z: z - 0.24)
    t.mark(lambda x, y, z: 0.13 - y - (np.abs(x) > 0.22) * 1, "c9b26a", 0.03)
    for i in range(7):
        a, b = 0.13 * math.sin(i * 2.4), -0.08 - 0.2 * math.cos(i * 2.4)
        t.mark(lambda x, y, z: 0.03 - np.hypot(x - a, z - b) - (y < 0.25) * 1, "3f5a2e", 0.015)
    t.skin("668a4a", 1300, 0.35)
    for s in (-1, 1):
        t.eye((0.135 * s, 0.43, 0.3), 0.035, ring="d9c26a")
    t.out.box((0.12, 0.03, 0.3), (0, 0.06, -0.36), tone("a9a294"), 0.3, 0.008) # The spring
    return t.out


# --- The aquarium's shop

def shop_octopus():
    return octopus("d0694a", "efa988", eyes="f4efe2")


def shop_angler():
    t = Toy((-1.25, -0.05, -1.6), (1.25, 1.6, 1.0), 0.016)
    c = t.clay
    c.egg((0, 0.7, -0.1), (0.7, 0.66, 0.85), 0.05)
    c.egg((0, 0.42, 0.42), (0.55, 0.36, 0.42), 0.12) # A jaw that juts
    c.egg((0, 0.56, 0.78), (0.52, 0.17, 0.42), 0.05, carve=True)
    c.chain([[0, 0.72, -0.8, 0.24], [0, 0.76, -1.05, 0.26], [0, 0.8, -1.45, 0.3]], 0.12, 0.3, (1, 0, 0))
    def fins(s):
        c.chain([[0.6 * s, 0.5, -0.15, 0.12], [0.85 * s, 0.45, -0.28, 0.19], [1.08 * s, 0.42, -0.45, 0.13]], 0.05, 0.35, (0.3 * s, 0.9, 0))
        c.ball((0.35 * s, 1.1, 0.38), 0.17, 0.08)
    t.both(fins)
    for k in range(4):
        t.seam(lambda x, y, z: y - 0.55 - 0.13 * k, 0.03, 0.02, only=lambda x, y, z: -1.0 - z)
    t.seam(lambda x, y, z: x, 0.03, 0.02, only=lambda x, y, z: -0.1 - z)
    t.mark(lambda x, y, z: np.minimum(-1.0 - z, 0.05), "6d6380", 0.04)
    t.mark(lambda x, y, z: np.abs(x) - 0.76, "6d6380", 0.04)
    t.mark(lambda x, y, z: 1 - np.sqrt((x / 0.53) ** 2 + ((y - 0.56) / 0.18) ** 2 + ((z - 0.78) / 0.43) ** 2) , "221826", 0.03)
    t.skin("51485e", 1900)
    for i in range(6): # Teeth of felt
        x = -0.3 + i * 0.12
        z = 0.78 - abs(x) * 0.75
        for up in (-1, 1):
            t.out.turned([(0.055, 0), (0.0, 0.17)] if up > 0 else [(0.0, -0.15), (0.05, 0)], tone("f4efe2"), 0.95, 6, (x + (0.05 if up < 0 else 0), 0.41 if up > 0 else 0.71, z if up > 0 else z - 0.16))
    for s in (-1, 1):
        t.eye((0.36 * s, 1.14, 0.55), 0.075, ring="f4efe2")
    t.out.tube(curve([(0, 1.3, 0.1), (0, 1.52, 0.2), (0, 1.55, 0.55), (0, 1.42, 0.84)], 4), [0.04, 0.03], tone("51485e"), 0.95, 7)
    t.out.ball((0, 1.38, 0.88), 0.12, tone("c9ffe4"), 0.6, 10)
    return t.out


def shop_ray():
    t = Toy((-1.65, -0.05, -1.75), (1.65, 0.85, 1.0), 0.018)
    c = t.clay
    p = t.p
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    # A kite with rounded wings, thick in the middle, wing tips up.
    far = np.abs(x)
    middle = 0.27 + 0.13 * np.clip(far / 1.4, 0, 1) ** 2 + 0.05 * np.sin(z * 2.2 + 1) * far
    front, back = 0.72 - 0.42 * far ** 1.25, -0.78 + 0.5 * far ** 0.9
    long = np.maximum(z - front, back - z)
    chord = np.maximum(front - back, 0.02)
    mid = (front + back) / 2 + 0.08
    thick = (0.25 * np.exp(-(far / 0.62) ** 2) + 0.075) * np.sqrt(np.clip(1 - ((z - mid) / (chord / 2 + 0.05)) ** 2, 0, 1)) * np.clip((1.52 - far) / 0.2, 0, 1) ** 0.5
    c.field = (np.where(thick > 0, np.abs(y - middle) - thick, np.maximum(np.abs(y - middle), np.maximum(long * 0.7, far - 1.5)))  * 0.75).astype(np.float32)
    from scipy.ndimage import gaussian_filter
    c.field = gaussian_filter(c.field, 1.6)
    c.chain([[0, 0.3, -0.62, 0.12], [0.06, 0.32, -1.0, 0.075], [0.22, 0.4, -1.38, 0.055], [0.32, 0.48, -1.62, 0.03]], 0.08)
    for s in (-1, 1):
        c.ball((0.24 * s, 0.48, 0.5), 0.13, 0.1)
    t.seam(lambda x, y, z: y - (0.25 + 0.13 * np.clip(np.abs(x) / 1.4, 0, 1) ** 2), 0.04, 0.02, only=lambda x, y, z: z + 0.7)
    t.mark(lambda x, y, z: (0.25 + 0.13 * np.clip(np.abs(x) / 1.4, 0, 1) ** 2) - y - (z < -0.75) * 1, "e8e4d4", 0.02)
    for i, (a, b, r) in enumerate([(0, 0.1, .075), (.3, .02, .06), (-.31, .05, .065), (.15, -.25, .06), (-.17, -.22, .055), (.55, -.05, .05), (-.56, -.02, .05), (.02, -.5, .045), (.82, 0.05, .04), (-.83, 0.03, .04)]):
        t.mark(lambda x, y, z: r - np.hypot(x - a, z - b) - (y < 0.3) * 1, "d9e6e2", 0.02)
    t.skin("5d8794", 2000)
    for s in (-1, 1):
        t.eye((0.27 * s, 0.53, 0.62), 0.05, ring="f4efe2")
    return t.out


def shop_whale():
    t = Toy((-1.3, -0.05, -2.0), (1.3, 1.5, 1.4), 0.018)
    c = t.clay
    c.egg((0, 0.62, 0.35), (0.62, 0.58, 0.9), 0.1)
    c.chain([[0, 0.62, -0.2, 0.5], [0, 0.6, -0.8, 0.32], [0, 0.72, -1.25, 0.16], [0, 0.88, -1.5, 0.1]], 0.12)
    def fins(s):
        c.chain([[0.03 * s, 0.92, -1.52, 0.12], [0.35 * s, 1.02, -1.62, 0.19], [0.68 * s, 1.06, -1.82, 0.07]], 0.05, 0.36, (0, 1, 0.1))
        c.chain([[0.5 * s, 0.4, 0.35, 0.13], [0.8 * s, 0.24, 0.2, 0.17], [1.05 * s, 0.13, -0.05, 0.08]], 0.05, 0.36, (0.4 * s, 0.9, 0))
    t.both(fins)
    c.chain([[0, 1.02, -0.45, 0.1], [0, 1.15, -0.62, 0.07]], 0.08, 0.5, (1, 0, 0))
    line = lambda x, y, z: 0.5 + 0.1 * np.clip(z - 0.4, 0, 1) - 0.2 * np.clip(-z, 0, 1.2) - y
    t.seam(line, 0.035, 0.03, only=lambda x, y, z: (np.abs(x) < 0.64) * (z > -1.0) * 1.0)
    for k in range(-3, 4):
        t.seam(lambda x, y, z: x - k * 0.135, 0.035, 0.022, only=lambda x, y, z: line(x, y, z) * (z > -0.35))
    t.seam(lambda x, y, z: x, 0.03, 0.02, only=lambda x, y, z: y - 0.7)
    t.mark(lambda x, y, z: np.where((np.abs(x) < 0.62) & (z > -1.05), line(x, y, z), -1), "dfe4d6", 0.02)
    t.skin("3f6c80", 1900)
    for s in (-1, 1):
        t.eye((0.58 * s, 0.68, 0.72), 0.045)
        t.thread([(0.61 * s, 0.56, 0.62), (0.5 * s, 0.57, 0.95), (0.25 * s, 0.6, 1.19), (0, 0.61, 1.26)], 0.014, "20363f")
    return t.out


SETS = {
    "pier": ("pier_toys", "Plush toys and prizes of Cloud Pier", {f.__name__: f for f in (rabbit, whale, octopus, cub, ball, starfish, gull, bear_body, bear_head,
        stall_bear, stall_rabbit, stall_whale, stall_gull, stall_elephant, duck, frog)}
        | {"pop_gull": pop_gull, "pop_gull_fry": lambda: pop_gull(fry=True), "pop_gull_hit": lambda: pop_gull(hit=True)}),
    "aquarium": ("aquarium_toys", "Plush toys of the aquarium's shop", {"octopus": shop_octopus, "angler": shop_angler, "ray": shop_ray, "whale": shop_whale}),
}


def cook(mesh, glow=0.0):
    """Puts the shade into the colors and the roughness into the texture coordinates, at true size.
    A roughness of 2 or more is metal, and what is over 2 is how rough it is."""
    p, n, c, u, f = mesh.all()
    lit = np.where(c[:, :3] <= 0.04045, c[:, :3] / 12.92, ((np.clip(c[:, :3], 0, 1) + 0.055) / 1.055) ** 2.4)
    lit = lit * (0.42 + 0.58 * np.clip(u[:, :1], 0, 1))
    made = Mesh()
    made.add(p / BIG, n, np.hstack([lit, np.full((len(p), 1), glow)]), np.stack([c[:, 3] % 2, c[:, 3] >= 2], 1).astype(float), f)
    return made


def record(name, description, maker):
    """Only this folder's own line is touched, because other files may have several."""
    table = ROOT / "docs/assets.csv"
    path = f"art/models/{name}/"
    line = f'{path},"{description}, made by {maker}",Made for Skyrise,Skyrise,Own work\n'
    lines = [l for l in table.read_text(encoding="utf-8").splitlines(keepends=True) if not l.startswith(path + ",")]
    table.write_text("".join(lines) + line, encoding="utf-8")


def main(sets, maker):
    words = [a for a in sys.argv[1:] if not a.startswith("--")]
    folder = Path(sys.argv[sys.argv.index("--sketch") + 1]) if "--sketch" in sys.argv else None
    only = [a for a in words if a not in sets and str(folder) != a]
    for key, (name, description, things) in sets.items():
        if any(w in sets for w in words) and key not in words:
            continue
        if folder:
            from PIL import Image
            shots = []
            for id, make in things.items():
                if only and id not in only:
                    continue
                mesh = make()
                p = mesh.all()[0]
                mid, half = (p.max(0) + p.min(0)) / 2, np.abs(p - (p.max(0) + p.min(0)) / 2).max() * 1.25
                print(id, mesh.triangles(), "triangles", ((p.max(0) - p.min(0)) / BIG).round(3))
                for yaw in (25, 200):
                    sketch([mesh], "/tmp/sketch.png", yaw, 15, 420, half, mid)
                    shots.append(Image.open("/tmp/sketch.png").copy())
            wide = min(len(shots), 6)
            sheet = Image.new("RGB", (420 * wide, 420 * -(-len(shots) // wide)))
            for i, shot in enumerate(shots):
                sheet.paste(shot, (i % wide * 420, i // wide * 420))
            sheet.save(folder / f"{name}.jpg")
            continue
        sculpt.OUT = ROOT / "art/models" / name
        write(name, {id: cook(make()) for id, make in things.items()})
        record(name, description, maker)


if __name__ == "__main__":
    main(SETS, "tools/assets/soft_toys.py")
