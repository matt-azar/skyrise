#!/usr/bin/env python3
"""Paints the pictures in the warden's rooms into art/textures/security/.

  tools/security/warden_art.py

Needs Pillow and numpy. warden_portraits.webp holds six portraits of 512 by 640,
three to a row. Nobody in them quite faces the painter. warden_view.webp is a
landscape and warden_sampler.webp a piece of cross stitch.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/security"
W, H = 512, 640
dice = np.random.default_rng(51)


def font(name, points):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), points)


def mixed(a, b, t):
    return tuple(int(x + (y - x) * t) for x, y in zip(a, b))


def painted(image, strokes=15000, long=20, wide=6, wobble=9):
    """Paints a picture over again in brush strokes, large ones first."""
    source = np.asarray(image.convert("RGB")).astype(float)
    gray = np.asarray(image.convert("L").filter(ImageFilter.GaussianBlur(5))).astype(float)
    dy, dx = np.gradient(gray)
    out = image.filter(ImageFilter.GaussianBlur(3))
    draw = ImageDraw.Draw(out)
    w, h = image.size
    for i in range(strokes):
        size = 1.0 - 0.72 * i / strokes
        x, y = dice.integers(0, w), dice.integers(0, h)
        slope = math.hypot(dx[y, x], dy[y, x])
        angle = math.atan2(dy[y, x], dx[y, x]) + math.pi / 2 if slope > 0.5 else dice.normal(0.9, 0.5)
        angle += dice.normal(0, 0.18)
        color = source[y, x] + dice.normal(0, wobble) + dice.normal(0, 3, 3)
        a = long * size * dice.uniform(0.5, 1.1)
        ex, ey = math.cos(angle) * a / 2, math.sin(angle) * a / 2
        draw.line([(x - ex, y - ey), (x + ex, y + ey)], fill=tuple(int(np.clip(c, 0, 255)) for c in color), width=max(1, int(wide * size)))
    weave = dice.normal(0, 3.0, (h, w, 1)) + 2.0 * np.sin(np.arange(w) * 2.1)[None, :, None]
    dark = np.linspace(-1, 1, w)[None, :, None] ** 2 + np.linspace(-1, 1, h)[:, None, None] ** 2
    done = (np.asarray(out).astype(float) + weave) * (1 - 0.22 * dark) * np.array([1.0, 0.965, 0.86])
    return Image.fromarray(np.clip(done, 0, 255).astype("uint8"))


def portrait(way, skin, hair, coat, ground, turned=0.0, style="short", extra=()):
    """A sitter who looks past us: `way` is 1 for the viewer's right. `turned` 1 shows only the back of the head."""
    s = 2
    image = Image.new("RGB", (W * s, H * s), ground)
    d = ImageDraw.Draw(image)
    for y in range(H * s): # The light comes from the side they look to.
        d.line([(0, y), (W * s, y)], fill=mixed(ground, (12, 14, 12), abs(y / (H * s) - 0.35) * 1.1 if y / (H * s) > .35 else (0.35 - y / (H * s)) * 0.8))
    glow = Image.new("L", image.size, 0)
    ImageDraw.Draw(glow).ellipse([W * s * (.5 + way * .22) - 330, 80, W * s * (.5 + way * .22) + 330, 800], fill=90)
    image.paste(Image.new("RGB", image.size, mixed(ground, (225, 205, 150), .55)), mask=glow.filter(ImageFilter.GaussianBlur(150)))
    d = ImageDraw.Draw(image)
    X = lambda x: (256 + way * x) * s
    P = lambda points: [(X(x), y * s) for x, y in points]
    def blob(x, y, rx, ry, color): d.ellipse([X(x) - rx * s, (y - ry) * s, X(x) + rx * s, (y + ry) * s], fill=color)
    light, shade = mixed(skin, (255, 236, 200), .25), mixed(skin, (40, 22, 14), .45)
    # Shoulders, one nearer than the other
    d.polygon(P([(-215, 640), (-205, 500), (-150, 440), (-55, 405), (60, 408), (135, 450), (168, 520), (176, 640)]), fill=coat)
    d.polygon(P([(60, 408), (135, 450), (168, 520), (176, 640), (95, 640), (88, 500)]), fill=mixed(coat, (235, 220, 180), .16))
    d.polygon(P([(-215, 640), (-205, 500), (-150, 440), (-110, 425), (-130, 520), (-120, 640)]), fill=mixed(coat, (0, 0, 0), .4))
    # Neck, collar, head
    d.polygon(P([(-48, 300), (44, 320), (50, 420), (-56, 416)]), fill=shade)
    d.polygon(P([(-66, 388), (0, 412), (62, 392), (70, 424), (6, 446), (-74, 418)]), fill=mixed(coat, (240, 235, 220), .72 if style != "high" else .1))
    if turned < 1:
        d.polygon(P([(20, 140), (62, 152), (80, 190), (81, 214), (101, 252), (99, 262), (84, 268), (88, 282), (80, 290), (85, 303), (74, 318), (66, 338), (36, 350), (-30, 320), (-60, 220)]), fill=skin)
        d.polygon(P([(62, 152), (80, 190), (81, 214), (101, 252), (99, 262), (84, 268), (88, 282), (80, 290), (85, 303), (74, 318), (66, 338), (54, 330), (60, 280), (58, 220), (50, 170)]), fill=light)
        d.polygon(P([(-40, 300), (36, 350), (66, 338), (40, 322), (10, 290)]), fill=shade)
        d.polygon(P([(52, 202), (80, 200), (79, 208), (56, 210)]), fill=mixed(hair, skin, .2))  # brow
        d.polygon(P([(62, 220), (78, 219), (76, 226), (64, 226)]), fill=(38, 28, 22))  # the corner of an eye
    blob(-22, 200, 86, 92, hair)
    d.polygon(P([(-108, 200), (-96, 270), (-64, 322), (-34, 318), (-26, 270), (-14, 240), (8, 210), (24, 170), (40, 140), (10, 112), (-60, 118)]), fill=hair)
    d.polygon(P([(-60, 118), (10, 112), (44, 140), (20, 150), (-30, 138)]), fill=mixed(hair, (240, 225, 190), .3))
    if turned >= 1:
        blob(-4, 210, 88, 104, hair)
        d.polygon(P([(-70, 270), (66, 270), (46, 340), (-52, 340)]), fill=mixed(hair, (0, 0, 0), .25))
        blob(80, 236, 13, 26, skin); blob(-86, 236, 12, 26, shade)
        d.polygon(P([(-30, 110), (40, 112), (62, 150), (0, 140)]), fill=mixed(hair, (240, 225, 190), .28))
    else:
        blob(-16, 236, 17, 29, skin); blob(-14, 238, 9, 19, shade)
    if style == "bun": blob(-104, 178, 38, 40, hair); blob(-100, 170, 20, 18, mixed(hair, (240, 225, 190), .25))
    if style == "long": d.polygon(P([(-108, 190), (-118, 330), (-104, 430), (-40, 440), (-28, 320), (-30, 250)]), fill=hair)
    if "cap" in extra:
        d.polygon(P([(-112, 178), (-104, 110), (-40, 74), (46, 80), (80, 120), (66, 160), (-20, 166)]), fill=mixed(coat, (0, 0, 0), .25))
        d.polygon(P([(30, 158), (72, 146), (116, 168), (108, 178), (60, 172)]), fill=(20, 20, 18))
        d.polygon(P([(-112, 178), (66, 160), (70, 146), (-108, 156)]), fill=(168, 134, 62))
    if "glasses" in extra:
        d.line(P([(-12, 216), (60, 212)]), fill=(178, 146, 74), width=7); d.ellipse([X(68) - 16 * s, 204 * s, X(68) + 14 * s, 238 * s], outline=(178, 146, 74), width=6)
    if "beard" in extra:
        d.polygon(P([(-28, 262), (2, 300), (56, 296), (84, 300), (82, 340), (60, 372), (20, 366), (-18, 330)]), fill=mixed(hair, (200, 190, 170), .25))
    if "ribbon" in extra: d.polygon(P([(96, 500), (126, 512), (122, 532), (92, 520)]), fill=(150, 40, 34))
    if "chain" in extra:
        for i in range(24):
            t = i / 23; blob(-60 + 130 * t, 455 + 90 * math.sin(math.pi * t), 6, 6, (190, 154, 78))
    if "earring" in extra: blob(-14, 272, 6, 6, (232, 226, 206))
    for y in (500, 560, 620): blob(28, y, 7, 7, (186, 150, 76))
    image = image.filter(ImageFilter.GaussianBlur(3)).resize((W, H), Image.LANCZOS)
    return painted(image)


def portraits():
    sheet = Image.new("RGB", (W * 3, H * 2))
    people = [ # Hale, Quarry, Ashlorne, Temperley, Winterset, Pruitt. The ways matter: the safe's numbers come from them.
        (-1, (206, 160, 130), (196, 190, 178), (34, 38, 46), (62, 52, 36), 0, "high", ("beard", "chain")),
        (1, (150, 104, 74), (30, 24, 22), (46, 34, 30), (44, 58, 48), 0, "bun", ("earring",)),
        (1, (222, 178, 148), (120, 66, 34), (58, 62, 50), (70, 60, 44), 0, "short", ("cap", "ribbon")),
        (-1, (118, 80, 58), (44, 40, 40), (30, 48, 44), (74, 48, 36), 0, "short", ("glasses",)),
        (-1, (214, 172, 140), (178, 172, 164), (66, 40, 40), (40, 52, 58), 0, "long", ("glasses", "chain")),
        (1, (190, 146, 116), (92, 84, 78), (86, 90, 84), (52, 74, 62), 1, "short", ()),
    ]
    for i, one in enumerate(people):
        sheet.paste(portrait(*one[:5], turned=one[5], style=one[6], extra=one[7]), (i % 3 * W, i // 3 * H))
    sheet.save(OUT / "warden_portraits.webp", quality=88)


def view():
    """A lighthouse with every window lit, and nobody at any of them."""
    w, h = 1024, 640
    image = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(image)
    for y in range(h):
        t = y / 400
        d.line([(0, y), (w, y)], fill=mixed((38, 62, 74), (206, 170, 118), min(1, t) ** 2) if y < 400 else mixed((58, 92, 92), (20, 38, 42), (y - 400) / 240))
    for i in range(60):
        y = 404 + int(236 * dice.uniform() ** 1.6); x = dice.integers(0, w); d.line([(x, y), (x + 30 + (y - 400) // 2, y)], fill=(168, 152, 114), width=2)
    d.polygon([(560, 420), (640, 380), (720, 372), (820, 330), (930, 344), (1024, 320), (1024, 640), (700, 640), (600, 500)], fill=(38, 44, 38))
    d.polygon([(700, 372), (820, 330), (930, 344), (1024, 320), (1024, 380), (800, 400)], fill=(74, 82, 58))
    d.polygon([(792, 340), (812, 120), (868, 120), (888, 340)], fill=(214, 204, 178)); d.polygon([(792, 340), (812, 120), (828, 120), (820, 340)], fill=(150, 146, 130))
    d.rectangle([806, 88, 874, 120], fill=(40, 48, 46)); d.rectangle([818, 60, 862, 96], fill=(255, 226, 150)); d.polygon([(810, 62), (840, 34), (870, 62)], fill=(96, 40, 32))
    for y in range(140, 330, 36): d.rectangle([834, y, 850, y + 16], fill=(250, 206, 118))
    beam = Image.new("L", (w, h), 0); ImageDraw.Draw(beam).polygon([(840, 74), (0, 10), (0, 190), (840, 82)], fill=80)
    image.paste(Image.new("RGB", (w, h), (255, 232, 170)), mask=beam.filter(ImageFilter.GaussianBlur(9)))
    d = ImageDraw.Draw(image); d.polygon([(210, 440), (330, 440), (308, 462), (232, 462)], fill=(28, 26, 24)); d.line([(268, 440), (268, 360)], fill=(28, 26, 24), width=4); d.polygon([(272, 364), (272, 430), (318, 430)], fill=(196, 182, 150))
    painted(image, 24000, 22, 7).save(OUT / "warden_view.webp", quality=86)


def sampler():
    """SOMEBODY IS LOOKING AFTER YOU, in cross stitch."""
    n, cell = 104, 8
    small = Image.new("RGB", (n, n), (232, 222, 196))
    d = ImageDraw.Draw(small); d.fontmode = "1"
    green, red, gold = (38, 92, 70), (150, 52, 40), (178, 130, 52)
    letters = font("bold", 13)
    for i, line in enumerate(("SOMEBODY", "IS LOOKING", "AFTER YOU")):
        d.text((52, 27 + i * 17), line, green if i != 1 else red, letters, anchor="mm")
    for i in range(4, 100, 4):
        for x, y in ((i, 4), (i, 99), (4, i), (99, i)):
            d.point((x, y), red); d.point((x + (i // 4) % 2, y - (i // 4) % 2), gold); d.point((x, y - 1), green)
    d.ellipse([34, 74, 70, 92], outline=green); d.ellipse([46, 77, 58, 89], fill=green); d.point((55, 80), (240, 236, 220)) # An eye, wide awake.
    for i in range(7): d.line([(37 + i * 5, 74 - (3 - abs(i - 3)) // 1), (37 + i * 5, 71 - (3 - abs(i - 3)))], fill=green)
    big = Image.new("RGB", (n * cell, n * cell), (226, 216, 190)); b = ImageDraw.Draw(big)
    paper = (232, 222, 196)
    for y in range(n):
        for x in range(n):
            c = small.getpixel((x, y)); X, Y = x * cell, y * cell
            b.point([(X, Y)], (196, 184, 156))
            if c != paper:
                b.line([(X + 1, Y + 1), (X + 7, Y + 7)], fill=mixed(c, (255, 255, 255), .12), width=3); b.line([(X + 7, Y + 1), (X + 1, Y + 7)], fill=c, width=3)
    big.resize((640, 640), Image.LANCZOS).save(OUT / "warden_sampler.webp", quality=86)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    portraits(); view(); sampler()
