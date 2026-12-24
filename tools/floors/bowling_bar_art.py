"""Draws the bar's bottle labels and bends its neon.

  python3 tools/floors/bowling_bar_art.py

Labels go to art/textures/bowling/bar_labels.png, four across and four down. Neon letters are the middle lines of
the letters in art/fonts, written as tube paths to data/bowling_neon.json with a soft glow picture for the wall behind.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter1d

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "textures" / "bowling"
WIDE, TALL = 256, 320


def font(name, size):
    return ImageFont.truetype(str(ROOT / "art" / "fonts" / f"{name}.ttf"), size)


def fitted(draw, words, name, size, wide):
    while size > 8 and draw.textlength(words, font=font(name, size)) > wide:
        size -= 1
    return font(name, size)


def star(draw, x, y, r, ink, points=8, thin=0.28):
    spots = []
    for i in range(points * 2):
        far = r if i % 2 == 0 else r * thin
        if i % 4 == 2:
            far = r * 0.62
        angle = math.pi * i / points
        spots.append((x + math.sin(angle) * far, y - math.cos(angle) * far))
    draw.polygon(spots, fill=ink)


def emblem(draw, kind, x, y, r, ink, paper):
    if kind == "star":
        star(draw, x, y, r, ink)
    elif kind == "gate":
        for i in range(-2, 3):
            draw.rectangle((x + i * r * .4 - 3, y - r * (.9 - .15 * abs(i)), x + i * r * .4 + 3, y + r * .7), fill=ink)
        draw.rectangle((x - r, y - r * .1, x + r, y + r * .06), fill=ink)
    elif kind == "lantern":
        draw.ellipse((x - r * .55, y - r * .6, x + r * .55, y + r * .7), fill=ink)
        draw.rectangle((x - r * .25, y - r, x + r * .25, y - r * .5), fill=ink)
        draw.ellipse((x - r * .22, y - r * .2, x + r * .22, y + r * .4), fill=paper)
    elif kind == "moon":
        draw.ellipse((x - r, y - r, x + r, y + r), fill=ink)
        draw.ellipse((x - r * .45, y - r * 1.15, x + r * 1.45, y + r * .75), fill=paper)
    elif kind == "sun":
        for i in range(16):
            a = math.pi * i / 8
            draw.line((x, y, x + math.cos(a) * r, y + math.sin(a) * r), fill=ink, width=5)
        draw.ellipse((x - r * .55, y - r * .55, x + r * .55, y + r * .55), fill=ink)
    elif kind == "waves":
        for row in range(3):
            draw.line([(x - r + i * r / 10, y - r * .5 + row * r * .5 + math.sin(i * .95) * r * .14) for i in range(21)], fill=ink, width=6)
    elif kind == "rose":
        for i in range(7):
            a = math.tau * i / 7
            draw.ellipse((x + math.cos(a) * r * .5 - r * .4, y + math.sin(a) * r * .5 - r * .4, x + math.cos(a) * r * .5 + r * .4, y + math.sin(a) * r * .5 + r * .4), fill=ink)
        draw.ellipse((x - r * .3, y - r * .3, x + r * .3, y + r * .3), fill=paper)
    elif kind == "pin":
        draw.ellipse((x - r * .2, y - r, x + r * .2, y - r * .58), fill=ink)
        draw.polygon([(x - r * .11, y - r * .7), (x + r * .11, y - r * .7), (x + r * .34, y + r * .25), (x + r * .2, y + r), (x - r * .2, y + r), (x - r * .34, y + r * .25)], fill=ink)
        draw.line((x - r * .17, y - r * .42, x + r * .17, y - r * .42), fill=paper, width=4)
    elif kind == "boomerang":
        draw.polygon([(x - r, y + r * .5), (x, y - r * .7), (x + r, y + r * .5), (x + r * .62, y + r * .6), (x, y - r * .08), (x - r * .62, y + r * .6)], fill=ink)
    elif kind == "eleven":
        face = font("bold", int(r * 2.6))
        draw.text((x, y), "11", font=face, fill=ink, anchor="mm")
    elif kind == "anchor":
        draw.line((x, y - r * .7, x, y + r * .8), fill=ink, width=8)
        draw.line((x - r * .4, y - r * .4, x + r * .4, y - r * .4), fill=ink, width=7)
        draw.arc((x - r * .75, y - r * .6, x + r * .75, y + r * .85), 15, 165, fill=ink, width=8)
        draw.ellipse((x - r * .18, y - r, x + r * .18, y - r * .64), outline=ink, width=6)


# Name, font, kind, small print, emblem, paper, ink, accent.
LABELS = [
    ("Tollgate", "serif_bold", "DRY GIN", "Paid in full since 1911", "gate", "#e8e4d2", "#1f4a3c", "#a8392c"),
    ("Old Exchange", "masthead", "STRAIGHT RYE", "Four years in the wood", "star", "#d9b98a", "#2c1a10", "#8a2a1c"),
    ("Lantern Bay", "script", "GOLD RUM", "Keep one lit", "lantern", "#f0dfb4", "#5a2a12", "#c4702a"),
    ("Vespertine", "deco", "SWEET VERMOUTH", "For the end of the day", "moon", "#3a1014", "#e8cf9a", "#c89048"),
    ("Canto", "round", "ORANGE LIQUEUR", "Forty peels to the bottle", "sun", "#f3e6c4", "#c4561a", "#2c2a28"),
    ("Night Swim", "script", "BLUE CURACAO", "Serve before the lights come on", "waves", "#dfe9ea", "#14408c", "#1a2440"),
    ("Rosella", "script", "GRENADINE", "Contains no spirits", "rose", "#f6e3dc", "#b01c34", "#3a1a1c"),
    ("LEMON", "hand", "today's", "", "", "#efe6c8", "#26304a", "#26304a"),
    ("Grey Margin", "serif_bold", "BLENDED SCOTCH", "Bottled where it was left", "star", "#cfcabc", "#2a2c30", "#7a5a2a"),
    ("Hotel Orchid", "deco", "CREME DE VIOLETTE", "By appointment", "rose", "#e9e0ee", "#54307c", "#8a5aa8"),
    ("Sunday Best", "script", "FINE BRANDY", "Do not hurry", "sun", "#f0e2c0", "#6a2814", "#a8742c"),
    ("No. 11", "bold", "BITTER AMARO", "Good for what it is", "eleven", "#1d6b6e", "#efe2c6", "#d9a030"),
    ("Eleventh Frame", "script", "LAGER BEER", "Brewed for the house", "pin", "#efe2c6", "#1d6b6e", "#d4622a"),
    ("Harbor Grey", "sign", "VODKA", "Tastes of nothing at all", "anchor", "#dfe5e6", "#2a3c4a", "#5a7a8a"),
    ("Dos Faroles", "round", "TEQUILA", "Two lamps, one road", "lantern", "#efe0b0", "#2c5a3a", "#c4562a"),
    ("Pell Reserve", "serif_bold", "BOURBON WHISKEY", "Not for pouring. P.", "pin", "#1c1a18", "#d8b46a", "#b08a3c"),
]


def labels():
    sheet = Image.new("RGB", (WIDE * 4, TALL * 4))
    for i, (name, face, kind, small, mark, paper, ink, accent) in enumerate(LABELS):
        one = Image.new("RGB", (WIDE * 2, TALL * 2), paper)
        d = ImageDraw.Draw(one)
        w, h = one.size
        if mark == "": # Tape with handwriting.
            d.text((w / 2, h * .42), name, font=fitted(d, name, face, 190, w - 60), fill=ink, anchor="mm")
            d.text((w / 2, h * .66), kind, font=font(face, 90), fill=ink, anchor="mm")
        else:
            d.rectangle((14, 14, w - 15, h - 15), outline=accent, width=6)
            d.rectangle((26, 26, w - 27, h - 27), outline=ink, width=2)
            emblem(d, mark, w / 2, h * .25, 88, accent, paper)
            d.text((w / 2, h * .55), name, font=fitted(d, name, face, 150, w - 70), fill=ink, anchor="mm")
            d.rectangle((14, h * .685, w - 15, h * .8), fill=accent)
            d.text((w / 2, h * .743), kind, font=fitted(d, kind, "sign", 54, w - 80), fill=paper, anchor="mm")
            d.text((w / 2, h * .885), small, font=fitted(d, small, "serif", 34, w - 70), fill=ink, anchor="mm")
        sheet.paste(one.resize((WIDE, TALL), Image.LANCZOS), (i % 4 * WIDE, i // 4 * TALL))
    sheet.quantize(160, dither=Image.Dither.NONE).save(OUT / "bar_labels.png", optimize=True)


def thin(ink):
    """Zhang and Suen's thinning: wears strokes down to a line one dot wide."""
    a = np.pad(ink.astype(np.uint8), 1)
    changed = True
    while changed:
        changed = False
        for step in (0, 1):
            p = [np.roll(a, s, (0, 1)) for s in ((1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1), (0, 1), (1, 1))]
            around = sum(p)
            turns = sum((p[i] == 0) & (p[(i + 1) % 8] == 1) for i in range(8))
            if step == 0:
                sides = (p[0] * p[2] * p[4] == 0) & (p[2] * p[4] * p[6] == 0)
            else:
                sides = (p[0] * p[2] * p[6] == 0) & (p[0] * p[4] * p[6] == 0)
            gone = (a == 1) & (around >= 2) & (around <= 6) & (turns == 1) & sides
            if gone.any():
                a[gone] = 0
                changed = True
    return a[1:-1, 1:-1]


def trace(line, spur):
    """Follows the thinned line from crossing to crossing. Drops stubs shorter than `spur` dots."""
    dots = {(int(x), int(y)) for y, x in zip(*np.nonzero(line))}

    def near(p):
        straight = [q for q in ((p[0] + 1, p[1]), (p[0] - 1, p[1]), (p[0], p[1] + 1), (p[0], p[1] - 1)) if q in dots]
        slant = []
        for dx in (-1, 1):
            for dy in (-1, 1):
                q = (p[0] + dx, p[1] + dy)
                if q in dots and (p[0] + dx, p[1]) not in dots and (p[0], p[1] + dy) not in dots:
                    slant.append(q)
        return straight + slant

    paths = []
    for _ in range(3): # Dropping stubs joins the lines they stood on, so trace again.
        links = {p: near(p) for p in dots}
        ends = [p for p in dots if len(links[p]) != 2]
        paths, seen = [], set()
        for start in ends + sorted(dots):
            for step in links[start]:
                if (start, step) in seen or (start not in ends and any(start in q for q in paths)):
                    continue
                path = [start, step]
                seen |= {(start, step), (step, start)}
                while len(links[path[-1]]) == 2 and path[-1] != start:
                    onward = [q for q in links[path[-1]] if q != path[-2]]
                    if not onward:
                        break
                    seen |= {(path[-1], onward[0]), (onward[0], path[-1])}
                    path.append(onward[0])
                paths.append(path)
        stubs = [q for q in paths if len(q) < spur and (len(links[q[0]]) == 1) != (len(links[q[-1]]) == 1)]
        if not stubs:
            break
        for stub in stubs:
            for p in stub:
                if len(links[p]) <= 2:
                    dots.discard(p)
    return [q for q in paths if len(q) > 3]


def simple(points, slack):
    if len(points) < 3:
        return points
    a, b = points[0], points[-1]
    along = b - a
    if np.hypot(*along) < 1e-9:
        away = np.hypot(*(points - a).T)
    else:
        away = np.abs(along[0] * (points[:, 1] - a[1]) - along[1] * (points[:, 0] - a[0])) / np.hypot(*along)
    i = int(np.argmax(away))
    if away[i] < slack:
        return np.array([a, b])
    return np.vstack([simple(points[: i + 1], slack)[:-1], simple(points[i:], slack)])


def neon(words, face, height, slack=0.0012, spur=22, track=0):
    """Tube paths for each letter in meters, its middle at the origin. `height` is the type size in meters."""
    size = 300
    type_ = font(face, size)
    wide = int(type_.getlength(words) + track * len(words)) + 200
    scale = height / size
    letters, x = [], 100.0
    for i, letter in enumerate(words):
        if letter != " ":
            ink = Image.new("L", (wide, size * 2))
            ImageDraw.Draw(ink).text((x, size * 1.4), letter, font=type_, fill=255, anchor="ls")
            tubes = []
            for path in trace(thin(np.array(ink) > 127), spur):
                p = np.array(path, float)
                closed = path[0] == path[-1]
                if len(p) > 12:
                    p = gaussian_filter1d(p, 4, axis=0, mode="wrap" if closed else "nearest")
                    if closed:
                        p[-1] = p[0]
                p = np.column_stack([(p[:, 0] - wide / 2) * scale, (size * 1.05 - p[:, 1]) * scale])
                tubes.append([[round(float(c), 4) for c in q] for q in simple(p, slack)])
            letters.append({"letter": letter, "tubes": tubes})
        x += type_.getlength(words[: i + 1]) - type_.getlength(words[:i]) + track
    return letters


def halo(name, size, groups):
    """A blurred picture of the tubes in their colors, for the light they throw on the panel behind them."""
    dots = 256 / size[0]
    glow = np.zeros((round(size[1] * dots), 256, 3))
    for tint, lines in groups:
        big = Image.new("L", (glow.shape[1], glow.shape[0]))
        d = ImageDraw.Draw(big)
        for line in lines:
            d.line([((x + size[0] / 2) * dots, (size[1] - y) * dots) for x, y in line], fill=255, width=3)
        near = np.array(big.filter(ImageFilter.GaussianBlur(4)), float) / 150
        far = np.array(big.filter(ImageFilter.GaussianBlur(14)), float) / 60
        color = np.array([int(tint[k:k + 2], 16) for k in (1, 3, 5)]) / 255
        glow += (near * 0.55 + far * 0.35)[:, :, None] * color
    Image.fromarray(np.uint8(np.clip(glow, 0, 1) * 255)).save(OUT / f"bar_glow_{name}.png", optimize=True)


def centred(letters, x, y):
    spots = np.array([p for q in letters for t in q["tubes"] for p in t])
    dx, dy = np.array([x, y]) - (spots.min(0) + spots.max(0)) / 2
    return [{"letter": q["letter"], "tubes": [[[round(a + dx, 4), round(b + dy, 4)] for a, b in t] for t in q["tubes"]]} for q in letters]


def pin(x, y, tall):
    half = [(.13, -.5), (.17, -.36), (.185, -.2), (.165, -.04), (.115, .12), (.075, .23), (.08, .31), (.1, .39), (.085, .465), (.04, .5)]
    line = [(x + a * tall, y + b * tall) for a, b in half] + [(x - a * tall, y + b * tall) for a, b in half[::-1]]
    return line + line[:1]


def burst(x, y, near, far):
    rays = []
    for i in range(16):
        a = math.tau * i / 16
        out = near + (far - near) * (1 if i % 4 == 0 else .72 if i % 2 == 0 else .45)
        rays.append([(x + math.cos(a) * near, y + math.sin(a) * near), (x + math.cos(a) * out, y + math.sin(a) * out)])
    return rays


TANGERINE, TEAL, CREAM, OLIVE = "#ff6a2c", "#4fe0d8", "#ffc070", "#9be04a"


def signs():
    """Each sign is a list of circuits. The words are given letter by letter, so one can go wrong alone."""
    the = centred(neon("The", "script", 0.3), -0.86, 1.1)
    words = centred(neon("Eleventh Frame", "script", 0.4), -0.27, 0.6)
    lounge = centred(neon("The Lounge", "neon", 0.27, slack=0.0008, spur=8), -0.22, 0.4)
    olive = [(0.958 + 0.024 * math.cos(math.tau * i / 14), 0.555 + 0.021 * math.sin(math.tau * i / 14)) for i in range(15)]
    signs_ = {
        "frame": [(TANGERINE, 0.0115, 0, [q["tubes"] for q in words]), (TEAL, 0.0085, 0, [q["tubes"] for q in the]),
                  (CREAM, 0.0105, 0, [[pin(1.38, 0.86, 0.42)]]), (TANGERINE, 0.006, 0, [[[(1.324, 0.985), (1.436, 0.985)], [(1.322, 0.962), (1.438, 0.962)]]]),
                  (CREAM, 0.0075, 0, [burst(-1.42, 1.08, 0.045, 0.2)]), (TEAL, 0.0075, 0, [[[(-1.5, 0.21), (0.95, 0.21)], [(-1.3, 0.165), (0.8, 0.165)]]])],
        "lounge": [(TANGERINE, 0.0042, -0.006, [q["tubes"] for q in lounge]), (OLIVE, 0.0065, 0.01, [[olive]]),
                   (TEAL, 0.0075, 0, [[[(0.80, 0.63), (1.10, 0.63), (0.95, 0.42), (0.80, 0.63)], [(0.95, 0.42), (0.95, 0.19)], [(0.865, 0.18), (1.035, 0.18)]]]),
                   (TEAL, 0.004, 0, [[[(0.845, 0.585), (1.055, 0.585)]]]), (CREAM, 0.0045, 0, [[[(0.92, 0.53), (1.06, 0.69)]]]), (TEAL, 0.005, 0, [[[(-1.08, 0.2), (0.66, 0.2)]]])],
    }
    sizes = {"frame": (3.6, 1.4), "lounge": (2.4, 0.8), "billiards": (2.0, 0.62), "cocktails": (1.7, 0.72), "dancing": (1.7, 0.42)}
    word = lambda text, face, high, x, y, **more: [q["tubes"] for q in centred(neon(text, face, high, **more), x, y)]
    signs_["billiards"] = [(TEAL, 0.0085, 0, word("Billiards", "script", 0.36, -0.16, 0.32)), (CREAM, 0.007, 0, [[[(0.76 + 0.13 * math.cos(math.tau * i / 24), 0.31 + 0.13 * math.sin(math.tau * i / 24)) for i in range(25)]]]),
                           (TANGERINE, 0.0065, 0, word("8", "sign", 0.17, 0.76, 0.31))]
    signs_["cocktails"] = [(TANGERINE, 0.0075, 0, word("Cocktails", "script", 0.29, -0.2, 0.4)), (TEAL, 0.007, 0, [[[(0.64, 0.14), (0.64, 0.58)], [(0.52, 0.45), (0.64, 0.59), (0.76, 0.45)]]]), (CREAM, 0.005, 0, [[[(-0.72, 0.13), (0.42, 0.13)]]])]
    signs_["dancing"] = [(CREAM, 0.0075, 0, word("Dancing", "script", 0.29, 0, 0.21)), (TANGERINE, 0.0055, 0, [burst(-0.69, 0.21, 0.03, 0.13), burst(0.69, 0.21, 0.03, 0.13)])]
    lines = []
    for name, circuits in signs_.items():
        rows = []
        for tint, thick, out, letters in circuits:
            rounded = [[[[round(c, 4) for c in p] for p in t] for t in q] for q in letters]
            rows.append(f'    {{"tint": "{tint}", "thick": {thick}, "out": {out}, "letters": [\n' + ",\n".join("      " + json.dumps(q, separators=(",", ":")) for q in rounded) + "\n    ]}")
        lines.append(f'  "{name}": [\n' + ",\n".join(rows) + "\n  ]")
        halo(name, sizes[name], [(tint, [t for q in letters for t in q]) for tint, _, _, letters in circuits])
    (ROOT / "data" / "bowling_neon.json").write_text("{\n" + ",\n".join(lines) + "\n}\n")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    labels()
    signs()
