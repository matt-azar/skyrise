#!/usr/bin/env python3
"""Makes the landing pads, and the pictures on the lander's instruments and panels.

  tools/assets/moon_lander.py          Everything
  tools/assets/moon_lander.py model    Only art/models/moon_lander/pads.glb

Katydid herself is made by tools/moon/models/lander.py.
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


def models():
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
    # The eight lamps are in tools/moon/models/outside_things.py, and lander_pad.gd puts them up.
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




def panels():
    """What is printed on the panels inside: the breakers on both walls above, the two consoles below."""
    n = 1024
    im = Image.new("RGB", (n, n), "#5b655f")
    d = ImageDraw.Draw(im)
    ink, faint = "#e4e3d6", "#a4ada2"
    title, small, tiny = font("sign", 15), font("sign", 12), font("sign", 10)
    def group(x0, x1, y, words):
        """A title with a line that reaches to both ends of what it is about."""
        wide = d.textlength(words, font=title)
        mid = (x0 + x1) / 2
        d.text((mid, y), words, font=title, fill=ink, anchor="mm")
        for a, b in ((x0, mid - wide / 2 - 6), (mid + wide / 2 + 6, x1)):
            if b > a: d.line([a, y, b, y], fill=faint, width=2)
        for x in (x0, x1): d.line([x, y, x, y + 7], fill=faint, width=2)
    # The breakers: the places are those of cabin() in tools/moon/models/lander.py.
    left, top, wide, tall = 0, n * 0.01, n * 0.69, n * 0.49
    rows = [("ENGINE", "TANKS", "VALVES"), ("RADIO", "RADAR", "COMPUTER"), ("FANS", "OXYGEN", "WATER"), ("HEATERS", "LIGHTS", "DOCKING"), ("JETS A", "JETS B", "GYROS"), ("BATTERY 1", "BATTERY 2", "BUS TIE")]
    for j, names in enumerate(rows):
        y = top + tall * (1 - (0.045 + j * 0.095) / 0.62)
        at = lambda i: left + wide * (0.078 + 0.0767 * i)
        for k, words in enumerate(names): group(at(k * 4) - 15, at(k * 4 + 3) + 15, y - 27, words)
        for i in range(12):
            d.ellipse([at(i) - 14, y - 14, at(i) + 14, y + 14], outline=faint, width=1)
            d.text((at(i), y + 21), str(j * 12 + i + 1), font=tiny, fill=ink, anchor="mm")
    d.rectangle([4, top + 4, wide - 5, top + tall - 5], outline=faint, width=2)
    # The consoles: two rows of switches, with three knobs in the middle of the upper one.
    for which, bottom, upper, lower in ((1, 0.25, ("LAMPS", "PANEL LIGHTS", "RADIO"), ("LANDING LIGHT", "CABIN FAN", "SUIT PUMP")), (0, 0.0, ("CAMERA", "VOLUME", "ANTENNA"), ("DUST FILTER", "CABIN HEAT", "WATER PUMP"))):
        x0, y1, w, h = 0, n * (1 - bottom), n * 0.713, n * 0.24
        px = w / 0.844
        for j, names in enumerate((lower, upper)):
            y = y1 - h / 2 - (-0.062 + j * 0.124) * px
            at = lambda i: x0 + w / 2 + (-0.36 + i * 0.09) * px
            for k, words in enumerate(names): group(at(k * 3) - 22, at(k * 3 + 2) + 22, y - 38, words)
            for i in range(9):
                if j == 1 and 3 <= i <= 5:
                    for t in range(11):
                        a = math.radians(-140 + 28 * t)
                        d.line([(at(i) + math.sin(a) * v, y - math.cos(a) * v) for v in (22, 27)], fill=ink, width=2)
                    continue
                d.text((at(i), y - 24), "ON", font=small, fill=ink, anchor="mm"); d.text((at(i), y + 25), "OFF", font=small, fill=ink, anchor="mm")
        d.rectangle([4, y1 - h + 4, w - 5, y1 - 5], outline=faint, width=2)
    im.save(ART / "panels.png", optimize=True)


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
    jobs = dict(model=models, panels=panels, crinkle=crinkle, tapes=tapes, attitude=attitude, dials=dials, streaks=streaks)
    for name in sys.argv[1:] or jobs:
        jobs[name]()
