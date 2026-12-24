#!/usr/bin/env python3
"""Paints art/textures/bowling_mural/color.jpg, the mural across the six lanes' panels."""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
W, H, S = 4200, 632, 3 # 400 pixels a meter, painted three times as large.
PANEL = W / 6
INK = {"night": "#123f46", "sky": "#1a5a60", "dusk": "#24716f", "far": "#174b50", "near": "#0d2c32", "cream": "#f0e2c2",
       "mustard": "#dca233", "tangerine": "#d8602a", "red": "#9c2f22", "pale": "#8fb8a8"}
luck = random.Random(62)

image = Image.new("RGB", (W * S, H * S), INK["night"])
draw = ImageDraw.Draw(image)


def poly(points, ink):
    draw.polygon([(x * S, y * S) for x, y in points], fill=INK.get(ink, ink))


def rect(x, y, w, h, ink):
    draw.rectangle([x * S, y * S, (x + w) * S, (y + h) * S], fill=INK.get(ink, ink))


def disc(x, y, r, ink):
    draw.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=INK.get(ink, ink))


def line(points, wide, ink):
    draw.line([(x * S, y * S) for x, y in points], fill=INK.get(ink, ink), width=int(wide * S), joint="curve")


def smooth(points, steps=10):
    """A closed curve through points."""
    out, n = [], len(points)
    for i in range(n):
        p = [points[(i + k - 1) % n] for k in range(4)]
        for j in range(steps):
            t = j / steps
            out.append(tuple(0.5 * (2 * p[1][a] + (p[2][a] - p[0][a]) * t + (2 * p[0][a] - 5 * p[1][a] + 4 * p[2][a] - p[3][a]) * t * t
                             + (3 * p[1][a] - p[0][a] - 3 * p[2][a] + p[3][a]) * t ** 3) for a in (0, 1)))
    return out


def boomerang(x, y, size, turn, ink):
    shape = [(-1, -.55), (-.72, -.62), (0, .02), (.72, -.62), (1, -.55), (.95, -.3), (.2, .5), (0, .58), (-.2, .5), (-.95, -.3)]
    c, s = math.cos(turn), math.sin(turn)
    poly(smooth([(x + size * (a * c - b * s), y + size * (a * s + b * c)) for a, b in shape]), ink)


def starburst(x, y, r, rays, ink, tips=None):
    for i in range(rays):
        a = math.tau * i / rays + 0.2
        long = r * (1.0 if i % 2 == 0 else 0.62)
        side = a + math.pi / 2
        w = r * 0.035
        poly([(x + w * math.cos(side), y + w * math.sin(side)), (x + long * math.cos(a), y + long * math.sin(a)),
              (x - w * math.cos(side), y - w * math.sin(side))], ink)
        if tips and i % 2 == 0:
            disc(x + long * math.cos(a), y + long * math.sin(a), r * 0.055, tips)
    disc(x, y, r * 0.09, ink)


def pin(x, y, tall, turn, ink="cream", band="red"):
    outline = [(0, 1.0), (.75, 1.4), (2.25, 1.95), (4.5, 2.38), (5.9, 2.28), (7.25, 1.85), (8.6, 1.24), (10, .9), (11, .95), (12.6, 1.2), (13.5, 1.27), (14.4, .95), (15, 0)]
    k = tall / 15
    c, s = math.cos(turn), math.sin(turn)

    def at(a, b):
        b -= 5.75
        return x + k * (a * c + b * s), y + k * (a * s - b * c)
    poly([at(w, h) for h, w in outline] + [at(-w, h) for h, w in reversed(outline)], ink)
    for low in (9.4, 10.5):
        poly([at(-1.02, low), at(1.02, low), at(1.0, low + .55), at(-1.0, low + .55)], band)


def tower(x, w, top, ink, windows=None, spire=0, steps=()):
    rect(x, top, w, H - top, ink)
    for inset, rise in steps:
        rect(x + inset, top - rise, w - 2 * inset, rise + 1, ink)
    if spire:
        high = top - (steps[-1][1] if steps else 0)
        poly([(x + w / 2 - 3, high), (x + w / 2 + 3, high), (x + w / 2, high - spire)], ink)
    if windows:
        lit, dx, dy = windows
        for i in range(int((w - 8) / dx)):
            for j in range(int((H - top) / dy)):
                if luck.random() < lit:
                    rect(x + 6 + i * dx, top + 9 + j * dy, dx * .45, dy * .42, luck.choice(["mustard", "mustard", "cream", "pale"]))


# Sky in broad flat bands, with searchlights crossing them.
for y0, ink in ((0, "night"), (150, "#164a50"), (285, "sky"), (400, "#1f666a"), (490, "dusk")):
    poly([(0, y0)] + [(x, y0 + 16 * math.sin(x / 390 + y0)) for x in range(0, W + 40, 40)] + [(W, H), (0, H)], ink)
for x, lean, ink in ((560, 420, "#22696b"), (1500, -360, "#22696b"), (2790, 380, "#22696b"), (3680, -430, "#22696b")):
    poly([(x - 6, H), (x + 6, H), (x + lean + 75, 0), (x + lean - 75, 0)], ink)

# A cream moon behind the towers, with a ring like a planet's.
disc(1050, 235, 128, "mustard")
disc(1050, 235, 112, "cream")

x = -20
while x < W:
    w = luck.randint(50, 120)
    tower(x, w, luck.randint(300, 420), "far", (0.10, 11, 15))
    x += w + luck.randint(-4, 26)
x = -10
while x < W:
    w = luck.randint(60, 130)
    if abs(x + w / 2 - 2100) > 130:
        top = luck.randint(365, 480)
        kind = luck.random()
        tower(x, w, top, "near", (0.16, 12, 16), spire=60 if kind > .7 else 0, steps=((w * .16, 26), (w * .3, 48)) if kind > .45 else ())
    x += w + luck.randint(4, 40)

# The one tall building, which goes on past the top. Somebody is up on eleven.
rect(2035, 0, 130, H, "near")
rect(2025, 330, 150, H, "near")
rect(2010, 470, 180, H, "near")
for i in range(8):
    line([(2043 + i * 16.3, 0), (2043 + i * 16.3, H)], 1.6, "#1b5257")
rect(2095, 128, 9, 13, "tangerine")

# Balls crossing the sky like comets, and pins that have taken off.
for x, y, r, lean, inks in ((430, 190, 44, -.32, ("tangerine", "red")), (3190, 150, 50, .3, ("tangerine", "red")), (2480, 300, 30, -.4, ("mustard", "tangerine"))):
    for i, (off, wide) in enumerate(((-.62, 5), (-.2, 9), (.25, 7), (.66, 4))):
        long = (330, 420, 380, 260)[i] * r / 46
        way = -1 if lean < 0 else 1
        sx, sy = x + way * 4, y + off * r
        line([(sx, sy), (sx + way * long * math.cos(lean), sy - long * abs(math.sin(lean)) )], wide, inks[i % 2] if i != 1 else "mustard")
    disc(x, y, r, inks[0])
    disc(x - r * .3, y - r * .34, r * .3, "#e98a52" if inks[0] == "tangerine" else "#edc365")
    for a, b in ((.18, -.3), (.42, -.18), (.2, .02)):
        disc(x + r * a, y + r * b, r * .095, "near")
for x, y, tall, turn in ((235, 330, 150, -.5), (330, 96, 105, .9), (3395, 300, 150, .55), (3300, 335, 120, -.25), (3480, 120, 110, -1.1), (2610, 190, 105, .5), (1420, 180, 130, -.35)):
    pin(x, y, tall, turn)

for x, y, size, turn, ink in ((690, 95, 62, .3, "mustard"), (1700, 120, 78, -.35, "tangerine"), (1330, 330, 44, 2.7, "pale"), (2330, 92, 60, .5, "pale"),
                              (2900, 80, 58, -.5, "mustard"), (3800, 215, 80, .25, "tangerine"), (60, 90, 52, -.2, "pale"), (4060, 90, 50, 2.9, "mustard")):
    boomerang(x, y, size, turn, ink)
for x, y, r, rays, ink, tips in ((145, 235, 74, 16, "mustard", "cream"), (840, 300, 58, 14, "cream", "tangerine"), (1560, 300, 82, 18, "mustard", "cream"), (1880, 90, 66, 16, "cream", "mustard"),
                                 (2330, 270, 52, 14, "mustard", "cream"), (2740, 330, 66, 16, "cream", "tangerine"), (3040, 300, 46, 12, "mustard", None), (3610, 330, 62, 16, "mustard", "cream"), (4020, 310, 84, 18, "cream", "mustard"),
                                 (1220, 70, 40, 12, "mustard", None), (3650, 70, 44, 12, "cream", None)):
    starburst(x, y, r, rays, ink, tips)
for _ in range(120):
    x, y = luck.uniform(0, W), luck.uniform(0, 280)
    if not 2030 < x < 2170 and math.hypot(x - 1050, y - 235) > 135:
        disc(x, y, luck.choice([1.6, 2.2, 3]), luck.choice(["cream", "pale", "mustard"]))

# Lane numbers on cream lozenges.
face = ImageFont.truetype(str(ROOT / "art/fonts/bold.ttf"), 118 * S)
for i in range(6):
    x, y = PANEL * (i + .5), 535
    for grow, ink in ((14, "near"), (7, "mustard" if i % 2 else "tangerine"), (0, "cream")):
        poly(smooth([(x - 118 - grow, y), (x - 62, y - 66 - grow), (x + 62, y - 66 - grow), (x + 118 + grow, y), (x + 62, y + 66 + grow), (x - 62, y + 66 + grow)]), ink)
    draw.text((x * S, (y - 2) * S), str(i + 1), font=face, fill=INK["near"], anchor="mm")

out = ROOT / "art/textures/bowling_mural/color.jpg"
out.parent.mkdir(parents=True, exist_ok=True)
image.resize((W, H), Image.LANCZOS).resize((4096, 616), Image.LANCZOS).save(out, quality=88)
print(out)
