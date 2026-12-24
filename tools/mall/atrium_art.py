#!/usr/bin/env python3
"""Draws the framed posters in the mall's halls into art/textures/mall_atrium/. Needs Pillow."""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/mall_atrium"
W, H, S = 512, 768, 2
PLUM, CORAL, CREAM, TEAL, PINK, AMBER, CYAN, DARK = "#4a2246", "#eaa888", "#f4e4cc", "#1f8a86", "#d86c9c", "#f0b040", "#58e0d8", "#1d1f24"


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size * S)


def words(d, text, name, size, y, color, x=W / 2, anchor="mm"):
    d.multiline_text((x * S, y * S), text, font=font(name, size), fill=color, anchor=anchor, align="center", spacing=6 * S)


def dot(d, x, y, r, color, width=0):
    box = [(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S]
    d.ellipse(box, outline=color, width=width * S) if width else d.ellipse(box, fill=color)


def fade(d, top, bottom, y0=0, y1=H):
    a, b = ([int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in (top, bottom))
    for y in range(y0 * S, y1 * S):
        k = (y - y0 * S) / ((y1 - y0) * S)
        d.line([(0, y), (W * S, y)], fill=tuple(round(p + (q - p) * k) for p, q in zip(a, b)))


def bubble(d, x, y, r, color, shine="#ffffff"):
    """A glossy blob, which was on everything."""
    for i in range(12):
        k = i / 12
        a, b = ([int(c[j:j + 2], 16) for j in (1, 3, 5)] for c in (color, shine))
        dot(d, x - r * k * 0.22, y - r * k * 0.28, r * (1 - k * 0.8), "#%02x%02x%02x" % tuple(round(p + (q - p) * k ** 2.4) for p, q in zip(a, b)))


def chrome(d, text, name, size, y, x=W / 2, edge="#12306a"):
    """Letters of polished metal: a sky, a hard horizon and a floor."""
    mask = Image.new("L", (W * S, H * S), 0)
    words(ImageDraw.Draw(mask), text, name, size, y, 255, x)
    box = mask.getbbox()
    metal = Image.new("RGB", (W * S, H * S))
    m = ImageDraw.Draw(metal)
    rows = text.count("\n") + 1
    tall = (box[3] - box[1]) / rows
    for line in range(box[1], box[3]):
        k = ((line - box[1]) % tall) / tall
        m.line([(0, line), (W * S, line)], fill=tuple(round(c) for c in ((90 + 330 * k, 150 + 210 * k, 215 + 80 * k) if k < 0.5 else (70 + 300 * (k - 0.5), 90 + 290 * (k - 0.5), 140 + 230 * (k - 0.5)))))
    for dx, dy in ((-3, 0), (3, 0), (0, -3), (0, 3), (3, 5), (-2, -2), (2, 2)):
        words(d, text, name, size, y + dy, edge, x + dx)
    d._image.paste(metal, (0, 0), mask)


def online(d):
    fade(d, "#0a3c8c", "#38c8e8")
    for r in range(5):
        d.ellipse([(256 - 60 - r * 48) * S, (330 - 200) * S, (256 + 60 + r * 48) * S, (330 + 200) * S], outline="#6ad8f4", width=2 * S)
        d.line([(0, (170 + r * 80) * S), (W * S, (170 + r * 80) * S)], fill="#4ab8e4", width=2 * S)
    bubble(d, 256, 330, 130, "#f08020")
    words(d, "@", "round", 190, 312, "#ffffff")
    chrome(d, "WE'RE ON\nTHE WEB", "round", 66, 92)
    d.rounded_rectangle([34 * S, 540 * S, 478 * S, 596 * S], 12 * S, fill="#ffffff", outline="#0a2c60", width=3 * S)
    words(d, "www.galleria.perpetua", "typed", 24, 568, "#103880")
    words(d, "Visit the mall without visiting.\nYou are visitor 000001.", "sign", 30, 675, "#ffffff")


def ready(d):
    fade(d, "#101430", "#3a2a78")
    for i in range(14):
        for j in range(22):
            words(d, "01"[(i * 5 + j * 3 + i * j) % 2], "terminal", 24, 20 + j * 35, "#28407c", 18 + i * 37)
    bubble(d, 256, 352, 160, "#58b020")
    words(d, "12:00", "terminal", 104, 352, "#0c2c08")
    chrome(d, "READY FOR\n2000", "round", 70, 96)
    words(d, "All clocks have been told.\nMost of them agreed.", "sign", 34, 610, "#ffffff")
    words(d, "The escalators asked to go first.", "sign_light", 24, 712, "#b8d8ff")


def band(d):
    fade(d, "#f060a8", "#f8b030")
    for i in range(24):
        a = math.tau * i / 24
        d.polygon([(256 * S, 390 * S), ((256 + math.cos(a) * 700) * S, (390 + math.sin(a) * 700) * S), ((256 + math.cos(a + 0.13) * 700) * S, (390 + math.sin(a + 0.13) * 700) * S)], fill="#f888b0")
    coats = ["#e8eef4", "#38a8e0", "#20242c", "#f08020", "#88c830"]
    hair = ["#f0d060", "#2a1a14", "#c8d4dc", "#5a3018", "#e85030"]
    for i, x in ((0, 80), (4, 432), (1, 168), (3, 344), (2, 256)):
        y = 330 + abs(x - 256) * 0.18
        d.rounded_rectangle([(x - 62) * S, (y + 58) * S, (x + 62) * S, 600 * S], 36 * S, fill=coats[i], outline="#30183a", width=3 * S)
        d.polygon([((x - 16) * S, (y + 58) * S), ((x + 16) * S, (y + 58) * S), (x * S, (y + 100) * S)], fill="#f0c8a4")
        dot(d, x, y, 44, "#f0c8a4")
        for k in range(7):
            d.polygon([((x - 44 + k * 12.6) * S, (y - 16) * S), ((x - 31 + k * 12.6) * S, (y - 16) * S), ((x - 38 + k * 13) * S, (y - 68) * S)], fill=hair[i])
        d.rounded_rectangle([(x - 34) * S, (y - 10) * S, (x + 34) * S, (y + 8) * S], 9 * S, fill="#30183a")
    d.rectangle([0, 560 * S, W * S, H * S], fill="#30183a")
    chrome(d, "FOOD COURT\nFIVE", "round", 62, 92, edge="#80185c")
    words(d, "SIGNING TODAY\nat Side Three, Level 16", "sign", 40, 625, "#ffffff")
    words(d, "Bring your own pen. Bring them back.", "sign_light", 24, 722, "#ffc0dc")


def disc(d):
    fade(d, "#d8e4ec", "#7898b8")
    for i in range(90):
        a = i * 4
        hue = ["#f080b0", "#f8c050", "#a0e070", "#50d8e0", "#7090f0", "#c080e8"][(i // 5) % 6]
        d.pieslice([76 * S, 180 * S, 436 * S, 540 * S], a, a + 4.5, fill=hue if (i // 15) % 2 else "#e4ecf2")
    dot(d, 256, 360, 180, "#8898a8", 4)
    dot(d, 256, 360, 62, "#d0dce6")
    dot(d, 256, 360, 26, "#7088a0")
    chrome(d, "NOW ON DISC", "round", 62, 100)
    words(d, "KINDLY REWIND, LEVEL 17", "bold", 36, 610, "#12306a")
    words(d, "There is nothing to rewind.\nPlease be kind some other way.", "sign", 28, 680, "#12306a")


def soon(d):
    fade(d, "#181c28", "#30506c")
    for i in range(18):
        for j in range(5):
            lit = (i * 7 + j * 3) % 11 == 0 or i == 0
            d.rounded_rectangle([(150 + j * 44) * S, (210 + i * 26) * S, (180 + j * 44) * S, (226 + i * 26) * S], 5 * S, fill="#60e8ff" if lit else "#24344c")
    chrome(d, "LEVEL 18", "round", 78, 110)
    words(d, "COMING SOON SINCE 1999", "sign", 30, 722, "#d0f0ff")


def stand(d):
    fade(d, "#f88820", "#f8c840")
    for i in range(10):
        x, y = 40 + i * 46, 600 - i * 40
        d.rectangle([x * S, y * S, (x + 46) * S, 660 * S], fill=["#2878b8", "#2068a4"][i % 2])
    for x, y, color in ((180, 370, "#40c8e8"), (320, 278, "#e84890")):
        d.rounded_rectangle([(x - 24) * S, (y + 24) * S, (x + 24) * S, (y + 104) * S], 20 * S, fill=color)
        bubble(d, x, y, 28, color)
    chrome(d, "STAND RIGHT\nWALK LEFT", "round", 60, 108)
    words(d, "Look down only once.", "sign_light", 32, 710, "#12306a")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGB", (W * 6, H))
    for i, (draw, paper) in enumerate([(online, CREAM), (ready, DARK), (band, PINK), (disc, CREAM), (soon, DARK), (stand, CORAL)]):
        page = Image.new("RGB", (W * S, H * S), paper)
        draw(ImageDraw.Draw(page))
        sheet.paste(page.resize((W, H), Image.LANCZOS), (i * W, 0))
    sheet.save(OUT / "posters.webp", quality=88)


if __name__ == "__main__":
    main()
