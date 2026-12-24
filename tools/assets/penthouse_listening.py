#!/usr/bin/env python3
"""Draws the record sleeves and labels of the penthouse's listening room. Needs Pillow.

Three sheets of three by three: fronts, backs and labels, in the order of RECORDS
in game/props/penthouse/listening_records.gd.
"""
import math
import random
import textwrap
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent.parent / "art"
CELL, FINE = 512, 1024
GREEN, INK, CREAM, RUST, BRASS, NIGHT, PALE = (28, 60, 52), (20, 25, 27), (222, 208, 174), (140, 66, 42), (182, 146, 82), (27, 41, 60), (239, 230, 206)

ALBUMS = [
    ("The Girl with\nthe Flaxen Hair", "Debussy", "Alfred Cortot, piano", "1919",
     "A prelude of two pages. Mr. Cortot takes his time over both of them. Listen for the end, which does not so much finish as leave the room."),
    ("First\nArabesque", "Debussy", "Ada Sassoli, harp", "1920",
     "Written for piano, borrowed by the harp, never given back. Best played while something else is getting ready."),
    ("Sarabande\nin C", "Bach", "Pablo Casals, cello", "1915",
     "One player and no company. Put the lamp out first. It is easier to hear where the walls are."),
    ("Reverie", "Schumann", "Mischa Elman, violin", "1911",
     "For the hour after the guests have gone. If the guests have not come, it will do for that too."),
    ("Mazurka in\nC-sharp Minor", "Chopin", "Sergei Rachmaninoff, piano", "1923",
     "A dance for one person who remembers dancing with two. Under two minutes. Most people play it twice."),
    ("All Alone", "Waltz", "Paul Whiteman and his Orchestra", "1924",
     "A waltz for a telephone that does not ring. The whole orchestra came to say so."),
    ("Tin Roof\nBlues", "Slow drag", "The Original Memphis Five", "1923",
     "Five men make the sound of rain on a roof they no longer live under. Do not hurry it."),
    ("Dinner\nfor Two", "Waltz", "A. Voss, piano", "1931",
     "Private pressing, one copy. First time through: together. Second time: together, softer. Third time I have left room for you."),
    ("", "", "", "", ""),
]


def font(name, size):
    return ImageFont.truetype(str(ROOT / "fonts" / f"{name}.ttf"), size)


def words(draw, text, at, name, size, tint, anchor="mm", gap=8):
    draw.multiline_text(at, text, font=font(name, size), fill=tint, anchor=anchor, align={"l": "left", "r": "right"}.get(anchor[0], "center"), spacing=gap)


def fitted(draw, text, at, name, size, tint, room):
    while font(name, size).getlength(text) > room:
        size -= 2
    words(draw, text, at, name, size, tint, "lm")


def frame(draw, tint, inset=36):
    for step in (0, 14):
        draw.rectangle((inset + step, inset + step, FINE - inset - step, FINE - inset - step), outline=tint, width=8 if step == 0 else 3)


def flaxen(draw):
    draw.rectangle((0, 0, FINE, FINE), fill=GREEN)
    draw.ellipse((600, 90, 900, 390), fill=PALE)
    for i in range(34):
        points = [(x, 330 + i * 21 + math.sin(x / 150 + i * 0.09) * (110 - i * 1.6) + x * 0.12) for x in range(-20, FINE + 20, 12)]
        draw.line(points, fill=[BRASS, (206, 172, 104), CREAM][i % 3], width=9 if i % 3 else 5, joint="curve")
    draw.rectangle((0, 800, FINE, FINE), fill=GREEN)
    draw.line((60, 800, FINE - 60, 800), fill=BRASS, width=6)
    words(draw, "The Girl with the\nFlaxen Hair", (512, 895), "deco", 78, PALE)


def arabesque(draw):
    draw.rectangle((0, 0, FINE, FINE), fill=CREAM)
    for i in range(24):
        x = 250 + i * 26
        draw.line((x, 770, x, 190 + 260 * (i / 23) ** 1.7), fill=RUST if i % 7 == 0 else INK, width=4)
    points = [(215 + i * 6.4, 190 + 200 * math.sin(i / 100 * 3.4) * -0.35 + 250 * (i / 100) ** 1.7) for i in range(101)]
    draw.line(points, fill=BRASS, width=30, joint="curve")
    draw.line((215, 180, 215, 790), fill=BRASS, width=34)
    draw.line((205, 790, 880, 500), fill=BRASS, width=40)
    draw.ellipse((182, 130, 248, 196), fill=RUST)
    words(draw, "FIRST ARABESQUE", (512, 900), "deco", 88, INK)
    frame(draw, INK)


def sarabande(draw):
    draw.rectangle((0, 0, FINE, FINE), fill=INK)
    for side in (-1, 1):
        for i in range(9):
            r = 330 - i * 34
            box = (512 + side * 150 - r, 410 - r, 512 + side * 150 + r, 410 + r)
            draw.arc(box, 90 if side < 0 else 270, 270 if side < 0 else 90, fill=BRASS if i % 2 == 0 else RUST, width=13)
    for i in range(4):
        draw.line((482 + i * 20, 60, 482 + i * 20, 770), fill=CREAM, width=4)
    draw.polygon([(440, 560), (584, 560), (560, 590), (464, 590)], fill=CREAM)
    words(draw, "SARABANDE", (512, 860), "deco", 118, CREAM)
    words(draw, "for one", (512, 952), "serif", 44, BRASS)


def reverie(draw):
    draw.rectangle((0, 0, FINE, FINE), fill=NIGHT)
    dice = random.Random(5)
    for _ in range(90):
        x, y, r = dice.randint(170, 850), dice.randint(100, 560), dice.choice((2, 2, 3, 5))
        draw.ellipse((x - r, y - r, x + r, y + r), fill=PALE)
    for i in range(12):
        x = 170 + i * 58
        draw.rectangle((x, 690 - dice.randint(50, 210), x + 50, 700), fill=(17, 26, 40))
    draw.rectangle((150, 80, 874, 700), outline=BRASS, width=16)
    draw.line((512, 80, 512, 700), fill=BRASS, width=10)
    draw.line((150, 390, 874, 390), fill=BRASS, width=10)
    draw.polygon([(150, 700), (874, 700), (980, 1024), (44, 1024)], fill=(38, 58, 80))
    draw.rounded_rectangle((590, 520, 800, 790), 60, fill=INK)
    draw.rounded_rectangle((560, 690, 830, 830), 34, fill=INK)
    words(draw, "Reverie", (400, 900), "deco", 130, PALE)


def mazurka(draw):
    draw.rectangle((0, 0, FINE, FINE), fill=RUST)
    middle = (512, 860)
    for i in range(16):
        a, b = math.pi * i / 16, math.pi * (i + 1) / 16
        corner = lambda t, r: (middle[0] + math.cos(t) * r, middle[1] - math.sin(t) * r)
        draw.polygon([corner(a + 0.012, 690), corner(b - 0.012, 690), corner(b - 0.02, 210), corner(a + 0.02, 210)], fill=PALE)
        if i % 7 not in (2, 6) and i < 15:
            draw.polygon([corner(b - 0.055, 690), corner(b + 0.055, 690), corner(b + 0.05, 420), corner(b - 0.05, 420)], fill=INK)
    draw.pieslice((332, 680, 692, 1040), 180, 360, fill=BRASS)
    draw.rectangle((0, 860, FINE, FINE), fill=INK)
    words(draw, "MAZURKA", (512, 938), "deco", 124, PALE)


def all_alone(draw):
    draw.rectangle((0, 0, FINE, FINE), fill=(35, 52, 70))
    for i in range(6):
        draw.ellipse((512 - 480 + i * 66, 420 - 480 + i * 66, 512 + 480 - i * 66, 420 + 480 - i * 66), fill=tuple(c + i * 8 for c in (35, 52, 70)))
    for half, top in ((250, 560), (190, 400), (130, 260), (70, 160), (14, 50)):
        draw.rectangle((512 - half, top, 512 + half, 840), fill=INK)
        draw.line((512 - half, top, 512 + half, top), fill=BRASS, width=6)
    for row in range(13):
        for column in range(-3, 4):
            x, y = 512 + column * 34, 300 + row * 40
            if abs(column) * 34 < (110 if y < 410 else 170):
                draw.rectangle((x - 8, y - 12, x + 8, y + 12), fill=(255, 201, 112) if (row, column) == (3, 1) else (36, 46, 50))
    draw.rectangle((0, 840, FINE, FINE), fill=INK)
    words(draw, "ALL ALONE", (512, 925), "deco", 130, (236, 194, 118))


def tin_roof(draw):
    draw.rectangle((0, 0, FINE, FINE), fill=(48, 70, 70))
    for i in range(60):
        x, y = (i * 173) % 1100, (i * 97) % 620
        draw.line((x, y, x - 22, y + 74), fill=(116, 142, 136), width=4)
    draw.ellipse((120, 90, 330, 300), fill=CREAM)
    draw.polygon([(80, 760), (512, 380), (944, 760)], fill=RUST)
    for i in range(-10, 11):
        draw.line((512 + i * 9, 388 + abs(i) * 8, 512 + i * 43, 760), fill=(94, 40, 26), width=10)
    draw.line((60, 768, 512, 372, 964, 768), fill=INK, width=20, joint="curve")
    draw.rectangle((160, 768, 864, 1024), fill=INK)
    draw.rectangle((0, 830, FINE, FINE), fill=INK)
    words(draw, "TIN ROOF BLUES", (512, 920), "deco", 104, CREAM)


def dinner(draw):
    draw.rectangle((0, 0, FINE, FINE), fill=PALE)
    for x, full in ((320, True), (704, False)):
        for r, tint in ((160, INK), (152, PALE), (118, BRASS), (112, PALE)):
            draw.ellipse((x - r, 420 - r, x + r, 420 + r), fill=tint)
        if full:
            draw.pieslice((x - 80, 340, x + 80, 500), 200, 340, fill=GREEN)
            draw.pieslice((x - 80, 340, x + 80, 500), 20, 160, fill=RUST)
    for x in (128, 896, 512):
        draw.line((x, 290, x, 560), fill=INK, width=8)
    draw.rounded_rectangle((116, 280, 140, 400), 10, fill=INK)
    draw.rounded_rectangle((884, 280, 908, 400), 10, fill=INK)
    words(draw, "DINNER FOR TWO", (512, 740), "deco", 92, INK)
    words(draw, "for I., who knows the other half", (512, 850), "hand", 74, (44, 58, 104))
    frame(draw, BRASS)


def plain(draw):
    draw.rectangle((0, 0, FINE, FINE), fill=(150, 120, 84))
    draw.ellipse((332, 332, 692, 692), fill=(52, 48, 44))
    draw.ellipse((348, 348, 676, 676), fill=(196, 184, 158))
    draw.ellipse((500, 500, 524, 524), fill=INK)
    words(draw, "33", (512, 420), "hand", 100, (70, 70, 76))


def age(cell, seed, wear=0.1):
    """Paper grain, rubbed edges and the ring that a disc leaves in its sleeve."""
    random.seed(seed)
    cell = cell.resize((CELL, CELL), Image.LANCZOS)
    grain = Image.effect_noise(cell.size, 34).filter(ImageFilter.GaussianBlur(0.8)).convert("RGB")
    cell = Image.blend(cell, grain, wear * 0.55)
    ring = Image.new("L", cell.size, 0)
    draw = ImageDraw.Draw(ring)
    draw.ellipse((22, 26, 492, 496), outline=70, width=4)
    draw.rectangle((0, 0, CELL - 1, CELL - 1), outline=150, width=5)
    ring = ring.filter(ImageFilter.GaussianBlur(3))
    patchy = Image.effect_noise(cell.size, 160).filter(ImageFilter.GaussianBlur(9)).point(lambda v: max(0, min(255, (v - 118) * 14)))
    cell.paste((214, 202, 178), mask=ImageChops.multiply(ring, patchy))
    return cell


def back(i, album):
    title, writer, player, year, notes = album
    cell = Image.new("RGB", (FINE, FINE), (150, 120, 84) if i == 8 else PALE)
    draw = ImageDraw.Draw(cell)
    if i == 8:
        plain(draw)
        draw.rectangle((440, 368, 584, 470), fill=(196, 184, 158))
        words(draw, "not mine", (512, 860), "hand", 84, (70, 70, 76))
        return cell
    frame(draw, INK)
    fitted(draw, title.replace("\n", " "), (100, 130), "deco", 76, RUST, 820)
    fitted(draw, f"{writer}.  {player}.  {year}", (100, 220), "serif", 42, INK, 820)
    draw.line((100, 270, 924, 270), fill=BRASS, width=6)
    words(draw, "\n".join(textwrap.wrap(notes, 34)), (100, 320), "serif", 52, INK, "la", 20)
    words(draw, "HALCYON TALKING RECORDS" if i != 7 else "PRESSED FOR A. VOSS", (100, 900), "deco", 42, INK, "lm")
    words(draw, "78", (924, 900), "deco", 60, RUST, "rm")
    return cell


def label(i, album):
    title, writer, player, year, _ = album
    size = 512
    paper, ink = [(GREEN, CREAM), (CREAM, INK), (RUST, CREAM), (NIGHT, PALE), (INK, CREAM), (NIGHT, (236, 194, 118)), (RUST, CREAM), (PALE, INK), ((196, 184, 158), INK)][i]
    cell = Image.new("RGB", (size, size), paper)
    draw = ImageDraw.Draw(cell)
    if i == 8:
        words(draw, "33", (256, 130), "hand", 76, (90, 90, 96))
    else:
        draw.ellipse((14, 14, 498, 498), outline=BRASS, width=6)
        words(draw, "HALCYON" if i != 7 else "A.V.", (256, 86), "deco", 50, BRASS)
        words(draw, title, (256, 176 if "\n" in title else 180), "deco", 44, ink, gap=2)
        words(draw, writer, (256, 330), "serif", 32, ink)
        words(draw, "\n".join(textwrap.wrap(player, 22)), (256, 384), "serif", 28, ink, gap=2)
        words(draw, "78", (256, 450), "deco", 36, BRASS)
    draw.ellipse((244, 244, 268, 268), fill=(190, 186, 176))
    return cell.resize((256, 256), Image.LANCZOS)


def sheet(cells, size):
    whole = Image.new("RGB", (size * 3, size * 3))
    for i, cell in enumerate(cells):
        whole.paste(cell, (i % 3 * size, i // 3 * size))
    return whole


fronts = []
for i, paint in enumerate((flaxen, arabesque, sarabande, reverie, mazurka, all_alone, tin_roof, dinner, plain)):
    cell = Image.new("RGB", (FINE, FINE))
    paint(ImageDraw.Draw(cell))
    fronts.append(age(cell, i))
folder = ROOT / "textures" / "pent_records"
folder.mkdir(parents=True, exist_ok=True)
sheet(fronts, CELL).save(folder / "fronts.jpg", quality=86)
sheet([age(back(i, album), i + 20, 0.07) for i, album in enumerate(ALBUMS)], CELL).save(folder / "backs.jpg", quality=84)
sheet([label(i, album) for i, album in enumerate(ALBUMS)], 256).save(folder / "labels.jpg", quality=88)
