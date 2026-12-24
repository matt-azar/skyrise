"""Lantern Soft, 1983 to 1992: quiet adventures."""
from __future__ import annotations

import math

import numpy as np
from PIL import Image

from paint import (Canvas, Linear, Mask, Point, Radial, arc, both, down, join, minus, mix, noise, place, ramp,
                   smooth, spread)
from shared import Game, lantern, person, skyline, windows

# Submarine Sunday: a picture book in four flat inks.

CREAM, TEAL, DEEP, CORAL, MUSTARD = "#f6ead0", "#2f8f8a", "#12454f", "#e8583c", "#eeb03a"


def wave(c: Canvas, y: float, tall: float, long: float, shift: float) -> Mask:
    """The sea from a scalloped line down."""
    edge: list[Point] = []
    x = -long + shift
    while x < c.w + long:
        edge += [(x + long * i / 14, y - tall * math.sin(math.pi * i / 14)) for i in range(15)]
        x += long
    return c.poly([*edge, (c.w + long, c.h + 5), (-long, c.h + 5)])


def fish(c: Canvas, x: float, y: float, k: float, color: str, eye: str, flip: bool = False) -> None:
    body = place(smooth([(-1, 0), (-0.4, -0.42), (0.4, -0.38), (1, 0.02), (0.4, 0.4), (-0.4, 0.4)]), x, y, k, flip=flip)
    tail = place([(-0.8, 0), (-1.55, -0.45), (-1.35, 0), (-1.55, 0.45)], x, y, k, flip=flip)
    whole = join(c.poly(body), c.poly(tail))
    c.ink(whole, color)
    stripes = c.line(*[place(arc(-1.15 + i * 0.3, 0, 0.5, 0.6, -50, 50, 8), x, y, k, flip=flip) for i in range(4)], wide=k * 0.06)
    c.ink(both(stripes, c.poly(body)), eye)
    c.ink(c.oval((*place([(0.6, -0.08)], x, y, k, flip=flip)[0], k * 0.1, k * 0.1)), eye)


def sub(c: Canvas, x: float, y: float, k: float) -> None:
    """A stout red submarine, hung with washing and a pot of geraniums. 200 units long at k = 1."""
    def at(points: list[Point]) -> list[Point]:
        return place(points, x, y, k)
    c.ink(c.line(at([(22, -62), (22, -118), (44, -118)]), wide=7 * k), DEEP)
    c.ink(c.oval((x + 44 * k, y - 118 * k, 5 * k, 8 * k)), CORAL)
    tower = c.poly(at([(-34, -40), (-26, -84), (34, -84), (42, -40)]))
    c.ink(tower, CREAM)
    c.ink(c.rect((x - 32 * k, y - 90 * k, 72 * k, 8 * k), round_by=4 * k), DEEP)
    for px, color in ((-14, CORAL), (-6, MUSTARD), (2, CORAL)):
        c.ink(c.line(at([(-6, -90), (px, -104)]), wide=2 * k), TEAL)
        c.ink(c.oval((x + px * k, y - 106 * k, 5 * k, 5 * k)), color)
    c.ink(c.poly(at([(-14, -100 + 4), (2, -96), (-1, -84), (-11, -84)])), MUSTARD)
    hull = c.poly(at(smooth([(-108, 0), (-84, -32), (-20, -48), (50, -46), (92, -28), (106, 0), (92, 28), (50, 46), (-20, 48), (-84, 32)])))
    c.ink(hull, CORAL)
    c.ink(both(hull, c.rect((x - 120 * k, y + 14 * k, 240 * k, 60 * k))), "#b93c2c")
    c.ink(both(hull, c.rect((x - 120 * k, y + 11 * k, 240 * k, 4 * k))), CREAM)
    c.ink(c.oval(*[(x + px * k, y - 13 * k, 17 * k, 17 * k) for px in (-46, 6, 58)]), CREAM)
    c.ink(c.oval(*[(x + px * k, y - 13 * k, 12.5 * k, 12.5 * k) for px in (-46, 6, 58)]), MUSTARD)
    # Each window has a small Sunday in it: a cup, a newspaper, a cat.
    c.ink(join(c.rect((x - 51 * k, y - 15 * k, 9 * k, 8 * k), round_by=2 * k), c.ring(x - 41 * k, y - 11.5 * k, 3.5 * k, 1.4 * k)), DEEP)
    c.ink(c.rect((x - 0.5 * k, y - 19 * k, 13 * k, 13 * k)), CREAM)
    c.ink(c.rect(*[(x + 1 * k, y + (-17 + i * 2.6) * k, 10 * k, 1 * k) for i in range(4)]), DEEP)
    c.ink(join(c.oval((x + 58 * k, y - 11 * k, 6.5 * k, 5.5 * k)), c.poly(at([(52, -13), (52.6, -21), (57, -16)]), at([(64, -13), (63.4, -21), (59, -16)]))), DEEP)
    c.ink(c.rect((x - 122 * k, y - 4 * k, 18 * k, 8 * k)), DEEP)
    c.ink(c.oval((x - 124 * k, y - 15 * k, 5 * k, 14 * k), (x - 124 * k, y + 15 * k, 5 * k, 14 * k)), MUSTARD)
    c.ink(c.poly(at([(-92, -24), (-112, -48), (-84, -46), (-66, -36)])), DEEP)


def weed(c: Canvas, x: float, base: float, tall: float, color: str) -> None:
    stems: list[list[Point]] = []
    for i in range(3):
        sway = (i - 1) * tall * 0.18
        stems.append(smooth([(x + i * tall * 0.05, base), (x + sway * 0.7 + tall * 0.07, base - tall * 0.35), (x + sway - tall * 0.04, base - tall * 0.7), (x + sway * 1.4, base - tall * (0.8 + 0.2 * (i % 2)))], False))
    c.ink(c.line(*stems, wide=tall * 0.09), color)


def sunday_title(c: Canvas, x: float, y: float, w: float, h: float, color: str, second: str) -> None:
    c.ink(c.words("Submarine", "script", x + w * 0.02, y, w * 0.8, h * 0.56), color)
    c.ink(c.words("SUNDAY", "deco", x, y + h * 0.56, w, h * 0.44), second)


def submarine_sunday(c: Canvas, kind: str) -> None:
    if kind == "poster":
        c.fill(CREAM)
        c.ink(c.oval((790, 250, 118, 118)), MUSTARD)
        sunday_title(c, 70, 76, 700, 330, CORAL, DEEP)
        for i, (y, tone) in enumerate(((560, "#9ccfc0"), (650, "#62b3a8"), (770, TEAL), (1000, "#1f6a70"), (1190, DEEP))):
            c.ink(wave(c, y, 22 + i * 3, 118 + i * 14, i * 37), tone)
        # A paper boat above, and the sub on its way to church below.
        c.ink(c.poly([(180, 500), (330, 500), (300, 548), (212, 548)], [(212, 498), (255, 440), (298, 498)]), CORAL)
        c.ink(c.poly([(255, 440), (255, 498), (298, 498)]), "#b93c2c")
        sub(c, 520, 860, 3.05)
        for bx, by, r in ((150, 760, 16), (128, 700, 11), (158, 650, 8), (135, 615, 5)):
            c.ink(c.ring(bx, by, r, 3.4), CREAM)
        # Brownstones on the river bed, with a hydrant and a lamp lit in one window.
        ground = c.blob([(-60, 1420), (200, 1385), (520, 1400), (800, 1375), (1060, 1400), (1060, 1560), (-60, 1560)])
        for i, (hx, tall, tone) in enumerate(((60, 210, "#0c3039"), (195, 250, "#174f58"), (330, 190, "#0c3039"), (690, 230, "#174f58"), (825, 200, "#0c3039"))):
            c.ink(c.rect((hx, 1400 - tall, 132, tall)), tone)
            c.ink(c.rect((hx - 6, 1400 - tall - 10, 144, 14)), tone)
            c.ink(c.rect(*[(hx + 18 + 36 * a, 1400 - tall + 26 + 54 * b, 22, 34) for a in range(3) for b in range(3)]), "#2f7f80")
        c.ink(c.rect((339 + 18 + 27, 1400 - 190 + 26 + 54, 22, 34), (195 + 18, 1176, 22, 34)), MUSTARD)
        c.ink(ground, "#0a2830")
        c.ink(join(c.rect((556, 1338, 34, 62), round_by=8), c.rect((544, 1354, 58, 14), round_by=6), c.oval((573, 1338, 17, 13))), CORAL)
        for wx, tall, tone in ((500, 120, TEAL), (640, 90, TEAL), (30, 150, "#2f7f80"), (965, 170, "#2f7f80")):
            weed(c, wx, 1410, tall, tone)
        fish(c, 200, 1120, 46, MUSTARD, DEEP)
        fish(c, 810, 1110, 60, CREAM, CORAL, True)
        fish(c, 640, 1165, 34, CORAL, CREAM, True)
        fish(c, 900, 690, 30, MUSTARD, DEEP, True)
        c.small("NOWHERE TO BE UNTIL MONDAY.", 500, 1424, 27, CREAM, 0.5, "round", 0.06)
        c.small("© 1983 LANTERN SOFT · AN ADVENTURE FOR ONE, WITH TEA", 500, 1464, 14, "#9ccfc0", 0.5, track=0.06)
        c.ink(lantern(c, 930, 1446, 26), MUSTARD)
    elif kind == "marquee":
        c.fill(MUSTARD)
        for i, (y, tone) in enumerate(((210, "#62b3a8"), (270, TEAL), (330, DEEP))):
            c.ink(wave(c, y, 18, 100 + i * 12, i * 31), tone)
        sub(c, 262, 232, 1.75)
        fish(c, 1430, 292, 58, CORAL, CREAM, True)
        fish(c, 1530, 200, 30, CREAM, CORAL, True)
        word = c.words("Submarine", "script", 520, 40, 560, 185)
        c.ink(c.grown(word, 7), CREAM)
        c.ink(word, CORAL)
        word = c.words("SUNDAY", "deco", 770, 222, 500, 125)
        c.ink(c.grown(word, 7), CREAM)
        c.ink(word, DEEP)
    else:
        w, h = c.w, c.h
        c.fill(DEEP)
        # The view out of a porthole.
        r = min(w * 0.44, h * 0.38)
        cx, cy = w * 0.5, h * (0.62 if kind == "box" else 0.64)
        c.ink(c.oval((cx, cy, r * 1.16, r * 1.16)), MUSTARD)
        c.ink(c.oval(*[(cx + math.cos(a) * r * 1.08, cy + math.sin(a) * r * 1.08, r * 0.035, r * 0.035) for a in np.linspace(0, math.tau, 13)[:-1]]), CORAL)
        hole = c.oval((cx, cy, r, r))
        c.ink(hole, "#62b3a8")
        for i, (share, tone) in enumerate(((-0.35, TEAL), (0.1, "#1f6a70"), (0.5, DEEP))):
            c.ink(both(wave(c, cy + r * share, r * 0.08, r * 0.42, i * 20), hole), tone)
        fish(c, cx - r * 0.1, cy - r * 0.08, r * 0.36, CORAL, CREAM)
        fish(c, cx + r * 0.42, cy + r * 0.38, r * 0.17, MUSTARD, DEEP, True)
        fish(c, cx - r * 0.5, cy + r * 0.48, r * 0.12, CREAM, CORAL)
        table = c.rect((0, h * 0.93, w, h * 0.1))
        c.ink(table, CORAL)
        cup = join(c.rect((w * 0.72, h * 0.84, w * 0.12, h * 0.1), round_by=w * 0.02), c.ring(w * 0.855, h * 0.885, w * 0.032, w * 0.012))
        c.ink(c.grown(cup, w * 0.008), DEEP)
        c.ink(cup, CREAM)
        c.ink(c.words("Submarine Sunday", "script", w * 0.06, h * 0.03, w * 0.88, h * 0.19), CREAM)


# Tunnel Fourteen: a paperback adventure, etched.

def hatching(c: Canvas, tone: np.ndarray, pitch: float, turn: float) -> Mask:
    """Engraved lines that swell where `tone` is dark."""
    a = math.radians(turn)
    k = 2 * math.pi / (pitch * c.s)
    x = np.arange(c.size[0], dtype=np.float32) * k * math.cos(a)
    y = np.arange(c.size[1], dtype=np.float32)[:, None] * k * math.sin(a)
    return c.tone((tone - (np.cos(x + y) + 1) / 2) * pitch * 0.9 + 0.5)


def tunnel_rings(c: Canvas, x: float, y: float, r: float, clip: Mask, ink: str, pale: str) -> None:
    """Iron rings running away to a small light."""
    k = 1.0
    i = 0
    while k > 0.07:
        ry = r * k
        cy = y + r * 0.10 * (1 - k)
        ring = both(c.oval((x, cy, ry, ry)), clip)
        shade = 0.25 + 0.75 * (1 - k) ** 0.7
        c.ink(ring, mix(ink, pale, shade * (0.95 if i % 2 else 0.7)))
        c.ink(both(c.ring(x, cy, ry, max(1.2, r * 0.02 * k)), clip), mix(ink, pale, min(1, shade + 0.12)))
        bolts = [(x + math.cos(a) * ry * 0.955, cy + math.sin(a) * ry * 0.955, max(0.8, r * 0.011 * k), max(0.8, r * 0.011 * k)) for a in np.linspace(0, math.tau, 25)]
        c.ink(both(c.oval(*bolts), clip), ink, 0.7)
        k *= 0.83
        i += 1
    c.glow(c.oval((x, y + r * 0.095, r * 0.1, r * 0.1)), "#fff0b0", r * 0.09, 0.9)
    c.ink(c.oval((x, y + r * 0.095, r * 0.065, r * 0.065)), "#fff8dc")


def tunnel_fourteen(c: Canvas, kind: str) -> None:
    ink, pale, rust, green = "#10201f", "#e9d8a6", "#b4472a", "#2f6a5e"
    if kind == "poster":
        c.fill(pale)
        c.ink(hatching(c, 0.42 - c.slope((0, 330), (0, 60)) * 0.34, 7, 90), green, 0.75)
        c.ink(c.oval((905, 352, 40, 40)), "#f8efd0")
        roofs, houses = skyline(c, 480, 30, 125, (36, 78))
        c.ink(roofs, ink)
        c.ink(windows(c, houses, (13, 18), 0.1), pale)
        # The river, in section, with the tunnel in the rock beneath it.
        river = c.poly([(0, 478), *[(i * 10, 480 + 5 * math.sin(i * 0.8)) for i in range(101)], (1000, 640), (0, 640)])
        c.ink(river, green)
        c.ink(both(hatching(c, 0.2 + 0.5 * c.slope((0, 480), (0, 640)), 9, 90), river), ink)
        c.ink(both(c.poly([(880, 480), (930, 480), (955, 640), (855, 640)]), river), pale, 0.35)
        tug = join(c.poly([(150, 462), (330, 462), (312, 494), (170, 494)]), c.rect((205, 428, 60, 36), (222, 392, 20, 40)))
        c.ink(tug, rust)
        c.ink(c.blob([(232, 385), (270, 352), (340, 340), (410, 310), (350, 318), (280, 322), (236, 350)]), ink, 0.8)
        rock = c.poly([(0, 632), *[(i * 25, 632 + float(c.rng.uniform(-12, 12))) for i in range(41)], (1000, 1500), (0, 1500)])
        c.ink(rock, "#3a3226")
        layers = c.clouds(170)
        c.ink(both(hatching(c, 0.25 + layers * 0.55, 8, 72), rock), ink)
        c.ink(both(hatching(c, 0.55 - layers * 0.6, 8, 100), rock), "#8a744a", 0.7)
        c.ink(c.oval((500, 985, 372, 372)), ink)
        c.ink(c.ring(500, 985, 366, 14), rust)
        inside = c.oval((500, 985, 348, 348))
        tunnel_rings(c, 500, 985, 348, inside, ink, "#d8a94e")
        # Track, water and a man with a lantern.
        c.ink(both(c.poly([(470, 1026), (530, 1026), (860, 1340), (140, 1340)]), inside), "#1a2b2a")
        c.ink(both(c.line([(492, 1026), (330, 1340)], [(508, 1026), (670, 1340)], wide=7), inside), "#f6dc94")
        c.ink(both(c.rect(*[(500 - 30 * 1.33 ** i, 1024 + 9 * 1.36 ** i, 60 * 1.33 ** i, 1.6 * 1.33 ** i) for i in range(12)]), inside), "#6b5530")
        shadow = c.poly([(485, 1290), (525, 1290), (560, 1345), (420, 1345)])
        c.ink(both(shadow, inside), "#050c0c", 0.75, blur=5)
        man = join(person(c, 500, 1296, 210, "reach", coat=True), c.poly([(464, 1103), (540, 1103), (528, 1092), (478, 1092)]), c.rect((483, 1073, 38, 22), round_by=6))
        c.ink(man, "#081211")
        c.ink(c.rim(man, 2.4), "#ffd98a", 0.75, clip=c.rect((505, 1000, 200, 320)))
        lx, ly = 543, 1106
        c.glow(c.oval((lx, ly, 26, 26)), "#ffb84a", 26)
        c.ink(lantern(c, lx, ly, 26), "#081211")
        c.ink(c.oval((lx, ly + 2, 6, 9)), "#fffbe0")
        for dx in (300, 655, 735):
            c.ink(c.line([(dx, 745 + abs(dx - 500) * 0.5), (dx, 800 + abs(dx - 500) * 0.5)], wide=2), "#8fc8b8", 0.8)
        c.ink(c.words("TUNNEL", "serif_bold", 500, 62, 860, 122, align=0.5), ink)
        c.ink(c.words("FOURTEEN", "serif_bold", 500, 200, 860, 84, align=0.5), rust)
        c.ink(c.rect((150, 1380, 700, 62)), rust)
        c.ink(c.rect((157, 1387, 686, 48)), pale)
        c.ink(c.rect((160, 1390, 680, 42)), rust)
        c.fit("THIRTEEN ARE ON THE MAP.", 500, 1399, 620, 24, pale, "serif_bold", track=0.1)
        c.small("© 1985 LANTERN SOFT · A WORD AND PICTURE ADVENTURE · 214 ROOMS", 500, 1462, 14, pale, 0.5, "serif_bold", 0.06)
    elif kind == "marquee":
        c.fill(ink)
        c.ink(hatching(c, 0.15 + c.clouds(200) * 0.4, 9, 80), green)
        inside = c.oval((230, 200, 172, 172))
        c.ink(c.oval((230, 200, 184, 184)), rust)
        tunnel_rings(c, 230, 200, 172, inside, ink, "#e0b050")
        man = person(c, 230, 300, 120, "stand", coat=True)
        c.ink(man, "#050c0c")
        c.ink(c.words("TUNNEL FOURTEEN", "serif_bold", 470, 118, 1050, 116), pale)
        c.ink(c.rect((470, 256, 1050, 6), (470, 268, 1050, 2)), rust)
        c.ink(c.words("THIRTEEN ARE ON THE MAP", "serif_bold", 995, 292, tall=26, align=0.5, track=0.2), "#e0b050")
    else:
        w, h = c.w, c.h
        c.fill("#0c1716")
        # A tiled station wall with its number, and the dark beyond the platform.
        c.ink(c.rect((0, 0, w, h * 0.7)), down(0, h * 0.7, "#c9b27a", "#8a744a"))
        tile = w * 0.075
        c.ink(c.rect(*[(0, i * tile / 2, w, 1.2) for i in range(40)], *[(j * tile + (i % 2) * tile / 2, i * tile / 2, 1.2, tile / 2) for i in range(40) for j in range(15)]), "#5a4a2e", 0.7, clip=c.rect((0, 0, w, h * 0.7)))
        mouth = join(c.oval((w * 0.5, h * 0.66, w * 0.3, h * 0.3)), c.rect((w * 0.2, h * 0.66, w * 0.6, h * 0.4)))
        c.ink(c.grown(mouth, w * 0.04), rust)
        c.ink(c.grown(mouth, w * 0.012), pale)
        c.ink(mouth, Radial((w * 0.5, h * 0.72), w * 0.4, spread(("#ffd98a", "#8a5a24", "#1a1a16", "#050808"))))
        c.ink(c.rect((0, h * 0.9, w, h * 0.1)), "#0c1716")
        c.ink(c.poly([(w * 0.47, h * 0.75), (w * 0.53, h * 0.75), (w * 0.72, h), (w * 0.28, h)]), "#0a1010", 0.8)
        c.ink(person(c, w * 0.5, h * 0.9, h * 0.33, "walk", coat=True), "#040707")
        plate = c.rect((w * 0.07, h * 0.045, w * 0.86, h * (0.255 if kind == "box" else 0.29)))
        c.ink(c.grown(plate, w * 0.012), pale)
        c.ink(plate, ink)
        c.ink(c.words("TUNNEL", "serif_bold", w * 0.5, h * 0.075, w * 0.76, h * 0.11, align=0.5), pale)
        c.ink(c.words("FOURTEEN", "serif_bold", w * 0.5, h * 0.205, w * 0.76, h * 0.07, align=0.5), "#e0b050")


# The Lamplighter: oils, a gilt frame and blackletter.

def painted(c: Canvas, image_values: np.ndarray, stops: tuple[str, ...], clip: Mask, alpha: float = 1.0) -> None:
    c.ink(clip, Image.fromarray(ramp(spread(stops), np.clip(image_values, 0, 1))), alpha)


def strokes(c: Canvas, long: float, wide: float) -> np.ndarray:
    """Brush marks: noise dragged sideways."""
    small = noise((int(c.size[1] / (wide * c.s)) + 2, int(c.size[0] / (long * c.s)) + 2), 1.5, c.rng, 1)
    return np.asarray(Image.fromarray(small.astype(np.float32)).resize(c.size, Image.Resampling.BICUBIC))


def dusk_sky(c: Canvas, x: float, y: float, r: float) -> None:
    glow = 1 - np.sqrt((np.arange(c.size[0], dtype=np.float32)[None, :] / c.s - x) ** 2 + ((np.arange(c.size[1], dtype=np.float32)[:, None] / c.s - y) * 1.15) ** 2) / r
    sky = np.clip(glow, 0, 1) * 0.75 + c.clouds(260, 5) * 0.32 - 0.08 + (strokes(c, 60, 4) - 0.5) * 0.12
    painted(c, sky, ("#0e1430", "#23285a", "#5a3f7a", "#b0586a", "#f0995a", "#ffe0a0"), c.all())


def gilt(c: Canvas, mask: Mask, top: float, bottom: float) -> None:
    c.ink(c.slid(c.grown(mask, 5), 3, 7), "#060410", 0.8, blur=5)
    c.ink(c.grown(mask, 4), "#2a1206")
    c.ink(mask, down(top, bottom, "#fff2b8", "#f0c050", "#a8641c", "#5e2f0c", "#e0a040", "#ffe89a"))
    c.ink(minus(mask, c.slid(mask, 2, 2.6)), "#fffbe0", 0.8)


def castle_town(c: Canvas, base: float, wide_from: float, wide_to: float, tone: str, lit: str, k: float) -> None:
    """Steep roofs and spires on a hill."""
    rng = c.rng
    walls: list[tuple[float, float, float, float]] = []
    roofs: list[list[Point]] = []
    panes: list[tuple[float, float, float, float]] = []
    x = wide_from
    while x < wide_to:
        share = 1 - abs((x - wide_from) / (wide_to - wide_from) * 2 - 1)
        w = float(rng.uniform(20, 46)) * k
        h = float(rng.uniform(50, 90) + share * 170 * rng.random()) * k
        rise = share * 70 * k
        walls.append((x, base - rise - h, w, h + rise + 60 * k))
        roofs.append([(x - 4 * k, base - rise - h), (x + w / 2, base - rise - h - w * float(rng.uniform(1.0, 2.6))), (x + w + 4 * k, base - rise - h)])
        for _ in range(3):
            if rng.random() < 0.55:
                panes.append((x + float(rng.uniform(0.15, 0.7)) * w, base - rise - h * float(rng.uniform(0.2, 0.9)), 4.5 * k, 8 * k))
        x += w * 0.82
    town = join(c.rect(*walls), c.poly(*roofs))
    c.ink(town, tone)
    c.glow(c.rect(*panes), lit, 5 * k, 0.8)
    c.ink(c.rect(*panes), lit)


def lamp_boy(c: Canvas, x: float, y: float, tall: float) -> Point:
    """The lamplighter with a long pole. Returns the place of the flame at its tip."""
    k = tall / 100
    cloak = c.blob([(x - 8 * k, y - 80 * k), (x + 6 * k, y - 82 * k), (x + 12 * k, y - 58 * k), (x + 14 * k, y - 12 * k), (x - 2 * k, y - 8 * k), (x - 26 * k, y - 4 * k), (x - 34 * k, y - 16 * k), (x - 20 * k, y - 40 * k), (x - 13 * k, y - 62 * k)])
    figure = join(person(c, x, y, tall, "reach"), cloak, c.poly([(x - 9 * k, y - 95 * k), (x + 11 * k, y - 95 * k), (x + 3 * k, y - 100 * k), (x - 6 * k, y - 116 * k), (x - 14 * k, y - 110 * k)]))
    tip = (x + 44 * k, y - 168 * k)
    c.ink(c.line([(x + 6 * k, y - 62 * k), tip], wide=1.9 * k), "#0a0712")
    c.ink(figure, "#0a0712")
    c.ink(minus(figure, c.slid(figure, -1.6 * k, 1.6 * k)), "#ffb45a", 0.85)
    c.ink(c.poly([(x - 1 * k, y - 78 * k), (x + 6 * k, y - 79 * k), (x + 4 * k, y - 70 * k)]), "#c2402a")
    return tip


def lamplighter(c: Canvas, kind: str) -> None:
    if kind == "poster":
        dusk_sky(c, 660, 640, 880)
        c.ink(c.oval(*[(float(c.rng.uniform(40, 960)), float(c.rng.uniform(40, 420)), r, r) for r in c.rng.uniform(0.7, 2, 70)]), "#fff0d0", 0.8)
        far = c.poly([(0, 900), *[(i * 50, 860 - 90 * abs(math.sin(i * 0.9)) - float(c.rng.uniform(0, 40))) for i in range(21)], (1000, 1500), (0, 1500)])
        painted(c, 0.35 + strokes(c, 50, 5) * 0.35 - c.slope((0, 760), (0, 1000)) * 0.1, ("#3a2f5e", "#7a4f74", "#c07a74"), far)
        castle_town(c, 960, 130, 610, "#2a1f44", "#ffd070", 1.25)
        mid = c.blob([(-60, 990), (150, 960), (400, 940), (620, 985), (820, 960), (1060, 1010), (1060, 1560), (-60, 1560)])
        painted(c, strokes(c, 70, 6) * 0.6 + 0.2, ("#17122e", "#2c2048", "#4a305a"), mid)
        # A road winding up, each lamp along it lit but the last.
        road = c.poly([*smooth([(480, 1500), (540, 1340), (470, 1180), (330, 1090), (370, 1000), (390, 950)], False), *smooth([(400, 950), (392, 1005), (372, 1090), (590, 1180), (700, 1330), (760, 1500)], False)])
        painted(c, strokes(c, 40, 5) * 0.7 + 0.2, ("#5a3a4a", "#b0705a", "#f0b070"), road, 0.85)
        for lx, ly, k in ((560, 1165, 0.62), (322, 1078, 0.44), (402, 1000, 0.3), (180, 1210, 0.62)):
            c.ink(c.line([(lx, ly), (lx, ly - 130 * k)], wide=6 * k), "#0a0712")
            c.glow(c.oval((lx, ly - 146 * k, 18 * k, 18 * k)), "#ffb03c", 34 * k)
            c.ink(c.poly([(lx - 13 * k, ly - 162 * k), (lx + 13 * k, ly - 162 * k), (lx + 8 * k, ly - 130 * k), (lx - 8 * k, ly - 130 * k)]), "#fff0b0")
            c.ink(c.poly([(lx - 17 * k, ly - 161 * k), (lx + 17 * k, ly - 161 * k), (lx, ly - 182 * k)]), "#0a0712")
        near = c.blob([(520, 1500), (560, 1330), (700, 1262), (900, 1250), (1070, 1290), (1070, 1600), (500, 1600)])
        painted(c, strokes(c, 40, 5) * 0.5, ("#07050f", "#1c1430", "#3a2440"), near)
        tip = lamp_boy(c, 742, 1276, 300)
        post = 905.0
        c.ink(c.line([(post, 1290), (post, 800)], wide=13), "#0a0712")
        c.ink(join(c.poly([(post - 40, 690), (post + 40, 690), (post, 640)]), c.rect((post - 30, 792, 60, 10), (post - 46, 688, 92, 7)), c.line([(post - 34, 692), (post - 23, 794)], [(post + 34, 692), (post + 23, 794)], [(post, 692), (post, 794)], wide=5)), "#0a0712")
        c.glow(c.oval((*tip, 34, 34)), "#ff9a2c", 60)
        c.glow(c.oval((*tip, 18, 18)), "#ffe9a0", 18)
        flame = place(smooth([(0, -1.6), (0.6, 0.1), (0.4, 0.8), (-0.4, 0.8), (-0.6, 0.1)]), *tip, 17, 14)
        c.ink(c.poly(flame), "#fffbe0")
        c.sparkle(*tip, 62, "#fff0b0")
        gilt(c, c.words("The", "masthead", 116, 92, tall=74), 92, 166)
        gilt(c, c.words("Lamplighter", "masthead", 500, 172, 800, 190, align=0.5), 172, 350)
        c.small("THE NIGHT IS A PLACE.  WALK THROUGH IT.", 500, 404, 22, "#ffe9b8", 0.5, "serif_bold", 0.09)
        frame = minus(c.all(), c.rect((40, 40, 920, 1420)))
        c.ink(frame, "#1a0f1e")
        for inset, wide in ((22, 5), (34, 2)):
            c.ink(minus(c.rect((inset, inset, 1000 - 2 * inset, 1500 - 2 * inset)), c.rect((inset + wide, inset + wide, 1000 - 2 * (inset + wide), 1500 - 2 * (inset + wide)))), "#e0a040")
        for fx, fy in ((40, 40), (960, 40), (40, 1460), (960, 1460)):
            c.ink(c.poly([(fx, fy - 26), (fx + 26, fy), (fx, fy + 26), (fx - 26, fy)]), "#e0a040")
            c.ink(c.poly([(fx, fy - 14), (fx + 14, fy), (fx, fy + 14), (fx - 14, fy)]), "#c2402a")
        c.small("© 1990 LANTERN SOFT", 90, 1398, 17, "#ffe0a0", font="serif_bold", track=0.05)
        c.small("ROLE-PLAYING · SAVES THREE JOURNEYS", 90, 1425, 13, "#d8b080", font="serif_bold", track=0.05)
        c.ink(lantern(c, 905, 1408, 28), "#e0a040")
    elif kind == "marquee":
        dusk_sky(c, 800, 330, 900)
        castle_town(c, 420, 40, 460, "#1c1538", "#ffd070", 0.95)
        hill = c.blob([(1080, 460), (1160, 350), (1380, 320), (1660, 350), (1660, 500), (1080, 500)])
        c.ink(hill, "#0a0712")
        tip = lamp_boy(c, 1390, 334, 160)
        c.glow(c.oval((*tip, 20, 20)), "#ff9a2c", 34)
        c.sparkle(*tip, 44, "#fff0b0")
        gilt(c, c.words("The", "masthead", 350, 62, tall=62), 62, 124)
        gilt(c, c.words("Lamplighter", "masthead", 800, 128, 900, 200, align=0.5), 128, 320)
    else:
        w, h = c.w, c.h
        # His lantern room, from inside: the pole, a map and a row of flames.
        dusk_sky(c, w * 0.5, h * 0.95, h * 0.9)
        ground = c.blob([(-w * 0.1, h * 0.9), (w * 0.3, h * 0.84), (w * 0.7, h * 0.86), (w * 1.1, h * 0.8), (w * 1.1, h * 1.2), (-w * 0.1, h * 1.2)])
        castle_town(c, h * 0.9, w * 0.02, w * 0.98, "#3a2650", "#ffd070", h / 620)
        c.ink(ground, "#0a0712")
        # One great flame with the figure inside it.
        fx, fy, k = w * 0.5, h * 0.66, h * 0.27
        fire = smooth([(0.02, -1.25), (0.3, -0.75), (0.56, -0.2), (0.6, 0.35), (0.36, 0.78), (0, 0.9), (-0.36, 0.78), (-0.6, 0.35), (-0.52, -0.1), (-0.2, -0.5), (-0.12, -0.9)])
        c.glow(c.poly(place(fire, fx, fy, k)), "#ff8a2c", k * 0.35)
        for shrink, tone in ((1, "#f0702a"), (0.84, "#ffb03c"), (0.66, "#ffe08a")):
            c.ink(c.poly(place(fire, fx, fy + (1 - shrink) * k * 0.8, k * shrink)), tone, blur=k * 0.012)
        lamp_boy(c, fx - k * 0.12, fy + k * 0.86, k * 0.95)
        gilt(c, c.words("The", "masthead", w * 0.08, h * 0.05, tall=h * 0.075), h * 0.05, h * 0.125)
        gilt(c, c.words("Lamplighter", "masthead", w * 0.5, h * 0.125, w * 0.88, h * (0.19 if kind == "box" else 0.22), align=0.5), h * 0.125, h * 0.32)


# Glass Harbor: fog, photographed.

def glass_ship(c: Canvas, x: float, water: float, k: float, alpha: float = 1.0) -> Mask:
    """A three-masted ship made of light. 200 units long at k = 1."""
    def at(points: list[Point]) -> list[Point]:
        return place(points, x, water, k)
    hull = c.poly(at(smooth([(-92, -26), (-60, -19), (0, -16), (60, -20), (94, -34), (78, -8), (66, 3), (-62, 3), (-80, -6)], steps=8)))
    lines: list[list[Point]] = [at([(94, -34), (140, -56)])]
    sails: list[list[Point]] = []
    for mast, tall in ((-52, 112), (0, 134), (50, 118)):
        lines.append(at([(mast, -16), (mast, -tall)]))
        for i in range(4):
            low, high = -26 - i * (tall - 34) / 4, -26 - (i + 0.86) * (tall - 34) / 4
            half, top = 24 - i * 4, 21 - i * 4
            lines.append(at([(mast - top - 3, high), (mast + top + 3, high)]))
            sails.append(at([(mast - top, high), (mast + top, high), *arc(mast + half * 0.15, low - 2, half, 5, 0, 180, 10)]))
        lines += [at([(mast, -tall), (mast + 34, -20)]), at([(mast, -tall), (mast - 34, -20)])]
    lines += [at([(50, -118), (140, -56)]), at([(-52, -112), (0, -134), (50, -118)])]
    jibs = [at([(134, -54), (62, -100), (74, -40)]), at([(114, -46), (58, -78), (68, -34)])]
    cloth = c.poly(*sails, *jibs)
    c.glow(join(cloth, hull), "#5ad0ff", 14 * k, 0.55 * alpha)
    c.ink(cloth, down(water - 135 * k, water, "#f4fdff", "#8fd8f4", "#3a8ab8"), 0.42 * alpha, "screen")
    c.ink(minus(cloth, c.slid(cloth, 1.2 * k, 0.8 * k)), "#ffffff", 0.75 * alpha)
    c.ink(hull, down(water - 36 * k, water + 4 * k, "#d8f6ff", "#4aa0c8", "#123a5a"), 0.6 * alpha, "screen")
    c.ink(minus(hull, c.slid(hull, 0, 1.3 * k)), "#ffffff", 0.85 * alpha)
    c.ink(c.line(*lines, wide=max(0.8, 0.7 * k)), "#e8fbff", 0.8 * alpha)
    ports = c.rect(*[(x + (-54 + i * 14) * k, water - 11 * k, 5 * k, 4 * k) for i in range(9)])
    c.glow(ports, "#ffc06a", 4 * k, alpha)
    c.ink(ports, "#ffe9b0", alpha)
    return join(cloth, hull, c.line(*lines, wide=max(0.8, 0.7 * k)))


def harbor(c: Canvas, horizon: float, moon: tuple[float, float, float], ships: list[tuple[float, float, float, float]]) -> None:
    """Moonlit sky, ships, and the water that mirrors them."""
    c.fill(down(0, horizon, "#04101f", "#0a2740", "#1f5670", "#6aa0a8"))
    mx, my, r = moon
    c.glow(c.oval((mx, my, r, r)), "#a8d8e0", r * 1.3, 0.75)
    c.ink(c.oval((mx, my, r, r)), Radial((mx - r * 0.2, my - r * 0.2), r * 1.3, spread(("#fffdf0", "#e4eee0", "#a8c8c8"))))
    c.ink(both(c.tone(np.clip(c.clouds(r * 0.7) * 1.6 - 0.75, 0, 1)), c.oval((mx, my, r, r))), "#8aa8a8", 0.55)
    banks = c.clouds(420, 5)
    c.ink(c.tone(np.clip(banks * 1.5 - 0.5, 0, 1) * (0.25 + 0.75 * c.slope((0, horizon * 0.35), (0, horizon)))), "#8ab8c0", 0.55)
    roofs, houses = skyline(c, horizon, c.h * 0.02, c.h * 0.10, (c.w * 0.025, c.w * 0.07))
    c.ink(roofs, "#1a4256", 0.85, blur=1.4)
    c.ink(windows(c, houses, (12, 15), 0.05), "#ffd898", 0.7)
    for x, y, k, alpha in ships:
        glass_ship(c, x, y, k, alpha)
    c.ink(c.tone(np.clip(c.clouds(330, 5) * 1.7 - 0.6, 0, 1) * np.exp(-((np.arange(c.size[1], dtype=np.float32)[:, None] / c.s - horizon) / (c.h * 0.05)) ** 2)), "#b8dce0", 0.8)
    # The water is what is above it, upside down, stretched and rippled.
    line = round(horizon * c.s)
    deep = c.size[1] - line
    top = np.asarray(c.image, np.float32)
    rows = np.arange(deep, dtype=np.float32)
    ripple = np.asarray(Image.fromarray(c.rng.normal(0, 1, (deep // 5 + 2, 24)).astype(np.float32)).resize((c.size[0], deep), Image.Resampling.BICUBIC))
    grow = (3 + rows * 0.03)[:, None]
    source_y = np.clip(line - 1 - rows[:, None] * min(1.0, line / deep) * 0.98 + ripple * grow * 0.8, 0, line - 1).astype(np.int32)
    source_x = np.clip(np.arange(c.size[0], dtype=np.float32)[None, :] + ripple * grow, 0, c.size[0] - 1).astype(np.int32)
    water = top[source_y, source_x] * (0.72 - 0.35 * rows / deep)[:, None, None] + np.array([2, 12, 22], np.float32)
    glint = np.exp(-((np.arange(c.size[0], dtype=np.float32)[None, :] / c.s - mx) / (r * 0.7 + rows[:, None] / c.s * 0.12)) ** 2) * np.clip(ripple * 1.4 - 0.7, 0, 1)
    water += glint[:, :, None] * np.array([200, 225, 215], np.float32)
    top[line:] = np.clip(water, 0, 255)
    c.image = Image.fromarray(top.astype(np.uint8))


def glass_harbor(c: Canvas, kind: str) -> None:
    if kind == "poster":
        harbor(c, 905, (690, 380, 74), [(210, 880, 0.75, 0.6), (850, 892, 0.95, 0.6), (490, 938, 2.5, 1.0)])
        pier = join(c.poly([(-10, 1330), (400, 1262), (400, 1290), (-10, 1420)]), c.rect(*[(x, 1262 + (400 - x) * 0.165 - 44, 13, 240) for x in (30, 150, 262, 360)]))
        c.ink(pier, "#02070e")
        c.ink(person(c, 318, 1276, 130, "stand", coat=True), "#02070e")
        c.glow(c.oval((345, 1212, 6, 6)), "#ffb85a", 14)
        c.ink(c.oval((345, 1212, 4, 5)), "#fff0c0")
        c.ink(c.words("GLASS HARBOR", "serif", 500, 118, 840, 82, align=0.5, track=0.14), "#eefaf8")
        c.small("THE TIDE BROUGHT THEM BACK.", 500, 236, 21, "#c0dcdc", 0.5, "sign_light", 0.42)
        c.ink(c.rect((-100, 1420, 1300, 200)), "#020a14", 0.9, blur=40)
        c.small("LANTERN SOFT", 930, 1400, 24, "#d8ecea", 1.0, "serif", 0.22)
        c.small("© 1992 LANTERN SOFT.  FULL SCREEN PICTURES.  STEREO SOUND.", 930, 1440, 14, "#a8c8c8", 1.0, "sign_light", 0.08)
    elif kind == "marquee":
        harbor(c, 285, (800, 105, 44), [(215, 298, 1.55, 1.0), (1390, 298, 1.55, 1.0)])
        word = c.words("GLASS HARBOR", "serif", 800, 148, 830, 105, align=0.5, track=0.08)
        c.ink(c.grown(word, 5), "#03101c", 0.8, blur=7)
        c.glow(word, "#5ad0ff", 14, 0.7)
        c.ink(word, "#f4ffff")
    else:
        w, h = c.w, c.h
        # A bottle with the harbor in it.
        harbor(c, h * 0.6, (w * 0.76, h * 0.36, w * 0.05), [(w * 0.45, h * 0.612, w * 0.0019, 1.0)])
        bottle = join(c.rect((w * 0.14, h * 0.38, w * 0.6, h * 0.44), round_by=h * 0.13), c.poly([(w * 0.7, h * 0.44), (w * 0.8, h * 0.54), (w * 0.8, h * 0.66), (w * 0.7, h * 0.76)]), c.rect((w * 0.78, h * 0.545, w * 0.1, h * 0.11)), c.rect((w * 0.855, h * 0.53, w * 0.03, h * 0.14), round_by=w * 0.01))
        c.ink(minus(c.all(), bottle), "#020a14", 0.72)
        c.ink(c.rim(bottle, w * 0.007), "#c8f0f4", 0.9)
        c.ink(both(c.rect((w * 0.2, h * 0.415, w * 0.46, h * 0.022), round_by=h * 0.01), bottle), "#ffffff", 0.6, blur=w * 0.004)
        c.ink(c.rect((w * 0.885, h * 0.552, w * 0.05, h * 0.096), round_by=w * 0.01), "#9a6a3a")
        c.ink(c.words("GLASS HARBOR", "serif", w * 0.5, h * 0.09, w * 0.86, h * 0.13, align=0.5, track=0.05), "#eefaf8")


GAMES: dict[str, Game] = {
    "submarine_sunday": Game("SUBMARINE SUNDAY", "Lantern Soft", "1983", submarine_sunday),
    "tunnel_fourteen": Game("TUNNEL FOURTEEN", "Lantern Soft", "1985", tunnel_fourteen),
    "lamplighter": Game("THE LAMPLIGHTER", "Lantern Soft", "1990", lamplighter),
    "glass_harbor": Game("GLASS HARBOR", "Lantern Soft", "1992", glass_harbor),
}
