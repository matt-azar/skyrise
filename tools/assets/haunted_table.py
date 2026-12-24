#!/usr/bin/env python3
"""Fetches the dining room's portraits and paints them eating: tools/assets/haunted_table.py

The pictures are CC0, from The Metropolitan Museum of Art. Each is toned like old varnish
and saved three times in art/pictures/haunted/: as it hangs, with a napkin tucked in, and
after the soup. Also draws the carpet. Needs Pillow and numpy.
"""
import csv, io, json, math, random, urllib.parse, urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "art/pictures/haunted"
CARPET = ROOT / "art/textures/haunted_table"
SIZE = (480, 600)
# name: museum number, crop [left, top, right] as parts of the width and height, the chin, and the napkin's width, as parts of the picture made here
PORTRAITS = {
	"table_obadiah": (12825, (0.05, 0.02, 0.95), (0.55, 0.455), 0.36),
	"table_constance": (12827, (0.1, 0.03, 0.98), (0.48, 0.425), 0.34),
	"table_reverend": (11983, (0.05, 0.02, 0.95), (0.53, 0.52), 0.36),
	"table_lavinia": (11683, (0.05, 0.02, 0.95), (0.52, 0.5), 0.36),
}


def get(url: str) -> bytes:
	return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=60).read()


def varnish(picture: Image.Image) -> Image.Image:
	"""Black and white photographs of paintings become brown and gold ones."""
	grey = np.asarray(picture.convert("L"), float) / 255.0
	grey = np.clip((grey - 0.04) * 1.05, 0, 1)[..., None]
	dark, middle, light = (np.array(c, float) for c in ((20, 13, 9), (142, 92, 58), (242, 218, 172)))
	toned = np.where(grey < 0.5, dark + (middle - dark) * grey * 2, middle + (light - middle) * (grey * 2 - 1))
	flat = np.asarray(picture.convert("RGB"), float)
	if np.abs(flat[..., 0] - flat[..., 2]).mean() > 12: # Already in color.
		toned = flat * 0.75 + toned * 0.25
	y, x = np.mgrid[0:toned.shape[0], 0:toned.shape[1]]
	edge = np.hypot(x / toned.shape[1] - 0.5, y / toned.shape[0] - 0.5)
	toned *= np.clip(1.25 - edge * 1.1, 0.4, 1)[..., None]
	return Image.fromarray(np.clip(toned, 0, 255).astype("uint8"))


def napkin(picture: Image.Image, chin: tuple[float, float], wide: float, eaten: bool) -> Image.Image:
	w, h = picture.size
	cx, top, half = chin[0] * w, chin[1] * h, wide * w / 2
	outline = [(cx - half * 0.34, top), (cx, top + 16), (cx + half * 0.34, top - 2), (cx + half * 0.8, top + half * 0.85), (cx + half, top + half * 1.9),
		(cx + half * 0.35, top + half * 2.15), (cx - half * 0.05, top + half * 2.5), (cx - half * 0.4, top + half * 2.1), (cx - half, top + half * 1.85), (cx - half * 0.78, top + half * 0.8)]
	mask = Image.new("L", (w, h))
	ImageDraw.Draw(mask).polygon(outline, fill=255)
	mask = mask.filter(ImageFilter.GaussianBlur(5)).point(lambda v: 255 if v > 120 else 0).filter(ImageFilter.GaussianBlur(1.2))
	y, x = np.mgrid[0:h, 0:w].astype(float)
	# Folds run out from the collar like a fan.
	angle, far = np.arctan2(x - cx, y - top + 40), np.hypot(x - cx, y - top + 40) / half
	fold = 0.5 + 0.5 * np.sin(angle * 11 + np.sin(far * 2.5) * 0.7)
	fold = fold ** 1.6
	side = np.clip(0.9 - (x - cx) / half * 0.22, 0.4, 1.1)
	shade = np.clip((0.68 + 0.32 * fold) * side * (0.8 + 0.2 * np.clip(far, 0, 1)), 0, 1)
	grain = np.random.default_rng(4).normal(0, 0.035, (h, w))
	cloth = np.clip((shade + grain)[..., None], 0, 1) * np.array([216.0, 188, 142])
	cloth = Image.fromarray(cloth.astype("uint8")).filter(ImageFilter.GaussianBlur(0.8))
	shadow = ImageChops.offset(mask, 5, 8).filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v * 0.6))
	picture = Image.composite(Image.new("RGB", (w, h), (8, 5, 4)), picture, shadow)
	picture = Image.composite(cloth, picture, mask)
	if eaten:
		dice, soup = random.Random(cx), Image.new("L", (w, h))
		brush = ImageDraw.Draw(soup)
		for _ in range(26):
			px, py, r = dice.gauss(cx + 6, half * 0.26), dice.gauss(top + half * 1.1, half * 0.42), dice.uniform(1, 5.5)
			brush.ellipse((px - r, py - r, px + r, py + r * dice.uniform(1, 2.1)), fill=dice.randint(150, 235))
		soup = ImageChops.multiply(soup.filter(ImageFilter.GaussianBlur(1.5)), mask)
		picture = Image.composite(Image.new("RGB", (w, h), (104, 56, 22)), picture, soup)
	return picture


def carpet() -> Image.Image:
	"""A moth over a lily in a trellis, with borders. The long side is 6 meters and the short one 3.4."""
	w, h, unit = 1536, 870, 128
	plum, wine, gold, green, black = (46, 20, 34), (84, 30, 40), (150, 112, 60), (58, 66, 44), (18, 12, 16)
	field = Image.new("RGB", (w, h), plum)
	brush = ImageDraw.Draw(field)

	def shape(cx, cy, points, fill, scale=1.0):
		for side in (-1, 1):
			brush.polygon([(cx + side * x * scale, cy + y * scale) for x, y in points], fill=fill)

	for row in range(-1, h // 64 + 2):
		for column in range(-1, w // unit + 2):
			cx, cy = column * unit + (row % 2) * 64, row * 64
			if row % 2 == 0: # A moth.
				shape(cx, cy, [(0, -6), (14, -20), (36, -18), (30, -2), (8, 4)], gold)
				shape(cx, cy, [(0, 0), (22, 4), (20, 18), (6, 12)], wine)
				shape(cx, cy, [(0, -12), (3, -8), (3, 14), (0, 18)], black)
				shape(cx, cy, [(20, -14), (25, -14), (25, -9), (20, -9)], black)
			else: # A lily.
				shape(cx, cy, [(0, 22), (4, 4), (18, -8), (30, -24), (12, -16), (6, -6), (0, -28)], (134, 104, 92))
				shape(cx, cy, [(0, 24), (16, 14), (28, 22), (12, 26)], green)
	for inset, color, wide in ((0, black, 14), (14, gold, 6), (20, wine, 62), (82, gold, 5), (87, black, 8)):
		for i in range(wide):
			brush.rectangle((inset + i, inset + i, w - 1 - inset - i, h - 1 - inset - i), outline=color)
	along = [(x, y) for y in (51, h - 52) for x in range(51, w - 40, 47)] + [(x, y) for x in (51, w - 52) for y in range(98, h - 90, 47)]
	for i, (x, y) in enumerate(along):
		shape(x, y, [(0, -18), (9, 0), (0, 18)], gold if i % 2 else green)
		shape(x, y, [(0, -7), (4, 0), (0, 7)], black)
	worn = np.asarray(field, float)
	dice = np.random.default_rng(3)
	thread = dice.normal(1, 0.09, (h, w)) * (1 + 0.06 * np.sin(np.arange(h) * 2.2))[:, None]
	patches = Image.fromarray((dice.random((12, 20)) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)
	fade = np.asarray(patches, float) / 255.0
	worn = worn * thread[..., None] * (0.75 + 0.35 * fade[..., None]) + np.array([26, 22, 17]) * np.clip(fade - 0.6, 0, 1)[..., None]
	return Image.fromarray(np.clip(worn, 0, 255).astype("uint8")).filter(ImageFilter.GaussianBlur(0.6))


def record(rows: list[dict[str, str]]) -> None:
	"""Adds lines to docs/assets.csv, leaving the others as they are."""
	table = ROOT / "docs/assets.csv"
	have = {row["path"] for row in csv.DictReader(table.open())}
	with table.open("a", newline="") as file:
		writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
		writer.writerows(row for row in rows if row["path"] not in have)


if __name__ == "__main__":
	FOLDER.mkdir(parents=True, exist_ok=True)
	CARPET.mkdir(parents=True, exist_ok=True)
	rows = [dict(path="art/textures/haunted_table/carpet.jpg", description="Dining room carpet, drawn by tools/assets/haunted_table.py", source="Made for Skyrise", author="Skyrise", licence="CC0")]
	carpet().save(CARPET / "carpet.jpg", quality=86)
	for name, (number, (left, top, right), chin, wide) in PORTRAITS.items():
		found = json.loads(get(f"https://collectionapi.metmuseum.org/public/collection/v1/objects/{number}"))
		assert found["isPublicDomain"], number
		picture = Image.open(io.BytesIO(get(urllib.parse.quote(found["primaryImage"], safe=":/,")))).convert("RGB")
		x, y, wide_px = left * picture.width, top * picture.height, (right - left) * picture.width
		tall = min(wide_px * SIZE[1] / SIZE[0], picture.height - y)
		picture = varnish(picture.crop((round(x), round(y), round(x + wide_px), round(y + tall))).resize(SIZE, Image.LANCZOS))
		for i, made in enumerate((picture, napkin(picture, chin, wide, False), napkin(picture, chin, wide, True))):
			made.save(FOLDER / f"{name}_{i}.jpg", quality=84)
			rows.append(dict(path=f"art/pictures/haunted/{name}_{i}.jpg", description=f"{found['title']}, {found['objectDate']}, toned" + (", and painted over with a napkin" if i else ""), source=found["objectURL"], author=found["artistDisplayName"], licence="CC0"))
	record(rows)
