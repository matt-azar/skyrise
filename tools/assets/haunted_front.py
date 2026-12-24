#!/usr/bin/env python3
"""Fetches the Merrow family's portraits: tools/assets/haunted_front.py

All are CC0 pictures from the Cleveland Museum of Art. Each goes in art/pictures/haunted/
with a line in docs/assets.csv. Who they are in the house, and where their eyes are, is in
data/haunted_front.json. Needs Pillow.
"""
import csv, io, json, urllib.request
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
FOLDER = "art/pictures/haunted"
TALLEST = 900
EDGE = 0.014 # Cut from every side.
WORN = {"front_cordelia": 0.03, "front_client": 0.02}
PORTRAITS = {"josiah": 95195, "cordelia": 151969, "adelaide": 150056, "ambrose": 155822, "pip": 121188,
	"prudence": 155821, "nobody": 109971, "lemuel": 150016, "hester": 97636, "client": 97421}


def get(url: str) -> bytes:
	return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=60).read()


if __name__ == "__main__":
	(ROOT / FOLDER).mkdir(parents=True, exist_ok=True)
	table = ROOT / "docs/assets.csv"
	listed = {row["path"] for row in csv.DictReader(table.open(newline=""))}
	for id, number in PORTRAITS.items():
		work = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
		assert work["share_license_status"] == "CC0", number
		name = "front_" + id
		picture = Image.open(io.BytesIO(get(work["images"]["web"]["url"]))).convert("RGB")
		edge = round(min(picture.size) * WORN.get(name, EDGE))
		picture = picture.crop((edge, edge, picture.width - edge, picture.height - edge))
		picture.thumbnail((TALLEST, TALLEST))
		picture.save(ROOT / FOLDER / f"{name}.jpg", quality=86)
		path = f"{FOLDER}/{name}.jpg"
		if path not in listed:
			with table.open("a", newline="") as file:
				author = work["creators"][0]["description"] if work["creators"] else "Unknown"
				csv.writer(file, lineterminator="\n").writerow([path, f"{work['title']}, {work['creation_date']}", work["url"], author, "CC0"])
