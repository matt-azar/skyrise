#!/usr/bin/env python3
"""Makes the pictures in the bedrooms of the Merrow House.

  tools/assets/haunted_sleep.py            Fetches the portraits and draws the rest
  tools/assets/haunted_sleep.py --drawn    Only draws

Portraits are CC0 pictures from the Art Institute of Chicago and the Cleveland Museum of
Art, in art/pictures/haunted/. The clock's dial, the sampler, the faces in the wallpaper
and the mourning veil are drawn here, in art/textures/haunted_sleep/. Needs Pillow and numpy.
Then run tools/assets/compress.py on both folders.
"""
import csv, io, json, math, random, sys, urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
PICTURES, DRAWN = "art/pictures/haunted", "art/textures/haunted_sleep"
PORTRAITS = {
	"sleep_adelaide_old": ("aic", 59779), "sleep_adelaide_young": ("aic", 64489), "sleep_guest_dog": ("aic", 20697),
	"sleep_guest_captain": ("cma", 95195), "sleep_guest_scott": ("cma", 141936), "sleep_guest_reader": ("cma", 155860),
}


def get(url: str) -> bytes:
	return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=60).read()


def fetch(name: str, museum: str, number: int) -> dict[str, str]:
	if museum == "cma":
		found = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
		assert found["share_license_status"] == "CC0", number
		row = dict(description=f"{found['title']}, {found['creation_date']}", source=found["url"], author=found["creators"][0]["description"].split(" (")[0])
		image = found["images"]["web"]["url"]
	else:
		found = json.loads(get(f"https://api.artic.edu/api/v1/artworks/{number}?fields=title,artist_title,date_display,is_public_domain,image_id"))["data"]
		assert found["is_public_domain"], number
		row = dict(description=f"{found['title']}, {found['date_display']}", source=f"https://www.artic.edu/artworks/{number}", author=found["artist_title"])
		image = f"https://www.artic.edu/iiif/2/{found['image_id']}/full/843,/0/default.jpg"
	picture = Image.open(io.BytesIO(get(image))).convert("RGB")
	edge = round(min(picture.size) * 0.015)
	picture = picture.crop((edge, edge, picture.width - edge, picture.height - edge))
	picture.thumbnail((768, 768))
	path = f"{PICTURES}/{name}.jpg"
	picture.save(ROOT / path, quality=84)
	print(name, picture.size)
	return dict(path=path, licence="CC0", **row)


def font(name: str, points: int) -> ImageFont.FreeTypeFont:
	return ImageFont.truetype(str(ROOT / "art/fonts" / f"{name}.ttf"), points)


def dial() -> Image.Image:
	"""A cream enamel clock face with Roman numerals and one hairline crack."""
	n = 1024
	im = Image.new("RGB", (n, n), "#1a1512")
	d = ImageDraw.Draw(im)
	d.ellipse((6, 6, n - 6, n - 6), fill="#e2d8bd")
	for r, w in ((492, 5), (452, 3)):
		d.ellipse((512 - r, 512 - r, 512 + r, 512 + r), outline="#241c14", width=w)
	for i in range(60):
		a = math.tau * i / 60
		d.line([(512 + math.sin(a) * r, 512 - math.cos(a) * r) for r in (452, 492)], fill="#241c14", width=12 if i % 5 == 0 else 4)
	for i, word in enumerate("XII I II III IIII V VI VII VIII IX X XI".split()):
		tile = Image.new("L", (260, 150), 0)
		ImageDraw.Draw(tile).text((130, 75), word, font=font("serif_bold", 108), fill=255, anchor="mm")
		tile = tile.rotate(-i * 30, expand=True, resample=Image.BICUBIC)
		a = math.tau * i / 12
		im.paste("#1c1510", (round(512 + math.sin(a) * 375 - tile.width / 2), round(512 - math.cos(a) * 375 - tile.height / 2)), tile)
	d.text((512, 660), "Merrow & Daughter", font=font("script", 62), fill="#3a2a1c", anchor="mm")
	d.text((512, 716), "TIME ENOUGH", font=font("serif", 30), fill="#3a2a1c", anchor="mm")
	at, dice = [512.0, 512.0], random.Random(4)
	points = [tuple(at)]
	for i in range(26):
		at[0] += 13 + dice.uniform(-6, 6); at[1] -= 11 + dice.uniform(-12, 9)
		points.append(tuple(at))
	d.line(points, fill="#8a7a60", width=2)
	d.ellipse((490, 490, 534, 534), fill="#8a6a34")
	return im.resize((512, 512), Image.LANCZOS)


SAMPLER = ["HOME IS", "WHERE THEY", "CARRY YOU", "OUT FROM"]


def sampler() -> Image.Image:
	"""Cross-stitch. Red holds the picture's order: how late each stitch is made. Alpha is thread, green its shade, blue its color."""
	wide, high, cell = 96, 112, 8
	glyphs = Image.new("L", (wide, high), 0)
	d = ImageDraw.Draw(glyphs)
	small = font("serif_bold", 13)
	grid: dict[tuple[int, int], int] = {} # (x, y): color
	for i, line in enumerate(SAMPLER):
		d.text((48, 32 + i * 15), line, font=small, fill=255, anchor="mm")
	marks = np.array(glyphs) > 105
	order: list[tuple[int, int, int]] = []
	for i in range(len(SAMPLER)):
		for x in range(wide):
			order += [(x, y, 0) for y in range(24 + i * 15, 39 + i * 15) if marks[y, x]]
	# A moth over lilies below the words, then a border, and last of all two words in red.
	moth = Image.new("L", (wide, high), 0)
	d = ImageDraw.Draw(moth)
	d.polygon([(48, 91), (34, 84), (27, 88), (33, 95), (46, 95)], fill=255)
	d.polygon([(48, 91), (62, 84), (69, 88), (63, 95), (50, 95)], fill=255)
	d.ellipse((46, 86, 50, 99), fill=0); d.line((48, 86, 48, 98), fill=255, width=2)
	d.ellipse((36, 88, 40, 92), fill=0); d.ellipse((56, 88, 60, 92), fill=0)
	shape = np.array(moth) > 128
	order += [(x, y, 1) for y in range(high) for x in range(wide) if shape[y, x]]
	for x in range(8, 88, 8):
		for y in (5, 103):
			order += [(x + a, y + b, 2 if a * b else 1) for a, b in ((3, 0), (2, 1), (4, 1), (1, 2), (3, 2), (5, 2), (3, 3), (0, 3), (6, 3))]
	red = Image.new("L", (wide, high), 0)
	ImageDraw.Draw(red).text((48, 17), "NOT YET", font=font("serif_bold", 11), fill=255, anchor="mm")
	late = np.array(red) > 105
	order += [(x, y, 3) for x in range(wide) for y in range(11, 24) if late[y, x]]
	im = Image.new("RGBA", (wide * cell, high * cell), (0, 0, 0, 0))
	d = ImageDraw.Draw(im)
	for n, (x, y, color) in enumerate(order):
		when = round(4 + 250 * n / len(order))
		for a, b, shade in (((0.5, 0.5), (cell - 1.5, cell - 1.5), 190), ((cell - 1.5, 0.5), (0.5, cell - 1.5), 255)):
			d.line([(x * cell + a[0], y * cell + a[1]), (x * cell + b[0], y * cell + b[1])], fill=(when, shade, 40 + color * 60, 255), width=3)
	return im


def faces() -> Image.Image:
	"""Pale faces pressed through the wallpaper from behind, each asleep but one."""
	n, cell = 1024, 256
	dice = np.random.default_rng(9)
	y, x = np.mgrid[0:cell, 0:cell].astype(float)
	soft = lambda cx, cy, rx, ry, edge: 1 / (1 + np.exp((np.hypot((x - cx) / rx, (y - cy) / ry) - 1) / edge))
	sheet = np.zeros((n, n))
	for row in range(4):
		for column in range(4):
			awake = (row, column) == (1, 2)
			dx, lean, gape = dice.uniform(-7, 7), dice.uniform(-0.1, 0.1), dice.uniform(0.4, 1.4)
			sx, cy = 128 + dx, 122
			px = x.copy(); x += (y - 128) * lean
			face = soft(128, cy, 66, 92, 0.05) * (0.42 + 0.4 * soft(sx, 82, 46, 34, 0.35))
			face += 0.34 * soft(sx, 128, 7, 34, 0.35) + 0.2 * soft(sx - 33, 146, 17, 13, 0.4) + 0.2 * soft(sx + 33, 146, 17, 13, 0.4) + 0.25 * soft(sx, 200, 18, 10, 0.4)
			for side in (-1, 1):
				face *= 1 - 0.8 * soft(sx + side * 28, 110, 19, 13, 0.22)
				if awake:
					face += 0.7 * soft(sx + side * 28 + 4, 111, 5, 5, 0.2)
				else: # The lid's lower edge.
					face += 0.35 * soft(sx + side * 28, 106, 14, 6, 0.3)
			face *= 1 - 0.85 * soft(sx, 176, 20 - 5 * gape, 5 + 9 * gape, 0.16)
			x = px
			sheet[row * cell:(row + 1) * cell, column * cell:(column + 1) * cell] = face
	yy, xx = np.mgrid[0:n, 0:n] / n * math.tau
	weave = 0.8 + 0.2 * np.sin(xx * 128) * np.sin(yy * 128)
	ramp = np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / 120, 0, 1)
	out = np.zeros((n, n, 4), np.uint8)
	out[..., :3] = (190, 235, 205)
	out[..., 3] = (np.clip(sheet * weave, 0, 1) * ramp[None, :] * ramp[:, None] * 235).astype(np.uint8)
	return Image.fromarray(out, "RGBA")


def net() -> Image.Image:
	"""Black net with sewn dots, to look through."""
	n = 256
	im = Image.new("L", (n, n), 40)
	d = ImageDraw.Draw(im)
	for i in range(-n, 2 * n, 16):
		d.line([(i, 0), (i + n, n)], fill=135, width=2)
		d.line([(i, 0), (i - n, n)], fill=135, width=2)
	for x, y in ((64, 64), (192, 192)):
		d.ellipse((x - 9, y - 9, x + 9, y + 9), fill=235)
	out = np.zeros((n, n, 4), np.uint8)
	out[..., 3] = np.array(im)
	return Image.fromarray(out, "RGBA")


def handprints() -> Image.Image:
	"""Two small hands on the glass, and one that is not small."""
	im = Image.new("L", (512, 512), 0)
	d = ImageDraw.Draw(im)
	for x, y, size, flip in ((130, 330, 0.8, 1), (270, 350, 0.8, -1), (360, 170, 1.5, -1)):
		d.ellipse((x - 26 * size, y - 24 * size, x + 26 * size, y + 34 * size), fill=190)
		for finger, (a, far) in enumerate(((-0.75, 66), (-0.3, 82), (0.0, 88), (0.28, 80), (1.25, 58))):
			for step in range(12):
				r = (26 + (far - 26) * step / 11) * size
				px, py, w = x + flip * math.sin(a) * r, y - math.cos(a) * r, (9 if finger < 4 else 10) * size
				d.ellipse((px - w, py - w, px + w, py + w), fill=0 if step in (4, 8) else 170)
	rough = np.random.default_rng(3).uniform(0.6, 1, (512, 512))
	out = np.zeros((512, 512, 4), np.uint8)
	out[..., :3] = (190, 235, 205)
	out[..., 3] = (np.array(im.filter(ImageFilter.GaussianBlur(3))) * rough).astype(np.uint8)
	return Image.fromarray(out, "RGBA")


if __name__ == "__main__":
	for folder in (PICTURES, DRAWN):
		(ROOT / folder).mkdir(parents=True, exist_ok=True)
	for draw in (dial, sampler, faces, net, handprints):
		draw().save(ROOT / DRAWN / f"{draw.__name__}.png", optimize=True)
	new = [dict(path=DRAWN + "/", description="Clock dial, cross-stitch sampler, faces, veil and handprints", source="tools/assets/haunted_sleep.py", author="This project", licence="Own work")]
	if "--drawn" not in sys.argv:
		new += [fetch(name, *where) for name, where in PORTRAITS.items()]
	table = ROOT / "docs/assets.csv"
	have = {row["path"] for row in csv.DictReader(table.open(encoding="utf-8"))}
	with table.open("a", newline="", encoding="utf-8") as file:
		writer = csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n")
		writer.writerows(row for row in new if row["path"] not in have)
