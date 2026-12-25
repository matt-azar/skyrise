#!/usr/bin/env python3
"""Draws what the rare books room needs besides manuscripts and initials: tools/assets/lib_rare_art.py FONTS

FONTS is a folder with UncialAntiqua-Regular, UnifrakturMaguntia-Book and HomemadeApple-Regular (Google Fonts,
open licences). Writes the palimpsest, the torn letter and its pieces, the seals, the watermarks, the pressed
flowers and the cipher's letters to art/grand_library/rare/, and the letter counts to data/grand_library/. The two printed leaves
come from Wikimedia Commons. Needs Pillow, numpy and scipy.
"""
import json, math, re, sys, urllib.request
from collections import Counter
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[2]
OUT, DATA = ROOT / "art/grand_library/rare", ROOT / "data/grand_library"
FONTS = Path(sys.argv[1]) if len(sys.argv) > 1 else None
dice = np.random.default_rng(29)


def font(name, size): return ImageFont.truetype(str(FONTS / name), size)
def wrap(d, text, face, wide):
    lines, line = [], ""
    for word in text.split():
        if d.textlength((line + " " + word).strip(), font=face) > wide: lines.append(line); line = word
        else: line = (line + " " + word).strip()
    return lines + [line]
def rough(image, seed, low=0.62):
    """Ink that is thinner in places."""
    a = np.asarray(image).astype(float); r = np.random.default_rng(seed)
    n = nd.gaussian_filter(r.uniform(0, 1, a.shape), 7); n = (n - n.min()) / (n.max() - n.min())
    f = nd.gaussian_filter(r.uniform(0, 1, a.shape), 1.1); f = (f - f.min()) / (f.max() - f.min())
    return (a * np.clip(low + n * 0.6, 0, 1) * np.clip(0.55 + f, 0, 1)).clip(0, 255).astype("uint8")


# The Latin is the Vulgate's, Psalms 129 and 120.
PRAYERS = ["De profundis clamavi ad te Domine Domine exaudi vocem meam fiant aures tuae intendentes in vocem deprecationis meae. Si iniquitates observabis Domine Domine quis sustinebit. Quia apud te propitiatio est propter legem tuam sustinui te Domine.",
    "Speravit anima mea in Domino. A custodia matutina usque ad noctem speret Israhel in Domino. Quia apud Dominum misericordia et copiosa apud eum redemptio. Et ipse redimet Israhel ex omnibus iniquitatibus eius.",
    "Levavi oculos meos in montes unde veniet auxilium mihi. Auxilium meum a Domino qui fecit caelum et terram. Non det in commotionem pedem tuum neque dormitet qui custodit te. Ecce non dormitabit neque dormiet.",
    "Dominus custodit te Dominus protectio tua super manum dexteram tuam. Per diem sol non uret te neque luna per noctem. Dominus custodit te ab omni malo. Dominus custodiat introitum tuum et exitum tuum."]


def white(marks):
    """The same marks in white, on nothing."""
    out = Image.new("RGBA", marks.size, (255, 255, 255, 0)); out.putalpha(marks); return out


def palimpsest():
    w, h = 1024, 1408
    parts = json.loads((DATA / "rare_palimpsest.json").read_text())["leaves"]
    for i, leaf in enumerate(parts):
        over, uv, ir, dry = (Image.new("L", (w, h), 0) for _ in range(4))
        face = font("UnifrakturMaguntia-Book.ttf", 78); d = ImageDraw.Draw(over)
        big = font("UncialAntiqua-Regular.ttf", 250); d.text((96, 92), PRAYERS[i][0], font=big, fill=255)
        first = wrap(d, PRAYERS[i][1:], face, 570)[:3]
        rest = " ".join(PRAYERS[i][1:].split()[sum(len(q.split()) for q in first):])
        body = wrap(d, rest + " Amen.", face, 800)
        for n, line in enumerate(first): d.text((330, 130 + n * 88), line, font=face, fill=255)
        for n in range(11):
            line = body[n] if n < len(body) else None
            if line: d.text((112, 130 + (n + 3) * 88), line, font=face, fill=255)
        under = font("UncialAntiqua-Regular.ttf", 60)
        for image, key, top in ((uv, "ultraviolet", 180), (ir, "infrared", 650), (dry, "raking", 1080)):
            q = ImageDraw.Draw(image)
            for n, line in enumerate(wrap(q, leaf[key], under, 780)): q.text((124, top + n * 80), line, font=under, fill=255)
        dry = dry.filter(ImageFilter.GaussianBlur(1.6))
        Image.fromarray(np.dstack([rough(over, i, 0.75), rough(uv, i + 10), rough(ir, i + 20)])).save(OUT / f"palimpsest_{i + 1}.png", optimize=True)
        Image.fromarray(np.asarray(dry)).resize((512, 704), Image.LANCZOS).save(OUT / f"palimpsest_dry_{i + 1}.png", optimize=True)


def letter():
    """The torn letter, and the outlines of its pieces in meters from its middle."""
    w, h = 1000, 1300; words = json.loads((DATA / "rare_letter.json").read_text())
    n = nd.gaussian_filter(dice.uniform(-1, 1, (h, w)), 1.0) * 14 + nd.gaussian_filter(dice.uniform(-1, 1, (h, w)), 40) * 220
    paper = np.dstack([np.full((h, w), v) + n * k for v, k in ((226, 1), (214, 1), (186, 1.2))]).clip(0, 255).astype("uint8")
    image = Image.fromarray(paper); d = ImageDraw.Draw(image)
    for x, y, r in ((790, 1130, 90), (802, 1122, 84)): d.ellipse([x - r, y - r, x + r, y + r], outline=(196, 172, 128), width=3) # A cup stood here
    face = font("HomemadeApple-Regular.ttf", 33); y = 70
    for block in words["words"]:
        right = block.startswith(">")
        for line in wrap(d, block.lstrip(">"), face, 850):
            x = 920 - d.textlength(line, font=face) if right else 80
            d.text((x + dice.uniform(-2, 2), y + dice.uniform(-2, 2)), line, font=face, fill=(38, 44, 84)); y += 55
        y += 24
    print("letter ends at", y, "of", h)
    image.save(OUT / "letter.webp", quality=88)
    cols, rows, tall = 3, 4, 0.26; wide = tall * w / h
    at = {}
    for i in range(cols + 1):
        for j in range(rows + 1):
            x, y = i / cols, j / rows
            if 0 < i < cols: x += dice.uniform(-0.09, 0.09)
            if 0 < j < rows: y += dice.uniform(-0.055, 0.055)
            at[i, j] = np.array([(x - 0.5) * wide, (y - 0.5) * tall])
    def tear(a, b, edge):
        if edge: return [a + (b - a) * k / 2 for k in range(2)]
        side = np.array([-(b - a)[1], (b - a)[0]]); steps = 14; wander = np.cumsum(dice.normal(0, 0.03, steps + 1)); wander -= np.linspace(wander[0], wander[-1], steps + 1)
        return [a + (b - a) * k / steps + side * wander[k] for k in range(steps)]
    across = {(i, j): tear(at[i, j], at[i + 1, j], j in (0, rows)) + [at[i + 1, j]] for i in range(cols) for j in range(rows + 1)}
    down = {(i, j): tear(at[i, j], at[i, j + 1], i in (0, cols)) + [at[i, j + 1]] for i in range(cols + 1) for j in range(rows)}
    pieces = []
    for j in range(rows):
        for i in range(cols):
            loop = across[i, j][:-1] + down[i + 1, j][:-1] + across[i, j + 1][::-1][:-1] + down[i, j][::-1][:-1]
            pieces.append([[round(float(p[0]), 5), round(float(p[1]), 5)] for p in loop])
    words["size"], words["pieces"] = [round(wide, 4), tall], pieces
    (DATA / "rare_letter.json").write_text(json.dumps(words, ensure_ascii=False) + "\n")


def stamp(draw_, size=256):
    big = Image.new("L", (size * 4, size * 4), 0); draw_(ImageDraw.Draw(big), size * 4)
    m = np.asarray(big.resize((size * 2, size * 2), Image.LANCZOS)) > 127
    h = np.clip(nd.distance_transform_edt(m) / 13, 0, 1) ** 0.55
    return np.asarray(Image.fromarray((h * 255).astype("uint8")).resize((size, size), Image.LANCZOS))


def seals():
    """Six invented seals, as they stand in the wax: white is high."""
    def e(d, s, x, y, a, b=None, f=255): b = b or a; d.ellipse([(x - a) * s, (y - b) * s, (x + a) * s, (y + b) * s], fill=f)
    def p(d, s, pts, f=255): d.polygon([(x * s, y * s) for x, y in pts], fill=f)
    def l(d, s, pts, w, f=255): d.line([(x * s, y * s) for x, y in pts], fill=f, width=int(w * s), joint="curve")
    def lantern(d, s):
        l(d, s, [(.5, .2), (.5, .28)], .02); e(d, s, .5, .2, .045); e(d, s, .5, .2, .02, f=0); p(d, s, [(.38, .34), (.5, .26), (.62, .34)]); p(d, s, [(.37, .35), (.63, .35), (.66, .68), (.34, .68)]); p(d, s, [(.41, .39), (.485, .39), (.485, .64), (.385, .64)], 0); p(d, s, [(.515, .39), (.59, .39), (.615, .64), (.515, .64)], 0)
        e(d, s, .5, .53, .055, .08); p(d, s, [(.45, .5), (.5, .39), (.55, .5)]); p(d, s, [(.32, .69), (.68, .69), (.7, .75), (.3, .75)])
    def owl(d, s):
        e(d, s, .5, .52, .19, .25); p(d, s, [(.33, .37), (.32, .22), (.46, .31)]); p(d, s, [(.67, .37), (.68, .22), (.54, .31)])
        for x in (.42, .58): e(d, s, x, .4, .07, f=0); e(d, s, x, .4, .045); e(d, s, x, .4, .018, f=0)
        p(d, s, [(.47, .45), (.53, .45), (.5, .52)], 0)
        for r in range(3):
            for c in range(4 - r % 2): e(d, s, .41 + c * .06 + (r % 2) * .03, .58 + r * .06, .016, .022, 0)
        l(d, s, [(.28, .78), (.72, .78)], .03)
    def key(d, s):
        e(d, s, .5, .3, .11); e(d, s, .5, .3, .065, f=0); l(d, s, [(.5, .4), (.5, .78)], .045); p(d, s, [(.52, .62), (.64, .62), (.64, .67), (.58, .67), (.58, .71), (.64, .71), (.64, .77), (.52, .77)]); l(d, s, [(.44, .44), (.56, .44)], .03)
    def whale(d, s):
        p(d, s, [(.2, .5), (.24, .4), (.38, .36), (.55, .4), (.68, .5), (.74, .46), (.72, .36), (.8, .42), (.88, .36), (.84, .5), (.72, .58), (.56, .64), (.36, .65), (.24, .6)]); e(d, s, .3, .5, .014, f=0); l(d, s, [(.21, .55), (.33, .57)], .012, 0); l(d, s, [(.32, .34), (.3, .26), (.25, .25)], .018); l(d, s, [(.33, .34), (.36, .26), (.41, .26)], .018)
        for k in range(3): l(d, s, [(.24 + k * .18, .74), (.3 + k * .18, .71), (.36 + k * .18, .74)], .02)
    def moon(d, s):
        e(d, s, .47, .5, .24); e(d, s, .56, .46, .2, f=0)
        for x, y, r in ((.6, .38, .05), (.68, .55, .035), (.54, .56, .03)): p(d, s, [(x + r * (1 if k % 2 == 0 else .4) * math.sin(k * math.pi / 5), y - r * (1 if k % 2 == 0 else .4) * math.cos(k * math.pi / 5)) for k in range(10)])
    def bee(d, s):
        for side in (-1, 1):
            for tilt, long in ((-.5, .2), (.1, .17)):
                pts = [(.5 + side * (.05 + long * .5 + math.cos(t) * long * .5 * math.cos(tilt)) + 0, .46 + side * 0 + math.sin(t) * .055 + (long * .5 * (1 + math.cos(t))) * tilt) for t in np.linspace(0, math.tau, 30)]; p(d, s, pts)
        e(d, s, .5, .36, .05); e(d, s, .5, .45, .065, .06); e(d, s, .5, .6, .075, .14)
        for y in (.53, .6, .67): l(d, s, [(.42, y), (.58, y)], .018, 0)
        l(d, s, [(.48, .32), (.44, .25)], .012); l(d, s, [(.52, .32), (.56, .25)], .012)
    strip = Image.new("L", (256 * 6, 256))
    for i, (one, words) in enumerate(((lantern, "OPEN TO WHOEVER IS AWAKE"), (owl, "SAPERE NOCTU"), (key, "ASK FOR IT BACK"), (whale, "NOT YET"), (moon, "LATE BUT HERE"), (bee, "BUSY UNTIL SUNDAY"))):
        def both(d, s):
            one(d, s)
            d.ellipse([.045 * s, .045 * s, .955 * s, .955 * s], outline=255, width=int(.018 * s))
            face = font("UncialAntiqua-Regular.ttf", int(.085 * s)); text = "+ " + words + " "; step = math.tau / max(len(text), 22)
            for k, letter_ in enumerate(text):
                a = -math.pi / 2 + (k - len(text) / 2 + .5) * step
                tile = Image.new("L", (int(.14 * s),) * 2, 0); ImageDraw.Draw(tile).text((.07 * s, .07 * s), letter_, font=face, fill=255, anchor="mm")
                tile = tile.rotate(-math.degrees(a) - 90, Image.BICUBIC); d.bitmap((int((.5 + .395 * math.cos(a)) * s - .07 * s), int((.5 + .395 * math.sin(a)) * s - .07 * s)), tile, fill=255)
        strip.paste(Image.fromarray(stamp(both)), (i * 256, 0))
    white(strip).save(OUT / "seals.png", optimize=True)


def watermarks():
    """Six marks from old mills, and one that is not in the book. White lines: thinner paper."""
    s = 4; W, H = 256, 340
    def arcs(cx, cy, a, b, t0, t1, n=40): return [(cx + a * math.cos(math.radians(t0 + (t1 - t0) * i / n)), cy + b * math.sin(math.radians(t0 + (t1 - t0) * i / n))) for i in range(n + 1)]
    star = lambda x, y, r, k=5: [(x + r * (1 if i % 2 == 0 else .42) * math.sin(i * math.pi / k), y - r * (1 if i % 2 == 0 else .42) * math.cos(i * math.pi / k)) for i in range(2 * k + 1)]
    marks = {
        "bull": [[(98, 200), (92, 160), (104, 140), (152, 140), (164, 160), (158, 200), (146, 232), (110, 232), (98, 200)], arcs(92, 118, 26, 30, 200, 60), arcs(164, 118, 26, 30, -20, 120), arcs(82, 160, 14, 8, 0, 360), arcs(174, 160, 14, 8, 0, 360), arcs(114, 172, 5, 5, 0, 360), arcs(142, 172, 5, 5, 0, 360), arcs(120, 220, 3, 3, 0, 360), arcs(136, 220, 3, 3, 0, 360), [(128, 140), (128, 66)], star(128, 50, 18)],
        "hand": [[(100, 270), (100, 210), (76, 176), (84, 166), (102, 184), (100, 118), (112, 116), (115, 170), (118, 104), (131, 104), (131, 170), (136, 112), (148, 114), (146, 174), (152, 130), (163, 134), (158, 210), (154, 270), (100, 270)], [(98, 252), (156, 252)], star(125, 74, 20, 6)],
        "foolscap": [arcs(126, 176, 34, 42, 100, 280), [(120, 134), (150, 150), (156, 170), (168, 184), (156, 188), (156, 204), (140, 216), (120, 218)], arcs(142, 170, 4, 3, 0, 360), [(120, 134), (92, 88), (70, 92), (92, 150)], [(120, 134), (124, 74), (140, 66), (150, 150)], [(140, 150), (172, 100), (190, 108), (156, 168)], arcs(66, 98, 7, 7, 0, 360), arcs(140, 58, 7, 7, 0, 360), arcs(196, 114, 7, 7, 0, 360), [(96, 206), (72, 244), (98, 234), (108, 262), (126, 236), (146, 262), (150, 232), (176, 242), (146, 210)], arcs(72, 252, 6, 6, 0, 360), arcs(108, 270, 6, 6, 0, 360), arcs(146, 270, 6, 6, 0, 360), arcs(180, 250, 6, 6, 0, 360)],
        "horn": [arcs(128, 170, 50, 50, 20, 330), arcs(128, 170, 34, 34, 28, 322), [(174, 187), (196, 176), (200, 214), (158, 186)], [(170, 145), (182, 138), (186, 146), (157, 149)], arcs(128, 96, 26, 34, 150, 390), [(106, 112), (150, 112)], star(128, 170, 12)],
        "anchor": [arcs(128, 170, 78, 78, 0, 360, 80), [(124, 128), (124, 218)], [(132, 128), (132, 218)], arcs(128, 118, 12, 12, 0, 360), [(100, 140), (156, 140)], arcs(128, 176, 44, 46, 10, 170), [(172, 184), (178, 168), (160, 178)], [(84, 184), (78, 168), (96, 178)], star(128, 74, 13, 6)],
        "pot": [[(100, 140), (156, 140), (150, 164), (164, 196), (156, 232), (146, 244), (150, 258), (106, 258), (110, 244), (100, 232), (92, 196), (106, 164), (100, 140)], arcs(166, 190, 26, 34, -110, 110), [(96, 214), (160, 214)], [(94, 184), (162, 184)], arcs(128, 140, 26, 24, 180, 360), arcs(128, 104, 9, 12, 0, 360), [(112, 206), (144, 192)], star(128, 82, 9)],
        "lantern": [[(104, 150), (152, 150), (160, 232), (96, 232), (104, 150)], [(98, 150), (128, 120), (158, 150)], [(90, 232), (166, 232), (166, 244), (90, 244), (90, 232)], arcs(128, 106, 12, 14, 0, 360), arcs(128, 200, 10, 14, 0, 180), [(118, 200), (128, 172), (138, 200)], [(128, 214), (128, 232)]],
    }
    strip = Image.new("L", (W * 7, H))
    for i, lines in enumerate(marks.values()):
        q = Image.new("L", (W * s, H * s), 0); d = ImageDraw.Draw(q)
        for line in lines: d.line([(x * s, y * s) for x, y in line], fill=255, width=int(3.2 * s), joint="curve")
        strip.paste(q.resize((W, H), Image.LANCZOS), (i * W, 0))
    strip.save(OUT / "watermarks.png", optimize=True)


def flowers():
    """Five pressed things: fern, pansy, cornflower, buttercup and a ginkgo leaf."""
    s = 1024; strip = Image.new("RGBA", (512 * 5, 512), (0, 0, 0, 0))
    def bez(a, b, c, n=30): return [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * b[0] + t * t * c[0], (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * b[1] + t * t * c[1]) for t in np.linspace(0, 1, n)]
    def blade(d, x, y, turn, long, wide, color, vein=None, notch=0):
        left, right = [], []
        for t in np.linspace(0, 1, 24):
            w = wide * math.sin(math.pi * t ** 0.8) ** 0.8
            u = long * (t - notch * (t > .93) * .1); px, py = x + math.cos(turn) * u, y + math.sin(turn) * u
            left.append((px - math.sin(turn) * w, py + math.cos(turn) * w)); right.append((px + math.sin(turn) * w, py - math.cos(turn) * w))
        d.polygon(left + right[::-1], fill=color)
        if vein:
            for k in (-.5, 0, .5):
                d.line([(x + math.cos(turn) * long * t - math.sin(turn) * wide * k * math.sin(math.pi * t), y + math.sin(turn) * long * t + math.cos(turn) * wide * k * math.sin(math.pi * t)) for t in np.linspace(.05, .92, 12)], fill=vein, width=2)
    def sheet(): im = Image.new("RGBA", (s, s), (0, 0, 0, 0)); return im, ImageDraw.Draw(im)
    out = []
    im, d = sheet(); stem = bez((470, 1000), (420, 520), (640, 60), 40); d.line(stem, fill=(84, 78, 40, 255), width=9)
    for i in range(4, 39):
        x, y = stem[i]; long = 230 * math.sin(math.pi * (1 - i / 40) ** .7 * .86 + .1) + 14
        way = math.atan2(stem[min(i + 1, 39)][1] - stem[i - 1][1], stem[min(i + 1, 39)][0] - stem[i - 1][0])
        for side in (-1, 1):
            a = way + side * 1.15; blade(d, x, y, a, long, 5, (74, 88, 42, 255))
            for k in range(1, int(long / 15)):
                u = k * 15; blade(d, x + math.cos(a) * u, y + math.sin(a) * u, a - .75, 26 * (1 - u / long * .7), 7, (86 + i, 104 + i // 2, 50, 255)); blade(d, x + math.cos(a) * u, y + math.sin(a) * u, a + .75, 26 * (1 - u / long * .7), 7, (78 + i, 96 + i // 2, 46, 255))
    out.append(im)
    im, d = sheet(); d.line(bez((560, 1010), (470, 760), (512, 430)), fill=(92, 92, 48, 255), width=11); blade(d, 520, 800, -2.5, 190, 38, (92, 100, 54, 255), (70, 78, 40, 255)); blade(d, 528, 700, -.5, 170, 34, (96, 104, 56, 255), (70, 78, 40, 255))
    for turn, long, wide, c in ((-2.0, 270, 128, (74, 44, 104)), (-1.14, 270, 128, (82, 48, 110)), (2.75, 250, 120, (150, 112, 160)), (.4, 250, 120, (156, 118, 164)), (1.57, 270, 160, (196, 160, 74))): blade(d, 512, 330, turn, long, wide, (*c, 245), (54, 28, 70, 255))
    d.ellipse([486, 306, 538, 352], fill=(206, 164, 60, 255)); out.append(im)
    im, d = sheet(); d.line(bez((500, 1010), (560, 700), (512, 420)), fill=(104, 108, 74, 255), width=10); [blade(d, 520 + k * 6, 860 - k * 120, a, 220, 13, (116, 122, 86, 255)) for k, a in enumerate((-2.2, -.7, -2.4))]
    for k in range(16):
        a = k * math.tau / 16 + dice.uniform(-.1, .1); x, y = 512 + math.cos(a) * 60, 320 + math.sin(a) * 60
        for q in (-.24, 0, .24): blade(d, x, y, a + q, dice.uniform(150, 195), 24, (52 + int(dice.uniform(0, 22)), 74, 146, 240))
    [blade(d, 512, 320, k * math.tau / 26, dice.uniform(60, 96), 9, (70, 42, 100, 255)) for k in range(26)]; out.append(im)
    im, d = sheet(); d.line(bez((440, 1010), (600, 720), (540, 360)), fill=(120, 116, 58, 255), width=9); d.line(bez((548, 640), (420, 560), (360, 470)), fill=(120, 116, 58, 255), width=7); [blade(d, 516, 800, a, 180, 20, (112, 114, 58, 255)) for a in (-2.7, -2.3, -.6, -.2)]
    for x, y, r in ((540, 280, 1.0), (352, 440, .55)):
        for k in range(5): blade(d, x, y, k * math.tau / 5 - .3, 190 * r, 92 * r, (214, 174, 48, 245), (178, 136, 30, 255))
        for k in range(30): a = k * 2.4; q = 46 * r * math.sqrt(k / 30); d.ellipse([x + math.cos(a) * q - 6, y + math.sin(a) * q - 6, x + math.cos(a) * q + 6, y + math.sin(a) * q + 6], fill=(150, 104, 26, 255))
    out.append(im)
    im, d = sheet(); d.line(bez((640, 1000), (520, 820), (512, 640)), fill=(168, 142, 60, 255), width=12)
    rim = [(512 + math.cos(a) * (430 + 26 * math.sin(a * 23) - (190 * math.exp(-((a + math.pi / 2) / .07) ** 2))), 640 + math.sin(a) * (430 + 22 * math.sin(a * 23) - 190 * math.exp(-((a + math.pi / 2) / .07) ** 2))) for a in np.linspace(-math.pi + .28, -.28, 120)]
    d.polygon([(512, 650), *rim], fill=(206, 176, 82, 250)); [d.line([(512, 645), p_], fill=(178, 148, 62, 255), width=2) for p_ in rim[2:-2:2]]; out.append(im)
    for i, im in enumerate(out):
        a = np.asarray(im.resize((512, 512), Image.LANCZOS)).astype(float); n = nd.gaussian_filter(dice.uniform(-1, 1, (512, 512)), 3) * 130
        a[..., :3] = (a[..., :3] + n[..., None]).clip(0, 255); strip.paste(Image.fromarray(a.astype("uint8")), (i * 512, 0))
    strip.save(OUT / "flowers.png", optimize=True)


GLYPHS = ["o", "e", "9", "a", "8", "i", "ch", "k", "x", "r", "t", "n"]
def glyphs():
    """The commonest letters of the cipher manuscript, after its own hand."""
    strip = Image.new("L", (128 * 12, 128), 0); s = 4
    def arc(x, y, a, b, t0, t1): return [(x + a * math.cos(math.radians(t)), y + b * math.sin(math.radians(t))) for t in np.linspace(t0, t1, 30)]
    shapes = {"o": [arc(64, 82, 17, 19, 0, 360)], "e": [arc(70, 82, 16, 19, -60, -290)], "9": [arc(62, 76, 14, 14, 0, 360), arc(46, 84, 32, 34, -15, 80)], "a": [arc(60, 82, 15, 18, 0, 360), [(76, 64), (76, 92), (84, 100)]],
        "8": [arc(64, 68, 12, 13, 0, 360), arc(62, 91, 14, 12, 0, 360)], "i": [[(58, 64), (64, 74), (64, 96), (72, 101)]], "ch": [arc(52, 84, 13, 17, -60, -290), arc(86, 84, 13, 17, -60, -290), [(50, 66), (88, 66)]],
        "k": [[(46, 101), (46, 30)], [(46, 34), (74, 26)], arc(76, 40, 14, 14, -90, 180), [(74, 26), (74, 101)]], "x": [arc(68, 74, 11, 12, -200, 60), [(74, 84), (48, 108)], [(56, 72), (62, 98), (80, 101)]],
        "r": [[(56, 100), (58, 72)], arc(74, 76, 17, 14, 190, 330)], "t": [[(44, 101), (44, 40)], arc(56, 36, 12, 12, 180, 520), arc(80, 36, 12, 12, 180, 520), [(80, 48), (80, 101)]], "n": [[(48, 66), (54, 98)], [(66, 66), (72, 98)], arc(78, 66, 22, 34, 90, -30)]}
    for i, name in enumerate(GLYPHS):
        q = Image.new("L", (128 * s,) * 2, 0); d = ImageDraw.Draw(q)
        for line in shapes[name]:
            for (x0, y0), (x1, y1) in zip(line, line[1:]):
                for k in np.linspace(0, 1, 2 + int(math.hypot(x1 - x0, y1 - y0) * 1.6)):
                    x, y = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k; d.polygon([((x - 3.6) * s, (y + 2.2) * s), ((x - 2) * s, (y + 3.4) * s), ((x + 3.6) * s, (y - 2.2) * s), ((x + 2) * s, (y - 3.4) * s)], fill=255)
        strip.paste(q.resize((128, 128), Image.LANCZOS), (i * 128, 0))
    white(strip).save(OUT / "glyphs.png", optimize=True)


def counts():
    """How often the twelve commonest letters come, for each hundred. The cipher's from the ZL transliteration at voynich.nu."""
    def fetch(url): return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=60).read()
    def plain(text): return text.split("*** START")[-1].split("*** END")[0].lower()
    book = lambda n: plain(fetch(f"https://www.gutenberg.org/cache/epub/{n}/pg{n}.txt").decode("utf-8", "ignore"))
    latin = re.sub("<[^>]*>", "", fetch("https://www.thelatinlibrary.com/bible/psalms.shtml").decode("latin-1")).lower()
    out = {}
    for name, text in (("Latin", latin), ("English", book(1342)), ("Italian", book(1012)), ("German", book(2229))):
        c = Counter(q for q in text if q.isalpha()); n = sum(c.values()); out[name] = [[q, round(100 * v / n, 1)] for q, v in c.most_common(12)]
    words = []
    for line in fetch("https://www.voynich.nu/data/ZL3b-n.txt").decode("latin-1").split("\n"):
        if line.startswith("<f") and "," in line.split(">")[0]:
            line = re.sub(r"\[([^:\]]*):[^\]]*\]", r"\1", re.sub(r"<[^>]*>|\{[^}]*\}|@\d+;", "", line.split(">", 1)[1])); words += [re.sub("[^a-z]", "", q) for q in re.split(r"[.,\s]+", line)]
    c = Counter()
    for word in words: c.update(word.replace("sh", "S").replace("ch", "C"))
    n = sum(c.values()); names = {"o": "o", "e": "e", "y": "9", "a": "a", "d": "8", "i": "i", "C": "ch", "k": "k", "l": "x", "r": "r", "t": "t", "n": "n"}
    out["The cipher"] = sorted([[names[q], round(100 * c[q] / n, 1)] for q in names], key=lambda q: -q[1])
    (DATA / "rare_counts.json").write_text(json.dumps({"glyphs": GLYPHS, "counts": out, "words": len([q for q in words if q])}, ensure_ascii=False, indent=1) + "\n")


def leaves():
    for name, title in (("gutenberg", "Gutenberg_bible_Old_Testament_Epistle_of_St_Jerome.jpg"), ("folio", "Title_page_William_Shakespeare's_First_Folio_1623.jpg")):
        path = Path("/tmp/lib_rare_" + name)
        if not path.exists(): path.write_bytes(urllib.request.urlopen(urllib.request.Request("https://commons.wikimedia.org/wiki/Special:FilePath/" + title, headers={"User-Agent": "asset-fetch/1.0 (generic client)"}), timeout=90).read())
        image = Image.open(path).convert("RGB"); image.thumbnail((2000, 2048)); image.save(OUT / f"{name}.webp", quality=84, method=6)


if __name__ == "__main__":
    for job in sys.argv[2:] or ["palimpsest", "letter", "seals", "watermarks", "flowers", "glyphs", "counts", "leaves"]: globals()[job]()
