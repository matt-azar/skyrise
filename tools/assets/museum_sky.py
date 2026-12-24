#!/usr/bin/env python3
"""Fetches the globe theater's maps and stars: art/textures/museum_*/ and
game/props/museum/globe/stars.json, and draws the star wheel. Records them in docs/assets.csv.

  tools/assets/museum_sky.py          Everything
  tools/assets/museum_sky.py stars    Only the stars

NASA's pictures carry no copyright. The star list is the Yale Bright Star Catalogue, which is public
domain. The constellation lines are our own. Needs numpy, Pillow, tifffile and imagecodecs.
"""
import csv
import gzip
import io
import json
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
GIBS = ("https://gibs.earthdata.nasa.gov/wms/epsg4326/best/wms.cgi?SERVICE=WMS&VERSION=1.1.1&REQUEST=GetMap"
        "&SRS=EPSG:4326&BBOX=-180,-90,180,90")
TREK = ("https://trek.nasa.gov/tiles/Mars/EQ/Mars_Viking_MDIM21_ClrMosaic_global_232m/1.0.0/default/default028mm/2/"
        "{row}/{column}.jpg")
LIBRARY = "https://images-assets.nasa.gov/image/{0}/{0}~orig.jpg"
MOON = "https://svs.gsfc.nasa.gov/vis/a000000/a004700/a004720/lroc_color_16bit_srgb_4k.tif"
STARS = "http://tdc-www.harvard.edu/catalogs/bsc5.dat.gz"
FAINTEST = 5.0
SOUTHERNMOST = -50.0 # Lower stars never rise over New York.
# Bayer letters joined in order. "/" lifts the pen.
FIGURES = {
    "Ori": "Alp Gam Del Eps Zet Kap Bet Del / Alp Zet / Alp Lam Gam",
    "UMa": "Eta Zet Eps Del Gam Bet Alp Del",
    "UMi": "Alp Del Eps Zet Bet Gam Eta Zet",
    "Cas": "Eps Del Gam Alp Bet",
    "Cyg": "Alp Gam Eta Bet / Del Gam Eps Zet",
    "Lyr": "Alp Zet Bet Gam Del Zet",
    "Aql": "Bet Alp Gam / Alp Del Eta The / Del Zet / Del Lam",
    "Leo": "Alp Eta Gam Zet Mu Eps / Gam Del Bet The Alp / Del The",
    "Gem": "Alp Eps Mu Eta / Bet Del Zet Gam / Alp Bet",
    "Tau": "Bet Eps Gam Alp Zet / Gam Lam Omi",
    "Aur": "Alp Bet The Iot Alp / Iot Eta",
    "CMa": "Alp Bet / Alp Omi2 Del Eps / Del Eta",
    "CMi": "Alp Bet",
    "Peg": "Alp Bet / Alp Gam / Alp Zet The Eps",
    "And": "Alp Del Bet Gam",
    "Per": "Eta Gam Alp Del Eps Xi Zet / Alp Kap Bet Rho",
    "Sco": "Bet Del Pi / Del Sig Alp Tau Eps Mu1 Zet2 Eta The Iot1 Kap Lam",
    "Sgr": "Gam2 Del Lam Phi Sig Tau Zet Phi / Zet Eps Del / Eps Gam2",
    "Boo": "Alp Eps Del Bet Gam Rho Alp / Alp Eta",
    "Vir": "Alp Gam Eta Bet / Gam Del Eps / Alp Zet Del",
    "CrB": "The Bet Alp Gam Del Eps Iot",
    "Her": "Eta Pi Eps Zet Eta Sig / Zet Bet / Eps Del",
    "Cep": "Alp Bet Gam Iot Zet Alp / Iot Bet",
    "Dra": "Lam Kap Alp Iot The Eta Zet Phi Del Xi Gam Bet Nu2 Xi",
    "Ari": "Gam2 Bet Alp",
    "Crv": "Alp Eps Gam Del Bet Eps",
    "Cap": "Alp2 Bet1 Psi Ome Zet Del The Alp2",
    "Aqr": "Eps Bet Alp Gam Zet Eta / Alp The Lam Del",
}
ACROSS = [("Alp And", "Bet Peg"), ("Alp And", "Gam Peg")] # The Great Square.


def get(url):
    ask = urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"})
    return urllib.request.urlopen(ask, timeout=180).read()


def picture(url):
    return Image.open(io.BytesIO(get(url))).convert("RGB")


def layer(name, wide, kind="jpeg", day=""):
    return f"{GIBS}&LAYERS={name}&WIDTH={wide}&HEIGHT={wide // 2}&FORMAT=image/{kind}" + (f"&TIME={day}" if day else "")


def numbers(image):
    return np.asarray(image, np.float32) / 255


def save(name, values, description, source, author="NASA", quality=80):
    image = values if isinstance(values, Image.Image) else Image.fromarray((np.clip(values, 0, 1) * 255).astype(np.uint8))
    folder = ROOT / "art" / "textures" / name
    folder.mkdir(parents=True, exist_ok=True)
    image.save(folder / "color.jpg", quality=quality, optimize=True)
    record(f"art/textures/{name}/", description, source, author)
    print(name, image.size, (folder / "color.jpg").stat().st_size // 1024, "KB")


def record(path, description, source, author):
    table = ROOT / "docs" / "assets.csv"
    with table.open(encoding="utf-8", newline="") as file:
        rows = {row["path"]: row for row in csv.DictReader(file)}
    rows[path] = {"path": path, "description": description, "source": source, "author": author, "licence": "Public domain"}
    with table.open("w", encoding="utf-8", newline="") as file:
        writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows.values())


def smooth(low, high, x):
    x = np.clip((x - low) / (high - low), 0, 1)
    return x * x * (3 - 2 * x)


def maps():
    site = "https://www.earthdata.nasa.gov/engage/open-data-services-software/earthdata-developer-portal/gibs-api"
    save("museum_earth", picture(layer("BlueMarble_ShadedRelief_Bathymetry", 4096)),
         "Blue Marble with sea floor", site, "NASA Earth Observatory")
    # Only the lamps. The moonlit land under them would not go out.
    night = numbers(picture(layer("VIIRS_Black_Marble", 4096, day="2016-01-01")))
    save("museum_city_lights", smooth(0.0, 0.5, night[..., 0] - night[..., 2] * 0.62) ** 0.6,
         "Black Marble 2016, lights only", site, "NASA Earth Observatory")
    sky = numbers(picture(layer("VIIRS_SNPP_CorrectedReflectance_TrueColor", 2048, day="2023-06-21")))
    save("museum_clouds", smooth(0.35, 1.05, sky.min(2)), "Clouds of June 21, 2023", site, "NASA Worldview")
    warm = Image.open(io.BytesIO(get(layer("GHRSST_L4_MUR_Sea_Surface_Temperature", 2048, "png", "2026-07-01")))).convert("RGBA")
    land = Image.new("RGBA", warm.size, (22, 24, 26, 255))
    land.alpha_composite(warm)
    save("museum_sea_warmth", land.convert("RGB"), "Sea surface temperature, July 1, 2026", site, "NASA JPL")
    import tifffile
    moon = tifffile.imread(io.BytesIO(get(MOON)))
    moon = Image.fromarray((moon[..., :3] >> 8).astype(np.uint8)).resize((2048, 1024), Image.LANCZOS)
    save("museum_moon", moon, "CGI Moon Kit color map", "https://svs.gsfc.nasa.gov/4720", "NASA Scientific Visualization Studio")
    mars = Image.new("RGB", (2048, 1024))
    for row in range(4):
        for column in range(8):
            mars.paste(picture(TREK.format(row=row, column=column)), (column * 256, row * 256))
    save("museum_mars", mars, "Viking color mosaic", "https://trek.nasa.gov/mars/", "NASA, JPL and USGS")
    venus = Image.new("RGB", (2048, 1024))
    for side, name in enumerate(["PIA00255", "PIA00256"]):
        venus.paste(picture(LIBRARY.format(name)).resize((1024, 1024), Image.LANCZOS), (side * 1024, 0))
    save("museum_venus", venus, "Magellan radar map", "https://photojournal.jpl.nasa.gov/catalog/PIA00255", "NASA and JPL")
    save("museum_jupiter", picture(LIBRARY.format("PIA07782")).resize((2048, 1024), Image.LANCZOS), "Cassini map of Jupiter",
         "https://photojournal.jpl.nasa.gov/catalog/PIA07782", "NASA, JPL and Space Science Institute")


def stars():
    found, places = [], {}
    for line in gzip.decompress(get(STARS)).decode("latin-1").splitlines():
        if not line[75:77].strip() or not line[102:107].strip():
            continue
        right = 15 * (int(line[75:77]) + int(line[77:79]) / 60 + float(line[79:83]) / 3600)
        up = int(line[84:86]) + int(line[86:88]) / 60 + int(line[88:90]) / 3600
        up = -up if line[83] == "-" else up
        bright = float(line[102:107])
        color = float(line[109:114]) if line[109:114].strip() else 0.4
        name = f"{line[7:11].replace(' ', '')} {line[11:14].strip()}"
        if line[7:11].strip():
            old = places.get(name)
            if old is None or bright < old[2]:
                places[name] = (round(right, 2), round(up, 2), bright)
        if bright <= FAINTEST and up >= SOUTHERNMOST:
            found.append([round(right, 2), round(up, 2), bright, color])
    found.sort(key=lambda star: star[2])

    def place(letter, area):
        for name in (letter, letter + "1", letter + "2", letter.rstrip("12")):
            if f"{name} {area}" in places:
                return list(places[f"{name} {area}"][:2])
        raise SystemExit(f"no star {letter} {area}")

    lines = []
    for area, path in FIGURES.items():
        for stroke in path.split(" / "):
            points = [place(letter, area) for letter in stroke.split()]
            lines += [a + b for a, b in zip(points, points[1:])]
    lines += [place(*a.split()) + place(*b.split()) for a, b in ACROSS]
    out = ROOT / "game" / "props" / "museum" / "globe" / "stars.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    row = lambda items: "[\n" + ",\n".join(json.dumps(item, separators=(",", ":")) for item in items) + "\n]"
    out.write_text('{"about": "Right ascension, declination, magnitude and color of each star, brightest first; then lines",\n'
                   '"stars": ' + row(found) + ',\n"lines": ' + row(lines) + "}\n")
    record("game/props/museum/globe/stars.json", "Yale Bright Star Catalogue, 5th edition, bright part",
           "http://tdc-www.harvard.edu/catalogs/bsc5.html", "D. Hoffleit and W. H. Warren Jr.")
    print(len(found), "stars", len(lines), "lines")


def wheel():
    """A cardboard star wheel: the sky to turn, and a cover with New York's horizon cut out."""
    from PIL import ImageDraw, ImageFont
    size, big = 512, 2048
    half = big / 2
    folder = ROOT / "art" / "textures" / "museum_star_wheel"
    folder.mkdir(parents=True, exist_ok=True)
    reach = 90 - SOUTHERNMOST

    def spot(right, up, scale=0.97):
        away = (90 - up) / reach * half * scale
        return half + away * np.sin(np.radians(right)), half - away * np.cos(np.radians(right))

    data = json.loads((ROOT / "game/props/museum/globe/stars.json").read_text())
    disc = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(disc)
    draw.ellipse((0, 0, big - 1, big - 1), fill=(18, 32, 62, 255))
    for a, b, c, d in data["lines"]:
        draw.line((*spot(a, b), *spot(c, d)), fill=(92, 120, 168, 255), width=5)
    for right, up, bright, _ in data["stars"]:
        dot = max(2.5, 17 - 3.1 * bright)
        x, y = spot(right, up)
        draw.ellipse((x - dot, y - dot, x + dot, y + dot), fill=(250, 244, 222, 255))
    disc.resize((size, size), Image.LANCZOS).save(folder / "disc.png", optimize=True)
    cover = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(cover)
    draw.ellipse((0, 0, big - 1, big - 1), fill=(226, 214, 180, 255))
    draw.ellipse((24, 24, big - 25, big - 25), outline=(122, 42, 34, 255), width=8)
    edge = []
    tilt = np.radians(40.76)
    for around in np.radians(np.arange(0, 360, 2)):
        up = np.arcsin(np.cos(tilt) * np.cos(around))
        hour = np.arctan2(-np.sin(around), -np.sin(tilt) * np.cos(around))
        away = (90 - np.degrees(up)) / reach * half * 0.902
        edge.append((half + away * np.sin(hour), half + away * np.cos(hour)))
    draw.polygon(edge, fill=(0, 0, 0, 0))
    draw.line(edge + edge[:2], fill=(122, 42, 34, 255), width=10)
    font = ImageFont.truetype(str(ROOT / "art/fonts/serif_bold.ttf"), 96)
    for text, x, y in [("THE SKY TONIGHT", half, 190), ("SOUTH", half, big - 90), ("Wexcombe Museum", half, 310)]:
        draw.text((x, y), text, font=font, fill=(52, 40, 32, 255), anchor="mm")
    cover.resize((size, size), Image.LANCZOS).save(folder / "cover.png", optimize=True)
    table = ROOT / "docs" / "assets.csv"
    rows = list(csv.reader(table.open(encoding="utf-8", newline="")))
    if not any(row[0].endswith("museum_star_wheel/") for row in rows):
        with table.open("a", encoding="utf-8", newline="") as file:
            csv.writer(file, lineterminator="\n").writerow(
                ["art/textures/museum_star_wheel/", "Cardboard star wheel", "Made for Skyrise", "Skyrise", "Own work"])


if __name__ == "__main__":
    stars()
    wheel()
    if "stars" not in sys.argv:
        maps()
