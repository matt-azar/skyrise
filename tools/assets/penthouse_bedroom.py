#!/usr/bin/env python3
"""Draws the pictures in the penthouse's bedrooms and bathroom. Needs Pillow.

Rugs and floors, a clock face, a scale, three posters, a jigsaw puzzle and the
layers of six stereoscope cards, all into art/textures/penthouse_bedroom/.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent.parent
OUT = ROOT / "art" / "textures" / "penthouse_bedroom"
GREEN, INK, CREAM, RUST, BRASS = (31, 62, 54), (19, 28, 30), (201, 186, 152), (134, 66, 44), (168, 134, 74)
BIG = 2  # Everything is drawn twice as large and made smaller, for smooth edges.
dice = random.Random(940)


def font(name, size):
    return ImageFont.truetype(str(ROOT / "art" / "fonts" / f"{name}.ttf"), size)


def sheet(width, height, tint, mode="RGB"):
    picture = Image.new(mode, (width * BIG, height * BIG), tint)
    return picture, ImageDraw.Draw(picture)


def small(picture):
    return picture.resize((picture.width // BIG, picture.height // BIG), Image.LANCZOS)


def grain(picture, amount=0.09, blur=0.7):
    noise = Image.effect_noise(picture.size, 38).filter(ImageFilter.GaussianBlur(blur)).convert("RGB")
    return Image.blend(picture, noise, amount)


def fan(draw, x, y, radii, start=180, end=360):
    """Nested part-circles from the outside in: [(radius, tint), ...]."""
    for radius, tint in radii:
        draw.pieslice((x - radius, y - radius, x + radius, y + radius), start, end, fill=tint)


def rug():
    width, height = 1024 * BIG, 768 * BIG
    picture, draw = sheet(1024, 768, INK)
    for inset, tint in ((12, CREAM), (20, INK), (44, BRASS), (50, GREEN)):
        inset *= BIG
        draw.rectangle((inset, inset, width - inset, height - inset), fill=tint)
    edge = 50 * BIG
    # A great fan opens from the end where the bed stands.
    y = height - edge
    for spoke in range(13):
        a, b = math.pi * spoke / 13, math.pi * (spoke + 1) / 13
        reach = (490 - 30 * (abs(spoke - 6) // 2)) * BIG
        for size, tint in ((reach, INK), (reach - 8 * BIG, CREAM if spoke % 2 else RUST), (reach - 60 * BIG, INK), (reach - 68 * BIG, GREEN if spoke % 2 else (24, 47, 42)), (190 * BIG, INK), (182 * BIG, BRASS)):
            draw.pieslice((width / 2 - size, y - size, width / 2 + size, y + size), 180 + math.degrees(a), 180 + math.degrees(b), fill=tint)
        x2, y2 = width / 2 - math.cos(a) * reach, y - math.sin(a) * reach
        draw.line((width / 2, y, x2, y2), fill=INK, width=5 * BIG)
    fan(draw, width / 2, y, [(150 * BIG, INK), (142 * BIG, RUST), (90 * BIG, INK), (82 * BIG, CREAM), (40 * BIG, INK)])
    for x, start in ((edge, 0), (width - edge, 90)):
        for radius, tint in ((130, INK), (122, BRASS), (100, INK), (92, RUST), (50, INK)):
            radius *= BIG
            draw.pieslice((x - radius, edge - radius, x + radius, edge + radius), start, start + 90, fill=tint)
    draw.rectangle((0, height - edge + 6 * BIG, width, height - 20 * BIG), fill=INK)
    return grain(small(picture))


def veins(picture, count, tint, seed):
    local = random.Random(seed)
    layer = Image.new("L", picture.size, 0)
    draw = ImageDraw.Draw(layer)
    for _ in range(count):
        x, y, angle = local.uniform(0, picture.width), local.uniform(0, picture.height), local.uniform(0, math.tau)
        for _ in range(60):
            angle += local.uniform(-0.45, 0.45)
            x2, y2 = x + math.cos(angle) * 22, y + math.sin(angle) * 22
            draw.line((x, y, x2, y2), fill=local.randint(20, 120), width=local.choice((1, 1, 2, 4)))
            x, y = x2, y2
    layer = layer.filter(ImageFilter.GaussianBlur(1.6))
    picture.paste(Image.new("RGB", picture.size, tint), mask=layer)


def bath_floor():
    """A sunburst cut from black, cream and green marble with brass between."""
    size = 1024 * BIG
    cream, cream_dim, green, black = (196, 184, 160), (172, 160, 138), (38, 70, 60), (24, 25, 27)
    stones = {}
    for name, tint, vein in (("cream", cream, (146, 128, 100)), ("dim", cream_dim, (128, 110, 86)), ("green", green, (120, 150, 132)), ("black", black, (130, 124, 112))):
        stones[name] = Image.new("RGB", (size, size), tint)
        veins(stones[name], 46, vein, name)
    picture = stones["cream"].copy()
    lines = []

    def lay(stone, draw_shape):
        mask = Image.new("L", (size, size), 0)
        draw_shape(ImageDraw.Draw(mask))
        picture.paste(stones[stone], mask=mask)

    middle = size / 2
    lay("black", lambda d: d.rectangle((0, 0, size, size), fill=255))
    lay("cream", lambda d: d.rectangle((60 * BIG, 60 * BIG, size - 60 * BIG, size - 60 * BIG), fill=255))
    ring = lambda r: (lambda d: d.ellipse((middle - r * BIG, middle - r * BIG, middle + r * BIG, middle + r * BIG), fill=255))
    for corner in range(4):
        cx, cy = (60 * BIG if corner % 2 == 0 else size - 60 * BIG), (60 * BIG if corner < 2 else size - 60 * BIG)
        for r, stone in ((230, "green"), (170, "cream"), (120, "black"), (60, "cream")):
            box = (cx - r * BIG, cy - r * BIG, cx + r * BIG, cy + r * BIG)
            start = {0: 0, 1: 90, 2: 270, 3: 180}[corner]
            lay(stone, lambda d, b=box, s=start: d.pieslice(b, s, s + 90, fill=255))
            lines.append(("arc", box, start, start + 90))
    lay("black", ring(420))
    lay("cream", ring(404))
    lines += [("ring", 420), ("ring", 404), ("ring", 330), ("ring", 120)]
    points = 32
    for i in range(points):
        a, b = math.tau * i / points, math.tau * (i + 1) / points
        far = 396 * BIG if i % 2 == 0 else 330 * BIG
        shape = [(middle, middle), (middle + math.cos(a) * 330 * BIG, middle + math.sin(a) * 330 * BIG),
                 (middle + math.cos((a + b) / 2) * far, middle + math.sin((a + b) / 2) * far), (middle + math.cos(b) * 330 * BIG, middle + math.sin(b) * 330 * BIG)]
        lay("green" if i % 2 == 0 else "dim", lambda d, s=shape: d.polygon(s, fill=255))
        lines.append(("line", shape[1], (middle, middle)))
    lay("black", ring(120))
    lay("cream", ring(70))
    draw = ImageDraw.Draw(picture)
    for line in lines:
        if line[0] == "ring":
            r = line[1] * BIG
            draw.ellipse((middle - r, middle - r, middle + r, middle + r), outline=BRASS, width=4 * BIG)
        elif line[0] == "arc":
            draw.arc(line[1], line[2], line[3], fill=BRASS, width=4 * BIG)
        else:
            x, y = line[1]
            draw.line((x, y, middle + (x - middle) * 0.37, middle + (y - middle) * 0.37), fill=BRASS, width=2 * BIG)
    draw.rectangle((60 * BIG, 60 * BIG, size - 60 * BIG, size - 60 * BIG), outline=BRASS, width=5 * BIG)
    return small(picture)


def dial(marks, numbers, name, points):
    picture, draw = sheet(256, 256, (232, 222, 198))
    c = 128 * BIG
    draw.ellipse((6 * BIG, 6 * BIG, 250 * BIG, 250 * BIG), outline=INK, width=3 * BIG)
    draw.ellipse((44 * BIG, 44 * BIG, 212 * BIG, 212 * BIG), outline=BRASS, width=2 * BIG)
    for i in range(marks):
        a = math.tau * i / marks
        long = i % (marks // len(numbers)) == 0
        r1, r2 = 118 * BIG, (102 if long else 110) * BIG
        draw.line((c + math.sin(a) * r1, c - math.cos(a) * r1, c + math.sin(a) * r2, c - math.cos(a) * r2), fill=INK, width=(4 if long else 2) * BIG)
    for i, number in enumerate(numbers):
        a = math.tau * i / len(numbers)
        draw.text((c + math.sin(a) * 88 * BIG, c - math.cos(a) * 88 * BIG), number, font=font("deco", points * BIG), fill=INK, anchor="mm")
    draw.text((c, 162 * BIG), name, font=font("serif", 13 * BIG), fill=(90, 70, 50), anchor="mm")
    return small(picture)


def towers(draw, width, horizon, tint, count, low, high, seed, lit=None, base=None, step=True):
    """A row of stepped roofs. `lit` is (chance, tint, size) for windows."""
    local = random.Random(seed)
    x = -local.uniform(0, 40) * BIG
    while x < width:
        w = local.uniform(0.7, 1.4) * width / count
        h = local.uniform(low, high) * BIG
        top = horizon - h
        draw.rectangle((x, top, x + w, base or horizon + 4000), fill=tint)
        if step:
            for level in range(local.choice((0, 1, 2, 3))):
                inset = w * 0.16 * (level + 1)
                if w - 2 * inset > 4:
                    draw.rectangle((x + inset, top - h * 0.09 * (level + 1), x + w - inset, top + 4), fill=tint)
                    if level == 2:
                        draw.line((x + w / 2, top - h * 0.27, x + w / 2, top - h * 0.5), fill=tint, width=3 * BIG)
        if lit:
            chance, glow, dot = lit
            wx = x + 6 * BIG
            while wx < x + w - 8 * BIG:
                wy = top + 8 * BIG
                while wy < horizon + 200 * BIG:
                    if local.random() < chance:
                        draw.rectangle((wx, wy, wx + dot * BIG, wy + dot * 1.6 * BIG), fill=glow)
                    wy += dot * 4 * BIG
                wx += dot * 3 * BIG
        x += w + local.uniform(-2, 6) * BIG


def gradient(width, height, top, bottom):
    strip = Image.new("RGB", (1, height * BIG))
    for y in range(height * BIG):
        t = y / (height * BIG)
        strip.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))
    return strip.resize((width * BIG, height * BIG))


def puzzle():
    """The city at blue hour with a single window lit. That window is on the lost piece."""
    width, height = 960, 640
    picture = gradient(width, height, (24, 38, 58), (128, 122, 118))
    draw = ImageDraw.Draw(picture)
    for ray in range(-9, 10):
        a = math.radians(ray * 9.5)
        x, y = 480 * BIG, 470 * BIG
        if ray % 2 == 0:
            draw.polygon([(x, y), (x + math.sin(a - 0.06) * 1300, y - math.cos(a - 0.06) * 1300), (x + math.sin(a + 0.06) * 1300, y - math.cos(a + 0.06) * 1300)], fill=(46, 62, 78))
    draw.ellipse((690 * BIG, 60 * BIG, 790 * BIG, 160 * BIG), fill=(214, 200, 168))
    draw.ellipse((716 * BIG, 50 * BIG, 806 * BIG, 140 * BIG), fill=(40, 56, 74))
    dark = (0.75, (22, 30, 40), 4)
    towers(draw, width * BIG, 430 * BIG, (72, 86, 98), 17, 60, 210, 3, (0.8, (60, 73, 85), 4))
    towers(draw, width * BIG, 500 * BIG, (44, 58, 70), 12, 90, 270, 8, (0.8, (35, 47, 58), 5))
    # The tower in the middle, stepped, with a brass crown.
    for w, top in ((250, 400), (200, 300), (150, 190), (100, 120), (54, 80)):
        draw.rectangle(((480 - w / 2) * BIG, top * BIG, (480 + w / 2) * BIG, 700 * BIG), fill=(30, 42, 50))
        draw.line(((480 - w / 2) * BIG, top * BIG, (480 + w / 2) * BIG, top * BIG), fill=BRASS, width=3 * BIG)
    draw.line((480 * BIG, 80 * BIG, 480 * BIG, 18 * BIG), fill=BRASS, width=4 * BIG)
    for x in range(364, 600, 18):
        for y in range(128, 640, 24):
            edge = next(w for w, top in ((54, 80), (100, 120), (150, 190), (200, 300), (250, 400)) if y < {54: 120, 100: 190, 150: 300, 200: 400, 250: 900}[w])
            if abs(x + 4 - 480) < edge / 2 - 6:
                draw.rectangle((x * BIG, y * BIG, (x + 8) * BIG, (y + 13) * BIG), fill=(17, 25, 32))
    towers(draw, width * BIG, 640 * BIG, (17, 24, 30), 9, 40, 130, 21, dark)
    # One window, in the piece third from the left in the second row. See LOST in the jigsaw's script.
    glow = Image.new("L", picture.size, 0)
    gx, gy = 436, 232
    ImageDraw.Draw(glow).ellipse(((gx - 34) * BIG, (gy - 34) * BIG, (gx + 42) * BIG, (gy + 46) * BIG), fill=150)
    picture.paste((214, 140, 60), mask=glow.filter(ImageFilter.GaussianBlur(24)))
    ImageDraw.Draw(picture).rectangle((gx * BIG, gy * BIG, (gx + 9) * BIG, (gy + 14) * BIG), fill=(255, 226, 150))
    return grain(small(picture), 0.05)


def posters():
    """Three framed pictures side by side, each 384 by 512."""
    whole = Image.new("RGB", (1152, 512))
    # A crane under a brass moon.
    picture, draw = sheet(384, 512, (24, 47, 42))
    s = BIG
    fan(draw, 192 * s, 210 * s, [(150 * s, BRASS), (143 * s, (24, 47, 42)), (134 * s, (176, 146, 88)), (126 * s, (201, 186, 152))], 0, 360)
    draw.polygon([(150 * s, 330 * s), (120 * s, 250 * s), (170 * s, 215 * s), (232 * s, 262 * s), (300 * s, 300 * s), (214 * s, 322 * s)], fill=INK)
    draw.line([(142 * s, 244 * s), (118 * s, 200 * s), (150 * s, 160 * s), (134 * s, 128 * s)], fill=INK, width=9 * s, joint="curve")
    draw.polygon([(126 * s, 134 * s), (142 * s, 122 * s), (142 * s, 140 * s), (86 * s, 140 * s)], fill=INK)
    draw.line((186 * s, 318 * s, 180 * s, 430 * s), fill=INK, width=4 * s)
    draw.line((204 * s, 318 * s, 222 * s, 372 * s, 196 * s, 392 * s), fill=INK, width=4 * s)
    for i in range(7):
        y = 420 + i * 12
        draw.line(((30 + i * 9) * s, y * s, (354 - i * 9) * s, y * s), fill=BRASS, width=2 * s)
    whole.paste(grain(small(picture), 0.05), (0, 0))
    # Two chairs and a lamp.
    picture, draw = sheet(384, 512, (201, 186, 152))
    draw.polygon([(192 * s, 70 * s), (30 * s, 400 * s), (354 * s, 400 * s)], fill=(222, 202, 150))
    draw.rectangle((0, 400 * s, 384 * s, 512 * s), fill=RUST)
    draw.rectangle((189 * s, 0, 195 * s, 60 * s), fill=INK)
    fan(draw, 192 * s, 96 * s, [(44 * s, INK), (36 * s, BRASS)])
    for side in (-1, 1):
        x = 192 + side * 84
        draw.pieslice(((x - 46) * s, 250 * s, (x + 46) * s, 342 * s), 180, 360, fill=GREEN)
        draw.rectangle(((x - 46) * s, 295 * s, (x + 46) * s, 400 * s), fill=GREEN)
        draw.rectangle(((x - 34) * s, 356 * s, (x + 34) * s, 392 * s), fill=(24, 47, 42) if side < 0 else (54, 92, 80))
        for foot in (-36, 30):
            draw.rectangle(((x + foot) * s, 398 * s, (x + foot + 7) * s, 424 * s), fill=INK)
    draw.text((192 * s, 466 * s), "THURSDAY", font=font("deco", 46 * s), fill=CREAM, anchor="mm")
    whole.paste(grain(small(picture), 0.05), (384, 0))
    # The tower from below.
    picture = gradient(384, 512, (38, 52, 62), (150, 120, 84))
    draw = ImageDraw.Draw(picture)
    for ray in range(-6, 7, 2):
        a = math.radians(ray * 11)
        draw.polygon([(192 * s, 140 * s), (192 * s + math.sin(a - 0.08) * 900, 140 * s - math.cos(a - 0.08) * 900), (192 * s + math.sin(a + 0.08) * 900, 140 * s - math.cos(a + 0.08) * 900)], fill=(62, 76, 80))
    for w, top in ((230, 330), (170, 230), (110, 150), (50, 100)):
        draw.polygon([((192 - w * 0.42) * s, top * s), ((192 + w * 0.42) * s, top * s), ((192 + w * 0.62) * s, 520 * s), ((192 - w * 0.62) * s, 520 * s)], fill=INK if w % 60 else (28, 40, 42))
        draw.line(((192 - w * 0.42) * s, top * s, (192 + w * 0.42) * s, top * s), fill=BRASS, width=4 * s)
        for line in range(-3, 4):
            draw.line(((192 + line * w * 0.12) * s, (top + 6) * s, (192 + line * w * 0.18) * s, 520 * s), fill=(70, 66, 50), width=2 * s)
    draw.line((192 * s, 100 * s, 192 * s, 30 * s), fill=BRASS, width=5 * s)
    draw.rectangle((184 * s, 176 * s, 199 * s, 198 * s), fill=(255, 220, 140))
    whole.paste(grain(small(picture), 0.05), (768, 0))
    return whole


# Stereoscope cards. Each is four see-through layers, far to near.
SEPIA = [(196, 176, 138), (150, 126, 90), (100, 78, 54), (52, 38, 28)]
LIGHT = (244, 224, 176)


def card(paint):
    whole = Image.new("RGBA", (1024, 576), (0, 0, 0, 0))
    for layer in range(4):
        picture, draw = sheet(512, 288, (*SEPIA[2], 0), "RGBA")
        paint(layer, draw, BIG)
        whole.paste(small(picture), (layer % 2 * 512, layer // 2 * 288))
    return whole.quantize(128, method=Image.Quantize.FASTOCTREE)


def full(draw, tint):
    draw.rectangle((0, 0, 512 * BIG, 288 * BIG), fill=tint)


def skyline(layer, draw, s):
    if layer == 0:
        full(draw, SEPIA[0])
        fan(draw, 360 * s, 210 * s, [(120 * s, (210, 192, 152)), (80 * s, (222, 206, 166)), (44 * s, LIGHT)], 0, 360)
        towers(draw, 512 * s, 220 * s, (172, 150, 112), 18, 20, 80, 5)
    elif layer == 1:
        towers(draw, 512 * s, 250 * s, SEPIA[1], 11, 40, 150, 6, (0.75, LIGHT, 2))
    elif layer == 2:
        towers(draw, 220 * s, 288 * s, SEPIA[2], 3, 60, 170, 9, (0.75, LIGHT, 3))
    else:  # The rail of the terrace, and the telescope.
        draw.rectangle((0, 236 * s, 512 * s, 243 * s), fill=SEPIA[3])
        for x in range(8, 512, 36):
            draw.rectangle((x * s, 240 * s, (x + 4) * s, 288 * s), fill=SEPIA[3])
        draw.line((392 * s, 190 * s, 470 * s, 150 * s), fill=SEPIA[3], width=16 * s)
        for foot in (404, 432, 462):
            draw.line((432 * s, 172 * s, foot * s, 288 * s), fill=SEPIA[3], width=5 * s)


def lift(layer, draw, s):
    if layer == 0:
        full(draw, SEPIA[3])
        draw.rectangle((196 * s, 40 * s, 316 * s, 250 * s), fill=LIGHT)
        draw.rectangle((206 * s, 96 * s, 306 * s, 240 * s), fill=SEPIA[0])
        draw.rectangle((230 * s, 150 * s, 282 * s, 156 * s), fill=SEPIA[2])
    elif layer == 1:
        for x in (150, 300):
            draw.rectangle((x * s, 34 * s, (x + 62) * s, 252 * s), fill=SEPIA[1])
            fan(draw, (x + 31) * s, 252 * s, [(30 * s * k, SEPIA[2] if k % 2 else SEPIA[1]) for k in (5, 4, 3, 2, 1)])
    elif layer == 2:
        draw.rectangle((0, 0, 512 * s, 34 * s), fill=SEPIA[2])
        draw.rectangle((0, 0, 140 * s, 288 * s), fill=SEPIA[2])
        draw.rectangle((372 * s, 0, 512 * s, 288 * s), fill=SEPIA[2])
        draw.rectangle((0, 252 * s, 512 * s, 288 * s), fill=SEPIA[2])
        fan(draw, 256 * s, 30 * s, [(26 * s, LIGHT), (22 * s, SEPIA[3])])
        draw.text((256 * s, 19 * s), "80", font=font("deco", 18 * s), fill=LIGHT, anchor="mm")
    else:
        for x in (50, 462):
            draw.rectangle(((x - 22) * s, 218 * s, (x + 22) * s, 288 * s), fill=SEPIA[3])
            for a in range(-60, 61, 20):
                r = math.radians(a)
                draw.line((x * s, 220 * s, (x + math.sin(r) * 80) * s, (220 - math.cos(r) * 100) * s), fill=SEPIA[3], width=6 * s)


def arcade(layer, draw, s):
    if layer == 0:
        full(draw, SEPIA[2])
        draw.rectangle((0, 200 * s, 512 * s, 288 * s), fill=SEPIA[3])
        draw.text((256 * s, 60 * s), "ARCADE", font=font("deco", 58 * s), fill=LIGHT, anchor="mm")
    elif layer in (1, 2):
        for i, x in enumerate((70, 170, 342, 442) if layer == 1 else (10, 502)):
            w, h, y = (34, 130, 236) if layer == 1 else (62, 210, 288)
            tint = SEPIA[1] if layer == 1 else SEPIA[2]
            draw.polygon([((x - w) * s, y * s), ((x - w) * s, (y - h) * s), ((x + w) * s, (y - h) * s), ((x + w) * s, y * s)], fill=tint)
            draw.rectangle(((x - w * 0.75) * s, (y - h * 0.8) * s, (x + w * 0.75) * s, (y - h * 0.5) * s), fill=LIGHT if i != 2 else SEPIA[3])
            draw.rectangle(((x - w * 0.9) * s, (y - h * 0.97) * s, (x + w * 0.9) * s, (y - h * 0.85) * s), fill=SEPIA[0])
            draw.rectangle(((x - w * 1.05) * s, (y - h * 0.44) * s, (x + w * 1.05) * s, (y - h * 0.38) * s), fill=SEPIA[3])
        if layer == 1:
            draw.text((342 * s, 141 * s), "IVY", font=font("terminal", 20 * s), fill=LIGHT, anchor="mm")
    else:  # A stool, turned as if somebody just got up.
        draw.ellipse((216 * s, 214 * s, 296 * s, 234 * s), fill=(66, 48, 34))
        for x in (230, 256, 284):
            draw.line((x * s, 226 * s, (256 + (x - 256) * 1.5) * s, 288 * s), fill=SEPIA[3], width=6 * s)


def table(layer, draw, s):
    if layer == 0:
        full(draw, SEPIA[1])
        for x in (60, 200, 340):
            draw.rectangle((x * s, 20 * s, (x + 112) * s, 180 * s), fill=SEPIA[0])
            draw.rectangle(((x + 54) * s, 20 * s, (x + 58) * s, 180 * s), fill=SEPIA[1])
    elif layer == 1:
        for x in (130, 382):
            fan(draw, x * s, 140 * s, [(40 * s, SEPIA[2]), (32 * s, SEPIA[1])])
            draw.rectangle(((x - 40) * s, 138 * s, (x + 40) * s, 230 * s), fill=SEPIA[2])
    elif layer == 2:
        draw.polygon([(60 * s, 200 * s), (452 * s, 200 * s), (512 * s, 250 * s), (0, 250 * s)], fill=LIGHT)
        draw.rectangle((0, 250 * s, 512 * s, 288 * s), fill=SEPIA[0])
        for x in (150, 362):
            draw.ellipse(((x - 40) * s, 210 * s, (x + 40) * s, 236 * s), fill=SEPIA[1])
            draw.ellipse(((x - 30) * s, 212 * s, (x + 30) * s, 231 * s), fill=LIGHT)
    else:
        for x, h in ((236, 100), (256, 124), (276, 100)):
            draw.rectangle(((x - 3) * s, (232 - h) * s, (x + 3) * s, 232 * s), fill=(214, 196, 156))
            draw.ellipse(((x - 4) * s, (232 - h - 16) * s, (x + 4) * s, (232 - h) * s), fill=(255, 244, 206))
        draw.rectangle((222 * s, 230 * s, 290 * s, 240 * s), fill=SEPIA[3])
        for x in (206, 310):
            draw.polygon([((x - 12) * s, 170 * s), ((x + 12) * s, 170 * s), ((x + 3) * s, 196 * s), ((x + 3) * s, 236 * s), ((x + 12) * s, 241 * s), ((x - 12) * s, 241 * s), ((x - 3) * s, 236 * s), ((x - 3) * s, 196 * s)], fill=(120, 96, 66))


def dome(layer, draw, s):
    if layer == 0:
        full(draw, (74, 58, 42))
        local = random.Random(1)
        for _ in range(130):
            x, y = local.uniform(0, 512), local.uniform(0, 200)
            draw.ellipse((x * s, y * s, (x + 1.8) * s, (y + 1.8) * s), fill=SEPIA[0])
        towers(draw, 512 * s, 230 * s, (52, 40, 30), 16, 10, 60, 14)
        draw.rectangle((268 * s, 214 * s, 271 * s, 219 * s), fill=(255, 236, 170))
    elif layer == 1:
        for x in range(0, 513, 64):
            draw.rectangle(((x - 3) * s, 0, (x + 3) * s, 240 * s), fill=SEPIA[3])
        draw.rectangle((0, 100 * s, 512 * s, 105 * s), fill=SEPIA[3])
        draw.rectangle((0, 238 * s, 512 * s, 288 * s), fill=SEPIA[2])
    elif layer == 2:
        draw.line((176 * s, 190 * s, 330 * s, 90 * s), fill=SEPIA[1], width=30 * s)
        draw.line((150 * s, 206 * s, 186 * s, 184 * s), fill=SEPIA[0], width=16 * s)
        draw.line((318 * s, 98 * s, 336 * s, 86 * s), fill=SEPIA[0], width=38 * s)
        for foot in (190, 256, 326):
            draw.line((254 * s, 140 * s, foot * s, 280 * s), fill=SEPIA[1], width=8 * s)
    else:
        draw.rectangle((20 * s, 190 * s, 110 * s, 200 * s), fill=SEPIA[3])
        draw.rectangle((26 * s, 130 * s, 36 * s, 288 * s), fill=SEPIA[3])
        draw.rectangle((96 * s, 196 * s, 104 * s, 288 * s), fill=SEPIA[3])
        draw.polygon([(400 * s, 236 * s), (500 * s, 236 * s), (490 * s, 226 * s), (410 * s, 226 * s)], fill=LIGHT)
        draw.rectangle((396 * s, 236 * s, 506 * s, 288 * s), fill=SEPIA[3])


def guest(layer, draw, s):
    if layer == 0:
        full(draw, SEPIA[1])
        for x in range(0, 512, 64):
            fan(draw, (x + 32) * s, 120 * s, [(30 * s, SEPIA[0]), (27 * s, SEPIA[1]), (18 * s, SEPIA[0]), (15 * s, SEPIA[1])])
        draw.rectangle((40 * s, 30 * s, 150 * s, 230 * s), fill=SEPIA[0])
        draw.rectangle((92 * s, 30 * s, 97 * s, 230 * s), fill=SEPIA[2])
        draw.rectangle((0, 230 * s, 512 * s, 288 * s), fill=SEPIA[2])
    elif layer == 1:
        fan(draw, 350 * s, 190 * s, [(110 * s, SEPIA[2]), (100 * s, SEPIA[0]), (70 * s, SEPIA[2]), (62 * s, SEPIA[0])])
        draw.rectangle((230 * s, 186 * s, 470 * s, 250 * s), fill=LIGHT)
        draw.rectangle((230 * s, 206 * s, 470 * s, 262 * s), fill=SEPIA[2])
    elif layer == 2:  # A small table with this very stereoscope on it.
        draw.rectangle((150 * s, 206 * s, 220 * s, 212 * s), fill=SEPIA[3])
        draw.rectangle((156 * s, 212 * s, 160 * s, 280 * s), fill=SEPIA[3])
        draw.rectangle((210 * s, 212 * s, 214 * s, 280 * s), fill=SEPIA[3])
        draw.rectangle((170 * s, 180 * s, 200 * s, 204 * s), fill=SEPIA[3])
        draw.rectangle((174 * s, 184 * s, 183 * s, 193 * s), fill=LIGHT)
        draw.rectangle((187 * s, 184 * s, 196 * s, 193 * s), fill=LIGHT)
    else:  # Seen from a doorway.
        draw.rectangle((0, 0, 34 * s, 288 * s), fill=SEPIA[3])
        draw.rectangle((478 * s, 0, 512 * s, 288 * s), fill=SEPIA[3])
        draw.rectangle((0, 0, 512 * s, 14 * s), fill=SEPIA[3])


def photo():
    """A chair and a hat on the terrace, and nobody."""
    picture = Image.new("RGBA", (480 * BIG, 326 * BIG), SEPIA[0])
    draw = ImageDraw.Draw(picture)
    towers(draw, 480 * BIG, 230 * BIG, (168, 146, 108), 15, 30, 110, 41, (0.7, LIGHT, 2))
    towers(draw, 480 * BIG, 260 * BIG, SEPIA[1], 9, 30, 120, 42, (0.8, LIGHT, 3))
    s = BIG
    draw.rectangle((0, 222 * s, 480 * s, 230 * s), fill=SEPIA[3])
    for x in range(6, 480, 30):
        draw.rectangle((x * s, 226 * s, (x + 4) * s, 290 * s), fill=SEPIA[3])
    draw.rectangle((0, 284 * s, 480 * s, 326 * s), fill=SEPIA[2])
    fan(draw, 300 * s, 210 * s, [(46 * s, SEPIA[3]), (38 * s, (74, 56, 40))])
    draw.rectangle((256 * s, 206 * s, 344 * s, 262 * s), fill=(66, 48, 36))
    for x in (258, 336):
        draw.rectangle((x * s, 258 * s, (x + 6) * s, 312 * s), fill=SEPIA[3])
    draw.ellipse((262 * s, 236 * s, 340 * s, 254 * s), fill=SEPIA[0])
    draw.pieslice((280 * s, 214 * s, 322 * s, 262 * s), 180, 360, fill=SEPIA[0])
    draw.rectangle((280 * s, 232 * s, 322 * s, 239 * s), fill=SEPIA[3])
    draw.polygon([(60 * s, 326 * s), (74 * s, 292 * s), (120 * s, 286 * s), (150 * s, 326 * s)], fill=(60, 44, 32))  # A shadow, from this side.
    return grain(small(picture).convert("RGB"), 0.12)


def puff():
    picture = Image.new("RGBA", (64, 64))
    for x in range(64):
        for y in range(64):
            d = min(math.hypot(x - 31.5, y - 31.5) / 31.5, 1.0)
            picture.putpixel((x, y), (255, 255, 255, round(255 * (1 - d) ** 2 * (1 + 2 * d))))
    return picture


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    jpg = {"rug": rug, "bath_floor": bath_floor, "puzzle": puzzle, "posters": posters, "photo": photo,
           "clock": lambda: dial(60, ["12", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11"], "Meridian", 30),
           "scale": lambda: dial(80, ["0", "40", "80", "120", "160", "200", "240", "280"], "pounds", 24)}
    for name, draw in jpg.items():
        draw().save(OUT / f"{name}.jpg", quality=84, optimize=True)
    for number, paint in enumerate((skyline, lift, arcade, table, dome, guest), 1):
        card(paint).save(OUT / f"card_{number}.png", optimize=True)
    puff().save(OUT / "puff.png")


if __name__ == "__main__":
    main()
