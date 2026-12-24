#!/usr/bin/env python3
"""Prints the great organ's music book, with Ambrose Quill's pencil in the margins.

  python3 -I tools/cathedral/organ_pages.py [FOLDER]     FOLDER keeps the downloads. Needs pdftoppm

The engraving is the Mutopia Project's (mutopiaproject.org), only from editions given to the public domain.
Staves are cut out of the first two pages of each score and set on our own paper. Writes one picture for each
opening of the book to art/pictures/cathedral_organ/, two pages side by side.
"""
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/pictures/cathedral_organ"
SITE = "https://www.mutopiaproject.org/ftp/"
W, H = 720, 936 # One page. It is 0.215 m wide.
INK, PENCIL, RED = (38, 32, 27), (62, 66, 82), (150, 44, 36)
FONTS = ROOT / "art/fonts"
FACES = {"bold": FONTS / "serif_bold.ttf", "roman": FONTS / "serif.ttf", "italic": FONTS / "serif_italic.ttf", "hand": FONTS / "hand.ttf"}

# id: score, title, composer, notes [(page, x, y, words, size, tilt)]
OPENINGS = {
    "toccata": ("BachJS/BWV565/ToccataFugue/ToccataFugue", "Toccata and Fugue in D minor", "J. S. Bach", [
        (0, 300, 150, "Everybody asks for this one.", 33, 2), (0, 40, 842, "Count the rests! The room is still playing.", 34, -1), (1, 330, 842, "Feet: excellent. A. Q.", 34, -2)]),
    "canon": (None, "Canon in D", "J. Pachelbel, arranged", [
        (0, 60, 760, "Two bars of bass, 28 times in the original.\nThe left foot has asked to be excused.", 33, -1), (1, 60, 90, "Weddings, 1961 to 1998: 412.\nBrides on time: 9.", 36, 1), (1, 60, 700, "The violins must never be louder than the crying.", 32, -1)]),
    "heaven": ("BachJS/BWV650/bwv650/bwv650", "Come thou, Jesus, from heaven to earth", "J. S. Bach", [
        (0, 40, 846, "Right hand is a bird. The tune is in the FEET.", 33, -1), (1, 280, 846, "4-foot stop, so it sings above.", 33, 1)]),
    "adorn": ("BachJS/BWV654/bwv654/bwv654", "Deck thyself, my soul", "J. S. Bach", [
        (0, 40, 846, "Slower than that. No, slower.", 36, -1), (1, 250, 850, "Hale wept. He says it was the peppermint.", 33, 1)]),
    "weep": ("BachJS/BWV622/OMenschMut/OMenschMut", "O Man, bewail thy grievous sin", "J. S. Bach", [
        (0, 40, 852, "Solo on the Choir. Tremulant, but not a wobble.", 31, -1), (1, 120, 800, "Last bar but one: do not hurry past that chord.\nNobody has ever been sorry they waited.", 33, -1)]),
    "saviour": ("BachJS/BWV599/bwv599/bwv599", "Come now, Savior of the heathen", "J. S. Bach", [
        (0, 40, 846, "First Sunday in Advent. Mittens off.", 35, -2), (1, 110, 640, "Good for warming up: one page, five voices,\nand the heat does not come on until eleven.", 33, 1)]),
    "prelude": ("FranckC/FWV30/PFMUT/PFMUT", "Prelude, op. 18", "C. Franck", [
        (0, 40, 852, "Oboe. OBOE. Not the Vox Humana, whatever it says.", 31, -1), (1, 300, 850, "Box half open here, like a door.", 33, 1)]),
    "finale": ("Mendelssohn-BartholdyF/O65/Mendelssohn_op65_6/Mendelssohn_op65_6", "Finale of the Sixth Sonata", "F. Mendelssohn", [
        (0, 40, 850, "Celeste for the last page. Then sit still.", 34, -1), (1, 260, 850, "For the end of the day.", 36, 1)]),
    "rejoicing": ("HandelGF/BWV351/LaRej/LaRej", "The Rejoicing", "G. F. Handel", [
        (0, 40, 854, "Chamade on the Choir. Warn the verger first.", 33, -1), (1, 80, 480, "Easter. The trumpets point straight down the nave.\nFourth pew says it parts their hair.", 34, 1)]),
    "passacaglia": ("BachJS/BWV582/bwv582/bwv582", "Passacaglia in C minor", "J. S. Bach", [
        (0, 40, 806, "Eight bars, alone, with the feet. This is why\none buys good shoes.", 32, -1), (1, 330, 850, "Twenty times. Vary it!", 35, 1)]),
    "hundredth": ("Anonymous/Old100-orig/Old100-orig", "Old Hundredth", "Tune of 1551", [
        (0, 60, 690, "They can all sing this one. Let them.\nPlay the last verse with everything out.", 35, -1), (1, 70, 130, "For the pupil", 44, 0), (1, 70, 210, "Press the push marked LEARN. The next key\nlights. The other hand and the feet follow you,\nand they will wait.", 34, 0),
        (1, 70, 420, "A wrong note is only a note nobody asked for.\nPlay the right one after it.", 34, 1), (1, 70, 600, "Pupils who finished:  Tolliver.  M.  Ivy.  Ivy.", 32, -1)]),
    "greensleeves": ("Traditional/greensleeves/greensleeves", "Greensleeves", "English, about 1580", [
        (0, 60, 800, "Flutes, and the box nearly shut.", 35, -1), (1, 70, 140, "Hale says it is not a hymn.\nIt has words about Christmas now.\nI have told him to take it up with the choir.", 35, 1), (1, 70, 520, "Two in a bar, like somebody walking home.", 34, -1)]),
    "rose": ("Anonymous/es_ist_ein_ros/es_ist_ein_ros", "Lo, how a rose", "M. Praetorius, 1609", [
        (0, 60, 690, "Celeste. Shut the box. Breathe where they breathe.", 32, -1), (1, 70, 140, "The bar lines are only a suggestion.\nSo is the snow.", 38, 1), (1, 70, 420, "Played it once with the lights out by mistake.\nHave done it on purpose ever since.", 34, -1)]),
    "praise": ("Anonymous/lobe_den_Herren/lobe_den_Herren", "Praise to the Lord", "Stralsund, 1665", [
        (0, 60, 690, "Saint Maren's day, going out.", 38, -1), (1, 70, 140, "Eleven boats: eleven chords at the end of verse 3.\nI leave a rest for the twelfth.", 34, 1), (1, 70, 470, "Congregation will drag. Do not wait for them.\nWait for them.", 36, -1)]),
}


def font(kind, size):
    return ImageFont.truetype(str(FACES[kind]), size)


def paper(seed):
    dice = np.random.default_rng(seed)
    base = np.ones((H, W, 3)) * (226, 214, 184)
    cloud = np.asarray(Image.fromarray((dice.random((14, 11)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)) / 255.0
    base *= 0.955 + 0.06 * cloud[..., None] + dice.normal(0, 0.008, (H, W, 1))
    y, x = np.mgrid[0:H, 0:W]
    edge = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y))
    base *= (0.9 + 0.1 * np.clip(edge / 60, 0, 1) ** 0.6)[..., None]
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))


def systems(score, folder):
    """The staves of the first pages of a score, as masks of ink, page by page."""
    path = folder / (Path(score).name + "-a4.pdf")
    if not path.exists():
        ask = urllib.request.Request(SITE + score + "-a4.pdf", headers={"User-Agent": "asset-fetch/1.0"})
        path.write_bytes(urllib.request.urlopen(ask, timeout=60).read())
    stem = folder / Path(score).name
    subprocess.run(["pdftoppm", "-r", "170", "-l", "5", "-gray", "-png", str(path), str(stem)], check=True)
    found = []
    for file in sorted(folder.glob(stem.name + "-*.png")):
        ink = 255 - np.asarray(Image.open(file).convert("L")).astype(float)
        dark = ink > 110
        wide = ink.shape[1]
        lines = np.where(dark.sum(1) > wide * 0.55)[0] # Staff lines
        if len(lines) == 0:
            continue
        full = dark.any(1)
        blocks, start = [], lines[0]
        for a, b in zip(lines, list(lines[1:]) + [10 ** 6]):
            gap = b - a
            # A new system starts where the staves' left edge, the brace or bar line, is broken.
            if gap > 25 and (b > 10 ** 5 or not dark[a + 2:b - 2, :int(wide * 0.5)].any(1).all() or not joined(dark, a, b)):
                blocks.append((start, a))
                start = b
        page = []
        for i, (a, b) in enumerate(blocks):
            if len([q for q in lines if a <= q <= b]) < 8: # The box with the edition's name, not a staff.
                continue
            top = max(a - 46, (blocks[i - 1][1] + a) // 2 if i else 0)
            low = min(b + (24 if i + 1 >= len(blocks) or blocks[i + 1][1] - blocks[i + 1][0] < 70 else 46), (b + blocks[i + 1][0]) // 2 if i + 1 < len(blocks) else ink.shape[0])
            cutout = ink[top:low]
            columns = np.where((cutout > 110).any(0))[0]
            page.append(cutout[:, max(columns[0] - 4, 0):columns[-1] + 4])
        found.append(page)
    return found


def joined(dark, a, b):
    """True if a line runs down from staff line a to staff line b: the bar at the left of a system."""
    return dark[a:b].all(0).any()


def lay(page, pieces, top, bottom):
    """Sets as many systems as fit between two heights."""
    room, wide = bottom - top, W - 84
    sized = []
    for ink in pieces:
        tall = round(ink.shape[0] * wide / ink.shape[1])
        if sum(q.size[1] for q in sized) + tall > room and sized:
            break
        sized.append(Image.fromarray(ink.astype(np.uint8)).resize((wide, tall), Image.LANCZOS))
    gap = min((room - sum(q.size[1] for q in sized)) / max(len(sized), 1), 46)
    y = top
    for mask in sized:
        page.paste(INK, (42, round(y)), mask)
        y += mask.size[1] + gap
    return len(sized)


def pencil(page, x, y, words, size, tilt, color=PENCIL):
    layer = Image.new("L", page.size, 0)
    draw = ImageDraw.Draw(layer)
    face = font("hand", size)
    while max(draw.textlength(line, font=face) for line in words.split("\n")) > W - x - 24:
        size -= 1
        face = font("hand", size)
    draw.multiline_text((x, y), words, font=face, fill=235, spacing=size * 0.18)
    page.paste(color, (0, 0), layer.rotate(tilt, center=(x, y), resample=Image.BICUBIC))


def center(draw, y, words, face, fill=INK):
    while draw.textlength(words, font=face) > W - 90:
        face = face.font_variant(size=face.size - 1)
    draw.text((W / 2, y), words, font=face, fill=fill, anchor="mm")


def canon_staves(folder):
    """The canon has no score of its own to cut up, so its bass and first strain are drawn here."""
    wide, one = 1300, 11
    hymn = systems(OPENINGS["rose"][0], folder)[0][0]
    rows = np.where((hymn > 110).sum(1) > hymn.shape[1] * 0.55)[0]
    top = [q for q in rows if q < rows[0] + (rows[-1] - rows[0]) / 2]
    clefs = {}
    for name, own in (("G", top), ("F", [q for q in rows if q not in top])):
        cutout = hymn[own[0] - 14:own[-1] + 16, 14:14 + int((own[-1] - own[0]) * 0.72)]
        tall = round(cutout.shape[0] * 8 * one / (own[-1] - own[0]))
        clefs[name] = np.asarray(Image.fromarray(cutout.astype(np.uint8)).resize((round(cutout.shape[1] * tall / cutout.shape[0]), tall), Image.LANCZOS))
    def staff(notes, clef, step):
        img = Image.new("L", (wide, 190), 0)
        d = ImageDraw.Draw(img)
        for i in range(5):
            d.line((10, 60 + i * one * 2 - 0, wide - 10, 60 + i * one * 2), fill=255, width=2)
        for x in (10, wide // 2 + 40, wide - 10):
            d.line((x, 60, x, 60 + 8 * one), fill=255, width=3)
        img.paste(255, (16, 42), Image.fromarray(clefs[clef].astype(np.uint8)))
        for i, up in enumerate(notes):
            x = 170 + i * step + (30 if i >= len(notes) / 2 else 0)
            y = 60 + 8 * one - up * one
            d.ellipse((x - 13, y - 9, x + 13, y + 9), fill=255)
            d.line((x + (12 if up < 4 else -12), y, x + (12 if up < 4 else -12), y + (-64 if up < 4 else 64)), fill=255, width=3)
            for ledger in list(range(-2, up - 1, -2)) + list(range(10, up + 1, 2)):
                d.line((x - 20, 60 + 8 * one - ledger * one, x + 20, 60 + 8 * one - ledger * one), fill=255, width=2)
        return np.asarray(img).astype(float)
    # Steps above the bottom line: E for the treble, G for the bass.
    bass = [4, 1, 2, -1, 0, -3, 0, 1]
    return [staff([8, 7, 6, 5, 4, 3, 4, 5], "G", 138), staff([6, 5, 4, 3, 2, 1, 2, 0], "G", 138), staff(bass, "F", 138)]


def main(folder):
    OUT.mkdir(parents=True, exist_ok=True)
    for i, (id, (score, title, composer, notes)) in enumerate(OPENINGS.items()):
        pages = [paper(i * 2), paper(i * 2 + 1)]
        draw = ImageDraw.Draw(pages[0])
        center(draw, 62, title, font("bold", 36))
        center(draw, 106, composer, font("italic", 24))
        cut = systems(score, folder) if score else [canon_staves(folder)]
        flat = [q for page in cut for q in page]
        low = min([y for p, _, y, *_ in notes if p == 0 and y > 300] + [900]) - 14
        used = lay(pages[0], flat, 175 if id == "toccata" else 145, low)
        if used < len(flat) and not any(p == 1 and y < 300 for p, _, y, *_ in notes):
            lay(pages[1], flat[used:], 56, min([y for p, _, y, *_ in notes if p == 1] + [900]) - 14)
        for page, x, y, words, size, tilt in notes:
            pencil(pages[page], x, y, words, size, tilt)
        for page, number in zip(pages, (i * 2 + 2, i * 2 + 3)):
            ImageDraw.Draw(page).text((44 if number % 2 == 0 else W - 44, H - 24), str(number), font=font("roman", 17), fill=INK, anchor="lm" if number % 2 == 0 else "rm")
        save(id, pages)
    # The first opening, and the last, which is ruled for the player's own.
    pages = [paper(90), paper(91)]
    draw = ImageDraw.Draw(pages[0])
    center(draw, 250, "MUSIC", font("bold", 74))
    center(draw, 335, "for the Great Organ", font("italic", 40))
    center(draw, 390, "of Saint Maren", font("italic", 40))
    center(draw, 800, "Property of the loft. Not to be taken down to the choir.", font("roman", 19))
    pencil(pages[0], 190, 520, "A. Quill\n41 years, and not one page lost.\n(One page lost.)", 38, -2)
    draw = ImageDraw.Draw(pages[1])
    center(draw, 84, "In this book", font("bold", 36))
    y = 150
    for i, (score, title, composer, _) in enumerate(OPENINGS.values()):
        draw.text((58, y), title, font=font("roman", 22), fill=INK, anchor="lm")
        draw.text((W - 58, y), str(i * 2 + 2), font=font("roman", 22), fill=INK, anchor="rm")
        draw.text((58, y + 23), composer, font=font("italic", 16), fill=(92, 80, 66), anchor="lm")
        y += 51
    pencil(pages[1], 60, 868, "PLAY for the organ to do it. LEARN for you to.", 31, -1)
    save("contents", pages)
    pages = [paper(92), paper(93)]
    for page in pages:
        draw = ImageDraw.Draw(page)
        for system in range(9):
            for line in range(5):
                y = 118 + system * 88 + line * 9
                draw.line((46, y, W - 46, y), fill=(112, 98, 80), width=1)
    pencil(pages[0], 60, 44, "This side up. The rest is yours.", 40, 0)
    save("own", pages)


# The console's engraved plates. Places are in meters from a panel's middle, the same as in organ_console.gd.
DENSE = 2400 # Dots for each meter
COLUMNS, ROWS = [-0.116, 0.0, 0.116], [0.212, 0.150, 0.088, 0.026, -0.044, -0.106, -0.168]
PANEL = (0.36, 0.53)
IVORY, ENGRAVED = (226, 215, 188, 255), (40, 30, 26, 255)


def plates():
    import json
    spec = json.loads((ROOT / "data/cathedral/organ_stops.json").read_text())
    sides = {"left": (("SWELL", "swell"), ("PEDAL", "pedal")), "right": (("GREAT", "great"), ("CHOIR", "choir"))}
    dice = np.random.default_rng(3)
    for side, groups in sides.items():
        image = Image.new("RGBA", (round(PANEL[0] * DENSE), round(PANEL[1] * DENSE)), (199, 154, 69, 0))
        draw = ImageDraw.Draw(image)
        spot = lambda u, v: ((u + PANEL[0] / 2) * DENSE, (PANEL[1] / 2 - v) * DENSE)
        for (heading, division), first, top in zip(groups, (0, 12), (0.250, -0.007)):
            draw.text(spot(0, top), heading, font=font("bold", 32), fill=(214, 170, 84, 255), anchor="mm")
            stops = [(q["name"], q["feet"]) for q in spec["divisions"][division]["stops"]]
            stops += [("", "")] if division == "great" else [] # The stop with no name.
            for i, (name, feet) in enumerate(stops):
                x, y = spot(COLUMNS[(first + i) % 3] + 0.022, ROWS[(first + i) // 3])
                tone = int(dice.integers(-9, 6))
                draw.rounded_rectangle((x - 82, y - 45, x + 82, y + 45), 9, fill=tuple(c + tone for c in IVORY[:3]) + (255,), outline=(120, 98, 62, 255), width=3)
                words = name.split(" ")
                lines = [name] if len(words) == 1 else [" ".join(words[:-1]), words[-1]]
                if len(lines) == 2 and feet and len(lines[1] + feet) < 11:
                    lines[1] += "  " + feet
                elif feet:
                    lines.append(feet)
                size = 29 if len(lines) < 3 else 25
                while lines and max(draw.textlength(q, font=font("roman", size)) for q in lines) > 150:
                    size -= 1
                for j, line in enumerate(lines):
                    draw.text((x, y + (j - (len(lines) - 1) / 2) * (size + 1)), line, font=font("roman", size), fill=ENGRAVED, anchor="mm")
        image.save(OUT / f"jamb_{side}.webp", quality=88, method=6)
    # Three strips: over the coupler tabs, under the pistons, under the pushes. Each is 0.8 m wide and 0.02 m tall.
    strips = Image.new("RGBA", (round(0.8 * DENSE), round(0.06 * DENSE)), (199, 154, 69, 0))
    draw = ImageDraw.Draw(strips)
    gold = (222, 180, 96, 255)
    put = lambda row, x, words, size, kind="bold": draw.text(((x + 0.4) * DENSE, (row + 0.5) * 0.02 * DENSE), words, font=font(kind, size), fill=gold, anchor="mm")
    for i, coupler in enumerate(spec["couplers"]):
        put(0, (i - 3) * 0.1, coupler["name"], 27, "roman")
    for i in range(8):
        put(1, (i - 3.5) * 0.06, str(i + 1), 34)
    put(1, -0.33, "SET", 30)
    put(1, 0.33, "CANCEL", 28)
    for i, words in enumerate(("PLAY", "LEARN", "RECORD", "HEAR")):
        put(2, (i - 1.5) * 0.15, words, 34)
    strips.save(OUT / "strips.webp", quality=88, method=6)


def save(id, pages):
    both = Image.new("RGB", (W * 2, H))
    both.paste(pages[0], (0, 0))
    both.paste(pages[1], (W, 0))
    shade = np.ones((H, W * 2, 1))
    x = np.abs(np.arange(W * 2) - W)
    shade *= (1 - 0.34 * np.exp(-x / 26))[None, :, None] # The gutter
    both = Image.fromarray((np.asarray(both) * shade).astype(np.uint8))
    both.save(OUT / f"{id}.webp", quality=72, method=6)


if __name__ == "__main__":
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(tempfile.mkdtemp())
    folder.mkdir(exist_ok=True)
    main(folder)
    plates()
