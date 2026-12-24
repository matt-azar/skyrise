#!/usr/bin/env python3
"""Paints the skill games of Cloud Pier into art/textures/pier_throwing/: signs, tin targets, the shooting
gallery's lake and the high striker's ranks. PAINT in game/props/pier/throwing_mesh.gd says where each is.

  tools/assets/pier_throwing.py && tools/assets/compress.py art/textures/pier_throwing   (after an import)
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2] / "art"
OUT = ROOT / "textures/pier_throwing"
OUT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(36)
CREAM, CORAL, TEAL, NAVY, BUTTER, INK = "#dccfae", "#a8503f", "#437872", "#28344e", "#cf9f52", "#2b2622"


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"fonts/{name}.ttf"), size)


def noise(w, h, cell_w, cell_h=None):
    cell_h = cell_h or cell_w
    small = (rng.random((h // cell_h + 3, w // cell_w + 3)) * 255).astype(np.uint8)
    big = Image.fromarray(small).resize(((w // cell_w + 3) * cell_w, (h // cell_h + 3) * cell_h), Image.BICUBIC)
    return np.asarray(big, np.float32)[cell_h:cell_h + h, cell_w:cell_w + w] / 255


def worn(img, under="#85796a", much=0.5, tall=1.0, edges=True, dirt="#6d5a40"):
    """Sixty years of damp: paint gone in flakes, more at the edges, grime and runs."""
    w, h = img.size
    a = np.asarray(img.convert("RGB"), np.float32) / 255
    rgb = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
    n = noise(w, h, 90, int(90 * tall)) * 0.35 + noise(w, h, 26, int(26 * tall)) * 0.35 + noise(w, h, 7, int(7 * tall)) * 0.3
    if edges:
        x, y = np.meshgrid(np.minimum(np.arange(w), np.arange(w)[::-1]), np.minimum(np.arange(h), np.arange(h)[::-1]))
        n = n + 0.16 * np.exp(-np.minimum(x, y) / 14.0)
    gone = np.clip((n - (0.76 - 0.16 * much)) * 18, 0, 1)[..., None]
    lip = np.clip((n - (0.735 - 0.16 * much)) * 18, 0, 1)[..., None] - gone
    grain = noise(w, h, 3, 40)[..., None]
    a = a * (0.92 + 0.1 * noise(w, h, 5)[..., None]) * (1 - 0.18 * noise(w, h, 160)[..., None]) + lip * 0.1
    runs = np.clip(noise(w, h, 16, 260) - 0.6, 0, 1)[..., None] * 1.1
    a = a * (1 - runs) + a * rgb(dirt) * 1.6 * runs
    a = a * (1 - gone) + rgb(under) * (0.65 + 0.5 * grain) * gone
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def fit(d, text, name, box, fill, shadow=None, most=999, anchor="mm", drop=5):
    x0, y0, x1, y1 = box
    size = most
    while size > 8:
        f = font(name, size)
        l, t, r, b = d.textbbox((0, 0), text, font=f)
        if r - l <= x1 - x0 and b - t <= y1 - y0:
            break
        size -= 2
    cx, cy = (x0 + x1) / 2 - (l + r) / 2, (y0 + y1) / 2 - (t + b) / 2
    if shadow:
        d.text((cx + drop, cy + drop), text, font=f, fill=shadow)
    d.text((cx, cy), text, font=f, fill=fill)


def star(cx, cy, r, inner=0.42, turn=-90, points=5):
    return [(cx + math.cos(math.radians(turn + i * 180 / points)) * r * (1 if i % 2 == 0 else inner),
             cy + math.sin(math.radians(turn + i * 180 / points)) * r * (1 if i % 2 == 0 else inner)) for i in range(points * 2)]


def board(w, h, ground, line):
    img = Image.new("RGB", (w, h), ground)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((14, 14, w - 15, h - 15), 26, outline=line, width=7)
    d.rounded_rectangle((28, 28, w - 29, h - 29), 18, outline=line, width=2)
    return img, d


DUCK = [(14, 150), (40, 118), (72, 108), (92, 116), (100, 84), (128, 54), (166, 46), (200, 62), (216, 94), (212, 128), (238, 150),
        (300, 150), (366, 138), (430, 108), (478, 74), (494, 88), (478, 150), (448, 212), (400, 262), (330, 292), (240, 298), (166, 280),
        (118, 240), (104, 196), (112, 158), (84, 152), (46, 160), (22, 164)]


def duck(w, h):
    """A mallard as a sign painter would do it in four pots of paint, facing left."""
    img = Image.new("RGB", (w, h), "#7c5f3f")
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 240, 150), fill="#2f5a48") # Head
    d.polygon([(0, 90), (100, 90), (112, 160), (0, 180)], fill=BUTTER) # Bill
    d.line((20, 146, 96, 134), fill="#6a4a22", width=4)
    d.polygon([(100, 156), (236, 140), (244, 172), (106, 184)], fill=CREAM) # Collar
    d.polygon([(90, 182), (250, 168), (236, 310), (90, 310)], fill="#7a3e2c") # Breast
    d.polygon([(236, 168), (500, 60), (500, 310), (224, 310)], fill="#a89876")
    d.polygon([(420, 100), (500, 50), (500, 180), (438, 186)], fill=INK)
    d.pieslice((214, 128, 470, 268), 8, 196, fill="#6f7f86", outline=INK, width=4) # Wing
    for i in range(4):
        d.arc((236 + i * 28, 140, 452 - i * 8, 252 - i * 10), 20, 150, fill=INK, width=3)
    d.polygon([(330, 246), (420, 214), (432, 232), (346, 264)], fill="#35528a")
    d.ellipse((140, 72, 166, 98), fill=CREAM)
    d.ellipse((147, 78, 161, 92), fill=INK)
    d.line(DUCK + [DUCK[0]], fill=INK, width=7, joint="curve")
    return img


def lake(w=2048, h=880):
    sky = np.linspace(0, 1, h)[:, None, None]
    top, low = np.array([0.36, 0.47, 0.47]), np.array([0.86, 0.66, 0.42])
    a = np.repeat(top + (low - top) * np.clip(sky * 1.75, 0, 1) ** 1.2, w, 1)
    a += (noise(w, h, 140, 9)[..., None] - 0.5) * 0.07 # Brush strokes
    img = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    d.ellipse((1240, 250, 1450, 460), fill="#e2b271")
    d.ellipse((1262, 272, 1428, 438), fill="#ecc88b")
    for y, x0, x1 in ((180, 160, 720), (210, 260, 900), (120, 1100, 1720), (330, 1480, 2010), (300, 40, 420)): # Clouds
        d.rounded_rectangle((x0, y, x1, y + 16), 8, fill="#d9b98c")
        d.rounded_rectangle((x0 + 80, y - 18, x1 - 160, y), 9, fill="#dcc19a")
    shore = 470
    for color, base, size, step in (("#7d8a80", 380, 60, 300), ("#5c7168", 410, 44, 170)): # Hills
        d.polygon([(0, shore)] + [(x, base - size * math.sin(x / step + step) - 14 * math.sin(x / 47)) for x in range(0, w + 8, 8)] + [(w, shore)], fill=color)
    x = 0
    while x < w: # Pines
        tall = 34 + 58 * abs(math.sin(x * 0.0061 + 0.7)) * rng.uniform(0.6, 1)
        for k in range(3):
            d.polygon([(x - 15 + k * 4, shore - tall * 0.3 * k), (x + 15 - k * 4, shore - tall * 0.3 * k), (x, shore - tall * (0.5 + 0.25 * k))], fill="#34493f")
        x += int(rng.integers(12, 34))
    d.rectangle((0, shore, w, h), fill="#4d7672")
    d.rectangle((0, shore, w, shore + 12), fill="#2e443d")
    for _ in range(520): # Water, in flat strokes that widen toward the front
        y = shore + 14 + (h - shore - 14) * rng.random() ** 1.3
        near = (y - shore) / (h - shore)
        x, long = rng.integers(-60, w), 30 + 190 * near * rng.random()
        glint = abs(x + long / 2 - 1345) < 130 + 100 * near
        d.rounded_rectangle((x, y, x + long, y + 3 + 7 * near), 4, fill="#dfb778" if glint and rng.random() < 0.6 else ("#3b625f", "#628b83", "#719a8d", "#456c69")[rng.integers(4)])
    for x, y, s in ((520, 150, 26), (585, 128, 24), (650, 112, 22), (575, 178, 22), (640, 196, 20), (708, 132, 19)): # Ducks going south
        d.line([(x - s, y - s * 0.55), (x - s * 0.3, y - s * 0.15), (x, y + 2), (x + s * 0.35, y - s * 0.2), (x + s, y - s * 0.4)], fill="#2c2f2c", width=6, joint="curve")
    for side in (0, 1): # Reeds
        for _ in range(95):
            x = (rng.random() ** 1.6) * 330
            x = x if side == 0 else w - x
            top_y = 330 + 260 * rng.random() + abs(x - (0 if side == 0 else w)) * 0.7
            lean = rng.uniform(-34, 34)
            d.line([(x, h), (x + lean * 0.4, (h + top_y) / 2), (x + lean, top_y)], fill=("#2f4a36", "#48633f", "#6f6a3a")[rng.integers(3)], width=7, joint="curve")
            if rng.random() < 0.3:
                d.rounded_rectangle((x + lean - 8, top_y - 30, x + lean + 8, top_y + 34), 8, fill="#5a3a26")
    img = worn(img, "#8c8070", 0.42, 2.2)
    d = ImageDraw.Draw(img)
    for x in range(0, w, 256): # The boards it is painted on
        d.line((x, 0, x, h), fill="#3c3a34", width=4)
        d.line((x + 4, 0, x + 4, h), fill="#a7977d", width=1)
    for _ in range(420): # A lifetime of misses
        x, y, r = rng.normal(w / 2, w / 4.2), rng.normal(h * 0.42, h * 0.24), rng.uniform(2, 4.5)
        d.ellipse((x - r - 1.5, y - r - 1.5, x + r + 1.5, y + r + 1.5), fill="#97886f")
        d.ellipse((x - r, y - r, x + r, y + r), fill="#2a2520")
    img.save(OUT / "lake.jpg", quality=88)


def placard(lines, w=300, h=400):
    img = Image.new("RGB", (w, h), CREAM)
    d = ImageDraw.Draw(img)
    d.rectangle((10, 10, w - 11, h - 11), outline=CORAL, width=5)
    y, room = 28, (h - 56) / sum(k for _, _, k, _ in lines)
    for text, name, share, color in lines:
        fit(d, text, name, (26, y + 4, w - 26, y + room * share - 6), color)
        y += room * share
    return worn(img, "#9b8a6c", 0.12, dirt="#8a6a3c")


def chalk(img, seed=1):
    """Breaks white letters up like chalk on slate, over old smears."""
    w, h = img.size
    a = np.asarray(img.convert("L"), np.float32) / 255
    a *= np.clip(noise(w, h, 2) * 1.5 + 0.1, 0, 1) * 0.85
    smear = np.clip(noise(w, h, 60, 26) - 0.45, 0, 1) * 0.35
    ground = np.array([0.15, 0.165, 0.16]) + smear[..., None]
    out = ground * (1 - a[..., None]) + np.array([0.9, 0.88, 0.82]) * a[..., None]
    out = Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))
    ImageDraw.Draw(out).rectangle((0, 0, w - 1, h - 1), outline="#6f5b43", width=12)
    return out


def paint():
    sheet = Image.new("RGB", (2048, 2048), "#6b5a45")
    # The shooting gallery
    img, d = board(2048, 320, NAVY, BUTTER)
    fit(d, "DUCK SEASON", "sign", (420, 44, 1628, 218), CREAM, "#0f1626", drop=9)
    fit(d, "14 SHOTS       THE DUCKS DO NOT MIND       MIND THE BELL", "sign_light", (430, 236, 1618, 282), BUTTER)
    for x, flip in ((60, False), (1708, True)):
        bird = Image.new("L", (512, 340), 0)
        ImageDraw.Draw(bird).polygon(DUCK, fill=255)
        pic = duck(512, 340)
        if flip:
            bird, pic = bird.transpose(Image.FLIP_LEFT_RIGHT), pic.transpose(Image.FLIP_LEFT_RIGHT)
        size = (290, 192)
        img.paste(pic.resize(size, Image.LANCZOS), (x, 62), bird.resize(size, Image.LANCZOS))
    sheet.paste(worn(img, much=0.5), (0, 0))
    # The three stalls
    for (x, y), name, small, ground, line, ink, shadow in (
            ((0, 320), "MILK BOTTLES", "THREE BALLS  *  CLEAR THE TABLE", CORAL, CREAM, CREAM, "#5c241c"),
            ((1024, 320), "RING TOSS", "SIX RINGS  *  GOLD COUNTS DOUBLE", TEAL, CREAM, CREAM, "#1d3b38"),
            ((0, 600), "BALLOON DARTS", "FIVE DARTS  *  THEY WERE ROUND ONCE", BUTTER, CORAL, "#7c2f24", "#e8cf98")):
        img, d = board(1024, 280, ground, line)
        fit(d, name, "sign", (56, 44, 968, 186), ink, shadow, drop=6)
        fit(d, small, "sign_light", (90, 204, 934, 240), ink)
        sheet.paste(worn(img, much=0.55), (x, y))
    img, d = board(1024, 280, CREAM, TEAL) # Around the back
    fit(d, "MORE GAMES", "sign", (60, 46, 700, 150), CORAL)
    fit(d, "ROUND THE BACK", "sign_light", (60, 164, 700, 232), TEAL)
    d.rounded_rectangle((730, 112, 850, 168), 10, fill=CORAL)
    d.polygon([(842, 66), (968, 140), (842, 214)], fill=CORAL)
    sheet.paste(worn(img, much=0.6), (1024, 600))
    # Slates
    img = Image.new("L", (400, 400), 0)
    d = ImageDraw.Draw(img)
    d.text((200, 52), "HIGH SCORES", font=font("hand", 58), fill=255, anchor="mm")
    d.line((60, 88, 338, 84), fill=255, width=4)
    for i, (who, what, k) in enumerate((("LEO", "24", 0.6), ("W. OAKE", "21", 0.75), ("DOLORES", "19", 0.7), ("IVY", "44", 1.0))):
        d.text((52, 130 + i * 58), who, font=font("hand", 60), fill=int(255 * k), anchor="lm")
        d.text((350, 130 + i * 58), what, font=font("hand", 60), fill=int(255 * k), anchor="rm")
    sheet.paste(chalk(img), (0, 880))
    img = Image.new("L", (448, 200), 0)
    ImageDraw.Draw(img).text((34, 100), "BEST", font=font("hand", 74), fill=235, anchor="lm")
    sheet.paste(chalk(img), (1600, 880))
    # Rules
    for x, lines in ((400, (("3 BALLS", "sign", 3, CORAL), ("ALL OFF", "sign_light", 2, INK), ("THE TABLE", "sign_light", 2, INK), ("LYING DOWN", "sign_light", 1.4, TEAL), ("IS NOT OFF", "sign_light", 1.4, TEAL))),
                     (700, (("6 RINGS", "sign", 3, CORAL), ("ROUND A NECK", "sign_light", 1.6, INK), ("AND FLAT", "sign_light", 1.6, INK), ("LEANERS", "sign", 2, TEAL), ("BY REQUEST", "sign_light", 1.3, TEAL))),
                     (1000, (("5 DARTS", "sign", 3, CORAL), ("POINT", "sign_light", 1.8, INK), ("AWAY FROM", "sign_light", 1.6, INK), ("YOURSELF", "sign_light", 1.8, INK), ("AND OTHERS", "sign_light", 1.2, TEAL))),
                     (1300, (("SCORES", "sign", 2.2, CORAL), ("DUCK  1", "sign_light", 1.6, INK), ("SMALL DUCK  2", "sign_light", 1.6, INK), ("STAR  2   PIPE  1", "sign_light", 1.6, INK), ("BELL  5", "sign", 2.2, TEAL)))):
        sheet.paste(placard(lines), (x, 880))
    d = ImageDraw.Draw(sheet)
    img = Image.new("RGB", (448, 200), NAVY) # Headings for the gallery's two numbers
    e = ImageDraw.Draw(img)
    e.rectangle((8, 8, 439, 191), outline=BUTTER, width=5)
    e.line((224, 8, 224, 191), fill=BUTTER, width=4)
    fit(e, "POINTS", "sign", (30, 22, 206, 60), CREAM)
    fit(e, "SHOTS", "sign", (244, 22, 418, 60), CREAM)
    sheet.paste(worn(img, much=0.2), (1600, 1080))
    # Tin
    sheet.paste(worn(duck(512, 340), "#6b4430", 0.45, edges=False, dirt="#7a4a2a"), (0, 1280))
    img = Image.new("RGB", (400, 400), BUTTER)
    e = ImageDraw.Draw(img)
    e.polygon(star(200, 200, 199), fill=CORAL)
    e.polygon(star(200, 200, 150), fill=CREAM)
    e.ellipse((140, 140, 260, 260), fill=TEAL)
    e.ellipse((176, 176, 224, 224), fill=INK)
    sheet.paste(worn(img, "#6b4430", 0.5, edges=False, dirt="#7a4a2a"), (512, 1280))
    img = Image.new("RGB", (400, 400), CORAL)
    e = ImageDraw.Draw(img)
    for r, c in ((200, CORAL), (156, CREAM), (112, CORAL), (70, INK)):
        e.ellipse((200 - r, 200 - r, 200 + r, 200 + r), fill=c)
    sheet.paste(worn(img, "#6b4430", 0.4, edges=False, dirt="#7a4a2a"), (912, 1280))
    for i, text in enumerate(("1", "2", "3", "5")): # Tags behind the balloons
        img = Image.new("RGB", (128, 128), CREAM if i < 3 else BUTTER)
        e = ImageDraw.Draw(img)
        e.rectangle((6, 6, 121, 121), outline=(TEAL, CORAL, NAVY, CORAL)[i], width=5)
        if i == 3:
            e.polygon(star(64, 66, 54), fill=CORAL)
        fit(e, text, "sign", (30, 32, 98, 96), CREAM if i == 3 else INK)
        sheet.paste(worn(img, "#9b8a6c", 0.1), (1312 + i * 128, 1280))
    # The high striker's heading, and the side of the stalls
    img, d = board(1024, 340, CORAL, CREAM)
    fit(d, "HIGH STRIKER", "sign", (60, 50, 964, 214), CREAM, "#5c241c", drop=7)
    fit(d, "RING THE BELL  *  HEAR IT ON THREE DECKS", "sign_light", (80, 236, 944, 286), CREAM)
    sheet.paste(worn(img, much=0.55), (0, 1700))
    img, d = board(1024, 340, TEAL, BUTTER)
    fit(d, "LEO PRUITT'S", "script", (80, 36, 944, 156), BUTTER, "#1d3b38", drop=5)
    fit(d, "GAMES OF SKILL", "sign", (70, 160, 954, 262), CREAM, "#1d3b38", drop=6)
    fit(d, "NO CHILD UNDER 44 INCHES GOES HOME WITHOUT A PRIZE", "sign_light", (90, 272, 934, 304), CREAM)
    sheet.paste(worn(img, much=0.6), (1024, 1700))
    img = Image.new("RGB", (512, 256), DARK := "#241d19") # The three rifles' tags
    e = ImageDraw.Draw(img)
    for i in range(3):
        e.rounded_rectangle((8 + i * 168, 8, 160 + i * 168, 120), 14, fill="#cbb27a", outline=INK, width=4)
        fit(e, "No. %d" % (i + 1), "typed", (26 + i * 168, 34, 142 + i * 168, 96), INK)
    sheet.paste(img, (1312, 1420))
    sheet.save(OUT / "paint.jpg", quality=90)


RANKS = ["SEASICK", "LANDLUBBER", "PASSENGER", "DECKHAND", "BOSUN", "FIRST MATE", "CAPTAIN", "ADMIRAL"]


def striker(w=384, h=2880):
    """The ranks, bottom to top, split evenly up the tower. The puck's slot runs up the middle."""
    img = Image.new("RGB", (w, h), CREAM)
    d = ImageDraw.Draw(img)
    grounds = [TEAL, CREAM, BUTTER, TEAL, CREAM, BUTTER, CORAL, NAVY]
    each = h / len(RANKS)
    for i, name in enumerate(RANKS):
        y = int(h - (i + 1) * each)
        ground = grounds[i]
        d.rectangle((0, y, w, y + each), fill=ground)
        d.line((0, y, w, y), fill=INK, width=5)
        ink = INK if ground in (CREAM, BUTTER) else CREAM
        for x0, x1, turn in ((22, 150, 90), (w - 150, w - 22, -90)): # Up one side and down the other
            word = Image.new("L", (int(each) - 40, x1 - x0), 0)
            fit(ImageDraw.Draw(word), name, "sign", (0, 14, word.width, word.height - 14), 255, most=92)
            word = word.rotate(turn, expand=True)
            img.paste(Image.new("RGB", word.size, ink), (x0, y + 20), word)
        for k in range(1, 5):
            tick = int(y + each * k / 5)
            d.line((w / 2 - 40, tick, w / 2 - 24, tick), fill=ink, width=4)
            d.line((w / 2 + 24, tick, w / 2 + 40, tick), fill=ink, width=4)
    d.rectangle((w / 2 - 20, 0, w / 2 + 20, h), fill="#231d1a")
    worn(img, much=0.45, tall=1.8).save(OUT / "ranks.jpg", quality=88)


lake()
paint()
striker()
