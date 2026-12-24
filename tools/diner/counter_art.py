#!/usr/bin/env python3
"""Draws the diner counter's Formica, its menu from data/diner/menu.json, and a sheet of labels.

  tools/diner/counter_art.py && tools/assets/compress.py art/textures/diner_counter

Needs Pillow. The menu's prices and names come from the data, so run this after changing it.
"""
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/diner_counter"
CREAM, TEAL, CHERRY, INK, BUTTER = "#f3ead3", "#2f9c95", "#b81f2b", "#2a2320", "#e9b949"


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def boomerang(size, color, turn, outline=None):
    """A rounded boomerang on a clear square, drawn large and made smaller."""
    big = size * 4
    im = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    a, c, e = (0.14, 0.74), (0.5, 0.3), (0.86, 0.74)
    points = []
    for i in range(41): # A bent stroke, fat in the middle and thin at the tips
        t = i / 40
        x = (1 - t) ** 2 * a[0] + 2 * t * (1 - t) * c[0] + t * t * e[0]
        y = (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * (c[1] - 0.24) + t * t * e[1]
        points.append((x * big, y * big, (0.03 + 0.085 * math.sin(math.pi * t) ** 0.8) * big))
    for grow, paint in ((0.018 * big, outline), (0, color)):
        if paint:
            for x, y, r in points:
                d.ellipse([x - r - grow, y - r - grow, x + r + grow, y + r + grow], fill=paint)
    return im.rotate(turn, resample=Image.BICUBIC).resize((size, size), Image.LANCZOS)


def formica():
    n, rng = 1024, random.Random(57)
    im = Image.new("RGB", (n, n), "#e6e0cd")
    d = ImageDraw.Draw(im)
    for _ in range(5200): # The fine threads that laminate has
        x, y, s = rng.random() * n, rng.random() * n, rng.choice([1, 1, 2])
        d.ellipse([x, y, x + s, y + s], fill=rng.choice(["#d8d0ba", "#f1ecdd", "#cfc8b4"]))
    placed = []
    colors = [("#7cc4bd", None), ("#d9c9a0", None), ("#c9776f", None), ("#b7b2a3", None), ("#5aa9a3", None)]
    tries = 0
    while len(placed) < 46 and tries < 20000:
        tries += 1
        x, y, s = rng.random() * n, rng.random() * n, rng.choice([120, 135, 150])
        if all(math.hypot(min(abs(x - a), n - abs(x - a)), min(abs(y - b), n - abs(y - b))) > (s + t) * 0.41 for a, b, t in placed):
            shape = boomerang(s, *[rng.choice(colors)[0]], rng.random() * 360)
            if rng.random() < 0.4: # Some are only an outline
                inner = boomerang(s, "#e6e0cd", 0)
                ring = boomerang(s, "#e6e0cd", 0, rng.choice(["#4c9d97", "#8d877a", "#b9554f"]))
                shape = ring.rotate(rng.random() * 360, resample=Image.BICUBIC)
            for dx in (-n, 0, n):
                for dy in (-n, 0, n):
                    im.paste(shape, (int(x - s / 2 + dx), int(y - s / 2 + dy)), shape)
            placed.append((x, y, s))
    im.save(OUT / "formica.jpg", quality=90)
    print("formica", len(placed))


def starburst(d, x, y, r, color, points=8):
    for i in range(points):
        a = math.pi * i / points
        long = r if i % 2 == 0 else r * 0.55
        dx, dy = math.cos(a), math.sin(a)
        w = r * 0.05
        d.polygon([(x + dx * long, y + dy * long), (x - dy * w, y + dx * w), (x - dx * long, y - dy * long), (x + dy * w, y - dx * w)], fill=color)


def comet(d, x, y, s, color):
    """The house's comet: a ball with three lines behind it."""
    for i, (k, w) in enumerate(((-0.5, 2.1), (0, 2.8), (0.5, 2.1))):
        d.line([(x - s * 0.7, y + k * s * 1.2), (x - s * (0.7 + w), y + k * s * 1.2 + s * 0.45)], fill=color, width=max(int(s * 0.2), 2))
    d.ellipse([x - s, y - s, x + s, y + s], fill=color)


def price(cents):
    return f"{cents}¢" if cents < 100 else f"${cents / 100:.2f}"


SAY = {
    "hamburger": "A quarter pound, on a toasted bun", "cheeseburger": "With good yellow cheese", "comet_burger": "Two patties, onion and pickle. Our best",
    "garden_burger": "Lettuce, tomato, onion, pickle", "grilled_cheese": "Buttered on both sides", "eggs_on_toast": "Any way but poached",
    "pancakes": "Three, with butter", "hot_dog": "Mustard unless you say", "fries": "Cut here every morning", "onion_rings": "Dipped twice",
    "cola": "Drawn, not poured", "cherry_cola": "Our cola in the red", "root_beer_float": "Vanilla in frosty root beer", "chocolate_shake": "So thick the straw stands",
    "strawberry_shake": "Real berries", "vanilla_shake": "Plain, and proud of it", "banana_split": "Three scoops, two spoons", "sundae": "Hot fudge, nuts, cherry",
    "coffee": "The second cup is on us", "cherry_pie": "Baked today", "apple_pie": "With cheese, no charge", "lemon_pie": "A mile high", "doughnut": "Dunk it",
}


def menu():
    """An open menu, two pages side by side, 0.44 x 0.3 m."""
    w, h = 2112, 1440
    items = json.loads((ROOT / "data/diner/menu.json").read_text())["items"]
    im = Image.new("RGB", (w, h), CREAM)
    d = ImageDraw.Draw(im)
    half = w // 2
    for page in range(2):
        x = page * half
        d.rounded_rectangle([x + 36, 36, x + half - 36, h - 36], 40, outline=TEAL, width=9)
        d.rounded_rectangle([x + 52, 52, x + half - 52, h - 52], 28, outline=CHERRY, width=3)

    def heading(x0, y, text, wide):
        f = font("round", 50)
        d.rounded_rectangle([x0, y, x0 + wide, y + 70], 35, fill=TEAL)
        d.text((x0 + wide / 2, y + 34), text, font=f, fill=CREAM, anchor="mm")
        starburst(d, x0 + 44, y + 35, 22, BUTTER)
        starburst(d, x0 + wide - 44, y + 35, 22, BUTTER)
        return y + 92

    def lines(x0, y, wide, ids, step):
        for id in ids:
            it = items[id]
            big, small = font("sign", 41), font("serif_italic", 28)
            cost = price(it["price"])
            d.text((x0, y), it["title"], font=big, fill=INK, anchor="la")
            d.text((x0 + wide, y), cost, font=big, fill=CHERRY, anchor="ra")
            a, c = x0 + d.textlength(it["title"], font=big) + 16, x0 + wide - d.textlength(cost, font=big) - 16
            while a < c:
                d.ellipse([a, y + 36, a + 4, y + 40], fill="#8f8570")
                a += 14
            d.text((x0 + 4, y + 47), SAY.get(id, ""), font=small, fill="#6d6250", anchor="la")
            y += step
        return y

    by = lambda *kinds: [id for id, it in items.items() if it["from"] in kinds]
    x0, wide = 112, half - 224
    d.text((half / 2 + 20, 160), "Comet Diner", font=font("script", 134), fill=CHERRY, anchor="mm")
    comet(d, half - 170, 96, 17, TEAL)
    d.text((half / 2, 262), "GOOD FOOD AT ANY HOUR", font=font("round", 30), fill=TEAL, anchor="mm")
    y = heading(x0, 312, "FROM THE GRILL", wide)
    y = lines(x0, y, wide, by("grill"), 86)
    y = heading(x0, y + 12, "ON THE SIDE", wide)
    lines(x0, y, wide, by("fryer"), 86)
    x0 += half
    y = heading(x0, 104, "THE FOUNTAIN", wide)
    y = lines(x0, y, wide, by("fountain"), 80)
    y = heading(x0, y + 8, "COFFEE AND PIE", wide)
    y = lines(x0, y, wide, by("coffee", "case"), 80)
    d.text((half * 1.5, h - 96), "Honk for service. Ask to see the pie.", font=font("script", 38), fill=TEAL, anchor="mm")
    for page in (0, 1): # The fold
        for i in range(60):
            x = half - 1 - i if page == 0 else half + i
            shade = Image.new("L", (1, h), int(46 * (1 - i / 60) ** 2))
            im.paste(Image.new("RGB", (1, h), "#6b5a3a"), (x, 0), shade)
    im.save(OUT / "menu.jpg", quality=88)

    front = Image.new("RGB", (704, 960), "#2f9c95")
    d = ImageDraw.Draw(front)
    d.rounded_rectangle([22, 22, 682, 938], 40, outline=CREAM, width=8)
    for i, (x, y, r) in enumerate(((120, 180, 40), (560, 130, 62), (610, 760, 46), (110, 800, 60), (350, 90, 26), (70, 400, 24), (620, 430, 24))):
        starburst(d, x, y, r, BUTTER if i % 2 else CREAM)
    comet(d, 470, 300, 62, CHERRY)
    d.ellipse([444, 268, 474, 298], fill="#e8707a")
    f = font("script", 186)
    for dx, c in ((6, "#1c5f5b"), (0, CREAM)):
        d.text((352 + dx, 500 + dx), "Comet", font=f, fill=c, anchor="mm")
    d.text((352, 640), "DINER", font=font("round", 92), fill=CREAM, anchor="mm")
    d.text((352, 860), "AND DRIVE-IN", font=font("round", 34), fill=BUTTER, anchor="mm")
    front.save(OUT / "menu_front.jpg", quality=88)


# Where each label lies on the sheet, in pixels: x, y, width, height. counter_things.gd has the same list.
LABELS = {
    "ketchup": (0, 0, 256, 256), "mustard": (256, 0, 256, 256), "napkins": (512, 0, 512, 256), "check": (0, 256, 384, 640), "paid": (384, 256, 384, 256),
    "mints": (768, 256, 256, 256), "gum": (384, 512, 384, 256), "tips": (768, 512, 256, 256), "cream": (384, 768, 256, 128), "matches": (640, 768, 128, 128),
}


def labels():
    im = Image.new("RGB", (1024, 1024), CREAM)

    def on(name, back):
        x, y, w, h = LABELS[name]
        part = Image.new("RGB", (w, h), back)
        return part, ImageDraw.Draw(part), w, h

    def put(name, part):
        im.paste(part, LABELS[name][:2])

    p, d, w, h = on("ketchup", CREAM)
    d.rectangle([0, 0, w, 40], fill="#2f6b36"); d.rectangle([0, h - 40, w, h], fill="#2f6b36")
    d.text((128, 100), "Tarrant's", font=font("script", 54), fill=CHERRY, anchor="mm")
    d.text((128, 168), "TOMATO", font=font("round", 38), fill=INK, anchor="mm")
    d.text((128, 20), "SHAKE IT", font=font("round", 24), fill=CREAM, anchor="mm")
    put("ketchup", p)
    p, d, w, h = on("mustard", "#f0c63a")
    d.ellipse([18, 34, 238, 222], fill=CREAM, outline=CHERRY, width=8)
    d.text((128, 110), "Old", font=font("script", 66), fill=CHERRY, anchor="mm")
    d.text((128, 160), "YELLER", font=font("round", 40), fill=INK, anchor="mm")
    put("mustard", p)
    p, d, w, h = on("napkins", TEAL)
    d.rounded_rectangle([12, 12, w - 12, h - 12], 40, outline=CREAM, width=6)
    comet(d, 442, 72, 22, CHERRY)
    d.text((206, 104), "Comet Diner", font=font("script", 62), fill=CREAM, anchor="mm")
    d.text((256, 196), "TRY THE CHERRY PIE", font=font("round", 34), fill=BUTTER, anchor="mm")
    put("napkins", p)
    p, d, w, h = on("check", "#dfe9d3")
    d.text((192, 46), "Guest Check", font=font("script", 58), fill="#2f6b52", anchor="mm")
    d.text((192, 96), "COMET DINER", font=font("round", 24), fill="#2f6b52", anchor="mm")
    for i in range(9):
        d.line([(20, 170 + i * 48), (w - 20, 170 + i * 48)], fill="#8fb09a", width=3)
    d.line([(280, 122), (280, 560)], fill="#c96a6a", width=3)
    d.text((192, 606), "THANK YOU. CALL AGAIN", font=font("round", 21), fill="#2f6b52", anchor="mm")
    put("check", p)
    p, d, w, h = on("paid", "#e2c692")
    d.rectangle([8, 8, w - 8, h - 8], outline="#8a6a38", width=4)
    d.ellipse([22, 110, 54, 142], fill="#5a4320")
    d.text((214, 62), "IVY", font=font("hand", 84), fill=INK, anchor="mm")
    d.text((214, 132), "PAID thru 1999", font=font("hand", 52), fill=INK, anchor="mm")
    d.text((214, 200), "two forks", font=font("hand", 50), fill=CHERRY, anchor="mm")
    put("paid", p)
    p, d, w, h = on("mints", CREAM)
    d.text((128, 92), "After-dinner", font=font("script", 38), fill=TEAL, anchor="mm")
    d.text((128, 158), "MINTS", font=font("round", 56), fill=CHERRY, anchor="mm")
    put("mints", p)
    p, d, w, h = on("gum", CHERRY)
    d.rounded_rectangle([10, 10, w - 10, h - 10], 30, outline=BUTTER, width=6)
    d.text((192, 84), "Planets", font=font("script", 88), fill=CREAM, anchor="mm")
    d.text((192, 164), "BALL GUM", font=font("round", 44), fill=BUTTER, anchor="mm")
    d.text((192, 216), "ONE FOR A CRANK", font=font("round", 24), fill=CREAM, anchor="mm")
    put("gum", p)
    p, d, w, h = on("tips", CREAM)
    d.text((128, 106), "For Dot's", font=font("hand", 60), fill=INK, anchor="mm")
    d.text((128, 170), "skates", font=font("hand", 66), fill=CHERRY, anchor="mm")
    put("tips", p)
    p, d, w, h = on("cream", CREAM)
    d.text((128, 64), "FRESH TODAY", font=font("round", 30), fill=TEAL, anchor="mm")
    put("cream", p)
    p, d, w, h = on("matches", CHERRY)
    comet(d, 82, 48, 15, CREAM)
    d.text((64, 96), "COMET", font=font("round", 26), fill=CREAM, anchor="mm")
    put("matches", p)
    im.save(OUT / "labels.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    formica()
    menu()
    labels()
