#!/usr/bin/env python3
"""Pictures for the Pequod's mastheads, gallery and sail loft: tools/assets/moby_masthead.py [CACHE]

Makes, in art/pictures/moby_masthead/:
  papers.jpg  old prints, the sail plan and the flag board, on one sheet
  flags.png   a flag for each letter, eight to a row, then the answering pennant and the house flag
  mist.png    spouts, foam and a flame, as white with see-through edges
and the places on papers.jpg in data/moby_dick/masthead_papers.json. The flag code is our own.
Prints come from museums that give them away (CC0). Needs Pillow and numpy.
"""
import csv, io, json, math, sys, urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/moby_masthead"
CACHE = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/moby_masthead_prints")
dice = np.random.default_rng(1851)
IVORY, INK, RED, BLUE, YELLOW = (224, 214, 188), (30, 27, 24), (132, 40, 32), (34, 54, 92), (196, 152, 62)
PRINTS = {"eight_bells": ("aic", 14294), "three_master": ("aic", 84759), "stowing": ("aic", 16831), "shipyard": ("aic", 20705), "breeze": ("cma", 97722)}


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)
def get(url): return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=60).read()


def fetch(name):
    museum, number = PRINTS[name]
    CACHE.mkdir(parents=True, exist_ok=True)
    facts, file = CACHE / f"{name}.json", CACHE / f"{name}.jpg"
    if not facts.exists():
        if museum == "aic":
            q = json.loads(get(f"https://api.artic.edu/api/v1/artworks/{number}?fields=title,artist_title,date_display,is_public_domain,image_id"))["data"]
            assert q["is_public_domain"]
            found = dict(title=q["title"], artist=q["artist_title"], date=q["date_display"], page=f"https://www.artic.edu/artworks/{number}")
            file.write_bytes(get(f"https://www.artic.edu/iiif/2/{q['image_id']}/full/843,/0/default.jpg"))
        else:
            q = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
            assert q["share_license_status"] == "CC0"
            found = dict(title=q["title"], artist=q["creators"][0]["description"], date=q["creation_date"], page=q["url"])
            file.write_bytes(get(q["images"]["web"]["url"]))
        facts.write_text(json.dumps(found))
    return json.loads(facts.read_text()), Image.open(file).convert("RGB")


# --- Flags

def flag(n):
    w, h = 256, 256 # Painted square, flown 3 by 2.
    f = Image.new("RGB", (w, h), IVORY)
    d = ImageDraw.Draw(f)
    def halves(a, b): d.rectangle((0, 0, 128, h), fill=a); d.rectangle((128, 0, w, h), fill=b)
    def bars(*c): [d.rectangle((0, h * i // len(c), w, h * (i + 1) // len(c)), fill=q) for i, q in enumerate(c)]
    def pales(*c): [d.rectangle((w * i // len(c), 0, w * (i + 1) // len(c), h), fill=q) for i, q in enumerate(c)]
    def field(c): d.rectangle((0, 0, w, h), fill=c)
    def cross(c, t=52): d.rectangle((102, 0, 154, h), fill=c); d.rectangle((0, 102, w, 154), fill=c)
    def saltire(c): d.polygon([(0, 0), (40, 0), (w, 216), (w, h), (216, h), (0, 40)], fill=c); d.polygon([(w, 0), (216, 0), (0, 216), (0, h), (40, h), (w, 40)], fill=c)
    def ball(c, r=66): d.ellipse((128 - r, 128 - r, 128 + r, 128 + r), fill=c)
    def square(c, r=62): d.rectangle((128 - r, 128 - r, 128 + r, 128 + r), fill=c)
    def diamond(c): d.polygon([(128, 20), (236, 128), (128, 236), (20, 128)], fill=c)
    def fly(c): d.polygon([(0, 0), (150, 128), (0, h)], fill=c)
    def bend(c): d.polygon([(0, 0), (w, 0), (0, h)], fill=c)
    def frame(c): [d.rectangle((i, i, w - 1 - i, h - 1 - i), outline=c) for i in range(44)]
    def checks(a, c, k=2): [d.rectangle((w * i // k, h * j // k, w * (i + 1) // k, h * (j + 1) // k), fill=a if (i + j) % 2 else c) for i in range(k) for j in range(k)]
    [lambda: (field(RED), ball(IVORY)), lambda: bars(BLUE, IVORY, BLUE), lambda: halves(INK, YELLOW), lambda: (field(IVORY), cross(RED)), lambda: (field(BLUE), diamond(IVORY)),
     lambda: (field(IVORY), fly(RED)), lambda: bars(YELLOW, INK), lambda: (field(BLUE), saltire(YELLOW)), lambda: (field(IVORY), ball(INK)), lambda: pales(RED, IVORY, RED),
     lambda: (field(IVORY), bend(BLUE)), lambda: checks(RED, YELLOW), lambda: (field(IVORY), frame(BLUE)), lambda: bars(IVORY, RED, IVORY, RED, IVORY), lambda: (field(YELLOW), ball(BLUE)),
     lambda: (field(BLUE), square(IVORY)), lambda: (field(YELLOW), saltire(RED)), lambda: (field(INK), cross(IVORY)), lambda: (field(IVORY), square(RED)), lambda: halves(RED, IVORY),
     lambda: checks(BLUE, IVORY, 4), lambda: (field(YELLOW), fly(BLUE)), lambda: (field(IVORY), saltire(INK)), lambda: (field(RED), bend(YELLOW)), lambda: pales(YELLOW, BLUE, YELLOW, BLUE),
     lambda: (field(RED), frame(IVORY), square(INK, 40)),
     lambda: pales(RED, IVORY, RED, IVORY, RED), lambda: (field(IVORY), ball(IVORY))][n]()
    if n == 27: # The Pequod's own: a white whale, which nobody chose.
        field(BLUE)
        d.polygon([(28, 116), (44, 84), (96, 74), (150, 92), (196, 124), (222, 96), (238, 104), (228, 130), (236, 158), (216, 160), (196, 142), (150, 158), (92, 168), (44, 156)], fill=IVORY)
        d.ellipse((74, 118, 82, 126), fill=INK)
    # Bunting: a weave, seams and weather.
    a = np.asarray(f, float)
    y, x = np.mgrid[0:h, 0:w]
    weave = 1 + 0.05 * ((x // 2 + y // 2) % 2) - 0.025 + dice.normal(0, 0.03, (h, w))
    stains = np.asarray(Image.fromarray((dice.uniform(0, 255, (9, 9))).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    a = a * (weave * (0.8 + 0.24 * stains))[..., None]
    a[:, :10] = a[:, :10] * 0.2 + np.array(IVORY) * 0.72 # The hoist, in tape.
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


# --- Mist

def puffs(size, spots):
    """Soft balls of vapor: (x, y, radius, strength) in pixels."""
    w, h = size
    out = np.zeros((h, w))
    y, x = np.mgrid[0:h, 0:w]
    for px, py, r, s in spots:
        x0, x1, y0, y1 = int(max(0, px - 2.5 * r)), int(min(w, px + 2.5 * r)), int(max(0, py - 2.5 * r)), int(min(h, py + 2.5 * r))
        if x1 > x0 and y1 > y0:
            q = ((x[y0:y1, x0:x1] - px) ** 2 + (y[y0:y1, x0:x1] - py) ** 2) / (r * r)
            out[y0:y1, x0:x1] = 1 - (1 - out[y0:y1, x0:x1]) * (1 - s * np.exp(-q * 1.6))
    return out


def jet(path, start, end, count, strength, size=(256, 512), spread=0.35):
    spots = []
    for _ in range(count):
        t = dice.uniform(0, 1) ** 0.8
        px, py = path(t)
        r = start + (end - start) * t
        spots.append((px + dice.normal(0, r * spread), py + dice.normal(0, r * spread), r * dice.uniform(0.35, 1.0), strength * dice.uniform(0.3, 1) * (1 - 0.55 * t)))
    return puffs(size, spots)


def mist():
    sheet = np.zeros((512, 1024))
    # Sperm: one low bush thrown forward. The whale faces left on the sheet.
    sheet[:, 0:256] = jet(lambda t: (190 - 120 * t, 505 - 250 * t ** 0.85 + 60 * max(0, t - 0.6)), 7, 58, 420, 0.32)
    # Right: two, parting like a willow.
    two = [jet(lambda t, s=s: (128 + s * (8 + 92 * t ** 1.7), 505 - 330 * t + 150 * max(0, t - 0.7) ** 1.2 * 2), 5, 24, 300, 0.34) for s in (-1, 1)]
    sheet[:, 256:512] = 1 - (1 - two[0]) * (1 - two[1])
    # Fin-back: a tall misanthropic spear.
    sheet[:, 512:768] = jet(lambda t: (128 + 10 * t * t, 508 - 480 * t), 5, 21, 460, 0.36)
    # Foam, above. A flame, below.
    y, x = np.mgrid[0:256, 0:256]
    r, a = np.hypot(x - 128, y - 128) / 128, np.arctan2(y - 128, x - 128)
    rough = np.asarray(Image.fromarray(dice.uniform(0, 255, (40, 40)).astype(np.uint8)).resize((256, 256), Image.BICUBIC), float) / 255
    sheet[:256, 768:] = np.clip(np.clip(1.15 - r * 1.2, 0, 1) * (0.25 + 1.3 * rough) - 0.12, 0, 1)
    v = (y / 255)
    width = np.clip(np.sin(np.pi * np.clip(v, 0, 1) ** 1.9) ** 0.8, 0, 1) * 0.42 + 0.004
    across = np.abs(x - 128) / 128 / width
    sheet[256:, 768:] = np.clip(np.exp(-across ** 2 * 1.5) * np.clip(v * 8, 0, 1), 0, 1)
    for i in range(4): # Nothing may touch the edge of its place.
        sheet[:, i * 256:i * 256 + 3] = 0; sheet[:, i * 256 + 253:i * 256 + 256] = 0
    sheet[:3] = 0; sheet[253:259, 768:] = 0
    alpha = Image.fromarray((np.clip(sheet, 0, 1) * 255).astype(np.uint8))
    picture = Image.new("RGBA", (1024, 512), (255, 255, 255, 0))
    picture.putalpha(alpha)
    return picture


# --- Papers

def paper(w, h, tone=(214, 200, 164)):
    a = np.ones((h, w, 3)) * np.array(tone)
    blot = np.asarray(Image.fromarray(dice.uniform(0, 255, (h // 90 + 2, w // 90 + 2)).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    y, x = np.mgrid[0:h, 0:w]
    edge = np.minimum(np.minimum(x, w - x), np.minimum(y, h - y))
    a *= (0.86 + 0.16 * blot - 0.22 * np.exp(-edge / 22) + dice.normal(0, 0.012, (h, w)))[..., None]
    for fold in (w // 3, 2 * w // 3):
        a[:, fold - 1:fold + 1] *= 0.86
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def sail_plan():
    w, h = 1200, 800
    p = paper(w, h)
    d = ImageDraw.Draw(p)
    ink, faint = (52, 40, 30), (120, 98, 72)
    d.line((90, 640, 1130, 640), fill=faint, width=1)
    hull = [(170, 560), (180, 612), (230, 652), (900, 656), (985, 622), (1022, 556), (960, 566), (240, 566)]
    d.line(hull + [hull[0]], fill=ink, width=3)
    d.line((250, 590, 975, 590), fill=faint, width=1)
    d.line((1010, 562, 1150, 500), fill=ink, width=4)
    names = [("Mizen", 345, 0.84), ("Main", 610, 1.0), ("Fore", 850, 0.93)]
    k = 0
    legend = []
    for name, x, size in names:
        top = 566 - 455 * size
        d.line((x, 566, x, top), fill=ink, width=4)
        y = 520
        for sail, deep, wide in (("course", 118, 104), ("topsail", 122, 92), ("t’gallant", 82, 66), ("royal", 56, 46)):
            if name == "Mizen" and sail == "course":
                gaff = [(x + 4, y - 96), (x - 86, y - 128), (x - 122, y + 8), (x + 4, y + 8)]
                d.polygon(gaff, outline=ink); k += 1; legend.append((k, "Spanker"))
                d.text((x - 62, y - 60), str(k), font=font("serif", 24), fill=ink)
                y -= deep * size; continue
            a, b_ = wide * size, wide * size * 0.84
            y0 = y - deep * size + 8
            d.line((x - b_ - 8, y0, x + b_ + 8, y0), fill=ink, width=4)
            curve = [(x + a * (2 * t / 12 - 1), y - 12 * math.sin(math.pi * t / 12)) for t in range(13)]
            d.line([(x - b_, y0)] + curve + [(x + b_, y0)], fill=ink, width=2)
            for q in range(1, 6):
                xx = q / 6 * 2 - 1
                d.line((x + b_ * xx, y0, x + a * xx, y - 10), fill=(178, 158, 122), width=1)
            k += 1; legend.append((k, f"{name} {sail}"))
            d.ellipse((x - 17, (y0 + y) / 2 - 17, x + 17, (y0 + y) / 2 + 17), fill=(214, 200, 164))
            d.text((x, (y0 + y) / 2), str(k), font=font("serif", 24), fill=ink, anchor="mm")
            y -= deep * size
    for a, b_, c in (((1140, 505), (862, 200), (900, 480)), ((1085, 530), (858, 300), (880, 520))):
        d.line((a, b_, c, a), fill=ink, width=2); k += 1; legend.append((k, "Jib" if k == 13 or k == 12 else "Fore-topmast staysail"))
        d.text(((a[0] + b_[0] + c[0]) / 3, (a[1] + b_[1] + c[1]) / 3), str(k), font=font("serif", 22), fill=ink, anchor="mm")
    for x in (345, 610, 850):
        for q in (-46, -30, -14): d.line((x + q, 566, x, 330), fill=faint, width=1)
    d.text((600, 48), "Sail Plan of the Ship Pequod, of Nantucket", font=font("serif_bold", 40), fill=ink, anchor="mm")
    for i, (n, name) in enumerate(legend):
        d.text((110 + (i % 5) * 206, 682 + (i // 5) * 28), f"{n}. {name}", font=font("serif", 19), fill=ink)
    d.text((985, 130), "Loft copy.\nCut full. He keeps\nit on till it splits.", font=font("hand", 29), fill=(44, 52, 92), spacing=2)
    d.text((74, 110), "4,162 yds. of\nNo. 1 to No. 6\nand bolt-rope", font=font("hand", 32), fill=(44, 52, 92), spacing=2)
    return p


def flag_board(flags):
    w, h = 1200, 640
    p = Image.new("RGB", (w, h), (58, 44, 32))
    grain = np.asarray(p, float) * (1 + 0.09 * np.asarray(Image.fromarray(dice.uniform(0, 255, (h // 3, 6)).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 128 - 0.09)[..., None]
    p = Image.fromarray(np.clip(grain, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(p)
    d.text((w / 2, 40), "THE NANTUCKET TELEGRAPH", font=font("serif_bold", 44), fill=(222, 208, 172), anchor="mm")
    for n in range(26):
        col, row = n % 9, n // 9
        x, y = 40 + col * 128 + (64 if row == 2 else 0), 88 + row * 178
        p.paste(flags[n].resize((106, 71), Image.LANCZOS), (x, y))
        d.text((x + 53, y + 104), chr(65 + n), font=font("serif_bold", 46), fill=(222, 208, 172), anchor="mm")
    d.text((w / 2, 616), "Hoist and read from the top down.", font=font("serif", 26), fill=(190, 174, 136), anchor="mm")
    return p


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    flags = [flag(n) for n in range(28)]
    sheet = Image.new("RGB", (1024, 512))
    for n, f in enumerate(flags):
        sheet.paste(f.resize((128, 128), Image.LANCZOS), (n % 8 * 128, n // 8 * 128))
    sheet.save(OUT / "flags.png", optimize=True)
    mist().save(OUT / "mist.png", optimize=True)

    papers, spots, rows = Image.new("RGB", (2048, 2048), (40, 34, 28)), {}, {}
    def put(name, picture, box, **facts):
        x, y, w, h = box
        picture = picture.copy()
        picture.thumbnail((w, h), Image.LANCZOS)
        papers.paste(picture, (x, y))
        spots[name] = {"at": [x + 1, y + 1, picture.width - 2, picture.height - 2], **facts}
    put("sail_plan", sail_plan(), (0, 0, 1200, 800))
    put("flag_board", flag_board(flags), (0, 810, 1200, 640))
    places = {"eight_bells": (1210, 0, 830, 680), "stowing": (1210, 1300, 830, 740), "breeze": (0, 1460, 600, 580), "three_master": (610, 1460, 280, 580), "shipyard": (900, 1460, 300, 580)}
    for name in PRINTS:
        facts, picture = fetch(name)
        edge = round(min(picture.size) * 0.012)
        if name == "eight_bells": # Without the wide margin.
            picture = picture.crop(tuple(round(q * s) for q, s in zip((0.09, 0.13, 0.9, 0.87), picture.size * 2)))
        put(name, picture.crop((edge, edge, picture.width - edge, picture.height - edge)), places[name], **{k: facts[k] for k in ("title", "artist", "date")})
        rows[f"art/pictures/moby_masthead/papers.jpg#{name}"] = (f"{facts['title']}, {facts['date']}", facts["page"], facts["artist"], "CC0")
    papers.save(OUT / "papers.jpg", quality=86)
    (ROOT / "data/moby_dick/masthead_papers.json").write_text(json.dumps({"size": 2048, "papers": spots}, indent=1, ensure_ascii=False) + "\n")
    ours = "Made for Skyrise", "Skyrise", "Own work"
    rows["art/pictures/moby_masthead/"] = ("Flags, spouts, sail plan and flag board made by tools/assets/moby_masthead.py", *ours)
    rows["art/sounds/moby_masthead_*.ogg"] = ("Mastheads and sail loft, made by tools/audio/moby_masthead.py. The shanty is Haul on the Bowline, traditional", *ours)
    rows["art/sounds/loop_moby_masthead_*.ogg"] = ("Mastheads and sail loft, made by tools/audio/moby_masthead.py", *ours)
    rows["art/voices/moby_masthead/"] = ("Mastheads and sail loft, recorded by tools/audio/voices.py with the Kokoro voice", "https://github.com/thewh1teagle/kokoro-onnx", "Skyrise", "Own work")
    table = ROOT / "docs/assets.csv"
    old = [row for row in csv.reader(table.open()) if row[0] not in rows]
    with table.open("w", newline="") as file:
        csv.writer(file, lineterminator="\n").writerows(old + [[k, *v] for k, v in rows.items()])


main()
