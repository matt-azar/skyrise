#!/usr/bin/env python3
"""Draws the labels on the bar's bottles, all invented: art/textures/jazz_bar/labels.webp, six across and six down.

  python3 tools/jazz_club/bar_labels.py

Labels count from 0, left to right, as "label" in tools/jazz_club/bar_words.py and STOCK in game/props/jazz_club/bar/stock.gd.
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "textures" / "jazz_bar"
WIDE, TALL = 224, 280
SCALE = 3


def font(name, size):
    return ImageFont.truetype(str(ROOT / "art" / "fonts" / f"{name}.ttf"), int(size))


def fitted(d, words, name, size, wide):
    while size > 8 and d.textlength(words, font=font(name, size)) > wide:
        size -= 2
    return font(name, size)


def emblem(d, kind, x, y, r, ink, paper):
    def dot(cx, cy, s, fill=ink):
        d.ellipse((x + cx * r - s * r, y + cy * r - s * r, x + cx * r + s * r, y + cy * r + s * r), fill=fill)

    def shape(points, fill=ink):
        d.polygon([(x + a * r, y + c * r) for a, c in points], fill=fill)

    def rod(points, thick, fill=ink):
        d.line([(x + a * r, y + c * r) for a, c in points], fill=fill, width=int(thick * r), joint="curve")

    if kind == "fan":
        for i in range(9):
            a = math.pi * i / 8
            rod([(0, .6), (math.cos(a) * 1.1, .6 - math.sin(a) * 1.4)], .07)
        dot(0, .6, .3)
        dot(0, .6, .17, paper)
    elif kind == "vine":
        rod([(math.sin(t / 3) * .45, 1 - t / 8) for t in range(17)], .08)
        for i in range(6):
            side = 1 if i % 2 else -1
            shape([(0, .8 - i * .3), (side * .45, .5 - i * .3), (side * .85, .55 - i * .3), (side * .45, .85 - i * .3)])
    elif kind == "ferry":
        shape([(-1, .2), (1, .2), (.75, .6), (-.75, .6)])
        shape([(-.5, -.1), (.5, -.1), (.5, .15), (-.5, .15)])
        shape([(-.12, -.7), (.12, -.7), (.12, -.12), (-.12, -.12)])
        rod([(-1.1, .8), (-.55, .7), (0, .8), (.55, .7), (1.1, .8)], .08)
    elif kind == "gate":
        shape([(-.9, 1), (-.9, -.2), (-.45, -.8), (0, -1), (.45, -.8), (.9, -.2), (.9, 1)])
        shape([(-.5, 1), (-.5, -.1), (-.25, -.5), (0, -.6), (.25, -.5), (.5, -.1), (.5, 1)], paper)
    elif kind == "sun":
        for i in range(24):
            a = math.pi * i / 12
            rod([(math.cos(a) * .5, math.sin(a) * .5), (math.cos(a) * (1.05 if i % 2 else .8), math.sin(a) * (1.05 if i % 2 else .8))], .07)
        dot(0, 0, .45)
    elif kind == "cherry":
        rod([(-.45, .4), (-.1, -.4), (.2, -.9)], .06)
        rod([(.45, .5), (.3, -.3), (.2, -.9)], .06)
        dot(-.45, .5, .36)
        dot(.45, .6, .36)
        shape([(.2, -.9), (.9, -.95), (1, -.6), (.5, -.6)])
    elif kind == "abbey":
        shape([(-.35, 1), (-.35, -.3), (0, -1), (.35, -.3), (.35, 1)])
        shape([(-1, 1), (-1, .3), (-.7, 0), (-.4, .3), (-.4, 1)])
        shape([(1, 1), (1, .3), (.7, 0), (.4, .3), (.4, 1)])
        shape([(-.1, 1), (-.1, .6), (0, .45), (.1, .6), (.1, 1)], paper)
    elif kind == "moon":
        dot(0, 0, .95)
        dot(.38, -.15, .8, paper)
        for a, c in ((.35, -.4), (.65, .1), (.25, .25)):
            dot(a, c, .08)
    elif kind == "crown":
        shape([(-1, .6), (-1, -.5), (-.5, .05), (0, -.8), (.5, .05), (1, -.5), (1, .6)])
        for a, c in ((-1, -.6), (0, -.92), (1, -.6)):
            dot(a, c, .12)
    elif kind == "anchor":
        rod([(0, -.7), (0, .8)], .16)
        rod([(-.4, -.35), (.4, -.35)], .14)
        d.arc((x - .8 * r, y - .7 * r, x + .8 * r, y + .85 * r), 15, 165, fill=ink, width=int(.16 * r))
    elif kind == "stag":
        shape([(-.25, -.1), (.25, -.1), (.12, .8), (-.12, .8)])
        for side in (-1, 1):
            rod([(side * .15, -.1), (side * .5, -.5), (side * .55, -1)], .1)
            rod([(side * .4, -.4), (side * .85, -.6)], .09)
    elif kind == "kettle":
        dot(0, .25, .6)
        rod([(.4, .2), (.95, -.3)], .16)
        d.arc((x - .5 * r, y - .9 * r, x + .5 * r, y + .3 * r), 180, 360, fill=ink, width=int(.1 * r))
    elif kind == "cat":
        dot(0, .3, .6)
        dot(0, -.4, .4)
        shape([(-.38, -.5), (-.3, -1), (-.05, -.72)])
        shape([(.38, -.5), (.3, -1), (.05, -.72)])
    elif kind == "bridge":
        d.pieslice((x - r, y - .5 * r, x + r, y + 1.5 * r), 180, 360, fill=ink)
        d.pieslice((x - .65 * r, y - .1 * r, x + .65 * r, y + 1.2 * r), 180, 360, fill=paper)
    elif kind == "apple":
        dot(-.25, .15, .55)
        dot(.25, .15, .55)
        rod([(0, -.3), (.15, -.85)], .09)
        shape([(.1, -.6), (.6, -.95), (.7, -.55), (.3, -.45)])
    elif kind == "clock":
        dot(0, 0, 1)
        dot(0, 0, .86, paper)
        rod([(0, 0), (.4, -.3)], .1)
        rod([(0, 0), (-.68, -.14)], .07)


# Name, its font, what it is, small print, emblem, paper, ink, accent. An empty emblem is tape with handwriting.
LABELS = [
    ("Harrow & Vine", "serif_bold", "LONDON DRY GIN", "Dry as a sermon", "vine", "#e9e6d6", "#1d4438", "#8a2f26"),
    ("Old Ferry", "masthead", "STRAIGHT RYE", "It gets you across", "ferry", "#dcbf90", "#2b1a10", "#8a3018"),
    ("Vauclair", "script", "FINE COGNAC", "Laid down and left alone", "crown", "#f1e6c8", "#4a2210", "#a8742c"),
    ("Porta Rossa", "deco", "SWEET VERMOUTH", "Torino", "gate", "#7a1a18", "#f0dcb0", "#d8a24a"),
    ("Mandarette", "round", "TRIPLE ORANGE", "The peel of forty", "sun", "#f4e7c4", "#c4561a", "#2c2a40"),
    ("Lustra", "script", "MARASCHINO", "Stones and all", "cherry", "#f0ead8", "#7a1424", "#3a5a3c"),
    ("Saint-Orme", "serif_bold", "GREEN CORDIAL", "Sixty herbs. One monk.", "abbey", "#dfe6c0", "#2c4a1c", "#8a7a2c"),
    ("Petite Nuit", "deco", "CREME DE VIOLETTE", "For after dark", "moon", "#e6def0", "#4a2c74", "#8f6ab0"),
    ("Duval-Morin", "serif_bold", "CHAMPAGNE", "Brut", "crown", "#1c1a1c", "#ead9a4", "#c79a48"),
    ("LEMON", "hand", "tonight's", "", "", "#efe8cc", "#26304a", "#26304a"),
    ("LIME", "hand", "tonight's", "", "", "#efe8cc", "#26304a", "#26304a"),
    ("Old Fathom", "masthead", "LIME CORDIAL", "Carried by sensible ships", "anchor", "#e2eac2", "#1d3a34", "#4f7a3a"),
    ("HONEY", "hand", "warm it", "", "", "#efe8cc", "#6a3a14", "#6a3a14"),
    ("SUGAR", "hand", "1 to 1", "", "", "#efe8cc", "#26304a", "#26304a"),
    ("Dr. Wexcombe", "serif_bold", "AROMATIC BITTERS", "By the dash", "", "#f2ead0", "#2a1a14", "#a02a1c"),
    ("", "hand", "", "", "", "#ece2c6", "#26304a", "#26304a"),
    ("Cherry", "script", "FOUNTAIN SYRUP", "Pure fruit", "cherry", "#f6e6dc", "#a01830", "#a01830"),
    ("Chocolate", "script", "FOUNTAIN SYRUP", "Dutch process", "fan", "#ecd9bc", "#4a2614", "#4a2614"),
    ("Vanilla", "script", "FOUNTAIN SYRUP", "From the bean", "sun", "#f6efd6", "#8a6424", "#8a6424"),
    ("Sarsaparilla", "script", "FOUNTAIN SYRUP", "Good for the blood", "vine", "#e6d2b0", "#5a2a14", "#5a2a14"),
    ("Acid Phosphate", "serif_bold", "FOR FOUNTAIN USE", "A dash. Not two.", "", "#eef0ea", "#1d3a5a", "#1d3a5a"),
    ("Fresh Milk", "round", "GRADE A", "Return the bottle", "", "#f4f4ee", "#1f4a8a", "#1f4a8a"),
    ("Lemon", "script", "FOUNTAIN SYRUP", "Sour enough", "sun", "#f6f0c8", "#8a7a14", "#8a7a14"),
    ("Glen Dunnet", "serif_bold", "SCOTCH WHISKY", "It rained the whole time", "stag", "#cfcaba", "#23303a", "#7a5a2a"),
    ("Black Kettle", "masthead", "BOURBON", "Off the boil", "kettle", "#1b191a", "#e4cfa0", "#b06a34"),
    ("Isla Perdida", "round", "GOLD RUM", "Still looking for it", "anchor", "#f0dca8", "#6a2c12", "#c47a2a"),
    ("Belcour", "deco", "DRY VERMOUTH", "Show it to the gin", "fan", "#eef0e2", "#2c4a3a", "#8a9a6a"),
    ("Kirschberg", "serif_bold", "CHERRY BRANDY", "No sweetness intended", "cherry", "#f0ead6", "#23201e", "#8a1c2c"),
    ("Colomba", "script", "ANISETTE", "Three beans, for luck", "sun", "#e4ecf0", "#1f3a5a", "#5a7a94"),
    ("Hedge End", "round", "SLOE GIN", "Picked after the frost", "vine", "#e8d6dc", "#5a1430", "#8a3a54"),
    ("Orchard Hill", "masthead", "APPLE BRANDY", "Windfalls", "apple", "#e6ecc4", "#3a4a18", "#a03a24"),
    ("Mokari", "deco", "CREME DE CACAO", "Shake the bottle", "fan", "#3a2016", "#ecd0a0", "#b8783c"),
    ("Tabby", "script", "OLD TOM GIN", "Sweeter than it looks", "cat", "#f2e2b8", "#2a2a2c", "#c4702a"),
    ("Carrick Bridge", "serif_bold", "IRISH WHISKEY", "Mind the third step", "bridge", "#dfe8d2", "#1c4028", "#a88434"),
    ("Nevoa", "deco", "RUBY PORT", "Pass it left", "gate", "#2a0f16", "#ecc8a0", "#a83a44"),
    ("A. Lull", "script", "PRIVATE STOCK", "Counted nightly", "clock", "#14203f", "#e8c48a", "#c77a55"),
]


def main():
    sheet = Image.new("RGB", (WIDE * 6, TALL * 6))
    for i, (name, face, kind, small, mark, paper, ink, accent) in enumerate(LABELS):
        w, h = WIDE * SCALE, TALL * SCALE
        one = Image.new("RGB", (w, h), paper)
        d = ImageDraw.Draw(one)
        if name and small == "":
            d.text((w / 2, h * .44), name, font=fitted(d, name, face, 230, w - 80), fill=ink, anchor="mm")
            d.text((w / 2, h * .68), kind, font=font(face, 100), fill=ink, anchor="mm")
        elif name:
            d.rectangle((16, 16, w - 17, h - 17), outline=accent, width=9)
            d.rectangle((32, 32, w - 33, h - 33), outline=ink, width=3)
            for x, y in ((46, 46), (w - 47, 46), (46, h - 47), (w - 47, h - 47)): # Stepped corners.
                d.rectangle((x - 16, y - 16, x + 16, y + 16), outline=ink, width=3)
            top = .545
            if mark:
                emblem(d, mark, w / 2, h * .255, 92, accent, paper)
            else:
                top = .4
                d.line((90, h * .22, w - 90, h * .22), fill=accent, width=8)
            d.text((w / 2, h * top), name, font=fitted(d, name, face, 165, w - 96), fill=ink, anchor="mm")
            d.rectangle((34, h * .68, w - 35, h * .79), fill=accent)
            d.text((w / 2, h * .735), kind, font=fitted(d, kind, "sign", 60, w - 110), fill=paper, anchor="mm")
            d.text((w / 2, h * .875), small, font=fitted(d, small, "serif_italic", 44, w - 130), fill=ink, anchor="mm")
        sheet.paste(one.resize((WIDE, TALL), Image.LANCZOS), (i % 6 * WIDE, i // 6 * TALL))
    OUT.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT / "labels.webp", quality=90)


main()
