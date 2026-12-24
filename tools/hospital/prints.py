#!/usr/bin/env python3
"""Prepares the pictures on the hospital's walls. tools/hospital/prints.py CACHE_FOLDER [NAME...]

Everything here is a real old poster, plate or photograph that is free to share. This fetches them,
trims them, types a caption card for each and packs them into a few sheets:
art/textures/hospital_prints/*.webp. Where each one landed goes in data/hospital/prints.json, for
game/props/hospital/print.gd. Sources and licenses go in docs/assets.csv.

A picture must be named in tools/floors/hospital_prints.py too, or a test fails.
"""
import csv, fcntl, io, json, re, sys, time, urllib.error, urllib.parse, urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

Image.MAX_IMAGE_PIXELS = None
ROOT = Path(__file__).resolve().parents[2]
CACHE = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("/tmp/hospital_prints")
SIZE = 2048  # Pixels along a sheet.
CARD = (.25, .082)  # Meters.
CARD_DENSITY = 1450  # Pixels in a meter, so that small words stay sharp.
PAD = 8

LC = "Library of Congress"
NLM = "National Library of Medicine"
WELLCOME = "Wellcome Collection"
WPA = "WPA Federal Art Project"
PHS = "U.S. Public Health Service"


def loc(lccn, image, why="No known restrictions on publication (Library of Congress)"):
    """A print at the Library of Congress: its catalog number, and the file on its picture server."""
    small = image.endswith("r")  # "r" files are 640 pixels tall and "v" files 1024.
    number, series = image[2:7] if small or image.endswith("v") else image[2:], image[:2]
    folder = f"{series}{number[0]}0000/{series}{number[:2]}000/{series}{number[:3]}00"
    return {"page": f"https://lccn.loc.gov/{lccn}", "why": why, "url": f"https://tile.loc.gov/storage-services/service/pnp/cph/{folder}/{image}.jpg"}


def nlm(id):
    return {"nlm": id, "page": f"http://resource.nlm.nih.gov/{id}", "url": f"https://collections.nlm.nih.gov/jpg/nlm:nlmuid-{id}-img"}


def well(work, image):
    return {"well": work, "image": image, "page": f"https://wellcomecollection.org/works/{work}", "url": f"https://iiif.wellcomecollection.org/image/{image}/full/!1700,1700/0/default.jpg"}


def commons(name, why):
    return {"page": "https://commons.wikimedia.org/wiki/File:" + urllib.parse.quote(name), "why": why, "url": "https://commons.wikimedia.org/wiki/Special:FilePath/" + urllib.parse.quote(name) + "?width=960"}


def kohler(leaf):
    """A plate of Köhler's Medizinal-Pflanzen, volume 1, scanned by the Missouri Botanical Garden for the Biodiversity Heritage Library."""
    book = "mobot31753002839139"
    return {"page": f"https://archive.org/details/{book}", "url": f"https://archive.org/download/{book}/page/n{leaf}_w1500.jpg",
            "why": "Public domain. The BHL considers that this work is no longer under copyright protection"}


OLD = "Public domain (published before 1931)"
# Name: sheet (pictures seen near each other), height in meters, frame, source, trim, and three lines for the card.
# Trim is left, top, right and bottom as parts of the scan. Frames are birch, black and oak; "+" adds a wide
# mount. Pins and tape hang the bare paper.
PRINTS = {
    # The lobby and the passage
    "nurse_horseback": ("front", .86, "black", loc("00652153", "3g07760v", OLD), (.19, .108, .81, .848), "The Public Health Nurse", "Gordon Grant for the American Red Cross, about 1918", LC),
    "roll_call": ("front", .94, "birch", loc("2002708943", "3b49751r", OLD), (.03, .02, .985, .975), "Third Red Cross Roll Call", "Haskell Coffin, 1918", LC),
    "become_nurse": ("front", .86, "black", nlm("101450631"), (.0, .0, 1, 1), "Become a Nurse", PHS + ", 1942", NLM),
    "lifelong_job": ("front", .9, "birch", loc("98513455", "3f05237v"), (.077, .026, .933, .945), "A Lifelong Job", "E. S. Reid, " + WPA + ", 1936-41", LC),
    "let_them_grow": ("front", .86, "birch", loc("98517179", "3b48809v"), (.02, .014, .984, .982), "Let Them Grow", WPA + " in Ohio, 1938", LC),
    "swim": ("front", .92, "black", loc("98518824", "3b48996r"), (.02, .01, .988, .987), "Swim for Health", WPA + ", Cleveland, 1940", LC),
    "summer_milk": ("front", .92, "birch", loc("98518819", "3b48994r"), (.02, .006, .985, .99), "Milk for Summer Thirst", WPA + ", Cleveland, 1940", LC),
    "eat_fruit": ("passage", .8, "black", loc("98513528", "3f05301v"), (.085, .046, .928, .955), "Eat Fruit, Be Healthy", WPA + ", 1936-38", LC),
    "more_courtesy": ("passage", .62, "tape", loc("98518549", "3f05627v"), (.103, .16, .913, .86), "More Courtesy", WPA + ", 1936-41", LC),
    "protect_hands": ("passage", .8, "black", loc("98518513", "3b48819r"), (.008, .008, .992, .992), "Protect Your Hands!", WPA + ", Pennsylvania, 1936", LC),
    "work_with_care": ("passage", .8, "black", loc("92517365", "3b49073r"), (.006, .006, .99, .985), "Work With Care", WPA + ", Pennsylvania, 1936", LC),
    "keep_clean": ("passage", .8, "birch", loc("98516190", "3b48842r"), (.02, .018, .985, .985), "Keep Clean", WPA + ", 1936-39", LC),
    "goggles": ("passage", .8, "pins", loc("98517852", "3b49074r"), (.02, .006, .988, .985), "Save Your Eyes", WPA + " in Illinois, 1936", LC),
    # The night room
    "plenty_of_sleep": ("night", .8, "birch", nlm("101438122"), (0, 0, 1, 1), "Plenty of Sleep Keeps Him on the Job", PHS + ", 1942", NLM),
    "foods_that_count": ("night", .62, "pins", nlm("101438125"), (0, 0, 1, 1), "Foods That Count Keep Him on the Job", PHS + ", 1942", NLM),
    "dry_clothes": ("night", .62, "tape", nlm("101438117"), (0, 0, 1, 1), "Clean Dry Clothes Keep Him on the Job", PHS + ", 1942", NLM),
    "fun_off_the_job": ("night", .62, "pins", nlm("101438119"), (0, 0, 1, 1), "Fun, Off the Job, Keeps Him on the Job", PHS + ", 1942", NLM),
    "eat_these": ("night", .74, "black", loc("98518333", "3f05585v"), (.055, .117, .948, .886), "Eat These Every Day", WPA + ", 1941-43", LC),
    "good_breakfast": ("night", .74, "pins", loc("98518379", "3f05594v"), (.06, .122, .932, .872), "Start the Day Right", WPA + " for New York City, 1941-43", LC),
    "march_books": ("night", .74, "birch", loc("98507722", "3f05175v"), (.084, .044, .95, .97), "In March Read the Books...", WPA + " in Illinois, 1936-41", LC),
    "january_books": ("night", .74, "birch", loc("98510133", "3f05186v"), (.064, .026, .94, .968), "January: A Year of Good Reading", "Hazlett, " + WPA + ", 1936-41", LC),
    # The ward
    "warm_milk": ("ward", .8, "birch", loc("98518820", "3f05653v"), (.16, .168, .846, .856), "Milk for Warmth", WPA + ", Cleveland, 1941", LC),
    "check_ups": ("ward", .74, "black", nlm("101438123"), (0, 0, 1, 1), "Regular Check Ups Keep Him on the Job", PHS + ", 1942", NLM),
    "rules_of_health": ("ward", .86, "black", loc("98513584", "3f05308v"), (.076, .05, .928, .94), "Obey the Rules of Health", WPA + ", 1936-41", LC),
    "march_to_health": ("ward", .86, "birch", loc("98508416", "3f05207v"), (.052, .034, .946, .955), "March On to Health", WPA + ", Chicago, 1936-39", LC),
    "keep_fit": ("ward", .86, "birch", loc("98510126", "3f05240v"), (.066, .032, .932, .935), "Keep Fit", "Kreger, " + WPA + ", 1936-39", LC),
    "health_points": ("ward", .86, "black", loc("98510127", "3f05234v"), (.075, .024, .928, .945), "Make Your Health Points", "Kreger, " + WPA + ", 1936-39", LC),
    "ward_1870": ("ward", .4, "black+", well("gge5b98c", "V0029400"), (.012, .012, .988, .985), "A Children's Ward, Bath", "Royal United Hospital, photograph, about 1870", WELLCOME),
    "ward_1908": ("ward", .4, "black+", well("wjvehk5h", "V0028973"), (.012, .012, .988, .985), "Nurses in a Ward, London", "St Bartholomew's Hospital, photograph, about 1908", WELLCOME),
    # The children's ward
    "elephant": ("zoo", .82, "birch", loc("94502738", "3k00002v"), (.1, .072, .925, .878), "Visit the Zoo", "Hugh Stevenson, " + WPA + ", 1936", LC),
    "hippo": ("zoo", .82, "birch", loc("94502736", "3k00001v"), (.128, .098, .858, .856), "Visit the Zoo, Philadelphia", WPA + ", Pennsylvania, 1936-41", LC),
    "herons": ("zoo", .82, "birch", loc("92500639", "3h00055v"), (.16, .088, .91, .855), "Visit the Zoo", WPA + ", Pennsylvania, 1936-41", LC),
    "penguins": ("zoo", .74, "birch", loc("98518441", "3f05606v"), (.06, .155, .945, .955), "Visit the Zoo", WPA + ", Pennsylvania, 1936", LC),
    "polar_bear": ("zoo", .82, "birch", loc("96501212", "3f05557v"), (.05, .107, .957, .848), "Brookfield Zoo", "Carken, " + WPA + ", 1936", LC),
    "panther": ("zoo", .5, "birch", loc("96524657", "3b48896r"), (.008, .02, .985, .985), "Brookfield Zoo", "Carken, " + WPA + ", 1936", LC),
    "jellyfish": ("zoo", .82, "birch", loc("98518437", "3f05602v"), (.04, .075, .962, .97), "Visit the Aquarium", "Hugh Stevenson, " + WPA + ", 1936", LC),
    "orangutan": ("zoo", .82, "birch", loc("98514973", "3b48858r"), (.03, .017, .977, .985), "Who's Who in the Zoo", "Attributed to Sidney Jacobson, WPA, 1936", LC),
    "willie_winkie": ("stories", .8, "birch", loc("98509697", "3b48891v"), (.09, .062, .88, .92), "Wee Willie Winkie", "Cleo Sara, " + WPA + ", 1940", LC),
    "miss_muffet": ("stories", .8, "birch", loc("98510110", "3b48893v"), (.08, .06, .905, .945), "Little Miss Muffet", "Gregg, " + WPA + ", 1936-40", LC),
    "beanstalk": ("stories", .74, "birch", loc("98518606", "3f05642v"), (.098, .158, .918, .85), "Jack and the Beanstalk", WPA + ", 1936-41", LC),
    "snow_white": ("stories", .74, "birch", loc("98518602", "3f05641v"), (.092, .138, .925, .846), "Snow White", "Aida McKenzie, " + WPA + ", 1936-41", LC),
    "pet_show": ("stories", .8, "tape", loc("98510115", "3b48887r"), (.212, .113, .894, .862), "Pet Show", "Gregg, " + WPA + ", 1936-39", LC),
    "kind_to_books": ("stories", .8, "pins", loc("98510092", "3b48892r"), (.02, .012, .992, .984), "Be Kind to Books Club", "Gregg, " + WPA + ", 1936-40", LC),
    "good_grades": ("stories", .8, "birch", loc("98508162", "3f05185v"), (.076, .055, .929, .966), "Good Grades and Good Health", WPA + ", Chicago, 1936-39", LC),
    "good_lunch": ("stories", .8, "pins", loc("98517081", "3f05427v"), (.06, .047, .94, .947), "A Good Lunch", WPA + ", Oklahoma, 1936-41", LC),
    "birds_of_the_world": ("stories", .74, "birch", loc("98516155", "3b48865r"), (.02, .022, .99, .975), "Birds of the World", "Attributed to Sidney Jacobson, WPA, 1936-39", LC),
    # The pharmacy
    "lemon": ("herbs", .5, "birch+", kohler(238), (.03, .02, .97, .935), "Lemon", "K\u00f6hler's Medizinal-Pflanzen, 1887", "Missouri Botanical Garden"),
    "foxglove": ("herbs", .5, "birch+", kohler(362), (.03, .02, .97, .95), "Purple Foxglove", "K\u00f6hler's Medizinal-Pflanzen, 1887", "Missouri Botanical Garden"),
    "peppermint": ("herbs", .5, "birch+", kohler(372), (.03, .02, .97, .95), "Peppermint", "K\u00f6hler's Medizinal-Pflanzen, 1887", "Missouri Botanical Garden"),
    "hollyhock": ("herbs", .5, "birch+", kohler(272), (.03, .02, .97, .95), "Hollyhock", "K\u00f6hler's Medizinal-Pflanzen, 1887", "Missouri Botanical Garden"),
    "valerian": ("herbs", .5, "birch+", kohler(328), (.03, .02, .97, .95), "Valerian", "K\u00f6hler's Medizinal-Pflanzen, 1887", "Missouri Botanical Garden"),
    "mullein": ("herbs", .5, "birch+", kohler(324), (.03, .02, .97, .95), "Mullein", "K\u00f6hler's Medizinal-Pflanzen, 1887", "Missouri Botanical Garden"),
    "apothecary": ("herbs", .46, "black", well("yxa2g223", "V0010711"), (.03, .02, .965, .985), "The Apothecary", "Dr. Rock, engraving, about 1750", WELLCOME),
    "cat_boat": ("herbs", .3, "birch+", nlm("101402376"), (.055, .02, .985, .965), "Dr. Thomas' Eclectric Oil", "Trade card, late 1800s", NLM),
    "goldfish": ("herbs", .23, "birch+", nlm("101703875"), (.01, .01, .99, .952), "Take Parker's Sarsaparilla", "Trade card, late 1800s", NLM),
    "yellow_dock": ("herbs", .3, "birch+", nlm("101444423"), (.012, .01, .985, .957), "Dr. Morse's Yellow Dock Root", "Trade card, late 1800s", NLM),
    # X-ray and the film room
    "frog": ("xray", .52, "black+", well("shuarr4t", "V0029531"), (.02, .03, .98, .975), "The Bones of a Frog", "Arthur Schuster, X-ray photograph, 1896", WELLCOME),
    "two_hands": ("xray", .5, "black+", well("sgcpgvkh", "V0029554"), (.01, .01, .99, .99), "Two Hands", "Arthur Schuster, X-ray photograph, 1896", WELLCOME),
    "hand_with_ring": ("xray", .52, "black+", well("p8sgse95", "V0029534"), (.01, .01, .99, .99), "A Hand With a Ring", "Arthur Schuster, X-ray photograph, 1896", WELLCOME),
    "spool": ("xray", .52, "black+", well("b5dwctu2", "V0029524"), (.0, .0, 1, 1), "Wire on a Wooden Spool", "Wilhelm Conrad R\u00f6ntgen, X-ray photograph, 1895", WELLCOME),
    "xray_1909": ("xray", .36, "black+", nlm("101403417"), (.0, .0, 1, 1), "X-Ray Department", "Photograph, 1909", NLM),
    "century_maid": ("xray", .56, "birch", well("qsgucbrq", "V0042244EL"), (.012, .01, .99, 1), 'A "Century" Maid', "Louis Crusius, calendar, 1898", WELLCOME),
    "ein_stein": ("xray", .56, "birch", well("nw7mjk2w", "V0042248EL"), (.012, .01, .99, .99), '"Ein Stein!"', "Louis Crusius, calendar, 1899", WELLCOME),
    # Consulting
    "rhinoceros": ("anatomy", .8, "oak", commons("Clara_Rhinoceros_from_Bernhard_Siegfried_Albinus_TAB_IV_-_1749.jpg", "Public domain (published 1749)"), (.026, .017, .968, .976), "Skeleton and Rhinoceros", "Jan Wandelaar for B. S. Albinus, 1749", "Via Wikimedia Commons"),
    "thinking": ("anatomy", .62, "oak+", well("jexbmp4v", "V0008021EL"), (.05, .01, .95, .92), "A Skeleton Thinking", "John Tinney after Andreas Vesalius, 1743", WELLCOME),
    "map_of_the_ear": ("anatomy", .5, "black+", well("xn6p2e6m", "V0047682"), (.02, .03, .98, .97), "A Map of the Ear", "George Kirtland, colored engraving, 1815", WELLCOME),
    "the_hand": ("anatomy", .36, "black+", well("z3p6av79", "V0008612"), (.035, .05, .96, .925), "The Construction of the Hand", "After J. A. Vinter, lithograph, 1868", WELLCOME),
    "views_of_the_head": ("anatomy", .52, "black", well("mq5nx8ax", "V0009482"), (.05, .05, .95, .95), "Gall and Spurzheim's Views", "C. Ingrey, lithograph, 1824", WELLCOME),
    "clean_teeth": ("anatomy", .74, "black", loc("92517367", "3g02715v"), (.131, .064, .873, .944), "Keep Your Teeth Clean", WPA + ", 1936-38", LC),
    "dental_care": ("anatomy", .62, "pins", nlm("101438118"), (0, 0, 1, 1), "Dental Care Keeps Him on the Job", PHS + ", 1942", NLM),
    "safety_first": ("anatomy", .62, "tape", nlm("101438124"), (0, 0, 1, 1), "Safety First Keeps Him on the Job", PHS + ", 1942", NLM),
    # The laboratory, surgery and the old theater
    "microscopes": ("lab", .58, "black", well("krvzjzkz", "V0025378"), (.01, .01, .99, .99), "Single Microscopes", "J. Pass, colored engraving, 1820", WELLCOME),
    "microscopic_objects": ("lab", .62, "black", well("en4yaaxg", "V0020489EL"), (.02, .015, .98, .985), "Microscopic Objects", "J. Scott, engraving, 1800s", WELLCOME),
    "snowflakes": ("lab", .62, "black", well("bczcpukj", "L0007433"), (.02, .02, .985, .985), "Snowflakes", "Johann Jakob Scheuchzer, about 1732", WELLCOME),
    "fly": ("lab", .74, "pins", nlm("101454785"), (.003, .003, .997, .997), "Never Give a Germ a Break", "U.S. War Department, 1944", NLM),
    "vaccinated": ("lab", .8, "birch", loc("98507705", "3f05173v"), (.075, .035, .93, .945), "Is Your Child Vaccinated?", WPA + ", Chicago, 1936-41", LC),
    "healthy_skin": ("lab", .62, "birch", nlm("101438120"), (0, 0, 1, 1), "Healthy Skin Keeps Him on the Job", PHS + ", 1942", NLM),
    "theatre_d": ("lab", .38, "black+", well("z23wta8v", "V0028944"), (.008, .012, .992, .985), "Nurses in Theatre D, London", "St Bartholomew's Hospital, photograph, about 1890", WELLCOME),
    "four_skeletons": ("lab", .66, "oak", well("cruuduwn", "V0020634"), (.03, .03, .97, .96), "Rabbit, Mole, Armadillo, Chameleon", "Lodge after Brown, engraving, 1791", WELLCOME),
    "with_a_spade": ("lab", .66, "oak", well("xgbfnt7n", "V0007857ER"), (.04, .02, .96, .955), "Skeleton With a Spade", "After Andreas Vesalius, engraving, 1778", WELLCOME),
}
HOLDERS = {"birch": "#b97a42", "black": "#1d1b1a", "oak": "#4c3220"}
PAINTS = {"paper": "#ebe3cd", "pin": "#1c3a94", "tape": "#d8c9a0"}


def get(url):
    for wait in (2, 20, 40, 60, 90, 120):
        time.sleep(wait)  # These are free services. Go gently.
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "old-prints-fetcher/1.0 (python-urllib)"}), timeout=90).read()
        except urllib.error.HTTPError as e:
            if e.code != 429:
                raise
    raise RuntimeError("Too busy: " + url)


def fetch(name, source):
    """The scan, and its line for docs/assets.csv. Stops if a library doesn't say it is free."""
    CACHE.mkdir(parents=True, exist_ok=True)
    scan, note = CACHE / f"{name}.jpg", CACHE / f"{name}.json"
    if not note.exists():
        why = source.get("why")
        if "nlm" in source:
            told = json.loads(get(f"https://collections.nlm.nih.gov/catalog/nlm:nlmuid-{source['nlm']}-img.json"))["data"]["attributes"]["drep.rights"]["attributes"]["value"]
            assert "believes this item to be in the public domain" in told, (name, told)
            why = "Public domain (the National Library of Medicine believes this item to be in the public domain)"
        elif "well" in source:
            work = json.loads(get(f"https://api.wellcomecollection.org/catalogue/v2/works/{source['well']}?include=images"))
            for one in work["images"]:
                about = json.loads(get(f"https://api.wellcomecollection.org/catalogue/v2/images/{one['id']}"))
                for place in about["locations"]:
                    if f"/{source['image']}/" in place["url"]:
                        why = {"pdm": "Public Domain Mark", "cc-0": "CC0"}[place["license"]["id"]]
            assert why, name
        if not scan.exists():
            scan.write_bytes(get(source["url"]))
        note.write_text(json.dumps({"why": why}))
    return Image.open(scan).convert("RGB"), json.loads(note.read_text())["why"]


def font(name, size):
    return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def card(title, by, owner):
    w, h = round(CARD[0] * CARD_DENSITY), round(CARD[1] * CARD_DENSITY)
    im = Image.new("RGB", (w * 2, h * 2), "#ece4cc")
    d = ImageDraw.Draw(im)
    d.rectangle([5, 5, w * 2 - 6, h * 2 - 6], outline="#17307f", width=3)
    for text, y, size, face, ink in ((title, 62, 58, "serif_bold", "#17307f"), (by, 130, 38, "typed", "#1c1916"), (owner, 186, 38, "typed", "#1c1916")):
        f = font(face, size)
        while f.getlength(text) > w * 2 - 44:
            size -= 1
            f = font(face, size)
        assert size > 20, text
        d.text((w, y), text, font=f, fill=ink, anchor="mm")
    return im.resize((w, h), Image.LANCZOS)


def strip(color, grain, seed):
    """Wood for the frames, with its grain along the strip."""
    from scipy.ndimage import gaussian_filter
    a = gaussian_filter(np.random.default_rng(seed).random((24, 256)), (1.0, 40), mode="wrap")
    a = (a - a.mean()) / a.std()
    rgb = np.array([int(color[i:i + 2], 16) for i in (1, 3, 5)])
    return Image.fromarray(np.clip(rgb * (1 + grain * a[..., None]), 0, 255).astype(np.uint8))


def pack(boxes):
    """Puts boxes (name, w, h) on one sheet, or returns None. Maximal rectangles, best short side."""
    free, placed = [(0, 0, SIZE, SIZE)], {}
    for name, w, h in sorted(boxes, key=lambda q: -max(q[1], q[2])):
        fits = [(min(fw - w, fh - h), y, x) for x, y, fw, fh in free if fw >= w and fh >= h]
        if not fits:
            return None
        _, y, x = min(fits)
        placed[name] = (x, y)
        rest = []
        for fx, fy, fw, fh in free:
            if x >= fx + fw or x + w <= fx or y >= fy + fh or y + h <= fy:
                rest.append((fx, fy, fw, fh))
                continue
            if x > fx: rest.append((fx, fy, x - fx, fh))
            if x + w < fx + fw: rest.append((x + w, fy, fx + fw - x - w, fh))
            if y > fy: rest.append((fx, fy, fw, y - fy))
            if y + h < fy + fh: rest.append((fx, y + h, fw, fy + fh - y - h))
        rest = list(dict.fromkeys(rest))
        free = [a for a in rest if not any(a != b and a[0] >= b[0] and a[1] >= b[1] and a[0] + a[2] <= b[0] + b[2] and a[1] + a[3] <= b[1] + b[3] for b in rest)]
    return placed


def make(sheet, names, pictures, cards):
    """One sheet of pictures. Returns where everything on it landed."""
    small = {**{n: strip(c, 0 if n == "black" else .1, i) for i, (n, c) in enumerate(HOLDERS.items())}, **{n: Image.new("RGB", (16, 16), c) for n, c in PAINTS.items()}}

    def boxes(density):
        o = [(n, im.width + 2 * PAD, im.height + 2 * PAD) for n, im in small.items()]
        for n in names:
            im = pictures[n]
            h = min(round(PRINTS[n][1] * density), round(im.height * 1.15))  # Hardly larger than the scan.
            o += [(n, round(h * im.width / im.height) + 2 * PAD, h + 2 * PAD), (n + ".card", cards[n].width + 2 * PAD, cards[n].height + 2 * PAD)]
        return o
    density = next(d for d in range(1900, 300, -10) if pack(boxes(d)))
    placed, full, at = pack(boxes(density)), Image.new("RGB", (SIZE, SIZE), "#8a7d68"), {}
    for n, w, h in boxes(density):
        im = small.get(n) or (cards[n[:-5]] if n.endswith(".card") else pictures[n])
        im = im.resize((w - 2 * PAD, h - 2 * PAD), Image.LANCZOS)
        x, y = placed[n]
        full.paste(Image.fromarray(np.pad(np.asarray(im), ((PAD, PAD), (PAD, PAD), (0, 0)), "edge")), (x, y))
        at[n] = [x + PAD, y + PAD, w - 2 * PAD, h - 2 * PAD]
    out = ROOT / "art/textures/hospital_prints"
    out.mkdir(exist_ok=True)
    full.save(out / f"{sheet}.webp", quality=86, method=6)
    print(sheet, len(names), "pictures,", density, "pixels in a meter,", (out / f"{sheet}.webp").stat().st_size // 1024, "KB")
    return {"paints": {n: at[n] for n in small}, "pictures": {n: {"size": [round(PRINTS[n][1] * at[n][2] / at[n][3], 4), PRINTS[n][1]], "frame": PRINTS[n][2], "at": at[n], "card": at[n + ".card"]} for n in names}}


def main():
    pictures, cards, why = {}, {}, {}
    for name, (sheet, tall, frame, source, by, *words) in PRINTS.items():
        im, why[name] = fetch(name, source)
        w, h = im.size
        pictures[name] = im.crop((round(by[0] * w), round(by[1] * h), round(by[2] * w), round(by[3] * h)))
        cards[name] = card(*words)
    index = {}
    for sheet in dict.fromkeys(p[0] for p in PRINTS.values()):
        index[sheet] = make(sheet, [n for n in PRINTS if PRINTS[n][0] == sheet], pictures, cards)
    text = ",\n".join(f'  "{s}": {{ "paints": {json.dumps(v["paints"])}, "pictures": {{\n' + ",\n".join(f'    "{n}": {json.dumps(p)}' for n, p in v["pictures"].items()) + "\n  }}" for s, v in index.items())
    (ROOT / "data/hospital/prints.json").write_text("{\n" + text + "\n}\n")
    rows = io.StringIO()
    csv.writer(rows, lineterminator="\n").writerows([f"art/textures/hospital_prints/{p[0]}.webp ({n})", f"{p[5]}; {p[7]}; trimmed by tools/hospital/prints.py", p[3]["page"], p[6], why[n]] for n, p in PRINTS.items())
    with open("/tmp/hale/csv.lock" if Path("/tmp/hale").exists() else "/dev/null", "a") as lock:
        if lock.name != "/dev/null":
            fcntl.flock(lock, fcntl.LOCK_EX)
        table = ROOT / "docs/assets.csv"
        keep = [line for line in table.read_text().splitlines(True) if not re.match(r'"?art/textures/hospital_prints/', line)]
        table.write_text("".join(keep) + rows.getvalue())


if __name__ == "__main__":
    main()
