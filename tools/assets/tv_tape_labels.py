#!/usr/bin/env python3
"""Draws art/textures/tv_tape_labels.png: 64 spine labels for the tape library.
Needs Pillow."""
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SIZE = (64, 256)
WORDS = """EVE. ED. MON|EVE. ED. TUE|EVE. ED. WED|EVE. ED. WED (2)|EVE. ED. THU|WEATHER, MARCH|WEATHER, APRIL|SUNSET, B-ROLL
KEEPER S.1 E.1|KEEPER S.4 E.9|KEEPER S.11 LAST|KEEPER, TITLES|BUTTON HOUR 1|BUTTON HOUR 7|BUTTON HOUR 12|BUTTON HOUR 13
NAME THAT ROOM 3|NAME THAT ROOM 9|ROOM, PILOT|ORBIT NINE 1|ORBIT NINE 6|ORBIT 9 - SHIP|LAST FLOOR 1|LAST FLOOR 2
APPLAUSE, LONG|APPLAUSE, SHORT|LAUGHS, 1968|LAUGHS, 1971|RAIN ON GLASS|TRAFFIC, 2 AM|PHONES RINGING|TYPEWRITERS
STUDIO A, NIGHT|STUDIO B, NIGHT|STUDIO C, DAY|SPORTS, JAN|SPORTS, FEB|SPORTS, MAR|FERRY, AERIALS|BRIDGE, AERIALS
ELECTION NIGHT|PARADE, NO SOUND|MARATHON, START|MARATHON, FINISH|NEW YEAR 1970|NEW YEAR 1971|MOON LANDING 1|MOON LANDING 2
COFFEE SPOT :30|STARLINE SOAP :30|VESPER PROMO|VESPER PROMO B|LOBBY, 4 AM|OFFICE PARTY|FIRE DRILL|TRANSMITTER TOUR
SAFETY MASTER|SAFETY DUB|TO BE ERASED|ERASED|BLANK|BLANK|PROMOS, ROUGH|TRAINING FILM""".replace("\n", "|").split("|")
INKS = {"sign": "#14213d", "typed": "#1c1a18", "hand": "#25356b"}
BANDS = ["#c9652a", "#c79a3a", "#2f6f73", "#14213d", "#7a2f22"]

random.seed(45)
assert len(WORDS) == 64
sheet = Image.new("RGB", (SIZE[0] * 16, SIZE[1] * 4))
for i, text in enumerate(WORDS):
    label = Image.new("RGB", (SIZE[1], SIZE[0]), random.choice(["#e2d8c2", "#d9cfb8", "#e8e0cc", "#d8c8a0"]))
    draw = ImageDraw.Draw(label)
    band = random.choice(BANDS)
    draw.rectangle([0, 0, 22, 64], band)
    draw.rectangle([26, 0, 29, 64], band)
    name = random.choice(["sign", "typed", "hand", "hand"])
    points = 34 if name == "hand" else 25
    while True:
        font = ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), points)
        box = draw.textbbox((0, 0), text, font=font)
        if box[2] - box[0] < 212:
            break
        points -= 1
    draw.text((36, 32), text, INKS[name], font=font, anchor="lm")
    for _ in range(5):  # Wear.
        x = random.randrange(256)
        draw.line([x, 0, x + random.randint(-9, 9), 64], "#cfc4a8")
    sheet.paste(label.rotate(-90, expand=True), (i % 16 * SIZE[0], i // 16 * SIZE[1]))
sheet.quantize(48).save(ROOT / "art/textures/tv_tape_labels.png", optimize=True)
