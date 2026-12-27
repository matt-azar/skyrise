#!/usr/bin/env python3
"""Makes what the glazier's workshop and the glass gallery show, besides the windows themselves.

  python3 tools/cathedral/glass_workshop.py

  art/pictures/cathedral_glass/shop/   pictures: the light on the easel, fragments, old glass, paper cartoons, a sheet
  data/cathedral/glass_cartoons.json   the drawings on the light table, piece by piece
  art/pictures/cathedral_glass/light.jpg and data/cathedral/glass_light.json
                                       the colored light the windows throw. Run this again after painting windows.
"""
import json
import sys

from glass_windows import *
from glass_signs import *
from glass_photos import SOURCES, fetch
from shapely.ops import split as cut_by

SHOP = OUT / "shop"


def easel():
    """One tall light with three signs of Christ. Some of its pieces are kept back, to be waxed on one at a time."""
    w, h = 0.86, 2.06
    g = Glass(w, h, 480, seed=5)
    light = blob([(0.03, 0.03, 1), (0.03, 1.5), (0.12, 1.8), (0.43, 2.03, 1), (0.74, 1.8), (0.83, 1.5), (0.83, 0.03, 1)])
    g.clip = light
    field = border(g, light, 0.045, ("ruby", "gold", "green", "gold"), sign=small_cross)
    g.clip = field
    g.shape(field, "blue", 0.12, diaper=rinceau(0.08))
    for y, sign, color in ((0.42, pelican, "green"), (1.0, lamb, "ruby"), (1.6, dove, "deep")):
        g.shape(ellipse(0.43, y, 0.285), "gold", cuts=[((0.43 - 1, y - 0.6), (0.43 + 1, y + 0.6)), ((0.43 - 1, y + 0.6), (0.43 + 1, y - 0.6))])
        disc = g.shape(ellipse(0.43, y, 0.255), color, 0.1, diaper=rinceau(0.05))
        g.clip = disc.intersection(field)
        sign(g, At(0.43, y, 0.5))
        g.clip = field
    full = g.finish()
    # The kept pieces: the largest white ones of the signs, from the bottom up.
    ids = g.ids[OVER // 2::OVER, OVER // 2::OVER]
    size = np.bincount(ids.ravel(), minlength=len(g.pieces))
    ys = np.arange(ids.shape[0])[:, None] * np.ones_like(ids)
    middle = np.bincount(ids.ravel(), ys.ravel(), len(g.pieces)) / np.maximum(size, 1)
    white = [i for i, (c, _) in enumerate(g.pieces) if c in ("milk", "brown") and size[i] > 700]
    kept = sorted(sorted(white, key=lambda i: -size[i])[:KEPT], key=lambda i: -middle[i])
    mask = np.zeros(ids.shape, np.uint8)
    for k, i in enumerate(kept):
        mask[ndimage.binary_dilation(ids == i, iterations=2) & np.isin(ids, [i] + [j for j in range(len(size)) if j not in kept])] = 20 * (k + 1)
    full.save(SHOP / "easel.jpg", quality=84)
    Image.fromarray(mask).save(SHOP / "easel_kept.png", optimize=True)
    print("easel", full.size, len(kept), "kept back")


KEPT = 8 # As many as CathedralGlassEasel.PIECES
MUSEUM = "https://openaccess-cdn.clevelandart.org/"


def fragments():
    """A panel leaded up from pieces of old windows, to be looked at through the lens."""
    g = Glass(0.9, 0.62, 1100, lead=0.006, seed=14)
    whole = rect(0, 0, 0.9, 0.62)
    g.shape(whole, "white")
    dice = np.random.default_rng(3)
    seeds = [(0.075 + 0.15 * i + dice.uniform(-0.02, 0.02), 0.08 + 0.155 * j + dice.uniform(-0.02, 0.02)) for j in range(4) for i in range(6)]
    from shapely.geometry import MultiPoint
    from shapely.ops import voronoi_diagram
    cells = [q.intersection(whole) for q in voronoi_diagram(MultiPoint(seeds), whole).geoms]
    names = ["blue", "ruby", "white", "gold", "green", "milk", "plum", "deep", "ice", "amber", "sky", "milk"]
    patterns = [rinceau(0.06), lozenge(0.04), scales(0.04), rinceau(0.05), stars(0.05), frost(0.07), ripples(0.04)]
    spots = {}
    for q in cells:
        near = min(range(len(seeds)), key=lambda k: Point(seeds[k]).distance(q.centroid))
        if near in PIECES:
            name, x, y, half, find = PIECES[near]
            x0, y0, x1, y1 = q.bounds
            up = (y1 - y0) / (x1 - x0)
            g.clip = q
            set_glass(g, x0, y0, x1, y1, name, (x - half, y - half * up, x + half, y + half * up), q, light=0.3)
            if find:
                spots[find] = [round(c, 3) for c in q.centroid.coords[0]]
        else:
            g.clip = q
            g.shape(q, names[(near * 7) % len(names)], diaper=patterns[near % len(patterns)])
    g.clip = whole
    g.finish().save(SHOP / "fragments.jpg", quality=86)
    print("fragments", spots)


# Which piece is what: the source, the middle of the part and half its width in a copy 1280 wide, and what the lens finds.
PIECES = {
    1: ("jeremiah", 705, 390, 150, "name"), 4: ("leoben_magi", 490, 340, 130, ""), 6: ("leoben_annunciation", 480, 560, 130, ""), 9: ("crucified", 790, 1680, 110, "grapes"), 10: ("solomon", 640, 720, 105, "king"),
    12: ("angel_roundel", 640, 330, 150, ""), 14: ("gethsemane", 1060, 145, 62, ""), 15: ("catherine", 400, 1880, 120, ""), 17: ("jacob", 780, 560, 120, "camel"), 19: ("irissarry_baptism", 645, 545, 95, "dove"),
    21: ("elijah", 270, 690, 130, ""), 22: ("george", 620, 720, 210, ""), 3: ("elijah", 700, 780, 150, ""), 23: ("gethsemane", 860, 380, 60, ""),
}


def disc_of(name, source, x, y, r, size, **k):
    """A round window, cut out of its photograph."""
    im = glass_of(source, (x - r, y - r, x + r, y + r), (size, size), **k)
    yy, xx = np.mgrid[0:size, 0:size]
    out = np.asarray(im).copy()
    out[np.hypot(xx - size / 2, yy - size / 2) > size / 2 - 1] = 4
    Image.fromarray(out).save(SHOP / f"{name}.jpg", quality=84)


def old_glass():
    """The panels hung in the loft, the rounds between them, the puzzle in the gallery and the two panels in its case."""
    for name, source in (("mary", "hang_mary"), ("angel", "angel_trumpet"), ("family", "hang_family"), ("baptist", "hang_baptist"), ("augustine", "hang_augustine")):
        glass_of(source, "all", (400, 988), light=0.28).save(SHOP / f"hang_{name}.jpg", quality=80)
    disc_of("round_angel", "angel_roundel", 640, 645, 610, 320, light=0.3)
    disc_of("round_jeremiah", "jeremiah", 648, 660, 535, 320, light=0.3)
    disc_of("round_george", "george", 645, 655, 535, 320, light=0.3)
    disc_of("roundel", "obersteigen_supper", 652, 880, 590, 620, light=0.28)
    both = Image.new("RGB", (832, 592), (8, 8, 9))
    for i, source in enumerate(("leoben_annunciation", "leoben_magi")):
        both.paste(glass_of(source, "all", (400, 592), light=0.3), (432 * i, 0))
    both.save(SHOP / "leoben.jpg", quality=84)
    paper("cartoon_supper", "supper_cartoon", (740, 991))
    paper("cartoon_nativity", "granville_cartoon", (640, 995))


def lamb_roundel():
    """The roundel in the kiln."""
    g = Glass(0.62, 0.62, 720, lead=0.006, seed=9)
    c = 0.31
    g.clip = ellipse(c, c, 0.305)
    g.shape(g.clip, "gold", cuts=[((c - math.cos(a), c - math.sin(a)), (c + math.cos(a), c + math.sin(a))) for a in np.radians((22, 67, 112, 157))])
    for i in range(24):
        a = math.radians(15 * i)
        small_cross(g, At(c + 0.279 * math.cos(a), c + 0.279 * math.sin(a), 0.03))
    disc = g.shape(ellipse(c, c, 0.25), "ruby", 0.08, diaper=rinceau(0.05))
    g.clip = disc
    lamb(g, At(c, c, 0.5))
    g.clip = ellipse(c, c, 0.31)
    g.finish().save(SHOP / "lamb.jpg", quality=84)


def stages():
    """The Lamb of God four times: drawn, cut, painted, leaded."""
    w, h = 0.5, 0.62
    strip = Image.new("RGB", (4 * 300, 372))
    for step in range(4):
        g = Glass(w, h, 600, seed=5)
        g.shape(rect(0, 0, w, h), "blue", 0.12, diaper=rinceau(0.08))
        g.shape(rect(0, 0, w, 0.11), "green", 0.12, mix=("leaf",))
        lamb(g, At(0.255, 0.29, 0.5))
        if step == 1:
            g.paint[:] = 1
        a = np.asarray(g.finish(), np.float32)
        ids = g.ids[::OVER, ::OVER]
        edge = np.zeros(ids.shape, bool)
        edge[:, 1:] |= ids[:, 1:] != ids[:, :-1]
        edge[1:] |= ids[1:] != ids[:-1]
        paper = np.array([222, 208, 172], np.float32)
        if step == 0:
            ink = np.maximum(ndimage.binary_dilation(edge), (1 - g.paint[::OVER, ::OVER]) * 0.6)
            a = paper * (1 - ink[..., None] * 0.82)
        elif step < 3: # Loose pieces on white cloth.
            gap = ndimage.binary_dilation(edge, iterations=3)
            a = np.where(gap[..., None], np.array([232, 229, 216], np.float32), np.clip(a * 1.05, 0, 255))
        strip.paste(Image.fromarray(a.astype(np.uint8)).resize((300, 372), Image.LANCZOS), (300 * step, 0))
    strip.save(SHOP / "stages.jpg", quality=84)


def paper(name, source, size):
    """A glazier's drawing at full size, on paper."""
    x0, y0, x1, y1 = SOURCES[source]["parts"]["sheet"]
    im = fetch(source)
    k = im.width / 1280
    im = im.crop([int(q * k) for q in (x0, y0, x1, y1)]).resize(size, Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    a = a * 0.45 + a.mean(-1, keepdims=True) * 0.55 # Old tracing paper is very yellow.
    a = np.clip((a - np.percentile(a, 0.5)) / (np.percentile(a, 97) - np.percentile(a, 0.5)), 0, 1) ** 1.25 * np.array([0.93, 0.88, 0.76])
    Image.fromarray((a * 255).astype(np.uint8)).save(SHOP / f"{name}.jpg", quality=80)


def sheet():
    """The streaks and bubbles of a sheet of hand-blown glass, as grays that repeat."""
    dice = np.random.default_rng(2)
    def noise(fx, fy, octave):
        spectrum = np.fft.fft2(dice.normal(0, 1, (512, 512)))
        y, x = np.meshgrid(np.fft.fftfreq(512) * 512, np.fft.fftfreq(512) * 512, indexing="ij")
        q = np.fft.ifft2(spectrum * np.exp(-((x / fx) ** 2 + (y / fy) ** 2))).real
        return q / q.std()
    a = 0.78 + 0.055 * noise(26, 3, 1) + 0.05 * noise(5, 4, 2) + 0.02 * noise(90, 60, 3)
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for _ in range(90):
        x, y, r = dice.integers(6, 506), dice.integers(6, 506), dice.choice([1, 1, 2, 3])
        d.ellipse([x - r * 2, y - r, x + r * 2, y + r], outline=225, fill=175)
    im.save(SHOP / "sheet.jpg", quality=86)


# --- The light table's drawings

def ground_of(g, area, color="blue", color2="deep", cells=0.36):
    """A plain ground cut in broad pieces, with a colored edge."""
    g.shape(area, "gold", cuts=[((0, y), (1.66, y)) for y in (0.4, 0.8, 1.2, 1.6, 2.0)])
    g.shape(area.buffer(-0.055), color, cells)
    return area.buffer(-0.055)


def medal(g, x, y, r, color, rim="ruby"):
    """A roundel to stand a sign in."""
    g.shape(ellipse(x, y, r), rim, cuts=[((x - 1, y - 1), (x + 1, y + 1)), ((x - 1, y + 1), (x + 1, y - 1)), ((x, 0), (x, 1)), ((0, y), (1, y))])
    g.shape(ellipse(x, y, r * 0.86), color, cuts=[((x, 0), (x, 1)), ((0, y), (1, y))])


ONE = 0.83 # The middle of the whole window, and of its two lights.
SIDES = (0.455, 1.205)
FOIL = (0.83, 2.09)


def t_cross(g, area):
    ground_of(g, area)
    for i in range(16):
        g.shape(wedge(ONE, 1.28, 0.2, 1.5, 22.5 * i + 5, 22.5 * i + 17.5, 3).intersection(area.buffer(-0.055)), "sky" if i % 2 else "ice", cuts=[((0, 1.8), (1, 1.8))])
    for x in SIDES: # One cross to each light
        g.shape(affinity.translate(affinity.scale(latin(0.2, 0.24, 0.62, 0.11), 1.45, 1.45, origin=(0, 0)), x, 1.05), "gold", cuts=[((0, 1.24), (1, 1.24)), ((0, 1.4), (1, 1.4)), ((0, 0.7), (1, 0.7)), ((0, 0.4), (1, 0.4))])
        g.shape(ellipse(x, 1.3, 0.1), "ruby")
    cross(g, At(*FOIL, 0.62))


def t_chi_rho(g, area):
    ground_of(g, area, "ruby")
    for x in SIDES:
        medal(g, x, 1.22, 0.33, "blue", "straw")
        chi_rho(g, At(x, 1.22, 0.6), sides=False)
        medal(g, x, 0.52, 0.29, "green", "straw")
    g.shape(affinity.translate(letters("A", 0.3), SIDES[0], 0.52), "milk")
    g.shape(affinity.translate(letters("Ω", 0.3, "garamond"), SIDES[1], 0.52), "milk")
    cross(g, At(*FOIL, 0.62), "gold", "blue")


def t_lamb(g, area):
    ground_of(g, area, "blue")
    for x, flip in zip(SIDES, (False, True)):
        g.shape(blob([(x - 0.4, 0.0, 1), (x - 0.4, 0.55), (x, 0.66), (x + 0.4, 0.55), (x + 0.4, 0.0, 1)]).intersection(area.buffer(-0.055)), "green", 0.26, mix=("leaf",))
        lamb(g, At(x + (0.02 if not flip else -0.02), 0.93, 0.74, flip))
        g.shape(star(x, 1.55, 0.1, 8), "straw")
    cross(g, At(*FOIL, 0.62), "gold", "blue")


def t_dove(g, area):
    ground_of(g, area, "deep")
    for x in SIDES:
        for i in range(18):
            g.shape(wedge(x, 1.12, 0.1, 0.6, 20 * i + 3, 20 * i + 17, 3).intersection(rect(x - 0.32, 0.3, x + 0.32, 1.8)).intersection(area.buffer(-0.055)), "gold" if i % 2 else "straw")
        dove(g, At(x, 1.12, 0.74), True, False)
        for dx, y in ((-0.17, 0.42), (0, 0.32), (0.17, 0.42)):
            g.shape(blob([(x + dx, y + 0.15, 1), (x + dx + 0.05, y + 0.03), (x + dx, y - 0.05), (x + dx - 0.05, y + 0.03)]), "ruby")
    cross(g, At(*FOIL, 0.62))


def t_lily(g, area):
    ground_of(g, area, "blue")
    for x, flip in zip(SIDES, (False, True)):
        lily(g, At(x, 0.94, 1.02, flip))
        g.shape(blob([(x - 0.13, 0.42, 1), (x - 0.17, 0.3), (x - 0.1, 0.18), (x - 0.12, 0.14, 1), (x + 0.12, 0.14, 1), (x + 0.1, 0.18), (x + 0.17, 0.3), (x + 0.13, 0.42, 1)]), "ruby", cuts=[((0, 0.36), (1, 0.36)), ((0, 0.22), (1, 0.22))])
    g.shape(star(*FOIL, 0.22, 6), "gold")


def t_star(g, area):
    field = ground_of(g, area, "night")
    hills = blob([(0.0, 0.0, 1), (0.0, 0.42), (0.35, 0.52), (0.83, 0.4), (1.3, 0.54), (1.66, 0.42), (1.66, 0.0, 1)]).intersection(field)
    g.shape(hills, "green", 0.3, mix=("leaf", "sea"))
    for x, y, w, h in ((0.24, 0.42, 0.16, 0.2), (0.42, 0.46, 0.2, 0.3), (0.62, 0.42, 0.12, 0.16), (1.0, 0.42, 0.14, 0.18), (1.18, 0.46, 0.22, 0.26), (1.4, 0.44, 0.13, 0.2)): # Bethlehem
        g.shape(rect(x - w / 2, y, x + w / 2, y + h).intersection(field), "milk")
        g.shape(ellipse(x, y + h, w / 2, w * 0.42).intersection(rect(0, y + h, 2, 3)).intersection(field), "straw")
        g.shape(rect(x - 0.025, y + 0.03, x + 0.025, y + 0.11), "deep")
    for x in SIDES:
        star_of_bethlehem(g, At(x, 1.36, 0.8))
    for x, y in ((0.2, 1.1), (0.7, 1.0), (0.95, 1.05), (1.46, 1.12), (0.24, 1.5), (1.42, 1.5)):
        g.shape(star(x, y, 0.045, 6, 0.5).intersection(field), "ice")
    g.shape(star(*FOIL, 0.2, 8), "straw")


def t_keys(g, area):
    ground_of(g, area, "blue")
    for x in SIDES:
        medal(g, x, 1.2, 0.33, "ruby", "milk")
        medal(g, x, 0.5, 0.28, "green", "milk")
        keys(g, At(x, 1.2, 0.62))
    for x, flip in zip(SIDES, (False, True)):
        SIGNS["fish"](g, At(x, 0.52, 0.5, flip)) # He was a fisherman
    cross(g, At(*FOIL, 0.62))


def t_chalice(g, area):
    ground_of(g, area, "ruby")
    for x in SIDES:
        for i in range(12):
            g.shape(wedge(x, 1.3, 0.12, 0.36, 30 * i + 5, 30 * i + 25, 3).intersection(area.buffer(-0.055)), "straw" if i % 2 else "gold")
        chalice(g, At(x, 1.02, 1.1), True)
        for s in (-1, 1): # Grapes
            for row, n in enumerate((3, 2, 1)):
                for k in range(n):
                    g.shape(ellipse(x + s * 0.2 + (k - (n - 1) / 2) * 0.075, 0.38 - 0.065 * row, 0.04), "plum")
            g.shape(ellipse(x + s * 0.2, 0.455, 0.09, 0.04, s * 20), "leaf")
    cross(g, At(*FOIL, 0.62), "gold", "blue")


def t_quarries(g, area):
    size, b = 0.21, 0.15
    for j in range(16):
        for i in range(9):
            x, y = 0.09 + (i - 0.5 + (j % 2) * 0.5) * size, (j - 0.5) * b + 0.06
            q = Polygon([(x, y - b), (x + size / 2, y), (x, y + b), (x - size / 2, y)])
            if q.intersects(area):
                g.shape(q, ("blue", "white", "ruby", "white", "gold", "white")[(i + j * 2) % 6])


def t_blank(g, area):
    g.shape(area, "white")


TABLE = [("cross", "Two crosses", t_cross), ("chi_rho", "Chi-Rho, Alpha and Omega", t_chi_rho), ("lamb", "The Lamb of God", t_lamb), ("dove", "The dove", t_dove), ("lily", "Lilies for Mary", t_lily),
    ("star", "The star over Bethlehem", t_star), ("keys", "The keys of Peter", t_keys), ("chalice", "Chalice and bread", t_chalice), ("quarries", "Plain quarries", t_quarries), ("blank", "Cut your own", t_blank)]


def whole_pieces(p):
    """Cuts a piece with a hole in it, so that its outline is one line."""
    if not p.interiors:
        return [p]
    c = Polygon(p.interiors[0]).centroid
    x0, y0, x1, y1 = p.bounds
    blade = LineString([(x0 - 1, c.y), (x1 + 1, c.y)])
    return [r for q in cut_by(p, blade).geoms if isinstance(q, Polygon) for r in whole_pieces(q)]


def table():
    w, h = size_of("tri")
    lights, foils = openings("tri")
    area = unary_union([widened(q, 0.006) for q in lights + foils])
    out = []
    for id, name, draw in TABLE:
        g = Cartoon(w, h, 3)
        g.clip = area
        draw(g, area)
        pieces = []
        for p, color in g.pieces:
            for q in whole_pieces(p.simplify(0.0016)):
                q = q.buffer(0)
                for r in getattr(q, "geoms", [q]):
                    if isinstance(r, Polygon) and r.area > 2.2e-4 and r.buffer(-0.0035).area > 0:
                        pieces.append([color, [round(c, 4) for xy in list(r.exterior.coords)[:-1] for c in xy]])
        lines_ = [[round(k, 4), [round(c, 3) for xy in l.simplify(0.002).coords for c in xy]] for l, k in g.lines if l.length > 0.012]
        out.append({"id": id, "name": name, "pieces": pieces, "lines": lines_})
        print(id, len(pieces), "pieces", len(lines_), "lines")
    path = ROOT / "data/cathedral/glass_cartoons.json"
    path.parent.mkdir(exist_ok=True)
    shape = [[round(c, 4) for xy in q.exterior.coords[:-1] for c in xy] for q in lights + foils]
    colors = {k: "%02x%02x%02x" % v for k, v in COLORS.items()}
    path.write_text(json.dumps({"size": [round(w, 4), round(h, 4)], "openings": shape, "colors": colors, "cartoons": out}, separators=(",", ":")) + "\n")


# --- The light that comes in

def light():
    """A sheet of soft copies of the windows, and where their light falls: on floors, and round the piers that face them."""
    from cathedral_kit import PIERS, MIDDLE, SOUTH_LINE, NORTH_LINE, CROSS_WEST, CROSS_EAST, GALLERY, TRANSEPT_LINES
    from PIL import ImageFilter
    south = [-18.325, -14.975] + [(a + b) / 2 for a, b in zip(PIERS, PIERS[1:])] + [12.4, 17.65]
    chapels = [(a + b) / 2 for a, b in zip(TRANSEPT_LINES, TRANSEPT_LINES[1:])]
    names = [n for n in NAMES if n != "gallery_6"]
    cell, columns = 128, 8
    rows = math.ceil(len(names) / columns)
    atlas = Image.new("RGB", (cell * columns, cell * rows))
    where = {}
    for i, name in enumerate(names):
        im = Image.open(OUT / f"{name}.jpg").convert("RGB")
        soft = {"rose": 2.2, "east": 2.4, "north": 2.2}.get(name, 3.2)
        im = im.resize((cell - 16, cell - 16), Image.LANCZOS)
        tile = Image.new("RGB", (cell, cell))
        tile.paste(im, (8, 8))
        tile = tile.filter(ImageFilter.GaussianBlur(soft))
        a = np.asarray(tile, np.float32)
        gray = a.mean(-1, keepdims=True)
        a = np.clip((gray + (a - gray) * 1.5) * 1.5, 0, 255)
        y, x = np.mgrid[0:cell, 0:cell] / (cell - 1) * 2 - 1
        a *= (np.clip((1 - np.maximum(abs(x), abs(y))) * 9, 0, 1) ** 1.2)[..., None]
        cx, cy = i % columns, i // columns
        atlas.paste(Image.fromarray(a.astype(np.uint8)), (cx * cell, cy * cell))
        where[name] = (cx / columns, cy / rows, (cx + 1) / columns, (cy + 1) / rows)
    atlas.save(OUT / "light.jpg", quality=88)
    quads = []
    # Corners in the order of the picture: lower left, lower right, upper right, upper left, as seen from inside.
    def pool(name, corners, strength):
        quads.append({"uv": [round(q, 5) for q in where[name]], "at": [[round(c, 3) for c in q] for q in corners], "strength": strength})
    e = 0.012
    for i, x in enumerate(south):
        n = i + 1
        lean = 0.35
        pool(f"aisle_{n}", [(x + 0.95 + lean * 0.6, e, 14.3), (x - 0.95 + lean * 0.6, e, 14.3), (x - 1.0 + lean * 2, e, 11.7), (x + 1.0 + lean * 2, e, 11.7)], 0.5)
        if 1 < n < 10:
            pool(f"high_{n}", [(x + 1.4, e, 9.2), (x - 1.4, e, 9.2), (x - 1.5 + lean, e, 6.0), (x + 1.5 + lean, e, 6.0)], 0.34)
        if n > 2 and n not in (6, 9):
            pool(f"gallery_{n}", [(x + 0.8, GALLERY + e, 14.2), (x - 0.8, GALLERY + e, 14.2), (x - 0.8 + lean, GALLERY + e, 12.0), (x + 0.8 + lean, GALLERY + e, 12.0)], 0.3)
    for i, z in enumerate(chapels):
        pool(f"chapel_{i + 1}", [(19.2, e, z + 0.95), (19.2, e, z - 0.95), (16.3, e, z - 0.7), (16.3, e, z + 1.2)], 0.5)
    pool("east_aisle", [(19.2, e, 14.1), (19.2, e, 12.3), (16.2, e, 12.4), (16.2, e, 14.4)], 0.5)
    pool("east", [(15.6, e, MIDDLE + 2.3), (15.6, e, MIDDLE - 2.3), (9.8, e, MIDDLE - 2.5), (9.8, e, MIDDLE + 2.5)], 0.42)
    pool("north", [(10.4, e, -10.8), (14.4, e, -10.8), (14.6, e, -4.6), (10.2, e, -4.6)], 0.42)
    pool("rose", [(-11.2, e, MIDDLE - 2.5), (-11.2, e, MIDDLE + 2.5), (-5.2, e, MIDDLE + 2.5), (-5.2, e, MIDDLE - 2.5)], 0.5)
    # Sleeves of light on the piers, which face south.
    sleeves = []
    for i, x in enumerate([-16.65] + PIERS[:-1]):
        n = min(i + 2, 8)
        sleeves.append({"uv": [round(q, 5) for q in where[f"aisle_{n}"]], "at": [x, SOUTH_LINE], "low": 0.6, "high": 2.3, "r": 0.445, "strength": 0.34})
        sleeves.append({"uv": [round(q, 5) for q in where[f"high_{n}"]], "at": [x, NORTH_LINE], "low": 0.5, "high": 2.3, "r": 0.445, "strength": 0.3})
    path = ROOT / "data/cathedral/glass_light.json"
    path.write_text(json.dumps({"quads": quads, "sleeves": sleeves}, separators=(",", ":")) + "\n")
    print("light:", len(quads), "pools", len(sleeves), "piers", atlas.size)


if __name__ == "__main__":
    SHOP.mkdir(parents=True, exist_ok=True)
    todo = {"easel": easel, "fragments": fragments, "lamb": lamb_roundel, "old": old_glass, "sheet": sheet, "stages": stages, "table": table, "light": light}
    for name in sys.argv[1:] or todo:
        todo[name]()
