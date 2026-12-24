#!/usr/bin/env python3
"""Draws the gatehouse's cutaway of the panopticon and the back of its key
rack: gate_cutaway.webp and gate_keys.webp in art/textures/security.

  tools/security/gate_art.py

Needs Pillow. The diagram's lamps are made by game/props/security/gate/diagram.gd,
which knows the same places: FLOORS, TIER_TALL, TOWER and CELLS below.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
S = 2
W, H = 1200, 960
PAPER, INK, GREEN, DEEP, AMBER, RED = "#e9e1c8", "#1d2b28", "#6f9a86", "#2c5a4b", "#d99a3a", "#a5402c"
TIER_TALL = 150
FLOORS = [790, 640, 490, 340] # Where each tier stands, the lowest first.
TOWER = (520, 680)
CELLS = [102 + i * 58 for i in range(6)] + [754 + i * 58 for i in range(6)]


def font(name, points):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), points * S)


def main():
    image = Image.new("RGB", (W * S, H * S), PAPER)
    d = ImageDraw.Draw(image)
    box = lambda x, y, w, h, fill=None, line=None, wide=2: d.rectangle([x * S, y * S, (x + w) * S, (y + h) * S], fill=fill, outline=line, width=wide * S)
    line = lambda pts, color=INK, wide=2: d.line([(x * S, y * S) for x, y in pts], fill=color, width=wide * S, joint="curve")
    text = lambda x, y, words, name, points, color=INK, anchor="mm": d.text((x * S, y * S), words, color, font(name, points), anchor=anchor)
    box(16, 16, W - 32, H - 32, None, DEEP, 4); box(26, 26, W - 52, H - 52, None, DEEP, 1)
    text(W / 2, 72, "THE PANOPTICON", "deco", 56, DEEP)
    text(W / 2, 122, "88 cells on four tiers, and one place to sit", "serif", 24)
    # Roof and walls, cut through
    d.polygon([(x * S, y * S) for x, y in [(70, 190), (1130, 190), (1130, 176), (640, 148), (560, 148), (70, 176)]], fill=DEEP)
    box(70, 190, 26, 616, GREEN, INK); box(1104, 190, 26, 616, GREEN, INK); box(70, 790, 1060, 26, DEEP)
    for t, y in enumerate(FLOORS):
        for side in (0, 1):
            x0 = 96 if side == 0 else 746
            box(x0, y - TIER_TALL, 358, TIER_TALL, "#dfe6d4", None)
            if t: box(x0, y, 358, 10, DEEP)
        for x in CELLS:
            box(x, y - 104, 50, 104, "#c9d6c6", INK, 1)
            for k in range(6): box(x + 5 + (k % 3) * 14, y - 82 + (k // 3) * 14, 11, 10, "#26312e")
            for k in list(range(0, 5)): line([(x + 3 + k * 4, y - 100), (x + 3 + k * 4, y)], "#5f7a6c", 1)
            line([(x + 34, y - 18), (x + 48, y - 18)], INK, 3); line([(x + 41, y - 18), (x + 41, y)], INK, 2)
        if t:
            for a, c in ((454, 458), (742, 746)): line([(a, y - 34), (c, y - 34)], INK, 2); line([((a + c) / 2, y - 34), ((a + c) / 2, y)], INK, 2)
            line([(680, y + 4), (746, y + 4)], INK, 5); line([(680, y - 26), (746, y - 26)], INK, 1) # the bridge
    # The tower, and the elevator in it
    a, c = TOWER
    box(a, FLOORS[3], c - a, 450, GREEN, INK, 3)
    for t, y in enumerate(FLOORS[:3]):
        line([(a, y), (c, y)], INK, 3)
        if t == 0: box(a + 12, y - 92, 26, 14, "#fff2c8", INK, 1); box(c - 40, y - 92, 26, 14, "#fff2c8", INK, 1); box(a - 3, y - 84, 8, 84, PAPER, INK, 1)
        else: box(a + 8, y - 112, 38, 74 if t == 2 else 50, "#fff2c8", INK, 2); box(c - 46, y - 112, 38, 74 if t == 2 else 50, "#fff2c8", INK, 2)
    box(570, 200, 60, 590, "#b9c9b4", INK, 2); line([(600, 200), (600, 560)], INK, 1); box(580, 560, 40, 62, AMBER, INK, 2)
    d.polygon([(x * S, y * S) for x, y in [(648, 268), (690, 250), (690, 296), (648, 284)]], fill=INK) # the lamp
    d.polygon([(x * S, y * S) for x, y in [(690, 252), (900, 236), (900, 330), (690, 294)]], fill="#f4e4ae")
    line([(660, 284), (660, 340)], INK, 3); box(c - 6, 306, 8, 34, None, INK, 1); box(a - 2, 306, 8, 34, None, INK, 1)
    for words, x, y, to in (("Lamp deck", 830, 212, (690, 262)), ("The Eye", 412, 416, (524, 420)), ("Gatehouse", 412, 706, (524, 730)), ("Elevator", 790, 600, (620, 590))):
        box(x - 62, y - 18, 124, 34, PAPER, INK, 1); text(x, y - 1, words, "serif", 22); line([(x + (62 if to[0] > x else -62), y), to], RED, 2)
    for t, y in enumerate(FLOORS): text(48, y - 60, "I II III IV".split()[t], "serif_bold", 28, DEEP); 
    text(W / 2, 862, "SOMEBODY IS LOOKING AFTER YOU.", "sign", 32, DEEP)
    text(W / 2, 904, "Section through the gate, looking north.  Not to scale.  Nothing is hidden.", "serif", 20)
    image.resize((W, H), Image.LANCZOS).save(ROOT / "art/textures/security/gate_cutaway.webp", quality=88)


def keys():
    """The key rack's board: 22 hooks to a tier, the top tier above."""
    w, h = 1056, 480 # 0.08 m is 44 pixels.
    image = Image.new("RGB", (w * S, h * S), "#24483c")
    d = ImageDraw.Draw(image)
    d.rectangle([8 * S, 8 * S, (w - 8) * S, (h - 8) * S], outline="#c9a45a", width=2 * S)
    for row in range(4):
        y = 44 + row * 108
        d.rectangle([22 * S, (y - 14) * S, (w - 22) * S, (y + 14) * S], fill="#e9e1c8")
        for column in range(22):
            d.text(((66 + column * 44) * S, y * S), str((3 - row) * 22 + column + 1), INK, font("sign", 20), anchor="mm")
    image.resize((w, h), Image.LANCZOS).save(ROOT / "art/textures/security/gate_keys.webp", quality=90)


if __name__ == "__main__":
    main(); keys()
