"""A small X-ray machine in numpy, used by xray_films.py.

A Plate collects how much every ray from a point source is weakened on its way to the
film, by integrating solids along the ray. Lengths are centimeters: x right, y up and
z towards the tube, with the film at z = 0. The result is saved as optical depth, not
as a picture: game/props/hospital/xray_film.gdshader exposes and develops it.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import distance_transform_edt, gaussian_filter, zoom

ROOT = Path(__file__).resolve().parents[2]
DEEPEST = 6.0  # The most optical depth a film stores.
dice = np.random.default_rng(39)


def rot(x=0, y=0, z=0):
    """Degrees, turned about x, then y, then z."""
    a, b, c = (math.radians(q) for q in (x, y, z))
    rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return rz @ ry @ rx


def lumps(size, coarse):
    """Soft random mottling, about -1 to 1."""
    h, w = size
    seed = dice.normal(size=(max(3, int(h / coarse) + 3), max(3, int(w / coarse) + 3)))
    big = zoom(seed, (h / (seed.shape[0] - 1) * 1.05, w / (seed.shape[1] - 1) * 1.05), order=3)
    return big[:h, :w]


class Plate:
    def __init__(self, wide, w=640, h=800, eye=(0, 0, 110), turn=None, about=(0, 0, 0), shift=(0, 0)):
        """`wide` is the film's width in cm. `turn` turns everything about a point."""
        self.w, self.h, self.eye = w, h, np.array(eye, float)
        self.cm = wide / w
        self.tau = np.zeros((h, w), np.float32)
        self.x = ((np.arange(w) + .5) - w / 2) * self.cm + shift[0]
        self.y = (h / 2 - (np.arange(h) + .5)) * self.cm + shift[1]
        self.shift = shift
        self.suited = False  # True keeps the thickness as it is.
        self.turn = np.eye(3) if turn is None else turn
        self.about = np.array(about, float)

    # Solids ---------------------------------------------------------------------
    def put(self, center, reach, sdf, mu, steps=48, mottle=None, only=None):
        """Adds a solid. `sdf(p)` gets points from `center`; `reach` is the radius of a ball round it."""
        c = self.turn @ (np.array(center, float) - self.about) + self.about
        d = self.eye[2]
        # Where the ball may show on the film.
        near = 1 / (1 - min(.7, (max(c[2], 0) + reach) / d))
        px, py = self.eye[0] + (c[0] - self.eye[0]) / (1 - c[2] / d), self.eye[1] + (c[1] - self.eye[1]) / (1 - c[2] / d)
        r = reach * near + 3 * self.cm
        i0, i1 = np.searchsorted(self.x, [px - r, px + r])
        j0, j1 = np.searchsorted(-self.y, [-py - r, -py + r])
        if i1 <= i0 or j1 <= j0:
            return
        gx, gy = np.meshgrid(self.x[i0:i1], self.y[j0:j1])
        total = np.zeros(gx.shape, np.float32)
        dz = 2 * reach / steps
        back = self.turn.T
        soft = 1.4 * self.cm
        start = dice.uniform(-.5, .5, gx.shape)  # So that slices don't show as contour lines.
        for k in range(steps):
            z = c[2] - reach + (k + .5 + start) * dz
            t = z / d
            p = np.stack([gx * (1 - t) + self.eye[0] * t - c[0], gy * (1 - t) + self.eye[1] * t - c[1], z - c[2]], -1)
            p = p @ back.T
            total += np.clip(.5 - sdf(p) / soft, 0, 1)
        slant = np.sqrt(1 + ((gx - self.eye[0]) ** 2 + (gy - self.eye[1]) ** 2) / d ** 2)
        total *= dz * slant
        if mottle:
            total *= 1 + mottle[0] * lumps(total.shape, mottle[1] / self.cm)
        if only is not None:
            only[j0:j1, i0:i1] += total
        self.tau[j0:j1, i0:i1] += total * mu

    def ball(self, c, r, mu, turn=None, **k):
        r = np.broadcast_to(np.array(r, float), 3)
        t = np.eye(3) if turn is None else turn
        low = r.min()

        def sdf(p):
            q = (p @ t) / r
            n = np.sqrt((q * q).sum(-1))
            return (n - 1) * low if low == r.max() else n * (n - 1) / (np.sqrt(((q / r) ** 2).sum(-1)) + 1e-6)
        self.put(c, r.max(), sdf, mu, **k)

    def box(self, c, size, mu, turn=None, edge=.05, wall=None, **k):
        """`wall` makes it hollow."""
        t = np.eye(3) if turn is None else turn

        def of(half):
            def sdf(p):
                q = np.abs(p @ t) - (half - edge)
                return np.sqrt((np.maximum(q, 0) ** 2).sum(-1)) + np.minimum(q.max(-1), 0) - edge
            return sdf
        half = np.array(size, float) / 2
        reach = float(np.linalg.norm(half))
        k.setdefault("steps", 64)
        if wall:
            outer, inner = of(half), of(half - wall)
            self.put(c, reach, lambda p: np.maximum(outer(p), -inner(p)), mu, **k)
        else:
            self.put(c, reach, of(half), mu, **k)

    def rod(self, a, b, ra, mu, rb=None, wall=None, **k):
        """A rod with round ends, thinner or thicker towards b."""
        self.turned([(0, ra), (1, ra if rb is None else rb)], a, b, mu, wall=wall, caps=True, **k)

    def turned(self, outline, a, b, mu, wall=None, caps=False, flat=1.0, side=None, **k):
        """Something turned on a lathe between a and b: [(share of the way, radius), ...].
        `flat` squeezes it along `side`."""
        a, b = np.array(a, float), np.array(b, float)
        length = np.linalg.norm(b - a)
        axis = (b - a) / max(length, 1e-6)
        ts, rs = np.array([q[0] for q in outline]), np.array([q[1] for q in outline])
        fine = np.linspace(0, 1, 160)
        radius = PchipInterpolator(ts, rs)(fine) if len(ts) > 4 else np.interp(fine, ts, rs)
        slope = np.gradient(radius, max(length, 1e-6) / 159)
        s = np.array([0, 0, 1.0]) if side is None else np.array(side, float)

        def sdf(p):
            along = p @ axis + length / 2
            off = p - (p @ axis)[..., None] * axis
            if flat != 1.0:
                off = off + (off @ s)[..., None] * s * (1 / flat - 1)
            out = np.sqrt((off ** 2).sum(-1))
            f = np.clip(along / length, 0, 1) * 159
            r = np.interp(f, np.arange(160), radius)
            lean = 1 / np.sqrt(1 + np.interp(f, np.arange(160), slope) ** 2)
            body = (out - r) * lean
            over = np.maximum(-along, along - length)
            if wall:
                body = np.maximum(body, (r - wall - out) * lean)
            if caps and not wall:
                return np.where(over > 0, np.sqrt(out ** 2 + np.maximum(over, 0) ** 2) - r, body)
            return np.maximum(body, over)
        reach = float(np.hypot(length / 2 + (rs.max() if caps else 0), rs.max()))
        self.put((a + b) / 2, reach, sdf, mu, **k)

    def ring(self, c, big, small, mu, turn=None, **k):
        t = np.eye(3) if turn is None else turn

        def sdf(p):
            q = p @ t
            return np.sqrt((np.sqrt(q[..., 0] ** 2 + q[..., 1] ** 2) - big) ** 2 + q[..., 2] ** 2) - small
        k.setdefault("steps", max(48, int((big + small) / small * 5)))
        k["steps"] = min(k["steps"], 220)
        self.put(c, big + small, sdf, mu, **k)

    def disc(self, c, r, thick, mu, turn=None, hole=0.0, teeth=0, **k):
        """A wheel or a gear, its axle along z before `turn`."""
        t = np.eye(3) if turn is None else turn

        def sdf(p):
            q = p @ t
            out = np.sqrt(q[..., 0] ** 2 + q[..., 1] ** 2)
            rim = r
            if teeth:
                rim = r - r * 1.2 / teeth * (np.sin(np.arctan2(q[..., 1], q[..., 0]) * teeth) > 0)
            return np.maximum(np.maximum(out - rim, np.abs(q[..., 2]) - thick / 2), hole - out)
        k.setdefault("steps", 72)
        self.put(c, float(np.hypot(r, thick / 2)), sdf, mu, **k)

    def flesh(self, balls, blend, mu, **k):
        """Soft tissue: rods [(a, b, ra, rb, flat), ...] melted together."""
        a = np.array([q[0] for q in balls], float)
        b = np.array([q[1] for q in balls], float)
        c = (np.minimum(a, b).min(0) + np.maximum(a, b).max(0)) / 2
        reach = max(float(np.linalg.norm(q - c)) + max(r[2], r[3]) for i, r in enumerate(balls) for q in (a[i], b[i]))

        def sdf(p):
            acc = None
            for i, (_, _, ra, rb, flat) in enumerate(balls):
                pa, ba = p - (a[i] - c), b[i] - a[i]
                h = np.clip((pa @ ba) / max(ba @ ba, 1e-6), 0, 1)
                q = pa - h[..., None] * ba
                q = q * np.array([1, 1, 1 / flat])
                d = np.sqrt((q ** 2).sum(-1)) - (ra + (rb - ra) * h)
                if acc is None:
                    acc = d
                else:
                    g = np.maximum(blend - np.abs(acc - d), 0) / blend
                    acc = np.minimum(acc, d) - g * g * blend / 4
            return acc
        self.put(c, reach, sdf, mu, **k)

    # Thin things ----------------------------------------------------------------
    def spot(self, p):
        """Where a point lands on the film, in pixels, and how much it is enlarged."""
        p = self.turn @ (np.array(p, float) - self.about) + self.about
        m = 1 / (1 - p[2] / self.eye[2])
        q = self.eye[:2] + (p[:2] - self.eye[:2]) * m
        return (q[0] - self.shift[0]) / self.cm + self.w / 2, self.h / 2 - (q[1] - self.shift[1]) / self.cm, m

    def wire(self, path, r, mu, closed=False, smooth=False):
        """A bent wire or tube, solid."""
        if smooth:
            q = np.array(path, float)
            path = [tuple(e) for e in PchipInterpolator(np.arange(len(q)), q)(np.linspace(0, len(q) - 1, len(q) * 9))]
        pts = [self.spot(p) for p in path]
        if closed:
            pts.append(pts[0])
        got = np.zeros((self.h, self.w), np.float32)
        yy, xx = None, None
        for (x0, y0, m0), (x1, y1, m1), p0, p1 in zip(pts, pts[1:], path, list(path[1:]) + [path[0]]):
            rp = r * (m0 + m1) / 2 / self.cm
            pad = rp + 2
            i0, i1 = int(max(0, min(x0, x1) - pad)), int(min(self.w, max(x0, x1) + pad + 1))
            j0, j1 = int(max(0, min(y0, y1) - pad)), int(min(self.h, max(y0, y1) + pad + 1))
            if i1 <= i0 or j1 <= j0:
                continue
            yy, xx = np.mgrid[j0:j1, i0:i1]
            dx, dy = x1 - x0, y1 - y0
            n = dx * dx + dy * dy
            h = np.clip(((xx + .5 - x0) * dx + (yy + .5 - y0) * dy) / max(n, 1e-6), 0, 1)
            d2 = (xx + .5 - x0 - h * dx) ** 2 + (yy + .5 - y0 - h * dy) ** 2
            real = float(np.linalg.norm(np.array(p1, float) - np.array(p0, float)))
            slant = min(4.0, max(1.0, real / max(self.cm * math.sqrt(n), 1e-3)))
            wide = max(rp, .7)
            thick = 2 * np.sqrt(np.maximum(wide * wide - d2, 0)) * self.cm * slant * (rp / wide) ** 2
            got[j0:j1, i0:i1] = np.maximum(got[j0:j1, i0:i1], thick)
        self.tau += gaussian_filter(got, .5) * mu

    def spring(self, a, b, r, turns, wire, mu, start=0.0):
        a, b = np.array(a, float), np.array(b, float)
        axis = (b - a) / np.linalg.norm(b - a)
        u = np.cross(axis, [0, 0, 1.0] if abs(axis[2]) < .9 else [1.0, 0, 0])
        u /= np.linalg.norm(u)
        v = np.cross(axis, u)
        n = int(turns * 20)
        rs = r if callable(r) else (lambda t: r)
        self.wire([a + (b - a) * t + rs(t) * (u * math.cos(start + t * turns * 2 * math.pi) + v * math.sin(start + t * turns * 2 * math.pi)) for t in np.linspace(0, 1, n)], wire, mu)

    def spiral(self, c, r0, r1, turns, wire, mu, turn=None):
        t = np.eye(3) if turn is None else turn
        n = int(turns * 30)
        self.wire([np.array(c, float) + t @ np.array([(r0 + (r1 - r0) * q) * math.cos(q * turns * 2 * math.pi), (r0 + (r1 - r0) * q) * math.sin(q * turns * 2 * math.pi), 0]) for q in np.linspace(0, 1, n)], wire, mu)

    def cut(self, outline, z, thick, mu, bevel=0.0, holes=(), mottle=None):
        """A flat shape lying parallel to the film, `thick` deep, thinner towards its edge
        over `bevel` cm. Outlines are lists of (x, y)."""
        s = 3
        img = Image.new("L", (self.w * s, self.h * s))
        pen = ImageDraw.Draw(img)

        def flat(pts):
            return [(q[0] * s, q[1] * s) for q in (self.spot((x, y, z)) for x, y in pts)]
        pen.polygon(flat(outline), fill=255)
        for hole in holes:
            pen.polygon(flat(hole), fill=0)
        got = np.asarray(img.resize((self.w, self.h), Image.Resampling.BOX), np.float32) / 255
        if bevel:
            deep = distance_transform_edt(got > .5) * self.cm / bevel
            q = np.clip(deep, 0, 1)
            got = np.minimum(got, np.sqrt(np.clip(1 - (1 - q) ** 2, 0, 1)) + .05 * got)
        if mottle:
            got = got * (1 + mottle[0] * lumps(got.shape, mottle[1] / self.cm))
        self.tau += got * thick * mu

    def words(self, text, x, y, high, mu=1.6, font="typed", turn=0, z=0, center=True):
        """Lead letters. x, y and `high` in cm."""
        cx, cy, m = self.spot((x, y, z))
        f = ImageFont.truetype(str(ROOT / f"art/fonts/{font}.ttf"), max(6, int(high / self.cm * m * 3)))
        box = f.getbbox(text)
        img = Image.new("L", (box[2] + 12, box[3] + 12))
        ImageDraw.Draw(img).text((6, 6), text, 255, f)
        img = img.rotate(turn, expand=True, resample=Image.Resampling.BICUBIC)
        img = img.resize((max(1, img.width // 3), max(1, img.height // 3)), Image.Resampling.BOX)
        sheet = Image.new("L", (self.w, self.h))
        sheet.paste(img, (int(cx - (img.width / 2 if center else 0)), int(cy - img.height / 2)))
        self.tau += np.asarray(sheet, np.float32) / 255 * mu

    # Making the film --------------------------------------------------------------
    def suit(self):
        """Walter turns the kilovolts down for a feather, so that it shows as well as a flat iron."""
        if not self.suited:
            self.suited = True
            there = self.tau[self.tau > .04]
            if there.size:
                self.tau *= min(9, max(1, 1.75 / float(np.percentile(there, 86))))

    def marks(self, name, side="R", at=None):
        """The lead side marker and the name strip every film has."""
        self.suit()
        self.shift, self.turn, kept = (0, 0), np.eye(3), (self.shift, self.turn)
        wide = self.w * self.cm
        high = self.h * self.cm
        self.words(side, wide * .42 * (1 if at is None else at), high * .40, wide * .06, 2.6, "bold")
        u = wide / 100
        x0, y0 = -wide / 2 + 3 * u, -high / 2 + 4 * u
        # Lead letters on a little plate that shields everything else.
        i0, i1, j0, j1 = int(.03 * self.w), int((.03 + .0146 * (len(name) + 16) + .035) * self.w), int(self.h - 10.6 / 100 * self.w), int(self.h - 4 / 100 * self.w)
        self.tau[j0:j1, i0:i1] = 2.7
        self.words("HALE MEMORIAL  " + name, x0 + 2 * u, y0 + 3.6 * u, 2.7 * u, -2.0, "typed", center=False)
        self.shift, self.turn = kept

    def finish(self, blur=.55, scatter=.05, grain=1.0):
        self.suit()
        light = np.exp(-np.clip(self.tau, 0, 12))
        light = gaussian_filter(light, blur)
        small = zoom(light, .125, order=1)
        haze = zoom(gaussian_filter(small, 7, mode="nearest"), (self.h / small.shape[0], self.w / small.shape[1]), order=1)[: self.h, : self.w]
        light = light * (1 - scatter) + haze * scatter
        noise = gaussian_filter(dice.normal(size=light.shape), .6) * 2
        light = light * (1 + .014 * grain * noise) + .0012 * grain * noise
        return -np.log(np.clip(light, math.exp(-DEEPEST), 1))


def pack(tau):
    """Optical depth as gray, with more steps for the thin parts."""
    return Image.fromarray((np.sqrt(np.clip(tau / DEEPEST, 0, 1)) * 255 + dice.uniform(0, 1, tau.shape)).clip(0, 255).astype(np.uint8))


def show(tau, stops=0.0, contrast=1.0):
    """What the film looks like on a light box, the same sum as the shader's."""
    x = stops * .69 - tau * contrast
    density = 2.6 / (1 + np.exp(-1.35 * (x + 1.15)))
    light = 10 ** -density
    tone = np.stack([light * .90, light * .97, light * 1.06], -1).clip(0, 1)
    return Image.fromarray((np.where(tone < .0031308, tone * 12.92, 1.055 * tone ** (1 / 2.4) - .055) * 255).astype(np.uint8))
