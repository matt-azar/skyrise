#!/usr/bin/env python3
"""Hangs real vintage posters: puts public domain posters from Wikimedia Commons
into the pictures that the floors' poster props already use.

    ~/.cache/skyrise-tools/venv/bin/python tools/assets/vintage_posters.py [WORD...]

vintage_posters.json beside this lists each poster's title, artist, year and
Commons page. SHEETS below says which one goes where. A WORD makes only the
pictures with it in their path. Downloads stay in ~/.cache/skyrise/posters.

Several other tools draw the rest of these pictures (magic_art.py, prints.py and
so on). Run this again after any of them, because they paint over it.
"""
import csv
import io
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

from PIL import Image, ImageOps, ImageStat

ROOT = Path(__file__).resolve().parent.parent.parent
KEPT = Path.home() / ".cache" / "skyrise" / "posters"
POSTERS = json.loads(Path(__file__).with_suffix(".json").read_text())
API = "https://commons.wikimedia.org/w/api.php?"
WIDTHS = [1280, 960] # Downloads, in dots across: the sizes that Commons keeps ready.
SPARE = 0.015 # How much of a poster may be cut off to fit its paper; the rest is margin.


def grid(columns, rows, width, height, names):
    """Cells of a sheet, counted across and then down. None leaves a cell alone."""
    w, h = width / columns, height / rows
    return {name: [round(i % columns * w), round(i // columns * h), round((i % columns + 1) * w) - round(i % columns * w), round((i // columns + 1) * h) - round(i // columns * h)]
            for i, name in enumerate(names) if name}


def parts(path, keys, names, size):
    """Cells from a data file, where each is kept as parts of 1."""
    data = json.loads((ROOT / path).read_text())
    for key in keys:
        data = data[key]
    cells = {}
    for cell, name in names.items():
        at = data[cell]["at"] if isinstance(data[cell], dict) else data[cell]
        cells[name] = [round(at[0] * size[0]), round(at[1] * size[1]), round(at[2] * size[0]), round(at[3] * size[1])]
    return cells


def whole(name, width, height):
    return {name: [0, 0, width, height]}


SUBWAY = {"payraud": (1032, 1560), "keith": (1552, 1560), "brightest": (2072, 1560), "tube": (1032, 2336), "coney": (1032, 3112), "saxoleine": (1552, 3112)}
SHEETS = {
    "art/textures/mall_magic_posters.jpg": grid(3, 2, 1024, 1024, ["kellar", "thurston", "alexander", "kellar_head", "houdini", "zan_zig"]),
    "art/mall/travel_posters.webp": grid(5, 3, 1440, 1296, ["montana", "egypt", "arches", "abruzzo", "aleppo", "amalfi", "caverns", "sanremo", "venezia", "montana_valley", "fountain", "palermo"]),
    "art/mall/video_posters.webp": grid(5, 2, 1440, 864, ["kid_brother", "swan", "romola", "letter", "blue_streak", "crowded_hour", "laugh_clown", "eleven_pm", "pimpernel", "broadway_billy"]),
    "art/textures/mall_east15/posters_candy.webp": grid(3, 2, 1024, 1024, ["carpentier", "mackintosh", "mascotte", "cacao_lacte", "henry", "payraud"]),
    "art/textures/mall_east15/posters_toys.webp": grid(3, 2, 1024, 1024, ["nain_bleu", "pauvre_jacques", "clichy_pierrot", "menagere", "clichy_garden", "clichy_1881"]),
    "art/textures/mall_east16/books_posters.webp": parts("data/mall_east16_sheets.json", ["books_posters"], {"place": "bookmark", "shopper": "gum", "read": "books_wanted", "season": "harpers", "mole": "lippincott", "signing": "hey_fellows"}, (1024, 1024)),
    "art/textures/mall_east16/pets_posters.webp": parts("data/mall_east16_sheets.json", ["pets_posters"], {"good": "elephant", "fish": "aquarium_park", "adopt": "panda", "paws": "polar_bear", "bath": "kangaroo"}, (1024, 1024)),
    "art/textures/mall_west16/photo_posters.webp": grid(3, 2, 1024, 1024, ["kodak", "autographic"]),
    "art/textures/mall_west16/records_posters.webp": grid(3, 2, 1024, 1024, ["black_patti", "orphee", "music_festival", "folies", "pepiniere"]),
    "art/textures/airport/posters.png": parts("data/airport/sheets.json", ["posters"], {"concourse_e": "cfrna", "mezzanine": "airports", "ordinary": "orient", "tuesday": "pilot_smoke", "warm": "sweden"}, (2048, 2048)),
    "art/textures/gym_graphics/posters.webp": parts("data/gym/graphics.json", [], {"swim": "learn_swim", "gala": "swim_health", "mile": "paris_1924", "relay": "amsterdam", "falling": "bobsled", "climb": "chamonix", "around": "paris_bruxelles", "quiet": "orient_cycles", "night": "decoration_day", "league": "columbia", "rings": "athletics", "diving": "skiers", "steam": "vichy"}, (4096, 2904)),
    "art/textures/security/intake_prints.webp": {"be_careful": [512, 0, 512, 720], "sucker": [1536, 0, 512, 720], "censored": [512, 720, 512, 720], "somebody": [1024, 720, 512, 720], "careless": [1536, 720, 512, 720]},
    "art/textures/basement_vault/posters.jpg": grid(3, 2, 1536, 1408, [None, None, "blackout", None, None, "dont_waste"]),
    "art/textures/plant_safety.webp": grid(4, 2, 1920, 1410, ["hands", "handle", "failure", "eyes", "machinery", "work_care", "all_safe", "safety_first"]),
    "art/textures/office80_posters/diligence.webp": whole("finish", 640, 860),
    "art/textures/office80_posters/teamwork.webp": whole("work_care_two", 640, 860),
    "art/textures/office80_posters/patience.webp": whole("another_day", 640, 860),
    "art/textures/office80_posters/lift.webp": whole("scratch", 640, 900),
    "art/textures/office80_posters/resting.webp": whole("library", 640, 900),
    "art/textures/office80_posters/san_telmo.webp": whole("napoli", 640, 900),
    "art/textures/subway_prints/sheet.webp": {name: [*at, 512, 768] for name, at in SUBWAY.items()},
    "art/textures/garage/poster_tires.webp": whole("michelin", 640, 920),
    "art/textures/garage/poster_van.webp": whole("cottin", 640, 920),
    "art/textures/bowling/poster_highball.jpg": whole("ducros", 640, 960),
    "art/textures/bowling/poster_lounge.jpg": whole("pernot", 640, 960),
    "art/textures/bowling/poster_dance.jpg": whole("words_music", 640, 960),
    "art/textures/penthouse_bedroom/posters.jpg": grid(3, 1, 1152, 512, ["grasset", "greiffenhagen"]),
    "art/textures/pier_story/prints.webp": {"water_circus": [1024, 768, 512, 768], "geese": [1536, 768, 512, 768]},
    "art/textures/museum_prints/posters.webp": {"adler": [8, 8, 741, 1112], "wild_life": [765, 8, 627, 940], "totem": [765, 964, 627, 940]},
    "art/textures/aq_prints.webp": {"aquarium": [3584, 1496, 512, 748]},
    "art/pictures/greenhouse/poster_flower_show.jpg": whole("flower_show", 692, 1000),
    "art/pictures/greenhouse/poster_seeds.jpg": whole("suttons", 692, 1000),
    "art/pictures/greenhouse/poster_morning_glory.jpg": whole("pansies", 692, 1000),
    "art/pictures/greenhouse/poster_crown.jpg": whole("berries", 692, 1000),
    "art/pictures/greenhouse/poster_desert.jpg": whole("grass", 692, 1000),
    "art/pictures/greenhouse/poster_fern_food.jpg": whole("chase", 692, 1000),
}
for film in ["metropolis", "phantom", "caligari", "pilgrim", "lost_world", "wings", "ben_hur", "greene", "zeppelin", "inhumaine", "night_club", "nibelungen"]:
    SHEETS[f"art/theater_posters/{film}.webp"] = whole(film, 800, 1200)

_last = 0.0


def get(url):
    global _last
    for turn in range(6):
        time.sleep(max(0.0, _last + 3.0 - time.time()))
        _last = time.time()
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "poster-fetch/1.0"}), timeout=90).read()
        except urllib.error.HTTPError as error:
            if error.code != 429 or turn == 5:
                raise
            time.sleep(int(error.headers.get("retry-after") or 20) + 2)


def original(name):
    """The poster without its scan's black or white surround."""
    path = KEPT / (name + ".jpg")
    if not path.exists():
        KEPT.mkdir(parents=True, exist_ok=True)
        answer = json.loads(get(API + urllib.parse.urlencode({"action": "query", "format": "json", "titles": POSTERS[name]["commons"], "prop": "imageinfo", "iiprop": "url|size", "iiurlwidth": WIDTHS[0]})))
        info = next(iter(answer["query"]["pages"].values()))["imageinfo"][0]
        width = next((width for width in WIDTHS if width < info["width"]), 0)
        # A smaller copy is kinder to Commons than the original.
        address = (info["thumburl"] if width == WIDTHS[0] else info["url"]).split("?")[0]
        if width == WIDTHS[1]:
            address = address.replace("/commons/", "/commons/thumb/", 1) + f"/{width}px-" + address.rsplit("/", 1)[1]
        Image.open(io.BytesIO(get(address))).convert("RGB").save(path, quality=95)
    picture = Image.open(path).convert("RGB")
    cut = POSTERS[name].get("crop") # Left, top, right and bottom, as parts of 1.
    if cut:
        w, h = picture.size
        picture = picture.crop((round(cut[0] * w), round(cut[1] * h), round(cut[2] * w), round(cut[3] * h)))
    return trimmed(picture)


def trimmed(picture):
    """Without the plain black or white rim of a scan, up to a twentieth on each side."""
    w, h = picture.size
    gray = picture.convert("L")

    def rim(length, line):
        for i in range(round(length * 0.05)):
            light = ImageStat.Stat(gray.crop(line(i)))
            if not (light.stddev[0] < 12 and (light.mean[0] < 42 or light.mean[0] > 226)):
                return min(i + 2, length // 20) if i else 0
        return round(length * 0.05)

    return picture.crop((rim(w, lambda i: (i, 0, i + 1, h)), rim(h, lambda i: (0, i, w, i + 1)), w - rim(w, lambda i: (w - i - 1, 0, w - i, h)), h - rim(h, lambda i: (0, h - i - 1, w, h - i))))


def edge(picture):
    """The usual color along a poster's edge, for its margin."""
    w, h = picture.size
    strips = [picture.crop(box).resize((64, 1)) for box in [(0, 0, w, 6), (0, h - 6, w, h)]] + [picture.crop(box).resize((1, 64)) for box in [(0, 0, 6, h), (w - 6, 0, w, h)]]
    dots = [dot for strip in strips for dot in strip.get_flattened_data()]
    return tuple(sorted(dot[i] for dot in dots)[len(dots) // 2] for i in range(3))


def fitted(name, width, height):
    picture = original(name)
    w, h = picture.size
    over = (w / h) / (width / height)
    if over > 1: # Too wide.
        keep = max(1 / over, 1 - SPARE)
        picture = picture.crop((round(w * (1 - keep) / 2), 0, round(w * (1 + keep) / 2), h))
    else:
        keep = max(over, 1 - SPARE)
        picture = picture.crop((0, round(h * (1 - keep) / 2), w, round(h * (1 + keep) / 2)))
    paper = Image.new("RGB", (width, height), edge(picture))
    picture = ImageOps.contain(picture, (width, height), Image.LANCZOS)
    paper.paste(picture, ((width - picture.width) // 2, (height - picture.height) // 2))
    return paper


def make(path, cells):
    file = ROOT / path
    if file.exists():
        sheet = Image.open(file)
        sheet = sheet.convert("RGBA" if sheet.mode in ("RGBA", "LA", "P") else "RGB")
    else:
        file.parent.mkdir(parents=True, exist_ok=True)
        sheet = Image.new("RGB", (max(x + w for x, y, w, h in cells.values()), max(y + h for x, y, w, h in cells.values())))
    for name, (x, y, w, h) in cells.items():
        poster = fitted(name, w, h)
        if sheet.mode == "RGBA": # Torn paper keeps its edge.
            poster.putalpha(sheet.crop((x, y, x + w, y + h)).getchannel("A"))
        sheet.paste(poster, (x, y))
    if file.suffix == ".png":
        sheet.save(file, optimize=True)
    else:
        sheet.save(file, quality=90, **({"method": 6} if file.suffix == ".webp" else {}))
    print(path, sheet.size, file.stat().st_size // 1024, "KB")


def record():
    """Writes a line of docs/assets.csv for every poster."""
    table = ROOT / "docs" / "assets.csv"
    lines = table.read_text().splitlines(keepends=True)
    kept = [line for line in lines if "(vintage poster " not in line]
    out = io.StringIO()
    writer = csv.writer(out, lineterminator="\n")
    for path, cells in SHEETS.items():
        for name in cells:
            poster = POSTERS[name]
            page = "https://commons.wikimedia.org/wiki/" + urllib.parse.quote(poster["commons"].replace(" ", "_"), safe=":/(),")
            writer.writerow([f"{path} (vintage poster {name})", f"{poster['title']}, {poster['year']}", page, poster["artist"], poster["licence"]])
    table.write_text("".join(kept) + out.getvalue())


if __name__ == "__main__":
    for path, cells in SHEETS.items():
        if len(sys.argv) < 2 or any(word in path for word in sys.argv[1:]):
            make(path, cells)
    record()
