#!/usr/bin/env python3
"""Makes the pictures in the Merrow House's attic: tools/assets/haunted_attic.py

  cartes.webp    Mr. Finch's wall of sitters: 24 cards in 8 columns. The sitters are
                 nineteenth-century portraits of people nobody can name now, all CC0
                 from the Cleveland Museum of Art.
  changed.webp   The same cards, each with somebody extra or somebody missing.
  moth.png       A pale moth seen from above.
  lift.webp      A painted studio backdrop that nobody ordered.

Needs Pillow and numpy. Every picture has a line in docs/assets.csv.
"""
import csv, io, json, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/haunted_attic"
CELL = (160, 256)
# Museum number: the part of the picture that is the portrait itself, left out of frames.
SITTERS = {
	162775: (.2, .15, .82, .86), 159642: (.03, .03, .97, .97), 160296: (.03, .02, .97, .97), 162776: (.24, .1, .8, .86),
	448866: (.27, .2, .74, .78), 294188: (.2, .1, .8, .9), 453152: (.28, .19, .75, .75), 453153: (.2, .14, .8, .82),
	160756: (.15, .12, .9, .92), 439440: (.24, .14, .78, .84), 439455: (.16, .1, .45, .92), 162297: (.22, .14, .8, .84),
	162299: (.2, .15, .82, .86), 439473: (.22, .15, .8, .84), 439431: (.2, .15, .8, .85), 439467: (.15, .12, .85, .86),
	439451: (.57, .2, .77, .8), 439465: (.26, .2, .77, .8), 439477: (.22, .12, .8, .88), 439439: (.22, .15, .8, .85),
	439466: (.17, .12, .86, .87), 439474: (.17, .14, .85, .86), 522630: (.07, .05, .93, .86), 522622: (.08, .03, .92, .84),
}


def get(url):
	return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=60).read()


def fetch(number):
	found = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
	assert found["share_license_status"] == "CC0", number
	return found, Image.open(io.BytesIO(get(found["images"]["web"]["url"]))).convert("L")


def sepia(gray):
	return ImageOps.colorize(gray, (26, 16, 10), (236, 218, 184), (146, 112, 78))


def portrait(picture, crop):
	w, h = picture.size
	cut = picture.crop((int(crop[0] * w), int(crop[1] * h), int(crop[2] * w), int(crop[3] * h)))
	return ImageOps.fit(ImageOps.autocontrast(cut, 1), (140, 206), Image.LANCZOS, centering=(0.5, 0.35))


def ghost(size, seed):
	"""A pale shape such as a double exposure leaves."""
	rng = np.random.default_rng(seed)
	w, h = size
	layer = Image.new("L", size, 0)
	d = ImageDraw.Draw(layer)
	x, top, k = w * rng.uniform(0.15, 0.85), h * rng.uniform(0.02, 0.16), rng.uniform(0.8, 1.05)
	d.ellipse((x - 17 * k, top, x + 17 * k, top + 46 * k), fill=205)
	d.polygon([(x - 12 * k, top + 40 * k), (x + 12 * k, top + 40 * k), (x + 40 * k, top + 74 * k), (x + 46 * k, h), (x - 46 * k, h), (x - 40 * k, top + 74 * k)], fill=165)
	for side in (-1, 1):
		d.ellipse((x + side * 7 * k - 4, top + 17 * k, x + side * 7 * k + 4, top + 25 * k), fill=70)
	fade = Image.fromarray((np.linspace(1, 0.1, h)[:, None] * np.ones((1, w)) * 255).astype("uint8"))
	return ImageChops.multiply(layer.filter(ImageFilter.GaussianBlur(3.2)), fade)


def card(shot):
	mount = Image.new("RGB", CELL, (214, 198, 166))
	d = ImageDraw.Draw(mount)
	d.rectangle((4, 4, CELL[0] - 5, CELL[1] - 5), outline=(140, 96, 52))
	mount.paste(sepia(shot), (10, 10))
	d.rectangle((9, 9, 150, 216), outline=(120, 90, 60))
	font = ImageFont.truetype(str(next((ROOT / "art/fonts").glob("*lay*air*"), next((ROOT / "art/fonts").glob("*.ttf")))), 15)
	d.text((80, 228), "A. FINCH", fill=(110, 62, 30), font=font, anchor="mm")
	d.text((80, 243), "Likenesses & Visitations", fill=(110, 62, 30), font=font.font_variant(size=9), anchor="mm")
	return mount


def cartes():
	rows = []
	with ThreadPoolExecutor(8) as pool:
		found = list(pool.map(fetch, SITTERS))
	plain, changed = (Image.new("RGB", (CELL[0] * 8, CELL[1] * 3)) for _ in range(2))
	for i, (number, crop) in enumerate(SITTERS.items()):
		facts, picture = found[i]
		shot = portrait(picture, crop)
		at = (i % 8 * CELL[0], i // 8 * CELL[1])
		plain.paste(card(shot), at)
		if i % 6 == 5: # They have left. Only the studio is there.
			empty = shot.filter(ImageFilter.GaussianBlur(26))
			grain = Image.effect_noise(shot.size, 14)
			other = ImageChops.add(empty, grain, 1, -128)
		else:
			other = ImageChops.screen(shot, ghost(shot.size, i))
		changed.paste(card(other), at)
		rows.append(["art/textures/haunted_attic/cartes.webp", f"{facts['title']} ({facts['creation_date']}), one of the sitters on Mr. Finch's wall, also in changed.webp", facts["url"],
			(facts["creators"] or [{"description": "Unknown photographer"}])[0]["description"], "CC0 (Cleveland Museum of Art Open Access)"])
	plain.save(OUT / "cartes.webp", quality=86)
	changed.save(OUT / "changed.webp", quality=86)
	return rows


def moth():
	n = 256
	im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
	d = ImageDraw.Draw(im)
	c = n / 2
	for side in (-1, 1):
		hind = [(c, 120), (c + side * 62, 138), (c + side * 78, 182), (c + side * 46, 212), (c + side * 12, 176)]
		d.polygon(hind, fill=(196, 184, 156, 255))
		fore = [(c, 92), (c + side * 60, 58), (c + side * 118, 62), (c + side * 112, 104), (c + side * 78, 146), (c + side * 8, 132)]
		d.polygon(fore, fill=(222, 212, 186, 255))
		for k in range(4):
			d.arc((c - 40 - k * 26, 60 - k * 6, c + 40 + k * 26, 160 + k * 8), 280 if side > 0 else 190, 350 if side > 0 else 260, fill=(150, 130, 96, 255), width=3)
		d.ellipse((c + side * 70 - 9, 86, c + side * 70 + 9, 104), fill=(70, 52, 44, 255))
		d.ellipse((c + side * 70 - 4, 91, c + side * 70 + 4, 99), fill=(236, 226, 200, 255))
		d.line([(c + side * 4, 82), (c + side * 18, 58), (c + side * 40, 46)], fill=(120, 100, 76, 255), width=3)
	d.ellipse((c - 11, 76, c + 11, 200), fill=(168, 150, 118, 255))
	d.ellipse((c - 9, 70, c + 9, 92), fill=(140, 120, 90, 255))
	soft = im.filter(ImageFilter.GaussianBlur(1.6))
	a = np.asarray(soft).astype(float)
	a[..., :3] *= np.random.default_rng(3).uniform(0.86, 1.1, (n, n, 1))
	Image.fromarray(a.clip(0, 255).astype("uint8")).resize((128, 128), Image.LANCZOS).save(OUT / "moth.png")


def lift():
	"""An elevator, painted in grays by somebody who had never seen one."""
	w, h = 900, 720
	rng = np.random.default_rng(11)
	base = np.linspace(120, 70, h)[:, None] * np.ones((1, w))
	im = Image.fromarray(base.astype("uint8"))
	d = ImageDraw.Draw(im)
	d.rectangle((0, 560, w, h), fill=58)
	for x in range(-6, 14):
		d.line([(450 + (x - 4) * 60, 560), (450 + (x - 4) * 170, h)], fill=44, width=3)
	d.rectangle((285, 110, 615, 565), fill=40)
	d.rectangle((300, 126, 600, 562), fill=150)
	d.rectangle((410, 126, 490, 562), fill=236) # The doors stand a little open.
	d.polygon([(410, 562), (490, 562), (560, h), (340, h)], fill=170)
	d.ellipse((436, 260, 464, 296), fill=74)
	d.polygon([(444, 292), (456, 292), (474, 330), (470, 545), (430, 545), (426, 330)], fill=66)
	d.arc((380, 34, 520, 174), 180, 360, fill=190, width=7)
	d.line([(450, 104), (505, 62)], fill=210, width=6)
	for k in range(13):
		t = np.pi * k / 12
		d.line([(450 - 58 * np.cos(t), 104 - 58 * np.sin(t)), (450 - 68 * np.cos(t), 104 - 68 * np.sin(t))], fill=220, width=3)
	im = im.filter(ImageFilter.GaussianBlur(2.4))
	strokes = Image.fromarray(rng.uniform(90, 166, (h // 7, w // 26)).astype("uint8")).resize((w, h), Image.BICUBIC)
	a = np.asarray(im).astype(float) * (0.55 + np.asarray(strokes) / 255 * 0.9) + rng.normal(0, 4, (h, w))
	Image.fromarray(a.clip(0, 255).astype("uint8")).convert("RGB").save(OUT / "lift.webp", quality=84)


if __name__ == "__main__":
	OUT.mkdir(parents=True, exist_ok=True)
	rows = cartes()
	moth()
	lift()
	mine = [[f"art/textures/haunted_attic/{n}", "Drawn by tools/assets/haunted_attic.py", "Made for Skyrise", "Skyrise", "Own work"] for n in ("moth.png", "lift.webp")]
	path = ROOT / "docs/assets.csv"
	text = "".join(l for l in path.read_text().splitlines(True) if "textures/haunted_attic/" not in l)
	new = io.StringIO()
	csv.writer(new, lineterminator="\n").writerows(rows + mine)
	path.write_text(text + new.getvalue())
