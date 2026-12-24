#!/usr/bin/env python3
"""Paints the arcade's posters, box art, cartridge labels and marquees.

    tools/arcade/art.py [poster|box|label|marquee ...]

Writes art/textures/arcade_art/*.jpg and data/arcade_art.json, which ArcadeArt
reads. The same numbers come up every time, so it always paints the same
pictures. Needs Pillow, numpy and scipy.
"""
from __future__ import annotations

import json
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

import halfmoon
import kestrel as kestrel_games
import lantern_soft
import tin_robot
from paint import ROOT, Canvas, Linear, down, minus, spread
from shared import Game, crescent, kestrel, lantern, robot

SHEETS = ROOT / "art/textures/arcade_art"
LIST = ROOT / "data/arcade_art.json"
GAMES: dict[str, Game] = halfmoon.GAMES | lantern_soft.GAMES | tin_robot.GAMES | kestrel_games.GAMES
SOLD: list[str] = [name for name in GAMES if name != "floor_thirteen"]
BLEED = 8 # Dots of a picture's own edge repeated around it, so small mipmaps don't mix neighbors.

Slot = tuple[str, str, int, int, int, int] # Kind, game, and where: x, y, width and height.


# The front of a box, by console

def halfmoon_box(c: Canvas, name: str, game: Game, own: bool) -> None:
    """Halfmoon Home System: a colored case with a silver band. Lantern Soft's are green."""
    dark, light, bright = ("#12183a", "#2c3a7a", "#ffd24a") if own else ("#0c2a26", "#1f5a4c", "#eeb03a")
    c.fill(Linear((0, 0), (750, 1000), spread((light, dark))))
    c.ink(c.rect((0, 22, 750, 118)), down(22, 140, "#f8faff", "#c8cede", "#9098b0", "#dfe4f0"))
    c.ink(c.rect((0, 146, 750, 5)), bright)
    c.ink(c.oval((82, 81, 46, 46)), dark)
    c.ink(crescent(c, 80, 81, 32), bright)
    c.ink(c.words("for the", "script", 150, 34, tall=34), dark)
    c.ink(c.words("HALFMOON HOME SYSTEM", "round", 150, 78, 560, 42), dark)
    c.ink(c.rect((32, 176, 686, 716), round_by=22), bright)
    _window(c, name, game, 38, 182, 674, 704, 18)
    c.fit(game.maker.upper(), 40, 918, 420, 32, "#ffffff", "round" if own else "serif_bold", 0.0, 0.05)
    c.fit("GAME CARTRIDGE", 40, 961, 300, 15, bright, align=0.0, track=0.16)
    if own:
        c.ink(c.words(game.year, "round", 710, 922, tall=46, align=1.0), bright)
    else:
        c.ink(lantern(c, 684, 947, 40), bright)


def robot_box(c: Canvas, name: str, game: Game) -> None:
    """Tin Robot TR-8: white, with stripes that turn a corner."""
    c.fill("#f6f1e2")
    _window(c, name, game, 0, 0, 750, 792, 0)
    for i, tone in enumerate(("#e0302c", "#ff8a1f", "#ffd21f")):
        y = 792 + i * 20
        c.ink(c.poly([(0, y), (430 - i * 8, y), (530 - i * 8, y + 100), (750, y + 100), (750, y + 120), (522 - i * 8, y + 120), (422 - i * 8, y + 20), (0, y + 20)]), tone)
    c.ink(c.poly([(431, 792), (750, 792), (750, 892), (531, 892)]), "#17131f")
    c.ink(c.words("for the", "script", 492, 808, tall=25), "#f6f1e2")
    c.ink(c.words("TR-8", "bold", 724, 806, tall=70, align=1.0), "#ffd21f")
    head, face = robot(c, 72, 928, 40)
    c.ink(minus(head, face), "#17131f")
    c.ink(c.words("TIN ROBOT", "bold", 128, 884, tall=48), "#17131f")
    c.fit(f"© {game.year} TIN ROBOT, INC. · ONE CARTRIDGE", 128, 946, 330, 18, "#17131f", align=0.0)


def kestrel_box(c: Canvas, name: str, game: Game) -> None:
    """Kestrel 16: black, with a slashed spine down the left."""
    c.fill("#0b0c12")
    _window(c, name, game, 122, 0, 628, 900, 0)
    c.ink(c.poly([(0, 0), (150, 0), (150, 760), (106, 860), (106, 1000), (0, 1000)]), "#0b0c12")
    c.ink(c.poly([(136, 0), (150, 0), (150, 760), (106, 860), (106, 900), (750, 900), (750, 914), (92, 914), (92, 855), (136, 756)]), Linear((0, 0), (0, 914), spread(("#3cc8ff", "#6a5aff", "#ff3c8a"))))
    for text, font, tall, x, bottom, tone in (("for the", "script", 34, 48, 806, "#c8d0e8"), ("KESTREL", "round", 58, 38, 650, "#ffffff"), ("16", "round", 88, 24, 196, "#ff3c8a")):
        cut = c.words(text, font, 0, 0, tall=tall)
        cut = cut.crop(cut.getbbox()).transpose(Image.Transpose.ROTATE_90)
        c.ink(c.put(cut, x, bottom - cut.height / c.s), tone)
    c.ink(kestrel(c, 52, 900, 36), "#ffffff")
    c.fit(game.title, 160, 936, 380, 32, "#ffffff", "bold", 0.0, 0.08)
    c.ink(c.rect((590, 932, 130, 40)), "#ff3c8a")
    c.fit(game.year, 655, 940, 110, 24, "#ffffff", "bold")


def _window(c: Canvas, name: str, game: Game, x: float, y: float, w: float, h: float, corner: float) -> None:
    """The game's own box painting, in a frame."""
    art = Canvas(w, h, _seed("box", name), c.s)
    game.draw(art, "box")
    c.picture(art.image, x, y, w, h, mask=c.rect((x, y, w, h), round_by=corner))


def label(c: Canvas, name: str, game: Game) -> None:
    """A cartridge label: a small painting over the console's strip."""
    art = Canvas(500, 336, _seed("label", name), c.s)
    game.draw(art, "label")
    c.picture(art.image, 0, 0, 500, 336)
    strip = c.rect((0, 336, 500, 64))
    if game.maker == "Tin Robot":
        c.ink(strip, "#f6f1e2")
        c.ink(c.rect((0, 336, 500, 5)), "#e0302c")
        c.ink(c.rect((0, 341, 500, 5)), "#ffd21f")
        c.ink(c.words("TIN ROBOT TR-8", "bold", 20, 356, tall=32), "#17131f")
        c.ink(c.words(game.year, "bold", 480, 356, tall=32, align=1.0), "#e0302c")
    elif game.maker == "Kestrel":
        c.ink(strip, "#0b0c12")
        c.ink(c.rect((0, 336, 500, 6)), Linear((0, 0), (500, 0), spread(("#3cc8ff", "#6a5aff", "#ff3c8a"))))
        c.ink(kestrel(c, 44, 371, 20), "#ffffff")
        c.ink(c.words("KESTREL 16", "round", 84, 356, tall=30), "#ffffff")
        c.ink(c.words(game.year, "bold", 480, 356, tall=30, align=1.0), "#ff3c8a")
    else:
        own = game.maker.startswith("Halfmoon")
        c.ink(strip, down(336, 400, "#f4f6fc", "#a8b0c4", "#d8deea"))
        c.ink(c.rect((0, 336, 500, 5)), "#ffd24a" if own else "#eeb03a")
        ink = "#12183a" if own else "#0c2a26"
        c.ink(crescent(c, 38, 371, 19), ink)
        c.ink(c.words("HALFMOON HOME SYSTEM", "round", 70, 358, 300, 27), ink)
        c.ink(c.words(game.year, "round", 480, 358, tall=27, align=1.0), ink)


# Painting and packing

def _seed(kind: str, name: str) -> int:
    return zlib.crc32(f"{kind}/{name}".encode())


def paint(slot: Slot) -> Image.Image:
    kind, name, _, _, wide, tall = slot
    game = GAMES[name]
    size, scale = {"poster": ((1000, 1500), 2.0), "box": ((750, 1000), 2.0), "label": ((500, 400), 2.0), "marquee": ((1600, 400), 1.5)}[kind]
    c = Canvas(*size, _seed(kind, name), scale)
    if kind == "label":
        label(c, name, game)
    elif kind != "box":
        game.draw(c, kind)
    elif game.maker == "Tin Robot":
        robot_box(c, name, game)
    elif game.maker == "Kestrel":
        kestrel_box(c, name, game)
    else:
        halfmoon_box(c, name, game, game.maker.startswith("Halfmoon"))
    return c.finish(wide, tall, 1.4 if kind in ("box", "label") else 2.0)


def grid(kind: str, names: list[str], columns: int, wide: int, tall: int, top: int = 0) -> list[Slot]:
    return [(kind, name, BLEED + i % columns * (wide + 2 * BLEED), top + BLEED + i // columns * (tall + 2 * BLEED), wide, tall) for i, name in enumerate(names)]


def layout() -> dict[str, tuple[tuple[int, int], list[Slot]]]:
    """Every sheet's size and what goes where on it."""
    # The flattest posters lose least by being smaller.
    lesser = ["high_iron", "pretzel_panic", "pigeon_post", "floor_thirteen"]
    first = [name for name in GAMES if name not in lesser]
    return {
        "posters_1.jpg": ((2048, 2032), grid("poster", first[0:6], 3, 666, 999)),
        "posters_2.jpg": ((2048, 2032), grid("poster", first[6:12], 3, 666, 999)),
        "posters_3.jpg": ((2048, 1776), grid("poster", first[12:], 3, 666, 999) + grid("poster", lesser, 4, 496, 744, 1015)),
        "small_1.jpg": ((2048, 2044), grid("box", SOLD, 6, 324, 432) + grid("label", SOLD, 7, 270, 216, 1344)),
        "marquees.jpg": ((2048, 1092), grid("marquee", SOLD, 3, 664, 166)),
    }


def main() -> None:
    kinds = sys.argv[1:] or ["poster", "box", "label", "marquee"]
    sheets = {name: sheet for name, sheet in layout().items() if any(slot[0] in kinds for slot in sheet[1])}
    pictures: dict[str, dict[str, object]] = json.loads(LIST.read_text())["pictures"] if LIST.exists() else {}
    SHEETS.mkdir(parents=True, exist_ok=True)
    slots = [slot for _, places in sheets.values() for slot in places]
    with ProcessPoolExecutor() as pool:
        painted = dict(zip(slots, pool.map(paint, slots)))
    for name, ((wide, tall), places) in sheets.items():
        sheet = Image.new("RGB", (wide, tall), "#202020")
        for slot in places:
            kind, game_id, x, y, w, h = slot
            sheet.paste(Image.fromarray(np.pad(np.asarray(painted[slot]), ((BLEED, BLEED), (BLEED, BLEED), (0, 0)), "edge")), (x - BLEED, y - BLEED))
            game = GAMES[game_id]
            pictures[f"{kind}/{game_id}"] = {
                "sheet": name, "rect": [round(x / wide, 6), round(y / tall, 6), round(w / wide, 6), round(h / tall, 6)],
                "shape": round(w / h, 4), "title": game.title, "maker": game.maker, "year": game.year}
        sheet.save(SHEETS / name, quality=77, optimize=True, progressive=False)
        print(f"{name}: {len(places)} pictures, {(SHEETS / name).stat().st_size // 1024} KB")
    order = {kind: i for i, kind in enumerate(("poster", "box", "label", "marquee"))}
    lines = [f"    {json.dumps(key)}: {json.dumps(pictures[key], ensure_ascii=False)}" for key in sorted(pictures, key=lambda key: (order[key.split("/")[0]], list(GAMES).index(key.split("/")[1])))]
    LIST.write_text('{\n  "pictures": {\n' + ",\n".join(lines) + "\n  }\n}\n")


if __name__ == "__main__":
    main()
