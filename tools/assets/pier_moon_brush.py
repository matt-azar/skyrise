"""A scene painter's hand, for tools/assets/pier_moon.py: gouache in a few steps of tone, inked
edges that swell and thin, then sixty years of damp.

A `Flat` is a cut-out of plywood. It is painted in meters, with x from its middle, y up from its
foot, and light from the upper left. Shapes are lists of points: poly, blob, ell, band.
"""
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates, maximum_filter
from scipy.spatial import cKDTree

INK = "20202f"
rng = np.random.default_rng(1902)
FINE = 2 # Painted this many times too large.


def rgb(code):
    if not isinstance(code, str):
        return np.array(code, np.float32)
    return np.array([int(code[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def blend(a, b, t):
    return rgb(a) * (1 - t) + rgb(b) * t


# --- Textures shared by every brush stroke, in tiles

TILE = 1024


def cloud(cells, down=None):
    small = np.tile(rng.random((down or cells, cells)).astype(np.float32), (3, 3))
    big = np.asarray(Image.fromarray(small).resize((TILE * 3, TILE * 3), Image.BICUBIC))
    return big[TILE:2 * TILE, TILE:2 * TILE]


def _streaks():
    """Bristle marks running down the tile."""
    out = sum(cloud(int(n), 5) * w for n, w in ((60, 0.3), (140, 0.4), (330, 0.3)))
    out = (out - out.mean()) / out.std()
    return out


STREAKS = _streaks()
BLOTCH = sum(cloud(n) * w for n, w in ((4, 0.5), (9, 0.3), (22, 0.2)))
BLOTCH = (BLOTCH - BLOTCH.mean()) / BLOTCH.std()
ROUGH = cloud(90) * 0.5 + cloud(200) * 0.5


def _cracks():
    dots = rng.random((900, 2)) * TILE
    dots = np.concatenate([dots + [x * TILE, y * TILE] for x in (-1, 0, 1) for y in (-1, 0, 1)])
    yy, xx = np.mgrid[0:TILE, 0:TILE]
    bend = 9.0
    at = np.stack([xx + (cloud(30) - 0.5) * bend * 4, yy + (cloud(30) - 0.5) * bend * 4], -1).reshape(-1, 2)
    near = cKDTree(dots).query(at, 2)[0]
    return np.exp(-((near[:, 1] - near[:, 0]) / 1.5) ** 2).reshape(TILE, TILE).astype(np.float32)


CRACKS = _cracks()


def sample(tile, shape, scale=1.0, angle=0.0, seed=None):
    """A piece of a tile, turned and moved at random."""
    ox, oy = rng.random(2) * TILE
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]].astype(np.float32)
    c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    u, v = (xx * c - yy * s) / scale + ox, (xx * s + yy * c) / scale + oy
    return tile[v.astype(int) % TILE, u.astype(int) % TILE]


# --- Shapes

def poly(*points):
    return [tuple(p) for p in points]


def curve(points, closed=True, steps=10):
    """A smooth line through these points."""
    n = len(points)
    out = []
    for i in range(n if closed else n - 1):
        take = (lambda k: points[k % n]) if closed else (lambda k: points[min(max(k, 0), n - 1)])
        a, b, c, d = (np.array(take(i + k), float) for k in (-1, 0, 1, 2))
        for j in range(steps):
            t = j / steps
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    if not closed:
        out.append(tuple(points[-1]))
    return out


def blob(*points):
    return curve(points)


def ell(x, y, rx, ry=None, turn=0.0, a=0, b=360):
    ry = ry or rx
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    out = []
    for i in range(49):
        t = math.radians(a + (b - a) * i / 48)
        u, v = rx * math.cos(t), ry * math.sin(t)
        out.append((x + u * c - v * s, y + u * s + v * c))
    return out


def band(points, w0, w1=None, steps=10):
    """A stroke along a smooth line, w0 wide at the start and w1 at the end. A third width is the middle's."""
    line = np.array(curve(points, False, steps))
    w1 = w0 if w1 is None else w1
    along = np.gradient(line, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-9
    side = np.stack([-along[:, 1], along[:, 0]], 1)
    w = np.linspace(w0, w1, len(line))[:, None] / 2
    return [tuple(p) for p in np.concatenate([line + side * w, (line - side * w)[::-1]])]


def star(x, y, r, inner=0.42, n=5, turn=0.0):
    return [(x + (r if i % 2 == 0 else r * inner) * math.sin(math.pi * i / n + math.radians(turn)),
             y + (r if i % 2 == 0 else r * inner) * math.cos(math.pi * i / n + math.radians(turn))) for i in range(n * 2)]


def move(shape, x=0, y=0, turn=0, scale=1.0, flip=False):
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    out = []
    for px, py in shape:
        px, py = (-px if flip else px) * scale, py * scale
        out.append((x + px * c - py * s, y + px * s + py * c))
    return out


class Flat:
    def __init__(self, name, width, height, detail=420, pivot=None):
        self.name, self.width, self.height, self.detail, self.pivot = name, width, height, detail, pivot
        self.px = detail * FINE
        self.w, self.h = int(width * self.px), int(height * self.px)
        self.color = np.zeros((self.h, self.w, 3), np.float32) + rgb(INK)
        self.alpha = np.zeros((self.h, self.w), np.float32)
        self.light = np.zeros((self.h, self.w), np.float32) # Luminous paint
        self.turn = None # An extra (x, y, turn, scale, flip) for everything painted

    def spot(self, points):
        return [((x + self.width / 2) * self.px, (self.height - y) * self.px) for x, y in points]

    def mask(self, shape):
        """A shape, or several together. Points are in meters."""
        picture = Image.new("L", (self.w, self.h))
        draw = ImageDraw.Draw(picture)
        for one in ([shape] if isinstance(shape[0], tuple) else shape):
            if self.turn:
                one = move(one, *self.turn)
            draw.polygon(self.spot(one), fill=255)
        return np.asarray(picture, np.float32) / 255

    def _box(self, m, pad):
        rows, cols = np.nonzero(m.any(1))[0], np.nonzero(m.any(0))[0]
        if len(rows) == 0:
            return None
        return (slice(max(rows[0] - pad, 0), min(rows[-1] + pad + 1, self.h)), slice(max(cols[0] - pad, 0), min(cols[-1] + pad + 1, self.w)))

    def fill(self, shape, color, light=1.0, soft=0.04, streak=0.09, angle=12, ink=0.005, clip=None, glow=0.0, flat=False,
             dark=None, lite=None, fade=None, steps=5, alpha=1.0, cut=True):
        """Paints a shape. `soft` is how far its shading reaches in from the edge, in meters.
        `fade` is a second color it runs into, from the top (or a (color, angle) pair)."""
        m = self.mask(shape) if not isinstance(shape, np.ndarray) else shape
        if clip is not None:
            m = m * (self.mask(clip) if not isinstance(clip, np.ndarray) else clip)
        pad = int(max(soft, ink * 3) * self.px) + 4
        box = self._box(m, pad)
        if box is None:
            return m
        a = m[box]
        mid = rgb(color)
        if fade is not None:
            other, way = fade if isinstance(fade, tuple) else (fade, 0)
            yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]].astype(np.float32)
            t = yy * math.cos(math.radians(way)) + xx * math.sin(math.radians(way))
            t = (t - t.min()) / (np.ptp(t) + 1e-6) + 0.05 * sample(BLOTCH, a.shape, 1.2) + 0.03 * sample(STREAKS, a.shape, 1.0, 90)
            t = np.clip(t, 0, 1)
            t = 0.45 * t + 0.55 * np.round(t * 8) / 8
            mid = rgb(color) * (1 - t[..., None]) + rgb(other) * t[..., None]
        low = rgb(dark) if dark is not None else mid * 0.52 + rgb("1b2240") * 0.16
        high = rgb(lite) if lite is not None else mid * 0.62 + rgb("fff0cc") * 0.4
        tone = streak * sample(STREAKS, a.shape, 0.9 * FINE, angle) + 0.05 * sample(BLOTCH, a.shape, 0.7)
        if not flat:
            r = max(soft * self.px * 0.5, 1)
            g = gaussian_filter(a, r)
            d = max(int(r), 1)
            slope = np.roll(g, (-d, -d), (0, 1)) - np.roll(g, (d, d), (0, 1))
            tone = tone + slope * 0.62 * light
        tone = np.clip(tone, -1, 1)
        tone = 0.4 * tone + 0.6 * np.round(tone * steps + (sample(ROUGH, a.shape, 1.0) - 0.5) * 0.8) / steps
        up, down = np.clip(tone, 0, 1)[..., None], np.clip(-tone, 0, 1)[..., None]
        paint = mid * (1 - up - down) + high * up + low * down
        cover = (a * alpha)[..., None]
        self.color[box] = self.color[box] * (1 - cover) + paint * cover
        if cut:
            self.alpha[box] = np.maximum(self.alpha[box], a)
        self.light[box] = self.light[box] * (1 - a * alpha) + glow * a * alpha
        if ink > 0:
            self.edge(m, ink)
        return m

    def edge(self, m, width=0.005, color=INK, clip=None):
        """Inks around a shape with a loaded brush."""
        m = self.mask(m) if not isinstance(m, np.ndarray) else m
        s = max(width * self.px * 0.8, 0.8)
        box = self._box(m, int(s * 4) + 2)
        a = m[box]
        g = gaussian_filter(a, s)
        swell = np.clip(0.27 + 0.11 * sample(BLOTCH, a.shape, 0.45), 0.08, 0.46)
        line = np.clip((swell - np.abs(g - 0.5)) * 9, 0, 1)
        if clip is not None:
            line = line * (self.mask(clip) if not isinstance(clip, np.ndarray) else clip)[box]
        self.color[box] = self.color[box] * (1 - line[..., None]) + rgb(color) * line[..., None]
        self.alpha[box] = np.maximum(self.alpha[box], np.clip(line * 1.5, 0, 1))
        self.light[box] *= 1 - line

    def line(self, points, w0=0.006, w1=None, color=INK, glow=0.0, clip=None, cut=False):
        """One stroke of the brush, thick to thin."""
        return self.fill(band(points, w0, w0 * 0.4 if w1 is None else w1), color, ink=0, flat=True, streak=0.05, glow=glow, clip=clip, cut=cut)

    def dots(self, count, area, color, r=(0.003, 0.009), glow=1.0, stars=0.15, clip=None):
        """Stars dabbed over [x0, y0, x1, y1]."""
        for _ in range(count):
            x, y = rng.uniform(area[0], area[2]), rng.uniform(area[1], area[3])
            size = rng.uniform(*r)
            shape = star(x, y, size * 2.6, 0.3, 4) if rng.random() < stars else ell(x, y, size)
            self.fill(shape, color, ink=0, flat=True, streak=0, glow=glow, clip=clip, cut=False)

    def weather(self, amount=1.0, planks=0.0, patch=None):
        """Cracks, flakes, drips and mending. `planks` draws joints this far apart."""
        shape = self.alpha.shape
        size = self.px / 420.0
        c = self.color
        inside = self.alpha
        big = sample(BLOTCH, shape, 1.6 * size)
        c *= (1 + 0.055 * big * amount)[..., None]
        gray = c.mean(-1, keepdims=True)
        chalk = np.clip(0.10 + 0.07 * sample(BLOTCH, shape, 0.9 * size), 0, 0.3)[..., None] * amount
        c[:] = c * (1 - chalk) + (gray * 0.6 + np.array([0.33, 0.30, 0.25]) * 0.55) * chalk
        cracks = sample(CRACKS, shape, 0.55 * size) * np.clip(0.55 + 0.5 * sample(BLOTCH, shape, 1.3 * size), 0, 1) * 0.30 * amount
        c *= (1 - cracks)[..., None]
        if planks:
            xx = np.arange(shape[1]) / self.px + rng.random() * planks
            seam = np.exp(-(((xx % planks) - planks / 2) / 0.0022) ** 2)
            c *= (1 - 0.6 * seam)[None, :, None]
            c *= (1 + 0.05 * np.sin(np.floor(xx / planks + 0.5) * 12.9))[None, :, None]
        # Flakes down to primer, and in their middles to bare wood
        field = sample(BLOTCH, shape, 0.8 * size) * 0.55 + (sample(ROUGH, shape, 1.6 * size) - 0.5) * 3.4
        limit = 2.05 - 0.4 * amount
        flake = np.clip((field - limit) * 6, 0, 1)
        bare = np.clip((field - limit - 0.16) * 6, 0, 1)
        lip = np.clip((np.roll(field, (2, 2), (0, 1)) - limit) * 6, 0, 1) * (1 - flake)
        wood = rgb("7a5c40") * (1 + 0.14 * sample(STREAKS, shape, 0.7 * size))[..., None]
        c[:] = c * (1 - lip[..., None] * 0.45)
        c[:] = c * (1 - flake[..., None] * 0.85) + rgb("cbb995") * flake[..., None] * 0.85
        c[:] = c * (1 - bare[..., None]) + wood * bare[..., None]
        self.light *= 1 - flake * 0.8
        drips = np.clip(sample(STREAKS, shape, 1.3 * size) - 1.5, 0, 1) * np.clip(sample(BLOTCH, shape, 1.4 * size), 0, 1)
        c *= (1 - 0.25 * drips * amount)[..., None]
        for x, y, w, h, tint in patch or []:
            self.mend(x, y, w, h, tint)
        self.color = np.clip(c, 0, 1)

    def mend(self, x, y, w, h, tint="8d7a5c"):
        """A piece of board nailed over a hole and painted with what was left in the can."""
        turn = rng.uniform(-5, 5)
        sheet = move(poly((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)), x, y, turn)
        self.fill(sheet, tint, light=0.4, soft=0.01, streak=0.16, ink=0.003, cut=False)
        for i in (-1, 1):
            for j in (-1, 1):
                nail = move([(0, 0)], *move([(i * (w / 2 - 0.012), j * (h / 2 - 0.012))], x, y, turn)[0])[0]
                self.fill(ell(*nail, 0.0035), "4a3a30", ink=0, flat=True, cut=False)

    def trim(self, margin=0.008):
        """Leaves a dark rim round the cut-out, as wide as a careful saw."""
        self.alpha = np.clip((gaussian_filter(self.alpha, margin * self.px * 0.6) - 0.06) * 12, 0, 1)

    def finished(self):
        """The picture at its right size, and its luminous paint."""
        size = (self.w // FINE, self.h // FINE)
        picture = lambda x: Image.fromarray((np.clip(x, 0, 1) * 255).astype(np.uint8)).resize(size, Image.LANCZOS)
        return picture(self.color), picture(self.alpha), picture(self.light)
