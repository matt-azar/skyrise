#!/usr/bin/env python3
"""Fetches the paintings in the white room: tools/assets/white_room_paintings.py

All are CC0 pictures from the Cleveland Museum of Art. Each goes in
art/pictures/white_room/, made smaller, with a line in docs/assets.csv and its label in
data/white_room_paintings.json. Hang one with the prop kind "wr_suite_painting".

Whoever made the room copied these from a distance, so two are not quite right. MISSED
says which spots were not clear in their source. Needs Pillow, NumPy and SciPy.
"""
import csv, io, json, re, urllib.request
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
FOLDER = "art/pictures/white_room"
LONGEST = 1200
EDGE = 0.012
PAINTINGS = {"vineyard": 125944, "see_saw": 125945, "swing": 125946, "dancers": 117774, "declaration": 124084, "music": 125949}
# Lines (x, y, x, y, width) and faces (x, y, half width, half height), as shares of the picture.
MISSED = {
	"swing": {"what": "the ropes", "lines": [(0.4645, 0.352, 0.4845, 0.503, 0.007), (0.6345, 0.362, 0.6275, 0.519, 0.007)]},
	"declaration": {"what": "two faces", "faces": [(0.677, 0.584, 0.0105, 0.0122), (0.7365, 0.612, 0.0135, 0.0135)]},
}


def get(url: str) -> bytes:
	return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=120).read()


def leave_out(picture: Image.Image, missed: dict) -> Image.Image:
	"""Fills each spot from what surrounds it, then gives it back the grain of the canvas."""
	pixels = np.asarray(picture).astype(float)
	high, wide = pixels.shape[:2]
	y, x = np.mgrid[0:high, 0:wide].astype(float)
	mask = np.zeros((high, wide), bool)
	for x0, y0, x1, y1, thick in missed.get("lines", []):
		a, b = np.array([x0 * wide, y0 * high]), np.array([x1 * wide, y1 * high])
		along = np.clip(((x - a[0]) * (b - a)[0] + (y - a[1]) * (b - a)[1]) / np.sum((b - a) ** 2), 0, 1)
		mask |= np.hypot(x - a[0] - along * (b - a)[0], y - a[1] - along * (b - a)[1]) < thick * wide
	for cx, cy, rx, ry in missed.get("faces", []):
		mask |= ((x - cx * wide) / (rx * wide)) ** 2 + ((y - cy * high) / (ry * high)) ** 2 < 1
	fixed = pixels.copy()
	left = mask.copy()
	while left.any(): # From the edges inward.
		rim = left & binary_dilation(~left)
		weight = gaussian_filter((~left).astype(float), 2.0)
		for c in range(3):
			fixed[..., c][rim] = (gaussian_filter(fixed[..., c] * ~left, 2.0) / np.maximum(weight, 1e-6))[rim]
		left &= ~rim
	smooth = np.stack([gaussian_filter(fixed[..., c], 1.5) for c in range(3)], -1)
	grain = pixels - np.stack([gaussian_filter(pixels[..., c], 1.2) for c in range(3)], -1)
	borrowed = np.roll(grain, round(0.09 * wide), axis=1)
	soft = gaussian_filter(mask.astype(float), 1.2)[..., None]
	out = pixels * (1 - soft) + (smooth + borrowed * 0.6) * soft
	return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


if __name__ == "__main__":
	(ROOT / FOLDER).mkdir(parents=True, exist_ok=True)
	labels: dict[str, dict] = {}
	table = ROOT / "docs/assets.csv"
	rows = {row["path"]: row for row in csv.DictReader(table.open())}
	for name, number in PAINTINGS.items():
		found = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
		assert found["share_license_status"] == "CC0", number
		picture = Image.open(io.BytesIO(get(found["images"]["print"]["url"]))).convert("RGB")
		picture.thumbnail((LONGEST, LONGEST), Image.LANCZOS)
		if name in MISSED:
			picture = leave_out(picture, MISSED[name])
		edge = round(min(picture.size) * EDGE)
		picture = picture.crop((edge, edge, picture.width - edge, picture.height - edge))
		picture.save(ROOT / FOLDER / f"{name}.jpg", quality=86)
		artist = re.sub(r"\s*\(.*\)$", "", found["creators"][0]["description"])
		labels[name] = {"title": found["title"], "artist": artist, "date": found["creation_date"], "shape": round(picture.width / picture.height, 4), "altered": name in MISSED}
		about = f"{found['title']}, {found['creation_date']}" + (f", with {MISSED[name]['what']} left out" if name in MISSED else "")
		path = f"{FOLDER}/{name}.jpg"
		rows[path] = dict(path=path, description=about, source=found["url"], author=artist, licence="CC0")
	(ROOT / "data/white_room_paintings.json").write_text(json.dumps(labels, indent=1, ensure_ascii=False) + "\n")
	with table.open("w", newline="") as file:
		writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
		writer.writeheader()
		writer.writerows(rows.values())
