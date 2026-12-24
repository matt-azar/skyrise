#!/usr/bin/env python3
"""Draws the camera workshop's test cards. Needs Pillow and NumPy.

  tools/security/workshop_art.py

workshop_card.png is the card the repaired cameras look at, and workshop_cards.png
is the sheet of four that hang on the wall.
"""
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/security"
PAPER, INK, AMBER, GREEN, RED = "#dcd8c6", "#16201e", "#e0a040", "#3f6b5c", "#8c3526"


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def words(d, text, at, size, color=INK, face="sign", anchor="mm"):
    d.text(at, text, font=font(face, size), fill=color, anchor=anchor)


def wedge(d, x, y, w, h, n=7):
    """Lines that close up: where they run together is as sharp as it gets."""
    for i in range(n):
        a, b = x + w * (i + .1) / n, x + w * (i + .6) / n
        m = x + w / 2
        d.polygon([(a, y), (b, y), (m + (b - m) * .22, y + h), (m + (a - m) * .22, y + h)], fill=INK)


def star(d, x, y, r, n=36):
    for i in range(n):
        a, b = 2 * pi * i / n, 2 * pi * (i + .5) / n
        d.polygon([(x, y), (x + r * cos(a), y + r * sin(a)), (x + r * cos(b), y + r * sin(b))], fill=INK)
    d.ellipse([x - r * .1, y - r * .1, x + r * .1, y + r * .1], fill=PAPER)


def eye(d, x, y, r, lid=INK):
    pts = [(x + r * cos(pi * i / 24), y - r * .55 * sin(pi * i / 24)) for i in range(25)]
    pts += [(x - r * cos(pi * i / 24), y + r * .55 * sin(pi * i / 24)) for i in range(25)]
    d.polygon(pts, fill="#efebdc", outline=lid, width=max(3, int(r * .06)))
    for part, color in ((.44, GREEN), (.24, INK)):
        d.ellipse([x - r * part, y - r * part, x + r * part, y + r * part], fill=color)
    d.ellipse([x + r * .06, y - r * .2, x + r * .2, y - r * .06], fill="#efebdc")


def card(w=1024, h=640):
    im = Image.new("RGB", (w, h), "#8d948c"); d = ImageDraw.Draw(im)
    for x in range(0, w + 1, 64): d.line([(x, 0), (x, h)], fill="#c9ccc0", width=3)
    for y in range(0, h + 1, 64): d.line([(0, y), (w, y)], fill="#c9ccc0", width=3)
    for i in range(16):
        for y in (0, h - 32): d.rectangle([i * 64, y, i * 64 + 63, y + 32], fill=INK if i % 2 else PAPER)
    d.ellipse([w / 2 - 270, h / 2 - 270, w / 2 + 270, h / 2 + 270], fill=PAPER, outline=INK, width=6)
    for i in range(10): # the gray steps
        v = int(16 + i * 24); d.rectangle([w / 2 - 200 + i * 40, 412, w / 2 - 160 + i * 40, 462], fill=(v, v, v))
    eye(d, w / 2, 250, 130)
    wedge(d, w / 2 - 238, 205, 74, 96); wedge(d, w / 2 + 164, 205, 74, 96)
    words(d, "BUILDING SECURITY", (w / 2, 110), 38, face="sign")
    words(d, "TEST CARD 4", (w / 2, 388), 30, face="sign")
    words(d, "If you can read this, it can read you.", (w / 2, 496), 23, face="sign_light")
    for x in (118, w - 118):
        star(d, x, 128, 74); star(d, x, h - 128, 74)
    for i, c in enumerate((AMBER, GREEN, RED, "#2d4d66")): d.rectangle([w / 2 - 128 + i * 64, 530, w / 2 - 64 + i * 64, 566], fill=c)
    im.save(OUT / "workshop_card.png")


def sheet():
    W, H = 512, 384
    im = Image.new("RGB", (W * 2, H * 2), PAPER)
    def new():
        c = Image.new("RGB", (W, H), PAPER); return c, ImageDraw.Draw(c)
    c, d = new() # 1931
    d.rectangle([10, 10, W - 10, H - 10], outline=INK, width=5); star(d, W / 2, H / 2 - 10, 140, 48)
    words(d, "CARD 1", (76, 36), 26, face="serif_bold"); words(d, "1931", (W - 60, 36), 26, face="serif_bold")
    words(d, "THE STAR. Do not look at it for longer than it looks at you.", (W / 2, H - 28), 18, face="serif"); im.paste(c, (0, 0))
    c, d = new() # a room drawn in perspective
    d.rectangle([0, 0, W, H], fill="#b9c2b4"); d.rectangle([150, 90, W - 150, 250], fill=PAPER, outline=INK, width=4)
    for a, b in (((0, 0), (150, 90)), ((W, 0), (W - 150, 90)), ((0, H), (150, 250)), ((W, H), (W - 150, 250))): d.line([a, b], fill=INK, width=4)
    d.rectangle([228, 160, 284, 250], fill=GREEN, outline=INK, width=4); d.ellipse([272, 202, 280, 210], fill=AMBER)
    d.line([(330, 250), (330, 200)], fill=INK, width=5); d.line([(330, 222), (358, 222)], fill=INK, width=5); d.line([(358, 222), (358, 250)], fill=INK, width=5)
    words(d, "CARD 2. AN EMPTY ROOM", (W / 2, 306), 27); words(d, "Note where the chair is.", (W / 2, 342), 22, face="sign_light"); im.paste(c, (W, 0))
    c, d = new() # bars
    for i, col in enumerate(("#efebdc", AMBER, "#6f9b8c", GREEN, "#a5604a", RED, "#2d4d66", INK)): d.rectangle([i * 64, 0, i * 64 + 64, 270], fill=col)
    for i in range(16): d.rectangle([i * 32, 270, i * 32 + 31, 300], fill=(i * 16, i * 16, i * 16))
    words(d, "CARD 3. COLOR", (W / 2, 326), 27); words(d, "For the cameras we can't afford.", (W / 2, 358), 21, face="sign_light"); im.paste(c, (0, H))
    c, d = new() # the letters chart
    for row, (text, size) in enumerate((("S", 92), ("O M E", 60), ("B O D Y", 42), ("I S  L O O K", 31), ("I N G  A F T E R", 22), ("Y O U", 15))):
        words(d, text, (W / 2, (62, 140, 200, 246, 283, 311)[row]), size, face="serif_bold")
    d.line([(60, 330), (W - 60, 330)], fill=RED, width=3); words(d, "CARD 5. Read down until it reads back.", (W / 2, 354), 19, face="sign_light"); im.paste(c, (W, H))
    im.save(OUT / "workshop_cards.png")


card(); sheet()
