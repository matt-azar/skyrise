#!/usr/bin/env python3
"""Prepares the jazz club's photographs, posters and sheet music.

  tools/jazz_club/gallery_pictures.py CACHE_FOLDER [CONTACT_SHEET.jpg LIST.txt]
  tools/jazz_club/gallery_pictures.py --cards deuces_door mister    Types only these cards again

Fetches each picture, trims it, types a caption card for the photographs, and packs them into
art/textures/jazz_gallery/*.webp. Where each one landed goes in data/jazz_club/pictures.json, for
game/props/jazz_club/gallery/picture.gd. Sources go in docs/assets.csv.

The photographs are by William P. Gottlieb, who gave them to the public domain on February 16, 2010.
The WPA posters were made for the Federal Art Project. The sheet music was published before 1931.
"""
import csv, io, json, sys, time, urllib.request
import numpy as np
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "museum"))
ROOT = Path(__file__).resolve().parents[2]
CACHE = Path(sys.argv[1])
SIZE, PAD = 2048, 6
CARD = (0.24, 0.085) # Meters.
CARD_PIXELS = (460, 163)
DENSE = {"photo": 576, "wpa": 600, "music": 640} # Pixels along the longer side.
LONG = {"photo": 0.46, "wpa": 0.75, "music": 0.36} # Meters along the longer side, unless a prop sets its own.
LOC = "https://www.loc.gov/item/"
AUTO, EDGE = None, (.006, .006, .994, .994)

# name: (number at the Library of Congress, trim, title, place and date, a line more)
# Trim is left, top, right and bottom as parts of the scan. AUTO finds the black edge of the negative.
PHOTOS = {
 "apollo": (7408, AUTO, "Apollo Theatre", "Harlem, 1946-48", "Arnett Cobb and Sid Catlett on the marquee."),
 "street_neon": (7693, AUTO, "52nd Street", "New York, July 1948", ""),
 "street_deuces": (7697, AUTO, "52nd Street", "New York, about 1948", "The Three Deuces and the Carousel."),
 "street_singer": (8620, AUTO, "52nd Street", "New York, about 1948", ""),
 "street_lamp": (7734, (.05, .045, .95, .915), "Dizzy Gillespie", "52nd Street, 1946-48", "Under the sign for West 52nd."),
 "deuces_door": (8147, AUTO, "Gilbert J. Pinkus", "Three Deuces, August 1947", "Doorman at the Three Deuces."),
 "nicks": (8115, AUTO, "Russell, Spanier, Mole, Grauso", "Nick's Tavern, June 1946", ""),
 "mintons": (8074, AUTO, "Monk, McGhee, Eldridge, Hill", "Minton's Playhouse, September 1947", "Left to right, by the awning."),
 "wagon": (8133, AUTO, "The Jazz Wagon", "Times Square, July 1947", "Marshall, Hodes, Williams, Scott and Goodwin."),
 "wagon_horse": (8135, AUTO, "The Jazz Wagon", "Times Square, July 1947", ""),
 "record_shop": (7571, AUTO, "Commodore Record Shop", "New York, August 1947", "Milt Gabler, Herbie Hill, Lou Blum, Jack Crystal."),
 "delaunay": (7608, AUTO, "Charles Delaunay, Walter Schaap", "52nd Street, October 1946", ""),
 "condons": (7574, AUTO, "Eddie Condon's", "New York, 1946-48", "Russell, Kaminsky, Davison, Brunis, Freeman."),
 "holiday": (7855, (.158, .135, .895, .88), "Billie Holiday", "Downbeat, February 1947", ""),
 "holiday_microphone": (7859, AUTO, "Billie Holiday", "Downbeat, February 1947", ""),
 "holiday_mister": (7861, AUTO, "Billie Holiday and Mister", "Dressing room, June 1946", "Mister is the dog."),
 "mister": (8743, AUTO, "Mister", "New York, 1946-48", "Billie Holiday's dog."),
 "fitzgerald": (7705, AUTO, "Ella Fitzgerald", "Downbeat, September 1947", "Ray Brown, Milt Jackson, Timmie Rosenkrantz."),
 "vaughan": (8362, AUTO, "Sarah Vaughan", "Cafe Society Downtown, August 1946", ""),
 "horne": (7863, AUTO, "Lena Horne", "New York, 1946-48", ""),
 "rushing": (8222, AUTO, "Jimmy Rushing", "Aquarium, October 1946", "He sang with Count Basie."),
 "ellington": (7643, AUTO, "Duke Ellington", "Paramount Theater, September 1946", "In his dressing room."),
 "basie": (7444, AUTO, "Count Basie", "Aquarium, 1946-48", ""),
 "monk": (8072, AUTO, "Thelonious Monk", "Minton's Playhouse, September 1947", ""),
 "cole": (7558, AUTO, "Nat King Cole", "New York, June 1947", ""),
 "hines": (7847, AUTO, "Earl Hines", "New York, March 1947", ""),
 "williams": (8407, AUTO, "Mary Lou Williams", "New York, about 1946", ""),
 "williams_home": (8411, AUTO, "Mary Lou Williams at Home", "New York, August 1947", "Teagarden, Bailey, Dameron, Jones and Orent came by."),
 "carroll": (7516, AUTO, "Barbara Carroll", "Downbeat, September 1947", "Clyde Lombardi, bass. Chuck Wayne, guitar."),
 "dardanelle": (7588, AUTO, "Dardanelle", "Hickory House, July 1947", ""),
 "armstrong": (7409, AUTO, "Louis Armstrong", "Carnegie Hall, April 1947", "The horn is borrowed. His had been stolen."),
 "parker": (8145, AUTO, "Charlie Parker", "Three Deuces, August 1947", "Potter, Davis, Jordan and Roach behind him."),
 "eldridge": (7640, AUTO, "Roy Eldridge", "Spotlite, November 1946", ""),
 "bechet": (7455, AUTO, "Sidney Bechet", "Jimmy Ryan's, June 1947", "Soprano saxophone."),
 "goodman": (7767, AUTO, "Benny Goodman", "400 Restaurant, July 1946", ""),
 "pee_wee": (8225, AUTO, "Pee Wee Russell", "Eddie Condon's, 1946-48", ""),
 "hawkins": (7832, AUTO, "Coleman Hawkins, Miles Davis", "Three Deuces, July 1947", ""),
 "young": (8430, AUTO, "Lester Young", "Spotlite, September 1946", ""),
 "cobb": (7549, AUTO, "Arnett Cobb", "Downbeat, 1946-48", ""),
 "brown": (7483, AUTO, "Lawrence Brown", "Aquarium, November 1946", "He played with Duke Ellington."),
 "wells": (8382, AUTO, "Dicky Wells", "Eddie Condon's, January 1947", ""),
 "reinhardt": (8195, AUTO, "Django Reinhardt", "Aquarium, November 1946", "On tour with Duke Ellington."),
 "harp": (8056, AUTO, "Adele Girard and Joe Marsala", "Hickory House, 1946-48", ""),
 "pettiford": (7660, AUTO, "Oscar Pettiford, Junior Raglin", "Aquarium, November 1946", "Two basses."),
 "foster": (7715, AUTO, "Pops Foster", "Ole South, February 1947", ""),
 "south": (8272, AUTO, "Eddie South", "Cafe Society Uptown, December 1946", ""),
 "stuff_smith": (8258, AUTO, "Stuff Smith", "Kelly's Stable, September 1946", ""),
 "hampton": (7811, AUTO, "Lionel Hampton", "Aquarium, June 1946", ""),
 "norvo": (8119, AUTO, "Red Norvo", "New York, February 1947", ""),
 "catlett": (7522, AUTO, "Sid Catlett", "New York, March 1947", ""),
 "greer": (7779, AUTO, "Sonny Greer", "Aquarium, November 1946", ""),
 "roach": (8211, AUTO, "Max Roach", "Three Deuces, October 1947", ""),
 "dodds": (7617, AUTO, "Baby Dodds", "Ole South, December 1946", ""),
 "tough": (8349, AUTO, "Dave Tough", "Eddie Condon's, September 1946", ""),
 "tuesdays": (None, AUTO, "Reserved", "", ""),
 "dancers": (9031, AUTO, "Rehearsal", "Radio City Music Hall, June 1947", ""),
}
# name: (number at the Library of Congress, trim, title, what it was for)
WPA = {
 "wpa_piano": (98516606, EDGE, "Songs and Piano Music", "Federal Music Project, Brooklyn, 1936-41"),
 "wpa_baton": (98514961, EDGE, "Theatre of Music", "Federal Music Project, New York, 1936-41"),
 "wpa_symphony": (98515065, AUTO, "Symphony Concerts", "Federal Music Project, New York, 1936-41"),
 "wpa_carnival": (98518636, EDGE, "Water Carnival", "Central Park, New York, 1936"),
 "wpa_gondola": (98518392, EDGE, "Water Carnival", "Central Park, New York, 1936"),
 "wpa_conductor": (98516715, EDGE, "Free Band Concerts", "Brooklyn Museum, 1936-41"),
 "wpa_roof": (98516757, AUTO, "8 Roof Garden Concerts", "Jamaica, Queens, 1936-41"),
 "wpa_tuba": (98518687, AUTO, "Senior Amateur Music Contest", "Central Park, New York, 1936"),
 "wpa_cello": (98513651, AUTO, "Free Orchestra and Band Concerts", "East Broadway, New York, 1936-41"),
 "wpa_lyre": (98516711, EDGE, "Free Symphony Concerts", "The Bronx, New York, 1936-41"),
 "wpa_brahms": (97502884, (.158, .055, .855, .94), "Brahms Symphony Series", "Federal Music Theatre, New York, 1938"),
 "wpa_tramps": (98514968, EDGE, "Young Tramps", "Federal Dance Theatre, New York, 1936-37"),
 "wpa_banjo": (98518598, AUTO, "Senior Amateur Musical Contest", "Central Park, New York, 1936"),
 "wpa_guitar": (98518373, AUTO, "Senior Amateur Musical Contest", "Central Park, New York, 1936"),
 "wpa_robot": (98514982, EDGE, "The Romance of Robot", "Two chamber operas, New York, 1936-41"),
 "wpa_vaudeville": (98516047, (.03, .03, .97, .97), "Vaudeville, 9 Big Acts", "Federal Variety Theatre, New York, 1936-37"),
 "wpa_quartet": (98518601, EDGE, "Final Barbershop Quartet Concert", "Central Park, New York, 1936"),
 "wpa_ball": (98514345, (.055, .045, .95, .95), "The President's Birthday Ball", "President Hotel, on the Boardwalk, 1936-39"),
 "wpa_swing": (98507614, AUTO, "Swing Parade", "Alcazar Theater, California, 1937"),
 "wpa_ten_acts": (98516896, AUTO, "10 Acts All Star Vaudeville", "Now and Then Hall, Salem, 1938"),
 "wpa_midnight": (98517785, AUTO, "Vaudeville Frolic", "A midnight show for New Year's Eve, 1936-41"),
 "wpa_bass": (98509669, EDGE, "American Concert Orchestra", "Federal Music Project, Illinois, 1936"),
 "wpa_hero": (98516014, EDGE, "A Hero Is Born", "Adelphi Theatre, New York, 1936-37"),
 "wpa_skating": (98518535, EDGE, "Halloween Roller Skating Carnival", "Central Park, New York, 1936"),
 "wpa_dance": (2001695225, EDGE, "Festival of Modern Dance", "Myra Kinch and Group, California, 1938"),
}
# name: (id at the Internet Archive, trim, title, who wrote it, year)
MUSIC = {
 "music_dardanella": ("SM001853", AUTO, "Dardanella", "Felix Bernard, Johnny S. Black, Fred Fisher", 1919),
 "music_owl": ("SM003214", AUTO, "The Alcoholic Blues", "Edward Laska, Albert Von Tilzer", 1919),
 "music_sneak": ("SM002262", AUTO, "The Sneak", "Nacio Herb Brown", 1922),
 "music_doodle": ("SM001808", AUTO, "Doodle-Doo-Doo", "Art Kassel, Mel Stitzel", 1924),
 "music_moon_seat": ("SM003393", (.012, .006, .988, .994), "I'll Sit Right on the Moon", "James V. Monaco", 1912),
 "music_chicken": ("SM001812", AUTO, "There's a Trick in Pickin' a Chick-Chick-Chicken", "Charlie Tobias, Coleman Goetz, Russel Robinson", 1927),
 "music_moonlight": ("SM003201", AUTO, "Moonlight", "Con Conrad", 1921),
 "music_nora": ("SM001477", AUTO, "No, No, Nora", "Gus Kahn, Ted Fiorito, Ernie Erdman", 1923),
 "music_wabash": ("SM001439", AUTO, "Wabash Blues", "Dave Ringle, Fred Meinken", 1921),
 "music_dusting": ("SM000376", AUTO, "Dusting the Keys", "Edward B. Claypoole, J. Edward Killalea", 1923),
 "music_melodious": ("SM002915", AUTO, "Melodious Jazz", "Blanche Merrill, M. K. Jerome", 1920),
 "music_mamma": ("SM001739", AUTO, "You've Got to See Mamma Ev'ry Night", "Billy Rose, Con Conrad", 1923),
 "music_charleston": ("SM002492", AUTO, "Charleston", "Cecil Mack, Jimmy Johnson", 1923),
 "music_swing": ("SM001059", AUTO, "Swing Me in the Moonlight", "A. J. Mills, Maurice Scott", 1922),
 "music_scandals": ("SM002059", AUTO, "The Birth of the Blues", "B. G. DeSylva, Lew Brown, Ray Henderson", 1926),
 "music_question": ("carner_42_2091", EDGE, "Aunt Hagar's Children Blues", "W. C. Handy", 1921),
 "music_babies": ("carner_76_2_1", EDGE, "Jazz Babies' Ball", "Charles Bayha, Maceo Pinkard", 1920),
 "music_repertoire": ("carner_41_2025", EDGE, "The Jazz-Dance Repertoire", "Chris Smith, Shelton Brooks", 1920),
 "music_dog": ("carner_42_2066", EDGE, "Yellow Dog Blues", "W. C. Handy", 1920),
 "music_down_hearted": ("carner_7_304", EDGE, "Down Hearted Blues", "Alberta Hunter, Lovie Austin", 1923),
}


def get(url):
    for again in range(5):
        try:
            data = urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "skyrise-assets/1.0"}), timeout=120).read()
            time.sleep(1.5) # These are free services. Go gently.
            return data
        except OSError as problem:
            print("again:", url, problem); time.sleep(30)
    raise SystemExit("Could not fetch " + url)


def fetch(id, kind):
    """The scan, and its line for docs/assets.csv."""
    key = f"{id + 2023860000 if kind == 'photo' else id}"
    scan, note = CACHE / f"{key}.jpg", CACHE / f"{key}.json"
    if kind == "music":
        if not scan.exists(): scan.write_bytes(get(f"https://archive.org/download/{id}/page/n0_w900.jpg"))
        return Image.open(scan).convert("RGB"), None
    if not note.exists():
        note.write_text(json.dumps(json.loads(get(f"{LOC}{key}/?fo=json&at=item"))["item"]))
    item = json.loads(note.read_text())
    assert "public domain" in str(item["rights_advisory"]) or "No known restrictions" in str(item["rights_advisory"]), item
    if not scan.exists():
        urls = [u.split("#")[0] for u in item["image_url"]]
        scan.write_bytes(get(urls[0].replace("pct:6.25", "pct:50" if id == 8195 else "pct:25") if kind == "photo" else urls[-1]))
    title = item["title"].strip(" []/.").replace("[", "").replace("]", "").replace(" [presents]", " presents")
    if kind == "photo": return Image.open(scan).convert("RGB"), [title, f"{LOC}{key}/", "William P. Gottlieb", "Public domain (dedicated by the photographer, February 16, 2010)"]
    return Image.open(scan).convert("RGB"), [f"{title}, WPA poster", f"{LOC}{key}/", "Federal Art Project (U.S.)", "Public domain (work of the U.S. government; no known restrictions, Library of Congress)"]


def edges(im, kind):
    """Finds the picture inside the black border of a negative, or a poster on its dark backing."""
    a = np.asarray(im.convert("L"), float); h, w = a.shape
    out = []
    for lines in (a, a[:, ::-1], a.T, a.T[:, ::-1]): # Left, right, top, bottom.
        tall, wide = lines.shape
        middle = lines[int(tall * .2):int(tall * .8)]
        if kind == "photo": # The last dark or paper-white line near the edge.
            dark = [i + 1 for i in range(int(wide * .085)) if np.percentile(middle[:, i], 92) < 26 or np.percentile(middle[:, i], 40) > 236]
            inside = max(dark, default=0)
        else: # Inward until it gets light.
            light = np.percentile(middle, 50, axis=0) > 78
            most = int(wide * (.17 if kind == "wpa" else .035))
            inside = next((i for i in range(most) if light[i:i + 6].all()), most)
        out.append(inside / wide)
    left, right, top, bottom = [v + (.014 if kind == "photo" else .006) for v in out]
    if kind == "photo": left, right, top, bottom = [max(v, .045) for v in (left, right, top, bottom)]
    return left, top, 1 - right, 1 - bottom


def trim(im, by, kind):
    if by is AUTO: by = edges(im, kind)
    if by is EDGE and kind == "wpa": by = (.018, .014, .982, .986)
    w, h = im.size
    im = im.crop((round(by[0] * w), round(by[1] * h), round(by[2] * w), round(by[3] * h)))
    if kind == "photo":
        a = np.asarray(im, float)
        if np.abs(a[..., 0] - a[..., 2]).mean() < 4: # A little warmth, as old paper has.
            g = np.asarray(ImageOps.autocontrast(im.convert("L"), cutoff=(0.5, 0.3)), float)[..., None] / 255
            im = Image.fromarray(np.uint8(np.clip(np.array([14, 11, 10]) + g * np.array([236, 229, 214]), 0, 255)))
    return im


def font(name, size): return ImageFont.truetype(str(ROOT / f"art/fonts/{name}.ttf"), size)


def card(title, place, line):
    """A caption, typed on cream card."""
    w, h = CARD_PIXELS[0] * 2, CARD_PIXELS[1] * 2
    im = Image.new("RGB", (w, h), "#e9dfc6"); d = ImageDraw.Draw(im)
    rows = [r for r in ((title, 58), (place, 42), (line, 42)) if r[0]]
    y = h / 2 - (len(rows) - 1) * 37
    for text, size in rows:
        while font("typed", size).getlength(text) > w - 70: size -= 1
        d.text((36, y), text, font=font("typed", size), fill="#26211c", anchor="lm"); y += 76
    return im.resize(CARD_PIXELS, Image.LANCZOS)


def blank():
    """Where a photograph was for years, the card behind it is paler."""
    from scipy.ndimage import gaussian_filter
    a = np.zeros((590, 590)); a[70:520, 90:500] = 1
    a = gaussian_filter(a, 2.5) * 14 + gaussian_filter(np.random.default_rng(4).normal(0, 1, a.shape), 1.2) * 4
    return Image.fromarray(np.uint8(np.clip(np.array([196, 184, 158]) + a[..., None], 0, 255)))


def pack(boxes):
    """Puts boxes (name, w, h) on one sheet, or returns None. Maximal rectangles, best short side."""
    free, placed = [(0, 0, SIZE, SIZE)], {}
    for name, w, h in sorted(boxes, key=lambda q: -max(q[1], q[2])):
        fits = [(min(fw - w, fh - h), y, x) for x, y, fw, fh in free if fw >= w and fh >= h]
        if not fits: return None
        _, y, x = min(fits); placed[name] = (x, y); rest = []
        for fx, fy, fw, fh in free:
            if x >= fx + fw or x + w <= fx or y >= fy + fh or y + h <= fy: rest.append((fx, fy, fw, fh)); continue
            if x > fx: rest.append((fx, fy, x - fx, fh))
            if x + w < fx + fw: rest.append((x + w, fy, fx + fw - x - w, fh))
            if y > fy: rest.append((fx, fy, fw, y - fy))
            if y + h < fy + fh: rest.append((fx, y + h, fw, fy + fh - y - h))
        rest = list(dict.fromkeys(rest))
        free = [a for a in rest if not any(a != b and a[0] >= b[0] and a[1] >= b[1] and a[0] + a[2] <= b[0] + b[2] and a[1] + a[3] <= b[1] + b[3] for b in rest)]
    return placed


def sized(im, long):
    k = long / max(im.size)
    return im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)


def main():
    CACHE.mkdir(parents=True, exist_ok=True)
    made, known, rows, things = {}, {}, [], {}
    for kind, table in (("photo", PHOTOS), ("wpa", WPA), ("music", MUSIC)):
        for name, (id, by, title, *words) in table.items():
            if id is None: im, row = blank(), ["An empty mat, painted by tools/jazz_club/gallery_pictures.py", "Made for Skyrise", "Skyrise", "Own work"]
            else: im, row = fetch(id, kind)
            im = im if id is None else sized(trim(im, by, kind), DENSE[kind]); things[name] = im
            shape = [round(LONG[kind] * v / max(im.size), 4) for v in im.size]
            entry = {"kind": kind, "size": shape, "title": title}
            if kind == "photo":
                entry |= {"place": words[0], "line": words[1]}; made[name] = card(title, *words)
            elif kind == "wpa": entry["place"] = words[0]
            else:
                entry["place"] = f"{words[0]}, {words[1]}"
                row = [f"{title} ({words[1]}), sheet music cover", f"https://archive.org/details/{id}", words[0], f"Public domain in the United States (published {words[1]})"]
            known[name] = entry; rows.append((name, row))
    out = ROOT / "art/textures/jazz_gallery"; out.mkdir(parents=True, exist_ok=True)
    for old in out.glob("*.webp"): old.unlink()
    sheets = {}
    for kind in ("photo", "wpa", "music"):
        waiting = [n for n in known if known[n]["kind"] == kind]; number = 0
        def boxes(names): return [b for n in names for b in [(n, things[n].width + 2 * PAD, things[n].height + 2 * PAD)] + ([(n + ".card", CARD_PIXELS[0] + 2 * PAD, CARD_PIXELS[1] + 2 * PAD)] if n in made else [])]
        while waiting:
            number += 1; mine = []
            for n in list(waiting):
                if pack(boxes(mine + [n])): mine.append(n); waiting.remove(n)
                elif len(waiting) and len(mine) > 9: break
            placed = pack(boxes(mine)); full = Image.new("RGB", (SIZE, SIZE), "#6b5a48"); sheet = f"{kind}_{number}"
            for n, w, h in boxes(mine):
                im = made[n[:-5]] if n.endswith(".card") else things[n]; x, y = placed[n]
                full.paste(Image.fromarray(np.pad(np.asarray(im), ((PAD, PAD), (PAD, PAD), (0, 0)), "edge")), (x, y))
                at = [x + PAD, y + PAD, w - 2 * PAD, h - 2 * PAD]
                if n.endswith(".card"): known[n[:-5]]["card"] = at
                else: known[n] |= {"sheet": sheet, "at": at}
            full.save(out / f"{sheet}.webp", quality=87, method=6); sheets[sheet] = len(mine)
            print(sheet, len(mine), "pictures,", (out / f"{sheet}.webp").stat().st_size // 1024, "KB")
    print("in all", sum(p.stat().st_size for p in out.glob("*.webp")) // 1024, "KB,", len(known), "pictures")
    (ROOT / "data/jazz_club").mkdir(exist_ok=True)
    (ROOT / "data/jazz_club/pictures.json").write_text("{\n" + ",\n".join(f'  "{n}": {json.dumps(k, ensure_ascii=False)}' for n, k in known.items()) + "\n}\n")
    table = ROOT / "docs/assets.csv"; keep = [l for l in table.read_text().splitlines(True) if not l.startswith(("art/textures/jazz_gallery/", '"art/textures/jazz_gallery/')) or " (card" in l or "(" not in l.split(",")[0]]
    new = io.StringIO(); csv.writer(new, lineterminator="\n").writerows([[f"art/textures/jazz_gallery/{known[n]['sheet']}.webp ({n})", *row] for n, row in rows])
    table.write_text("".join(keep) + new.getvalue())
    if len(sys.argv) > 3: contact(things, known)


def retype(names):
    """Types caption cards again on the sheets as they are, after their words changed here and in pictures.json."""
    known = json.loads((ROOT / "data/jazz_club/pictures.json").read_text()); sheets = {}
    for n in names:
        k = known[n]; path = ROOT / f"art/textures/jazz_gallery/{k['sheet']}.webp"
        if path not in sheets: sheets[path] = Image.open(path).convert("RGB")
        sheets[path].paste(card(k["title"], k["place"], k["line"]), tuple(k["card"][:2]))
    for path, im in sheets.items(): im.save(path, quality=92, method=6)


def contact(things, known):
    side, cols = 210, 11; names = list(known); im = Image.new("RGB", (cols * side, -(-len(names) // cols) * (side + 22)), "#f4efe2"); d = ImageDraw.Draw(im)
    for i, n in enumerate(names):
        x, y = i % cols * side, i // cols * (side + 22); one = things[n].copy(); one.thumbnail((side - 8, side - 8)); im.paste(one, (x + (side - one.width) // 2, y + 4)); d.text((x + side / 2, y + side + 4), n, font=font("sign", 16), fill="black", anchor="mt")
    im.save(sys.argv[2], quality=88)
    Path(sys.argv[3]).write_text("Put one on a wall with the kind jazz_picture: P('hall_photo_1', 'jazz_picture', x, z, yaw, y, picture='holiday')\nSee game/props/jazz_club/gallery/picture.gd for its frames and sizes. Width x height in meters, without the frame.\n\n"
        + "".join(f"{n:20} {k['size'][0]:.2f} x {k['size'][1]:.2f}  {k['title']}. {k['place']}. {k.get('line', '')}\n" for n, k in known.items()))


if __name__ == "__main__": retype(sys.argv[2:]) if sys.argv[1] == "--cards" else main()
