#!/usr/bin/env python3
"""Draws the Merrow House's own printed papers: notices, a mourning card, a fire mark and
a map of the block. tools/assets/haunted_prints.py [NAME ...]

They go beside the museum pictures in art/pictures/haunted/ and data/haunted_pictures.json,
and hang the same way. Every word and design is ours.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from haunted_pictures import FOLDER, ROOT, label, record

INK, RED = "#1d1712", "#7a2018"
dice = np.random.default_rng(1871)


def font(name, size):
	return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def paper(w, h, tone=(222, 200, 160), stain=0.5):
	"""Old rag paper: mottled, darker toward its edges, with a few spots."""
	cloud = np.zeros((h, w))
	for cells, loud in ((4, 0.5), (13, 0.3), (60, 0.2), (220, 0.12)):
		small = Image.fromarray((dice.random((cells * h // w + 2, cells)) * 255).astype("u1"))
		cloud += np.asarray(small.resize((w, h), Image.BICUBIC)) / 255 * loud
	y, x = np.mgrid[0:h, 0:w]
	edge = np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) / min(w, h)
	shade = 1 - 0.2 * stain * (cloud - 0.5) - 0.34 * stain * np.exp(-edge * 16) + dice.normal(0, 0.012, (h, w))
	sheet = np.clip(np.array(tone)[None, None] * shade[..., None] ** np.array([1, 1.15, 1.45]), 0, 255)
	made = Image.fromarray(sheet.astype("u1"))
	spots = Image.new("L", (w, h))
	draw = ImageDraw.Draw(spots)
	for _ in range(int(46 * stain)):
		cx, cy, r = dice.random() * w, dice.random() * h, dice.random() ** 3 * w * 0.012 + 1
		draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill=int(30 + dice.random() * 50))
	made.paste((120, 80, 40), mask=spots.filter(ImageFilter.GaussianBlur(1.2)))
	return made


def press(sheet, ink):
	"""Lays ink on paper the way a worn press does: not quite solid."""
	worn = Image.fromarray((np.clip(dice.normal(0.92, 0.07, (ink.height // 2, ink.width // 2)), 0, 1) * 255).astype("u1")).resize(ink.size, Image.BILINEAR)
	alpha = ImageChops.multiply(ink.getchannel("A"), worn)
	sheet.paste(ink.convert("RGB"), mask=alpha)
	return sheet


class Page:
	"""A sheet to set lines of type on, one below the other."""

	def __init__(self, w, h, **look):
		self.w, self.h, self.look = w, h, look
		self.ink = Image.new("RGBA", (w, h), (29, 23, 18, 0))
		self.draw = ImageDraw.Draw(self.ink)
		self.y = 0

	def line(self, text, name="serif", size=30, gap=8, color=INK, track=0, fit=0.0):
		"""One centered line. `fit` sets it as wide as that share of the page."""
		face = font(name, size)
		if fit:
			size = int(size * self.w * fit / max(face.getlength(text) + track * (len(text) - 1), 1))
			face = font(name, size)
		wide = face.getlength(text) + track * (len(text) - 1)
		x = (self.w - wide) / 2
		if track:
			for letter in text:
				self.draw.text((x, self.y), letter, font=face, fill=color)
				x += face.getlength(letter) + track
		else:
			self.draw.text((x, self.y), text, font=face, fill=color)
		box = face.getbbox(text)
		self.y += box[3] + gap
		return self

	def skip(self, gap):
		self.y += gap
		return self

	def rule(self, share=0.6, gap=16, thick=2, diamond=True):
		w = self.w * share / 2
		y, m = self.y + gap / 2, self.w / 2
		self.draw.line((m - w, y, m + w, y), fill=INK, width=thick)
		if diamond:
			self.draw.polygon([(m - 16, y), (m, y - 6), (m + 16, y), (m, y + 6)], fill=INK)
		self.y += gap + thick
		return self

	def border(self, inset=22, thick=6, inner=3, corners=True):
		d, w, h = self.draw, self.w, self.h
		d.rectangle((inset, inset, w - inset, h - inset), outline=INK, width=thick)
		e = inset + thick + 7
		d.rectangle((e, e, w - e, h - e), outline=INK, width=inner)
		if corners:
			for x in (e, w - e):
				for y in (e, h - e):
					d.regular_polygon((x, y, 17), 4, 45, fill=INK)
					d.regular_polygon((x, y, 9), 4, 0, fill="#d9c39a")
		return self

	def moth(self, x, y, s, lily=True, color=INK):
		"""The house's emblem: a moth over a lily."""
		d = self.draw
		def wing(side, points, holes):
			d.polygon([(x + side * a * s, y + b * s) for a, b in points], fill=color)
			for a, b, r in holes:
				for k, tone in ((r, "#d9c39a"), (r * 0.5, color)):
					d.ellipse((x + side * a * s - k * s, y + b * s - k * s, x + side * a * s + k * s, y + b * s + k * s), fill=tone)
		curve = lambda *p: bezier(p)
		for side in (-1, 1):
			wing(side, curve((0.03, -0.14), (0.35, -0.62), (0.9, -0.62), (1.05, -0.5)) + curve((1.05, -0.5), (0.95, -0.2), (0.7, 0.02), (0.05, 0.08)), [(0.62, -0.34, 0.1)])
			wing(side, curve((0.04, 0.02), (0.5, 0.0), (0.75, 0.2), (0.62, 0.46)) + curve((0.62, 0.46), (0.42, 0.55), (0.18, 0.42), (0.03, 0.2)), [(0.42, 0.26, 0.065)])
			d.line([(x + side * a * s, y + b * s) for a, b in curve((0.02, -0.2), (0.08, -0.45), (0.2, -0.55), (0.34, -0.62))], fill=color, width=max(1, int(s * 0.025)))
			for i in range(5): # Veins
				a = 0.3 + i * 0.16
				d.line((x + side * 0.08 * s, y - 0.06 * s, x + side * a * s, y + (-0.52 + i * 0.09) * s), fill="#d9c39a", width=max(1, int(s * 0.012)))
		d.ellipse((x - 0.055 * s, y - 0.24 * s, x + 0.055 * s, y - 0.12 * s), fill=color)
		d.ellipse((x - 0.07 * s, y - 0.16 * s, x + 0.07 * s, y + 0.12 * s), fill=color)
		d.ellipse((x - 0.05 * s, y + 0.02 * s, x + 0.05 * s, y + 0.44 * s), fill=color)
		if lily:
			top = y + 0.62 * s
			for a in (-0.62, -0.3, 0, 0.3, 0.62):
				tip = (x + a * 0.95 * s, top + (0.06 + a * a * 0.45) * s)
				foot = (x, top + 0.72 * s)
				side = (0.1 - abs(a) * 0.05) * s
				d.polygon(bezier((foot, (x + a * 0.3 * s - side, top + 0.45 * s), (tip[0] - side, tip[1] + 0.2 * s), tip)) + bezier((tip, (tip[0] + side, tip[1] + 0.2 * s), (x + a * 0.3 * s + side, top + 0.45 * s), foot)), fill="#d9c39a", outline=color, width=max(1, int(s * 0.022)))
			d.line(bezier(((x, top + 0.7 * s), (x + 0.03 * s, top + 0.95 * s), (x - 0.03 * s, top + 1.1 * s), (x, top + 1.3 * s))), fill=color, width=max(2, int(s * 0.04)))
			for side in (-1, 1):
				d.polygon(bezier(((x, top + 1.2 * s), (x + side * 0.1 * s, top + 0.9 * s), (x + side * 0.45 * s, top + 0.8 * s), (x + side * 0.55 * s, top + 0.85 * s))) + bezier(((x + side * 0.55 * s, top + 0.85 * s), (x + side * 0.4 * s, top + 1.0 * s), (x + side * 0.15 * s, top + 1.1 * s), (x, top + 1.24 * s))), fill=color)

	def hand(self, x, y, s, side=1): # A printer's fist.
		d = self.draw
		d.rounded_rectangle((x - s * 0.5, y - s * 0.28, x + s * 0.25, y + s * 0.34), s * 0.12, fill=INK)
		at = (x, x + s * 0.95) if side > 0 else (x - s * 1.2, x)
		d.rounded_rectangle((at[0], y - s * 0.28, at[1], y - s * 0.08), s * 0.1, fill=INK)

	def done(self):
		sheet = press(paper(self.w, self.h, **self.look), self.ink.filter(ImageFilter.GaussianBlur(0.5)))
		return sheet


def bezier(p, n=16):
	return [tuple(sum(math.comb(3, i) * (1 - t) ** (3 - i) * t ** i * p[i][k] for i in range(4)) for k in (0, 1)) for t in (j / n for j in range(n + 1))]


# --- The papers


def notice():
	"""Merrow & Daughter's notice in a window, 1889|Merrow & Daughter|1889"""
	p = Page(620, 860).border()
	p.moth(310, 128, 92, False)
	p.y = 196
	p.line("MERROW & DAUGHTER", "serif_bold", 60, 4, fit=0.8).line("UNDERTAKERS", "deco", 60, 10, track=8)
	p.rule().line("Funerals furnished at all hours", "serif", 34, 4).line("with Punctuality and Tact.", "serif", 34, 12)
	p.line("Hearse, Six Black Horses", "serif_bold", 36, 2).line("(or Four, with Feeling)", "serif", 28, 14)
	p.rule(0.3).line("MOURNERS SUPPLIED", "deco", 38, 2).line("by the hour. Weeping extra.", "serif", 30, 16)
	p.line("ICE  ·  CREPE  ·  GLOVES  ·  PLUMES", "serif_bold", 28, 14, fit=0.74)
	p.rule(0.6).line("The family lives upstairs.", "script", 46, 2).line("You will not disturb us.", "script", 46, 0)
	return p.done()


def prices():
	"""A price list from the showroom, 1894|Merrow & Daughter|1894"""
	p = Page(600, 860, tone=(226, 208, 172)).border(24, 3, 1, False)
	p.y = 60
	p.line("THE MERROW", "deco", 44, 2, track=6).line("PRICE LIST", "serif_bold", 50, 8, track=4).rule()
	face, small = font("serif_bold", 30), font("serif", 23)
	for name, note, price in (("The Economy", "Pine. Six handles, one of them real.", "$9"), ("The Respectable", "Oak stain, brass plate, level lid.", "$24"),
			("The Regret", "Walnut. For those who meant to visit.", "$48"), ("The Philanthropist", "Mahogany, with room for the plans.", "$110"),
			("The Traveler", "Two latches. Both inside.", "$130"), ("The Second Opinion", "Bell, cord and speaking tube.", "$165")):
		p.draw.text((62, p.y), name, font=face, fill=INK)
		p.draw.text((540 - face.getlength(price), p.y), price, font=face, fill=INK)
		x = 72 + face.getlength(name)
		while x < 528 - face.getlength(price):
			p.draw.ellipse((x, p.y + 27, x + 2, p.y + 29), fill=INK)
			x += 9
		p.draw.text((78, p.y + 36), note, font=small, fill=INK)
		p.y += 86
	p.rule(0.5, 20).line("Satisfaction assumed.", "script", 42, 2).line("No returns since 1883.", "serif", 26)
	return p.done()


def card():
	"""A mourning card for Philippa Merrow, 1897|Merrow & Daughter|1897"""
	p = Page(520, 720, tone=(233, 224, 204), stain=0.35)
	d = p.draw
	d.rectangle((0, 0, 520, 720), outline=INK, width=44)
	d.rectangle((54, 54, 466, 666), outline=INK, width=2)
	p.moth(260, 150, 84)
	p.y = 296
	p.line("In Memory of", "script", 44, 6).line("PHILIPPA MERROW", "serif_bold", 40, 2, fit=0.68).line("called Pip", "script", 36, 12)
	p.rule(0.3).line("1889 – 1897", "serif", 32, 18)
	for words in ("She counted to one hundred", "and said that she was ready.", "We are still looking."):
		p.line(words, "serif", 27, 5)
	return p.done()


def seance():
	"""Broadside for a séance, 1893|Unknown printer|1893"""
	p = Page(600, 772, tone=(224, 192, 140), stain=0.8).border(20, 8, 2)
	p.y = 56
	p.line("ONE NIGHT ONLY", "serif_bold", 40, 2, track=4).line("(unless asked to stay)", "serif", 26, 8)
	p.line("MADAME ORVANE", "deco", 70, 2, RED, fit=0.82).line("OF NO FIXED CENTURY", "serif_bold", 30, 8, fit=0.62).rule()
	p.line("will converse with", "serif", 32, 2).line("THE DEPARTED", "serif_bold", 70, 4, fit=0.8).line("in the Parlor of the Merrow House", "serif", 30, 12, fit=0.74)
	d, m, y = p.draw, 300, p.y + 62
	d.ellipse((m - 150, y - 34, m + 150, y + 50), fill=INK)
	d.ellipse((m - 140, y - 28, m + 140, y + 40), outline="#d9b880", width=2)
	for i in range(6): # Hands on a table.
		a = math.pi * (i + 0.5) / 3
		x, z = m + math.cos(a) * 108, y + 6 + math.sin(a) * 24
		for f in range(-2, 3):
			b = a + math.pi + f * 0.3
			d.line((x, z, x + math.cos(b) * 24, z + math.sin(b) * 12), fill="#d9b880", width=4)
	d.line((m, y - 10, m, y - 46), fill="#d9b880", width=7)
	d.ellipse((m - 7, y - 72, m + 7, y - 44), fill=RED)
	p.y = y + 66
	for text, name, size in (("RAPS!  BELLS!  VOICES!", "serif_bold", 44), ("A Cold Hand, by arrangement", "serif", 30), ("Skeptics are seated near the door.", "serif", 27)):
		p.line(text, name, size, 8, fit=0.8 if size == 44 else 0)
	p.rule(0.5, 20).line("Eight o'clock. The dead are prompt.", "serif_bold", 27, 4, fit=0.76)
	p.line("Admission 50¢, both ways.", "serif", 26)
	return p.done()


def galvanic():
	"""Broadside for a scientific demonstration, 1899|Unknown printer|1899"""
	p = Page(600, 716, tone=(218, 204, 172)).border(22, 4, 2)
	p.y = 58
	p.line("SCIENCE!", "serif_bold", 84, 0, track=6).line("Dr. AMBROSE MERROW", "deco", 50, 6, fit=0.76).line("late of three universities", "serif", 28, 8).rule()
	d, m, y = p.draw, 300, p.y + 92
	for side in (-1, 1):
		x = m + side * 130
		for i in range(9):
			d.ellipse((x - 30, y + 66 - i * 11, x + 30, y + 84 - i * 11), outline=INK, width=3)
		d.line((x, y - 14, x, y - 52), fill=INK, width=5)
		d.ellipse((x - 17, y - 82, x + 17, y - 48), fill=INK)
	for k in range(3): # The spark.
		points = [(m - 112 + i * 224 / 9, y - 65 + (0 if i in (0, 9) else dice.normal(0, 13))) for i in range(10)]
		d.line(points, fill=RED if k == 0 else INK, width=4 - k)
	d.polygon(bezier(((m, y + 78), (m - 70, y + 24), (m - 46, y - 24), (m, y + 8))) + bezier(((m, y + 8), (m + 46, y - 24), (m + 70, y + 24), (m, y + 78))), fill=RED)
	p.y = y + 104
	p.line("will restore ANIMATION", "serif_bold", 42, 2, fit=0.78).line("to a Heart of Glass & Brass", "serif", 32, 10)
	p.rule(0.4).line("The family wish it known", "serif", 28, 2).line("that they are not in favor.", "serif", 28, 12)
	p.line("LADIES MAY FAINT TO THE LEFT", "serif_bold", 28, 10, fit=0.76).line("Postponed.  Postponed.  Postponed.", "typed", 25, color=RED)
	return p.done()


def finch():
	"""A photographer's card, 1902|Mr. Finch|1902"""
	p = Page(640, 800, tone=(196, 180, 150), stain=0.4)
	d = p.draw
	d.rectangle((26, 26, 614, 774), outline=INK, width=3)
	d.ellipse((190, 60, 450, 390), fill="#2a221a")
	haze = Image.new("L", p.ink.size)
	h = ImageDraw.Draw(haze)
	h.ellipse((286, 120, 354, 206), fill=210) # Somebody, or a thumb.
	h.polygon([(300, 196), (340, 196), (404, 370), (236, 370)], fill=150)
	oval = Image.new("L", p.ink.size)
	ImageDraw.Draw(oval).ellipse((198, 68, 442, 382), fill=255)
	p.ink.paste((214, 196, 160, 255), mask=ImageChops.multiply(haze.filter(ImageFilter.GaussianBlur(15)), oval))
	d.ellipse((182, 52, 458, 398), outline=INK, width=4)
	p.y = 412
	p.line("Mr. FINCH", "deco", 66, 0).line("PHOTOGRAPHER OF SPIRITS", "serif_bold", 34, 10, fit=0.8).rule(0.5)
	p.line("Your Dear Ones, as they are Now.", "serif", 32, 6).line("Sitters need not be present.", "serif", 32, 14)
	p.line("Skylight studio, top of the house.", "serif", 26, 2).line("No refunds for clear plates.", "serif", 26)
	return p.done()


def block():
	"""Map of the block, corrected in red, 1927|Office of the Surveyor|1927"""
	w, h = 1024, 800
	p = Page(w, h, tone=(226, 214, 184), stain=0.45)
	d = p.draw
	for x in (40, w - 41):
		d.line((x, 40, x, h - 40), fill=INK, width=2)
	for y in (40, h - 41):
		d.line((40, y, w - 40, y), fill=INK, width=2)
	left, top, right, low = 170, 130, 854, 560
	small, tiny = font("serif", 17), font("typed", 13)
	for x0, y0, x1, y1 in ((40, 40, left - 60, top - 50), (left, 40, right, top - 50), (right + 60, 40, w - 40, top - 50), (40, top, left - 60, low), (right + 60, top, w - 40, low), (left, low + 60, 560, h - 40)):
		for k in range(int(x0 - (y1 - y0)), int(x1), 9): # Neighbors, hatched.
			a, b = max(k, x0), min(k + (y1 - y0), x1)
			if b > a:
				d.line((a, y0 + (a - k), b, y0 + (b - k)), fill="#8d7f66", width=1)
		d.rectangle((x0, y0, x1, y1), outline=INK, width=2)
	d.rectangle((left, top, right, low), outline=INK, width=4)
	lots, n = [], 9
	step = (right - left) / n
	for row, (y0, y1) in enumerate(((top, (top + low) / 2), ((top + low) / 2, low))):
		for i in range(n):
			lots.append((left + i * step, y0, left + (i + 1) * step, y1, row * n + i + 1))
	house = 14
	for x0, y0, x1, y1, number in lots:
		d.rectangle((x0, y0, x1, y1), outline=INK, width=2)
		if number != house:
			d.rectangle((x0 + 8, y0 + (8 if number <= n else 60), x1 - 8, y1 - (60 if number <= n else 8)), outline="#5b4f3e", width=1)
			d.line((x0 + 6, y0 + 6, x1 - 6, y1 - 6), fill=RED, width=3)
			d.text((x0 + 14, (y0 + y1) / 2 - 24), "ACQ'D", font=tiny, fill=RED)
		d.text((x0 + 12, y1 - 30 if number <= n else y0 + 10), str(number), font=small, fill=INK)
	x0, y0, x1, y1, _ = lots[house - 1]
	d.rectangle((x0 + 7, y0 + 48, x1 - 7, y1 - 22), fill=INK)
	d.polygon([(x0 + 3, y0 + 52), ((x0 + x1) / 2, y0 + 20), (x1 - 3, y0 + 52)], fill=INK)
	for i in range(3): # Lit windows.
		d.rectangle((x0 + 16 + i * 18, y0 + 74, x0 + 25 + i * 18, y0 + 92), fill="#e8c36a")
	for k in range(4): # Circled, by somebody losing patience.
		c = dice.normal(0, 5, 4)
		d.ellipse((x0 - 26 + c[0], y0 - 22 + c[1], x1 + 26 + c[2], y1 + 22 + c[3]), outline=RED, width=3)
	pen = font("hand", 40)
	d.line(bezier(((x1 + 28, y1 - 10), (x1 + 70, y1 + 60), (640, 630), (612, 640))), fill=RED, width=3)
	d.text((590, 634), "Miss Merrow. Still no.", font=pen, fill=RED)
	d.text((590, 678), "Build around her.", font=pen, fill=RED)
	face = font("deco", 30)
	d.text((left + 90, top - 42), "WEST STREET, NORTH SIDE", font=font("serif", 20), fill=INK)
	d.text((left + 190, low + 16), "THIS STREET TO BE CLOSED", font=font("serif", 20), fill=INK)
	title = Image.new("RGBA", (430, 130), (29, 23, 18, 0))
	t = ImageDraw.Draw(title)
	t.text((0, 0), "PLAN OF THE BLOCK", font=face, fill=INK)
	t.text((0, 42), "as acquired for the Tower, March 1927", font=font("serif", 19), fill=INK)
	t.text((0, 70), "17 lots of 18", font=font("serif_bold", 24), fill=INK)
	p.draw.rectangle((left + 16, low + 76, left + 386, low + 192), fill="#e2d6b8", outline=INK, width=2)
	p.ink.alpha_composite(title, (left + 32, low + 86))
	d.polygon([(948, 700), (960, 640), (972, 700), (960, 688)], fill=INK)
	d.text((953, 612), "N", font=font("serif_bold", 22), fill=INK)
	return p.done()


def fire_mark():
	"""Fire mark of the Salamander Assurance Company, 1871|Salamander Assurance|1871"""
	w, h = 520, 620
	high = Image.new("L", (w, h), 60)
	p = Page(w, h)
	shield = bezier(((40, 60), (150, 90), (200, 40), (260, 30))) + bezier(((260, 30), (320, 40), (370, 90), (480, 60))) + bezier(((480, 60), (500, 330), (440, 500), (260, 590))) + bezier(((260, 590), (80, 500), (20, 330), (40, 60)))
	d = ImageDraw.Draw(high)
	d.polygon(shield, fill=235)
	inner = [((x - 260) * 0.91 + 260, (y - 300) * 0.92 + 300) for x, y in shield]
	d.polygon(inner, fill=120)
	body = bezier(((150, 330), (190, 230), (300, 250), (320, 310))) + bezier(((320, 310), (340, 370), (250, 380), (250, 420)))
	for i, (x, y) in enumerate(body): # The salamander.
		r = 9 + 17 * math.sin(math.pi * min(i / 26, 1))
		d.ellipse((x - r, y - r, x + r, y + r), fill=225)
	d.ellipse((122, 318, 176, 356), fill=230)
	d.ellipse((138, 326, 146, 334), fill=60)
	for x, y, a in ((196, 262, -2.4), (290, 262, -0.9), (236, 268, 1.9), (322, 330, 0.3)):
		d.line((x, y, x + math.cos(a) * 44, y + math.sin(a) * 44), fill=215, width=12)
		for f in (-0.5, 0, 0.5):
			tip = (x + math.cos(a) * 44, y + math.sin(a) * 44)
			d.line((*tip, tip[0] + math.cos(a + f) * 16, tip[1] + math.sin(a + f) * 16), fill=215, width=5)
	for i in range(7): # In its fire.
		x = 130 + i * 43
		tall = 70 + 34 * math.sin(i * 2.3)
		d.polygon(bezier(((x - 24, 470), (x - 30, 440), (x + 14, 430), (x + 4, 470 - tall))) + bezier(((x + 4, 470 - tall), (x + 34, 440), (x + 22, 455), (x + 22, 470))), fill=205)
	for text, y, size in (("SALAMANDER", 116, 50), ("No. 1871", 484, 40)):
		face = font("serif_bold", size)
		d.text(((w - face.getlength(text)) / 2, y), text, font=face, fill=235)
	bump = np.asarray(high.filter(ImageFilter.GaussianBlur(2.2))).astype(float) + dice.normal(0, 2.0, (h, w))
	bump = gaussian_filter(bump, 0.8)
	gy, gx = np.gradient(bump)
	light = np.clip(0.45 + (gx + gy) * 0.022 + (bump - 130) * 0.0012, 0.05, 1.1)
	old = np.asarray(paper(w, h, (150, 146, 140), 1.0)).astype(float) / 150
	lead = np.clip(light[..., None] * np.array([168, 164, 156]) * old, 0, 255)
	board = np.asarray(paper(w, h, (58, 40, 28), 0.8)).astype(float)
	mask = np.asarray(high.filter(ImageFilter.GaussianBlur(1))) > 80
	outside = Image.new("L", (w, h))
	ImageDraw.Draw(outside).polygon(shield, fill=255)
	shadow = np.asarray(outside.filter(ImageFilter.GaussianBlur(8))) / 255
	keep = (np.asarray(outside.filter(ImageFilter.GaussianBlur(0.8))) / 255)[..., None]
	return Image.fromarray((lead * keep + board * (1 - 0.6 * np.roll(shadow, (5, 5), (0, 1)))[..., None] * (1 - keep)).astype("u1"))


PRINTS = {f"print_{f.__name__}": f for f in (notice, prices, card, seance, galvanic, finch, block, fire_mark)}

if __name__ == "__main__":
	labels = {}
	for name in sys.argv[1:] or PRINTS:
		made = PRINTS[name]()
		made.save(ROOT / FOLDER / f"{name}.jpg", quality=86)
		title, maker, date = PRINTS[name].__doc__.split("|")
		labels[name] = dict(title=title.rsplit(",", 1)[0], artist=maker, date=date, shape=round(made.width / made.height, 4))
	label(labels)
	record([dict(path=f"{FOLDER}/{name}.jpg", description=v["title"] + ", drawn by tools/assets/haunted_prints.py", source="Made for Skyrise", author="Skyrise", licence="Own work") for name, v in labels.items()])
