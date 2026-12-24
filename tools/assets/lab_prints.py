#!/usr/bin/env python3
"""Fetches the real posters and photographs on the secret lab's walls: tools/assets/lab_prints.py [CACHE_FOLDER]

Posters come from Wikimedia Commons, where the National Archives and the Library of Congress
put them, and most photographs from NASA. All are works of the United States government, and the
script stops if Commons calls one anything but public domain or CC0. Each poster is straightened
by its four corners, has its faded colors brought back, and is packed with others into sheets in
art/textures/lab_prints/. Where each one landed, its size and its words go in
data/secret_lab/prints.json, and its source in docs/assets.csv.

To add one, give it a line in POSTERS or PHOTOS, run this, look at the sheet, and correct the corners.
Commons lets few requests through at a time, so the first run is slow. Needs Pillow and numpy.
"""
import csv, io, json, re, sys, time, urllib.error, urllib.parse, urllib.request
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CACHE = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/lab_prints_cache")
FOLDER = "art/textures/lab_prints"
AGENT = {"User-Agent": "asset-fetch/1.0 (generic script)"}
SHEET, PAD = 2048, 6
WIDE = 1280 # Pixels to ask Commons for.

COMMONS = "https://commons.wikimedia.org/wiki/File:"
NARA, LOC = "National Archives", "Library of Congress"
NASA = "NASA"
# Name: the file on Commons or NASA's number, its corners, how much color to bring back (for a photograph, 1 is
# black and white), pixels high, meters high, then the title, year, maker and holder that the player reads.
# Corners are left, top, right and bottom as parts of the scan, or four points clockwise from the top left.
# Leave out posters that companies printed, which the National Archives also holds: look for the maker in
# the small print. Leave out anything that mocks a people.
POSTERS = {
	"careless": ("Careless talk costs lives LCCN98517955.jpg", ((.02, .006), (.98, .008), (.99, .995), (.008, .995)), 0.25, 780, 0.74, "Careless Talk Costs Lives", "1941-43", "WPA War Services of Louisiana", LOC),
	"buddy": ("Keep it to yourself buddy LCCN98518067.jpg", (.005, .012, .992, .99), 0.3, 780, 0.74, "Keep It to Yourself, Buddy", "1941-43", "WPA War Services", LOC),
	"censored": ("Censored WPA poster.jpg", ((.02, .018), (.975, .022), (.975, .98), (.02, .985)), 0.3, 780, 0.74, "Let's Censor Our Conversation", "1943", "WPA War Services of Louisiana", LOC),
	"orderly": ("An orderly line is a safe line! LCCN98516617.jpg", ((.022, .02), (.985, .018), (.98, .985), (.02, .985)), 0.3, 780, 0.8, "An Orderly Line Is a Safe Line!", "1941-43", "WPA War Services, New York", LOC),
	"what_i_know": ("What I Know - I Keep to Myself - DPLA - d141bd426021f81a40d3f94860e08db6.jpg", ((.057, .036), (.943, .04), (.942, .96), (.057, .957)), 0.2, 780, 0.8, "What I Know, I Keep to Myself", "1941-45", "Office of War Information", NARA),
	"unauthorized": ("TO UNAUTHORIZED PERSONS WHO MIGHT LIKE TO KNOW - NARA - 515848.jpg", ((.02, .012), (.998, .01), (.995, .992), (.008, .992)), 0.6, 780, 0.8, "To Unauthorized Persons", "1942-45", "Office of War Information", NARA),
	"owl": ("\"Silence means security\" - NARA - 513744.jpg", ((.012, .01), (.995, .014), (.988, .985), (.012, .99)), 0.7, 780, 0.74, "A Wise Old Owl", "1941-45", "War Department", NARA),
	"silence": ("Silence Means Security - NARA - 515419.jpg", ((.015, .015), (.985, .012), (.985, .975), (.02, .985)), 0.85, 780, 0.8, "Silence Means Security", "1943", "War Department", NARA),
	"finger": ("SILENCE MEANS SECURITY - NARA - 515420.jpg", ((.03, .02), (.955, .02), (.955, .985), (.035, .988)), 0.75, 780, 0.8, "Silence Means Security", "1943", "War Department", NARA),
	"key": ("A Key to Victory - NARA - 513592.jpg", ((.012, .012), (.985, .01), (.985, .982), (.015, .99)), 0.8, 780, 0.72, "Lock Your Lips", "1941-45", "U.S. Army, VI Corps", NARA),
	"serve": ("SERVE IN SILENCE - DO NOT REVEAL MILITARY INFORMATION - NARA - 515374.jpg", (.014, .018, .986, .982), 0.85, 520, 0.36, "Serve in Silence", "1941-45", "War Department", NARA),
	"song": ("Silence means security.jpg", (.034, .096, .963, .763), 0.35, 320, 0.3, "The Song Hasn't Changed", "1947", "Manhattan District and Atomic Energy Commission", NARA),
	"warning": ("NTS - Warning handbill.jpg", (.01, .01, .99, .99), 0.6, 780, 0.42, "Warning", "1951", "Atomic Energy Commission", "Nevada Test Site Guide"),
	"survival": ("SurvivalUnderAtomicAttack.jpg", (.008, .008, .992, .992), 0, 780, 0.5, "Survival Under Atomic Attack", "1950", "Civil Defense Office", "Wikimedia Commons"),
	"shelter": ("Metal Civil Defense sign; Yellow & black; attachment holes in corners; adhesive strips on back; Triple-triangle civil defense (cee153dc-40fd-4090-9290-b0d526768a9f).jpg", ((.279, .042), (.742, .066), (.681, .866), (.3, .853)), 0.3, 560, 0.5, "Fallout Shelter", "1961", "Office of Civil Defense", "Hot Springs National Park"),
	"guard": ("\"Keep Guard in Place\" - NARA - 514784.jpg", ((.005, .008), (.993, .008), (.985, .985), (.008, .985)), 0.85, 780, 0.8, "Keep Guard in Place", "1941-45", "Navy Department", NARA),
	"eyes": ("\"Keep your eyes on your work\" - NARA - 514824.jpg", ((.01, .012), (.985, .02), (.982, .985), (.016, .99)), 0.8, 780, 0.8, "Keep Your Eyes on Your Work", "1941-45", "Navy Department", NARA),
	"goggles": ("\"WEAR YOUR GOGGLES OR CHOOSE YOUR GLASS EYES WHILE YOU CAN SEE THEM\" - NARA - 516091.jpg", ((.012, .022), (.988, .017), (.983, .978), (.012, .983)), 0.55, 780, 0.8, "Wear Your Goggles", "1941-45", "Navy Department", NARA),
	"ventilation": ("\"VENTILATION SAVES LIVES\" - NARA - 515963.jpg", ((.012, .014), (.988, .012), (.983, .983), (.012, .983)), 0.6, 780, 0.8, "Ventilation Saves Lives!", "1941-45", "Navy Department", NARA),
	"switch": ("\"WHEN NO PROVISION IS MADE FOR LOCKING THE SWITCH\" - NARA - 516142.jpg", ((.018, .017), (.987, .014), (.987, .983), (.022, .987)), 0.6, 780, 0.8, "Locking the Switch", "1941-45", "Navy Department", NARA),
	"ground": ("\"Ground all Electric Tools for Safety to Avoid Electric Shock, Attach Ground First\" - NARA - 516303.jpg", ((.012, .01), (.98, .014), (.98, .98), (.014, .988)), 0.85, 780, 0.76, "Attach Ground First", "1941-45", "Navy Department", NARA),
	"running": ("RUNNING IN WORK AREAS IS STRICTLY FORBIDDEN - NARA - 515317.jpg", ((.013, .016), (.98, .019), (.975, .98), (.013, .98)), 0.85, 780, 0.8, "Running Is Strictly Forbidden", "1941-45", "Navy Department", NARA),
	"ladders": ("\"Make ladders secure\" - NARA - 514957.jpg", ((.008, .013), (.986, .013), (.981, .98), (.013, .98)), 0.85, 780, 0.76, "Make Ladders Secure", "1941-45", "Navy Department", NARA),
	"cylinders": ("\"Handle with Care\" - NARA - 514435.jpg", ((.023, .018), (.981, .016), (.976, .98), (.018, .98)), 0.85, 780, 0.76, "Handle with Care!", "1941-45", "Navy Department", NARA),
	"swivel": ("PEOPLE WHO STAND ON SWIVEL CHAIRS END UP IN WHEEL CHAIRS - NARA - 515172.jpg", ((.016, .02), (.98, .015), (.98, .98), (.019, .98)), 0.85, 780, 0.76, "People Who Stand on Swivel Chairs", "1941-45", "Veterans Administration", NARA),
	"tilted": ("THE FLOOR IS FOR WALKING NOT TO BREAK A FALL - NARA - 515595.jpg", ((.033, .025), (.97, .03), (.97, .97), (.025, .97)), 0.85, 780, 0.76, "The Floor Is for Walking", "1941-43", "U.S. Compensation Commission", NARA),
	"horse": ("\"It's Plain Horse Sense\" - NARA - 514657.jpg", ((.022, .014), (.98, .014), (.97, .98), (.02, .98)), 0.6, 780, 0.8, "It's Plain Horse Sense", "1941-45", "U.S. Government Printing Office", NARA),
	"pickup": ("\"Correct Pick-up Avoid Hernia\" - NARA - 514086.jpg", ((.014, .016), (.98, .014), (.98, .975), (.014, .98)), 0.85, 540, 0.5, "Correct Pick-up", "1941-45", "U.S. Public Health Service", NARA),
}
PHOTOS = {
	"avrocar_top": ("A-26418-007", (.008, .008, .992, .992), 0, 540, 0.42, "Avrocar VZ-9, from Above", "1960", "NASA Ames", NASA),
	"avrocar_tunnel": ("A-26418-023", (.008, .008, .992, .992), 1, 540, 0.42, "Avrocar VZ-9 in the Wind Tunnel", "1960", "NASA Ames", NASA),
	"avrocar_shop": ("A-26418-001", (.008, .008, .992, .992), 1, 660, 0.56, "Avrocar VZ-9 in the Shop", "1960", "NASA Ames", NASA),
	"v173": ("Zimmerman V-173 - GPN-2000-001241.jpg", (.008, .008, .992, .985), 1, 520, 0.36, "Vought V-173, the Flying Pancake", "1941", "NACA Langley", NASA),
	"telescope": ("330-PS-1101 (USN 708096) (19326569941).jpg", (.008, .008, .992, .992), 1, 660, 0.54, "Navy Radio Telescope", "1951", "Naval Research Laboratory", NARA),
	"eniac": ("Classic shot of the ENIAC (full resolution).jpg", (.008, .008, .992, .992), 1, 510, 0.42, "ENIAC", "1946", "U.S. Army", "U.S. Army"),
	"univac": ("GRC-1955-C-39782", (.008, .008, .992, .992), 1, 510, 0.42, "ERA 1103 Computer", "1955", "NACA Lewis", NASA),
	"control": ("GRC-1948-C-21873", (.008, .008, .992, .985), 1, 510, 0.42, "Central Control Room", "1948", "NACA Lewis", NASA),
	"rocket_control": ("GRC-1957-C-45021", (.008, .008, .992, .992), 1, 510, 0.42, "Rocket Test Control Room", "1957", "NACA Lewis", NASA),
	"vanes": ("GRC-1944-C-03991", (.008, .008, .992, .992), 1, 510, 0.46, "Turning Vanes, Altitude Wind Tunnel", "1944", "NACA Lewis", NASA),
	"compressor": ("GRC-1955-C-39730", (.008, .008, .992, .992), 1, 510, 0.42, "Wind Tunnel Compressor Blades", "1955", "NACA Lewis", NASA),
	"centrifuge": ("g60-02461", (.008, .008, .992, .992), 1, 510, 0.42, "Navy Centrifuge, Johnsville", "1960", "NASA", NASA),
	"gimbals": ("GRC-1960-C-53137", (.008, .008, .992, .992), 1, 510, 0.46, "Gimbal Rig", "1960", "NASA Lewis", NASA),
	"launch": ("66p-0631", (.008, .008, .99, .988), 1, 510, 0.46, "Bumper V-2 Launch", "1950", "U.S. Army", NASA),
	"manometers": ("GRC-1951-C-27175", (.008, .008, .992, .992), 1, 510, 0.42, "Manometer Boards", "1951", "NACA Lewis", NASA),
	"reactor": ("GRC-1961-C-55813", (.02, .22, .98, .8), 0, 420, 0.34, "Reactor Control Room, Plum Brook", "1961", "NASA Lewis", NASA),
}

def get(url: str) -> bytes:
	"""Fetches one address, and waits as long as the server asks."""
	for tries in range(60):
		try:
			return urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=90).read()
		except urllib.error.HTTPError as error:
			if error.code not in (429, 503):
				raise
			time.sleep(min(int(error.headers.get("Retry-After") or 5), 900) + 1)
		except OSError:
			time.sleep(5)
	raise RuntimeError("no answer from " + url)


def ask_commons(query: dict) -> dict:
	return next(iter(json.loads(get("https://commons.wikimedia.org/w/api.php?" + urllib.parse.urlencode(query)))["query"]["pages"].values()))["imageinfo"][0]


def from_commons(name: str, title: str) -> tuple[Path, dict]:
	picture, note = CACHE / f"{name}.img", CACHE / f"{name}.json"
	if not note.exists():
		query = dict(format="json", action="query", titles="File:" + title, prop="imageinfo", iiprop="url|size|extmetadata", iiurlwidth=WIDE)
		found = ask_commons(query)
		if found["width"] <= WIDE: # Commons hands out its smaller copies much more freely than whole files.
			found = ask_commons({**query, "iiurlwidth": next(size for size in (960, 500, 330) if size < found["width"])})
		about = {key: re.sub(r"<[^>]*>|\s+", " ", str(value["value"])).strip() for key, value in found["extmetadata"].items()}
		picture.write_bytes(get(found["thumburl"]))
		note.write_text(json.dumps({"license": about.get("LicenseShortName", ""), "artist": about.get("Artist", ""), "about": about.get("ImageDescription", "")[:600], "page": COMMONS + urllib.parse.quote(title.replace(" ", "_"))}))
	about = json.loads(note.read_text())
	assert about["license"] in ("Public domain", "CC0"), (name, about["license"])
	return picture, about


def from_nasa(name: str, number: str) -> tuple[Path, dict]:
	picture, note = CACHE / f"{name}.img", CACHE / f"{name}.json"
	if not note.exists():
		found = json.loads(get("https://images-api.nasa.gov/search?nasa_id=" + number))["collection"]["items"][0]["data"][0]
		files = [item["href"] for item in json.loads(get("https://images-api.nasa.gov/asset/" + number))["collection"]["items"]]
		best = next(href for size in ("~large.jpg", "~orig.jpg", "~medium.jpg") for href in files if href.endswith(size))
		picture.write_bytes(get(urllib.parse.quote(best.replace("http:", "https:"), safe=":/~")))
		note.write_text(json.dumps({"license": "Public domain", "artist": found.get("secondary_creator") or found.get("photographer") or "", "about": found.get("description", "")[:600], "page": "https://images.nasa.gov/details/" + number}))
	return picture, json.loads(note.read_text())


def straighten(picture: Image.Image, corners: tuple) -> Image.Image:
	"""Cuts out the part between the corners: left, top, right and bottom as parts of the whole, or four points clockwise from the top left."""
	w, h = picture.size
	if len(corners) == 4 and not isinstance(corners[0], tuple):
		left, top, right, bottom = corners
		return picture.crop((round(left * w), round(top * h), round(right * w), round(bottom * h)))
	a, b, c, d = [(x * w, y * h) for x, y in corners]
	wide, tall = round((np.hypot(b[0] - a[0], b[1] - a[1]) + np.hypot(c[0] - d[0], c[1] - d[1])) / 2), round((np.hypot(d[0] - a[0], d[1] - a[1]) + np.hypot(c[0] - b[0], c[1] - b[1])) / 2)
	return picture.transform((wide, tall), Image.QUAD, (*a, *d, *c, *b), Image.BICUBIC)


def freshen(picture: Image.Image, amount: float) -> Image.Image:
	"""Undoes some of a faded slide's color cast, by stretching each color to old paper and old ink."""
	pixels = np.asarray(picture).astype(float)
	low, high = np.percentile(pixels, 1, axis=(0, 1)), np.percentile(pixels, 98.5, axis=(0, 1))
	paper, ink = np.array([238, 230, 211]), np.array([24, 22, 24])
	stretched = ink + (pixels - low) / np.maximum(high - low, 40) * (paper - ink)
	return Image.fromarray(np.clip(pixels + (stretched - pixels) * amount, 0, 255).astype(np.uint8))


def pack(sizes: list[tuple[str, int, int]], high: int = SHEET) -> list[dict[str, tuple[int, int]]]:
	"""Places on sheets, each in the free corner that it fits best."""
	sheets: list[dict[str, tuple[int, int]]] = []
	left = sorted(sizes, key=lambda one: -max(one[1], one[2]))
	while left:
		free, placed, over = [(0, 0, SHEET, high)], {}, []
		for name, w, h in left:
			fits = [(min(fw - w, fh - h), y, x) for x, y, fw, fh in free if fw >= w and fh >= h]
			if not fits:
				over.append((name, w, h))
				continue
			_, y, x = min(fits)
			placed[name] = (x, y)
			rest = []
			for fx, fy, fw, fh in free:
				if x >= fx + fw or x + w <= fx or y >= fy + fh or y + h <= fy:
					rest.append((fx, fy, fw, fh))
					continue
				rest += [(fx, fy, x - fx, fh)] * (x > fx) + [(x + w, fy, fx + fw - x - w, fh)] * (x + w < fx + fw)
				rest += [(fx, fy, fw, y - fy)] * (y > fy) + [(fx, y + h, fw, fy + fh - y - h)] * (y + h < fy + fh)
			rest = list(dict.fromkeys(rest))
			free = [a for a in rest if not any(a != c and a[0] >= c[0] and a[1] >= c[1] and a[0] + a[2] <= c[0] + c[2] and a[1] + a[3] <= c[1] + c[3] for c in rest)]
		assert placed, left
		sheets.append(placed)
		left = over
	return sheets


def main() -> None:
	CACHE.mkdir(parents=True, exist_ok=True)
	(ROOT / FOLDER).mkdir(parents=True, exist_ok=True)
	index, rows = {}, []
	for kind, prints in (("poster", POSTERS), ("photo", PHOTOS)):
		pictures = {}
		for name, (source, corners, amount, high, tall, title, year, maker, holder) in prints.items():
			file, about = from_commons(name, source) if "." in source[-5:] else from_nasa(name, source)
			picture = freshen(straighten(Image.open(file).convert("RGB"), corners), amount)
			if kind == "photo" and amount: # Silver prints, a little warm.
				picture = Image.merge("RGB", [picture.convert("L").point([min(255, round(v * by)) for v in range(256)]) for by in (1.0, 0.975, 0.92)])
			high = min(high, picture.height)
			pictures[name] = picture.resize((round(picture.width * high / picture.height), high), Image.LANCZOS)
			index[name] = {"kind": kind, "title": title, "year": year, "maker": maker, "holder": holder,
				"size": [round(tall * picture.width / picture.height, 3), tall]}
			rows.append([name, f"{title} ({year}). {holder}", about["page"], maker, about["license"] if about["license"] == "CC0" else "Public domain (work of the US government)"])
		for number, places in enumerate(pack([(name, p.width + 2 * PAD, p.height + 2 * PAD) for name, p in pictures.items()])):
			sheet = f"{kind}s_{number + 1}"
			across = max(x + pictures[n].width + 2 * PAD for n, (x, y) in places.items())
			down = max(y + pictures[n].height + 2 * PAD for n, (x, y) in places.items())
			full = Image.new("RGB", (SHEET, SHEET if down > SHEET / 2 else SHEET // 2), "#8a8272")
			for name, (x, y) in places.items():
				full.paste(Image.fromarray(np.pad(np.asarray(pictures[name]), ((PAD, PAD), (PAD, PAD), (0, 0)), "edge")), (x, y))
				index[name] |= {"sheet": sheet, "at": [x + PAD, y + PAD, pictures[name].width, pictures[name].height], "of": list(full.size)}
			full.save(ROOT / FOLDER / f"{sheet}.webp", quality=88, method=6)
			print(sheet, len(places), "pictures", across, down)
	(ROOT / "data/secret_lab").mkdir(exist_ok=True)
	(ROOT / "data/secret_lab/prints.json").write_text("{\n" + ",\n".join(f"  {json.dumps(n)}: {json.dumps(v, ensure_ascii=False)}" for n, v in index.items()) + "\n}\n")
	table = ROOT / "docs/assets.csv"
	new = io.StringIO()
	csv.writer(new, lineterminator="\n").writerows([[f"{FOLDER}/{index[name]['sheet']}.webp ({name})", *rest] for name, *rest in rows])
	table.write_text("".join(l for l in table.read_text().splitlines(True) if FOLDER + "/p" not in l) + new.getvalue())


if __name__ == "__main__":
	main()
