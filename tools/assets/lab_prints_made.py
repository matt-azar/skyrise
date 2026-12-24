#!/usr/bin/env python3
"""Draws the small things the secret lab's walls need: a clock's dial, notices, enameled signs and
calendar paper. tools/assets/lab_prints_made.py

They share one sheet, art/textures/lab_prints/made.webp. Where each landed goes in
data/secret_lab/prints_made.json, for game/props/secret_lab/prints_made.gd. Needs Pillow and numpy.
"""
import json, math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from lab_prints import pack

ROOT = Path(__file__).resolve().parents[2]
WIDE, HIGH, PAD, TWICE = 2048, 1024, 6, 2 # Everything is drawn twice as large, then made smaller.
INK, CREAM, MAGENTA, YELLOW = "#1f1c19", "#ece5d0", "#a81f6b", "#e0b01c"
dice = np.random.default_rng(1962)
made: dict[str, tuple[Image.Image, tuple[float, float]]] = {}


def font(name: str, size: float) -> ImageFont.FreeTypeFont:
	return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), round(size * TWICE))


class Page:
	"""A sheet to draw on, measured in final pixels."""
	def __init__(self, name: str, wide: float, tall: float, density: float, color: str) -> None:
		self.name, self.size, self.w, self.h = name, (wide, tall), round(wide * density), round(tall * density)
		self.image = Image.new("RGB", (self.w * TWICE, self.h * TWICE), color)
		self.draw = ImageDraw.Draw(self.image)

	def words(self, x: float, y: float, text: str, face: str, size: float, ink: str = INK, anchor: str = "mm", most: float = 0) -> None:
		chosen = font(face, size)
		while most and chosen.getlength(text) > most * TWICE:
			size *= 0.97
			chosen = font(face, size)
		self.draw.text((x * TWICE, y * TWICE), text, font=chosen, fill=ink, anchor=anchor)

	def box(self, x: float, y: float, x2: float, y2: float, fill: str | None = None, line: str | None = None, width: float = 1, radius: float = 0) -> None:
		self.draw.rounded_rectangle([x * TWICE, y * TWICE, x2 * TWICE, y2 * TWICE], radius * TWICE, fill, line, round(width * TWICE))

	def shape(self, points: list[tuple[float, float]], fill: str) -> None:
		self.draw.polygon([(x * TWICE, y * TWICE) for x, y in points], fill)

	def line(self, points: list[tuple[float, float]], fill: str, width: float) -> None:
		self.draw.line([(x * TWICE, y * TWICE) for x, y in points], fill, round(width * TWICE), joint="curve")

	def disc(self, x: float, y: float, r: float, fill: str | None = None, line: str | None = None, width: float = 1) -> None:
		self.draw.ellipse([(x - r) * TWICE, (y - r) * TWICE, (x + r) * TWICE, (y + r) * TWICE], fill, line, round(width * TWICE))

	def done(self, age: float = 0.0) -> None:
		"""Paper gets fibers and brown edges."""
		small = self.image.resize((self.w, self.h), Image.LANCZOS)
		if age:
			pixels = np.asarray(small).astype(float)
			y, x = np.mgrid[0:self.h, 0:self.w]
			edge = np.minimum.reduce([x, y, self.w - 1 - x, self.h - 1 - y]) / 26.0
			cloud = np.asarray(Image.fromarray(dice.integers(0, 255, (9, 9), np.uint8)).resize((self.w, self.h), Image.BICUBIC)).astype(float) / 255 - 0.5
			dark = 1 - age * (0.13 * np.exp(-edge) + 0.05 * cloud + 0.02 * dice.standard_normal((self.h, self.w)))
			small = Image.fromarray(np.clip(pixels * dark[..., None] * [1, 1 - 0.02 * age, 1 - 0.06 * age], 0, 255).astype(np.uint8))
		made[self.name] = small, self.size


def clock() -> None:
	page = Page("clock", 0.336, 0.336, 1300, "#ebe6d6")
	middle = page.w / 2
	for i in range(60):
		a, hour = math.radians(i * 6), i % 5 == 0
		out, near = middle * 0.95, middle * (0.86 if hour else 0.905)
		page.line([(middle + math.sin(a) * near, middle - math.cos(a) * near), (middle + math.sin(a) * out, middle - math.cos(a) * out)], INK, 5.5 if hour else 2)
	for hour in range(1, 13):
		a = math.radians(hour * 30)
		page.words(middle + math.sin(a) * middle * 0.7, middle - math.cos(a) * middle * 0.7, str(hour), "sign", 52)
	page.words(middle, middle * 0.62, "WEIGHTS AND MEASURES", "sign_light", 13)
	page.words(middle, middle * 1.4, "SYNCHRONIZED", "sign_light", 13)
	page.words(middle, middle * 1.47, "DO NOT SET", "sign_light", 10)
	page.done(0.35)


def calendar() -> None:
	page = Page("calendar_head", 0.206, 0.068, 1200, "#3d4a44")
	page.words(page.w / 2, 27, "NOVEMBER 1962", "sign", 25, CREAM, most=page.w - 24)
	page.words(page.w / 2, 57, "ONE DAY AT A TIME, PLEASE", "sign_light", 10.5, CREAM)
	page.done(0.4)
	page = Page("calendar_page", 0.18, 0.235, 1200, "#ece5d0")
	page.line([(14, 50), (page.w - 14, 50)], INK, 2)
	page.line([(14, 194), (page.w - 14, 194)], INK, 1)
	page.words(page.w / 2, page.h - 9, "WEIGHTS AND MEASURES, ANNEX   FORM 30", "sign_light", 7)
	page.done(0.6)


def notice(name: str, wide: float, tall: float, color: str, lines: list[tuple], pen: list[tuple] = ()) -> None:
	"""Lines are (text, font, size, gap above), and pen marks (x, y, text, size, ink)."""
	page = Page("notice_" + name, wide, tall, 1300, color)
	y = 20.0
	for text, face, size, *above in lines:
		y += (above[0] if above else 0) + size * 0.62
		if text == "-":
			page.line([(24, y), (page.w - 24, y)], INK, 1.5)
		elif text.startswith("<"):
			page.words(24, y, text[1:], face, size, anchor="lm", most=page.w - 44)
		else:
			page.words(page.w / 2, y, text, face, size, most=page.w - 40)
		y += size * 0.62
	assert y < page.h - 8, (name, y, page.h)
	for x, y, text, size, ink in pen:
		page.words(x * 0.867, y * 0.867, text, "hand", size, ink)
	page.done(1.0)


def notices() -> None:
	blue, red = "#2a3a76", "#7a2a26"
	typed = lambda *lines, size=17: [("<" + line, "typed", size) for line in lines]
	notice("clocks", 0.25, 0.21, "#e9e2cc", [("CLOCKS", "sign", 34), ("-", "sign", 4), *typed("When the field is on, the", "clocks stop. All of them.", "This is not a fault.", "Please do not report it", "again.")], [(262, 292, "P. Rourke", 30, blue)])
	notice("pictures", 0.23, 0.27, "#dfe3d6", [("PICTURE FRAMES", "sign", 31), ("-", "sign", 4), *typed("To whoever straightens the", "pictures: thank you.", "", "To whoever tilts them:", "we know it is the field.", "", "Do not nail them down.", "We tried that in 1953.", size=16)], [(250, 378, "L. Vail", 32, blue)])
	notice("chairs", 0.24, 0.23, "#ece5d0", [("ALL STAFF", "sign", 32), ("-", "sign", 4), *typed("Before leaving, pull each", "chair out by one foot.", "", "It may wish to sit.", "", "Do not ask which chair.", size=17)], [(238, 318, "A. Tull, Col.", 32, INK)])
	notice("millimeter", 0.2, 0.17, "#efe3b4", [("LOST", "sign", 44), *typed("One (1) millimeter.", "Office, near the scales.", "Return to Miss Crane.", size=17)], [(180, 228, "still missing", 27, red)])
	notice("pie", 0.22, 0.25, "#ece5d0", [("CANTEEN", "sign", 34), ("-", "sign", 4), *typed("Mon  Soup", "Tue  Soup, thicker", "Wed  Chili", "Thu  Pie", "Fri  The other pie", "", "One plate is always kept", "back. It is not yours.", size=17)], [(246, 352, "Sgt. Dell", 30, blue)])
	notice("carpool", 0.21, 0.19, "#dfe3d6", [("CAR POOL", "sign", 34), *typed("Leaves the garage 5:15.", "Three riders, four seats.", "The fourth stays empty,", "just in case.", size=17)], [(212, 252, "June Okafor", 29, blue)])
	marks = [(60 + 41 * (i % 6), 158 + 34 * (i // 6), who, 25, [blue, INK, red][i % 3]) for i, who in enumerate("PR LV IH JO EC D PR LV JO IH EC D PR PR JO LV D EC IH JO AT AT".split())]
	notice("bulb", 0.21, 0.23, "#ece5d0", [("PORCH LIGHT", "sign", 32), *typed("Look at the bulb. If it is", "lit, sign. If not, run.", size=16)], marks)
	notice("bowling", 0.2, 0.2, "#efe3b4", [("BOWLING", "sign", 38), *typed("Thursday, 7:30. Level 8.", "Shoes provided.", "Badges off. If asked,", "you sell scales.", size=17)], [(214, 268, "I am in. Halasz", 27, blue)])


def trefoil(page: Page, x: float, y: float, r: float, ink: str) -> None:
	for turn in (0, 120, 240):
		page.draw.pieslice([(x - r) * TWICE, (y - r) * TWICE, (x + r) * TWICE, (y + r) * TWICE], turn + 60, turn + 120, ink)
	page.disc(x, y, r * 0.3, YELLOW)
	page.disc(x, y, r * 0.2, ink)


def sign(name: str, wide: float, tall: float, head: str, body: list[str], color: str = CREAM, ink: str = INK, band: str = INK, light: str = CREAM) -> Page:
	page = Page("sign_" + name, wide, tall, 1100, color)
	top = 0.0
	if head:
		top = min(page.h * 0.36, 68)
		page.box(7, 7, page.w - 7, top, band, radius=7)
		page.words(page.w / 2, top / 2 + 4, head, "sign", top * 0.62, light, most=page.w - 40)
	page.box(5, 5, page.w - 5, page.h - 5, None, ink, 2, 9)
	step = (page.h - top - 18) / len(body)
	for i, line in enumerate(body):
		page.words(page.w / 2, top + 7 + step * (i + 0.5), line, "sign", min(step * 0.8, 50), ink, most=page.w - 40)
	for x in (16, page.w - 16): # Screws
		for y in (16, page.h - 16):
			page.disc(x, y, 5, "#8f9292")
			page.line([(x - 3, y - 2), (x + 3, y + 2)], "#444746", 1.2)
	return page


def signs() -> None:
	page = Page("sign_radiation", 0.24, 0.27, 1300, YELLOW)
	page.box(5, 5, page.w - 5, page.h - 5, None, MAGENTA, 3, 9)
	page.words(page.w / 2, 42, "CAUTION", "sign", 52, MAGENTA)
	trefoil(page, page.w / 2, 170, 88, MAGENTA)
	page.words(page.w / 2, 284, "RADIATION AREA", "sign", 32, MAGENTA, most=page.w - 40)
	page.words(page.w / 2, 320, "Do not linger. You may wave.", "sign_light", 17, MAGENTA)
	page.done()
	warning = dict(color=YELLOW, ink=MAGENTA, band=MAGENTA, light=YELLOW)
	sign("voltage", 0.28, 0.2, "DANGER", ["HIGH VOLTAGE", "KEEP YOUR HANDS TO YOURSELF"], **warning).done()
	sign("field", 0.28, 0.2, "FIELD ON", ["LOOSE THINGS RISE", "HOLD YOUR HAT"], **warning).done()
	sign("eyes", 0.28, 0.17, "EYE PROTECTION", ["REQUIRED FOR", "ALL EYES"]).done()
	sign("smoking", 0.26, 0.13, "", ["NO SMOKING", "NOT EVEN YOU, COLONEL"]).done()
	sign("quiet", 0.26, 0.13, "", ["QUIET PLEASE", "WE ARE LISTENING"]).done()
	sign("wash", 0.24, 0.13, "", ["WASH HANDS", "HOWEVER MANY"], "#d9dfd6").done()
	sign("return", 0.26, 0.13, "", ["PUT IT BACK", "WHERE IT WAS FOUND"], "#d9dfd6").done()
	sign("visitor", 0.3, 0.2, "IF YOU MEET A VISITOR", ["BE POLITE", "OFFER A CHAIR"], "#d9dfd6", "#2d3a3f", "#2d3a3f").done()
	page = sign("extinguisher", 0.19, 0.1, "", ["FIRE", "AIM LOW"], "#a3231a", CREAM)
	page.done()
	page = Page("tag_extinguisher", 0.05, 0.085, 1500, "#e3d6ae")
	page.disc(page.w / 2, 11, 4, "#5a4a30")
	page.words(page.w / 2, 28, "INSPECTED", "sign", 11)
	for i, date in enumerate(("Aug 7  PR", "Sep 4  PR", "Oct 2  PR", "Nov 6  ALL")):
		page.line([(6, 52 + i * 21), (page.w - 6, 52 + i * 21)], "#8a7a55", 0.8)
		page.words(page.w / 2, 44 + i * 21, date, "hand", 15, "#2a3a76")
	page.done(1.0)


def cork() -> None:
	page = Page("cork", 1.36, 0.86, 300, "#a08562")
	pixels = np.full((page.h, page.w, 3), [160, 133, 98], float)
	for grain, strong in ((6, 9), (3, 14), (1, 9)):
		speck = dice.standard_normal((page.h // grain + 1, page.w // grain + 1)).astype(np.float32)
		speck = np.asarray(Image.fromarray(speck).resize((page.w, page.h), Image.BICUBIC))
		pixels += speck[..., None] * strong * [0.8, 0.8, 0.75]
	made["cork"] = Image.fromarray(np.clip(pixels, 40, 235).astype(np.uint8)), page.size


def main() -> None:
	cork(); clock(); calendar(); notices(); signs()
	full, places = Image.new("RGB", (WIDE, HIGH), "#cfc8b4"), {}
	sheets = pack([(name, image.width + 2 * PAD, image.height + 2 * PAD) for name, (image, _) in made.items()], HIGH)
	assert len(sheets) == 1, sheets[1:]
	for name, (x, y) in sheets[0].items():
		image, size = made[name]
		full.paste(Image.fromarray(np.pad(np.asarray(image), ((PAD, PAD), (PAD, PAD), (0, 0)), "edge")), (x, y))
		places[name] = {"size": [round(size[0], 4), round(size[1], 4)], "at": [x + PAD, y + PAD, image.width, image.height]}
	(ROOT / "art/textures/lab_prints").mkdir(parents=True, exist_ok=True)
	full.save(ROOT / "art/textures/lab_prints/made.webp", quality=90, method=6)
	(ROOT / "data/secret_lab").mkdir(exist_ok=True)
	(ROOT / "data/secret_lab/prints_made.json").write_text("{\n" + ",\n".join(f'  "{n}": {json.dumps({**v, "of": list(full.size)})}' for n, v in places.items()) + "\n}\n")
	print(len(places), "things")


if __name__ == "__main__":
	main()
