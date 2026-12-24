#!/usr/bin/env python3
"""Makes the pictures of the moon base's control room and observatory. Needs Pillow, numpy and scipy.

  tools/assets/moon_control.py FOLDER     FOLDER holds what was downloaded; see PHOTOS and FILM

The photographs are NASA's and the Air Force's. The plot, the radar map, New York and the chairs
on the hill are drawn here, the first two from the land in data/moon.
"""
import json
import math
import random
import subprocess
import sys
import zlib
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter, zoom

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/moon_control"
FONTS = ROOT / "art/fonts"
# file here: (downloaded name, crop as parts of its size, longest side)
PHOTOS = {
	"earth_1966": ("LRC-1966-B701_P-07825.jpg", None, 768),        # images.nasa.gov, Lunar Orbiter 1
	"copernicus_1966": ("LRC-1967-B701_P-01194.jpg", (0, 0.06, 1, 1), 768), # images.nasa.gov, Lunar Orbiter 2
	"mars_1965": ("PIA02980.jpg", None, 479),                      # images.nasa.gov, Mariner 4
	"mars_by_hand_1965": ("PIA14033.jpg", (0.085, 0.13, 0.915, 0.86), 768), # images.nasa.gov, colored at JPL
	"lunar_mosaic_1962": ("usaf.jpg", (0.012, 0.0, 0.99, 0.985), 1024), # loc.gov/item/00561368
}
# images.nasa.gov, Apollo_11_moonwalk_montage_720p, small. The black sides are cut off.
FILM = "Apollo_11_moonwalk_montage_720p.mp4"
NAMES = {"base": "STILLWATER", "home_pad": "HOME PAD", "far_pad": "FAR PAD", "rim_pad": "RIM PAD", "earth_set": "LOT 7", "probe": "PROBE",
	"golf_tee": "TEE", "array": "ARRAY", "dish": "DISH", "instruments": "INSTRUMENTS", "chairs": "SUPPER HILL", "house_rock": "HOUSE ROCK", "well": "THE WELL", "rover_park": "MOTOR POOL"}
LEFT = {"array", "rover_park", "home_pad"}
dice = random.Random(69)


def font(name, size): return ImageFont.truetype(str(FONTS / f"{name}.ttf"), size)
def save(image, name, quality=88): image.save(OUT / f"{name}.webp", quality=quality, method=6)


def land():
	return np.frombuffer(zlib.decompress((ROOT / "data/moon/near.bin").read_bytes()), "<f4").reshape(1025, 1025)


def plot():
	"""The site from above on drafting paper: contours every 2 m, 600 m across, north up."""
	size = 2048
	h = gaussian_filter(land(), 1.6)
	h = zoom(h[12:-12, 12:-12], size / 1001, order=1)[:size, :size]
	paper = np.ones((size, size, 3)) * np.array([226, 224, 207])
	slope = np.gradient(gaussian_filter(h, 3))
	paper += np.clip(slope[1] * 260 + slope[0] * 90, -26, 14)[..., None]
	def lines(step, wide):
		steps = np.floor(h / step)
		edge = (steps != np.roll(steps, 1, 0)) | (steps != np.roll(steps, 1, 1))
		return gaussian_filter(edge.astype(float), wide)
	thin, thick = np.clip(lines(2, 0.7) * 1.3, 0, 1), np.clip(lines(10, 1.4) * 2.6, 0, 1)
	for amount, ink in ((thin * 0.5, (120, 104, 82)), (thick * 0.8, (104, 78, 56))):
		paper = paper * (1 - amount[..., None]) + np.array(ink) * amount[..., None]
	image = Image.fromarray(np.clip(paper, 0, 255).astype(np.uint8))
	draw = ImageDraw.Draw(image)
	per = size / 600
	for i in range(1, 12): # A grid of 50 m
		at = i * size / 12
		for line in ([(at, 0), (at, size)], [(0, at), (size, at)]):
			draw.line(line, fill=(150, 168, 156), width=3 if i == 6 else 1)
		draw.text((at + 6, 6), "ABCDEFGHIJK"[i - 1], font=font("sign", 30), fill=(79, 98, 86))
		draw.text((8, at + 4), str(i), font=font("sign", 30), fill=(79, 98, 86))
	for r in (100, 200):
		draw.ellipse([size / 2 - r * per, size / 2 - r * per, size / 2 + r * per, size / 2 + r * per], outline=(79, 98, 86), width=2)
	draw.rounded_rectangle([size / 2 - 18 * per, size / 2 - 12 * per, size / 2 + 18 * per, size / 2 + 7 * per], 8, outline=(210, 87, 30), width=5)
	places = json.loads((ROOT / "data/moon/rocks.json").read_text())["places"]
	for id, name in NAMES.items():
		x, z = (places[id][0] + 300) * per, (places[id][2] + 300) * per
		face = font("sign", 38)
		wide = draw.textlength(name, font=face)
		at = (x - wide - 30, z - 24) if id in LEFT else (x + 30, z - 24)
		if id == "base":
			at = (x - wide / 2, z - 90)
		draw.text(at, name, font=face, fill=(42, 45, 46), stroke_width=5, stroke_fill=(226, 224, 207))
	hand = font("hand", 54)
	draw.text((1310, 330), "canyon. NOT a shortcut. - Ed", font=hand, fill=(168, 48, 40))
	draw.text((size / 2 + 170, 1790), "best seats in the house", font=hand, fill=(37, 53, 107))
	image.resize((1024, 1024), Image.LANCZOS).save(OUT / "plot.webp", quality=90)
	x, z = np.meshgrid(np.arange(1025) - 512, np.arange(1025) - 512)
	r = np.hypot(x, z) + 1
	dy, dx = np.gradient(gaussian_filter(land(), 1.2))
	# What faces the mast shines back.
	facing = (dx * x + dy * z) / r
	echo = np.clip(facing * 2.2, 0, 1) ** 0.8 + np.random.default_rng(3).random((1025, 1025)) ** 9 * 0.5
	Image.fromarray((np.clip(echo, 0, 1) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(OUT / "radar.webp", quality=85)


def new_york():
	"""Three pictures, each inside the last: the city's lights, the towers, one window."""
	# From the south, the coast squeezed as it is near the Earth's edge. In kilometers from midtown.
	size, reach = 1024, 60.0
	at = lambda x, y: (size / 2 + x / reach * size / 2, size / 2 - y / reach * size / 2)
	water = Image.new("L", (size, size), 0)
	draw = ImageDraw.Draw(water)
	draw.polygon([at(*p) for p in [(-60, -60), (-8, -60), (-10, -36), (-24, -30), (-14, -25), (-6, -20), (4, -20), (22, -19), (45, -16), (60, -13), (60, -60)]], fill=255) # The ocean
	draw.line([at(*p) for p in [(6, 60), (4, 40), (0.5, 20), (-1.5, 8), (-3.2, 0), (-4.5, -6), (-5, -12), (-6, -20)]], fill=255, width=16) # Hudson
	draw.ellipse([*at(-9, -5), *at(-1.5, -17)], fill=255)
	draw.line([at(*p) for p in [(-4.4, -6), (0.8, -3), (3, 3), (6, 8), (14, 10), (30, 18), (60, 24)]], fill=255, width=9)
	draw.polygon([at(*p) for p in [(14, 9), (30, 16), (60, 22), (60, 32), (34, 24), (14, 13)]], fill=255)
	dark = np.asarray(water, float) / 255
	light = np.zeros((size, size))
	rng = np.random.default_rng(5)
	yy, xx = np.mgrid[0:size, 0:size]
	x, y = (xx / size - 0.5) * 2 * reach, -(yy / size - 0.5) * 2 * reach
	near = np.exp(-np.hypot(x, y * 0.9) / 13) * 1.1 + 0.05
	near *= 0.55 + 0.9 * gaussian_filter(rng.random((size, size)), 14) / 0.5 * 0.5
	light += (rng.random((size, size)) < near * 0.30) * rng.random((size, size)) ** 1.7 * 1.2
	for _ in range(60): # Roads
		a = rng.random() * math.tau
		px, py = rng.normal(0, 26), rng.normal(4, 20)
		for t in np.linspace(-20, 20, 180):
			i, j = at(px + math.cos(a) * t + math.sin(t * 0.3) * 0.7, py + math.sin(a) * t * 0.7)
			if 0 <= int(i) < size and 0 <= int(j) < size:
				light[int(j), int(i)] += 0.5
	light *= 1 - np.clip(dark * 1.2, 0, 1)
	mid = np.exp(-(((x + y * -0.35) / 2.0) ** 2 + (y / 7) ** 2)) * (1 - dark)
	light += mid * (rng.random((size, size)) < 0.6) * 0.9
	for t in np.linspace(0, 1, 26): # Bridges
		for a, c in (((-4.5, -9), (-3.2, -9.6)), ((-1.8, 13), (0.8, 12.6)), ((-7.5, -20), (-4, -20))):
			i, j = at(a[0] + (c[0] - a[0]) * t, a[1] + (c[1] - a[1]) * t)
			light[int(j), int(i)] = 1.0
	glow = gaussian_filter(light, 0.6) * 1.5 + gaussian_filter(light, 5) * 0.8 + gaussian_filter(light, 30) * 0.4
	color = np.clip(glow[..., None] * np.array([255, 190, 116]) + np.array([5, 8, 16]) * (1 - dark[..., None] * 0.6), 0, 255)
	save(Image.fromarray(color.astype(np.uint8)), "new_york_coast")

	# The towers from the side. The tallest has a window for every room and nobody home.
	image = Image.new("RGB", (size, size), (7, 9, 15))
	draw = ImageDraw.Draw(image)
	for k in range(260): # Streets and low roofs behind and below
		px, py = dice.random() * size, 380 + dice.random() ** 0.7 * 640
		w, tall = 20 + dice.random() * 50, 20 + dice.random() * 120
		shade = 8 + int(dice.random() * 9)
		draw.rectangle([px, py, px + w, py + tall], fill=(shade, shade + 2, shade + 7))
		for i in range(int(w * tall / 90)):
			if dice.random() < 0.45:
				wx, wy = px + 2 + dice.randrange(max(1, int(w / 4))) * 4, py + 3 + dice.randrange(max(1, int(tall / 5))) * 5
				b = 0.35 + dice.random() * 0.6
				draw.rectangle([wx, wy, wx + 1, wy + 1], fill=(int(255 * b), int(196 * b), int(120 * b)))
	for px, w, top in ((90, 70, 420), (186, 54, 350), (262, 84, 470), (356, 60, 392), (604, 72, 330), (700, 88, 455), (806, 58, 385), (884, 96, 500), (30, 48, 520)):
		draw.rectangle([px, top, px + w, 1024], fill=(12, 14, 21))
		draw.rectangle([px + w * 0.72, top, px + w, 1024], fill=(8, 9, 15))
		for wy in range(top + 8, 1020, 7):
			for wx in range(px + 4, px + w - 4, 6):
				if dice.random() < 0.13:
					b = 0.4 + dice.random() * 0.6
					draw.rectangle([wx, wy, wx + 2, wy + 3], fill=(int(255 * b), int(205 * b), int(134 * b)))
	left, right, top = 446, 578, 110
	draw.rectangle([left, top, right, 1024], fill=(17, 20, 29))
	draw.rectangle([right - 34, top, right, 1024], fill=(11, 13, 20))
	draw.rectangle([left + 26, top - 34, right - 26, top], fill=(15, 18, 26))
	draw.line([(512, top - 34), (512, top - 96)], fill=(30, 34, 44), width=3)
	draw.ellipse([509, top - 100, 515, top - 94], fill=(196, 40, 26))
	for floor in range(100): # 9 dots to a floor, counting down from the roof
		wy = top + 8 + floor * 9
		for column in range(14):
			wx = left + 5 + column * 9
			draw.rectangle([wx, wy, wx + 4, wy + 5], fill=(24, 29, 41) if wx < right - 34 else (15, 18, 27))
	image = Image.blend(image, image.filter(ImageFilter.GaussianBlur(3)), 0.25)
	save(image, "new_york_towers", 92)

	# One window on the 69th floor.
	big = 1024
	image = Image.new("RGB", (big, big), (22, 26, 36))
	draw = ImageDraw.Draw(image)
	for x0 in (-330, 690): # The neighbors' are dark.
		draw.rectangle([x0, 190, x0 + 640 if x0 < 0 else big, 850], fill=(9, 11, 17))
	x0, y0, x1, y1 = 350, 190, 674, 850
	draw.rectangle([x0, y0, x1, y1], fill=(236, 226, 190))
	wall = np.asarray(image).astype(float)
	yy, xx = np.mgrid[0:big, 0:big]
	inside = (xx > x0) & (xx < x1) & (yy > y0) & (yy < y1)
	fall = 1.05 - np.clip(np.hypot((xx - 512) / 420, (yy - 250) / 900), 0, 1) * 0.75
	wall[inside] *= fall[inside][:, None]
	image = Image.fromarray(np.clip(wall, 0, 255).astype(np.uint8))
	draw = ImageDraw.Draw(image)
	draw.rounded_rectangle([430, 214, 594, 240], 6, fill=(255, 253, 240)) # A ceiling light
	draw.rectangle([x0, 560, x1, 640], fill=(143, 163, 146)) # Sage up to the elbow
	draw.rectangle([x0, 640, x1, y1], fill=(79, 98, 86))
	draw.ellipse([586, 300, 650, 364], fill=(244, 242, 232), outline=(42, 45, 46), width=5) # A clock that has stopped
	draw.line([(618, 332), (618, 308)], fill=(42, 45, 46), width=4)
	draw.line([(618, 332), (602, 341)], fill=(42, 45, 46), width=4)
	ink = (22, 25, 27)
	for a, c, w in (((486, 640), (440, 836), 9), ((486, 640), (486, 846), 9), ((486, 640), (540, 836), 9)): # A small telescope on three legs, looking up
		draw.line([a, c], fill=ink, width=w)
	draw.line([(440, 690), (560, 470)], fill=ink, width=30)
	draw.line([(542, 502), (580, 432)], fill=ink, width=40)
	draw.line([(430, 708), (446, 680)], fill=ink, width=16)
	draw.rounded_rectangle([362, 706, 420, 720], 5, fill=ink) # A stool, pushed back
	draw.line([(391, 720), (376, 838)], fill=ink, width=7)
	draw.line([(391, 720), (408, 838)], fill=ink, width=7)
	draw.rectangle([506, y0, 518, y1], fill=(30, 34, 44))
	for box in ([x0 - 14, y0 - 14, x1 + 14, y0], [x0 - 14, y1, x1 + 14, y1 + 20], [x0 - 14, y0, x0, y1], [x1, y0, x1 + 14, y1]):
		draw.rectangle(box, fill=(34, 39, 50))
	save(image.resize((512, 512), Image.LANCZOS), "new_york_window", 92)


def chairs():
	"""Folding chairs on the hill as they look from the observatory, two ways. The sun is on the right."""
	wide, tall, over = 1024, 256, 3
	image = Image.new("RGBA", (wide * over, tall * 2 * over), (0, 0, 0, 0))
	draw = ImageDraw.Draw(image)
	light, dim, web, web_dim = (236, 238, 238), (120, 124, 126), (214, 92, 34), (120, 48, 18)
	def bar(a, c, w, color): draw.line([(a[0] * over, a[1] * over), (c[0] * over, c[1] * over)], fill=color, width=int(w * over))
	for row in range(2):
		foot = tall * (row + 1) - 26
		for i in range(7):
			x = 100 + i * 137 + [0, 8, -6, 5, -9, 4, 10][i]
			lean = [0, 2, -3, 1, 3, -1, 0][i]
			front = row == 1 and i == 6
			draw.polygon([(p[0] * over, p[1] * over) for p in ((x - 24, foot), (x + 30, foot + 2), (x - 60, foot + 15), (x - 128, foot + 12))], fill=(8, 8, 8, 200)) # Shadow
			bar((x - 26, foot), (x + 18, foot - 62), 5, dim)
			bar((x + 26, foot), (x - 18, foot - 62), 5, light)
			seat = foot - 62
			top = seat - 82
			if front: # The seat shows, and both arms.
				draw.polygon([(p[0] * over, p[1] * over) for p in ((x - 30, seat - 6), (x + 30, seat - 6), (x + 36, seat + 9), (x - 36, seat + 9))], fill=web)
				bar((x - 36, seat + 9), (x + 36, seat + 9), 5, light)
			for k in range(4):
				bar((x - 26 + lean, top + 14 + k * 17), (x + 26 + lean, top + 14 + k * 17), 10, web if k % 2 == 0 else (228, 226, 214))
			for k in range(3):
				bar((x - 16 + k * 16 + lean, top + 6), (x - 16 + k * 16, seat - 8), 6, web_dim if k == 0 else web)
			bar((x - 30 + lean, top), (x - 30, seat + 4), 5, dim)
			bar((x + 30 + lean, top), (x + 30, seat + 4), 6, light)
			bar((x - 30 + lean, top), (x + 30 + lean, top), 5, light)
			bar((x - 32, seat + 4), (x + 32, seat + 4), 5, light)
			for side in (-1, 1):
				bar((x + side * 37, seat - 26), (x + side * (41 if front else 34), seat - 22), 7, light if side > 0 else dim)
		x = 100 + 3 * 137 + 70 # A thermos and a cup
		draw.rounded_rectangle([(x - 9) * over, (foot - 34) * over, (x + 9) * over, (foot + 2) * over], 4 * over, fill=(143, 163, 146, 255))
		draw.rounded_rectangle([(x - 8) * over, (foot - 46) * over, (x + 8) * over, (foot - 34) * over], 3 * over, fill=(230, 232, 228, 255))
	image.resize((wide, tall * 2), Image.LANCZOS).save(OUT / "chairs.webp", quality=92)


def photographs(folder):
	for name, (file, crop, longest) in PHOTOS.items():
		image = Image.open(folder / file).convert("RGB")
		if crop:
			w, h = image.size
			image = image.crop((int(w * crop[0]), int(h * crop[1]), int(w * crop[2]), int(h * crop[3])))
		image.thumbnail((longest, longest), Image.LANCZOS)
		image.save(OUT / f"{name}.jpg", quality=88)


def film(folder):
	subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", str(folder / FILM), "-vf", "crop=522:356:58:2,scale=320:240,format=gray,fps=15,format=yuv420p",
		"-c:v", "libtheora", "-q:v", "6", "-c:a", "libvorbis", "-q:a", "0", "-ac", "1", "-ar", "22050", str(OUT / "moonwalk.ogv")], check=True)


if __name__ == "__main__":
	OUT.mkdir(parents=True, exist_ok=True)
	if len(sys.argv) > 1:
		photographs(Path(sys.argv[1]))
		film(Path(sys.argv[1]))
	plot()
	new_york()
	chairs()
