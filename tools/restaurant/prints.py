#!/usr/bin/env python3
"""Prepares the posters and prints in the restaurant. tools/restaurant/prints.py [CACHE_FOLDER]

Every one is real, from about 1885 to 1914. The scans come from museums and libraries, and the
script stops if one doesn't say that its scan is free to share. It trims them, packs them on a few
sheets, art/textures/rest_prints/*.webp, and writes where each landed, its size and its words
in data/restaurant/prints.json, for game/props/restaurant/prints/. Sources and licences go in
docs/assets.csv. Needs Pillow. Scans are kept in the cache folder, so a second run asks nobody.
"""
import csv, fcntl, io, json, sys, time, urllib.request
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CACHE = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/restaurant_prints")
FOLDER = "art/textures/rest_prints"
SIZE = 2048 # Pixels along a sheet.
PAD = 6
aic, cma, loc = (lambda n: ("aic", str(n))), (lambda n: ("cma", str(n))), (lambda n: ("loc", str(n)))
rijks, haeckel = (lambda n: ("rijks", str(n))), (lambda n: ("haeckel", str(n)))
CHERET, STEINLEN, LAUTREC, LIVEMONT = "Jules Chéret", "Théophile Alexandre Steinlen", "Henri de Toulouse-Lautrec", "Privat-Livemont"
CAPPIELLO, BONNARD = "Leonetto Cappiello", "Pierre Bonnard"

# Id: sheet, longer side in pixels, scan, trim, height in meters, title, artist, year, one plain sentence about it.
# Trim is left, top, right and bottom as parts of the scan, or four corners (from the top left, clockwise)
# that straighten a crooked photograph.
WHOLE = (.012, .01, .988, .99)
PRINTS = {
	# For guests.
	"chat_noir": ("front", 1000, rijks(200463545), (.016, .012, .963, .958), 1.35, "Tournée du Chat Noir", STEINLEN, "1896", "Steinlen drew this for a tour by the Chat Noir cabaret, which closed a year later."),
	"absinthe": ("front", 1000, loc(2004666053), ((.115, .043), (.878, .054), (.857, .912), (.092, .902)), 1.25, "Absinthe J. Édouard Pernot", CAPPIELLO, "about 1902", "This is an advertisement for absinthe, which France banned in 1915."),
	"moulin_rouge": ("front", 1000, rijks(200438286), (.036, .026, .965, .974), 1.7, "Moulin Rouge, La Goulue", LAUTREC, "1891", "This was Toulouse-Lautrec's first poster, made when he was twenty-seven."),
	"divan_japonais": ("front", 1000, rijks(200398741), (.032, .022, .97, .978), .8, "Divan Japonais", LAUTREC, "1893", "The singer on the stage is Yvette Guilbert."),
	"bruant": ("folder_1", 640, aic(13598), (.048, .032, .96, .968), .82, "Bruant au Mirliton", LAUTREC, "1893", "Bruant insulted his customers, and they still came back."),
	"zodiaque": ("front", 1000, aic(111986), (.02, .022, .98, .975), .63, "Zodiaque", "Alphonse Mucha", "1896", "This is a calendar with the signs of the zodiac."),
	"france_champagne": ("front", 1000, aic(116238), (.018, .018, .985, .985), .78, "France-Champagne", BONNARD, "1891", "Bonnard was paid one hundred francs for this poster and gave up the law."),
	"jardin_de_paris": ("front", 1000, rijks(200438295), (.041, .026, .958, .963), 1.24, "Jardin de Paris", CHERET, "1890", "This summer garden was run by the owners of the Moulin Rouge."),
	"palais_de_glace": ("guests", 1000, aic(218856), (.015, .013, .972, .985), 1.24, "Palais de Glace", CHERET, "1893", "This poster is for an indoor ice rink, which is now a theater."),
	"odette_dulac": ("guests", 1000, loc(2004675144), ((.135, .08), (.888, .069), (.895, .902), (.147, .908)), 1.3, "Odette Dulac", CAPPIELLO, "1903", "Odette Dulac was a singer who later wrote novels and made sculpture."),
	"diaphane": ("guests", 1000, rijks(200438290), (.041, .04, .944, .965), 1.23, "La Diaphane", CHERET, "1890", "This is an advertisement for a rice powder with Sarah Bernhardt's name."),
	"boldoot": ("guests", 1000, aic(16876), (.02, .015, .98, .985), .71, "J.C. Boldoot, Eau de Cologne", LIVEMONT, "about 1899", "Privat-Livemont, a Belgian, drew this for a perfumer in Amsterdam."),
	"heure_du_silence": ("guests", 900, cma(79261), WHOLE, .7, "L'Heure du silence", "Henri Meunier", "1897", "The title means \"The Hour of Silence.\""),
	"van_houten": ("guests", 1000, rijks(200445344), (.035, .02, .97, .98), 1.5, "Van Houten's Cocoa", LIVEMONT, "1897", "This advertisement for cocoa is in English."),
	"sagot": ("guests", 1000, cma(148502), WHOLE, 2.45, "Librairie Ed. Sagot", CHERET, "1891", "The Sagot shop sold posters, and this one gives its address."),
	"amandines": ("guests", 1000, loc(2004665774), ((.12, .11), (.842, .105), (.837, .922), (.118, .917)), 1.35, "Amandines de Provence", CAPPIELLO, "about 1900", "The amandines won a silver medal at the Paris Exposition of 1900."),
	# For the people who work here.
	"marquet": ("back", 768, rijks(200438288), (.04, .027, .968, .968), 1.21, "Encre L. Marquet", "Eugène Grasset", "1892", "This ink was advertised as \"the best of all inks.\""),
	"etendard": ("back", 700, loc(2004675012), ((.153, .118), (.852, .106), (.868, .894), (.167, .903)), 1.24, "L'Étendard Français, bicycles", CHERET, "1891", "The bicycles cost fifty francs on delivery and twenty-five francs a month."),
	"consomme": ("back", 768, loc(2004665789), ((.148, .135), (.828, .122), (.855, .903), (.165, .914)), 1.25, "L'Excellent, beef consommé", "Georges Meunier", "1895", "This consommé was advertised as \"the only one fresh every day.\""),
	"ferrari": ("back", 768, loc(2004665779), ((.093, .13), (.926, .131), (.929, .882), (.091, .883)), .95, "Ferrari, noodles and macaroni", CAPPIELLO, "about 1902", "This is an advertisement for noodles and macaroni."),
	"lait": ("back", 700, rijks(200541743), (.033, .025, .968, .965), 1.38, "Lait pur stérilisé", STEINLEN, "1894", "The girl is Colette, the artist's daughter."),
	"klaus": ("back", 768, loc(2005693044), ((.012, .012), (.985, .01), (.988, .992), (.012, .992)), 1.4, "Chocolat Klaus", CAPPIELLO, "1903", "Customers began to ask for the red horse instead of for Klaus."),
	"petit_coquin": ("back", 640, loc(2004665790), ((.155, .147), (.805, .141), (.797, .892), (.148, .887)), 1.3, "Le Petit Coquin", CAPPIELLO, "about 1900", "The name of this dessert means \"the little rascal.\""),
	"chocolats": ("back", 640, cma(124709), WHOLE, .8, "Compagnie Française des Chocolats", STEINLEN, "1895", "Steinlen drew his daughter Colette in this advertisement too."),
	"bodiniere": ("back", 700, aic(16858), (.015, .015, .982, .98), .6, "Exposition à la Bodinière", STEINLEN, "1894", "Steinlen made this poster for an exhibition of his own work."),
	"assommoir": ("back", 700, rijks(200415540), (.035, .025, .972, .967), 1.5, "L'Assommoir", STEINLEN, "1900", "This poster is for a play based on Zola's novel about drinking."),
	"shells": ("back", 640, haeckel(272), (.012, .01, .962, .985), .42, "Acephala", "Ernst Haeckel", "1904", "This plate from a book by Haeckel shows clams and their relatives."),
	"decapoda": ("back", 640, haeckel(426), WHOLE, .42, "Decapoda", "Ernst Haeckel", "1904", "This plate from a book by Haeckel shows crabs and shrimp."),
	"fishes": ("back", 640, haeckel(432), (.012, .01, .955, .985), .42, "Teleostei", "Ernst Haeckel", "1904", "This plate from a book by Haeckel shows bony fish and their scales."),
	# In the folder.
	"vin_mariani": ("folder_1", 640, rijks(200438292), (.03, .032, .965, .972), 1.24, "Vin Mariani", CHERET, "1894", "This wine was made with coca leaves, and the Pope gave it a medal."),
	"dubonnet": ("folder_1", 640, loc(2004665793), ((.168, .143), (.806, .139), (.811, .859), (.173, .864)), 1.24, "Quinquina Dubonnet", CHERET, "1895", "The white cat belonged to Madame Dubonnet."),
	"pantomimes": ("folder_1", 640, rijks(200438291), (.035, .03, .96, .97), 1.24, "Pantomimes Lumineuses", CHERET, "1892", "These moving pictures were shown three years before the Lumière brothers' films."),
	"magie_noire": ("folder_1", 640, cma(153491), WHOLE, 1.17, "Musée Grévin, Magie Noire", CHERET, "1887", "This poster is for a daily magic show at the Musée Grévin, a wax museum."),
	"saxoleine": ("folder_1", 600, cma(167973), WHOLE, 1.24, "Saxoléine", CHERET, "1895", "This lamp oil was sold as a safe kind that did not catch fire."),
	"poncelet": ("folder_1", 640, cma(153490), (.05, .035, .948, .957), 1.27, "Pastilles Poncelet", CHERET, "1896", "These cough drops cost one and a half francs for a hundred."),
	"casino": ("folder_1", 600, loc(2004675146), ((.18, .138), (.808, .137), (.806, .845), (.18, .846)), 1.24, "Casino de Paris", CHERET, "1891", "The entrance fee was two francs."),
	"jane_avril": ("folder_1", 640, aic(67170), (.035, .028, .965, .967), 1.24, "Jane Avril", LAUTREC, "1893", "Jane Avril ordered this poster herself."),
	"revue_blanche": ("folder_1", 640, aic(13606), (.015, .013, .985, .972), 1.25, "La Revue blanche", LAUTREC, "1895", "Misia Natanson is skating, but her skates are not shown."),
	"sescau": ("folder_2", 640, aic(11136), WHOLE, .61, "P. Sescau, Photographer", LAUTREC, "1896", "The photographer is under the cloth of his camera."),
	"revue_bonnard": ("folder_2", 600, cma(167974), WHOLE, .8, "La Revue blanche", BONNARD, "1894", "The wall behind the figures is covered with posters."),
	"salon_des_cent": ("folder_2", 600, rijks(200280592), (.055, .038, .945, .965), .61, "Salon des Cent", BONNARD, "1896", "The Salon des Cent met at the office of a magazine."),
	"cheron": ("folder_2", 640, rijks(200415541), (.022, .02, .975, .97), 1.97, "Clinique Chéron", STEINLEN, "1905", "This is an advertisement for a vet's clinic."),
	"guilbert": ("folder_2", 700, rijks(200417502), (.062, .028, .935, .98), 1.87, "Yvette Guilbert", STEINLEN, "1894", "The singer Yvette Guilbert was known for her long black gloves."),
	"menu_tarnais": ("folder_2", 600, cma(79389), WHOLE, .33, "Menu, Dîner des Tarnais", LAUTREC, "1896", "Toulouse-Lautrec drew this menu with an elephant for a dinner."),
	"menu_angelus": ("folder_2", 640, cma(79095), WHOLE, .3, "Menu, Angelus", CAPPIELLO, "1911", "This blank menu advertises a liqueur."),
	"menu_haarzuylens": ("folder_2", 600, rijks(200277975), (.042, .038, .952, .968), .194, "Menu, Château de Haarzuylens", "Joseph Cuypers", "1896", "This menu was made for lunch at a castle in the Netherlands."),
	"menu_chess": ("folder_2", 600, rijks(200810205), ((.11, .058), (.901, .071), (.887, .944), (.096, .931)), .164, "Menu with chess pieces", "Artist unknown", "about 1905", "This menu may have been made for a chess club."),
}


def get(url, accept="*/*"):
	time.sleep(1) # These are free services. Go gently.
	for tries in range(4):
		try:
			return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0", "Accept": accept}), timeout=90).read()
		except OSError:
			if tries == 3:
				raise
			time.sleep(15)


def linked(url):
	"""One record of the Rijksmuseum's linked data."""
	return json.loads(get(url.replace("https://id.", "https://data."), "application/ld+json"))


def look_up(museum, number):
	"""The address of a scan, its own page, what the source calls it and its licence. Stops if it isn't free."""
	if museum == "aic":
		d = json.loads(get(f"https://api.artic.edu/api/v1/artworks/{number}?fields=title,date_display,is_public_domain,image_id"))["data"]
		assert d["is_public_domain"], number
		return f"https://www.artic.edu/iiif/2/{d['image_id']}/full/843,/0/default.jpg", f"https://www.artic.edu/artworks/{number}", "Art Institute of Chicago", "CC0 (public domain)"
	if museum == "cma":
		d = json.loads(get(f"https://openaccess-api.clevelandart.org/api/artworks/{number}"))["data"]
		assert d["share_license_status"] == "CC0", number
		return d["images"]["print"]["url"], d["url"], "Cleveland Museum of Art", "CC0"
	if museum == "loc":
		d = json.loads(get(f"https://www.loc.gov/pictures/item/{number}/?fo=json"))
		assert d["item"]["rights_information"].startswith("No known restrictions on publication"), number
		return d["resources"][0]["large"], f"https://www.loc.gov/pictures/item/{number}/", "Library of Congress", "Public domain (no known restrictions on publication)"
	if museum == "rijks":
		thing = linked(f"https://id.rijksmuseum.nl/{number}")
		seen = linked(thing["shows"][0]["id"])
		assert any("creativecommons.org/publicdomain/" in kind["id"] for right in seen["subject_to"] for kind in right["classified_as"]), number
		scan = linked(seen["digitally_shown_by"][0]["id"])["access_point"][0]["id"]
		return scan.replace("full/max", "full/1300,"), f"https://id.rijksmuseum.nl/{number}", "Rijksmuseum, Amsterdam", "Public domain (Public Domain Mark)"
	return f"https://archive.org/download/kunstformenderna00haec/page/n{number}_w1300.jpg", "https://archive.org/details/kunstformenderna00haec", "Kunstformen der Natur, Internet Archive", "Public domain (published 1904, author died 1919)"


def fetch(name, source):
	scan, note = CACHE / f"{name}.jpg", CACHE / f"{name}.json"
	if not note.exists() or not scan.exists():
		print("fetching", name, flush=True)
		url, *row = look_up(*source)
		scan.write_bytes(get(url))
		note.write_text(json.dumps(row))
	picture = Image.open(scan).convert("RGB")
	if source[0] == "haeckel": # The scans made old paper greenish.
		picture = picture.convert("RGB", (.95, 0, 0, 0, 0, .915, 0, 0, 0, 0, .95, 0))
	return picture, json.loads(note.read_text())


def trim(picture, by):
	w, h = picture.size
	if not isinstance(by[0], tuple):
		return picture.crop((round(by[0] * w), round(by[1] * h), round(by[2] * w), round(by[3] * h)))
	(ax, ay), (bx, by_), (cx, cy), (dx, dy) = [(x * w, y * h) for x, y in by]
	return picture.transform((round((bx - ax + cx - dx) / 2), round((dy - ay + cy - by_) / 2)), Image.QUAD, (ax, ay, dx, dy, cx, cy, bx, by_), Image.BICUBIC)


def pack(boxes):
	"""Places for boxes (name, w, h) on one sheet. Maximal rectangles, best short side."""
	for order in (lambda q: -max(q[1], q[2]), lambda q: -q[2], lambda q: -q[1], lambda q: -q[1] * q[2]):
		free, placed = [(0, 0, SIZE, SIZE)], {}
		for name, w, h in sorted(boxes, key=order):
			fits = [(min(fw - w, fh - h), y, x) for x, y, fw, fh in free if fw >= w and fh >= h]
			if not fits:
				break
			_, y, x = min(fits)
			placed[name], rest = (x, y), []
			for fx, fy, fw, fh in free:
				if x >= fx + fw or x + w <= fx or y >= fy + fh or y + h <= fy:
					rest.append((fx, fy, fw, fh))
					continue
				rest += [r for r in ((fx, fy, x - fx, fh), (x + w, fy, fx + fw - x - w, fh), (fx, fy, fw, y - fy), (fx, y + h, fw, fy + fh - y - h)) if r[2] > 0 and r[3] > 0]
			rest = list(dict.fromkeys(rest))
			free = [a for a in rest if not any(a != b and a[0] >= b[0] and a[1] >= b[1] and a[0] + a[2] <= b[0] + b[2] and a[1] + a[3] <= b[1] + b[3] for b in rest)]
		if len(placed) == len(boxes):
			return placed
	return None


def main():
	CACHE.mkdir(parents=True, exist_ok=True)
	(ROOT / FOLDER).mkdir(parents=True, exist_ok=True)
	pictures, rows, index = {}, [], {}
	for name, (sheet, longest, source, by, tall, title, artist, year, line) in PRINTS.items():
		picture, (page, museum, licence) = fetch(name, source)
		picture = trim(picture, by)
		pictures[name] = picture
		index[name] = {"sheet": sheet, "size": [round(tall * picture.width / picture.height, 3), tall], "title": title, "artist": artist, "year": year, "line": line}
		rows.append([f"{FOLDER}/{sheet}.webp#{name}", f"{title} ({year}), {museum}", page, artist, licence])
	for sheet in dict.fromkeys(spec[0] for spec in PRINTS.values()):
		mine = [name for name in PRINTS if PRINTS[name][0] == sheet]
		for scale in range(100, 40, -2): # As large as fits.
			sizes = {n: tuple(round(side * PRINTS[n][1] * scale / 100 / max(pictures[n].size)) for side in pictures[n].size) for n in mine}
			placed = pack([(n, w + 2 * PAD, h + 2 * PAD) for n, (w, h) in sizes.items()])
			if placed:
				break
		full = Image.new("RGB", (SIZE, SIZE), "#8a7a5e")
		for n in mine:
			(x, y), (w, h) = placed[n], sizes[n]
			small = pictures[n].resize((w, h), Image.LANCZOS)
			full.paste(small.resize((w + 2 * PAD, h + 2 * PAD)), (x, y)) # Its own edge around it, for the smaller mipmaps.
			full.paste(small, (x + PAD, y + PAD))
			index[n]["at"] = [x + PAD, y + PAD, w, h]
		full.save(ROOT / f"{FOLDER}/{sheet}.webp", quality=86, method=6)
		print(sheet, len(mine), f"{scale}%", (ROOT / f"{FOLDER}/{sheet}.webp").stat().st_size // 1024, "KB")
	(ROOT / "data/restaurant").mkdir(exist_ok=True)
	(ROOT / "data/restaurant/prints.json").write_text(json.dumps(index, indent=1, ensure_ascii=False) + "\n")
	if "--no-table" in sys.argv:
		return
	with open(ROOT / "docs/assets.csv", "r+", newline="", encoding="utf-8") as table: # Adds only what is missing.
		fcntl.flock(table, fcntl.LOCK_EX)
		known = {row[0] for row in csv.reader(table) if row}
		table.seek(0, io.SEEK_END)
		csv.writer(table, lineterminator="\n").writerows(row for row in rows if row[0] not in known)


if __name__ == "__main__":
	main()
