#!/usr/bin/env python3
"""Pictures for the hospital's old operating theater: tools/hospital/theater_art.py [NAME...]

`laylight` paints the glass in the ceiling, `plates` fetches the lantern slides from
Wellcome Collection (public domain) and the Met (CC0), and `portrait` fetches Mrs. Hale,
who is really an unknown sitter by Fantin-Latour. All go in art/textures/hospital_theater/
and are listed in docs/assets.csv. Needs numpy and Pillow.
"""
import csv
import io
import math
import random
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "art/textures/hospital_theater"
WELLCOME = "https://iiif.wellcomecollection.org/image/{}/full/1600,/0/default.jpg"
MET = "https://images.metmuseum.org/CRDImages/{}"

# Name: where from, the part of it to show (left, top, right, bottom as shares), what it is.
PLATES = {
    "eye": ("V0047681", (0.02, 0.05, 0.98, 0.97), "The human eye, a cross-section; coloured engraving by G. Kirtland, 1803"),
    "poppy": ("V0044112ER", (0.02, 0.05, 0.98, 0.72), "Red poppy; coloured etching by C. Pierre, c. 1865"),
    "hedgehog": ("V0048105ER", (0.02, 0.10, 0.98, 0.90), "A hedgehog, twice; coloured etching by J. Pass, 1803"),
    "owls": ("V0020466", (0.03, 0.03, 0.97, 0.93), "A nocturnal scene with three owls; coloured lithograph"),
    "moths": ("V0020758", (0.03, 0.04, 0.97, 0.92), "Underwing moths and a caterpillar; coloured etching by W. H. Lizars"),
    "passion": ("V0043445", (0.02, 0.02, 0.98, 0.95), "Passion flower, flowering stem; watercolor"),
    "orchid": ("V0044284", (0.02, 0.02, 0.98, 0.88), "Butterfly orchid; coloured lithograph by G. Severeyns, c. 1869"),
    "snowy_owl": ("V0022227EL", (0.02, 0.06, 0.98, 0.85), "The snowy owl; coloured engraving by J. W. Whimper"),
}
N = 1024


def get(url):
    asked = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"})
    return Image.open(io.BytesIO(urllib.request.urlopen(asked, timeout=90).read())).convert("RGB")


def save(picture, name, quality=88):
    FOLDER.mkdir(parents=True, exist_ok=True)
    picture.save(FOLDER / f"{name}.webp", quality=quality, method=6, exact=True)


def record(rows):
    """Adds lines that are not in the list yet, all in one step."""
    table = ROOT / "docs/assets.csv"
    known = {row[0] for row in csv.reader(table.open(encoding="utf-8")) if row}
    out = io.StringIO()
    csv.writer(out, lineterminator="\n").writerows(row for row in rows if row[0] not in known)
    with table.open("a", encoding="utf-8") as file:
        file.write(out.getvalue())


def clean(picture):
    """Takes the paper's color out, so that light comes through it white, and lifts the tints."""
    x = np.asarray(picture).astype(np.float32) / 255
    paper = np.percentile(x.reshape(-1, 3), 88, axis=0)
    x = np.clip(x / paper, 0, 1)
    gray = x.mean(-1, keepdims=True)
    x = np.clip(gray + (x - gray) * 1.45, 0, 1)
    x = np.clip((x - 0.05) / 0.93, 0, 1) ** 1.05
    return Image.fromarray((x * 255).astype(np.uint8))


def on_square(picture, size=768, ground="white"):
    picture.thumbnail((size, size), Image.LANCZOS)
    square = Image.new("RGB", (size, size), ground)
    square.paste(picture, ((size - picture.width) // 2, (size - picture.height) // 2))
    return square


def plates():
    rows = []
    for name, (number, part, about) in PLATES.items():
        whole = get(WELLCOME.format(number))
        w, h = whole.size
        cut = whole.crop((int(part[0] * w), int(part[1] * h), int(part[2] * w), int(part[3] * h)))
        save(on_square(clean(cut)), name)
        rows.append([f"art/textures/hospital_theater/{name}.webp", about + "; cleaned and tinted by tools/hospital/theater_art.py",
                     f"https://iiif.wellcomecollection.org/image/{number}/info.json", "Wellcome Collection", "Public domain"])
    # One moon of a stereoscopic pair, cut out of its card.
    card = get(MET.format("ph/original/DP74723.jpg"))
    w, h = card.size
    gray = np.asarray(card.convert("L")).astype(np.float32)
    left = gray[int(h * .15):int(h * .85), int(w * .13):int(w * .47)]
    ys, xs = np.where(left > np.percentile(left, 60))
    box = [np.percentile(xs, 0.6) + w * .13, np.percentile(ys, 0.6) + h * .15, np.percentile(xs, 99.4) + w * .13, np.percentile(ys, 99.4) + h * .15]
    cx, cy, r = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2, max(box[2] - box[0], box[3] - box[1]) / 2 * 1.0
    moon = card.crop((int(cx - r * 1.12), int(cy - r * 1.12), int(cx + r * 1.12), int(cy + r * 1.12))).resize((768, 768), Image.LANCZOS)
    x = np.asarray(moon).astype(np.float32) / 255
    yy, xx = np.mgrid[0:768, 0:768]
    inside = np.clip((768 / 2.24 - np.hypot(xx - 383.5, yy - 383.5)) / 6, 0, 1)
    g = x.mean(-1)
    g = np.clip((g - np.percentile(g[inside > .5], 1)) / (np.percentile(g[inside > .5], 99) - np.percentile(g[inside > .5], 1)), 0, 1)
    g = 0.16 + 0.84 * g ** 1.1
    tint = np.stack([g * 1.0, g * 0.95, g * 0.82], -1) * inside[..., None] + np.array([0.012, 0.018, 0.05]) * (1 - inside[..., None])
    save(Image.fromarray((np.clip(tint, 0, 1) * 255).astype(np.uint8)), "moon")
    rows.append(["art/textures/hospital_theater/moon.webp", "Full moon photographed June 2, 1871; one of a stereoscopic pair, cut out by tools/hospital/theater_art.py",
                 "https://www.metmuseum.org/art/collection/search/813902", "Lewis Morris Rutherfurd", "CC0"])
    record(rows)


def portrait():
    whole = get(MET.format("ep/original/DP265190.jpg"))
    w, h = whole.size
    cut = whole.crop((int(w * .035), int(h * .03), int(w * .965), int(h * .97)))
    cut.thumbnail((820, 1000), Image.LANCZOS)
    x = np.asarray(cut).astype(np.float32) / 255
    save(Image.fromarray((np.clip(x ** 0.86 * 1.12, 0, 1) * 255).astype(np.uint8)), "portrait")
    record([["art/textures/hospital_theater/portrait.webp", "Portrait of a Woman (1885), an unknown sitter, who plays Cornelia Hale", "https://www.metmuseum.org/art/collection/search/436295", "Henri Fantin-Latour", "CC0"]])


# --- The painted glass. Drawn large and made smaller, in shares of the glass's radius from its middle.

BIG = 4096
LEAD = (14, 13, 15)


class Glass:
    def __init__(self, seed=1889):
        self.picture = Image.new("RGB", (BIG, BIG), LEAD)
        self.draw = ImageDraw.Draw(self.picture)
        self.dice = random.Random(seed)

    def at(self, r, a):
        """A point `r` from the middle and `a` degrees round."""
        return BIG / 2 * (1 + r * math.sin(math.radians(a))), BIG / 2 * (1 - r * math.cos(math.radians(a)))

    def pane(self, points, color, lead=11, vary=0.10):
        k = 1 + self.dice.uniform(-vary, vary)
        tint = tuple(max(0, min(255, int(c * k * (1 + self.dice.uniform(-vary, vary) * .5)))) for c in color)
        self.draw.polygon(points, fill=tint)
        if lead:
            self.draw.line(points + points[:2], fill=LEAD, width=lead, joint="curve")

    def ring(self, r0, r1, a0, a1, color, lead=11, vary=0.10):
        n = max(2, int(abs(a1 - a0) / 1.5))
        self.pane([self.at(r0, a0 + (a1 - a0) * i / n) for i in range(n + 1)] + [self.at(r1, a1 + (a0 - a1) * i / n) for i in range(n + 1)], color, lead, vary)

    def shape(self, r, a, outline, size, color, turn=0.0, lead=9, vary=0.06):
        """An outline of (across, outward) points set at a place, upright toward the rim."""
        t = math.radians(turn)
        points = []
        for u, v in outline:
            u, v = u * math.cos(t) - v * math.sin(t), u * math.sin(t) + v * math.cos(t)
            rr, side = r + v * size, u * size
            points.append(self.at(math.hypot(rr, side), a + math.degrees(math.atan2(side, rr))))
        self.pane(points, color, lead, vary)


def oval(w, h, x=0.0, y=0.0, n=28, a0=0, a1=360):
    return [(x + w * math.cos(math.radians(a0 + (a1 - a0) * i / n)), y + h * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + (0 if a1 - a0 == 360 else 1))]


def star(points, inner):
    return [((1 if i % 2 == 0 else inner) * math.sin(math.pi * i / points), (1 if i % 2 == 0 else inner) * math.cos(math.pi * i / points)) for i in range(points * 2)]


def moth(g, r, a, size, turn, wing, hind):
    for s in (-1, 1):
        g.shape(r, a, [(s * .05, -.05), (s * .30, .30), (s * .92, .46), (s * 1.0, .24), (s * .62, -.06), (s * .22, -.16)], size, wing, turn)
        g.shape(r, a, [(s * .05, -.10), (s * .24, -.15), (s * .60, -.10), (s * .56, -.44), (s * .28, -.60), (s * .06, -.34)], size, hind, turn)
        g.shape(r, a, oval(.085, .075, s * .58, .20, 14), size, (250, 226, 150), turn, 6)
        g.shape(r, a, oval(.06, .06, s * .36, -.33, 12), size, (30, 30, 60), turn, 5)
        g.shape(r, a, [(s * .03, .24), (s * .20, .52), (s * .25, .50), (s * .07, .20)], size, (196, 150, 74), turn, 4)
    g.shape(r, a, oval(.075, .36, 0, -.08, 18), size, (150, 92, 48), turn)
    g.shape(r, a, oval(.07, .075, 0, .26, 12), size, (190, 130, 70), turn, 6)


def poppy(g, r, a, size, turn, red):
    dark = tuple(int(c * .72) for c in red)
    g.shape(r, a, [(-.92, .18), (-1.0, .62), (-.62, .98), (0, .80), (.62, .98), (1.0, .62), (.92, .18), (.4, -.1), (-.4, -.1)], size, dark, turn)
    g.shape(r, a, [(0, -.42), (-.55, -.34), (-.98, .08), (-.86, .58), (-.36, .52), (-.05, .1)], size, red, turn)
    g.shape(r, a, [(0, -.42), (.55, -.34), (.98, .08), (.86, .58), (.36, .52), (.05, .1)], size, tuple(min(255, int(c * 1.12)) for c in red), turn)
    g.shape(r, a, oval(.24, .24, 0, .22, 18), size, (38, 22, 52), turn)
    g.shape(r, a, star(8, .45) and [(x * .15, .22 + y * .15) for x, y in star(8, .45)], size, (232, 196, 84), turn, 4)


def laylight():
    g = Glass()
    night = [(18, 30, 92), (22, 42, 118), (30, 58, 140), (16, 26, 78), (36, 48, 128)]
    # The night: quarries that grow paler toward the moon.
    edges = [.235, .30, .37, .445, .525, .605]
    for ring, (r0, r1) in enumerate(zip(edges, edges[1:])):
        count = 24 + 8 * ring
        for i in range(count):
            glow = (1 - ring / 4) ** 1.6
            c = g.dice.choice(night)
            c = tuple(int(v + (w - v) * glow * .55) for v, w in zip(c, (120, 150, 215)))
            g.ring(r0, r1, (i + ring * .5) * 360 / count, (i + 1 + ring * .5) * 360 / count, c, 8, .16)
    # Rays and the moon asleep in the middle.
    for i in range(32):
        g.ring(.172, .235, i * 11.25, (i + 1) * 11.25, (238, 196, 96) if i % 2 else (226, 150, 58), 8)
    g.pane([g.at(.172, a) for a in range(0, 360, 4)], (252, 238, 190), 14, .01)
    # Stars.
    for i in range(41): # One for each time the lecture was given.
        r, a = .27 + .32 * ((i * .7548777) % 1), i * 205.2 + 11
        size = [.030, .021, .015][i % 3]
        g.shape(r, a, [(x, y) for x, y in star(8 if i % 3 == 0 else 5, .42)], size, (255, 226, 140), g.dice.uniform(0, 40), 5)
    for i in range(8):
        moth(g, .455 if i % 2 else .40, i * 45 + 22.5, .098 if i % 2 else .080, 180, [(236, 214, 168), (214, 176, 118)][i % 2], [(206, 92, 52), (232, 168, 60)][i % 2])
    # A garden round the rim: sixteen arches with poppies, and leaves between them.
    for i in range(48):
        g.ring(.605, .655, i * 7.5, (i + 1) * 7.5, [(196, 104, 44), (222, 158, 62), (160, 58, 40)][i % 3], 9)
    for i in range(16):
        a = i * 22.5
        for j, (r0, r1) in enumerate(((.655, .72), (.72, .79), (.79, .865), (.865, .915))):
            for s in (-1, 1):
                shade = [(46, 74, 128), (70, 104, 156), (112, 140, 176), (168, 176, 178)][3 - j]
                g.ring(r0, r1, a + (0 if s > 0 else -11.25), a + (11.25 if s > 0 else 0), shade, 8, .12)
        g.shape(.655, a, [(-.06, 0), (.06, 0), (.03, 1.0), (-.03, 1.0)], .17, (74, 108, 60), 0, 8)
        for s in (-1, 1):
            leaf = [(0, 0), (s * .28, .10), (s * .34, .30), (s * .62, .34), (s * .56, .56), (s * .74, .74), (s * .40, .72), (s * .30, .92), (s * .14, .60), (s * .16, .40)]
            g.shape(.668, a, leaf, .13, (92, 134, 66) if s > 0 else (60, 104, 62), 0, 8)
        if i % 2:
            poppy(g, .815, a, .083, 180 if False else 0, (204, 38, 26))
        else: # A bud that hangs its head, and a seed head.
            poppy(g, .822, a, .068, 0, (222, 84, 40))
            for s in (-1, 1):
                g.shape(.80, a + s * 7.6, oval(.42, .60, 0, 0, 20), .034, (150, 166, 92), s * 14, 8)
                g.shape(.80, a + s * 7.6, [(-.5, .55), (.5, .55), (.36, .82), (-.36, .82)], .034, (214, 184, 98), s * 14, 6)
    for i in range(64):
        g.ring(.915, 1.0, i * 5.625, (i + 1) * 5.625, (24, 50, 150) if i % 2 else (230, 176, 72), 10)
        if i % 2:
            g.shape(.958, (i + .5) * 5.625, star(4, .4), .024, (244, 232, 200), 0, 6)
    # Paint: brush strokes, streaks in the glass and the moon's face.
    x = np.asarray(g.picture.resize((N * 2, N * 2), Image.LANCZOS)).astype(np.float32) / 255
    rng = np.random.default_rng(3)
    streak = np.asarray(Image.fromarray((rng.uniform(0, 1, (300, 60)) * 255).astype(np.uint8)).resize((N * 2, N * 2), Image.BICUBIC)).astype(np.float32) / 255
    spots = np.asarray(Image.fromarray((rng.uniform(0, 1, (128, 128)) * 255).astype(np.uint8)).resize((N * 2, N * 2), Image.BICUBIC)).astype(np.float32) / 255
    x *= (0.80 + 0.28 * streak + 0.14 * spots)[..., None]
    picture = Image.fromarray((np.clip(x, 0, 1) * 255).astype(np.uint8))
    face(picture)
    picture = picture.resize((N, N), Image.LANCZOS)
    lead = np.asarray(picture).max(-1)
    alpha = np.clip((lead.astype(np.float32) - 26) / 40, 0, 1) # Where light comes through.
    save(Image.fromarray(np.dstack([np.asarray(picture), (alpha * 255).astype(np.uint8)])), "laylight", 92)
    # What it throws on the room when it is lit: softer, brighter, dark at the edge.
    soft = picture.filter(ImageFilter.GaussianBlur(3)).resize((512, 512), Image.LANCZOS)
    y = np.asarray(soft).astype(np.float32) / 255
    gray = y.mean(-1, keepdims=True)
    y = np.clip((gray + (y - gray) * 1.35) * 1.25, 0, 1)
    yy, xx = np.mgrid[0:512, 0:512]
    y *= np.clip((254 - np.hypot(xx - 255.5, yy - 255.5)) / 8, 0, 1)[..., None]
    save(Image.fromarray((y * 255).astype(np.uint8)), "thrown", 90)
    record([["art/textures/hospital_theater/laylight.webp and thrown.webp", "The painted glass ceiling and the light it throws; drawn by tools/hospital/theater_art.py", "Made for Skyrise", "Skyrise", "Own work"]])


def face(picture):
    """The moon's face, asleep, painted in brown on the glass."""
    d = ImageDraw.Draw(picture)
    c, r, ink, soft = N, .172 * N, (112, 66, 30), (214, 170, 104)
    def P(x, y): return c + x * r, c + y * r
    def curve(points, width, color): d.line([P(*p) for p in points], fill=color, width=width, joint="curve")
    for s in (-1, 1):
        cheek = [P(s * .46 + .2 * math.cos(t / 10 * math.pi), .24 + .16 * math.sin(t / 10 * math.pi)) for t in range(20)]
        d.polygon(cheek, fill=(240, 196, 140))
        lid = [(s * (.14 + .40 * t / 12), -.10 + .13 * math.sin(math.pi * t / 12)) for t in range(13)]
        curve(lid, 8, ink)
        for t in (2, 4, 6, 8, 10): # Lashes
            x, y = lid[t]
            curve([(x, y), (x + s * .03 * (t - 4) / 3, y + .10)], 5, ink)
        curve([(s * (.12 + .46 * t / 12), -.33 - .10 * math.sin(math.pi * t / 12)) for t in range(13)], 6, soft)
        curve([(s * (.12 + .46 * t / 12), -.38 - .12 * math.sin(math.pi * t / 12)) for t in range(13)], 7, ink)
    curve([(.02, -.20), (.07, .08), (.12, .20), (.04, .26), (-.06, .24)], 7, ink)
    curve([(-.22 + .44 * t / 14, .50 + .07 * math.sin(math.pi * t / 14)) for t in range(15)], 8, ink)
    curve([(-.13 + .26 * t / 14, .62 + .035 * math.sin(math.pi * t / 14)) for t in range(15)], 5, soft)
    curve([(-.12 + .24 * t / 10, .80 + .04 * math.sin(math.pi * t / 10)) for t in range(11)], 5, soft)


# --- What is on the slate

FONTS = ROOT / "art/fonts"


def slate(name, draw):
    """White on black at twice the size, then broken up as chalk is."""
    w, h = 1536, 1024
    picture = Image.new("RGB", (w, h), (0, 0, 0))
    pen = ImageDraw.Draw(picture)
    draw(pen, lambda size, face="hand": ImageFont.truetype(str(FONTS / f"{face}.ttf"), size))
    rng = np.random.default_rng(len(name))
    grain = rng.uniform(0, 1, (h, w)).astype(np.float32)
    broad = np.asarray(Image.fromarray((rng.uniform(0, 1, (64, 96)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(np.float32) / 255
    x = np.asarray(picture.filter(ImageFilter.GaussianBlur(1.4))).astype(np.float32) / 255
    x *= np.clip(0.55 + 0.75 * (grain * 0.75 + broad * 0.6), 0, 1)[..., None]
    save(Image.fromarray((np.clip(x, 0, 1) * 255).astype(np.uint8)).resize((768, 512), Image.LANCZOS), "chalk_" + name, 86)


CHALK, BLUE, PINK, YELLOW = (240, 238, 228), (150, 184, 240), (240, 160, 150), (240, 214, 130)


def wavy(pen, points, color=CHALK, width=7):
    rng = random.Random(len(points))
    pen.line([(x + rng.uniform(-1.6, 1.6), y + rng.uniform(-1.6, 1.6)) for x, y in points], fill=color, width=width, joint="curve")


def ring_of(cx, cy, rx, ry, a0=0, a1=360, n=48):
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def eyelid(pen, font):
    pen.text((768, 40), "What the eyelid is for", font=font(118), fill=CHALK, anchor="mt")
    for i, (shut, words) in enumerate(((0, "ten o'clock"), (.45, "half past"), (.8, "eleven"), (1, "the point"))):
        cx, cy = 240 + i * 352, 470
        wavy(pen, ring_of(cx, cy, 140, 84, 0, 180), CHALK, 9)
        lid = 84 * (1 - 2 * shut)
        wavy(pen, [(cx + 140 * math.cos(t / 24 * math.pi), cy - lid * math.sin(t / 24 * math.pi)) for t in range(25)], CHALK, 9)
        if shut < .7:
            iris = [(x, max(y, cy - lid * .96)) for x, y in ring_of(cx, cy, 52, 52)]
            wavy(pen, iris, BLUE, 8)
            pen.ellipse([cx - 20, max(cy - 20, cy - lid), cx + 20, cy + 20], fill=CHALK)
        for t in range(3, 22, 3):
            a = t / 24 * math.pi
            x, y = cx + 140 * math.cos(a), cy - lid * math.sin(a)
            wavy(pen, [(x, y), (x + 24 * math.cos(a), y + (-34 if shut < .5 else 36))], CHALK, 5)
        pen.text((cx, 610), words, font=font(76), fill=YELLOW, anchor="mt")
        if i < 3:
            wavy(pen, [(cx + 158, cy + 150), (cx + 196, cy + 150), (cx + 182, cy + 138)], PINK, 5)
    pen.text((768, 800), "a third of every life, and nobody teaches it", font=font(90), fill=PINK, anchor="mt")


def year(pen, font):
    pen.text((768, 40), "The hedgehog's year", font=font(118), fill=CHALK, anchor="mt")
    cx, cy, r = 470, 590, 330
    wavy(pen, ring_of(cx, cy, r, r), CHALK, 9)
    for i in range(12):
        a = math.radians(i * 30 - 90)
        wavy(pen, [(cx + (r - 24) * math.cos(a), cy + (r - 24) * math.sin(a)), (cx + r * math.cos(a), cy + r * math.sin(a))], CHALK, 6)
        b = a + math.radians(15)
        pen.text((cx + (r + 42) * math.cos(b), cy + (r + 42) * math.sin(b)), "JFMAMJJASOND"[i], font=font(66), fill=YELLOW, anchor="mm")
    for k in range(26): # Asleep from the end of October to the end of March.
        a = math.radians(300 + k * 6 - 90)
        wavy(pen, [(cx + 60 * math.cos(a), cy + 60 * math.sin(a)), (cx + (r - 34) * math.cos(a), cy + (r - 34) * math.sin(a))], BLUE, 6)
    pen.text((cx - 60, cy + 90), "awake,", font=font(84), fill=CHALK, anchor="mm")
    pen.text((cx - 40, cy + 170), "more or less", font=font(84), fill=CHALK, anchor="mm")
    bx, by = 1180, 480 # Himself, curled up.
    wavy(pen, ring_of(bx, by, 190, 140, 20, 340), CHALK, 9)
    for k in range(34):
        a = math.radians(150 + k * 6.6)
        wavy(pen, [(bx + 178 * math.cos(a), by + 130 * math.sin(a)), (bx + 226 * math.cos(a + .1), by + 176 * math.sin(a + .1))], CHALK, 5)
    wavy(pen, [(bx + 150, by + 46), (bx + 210, by + 74), (bx + 160, by + 92), (bx + 96, by + 80)], CHALK, 8)
    pen.ellipse([bx + 202, by + 62, bx + 224, by + 84], fill=CHALK)
    wavy(pen, ring_of(bx + 124, by + 48, 17, 9, 0, 180, 10), CHALK, 7)
    pen.text((bx + 160, by - 210), "z", font=font(120), fill=PINK)
    pen.text((bx + 226, by - 290), "z", font=font(90), fill=PINK)
    pen.text((1180, 740), "Late for nothing.", font=font(92), fill=YELLOW, anchor="mt")


def house(pen, font):
    pen.text((768, 40), "How to put it up again", font=font(118), fill=CHALK, anchor="mt")
    cx, cy = 520, 860
    for k, r in enumerate((170, 260, 350, 440)):
        wavy(pen, ring_of(cx, cy - 60, r, r * .92, 180, 360), CHALK, 9)
        wavy(pen, [(cx - r, cy - 60), (cx - r, cy + 40)], CHALK, 9)
        wavy(pen, [(cx + r, cy - 60), (cx + r, cy + 40)], CHALK, 9)
        pen.text((cx + r - 45, cy - 40), str(4 - k), font=font(60), fill=YELLOW, anchor="mm")
    pen.rectangle([cx - 90, cy - 90, cx + 90, cy - 30], outline=BLUE, width=8)
    pen.text((cx, cy + 20), "table", font=font(66), fill=BLUE, anchor="mm")
    for s in (-1, 1):
        a = math.radians(-90 + s * 42)
        wavy(pen, [(cx + 170 * math.cos(a), cy - 60 + 156 * math.sin(a)), (cx + 440 * math.cos(a), cy - 60 + 404 * math.sin(a))], PINK, 9)
    y = 300
    for line, color in (("1. number the bricks", CHALK), ("2. take it down", CHALK), ("3. go up 39 floors", CHALK), ("4. put it back", CHALK), ("5. leave the glass", YELLOW), ("    till last.", YELLOW), ("    don't wake it", YELLOW)):
        pen.text((1000, y), line, font=font(70), fill=color)
        y += 92


def attendance(pen, font):
    pen.text((768, 60), "On Sleep", font=font(170), fill=CHALK, anchor="mt")
    wavy(pen, [(500, 262), (1040, 258)], CHALK, 7)
    for i, (what, count) in enumerate((("came", "41"), ("coughed", "6"), ("fell asleep", "41"), ("heard the end", "you"))):
        pen.text((330, 330 + i * 118), what, font=font(112), fill=CHALK)
        pen.text((1190, 330 + i * 118), count, font=font(120), fill=YELLOW if i > 1 else CHALK, anchor="ra")
    pen.text((1330, 880), "C. H.", font=font(110), fill=PINK, anchor="ra")


def chalk():
    for name, draw in (("eyelid", eyelid), ("year", year), ("house", house), ("attendance", attendance)):
        slate(name, draw)
    record([["art/textures/hospital_theater/chalk_*.webp", "Drawings on the slate; made by tools/hospital/theater_art.py", "Made for Skyrise", "Skyrise", "Own work"]])


if __name__ == "__main__":
    jobs = {"laylight": laylight, "plates": plates, "portrait": portrait, "chalk": chalk}
    for name in sys.argv[1:] or jobs:
        jobs[name]()
