#!/usr/bin/env python3
"""Draws the songbook of 89, two pages of vellum, into art/pictures/finale/d89_page.webp.

The left page has the first lines that Dante quotes of his own song, as canto 8 gives them. The right page
has empty staves, on which game/props/finale/paradiso/d89_songbook.gd writes what the player plays."""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
W, H, S = 2048, 1502, 2
own = np.random.default_rng(89)
RED, BLUE, GOLD, INK, ROSE = (150, 30, 36), (30, 58, 140), (224, 164, 52), (52, 34, 30), (206, 92, 92)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size * S)


def vellum():
    small = np.zeros((H, W))
    for n, much in ((6, 0.5), (24, 0.3), (120, 0.2)):
        layer = Image.fromarray((own.random((n, n)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)
        small += np.asarray(layer) / 255 * much
    y, x = np.mgrid[0:H, 0:W]
    edge = np.minimum(np.minimum(x % (W // 2), W // 2 - x % (W // 2)) / 200, np.minimum(y, H - y) / 200).clip(0, 1)
    tone = 0.86 + 0.10 * small + 0.05 * edge
    return Image.fromarray((np.array([246, 226, 190]) * tone[..., None]).clip(0, 255).astype(np.uint8)).resize((W * S, H * S), Image.BICUBIC)


page = vellum()
d = ImageDraw.Draw(page)


def line(points, color, wide):
    d.line([(x * S, y * S) for x, y in points], fill=color, width=round(wide * S), joint="curve")


def dot(x, y, r, color, edge=None):
    d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=color, outline=edge, width=S if edge else 0)


def vine(x0, y0, x1, y1, turns, wide=26, seed=0):
    """A border: a waving stem with leaves, small roses and gold dots."""
    t = np.linspace(0, 1, 60 * turns)
    way = np.array([x1 - x0, y1 - y0], float)
    long = np.hypot(*way)
    way /= long
    side = np.array([-way[1], way[0]])
    a = t * turns * np.pi
    p = np.array([x0, y0]) + way * (t * long)[:, None] + side * (np.sin(a) * wide)[:, None]
    line(p, BLUE, 5)
    line(p, (120, 150, 210), 1.4)
    for i in range(turns):
        k = int((i + 0.5) * 60)
        c, s = p[k], np.sign(np.sin(a[k]))
        q = c - side * s * wide * 1.15
        spiral = np.linspace(0, 1.6 * np.pi, 30)
        r = wide * 0.85 * (1 - spiral / 9)
        line(np.column_stack([q[0] + np.cos(spiral + i) * r, q[1] + np.sin(spiral + i) * r]), BLUE, 3)
        if i % 2 == 0:
            for b in np.arange(5) * 2 * np.pi / 5:
                dot(q[0] + np.cos(b) * 9, q[1] + np.sin(b) * 9, 8, ROSE, RED)
            dot(*q, 5, GOLD)
        else:
            dot(*q, 11, GOLD, INK)
        for u in (0.2, 0.8):
            m = p[int((i + u) * 60)]
            for w in (-1, 1):
                e = m + side * w * 20 + way * 14
                f = (m + e) / 2 + way * 7
                d.polygon([(v[0] * S, v[1] * S) for v in (m, f + side * w * 5, e, f - way * 13)], fill=(58, 120, 78))


def staff(x0, x1, y, step=21):
    for i in range(4):
        line([(x0, y + i * step), (x1, y + i * step)], RED, 2.6)
    d.text(((x0 - 2) * S, (y - 12) * S), "C", font=font("cathedral_school_black", 44), fill=INK)


for x in (54, W - 54):
    vine(x, 70, x, H - 70, 15)
for x0, x1 in ((110, 940), (1108, W - 110)):
    vine(x0, 56, x1, 56, 9, 17)
    vine(x0, H - 56, x1, H - 56, 9, 17)

poem = json.loads((ROOT / "data/finale/poem.json").read_text())["paradiso"]
canto = poem[7] if isinstance(poem, list) else poem["8"]
# The left page: an initial of gold with the star in it, a staff with old notes, and words under it.
d.rectangle([132 * S, 122 * S, 392 * S, 392 * S], fill=BLUE, outline=GOLD, width=8 * S)
for i in range(60):
    x, y = own.uniform(146, 378), own.uniform(136, 378)
    dot(x, y, own.uniform(1, 3), (250, 220, 150))
for b in range(16):
    a, r = b * np.pi / 8, 118 if b % 2 == 0 else 74
    d.polygon([((262 + np.cos(c) * q) * S, (257 + np.sin(c) * q) * S) for c, q in ((a - 0.13, 30), (a, r), (a + 0.13, 30))], fill=GOLD)
dot(262, 257, 62, ROSE, GOLD)
d.text((262 * S, 252 * S), "Y", font=font("cathedral_school_black", 128), fill=(255, 240, 210), anchor="mm")
words = [canto[36].strip("‘’;“”")[2:].strip(" ,"), canto[37].rstrip(","), canto[38].strip("”")]
text = font("garamond", 47)
for row, said in enumerate(words):
    y = (150 if row == 0 else 480 + (row - 1) * 330)
    x0 = 430 if row == 0 else 140
    staff(x0, 930, y)
    level = 1.5
    for x in np.arange(x0 + 70, 915, 46):
        level = np.clip(level + own.integers(-1, 2) * 0.5, 0, 3)
        c = y + level * 21
        d.polygon([(v[0] * S, v[1] * S) for v in ((x - 10, c), (x, c - 11), (x + 10, c), (x, c + 11))], fill=INK)
        if own.random() < 0.3:
            line([(x + 9, c), (x + 9, c + 36)], INK, 2.4)
    said = said[0].upper() + said[1:] if row else said
    lines, now = [], ""
    for word in said.split():
        if d.textlength(now + word, font=text) > (930 - x0) * S:
            lines.append(now)
            now = ""
        now += word + " "
    for i, part in enumerate(lines + [now]):
        d.text((x0 * S, (y + 84 + i * 56) * S), part, font=text, fill=INK)
for x in range(150, 930, 34): # A row of roses closes the page.
    dot(x, 1130, 9, ROSE if (x // 34) % 2 else GOLD, RED)
for i, n in enumerate((5, 5)):
    pass
star = (535, 1270)
for r, color in ((112, GOLD), (100, BLUE), (70, GOLD), (64, (246, 226, 190))):
    dot(*star, r, color)
for b in range(5):
    a = b * 2 * np.pi / 5 - np.pi / 2
    dot(star[0] + np.cos(a) * 30, star[1] + np.sin(a) * 30, 27, ROSE, RED)
dot(*star, 14, GOLD, RED)

# The right page: two staves for the player's notes. The script knows these places.
half = W / 2
at = lambda x: half + x / 0.6 * W
down = lambda z: H / 2 + z / 0.44 * H
for z in (0.0, 0.103):
    middle = down(z)
    span = 0.056 / 0.44 * H
    for i in range(7):
        y = middle - span / 2 + span * i / 6
        line([(at(0.03), y), (at(0.262), y)], RED if i % 2 == 0 else (206, 140, 120), 2.6)
    line([(at(0.03), middle - span / 2), (at(0.03), middle + span / 2)], RED, 4)
    line([(at(0.262), middle - span / 2), (at(0.262), middle + span / 2)], RED, 4)
top = (int(at(0.146)), int(down(-0.115)))
for r, color in ((150, GOLD), (142, BLUE), (104, GOLD), (99, BLUE), (58, GOLD), (54, BLUE)): # The third heaven, in circles.
    dot(*top, r, color)
for b in range(12):
    a = b * np.pi / 6
    dot(top[0] + np.cos(a) * 122, top[1] + np.sin(a) * 122, 8, GOLD)
    dot(top[0] + np.cos(a + 0.26) * 80, top[1] + np.sin(a + 0.26) * 80, 5, (250, 226, 170))
for b in range(16):
    a, r = b * np.pi / 8, 48 if b % 2 == 0 else 30
    d.polygon([((top[0] + np.cos(c) * q) * S, (top[1] + np.sin(c) * q) * S) for c, q in ((a - 0.2, 12), (a, r), (a + 0.2, 12))], fill=(255, 224, 150))
dot(*top, 16, (255, 240, 205))

page = page.resize((W, H), Image.LANCZOS)
out = ROOT / "art/pictures/finale/d89_page.webp"
out.parent.mkdir(parents=True, exist_ok=True)
page.save(out, quality=88)
page.resize((1024, 751)).save("/tmp/d89_page.png")
print(out, out.stat().st_size // 1024, "KB")
