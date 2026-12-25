#!/usr/bin/env python3
"""Draws the initials that can be gilded in the rare books room: tools/assets/lib_rare_initials.py FONTS

FONTS is a folder with UncialAntiqua-Regular.ttf (Google Fonts, SIL OFL), whose letters are thickened here.
The rest is drawn: spirals of vine packed into the space the letter leaves, a frame, and gold balls outside.
Writes art/grand_library/rare/initials/<letter>.png (red: ink lines, green: white lines, blue: height of the
gesso) and data/grand_library/rare_initials.json.gz, which says which field each dot of a 512 grid is in.
"""
import base64, gzip, json, math, sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[2]
N = 2048
GOLD, LAPIS, VERMILION, GREEN, ROSE = range(5)
# Letter: (which is gold: the letter or the ground, the field outside it, the field inside it)
LETTERS = {"A": ("letter", LAPIS, VERMILION), "D": ("ground", LAPIS, VERMILION), "E": ("letter", VERMILION, LAPIS), "L": ("ground", VERMILION, GREEN),
    "M": ("letter", LAPIS, GREEN), "O": ("ground", ROSE, LAPIS), "Q": ("letter", VERMILION, LAPIS), "S": ("ground", LAPIS, ROSE), "T": ("letter", GREEN, LAPIS)}


def blank(): return Image.new("L", (N, N), 0)
def mask(image): return np.asarray(image) > 127
def xy(x, y): return (x * N, y * N)


def letter_shape(letter, fonts):
    font = ImageFont.truetype(str(fonts / "UncialAntiqua-Regular.ttf"), 1500)
    image = blank(); d = ImageDraw.Draw(image)
    x0, y0, x1, y1 = d.textbbox((0, 0), letter, font=font)
    big = Image.new("L", (x1 - x0 + 40, y1 - y0 + 40), 0)
    ImageDraw.Draw(big).text((20 - x0, 20 - y0), letter, font=font, fill=255)
    room = 0.56 * N
    k = min(room / big.width, room / big.height)
    big = big.resize((round(big.width * k), round(big.height * k)), Image.LANCZOS)
    image.paste(big, ((N - big.width) // 2, (N - big.height) // 2))
    solid = mask(image)
    fat = nd.distance_transform_edt(~solid) < 0.013 * N
    return nd.gaussian_filter(fat.astype(float), 7) > 0.5


def ellipse(d, x, y, a, b_, turn, fill=255):
    points = []
    for i in range(40):
        t = i * math.tau / 40
        u, v = a * math.cos(t), b_ * math.sin(t)
        points.append(xy(x + u * math.cos(turn) - v * math.sin(turn), y + u * math.sin(turn) + v * math.cos(turn)))
    d.polygon(points, fill=fill)


def leaf(d, x, y, turn, size):
    """Three lobes on a short stalk."""
    for side, long in ((-0.75, 0.62), (0.75, 0.62), (0.0, 1.0)):
        a = turn + side
        ellipse(d, x + math.cos(a) * size * long * 0.55, y + math.sin(a) * size * long * 0.55, size * long * 0.55, size * 0.27, a)


def flower(d, x, y, size, petals=5, turn=0.0):
    for i in range(petals):
        a = turn + i * math.tau / petals
        ellipse(d, x + math.cos(a) * size * 0.58, y + math.sin(a) * size * 0.58, size * 0.42, size * 0.3, a)


def draw(letter, fonts):
    gold_part, outside, inside = LETTERS[letter]
    dice = np.random.default_rng(ord(letter))
    yy, xx = np.mgrid[0:N, 0:N] / N
    away = np.maximum(abs(xx - 0.5), abs(yy - 0.5)) # From the middle, squarely
    panel, frame, field = away < 0.40, (away < 0.40) & (away > 0.372), away < 0.372
    rule = (away <= 0.372) & (away > 0.360)
    shape = letter_shape(letter, fonts)
    kind = np.full((N, N), -1, int) # What each dot is to be painted
    part = np.zeros((N, N), int) # Pieces that must not run together
    kind[frame] = GOLD; part[frame] = 1
    kind[rule] = VERMILION if outside != VERMILION else LAPIS; part[rule] = 2
    ground = field & ~rule
    # Where the letter shuts a space in, the ground has its other color.
    closed = nd.label(nd.binary_dilation(shape, iterations=26) == 0)[0]
    outer = closed == closed[int(0.14 * N), int(0.14 * N)]
    near = nd.distance_transform_edt(outer | shape) if not outer.all() else None
    interior = ground & ~shape & ~nd.binary_dilation(outer, iterations=27)
    if gold_part == "ground":
        kind[ground] = GOLD
    else:
        kind[ground] = outside; kind[interior] = inside
    part[ground] = 3; part[interior] = 4
    # Vines fill the largest free circle, again and again
    free = ground & ~nd.binary_dilation(shape, iterations=12)
    stems, leaves, petals, hearts = blank(), blank(), blank(), blank()
    ds, dl, dp, dh = (ImageDraw.Draw(q) for q in (stems, leaves, petals, hearts))
    for turn_no in range(15):
        room = nd.distance_transform_edt(np.pad(free, 1))[1:-1, 1:-1] / N
        at = np.unravel_index(room.argmax(), room.shape)
        r = room[at]; y, x = at[0] / N, at[1] / N
        if r < 0.026: break
        r *= 0.95
        way = 1 if (turn_no % 2 == 0) else -1
        start = dice.uniform(0, math.tau)
        if r > 0.05:
            steps, turns = 90, 1.45
            wide = 0.0085 + 0.02 * r
            points = []
            for i in range(steps + 1):
                t = i / steps
                q = (r - wide) * (1 - 0.72 * t ** 0.9)
                a = start + way * t * turns * math.tau
                points.append((x + math.cos(a) * q, y + math.sin(a) * q))
                w = wide * (1 - 0.35 * t)
                ds.ellipse([*xy(points[-1][0] - w, points[-1][1] - w), *xy(points[-1][0] + w, points[-1][1] + w)], fill=255)
            for i in (18, 32, 45, 58, 70):
                px, py = points[i]
                out = math.atan2(py - y, px - x)
                leaf(dl, px, py, out + (math.pi if i in (18, 32, 45) else 0) - way * 0.75, r * 0.27)
            flower(dp, x, y, r * 0.31, 5, start)
            dh.ellipse([*xy(x - r * 0.09, y - r * 0.09), *xy(x + r * 0.09, y + r * 0.09)], fill=255)
        elif r > 0.034:
            flower(dp, x, y, r * 0.86, 4, start)
            dh.ellipse([*xy(x - r * 0.24, y - r * 0.24), *xy(x + r * 0.24, y + r * 0.24)], fill=255)
        else:
            leaf(dl, x - math.cos(start) * r * 0.7, y - math.sin(start) * r * 0.7, start, r * 1.5)
        free &= (xx - x) ** 2 + (yy - y) ** 2 > (r * 1.03) ** 2
    green = GREEN if GREEN not in (outside, inside) or gold_part == "ground" else ROSE
    for image, color, number in ((leaves, green, 5), (stems, green if gold_part == "ground" else GOLD, 6), (petals, VERMILION if outside != VERMILION else LAPIS, 7), (hearts, GOLD, 8)):
        m = mask(image) & ground
        kind[m] = color; part[m] = number
    kind[shape] = GOLD if gold_part == "letter" else (outside if outside != VERMILION else LAPIS); part[shape] = 9
    if gold_part == "ground": # A colored letter has a heart of another color
        core = nd.distance_transform_edt(shape) > 0.026 * N
        core = nd.binary_opening(core, iterations=6)
        kind[core] = inside; part[core] = 10
    # Gold balls outside, each on hairs of ink
    hairs = blank(); dq = ImageDraw.Draw(hairs)
    balls = blank(); db = ImageDraw.Draw(balls)
    for side in range(4):
        for i, t in enumerate((0.14, 0.32, 0.5, 0.68, 0.86)):
            u, v = t, 0.052 if i % 2 == 0 else 0.066
            for _ in range(side): u, v = 1 - v, u
            size = 0.0165 if i % 2 == 0 else 0.0115
            db.ellipse([*xy(u - size, v - size), *xy(u + size, v + size)], fill=255)
            for k in range(7):
                a = math.atan2(v - 0.5, u - 0.5) + (k - 3) * 0.42
                if abs(abs(u - 0.5) - abs(v - 0.5)) > 0.1: a = (math.pi / 2 * round(a / (math.pi / 2) if False else (math.atan2(v - 0.5, u - 0.5)) / (math.pi / 2))) + (k - 3) * 0.42
                dq.line([*xy(u, v), *xy(u + math.cos(a) * size * 2.3, v + math.sin(a) * size * 2.3)], fill=255, width=5)
            if i in (1, 3):
                w = [(-0.0, 0), (0, 0)]
            inward = (0.5 - u, 0.5 - v)
            ex, ey = (u, 0.1 if v < 0.5 else 0.9) if abs(inward[1]) > abs(inward[0]) else (0.1 if u < 0.5 else 0.9, v)
            bend = [(u + (ex - u) * q / 12 + math.sin(q / 12 * math.pi) * 0.02 * (abs(inward[1]) > abs(inward[0])), v + (ey - v) * q / 12 + math.sin(q / 12 * math.pi) * 0.02 * (abs(inward[1]) <= abs(inward[0]))) for q in range(13)]
            dq.line([c for p in bend for c in xy(*p)], fill=255, width=6)
    m = mask(balls); kind[m] = GOLD; part[m] = 11
    # Fields: pieces of one kind that touch. Specks join the largest neighbor.
    key = np.where(kind >= 0, part * 10 + kind + 1, 0)
    ids = np.zeros((N, N), int); count = 0
    for value in np.unique(key):
        if value == 0: continue
        found, many = nd.label(key == value)
        ids[found > 0] = found[found > 0] + count
        count += many
    areas = np.bincount(ids.ravel())
    small = np.isin(ids, np.nonzero(areas < 1500)[0]) & (ids > 0)
    keep = (ids > 0) & ~small
    nearest = nd.distance_transform_edt(~keep, return_distances=False, return_indices=True)
    ids = np.where(small, ids[tuple(nearest)], ids)
    used = [q for q in np.unique(ids) if q > 0]
    if len(used) > 250: # More than a byte can name: small leaves join their neighbors by color
        raise SystemExit(f"{letter}: {len(used)} fields")
    order = np.zeros(ids.max() + 1, int)
    kinds = [-1]
    for q in used:
        order[q] = len(kinds)
        kinds.append(int(np.bincount(kind[ids == q].clip(0)).argmax()))
    ids = order[ids]
    # Ink where two fields meet
    edge = np.zeros((N, N), bool)
    edge[:, 1:] |= ids[:, 1:] != ids[:, :-1]; edge[1:] |= ids[1:] != ids[:-1]
    ink = (nd.distance_transform_edt(~edge) < 3.2) | (mask(hairs) & (ids == 0))
    inset = nd.distance_transform_edt(~edge)
    gold = np.isin(ids, [i for i, k in enumerate(kinds) if k == GOLD])
    height = np.where(gold, np.clip(inset / 26.0, 0, 1) ** 0.6, 0)
    # White lines: a contour inside every painted field, and three dots here and there on the wide ones
    paint = (ids > 0) & ~gold
    white = paint & (inset > 11) & (inset < 15.5)
    dots = blank(); dd = ImageDraw.Draw(dots)
    step = 0.034
    for j in range(int(1 / step)):
        for i in range(int(1 / step)):
            cx, cy = (i + (0.5 if j % 2 else 0)) * step, j * step
            px, py = int(cx * N), int(cy * N)
            if px < N and py < N and paint[py, px] and inset[py, px] > 27:
                for a in range(3):
                    ox, oy = cx + 0.0045 * math.cos(a * math.tau / 3 - math.pi / 2), cy + 0.0045 * math.sin(a * math.tau / 3 - math.pi / 2)
                    dd.ellipse([*xy(ox - 0.0021, oy - 0.0021), *xy(ox + 0.0021, oy + 0.0021)], fill=255)
    white |= mask(dots)
    shrink = lambda q: np.asarray(Image.fromarray((q * 255).astype("uint8")).resize((1024, 1024), Image.LANCZOS))
    art = np.dstack([shrink(ink), shrink(white), shrink(nd.gaussian_filter(height, 2.0))])
    # On the grid, a line belongs to the field beside it
    grid = ids[2::4, 2::4]
    return art, grid, kinds


def preview(art, grid, kinds):
    colors = np.array([[232, 220, 190], [212, 168, 70], [34, 60, 140], [196, 58, 36], [66, 122, 84], [186, 92, 110]])
    big = np.kron(grid, np.ones((2, 2), int))
    k = np.array(kinds)[big] + 1
    q = colors[k].astype(float)
    q = q * (1 - art[..., 1:2] / 255 * 0.9) + 245 * (art[..., 1:2] / 255 * 0.9)
    q = q * (1 - art[..., :1] / 255 * 0.9) + 30 * (art[..., :1] / 255 * 0.9)
    return Image.fromarray(q.astype("uint8"))


if __name__ == "__main__":
    folder = ROOT / "art/grand_library/rare/initials"; folder.mkdir(parents=True, exist_ok=True)
    book, sheets = {}, []
    for letter in LETTERS:
        art, grid, kinds = draw(letter, Path(sys.argv[1]))
        Image.fromarray(art).save(folder / f"{letter.lower()}.png", optimize=True)
        book[letter] = {"kinds": kinds, "grid": base64.b64encode(grid.astype("uint8").tobytes()).decode()}
        sheets.append(preview(art, grid, kinds)); print(letter, len(kinds) - 1, "fields")
    (ROOT / "data/grand_library/rare_initials.json.gz").write_bytes(gzip.compress(json.dumps(book).encode(), 9, mtime=0))
    models = Image.new("RGB", (512 * 5, 1024), (232, 220, 190))
    for i, q in enumerate(sheets): models.paste(q.resize((512, 512), Image.LANCZOS), (i % 5 * 512, i // 5 * 512))
    models.save(folder / "models.jpg", quality=88)
