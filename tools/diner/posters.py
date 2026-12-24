#!/usr/bin/env python3
"""Fetches the real old posters of the Comet Diner and packs them in sheets: tools/diner/posters.py

  tools/diner/posters.py [--fetch] [--have]
    --fetch downloads them again, instead of using the cache
    --have packs the ones already in the cache, and leaves the rest out

Every one is a true period piece that is free to pass on. Three kinds are used:
  - film posters printed in the United States without a copyright notice, or whose notice was
    never renewed after 28 years. The file's page at Wikimedia Commons says what was found on
    the paper or in the copyright catalog, and that reason goes in docs/assets.csv.
  - work made for the United States government, such as the WPA's posters.
  - posters so old that every right has run out.
A page whose licence no longer says so stops the script. Pictures from Commons are read from
the file's page, one every few seconds, because its API turns away shared addresses.

It writes art/textures/diner_signs/posters_<n>.webp, data/diner/signs_posters.json and the
rows in docs/assets.csv. To add one, give it a name here, and hang it with the prop kind
"diner_signs_poster" and "set": {"poster": name}. Needs Pillow.
"""
import csv, html, io, json, re, sys, time, urllib.error, urllib.parse, urllib.request
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CACHE = Path("/tmp/diner_posters")
FOLDER = "art/textures/diner_signs"
AGENT = "poster-fetch/1.0 (public domain picture downloader; python-urllib)"
SHEET = 2048
TALL, WIDE = 757, 480 # Height in dots of an upright poster and of one lying down.
GAP = 6
NO_MARK, NOT_RENEWED, GOVERNMENT, EXPIRED = "without a copyright notice", "the copyright was not renewed", "Federal Government", "copyright has expired"
SAID = {
	NO_MARK: "Public domain in the US: published there without a copyright notice",
	NOT_RENEWED: "Public domain in the US: published there before 1964 and its copyright was not renewed",
	GOVERNMENT: "Public domain: work of the US government",
	EXPIRED: "Public domain in the US: copyright expired",
}
# name: (where, id, reason the page must give, height in meters, title, who and when, a line about it)
FILM = 1.04
POSTERS = {
	"arous": ("commons", "The-Brain-from-Planet-Arous.jpg", NO_MARK, FILM, "The Brain from Planet Arous", "Howco International, 1957", "Brand new this month. The brain floats, and it has plans."),
	"end": ("commons", "Beginningoftheend.jpg", NO_MARK, FILM, "Beginning of the End", "Republic Pictures, 1957", "Giant grasshoppers come to Chicago. Some of them climbed a postcard of it."),
	"radar_men": ("commons", "Radarmen2.jpg", NO_MARK, FILM, "Radar Men from the Moon", "Republic Pictures, back in theaters in 1957", "Twelve chapters. The hero flies by the knobs on his chest."),
	"yuma": ("commons", "3_10_to_Yuma_(1957_film_poster).jpg", NOT_RENEWED, FILM, "3:10 to Yuma", "Columbia Pictures, 1957", "One man, one prisoner and one train. It came out in August."),
	"outlaws": ("commons", "Hell_Canyon_Outlaws_poster.jpg", NO_MARK, FILM, "Hell Canyon Outlaws", "Republic Pictures, 1957", "It opened two days after tonight."),
	"earth": ("commons", "The_Day_the_Earth_Stood_Still_(1951_poster).jpeg", NOT_RENEWED, FILM, "The Day the Earth Stood Still", "Twentieth Century-Fox, 1951", "A visitor lands in Washington and asks everybody to behave."),
	"worlds": ("commons", "The_War_of_the_Worlds_(1953_film_poster).jpg", NOT_RENEWED, FILM, "The War of the Worlds", "Paramount Pictures, 1953", "The Martian machines hang from wires. Look closely and you can see them."),
	"planet": ("commons", "Forbiddenplanetposter.jpg", NOT_RENEWED, FILM, "Forbidden Planet", "Metro-Goldwyn-Mayer, 1956", "In the film the robot never carries anyone off. He makes dresses."),
	"thing": ("commons", "The_Thing_From_Another_World_(1951_poster).jpg", NOT_RENEWED, FILM, "The Thing from Another World", "RKO Radio Pictures, 1951", "It ends with some advice: keep watching the skies."),
	"tobor": ("commons", "Tobor_the_Great_poster.jpg", NO_MARK, FILM, "Tobor the Great", "Republic Pictures, 1954", "Read his name backward."),
	"target": ("commons", "Target_Earth_poster_1954.jpg", NO_MARK, FILM, "Target Earth", "Allied Artists, 1954", "The film had one robot suit. It plays the whole army."),
	"zombies": ("commons", "Zombies_of_the_Stratosphere_poster.jpg", NO_MARK, FILM, "Zombies of the Stratosphere", "Republic Pictures, 1952", "One of the Martians is a young Leonard Nimoy."),
	"monster": ("commons", "Robot_Monster.jpg", NO_MARK, FILM, "Robot Monster", "Astor Pictures, 1953", "Shot in four days. The monster is a gorilla suit and a diving helmet."),
	"dinosaur": ("commons", "King_Dinosaur.jpg", NO_MARK, FILM, "King Dinosaur", "Lippert Pictures, 1955", "The king is played by an iguana."),
	"snatchers": ("commons", "Invasion_of_the_Body_Snatchers_(1956_poster).jpg", NO_MARK, FILM, "Invasion of the Body Snatchers", "Allied Artists, 1956", "Everybody in town is still there. They are only a little different."),
	"rebel": ("commons", "Rebel_Without_a_Cause_(1955_poster).jpg", NOT_RENEWED, FILM, "Rebel Without a Cause", "Warner Bros., 1955", "The planetarium in it is a real one, in Los Angeles."),
	"blackboard": ("commons", "Blackboard_Jungle_(1955_poster).jpg", NOT_RENEWED, FILM, "Blackboard Jungle", "Metro-Goldwyn-Mayer, 1955", "It opens with \"Rock Around the Clock.\" People danced in the aisles."),
	"gun_crazy": ("commons", "Gun_Crazy_(1950_poster).jpg", NOT_RENEWED, FILM, "Gun Crazy", "United Artists, 1950", "The bank robbery was filmed in one shot from the back seat."),
	"doa": ("commons", "D.O.A._(1950_poster).jpg", NOT_RENEWED, FILM, "D.O.A.", "United Artists, 1950", "A man walks into a police station to report a murder. His own."),
	"hiker": ("commons", "The_Hitch-Hiker_(1953_poster).jpeg", NOT_RENEWED, FILM, "The Hitch-Hiker", "RKO Radio Pictures, 1953", "Directed by Ida Lupino. It is why nobody here stops for a thumb."),
	"stock_cars": ("commons", "1955_Chicago_Auto_Racing_stock_car_races_poster.jpg", NO_MARK, 0.72, "Stock car races", "Chicago Auto Racing, 1955", "Printed on cheap card and nailed to every pole in the county."),
	"foothill": ("commons", "Foothill_Drive-in_Ad_-_30_September_1957,_Rialto,_CA.jpg", NO_MARK, 0.42, "Foothill Drive-In", "San Bernardino Sun, September 30, 1957", "Cut out of a newspaper four days old. Mel likes to know the competition."),
	"hires": ("commons", "All_gone_Could_I_have_another_glass_of_that_Hires'_Rootbeer.jpg", EXPIRED, 0.62, "All gone", "The Charles E. Hires Co., 1894", "A root beer card from the age of drugstore fountains."),
	"motorboats": ("commons", "US_Coast_Guard_safety_for_motorboats_poster,_1956.jpg", GOVERNMENT, 0.62, "Wanted: Safe Motorboats", "United States Coast Guard, 1956", "The nearest lake is a long way down."),
	"yellowstone": ("loc", "2007676133", GOVERNMENT, 0.92, "Yellowstone National Park", "WPA for the National Park Service, 1938", "Silkscreened in Berkeley, a hundred or so at a time. Few were kept."),
	"grand_canyon": ("loc", "2007676131", GOVERNMENT, 0.92, "Grand Canyon National Park", "WPA for the National Park Service, 1938", "\"A free government service.\" The view is included."),
	"zion": ("loc", "2007676134", GOVERNMENT, 0.92, "Zion National Park", "WPA for the National Park Service, 1938", "The Great White Throne, in five inks."),
	"lassen": ("loc", "2007676132", GOVERNMENT, 0.92, "Lassen Volcanic National Park", "WPA for the National Park Service, 1938", "The volcano last went off in 1917."),
	"montana": ("loc", "96503125", GOVERNMENT, 0.9, "See America", "WPA for the United States Travel Bureau, about 1937", "Printed to get people out on the road. It worked."),
	"stop": ("loc", "98510235", GOVERNMENT, 0.84, "Can You Stop?", "WPA for the Iowa State Safety Council, about 1938", "How far a car runs on before it stops. The brakes are better now. The drivers are not."),
	"lunch": ("loc", "98517081", GOVERNMENT, 0.74, "A Good Lunch", "WPA school lunch program, about 1940", "Skip says a cheeseburger has all of these except the fruit."),
	"philadelphia": ("loc", "2004665782", None, 0.98, "Philadelphia. Go by Pennsylvania Railroad", "Pennsylvania Railroad, about 1955", "From New York it took an hour and a half."),
	"new_york": ("loc", "2011645088", NO_MARK, 0.98, "New York. Fly TWA", "Trans World Airlines, painted by David Klein, 1956", "Times Square, as somebody remembers it on the way home."),
	"panda": ("loc", "98513301", GOVERNMENT, 0.88, "Brookfield Zoo. By the \"L\"", "WPA Federal Art Project, Illinois, about 1938", "Take the elevated train. The panda will wait."),
	"hippo": ("loc", "96501239", GOVERNMENT, 0.88, "Information. Brookfield Zoo", "WPA Federal Art Project, Illinois, about 1938", "The hippo appears to have the information."),
	"elephant": ("loc", "94502738", GOVERNMENT, 0.88, "Visit the Zoo", "WPA Federal Art Project, Pennsylvania, about 1937", "Three inks and one elephant."),
	"heron": ("loc", "92500639", GOVERNMENT, 0.84, "Visit the Zoo", "WPA Federal Art Project, Pennsylvania, about 1937", "Two herons who have seen the rest of the zoo."),
	"zoo": ("loc", "94502736", GOVERNMENT, 0.84, "Visit the Zoo. Philadelphia", "WPA Federal Art Project, Pennsylvania, about 1937", "America's first zoo. He is not as slow as he looks."),
	"sea_cliff": ("loc", "98514124", GOVERNMENT, 0.92, "Just One Long Step to Sea Cliff, L.I.", "WPA Federal Art Project, New York, about 1939", "No mosquitos! It says so right there."),
	"milk": ("loc", "98518820", GOVERNMENT, 0.8, "Milk for Warmth", "WPA for the Cleveland Division of Health, 1941", "Ice cream is milk. That is Dot's whole argument."),
	"eat": ("loc", "98518333", GOVERNMENT, 0.8, "Eat These Every Day", "WPA, about 1941", "A cheeseburger covers more of this than you would think."),
	"ringling": ("loc", "2019634226", EXPIRED, 0.96, "Ringling Bros.", "Ringling Brothers circus, 1898", "Five brothers from Wisconsin. The lion holds their names."),
	"thurston": ("loc", "2014636958", None, 0.6, "Thurston, Master Magician. All Out of a Hat", "Strobridge or Otis lithograph, early 1900s", "Everybody in the picture came out of the hat, too."),
	"season": ("loc", "2004665781", None, 0.98, "Season's Best Way to Travel", "Pennsylvania Railroad, about 1955", "Up since last Christmas. Nobody wants to be the one to take it down."),
}


def get(url: str) -> bytes:
	for tries in range(9): # Waits as long as the server asks, which can be ten minutes.
		time.sleep(3)
		try:
			return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": AGENT}), timeout=60).read()
		except urllib.error.HTTPError as error:
			if error.code != 429 or tries == 8:
				raise
			wait = int(error.headers.get("retry-after") or 30)
			print("waiting", wait, "s for", url, flush=True)
			time.sleep(wait + 5)


def find(where: str, number: str, reason: str | None) -> dict[str, str]:
	"""Where the picture is, and why it is free. Stops if its page doesn't say so."""
	if where == "commons":
		link = "https://commons.wikimedia.org/wiki/File:" + urllib.parse.quote(number)
		page = get(link).decode()
		assert reason in re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", "", page))), (number, reason)
		image = re.search(r'href="(https://upload\.wikimedia\.org/wikipedia/commons/(?!thumb)[^"?]+)', page).group(1)
		return {"page": link, "image": html.unescape(image), "licence": SAID[reason] + " (Wikimedia Commons)"}
	link = f"https://www.loc.gov/item/{number}/"
	item = json.loads(get(link + "?fo=json"))["item"]
	rights = " ".join([str(item.get("rights_advisory", "")), str(item.get("rights", "")), str(item.get("rights_information", ""))])
	assert "No known restrictions" in rights, (number, rights)
	pictures = [url.split("#")[0] for url in item["image_url"] if url.split("#")[0].endswith("v.jpg")]
	return {"page": link, "image": pictures[-1], "licence": (SAID.get(reason, "Public domain in the US") + (" (WPA)" if reason == GOVERNMENT else "")) + ". Library of Congress: no known restrictions on publication"}


def fetch(name: str) -> tuple[Image.Image, dict[str, str]]:
	kept, about = CACHE / f"{name}.img", CACHE / f"{name}.json"
	if "--fetch" in sys.argv or not about.exists():
		found = find(*POSTERS[name][:3])
		kept.write_bytes(get(found["image"]))
		about.write_text(json.dumps(found))
	return Image.open(io.BytesIO(kept.read_bytes())).convert("RGB"), json.loads(about.read_text())


def trim(picture: Image.Image, name: str) -> Image.Image:
	"""Cuts the poster out of the photograph of it, and sets it straight."""
	if name not in CORNERS:
		edge = 3
		return picture.crop((edge, edge, picture.width - edge, picture.height - edge))
	corners = CORNERS[name]
	inset = [(x + dx, y + dy) for (x, y), (dx, dy) in zip(corners, ((4, 4), (-4, 4), (-4, -4), (4, -4)))]
	(ax, ay), (bx, by), (cx, cy), (dx, dy) = inset
	size = (round((bx - ax + cx - dx) / 2), round((dy - ay + cy - by) / 2))
	return picture.transform(size, Image.QUAD, (ax, ay, dx, dy, cx, cy, bx, by), Image.BICUBIC)


# The poster's corners in the picture, clockwise from the top left. The Library photographs them on a table.
CORNERS: dict[str, list[tuple[int, int]]] = {
	"montana": [(116, 98), (738, 97), (743, 892), (113, 893)],
	"season": [(159, 131), (633, 135), (633, 900), (158, 898)],
	"new_york": [(20, 18), (664, 20), (664, 1010), (20, 1008)],
	"panda": [(55, 50), (646, 48), (643, 984), (54, 984)],
	"hippo": [(128, 122), (699, 126), (691, 984), (126, 974)],
	"elephant": [(14, 14), (780, 16), (780, 988), (14, 986)],
	"heron": [(18, 20), (770, 20), (770, 1000), (18, 1000)],
	"zoo": [(44, 95), (678, 95), (678, 930), (46, 930)],
	"sea_cliff": [(14, 14), (651, 14), (649, 990), (14, 986)],
	"milk": [(106, 169), (589, 169), (588, 879), (110, 879)],
	"eat": [(34, 116), (656, 119), (655, 909), (37, 907)],
	"ringling": [(16, 12), (670, 12), (668, 996), (14, 998)],
	"thurston": [(102, 135), (934, 139), (930, 698), (102, 690)],
	"philadelphia": [(194, 122), (662, 127), (653, 889), (184, 881)],
	"grand_canyon": [(16, 16), (742, 16), (741, 1003), (17, 1002)],
	"lassen": [(17, 20), (735, 19), (738, 1001), (18, 1001)],
	"lunch": [(33, 44), (618, 42), (629, 967), (42, 970)],
	"stop": [(28, 30), (641, 31), (638, 990), (34, 990)],
	"yellowstone": [(21, 24), (739, 24), (734, 1003), (18, 1000)],
	"zion": [(16, 20), (737, 22), (734, 1002), (16, 998)],
}


def pack(sizes: dict[str, tuple[int, int]]) -> dict[str, tuple[int, int, int]]:
	"""Rows of equal height. Returns the sheet and corner of each."""
	places, rows = {}, [] # rows: [sheet, y, height, x]
	bottoms = [0]
	for name in sorted(sizes, key=lambda n: (-sizes[n][1], n)):
		w, h = sizes[name][0] + GAP, sizes[name][1] + GAP
		row = next((r for r in rows if r[2] == h and r[3] + w <= SHEET), None)
		if row is None:
			sheet = next((i for i, y in enumerate(bottoms) if y + h <= SHEET), None)
			if sheet is None:
				bottoms.append(0)
				sheet = len(bottoms) - 1
			row = [sheet, bottoms[sheet], h, 0]
			bottoms[sheet] += h
			rows.append(row)
		places[name] = (row[0], row[3] + GAP // 2, row[1] + GAP // 2)
		row[3] += w
	return places


if __name__ == "__main__":
	CACHE.mkdir(exist_ok=True)
	(ROOT / FOLDER).mkdir(parents=True, exist_ok=True)
	pictures, sources = {}, {}
	for name in sorted(POSTERS, key=lambda n: POSTERS[n][0] == "commons"):
		if "--have" in sys.argv and not (CACHE / f"{name}.json").exists():
			print("left out:", name)
			continue
		picture, sources[name] = fetch(name)
		picture = trim(picture, name)
		high = TALL if picture.height > picture.width else WIDE
		pictures[name] = picture.resize((round(picture.width * high / picture.height), high), Image.LANCZOS)
	places = pack({name: picture.size for name, picture in pictures.items()})
	sheets = [Image.new("RGB", (SHEET, SHEET), "#8a8478") for _ in range(max(p[0] for p in places.values()) + 1)]
	labels = {}
	for name, (sheet, x, y) in places.items():
		picture = pictures[name]
		sheets[sheet].paste(picture.resize((picture.width + GAP, picture.height + GAP)), (x - GAP // 2, y - GAP // 2)) # So that no neighbor shows at the edge.
		sheets[sheet].paste(picture, (x, y))
		_, _, _, high, title, maker, line = POSTERS[name]
		labels[name] = {"title": title, "maker": maker, "about": line, "size": [round(high * picture.width / picture.height, 3), high], "sheet": sheet, "at": [x, y, *picture.size]}
	for i, sheet in enumerate(sheets):
		sheet.save(ROOT / FOLDER / f"posters_{i}.webp", quality=88, method=6)
	(ROOT / "data/diner/signs_posters.json").write_text(json.dumps({name: labels[name] for name in POSTERS if name in labels}, indent=1, ensure_ascii=False) + "\n")
	# One row for each poster, named by its sheet, so that every source and reason is on record.
	table = ROOT / "docs/assets.csv"
	out = io.StringIO()
	writer = csv.writer(out, lineterminator="\n")
	for name, label in labels.items():
		writer.writerow([f"{FOLDER}/posters_{label['sheet']}.webp#{name}", f"{label['title']}: old poster, packed by tools/diner/posters.py", sources[name]["page"], label["maker"], sources[name]["licence"]])
	old = table.read_text()
	if FOLDER + "/posters_" in old:
		table.write_text("".join(line for line in old.splitlines(keepends=True) if not line.startswith(FOLDER + "/posters_")) + out.getvalue())
	else:
		with table.open("a") as file:
			file.write(out.getvalue())
	print(len(labels), "posters on", len(sheets), "sheets")
