"""Pens and paper for tools/assets/pier_story.py: flat shapes in a few printed colors, and sixty years of weather."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art"
CREAM, CORAL, TEAL, NAVY = "#ecdfbf", "#c4573f", "#2f7d79", "#1f3352"
GOLD, SAND, SKY, ROSE, INK = "#dda747", "#d8b384", "#9ec6bd", "#e39c80", "#1e1a1c"
RUST, PALE, MIST, SEA = "#8d3b2a", "#f5ecd2", "#c9d9cc", "#4f9b94"


def font(face, size):
    return ImageFont.truetype(str(ART / f"fonts/{face}.ttf"), max(int(size), 1))


def rgb(code):
    return tuple(int(code[i:i + 2], 16) for i in (1, 3, 5))


def mixed(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(rgb(a) if isinstance(a, str) else a, rgb(b) if isinstance(b, str) else b))


def curve(points, closed=True, steps=8):
    """A smooth line through these points."""
    n = len(points)
    out = []
    for i in range(n if closed else n - 1):
        p = [np.array(points[(i + k) % n if closed else min(max(i + k, 0), n - 1)], float) for k in (-1, 0, 1, 2)]
        for s in range(steps):
            t = s / steps
            out.append(tuple(0.5 * (2 * p[1] + (p[2] - p[0]) * t + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * t * t + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * t ** 3)))
    if not closed:
        out.append(tuple(points[-1]))
    return out


class Sheet:
    """A drawing with its own units, made at twice its size."""
    S = 2

    def __init__(self, w, h, back, scale=2):
        self.S, self.w, self.h = scale, w, h
        self.image = Image.new("RGB", (w * self.S, h * self.S), back)
        self.pen = ImageDraw.Draw(self.image)
        self.frame = [(1, 0, 0), (0, 1, 0)] # Where drawing goes: x and y as (a, b, c).

    def at(self, x=0, y=0, size=1.0, turn=0.0, flip=False):
        """Everything after this is drawn from here, turned and scaled. at() goes back."""
        c, s = math.cos(math.radians(turn)) * size, math.sin(math.radians(turn)) * size
        f = -1 if flip else 1
        self.frame = [(c * f, -s, x), (s * f, c, y)]
        return self

    def to(self, points):
        (a, b, c), (d, e, f) = self.frame
        return [((a * x + b * y + c) * self.S, (d * x + e * y + f) * self.S) for x, y in points]

    def size(self):
        return math.hypot(self.frame[0][0], self.frame[1][0])

    def poly(self, points, color):
        self.pen.polygon(self.to(points), fill=color)

    def blob(self, points, color, steps=8):
        self.poly(curve(points, True, steps), color)

    def oval(self, x, y, rx, ry, color, turn=0, a0=0, a1=360):
        n = 60
        c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        points = [] if a1 - a0 >= 360 else [(x, y)]
        for i in range(n + 1):
            a = math.radians(a0 + (a1 - a0) * i / n)
            u, v = math.cos(a) * rx, math.sin(a) * ry
            points.append((x + u * c - v * s, y + u * s + v * c))
        self.poly(points, color)

    def disc(self, x, y, r, color):
        self.oval(x, y, r, r, color)

    def box(self, x0, y0, x1, y1, color):
        self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], color)

    def line(self, points, wide, color, smooth=False, taper=None):
        if smooth:
            points = curve(points, False)
        p = [np.array(q, float) for q in points]
        n = len(p)
        left, right = [], []
        for i in range(n):
            along = p[min(i + 1, n - 1)] - p[max(i - 1, 0)]
            along /= np.hypot(*along) + 1e-9
            w = wide / 2 if taper is None else (wide + (taper - wide) * i / (n - 1)) / 2
            left.append(tuple(p[i] + np.array([-along[1], along[0]]) * w))
            right.append(tuple(p[i] - np.array([-along[1], along[0]]) * w))
        self.poly(left + right[::-1], color)
        for q, w in ((p[0], wide), (p[-1], wide if taper is None else taper)):
            self.disc(q[0], q[1], w / 2, color)

    def ring(self, x, y, r, wide, color):
        self.line([(x + math.cos(math.tau * i / 90) * r, y + math.sin(math.tau * i / 90) * r) for i in range(91)], wide, color)

    def star(self, x, y, r, color, points=5, inner=0.42, turn=0.0):
        self.poly([(x + math.sin(math.pi * i / points + turn) * r * (1 if i % 2 == 0 else inner), y - math.cos(math.pi * i / points + turn) * r * (1 if i % 2 == 0 else inner)) for i in range(points * 2)], color)

    def rays(self, x, y, color, count=18, far=900, turn=0.0):
        for i in range(count):
            a, w = math.tau * i / count + turn, math.pi / count / 1.0
            self.poly([(x, y), (x + math.cos(a) * far, y + math.sin(a) * far), (x + math.cos(a + w) * far, y + math.sin(a + w) * far)], color)

    def fade(self, y0, y1, *colors):
        """Bands of color blended down the page."""
        for y in range(int(y0 * self.S), int(y1 * self.S) + 1):
            t = (y / self.S - y0) / (y1 - y0) * (len(colors) - 1)
            i = min(int(t), len(colors) - 2)
            self.pen.line([(0, y), (self.w * self.S, y)], fill=mixed(colors[i], colors[i + 1], min(max(t - i, 0), 1)))

    def waves(self, y, color, high=9, long=52, shift=0, down=None):
        """Scallops of water from y to the foot of the sheet."""
        points = []
        for x in range(-long, self.w + long, 4):
            points.append((x, y - abs(math.sin(math.pi * (x + shift) / long)) * high))
        self.poly(points + [(self.w + long, down or self.h), (-long, down or self.h)], color)

    def cloud(self, x, y, size, color, seed=0):
        dice = np.random.default_rng(seed)
        lumps = [(-1.5, 0.05, 0.42), (-0.9, -0.22, 0.6), (-0.1, -0.42, 0.78), (0.75, -0.2, 0.62), (1.45, 0.05, 0.42)]
        for a, b, r in lumps:
            r *= dice.uniform(0.9, 1.1)
            self.oval(x + a * size, y + b * size, r * size, r * size * 0.92, color)
        self.oval(x, y + 0.2 * size, size * 1.9, size * 0.36, color)

    def city(self, y, color, seed=1, high=90, windows=None):
        """The roofs of a city below."""
        dice = np.random.default_rng(seed)
        x = -10
        while x < self.w:
            wide, tall = dice.uniform(16, 44), dice.uniform(0.25, 1) * high
            self.box(x, y - tall, x + wide, self.h, color)
            if dice.random() < 0.4:
                self.box(x + wide * 0.3, y - tall - 10, x + wide * 0.7, y - tall, color)
                self.line([(x + wide / 2, y - tall - 26), (x + wide / 2, y - tall)], 2, color)
            if windows:
                for wx in np.arange(x + 5, x + wide - 5, 8):
                    for wy in np.arange(y - tall + 8, y + 40, 11):
                        if dice.random() < 0.35:
                            self.box(wx, wy, wx + 3.5, wy + 5.5, windows)
            x += wide + dice.uniform(-1, 3)

    def length(self, text, face, size, spread=0.0):
        return font(face, size * 4).getlength(text) / 4 + spread * size * (len(text) - 1)

    def words(self, text, x, y, wide, color, face="sign", most=200, shade=None, turn=0.0, spread=0.0, bend=0.0):
        """One line centered on x, y, as large as `wide` allows. `bend` arches it, in units at the middle."""
        size = min(most, most * wide / max(self.length(text, face, most, spread), 1))
        S = self.S
        real = font(face, size * S * self.size())
        layer = Image.new("L", self.image.size)
        if bend == 0 and spread == 0:
            px, py = self.to([(x, y)])[0]
            ImageDraw.Draw(layer).text((px, py), text, 255, real, anchor="mm")
            if turn:
                layer = layer.rotate(-turn, Image.BICUBIC, center=(px, py))
        else:
            total = self.length(text, face, size, spread)
            pen = -total / 2
            for letter in text:
                own = font(face, size * 4).getlength(letter) / 4
                mid = pen + own / 2
                t = mid / (wide / 2)
                rise, tilt = bend * (1 - t * t), math.degrees(math.atan(2 * bend * t / (wide / 2)))
                px, py = self.to([(x + mid, y - rise)])[0]
                tile = Image.new("L", (int(size * S * 3), int(size * S * 3)))
                ImageDraw.Draw(tile).text((tile.width / 2, tile.height / 2), letter, 255, real, anchor="mm")
                tile = tile.rotate(-tilt - turn, Image.BICUBIC)
                layer.paste(ImageChops.lighter(layer.crop((int(px - tile.width / 2), int(py - tile.height / 2), int(px - tile.width / 2) + tile.width, int(py - tile.height / 2) + tile.height)), tile),
                            (int(px - tile.width / 2), int(py - tile.height / 2)))
                pen += own + spread * size
        if shade:
            off = max(int(size * S * 0.05), 1)
            for k in range(off):
                self.image.paste(Image.new("RGB", layer.size, shade), (0, 0), ImageChops.offset(layer, k + 1, k + 1))
        self.image.paste(Image.new("RGB", layer.size, color), (0, 0), layer)
        self.pen = ImageDraw.Draw(self.image)
        return size

    def border(self, color=CREAM, wide=20, line=None):
        S, w, h = self.S, self.w, self.h
        for box in ((0, 0, w, wide), (0, h - wide, w, h), (0, 0, wide, h), (w - wide, 0, w, h)):
            self.pen.rectangle([v * S for v in box], fill=color)
        if line:
            self.pen.rectangle([(wide + 5) * S, (wide + 5) * S, (w - wide - 5) * S, (h - wide - 5) * S], outline=line, width=2 * S)

    def small(self):
        return self.image.resize((self.w, self.h), Image.LANCZOS)


def soft(w, h, across, down, dice):
    """Soft noise from 0 to 1."""
    small = Image.fromarray((dice.random((down + 1, across + 1)) * 255).astype(np.uint8))
    return np.asarray(small.resize((w, h), Image.BICUBIC), np.float32) / 255


def weather(picture, seed, wear=1.0, torn=True, fold=True, paper="#d9c69c"):
    """Fades a print, stains it with rain, folds it and tears its corners off. Returns it with alpha."""
    dice = np.random.default_rng(seed)
    w, h = picture.size
    x = np.asarray(picture, np.float32) / 255
    sheet = np.array(rgb(paper), np.float32) / 255
    ink = 0.10 + 0.07 * wear
    x = x * (1 - ink) + sheet * ink # The colors have gone to the paper's.
    light = x.mean(-1, keepdims=True)
    x = light + (x - light) * (1 - 0.16 * wear)
    x *= (0.955 + 0.06 * soft(w, h, w // 3, h // 3, dice) + 0.02 * soft(w, h, w, h, dice))[..., None]
    # Ink that rubbed off, in flecks.
    flecks = np.clip((soft(w, h, w // 5, h // 5, dice) * 0.6 + soft(w, h, w // 28, h // 28, dice) * 0.55 - 0.86 + 0.05 * wear) * 9, 0, 1)
    x = x * (1 - 0.6 * flecks[..., None]) + sheet * 0.6 * flecks[..., None]
    # Water came down from above, and each tide dried with a brown edge.
    y = np.linspace(0, 1, h)[:, None]
    for k in range(int(1 + 1.6 * wear)):
        reach = soft(w, 1, 5, 1, dice)[:1] * 0.26 + soft(w, 1, 26, 1, dice)[:1] * 0.05 + dice.uniform(-0.1, 0.34)
        if dice.random() < 0.35: # Damp from below.
            edge = (1 - y) - reach * 0.6
        else:
            edge = y - reach
        x *= (1 - 0.12 * np.clip(-edge * 60, 0, 1) * np.array([0.6, 0.85, 1.3])).astype(np.float32) if edge.ndim == 3 else 1 - (np.clip(-edge * 60, 0, 1) * 0.1)[..., None] * np.array([0.6, 0.9, 1.4], np.float32)
        x *= 1 - (np.exp(-((edge + 0.004) / 0.006) ** 2) * 0.34)[..., None] * np.array([0.55, 0.9, 1.3], np.float32)
    streak = np.clip(soft(w, h, w // 14, 3, dice) - 0.7, 0, 1) * 0.6 * wear
    x *= 1 - streak[..., None] * np.array([0.5, 0.7, 1.0], np.float32)
    if fold: # Kept folded in four before it was hung.
        for axis, at in ((0, h // 2 + int(dice.integers(-4, 5))), (1, w // 2 + int(dice.integers(-4, 5)))):
            line = np.exp(-((np.arange(h if axis == 0 else w) - at) / 1.5) ** 2)
            crease = line[:, None] if axis == 0 else line[None, :]
            crease = crease * (0.45 + 0.55 * soft(w, h, 40, 40, dice))
            x = x * (1 - 0.5 * crease[..., None]) + sheet * 1.08 * 0.5 * crease[..., None]
    # Browned toward the edges.
    X, Y = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    side = np.minimum(np.minimum(X * w, (1 - X) * w), np.minimum(Y * h, (1 - Y) * h))
    x *= 1 - (np.exp(-side / 14) * 0.24)[..., None] * np.array([0.6, 0.9, 1.3], np.float32)
    alpha = np.ones((h, w), np.float32)
    rough = (soft(w, h, w // 10, h // 10, dice) * 0.6 + soft(w, h, w // 3, h // 3, dice) * 0.4)
    alpha *= side > rough * 5 - 1.2
    if torn:
        gone = np.full((h, w), 99.0, np.float32)
        for corner in range(4):
            if dice.random() < 0.38 * wear:
                cx, cy = (corner % 2) * w, (corner // 2) * h
                long, way = dice.uniform(30, 105) * wear, dice.uniform(0.5, 1.9)
                gone = np.minimum(gone, np.abs(np.arange(w)[None, :] - cx) * way + np.abs(np.arange(h)[:, None] - cy) / way - long)
        if dice.random() < 0.5 * wear: # A rip from one side.
            at, deep = dice.uniform(0.2, 0.8) * h, dice.uniform(30, 90)
            from_side = np.arange(w)[None, :] if dice.random() < 0.5 else w - np.arange(w)[None, :]
            gone = np.minimum(gone, np.abs(np.arange(h)[:, None] - at + from_side * 0.35) * 5 - (deep - from_side) * 0.32 + 2)
        gone = gone + (rough - 0.5) * 22
        white = np.clip(1 - gone / 5, 0, 1)[..., None] # Bare paper along the tear.
        x = x * (1 - white * 0.8) + sheet * 1.12 * white * 0.8
        alpha *= gone > 0
    out = np.dstack([np.clip(x, 0, 1), alpha])
    return Image.fromarray((out * 255).astype(np.uint8), "RGBA")
