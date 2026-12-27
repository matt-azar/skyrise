"""The frames of the cathedral's windows: painted grounds, borders, canopies and lettering, and the holes in the
tracery. The signs are in glass_signs.py and the people, who are real old glass, in glass_photos.py.
"""
from glass_engine import *


def lines(g, at, many, width=0.006, dark=0.8, on=None, wash=None):
    if wash is None:
        wash = 0.34 if len(many) > 3 and width >= 0.009 and dark > 0.74 else 0
    for i, q in enumerate(many):
        if wash: # Thin brown rubbed on beside a fold.
            g.brush(limb(at([(p[0] + width * 1.2, p[1]) for p in q]), [width * at.k * 1.5, width * at.k * 4, width * at.k * 3]), wash, on, width * at.k * 1.1)
        g.line(at(q), width * at.k, dark, on)


# --- Grounds and patterns

def rinceau(size=0.09):
    """Scrolling stems with leaves, painted on a background."""
    def f(x, y):
        u, v = x / size, y / size
        row = np.floor(v)
        u = u + 0.5 * (row % 2)
        cu, cv = np.floor(u), row
        a, b = u - cu - 0.5, v - cv - 0.5
        way = np.where((cu + cv) % 2 == 0, 1, -1)
        r, t = np.hypot(a, b), np.arctan2(b, a) * way
        spiral = np.abs(((r * 5.2 - t / (2 * np.pi)) % 1) - 0.5)
        stem = (spiral < 0.09) & (r < 0.47)
        bud = r < 0.075
        leaves = (np.sin(t * 7 + r * 9) > 0.5) & (np.abs(spiral - 0.22) < 0.11) & (r > 0.13) & (r < 0.45)
        return 0.62 * stem + 0.55 * (leaves & ~stem) + 0.6 * (bud & ~stem)
    return f


def lozenge(size=0.05):
    """Crossed lines with a small flower in each space."""
    def f(x, y):
        u, v = (x + y * 0.75) / size, (x - y * 0.75) / size
        a, b = u - np.floor(u) - 0.5, v - np.floor(v) - 0.5
        net = (np.abs(a) > 0.45) | (np.abs(b) > 0.45)
        r, t = np.hypot(a, b), np.arctan2(b, a)
        flower = (r < 0.2 * (0.72 + 0.4 * np.cos(4 * t))) & (r > 0.045)
        return 0.6 * net + 0.6 * flower
    return f


def scales(size=0.05):
    def f(x, y):
        v = y / size * 1.6
        row = np.floor(v)
        a, b = (x / size + 0.5 * (row % 2)) % 1 - 0.5, v - row
        r = np.hypot(a, b * 0.62)
        return 0.6 * (np.abs(r - 0.47) < 0.055) + 0.4 * (np.abs(r - 0.28) < 0.03)
    return f


def stars(size=0.075):
    def f(x, y):
        row = np.floor(y / size)
        a, b = (x / size + 0.5 * (row % 2)) % 1 - 0.5, y / size - row - 0.5
        r, t = np.hypot(a, b), np.arctan2(b, a)
        inside = r < 0.13 + 0.12 * np.cos(6 * t).clip(0, 1)
        return 0.5 * ((r < 0.4) & ~inside & (r > 0.33)) + 0.55 * ((r < 0.33) & ~inside & (np.sin(r * 90) > 0.2))
    return f


def ripples(size=0.05):
    def f(x, y):
        return 0.5 * (np.sin(y / size * 6.283 + 1.4 * np.sin(x / size * 1.7) + np.sin(x / size * 0.7 + 1)) > 0.72)
    return f


def frost(size=0.12):
    def f(x, y):
        row = np.floor(y / size)
        a, b = (x / size + 0.37 * row) % 1 - 0.5, y / size - row - 0.5
        r, t = np.hypot(a, b), np.arctan2(b, a)
        arm = np.abs(np.sin(3 * t)) * r < 0.035
        twig = np.abs(((r * 9) % 1) - 0.5 - 1.6 * np.abs(np.sin(3 * t))) < 0.13
        return 0.0 + 0.55 * ((arm | (twig & (r > 0.12))) & (r < 0.44))
    return f


# --- Frames

def border(g, light, wide=0.045, colors=("ruby", "blue", "gold"), long=0.075, sign=None, pearl=0.013):
    """Colored pieces round the edge of a light with a line of white pearls inside. Returns what is left within."""
    inner = light.buffer(-wide, join_style=2)
    if inner.is_empty:
        return light
    field = inner.buffer(-pearl, join_style=2)
    outline = LineString(light.buffer(-wide / 2, join_style=2).exterior.coords)
    count = max(8, round(outline.length / long / len(colors)) * len(colors))
    band = light.buffer(0.01).difference(inner.buffer(-0.001))
    g.shape(band, colors[0])
    step = outline.length / count
    for i in range(count):
        a, b, c = (outline.interpolate((i + t) * step % outline.length) for t in (0, 0.5, 0.999))
        d = np.array([c.x - a.x, c.y - a.y])
        d /= np.linalg.norm(d) + 1e-9
        s = np.array([-d[1], d[0]]) * wide * 0.9
        quad = Polygon([(a.x + s[0], a.y + s[1]), (c.x + s[0], c.y + s[1]), (c.x - s[0], c.y - s[1]), (a.x - s[0], a.y - s[1])])
        color = colors[i % len(colors)]
        piece = g.shape(quad.intersection(band), color)
        m = At(b.x, b.y, wide * 0.62)
        if color in ("gold", "white", "straw", "amber"):
            if sign:
                sign(g, m, piece)
            else:
                g.brush(m(ring(0, 0, 0.36, 0.09)), 0.8, piece)
                g.brush(m(ellipse(0, 0, 0.12)), 0.8, piece)
        else:
            for k in range(4):
                g.brush(m(ellipse(0.24 * math.cos(k * math.pi / 2 + 0.785), 0.24 * math.sin(k * math.pi / 2 + 0.785), 0.13)), 0.55, piece)
    if pearl:
        band = inner.difference(field)
        way = LineString(inner.buffer(-pearl / 2, join_style=2).exterior.coords)
        g.shape(band, "white", fine=True)
        g.brush(band, 0.7)
        n = round(way.length / (pearl * 1.25))
        g.scratch(unary_union([Point(way.interpolate((i + 0.5) * way.length / n)).buffer(pearl * 0.36, 4) for i in range(n)]), band)
        for i in range(0, n, 9):
            q = way.interpolate(i * way.length / n)
            g.brush(rect(q.x - 0.001, q.y - pearl / 2, q.x + 0.001, q.y + pearl / 2).union(rect(q.x - pearl / 2, q.y - 0.001, q.x + pearl / 2, q.y + 0.001)), 0.7)
    return field


def canopy(g, x, y, w, h, back="ruby", sky=None, simple=False):
    """An English canopy in white glass and yellow stain, over a figure: x is its middle, y where its arch springs."""
    at = At(x, y, w)
    k = h / w
    white, half = "white", 0.5
    g.shape(at(rect(-0.5, 0, 0.5, k)), sky or back, 0.09, diaper=lozenge(0.035))
    # Slim towers on each side, and one in the middle behind the gable.
    def tower(cx, wide, low, high, cap):
        body = g.shape(at(rect(cx - wide / 2, low, cx + wide / 2, high)), white, cuts=[at([(cx - 1, low + (high - low) * 0.5), (cx + 1, low + (high - low) * 0.5)])])
        for q in (0.12, 0.56):
            base = low + (high - low) * q
            tall = (high - low) * 0.3
            g.brush(at(opening(cx, base, wide * 0.24, tall)), 0.82, body)
            g.line(at([(cx, base), (cx, base + tall)]), 0.003, 0.0)
        g.brush(at(rect(cx - wide / 2, high - 0.02, cx + wide / 2, high)), 0.0, body, stain=1)
        spire = g.shape(at(Polygon([(cx - wide * 0.62, high), (cx + wide * 0.62, high), (cx + wide * 0.07, cap), (cx - wide * 0.07, cap)])), "straw")
        crockets(g, at, [(cx - wide * 0.62, high), (cx, cap)], 3, 0.022)
        crockets(g, at, [(cx + wide * 0.62, high), (cx, cap)], 3, 0.022)
        g.line(at([(cx, high), (cx, cap)]), 0.004 * w, 0.7, spire)
        finial(g, At(*at([(cx, cap)])[0], 0.07 * w))
    def crockets(g, at, side, n, r):
        (x0, y0), (x1, y1) = side
        for i in range(n):
            t = (i + 0.6) / (n + 0.4)
            g.shape(at(ellipse(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r, r * 0.8, 40 if x1 > x0 else -40, 5)), "gold", fine=True)
    def opening(cx, base, half, tall):
        return Polygon([(cx - half, base), (cx + half, base), (cx + half, base + tall * 0.7), (cx, base + tall), (cx - half, base + tall * 0.7)])
    if not simple:
        tower(0, 0.17, k * 0.42, k * 0.72, k * 0.96)
    for s in (-1, 1) if not simple else ():
        tower(s * 0.41, 0.12, 0.0, k * 0.48, k * 0.74)
        tower(s * 0.235, 0.085, k * 0.3, k * 0.52, k * 0.72)
    # The gable over a three-lobed arch.
    gable = Polygon([(-0.39, 0.0), (-0.39, 0.05), (0, k * 0.56), (0.39, 0.05), (0.39, 0.0)])
    arch = unary_union([ellipse(-0.2, 0.0, 0.14, 0.15), ellipse(0.2, 0.0, 0.14, 0.15), ellipse(0, 0.09, 0.2, 0.17), rect(-0.34, -0.2, 0.34, 0.0)])
    body = g.shape(at(gable), "milk", cuts=[at([(0, 0), (0, 1)])])
    g.brush(at(gable.difference(gable.buffer(-0.022))), 0.0, body, stain=1)
    g.line(at([(-0.35, 0.05), (0, k * 0.56 - 0.045), (0.35, 0.05)]), 0.004 * w, 0.75, body, False, False)
    g.brush(at(ring(0, k * 0.33, 0.062, 0.012)), 0.85, body)
    for i in range(3):
        a = math.radians(90 + 120 * i)
        g.brush(at(ellipse(0.024 * math.cos(a), k * 0.33 + 0.024 * math.sin(a), 0.02)), 0.75, body)
    g.shape(at(arch.intersection(rect(-0.5, 0, 0.5, 0.4))), back, 0.09, diaper=rinceau(0.06))
    rim = arch.buffer(0.02).difference(arch).intersection(rect(-0.5, 0, 0.5, 1))
    g.shape(at(rim), "gold", fine=True)
    for s in (-1, 1):
        crockets(g, at, [(s * 0.39, 0.05), (0, k * 0.56)], 5, 0.026)
        g.shape(at(rect(s * 0.41 - 0.03, -0.035, s * 0.41 + 0.03, 0.02)), "gold", fine=True)
    finial(g, At(*at([(0, k * 0.56)])[0], 0.11 * w))
    return at(arch)


def finial(g, at):
    g.shape(at(blob([(-0.12, -0.1), (-0.4, 0.25), (-0.15, 0.42), (0, 0.85), (0.15, 0.42), (0.4, 0.25), (0.12, -0.1)])), "gold", fine=True)


def pillars(g, x, y0, y1, w, half=0.41, wide=0.06):
    """The thin shafts under a canopy."""
    for s in (-1, 1):
        cx = x + s * half * w
        p = g.shape(rect(cx - wide * w / 2, y0, cx + wide * w / 2, y1), "white", cuts=[((0, y0 + (y1 - y0) * t), (1, y0 + (y1 - y0) * t)) for t in (0.33, 0.66)])
        g.line([(cx, y0), (cx, y1)], 0.004, 0.6, p, False)
        g.brush(rect(cx, y0, cx + wide, y1), 0.35, p)
        for t in (0.0, 0.33, 0.66):
            y = y0 + (y1 - y0) * t
            g.brush(rect(cx - wide, y, cx + wide, y + 0.018), 0.0, p, stain=1)
            g.line([(cx - wide, y + 0.018), (cx + wide, y + 0.018)], 0.003, 0.8, p, False)


def scroll(g, x, y, w, h, text, font="serif_bold", color="milk"):
    """A band of white glass with letters scraped out of black, or painted on it."""
    band = g.shape(rect(x - w / 2, y, x + w / 2, y + h), color, cuts=[((x + w * t, 0), (x + w * t, 1)) for t in (-0.42, 0.42)])
    g.brush(rect(x - w / 2, y + h * 0.1, x + w / 2, y + h * 0.9), 0.96, band)
    fit = min(1.0, w * 0.72 / (len(text) * h * 0.41)) # Long titles are set smaller.
    g.words(text, x, y + h * (0.52 - 0.22 * fit), h * 0.44 * fit, font, light=True, space=h * 0.05 * fit)
    return band


def tiles(g, area, y0, y1, a="white", b="ruby"):
    """A chequered pavement."""
    x0, _, x1, _ = area.bounds
    step = 0.07
    for i in range(int((x1 - x0) / step) + 1):
        for j in range(max(1, int((y1 - y0) / 0.04))):
            q = rect(x0 + i * step, y0 + j * 0.04, x0 + (i + 1) * step, y0 + (j + 1) * 0.04)
            g.shape(q.intersection(area), a if (i + j) % 2 else b, fine=True)


def leaves(g, at, n=6, color="leaf"):
    """A sprig in a ring, for foils."""
    for i in range(n):
        m = at.inner(0, 0, turn=360 * i / n)
        q = g.shape(m(blob([(0.12, 0.0), (0.25, 0.13), (0.4, 0.08), (0.5, 0.0, 1), (0.4, -0.08), (0.25, -0.13)])), color)
        lines(g, m, [[(0.14, 0), (0.45, 0)], [(0.25, 0), (0.33, 0.07)], [(0.25, 0), (0.33, -0.07)]], 0.02, 0.7, q)


def openings(kind):
    """The holes of a window's tracery, as in tools/cathedral/stone.py, in the picture's own meters: the lights, then the foils."""
    from cathedral_kit import AISLE_WINDOW, CLERE_HALF, CLERE_RISE, CLERE_SILL, CLERE_SPRING, EAST_WINDOW, NORTH_WINDOW, ROSE, TRI_WINDOW
    from mesh import foil, opening
    if kind == "rose":
        r = ROSE[1]
        petals, outer = [], []
        for i in range(12):
            a = 2 * math.pi * i / 12
            petal = unary_union([Polygon([(r * 0.27, -r * 0.045), (r * 0.62, -r * 0.125), (r * 0.62, r * 0.125), (r * 0.27, r * 0.045)]), Point(r * 0.62, 0).buffer(r * 0.125, 12)])
            petals.append(affinity.translate(affinity.rotate(petal, 30 * i, (0, 0)), r, r))
            b = a + math.pi / 12
            outer.append(affinity.translate(foil(r * 0.84 * math.cos(b), r * 0.84 * math.sin(b), r * 0.105, 4, b, 8), r, r))
        return petals, [affinity.translate(foil(0, 0, r * 0.2, 6, 0, 8), r, r)] + outer
    (half, sill, spring, rise), lights, bar = {"aisle": (AISLE_WINDOW, 2, 0.07), "tri": (TRI_WINDOW, 2, 0.05), "east": (EAST_WINDOW, 5, 0.1), "north": (NORTH_WINDOW, 4, 0.08),
        "high": ((CLERE_HALF, CLERE_SILL, CLERE_SPRING, CLERE_RISE), 3, 0.07)}[kind]
    wide = (half - bar) * 2 / lights
    r = wide / 2 - bar / 2
    inner = opening(half - bar, spring, rise * (half - bar) / half, sill + bar)
    holes = [opening(r, spring - r * 0.2, r * 1.45, sill + bar, -half + bar + wide * (i + 0.5), 12) for i in range(lights)]
    foils = []
    if lights == 2:
        foils = [foil(0, spring + rise * 0.6, min(half * 0.46, 0.75), 4, math.pi / 4, 8)]
    elif lights == 3:
        holes[1] = opening(r, spring + rise * 0.3 - r * 0.2, r * 1.45, sill + bar, 0, 12)
        foils = [foil(x, spring + r * 1.75 + bar * 1.4, r * 0.66, 4, math.pi / 4, 8) for x in (-wide * 0.82, wide * 0.82)] + [foil(0, spring + rise * 0.8, r * 0.62, 4, 0, 8)]
    else:
        foils = [foil(0, spring + rise * 0.52, half * 0.44, 6, math.pi / 6, 8)] + [foil(s * half * 0.58, spring + rise * 0.24, half * 0.18, 4, 0, 8) for s in (-1, 1)] + [foil(0, spring + rise * 0.86, half * 0.1, 3, math.pi / 2, 8)]
    move = lambda q: affinity.translate(q.intersection(inner), half + 0.03, 0.03 - sill)
    return [move(q) for q in holes], [move(q) for q in foils]


def size_of(kind):
    from cathedral_kit import AISLE_WINDOW, CLERE_HALF, CLERE_RISE, CLERE_SILL, CLERE_SPRING, EAST_WINDOW, NORTH_WINDOW, ROSE, TRI_WINDOW
    if kind == "rose":
        return ROSE[1] * 2, ROSE[1] * 2
    q = {"aisle": AISLE_WINDOW, "tri": TRI_WINDOW, "east": EAST_WINDOW, "north": NORTH_WINDOW, "high": (CLERE_HALF, CLERE_SILL, CLERE_SPRING, CLERE_RISE)}[kind]
    return q[0] * 2 + 0.06, q[2] + q[3] - q[1] + 0.06
