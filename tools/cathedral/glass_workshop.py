#!/usr/bin/env python3
"""Makes what the glazier's workshop and the glass gallery show, besides the windows themselves.

  python3 tools/cathedral/glass_workshop.py

  art/pictures/cathedral_glass/shop/   pictures: the light on the easel, fragments, the broken roundel, paper cartoons, a sheet
  data/cathedral/glass_cartoons.json   the drawings on the light table, piece by piece
  art/pictures/cathedral_glass/light.jpg and data/cathedral/glass_light.json
                                       the colored light the windows throw. Run this again after painting windows.
"""
import json
import sys

from glass_windows import *
from shapely.ops import split as cut_by

SHOP = OUT / "shop"


def easel():
    """One tall light of three birds. Some of its pieces are kept back, to be waxed on one at a time."""
    w, h = 0.86, 2.06
    g = Glass(w, h, 480, seed=5)
    light = blob([(0.03, 0.03, 1), (0.03, 1.5), (0.12, 1.8), (0.43, 2.03, 1), (0.74, 1.8), (0.83, 1.5), (0.83, 0.03, 1)])
    g.clip = light
    field = border(g, light, 0.045, ("ruby", "gold", "green", "gold"), sign=small_fish)
    g.clip = field
    g.shape(field, "blue", 0.12, diaper=rinceau(0.08))
    for y, kind, f in ((0.2, "puffin", False), (0.74, "gannet", True), (1.28, "tern", False)):
        g.shape(limb([(0.1, y - 0.01), (0.43, y + 0.015), (0.76, y - 0.01)], [0.05, 0.06]), "stone")
        seabird(g, At(0.43, y, 0.5 if kind != "puffin" else 0.54, f), kind)
    full = g.finish()
    # The kept pieces: the largest ones of the birds, from the bottom up.
    ids = g.ids[OVER // 2::OVER, OVER // 2::OVER]
    size = np.bincount(ids.ravel(), minlength=len(g.pieces))
    ys = np.arange(ids.shape[0])[:, None] * np.ones_like(ids)
    middle = np.bincount(ids.ravel(), ys.ravel(), len(g.pieces)) / np.maximum(size, 1)
    birds = [i for i, (c, _) in enumerate(g.pieces) if c in ("milk", "night", "white", "ice") and size[i] > 2600]
    kept = sorted(sorted(birds, key=lambda i: -size[i])[:9], key=lambda i: -middle[i])
    mask = np.zeros(ids.shape, np.uint8)
    for k, i in enumerate(kept):
        mask[ndimage.binary_dilation(ids == i, iterations=2) & np.isin(ids, [i] + [j for j in range(len(size)) if j not in kept])] = 20 * (k + 1)
    full.save(SHOP / "easel.jpg", quality=84)
    Image.fromarray(mask).save(SHOP / "easel_kept.png", optimize=True)
    print("easel", full.size, len(kept), "kept back")


def fragments():
    """A panel leaded up from broken bits by somebody long ago, with a few things worth finding under the lens."""
    g = Glass(0.9, 0.62, 1100, lead=0.006, seed=14)
    whole = rect(0, 0, 0.9, 0.62)
    names = ["blue", "ruby", "white", "gold", "green", "milk", "plum", "deep", "white", "amber", "sky", "milk"]
    g.shape(whole, "white", 0.1, rough=True, mix=names, diaper=None)
    dice = np.random.default_rng(3)
    seeds = [(0.075 + 0.15 * i + dice.uniform(-0.02, 0.02), 0.08 + 0.155 * j + dice.uniform(-0.02, 0.02)) for j in range(4) for i in range(6)]
    from shapely.geometry import MultiPoint
    from shapely.ops import voronoi_diagram
    cells = [q.intersection(whole) for q in voronoi_diagram(MultiPoint(seeds), whole).geoms]
    patterns = [rinceau(0.06), lozenge(0.04), scales(0.04), None, stars(0.05), None, ripples(0.04)]
    def lay(i, q, color, draw=None):
        g.clip = q
        g.shape(q, color, diaper=patterns[i % len(patterns)] if draw is None else None)
        if draw:
            draw(q.centroid.x, q.centroid.y)
        g.clip = whole
    def mouse(x, y): # Eating the lead.
        m = At(x, y, 0.07)
        g.brush(m(blob([(-0.5, -0.2), (-0.3, 0.2), (0.1, 0.3), (0.4, 0.1), (0.62, -0.08, 1), (0.4, -0.22), (0, -0.28)])), 0.75)
        g.brush(m(ellipse(0.25, 0.32, 0.13)), 0.8)
        g.line(m([(-0.48, -0.15), (-0.8, 0.1), (-0.95, -0.15), (-1.15, 0.05)]), 0.004, 0.8)
        g.scratch(m(ellipse(0.42, 0.06, 0.035)))
    def cold(x, y):
        g.words("so cold", x, y + 0.008, 0.017, "hand")
        g.words("the paint froze", x, y - 0.018, 0.013, "hand")
    def thumb(x, y): # Somebody's thumb, in brown paint, fired in for good.
        for k in range(6):
            g.brush(affinity.scale(ring(x, y, 0.007 + 0.0055 * k, 0.0018), 0.72, 1.0), 0.55)
    def twelve(x, y):
        for k in range(12):
            small_boat(g, At(x - 0.036 + 0.024 * (k % 4), y - 0.024 + 0.024 * (k // 4), 0.018))
        g.scratch(ellipse(x + 0.012, y, 0.011))
    def seam(x, y): # Lettering, upside down.
        g.words("LAMP", x, y - 0.012, 0.026, "serif_bold")
    special = {8: mouse, 15: cold, 4: thumb, 19: twelve, 12: seam}
    for i, q in enumerate(cells):
        near = min(range(len(seeds)), key=lambda k: Point(seeds[k]).distance(q.centroid))
        lay(near, q, "milk" if near in special else names[(near * 7) % len(names)], special.get(near))
    for near, at in ((1, 0), (10, 1), (21, 2)):
        x, y = seeds[near]
        g.clip = min(cells, key=lambda q: q.centroid.distance(Point(x, y)))
        (lambda m: (hand(g, m, 0, 0, 40, 0.4) if at == 0 else bell(g, At(x, y - 0.04, 0.085)) if at == 1 else fish(g, m, "sky", "milk")))(At(x, y, 0.1))
    g.clip = whole
    g.finish().save(SHOP / "fragments.jpg", quality=84)
    spots = {k: [round(c, 3) for c in min(cells, key=lambda q: q.centroid.distance(Point(seeds[i]))).centroid.coords[0]] for k, i in (("mouse", 8), ("cold", 15), ("thumb", 4), ("twelve", 19), ("lamp", 12))}
    print("fragments", spots)


def broken_roundel():
    g = Glass(0.62, 0.62, 1000, lead=0.006, seed=9)
    c = 0.31
    disc = ellipse(c, c, 0.3)
    g.clip = disc
    g.shape(disc, "blue", 0.09, diaper=stars(0.06))
    sea(g, disc.intersection(rect(0, 0, 1, 0.24)), 0.02, 0.22, 4, ("deep", "sea", "blue"), 0.12)
    for i in range(16):
        a = 22.5 * i
        g.shape(wedge(c, c + 0.05, 0.08, 0.32 if i % 2 else 0.2, a - 5, a + 5, 3).intersection(rect(0, 0.2, 1, 1)), "gold" if i % 2 else "straw", fine=True)
    lamp(g, At(c, c - 0.05, 0.22))
    boat(g, At(c - 0.02, 0.15, 0.3), sail=("milk", "ruby"), crew=((-0.24, "green"),))
    boat(g, At(c + 0.17, 0.2, 0.12, True), ("milk", "ice", "milk"), mast=False)
    g.clip = rect(0, 0, 0.62, 0.62)
    g.shape(ring(c, c, 0.305, 0.03), "gold", 0.1)
    for i in range(12):
        a = math.radians(30 * i + 15)
        small_boat(g, At(c + 0.29 * math.cos(a), c + 0.29 * math.sin(a), 0.026)) if i != 5 else None
    g.finish().save(SHOP / "roundel.jpg", quality=84)


def stages():
    """One puffin four times: drawn, cut, painted, leaded."""
    w, h = 0.5, 0.62
    strip = Image.new("RGB", (4 * 300, 372))
    for step in range(4):
        g = Glass(w, h, 600, seed=5)
        g.shape(rect(0, 0, w, h), "blue", 0.12, diaper=rinceau(0.08))
        g.shape(limb([(0.03, 0.05), (0.25, 0.075), (0.47, 0.05)], [0.05, 0.06]), "stone")
        seabird(g, At(0.24, 0.06, 0.52), "puffin")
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


def paper_cartoon(name):
    """The same window as an ink drawing at full size, with a letter for each color."""
    q = AISLES[name]
    w, h = size_of("aisle")
    old = PPM["aisle"]
    PPM["aisle"] = 330
    g = aisle(name)
    PPM["aisle"] = old
    edge = np.zeros(g.ids.shape, bool)
    edge[:, 1:] |= g.ids[:, 1:] != g.ids[:, :-1]
    edge[1:] |= g.ids[1:] != g.ids[:-1]
    ink = ndimage.binary_dilation(edge, iterations=1).astype(np.float32)
    ink = np.maximum(ink * 0.9, (1 - g.paint) * 0.5 * (g.ids > 0))
    wash = np.array([COLORS[c] for c, _ in g.pieces], np.float32)[g.ids] / 255
    dice = np.random.default_rng(6)
    done = g._noise(g.ids.shape, 0.5, 3)[..., None] + np.linspace(1.4, -1.8, g.ids.shape[0])[:, None, None] > 0.1 # Only the top has been tinted yet.
    paper = np.array([0.86, 0.80, 0.66], np.float32) * (1 + 0.02 * g._noise(g.ids.shape, 0.08, 5)[..., None])
    page = np.where(done & (g.ids > 0)[..., None], paper * (0.45 + 0.55 * wash), paper)
    page = page * (1 - ink[..., None] * np.array([0.82, 0.86, 0.9]))
    im = Image.fromarray((np.clip(page, 0, 1) * 255).astype(np.uint8)).resize((g.size[0] // OVER, g.size[1] // OVER), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(str(ROOT / "art/fonts/hand.ttf"), 17)
    small = g.ids[::OVER, ::OVER]
    size = np.bincount(small.ravel(), minlength=len(g.pieces))
    for i in dice.permutation(np.nonzero(size > 420)[0])[:170]:
        if i:
            ys, xs = np.nonzero(small == i)
            k = len(xs) // 2
            d.text((int(np.median(xs)), int(np.median(ys))), g.pieces[i][0][0].upper(), font=f, fill=(120, 40, 30), anchor="mm")
    im.save(SHOP / f"cartoon_{name}.jpg", quality=78)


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

def t_lamp(g, area):
    g.shape(area, "blue", cuts=[((0, 1.6), (1, 1.75)), ((0, 1.75), (1, 1.55))])
    w = g.w
    for i in range(18):
        a = 20 * i + 10
        g.shape(wedge(w / 2, 1.32, 0.24, 1.5, a - 5, a + 5, 3), "straw" if i % 2 else "gold", cuts=[((0, 1.9), (1, 1.9))])
    sea(g, area.intersection(rect(0, 0, w, 0.62)), 0.05, 0.55, 3, ("deep", "sea", "blue"), 0.34, crest=None, cells=0.4)
    rocks(g, [(0.42, 0.0), (0.46, 0.42), (0.83, 0.62), (1.2, 0.42), (1.24, 0.0)], "stone", 0.22)
    tower(g, At(w / 2, 0.52, 1.1), rays=0)
    boat(g, At(0.42, 0.24, 0.5), sail=("milk", "ruby"))
    boat(g, At(1.27, 0.2, 0.46, True), ("umber", "gold", "green"), sail=("gold",))


def t_boat(g, area):
    g.shape(area, "deep", 0.34)
    for x, y, r in ((0.3, 1.5, 0.07), (0.52, 1.72, 0.05), (1.18, 1.62, 0.07), (1.36, 1.36, 0.05), (0.2, 1.18, 0.05), (0.42, 1.36, 0.045), (1.42, 1.02, 0.05), (1.02, 1.78, 0.05)):
        g.shape(star(x, y, r, 6, 0.5), "straw")
    moon(g, At(1.2, 1.42, 0.3))
    sea(g, area.intersection(rect(0, 0, g.w, 0.8)), 0.05, 0.72, 4, ("blue", "sea", "deep"), 0.42, crest="ice", cells=0.46)
    boat(g, At(0.83, 0.62, 1.28), sail=("milk", "ruby"), crew=((-0.26, "green"), (0.24, "plum")))
    sea(g, area.intersection(rect(0, 0, g.w, 0.4)), 0.05, 0.34, 2, ("sea", "blue"), 0.42, crest="ice", cells=0.46)


def t_bell(g, area):
    g.shape(area, "ruby", 0.36)
    for i, color in enumerate(("blue", "gold", "deep", "straw", "blue", "gold", "deep")):
        r = 1.35 - 0.13 * i
        g.shape(ellipse(g.w / 2, 1.12, r), color, cuts=[((0.83, 1.12), (0.83 + math.cos(a), 1.12 + math.sin(a))) for a in np.radians((20, 65, 110, 155))])
    bell(g, At(g.w / 2, 0.68, 0.86))
    for x in (0.28, 1.38):
        leaves(g, At(x, 0.24, 0.3), 6)


def t_birds(g, area):
    g.shape(area, "sky", 0.34)
    sun(g, At(0.83, 1.62, 0.5), 10)
    sea(g, area.intersection(rect(0, 0, g.w, 0.5)), 0.05, 0.42, 2, ("sea", "blue"), 0.36, crest=None, cells=0.4)
    rocks(g, [(0.0, 0.0), (0.04, 0.36), (0.42, 0.46), (0.78, 0.3), (0.8, 0.0)], "stone", 0.2)
    rocks(g, [(0.86, 0.0), (0.88, 0.24), (1.2, 0.34), (1.6, 0.26), (1.66, 0.0)], "stone", 0.2)
    seabird(g, At(0.42, 0.42, 0.86), "puffin")
    seabird(g, At(1.26, 0.32, 0.92, True), "gannet")
    gull(g, At(0.5, 1.5, 0.42))
    gull(g, At(1.24, 1.44, 0.4, True))


def t_flowers(g, area):
    g.shape(area, "blue", 0.34)
    for x, lean in ((0.44, 1), (1.22, -1)):
        g.shape(blob([(x - 0.4, 0.0, 1), (x - 0.4, 0.22), (x, 0.3), (x + 0.4, 0.22), (x + 0.4, 0.0, 1)]), "green", 0.25)
        g.shape(limb([(x, 0.24), (x + 0.08 * lean, 0.7), (x - 0.05 * lean, 1.2), (x, 1.7)], [0.045, 0.03]), "brown")
        for i, y in enumerate((0.5, 0.78, 1.06, 1.34)):
            s = 1 if i % 2 else -1
            g.shape(ellipse(x + s * 0.12, y - 0.07, 0.1, 0.045, s * 30), "leaf")
            f = At(x + s * 0.17, y + 0.09, 0.25)
            for k in range(5):
                a = math.radians(90 + 72 * k)
                g.shape(f(ellipse(0.28 * math.cos(a), 0.28 * math.sin(a), 0.24, 0.2, 72 * k)), "rose" if lean > 0 else "milk")
            g.shape(f(ellipse(0, 0, 0.17)), "gold")
    seabird(g, At(0.72, 0.2, 0.34), "tern")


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


TABLE = [("lamp", "The harbor lamp", t_lamp), ("boat", "One boat", t_boat), ("bell", "The bell", t_bell), ("birds", "Two birds", t_birds), ("flowers", "The green months", t_flowers), ("quarries", "Plain quarries", t_quarries), ("blank", "Cut your own", t_blank)]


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
    todo = {"easel": easel, "fragments": fragments, "roundel": broken_roundel, "cartoons": lambda: [paper_cartoon(n) for n in ("aisle_4", "aisle_6")], "sheet": sheet, "stages": stages, "table": table, "light": light}
    for name in sys.argv[1:] or todo:
        todo[name]()
