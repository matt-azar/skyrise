#!/usr/bin/env python3
"""Fetches the posters, photographs and records of the moon base's living rooms: tools/assets/moon_living.py [--cached FOLDER]

Pictures go in art/textures/moon_living/ and records in art/sounds/moon_living_record_*.ogg, each with
its line in docs/assets.csv. Every source is in the public domain in the United States: works of the
federal government (WPA and Park Service posters, NASA photographs, the Air Force's lunar chart),
or published before 1931, and for recordings before 1926. Needs Pillow and ffmpeg.
"""
import csv
import io
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parents[2]
FOLDER = "art/textures/moon_living"
LOC = "https://tile.loc.gov/storage-services/service/pnp/"
ITEM = "https://www.loc.gov/item/"
NASA = "https://images-assets.nasa.gov/image/"
IA = "https://archive.org/download/"
FILM = "a-trip-to-the-moon-le-voyage-dans-la-lune-1902"
STILL = IA + FILM + "/" + FILM + ".thumbs/A%20Trip%20to%20the%20moon%20%28Le%20voyage%20dans%20la%20lune%29%20%281902%29_000"
GOVERNMENT = "Public domain (work of the U.S. government)"
OLD = "Public domain in the US (published before 1931)"
FILMED = "Public domain (published in 1902; the copy is offered under the Public Domain Mark)"
WPA = "Public domain (work of the U.S. government; the Library of Congress knows of no restrictions)"
SHEET = "loc-historic-sheet-mus-"

# name: picture, crop as left, top, right, bottom fractions, longest side, page, title, author, rights
PICTURES = {
	"yellowstone": (LOC + "ppmsca/13300/13399v.jpg", (.012, .012, .984, .988), 1024, ITEM + "2007676133/", "Yellowstone National Park, Ranger Naturalist Service (1938)", "National Park Service, WPA", WPA),
	"zion": (LOC + "ppmsca/13400/13400v.jpg", (.016, .014, .98, .986), 1024, ITEM + "2007676134/", "Zion National Park, Ranger Naturalist Service (1938)", "National Park Service, WPA", WPA),
	"canyon": (LOC + "ppmsca/13300/13397v.jpg", (.014, .012, .984, .986), 1024, ITEM + "2007676131/", "Grand Canyon National Park, a free government service (1938)", "National Park Service, WPA", WPA),
	"lassen": (LOC + "ppmsca/13300/13398v.jpg", (.014, .012, .984, .986), 1024, ITEM + "2007676132/", "Lassen Volcanic National Park, Ranger Naturalist Service (1938)", "National Park Service, WPA", WPA),
	"adler": (LOC + "cph/3b40000/3b48000/3b48700/3b48791v.jpg", (.118, .098, .915, .968), 1024, ITEM + "98508993/", "The drama of the heavens: Adler Planetarium (1939)", "WPA Federal Art Project, Chicago", WPA),
	"america": (LOC + "cph/3b40000/3b48000/3b48700/3b48733v.jpg", (.075, .118, .925, .872), 1024, ITEM + "98518589/", "See America. Visit the national parks (between 1936 and 1941)", "WPA Federal Art Project, New York", WPA),
	"eat": (LOC + "cph/3f00000/3f05000/3f05500/3f05585v.jpg", (.055, .118, .95, .888), 1024, ITEM + "98518333/", "Eat these every day (between 1941 and 1943)", "WPA War Services", WPA),
	"troublesome_moon": (IA + SHEET + "2023795595-troublesome-moon/musihas-100009689.0001.jpg", (.012, .01, .988, .99), 1024, ITEM + "2023795595/", "Sheet music for Troublesome Moon (1912)", "Wm. Tracey and W. Raymond Walker", OLD),
	"alabama_moon": (IA + SHEET + "2023795421-alabama-moon/musihas-100009492.0001.jpg", (.012, .01, .988, .99), 768, ITEM + "2023795421/", "Sheet music for Alabama Moon (1917)", "J. Will Callahan and Egbert Van Alstyne", OLD),
	"mister_moon": (IA + SHEET + "2023791202-oh-you-mister-moon/musihas-100004407.0001.jpg", (.012, .01, .988, .99), 768, ITEM + "2023791202/", "Sheet music for Oh You Mister Moon (1910)", "A. Dubin and Jos. A. Burke", OLD),
	"southern_moon": (IA + SHEET + "2023792262-underneath-the-southern-moon/musihas-100005728.0001.jpg", (.045, .03, .965, .962), 768, ITEM + "2023792262/", "Sheet music for Underneath the Southern Moon (1905)", "Ernest R. Heck and Floyd E. Whitmore", OLD),
	"melies": (IA + FILM + "/A%20Trip%20to%20the%20moon%20%28Le%20voyage%20dans%20la%20lune%29%20%281902%29.mp4#t=409", (.045, .01, .975, .99), 480, "https://archive.org/details/" + FILM, "Still from A Trip to the Moon (1902): the Earth rises", "Georges Méliès", FILMED),
	"still_shell": (STILL + "237.jpg", (.02, .01, .98, .99), 480, "https://archive.org/details/" + FILM, "Still from A Trip to the Moon (1902): building the shell", "Georges Méliès", FILMED),
	"still_cannon": (STILL + "390.jpg", (.02, .01, .98, .99), 480, "https://archive.org/details/" + FILM, "Still from A Trip to the Moon (1902): the cannon", "Georges Méliès", FILMED),
	"still_mushrooms": (STILL + "597.jpg", (.04, .01, .98, .99), 480, "https://archive.org/details/" + FILM, "Still from A Trip to the Moon (1902): the mushroom cave", "Georges Méliès", FILMED),
	"chart": ("https://www.lpi.usra.edu/resources/mapcatalog/LAC/lac57/150dpi.jpg", (.175, .01, .985, .905), 1024, "https://www.lpi.usra.edu/resources/mapcatalog/LAC/lac57/", "Lunar chart LAC 57, Kepler, from telescope photographs (1960s)", "U.S. Air Force, Aeronautical Chart and Information Center", GOVERNMENT),
	"earthrise": (NASA + "as08-14-2383/as08-14-2383~large.jpg", (.2, .18, 1, .98), 1024, "https://images.nasa.gov/details/as08-14-2383", "The Earth over the Moon's horizon, December 24, 1968 (AS08-14-2383)", "NASA", GOVERNMENT),
	"spacewalk": (NASA + "S65-34635/S65-34635~large.jpg", (.05, .08, .95, .98), 768, "https://images.nasa.gov/details/S65-34635", "Outside Gemini IV, June 3, 1965 (S65-34635)", "NASA", GOVERNMENT),
	"agena": (NASA + "S66-25781/S66-25781~large.jpg", (.08, .1, 1, .98), 768, "https://images.nasa.gov/details/S66-25781", "The Agena over the Earth, March 16, 1966 (S66-25781)", "NASA", GOVERNMENT),
	"ranger": (NASA + "PIA02975/PIA02975~orig.jpg", (0, 0, 1, 1), 640, "https://images.nasa.gov/details/PIA02975", "First picture of the Moon by a U.S. spacecraft, Ranger 7, July 31, 1964 (PIA02975)", "NASA/JPL-Caltech", GOVERNMENT),
	"card_moonrise": (LOC + "pcrd/1d00000/1d02000/1d02700/1d02700v.jpg", (.02, .03, .98, .97), 512, ITEM + "2024689063/", "Postcard: Moon-rise on Lake Geneva, Alexandria, Minn. (1910)", "Library of Congress postcard collection", OLD),
	"card_luna": (LOC + "pcrd/1a10000/1a13000/1a13100/1a13158v.jpg", (.02, .03, .98, .97), 512, ITEM + "2025675109/", "Postcard: Calle de la Luna (Moon Street), San Juan (1909)", "Library of Congress postcard collection", OLD),
	"card_windsor": (LOC + "pcrd/1d00000/1d02000/1d02400/1d02442v.jpg", (.02, .03, .98, .97), 512, ITEM + "2024688796/", "Postcard: Moon light on Windsor Lake, North Adams, Mass. (1907)", "Library of Congress postcard collection", OLD),
}
RECORDING = "Public domain (published in the US before 1926; the transfer is offered as public domain)"
# name: recording, page, title, performer, first second kept, seconds kept
RECORDS = {
	"silvery": (IA + "silver1912/silver1912.flac", "https://archive.org/details/silver1912", "By the Light of the Silvery Moon (1912 or earlier)", "Ada Jones and chorus", 0, 240),
	"alabama": (IA + "loc-jukebox-36051-alabama-moon/jukebox-36051_alabama-moon.mp3", "https://archive.org/details/loc-jukebox-36051-alabama-moon", "Alabama Moon (1920)", "Hawaiian Trio", 0, 240),
	"bright": (IA + "loc-jukebox-36843-bright-moon-waltz/jukebox-36843_bright-moon-waltz.mp3", "https://archive.org/details/loc-jukebox-36843-bright-moon-waltz", "Bright Moon Waltz (1920)", "Frank Ferera and Anthony Franchini", 0, 240),
	"winks": (IA + "loc-jukebox-126718-moon-winks/jukebox-126718_moon-winks.mp3", "https://archive.org/details/loc-jukebox-126718-moon-winks", "Moon Winks (1908)", "Arthur Pryor's Band", 0, 240),
}


def kept_as(url: str, cache: Path) -> Path:
	return cache / "".join(c if c.isalnum() else "_" for c in url)[-120:]


def get(url: str, cache: Path) -> bytes:
	kept = kept_as(url, cache)
	if not kept.exists():
		for tries in range(4):
			try:
				kept.write_bytes(urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetcher/1.0"}), timeout=90).read())
				break
			except OSError:
				if tries == 3:
					raise
				time.sleep(8 * (tries + 1))
	return kept.read_bytes()


def record(line: list[str]) -> None:
	"""Adds the asset's line, or renews it, touching no other."""
	table = ROOT / "docs/assets.csv"
	text = io.StringIO()
	csv.writer(text, lineterminator="\n").writerow(line)
	lines = [old for old in table.read_text().splitlines(keepends=True) if not old.startswith(line[0] + ",")]
	table.write_text("".join(lines) + text.getvalue())


if __name__ == "__main__":
	cache = Path(sys.argv[2] if "--cached" in sys.argv else "/tmp/moon_living_downloads")
	cache.mkdir(parents=True, exist_ok=True)
	(ROOT / FOLDER).mkdir(parents=True, exist_ok=True)
	for name, (url, crop, longest, page, title, author, rights) in PICTURES.items():
		if "#t=" in url: # One frame of a film
			url, second = url.split("#t=")
			get(url, cache)
			seen = subprocess.run(["ffmpeg", "-v", "error", "-ss", second, "-i", kept_as(url, cache), "-frames:v", "1", "-f", "image2pipe", "-c:v", "png", "-"], check=True, capture_output=True).stdout
		else:
			seen = get(url, cache)
		picture = Image.open(io.BytesIO(seen)).convert("RGB")
		w, h = picture.size
		picture = picture.crop((round(crop[0] * w), round(crop[1] * h), round(crop[2] * w), round(crop[3] * h)))
		picture.thumbnail((longest, longest), Image.LANCZOS)
		if name.startswith("still") or name == "melies":
			picture = ImageEnhance.Contrast(ImageEnhance.Brightness(picture).enhance(1.25)).enhance(1.1)
		picture.save(ROOT / FOLDER / f"{name}.jpg", quality=86)
		record([f"{FOLDER}/{name}.jpg", title, page, author, rights])
		print(name, picture.size)
	for name, (url, page, title, author, start, length) in RECORDS.items():
		(cache / name).write_bytes(get(url, cache))
		subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", str(start), "-t", str(length), "-i", cache / name, "-ac", "1", "-ar", "22050",
			"-af", "highpass=f=90,loudnorm=I=-19:TP=-2", "-c:a", "libvorbis", "-q:a", "1", ROOT / f"art/sounds/moon_living_record_{name}.ogg"], check=True)
		record([f"art/sounds/moon_living_record_{name}.ogg", title, page, author, RECORDING])
		print(name)
