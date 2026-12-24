#!/usr/bin/env python3
"""Makes the greenhouse's pictures: old botanical plates, and seed posters that never were.

The plates are CC0 scans from the Cleveland Museum of Art and the Art Institute
of Chicago. The posters are ours, drawn around plants cut from the plates.
"pictures.py FOLDER" keeps the downloads in that folder. Needs numpy and Pillow.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import io
import sys
import tempfile
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ART = Path(__file__).resolve().parents[2] / "art"
OUT = ART / "pictures" / "greenhouse"
CLEVELAND = "https://openaccess-cdn.clevelandart.org/{0}/{0}_print.jpg"
CHICAGO = "https://www.artic.edu/iiif/2/{0}/full/843,/0/default.jpg"

# Where each plate comes from, and the part of the scan to keep: left, top, right, bottom.
PLATES = {
    "anona": (CLEVELAND, "1957.191", (.04, .02, .96, .97)),
    "auriculas": (CLEVELAND, "1949.415", (.03, .02, .97, .9)),
    "cabbage_rose": (CLEVELAND, "1959.14", (.03, .03, .97, .97)),
    "cactus": (CHICAGO, "2fb025e8-fc64-55c5-cd80-7a94d1bd4436", (.2, .19, .81, .82)),
    "dragon_arum": (CLEVELAND, "1939.291", (.05, .03, .96, .93)),
    "ficus": (CLEVELAND, "1957.197", (.05, .03, .95, .9)),
    "fritillary": (CLEVELAND, "1939.287", (.02, .02, .98, .98)),
    "guaiaba": (CLEVELAND, "1957.195", (.05, .03, .95, .93)),
    "lily": (CLEVELAND, "1955.332", (.04, .02, .97, .98)),
    "martynia": (CLEVELAND, "1949.414", (.03, .02, .97, .98)),
    "moonwort": (CHICAGO, "4d8de3dd-914a-a029-b9bb-4a6afd643d0b", (.03, .02, .97, .98)),
    "morning_glory": (CLEVELAND, "1939.292", (.02, .02, .98, .98)),
    "mushrooms": (CLEVELAND, "1975.257", (.02, .03, .98, .97)),
    "palm_house": (CHICAGO, "b9a51cb4-4a64-f83b-4ee3-67bb08145f6b", (.09, .02, .95, .95)),
    "passion": (CLEVELAND, "1952.442", (.03, .02, .97, .91)),
    "polypodium": (CLEVELAND, "1993.45", (.03, .02, .97, .98)),
    "rhododendron": (CLEVELAND, "1955.336", (.02, .02, .98, .98)),
    "scolopendrium": (CLEVELAND, "1995.26", (.03, .02, .97, .98)),
    "superb_lily": (CHICAGO, "3f36fea4-a21c-3e02-5558-576041346386", (.09, .07, .91, .89)),
    "tradescantia": (CLEVELAND, "1955.329", (.02, .02, .98, .98)),
    "tulip_a": (CLEVELAND, "2020.132", (.03, .02, .97, .98)),
    "tulip_b": (CLEVELAND, "2020.130", (.03, .02, .97, .98)),
    "turban": (CLEVELAND, "2020.164", (.03, .02, .97, .98)),
    "yucca": (CLEVELAND, "1957.192", (.03, .03, .97, .96)),
}
W, H = 720, 1040
CREAM, GREEN, RUST, NIGHT, MUSTARD, ROSE = "#efe6cf", "#1f3d30", "#a9583a", "#1b2438", "#d9a441", "#d98f86"


def scan(name, cache):
    source, number, keep = PLATES[name]
    path = cache / (name + ".png")
    if not path.exists():
        request = urllib.request.Request(source.format(number), headers={"User-Agent": "Mozilla/5.0"})
        picture = Image.open(io.BytesIO(urllib.request.urlopen(request, timeout=90).read())).convert("RGB")
        picture.thumbnail((1400, 1400))
        picture.save(path)
    picture = Image.open(path).convert("RGB")
    w, h = picture.size
    return picture.crop((int(keep[0] * w), int(keep[1] * h), int(keep[2] * w), int(keep[3] * h)))


def save(picture, name, tallest=1000):
    picture.thumbnail((tallest, tallest), Image.LANCZOS)
    w, h = (side // 4 * 4 for side in picture.size) # Whole blocks for texture compression.
    picture.crop((0, 0, w, h)).save(OUT / (name + ".jpg"), quality=88)


def font(name, size):
    return ImageFont.truetype(str(ART / "fonts" / (name + ".ttf")), size)


def cut_out(plate, box, low=18, high=60):
    """The plant without its paper: whatever differs from the paper's own color."""
    w, h = plate.size
    piece = plate.crop((int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h)))
    small = np.asarray(piece.resize((64, 64)), float).reshape(-1, 3)
    paper = np.median(small[small.sum(1) > np.percentile(small.sum(1), 55)], axis=0)
    away = np.abs(np.asarray(piece, float) - paper).max(2)
    mask = Image.fromarray((np.clip((away - low) / (high - low), 0, 1) * 255).astype(np.uint8))
    mask = mask.filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.GaussianBlur(0.8))
    piece.putalpha(mask)
    return piece


def place(sheet, plant, middle, tall, turn=0):
    plant = plant.resize((round(plant.width * tall / plant.height), round(tall)), Image.LANCZOS)
    if turn:
        plant = plant.rotate(turn, Image.BICUBIC, expand=True)
    sheet.paste(plant, (round(middle[0] - plant.width / 2), round(middle[1] - plant.height / 2)), plant)


def write(sheet, text, y, face, size, color, x=W / 2, widest=W - 110):
    """One centered line with its top at y, made smaller if it is too wide."""
    pen = ImageDraw.Draw(sheet)
    while pen.textlength(text, font(face, size)) > widest:
        size -= 1
    pen.text((x, y), text, color, font(face, size), anchor="mt")


def border(sheet, color, gap=22, wide=5):
    pen = ImageDraw.Draw(sheet)
    pen.rectangle((gap, gap, W - gap, H - gap), outline=color, width=wide)
    pen.rectangle((gap + 11, gap + 11, W - gap - 11, H - gap - 11), outline=color, width=1)


def aged(sheet, seed):
    """Print grain, soft folds and yellowed edges."""
    rng = np.random.default_rng(seed)
    grain = rng.normal(0, 3.5, (H, W))
    blotch = np.asarray(Image.fromarray(rng.integers(0, 255, (9, 7), np.uint8)).resize((W, H), Image.BICUBIC), float) / 255 - 0.5
    y, x = np.mgrid[0:H, 0:W]
    fold = -7 * np.exp(-((y - H / 2) / 1.6) ** 2) - 5 * np.exp(-((x - W / 2) / 1.6) ** 2)
    edge = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y))
    light = grain + blotch * 12 + fold - 22 * np.exp(-edge / 26)
    tint = np.array([1.0, 1.08, 1.35])
    return Image.fromarray(np.clip(np.asarray(sheet, float) + np.minimum(light, 12)[..., None] * tint, 0, 255).astype(np.uint8))


def sheet_of(color):
    return Image.new("RGB", (W, H), color)


def rays(sheet, middle, color, count=28):
    pen = ImageDraw.Draw(sheet)
    for i in range(count):
        a, b = (2 * np.pi * (i + part) / count for part in (0, .5))
        pen.polygon([middle, *[(middle[0] + 1500 * np.cos(t), middle[1] + 1500 * np.sin(t)) for t in (a, b)]], color)


def posters(plate):
    done = {}

    s = sheet_of(CREAM)
    rays(s, (W / 2, 560), "#f3d9a6")
    place(s, cut_out(plate("lily"), (.05, .02, .97, .86)), (W / 2, 540), 660)
    write(s, "VERDIGRIS", 62, "deco", 104, RUST)
    ImageDraw.Draw(s).rectangle((0, 872, W, H), GREEN)
    write(s, "SEEDS THAT REMEMBER", 896, "bold", 66, CREAM)
    write(s, "Ten cents the packet. No returns.", 968, "serif", 28, CREAM)
    border(s, GREEN)
    done["poster_seeds"] = s

    s = sheet_of(NIGHT)
    pen = ImageDraw.Draw(s)
    pen.ellipse((150, 215, 570, 635), "#e9e4d0")
    place(s, cut_out(plate("morning_glory"), (.1, .02, .95, .97)), (W / 2 + 10, 520), 690)
    write(s, "MORNING GLORY", 66, "bold", 118, "#cdd5ee")
    write(s, "opens whether or not you do", 880, "script", 42, "#e9e4d0")
    write(s, "THE MOON GARDEN  ·  LEVEL 60", 962, "sign", 36, "#cdd5ee")
    border(s, "#8c97bd")
    done["poster_morning_glory"] = s

    s = sheet_of(MUSTARD)
    ImageDraw.Draw(s).ellipse((90, 200, 630, 740), "#efc873")
    place(s, cut_out(plate("polypodium"), (.06, .08, .96, .86)), (W / 2, 500), 640)
    write(s, "MOTHER HALE'S", 58, "round", 52, GREEN)
    write(s, "FERN FOOD", 116, "round", 100, GREEN)
    write(s, "They ask for it by name.", 850, "serif_bold", 50, RUST)
    write(s, "ONE SPOONFUL AT DUSK. STAND BACK.", 944, "sign", 38, GREEN)
    border(s, GREEN)
    done["poster_fern_food"] = s

    s = sheet_of(ROSE)
    pen = ImageDraw.Draw(s)
    pen.rectangle((0, 760, W, H), "#7c3f3a")
    place(s, cut_out(plate("yucca"), (.06, .03, .97, .85)), (W / 2, 530), 640)
    write(s, "THE DESERT HOUSE", 60, "bold", 112, "#7c3f3a")
    write(s, "WATER ONCE A YEAR", 890, "sign", 60, CREAM)
    write(s, "Someone already has.", 956, "script", 34, CREAM)
    border(s, "#7c3f3a")
    done["poster_desert"] = s

    s = sheet_of(GREEN)
    pen = ImageDraw.Draw(s)
    pen.rectangle((70, 190, W - 70, 800), CREAM)
    place(s, cut_out(plate("tulip_a"), (.05, .08, .95, .88)), (215, 550), 500)
    place(s, cut_out(plate("tulip_b"), (.05, .1, .95, .88)), (505, 555), 490)
    write(s, "ANNUAL FLOWER SHOW", 72, "deco", 60, CREAM)
    write(s, "First prize: the one on the left", 836, "serif_bold", 42, CREAM)
    write(s, "Second prize: the one on the left", 890, "serif", 36, CREAM)
    write(s, "JUDGED BY THE FLOWERS", 956, "sign", 40, MUSTARD)
    border(s, MUSTARD)
    done["poster_flower_show"] = s

    s = sheet_of("#dfe6d3")
    place(s, cut_out(plate("fritillary"), (.05, .02, .97, .9)), (W / 2, 560), 720)
    ImageDraw.Draw(s).rectangle((0, 915, W, H), GREEN)
    write(s, "CROWN IMPERIAL", 60, "serif_bold", 82, "#8f3f33")
    write(s, "Please do not bow. It only encourages it.", 146, "serif", 36, GREEN)
    write(s, "VERDIGRIS BOTANICAL SOCIETY", 956, "sign", 40, CREAM)
    border(s, "#8f3f33")
    done["poster_crown"] = s

    return done


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as folder:
        cache = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(folder)
        for name in PLATES:
            save(scan(name, cache), name)
        for i, (name, sheet) in enumerate(posters(lambda name: scan(name, cache)).items()):
            save(aged(sheet, i), name)


main()
