#!/usr/bin/env python3
"""Makes the pictures of the library's map room: tools/assets/lib_maps.py [table] [undrawn] [drawers] [frames] [globe] [stereo]

table    Eight real maps of Manhattan, bent into one frame so that they lie over each other.
undrawn  The sheet past the end of the dial, drawn here from the streets of today.
drawers  Old maps for the plan chests.
frames   Two for the walls, and one drawn here.
globe    Rand McNally's globe of 1887 and Croswell's stars of 1810, unwrapped for a sphere.
stereo   Stereographs of New York, with how far each part stands from the eye.

The frame of the table is turned so that the avenues run level: u is meters uptown and v
meters toward the East River, from the tower itself. Each map has pairs of
points in data/grand_library/maps_points.json, u and v and the same corner on the scan,
found by matching the scans to the city's own street centerlines. A thin plate through
the points bends the scan. All agree with the streets of today to about 25 m, and the
three oldest to about 75 m, which is their surveyors' doing and not ours.

Every scan is in the public domain (docs/assets.csv has each one's page). They are kept
in ~/.cache/skyrise-tools/maps, so only the first run fetches them. Needs numpy, scipy
and Pillow.
"""
import json, math, sys, time, urllib.error, urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.interpolate import RBFInterpolator
from scipy.ndimage import gaussian_filter, map_coordinates, median_filter, uniform_filter

Image.MAX_IMAGE_PIXELS = None
ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art/grand_library/maps"
CACHE = Path.home() / ".cache/skyrise-tools/maps"
FONTS = ROOT / "art/fonts"

U0, U1, V0, V1 = -7750.0, 1650.0, -1650.0, 3637.5
SIZE = (4096, 2304)
K = SIZE[0] / (U1 - U0)
TOWER = (0.0, 0.0) # Where the building stands. tools/city/fetch.py counts from the same point.
LAT, LON, TURN = 40.7625, -73.9815, math.radians(28.9)

LOC = "https://tile.loc.gov/image-services/iiif/service:"
NYPL = "https://iiif.nypl.org/iiif/2/"
BPL = "https://iiif.digitalcommonwealth.org/iiif/2/commonwealth:"
STREETS = "https://data.cityofnewyork.us/resource/inkn-q76z.geojson?$limit=20000&$where=boroughcode=%271%27"

# The scan of each table map, already cut to the part of it that is wanted.
TABLE = {
	"1660": NYPL + "54683/full/5776,/0/default.jpg",
	"1767": NYPL + "1711410/full/6612,/0/default.jpg",
	"1782": "sheets",
	"1811": LOC + "gmd:gmd380:g3804:g3804n:ct000812/800,1200,11900,6900/6500,/0/default.jpg",
	"1836": LOC + "gmd:gmd380:g3804:g3804n:wd000155/2900,2900,7600,4600/6500,/0/default.jpg",
	"1865": LOC + "gmd:gmd380:g3804:g3804n:ct002003/0,700,9700,5353/6500,/0/default.jpg",
	"1898": LOC + "gmd:gmd380:g3804:g3804n:wd000164/10385,490,6250,3560/6250,/0/default.jpg",
	"1921": LOC + "gmd:gmd380:g3804:g3804n:ct003447/300,1300,11500,6700/6500,/0/default.jpg",
}
UPSIDE_DOWN = {"1898"}
# The map of 1660 shows only the town below the wall, so it has a rectangle of its own.
CASTELLO = (185, 890, 635, 1250)
# Stevens printed the map of 1782 on 24 sheets, six in a row. These are the ones in the frame.
SHEETS = {2: "k643f822r", 3: "k643f8231", 4: "k643f8249", 7: "k643f826v", 8: "k643f8274", 9: "k643f828d", 10: "k643f829p",
	13: "k643f8320", 14: "k643f8338", 15: "k643f834j", 16: "k643f835t", 20: "k643f839x", 21: "k643f840p", 22: "k643f841z"}
SHEET = (2118, 1393)

DRAWERS = {
	"marina": (LOC + "gdc:gdcwdl:wd:l_:03:03:7:wdl_03037:001998377/full/4096,/0/default.jpg", 3072),
	"cordiform": (LOC + "gdc:gdcwdl:wd:l_:06:76:6:wdl_06766:am000289/full/3000,/0/default.jpg", 2560),
	"waldseemuller": (LOC + "gmd:gmd3:g3200:g3200:ct000725C/full/4500,/0/default.jpg", 3328),
	"ortelius": (LOC + "gmd:gmd3:g3200:g3200:ct007008/full/3000,/0/default.jpg", 2560),
	"california": (LOC + "gdc:gdcwdl:wd:l_:00:17:2:wdl_00172:cart54881/full/2600,/0/default.jpg", 2400),
	"lion": (LOC + "gmd:gmd5:g5990:g5990:ct000073/full/3000,/0/default.jpg", 2560),
	"roads": (BPL + "7w62qg82x/full/16000,/0/default.jpg", 4096),
	"heavens": (LOC + "gmd:gmd3:g3190:g3190:ct003612/full/4000,/0/default.jpg", 2816),
	"aratus": (LOC + "gmd:gmd3:g3190:g3190:ct003815/full/3600,/0/default.jpg", 2560),
	"korea": (BPL + "63965d80f/full/3000,/0/default.jpg", 3072),
	"comets": (LOC + "gmd:gmd3:g3180:g3180:ct003806/full/2400,/0/default.jpg", 2048),
	"moon": (LOC + "gmd:gmd3:g3195:g3195:ct006939/full/3000,/0/default.jpg", 2560),
	"birds_eye": (LOC + "gmd:gmd380:g3804:g3804n:pm005990/full/3225,/0/default.jpg", 4096),
	"subway": (LOC + "gmd:gmd380:g3804:g3804n:ct006628/full/1350,/0/default.jpg", 3328),
}

GLOBES = {"earth": LOC + "gmd:gmd3:g3201:g3201b:ct001417/full/8000,/0/default.jpg", "stars": LOC + "gmd:gmd3:g3190:g3190:ct003131/full/6000,/0/default.jpg"}

# The number at the Library of Congress, then on a card 498 wide the left picture's
# left, top, right and bottom, and the left edge of the right one.
STEREO = {
	"chatham_square": ("04930", 48, 22, 243, 238, 248), "olympic_theatre": ("04932", 58, 34, 251, 236, 253),
	"hamilton_ferry": ("04973", 55, 34, 249, 234, 252), "broadway_grand": ("06734", 58, 22, 246, 230, 248),
	"south_street": ("07726", 50, 32, 246, 234, 251), "elevated": ("07423", 40, 24, 250, 226, 252),
	"elizabeth_street": ("07668", 42, 28, 246, 234, 251), "flatiron": ("06728", 42, 18, 246, 218, 250),
	"bowery": ("06537", 41, 16, 244, 226, 249), "orphans_outing": ("07676", 47, 26, 248, 236, 251),
	"bridge_rush": ("07662", 47, 26, 246, 228, 249), "curb_brokers": ("07684", 42, 25, 242, 228, 245),
	"cortlandt_ferry": ("07603", 45, 18, 244, 224, 248), "from_the_flatiron": ("07794", 48, 24, 246, 230, 249),
}


def fetch(name: str, url: str) -> Path:
	path = CACHE / name
	if path.exists():
		return path
	CACHE.mkdir(parents=True, exist_ok=True)
	for tries in range(8):
		try:
			data = urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0 (generic client)"}), timeout=180).read()
			path.write_bytes(data)
			print("fetched", name, len(data))
			time.sleep(1.5)
			return path
		except urllib.error.HTTPError as error:
			if error.code != 429 and error.code < 500:
				raise
			time.sleep(int(error.headers.get("retry-after") or 15) + 2)
	raise RuntimeError(url)


def keep(image: Image.Image, path: str, quality: int = 76) -> None:
	out = ART / path
	out.parent.mkdir(parents=True, exist_ok=True)
	image.convert("RGB").save(out, quality=quality, method=6)
	print(path, image.size, out.stat().st_size // 1024, "KB")


# The table

def marks(a: np.ndarray) -> list[tuple]:
	"""The crosses in the corners of one of Stevens's sheets, near where they are expected."""
	g = 255 - a.astype(float).mean(2)
	g = np.clip(g - uniform_filter(g, 41), 0, None)
	out = []
	for ex, ey in ((138, 105), (2262, 108), (138, 1505), (2262, 1505)):
		x0, y0 = max(0, ex - 70), max(0, ey - 70)
		w = g[y0:ey + 70, x0:ex + 70]
		best = (0, None)
		for y in range(13, w.shape[0] - 13):
			for x in range(13, w.shape[1] - 13):
				s = min(np.median(w[y, x - 13:x + 14]), np.median(w[y - 13:y + 14, x])) - .5 * (w[y - 13:y + 14:3, x - 6].mean() + w[y - 13:y + 14:3, x + 6].mean())
				if s > best[0]:
					best = (s, (x + x0, y + y0))
		out.append(best)
	return out


def join_sheets() -> Image.Image:
	path = CACHE / "1782.jpg"
	if path.exists():
		return Image.open(path).convert("RGB")
	import itertools
	w, h = SHEET
	corners = np.array([(0, 0), (w, 0), (0, h), (w, h)], float)
	big = Image.new("RGB", (w * 4 + 20, h * 4 + 20), (244, 228, 204))
	for n, name in SHEETS.items():
		sheet = Image.open(fetch(f"1782_{n}.jpg", BPL + name + "/full/2400,/0/default.jpg")).convert("RGB")
		found, place = marks(np.array(sheet)), None
		for k in (4, 3, 2):
			for some in itertools.combinations(range(4), k):
				if place is not None or min(found[i][0] for i in some) < 20 or any(found[i][1] is None for i in some):
					continue
				rows, values = [], []
				for i in some:
					(x, y), (p, q) = corners[i], found[i][1]
					rows += [[x, -y, 1, 0], [y, x, 0, 1]]
					values += [p, q]
				s = np.linalg.lstsq(np.array(rows), np.array(values), rcond=None)[0]
				if abs(np.hypot(s[0], s[1]) - 1) < .01 and abs(s[1]) < .012 and np.abs(np.array(rows) @ s - values).max() < 7:
					place = s
		s = np.array([1, 0, 140, 115.]) if place is None else place
		big.paste(sheet.transform((w, h), Image.AFFINE, (s[0], -s[1], s[2], s[1], s[0], s[3]), Image.BICUBIC), ((n - 1) % 6 * w, (n - 1) // 6 * h))
	big.save(path, quality=93)
	return big


def warp(image: Image.Image, points: list, smooth: float, size: tuple[int, int], box: tuple) -> tuple[np.ndarray, np.ndarray]:
	"""The scan bent through its points into `box` of the frame, and where there was any scan."""
	w, h = size
	points = np.array(points)
	gu, gv = np.linspace(box[0], box[1], w // 24 + 1), np.linspace(box[2], box[3], h // 24 + 1)
	grid = np.stack(np.meshgrid(gu, gv), -1).reshape(-1, 2) / 1000
	f = RBFInterpolator(points[:, :2] / 1000, points[:, 2:], kernel="thin_plate_spline", smoothing=smooth, degree=1)(grid).reshape(len(gv), len(gu), 2)
	yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
	cy, cx = yy * (len(gv) - 1) / h, xx * (len(gu) - 1) / w
	mx, my = (map_coordinates(f[..., i], [cy, cx], order=1) for i in (0, 1))
	shrink = np.hypot(*(f[1, 1] - f[1, 0])) / (w / (len(gu) - 1))
	a = np.asarray(image, np.float32)
	if shrink > 1.2:
		a = np.stack([gaussian_filter(a[..., i], shrink * .42) for i in range(3)], -1)
	inside = (mx >= 0) & (my >= 0) & (mx < a.shape[1] - 1) & (my < a.shape[0] - 1)
	out = np.stack([map_coordinates(a[..., i], [my, mx], order=1, mode="nearest") for i in range(3)], -1)
	return out.clip(0, 255).astype(np.uint8), inside


def table() -> None:
	points = json.loads((ROOT / "data/grand_library/maps_points.json").read_text())
	for year, url in TABLE.items():
		scan = join_sheets() if url == "sheets" else Image.open(fetch(year + ".jpg", url)).convert("RGB")
		if year in UPSIDE_DOWN:
			scan = scan.rotate(180)
		size, box = SIZE, (U0, U1, V0, V1)
		if year == "1660":
			x0, y0, x1, y1 = CASTELLO
			box = (x0 / K + U0, x1 / K + U0, y0 / K + V0, y1 / K + V0)
			size = (2048, round(2048 * (y1 - y0) / (x1 - x0) / 4) * 4)
		a, inside = warp(scan, points[year]["points"], points[year]["smooth"], size, box)
		a[~inside] = (230, 215, 185) # Bare paper past the edge of the scan.
		keep(Image.fromarray(a), f"table/{year}.webp", 72)


# The undrawn sheet

def place(lon: float, lat: float) -> tuple[float, float]:
	east, north = (lon - LON) * 111320 * math.cos(math.radians(LAT)), (lat - LAT) * 110950
	return east * math.sin(TURN) + north * math.cos(TURN), east * math.cos(TURN) - north * math.sin(TURN)


def undrawn() -> None:
	"""The streets of today in Halloran's ink, going on past both shores."""
	rng = np.random.default_rng(1931)
	w, h = SIZE
	s = 2
	ink = Image.new("L", (w * s, h * s), 0)
	d = ImageDraw.Draw(ink)
	red = Image.new("L", (w * s, h * s), 0)
	r = ImageDraw.Draw(red)
	px = lambda u, v: ((u - U0) * K * s, (v - V0) * K * s)
	noise = [gaussian_filter(rng.normal(size=(60, 100)), 2.2) for _ in range(2)]
	noise = [n / n.std() for n in noise]
	def hand(u, v, by=9.0):
		at = [[(v - V0) / (V1 - V0) * 59], [(u - U0) / (U1 - U0) * 99]]
		return u + by * map_coordinates(noise[0], at, order=1, mode="nearest")[0], v + by * map_coordinates(noise[1], at, order=1, mode="nearest")[0]
	skip = ("FDR", "TUNNEL", "BRIDGE", "BRG", "PATH", "HIGHWAY", "FERRY", "EXIT", "ENTR", "GREENWAY", "LOOP", "RAMP", "TRANSVERSE", "ALLEY", "PASSAGE", "WALK")
	for f in json.loads(fetch("streets.geojson", STREETS).read_text())["features"]:
		p = f["properties"]
		name = " ".join((p.get("full_street_name") or p.get("stname_label") or "").split())
		if not f["geometry"] or p.get("boroughcode", "1") != "1" or p.get("rw_type") not in ("1", None) or any(word in name for word in skip):
			continue
		for line in f["geometry"]["coordinates"]:
			d.line([px(*hand(*place(*q[:2]))) for q in line], fill=205, width=2 * s, joint="curve")
	# What the city has not built: the numbered streets walk out across both rivers.
	step = 80.45
	for n in range(14, 76):
		u = 353.9 + (n - 57) * step
		for side, start in ((-1, -1190), (1, 1420)):
			reach = rng.uniform(300, 2600) if side > 0 else rng.uniform(40, 430)
			v, line = start, []
			while abs(v - start) < reach and V0 + 25 < v < V1 - 25:
				line.append(px(*hand(u + rng.normal(0, 1.5), v, 16)))
				v += side * 24
			if len(line) > 2:
				# Pencil where the ink stops.
				d.line(line, fill=165, width=2 * s, joint="curve")
	for v in np.arange(1650, 3500, 244):
		u, line = -3000 + rng.uniform(-300, 500), []
		end = 1600 - rng.uniform(0, 1800)
		while u < end:
			line.append(px(*hand(u, v + rng.normal(0, 1.5), 16)))
			u += 24
		d.line(line, fill=150, width=2 * s, joint="curve")
	# The south of the island goes on into the harbor.
	for angle in np.radians(np.arange(146, 224, 7)):
		at, line = 1350.0, []
		while at < 1350 + rng.uniform(500, 1400):
			line.append(px(*hand(-5600 + math.cos(angle) * at * 1.1, 320 + math.sin(angle) * at, 20)))
			at += 24
		d.line(line, fill=150, width=2 * s, joint="curve")
	for ring in (1900, 2150, 2400):
		d.line([px(*hand(-5600 + math.cos(t) * ring * 1.02, 320 + math.sin(t) * ring * .95, 20)) for t in np.radians(np.arange(150, 212, 2))], fill=135, width=2 * s, joint="curve")
	# One street more than there is, from the tower, in red.
	at, line = np.array(TOWER, float), []
	for i in range(150):
		line.append(px(*at))
		at += np.array([math.cos(i / 17) * 6 + 2.5, 11 + math.sin(i / 9) * 7])
	r.line(line, fill=230, width=3 * s, joint="curve")
	x, y = px(*TOWER)
	r.rectangle((x - 9 * s, y - 9 * s, x + 9 * s, y + 9 * s), outline=230, width=2 * s)
	hand_font = lambda size: ImageFont.truetype(str(FONTS / "script.ttf"), size * s)
	serif = lambda size: ImageFont.truetype(str(FONTS / "serif_italic.ttf"), size * s)
	def write(u, v, words, font, on=d, shade=215, turn=0.0):
		box = font.getbbox(words)
		tile = Image.new("L", (box[2] + 20, box[3] + 20), 0)
		ImageDraw.Draw(tile).text((10, 5), words, font=font, fill=shade)
		tile = tile.rotate(turn, expand=True, resample=Image.BICUBIC)
		x, y = px(u, v)
		target = red if on is r else ink
		target.paste(shade, (int(x), int(y)), tile)
	write(-7450, -1450, "Manhattan, as it will have been", serif(76))
	write(-7440, -1175, "drawn before the fact by E. Halloran.  Not for sale, not for navigation.", hand_font(34))
	write(-5700, -760, "here the piers were a mistake", hand_font(30), turn=9)
	write(-2850, 2500, "nobody has walked this yet", hand_font(34), turn=-3)
	write(-600, 2240, "river? ask it", hand_font(32), turn=2)
	write(-7300, 2050, "it was still going when I ran out of paper", hand_font(34), turn=-4)
	write(140, 1440, "it was not here on Tuesday", hand_font(27), on=r, shade=230, turn=-2)
	write(-4350, 2900, "?", serif(190), shade=120)
	write(860, 2800, "?", serif(130), shade=120)
	paper = np.ones((h, w, 3)) * np.array([236, 224, 196])
	mottle = gaussian_filter(rng.normal(size=(h // 8, w // 8)), 14)
	mottle = np.asarray(Image.fromarray((mottle / mottle.std()).astype(np.float32)).resize((w, h), Image.BICUBIC))
	fibre = gaussian_filter(rng.normal(size=(h, w)), (.6, 1.4))
	paper *= (1 + mottle * .018 + fibre * .03)[..., None]
	for image, color in ((ink, (52, 43, 40)), (red, (158, 44, 32))):
		k = (np.asarray(image.resize((w, h), Image.LANCZOS), float) / 255 * (.86 + .14 * np.clip(mottle, -1, 1)))[..., None]
		paper = paper * (1 - k) + np.array(color) * k
	for x in range(0, w, 512): # Folds
		paper[:, max(0, x - 1):x + 1] *= .93
	paper[h // 2 - 1:h // 2 + 1] *= .93
	keep(Image.fromarray(paper.clip(0, 255).astype(np.uint8)), "table/1931.webp", 74)


# The plan chests

def drawers() -> None:
	for name, (url, longest) in DRAWERS.items():
		sheet = Image.open(fetch(name + ".jpg", url)).convert("RGB")
		if name == "roads":
			# A strip 21 times as long as it is high. Three pieces, one under another.
			strip = sheet.crop((480, 440, 15560, 1190))
			third = strip.width // 3
			sheet = Image.new("RGB", (third + 80, strip.height * 3 + 160), (231, 222, 200))
			for i in range(3):
				sheet.paste(strip.crop((third * i, 0, third * (i + 1), strip.height)), (40, 40 + i * (strip.height + 40)))
		elif name == "moon":
			# The varnish on this copy has gone as brown as the ink, so the ink is lifted out of it.
			a = np.asarray(sheet, float)
			g = a[..., 0] * .6 + a[..., 1] * .4
			line = (g - gaussian_filter(g, 30)) / 18
			cracks = line > .55
			line = np.where(cracks, median_filter(line, 15), line)
			line = np.clip(line, -2.4, .25)
			tone = gaussian_filter(g, 60)
			tone = (tone - tone.mean()) / 60
			value = np.clip(1.0 + line * .30 + tone * .05, 0, 1.05)[..., None]
			sheet = Image.fromarray((value * np.array([226, 208, 168])).clip(0, 255).astype(np.uint8)).crop((90, 90, 2880, 2850))
		sheet.thumbnail((longest, longest), Image.LANCZOS)
		size = (sheet.width // 4 * 4, sheet.height // 4 * 4)
		keep(sheet.crop((0, 0, *size)), f"drawers/{name}.webp", 70)
		small = sheet.copy()
		small.thumbnail((512, 512), Image.LANCZOS)
		keep(small.crop((0, 0, small.width // 4 * 4, small.height // 4 * 4)), f"drawers/{name}_small.webp", 74)


FRAMES = {
	"gores": (LOC + "gmd:gmd3:g3201:g3201b:ct000726/full/8000,/0/default.jpg", 2560),
	"cook": (BPL + "9s161c70z/full/8539,/0/default.jpg", 2560),
}


def frames() -> None:
	for name, (url, longest) in FRAMES.items():
		sheet = Image.open(fetch(name + ".jpg", url)).convert("RGB")
		sheet.thumbnail((longest, longest), Image.LANCZOS)
		keep(sheet.crop((0, 0, sheet.width // 4 * 4, sheet.height // 4 * 4)), f"frames/{name}.webp", 72)
	# The last drawer holds a map of itself.
	rng = np.random.default_rng(12)
	w, h = 2048, 1408
	mottle = gaussian_filter(rng.normal(size=(h, w)), 60)
	paper = np.ones((h, w, 3)) * np.array([232, 222, 198]) * (1 + mottle / mottle.std() * .02 + gaussian_filter(rng.normal(size=(h, w)), 1) * .05)[..., None]
	sheet = Image.fromarray(paper.clip(0, 255).astype(np.uint8))
	d = ImageDraw.Draw(sheet)
	font = lambda name, size: ImageFont.truetype(str(FONTS / (name + ".ttf")), size)
	x0, y0, x1, y1 = 40, 40, w - 40, h - 40
	while x1 - x0 > 60:
		d.rectangle((x0, y0, x1, y1), outline=(60, 48, 42), width=max(1, round((x1 - x0) / 400)))
		k = (x1 - x0) / 1968
		if k > .06:
			words = "A drawer, actual size, with its contents"
			f = font("serif_italic", max(6, round(62 * k)))
			d.text((x0 + 60 * k, y0 + 44 * k), words, font=f, fill=(60, 48, 42))
			f = font("script", max(5, round(34 * k)))
			d.text((x0 + 60 * k, y1 - 100 * k), "surveyed by E. Halloran, lying down", font=f, fill=(60, 48, 42))
			for at in (.3, .7):
				cx = x0 + (x1 - x0) * at
				d.arc((cx - 60 * k, y1 - 40 * k, cx + 60 * k, y1 + 30 * k), 0, 180, fill=(60, 48, 42), width=max(1, round(5 * k)))
		x0, x1, y0, y1 = x0 + (x1 - x0) * .16, x1 - (x1 - x0) * .10, y0 + (y1 - y0) * .16, y1 - (y1 - y0) * .10
	keep(sheet, "drawers/itself.webp", 78)
	sheet.thumbnail((512, 512), Image.LANCZOS)
	keep(sheet, "drawers/itself_small.webp", 74)


# The globes

GORES = (677.3, 617.6, 1952.0, 1157.0) # On the scan: the first gore's middle, from one to the next, the equator, pixels in a radian.


def globe() -> None:
	w, h = 4096, 2048
	lon, lat = np.meshgrid((np.arange(w) + .5) / w * 360 - 180, 90 - (np.arange(h) + .5) / h * 180)
	a = np.asarray(Image.open(fetch("earth.jpg", GLOBES["earth"])).convert("RGB"), np.float32)
	a = np.stack([gaussian_filter(a[..., i], .6) for i in range(3)], -1)
	# Twelve gores in a polyconic projection, 30 degrees wide, the first on Greenwich.
	left, pitch, equator, per = GORES
	gore = np.floor((lon % 360 + 15) / 30)
	off = np.radians((lon % 360) - gore * 30)
	gore %= 12
	phi = np.radians(lat)
	phi = np.where(np.abs(phi) < 1e-4, 1e-4, phi)
	flat = 1 / np.tan(phi)
	x = left + gore * pitch + per * flat * np.sin(off * np.sin(phi))
	y = equator - per * (phi + flat * (1 - np.cos(off * np.sin(phi))))
	out = np.stack([map_coordinates(a[..., i], [y, x], order=1, mode="nearest") for i in range(3)], -1)
	keep(Image.fromarray(out.clip(0, 255).astype(np.uint8)), "globe/earth.webp", 76)
	a = np.asarray(Image.open(fetch("stars.jpg", GLOBES["stars"])).convert("L"), np.float32)
	x = 412 + (lon % 360) / 360 * (5536 - 412)
	y = 1777 - (5536 - 412) / (2 * math.pi) * np.arctanh(np.sin(np.radians(np.clip(lat, -65.2, 65.2))))
	g = map_coordinates(gaussian_filter(a, .7), [y, x], order=1, mode="nearest")
	paper = map_coordinates(gaussian_filter(a, 40), [y, x], order=1, mode="nearest")
	ink = np.clip((paper - g) / 95, 0, 1)
	polar = np.abs(lat) > 65
	lines = (np.abs((lon + 7.5) % 15 - 7.5) * np.cos(np.radians(lat)) < .10) | (np.abs((np.abs(lat) + 2.5) % 5 - 2.5) < .06)
	ink = np.where(polar, lines * .45, ink)
	ink = np.where(np.abs(np.abs(lat) - 65) < .35, .8, ink)[..., None]
	# Gold line on blue, as the makers of dear ones did it.
	mottle = gaussian_filter(np.random.default_rng(4).normal(size=(h, w)), 24, mode="wrap")
	blue = np.array([24, 40, 82]) * (1 + mottle[..., None] / mottle.std() * .06)
	keep(Image.fromarray((blue * (1 - ink) + np.array([226, 190, 112]) * ink).clip(0, 255).astype(np.uint8)), "globe/stars.webp", 74)



# The stereographs

def nearness(left: np.ndarray, right: np.ndarray, reach: int = 14) -> np.ndarray:
	"""How far each part of the left picture has moved in the right one, in its own pixels."""
	cost = []
	l = left - gaussian_filter(left, 9)
	r = right - gaussian_filter(right, 9)
	for by in range(-reach, reach + 1):
		error = np.abs(l - np.roll(r, by, 1))
		cost.append(gaussian_filter(np.minimum(error, 40), 2.6) * .55 + gaussian_filter(np.minimum(error, 40), 7) * .45)
	cost = np.stack(cost)
	best = cost.argmin(0).astype(float) - reach
	sure = (np.median(cost, 0) - cost.min(0)) / (np.median(cost, 0) + 1)
	best = median_filter(best, 17)
	h, w = best.shape
	inner = np.zeros_like(best, bool)
	inner[h // 5:-h // 8, w // 7:-w // 7] = True
	inner &= sure > np.percentile(sure, 35)
	far, near = np.percentile(best[inner], [3, 97])
	best = best.clip(far, near)
	weight = np.clip(sure - .12, 0, 1) ** 2
	weight[:, :reach] *= .1
	weight[:, -reach:] *= .1
	# Where nothing can be told, such as in the sky, it is far away.
	return (gaussian_filter(best * weight, 5) + far * .004) / (gaussian_filter(weight, 5) + .004)


def stereo() -> None:
	rects = {}
	for name, (number, x0, y0, x1, y1, x2) in STEREO.items():
		n = "1s" + number
		path = CACHE / f"{name}.jpg"
		if not path.exists():
			whole = Image.open(fetch(n + ".tif", f"https://tile.loc.gov/storage-services/master/pnp/stereo/1s00000/{n[:4]}000/{n[:5]}00/{n}u.tif")).convert("RGB")
			whole.thumbnail((2200, 1400), Image.LANCZOS)
			whole.save(path, quality=93)
			(CACHE / (n + ".tif")).unlink()
		card = Image.open(path).convert("RGB")
		k = card.width / 498
		w, h = round((x1 - x0) * k), round((y1 - y0) * k)
		at = [round(x0 * k), round(y0 * k)]
		grey = np.asarray(card.convert("L"), np.float32)
		left = grey[at[1]:at[1] + h, at[0]:at[0] + w]
		fine = grey - gaussian_filter(grey, 14)
		m = fine[at[1] + h // 5:at[1] + h - h // 6:2, at[0] + w // 6:at[0] + w - w // 6:2]
		best = (-1, 0, 0) # Where the right picture sits, from its middle.
		for dy in range(-30, 31, 2):
			for dx in range(-90, 91, 2):
				yy, xx = at[1] + dy + h // 5, round(x2 * k) + dx + w // 6
				b = fine[yy:yy + m.shape[0] * 2:2, xx:xx + m.shape[1] * 2:2]
				if b.shape == m.shape:
					best = max(best, ((b * m).sum() / math.sqrt((b * b).sum() * (m * m).sum()), dx, dy))
		other = [round(x2 * k) + best[1], at[1] + best[2]]
		halves = [card.crop((*p, p[0] + w, p[1] + h)).resize((640, round(640 * h / w / 4) * 4), Image.LANCZOS) for p in (at, other)]
		pair = Image.new("RGB", (1280, halves[0].height))
		pair.paste(halves[0], (0, 0))
		pair.paste(halves[1], (640, 0))
		keep(pair, f"stereo/{name}.webp", 80)
		small = [np.asarray(p.convert("L").resize((320, p.height // 2), Image.LANCZOS), np.float32) for p in halves]
		near = nearness(*small)
		low, high = np.percentile(near, [2, 98])
		keep(Image.fromarray(((near.clip(low, high) + 16) * 8).astype(np.uint8)), f"stereo/{name}_near.webp", 90)
		edge = np.asarray(card)
		solid = np.argwhere(edge.max(2) > 70)
		(cy0, cx0), (cy1, cx1) = np.percentile(solid, 0.3, axis=0).astype(int), np.percentile(solid, 99.7, axis=0).astype(int)
		keep(card.crop((cx0, cy0, cx1, cy1)).resize((768, 384), Image.LANCZOS), f"stereo/{name}_card.webp", 74)
		print("   match", round(best[0], 2), best[1:], "near", round(low, 1), round(high, 1))


if __name__ == "__main__":
	jobs = {"table": table, "undrawn": undrawn, "drawers": drawers, "frames": frames, "globe": globe, "stereo": stereo}
	for job in sys.argv[1:] or jobs:
		jobs[job]()
