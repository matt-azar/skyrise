#!/usr/bin/env python3
"""Draws the dining room's painting, "Supper, Level 80". Needs Pillow."""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent.parent / "art" / "textures" / "penthouse_kitchen"
WIDE, TALL, FINE = 1024, 640, 2


def supper():
    """A dark Deco city under a fan of moonlight. One window is lit."""
    dice = random.Random(80)
    width, height = WIDE * FINE, TALL * FINE
    picture = Image.new("RGB", (width, height), (17, 34, 36))
    draw = ImageDraw.Draw(picture)
    middle = (int(width * 0.36), int(height * 0.36))
    for i in range(48):  # Rays, in two greens and a thin line of brass.
        a, b = math.tau * i / 48, math.tau * (i + 1) / 48
        far = width * 1.2
        tint = (22, 47, 46) if i % 2 else (16, 36, 38)
        draw.polygon([middle, (middle[0] + far * math.cos(a), middle[1] + far * math.sin(a)),
                      (middle[0] + far * math.cos(b), middle[1] + far * math.sin(b))], fill=tint)
        draw.line([middle, (middle[0] + far * math.cos(a), middle[1] + far * math.sin(a))], fill=(66, 74, 52), width=2)
    for radius, tint in ((250, (30, 58, 55)), (205, (44, 74, 66)), (160, (196, 178, 128)), (150, (228, 214, 172))):
        draw.ellipse((middle[0] - radius, middle[1] - radius, middle[0] + radius, middle[1] + radius), fill=tint)

    def tower(x, wide, top, body, edge, windows):
        """A tower with three setbacks and a mast."""
        for step in range(3):
            w = wide * (1 - step * 0.26)
            y = top + (2 - step) * wide * 0.42
            draw.rectangle((x - w / 2, y, x + w / 2, height), fill=body)
            draw.rectangle((x - w / 2, y, x - w / 2 + w * 0.16, height), fill=edge)
            draw.line((x - w / 2, y, x + w / 2, y), fill=(150, 118, 66), width=4)
        draw.polygon([(x - wide * 0.12, top), (x + wide * 0.12, top), (x, top - wide * 0.5)], fill=edge)
        if windows:
            w = wide * 0.48
            for column in range(4):
                for row in range(int((height - top) / 34)):
                    wx, wy = x - w * 0.36 + column * w * 0.26, top + 24 + row * 34
                    draw.rectangle((wx, wy, wx + 9, wy + 17), fill=tuple(int(c * dice.uniform(0.7, 1.0)) for c in (16, 26, 30)))

    for i in range(15):
        tower(width * (i + 0.3) / 14, dice.randint(120, 190), height * dice.uniform(0.44, 0.62), (24, 46, 47), (34, 60, 58), False)
    for i in range(9):
        tower(width * (i + 0.5) / 8.6, dice.randint(170, 240), height * dice.uniform(0.5, 0.74), (30, 38, 42), (52, 58, 54), True)
    # The one that matters.
    x, top, wide = width * 0.71, height * 0.2, 330
    tower(x, wide, top, (58, 40, 32), (112, 70, 46), True)
    draw.rectangle((x - 30, top + 30, x + 30, top + 92), fill=(255, 206, 122))
    draw.rectangle((x - 2, top + 30, x + 2, top + 92), fill=(110, 66, 36))
    glow = Image.new("RGB", (width, height))
    ImageDraw.Draw(glow).ellipse((x - 120, top - 60, x + 120, top + 180), fill=(120, 74, 30))
    picture = ImageChops.add(picture, glow.filter(ImageFilter.GaussianBlur(60)))
    draw = ImageDraw.Draw(picture)
    # A long table in front, set for two at one end.
    draw.polygon([(0, height * 0.95), (width, height * 0.86), (width, height), (0, height)], fill=(64, 38, 26))
    draw.line((0, height * 0.95, width, height * 0.86), fill=(168, 130, 72), width=8)
    for px in (0.80, 0.92):
        py = height * (0.95 - 0.09 * px) + 34
        draw.ellipse((width * px - 74, py - 14, width * px + 74, py + 18), fill=(222, 212, 188), outline=(168, 130, 72), width=4)
    cx, cy = width * 0.86, height * 0.875
    draw.rectangle((cx - 5, cy - 92, cx + 5, cy), fill=(230, 220, 196))
    draw.polygon([(cx - 8, cy - 94), (cx + 8, cy - 94), (cx, cy - 130)], fill=(255, 200, 110))
    noise = Image.effect_noise(picture.size, 30).convert("RGB").filter(ImageFilter.GaussianBlur(1))
    return Image.blend(picture, noise, 0.07).resize((WIDE, TALL), Image.LANCZOS)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    supper().save(OUT / "supper.jpg", quality=86, optimize=True)
