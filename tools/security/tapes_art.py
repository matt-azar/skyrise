#!/usr/bin/env python3
"""Draws the tape archive's posters, and the odd things that turn up on its tapes.

  python3 tools/security/tapes_art.py    Write art/textures/security/tapes_*.png
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/security"
GREEN, CREAM, DARK, AMBER = "#3d6a5a", "#e6dfc6", "#17211e", "#e0a040"


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def center(d, y, words, name, size, color, width):
    f = font(name, size)
    while d.textlength(words, f) > width * 0.9:
        size -= 1
        f = font(name, size)
    d.text((width / 2, y), words, color, f, anchor="mm")


def eye(d, x, y, w, color, pupil):
    h = w * 0.5
    top = [(x - w / 2 + w * i / 40, y - h / 2 * math.sin(math.pi * i / 40)) for i in range(41)]
    low = [(x + w / 2 - w * i / 40, y + h / 2 * math.sin(math.pi * i / 40)) for i in range(41)]
    d.polygon(top + low, color)
    r = h * 0.42
    d.ellipse((x - r, y - r, x + r, y + r), pupil)


def poster_looking():
    w, h = 720, 1000
    im = Image.new("RGB", (w, h), GREEN)
    d = ImageDraw.Draw(im)
    cx, cy = w / 2, 400
    for i in range(24):
        a = math.tau * i / 24
        b = a + math.tau / 48
        d.polygon([(cx, cy), (cx + 900 * math.cos(a), cy + 900 * math.sin(a)), (cx + 900 * math.cos(b), cy + 900 * math.sin(b))], "#47776a")
    d.ellipse((cx - 250, cy - 250, cx + 250, cy + 250), CREAM)
    # The building, with one lit window, inside the eye.
    eye(d, cx, cy, 440, DARK, AMBER)
    d.rectangle((cx - 22, cy - 34, cx + 22, cy + 44), DARK)
    for j in range(5):
        for i in range(3):
            d.rectangle((cx - 16 + i * 12, cy - 28 + j * 13, cx - 9 + i * 12, cy - 21 + j * 13), CREAM if (i, j) == (1, 1) else "#4c4632")
    d.rectangle((0, 730, w, h), DARK)
    center(d, 790, "SOMEBODY IS", "sign", 92, CREAM, w)
    center(d, 878, "LOOKING AFTER YOU.", "sign", 78, AMBER, w)
    center(d, 955, "BUILDING SECURITY", "sign", 30, "#8fa79a", w)
    im.save(OUT / "tapes_poster_looking.png")


def poster_thirty():
    w, h = 590, 800
    im = Image.new("RGB", (w, h), CREAM)
    d = ImageDraw.Draw(im)
    d.rectangle((18, 18, w - 18, h - 18), outline=GREEN, width=8)
    center(d, 90, "TAPES ARE KEPT", "sign", 58, GREEN, w)
    center(d, 250, "30", "bold", 230, "#7a2a22", w)
    center(d, 390, "NIGHTS", "sign", 84, GREEN, w)
    for i in range(30):
        x, y = 88 + i % 10 * 46, 465 + i // 10 * 46
        d.ellipse((x - 15, y - 15, x + 15, y + 15), DARK if i != 16 else CREAM, DARK, 3)
        d.ellipse((x - 5, y - 5, x + 5, y + 5), CREAM)
    center(d, 640, "After that they are kept", "serif", 34, DARK, w)
    center(d, 682, "somewhere else.", "serif", 34, DARK, w)
    center(d, 746, "BUILDING SECURITY", "sign", 26, GREEN, w)
    im.save(OUT / "tapes_poster_thirty.png")


# Seen by a bad camera across a dark room. Each is a soft shape with see-through edges.

def odd(paint, blur, tint=(9, 11, 10), light=None):
    mask = Image.new("L", (512, 512), 0)
    paint(ImageDraw.Draw(mask))
    mask = mask.filter(ImageFilter.GaussianBlur(blur))
    im = Image.new("RGBA", (512, 512), (*tint, 0))
    im.putalpha(mask)
    if light:
        glow = Image.new("L", (512, 512), 0)
        light(ImageDraw.Draw(glow))
        glow = glow.filter(ImageFilter.GaussianBlur(26))
        shine = Image.new("RGBA", (512, 512), (255, 226, 170, 0))
        shine.putalpha(glow)
        im = Image.alpha_composite(im, shine)
    return im.resize((256, 256), Image.LANCZOS)


def chair(d, x=0, flip=1, scale=1.0):
    def p(px, py):
        return x + 256 + (px - 256) * flip * scale, 480 + (py - 480) * scale
    for a, b_, w in (((190, 150), (182, 330), 13), ((290, 140), (300, 325), 13), ((182, 330), (170, 470), 13), ((300, 325), (306, 455), 12),
                     ((250, 360), (252, 490), 14), ((370, 345), (380, 478), 14)):
        d.line((*p(*a), *p(*b_)), 235, int(w * scale))
    for y in (165, 215, 265):
        d.line((*p(190, y), *p(292, y - 8)), 235, int(24 * scale))
    d.polygon([p(178, 325), p(302, 316), p(378, 340), p(250, 364)], 240)


def door(d):
    d.polygon([(170, 60), (350, 40), (350, 485), (170, 470)], 205)
    d.polygon([(182, 74), (338, 56), (338, 478), (182, 462)], 235)
    d.ellipse((312, 270, 326, 284), 90)
    d.polygon([(170, 470), (350, 485), (440, 511), (120, 511)], 95)


def lamp_light(d):
    d.ellipse((206, 200, 306, 300), 255)
    d.ellipse((150, 150, 362, 362), 90)
    d.polygon([(190, 440), (322, 440), (400, 500), (112, 500)], 60)


def coats(d):
    d.line((256, 90, 256, 480), 235, 12)
    d.line((190, 486, 256, 440, 322, 486), 235, 11)
    for sx in (-1, 1):
        d.line((256, 110, 256 + sx * 52, 84), 235, 9)
    d.polygon([(232, 118), (290, 112), (330, 170), (322, 372), (214, 380), (202, 176)], 238)
    d.ellipse((214, 74, 296, 108), 238)
    d.rectangle((230, 48, 282, 92), 238)


def two_chairs(d):
    chair(d, -120, 1, 0.62)
    chair(d, 120, -1, 0.62)


def balloon(d):
    d.ellipse((206, 120, 306, 244), 225)
    d.polygon([(248, 240), (264, 240), (256, 256)], 225)
    d.line((256, 256, 250, 330, 260, 400, 254, 470), 180, 4)


def tapes_odds():
    kinds = [odd(chair, 5), odd(lamp_light, 30, (40, 34, 20), lamp_light), odd(door, 9), odd(coats, 6), odd(two_chairs, 5), odd(balloon, 5, (60, 22, 18))]
    sheet = Image.new("RGBA", (256 * len(kinds), 256))
    for i, im in enumerate(kinds):
        sheet.paste(im, (i * 256, 0))
    sheet.save(OUT / "tapes_odds.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for draw in (poster_looking, poster_thirty, tapes_odds):
        draw()
