#!/usr/bin/env python3
"""Pictures for the upstairs corridor of the Merrow House: tools/assets/haunted_corridor.py [paint]

Fetches the portraits (CC0, Cleveland Museum of Art) into art/pictures/haunted/ and paints
everything else into art/textures/haunted_corridor/. With "paint" it fetches nothing.
Needs Pillow and numpy. Rows for docs/assets.csv are added when missing.
"""
import csv, io, json, math, random, sys, urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/haunted_corridor"
HUNG = ROOT / "art/pictures/haunted"
PORTRAITS = {"waugh": 151969, "stefanina": 135265, "beard": 150055, "draftsman": 163350, "count": 141328, "sheet": 117030, "window": 167142, "thinking": 126773, "mandolin": 148967}
dice = random.Random(1926)
rows: list[list[str]] = []


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
	return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def save(picture: Image.Image, name: str, what: str, quality: int = 86) -> None:
	path = OUT / name
	picture.save(path, quality=quality)
	rows.append([str(path.relative_to(ROOT)), f"Made by tools/assets/haunted_corridor.py: {what}", "Made for Skyrise", "Skyrise", "Own work"])


def grain(picture: Image.Image, strength: float, blur: float = 0.6) -> Image.Image:
	noise = np.random.default_rng(3).normal(128, strength * (1 + blur), (picture.height, picture.width)).clip(0, 255).astype("uint8")
	soft = np.asarray(Image.fromarray(noise).filter(ImageFilter.GaussianBlur(blur))).astype("float32") - 128
	pixels = np.asarray(picture.convert("RGB")).astype("float32") + soft[..., None]
	return Image.fromarray(np.clip(pixels, 0, 255).astype("uint8"))


# --- Portraits


def portraits() -> None:
	HUNG.mkdir(parents=True, exist_ok=True)
	for name, number in PORTRAITS.items():
		ask = lambda url: urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=60).read()
		found = json.loads(ask(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
		assert found["share_license_status"] == "CC0", number
		picture = Image.open(io.BytesIO(ask(found["images"]["web"]["url"]))).convert("RGB")
		edge = round(min(picture.size) * 0.03)
		picture = picture.crop((edge, edge, picture.width - edge, picture.height - edge))
		wide = min(picture.width, round(picture.height * 0.78)) # Every portrait here has the same shape, so they can trade places.
		left = (picture.width - wide) // 2
		picture = picture.crop((left, 0, left + wide, round(wide / 0.78))).resize((500, 641), Image.LANCZOS)
		path = HUNG / f"corridor_{name}.jpg"
		picture.save(path, quality=84)
		artist = found["creators"][0]["description"] if found["creators"] else "Unknown"
		rows.append([str(path.relative_to(ROOT)), f"{found['title']} ({found['creation_date']}), cropped", found["url"], artist, "CC0"])


# --- The corridor, as it hangs in the corridor


def corridor(near: float, facing_away: bool = True, size: tuple[int, int] = (500, 641), door: bool = True) -> Image.Image:
	"""An oil painting of the corridor. `near` is how far away the figure in it stands, in meters."""
	big = 2
	w, h = size[0] * big, size[1] * big
	picture = Image.new("RGB", (w, h), "#0b0d0b")
	draw = ImageDraw.Draw(picture)
	cx, cy, focal = w * 0.5, h * 0.46, w * 0.86
	eye, half, tall = 1.6, 1.25, 2.8
	at = lambda x, y, z: (cx + focal * x / z, cy - focal * (y - eye) / z)

	def quad(corners, color, z):
		dim = max(0.12, 1.15 * math.exp(-z / 13)) * (0.8 + 0.35 * math.cos(z * math.tau / 5) ** 2)
		rgb = tuple(min(255, int(int(color[i:i + 2], 16) * dim)) for i in (1, 3, 5))
		draw.polygon([at(*c) for c in corners], fill=rgb)

	steps = [36 * (0.94 ** i) for i in range(64)]
	steps = [z for z in steps if z > 0.75] + [0.75]
	for far, close in zip(steps, steps[1:]):
		for side in (-1, 1):
			x = side * half
			quad([(x, 1.0, far), (x, 1.0, close), (x, tall, close), (x, tall, far)], "#55624a", far)
			quad([(x, 0, far), (x, 0, close), (x, 1.0, close), (x, 1.0, far)], "#4a2f1e", far)
			quad([(x, 0.98, far), (x, 0.98, close), (x, 1.05, close), (x, 1.05, far)], "#7a5232", far)
			quad([(x, tall - 0.14, far), (x, tall - 0.14, close), (x, tall, close), (x, tall, far)], "#5a3a24", far)
		quad([(-half, 0, far), (-half, 0, close), (half, 0, close), (half, 0, far)], "#4c3322", far)
		quad([(-0.5, 0, far), (-0.5, 0, close), (0.5, 0, close), (0.5, 0, far)], "#6a2a45", far)
		quad([(-half, tall, far), (-half, tall, close), (half, tall, close), (half, tall, far)], "#6b6350", far)
	z = 33.0
	while z > 1.5:
		if door: # Doors down one side.
			quad([(-half + 0.01, 0, z + 0.5), (-half + 0.01, 0, z - 0.5), (-half + 0.01, 2.2, z - 0.5), (-half + 0.01, 2.2, z + 0.5)], "#2c1a10", z)
		quad([(half - 0.01, 1.35, z - 1.9), (half - 0.01, 1.35, z - 2.6), (half - 0.01, 2.2, z - 2.6), (half - 0.01, 2.2, z - 1.9)], "#8a6a2c", max(z - 2.6, 1))
		quad([(half - 0.02, 1.43, z - 1.98), (half - 0.02, 1.43, z - 2.52), (half - 0.02, 2.12, z - 2.52), (half - 0.02, 2.12, z - 1.98)], "#1c2018", max(z - 2.6, 1))
		z -= 5
	a, b, c, d = at(-0.55, 2.3, 36), at(0.55, 0.65, 36), at(0, 2.3, 36), at(0, 0.65, 36)
	draw.rectangle([*a, *b], fill="#7f98b8")
	draw.line([c, d], fill="#20242c", width=3)
	glow = Image.new("RGB", (w, h), "black")
	light = ImageDraw.Draw(glow)
	for i in range(8):
		z = 31 - i * 4.4
		for side in (-1, 1):
			if z > 1.2 and (i + (side > 0)) % 2:
				x, y = at(side * (half - 0.2), 1.95, z)
				r = focal * 0.42 / z
				light.ellipse([x - r, y - r, x + r, y + r], fill="#7a4a1c")
				r = focal * 0.03 / z
				light.ellipse([x - r, y - r * 1.8, x + r, y + r * 1.8], fill="#ffe0a0")
	glow = ImageChops.add(glow.filter(ImageFilter.GaussianBlur(w * 0.02)), glow.filter(ImageFilter.GaussianBlur(w * 0.002)).point(lambda v: v // 2))
	picture = ImageChops.add(picture.filter(ImageFilter.GaussianBlur(2)), glow)
	if near > 0:
		draw = ImageDraw.Draw(picture)
		x = 0.05
		dark, edge = "#0a090b", "#3c3026"
		spot = lambda dx, y: at(x + dx, y, near)
		body = [(-0.13, 0), (-0.14, 0.75), (-0.2, 0.95), (-0.23, 1.3), (-0.2, 1.43), (-0.07, 1.5), (0.07, 1.5), (0.2, 1.43), (0.23, 1.3), (0.2, 0.95), (0.14, 0.75), (0.13, 0)]
		draw.polygon([spot(*p) for p in body], fill=dark)
		draw.line([spot(*p) for p in body[6:]], fill=edge, width=max(1, int(focal * 0.006 / near)))
		top, low = spot(-0.095, 1.76), spot(0.095, 1.49)
		draw.ellipse([*top, *low], fill=dark)
		if not facing_away:
			draw.ellipse([*spot(-0.06, 1.71), *spot(0.06, 1.54)], fill="#8f8577")
	strokes = picture.filter(ImageFilter.ModeFilter(5)).resize(size, Image.LANCZOS)
	shade = Image.new("L", size, 0)
	ImageDraw.Draw(shade).ellipse([-size[0] * 0.15, -size[1] * 0.1, size[0] * 1.15, size[1] * 1.1], fill=255)
	strokes = Image.composite(strokes, strokes.point(lambda v: v // 3), shade.filter(ImageFilter.GaussianBlur(70)))
	return grain(strokes, 9)


# --- Clocks


def faces() -> Image.Image:
	"""Six dials, 3 across and 2 down. The hands are made in the game."""
	n = 384
	sheet = Image.new("RGBA", (3 * n, 2 * n), (0, 0, 0, 0))
	romans = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
	looks = [("#efe6cf", "#1c1712", "serif_bold", romans, 0), ("#e2d3ac", "#3a2414", "serif_bold", romans, 1), ("#1c1a18", "#d8b860", "deco", [str(i or 12) for i in range(12)], 0),
		("#f4f1e6", "#18222e", "deco", [str(i or 12) for i in range(12)], 0), ("#b99a52", "#241608", "serif_bold", romans, 2), ("#e9e2d0", "#5a1822", "serif", romans, 1)]
	for i, (paper, ink, face, numbers, fancy) in enumerate(looks):
		big = n * 2
		dial = Image.new("RGBA", (big, big), (0, 0, 0, 0))
		draw = ImageDraw.Draw(dial)
		c, r = big / 2, big / 2 - 4
		draw.ellipse([c - r, c - r, c + r, c + r], fill=paper)
		stain = Image.effect_noise((big // 16, big // 16), 60).resize((big, big), Image.BICUBIC)
		dirt = Image.merge("RGBA", [Image.new("L", (big, big), v) for v in (90, 60, 30)] + [stain.point(lambda v: max(0, v - 128) // 2)])
		dial.paste(Image.alpha_composite(dial, dirt), (0, 0), dial)
		draw = ImageDraw.Draw(dial)
		for ring in (0.97, 0.9):
			draw.ellipse([c - r * ring, c - r * ring, c + r * ring, c + r * ring], outline=ink, width=4)
		for m in range(60):
			a = math.tau * m / 60
			x, y = math.sin(a), -math.cos(a)
			draw.line([c + x * r * 0.9, c + y * r * 0.9, c + x * r * 0.965, c + y * r * 0.965], fill=ink, width=12 if m % 5 == 0 else 4)
		type_ = font(face, int(big * (0.105 if numbers is romans else 0.125)))
		for h, text in enumerate(numbers):
			letter = Image.new("RGBA", (big // 4, big // 4), (0, 0, 0, 0))
			ImageDraw.Draw(letter).text((big // 8, big // 8), text, font=type_, fill=ink, anchor="mm")
			if numbers is romans:
				letter = letter.rotate(-30 * h, resample=Image.BICUBIC)
			a = math.tau * h / 12
			dial.alpha_composite(letter, (int(c + math.sin(a) * r * 0.74 - big / 8), int(c - math.cos(a) * r * 0.74 - big / 8)))
		if fancy == 1:
			for k in range(8):
				a = math.tau * k / 8
				x, y = c + math.sin(a) * r * 0.27, c - math.cos(a) * r * 0.27
				draw.ellipse([x - 26, y - 26, x + 26, y + 26], outline=ink, width=4)
			draw.ellipse([c - r * 0.27, c - r * 0.27, c + r * 0.27, c + r * 0.27], outline=ink, width=3)
		if fancy == 2:
			draw.ellipse([c - r * 0.5, c - r * 0.5, c + r * 0.5, c + r * 0.5], fill="#e8dcb8", outline=ink, width=5)
			draw.text((c, c + r * 0.3), "MERROW", font=font("deco", 40), fill=ink, anchor="mm")
		sheet.paste(dial.resize((n, n), Image.LANCZOS), (i % 3 * n, i // 3 * n))
	return sheet


# --- Moths, carpet and marks on walls


def moth(n: int = 256) -> Image.Image:
	big = n * 4
	wings = Image.new("RGBA", (big, big), (0, 0, 0, 0))
	draw = ImageDraw.Draw(wings)
	u = big / 100
	for side in (-1, 1):
		at = lambda x, y: (big / 2 + side * x * u, y * u)
		curve = lambda *p: [at(*q) for q in p]
		draw.polygon(curve((2, 60), (9, 86), (20, 88), (30, 76), (28, 60), (4, 48)), fill="#a8977c")
		draw.polygon(curve((2, 34), (18, 20), (40, 12), (48, 15), (44, 34), (33, 56), (18, 60), (3, 52)), fill="#cbbb9c")
		for t in range(5):
			draw.line(curve((4 + t, 44 + t * 2), (18 + t * 5, 40 - t * 3), (40 - t, 17 + t * 9)), fill="#8a7658", width=int(u * 0.7))
		x, y = at(30, 34)
		draw.ellipse([x - 5 * u, y - 5 * u, x + 5 * u, y + 5 * u], fill="#4a3324")
		draw.ellipse([x - 2.6 * u, y - 2.6 * u, x + 2.6 * u, y + 2.6 * u], fill="#e8d8a8")
		x, y = at(17, 74)
		draw.ellipse([x - 3 * u, y - 3 * u, x + 3 * u, y + 3 * u], fill="#5b4430")
		draw.line(curve((1, 30), (8, 18), (15, 12)), fill="#6a543a", width=int(u))
	draw.ellipse([big / 2 - 4 * u, 28 * u, big / 2 + 4 * u, 72 * u], fill="#8d7959")
	draw.ellipse([big / 2 - 3.4 * u, 24 * u, big / 2 + 3.4 * u, 34 * u], fill="#b7a585")
	return wings.resize((n, n), Image.LANCZOS)


def runner() -> Image.Image:
	"""One repeat of the carpet, 1.0 m across and 1.25 m along."""
	w, h = 640, 800
	picture = Image.new("RGB", (w, h), "#3f1526")
	draw = ImageDraw.Draw(picture)
	gold, green, pale = "#a88a4a", "#33442f", "#c9b487"
	for left in (0, w - 92):
		draw.rectangle([left, 0, left + 92, h], fill="#22301f")
		for x in (left + 8, left + 80):
			draw.rectangle([x, 0, x + 5, h], fill=gold)
		for i in range(10):
			y = i * 80 + 40
			draw.polygon([(left + 46, y - 28), (left + 66, y), (left + 46, y + 28), (left + 26, y)], outline=gold, width=4)
			draw.ellipse([left + 39, y - 7, left + 53, y + 7], fill="#7c2f48")
	for i in range(2): # A moth over a lily, and the other way about.
		cy = 200 + i * 400
		cx = w // 2
		draw.polygon([(cx, cy - 190), (cx + 170, cy), (cx, cy + 190), (cx - 170, cy)], outline="#6d3350", width=6)
		draw.polygon([(cx, cy - 172), (cx + 153, cy), (cx, cy + 172), (cx - 153, cy)], outline=gold, width=3)
		pattern = moth(190).split()[3]
		tint = moth(190).convert("RGB")
		picture.paste(ImageChops.multiply(tint, Image.new("RGB", tint.size, "#d8b98a")), (cx - 95, cy - 120), pattern)
		for petal in range(-2, 3):
			a = petal * 0.55
			tip = (cx + math.sin(a) * 74, cy + 128 - math.cos(a) * 74)
			side = (math.cos(a) * 13, math.sin(a) * 13)
			mid = ((cx + tip[0]) / 2, (cy + 128 + tip[1]) / 2)
			draw.polygon([(cx, cy + 128), (mid[0] + side[0], mid[1] + side[1]), tip, (mid[0] - side[0], mid[1] - side[1])], fill=pale, outline="#5f2438")
		for side in (-1, 1):
			draw.arc([cx + side * 205 - 55, cy + 145, cx + side * 205 + 55, cy + 255], 0, 360, fill=green, width=9)
			draw.ellipse([cx + side * 205 - 12, cy + 188, cx + side * 205 + 12, cy + 212], fill=gold)
	weave = np.asarray(picture).astype("float32")
	weave *= (1 + 0.07 * np.sin(np.arange(h) * math.pi / 1.5))[:, None, None]
	worn = 1 - 0.18 * np.exp(-((np.arange(w) - w / 2) / 120) ** 2)
	weave = weave * worn[None, :, None] + (1 - worn)[None, :, None] * 95
	return grain(Image.fromarray(np.clip(weave, 0, 255).astype("uint8")), 7, 0.4)


def stroke(draw: ImageDraw.ImageDraw, points: list[tuple[float, float]], color: str, width: int, shake: float = 1.5, times: int = 2) -> None:
	for _ in range(times):
		path = []
		for (ax, ay), (bx, by) in zip(points, points[1:]):
			n = max(2, int(math.hypot(bx - ax, by - ay) / 16))
			path += [(ax + (bx - ax) * i / n + dice.gauss(0, shake), ay + (by - ay) * i / n + dice.gauss(0, shake)) for i in range(n + 1)]
		draw.line(path, fill=color, width=width, joint="curve")


def arc(cx, cy, rx, ry, start, stop, n=20):
	return [(cx + rx * math.cos(math.radians(start + (stop - start) * i / n)), cy + ry * math.sin(math.radians(start + (stop - start) * i / n))) for i in range(n + 1)]


def tallies() -> Image.Image:
	"""What Ivy penciled on the wall: eleven days, and who is winning at patience."""
	picture = Image.new("RGBA", (900, 700), (0, 0, 0, 0))
	draw = ImageDraw.Draw(picture)
	gray = "#2b2825"
	x = 60
	for group in (5, 5, 1):
		for i in range(min(group, 4)):
			stroke(draw, [(x + i * 26, 70 + dice.uniform(-6, 6)), (x + i * 26 + dice.uniform(-5, 5), 150)], gray, 5)
		if group == 5:
			stroke(draw, [(x - 18, 135), (x + 98, 82)], gray, 5)
		x += 165
	hand = font("hand", 62)
	draw.text((60, 190), "Days.  They said a week.", font=hand, fill=gray)
	draw.text((60, 310), "PATIENCE, best scores", font=font("hand", 70), fill=gray)
	stroke(draw, [(60, 392), (560, 386)], gray, 3)
	for i, line in enumerate(["1.  Ivy   52", "2.  Ivy   52", "3.  the room   51"]):
		draw.text((80, 405 + i * 76), line, font=hand, fill=gray)
	return picture


def more_tallies() -> Image.Image:
	"""What only the spirit lantern shows: the same wall, much later."""
	picture = Image.new("RGBA", (1024, 512), (0, 0, 0, 0))
	draw = ImageDraw.Draw(picture)
	for row in range(6):
		x = 20 + dice.uniform(0, 12)
		while x < 960:
			y = 20 + row * 80 + dice.uniform(-4, 4)
			for i in range(4):
				stroke(draw, [(x + i * 11, y), (x + i * 11 + dice.uniform(-3, 3), y + 50)], "#b8ffd8", 3, 0.8, 1)
			stroke(draw, [(x - 8, y + 42), (x + 42, y + 8)], "#b8ffd8", 3, 0.8, 1)
			x += 64
	return picture


def chalk() -> dict[str, Image.Image]:
	made = {}

	def sheet(name, w, h):
		made[name] = Image.new("RGBA", (w, h), (0, 0, 0, 0))
		return ImageDraw.Draw(made[name])

	blue, ink = "#5b83b8", "#3b4a63"
	draw = sheet("door", 512, 1100)
	stroke(draw, [(30, 1085), (28, 30), (484, 24), (486, 1088)], ink, 9, 2, 3)
	stroke(draw, [(75, 1085), (74, 78), (440, 72), (441, 1086)], ink, 6)
	for top, low in ((130, 480), (560, 1000)):
		for left in (115, 275):
			stroke(draw, [(left, top), (left + 125, top), (left + 125, low), (left, low), (left, top)], blue, 5)
	stroke(draw, arc(415, 545, 18, 18, 0, 360), ink, 8, 1, 3)
	draw = sheet("window", 512, 512)
	stroke(draw, [(40, 40), (470, 36), (474, 470), (38, 474), (40, 40)], ink, 9, 2, 3)
	stroke(draw, [(256, 40), (255, 470)], ink, 6)
	stroke(draw, [(40, 255), (472, 252)], ink, 6)
	stroke(draw, arc(360, 145, 52, 52, 0, 360), "#c8a030", 8, 1.5, 3)
	stroke(draw, arc(385, 135, 46, 46, 110, 250), "#c8a030", 6)
	for x, y in ((110, 100), (180, 170), (95, 200), (300, 210)):
		stroke(draw, [(x - 12, y), (x + 12, y)], "#c8a030", 4, 0.6)
		stroke(draw, [(x, y - 12), (x, y + 12)], "#c8a030", 4, 0.6)
	stroke(draw, [(50, 420), (110, 420), (110, 340), (170, 340), (170, 400), (225, 400), (225, 310), (285, 310), (285, 430), (350, 430), (350, 365), (410, 365), (410, 420), (465, 420)], blue, 6)
	draw = sheet("chair", 400, 600)
	stroke(draw, [(70, 580), (85, 30), (270, 40), (280, 330)], ink, 9, 2, 3)
	stroke(draw, [(75, 330), (300, 335), (355, 390), (110, 392), (75, 330)], ink, 9, 2, 3)
	for a, b in (((110, 392), (112, 585)), ((355, 390), (352, 588)), ((290, 392), (292, 540))):
		stroke(draw, [a, b], ink, 8)
	for x in (130, 175, 225):
		stroke(draw, [(x, 40), (x + 2, 325)], blue, 5)
	draw = sheet("cat", 400, 400)
	stroke(draw, arc(190, 270, 95, 100, 0, 360), ink, 9, 2, 3)
	stroke(draw, arc(190, 130, 62, 55, 0, 360), ink, 9, 2, 3)
	stroke(draw, [(140, 100), (135, 40), (175, 76)], ink, 8)
	stroke(draw, [(208, 76), (246, 42), (242, 102)], ink, 8)
	stroke(draw, arc(320, 300, 60, 80, 90, -90), ink, 9)
	for side in (-1, 1):
		stroke(draw, [(190 + side * 15, 146), (190 + side * 75, 138)], blue, 4)
		stroke(draw, [(190 + side * 15, 150), (190 + side * 75, 158)], blue, 4)
	stroke(draw, [(182, 138), (198, 138), (190, 148), (182, 138)], "#b05050", 5, 0.8)
	return made


def crayon() -> Image.Image:
	"""A child's drawing of the tower, with a house halfway up it."""
	picture = Image.new("RGB", (512, 640), "#f3ecd8")
	draw = ImageDraw.Draw(picture)
	stroke(draw, [(130, 600), (140, 60), (256, 14), (372, 62), (382, 600)], "#3a5a9a", 10, 3, 3)
	for row in range(11):
		for col in range(4):
			if row not in (4, 5):
				color = "#e0b030" if dice.random() < 0.6 else "#6a7a9a"
				x, y = 160 + col * 52, 90 + row * 46
				stroke(draw, [(x, y), (x + 30, y), (x + 30, y + 24), (x, y + 24), (x, y)], color, 6, 1.5, 2)
	stroke(draw, [(170, 370), (170, 310), (256, 262), (344, 310), (344, 370), (170, 370)], "#8a2f2f", 9, 2.5, 3)
	stroke(draw, [(240, 368), (240, 325), (274, 325), (274, 368)], "#4a2a18", 8)
	stroke(draw, [(40, 602), (480, 604)], "#4a8a3a", 12, 4, 3)
	stroke(draw, arc(70, 80, 36, 36, 0, 360), "#e0b030", 10, 2, 3)
	draw.text((256, 622), "ME AND WERE I LIVE", font=font("hand", 40), fill="#8a2f2f", anchor="mm")
	stroke(draw, arc(306, 326, 9, 11, 0, 360), "#1a1a1a", 6, 0.6, 2)
	stroke(draw, [(306, 338), (306, 362)], "#1a1a1a", 6, 0.6)
	return grain(picture, 4)


def stars() -> Image.Image:
	picture = Image.new("RGB", (512, 512), "#8fa9c4")
	draw = ImageDraw.Draw(picture)
	for i in range(8):
		x, y, r = (i % 4) * 128 + 64 + (64 if i // 4 % 2 else 0), (i // 4) * 256 + 80 + (i % 2) * 90, 22 if i % 3 else 30
		x %= 512
		for shift in (-512, 0, 512):
			points = [(x + shift + math.sin(math.tau * k / 10) * (r if k % 2 == 0 else r * 0.42), y - math.cos(math.tau * k / 10) * (r if k % 2 == 0 else r * 0.42)) for k in range(10)]
			draw.polygon(points, fill="#e8e0bc")
	return grain(picture, 4)


def far_window() -> Image.Image:
	"""The window at the end of the walk, as light without a wall."""
	n = 256
	picture = Image.new("RGBA", (n, n * 2), (0, 0, 0, 0))
	draw = ImageDraw.Draw(picture)
	for y in range(40, n * 2 - 40):
		t = y / (n * 2)
		draw.line([(48, y), (n - 48, y)], fill=(int(70 + 60 * t), int(100 + 60 * t), int(150 + 50 * t), 255))
	for x in (48, n // 2, n - 48):
		draw.line([(x, 38), (x, n * 2 - 38)], fill=(8, 9, 12, 255), width=9)
	for y in (40, n - 6, n * 2 - 40):
		draw.line([(46, y), (n - 46, y)], fill=(8, 9, 12, 255), width=11)
	halo = Image.new("RGBA", picture.size, (70, 100, 150, 0))
	halo.putalpha(picture.split()[3].filter(ImageFilter.GaussianBlur(24)).point(lambda v: v // 4))
	return Image.alpha_composite(halo, picture)


def someone() -> Image.Image:
	n = 256
	picture = Image.new("RGBA", (n, n * 2), (0, 0, 0, 0))
	draw = ImageDraw.Draw(picture)
	c = n / 2
	draw.ellipse([c - 25, 30, c + 25, 96], fill="#050507")
	draw.polygon([(c - 10, 86), (c - 58, 120), (c - 66, 230), (c - 50, 300), (c - 74, 500), (c + 74, 500), (c + 50, 300), (c + 66, 230), (c + 58, 120), (c + 10, 86)], fill="#050507")
	return picture.filter(ImageFilter.GaussianBlur(3))


def main() -> None:
	OUT.mkdir(parents=True, exist_ok=True)
	if "paint" not in sys.argv:
		portraits()
	for i, near in enumerate((0, 26, 15, 9, 5.5, 3.4, 2.1, 1.35)):
		save(corridor(near, door=i != 5), f"walk_{i}.jpg", "the corridor, painted")
	save(corridor(1.9, facing_away=False), "walk_8.jpg", "the corridor, painted")
	save(faces(), "faces.webp", "clock faces", 90)
	save(moth(), "moth.webp", "a moth", 90)
	save(runner(), "runner.jpg", "carpet")
	save(tallies(), "tallies.webp", "pencil on a wall", 85)
	save(more_tallies(), "more_tallies.webp", "tally marks", 80)
	for name, picture in chalk().items():
		save(picture, f"chalk_{name}.webp", "a chalk drawing", 85)
	save(crayon(), "crayon.jpg", "a child's drawing")
	save(stars(), "stars.jpg", "wallpaper")
	save(far_window(), "far_window.webp", "a window at dusk", 85)
	save(someone(), "someone.webp", "a figure", 85)
	path = ROOT / "docs/assets.csv"
	have = {row[0] for row in csv.reader(path.open(encoding="utf-8"))}
	with path.open("a", encoding="utf-8", newline="") as out:
		csv.writer(out, lineterminator="\n").writerows(row for row in rows if row[0] not in have)


if __name__ == "__main__":
	main()
