"""Paints leaded glass the way it is made: pieces of colored glass laid over each other, lead wherever two meet,
then brown paint, yellow stain and a hundred years of dirt.

Meters, with [0, 0] at the lower left. `Glass` makes the picture. `Cartoon` takes the same calls and keeps the
pieces as outlines instead, for the workshop's table.
"""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage
from scipy.spatial import cKDTree
from shapely import affinity
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box as rect
from shapely.ops import split, unary_union
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OVER = 2 # Drawn this much larger, then made smaller.

COLORS = {
    "blue": (24, 66, 184), "deep": (14, 38, 128), "sky": (58, 116, 205), "pale": (138, 178, 218), "night": (11, 22, 78),
    "ruby": (176, 14, 30), "wine": (112, 8, 28), "rose": (206, 92, 92), "plum": (98, 34, 92),
    "green": (24, 104, 58), "sea": (40, 134, 128), "leaf": (104, 142, 44), "moss": (52, 74, 36),
    "gold": (238, 172, 36), "amber": (206, 112, 22), "straw": (240, 210, 116), "white": (226, 230, 212), "milk": (240, 238, 226), "smoke": (150, 160, 168),
    "brown": (108, 62, 32), "umber": (62, 38, 26), "skin": (232, 200, 162), "stone": (176, 170, 146), "black": (16, 16, 20), "ice": (190, 216, 228),
}


def bezier_smooth(points, closed=True, n=7):
    """A curve through points. A point with a third value is a corner."""
    p = [(q[0], q[1]) for q in points]
    corner = [len(q) > 2 for q in points]
    count = len(p)
    out = []
    for i in range(count if closed else count - 1):
        a, b = np.array(p[i]), np.array(p[(i + 1) % count])
        before = np.array(p[i - 1]) if closed or i else a
        after = np.array(p[(i + 2) % count]) if closed or i + 2 < count else b
        u = (b - before) / 6 if not corner[i] else (b - a) / 3
        v = (after - a) / 6 if not corner[(i + 1) % count] else (b - a) / 3
        long = np.linalg.norm(b - a)
        for w in (u, v): # No loops where points are close.
            k = np.linalg.norm(w)
            if k > long * 0.45:
                w *= long * 0.45 / k
        t = np.linspace(0, 1, n, endpoint=False)[:, None]
        out.append((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * (a + u) + 3 * (1 - t) * t * t * (b - v) + t ** 3 * b)
    out = np.vstack(out)
    return out if closed else np.vstack([out, [p[-1]]])


def blob(points, n=7):
    return Polygon(bezier_smooth(points, True, n)).buffer(0)


def limb(points, widths, n=8):
    """A tapering band along a curve: an arm, a rope, a stroke."""
    path = bezier_smooth(points, False, n) if len(points) > 2 else np.array([q[:2] for q in points], float)
    if len(path) < 2:
        return Polygon()
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    w = np.interp(far / max(far[-1], 1e-9), np.linspace(0, 1, len(widths)), widths) / 2
    along = np.gradient(path, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-9
    side = np.column_stack([-along[:, 1], along[:, 0]]) * w[:, None]
    return Polygon(np.vstack([path + side, (path - side)[::-1]])).buffer(0)


def ellipse(x, y, a, b=None, turn=0.0, steps=16):
    return affinity.rotate(affinity.scale(Point(x, y).buffer(1, steps), a, b or a), turn)


def ring(x, y, r, thick, steps=24):
    return Point(x, y).buffer(r, steps).difference(Point(x, y).buffer(r - thick, steps))


def wedge(x, y, r0, r1, a0, a1, steps=6):
    """A piece of a ring. Angles in degrees, counter-clockwise from +x."""
    a = np.radians(np.linspace(a0, a1, steps))
    return Polygon([(x + r1 * math.cos(q), y + r1 * math.sin(q)) for q in a] + [(x + r0 * math.cos(q), y + r0 * math.sin(q)) for q in a[::-1]])


def star(x, y, r, points=6, inner=0.42, turn=90):
    return Polygon([(x + (r if i % 2 == 0 else r * inner) * math.cos(math.radians(turn + 180 * i / points)), y + (r if i % 2 == 0 else r * inner) * math.sin(math.radians(turn + 180 * i / points))) for i in range(points * 2)])


class At:
    """Places shapes drawn round [0, 0] with a height of 1: at(points or shape)."""
    def __init__(self, x, y, scale=1.0, flip=False, turn=0.0):
        self.x, self.y, self.k, self.flip, self.turn = x, y, scale, flip, turn

    def __call__(self, what):
        a = math.radians(self.turn)
        c, s, k, f = math.cos(a) * self.k, math.sin(a) * self.k, self.k, -1 if self.flip else 1
        if hasattr(what, "geom_type"):
            return affinity.affine_transform(what, [c * f, -s, s * f, c, self.x, self.y])
        return [(self.x + c * f * q[0] - s * q[1], self.y + s * f * q[0] + c * q[1], *q[2:]) for q in what]

    def inner(self, x, y, scale=1.0, flip=False, turn=0.0):
        p = self([(x, y)])[0]
        return At(p[0], p[1], self.k * scale, self.flip != flip, self.turn + (-turn if self.flip else turn))


class Drawing:
    """The calls that designs use. `clip` limits everything to one light of a window."""
    def __init__(self, w, h, seed=1):
        self.w, self.h, self.dice, self.clip = w, h, np.random.default_rng(seed), rect(0, 0, w, h)

    def within(self, geometry):
        g = geometry if geometry.is_valid else geometry.buffer(0)
        return g.intersection(self.clip)


class Glass(Drawing):
    def __init__(self, w, h, ppm=500, lead=0.0075, seed=1):
        super().__init__(w, h, seed)
        self.k = ppm * OVER
        self.size = (int(round(w * ppm)) * OVER, int(round(h * ppm)) * OVER)
        self.lead, self.ppm = lead, ppm
        self.ids = np.zeros(self.size[::-1], np.int32)
        self.paint = np.ones(self.size[::-1], np.float32) # 1 is clear, 0 is black.
        self.stain = np.zeros(self.size[::-1], np.float32)
        self.pieces = [("black", 1.0)]
        self.fine = set() # Pieces whose lead is thin.
        self.photos = [] # Real glass: (piece, box in the picture, its light)

    def _px(self, points):
        q = np.asarray([p[:2] for p in points], float) * self.k
        q[:, 1] = self.size[1] - q[:, 1]
        return q

    def _mask(self, g):
        """The pixels a shape covers: a box in the picture and a mask in it."""
        if g.is_empty:
            return None, None
        x0, y0, x1, y1 = g.bounds
        a, c = max(0, int(x0 * self.k) - 2), max(0, int(self.size[1] - y1 * self.k) - 2)
        e, f = min(self.size[0], int(x1 * self.k) + 3), min(self.size[1], int(self.size[1] - y0 * self.k) + 3)
        if e <= a or f <= c:
            return None, None
        im = Image.new("1", (e - a, f - c))
        d = ImageDraw.Draw(im)
        for one in getattr(g, "geoms", [g]):
            if isinstance(one, Polygon) and not one.is_empty:
                d.polygon([tuple(q) for q in self._px(one.exterior.coords) - (a, c)], fill=1)
                for hole in one.interiors:
                    d.polygon([tuple(q) for q in self._px(hole.coords) - (a, c)], fill=0)
        return (slice(c, f), slice(a, e)), np.array(im)

    def _grid(self, box):
        ys, xs = np.mgrid[box[0], box[1]].astype(np.float32)
        return xs / self.k, (self.size[1] - ys) / self.k

    def shape(self, geometry, color, cells=0.0, cuts=(), diaper=None, shade=None, tone=1.0, stretch=1.0, fine=False, mix=None, rough=False):
        """Lays glass. `cells` breaks it into pieces about that wide, in courses or `rough`, `cuts` cuts it along lines [(a, b), ...].
        `diaper` is a painted pattern, `shade` (x, y, strength) darkens it that way, `mix` names colors for some of the cells."""
        g = self.within(geometry)
        box, mask = self._mask(g)
        if box is None or not mask.any():
            return g
        part = np.zeros(mask.shape, np.int32)
        x, y = self._grid(box)
        if cells and not rough:
            # Uneven courses, with joints that lean, as a glazier fills a background from offcuts.
            x0, y0, x1, y1 = g.bounds
            turn = self.dice.choice((-1, 1)) * self.dice.uniform(0.45, 0.95) * (1 if stretch == 1 else 0.15)
            c, s = math.cos(turn), math.sin(turn)
            x, y, x0, y0 = c * x + s * y, c * y - s * x, c * x0 + s * y0, c * y0 - s * x0
            v = (y - y0 + 0.014 * np.sin(x * 9 + self.dice.uniform(0, 6))) / (cells * stretch * 0.8)
            v += 0.16 * np.sin(v * 2.1 + self.dice.uniform(0, 6))
            row = np.floor(v)
            off, lean, wide = (self.dice.uniform(a, b, 512)[(row.astype(int) + 7) % 512] for a, b in ((0, 1), (-0.6, 0.6), (0.8, 1.7)))
            u = (x - x0 + lean * (y - y0 - row * cells * stretch * 0.8)) / (cells * wide) + off
            u += 0.22 * np.sin(u * 2.4 + off * 6)
            part = ((row.astype(int) + 8) * 256 + np.floor(u).astype(int) + 8).astype(np.int32)
        elif cells:
            x0, y0, x1, y1 = g.bounds
            nx, ny = max(1, round((x1 - x0) / cells)), max(1, round((y1 - y0) / cells / stretch))
            gx, gy = np.meshgrid(np.arange(-1, nx + 2), np.arange(-1, ny + 2))
            sx = x0 + (gx + 0.5 * (gy % 2) + self.dice.uniform(-0.28, 0.28, gx.shape)) * (x1 - x0) / nx
            sy = y0 + (gy + 0.5 + self.dice.uniform(-0.28, 0.28, gx.shape)) * (y1 - y0) / ny
            tree = cKDTree(np.column_stack([sx.ravel(), sy.ravel() / stretch]))
            part[mask] = tree.query(np.column_stack([x[mask], y[mask] / stretch]), workers=4)[1]
        for i, (a, b) in enumerate(cuts):
            part += (((x - a[0]) * (b[1] - a[1]) - (y - a[1]) * (b[0] - a[0])) > 0) * (1 << (i + 20))
        if cells and not rough:
            x, y = self._grid(box)
        used, back = np.unique(part[mask], return_inverse=True)
        start = len(self.pieces)
        for i in range(len(used)):
            c = color if mix is None or self.dice.random() > 0.3 else mix[self.dice.integers(len(mix))]
            self.pieces.append((c, tone))
            if fine:
                self.fine.add(start + i)
        view = self.ids[box]
        view[mask] = back.reshape(-1) + start
        paint, stain = self.paint[box], self.stain[box]
        paint[mask], stain[mask] = 1.0, 0.0
        if diaper is not None:
            paint[mask] *= 1 - np.clip(diaper(x[mask], y[mask]), 0, 1).astype(np.float32) * 0.8
        if shade:
            x0, y0, x1, y1 = g.bounds
            t = ((x[mask] - (x0 + x1) / 2) * shade[0] + (y[mask] - (y0 + y1) / 2) * shade[1]) / max(x1 - x0, y1 - y0)
            paint[mask] *= np.clip(1 - np.clip(t + 0.15, 0, 1) * shade[2], 0.2, 1)
        return g

    def photo(self, geometry, image, x0, y0, x1, y1, tone=1.0):
        """Sets old glass in: a picture stretched over x0, y0 to x1, y1, seen where the shape is, with lead round it."""
        g = self.within(geometry)
        box, mask = self._mask(g)
        if box is None or not mask.any():
            return g
        self.ids[box][mask] = len(self.pieces)
        self.paint[box][mask], self.stain[box][mask] = 1.0, 0.0
        a, c = int(round(x0 * self.k)), int(round(self.size[1] - y1 * self.k))
        wide, tall = int(round((x1 - x0) * self.k)), int(round((y1 - y0) * self.k))
        light = np.zeros((*mask.shape, 3), np.float32)
        scaled = np.asarray(image.resize((wide, tall), Image.LANCZOS), np.float32) / 255
        top, left = box[0].start, box[1].start
        r0, r1, q0, q1 = max(top, c), min(box[0].stop, c + tall), max(left, a), min(box[1].stop, a + wide)
        if r1 > r0 and q1 > q0:
            light[r0 - top:r1 - top, q0 - left:q1 - left] = scaled[r0 - c:r1 - c, q0 - a:q1 - a] ** 2.2 * tone
        self.photos.append((len(self.pieces), box, light))
        self.pieces.append(("white", 1.0))
        return g

    def brush(self, geometry, dark=0.85, on=None, soft=0.0, stain=0.0):
        """Paints over what is there: brown paint, or yellow stain."""
        g = geometry if on is None else geometry.intersection(on)
        g = self.within(g.buffer(soft * 2) if soft else g)
        box, mask = self._mask(g)
        if box is None:
            return
        m = mask.astype(np.float32)
        if soft:
            m = ndimage.gaussian_filter(m, soft * self.k)
        if dark:
            self.paint[box] *= 1 - m * dark
        if stain:
            self.stain[box] = np.maximum(self.stain[box], m * stain)

    def line(self, points, width=0.003, dark=0.85, on=None, taper=True, curved=True):
        w = [width * 0.35, width, width * 0.9, width * 0.25] if taper else [width, width]
        pts = points if curved else [q[:2] for q in points]
        self.brush(limb(pts, w) if curved else LineString(pts).buffer(width / 2, cap_style=2), dark, on)

    def scratch(self, geometry, on=None):
        """Scrapes paint away again, for light lines and letters."""
        g = self.within(geometry if on is None else geometry.intersection(on))
        box, mask = self._mask(g)
        if box is not None:
            self.paint[box][mask] = 1.0

    def words(self, text, x, y, height, font="serif_bold", dark=0.92, light=False, space=0.0):
        """Letters with their middle at x and their feet at y."""
        path = next((ROOT / "art/fonts").glob(font + ".*tf"), None) or next((ROOT / "art/fonts").glob(font + "*/*.*tf"))
        f = ImageFont.truetype(str(path), int(height * self.k * 1.35))
        wide = sum(f.getlength(c) + space * self.k for c in text)
        im = Image.new("L", (int(wide) + 8, int(height * self.k * 2)))
        d, at = ImageDraw.Draw(im), 4.0
        for c in text:
            d.text((at, height * self.k * 1.5), c, font=f, fill=255, anchor="ls")
            at += f.getlength(c) + space * self.k
        m = np.asarray(im, np.float32) / 255
        px, py = int(x * self.k - im.width / 2), int(self.size[1] - y * self.k - height * self.k * 1.5)
        a, b, c, e = max(px, 0), max(py, 0), min(px + im.width, self.size[0]), min(py + im.height, self.size[1])
        if c > a and e > b:
            m = m[b - py:e - py, a - px:c - px]
            here = self.paint[b:e, a:c]
            here[:] = np.maximum(here, m) if light else here * (1 - m * dark)

    def finish(self, holes=None):
        """The picture as it looks with light behind it."""
        ids, k = self.ids, self.k
        h, w = ids.shape
        edge = np.zeros(ids.shape, bool)
        dx, dy = ids[:, 1:] != ids[:, :-1], ids[1:] != ids[:-1]
        edge[:, 1:] |= dx; edge[:, :-1] |= dx; edge[1:] |= dy; edge[:-1] |= dy
        if self.fine:
            thin = np.isin(ids, np.fromiter(self.fine, int))
            far_thick = ndimage.distance_transform_edt(~(edge & ~ndimage.binary_erosion(thin, iterations=2)))
        far = ndimage.distance_transform_edt(~edge).astype(np.float32) / k
        # How wide the lead is, a little uneven, as if beaten by hand.
        slow = self._noise((h, w), 0.05, 7)
        half = self.lead / 2 * (1 + 0.18 * slow)
        if self.fine:
            half = np.where(far_thick / k < self.lead / 2, half, np.where(thin, half * 0.55, half))
        n = len(self.pieces)
        dice = np.random.default_rng(len(self.pieces))
        base = np.array([COLORS[c] for c, _ in self.pieces], np.float32) / 255
        base = base ** 2.2 * np.array([t for _, t in self.pieces], np.float32)[:, None]
        base *= np.exp(dice.normal(0, 0.17, (n, 1))) * np.exp(dice.normal(0, 0.05, (n, 3)))
        out = base[ids].astype(np.float32)
        # Streaks and seeds in the glass, each piece cut from the sheet at its own angle.
        streak = np.stack([self._noise((h, w), 0.012, 11, (6, 1)), self._noise((h, w), 0.012, 12, (1, 6)), self._noise((h, w), 0.022, 13)])
        which = dice.integers(0, 3, n)[ids]
        s = np.take_along_axis(streak, which[None], 0)[0]
        ys, xs = np.mgrid[0:h, 0:w].astype(np.float32) / k
        a = dice.uniform(0, 2 * math.pi, n)
        count = np.maximum(np.bincount(ids.ravel(), minlength=n), 1)
        middle = (np.stack([np.bincount(ids.ravel(), q.ravel(), n) for q in (ys, xs)], 1) / count[:, None]).astype(np.float32)
        lean = (xs - middle[ids, 1]) * np.cos(a)[ids] + (ys - middle[ids, 0]) * np.sin(a)[ids]
        out *= np.clip(1 + 0.10 * s + np.clip(lean * 2.4, -0.25, 0.25), 0.45, 1.6)[..., None].astype(np.float32)
        # Thinner glass is paler as well as brighter.
        out += (np.clip(s, 0, 2) * 0.012 * np.clip(out.max(-1), 0, 1))[..., None]
        for piece, box, light in self.photos:
            here = ids[box] == piece
            out[box][here] = light[here]
        yellow = np.array([0.98, 0.62, 0.09], np.float32)
        out = out * (1 - self.stain[..., None] * (1 - yellow))
        paint = self.paint
        dirt = 1 - 0.5 * np.exp(-np.clip(far - half, 0, 1) / 0.007) - 0.14 * np.exp(-far / 0.03) # Paint rubbed in toward the leads.
        spots = self._noise((h, w), 0.0022, 21)
        dirt *= 1 - np.clip(spots - 2.1, 0, 0.6) * 0.8
        tint = np.stack([paint ** 0.85, paint, paint ** 1.18], -1)
        out *= tint * dirt[..., None]
        cover = np.clip((half - far) * k + 0.5, 0, 1)[..., None]
        round_ = np.clip(1 - far / np.maximum(half, 1e-5), 0, 1)[..., None]
        lead = np.array([0.006, 0.0066, 0.008], np.float32) * (0.7 + 1.4 * round_ + 0.35 * slow[..., None])
        out = out * (1 - cover) + lead * cover
        out[ids == 0] = 0.002
        # Light spreads a little in the eye, over the leads.
        out = out.reshape(h // OVER, OVER, w // OVER, OVER, 3).mean((1, 3))
        for wide, much in ((0.004, 0.10), (0.018, 0.07)):
            out = out * (1 - much) + ndimage.gaussian_filter(out, (wide * self.ppm, wide * self.ppm, 0)) * much * 1.5
        return Image.fromarray((np.clip(out, 0, 1) ** (1 / 2.2) * 255 + 0.5).astype(np.uint8))

    def _noise(self, shape, grain, seed, stretch=(1, 1)):
        """Smooth noise with a spread of 1. The grain is in meters."""
        dice = np.random.default_rng(seed)
        cell = max(2.0, grain * self.k)
        a, b = max(3, int(shape[0] / cell / stretch[0]) + 3), max(3, int(shape[1] / cell / stretch[1]) + 3)
        small = dice.normal(0, 1, (a, b)).astype(np.float32)
        big = np.asarray(Image.fromarray(small).resize((shape[1], shape[0]), Image.BICUBIC))
        return big / (big.std() + 1e-6)


class Cartoon(Drawing):
    """Keeps the pieces as outlines, each cut out of what lay under it."""
    def __init__(self, w, h, seed=1):
        super().__init__(w, h, seed)
        self.pieces, self.lines = [], []

    def shape(self, geometry, color, cells=0.0, cuts=(), stretch=1.0, **_):
        g = self.within(geometry)
        if g.is_empty:
            return g
        snug = g.buffer(0)
        kept = []
        for p, c in self.pieces:
            q = p.difference(snug)
            kept += [(r, c) for r in getattr(q, "geoms", [q]) if isinstance(r, Polygon) and r.area > 2e-4]
        self.pieces = kept
        self.lines = [(q, w) for l, w in self.lines for q in self._outside(l, snug)]
        parts = [r for r in getattr(snug, "geoms", [snug]) if isinstance(r, Polygon)]
        blades = [LineString([(a[0] * 9 - b[0] * 8, a[1] * 9 - b[1] * 8), (b[0] * 9 - a[0] * 8, b[1] * 9 - a[1] * 8)]) for a, b in cuts]
        if cells:
            x0, y0, x1, y1 = g.bounds
            nx, ny = max(1, round((x1 - x0) / cells)), max(1, round((y1 - y0) / cells / stretch))
            blades += [LineString([(x0 + (x1 - x0) * i / nx, y0 - 1), (x0 + (x1 - x0) * i / nx, y1 + 1)]) for i in range(1, nx)]
            blades += [LineString([(x0 - 1, y0 + (y1 - y0) * i / ny), (x1 + 1, y0 + (y1 - y0) * i / ny)]) for i in range(1, ny)]
        for blade in blades:
            parts = [r for q in parts for r in split(q, blade).geoms if isinstance(r, Polygon)]
        self.pieces += [(q, color) for q in parts if q.area > 2e-4]
        return g

    @staticmethod
    def _outside(line, shape):
        q = line.difference(shape)
        return [r for r in getattr(q, "geoms", [q]) if isinstance(r, LineString) and r.length > 0.004]

    def line(self, points, width=0.003, dark=0.85, on=None, taper=True, curved=True):
        path = bezier_smooth(points, False, 4) if curved and len(points) > 2 else [q[:2] for q in points]
        l = LineString(path).intersection(self.clip if on is None else on.intersection(self.clip).buffer(0))
        self.lines += [(r, width) for r in getattr(l, "geoms", [l]) if isinstance(r, LineString)]

    def brush(self, *a, **k): pass
    def scratch(self, *a, **k): pass
    def words(self, *a, **k): pass
