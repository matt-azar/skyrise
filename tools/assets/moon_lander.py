#!/usr/bin/env python3
"""Makes Katydid, the moon base's lander, and the pictures on her instruments.

  tools/assets/moon_lander.py          Everything
  tools/assets/moon_lander.py model    Only art/models/moon_lander/katydid.glb

She is our own design. +Z is her front, y 0 the underside of her footpads. The meshes:
  Hull      all that is seen from outside and stays together
  Feet      footpads and the lower struts, which the hull sinks toward when she lands
  Dish      the antenna, turned toward the Earth by the script
  Cabin     the inside. The panel's plane is PANEL, matched by game/props/moon/lander_panel.gd
Corners carry what they are made of: color, crinkle of the foil in the color's alpha, roughness and
metal in UV and, in UV2, 1 for what glows.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

R = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(R / "tools/garage"))
from mesh import Mesh as Plain, lin, write_glb # noqa: E402

ART = R / "art/textures/moon_lander"
rng = np.random.default_rng(69)


class Mesh(Plain):
    def box(self, size, at, m, bevel=0.0, turn=None):
        """As in the garage, with every face turned outward: these meshes are seen from one side."""
        super().box(size, at, m, bevel, turn)
        corners, normals, mat = self.parts[-1]
        tris = corners.reshape(-1, 3, 3)
        out = np.einsum("ij,ij->i", np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]), tris.mean(1) - np.asarray(at, float)) > 0
        tris[~out] = tris[~out][:, ::-1]
        flat = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
        self.parts[-1] = (tris.reshape(-1, 3), np.repeat(flat / np.linalg.norm(flat, axis=1)[:, None], 3, 0), mat)


def m(color, rough=0.5, metal=0.0, foil=0.0, glow=0): return (*lin(color), foil, rough, metal, glow / 8.0)


GOLD, AMBER, SILVER, BLACK = m("#d59a35", 0.3, 0.9, 1), m("#b8741f", 0.32, 0.9, 1), m("#cfd2d4", 0.28, 0.9, 0.55), m("#1d1e20", 0.6, 0.2, 0.2)
SKIN, SKIN2, DARK = m("#b9bdbd", 0.42, 0.7, 0.10), m("#9a9f9f", 0.45, 0.7, 0.14), m("#2b2d2f", 0.55, 0.4, 0.05)
WHITE, ORANGE, STRUT = m("#dfe2dc", 0.5), m("#d2571e", 0.5), m("#c4a35a", 0.35, 0.85, 0.8)
SAGE, SAGE_DARK, PANEL_GRAY, INK = m("#8fa392", 0.55), m("#4f6256", 0.6), m("#5b655f", 0.6), m("#17191a", 0.6)
CLOTH, CREAM, METAL = m("#c9c2ae", 0.95), m("#e9ebe5", 0.6), m("#aab0b2", 0.35, 0.6)


def shade(q, by): return (q[0] * by, q[1] * by, q[2] * by, *q[3:])


def face(mesh, points, mat, out):
    """A flat face seen from the side `out` points to."""
    p = np.asarray(points, float)
    n = sum((np.cross(p[i] - p[0], p[i + 1] - p[0]) for i in range(1, len(p) - 1)), np.zeros(3))
    if n @ np.asarray(out, float) < 0:
        p = p[::-1]
    mesh.add([[p[0], p[i], p[i + 1]] for i in range(1, len(p) - 1)], mat, 5)


def mirrored(points): return [(-x, y, z) for x, y, z in points]


def bolts(mesh, a, b, n, out, mat=SKIN2, r=0.012):
    for t in np.linspace(0.04, 0.96, n):
        p = np.asarray(a) * (1 - t) + np.asarray(b) * t
        mesh.box((r * 2, r * 2, r * 2), p + np.asarray(out) * r * 0.3, mat)


def octagon(half, cut): return [(half, half - cut), (half - cut, half), (-half + cut, half), (-half, half - cut), (-half, -half + cut), (-half + cut, -half), (half - cut, -half), (half, -half + cut)]


# The cabin's corners, for x > 0. The window is A, B, C.
A, B, C = (0.30, 5.28, 1.42), (1.23, 4.82, 0.76), (0.46, 3.90, 1.08)
C2, D, E_ = (0.46, 3.90, 1.42), (1.25, 3.58, 0.74), (1.25, 4.82, 0.72)
F, G = (0.46, 3.02, 1.42), (0.78, 3.02, 0.74)
RF, RB, EB, DB, GB = (0.72, 5.46, 0.66), (0.72, 5.46, -0.55), (1.25, 4.82, -0.55), (1.25, 3.58, -0.55), (0.78, 3.02, -0.55)
MIDDLE = np.array([0, 4.2, 0.4])


def cabin_faces():
    """[corners, which way is out, name], both sides."""
    one = [([A, C, C2], (1, 0, 0), "reveal"), ([C2, C, D], (0.3, 1, 0.2), "sill"), ([B, C, D, E_], (1, 0, 0.5), "cheek"), ([C2, D, G, F], (1, 0, 0.7), "jaw"),
           ([A, RF, B], (0.4, 1, 0.5), "brow"), ([B, RF, E_], (1, 1, 0.3), "temple"), ([RF, RB, EB, E_], (1, 1, 0), "shoulder"), ([E_, EB, DB, D], (1, 0, 0), "side"), ([D, DB, GB, G], (1, -1, 0), "flank")]
    out = []
    for points, way, name in one:
        out.append((points, way, name))
        out.append((mirrored(points), (-way[0], way[1], way[2]), name))
    x = lambda p: (-p[0], p[1], p[2])
    out += [([A, x(A), x(C2), C2], (0, 0, 1), "panel"), ([C2, x(C2), x(F), F], (0, 0, 1), "front"), ([A, x(A), x(RF), RF], (0, 1, 0.3), "crown"), ([RF, x(RF), x(RB), RB], (0, 1, 0), "roof"),
            ([RB, x(RB), x(EB), x(DB), x(GB), GB, DB, EB], (0, 0, -1), "back"), ([F, x(F), x(G), x(GB), GB, G], (0, -1, 0), "floor")]
    return out


def cone(mesh, at, way, r0, r1, long, mat, sides=10):
    """An open cone from `at`, r0 wide there and r1 at its end."""
    way = np.asarray(way, float) / np.linalg.norm(way)
    ref = np.array([0, 1.0, 0]) if abs(way[1]) < 0.9 else np.array([1.0, 0, 0])
    u = np.cross(way, ref); u /= np.linalg.norm(u); v = np.cross(way, u)
    a = np.linspace(0, 2 * np.pi, sides + 1)
    ring = lambda r, t: np.asarray(at) + way * t + r * (np.outer(np.cos(a), u) + np.outer(np.sin(a), v))
    g = np.array([ring(r0, 0), ring(r0 + (r1 - r0) * 0.65, long * 0.5), ring(r1, long)])
    mesh.grid(g, mat, 60, turn=True); mesh.grid(g * 1.0, shade(mat, 0.35), 60)


def leg(hull, feet, angle):
    c, s = math.cos(angle), math.sin(angle)
    at = lambda x, y, z: (x * c + z * s, y, -x * s + z * c)
    foot = np.array(at(0, 0.24, 3.42))
    top = np.array(at(0, 2.55, 1.98))
    mid = foot + (top - foot) * 0.42
    hull.tube([top, mid], 0.095, STRUT, 10)
    hull.lathe([(0, 0.095), (0.0, 0.12), (0.06, 0.12), (0.06, 0.095)], mid - np.array([0, 0.03, 0]), METAL, "y", 12)
    feet.tube([foot, mid + (top - mid) * 0.25], 0.062, m("#d8dadb", 0.2, 0.8), 10)
    for side in (-1, 1):
        hull.tube([at(side * 0.95, 1.5, 1.88), mid + (top - mid) * 0.05], 0.045, STRUT, 8)
        hull.tube([at(side * 0.95, 2.72, 1.9), at(side * 0.40, 2.1, 2.32)], 0.032, STRUT, 6)
        hull.tube([at(side * 0.40, 2.1, 2.32), mid + (top - mid) * 0.32], 0.032, STRUT, 6)
    hull.tube([at(-0.40, 2.1, 2.32), at(0.40, 2.1, 2.32)], 0.028, STRUT, 6)
    f = at(0, 0, 3.42)
    feet.lathe([(0.0, 0.0), (0.0, 0.30), (0.055, 0.45), (0.10, 0.47), (0.115, 0.45), (0.09, 0.3), (0.12, 0.12), (0.26, 0.07), (0.26, 0.0)], f, GOLD, "y", 22)


def descent(hull):
    half, cut, low, high = 1.92, 0.78, 1.38, 2.88
    ring = octagon(half, cut)
    skins = [GOLD, AMBER, BLACK, AMBER]
    for i in range(8):
        a, b = ring[i], ring[(i + 1) % 8]
        out = np.array([(a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2]); out /= np.linalg.norm(out)
        wide = math.dist(a, b)
        n = 3 if wide > 0.9 and i % 2 == 0 else 2
        # Each side is a few blankets of foil, taped at the seams and not quite flat.
        rows = [low, low + (0.62 if i % 2 else 0.5), high]
        for r in range(2):
            for k in range(n):
                p, q = [np.array([a[0] + (b[0] - a[0]) * t, 0, a[1] + (b[1] - a[1]) * t]) for t in (k / n, (k + 1) / n)]
                mat = skins[(i * 3 + k + r * 2) % 4] if i % 2 == 0 else [BLACK, GOLD, AMBER][(i + r + k) % 3]
                puff = 0.035 * rng.uniform(0.4, 1.3)
                c = (p + q) / 2 + out * puff + np.array([0, (rows[r] + rows[r + 1]) / 2 + rng.uniform(-0.08, 0.08), 0])
                corners = [p + [0, rows[r], 0], q + [0, rows[r], 0], q + [0, rows[r + 1], 0], p + [0, rows[r + 1], 0]]
                for j in range(4):
                    face(hull, [corners[j], corners[(j + 1) % 4], c], shade(mat, rng.uniform(0.88, 1.08)), out)
        for y in rows:
            hull.box((wide * 0.99, 0.035, 0.02), (out[0] * np.dot(out, [a[0], 0, a[1]]), y, out[2] * np.dot(out, [a[0], 0, a[1]])), shade(SKIN, 0.9), turn=[[out[2], 0, out[0]], [0, 1, 0], [-out[0], 0, out[2]]])
    face(hull, [(x, high, z) for x, z in ring], AMBER, (0, 1, 0)); face(hull, [(x, low, z) for x, z in ring], shade(BLACK, 0.8), (0, -1, 0))
    # The engine's bell
    a = np.linspace(0, 2 * np.pi, 29)
    bell = [(0.20, 1.40), (0.24, 1.22), (0.40, 1.0), (0.55, 0.78), (0.66, 0.56)]
    g = np.array([[(r * math.cos(t), y, r * math.sin(t)) for t in a] for r, y in bell])
    hull.grid(g, m("#8d8a88", 0.35, 0.8), 60); hull.grid(g * [0.97, 1, 0.97], m("#35302e", 0.7, 0.3), 60, turn=True)
    for i in (1, 2, 3):
        hull.tube([(1.012 * bell[i][0] * math.cos(t), bell[i][1], 1.012 * bell[i][0] * math.sin(t)) for t in a], 0.012, DARK, 5, caps=False)
    # Lockers on the quarters: tools, and what Ed calls the trunk
    for s in (-1, 1):
        hull.box((0.62, 0.55, 0.16), (s * 1.62, 2.2, 1.62), SILVER, 0.03, turn=[[0.707, 0, s * 0.707], [0, 1, 0], [-s * 0.707, 0, 0.707]])
        hull.box((0.2, 0.03, 0.03), (s * 1.69, 2.2, 1.69), ORANGE, turn=[[0.707, 0, s * 0.707], [0, 1, 0], [-s * 0.707, 0, 0.707]])


def porch(hull):
    hull.box((0.92, 0.05, 0.86), (0, 2.93, 1.95), SKIN, 0.01)
    for i in range(6): hull.box((0.86, 0.02, 0.03), (0, 2.965, 1.66 + i * 0.13), DARK)
    for s in (-1, 1):
        hull.tube([(s * 0.46, 2.95, 1.55), (s * 0.46, 3.30, 1.6), (s * 0.46, 3.34, 1.70), (s * 0.46, 3.32, 2.2), (s * 0.46, 3.20, 2.36), (s * 0.46, 2.95, 2.36)], 0.02, ORANGE, 8)
    # The ladder, down the front leg
    a, b = np.array([0, 2.95, 2.42]), np.array([0, 0.62, 3.40])
    lean = b - a
    for s in (-1, 1): hull.tube([a + [s * 0.21, 0.0, 0.0], b + [s * 0.21, 0, 0]], 0.024, m("#d3d6d6", 0.35, 0.7), 8)
    for i in range(10):
        p = a + lean * (0.05 + i * 0.1)
        hull.tube([p + [-0.21, 0, 0], p + [0.21, 0, 0]], 0.016, m("#d3d6d6", 0.35, 0.7), 6)
    for t in (0.25, 0.8):
        p = a + lean * t
        for s in (-1, 1): hull.tube([p + [s * 0.21, 0, 0], p + [0, -0.12, -0.10]], 0.014, METAL, 5)


def ascent(hull):
    tones = {"jaw": SKIN, "cheek": SKIN2, "side": SKIN, "flank": shade(BLACK, 1.6), "sill": DARK, "reveal": DARK, "brow": SKIN2, "temple": SKIN, "shoulder": SKIN2, "panel": SKIN, "front": SKIN2, "crown": SKIN, "roof": SKIN2, "back": BLACK, "floor": DARK}
    for points, way, name in cabin_faces():
        face(hull, points, shade(tones[name], rng.uniform(0.92, 1.05)), way)
        p = np.asarray(points, float)
        if name in ("side", "jaw", "shoulder", "front", "flank"):
            for i in range(len(p)):
                a, b = p[i], p[(i + 1) % len(p)]
                c = p.mean(0)
                bolts(hull, a + (c - a) * 0.05, b + (c - b) * 0.05, max(3, int(np.linalg.norm(b - a) / 0.16)), (0, 0, 0))
    for s in (-1, 1): # Window frames and the sunshade above
        x = lambda p: np.array((s * p[0], p[1], p[2]))
        for a, b in ((A, B), (B, C), (C, A)): hull.tube([x(a), x(b)], 0.028, DARK, 6)
    # The front hatch
    hull.box((0.78, 0.80, 0.05), (0, 3.45, 1.44), shade(SKIN, 1.05), 0.02)
    hull.box((0.66, 0.68, 0.02), (0, 3.45, 1.47), SKIN2, 0.008)
    hull.tube([(0.2, 3.45, 1.50), (0.33, 3.45, 1.50)], 0.018, ORANGE, 8)
    for y in (3.2, 3.7): hull.box((0.06, 0.12, 0.05), (-0.38, y, 1.47), DARK)
    # The middle of the ship: engine cover, tanks, black boxes behind
    hull.box((1.9, 2.2, 0.95), (0, 4.08, -1.02), SILVER, 0.12)
    hull.box((2.1, 1.75, 0.42), (0, 4.15, -1.72), BLACK, 0.03)
    for i in range(5):
        for j in range(3): hull.box((0.34, 0.46, 0.03), (-0.78 + i * 0.39, 3.6 + j * 0.54, -1.945), shade(DARK, rng.uniform(0.8, 1.5)), 0.01)
    for s in (-1, 1):
        n = 9
        ball = [(-0.56 * math.cos(math.pi * i / n), max(0.56 * math.sin(math.pi * i / n), 0.001)) for i in range(n + 1)]
        hull.lathe(ball, (s * 1.18, 3.72, -0.95), GOLD if s > 0 else SILVER, "x", 18)
        hull.lathe([(y * 0.55, r * 0.55) for y, r in ball], (s * 1.18, 4.78, -1.05), SILVER, "y", 14)
        for z, wide in ((0.42, 1.30), (-1.45, 1.22)): # Thruster quads on their booms
            at = np.array([s * 1.72, 4.55, z])
            hull.tube([(s * wide * 0.9, 4.3, z), at], 0.035, METAL, 6); hull.tube([(s * wide * 0.9, 4.75, z), at], 0.035, METAL, 6)
            hull.box((0.2, 0.24, 0.2), at, SILVER, 0.03)
            for way in ((0, 1, 0), (0, -1, 0), (s, 0, 0), (0, 0, 1 if z > 0 else -1)): cone(hull, at + np.array(way) * 0.10, way, 0.035, 0.085, 0.17, m("#77706a", 0.4, 0.7))
            face(hull, [(s * 1.2, 3.0, z - 0.3), (s * 2.0, 2.9, z - 0.3), (s * 2.0, 2.9, z + 0.3), (s * 1.2, 3.0, z + 0.3)], SILVER, (0, 1, 0)) # Turns the jets' heat away
    # Roof: hatch, docking ring, aerials, a tracking light
    hull.lathe([(0, 0.52), (0.10, 0.50), (0.22, 0.40), (0.22, 0.34), (0.08, 0.30), (0.08, 0.0)], (0, 5.44, 0.05), WHITE, "y", 24)
    hull.tube([(-0.85, 5.3, -0.9), (-0.98, 5.95, -0.95)], 0.012, WHITE, 5); hull.tube([(0.85, 5.3, -0.9), (0.98, 5.95, -0.95)], 0.012, WHITE, 5)
    for s in (-1, 1): hull.lathe([(0, 0.05), (0.02, 0.10), (0.05, 0.10), (0.05, 0.0)], (s * (0.98), 5.93, -0.95), WHITE, "y", 10)
    hull.lathe([(0, 0.07), (0.10, 0.07), (0.13, 0.04), (0.14, 0)], (0, 5.44, 0.80), m("#ffe9c0", 0.3, 0, 0, 8), "y", 12)
    hull.tube([(-0.7, 5.3, -0.2), (-1.35, 5.62, 0.1)], 0.03, METAL, 8)
    face(hull, [(-0.30, 5.42, 0.95), (0.30, 5.42, 0.95), (0.30, 5.40, 1.12), (-0.30, 5.40, 1.12)], ORANGE, (0, 1, 0))


def dish():
    d = Mesh()
    out = [(0.0, 0.0), (0.02, 0.10), (0.06, 0.20), (0.12, 0.29), (0.155, 0.33)]
    a = np.linspace(0, 2 * np.pi, 23)
    g = np.array([[(r * math.cos(t), r * math.sin(t), y) for t in a] for y, r in out])
    d.grid(g, WHITE, 60, turn=True); d.grid(g + [0, 0, -0.008], shade(WHITE, 0.8), 60)
    for t in (0.3, 2.4, 4.5): d.tube([(0.28 * math.cos(t), 0.28 * math.sin(t), 0.12), (0, 0, 0.34)], 0.007, METAL, 5)
    d.lathe([(0.30, 0.0), (0.30, 0.035), (0.37, 0.035), (0.37, 0.0)], (0, 0, 0), ORANGE, "z", 10)
    d.box((0.09, 0.09, 0.12), (0, 0, -0.06), DARK, 0.02)
    return d


# Inside -----------------------------------------------------------------------------------------

inward = lambda p: MIDDLE + (np.asarray(p, float) - MIDDLE) * [0.955, 0.965, 0.955]


def cabin():
    c = Mesh()
    tones = {"panel": PANEL_GRAY, "front": SAGE, "jaw": SAGE, "cheek": SAGE, "side": SAGE, "flank": SAGE_DARK, "sill": INK, "reveal": INK, "brow": CREAM, "temple": CREAM, "shoulder": CREAM, "crown": CREAM, "roof": CREAM, "back": CLOTH, "floor": SAGE_DARK}
    for points, way, name in cabin_faces():
        face(c, [inward(p) for p in points], tones[name], [-w for w in way])
    for s in (-1, 1): # The reveals of the windows, black so that nothing shines in the glass
        x = lambda p: np.array((s * p[0], p[1], p[2]))
        mid = (x(A) + x(B) + x(C)) / 3
        for a, b in ((A, B), (B, C), (C, A)):
            p, q = x(a), x(b)
            face(c, [p, q, inward(q), inward(p)], INK, mid - (p + q) / 2)
            c.tube([inward(p), inward(q)], 0.016, INK, 6)
    # The instrument panel between the windows, PANEL in lander_panel.gd: x -0.34..0.34, y 3.97..5.16, z 1.33
    c.box((0.70, 1.20, 0.05), (0, 4.565, 1.345), SAGE_DARK, 0.012)
    c.box((0.74, 0.03, 0.10), (0, 5.175, 1.32), INK, 0.01) # Glare shield
    # Lower consoles that lean back, one before each window, with their switches
    for s in (-1, 1):
        tilt = np.array([[1, 0, 0], [0, math.cos(-0.9), -math.sin(-0.9)], [0, math.sin(-0.9), math.cos(-0.9)]])
        c.box((0.86, 0.30, 0.05), (s * 0.66, 3.62, 0.84), PANEL_GRAY, 0.012, turn=tilt)
        c.box((0.86, 0.42, 0.10), (s * 0.66, 3.36, 0.90), SAGE, 0.02)
        for i in range(9):
            for j in range(2):
                p = np.array([s * 0.66 - 0.36 + i * 0.09, 3.62, 0.84]) + tilt @ np.array([0, -0.06 + j * 0.12, -0.03])
                c.box((0.026, 0.026, 0.012), p, INK)
                c.tube([p, p + tilt @ np.array([0, 0.012 * (1 if (i * 7 + j) % 3 else -1), -0.036])], 0.005, METAL, 5)
        c.box((0.86, 0.006, 0.006), (s * 0.66, 3.62 + 0.02, 0.81), CREAM)
        # Armrests for the hand controllers
        c.box((0.14, 0.05, 0.36), (s * 0.95, 3.98, 0.42), INK, 0.02)
        c.tube([(s * 0.95, 3.3, 0.35), (s * 0.95, 3.97, 0.40)], 0.022, METAL, 8)
    c.box((0.14, 0.05, 0.36), (0.18, 3.98, 0.60), INK, 0.02); c.tube([(0.18, 3.05, 0.60), (0.18, 3.97, 0.60)], 0.022, METAL, 8)
    c.box((0.74, 0.74, 0.04), (0, 3.44, 1.335), CREAM, 0.03) # The hatch, from inside
    c.tube([(-0.25, 3.45, 1.28), (0.25, 3.45, 1.28)], 0.018, ORANGE, 8)
    for x in (-0.25, 0.25): c.tube([(x, 3.45, 1.28), (x, 3.45, 1.33)], 0.018, ORANGE, 8)
    # Breakers down both side walls
    for s in (-1, 1):
        c.box((0.04, 0.62, 0.86), (s * 1.17, 4.50, 0.02), PANEL_GRAY, 0.01)
        for j in range(6):
            c.box((0.006, 0.004, 0.80), (s * 1.148, 4.27 + j * 0.095, 0.02), CREAM)
            for i in range(12):
                if (i * 5 + j * 3) % 11 == 0: continue
                p = (s * 1.145, 4.235 + j * 0.095, -0.36 + i * 0.066)
                out_ = 0.035 if (i + 2 * j) % 13 == 5 else 0.018
                c.tube([p, (p[0] - s * out_, p[1], p[2])], 0.011, INK if (i + j) % 7 else ORANGE, 6)
    # Behind: the engine's cover to sit on, lockers, hoses, a net with somebody's lunch
    c.lathe([(0, 0.40), (0.50, 0.40), (0.55, 0.36), (0.55, 0.0)], (0, 3.05, -0.14), CLOTH, "y", 22)
    c.lathe([(0.1, 0.405), (0.13, 0.405)], (0, 3.05, -0.14), ORANGE, "y", 22)
    for s in (-1, 1):
        for y, h in ((3.45, 0.5), (4.0, 0.5), (4.52, 0.42)):
            c.box((0.52, h, 0.10), (s * 0.82, y, -0.46), CREAM if s * y > 0 else SAGE, 0.025)
            c.box((0.12, 0.022, 0.02), (s * 0.82, y + h / 2 - 0.09, -0.40), ORANGE)
    c.box((0.86, 1.15, 0.08), (0, 4.5, -0.47), SAGE, 0.03)
    c.box((0.70, 0.06, 0.03), (0, 4.9, -0.42), INK)
    for x in (-0.28, 0.02, 0.27):
        pts = [(x + 0.05 * math.sin(t * 5 + x * 9), 4.95 - t * 1.25, -0.38 + 0.10 * math.sin(t * math.pi)) for t in np.linspace(0, 1, 12)]
        c.tube(pts, 0.024, SAGE_DARK if x < 0 else CREAM, 8)
    c.box((0.26, 0.10, 0.18), (-0.86, 4.83, -0.30), m("#a84e2a", 0.9), 0.03)
    c.lathe([(0, 0.05), (0.2, 0.05), (0.22, 0.035), (0.26, 0.035), (0.26, 0)], (-0.62, 4.78, -0.32), METAL, "y", 14) # A thermos
    # Overhead: a small window, handholds, two lamps
    c.lathe([(-0.05, 0.36), (0.0, 0.36), (0.0, 0.30), (-0.03, 0.27), (-0.03, 0.0)], (0, 5.42, 0.05), CREAM, "y", 20)
    for s in (-1, 1):
        c.tube([(s * 0.5, 5.36, 0.45), (s * 0.5, 5.30, 0.42), (s * 0.5, 5.30, -0.25), (s * 0.5, 5.36, -0.28)], 0.014, ORANGE, 8)
        c.box((0.07, 0.03, 0.20), (s * 0.24, 5.40, 0.62), CREAM, 0.01); c.box((0.05, 0.012, 0.17), (s * 0.24, 5.38, 0.62), m("#ffe6bd", 0.4, 0, 0, 5))
    return c


def models():
    hull, feet = Mesh(), Mesh()
    descent(hull); porch(hull); ascent(hull)
    for i in range(4): leg(hull, feet, i * math.pi / 2)
    made = {"Hull": hull, "Feet": feet, "Dish": dish(), "Cabin": cabin()}
    write_glb(R / "art/models/moon_lander/katydid.glb", made)
    print({k: v.count() for k, v in made.items()})
    made = pads()
    write_glb(R / "art/models/moon_lander/pads.glb", made)
    print({k: v.count() for k, v in made.items()})


# The landing pads --------------------------------------------------------------------------------

DIGITS = {1: "bc", 2: "abged", 3: "abgcd"}


def pads():
    """What lies and stands at the pads. The number reads the right way up for somebody coming from the north."""
    ring, made = Mesh(), {}
    for i in range(24): # Cloth strips, pegged down
        a0, a1 = [math.tau * (i + k) / 24 for k in (0.07, 0.93)]
        mat = m("#e2551a", 0.9) if i % 2 else m("#eceae0", 0.9)
        t = np.linspace(a0, a1, 5)
        rows = [[(r * math.sin(a), 0.03 + 0.006 * math.sin(a * 40), r * math.cos(a)) for a in t] for r in (7.15, 7.6)]
        ring.grid(rows, mat, 60, turn=False)
        for a in (a0, a1): ring.box((0.05, 0.05, 0.05), (7.38 * math.sin(a), 0.03, 7.38 * math.cos(a)), METAL)
    for k in range(4): # The middle: a cross with an open heart
        c, s = math.cos(k * math.pi / 2), math.sin(k * math.pi / 2)
        at = lambda x, z: (x * c + z * s, 0.03, -x * s + z * c)
        face(ring, [at(-0.14, 0.5), at(0.14, 0.5), at(0.14, 1.9), at(-0.14, 1.9)], m("#e2551a", 0.9), (0, 1, 0))
    for i in range(8): # Lamp stakes
        a = math.tau * (i + 0.5) / 8
        p = np.array([9.2 * math.sin(a), 0, 9.2 * math.cos(a)])
        ring.tube([p, p + [0, 0.42, 0]], 0.018, METAL, 6)
        ring.lathe([(0.40, 0.0), (0.40, 0.09), (0.44, 0.09), (0.44, 0.06), (0.52, 0.055), (0.55, 0.0)], p, m("#ffb35a", 0.4, 0, 0, 8), "y", 12)
        ring.box((0.16, 0.02, 0.16), p + [0, 0.01, 0], ORANGE)
    made["Ring"] = ring
    for n, on in DIGITS.items():
        d = Mesh()
        w, h, k = 0.95, 1.05, 0.34
        bars = {"a": (-w, 2 * h, w, 2 * h), "b": (w, h, w, 2 * h), "c": (w, 0, w, h), "d": (-w, 0, w, 0), "e": (-w, 0, -w, h), "f": (-w, h, -w, 2 * h), "g": (-w, h, w, h)}
        for q in on:
            x0, y0, x1, y1 = bars[q]
            if n == 1: x0 = x1 = 0
            corners = [(x0 - k / 2, y0 - k / 2), (x1 + k / 2, y0 - k / 2), (x1 + k / 2, y1 + k / 2), (x0 - k / 2, y1 + k / 2)]
            face(d, [(-x, 0.035 + 0.002 * ord(q) % 0.01, 3.2 + y) for x, y in corners], m("#e2551a", 0.9), (0, 1, 0))
        made[f"N{n}"] = d
    # A post with a box on it: the switch at home, the visitors' book elsewhere
    post = Mesh()
    post.tube([(0, 0, 0), (0, 1.0, 0)], 0.03, METAL, 8); post.box((0.34, 0.02, 0.34), (0, 0.01, 0), DARK)
    for s in (-1, 1): post.tube([(0, 0.55, 0), (s * 0.28, 0.0, -0.18)], 0.014, METAL, 6)
    post.box((0.46, 0.34, 0.16), (0, 1.14, 0), WHITE, 0.03); post.box((0.40, 0.045, 0.012), (0, 1.27, 0.08), ORANGE)
    made["Post"] = post
    # Ed's fuel cart, with its hose laid out
    cart = Mesh()
    ball = [(-0.95, 0.0), (-0.92, 0.16), (-0.82, 0.30), (-0.62, 0.40), (0.62, 0.40), (0.82, 0.30), (0.92, 0.16), (0.95, 0.0)]
    cart.lathe(ball, (0, 0.92, 0.30), WHITE, "x", 22); cart.lathe([(x, r) for x, r in ball], (0, 0.92, -0.52), SILVER, "x", 22)
    for x in (-0.5, 0.5):
        cart.box((0.06, 0.10, 1.7), (x, 0.50, -0.1), SAGE_DARK, 0.01)
        for z in (0.3, -0.52): cart.lathe([(x - 0.03, 0.405), (x - 0.03, 0.42), (x + 0.03, 0.42), (x + 0.03, 0.405)], (0, 0.92, z), ORANGE, "x", 22)
        for z in (0.72, -0.92):
            cart.lathe([(-0.09, 0.0), (-0.09, 0.26), (-0.06, 0.33), (0.06, 0.33), (0.09, 0.26), (0.09, 0.0)], (x * 1.45, 0.33, z), m("#8d9092", 0.5, 0.5), "x", 16)
            cart.tube([(0, 0.33, z), (x * 1.45, 0.33, z)], 0.03, DARK, 6)
    cart.tube([(-0.95, 0.5, -0.1), (-1.7, 0.42, -0.1), (-1.85, 0.85, -0.1)], 0.025, METAL, 6)
    cart.box((0.30, 0.24, 0.10), (0.35, 1.45, 0.05), SAGE, 0.02)
    hose = [(0.95 + t * 2.6, max(0.05, 0.9 - t * 3.2), 0.30 + 0.55 * math.sin(t * 7)) for t in np.linspace(0, 1, 26)]
    cart.tube(hose, 0.045, m("#c8691f", 0.8), 8)
    made["Cart"] = cart
    # Theo's windsock, held open by a wire
    sock = Mesh()
    sock.tube([(0, 0, 0), (0, 3.0, 0)], 0.022, WHITE, 8); sock.box((0.4, 0.02, 0.4), (0, 0.01, 0), DARK)
    a = np.linspace(0, math.tau, 17)
    for i in range(6):
        q = [[(0.05 + x, 2.85 + r * math.sin(t), r * math.cos(t)) for t in a] for x, r in ((i * 0.24, 0.20 - i * 0.018), ((i + 1) * 0.24, 0.20 - (i + 1) * 0.018))]
        mat = ORANGE if i % 2 == 0 else WHITE
        sock.grid(q, mat, 60); sock.grid(q, shade(mat, 0.7), 60, turn=True)
    sock.box((0.22, 0.12, 0.008), (0, 1.45, 0.03), CREAM)
    made["Sock"] = sock
    return made


# Pictures ---------------------------------------------------------------------------------------

font = lambda name, size: ImageFont.truetype(str(R / f"art/fonts/{name}.ttf"), size)


def crinkle():
    """Foil that has been folded: flat facets at all angles, as a normal map that repeats."""
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n
    nx, ny = np.zeros((n, n)), np.zeros((n, n))
    for count, amount in ((26, 0.55), (110, 0.42), (420, 0.22)):
        px, py = rng.random(count), rng.random(count)
        tilt = rng.normal(0, amount, (count, 2))
        best, second, who = np.full((n, n), 9.0), np.full((n, n), 9.0), np.zeros((n, n), int)
        for i in range(count):
            dx, dy = np.abs(x - px[i]), np.abs(y - py[i])
            d = np.hypot(np.minimum(dx, 1 - dx) * rng.uniform(0.6, 1.5), np.minimum(dy, 1 - dy) * rng.uniform(0.6, 1.5))
            near = d < best
            second = np.where(near, best, np.minimum(second, d)); who = np.where(near, i, who); best = np.minimum(best, d)
        nx += tilt[who, 0]; ny += tilt[who, 1]
    k = 1 / np.sqrt(1 + nx ** 2 + ny ** 2)
    out = np.stack([nx * k * 0.5 + 0.5, ny * k * 0.5 + 0.5, k], -1)
    im = Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))
    im.filter(ImageFilter.GaussianBlur(0.8)).save(ART / "crinkle.png")


ALT_K, ALT_TOP, RATE_K, RATE_TOP = 40.0, 3000.0, 4.0, 100.0
TAPE_PX = 260 # Pixels for each step of 1 on the tapes' scale


def tape_alt(ft): return math.log(1 + ft / ALT_K)
def tape_rate(fps): return math.copysign(math.log(1 + abs(fps) / RATE_K), fps)


def tapes():
    """Two strips the script slides behind a slot. Distances on them grow like a logarithm."""
    big, small = font("sign", 34), font("sign", 26)
    for name, low, high, at, marks in (
            ("tape_altitude", 0, tape_alt(ALT_TOP), tape_alt, [(v, True) for v in (0, 10, 20, 30, 40, 50, 60, 80, 100, 150, 200, 250, 300, 400, 500, 700, 1000, 1500, 2000, 2500, 3000)] + [(v, False) for v in [5, 15, 25, 35, 45, 55, 70, 90, 125, 175, 225, 275, 350, 450, 600, 850, 1250, 1750]]),
            ("tape_rate", tape_rate(-RATE_TOP), tape_rate(RATE_TOP), tape_rate, [(s * v, True) for s in (-1, 1) for v in (1, 2, 3, 4, 5, 7, 10, 15, 20, 30, 40, 60, 80, 100)] + [(0, True)] + [(s * v, False) for s in (-1, 1) for v in (0.5, 1.5, 2.5, 6, 12, 25, 50)])):
        pad = 130
        tall = int((high - low) * TAPE_PX) + pad * 2
        im = Image.new("RGB", (128, tall), "#e9e6d8")
        d = ImageDraw.Draw(im)
        if name == "tape_rate":
            zero = tall - pad - (0 - low) * TAPE_PX
            d.rectangle([0, zero, 128, tall], fill="#2a2d2e")
            y5 = tall - pad - (tape_rate(-5) - low) * TAPE_PX
            d.rectangle([0, y5, 14, tall], fill="#d2571e") # Faster than this is a hard landing
        else:
            y = tall - pad
            d.rectangle([0, y, 128, tall], fill="#d2571e")
        for v, major in marks:
            y = tall - pad - (at(v) - low) * TAPE_PX
            ink = "#f0ede0" if name == "tape_rate" and v < 0 else "#17191a"
            d.line([128 - (34 if major else 20), y, 128, y], fill=ink, width=4 if major else 3)
            if major:
                d.text((88, y), f"{abs(v)}", font=big if abs(v) < 1000 else small, fill=ink, anchor="rm")
        im.save(ART / f"{name}.png")
        print(name, im.size)


def attitude():
    """The ball: gray above the horizon, black below, a line for every ten degrees."""
    w, h = 1024, 512
    im = Image.new("RGB", (w, h), "#c9ccc4")
    d = ImageDraw.Draw(im)
    d.rectangle([0, h // 2, w, h], fill="#1b1d1e")
    f = font("sign", 22)
    for k in range(-8, 9):
        y = h / 2 - k * 10 / 180 * h
        ink = "#1b1d1e" if k > 0 else "#e6e4d6"
        if k == 0:
            d.line([0, y, w, y], fill="#d2571e", width=5); continue
        for a in range(0, 360, 30):
            x = a / 360 * w
            reach = 26 if k % 3 == 0 else 15
            d.line([x - reach, y, x + reach, y], fill=ink, width=3)
            if k % 3 == 0: d.text((x + reach + 5, y), str(abs(k * 10)), font=f, fill=ink, anchor="lm")
    for a in range(0, 360, 10):
        x = a / 360 * w
        d.line([x, 60, x, h - 60], fill="#8b8f88" if a % 30 else "#6d716b", width=1 if a % 30 else 2)
        for s, ink in ((-1, "#1b1d1e"), (1, "#e6e4d6")):
            d.line([x, h / 2, x, h / 2 + s * (16 if a % 30 else 9)], fill=ink, width=2)
        if a % 30 == 0: d.text((x, h / 2 - 22), f"{a // 10:02d}", font=f, fill="#1b1d1e", anchor="mb")
    im.save(ART / "attitude.png")


def dials():
    """Round faces, side by side: propellant, thrust, homing. And the cross-pointer."""
    s = 512
    im = Image.new("RGB", (s * 4, s), "#111314")
    d = ImageDraw.Draw(im)
    big, small, tiny = font("sign", 54), font("sign", 34), font("sign", 26)
    ink = "#ece9dc"
    def dial(i, title, unit, labels, red=None):
        cx, cy, r = i * s + s / 2, s / 2, s / 2 - 14
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill="#17191a", outline="#3a3d3e", width=4)
        turn = lambda t: math.radians(-135 + 270 * t)
        if red:
            d.arc([cx - r + 14, cy - r + 14, cx + r - 14, cy + r - 14], -90 - 135 + 270 * red[0], -90 - 135 + 270 * red[1], fill="#d2571e", width=16)
        n = len(labels)
        for k in range((n - 1) * 5 + 1):
            a = turn(k / ((n - 1) * 5)); major = k % 5 == 0
            q = [(cx + math.sin(a) * v, cy - math.cos(a) * v) for v in (r - 14, r - (52 if major else 34))]
            d.line(q, fill=ink, width=7 if major else 3)
            if major: d.text((cx + math.sin(a) * (r - 88), cy - math.cos(a) * (r - 88)), str(labels[k // 5]), font=big, fill=ink, anchor="mm")
        d.text((cx, cy + 92), title, font=small, fill=ink, anchor="mm"); d.text((cx, cy + 130), unit, font=tiny, fill="#a9aca2", anchor="mm")
    dial(0, "PROPELLANT", "PERCENT", [0, 20, 40, 60, 80, 100], (0, 0.15))
    dial(1, "THRUST", "PERCENT", [0, 20, 40, 60, 80, 100], (0.92, 1))
    cx, r = 2 * s + s / 2, s / 2 - 14 # Homing: the needle points to the pad, straight ahead is up
    d.ellipse([cx - r, 14, cx + r, s - 14], fill="#17191a", outline="#3a3d3e", width=4)
    for a in range(0, 360, 10):
        t = math.radians(a)
        d.line([(cx + math.sin(t) * v, s / 2 - math.cos(t) * v) for v in (r - 14, r - (50 if a % 30 == 0 else 30))], fill=ink, width=6 if a % 30 == 0 else 3)
    d.polygon([(cx, 74), (cx - 20, 112), (cx + 20, 112)], fill="#d2571e")
    d.text((cx, s / 2 + 84), "PAD", font=small, fill=ink, anchor="mm")
    x0 = 3 * s # Cross-pointer: speed over the ground
    d.rectangle([x0 + 10, 10, x0 + s - 10, s - 10], fill="#17191a", outline="#3a3d3e", width=4)
    for k in range(-4, 5):
        v = x0 + s / 2 + k * 52
        reach = 20 if k % 2 == 0 else 11
        d.line([v, s / 2 - reach, v, s / 2 + reach], fill=ink, width=4); d.line([x0 + s / 2 - reach, s / 2 + k * 52, x0 + s / 2 + reach, s / 2 + k * 52], fill=ink, width=4)
        if k % 2 == 0 and k:
            d.text((v, s - 44), str(abs(k * 5)), font=small, fill=ink, anchor="mm"); d.text((x0 + 42, s / 2 + k * 52), str(abs(k * 5)), font=small, fill=ink, anchor="mm")
    d.text((x0 + s - 24, 40), "FT/SEC", font=tiny, fill="#a9aca2", anchor="rm")
    d.text((x0 + 24, 40), "ACROSS", font=tiny, fill="#a9aca2", anchor="lm")
    im.save(ART / "dials.png")




def streaks():
    """Soft noise that repeats, stretched into flying dust by the shader."""
    from scipy import ndimage
    out = []
    for sigma in (7, 3):
        x = ndimage.gaussian_filter(rng.normal(0, 1, (256, 256)), sigma, mode="wrap") + 0.6 * ndimage.gaussian_filter(rng.normal(0, 1, (256, 256)), sigma / 2.5, mode="wrap") / 2.5
        x = np.argsort(np.argsort(x.ravel())).reshape(256, 256) / 65535
        out.append(x)
    Image.fromarray((np.stack([*out, out[0] * 0], -1) * 255).astype(np.uint8)).save(ART / "streaks.png")


if __name__ == "__main__":
    ART.mkdir(parents=True, exist_ok=True)
    jobs = dict(model=models, crinkle=crinkle, tapes=tapes, attitude=attitude, dials=dials, streaks=streaks)
    for name in sys.argv[1:] or jobs:
        jobs[name]()
