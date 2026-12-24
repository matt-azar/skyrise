#!/usr/bin/env python3
"""Fetches the pictures in the Merrow House's chapel, showroom and back hall, and
draws the chapel's three glass windows: tools/assets/haunted_trade.py [glass]

The pictures are CC0, from museums that open their collections. Needs Pillow and numpy.
"""
import csv, io, json, math, random, re, sys, urllib.parse, urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
FOLDER = "art/pictures/haunted"
GLASS = "art/textures/haunted_trade"
LONGEST = 1024
# name: (museum, its number, the part of the picture to keep: left, top, right, bottom)
PICTURES = {
	"trade_josiah": ("cma", 141936, (0.01, 0.01, 0.99, 0.99)),
	"trade_spectacles": ("cma", 155822, (0.01, 0.01, 0.99, 0.99)),
	"trade_churchyard": ("cma", 160056, (0.07, 0.07, 0.93, 0.79)),
	"trade_funeral": ("cma", 166648, (0.02, 0.02, 0.98, 0.98)),
	"trade_couple": ("cma", 439464, (0.02, 0.02, 0.98, 0.98)),
	"trade_sampler_urns": ("aic", 36076, (0.02, 0.03, 0.98, 0.97)),
	"trade_sampler_pair": ("aic", 193391, (0.03, 0.03, 0.97, 0.97)),
	"trade_horse": ("aic", 100348, (0.01, 0.02, 0.99, 0.98)),
}


def get(url: str) -> bytes:
	return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 asset-fetch"}), timeout=60).read()


def look_up(museum: str, number: int) -> dict[str, str]:
	if museum == "cma":
		found = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
		assert found["share_license_status"] == "CC0", number
		return dict(title=found["title"], artist=(found["creators"] or [{"description": "Unknown"}])[0]["description"], date=found["creation_date"], image=found["images"]["web"]["url"], page=found["url"])
	found = json.loads(get(f"https://api.artic.edu/api/v1/artworks/{number}?fields=title,artist_title,date_display,is_public_domain,image_id"))["data"]
	assert found["is_public_domain"], number
	return dict(title=found["title"], artist=found["artist_title"] or "Unknown", date=found["date_display"], image=f"https://www.artic.edu/iiif/2/{found['image_id']}/full/843,/0/default.jpg", page=f"https://www.artic.edu/artworks/{number}")


def fetch() -> list[dict[str, str]]:
	rows = []
	for name, (museum, number, keep) in PICTURES.items():
		found = look_up(museum, number)
		picture = Image.open(io.BytesIO(get(urllib.parse.quote(found["image"], safe=":/,")))).convert("RGB")
		w, h = picture.size
		picture = picture.crop((round(w * keep[0]), round(h * keep[1]), round(w * keep[2]), round(h * keep[3])))
		picture.thumbnail((LONGEST, LONGEST))
		picture.save(ROOT / FOLDER / f"{name}.jpg", quality=84)
		print(name, picture.size, round(picture.width / picture.height, 3))
		artist = re.sub(r"\s*\(.*\)$", "", found["artist"]).strip()
		rows.append(dict(path=f"{FOLDER}/{name}.jpg", description=f"{found['title']}, {found['date']}", source=found["page"], author=artist, licence="CC0"))
	return rows


# --- The glass. Each window is 0.9 m wide and 2.1 m high, with a pointed top.

W, H = 512, 1194
LEAD = (14, 13, 15)


def arch(x: float) -> float:
	"""Where the pointed top starts at x, from 0 to 1 across."""
	reach = abs(x - 0.5) * 2
	return H * 0.24 * (1 - math.sqrt(max(0.0, 1 - ((reach + 1) / 2) ** 2)) / math.sqrt(0.75))


def curve(points: list[tuple[float, float]], steps: int = 14) -> list[tuple[float, float]]:
	"""A closed smooth line through points (Catmull and Rom's)."""
	out, n = [], len(points)
	for i in range(n):
		a, b, c, d = (points[(i + k - 1) % n] for k in range(4))
		for s in range(steps):
			t = s / steps
			out.append(tuple(0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
	return out


class Pane:
	def __init__(self, seed: int):
		self.dice = random.Random(seed)
		self.image = Image.new("RGB", (W * 2, H * 2), LEAD)
		self.draw = ImageDraw.Draw(self.image)

	def piece(self, points, color, lead=9, smooth=False):
		points = curve(points) if smooth else points
		by = self.dice.uniform(0.82, 1.15)
		fill = tuple(min(255, int(c * by)) for c in color)
		at = [(x * 2, y * 2) for x, y in points]
		self.draw.polygon(at, fill=fill)
		if lead:
			self.draw.line(at + at[:2], fill=LEAD, width=lead, joint="curve")

	def mirrored(self, middle, points, color, **how):
		for side in (-1, 1):
			self.piece([(middle + side * x, y) for x, y in points], color, **how)

	def ground(self):
		"""Diamond quarries, dusk blue at the top and plum at the foot."""
		wide, high = 64, 92
		for row in range(-1, H // (high // 2) + 2):
			for column in range(-1, W // wide + 2):
				x, y = column * wide + (row % 2) * wide / 2, row * high / 2
				t = min(max(y / H, 0), 1)
				color = [int(a + (b - a) * t) for a, b in zip((62, 104, 168), (88, 46, 104))]
				if self.dice.random() < 0.12:
					color = (150, 160, 190)
				self.piece([(x, y - high / 2), (x + wide / 2, y), (x, y + high / 2), (x - wide / 2, y)], color, lead=6)

	def border(self):
		for y in range(int(H * 0.2), H, 66):
			for x in (0, W - 34):
				self.piece([(x, y), (x + 34, y), (x + 34, y + 66), (x, y + 66)], (150, 44, 50) if (y // 66) % 2 else (196, 142, 60), lead=8)
		for x in range(0, W, 64):
			self.piece([(x, H - 40), (x + 64, H - 40), (x + 64, H), (x, H)], (196, 142, 60) if (x // 64) % 2 else (150, 44, 50), lead=8)

	def lily(self, x, y, size, lean=0.0, stem=None):
		"""A lily seen from the side, its mouth upward at (x, y)."""
		if stem:
			points = [(x, y + size * 0.9), (x + lean * 60, (y + stem) / 2), (x - lean * 30, stem)]
			for a, b in zip(points, points[1:]):
				self.piece([(a[0] - 7, a[1]), (a[0] + 7, a[1]), (b[0] + 7, b[1]), (b[0] - 7, b[1])], (62, 118, 62), lead=7)
			for i, side in ((0.3, 1), (0.5, -1), (0.7, 1), (0.85, -1)):
				ly = y + size + (stem - y - size) * i
				self.piece([(x, ly + 30), (x + side * 40, ly - 30), (x + side * 96, ly - 86), (x + side * 70, ly - 10)], (70, 132, 70), smooth=True)
		white, cream, gold = (236, 236, 226), (222, 214, 190), (232, 176, 60)
		s = size
		self.mirrored(x, [(8, y - s * 0.1), (s * 0.45, y - s * 0.62), (s * 0.98, y - s * 0.6), (s * 0.6, y - s * 0.1), (s * 0.2, y + s * 0.55)], cream, smooth=True)
		self.mirrored(x, [(2, y + s * 0.2), (s * 0.16, y - s * 0.5), (s * 0.52, y - s * 1.05), (s * 0.45, y - s * 0.2), (s * 0.12, y + s * 0.9)], white, smooth=True)
		self.piece([(x, y - s * 1.02), (x + s * 0.24, y - s * 0.3), (x + s * 0.12, y + s * 0.6), (x, y + s * 0.95), (x - s * 0.12, y + s * 0.6), (x - s * 0.24, y - s * 0.3)], white, smooth=True)
		for i in (-1, 0, 1):
			self.piece([(x + i * s * 0.1 - 5, y - s * 0.2), (x + i * s * 0.17 - 8, y - s * 0.55), (x + i * s * 0.17 + 8, y - s * 0.55), (x + i * s * 0.1 + 5, y - s * 0.2)], gold, lead=4)

	def moth(self, x, y, s):
		"""A great moth with its wings spread, `s` to a wing tip."""
		wing, dark, eye, bone = (188, 156, 108), (112, 74, 62), (204, 84, 60), (222, 204, 166)
		self.mirrored(x, [(s * 0.06, y), (s * 0.35, y - s * 0.42), (s * 0.98, y - s * 0.55), (s * 0.82, y - s * 0.1), (s * 0.4, y + s * 0.12)], wing, smooth=True)
		self.mirrored(x, [(s * 0.62, y - s * 0.44), (s * 0.95, y - s * 0.52), (s * 0.82, y - s * 0.14), (s * 0.66, y - s * 0.1)], dark, smooth=True)
		self.mirrored(x, [(s * 0.05, y + s * 0.06), (s * 0.38, y + s * 0.12), (s * 0.62, y + s * 0.42), (s * 0.36, y + s * 0.66), (s * 0.12, y + s * 0.42)], dark, smooth=True)
		for cx, cy, r in ((0.48, -0.2, 0.12), (0.36, 0.36, 0.1)):
			for scale, color in ((1, bone), (0.62, eye), (0.26, (20, 16, 20))):
				self.mirrored(x, [(s * (cx + r * scale * math.cos(a)), y + s * (cy + r * scale * math.sin(a))) for a in np.linspace(0, math.tau, 18, endpoint=False)], color, lead=4)
		self.piece([(x, y - s * 0.24), (x + s * 0.09, y - s * 0.05), (x + s * 0.07, y + s * 0.3), (x, y + s * 0.52), (x - s * 0.07, y + s * 0.3), (x - s * 0.09, y - s * 0.05)], bone, smooth=True)
		for side in (-1, 1):
			self.draw.line([(2 * (x + side * s * f), 2 * (y - s * g)) for f, g in ((0.02, 0.22), (0.1, 0.36), (0.24, 0.44))], fill=LEAD, width=7, joint="curve")

	def round(self, x, y, r, color, rays=0):
		ring = [(x + r * math.cos(a), y + r * math.sin(a)) for a in np.linspace(0, math.tau, 40, endpoint=False)]
		for i in range(rays):
			a, b = math.tau * i / rays, math.tau * (i + 1) / rays
			self.piece([(x + r * math.cos(a), y + r * math.sin(a)), (x + r * 1.5 * math.cos(a), y + r * 1.5 * math.sin(a)), (x + r * 1.5 * math.cos(b), y + r * 1.5 * math.sin(b)), (x + r * math.cos(b), y + r * math.sin(b))], (92, 122, 170) if i % 2 else (126, 104, 168), lead=6)
		self.piece(ring, color, lead=8)

	def save(self, name):
		image = self.image.resize((W, H), Image.LANCZOS)
		pixels = np.asarray(image).astype(float)
		dice = np.random.default_rng(len(name))
		wash = Image.fromarray((dice.random((24, 11)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)
		streaks = Image.fromarray((dice.random((160, 40)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)
		pixels *= (0.72 + 0.4 * np.asarray(wash)[..., None] / 255) * (0.88 + 0.2 * np.asarray(streaks)[..., None] / 255)
		image = Image.fromarray(np.clip(pixels, 0, 255).astype(np.uint8))
		mask = Image.new("L", (W, H), 255)
		draw = ImageDraw.Draw(mask)
		for x in range(W):
			draw.line([(x, 0), (x, arch(x / W))], fill=0)
		out = Image.new("RGB", (W, H), (0, 0, 0))
		out.paste(image, (0, 0), mask)
		out.save(ROOT / GLASS / f"{name}.webp", quality=88)
		# What falls on the floor: the same, blurred.
		small = out.resize((128, 298)).filter(ImageFilter.GaussianBlur(4))
		small.save(ROOT / GLASS / f"{name}_light.webp", quality=86)


def glass() -> list[dict[str, str]]:
	for name, seed in (("lily", 3), ("moth", 5), ("moon", 8)):
		pane = Pane(seed)
		pane.ground()
		if name == "moth":
			pane.round(256, 330, 120, (226, 220, 196), rays=14)
			pane.lily(256, 830, 120, stem=1150)
			pane.moth(256, 400, 212)
		elif name == "lily":
			pane.lily(256, 420, 118, 0.6, stem=1150)
			pane.lily(150, 700, 76, -0.5, stem=1150)
			pane.lily(368, 760, 84, 0.4, stem=1150)
		else:
			pane.round(256, 300, 96, (232, 226, 200), rays=12)
			pane.lily(256, 700, 110, -0.6, stem=1150)
			pane.moth(140, 560, 74)
			pane.moth(384, 520, 62)
			pane.moth(396, 900, 54)
		pane.border()
		pane.save(name)
	return [dict(path=f"{GLASS}/{name}{end}.webp", description="Leaded glass for the chapel windows", source="tools/assets/haunted_trade.py", author="Skyrise", licence="Own work") for name in ("lily", "moth", "moon") for end in ("", "_light")]


if __name__ == "__main__":
	(ROOT / FOLDER).mkdir(parents=True, exist_ok=True)
	(ROOT / GLASS).mkdir(parents=True, exist_ok=True)
	rows = glass() + ([] if "glass" in sys.argv else fetch())
	table = ROOT / "docs/assets.csv"
	known = {row["path"] for row in csv.DictReader(table.open())}
	with table.open("a", newline="") as file:
		csv.DictWriter(file, ["path", "description", "source", "author", "licence"], lineterminator="\n").writerows(row for row in rows if row["path"] not in known)
