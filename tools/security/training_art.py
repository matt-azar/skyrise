#!/usr/bin/env python3
"""Draws the guards' classroom posters, four on a sheet. Needs Pillow.

  tools/security/training_art.py
"""
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
W, H = 512, 724
CREAM, INK, AMBER, GREEN, RED, SEA = "#e6dfc8", "#17211f", "#e0a040", "#3f6b5c", "#a2402c", "#7fa595"


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def words(d, text, y, size, color=INK, face="sign", x=W / 2, anchor="mm"):
    d.multiline_text((x, y), text, font=font(face, size), fill=color, anchor=anchor, align="center", spacing=8)


def limb(d, pts, w, color):
    d.line(pts, fill=color, width=w, joint="curve")
    for x, y in pts: d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=color)


def eye(d, x, y, r, iris=GREEN):
    pts = [(x + r * cos(pi * i / 30), y - r * .6 * sin(pi * i / 30)) for i in range(31)]
    pts += [(x - r * cos(pi * i / 30), y + r * .6 * sin(pi * i / 30)) for i in range(31)]
    d.polygon(pts, fill=CREAM, outline=INK, width=6)
    for part, c in ((.48, iris), (.26, INK)): d.ellipse([x - r * part, y - r * part, x + r * part, y + r * part], fill=c)
    d.ellipse([x + r * .05, y - r * .22, x + r * .2, y - r * .07], fill=CREAM)


def slogan():
    im = Image.new("RGB", (W, H), GREEN); d = ImageDraw.Draw(im)
    for i in range(24): # rays
        a, b = pi * 2 * i / 24, pi * 2 * (i + .5) / 24
        d.polygon([(256, 290), (256 + 900 * cos(a), 290 + 900 * sin(a)), (256 + 900 * cos(b), 290 + 900 * sin(b))], fill="#48766a")
    d.rectangle([176, 270, 336, 520], fill=INK)
    for y in range(290, 510, 34):
        for x in range(190, 326, 30): d.rectangle([x, y, x + 16, y + 18], fill=AMBER if (x * 7 + y) % 5 else "#2b3a36")
    eye(d, 256, 180, 150, SEA)
    d.rectangle([0, 540, W, H], fill=CREAM); words(d, "SOMEBODY IS\nLOOKING AFTER YOU.", 616, 45, RED); words(d, "Building Security", 694, 25, face="sign_light")
    return im


def posture():
    im = Image.new("RGB", (W, H), CREAM); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W, 104], fill=RED); words(d, "SIT LIKE YOU MEAN IT", 54, 43, CREAM)
    for left, good in ((0, False), (256, True)):
        d.rectangle([left + 14, 124, left + 242, 520], fill=SEA if good else "#cbb99a")
        c = INK; x = left + 84
        limb(d, [(x - 22, 300), (x - 22, 400), (x + 50, 400)], 12, "#6b4a30"); limb(d, [(x + 14, 400), (x + 14, 486)], 10, "#6b4a30")
        if good:
            limb(d, [(x, 382), (x + 2, 268)], 34, c); limb(d, [(x, 384), (x + 76, 384), (x + 76, 480)], 24, c); limb(d, [(x + 4, 280), (x + 40, 338), (x + 88, 332)], 16, c)
            d.ellipse([x - 26, 186, x + 32, 246], fill=c)
        else:
            limb(d, [(x + 26, 390), (x + 6, 330), (x + 34, 290)], 34, c); limb(d, [(x + 26, 390), (x + 96, 402), (x + 122, 480)], 24, c); limb(d, [(x + 30, 300), (x + 36, 380)], 16, c)
            d.ellipse([x + 32, 238, x + 90, 298], fill=c)
        words(d, "WATCHING" if good else "WAITING", 548, 28, GREEN if good else RED, x=left + 128)
    words(d, "The chair has a back.\nSo do you.", 632, 34, face="serif_bold"); words(d, "Training Office, form P-4", 700, 18, face="typed")
    return im


def tea():
    im = Image.new("RGB", (W, H), AMBER); d = ImageDraw.Draw(im)
    d.ellipse([66, 70, 446, 450], fill="#efd092")
    d.rounded_rectangle([146, 230, 332, 410], 26, fill=CREAM, outline=INK, width=8); d.arc([306, 262, 400, 364], -90, 90, fill=INK, width=18)
    d.rectangle([150, 262, 328, 284], fill="#8a4b22")
    for x in (190, 240, 290): limb(d, [(x + 10 * sin(i / 2.2), 212 - i * 7) for i in range(16)], 8, "#a8772c")
    eye(d, 240, 336, 58)
    d.line([(60, 466), (452, 466)], fill=INK, width=6)
    for x in (60, 452): d.line([(x, 446), (x, 486)], fill=INK, width=6)
    d.rectangle([200, 446, 312, 486], fill=AMBER); words(d, "20 IN.", 466, 30)
    words(d, "KEEP TEA FROM\nTHE EQUIPMENT", 560, 50); words(d, "A wet panel sees things.", 640, 30, face="serif_bold"); words(d, "The tea is not to be watched. It knows when to boil.", 692, 18, face="sign_light")
    return im


def blink():
    im = Image.new("RGB", (W, H), "#22312e"); d = ImageDraw.Draw(im)
    words(d, "HOW TO BLINK", 62, 58, AMBER)
    for i, (openness, label) in enumerate(((1.0, "1.  Both eyes open."), (.45, "2.  Tell a colleague."), (.02, "3.  Blink."), (1.0, "4.  Count the chairs again."))):
        y = 168 + i * 116
        r = 62; pts = [(110 + r * cos(pi * k / 24), y - r * .6 * openness * sin(pi * k / 24)) for k in range(25)] + [(110 - r * cos(pi * k / 24), y + r * .6 * sin(pi * k / 24)) for k in range(25)]
        d.polygon(pts, fill=CREAM)
        if openness > .2:
            d.ellipse([84, y - 26, 136, y + 26], fill=SEA); d.ellipse([97, y - 13, 123, y + 13], fill=INK)
            if openness < .9: d.polygon([(48, y - 40), (172, y - 40), (172, y - 10), (110, y - 16), (48, y - 10)], fill="#22312e")
        else:
            d.polygon(pts, fill=SEA)
            for k in range(5): d.line([(70 + k * 20, y + 26), (66 + k * 22, y + 48)], fill=SEA, width=5)
        words(d, label, y, 27, CREAM, x=196, anchor="lm")
    d.rectangle([40, 600, W - 40, 604], fill=AMBER); words(d, "Never both at once if you are\nthe only one on shift.", 654, 29, CREAM, face="serif_bold")
    return im


sheet = Image.new("RGB", (W * 2, H * 2))
for i, one in enumerate((slogan(), posture(), tea(), blink())): sheet.paste(one, (i % 2 * W, i // 2 * H))
sheet.save(ROOT / "art/textures/security/training_posters.png")
