#!/usr/bin/env python3
"""Paints the slot hall: the reels' symbols, the lit glass of every machine and the big wheel. Needs Pillow.

  tools/casino/slots_odds.py && tools/casino/slots_art.py && scripts/generate && tools/assets/compress.py art/textures/casino_slots
"""
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from slots_symbols import *

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/casino_slots"
FINE = 2
PAPER = "#f4ead0"
# Ground, rays, name and trim of each machine's glass, and the lettering of its name.
LOOKS = {
    "mule": ("#1f7f7a", "#2a9a92", YELLOW, CORAL, "round"),
    "rabbit": ("#c8452f", "#dc5a38", CREAM, GOLD, "script"),
    "pete": ("#e08a30", "#eea043", "#5a1f1a", TEAL, "sign"),
    "atom": ("#17284f", "#20386a", "#5ce0d4", CORAL, "round"),
    "moon": ("#4a1d4e", "#612a64", "#ffd98a", TURQUOISE, "script"),
    "mermaid": ("#0f6f78", "#17848c", "#ffd0c0", GOLD, "deco"),
    "owl": ("#241a38", "#31244a", GOLD, TANGERINE, "deco"),
    "comet": ("#0f1830", "#18264a", "#ffd68a", CORAL, "script"),
}


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), round(size))


class Sheet:
    def __init__(self, width, height, ground="#000000"):
        self.image = Image.new("RGB", (width * FINE, height * FINE), ground)
        self.draw = ImageDraw.Draw(self.image)

    def box(self, x, y, w, h, fill, radius=0, edge=None, line=0):
        self.draw.rounded_rectangle([x * FINE, y * FINE, (x + w) * FINE - 1, (y + h) * FINE - 1], radius * FINE, fill, edge, round(line * FINE))

    def rays(self, x, y, w, h, cx, cy, a, b, count=18):
        """A sunburst from (cx, cy) inside the box."""
        part = Image.new("RGB", (round(w * FINE), round(h * FINE)), a)
        draw, far = ImageDraw.Draw(part), (w + h) * FINE * 1.5
        for i in range(count):
            t, u = math.tau * i / count, math.tau * (i + 0.5) / count
            draw.polygon([(cx * FINE, cy * FINE), (cx * FINE + far * math.cos(t), cy * FINE + far * math.sin(t)), (cx * FINE + far * math.cos(u), cy * FINE + far * math.sin(u))], fill=b)
        self.image.paste(part, (round(x * FINE), round(y * FINE)))

    def write(self, text, x, y, size, color, face="sign", anchor="mm", wide=None, shadow=None):
        letters = font(face, size * FINE)
        if wide and letters.getlength(text) > wide * FINE:
            letters = font(face, size * FINE * wide * FINE / letters.getlength(text))
        if shadow:
            off = max(1, size * 0.05) * FINE
            self.draw.text((x * FINE + off, y * FINE + off), text, shadow, letters, anchor)
        self.draw.text((x * FINE, y * FINE), text, color, letters, anchor)

    def symbol(self, name, x, y, size):
        globals()[name](Pen(self.image, x * FINE, y * FINE, size * FINE / 2))

    def save(self, name):
        self.image.resize((self.image.width // FINE, self.image.height // FINE), Image.LANCZOS).save(OUT / f"{name}.png")


def symbols(data):
    """Eight rows of six symbols, and the counters' digits in the last two columns."""
    sheet, cell = Sheet(2048, 2048, PAPER), 256
    for theme in data.values():
        for i, name in enumerate(theme["symbols"]):
            sheet.symbol(name, (i + 0.5) * cell, (theme["row"] + 0.5) * cell, cell * 0.84)
    for n in range(10):
        x, y = (6 + n % 2) * cell, n // 2 * cell
        sheet.box(x, y, cell, cell, "#15120f")
        sheet.write(str(n), x + cell / 2, y + cell / 2, 230, "#fff3d0", "sign")
    sheet.box(6 * cell, 5 * cell, 2 * cell, 3 * cell, "#15120f")
    sheet.save("symbols")


def glass(id, theme):
    """One machine's glass on a sheet of 1024: see CasinoSlotsBank.GLASS for where each part is."""
    ground, ray, ink, trim, face = LOOKS[id]
    top = theme["symbols"][0]
    sheet = Sheet(1024, 1024, ground)
    dark = "#140e14"
    # The marquee over the island.
    sheet.rays(0, 0, 1024, 288, 512, 330, ground, ray, 36)
    sheet.box(10, 10, 1004, 268, None, 26, trim, 7)
    for x in (140, 884):
        sheet.draw.ellipse([(x - 112) * FINE, 32 * FINE, (x + 112) * FINE, 256 * FINE], fill=PAPER, outline=trim, width=8 * FINE)
        sheet.symbol(top, x, 144, 188)
    sheet.write(theme["name"].upper() if face in ("sign", "round") else theme["name"], 512, 122, 132 if face != "script" else 150, ink, face, wide=490, shadow=dark)
    sheet.write(f"JACKPOT AT LEAST EVERY {theme['within']} PULLS", 512, 224, 30, PAPER, "sign", wide=480)
    # The top glass, with a hole for the counter.
    x, y = 0, 288
    sheet.rays(x, y, 640, 384, 150, 170, ground, ray, 28)
    sheet.box(x + 8, y + 8, 624, 368, None, 22, trim, 6)
    sheet.draw.ellipse([(x + 26) * FINE, (y + 24) * FINE, (x + 266) * FINE, (y + 264) * FINE], fill=PAPER, outline=trim, width=7 * FINE)
    sheet.symbol(top, x + 146, y + 144, 204)
    words = theme["name"].split()
    for n, word in enumerate(words):
        sheet.write(word.upper() if face in ("sign", "round") else word, x + 446, y + 88 + n * 92, 92 if face != "script" else 104, ink, face, wide=322, shadow=dark)
    sheet.write(f"JACKPOT {theme['pays'][0][2]}", x + 446, y + 250, 34, PAPER, "sign", wide=320)
    sheet.box(x + 24, y + 284, 592, 76, dark, 12, trim, 4)
    sheet.write("JACKPOT WITHIN", x + 44, y + 322, 34, "#ffd68a", "sign", "lm", 268)
    sheet.write("PULLS", x + 598, y + 322, 34, "#ffd68a", "sign", "rm")
    # The pay table.
    x, y = 0, 672
    sheet.box(x, y, 640, 320, PAPER)
    sheet.box(x + 6, y + 6, 628, 308, None, 16, trim, 6)
    sheet.write("PAYS", x + 66, y + 40, 32, ground, "sign")
    sheet.write("for each coin played", x + 112, y + 41, 21, INK, "sign_light", "lm")
    for n, (s, count, coins) in enumerate(theme["pays"]):
        cx, cy = x + 24 + (n % 2) * 304, y + 66 + n // 2 * 60
        if n % 4 in (0, 3):
            sheet.box(cx, cy, 296, 56, "#ead9b2", 8)
        for k in range(3):
            if k < count:
                sheet.symbol(theme["symbols"][s], cx + 34 + k * 56, cy + 28, 50)
            else:
                sheet.write("any", cx + 34 + k * 56, cy + 28, 20, "#8a7a5c", "sign_light")
        sheet.write(str(coins), cx + 284, cy + 29, 44, trim if n else CORAL, "sign", "rm")
    sheet.write(f"Pays back {theme['back']} in 100,", x + 480, y + 262, 24, INK, "sign_light")
    sheet.write("the jackpot counted.", x + 480, y + 290, 24, INK, "sign_light")
    # The round sign at each end.
    x, y = 640, 288
    sheet.rays(x, y, 384, 384, 192, 192, ground, ray, 24)
    sheet.draw.ellipse([(x + 26) * FINE, (y + 26) * FINE, (x + 358) * FINE, (y + 358) * FINE], fill=PAPER, outline=trim, width=12 * FINE)
    sheet.symbol(top, x + 192, y + 192, 286)
    # The coin plate.
    x, y = 640, 672
    sheet.box(x, y, 384, 96, dark)
    for n in range(3):
        sheet.box(x + 10 + n * 124, y + 10, 116, 76, trim, 10)
        sheet.write(str(n + 1), x + 36 + n * 124, y + 48, 50, PAPER, "sign")
        sheet.write("COIN" if n == 0 else "COINS", x + 88 + n * 124, y + 49, 19, PAPER, "sign")
    sheet.save(id)


def giant(theme):
    """The Comet's glass: name on top, then the meter's band, then the pays."""
    ground, ray, ink, trim, _ = LOOKS["comet"]
    sheet = Sheet(1024, 1024, ground)
    sheet.rays(0, 0, 1024, 420, 230, 230, ground, ray, 40)
    for n, (x, y, r) in enumerate([(60, 60, 14), (420, 50, 20), (700, 40, 12), (960, 80, 22), (900, 200, 12), (520, 130, 10), (40, 330, 16), (980, 340, 14)]):
        Pen(sheet.image, x * FINE, y * FINE, r * FINE).star(0, 0, 1, GOLD, 8, 0.2, None, far=0.5)
    pen = Pen(sheet.image, 230 * FINE, 210 * FINE, 190 * FINE)
    comet(pen)
    pen.oval(-0.43, 0.32, 0.05, 0.08, INK, None); pen.oval(-0.27, 0.32, 0.05, 0.08, INK, None); pen.smile(-0.35, 0.42, 0.12, 0.1)
    sheet.write("The Comet", 690, 160, 210, ink, "script", wide=600, shadow=CORAL)
    sheet.write("STOP THREE COMETS, TAKE THE METER", 690, 290, 36, PAPER, "sign", wide=590)
    sheet.write("Five chips a pull. Every machine in the house feeds the meter.", 690, 346, 26, "#8fe0da", "sign_light", wide=590)
    # The pays, 1024 x 250.
    y = 420
    sheet.box(0, y, 1024, 250, PAPER)
    sheet.box(6, y + 6, 1012, 238, None, 18, trim, 7)
    for n, (s, count, coins) in enumerate(theme["pays"]):
        cx, cy = 28 + n % 4 * 246, y + 28 + n // 4 * 104
        for k in range(count):
            sheet.symbol(theme["symbols"][s], cx + 30 + k * 44, cy + 48, 50)
        sheet.write("METER" if n == 0 else str(coins), cx + 22 + count * 44, cy + 49, 30 if n == 0 else 44, CORAL, "sign", "lm", 66)
    sheet.write("The reel stops where", 890, y + 160, 24, INK, "sign_light"); sheet.write("you stop it.", 890, y + 190, 24, INK, "sign_light")
    # Stop buttons and the band behind the meter, 1024 x 160.
    y = 670
    sheet.box(0, y, 1024, 160, "#7c1e26")
    sheet.box(6, y + 6, 1012, 148, None, 20, GOLD, 7)
    sheet.write("THE METER", 36, y + 80, 58, "#ffd68a", "sign", "lm", 260)
    sheet.write("CHIPS", 988, y + 80, 58, "#ffd68a", "sign", "rm", 200)
    sheet.save("comet")


WHEEL = [("moon", "crescent", 1, 24, "#f0dca8"), ("star", "star8", 2, 15, "#2fa39b"), ("saucer", "saucer", 5, 7, "#dd7a2c"), ("planet", "ringed", 10, 4, "#3f7f3a"),
         ("sun", "sun", 20, 2, "#8a2a6a"), ("comet", "comet", 40, 1, "#c8452f"), ("pete", "pete", 40, 1, "#1c2f6a")]


def around():
    """The order of the 54 stops, each kind spread out as evenly as it goes, from the rarest."""
    stops = [None] * 54
    for start, kind in ((0, 5), (27, 6), (13, 4), (40, 4)):
        stops[start] = kind
    for kind, start in ((3, 6), (2, 3), (1, 1)):
        count = WHEEL[kind][3]
        for i in range(count):
            at = round(start + i * 54 / count) % 54
            stops[next((at + d) % 54 for d in (0, 1, -1, 2, -2, 3, -3, 4, -4, 5) if stops[(at + d) % 54] is None)] = kind
    return [0 if s is None else s for s in stops]


def wheel():
    stops = around()
    assert [stops.count(k) for k in range(7)] == [w[3] for w in WHEEL], stops
    size = 2048
    sheet = Sheet(size, size, "#2a1410")
    c, step = size / 2, math.tau / 54
    for i, kind in enumerate(stops): # Stop 0 is centered at the top, and they run clockwise.
        a, b = -math.pi / 2 + (i - 0.5) * step, -math.pi / 2 + (i + 0.5) * step
        sheet.draw.polygon([(c * FINE, c * FINE)] + [((c + 1010 * math.cos(a + (b - a) * j / 6)) * FINE, (c + 1010 * math.sin(a + (b - a) * j / 6)) * FINE) for j in range(7)], fill=WHEEL[kind][4], outline="#f6e0a0", width=5 * FINE)
        tile = Image.new("RGBA", (300, 480), (0, 0, 0, 0))
        globals()[WHEEL[kind][1]](Pen(tile, 150, 112, 104))
        ImageDraw.Draw(tile).text((150, 290), str(WHEEL[kind][2]), "#1d1420" if kind == 0 else "#fff6dc", font("sign", 170), "mm")
        turned = tile.resize((150, 240), Image.LANCZOS).rotate(-math.degrees(i * step), Image.BICUBIC, expand=True)
        t = -math.pi / 2 + i * step
        x, y = (c + 880 * math.cos(t)) * FINE, (c + 880 * math.sin(t)) * FINE
        sheet.image.paste(turned, (round(x - turned.width / 2), round(y - turned.height / 2)), turned)
    for r, color in ((700, "#d9a441"), (686, "#0f1830")):
        sheet.draw.ellipse([(c - r) * FINE, (c - r) * FINE, (c + r) * FINE, (c + r) * FINE], fill=color)
    for i in range(27): # Stars and long rays on the midnight middle.
        t = math.tau * i / 27
        Pen(sheet.image, (c + 610 * math.cos(t)) * FINE, (c + 610 * math.sin(t)) * FINE, 26 * FINE).star(0, 0, 1, GOLD, 8, 0.2, None, turn=t, far=0.5)
    Pen(sheet.image, c * FINE, c * FINE, 540 * FINE, 0.01).star(0, 0, 1, "#c8452f", 16, 0.42, "#f6e0a0", far=0.7)
    Pen(sheet.image, c * FINE, c * FINE, 330 * FINE, 0.015).star(0, 0, 1, GOLD, 8, 0.4, "#5a2a10", far=0.7)
    sheet.image.resize((1024, 1024), Image.LANCZOS).save(OUT / "wheel.png")
    # The betting cloth: seven spots in a row.
    cloth = Sheet(1792, 384, "#12595c")
    cloth.box(8, 8, 1776, 368, None, 24, "#f0dca8", 6)
    for n, (_, name, pays, count, color) in enumerate(WHEEL):
        x = 16 + n * 252
        cloth.box(x + 6, 24, 236, 336, color, 18, "#f6e0a0", 5)
        cloth.symbol(name, x + 124, 116, 150)
        ink = "#1d1420" if n == 0 else "#fff6dc"
        cloth.write(f"PAYS {pays}", x + 124, 222, 44, ink, "sign", wide=200)
        cloth.write(f"{count} of 54 stops" if count > 1 else "1 stop of 54", x + 124, 262, 23, ink, "sign_light")
        cloth.box(x + 64, 282, 120, 66, None, 33, ink, 3)
    cloth.image.resize((1792, 384), Image.LANCZOS).save(OUT / "wheel_cloth.png")
    return stops


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    path = ROOT / "data/casino_slots.json"
    data = json.loads(path.read_text())
    data.pop("wheel", None)
    symbols(data)
    for id, theme in data.items():
        giant(theme) if id == "comet" else glass(id, theme)
    data["wheel"] = {"spots": [{"name": w[0], "pays": w[2]} for w in WHEEL], "stops": wheel()}
    path.write_text("{\n" + ",\n".join(f' "{id}": {json.dumps(theme)}' for id, theme in data.items()) + "\n}\n")
