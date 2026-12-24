#!/usr/bin/env python3
"""Draws the doubloon of chapter 99 as a relief, and what the shader needs from it.

  tools/assets/moby_works_coin.py

Round the border REPUBLICA DEL ECUADOR: QUITO. Within it three summits, "from one a flame; a tower
on another; on the third a crowing cock; while arching over all was a segment of the partitioned
zodiac, the signs all marked with their usual cabalistics, and the keystone sun entering the
equinoctial point at Libra."

art/textures/moby_works_coin/ gets normal.png and tone.png (red: cavities, green: the raised parts
worn bright, blue: lamps in windows), and the same again as normal_you.png and tone_you.png, where the
tower is a taller one. The signs are drawn from the DejaVu Sans typeface.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/textures/moby_works_coin"
N, FINE = 1024, 2 # Finished size, and how much larger it is drawn
S = N * FINE
SERIF = str(ROOT / "art/fonts/serif_bold.ttf")
SIGNS = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
yy, xx = np.mgrid[0:S, 0:S]
X, Y = (xx + 0.5) / S * 2 - 1, 1 - (yy + 0.5) / S * 2 # The coin's edge is at 1. Y is up.
R, A = np.hypot(X, Y), np.arctan2(Y, X)
dice = np.random.default_rng(1851)


def at(x, y): return ((x + 1) / 2 * S, (1 - y) / 2 * S)


def drawn(paint):
    """A mask, 0 to 1, of what `paint` draws in coin coordinates."""
    sheet = Image.new("L", (S, S), 0)
    paint(ImageDraw.Draw(sheet), sheet)
    return np.asarray(sheet, dtype=np.float32) / 255


def shapes(*outlines):
    return drawn(lambda d, _: [d.polygon([at(*p) for p in o], fill=255) for o in outlines])


def raised(mask, height, soft):
    """Rises from the edge of a mask over `soft` of the coin's radius, rounded at the top."""
    inside = distance_transform_edt(mask > 0.5) / (S / 2)
    up = np.clip(inside / soft, 0, 1)
    return height * np.sqrt(1 - (1 - up) ** 2)


def glyph(d_sheet, text, x, y, size, turn, face):
    font = ImageFont.truetype(face, int(size * S / 2))
    tile = Image.new("L", (int(size * S), int(size * S)), 0)
    ImageDraw.Draw(tile).text((tile.width / 2, tile.height / 2), text, font=font, fill=255, anchor="ms" if face == SERIF else "mm")
    tile = tile.rotate(math.degrees(turn), Image.BICUBIC)
    px, py = at(x, y)
    d_sheet.paste(255, (int(px - tile.width / 2), int(py - tile.height / 2)), tile)


def border(_, sheet):
    words = "REPUBLICA DEL ECUADOR: QUITO"
    font = ImageFont.truetype(SERIF, 200)
    widths = [font.getlength(c) + 34 for c in words]
    span = math.radians(292)
    now = math.radians(90 + 146)
    for c, w in zip(words, widths):
        half = span * w / sum(widths) / 2
        now -= half
        glyph(sheet, c, 0.742 * math.cos(now), 0.742 * math.sin(now), 0.16, now - math.pi / 2, SERIF)
        now -= half


def star(x, y, r, points=5, inner=0.42, turn=math.pi / 2):
    return [(x + (r if i % 2 == 0 else r * inner) * math.cos(turn + i * math.pi / points), y + (r if i % 2 == 0 else r * inner) * math.sin(turn + i * math.pi / points)) for i in range(points * 2)]


LOW, HIGH, FIRST, LAST = 0.51, 0.69, math.radians(162), math.radians(18) # The zodiac's band
CELL = (FIRST - LAST) / 6
ZODIAC = "♋♌♍♎♏♐"


def signs(_, sheet):
    for i, c in enumerate(ZODIAC):
        a = FIRST - CELL * (i + 0.5)
        if i in (2, 3): # Room for the sun between these two.
            a += CELL * (0.2 if i == 2 else -0.2)
        r = (LOW + HIGH) / 2
        glyph(sheet, c, r * math.cos(a), r * math.sin(a), 0.15, a - math.pi / 2, SIGNS)


def summit(x, top, half, jag, seed):
    """One Andes peak: height of the relief, where it is, and how high up each point is."""
    rough = np.random.default_rng(seed)
    knots = np.linspace(-1, 1, 41)
    edge = (1 - np.abs(knots)) ** 0.86 + rough.uniform(-jag, jag, 41) * np.minimum(1 - np.abs(knots), 0.25) * 4 * 0.25
    base = -0.40
    across = (X - x) / half
    line = base + np.interp(across, knots, edge, left=-1, right=-1) * (top - base)
    mask = (Y < line) & (Y > base) & (np.abs(across) < 1)
    down = np.clip((top - Y) / (top - base), 0, 1)
    way = np.arctan2(X - x, top + 0.05 - Y) # Ridges run down from the peak.
    ridges = np.zeros_like(X)
    for k, loud in ((5, 1.0), (11, 0.6), (23, 0.35)):
        bends = rough.uniform(0, 6.28)
        ridges += loud * np.abs(np.sin(way * k + bends + np.sin(down * (6 + k) + bends) * 0.55))
    return mask, down, ridges / 1.95


def cock(x, y, s):
    """Crowing, facing left."""
    p = [(-.05, 0), (-.02, .0), (.0, .16), (.10, .2), (.2, .3), (.30, .33), (.44, .27), (.52, .36), (.50, .52), (.40, .66), (.24, .72), (.33, .6), (.30, .52),
         (.18, .50), (.04, .52), (-.06, .62), (-.12, .78), (-.17, .84), (-.30, .93), (-.215, .815), (-.33, .78), (-.23, .745), (-.22, .66), (-.24, .5), (-.2, .36), (-.1, .22), (-.09, .16)]
    comb = [(-.18, .82), (-.17, .92), (-.13, .87), (-.10, .95), (-.07, .86), (-.02, .9), (-.05, .79), (-.12, .76)]
    wattle = [(-.235, .74), (-.28, .68), (-.25, .62), (-.215, .68)]
    feet = [(-.16, -.02), (.05, -.02), (.05, .02), (-.16, .02)]
    return [[(x + px * s, y + py * s) for px, py in part] for part in (p, comb, wattle, feet)]


def curved(points, times=3):
    """Rounds an outline by cutting its corners."""
    for _ in range(times):
        points = [(a[0] * u + c[0] * (1 - u), a[1] * u + c[1] * (1 - u)) for a, c in zip(points, points[1:] + points[:1]) for u in (0.8, 0.2)]
    return points


def flame(x, y, s):
    big = [(-.12, -.03), (-.25, .14), (-.27, .32), (-.20, .46), (-.27, .72), (-.13, .58), (-.08, .56), (-.09, .74), (.0, .92), (.0, 1.1), (.12, .9), (.12, .7), (.07, .54),
           (.14, .56), (.24, .78), (.24, .56), (.20, .44), (.28, .28), (.22, .1), (.12, -.03)]
    return [[(x + px * s, y + py * s) for px, py in big]]


def tower(x, y, s):
    """Round, with battlements and a door."""
    wall = [(-.2, 0), (-.16, .66), (-.24, .72), (-.24, .92), (-.15, .92), (-.15, .84), (-.05, .84), (-.05, .92), (.05, .92), (.05, .84), (.15, .84), (.15, .92), (.24, .92), (.24, .72), (.16, .66), (.2, 0)]
    holes = [[(-.055, 0), (-.055, .2), (0, .27), (.055, .2), (.055, 0)], [(-.03, .42), (-.03, .56), (.03, .56), (.03, .42)]]
    return [[(x + px * s, y + py * s) for px, py in part] for part in [wall]], [[(x + px * s, y + py * s) for px, py in part] for part in holes]


def skyscraper(x, y, s):
    """The other tower. It has setbacks, a mast and a good many windows."""
    steps = [(.27, 0), (.27, .5), (.2, .5), (.2, .86), (.14, .86), (.14, 1.1), (.08, 1.1), (.08, 1.22), (.022, 1.26), (.012, 1.62)]
    wall = [(px, py) for px, py in steps] + [(-px, py) for px, py in reversed(steps)]
    windows = []
    for row in range(22):
        up = 0.07 + row * 0.047
        half = .23 if up < .44 else .165 if up < .8 else .105 if up < 1.04 else 0
        for i in range(int(half * 2 / 0.052)):
            left = -half + 0.013 + i * 0.052
            windows.append([(left, up), (left + .026, up), (left + .026, up + .028), (left, up + .028)])
    return [[(x + px * s, y + py * s) for px, py in wall]], [[(x + px * s, y + py * s) for px, py in o] for o in windows]


def relief(you):
    """Heights, and where a window is lit."""
    h = np.zeros((S, S), dtype=np.float64)
    h += 0.010 * R ** 2 # The field is dished a little.
    # The rim, with its beads.
    rim = np.clip((R - 0.935) / 0.012, 0, 1) * np.clip((1.0 - R) / 0.012, 0, 1)
    h += 0.045 * rim
    turn = (A / (2 * np.pi) * 120) % 1 - 0.5
    beads = np.sqrt(np.clip(1 - (turn / 0.42) ** 2 - ((R - 0.905) / 0.017) ** 2, 0, 1))
    h += 0.03 * beads
    h += raised(drawn(border), 0.034, 0.016)
    h += raised(shapes(star(0, -0.80, 0.05, 8, 0.5)), 0.03, 0.02)
    # The zodiac.
    inside = (R > LOW) & (R < HIGH) & (A < FIRST) & (A > LAST)
    h += raised(inside, 0.012, 0.01)
    lines = ((np.abs(R - LOW) < 0.006) | (np.abs(R - HIGH) < 0.006)) & (A < FIRST) & (A > LAST)
    for i in range(7):
        lines |= (np.abs(A - (FIRST - CELL * i)) * R < 0.005) & (R > LOW) & (R < HIGH)
    h += raised(lines, 0.014, 0.008)
    h += raised(drawn(signs), 0.022, 0.008)
    # The sun is the keystone, on the line between Virgo and Libra.
    sx, sy = 0.0, (LOW + HIGH) / 2
    far, round_ = np.hypot(X - sx, Y - sy), np.arctan2(Y - sy, X - sx)
    rays = far < 0.066 + 0.052 * np.abs(((round_ / (2 * np.pi) * 16) % 1) - 0.5) * 2
    disk = far < 0.058
    h = np.where(rays, np.maximum(h, 0.016) * 0 + 0.02, h)
    h += raised(rays, 0.012, 0.012) + raised(disk, 0.03, 0.05)
    face = shapes([(-.026, sy + .018), (-.010, sy + .018), (-.010, sy + .009), (-.026, sy + .009)], [(.026, sy + .018), (.010, sy + .018), (.010, sy + .009), (.026, sy + .009)], [(-.022, sy - .018), (0, sy - .028), (.022, sy - .018), (0, sy - .036)])
    h -= raised(face, 0.012, 0.006)
    # Three summits, the far one first.
    peaks = [(0.0, 0.17, 0.42, 0.10, 5), (-0.33, 0.05, 0.36, 0.13, 3), (0.34, 0.02, 0.34, 0.12, 8)]
    for i, (x, top, half, jag, seed) in enumerate(peaks):
        mask, down, ridges = summit(x, top, half, jag, seed)
        mask &= R < 0.72
        body = raised(mask, 0.030 + 0.012 * (i > 0), 0.05) + 0.020 * ridges * np.clip(down * 3, 0.25, 1) * mask + 0.014 * down * mask
        h = np.where(mask, np.maximum(h, body + 0.006 * i), h)
    # A lake in the valley between them, and the hills in front.
    lake = (Y < -0.35) & (Y > -0.60) & (R < 0.70)
    waves = 0.004 * np.sin(Y * 210 + 1.5 * np.sin(X * 17))
    h = np.where(lake, 0.010 + waves, h)
    shore = -0.375 + 0.02 * np.sin(X * 14) + 0.012 * np.sin(X * 37 + 1)
    bank = (Y < -0.33) & (Y > shore - 0.03) & (R < 0.70)
    h = np.where(bank, np.maximum(h, 0.03 + 0.006 * np.sin(X * 90)), h)
    # What stands on them.
    fire, bird = flame(-0.33, 0.03, 0.27), cock(0.345, 0.005, 0.27)
    parts = [curved(o) for o in fire + bird[:1]] + bird[1:]
    walls, holes = (skyscraper(0.0, 0.10, 0.235) if you else tower(0.0, 0.155, 0.28))
    h = np.where(shapes(*walls) > 0.5, 0.03, h)
    h += raised(shapes(*parts), 0.034, 0.026) + raised(shapes(*walls), 0.030, 0.03 if not you else 0.018)
    # Feathers on the bird, and tongues in the fire.
    h += shapes(*bird) * 0.0025 * np.sin((X * 0.9 + Y * 0.6) * 170 + 2.0 * np.sin((Y - X) * 40))
    h += shapes(*fire) * 0.006 * np.sin((X + 0.33) * 110 + 2.2 * np.sin(Y * 26))
    h -= raised(shapes(*holes), 0.02, 0.006)
    lit = shapes(holes[70]) if you else np.zeros((S, S), dtype=np.float32)
    # Handled for a while, before it was nailed up.
    h = gaussian_filter(h, 1.5 * FINE / 2)
    nicks = gaussian_filter(dice.normal(size=(S // 4, S // 4)), 1.2)
    nicks = map_coordinates(nicks, [yy / 4, xx / 4], order=1, mode="nearest")
    h += nicks * 0.0005
    return h, lit


def write(you):
    h, lit = relief(you)
    dx = np.gradient(h, axis=1) * (S / 2)
    dy = -np.gradient(h, axis=0) * (S / 2)
    k = 1.0
    normal = np.dstack([-dx * k, -dy * k, np.ones_like(h)])
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    small = lambda x: x.reshape(N, FINE, N, FINE, -1).mean(axis=(1, 3)).squeeze()
    normal = small(normal)
    normal /= np.linalg.norm(normal, axis=2, keepdims=True)
    hollow = sum(np.clip((gaussian_filter(h, s * FINE) - h) * g, 0, 1) for s, g in ((4, 34), (14, 22)))
    proud = np.clip((h - gaussian_filter(h, 10 * FINE)) * 42, 0, 1)
    tone = np.dstack([np.clip(hollow, 0, 1), proud, np.clip(gaussian_filter(lit, 1.5), 0, 1)])
    end = "_you" if you else ""
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.uint8(np.clip(normal * 0.5 + 0.5, 0, 1) * 255)).save(OUT / f"normal{end}.png", optimize=True)
    Image.fromarray(np.uint8(small(tone) * 255)).save(OUT / f"tone{end}.png", optimize=True)
    return small(h), normal, small(tone)


if __name__ == "__main__":
    import sys
    for you in (False, True):
        h, n, tone = write(you)
        if "--look" in sys.argv: # A quick picture of it in light from the upper left.
            light = np.array([-0.5, 0.6, 0.62])
            shade = np.clip(n @ light, 0, 1)[..., None]
            half = light + [0, 0, 1]
            shine = np.clip(n @ (half / np.linalg.norm(half)), 0, 1)[..., None] ** 30
            look = np.array([0.72, 0.48, 0.15]) * (0.25 + 0.75 * shade) * (1 - 0.6 * tone[..., :1]) + shine * [0.5, 0.42, 0.25] + tone[..., 2:] * [1, 0.6, 0.2]
            Image.fromarray(np.uint8(np.clip(look, 0, 1) * 255)).save(f"/tmp/sh/coin{int(you)}.png")
