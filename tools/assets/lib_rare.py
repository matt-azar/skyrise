#!/usr/bin/env python3
"""Fetches the manuscripts of the library's rare books room: tools/assets/lib_rare.py [NAME ...]

  belles, apocalypse, shahnama, jeanne   the Metropolitan Museum's own photographs, CC0
  voynich                                Yale's Beinecke Library, MS 408

Each becomes art/grand_library/rare/<name>.zip, one .webp for each page or opening, which the game unpacks while
the book is read, and data/grand_library/rare_<name>.json, the openings and what is said of them. Needs Pillow.
"""
import csv, hashlib, io, json, sys, time, urllib.request, zipfile
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CACHE = Path("/tmp/lib_rare_cache")
MET = "https://collectionapi.metmuseum.org/public/collection/v1/objects/%d"
Image.MAX_IMAGE_PIXELS = None


def get(url):
    CACHE.mkdir(exist_ok=True)
    kept = CACHE / hashlib.sha1(url.encode()).hexdigest()
    if not kept.exists():
        for tries in range(5):
            try:
                data = urllib.request.urlopen(urllib.request.Request(url.replace(" ", "%20"), headers={"User-Agent": "asset-fetch/1.0"}), timeout=120).read()
                break
            except OSError:
                if tries == 4: raise
                time.sleep(4 * (tries + 1))
        kept.write_bytes(data); time.sleep(0.25)
    return kept.read_bytes()


def crop(image, box, shape):
    """`box` is left, top, right, bottom from 0 to 1. What is left is trimmed to `shape`, width over height."""
    w, h = image.size
    l, t, r, b = box[0] * w, box[1] * h, box[2] * w, box[3] * h
    wide, tall = r - l, b - t
    if wide / tall > shape: cut = wide - tall * shape; l += cut / 2; r -= cut / 2
    else: cut = tall - wide / shape; t += cut / 2; b -= cut / 2
    return image.crop(tuple(round(q) for q in (l, t, r, b)))


class Pack:
    def __init__(self, name): self.name, self.file = name, zipfile.ZipFile(ROOT / f"art/grand_library/rare/{name}.zip", "w", zipfile.ZIP_STORED)
    def add(self, name, image, tall, quality=78):
        image = image.convert("RGB").resize((round(image.width * tall / image.height), tall), Image.LANCZOS)
        data = io.BytesIO(); image.save(data, "WEBP", quality=quality, method=6)
        self.file.writestr(zipfile.ZipInfo(name + ".webp", (1980, 1, 1, 0, 0, 0)), data.getvalue())
    def done(self, about, source, author, licence, words):
        self.file.close(); path = ROOT / f"art/grand_library/rare/{self.name}.zip"
        (ROOT / f"data/grand_library/rare_{self.name}.json").write_text(json.dumps(about, indent=1, ensure_ascii=False) + "\n")
        table = ROOT / "docs/assets.csv"; line = f"art/grand_library/rare/{self.name}.zip"
        if line not in table.read_text():
            with table.open("a", newline="") as file: csv.writer(file, lineterminator="\n").writerow([line, words, source, author, licence])
        print(self.name, len(about["openings"]), "openings", path.stat().st_size // 1024, "KB")


def met(number):
    found = json.loads(get(MET % number)); assert found["isPublicDomain"], number
    return found, [found["primaryImage"], *found["additionalImages"]]


def belles():
    found, urls = met(470306); shape = 0.70; pack = Pack("belles"); inset = (0.012, 0.012, 0.985, 0.955)
    boxes = {0: (0.02, 0.012, 0.97, 0.94), 61: (0.0, 0.085, 0.965, 0.90), 62: (0.03, 0.085, 0.86, 0.89), 66: (0.145, 0.085, 0.995, 0.88), 71: (0.145, 0.1, 0.99, 0.9), 68: (0.02, 0.09, 0.87, 0.92), 67: (0.03, 0.045, 0.96, 0.94)}
    pairs = [
        (2, 3, "January, and December. Saints in gold had the day off. In the margin, two kinds of weather."),
        (4, 5, "Catherine in her study, with a desk that turns. Then she tells an emperor he is wrong."),
        (6, 8, "He has her beaten. He has a wheel built. The wheel breaks."),
        (9, 0, "Angels bury Catherine on Mount Sinai. Across from her, the Annunciation, the finest page in the book. Go closer."),
        (14, 15, "Two cousins meet on a hill. A child is born in a shed with a view of a city."),
        (16, 17, "Shepherds look up. Kings look down."),
        (18, 20, "The child at the altar, and Herod giving an order."),
        (21, 26, "The road to Egypt. Then, thirty years later, his mother with him again."),
        (29, 32, "Bruno and his friends ask a bishop for somewhere quiet. Then why: a dead professor sat up at his own funeral and spoke."),
        (33, 42, "An open grave, painted from life. The road to Calvary, with a tower that will not stay inside the picture."),
        (37, 38, "The kiss, and the whips. The painters were brothers, and none of them was much past twenty."),
        (46, 47, "They take him down. The ladder is very good."),
        (49, 50, "They bury him. The guards were told to stay awake."),
        (54, 56, "Stephen among the stones. George, his dragon, and somebody waiting on a hill."),
        (57, 60, "Martin gives away half his cloak. Nicholas looks after a ship. See the water."),
        (63, 65, "Somebody swapped Jerome's robe for a woman's dress in the dark. He wore it to church. Later his lion brings home some camels."),
        (66, 67, "Jerome at work on the Bible, with two lions of furniture. Jerome at the end of it."),
        (68, 70, "Paul runs from the city to the desert. A hundred years on, two lions dig his grave."),
        (74, 79, "John in the wood, with bears. A church, with the door left open for you."),
        (81, 83, "The duke who paid for all this rides home. Then the last lines, and a page nobody filled."),
    ]
    openings = []
    for i, (left, right, said) in enumerate(pairs):
        one = {"say": said}
        for side, n in (("left", left), ("right", right)):
            image = Image.open(io.BytesIO(get(urls[n])))
            if n == 83: image = image.crop((image.width // 2, 0, image.width, image.height))
            pack.add(f"{i:02d}_{side}", crop(image, boxes.get(n, inset), shape), 1600); one[side] = f"{i:02d}_{side}"
        openings.append(one)
    pack.done({"title": "The Belles Heures of the Duke of Berry", "line": "Paris, about 1405 to 1409. Painted by three brothers named Limbourg.", "page": [0.17, 0.243], "cloth": "#5a2a2a", "thick": 0.05, "openings": openings},
        found["objectURL"], "The Limbourg Brothers", "CC0", "The Belles Heures of Jean de France, duc de Berry, 1405-1409: 40 pages (tools/assets/lib_rare.py)")


def apocalypse():
    found, urls = met(471869); shape = 0.735; pack = Pack("apocalypse")
    left_box, right_box = (0.03, 0.018, 0.945, 0.965), (0.055, 0.02, 0.97, 0.965)
    special = {42: (0.05, 0.0, 1.0, 0.99), 12: (0.055, 0.045, 0.97, 0.985), 16: (0.055, 0.045, 0.97, 0.97), 13: (0.03, 0.05, 0.945, 0.965), 54: (0.02, 0.01, 0.99, 0.985)}
    pairs = [
        (5, 6, "It begins like the other books: a stable, some shepherds, three kings."),
        (7, 8, "A king's order. A family on a donkey. Then John asleep on his island, and a trumpet in his ear."),
        (9, 12, "Seven candlesticks. Seven churches, one letter for each."),
        (13, 16, "Four and twenty elders. A book with seven seals. John watches through a hole in the frame, here and all through."),
        (17, 18, "The first seal, and a white horse. The second, and a red one."),
        (19, 20, "The third is black, and carries scales. The fourth is pale. You know the rider."),
        (21, 22, "The fifth: voices under an altar. The sixth: the stars come down like figs."),
        (23, 24, "Angels hold back the winds. People in white, too many to count, though the painter tried."),
        (25, 26, "Seven trumpets are handed out. A censer is emptied on the ground."),
        (29, 30, "A star falls in the rivers. The sun, the moon and the stars lose a third each. An eagle says there is worse."),
        (31, 32, "Locusts with crowns. Four more angels, who had been waiting for the hour."),
        (33, 34, "Horses with the heads of lions. An angel with a rainbow for a hat, and one foot in the sea."),
        (35, 36, "“Take the book and eat it.” It is sweet, and then it is not. He is told to measure the temple."),
        (39, 40, "Two witnesses get up again and go home. The city falls a little."),
        (41, 42, "The last trumpet. A woman dressed in the sun, and a dragon with opinions about her."),
        (44, 45, "The dragon tries a river. The earth drinks it."),
        (46, 47, "Look under the text: somebody with a hawk's patience has drawn on the bottom of the page."),
        (50, 51, "Everybody is asked to wear a mark. The clerk who drew the margins was not paid for these."),
        (52, 53, "New songs. An angel with a long message."),
        (58, 59, "The harvest, and the vintage. A bear is helping."),
        (60, 61, "Those who won stand on the sea. Seven more angels, with bowls this time."),
        (62, 63, "The first bowl, and the third. All at sea is red."),
        (70, 71, "The siege of the beloved city. A mouth that has been waiting for it."),
        (74, 77, "The city that comes down out of the sky, with twelve doors that are never shut. Then “I come quickly.” Then nothing."),
    ]
    openings = []
    for i, (left, right, said) in enumerate(pairs):
        for side, n, box in (("left", left, left_box), ("right", right, right_box)):
            pack.add(f"{i:02d}_{side}", crop(Image.open(io.BytesIO(get(urls[n]))), special.get(n, box), shape), 1500, 76)
        openings.append({"say": said, "left": f"{i:02d}_left", "right": f"{i:02d}_right"})
    pack.done({"title": "An Apocalypse", "line": "Normandy, about 1330. The end of the world in pictures. A few leaves are missing, from the worst part.", "page": [0.22, 0.30], "cloth": "#4a2e1c", "thick": 0.05, "openings": openings},
        found["objectURL"], "Unknown, French", "CC0", "The Cloisters Apocalypse, about 1330: 48 pages (tools/assets/lib_rare.py)")


def shahnama():
    shape = 0.70; pack = Pack("shahnama"); inset = (0.03, 0.06, 0.97, 0.94)
    picked = [ # The museum's number for the leaf, in the order of the book, and a line for each opening
        ((1, 2), "The ship of faith, on a sea of seventy ships. Then the first feast, for the first fire."),
        ((3, 4), "A king tames demons, who teach him to write in exchange for their lives. Another king hears how he will end."),
        ((7, 8), "Rudaba lets down her hair for a ladder. Zal thanks her and uses a rope. Then he asks the wise men what they think."),
        ((14, 15), "They ask him riddles: twelve trees, two horses, a scythe. He has a good night, and a violent morning."),
        ((17, 19), "Rustam and a witch, who had seemed so nice. Rustam and a white demon's king."),
        ((21, 22), "A king ties four eagles to a chair. This works, up to a point."),
        ((24, 26), "Siyavush is accused, and plays polo."),
        ((29, 30), "He tells his wife a dream. It was that kind of dream."),
        ((32, 33), "Seven years it takes to find the lost heir. His father's horse knows him at once."),
        ((35, 36), "Mourning, and a camp that went to bed too cheerful."),
        ((37, 38), "Two battles. Every face is a different face."),
        ((40, 42), "Rustam, on foot, against a man on a horse. Then an invitation, which should not have been accepted."),
        ((50, 51), "A prince in disguise shows Caesar how to shoot. His son meets a dragon in a carriage with blades on it."),
        ((54, 56), "Rustam's hardest fight. Then his last: from the pit where he is dying, he shoots his murderer through a tree."),
        ((59, 62), "A king crowned in his cradle. Another king puts one arrow through two wild asses, and hopes it was noticed."),
        ((65, 68), "Bahram and a wolf with a horn. Then a good king, reading out better laws."),
    ]
    openings = []
    works = {n: json.loads(get(MET % (452109 + n))) for pair, _ in picked for n in pair}
    for i, ((first, second), said) in enumerate(picked):
        titles = []
        for side, n in (("right", first), ("left", second)): # Read from right to left
            work = works[n]; assert work["isPublicDomain"] and work["accessionNumber"] == f"1970.301.{n}", (n, work["accessionNumber"])
            titles.append(work["title"].split(", Folio")[0].split(",\" Folio")[0].strip("\"“” "))
            pack.add(f"{i:02d}_{side}", crop(Image.open(io.BytesIO(get(work["primaryImage"]))), inset, shape), 1600, 74)
        print(i, titles)
        openings.append({"say": said, "titles": titles, "left": f"{i:02d}_left", "right": f"{i:02d}_right"})
    pack.done({"title": "The Book of Kings", "line": "Tabriz, about 1525. Made for Shah Tahmasp, who grew tired of pictures. It opens from the other side.", "page": [0.25, 0.357], "cloth": "#3a2230", "thick": 0.055, "backward": True, "openings": openings},
        "https://www.metmuseum.org/art/collection/search/452111", "Workshop of Shah Tahmasp", "CC0", "Leaves from the Shahnama of Shah Tahmasp, about 1525: 32 pages (tools/assets/lib_rare.py)")


def jeanne():
    found, urls = met(470309); pack = Pack("jeanne")
    picked = [ # Number, where the fold is, and a line
        (3, 0.473, "January, and somebody's two faces. The holes are honest: this page was loved the most."),
        (6, 0.49, "May. A man with a hawk, in no hurry. The Twins have one shield."),
        (13, 0.475, "December. The pig has seen the axe. The goat is mostly shell."),
        (0, 0.468, "The Annunciation, and across from it an arrest. Under the angel, people play a game called Hot Cockles."),
        (34, 0.483, "Two cousins. Below them a joust, and a boy on a barrel."),
        (53, None, "Everything is gray but the walls. The painter was Jean Pucelle, and he used about as much color as a pencil."),
        (61, 0.476, "Shepherds, and under them other shepherds."),
        (68, None, "On this page alone he let the crowd out of its frame."),
        (75, 0.477, "He is taken down. Three kings kneel. Underneath, monkeys."),
        (82, None, "In the margin under the flight to Egypt, a harvest. He never leaves a margin alone."),
        (94, 0.488, "A coronation, with musicians downstairs."),
        (102, 0.476, "Louis, a king and the queen's great-grandfather, at a window of his palace. She had never met him."),
        (120, 0.485, "Even the plain pages have tenants. Count the noses."),
        (170, 0.478, "The ends of the lines are filled in with dragons, so that no line should be lonely."),
    ]
    openings = []
    for i, (n, fold, said) in enumerate(picked):
        image = Image.open(io.BytesIO(get(urls[n])))
        if fold: box = (fold - 0.285, 0.185, fold + 0.285, 0.805)
        else: box = {53: (0.10, 0.045, 0.875, 0.93), 68: (0.115, 0.05, 0.86, 0.925), 82: (0.085, 0.045, 0.88, 0.91)}[n]
        pack.add(f"{i:02d}", crop(image, box, 1.33), 1200, 80)
        openings.append({"say": said, "wide": f"{i:02d}"})
    pack.done({"title": "The Hours of Jeanne d'Evreux", "line": "Paris, about 1325. A king's present to a queen of fourteen. It fits in the hand it was made for.", "page": [0.0615, 0.0925], "cloth": "#e0d8c4", "thick": 0.034, "openings": openings},
        found["objectURL"], "Jean Pucelle", "CC0", "The Hours of Jeanne d'Evreux, about 1324-28: 14 openings (tools/assets/lib_rare.py)")


def voynich():
    items = json.loads(get("https://collections.library.yale.edu/manifests/2002046"))["items"]
    pages = {c["label"]["none"][0]: c["items"][0]["items"][0]["body"]["id"] for c in items}
    order = list(pages); pack = Pack("voynich"); shape = 0.735
    def open_(name): return Image.open(io.BytesIO(get(pages[name].replace("full/full", "full/!1500,1500"))))
    said = {
        "1v": "Leaf 1 and 2. Plants. Nobody has ever met one of them.", "3v": "The letters are quick and sure. Whoever wrote this was not making it up as they went. Or was very good at that.", "9v": "A violet, says everybody, with relief. Then they read the next page.",
        "33v": "Look at the roots.", "39v": "Botany, of a sort.", "56v": "A circle. Four people in it, with things to say.", "65v": "A tall plant with a flower like a broom. Beside its root, one short word. It would do.",
        "75v": "Bathers in green water. The pipes seem to matter more than the bathers.", "77v": "They wave.", "79v": "The plumbing goes on for ten leaves.", "81v": "They look quite well.", "99v": "Jars, and roots to go in them. Recipes, says Mr. Pym. For what, says Miss Sorrel.",
        "103v": "From here on, stars in the margin, one to a paragraph. A list, then. Of what?", "107v": "Page after page, and hardly a correction.", "113v": "It is nearly the end, and it does not feel like it.",
    }
    leaves = [(f"{n}v", f"{n + 1}r") for n in (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 13, 14, 15, 33, 34, 35, 39, 40, 55, 56, 65, 75, 76, 77, 78, 79, 80, 81, 82, 83, 99, 103, 104, 107, 111, 113, 114, 115)]
    wide = {"65v": [("67r", "Two moons, or one, twice. This leaf folds out."), ("68r", "Stars, each with a name you can't read."), ("68v", "More sky. Something spirals."), ("70v (part)", "The Fish, in the middle of thirty women with stars on strings. Somebody later has written a month there, in words we do know: Mars.")],
        "83v": [("85v and 86r (foldout)", "The largest leaf: nine islands, joined by roads. There is a castle on the top right one. It is the only building in the book."), ("88v and 89r", "The druggist's shelf."), ("94v and 95r", "The plants again, as if nothing had happened.")],
        "99v": [("100v and 101r", "Jars, roots, leaves. No measures.")]}
    names, openings = {}, []
    def page(name):
        if name not in names:
            names[name] = "p" + name.split()[0]
            v = name.endswith("v")
            pack.add(names[name], crop(open_(name), (0.045, 0.02, 0.965, 0.97) if v else (0.035, 0.02, 0.955, 0.97), shape), 1200, 72)
        return names[name]
    openings.append({"say": "The first page. Somebody's name was here once, and was washed off.", "left": "", "right": page("1r")})
    line = openings[0]["say"]
    for left, right in leaves:
        line = said.get(left, "")
        openings.append({"say": line, "left": page(left), "right": page(right), "leaf": left[:-1]})
        for name, words in wide.get(left, []):
            image = open_(name).convert("RGB")
            # On parchment of its own, whatever its shape
            w, h = image.size; image = image.crop((int(w * 0.02), int(h * 0.03), int(w * 0.98), int(h * 0.97)))
            sheet = Image.new("RGB", (1764, 1200), (54, 44, 34)); image.thumbnail((1764, 1200), Image.LANCZOS)
            if image.width < 1700 and image.height < 1190: k = min(1764 / image.width, 1200 / image.height); image = image.resize((int(image.width * k), int(image.height * k)), Image.LANCZOS)
            sheet.paste(image, ((1764 - image.width) // 2, (1200 - image.height) // 2))
            key = "w" + "".join(q for q in name if q.isalnum())[:12]; pack.add(key, sheet, 1200, 74); openings.append({"say": words, "wide": key})
    openings.append({"say": "The last page. Three lines that are almost German, almost Latin, and a goat.", "left": page("116v"), "right": ""})
    pack.done({"title": "The Cipher Manuscript", "line": "Nobody knows where, 1404 to 1438 by the skin. Nobody has read a word.", "page": [0.16, 0.2177], "cloth": "#b9a780", "thick": 0.045, "openings": openings},
        "https://collections.library.yale.edu/catalog/2002046", "Unknown", "Public domain", "The Voynich manuscript, Beinecke MS 408, early 15th century: 78 pages and 8 foldouts (tools/assets/lib_rare.py)")


if __name__ == "__main__":
    for name in sys.argv[1:] or ["belles", "apocalypse", "shahnama", "jeanne", "voynich"]: globals()[name]()
