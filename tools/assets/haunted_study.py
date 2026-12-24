#!/usr/bin/env python3
"""Draws what hangs and lies in the Merrow House's library and secret study:

  tools/assets/haunted_study.py

Plans of the tower with a hole in them, the map of the block, the globe with one
country too many, plates for the atlas and a sheet of moths. It also fetches the
portrait over the library's mantel. Needs Pillow and numpy.
"""
import io
import json
import math
import random
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/haunted_study"
INK = (52, 38, 26)
PALE = (206, 222, 236)
RED = (176, 44, 32)


def font(name, size):
	return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def aged(size, color, seed, spots=26):
	"""Old paper: cloudy, darker at its edges, with a few stains."""
	dice = np.random.default_rng(seed)
	w, h = size
	cloud = np.zeros((h, w))
	for step, weight in ((6, 0.5), (20, 0.3), (90, 0.2)):
		small = Image.fromarray((dice.random((step * h // w + 2, step)) * 255).astype(np.uint8))
		cloud += np.asarray(small.resize((w, h), Image.BICUBIC), dtype=float) / 255 * weight
	y, x = np.mgrid[0:h, 0:w]
	edge = np.minimum(np.minimum(x, w - x) / w, np.minimum(y, h - y) / h)
	shade = 0.86 + cloud * 0.2 - np.exp(-edge * 28) * 0.16
	for _ in range(spots):
		cx, cy, r = dice.random() * w, dice.random() * h, dice.random() ** 3 * w * 0.05 + 3
		shade -= 0.05 * np.exp(-(((x - cx) ** 2 + (y - cy) ** 2) / r ** 2) ** 2)
	return Image.fromarray(np.clip(shade[..., None] * np.array(color), 0, 255).astype(np.uint8))


def centered(d, at, text, f, fill):
	d.text(at, text, font=f, fill=fill, anchor="mm")


def house(d, x, y, s, line, fill=None, width=3):
	"""The Merrow House from the front, `s` pixels wide, standing on y."""
	pts = [(x - s / 2, y), (x - s / 2, y - s * 0.55), (x - s * 0.2, y - s * 0.55), (x - s * 0.2, y - s * 0.7), (x, y - s * 0.92),
		(x + s * 0.2, y - s * 0.7), (x + s * 0.2, y - s * 0.55), (x + s / 2, y - s * 0.55), (x + s / 2, y)]
	d.polygon(pts, fill=fill)
	d.line(pts + [pts[0]], fill=line, width=width, joint="curve")
	for wx in (-0.36, -0.12, 0.12, 0.36):
		for wy in (0.18, 0.42):
			if abs(wx) < 0.2 and wy < 0.2:
				continue
			d.rectangle([x + wx * s - s * 0.045, y - wy * s - s * 0.07, x + wx * s + s * 0.045, y - wy * s + s * 0.05], outline=line, width=max(1, width - 1))
	d.rectangle([x - s * 0.06, y - s * 0.24, x + s * 0.06, y], outline=line, width=max(1, width - 1))


def blueprint(size, seed):
	return aged(size, (36, 74, 118), seed, 14)


def hand(im, at, text, size, turn, color=(255, 176, 120)):
	"""Adelaide's orange pencil, on a slant."""
	f = font("hand", size)
	box = f.getbbox(text)
	sheet = Image.new("RGBA", (box[2] + 40, box[3] + 40), (0, 0, 0, 0))
	ImageDraw.Draw(sheet).text((20, 10), text, font=f, fill=color + (235,))
	sheet = sheet.rotate(turn, expand=True, resample=Image.BICUBIC)
	im.paste(sheet, at, sheet)


def section():
	"""The tower cut through, with the house where the 65th floor should be."""
	w, h = 900, 1300
	im = blueprint((w, h), 1)
	d = ImageDraw.Draw(im)
	d.rectangle([24, 24, w - 24, h - 24], outline=PALE, width=4)
	steps = [(230, 1130, 700), (270, 700, 330), (320, 330, 190), (380, 190, 130)]
	for half_left, low, high in steps:
		x0, x1 = half_left - 40, 720 - (half_left - 230) - 40
		for y in range(high, low, 10):
			d.line([x0, y, x1, y], fill=(120, 156, 192), width=1)
		d.rectangle([x0, high, x1, low], outline=PALE, width=4)
		for x in range(x0, x1, 48):
			d.line([x, high, x, low], fill=(130, 164, 198), width=2)
	d.line([435, 130, 435, 60], fill=PALE, width=5)
	d.rectangle([410, 130, 460, 1130], fill=(30, 62, 102), outline=PALE, width=2) # The elevators.
	d.rectangle([292, 392, 578, 486], fill=(30, 60, 100), outline=(255, 255, 255), width=4)
	house(d, 435, 484, 118, (255, 255, 255), (52, 92, 138), 3)
	for y, text in ((440, "LEVELS 65 TO 68"), (462, "SEE NOTE"), (1130, "STREET"), (130, "ROOF")):
		d.line([720 if y > 400 else 560, y, 760, y], fill=PALE, width=2)
		d.text((768, y), text, font=font("sign_light", 17), fill=PALE, anchor="lm")
	d.line([60, 1130, w - 60, 1130], fill=PALE, width=4)
	d.text((60, 1160), "SECTION A-A", font=font("sign", 40), fill=PALE)
	d.text((60, 1210), "Meridian & Lexington Building Company, 1929", font=font("sign_light", 22), fill=PALE)
	d.text((60, 1240), "NOTE. Existing dwelling, not ours. Structure to pass around it.", font=font("sign_light", 22), fill=PALE)
	hand(im, (90, 300), "They can see", 52, 8)
	hand(im, (78, 352), "my washing.", 52, 8)
	return im


def plan():
	"""The plan of the 65th floor. Everything is drawn except the house."""
	w, h = 1200, 900
	im = blueprint((w, h), 2)
	d = ImageDraw.Draw(im)
	d.rectangle([24, 24, w - 24, h - 24], outline=PALE, width=4)
	left, top, wide, tall = 180, 110, 840, 630
	d.rectangle([left, top, left + wide, top + tall], outline=PALE, width=8)
	for i in range(13):
		for j in range(10):
			x, y = left + i * wide / 12, top + j * tall / 9
			if i in (0, 12) or j in (0, 9):
				d.rectangle([x - 9, y - 9, x + 9, y + 9], fill=PALE)
	blank = [left + 70, top + 60, left + wide - 70, top + tall - 60]
	d.rectangle(blank, fill=(30, 62, 102), outline=(255, 255, 255), width=3)
	for x in range(int(blank[0]) - 600, int(blank[2]), 34): # Hatched, as a thing they did not draw.
		a, b = max(x, blank[0]), min(x + (blank[3] - blank[1]), blank[2])
		if b > a:
			d.line([a, blank[1] + a - x, b, blank[1] + b - x], fill=(58, 96, 140), width=2)
	d.rectangle([505, 330, 695, 480], fill=(36, 74, 118), outline=PALE, width=4)
	centered(d, (600, 390), "ELEVATORS", font("sign", 24), PALE)
	centered(d, (600, 420), "to stop here if asked", font("sign_light", 18), PALE)
	centered(d, (600, 560), "OBSTRUCTION", font("sign", 62), (255, 255, 255))
	centered(d, (600, 612), "(occupied)", font("sign_light", 30), (255, 255, 255))
	d.text((60, 780), "PLAN, LEVEL 65", font=font("sign", 40), fill=PALE)
	d.text((60, 830), "Owner of obstruction declines to give dimensions.", font=font("sign_light", 24), fill=PALE)
	hand(im, (760, 200), "Occupied!", 74, -7)
	hand(im, (770, 285), "By seven of us.", 58, -7)
	return im


FINDS = [ # Where the glass finds small print, from 0 to 1. The script has the same places.
	((0.5, 0.505), "MERROW", "her lot"), ((0.155, 0.185), "Mr. Oberholt, hatter", "sold first"),
	((0.79, 0.64), "Company office", "17 of 18"), ((0.345, 0.79), "Elm, 1802", "she waters it"),
]


def block_map():
	"""The block in 1927: eighteen lots, seventeen of them sold."""
	w, h = 2400, 1680
	im = aged((w, h), (222, 204, 164), 3, 60)
	d = ImageDraw.Draw(im)
	d.rectangle([40, 40, w - 40, h - 40], outline=INK, width=5)
	d.rectangle([54, 54, w - 54, h - 54], outline=INK, width=2)
	left, top, right, low = 300, 270, 2100, 1410
	d.rectangle([left - 44, top - 44, right + 44, low + 44], outline=INK, width=3)
	names = ["Oberholt", "Pell", "Quinn & Son", "Mrs. Ives", "Lutz", "St. Barnaby's Hall", "Teague", "Marchetti", "Dowd", "Blum",
		"Lamb", "Ferris Livery", "Van Loon", "Kemble", "Ostrow", "Haas", "The Company"]
	trades = ["hatter", "oysters", "trusses", "rooms", "sheet music", "closed", "coal", "barber", "umbrellas", "corsets",
		"clocks", "14 horses", "teeth", "locks", "herring", "maps", "17 of 18"]
	cells = [(i, j) for j in range(3) for i in range(6)]
	cw, ch = (right - left) / 6, (low - top) / 3
	mine = (left + 2.62 * cw, top + 1.06 * ch, left + 3.38 * cw, top + 1.94 * ch)
	k = 0
	small, tiny = font("serif", 30), font("hand", 24)
	for i, j in cells[:]:
		x, y = left + i * cw, top + j * ch
		if (i, j) == (2, 1):
			continue
		box = [x + 8, y + 8, x + cw - 8, y + ch - 8]
		if (i, j) == (3, 1):
			box[0] = mine[2] + 12
		tint = (196, 160, 118) if (i + j) % 2 else (206, 176, 128)
		d.rectangle(box, fill=tint, outline=INK, width=4)
		for s in range(int(box[0]) - 500, int(box[2]), 26):
			a, b = max(s, box[0]), min(s + box[3] - box[1], box[2])
			if b > a:
				d.line([a, box[1] + a - s, b, box[1] + b - s], fill=(176, 138, 98), width=2)
		if k < len(names):
			cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
			centered(d, (cx, cy - 26), names[k], small if box[2] - box[0] > 200 else font("serif", 22), INK)
			centered(d, (cx, cy + 14), trades[k], tiny, INK)
			centered(d, (cx, cy + 70), "SOLD", font("bold", 34), RED)
			k += 1
	x, y = left + 2 * cw, top + ch
	d.rectangle([x + 8, y + 8, mine[0] - 12, y + ch - 8], fill=(206, 176, 128), outline=INK, width=4)
	centered(d, ((x + mine[0]) / 2, y + ch / 2 - 20), "Sears", font("serif", 22), INK)
	centered(d, ((x + mine[0]) / 2, y + ch / 2 + 20), "SOLD", font("bold", 26), RED)
	d.rectangle(mine, fill=(238, 226, 192), outline=INK, width=7)
	house(d, (mine[0] + mine[2]) / 2, mine[3] - 60, 170, INK, (250, 240, 214), 5)
	centered(d, ((mine[0] + mine[2]) / 2, mine[1] + 40), "MERROW", font("serif_bold", 38), INK)
	centered(d, ((mine[0] + mine[2]) / 2, mine[3] - 34), "Est. 1871. No.", tiny, RED)
	# Small print for the glass.
	for (fx, fy), one, two in FINDS[1:]:
		x, y = fx * w, fy * h
		d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=RED)
		centered(d, (x, y + 20), one, font("hand", 19), INK)
		centered(d, (x, y + 38), two, font("hand", 17), RED)
	for x, text in ((w / 2, "LEXINGTON AVENUE"),):
		centered(d, (x, low + 110), text, font("serif_bold", 46), INK)
	centered(d, (w / 2, 130), "PLAN OF THE BLOCK, 1927", font("serif_bold", 64), INK)
	centered(d, (w / 2, 190), "corrected in red by the Owner of what remains of it", font("serif", 34), INK)
	for radius in (46, 40):
		d.ellipse([2230 - radius, 1500 - radius, 2230 + radius, 1500 + radius], outline=INK, width=3)
	d.polygon([(2230, 1430), (2218, 1500), (2242, 1500)], fill=INK)
	centered(d, (2230, 1412), "N", font("serif_bold", 34), INK)
	return im


def globe():
	"""The penthouse's map in older colors, with a country nobody else has."""
	im = Image.open(ROOT / "art/textures/penthouse_globe/color.jpg").convert("RGB").resize((2048, 1024), Image.LANCZOS)
	px = np.asarray(im, dtype=float) / 255
	land = np.clip((px[..., 0] - px[..., 2] * 0.6 - 0.2) * 4, 0, 1)[..., None]
	paper = np.asarray(aged((2048, 1024), (255, 255, 255), 5, 60), dtype=float) / 255
	out = (np.array([116, 122, 98]) * (1 - land) + np.array([204, 168, 108]) * land) * paper
	im = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
	d = ImageDraw.Draw(im)
	for i in range(0, 2048, 128):
		d.line([i, 0, i, 1024], fill=(120, 100, 66), width=1)
	for j in range(0, 1024, 128):
		d.line([0, j, 2048, j], fill=(120, 100, 66), width=1)
	dice = random.Random(11)
	cx, cy, pts = 800, 350, []
	for i in range(64):
		a = i / 64 * math.tau
		r = 1 + 0.2 * math.sin(a * 3 + 1) + 0.12 * math.sin(a * 7) + dice.uniform(-0.05, 0.05)
		pts.append((cx + math.cos(a) * 62 * r, cy + math.sin(a) * 40 * r))
	d.polygon(pts, fill=(150, 62, 48), outline=INK)
	d.line(pts + [pts[0]], fill=INK, width=3)
	centered(d, (cx, cy - 6), "MERROW", font("serif_bold", 26), (244, 226, 180))
	centered(d, (cx, cy + 14), "pop. 7", font("serif", 15), (244, 226, 180))
	return im


def plate(kind):
	w, h = 672, 540
	im = aged((w, h), (240, 230, 206), 20 + kind, 8)
	d = ImageDraw.Draw(im)
	d.rectangle([6, 6, w - 6, h - 6], outline=INK, width=3)
	dice = random.Random(kind)
	if kind == 0: # An island that sank.
		for ring in range(9, 0, -1):
			pts = []
			for i in range(90):
				a = i / 90 * math.tau
				r = ring * 24 * (1 + 0.16 * math.sin(a * 3) + 0.1 * math.sin(a * 5 + 2))
				pts.append((330 + math.cos(a) * r * 1.25, 270 + math.sin(a) * r))
			d.line(pts + [pts[0]], fill=INK if ring < 6 else (150, 134, 108), width=3 if ring == 5 else 1)
		for x, y, t in ((330, 262, "post office"), (240, 200, "hotel"), (430, 330, "Mrs. Lowe")):
			d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=INK)
			d.text((x + 9, y - 12), t, font=font("serif", 18), fill=INK)
	elif kind == 1: # The street that was taken for the park.
		for i in range(7):
			d.line([60, 90 + i * 62, w - 60, 70 + i * 66], fill=INK, width=2)
		for i in range(60):
			x, y = dice.randint(60, w - 80), 78 + dice.randint(0, 5) * 64
			d.rectangle([x, y + 10, x + dice.randint(12, 34), y + 10 + dice.randint(14, 40)], outline=INK, width=2)
		d.ellipse([230, 150, 460, 400], fill=(214, 206, 176), outline=INK, width=3)
		centered(d, (345, 262), "now a lake", font("serif", 24), INK)
		centered(d, (345, 296), "with swans", font("serif", 18), INK)
	else: # A tower with a house in it.
		for i in range(18):
			y = 480 - i * 24
			d.rectangle([236, y - 24, 436, y], outline=INK, width=2)
			for x in range(250, 430, 22):
				if not 7 < i < 13:
					d.rectangle([x, y - 18, x + 9, y - 6], outline=INK, width=1)
		d.rectangle([250, 172, 422, 284], fill=(240, 230, 206), outline=INK, width=3)
		house(d, 336, 282, 120, INK, None, 3)
		d.line([60, 480, w - 60, 480], fill=INK, width=3)
		d.line([486, 228, 430, 228], fill=RED, width=3)
		d.text((492, 214), "not gone", font=font("hand", 32), fill=RED)
	return im


def moths():
	"""Eight moths, 256 pixels each, wings open, heads up. The first is the house's own."""
	big = 512
	sheet = Image.new("RGBA", (256 * 4, 256 * 2), (0, 0, 0, 0))
	looks = [((214, 196, 158), (120, 84, 62), (96, 40, 66)), ((96, 104, 76), (54, 58, 42), (190, 170, 120)), ((150, 96, 56), (84, 48, 30), (226, 190, 130)),
		((208, 206, 196), (120, 118, 112), (60, 58, 56)), ((92, 74, 98), (48, 36, 54), (200, 168, 120)), ((196, 150, 74), (112, 72, 36), (70, 40, 30)),
		((70, 62, 58), (36, 30, 30), (186, 74, 48)), ((172, 188, 150), (98, 116, 86), (234, 226, 190))]
	for n, (pale, dark, spot) in enumerate(looks):
		dice = random.Random(n + 4)
		one = Image.new("RGBA", (big, big), (0, 0, 0, 0))
		d = ImageDraw.Draw(one)
		span, tail = dice.uniform(0.84, 1.0), dice.uniform(0.7, 1.05)
		for side in (-1, 1):
			def p(x, y): return (256 + side * x * span, 262 - y)
			hind = [p(8, 4), p(110, -10), p(168, -70), p(140 * tail, -160), p(84, -184 * tail), p(40, -120), p(10, -60)]
			fore = [p(6, 44), p(80, 92), p(170, 104), p(242, 60), p(226, -6), p(190, -52), p(110, -40), p(10, -4)]
			for wing, deep in ((hind, 0.86), (fore, 1.0)):
				smooth = curve(wing)
				d.polygon(smooth, fill=tuple(int(c * deep) for c in pale) + (255,))
				d.line(smooth + [smooth[0]], fill=dark + (255,), width=7)
				mid = [sum(q[k] for q in wing) / len(wing) for k in (0, 1)]
				for scale, tone in ((0.86, dark), (0.8, pale), (0.62, dark), (0.585, pale)):
					ring = [(mid[0] + (x - mid[0]) * scale, mid[1] + (y - mid[1]) * scale) for x, y in smooth]
					d.line(ring + [ring[0]], fill=tone + (255,), width=5)
				root = p(8, 24)
				for x, y in wing[1:-1]:
					d.line([root, (root[0] + (x - root[0]) * 0.94, root[1] + (y - root[1]) * 0.94)], fill=dark + (255,), width=2)
				for r, tone in ((19, dark), (14, spot), (6, dark)):
					d.ellipse([mid[0] - r, mid[1] - r, mid[0] + r, mid[1] + r], fill=tone + (255,))
			d.line([(256, 190), p(26, 126), p(56, 146)], fill=dark + (255,), width=4)
		for i in range(12):
			y, r = 196 + i * 15, 17 - abs(i - 3) * 1.1
			d.ellipse([256 - r, y - 11, 256 + r, y + 11], fill=(dark if i % 2 else pale) + (255,))
		grain = np.asarray(one, dtype=float).copy()
		grain[..., :3] *= np.random.default_rng(n).uniform(0.86, 1.06, (big, big, 1))
		one = Image.fromarray(np.clip(grain, 0, 255).astype(np.uint8)).resize((256, 256), Image.LANCZOS)
		sheet.paste(one, (n % 4 * 256, n // 4 * 256))
	return sheet


def curve(points, steps=8):
	"""A closed smooth line through the points."""
	out, n = [], len(points)
	for i in range(n):
		a, b, c, e = (np.array(points[(i + k - 1) % n]) for k in range(4))
		for s in range(steps):
			t = s / steps
			q = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
			out.append((float(q[0]), float(q[1])))
	return out


def portrait():
	"""Mary Adeline Williams by Thomas Eakins, 1899. CC0 from the Art Institute of Chicago."""
	def get(url): return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=60).read()
	found = json.loads(get("https://api.artic.edu/api/v1/artworks/31285?fields=title,is_public_domain,image_id"))["data"]
	assert found["is_public_domain"]
	im = Image.open(io.BytesIO(get(f"https://www.artic.edu/iiif/2/{found['image_id']}/full/843,/0/default.jpg"))).convert("RGB")
	w, h = im.size
	im = im.crop((int(w * 0.015), int(h * 0.015), int(w * 0.985), int(h * 0.985)))
	im.thumbnail((820, 1024), Image.LANCZOS)
	return im


def main():
	OUT.mkdir(parents=True, exist_ok=True)
	for name, made in (("section", section), ("plan", plan), ("block_map", block_map), ("globe", globe), ("portrait", portrait),
			("plate_island", lambda: plate(0)), ("plate_street", lambda: plate(1)), ("plate_house", lambda: plate(2))):
		im = made()
		im.save(OUT / f"{name}.jpg", quality=88)
		print(name, im.size)
	moths().save(OUT / "moths.png")


if __name__ == "__main__":
	main()
