#!/usr/bin/env python3
"""Draws the framed posters in the mall's halls into art/textures/mall_atrium/. Needs Pillow."""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/mall_atrium"
W, H, S = 512, 768, 2
PLUM, CORAL, CREAM, TEAL, PINK, AMBER, CYAN, DARK = "#4a2246", "#eaa888", "#f4e4cc", "#1f8a86", "#d86c9c", "#f0b040", "#58e0d8", "#1d1f24"


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size * S)


def words(d, text, name, size, y, color, x=W / 2, anchor="mm"):
    d.multiline_text((x * S, y * S), text, font=font(name, size), fill=color, anchor=anchor, align="center", spacing=6 * S)


def dot(d, x, y, r, color, width=0):
    box = [(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S]
    d.ellipse(box, outline=color, width=width * S) if width else d.ellipse(box, fill=color)


def confetti(d, colors, seed):
    for i in range(26):
        x, y = (i * 197 + seed * 61) % W, (i * 331 + seed * 47) % H
        color, kind = colors[i % len(colors)], i % 3
        if kind == 0:
            dot(d, x, y, 9, color, 4)
        elif kind == 1:
            d.line([((x + k * 12) * S, (y + (k % 2) * 12) * S) for k in range(5)], fill=color, width=5 * S)
        else:
            d.polygon([(x * S, y * S), ((x + 20) * S, (y + 6) * S), ((x + 5) * S, (y + 22) * S)], fill=color)


def stay(d):
    confetti(d, [TEAL, PINK, AMBER], 1)
    d.rounded_rectangle([50 * S, 150 * S, 462 * S, 610 * S], 40 * S, fill=PLUM)
    for i in range(6):
        d.arc([(120 + i * 22) * S, (250 + i * 22) * S, (392 - i * 22) * S, (522 - i * 22) * S], 180, 360, fill=[CORAL, PINK, AMBER, CYAN, TEAL, CREAM][i], width=14 * S)
    words(d, "Perpetua", "script", 78, 205, CORAL)
    words(d, "STAY AS LONG\nAS YOU LIKE", "bold", 44, 470, CREAM)
    words(d, "Longer, if you can.", "sign_light", 25, 570, CYAN)


def hours(d):
    for i in range(9):
        d.rectangle([0, i * 90 * S, W * S, (i * 90 + 45) * S], fill="#246f70")
    dot(d, 256, 330, 190, CREAM)
    dot(d, 256, 330, 172, PLUM)
    for i in range(12):
        a = math.tau * i / 12
        dot(d, 256 + math.sin(a) * 145, 330 - math.cos(a) * 145, 9, AMBER)
    words(d, "WINTER\nHOURS", "round", 58, 330, CREAM)
    words(d, "Monday to Sunday\nAll of them", "sign", 40, 625, CREAM)


def fountain(d):
    for r in range(8):
        dot(d, 256, 480, 290 - r * 36, [PINK, CORAL, AMBER, CREAM, CYAN, TEAL, PLUM, DARK][r])
    for i in range(7):
        x = (i - 3) * 46
        d.arc([(256 + min(0, x)) * S, 270 * S, (256 + max(1, abs(x) if x > 0 else 1)) * S, 640 * S], 180, 360, fill="#f4f8ff", width=5 * S)
    words(d, "MEET ME AT\nTHE FOUNTAIN", "bold", 54, 130, PLUM)
    words(d, "You know which one.", "script", 42, 726, PLUM)


def gift(d):
    confetti(d, [CORAL, CYAN], 4)
    d.rounded_rectangle([70 * S, 250 * S, 442 * S, 490 * S], 22 * S, fill=PINK)
    d.rectangle([240 * S, 250 * S, 272 * S, 490 * S], fill=AMBER)
    d.rectangle([70 * S, 354 * S, 442 * S, 386 * S], fill=AMBER)
    for side in (-1, 1):
        dot(d, 256 + side * 38, 236, 36, AMBER, 14)
    d.rectangle([60 * S, 95 * S, 452 * S, 165 * S], fill=PLUM)
    d.rectangle([110 * S, 540 * S, 402 * S, 660 * S], fill=PLUM)
    words(d, "GIFT CARDS", "round", 60, 130, CREAM)
    words(d, "Never expire.\nNeither do we.", "sign", 42, 600, CREAM)


def soon(d):
    for i in range(18):
        for j in range(5):
            lit = (i * 7 + j * 3) % 11 == 0 or i == 0
            d.rectangle([(150 + j * 44) * S, (210 + i * 26) * S, (180 + j * 44) * S, (226 + i * 26) * S], fill=AMBER if lit else "#2c2f3c")
    words(d, "LEVEL 18", "bold", 76, 110, CORAL)
    words(d, "COMING SOON SINCE 1987", "sign", 30, 722, CREAM)


def stand(d):
    for i in range(10):
        x, y = 40 + i * 46, 600 - i * 40
        d.rectangle([x * S, y * S, (x + 46) * S, 660 * S], fill=[TEAL, "#1b7774"][i % 2])
    for x, y, color in ((180, 370, AMBER), (320, 278, PINK)):
        dot(d, x, y, 24, color)
        d.rounded_rectangle([(x - 22) * S, (y + 28) * S, (x + 22) * S, (y + 100) * S], 14 * S, fill=color)
    words(d, "STAND RIGHT\nWALK LEFT", "bold", 56, 110, PLUM)
    words(d, "Look down only once.", "sign_light", 32, 710, PLUM)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGB", (W * 6, H))
    for i, (draw, paper) in enumerate([(stay, CREAM), (hours, TEAL), (fountain, CREAM), (gift, PLUM), (soon, DARK), (stand, CORAL)]):
        page = Image.new("RGB", (W * S, H * S), paper)
        draw(ImageDraw.Draw(page))
        sheet.paste(page.resize((W, H), Image.LANCZOS), (i * W, 0))
    sheet.save(OUT / "posters.webp", quality=88)


if __name__ == "__main__":
    main()
