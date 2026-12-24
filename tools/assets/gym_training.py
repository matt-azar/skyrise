#!/usr/bin/env python3
"""Draws the stencils for the running track's paint, and says where each one is in data/gym/training.json.

  tools/assets/gym_training.py
"""
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

R = Path(__file__).resolve().parents[2]
WIDE, TALL = 1024, 1024
sheet = Image.new("L", (WIDE, TALL), 0)
places, pen = {}, [8, 8, 0]


def put(name, picture):
    if pen[0] + picture.width + 8 > WIDE:
        pen[0], pen[1], pen[2] = 8, pen[1] + pen[2] + 12, 0
    sheet.paste(picture, (pen[0], pen[1]))
    places[name] = [pen[0] / WIDE, pen[1] / TALL, picture.width / WIDE, picture.height / TALL]
    pen[0] += picture.width + 12
    pen[2] = max(pen[2], picture.height)


def words(name, text, tall, font="round"):
    face = ImageFont.truetype(str(R / f"art/fonts/{font}.ttf"), tall)
    box = face.getbbox(text)
    picture = Image.new("L", (box[2] - box[0] + 4, box[3] - box[1] + 4), 0)
    ImageDraw.Draw(picture).text((2 - box[0], 2 - box[1]), text, font=face, fill=255)
    put(name, picture)


def lapwing(size):
    """The bird of the badge: a round body, a crest, one wing."""
    s = size * 4
    p = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(p)
    d.ellipse([s * .22, s * .38, s * .78, s * .86], fill=255)
    d.ellipse([s * .56, s * .22, s * .84, s * .5], fill=255)
    d.polygon([(s * .8, s * .32), (s * .97, s * .38), (s * .8, s * .43)], fill=255)
    crest = [(s * (.68 - .5 * t), s * (.26 - .22 * math.sin(t * 2.2))) for t in [i / 24 for i in range(25)]]
    for i, (x, y) in enumerate(crest):
        r = s * .03 * (1 - i / 26)
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
    d.polygon([(s * .3, s * .5), (s * .02, s * .74), (s * .3, s * .74)], fill=255)
    d.ellipse([s * .3, s * .46, s * .66, s * .72], fill=0)
    d.ellipse([s * .33, s * .43, s * .66, s * .68], fill=255)
    d.ellipse([s * .71, s * .31, s * .75, s * .35], fill=0)
    for x in (.44, .56):
        d.line([(s * x, s * .84), (s * x, s * .98)], fill=255, width=int(s * .025))
    return p.resize((size, size), Image.LANCZOS)


for meters in range(10, 131, 10):
    words(str(meters), str(meters), 120)
words("lane_1", "1", 150)
words("lane_2", "2", 150)
words("start", "START", 150)
words("lapwing", "LAPWING", 170)
words("club", "ATHLETIC CLUB", 90)
words("left", "KEEP LEFT", 90)
put("bird", lapwing(230))
solid = Image.new("L", (24, 24), 255)
put("solid", solid)
arrow = Image.new("L", (160 * 4, 200 * 4), 0)
ImageDraw.Draw(arrow).polygon([(320, 0), (640, 360), (440, 360), (440, 800), (200, 800), (200, 360), (0, 360)], fill=255)
put("arrow", arrow.resize((160, 200), Image.LANCZOS))
assert pen[1] + pen[2] < TALL
out = R / "art/textures/gym_training"
out.mkdir(parents=True, exist_ok=True)
sheet.filter(ImageFilter.GaussianBlur(0.7)).convert("RGB").save(out / "track_paint.png")
path = R / "data/gym/training.json"
data = json.loads(path.read_text()) if path.exists() else {}
data["paint"] = {k: [round(c, 5) for c in v] for k, v in places.items()}
path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
