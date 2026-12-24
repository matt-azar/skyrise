"""Draws the record sleeves, posters, prints and backdrops for the west side of level 16.

  python tools/mall/west16_art.py

Everything is drawn from shapes and the fonts in art/fonts.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/mall_west16"
OUT.mkdir(parents=True, exist_ok=True)
PLUM, PINK, NEON, CORAL, CREAM, TEAL, CYAN, AMBER, DARK = "#4a2246", "#d86c9c", "#ff8fc0", "#eaa888", "#f2e2cc", "#1f8a86", "#58e0d8", "#f0b040", "#1d1f24"


def rgb(c):
    return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) if isinstance(c, str) else tuple(c)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(size))


class Page:
    """A picture drawn at twice its size in its own units, then shrunk."""

    def __init__(self, w, h, color=DARK, alpha=False):
        self.w, self.h, self.k = w, h, 2
        self.im = Image.new("RGBA" if alpha else "RGB", (w * 2, h * 2), (0, 0, 0, 0) if alpha else rgb(color))
        self.d = ImageDraw.Draw(self.im)

    def s(self, pts):
        return [tuple(v * 2 for v in p) for p in pts]

    def poly(self, pts, c):
        self.d.polygon(self.s(pts), fill=rgb(c))

    def box(self, x, y, w, h, c, r=0, line=None, wide=0):
        xy = [x * 2, y * 2, (x + w) * 2, (y + h) * 2]
        self.d.rounded_rectangle(xy, r * 2, fill=rgb(c) if c else None, outline=rgb(line) if line else None, width=int(wide * 2))

    def dot(self, x, y, r, c, ry=None, line=None, wide=0):
        ry = ry or r
        self.d.ellipse([(x - r) * 2, (y - ry) * 2, (x + r) * 2, (y + ry) * 2], fill=rgb(c) if c else None, outline=rgb(line) if line else None, width=int(wide * 2))

    def line(self, pts, c, wide):
        self.d.line(self.s(pts), fill=rgb(c), width=max(1, int(wide * 2)), joint="curve")
        if wide > 3:
            for x, y in (pts[0], pts[-1]):
                self.dot(x, y, wide / 2, c)

    def arc(self, x, y, r, a, b, c, wide):
        self.d.arc([(x - r) * 2, (y - r) * 2, (x + r) * 2, (y + r) * 2], a, b, fill=rgb(c), width=int(wide * 2))

    def words(self, text, x, y, size, c, face="bold", anchor="mm", fit=None, space=None, stroke=0, ink=None, turn=0):
        size *= 2
        f = font(face, size)
        if fit:
            while max(self.d.textlength(t, f) for t in text.split("\n")) > fit * 2:
                size *= 0.97
                f = font(face, size)
        k = dict(font=f, fill=rgb(c), align="center" if anchor[0] == "m" else "left", spacing=(space if space is not None else size * 0.1), stroke_width=int(stroke * 2), stroke_fill=rgb(ink) if ink else None)
        if turn:
            layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
            ImageDraw.Draw(layer).text((x * 2, y * 2), text, anchor=anchor, **k)
            layer = layer.rotate(turn, center=(x * 2, y * 2), resample=Image.BICUBIC)
            self.im.paste(layer, (0, 0), layer)
        else:
            self.d.text((x * 2, y * 2), text, anchor=anchor, **k)

    def fade(self, x, y, w, h, stops, across=False):
        n = int((w if across else h) * 2)
        t = np.linspace(0, 1, max(n, 2))
        at = [i / (len(stops) - 1) for i in range(len(stops))]
        row = np.stack([np.interp(t, at, [rgb(c)[k] for c in stops]) for k in range(3)], 1).astype(np.uint8)
        tile = Image.fromarray(row[None] if across else row[:, None]).resize((int(w * 2), int(h * 2)))
        self.im.paste(tile, (int(x * 2), int(y * 2)))

    def glow(self, draw, blur, times=1):
        """Draws on a layer, then adds it and its blur as light."""
        layer = Page(self.w, self.h, "#000000")
        draw(layer)
        soft = layer.im.filter(ImageFilter.GaussianBlur(blur * 2))
        for _ in range(times):
            self.im.paste(ImageChops.screen(self.im.convert("RGB"), soft))
        self.im.paste(ImageChops.screen(self.im.convert("RGB"), layer.im))
        self.d = ImageDraw.Draw(self.im)

    def done(self, worn=0.0, seed=1):
        im = self.im.resize((self.w, self.h), Image.LANCZOS)
        if worn:
            g = np.random.default_rng(seed)
            a = np.asarray(im.convert("RGB")).astype(float)
            a += g.normal(0, 255 * 0.018 * worn, a.shape[:2])[..., None]
            im = Image.fromarray(a.clip(0, 255).astype(np.uint8))
        return im


def star(x, y, r, n=5, inner=0.45, turn=-90):
    return [(x + math.cos(math.radians(turn + i * 180 / n)) * r * (1 if i % 2 == 0 else inner), y + math.sin(math.radians(turn + i * 180 / n)) * r * (1 if i % 2 == 0 else inner)) for i in range(n * 2)]


def squiggle(x, y, w, amp, n, steps=60):
    return [(x + w * i / steps, y + math.sin(i / steps * n * math.tau) * amp) for i in range(steps + 1)]


def leaf(p, x, y, long, wide, turn, c, vein):
    a = math.radians(turn)
    pts = []
    for side in (1, -1):
        for i in range(21):
            t = i / 20 if side == 1 else 1 - i / 20
            u, v = t * long, side * math.sin(math.pi * t ** 0.8) * wide
            pts.append((x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a)))
    p.poly(pts, c)
    p.line([(x, y), (x + long * 0.95 * math.cos(a), y + long * 0.95 * math.sin(a))], vein, 1.5)


# --- Record sleeves, 512 across ---

def toll():
    p = Page(512, 512)
    p.fade(0, 0, 512, 300, ["#1a0c38", "#5a1a68", "#e0507a", "#ffb060"])
    for i in range(60):
        r = random.Random(i)
        p.dot(r.random() * 512, r.random() * 130, r.choice([.7, 1, 1.4]), "#fff0e0")
    p.dot(256, 222, 104, "#ffd070")
    for i in range(6):
        p.box(140, 200 + i * 19, 232, 3 + i * 1.8, ["#d0487a", "#d8587a", "#e0687a", "#e8787a", "#f0906a", "#f6a064"][i])
    p.box(0, 300, 512, 212, "#160a2c")
    def grid(q):
        for i in range(-16, 17):
            q.line([(256 + i * 22, 300), (256 + i * 150, 512)], "#d040a0", 1.2)
        for i in range(9):
            y = 300 + 212 * (i / 8.5) ** 2
            q.line([(0, y), (512, y)], "#d040a0", 1.2)
    p.glow(grid, 4)
    p.poly([(236, 300), (276, 300), (400, 512), (112, 512)], "#0c0618")
    for i in range(5):
        y, h = 306 + i * i * 9, 4 + i * 5
        p.poly([(255 - i, y), (257 + i, y), (259 + i * 1.6, y + h), (253 - i * 1.6, y + h)], "#ffd070")
    p.box(150, 262, 212, 14, "#0c0618")
    for x in (156, 214, 284, 344):
        p.box(x, 270, 12, 34, "#0c0618")
    for i, x in enumerate((180, 246, 312)):
        p.words("STOP" if i == 1 else "OPEN", x + 4, 269, 9, "#ff6050" if i == 1 else "#70ffb0", "sign")
    p.glow(lambda q: q.words("PACIFIC\nTOLL PLAZA", 256, 58, 44, "#ff9ad0", "neon", fit=440, space=4), 7, 2)
    p.words("EXACT CHANGE ONLY", 256, 488, 26, "#ffd8a0", "sign")
    return p.done(1)


def door():
    p = Page(512, 512, "#f4c020")
    for i in range(4):
        a = i * 90 + 20
        p.d.pieslice([(256 - 420) * 2, (270 - 420) * 2, (256 + 420) * 2, (270 + 420) * 2], a, a + 45, fill=rgb("#f6d458"))
    p.dot(256, 278, 172, "#141414")
    p.dot(256, 278, 160, "#e8e0d0")
    for i in range(4):
        a = math.radians(i * 90 + 28)
        c, s = math.cos(a), math.sin(a)
        p.poly([(256 - s * 9, 278 + c * 9), (256 + c * 158 - s * 9, 278 + s * 158 + c * 9), (256 + c * 158 + s * 9, 278 + s * 158 - c * 9), (256 + s * 9, 278 - c * 9)], ["#d02828", "#2050c0", "#d02828", "#2050c0"][i])
    p.dot(256, 278, 26, "#141414")
    for i in range(3):
        p.arc(256, 278, 188 + i * 13, 200 + i * 6, 262, "#141414", 7)
        p.arc(256, 278, 188 + i * 13, 20 + i * 6, 82, "#141414", 7)
    p.words("MC REVOLVING DOOR", 260, 54, 74, "#141414", "bold", fit=480)
    p.words("MC REVOLVING DOOR", 256, 50, 74, "#e02a2a", "bold", fit=480, stroke=2, ink="#ffffff")
    p.words("PUSH,", 74, 432, 58, "#2050c0", "bold", turn=12, stroke=3, ink="#ffffff")
    p.words("DON'T PULL", 402, 466, 58, "#2050c0", "bold", turn=8, stroke=3, ink="#ffffff")
    return p.done(1)


def aunt():
    p = Page(512, 512)
    p.fade(0, 0, 512, 512, ["#20304a", "#4a5a7a", "#a0889a", "#d8b0a0"])
    def bolt(q):
        q.poly([(268, 210), (214, 330), (252, 326), (206, 452), (320, 296), (276, 300), (322, 210)], "#fff2b0")
    p.glow(bolt, 16, 2)
    for x, y, r in ((150, 190, 62), (222, 156, 78), (306, 158, 74), (374, 196, 56), (262, 206, 70), (196, 214, 52), (330, 214, 54)):
        p.dot(x + 4, y + 8, r, "#584a66")
    for x, y, r in ((150, 186, 60), (222, 150, 76), (306, 152, 72), (374, 190, 54), (262, 196, 66)):
        p.dot(x, y, r, "#e8dce4")
    for x in (206, 306): # Cat-eye glasses on a cloud.
        p.poly([(x - 42, 158), (x + 42, 158), (x + 34, 198), (x, 206), (x - 34, 198)], "#7a1c3c")
        p.dot(x, 180, 25, "#f6e8d0", 17)
        p.dot(x + 4, 182, 7, "#1d1f24")
    p.poly([(164, 158), (148, 140), (190, 156)], "#7a1c3c")
    p.poly([(348, 158), (364, 140), (322, 156)], "#7a1c3c")
    p.line([(244, 170), (268, 170)], "#7a1c3c", 7)
    p.arc(256, 210, 26, 20, 160, "#a83a50", 6)
    p.words("Thunder Aunt", 256, 52, 60, "#fff4e4", "script", fit=460)
    p.words("E V E R Y   W E A T H E R", 256, 484, 26, "#4a2246", "serif_bold")
    return p.done(1)


def mezz():
    p = Page(512, 512)
    p.fade(0, 0, 512, 250, ["#48b8d8", "#a8e4e0", "#fbe6c0"])
    p.dot(396, 96, 40, "#fff6dc")
    for i, (x, w, h) in enumerate(((20, 60, 120), (86, 44, 160), (136, 70, 96), (214, 40, 140), (330, 60, 110), (398, 46, 150), (450, 70, 90))):
        p.box(x, 250 - h, w, h, ["#f0a0b0", "#e8c0c8", "#c8a0d0"][i % 3])
        for a in range(int(w // 13)):
            for b in range(int(h // 16)):
                p.box(x + 5 + a * 13, 256 - h + b * 16, 6, 8, "#fdf0e0" if (a * 7 + b * 3 + i) % 4 else "#70b8c8")
    p.box(0, 250, 512, 262, "#f6dcc4")
    p.poly([(0, 300), (512, 268), (512, 420), (0, 470)], "#38a8c0")
    for i in range(6):
        p.line(squiggle(30 + i * 60, 330 + (i % 3) * 32, 110, 4, 3), "#d8f8f4", 2.5)
    p.poly([(0, 296), (512, 262), (512, 272), (0, 308)], "#ffffff")
    for x, y, h in ((60, 400, 250), (444, 360, 230)): # Palms.
        p.line([(x, y), (x + 6, y - h / 2), (x + 20, y - h)], "#8a5a44", 9)
        for a in (-160, -130, -95, -50, -20, 15, 160, 190):
            leaf(p, x + 20, y - h, 78, 12, a, "#2a9a78", "#1a6a58")
    p.poly([(150, 444), (178, 402), (300, 396), (344, 430), (420, 438), (424, 474), (140, 480)], "#e84860")
    p.poly([(190, 432), (206, 410), (244, 408), (244, 430)], "#d8f4f4")
    p.poly([(252, 430), (252, 408), (294, 406), (320, 428)], "#d8f4f4")
    for x in (196, 370):
        p.dot(x, 476, 24, "#26282e")
        p.dot(x, 476, 11, "#e8e4dc")
    p.box(406, 444, 18, 10, "#fff0b0")
    p.words("Mezzanine Club", 256, 46, 58, "#ffffff", "script", stroke=2, ink="#e04878", fit=480)
    p.words("WEEKEND PARKING", 118, 494, 22, "#d03858", "round")
    return p.done(1)


def alarm():
    p = Page(512, 512, "#f0ece0")
    p.box(0, 0, 256, 256, "#18b0a8")
    p.box(256, 256, 256, 256, "#f04870")
    for i in range(12):
        for j in range(12):
            p.dot(268 + i * 21, 12 + j * 21, 3.4, "#26282e")
    for i in range(9):
        p.poly([(0, 270 + i * 30), (0, 285 + i * 30), (256 - 0, 285 + i * 30 - 0), (256, 270 + i * 30)], "#26282e")
    p.box(0, 256, 60, 256, "#f0ece0")
    p.dot(256, 256, 118, "#ffd23c")
    p.dot(256, 256, 118, None, line="#26282e", wide=8)
    for a in range(0, 360, 30):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        p.line([(256 + c * 92, 256 + s * 92), (256 + c * 106, 256 + s * 106)], "#26282e", 5)
    p.line([(256, 256), (256, 176)], "#26282e", 9)
    p.line([(256, 256), (300, 290)], "#26282e", 9)
    for x in (176, 336):
        p.d.pieslice([(x - 44) * 2, 100 * 2, (x + 44) * 2, 188 * 2], 180 + (-35 if x < 256 else 35), 360 + (-35 if x < 256 else 35), fill=rgb("#26282e"))
    p.words("polite", 40, 64, 84, "#f0ece0", "round", "lm")
    p.words("alarm", 474, 444, 84, "#f0ece0", "round", "rm")
    p.box(286, 474, 226, 26, "#26282e")
    p.words("SORRY, WRONG PARTY", 400, 487, 22, "#ffd23c", "sign")
    return p.done(1)


def fern():
    p = Page(512, 512)
    p.fade(0, 0, 512, 512, ["#dff0d8", "#a8d0b0", "#4a8a78"])
    p.dot(256, 220, 130, "#f4f8e8")
    r = random.Random(4)
    for i in range(26):
        a = -90 + (i - 12.5) * 11 + r.uniform(-5, 5)
        leaf(p, 256 + (i - 12.5) * 5, 470, 190 + 130 * math.cos((i - 12.5) / 9), 24 + r.random() * 10, a, ["#2a6a50", "#3a8a60", "#1f5a50", "#58a070"][i % 4], "#a8d8a8")
    p.poly([(176, 440), (336, 440), (318, 512), (194, 512)], "#c87858")
    p.box(168, 430, 176, 22, "#d88a68", 4)
    p.words("Fern Audley", 256, 46, 40, "#1f4a40", "serif_bold")
    p.words("music for large plants", 256, 82, 26, "#1f4a40", "serif_bold")
    return p.done(1)


def kath():
    p = Page(512, 512)
    p.fade(0, 0, 512, 512, ["#08080c", "#2a0a10", "#8a1c10", "#f07020"])
    for i in range(7): # A nave that is a parking garage.
        s = 1 - i * 0.13
        c = tuple(int(v * (0.25 + i * 0.13)) for v in (120, 46, 30))
        w, top, base = 250 * s, 290 - 200 * s, 300 + 190 * s
        pts = [(256 - w, base)]
        for k in range(21):
            t = k / 20
            x = 256 - w + 2 * w * t
            y = top + abs(1 - 2 * t) ** 1.8 * 190 * s
            pts.append((x, y))
        pts.append((256 + w, base))
        p.poly(pts, c)
    p.poly([(236, 330), (276, 330), (440, 512), (72, 512)], "#180c0c")
    for i in range(5):
        for side in (-1, 1):
            y = 340 + i * i * 8
            p.line([(256 + side * (24 + i * i * 7), y), (256 + side * (60 + i * i * 13), y)], "#f0c040", 2 + i)
    def lights(q):
        for x in (232, 280):
            q.dot(x, 338, 9, "#fff0b0")
    p.glow(lights, 12, 3)
    p.words("Käthedral Parking", 256, 70, 70, "#0a0808", "masthead", fit=490, stroke=5, ink="#f0c878")
    p.words("LEVEL  P4", 256, 474, 48, "#f0c878", "masthead", stroke=3, ink="#0a0808")
    return p.done(1)


def gino():
    p = Page(512, 512, "#ff5a9c")
    p.fade(0, 0, 512, 512, ["#ff78b0", "#ff4a8c", "#b82a90"])
    for i in range(9):
        p.arc(256, 268, 60 + i * 34, 0, 360, "#ff9cc8" if i % 2 else "#ffc0dc", 5)
    p.line(squiggle(-20, 430, 300, 16, 8, 200), "#141018", 10)
    cord = squiggle(-20, 426, 300, 16, 8, 200)
    p.line(cord, "#58e0d8", 5)
    c, s = math.cos(-0.6), math.sin(-0.6)
    def t(x, y):
        return (256 + x * c - y * s, 268 + x * s + y * c)
    p.line([t(-130, 0), t(-60, -34), t(60, -34), t(130, 0)], "#141018", 56)
    p.line([t(-126, -6), t(-60, -38), t(60, -38), t(126, -6)], "#f8f0e8", 40)
    for x in (-134, 134):
        q = [t(x - 48, 0), t(x + 48, 0), t(x + 42, 66), t(x - 42, 66)]
        p.poly(q, "#f8f0e8")
        p.line(q + [q[0]], "#141018", 7)
        for k in range(3):
            p.dot(*t(x - 18 + k * 18, 52), 4.5, "#141018")
    p.words("Gino Telefono", 256, 60, 66, "#fff8e0", "script", stroke=3, ink="#701850", fit=470)
    p.words("PRONTO", 380, 456, 74, "#ffe040", "bold", stroke=3, ink="#701850")
    p.words("12-INCH  HANGUP  MIX", 380, 498, 20, "#ffffff", "sign")
    return p.done(1)


def five():
    p = Page(512, 512, "#e8b07c")
    p.box(24, 24, 464, 464, "#f6e4c4", 10)
    p.box(24, 330, 464, 158, "#4a2246", 10)
    p.box(24, 330, 464, 30, "#4a2246")
    for i in range(5):
        p.dot(256, 356, 150 - i * 24, ["#1f8a86", "#f2e2cc", "#eaa888", "#58c0b8", "#f6f0e0"][i], 34 - i * 6)
    for a in range(-6, 7):
        pts = [(256 + a * 11 * t, 340 - 190 * (4 * t * (1 - t)) ** 0.8 * (1 - abs(a) * 0.075)) for t in [k / 24 for k in range(25)]]
        p.line(pts, "#58c0d8", 3)
    for i, x in enumerate((90, 160, 256, 352, 422)): # Five trays, no players.
        p.box(x - 30, 414, 60, 8, "#d86c9c", 3)
        p.box(x - 5, 386, 13, 28, ["#f0b040", "#e8604a", "#58e0d8", "#f0b040", "#e8604a"][i], 2)
        p.line([(x + 1, 386), (x + 6, 368)], "#f2e2cc", 2.5)
        p.words(["SAX", "KEYS", "VIBES", "BASS", "FRIES"][i], x, 440, 18, "#f2e2cc", "sign")
    p.words("The Food Court Five", 256, 66, 44, "#a83a50", "script")
    p.words("LIVE AT THE FOUNTAIN", 256, 108, 28, "#4a2246", "deco")
    return p.done(1.6)


def leak():
    p = Page(512, 512, "#d89a30")
    for i in range(9):
        p.dot(256, 372, 300 - i * 32, ["#1f5a48", "#d89a30", "#b83a28"][i % 3], (300 - i * 32) * 0.38)
    p.box(210, 0, 46, 96, "#5a5048")
    p.box(200, 82, 112, 34, "#6a6058", 10)
    p.box(286, 100, 36, 44, "#6a6058", 6)
    p.box(280, 140, 48, 12, "#4a423c", 4)
    p.poly([(304, 176), (280, 236), (328, 236)], "#f6e8c8")
    p.dot(304, 242, 26, "#f6e8c8")
    p.dot(296, 246, 8, "#ffffff")
    p.words("SLOW\nLEAK", 100, 214, 78, "#2a1c14", "round", space=8)
    p.words("BASEMENT DUB", 256, 474, 54, "#f6e8c8", "bold", stroke=3, ink="#2a1c14")
    return p.done(1.6)


def speak():
    p = Page(512, 512, "#f0e8d8")
    p.box(0, 0, 512, 128, "#1f5a7a")
    p.words("SPEAK ELEVATOR", 256, 50, 66, "#f0e8d8", "bold", fit=460)
    p.words("in 14 easy lessons", 256, 100, 32, "#f0b040", "serif_bold")
    p.box(142, 158, 228, 354, "#a8a49c")
    p.box(154, 172, 98, 340, "#d0ccc4")
    p.box(260, 172, 98, 340, "#d0ccc4")
    p.box(252, 172, 8, 340, "#26282e")
    p.poly([(384, 240), (400, 214), (416, 240)], "#d04030")
    p.poly([(384, 256), (400, 282), (416, 256)], "#26282e")
    p.poly([(148, 214), (52, 214), (52, 292), (104, 292), (118, 316), (122, 292), (148, 292)], "#ffffff")
    p.words("“Ding.”", 100, 253, 36, "#1f5a7a", "serif_bold")
    p.words("With booklet and\ntwo way arrows", 442, 456, 19, "#26282e", "sign", fit=110)
    return p.done(1.4)


def calm():
    p = Page(512, 512, "#4a2a78")
    pts_a = []
    for i in range(900):
        a = i / 900 * math.tau * 7
        r = i / 900 * 380
        pts_a.append((256 + r * math.cos(a), 266 + r * math.sin(a)))
    for i in range(0, 890, 10):
        w = 2 + i / 900 * 26
        p.line(pts_a[i:i + 12], "#f0a0c8", w)
    p.dot(256, 266, 50, "#f6e8d0")
    p.dot(256, 266, 24, "#1d1f24")
    p.box(0, 0, 512, 86, "#f6e8d0")
    p.words("YOU ARE VERY CALM", 256, 34, 54, "#4a2a78", "bold", fit=470)
    p.words("Self-hypnosis for drivers", 256, 69, 24, "#a83a70", "serif_bold")
    p.box(0, 462, 512, 50, "#f6e8d0")
    p.words("Do not play while driving", 256, 487, 26, "#4a2a78", "sign")
    return p.done(1.3)


def stereo():
    p = Page(512, 512, "#e8e4da")
    for i, c in enumerate(("#d04030", "#f0a030", "#1f8a86", "#1f4a7a")):
        p.box(0, 150 + i * 26, 512, 18, c)
        p.dot(256, 201, 118 - i * 26, c)
        p.dot(256, 201, 118 - i * 26 - 13, "#e8e4da")
    for x, w in ((90, "L"), (422, "R")):
        p.box(x - 52, 116, 104, 170, "#5a3a28", 4)
        p.dot(x, 220, 40, "#1d1f24")
        p.dot(x, 220, 15, "#4a4c52")
        p.dot(x, 150, 20, "#1d1f24")
        p.words(w, x, 312, 40, "#1d1f24", "bold")
    p.words("STEREO", 256, 392, 92, "#1d1f24", "bold")
    p.words("TEST RECORD No. 5", 256, 446, 40, "#d04030", "sign")
    p.words("If you can hear this, it is working.", 256, 484, 22, "#1d1f24", "serif_bold")
    p.words("HI-FI LABORATORY SERIES", 256, 40, 26, "#1d1f24", "sign")
    return p.done(1.5)


def office():
    p = Page(512, 512, "#c8c0a0")
    p.box(0, 340, 512, 172, "#8a7a58")
    p.box(40, 330, 432, 16, "#6a5a40")
    p.box(200, 170, 180, 130, "#e0dac4", 10)
    p.box(216, 184, 148, 96, "#143424", 8)
    p.words("C:\\>_", 236, 206, 26, "#62f08a", "terminal", "lm")
    p.box(260, 300, 60, 30, "#c8c2ac")
    p.box(60, 268, 100, 62, "#3a3c42", 8)
    p.line([(62, 262), (110, 246), (158, 262)], "#26282e", 20)
    for i in range(9):
        p.box(86 + i % 3 * 18, 282 + i // 3 * 14, 12, 9, "#d8d4c8", 2)
    p.box(404, 264, 46, 66, "#f2f0ea", 4)
    p.arc(452, 296, 16, -90, 90, "#f2f0ea", 6)
    p.words("ZZZT", 440, 146, 50, "#d04030", "bold", turn=-12)
    p.words("CLICK", 92, 150, 52, "#1f5a7a", "bold", turn=14)
    p.words("SIGH", 446, 224, 34, "#4a2246", "bold", turn=8)
    p.words("40 SOUNDS OF THE OFFICE", 256, 52, 60, "#26282e", "bold", fit=476)
    p.words("For film, radio and the unemployed", 256, 94, 25, "#8a3020", "serif_bold")
    p.words("ALL NEW HUMS", 256, 430, 46, "#f0e8c8", "round")
    return p.done(1.5)


def escal():
    p = Page(512, 512, "#1f3a4a")
    p.box(26, 26, 460, 460, None, 0, "#e8c878", 3)
    p.box(40, 104, 432, 292, "#a8c4c4")
    p.fade(40, 104, 432, 292, ["#e8d8b8", "#b8c8c0", "#7a9aa0"])
    for i in range(9):
        p.box(70 + i * 40, 356 - i * 25, 60, 400 - (356 - i * 25) - 4, "#3a4a52")
        p.box(70 + i * 40, 356 - i * 25, 60, 5, "#e8c878")
    p.line([(60, 318), (100, 304), (420, 104 + 0), (440, 104)], "#1d1f24", 12)
    p.box(40, 90, 432, 14, "#1f3a4a")
    p.box(40, 396, 432, 14, "#1f3a4a")
    p.words("GREAT ESCALATORS\nOF THE EAST", 256, 64, 33, "#e8c878", "deco", space=0)
    p.words("Volume Four", 256, 428, 34, "#e8c878", "serif_bold")
    p.words("Recorded on location, going up", 256, 462, 22, "#d8d4c0", "serif_bold")
    return p.done(1.6)


def button():
    p = Page(512, 512, "#58c0e0")
    p.box(0, 380, 512, 132, "#70c058")
    p.dot(256, 250, 138, "#c03030")
    p.dot(256, 246, 134, "#f04a40")
    p.dot(256, 246, 110, "#d83a34")
    p.dot(256, 246, 102, "#f04a40")
    for x in (214, 298):
        p.dot(x, 218, 21, "#ffffff")
        p.dot(x + 4, 222, 10, "#1d1f24")
    for x in (228, 284):
        p.dot(x, 262, 8, "#8a1c1c")
    p.arc(256, 256, 58, 25, 155, "#8a1c1c", 9)
    for i, x in enumerate((40, 88, 136, 184, 232, 280, 380, 428, 476)):
        n = [1, 2, 3, 4, 5, 6, 8, 9, 10][i]
        p.words(str(n), x, 432 + (i % 2) * 34, 62, ["#ffe040", "#ffffff", "#f06ab0"][i % 3], "round", stroke=3, ink="#26407a")
    p.words("MR. BUTTON", 256, 46, 70, "#ffe040", "round", stroke=4, ink="#26407a")
    p.words("COUNTS TO TEN", 256, 94, 36, "#ffffff", "round", stroke=3, ink="#26407a")
    return p.done(1.3)


SLEEVES = [toll, door, aunt, mezz, alarm, fern, kath, gino, five, leak, speak, calm, stereo, office, escal, button]


def sleeves():
    sheet = Image.new("RGB", (1024, 1024))
    for i, make in enumerate(SLEEVES):
        im = make().convert("RGB")
        im.save(OUT / f"sleeve_{make.__name__}.webp", quality=84, method=6)
        sheet.paste(im.resize((256, 256), Image.LANCZOS), (i % 4 * 256, i // 4 * 256))
    sheet.save(OUT / "sleeves.webp", quality=84, method=6)
    return sheet


if __name__ == "__main__":
    sleeves()
    for extra in ("west16_posters",):
        try:
            __import__(extra).main()
        except ModuleNotFoundError as problem:
            if problem.name != extra:
                raise
