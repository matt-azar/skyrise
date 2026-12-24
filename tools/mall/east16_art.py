#!/usr/bin/env python3
"""Paints the picture sheets of the bookshop, the clock shop and the pet shop on level 16.

  tools/mall/east16_art.py    Writes art/textures/mall_east16/*.webp and data/mall_east16_sheets.json

Each sheet is 1024 square. The JSON file says where each picture is, as [left, top, width, height] from 0 to 1.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import json, math, random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/mall_east16"
S = 3  # Painted large, then shrunk.
PLUM, MAUVE, CORAL, CREAM, TEAL, PINK, AMBER, CYAN, DARK, PAPER = "#4a2246", "#6a3a62", "#eaa888", "#e2bda4", "#1f8a86", "#d86c9c", "#f0b040", "#58e0d8", "#1d1f24", "#f4ead8"
sheets = {}


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), int(size * S))


class Cell:
    """One picture. Sizes are in finished pixels."""
    def __init__(self, w, h, back=None):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w * S, h * S), back or (0, 0, 0, 0)); self.d = ImageDraw.Draw(self.im)
    def box(self, x, y, w, h, c, r=0): self.d.rounded_rectangle([x * S, y * S, (x + w) * S - 1, (y + h) * S - 1], r * S, fill=c)
    def dot(self, x, y, rx, c, ry=None, line=None, wide=0):
        ry = ry or rx; self.d.ellipse([(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S], fill=c, outline=line, width=int(wide * S))
    def poly(self, pts, c): self.d.polygon([(x * S, y * S) for x, y in pts], fill=c)
    def line(self, pts, c, wide): self.d.line([(x * S, y * S) for x, y in pts], fill=c, width=max(1, int(wide * S)), joint="curve")
    def arc(self, x, y, r, a, b, c, wide): self.d.arc([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], a, b, fill=c, width=int(wide * S))
    def text(self, x, y, words, name, size, c, anchor="mm", fit=0, spacing=1.05):
        lines = words.split("\n")
        while fit and max(self.d.textlength(l, font=font(name, size)) for l in lines) > fit * S: size *= .96
        f = font(name, size); step = size * spacing
        top = y - step * (len(lines) - 1) / 2 if anchor[1] == "m" else y
        for i, l in enumerate(lines): self.d.text((x * S, (top + i * step) * S), l, font=f, fill=c, anchor=anchor)
    def done(self): return self.im.resize((self.w, self.h), Image.LANCZOS)


def pack(name, cells):
    """Lays cells in rows, tallest first."""
    sheet = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0)); x = y = row = 0; places = {}
    for key, cell in sorted(cells.items(), key=lambda q: (-q[1].h, -q[1].w)):
        if x + cell.w > 1024: x, y, row = 0, y + row + 2, 0
        assert y + cell.h <= 1024, (name, key, y, cell.h)
        sheet.paste(cell.done(), (x, y)); places[key] = [round(v / 1024, 5) for v in (x + .5, y + .5, cell.w - 1, cell.h - 1)]
        x += cell.w + 2; row = max(row, cell.h)
    OUT.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT / f"{name}.webp", quality=88, method=6)
    sheets[name] = places; print(name, "used to", y + row)


def shapes(c, seed, colors, count=9, low=4, high=13):
    r = random.Random(seed)
    for _ in range(count):
        x, y, s, k = r.uniform(0, c.w), r.uniform(0, c.h), r.uniform(low, high), r.choice(colors)
        kind = r.randrange(4)
        if kind == 0: c.dot(x, y, s, k)
        elif kind == 1: c.poly([(x, y - s), (x + s, y + s), (x - s, y + s)], k)
        elif kind == 2: c.line([(x + i * s * .7, y + (s * .5 if i % 2 else 0)) for i in range(5)], k, 2.5)
        else: c.arc(x, y, s, 0, 200, k, 3)


P = (338, 500)


def poster(back): return Cell(*P, back)


def paw(c, x, y, s, k, toes=4, long=1.0):
    c.dot(x, y + s * .35, s * .62, k, s * .5)
    for i in range(toes):
        a = math.radians(-150 + 120 * i / max(1, toes - 1)); c.dot(x + math.cos(a) * s * .85, y + s * .25 + math.sin(a) * s * long, s * .24, k, s * .3 * long)


def books():
    out = {}
    c = out["read"] = poster(PLUM)
    c.poly([(169, 60), (20, 400), (318, 400)], "#7a4470"); c.poly([(169, 60), (70, 400), (268, 400)], "#a8688a")
    c.poly([(140, 40), (198, 40), (222, 92), (116, 92)], AMBER); c.line([(169, 0), (169, 40)], DARK, 4)
    c.dot(169, 404, 150, DARK, 20)
    c.box(96, 268, 146, 110, TEAL, 18); c.box(80, 300, 34, 92, "#17706d", 12); c.box(224, 300, 34, 92, "#17706d", 12); c.box(110, 340, 118, 46, "#28a09b", 8)
    c.poly([(169, 330), (128, 318), (128, 342), (169, 352), (210, 342), (210, 318)], PAPER); c.line([(169, 330), (169, 352)], PLUM, 1.5)
    c.text(169, 445, "READ.", "deco", 60, CORAL); c.text(169, 482, "Nobody is watching.", "serif", 20, CREAM)
    c = out["shopper"] = poster("#d9583f")
    for i in range(9): c.poly([(0, 330 - i * 34), (338, 160 - i * 34), (338, 142 - i * 34), (0, 312 - i * 34)], "#e06a4a" if i % 2 else "#cf4e38")
    c.poly([(0, 420), (338, 210), (338, 500), (0, 500)], DARK)
    for i in range(8): x = 20 + i * 42; c.box(x, 400 - x * .62, 42, 12, CREAM)
    c.box(196, 206, 58, 48, PLUM, 6); c.arc(225, 206, 20, 180, 360, PLUM, 5); c.box(219, 222, 12, 8, AMBER, 2)
    c.text(169, 74, "THE QUIET\nSHOPPER", "deco", 58, PAPER, fit=300); c.text(320, 440, "She paid cash.\nShe left the bag.", "serif", 20, CORAL, "rm"); c.text(320, 482, "Aisle 2", "bold", 13, CREAM, "rm")
    c = out["place"] = poster(CREAM); shapes(c, 5, [CORAL, "#d3a68c", PINK], 16)
    c.box(120, 0, 98, 330, PINK); c.poly([(120, 330), (169, 285), (218, 330)], CREAM); c.box(130, 0, 6, 316, "#f5a0c0"); c.box(202, 0, 6, 316, "#f5a0c0")
    c.text(169, 150, "p.\n57", "serif_bold", 50, PAPER); c.text(169, 392, "LOST YOUR\nPLACE?", "bold", 42, PLUM, fit=300); c.text(169, 466, "We kept it for you.", "serif", 23, "#17706d")
    c = out["season"] = poster(TEAL); c.dot(169, 200, 120, AMBER); c.dot(169, 200, 92, "#f6c860")
    for i in range(6): c.box(0, 214 + i * 17, 338, 4 + i * 2, TEAL)
    r = random.Random(3); y = 418
    for i, k in enumerate([PLUM, CORAL, DARK, PINK, CREAM, MAUVE, AMBER]): w = r.randint(150, 210); x = 169 - w / 2 + r.randint(-14, 14); c.box(x, y - 20, w, 19, k, 3); c.box(x + w - 26, y - 18, 24, 15, PAPER, 1); y -= 20
    c.text(169, 50, "OTHER READING", "round", 34, PAPER, fit=300); c.text(169, 118, "for the rest of the year", "script", 24, PLUM); c.text(169, 460, "MARGINALIA", "deco", 34, PAPER)
    c = out["mole"] = poster("#23305c"); c.dot(250, 90, 46, "#f2e2b0"); c.dot(232, 80, 40, "#23305c")
    for i in range(40): r = random.Random(i); c.dot(r.uniform(0, 338), r.uniform(0, 280), r.uniform(.8, 2), "#cdd6ff")
    c.dot(169, 430, 260, "#3a2a24", 150); c.dot(169, 330, 70, "#5a4036", 62); c.box(99, 330, 140, 80, "#5a4036"); c.dot(169, 344, 15, PINK, 11); c.dot(143, 318, 11, DARK, line=PAPER, wide=4); c.dot(195, 318, 11, DARK, line=PAPER, wide=4); c.line([(154, 318), (184, 318)], PAPER, 4)
    c.box(108, 368, 122, 42, CORAL, 4); c.box(166, 368, 5, 42, "#c98464")
    c.text(24, 60, "THE MOLE\nWHO KNEW", "round", 42, PAPER, "lm", fit=190); c.text(169, 470, "He told no one. Ages 4 and up.", "sign", 17, CREAM)
    c = out["signing"] = poster(PAPER); c.box(0, 0, 338, 150, PLUM); c.text(169, 56, "MEET THE\nAUTHOR", "deco", 44, CORAL, fit=300); c.text(169, 124, "TODAY, 2 PM", "bold", 24, PAPER)
    c.box(60, 330, 218, 16, "#7a4a30", 3); c.box(72, 346, 194, 70, "#1f8a86", 0)
    for i in range(3): c.box(88 + i * 8, 316 - i * 13, 70, 13, [PINK, AMBER, MAUVE][i], 2)
    c.box(196, 312, 40, 18, "#ffffff", 1); c.line([(222, 316), (238, 296)], DARK, 3); c.box(140, 222, 58, 74, MAUVE, 16); c.box(148, 230, 42, 58, "#87527c", 12)
    c.text(169, 446, "The author has stepped out.\nPlease form an orderly queue.", "serif", 19, DARK, fit=300)
    pack("books_posters", out)

    out = {}; r = random.Random(16)
    tones = [PLUM, MAUVE, "#8a2f3c", "#1d5a58", TEAL, "#c9704e", CORAL, "#d8a03a", DARK, "#2c3a66", "#6b4a2c", "#a83c50", CREAM, "#355c3a", PINK, "#e9dcc0"]
    said = "SALT|Low Tide|WHY MOSS|Dust|Ledger|The Annex|HINGES|Tuesday|ROPE|Mrs. Pelt|Gravel|On Lifts|SOUP|The Lodger|Weather|KNOTS|Half Lit|Marrow|TOAST|A Coat|The Pier|Lint|OWLS|Exit B|Vol. III|Vol. IV|Ferns|Second Aunt|BRASS|Nettles|Fog|The Usual|Notes|Parking|Yes, But|Wax|Minor Roads|SPOONS|The Wing|Nobody".split("|")
    for i in range(40):
        k = tones[i % 16]; c = out[f"spine_{i}"] = Cell(23, 160, k); ink = PLUM if k in (CORAL, CREAM, "#e9dcc0", "#d8a03a", PINK) else r.choice(["#e8c878", PAPER, CORAL])
        style = i % 5
        if style in (0, 3): c.box(0, 12, 23, 2.5, ink); c.box(0, 17, 23, 1, ink); c.box(0, 143, 23, 2.5, ink)
        if style == 1: c.box(0, 34, 23, 92, r.choice([DARK, PLUM, "#8a2f3c"])); ink = PAPER
        if style == 2: c.box(0, 0, 23, 30, ink); c.box(0, 134, 23, 26, ink)
        if style == 4: c.dot(11.5, 18, 6, ink); c.poly([(6, 150), (11.5, 138), (17, 150)], ink)
        strip = Cell(118 if style != 1 else 88, 23); strip.text(strip.w / 2, 11, said[i], ["serif_bold", "bold", "sign", "deco", "round"][style], 15, ink, fit=strip.w - 8)
        turned = strip.im.rotate(-90, expand=True); c.im.alpha_composite(turned, (0, int((80 - strip.w / 2) * S)))
        for x in range(23 * S): # Rounded backs.
            f = abs(x / (23 * S) - .42) * 1.7; shade = Image.new("RGBA", (1, 160 * S), (0, 0, 0, int(min(1, f * f) * 105))); c.im.alpha_composite(shade, (x, 0))
    real = [("moby", "MOBY-DICK", "#1d3f5a", PAPER), ("walden", "WALDEN", "#355c3a", "#e8c878"), ("dickinson", "DICKINSON", PAPER, "#5a4a7a"), ("whitman", "LEAVES OF GRASS", "#4a6a2c", PAPER), ("machine", "THE TIME MACHINE", "#c9b48a", "#3a2a24"), ("bartleby", "BARTLEBY", "#5a5a58", PAPER), ("wallpaper", "YELLOW WALLPAPER", "#e0b83a", PLUM), ("boat", "THREE MEN IN A BOAT", "#2388a4", PAPER), ("alice", "ALICE", "#b04058", "#f6d890"),
            ("mole", "THE MOLE WHO KNEW", "#23305c", PAPER), ("where", "WHERE DID EVERYBODY GO?", CREAM, PLUM), ("sheet", "FITTED SHEET IV", PAPER, TEAL), ("parking", "DUKE OF PARKING", "#a83c50", AMBER), ("toast", "TOAST", AMBER, PLUM), ("carpets", "KNOW YOUR CARPETS", MAUVE, CORAL), ("elevators", "ELEVATORS", TEAL, PAPER), ("quiet", "THE QUIET SHOPPER", "#d9583f", DARK), ("errand", "YOU DECIDE!  No. 9", "#d9583f", PAPER)]
    for id, name, k, ink in real:
        c = out["spine_" + id] = Cell(30, 160, k); c.box(0, 9, 30, 2, ink); c.box(0, 149, 30, 2, ink); strip = Cell(130, 30); strip.text(65, 14.5, name, "deco", 19, ink, fit=126); c.im.alpha_composite(strip.im.rotate(-90, expand=True), (0, 15 * S))
    covers = [("mole", "THE MOLE\nWHO KNEW", "#23305c", PAPER, "round"), ("errand", "YOU DECIDE!\nTHE ERRAND", "#d9583f", PAPER, "bold"), ("sheet", "How to Fold\na Fitted\nSheet", PAPER, TEAL, "serif_bold"), ("parking", "The Duke\nof Parking", "#a83c50", AMBER, "script"),
              ("elevators", "ELEVATORS\nof the\nWORLD", TEAL, PAPER, "deco"), ("carpets", "KNOW YOUR\nCARPETS", MAUVE, CORAL, "bold"), ("toast", "TOAST", AMBER, PLUM, "deco"), ("where", "Where Did\nEverybody\nGo?", CREAM, PLUM, "round"),
              ("quiet", "THE QUIET\nSHOPPER", "#d9583f", DARK, "deco"), ("moss", "WHY MOSS", "#355c3a", CREAM, "deco"), ("aunt", "Second\nAunt", PINK, PLUM, "script"), ("knots", "101 KNOTS\n(to be\nundone)", "#2c3a66", CREAM, "sign"),
              ("lobby", "GREAT\nLOBBIES", DARK, AMBER, "deco"), ("soup", "Soup for\nNobody", CORAL, PLUM, "serif_bold"), ("exits", "EXITS", "#8a2f3c", PAPER, "bold"), ("late", "Late\nCheckout", "#1d5a58", CORAL, "script")]
    for i, (id, name, back, ink, face) in enumerate(covers):
        c = out["cover_" + id] = Cell(118, 168, back); shapes(c, i + 30, [MAUVE if back != MAUVE else PLUM, CORAL if back != CORAL else PINK, TEAL if back != TEAL else DARK], 6, 8, 26)
        c.box(8, 14, 102, 78, back, 4); c.text(59, 53, name, face, 25, ink, fit=96); c.box(6, 6, 106, 2, ink); c.box(6, 160, 106, 2, ink); c.text(59, 150, ["A. NOONE", "I. PELT", "M. DRAFT", "O. PELL"][i % 4], "sign", 9, ink); c.box(0, 0, 5, 168, "#00000040")
    for id, name in [("fiction", "FICTION"), ("also", "ALSO FICTION"), ("facts", "FACTS"), ("near", "NEAR FACTS"), ("poetry", "POETRY"), ("else", "SOMEWHERE ELSE"), ("small", "SMALL READERS"), ("howto", "HOW TO"), ("picks", "STAFF PICKS"), ("undated", "UNDATED")]:
        c = out["sign_" + id] = Cell(250, 46, PLUM); c.box(3, 3, 244, 40, CORAL, 6); c.box(5, 5, 240, 36, PLUM, 5); c.text(125, 23, name, "deco", 27, "#ffd9b8", fit=220)
    for i, words in enumerate(["\"I cried on\nthe escalator.\"\n              Jo", "\"Better than\nthe lunch.\"\n              Desmond", "\"I didn't finish.\nNeither will you.\"\n              P.", "\"My mother\nwrote this.\"\n              Lee", "\"Very flat.\nStacks well.\"\n              Desmond", "\"Read it alone.\nHa.\"\n              Jo"]):
        c = out[f"card_{i}"] = Cell(168, 116, "#fbf6e6"); c.box(0, 0, 168, 8, [PINK, TEAL, AMBER][i % 3]); c.text(84, 64, words, "hand", 26, "#25356b", fit=150, spacing=.95)
    c = out["pages"] = Cell(60, 116, "#e9dcc0")
    for i in range(20): c.box(0, 2 + i * 5.7, 60, 1, "#cdbd9c")
    pack("books", out)


def hands(c, x, y, r, h, m, k): # Painted hands, for posters only.
    for part, length, wide in ((h, .5, .07), (m, .78, .045)): a = part * math.tau; c.line([(x - math.sin(a) * r * .12, y + math.cos(a) * r * .12), (x + math.sin(a) * r * length, y - math.cos(a) * r * length)], k, r * wide)
    c.dot(x, y, r * .06, k)


def gear(c, x, y, r, teeth, k, hole=None, turn=0.):
    pts = []
    for i in range(teeth * 4): a = (i / (teeth * 4)) * math.tau + turn; q = r if i % 4 < 2 else r * (1 - 2.2 / teeth); pts.append((x + math.cos(a) * q, y + math.sin(a) * q))
    c.poly(pts, k)
    if hole: c.dot(x, y, r * .62, hole); [c.line([(x, y), (x + math.cos(a) * r * .7, y + math.sin(a) * r * .7)], k, r * .12) for a in [turn + i * math.tau / 5 for i in range(5)]]; c.dot(x, y, r * .2, k); c.dot(x, y, r * .08, hole)


def clocks():
    out = {}
    c = out["later"] = poster(DARK)
    for i in range(12): a = i * math.tau / 12; c.line([(169 + math.sin(a) * 118, 190 - math.cos(a) * 118), (169 + math.sin(a) * 142, 190 - math.cos(a) * 142)], AMBER, 7)
    hands(c, 169, 190, 140, .98, .93, PAPER); c.text(169, 392, "IT IS LATER THAN\nYOU THINK", "bold", 36, CORAL, fit=300); c.text(169, 462, "(but not by much)", "serif", 19, CREAM)
    c = out["take"] = poster(CORAL); shapes(c, 8, ["#f0bda2", "#dc9474"], 14, 10, 30); c.poly([(94, 90), (244, 90), (180, 218), (158, 218)], "#fff3e2"); c.poly([(158, 218), (180, 218), (244, 346), (94, 346)], "#fff3e2")
    c.box(80, 76, 178, 16, PLUM, 4); c.box(80, 344, 178, 16, PLUM, 4); c.poly([(118, 140), (220, 140), (180, 214), (158, 214)], TEAL); c.poly([(169, 280), (226, 342), (112, 342)], TEAL); c.line([(169, 214), (169, 290)], TEAL, 3)
    c.text(169, 408, "TAKE YOUR TIME", "bold", 36, PLUM, fit=300); c.text(169, 456, "Please. We have too much.", "serif", 21, PLUM)
    c = out["sixty"] = poster(PAPER); c.poly([(150, 500), (188, 500), (300, 0), (262, 0)], "#d9583f"); c.dot(216, 236, 30, "#d9583f"); c.text(24, 70, "60", "bold", 120, DARK, "lm"); c.text(26, 142, "seconds in\nevery minute", "sign", 21, DARK, "lm"); c.text(24, 452, "Accept no\nsubstitutes.", "sign", 20, DARK, "lm")
    c = out["spring"] = poster(TEAL)
    for i, (k, w) in enumerate([(PINK, "SPRING\nforward"), (AMBER, "FALL\nback"), (CREAM, "WINTER\nstand quite still")]):
        y = 90 + i * 140; c.dot(76, y, 46, k); hands(c, 76, y, 44, [.16, .1, 0][i], [.4, .75, 0][i], PLUM); c.text(142, y, w, "round", 25, PAPER, "lm", fit=180)
    c.text(169, 476, "A reminder from Second Hand", "sign", 15, CREAM)
    c = out["tock"] = poster(PLUM); c.text(169, 160, "TI\nCK", "deco", 190, MAUVE, spacing=.8); c.text(169, 340, "TOCK", "deco", 104, PINK, fit=310); c.text(169, 446, "The other half of the second.\nSold separately.", "serif", 20, CREAM)
    c = out["movement"] = poster("#1c3f66")
    for i in range(18): c.box(0, i * 28, 338, 1, "#2b5380"); c.box(i * 28, 0, 1, 500, "#2b5380")
    gear(c, 110, 190, 78, 24, "#dce8f2", "#1c3f66"); gear(c, 214, 136, 46, 14, AMBER, "#1c3f66", .1); gear(c, 246, 226, 52, 16, "#dce8f2", "#1c3f66"); gear(c, 200, 318, 44, 14, CORAL, "#1c3f66", .2)
    c.text(169, 50, "ANATOMY OF A MINUTE", "sign", 24, "#ffffff", fit=300)
    for x, y, w in [(66, 288, "Fig. 1: nearly"), (268, 296, "Fig. 2: almost"), (200, 380, "Fig. 3: now"), (169, 452, "Do not touch the spring.\nIt remembers.")]: c.text(x, y, w, "typed", 15, "#dce8f2", fit=300)
    pack("clocks_posters", out)

    out = {}; F = 198; M = F / 2; dark = "#241c1a"
    def face(id, back, rim=None):
        c = out["face_" + id] = Cell(F, F); c.dot(M, M, M - 1, rim or back); c.dot(M, M, M - 7, back); return c
    def ticks(c, k, r=.88, n=60, long=.06, wide=1.4, fat=5):
        for i in range(n): a = i * math.tau / n; w = i % (n // 12) == 0; q = r - (long * 1.7 if w else long); c.line([(M + math.sin(a) * M * r, M - math.cos(a) * M * r), (M + math.sin(a) * M * q, M - math.cos(a) * M * q)], k, wide * (fat / 2 if w else 1))
    def numbers(c, k, f, size, r=.7, names=None, only=None):
        for i in range(1, 13):
            if only and i % only: continue
            a = i * math.tau / 12; c.text(M + math.sin(a) * M * r, M - math.cos(a) * M * r, (names or [str(q) for q in range(1, 13)])[i - 1], f, size, k)
    ROMAN = "I II III IIII V VI VII VIII IX X XI XII".split()
    c = face("school", "#f6f2e6", DARK); ticks(c, DARK); numbers(c, DARK, "sign", 24)
    c = face("roman", "#efe3c4", "#8a5a28"); ticks(c, dark, .9, 60, .04); numbers(c, dark, "serif_bold", 22, .7, ROMAN); c.dot(M, M, 40, None, line="#b89a5a", wide=1.5)
    c = face("pink", PINK, PAPER); numbers(c, PAPER, "round", 28)
    c = face("teal", TEAL, PAPER); ticks(c, PAPER, .84, 12, .16, 5); c.text(M, 132, "Perpetua", "script", 20, PAPER)
    c = face("dark", DARK, AMBER); ticks(c, AMBER, .86, 60, .05); numbers(c, AMBER, "deco", 30, .64, only=3)
    c = face("dots", PAPER, PLUM); [c.dot(M + math.sin(i * math.tau / 12) * 72, M - math.cos(i * math.tau / 12) * 72, 8, [PINK, TEAL, AMBER][i % 3]) for i in range(12)]
    c = face("memphis", CORAL, PLUM); shapes(c, 77, [PINK, TEAL, "#f7d3bd"], 0); [(c.poly([(M - 9, 14), (M + 9, 14), (M, 34)], PLUM), c.box(M + 66, M - 5, 22, 10, TEAL), c.dot(M, F - 24, 9, PINK), c.line([(12, M), (20, M - 6), (28, M + 6), (36, M - 2)], PLUM, 4))]
    c = face("cream", "#efd9b0", "#c0a070"); numbers(c, "#6b4a2c", "serif", 27); ticks(c, "#6b4a2c", .92, 60, .03)
    c = face("sun", AMBER, "#d08a20"); numbers(c, PLUM, "deco", 27, .74); c.text(M, 132, "solar", "script", 18, PLUM)
    c = face("glow", "#0d2a2c", CYAN); numbers(c, CYAN, "bold", 24); ticks(c, CYAN, .92, 60, .03)
    c = face("back", "#efe3c4", "#5a2a50"); ticks(c, dark, .9, 60, .04); numbers(c, dark, "serif_bold", 26, .7, [str(12 - i or 12) for i in range(1, 12)] + ["12"])
    c = face("thirteen", "#e9dcc0", DARK); ticks(c, DARK, .9, 60, .04)
    c = face("master", "#fbf3df", "#b8862f"); ticks(c, dark, .93, 60, .045, 1.2); numbers(c, dark, "deco", 21, .74, ROMAN); c.dot(M, M, 52, None, line="#b8862f", wide=2); c.text(M, 126, "all others follow", "script", 11, "#7a2a22")
    c = face("blank", "#e6ddcb", "#9a8a70"); c.text(M, 134, "NOW", "deco", 24, "#6b5a44")
    c = face("plain", "#ffffff", "#c8ccd0"); ticks(c, DARK, .88, 12, .1, 3)
    c = face("station", "#f4f4ee", DARK); ticks(c, DARK, .9, 60, .05, 2, 7)
    for id, name in [("ny", "HERE"), ("under", "DOWNSTAIRS"), ("lon", "LONDON"), ("tok", "TOKYO"), ("sold", "SOLD (SOON)"), ("asis", "AS IS"), ("quiet", "PLEASE LET THEM FINISH"), ("repair", "REPAIRS WHILE YOU WAIT")]:
        c = out["sign_" + id] = Cell(200, 34, DARK); c.box(2, 2, 196, 30, AMBER, 4); c.box(4, 4, 192, 26, DARK, 3); c.text(100, 17, name, "sign", 18, "#ffd9a0", fit=180)
    c = out["mat"] = Cell(200, 100, "#1d5a58")
    for i in range(20): c.box(i * 10, 0, .6, 100, "#2a7472"); c.box(0, i * 10, 200, .6, "#2a7472")
    pack("clocks", out)


def pets():
    out = {}
    c = out["good"] = poster(AMBER); c.dot(169, 250, 128, "#f6c860"); c.arc(169, 235, 84, 20, 340, "#a83c50", 22); [c.dot(169 + math.cos(math.radians(a)) * 73, 235 + math.sin(math.radians(a)) * 73, 5, PAPER) for a in range(40, 340, 30)]
    c.line([(90, 235), (40, 190), (30, 140), (0, 120)], "#a83c50", 9); c.dot(250, 262, 24, PAPER, line=PLUM, wide=4); c.text(250, 262, "?", "bold", 30, PLUM)
    c.text(169, 60, "WHO'S A\nGOOD BOY?", "round", 46, PLUM, fit=290); c.text(169, 440, "We are asking everyone.", "sign", 22, PLUM); c.text(169, 474, "SIT & STAY", "bold", 18, "#a83c50")
    c = out["fish"] = poster("#12526a")
    for i in range(6): c.dot(169, 560 - i * 50, 300 - i * 14, ["#0f465c", "#12526a", "#17627c", "#1c7490", "#2388a4", "#2c9cb8"][i], 230)
    for i in range(26): r = random.Random(i + 60); c.dot(r.uniform(20, 318), r.uniform(120, 380), r.uniform(2, 9), None, line="#a8ecf4", wide=1.6)
    for x, h in ((40, 130), (64, 90), (290, 150), (268, 100)): c.line([(x + math.sin(i) * 7, 420 - i * h / 9) for i in range(10)], "#2f9a6a", 7)
    c.box(0, 414, 338, 86, "#d8b98a"); c.text(169, 62, "FISH", "round", 100, PAPER); c.text(169, 456, "They're in there.", "serif_bold", 26, PLUM)
    c = out["adopt"] = poster(PINK); c.dot(169, 372, 130, PLUM, 34); c.dot(169, 350, 124, CREAM, 44); c.dot(169, 340, 88, "#c99a80", 26); c.dot(169, 344, 60, "#b98a70", 15)
    c.text(169, 100, "ADOPT.", "round", 74, PAPER, fit=300); c.text(169, 170, "Quiet companions\nseek patient home", "serif", 26, PAPER); c.text(169, 456, "Ask at the board. Ask loudly.", "sign", 17, PAPER)
    c = out["missing"] = poster(PAPER); c.text(169, 52, "HAVE YOU SEEN HER?", "bold", 34, "#a83c50", fit=310); c.box(39, 90, 260, 236, "#8a8478"); c.box(49, 100, 240, 216, "#b8b2a2"); c.box(49, 250, 240, 66, "#7c766a"); c.box(90, 112, 158, 138, "#d8d4c6"); c.box(166, 112, 6, 138, "#8a8478"); c.box(90, 176, 158, 5, "#8a8478"); c.box(110, 236, 60, 14, "#a09a8c", 6)
    c.text(169, 372, "FOLIO. Tabby, or was.\nLast seen in the window\nof the bookshop.", "typed", 19, DARK, fit=300); c.text(169, 460, "Reward: her again.", "hand", 30, "#25356b")
    c = out["paws"] = poster(TEAL); c.text(169, 44, "KNOW YOUR PAWS", "bold", 32, PAPER, fit=300)
    for i, (n, t, l, k) in enumerate([("CAT", 4, .8, 30), ("DOG", 4, 1., 38), ("RABBIT", 3, 1.5, 28), ("DUCK", 0, 1, 30), ("BEAR", 5, 1.05, 46), ("PENDING", 7, 1.35, 44)]):
        x, y = 94 + (i % 2) * 150, 130 + (i // 2) * 130
        if n == "DUCK": c.poly([(x, y - 26), (x + 34, y + 26), (x + 12, y + 18), (x, y + 32), (x - 12, y + 18), (x - 34, y + 26)], AMBER)
        else: paw(c, x, y - 6, k, CORAL if n == "PENDING" else PAPER, t, l)
        c.text(x, y + 58, n, "sign", 16, CREAM)
    c = out["bath"] = poster(CYAN); c.box(50, 270, 238, 100, PAPER, 40); c.box(36, 258, 266, 22, "#ffffff", 11); c.box(82, 366, 22, 22, AMBER, 8); c.box(234, 366, 22, 22, AMBER, 8)
    for i in range(34): r = random.Random(i + 9); q = r.uniform(8, 26); c.dot(r.uniform(60, 278), r.uniform(140, 262), q, "#ffffffb0", line="#c8f4f4", wide=1.5)
    c.text(169, 70, "BATH DAY", "round", 60, PLUM, fit=300); c.text(169, 436, "He knows. He always knows.", "serif", 23, PLUM, fit=300)
    pack("pets_posters", out)

    out = {}
    goods = [("KIBBLE\nCLASSIC", "#a83c50", AMBER, "paw"), ("Whisker\nFare", TEAL, CORAL, "fish"), ("BIG\nBOWL", AMBER, PLUM, "paw"), ("Flakes", "#2388a4", PAPER, "fish"), ("HAM-O-\nRAMA", PINK, PAPER, "wheel"), ("Seed &\nFeed", "#355c3a", AMBER, "seed"), ("CHEW\nTHIS", PLUM, CORAL, "bone"), ("Good\nLitter", CREAM, TEAL, "seed"), ("DUST\nBATH", MAUVE, CREAM, "seed"), ("Squeak\nEasy", "#d9583f", PAPER, "wheel"), ("FOR LARGE\n(over 900 lb)", DARK, "#d9583f", "paw"), ("Midnight\nSnacks", "#23305c", AMBER, "bone")]
    for i, (n, back, ink, kind) in enumerate(goods):
        c = out[f"box_{i}"] = Cell(126, 176, back); c.box(0, 0, 126, 16, ink); c.dot(63, 122, 40, ink)
        if kind == "paw": paw(c, 63, 120, 20, back)
        elif kind == "fish": c.dot(58, 122, 22, back, 12); c.poly([(76, 122), (94, 108), (94, 136)], back); c.dot(46, 119, 2.5, ink)
        elif kind == "bone": c.box(42, 116, 42, 12, back); [c.dot(x, y, 8, back) for x in (42, 84) for y in (115, 129)]
        elif kind == "wheel": c.arc(63, 122, 24, 0, 360, back, 5); [c.line([(63, 122), (63 + math.cos(a) * 24, 122 + math.sin(a) * 24)], back, 2.5) for a in [q * math.tau / 8 for q in range(8)]]
        else: [c.dot(63 + math.cos(q * 2.4) * q * 1.6, 122 + math.sin(q * 2.4) * q * 1.6, 3.2, back) for q in range(1, 18)]
        c.text(63, 50, n, ["bold", "round", "deco"][i % 3], 27, ink, fit=112); c.text(63, 169, "NET WT. SOME", "sign", 8, ink)
    for i, (n, line) in enumerate([("PIP", "Very quiet."), ("DUCHESS", "Prefers to be alone."), ("BISCUIT", "House trained, we think."), ("MR. HOLLIS", "Sheds."), ("ECHO", "Comes when not called."), ("No. 57", "Has been here longest.")]):
        c = out[f"adopt_{i}"] = Cell(150, 200, "#fbf6e6"); c.box(0, 0, 150, 26, [PINK, TEAL, AMBER, MAUVE, "#2388a4", DARK][i]); c.text(75, 13, "ADOPT ME", "bold", 15, PAPER); c.box(12, 34, 126, 96, "#c8bfae"); c.box(12, 96, 126, 34, "#a89e8c")
        if i == 0: c.dot(75, 108, 40, PINK, 12); c.dot(75, 104, 28, "#c05080", 7)
        if i == 1: c.box(44, 60, 62, 52, PLUM, 8); c.dot(75, 98, 24, MAUVE, 9)
        if i == 2: c.dot(75, 112, 22, "#2388a4", 8); c.dot(75, 108, 17, "#7a4a30", 5)
        if i == 3: c.box(30, 80, 90, 34, "#7a5a3a", 10); [c.line([(40 + q * 9, 82), (43 + q * 9, 76)], "#efe3d0", 1.5) for q in range(9)]
        if i == 4: c.box(40, 44, 70, 66, None, 0); [c.box(40 + q * 9, 44, 2, 66, "#6a6458") for q in range(8)]; c.box(38, 108, 76, 4, "#6a6458")
        if i == 5: c.box(12, 34, 126, 96, "#1a1a1e"); c.dot(104, 78, 2.5, "#e8d890"); c.dot(114, 78, 2.5, "#e8d890")
        c.text(75, 148, n, "bold", 22, DARK, fit=130); c.text(75, 176, line, "hand", 21, "#25356b", fit=136)
    for id, name in [("dry", "DRY GOODS"), ("chew", "THINGS TO CHEW"), ("small", "SMALL & MEDIUM"), ("adopt", "ADOPTIONS"), ("fish", "PLEASE FEED"), ("groom", "WASH & BRUSH"), ("tags", "TAGS WHILE U WAIT"), ("bird", "HE REPEATS THINGS"), ("ball", "FETCH")]:
        c = out["sign_" + id] = Cell(230, 40, TEAL); c.box(2, 2, 226, 36, PAPER, 8); c.box(5, 5, 220, 30, TEAL, 6); c.text(115, 20, name, "round", 23, PAPER, fit=205)
    c = out["cork"] = Cell(110, 90, "#b58a5c"); r = random.Random(1); [c.dot(r.uniform(0, 110), r.uniform(0, 90), r.uniform(.6, 2), r.choice(["#9c7246", "#c99e6e", "#8a6238"])) for _ in range(500)]
    pack("pets", out)


if __name__ == "__main__":
    books(); clocks(); pets()
    (ROOT / "data/mall_east16_sheets.json").write_text(json.dumps(sheets, indent=1, sort_keys=True) + "\n")
