#!/usr/bin/env python3
"""Draws the retired signs of the casino's sign yard: sheet metal outlines, glass tubes and bulbs.

  tools/casino/neon_art.py [PICTURE.png]   Writes data/casino_neon.json, and a picture of every sign lit

tools/floors/casino_neon.py makes the still sheet metal from the same drawings. All in meters, with x to
the right, y up from the ground and the face toward +Z. A corner written (x, y, "s") stays sharp. All
others are rounded into a smooth curve, as glass has to be.
"""
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GAS = { # What burns in the glass.
    "red": "#ff4326", "coral": "#ff6a4a", "gold": "#ffa928", "white": "#ffe6c4", "blue": "#3d86ff",
    "aqua": "#2fe6dc", "green": "#42f26c", "pink": "#ff55a8", "violet": "#9a66ff",
}
PAINT = { # Only for the picture. The real paint is in art/materials/casino_neon_*.tres.
    "red": "#9c2f26", "coral": "#c65b41", "teal": "#1d6468", "aqua": "#56a9a2", "cream": "#d9cba6", "yellow": "#d8a73a",
    "blue": "#27477c", "pink": "#c9748a", "night": "#1c2030", "green": "#4c7a45", "gold": "#b98a35", "steel": "#6d6257", "white": "#cfcabd",
}
ALL = 0xFFFFF # Bits a float in a shader can hold with room to spare.


def smooth(points, closed=False, step=0.05):
    """A Catmull-Rom curve through the points, broken at sharp corners."""
    pts = [(p[0], p[1]) for p in points]
    sharp = [len(p) > 2 for p in points]
    n = len(pts)
    out = []
    for i in range(n if closed else n - 1):
        a, b_ = pts[i], pts[(i + 1) % n]
        before = pts[(i - 1) % n] if (closed or i > 0) and not sharp[i] else None
        after = pts[(i + 2) % n] if (closed or i + 2 < n) and not sharp[(i + 1) % n] else None
        if sharp[i] and sharp[(i + 1) % n]:
            out.append(a)
            continue
        before = before or (2 * a[0] - b_[0], 2 * a[1] - b_[1])
        after = after or (2 * b_[0] - a[0], 2 * b_[1] - a[1])
        steps = max(1, round(math.dist(a, b_) / step))
        # Centripetal, so that uneven points don't make loops.
        t0 = 0.0
        t1 = t0 + math.dist(before, a) ** 0.5
        t2 = t1 + math.dist(a, b_) ** 0.5
        t3 = t2 + math.dist(b_, after) ** 0.5
        for k in range(steps):
            t = t1 + (t2 - t1) * k / steps
            def mix(p, q, tp, tq):
                w = 0.0 if tq == tp else (t - tp) / (tq - tp)
                return (p[0] + (q[0] - p[0]) * w, p[1] + (q[1] - p[1]) * w)
            a1, a2, a3 = mix(before, a, t0, t1), mix(a, b_, t1, t2), mix(b_, after, t2, t3)
            b1, b2 = mix(a1, a2, t0, t2), mix(a2, a3, t1, t3)
            out.append(mix(b1, b2, t1, t2))
    if not closed:
        out.append(pts[-1])
    return thin(out, closed)


def thin(points, closed=False, flat=0.003):
    """Drops points that lie on a straight line between the ones around them."""
    kept = []
    n = len(points)
    for i, p in enumerate(points):
        if i == 0 or (not closed and i == n - 1):
            kept.append(p)
            continue
        a, c = kept[-1] if kept else points[i - 1], points[(i + 1) % n]
        long = math.dist(a, c)
        off = abs((c[0] - a[0]) * (a[1] - p[1]) - (a[0] - p[0]) * (c[1] - a[1])) / long if long > 1e-6 else math.dist(a, p)
        if off > flat or math.dist(a, p) > 0.35:
            kept.append(p)
    return kept


def ring(x, y, rx, ry=None, a0=0, a1=360, n=None):
    ry = ry or rx
    n = n or max(8, round(abs(a1 - a0) / 360 * (14 + 12 * max(rx, ry))))
    full = abs(a1 - a0) >= 360
    return [(x + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), y + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n if full else n + 1)]


def star(x, y, r, points=8, waist=0.2, long=0.6, turn=90):
    out = []
    for i in range(points * 2):
        far = (r if i % 4 == 0 else r * long) if i % 2 == 0 else r * waist
        a = math.radians(turn + 180 * i / points)
        out.append((x + far * math.cos(a), y + far * math.sin(a), "s"))
    return out


def rect(x0, y0, x1, y1):
    return [(x0, y0, "s"), (x1, y0, "s"), (x1, y1, "s"), (x0, y1, "s")]


def rounded(x0, y0, x1, y1, r):
    out = []
    for cx, cy, a in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        out += [(*p, "s") for p in ring(cx, cy, r, a0=a, a1=a + 90, n=5)]
    return out


def inset(points, by):
    """Moves a closed outline inward."""
    flags = [p[2:] for p in points]
    points = [p[:2] for p in points]
    area = sum(a[0] * c[1] - c[0] * a[1] for a, c in zip(points, points[1:] + points[:1]))
    side = 1 if area > 0 else -1
    out = []
    n = len(points)
    for i in range(n):
        a, p, c = points[i - 1], points[i], points[(i + 1) % n]
        def normal(u, v):
            d = math.dist(u, v) or 1
            return (-(v[1] - u[1]) / d * side, (v[0] - u[0]) / d * side)
        n1, n2 = normal(a, p), normal(p, c)
        m = (n1[0] + n2[0], n1[1] + n2[1])
        d = math.hypot(*m) or 1
        k = by / max(0.45, (1 + n1[0] * n2[0] + n1[1] * n2[1]) / 2) ** 0.5
        out.append((p[0] + m[0] / d * k, p[1] + m[1] / d * k, *flags[i]))
    return out


def thick(points, wide, closed=False):
    """Flat strips along a line: the painted body of a letter. A closed line gives two."""
    if closed:
        half = len(points) // 2
        return thick(points[:half + 1], wide) + thick(points[half:] + points[:1], wide)
    left, right = [], []
    n = len(points)
    for i, p in enumerate(points):
        a, c = points[max(i - 1, 0)], points[min(i + 1, n - 1)]
        d1 = (p[0] - a[0], p[1] - a[1]) if i else (c[0] - p[0], c[1] - p[1])
        d2 = (c[0] - p[0], c[1] - p[1]) if i < n - 1 else d1
        l1, l2 = math.hypot(*d1) or 1, math.hypot(*d2) or 1
        d1, d2 = (d1[0] / l1, d1[1] / l1), (d2[0] / l2, d2[1] / l2)
        m = (d1[0] + d2[0], d1[1] + d2[1])
        l = math.hypot(*m)
        m = (m[0] / l, m[1] / l) if l > 0.2 else d1
        k = wide / 2 / max(0.5, m[0] * d1[0] + m[1] * d1[1])
        out = 0 if 0 < i < n - 1 else wide / 2 * (1 if i else -1)
        left.append((p[0] - m[1] * k + m[0] * out, p[1] + m[0] * k + m[1] * out))
        right.append((p[0] + m[1] * k + m[0] * out, p[1] - m[0] * k + m[1] * out))
    return [left + right[::-1]]


# One-stroke letters, one unit tall: (width, [stroke, ...]). They are what a tube bender bends.
def _letters():
    S = lambda *p: [(*q, "s") for q in p]
    O = lambda x, y, rx, ry, a0, a1: ring(x, y, rx, ry, a0, a1, n=max(4, round(abs(a1 - a0) / 18)))
    f = {
        "A": (0.72, [S((0, 0), (0.36, 1), (0.72, 0)), S((0.13, 0.35), (0.59, 0.35))]),
        "B": (0.62, [S((0, 0), (0, 1)) + O(0.32, 0.77, 0.27, 0.23, 90, -90)[0:] + S((0.02, 0.54)), S((0.02, 0.54)) + O(0.33, 0.27, 0.29, 0.27, 90, -90) + S((0, 0))]),
        "C": (0.72, [O(0.4, 0.5, 0.4, 0.5, 48, 312)]),
        "D": (0.68, [S((0, 0), (0, 1)) + O(0.2, 0.5, 0.48, 0.5, 90, -90) + S((0, 0))]),
        "E": (0.56, [S((0.56, 1), (0, 1), (0, 0), (0.56, 0)), S((0.0, 0.52), (0.46, 0.52))]),
        "F": (0.54, [S((0.54, 1), (0, 1), (0, 0)), S((0.0, 0.52), (0.44, 0.52))]),
        "G": (0.76, [O(0.4, 0.5, 0.4, 0.5, 48, 325) + S((0.76, 0.44), (0.46, 0.44))]),
        "H": (0.66, [S((0, 0), (0, 1)), S((0.66, 0), (0.66, 1)), S((0, 0.52), (0.66, 0.52))]),
        "I": (0.0, [S((0, 0), (0, 1))]),
        "J": (0.46, [S((0.46, 1)) + O(0.23, 0.23, 0.23, 0.23, 0, -165)]),
        "K": (0.62, [S((0, 0), (0, 1)), S((0.6, 1), (0.02, 0.42)), S((0.2, 0.6), (0.62, 0))]),
        "L": (0.52, [S((0, 1), (0, 0), (0.52, 0))]),
        "M": (0.86, [S((0, 0), (0.06, 1), (0.43, 0.25), (0.8, 1), (0.86, 0))]),
        "N": (0.68, [S((0, 0), (0, 1), (0.68, 0), (0.68, 1))]),
        "O": (0.8, [O(0.4, 0.5, 0.4, 0.5, 95, 445)]),
        "P": (0.6, [S((0, 0), (0, 1)) + O(0.31, 0.74, 0.29, 0.26, 90, -90) + S((0.02, 0.48))]),
        "Q": (0.8, [O(0.4, 0.5, 0.4, 0.5, 95, 445), S((0.48, 0.24), (0.8, -0.06))]),
        "R": (0.62, [S((0, 0), (0, 1)) + O(0.31, 0.74, 0.29, 0.26, 90, -90) + S((0.02, 0.48)), S((0.28, 0.48), (0.62, 0))]),
        "S": (0.62, [O(0.31, 0.75, 0.29, 0.25, 35, 270)[:-1] + [(0.31, 0.5)] + O(0.31, 0.25, 0.31, 0.25, 90, -145)[1:]]),
        "T": (0.64, [S((0, 1), (0.64, 1)), S((0.32, 1), (0.32, 0))]),
        "U": (0.66, [S((0, 1)) + O(0.33, 0.33, 0.33, 0.33, 180, 360) + S((0.66, 1))]),
        "V": (0.68, [S((0, 1), (0.34, 0), (0.68, 1))]),
        "W": (0.98, [S((0, 1), (0.25, 0), (0.49, 0.75), (0.73, 0), (0.98, 1))]),
        "X": (0.66, [S((0, 0), (0.66, 1)), S((0, 1), (0.66, 0))]),
        "Y": (0.66, [S((0, 1), (0.33, 0.48), (0.66, 1)), S((0.33, 0.48), (0.33, 0))]),
        "Z": (0.62, [S((0, 1), (0.62, 1), (0, 0), (0.62, 0))]),
        "0": (0.62, [O(0.31, 0.5, 0.31, 0.5, 95, 445)]),
        "1": (0.24, [S((0, 0.8), (0.24, 1), (0.24, 0))]),
        "2": (0.6, [O(0.3, 0.72, 0.29, 0.28, 165, -35) + S((0, 0), (0.6, 0))]),
        "3": (0.6, [O(0.29, 0.76, 0.27, 0.24, 150, -90) + O(0.29, 0.26, 0.31, 0.26, 90, -150)]),
        "4": (0.64, [S((0.46, 0), (0.46, 1), (0, 0.3), (0.64, 0.3))]),
        "5": (0.6, [S((0.54, 1), (0.08, 1), (0.04, 0.56)) + O(0.29, 0.32, 0.31, 0.32, 120, -145)]),
        "6": (0.62, [[(0.5, 1), (0.2, 0.75)] + O(0.31, 0.31, 0.31, 0.31, 165, 505)]),
        "7": (0.58, [S((0, 1), (0.58, 1), (0.18, 0))]),
        "8": (0.6, [O(0.3, 0.76, 0.25, 0.24, -85, 265), O(0.3, 0.26, 0.3, 0.26, 95, 445)]),
        "9": (0.62, [O(0.31, 0.69, 0.31, 0.31, -15, 325) + [(0.42, 0.25), (0.12, 0)]]),
        "!": (0.02, [S((0.01, 0.3), (0.01, 1)), S((0.01, 0), (0.01, 0.08))]),
        "?": (0.56, [O(0.28, 0.74, 0.27, 0.26, 165, -60) + S((0.28, 0.3)), S((0.28, 0), (0.28, 0.08))]),
        "&": (0.72, [S((0.72, 0), (0.16, 0.66)) + O(0.32, 0.82, 0.18, 0.18, 200, -20) + [(0.12, 0.42)] + O(0.28, 0.24, 0.28, 0.24, 150, 330) + S((0.7, 0.44))]),
        "'": (0.06, [S((0.06, 1), (0, 0.78))]),
        "-": (0.4, [S((0, 0.5), (0.4, 0.5))]),
        ".": (0.02, [S((0.01, 0), (0.01, 0.08))]),
    }
    return f


LETTERS = _letters()


def written(text, x, y, tall, gap=0.24, squeeze=1.0, slant=0.0):
    """Strokes for a line of words centered on x, with its foot at y. One list for each letter."""
    wide = sum((LETTERS[c][0] if c != " " else 0.45) for c in text) + gap * (len(text) - 1)
    at = -wide / 2
    out = []
    for c in text:
        w, strokes = LETTERS[c] if c != " " else (0.45, [])
        if c != " ":
            out.append([[(x + (at + p[0] + slant * p[1]) * tall * squeeze, y + p[1] * tall, *p[2:]) for p in stroke] for stroke in strokes])
        at += w + gap
    return out


class Sign:
    """One sign: `sheets` are flat metal, `tubes` are glass and `bulbs` are rows of lamps."""

    def __init__(self, id, title, lean=(0, 0), steps=1, rate=0.0):
        self.id, self.title, self.lean, self.steps, self.rate = id, title, lean, steps, rate
        self.sheets, self.tubes, self.bulbs, self.bars = [], [], [], []

    def sheet(self, points, paint, z=0.0, depth=0.02, closed=True):
        self.sheets.append((smooth(points, closed), paint, z, depth))
        return self

    def body(self, points, paint, depth=0.16, edge="steel"):
        """A cabinet: a steel case with a painted face. Its front is at z = 0."""
        outline = smooth(points, True)
        self.sheets.append((outline, edge, -depth / 2 - 0.012, depth))
        self.sheets.append((inset(outline, 0.018), paint, -0.006, 0.012))
        return outline

    def flat(self, outline, paint, z=0.004, depth=0.008):
        self.sheets.append((outline, paint, z, depth))
        return self

    def tube(self, points, gas, on=None, z=0.05, closed=False, nervous=0.0, by=None):
        """`on` lists the steps it is lit in, or None for always, or () for never."""
        line = points if by == "raw" else smooth(points, closed, 0.045)
        if closed:
            line = line + line[:1]
        mask = ALL if on is None else sum(1 << s for s in on)
        self.tubes.append({"gas": gas, "mask": mask, "nervous": nervous, "z": z, "points": line})
        return self

    def words(self, text, x, y, tall, gas, on=None, z=0.05, dead=(), **k):
        """Letters named in `dead` by their number stay dark."""
        for i, strokes in enumerate(written(text, x, y, tall, **k)):
            for stroke in strokes:
                self.tube(stroke, gas, () if i in dead else on[i] if isinstance(on, dict) else on, z)
        return self

    def row(self, points, gap=0.1, color="gold", speed=0.0, closed=False, z=0.02):
        """Bulbs every `gap` meters."""
        line = smooth(points, closed)
        if closed:
            line = line + line[:1]
        out, left = [], 0.0
        for a, c in zip(line, line[1:]):
            long = math.dist(a, c)
            while left < long:
                out.append((a[0] + (c[0] - a[0]) * left / long, a[1] + (c[1] - a[1]) * left / long))
                left += gap
            left -= long
        self.bulbs.append({"color": color, "speed": speed, "z": z, "points": out})
        return self

    def bar(self, a, c, wide=0.07, z=-0.1, mat="steel"):
        self.bars.append((a, c, wide, z, mat))
        return self

    def data(self):
        flat = lambda points: [round(v, 3) for p in points for v in p[:2]]
        return {"title": self.title, "lean": list(self.lean), "steps": self.steps, "rate": self.rate,
                "tubes": [{"gas": GAS[t["gas"]], "mask": t["mask"], "nervous": t["nervous"], "z": t["z"], "points": flat(t["points"])} for t in self.tubes],
                "bulbs": [{"color": GAS[r["color"]], "speed": r["speed"], "z": r["z"], "points": flat(r["points"])} for r in self.bulbs]}


def slipper():
    s = Sign("slipper", "The Slipper", (-5, 3), 4, 3.0)
    shoe = [(-1.62, 0.16), (-1.5, 0.05), (-0.95, 0.02), (-0.5, 0.1), (0.05, 0.52), (0.55, 0.98), (0.82, 1.06), (0.95, 0.75), (1.02, 0.02, "s"), (1.16, 0.02, "s"),
            (1.24, 0.6), (1.42, 1.15), (1.55, 1.65), (1.5, 2.12, "s"), (1.38, 2.08), (1.12, 1.66), (0.6, 1.32), (0.05, 0.98), (-0.42, 0.78), (-0.72, 0.86, "s"), (-1.1, 0.62), (-1.45, 0.36)]
    line = s.body(shoe, "pink")
    s.sheet([(1.44, 1.98, "s"), (1.14, 1.58), (0.62, 1.22), (0.08, 0.9), (-0.38, 0.7, "s"), (-0.1, 0.72), (0.5, 1.06), (1.0, 1.36), (1.32, 1.66)], "night", 0.004, 0.008)
    s.tube(inset(line, 0.055), "pink", closed=True, by="raw")
    s.tube([(-1.3, 0.2), (-0.9, 0.14), (-0.45, 0.28), (0.1, 0.72), (0.6, 1.12), (1.0, 1.24), (1.32, 1.4)], "violet")
    s.sheet([(-0.72, 0.42), (-0.9, 0.62), (-1.0, 0.44), (-0.9, 0.26)], "cream", 0.02, 0.03)
    s.tube(ring(-0.88, 0.44, 0.1, 0.13), "white", closed=True, z=0.08)
    for i, (x, y, r) in enumerate(((-1.62, 0.95, 0.3), (-0.98, 1.4, 0.4), (-0.15, 1.72, 0.27))):
        s.sheet(star(x, y, r, 4, 0.2, 1.0), "cream", -0.03, 0.03)
        s.tube(star(x, y, r * 0.72, 4, 0.22, 1.0), "white", (i, i + 1), z=0.03, closed=True)
        s.bar((x, y), (x + 0.1 + 0.25 * i, 0.4 + 0.2 * i), 0.03, -0.12)
    return s


def horse():
    s = Sign("horse", "The Rearing Horse", (-4, 0), 2, 2.2)
    k = lambda pts: [(p[0] * 0.105 + 0.1, p[1] * 0.105, *p[2:]) for p in pts]
    mare = [(-9.2, 21.6), (-10.6, 21.9), (-10.9, 23.0), (-9.6, 25.0), (-8.2, 27.2), (-7.1, 28.4), (-6.9, 30.6, "s"), (-5.4, 28.7), (-3.0, 27.0), (-0.4, 23.8), (1.6, 20.2),
            (3.4, 16.8), (6.0, 14.6), (8.8, 13.2), (10.2, 11.0), (9.8, 8.6), (8.6, 6.6), (9.4, 4.4), (8.6, 1.6), (9.3, 0, "s"), (6.6, 0, "s"), (6.9, 1.5), (7.5, 3.9), (5.6, 6.2),
            (4.2, 7.0), (4.3, 4.6), (3.4, 1.6), (4.0, 0, "s"), (1.3, 0, "s"), (1.7, 1.6), (2.3, 4.4), (1.2, 7.2), (0.4, 9.8), (-1.2, 12.0), (-2.6, 12.9), (-5.2, 11.9), (-7.4, 12.2),
            (-7.3, 9.9), (-6.8, 8.1, "s"), (-9.0, 7.9, "s"), (-8.9, 9.8), (-9.4, 12.9), (-8.4, 14.4), (-6.2, 14.6), (-4.9, 15.6), (-6.4, 16.2), (-9.6, 16.2), (-11.1, 14.4), (-11.6, 12.6, "s"),
            (-13.7, 13.3, "s"), (-12.8, 15.3), (-11.6, 18.0), (-9.2, 18.9), (-6.4, 18.9), (-4.9, 20.2), (-4.9, 22.4), (-6.2, 23.4), (-7.6, 22.6)]
    line = s.body(k(mare), "cream")
    s.sheet(k([(-6.6, 29.4), (-4.4, 30.4), (-1.4, 28.8), (0.2, 26.4), (1.6, 25.4), (1.4, 23.4), (3.4, 21.8), (2.4, 19.8), (1.2, 21.0), (-0.8, 24.2), (-3.0, 26.8), (-5.4, 28.4)]), "red", 0.004, 0.03)
    tail = [(9.6, 12.4), (12.0, 13.9), (14.2, 12.0), (13.4, 8.6), (15.0, 5.6), (13.2, 3.0), (12.2, 5.6), (11.4, 8.4), (10.2, 10.0)]
    s.sheet(k(tail), "red", -0.05, 0.05)
    s.tube(inset(line, 0.05), "white", closed=True, by="raw")
    s.tube(k([(-5.6, 29.3), (-2.2, 28.0), (0.0, 25.4), (1.6, 22.8), (2.4, 20.6)]), "red", z=0.07)
    s.tube(k([(-4.4, 28.2), (-1.4, 26.0), (0.4, 23.0), (1.6, 20.8)]), "red", z=0.07)
    s.tube(k([(10.0, 11.6), (12.0, 12.8), (13.2, 11.2), (12.6, 8.4), (13.9, 5.6), (13.0, 3.8)]), "red", (0,), z=0.03)
    s.tube(k([(10.0, 11.2), (11.4, 11.6), (11.9, 9.8), (11.6, 7.4), (12.8, 5.4)]), "red", (1,), z=0.03)
    # The forelegs strike in two steps.
    s.tube(k([(-5.4, 17.5), (-8.8, 17.5), (-11.0, 16.0), (-12.4, 13.6)]), "gold", (0,), z=0.07)
    s.tube(k([(-3.4, 13.9), (-6.0, 13.2), (-8.3, 13.3), (-8.1, 9.4)]), "gold", (1,), z=0.07)
    s.tube(ring(*k([(-8.2, 25.0)])[0], 0.05), "blue", closed=True, z=0.07)
    s.tube(k([(-7.2, 24.4), (-5.2, 26.0), (-3.4, 25.0), (-3.8, 21.8)]), "aqua", z=0.07)
    return s


def martini():
    s = Sign("martini", "The Tipsy Martini", (-6, -4), 4, 2.5)
    s.sheet(rounded(-0.14, 0.12, 0.14, 1.5, 0.05), "teal", -0.09, 0.1)
    s.body([(-0.6, 0.0, "s"), (0.6, 0.0, "s"), (0.5, 0.14), (0.14, 0.24), (-0.14, 0.24), (-0.5, 0.14)], "teal")
    bowl = s.body([(-1.08, 2.9, "s"), (1.08, 2.9, "s"), (0.09, 1.42), (-0.09, 1.42)], "teal")
    s.flat(smooth([(-0.84, 2.6, "s"), (0.84, 2.6, "s"), (0.04, 1.5), (-0.04, 1.5)], True), "aqua")
    s.tube([(-1.0, 2.84, "s"), (0, 1.42, "s"), (1.0, 2.84, "s")], "aqua")
    s.tube([(-1.02, 2.86, "s"), (1.02, 2.86, "s")], "aqua")
    s.tube([(-0.05, 1.38, "s"), (-0.05, 0.3, "s")], "aqua").tube([(0.05, 1.38, "s"), (0.05, 0.3, "s")], "aqua")
    s.tube([(-0.5, 0.08), (0, 0.2), (0.5, 0.08)], "aqua")
    s.tube([(-0.78, 2.56), (-0.4, 2.62), (0, 2.5), (0.4, 2.62), (0.78, 2.56)], "blue", (0, 1), nervous=0.0)
    s.tube([(-0.78, 2.62), (-0.4, 2.5), (0, 2.62), (0.4, 2.5), (0.78, 2.62)], "blue", (2, 3))
    s.sheet(ring(0.2, 2.2, 0.26, 0.21), "green", 0.03, 0.06)
    s.sheet(ring(0.05, 2.14, 0.08), "red", 0.065, 0.02)
    s.tube(ring(0.2, 2.2, 0.2, 0.16), "green", z=0.1, closed=True).tube(ring(0.05, 2.14, 0.05), "red", z=0.11, closed=True)
    s.flat(thick([(-0.35, 1.98), (0.95, 3.28)], 0.045)[0], "cream", 0.09, 0.02)
    s.tube([(0.42, 2.4), (0.92, 2.95), (1.1, 3.16)], "gold", z=0.12)
    s.sheet(ring(0.98, 3.3, 0.09), "red", 0.1, 0.05)
    for i, (x, y) in enumerate(((-0.3, 1.98), (-0.12, 2.32), (-0.42, 2.78), (-0.2, 3.12))):
        s.tube(ring(x, y, 0.05 + i * 0.012), "white", (i, (i + 1) % 4), closed=True)
    s.sheet(ring(-0.2, 3.12, 0.14), "aqua", -0.05, 0.03).bar((-0.2, 3.12), (-0.2, 2.8), 0.03, -0.1)
    return s


def motel():
    s = Sign("motel", "The Last Leg Motel", (-4, 0), 6, 5.0)
    for x in (0.12, 0.62):
        s.bar((x, 0), (x, 3.2), 0.09, -0.12)
    # A swooping arrow over the top that points down at the drive.
    arrow = [(-1.55, 1.28, "s"), (-1.12, 1.98, "s"), (-1.34, 1.98, "s"), (-1.2, 2.75), (-0.6, 3.35), (0.3, 3.62), (1.2, 3.5, "s"), (1.16, 3.18, "s"), (0.3, 3.24), (-0.45, 2.98), (-0.86, 2.5),
             (-0.92, 1.98, "s"), (-0.7, 1.98, "s")]
    arrow = [(-1.13, 1.2, "s"), (-1.62, 1.92, "s"), (-1.34, 1.92, "s"), (-1.22, 2.72), (-0.62, 3.32), (0.3, 3.6), (1.2, 3.5, "s"), (1.12, 3.16, "s"), (0.3, 3.22), (-0.42, 2.94), (-0.84, 2.46),
             (-0.92, 1.92, "s"), (-0.64, 1.92, "s")]
    line = s.body(arrow, "red")
    s.row(inset(line, 0.07), 0.105, "gold", 5.0, True)
    s.tube([(1.0, 3.34), (0.3, 3.41), (-0.54, 3.13), (-1.03, 2.58), (-1.13, 1.9), (-1.13, 1.5)], "red", z=0.045)
    s.body(rounded(-0.3, 0.72, 1.04, 3.0, 0.12), "aqua")
    for i, c in enumerate("MOTEL"):
        y = 2.55 - i * 0.44
        s.sheet(rounded(0.1, y - 0.03, 0.64, y + 0.37, 0.08), "night", 0.004, 0.02)
        s.words(c, 0.37, y + 0.035, 0.27, "red", (0, 1, 2, 3, 4, 5))
    s.tube(rounded(-0.24, 0.78, 0.98, 2.94, 0.1), "aqua", closed=True)
    s.body(rounded(-0.72, 0.22, 1.42, 0.64, 0.1), "night")
    s.words("NO", -0.42, 0.32, 0.22, "red", ())
    s.words("VACANCY", 0.58, 0.32, 0.22, "green", None, squeeze=0.94)
    return s


def duck():
    s = Sign("duck", "The Duck in the Hat", (-7, 4), 2, 1.6)
    bird = [(-0.62, 1.42), (-0.55, 1.78), (-0.2, 1.95), (0.15, 1.8), (0.24, 1.45), (0.14, 1.16), (0.36, 0.98), (0.78, 1.02), (1.06, 1.24), (1.24, 1.34, "s"), (1.2, 0.86), (0.96, 0.46),
            (0.5, 0.22), (-0.05, 0.18), (-0.5, 0.36), (-0.66, 0.7), (-0.52, 0.98), (-0.44, 1.14)]
    line = s.body(bird, "yellow")
    s.sheet([(-0.5, 1.5), (-0.8, 1.52), (-1.12, 1.44), (-1.16, 1.32), (-0.86, 1.28), (-0.52, 1.24)], "coral", 0.01, 0.05)
    s.sheet([(0.02, 0.86), (0.5, 0.84), (0.98, 0.98, "s"), (0.78, 0.6), (0.36, 0.42), (0.02, 0.56)], "gold", 0.01, 0.03)
    for x in (-0.1, 0.28):
        s.sheet([(x - 0.03, 0.22, "s"), (x + 0.05, 0.22, "s"), (x + 0.06, 0.06), (x + 0.14, 0.0, "s"), (x - 0.24, 0.0, "s"), (x - 0.04, 0.08)], "coral", -0.03, 0.04)
    s.tube(inset(line, 0.05), "gold", closed=True, by="raw")
    s.tube([(-0.54, 1.44), (-0.82, 1.46), (-1.08, 1.4)], "coral", z=0.075).tube([(-0.54, 1.3), (-0.84, 1.33), (-1.08, 1.37)], "coral", z=0.075)
    s.tube([(0.86, 0.9), (0.42, 0.76), (0.1, 0.78), (0.1, 0.6), (0.4, 0.5), (0.74, 0.66)], "coral", z=0.07)
    s.sheet(ring(-0.26, 1.56, 0.12), "white", 0.01, 0.02)
    s.tube(ring(-0.26, 1.56, 0.075), "white", (0,), closed=True).tube([(-0.36, 1.55), (-0.26, 1.51), (-0.16, 1.55)], "white", (1,))
    # The hat, on and off.
    for n, (x, y, turn) in enumerate(((-0.18, 1.86, 8), (0.12, 2.22, -16))):
        c, d = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        at = lambda pts: [(x + p[0] * c - p[1] * d, y + p[0] * d + p[1] * c, *p[2:]) for p in pts]
        if n == 0:
            s.sheet(at([(-0.52, -0.02, "s"), (0.52, -0.02, "s"), (0.5, 0.07, "s"), (0.31, 0.08, "s"), (0.36, 0.62, "s"), (-0.36, 0.62, "s"), (-0.31, 0.08, "s"), (-0.5, 0.07, "s")]), "night", 0.03, 0.05)
            s.sheet(at(rect(-0.32, 0.1, 0.32, 0.2)), "red", 0.056, 0.008)
        s.tube(at([(-0.47, 0.03, "s"), (0.47, 0.03, "s")]), "aqua" if n == 0 else "blue", (n,), z=0.09)
        s.tube(at([(-0.27, 0.06, "s"), (-0.31, 0.56, "s"), (0.31, 0.56, "s"), (0.27, 0.06, "s")]), "aqua" if n == 0 else "blue", (n,), z=0.09)
    s.bar((0.12, 1.6), (0.12, 2.8), 0.04, -0.14)
    return s


def lamp():
    s = Sign("lamp", "Aladdin's Other Lamp", (-5, 0), 5, 2.5)
    pot = [(-1.42, 1.18), (-1.3, 1.02), (-0.95, 0.72), (-0.55, 0.42), (-0.2, 0.32), (-0.24, 0.16), (-0.42, 0.0, "s"), (0.62, 0.0, "s"), (0.44, 0.16), (0.4, 0.32), (0.82, 0.48), (1.0, 0.72),
           (0.86, 0.92), (0.5, 1.02), (0.24, 1.12), (0.1, 1.3), (0.02, 1.12), (-0.3, 1.02), (-0.66, 0.96), (-1.0, 1.08), (-1.28, 1.26)]
    line = s.body(pot, "gold")
    handle = [(0.9, 0.86), (1.16, 1.1), (1.42, 0.98), (1.4, 0.68), (1.12, 0.52), (0.88, 0.56)]
    for piece in thick(smooth(handle), 0.11):
        s.flat(piece, "gold", -0.05, 0.07)
    s.tube(inset(line, 0.05), "gold", closed=True, by="raw").tube(handle, "gold", z=0.02)
    s.tube([(-0.72, 0.7), (-0.2, 0.62), (0.3, 0.64), (0.78, 0.74)], "red").tube([(-0.32, 0.5), (0.1, 0.45), (0.5, 0.5)], "red")
    s.sheet([(0.12, 0.88), (0.24, 0.78), (0.12, 0.68), (0.0, 0.78)], "red", 0.01, 0.03).tube(ring(0.12, 0.78, 0.07), "red", closed=True, z=0.07)
    # Smoke climbs out of the spout, one curl after another, and never makes up its mind.
    curls = [[(-1.36, 1.26), (-1.55, 1.46), (-1.38, 1.66), (-1.12, 1.6), (-1.1, 1.44)],
             [(-1.4, 1.7), (-1.2, 1.94), (-0.86, 1.9), (-0.78, 1.7), (-0.98, 1.62)],
             [(-1.0, 1.98), (-0.78, 2.26), (-0.3, 2.24), (-0.14, 1.96), (-0.36, 1.78), (-0.56, 1.92)],
             [(-0.34, 2.32), (0.08, 2.62), (0.74, 2.5), (0.86, 2.1), (0.5, 1.86), (0.2, 2.02), (0.36, 2.22)]]
    s.sheet([(-1.36, 1.2), (-1.68, 1.46), (-1.5, 1.8), (-1.2, 2.06), (-1.0, 2.3), (-0.66, 2.42), (-0.3, 2.5), (0.1, 2.76), (0.8, 2.64), (1.02, 2.16), (0.74, 1.76), (0.28, 1.7), (-0.06, 1.72), (-0.4, 1.62),
             (-0.86, 1.52), (-1.02, 1.36)], "blue", -0.07, 0.05)
    for i, curl in enumerate(curls):
        s.tube(curl, "violet" if i % 2 == 0 else "blue", tuple(range(i, 5)), z=0.0)
    s.bar((0.3, 1.2), (0.3, 2.3), 0.05, -0.14)
    return s


def diver():
    s = Sign("diver", "Miss Marjorie, Every Hour", (-3, 0), 8, 3.0)
    s.bar((-0.95, 0), (-0.95, 3.0), 0.09, -0.13).bar((0.95, 0), (0.95, 2.4), 0.09, -0.13)
    board = [(-1.3, 0.1, "s"), (1.3, 0.1, "s"), (1.32, 1.2), (1.2, 2.3), (0.72, 3.2), (-0.1, 3.62), (-0.95, 3.6), (-1.3, 3.2), (-1.34, 1.6)]
    line = s.body(board, "teal")
    s.flat(inset(line, 0.09), "night")
    water = [(-1.2, 0.18, "s"), (1.2, 0.18, "s"), (1.21, 0.62, "s"), (0.9, 0.7), (0.6, 0.6), (0.3, 0.7), (0, 0.6), (-0.3, 0.7), (-0.6, 0.6), (-0.9, 0.7), (-1.21, 0.62, "s")]
    s.sheet(water, "aqua", 0.012, 0.012)
    s.sheet(rect(-1.25, 1.94, -0.36, 2.01), "coral", 0.03, 0.05)
    s.tube([(-1.18, 2.04, "s"), (-0.4, 2.04, "s")], "coral", z=0.08)

    def lady(where, on, capped="red"):
        """Head, arms, suit and legs as separate cut-outs, placed by `where`."""
        def put(pts):
            return [(*where(p[0], p[1]), *p[2:]) for p in pts]
        skin, suit, cap, tubes = on
        for part in skin:
            for piece in thick(smooth(put(part[0]), False, 0.03), part[1]):
                s.flat(piece, "cream", 0.024, 0.008)
        s.sheet(put(suit), "red", 0.034, 0.012)
        s.sheet(put(cap), "white", 0.034, 0.012)
        return put

    # Up on the board, arms high.
    upright = lambda x, y: (-0.82 + x * 1.25, 2.05 + y * 1.25)
    p1 = lady(upright, ([([(0.02, 0.0), (0.03, 0.22), (0.0, 0.42)], 0.07), ([(0.0, 0.7), (0.1, 0.86), (0.16, 1.1)], 0.045), ([(-0.05, 0.7), (-0.02, 0.88), (0.06, 1.12)], 0.045)],
                         [(-0.07, 0.4), (0.09, 0.4), (0.06, 0.55), (0.08, 0.68), (0.02, 0.74), (-0.07, 0.68), (-0.04, 0.55)], ring(0.05, 0.84, 0.07, 0.08), None))
    a = (0, 1)
    s.tube(p1([(0.0, 0.02), (-0.02, 0.22), (-0.06, 0.42), (-0.03, 0.55), (-0.06, 0.68), (-0.03, 0.9), (0.06, 1.12)]), "white", a, z=0.07)
    s.tube(p1([(0.06, 0.02), (0.08, 0.22), (0.08, 0.42), (0.05, 0.55), (0.08, 0.68), (0.14, 0.9), (0.17, 1.12)]), "coral", a, z=0.07)
    s.tube(p1(ring(0.05, 0.84, 0.05, 0.06)), "red", a, z=0.08, closed=True)
    # In the air, one long bow.
    bow = lambda x, y: (0.27 + x * 1.12, 2.78 + y * 1.12)
    p2 = lady(bow, ([([(-0.62, -0.1), (-0.4, 0.06), (-0.16, 0.13)], 0.07), ([(0.12, 0.12), (0.34, 0.06), (0.52, -0.12)], 0.045), ([(0.12, 0.16), (0.36, 0.12), (0.57, -0.04)], 0.045)],
                    [(-0.2, 0.09), (-0.04, 0.09), (0.14, 0.06), (0.17, 0.13), (0.1, 0.2), (-0.04, 0.17), (-0.18, 0.2)], ring(0.27, 0.16, 0.07, 0.065), None))
    a = (2, 3)
    s.tube(p2([(-0.64, -0.08), (-0.4, 0.1), (-0.16, 0.19), (0.1, 0.19), (0.34, 0.15), (0.57, -0.02)]), "white", a, z=0.07)
    s.tube(p2([(-0.6, -0.14), (-0.38, 0.02), (-0.16, 0.09), (0.1, 0.07), (0.32, 0.03), (0.5, -0.14)]), "coral", a, z=0.07)
    s.tube(p2(ring(0.27, 0.17, 0.05)), "red", a, z=0.08, closed=True)
    # Straight down.
    down = lambda x, y: (0.7 + x * 1.2, 2.12 - y * 1.2)
    p3 = lady(down, ([([(-0.02, 0.0), (0.02, 0.22), (0.0, 0.42)], 0.07), ([(0.03, 0.7), (0.06, 0.88), (0.05, 1.12)], 0.045), ([(-0.04, 0.7), (-0.02, 0.88), (0.01, 1.12)], 0.045)],
                     [(-0.07, 0.4), (0.08, 0.4), (0.05, 0.55), (0.07, 0.68), (0.0, 0.74), (-0.07, 0.68), (-0.04, 0.55)], ring(0.01, 0.84, 0.065, 0.075), None))
    a = (4, 5)
    s.tube(p3([(-0.05, 0.02), (-0.05, 0.22), (-0.07, 0.42), (-0.03, 0.55), (-0.06, 0.7), (-0.06, 0.9), (0.0, 1.12)]), "white", a, z=0.07)
    s.tube(p3([(0.02, 0.02), (0.06, 0.22), (0.07, 0.42), (0.04, 0.55), (0.06, 0.7), (0.09, 0.9), (0.06, 1.12)]), "coral", a, z=0.07)
    s.tube(p3(ring(0.01, 0.84, 0.045, 0.055)), "red", a, z=0.08, closed=True)
    # And the splash.
    for i, x in enumerate((-0.34, -0.17, 0.0, 0.17, 0.34)):
        top = 0.62 - abs(x) * 0.7
        s.tube([(0.74 + x * 0.35, 0.72), (0.74 + x * 0.7, 0.72 + top * 0.6), (0.74 + x * 1.15, 0.7 + top)], "aqua", (6, 7) if i % 2 == 0 else (6,), z=0.05)
    for i, y in enumerate((0.56, 0.42, 0.28)):
        s.tube([(-1.12 + 0.28 * n, y + (0.045 if n % 2 else -0.03)) for n in range(9)], "aqua" if i == 0 else "blue", None, z=0.05)
    s.tube(inset(line, 0.045), "aqua", closed=True, by="raw")
    s.words("DIVE IN", -0.42, 0.96, 0.28, "pink", z=0.05)
    s.words("8 9 10", -0.42, 1.46, 0.22, "gold", z=0.05)
    return s


def rocket():
    s = Sign("rocket", "The Launch Pad", (-4, -3), 4, 5.0)
    s.sheet([(-0.36, 1.35, "s"), (-0.95, 0.82), (-1.02, 0.35, "s"), (-0.62, 0.62), (-0.26, 0.72, "s")], "red", -0.06, 0.06)
    s.sheet([(0.36, 1.35, "s"), (0.95, 0.82), (1.02, 0.35, "s"), (0.62, 0.62), (0.26, 0.72, "s")], "red", -0.06, 0.06)
    line = s.body([(0, 3.5, "s"), (0.32, 2.9), (0.47, 2.2), (0.44, 1.4), (0.28, 0.72, "s"), (-0.28, 0.72, "s"), (-0.44, 1.4), (-0.47, 2.2), (-0.32, 2.9)], "cream")
    s.sheet([(0, 3.44, "s"), (0.27, 2.94, "s"), (0, 2.86), (-0.27, 2.94, "s")], "red", 0.004, 0.012)
    s.sheet([(-0.07, 1.3, "s"), (0.07, 1.3, "s"), (0.09, 0.4, "s"), (-0.09, 0.4, "s")], "red", 0.02, 0.05)
    s.tube(inset(line, 0.045), "aqua", closed=True, by="raw")
    s.tube([(-0.42, 1.22), (-0.86, 0.82), (-0.94, 0.52)], "red", z=0.02).tube([(0.42, 1.22), (0.86, 0.82), (0.94, 0.52)], "red", z=0.02)
    s.tube([(-0.32, 0.8), (-0.62, 0.7), (-0.94, 0.52)], "red", z=0.02).tube([(0.32, 0.8), (0.62, 0.7), (0.94, 0.52)], "red", z=0.02)
    s.tube([(0, 1.24, "s"), (0, 0.5, "s")], "red", z=0.09)
    s.tube([(-0.24, 2.94), (0, 2.88), (0.24, 2.94)], "red")
    s.sheet(ring(0, 2.4, 0.22), "aqua", 0.01, 0.03).tube(ring(0, 2.4, 0.2), "gold", closed=True, z=0.07).tube(ring(0, 2.4, 0.13), "gold", closed=True, z=0.07)
    for i, c in enumerate("BAR"):
        s.words(c, 0, 1.92 - i * 0.28, 0.21, "red")
    for i, (w, h) in enumerate(((0.16, 0.36), (0.26, 0.5), (0.36, 0.64))):
        low = 0.66 - h
        s.tube([(-w, 0.64), (-w * 0.72, 0.64 - h * 0.45), (0, low), (w * 0.72, 0.64 - h * 0.45), (w, 0.64)], ("white", "gold", "red")[i], tuple(range(i, 4)), z=0.03)
    s.sheet([(-0.4, 0.68), (-0.3, 0.3), (-0.14, 0.12), (0, 0.0), (0.14, 0.12), (0.3, 0.3), (0.4, 0.68)], "yellow", -0.03, 0.03)
    for i, (x, y, r) in enumerate(((-0.86, 2.5, 0.2), (0.84, 2.95, 0.24), (0.86, 1.75, 0.16))):
        s.sheet(star(x, y, r, 4, 0.24, 1.0), "yellow", -0.05, 0.03).tube(star(x, y, r * 0.66, 4, 0.26, 1.0), "gold", (i, i + 1), z=0.0, closed=True)
        s.bar((x, y), (0.3 if x > 0 else -0.3, y), 0.03, -0.1)
    return s


def old_sign():
    """The first sign of the Desert Comet. Its script lights
    groups: 0 to 4 are the letters of COMET, 5 is DESERT, 6 the star and 7 to 10 the tail, for running."""
    s = Sign("old_sign", "The First Sign", (0, 0), 0, 0.0)
    for x in (-1.45, 1.45):
        s.bar((x, 0), (x, 4.0), 0.16, -0.22, "teal")
        s.bar((x * 0.72, 0), (x, 1.5), 0.07, -0.22, "teal")
    s.bar((-1.45, 1.0), (1.45, 1.0), 0.08, -0.22, "teal")
    # The tail sweeps over everything, out of the star.
    tail = [(1.3, 3.42), (0.4, 3.62), (-0.7, 3.72), (-1.7, 3.6), (-2.5, 3.3, "s"), (-2.18, 3.72, "s"), (-2.55, 3.82, "s"), (-2.08, 4.08, "s"), (-2.3, 4.36, "s"), (-1.2, 4.42), (0.1, 4.36), (1.3, 4.1)]
    s.body(tail, "blue", 0.14)
    wing = [(-2.35, 1.62), (-2.46, 2.1), (-2.2, 2.72), (-1.2, 2.86), (0.2, 2.94), (1.5, 3.12), (2.38, 3.38, "s"), (2.24, 2.6), (2.2, 1.98), (1.9, 1.66), (0.6, 1.6), (-1.4, 1.52)]
    line = s.body(wing, "coral", 0.22)
    s.row(inset(line, 0.07), 0.115, "gold", 4.0, True)
    s.body([(-1.75, 2.82, "s"), (1.18, 3.05, "s"), (1.3, 3.5, "s"), (-1.62, 3.42, "s")], "teal", 0.18)
    s.words("DESERT", -0.22, 3.0, 0.32, "gold", (5,), z=0.06, slant=0.14, gap=0.3)
    for i, c in enumerate("COMET"):
        x, y = -1.68 + i * 0.84, 2.18 + i * 0.045
        s.sheet(ring(x, y, 0.385), "night", 0.012, 0.03)
        for stroke in written(c, x, y - 0.24, 0.48)[0]:
            line = smooth(stroke)
            closed = math.dist(line[0], line[-1]) < 0.01
            for piece in thick(line[:-1] if closed else line, 0.085, closed):
                s.flat(piece, "red", 0.034, 0.02)
        if i != 1: # The O is missing. The player makes it.
            s.words(c, x, y - 0.24, 0.48, "red", (i,), z=0.09)
        s.tube(ring(x, y, 0.345), "aqua", (i,), z=0.06, closed=True)
    head = star(1.62, 3.78, 0.72, 8, 0.36, 0.72)
    s.sheet(head, "steel", 0.03, 0.12).sheet(inset(head, 0.03), "yellow", 0.095, 0.01)
    late = (6,)
    s.tube(star(1.62, 3.78, 0.56, 8, 0.4, 0.72), "gold", late, z=0.14, closed=True)
    s.tube(ring(1.62, 3.78, 0.17), "white", late, z=0.14, closed=True)
    sweeps = [[(1.0, 3.62), (0.1, 3.8), (-1.0, 3.82), (-2.3, 3.52)], [(0.95, 3.8), (0.0, 3.98), (-1.1, 4.0), (-2.36, 3.86)], [(1.05, 4.0), (0.1, 4.17), (-1.0, 4.22), (-2.2, 4.28)]]
    for i, sweep in enumerate(sweeps):
        line = smooth(sweep, False, 0.05)
        for n in range(8): # Short tubes, so that the light can run along them.
            piece = line[len(line) * n // 8:len(line) * (n + 1) // 8 + 1]
            s.tube(piece, ("blue", "white", "aqua")[i], (7 + (n + i) % 4,), z=0.05, by="raw")
        if i < 2:
            s.row([((a[0] + c[0]) / 2, (a[1] + c[1]) / 2) for a, c in zip(sweep, sweeps[i + 1])], 0.13, "white", -6.0)
    s.body(rounded(-1.3, 1.08, 1.3, 1.44, 0.06), "cream", 0.1)
    return s


SIGNS = [slipper(), horse(), martini(), motel(), duck(), lamp(), diver(), rocket(), old_sign()]

# --- Paper patterns for the workshop. Each is one tube on a grid, bent only where it says.

PATTERNS = [
    # id, title, segments (meters) and the turn (degrees, left is positive) between each pair of them
    ("bolt", "Lightning bolt", [0.36, 0.22, 0.36], [-140, 140], 60),
    ("star", "Falling star", [0.4, 0.4, 0.4, 0.4, 0.4], [-144, -144, -144, -144], 72),
    ("heart", "Heart", [0.41, 0.12, 0.12, 0.13, 0.13, 0.12, 0.12, 0.41], [55, 70, 55, -110, 55, 70, 55], 55),
    ("arrow", "This way", [0.5, 0.2, 0.2, 0.2], [150, 120, 120], 0),
    ("moon", "Half a moon", [0.2, 0.2, 0.2, 0.2, 0.2328, 0.2328, 0.2328], [40, 50, 40, 165, -50, -50], 205),
    ("letter_o", "The O, for the old sign", [0.16] * 8, [45] * 7, 0),
]


def trace(segments, turns, start):
    """The corners of a bent tube, centered."""
    x = y = 0.0
    a = start
    out = [(0.0, 0.0)]
    for i, long in enumerate(segments):
        x += math.cos(math.radians(a)) * long
        y += math.sin(math.radians(a)) * long
        out.append((x, y))
        if i < len(turns):
            a += turns[i]
    mx, my = (min(p[0] for p in out) + max(p[0] for p in out)) / 2, (min(p[1] for p in out) + max(p[1] for p in out)) / 2
    return [(p[0] - mx, p[1] - my) for p in out]


def write():
    letters = {c: {"wide": w, "strokes": [[round(v, 3) for p in smooth(stroke, False, 0.12) for v in p[:2]] for stroke in strokes]} for c, (w, strokes) in LETTERS.items()}
    data = {"signs": {s.id: s.data() for s in SIGNS},
            "patterns": [{"id": id, "title": title, "lengths": lengths, "turns": turns, "start": start} for id, title, lengths, turns, start in PATTERNS],
            "letters": letters}
    lines = ["{"]
    for i, (key, part) in enumerate(data.items()):
        items = [f'    {json.dumps(k)}: {json.dumps(v)}' for k, v in part.items()] if isinstance(part, dict) else ["    " + json.dumps(v) for v in part]
        lines += [f'  "{key}": ' + ("{" if isinstance(part, dict) else "["), ",\n".join(items), ("  }" if isinstance(part, dict) else "  ]") + ("," if i < len(data) - 1 else "")]
    (ROOT / "data/casino_neon.json").write_text("\n".join(lines + ["}"]) + "\n")


def picture(path):
    from PIL import Image, ImageChops, ImageDraw, ImageFilter
    P = 110
    cell = (6.0, 4.9)
    cols = 3
    rows = math.ceil((len(SIGNS) + 1) / cols)
    img = Image.new("RGB", (int(cell[0] * P * cols), int(cell[1] * P * rows)), "#10131f")
    glow = Image.new("RGB", img.size)
    d, g = ImageDraw.Draw(img), ImageDraw.Draw(glow)
    for n, s in enumerate(SIGNS):
        ox, oy = (n % cols + 0.5) * cell[0] * P, (n // cols + 1) * cell[1] * P - 20
        at = lambda p: (ox + p[0] * P, oy - p[1] * P)
        for a, c, wide, z, mat in s.bars:
            d.line([at(a), at(c)], fill="#3a3632", width=int(wide * P))
        for outline, paint, z, depth in sorted(s.sheets, key=lambda q: q[2] + q[3] / 2):
            d.polygon([at(p) for p in outline], fill=PAINT[paint])
        for t in s.tubes:
            lit = t["mask"] != 0
            d.line([at(p) for p in t["points"]], fill=GAS[t["gas"]] if lit else "#777", width=4, joint="curve")
            if lit:
                g.line([at(p) for p in t["points"]], fill=GAS[t["gas"]], width=9, joint="curve")
        for r in s.bulbs:
            for p in r["points"]:
                x, y = at(p)
                d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=GAS[r["color"]])
    for n, (id, title, lengths, turns, start) in enumerate(PATTERNS):
        pts = trace(lengths, turns, start)
        ox, oy = 2.0 * cell[0] * P + 60 + 110 * n if n < 5 else 0, rows * cell[1] * P - 200
        ox = (cols - 1) * cell[0] * P + 60 + 105 * n
        d.line([(ox + p[0] * 180, oy - p[1] * 180) for p in pts], fill="#ff5040", width=4)
    x = 0
    for c, (w, strokes) in LETTERS.items():
        for stroke in strokes:
            d.line([((len(SIGNS) % cols) * cell[0] * P + 0 + (x % 640) + p[0] * 30, (rows - 1) * cell[1] * P + 60 + (x // 640) * 50 - p[1] * 30) for p in smooth(stroke, False, 0.1)], fill="#ffffff", width=2)
        x += int(w * 30) + 14
    ImageChops.add(img, glow.filter(ImageFilter.GaussianBlur(14))).save(path)


if __name__ == "__main__":
    write()
    if len(sys.argv) > 1:
        picture(sys.argv[1])
