#!/usr/bin/env python3
"""Draws the shapes the laboratory's cultures grow into: a sheet of four by four, white
where they want to grow and soft at the edges, for lab_culture.gdshader.

  tools/hospital/lab_cultures.py
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
CELL, UP = 256, 4
BIG = CELL * UP
FONT = str(ROOT / "art/fonts/sign.ttf")


def blank():
    image = Image.new("L", (BIG, BIG), 0)
    pen = ImageDraw.Draw(image)
    return image, pen


def s(*values):
    return [v * BIG for v in values]


def dot(pen, x, y, r, fill=255):
    pen.ellipse(s(x - r, y - r, x + r, y + r), fill=fill)


def poly(pen, points, fill=255):
    pen.polygon([(x * BIG, y * BIG) for x, y in points], fill=fill)


def stroke(pen, points, wide, fill=255):
    pen.line([(x * BIG, y * BIG) for x, y in points], fill=fill, width=int(wide * BIG), joint="curve")
    for x, y in points:
        dot(pen, x, y, wide / 2, fill)


def words(text, size):
    image, pen = blank()
    font = ImageFont.truetype(FONT, int(size * BIG))
    pen.multiline_text((BIG / 2, BIG / 2), text, font=font, fill=255, anchor="mm", align="center", spacing=int(.03 * BIG))
    return image


def colony():
    image, pen = blank()
    for x, y, r in ((.36, .4, .13), (.62, .34, .09), (.6, .6, .15), (.34, .66, .07), (.5, .22, .05), (.78, .48, .05), (.22, .52, .05), (.46, .78, .06)):
        dot(pen, x, y, r)
    return image


def cat():
    image, pen = blank()
    dot(pen, .5, .4, .16)
    poly(pen, [(.35, .36), (.36, .16), (.48, .27)]); poly(pen, [(.65, .36), (.64, .16), (.52, .27)])
    pen.ellipse(s(.33, .48, .67, .86), fill=255)
    stroke(pen, [(.64, .8), (.76, .78), (.82, .68), (.79, .58)], .055)
    for x in (.44, .56):
        dot(pen, x, .39, .026, 0)
    poly(pen, [(.48, .45), (.52, .45), (.5, .475)], 0)
    return image


def key():
    image, pen = blank()
    dot(pen, .5, .27, .15); dot(pen, .5, .27, .075, 0)
    stroke(pen, [(.5, .4), (.5, .84)], .07); stroke(pen, [(.5, .82), (.64, .82)], .07); stroke(pen, [(.5, .7), (.61, .7)], .07)
    return image


def heart():
    image, pen = blank()
    poly(pen, [(.5 + .021 * 16 * math.sin(t) ** 3, .47 - .021 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in np.linspace(0, 2 * math.pi, 90)])
    return image


def umbrella():
    image, pen = blank()
    pen.pieslice(s(.18, .2, .82, .84), 180, 360, fill=255)
    for i in range(4):
        dot(pen, .26 + i * .16, .53, .08, 0)
    stroke(pen, [(.5, .3), (.5, .78), (.47, .84), (.41, .84), (.385, .79)], .045); stroke(pen, [(.5, .16), (.5, .22)], .04)
    return image


def star():
    image, pen = blank()
    poly(pen, [(.5 + (.36 if i % 2 == 0 else .16) * math.sin(i * math.pi / 5), .52 - (.36 if i % 2 == 0 else .16) * math.cos(i * math.pi / 5)) for i in range(10)])
    return image


def bird():
    image, pen = blank()
    pen.ellipse(s(.3, .4, .72, .7), fill=255); dot(pen, .3, .38, .1)
    poly(pen, [(.21, .36), (.12, .4), (.22, .42)]); poly(pen, [(.66, .52), (.88, .4), (.86, .56), (.68, .64)])
    dot(pen, .28, .36, .022, 0)
    stroke(pen, [(.46, .68), (.46, .82), (.41, .82)], .03); stroke(pen, [(.55, .68), (.55, .82), (.5, .82)], .03)
    return image


def moon():
    image, pen = blank()
    dot(pen, .48, .5, .32); dot(pen, .62, .43, .27, 0); dot(pen, .7, .3, .035); dot(pen, .78, .5, .025); dot(pen, .66, .52, .02)
    return image


def fish():
    image, pen = blank()
    pen.ellipse(s(.18, .34, .7, .66), fill=255); poly(pen, [(.64, .5), (.86, .32), (.82, .5), (.86, .68)]); dot(pen, .3, .47, .03, 0)
    dot(pen, .16, .28, .025); dot(pen, .22, .2, .03)
    return image


def elevator():
    image, pen = blank()
    stroke(pen, [(.3, .84), (.3, .3), (.7, .3), (.7, .84), (.3, .84)], .05); stroke(pen, [(.5, .32), (.5, .82)], .035)
    poly(pen, [(.42, .23), (.5, .12), (.58, .23)])
    return image


def snail():
    image, pen = blank()
    points = [(.5 + (.035 + .021 * t) * math.cos(t * 1.0) * 1.0, .46 + (.035 + .021 * t) * math.sin(t)) for t in np.linspace(0, 12.2, 90)]
    stroke(pen, points, .06); stroke(pen, [(.24, .8), (.78, .8), (.86, .66)], .07); stroke(pen, [(.86, .66), (.9, .56)], .025); stroke(pen, [(.86, .66), (.82, .56)], .025)
    return image


SHEET = [colony(), cat(), key(), words("HI", .5), heart(), umbrella(), words("39", .52), star(), words("SOUP?", .27), bird(), moon(), words("GOOD\nNIGHT", .27), fish(), elevator(), words("WARM\nIN HERE", .2), snail()]


def soft(image):
    """1 well inside, 0.5 at the edge, falling to 0 a little way out."""
    on = np.asarray(image.resize((CELL * 2, CELL * 2), Image.LANCZOS)) > 127
    away = distance_transform_edt(on) - distance_transform_edt(~on)
    value = gaussian_filter(np.where(away > 0, .55 + .45 * np.clip(away / 26, 0, 1), .55 * np.clip(1 + away / 34, 0, 1)), 2)
    return Image.fromarray((value * 255).astype(np.uint8)).resize((CELL, CELL), Image.LANCZOS)


out = Image.new("L", (CELL * 4, CELL * 4), 0)
for i, image in enumerate(SHEET):
    out.paste(soft(image), (i % 4 * CELL, i // 4 * CELL))
out.convert("RGB").save(ROOT / "art/textures/hospital_lab_cultures/shapes.png", optimize=True)
