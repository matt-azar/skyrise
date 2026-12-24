#!/usr/bin/env python3
"""Pictures for the front of the jazz club: the dry goods shop and the foyer.

  python3 tools/jazz_club/front_pictures.py && tools/assets/compress.py art/textures/jazz_front

Fetches the old posters, photographs and the pattern book, all out of copyright, and paints the cloth,
the street behind the shop's front door, the sampler and the crossword's newspaper. Needs Pillow and numpy.
"""
import io
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/jazz_front"
LOC = "https://tile.loc.gov/storage-services/service/pnp/cph/3f00000/3f05000/"
SHOTS = "https://tile.loc.gov/image-services/iiif/public:music:musgottlieb-%s:0001/full/!1400,1400/0/default.jpg"
BOOK = "https://archive.org/download/butterick-fashions-march-1928/Butterick%%201928%%200%02d.jpg"
# Address, the part to keep (left, top, right, bottom as shares), and the longest side.
FETCHED = {
    "poster_victory": (LOC + "3f05300/3f05382v.jpg", (0.055, 0.045, 0.94, 0.972), 1024),
    "poster_sewing": (LOC + "3f05600/3f05665v.jpg", (0.095, 0.15, 0.895, 0.825), 768),
    "poster_swing": (LOC + "3f05100/3f05160v.jpg", (0.035, 0.075, 0.975, 0.875), 1024),
    "poster_unusual": (LOC + "3f05300/3f05340v.jpg", (0.06, 0.04, 0.925, 0.955), 1024),
    "photo_street": (SHOTS % "11201", (0.12, 0.09, 0.93, 0.84), 1024),
    "photo_doorman": (SHOTS % "11241", (0.03, 0.05, 0.965, 0.945), 768),
}
PAGES = [1, 3, 4, 5, 6, 7, 11, 12]
dice = np.random.default_rng(44)


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def get(url):
    asked = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"})
    return Image.open(io.BytesIO(urllib.request.urlopen(asked, timeout=120).read())).convert("RGB")


def fetch():
    for name, (url, part, longest) in FETCHED.items():
        picture = get(url)
        w, h = picture.size
        picture = picture.crop((round(w * part[0]), round(h * part[1]), round(w * part[2]), round(h * part[3])))
        picture.thumbnail((longest, longest), Image.LANCZOS)
        if name.startswith("poster"): # The library's slides are dim.
            a = np.asarray(picture, float)
            top = np.percentile(a, 99, axis=(0, 1))
            picture = Image.fromarray(np.clip(a * (0.45 + 0.55 * np.array([238, 226, 200]) / top), 0, 255).astype(np.uint8))
        picture.save(OUT / f"{name}.jpg", quality=88)
        print(name, picture.size)
    for i, page in enumerate(PAGES):
        picture = get(BOOK % page).resize((840, 1000), Image.LANCZOS)
        picture.save(OUT / f"pattern_{i}.jpg", quality=86)


def weave(picture, amount=9):
    """The threads: every pixel a little lighter or darker by row and column."""
    a = np.asarray(picture, float)
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    cloth = ((x // 2 + y // 2) % 2 * 2 - 1) * amount * 0.6 + dice.normal(0, amount * 0.5, (h, w))
    return Image.fromarray(np.clip(a + cloth[..., None], 0, 255).astype(np.uint8))


def cloths():
    n = 256
    def new(c): return Image.new("RGB", (n, n), c)
    p = new((232, 222, 200)) # Gingham, blue on cream.
    a = np.asarray(p, float).copy()
    y, x = np.mgrid[0:n, 0:n]
    for band in ((x // 16) % 2, (y // 16) % 2):
        a[band == 1] = a[band == 1] * 0.55 + np.array([58, 84, 128]) * 0.45
    weave(Image.fromarray(a.astype(np.uint8))).save(OUT / "cloth_gingham.png")
    p = new((214, 200, 170)) # Calico: small flowers in rows that repeat.
    d = ImageDraw.Draw(p)
    for i in range(4):
        for j in range(4):
            cx, cy = i * 64 + (32 if j % 2 else 0) + 16, j * 64 + 32
            for ox in (0, -n):
                x0 = cx + ox
                d.line([x0, cy, x0 + 9, cy + 21], fill=(88, 104, 72), width=3)
                d.ellipse([x0 + 8, cy + 9, x0 + 20, cy + 16], fill=(88, 104, 72))
                for k in range(5):
                    t = k * 1.2566 + i
                    d.ellipse([x0 + np.cos(t) * 8 - 6, cy + np.sin(t) * 8 - 6, x0 + np.cos(t) * 8 + 6, cy + np.sin(t) * 8 + 6], fill=(178, 70, 58))
                d.ellipse([x0 - 4, cy - 4, x0 + 4, cy + 4], fill=(222, 178, 92))
    weave(p).save(OUT / "cloth_calico.png")
    p = new((36, 44, 74)) # Shirting: chalk stripes on navy.
    d = ImageDraw.Draw(p)
    for i in range(0, n, 32):
        d.line([i + 8, 0, i + 8, n], fill=(196, 190, 176), width=2)
        d.line([i + 14, 0, i + 14, n], fill=(150, 78, 66), width=1)
    weave(p).save(OUT / "cloth_stripe.png")
    p = new((150, 52, 46)) # Dotted Swiss.
    d = ImageDraw.Draw(p)
    for i in range(8):
        for j in range(8):
            cx, cy = i * 32 + (16 if j % 2 else 0) + 8, j * 32 + 16
            d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=(236, 226, 206))
    weave(p).save(OUT / "cloth_dots.png")
    a = np.zeros((n, n, 3)) # Herringbone tweed.
    zig = np.where((x // 32) % 2 == 0, x + y, y - x) // 4 % 2
    a[:] = (112, 92, 68)
    a[zig == 1] = (74, 62, 52)
    a += dice.normal(0, 12, (n, n, 1))
    fleck = dice.random((n, n)) > 0.992
    a[fleck] = (182, 116, 66)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT / "cloth_tweed.png")
    p = new((226, 214, 188)) # Mattress ticking.
    d = ImageDraw.Draw(p)
    for i in range(0, n, 64):
        for off, wide in ((6, 12), (24, 3), (32, 3), (42, 12)):
            d.rectangle([i + off, 0, i + off + wide - 1, n], fill=(66, 84, 112))
    weave(p).save(OUT / "cloth_ticking.png")


def quilt():
    """The society's quilt of nine-patch and star blocks, for when the club is hiding."""
    n, side = 1024, 128
    names = ["gingham", "calico", "stripe", "dots", "tweed", "ticking"]
    swatches = [Image.open(OUT / f"cloth_{q}.png") for q in names]
    p = Image.new("RGB", (n, 640), (222, 210, 184))
    for i in range(8):
        for j in range(5):
            x, y = i * side, j * side
            one, two = swatches[(i * 2 + j) % 6], swatches[(i + j * 3 + 1) % 6]
            if (i + j) % 2:
                s = side // 3
                for a in range(3):
                    for b in range(3):
                        p.paste((one if (a + b) % 2 == 0 else two).crop((0, 0, s + 1, s + 1)), (x + a * s, y + b * s))
            else:
                mask = Image.new("L", (side, side), 0)
                points = []
                for k in range(16):
                    t, r = k * np.pi / 8 - np.pi / 2, side * (0.47 if k % 2 == 0 else 0.24)
                    points.append((side / 2 + np.cos(t) * r, side / 2 + np.sin(t) * r))
                ImageDraw.Draw(mask).polygon(points, fill=255)
                p.paste(one.crop((0, 0, side, side)), (x, y), mask)
    d = ImageDraw.Draw(p)
    for i in range(9):
        d.line([i * side, 0, i * side, 640], fill=(120, 102, 84), width=2)
    for j in range(6):
        d.line([0, j * side, n, j * side], fill=(120, 102, 84), width=2)
    for i in range(0, n + 640, 32): # Quilting stitches.
        for t in range(0, 640, 14):
            d.line([i - t, t, i - t - 6, t + 6], fill=(240, 232, 212), width=1)
    p.save(OUT / "quilt.jpg", quality=88)


def street():
    """What is behind the shop's front door: a street, painted on brick by somebody in a hurry."""
    w, h = 512, 1152
    horizon, vanish = 560, 250
    a = np.zeros((h, w, 3))
    y = np.linspace(0, 1, horizon)[:, None]
    a[:horizon] = (np.array([28, 40, 82]) * (1 - y) + np.array([196, 122, 92]) * y)[:, None, :]
    a[horizon:] = (62, 58, 66)
    p = Image.fromarray(a.astype(np.uint8))
    d = ImageDraw.Draw(p)
    d.ellipse([318, 90, 372, 144], fill=(232, 220, 190))
    def to(x, y, t): return (x + (vanish - x) * t, y + (horizon - y) * t)
    shades = [(92, 60, 56), (72, 58, 76), (112, 78, 62), (60, 62, 84), (98, 70, 70)]
    for side, edge in ((-1, -260), (1, 770)):
        t = 0.0
        for i in range(5):
            t2 = t + (1 - t) * 0.33
            top = [-700, -420, -640, -380, -560][i if side < 0 else 4 - i]
            d.polygon([to(edge, top, t), to(edge, top, t2), to(edge, 1240, t2), to(edge, 1240, t)], fill=shades[(i + (side > 0) * 2) % 5])
            for floor in range(9):
                for win in range(4):
                    f = t + (t2 - t) * (0.12 + win * 0.23)
                    g = t + (t2 - t) * (0.24 + win * 0.23)
                    y0 = top + 60 + floor * 185
                    if y0 > 860:
                        continue
                    lit = (win * 7 + floor * 5 + i * 3) % 4 == 0
                    d.polygon([to(edge, y0, f), to(edge, y0, g), to(edge, y0 + 105, g), to(edge, y0 + 105, f)], fill=(240, 196, 116) if lit else (34, 38, 62))
            d.polygon([to(edge, 960, t + (t2 - t) * 0.1), to(edge, 960, t + (t2 - t) * 0.9), to(edge - side * 90, 1030, t + (t2 - t) * 0.9), to(edge - side * 90, 1030, t + (t2 - t) * 0.1)], fill=[(178, 74, 58), (206, 186, 140), (66, 96, 88)][i % 3])
            t = t2
    d.polygon([to(-160, 1240, 0), to(-160, 1240, 1), to(-40, 1240, 0)], fill=(134, 122, 116))
    d.polygon([to(670, 1240, 0), to(670, 1240, 1), to(560, 1240, 0)], fill=(134, 122, 116))
    for i in range(7):
        t, t2 = 1 - 0.72 ** i, 1 - 0.72 ** i * 0.86
        d.polygon([to(252, 1240, t), to(262, 1240, t), to(262, 1240, t2), to(252, 1240, t2)], fill=(196, 182, 150))
    for t in (0.18, 0.5, 0.72): # Street lamps.
        for x in (-60, 590):
            foot, head = to(x, 1220, t), to(x, 330, t)
            d.line([foot, head], fill=(26, 26, 36), width=max(int(10 * (1 - t)), 2))
            r = 30 * (1 - t)
            d.ellipse([head[0] - r, head[1] - r * 2, head[0] + r, head[1]], fill=(250, 226, 160))
    # One taxi, the wrong size.
    d.rounded_rectangle([286, 700, 402, 772], 14, fill=(214, 164, 62)); d.rounded_rectangle([306, 664, 382, 712], 12, fill=(214, 164, 62))
    d.rectangle([314, 674, 374, 702], fill=(40, 44, 66))
    for x in (292, 376):
        d.rectangle([x, 760, x + 20, 790], fill=(18, 18, 22)); d.ellipse([x + 2, 728, x + 18, 744], fill=(246, 230, 176))
    d.text((342, 652), "TAXI", font=font("sign", 20), fill=(26, 24, 30), anchor="mm")
    p = p.filter(ImageFilter.GaussianBlur(0.8))
    # Bricks under the paint.
    a = np.asarray(p, float) * (0.9 + 0.1 * dice.random((h, w, 1)))
    yy, xx = np.mgrid[0:h, 0:w]
    row = yy // 32
    joint = (yy % 32 < 3) | ((xx + row % 2 * 42) % 84 < 3)
    a[joint] *= 0.72
    tone = dice.uniform(0.9, 1.08, (40, 9))
    a *= tone[row, (xx + row % 2 * 42) // 84][..., None]
    def cloud(n): return np.asarray(Image.fromarray((dice.random((n * 9 // 4, n)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), float) / 255
    gone = cloud(12) * 0.6 + cloud(60) * 0.4 > 0.735 # Where it has flaked.
    a[gone & ~joint] = np.array([134, 80, 62])
    a *= 0.94 + 0.12 * dice.random((h, w, 1))
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT / "street.jpg", quality=88)


def sampler():
    """Needlework in cross-stitch. It gives the hours of the shop, which are not the hours of a shop."""
    w, h, s = 118, 150, 8
    cell = Image.new("RGB", (w, h), (226, 214, 186))
    d = ImageDraw.Draw(cell)
    d.fontmode = "1"
    tall, small = font("terminal", 16), font("terminal", 16)
    blue, coral, green = (36, 48, 96), (190, 88, 66), (78, 98, 70)
    for i in range(0, w, 6): # A border of diamonds.
        for y in (3, h - 4):
            for dx, dy in ((0, 0), (1, 1), (2, 0), (1, -1)):
                cell.putpixel((min(i + dx, w - 1), y + dy), coral)
    for j in range(3, h - 3, 6):
        for x in (2, w - 4):
            for dx, dy in ((0, 0), (1, 1), (1, -1), (2, 0)):
                cell.putpixel((min(x + dx, w - 1), j + dy), coral)
    for i, (text, color, f) in enumerate((("A STITCH", blue, tall), ("IN TIME", blue, tall), ("IS EIGHT", blue, tall), ("BARS REST", blue, tall))):
        d.text((w // 2, 20 + i * 17), text, font=f, fill=color, anchor="mm")
        if "M" in text: # The font's own is too narrow to tell from an N.
            x0 = round(w / 2 - f.getlength(text) / 2 + f.getlength(text[:text.index("M")]))
            y0 = 15 + i * 17
            d.rectangle([x0 - 1, y0 - 1, x0 + 7, y0 + 11], fill=(226, 214, 186))
            for y in range(10):
                for x in (0, 1, 5, 6): cell.putpixel((x0 + x, y0 + y), color)
            for x, y in ((2, 1), (4, 1), (2, 2), (3, 2), (4, 2), (3, 3), (3, 4)): cell.putpixel((x0 + x, y0 + y), color)
    for x in (22, 95): # Two birds and a house with one lit window.
        way = 1 if x < 50 else -1
        d.polygon([(x - 7 * way, 104), (x + 5 * way, 98), (x + 8 * way, 101), (x + 3 * way, 108)], fill=green)
        cell.putpixel((x + 5 * way, 100), blue)
    d.rectangle([46, 100, 72, 122], fill=coral); d.polygon([(43, 100), (59, 86), (75, 100)], fill=blue)
    for wx in (50, 64):
        d.rectangle([wx, 104, wx + 4, 109], fill=(236, 190, 92) if wx == 64 else blue)
    d.rectangle([57, 112, 61, 122], fill=blue)
    d.line([10, 123, w - 11, 123], fill=green)
    d.text((w // 2, 134), "D.P. 1931", font=small, fill=green, anchor="mm")
    big = Image.new("RGB", (w * s, h * s), (214, 202, 174))
    db = ImageDraw.Draw(big)
    ground = (226, 214, 186)
    for y in range(h):
        for x in range(w):
            c = cell.getpixel((x, y))
            x0, y0 = x * s, y * s
            if c == ground:
                db.point((x0, y0), fill=(188, 174, 146))
            else:
                dark = tuple(int(v * 0.8) for v in c)
                db.line([x0 + 1, y0 + 1, x0 + s - 1, y0 + s - 1], fill=dark, width=3); db.line([x0 + s - 1, y0 + 1, x0 + 1, y0 + s - 1], fill=c, width=3)
    big.resize((w * s // 2 * 2 // 1 * 3 // 4, h * s * 3 // 4), Image.LANCZOS).save(OUT / "sampler.jpg", quality=88)


def dust():
    """Gray fluff on clear, for the tops of things."""
    n = 256
    y, x = np.mgrid[0:n, 0:n]
    cloud = np.asarray(Image.fromarray((dice.random((32, 32)) * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC), float) / 255
    r = np.hypot(x - n / 2, y - n / 2) / (n / 2)
    alpha = np.clip(1 - r, 0, 1) ** 1.5 * (0.35 + 0.65 * cloud)
    a = np.zeros((n, n, 4), np.uint8)
    a[..., :3] = (196, 188, 172)
    a[..., 3] = alpha * 255
    Image.fromarray(a).save(OUT / "dust.png")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    cloths(); quilt(); street(); sampler(); dust()
    if not (OUT / "pattern_7.jpg").exists():
        fetch()
