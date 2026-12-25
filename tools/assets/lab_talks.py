#!/usr/bin/env python3
"""Draws the printed things of the secret lab's interview room, observation room and canteen
as one sheet, and writes where each one is on it. Needs Pillow and numpy.

  tools/assets/lab_talks.py     art/textures/lab_talks/ and data/secret_lab/talks_prints.json
"""
import json
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/lab_talks"
SIZE, TALL = 2048, 2432
IVORY, INK, SAND, DARK, CARD, YELLOW, MAGENTA, RED = "#e8e2d0", "#26241f", "#b7a27c", "#26282a", "#ece4cc", "#e0b01c", "#a81f6b", "#a03028"
sheet = Image.new("RGB", (SIZE, TALL), IVORY)
places, drawn = {}, {}
random.seed(51)


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def write(draw, at, text, name, size, color=INK, anchor="mm", wide=None, spacing=4):
    while wide and size > 8 and max(draw.textlength(line, font=font(name, size)) for line in text.split("\n")) > wide:
        size -= 1
    if "\n" in text:
        draw.multiline_text(at, text, font=font(name, size), fill=color, anchor=anchor, align="center" if anchor[0] == "m" else "left", spacing=spacing)
    else:
        draw.text(at, text, font=font(name, size), fill=color, anchor=anchor)


def add(id, picture):
    drawn[id] = picture


def lay_out():
    """Fills the sheet in rows, tallest first."""
    x, y, tall = 4, 4, 0
    for id, picture in sorted(drawn.items(), key=lambda one: -one[1].size[1]):
        w, h = picture.size
        if x + w + 4 > SIZE:
            x, y, tall = 4, y + tall + 6, 0
        assert y + h + 4 <= TALL, f"no room left for {id}"
        sheet.paste(picture, (x, y))
        places[id] = [x + 1, y + 1, w - 2, h - 2]
        x += w + 6
        tall = max(tall, h)
    return y + tall


def blank(w, h, color=CARD):
    picture = Image.new("RGB", (w, h), color)
    return picture, ImageDraw.Draw(picture)


def plate(id, text, w=300, h=70, back=DARK, ink=IVORY, face="sign", size=None, screws=True):
    picture, draw = blank(w, h, back)
    draw.rectangle((3, 3, w - 4, h - 4), outline=ink, width=2)
    if screws:
        for x in (13, w - 14):
            draw.ellipse((x - 5, h / 2 - 5, x + 5, h / 2 + 5), fill="#8b8e8e", outline="#55585a")
            draw.line((x - 4, h / 2 - 2, x + 4, h / 2 + 2), fill="#3a3c3e", width=1)
    write(draw, (w / 2, h / 2), text, face, size or int(h * 0.56), ink, wide=w - (50 if screws else 20))
    add(id, picture)


def card(id, title, text, w=330, h=220, back=CARD):
    picture, draw = blank(w, h, back)
    draw.rectangle((8, 8, w - 9, h - 9), outline=INK, width=2)
    write(draw, (w / 2, h * 0.29), title, "sign", int(h * 0.27), wide=w - 40)
    draw.line((30, h * 0.47, w - 30, h * 0.47), fill=INK, width=2)
    write(draw, (w / 2, h * 0.71), text, "typed", int(h * 0.125), wide=w - 36)
    add(id, picture)


# --- Big things first
def chalkboard():
    picture, draw = blank(760, 540, "#2c3a34")
    dust = Image.effect_noise((760, 540), 26).filter(ImageFilter.GaussianBlur(3))
    picture = Image.blend(picture, Image.merge("RGB", (dust, dust, dust)), 0.10)
    draw = ImageDraw.Draw(picture)
    chalk, soft = "#e9e6da", "#b9c4b8"
    write(draw, (380, 40), "INTERVIEW ROOM", "hand", 50, chalk)
    draw.line((40, 74, 720, 78), fill=soft, width=3)
    rows = [("Date", "Use", "Subject", "Observer"), ("Oct 9", "Practice 3", "Dell", "Halasz"), ("Oct 16", "Practice 5", "Rourke", "Vail"), ("Oct 23", "Practice 7", "Crane", "Halasz"),
            ("Nov 2", "Practice 11", "Vail", "Crane"), ("Nov 13", "Practice 12", "Halasz", "Okafor"), ("Nov 14", "Level test", "none", "Okafor"), ("Nov 15", "Interview 1", "", "none")]
    for i, row in enumerate(rows):
        for x, words in zip((46, 200, 410, 580), row):
            write(draw, (x, 116 + i * 52), words, "hand", 40, soft if i == 0 else chalk, "lm")
    add("pool", picture)


def menu():
    picture, draw = blank(760, 540, "#1f2322")
    for y in range(0, 540, 9):
        draw.line((0, y, 760, y), fill="#181b1a", width=3)
    white, warm = "#f1ecdc", "#f0c860"
    write(draw, (380, 44), "CANTEEN", "sign", 64, warm)
    for i, (a, b) in enumerate((("COFFEE", "ALL DAY"), ("TOMATO SOUP", "11:30 TO 7:30"), ("GRILLED CHEESE", "SELF-SERVICE"), ("TOAST", "SELF-SERVICE"), ("PIE", "CHERRY, APPLE, LEMON"), ("MILK", "REFRIGERATOR"), ("GELATIN", "REFRIGERATOR"))):
        y = 116 + i * 52
        write(draw, (44, y), a, "sign", 42, white, "lm")
        write(draw, (716, y), b, "sign", 42, white, "rm")
        x0, x1 = 58 + draw.textlength(a, font=font("sign", 42)), 700 - draw.textlength(b, font=font("sign", 42))
        for x in np.arange(x0, x1, 16):
            draw.ellipse((x, y + 10, x + 4, y + 14), fill="#77756a")
    write(draw, (380, 502), "NO CHARGE TO STAFF", "sign", 34, "#b9b4a2")
    add("menu", picture)


def chess():
    picture, draw = blank(520, 520, "#5a4a34")
    for r in range(8):
        for f in range(8):
            draw.rectangle((36 + f * 56, 36 + r * 56, 91 + f * 56, 91 + r * 56), fill="#b3a47e" if (r + f) % 2 == 0 else "#61745a")
    for i in range(8):
        for y in (18, 502):
            write(draw, (64 + i * 56, y), "abcdefgh"[i], "sign", 26, "#e8dcb8")
        for x in (18, 502):
            write(draw, (x, 64 + i * 56), str(8 - i), "sign", 26, "#e8dcb8")
    draw.rectangle((34, 34, 485, 485), outline="#2e261a", width=2)
    add("chess", picture)


def snax():
    picture, draw = blank(520, 230, "#8f3a2c")
    draw.rectangle((0, 150, 520, 230), fill=IVORY)
    for i in range(14):
        draw.line((260, 230, 260 + math.cos(math.pi * i / 13) * 700, 230 - math.sin(math.pi * i / 13) * 700), fill="#a0483a", width=9)
    draw.rectangle((0, 156, 520, 230), fill=IVORY)
    write(draw, (264, 80), "SNACKERY", "round", 104, "#6b241a", wide=500)
    write(draw, (260, 76), "SNACKERY", "round", 104, "#f7eed6", wide=500)
    write(draw, (260, 193), "ALL ITEMS 5\u00a2", "sign", 44, "#6b241a", wide=490)
    add("snax", picture)


def porch():
    n = np.linspace(0, 1, 260)[:, None] * np.ones((1, 360))
    glow = np.exp(-(((np.arange(360) - 206) / 95.0) ** 2 + ((np.arange(260)[:, None] - 118) / 85.0) ** 2))
    base = np.stack([34 + 20 * n + 205 * glow, 34 + 18 * n + 165 * glow, 44 + 14 * n + 92 * glow], -1)
    picture = Image.fromarray(np.clip(base, 0, 255).astype("uint8"))
    draw = ImageDraw.Draw(picture)
    draw.polygon(((40, 78), (180, 30), (330, 78), (330, 92), (40, 92)), fill="#1c1a1c")
    for x in (62, 146, 304):
        draw.rectangle((x, 92, x + 9, 214), fill="#2c2623")
    draw.rectangle((40, 212, 336, 226), fill="#3a322a")
    draw.rectangle((60, 226, 316, 236), fill="#2a2520")
    draw.rectangle((214, 122, 262, 212), fill="#4a3022", outline="#1c1512", width=2)
    draw.ellipse((222, 164, 228, 170), fill="#d9b060")
    draw.rectangle((94, 122, 136, 170), fill="#241f22", outline="#6b5a48", width=3)
    draw.ellipse((199, 104, 213, 122), fill="#fff4cc")
    for y in range(178, 212, 7):
        draw.line((70, y, 140, y), fill="#4e443a", width=1)
    frame, d = blank(400, 330, "#efe9da")
    frame.paste(picture, (20, 20))
    write(d, (200, 305), "Dayton, Ohio, 1958", "hand", 32, "#3a4468")
    add("porch", frame)


def lake():
    picture, draw = blank(380, 240, "#e9dfc4")
    for y in range(120):
        t = y / 120
        draw.line((10, 10 + y, 369, 10 + y), fill=(int(110 + 120 * t), int(160 + 50 * t), int(190 - 10 * t)))
    draw.rectangle((10, 118, 369, 229), fill="#3f6c80")
    for i in range(90):
        x, y = random.randint(12, 340), random.randint(124, 226)
        draw.line((x, y, x + random.randint(8, 28), y), fill="#6f98a6", width=1)
    draw.polygon(((10, 118), (10, 96), (90, 82), (150, 104), (210, 98), (240, 118)), fill="#4c6048")
    draw.rectangle((292, 74, 306, 120), fill="#efe8d6")
    draw.polygon(((288, 74), (299, 60), (310, 74)), fill="#9c3428")
    draw.polygon(((270, 128), (330, 128), (322, 120), (278, 120)), fill="#6a6058")
    write(draw, (190, 34), "Greetings from Duluth", "script", 44, "#8f2c20", wide=330)
    add("lake", picture)


for make in (chalkboard, menu, chess, snax, porch, lake):
    make()


def back_of_card():
    picture, draw = blank(380, 240, "#eee6cf")
    draw.line((206, 20, 206, 220), fill=INK, width=2)
    draw.rectangle((318, 16, 362, 70), fill="#7a3a2c", outline="#f2ead6", width=3)
    write(draw, (340, 43), "4\u00a2", "sign", 28, "#f2ead6")
    for r in (30, 22):
        draw.ellipse((290 - r, 48 - r, 290 + r, 48 + r), outline="#44464a", width=2)
    write(draw, (290, 48), "NOV\n2", "sign", 15, "#44464a", spacing=0)
    write(draw, (292, 150), "Sgt. Dell\nThe Annex\n51st floor", "hand", 34, "#28365e")
    add("postcard", picture)


back_of_card()


# --- Dials
def meter(id, title, marks, red=0.75):
    picture, draw = blank(240, 160, "#efe8d2")
    for i in range(41):
        a = math.radians(140 - 100 * i / 40)
        inner = 104 if i % 5 else 94
        color = RED if i / 40 > red else INK
        draw.line((120 + math.cos(a) * inner, 158 - math.sin(a) * inner, 120 + math.cos(a) * 114, 158 - math.sin(a) * 114), fill=color, width=1 if i % 5 else 3)
    for i, mark in enumerate(marks):
        a = math.radians(140 - 100 * i / (len(marks) - 1))
        write(draw, (120 + math.cos(a) * 128, 158 - math.sin(a) * 128), mark, "sign", 18, INK)
    write(draw, (120, 110), title, "sign", 22)
    draw.rectangle((0, 0, 239, 159), outline=DARK, width=3)
    add(id, picture)


meter("vu", "LEVEL", ["20", "10", "5", "0", "+3"], 0.74)


def dial(id, marks, size=256, hands=None, minor=60, words=""):
    picture, draw = blank(size, size, "#f1ebd8")
    c = size / 2
    draw.ellipse((2, 2, size - 3, size - 3), outline=DARK, width=4)
    for i in range(minor):
        a = math.tau * i / minor
        big = i % 5 == 0
        r = c * (0.8 if big else 0.86)
        draw.line((c + math.sin(a) * r, c - math.cos(a) * r, c + math.sin(a) * c * 0.92, c - math.cos(a) * c * 0.92), fill=INK, width=4 if big else 1)
    for i, mark in enumerate(marks):
        a = math.tau * (i + 1) / len(marks)
        write(draw, (c + math.sin(a) * c * 0.64, c - math.cos(a) * c * 0.64), mark, "sign", int(size * 0.13))
    write(draw, (c, c * 1.32), words, "sign_light", int(size * 0.055), wide=size * 0.5)
    add(id, picture)


dial("clock", [str(i) for i in range(1, 13)], 256, words="")
dial("stopwatch", ["5", "10", "15", "20", "25", "30", "35", "40", "45", "50", "55", "60"], 220, words="SECONDS")


def radio_dial():
    picture, draw = blank(460, 120, "#2b2016")
    for y, marks, name in ((36, ("55", "70", "90", "110", "130", "160"), "KC"), (86, ("MUSIC", "WEATHER", "SHORT"), "")):
        for i, mark in enumerate(marks):
            write(draw, (50 + 360 * i / (len(marks) - 1), y), mark, "sign", 30, "#f3cf86")
    draw.line((24, 61, 436, 61), fill="#a8854a", width=2)
    for i in range(37):
        draw.line((50 + i * 10, 61, 50 + i * 10, 55 if i % 6 else 50), fill="#a8854a", width=1)
    add("radio", picture)


radio_dial()

# --- Labels
for id, text in (("breath", "BREATH"), ("heart", "HEART"), ("hand", "HAND"), ("other", "FLOOR"), ("room_lamp", "ROOM LAMP"), ("room_speaker", "ROOM SPEAKER"),
                 ("gain", "GAIN"), ("power", "POWER"), ("mark", "MARK"), ("play", "PLAY"), ("stop", "STOP"), ("rewind", "REWIND"), ("in", "IN"), ("out", "OUT")):
    plate(id, text, 190 if len(text) < 8 else 250, 52, screws=False)
plate("polygraph", "POLYGRAPH  MODEL 4  SERIAL NO. 0217", 620, 54)
plate("deck", "RECORDING DECK  1", 360, 60)
plate("deck_two", "PLAYBACK", 520, 60)
plate("tull", "COL. A. TULL", 330, 74, "#b9bcbd", INK)
plate("typer", "AUTOMATIC TYPEWRITER  RECORDING LINE 2", 560, 56)
plate("no_press", "PLEASE DO NOT PRESS", 330, 60, YELLOW, INK)
plate("mic", "MICROPHONE", 260, 48, "#b9bcbd", INK)
plate("urn", "COFFEE", 220, 62, "#b9bcbd", INK)
plate("soup", "SOUP", 200, 60, "#b9bcbd", INK)
plate("post", "OUT                    IN", 420, 56, "#b9bcbd", INK)
card("chair_a", "CHAIR A", "For the subject.\nSeat height 18 in.")
card("chair_b", "CHAIR B", "Seat height 9 in.")
card("chair_c", "CHAIR C", "Stool, no back.\nSeat height 19 in.")
card("chair_d", "CHAIR D", "Seat height 30 in.")
card("chair_e", "CHAIR E", "Bench, two places.\nSeat height 19 in.")
card("window", "WINDOW", "Interviews are observed\nthrough this glass.", 360, 220)
card("low", "LAMP LOW", "Keep this room darker\nthan the interview room.", 360, 200)
card("guest", "TASTE SAMPLES", "Please mark the sheet\nafter each sample.", 420, 190)
card("sealed", "INTERVIEW 1", "Expected answers.\nI. Halasz", 330, 200, "#d9c79a")
for id, text in (("s_salt", "PRETZEL"), ("s_sour", "PICKLE"), ("s_warm", "ROLL, WARM"), ("s_horse", "OATS, SUGAR"), ("s_penny", "COPPER"), ("s_rain", "RAINWATER"),
                 ("s_red", "GELATIN, RED"), ("s_button", "BUTTON"), ("s_light", "WAFER"), ("s_pie", "PIE"), ("cherry", "CHERRY"), ("apple", "APPLE"), ("lemon", "LEMON")):
    picture, draw = blank(230, 76, "#f3edda")
    write(draw, (115, 38), text, "typed", 36, wide=214)
    add(id, picture)
for id, title, tint in (("t_visitor", "INTERVIEW 1\nNOV 15, 1962", "#7a3a5c"), ("t_dell", "PRACTICE 3\nOCT 9, 1962", "#5a6b52"), ("t_crane", "PRACTICE 7\nOCT 23, 1962", "#8a6a34"), ("t_nobody", "LEVEL TEST\nNOV 14, 1962", "#4a4744")):
    picture, draw = blank(256, 256, "#d8cfb6")
    draw.rectangle((0, 0, 256, 46), fill=tint)
    write(draw, (128, 24), "ANNEX  SOUND", "sign", 28, IVORY)
    write(draw, (128, 132), title, "typed", 34, wide=230, spacing=12)
    draw.line((26, 196, 230, 196), fill="#8d8570", width=2)
    write(draw, (128, 222), "7 in.  1200 ft.", "typed", 20, "#6d6654")
    add(id, picture)
for id, title, back, ink, face in (("w_moon", "Moon Mallow", "#2f4a6a", "#f3e6c0", "script"), ("w_choc", "COCOA BAR", "#5a2c1c", "#f0c45a", "round"), ("w_nut", "PEANUTS", "#c8902c", "#3a1c10", "bold"),
                                   ("w_mint", "PEPPERMINTS", "#dfe8dc", "#2c6a50", "sign"), ("w_gum", "GUM", "#c94f6a", "#fbeede", "round")):
    picture, draw = blank(330, 120, back)
    draw.rectangle((0, 8, 330, 14), fill=ink)
    draw.rectangle((0, 106, 330, 112), fill=ink)
    write(draw, (165, 60), title, face, 58, ink, wide=300)
    add(id, picture)
picture, draw = blank(330, 150, "#b03a26")
draw.rectangle((0, 100, 330, 150), fill="#f1e6c8")
write(draw, (165, 50), "TOMATO", "bold", 64, "#f6ecd2", wide=300)
write(draw, (165, 126), "CONDENSED SOUP", "sign", 26, "#7a2a1c")
add("can", picture)
picture, draw = blank(200, 200, "#e9e3d0")
draw.ellipse((6, 6, 194, 194), fill="#7a3a2c")
write(draw, (100, 82), "MILK", "bold", 60, "#f5ecd6")
write(draw, (100, 134), "Tuesday", "script", 40, "#f5ecd6")
add("milk", picture)

used = lay_out()
OUT.mkdir(parents=True, exist_ok=True)
sheet.save(OUT / "prints.webp", quality=93, method=6)
(ROOT / "data/secret_lab/talks_prints.json").write_text(json.dumps({"size": [SIZE, TALL], "places": places}, indent=1) + "\n")

# Perforated tile for the interview room's walls: 0.61 m square, four tiles to the picture.
side = 512
tile = np.full((side, side), 226.0)
rng = np.random.default_rng(3)
tile += rng.normal(0, 2.2, tile.shape)
yy, xx = np.mgrid[0:side, 0:side]
for ty in range(2):
    for tx in range(2):
        for i in range(12):
            for j in range(12):
                cx, cy = tx * 256 + 18 + i * 20, ty * 256 + 18 + j * 20
                tile -= 120 * np.clip(3.4 - np.hypot(xx - cx, yy - cy), 0, 1)
for line in (0, 256):
    for d, dark in ((0, 90), (1, 50), (-1, 50), (2, 14), (-2, 14)):
        tile[(line + d) % side, :] -= dark
        tile[:, (line + d) % side] -= dark
tile = np.clip(tile, 0, 255)[..., None] / 255 * np.array([236, 228, 206])
Image.fromarray(tile.astype("uint8")).save(OUT / "acoustic.webp", quality=90)
print(len(places), "prints, down to", used)
