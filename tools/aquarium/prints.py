#!/usr/bin/env python3
"""Makes the pictures on the aquarium's walls: art/textures/aq_prints.webp.

It holds plates from Ernst Haeckel's Kunstformen der Natur (1904, public domain, scanned
by the Library of Congress) and the aquarium's own posters, in the order of ORDER, eight
to a row. The last strip has the colors of the frames. print.gd shows one of them.
Needs Pillow and the network. Pass a folder to keep the downloaded scans in.

Run tools/assets/vintage_posters.py after this: it hangs real posters over some of these.
"""
import sys, urllib.request
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2]
KEEP = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/aq_prints")
W, H, STRIP = 512, 748, 16
SEA, NAVY, BLACK, CREAM, BRASS, CORAL, MIST = "#0f3a38", "#12283f", "#0a0f16", "#ece3cc", "#d0a657", "#d5644a", "#8fb8b0"
# Name: the Library's picture number.
PLATES = {
    "hexacoralla": "07546", "discomedusae": "05316", "tree_jelly": "05317", "actiniae": "05318", "thuroidea": "05319", "acephala": "05320",
    "siphonophorae": "07554", "crinoidea": "07557", "trachomedusae": "07563", "gamochonia": "07588", "decapoda": "07616", "teleostei": "07617",
    "chelonia": "07619", "asteridea": "07576", "ostraciontes": "07578", "peromedusae": "07574",
}
POSTERS = ["opening", "bell", "late", "tap", "nine", "keepers", "listen", "sea"]
ORDER = list(PLATES) + POSTERS


def scan(name: str) -> Image.Image:
    number = PLATES[name]
    file = KEEP / f"{number}v.jpg"
    if not file.exists():
        KEEP.mkdir(parents=True, exist_ok=True)
        group = f"{number[:3]}00"
        url = f"https://tile.loc.gov/storage-services/service/pnp/ds/{group}/{number}v.jpg"
        ask = urllib.request.Request(url, headers={"User-Agent": "game-asset-fetch/1.0"})
        file.write_bytes(urllib.request.urlopen(ask, timeout=60).read())
    return Image.open(file).convert("RGB")


def plate(name: str) -> Image.Image:
    page = scan(name)
    w, h = page.size
    return page.crop((int(w * 0.085), int(h * 0.085), int(w * 0.865), int(h * 0.925))).resize((W, H), Image.LANCZOS)


class Poster:
    """A sheet in flat colors, drawn at twice its size."""

    def __init__(self, back: str) -> None:
        self.sheet = Image.new("RGB", (W * 2, H * 2), back)
        self.draw = ImageDraw.Draw(self.sheet)

    def words(self, text: str, y: int, color: str, face: str = "sign", width: int = 420, most: int = 200, spread: float = 1.0) -> None:
        """One line across the middle, as large as `width` allows."""
        size = most * 2
        while ImageFont.truetype(str(ROOT / f"art/fonts/{face}.ttf"), size).getlength(text) > width * 2:
            size -= 2
        self.draw.text((W, y * 2), text, color, ImageFont.truetype(str(ROOT / f"art/fonts/{face}.ttf"), size), anchor="mm")

    def engraving(self, name: str, box: tuple[float, float, float, float], at: tuple[int, int], width: int, color: str, dark: bool = False, turn: float = 0, room: float = 0.2) -> None:
        """Part of a plate printed in one ink. `dark` plates have white drawings."""
        page = scan(name)
        w, h = page.size
        piece = page.crop((int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h))).convert("L")
        ink = piece if dark else ImageOps.invert(piece)
        ink = ImageOps.autocontrast(ink, cutoff=(12, 1)).point(lambda v: max(0, min(255, int((v - 50) * 1.6))))
        size = (width * 2, int(width * 2 * ink.height / ink.width))
        ink = ink.resize(size, Image.LANCZOS)
        # An oval, so that pieces of the neighbors do not end in a straight cut.
        oval = Image.new("L", size, 0)
        ImageDraw.Draw(oval).ellipse([-size[0] * room, -size[1] * room, size[0] * (1 + room), size[1] * (1 + room)], fill=255)
        ink = ImageChops.multiply(ink, oval.filter(ImageFilter.GaussianBlur(8)))
        if turn:
            ink = ink.rotate(turn, expand=True, resample=Image.BICUBIC)
        self.sheet.paste(Image.new("RGB", ink.size, color), (at[0] * 2 - ink.width // 2, at[1] * 2 - ink.height // 2), ink)

    def ring(self, x: int, y: int, r: int, color: str, width: int = 0) -> None:
        box = [(x - r) * 2, (y - r) * 2, (x + r) * 2, (y + r) * 2]
        self.draw.ellipse(box, None if width else color, color if width else None, width * 2)

    def box(self, x0: float, y0: float, x1: float, y1: float, color: str) -> None:
        self.draw.rectangle([x0 * 2, y0 * 2, x1 * 2, y1 * 2], color)

    def done(self) -> Image.Image:
        return self.sheet.resize((W, H), Image.LANCZOS)


def opening() -> Image.Image:
    p = Poster(CREAM)
    for i, color in enumerate(["#a9cfc4", "#6fa9a3", "#3d7d7d", "#1f5660", "#163a50", NAVY, BLACK]):
        p.box(0, 210 + i * 77, W, H, color)
    p.engraving("ostraciontes", (0.34, 0.09, 0.545, 0.70), (256, 400), 122, CREAM, room=0.02)
    p.words("FULL FATHOM", 92, SEA, "deco", 440)
    p.words("A NEW AQUARIUM, FIVE FLOORS UP", 162, SEA, "sign", 400)
    p.words("OPENS JUNE 2, 1962", 625, CREAM, "sign", 380)
    p.words("Come down and see.", 690, BRASS, "script", 260)
    return p.done()


def bell() -> Image.Image:
    p = Poster(MIST)
    for i, color in enumerate([SEA, "#0c2a30", BLACK]):
        p.box(0, 230 + i * 150, W, H, color)
    p.box(254, 150, 258, 330, BRASS)
    p.draw.polygon([(x * 2, y * 2) for x, y in [(222, 330), (290, 330), (322, 380), (336, 470), (176, 470), (190, 380)]], BRASS)
    p.box(166, 470, 346, 484, BRASS)
    p.ring(256, 415, 30, CREAM)
    p.ring(256, 415, 30, BLACK, 5)
    p.words("RIDE THE BELL", 100, SEA, "bold", 430)
    p.words("To the bottom of the Well", 555, CREAM, "sign", 380)
    p.words("and, so far, back.", 595, CREAM, "sign", 260)
    p.words("Bring a coat.", 690, BRASS, "script", 190)
    return p.done()


def late() -> Image.Image:
    p = Poster(NAVY)
    p.ring(256, 285, 190, CREAM)
    p.engraving("discomedusae", (0.56, 0.38, 0.86, 0.86), (262, 335), 250, NAVY, room=0.08)
    p.words("OPEN LATE", 66, CREAM, "deco", 420)
    p.words("Fridays until midnight.", 640, CREAM, "sign", 360)
    p.words("They are up anyway.", 694, BRASS, "script", 290)
    return p.done()


def tap() -> Image.Image:
    p = Poster(CORAL)
    p.engraving("gamochonia", (0.09, 0.62, 0.47, 0.875), (256, 330), 430, CREAM)
    p.words("PLEASE DO NOT TAP", 66, CREAM, "bold", 440)
    p.words("ON THE GLASS", 138, CREAM, "bold", 230)
    p.words("They keep count.", 640, NAVY, "sign", 330)
    p.box(156, 690, 356, 694, NAVY)
    return p.done()


def nine() -> Image.Image:
    p = Poster(SEA)
    p.ring(256, 330, 185, BRASS)
    p.ring(256, 330, 168, BLACK)
    p.words("9", 325, CREAM, "deco", 200, 230)
    p.words("EXHIBIT", 82, CREAM, "deco", 380)
    p.words("OPENING SPRING 1963", 580, CREAM, "sign", 400)
    # Pasted over, one year after another, and never quite straight.
    slips = [("1964", -3, "#e6dcc0", 0), ("1971", 2, "#dfe4d6", 7), ("1988", -1, "#efe6d2", 3), ("SOON", 4, "#f2eddf", 9)]
    for text, turn, paper, down in slips:
        slip = Poster(paper)
        slip.words(text, H // 2, SEA, "sign", 340, 200)
        part = slip.sheet.crop((130, H - 150, W * 2 - 130, H + 150)).resize((250, 98)).convert("RGBA").rotate(turn, expand=True, resample=Image.BICUBIC)
        p.sheet.paste(part, (715 - down * 3, 1108 + down * 4), part)
    p.words("Thank you for waiting.", 690, BRASS, "script", 300)
    return p.done()


def keepers() -> Image.Image:
    p = Poster(BRASS)
    p.box(0, 560, W, H, NAVY)
    p.engraving("decapoda", (0.09, 0.415, 0.86, 0.615), (256, 375), 490, NAVY, True)
    p.words("KEEPERS WANTED", 70, NAVY, "bold", 440)
    p.words("NIGHTS", 165, NAVY, "bold", 170)
    p.words("Swimming not required.", 610, CREAM, "sign", 370)
    p.words("Singing a help.", 652, CREAM, "sign", 240)
    p.words("Ask for anyone.", 705, BRASS, "script", 200)
    return p.done()


def listen() -> Image.Image:
    p = Poster(BLACK)
    for i in range(11):
        p.ring(256, 350, 24 + i * 27, ["#1d5a58", "#236d68", "#2c827a"][i % 3], 5)
    p.engraving("acephala", (0.31, 0.37, 0.65, 0.745), (256, 350), 210, CREAM, True, room=-0.02)
    p.words("LISTEN", 82, CREAM, "deco", 400)
    p.words("The sea is never quiet.", 660, CREAM, "sign", 390)
    p.words("Please do not answer.", 704, BRASS, "script", 280)
    return p.done()


def sea() -> Image.Image:
    p = Poster("#e8c9a0")
    p.ring(350, 235, 62, CORAL)
    heights = [150, 230, 120, 280, 190, 330, 210, 160, 260, 130, 200]
    for i, tall in enumerate(heights):
        p.box(i * 48 - 8, 520 - tall, i * 48 + 34, 600, SEA if i % 2 else "#1d4f4b")
        for row in range(tall // 26):
            if (i * 7 + row * 5) % 4 == 0:
                p.box(i * 48 + 4, 532 - tall + row * 26, i * 48 + 12, 542 - tall + row * 26, "#f3dca0")
    for i, color in enumerate(["#5fa39b", "#2f7a78", NAVY]):
        top = 455 + i * 52
        for x in range(-1, 9):
            p.ring(x * 64 + i * 24 + 32, top + 32, 36, color)
        p.box(0, top + 30, W, H, color)
    p.words("VISIT THE SEA", 70, SEA, "bold", 430)
    p.words("It is closer than it was.", 660, CREAM, "script", 380)
    return p.done()


def main() -> None:
    rows = -(-len(ORDER) // 8)
    sheet = Image.new("RGB", (W * 8, H * rows + STRIP), "#6d5528")
    ImageDraw.Draw(sheet).rectangle([W * 4, H * rows, W * 8, H * rows + STRIP], "#221a12")
    for i, name in enumerate(ORDER):
        picture = globals()[name]() if name in POSTERS else plate(name)
        # The sheets have hung here a while.
        picture = ImageChops.multiply(picture, Image.new("RGB", picture.size, "#f6eedc"))
        sheet.paste(picture, (i % 8 * W, i // 8 * H))
    sheet.save(ROOT / "art/textures/aq_prints.webp", quality=88)
    print(sheet.size)


main()
