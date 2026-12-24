#!/usr/bin/env python3
"""Draws Concourse D's floors, walls, signs, posters and the letters of its flap board.

  python3 tools/airport/art.py            Everything
  python3 tools/airport/art.py signs      Only one: carpet terrazzo wall flaps signs posters faces

Writes art/textures/airport/ and the places on the sheets to data/airport/sheets.json.
Needs Pillow and numpy. Run tools/assets/compress.py art/textures/airport after adding a file.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "textures" / "airport"
SHEETS = ROOT / "data" / "airport" / "sheets.json"
YELLOW, BLACK, WHITE = "#f4b80c", "#121212", "#f3f0e6"


def font(name, size):
    return ImageFont.truetype(str(ROOT / "art" / "fonts" / f"{name}.ttf"), size)


def around(size, x, y, reach):
    for dx in (-size, 0, size):
        for dy in (-size, 0, size):
            if -reach < x + dx < size + reach and -reach < y + dy < size + reach:
                yield x + dx, y + dy


def grain(image, amount, blur=0.6, seed=1):
    dice = np.random.default_rng(seed)
    noise = Image.fromarray((dice.random((image.height, image.width)) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(blur))
    n = np.asarray(noise).astype(float) / 255 - 0.5
    return Image.fromarray(np.clip(np.asarray(image).astype(float) * (1 + n[..., None] * amount), 0, 255).astype("uint8"))


# --- Floors and walls

def carpet():
    """Teal, plum and mustard confetti on slate: a pattern chosen to hide everything."""
    size, fine = 1024, 2
    random.seed(1989)
    image = Image.new("RGB", (size * fine, size * fine), "#2b4147")
    draw = ImageDraw.Draw(image)
    step = 128
    for row in range(8): # A quiet grid of leaning bars under it all.
        for column in range(8):
            x, y = column * step + step / 2, row * step + step / 2
            lean = 1 if (row + column) % 2 else -1
            for px, py in around(size, x, y, 90):
                draw.line([((px - 50 * lean) * fine, (py - 50) * fine), ((px + 50 * lean) * fine, (py + 50) * fine)], fill="#243a40", width=26)
    places = []
    colors = ["#5b8a86", "#7b4a63", "#c0923c", "#8d5a72", "#41707a", "#b9a98a"]
    for _ in range(20000):
        spot = (random.random() * size, random.random() * size)
        if all(math.hypot(*(min(abs(a - b), size - abs(a - b)) for a, b in zip(spot, o))) > 74 for o in places):
            places.append(spot)
    for i, (x, y) in enumerate(places):
        color, turn, kind = colors[(i * 5 + i // 7) % 6], random.choice([0, 1, 2, 3]) * math.pi / 4 + random.uniform(-.12, .12), i % 4
        shapes = {
            0: [(-26, -7), (26, -7), (26, 7), (-26, 7)],
            1: [(-18, 15), (0, -19), (18, 15)],
            2: [(-32, -3.5), (32, -3.5), (32, 3.5), (-32, 3.5)],
            3: [(-11, -11), (11, -11), (11, 11), (-11, 11)],
        }[kind]
        c, s = math.cos(turn), math.sin(turn)
        for px, py in around(size, x, y, 60):
            draw.polygon([((px + a * c - b * s) * fine, (py + a * s + b * c) * fine) for a, b in shapes], fill=color)
    image = image.resize((size, size), Image.LANCZOS)
    rows = np.arange(size)
    weave = 1 + 0.07 * np.sin(rows * math.tau / 4)[:, None] * np.sin(rows * math.tau / 4)[None, :]
    image = Image.fromarray(np.clip(np.asarray(image) * weave[..., None], 0, 255).astype("uint8"))
    grain(image, 0.55, 0.7).save(OUT / "carpet.jpg", quality=86)


def terrazzo():
    """Pale grey with chips of black, ochre, white and oxblood."""
    size, fine = 1024, 2
    random.seed(40)
    image = Image.new("RGB", (size * fine, size * fine), "#a9a69c")
    draw = ImageDraw.Draw(image)
    colors = ["#c3bfb3"] * 6 + ["#8d8b84"] * 5 + ["#5d5b58"] * 2 + ["#a99064"] * 2 + ["#86645a", "#d6d2c6", "#94a097"]
    for count, low, high in ((5200, 1.5, 4), (1900, 4, 8), (420, 8, 15)):
        for _ in range(count):
            x, y, radius = random.random() * size, random.random() * size, random.uniform(low, high)
            sides, turn = random.randint(4, 7), random.random() * math.tau
            chip = [(math.cos(turn + math.tau * i / sides) * radius * random.uniform(.6, 1.1), math.sin(turn + math.tau * i / sides) * radius * random.uniform(.6, 1.1)) for i in range(sides)]
            color = random.choice(colors)
            for px, py in around(size, x, y, radius):
                draw.polygon([((px + a) * fine, (py + b) * fine) for a, b in chip], fill=color)
    grain(image.resize((size, size), Image.LANCZOS), 0.10, 1.2).save(OUT / "terrazzo.jpg", quality=88)


def wall():
    """Off-white laminate panels, 1.2 m wide, with a shadow at each joint. The sheet is 2.4 m."""
    size = 1024
    dice = np.random.default_rng(3)
    base = np.ones((size, size, 3)) * np.array([222, 217, 203])
    cloud = np.asarray(Image.fromarray((dice.random((8, 8)) * 255).astype("uint8")).resize((size, size), Image.BICUBIC)) / 255 - 0.5
    base *= 1 + cloud[..., None] * 0.02
    for start, shade in ((0, 1.0), (512, 0.985)):
        base[:, start:start + 512] *= shade
        for off, dark in ((0, .55), (1, .5), (2, .62), (3, .9), (4, 1.03)):
            base[:, start + off] *= dark
    image = Image.fromarray(np.clip(base, 0, 255).astype("uint8"))
    grain(image, 0.035, 0.8).save(OUT / "wall.jpg", quality=88)
    height = np.ones((size, size))
    for start in (0, 512):
        height[:, start:start + 3] = 0.0
    across = np.gradient(np.asarray(Image.fromarray((height * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1))).astype(float) / 255, axis=1) * 3
    normal = np.dstack([-across, np.zeros_like(across), np.ones_like(across)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    Image.fromarray(((normal * .5 + .5) * 255).astype("uint8")).save(OUT / "wall_normal.png")


# --- The flap board's letters

LETTERS = " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.:-'/&?!,+*"


def flaps():
    """White letters on black, 8 across and 6 down. The board's shader cuts them in halves."""
    w, h = 96, 144
    sheet = Image.new("L", (w * 8, h * 6), 0)
    face = font("sign", 138)
    for i, letter in enumerate(LETTERS):
        cell = Image.new("L", (w, h), 0)
        draw = ImageDraw.Draw(cell)
        box = draw.textbbox((0, 0), letter, font=face)
        across = (w - (box[2] - box[0])) / 2 - box[0]
        draw.text((across, h / 2 + 49), letter, font=face, fill=255, anchor="ls")
        sheet.paste(cell, (i % 8 * w, i // 8 * h))
    sheet.save(OUT / "flaps.png")


# --- Signs

def arrow(draw, x, y, size, way, color):
    """An arrow in a square of `size`: left, right, up, down or back (a turn)."""
    c = size / 2
    if way == "back":
        w = size * .13
        draw.arc([x + size * .22, y + size * .16, x + size * .78, y + size * .72], 180, 360, fill=color, width=int(w))
        draw.rectangle([x + size * .22, y + size * .43, x + size * .22 + w, y + size * .84], fill=color)
        draw.rectangle([x + size * .78 - w, y + size * .43, x + size * .78, y + size * .6], fill=color)
        cx = x + size * .78 - w / 2
        draw.polygon([(cx - size * .2, y + size * .56), (cx + size * .2, y + size * .56), (cx, y + size * .86)], fill=color)
        return
    turn = {"right": 0, "down": 90, "left": 180, "up": 270}[way]
    points = [(-.36, -.075), (.1, -.075), (-.1, -.28), (.09, -.28), (.38, 0), (.09, .28), (-.1, .28), (.1, .075), (-.36, .075)]
    a = math.radians(turn)
    draw.polygon([(x + c + (px * math.cos(a) - py * math.sin(a)) * size, y + c + (px * math.sin(a) + py * math.cos(a)) * size) for px, py in points], fill=color)


def person(draw, x, y, h, color, skirt=False):
    r = h * .1
    draw.ellipse([x - r, y, x + r, y + 2 * r], fill=color)
    if skirt:
        draw.polygon([(x - h * .08, y + h * .23), (x + h * .08, y + h * .23), (x + h * .2, y + h * .66), (x - h * .2, y + h * .66)], fill=color)
        draw.rectangle([x - h * .09, y + h * .6, x - h * .02, y + h], fill=color)
        draw.rectangle([x + h * .02, y + h * .6, x + h * .09, y + h], fill=color)
    else:
        draw.rounded_rectangle([x - h * .16, y + h * .23, x + h * .16, y + h * .6], h * .05, fill=color)
        draw.rectangle([x - h * .1, y + h * .5, x - h * .015, y + h], fill=color)
        draw.rectangle([x + h * .015, y + h * .5, x + h * .1, y + h], fill=color)


def icon(draw, kind, x, y, s, color, back):
    """Pictograms in a square of side s."""
    def box(a, b, c, d, r=0, fill=None):
        draw.rounded_rectangle([x + a * s, y + b * s, x + c * s, y + d * s], r * s, fill=fill or color)
    if kind == "restrooms":
        person(draw, x + s * .26, y + s * .1, s * .8, color, True)
        person(draw, x + s * .76, y + s * .1, s * .8, color)
        box(.49, .1, .52, .9)
    elif kind == "bag":
        box(.12, .36, .88, .86, .06)
        box(.36, .2, .64, .26, .02); box(.36, .2, .42, .4); box(.58, .2, .64, .4)
    elif kind == "plane":
        cx, cy = x + s / 2, y + s / 2
        shape = [(0, -.44), (.06, -.34), (.06, -.12), (.42, .12), (.42, .2), (.06, .1), (.05, .3), (.16, .38), (.16, .43), (0, .39)]
        whole = shape + [(-a, b) for a, b in reversed(shape)]
        draw.polygon([(cx + a * s, cy + b * s) for a, b in whole], fill=color)
    elif kind == "phone":
        box(.14, .24, .86, .42, .09); box(.14, .3, .32, .54, .05); box(.68, .3, .86, .54, .05); box(.28, .52, .72, .82, .08)
        draw.ellipse([x + s * .42, y + s * .58, x + s * .58, y + s * .74], fill=back)
    elif kind == "smoke":
        box(.08, .56, .7, .7); box(.74, .56, .8, .7); box(.84, .56, .9, .7)
        draw.arc([x + s * .55, y + s * .12, x + s * .8, y + s * .36], 90, 270, fill=color, width=max(2, int(s * .05)))
        draw.arc([x + s * .64, y + s * .3, x + s * .87, y + s * .52], 270, 90, fill=color, width=max(2, int(s * .05)))
    elif kind == "question":
        draw.text((x + s / 2, y + s * .52), "?", font=font("sign", int(s * .95)), fill=color, anchor="mm")
    elif kind == "stairs":
        for i in range(4):
            box(.1 + i * .2, .78 - i * .18, .92, .9 - i * .0)
    elif kind == "elevator":
        box(.14, .12, .86, .88, .04)
        draw.rectangle([x + s * .485, y + s * .18, x + s * .515, y + s * .82], fill=back)
        draw.polygon([(x + s * .31, y + s * .38), (x + s * .41, y + s * .52), (x + s * .21, y + s * .52)], fill=back)
        draw.polygon([(x + s * .69, y + s * .62), (x + s * .79, y + s * .48), (x + s * .59, y + s * .48)], fill=back)


# Meters wide and high, colors, and what is on it from left to right:
#   "<up" arrow, "@bag" pictogram, "[D1]" boxed, "|" the far side, "~" small print, anything else words.
SIGNS = {
    "gates_west": (3.1, .38, "y", ["<up", "@plane", "Gates", "[D1]", "[D2]", "|", "@restrooms", "<up"]),
    "gates_east": (3.1, .38, "y", ["<up", "@plane", "Gates", "[D3]", "[D4]", "|", "@restrooms", "<up"]),
    "rest_west": (2.6, .38, "y", ["<back", "@restrooms", "Restrooms", "|", "@elevator", "<back"]),
    "rest_east": (2.6, .38, "y", ["<back", "@restrooms", "Restrooms", "|", "@bag", "<back"]),
    "claim_down": (2.6, .38, "y", ["<down", "@bag", "Baggage claim", "|", "@stairs"]),
    "depart_up": (2.6, .38, "y", ["<up", "@plane", "Departures", "|", "@stairs"]),
    "exits": (2.6, .38, "k", ["<left", "Exit", "|", "Exit", "<right"]),
    "ground": (3.1, .38, "y", ["<down", "Ground transportation", "|", "~39 floors"]),
    "connecting": (2.6, .38, "y", ["<back", "@plane", "Connecting flights"]),
    "concourses": (3.0, .38, "k", ["Concourses", "[ ]", "[ ]", "[ ]", "[D]", "|", "<up"]),
    "security": (2.6, .38, "k", ["Security", "|", "~Have nothing ready"]),
    "checkin": (3.4, .38, "k", ["@bag", "Check-in", "|", "~All flights. All passenger."]),
    "claim_1": (1.9, .38, "y", ["@bag", "Baggage", "|", "[1]"]),
    "claim_3": (1.9, .38, "y", ["@bag", "Baggage", "|", "[3]"]),
    "lost": (2.9, .38, "k", ["@question", "Lost and Found", "|", "~In that order"]),
    "quiet": (1.3, .28, "k", ["Quiet Room", "|", "~Seats 2"]),
    "smoking": (1.9, .28, "k", ["@smoke", "Smoking Lounge"]),
    "crew": (1.3, .28, "k", ["Crew Only"]),
    "phones": (1.3, .28, "k", ["@phone", "Telephones"]),
    "meeting": (2.2, .38, "y", ["Meeting point", "|", "~Be early"]),
    "gate_d1": (2.0, .52, "k", ["{D1}", "Gate", "|", "@plane"]),
    "gate_d2": (2.0, .52, "k", ["{D2}", "Gate", "|", "@plane"]),
    "gate_d3": (2.0, .52, "k", ["{D3}", "Gate", "|", "@plane"]),
    "gate_d4": (2.0, .52, "k", ["{D4}", "Gate", "|", "@plane"]),
    "stand": (1.2, .3, "k", ["~Stand right", "|", "~Walk left"]),
    "walk_end": (.62, .3, "y", ["~This ends"]),
}


def draw_sign(w, h, scheme, parts):
    back, ink = (YELLOW, BLACK) if scheme == "y" else (BLACK, YELLOW)
    image = Image.new("RGB", (w, h), back)
    draw = ImageDraw.Draw(image)
    pad, gap = h * .2, h * .16

    def measure(part):
        if part[0] in "<@":
            return h * .72
        if part[0] == "[":
            return h * .7
        if part[0] == "{":
            return font("sign", int(h * .92)).getlength(part[1:-1]) + h * .3
        if part[0] == "~":
            return font("sign", int(h * .46)).getlength(part[1:])
        return font("sign", int(h * .68)).getlength(part)

    def put(part, x):
        if part[0] == "<":
            arrow(draw, x, h * .14, h * .72, part[1:], ink)
        elif part[0] == "@":
            icon(draw, part[1:], x, h * .14, h * .72, ink, back)
        elif part[0] == "[":
            shut = part == "[ ]"
            draw.rounded_rectangle([x, h * .15, x + h * .7, h * .85], h * .06, fill=("#2a2a28" if scheme == "k" else "#d9a30a") if shut else ink)
            if not shut:
                draw.text((x + h * .35, h * .75), part[1:-1], font=font("sign", int(h * .62)), fill=back, anchor="ms")
        elif part[0] == "{":
            wide = measure(part)
            draw.rectangle([0, 0, x + wide, h], fill=YELLOW)
            draw.text((x + wide / 2 - h * .08, h * .84), part[1:-1], font=font("sign", int(h * .92)), fill=BLACK, anchor="ms")
        elif part[0] == "~":
            draw.text((x, h * .66), part[1:], font=font("sign", int(h * .46)), fill=ink, anchor="ls")
        else:
            draw.text((x, h * .73), part, font=font("sign", int(h * .68)), fill=ink, anchor="ls")
    split = parts.index("|") if "|" in parts else len(parts)
    x = pad
    for part in parts[:split]:
        put(part, x)
        x += measure(part) + gap
    end = w - pad
    for part in reversed(parts[split + 1:]):
        end -= measure(part)
        put(part, end)
        end -= gap
    if end < x - gap - 1:
        print("too tight:", parts)
    return image


def pack(images, width):
    """Shelves of pictures. Returns the sheet and each one's place as [x, y, w, h] from 0 to 1."""
    x = y = tall = 0
    places = {}
    for name, image in sorted(images.items(), key=lambda pair: (-pair[1].height, pair[0])):
        if x + image.width > width:
            x, y, tall = 0, y + tall + 4, 0
        places[name] = (x, y, image.width, image.height)
        x, tall = x + image.width + 4, max(tall, image.height)
    height = 2 ** math.ceil(math.log2(y + tall))
    sheet = Image.new("RGB", (width, height), "#121212")
    for name, image in images.items():
        sheet.paste(image, places[name][:2])
    return sheet, {name: [round(a / b, 6) for a, b in zip(place, (width, height, width, height))] for name, place in sorted(places.items())}


def record(name, value):
    data = json.loads(SHEETS.read_text()) if SHEETS.exists() else {}
    data[name] = value
    lines = []
    for sheet, places in sorted(data.items()):
        lines.append(f'  "{sheet}": {{\n' + ",\n".join(f"    {json.dumps(k)}: {json.dumps(v)}" for k, v in places.items()) + "\n  }")
    SHEETS.write_text("{\n" + ",\n".join(lines) + "\n}\n")


def signs():
    scale = 380
    images = {name: draw_sign(int(w * scale), int(h * scale), scheme, parts) for name, (w, h, scheme, parts) in SIGNS.items()}
    sheet, places = pack(images, 2048)
    sheet.save(OUT / "signs.png")
    record("signs", {name: {"size": list(SIGNS[name][:2]), "at": place} for name, place in places.items()})


# --- Posters

PW, PH = 512, 768


def page(color):
    image = Image.new("RGB", (PW * 2, PH * 2), color)
    return image, ImageDraw.Draw(image)


def say(draw, text, x, y, size, color, face="sign", anchor="mm"):
    draw.text((x * 2, y * 2), text, font=font(face, size * 2), fill=color, anchor=anchor)


def fade(image, top, bottom, y0=0, y1=PH * 2):
    a, b = (np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)]) for c in (top, bottom))
    t = np.linspace(0, 1, y1 - y0)[:, None, None]
    strip = np.repeat(a * (1 - t) + b * t, image.width, axis=1).astype("uint8")
    image.paste(Image.fromarray(strip), (0, y0))


def poster_concourse_e():
    image, d = page("#d9cfb4")
    cx, cy = PW, 620
    for i in range(14, 0, -1): # A corridor of frames, each a little lighter.
        k = i / 14
        w, h = 460 * k ** 1.7 * 2 / 2, 520 * k ** 1.7
        t = 1 - k
        tone = tuple(int(a + (b - a) * t) for a, b in zip((38, 62, 68), (244, 232, 196)))
        d.rectangle([cx - w, cy - h, cx + w, cy + h], fill=tone)
        d.polygon([(cx - w, cy + h), (cx + w, cy + h), (cx + w * .8, cy + h * .86), (cx - w * .8, cy + h * .86)], fill=tuple(int(c * .86) for c in tone))
    d.rectangle([0, 1140, PW * 2, PH * 2], fill="#1d3338")
    say(d, "CONCOURSE E", PW / 2, 618, 74, YELLOW)
    say(d, "Opening fall 1991", PW / 2, 676, 34, WHITE, "sign_light")
    say(d, "Thank you for your patience since then.", PW / 2, 724, 22, "#9fb4b0", "sign_light")
    return image


def poster_ordinary():
    image, d = page("#c9562f")
    fade(image, "#e9b14a", "#b8432f", 0, 1040)
    d.ellipse([PW - 210, 380, PW + 210, 800], fill="#f6e3b0")
    for i in range(9):
        y = 640 + i * 44
        d.rectangle([0, y, PW * 2, y + 10 + i * 3], fill="#8f2f2b")
    icon(d, "plane", 300, 330, 430, "#5a1d22", "#fff")
    d.rectangle([0, 1040, PW * 2, PH * 2], fill="#f1e8d2")
    say(d, "ORDINARY AIR LINES", PW / 2, 572, 54, "#5a1d22")
    d.rectangle([120, 1214, PW * 2 - 120, 1220], fill="#5a1d22")
    say(d, "Everywhere is on the way.", PW / 2, 648, 38, "#5a1d22", "sign_light")
    say(d, "Now with a nonstop.", PW / 2, 712, 24, "#a5695b", "sign_light")
    return image


def poster_mezzanine():
    image, d = page("#16343b")
    fade(image, "#6fb0a8", "#f0cf8b", 0, 980)
    d.ellipse([610, 130, 850, 370], fill="#f7ead0")
    for x, w, h in ((40, 190, 520), (250, 140, 700), (410, 220, 440), (650, 160, 600), (830, 170, 480)):
        d.rectangle([x, 980 - h, x + w, 980], fill="#2f6470")
        for wy in range(int(980 - h) + 30, 960, 46):
            for wx in range(x + 18, x + w - 24, 40):
                d.rectangle([wx, wy, wx + 16, wy + 24], fill="#f0cf8b" if (wx * 7 + wy) % 5 < 2 else "#285560")
    d.rectangle([0, 800, PW * 2, 836], fill="#16343b") # The balcony, the whole attraction.
    for x in range(0, PW * 2, 40):
        d.rectangle([x, 836, x + 10, 980], fill="#16343b")
    d.rectangle([0, 980, PW * 2, PH * 2], fill="#16343b")
    say(d, "THE MEZZANINE", PW / 2, 562, 74, "#f0cf8b")
    say(d, "Only a few floors from here.", PW / 2, 628, 34, WHITE, "sign_light")
    say(d, "Twice daily. Bring a railing.", PW / 2, 706, 24, "#7fa7a4", "sign_light")
    return image


def poster_tuesday():
    image, d = page("#efe6d0")
    d.rounded_rectangle([170, 150, PW * 2 - 170, 900], 30, fill="#ffffff", outline="#2b2b2b", width=8)
    d.rectangle([174, 190, PW * 2 - 174, 380], fill="#a5302c")
    say(d, "TUESDAY", PW / 2, 143, 82, WHITE)
    say(d, "LAST", PW / 2, 325, 190, "#2b2b2b")
    for x in (330, 694):
        d.ellipse([x - 24, 126, x + 24, 174], fill="#2b2b2b")
    d.polygon([(1024 - 170 - 150, 900), (1024 - 170, 750), (1024 - 170 - 150, 760)], fill="#d8cfb8")
    say(d, "GO BACK", PW / 2, 536, 96, "#a5302c")
    say(d, "Flights leave Wednesday and arrive the day before.", PW / 2, 614, 25, "#2b2b2b", "sign_light")
    say(d, "ORDINARY AIR LINES", PW / 2, 706, 28, "#a5302c")
    return image


def poster_unattended():
    image, d = page(YELLOW)
    person(d, PW, 190, 640, BLACK)
    d.rounded_rectangle([PW + 150, 640, PW + 330, 826], 16, fill=BLACK)
    d.rectangle([PW + 205, 600, PW + 217, 650], fill=BLACK); d.rectangle([PW + 262, 600, PW + 274, 650], fill=BLACK); d.rectangle([PW + 205, 600, PW + 274, 612], fill=BLACK)
    d.rectangle([0, 940, PW * 2, PH * 2], fill=BLACK)
    say(d, "ARE YOU UNATTENDED?", PW / 2, 528, 60, YELLOW)
    say(d, "Unattended passengers may be", PW / 2, 606, 32, WHITE, "sign_light")
    say(d, "removed, or simply left.", PW / 2, 646, 32, WHITE, "sign_light")
    say(d, "See an agent. If you see one, tell us.", PW / 2, 722, 24, "#b9b3a0", "sign_light")
    return image


def poster_warm():
    image, d = page("#f2a65a")
    fade(image, "#f07f4f", "#f8d98c", 0, 900)
    d.ellipse([PW - 170, 520, PW + 170, 860], fill="#fff3cd")
    d.rectangle([0, 780, PW * 2, 1060], fill="#2a7f86")
    for i in range(9):
        w = 170 - i * 14
        d.rectangle([PW - w, 800 + i * 26, PW + w, 808 + i * 26], fill="#f8d98c")
    d.polygon([(0, 1060), (0, 960), (420, 1000), (800, 1060)], fill="#e8c98a")
    for a in range(7): # One palm, leaning in.
        t = math.radians(-160 + a * 24)
        d.polygon([(210, 420), (210 + math.cos(t) * 250, 420 + math.sin(t) * 130 + abs(a - 3) * 26), (210 + math.cos(t + .3) * 120, 420 + math.sin(t + .3) * 110)], fill="#1e4a3c")
    d.line([(210, 420), (190, 700), (120, 1000)], fill="#3b2a22", width=26)
    d.rectangle([0, 1060, PW * 2, PH * 2], fill="#1e4a3c")
    say(d, "SOMEWHERE WARM", PW / 2, 590, 66, "#f8d98c")
    say(d, "Details at the gate.", PW / 2, 652, 34, WHITE, "sign_light")
    say(d, "Temperature not available.", PW / 2, 718, 24, "#8fb3a2", "sign_light")
    return image


def posters():
    images = {name[7:]: made().resize((PW, PH), Image.LANCZOS) for name, made in globals().items() if name.startswith("poster_")}
    sheet, places = pack(images, 2048)
    sheet.save(OUT / "posters.png")
    record("posters", places)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or ["carpet", "terrazzo", "wall", "flaps", "signs", "posters"]:
        globals()[name]()
