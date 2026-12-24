#!/usr/bin/env python3
"""Prints the Lapwing Athletic Club's signs, posters and photographs.

  python3 tools/gym/graphics_sheets.py        # needs Pillow
  python3 tools/assets/compress.py art/textures/gym_graphics

Writes three sheets and the pool's mosaic to art/textures/gym_graphics/, and where each
print is on its sheet to data/gym/graphics.json. Vintage photographs come from the
Library of Congress (Bain News Service, no known restrictions) the first time and are
printed in two of the club's colors. Everything else is drawn here.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import io
import json
import math
import random
import sys
import urllib.request
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parent))
from figures import *

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/gym_graphics"
CACHE = ROOT / "out/gym_graphics" # Downloads. Not committed.
BIG = 2 # Drawn this much larger, then shrunk.
CHROME, STEEL = "#c9ccd0", "#9a9ea4"
BLACK = "#1d1f24"


def font(name: str, points: float) -> ImageFont.FreeTypeFont:
	return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), round(points))


class Page:
	"""A drawing in plain dots, up is up only for figures."""
	def __init__(self, wide: int, high: int, back: str):
		self.wide, self.high = wide, high
		self.image = Image.new("RGB", (wide * BIG, high * BIG), back)
		self.pen = ImageDraw.Draw(self.image)

	def shapes(self, shapes: list, x: float, y: float, scale: float) -> None:
		paint(self.pen, shapes, x * BIG, y * BIG, scale * BIG)

	def figure(self, name: str, x: float, y: float, scale: float, body: str = INK, accent: str = ORANGE, **more) -> None:
		self.shapes(figure(name, body, accent, **more), x, y, scale)

	def flat(self, shape: list, color: str) -> None:
		"""A shape in dots from the top left corner."""
		if len(shape) > 2:
			self.pen.polygon([(x * BIG, y * BIG) for x, y in shape], fill=color)

	def box(self, x: float, y: float, wide: float, high: float, color: str, radius: float = 0) -> None:
		area = (x * BIG, y * BIG, (x + wide) * BIG - 1, (y + high) * BIG - 1)
		if radius:
			self.pen.rounded_rectangle(area, radius * BIG, fill=color)
		else:
			self.pen.rectangle(area, fill=color)

	def disc(self, x: float, y: float, r: float, color: str) -> None:
		self.pen.ellipse(((x - r) * BIG, (y - r) * BIG, (x + r) * BIG, (y + r) * BIG), fill=color)

	def text(self, words: str, x: float, y: float, points: float, color: str, face: str = "round", anchor: str = "ls", fit: float = 0, gap: float = 1.15) -> float:
		"""Each line's baseline starts at y. Returns the next free baseline."""
		if fit:
			while max(self.width(line, points, face) for line in words.split("\n")) > fit:
				points -= 1
		for line in words.split("\n"):
			self.pen.text((x * BIG, y * BIG), line, font=font(face, points * BIG), fill=color, anchor=anchor)
			y += points * gap
		return y

	def wrap(self, words: str, x: float, y: float, wide: float, points: float, color: str, face: str = "sign", gap: float = 1.25) -> float:
		line = ""
		for word in words.split(" "):
			if line and self.width(line + " " + word, points, face) > wide:
				y = self.text(line, x, y, points, color, face, gap=gap)
				line = word
			else:
				line = (line + " " + word).strip()
		return self.text(line, x, y, points, color, face, gap=gap)

	def width(self, words: str, points: float, face: str) -> float:
		return font(face, points * BIG).getlength(words) / BIG

	def done(self, times: float = 1.0) -> Image.Image:
		return self.image.resize((round(self.wide * times), round(self.high * times)), Image.LANCZOS)


# --- Posters, 664 by 936 dots, .60 m wide. ---
W, H = 664, 936


def _foot(p: Page, left: str, color: str, right: str = "LAPWING ATHLETIC CLUB") -> None:
	p.text(left, 40, H - 36, 25, color, "sign")
	p.text(right, W - 40, H - 36, 25, color, "sign", "rs")


def swim():
	p = Page(W, H, COBALT)
	for i, color in enumerate((SKY, WHITE, SKY, WHITE, SKY, WHITE)):
		p.flat(wave(-20, W + 20, 560 + i * 62, 20, 300, 30, i * .25), color)
	p.figure("swimmer", 300, 700, 780, WHITE, COBALT)
	for i in range(4):
		p.flat(wave(-20, W + 20, 545 + i * 62, 20, 300, 33, i * .25), (SKY, WHITE, COBALT, SKY)[i])
	p.box(0, 770, W, H, COBALT)
	p.text("SWIM", 30, 235, 250, WHITE, fit=W - 60)
	_foot(p, "25 METERS. THREE LANES. NO WAITING.", SKY)
	return p


def night():
	p = Page(W, H, INK)
	for i, color in enumerate((COBALT, SKY, YELLOW)):
		p.disc(W / 2, 470, 285 - i * 45, color)
	p.disc(W / 2, 470, 150, WHITE)
	for i in range(18):
		x, y = random.Random(i).uniform(30, W - 30), random.Random(i + 90).uniform(30, 760)
		if math.hypot(x - W / 2, y - 470) > 310 and y > 200:
			p.disc(x, y, 4, WHITE)
	p.shapes([[INK if c in (WHITE, GREEN, COBALT, ORANGE) and False else c, s] for c, s in badge()[3:]], W / 2 + 10, 480, 190)
	p.text("Night Hours", 36, 145, 118, WHITE, fit=W - 72)
	p.text("The lights are on. The water is warm.\nThere is always somebody at the desk.*", 40, 820, 32, SKY, "sign")
	_foot(p, "*NEARLY ALWAYS", YELLOW)
	return p


def mile():
	p = Page(W, H, WHITE)
	n = 0
	for row in range(8): # Sixty-four lengths. The last is only an outline.
		for column in range(8):
			n += 1
			x, y = 42 + column * 74, 285 + row * 58
			p.box(x, y, 62, 36, (COBALT, SKY)[row % 2], 18)
			if n == 64:
				p.box(x + 5, y + 5, 52, 26, WHITE, 13)
	p.text("The Mile", 36, 165, 150, INK, fit=W - 72)
	p.text("64 LENGTHS. COUNT OUT LOUD.", 40, 230, 40, COBALT, "sign")
	p.wrap("Swim one, and your name goes on the wall. Sixty-three is a very good swim. It is not a mile.", 40, 805, W - 90, 30, INK)
	_foot(p, "ANY DAY", INK)
	return p


def gala():
	p = Page(W, H, YELLOW)
	for i, color in enumerate((GREEN, WHITE, ORANGE, WHITE, SKY, WHITE)):
		p.flat(band(0, 700, 560 - i * 75, 625 - i * 75, -90, 0), color)
	p.figure("tumbler", 410, 805, 440, INK)
	p.box(0, 800, W, 14, INK)
	p.text("Spring\nGala", 36, 150, 142, INK, gap=.92)
	p.text("APRIL 24, 1976\nTUMBLING, RINGS, TRAMPOLINE\nCAKE AFTERWARDS", 40, 850, 27, INK, "sign", gap=1.05)
	p.text("LEVEL 19", W - 40, 906, 27, INK, "sign", "rs")
	return p


def diving():
	p = Page(W, H, SKY)
	p.box(0, 690, W, H - 690, COBALT)
	for i in range(3):
		p.flat(wave(-20, W + 20, 700 + i * 55, 12, 240, 20, i * .3), WHITE if i == 0 else SKY)
	p.box(0, 250, 235, 26, WHITE)
	for i, color in enumerate((ORANGE, YELLOW, WHITE)):
		p.flat(band(235, 690, 300 - i * 34, 326 - i * 34, -92, -10), color)
	p.figure("diver", 400, 690, 420, INK, COBALT)
	p.box(0, 710, W, 24, COBALT)
	p.text("Diving\nExhibition", 36, 118, 104, INK, gap=.94, fit=W - 72)
	p.text("SEPTEMBER 9, 1977. THE FIRST THREE ROWS WILL GET WET.", 40, 880, 27, WHITE, "sign", fit=W - 80)
	return p


def falling():
	p = Page(W, H, ORANGE)
	for i in range(6):
		x, y, turn = 100 + i * 88, 330 + i * 86, -52 * i
		drawn = moved(figure("tumbler", (WHITE, INK)[i == 5]), 0, -.5) # Turned about the middle.
		p.shapes(moved(drawn, turn=turn), x, y, 135)
	p.box(0, 852, W, 10, WHITE)
	p.text("Falling,", 36, 150, 138, WHITE)
	p.text("for Beginners", 36, 222, 66, INK)
	p.wrap("Everybody can do it. Some do it well. Wednesdays at 7, on the mats. Bring socks.", 40, 740, 330, 30, WHITE)
	_foot(p, "WITH NADIA FENN", WHITE)
	return p


def around():
	p = Page(W, H, WHITE)
	cx, cy = W / 2, 520
	for i, color in enumerate((ORANGE, YELLOW, GREEN, SKY, COBALT)):
		r = 235 - i * 38
		wide, high = r, r + 60
		p.box(cx - wide - 30, cy - high - 10, 2 * wide + 60, 2 * high + 20, color, min(wide, high) + 30)
		p.box(cx - wide - 30 + 34, cy - high - 10 + 34, 2 * wide - 8, 2 * high - 48, WHITE, wide)
	p.figure("runner", cx, cy + 45, 130, INK)
	p.text("The Long", 36, 105, 100, INK)
	p.text("Way Round", 36, 190, 100, INK)
	p.text("132 METERS A LAP. RUN IT TWELVE TIMES AND YOU ARE", 40, 868, 26, INK, "sign", fit=W - 80)
	p.text("BACK WHERE YOU STARTED.", 40, 902, 26, ORANGE, "sign")
	return p


def league():
	p = Page(W, H, ORANGE)
	p.box(0, 0, W, 330, INK)
	p.disc(W * .72, 330, 215, WHITE)
	p.disc(W * .72, 330, 200, ORANGE)
	for shape in ([(W * .72 - 200, 322), (W * .72 + 200, 322), (W * .72 + 200, 338), (W * .72 - 200, 338)], [(W * .72 - 8, 130), (W * .72 + 8, 130), (W * .72 + 8, 530), (W * .72 - 8, 530)]):
		p.flat(shape, INK)
	for side in (0, 180):
		p.flat([(W * .72 + (290 if side else -290) + x * math.cos(math.radians(a)), 330 + x * math.sin(math.radians(a))) for x, angles in ((198, range(-48, 49, 4)), (182, range(48, -49, -4))) for a in [side + t for t in angles]], INK)
	p.figure("shooter", 190, 800, 480, WHITE, YELLOW)
	p.box(0, 800, W, 12, WHITE)
	p.text("Court League", 36, 105, 100, WHITE, fit=W - 72)
	p.text("TUESDAYS", W - 40, 640, 60, INK, "round", "rs")
	p.text("FIVE A SIDE, MORE OR LESS\nWINTER 1975", W - 40, 690, 28, WHITE, "sign", "rs")
	_foot(p, "ASK COACH MARROW", INK)
	return p


def steam():
	p = Page(W, H, GREEN)
	for i in range(7):
		line = moved([wave(0, 640, 0, 26, 220, 42, i * .13)], 0, 0, turn=90)[0]
		p.flat([(330 + i * 62 + x, 850 - y) for x, y in line], (WHITE, YELLOW, SKY)[i % 3])
	p.box(0, 700, W, H - 700, GREEN)
	p.figure("bather", 250, 805, 470, INK, GREEN)
	p.box(30, 723, 250, 28, WHITE)
	p.box(0, 800, W, 12, WHITE)
	p.text("Steam", 36, 165, 180, WHITE, fit=W - 72)
	p.text("SAY NOTHING. FEEL BETTER.", 40, 860, 34, WHITE, "sign")
	_foot(p, "THE BATHS, LEVEL 18", WHITE)
	return p


def quiet():
	p = Page(W, H, INK)
	for i, color in enumerate((ORANGE, WHITE, ORANGE, WHITE, ORANGE)):
		p.disc(W / 2, 480, 290 - i * 48, color)
	p.box(-8, 330, W + 16, 12, WHITE)
	p.box(-8, 420, W + 16, 12, WHITE)
	p.box(-8, 510, W + 16, 12, WHITE)
	p.figure("boxer", W / 2 - 10, 760, 520, INK, INK)
	p.text("The Quiet Round", 36, 118, 100, WHITE, fit=W - 72)
	p.text("KEHOE vs. THE HEAVY BAG", 40, 838, 44, YELLOW, "sign", fit=W - 80)
	_foot(p, "THIRTY YEARS. STILL A DRAW.", WHITE)
	return p


def climb():
	p = Page(W, H, SKY)
	for i, color in enumerate((WHITE, YELLOW, ORANGE, INK)):
		p.flat([(0, 940 - i * 130), (672, 520 - i * 130), (672, 585 - i * 130), (0, 1005 - i * 130)], color)
	p.figure("climber", 420, 790, 480, INK, ORANGE)
	p.text("Up", 36, 230, 270, WHITE)
	p.box(0, H - 78, W, 78, WHITE)
	_foot(p, "THE OTHER WAY TO LEVEL 20", INK)
	return p


def row():
	p = Page(W, H, YELLOW)
	for i in range(8):
		x = 70 + i * 76
		p.flat([(x, 340), (x + 16, 340), (x - 100, 800), (x - 116, 800)], INK)
		p.flat(moved([bar(0, 0, 0, 130, 40)], x + 6, 340 - 20, turn=166)[0], ORANGE if i % 2 else WHITE)
	for i in range(3):
		p.flat(wave(-20, W + 20, 740 + i * 44, 12, 200, 22, i * .3), (COBALT, WHITE, COBALT)[i])
	p.text("Row", 36, 160, 165, INK)
	p.text("THE RIVER IS\nTWENTY FLOORS DOWN.\nTHIS IS CLOSER.", W - 40, 62, 28, INK, "sign", "rs")
	_foot(p, "500 METERS, ANY TIME", INK)
	return p


def stand():
	p = Page(W, H, WHITE)
	for i, color in enumerate((GREEN, YELLOW, ORANGE)):
		p.flat(band(W / 2, 840, 330 - i * 60, 390 - i * 60, 180, 360), color)
	p.figure("tree", W / 2, 840, 520, INK)
	p.box(0, 838, W, 10, INK)
	p.text("Stand on\nOne Leg", 36, 105, 92, INK, gap=.95)
	p.text("THEN THE OTHER.", W - 40, 190, 30, ORANGE, "sign", "rs")
	_foot(p, "STUDIO, MONDAYS AT 6", INK)
	return p


def tenth():
	p = Page(W, H, INK)
	p.shapes(badge(), W / 2, 500, 285)
	p.text("LAPWING", W / 2, 150, 120, WHITE, anchor="ms", fit=W - 72)
	p.text("ATHLETIC CLUB", W / 2, 195, 38, SKY, "sign", "ms")
	p.text("OPEN SINCE 1974", W / 2, 860, 44, YELLOW, "round", "ms")
	p.text("THE BIRD IS STILL, TOO. IT IS JUST WAITING.", W / 2, 902, 25, WHITE, "sign", "ms")
	return p


def shower_first():
	p = Page(W, H, GREEN)
	p.disc(W / 2, 520, 280, WHITE)
	p.figure("shower", W / 2, 750, 440, INK, COBALT)
	p.text("Shower\nFirst", 36, 118, 112, WHITE, gap=.92)
	p.text("THE POOL THANKS YOU.\nSO DOES NADIA.", 40, 866, 30, WHITE, "sign")
	return p


def lift():
	p = Page(W, H, YELLOW)
	p.disc(120, 470, 250, INK)
	p.disc(120, 470, 200, YELLOW)
	p.disc(552, 470, 250, INK)
	p.disc(552, 470, 200, YELLOW)
	p.figure("lifter", W / 2, 800, 490, INK, ORANGE)
	p.box(0, 798, W, 12, INK)
	p.text("Put It Back", 36, 140, 120, INK, fit=W - 72)
	p.text("YOU PICKED IT UP. YOU KNOW WHAT IT WEIGHS.", 40, 858, 30, INK, "sign", fit=W - 80)
	_foot(p, "T. OKORO, WEIGHTS", INK)
	return p


def horse():
	p = Page(W, H, SKY)
	for i, color in enumerate((COBALT, WHITE, ORANGE, WHITE, YELLOW)):
		p.flat(stripe([(-20, 300 + i * 44), (430 - i * 44, 300 + i * 44), (430 - i * 44, 960)], 44, 170), color)
	p.figure("gymnast", 470, 830, 390, INK, WHITE)
	p.text("Rings", 36, 160, 160, WHITE)
	p.text("HOLD STILL. THAT IS THE WHOLE TRICK.", 40, 222, 32, INK, "sign")
	_foot(p, "THE HALL, LEVEL 19", INK)
	return p


def relay():
	p = Page(W, H, COBALT)
	for i, color in enumerate((ORANGE, YELLOW, WHITE, SKY)):
		p.box(0, 270 + i * 128, W, 116, color)
		p.figure("runner", 130 + i * 140, 375 + i * 128, 104, INK)
		p.text(str(i + 1), W - 40 if i < 3 else 60, 362 + i * 128, 100, INK, "round", "rs" if i < 3 else "ms")
	p.text("Midnight Relay", 36, 130, 104, WHITE, fit=W - 72)
	p.text("TEAMS OF FOUR. LAST YEAR A FIFTH RAN WITH EACH OF THEM.", 40, 205, 30, SKY, "sign", fit=W - 80)
	_foot(p, "NOVEMBER 3, 1978", WHITE)
	return p


POSTERS = [("swim", swim, "Swim"), ("night", night, "Night Hours"), ("mile", mile, "The Mile"), ("gala", gala, "Spring Gala"), ("diving", diving, "Diving Exhibition"), ("falling", falling, "Falling, for Beginners"),
	("around", around, "The Long Way Round"), ("league", league, "Court League"), ("steam", steam, "Steam"), ("quiet", quiet, "The Quiet Round"), ("climb", climb, "Up"), ("row", row, "Row"),
	("stand", stand, "Stand on One Leg"), ("club", tenth, "The lapwing"), ("shower", shower_first, "Shower First"), ("lift", lift, "Put It Back"), ("rings", horse, "Rings"), ("relay", relay, "Midnight Relay")]


# --- Photographs, 1008 by 740 dots with their white mounts and captions, .56 m wide. ---
PW, PH = 1008, 740


def _mount(photo: Image.Image, title: str, caption: str) -> Page:
	p = Page(PW, PH, "#f4f1e8")
	hole = (44, 40, PW - 44, PH - 124)
	size = ((hole[2] - hole[0]) * BIG, (hole[3] - hole[1]) * BIG)
	p.image.paste(ImageOps.fit(photo, size, Image.LANCZOS), (hole[0] * BIG, hole[1] * BIG))
	p.text(title, 46, PH - 74, 34, INK, fit=PW - 92)
	p.text(caption, 46, PH - 34, 28, "#4a5570", "sign", fit=PW - 92)
	return p


def _tone(photo: Image.Image, dark: str, light: str) -> Image.Image:
	"""Prints a gray picture in one ink on tinted paper, with a little grain."""
	gray = ImageOps.autocontrast(photo.convert("L"), cutoff=(1, 1))
	noise = Image.effect_noise(gray.size, 22).convert("L")
	return ImageOps.colorize(ImageChops.add(gray, noise, 1, -128), dark, light)


# Library of Congress, Prints and Photographs, Bain News Service. All made before 1921.
VINTAGE = {
	# name: (LOC item, negative, crop left, top, right, bottom as shares, dark, light, title, caption)
	"high_dive": (2014694141, "14100/14169", .03, .10, .93, .93, INK, "#eaf1f5", "High dive, 1913", "F. A. Mullen, off the tower. Nobody has said how it ended."),
	"hurdles": (2014689659, "09600/09674", .02, .12, .97, .80, "#4a1a0c", "#fbe9dc", "120-yard hurdles, 1911", "J. J. Eller, in front, where he stayed."),
	"vault": (2014682154, "02100/02159", .05, .13, .95, .92, INK, "#f6ecc9", "Pole vault, Brooklyn, 1908", "G. Dukes, a good way up. The hats are watching."),
	"rowers": (2014690021, "10000/10037", .05, .155, .95, .94, "#102a5c", "#e6eff8", "Rowing machines, about 1912", "The Columbia squad, going nowhere, quickly."),
	"fencers": (2014681329, "01300/01334", .02, .03, .98, .86, "#173b27", "#edf4e6", "Fencing lesson, 1908", "It is hard to say who is winning. It usually is."),
	"high_jump": (2014702703, "22700/22753", .05, .19, .94, .93, "#4a1a0c", "#fbeed8", "High jump, about 1916", "G. A. Pelletier, over."),
	"regatta": (2014699712, "19700/19781", .05, .12, .92, .95, "#102a5c", "#e9f2f4", "Women's races, Sheepshead Bay, about 1914", "The swimmers are in there somewhere."),
}


def vintage(name: str) -> Page:
	item, negative, x0, y0, x1, y1, dark, light, title, caption = VINTAGE[name]
	saved = CACHE / f"{name}.jpg"
	if not saved.exists():
		CACHE.mkdir(parents=True, exist_ok=True)
		url = f"https://cdn.loc.gov/service/pnp/ggbain/{negative}v.jpg"
		saved.write_bytes(urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=60).read())
	photo = Image.open(saved).convert("L")
	photo = photo.crop((round(x0 * photo.width), round(y0 * photo.height), round(x1 * photo.width), round(y1 * photo.height)))
	return _mount(_tone(photo, dark, light), title, caption)


SKINS = (70, 95, 120, 60, 105, 82, 130, 74)


def _person(pen: ImageDraw.ImageDraw, x: float, y: float, tall: float, shirt: int, skin: int, hair: int, arms: str = "down", cap: int = -1, seated: bool = False, shoes: bool = True, legs: bool = True) -> None:
	"""One member of a team, standing on (x, y), as a printed photograph has them: soft, front on, faceless."""
	u = tall / 100.0
	def oval(cx, cy, rx, ry, tone): pen.ellipse((x + (cx - rx) * u, y - (cy + ry) * u, x + (cx + rx) * u, y - (cy - ry) * u), fill=tone)
	def block(points, tone): pen.polygon([(x + a * u, y - b * u) for a, b in points], fill=tone)
	def line(points, wide, tone):
		for a, b in zip(points, points[1:]):
			pen.polygon([(x + px * u, y - py * u) for px, py in bar(*a, *b, wide)], fill=tone)
	hip = 30 if seated else 46
	if legs:
		if seated:
			for s in (-1, 1):
				line([(s * 5, hip), (s * 9, 27), (s * 7, 4)], 8, skin)
		else:
			for s in (-1, 1):
				line([(s * 5, hip), (s * 5.5, 5)], 8.5, skin)
		if shoes:
			for s in (-1, 1):
				oval(s * (8 if seated else 6.5), 2, 5.5, 3, 225)
	top = hip + 35
	block([(-11, hip - 8), (11, hip - 8), (10, hip + 6), (-10, hip + 6)], shirt - 30 if shirt > 60 else shirt + 30) # Shorts.
	block([(-9.5, hip + 2), (9.5, hip + 2), (13, top - 3), (6, top), (-6, top), (-13, top - 3)], shirt)
	for s in (-1, 1):
		if arms == "down": line([(s * 13, top - 4), (s * 16, hip + 14), (s * 14, hip - 1)], 6, skin)
		elif arms == "crossed": line([(s * 13, top - 4), (s * 16, hip + 18), (-s * 5, hip + 21)], 6, skin)
		elif arms == "behind": line([(s * 13, top - 4), (s * 18, hip + 14), (s * 10, hip + 6)], 6, skin)
		else: line([(s * 13, top - 4), (s * 25, top - 2), (s * 31, top - 5)], 6, skin)
	line([(0, top - 2), (0, top + 4)], 7, skin)
	oval(0, top + 11, 7, 9, skin)
	if cap >= 0:
		pen.pieslice((x - 7.8 * u, y - (top + 21.5) * u, x + 7.8 * u, y - (top + 5) * u), 180, 360, fill=cap)
	else:
		pen.pieslice((x - 7.6 * u, y - (top + 21) * u, x + 7.6 * u, y - (top + 4) * u), 175, 365, fill=hair)


def _studio(floor: int = 95, wall: int = 175) -> tuple[Image.Image, ImageDraw.ImageDraw]:
	photo = Image.new("L", (1840, 1152), wall)
	pen = ImageDraw.Draw(photo)
	pen.rectangle((0, 930, 1840, 1152), fill=floor)
	return photo, pen


def _develop(photo: Image.Image, dark: str, light: str) -> Image.Image:
	"""Lens blur, dark corners and grain, so drawn people look photographed from a way off."""
	photo = photo.filter(ImageFilter.GaussianBlur(4))
	shade = Image.new("L", photo.size, 0)
	ImageDraw.Draw(shade).ellipse((-260, -260, 2100, 1412), fill=255)
	shade = shade.filter(ImageFilter.GaussianBlur(170))
	photo = Image.composite(photo, photo.point(lambda v: v * .55), shade)
	return _tone(photo, dark, light)


def team_court() -> Page:
	"""Seven people and eight pairs of shoes."""
	photo, pen = _studio(120, 165)
	for y in (930,): pen.line((0, y, 1840, y), fill=70, width=8)
	for i in range(4):
		_person(pen, 480 + i * 290, 925, 700, 60, SKINS[i], 25 + i * 9, "behind")
	for i in range(3):
		_person(pen, 335 + i * 390 , 1080, 690, 205, SKINS[i + 4], 30, "down", seated=True)
	for s in (-1, 1): # The eighth pair, side by side, facing the camera.
		pen.ellipse((1500 + s * 45 - 38, 1040, 1500 + s * 45 + 38, 1084), fill=225)
	pen.ellipse((675, 955, 785, 1065), fill=110)
	return _mount(_develop(photo, "#4a1a0c", "#fbeadb"), "Court League champions, 1975", "Bellamy, Ruiz, Stone, Adeyemi. Front: Park, Coach Marrow, Lund. Shoes: eight pair.")


def team_swim() -> Page:
	"""A row with a gap in it that everybody makes room for, and half a white cap leaving the picture."""
	photo, pen = _studio(150, 165)
	for x in range(0, 1840, 92): pen.line((x, 0, x, 930), fill=182, width=3)
	for y in range(0, 930, 92): pen.line((0, y, 1840, y), fill=182, width=3)
	pen.rectangle((0, 1060, 1840, 1152), fill=90)
	spots = [230, 480, 730, 1230, 1480] # Nobody at 980.
	for i, x in enumerate(spots):
		_person(pen, x, 1035, 760, 45, (95, 70, 115, 82, 105)[i], 40, "wide" if i in (2, 3) else "behind", cap=70, shoes=False)
	_person(pen, 1862, 1035, 750, 200, 120, 40, "down", cap=250, shoes=False)
	return _mount(_develop(photo, "#102a5c", "#e6eff8"), "The Thursday Milers, 1976", "Six members. Mrs. Aldous asks us to say that there were six.")


def team_relay() -> Page:
	"""Four runners. Five batons."""
	photo, pen = _studio(105, 190)
	for i in range(3): pen.line((0, 960 + i * 60, 1840, 960 + i * 60), fill=200, width=8)
	for i in range(4):
		_person(pen, 330 + i * 300, 1060, 780, (60, 210)[i % 2], SKINS[i * 2 % 8], 35, "crossed")
		pen.polygon([(330 + i * 300 + a, b) for a, b in ((-70, 640), (-50, 600), (90, 690), (70, 730))], fill=235)
	pen.polygon([(1515, 1048), (1660, 1048), (1660, 1072), (1515, 1072)], fill=235)
	return _mount(_develop(photo, "#3b2c05", "#fbf0cf"), "Midnight Relay, 1978", "Time: 1:58.0, which cannot be right. We ran it four times and it was.")


def staff() -> Page:
	photo, pen = _studio(100, 200)
	pen.ellipse((1310, 90, 1690, 470), fill=70)
	pen.ellipse((1335, 115, 1665, 445), fill=160)
	for i, (shirt, arms) in enumerate(((205, "down"), (60, "crossed"), (215, "behind"), (90, "crossed"), (150, "behind"), (45, "down"))):
		_person(pen, 230 + i * 270, 1060, (730, 790, 720, 770, 745, 700)[i], shirt, SKINS[(i * 5 + 2) % 8], (30, 40, 25, 150, 28, 200)[i], arms)
	return _mount(_develop(photo, INK, "#eef0ee"), "The staff, opening night, 1974", "Bell, Marrow, Fenn, Kehoe, Okoro, Abel. Taken by: we thought you had the camera.")


def falling_class() -> Page:
	photo, pen = _studio(140, 185)
	pen.rectangle((0, 900, 1840, 1152), fill=80)
	_person(pen, 300, 1050, 760, 215, SKINS[2], 25, "crossed")
	for i in range(4): # Everyone else is on the mat already.
		x = 640 + i * 290
		lying = Image.new("L", (900, 900), 0)
		mask = Image.new("L", (900, 900), 0)
		_person(ImageDraw.Draw(lying), 450, 840, 620, (60, 205, 90, 170)[i], SKINS[i + 3], 35, ("wide", "down", "wide", "behind")[i])
		_person(ImageDraw.Draw(mask), 450, 840, 620, 255, 255, 255, ("wide", "down", "wide", "behind")[i])
		mask = mask.point(lambda v: 255 if v else 0)
		angle = (82, 100, 74, 95)[i]
		photo.paste(lying.rotate(angle), (x - 450, 560), mask.rotate(angle))
	return _mount(_develop(photo, "#0f2f4a", "#e8f3f8"), "Falling, for Beginners, 1977", "Nadia Fenn and the class of spring. All passed.")


PHOTOS = [("team_court", team_court), ("team_swim", team_swim), ("team_relay", team_relay), ("staff", staff), ("falling_class", falling_class)] + [(name, (lambda n: lambda: vintage(n))(name)) for name in VINTAGE]


# --- Signs, 420 dots to the meter. ---
PER = 420
COLORS = {"pool": COBALT, "court": ORANGE, "training": YELLOW, "baths": GREEN, "hall": SKY, "boxing": INK, "club": INK}
DARK_ON = (YELLOW, SKY) # Paints that need dark letters.


def ink_on(color: str) -> str:
	return INK if color in DARK_ON else WHITE


def lintel(words: str, icon: str, color: str) -> Page:
	"""A long plate with a pictogram on a white disc."""
	high = 143
	probe = Page(10, 10, color)
	long = probe.width(words, 74, "round")
	wide = round(high + 18 + long + 54)
	p = Page(wide, high, color)
	p.disc(high / 2, high / 2, high / 2 - 11, WHITE)
	_icon(p, icon, high / 2, high / 2, high - 50, ORANGE if color in (INK, COBALT) else color if color != YELLOW else ORANGE)
	p.text(words, high + 14, high / 2 + 27, 74, ink_on(color))
	return p


def _icon(p: Page, icon: str, x: float, y: float, size: float, accent: str, body: str = INK) -> None:
	drawn = figure(icon, body, accent)
	x0, y0, x1, y1 = bounds(drawn)
	scale = size / math.hypot(x1 - x0, y1 - y0) * 1.12
	p.shapes(drawn, x - (x0 + x1) / 2 * scale, y + (y0 + y1) / 2 * scale, scale)


def plate(words: str, icon: str, color: str) -> Page:
	"""For a door: a square with a pictogram and its name."""
	p = Page(118, 150, color)
	p.box(9, 9, 100, 100, WHITE, 14)
	_icon(p, icon, 59, 59, 84, ORANGE if color == INK else color)
	p.text(words, 59, 137, 23, ink_on(color), "sign", "ms", fit=106)
	return p


def bird() -> Page:
	p = Page(168, 168, INK)
	p.shapes(badge(True), 84, 84, 84)
	return p


ROWS = {
	20: ("Running Track", [("training", "runner", "Running track"), ("training", "wheel", "Bicycles and treadmills"), ("hall", "climber", "Top of the climbing wall")]),
	19: ("Court and Pool", [("pool", "swimmer", "Pool"), ("court", "shooter", "Basketball court"), ("training", "lifter", "Weights"), ("hall", "gymnast", "Gymnastics and climbing")]),
	18: ("Front Desk", [("club", "bell", "Front desk"), ("baths", "key", "Lockers and showers"), ("baths", "bather", "Sauna and steam"), ("boxing", "boxer", "Boxing"), ("boxing", "yoga", "Studio"), ("pool", "porthole", "Underwater gallery")]),
}


def directory(here: int) -> Page:
	p = Page(300, 492, INK)
	p.shapes(badge(True), 40, 42, 26)
	p.text("LAPWING", 76, 54, 34, WHITE)
	y = 84.0
	for level in (20, 19, 18):
		title, rooms = ROWS[level]
		high = 27 + 22 * len(rooms)
		if level == here:
			p.box(10, y - 4, 280, high + 6, "#2c4170", 10)
		p.text(str(level), 20, y + 30, 40, WHITE if level != here else YELLOW)
		if level == here:
			p.text("YOU ARE HERE", 280, y + 17, 14, YELLOW, "sign", "rs")
		p.text(title, 82, y + 17, 17, WHITE, "sign")
		for i, (part, icon, name) in enumerate(rooms):
			cy = y + 33 + i * 22
			color = COLORS[part]
			p.disc(92, cy, 9.6, color if color != INK else ORANGE)
			p.disc(92, cy, 4.5, WHITE)
			p.text(name, 110, cy + 6, 18, WHITE, "sign_light")
		y += high + 10
	return p


RULES = {
	"pool": (COBALT, "swimmer", "Pool", ["Shower first.", "Walk. The deck is wet and so are you.", "Dive at the deep end only: 3.6\u00a0m.", "Shallow end: 1.2\u00a0m.", "Keep right. Pass on the left.", "Lengths are counted from the wall, not from memory."]),
	"court": (ORANGE, "shooter", "Court", ["Court shoes only.", "Call your own fouls.", "Losers fetch the balls. So do winners.", "The buzzer is not a toy. Coach Marrow can hear it."]),
	"weights": (YELLOW, "lifter", "Weights", ["Put it back.", "Wipe it down.", "Lift with a friend.", "If you have no friend, lift less."]),
	"track": (YELLOW, "runner", "Track", ["Run counterclockwise.", "Walkers, inside lane.", "One lap is 132 meters.", "Twelve laps are nearly a mile. So are eleven, to some."]),
	"studio": (INK, "yoga", "Studio", ["Shoes off, please.", "Fold your mat as you found it.", "The mirror is reversed. You are fine."]),
	"boxing": (INK, "boxer", "Boxing", ["Wrap your hands.", "Gloves go back on their hooks.", "The bell decides.", "Never hit anything that apologizes."]),
	"hall": (SKY, "tumbler", "Hall", ["Chalk stays in the bowl.", "One at a time on the trampoline.", "Land on the mat. The mat is there for that."]),
	"baths": (GREEN, "bather", "Baths", ["Ten minutes, then cool down.", "Sit on a towel.", "Close the door. Everyone will thank you.", "Quiet voices."]),
	"gallery": (COBALT, "porthole", "Underwater\nGallery", ["Please do not tap the glass.", "The swimmers can hear it.", "Lights stay low so you can see out."]),
}


def rules(part: str) -> Page:
	color, icon, title, lines = RULES[part]
	strong = color if color not in (YELLOW, SKY) else ORANGE if color == YELLOW else COBALT
	p = Page(210, 294, WHITE)
	p.box(0, 0, 210, 74, color)
	p.disc(38, 37, 28, WHITE)
	_icon(p, icon, 38, 37, 44, strong if color != INK else ORANGE)
	p.text(title, 76, 35 if "\n" in title else 47, 34, ink_on(color), fit=122, gap=.95)
	y = 104.0
	size = {6: 16.5, 4: 21}.get(len(lines), 23)
	for i, line in enumerate(lines):
		p.text(str(i + 1), 13, y, size, strong)
		y = p.wrap(line, 34, y, 168, size, INK, "sign", 1.08) + 5
	return p


def exit_sign() -> Page:
	p = Page(190, 84, GREEN)
	p.shapes(moved(figure("runner", WHITE), scale=1), 46, 74, 66)
	p.text("EXIT", 82, 59, 46, WHITE, fit=96)
	return p


def depth(meters: str) -> Page:
	p = Page(84, 84, COBALT)
	p.text(meters, 42, 46, 36, WHITE, anchor="ms")
	p.flat(wave(10, 74, 60, 4, 26, 6), SKY)
	p.flat(wave(10, 74, 71, 4, 26, 6, .3), SKY)
	return p


LINTELS = [
	("pool", "Pool", "swimmer", COBALT), ("court", "Court", "shooter", ORANGE), ("weights", "Weights", "lifter", YELLOW), ("track", "Running track", "runner", YELLOW),
	("lockers", "Lockers", "key", GREEN), ("baths", "Baths", "bather", GREEN), ("hall", "Gymnastics", "gymnast", SKY), ("climbing", "Climbing", "climber", SKY),
	("boxing", "Boxing", "boxer", INK), ("studio", "Studio", "yoga", INK), ("gallery", "Underwater gallery", "porthole", COBALT), ("lobby", "Front desk", "bell", INK),
	("stairs", "Stairs", "stairs", ORANGE),	("stairs_up", "Up to 19", "stairs", ORANGE), ("stairs_track", "Up to 20", "stairs", YELLOW), ("stairs_down", "Down to 18", "stairs", INK), ("stairs_back", "Down to 19", "stairs", ORANGE),
	("studio_boxing", "Studio and boxing", "yoga", INK),
]
PLATES = [("plate_pump", "PUMP ROOM", "wheel", COBALT), ("plate_staff", "STAFF", "key", INK), ("plate_boxing", "BOXING", "boxer", INK), ("plate_studio", "STUDIO", "yoga", INK),
	("plate_service", "SERVICE", "wheel", INK), ("plate_baths", "BATHS", "bather", GREEN), ("plate_gallery", "GALLERY", "porthole", COBALT), ("plate_shower", "SHOWERS", "shower", GREEN)]


def signs() -> list[tuple[str, float, Page]]:
	"""Name, how much finer than PER it is printed, and the drawing."""
	made = [("lintel_" + name, 1.0, lintel(words, icon, color)) for name, words, icon, color in LINTELS]
	made += [("directory_%d" % level, 1.8, directory(level)) for level in (18, 19, 20)]
	made += [("rules_" + part, 1.8, rules(part)) for part in RULES]
	made += [(name, 1.4, plate(words, icon, color)) for name, words, icon, color in PLATES]
	return made + [("badge", 1.5, bird()), ("exit", 1.0, exit_sign()), ("depth_1_2", 1.0, depth("1.2")), ("depth_3_6", 1.0, depth("3.6"))]


# --- Sheets. ---
CHIPS = [CHROME, INK, WHITE, COBALT, ORANGE, YELLOW, GREEN, SKY, BLACK, STEEL] # Plain squares for frames and edges.
GAP = 8 # Between prints, so far-off copies do not mix.


def sheet(name: str, prints: list[tuple[str, Image.Image]], wide: int, per_meter: dict[str, float], table: dict) -> None:
	prints = sorted(prints, key=lambda item: -item[1].height)
	places, x, y, row = [], GAP, GAP, 0
	for key, image in prints:
		if x + image.width + GAP > wide:
			x, y, row = GAP, y + row + GAP * 2, 0
		places.append((key, image, x, y))
		x += image.width + GAP * 2
		row = max(row, image.height)
	high = (y + row + GAP + 48 + 3) // 4 * 4
	whole = Image.new("RGB", (wide, high), WHITE)
	for key, image, px, py in places: # Edges are smeared outward for the same reason.
		whole.paste(image.resize((image.width + GAP * 2, image.height + GAP * 2)), (px - GAP, py - GAP))
		whole.paste(image, (px, py))
		table[key] = {"sheet": name, "at": [round(v, 6) for v in (px / wide, py / high, image.width / wide, image.height / high)], "size": [round(image.width / per_meter[key], 4), round(image.height / per_meter[key], 4)]}
	pen = ImageDraw.Draw(whole)
	for i, color in enumerate(CHIPS):
		pen.rectangle((i * 40, high - 40, i * 40 + 39, high), fill=color)
	whole.save(OUT / f"{name}.webp", quality=90, method=6)
	table["#" + name] = {"chips": {color: [round((i * 40 + 20) / wide, 6), round((high - 20) / high, 6)] for i, color in enumerate(CHIPS)}}
	print(name, whole.size, round((OUT / f"{name}.webp").stat().st_size / 1e6, 2), "MB")


def mosaic() -> None:
	"""The badge for the bottom of the pool, in glazed tiles 2.6 m across."""
	tiles, dots = 100, 20
	p = Page(tiles * 4, tiles * 4, SKY)
	p.shapes(badge(), tiles * 2, tiles * 2, tiles * 2)
	small = p.done().resize((tiles, tiles), Image.BOX)
	paints = [tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in (WHITE, INK, COBALT, SKY, ORANGE, YELLOW, GREEN)]
	dice = random.Random(64)
	image = Image.new("RGB", (tiles * dots, tiles * dots), "#cfd6d4")
	pen = ImageDraw.Draw(image)
	for y in range(tiles):
		for x in range(tiles):
			seen = small.getpixel((x, y))
			color = min(paints, key=lambda c: sum((a - b) ** 2 for a, b in zip(c, seen)))
			light = dice.uniform(.9, 1.08)
			pen.rounded_rectangle((x * dots + 1, y * dots + 1, x * dots + dots - 2, y * dots + dots - 2), 2, fill=tuple(min(255, round(v * light)) for v in color))
	image.save(OUT / "mosaic.webp", quality=88, method=6)


if __name__ == "__main__":
	OUT.mkdir(parents=True, exist_ok=True)
	random.seed(1974)
	table: dict = {}
	posters = [(key, draw().done()) for key, draw, _ in POSTERS]
	sheet("posters", posters, 4096, {key: W / .60 for key, _ in posters}, table)
	for key, _, title in POSTERS:
		table[key]["title"] = title
	photos = [(key, draw().done()) for key, draw in PHOTOS]
	sheet("photos", photos, 4096, {key: PW / .56 for key, _ in photos}, table)
	all_signs = signs()
	drawn = [(key, page.done(times)) for key, times, page in all_signs]
	sheet("signs", drawn, 2048, {key: PER * times for key, times, _ in all_signs}, table)
	mosaic()
	lines = [f"  {json.dumps(key)}: {json.dumps(value)}" for key, value in sorted(table.items())]
	(ROOT / "data/gym/graphics.json").write_text("{\n" + ",\n".join(lines) + "\n}\n")
