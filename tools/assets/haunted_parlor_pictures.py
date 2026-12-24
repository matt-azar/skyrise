#!/usr/bin/env python3
"""Fetches the pictures on the walls of the Merrow House's parlor and music room.

All are CC0, from the Cleveland Museum of Art. Each goes in art/pictures/haunted/, made
smaller, with a line in docs/assets.csv. Add one by its number in the museum's catalog.
"""
import io
import json
import urllib.request
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
LONGEST = 768
PICTURES = {"ghost_story": 105224, "hawk_moth": 329329, "violinist": 121261, "company": 155941, "spinet": 168335, "ruins": 114492, "sorrow": 162322, "hamlet": 120383}
# The part to keep, where the photograph shows a frame or paper round it.
CROP = {"sorrow": (0.045, 0.13, 0.86, 0.95), "hamlet": (0.03, 0.03, 0.96, 0.965)}


def get(url: str) -> bytes:
	return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"}), timeout=60).read()


def main() -> None:
	folder = ROOT / "art/pictures/haunted"
	folder.mkdir(parents=True, exist_ok=True)
	table = ROOT / "docs/assets.csv"
	rows = table.read_text()
	for name, number in PICTURES.items():
		work = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
		assert work["share_license_status"] == "CC0", name
		picture = Image.open(io.BytesIO(get(work["images"]["web"]["url"]))).convert("RGB")
		w, h = picture.size
		left, top, right, bottom = CROP.get(name, (0.015, 0.015, 0.985, 0.985))
		picture = picture.crop((round(left * w), round(top * h), round(right * w), round(bottom * h)))
		picture.thumbnail((LONGEST, LONGEST), Image.LANCZOS)
		path = f"art/pictures/haunted/parlor_{name}.jpg"
		picture.save(ROOT / path, quality=86)
		artist = work["creators"][0]["description"].split(" (")[0]
		if path + "," not in rows:
			rows += f'{path},"{work["title"]}, {work["creation_date"]}",{work["url"]},{artist},CC0\n'
		print(name, picture.size, work["title"], work["creation_date"], artist)
	table.write_text(rows)


if __name__ == "__main__":
	main()
