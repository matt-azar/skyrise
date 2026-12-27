#!/usr/bin/env python3
"""Fetches the paintings on the hotel's walls: tools/assets/hotel_paintings.py

All are CC0 pictures from museums that open their collections. Each goes in
art/pictures/hotel/, made smaller, with a line in docs/assets.csv and its label in
data/hotel_paintings.json. To add one, give it a name, a museum and the museum's own
number here, and hang it with the prop kind "hotel_painting". Needs Pillow.
"""
import csv, io, json, re, urllib.parse, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
FOLDER = "art/pictures/hotel"
LONGEST = 1024
EDGE = 0.012 # Cut from every side: photographs show the canvas's worn edge.
FRAMED = {"horse_fair": 0.045} # Photographed in a frame.
PAINTINGS = {
	"oxbow": ("met", 10497), "landers_peak": ("met", 10154), "aegean": ("met", 10480), "andes": ("met", 10481),
	"goblet": ("met", 10499), "madame_x": ("met", 12127), "dance_class": ("met", 438817), "water_pitcher": ("met", 437881),
	"wheat_field": ("met", 436535), "card_players": ("met", 435868), "musicians": ("met", 435844), "sideshow": ("met", 437654),
	"horse_fair": ("met", 435702), "thunder_storm": ("met", 11050), "fortune_teller": ("met", 436838), "great_wave": ("met", 45434),
	"whalers": ("met", 437854), "lion": ("met", 438822), "island": ("met", 435683), "skull": ("met", 435904),
	"flowers": ("met", 436634), "moon_gazers": ("met", 438417), "moonlight": ("met", 441933), "gulf_stream": ("met", 11122),
	"northeaster": ("met", 11130), "berceuse": ("met", 437984), "straw_hat": ("met", 436532), "orion": ("met", 437326),
	"saddle_horse": ("met", 11135), "beeches": ("met", 10786), "delaware": ("met", 11417),
	"marquand": ("met", 12108), "kennedy": ("met", 10466), "whistler": ("met", 10469), "lady_in_black": ("met", 10470),
	"harvesters": ("met", 435809), "venice": ("met", 437853), "boulevard": ("met", 437310),
	"twilight": ("cma", 141639), "race_track": ("cma", 110180), "tiger": ("cma", 126769), "schroon": ("cma", 93014), "redon_flowers": ("cma", 115067),
	"paris_street": ("aic", 20684), "moulin_rouge": ("aic", 61128), "bedroom": ("aic", 28560), "nocturne": ("aic", 56905),
	"herring_net": ("aic", 25865), "two_sisters": ("aic", 14655),
}


def get(url: str) -> bytes:
	for tries in range(4):
		try:
			return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=60).read()
		except OSError:
			if tries == 3:
				raise


def look_up(museum: str, number: int) -> dict[str, str]:
	if museum == "met":
		found = json.loads(get(f"https://collectionapi.metmuseum.org/public/collection/v1/objects/{number}"))
		assert found["isPublicDomain"], number
		return dict(title=found["title"], artist=found["artistDisplayName"], date=found["objectDate"], image=found["primaryImage"], page=found["objectURL"])
	if museum == "cma":
		found = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
		assert found["share_license_status"] == "CC0", number
		return dict(title=found["title"], artist=found["creators"][0]["description"], date=found["creation_date"], image=found["images"]["web"]["url"], page=found["url"])
	found = json.loads(get(f"https://api.artic.edu/api/v1/artworks/{number}?fields=title,artist_title,date_display,is_public_domain,image_id"))["data"]
	assert found["is_public_domain"], number
	return dict(title=found["title"], artist=found["artist_title"], date=found["date_display"], image=f"https://www.artic.edu/iiif/2/{found['image_id']}/full/843,/0/default.jpg", page=f"https://www.artic.edu/artworks/{number}")


def fetch(name: str) -> tuple[str, dict[str, str]]:
	found = look_up(*PAINTINGS[name])
	picture = Image.open(io.BytesIO(get(urllib.parse.quote(found["image"], safe=":/,"))))
	picture.draft("RGB", (LONGEST * 2, LONGEST * 2))
	picture = picture.convert("RGB")
	edge = round(min(picture.size) * FRAMED.get(name, EDGE))
	picture = picture.crop((edge, edge, picture.width - edge, picture.height - edge))
	picture.thumbnail((LONGEST, LONGEST))
	picture.save(ROOT / FOLDER / f"{name}.jpg", quality=84)
	for key in ("title", "artist"):
		found[key] = re.sub(r"\s*\(.*\)$", "", found[key]).strip()
	found["shape"] = round(picture.width / picture.height, 4)
	return name, found


if __name__ == "__main__":
	(ROOT / FOLDER).mkdir(parents=True, exist_ok=True)
	with ThreadPoolExecutor(6) as pool:
		works = dict(pool.map(fetch, PAINTINGS))
	labels = {name: {key: work[key] for key in ("title", "artist", "date", "shape")} for name, work in works.items()}
	(ROOT / "data/hotel_paintings.json").write_text(json.dumps(labels, indent=1, ensure_ascii=False) + "\n")
	table = ROOT / "docs/assets.csv"
	rows = {row["path"]: row for row in csv.DictReader(table.open())}
	for name, work in works.items():
		path = f"{FOLDER}/{name}.jpg"
		rows[path] = dict(path=path, description=f"{work['title']}, {work['date']}", source=work["page"], author=work["artist"], licence="CC0")
	with table.open("w", newline="") as file:
		writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
		writer.writeheader()
		writer.writerows(rows.values())
