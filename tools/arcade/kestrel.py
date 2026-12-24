"""Kestrel, 1984 to 1993: machines, muscle and speed. And one poster with no maker."""
from __future__ import annotations

import math

import numpy as np
from PIL import Image

from paint import Canvas, Linear, Mask, Point, Radial, arc, both, down, join, minus, mix, place, smooth, spread
from shared import Game, burst, kestrel, person, rays, skyline, windows

# High Iron: a workers' club poster, on the slant.

RED, BLACK, CREAM = "#cf2a1c", "#15120f", "#efe4c8"


def girder(c: Canvas, start: Point, end: Point, deep: float, color: str, dark: str) -> tuple[Mask, Point, Point]:
    """A riveted I-beam. Returns its mask, its direction and the way down across it."""
    long = math.dist(start, end)
    ux, uy = (end[0] - start[0]) / long, (end[1] - start[1]) / long
    nx, ny = -uy, ux
    def at(along: float, across: float) -> Point:
        return start[0] + ux * along + nx * across, start[1] + uy * along + ny * across
    whole = c.poly([at(0, 0), at(long, 0), at(long, deep), at(0, deep)])
    c.ink(whole, color)
    c.ink(c.poly([at(0, deep * 0.2), at(long, deep * 0.2), at(long, deep * 0.27), at(0, deep * 0.27)], [at(0, deep * 0.78), at(long, deep * 0.78), at(long, deep * 0.82), at(0, deep * 0.82)]), dark)
    rivets = [(*at(x, y * deep), deep * 0.032, deep * 0.032) for x in np.arange(deep * 0.3, long, deep * 0.36) for y in (0.1, 0.9)]
    c.ink(c.oval(*rivets), dark)
    return whole, (ux, uy), (nx, ny)


def hook(c: Canvas, x: float, y: float, k: float, color: str, top: float = -10.0) -> None:
    c.ink(c.line([(x, top), (x, y - 60 * k)], wide=4 * k), color)
    c.ink(join(c.rect((x - 17 * k, y - 62 * k, 34 * k, 40 * k), round_by=5 * k), c.line(smooth([(x, y - 24 * k), (x + 1 * k, y - 6 * k), (x + 20 * k, y + 10 * k), (x + 16 * k, y + 34 * k), (x - 8 * k, y + 40 * k), (x - 24 * k, y + 22 * k)], False), wide=11 * k)), color)


def hard_hat(c: Canvas, x: float, y: float, k: float, way: int = 1) -> Mask:
    return join(c.poly(arc(x, y, 8.4 * k, 8.6 * k, 180, 360, 16)), c.poly([(x - 9 * k, y - 1.2 * k), (x + 9 * k, y - 1.2 * k), (x + way * 14 * k, y + 1 * k), (x - way * 9 * k, y + 1.4 * k)]))


def high_iron(c: Canvas, kind: str) -> None:
    if kind == "poster":
        c.fill(CREAM)
        c.ink(c.poly([(0, 0), (1000, 0), (1000, 130), (0, 560)]), BLACK)
        c.ink(c.oval((660, 560, 330, 330)), RED)
        c.ink(both(c.halftone(c.slope((330, 890), (900, 260)) * 0.85, 11), c.oval((660, 560, 330, 330))), BLACK, 0.9)
        # Wedges of city pointing up from below.
        for x, w, top, tone in ((40, 150, 900, BLACK), (190, 110, 1010, RED), (300, 170, 850, BLACK), (560, 120, 980, BLACK), (680, 150, 890, RED), (830, 180, 960, BLACK)):
            tower = c.poly([(x, top + 40), (x + w, top), (x + w, 1500), (x, 1500)])
            c.ink(tower, tone)
            c.ink(both(tower, c.rect(*[(x + 16 + i * 26, top + 60 + j * 38, 12, 22) for i in range(int((w - 20) / 26)) for j in range(16)])), CREAM)
        turn = -23.27
        start, end = (-60.0, 1010.0), (1060.0, 528.0)
        whole, (ux, uy), (nx, ny) = girder(c, start, end, 178, RED, BLACK)
        c.ink(c.rim(whole, 8), CREAM)
        def on(along: float, across: float = 0.0) -> Point:
            return start[0] + ux * along + nx * across, start[1] + uy * along + ny * across
        for along, pose, tall, flip in ((112, "sit", 250, False), (268, "sit", 250, True), (505, "reach", 262, True), (800, "walk", 262, False), (1035, "point", 262, False)):
            x, y = on(along, -14 if pose == "sit" else 2)
            crew = person(c, x, y, tall, pose, flip, 1.12)
            k = tall / 100
            hx = x + (3 if pose != "walk" else 4) * (-1 if flip else 1) * k
            hy = y - (53 if pose == "sit" else 94) * k
            hat = hard_hat(c, hx, hy, k, -1 if flip else 1)
            c.ink(c.grown(join(crew, hat), 6), CREAM)
            c.ink(crew, BLACK)
            c.ink(hat, RED)
            c.ink(c.rim(hat, 3), BLACK, clip=hat)
        letters = c.words("HIGH IRON", "bold", 0, 0, 700, 118)
        cut = letters.crop(letters.getbbox()).rotate(-turn, Image.Resampling.BICUBIC, expand=True)
        mx, my = on(706, 89)
        c.ink(c.put(cut, mx - cut.width / 2 / c.s, my - cut.height / 2 / c.s), CREAM)
        hook(c, 130, 300, 2.0, CREAM)
        for i, (word, color) in enumerate((("FORTY STORIES UP.", CREAM), ("NO NET.  NO LUNCH.", RED))):
            c.ink(c.words(word, "bold", 262 + i * 14, 176 - i * 0 + i * 62 - 24, tall=40, turn=turn), color)
        c.ink(c.rect((0, 1404, 1000, 96)), CREAM)
        c.ink(c.rect((0, 1404, 1000, 8)), RED)
        c.ink(kestrel(c, 92, 1456, 34), RED)
        c.small("KESTREL ELECTRONICS CO.", 150, 1432, 27, BLACK, font="bold", track=0.08)
        c.small("© 1984 · ONE TO FOUR PLAYERS, ONE BEAM", 150, 1469, 15, BLACK)
        c.ink(c.words("1984", "bold", 950, 1432, tall=48, align=1.0), RED)
    elif kind == "marquee":
        c.fill(RED)
        c.ink(c.poly([(0, 0), (520, 0), (240, 400), (0, 400)], [(1600, 0), (1360, 0), (1080, 400), (1600, 400)]), BLACK)
        c.ink(c.oval((1390, 200, 150, 150)), CREAM)
        c.ink(both(c.halftone(c.slope((1240, 340), (1540, 60)) * 0.8, 9), c.oval((1390, 200, 150, 150))), RED)
        girder(c, (-20, 312), (1620, 312), 70, CREAM, BLACK)
        for x, pose, tall, flip in ((130, "sit", 225, False), (255, "sit", 225, True), (1385, "walk", 215, True)):
            y = 306 if pose == "sit" else 313
            crew = person(c, x, y, tall, pose, flip, 1.12)
            k = tall / 100
            hat = hard_hat(c, x + (3 if pose == "sit" else 4) * (-1 if flip else 1) * k, y - (53 if pose == "sit" else 94) * k, k, -1 if flip else 1)
            if pose == "sit":
                c.ink(c.grown(join(crew, hat), 4), CREAM)
            c.ink(crew, BLACK)
            c.ink(hat, RED)
        word = c.words("HIGH IRON", "bold", 440, 64, 720, 210)
        c.ink(c.deep(word, 8, 8), BLACK)
        c.ink(word, CREAM)
    else:
        w, h = c.w, c.h
        c.fill(CREAM)
        c.ink(c.poly([(0, h * 0.36), (w, h * 0.27), (w, 0), (0, 0)]), RED)
        # The last one off the beam, with the city behind.
        vx, vy = w * 0.5, h * 0.62
        sun = c.oval((vx, h * 0.6, w * 0.37, w * 0.37))
        c.ink(sun, RED)
        c.ink(both(c.halftone(c.slope((0, h * 0.25), (0, h)) * 0.8, w * 0.02), sun), BLACK)
        for start, end in ((-w * 0.05, w * 0.36), (w * 0.64, w * 1.05)):
            roofs, houses = skyline(c, h, h * 0.18, h * 0.5, (w * 0.1, w * 0.17), start, end)
            c.ink(c.grown(roofs, w * 0.008), CREAM)
            c.ink(roofs, BLACK)
            c.ink(windows(c, houses, (w * 0.032, w * 0.05), 0.75), CREAM)
        c.ink(c.poly([(vx - w * 0.045, vy), (vx + w * 0.045, vy), (vx + w * 0.29, h), (vx - w * 0.29, h)]), CREAM)
        c.ink(c.poly([(vx - w * 0.02, vy), (vx + w * 0.02, vy), (vx + w * 0.25, h), (vx - w * 0.25, h)]), RED)
        c.ink(c.line([(vx - w * 0.013, vy), (vx - w * 0.17, h)], [(vx + w * 0.013, vy), (vx + w * 0.17, h)], wide=w * 0.008), BLACK)
        tall = h * 0.52
        crew = person(c, vx, h * 0.87, tall, "arms_up", heavy=1.1)
        hat = hard_hat(c, vx, h * 0.87 - tall * 0.94, tall / 100)
        c.ink(c.grown(join(crew, hat), w * 0.012), CREAM)
        c.ink(crew, BLACK)
        c.ink(hat, RED)
        word = c.words("HIGH IRON", "bold", w * 0.5, h * 0.05, w * 0.86, h * 0.17, align=0.5, turn=-4)
        c.ink(c.deep(word, w * 0.012, w * 0.012), BLACK)
        c.ink(word, CREAM)


# Taxi to Mars: airbrush on black.

def mars(c: Canvas, x: float, y: float, r: float) -> None:
    c.glow(c.oval((x, y, r * 1.02, r * 1.02)), "#ff7a3c", r * 0.09, 0.7)
    ball = c.oval((x, y, r, r))
    c.ink(ball, Radial((x - r * 0.42, y - r * 0.4), r * 1.75, spread(("#ffd9a0", "#f08a4a", "#c2482a", "#6a1c22", "#1a0818"))))
    land = np.clip((c.clouds(r * 0.75, 5) - 0.52) * 4, 0, 1)
    c.ink(both(c.tone(land), ball), "#6a2018", 0.5, "multiply")
    c.ink(both(c.tone(np.clip((c.clouds(r * 0.3, 4) - 0.6) * 4, 0, 1)), ball), "#ffc890", 0.28)
    c.ink(c.oval((x - r * 0.12, y - r * 0.93, r * 0.26, r * 0.055)), "#fff6ec", 0.9, blur=r * 0.012, clip=ball)
    shade = minus(ball, c.oval((x - r * 0.3, y - r * 0.26, r * 1.08, r * 1.08)))
    c.ink(shade, "#05030f", 0.85, blur=r * 0.1, clip=ball)


def space(c: Canvas, seed_stars: int = 320) -> None:
    c.fill(down(0, c.h, "#03020c", "#0a0824", "#241248", "#5a1f5e"))
    c.ink(c.tone(np.clip(c.clouds(c.w * 0.4, 5) * 1.4 - 0.75, 0, 1)), "#7a3a9a", 0.5, "screen")
    c.ink(c.tone(np.clip(c.clouds(c.w * 0.3, 5) * 1.4 - 0.8, 0, 1)), "#1f6ab0", 0.5, "screen")
    c.ink(c.oval(*[(float(c.rng.uniform(0, c.w)), float(c.rng.uniform(0, c.h)), r, r) for r in c.rng.uniform(0.5, 1.9, seed_stars)]), "#ffffff", 0.9)


def cab(c: Canvas, x: float, y: float, k: float, turn: float, flip: bool = False) -> None:
    """A checkered cab with fins and a rocket. About 200 long at k = 1, facing right."""
    def at(points: list[Point]) -> list[Point]:
        return place(points, x, y, k, turn, flip)
    def spot(px: float, py: float) -> Point:
        return at([(px, py)])[0]
    # Exhaust first.
    tail, far = spot(-104, 6), spot(-330, 6)
    for wide, tone, blur in ((26, "#ff4a1c", 9), (16, "#ffb03c", 5), (8, "#ffffff", 2)):
        c.ink(c.poly(at([(-100, 6 - wide), (-100, 6 + wide), (-200 - wide * 5, 6)])), Linear(tail, far, [(0, tone), (1, "#000000")]), 1, "screen", blur * k)
    body = c.poly(at(smooth([(-104, -4), (-100, -22), (-60, -29), (-44, -31), (-24, -58), (-8, -63), (28, -62), (44, -54), (62, -29), (92, -22), (106, -8), (107, 12), (98, 22), (-96, 22), (-105, 12)], steps=8)))
    up, low = spot(0, -62), spot(0, 24)
    c.ink(c.grown(body, 1.4 * k), "#1a0a08")
    c.ink(body, Linear(up, low, [(0, "#fff6b0"), (0.18, "#ffd83c"), (0.42, "#ffb818"), (0.5, "#fff0a0"), (0.56, "#f0a010"), (0.85, "#a85a08"), (1, "#5a2404")]))
    fin = c.poly(at([(-60, -27), (-128, -66), (-112, -24), (-106, -8), (-70, -14)]))
    c.ink(c.grown(fin, 1.4 * k), "#1a0a08")
    c.ink(fin, Linear(spot(-120, -66), spot(-80, -6), spread(("#fff6b0", "#ffc21c", "#c2700a"))))
    c.ink(c.line(at([(-126, -64), (-62, -25)]), wide=1.6 * k), "#ffffff", 0.9)
    glass = c.poly(at([(-37, -31), (-20, -54), (4, -57), (4, -31)]), at([(9, -31), (9, -57), (28, -56), (39, -50), (52, -31)]))
    c.ink(c.grown(glass, 1.5 * k), "#e8ecf8")
    c.ink(glass, Linear(spot(0, -58), spot(0, -30), spread(("#0a1030", "#24408a", "#8ad0ff"))))
    driver = join(c.oval((*spot(24, -40), 6 * k, 7 * k)), c.poly(at([(13, -31), (16, -36), (32, -36), (35, -31)])), c.poly(at([(16, -44), (30, -44), (37, -42), (30, -48), (18, -49)])))
    c.ink(both(driver, glass), "#080510")
    c.ink(both(c.poly(at([(-32, -30), (-14, -60), (-8, -60), (-26, -30)]), at([(20, -30), (36, -60), (40, -60), (26, -30)])), glass), "#ffffff", 0.35)
    checks = [at([(-98 + i * 8, -14 + j * 6), (-90 + i * 8, -14 + j * 6), (-90 + i * 8, -8 + j * 6), (-98 + i * 8, -8 + j * 6)]) for i in range(24) for j in range(2) if (i + j) % 2]
    c.ink(both(c.poly(at([(-98, -14), (96, -14), (96, -2), (-98, -2)])), body), "#fff6dc")
    c.ink(both(c.poly(*checks), body), "#14101c")
    c.ink(c.line(at([(6, -30), (6, 20)]), at([(-40, -30), (-42, 20)]), at([(56, -28), (58, 20)]), wide=0.9 * k), "#5a2404", 0.8)
    c.ink(c.line(at([(-104, 15), (104, 15)]), wide=5 * k), Linear(spot(0, 12), spot(0, 18), spread(("#ffffff", "#6a7a9a", "#e8f0ff"))))
    sign = c.poly(at([(-12, -63), (-9, -76), (27, -76), (30, -62)]))
    c.glow(sign, "#ffd070", 7 * k)
    c.ink(c.grown(sign, 1.2 * k), "#1a0a08")
    c.ink(sign, "#fff8d8")
    label = c.words("TAXI", "bold", 0, 0, tall=8.6 * k)
    label = label.crop(label.getbbox()).rotate(-turn, Image.Resampling.BICUBIC, expand=True)
    sx, sy = spot(9, -69.5)
    c.ink(c.put(label, sx - label.width / 2 / c.s, sy - label.height / 2 / c.s), "#14101c")
    for px in (-64, 68):
        c.ink(c.oval((*spot(px, 20), 20 * k, 20 * k)), "#0a0810")
        c.ink(c.oval((*spot(px, 20), 12 * k, 12 * k)), Linear(spot(px, 8), spot(px, 32), spread(("#ffffff", "#5a6a9a", "#1a1a30", "#c8d8ff"))))
        c.ink(c.oval((*spot(px, 20), 4 * k, 4 * k)), "#ffd83c")
    lamp = c.oval((*spot(101, -7), 5 * k, 7 * k))
    beam = c.poly(at([(104, -10), (104, -4), (250, 30), (250, -44)]))
    c.ink(beam, Linear(spot(104, -7), spot(250, -7), [(0, "#fff0b0"), (1, "#000000")]), 0.6, "screen", 3 * k)
    c.glow(lamp, "#fff0b0", 8 * k)
    c.ink(lamp, "#ffffff")
    nozzle = c.poly(at([(-102, -8), (-116, -14), (-116, 26), (-102, 20)]))
    c.ink(nozzle, Linear(spot(0, -14), spot(0, 26), spread(("#ffffff", "#5a6480", "#20243a", "#aab8d8"))))


def mars_title(c: Canvas, x: float, y: float, w: float, h: float, one_line: bool = False) -> None:
    if one_line:
        words = [(c.words("TAXI TO MARS", "round", x, y, w, h, lean=0.22), y, y + h)]
    else:
        words = [(c.words("TAXI TO", "round", x + w * 0.03, y, w * 0.72, h * 0.4, lean=0.22), y, y + h * 0.4), (c.words("MARS", "round", x, y + h * 0.45, w, h * 0.55, lean=0.22), y + h * 0.45, y + h)]
    whole = join(*[word[0] for word in words])
    c.glow(c.grown(whole, h * 0.03), "#ff3c8a", h * 0.05, 0.8)
    c.ink(c.deep(c.grown(whole, h * 0.025), h * 0.0, h * 0.045), "#0a0420")
    c.ink(c.grown(whole, h * 0.018), "#ffb8e0")
    c.ink(c.grown(whole, h * 0.009), "#1a0a3a")
    for word, top, bottom in words:
        c.chrome(word, top, bottom)


def taxi_to_mars(c: Canvas, kind: str) -> None:
    if kind == "poster":
        space(c)
        mars(c, 730, 372, 250)
        c.ink(c.oval((330, 150, 17, 15), (180, 270, 9, 8)), Linear((315, 140), (345, 165), spread(("#ffe8d0", "#8a5a4a"))))
        # The city shrinking away under the clouds.
        earth = c.oval((500, 2300, 1220, 1220))
        c.glow(c.oval((500, 2300, 1226, 1226)), "#5ab8ff", 26)
        c.ink(earth, down(1080, 1500, "#7ad0ff", "#1c5ab0", "#0a1a4a", "#060a20"))
        c.ink(both(c.tone(np.clip(c.clouds(170, 5) * 2 - 1.15, 0, 1)), earth), "#ffffff", 0.35, blur=2)
        spots: list[tuple[float, float, float, float]] = []
        for _ in range(900):
            a, far = float(c.rng.normal(0.0, 0.11)), abs(float(c.rng.normal(0, 0.055)))
            r = 1205 * (1 - far)
            sx, sy = 340 + r * math.sin(a) * 0.5, 2300 - r * math.cos(a) + 12
            size = float(c.rng.uniform(0.8, 2.4))
            spots.append((sx, sy, size, size * 0.7))
        c.glow(both(c.oval(*spots), earth), "#ffb040", 6)
        c.ink(both(c.oval(*spots), earth), "#fff0c0")
        trail = smooth([(250, 1180), (180, 1050), (230, 930), (330, 860)], False)
        c.ink(c.line(trail, wide=26), "#ffd0a0", 0.4, "screen", 14)
        c.ink(c.line(trail, wide=8), "#ffffff", 0.55, "screen", 4)
        cab(c, 540, 770, 2.6, -24)
        mars_title(c, 90, 1010, 800, 310)
        for sx, sy, size in ((818, 1165, 60), (180, 1012, 36), (150, 420, 26)):
            c.sparkle(sx, sy, size)
        c.small("35 MILLION MILES.  THE METER IS RUNNING.", 500, 60, 27, "#ffe0f0", 0.5, "sign", 0.12)
        c.ink(kestrel(c, 100, 1424, 32), "#ffffff")
        c.small("KESTREL", 152, 1405, 32, "#ffffff", font="round", track=0.12)
        c.small("© 1987 KESTREL ELECTRONICS CO. · SIT-DOWN CABINET WITH HORN · TIPS NOT INCLUDED", 940, 1454, 14, "#b8c8f0", 1.0)
    elif kind == "marquee":
        space(c, 200)
        mars(c, 1400, 215, 150)
        cab(c, 245, 235, 1.02, -14)
        mars_title(c, 390, 105, 800, 180, True)
        c.sparkle(1130, 116, 40)
    else:
        w, h = c.w, c.h
        # Curbside on Mars, with a sign and a long wait.
        c.fill(down(0, h * 0.7, "#3a1230", "#a83a3c", "#ffb070"))
        c.ink(c.oval((w * 0.8, h * 0.36, w * 0.035, w * 0.035)), "#d8f0ff")
        far = c.poly([(0, h * 0.62), *[(w * i / 12, h * (0.6 - 0.1 * float(c.rng.random()) * (1 if i % 2 else 0.2))) for i in range(13)], (w, h), (0, h)])
        c.ink(far, "#7a2430")
        ground = c.rect((0, h * 0.66, w, h * 0.4))
        c.ink(ground, down(h * 0.66, h, "#e0703c", "#8a2c20"))
        c.ink(both(c.tone(np.clip(c.clouds(w * 0.1, 4) * 2 - 1, 0, 1)), ground), "#5a1a18", 0.5)
        for px, py, rx in ((0.2, 0.92, 0.12), (0.85, 0.9, 0.09), (0.62, 0.97, 0.07)):
            c.ink(c.oval((w * px, h * py, w * rx, w * rx * 0.25)), "#5a1a18")
            c.ink(c.oval((w * px, h * py + w * rx * 0.05, w * rx * 0.94, w * rx * 0.2)), "#a83c28")
        c.ink(c.oval((w * 0.6, h * 0.806, w * 0.34, h * 0.022)), "#2a0a10", 0.7, blur=w * 0.012)
        cab(c, w * 0.6, h * 0.735, min(w, h * 1.3) * 0.0031, 0)
        c.ink(c.rect((w * 0.1, h * 0.46, w * 0.012, h * 0.36)), "#c8d0e0")
        c.ink(c.rect((w * 0.035, h * 0.42, w * 0.145, h * 0.115), round_by=w * 0.01), "#f4f1e4")
        c.ink(c.rect((w * 0.042, h * 0.426, w * 0.131, h * 0.103), round_by=w * 0.008), "#1f7a4a")
        c.ink(c.words("CAB", "bold", w * 0.108, h * 0.437, tall=h * 0.034, align=0.5), "#ffffff")
        c.ink(c.words("STAND", "bold", w * 0.108, h * 0.483, tall=h * 0.034, align=0.5), "#ffffff")
        mars_title(c, w * 0.07, h * 0.06, w * 0.84, h * (0.28 if kind == "box" else 0.3))


# Snow Day: a Saturday morning cartoon.

LINE = "#1a2350"


def solid(c: Canvas, mask: Mask, color: str, line: float, shade: tuple[float, float] | None = None, tone: str | None = None) -> None:
    """A flat shape with a heavy outline and one hard shadow."""
    c.ink(c.grown(mask, line), LINE)
    c.ink(mask, color)
    if shade:
        c.ink(minus(mask, c.slid(mask, *shade)), tone or mix(color, LINE, 0.35))


def sledder(c: Canvas, x: float, y: float, k: float, line: float) -> None:
    """A child on a cafeteria tray, coming straight at you. About 100 across at k = 1."""
    def at(points: list[Point]) -> list[Point]:
        return place(points, x, y, k)
    tray = c.poly(at(smooth([(-52, 40), (-44, 24), (0, 18), (44, 24), (52, 40), (40, 58), (0, 64), (-40, 58)])))
    solid(c, tray, "#ff5a3c", line, (0, -9 * k), "#b82a2a")
    scarf = c.poly(at(smooth([(8, -22), (34, -30), (60, -52), (84, -48), (76, -36), (88, -28), (62, -26), (38, -12), (14, -8)])))
    solid(c, scarf, "#ffd21f", line)
    c.ink(both(scarf, c.line(*[at([(26 + i * 15, -60), (34 + i * 15, 0)]) for i in range(5)], wide=5 * k)), "#ff5a3c")
    for side in (-1, 1):
        leg = c.taper((at([(side * 12, 18)])[0], at([(side * 33, 30)])[0], 13 * k, 12 * k))
        solid(c, leg, "#2f6ae0", line)
        boot = c.poly(at(smooth([(side * 24, 28), (side * 34, 16), (side * 50, 22), (side * 54, 44), (side * 40, 56), (side * 26, 48)])))
        solid(c, boot, "#7a3fd0", line, (side * 4 * k, -5 * k))
        c.ink(c.line(at([(side * 28, 44), (side * 50, 38)]), at([(side * 27, 37), (side * 49, 30)]), wide=2.4 * k), LINE)
    coat = c.poly(at(smooth([(-29, -14), (0, -22), (29, -14), (36, 10), (28, 28), (0, 34), (-28, 28), (-36, 10)])))
    solid(c, coat, "#ff8a1f", line, (-9 * k, -5 * k), "#d0500f")
    c.ink(both(coat, c.line(at(smooth([(-40, 2), (0, 9), (40, 2)], False)), at(smooth([(-40, 18), (0, 25), (40, 18)], False)), at([(0, -20), (0, 34)]), wide=2.6 * k)), LINE)
    for side, hand in ((-1, (-50, 34)), (1, (46, -44))):
        elbow = (side * 44, 12) if side < 0 else (46, -14)
        arm = c.taper((at([(side * 26, -6)])[0], at([elbow])[0], 11 * k, 10.5 * k), (at([elbow])[0], at([hand])[0], 10.5 * k, 9 * k))
        solid(c, arm, "#ff8a1f", line)
        solid(c, c.oval((*at([hand])[0], 11 * k, 11 * k)), "#2fc0a0", line)
    solid(c, c.oval((*at([(0, -46)])[0], 26 * k, 25 * k)), "#f0b48a", line)
    hat = c.poly(at(smooth([(-28, -52), (-27, -72), (-12, -86), (12, -86), (27, -72), (28, -52), (0, -58)])))
    solid(c, hat, "#2fc0a0", line, (-7 * k, 2 * k))
    brim = c.poly(at(smooth([(-31, -48), (-29, -60), (0, -66), (29, -60), (31, -48), (0, -55)])))
    solid(c, brim, "#ffffff", line)
    solid(c, c.oval((*at([(2, -92)])[0], 10 * k, 10 * k)), "#ffffff", line)
    goggles = c.rect((x - 23 * k, y - 54 * k, 46 * k, 17 * k), round_by=8 * k)
    solid(c, goggles, "#5ad0ff", line)
    c.ink(both(goggles, c.poly(at([(-16, -36), (-6, -56), (2, -56), (-8, -36)]), at([(8, -36), (18, -56), (21, -56), (11, -36)]))), "#ffffff")
    grin = c.poly(at(smooth([(-13, -34), (0, -31), (14, -35), (9, -25), (0, -22), (-8, -25)])))
    c.ink(c.grown(grin, line * 0.5), LINE)
    c.ink(grin, "#ffffff")
    c.ink(c.oval((*at([(0, -36)])[0], 3.4 * k, 2.6 * k)), "#e0805a")


def brownstones(c: Canvas, vx: float, vy: float, k: float) -> None:
    """A row of stoops on each side, running to a point and capped with snow."""
    for side in (-1, 1):
        z = 7.0
        i = 0
        while z > 0.42:
            near = max(z * 0.72, 0.4)
            tones = ("#c8604a", "#a84a5a", "#d88a4a", "#8a5a9a")
            tone = mix(tones[(i + (side > 0)) % 4], "#a8d8f8", min(0.7, z * 0.1))
            def at(px: float, py: float, pz: float, side: int = side) -> Point:
                return vx + side * px * k / pz, vy + (0.35 - py) * k / pz
            tall = 1.5 + 0.25 * ((i * 7) % 3)
            wall = c.poly([at(1, 0, near), at(1, tall, near), at(1, tall, z), at(1, 0, z)])
            line = max(1.5, 3.4 / near)
            solid(c, wall, tone, line)
            gap = z - near
            panes = [[at(1, 0.32 + r * 0.36, near + gap * (0.1 + a * 0.32)), at(1, 0.55 + r * 0.36, near + gap * (0.1 + a * 0.32)), at(1, 0.55 + r * 0.36, near + gap * (0.28 + a * 0.32)), at(1, 0.32 + r * 0.36, near + gap * (0.28 + a * 0.32))] for r in range(3) for a in range(3)]
            c.ink(c.grown(c.poly(*panes), line * 0.6), LINE)
            c.ink(c.poly(*panes), "#ffe08a" if i % 2 else "#bfeaff")
            sills = [[(p[0][0], p[0][1]), (p[3][0], p[3][1]), (p[3][0], p[3][1] - 6 / near), (p[0][0], p[0][1] - 9 / near)] for p in panes]
            c.ink(c.poly(*sills), "#ffffff")
            cap = c.poly([at(0.94, tall, near), at(0.94, tall + 0.11, near), at(0.94, tall + 0.11, z), at(0.94, tall, z)])
            solid(c, cap, "#ffffff", line)
            z = near
            i += 1


def snow_title(c: Canvas, x: float, y: float, w: float, h: float, one_line: bool = False) -> None:
    if one_line:
        words = [(c.words("SNOW DAY", "round", x, y, w, h), y, y + h, h)]
    else:
        words = [(c.words("SNOW", "round", x, y, w, h * 0.5, turn=-4), y, y + h * 0.5, h * 0.5), (c.words("DAY", "round", x + w * 0.17, y + h * 0.5, w * 0.66, h * 0.5, turn=-4), y + h * 0.5, y + h, h * 0.5)]
    whole = join(*[word[0] for word in words])
    s = words[0][3]
    c.ink(c.deep(c.grown(whole, s * 0.07), 0, s * 0.11), LINE)
    c.ink(c.grown(whole, s * 0.035), "#ffffff")
    for word, top, bottom, tall in words:
        c.ink(word, down(top, bottom, "#8ff0ff", "#2f9af0", "#1c4ac8"))
        c.ink(minus(word, c.slid(word, tall * 0.02, tall * 0.02)), "#e8fcff", 0.9)
        # Snow lying along the tops, with a few drips.
        ledge = minus(word, c.slid(word, 0, tall * 0.13))
        lumps = c.oval(*[(float(px), top + tall * 0.1 + float(c.rng.uniform(-0.02, 0.06)) * tall, tall * 0.075, tall * 0.11) for px in np.arange(x, x + w, tall * 0.115)])
        snow = join(ledge, both(lumps, word))
        c.ink(c.slid(snow, 0, tall * 0.025), "#1c4ac8", 0.7, clip=word)
        c.ink(join(snow, both(c.grown(snow, s * 0.035), c.grown(whole, s * 0.035))), "#ffffff")


def snow_day(c: Canvas, kind: str) -> None:
    def flakes(count: int, low: float, high: float) -> None:
        c.ink(c.oval(*[(float(c.rng.uniform(0, c.w)), float(c.rng.uniform(0, c.h)), r, r) for r in c.rng.uniform(low, high, count)]), "#ffffff", 0.95)
    if kind == "poster":
        c.fill(down(0, 800, "#1f8af0", "#6ac8ff", "#d8f4ff"))
        c.ink(c.poly(*rays(500, 700, 1300, 20)), "#ffffff", 0.16)
        roofs, _ = skyline(c, 720, 60, 260, (40, 70), 330, 670)
        c.ink(roofs, "#a8d4f4")
        c.ink(c.poly([(0, 700), (1000, 700), (1000, 1500), (0, 1500)]), "#eaf6ff")
        brownstones(c, 500, 700, 470)
        hill = c.poly([(400, 720), (600, 720), (1160, 1500), (-160, 1500)])
        c.ink(hill, down(720, 1500, "#ffffff", "#e8f6ff", "#b8dcf8"))
        tracks = [[(500 + side * 10, 740), (500 + side * 26 - 30, 850), (500 + side * 60 + 30, 980), (500 + side * 105, 1140)] for side in (-1, 1)]
        c.ink(c.line(*[smooth(t, False) for t in tracks], wide=9), "#8abce8")
        c.ink(c.poly(burst(490, 1080, 300, 410, 15, 0.1, 0.62)), "#ffffff")
        c.ink(c.poly(burst(490, 1080, 250, 330, 15, 0.2, 0.62)), "#bfe4ff")
        sledder(c, 480, 1080, 3.5, 9)
        for bx, by, r in ((150, 1210, 74), (850, 1230, 88), (260, 1290, 50), (735, 1300, 58), (905, 1090, 34), (90, 1080, 28)):
            ball = c.oval((bx, by, r, r * 0.94))
            solid(c, ball, "#ffffff", 7, (-r * 0.2, -r * 0.24), "#a8d0f4")
        flakes(110, 2, 8)
        snow_title(c, 80, 96, 840, 440)
        c.ink(c.rect((0, 1372, 1000, 128)), "#ff5a3c")
        c.ink(c.rect((0, 1364, 1000, 9)), LINE)
        c.ink(c.words("SCHOOL IS CLOSED.  THE STREET IS NOT.", "round", 60, 1392, 780), "#ffffff")
        c.small("© 1991 KESTREL ELECTRONICS CO. · FOUR PLAYERS · THROW, SLIDE, HIDE", 60, 1452, 17, "#ffe8d8")
        c.ink(kestrel(c, 912, 1432, 42), "#ffffff")
    elif kind == "marquee":
        c.fill(down(0, 400, "#1f8af0", "#8ad8ff"))
        c.ink(c.poly(*rays(800, 440, 1200, 26)), "#ffffff", 0.2)
        c.ink(c.blob([(-80, 340), (200, 300), (520, 350), (900, 318), (1250, 350), (1500, 300), (1700, 340), (1700, 520), (-80, 520)]), "#ffffff")
        sledder(c, 205, 232, 1.62, 6)
        for bx, by, r in ((1330, 300, 74), (1465, 290, 84), (1398, 172, 78)):
            solid(c, c.oval((bx, by, r, r * 0.94)), "#ffffff", 6, (-r * 0.2, -r * 0.24), "#a8d0f4")
        flakes(60, 2, 7)
        snow_title(c, 400, 82, 830, 210, True)
    else:
        w, h = c.w, c.h
        c.fill(down(0, h, "#7a3fd0", "#ff7ab0", "#ffd0a0"))
        # Behind a snow fort at sunset: a flag, a pile of ammunition, a hat.
        roofs, houses = skyline(c, h * 0.66, h * 0.05, h * 0.2, (w * 0.08, w * 0.16))
        c.ink(roofs, "#5a2f9a")
        c.ink(windows(c, houses, (w * 0.028, w * 0.035), 0.3), "#ffe08a")
        ln = w * 0.01
        c.ink(c.line([(w * 0.74, h * 0.3), (w * 0.74, h * 0.7)], wide=w * 0.026), LINE)
        solid(c, c.poly([(w * 0.752, h * 0.31), (w * 0.95, h * 0.355), (w * 0.752, h * 0.415)]), "#ff5a3c", ln)
        sledder(c, w * 0.34, h * 0.68, min(w, h * 0.95) * 0.0042, ln)
        blocks = [(w * (0.02 + i * 0.245 + (r % 2) * -0.12), h * (0.74 + r * 0.1), w * 0.24, h * 0.1) for r in range(3) for i in range(5)]
        blocks += [(w * (0.02 + i * 0.49), h * 0.655, w * 0.24, h * 0.09) for i in range(2)]
        for x, y, bw, bh in blocks:
            solid(c, c.rect((x, y, bw, bh), round_by=w * 0.025), "#eef8ff", ln * 0.7, (-w * 0.015, -w * 0.02), "#9ac4f0")
        c.ink(c.oval(*[(float(c.rng.uniform(0, w)), float(c.rng.uniform(0, h * 0.7)), r, r) for r in c.rng.uniform(w * 0.003, w * 0.01, 60)]), "#ffffff")
        snow_title(c, w * 0.07, h * 0.055, w * 0.86, h * (0.18 if kind == "box" else 0.22), True)


# Vending Zero: 1993, rendered, angry.

def bevel(c: Canvas, points: list[Point], light: str, mid: str, dark: str, edge: float) -> Mask:
    """A metal plate with a lit upper edge."""
    mask = c.poly(points)
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    c.ink(c.grown(mask, edge * 0.5), "#04060a")
    c.ink(mask, Linear((min(xs), min(ys)), (max(xs), max(ys)), spread((light, mid, dark, mid, dark))))
    c.ink(minus(mask, c.slid(mask, edge * 0.7, edge)), "#ffffff", 0.75)
    c.ink(minus(mask, c.slid(mask, -edge * 0.7, -edge)), "#000000", 0.5)
    return mask


def vendor(c: Canvas, x: float, y: float, k: float, hue: str, glow: str, flip: bool = False, name: str = "FIZZ") -> None:
    """A fighting vending machine, about 220 wide and 260 tall at k = 1. `y` is the floor."""
    def at(points: list[Point]) -> list[Point]:
        return place(points, x, y, k, 0, flip)
    dark, pale = mix(hue, "#04060a", 0.7), mix(hue, "#ffffff", 0.55)
    e = 2.2 * k
    for side in (-1, 1):
        bevel(c, at([(side * 14, -84), (side * 50, -84), (side * 56, -44), (side * 20, -44)]), "#9aa4b8", "#4a5468", "#141a26", e)
        bevel(c, at([(side * 16, -46), (side * 62, -46), (side * 70, -14), (side * 14, -14)]), pale, hue, dark, e)
        bevel(c, at([(side * 8, -16), (side * 76, -16), (side * 86, 0), (side * 4, 0)]), "#9aa4b8", "#3a4458", "#0c1018", e)
    # The far arm hangs back, the near one is a fist in your face.
    bevel(c, at([(-66, -204), (-104, -190), (-112, -136), (-84, -128), (-62, -160)]), "#9aa4b8", "#4a5468", "#141a26", e)
    bevel(c, at([(-110, -146), (-84, -134), (-74, -92), (-106, -84), (-122, -108)]), pale, hue, dark, e)
    bevel(c, at([(-126, -104), (-100, -112), (-80, -92), (-84, -62), (-112, -56), (-130, -74)]), "#c8d0e0", "#5a6478", "#141a26", e)
    body = bevel(c, at([(-70, -222), (66, -222), (76, -90), (-62, -84)]), pale, hue, dark, e)
    c.ink(c.poly(at([(-70, -222), (-54, -240), (58, -240), (66, -222)])), mix(hue, "#ffffff", 0.2))
    window = c.poly(at([(-58, -192), (30, -192), (34, -104), (-52, -100)]))
    c.ink(c.grown(window, e), "#04060a")
    c.ink(window, down(y - 192 * k, y - 100 * k, mix(glow, "#ffffff", 0.4), mix(glow, "#04060a", 0.35)))
    c.glow(window, glow, 14 * k, 0.6)
    tones = ("#ff3c5a", "#ffd21f", "#3cc0ff", "#ffffff", "#ff8a1f")
    for row in range(4):
        base = -172 + row * 23
        for i in range(6):
            left = -54 + i * 14.2 + row * 1.2
            can = c.poly(at([(left, base - 17), (left + 10, base - 17), (left + 10.6, base), (left + 0.6, base)]))
            tone = tones[(i // 2 + row) % 5]
            c.ink(can, Linear(at([(left, 0)])[0], at([(left + 10.6, 0)])[0], spread((mix(tone, "#000000", 0.4), mix(tone, "#ffffff", 0.6), tone, mix(tone, "#000000", 0.55)))))
        c.ink(c.line(at([(-58 + row, base + 2), (31 + row, base + 2)]), wide=1.8 * k), "#0a0e16")
    c.ink(both(c.poly(at([(-60, -110), (-10, -196), (6, -196), (-40, -96)])), window), "#ffffff", 0.22)
    # A coin slot and a keypad for a heart, and a slot for a mouth.
    c.ink(c.poly(at([(38, -190), (62, -190), (68, -108), (44, -108)])), "#0c1018")
    c.ink(c.rect(*[(*at([(43 + i * 6.4 + r * 0.6 + (4 if flip else 0), -164 + r * 9)])[0], 4 * k, 5.4 * k) for i in range(3) for r in range(4)]), glow)
    c.ink(c.line(at([(46, -181), (58, -181)]), wide=2.6 * k), "#ffffff")
    # The head is the lit sign on top, with one long eye.
    head = c.poly(at([(-44, -238), (-50, -276), (-30, -288), (40, -288), (54, -272), (48, -238)]))
    c.ink(c.grown(head, e), "#04060a")
    c.ink(head, down(y - 288 * k, y - 238 * k, pale, hue, dark))
    visor = c.poly(at([(-46, -272), (50, -268), (46, -250), (6, -256), (-42, -254)]))
    c.ink(visor, "#04060a")
    eye = c.poly(at([(-34, -266), (2, -260), (0, -255), (-32, -259)]), at([(12, -260), (44, -263), (42, -256), (13, -255)]))
    c.glow(eye, glow, 9 * k)
    c.ink(eye, "#ffffff")
    c.ink(c.line(at([(40, -288), (54, -318)]), at([(-34, -288), (-46, -312)]), wide=2.4 * k), "#9aa4b8")
    c.glow(c.oval((*at([(54, -318)])[0], 3 * k, 3 * k)), glow, 5 * k)
    label = c.words(name, "bold", 0, 0, tall=11 * k)
    lx, ly = at([(-12, -207)])[0]
    c.ink(c.put(label.crop(label.getbbox()), lx - 22 * k, ly - 6 * k), "#ffffff")
    c.ink(both(c.poly(at([(-56, -96), (-36, -98), (52, -96), (70, -94), (68, -88), (-54, -84)])), body), "#04060a", 0.7)
    # The near arm.
    bevel(c, at([(58, -226), (104, -214), (116, -174), (88, -156), (62, -176)]), pale, hue, dark, e)
    bevel(c, at([(88, -178), (114, -170), (128, -126), (104, -116), (84, -140)]), "#9aa4b8", "#4a5468", "#141a26", e)
    fist = [(78, -138), (100, -156), (136, -154), (156, -132), (154, -98), (130, -80), (94, -84), (76, -104)]
    bevel(c, at(fist), "#e8f0ff", "#7a869c", "#1c2434", e * 1.3)
    for i in range(4):
        bevel(c, at([(82 + i * 17, -128 + i * 1.5), (98 + i * 17, -128 + i * 1.5), (98 + i * 17, -98 + i * 1.5), (82 + i * 17, -98 + i * 1.5)]), "#e8f0ff", "#68748a", "#141a26", e * 0.8)


def zero_title(c: Canvas, x: float, y: float, w: float, h: float, one_line: bool = False) -> None:
    if one_line:
        words = [(c.words("VENDING ZERO", "bold", x, y, w, h, lean=0.16), y, y + h)]
    else:
        words = [(c.words("VENDING", "bold", x + w * 0.05, y, w * 0.9, h * 0.36, lean=0.16), y, y + h * 0.36), (c.words("ZERO", "bold", x, y + h * 0.4, w, h * 0.6, lean=0.16), y + h * 0.4, y + h)]
    whole = join(*[word[0] for word in words])
    c.glow(c.grown(whole, h * 0.03), "#5aff3c", h * 0.07, 0.8)
    c.ink(c.deep(c.grown(whole, h * 0.026), h * 0.02, h * 0.045), "#041008")
    c.ink(c.grown(whole, h * 0.014), "#0f3a14")
    # Scratches through the metal.
    cuts = c.line(*[[(a, y - 5), (a - h * 0.4, y + h + 5)] for a in c.rng.uniform(x, x + w * 1.1, 16)], wide=h * 0.007)
    for word, top, bottom in words:
        c.chrome(minus(word, cuts), top, bottom, "acid")


def arena(c: Canvas, horizon: float) -> None:
    c.fill(down(0, c.h, "#020604", "#06180c", "#0c3a1c"))
    c.ink(c.poly(*rays(c.w * 0.5, horizon, c.w * 1.6, 17, 0.12)), "#4aff5a", 0.13, "screen", 4)
    c.ink(c.tone(np.clip(c.clouds(c.w * 0.35, 5) * 1.8 - 0.9, 0, 1)), "#2fd04a", 0.35, "screen")
    floor = c.rect((0, horizon, c.w, c.h - horizon))
    c.ink(floor, down(horizon, c.h, "#0c3a1c", "#041008"))
    lines = [[(c.w * 0.5 + i * c.w * 0.07, horizon), (c.w * 0.5 + i * c.w * 0.42, c.h)] for i in range(-12, 13)]
    lines += [[(0, horizon + (c.h - horizon) * t ** 2.2), (c.w, horizon + (c.h - horizon) * t ** 2.2)] for t in np.linspace(0.12, 1, 9)]
    c.glow(both(c.line(*lines, wide=2), floor), "#5aff6a", 5, 0.8)
    c.ink(both(c.line(*lines, wide=1.5), floor), "#8aff9a", 0.6)


def vending_zero(c: Canvas, kind: str) -> None:
    if kind == "poster":
        arena(c, 1010)
        c.glow(c.oval((500, 620, 330, 420)), "#5aff3c", 120, 0.5)
        vendor(c, 215, 1015, 1.35, "#c81f3a", "#ff5a3c", False, "SOUP")
        for _ in range(26):
            a, far = float(c.rng.uniform(-2.8, -0.2)), float(c.rng.uniform(330, 620))
            sx, sy = 560 + math.cos(a) * far, 760 + math.sin(a) * far * 0.8
            c.ink(c.oval((sx, sy, 9, 7)), Linear((sx - 9, sy - 7), (sx + 9, sy + 7), spread(("#ffffff", "#c8a83c", "#5a3a0a"))))
        vendor(c, 470, 1215, 3.0, "#1f5ac0", "#8aff4a")
        zero_title(c, 60, 1060, 850, 270)
        c.ink(c.rect((0, 0, 1000, 78)), "#000000")
        c.ink(c.words("EXACT CHANGE.  NO MERCY.", "bold", 500, 20, tall=42, align=0.5, track=0.1), "#d8ff5a")
        stats = (("REACH", 0.82), ("WEIGHT", 0.95), ("ICE", 0.6), ("REFUNDS", 0.0))
        for i, (name, share) in enumerate(stats):
            y = 112 + i * 30
            c.small(name, 40, y, 17, "#b8ffb8")
            c.ink(c.rect((130, y, 150, 17)), "#0c3a1c")
            c.ink(c.rect((130, y, 150 * share, 17)), "#d8ff5a")
        c.ink(c.rect((0, 1392, 1000, 108)), "#000000")
        c.ink(c.rect((0, 1392, 1000, 5)), "#8aff4a")
        c.ink(kestrel(c, 92, 1448, 32), "#d8ff5a")
        c.small("KESTREL", 146, 1424, 34, "#ffffff", font="bold", track=0.16)
        c.small("© 1993 KESTREL ELECTRONICS CO.  TWELVE MACHINES.  SIX BUTTONS.", 146, 1471, 14, "#9ad0a0")
        c.ink(c.words("PLUGGED IN", "bold", 950, 1424, tall=30, align=1.0, lean=0.2), "#ff3c5a")
        c.ink(c.words("FALL 1993", "bold", 950, 1464, tall=20, align=1.0, lean=0.2), "#ffffff")
    elif kind == "marquee":
        arena(c, 290)
        vendor(c, 175, 392, 1.16, "#1f5ac0", "#8aff4a")
        vendor(c, 1425, 392, 1.16, "#c81f3a", "#ff5a3c", True, "SOUP")
        zero_title(c, 372, 92, 850, 200, True)
    else:
        w, h = c.w, c.h
        arena(c, h * 0.8)
        # Eye to eye.
        c.ink(c.poly([(0, h * 0.3), (w * 0.62, h * 0.3), (w * 0.38, h), (0, h)]), "#1f5ac0", 0.45, "screen")
        c.ink(c.poly([(w * 0.62, h * 0.3), (w, h * 0.3), (w, h), (w * 0.38, h)]), "#c81f3a", 0.45, "screen")
        k = h * 0.0037
        vendor(c, w * 0.2, h * 1.3, k, "#1f5ac0", "#8aff4a")
        vendor(c, w * 0.86, h * 1.3, k, "#c81f3a", "#ff5a3c", True, "SOUP")
        c.glow(c.line([(w * 0.62, h * 0.3), (w * 0.38, h)], wide=w * 0.01), "#ffffff", w * 0.02)
        c.ink(c.line([(w * 0.62, h * 0.3), (w * 0.38, h)], wide=w * 0.006), "#ffffff")
        zero_title(c, w * 0.05, h * 0.05, w * 0.88, h * 0.17, True)


# Floor Thirteen: no maker, no year.

def floor_thirteen(c: Canvas, kind: str) -> None:
    c.fill("#070809")
    # The wall by the elevator, lit only by what comes through the doors.
    wall = c.rect((0, 0, 1000, 1120))
    c.ink(wall, down(0, 1120, "#0b0d0f", "#16191b", "#1b1c1b"))
    c.ink(both(c.tone(c.clouds(500, 5) * 0.5), wall), "#23282a", 0.6)
    frame = c.rect((226, 330, 548, 790))
    c.ink(c.grown(frame, 16), down(314, 1120, "#2c2f30", "#1a1b1b"))
    c.ink(minus(c.grown(frame, 16), c.slid(c.grown(frame, 16), 3, 4)), "#4a4c48", 0.6)
    c.ink(frame, "#050505")
    for x, w in ((238, 246), (506, 256)):
        door = c.rect((x, 342, w, 778))
        c.ink(door, Linear((x, 0), (x + w, 0), spread(("#1a1c1d", "#34383a", "#24272a", "#3a3c3a")) if x < 400 else spread(("#4a453a", "#2a2c2d", "#363a3c", "#18191a"))))
        c.ink(both(door, c.tone(np.repeat(c.rng.random((1, c.size[0])) ** 3, c.size[1], 0))), "#5a5e60", 0.10)
    # Doors ajar by a hand's width.
    gap = c.rect((484, 342, 22, 778))
    c.glow(gap, "#d8a050", 46, 0.5)
    c.ink(gap, down(342, 1120, "#fff0c8", "#ffe2a0", "#f0b860"))
    # Someone stands behind them, on this side of the light.
    c.ink(both(c.rect((497, 640, 30, 480)), gap), "#120c06", 0.93, blur=2.5)
    c.ink(both(c.oval((507, 612, 12, 27)), gap), "#120c06", 0.93, blur=2)
    floor = c.rect((0, 1120, 1000, 380))
    c.ink(floor, down(1120, 1500, "#101112", "#060707"))
    pool = c.poly([(484, 1120), (506, 1120), (640, 1500), (330, 1500)])
    c.ink(both(pool, floor), Linear((0, 1120), (0, 1500), [(0, "#ffdf9a"), (0.35, "#8a6430"), (1, "#0c0a08")]), 0.8, "screen", 7)
    c.ink(both(c.poly([(498, 1120), (506, 1120), (640, 1500), (520, 1500)]), floor), "#070707", 0.7, blur=6)
    # The indicator over the doors, stopped where there is no number.
    dial = c.poly([(380, 268), *arc(500, 268, 120, 120, 180, 360), (620, 268)])
    c.ink(c.grown(dial, 7), "#5a4c30")
    c.ink(dial, "#0c0b09")
    for i, label in enumerate(("10", "11", "12", "", "14", "15", "16")):
        a = math.radians(196 + i * 24.6)
        px, py = 500 + math.cos(a) * 93, 268 + math.sin(a) * 93
        if label:
            c.ink(c.words(label, "deco", px, py - 9, tall=18, align=0.5), "#c8a860")
        else:
            c.ink(c.oval((px, py, 3, 3)), "#c8a860", 0.5)
    c.ink(c.line([(500, 262), (500, 190)], wide=4), "#e8d8a8")
    c.ink(c.oval((500, 262, 9, 9)), "#c8a860")
    c.glow(c.line([(500, 262), (500, 190)], wide=4), "#e8b860", 9, 0.5)
    # A call button, already pressed.
    c.ink(c.rect((826, 700, 44, 104), round_by=6), "#2c2c28")
    c.ink(c.oval((848, 730, 11, 11)), "#0c0c0c")
    c.glow(c.oval((848, 774, 11, 11)), "#ff9a3c", 16, 0.9)
    c.ink(c.oval((848, 774, 11, 11)), "#ffc070")
    c.grain(5, 0.6)
    c.ink(c.words("FLOOR THIRTEEN", "sign_light", 500, 1352, tall=42, align=0.5, track=0.42), "#e8e0cc")
    c.ink(c.words("COMING SOON", "sign_light", 500, 1424, tall=20, align=0.5, track=0.6), "#a89c80")


GAMES: dict[str, Game] = {
    "high_iron": Game("HIGH IRON", "Kestrel", "1984", high_iron),
    "taxi_to_mars": Game("TAXI TO MARS", "Kestrel", "1987", taxi_to_mars),
    "snow_day": Game("SNOW DAY", "Kestrel", "1991", snow_day),
    "vending_zero": Game("VENDING ZERO", "Kestrel", "1993", vending_zero),
    "floor_thirteen": Game("FLOOR THIRTEEN", "", "", floor_thirteen),
}
