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
        (2, 3, "The calendar pages for January and December. Saints' days in gold are feast days."),
        (4, 5, "Saint Catherine in her study, and before the emperor."),
        (6, 8, "Catherine is beaten. The wheel made to kill her breaks."),
        (9, 0, "Angels bury Catherine on Mount Sinai. The Annunciation is on the right."),
        (14, 15, "The Visitation, and the Nativity."),
        (16, 17, "The angel appears to the shepherds, and the Magi arrive."),
        (18, 20, "The Presentation in the Temple, and Herod ordering the massacre."),
        (21, 26, "The Flight into Egypt."),
        (29, 32, "Saint Bruno and his friends visit a bishop. A dead teacher speaks at his own funeral."),
        (33, 42, "A burial, and the road to Calvary."),
        (37, 38, "The kiss, and the whips. The painters were brothers, and none of them was much past twenty."),
        (46, 47, "The Deposition from the Cross."),
        (49, 50, "The Entombment, with sleeping guards."),
        (54, 56, "Saint Stephen is stoned. Saint George kills the dragon."),
        (57, 60, "Saint Martin divides his cloak. Saint Nicholas saves a ship."),
        (63, 65, "Jerome wears a woman's dress to church, after a trick by other monks. His lion returns with camels."),
        (66, 67, "Jerome translates the Bible. On the right he dies."),
        (68, 70, "Saint Paul the Hermit goes to the desert. Two lions dig his grave."),
        (74, 79, "Saint John in the wilderness, and a church."),
        (81, 83, "The Duke of Berry travels home. This is the last picture."),
    ]
    openings = []
    for i, (left, right, said) in enumerate(pairs):
        one = {"say": said}
        for side, n in (("left", left), ("right", right)):
            image = Image.open(io.BytesIO(get(urls[n])))
            if n == 83: image = image.crop((image.width // 2, 0, image.width, image.height))
            pack.add(f"{i:02d}_{side}", crop(image, boxes.get(n, inset), shape), 1600); one[side] = f"{i:02d}_{side}"
        openings.append(one)
    pack.done({"title": "The Belles Heures of the Duke of Berry", "line": "Paris, about 1405 to 1409. Painted by the three Limbourg brothers.", "page": [0.17, 0.243], "cloth": "#5a2a2a", "thick": 0.05, "openings": openings},
        found["objectURL"], "The Limbourg Brothers", "CC0", "The Belles Heures of Jean de France, duc de Berry, 1405-1409: 40 pages (tools/assets/lib_rare.py)")


def apocalypse():
    found, urls = met(471869); shape = 0.735; pack = Pack("apocalypse")
    left_box, right_box = (0.03, 0.018, 0.945, 0.965), (0.055, 0.02, 0.97, 0.965)
    special = {42: (0.05, 0.0, 1.0, 0.99), 12: (0.055, 0.045, 0.97, 0.985), 16: (0.055, 0.045, 0.97, 0.97), 13: (0.03, 0.05, 0.945, 0.965), 54: (0.02, 0.01, 0.99, 0.985)}
    pairs = [
        (5, 6, "The Nativity, the shepherds and the Magi."),
        (7, 8, "Herod's order and the flight to Egypt. John sleeps on Patmos, and an angel wakes him."),
        (9, 12, "The seven candlesticks, and letters to the seven churches."),
        (13, 16, "The twenty-four elders, and the book with seven seals. John watches from outside the frame."),
        (17, 18, "The first seal: a white horse. The second: a red horse."),
        (19, 20, "The third seal: a black horse. The fourth: Death on a pale horse."),
        (21, 22, "The fifth seal: souls under the altar. The sixth: the stars fall."),
        (23, 24, "Angels hold back the winds. A crowd in white stands before the throne."),
        (25, 26, "Seven angels receive trumpets."),
        (29, 30, "A star falls on the rivers. The sun and moon are darkened."),
        (31, 32, "Locusts with crowns, and four angels from the Euphrates."),
        (33, 34, "Horses with lions' heads. An angel stands with one foot on the sea."),
        (35, 36, "John eats the book, and is told to measure the temple."),
        (39, 40, "The two witnesses rise to heaven."),
        (41, 42, "The last trumpet. The woman dressed in the sun meets the dragon."),
        (44, 45, "The dragon sends a river after the woman, and the earth swallows it."),
        (46, 47, "The beasts from the sea and the land."),
        (50, 51, "People are marked with the sign of the beast."),
        (52, 53, "The Lamb on Mount Sion, and an angel with the gospel."),
        (58, 59, "The harvest and the vintage."),
        (60, 61, "The victors stand on a sea of glass. Seven angels receive bowls."),
        (62, 63, "The first and third bowls are poured out."),
        (70, 71, "The siege of the beloved city, and the mouth of hell."),
        (74, 77, "The new Jerusalem, with twelve gates."),
    ]
    openings = []
    for i, (left, right, said) in enumerate(pairs):
        for side, n, box in (("left", left, left_box), ("right", right, right_box)):
            pack.add(f"{i:02d}_{side}", crop(Image.open(io.BytesIO(get(urls[n]))), special.get(n, box), shape), 1500, 76)
        openings.append({"say": said, "left": f"{i:02d}_left", "right": f"{i:02d}_right"})
    pack.done({"title": "An Apocalypse", "line": "Normandy, about 1330. The Book of Revelation in pictures. A few leaves are missing.", "page": [0.22, 0.30], "cloth": "#4a2e1c", "thick": 0.05, "openings": openings},
        found["objectURL"], "Unknown, French", "CC0", "The Cloisters Apocalypse, about 1330: 48 pages (tools/assets/lib_rare.py)")


def shahnama():
    shape = 0.70; pack = Pack("shahnama"); inset = (0.03, 0.06, 0.97, 0.94)
    picked = [ # The museum's number for the leaf, in the order of the book, and a line for each opening
        ((1, 2), "The Ship of Faith, and the feast for the discovery of fire."),
        ((3, 4), "King Tahmuras defeats the demons. Zahhak hears his fate."),
        ((7, 8), "Rudaba lets down her hair for Zal. Zal consults the wise men."),
        ((14, 15), "Zal answers the riddles of the wise men, and kills Khazarvan."),
        ((17, 19), "Rustam kills a witch, and brings the king of the demons to be executed."),
        ((21, 22), "King Kai Kavus flies in a chair carried by eagles."),
        ((24, 26), "Siyavush is accused by Sudaba. He plays polo before Afrasiyab."),
        ((29, 30), "Siyavush tells Farangis his dream. Rustam blames the king for his death."),
        ((32, 33), "Giv finds the lost heir, Kai Khusrau, after seven years."),
        ((35, 36), "The Iranians mourn Farud. Their camp is attacked at night."),
        ((37, 38), "The battle of Pashan. Bahram recovers a crown."),
        ((40, 42), "Rustam fights Ashkabus on foot. Bizhan receives an invitation."),
        ((50, 51), "Gushtasp shoots before Caesar. Isfandiyar kills a dragon."),
        ((54, 56), "Rustam fights Isfandiyar. In the last picture he is dying, and shoots the man who trapped him."),
        ((59, 62), "Shapur II is crowned as an infant. Bahram Gur shoots two onagers with one arrow."),
        ((65, 68), "Bahram Gur kills a horned wolf. Nushirvan announces new laws."),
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
    pack.done({"title": "The Book of Kings", "line": "Tabriz, about 1525. Made for Shah Tahmasp of Iran. The book opens from the right.", "page": [0.25, 0.357], "cloth": "#3a2230", "thick": 0.055, "backward": True, "openings": openings},
        "https://www.metmuseum.org/art/collection/search/452111", "Workshop of Shah Tahmasp", "CC0", "Leaves from the Shahnama of Shah Tahmasp, about 1525: 32 pages (tools/assets/lib_rare.py)")


def jeanne():
    found, urls = met(470309); pack = Pack("jeanne")
    picked = [ # Number, where the fold is, and a line
        (3, 0.473, "The calendar page for January."),
        (6, 0.49, "The calendar page for May, with a man hawking."),
        (13, 0.475, "The calendar page for December. The goat with a shell is Capricorn."),
        (0, 0.468, "The arrest of Christ, and the Annunciation. The people below are playing Hot Cockles."),
        (34, 0.483, "The Visitation. Two men joust on a goat and a ram in the margin."),
        (53, None, "The Nativity. Pucelle painted the figures in shades of gray."),
        (61, 0.476, "The angel appears to the shepherds."),
        (68, None, "The figures on this page stand outside the frame."),
        (75, 0.477, "The Deposition from the Cross, and the Adoration of the Magi."),
        (82, None, "The Flight into Egypt. The margin shows a legend about a field of wheat."),
        (94, 0.488, "The Coronation of the Virgin, with musicians."),
        (102, 0.476, "Saint Louis, King of France. He was the queen's great-grandfather."),
        (120, 0.485, "Text pages, with small figures in the margins."),
        (170, 0.478, "Text pages. The ends of the lines are filled with animals."),
    ]
    openings = []
    for i, (n, fold, said) in enumerate(picked):
        image = Image.open(io.BytesIO(get(urls[n])))
        if fold: box = (fold - 0.285, 0.185, fold + 0.285, 0.805)
        else: box = {53: (0.10, 0.045, 0.875, 0.93), 68: (0.115, 0.05, 0.86, 0.925), 82: (0.085, 0.045, 0.88, 0.91)}[n]
        pack.add(f"{i:02d}", crop(image, box, 1.33), 1200, 80)
        openings.append({"say": said, "wide": f"{i:02d}"})
    pack.done({"title": "The Hours of Jeanne d'Evreux", "line": "Paris, about 1325. Painted by Jean Pucelle for Jeanne d'Evreux, Queen of France.", "page": [0.0615, 0.0925], "cloth": "#e0d8c4", "thick": 0.034, "openings": openings},
        found["objectURL"], "Jean Pucelle", "CC0", "The Hours of Jeanne d'Evreux, about 1324-28: 14 openings (tools/assets/lib_rare.py)")


def voynich():
    items = json.loads(get("https://collections.library.yale.edu/manifests/2002046"))["items"]
    pages = {c["label"]["none"][0]: c["items"][0]["items"][0]["body"]["id"] for c in items}
    order = list(pages); pack = Pack("voynich"); shape = 0.735
    def open_(name): return Image.open(io.BytesIO(get(pages[name].replace("full/full", "full/!1500,1500"))))
    said = {
        "1v": "Leaves 1 and 2. The plants have not been identified.", "3v": "The writing has almost no corrections.", "9v": "This plant is often identified as a violet.",
        "33v": "", "39v": "", "56v": "A circular diagram with four figures.", "65v": "",
        "75v": "Bathers, and pipes that join the pools.", "77v": "", "79v": "", "81v": "", "99v": "",
        "103v": "The last section. Each paragraph has a star in the margin.", "107v": "", "113v": "",
    }
    leaves = [(f"{n}v", f"{n + 1}r") for n in (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 13, 14, 15, 33, 34, 35, 39, 40, 55, 56, 65, 75, 76, 77, 78, 79, 80, 81, 82, 83, 99, 103, 104, 107, 111, 113, 114, 115)]
    wide = {"65v": [("67r", "A diagram with a sun or moon. This leaf folds out."), ("68r", "Stars with labels."), ("68v", "More diagrams of the sky."), ("70v (part)", "Pisces, surrounded by thirty women. The word “mars” was added later, in Latin letters.")],
        "83v": [("85v and 86r (foldout)", "The largest leaf: nine circles joined by paths. The one at the top right has a castle."), ("88v and 89r", "Jars and plants. This section may be about medicine."), ("94v and 95r", "")],
        "99v": [("100v and 101r", "")]}
    names, openings = {}, []
    def page(name):
        if name not in names:
            names[name] = "p" + name.split()[0]
            v = name.endswith("v")
            pack.add(names[name], crop(open_(name), (0.045, 0.02, 0.965, 0.97) if v else (0.035, 0.02, 0.955, 0.97), shape), 1200, 72)
        return names[name]
    openings.append({"say": "The first page. An owner's name was here and has been washed off.", "left": "", "right": page("1r")})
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
    openings.append({"say": "The last page. The three lines at the top mix German, Latin and the unknown script.", "left": page("116v"), "right": ""})
    pack.done({"title": "The Cipher Manuscript", "line": "Central Europe, 1404 to 1438. The writing has not been deciphered.", "page": [0.16, 0.2177], "cloth": "#b9a780", "thick": 0.045, "openings": openings},
        "https://collections.library.yale.edu/catalog/2002046", "Unknown", "Public domain", "The Voynich manuscript, Beinecke MS 408, early 15th century: 78 pages and 8 foldouts (tools/assets/lib_rare.py)")


if __name__ == "__main__":
    for name in sys.argv[1:] or ["belles", "apocalypse", "shahnama", "jeanne", "voynich"]: globals()[name]()
