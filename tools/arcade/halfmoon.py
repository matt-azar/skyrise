"""Halfmoon Amusements, 1981 to 1986: the five machines in the arcade, and Pigeon Post."""
from __future__ import annotations

import math

import numpy as np
from PIL import ImageOps

from paint import (Canvas, Linear, Mask, Point, Radial, arc, arched, both, down, join, minus, mix, place,
                   smooth, spread)
from shared import Game, burst, crescent, person, rays, skyline, windows

# Moth Hour: an airbrushed horror paperback.

FORE: list[Point] = [(0.04, -0.06), (0.22, -0.34), (0.55, -0.6), (0.92, -0.74), (1.04, -0.68), (0.95, -0.45), (0.9, -0.2), (0.84, -0.02),
                     (0.6, 0.1), (0.3, 0.1), (0.04, 0.06)]
HIND: list[Point] = [(0.04, 0.0), (0.35, 0.04), (0.68, 0.02), (0.78, 0.16), (0.72, 0.36), (0.58, 0.56), (0.4, 0.72), (0.27, 0.62), (0.14, 0.34)]


def moth(c: Canvas, x: float, y: float, size: float, wing: str, pale: str, dark: str, turn: float = 0.0, detail: bool = True) -> None:
    """A moth with its wings spread, lit from below."""
    def shape(points: list[Point], shrink: float, middle: Point, flip: bool) -> list[Point]:
        inner = [(middle[0] + (px - middle[0]) * shrink, middle[1] + (py - middle[1]) * shrink) for px, py in points]
        return place(smooth(inner), x, y, size, turn, flip)
    for flip in (False, True):
        for points, middle in ((HIND, (0.12, 0.05)), (FORE, (0.12, -0.02))):
            whole = c.poly(shape(points, 1, middle, flip))
            c.ink(c.slid(whole, size * 0.01, -size * 0.03), "#05030f", 0.55, blur=size * 0.025)
            c.ink(whole, Radial((x, y + size * 0.25), size * 1.15, spread((mix(pale, wing, 0.35), wing, mix(wing, dark, 0.65)))))
            if not detail:
                continue
            c.ink(minus(whole, c.poly(shape(points, 0.94, middle, flip))), dark, 0.9)
            band = minus(c.poly(shape(points, 0.86, middle, flip)), c.poly(shape(points, 0.79, middle, flip)))
            c.ink(band, pale, 0.85, blur=size * 0.003)
            band = minus(c.poly(shape(points, 0.73, middle, flip)), c.poly(shape(points, 0.56, middle, flip)))
            c.ink(band, dark, 0.5, blur=size * 0.008)
            band = minus(c.poly(shape(points, 0.5, middle, flip)), c.poly(shape(points, 0.47, middle, flip)))
            c.ink(band, pale, 0.6, blur=size * 0.003)
            veins = [place([(0.04, 0.0), ((px + 0.04) / 2, py / 2 + 0.02), (px, py)], x, y, size, turn, flip) for px, py in points[2:9]]
            c.ink(c.line(*[smooth(v, False) for v in veins], wide=size * 0.005), dark, 0.5, clip=whole)
            spot = (0.56, -0.27) if points is FORE else (0.47, 0.32)
            ex, ey = place([spot], x, y, size, turn, flip)[0]
            r = size * (0.115 if points is FORE else 0.095)
            c.ink(c.oval((ex, ey, r * 1.25, r * 1.25)), dark)
            c.ink(c.oval((ex, ey, r * 1.05, r * 1.05)), pale)
            c.ink(c.oval((ex, ey, r * 0.85, r * 0.85)), Radial((ex, ey + r * 0.3), r, spread(("#ff8a3c", "#c22a4a", "#4a0d3a"))))
            c.ink(c.oval((ex, ey, r * 0.42, r * 0.42)), "#0a0414")
            c.ink(c.oval((ex - r * 0.2, ey + r * 0.22, r * 0.16, r * 0.16)), "#ffffff")
            # Scales, as fine speckle.
            c.ink(both(whole, c.tone(c.rng.random((c.size[1], c.size[0])) ** 5)), pale, 0.35)
    body = place(smooth([(0, -0.22), (0.075, -0.14), (0.085, 0.02), (0.06, 0.2), (0.035, 0.42), (0, 0.5), (-0.035, 0.42), (-0.06, 0.2),
                         (-0.085, 0.02), (-0.075, -0.14)]), x, y, size, turn)
    c.ink(c.poly(body), Linear((x, y - size * 0.2), (x, y + size * 0.5), spread((dark, mix(wing, dark, 0.3), pale))))
    if detail:
        c.ink(c.line(*[place(arc(0, 0.12 + i * 0.05, 0.055 - i * 0.005, 0.012, 0, 180, 10), x, y, size, turn) for i in range(7)], wide=size * 0.008), dark, 0.8)
        fur = [place([(0.09 * math.cos(a), -0.06 + 0.12 * math.sin(a)), (0.12 * math.cos(a), -0.05 + 0.16 * math.sin(a))], x, y, size, turn)
               for a in np.linspace(0, math.tau, 90)]
        c.ink(c.line(*fur, wide=size * 0.006), pale, 0.7)
    for flip in (False, True):
        stem = smooth([(0.02, -0.2), (0.1, -0.36), (0.24, -0.45)], False)
        c.ink(c.line(place(stem, x, y, size, turn, flip), wide=size * 0.012), pale)
        if detail:
            teeth = [place([stem[i], (stem[i][0] + 0.05, stem[i][1] - 0.015 + 0.03 * k)], x, y, size, turn, flip)
                     for i in range(4, len(stem), 2) for k in (-1, 1)]
            c.ink(c.line(*teeth, wide=size * 0.005), pale)
        ex, ey = place([(0.045, -0.17)], x, y, size, turn, flip)[0]
        c.ink(c.oval((ex, ey, size * 0.027, size * 0.027)), "#120414")
        c.ink(c.oval((ex, ey + size * 0.008, size * 0.012, size * 0.012)), "#ffd98a")


def street_lamp(c: Canvas, x: float, base: float, tall: float) -> Point:
    """An old iron lamp. Returns the place of its flame."""
    k = tall / 100
    top = base - tall
    iron = join(c.taper(((x, base), (x, top + 22 * k), 2.0 * k, 1.1 * k)), c.poly([(x - 5 * k, base), (x + 5 * k, base), (x + 2.6 * k, base - 14 * k), (x - 2.6 * k, base - 14 * k)]),
                c.rect((x - 3.4 * k, base - 17 * k, 6.8 * k, 2.4 * k), (x - 2.8 * k, base - 45 * k, 5.6 * k, 1.6 * k), (x - 8 * k, top + 27 * k, 16 * k, 1.2 * k),
                       (x - 4.6 * k, top + 20.5 * k, 9.2 * k, 2 * k)),
                c.poly([(x - 8.5 * k, top + 5 * k), (x + 8.5 * k, top + 5 * k), (x + 3 * k, top), (x - 3 * k, top)]), c.oval((x, top - 1 * k, 1.6 * k, 1.6 * k)))
    glass = c.poly([(x - 7 * k, top + 5 * k), (x + 7 * k, top + 5 * k), (x + 4.2 * k, top + 21 * k), (x - 4.2 * k, top + 21 * k)])
    c.ink(iron, Linear((x - 4 * k, 0), (x + 4 * k, 0), spread(("#05040c", "#4b4562", "#0a0816"))))
    c.ink(glass, Radial((x, top + 14 * k), 13 * k, spread(("#ffffff", "#fff2ac", "#ffc23c"))))
    c.ink(c.line([(x, top + 5 * k), (x, top + 21 * k)], wide=0.7 * k), "#3a2410", 0.7)
    return x, top + 13 * k


def moth_title(c: Canvas, x: float, y: float, w: float, h: float, one_line: bool = False) -> None:
    if one_line:
        word = c.words("MOTH HOUR", "round", x, y, w, h)
    else:
        word = join(c.words("MOTH", "round", x, y, w, h * 0.5, shape=lambda m: arched(m, -0.3)),
                    c.words("HOUR", "round", x, y + h * 0.5, w, h * 0.5, shape=lambda m: ImageOps.flip(arched(ImageOps.flip(m), -0.3))))
    c.glow(word, "#ff7a1e", h * 0.12, 0.75)
    c.ink(c.deep(c.grown(word, h * 0.022), 0, h * 0.045), "#1c0628")
    c.ink(c.grown(word, h * 0.012), "#ff5a3c")
    c.ink(word, down(y, y + h, "#fffbe0", "#ffe16b", "#ffb02e", "#ff6a2a"))


def moth_night(c: Canvas, x: float, flame: float, reach: float) -> None:
    c.fill(down(0, c.h, "#05030f", "#150a36", "#341457", "#1a0a30"))
    stars = [(float(c.rng.uniform(0, c.w)), float(c.rng.uniform(0, c.h * 0.8))) for _ in range(160)]
    c.ink(c.oval(*[(sx, sy, r, r) for (sx, sy), r in zip(stars, c.rng.uniform(0.5, 1.8, 160))]), "#c9c8ff", 0.8)
    cone = c.poly([(x, flame), (x - reach * 0.75, flame - reach * 1.5), (x + reach * 0.75, flame - reach * 1.5)])
    c.ink(cone, Radial((x, flame), reach * 1.4, spread(("#a8702a", "#6e3a2a", "#2a0f2a", "#000000"))), 0.9, "screen", reach * 0.05)
    c.glow(c.oval((x, flame, reach * 0.25, reach * 0.25)), "#ffb03c", reach * 0.16, 0.8)


def moth_hour(c: Canvas, kind: str) -> None:
    if kind == "poster":
        moth_night(c, 500, 1175, 820)
        moth(c, 500, 490, 462, "#a35a3a", "#ffe2a0", "#2a0d2e")
        for mx, my, size, turn, wing in ((130, 905, 62, -30, "#8a3fc4"), (872, 935, 74, 24, "#ff6fd0"), (175, 1085, 44, 48, "#5ff2e6"), (830, 1085, 48, -40, "#8a3fc4"),
                                         (90, 1200, 38, 10, "#ff9a3c"), (925, 1185, 34, -15, "#5ff2e6"), (640, 1235, 26, 30, "#ff6fd0"), (365, 1232, 24, -40, "#ff9a3c")):
            moth(c, mx, my, size, wing, "#ffe9b8", "#1c0a2c", turn, False)
        street, houses = skyline(c, 1400, 40, 190, (60, 130))
        c.ink(join(street, c.rect((0, 1398, 1000, 102))), "#080414")
        c.ink(windows(c, houses, (17, 26), 0.05), "#ffcf6b")
        flame = street_lamp(c, 500, 1500, 340)
        c.glow(c.oval((*flame, 60, 60)), "#ffd36b", 45)
        moth_title(c, 205, 885, 590, 255)
        c.ink(c.rect((130, 36, 740, 64)), "#05030f", blur=6) # No star may pass for a period.
        c.small("ONE LAMP LEFT.  THEY HAVE ALL SEEN IT.", 500, 58, 26, "#ffe6a8", 0.5, "sign", 0.14)
        c.small("HALFMOON AMUSEMENTS", 60, 1424, 21, "#e9d9ff", font="round", track=0.05)
        c.small("© 1984 HALFMOON AMUSEMENTS CO., NEW YORK", 60, 1455, 13, "#b7a4d8")
        c.small("1 OR 2 PLAYERS · UPRIGHT", 940, 1455, 13, "#b7a4d8", 1.0)
    elif kind == "marquee":
        c.fill(down(0, 400, "#0a0522", "#3a1466", "#7a2360"))
        c.ink(c.poly(*rays(800, 460, 1100, 26, 0.03)), "#ffb03c", 0.22, "screen")
        c.glow(c.oval((800, 420, 500, 120)), "#ff9a3c", 90, 0.8)
        moth(c, 215, 215, 205, "#a35a3a", "#ffe2a0", "#2a0d2e", -12)
        moth(c, 1385, 215, 205, "#7a3fa8", "#ffd0ee", "#1c0a2c", 12)
        moth_title(c, 425, 95, 750, 200, True)
    else:
        w, h = c.w, c.h
        lamp_x = w * 0.5
        moth_night(c, lamp_x, h * 0.86, h * 0.8)
        # The lamp from close by, with moths circling it.
        size = h * 0.62
        flame = street_lamp(c, lamp_x, h * 1.38, size * 1.4)
        c.glow(c.oval((*flame, w * 0.12, w * 0.12)), "#ffc14a", w * 0.09)
        for i, (angle, far, turn) in enumerate(((-172, 0.35, -62), (-8, 0.35, 62), (150, 0.4, -80), (30, 0.4, 85))):
            a = math.radians(angle)
            colors = ("#a35a3a", "#8a3fc4", "#ff6fd0", "#3cb8b0")
            moth(c, flame[0] + math.cos(a) * w * far, flame[1] + math.sin(a) * h * far * 0.8, h * (0.17 if i < 2 else 0.1), colors[i % 4], "#ffe2a0", "#200a2c", turn, i < 2)
        moth_title(c, w * 0.08, h * 0.05, w * 0.84, h * (0.2 if kind == "box" else 0.26), True)


# Empty Avenue: a night photograph.

def car_front(c: Canvas, x: float, base: float, w: float, body: str, near: bool = True) -> None:
    """An empty car coming head on. `base` is where its tires touch the road."""
    u = w / 100
    def at(px: float, py: float) -> Point:
        return x + px * u, base + py * u
    dark, light = mix(body, "#05060f", 0.72), mix(body, "#ffffff", 0.35)
    c.ink(c.oval((x, base - 0.5 * u, 56 * u, 5 * u)), "#000008", 0.8, blur=2 * u)
    c.ink(c.rect((x - 44 * u, base - 14 * u, 16 * u, 14 * u), (x + 28 * u, base - 14 * u, 16 * u, 14 * u), round_by=2 * u), "#07080e")
    roof = c.poly(smooth([at(-31, -45), at(-29, -58), at(-24, -61.5), at(0, -63), at(24, -61.5), at(29, -58), at(31, -45), at(38, -38), at(-38, -38)], steps=6))
    c.ink(roof, down(base - 63 * u, base - 38 * u, light, body, dark))
    glass = c.poly([at(-32.5, -40), at(-26, -57.5), at(-22, -59.4), at(22, -59.4), at(26, -57.5), at(32.5, -40)])
    c.ink(glass, down(base - 60 * u, base - 40 * u, "#4e6a92", "#24365c", "#101a34"))
    if near:
        # Two empty seats and a wheel nobody holds.
        for side in (-1, 1):
            seat = join(c.rect((x + side * 14 * u - 9 * u, base - 50.5 * u, 18 * u, 14 * u), round_by=3 * u),
                        c.rect((x + side * 14 * u - 4.6 * u, base - 56.4 * u, 9.2 * u, 5 * u), round_by=1.6 * u),
                        c.rect((x + side * 14 * u - 2.6 * u, base - 53 * u, 1 * u, 4 * u), (x + side * 14 * u + 1.6 * u, base - 53 * u, 1 * u, 4 * u)))
            c.ink(both(seat, glass), down(base - 57 * u, base - 40 * u, "#c9a184", "#5a3a42", "#231628"))
        wheel = join(c.ring(x + 14 * u, base - 43.5 * u, 8 * u, 1.2 * u, 6.4 * u), c.line([at(6.5, -43), at(21.5, -43)], wide=1.2 * u))
        c.ink(both(wheel, glass), "#0a0812")
        c.ink(both(c.poly([at(-30, -40), at(-16, -60), at(-9, -60), at(-22, -40)]), glass), "#cfe4ff", 0.2)
        c.ink(c.rect((x - 5 * u, base - 59 * u, 10 * u, 2.4 * u), round_by=1 * u), "#0a0c18")
    hood = c.poly([at(-38, -38.5), at(38, -38.5), at(45, -29), at(-45, -29)])
    c.ink(hood, down(base - 38.5 * u, base - 29 * u, mix(body, "#ffffff", 0.55), body, mix(body, dark, 0.4)))
    c.ink(c.line([at(-20, -38), at(-24, -29.5)], [at(20, -38), at(24, -29.5)], wide=0.5 * u), dark, 0.8)
    front = c.rect((x - 46 * u, base - 29.5 * u, 92 * u, 21 * u), round_by=2.5 * u)
    c.ink(front, down(base - 29.5 * u, base - 8 * u, light, body, dark))
    c.ink(c.rect((x - 24 * u, base - 25.5 * u, 48 * u, 9 * u)), "#0b0d16")
    c.ink(c.rect(*[(x - 23.5 * u, base - (25 - i * 1.5) * u, 47 * u, 0.55 * u) for i in range(6)], *[(x + i * 11.8 * u - 0.3 * u, base - 25.4 * u, 0.6 * u, 8.8 * u) for i in (-1, 0, 1)]), "#8f98b4")
    bumper = c.rect((x - 47.5 * u, base - 14.5 * u, 95 * u, 7 * u), round_by=1.6 * u)
    c.ink(bumper, down(base - 14.5 * u, base - 7.5 * u, "#f4f7ff", "#7f8bab", "#e6ecfa", "#2b3148"))
    c.ink(c.rect((x - 9 * u, base - 14 * u, 18 * u, 6 * u), round_by=0.6 * u), "#f0e2a8")
    if near:
        c.ink(c.words("NO 1", "sign", x, base - 12.8 * u, tall=3.8 * u, align=0.5, track=0.06), "#1c2a5a")
    for side in (-1, 1):
        lamp = c.rect((x + side * 34.5 * u - 8.5 * u, base - 25.5 * u, 17 * u, 9 * u), round_by=1 * u)
        c.ink(lamp, Radial((x + side * 34.5 * u, base - 21 * u), 10 * u, spread(("#ffffff", "#fff6cf", "#ffcf78"))))
        c.glow(lamp, "#ffdf9a", 5 * u, 0.9)
        c.glow(c.oval((x + side * 34.5 * u, base - 21 * u, 22 * u, 1 * u)), "#fff0c8", 1.4 * u, 0.7)


def avenue(c: Canvas, x: float, y: float, k: float) -> None:
    """The street, drawn to a vanishing point. `k` is a road unit's size one step away."""
    c.fill(down(0, y + k * 0.1, "#070a1e", "#141a3e", "#4a2a5a", "#c2513e", "#ffb45a"))
    def at(px: float, py: float, z: float) -> Point:
        return x + px * k / z, y + (0.42 - py) * k / z
    road = c.rect((0, y, c.w, c.h - y))
    c.ink(road, down(y, c.h, "#8a4a4a", "#2c2a48", "#12142a", "#0c0e1e"))
    c.glow(c.oval((x, y, k * 0.9, k * 0.18)), "#ff9a4a", k * 0.14)
    c.ink(c.poly([at(-0.05, 0, 0.3), at(0.05, 0, 0.3), at(0.05, 0, 60), at(-0.05, 0, 60)]), "#ff9a5a", 0.2, blur=k * 0.03)
    for side in (-1, 1):
        z = 14.0
        while z > 0.35:
            deep = z * 0.24
            near = max(z - deep, 0.3)
            tall = 1.2 + float(c.rng.random()) * 3.6
            wall = 1.55 * side
            fade = min(1.0, z / 11)
            stone = mix(mix("#1d2140", "#35233c", float(c.rng.random())), "#c4604a", fade * 0.75)
            c.ink(c.poly([at(wall, 0, near), at(wall, tall, near), at(wall, tall, z), at(wall, 0, z)]), stone)
            c.ink(c.poly([at(wall, tall, near), at(wall * 6, tall, near), at(wall * 6, 0, near), at(wall, 0, near)]), mix(stone, "#04050e", 0.5))
            bays = int(3 + c.rng.integers(0, 3))
            dark: list[list[Point]] = []
            lit: list[list[Point]] = []
            for bay in range(bays):
                za, zb = near + deep * (bay + 0.22) / bays, near + deep * (bay + 0.78) / bays
                for storey in range(1, int(tall / 0.2)):
                    pane = [at(wall, storey * 0.2 + 0.03, za), at(wall, storey * 0.2 + 0.15, za), at(wall, storey * 0.2 + 0.15, zb), at(wall, storey * 0.2 + 0.03, zb)]
                    (lit if c.rng.random() < 0.13 else dark).append(pane)
            c.ink(c.poly(*dark), mix(stone, "#05060f", 0.6))
            if lit:
                c.ink(c.poly(*lit), "#ffd07a")
            c.ink(c.poly([at(wall, 0.02, near), at(wall, 0.17, near), at(wall, 0.17, z), at(wall, 0.02, z)]), mix(["#ff5a7a", "#ffcf6b", "#3cc8d0"][int(c.rng.integers(0, 3))], stone, 0.35), 0.8)
            z = near - (0.0 if c.rng.random() < 0.7 else near * 0.08)
        c.ink(c.poly([at(1.55 * side, 0, 0.3), at(1.55 * side, 0, 30), at(1.12 * side, 0, 30), at(1.12 * side, 0, 0.3)]), down(y, c.h, "#a05a52", "#4a4562", "#2b2a44"))
        for i in range(9):
            z = 0.72 * 1.42 ** i
            foot, top, tip = at(1.18 * side, 0, z), at(1.18 * side, 1.25, z), at(0.8 * side, 1.28, z)
            c.ink(c.line([foot, top, tip], wide=max(0.8, 5 / z * k / 500)), "#0a0a18")
            c.glow(c.oval((*tip, k * 0.045 / z, k * 0.02 / z)), "#ffc87a", k * 0.05 / z)
            c.ink(c.oval((*tip, k * 0.04 / z, k * 0.016 / z)), "#fff2cc")
    dashes = [[at(lane - 0.012, 0, z), at(lane + 0.012, 0, z), at(lane + 0.012, 0, z * 1.18), at(lane - 0.012, 0, z * 1.18)]
              for lane in (-0.36, 0.36) for z in (0.36 * 1.45 ** i for i in range(12))]
    c.ink(c.poly(*dashes), "#e9d9a8", 0.8)
    # Light lying on a wet road.
    streaks = [(float(x + c.rng.normal(0, 0.32) * k), float(c.rng.uniform(y + 20, c.h)), float(c.rng.uniform(1, 5)), float(c.rng.uniform(20, 120))) for _ in range(60)]
    c.ink(c.rect(*[(sx, sy, sw, sh) for sx, sy, sw, sh in streaks]), "#ffb870", 0.35, "screen", 3)


def avenue_title(c: Canvas, x: float, y: float, w: float, h: float, one_line: bool = False) -> None:
    if one_line:
        word = c.words("EMPTY AVENUE", "bold", x, y, w, h, lean=0.3)
        rows = [(y, y + h)]
        words = [word]
    else:
        words = [c.words("EMPTY", "bold", x, y, w * 0.78, h * 0.48, lean=0.3), c.words("AVENUE", "bold", x + w * 0.06, y + h * 0.52, w * 0.94, h * 0.48, lean=0.3)]
        rows = [(y, y + h * 0.48), (y + h * 0.52, y + h)]
    whole = join(*words)
    c.ink(c.slid(c.grown(whole, h * 0.03), h * 0.03, h * 0.04), "#02030c", 0.7, blur=h * 0.02)
    c.ink(c.grown(whole, h * 0.024), "#0b0d24")
    c.ink(c.grown(whole, h * 0.014), "#ff5a3c")
    c.ink(c.grown(whole, h * 0.006), "#2a0a18")
    for word, (top, bottom) in zip(words, rows):
        c.chrome(word, top, bottom, "gold")


def empty_avenue(c: Canvas, kind: str) -> None:
    if kind == "poster":
        avenue(c, 500, 700, 500)
        car_front(c, 300, 855, 108, "#d8b23c", False)
        car_front(c, 612, 810, 74, "#a9b0c0", False)
        car_front(c, 745, 960, 210, "#2456b8")
        beams = c.poly([(170, 1230), (430, 1230), (640, 1500), (-120, 1500)], [(570, 1230), (830, 1230), (1120, 1500), (360, 1500)])
        c.ink(beams, "#ffdf9a", 0.45, "screen", 22)
        car_front(c, 480, 1370, 700, "#d0213a")
        avenue_title(c, 70, 118, 860, 380)
        c.sparkle(806, 130, 60)
        c.small("THE LIGHTS ARE GREEN.  THE SEATS ARE NOT TAKEN.", 500, 62, 23, "#ffd9a0", 0.5, track=0.08)
        c.ink(c.rect((0, 1408, 1000, 92)), "#070814")
        c.ink(c.rect((0, 1408, 1000, 5)), "#ff5a3c")
        c.small("HALFMOON AMUSEMENTS", 60, 1434, 24, "#ffd9a0", font="round")
        c.small("© 1985 HALFMOON AMUSEMENTS CO., NEW YORK.  SIT-DOWN CABINET WITH WHEEL AND TWO PEDALS.", 60, 1468, 12, "#8f98b4")
        c.ink(crescent(c, 908, 1452, 28), "#ffd9a0")
    elif kind == "marquee":
        c.fill(down(0, 400, "#170a3a", "#8a2450", "#ff8a3c", "#ffd98a"))
        c.ink(c.rect((0, 236, 1600, 170)), down(236, 400, "#5a2040", "#141226"))
        roofs, houses = skyline(c, 240, 30, 190, (40, 95))
        c.ink(roofs, "#2a1038")
        c.ink(windows(c, houses, (13, 18), 0.12), "#ffd07a")
        c.ink(c.poly(*[[(800 + i * 60 - 4, 240), (800 + i * 60 + 4, 240), (800 + i * 420 + 26, 400), (800 + i * 420 - 26, 400)] for i in range(-3, 4)]), "#ffd98a", 0.35)
        car_front(c, 178, 372, 300, "#d0213a")
        car_front(c, 1432, 372, 300, "#2456b8")
        avenue_title(c, 350, 88, 900, 210, True)
    else:
        w, h = c.w, c.h
        # Seen from the empty driver's seat.
        avenue(c, w * 0.5, h * 0.46, w * 0.5)
        car_front(c, w * 0.4, h * 0.6, w * 0.17, "#d8b23c", False)
        car_front(c, w * 0.63, h * 0.65, w * 0.24, "#d0213a", False)
        c.ink(c.poly([(0, h), (0, h * 0.8), (w * 0.2, h * 0.745), (w * 0.8, h * 0.745), (w, h * 0.8), (w, h)]), down(h * 0.74, h, "#3a3048", "#15111f", "#0a0810"))
        for i, dial in enumerate((0.36, 0.5, 0.64)):
            c.ink(c.oval((w * dial, h * 0.86, w * 0.058, w * 0.058)), "#07060c")
            c.ink(c.ring(w * dial, h * 0.86, w * 0.058, w * 0.006), "#ff9a3c")
            c.ink(c.line([(w * dial, h * 0.86), (w * dial + math.cos(2.6 + i) * w * 0.045, h * 0.86 - abs(math.sin(2.6 + i)) * w * 0.045)], wide=w * 0.006), "#ff4d5e")
        rim = join(c.ring(w * 0.5, h * 1.02, w * 0.36, w * 0.045, h * 0.24), c.line([(w * 0.16, h * 0.98), (w * 0.84, h * 0.98)], wide=w * 0.05))
        c.ink(c.slid(rim, 0, -w * 0.006), "#c8a8b0")
        c.ink(rim, down(h * 0.78, h, "#5a4a62", "#241c30"))
        avenue_title(c, w * 0.07, h * 0.05, w * 0.86, h * (0.3 if kind == "box" else 0.36))


# Night Watch: a silkscreen in four inks, cut across by a flashlight.

def maze_lines(c: Canvas, x: float, y: float, cell: float, columns: int, rows: int) -> list[list[Point]]:
    """Walls of a real maze, as lines."""
    seen = {(0, 0)}
    stack = [(0, 0)]
    doors: set[tuple[tuple[int, int], tuple[int, int]]] = set()
    while stack:
        here = stack[-1]
        near = [(here[0] + dx, here[1] + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        free = [spot for spot in near if 0 <= spot[0] < columns and 0 <= spot[1] < rows and spot not in seen]
        if not free:
            stack.pop()
            continue
        spot = free[int(c.rng.integers(0, len(free)))]
        doors |= {(here, spot), (spot, here)}
        seen.add(spot)
        stack.append(spot)
    lines: list[list[Point]] = []
    for i in range(columns):
        for j in range(rows):
            if ((i, j), (i + 1, j)) not in doors:
                lines.append([(x + (i + 1) * cell, y + j * cell), (x + (i + 1) * cell, y + (j + 1) * cell)])
            if ((i, j), (i, j + 1)) not in doors:
                lines.append([(x + i * cell, y + (j + 1) * cell), (x + (i + 1) * cell, y + (j + 1) * cell)])
    return lines


def shade_shape(c: Canvas, x: float, y: float, tall: float) -> Mask:
    """A tall nobody in a long coat, standing at x, y."""
    return person(c, x, y, tall, heavy=0.92, coat=True)


def eyes(c: Canvas, x: float, y: float, tall: float) -> Mask:
    k = tall / 100
    return c.oval((x - 2.6 * k, y - 92 * k, 1.1 * k, 1.4 * k), (x + 2.6 * k, y - 92 * k, 1.1 * k, 1.4 * k))


def guard(c: Canvas, x: float, y: float, size: float) -> tuple[Mask, Mask, Point]:
    """The night guard from behind, waist up, arm out. Returns the coat, the trim, and the flashlight's lens."""
    def at(points: list[Point]) -> list[Point]:
        return place(points, x, y, size)
    coat = join(c.poly(at(smooth([(-0.62, 1.1), (-0.6, 0.3), (-0.5, 0.02), (-0.2, -0.1), (0.2, -0.1), (0.46, 0.0), (0.56, 0.3), (0.58, 1.1)]))),
                c.poly(at(smooth([(-0.17, 0), (-0.17, -0.2), (0.17, -0.2), (0.17, 0)]))), c.oval((x, y - size * 0.35, size * 0.235, size * 0.28)),
                c.taper((at([(0.42, 0.14)])[0], at([(0.72, 0.36)])[0], size * 0.15, size * 0.12), (at([(0.72, 0.36)])[0], at([(0.98, 0.02)])[0], size * 0.12, size * 0.075)),
                c.poly(at([(0.86, 0.02), (0.98, -0.12), (1.2, -0.34), (1.32, -0.42), (1.42, -0.32), (1.34, -0.2), (1.12, 0.02), (0.98, 0.14)])))
    cap = join(c.poly(at(smooth([(-0.34, -0.42), (-0.36, -0.6), (-0.2, -0.72), (0.12, -0.73), (0.34, -0.62), (0.31, -0.43)]))),
               c.poly(at([(-0.27, -0.46), (0.28, -0.46), (0.26, -0.34), (-0.25, -0.34)])),
               c.poly(at(smooth([(0.2, -0.4), (0.42, -0.36), (0.38, -0.31), (0.22, -0.32)]))))
    trim = join(c.poly(at([(-0.27, -0.45), (0.28, -0.45), (0.275, -0.41), (-0.265, -0.41)])),
                c.line(at([(-0.44, 0.06), (-0.22, 0.0)]), at([(0.22, 0.0), (0.42, 0.07)]), at([(-0.16, -0.03), (0, 0.03), (0.16, -0.03)]), wide=size * 0.018),
                c.poly(at([(1.29, -0.43), (1.33, -0.46), (1.46, -0.33), (1.43, -0.29)])))
    return join(coat, cap), trim, at([(1.38, -0.38)])[0]


NIGHT_INKS: tuple[str, str, str, str] = ("#0a0f2c", "#1d2c66", "#ffce3a", "#c8324a")


def watch_title(c: Canvas, x: float, y: float, w: float, h: float, color: str, turn: float = 0.0) -> Mask:
    word = c.words("NIGHT WATCH", "bold", x, y, w, h, turn=turn)
    c.ink(word, color)
    return word


def night_watch(c: Canvas, kind: str) -> None:
    ink, blue, yellow, red = NIGHT_INKS
    if kind == "poster":
        c.fill(ink)
        walls = c.line(*maze_lines(c, -40, -40, 83, 14, 20), wide=15)
        c.ink(walls, blue)
        _, _, lens = guard(c, 180, 1235, 172)
        beam = c.poly([lens, (120, -20), (1010, -20), (1010, 945)])
        c.ink(beam, yellow)
        c.ink(both(walls, beam), "#f0a92c")
        crowd = ((232, 350, 280), (405, 400, 350), (625, 440, 400), (870, 476, 450))
        for sx, sy, tall in crowd:
            c.ink(both(shade_shape(c, sx + 14, sy + 6, tall), beam), red)
            shade = shade_shape(c, sx, sy, tall)
            c.ink(shade, ink)
            c.ink(eyes(c, sx, sy, tall), "#fff6dc")
        for sx, sy, tall in ((575, 1350, 300), (90, 700, 230), (935, 1300, 220)):
            c.ink(eyes(c, sx, sy, tall), "#fff6dc")
        for row, (word, y, tall) in enumerate((("NIGHT", 505, 178), ("WATCH", 705, 178))):
            x = 385 + row * 65
            letters = c.words(word, "bold", x, y, 555 - row * 55, tall, lean=0.0)
            c.ink(c.slid(letters, 9, 9), red)
            c.ink(letters, ink)
        coat, trim, _ = guard(c, 180, 1235, 172)
        c.ink(c.grown(coat, 7), yellow)
        c.ink(coat, ink)
        c.ink(trim, yellow)
        c.ink(c.rect((0, 1392, 1000, 108)), red)
        c.small("KEEP THE LAMPS LIT.  KEEP YOUR BACK TO THE WALL.", 500, 1412, 28, "#fff6dc", 0.5, "bold", 0.06)
        c.small("© 1983 HALFMOON AMUSEMENTS CO., NEW YORK · FOR ONE PLAYER · 21 FLOORS", 500, 1461, 14, "#fff6dc", 0.5)
        c.ink(crescent(c, 905, 1322, 40), yellow)
        c.small("HALFMOON", 905, 1370, 13, yellow, 0.5, "round")
    elif kind == "marquee":
        c.fill(ink)
        walls = c.line(*maze_lines(c, -20, -20, 55, 31, 8), wide=9)
        c.ink(walls, blue)
        beam = c.poly([(238, 210), (640, -20), (1610, -20), (1610, 420), (640, 420), (238, 232)])
        c.ink(beam, yellow)
        c.ink(both(walls, beam), "#f2b431")
        for sx, tall in ((1350, 320), (1490, 365)):
            c.ink(shade_shape(c, sx + 10, 384, tall), red)
            c.ink(shade_shape(c, sx, 380, tall), ink)
            c.ink(eyes(c, sx, 380, tall), "#fff6dc")
        coat, trim, _ = guard(c, 106, 255, 100)
        c.ink(c.grown(coat, 5), yellow)
        c.ink(coat, ink)
        c.ink(trim, yellow)
        word = c.words("NIGHT WATCH", "bold", 478, 115, 760, 175)
        c.ink(c.slid(word, 7, 7), red)
        c.ink(word, ink)
    else:
        w, h = c.w, c.h
        c.fill(red)
        # One shade behind a pebbled glass door.
        c.ink(c.rect((w * 0.2, h * 0.27, w * 0.6, h)), ink)
        c.ink(c.rect((w * 0.235, h * 0.3, w * 0.53, h)), yellow)
        c.ink(shade_shape(c, w * 0.5, h * 1.16, h * 0.84), ink)
        c.ink(eyes(c, w * 0.5, h * 1.16, h * 0.84), "#fff6dc")
        c.ink(c.rect((w * 0.235, h * 0.62, w * 0.53, h * 0.03)), ink)
        c.ink(c.oval((w * 0.72, h * 0.78, w * 0.026, w * 0.026)), red)
        dotted = c.halftone(c.slope((0, h), (0, h * 0.25)), w * 0.028)
        c.ink(both(dotted, minus(c.all(), c.rect((w * 0.2, h * 0.27, w * 0.6, h)))), ink)
        word = c.words("NIGHT WATCH", "bold", w * 0.06, h * 0.05, w * 0.88, h * 0.17)
        c.ink(c.slid(word, w * 0.01, w * 0.01), ink)
        c.ink(word, yellow)


# Dead Orbit: a photograph of a vector screen.

STROKES: dict[str, list[list[Point]]] = {
    "D": [[(0, 0), (0, 6), (2.6, 6), (4, 4.6), (4, 1.4), (2.6, 0), (0, 0)]], "E": [[(4, 0), (0, 0), (0, 6), (4, 6)], [(0, 3), (3, 3)]],
    "A": [[(0, 6), (0, 2), (2, 0), (4, 2), (4, 6)], [(0, 4), (4, 4)]], "O": [[(0, 0), (4, 0), (4, 6), (0, 6), (0, 0)]],
    "R": [[(0, 6), (0, 0), (4, 0), (4, 3), (0, 3)], [(1.6, 3), (4, 6)]],
    "B": [[(0, 0), (0, 6), (3, 6), (4, 5), (4, 4), (3, 3), (0, 3)], [(3, 3), (4, 2), (4, 1), (3, 0), (0, 0)]],
    "I": [[(0, 0), (4, 0)], [(2, 0), (2, 6)], [(0, 6), (4, 6)]], "T": [[(0, 0), (4, 0)], [(2, 0), (2, 6)]],
}


def beam_lines(c: Canvas, lines: list[list[Point]], color: str, wide: float = 3.0, bright: float = 1.0) -> None:
    """Lines as a vector screen draws them: a white core, a colored edge and a halo."""
    mask = c.line(*lines, wide=wide)
    c.glow(mask, color, wide * 7, 0.55 * bright)
    c.glow(mask, color, wide * 1.8, 0.8 * bright)
    c.ink(mask, color, bright)
    c.ink(c.line(*lines, wide=wide * 0.4), "#ffffff", 0.75 * bright)
    ends = [(*line[0], wide * 0.9, wide * 0.9) for line in lines]
    c.ink(c.oval(*ends), "#ffffff", 0.7 * bright, blur=wide * 0.3)


def stroke_words(text: str, x: float, y: float, w: float, h: float) -> list[list[Point]]:
    step = w / (len(text) * 5.4 - 1.4)
    return [[(x + (i * 5.4 + px) * step, y + py * h / 6) for px, py in line] for i, letter in enumerate(text) if letter != " " for line in STROKES[letter]]


def panel_wreck(c: Canvas, x: float, y: float, r: float) -> list[list[Point]]:
    """A torn piece of a satellite, as the game draws them, with a few ribs."""
    outline = [(x + math.cos(math.tau * i / 11) * r * reach, y + math.sin(math.tau * i / 11) * r * reach)
               for i, reach in enumerate(c.rng.uniform(0.85, 1.1) if i % 3 else c.rng.uniform(0.45, 0.75) for i in range(11))]
    return [outline + outline[:1], [outline[1], outline[6]], [outline[3], outline[9]]]


def satellite(x: float, y: float, k: float, turn: float) -> list[list[Point]]:
    parts: list[list[Point]] = [[(-1, -1.4), (1, -1.4), (1, 1.4), (-1, 1.4), (-1, -1.4)], [(1, 0), (1.7, 0)], [(-1, 0), (-1.7, 0)]]
    for side in (-1, 1):
        parts.append([(side * 1.7, -1), (side * 6, -1), (side * 6, 1), (side * 1.7, 1), (side * 1.7, -1)])
        parts += [[(side * (1.7 + i * 0.86), -1), (side * (1.7 + i * 0.86), 1)] for i in range(1, 5)] + [[(side * 1.7, 0), (side * 6, 0)]]
    parts += [[(-0.9, -2.6), (0, -2), (0.9, -2.6)], [(0, -1.4), (0, -3.1)]]
    return [place(part, x, y, k, turn) for part in parts]


def ship(x: float, y: float, k: float, turn: float) -> list[list[Point]]:
    return [place([(9, 0), (-7, -6), (-4, 0), (-7, 6), (9, 0)], x, y, k, turn)]


def globe_lines(c: Canvas, x: float, y: float, r: float) -> list[list[Point]]:
    lines: list[list[Point]] = []
    for lon in range(-90, 91, 12):
        lines.append([(x + r * math.sin(math.radians(lon)) * math.cos(math.radians(lat)), y - r * math.sin(math.radians(lat))) for lat in range(-10, 91, 4)])
    for lat in range(0, 90, 10):
        reach = r * math.cos(math.radians(lat))
        lines.append([(x + reach * math.sin(math.radians(a)), y - r * math.sin(math.radians(lat)) + reach * 0.10 * math.cos(math.radians(a))) for a in range(-90, 91, 6)])
    return lines


def vector_screen(c: Canvas) -> None:
    c.fill(Radial((c.w / 2, c.h * 0.45), max(c.w, c.h) * 0.8, spread(("#06180f", "#030a07", "#010302"))))
    c.ink(c.oval(*[(float(c.rng.uniform(0, c.w)), float(c.rng.uniform(0, c.h)), 0.9, 0.9) for _ in range(150)]), "#7dffb0", 0.7)


def dead_orbit(c: Canvas, kind: str) -> None:
    green = "#5dff9a"
    if kind == "poster":
        vector_screen(c)
        earth = c.oval((500, 1700, 760, 760))
        beam_lines(c, globe_lines(c, 500, 1700, 760), "#1f9a5c", 1.6, 0.75)
        c.glow(c.ring(500, 1700, 768, 10), green, 22, 0.8)
        c.ink(earth, "#010402", 0.25)
        # Orbits lead the eye round to the title.
        for ry, tilt in ((190, -18), (270, -18)):
            beam_lines(c, [place(arc(0, 0, 620, ry, 0, 360, 120), 500, 700, 1, tilt)], "#1f9a5c", 1.4, 0.7)
        beam_lines(c, satellite(300, 610, 37, -24), green, 3.2)
        for wx, wy, r in ((770, 520, 92), (860, 830, 62), (120, 880, 70), (640, 905, 44), (450, 455, 30), (930, 640, 26), (60, 480, 32), (300, 1010, 26), (745, 1040, 24)):
            beam_lines(c, panel_wreck(c, wx, wy, r), green, 2.6)
        beam_lines(c, ship(560, 755, 6.2, -62), "#ffffff", 3.4)
        beam_lines(c, [place([(-6, -3), (-14, 0), (-6, 3)], 560, 755, 6.2, -62)], "#ffb14a", 3)
        shots = [place([(14 + i * 7, 0), (16 + i * 7, 0)], 560, 755, 6.2, -62) for i in range(5)]
        beam_lines(c, shots, "#ff8a8a", 3)
        beam_lines(c, stroke_words("DEAD", 90, 90, 820, 150), green, 7)
        beam_lines(c, stroke_words("ORBIT", 90, 275, 820, 95), green, 6)
        c.ink(c.rect((0, 1322, 1000, 178)), "#e9e4d2")
        c.ink(c.rect((0, 1322, 1000, 6), (0, 1334, 1000, 2)), "#0f5a38")
        c.ink(c.words("EVERYTHING WE THREW AWAY IS STILL UP THERE.", "sign", 500, 1358, 880, align=0.5), "#0c2a1c")
        c.small("TRUE VECTOR DISPLAY · TURN, THRUST, FIRE, JUMP", 60, 1420, 19, "#0f5a38")
        c.small("© 1981 HALFMOON AMUSEMENTS CO., NEW YORK.  SHOWN: ACTUAL SCREEN, LONG EXPOSURE.", 60, 1456, 13, "#0c2a1c")
        c.ink(crescent(c, 915, 1440, 32), "#0f5a38")
    elif kind == "marquee":
        vector_screen(c)
        beam_lines(c, globe_lines(c, 800, 1160, 860), "#1f9a5c", 1.8, 0.8)
        beam_lines(c, satellite(185, 175, 25, 16), green, 3)
        for wx, wy, r in ((1430, 130, 78), (1510, 290, 40), (1345, 300, 28), (60, 330, 34), (330, 60, 26)):
            beam_lines(c, panel_wreck(c, wx, wy, r), green, 2.8)
        beam_lines(c, stroke_words("DEAD ORBIT", 370, 118, 880, 150), "#8dffb8", 8)
    else:
        w, h = c.w, c.h
        vector_screen(c)
        # A tunnel of squares with the ship in the middle of it.
        frames = [[(w / 2 + sx * w * 0.62 * s, h * 0.62 + sy * h * 0.5 * s) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))] for s in (1, 0.72, 0.5, 0.34, 0.22, 0.14)]
        spokes = [[(w / 2 + sx * w * 0.62, h * 0.62 + sy * h * 0.5), (w / 2 + sx * w * 0.09, h * 0.62 + sy * h * 0.07)] for sx in (-1, 1) for sy in (-1, 1)]
        beam_lines(c, frames + spokes, "#1f9a5c", w * 0.003, 0.7)
        beam_lines(c, satellite(w * 0.74, h * (0.5 if kind == "box" else 0.62), w * (0.03 if kind == "box" else 0.022), 30), green, w * 0.005)
        for wx, wy, r in ((0.2, 0.48, 0.11), (0.84, 0.75, 0.08), (0.14, 0.82, 0.07)):
            beam_lines(c, panel_wreck(c, w * wx, h * wy, w * r), green, w * 0.005)
        beam_lines(c, ship(w * 0.44, h * 0.72, w * 0.014, -55), "#ffffff", w * 0.007)
        beam_lines(c, [place([(-6, -3), (-14, 0), (-6, 3)], w * 0.44, h * 0.72, w * 0.014, -55)], "#ffb14a", w * 0.006)
        beam_lines(c, stroke_words("DEAD", w * 0.1, h * 0.07, w * 0.8, h * 0.15), green, w * 0.012)
        beam_lines(c, stroke_words("ORBIT", w * 0.1, h * 0.25, w * 0.8, h * 0.08), green, w * 0.009)


# Blackout: pinball backglass, hard edges and mirror ink.

def steel_ball(c: Canvas, x: float, y: float, r: float) -> None:
    ball = c.oval((x, y, r, r))
    c.ink(ball, down(y - r, y + r, "#0a1540", "#2c56b4", "#bfe0ff", "#ffffff", "#20183a", "#6a3a6a", "#ff9a5a", "#ffe9a8"))
    # The city bends round the ball.
    boxes: list[Mask] = []
    x_at = -0.95
    while x_at < 0.95:
        wide = float(c.rng.uniform(0.05, 0.13))
        tall = float(c.rng.uniform(0.1, 0.42)) * (1 - x_at * x_at * 0.6)
        foot = y + r * 0.12 + (x_at * x_at) * r * 0.16
        boxes.append(c.rect((x + x_at * r, foot - tall * r, wide * r * 0.9, tall * r + r * 0.05)))
        x_at += wide
    c.ink(both(join(*boxes), ball), "#141236")
    c.ink(minus(ball, c.oval((x - r * 0.05, y - r * 0.06, r * 0.95, r * 0.95))), "#050818", 0.6, blur=r * 0.03, clip=ball)
    c.ink(both(c.blob([(x - r * 0.62, y - r * 0.38), (x - r * 0.3, y - r * 0.72), (x + r * 0.05, y - r * 0.82), (x - r * 0.2, y - r * 0.6), (x - r * 0.5, y - r * 0.24)]), ball), "#ffffff", 0.95, blur=r * 0.012)


def bolt(points: int, c: Canvas, start: Point, end: Point, wide: float) -> list[Point]:
    """A jagged stroke of lightning that narrows to its end."""
    spine: list[Point] = []
    for i in range(points + 1):
        t = i / points
        wild = (1 if i % 2 else -1) * float(c.rng.uniform(0.3, 1)) * math.hypot(end[0] - start[0], end[1] - start[1]) * 0.09 * (0 if i in (0, points) else 1)
        spine.append((start[0] + (end[0] - start[0]) * t + wild, start[1] + (end[1] - start[1]) * t + wild * 0.2))
    left = [(px - wide * (1 - i / points) / 2, py) for i, (px, py) in enumerate(spine)]
    right = [(px + wide * (1 - i / points) / 2, py) for i, (px, py) in enumerate(spine)]
    return left + right[::-1]


def blackout_title(c: Canvas, x: float, y: float, w: float, h: float, turn: float = 0.0) -> None:
    """Sign letters. The power has reached the first five."""
    letters = "BLACKOUT"
    each = w / len(letters)
    for i, letter in enumerate(letters):
        lit = i < 5
        block = c.words(letter, "round", x + i * each + each * 0.04, y, each * 0.92, h)
        c.ink(c.deep(c.grown(block, h * 0.035), h * 0.05, h * 0.07), "#060a22")
        c.ink(c.grown(block, h * 0.03), "#ffd24a" if lit else "#5a6ec0")
        c.ink(c.grown(block, h * 0.012), "#7a1230" if lit else "#0a1030")
        c.ink(block, down(y, y + h, "#fffbe0", "#ffe16b", "#ff9a3c") if lit else down(y, y + h, "#26356e", "#18225a"))
        if lit:
            c.glow(block, "#ff9a3c", h * 0.12, 0.6)
        tube = c.grown(block, -h * 0.085)
        c.ink(tube, "#ffffff" if lit else "#2c3a70", 0.55 if lit else 0.8, blur=h * 0.012)


def city_block(c: Canvas, base: float, low: float, high: float, split: float) -> None:
    """A skyline whose power has failed past `split`."""
    for layer, (tone, lit_tone, share) in enumerate((("#22388a", "#ff9a3c", 0.55), ("#101a4c", "#ffd24a", 0.8))):
        k = 1.0 - layer * 0.35
        roofs, houses = skyline(c, base, low * k, high * k, (55, 120))
        on = c.poly([(0, 0), (split + 60, 0), (split - 60, c.h), (0, c.h)])
        c.ink(roofs, tone)
        c.ink(minus(roofs, on), mix(tone, "#03040c", 0.72))
        c.ink(c.rim(roofs, 2.0), "#5ff2e6", 0.75, clip=on)
        panes = windows(c, houses, (18, 24), share, 0.56)
        c.ink(both(panes, on), lit_tone)
        c.ink(minus(panes, on), "#141a3a")


def blackout(c: Canvas, kind: str) -> None:
    if kind == "poster":
        c.fill(down(0, 1500, "#10093a", "#5a1a78", "#ff4d8a", "#ffb04a"))
        c.ink(c.poly(*rays(500, 560, 1500, 22, 0.05)), "#ffd24a", 0.28)
        dark = c.poly([(610, 0), (1000, 0), (1000, 1500), (390, 1500)])
        c.ink(dark, "#04061a", 0.86)
        city_block(c, 1215, 160, 620, 500)
        c.glow(c.oval((500, 640, 300, 300)), "#5ff2e6", 50, 0.6)
        steel_ball(c, 500, 640, 285)
        strikes = [bolt(9, c, (560, 330), (470, 1190), 46), bolt(6, c, (545, 560), (800, 900), 24), bolt(5, c, (520, 760), (250, 1010), 20)]
        c.ink(c.poly(*strikes), "#5ff2e6", 1, blur=9)
        c.ink(c.grown(c.poly(*strikes), 5), "#0a1030")
        c.ink(c.poly(*strikes), "#fffbe0")
        # The bottom of a real table: slings, flippers and a drain.
        c.ink(c.rect((0, 1200, 1000, 300)), "#0a1030")
        c.ink(c.rect((0, 1200, 1000, 7)), "#5ff2e6")
        for flip in (False, True):
            def at(px: float, py: float) -> Point:
                return (1000 - px if flip else px), py
            bat = c.taper((at(215, 1255), at(415, 1318), 25, 15))
            c.ink(c.grown(bat, 6), "#fff3d0")
            c.ink(bat, down(1230, 1335, "#ffb45a", "#ff6a2a", "#b02a1a"))
            c.ink(c.oval((*at(215, 1255), 11, 11)), "#fff3d0")
            c.ink(c.line([at(0, 1214), at(190, 1278)], wide=8), "#ff6fd0")
        blackout_title(c, 60, 88, 860, 190)
        c.small("EIGHT MILLION PEOPLE.  THREE STEEL BALLS.", 500, 1362, 30, "#ffe16b", 0.5, "bold", 0.1)
        c.small("ONE HAND ON EACH FLIPPER.", 500, 1408, 22, "#5ff2e6", 0.5, "sign", 0.12)
        c.small("© 1986 HALFMOON AMUSEMENTS CO., NEW YORK · FOUR PLAYERS · MULTIBALL", 500, 1458, 14, "#a9b0d8", 0.5)
    elif kind == "marquee":
        c.fill(down(0, 400, "#2a0f5a", "#c2296a", "#ffb04a"))
        c.ink(c.poly(*rays(800, 200, 1200, 30)), "#ffd24a", 0.3)
        c.ink(c.poly([(1090, 0), (1600, 0), (1600, 400), (990, 400)]), "#04061a", 0.88)
        city_block(c, 402, 60, 210, 1040)
        blackout_title(c, 270, 95, 1040, 200)
        steel_ball(c, 142, 205, 110)
        strike = c.poly(bolt(7, c, (1490, 20), (1440, 390), 34))
        c.ink(strike, "#5ff2e6", 1, blur=12)
        c.ink(strike, "#fffbe0")
    else:
        w, h = c.w, c.h
        c.fill(down(0, h, "#ffb04a", "#ff4d8a", "#5a1a78"))
        # Looking down on the playfield: bumpers as city blocks.
        table = c.poly([(w * 0.2, h * 0.24), (w * 0.8, h * 0.24), (w * 1.12, h * 1.05), (-w * 0.12, h * 1.05)])
        c.ink(c.grown(table, w * 0.02), "#ffd24a")
        c.ink(table, down(h * 0.24, h, "#0a1030", "#22388a"))
        for px, py, r in ((0.36, 0.42, 0.085), (0.64, 0.42, 0.085), (0.5, 0.58, 0.105)):
            x, y, r = w * px, h * py, w * r
            c.glow(c.oval((x, y, r, r)), "#ffd24a", r * 0.6, 0.8)
            c.ink(c.oval((x, y + r * 0.35, r * 1.05, r * 0.8)), "#05071a")
            c.ink(c.oval((x, y, r, r * 0.78)), "#f4f1e4")
            c.ink(c.oval((x, y, r * 0.78, r * 0.6)), "#c8285a")
            c.ink(c.poly(burst(x, y, r * 0.2, r * 0.55, 8, squash=0.78)), "#ffe16b")
        for flip in (-1, 1):
            bat = c.taper(((w * (0.5 + flip * 0.36), h * 0.8), (w * (0.5 + flip * 0.1), h * 0.88), w * 0.04, w * 0.024))
            c.ink(c.grown(bat, w * 0.01), "#fff3d0")
            c.ink(bat, "#ff7a2a")
        steel_ball(c, w * 0.55, h * 0.76, w * 0.075)
        blackout_title(c, w * 0.07, h * 0.055, w * 0.84, h * (0.13 if kind == "box" else 0.17))


# Pigeon Post: a giant postage stamp in two inks and a postmark.

PIGEON: list[Point] = [(-0.62, 0.1), (-0.5, 0.03), (-0.35, -0.08), (-0.05, -0.2), (0.25, -0.26), (0.42, -0.42), (0.58, -0.47), (0.72, -0.38), (0.86, -0.3),
                       (0.72, -0.26), (0.66, -0.08), (0.5, 0.16), (0.2, 0.3), (-0.15, 0.3), (-0.5, 0.26), (-0.72, 0.36), (-1.0, 0.5), (-1.02, 0.42), (-1.09, 0.4), (-1.06, 0.32), (-1.1, 0.24), (-1.04, 0.18)]
PIGEON_WING: list[Point] = [(0.28, -0.14), (0.16, -0.5), (-0.1, -0.86), (-0.42, -1.1), (-0.5, -0.98), (-0.62, -0.92), (-0.6, -0.78), (-0.68, -0.68), (-0.58, -0.54),
                            (-0.6, -0.4), (-0.42, -0.24), (-0.12, 0.02), (0.14, 0.08)]


def pigeon(c: Canvas, x: float, y: float, size: float, ink: str, paper: str, letter: str, flip: bool = False, turn: float = 0.0) -> None:
    def at(points: list[Point]) -> list[Point]:
        return place(points, x, y, size, turn, flip)
    far = c.poly(at([(px * 0.9 + 0.22, py * 0.86 - 0.05) for px, py in smooth(PIGEON_WING, steps=4)]))
    c.ink(far, ink)
    c.ink(both(far, c.line(*[at([(-1 + i * 0.06, -1.2), (0.2 + i * 0.06, 0.2)]) for i in range(40)], wide=size * 0.012)), paper)
    body = c.poly(at(smooth(PIGEON, steps=6)))
    c.ink(c.grown(body, size * 0.02), paper)
    c.ink(body, ink)
    wing = c.poly(at(smooth(PIGEON_WING, steps=4)))
    c.ink(c.grown(wing, size * 0.022), paper)
    c.ink(wing, ink)
    feathers = [at([(0.02 - i * 0.03, -0.4 + i * 0.05), (-0.52 - i * 0.022, -1.04 + i * 0.12)]) for i in range(7)]
    c.ink(both(c.line(*feathers, wide=size * 0.014), wing), paper)
    c.ink(both(c.line(*[at([(-0.72, 0.24), (-1.12, 0.22 + i * 0.09)]) for i in range(4)], wide=size * 0.014), body), paper)
    c.ink(c.line(at(arc(0.02, -0.02, 0.3, 0.34, 185, 300, 14)), wide=size * 0.02), paper, clip=wing)
    c.ink(c.oval((*at([(0.6, -0.36)])[0], size * 0.035, size * 0.035)), paper)
    c.ink(c.oval((*at([(0.6, -0.36)])[0], size * 0.017, size * 0.017)), ink)
    c.ink(both(body, c.line(at(arc(0.5, -0.36, 0.22, 0.2, 40, 150, 10)), wide=size * 0.025)), paper)
    envelope = at([(0.78, -0.3), (1.2, -0.38), (1.26, -0.08), (0.84, 0.0)])
    c.ink(c.grown(c.poly(envelope), size * 0.015), ink)
    c.ink(c.poly(envelope), letter)
    c.ink(c.line(at([(0.78, -0.3), (1.03, -0.17), (1.2, -0.38)]), wide=size * 0.018), ink)


def post_title(c: Canvas, x: float, y: float, w: float, h: float, color: str) -> None:
    c.ink(c.words("PIGEON POST", "serif_bold", x, y, w, h), color)


def pigeon_post(c: Canvas, kind: str) -> None:
    paper, ink, blue, sky = "#f3ead2", "#b8322a", "#1f4a7a", "#8fb8c0"
    if kind == "poster":
        c.fill("#2f5a4c")
        # The stamp with its teeth.
        stamp = c.rect((62, 62, 876, 1376))
        holes = [(62 + i * 43.8, y, 13, 13) for i in range(21) for y in (62, 1438)] + [(x, 62 + i * 43, 13, 13) for i in range(33) for x in (62, 938)]
        stamp = minus(stamp, c.oval(*holes))
        c.ink(c.slid(stamp, 8, 11), "#0c2018", 0.55, blur=9)
        c.ink(stamp, paper)
        c.ink(c.rect((112, 112, 776, 1276)), ink)
        c.ink(c.rect((122, 122, 756, 1256)), paper)
        field = c.rect((134, 330, 732, 760))
        c.ink(field, sky)
        c.ink(both(c.rect(*[(134, 330 + i * 14, 732, max(0.6, 9 - i * 0.2)) for i in range(44)]), field), blue, 0.75)
        c.ink(both(c.oval((690, 520, 120, 120)), field), paper)
        roofs, houses = skyline(c, 1090, 60, 330, (44, 84), 134, 860)
        c.ink(both(roofs, field), blue)
        c.ink(both(windows(c, houses, (14, 20), 0.35), field), paper)
        pigeon(c, 455, 770, 330, ink, paper, "#ffffff")
        pigeon(c, 716, 505, 66, blue, paper, "#ffffff")
        c.ink(c.words("PIGEON", "serif_bold", 500, 160, 700, 92, align=0.5), ink)
        c.ink(c.words("AIR MAIL", "serif_bold", 150, 278, tall=30, track=0.1), blue)
        c.ink(c.words("25¢ A PLAY", "serif_bold", 850, 278, tall=30, align=1, track=0.06), blue)
        c.ink(c.words("POST", "serif_bold", 500, 1118, 700, 110, align=0.5), ink)
        c.fit("NEITHER SNOW NOR HAWKS NOR LAUNDRY LINES.", 500, 1256, 696, 25, blue, "serif_bold")
        c.small("HALFMOON AMUSEMENTS CO. · NEW YORK · 1981", 500, 1302, 18, ink, 0.5, "serif_bold", 0.04)
        c.small("FOR ONE OR TWO PLAYERS, TAKING TURNS", 500, 1343, 14, blue, 0.5, "serif_bold", 0.08)
        # A postmark, smudged where the rubber missed.
        cx, cy = 752, 1010
        words = "HALFMOON AMUSEMENTS  ·  "
        mark = join(c.ring(cx, cy, 142, 6), c.ring(cx, cy, 96, 4), *[c.line([(cx - 420 + 12, cy - 60 + i * 30), *[(cx - 420 + j * 14, cy - 60 + i * 30 + 7 * math.sin(j * 0.9)) for j in range(1, 19)]], wide=5) for i in range(5)])
        for i, letter in enumerate(words):
            if letter != " ":
                a = -90 + i * 360 / len(words)
                mark = join(mark, c.words(letter, "sign", cx + 119 * math.cos(math.radians(a)), cy + 119 * math.sin(math.radians(a)) - 12, tall=24 if letter != "·" else 6, align=0.5, turn=a + 90))
        mark = join(mark, c.words("AUG 13", "sign", cx, cy - 40, tall=32, align=0.5), c.words("1981", "sign", cx, cy + 8, tall=36, align=0.5))
        c.ink(both(mark, c.tone(np.clip(c.clouds(60) * 2.2 + 0.25, 0, 1))), "#14121c", 0.88, "multiply")
    elif kind == "marquee":
        c.fill(paper)
        c.ink(c.poly(*[[(i * 80, 0), (i * 80 + 40, 0), (i * 80 + 10, 44), (i * 80 - 30, 44)] for i in range(21)], *[[(i * 80, 356), (i * 80 + 40, 356), (i * 80 + 10, 400), (i * 80 - 30, 400)] for i in range(21)]), ink)
        c.ink(c.poly(*[[(i * 80 + 40, 0), (i * 80 + 80, 0), (i * 80 + 50, 44), (i * 80 + 10, 44)] for i in range(-1, 21, 2)], *[[(i * 80 + 40, 356), (i * 80 + 80, 356), (i * 80 + 50, 400), (i * 80 + 10, 400)] for i in range(-1, 21, 2)]), blue)
        pigeon(c, 185, 235, 140, ink, paper, "#ffffff")
        pigeon(c, 1415, 235, 140, blue, paper, "#ffffff", True)
        post_title(c, 375, 128, 850, 145, ink)
    else:
        w, h = c.w, c.h
        c.fill(sky)
        c.ink(c.rect(*[(0, i * h * 0.03, w, max(0.5, h * 0.02 - i * h * 0.0007)) for i in range(28)]), blue)
        # A roof full of waiting pigeons, and one going home.
        roof = c.rect((0, h * 0.8, w, h * 0.2))
        c.ink(roof, ink)
        c.ink(c.rect((0, h * 0.8, w, h * 0.02)), paper)
        pigeon(c, w * 0.46, h * 0.62, w * 0.36, paper, ink, "#ffffff", turn=-10)
        c.ink(c.rect((w * 0.05, h * 0.07, w * 0.9, h * 0.2)), paper)
        c.ink(c.rect((w * 0.065, h * 0.082, w * 0.87, h * 0.176)), ink)
        post_title(c, w * 0.1, h * 0.115, w * 0.8, h * 0.11, paper)


GAMES: dict[str, Game] = {
    "blackout": Game("BLACKOUT", "Halfmoon Amusements", "1986", blackout),
    "moth_hour": Game("MOTH HOUR", "Halfmoon Amusements", "1984", moth_hour),
    "empty_avenue": Game("EMPTY AVENUE", "Halfmoon Amusements", "1985", empty_avenue),
    "night_watch": Game("NIGHT WATCH", "Halfmoon Amusements", "1983", night_watch),
    "dead_orbit": Game("DEAD ORBIT", "Halfmoon Amusements", "1981", dead_orbit),
    "pigeon_post": Game("PIGEON POST", "Halfmoon Amusements", "1981", pigeon_post),
}
