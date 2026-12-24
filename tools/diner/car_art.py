#!/usr/bin/env python3
"""Draws what the drive-in's cars need besides paint, into art/textures/diner_cars/: the dials
and the radio's face of 1957, a steamed window with a comet in it, and the papers in the glove boxes.

  python3 tools/diner/car_art.py
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/diner_cars"
CREAM, TEAL, DARK, RED = "#f0e6cc", "#2b8d86", "#0e2c2c", "#d8402f"
rng = random.Random(57)


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def text(d, at, words, f, fill, anchor="mm"): d.text(at, words, font=f, fill=fill, anchor=anchor)


def cluster():
    """The dials, 0.40 by 0.145 m, laid out as car.gd turns its needles: speed on the left, a clock on the right."""
    s, w, h = 2, 1200, 435
    im = Image.new("RGB", (w * s, h * s), DARK); d = ImageDraw.Draw(im)
    for y in range(0, h * s, 6): d.line([(0, y), (w * s, y)], fill="#113434" if y % 12 else "#0c2828", width=3)
    def face(cx, cy, r):
        for k, col in ((12, "#aab0b4"), (6, "#f2f4f5"), (0, "#71777a")): d.ellipse([(cx - r - k) * s, (cy - r - k) * s, (cx + r + k) * s, (cy + r + k) * s], fill=col)
        d.ellipse([(cx - r + 4) * s, (cy - r + 4) * s, (cx + r - 4) * s, (cy + r - 4) * s], fill="#123c3b")
        d.ellipse([(cx - r * .52) * s, (cy - r * .52) * s, (cx + r * .52) * s, (cy + r * .52) * s], fill=TEAL)
    def tick(cx, cy, r, a, inner, wide, col): d.line([((cx + math.cos(a) * r * inner) * s, (cy - math.sin(a) * r * inner) * s), ((cx + math.cos(a) * r * .93) * s, (cy - math.sin(a) * r * .93) * s)], fill=col, width=wide * s)
    face(400, 218, 192)
    for i in range(25):
        a = math.radians(225 - 270 * i / 24); big = i % 4 == 0
        tick(400, 218, 192, a, .80 if big else .87, 7 if big else 3, CREAM if i < 18 else RED)
        if big: text(d, ((400 + math.cos(a) * 192 * .67) * s, (218 - math.sin(a) * 192 * .67) * s), str(i * 5), font("deco", 38 * s), CREAM)
    d.rounded_rectangle([345 * s, 312 * s, 455 * s, 346 * s], 6 * s, fill="#0a0d0d", outline="#c9ccd0", width=3 * s)
    face(830, 218, 192)
    for i in range(60):
        a = math.radians(90 - 6 * i); big = i % 5 == 0
        tick(830, 218, 192, a, .82 if big else .89, 7 if big else 3, CREAM)
    for i in range(1, 13):
        a = math.radians(90 - 30 * i); text(d, ((830 + math.cos(a) * 192 * .69) * s, (218 - math.sin(a) * 192 * .69) * s), str(i), font("deco", 38 * s), CREAM)
    a = math.radians(90 - 30 * (10 + 26 / 60)) # Ten twenty-six, like every clock here. The minute hand is a needle.
    d.line([(830 * s, 218 * s), ((830 + math.cos(a) * 88) * s, (218 - math.sin(a) * 88) * s)], fill=CREAM, width=13 * s)
    text(d, (830 * s, 286 * s), "EIGHT DAY", font("sign_light", 15 * s), CREAM)
    for cx, a, b, name in ((120, "E", "F", "FUEL"), (1108, "C", "H", "TEMP")):
        cy, r = 235, 84
        for k, col in ((9, "#aab0b4"), (4, "#f2f4f5"), (0, "#123c3b")): d.ellipse([(cx - r - k) * s, (cy - r - k) * s, (cx + r + k) * s, (cy + r + k) * s], fill=col)
        for i in range(9):
            q = math.radians(150 - 120 * i / 8); tick(cx, cy, r, q, .74 if i % 4 == 0 else .83, 5 if i % 4 == 0 else 3, CREAM)
        for q, t in ((150, a), (30, b)): text(d, ((cx + math.cos(math.radians(q)) * r * .52) * s, (cy - math.sin(math.radians(q)) * r * .52 + 14) * s), t, font("deco", 28 * s), CREAM)
        text(d, (cx * s, (cy + 46) * s), name, font("deco", 21 * s), CREAM)
    im.resize((w, h), Image.LANCZOS).save(OUT / "cluster.webp", quality=92)


def radio():
    s, w, h = 2, 540, 165
    im = Image.new("RGB", (w * s, h * s), "#e9dcb4"); d = ImageDraw.Draw(im)
    for y in range(h * s): d.line([(0, y), (w * s, y)], fill=tuple(int(c * (1 - .28 * abs(y / (h * s) - .45))) for c in (240, 226, 184)))
    for i in range(41):
        x = (30 + i * 12) * s; d.line([(x, 72 * s), (x, (96 if i % 5 == 0 else 86) * s)], fill="#1d3d3b", width=(4 if i % 5 == 0 else 2) * s)
    for i, t in enumerate(("55", "60", "70", "80", "100", "120", "160")): text(d, ((45 + i * 75) * s, 44 * s), t, font("deco", 36 * s), "#1d3d3b")
    for f, r in ((0, 18), (1, 12)): d.regular_polygon(((492 - f * 25) * s, 130 * s, r * s), 4, rotation=20, fill=RED)
    text(d, (230 * s, 130 * s), "Wonderphonic", font("script", 40 * s), RED)
    for i, m in enumerate((640, 1240)): d.regular_polygon(((120 + i * 330) * s, 104 * s, 7 * s), 3, fill=RED) # Where to turn in an emergency.
    im.resize((w, h), Image.LANCZOS).save(OUT / "radio.webp", quality=92)


def steam():
    w, h = 512, 320
    fog = Image.new("L", (w, h), 0)
    for size, loud in ((6, 70), (18, 50), (60, 36), (160, 22)):
        n = Image.new("L", (size, max(size * h // w, 2))); n.putdata([rng.randrange(256) for _ in range(n.size[0] * n.size[1])])
        fog = ImageChops.add(fog, n.resize((w, h), Image.BICUBIC).point(lambda v, k=loud: v * k // 255))
    fog = fog.point(lambda v: min(90 + v, 200))
    draw = Image.new("L", (w, h), 0); d = ImageDraw.Draw(draw)
    def finger(points, wide=13):
        for a, b in zip(points, points[1:]): d.line([a, b], fill=255, width=wide)
        for x, y in points: d.ellipse([x - wide / 2, y - wide / 2, x + wide / 2, y + wide / 2], fill=255)
    cx, cy = 352, 118 # A star with five points and three tails.
    star = [(cx + math.cos(math.radians(-90 + 144 * i + 8)) * 52, cy + math.sin(math.radians(-90 + 144 * i + 8)) * 52) for i in range(6)]
    finger(star)
    for dx, dy, long in ((-52, -8, 210), (-46, 24, 250), (-20, 52, 190)):
        finger([(cx + dx - long * t * .93, cy + dy + long * t * .42 + 14 * math.sin(t * 3)) for t in [i / 12 for i in range(13)]], 11)
    for x, y0, y1 in ((392, 160, 262), (150, 236, 300), (96, 210, 296)): # It ran.
        d.line([(x, y0), (x + 2, y1)], fill=190, width=4); d.ellipse([x - 3, y1 - 5, x + 7, y1 + 6], fill=220)
    draw = draw.filter(ImageFilter.GaussianBlur(1.6))
    edge = Image.new("L", (w, h), 0); ImageDraw.Draw(edge).rounded_rectangle([22, 18, w - 22, h - 18], 40, fill=255)
    fog = ImageChops.multiply(ImageChops.subtract(fog, draw.point(lambda v: v * 9 // 10)), edge.filter(ImageFilter.GaussianBlur(14)))
    out = Image.new("RGBA", (w, h), (206, 214, 216, 255)); out.putalpha(fog); out.save(OUT / "steam.webp", quality=90)


def things():
    c = 512; im = Image.new("RGB", (c * 2, c * 2), "#e8dfc6")
    def cell(i, color):
        q = Image.new("RGB", (c, c), color); return q, ImageDraw.Draw(q), lambda: im.paste(q, ((i % 2) * c, (i // 2) * c))
    q, d, done = cell(0, "#dfe3c4") # A road map, folded wrong.
    for _ in range(26):
        x, y = rng.randrange(c), rng.randrange(c); p = [(x, y)]
        for _ in range(9): x += rng.randrange(-70, 71); y += rng.randrange(-70, 71); p.append((x, y))
        d.line(p, fill=rng.choice(["#c4482f", "#c4482f", "#5b7fa8", "#b9ad7c", "#b9ad7c"]), width=rng.choice([2, 3, 6]), joint="curve")
    for name in ("Corvane", "Elder Falls", "Mile 57", "Tarrant", "Low Water", "St. Agnes", "Halcyon"):
        x, y = rng.randrange(50, 380), rng.randrange(40, 470); d.ellipse([x - 6, y - 6, x + 6, y + 6], fill="#222"); d.text((x + 12, y - 14), name, font=font("serif", 26), fill="#222")
    d.ellipse([196, 176, 326, 296], outline="#c4202b", width=7); d.text((204, 300), "here!", font=font("hand", 54), fill="#c4202b")
    for x in (170, 342): d.line([(x, 0), (x, c)], fill="#b8bc9c", width=4)
    d.line([(0, 256), (c, 256)], fill="#c0c4a4", width=4); done()
    q, d, done = cell(1, "#efe6cd") # A registration.
    d.rectangle([24, 24, c - 24, c - 24], outline="#2b5d58", width=5); text(d, (c / 2, 74), "CERTIFICATE OF REGISTRATION", font("sign", 32), "#2b5d58"); text(d, (c / 2, 116), "1957", font("sign", 44), "#c4202b")
    for i, (a, b) in enumerate((("MAKE", "Corvane Celeste"), ("BODY", "Convertible"), ("COLOR", "Turq. & cream"), ("OWNER", "M. Tarrant"), ("ADDRESS", "County Rd. 57"))):
        y = 180 + i * 58; d.text((48, y), a, font=font("sign_light", 22), fill="#555"); d.text((170, y - 8), b, font=font("typed" if a != "OWNER" else "hand", 30 if a != "OWNER" else 46), fill="#222"); d.line([(165, y + 32), (460, y + 32)], fill="#aaa", width=2)
    done()
    q, d, done = cell(2, "#f3efdd") # A lunch check.
    text(d, (c / 2, 70), "Comet Diner", font("script", 72), "#c4202b")
    for i, (a, b) in enumerate((("2 coffee", ".20"), ("1 pie, cherry", ".25"), ("1 pie, cherry", ".25"), ("on the house", "—"))):
        d.text((56, 140 + i * 62), a, font=font("hand", 48), fill="#274a86"); d.text((400, 140 + i * 62), b, font=font("hand", 48), fill="#274a86")
        d.line([(40, 196 + i * 62), (c - 40, 196 + i * 62)], fill="#9cc3b8", width=2)
    d.text((56, 408), "Paid ahead. D.", font=font("hand", 54), fill="#c4202b"); done()
    q, d, done = cell(3, "#cfc5a8") # Two pictures from a booth.
    for k in range(2):
        x = 34 + k * 236; d.rectangle([x, 40, x + 208, 470], fill="#f1ede0")
        for m in range(3):
            y = 54 + m * 138; d.rectangle([x + 14, y, x + 194, y + 126], fill="#4b463c")
            d.ellipse([x + 38, y + 30, x + 98, y + 96], fill="#b8ad95"); d.ellipse([x + 100 + 6 * m, y + 34, x + 158 + 6 * m, y + 98], fill="#a99e87")
            d.pieslice([x + 32, y + 18, x + 104, y + 90], 170, 370, fill="#2a261f"); d.pieslice([x + 94 + 6 * m, y + 24, x + 164 + 6 * m, y + 92], 180, 360, fill="#6d5c40")
            d.rectangle([x + 30, y + 98, x + 180, y + 126], fill="#837a66")
    done()
    im.filter(ImageFilter.GaussianBlur(.6)).resize((768, 768), Image.LANCZOS).save(OUT / "things.webp", quality=86)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    cluster(); radio(); steam(); things()
    print(sum(p.stat().st_size for p in OUT.glob("*.webp")) // 1024, "KB")
