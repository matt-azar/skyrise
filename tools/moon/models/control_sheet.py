"""Labels, lit buttons, dials, screens, papers and spines for the control room and the observatory, on three sheets.

A model script asks for one with `rect(kind, text, width, height)`, sizes in meters, and gets its place on
the sheet. What was asked for is kept in control_sheet.json in that order, so earlier models stay right
when more is added. `write()` draws art/textures/moon_control/panel.png, scope.png, what glows on them, and paper.jpg.
"""
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[3]
LIST = Path(__file__).with_name("control_sheet.json")
OUT = ROOT / "art/textures/moon_control"
WIDE = {"panel": 2048, "scope": 1024, "paper": 2048}
main = "panel" # The one that labels and lights go on: "panel" for the control room, "scope" for the observatory
TALL = 1024
DOTS = {"panel": 1560, "scope": 1480, "paper": 720} # To a meter
SHARP = 3 # Drawn this many times as large, then made small
INK, CREAM, SAGE, DARK, ORANGE = "#23282a", "#eef0ea", "#8fa392", "#2b3531", "#d2571e"

asked = json.loads(LIST.read_text()) if LIST.exists() else []
_places = {}
_lines = {sheet: [0] * wide for sheet, wide in WIDE.items()}


def _place(entry):
    """Puts it as high up as it fits, on the skyline of what is there already."""
    sheet, kind, text, w, h = entry
    w, h = max(4, round(w)), max(4, round(h))
    line = _lines[sheet]
    best = None
    for x in range(0, WIDE[sheet] - w - 1, 2):
        y = max(line[x:x + w + 2])
        if best is None or y < best[0]:
            best = (y, x)
    if best is None or best[0] + h > TALL:
        LIST.write_text(json.dumps(asked))
        raise SystemExit(f"The sheet {sheet} is full: {text}")
    y, x = best
    line[x:x + w + 2] = [y + h + 2] * (w + 2)
    _places[_key(*entry)] = (x, y, w, h)


def _key(sheet, kind, text, w, h):
    return (sheet, kind, text, round(w), round(h))


for _entry in asked:
    _place(_entry)


def rect(kind, text, width, height, sheet="", dots=1.0):
    """Where it is on the sheet: left, top, right and bottom from 0 to 1."""
    sheet = sheet or main
    entry = [sheet, kind, text, round(width * DOTS[sheet] * dots), round(height * DOTS[sheet] * dots)]
    if _key(*entry) not in _places:
        _place(entry)
        asked.append(entry)
    x, y, w, h = _places[_key(*entry)]
    e = .5
    wide = WIDE[sheet]
    return (x + e) / wide, (y + e) / TALL, (x + w - e) / wide, (y + h - e) / TALL


_fonts = {}


def font(name, size):
    size = max(6, round(size))
    if (name, size) not in _fonts:
        _fonts[name, size] = ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)
    return _fonts[name, size]


def fit(pen, text, box, name, color, most=.62, align="mm"):
    """Lines of text as large as the box allows."""
    x0, y0, x1, y1 = box
    lines = text.split("|")
    tall = (y1 - y0) / len(lines)
    size = tall * most * 1.35
    while size > 6 and max(pen.textlength(line, font=font(name, size)) for line in lines) > (x1 - x0) * .9:
        size *= .95
    for i, line in enumerate(lines):
        y = y0 + tall * (i + .5) if len(lines) == 1 else (y0 + y1) / 2 + (i - (len(lines) - 1) / 2) * min(tall, size * 1.05)
        pen.text(((x0 + x1) / 2 if align == "mm" else x0 + (x1 - x0) * .06, y), line, font=font(name, size), fill=color, anchor=align)


# --- What can be drawn. Each gets the picture, the glowing picture, its size and its text.

def label(pic, glow, w, h, text):
    """Engraved black laminate with a pale edge."""
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#1d2122")
    fit(pen, text, (0, 0, w, h), "sign", CREAM)


def plate(pic, glow, w, h, text):
    """Black letters on an aluminum plate."""
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#c3c8c6")
    pen.rectangle((h * .06, h * .06, w - h * .06, h - h * .06), outline="#3a4042", width=max(1, round(h * .03)))
    fit(pen, text, (0, 0, w, h), "sign", INK, .55)


def tape(pic, glow, w, h, text):
    """Embossed tape."""
    color, _, text = text.partition(":")
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), {"o": "#c24a16", "b": "#17191a", "g": "#3f5a49", "r": "#9c2418"}[color])
    fit(pen, " ".join(text), (0, 0, w, h), "sign", "#f4efe6", .5)


def stencil(pic, glow, w, h, text):
    """Printed straight on sage enamel."""
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#8fa392")
    fit(pen, text, (0, 0, w, h), "sign", "#24302a", .6)


def button(pic, glow, w, h, text):
    """A lit push button: its color, whether it is on, and its words."""
    color, on, words = text.split(":")
    on = on == "1"
    base = {"w": (240, 236, 214), "a": (255, 176, 58), "g": (120, 226, 132), "r": (240, 72, 44), "o": (226, 98, 34)}[color]
    dim = tuple(round(c * .46 + 26) for c in base)
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), tuple(round(c * .8) for c in dim))
    pen.rounded_rectangle((w * .04, h * .05, w * .96, h * .95), h * .12, base if on else dim)
    fit(pen, words, (0, h * .06, w, h * .94), "sign", "#221c12", .62 if "|" not in words else .52)
    if on:
        spot = Image.new("L", pic.size)
        ImageDraw.Draw(spot).ellipse((w * -.1, h * -.2, w * 1.1, h * 1.2), 255)
        spot = spot.filter(ImageFilter.GaussianBlur(h * .22))
        glow.paste(Image.composite(pic, Image.new("RGB", pic.size), spot.point(lambda v: v * .62)))


def jewel(pic, glow, w, h, text):
    color, on = text.split(":")
    base = {"a": (255, 160, 40), "g": (90, 230, 110), "r": (240, 50, 26), "w": (244, 240, 220)}[color]
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), tuple(round(c * .3) for c in base))
    for i in range(8):
        a = math.tau * i / 8
        pen.polygon([(w / 2, h / 2), (w / 2 + w * math.cos(a), h / 2 + h * math.sin(a)), (w / 2 + w * math.cos(a + .78), h / 2 + h * math.sin(a + .78))], tuple(round(c * (.42 + .2 * (i % 2))) for c in base))
    pen.ellipse((w * .3, h * .3, w * .7, h * .7), tuple(round(c * (1 if on == "1" else .5)) for c in base))
    if on == "1":
        glow.paste(Image.blend(pic, Image.new("RGB", pic.size, base), .55))


def meter(pic, glow, w, h, text):
    """A dial without its needle: name, unit and the numbers around it."""
    name, unit, numbers = text.split(":")
    numbers = numbers.split(",")
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#f1ecd8")
    hub, r, swing = (w / 2, h * .675), h * .5, .95
    steps = (len(numbers) - 1) * 5
    for i in range(steps + 1):
        a = -swing + 2 * swing * i / steps
        way = (math.sin(a), -math.cos(a))
        long = .085 if i % 5 == 0 else .05
        pen.line([(hub[0] + way[0] * r * k, hub[1] + way[1] * r * k) for k in (.92 - long, .92)], "#b0301c" if i > steps * .8 else INK, max(1, round(h * (.014 if i % 5 == 0 else .008))))
        if i % 5 == 0:
            pen.text((hub[0] + way[0] * r * .72, hub[1] + way[1] * r * .72), numbers[i // 5], font=font("sign", h * .075), fill=INK, anchor="mm")
    pen.arc((hub[0] - r * .92, hub[1] - r * .92, hub[0] + r * .92, hub[1] + r * .92), -90 - math.degrees(swing), -90 + math.degrees(swing), INK, max(1, round(h * .008)))
    pen.text((w / 2, h * .8), name, font=font("sign", h * .085), fill=INK, anchor="mm")
    if unit:
        pen.text((w / 2, h * .89), unit, font=font("sign_light", h * .06), fill=INK, anchor="mm")
    glow.paste(pic.point(lambda v: round(v * .1)))


def needle_meter(pic, glow, w, h, text):
    """The same with a needle, for one that never moves."""
    at, _, rest = text.partition(";")
    meter(pic, glow, w, h, rest)
    a = -.95 + 1.9 * float(at)
    ImageDraw.Draw(pic).line([(w / 2, h * .675), (w / 2 + math.sin(a) * h * .44, h * .675 - math.cos(a) * h * .44)], "#101112", max(1, round(h * .014)))
    ImageDraw.Draw(pic).ellipse((w / 2 - h * .045, h * .63, w / 2 + h * .045, h * .72), "#101112")


def scope(pic, glow, w, h, text):
    """A round tube with a trace on it."""
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#0c1f14")
    line = Image.new("RGB", pic.size)
    ink = ImageDraw.Draw(line)
    for i in range(1, 10):
        for a, b in (((w * i / 10, 0), (w * i / 10, h)), ((0, h * i / 10), (w, h * i / 10))):
            pen.line((a, b), "#1b3d28", max(1, round(w * (.006 if i != 5 else .012))))
    rng = random.Random(text)
    dots = []
    for i in range(241):
        x = i / 240
        y = {"pulse": .56 - .34 * math.exp(-((x * 3 % 1 - .3) / .045) ** 2) + .1 * math.exp(-((x * 3 % 1 - .42) / .06) ** 2), "wave": .5 + .24 * math.sin(x * 19) * math.cos(x * 5.2), "noise": .52 + .02 * rng.gauss(0, 1) - .3 * math.exp(-((x - .62) / .012) ** 2),
             "loop": 0}.get(text, .5)
        dots.append((w * (.08 + .84 * x), h * y) if text != "loop" else (w * (.5 + .34 * math.sin(math.tau * x * 2)), h * (.5 + .34 * math.sin(math.tau * x * 3 + .6))))
    ink.line(dots, (120, 255, 160), max(2, round(w * .02)), "curve")
    glow.paste(Image.blend(line, line.filter(ImageFilter.GaussianBlur(w * .03)), .55).point(lambda v: min(255, round(v * 1.2))))
    pic.paste(Image.composite(line, pic, line.convert("L")))


def counter(pic, glow, w, h, text):
    """Glowing figures behind glass."""
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#140d08")
    line = Image.new("RGB", pic.size)
    fit(ImageDraw.Draw(line), text, (0, 0, w, h), "terminal", (255, 150, 60), .7)
    glow.paste(Image.blend(line, line.filter(ImageFilter.GaussianBlur(h * .07)), .5).point(lambda v: min(255, round(v * 1.5))))
    pic.paste(line, mask=line.convert("L"))


def wheels(pic, glow, w, h, text):
    """Number wheels, white on black."""
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#0b0c0c")
    each = w / len(text)
    for i, letter in enumerate(text):
        pen.rectangle((each * i + each * .06, h * .06, each * (i + 1) - each * .06, h * .94), "#1b1d1d" if i < len(text) - 1 else "#e8e4d6")
        pen.text((each * (i + .5), h / 2), letter, font=font("sign", h * .72), fill="#f2efe4" if i < len(text) - 1 else "#b0301c", anchor="mm")


def grille(pic, glow, w, h, text):
    """Punched steel over cloth."""
    back, _, step = text.partition(":")
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), back)
    n = float(step or 12)
    d = w / n
    for j in range(int(h / d * 1.16) + 2):
        for i in range(int(n) + 2):
            x, y = (i + (j % 2) / 2) * d, (j + .5) * d * .866
            pen.ellipse((x - d * .3, y - d * .3, x + d * .3, y + d * .3), "#111415")


def jacks(pic, glow, w, h, text):
    """Rows of sockets with a strip of paper over each."""
    rows, across = map(int, text.split("x"))
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#212627")
    rng = random.Random(5)
    for j in range(rows):
        y = h * (j + .5) / rows
        t = h / rows
        pen.rectangle((w * .01, y - t * .42, w * .99, y - t * .16), "#dcd6c2")
        for i in range(across):
            x = w * (i + .5) / across
            r = min(t * .24, w / across * .3)
            pen.ellipse((x - r, y + t * .14 - r, x + r, y + t * .14 + r), "#a9aeac")
            pen.ellipse((x - r * .55, y + t * .14 - r * .55, x + r * .55, y + t * .14 + r * .55), "#050606")
            pen.text((x, y - t * .29), f"{rng.choice('ABCDEF')}{j * across + i + 1}", font=font("sign_light", t * .2), fill=INK, anchor="mm")


def dial(pic, glow, w, h, text):
    """A telephone's finger wheel."""
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#1b1d1e")
    pen.ellipse((w * .02, h * .02, w * .98, h * .98), "#2a2d2e")
    for i in range(10):
        a = math.radians(-60 - i * 29)
        x, y = w / 2 + w * .36 * math.cos(a), h / 2 + h * .36 * math.sin(a)
        pen.ellipse((x - w * .075, y - h * .075, x + w * .075, y + h * .075), "#ece7d8")
        pen.text((x, y), str((i + 1) % 10), font=font("sign", h * .1), fill=INK, anchor="mm")
    pen.ellipse((w * .32, h * .32, w * .68, h * .68), "#ece7d8")
    fit(pen, text, (w * .32, h * .36, w * .68, h * .64), "sign", INK, .5)


def circle(pic, glow, w, h, text):
    """A setting circle, cut in degrees or hours: how far around, how many marks, and a number at each tenth."""
    most, marks, each = map(int, text.split(":"))
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#c9cdca")
    for i in range(marks):
        a = math.tau * i / marks
        way = (math.sin(a), -math.cos(a))
        big = i % each == 0
        pen.line([(w / 2 + way[0] * w * k, h / 2 + way[1] * h * k) for k in ((.40 if big else .44), .49)], INK, max(1, round(w * (.006 if big else .003))))
        if big:
            pen.text((w / 2 + way[0] * w * .36, h / 2 + way[1] * h * .36), str(round(most * i / marks)), font=font("sign", h * .045), fill=INK, anchor="mm")


def clock(pic, glow, w, h, text):
    """A clock's face without hands."""
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#f3f1e6")
    for i in range(60):
        a = math.tau * i / 60
        way = (math.sin(a), -math.cos(a))
        pen.line([(w / 2 + way[0] * w * k, h / 2 + way[1] * h * k) for k in ((.435 if i % 5 else .41), .47)], INK, max(1, round(w * (.007 if i % 5 else .016))))
        if i % 5 == 0:
            pen.text((w / 2 + way[0] * w * .34, h / 2 + way[1] * h * .34), str(i // 5 or 12), font=font("sign", h * .105), fill=INK, anchor="mm")
    if text:
        pen.text((w / 2, h * .67), text, font=font("sign_light", h * .045), fill=INK, anchor="mm")
    glow.paste(pic.point(lambda v: round(v * .12)))


def keys(pic, glow, w, h, text):
    """One key's letter."""
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#e4e5dc")
    pen.text((w / 2, h / 2), text, font=font("sign", h * .75), fill=INK, anchor="mm")


def plates(pic, glow, w, h, text):
    """A photographic plate on a light box: the sky in negative."""
    rng = random.Random(text)
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#cfd2c8")
    for i in range(240):
        x, y, r = rng.random() * w, rng.random() * h, w * .0035 * rng.expovariate(1)
        pen.ellipse((x - r, y - r, x + r, y + r), "#20242a")
    pen.text((w * .05, h * .95), text, font=font("hand", h * .07), fill="#20242a", anchor="lb")
    glow.paste(pic.point(lambda v: round(v * .8)))


def reel(pic, glow, w, h, text):
    """The face of a tape reel: `text` is how much tape is on it."""
    full = float(text)
    pen = ImageDraw.Draw(pic)
    pen.rectangle((0, 0, w, h), "#cfd3cf")
    pen.ellipse((0, 0, w, h), "#cfd3cf", "#6d7371", max(1, round(w * .01)))
    r = w / 2 * full
    for i in range(3):
        a = math.degrees(math.tau * i / 3)
        pen.pieslice((w * .06, h * .06, w * .94, h * .94), a, a + 74, "#5f6664")
        pen.pieslice((w / 2 - r, h / 2 - r, w / 2 + r, h / 2 + r), a, a + 74, "#38261d")
    for i in range(3):
        a = math.radians(120 * i + 97)
        pen.line([(w / 2, h / 2), (w / 2 + w * .47 * math.cos(a), h / 2 + h * .47 * math.sin(a))], "#cfd3cf", round(w * .05))
    pen.ellipse((w * .3, h * .3, w * .7, h * .7), "#cfd3cf", "#6d7371", max(1, round(w * .008)))
    pen.ellipse((w * .4, h * .4, w * .6, h * .6), "#d2571e", "#6d2a10", max(1, round(w * .008)))
    pen.ellipse((w * .465, h * .465, w * .535, h * .535), "#1a1c1c")


# --- Paper

def _sheet(pic, w, h, color="#e9e2cd"):
    pic.paste(Image.new("RGB", pic.size, color))
    return ImageDraw.Draw(pic)


def form(pic, glow, w, h, text):
    """A printed form filled in by hand: title and lines."""
    title, *lines = text.split("|")
    pen = _sheet(pic, w, h)
    fit(pen, title, (w * .05, h * .03, w * .95, h * .12), "sign", INK, .6)
    pen.line((w * .06, h * .125, w * .94, h * .125), ORANGE, max(1, round(h * .006)))
    tall = .84 / max(len(lines), 9)
    for i in range(max(len(lines), 9)):
        y = h * (.14 + tall * (i + 1))
        pen.line((w * .06, y, w * .94, y), "#a8b3a8", max(1, round(h * .002)))
        if i < len(lines):
            name, size = ("typed", h * tall * .6) if lines[i][:1] == "*" else ("hand", h * tall * .95)
            while pen.textlength(lines[i], font=font(name, size)) > w * .84:
                size *= .95
            pen.text((w * .08, y - h * .006), lines[i].lstrip("*"), font=font(name, size), fill="#25356b", anchor="lb")


def typed(pic, glow, w, h, text):
    title, *lines = text.split("|")
    pen = _sheet(pic, w, h)
    pen.text((w * .1, h * .07), title, font=font("typed", h * .032), fill=INK, anchor="lm")
    for i, line in enumerate(lines):
        pen.text((w * .1, h * (.14 + .04 * i)), line, font=font("typed", h * .024), fill="#33383a", anchor="lm")


def printout(pic, glow, w, h, text):
    """Wide paper with green bars and holes along both sides."""
    pen = _sheet(pic, w, h, "#ece8d8")
    rows = 24
    rng = random.Random(text)
    for i in range(rows):
        if i % 4 < 2:
            pen.rectangle((w * .06, h * i / rows, w * .94, h * (i + 1) / rows), "#cfdcc9")
    for i in range(rows * 2):
        y = h * (i + .5) / rows / 2
        if rng.random() < .82:
            line = " ".join("%0*d" % (n, rng.randrange(10 ** n)) for n in (4, 6, 6, 3, 6, 4, 6)[:rng.randint(3, 7)])
            pen.text((w * .09, y), line, font=font("typed", h / rows / 2 * .8), fill="#3a3e40", anchor="lm")
    for i in range(rows):
        for x in (.03, .97):
            pen.ellipse((w * x - w * .008, h * (i + .5) / rows - w * .008, w * x + w * .008, h * (i + .5) / rows + w * .008), "#7c7a70")


def strip(pic, glow, w, h, text):
    """Chart recorder paper with ink traces along it."""
    pen = _sheet(pic, w, h, "#efe9d6")
    for i in range(1, 20):
        pen.line((w * i / 20, 0, w * i / 20, h), "#c9b79a" if i % 5 else "#a88f68", max(1, round(w * .003)))
    for i in range(1, int(h / w * 20)):
        pen.line((0, w * i / 20, w, w * i / 20), "#d3c5ab", max(1, round(w * .002)))
    rng = random.Random(text)
    for base, color in ((.3, "#2a3f8a"), (.68, "#a3281c")):
        x, dots = 0.0, []
        for i in range(300):
            x = x * .8 + rng.gauss(0, .012)
            dots.append((w * (base + x + (.12 * math.exp(-((i - 170) / 9) ** 2) if color[1] == "a" else 0)), h * i / 299))
        pen.line(dots, color, max(1, round(w * .005)))


def spine(pic, glow, w, h, text):
    """A book's back, lying on its side on the sheet or upright: color, then words."""
    color, _, words = text.partition(":")
    wide = Image.new("RGB", (round(h), round(w)), color)
    pen = ImageDraw.Draw(wide)
    ink = "#e2c98c" if sum(ImageColor(color)) < 380 else INK
    for x in (.05, .9, .93):
        pen.line((h * x, 0, h * x, w), ink, max(1, round(h * .006)))
    fit(pen, words, (h * .08, w * .08, h * .88, w * .92), "serif_bold", ink, .5)
    pic.paste(wide.rotate(-90, expand=True).resize((round(w), round(h))))


def binder(pic, glow, w, h, text):
    """A ring binder's back with a paper label and a finger hole."""
    color, _, words = text.partition(":")
    pen = _sheet(pic, w, h, color)
    pen.rectangle((w * .14, h * .12, w * .86, h * .56), "#ece5d0", "#7d776a", max(1, round(w * .02)))
    fit(pen, words, (w * .14, h * .12, w * .86, h * .56), "sign", INK, .5)
    pen.ellipse((w * .28, h * .74, w * .72, h * .74 + w * .44), "#b9bdba")
    pen.ellipse((w * .36, h * .74 + w * .08, w * .64, h * .74 + w * .36), "#0d0f0f")


def ImageColor(hexed):
    return tuple(int(hexed[i:i + 2], 16) for i in (1, 3, 5))


def picture(pic, glow, w, h, text):
    """Part of a picture the station has: file, then left, top, right and bottom from 0 to 1."""
    path, *box = text.split(":")
    im = Image.open(ROOT / path).convert("RGB")
    if box:
        l, t, r, b = map(float, box)
        im = im.crop((l * im.width, t * im.height, r * im.width, b * im.height))
    pic.paste(im.resize((round(w), round(h)), Image.LANCZOS))


def plain(pic, glow, w, h, text):
    pic.paste(Image.new("RGB", pic.size, text))


def write():
    """Draws the sheets."""
    LIST.write_text("[\n" + ",\n".join(" " + json.dumps(e) for e in asked) + "\n]\n")
    for sheet in WIDE:
        whole, shine = Image.new("RGB", (WIDE[sheet], TALL), "#808080"), Image.new("RGB", (WIDE[sheet], TALL))
        for entry in asked:
            if entry[0] != sheet:
                continue
            x, y, w, h = _places[_key(*entry)]
            big = (w * SHARP, h * SHARP)
            pic, glow = Image.new("RGB", big), Image.new("RGB", big)
            globals()[entry[1]](pic, glow, *big, entry[2])
            for target, part in ((whole, pic), (shine, glow)):
                small = part.resize((w, h), Image.LANCZOS)
                target.paste(small.resize((w + 2, h + 2)), (x - 1, y - 1)) # Its edge runs on a little, so nothing else bleeds in.
                target.paste(small, (x, y))
        if sheet != "paper":
            whole.save(OUT / f"{sheet}.png", optimize=True)
            shine.resize((WIDE[sheet] // 2, TALL // 2), Image.LANCZOS).save(OUT / f"{sheet}_glow.png", optimize=True)
        else:
            whole.save(OUT / "paper.jpg", quality=88)
        print(sheet, "is filled to", round(100 * sum(_lines[sheet]) / TALL / WIDE[sheet]), "%")


if __name__ == "__main__":
    write()
