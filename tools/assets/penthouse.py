#!/usr/bin/env python3
"""Draws the penthouse's wallpaper and rug: Art Deco fans and borders. Needs Pillow."""
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent.parent / "art" / "textures"


def wallpaper(size=512):
    """Overlapping fans that repeat in both directions, brass on deep green."""
    big = size * 2
    picture = Image.new("RGB", (big, big), (24, 47, 42))
    draw = ImageDraw.Draw(picture)
    width, height = big // 4, big // 8
    for row in range(-1, 11):
        for column in range(-1, 6):
            x = column * width + (width // 2 if row % 2 else 0)
            y = row * height + height
            for step, radius in enumerate(range(width // 2, 8, -18)):
                tint = (24, 47, 42) if step % 2 else (31, 58, 51)
                box = (x - radius, y - radius, x + radius, y + radius)
                draw.pieslice(box, 180, 360, fill=tint)
                draw.arc(box, 180, 360, fill=(142, 114, 62), width=3)
            for spoke in range(1, 8):
                angle = math.pi * spoke / 8
                draw.line((x + math.cos(angle) * 14, y - math.sin(angle) * 14,
                           x + math.cos(angle) * width * 0.21, y - math.sin(angle) * width * 0.21), fill=(142, 114, 62), width=2)
    return picture.resize((size, size), Image.LANCZOS)


def rug(size=1024):
    """One whole rug, twice as wide as it is deep."""
    width, height = size, size // 2
    green, ink, cream, rust, brass = (31, 62, 54), (19, 28, 30), (201, 186, 152), (134, 66, 44), (168, 134, 74)
    picture = Image.new("RGB", (width, height), ink)
    draw = ImageDraw.Draw(picture)
    for inset, tint in ((10, cream), (16, ink), (34, brass), (39, green)):
        draw.rectangle((inset, inset, width - inset, height - inset), fill=tint)
    for corner in ((39, 39), (width - 39, 39), (39, height - 39), (width - 39, height - 39)):
        for radius, tint in ((190, ink), (180, rust), (150, ink), (143, cream), (120, ink), (113, green), (80, ink), (74, brass), (44, ink)):
            layer = Image.new("L", picture.size, 0)
            ImageDraw.Draw(layer).ellipse((corner[0] - radius, corner[1] - radius, corner[0] + radius, corner[1] + radius), fill=255)
            inside = Image.new("L", picture.size, 0)
            ImageDraw.Draw(inside).rectangle((39, 39, width - 39, height - 39), fill=255)
            mask = Image.composite(layer, Image.new("L", picture.size, 0), inside)
            picture.paste(tint, mask=mask)
    draw = ImageDraw.Draw(picture)
    middle = (width // 2, height // 2)
    for radius, tint in ((150, ink), (142, cream), (134, ink), (126, rust), (90, ink), (84, green)):
        draw.polygon([(middle[0] - radius * 1.7, middle[1]), (middle[0], middle[1] - radius),
                      (middle[0] + radius * 1.7, middle[1]), (middle[0], middle[1] + radius)], fill=tint)
    for spoke in range(24):
        angle = math.tau * spoke / 24
        draw.line((*middle, middle[0] + math.cos(angle) * 84, middle[1] + math.sin(angle) * 50), fill=brass, width=3)
    noise = Image.effect_noise(picture.size, 38).filter(ImageFilter.GaussianBlur(0.7)).convert("RGB")
    return Image.blend(picture, noise, 0.09)


for name, picture in (("pent_wallpaper", wallpaper()), ("pent_rug", rug())):
    (ROOT / name).mkdir(parents=True, exist_ok=True)
    picture.save(ROOT / name / "color.jpg", quality=88)
