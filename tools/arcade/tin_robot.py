"""Tin Robot, 1982 to 1989: loud, cheerful and slightly worried."""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageChops, ImageDraw

from paint import (Canvas, Linear, Mask, Point, Radial, arc, arched, both, dot_words, down, join, minus, mix, place,
                   rgb, smooth, spread)
from shared import POSES, Game, burst, person, rays, robot, skyline, windows

INK = "#17131f"


def dressed(c: Canvas, x: float, y: float, tall: float, pose: str, colors: tuple[str, str, str, str], flip: bool = False,
            line: float = 5.0, ink: str = INK) -> dict[str, Point]:
    """A comic book figure: skin, shirt, trousers and shoes, with a heavy outline. Returns its joints."""
    skin, shirt, trousers, shoes = colors
    k = tall / 100
    at = {name: place([spot], x, y, k, flip=flip)[0] for name, spot in POSES[pose].items()}
    way = -1 if flip else 1
    c.ink(c.grown(person(c, x, y, tall, pose, flip, 1.06), line), ink)
    legs = c.taper(*[limb for side in "ab" for limb in ((at["hip"], at[f"knee_{side}"], 6 * k, 4.4 * k), (at[f"knee_{side}"], at[f"foot_{side}"], 4.4 * k, 3.8 * k))])
    c.ink(legs, trousers)
    c.ink(c.taper(*[(at[f"foot_{side}"], (at[f"foot_{side}"][0] + way * 5 * k, at[f"foot_{side}"][1] + 0.6 * k), 3 * k, 2.4 * k) for side in "ab"]), shoes)
    nx, ny = at["neck"]
    hx, hy = at["hip"]
    torso = c.poly(smooth([(nx - 10 * k, ny + 2 * k), (nx, ny - 1 * k), (nx + 10 * k, ny + 2 * k), (nx + 10 * k, ny + 14 * k), (hx + 8 * k, hy + 2 * k), (hx, hy + 4 * k),
                           (hx - 8 * k, hy + 2 * k), (nx - 10 * k, ny + 14 * k)], steps=5))
    c.ink(torso, shirt)
    c.ink(both(torso, c.slid(torso, way * -7 * k, 2 * k)), mix(shirt, INK, 0.35))
    for side, sign in (("a", -1), ("b", 1)):
        shoulder = (nx + sign * way * 7.5 * k, ny + 5 * k)
        c.ink(c.taper((at[f"elbow_{side}"], at[f"hand_{side}"], 3.2 * k, 2.8 * k)), skin)
        c.ink(c.grown(c.taper((shoulder, at[f"elbow_{side}"], 4.4 * k, 3.8 * k)), line * 0.3), ink)
        c.ink(c.taper((shoulder, at[f"elbow_{side}"], 4.4 * k, 3.8 * k)), shirt)
        c.ink(c.oval((*at[f"hand_{side}"], 3.6 * k, 3.6 * k)), skin)
    c.ink(c.taper((at["neck"], at["head"], 3.4 * k, 3.4 * k)), mix(skin, INK, 0.3))
    c.ink(c.oval((*at["head"], 6.6 * k, 7.8 * k)), skin)
    return at


# Rooftop Kings: a comic book cover.

def bird(x: float, y: float, k: float, flap: float, turn: float = 0.0, flip: bool = False) -> list[Point]:
    """A pigeon in the distance."""
    return place([(-1.1, 0.12), (-0.5, 0.02), (-0.2, -0.12), (-0.35, -0.55 * flap - 0.15), (-0.1, -1.0 * flap), (0.12, -0.6 * flap - 0.1), (0.25, -0.16), (0.55, -0.2), (0.78, -0.06),
                  (0.5, 0.06), (0.1, 0.22), (-0.45, 0.2)], x, y, k, turn, flip)


def water_tower(c: Canvas, x: float, base: float, k: float, wood: str, line: float) -> None:
    """A roof tank, 100 tall at k = 1."""
    legs = c.line([(x - 24 * k, base), (x - 20 * k, base - 42 * k)], [(x + 24 * k, base), (x + 20 * k, base - 42 * k)], [(x - 24 * k, base), (x + 21 * k, base - 40 * k)], [(x + 24 * k, base), (x - 21 * k, base - 40 * k)], wide=3 * k)
    tank = c.rect((x - 28 * k, base - 84 * k, 56 * k, 44 * k))
    roof = c.poly([(x - 33 * k, base - 83 * k), (x, base - 106 * k), (x + 33 * k, base - 83 * k)])
    c.ink(legs, INK)
    c.ink(c.grown(join(tank, roof), line), INK)
    c.ink(tank, wood)
    c.ink(both(tank, c.rect((x + 6 * k, base - 90 * k, 40 * k, 60 * k))), mix(wood, INK, 0.45))
    c.ink(both(tank, c.rect(*[(x - 28 * k + i * 7 * k, base - 84 * k, 1.1 * k, 44 * k) for i in range(9)], (x - 28 * k, base - 72 * k, 56 * k, 1.6 * k), (x - 28 * k, base - 54 * k, 56 * k, 1.6 * k))), INK)
    c.ink(roof, mix(wood, "#ffffff", 0.25))
    c.ink(both(roof, c.poly([(x, base - 106 * k), (x + 33 * k, base - 83 * k), (x + 5 * k, base - 83 * k)])), mix(wood, INK, 0.3))


def comic_block(c: Canvas, text: str, x: float, y: float, w: float, h: float, face: Linear | str, side: str, deep: tuple[float, float], lift: float = 0.0,
                font: str = "bold", line: float = 8.0, lean: float = 0.0, turn: float = 0.0) -> Mask:
    """Thick block letters with a side and an outline."""
    word = c.words(text, font, x, y, w, h, lean=lean, turn=turn, shape=(lambda m: arched(m, lift)) if lift else None)
    block = c.deep(word, *deep)
    c.ink(c.grown(block, line), INK)
    c.ink(block, side)
    c.ink(c.grown(word, line * 0.35), INK)
    c.ink(word, face)
    return word


def rooftop_kings(c: Canvas, kind: str) -> None:
    yellow, orange, red, blue, cream = "#ffd21f", "#ff7a1a", "#e0202c", "#1c63c4", "#fff4d6"
    if kind == "poster":
        c.fill(yellow)
        c.ink(c.poly(*rays(500, 830, 1500, 18, 0.1)), "#ffe678")
        c.ink(c.halftone(np.clip(np.sqrt((np.arange(c.size[0], dtype=np.float32)[None, :] / c.s - 500) ** 2 + (np.arange(c.size[1], dtype=np.float32)[:, None] / c.s - 830) ** 2) / 900 - 0.12, 0, 0.8), 15), orange)
        c.ink(c.oval((500, 830, 262, 262)), INK)
        c.ink(c.oval((500, 830, 254, 254)), red)
        c.ink(both(c.halftone(c.slope((0, 1090), (0, 560)) * 0.75, 15), c.oval((500, 830, 254, 254))), yellow)
        roofs, houses = skyline(c, 1260, 60, 240, (52, 100))
        c.ink(c.grown(roofs, 5), INK)
        c.ink(roofs, blue)
        c.ink(both(c.halftone(c.slope((0, 980), (0, 1260)) * 0.8, 12), roofs), "#123a86")
        c.ink(windows(c, houses, (17, 24), 0.35), yellow)
        # The flock turns into a crown over the winner's roof.
        crown = [(-1, 0.5), (-1, -0.42), (-0.52, 0.06), (0, -0.72), (0.52, 0.06), (1, -0.42), (1, 0.5)]
        path: list[Point] = []
        for a, b in zip(crown, [*crown[1:], crown[0]]):
            path += [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for t in np.linspace(0, 1, max(2, int(math.dist(a, b) * 9)))[:-1]]
        flock = [bird(500 + px * 185 + float(c.rng.normal(0, 5)), 800 + py * 185 + float(c.rng.normal(0, 5)), float(c.rng.uniform(18, 22)), float(c.rng.choice([-0.5, 0.5, 0.8, 1])), float(c.rng.uniform(-20, 20)), bool(c.rng.random() < 0.5)) for px, py in path]
        c.ink(c.grown(c.poly(*flock), 4), INK)
        c.ink(c.poly(*flock), cream)
        # Two roofs with a street between them.
        for side in (0, 1):
            def at(px: float, py: float, side: int = side) -> Point:
                return (1000 - px if side else px), py
            wall = c.poly([at(-20, 1200), at(405, 1236), at(385, 1520), at(-20, 1520)])
            lip = c.poly([at(-20, 1168), at(432, 1206), at(430, 1250), at(-20, 1216)])
            c.ink(c.grown(join(wall, lip), 7), INK)
            c.ink(wall, "#a8322a" if side == 0 else "#7a3fa0")
            c.ink(both(wall, c.line(*[[at(-20, 1230 + i * 26), at(420, 1262 + i * 26)] for i in range(12)], *[[at(j * 56 + (i % 2) * 28 - 10, 1230 + i * 26 + j * 4.2), at(j * 56 + (i % 2) * 28 - 10, 1256 + i * 26 + j * 4.2)] for i in range(12) for j in range(8)], wide=3)), INK, 0.6)
            c.ink(lip, cream)
        water_tower(c, 98, 1186, 2.5, "#b5713a", 7)
        coop = c.rect((812, 1036, 190, 146))
        c.ink(c.grown(join(coop, c.poly([(796, 1040), (1010, 1004), (1010, 1040)])), 7), INK)
        c.ink(coop, "#3f8f5a")
        c.ink(c.rect((830, 1066, 160, 80)), INK)
        c.ink(c.poly(*[bird(858 + i * 42, 1132, 21, 0.1) for i in range(3)]), cream)
        c.ink(c.line(*[[(830 + i * 14, 1066), (830 + i * 14, 1146)] for i in range(13)], [(830, 1106), (990, 1106)], wide=2.4), "#c8d0d8")
        c.ink(c.poly([(796, 1040), (1010, 1004), (1010, 1040)]), red)
        for flip, x, y, shirt, trousers, skin, flag in ((False, 292, 1200, blue, "#2a2f45", "#a8683c", red), (True, 706, 1200, "#ff4f9a", "#3a2a5a", "#e8b088", blue)):
            joints = dressed(c, x, y, 330, "reach", (skin, shirt, trousers, cream), flip, 6)
            hx, hy = joints["hand_b"]
            way = -1 if flip else 1
            tip = (hx - way * 92, hy - 150)
            pole = [(hx + way * 62, hy + 102), tip]
            c.ink(c.line(pole, wide=14), INK)
            c.ink(c.line(pole, wide=6), "#e8c27a")
            cloth = c.poly([tip, (tip[0] - way * 60, tip[1] - 14), (tip[0] - way * 112, tip[1] + 20), (tip[0] - way * 50, tip[1] + 34), (tip[0] + way * 24, tip[1] + 42)])
            c.ink(c.grown(cloth, 6), INK)
            c.ink(cloth, flag)
            c.ink(c.oval((hx, hy, 12, 12)), skin)
            head = joints["head"]
            cap = join(c.poly(arc(head[0], head[1] - 4, 25, 26, 180, 360, 16)), c.poly([(head[0] - way * 2, head[1] - 7), (head[0] + way * 42, head[1] - 7), (head[0] + way * 38, head[1] + 2), (head[0], head[1] + 2)]))
            c.ink(c.grown(cap, 5), INK)
            c.ink(cap, flag)
            c.ink(c.oval((head[0] + way * 11, head[1] + 9, 3.4, 4.6)), INK)
        comic_block(c, "ROOFTOP", 66, 96, 850, 190, down(96, 290, cream, yellow), red, (16, 20), 0.35, line=9)
        comic_block(c, "KINGS", 96, 316, 640, 178, down(316, 500, "#8fe0ff", blue), "#0c2a6a", (16, 20), 0.0, line=9)
        star = burst(872, 470, 74, 108, 13, 0.1)
        c.ink(c.grown(c.poly(star), 6), INK)
        c.ink(c.poly(star), red)
        c.ink(c.words("2 KINGS", "bold", 872, 430, tall=36, align=0.5, turn=-8), cream)
        c.ink(c.words("1 SKY!", "bold", 876, 476, tall=42, align=0.5, turn=-8), yellow)
        c.ink(c.rect((0, 0, 1000, 62)), INK)
        c.small("TIN ROBOT PRESENTS", 40, 20, 24, yellow, font="bold", track=0.12)
        c.small("1986 · ONE OR TWO PLAYERS", 960, 22, 20, cream, 1.0, "sign", 0.08)
        box = c.rect((262, 1392, 476, 72))
        c.ink(c.grown(box, 6), INK)
        c.ink(box, cream)
        c.fit("THE STREET IS THEIRS.  THE AIR IS OURS.", 500, 1404, 440, 24, INK, "bold")
        c.fit("© 1986 TIN ROBOT, INC., BROOKLYN, N.Y.  NO BIRDS WERE LOST.", 500, 1440, 430, 13, INK)
    elif kind == "marquee":
        c.fill(orange)
        c.ink(c.poly(*rays(800, 200, 1200, 24)), yellow)
        roofs, houses = skyline(c, 402, 30, 130, (50, 100))
        c.ink(c.grown(roofs, 5), INK)
        c.ink(roofs, blue)
        c.ink(windows(c, houses, (17, 22), 0.4), yellow)
        water_tower(c, 150, 372, 2.6, "#b5713a", 6)
        water_tower(c, 1450, 372, 2.6, "#7a5ab0", 6)
        flock = [bird(float(px), 60 + 46 * math.sin(i * 1.7), 30, [0.9, -0.5, 0.5][i % 3], 0, i % 2 == 0) for i, px in enumerate((60, 270, 330, 1270, 1340, 1545))]
        c.ink(c.grown(c.poly(*flock), 4), INK)
        c.ink(c.poly(*flock), cream)
        comic_block(c, "ROOFTOP KINGS", 330, 88, 920, 200, down(88, 290, cream, yellow, orange), red, (13, 17), line=9)
    else:
        w, h = c.w, c.h
        c.fill(blue)
        c.ink(c.halftone(c.slope((0, 0), (0, h)) * 0.85, w * 0.022), "#7fd0ff")
        # A pigeon in a crown, very pleased with itself.
        bx, by, k = w * 0.5, h * 0.74, h * 0.0036
        body = c.poly(place(smooth([(-52, 110), (-62, 50), (-44, 0), (-26, -34), (-24, -60), (0, -78), (24, -60), (26, -34), (44, 0), (62, 50), (52, 110)]), bx, by, k))
        c.ink(c.poly(burst(bx, by - 20 * k, 110 * k, 160 * k, 16)), yellow)
        c.ink(c.grown(body, w * 0.012), INK)
        c.ink(body, down(by - 78 * k, by + 70 * k, "#5a7a9a", "#4fae8a", "#a05ab0", "#a9b8cc", "#8a9ab8"))
        for flip in (False, True):
            wing = c.poly(place(smooth([(40, 0), (66, 40), (62, 100), (46, 130), (34, 80), (32, 30)]), bx, by, k, flip=flip))
            c.ink(c.grown(wing, w * 0.008), INK)
            c.ink(wing, "#6f82a4")
            ex = bx + (-1 if flip else 1) * 11 * k
            c.ink(c.oval((ex, by - 54 * k, 10 * k, 10 * k)), INK)
            c.ink(c.oval((ex, by - 54 * k, 7.6 * k, 7.6 * k)), "#ff9a3c")
            c.ink(c.oval((ex, by - 53 * k, 4 * k, 4 * k)), INK)
        c.ink(c.poly(place([(-8, -46), (8, -46), (0, -24)], bx, by, k)), INK)
        c.ink(c.poly(place([(-5, -44), (5, -44), (0, -29)], bx, by, k)), cream)
        crown = c.poly(place([(-26, -70), (-32, -112), (-14, -92), (0, -120), (14, -92), (32, -112), (26, -70)], bx, by, k))
        c.ink(c.grown(crown, w * 0.01), INK)
        c.ink(crown, down(by - 120 * k, by - 70 * k, cream, yellow, orange))
        c.ink(c.oval((bx, by - 82 * k, 5 * k, 5 * k)), red)
        comic_block(c, "ROOFTOP KINGS", w * 0.05, h * 0.045, w * 0.88, h * 0.16, down(h * 0.04, h * 0.21, cream, yellow), red, (w * 0.012, w * 0.016), line=w * 0.009)


# Pretzel Panic: a cartoon in fairground colors.

PRETZEL: list[Point] = [(-0.42, 0.66), (-0.2, 0.32), (0.02, 0.1), (0.28, -0.2), (0.52, -0.5), (0.82, -0.52), (1.0, -0.2), (0.96, 0.2), (0.74, 0.55), (0.38, 0.76), (0, 0.82)]


def pretzel(c: Canvas, x: float, y: float, k: float, line: float, crust: str = "#b8621c", ink: str = "#4a1508") -> None:
    right = smooth([(px, py) for px, py in PRETZEL], False, 10)
    left = [(-px, py) for px, py in right]
    thick = k * 0.27
    def strand(points: list[Point]) -> None:
        path = place(points, x, y, k)
        whole = c.line(path, wide=thick)
        c.ink(c.grown(whole, line), ink)
        c.ink(whole, crust)
        c.ink(both(c.slid(c.line(path, wide=thick * 0.62), -thick * 0.05, -thick * 0.13), whole), mix(crust, "#ffc060", 0.55))
        c.ink(both(c.slid(c.line(path, wide=thick * 0.18), -thick * 0.1, -thick * 0.24), whole), "#ffe2a0", 0.9)
    strand([*right[30:], *left[:29:-1]])
    strand(right[:62])
    strand(left[:62])
    rng = np.random.default_rng(3)
    for path in (right, left):
        for px, py in path[6::7]:
            sx, sy = place([(px + float(rng.uniform(-0.06, 0.06)), py + float(rng.uniform(-0.06, 0.06)))], x, y, k)[0]
            grain = c.poly(place([(-1, -0.7), (1, -0.7), (1, 0.7), (-1, 0.7)], sx, sy, k * 0.032, float(rng.uniform(0, 90))))
            c.ink(c.grown(grain, line * 0.3), ink)
            c.ink(grain, "#ffffff")


def scared_eyes(c: Canvas, x: float, y: float, k: float, line: float, look: Point) -> None:
    for side in (-1, 1):
        ex, ey = x + side * 0.6 * k, y - 0.08 * k
        ball = c.oval((ex, ey, 0.2 * k, 0.27 * k))
        c.ink(c.grown(ball, line), "#4a1508")
        c.ink(ball, "#ffffff")
        c.ink(c.oval((ex + look[0] * k, ey + look[1] * k, 0.085 * k, 0.11 * k)), "#17131f")
        c.ink(c.oval((ex + (look[0] - 0.03) * k, ey + (look[1] - 0.04) * k, 0.03 * k, 0.03 * k)), "#ffffff")


def mustard(c: Canvas, x: float, y: float, k: float, turn: float, line: float) -> Point:
    """An angry squeeze bottle. Returns the place of its nozzle."""
    def at(points: list[Point]) -> list[Point]:
        return place(points, x, y, k, turn)
    body = c.poly(at(smooth([(-0.42, 1), (-0.46, 0.2), (-0.38, -0.32), (-0.16, -0.5), (0.16, -0.5), (0.38, -0.32), (0.46, 0.2), (0.42, 1)])))
    cap = join(c.poly(at([(-0.2, -0.46), (-0.08, -1.05), (0.08, -1.05), (0.2, -0.46)])), c.poly(at([(-0.27, -0.55), (0.27, -0.55), (0.27, -0.4), (-0.27, -0.4)])))
    c.ink(c.grown(join(body, cap), line), "#4a1508")
    c.ink(body, "#ffc814")
    c.ink(both(body, c.poly(at([(0.16, -0.6), (0.6, -0.6), (0.6, 1.2), (0.16, 1.2)]))), "#e09a08")
    c.ink(cap, "#e0301e")
    c.ink(c.oval(*[(*at([(side * 0.17, 0.12)])[0], 0.1 * k, 0.12 * k) for side in (-1, 1)]), "#ffffff")
    c.ink(c.oval(*[(*at([(side * 0.15, 0.15)])[0], 0.045 * k, 0.055 * k) for side in (-1, 1)]), "#17131f")
    c.ink(c.line(at([(-0.32, -0.1), (-0.06, 0.04)]), at([(0.32, -0.1), (0.06, 0.04)]), at([(-0.16, 0.45), (0, 0.38), (0.16, 0.45)]), wide=0.06 * k), "#4a1508")
    return at([(0, -1.05)])[0]


def panic_title(c: Canvas, x: float, y: float, w: float, h: float, one_line: bool = False) -> None:
    rows = [("PRETZEL PANIC", x, y, w, h, 0.0)] if one_line else [("PRETZEL", x, y, w, h * 0.5, 0.35), ("PANIC!", x + w * 0.08, y + h * 0.53, w * 0.84, h * 0.47, -0.25)]
    for row, (text, rx, ry, rw, rh, lift) in enumerate(rows):
        each = rw / (len(text) - 0.55 * text.count(" "))
        parts: list[Mask] = []
        for i, letter in enumerate(text):
            if letter == " ":
                rx -= each * 0.55
                continue
            u = (i + 0.5) / len(text) * 2 - 1
            swell = 1 + abs(lift) * ((1 - u * u) if lift > 0 else u * u) - abs(lift) * 0.5
            parts.append(c.words(letter, "round", rx + i * each + each * (0.06 if letter not in "I!" else 0.24), ry + rh * (1 - swell) / 2 + (rh * 0.035 if i % 2 else -rh * 0.035), each * (0.93 if letter not in "I!" else 0.5), rh * swell * 0.93, turn=(-5 if i % 2 else 5)))
        word = join(*parts)
        c.ink(c.deep(c.grown(word, rh * 0.075), rh * 0.03, rh * 0.09), "#4a1508")
        c.ink(c.grown(word, rh * 0.05), "#ffffff")
        c.ink(word, "#e0301e" if row == 0 else "#1f7ac0")
        c.ink(minus(word, c.slid(word, rh * 0.03, rh * 0.04)), "#ff9a8a" if row == 0 else "#8fd0ff")


def pretzel_panic(c: Canvas, kind: str) -> None:
    if kind == "poster":
        c.fill("#ffd84a")
        c.ink(c.poly(*rays(500, 800, 1400, 16, 0.05)), "#ff9a2a")
        c.ink(c.oval((500, 840, 400, 400)), "#fff3cf")
        c.ink(c.poly(*[burst(500 + 460 * math.cos(a), 840 + 440 * math.sin(a), 8, 24, 4) for a in np.linspace(0, math.tau, 19)[:-1]]), "#e0301e")
        pretzel(c, 440, 845, 335, 10)
        scared_eyes(c, 440, 845, 335, 9, (0.07, 0.02))
        mouth = c.rect((378, 1004, 124, 52), round_by=22)
        c.ink(c.grown(mouth, 8), "#4a1508")
        c.ink(mouth, "#ffffff")
        c.ink(both(mouth, c.line([(370, 1030), (510, 1030)], *[[(378 + i * 21, 1000), (378 + i * 21, 1060)] for i in range(1, 6)], wide=6)), "#4a1508")
        nozzle = mustard(c, 872, 1150, 172, -24, 9)
        nx, ny = nozzle
        splat = c.blob([(nx + 7, ny + 4), (nx - 2, ny - 60), (nx - 40, ny - 150), (nx - 30, ny - 215), (nx - 74, ny - 196), (nx - 118, ny - 240), (nx - 108, ny - 170), (nx - 160, ny - 130),
                        (nx - 98, ny - 118), (nx - 96, ny - 56), (nx - 62, ny - 92), (nx - 36, ny - 48), (nx - 9, ny + 6)])
        drops = c.oval((nx - 180, ny - 220, 17, 17), (nx - 10, ny - 262, 13, 13), (nx - 160, ny - 66, 14, 14))
        c.ink(c.grown(join(splat, drops), 8), "#4a1508")
        c.ink(join(splat, drops), "#ffc814")
        c.ink(c.blob([(nx - 92, ny - 180), (nx - 58, ny - 168), (nx - 66, ny - 156), (nx - 94, ny - 164)]), "#fff3a0")
        for sx, sy, turn in ((150, 540, -30), (90, 640, -55), (225, 480, -12)):
            drop = c.poly(place(smooth([(0, -1.5), (0.6, 0.2), (0, 0.8), (-0.6, 0.2)]), sx, sy, 24, turn))
            c.ink(c.grown(drop, 6), "#4a1508")
            c.ink(drop, "#6fc8f0")
        for i in range(5):
            px, py = 130 + i * 122, 1262 + (i % 2) * 16
            for foot in (-1, 1):
                c.ink(c.line([(px + foot * 12, py + 24), (px + foot * 16, py + 48), (px + foot * 16 + 12, py + 48)], wide=7), "#4a1508")
            pretzel(c, px, py, 40, 5)
            c.ink(c.oval((px - 22, py - 4, 8, 10), (px + 24, py - 4, 8, 10)), "#ffffff")
            c.ink(c.oval((px - 25, py - 4, 4, 5), (px + 21, py - 4, 4, 5)), "#17131f")
        panic_title(c, 70, 60, 860, 370)
        c.ink(c.rect((0, 1344, 1000, 156)), "#e0301e")
        c.ink(c.rect(*[(i * 50, 1330, 25, 14) for i in range(20)]), "#4a1508")
        c.ink(c.words("RUN!  THE MUSTARD IS LOOSE!", "round", 500, 1370, 800, align=0.5), "#fff3cf")
        c.small("© 1982 TIN ROBOT, INC., BROOKLYN, N.Y. · ONE JOYSTICK, NO BUTTONS, 32 CARTS", 60, 1449, 17, "#fff3cf")
        head, face = robot(c, 920, 1450, 28)
        c.ink(minus(head, face), "#ffd84a")
    elif kind == "marquee":
        c.fill("#e0301e")
        c.ink(c.poly(*rays(800, 200, 1200, 26)), "#ff7a2a")
        c.ink(c.rect((0, 0, 1600, 26), (0, 374, 1600, 26)), "#ffd84a")
        c.ink(c.oval(*[(20 + i * 40, y, 8, 8) for i in range(40) for y in (13, 387)]), "#ffffff")
        pretzel(c, 190, 192, 128, 7)
        scared_eyes(c, 190, 192, 128, 5, (0.07, 0))
        mustard(c, 1440, 225, 112, -20, 7)
        panic_title(c, 355, 105, 930, 190, True)
    else:
        w, h = c.w, c.h
        c.fill("#8fd8e8")
        # A pushcart on the corner with its cargo escaping.
        c.ink(c.rect((0, h * 0.82, w, h * 0.2)), "#c8bfa8")
        c.ink(c.rect((0, h * 0.82, w, h * 0.012)), "#4a1508")
        for i in range(8):
            strip = c.poly([(w * (0.12 + i * 0.095), h * 0.3), (w * (0.215 + i * 0.095), h * 0.3), (w * (0.1 + (i + 1) * 0.1), h * 0.43), (w * (0.1 + i * 0.1), h * 0.43)])
            c.ink(strip, "#e0301e" if i % 2 else "#fff3cf")
        c.ink(c.line([(w * 0.2, h * 0.43), (w * 0.2, h * 0.64)], [(w * 0.8, h * 0.43), (w * 0.8, h * 0.64)], wide=w * 0.014), "#4a1508")
        cart = c.rect((w * 0.12, h * 0.62, w * 0.76, h * 0.17), round_by=w * 0.02)
        c.ink(c.grown(cart, w * 0.012), "#4a1508")
        c.ink(cart, "#ffd84a")
        c.ink(c.words("HOT", "round", w * 0.5, h * 0.655, tall=h * 0.09, align=0.5), "#e0301e")
        for wx in (0.27, 0.73):
            c.ink(c.oval((w * wx, h * 0.82, w * 0.085, w * 0.085)), "#4a1508")
            c.ink(c.oval((w * wx, h * 0.82, w * 0.06, w * 0.06)), "#e0301e")
            c.ink(c.oval((w * wx, h * 0.82, w * 0.02, w * 0.02)), "#fff3cf")
        for px, py, k in ((0.5, 0.52, 0.1), (0.3, 0.56, 0.06), (0.7, 0.55, 0.065), (0.1, 0.9, 0.055), (0.92, 0.92, 0.06)):
            size = min(w, h * 0.9) * k
            pretzel(c, w * px, h * py, size, w * 0.007)
            scared_eyes(c, w * px, h * py, size, w * 0.004, (0.05, 0))
        panic_title(c, w * 0.05, h * 0.055, w * 0.9, h * 0.16, True)


# Laundromat: late 1980s pastels and squiggles.

def sock(c: Canvas, x: float, y: float, k: float, turn: float, color: str, band: str, style: int, flip: bool = False) -> None:
    def at(points: list[Point]) -> list[Point]:
        return place(points, x, y, k, turn, flip)
    whole = c.poly(at(smooth([(-0.32, -1), (0.3, -1), (0.32, -0.1), (0.42, 0.22), (0.95, 0.48), (1.05, 0.78), (0.8, 0.98), (0.3, 0.92), (-0.18, 0.68), (-0.34, 0.2)], steps=8)))
    c.ink(c.slid(whole, k * 0.1, k * 0.12), "#2a1a5a", 0.35)
    c.ink(whole, color)
    if style == 0:
        marks = c.line(*[at([(-0.5, -0.62 + i * 0.26), (0.7, -0.62 + i * 0.26)]) for i in range(5)], wide=k * 0.1)
    elif style == 1:
        marks = c.oval(*[(*at([(-0.2 + a * 0.24 + (b % 2) * 0.12, -0.6 + b * 0.24)])[0], k * 0.065, k * 0.065) for a in range(6) for b in range(7)])
    else:
        marks = c.line(*[at([(-0.5 + j * 0.15, -0.5 + i * 0.36 + (0.12 if j % 2 else 0)) for j in range(11)]) for i in range(4)], wide=k * 0.07)
    c.ink(both(marks, whole), band)
    c.ink(both(join(c.poly(at([(-0.5, -1.1), (0.5, -1.1), (0.5, -0.78), (-0.5, -0.78)])), c.oval((*at([(0.95, 0.75)])[0], k * 0.27, k * 0.27)), c.oval((*at([(-0.2, 0.6)])[0], k * 0.24, k * 0.24))), whole), band)
    c.ink(both(minus(whole, c.slid(whole, k * 0.06, k * 0.05)), whole), "#ffffff", 0.7)


def memphis(c: Canvas, count: int) -> None:
    colors = ("#ff5fa8", "#1fc4c0", "#ffd83c", "#6a4ae0", "#ffffff")
    for i in range(count):
        x, y = float(c.rng.uniform(0, c.w)), float(c.rng.uniform(c.h * 0.06, c.h))
        turn, k, color = float(c.rng.uniform(0, 360)), float(c.rng.uniform(14, 26)), colors[i % 5]
        shape = i % 4
        if shape == 0:
            c.ink(c.line(place([(-2 + j * 0.5, 0.6 if j % 2 else -0.6) for j in range(9)], x, y, k, turn), wide=k * 0.35), color)
        elif shape == 1:
            c.ink(c.poly(place([(0, -1), (0.9, 0.7), (-0.9, 0.7)], x, y, k, turn)), color)
        elif shape == 2:
            c.ink(c.ring(x, y, k * 0.8, k * 0.3), color)
        else:
            c.ink(c.oval(*[(*place([(a, b)], x, y, k, turn)[0], k * 0.16, k * 0.16) for a in (-0.8, 0, 0.8) for b in (-0.8, 0, 0.8)]), color)


def suds(c: Canvas, x: float, y: float, r: float, clip: Mask | None = None) -> None:
    bubble = c.oval((x, y, r, r))
    c.ink(bubble, Radial((x, y), r, [(0, "#ffffff"), (0.7, "#d8f4ff"), (1, "#ff9ad8")]), 0.45, clip=clip)
    c.ink(c.ring(x, y, r, max(1.2, r * 0.07)), "#ffffff", 0.9, clip=clip)
    c.ink(c.oval((x - r * 0.38, y - r * 0.4, r * 0.18, r * 0.13)), "#ffffff", clip=clip)


def laundry_title(c: Canvas, x: float, y: float, w: float, h: float) -> None:
    text = "LAUNDROMAT"
    each = w / len(text)
    colors = ("#ff3f98", "#12b0b0", "#ffc81f", "#6a4ae0")
    letters = [c.words(letter, "round", x + i * each + each * 0.03, y + h * (0.08 if i % 2 else 0), each * 0.94, h * 0.9, turn=(6 if i % 2 else -6)) for i, letter in enumerate(text)]
    whole = join(*letters)
    c.ink(c.deep(c.grown(whole, h * 0.05), h * 0.06, h * 0.09), "#2a1a5a")
    c.ink(c.grown(whole, h * 0.045), "#ffffff")
    for i, letter in enumerate(letters):
        c.ink(letter, colors[i % 4])
        c.ink(minus(letter, c.slid(letter, h * 0.014, h * 0.02)), "#ffffff", 0.6)


def laundromat(c: Canvas, kind: str) -> None:
    if kind == "poster":
        c.fill(down(0, 1500, "#ffb8d8", "#c8b0ff", "#8fdcf0"))
        memphis(c, 44)
        # The washer.
        c.ink(c.rect((104, 392, 840, 1010), round_by=44), "#2a1a5a", 0.55)
        front = c.rect((80, 366, 840, 1010), round_by=44)
        c.ink(front, Linear((80, 366), (920, 1376), spread(("#ffffff", "#eef0fa", "#c4c8e4"))))
        panel = c.rect((80, 366, 840, 138), round_by=44)
        c.ink(both(join(panel, c.rect((80, 430, 840, 74))), front), "#1fc4c0")
        c.ink(c.rect((80, 500, 840, 7)), "#2a1a5a")
        for i, tone in enumerate(("#ffd83c", "#ff5fa8", "#ffffff")):
            c.ink(c.oval((160 + i * 84, 437, 30, 30)), "#2a1a5a")
            c.ink(c.oval((160 + i * 84, 434, 25, 25)), tone)
            c.ink(c.line([(160 + i * 84, 434), (160 + i * 84 + 17 * math.cos(i * 2.1), 434 + 17 * math.sin(i * 2.1))], wide=5), "#2a1a5a")
        c.ink(c.rect((560, 404, 200, 62), round_by=8), "#2a1a5a")
        c.picture(Image.merge("RGB", [ImageChops.multiply(dot_words("WASH 00:14"), Image.new("L", (59, 7), v)) for v in (255, 110, 90)]), 580, 420, 160, 30, True)
        c.ink(c.rect((800, 400, 74, 74), round_by=10), "#ffffff")
        c.ink(c.rect((832, 412, 10, 50), round_by=5), "#2a1a5a")
        cx, cy, r = 500, 930, 372
        c.ink(c.oval((cx + 10, cy + 16, r, r)), "#2a1a5a", 0.45, blur=8)
        c.ink(c.oval((cx, cy, r, r)), Linear((cx - r, cy - r), (cx + r, cy + r), spread(("#ffffff", "#8a90b8", "#f4f6ff", "#5a6090"))))
        c.ink(c.oval((cx, cy, r - 38, r - 38)), "#ff5fa8")
        drum = c.oval((cx, cy, r - 58, r - 58))
        c.ink(drum, Radial((cx, cy), r - 58, spread(("#0e0a3a", "#1c2a8a", "#2a7ae0", "#6ad8f8"))))
        for i in range(9):
            swirl = [(cx + math.cos(t + i * math.tau / 9) * (30 + t * 105), cy + math.sin(t + i * math.tau / 9) * (30 + t * 105)) for t in np.linspace(0, 2.9, 40)]
            c.ink(both(c.line(swirl, wide=13), drum), "#9aeaff", 0.35)
        for sx, sy, k, turn, tone, band, style, flip in ((380, 800, 92, -40, "#ffd83c", "#ff3f98", 0, False), (630, 835, 88, 50, "#ff5fa8", "#ffffff", 1, True), (420, 1075, 90, 150, "#1fd0b8", "#6a4ae0", 2, False),
                                                        (640, 1060, 78, 215, "#ffffff", "#e0304a", 0, True)):
            sock(c, sx, sy, k, turn, tone, band, style, flip)
        for i in range(36):
            a = float(c.rng.uniform(0.15, math.pi - 0.15))
            suds(c, cx + math.cos(a) * float(c.rng.uniform(190, 300)), cy + math.sin(a) * float(c.rng.uniform(215, 305)), float(c.rng.uniform(9, 30)), drum)
        c.ink(both(c.poly([(cx - 300, cy + 60), (cx + 40, cy - 330), (cx + 130, cy - 330), (cx - 260, cy + 140)]), drum), "#ffffff", 0.16)
        # The ones that got away.
        sock(c, 872, 640, 74, 28, "#6a4ae0", "#ffd83c", 2)
        sock(c, 120, 1258, 88, -24, "#ff7a3c", "#ffffff", 0, True)
        sock(c, 890, 1236, 66, 100, "#1fc4c0", "#ffffff", 1)
        for i in range(9):
            suds(c, float(c.rng.uniform(30, 970)), float(c.rng.uniform(300, 420)), float(c.rng.uniform(10, 30)))
        laundry_title(c, 50, 92, 890, 190)
        c.small("TIN ROBOT TURNS ON THE SPIN CYCLE", 500, 40, 22, "#2a1a5a", 0.5, "sign", 0.12)
        c.ink(c.rect((0, 1400, 1000, 100)), "#2a1a5a")
        c.small("EVERY SOCK HAD A PARTNER ONCE.", 500, 1414, 30, "#ffd83c", 0.5, "round", 0.04)
        c.small("© 1989 TIN ROBOT, INC., BROOKLYN, N.Y. · TWO PLAYERS SIDE BY SIDE · OPEN 24 HOURS", 500, 1463, 15, "#c8b0ff", 0.5)
    elif kind == "marquee":
        c.fill(Linear((0, 0), (1600, 400), spread(("#ff9ac8", "#c8a8ff", "#7ad8f0"))))
        memphis(c, 34)
        for i in range(16):
            suds(c, float(c.rng.uniform(20, 1580)), float(c.rng.uniform(20, 380)), float(c.rng.uniform(10, 34)))
        sock(c, 150, 200, 128, -18, "#ffd83c", "#ff3f98", 0)
        sock(c, 1450, 200, 128, 18, "#1fc4c0", "#6a4ae0", 2, True)
        laundry_title(c, 325, 92, 940, 205)
    else:
        w, h = c.w, c.h
        c.fill(down(0, h, "#8fdcf0", "#ffb8d8"))
        memphis(c, 22)
        # A clothesline between two windows, over a catcher's basket.
        rope = smooth([(-10, h * 0.33), (w * 0.3, h * 0.385), (w * 0.7, h * 0.385), (w + 10, h * 0.33)], False)
        c.ink(c.line(rope, wide=w * 0.008), "#2a1a5a")
        for i, (sx, tone, band) in enumerate(((0.17, "#ff5fa8", "#ffffff"), (0.5, "#ffd83c", "#6a4ae0"), (0.83, "#1fd0b8", "#ff3f98"))):
            y = h * (0.5 + (0.012 if i == 1 else 0))
            sock(c, w * sx, y, w * 0.115, -4 + i * 5, tone, band, i, i == 2)
            c.ink(c.rect((w * sx - w * 0.015, y - w * 0.155, w * 0.026, w * 0.065), round_by=w * 0.005), "#b8743a")
        sock(c, w * 0.34, h * 0.74, w * 0.08, -70, "#6a4ae0", "#ffd83c", 1)
        basket = c.poly([(w * 0.24, h * 0.83), (w * 0.76, h * 0.83), (w * 0.69, h * 1.03), (w * 0.31, h * 1.03)])
        c.ink(c.grown(basket, w * 0.014), "#2a1a5a")
        c.ink(basket, "#ffffff")
        c.ink(both(basket, c.line(*[[(w * (0.2 + i * 0.05), h * 0.82), (w * (0.26 + i * 0.05), h * 1.04)] for i in range(13)], *[[(w * (0.26 + i * 0.05), h * 0.82), (w * (0.2 + i * 0.05), h * 1.04)] for i in range(13)], wide=w * 0.007)), "#1fc4c0")
        c.ink(c.rect((w * 0.21, h * 0.815, w * 0.58, h * 0.035), round_by=w * 0.015), "#ff3f98")
        laundry_title(c, w * 0.05, h * 0.055, w * 0.88, h * 0.19)


# Bodega Cat: the game's own dots, blown up.

class Dots:
    """A small picture drawn dot by dot."""

    def __init__(self, wide: int, tall: int, back: str, rng: np.random.Generator) -> None:
        self.w, self.h, self.rng = wide, tall, rng
        self.image = Image.new("RGB", (wide, tall), rgb(back))
        self.pen = ImageDraw.Draw(self.image)

    def box(self, x: int, y: int, w: int, h: int, color: str) -> None:
        if w > 0 and h > 0:
            self.pen.rectangle((x, y, x + w - 1, y + h - 1), fill=rgb(color))

    def oval(self, x: int, y: int, w: int, h: int, color: str) -> None:
        self.pen.ellipse((x, y, x + w - 1, y + h - 1), fill=rgb(color))

    def shape(self, points: list[tuple[int, int]], color: str) -> None:
        self.pen.polygon(points, fill=rgb(color))

    def words(self, text: str, x: int, y: int, color: str, size: int = 1, align: float = 0.5, edge: str | None = None, fade: tuple[str, ...] = ()) -> None:
        cut = dot_words(text).resize(((len(text) * 6 - 1) * size, 7 * size), Image.Resampling.NEAREST)
        x -= int(cut.width * align)
        if edge:
            for dx in range(-size // 2 - 1, size // 2 + 2):
                for dy in range(-size // 2 - 1, size // 2 + 3):
                    self.image.paste(rgb(edge), (x + dx, y + dy), cut)
        if fade:
            for i in range(7):
                strip = cut.crop((0, i * size, cut.width, (i + 1) * size))
                self.image.paste(rgb(fade[min(i * len(fade) // 7, len(fade) - 1)]), (x, y + i * size), strip)
        else:
            self.image.paste(rgb(color), (x, y), cut)


def cat(d: Dots, x: int, y: int, blink: bool = False, tail: bool = True) -> None:
    """A ginger cat sitting up, 58 wide and 74 tall, seen from the front."""
    ink, fur, dark, pale = "#2a1420", "#f08a2c", "#b8501c", "#ffe2b0"
    for grow, coat in ((1, ink), (0, fur)):
        if tail:
            d.pen.line([(x + 47, y + 66), (x + 62, y + 64), (x + 68, y + 52), (x + 64, y + 40)], fill=rgb(coat), width=5 + grow * 2, joint="curve")
        d.oval(x + 5 - grow, y + 30 - grow, 48 + grow * 2, 44 + grow * 2, coat)
        d.oval(x + 6 - grow, y + 8 - grow, 46 + grow * 2, 36 + grow * 2, coat)
        d.shape([(x + 8 - grow, y + 22), (x + 9 - grow, y - 2 - grow), (x + 25 + grow, y + 10)], coat)
        d.shape([(x + 49 + grow, y + 22), (x + 48 + grow, y - 2 - grow), (x + 32 - grow, y + 10)], coat)
    d.shape([(x + 12, y + 14), (x + 12, y + 4), (x + 19, y + 10)], "#ff9a9a")
    d.shape([(x + 45, y + 14), (x + 45, y + 4), (x + 38, y + 10)], "#ff9a9a")
    for i in range(3):
        d.box(x + 24 + i * 4, y + 9, 2, 6 - abs(i - 1) * 2, dark)
        d.box(x + 6, y + 40 + i * 7, 7 - i, 3, dark)
        d.box(x + 45 + i, y + 40 + i * 7, 7 - i, 3, dark)
        d.box(x + 7, y + 22 + i * 4, 5 - i, 2, dark)
        d.box(x + 46 + i, y + 22 + i * 4, 5 - i, 2, dark)
    d.oval(x + 18, y + 44, 22, 28, pale)
    d.oval(x + 20, y + 27, 18, 13, pale)
    for ex in (x + 14, x + 34):
        if blink:
            d.box(ex, y + 24, 10, 2, ink)
        else:
            d.oval(ex, y + 18, 10, 11, ink)
            d.oval(ex + 1, y + 19, 8, 9, "#b8f04a")
            d.box(ex + 4, y + 19, 2, 9, ink)
            d.box(ex + 2, y + 20, 2, 2, "#ffffff")
    d.shape([(x + 26, y + 29), (x + 31, y + 29), (x + 28, y + 32)], "#e0506a")
    d.box(x + 28, y + 32, 1, 3, ink)
    d.box(x + 24, y + 35, 4, 1, ink)
    d.box(x + 29, y + 35, 4, 1, ink)
    for side in (0, 1):
        for i in range(3):
            d.pen.line([(x + (16 if side == 0 else 41), y + 32 + i * 2), (x + (3 if side == 0 else 54), y + 30 + i * 4)], fill=rgb("#fff6e0"))
    for fx in (x + 14, x + 31):
        d.oval(fx - 1, y + 64, 15, 11, ink)
        d.oval(fx, y + 65, 13, 9, pale)
        d.box(fx + 4, y + 70, 1, 3, ink)
        d.box(fx + 8, y + 70, 1, 3, ink)
    d.box(x + 14, y + 42, 30, 3, "#e0304a")
    d.oval(x + 26, y + 43, 6, 6, "#ffd83c")


def shelves(d: Dots, x: int, y: int, w: int, rows: int, tall: int = 18) -> None:
    """Shelves full of brands nobody has heard of."""
    tones = ("#e0304a", "#2f8fd0", "#3cb06a", "#ffc83c", "#8a5ad0", "#f0f0e0", "#ff7a3c")
    for row in range(rows):
        base = y + (row + 1) * tall
        d.box(x, base - tall, w, tall, "#241a3a")
        at = x + 1
        while at < x + w - 6:
            kind = int(d.rng.integers(0, 4))
            count = int(d.rng.integers(2, 5))
            tone, other = (tones[int(i)] for i in d.rng.choice(7, 2, replace=False))
            for _ in range(count):
                wide, high = ((5, 8), (7, 13), (4, 12), (6, 6))[kind]
                if at + wide >= x + w:
                    break
                d.box(at, base - high - 3, wide, high, tone)
                d.box(at, base - high - 3, 1, high, mix(tone, "#ffffff", 0.5))
                d.box(at + 1, base - high // 2 - 5, wide - 2, max(2, high // 3), other)
                if kind == 2:
                    d.box(at + 1, base - high - 5, 2, 2, "#f0f0e0")
                at += wide + 1
            at += 1
        d.box(x, base - 3, w, 3, "#a8683c")
        d.box(x, base - 3, w, 1, "#e0a060")


def bodega_cat(c: Canvas, kind: str) -> None:
    scan = 0.0
    if kind == "poster":
        d = Dots(200, 300, "#1a1230", c.rng)
        for i, tone in enumerate(("#120c28", "#1c1240", "#2c1a5a", "#4a2470", "#7a3080", "#b84a80", "#e87a70", "#ffb060")):
            d.box(0, i * 11, 200, 11, tone)
            if i:
                for px in range(0, 200, 2):
                    d.box(px + (i % 2), i * 11 - 1, 1, 1, tone)
                    d.box(px + 1 - (i % 2), i * 11 - 2, 1, 1, tone) if px % 4 == 0 else None
        x = 0
        while x < 200:
            w, h = int(c.rng.integers(12, 24)), int(c.rng.integers(4, 26))
            d.box(x, 88 - h, w, h, "#1c1036")
            for wy in range(88 - h + 3, 86, 5):
                for wx in range(x + 2, x + w - 2, 4):
                    if c.rng.random() < 0.3:
                        d.box(wx, wy, 2, 2, "#ffd070")
            x += w
        d.box(0, 88, 200, 212, "#3a2050")
        for by in range(88, 300, 6):
            for bx in range(-6 if by // 6 % 2 else 0, 200, 12):
                d.box(bx, by, 11, 5, "#8a3a3c" if c.rng.random() > 0.2 else "#a04a40")
        # An awning, a window and the shop inside it.
        for i in range(20):
            tone = "#ffd21f" if i % 2 else "#e0202c"
            d.box(i * 10, 92, 10, 22, tone)
            d.oval(i * 10, 108, 10, 11, tone)
        d.box(0, 90, 200, 3, "#fff4d6")
        d.box(26, 95, 148, 13, "#1a1230")
        d.words("DELI GROCERY OPEN 24", 100, 98, "#ffd21f")
        d.box(8, 122, 184, 132, "#c8ced8")
        d.box(11, 125, 178, 126, "#241a3a")
        shelves(d, 11, 125, 178, 5, 19)
        for gx in range(6):
            d.box(16 + gx * 32, 125, 18, 2, "#fffbe0")
        d.box(11, 221, 178, 30, "#7a4a2c")
        d.box(11, 219, 178, 4, "#e0a060")
        # Coffee, a register and the boss.
        d.box(24, 199, 14, 20, "#f0f0e0")
        d.box(24, 204, 14, 8, "#2f6fd0")
        d.box(28, 206, 6, 4, "#ffffff")
        for sx, sy in ((28, 194), (30, 190), (28, 186), (33, 193), (35, 189)):
            d.box(sx, sy, 1, 3, "#f0f0e0")
        d.box(144, 200, 34, 19, "#4a5570")
        d.box(148, 190, 24, 12, "#6a7898")
        d.box(150, 192, 20, 8, "#0c2a1c")
        d.box(153, 194, 14, 4, "#6bea7a")
        d.box(147, 206, 28, 9, "#c8ced8")
        for kx in range(6):
            d.box(149 + kx * 4, 208, 2, 2, "#e0304a")
            d.box(149 + kx * 4, 212, 2, 2, "#2a3040")
        cat(d, 70, 147)
        for px in range(125, 251):
            if (px - 125) < 100:
                for off in range(5):
                    spot = (11 + (px - 125) // 2 + off + 118, 250 - (px - 125))
                    old = d.image.getpixel(spot) if spot[0] < 189 else None
                    if old:
                        d.image.putpixel(spot, tuple(min(255, v + 26) for v in old))
        d.box(0, 262, 200, 38, "#1a1230")
        d.box(0, 262, 200, 2, "#ffd21f")
        d.words("NINE LIVES. ONE REGISTER.", 100, 268, "#ffd21f")
        d.words("(C) 1988 TIN ROBOT, INC.", 100, 282, "#c8a8e8")
        for text, y in (("BODEGA", 8), ("CAT", 49)):
            d.words(text, 100, y, "#ffffff", 5, 0.5, "#17102a", ("#fffbe0", "#fff0a0", "#ffd83c", "#ffb02c", "#ff8a3c", "#ff5a5a", "#ff3f98"))
        c.picture(d.image, 0, 0, 1000, 1500, True)
        scan = 5.0
    elif kind == "marquee":
        d = Dots(320, 80, "#e0202c", c.rng)
        for i in range(32):
            d.box(i * 10, 0, 10, 12, "#ffd21f" if i % 2 else "#e0202c")
            d.oval(i * 10, 7, 10, 10, "#ffd21f" if i % 2 else "#e0202c")
        d.box(0, 17, 320, 63, "#2a1650")
        shelves(d, 0, 18, 74, 3, 20)
        shelves(d, 246, 18, 74, 3, 20)
        d.box(0, 78, 320, 2, "#ffd21f")
        cat(d, -1, 5)
        cat(d, 262, 5, True)
        d.words("BODEGA CAT", 164, 36, "#ffffff", 3, 0.5, "#17102a", ("#fffbe0", "#fff0a0", "#ffd83c", "#ffb02c", "#ff8a3c", "#ff5a5a", "#ff3f98"))
        c.picture(d.image, 0, 0, 1600, 400, True)
        scan = 5.0
    else:
        # Asleep on the newspapers, or keeping an eye on you over the counter.
        wide, tall = (134, 150) if kind == "box" else (125, 100)
        d = Dots(wide, tall, "#1f8a8a", c.rng)
        for ty in range(0, tall, 8):
            for tx in range(0, wide, 8):
                d.box(tx, ty, 7, 7, "#2aa0a0" if (tx + ty) // 8 % 2 else "#1f8a8a")
        base = tall - 16
        if kind == "label":
            cat(d, wide // 2 - 30, 26, tail=False)
        d.box(0, base, wide, 16, "#7a4a2c")
        d.box(0, base, wide, 2, "#e0a060")
        for i in range(4 if kind == "box" else 0):
            off = int(c.rng.integers(-2, 3))
            d.box(wide // 2 - 42 + off, base - 5 - i * 5, 84, 5, "#f0ecd8")
            d.box(wide // 2 - 42 + off, base - 1 - i * 5, 84, 1, "#8a8478")
        if kind == "box":
            d.box(wide // 2 - 30, base - 14, 60, 2, "#5a5450")
            cat(d, wide // 2 - 30, base - 93, True)
        size = 2
        d.words("BODEGA CAT", wide // 2, 8 if kind == "box" else 3, "#ffffff", size, 0.5, "#17102a", ("#fffbe0", "#ffd83c", "#ff8a3c", "#ff3f98"))
        if kind == "box":
            for i, (zx, zy) in enumerate(((98, 52), (106, 42), (116, 30))):
                d.words("Z", zx, zy, "#fffbe0", 1 + i // 2, edge="#17102a")
        c.picture(d.image, 0, 0, c.w, c.h, True)
        scan = c.w / wide
    # The dark between a monitor's lines.
    c.ink(c.rect(*[(0, i * scan + scan * 0.8, c.w, scan * 0.2) for i in range(int(c.h / scan) + 1)]), "#000000", 0.16)


GAMES: dict[str, Game] = {
    "rooftop_kings": Game("ROOFTOP KINGS", "Tin Robot", "1986", rooftop_kings),
    "pretzel_panic": Game("PRETZEL PANIC", "Tin Robot", "1982", pretzel_panic),
    "laundromat": Game("LAUNDROMAT", "Tin Robot", "1989", laundromat),
    "bodega_cat": Game("BODEGA CAT", "Tin Robot", "1988", bodega_cat),
}
