#!/usr/bin/env python3
"""Draws the paintings in the penthouse's salon and gallery: abstract Art Deco. Needs Pillow."""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent.parent / "art" / "textures" / "pent_paintings"
INK, NIGHT, GREEN, SAGE = (17, 22, 24), (24, 38, 52), (28, 66, 56), (92, 124, 104)
CREAM, SAND, BRASS, RUST, WINE = (228, 211, 174), (190, 162, 116), (186, 141, 66), (152, 72, 44), (84, 30, 32)
SCALE = 2


def sheet(width, height, tint):
    picture = Image.new("RGB", (width * SCALE, height * SCALE), tint)
    return picture, ImageDraw.Draw(picture)


def shade(picture, polygon, low, high, way=(0, 1)):
    """Fills a shape with an airbrushed run of color, the trick every Deco poster used."""
    width, height = picture.size
    mask = Image.new("L", picture.size, 0)
    ImageDraw.Draw(mask).polygon(polygon, fill=255)
    xs, ys = [p[0] for p in polygon], [p[1] for p in polygon]
    box = (int(min(xs)), int(min(ys)), int(max(xs)) + 1, int(max(ys)) + 1)
    ramp = Image.linear_gradient("L")
    if way[0]:
        ramp = ramp.rotate(90)
    if way[0] < 0 or way[1] < 0:
        ramp = ImageChops.invert(ramp)
    full = Image.new("L", picture.size, 0)
    full.paste(ramp.resize((max(1, box[2] - box[0]), max(1, box[3] - box[1]))), box[:2])
    picture.paste(Image.composite(Image.new("RGB", (width, height), high), Image.new("RGB", (width, height), low), full), mask=mask)


def circle(x, y, radius, steps=90, start=0.0, end=math.tau):
    return [(x + math.cos(start + (end - start) * i / steps) * radius, y + math.sin(start + (end - start) * i / steps) * radius) for i in range(steps + 1)]


def finish(picture, name):
    """Canvas grain, a little wear, and the signature corner left plain."""
    picture = picture.resize((picture.width // SCALE, picture.height // SCALE), Image.LANCZOS)
    grain = Image.effect_noise(picture.size, 46).filter(ImageFilter.GaussianBlur(0.8)).convert("RGB")
    weave = Image.new("L", picture.size, 128)
    lines = ImageDraw.Draw(weave)
    for i in range(0, max(picture.size), 3):
        lines.line((i, 0, i, picture.height), fill=118)
        lines.line((0, i, picture.width, i), fill=122)
    picture = Image.blend(picture, grain, 0.07)
    picture = Image.blend(picture, weave.convert("RGB"), 0.05)
    OUT.mkdir(parents=True, exist_ok=True)
    picture.save(OUT / f"{name}.jpg", quality=86, optimize=True)


def party():
    """Over the fireplace: a crowd as overlapping arcs under a burst of light."""
    w, h = 768, 1024
    picture, draw = sheet(w, h, NIGHT)
    s = SCALE
    middle = (w * s * 0.5, h * s * 0.3)
    for i in range(18):
        a, b = math.pi * i / 9, math.pi * (i + 0.5) / 9
        shade(picture, [middle, (middle[0] + math.cos(a) * 2600, middle[1] + math.sin(a) * 2600), (middle[0] + math.cos(b) * 2600, middle[1] + math.sin(b) * 2600)],
              GREEN if i % 2 else (36, 54, 68), NIGHT)
    for radius, tint in ((200, BRASS), (186, INK), (176, CREAM), (130, SAND), (90, CREAM)):
        ImageDraw.Draw(picture).ellipse([c * 1 for c in (middle[0] - radius * s, middle[1] - radius * s, middle[0] + radius * s, middle[1] + radius * s)], fill=tint)
    people = [(0.16, 0.56, RUST, WINE), (0.84, 0.54, SAGE, GREEN), (0.32, 0.48, SAND, RUST), (0.68, 0.49, CREAM, SAND), (0.5, 0.58, INK, GREEN)]
    for x, y, light, dark in people:
        x, y = x * w * s, y * h * s
        body = [(x + math.cos(t) * 150 * s, y + 200 * s + math.sin(t) * 150 * s) for t in [math.pi + math.pi * i / 40 for i in range(41)]]
        shade(picture, body + [(x + 105 * s, h * s), (x - 105 * s, h * s)], light, dark)
        shade(picture, body[20:] + [(x + 105 * s, h * s), (x, h * s)], dark, light)
        shade(picture, circle(x, y, 58 * s), light, dark, (1, 0))
        shade(picture, circle(x, y, 58 * s, start=-math.pi / 2, end=math.pi / 2), dark, light, (1, 0))
    draw = ImageDraw.Draw(picture)
    for x in (0.24, 0.41, 0.59, 0.76): # Raised glasses.
        x, y = x * w * s, 0.68 * h * s
        draw.polygon([(x - 26 * s, y - 40 * s), (x + 26 * s, y - 40 * s), (x, y)], fill=CREAM)
        draw.polygon([(x - 18 * s, y - 28 * s), (x + 18 * s, y - 28 * s), (x, y)], fill=BRASS)
        draw.line((x, y, x, y + 46 * s), fill=CREAM, width=4 * s)
        draw.line((x - 18 * s, y + 46 * s, x + 18 * s, y + 46 * s), fill=CREAM, width=4 * s)
    # One place in the front row has nobody in it.
    for radius in (58, 50):
        draw.arc((0.5 * w * s - radius * s, 0.58 * h * s - radius * s, 0.5 * w * s + radius * s, 0.58 * h * s + radius * s), 0, 360, fill=BRASS, width=3 * s)
    finish(picture, "party")


def windows():
    """A city as a grid, and the only lit window in it."""
    w, h = 512, 704
    picture, _ = sheet(w, h, NIGHT)
    s = SCALE
    shade(picture, [(0, 0), (w * s, 0), (w * s, h * s), (0, h * s)], (16, 24, 38), (74, 84, 86))
    dice = random.Random(41)
    for layer, tint in enumerate(((52, 66, 72), (34, 47, 54), INK)):
        x = -20
        while x < w:
            wide = dice.randint(58, 104)
            top = h * (0.22 + layer * 0.17) + dice.randint(-60, 70)
            for step in range(3):
                inset = (2 - step) * wide * 0.15
                shade(picture, [((x + inset) * s, (top + step * 34) * s), ((x + wide - inset) * s, (top + step * 34) * s), ((x + wide - inset) * s, h * s), ((x + inset) * s, h * s)],
                      tuple(min(255, c + 22) for c in tint), tint, (1, 0))
            draw = ImageDraw.Draw(picture)
            for row in range(int(top) + 84, h, 17):
                for column in range(int(x) + 9, int(x + wide) - 9, 13):
                    draw.rectangle((column * s, row * s, (column + 6) * s, (row + 9) * s), fill=tuple(max(0, c - 13) for c in tint))
            x += wide + 3
    draw = ImageDraw.Draw(picture)
    draw.rectangle((318 * s, 468 * s, 330 * s, 486 * s), fill=(255, 206, 116))
    finish(picture, "windows")


def lift():
    """An elevator shaft, looking up."""
    w, h = 512, 704
    picture, _ = sheet(w, h, INK)
    s = SCALE
    tones = [WINE, RUST, SAND, CREAM, SAND, GREEN, INK]
    for i in range(14):
        part = 1 - i / 14
        half_w, half_h = w * 0.5 * part ** 1.15, h * 0.5 * part ** 1.15
        x, y = w * 0.5 + i * 3, h * 0.5 - i * 11
        tone = tones[i % 7]
        shade(picture, [((x - half_w) * s, (y - half_h) * s), ((x + half_w) * s, (y - half_h) * s), ((x + half_w) * s, (y + half_h) * s), ((x - half_w) * s, (y + half_h) * s)],
              tone, tuple(c // 2 for c in tone), (1, 0) if i % 2 else (0, 1))
    draw = ImageDraw.Draw(picture)
    for x in (0.42, 0.5, 0.58):
        draw.line((x * w * s, h * s, (0.5 + (x - 0.5) * 0.25) * w * s + 36 * s, h * 0.3 * s), fill=BRASS, width=3 * s)
    finish(picture, "lift")


def hour():
    """Twenty minutes to ten, over and over."""
    w, h = 512, 704
    picture, _ = sheet(w, h, SAND)
    s = SCALE
    shade(picture, [(0, 0), (w * s, 0), (w * s, h * s), (0, h * s)], CREAM, SAND)
    for i, (x, y, radius, light, dark) in enumerate(((0.62, 0.3, 215, GREEN, INK), (0.34, 0.55, 180, RUST, WINE), (0.64, 0.76, 138, SAGE, GREEN), (0.24, 0.88, 82, BRASS, RUST))):
        x, y = x * w * s, y * h * s
        shade(picture, circle(x, y, radius * s), light, dark)
        # The slice between the two hands.
        shade(picture, [(x, y)] + circle(x, y, radius * s, start=math.radians(150), end=math.radians(200)), CREAM, light, (1, 0))
        draw = ImageDraw.Draw(picture)
        draw.line((x, y, x + math.cos(math.radians(150)) * radius * 0.92 * s, y + math.sin(math.radians(150)) * radius * 0.92 * s), fill=INK, width=5 * s)
        draw.line((x, y, x + math.cos(math.radians(200)) * radius * 0.6 * s, y + math.sin(math.radians(200)) * radius * 0.6 * s), fill=INK, width=9 * s)
        draw.ellipse((x - 9 * s, y - 9 * s, x + 9 * s, y + 9 * s), fill=BRASS)
        for tick in range(12):
            a = math.tau * tick / 12
            draw.line((x + math.cos(a) * radius * 0.86 * s, y + math.sin(a) * radius * 0.86 * s, x + math.cos(a) * radius * 0.96 * s, y + math.sin(a) * radius * 0.96 * s), fill=CREAM, width=4 * s)
    finish(picture, "hour")


def dinner():
    """A table from above, laid for two. One plate has been used."""
    w, h = 704, 512
    picture, _ = sheet(w, h, GREEN)
    s = SCALE
    for i in range(12):
        shade(picture, [(w * i / 12 * s, 0), (w * (i + 1) / 12 * s, 0), (w * (i + 1) / 12 * s, h * s), (w * i / 12 * s, h * s)], GREEN, (20, 44, 40), (1 if i % 2 else -1, 0))
    shade(picture, circle(w * 0.5 * s, h * 0.5 * s, 226 * s), CREAM, SAND, (1, 0))
    for x, tints in ((0.33, (INK, BRASS, CREAM)), (0.67, (INK, BRASS, RUST))):
        for radius, tint in zip((84, 76, 58), tints):
            shade(picture, circle(w * x * s, h * 0.5 * s, radius * s), tint, tuple(int(c * 0.75) for c in tint))
        draw = ImageDraw.Draw(picture)
        for side in (-1, 1):
            draw.line(((w * x + side * 98) * s, h * 0.36 * s, (w * x + side * 98) * s, h * 0.64 * s), fill=INK, width=5 * s)
    draw = ImageDraw.Draw(picture)
    for radius, tint in ((30, BRASS), (20, (255, 214, 130))):
        draw.ellipse(((w * 0.5 - radius) * s, (h * 0.5 - radius) * s, (w * 0.5 + radius) * s, (h * 0.5 + radius) * s), fill=tint)
    finish(picture, "dinner")


def stairs():
    """Steps, folded into a fan."""
    w, h = 512, 704
    picture, _ = sheet(w, h, NIGHT)
    s = SCALE
    corner = (0, h * s)
    tones = [CREAM, SAND, BRASS, RUST, WINE, GREEN, SAGE, NIGHT]
    for i in range(16, 0, -1):
        tone = tones[(16 - i) % 8]
        radius = i * 54 * s
        for part in range(8):
            a, b = -math.pi / 2 * part / 8, -math.pi / 2 * (part + 1) / 8
            reach = radius + (part % 2) * 24 * s
            shade(picture, [corner] + circle(*corner, reach, 12, a, b), tone, tuple(c // 2 for c in tone), (1, 0) if part % 2 else (0, 1))
    finish(picture, "stairs")


def moon():
    """The Park at night, with a moon in the wrong place."""
    w, h = 704, 512
    picture, _ = sheet(w, h, INK)
    s = SCALE
    shade(picture, [(0, 0), (w * s, 0), (w * s, h * s), (0, h * s)], (20, 34, 50), (112, 122, 108))
    for i in range(7):
        y = h * (0.5 + i * 0.075)
        points = [(x * s, (y + math.sin(x / (60 + i * 17) + i * 1.9) * (22 - i)) * s) for x in range(0, w + 8, 8)]
        tone = [(66, 96, 86), (48, 80, 70), GREEN, (24, 54, 48), (20, 44, 40), (18, 34, 32), INK][i]
        shade(picture, points + [(w * s, h * s), (0, h * s)], tuple(min(255, c + 26) for c in tone), tone)
    for radius, tint in ((66, BRASS), (60, CREAM)):
        shade(picture, circle(w * 0.7 * s, h * 0.72 * s, radius * s), tint, SAND)
    finish(picture, "moon")


for draw_one in (party, windows, lift, hour, dinner, stairs, moon):
    draw_one()
