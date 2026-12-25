"""The slot hall's symbols, drawn from flat shapes with one ink line, as on reel strips of 1962.

Every function draws in a square from -1 to 1, with y downward, on a Pen.
"""
import math

from PIL import Image, ImageDraw

INK = "#1d1420"
CORAL, TANGERINE, GOLD, CREAM = "#d8452f", "#e8802c", "#f0b83c", "#f6e8c4"
TURQUOISE, TEAL, NIGHT, PLUM = "#2fa9a0", "#12595c", "#16224a", "#7a2c5c"
GREEN, LEAF, PINK, SKIN, WHITE = "#3f8a3a", "#7dbb3f", "#f08a8a", "#f4c69a", "#fffaf0"
BROWN, TAN, GRAY, STEEL, YELLOW = "#7a4a2a", "#c98f55", "#8d8a92", "#b9c4cc", "#f7d64a"


class Pen:
    """Draws in units of half a square around (x, y) of an image, `scale` pixels to a unit."""

    def __init__(self, image, x, y, scale, line=0.045):
        self.draw, self.x, self.y, self.scale, self.line = ImageDraw.Draw(image), x, y, scale, line

    def at(self, points):
        return [(self.x + a * self.scale, self.y + b * self.scale) for a, b in points]

    def poly(self, points, fill, ink=INK, line=None):
        pts = self.at(points)
        self.draw.polygon(pts, fill=fill)
        if ink:
            self.path(points + points[:1], ink, line)

    def path(self, points, ink=INK, line=None):
        w = max(1, round((line or self.line) * self.scale))
        pts = self.at(points)
        self.draw.line(pts, fill=ink, width=w, joint="curve")
        for x, y in (pts[0], pts[-1]):
            self.draw.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=ink)

    def blob(self, points, fill, ink=INK, line=None):
        """A smooth closed curve through the points."""
        self.poly(curve(points, True), fill, ink, line)

    def bend(self, points, ink=INK, line=None):
        self.path(curve(points, False), ink, line)

    def oval(self, x, y, w, h, fill, ink=INK, turn=0.0, line=None):
        c, s = math.cos(turn), math.sin(turn)
        pts = [(x + c * w * math.cos(t) - s * h * math.sin(t), y + s * w * math.cos(t) + c * h * math.sin(t)) for t in (math.tau * i / 48 for i in range(48))]
        self.poly(pts, fill, ink, line)

    def star(self, x, y, r, fill, points=5, waist=0.42, ink=INK, turn=0.0, far=1.0, line=None):
        pts = []
        for i in range(points * 2):
            d = r * ((1 if i % 4 == 0 else far) if i % 2 == 0 else waist)
            a = math.pi * i / points - math.pi / 2 + turn
            pts.append((x + d * math.cos(a), y + d * math.sin(a)))
        self.poly(pts, fill, ink, line)

    def eye(self, x, y, r=0.09, look=0.03):
        self.oval(x, y, r, r * 1.15, WHITE, line=0.025)
        self.oval(x + look, y + r * 0.15, r * 0.5, r * 0.6, INK, None)

    def smile(self, x, y, w, h, line=None):
        self.path([(x + w * math.cos(t), y + h * math.sin(t)) for t in (math.pi * (0.12 + 0.76 * i / 12) for i in range(13))], INK, line or 0.04)


def curve(points, closed):
    out, n = [], len(points)
    for i in range(n if closed else n - 1):
        p = [points[(i + k) % n] if closed else points[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2)]
        for j in range(10):
            t = j / 10
            out.append(tuple(0.5 * (2 * p[1][a] + (p[2][a] - p[0][a]) * t + (2 * p[0][a] - 5 * p[1][a] + 4 * p[2][a] - p[3][a]) * t * t
                                    + (3 * p[1][a] - p[0][a] - 3 * p[2][a] + p[3][a]) * t ** 3) for a in (0, 1)))
    return out if closed else out + [points[-1]]


# --- The seven who pay the jackpot

def hat(p, x, y, w, color, band=CORAL, turn=0.0):
    c, s = math.cos(turn), math.sin(turn)
    t = lambda pts: [(x + (a * c - b * s) * w, y + (a * s + b * c) * w) for a, b in pts]
    p.blob(t([(-1, -0.12), (-0.5, 0.06), (0, 0.1), (0.5, 0.06), (1, -0.12), (0.6, 0.2), (0, 0.26), (-0.6, 0.2)]), color)
    p.blob(t([(-0.52, 0.08), (-0.46, -0.5), (-0.2, -0.68), (0, -0.56), (0.2, -0.68), (0.46, -0.5), (0.52, 0.08), (0, 0.14)]), color)
    p.poly(t([(-0.51, 0.08), (-0.49, -0.12), (0, -0.05), (0.49, -0.12), (0.51, 0.08), (0, 0.15)]), band)


def mule(p):
    p.blob([(-0.28, -0.4), (-0.62, -0.95), (-0.48, -1.0), (-0.1, -0.5)], TAN)
    p.blob([(0.28, -0.4), (0.62, -0.95), (0.48, -1.0), (0.1, -0.5)], TAN)
    p.blob([(-0.3, -0.5), (-0.52, -0.86), (-0.46, -0.88), (-0.18, -0.52)], PINK, None)
    p.blob([(0.3, -0.5), (0.52, -0.86), (0.46, -0.88), (0.18, -0.52)], PINK, None)
    p.blob([(0, -0.62), (0.34, -0.48), (0.36, 0), (0.3, 0.4), (0, 0.55), (-0.3, 0.4), (-0.36, 0), (-0.34, -0.48)], TAN)
    p.blob([(0, 0.18), (0.36, 0.26), (0.46, 0.6), (0.24, 0.9), (0, 0.94), (-0.24, 0.9), (-0.46, 0.6), (-0.36, 0.26)], CREAM)
    p.star(0, -0.55, 0.26, BROWN, 5, 0.5)
    p.oval(-0.17, 0.42, 0.06, 0.08, INK, None); p.oval(0.17, 0.42, 0.06, 0.08, INK, None)
    p.path([(-0.24, 0.74), (-0.1, 0.68), (0.1, 0.7), (0.26, 0.64)], INK, 0.05)
    p.poly([(-0.06, 0.7), (0.07, 0.7), (0.06, 0.82), (-0.05, 0.82)], WHITE, line=0.025)
    p.eye(-0.17, -0.1, 0.11); p.eye(0.17, -0.1, 0.11)
    p.path([(-0.33, -0.28), (-0.06, -0.16)], INK, 0.07); p.path([(0.33, -0.28), (0.06, -0.16)], INK, 0.07)
    p.path([(0.3, 0.7), (0.72, 0.52)], LEAF, 0.05); p.star(0.74, 0.5, 0.13, YELLOW, 6, 0.5, line=0.025)


def rabbit(p):
    p.blob([(-0.22, -0.2), (-0.42, -0.75), (-0.32, -1.0), (-0.14, -0.8), (-0.05, -0.25)], TAN)
    p.blob([(0.05, -0.25), (0.12, -0.7), (0.4, -0.92), (0.62, -0.7), (0.52, -0.62), (0.36, -0.62), (0.24, -0.2)], TAN)
    p.blob([(-0.21, -0.35), (-0.32, -0.75), (-0.27, -0.88), (-0.18, -0.72), (-0.13, -0.35)], PINK, None)
    p.blob([(0, -0.42), (0.36, -0.28), (0.52, 0.12), (0.36, 0.5), (0, 0.62), (-0.36, 0.5), (-0.52, 0.12), (-0.36, -0.28)], TAN)
    p.blob([(0, 0.12), (0.26, 0.2), (0.32, 0.42), (0, 0.58), (-0.32, 0.42), (-0.26, 0.2)], CREAM, None)
    p.eye(-0.2, -0.02, 0.12, 0.04)
    p.path([(0.1, 0.02), (0.2, -0.05), (0.32, 0.02)], INK, 0.05) # A wink.
    p.blob([(-0.07, 0.17), (0.07, 0.17), (0, 0.27)], CORAL, line=0.03)
    p.smile(0, 0.3, 0.17, 0.12)
    p.poly([(-0.05, 0.42), (0.05, 0.42), (0.05, 0.53), (-0.05, 0.53)], WHITE, line=0.02)
    for side in (-1, 1):
        for y in (0.24, 0.33):
            p.path([(side * 0.3, y), (side * 0.68, y - 0.06 + (y - 0.24) * 1.8)], INK, 0.022)
    p.poly([(-0.42, 0.6), (0, 0.72), (-0.42, 0.96)], CORAL); p.poly([(0.42, 0.6), (0, 0.72), (0.42, 0.96)], CORAL)
    p.oval(0, 0.74, 0.09, 0.1, GOLD)


def cactus(p, face=True):
    for side in (-1, 1):
        p.blob([(side * 0.2, 0.36), (side * 0.6, 0.34), (side * 0.72, 0.1), (side * 0.7, -0.16), (side * 0.56, -0.24), (side * 0.44, -0.14), (side * 0.44, 0.06), (side * 0.2, 0.1)], GREEN)
    p.blob([(0, -0.62), (0.26, -0.5), (0.32, 0), (0.32, 0.6), (0.28, 0.94), (-0.28, 0.94), (-0.32, 0.6), (-0.32, 0), (-0.26, -0.5)], GREEN)
    for x in (-0.16, 0, 0.16):
        p.path([(x, 0.62), (x, 0.88)], "#2a6a30", 0.03)
    for x, y in ((-0.6, -0.05), (0.6, 0.12), (-0.52, 0.25), (0.62, -0.12), (0.22, 0.52), (-0.22, 0.56)):
        p.path([(x - 0.03, y - 0.03), (x + 0.03, y + 0.03)], CREAM, 0.022); p.path([(x + 0.03, y - 0.03), (x - 0.03, y + 0.03)], CREAM, 0.022)


def pete(p):
    cactus(p)
    p.eye(-0.12, -0.18, 0.09, -0.02); p.eye(0.13, -0.18, 0.09, -0.02)
    p.blob([(0, 0.04), (0.14, 0), (0.3, 0.1), (0.36, 0.02), (0.24, 0.2), (0.06, 0.16), (0, 0.12), (-0.06, 0.16), (-0.24, 0.2), (-0.36, 0.02), (-0.3, 0.1), (-0.14, 0)], BROWN)
    p.smile(0, 0.2, 0.1, 0.07)
    p.blob([(-0.3, 0.32), (0, 0.42), (0.3, 0.32), (0.14, 0.52), (0, 0.66), (-0.14, 0.52)], CORAL)
    hat(p, 0, -0.42, 0.68, CREAM, CORAL)


def atom(p):
    for turn in (0.0, 1.05, 2.1):
        c, s = math.cos(turn), math.sin(turn)
        ring = [(c * 0.92 * math.cos(t) - s * 0.3 * math.sin(t), s * 0.92 * math.cos(t) + c * 0.3 * math.sin(t)) for t in (math.tau * i / 60 for i in range(61))]
        p.path(ring, INK, 0.085); p.path(ring, TURQUOISE, 0.045)
    p.oval(0, 0, 0.46, 0.46, CORAL)
    p.oval(-0.16, -0.24, 0.12, 0.07, PINK, None, -0.6)
    p.eye(-0.15, -0.06, 0.11, 0.03); p.eye(0.16, -0.06, 0.11, 0.03)
    p.poly([(-0.24, 0.12), (0.24, 0.12), (0.17, 0.27), (0, 0.33), (-0.17, 0.27)], WHITE, line=0.035)
    p.path([(-0.22, 0.2), (0.22, 0.2)], INK, 0.02)
    p.path([(-0.3, -0.24), (-0.08, -0.22)], INK, 0.05); p.path([(0.08, -0.26), (0.28, -0.3)], INK, 0.05)
    for x, y, c in ((0.9, 0.05, GOLD), (-0.5, 0.78, GOLD), (-0.42, -0.8, GOLD)):
        p.oval(x, y, 0.1, 0.1, c)


def maid(p):
    p.blob([(-0.5, 0.5), (0, 0.42), (0.5, 0.5), (0.66, 0.96), (-0.66, 0.96)], CORAL)
    p.star(0, 0.76, 0.14, YELLOW, 5, 0.42, line=0.025)
    p.oval(0, -0.12, 0.72, 0.72, "#bfe4e6")
    p.blob([(0, -0.62), (0.38, -0.5), (0.48, -0.1), (0.5, 0.28), (0.34, 0.36), (-0.34, 0.36), (-0.52, 0.26), (-0.48, -0.12), (-0.38, -0.5)], TANGERINE)
    p.blob([(0, -0.42), (0.26, -0.32), (0.3, 0.02), (0.16, 0.28), (0, 0.36), (-0.16, 0.28), (-0.3, 0.02), (-0.26, -0.32)], SKIN)
    p.blob([(-0.3, -0.05), (-0.28, -0.42), (0.02, -0.52), (0.32, -0.36), (0.32, -0.12), (0.1, -0.3), (-0.12, -0.28)], TANGERINE)
    for side in (-1, 1):
        p.oval(side * 0.13, -0.05, 0.05, 0.06, INK, None)
        p.path([(side * 0.07, -0.15), (side * 0.15, -0.17), (side * 0.23, -0.13)], INK, 0.03)
        p.oval(side * 0.2, 0.08, 0.05, 0.035, PINK, None)
    p.blob([(-0.09, 0.15), (0, 0.18), (0.09, 0.15), (0, 0.25)], CORAL, None)
    p.path([(-0.5, -0.42), (-0.6, -0.2), (-0.6, 0.04)], WHITE, 0.06)
    p.poly([(-0.5, 0.44), (0.5, 0.44), (0.56, 0.58), (-0.56, 0.58)], STEEL)
    p.path([(0.3, -0.78), (0.42, -0.94)], INK, 0.05); p.oval(0.44, -0.94, 0.07, 0.07, GOLD)


def mermaid(p):
    p.blob([(0.02, 0.42), (0.3, 0.5), (0.46, 0.74), (0.2, 0.86), (-0.12, 0.82), (-0.34, 0.6), (-0.2, 0.38)], TURQUOISE)
    p.blob([(0.36, 0.66), (0.66, 0.36), (0.94, 0.34), (0.8, 0.58), (0.94, 0.8), (0.62, 0.86), (0.4, 0.8)], TEAL)
    p.blob([(0, -0.92), (0.44, -0.74), (0.5, -0.24), (0.42, 0.2), (0.6, 0.44), (0.24, 0.42), (-0.24, 0.42), (-0.62, 0.4), (-0.42, 0.14), (-0.5, -0.28), (-0.42, -0.74)], CORAL)
    p.blob([(-0.24, 0.12), (0.24, 0.12), (0.28, 0.44), (0.18, 0.62), (-0.22, 0.6), (-0.28, 0.44)], SKIN)
    p.blob([(0, -0.66), (0.28, -0.52), (0.3, -0.16), (0.14, 0.1), (0, 0.16), (-0.14, 0.1), (-0.3, -0.16), (-0.28, -0.52)], SKIN)
    p.blob([(-0.32, -0.28), (-0.26, -0.68), (0.1, -0.76), (0.34, -0.54), (0.3, -0.36), (0, -0.54)], CORAL)
    for side in (-1, 1):
        p.oval(side * 0.13, -0.25, 0.05, 0.065, INK, None)
        p.path([(side * 0.07, -0.33), (side * 0.15, -0.36), (side * 0.24, -0.34)], INK, 0.03)
        p.blob([(side * 0.02, 0.44), (side * 0.06, 0.28), (side * 0.18, 0.26), (side * 0.25, 0.42), (side * 0.14, 0.5)], YELLOW, line=0.03)
    p.smile(0, -0.1, 0.11, 0.09)
    p.star(0.28, -0.62, 0.16, YELLOW, 5, 0.45, line=0.03)
    p.oval(-0.78, -0.3, 0.09, 0.09, "#bfe4e6"); p.oval(-0.7, -0.58, 0.06, 0.06, "#bfe4e6"); p.oval(0.78, -0.12, 0.07, 0.07, "#bfe4e6")


def owl(p):
    p.poly([(-0.46, -0.6), (-0.5, -0.98), (-0.12, -0.74)], BROWN); p.poly([(0.46, -0.6), (0.5, -0.98), (0.12, -0.74)], BROWN)
    p.blob([(0, -0.8), (0.44, -0.66), (0.56, -0.2), (0.6, 0.36), (0.36, 0.84), (0, 0.92), (-0.36, 0.84), (-0.6, 0.36), (-0.56, -0.2), (-0.44, -0.66)], BROWN)
    p.blob([(0, 0.18), (0.32, 0.3), (0.34, 0.62), (0, 0.84), (-0.34, 0.62), (-0.32, 0.3)], CREAM)
    for y in (0.48, 0.64):
        for x in (-0.16, 0, 0.16):
            p.path([(x - 0.06, y), (x, y + 0.05), (x + 0.06, y)], BROWN, 0.03)
    for side in (-1, 1):
        p.blob([(side * 0.56, -0.05), (side * 0.78, 0.3), (side * 0.6, 0.74), (side * 0.46, 0.4)], "#5c3620")
        p.oval(side * 0.24, -0.32, 0.26, 0.27, GOLD)
        p.oval(side * 0.24, -0.32, 0.18, 0.19, WHITE, line=0.03)
        p.oval(side * 0.22, -0.28, 0.1, 0.11, INK, None); p.oval(side * 0.22 + 0.04, -0.33, 0.035, 0.035, WHITE, None)
        p.poly([(side * 0.0, -0.46), (side * 0.5, -0.62), (side * 0.5, -0.46), (side * 0.04, -0.36)], "#5c3620") # Half-shut lids.
    p.poly([(-0.09, -0.2), (0.09, -0.2), (0, 0.02)], TANGERINE)
    p.poly([(-0.32, 0.04), (0, 0.16), (-0.32, 0.3)], CORAL); p.poly([(0.32, 0.04), (0, 0.16), (0.32, 0.3)], CORAL); p.oval(0, 0.17, 0.08, 0.08, CORAL)
    for x in (-0.2, 0.2):
        p.blob([(x - 0.12, 0.88), (x, 0.82), (x + 0.12, 0.88), (x, 0.98)], TANGERINE)


# --- The rest of the reels

def bell(p):
    p.blob([(0, -0.72), (0.3, -0.56), (0.4, -0.1), (0.5, 0.36), (0.72, 0.54), (0, 0.62), (-0.72, 0.54), (-0.5, 0.36), (-0.4, -0.1), (-0.3, -0.56)], GOLD)
    p.path([(-0.24, -0.4), (-0.3, 0), (-0.38, 0.3)], "#fbe39a", 0.08)
    p.path([(-0.5, 0.36), (0, 0.44), (0.5, 0.36)], INK, 0.035)
    p.oval(0, 0.68, 0.14, 0.13, CORAL); p.oval(0, -0.8, 0.1, 0.1, GOLD)


def bar(p):
    p.poly([(-0.9, -0.36), (0.9, -0.36), (0.9, 0.36), (-0.9, 0.36)], CORAL)
    p.poly([(-0.8, -0.26), (0.8, -0.26), (0.8, 0.26), (-0.8, 0.26)], INK, GOLD)
    s = [[(-.6, .18), (-.6, -.18), (-.36, -.18), (-.3, -.1), (-.38, 0), (-.28, .09), (-.35, .18), (-.6, .18)], [(-.16, .18), (0, -.18), (.16, .18)], [(-.09, .06), (.09, .06)], [(.32, .18), (.32, -.18), (.56, -.18), (.6, -.08), (.52, .02), (.32, .02)], [(.46, .02), (.6, .18)], [(-.56, 0), (-.38, 0)]]
    for line in s:
        p.path(line, CREAM, 0.075)


def plum(p):
    p.oval(0, 0.12, 0.62, 0.68, "#8a3a86")
    p.bend([(0.02, -0.52), (-0.14, -0.1), (-0.1, 0.4), (0.04, 0.78)], "#5e1f60", 0.05)
    p.oval(-0.34, -0.1, 0.1, 0.2, "#c57cc0", None, 0.4)
    p.path([(0, -0.54), (0.06, -0.86)], BROWN, 0.09)
    p.blob([(0.06, -0.66), (0.34, -0.96), (0.72, -0.82), (0.42, -0.58)], LEAF)


def orange(p):
    p.oval(0, 0.1, 0.68, 0.66, TANGERINE)
    p.oval(-0.32, -0.16, 0.17, 0.11, "#ffc37a", None, -0.7)
    for x, y in ((0.3, 0.3), (0.1, 0.5), (0.4, 0), (-0.2, 0.42), (0.16, 0.12)):
        p.oval(x, y, 0.025, 0.025, "#b35412", None)
    p.star(0, -0.48, 0.18, GREEN, 5, 0.5)
    p.blob([(0.02, -0.52), (0.26, -0.9), (0.66, -0.82), (0.4, -0.54)], LEAF)


def cherry(p):
    p.bend([(-0.34, 0.2), (-0.2, -0.4), (0.24, -0.8)], GREEN, 0.075); p.bend([(0.36, 0.3), (0.38, -0.3), (0.24, -0.8)], GREEN, 0.075)
    p.blob([(0.22, -0.78), (-0.2, -0.98), (-0.62, -0.74), (-0.2, -0.6)], LEAF)
    for x, y in ((-0.38, 0.4), (0.38, 0.52)):
        p.oval(x, y, 0.36, 0.35, "#cf2433"); p.oval(x - 0.13, y - 0.13, 0.08, 0.06, "#ff9a94", None, -0.6)


def horseshoe(p):
    outer = [(0.68 * math.cos(t), -0.1 + 0.7 * math.sin(t)) for t in (math.radians(140 + 260 * i / 30) for i in range(31))]
    inner = [(0.36 * math.cos(t), -0.1 + 0.4 * math.sin(t)) for t in (math.radians(140 + 260 * i / 30) for i in range(31))]
    p.poly(outer + [(0.62, 0.78), (0.3, 0.78)] + inner[::-1] + [(-0.3, 0.78), (-0.62, 0.78)], STEEL)
    for i in range(7):
        t = math.radians(155 + 230 * i / 6)
        p.oval(0.52 * math.cos(t), -0.1 + 0.55 * math.sin(t), 0.045, 0.045, INK, None)


def clover(p):
    p.bend([(0, 0.1), (0.06, 0.5), (0.26, 0.9)], GREEN, 0.1)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        c, s = math.cos(a), math.sin(a)
        p.blob([(c * u - s * v, s * u + c * v - 0.12) for u, v in ((0.02, 0), (0.36, -0.36), (0.68, -0.3), (0.6, 0), (0.68, 0.3), (0.36, 0.36))], GREEN if i % 2 else "#57a83f")
        p.path([(c * 0.1, s * 0.1 - 0.12), (c * 0.46, s * 0.46 - 0.12)], "#b9e08a", 0.03)


def carrot(p):
    for dx in (-0.3, 0, 0.3):
        p.blob([(0.32, -0.36), (0.42 + dx, -0.7), (0.56 + dx * 1.2, -0.96), (0.46 + dx * 0.4, -0.5)], LEAF)
    p.blob([(0.2, -0.52), (0.5, -0.3), (0.34, 0.06), (-0.2, 0.6), (-0.68, 0.9), (-0.42, 0.36), (-0.1, -0.24)], TANGERINE)
    for a, b in (((0.02, -0.26), (0.18, -0.14)), ((-0.1, 0.12), (0.08, 0.2)), ((-0.34, 0.42), (-0.22, 0.48))):
        p.path([a, b], "#a8480e", 0.04)


def ladybug(p):
    for side in (-1, 1):
        for y in (-0.1, 0.22, 0.52):
            p.path([(side * 0.5, y), (side * 0.82, y + 0.1)], INK, 0.06)
        p.bend([(side * 0.12, -0.62), (side * 0.26, -0.84), (side * 0.42, -0.88)], INK, 0.04)
    p.oval(0, -0.48, 0.34, 0.26, INK)
    p.oval(0, 0.18, 0.62, 0.62, CORAL)
    p.path([(0, -0.44), (0, 0.8)], INK, 0.05)
    for x, y in ((-0.3, -0.06), (0.3, -0.06), (-0.34, 0.36), (0.34, 0.36), (-0.14, 0.56), (0.14, 0.56)):
        p.oval(x, y, 0.1, 0.1, INK, None)
    p.oval(-0.13, -0.52, 0.06, 0.06, WHITE, None); p.oval(0.13, -0.52, 0.06, 0.06, WHITE, None)


def turnip(p):
    for x, h in ((-0.3, 0.8), (0.3, 0.84), (0, 1.0)):
        p.blob([(-0.04, -0.2), (x - 0.14, -h * 0.7), (x, -h), (x + 0.14, -h * 0.7), (0.04, -0.2)], GREEN if x else LEAF)
    p.blob([(0, -0.3), (0.5, -0.16), (0.58, 0.2), (0.22, 0.56), (0.04, 0.96), (-0.04, 0.96), (-0.22, 0.56), (-0.58, 0.2), (-0.5, -0.16)], CREAM)
    p.blob([(0, -0.3), (0.5, -0.16), (0.56, 0.08), (0.2, 0.02), (0, 0.1), (-0.2, 0.02), (-0.56, 0.08), (-0.5, -0.16)], "#b04a8c")


def boot(p):
    p.blob([(-0.46, -0.84), (0, -0.74), (0.34, -0.86), (0.28, -0.2), (0.3, 0.2), (0.74, 0.44), (0.8, 0.66), (0.3, 0.72), (-0.06, 0.6), (-0.44, 0.68), (-0.4, 0.1), (-0.38, -0.3)], CORAL)
    p.poly([(-0.46, 0.62), (-0.14, 0.62), (-0.18, 0.88), (-0.44, 0.88)], BROWN)
    p.star(-0.06, -0.36, 0.2, GOLD, 5, 0.42, line=0.03)
    p.bend([(-0.36, 0.1), (-0.1, 0.02), (0.06, 0.2), (0.3, 0.22)], CREAM, 0.05); p.bend([(0.36, 0.4), (0.5, 0.5), (0.7, 0.52)], CREAM, 0.05)


def sun(p):
    p.star(0, 0, 0.94, TANGERINE, 12, 0.66)
    p.oval(0, 0, 0.56, 0.56, YELLOW)
    p.path([(-0.3, -0.06), (-0.2, -0.13), (-0.1, -0.06)], INK, 0.05); p.path([(0.1, -0.06), (0.2, -0.13), (0.3, -0.06)], INK, 0.05)
    p.smile(0, 0.08, 0.24, 0.2, 0.05); p.oval(-0.36, 0.12, 0.07, 0.05, CORAL, None); p.oval(0.36, 0.12, 0.07, 0.05, CORAL, None)


def canteen(p):
    p.bend([(-0.6, -0.1), (-0.5, -0.8), (0, -0.96), (0.5, -0.8), (0.6, -0.1)], BROWN, 0.09)
    p.poly([(-0.14, -0.72), (0.14, -0.72), (0.14, -0.4), (-0.14, -0.4)], STEEL)
    p.oval(0, 0.18, 0.66, 0.66, TURQUOISE); p.oval(0, 0.18, 0.48, 0.48, "#8fd8cc", line=0.03)
    p.star(0, 0.18, 0.3, CREAM, 8, 0.3, far=0.6, line=0.03)


def pear(p):
    p.blob([(0, -0.44), (0.42, -0.24), (0.5, 0.3), (0.26, 0.84), (-0.26, 0.84), (-0.5, 0.3), (-0.42, -0.24)], "#d0367a")
    for x in (-0.28, 0, 0.28):
        p.star(x, -0.6 + abs(x) * 0.4, 0.26, YELLOW, 6, 0.45, line=0.03)
    for x, y in ((-0.2, 0), (0.2, 0.02), (0, 0.26), (-0.24, 0.46), (0.24, 0.48), (0, 0.66)):
        p.star(x, y, 0.09, CREAM, 4, 0.3, None)


def chili(p):
    p.blob([(0.34, -0.62), (0.62, -0.34), (0.5, 0.2), (0.06, 0.66), (-0.72, 0.84), (-0.24, 0.42), (0.02, 0), (0.08, -0.5)], "#d62a26")
    p.bend([(0.36, -0.34), (0.34, 0.06), (0.02, 0.44)], "#ff9a7a", 0.06)
    p.blob([(0.02, -0.5), (0.3, -0.74), (0.66, -0.42), (0.36, -0.5)], GREEN); p.bend([(0.32, -0.64), (0.34, -0.82), (0.52, -0.94)], GREEN, 0.1)


def rocket(p):
    p.poly([(-0.3, 0.34), (-0.66, 0.84), (-0.2, 0.66)], CORAL); p.poly([(0.3, 0.34), (0.66, 0.84), (0.2, 0.66)], CORAL)
    p.blob([(-0.15, 0.64), (0.15, 0.64), (0.12, 0.84), (0, 1.0), (-0.12, 0.84)], YELLOW)
    p.blob([(0, -1.0), (0.26, -0.5), (0.32, 0.1), (0.2, 0.66), (-0.2, 0.66), (-0.32, 0.1), (-0.26, -0.5)], CREAM)
    p.blob([(0, -1.0), (0.22, -0.56), (0, -0.5), (-0.22, -0.56)], CORAL)
    p.oval(0, -0.14, 0.15, 0.15, TURQUOISE); p.poly([(-0.05, 0.3), (0.05, 0.3), (0.05, 0.84), (-0.05, 0.84)], CORAL)


def martini(p):
    p.poly([(-0.68, -0.6), (0.68, -0.6), (0, 0.16)], "#d9eeea")
    p.poly([(-0.52, -0.42), (0.52, -0.42), (0, 0.16)], "#b8d86a", None)
    p.poly([(-0.68, -0.6), (0.68, -0.6), (0, 0.16)], None)
    p.path([(0, 0.16), (0, 0.76)], INK, 0.07); p.oval(0, 0.8, 0.36, 0.08, "#d9eeea")
    p.path([(-0.06, -0.12), (0.5, -0.92)], BROWN, 0.045); p.oval(0.14, -0.4, 0.15, 0.12, GREEN, turn=-0.9); p.oval(0.18, -0.46, 0.045, 0.045, CORAL, None)


def olive(p):
    p.path([(-0.86, 0.6), (0.86, -0.6)], BROWN, 0.07)
    p.oval(0, 0, 0.6, 0.46, "#7c9a34", turn=-0.6); p.oval(0.3, -0.24, 0.17, 0.17, CORAL); p.oval(-0.24, -0.08, 0.15, 0.07, "#b9d16a", None, -0.6)


def lime(p):
    p.oval(0, 0, 0.74, 0.74, GREEN); p.oval(0, 0, 0.62, 0.62, CREAM, line=0.03)
    for i in range(8):
        a, b = math.tau * i / 8 + 0.07, math.tau * (i + 1) / 8 - 0.07
        p.poly([(0.08 * math.cos((a + b) / 2), 0.08 * math.sin((a + b) / 2))] + [(0.55 * math.cos(a + (b - a) * j / 6), 0.55 * math.sin(a + (b - a) * j / 6)) for j in range(7)], "#a5d24a", None)


def burst(p):
    p.star(0, 0, 0.96, TURQUOISE, 8, 0.2, far=0.6); p.star(0, 0, 0.5, GOLD, 8, 0.4, turn=math.pi / 8, line=0.03); p.oval(0, 0, 0.13, 0.13, CORAL, line=0.03)


def saucer(p):
    p.poly([(-0.36, 0.34), (0.36, 0.34), (0.66, 0.96), (-0.66, 0.96)], "#fbe9a0", None)
    p.blob([(-0.36, -0.1), (-0.3, -0.5), (0, -0.66), (0.3, -0.5), (0.36, -0.1)], "#a9e0dc")
    p.oval(0, 0.06, 0.88, 0.3, STEEL); p.oval(0, -0.02, 0.56, 0.13, CORAL, line=0.03)
    for x in (-0.62, -0.32, 0, 0.32, 0.62):
        p.oval(x, 0.2 - abs(x) * 0.12, 0.06, 0.06, YELLOW, line=0.02)
    p.path([(0, -0.66), (0, -0.84)], INK, 0.04); p.oval(0, -0.86, 0.07, 0.07, CORAL)


def planet(p, ball=TANGERINE, band=GOLD, ring=TURQUOISE):
    t = -0.35
    c, s = math.cos(t), math.sin(t)
    hoop = lambda w, h, a, b: [(c * w * math.cos(q) - s * h * math.sin(q), s * w * math.cos(q) + c * h * math.sin(q)) for q in (a + (b - a) * i / 30 for i in range(31))]
    p.poly(hoop(0.96, 0.32, math.pi, math.tau) + hoop(0.7, 0.18, math.tau, math.pi), ring)
    p.oval(0, 0, 0.54, 0.54, ball)
    p.path(hoop(0.52, 0.16, math.pi * 1.02, math.pi * 1.98), band, 0.1)
    p.oval(-0.2, -0.28, 0.11, 0.07, CREAM, None, -0.6)
    p.poly(hoop(0.96, 0.32, 0, math.pi) + hoop(0.7, 0.18, math.pi, 0), ring)


def crescent(p, color=YELLOW):
    out = [(0.12 + 0.82 * math.cos(t), 0.82 * math.sin(t)) for t in (math.radians(62 + 236 * i / 30) for i in range(31))]
    inn = [(0.5 + 0.66 * math.cos(t), 0.62 * math.sin(t)) for t in (math.radians(268 - 176 * i / 30) for i in range(31))]
    p.poly(out + inn, color)
    p.path([(-0.42, -0.14), (-0.32, -0.2), (-0.22, -0.14)], INK, 0.05); p.smile(-0.22, 0.12, 0.14, 0.12)


def raygun(p):
    p.poly([(-0.42, 0.08), (-0.08, 0.08), (-0.2, 0.78), (-0.58, 0.72)], CORAL)
    p.blob([(-0.8, -0.18), (-0.5, -0.42), (0.1, -0.38), (0.42, -0.2), (0.1, 0.08), (-0.5, 0.12)], TURQUOISE)
    p.poly([(0.36, -0.26), (0.66, -0.26), (0.66, -0.12), (0.36, -0.12)], STEEL)
    for x, r in ((0.16, 0.34), (0.32, 0.27)):
        p.oval(x, -0.18, 0.05, r, GOLD)
    p.star(0.8, -0.19, 0.2, YELLOW, 6, 0.4, line=0.03); p.oval(-0.42, -0.16, 0.1, 0.1, CREAM, line=0.03)
    p.path([(-0.06, 0.12), (-0.02, 0.3), (-0.12, 0.36)], INK, 0.05)


def star(p):
    p.star(0, 0.05, 0.92, YELLOW, 5, 0.42); p.star(0, 0.05, 0.5, TANGERINE, 5, 0.42, None)


def shell(p):
    fan = [(0.78 * math.cos(t) * (1 + 0.05 * math.cos(14 * t)), 0.52 + 1.2 * math.sin(t) * (1 + 0.04 * math.cos(14 * t))) for t in (math.radians(205 + 130 * i / 40) for i in range(41))]
    p.poly([(-0.22, 0.66)] + fan + [(0.22, 0.66)], PINK)
    for i in range(5):
        t = math.radians(222 + 96 * i / 4)
        p.path([(0, 0.56), (0.74 * math.cos(t), 0.5 + 1.08 * math.sin(t))], CORAL, 0.04)
    p.blob([(-0.36, 0.6), (0, 0.5), (0.36, 0.6), (0.24, 0.84), (-0.24, 0.84)], CREAM); p.oval(0, 0.36, 0.16, 0.16, WHITE)


def anchor(p):
    p.path([(0, -0.5), (0, 0.72)], INK, 0.22); p.path([(-0.4, -0.3), (0.4, -0.3)], INK, 0.2)
    p.bend([(-0.68, 0.22), (-0.46, 0.66), (0, 0.82), (0.46, 0.66), (0.68, 0.22)], INK, 0.22)
    p.path([(0, -0.5), (0, 0.72)], NIGHT_BLUE, 0.13); p.path([(-0.4, -0.3), (0.4, -0.3)], NIGHT_BLUE, 0.11)
    p.bend([(-0.68, 0.22), (-0.46, 0.66), (0, 0.82), (0.46, 0.66), (0.68, 0.22)], NIGHT_BLUE, 0.13)
    p.poly([(-0.88, 0.32), (-0.7, -0.02), (-0.48, 0.32)], NIGHT_BLUE); p.poly([(0.88, 0.32), (0.7, -0.02), (0.48, 0.32)], NIGHT_BLUE)
    p.oval(0, -0.68, 0.2, 0.2, GOLD); p.oval(0, -0.68, 0.09, 0.09, CREAM, line=0.03)


NIGHT_BLUE = "#2f55a0"


def lighthouse(p):
    p.poly([(0.16, -0.62), (0.94, -0.86), (0.94, -0.3)], "#fbe28a", None); p.poly([(-0.16, -0.62), (-0.94, -0.86), (-0.94, -0.3)], "#fbe28a", None)
    p.poly([(-0.26, -0.38), (0.26, -0.38), (0.4, 0.8), (-0.4, 0.8)], WHITE)
    p.poly([(-0.29, -0.12), (0.29, -0.12), (0.325, 0.18), (-0.325, 0.18)], CORAL); p.poly([(-0.36, 0.48), (0.36, 0.48), (0.4, 0.8), (-0.4, 0.8)], CORAL)
    p.poly([(-0.18, -0.74), (0.18, -0.74), (0.18, -0.42), (-0.18, -0.42)], YELLOW); p.poly([(-0.34, -0.44), (0.34, -0.44), (0.34, -0.36), (-0.34, -0.36)], INK)
    p.poly([(-0.26, -0.74), (0.26, -0.74), (0, -0.98)], CORAL); p.blob([(-0.8, 0.86), (0, 0.76), (0.8, 0.86), (0.6, 0.96), (-0.6, 0.96)], BROWN)


def fish(p):
    p.blob([(0.44, 0), (0.72, -0.4), (0.94, -0.44), (0.84, 0), (0.94, 0.44), (0.72, 0.4)], CORAL)
    p.blob([(-0.2, -0.4), (0.1, -0.78), (0.34, -0.3)], CORAL)
    p.blob([(-0.88, 0.02), (-0.5, -0.42), (0.1, -0.44), (0.56, 0), (0.1, 0.46), (-0.5, 0.44)], TANGERINE)
    for x in (-0.1, 0.18):
        p.path([(x, -0.42 + abs(x) * 0.4), (x + 0.06, 0), (x, 0.42 - abs(x) * 0.4)], CREAM, 0.1)
    p.eye(-0.5, -0.1, 0.12, -0.03); p.path([(-0.86, 0.06), (-0.7, 0.12)], INK, 0.045)


def starfish(p):
    pts = []
    for i in range(10):
        a = math.pi * i / 5 - math.pi / 2
        r = 0.94 if i % 2 == 0 else 0.4
        pts += [(r * math.cos(a - 0.1), r * math.sin(a - 0.1) + 0.05), (r * math.cos(a + 0.1), r * math.sin(a + 0.1) + 0.05)] if i % 2 == 0 else [(r * math.cos(a), r * math.sin(a) + 0.05)]
    p.blob(pts, TANGERINE)
    for i in range(5):
        a = math.tau * i / 5 - math.pi / 2
        for r in (0.35, 0.55, 0.72):
            p.oval(r * math.cos(a), r * math.sin(a) + 0.05, 0.045, 0.045, CREAM, None)
    p.oval(-0.1, 0, 0.04, 0.05, INK, None); p.oval(0.1, 0, 0.04, 0.05, INK, None); p.smile(0, 0.06, 0.1, 0.08, 0.03)


def key(p):
    p.path([(-0.2, 0.2), (0.72, -0.72)], INK, 0.26); p.path([(0.4, -0.4), (0.62, -0.18)], INK, 0.22); p.path([(0.62, -0.62), (0.8, -0.44)], INK, 0.22)
    p.path([(-0.2, 0.2), (0.72, -0.72)], GOLD, 0.16); p.path([(0.4, -0.4), (0.62, -0.18)], GOLD, 0.12); p.path([(0.62, -0.62), (0.8, -0.44)], GOLD, 0.12)
    p.oval(-0.42, 0.42, 0.42, 0.42, GOLD); p.oval(-0.42, 0.42, 0.18, 0.18, CREAM)


def candle(p):
    p.oval(0, 0.74, 0.62, 0.16, GOLD); p.path([(0.6, 0.72), (0.86, 0.6), (0.72, 0.46), (0.5, 0.62)], INK, 0.07)
    p.poly([(-0.2, -0.2), (0.2, -0.2), (0.2, 0.72), (-0.2, 0.72)], CREAM); p.blob([(-0.22, -0.22), (0, -0.28), (0.22, -0.22), (0.18, 0.1), (0.1, -0.04), (-0.04, 0.16), (-0.18, 0)], WHITE, line=0.03)
    p.path([(0, -0.26), (0, -0.38)], INK, 0.04)
    p.blob([(0, -1.0), (0.2, -0.6), (0.12, -0.36), (-0.12, -0.36), (-0.2, -0.6)], TANGERINE); p.blob([(0, -0.76), (0.09, -0.52), (0, -0.4), (-0.09, -0.52)], YELLOW, None)


def coffee(p):
    p.bend([(-0.2, -0.3), (-0.3, -0.54), (-0.1, -0.7), (-0.2, -0.94)], GRAY, 0.06); p.bend([(0.16, -0.3), (0.06, -0.54), (0.26, -0.7), (0.16, -0.94)], GRAY, 0.06)
    p.oval(0.6, 0.22, 0.26, 0.24, TURQUOISE); p.oval(0.6, 0.22, 0.13, 0.12, CREAM)
    p.oval(0, 0.78, 0.82, 0.13, TURQUOISE)
    p.blob([(-0.6, -0.16), (0.6, -0.16), (0.5, 0.5), (0.24, 0.76), (-0.24, 0.76), (-0.5, 0.5)], TURQUOISE); p.oval(0, -0.14, 0.6, 0.13, "#5a3018")


def glasses(p):
    for side in (-1, 1):
        p.bend([(side * 0.78, -0.1), (side * 0.92, -0.3), (side * 0.84, -0.5)], INK, 0.07)
        p.blob([(side * 0.1, -0.12), (side * 0.36, -0.26), (side * 0.86, -0.38), (side * 0.8, 0.16), (side * 0.46, 0.36), (side * 0.14, 0.18)], CORAL)
        p.oval(side * 0.46, 0.0, 0.26, 0.21, "#cfeeea", line=0.035); p.path([(side * 0.46 - 0.1, 0.02), (side * 0.46 + 0.04, -0.12)], WHITE, 0.05)
    p.path([(-0.12, -0.04), (0, -0.1), (0.12, -0.04)], INK, 0.08)


def moth(p):
    for side in (-1, 1):
        p.blob([(side * 0.08, 0.04), (side * 0.5, 0.12), (side * 0.62, 0.5), (side * 0.3, 0.74), (side * 0.1, 0.4)], GOLD)
        p.blob([(side * 0.06, -0.2), (side * 0.5, -0.66), (side * 0.94, -0.56), (side * 0.84, -0.04), (side * 0.4, 0.2), (side * 0.08, 0.16)], TAN)
        p.oval(side * 0.6, -0.3, 0.15, 0.15, TEAL, line=0.035); p.oval(side * 0.6, -0.3, 0.06, 0.06, CREAM, None); p.oval(side * 0.36, 0.42, 0.08, 0.08, CORAL, line=0.025)
        p.bend([(side * 0.04, -0.4), (side * 0.14, -0.66), (side * 0.32, -0.78)], INK, 0.04)
    p.blob([(0, -0.46), (0.12, -0.2), (0.1, 0.4), (0, 0.64), (-0.1, 0.4), (-0.12, -0.2)], BROWN)


# --- The giant's

def comet(p, head=GOLD, tails=(CORAL, TANGERINE, TURQUOISE)):
    for (a, b), color in zip((((0.94, -0.94), 0.2), ((0.98, -0.42), 0.15), ((0.36, -0.98), 0.15)), tails):
        x, y = a
        p.poly([(-0.36 - 0.24, 0.36 - 0.24), (x, y), (-0.36 + 0.24, 0.36 + 0.24)], color)
    p.star(-0.36, 0.36, 0.6, head, 8, 0.5, far=0.7); p.oval(-0.36, 0.36, 0.26, 0.26, WHITE)


def star8(p):
    p.star(0, 0, 0.96, CORAL, 8, 0.34, far=0.62); p.star(0, 0, 0.52, YELLOW, 8, 0.4, None, far=0.7)


def ringed(p):
    planet(p, "#8a3a86", PINK, GOLD)


def sunface(p):
    sun(p)


def newmoon(p):
    p.oval(0, 0, 0.72, 0.72, NIGHT)
    out = [(0.72 * math.cos(t), 0.72 * math.sin(t)) for t in (math.radians(90 + 180 * i / 30) for i in range(31))]
    p.poly(out + [(0.36 * math.cos(t) , 0.72 * math.sin(t)) for t in (math.radians(270 - 180 * i / 30) for i in range(31))], "#cfd6e8", None)
    p.oval(0, 0, 0.72, 0.72, None)
    for x, y, r in ((-0.42, -0.2, 0.09), (-0.36, 0.24, 0.12), (-0.5, 0.04, 0.05)):
        p.oval(x, y, r, r, "#a4aec8", None)


def meteor(p):
    p.poly([(-0.5, 0.1), (0.9, -0.7), (0.1, 0.62)], TURQUOISE)
    p.blob([(-0.3, -0.12), (0.1, 0), (0.2, 0.44), (-0.12, 0.76), (-0.56, 0.7), (-0.72, 0.3), (-0.58, -0.02)], GRAY)
    for x, y, r in ((-0.4, 0.2, 0.1), (-0.12, 0.4, 0.13), (-0.42, 0.52, 0.07)):
        p.oval(x, y, r, r * 0.9, "#5e5c66", line=0.025)


def picture(name, size, back=None, fill=0.86, fine=3):
    """One symbol on a square image."""
    image = Image.new("RGBA", (size * fine, size * fine), back or (0, 0, 0, 0))
    globals()[name](Pen(image, size * fine / 2, size * fine / 2, size * fine / 2 * fill))
    return image.resize((size, size), Image.LANCZOS)
