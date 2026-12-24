#!/usr/bin/env python3
"""Makes Dr. Merrow's three anatomical charts: tools/assets/haunted_lab.py

They go in art/pictures/haunted/. The griffin is Martin Schongauer's engraving,
from the Cleveland Museum of Art (CC0). The other beasts are drawn here. Needs Pillow.
"""
import io, json, math, random, urllib.request
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/haunted"
WIDE, HIGH, FINE = 640, 896, 3
INK, FAINT, RED = (44, 34, 26), (120, 98, 72), (140, 44, 34)
GRIFFIN = 108785


def font(name, size):
	return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size * FINE)


class Sheet:
	"""An old wall chart, drawn three times too big and then made smaller."""

	def __init__(self, seed, title, latin):
		self.dice = random.Random(seed)
		self.page = Image.new("RGB", (WIDE * FINE, HIGH * FINE), (242, 226, 192))
		self.pen = ImageDraw.Draw(self.page)
		self.words(WIDE / 2, 58, title, "serif_bold", 40)
		self.words(WIDE / 2, 98, latin, "script", 30, FAINT)
		self.pen.rectangle([20 * FINE, 20 * FINE, (WIDE - 20) * FINE, (HIGH - 20) * FINE], outline=INK, width=2 * FINE)
		self.pen.rectangle([26 * FINE, 26 * FINE, (WIDE - 26) * FINE, (HIGH - 26) * FINE], outline=INK, width=FINE // 2)

	def words(self, x, y, text, face, size, ink=INK, anchor="mm"):
		self.pen.text((x * FINE, y * FINE), text, font=font(face, size), fill=ink, anchor=anchor)

	def line(self, points, width=1.5, ink=INK):
		self.pen.line([(x * FINE, y * FINE) for x, y in points], fill=ink, width=round(width * FINE), joint="curve")

	def bone(self, a, b, width):
		"""Two knobs and a shaft, with a shaded side."""
		(ax, ay), (bx, by) = a, b
		long = math.hypot(bx - ax, by - ay)
		nx, ny = -(by - ay) / long, (bx - ax) / long
		self.line([a, b], width + 2.4)
		for x, y in (a, b):
			for side in (-1, 1):
				self.disc(x + nx * side * width * 0.45, y + ny * side * width * 0.45, width * 0.72 + 1.2, INK)
		self.line([a, b], width, (238, 226, 196))
		for x, y in (a, b):
			for side in (-1, 1):
				self.disc(x + nx * side * width * 0.45, y + ny * side * width * 0.45, width * 0.72, (238, 226, 196))
		steps = max(3, int(long / 5))
		for i in range(1, steps):
			t = i / steps
			x, y = ax + (bx - ax) * t, ay + (by - ay) * t
			self.line([(x + nx * width * 0.1, y + ny * width * 0.1), (x + nx * width * 0.5, y + ny * width * 0.5)], 0.7)

	def disc(self, x, y, r, fill, outline=None):
		self.pen.ellipse([(x - r) * FINE, (y - r) * FINE, (x + r) * FINE, (y + r) * FINE], fill=fill, outline=outline, width=FINE)

	def oval(self, x, y, rx, ry, fill=(238, 226, 196), width=1.6):
		self.pen.ellipse([(x - rx) * FINE, (y - ry) * FINE, (x + rx) * FINE, (y + ry) * FINE], fill=fill, outline=INK, width=round(width * FINE))

	def label(self, x, y, to, text, right=False):
		self.line([(x, y), to], 0.9, RED)
		self.disc(*to, 2.4, RED)
		self.words(x + (6 if right else -6), y, text, "script", 24, INK, "lm" if right else "rm")

	def foot(self, *lines):
		for i, text in enumerate(lines):
			self.words(WIDE / 2, HIGH - 92 + i * 30, text, "serif", 21)

	def save(self, name):
		page = self.page.resize((WIDE, HIGH), Image.LANCZOS)
		blots = Image.effect_noise((WIDE // 40, HIGH // 40), 60).resize((WIDE, HIGH), Image.BICUBIC).point(lambda v: 205 + v // 5)
		grain = Image.effect_noise((WIDE, HIGH), 14).point(lambda v: 118 + v)
		page = ImageChops.multiply(page, Image.merge("RGB", [blots, blots.point(lambda v: v - 4), blots.point(lambda v: v - 12)]))
		page = ImageChops.multiply(page, Image.merge("RGB", [grain] * 3))
		shade = Image.new("L", (WIDE, HIGH), 150)
		ImageDraw.Draw(shade).rectangle([30, 30, WIDE - 30, HIGH - 30], fill=255)
		shade = shade.filter(ImageFilter.GaussianBlur(34))
		page = ImageChops.multiply(page, Image.merge("RGB", [shade] * 3))
		OUT.mkdir(parents=True, exist_ok=True)
		page.save(OUT / name, quality=88)
		print(name)


def umbrella_bat():
	s = Sheet(3, "THE UMBRELLA BAT", "Vespertilio pluvialis")
	mid, top = WIDE / 2, 330
	for side in (-1, 1): # Each wing is half an umbrella.
		wrist = (mid + side * 92, top - 78)
		tips = [(mid + side * r * math.sin(math.radians(a)), top + 20 - r * math.cos(math.radians(a)) * 0.95 + k) for a, r, k in ((62, 262, 0), (80, 268, 28), (100, 246, 48), (124, 206, 56), (148, 160, 66))]
		skin = [wrist]
		for i, tip in enumerate(tips):
			skin.append(tip)
			if i < len(tips) - 1:
				nx, ny = tips[i + 1]
				cx, cy = (tip[0] + nx) / 2 * 0.86 + wrist[0] * 0.14, (tip[1] + ny) / 2 * 0.86 + wrist[1] * 0.14
				skin += [((1 - t) ** 2 * tip[0] + 2 * t * (1 - t) * cx + t * t * nx, (1 - t) ** 2 * tip[1] + 2 * t * (1 - t) * cy + t * t * ny) for t in (0.2, 0.4, 0.6, 0.8)]
		skin.append((mid + side * 26, top + 60))
		s.pen.polygon([(x * FINE, y * FINE) for x, y in skin], fill=(176, 154, 118))
		s.line(skin + [wrist], 1.6)
		for i in range(26): # Hatching down the cloth.
			t = i / 25
			at = skin[int(t * (len(skin) - 2))]
			s.line([(wrist[0] * 0.45 + at[0] * 0.55, wrist[1] * 0.45 + at[1] * 0.55), (wrist[0] * 0.06 + at[0] * 0.94, wrist[1] * 0.06 + at[1] * 0.94)], 0.6, FAINT)
		s.bone((mid + side * 26, top - 14), wrist, 9)
		for tip in tips:
			s.bone(wrist, (wrist[0] + (tip[0] - wrist[0]) * 0.52, wrist[1] + (tip[1] - wrist[1]) * 0.52), 5)
			s.line([(wrist[0] + (tip[0] - wrist[0]) * 0.52, wrist[1] + (tip[1] - wrist[1]) * 0.52), tip], 2.4)
			s.disc(*tip, 4, (190, 150, 60), INK)
		for rib in range(6):
			y = top - 4 + rib * 15
			s.line([(mid + side * (4 + 30 * math.sin(a / 8 * math.pi) * (1 - rib * 0.1)), y + a * 1.9) for a in range(9)], 2.6)
	for i in range(19): # The backbone turns into the handle.
		s.oval(mid, top - 24 + i * 11, 6.5 - i * 0.13, 5)
	stem = [(mid, top + 180), (mid, 620)] + [(mid + 26 - 26 * math.cos(math.radians(a)), 620 + 26 * math.sin(math.radians(a))) for a in range(0, 200, 12)]
	s.line(stem, 11)
	s.line(stem, 8, (150, 96, 48))
	for side in (-1, 1):
		s.bone((mid + side * 5, top + 162), (mid + side * 26, top + 214), 5)
		for toe in (-7, 0, 7):
			s.line([(mid + side * 26, top + 214), (mid + side * 26 + toe, top + 230)], 1.6)
	s.oval(mid, top - 56, 25, 27)
	for side in (-1, 1):
		s.pen.polygon([(x * FINE, y * FINE) for x, y in ((mid + side * 9, top - 80), (mid + side * 30, top - 122), (mid + side * 25, top - 66))], fill=(205, 186, 150), outline=INK)
		s.disc(mid + side * 10, top - 58, 7.5, INK)
		s.line([(mid + side * 4, top - 38), (mid + side * 5, top - 28)], 2)
	s.line([(mid, top - 82), (mid, top - 118)], 4)
	s.disc(mid, top - 122, 5, (190, 150, 60), INK)
	s.label(150, 170, (mid - 3, top - 118), "ferrule")
	s.label(500, 170, (mid + 90, top - 78), "catch", True)
	s.label(170, 545, (mid - 160, top + 92), "waxed silk")
	s.label(450, 560, (mid + 10, top + 150), "spine, steel", True)
	s.label(450, 650, (mid + 50, 628), "crook", True)
	s.foot("Roosts in hall stands. Opens indoors, out of spite.", "Generally left on trains.")
	s.save("lab_umbrella_bat.jpg")


def candlefish():
	s = Sheet(8, "THE CANDLEFISH", "Piscis cereus vigilans")
	y0 = 400
	mid = lambda x: y0 + 10 * math.sin((x - 90) / 95)
	for i in range(23): # Ribs, longest near the head.
		x = 210 + i * 12.6
		long = 92 * math.sin(math.pi * min(1, (i + 4) / 25)) ** 0.8 * (1 - i * 0.022)
		for side in (-1, 1):
			curve = [(x + 26 * t * t, mid(x) + side * long * t * (1 - 0.12 * t)) for t in (0, 0.2, 0.4, 0.6, 0.8, 1)]
			s.line(curve, 3.4)
			s.line(curve, 1.6, (238, 226, 196))
	for i in range(27):
		x = 200 + i * 12
		s.oval(x, mid(x), 7, 6.5 - i * 0.12)
	for side in (-1, 1): # Tail and fins.
		for i in range(9):
			a = side * (12 + i * 5.5)
			s.line([(520, mid(520)), (520 + 74 * math.cos(math.radians(a)), mid(520) + 96 * math.sin(math.radians(a)))], 1.8)
	for i in range(13):
		s.line([(262 + i * 15, y0 - 84 + abs(i - 5) * 3), (280 + i * 16, y0 - 134 + abs(i - 4) * 7)], 1.8)
	s.line([(262 + i * 15, y0 - 84 + abs(i - 5) * 3) for i in range(13)], 2.2)
	s.pen.polygon([(x * FINE, y * FINE) for x, y in ((92, y0 + 12), (118, y0 - 42), (168, y0 - 72), (214, y0 - 40), (222, y0 + 14), (206, y0 + 52), (152, y0 + 62), (124, y0 + 44), (150, y0 + 24))], fill=(238, 226, 196), outline=INK, width=2 * FINE)
	s.disc(164, y0 - 26, 17, INK)
	s.disc(164, y0 - 26, 6, (214, 160, 60))
	for i in range(8):
		s.line([(104 + i * 7, y0 + 13 + i), (107 + i * 7, y0 + 25 + i)], 1.8)
	for i in range(3):
		s.line([(200 + i * 7, y0 - 34 + i * 6), (212 + i * 5, y0 + 4), (198 + i * 7, y0 + 40 - i * 6)], 1.3)
	stalk = [(178, y0 - 70), (166, y0 - 112), (140, y0 - 140), (112, y0 - 142)]
	s.line(stalk, 7)
	s.line(stalk, 4, (238, 226, 196))
	s.pen.rectangle([100 * FINE, (y0 - 196) * FINE, 122 * FINE, (y0 - 136) * FINE], fill=(244, 236, 214), outline=INK, width=2 * FINE)
	s.line([(94, y0 - 136), (128, y0 - 136)], 5)
	for x, d in ((103, 18), (110, 30), (118, 12)):
		s.line([(x, y0 - 196), (x, y0 - 196 + d)], 2.6)
	s.line([(111, y0 - 196), (111, y0 - 206)], 1.6)
	flame = [(111 + 11 * math.sin(math.radians(a)) * (0.45 + 0.55 * math.cos(math.radians(a / 2)) ** 2), y0 - 222 + (18 if math.cos(math.radians(a)) > 0 else 26) * math.cos(math.radians(a))) for a in range(0, 360, 10)]
	s.pen.polygon([(x * FINE, y * FINE) for x, y in flame], fill=(226, 150, 50), outline=INK)
	for i in range(14):
		a = math.radians(i * 360 / 14)
		s.line([(111 + 30 * math.cos(a), y0 - 224 + 34 * math.sin(a)), (111 + 40 * math.cos(a), y0 - 224 + 46 * math.sin(a))], 0.9, FAINT)
	s.label(330, 176, (122, y0 - 180), "lure, beeswax", True)
	s.label(420, 226, (330, y0 - 112), "dorsal fin", True)
	s.label(270, 566, (166, y0 - 20), "eye, never shut", True)
	s.label(400, 610, (400, mid(400) + 40), "ribs, 23", True)
	for i in range(5): # A smaller one, looking at it.
		s.line([(470 + i * 14, 690), (476 + i * 14, 676)], 1.4)
		s.line([(470 + i * 14, 690), (476 + i * 14, 704)], 1.4)
	s.line([(456, 690), (548, 690)], 2)
	s.oval(452, 690, 13, 10)
	s.disc(449, 688, 2.5, INK)
	s.line([(548, 690), (564, 678), (560, 690), (564, 702), (548, 690)], 1.6)
	s.words(505, 726, "young, unlit", "script", 22, FAINT)
	s.foot("Found in cellars after rain. Reads by its own light.", "Poor eating. Excellent company.")
	s.save("lab_candlefish.jpg")


def griffin():
	get = lambda url: urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=60).read()
	found = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{GRIFFIN}"))["data"]
	assert found["share_license_status"] == "CC0"
	print(found["url"])
	picture = ImageOps.autocontrast(Image.open(io.BytesIO(get(found["images"]["web"]["url"]))).convert("L"), 2)
	w, h = picture.size
	picture = picture.crop((int(w * 0.03), int(h * 0.03), int(w * 0.97), int(h * 0.97)))
	s = Sheet(5, "THE HOUSE GRIFFIN", "Gryphus domesticus")
	room = (560 * FINE, 560 * FINE)
	picture.thumbnail(room, Image.LANCZOS)
	if picture.width < room[0]:
		picture = picture.resize((room[0], round(picture.height * room[0] / picture.width)), Image.LANCZOS)
	tinted = ImageOps.colorize(picture, INK, (242, 226, 192))
	s.page.paste(tinted, ((s.page.width - tinted.width) // 2, 140 * FINE))
	s.foot("Guards the good spoons. Sheds.", "Let it smell your hand first.")
	s.save("lab_griffin.jpg")


if __name__ == "__main__":
	umbrella_bat()
	candlefish()
	griffin()
