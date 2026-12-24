#!/usr/bin/env python3
"""Draws the pictures of the hospital's children's ward: tools/hospital/children_art.py

All our own: the painted parade round the walls, the picture book "Who Counts the Lamb?",
the alphabet blocks, the giraffe that measures children, the shapes in the night light, and
the grain of plush and wool for the toys. Goes to art/textures/hospital_children/.

Needs cairosvg, numpy and Pillow. The fonts are the ones in art/fonts.
"""
import base64
import io
import math
from pathlib import Path

import cairosvg
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/hospital_children"
INK, COBALT, OX, BUTTER, CREAM, WHITE = "#2a2320", "#22459c", "#8c2f22", "#e9b444", "#f3e8cc", "#fbf5e6"
GRAY, BROWN, RUST, PINK, SKY = "#8392b4", "#a7682f", "#c4622a", "#dc968c", "#a9bbdc"
rng = np.random.default_rng(1951)


# --- Animals, in a box 100 wide and 100 tall, standing on y 100 and walking right

def e(x, y, rx, ry, fill, turn=0, more=""):
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{fill}" transform="rotate({turn} {x} {y})" {more}/>'


def p(d, fill="none", line=None, wide=2.4, more=""):
    ink = f'stroke="{line}" stroke-width="{wide}" stroke-linecap="round" stroke-linejoin="round"' if line else ""
    return f'<path d="{d}" fill="{fill}" {ink} {more}/>'


def eye(x, y, shut=False, r=1.9):
    return p(f"M{x-3},{y} q3,3 6,0", line=INK, wide=1.5) if shut else e(x, y, r, r * 1.15, INK) + e(x + .6, y - .8, .6, .6, WHITE)


def bandage(x, y, w, h, turn=0):
    cross = f'<rect x="{x-w*.09}" y="{y-h*.3}" width="{w*.18}" height="{h*.6}" fill="{COBALT}"/><rect x="{x-h*.3}" y="{y-w*.09}" width="{h*.6}" height="{w*.18}" fill="{COBALT}"/>'
    return f'<g transform="rotate({turn} {x} {y})"><rect x="{x-w/2}" y="{y-h/2}" width="{w}" height="{h}" rx="{h*.3}" fill="{WHITE}" stroke="{SKY}" stroke-width=".8"/>{cross}</g>'


def bear(shut=False, sling=True):
    s = e(38, 88, 9, 11, "#8a5324") + e(62, 88, 9.5, 11, BROWN) + e(67, 96, 9, 4.6, BROWN) + e(42, 96, 9, 4.6, "#8a5324")
    s += p("M30,62 C28,42 44,38 54,40 C70,42 74,62 70,78 C66,94 36,94 31,80 Z", BROWN) + e(58, 68, 11, 14, "#e3c48c")
    s += e(47, 13, 6.5, 6.5, BROWN) + e(47, 13, 3.4, 3.4, "#e3c48c") + e(71, 12, 6.5, 6.5, BROWN) + e(71, 12, 3.4, 3.4, "#e3c48c")
    s += e(60, 26, 18, 16, BROWN) + e(70, 31, 10, 7.6, "#e3c48c") + e(77, 27.5, 3.4, 2.6, INK) + p("M76,31 q0,4 -5,4", line=INK, wide=1.5) + eye(64, 23, shut)
    if sling:
        s += p("M40,48 L70,64 L46,74 Z", WHITE, SKY, 1) + p("M40,48 L56,41", line=WHITE, wide=3) + e(68, 65, 5.4, 5, BROWN)
    else:
        s += p("M44,50 C46,62 58,66 66,62", line="#8a5324", wide=9)
    return s


def rabbit(shut=False):
    s = p("M52,38 C44,14 48,2 53,3 C59,5 58,24 59,36 Z", "#e6d3b4") + p("M53,30 C49,16 51,9 53,9 C56,10 55,22 56,30 Z", PINK)
    s += p("M60,36 C62,14 72,4 76,8 C80,13 72,28 68,40 Z", "#e6d3b4") + f'<g transform="rotate(20 70 20)"><rect x="63" y="14" width="14" height="9" rx="2" fill="{WHITE}"/></g>'
    s += e(24, 74, 7, 7, WHITE) + p("M26,80 C24,58 44,52 58,58 C70,64 68,86 58,92 L34,94 C28,92 26,88 26,80 Z", "#e6d3b4")
    s += e(38, 84, 14, 12, "#d8c09a") + p("M34,97 h24 a4,4 0 0 0 0,-7 h-16 Z", "#e6d3b4") + p("M60,80 C70,84 74,88 76,96 l-8,0 C66,90 62,88 56,86 Z", "#e6d3b4")
    s += e(65, 46, 14, 12.5, "#e6d3b4") + e(75, 49, 6.5, 5, WHITE) + e(79.5, 46.5, 2.2, 1.8, PINK) + eye(69, 43, shut)
    return s + p("M76,50 l12,-2 M76,52 l12,2", line=GRAY, wide=.8) + p("M56,58 q8,6 14,0", line=OX, wide=4)


def duck(shut=False):
    s = p("M46,88 v8 M58,88 v8", line=RUST, wide=3) + p("M42,99 l10,0 l-6,-5 Z M54,99 l12,0 l-7,-5 Z", RUST)
    s += p("M16,58 C24,66 34,62 44,60 C52,50 54,46 54,38 L74,38 C76,52 78,62 74,74 C68,92 34,94 24,78 C20,72 18,66 16,58 Z", BUTTER)
    s += e(64, 30, 14, 13, BUTTER) + p("M75,27 C84,26 88,30 90,33 C84,36 78,36 74,34 Z", RUST) + eye(67, 27, shut)
    s += p("M34,66 C44,58 58,62 62,70 C54,82 40,82 34,66 Z", COBALT) + p("M39,69 q8,8 18,2 M43,66 q7,6 15,2", line=CREAM, wide=1.4)
    return s + p("M54,46 q10,6 21,0", line=COBALT, wide=5) + p("M66,48 l4,12 l5,-3 Z", COBALT)


def elephant(shut=False, sick=True):
    s = p("M26,72 h14 v26 h-14 Z M60,72 h14 v26 h-14 Z", "#6c7a9e") + p("M16,58 C14,34 36,26 52,30 C70,30 78,44 76,62 L76,98 L62,98 L60,80 L44,80 L42,98 L28,98 L26,82 C20,76 16,68 16,58 Z", GRAY)
    s += p("M16,54 C8,58 8,68 6,74", line=GRAY, wide=2.6) + p("M4,72 l5,6 l-7,1 Z", INK)
    s += e(74, 36, 17, 16, GRAY) + p("M82,36 C98,42 90,62 96,72 C98,78 90,80 88,74 C84,62 88,56 78,50 Z", GRAY) + p("M56,22 C44,20 40,40 48,52 C56,60 68,48 66,34 Z", "#6c7a9e") + p("M56,28 C49,28 47,40 52,47 C57,50 62,42 61,34 Z", PINK)
    s += eye(79, 32, shut) + p("M78,49 q8,4 9,10 q-7,-2 -11,-6 Z", WHITE)
    s += p("M30,33 C44,28 56,29 62,34 L60,60 C48,66 34,64 26,58 Z", OX) + p("M28,54 C38,61 50,62 60,56", line=BUTTER, wide=2) + e(44, 45, 5, 5, BUTTER)
    return s + (bandage(90, 62, 15, 10, 8) if sick else "")


def giraffe(shut=False, scarf=True):
    s = p("M26,62 h8 v36 h-8 Z M56,62 h8 v36 h-8 Z", "#b9842e") + p("M20,58 C18,48 30,46 46,46 C54,44 58,36 60,18 L70,18 C70,40 72,52 70,64 L70,98 L62,98 L60,72 L36,72 L34,98 L26,98 L26,70 C22,68 20,64 20,58 Z", BUTTER)
    for x, y, r in ((30, 56, 5), (42, 53, 5.5), (54, 58, 6), (36, 66, 4), (48, 67, 4), (63, 50, 4.5), (65, 38, 3.6), (30, 82, 3), (66, 82, 3), (65, 27, 3)):
        s += e(x, y, r, r * .85, RUST, x * 7)
    s += p("M62,8 v-6 M68,8 v-6", line="#b9842e", wide=2) + e(62, 1.6, 2, 2, RUST) + e(68, 1.6, 2, 2, RUST) + p("M58,10 l-9,-2 l7,6 Z", BUTTER)
    s += p("M57,16 C56,6 68,5 74,9 L86,15 C89,19 85,22 80,21 L68,22 C60,24 58,20 57,16 Z", BUTTER) + e(84, 17.5, 1, 1, INK) + eye(69, 12, shut) + p("M20,56 q-6,8 -5,16", line="#b9842e", wide=2)
    if scarf:
        for y in (26, 32, 38, 44):
            s += p(f"M59,{y} q7,3 11.5,0", line=[COBALT, OX][y // 6 % 2], wide=5.6)
        s += p("M60,44 L52,66", line=COBALT, wide=6) + p("M52,66 l-3,5 M54,67 l-1,5", line=COBALT, wide=1.4)
    return s


def owl(shut=False, thermometer=False):
    s = p("M30,34 C28,22 28,16 30,10 C36,14 42,16 50,16 C58,16 64,14 70,10 C72,16 72,22 70,34 C78,58 74,92 50,96 C26,92 22,58 30,34 Z", BROWN)
    s += p("M36,52 C40,48 60,48 64,52 C70,72 62,88 50,90 C38,88 30,72 36,52 Z", "#e3c48c")
    for y in (60, 68, 76):
        for x in (42, 50, 58):
            s += p(f"M{x-4},{y} q4,6 8,0", line=BROWN, wide=1.6)
    s += e(40, 34, 11.5, 11.5, CREAM) + e(60, 34, 11.5, 11.5, CREAM) + (p("M34,34 q6,6 12,0 M54,34 q6,6 12,0", line=INK, wide=2) if shut else e(41, 34, 6, 6, BUTTER) + e(59, 34, 6, 6, BUTTER) + e(41.6, 34, 3, 3, INK) + e(59, 34, 3, 3, INK))
    s += p("M47,40 L53,40 L50,48 Z", RUST) + p("M28,46 C20,60 24,78 32,86 C36,72 34,58 28,46 Z M72,46 C80,60 76,78 68,86 C64,72 66,58 72,46 Z", "#7a4a1e") + p("M42,95 v4 M46,96 v3 M54,96 v3 M58,95 v4", line=BUTTER, wide=2.4)
    return s + (p("M52,45 L74,52", line=WHITE, wide=3) + p("M52,45 L62,48", line=OX, wide=1.4) if thermometer else "")


def goose(shut=False, nurse=True):
    s = p("M44,86 v10 M56,86 v10", line=RUST, wide=3) + p("M40,99 l12,0 l-7,-5 Z M52,99 l13,0 l-8,-5 Z", RUST)
    s += p("M8,56 C18,66 30,60 42,56 C56,52 60,44 60,30 L60,18 L72,18 C74,34 74,50 76,62 C76,82 56,90 40,88 C22,86 12,74 8,56 Z", WHITE, "#cfc6ae", 1)
    s += e(68, 16, 10.5, 9, WHITE) + p("M76,13 L91,18 L76,21 Z", RUST) + eye(70, 14, shut) + p("M22,66 C34,58 54,60 62,70 C52,82 32,82 22,66 Z", "#e2dac4") + p("M28,69 q12,8 26,2", line="#b8ae94", wide=1.4)
    if nurse:
        s += p("M57,12 L56,2 L74,1 L74,9 Z", WHITE, COBALT, 1.2) + p("M65,3.4 v5 M62.5,5.9 h5", line=COBALT, wide=1.6) + p("M59,34 L74,33 L77,60 C70,68 58,66 54,58 Z", COBALT) + p("M61,42 h9 M65.500,37.500 v9", line=WHITE, wide=2.6)
    else:
        s += p("M59,32 q8,4 14,0", line=COBALT, wide=5)
    return s


def mouse(shut=False):
    s = p("M22,88 C8,92 4,78 12,72", line=PINK, wide=2) + p("M20,84 C20,66 40,58 56,64 C68,68 78,78 86,84 C84,94 70,96 56,96 L30,96 C22,96 20,90 20,84 Z", "#a89e96")
    return s + e(54, 60, 10, 11, "#a89e96") + e(54, 61, 6.4, 7.4, PINK) + e(64, 62, 8, 9.6, "#998e86") + eye(74, 77, shut, 1.7) + e(86, 84, 2.4, 2.2, PINK) + p("M34,97 h8 M62,97 h8", line=PINK, wide=3)


def hedgehog(shut=False):
    spikes = "M80,84 " + " ".join(f"L{50+(34 if i%2 else 43)*math.cos(math.radians(a)):.1f},{86-(30 if i%2 else 39)*math.sin(math.radians(a)):.1f}" for i, a in enumerate(range(28, 181, 9)))
    return p(spikes + " L20,96 L70,96 Z", "#6e4526") + p("M62,70 C74,66 82,78 92,86 C90,94 76,96 62,96 Z", "#e3c48c") + e(92, 86, 2.8, 2.6, INK) + eye(77, 80, shut) + p("M34,97 h9 M62,97 h9", line="#e3c48c", wide=4) + bandage(44, 72, 20, 9, -28)


def whale(shut=False):
    s = p("M12,48 C6,38 8,30 4,24 C14,24 18,30 19,38 C22,30 28,28 34,30 C32,38 26,42 24,50 C34,44 58,38 76,46 C92,54 94,72 86,80 C70,90 36,88 24,72 C18,64 16,56 12,48 Z", COBALT)
    s += p("M28,76 C44,82 70,80 89,74 C86,84 70,88 56,87 C44,86 34,82 28,76 Z", CREAM) + p("M38,80 q8,3 14,3 M58,83 q10,1 18,-2", line=SKY, wide=1.2) + eye(78, 62, shut, 2.2) + p("M66,42 q-2,-12 -10,-12 M68,42 q2,-12 10,-13", line=SKY, wide=3)
    return s + e(36, 93, 6.5, 6.5, OX) + e(72, 93, 6.5, 6.5, OX) + e(36, 93, 2, 2, BUTTER) + e(72, 93, 2, 2, BUTTER)


def lamb(shut=False, cap=False):
    s = p("M34,78 v20 M44,80 v18 M58,80 v18 M66,78 v20", line=INK, wide=5)
    for x, y, r in ((28, 60, 11), (38, 50, 12), (52, 48, 13), (64, 54, 11), (68, 66, 11), (58, 74, 12), (42, 75, 13), (30, 71, 11), (48, 62, 18), (22, 64, 6)):
        s += e(x, y, r, r, WHITE, more=f'stroke="#d9cfb6" stroke-width=".7"')
    s += p("M66,38 C70,30 84,32 88,42 C92,52 86,58 80,58 C70,58 64,48 66,38 Z", "#4a3a36") + p("M67,40 C58,38 54,44 55,49 C62,50 66,47 69,44 Z", "#4a3a36")
    s += (p("M76,45 q3.5,3.500 7,0", line=CREAM, wide=1.6) if shut else e(79, 44, 2.8, 3.2, WHITE) + e(79.6, 44.4, 1.5, 1.8, INK)) + e(70, 33, 5, 5, WHITE) + e(76, 31, 5.5, 5, WHITE)
    return s + (p("M66,34 C70,20 84,22 86,34 Z", COBALT) + p("M70,26 C62,20 56,24 52,32", line=COBALT, wide=6) + e(51, 34, 4, 4, WHITE) + p("M65,34.500 L87,34.500", line=WHITE, wide=4) if cap else "")


def star(x, y, r, fill=BUTTER, turn=0):
    d = "M" + " L".join(f"{x + (r if i % 2 == 0 else r * .42) * math.sin(math.radians(turn + i * 36)):.2f},{y - (r if i % 2 == 0 else r * .42) * math.cos(math.radians(turn + i * 36)):.2f}" for i in range(10)) + " Z"
    return p(d, fill)


def moon(x, y, r, fill=BUTTER):
    return p(f"M{x},{y-r} A{r},{r} 0 1 0 {x+r},{y+r*.25} A{r*.8},{r*.8} 0 1 1 {x},{y-r} Z", fill)


def put(art, x, ground, size, flip=False):
    k = size / 100
    return f'<g transform="translate({x + (size if flip else 0)} {ground - size}) scale({-k if flip else k} {k})">{art}</g>'


def paint(svg, w, h, clear=False):
    raw = cairosvg.svg2png(bytestring=f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}">{svg}</svg>'.encode(), output_width=w * 2, output_height=h * 2)
    return Image.open(io.BytesIO(raw)).convert("RGBA").resize((w, h), Image.LANCZOS)


def printed(picture, amount=.09):
    """The unevenness of a stone print."""
    a = np.asarray(picture.convert("RGB")).astype(np.float32)
    h, w = a.shape[:2]
    grain = rng.standard_normal((h, w))
    wide = np.asarray(Image.fromarray(((rng.random((h // 16 + 2, w // 16 + 2))) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float32) / 255 - .5
    a *= 1 + amount * (grain * .22 + wide * .8)[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


# --- Pictures

def frieze():
    """Four strips, one after another round the room: poorly on the way in, well on the way out."""
    W, H, G = 1024, 256, 222
    ground = lambda i: "".join(p(f"M{x},{G} q16,-9 32,0", COBALT) for x in range(0, W, 32)) + f'<rect y="{G}" width="{W}" height="{H-G}" fill="{COBALT}"/><rect y="{H-22}" width="{W}" height="5" fill="{BUTTER}"/><rect width="{W}" height="12" fill="{COBALT}"/><rect y="17" width="{W}" height="4" fill="{OX}"/>'
    flower = lambda x, c: p(f"M{x},{G+2} v-22", line="#5b6b3a", wide=2.4) + "".join(e(x + 6 * math.cos(a), G - 24 + 6 * math.sin(a), 4.6, 4.6, c) for a in np.arange(5) * 1.2566) + e(x, G - 24, 3.4, 3.4, BUTTER)
    sign = p("M58,222 V96", line=BROWN, wide=8) + f'<rect x="14" y="70" width="150" height="38" rx="5" fill="{COBALT}" stroke="{WHITE}" stroke-width="3"/>' + p("M164,72 l22,17 l-22,17 Z", COBALT, WHITE, 3)
    balloon = p("M800,120 C806,150 796,170 806,190", line=INK, wide=1.6) + e(800, 86, 27, 32, OX) + e(791, 74, 6, 9, "#b8604f", 25) + p("M795,117 h10 l-5,-6 Z", OX)
    strips = [
        sign + flower(208, PINK) + put(bear(), 250, G + 3, 168) + put(mouse(), 432, G + 3, 74) + put(rabbit(), 548, G + 3, 168) + flower(742, WHITE) + put(duck(), 806, G + 3, 140) + flower(980, PINK),
        flower(30, WHITE) + put(elephant(), 66, G + 3, 190) + put(hedgehog(), 292, G + 3, 104) + flower(434, PINK) + put(goose(), 482, G + 3, 172) + flower(690, WHITE) + put(giraffe(), 740, G + 3, 196) + flower(976, PINK),
        put(owl(thermometer=True), 40, G + 3, 150) + flower(212, PINK) + put(whale(), 250, G + 3, 172) + p("M418,190 C440,204 452,200 470,196", line=INK, wide=1.6) + put(mouse(), 452, G + 3, 76) + flower(566, WHITE) + star(640, 74, 17) + star(706, 118, 10) + star(598, 124, 8) + put(lamb(), 640, G + 3, 150) + balloon + put(hedgehog(), 880, G + 3, 104),
        moon(90, 84, 42) + star(168, 60, 9) + star(196, 120, 13) + flower(60, WHITE) + put(bear(sling=False), 196, G + 3, 172) + put(goose(nurse=False), 384, G + 3, 150) + flower(560, PINK) + put(elephant(sick=False), 592, G + 3, 188) + put(duck(), 806, G + 3, 120) + star(890, 62, 12) + star(960, 96, 8) + put(mouse(), 930, G + 3, 70),
    ]
    sheet = Image.new("RGB", (W, H * 4))
    for i, art in enumerate(strips):
        one = paint(f'<rect width="{W}" height="{H}" fill="{CREAM}"/>' + ground(i) + art, W, H)
        if i == 0:
            ImageDraw.Draw(one).text((89, 89), "HOSPITAL", font=font("sign", 26), fill=WHITE, anchor="mm")
        sheet.paste(one.convert("RGB"), (0, H * i))
    printed(sheet, .07).save(OUT / "frieze.png")


BOOK = [ # Art on a square of 512, then words.
    ("night", lambda: star(80, 90, 12) + star(420, 60, 16) + star(330, 130, 8) + moon(150, 120, 42) + put(lamb(), 156, 400, 210), "Lamb could not sleep."),
    ("night", lambda: p("M250,150 C330,140 420,150 512,130 L512,160 C420,172 330,166 250,166 Z", BROWN) + put(owl(), 300, 160, 130) + put(lamb(), 60, 400, 200), "“Count sheep,” said Owl.\n“I <i>am</i> sheep,” said Lamb."),
    ("day", lambda: put(lamb(), 146, 400, 220) + star(410, 110, 40, OX), "So she counted herself. One.\nIt did not take long."),
    ("night", lambda: put(bear(shut=True, sling=False), 60, 400, 240) + put(lamb(), 320, 400, 130, True) + "".join(f'<g>{e(330+i*46, 170-i*8, 17, 19, BUTTER)}<rect x="{318+i*46}" y="{143-i*8}" width="24" height="9" rx="3" fill="{OX}"/></g>' for i in range(3)), "She counted Bear. Two.\nBear was counting honey."),
    ("day", lambda: put(elephant(sick=False), 60, 400, 320) + put(lamb(), 400, 400, 90, True), "Elephant took up\nthree, four and five."),
    ("night", lambda: put(giraffe(scarf=False), 120, 402, 372) + put(lamb(), 30, 400, 110) + star(70, 70, 14) + star(462, 190, 9) + star(110, 170, 8), "Giraffe was six. Then seven.\nThen eight. Still Giraffe."),
    ("day", lambda: p("M0,196 C120,180 330,200 512,176 L512,204 C330,226 120,208 0,224 Z", BROWN) + put(owl(), 160, 202, 180) + put(mouse(), 60, 400, 80) + put(rabbit(), 170, 400, 130) + put(duck(), 330, 400, 120, True), "“Nine,” said Owl. “Somebody\nhas to count me.”"),
    ("night", lambda: moon(410, 110, 46) + star(100, 80, 11) + star(200, 130, 8) + star(300, 60, 13) + p("M90,404 C110,330 400,330 420,404 Z", OX) + put(f'<g transform="rotate(-6 50 60)">{lamb(shut=True, cap=True)}</g>', 150, 392, 210), "And who counted Lamb?\nNobody. She was asleep."),
]


def book():
    pages = Image.new("RGB", (1024, 1024)), Image.new("RGB", (1024, 1024))
    for i, (time, art, words) in enumerate(BOOK):
        sky, land = ("#223a78", "#152657") if time == "night" else ("#f0d58c", "#c98f3a")
        svg = f'<rect width="512" height="512" fill="{CREAM}"/><clipPath id="c"><rect x="22" y="22" width="468" height="384" rx="26"/></clipPath><g clip-path="url(#c)"><rect width="512" height="512" fill="{sky}"/>' + p("M0,360 C120,330 300,350 512,336 L512,512 L0,512 Z", land) + art() + "</g>"
        one = paint(svg, 512, 512)
        draw = ImageDraw.Draw(one)
        lines = words.split("\n")
        for k, line in enumerate(lines):
            y = 452 + (k - (len(lines) - 1) / 2) * 40
            bits, x = line.replace("</i>", "<i>").split("<i>"), 0
            fonts = [font("serif", 32), font("serif_italic", 32)]
            x = 256 - sum(draw.textlength(b, fonts[j % 2]) for j, b in enumerate(bits)) / 2
            for j, bit in enumerate(bits):
                draw.text((x, y), bit, font=fonts[j % 2], fill=INK, anchor="lm")
                x += draw.textlength(bit, fonts[j % 2])
        pages[i // 4].paste(one.convert("RGB"), (512 * (i % 2), 512 * (i % 4 // 2)))
    for i, sheet in enumerate(pages):
        printed(sheet, .06).save(OUT / f"book_{i}.png")
    cover = paint(f'<rect width="512" height="512" fill="{OX}"/><rect x="26" y="26" width="460" height="460" rx="20" fill="none" stroke="{BUTTER}" stroke-width="6"/>' + e(256, 296, 170, 160, "#223a78") + moon(330, 220, 36) + star(170, 226, 11) + star(212, 190, 7) + put(lamb(), 150, 436, 210), 512, 512)
    draw = ImageDraw.Draw(cover)
    draw.text((256, 72), "WHO COUNTS", font=font("serif_bold", 52), fill=CREAM, anchor="mm")
    draw.text((256, 122), "THE LAMB?", font=font("serif_bold", 52), fill=CREAM, anchor="mm")
    draw.text((256, 466), "words & pictures by W. Bell, R.N.", font=font("serif_italic", 21), fill=CREAM, anchor="mm")
    printed(cover, .06).save(OUT / "book_cover.png")


def blocks():
    """Sixteen faces, four by four: letters and animals."""
    cells = [("H", OX), ("A", COBALT), ("L", OX), ("E", COBALT), ("B", BUTTER), ("E", OX), ("D", COBALT), ("S", OX), (bear, 0), (duck, 0), (owl, 0), (whale, 0), (lamb, 0), (mouse, 0), ("star", 0), ("moon", 0)]
    sheet = Image.new("RGB", (512, 512))
    for i, (what, color) in enumerate(cells):
        svg = f'<rect width="128" height="128" fill="#d9ab6c"/><rect x="9" y="9" width="110" height="110" rx="12" fill="{CREAM}" stroke="{color or COBALT}" stroke-width="5"/>'
        svg += put(what(), 24, 104, 80) if callable(what) else star(64, 66, 38) if what == "star" else moon(62, 64, 36) if what == "moon" else ""
        one = paint(svg, 128, 128)
        if color:
            ImageDraw.Draw(one).text((64, 65), what, font=font("serif_bold", 92), fill=color, anchor="mm")
        sheet.paste(one.convert("RGB"), (i % 4 * 128, i // 4 * 128))
    printed(sheet, .06).save(OUT / "blocks.png")


def growth():
    """A board 0.32 by 1.6 m, from 0.2 m above the floor: a giraffe as a ruler, in inches."""
    W, H = 256, 1024
    top, foot = 1.8, 0.2
    y = lambda m: (top - m) / (top - foot) * H
    s = f'<rect width="{W}" height="{H}" fill="{CREAM}"/><rect x="6" y="6" width="{W-12}" height="{H-12}" fill="none" stroke="{COBALT}" stroke-width="5"/>'
    s += '<g transform="translate(16 0)">' + p("M118,980 L118,860 C96,850 88,800 100,770 C118,740 150,720 152,640 L160,170 L206,170 L212,760 C224,800 216,840 214,860 L214,980 L190,980 L186,880 L146,880 L142,980 Z", BUTTER)
    for i in range(24):
        yy = 210 + i * 27
        s += e(168 + (i * 37) % 36, yy, 10 + i % 3 * 2, 9, RUST, i * 40)
    s += p("M166,120 v-44 M190,120 v-44", line="#b9842e", wide=8) + e(166, 72, 9, 9, RUST) + e(190, 72, 9, 9, RUST) + p("M210,128 l30,-10 l-20,28 Z", BUTTER)
    s += p("M208,180 C222,118 176,100 150,120 L112,144 C92,156 96,186 120,185 L160,190 C190,200 204,196 208,180 Z", BUTTER) + e(108, 160, 4, 4, INK) + e(160, 140, 7, 8, INK) + e(158, 137, 2.4, 2.4, WHITE) + p("M108,176 q14,6 28,2", line=INK, wide=3) + "</g>"
    s += p("M104,984 q18,-16 36,0 q18,-16 36,0 q18,-16 36,0 q18,-16 36,0 l0,22 l-144,0 Z", COBALT)
    one = paint(s, W, H)
    draw = ImageDraw.Draw(one)
    for inch in range(8, 71):
        at = y(inch * .0254)
        long = 46 if inch % 12 == 0 else 30 if inch % 6 == 0 else 14
        draw.line([(10, at), (10 + long, at)], fill=INK, width=4 if inch % 12 == 0 else 2)
        if inch % 6 == 0:
            draw.text((62 if inch % 12 == 0 else 46, at), f"{inch // 12} ft" if inch % 12 == 0 else str(inch), font=font("serif_bold", 26 if inch % 12 == 0 else 18), fill=OX if inch % 12 == 0 else INK, anchor="lm")
    printed(one, .06).save(OUT / "growth.png")


def night_sky():
    """Light through a pierced tin shade, for the ceiling: white where it shines."""
    N = 1024
    s = f'<rect width="{N}" height="{N}" fill="#000"/>'
    shapes = [lamb, whale, duck, rabbit, elephant, mouse]
    for i, art in enumerate(shapes):
        a = math.tau * i / 6
        x, yy = N / 2 + 330 * math.cos(a), N / 2 + 330 * math.sin(a)
        s += f'<g transform="translate({x} {yy}) rotate({math.degrees(a) + 90}) translate(-85 -85)">{put(art(), 0, 170, 170)}</g>'
    for i in range(70):
        a, r = i * 2.39996, 60 + 440 * math.sqrt((i + .5) / 70)
        if abs(r - 330) < 105 and abs(((a / math.tau * 6 + .5) % 1) - .5) < .3:
            continue
        s += star(N / 2 + r * math.cos(a), N / 2 + r * math.sin(a), 7 + 13 * ((i * 7) % 5) / 5, "#fff", i * 31)
    s += moon(N / 2, N / 2, 52, "#fff")
    a = np.asarray(paint(s, N, N).convert("RGB")).astype(np.float32).max(-1)
    a = Image.fromarray(np.clip(a * 2.2, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.2))
    glow = np.asarray(a.filter(ImageFilter.GaussianBlur(14))).astype(np.float32)
    y, x = np.mgrid[0:N, 0:N]
    edge = np.clip((N / 2 - np.hypot(x - N / 2, y - N / 2)) / 60, 0, 1)
    Image.fromarray(np.clip((np.asarray(a) * .85 + glow * .35 + 6) * edge, 0, 255).astype(np.uint8)).save(OUT / "night_sky.png")


def grain():
    """Plush and wool, seen close: slopes in red and green, light and shade in blue. They repeat."""
    N = 256

    def soft(sx, sy, power=1.0):
        f = np.fft.fft2(rng.standard_normal((N, N)))
        ky, kx = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N, indexing="ij")
        a = np.fft.ifft2(f * np.exp(-((kx / sx) ** 2 + (ky / sy) ** 2) / 2)).real
        return a / a.std()

    def save(name, h, depth):
        dx, dy = (np.roll(h, 1, 1) - np.roll(h, -1, 1)) * depth, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * depth
        shade = np.clip(.5 + h / (np.abs(h).max() + 1e-6) * .5, 0, 1)
        Image.fromarray((np.clip(np.stack([dx * .5 + .5, dy * .5 + .5, shade], -1), 0, 1) * 255).astype(np.uint8)).save(OUT / f"{name}.png")

    save("plush", soft(60, 26) * .6 + soft(12, 12) * .8, .35)
    y, x = np.mgrid[0:N, 0:N] / N
    columns, rows = 8, 10 # Stockinette: two leaning legs in every stitch.
    u, v = x * columns % 1, y * rows
    side = np.where(u < .5, 1, -1)
    w = np.abs(u - .5) * 2
    leg = (v + w * .55) % 1
    h = np.clip(1 - ((leg - .5) / .5) ** 2, 0, 1) ** .6 * np.clip(1 - ((w - .5) / .56) ** 2, 0, 1) ** .7
    save("wool", h * 3 + soft(70, 70) * .12, .45)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for make in (frieze, book, blocks, growth, night_sky, grain):
        make()
