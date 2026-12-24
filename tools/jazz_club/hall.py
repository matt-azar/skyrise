#!/usr/bin/env python3
"""Draws the hall's wallpaper, its small printed things and the shadows of nobody.

  python3 tools/jazz_club/hall.py && tools/assets/compress.py art/textures/jazz_hall

prints.webp is one sheet for the whole hall. Its cells are listed in `CELLS`, and
game/props/jazz_club/hall/hall_print.gd has the same list.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/jazz_hall"
NIGHT, COPPER, CORAL, CREAM, INK = (24, 31, 62), (190, 116, 78), (217, 105, 79), (230, 218, 189), (22, 20, 26)
SHEET = 1024
# x, y, width and height in dots.
CELLS = {**{str(i + 1): (i % 6 * 128, i // 6 * 128, 128, 128) for i in range(12)},
         "dial": (768, 0, 256, 256), "matches": (0, 256, 256, 320), "dancing": (256, 256, 320, 480), "calisthenics": (576, 256, 320, 480),
         "wait": (0, 736, 512, 256), "lecture": (512, 736, 512, 256), "candy": (0, 576, 128, 128), "knob": (896, 256, 128, 128)}


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def middle(draw, box, y, words, face, fill):
    """Words in the middle of a box, made smaller if they would not fit."""
    name, size = face
    while font(name, size).getlength(words) > box[2] - 60:
        size -= 1
    draw.text((box[0] + box[2] / 2, box[1] + y), words, font=font(name, size), fill=fill, anchor="mm")


def frame(draw, box, back, line, inset=8, width=3):
    x, y, w, h = box
    draw.rectangle([x, y, x + w - 1, y + h - 1], fill=back)
    for k in (0, 7):
        draw.rectangle([x + inset + k, y + inset + k, x + w - 1 - inset - k, y + h - 1 - inset - k], outline=line, width=width if k == 0 else 1)


def rays(draw, x, y, r0, r1, a0, a1, n, fill, width=2):
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * i / (n - 1))
        draw.line([x + math.cos(a) * r0, y - math.sin(a) * r0, x + math.cos(a) * r1, y - math.sin(a) * r1], fill=fill, width=width)


def prints():
    sheet = Image.new("RGB", (SHEET, SHEET), NIGHT)
    draw = ImageDraw.Draw(sheet)
    for i in range(12):
        x, y, w, h = CELLS[str(i + 1)]
        draw.rectangle([x, y, x + w, y + h], fill=CREAM)
        draw.ellipse([x + 7, y + 7, x + w - 8, y + h - 8], outline=(150, 82, 52), width=5)
        draw.text((x + w / 2, y + h / 2 + 2), str(i + 1), font=font("deco", 74), fill=INK, anchor="mm")
    x, y, w, h = CELLS["dial"]
    draw.rectangle([x, y, x + w, y + h], fill=INK)
    draw.ellipse([x + 4, y + 4, x + w - 5, y + h - 5], fill=(208, 196, 168))
    for i in range(10):
        a = math.radians(60 + i * 30)
        cx, cy = x + 128 + math.cos(a) * 92, y + 128 - math.sin(a) * 92
        draw.ellipse([cx - 21, cy - 21, cx + 21, cy + 21], fill=(236, 228, 206), outline=(90, 80, 70), width=3)
        draw.text((cx, cy), str((i + 1) % 10), font=font("sign", 26), fill=INK, anchor="mm")
    draw.ellipse([x + 78, y + 78, x + 178, y + 178], fill=CREAM, outline=COPPER, width=4)
    draw.text((x + 128, y + 118), "The", font=font("script", 26), fill=INK, anchor="mm")
    draw.text((x + 128, y + 144), "LULL", font=font("deco", 32), fill=(160, 70, 50), anchor="mm")
    box = CELLS["matches"]
    frame(draw, box, NIGHT, COPPER)
    x, y, w, h = box
    rays(draw, x + w / 2, y + 170, 40, 100, 0, 180, 13, COPPER, 3)
    draw.pieslice([x + w / 2 - 34, y + 136, x + w / 2 + 34, y + 204], 180, 360, fill=CORAL)
    middle(draw, box, 200, "THE LULL", ("deco", 54), CREAM)
    middle(draw, box, 244, "behind the dry goods", ("script", 30), COPPER)
    middle(draw, box, 284, "Close cover before midnight", ("sign", 15), CREAM)
    for name, title, lines, foot in (("dancing", "DANCING", ("The Foxtrot", "The Lindy Hop"), "Stand here. Somebody will be along."),
                                     ("calisthenics", "HEALTH", ("Calisthenics", "for Quiet Minds"), "Flat shoes. No talking.")):
        box = CELLS[name]
        x, y, w, h = box
        night = name == "dancing"
        back, line, words = (NIGHT, COPPER, CREAM) if night else ((226, 216, 190), (70, 92, 74), INK)
        frame(draw, box, back, line)
        middle(draw, box, 60, title, ("deco", 62), CORAL if night else line)
        if night:
            for px, py, turn in ((120, 170, -14), (178, 205, 10), (128, 262, -6), (196, 292, 16)): # Footprints.
                foot_shape(draw, x + px, y + py, turn, CREAM, 0.9)
        else:
            for px in (95, 160, 225): # Three people holding their arms out.
                draw.ellipse([x + px - 11, y + 150, x + px + 11, y + 172], fill=line)
                draw.line([x + px - 30, y + 196, x + px + 30, y + 196], fill=line, width=7)
                draw.line([x + px, y + 172, x + px, y + 240], fill=line, width=9)
                draw.line([x + px - 16, y + 290, x + px, y + 238, x + px + 16, y + 290], fill=line, width=7)
        middle(draw, box, 350, lines[0], ("script", 46), words)
        middle(draw, box, 398, lines[1], ("script", 46), words)
        middle(draw, box, 446, foot, ("sign", 17), line)
    for name, back, line, big, small in (("wait", NIGHT, COPPER, "PLEASE WAIT", "to be seated"), ("lecture", (226, 216, 190), (70, 92, 74), "TONIGHT: FERNS", "a talk, with slides")):
        box = CELLS[name]
        frame(draw, box, back, line)
        middle(draw, box, 100, big, ("deco", 78), CREAM if name == "wait" else INK)
        middle(draw, box, 180, small, ("script", 58), CORAL if name == "wait" else line)
    x, y, w, h = CELLS["candy"]
    draw.rectangle([x, y, x + w, y + h], fill=(120, 90, 140))
    draw.text((x + 64, y + 44), "VIOLET", font=font("deco", 32), fill=CREAM, anchor="mm")
    draw.text((x + 64, y + 82), "DROPS", font=font("deco", 32), fill=CREAM, anchor="mm")
    x, y, w, h = CELLS["knob"]
    draw.rectangle([x, y, x + w, y + h], fill=INK)
    for a, word in ((150, "OFF"), (90, "BALL"), (30, "COLOR")):
        draw.text((x + 64 + math.cos(math.radians(a)) * 44, y + 74 - math.sin(math.radians(a)) * 50), word, font=font("sign", 19), fill=CREAM, anchor="mm")
    sheet.save(OUT / "prints.webp", quality=92)


def foot_shape(draw, x, y, turn, fill, k):
    points = [(-3.5, 14), (3, 14), (3.6, 8), (3, 2), (5, -5), (4.5, -11), (1.5, -15), (-2, -14.5), (-4.5, -9), (-4.2, -2), (-3.6, 6)]
    a = math.radians(turn)
    draw.polygon([(x + (px * math.cos(a) - py * math.sin(a)) * 2 * k, y + (px * math.sin(a) + py * math.cos(a)) * 2 * k) for px, py in points], fill=fill)


def paper():
    """Fans within fans, thin copper on blue. The picture repeats every 0.9 m."""
    big = 2048
    picture = Image.new("RGB", (big, big), (52, 66, 118))
    draw = ImageDraw.Draw(picture)
    r = big / 6
    for row in range(-1, 14):
        for column in range(-1, 5):
            x, y = column * 2 * r + (r if row % 2 else 0), row * r + r
            for size, fill in ((1.0, (128, 92, 88)), (0.975, (52, 66, 118)), (0.70, (96, 84, 104)), (0.685, (47, 60, 109)), (0.30, (128, 92, 88)), (0.275, (43, 55, 101))):
                draw.ellipse([x - r * size, y - r * size, x + r * size, y + r * size], fill=fill)
                if size == 0.975:
                    rays(draw, x, y, r * 0.70, r * 0.97, 10, 170, 9, (84, 82, 112), 5)
    picture = picture.resize((1024, 1024), Image.LANCZOS)
    grain = np.random.default_rng(3).normal(0, 2.5, (1024, 1024, 1))
    Image.fromarray(np.clip(np.asarray(picture, float) + grain, 0, 255).astype(np.uint8)).save(OUT / "paper.jpg", quality=88)


def shadows():
    """Three long shadows for the follow spot: a singer, a couple dancing, and somebody waving."""
    k = 3
    wide, high = 256, 512
    sheet = Image.new("L", (wide * 3 * k, high * k), 0)
    draw = ImageDraw.Draw(sheet)

    def at(i, *points):
        return [((i * wide + x) * k, y * k) for x, y in points]

    def limb(i, width, *points):
        dots = at(i, *points)
        draw.line(dots, fill=255, width=width * k, joint="curve")
        for x, y in dots:
            draw.ellipse([x - width * k / 2, y - width * k / 2, x + width * k / 2, y + width * k / 2], fill=255)

    def head(i, x, y, r=19):
        draw.ellipse([(i * wide + x - r) * k, (y - r * 1.2) * k, (i * wide + x + r) * k, (y + r * 1.2) * k], fill=255)

    def gown(i, x, y, lean=0):
        draw.polygon(at(i, (x - 26, y), (x + 26, y), (x + 17 + lean / 3, y + 88), (x + 30 + lean / 2, y + 170), (x + 52 + lean, y + 320), (x - 48 + lean, y + 320), (x - 30 + lean / 2, y + 170), (x - 17 + lean / 3, y + 88)), fill=255)

    head(0, 126, 92, 20); limb(0, 15, (128, 110), (128, 140)); gown(0, 128, 140); limb(0, 13, (106, 146), (84, 196), (112, 166)); limb(0, 13, (150, 146), (178, 204), (172, 256)); limb(0, 30, (112, 74), (144, 76))
    head(1, 92, 90); head(1, 146, 104, 18); limb(1, 44, (84, 144), (82, 250)); limb(1, 22, (74, 250), (64, 460)); limb(1, 22, (94, 250), (110, 456))
    gown(1, 154, 148, 26); limb(1, 13, (70, 134), (112, 176), (156, 190)); limb(1, 13, (176, 154), (214, 128), (236, 96)); limb(1, 13, (104, 134), (190, 122), (236, 96))
    head(2, 122, 96, 19); limb(2, 50, (122, 150), (122, 252)); limb(2, 23, (110, 254), (100, 460)); limb(2, 23, (134, 254), (150, 460)); limb(2, 15, (96, 138), (72, 200), (78, 262)); limb(2, 15, (148, 138), (190, 100), (196, 38)); limb(2, 9, (92, 76), (152, 76)); limb(2, 26, (110, 66), (134, 66))
    mask = sheet.resize((wide * 3, high), Image.LANCZOS)
    soft = np.asarray(mask.filter(ImageFilter.GaussianBlur(6)), float)
    firm = np.asarray(mask.filter(ImageFilter.GaussianBlur(1.6)), float)
    up = np.linspace(0, 1, high)[:, None] # Sharp at the feet, soft at the head.
    alpha = soft * (1 - up) + firm * up
    made = np.zeros((high, wide * 3, 4), np.uint8)
    made[..., 3] = np.clip(alpha, 0, 255)
    Image.fromarray(made).save(OUT / "shadows.png")


OUT.mkdir(parents=True, exist_ok=True)
paper()
prints()
shadows()
