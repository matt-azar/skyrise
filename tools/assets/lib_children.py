#!/usr/bin/env python3
"""Fetches and cuts out the pictures in Mrs. Adeyemi's room at the Lanthorn Library.

  tools/assets/lib_children.py [popup] [story] [walls] [stamps] [hands] [frieze] [flip]

Everything comes from books printed before 1931 (Project Gutenberg and archive.org) and from the
Art Institute of Chicago and the Cleveland Museum of Art, which give theirs away (CC0). Sources
are kept in $LIB_CHILDREN_CACHE. Needs Pillow, numpy, scipy and opencv-python-headless.
Afterwards run tools/assets/compress.py art/grand_library/children.
"""
import io, json, math, os, re, sys, time, urllib.error, urllib.parse, urllib.request, zipfile
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/grand_library/children"
CACHE = Path(os.environ.get("LIB_CHILDREN_CACHE", "/tmp/lib_children"))
SPREADS = ROOT / "data/grand_library/children_popup.json"
AIC = {"pennell": "fac677c6-15da-84db-da81-903d52e33041", "liberty": "ad6bf041-7ba1-849a-589c-07fa3ca1e177"}
GUTENBERG = "https://www.gutenberg.org/cache/epub/{0}/pg{0}-h.zip"


def get(url: str) -> bytes:
    for tries in range(7):
        try:
            time.sleep(1)
            return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0 (generic client)"}), timeout=120).read()
        except urllib.error.HTTPError as error:
            if error.code not in (429, 503) or tries == 6:
                raise
            time.sleep(max(int(error.headers.get("Retry-After") or 0), 10 * (tries + 1)))


def kept(name: str, url: str) -> Path:
    path = CACHE / name
    if not path.exists():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(get(url))
    return path


def book(number: int, name: str) -> Image.Image:
    """A picture out of a book at Project Gutenberg."""
    packed = zipfile.ZipFile(kept(f"pg{number}.zip", GUTENBERG.format(number)))
    found = next(n for n in packed.namelist() if n.endswith("/" + name))
    picture = Image.open(io.BytesIO(packed.read(found)))
    return picture.convert("RGB")


def page(item: str, number: int, wide: int = 2400) -> Image.Image:
    """A page of a book at archive.org."""
    return Image.open(kept(f"{item}_{number}.jpg", f"https://archive.org/download/{item}/page/n{number}_w{wide}.jpg")).convert("RGB")


def aic(name: str) -> Image.Image:
    return Image.open(kept(f"{name}.jpg", f"https://www.artic.edu/iiif/2/{AIC[name]}/full/1686,/0/default.jpg")).convert("RGB")


def crane(n: int) -> Image.Image: return page("LittleRedRiding00Cran", n, 1400)
def alice(n: int) -> Image.Image: return page("the-nursery-alice", n)
def rackham(name: str) -> Image.Image: return book(25451, name)
def font(name: str, size: int) -> ImageFont.FreeTypeFont: return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)
def rgb(color: str) -> tuple[int, int, int]: return tuple(int(color[i:i + 2], 16) for i in (0, 2, 4))


# ---- Scissors. Everything cut out is an RGBA picture.

def mask_of(size, polygon, scale=1.0, offset=(0, 0)) -> np.ndarray:
    sheet = Image.new("L", size)
    ImageDraw.Draw(sheet).polygon([((x - offset[0]) * scale, (y - offset[1]) * scale) for x, y in polygon], fill=255)
    return np.asarray(sheet) > 0


def with_alpha(picture: Image.Image, mask: np.ndarray, soft=1.0) -> Image.Image:
    alpha = ndimage.gaussian_filter(mask.astype(float), soft)
    out = picture.convert("RGBA")
    out.putalpha(Image.fromarray((np.clip((alpha - 0.25) * 2, 0, 1) * 255).astype("uint8")))
    return out


def snip(picture: Image.Image, polygon, scale=1.0, offset=(0, 0), refine=False, wide=900) -> Image.Image:
    """Cuts along a polygon. With `refine`, finds the figure's own edge inside it."""
    points = np.array([((x - offset[0]) * scale, (y - offset[1]) * scale) for x, y in polygon])
    pad = 14 if refine else 2
    x0, y0 = np.maximum(points.min(0) - pad, 0).astype(int)
    x1, y1 = np.minimum(points.max(0) + pad, picture.size).astype(int)
    part = picture.crop((x0, y0, x1, y1))
    k = min(1.0, wide / part.width)
    part = part.resize((round(part.width * k), round(part.height * k)), Image.LANCZOS)
    mask = mask_of(part.size, (points - (x0, y0)) * k)
    if refine:
        sure = ndimage.binary_erosion(mask, iterations=max(6, part.width // 45))
        state = np.where(mask, np.where(sure, cv2.GC_FGD, cv2.GC_PR_FGD), cv2.GC_BGD).astype("uint8")
        cv2.grabCut(np.asarray(part)[:, :, ::-1].copy(), state, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK)
        mask = largest(ndimage.binary_opening(np.isin(state, (1, 3)), iterations=2))
        mask = ndimage.binary_fill_holes(mask)
    return trim(with_alpha(part, mask))


def largest(mask: np.ndarray) -> np.ndarray:
    marks, count = ndimage.label(mask)
    return marks == 1 + np.argmax(ndimage.sum(mask, marks, range(1, count + 1))) if count else mask


def off_white(picture: Image.Image, wide=900, level=236, holes=0) -> Image.Image:
    """Takes away the white paper that reaches the edge, and white holes bigger than `holes` pixels."""
    k = min(1.0, wide / picture.width)
    picture = picture.resize((round(picture.width * k), round(picture.height * k)), Image.LANCZOS)
    white = np.asarray(picture).min(2) > level
    white = ndimage.binary_opening(white, iterations=1)
    marks, count = ndimage.label(white)
    edge = set(np.unique(np.concatenate([marks[0], marks[-1], marks[:, 0], marks[:, -1]]))) - {0}
    gone = np.isin(marks, list(edge))
    if holes:
        sizes = ndimage.sum(white, marks, range(count + 1))
        gone |= sizes[marks] > holes
        gone &= white
    mask = ~ndimage.binary_dilation(gone)
    return trim(with_alpha(picture, ndimage.binary_opening(mask, iterations=1)))


def ink(picture: Image.Image, color: str, k=4, within=None, paper=None, gone=()) -> Image.Image:
    """Drawn in black: takes the paper away and paints the ink. `paper` keeps enclosed paper in a color."""
    gray = ImageOps.autocontrast(picture.convert("L"))
    if gone:
        draw = ImageDraw.Draw(gray)
        for area in gone:
            draw.rectangle(area, fill=255)
    big = gray.resize((gray.width * k, gray.height * k), Image.BICUBIC).filter(ImageFilter.GaussianBlur(k * 0.55))
    dark = np.clip((140 - np.asarray(big).astype(float)) / 40 + 0.5, 0, 1)
    sheet = np.zeros((*dark.shape, 4), "uint8")
    sheet[:, :, :3] = rgb(color)
    sheet[:, :, 3] = dark * 255
    if paper:
        light = dark < 0.5
        wall = ndimage.binary_opening(~light, iterations=k * 2) # Whatever is under a roof is a room.
        inside = light & (np.cumsum(wall, 0) > 0) & (np.cumsum(wall[:, ::-1], 1)[:, ::-1] > 0) & (np.cumsum(wall, 1) > 0)
        under = np.zeros_like(sheet); under[inside] = (*rgb(paper), 255)
        soft = dark[:, :, None]
        kept_in = ndimage.binary_dilation(inside, iterations=k)
        sheet[:, :, :3] = np.where(kept_in[:, :, None], np.array(rgb(color)) * soft + np.array(rgb(paper)) * (1 - soft), sheet[:, :, :3])
        sheet[:, :, 3] = np.where(kept_in, 255, sheet[:, :, 3])
    return trim(Image.fromarray(sheet))


def trim(picture: Image.Image) -> Image.Image:
    return picture.crop(picture.getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox())


def rim(picture: Image.Image, width: int, color="f2e8cf") -> Image.Image:
    """The narrow edge of plain paper that scissors leave."""
    big = Image.new("RGBA", (picture.width + 2 * width, picture.height + width), rgb(color) + (0,))
    big.alpha_composite(picture, (width, width))
    alpha = np.asarray(big.getchannel("A")) > 100
    grown = ndimage.distance_transform_edt(~alpha) <= width
    grown = ndimage.binary_fill_holes(ndimage.binary_closing(grown, iterations=2)) if width > 8 else grown
    under = with_alpha(Image.new("RGB", big.size, rgb(color)), grown)
    under.alpha_composite(big)
    return under


def fit(picture: Image.Image, wide: int) -> Image.Image:
    return picture.resize((wide, round(picture.height * wide / picture.width)), Image.LANCZOS)


def canvas(wide: int, high: int) -> Image.Image: return Image.new("RGBA", (wide, high), (0, 0, 0, 0))


def flat(picture: Image.Image, k: int) -> Image.Image:
    """Makes a small picture in flat colors larger without its dots."""
    small = cv2.bilateralFilter(np.asarray(picture)[:, :, ::-1].copy(), 7, 26, 5)
    big = cv2.resize(small, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
    big = cv2.bilateralFilter(big, 9, 34, 7)
    return Image.fromarray(big[:, :, ::-1]).filter(ImageFilter.UnsharpMask(5, 90, 2))


def mirrored(half: Image.Image, wide: int, high: int) -> Image.Image:
    both = canvas(half.width * 2 - 2, half.height)
    both.alpha_composite(half, (0, 0)); both.alpha_composite(half.transpose(Image.FLIP_LEFT_RIGHT), (half.width - 2, 0))
    return both.resize((wide, high), Image.LANCZOS)


def tint(picture: Image.Image, low: str, high: str) -> Image.Image:
    alpha = picture.getchannel("A") if picture.mode == "RGBA" else None
    out = ImageOps.colorize(ImageOps.autocontrast(picture.convert("L"), cutoff=1), rgb(low), rgb(high)).convert("RGBA")
    if alpha:
        out.putalpha(alpha)
    return out


# ---- The pop-up book. Sizes are in meters, places on the page [x from the spine, z toward the reader].
PAGE = (1.9, 3.0)


def deck_cards() -> list[Image.Image]:
    """Cards out of Tenniel's shower, each laid flat."""
    sheet, k = alice(75), 3.1667
    corners = [[(172, 98), (219, 117), (182, 205), (133, 185)], [(120, 205), (170, 222), (140, 300), (88, 285)], [(118, 285), (170, 300), (135, 412), (85, 395)],
               [(268, 535), (322, 545), (300, 655), (250, 645)], [(185, 528), (247, 540), (225, 645), (175, 640)], [(280, 85), (324, 103), (290, 170), (243, 152)],
               [(690, 122), (736, 120), (742, 198), (694, 196)], [(745, 215), (790, 213), (802, 290), (760, 295)], [(37, 585), (125, 600), (92, 808), (10, 795)]]
    out = []
    for quad in corners:
        four = np.float32([(950 + x * k, 1200 + y * k) for x, y in quad])
        flat_card = cv2.warpPerspective(np.asarray(sheet), cv2.getPerspectiveTransform(four, np.float32([(0, 0), (150, 0), (150, 210), (0, 210)])), (150, 210))
        card = Image.fromarray(flat_card).convert("RGBA")
        ImageDraw.Draw(card).rectangle((0, 0, 149, 209), outline=(40, 30, 28, 255), width=3)
        out.append(card)
    return out


def without_red(picture: Image.Image) -> Image.Image:
    """Paints out a corner of Riding Hood's cloak with the ground beside it."""
    a = np.asarray(picture).copy(); c = a[:, :, :3].astype(int)
    red = (c[:, :, 0] > 170) & (c[:, :, 0] - c[:, :, 1] > 85) & (c[:, :, 0] - c[:, :, 2] > 100)
    red = ndimage.binary_opening(red, iterations=3)
    red = ndimage.binary_dilation(red, iterations=9)
    if red.any():
        ys, xs = np.nonzero(red); good = np.argwhere(~red & (a[:, :, 3] > 200) & (np.arange(a.shape[0])[:, None] > ys.min()))
        shift = max(np.ptp(xs) + 12, 30)
        for y, x in zip(ys, xs): # The same height, a cloak's width to the side
            for to in (x + shift, x - shift, x + shift // 2, x - shift // 2):
                if 0 <= to < a.shape[1] and not red[y, to] and a[y, to, 3] > 200: a[y, x] = a[y, to]; break
            else: a[y, x, :3] = a[tuple(good[(y * 7 + x * 3) % len(good)])][:3]
    return Image.fromarray(a)


def wood() -> dict:
    three, two, four = crane(5), crane(2), crane(8)
    s = three.width / 700
    def p(points, off): return [(x * 1.05 - off, y * 1.05) for x, y in points]
    # The trees on the hill, with the sky cut away
    strip = three.crop([round(v * s) for v in (16 + 32, 204, 662 - 32 + 28, 425)])
    a = np.asarray(strip).astype(int)
    sky = (a.min(2) > 172) & (a.max(2) - a.min(2) < 52)
    sky[int(strip.height * 0.68):] = False
    sky = ndimage.binary_opening(sky, iterations=1)
    hill = without_red(with_alpha(strip, ~sky, 0.8))
    # Riding Hood kneels in the middle of it; the left of the hill, mirrored, stands in for her
    gap = (int(120 * s), int(268 * s)); w = hill.width
    patch = hill.crop((0, int(hill.height * 0.6), int(148 * s), hill.height)).transpose(Image.FLIP_LEFT_RIGHT)
    hill.paste(patch, (gap[0], int(hill.height * 0.6)))
    back = fit(hill, 1500)
    # Two great trees that meet overhead: Crane's beech with Rackham's leaves
    trunk = snip(three, p([(1048, 196), (1112, 196), (1108, 300), (1112, 410), (1130, 450), (1185, 475), (1000, 478), (1045, 440), (1058, 400), (1052, 300)], 700), s, wide=700)
    trunk = without_red(trunk)
    leaves = snip(three, p([(1086, 200), (1190, 198), (1192, 250), (1150, 262), (1112, 262), (1084, 240)], 700), s, wide=500)
    more = snip(three, p([(714, 199), (800, 199), (798, 262), (760, 275), (716, 262)], 700), s, wide=500)
    arch = canvas(1500, 1010)
    tree = trunk.resize((300, 900), Image.LANCZOS)
    dice = np.random.default_rng(4)
    arch.alpha_composite(tree, (40, 110)); arch.alpha_composite(tree.transpose(Image.FLIP_LEFT_RIGHT), (1160, 110))
    for i in range(46):
        t = dice.uniform(0, 1); x = 1500 * t; y = 120 + 130 * abs(2 * t - 1) ** 2.2 + dice.uniform(-90, 75)
        piece = fit((leaves, more)[i % 2], int(dice.uniform(230, 330))).rotate(dice.uniform(-16, 16), expand=True, resample=Image.BICUBIC)
        if i % 3 == 0: piece = piece.transpose(Image.FLIP_LEFT_RIGHT)
        px, py = int(np.clip(x - piece.width / 2, 0, 1500 - piece.width)), int(max(0, y - piece.height / 2))
        arch.alpha_composite(piece, (px, py))
    wolf = snip(two, [(485, 603), (500, 640), (560, 625), (610, 635), (625, 600), (610, 588), (640, 582), (750, 592), (800, 540), (860, 505), (905, 496), (938, 515), (940, 580), (915, 650), (890, 700), (870, 725), (890, 780), (898, 830), (875, 868), (830, 868), (805, 850), (812, 900), (835, 965), (832, 982), (790, 972), (780, 985), (782, 1010), (768, 1024), (750, 1005), (745, 965), (700, 950), (695, 980), (705, 1020), (745, 1060), (775, 1100), (774, 1135), (745, 1145), (705, 1148), (690, 1120), (680, 1105), (682, 1180), (672, 1240), (695, 1330), (690, 1380), (712, 1480), (705, 1550), (712, 1640), (700, 1720), (706, 1890), (690, 1900), (668, 1840), (660, 1700), (668, 1600), (655, 1530), (650, 1450), (660, 1400), (632, 1310), (640, 1230), (635, 1150), (625, 1190), (580, 1180), (560, 1330), (585, 1440), (580, 1540), (545, 1620), (500, 1690), (430, 1740), (440, 1780), (500, 1840), (560, 1860), (520, 1880), (440, 1870), (370, 1800), (312, 1730), (340, 1690), (400, 1640), (385, 1560), (350, 1560), (340, 1640), (310, 1650), (300, 1700), (330, 1800), (385, 1900), (395, 1945), (330, 1950), (310, 1900), (260, 1800), (230, 1720), (190, 1770), (175, 1850), (90, 1880), (75, 1850), (150, 1790), (175, 1700), (185, 1600), (160, 1640), (130, 1590), (110, 1500), (95, 1330), (105, 1190), (125, 1080), (155, 1050), (155, 950), (180, 830), (230, 770), (280, 690), (340, 650), (420, 650)])
    girl = snip(two, p([(436, 340), (446, 306), (480, 302), (535, 315), (554, 372), (546, 402), (598, 522), (562, 538), (588, 660), (560, 698), (532, 690), (528, 735), (548, 788), (520, 798), (494, 748), (482, 742), (474, 822), (426, 828), (440, 742), (394, 738), (400, 645), (314, 642), (318, 598), (342, 480), (398, 408), (438, 396)], 0), s, refine=True)
    pick = snip(three, p([(880, 345), (930, 332), (985, 332), (1035, 365), (1030, 420), (1120, 540), (1116, 570), (1150, 680), (1255, 780), (1220, 806), (1140, 800), (1130, 826), (1090, 800), (880, 795), (840, 680), (850, 610), (790, 600), (785, 520), (850, 505), (905, 440), (885, 400)], 700), s, refine=True)
    bed = snip(four, [((x * 1.05 - 1400), y * 1.05) for x, y in [(1782, 384), (1790, 372), (1922, 372), (1922, 640), (1782, 640)]], four.width / 700, wide=500)
    fence = bed
    low = bed.crop((0, int(bed.height * 0.42), bed.width, bed.height)); w, h = low.size # The flowers alone
    low = with_alpha(low.convert("RGB"), mask_of(low.size, [(0, h), (0, h * 0.2), (w * 0.08, 0), (w * 0.2, h * 0.12), (w * 0.3, h * 0.02), (w * 0.42, h * 0.16), (w * 0.52, h * 0.05), (w * 0.64, h * 0.2), (w * 0.76, h * 0.06), (w * 0.88, h * 0.1), (w, h * 0.25), (w, h)]))
    row = canvas(2 * w, h); row.alpha_composite(low, (0, 0)); row.alpha_composite(low.transpose(Image.FLIP_LEFT_RIGHT), (w, 0))
    return {"title": "The Wood", "by": "Pictures by Walter Crane, 1875.", "ground": ("a9a676", "5d6b3c"),
        "words": [["Out set Riding Hood, so obliging and sweet,", "   And she met a great Wolf in the wood,", "Who began most politely the maiden to greet,", "   In as tender a voice as he could."],
                  ["Off he ran, and Red Riding Hood went on her way,", "   But often she lingered and played,", "And made as she went quite a pretty nosegay", "   With the wild flowers that grew in the glade."]],
        "pieces": [dict(id="hill", art=rim(back, 5), kind="v", z=-1.2, lean=-80, size=3.6), dict(id="arch", art=rim(arch, 5), kind="v", z=0.95, lean=82, size=3.6),
            dict(id="fence", art=rim(trim(fence), 5), kind="flap", at=[1.4, -0.35], turn=-24, size=0.75, fold=1),
            dict(id="wolf", art=rim(wolf, 7), kind="flap", at=[-1.0, -0.05], turn=14, size=0.98, fold=-1, tab={"move": "bow", "words": ["Pull the tab", "Push the tab back"], "sound": "growl"}),
            dict(id="girl", art=rim(girl, 7), kind="flap", at=[1.0, 0.2], turn=-14, size=0.72, fold=-1), dict(id="picking", art=rim(pick, 7), kind="flap", at=[1.25, 1.32], turn=-10, size=0.8, fold=-1),
            dict(id="flowers", art=rim(row, 5), kind="flap", fold=-1, at=[-1.15, 1.36], turn=8, size=0.95)]}


def court() -> dict:
    ten, k = alice(10), 2750 / 900
    def q(points): return [(950 + x * k, 1050 + y * k) for x, y in points]
    bench = ten.crop((965, 1062, 3650, 3000)); bench = fit(bench, 1500).convert("RGBA")
    w, h = bench.size # A gable over the bench
    top = canvas(w, h + 190); wall = fit(ten.crop((965, 3010, 3650, 3330)), w).convert("RGBA").resize((w, 200))
    top.alpha_composite(wall, (0, 0)); top.alpha_composite(bench, (0, 190))
    m = Image.new("L", top.size); d = ImageDraw.Draw(m)
    d.polygon([(0, 190), (150, 190), (150, 150), (430, 110), (w / 2, 0), (w - 430, 110), (w - 150, 150), (w - 150, 190), (w, 190), (w, h + 190), (0, h + 190)], fill=255)
    top.putalpha(m); d = ImageDraw.Draw(top)
    d.line([(0, 190), (150, 190), (150, 150), (430, 110), (w / 2, 4), (w - 430, 110), (w - 150, 150), (w - 150, 190), (w, 190)], fill=(196, 134, 48, 255), width=14)
    knave = snip(ten, q([(58, 652), (150, 636), (215, 688), (225, 748), (272, 765), (350, 820), (360, 920), (314, 960), (304, 1052), (290, 1092), (274, 1102), (294, 1210), (340, 1257), (258, 1266), (222, 1130), (190, 1130), (164, 1268), (98, 1264), (134, 1200), (128, 1100), (98, 1055), (56, 1042), (72, 940), (108, 920), (92, 880), (60, 810), (82, 760)]), refine=True, wide=640)
    table = snip(ten, q([(330, 868), (578, 868), (580, 800), (540, 765), (580, 696), (650, 725), (765, 768), (806, 860), (812, 1000), (738, 1010), (744, 1150), (640, 1152), (640, 1118), (326, 1118)]), wide=900)
    lady, k = alice(75), 2850 / 900
    def r(points): return [(950 + (x - 900) * k, 1200 + y * k) for x, y in points]
    girl = snip(lady, r([(1258, 330), (1306, 236), (1368, 176), (1404, 174), (1422, 228), (1390, 244), (1334, 274), (1324, 312), (1348, 345), (1376, 332), (1404, 342), (1445, 245), (1500, 232), (1572, 246), (1628, 310), (1696, 430), (1704, 520), (1652, 594), (1560, 584), (1500, 612), (1534, 660), (1592, 830), (1590, 922), (1502, 934), (1492, 1000), (1474, 1090), (1520, 1132), (1430, 1134), (1420, 1105), (1326, 1120), (1302, 1168), (1264, 1122), (1288, 1080), (1318, 942), (1256, 926), (1286, 734), (1234, 720), (1250, 620), (1318, 556), (1352, 580), (1362, 480), (1328, 424), (1346, 404), (1276, 382)]), refine=True, wide=760)
    roses = off_white(alice(62).crop((1350, 1180, 3300, 3700)), 900)
    cat_page = alice(54).copy(); d = ImageDraw.Draw(cat_page); d.rectangle((2060, 2600, 4400, 5200), fill="white"); d.rectangle((2180, 2560, 2700, 2700), fill="white"); d.rectangle((900, 4760, 1130, 5000), fill="white")
    cat = off_white(cat_page.crop((880, 930, 3860, 5080)), 1000, holes=260)
    rabbit = off_white(alice(21).crop((1500, 780, 3040, 2900)), 640)
    cards = deck_cards()
    arc = canvas(1500, 1000); d = ImageDraw.Draw(arc); dice = np.random.default_rng(3)
    for ring, (rx, ry, count) in enumerate(((690, 820, 19), (560, 640, 13))):
        points = [(750 + rx * math.cos(math.pi * i / 80), 985 - ry * math.sin(math.pi * i / 80) + (0 if ring else 0)) for i in range(81)]
        d.line(points, fill=(232, 220, 190, 255), width=9)
        for i in range(count):
            t = math.pi * (i + 0.5) / count; x, y = 750 + rx * math.cos(t), 985 - ry * math.sin(t)
            card = cards[int(dice.integers(len(cards)))].resize((106, 148) if ring == 0 else (92, 128), Image.LANCZOS).rotate(math.degrees(t) - 90 + dice.uniform(-38, 38), expand=True, resample=Image.BICUBIC)
            arc.alpha_composite(card, (int(np.clip(x - card.width / 2, 0, 1500 - card.width)), int(np.clip(y - card.height / 2, 0, 1000 - card.height))))
    return {"title": "The Court", "by": "Pictures by John Tenniel, colored for The Nursery “Alice,” 1890.", "ground": ("c9a06a", "9c3a2c"),
        "words": [["“Who cares for you?” said Alice, (she had grown", "to her full size by this time.) “You’re nothing but", "a pack of cards!”"], ["At this the whole pack rose up into the air, and", "came flying down upon her"]],
        "pieces": [dict(id="bench", art=rim(top, 5), kind="v", z=-1.2, lean=-80, size=3.3), dict(id="cards", art=rim(arc, 3), kind="v", z=0.95, lean=83, size=3.6, tab={"move": "rise", "words": ["Lift the pack", "Let it fall"], "sound": "cards"}),
            dict(id="table", art=rim(table, 6), kind="flap", at=[0.95, -0.6], turn=-10, size=1.25, fold=1), dict(id="knave", art=rim(knave, 6), kind="flap", at=[-0.9, -0.55], turn=8, size=0.62, fold=1),
            dict(id="cat", art=rim(cat, 6), kind="flap", at=[1.25, 0.42], turn=-30, size=1.22, fold=-1), dict(id="roses", art=rim(roses, 6), kind="flap", at=[-1.3, 0.4], turn=30, size=1.0, fold=-1),
            dict(id="alice", art=rim(girl, 7), kind="flap", at=[-0.95, 1.3], turn=10, size=0.66, fold=-1), dict(id="rabbit", art=rim(rabbit, 7), kind="flap", at=[1.35, 1.34], turn=-16, size=0.62, fold=-1)]}


def briar() -> dict:
    night, dusk, green, rose, glow = "1c2340", "2c3558", "2f4a3c", "b8425a", "f0b250"
    left, right = ink(rackham("i063.png"), night, 4, paper=glow), ink(rackham("i064.png"), night, 4, paper=glow)
    high = max(left.height, right.height)
    castle = canvas(left.width + right.width - 24, high)
    castle.alpha_composite(right, (left.width - 24, high - right.height)); castle.alpha_composite(left, (0, high - left.height))
    hedge = ink(rackham("i074.png"), green, 3); hedge = ImageOps.contain(hedge, (900, 1000))
    half = canvas(760, 1000); half.alpha_composite(hedge.resize((760, 1000), Image.LANCZOS))
    thorn = ink(rackham("i065.png"), rose, 3); thorn = thorn.resize((720, 1000), Image.LANCZOS)
    briars = canvas(1500, 1000)
    briars.alpha_composite(half, (0, 0)); briars.alpha_composite(half.transpose(Image.FLIP_LEFT_RIGHT), (740, 0))
    roses = canvas(1500, 1000)
    roses.alpha_composite(thorn, (780, 0)); roses.alpha_composite(thorn.transpose(Image.FLIP_LEFT_RIGHT), (0, 0))
    guard = ink(rackham("i090.png"), dusk, 4, gone=[(0, 0, 14, 250)])
    prince = ink(rackham("i079.png").crop((0, 20, 122, 283)), night, 5)
    cook = ink(rackham("i048.png"), dusk, 4)
    horn = ink(rackham("i045.png"), "7a2f3f", 4)
    cat = ink(rackham("i071.png"), night, 5)
    return {"title": "The Hedge of Thorns", "by": "Pictures by Arthur Rackham, 1920.", "ground": ("cdb98e", "44604a"),
        "words": [["Then round about that place there grew a hedge", "of thorns thicker every year, until at last the", "whole castle was hidden from view, and nothing", "of it could be seen but the vane on the roof."],
                  ["Then said the young man, “Nevertheless, I do", "not fear to try; I shall win through and see", "the lovely Rosamond.”"]],
        "pieces": [dict(id="castle", art=castle, kind="v", z=-1.2, lean=-80, size=3.6, glow=1), dict(id="briars", art=rim(briars, 3, "c9c9a4"), kind="v", z=0.92, lean=82, size=3.6, tab={"move": "part", "words": ["Part the thorns", "Let them close"], "sound": "thorns"}),
            dict(id="roses", art=rim(roses, 3, "f0d8d0"), kind="v", z=1.24, lean=84, size=3.6),
            dict(id="guard", art=rim(guard, 7), kind="flap", at=[-1.12, -0.3], turn=16, size=1.15, fold=-1), dict(id="cook", art=rim(cook, 7), kind="flap", at=[1.12, -0.25], turn=-18, size=1.1, fold=-1),
            dict(id="prince", art=rim(prince, 7), kind="flap", at=[0.95, 1.38], turn=-8, size=0.55, fold=-1), dict(id="horn", art=rim(horn, 7), kind="flap", at=[-1.3, 0.35], turn=20, size=0.72, fold=-1), dict(id="cat", art=rim(cat, 6), kind="flap", at=[1.4, 0.5], turn=-12, size=0.55, fold=-1)]}


def sea() -> dict:
    plate = book(47285, "i_016fp.jpg"); k, u = 4, 405 / 800
    big = flat(plate, k); s = k * u
    whole = [(74, 66), (738, 66), (738, 908), (74, 908)]
    # The whale: the plate shows one fluke, so its mirror image makes the other
    fluke = snip(big, [(75, 285), (110, 240), (150, 200), (196, 162), (188, 230), (170, 300), (140, 350), (100, 400), (75, 420)], s, wide=500)
    body = snip(big, [(76, 420), (104, 398), (150, 350), (225, 336), (310, 336), (390, 356), (448, 395), (400, 440), (330, 494), (240, 540), (160, 568), (76, 582)], s, wide=900)
    whale = canvas(1500, 960)
    hull = body.crop((int(body.width * 0.2), 0, body.width, int(body.height * 0.74)))
    hull = hull.resize((820, 470), Image.LANCZOS)
    whale.alpha_composite(hull, (640, 520)); whale.alpha_composite(hull.transpose(Image.FLIP_LEFT_RIGHT), (60, 520))
    ImageDraw.Draw(whale).ellipse((250, 540, 1250, 1500), fill=(58, 56, 44, 255))
    whale.alpha_composite(hull.transpose(Image.FLIP_LEFT_RIGHT).crop((0, 0, 700, 470)), (80, 520)); whale.alpha_composite(hull.crop((120, 0, 820, 470)), (720, 520))
    tail = fluke.resize((330, 700), Image.LANCZOS)
    flukes = canvas(700, 760)
    flukes.alpha_composite(tail, (350, 30)); flukes.alpha_composite(tail.transpose(Image.FLIP_LEFT_RIGHT), (20, 30))
    ImageDraw.Draw(flukes).polygon([(300, 760), (330, 500), (350, 420), (370, 500), (400, 760)], fill=(34, 26, 20, 255))
    # The great wave, and the smaller ones below it
    wave = snip(big, [(738, 224), (738, 640), (600, 640), (470, 606), (350, 610), (76, 606), (76, 596), (180, 572), (300, 520), (400, 442), (450, 396), (520, 330), (600, 270), (680, 236)], s, wide=1100)
    crest = canvas(1500, 760)
    w1 = wave.resize((1000, 640), Image.LANCZOS)
    crest.alpha_composite(w1.transpose(Image.FLIP_LEFT_RIGHT), (0, 120)); crest.alpha_composite(w1, (500, 120))
    low = snip(big, [(76, 612), (180, 600), (270, 636), (350, 612), (440, 640), (520, 606), (640, 600), (738, 632), (738, 780), (76, 780)], s, wide=1300)
    low = mirrored(low.crop((0, 0, int(low.width * 0.55), low.height)), 1500, 400)
    front = snip(big, [(76, 745), (130, 750), (200, 790), (300, 770), (360, 790), (380, 850), (470, 830), (610, 800), (738, 850), (738, 908), (76, 908)], s, wide=1300)
    front = mirrored(front.crop((0, 0, int(front.width * 0.48), front.height)), 1300, 330)
    boat = snip(big, [(406, 772), (470, 756), (500, 742), (440, 676), (452, 668), (506, 720), (560, 690), (606, 668), (616, 640), (640, 644), (646, 690), (628, 700), (612, 760), (590, 818), (480, 822), (452, 830), (440, 806), (468, 792), (408, 782)], s, wide=620)
    diver = snip(big, [(404, 258), (440, 246), (470, 236), (492, 262), (474, 300), (462, 300), (450, 276), (410, 270)], s, wide=300)
    return {"title": "The Island That Was Not", "by": "Pictures by Edmund Dulac, 1914.", "ground": ("9fb0a4", "22405a"),
        "words": [["“For this that ye think is an island is not such. It is", "a mighty fish lying entranced in sleep on the", "surface of the sea since times of old, and trees", "have grown upon it;"], ["but your fires and your frolicking have awakened", "it, and lo! it moves;”"]],
        "pieces": [dict(id="tail", art=rim(flukes, 6), kind="v", z=-1.36, lean=-85, size=1.7, tab={"move": "dive", "words": ["Wake the island", "Let it sleep"], "sound": "whale"}), dict(id="whale", art=rim(whale, 6), kind="v", z=-1.05, lean=-80, size=3.3),
            dict(id="wave", art=rim(crest, 5), kind="v", z=0.42, lean=82, size=3.6), dict(id="low", art=rim(low, 5), kind="v", z=1.0, lean=82, size=3.5),
            dict(id="boat", art=rim(boat, 6), kind="flap", at=[1.0, -0.1], turn=-16, size=1.2, fold=-1), dict(id="diver", art=rim(diver, 6), kind="flap", at=[-1.0, -0.2], turn=14, size=0.55, fold=-1), dict(id="front", art=rim(front, 5), kind="v", z=1.42, lean=84, size=2.4)]}


def city() -> dict:
    view = aic("pennell"); u = 1686 / 560
    def q(points): return [(x * u, (y - 1000) * u) for x, y in points]
    towers = snip(view, q([(44, 1300), (46, 1145), (56, 1130), (64, 1145), (78, 1130), (90, 1148), (104, 1150), (120, 1168), (124, 1186), (147, 1186), (150, 1240), (224, 1240), (232, 1168), (250, 1160), (256, 1120), (268, 1104), (284, 1108), (292, 1080), (304, 1050), (309, 1025), (315, 1050), (328, 1075), (330, 1200), (342, 1215), (364, 1208), (388, 1215), (398, 1245), (416, 1246), (430, 1228), (450, 1240), (456, 1252), (466, 1250), (468, 1135), (514, 1132), (518, 1205), (544, 1206), (544, 1310), (516, 1300), (470, 1304), (446, 1326), (44, 1326)]), wide=1500)
    near = snip(view, q([(18, 1305), (74, 1302), (80, 1340), (120, 1340), (166, 1300), (184, 1300), (190, 1272), (244, 1276), (246, 1335), (300, 1345), (392, 1345), (396, 1330), (470, 1330), (474, 1300), (526, 1302), (544, 1330), (544, 1475), (18, 1475)]), wide=1500)
    night = tint(towers, "0e1630", "7d8fb8"); rows = tint(near, "0b1226", "c2b28c")
    a = np.asarray(night).copy(); dice = np.random.default_rng(9)
    d = ImageDraw.Draw(night); pen = ImageDraw.Draw(rows)
    solid = np.asarray(night.getchannel("A")) > 200
    for i in range(210): # Lit windows
        x, y = int(dice.integers(20, night.width - 20)), int(dice.integers(int(night.height * 0.35), night.height - 20))
        if solid[y - 8:y + 14, x - 6:x + 10].all(): d.rectangle((x, y, x + 5, y + 8), fill=(238, 190, 104, 255))
    statue = aic("liberty"); v = 1686 / 1200
    lady = snip(statue, [((x - 700) * v, (y - 900) * v) for x, y in [(1398, 1590), (1402, 1462), (1476, 1458), (1486, 1404), (1556, 1400), (1566, 1240), (1590, 1210), (1596, 1130), (1578, 1100), (1602, 1078), (1604, 1052), (1590, 1040), (1606, 1012), (1624, 1010), (1640, 1020), (1642, 985), (1634, 960), (1642, 946), (1656, 962), (1660, 1080), (1668, 1180), (1692, 1240), (1698, 1390), (1708, 1402), (1786, 1404), (1790, 1452), (1840, 1456), (1840, 1590)]], wide=700)
    lady = tint(lady, "101c30", "6f9c90")
    # The paper Lanthorn: drawn for this book
    tower = canvas(520, 1400); d = ImageDraw.Draw(tower); stone, line, dark = (214, 200, 164, 255), (52, 44, 40, 255), (30, 42, 78, 255)
    def block(x0, y0, x1, y1, fill=stone): d.rectangle((x0, y0, x1, y1), fill=fill, outline=line, width=5)
    block(40, 420, 480, 1398)
    for x in (40, 170, 300, 480): d.line((x, 420, x, 1398), fill=line, width=6)
    for row in range(13):
        y = 470 + row * 70
        for col in range(9):
            x = 62 + col * 46
            d.rectangle((x, y, x + 24, y + 42), fill=dark, outline=line, width=3)
        if row % 3 == 2: d.rectangle((30, y + 52, 490, y + 60), fill=(190, 172, 130, 255), outline=line, width=2)
    lit = (62 + 6 * 46, 470 + 7 * 70)
    d.rectangle((lit[0] - 2, lit[1] - 2, lit[0] + 26, lit[1] + 44), fill=(255, 196, 84, 255), outline=line, width=3)
    block(20, 396, 500, 424); block(100, 300, 420, 398); block(80, 284, 440, 304)
    for x in range(120, 410, 48): d.pieslice((x, 322, x + 30, 352), 180, 360, fill=dark); d.rectangle((x, 337, x + 30, 386), fill=dark)
    block(170, 190, 350, 286); block(156, 178, 364, 194)
    for x in range(184, 340, 40): d.rectangle((x, 206, x + 24, 270), fill=(58, 88, 160, 255), outline=line, width=3)
    d.polygon([(166, 178), (260, 70), (354, 178)], fill=(92, 127, 115, 255), outline=line); d.line([(166, 178), (260, 70), (354, 178)], fill=line, width=6)
    for i in range(1, 6): d.line((260, 74, 166 + i * 31, 176), fill=line, width=2)
    d.line((260, 74, 260, 8), fill=line, width=7); d.ellipse((248, 26, 272, 50), fill=(196, 154, 74, 255), outline=line, width=3)
    dots = np.random.default_rng(2).normal(0, 7, (tower.height, tower.width, 1)); t = np.asarray(tower).astype(float); t[:, :, :3] = np.clip(t[:, :, :3] + dots, 0, 255); tower = Image.fromarray(t.astype("uint8"))
    sky = canvas(1500, 900); d = ImageDraw.Draw(sky) # Clouds of cut paper, a moon and stars on threads
    for x, y, r in ((260, 640, 150), (420, 560, 180), (620, 610, 160), (840, 520, 190), (1050, 600, 170), (1240, 560, 180), (1380, 660, 130), (130, 720, 130)):
        d.ellipse((x - r, y - r * 0.62, x + r, y + r * 0.62), fill=(58, 74, 118, 255))
    d.rectangle((20, 640, 1480, 900), fill=(58, 74, 118, 255))
    d.ellipse((980, 40, 1240, 300), fill=(247, 226, 168, 255)); d.line((1110, 290, 1110, 560), fill=(200, 190, 160, 255), width=5)
    for cx, cy, r, c in ((1050, 130, 30, 0), (1140, 200, 42, 0), (1170, 100, 20, 0), (1080, 230, 18, 0)): d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(232, 205, 140, 255))
    for x, y in ((180, 190), (330, 90), (520, 230), (690, 80), (860, 210), (1370, 160)):
        d.line((x, y, x, 600), fill=(150, 150, 150, 255), width=4)
        d.polygon([(x + (26 if i % 2 == 0 else 11) * math.sin(math.pi * i / 5), y - (26 if i % 2 == 0 else 11) * math.cos(math.pi * i / 5)) for i in range(10)], fill=(247, 226, 168, 255))
    return {"title": "The City", "by": "Etchings by Joseph Pennell, 1908. The small tower was cut by Tobias Wren.", "ground": ("6d7a9c", "141f38"),
        "words": [["I am a poor lad, and live in one of the narrowest", "of lanes; but I do not want for light, as my room is", "high up in the house, with an extensive prospect", "over the neighbouring roofs."], None],
        "pieces": [dict(id="sky", art=rim(sky, 4), kind="v", z=-1.36, lean=-82, size=3.6, glow=1), dict(id="towers", art=rim(night, 5), kind="v", z=-0.95, lean=-80, size=3.6, glow=1),
            dict(id="liberty", art=rim(lady, 6), kind="flap", at=[-1.2, -0.1], turn=18, size=1.0, fold=1), dict(id="tower", art=rim(tower, 6), kind="flap", at=[0.95, 0.42], turn=-8, size=0.66, fold=-1, glow=1, tab={"move": "light", "words": ["Turn the paper wheel", "Turn it back"], "sound": "wheel"}),
            dict(id="rows", art=rim(rows, 5), kind="v", z=1.12, lean=82, size=3.5)]}


def pack(pieces: list[dict], limit=2048) -> tuple[Image.Image, list[dict]]:
    """Lays the cut-outs on one sheet, tallest first."""
    for piece in pieces:
        if piece["art"].width > piece["size"] * 430: piece["art"] = fit(piece["art"], round(piece["size"] * 430))
    order = sorted(pieces, key=lambda p: -p["art"].height)
    for shrink in (1.0, 0.94, 0.88, 0.82, 0.76, 0.7, 0.64, 0.58, 0.5):
        spots, skyline = {}, np.zeros(limit // 4, int) # How far down each strip of 4 pixels is taken
        for piece in order:
            w, h = round(piece["art"].width * shrink) + 6, round(piece["art"].height * shrink) + 6
            n = math.ceil(w / 4)
            tops = [int(skyline[i:i + n].max()) for i in range(len(skyline) - n + 1)] or [limit]
            i = int(np.argmin(tops))
            if tops[i] + h > limit: break
            spots[piece["id"]] = (i * 4 + 3, tops[i] + 3, w - 6, h - 6); skyline[i:i + n] = tops[i] + h
        fits = len(spots) == len(order)
        if fits: break
    assert fits
    sheet = Image.new("RGBA", (limit, limit), (240, 230, 205, 0))
    for piece in order:
        x, y, w, h = spots[piece["id"]]
        sheet.paste(piece["art"].resize((w, h), Image.LANCZOS), (x, y))
    # Paper color under the clear parts, so far-off copies have no dark edges
    a = np.asarray(sheet).copy(); clear = a[:, :, 3] < 8
    near = ndimage.distance_transform_edt(clear, return_distances=False, return_indices=True)
    a[:, :, :3] = a[near[0], near[1], :3]
    a = a[:min(limit, math.ceil((max(y + h for _, y, _, h in spots.values()) + 8) / 64) * 64)]
    return Image.fromarray(a), [{**{k: v for k, v in piece.items() if k != "art"}, "rect": list(spots[piece["id"]]), "size": [piece["size"], round(piece["size"] * piece["art"].height / piece["art"].width, 4)]} for piece in pieces]


def ground(spread: dict, number: int) -> Image.Image:
    """The two pages under the scene, 3.8 by 3 m, with their words along the reader's edge."""
    W, H = 2048, 1616; k = W / (2 * PAGE[0]); dice = np.random.default_rng(number)
    noise = sum(ndimage.zoom(dice.random((5 * 2 ** i, 7 * 2 ** i)), (H / (5 * 2 ** i), W / (7 * 2 ** i)), order=1)[:H, :W] / 2 ** i for i in range(5)); noise = (noise - noise.min()) / np.ptp(noise)
    light, deep = (np.array(rgb(c), float) for c in spread["ground"]); paper = np.array(rgb("ece0c2"), float)
    yy, xx = np.mgrid[0:H, 0:W]
    wash = np.clip(1.15 - yy / H * 1.1 + (noise - 0.5) * 0.9, 0, 1)[:, :, None]
    color = paper * (1 - wash * 0.75) + (light * (1 - wash) + deep * wash) * wash * 0.75
    fold = np.exp(-np.abs(xx - W / 2) / 16)[:, :, None]; color = color * (1 - 0.35 * fold) + dice.normal(0, 3, (H, W, 1))
    sheet = Image.fromarray(np.clip(color, 0, 255).astype("uint8")); d = ImageDraw.Draw(sheet); dark, red = rgb("33261c"), rgb("7a2c22")
    for side in (0, 1):
        x0 = side * W // 2
        d.rectangle((x0 + 26, 26, x0 + W // 2 - 26, H - 26), outline=red, width=4); d.rectangle((x0 + 36, 36, x0 + W // 2 - 36, H - 36), outline=red, width=1)
        lines = (spread["words"] or [None, None])[side]
        if lines:
            size = 34
            y = H - 62 - len(lines) * 44 - (56 if side == 0 else 0)
            panel = Image.new("RGBA", (W // 2 - 90, H - 48 - y + 14), rgb("f3e9cf") + (225,)); sheet.paste(panel, (x0 + 45, y - 14), panel); d = ImageDraw.Draw(sheet)
            if side == 0:
                d.text((x0 + W // 4, y + 18), spread["title"], font=font("serif_bold", 50), fill=red, anchor="mm"); y += 56
            for line in lines:
                d.text((x0 + 80 + (40 if line.startswith(" ") else 0), y), line.strip(), font=font("serif", size), fill=dark); y += 44
        d.text((x0 + (60 if side == 0 else W // 2 - 60), 62), str(number * 2 + side), font=font("serif", 30), fill=paper_ink(spread), anchor="mm")
    d.text((W * 3 // 4, H - 40), spread["by"], font=font("serif_italic", 21), fill=dark, anchor="ms")
    return sheet


def paper_ink(spread: dict): return rgb("33261c") if sum(rgb(spread["ground"][1])) > 330 else rgb("f3e9cf")


def popup() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    spreads = []
    for number, make in enumerate((wood, court, briar, sea, city), 1):
        spread = make(); name = make.__name__
        sheet, pieces = pack(spread["pieces"])
        sheet.save(OUT / f"popup_{name}.webp", quality=88, method=6)
        ground(spread, number).save(OUT / f"popup_{name}_page.webp", quality=88, method=6)
        spreads.append({"id": name, "title": spread["title"], "by": spread["by"], "sheet": sheet.size, "pieces": pieces})
        print(name, len(pieces), sheet.size)
    SPREADS.parent.mkdir(parents=True, exist_ok=True)
    SPREADS.write_text(json.dumps({"spreads": spreads}, indent=1, ensure_ascii=False) + "\n")




# ---- Story hour: the exact words, cut only by leaving out whole paragraphs, and their pictures

def words_of(number: int) -> str:
    packed = zipfile.ZipFile(kept(f"pg{number}.zip", GUTENBERG.format(number)))
    text = packed.read(next(n for n in packed.namelist() if n.endswith(".html"))).decode("utf-8", "replace")
    text = re.sub(r"<style.*?</style>", "", text, flags=re.S)
    text = re.sub(r"<span[^>]*dropcap[^>]*>\s*(?:<img[^>]*>)?\s*</span>", "", text)
    text = text.replace('<span class="dropcap">T</span>HIS is the House', "This is the House")
    import html
    text = html.unescape(re.sub(r"<[^>]+>", "", re.sub(r"<(p|div|h\d|br|td|li)\b[^>]*>", "\n\n", text) if number != 20777 else re.sub(r"<(p|div)\b[^>]*>", "\n\n", re.sub(r"<br[^>]*>", " ", text))))
    return re.sub(r"[ \t]+", " ", re.sub(r"(?<!\n)\r?\n(?!\r?\n)", " ", text.replace("\r", "")))


# id: title, writer, what the pictures are, the book, and [first words of a paragraph, picture or None for the last one shown]
TALES = {
    "peter": ("The Tale of Peter Rabbit", "Beatrix Potter", "Pictures by Beatrix Potter, 1902", 14838, "peter%s.jpg", [
        ("Once upon a time there were four", "08"), ("Flopsy,", None), ("Mopsy,", None), ("Cotton-tail,", None), ("and Peter.", None), ("They lived with their Mother", None), ("'Now my dears,'", "11"), ("'Now run along", "12"), ("Flopsy, Mopsy, and Cotton-tail, who were", "16"), ("But Peter, who was very", "19"),
        ("First he ate", "20"), ("And then, feeling rather sick", "23"), ("But round the end", "24"), ("Mr. McGregor was on his", "27"), ("Peter was most dreadfully", "28"), ("He lost one of his shoes", None), ("After losing them", "31"), ("Mr. McGregor came up with a sieve", "35"),
        ("And rushed into the tool-shed", "36"), ("Mr. McGregor was quite sure", "39"), ("Presently Peter sneezed", None), ("And tried to put his foot", "40"), ("He went back towards", "48"), ("Peter got down very quietly", "51"), ("Mr. McGregor caught sight", None),
        ("Peter never stopped running", "52"), ("He was so tired", "55"), ("I am sorry to say", "57"), ("'One table-spoonful", None), ("But Flopsy, Mopsy, and Cotton-tail had bread", "58")]),
    "jack": ("The House that Jack Built", "a nursery rhyme", "Pictures by Randolph Caldecott, 1878", 20777, "i-%sx.jpg", [
        ("This is the House that Jack built.", "038"), ("This is the Malt,", "042"), ("This is the Rat,", "042"), ("This is the Cat,", "046"), ("This is the Dog,", "050"), ("This is the Cow with", "055"), ("This is the Maiden", "059"), ("This is the Man", "059"), ("This is the Priest", "059"), ("This is the Cock", "063"), ("This is the Farmer", "067")]),
    "princess": ("The Real Princess", "Hans Christian Andersen", "Picture by Edmund Dulac, 1911", 17860, "plate%s.jpg", [
        ("There was once a prince, and he wanted", "tapestry"), ("One evening there was a terrible storm", "roof"), ("In the middle of the storm", None), ("It was a princess who stood outside", "candles"), ("'Well we shall soon see", "beds"), ("'Oh terribly badly!'", "princess"), ("They saw at once", None), ("So the prince took her", "whole"), ("Now this is a true story.", None)]),
    "velveteen": ("The Velveteen Rabbit", "Margery Williams", "Pictures by William Nicholson, 1922", 11757, "%s.jpg", [
        ("HERE was once a velveteen", "christmas"), ("\"What is REAL?\"", "horse"), ("\"Real isn't how", None), ("\"Does it hurt?\"", None), ("\"Sometimes,\"", None), ("\"Does it happen all at once", None), ("\"It doesn't happen all at once", None), ("\"I suppose you are real?\"", None), ("\"The Boy's Uncle", None),
        ("And so time went on", "spring"), ("The Boy sat up in bed", None), ("\"Give me my Bunny!\"", None), ("When the little Rabbit heard that", None)]),
}


# Dulac painted this tale once, so the lantern looks about in his picture
PLATE = {"tapestry": (8, 170, 240, 500), "roof": (100, 10, 595, 330), "candles": (8, 510, 300, 746), "beds": (112, 320, 568, 746), "princess": (330, 220, 595, 520), "whole": (8, 10, 595, 746)}


def in_lines(paragraph: str, most=36) -> list[str]:
    """Splits a paragraph between sentences, or at a comma if it must, for the subtitles."""
    parts, line = re.findall(r"[^.!?;:]+[.!?;:]+['\"”’)]*\s*|[^.!?;:]+$", paragraph), ""
    out = []
    for part in parts:
        if line and len((line + part).split()) > most:
            out.append(line); line = ""
        line += part
        while len(line.split()) > most + 8:
            cut = line.rfind(",", 0, int(len(line) * 0.62)) + 1
            if cut < 20: break
            out.append(line[:cut]); line = line[cut:]
    out.append(line)
    assert "".join(out) == paragraph
    return [o.strip() for o in out if o.strip()]


def story() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    tales, lines = [], {}
    for id, (title, writer, by, number, files, chosen) in TALES.items():
        paragraphs = [q.strip() for q in words_of(number).split("\n\n") if q.strip()]
        shown, spoken, at, count = None, [], 0, 0
        pictures = []
        for first, picture in chosen:
            i = next((i for i in range(at, len(paragraphs)) if paragraphs[i].startswith(first)), None)
            assert i is not None, (id, first, paragraphs[at:at + 3])
            text = paragraphs[i]; at = i + 1
            while id == "jack" and not text.endswith("Jack built."): text += " " + paragraphs[at]; at += 1
            text = re.sub(r"\s+", " ", text)
            if text.startswith("HERE was once"): text = "There" + text[4:]
            if picture and picture not in pictures: pictures.append(picture)
            shown = picture or shown; count += len(text.split())
            for line in in_lines(text):
                spoken.append([line, pictures.index(shown)])
        # Very short lines next to each other are read in one breath
        joined = []
        for line, picture in spoken:
            if joined and joined[-1][1] == picture and len((joined[-1][0] + " " + line).split()) <= 20 and id != "jack": joined[-1][0] += " " + line
            else: joined.append([line, picture])
        for k, name in enumerate(pictures):
            slide = ImageOps.autocontrast(book(number, "plate01.jpg"), cutoff=1).crop(PLATE[name]) if id == "princess" else book(number, files % name)
            slide = ImageOps.contain(slide, (720, 720), Image.LANCZOS) if max(slide.size) > 720 else slide
            slide.save(OUT / f"story_{id}_{k}.webp", quality=84, method=6)
        spoken = []
        for k, (line, picture) in enumerate(joined, 1):
            key = f"{id}_{k:02d}"
            lines[key] = {"voice": "af_heart", "text": line, "speed": 0.68}
            if "REAL" in line: lines[key]["say"] = line.replace("REAL", "Real")
            spoken.append({"line": key, "picture": picture})
        tales.append({"id": id, "title": title, "writer": writer, "by": by, "pictures": len(pictures), "lines": spoken})
        print(id, count, "words", len(joined), "lines", max(len(l[0].split()) for l in joined), "longest")
    (ROOT / "data/grand_library/children_tales.json").write_text(json.dumps({"tales": tales}, indent=1, ensure_ascii=False) + "\n")
    path = ROOT / "data/voices/lib_children.json"
    old = json.loads(path.read_text())["lines"] if path.exists() else {}
    lines.update({k: v for k, v in old.items() if k.split("_")[0] not in TALES})
    path.write_text(json.dumps({"lines": lines}, indent=1, ensure_ascii=False) + "\n")


# ---- The walls

WALLS = { # name: what, by, year, where it comes from, how wide it hangs in meters
    "book_week": ("Children’s Book Week, 1920", "Jessie Willcox Smith", ("commons", "Children's book week, November 15th to 20th 1920. More books in the home! - DPLA - 48cd3747e3dc7047bcc70d271e164c18.jpg"), 0.74),
    "fairy_tales": ("Fairy Tales, about 1908", "Jessie Willcox Smith", ("commons", "Fairy Tales (Boston Public Library).jpg"), 0.56),
    "aesop_lion": ("The Mouse and the Lion, from The Baby’s Own Aesop, 1887", "Walter Crane", (25433, "014.jpg"), 0.5),
    "aesop_fox": ("The Fox and the Grapes, from The Baby’s Own Aesop, 1887", "Walter Crane", (25433, "009.jpg"), 0.5),
    "farmers_boy": ("The Farmer’s Boy, 1881", "Randolph Caldecott", (20777, "i-230x.jpg"), 0.48),
    "queen_of_hearts": ("The Queen of Hearts, 1881", "Randolph Caldecott", (20777, "i-198x.jpg"), 0.48),
    "apple_tree": ("The Pied Piper of Hamelin, 1888", "Kate Greenaway", (18343, "img27.jpg"), 0.62),
    "steps": ("Out Came the Children, from The Pied Piper of Hamelin, 1888", "Kate Greenaway", (18343, "img30.jpg"), 0.62),
    "lion_in_wood": ("“You ought to be ashamed of yourself!” from The Wonderful Wizard of Oz, 1900", "W. W. Denslow", (43936, "i075_edit.jpg"), 0.46),
    "snow_queen": ("The Snow Queen, 1911", "Edmund Dulac", (17860, "plate07.jpg"), 0.46),
    "night": ("The Sleeping Beauty and Other Fairy Tales, 1910", "Edmund Dulac", (51275, "large_pl12.jpg"), 0.5),
    "fir_tree": ("Puss in Boots, from The Sleeping Beauty and Other Fairy Tales", "Edmund Dulac", (51275, "large_pl03.jpg"), 0.5),
}


def walls() -> None:
    facts = {}
    for name, (title, by, (source, file), wide) in WALLS.items():
        if source == "commons":
            picture = Image.open(kept(f"{name}.jpg", "https://commons.wikimedia.org/wiki/Special:FilePath/" + urllib.parse.quote(file) + "?width=960")).convert("RGB")
        else:
            picture = book(source, file)
        edge = round(min(picture.size) * (0.012 if source in (17860, 51275, 20777) else 0.004))
        if source in (17860, 51275): picture = ImageOps.autocontrast(picture, cutoff=0.5)
        picture = picture.crop((edge, edge, picture.width - edge, picture.height - edge)); picture.thumbnail((1024, 1024), Image.LANCZOS)
        picture.save(OUT / f"wall_{name}.webp", quality=86, method=6)
        facts[name] = {"title": title, "by": by, "wide": wide, "shape": round(picture.width / picture.height, 4)}
    (ROOT / "data/grand_library/children_walls.json").write_text(json.dumps(facts, indent=1, ensure_ascii=False) + "\n")
    quilt = Image.open(kept("quilt.jpg", json.loads(get("https://openaccess-api.clevelandart.org/api/artworks/161699"))["data"]["images"]["web"]["url"])).convert("RGB")
    e = round(min(quilt.size) * 0.04); quilt.crop((e, e, quilt.width - e, quilt.height - e)).resize((768, 768), Image.LANCZOS).save(OUT / "quilt.webp", quality=84)


# ---- The frieze: Kate Greenaway's children behind the Piper, printed on gilt paper between painted uprights

def frieze() -> None:
    K, H = 832, 512 # Three to a repeat, 0.99 m each on the wall
    def band(wide: int) -> Image.Image:
        dice = np.random.default_rng(5); y = np.linspace(0, 1, H)[:, None, None]
        a = np.array(rgb("e6cd95"), float) * (1 - y) + np.array(rgb("efe0b8"), float) * y + dice.normal(0, 2.5, (H, wide, 1))
        return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
    def printed(sheet: Image.Image, number: int, x: int, wide: int, cut=(0, 0, 0, 0)) -> None:
        picture = book(18343, f"img{number}.jpg"); picture = picture.crop((cut[0], cut[1], picture.width - cut[2], picture.height - cut[3]))
        picture = picture.resize((wide, round(picture.height * wide / picture.width)), Image.LANCZOS)
        a = np.asarray(picture, float) / np.array([250.0, 246.0, 232.0]); a = np.clip((a - 0.02) * 1.03, 0, 1)
        y = H - 34 - picture.height; top = max(0, 34 - y); a = a[top:]; y += top
        fade = np.minimum(np.linspace(0, 1, a.shape[0]) * 12, 1)[:, None, None]; a = 1 - (1 - a) * fade
        under = np.asarray(sheet, float).copy(); under[y:y + a.shape[0], x:x + wide] *= a[:, :sheet.width - x]
        sheet.paste(Image.fromarray(np.clip(under, 0, 255).astype("uint8")))
    def framed(sheet: Image.Image, uprights: list[int]) -> Image.Image:
        d = ImageDraw.Draw(sheet)
        for y in (0, H - 30): d.rectangle((0, y, sheet.width, y + 30), fill=rgb("27408a"))
        for y in (30, H - 35): d.rectangle((0, y, sheet.width, y + 4), fill=rgb("c79a45"))
        for x in range(0, sheet.width, 32):
            for y in (15, H - 15): d.ellipse((x + 12, y - 4, x + 20, y + 4), fill=rgb("d9b25c"))
        for x in uprights:
            d.rectangle((x - 15, 30, x + 15, H - 30), fill=rgb("27408a"))
            for e in (-18, 15): d.rectangle((x + e, 30, x + e + 3, H - 30), fill=rgb("c79a45"))
            for y in range(70, H - 50, 40): d.polygon([(x, y - 11), (x + 7, y), (x, y + 11), (x - 7, y)], fill=rgb("d9b25c"))
        return sheet
    march = band(3 * K)
    for n, number in enumerate((38, 39, 40)): printed(march, number, n * K, K, (14, 0 if number == 40 else 12, 14, 0))
    framed(march, [0, K, 2 * K, 3 * K]).save(OUT / "frieze_march.webp", quality=86, method=6)
    front = band(2 * K)
    printed(front, 36, 60, 560); printed(front, 41, K + 90, 480)
    framed(front, [0, K, 2 * K]).save(OUT / "frieze_piper.webp", quality=86, method=6)


# ---- Rubber stamps, after Rackham's silhouettes, and Bursill's hands

STAMPS = [("cat", "i016.png"), ("owl", "i067.png", (0, 40, 190, 190)), ("frog", "i015.png", (10, 40, 190, 180)), ("horse", "i064.png", (195, 235, 268, 316)), ("children", "i008.png", (0, 0, 172, 209)), ("trumpeter", "i045.png"), ("drummer", "i054.png"), ("witch", "i039.png"),
          ("jester", "i059.png"), ("mouse", "i104.png", (0, 190, 80, 254)), ("rose", "i065.png", (250, 0, 600, 300)), ("dancers", "i108.png")]


def stamps() -> None:
    sheet = canvas(1024, 1024); d = ImageDraw.Draw(sheet)
    def put(picture: Image.Image, n: int) -> None:
        cell = ImageOps.contain(picture, (232, 232), Image.LANCZOS)
        sheet.alpha_composite(cell, (n % 4 * 256 + (256 - cell.width) // 2, n // 4 * 256 + (256 - cell.height) // 2))
    for n, (name, file, *box) in enumerate(STAMPS):
        picture = rackham(file)
        put(ink(picture.crop(box[0]) if box else picture, "ffffff", 4), n)
    # Star, moon, house and a wave of the sea are cut in the room's own linoleum
    big = canvas(960, 960); d = ImageDraw.Draw(big); d.polygon([(480 + (460 if i % 2 == 0 else 190) * math.sin(math.pi * i / 5), 500 - (460 if i % 2 == 0 else 190) * math.cos(math.pi * i / 5)) for i in range(10)], fill="white"); put(big, 12)
    big = canvas(960, 960); d = ImageDraw.Draw(big); d.ellipse((60, 60, 900, 900), fill="white"); d.ellipse((330, 0, 1080, 750), fill=(0, 0, 0, 0)); put(big, 13)
    big = canvas(960, 960); d = ImageDraw.Draw(big); d.polygon([(60, 470), (480, 90), (900, 470), (800, 470), (800, 900), (160, 900), (160, 470)], fill="white"); d.rectangle((400, 620, 560, 900), fill=(0, 0, 0, 0)); d.rectangle((250, 500, 360, 610), fill=(0, 0, 0, 0)); d.rectangle((600, 500, 710, 610), fill=(0, 0, 0, 0)); d.rectangle((690, 130, 780, 330), fill="white"); put(big, 14)
    big = canvas(960, 960); d = ImageDraw.Draw(big)
    for y in (300, 520, 740): d.line([(x, y + 60 * math.sin(x / 960 * 6 * math.pi)) for x in range(0, 961, 8)], fill="white", width=62)
    put(big, 15)
    a = np.asarray(sheet).copy(); a[:, :, :3] = 255
    Image.fromarray(a).save(OUT / "stamps.webp", quality=90, method=6)


HANDS = [("bunny", "C009-4"), ("bird", "C010-5"), ("deer", "C007-2"), ("goose", "C006-1"), ("elephant", "C013-8"), ("dog", "C012-7"), ("bear", "C016-11"), ("tortoise", "C020-15")]


def hands() -> None:
    shapes, cards = Image.new("L", (1024, 512)), Image.new("RGB", (1536, 960), rgb("e9dfc4"))
    for n, (name, file) in enumerate(HANDS):
        plate = book(12962, file + ".gif").convert("L")
        w, h = plate.size; art = plate.crop((14, 14, w - 14, h - (58 if w < h else 86)))
        rough = art.filter(ImageFilter.GaussianBlur(1.6)); drawn = np.asarray(rough) < 205
        drawn = ndimage.binary_closing(np.pad(drawn, 12), iterations=5)
        inside = largest(ndimage.binary_opening(ndimage.binary_fill_holes(drawn), iterations=3))[12:-12, 12:-12]
        shade = Image.fromarray((inside * 255).astype("uint8")).crop(Image.fromarray(inside).getbbox())
        shade = ImageOps.contain(shade.resize((shade.width * 2, shade.height * 2), Image.BICUBIC).filter(ImageFilter.GaussianBlur(3)), (232, 232), Image.LANCZOS)
        shapes.paste(shade, (n % 4 * 256 + (256 - shade.width) // 2, n // 4 * 256 + 250 - shade.height))
        card = ImageOps.contain(plate.convert("RGB"), (368, 464), Image.LANCZOS)
        cards.paste(ImageOps.colorize(card.convert("L"), rgb("2a211a"), rgb("ece2c8")), (n % 4 * 384 + (384 - card.width) // 2, n // 4 * 480 + (480 - card.height) // 2))
    shapes.save(OUT / "hands_shapes.webp", quality=88); cards.save(OUT / "hands_cards.webp", quality=86, method=6)


# ---- The flip-book: Ned, 8, drew it on the corners of the cards. Somebody climbs a pile of books and puts out the moon.

def flip() -> None:
    N, W, H = 32, 256, 192
    sheet = Image.new("RGB", (W * 8, H * 4)); K = 4
    dice = np.random.default_rng(4)
    books = [(int(dice.integers(-9, 10)), int(dice.integers(56, 78)), "a33a2c 2c4a86 5c7f73 c39a4a 6a3f6a".split()[i % 5]) for i in range(9)]
    for f in range(N):
        t = f / (N - 1); out = t > 0.8
        big = Image.new("RGB", (W * K, H * K), rgb("f1e6c8") if not out else rgb("8f8a86")); d = ImageDraw.Draw(big); pen = np.random.default_rng(f // 2)
        def j(v: float) -> float: return v * K + pen.uniform(-1.6, 1.6)
        def line(points, fill="2a2420", width=2): d.line([(j(x), j(y)) for x, y in points], fill=rgb(fill), width=width * K, joint="curve")
        line([(6, 176), (90, 177), (170, 175), (250, 177)])
        for i, (dx, wide, color) in enumerate(books):
            y = 176 - 12 * (i + 1); x = 172 + dx - wide / 2
            d.rectangle((j(x), j(y), j(x + wide), j(y + 11)), fill=rgb(color if not out else "55504e"), outline=rgb("2a2420"), width=2 * K); line([(x + 8, y + 1), (x + 8, y + 10)], width=1)
        mx, my = 172, 26; face = "f0c65a" if not out else "6d6a6a"
        d.ellipse((j(mx - 20), j(my - 20), j(mx + 20), j(my + 20)), fill=rgb(face), outline=rgb("2a2420"), width=2 * K)
        for ex in (-7, 7): line([(mx + ex - 2, my - 3), (mx + ex + 2, my - 3)] if out or f % 12 == 7 else [(mx + ex, my - 5), (mx + ex, my - 2)])
        line([(mx - 6, my + 7), (mx, my + (10 if t < 0.7 else 7)), (mx + 6, my + 7)]); line([(mx + 14, my + 14), (mx + 20, my + 34)], width=1)
        if not out:
            for k in range(8):
                a = k * math.pi / 4 + (f % 4) * 0.12; line([(mx + 25 * math.cos(a), my + 25 * math.sin(a)), (mx + 31 * math.cos(a), my + 31 * math.sin(a))], "c9962f", 1)
        if t < 0.3: px, py = 18 + 108 * t / 0.3, 176.0 # Walks in
        else:
            u = min(1.0, (t - 0.3) / 0.42); px, py = 134 + 22 * u, 176 - 108 * u # And climbs
        s = math.sin(f * 1.9) * 7; up = t > 0.72
        line([(px, py - 12), (px - s, py)]); line([(px, py - 12), (px + s, py)]); line([(px, py - 12), (px, py - 28)])
        if up: line([(px, py - 24), (mx + 18, my + 36)]); line([(px, py - 24), (px - 8, py - 15)])
        else: line([(px, py - 24), (px + 9, py - 19 - s)]); line([(px, py - 24), (px - 9, py - 19 + s)])
        d.ellipse((j(px - 7), j(py - 42), j(px + 7), j(py - 28)), fill=rgb("f1e6c8"), outline=rgb("2a2420"), width=2 * K); line([(px - 6, py - 40), (px - 11, py - 43)]); line([(px + 1, py - 34), (px + 4, py - 34)], width=1)
        if f == N - 1: d.text((14 * K, 20 * K), "The End\n   by Ned, 8", font=font("hand", 26 * K), fill=rgb("2a2420"))
        sheet.paste(big.resize((W, H), Image.LANCZOS), (f % 8 * W, f // 8 * H))
    sheet.save(OUT / "flip.webp", quality=88, method=6)


if __name__ == "__main__":
    for job in sys.argv[1:] or ["popup"]:
        globals()[job]()
