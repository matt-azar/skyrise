"""What the cathedral's windows are drawn from: people without faces, boats, bells, birds, waves, canopies and borders.

Each takes a drawing from glass_engine and a place `at` where the thing is 1 high (or a boat 1 long).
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


def small_lamp(g, at, on=None):
    g.brush(at(unary_union([rect(-0.2, -0.3, 0.2, 0.2).difference(rect(-0.1, -0.2, 0.1, 0.1)), Polygon([(-0.26, 0.2), (0.26, 0.2), (0, 0.46)]), rect(-0.27, -0.42, 0.27, -0.3)])), 0.85, on)


def small_bell(g, at, on=None):
    g.brush(at(unary_union([blob([(-0.34, -0.3, 1), (-0.2, -0.1), (-0.17, 0.2), (0, 0.36), (0.17, 0.2), (0.2, -0.1), (0.34, -0.3, 1)]), ellipse(0, -0.38, 0.08), ellipse(0, 0.4, 0.07)])), 0.85, on)


def small_boat(g, at, on=None):
    g.brush(at(unary_union([blob([(-0.45, 0.0, 1), (-0.25, -0.3), (0.25, -0.3), (0.45, 0.0, 1)]), rect(-0.03, 0, 0.03, 0.45), Polygon([(0.06, 0.06), (0.06, 0.42), (0.36, 0.06)])])), 0.85, on)


def small_fish(g, at, on=None):
    g.brush(at(blob([(-0.45, 0.18, 1), (-0.25, 0.0), (0.0, 0.2), (0.42, 0.0, 1), (0.0, -0.2), (-0.25, -0.0), (-0.45, -0.18, 1), (-0.36, 0)])).difference(at(ellipse(0.22, 0.05, 0.05))), 0.8, on)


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
    g.words(text, x, y + h * 0.3, h * 0.44, font, light=True, space=h * 0.05)
    return band


def tiles(g, area, y0, y1, a="white", b="ruby"):
    """A chequered pavement."""
    x0, _, x1, _ = area.bounds
    step = 0.07
    for i in range(int((x1 - x0) / step) + 1):
        for j in range(max(1, int((y1 - y0) / 0.04))):
            q = rect(x0 + i * step, y0 + j * 0.04, x0 + (i + 1) * step, y0 + (j + 1) * 0.04)
            g.shape(q.intersection(area), a if (i + j) % 2 else b, fine=True)


# --- People. None of them has a face: a hood is empty, lit or turned away.

def nimbus(g, at, x=-0.005, y=0.905, r=0.125, color="ruby"):
    disc = g.shape(at(ellipse(x, y, r)), color, cuts=[at([(x, y), (x + 1, y + 0.6)]), at([(x, y), (x - 0.5, y + 1)])])
    for i in range(20):
        a = 2 * math.pi * i / 20
        g.line(at([(x + r * 0.62 * math.cos(a), y + r * 0.62 * math.sin(a)), (x + r * 0.86 * math.cos(a), y + r * 0.86 * math.sin(a))]), 0.006 * at.k, 0.7, disc)
    g.shape(at(ring(x, y, r + 0.013, 0.02)), "gold", fine=True)


def hood(g, at, color, face="skin", turned=False, wimple="milk"):
    """A hooded head. `turned` shows only the back of it."""
    if turned:
        q = g.shape(at(blob([(0, 0.99), (0.055, 0.965), (0.082, 0.9), (0.075, 0.84), (0.04, 0.8), (-0.04, 0.8), (-0.075, 0.84), (-0.082, 0.9), (-0.055, 0.965)])), color)
        lines(g, at, [[(0, 0.985), (0.008, 0.92), (0.0, 0.83)], [(0.05, 0.95), (0.055, 0.89), (0.035, 0.83)], [(-0.05, 0.95), (-0.055, 0.89), (-0.035, 0.83)]], 0.007, 0.75, q)
        return
    q = g.shape(at(blob([(-0.02, 0.99), (0.045, 0.975), (0.078, 0.93), (0.07, 0.865), (0.035, 0.81), (-0.05, 0.8), (-0.105, 0.84), (-0.115, 0.9), (-0.08, 0.965)])), color)
    lines(g, at, [[(-0.03, 0.975), (-0.075, 0.92), (-0.07, 0.83)], [(-0.075, 0.95), (-0.1, 0.89), (-0.09, 0.84)], [(-0.02, 0.96), (-0.045, 0.9), (-0.03, 0.82)]], 0.006, 0.7, q)
    # Turned so far away that only the edge of a cheek shows.
    if wimple:
        g.shape(at(blob([(0.035, 0.972), (0.072, 0.93), (0.07, 0.865), (0.035, 0.812), (0.012, 0.825), (0.035, 0.87), (0.038, 0.925), (0.018, 0.965)])), wimple, fine=True)
    g.shape(at(blob([(0.05, 0.955, 1), (0.078, 0.925), (0.074, 0.875), (0.048, 0.832, 1), (0.058, 0.87), (0.06, 0.92)])), face, fine=True)


def hand(g, at, x, y, turn=0, size=0.026):
    m = at.inner(x, y, size, turn=turn)
    q = g.shape(m(blob([(-0.9, -0.55), (0.1, -0.75), (1.0, -0.45), (1.15, 0.05), (0.6, 0.6), (-0.8, 0.55)])), "skin", fine=True)
    lines(g, m, [[(0.25, -0.35), (1.1, -0.22)], [(0.25, -0.02), (1.15, 0.05)], [(0.2, 0.28), (0.85, 0.35)]], 0.16, 0.75, q)


def sleeve(g, at, points, widths, color, cuff="gold"):
    q = g.shape(at(limb(points, widths)), color)
    a, b = np.array(points[-2][:2]), np.array(points[-1][:2])
    d = (b - a) / (np.linalg.norm(b - a) + 1e-9)
    n = np.array([-d[1], d[0]])
    mid = [(np.array(p[:2]) + n * widths[min(i, len(widths) - 1)] * 0.18) for i, p in enumerate(points)]
    lines(g, at, [[tuple(p) for p in mid]], 0.007, 0.7, q)
    for t in (0.25, 0.5, 0.75):
        i = min(int(t * (len(points) - 1)), len(points) - 2)
        p = np.array(points[i][:2]) * 0.5 + np.array(points[i + 1][:2]) * 0.5
        lines(g, at, [[tuple(p - n * 0.028), tuple(p + d * 0.02)]], 0.006, 0.6, q)
    if cuff:
        g.shape(at(limb([tuple(b - d * 0.022), tuple(b)], [widths[-1] * 1.12, widths[-1] * 1.12])), cuff, fine=True)
    return q


def robed(g, at, cloak="blue", dress="ruby", lining="white", arms=(), face="skin", halo=None, hem="gold", wimple="milk", hood_color=None, girdle="gold"):
    """Someone standing in a long cloak, turned a little to the right. `arms` are [(points, widths)], drawn over it."""
    if halo:
        nimbus(g, at, color=halo)
    back = g.shape(at(blob([(-0.05, 0.84), (0.05, 0.83), (0.115, 0.76), (0.13, 0.6), (0.135, 0.42), (0.17, 0.2), (0.2, 0.0, 1), (-0.21, 0.0, 1), (-0.18, 0.22), (-0.15, 0.45), (-0.16, 0.62), (-0.13, 0.76)])), lining, 0.12 * at.k, stretch=1.6)
    lines(g, at, [[(0.12, 0.5), (0.13, 0.25), (0.16, 0.02)], [(-0.12, 0.5), (-0.12, 0.25), (-0.16, 0.02)]], 0.008, 0.7, back)
    gown = g.shape(at(blob([(-0.04, 0.82), (0.05, 0.81), (0.085, 0.7), (0.075, 0.57), (0.095, 0.4), (0.125, 0.18), (0.15, 0.015, 1), (0.05, 0.0), (-0.12, 0.012, 1), (-0.1, 0.25), (-0.07, 0.5), (-0.09, 0.66)])), dress,
        cuts=[at([(-1, 0.3), (1, 0.34)]), at([(-1, 0.13), (1, 0.12)])], shade=(-1, 0, 0.6))
    lines(g, at, [[(0.02, 0.56), (0.03, 0.35), (0.0, 0.03)], [(0.055, 0.55), (0.075, 0.3), (0.075, 0.02)], [(-0.015, 0.55), (-0.02, 0.3), (-0.055, 0.02)], [(0.03, 0.35), (0.05, 0.2), (0.04, 0.02)], [(0.01, 0.78), (0.03, 0.7), (0.02, 0.6)], [(0.09, 0.4), (0.105, 0.2), (0.115, 0.05)]], 0.009, 0.82, gown)
    if girdle:
        g.shape(at(limb([(-0.09, 0.57), (0.0, 0.555), (0.085, 0.575)], [0.02, 0.02])), girdle, fine=True)
        g.shape(at(limb([(0.03, 0.56), (0.035, 0.47), (0.045, 0.38)], [0.012, 0.014])), girdle, fine=True)
    if hem:
        q = g.shape(at(blob([(-0.12, 0.012, 1), (0.05, 0.0), (0.15, 0.015, 1), (0.147, 0.045, 1), (0.05, 0.03), (-0.118, 0.042, 1)])), hem, fine=True)
        for i in range(9):
            g.brush(at(ellipse(-0.1 + 0.03 * i, 0.023, 0.006)), 0.8, q)
    shoe = g.shape(at(blob([(0.03, 0.0), (0.1, 0.005), (0.15, -0.012), (0.1, -0.025), (0.03, -0.022)])), "umber", fine=True)
    left = g.shape(at(blob([(-0.02, 0.845), (0.02, 0.81), (-0.02, 0.73), (-0.035, 0.6), (-0.005, 0.44), (-0.05, 0.24), (-0.03, 0.09), (-0.07, 0.0, 1), (-0.25, 0.0, 1), (-0.215, 0.2), (-0.185, 0.42), (-0.18, 0.6), (-0.145, 0.76), (-0.08, 0.83)])), cloak,
        cuts=[at([(-1, 0.38), (1, 0.52)]), at([(-1, 0.2), (1, 0.15)])], shade=(-1, -0.1, 0.65))
    lines(g, at, [[(-0.06, 0.8), (-0.09, 0.62), (-0.075, 0.42), (-0.12, 0.2), (-0.11, 0.02)], [(-0.1, 0.78), (-0.135, 0.6), (-0.13, 0.4), (-0.17, 0.18), (-0.185, 0.02)], [(-0.035, 0.42), (-0.08, 0.26), (-0.075, 0.05)], [(-0.02, 0.72), (-0.05, 0.62), (-0.045, 0.5)], [(-0.15, 0.55), (-0.155, 0.35), (-0.2, 0.12)]], 0.01, 0.82, left)
    lines(g, at, [[(0.005, 0.8), (-0.03, 0.72), (-0.045, 0.6), (-0.018, 0.44), (-0.062, 0.24), (-0.043, 0.09), (-0.08, 0.01)]], 0.005, 0.5, left)
    right = g.shape(at(blob([(0.03, 0.83), (0.085, 0.795), (0.135, 0.7), (0.15, 0.55), (0.17, 0.36), (0.215, 0.14), (0.23, 0.0, 1), (0.135, 0.0, 1), (0.13, 0.15), (0.105, 0.33), (0.09, 0.5), (0.095, 0.66), (0.06, 0.77)])), cloak,
        cuts=[at([(-1, 0.52), (1, 0.4)]), at([(-1, 0.16), (1, 0.22)])], shade=(1, -0.2, 0.7))
    lines(g, at, [[(0.09, 0.77), (0.12, 0.62), (0.13, 0.4), (0.165, 0.18), (0.18, 0.02)], [(0.1, 0.62), (0.11, 0.42), (0.14, 0.2), (0.15, 0.03)], [(0.145, 0.45), (0.185, 0.2), (0.205, 0.04)]], 0.01, 0.82, right)
    for points, widths in arms:
        sleeve(g, at, points, widths, cloak)
    hood(g, at, hood_color or cloak, face, wimple=wimple)
    if hem:
        g.shape(at(ellipse(0.02, 0.805, 0.016)), "gold", fine=True)


def watcher(g, at, cloak="smoke", tall=1.0):
    """Someone seen from behind, in a hood and a long cloak."""
    q = g.shape(at(blob([(-0.04, 0.84), (0.04, 0.84), (0.13, 0.76), (0.165, 0.55), (0.17, 0.3), (0.21, 0.0, 1), (-0.21, 0.0, 1), (-0.17, 0.3), (-0.165, 0.55), (-0.13, 0.76)])), cloak,
        cuts=[at([(-1, 0.45), (1, 0.5)]), at([(0.02, 0), (0.0, 1)])], shade=(1, -0.2, 0.6))
    lines(g, at, [[(0.0, 0.8), (0.015, 0.5), (-0.01, 0.02)], [(0.06, 0.78), (0.08, 0.45), (0.085, 0.02)], [(-0.06, 0.78), (-0.08, 0.45), (-0.1, 0.02)], [(0.11, 0.7), (0.13, 0.4), (0.16, 0.03)], [(-0.11, 0.7), (-0.125, 0.4), (-0.165, 0.03)], [(0.035, 0.5), (0.04, 0.25), (0.035, 0.02)], [(-0.04, 0.45), (-0.045, 0.2), (-0.055, 0.02)]], 0.011, 0.8, q)
    hood(g, at, cloak, turned=True)


def kneeling(g, at, cloak="blue", dress="ruby", halo=None, face="skin", holds=None):
    """Kneeling, turned to the right. 1 is their height if they stood."""
    m = at.inner(-0.03, -0.27)
    if halo:
        nimbus(g, m, color=halo)
    q = g.shape(at(blob([(-0.08, 0.55), (0.02, 0.56), (0.09, 0.47), (0.12, 0.32), (0.22, 0.2), (0.24, 0.05), (0.26, 0.0, 1), (-0.34, 0.0, 1), (-0.28, 0.08), (-0.2, 0.16), (-0.18, 0.34), (-0.14, 0.47)])), cloak,
        cuts=[at([(-1, 0.2), (1, 0.28)]), at([(0.03, 0), (-0.05, 1)])], shade=(-1, -0.3, 0.6))
    lines(g, at, [[(-0.1, 0.5), (-0.13, 0.3), (-0.12, 0.14), (-0.25, 0.02)], [(-0.05, 0.5), (-0.06, 0.28), (-0.02, 0.1), (-0.1, 0.02)], [(0.02, 0.5), (0.03, 0.3), (0.12, 0.14), (0.08, 0.02)], [(0.08, 0.4), (0.1, 0.27), (0.19, 0.14), (0.2, 0.02)], [(-0.02, 0.22), (0.04, 0.1), (0.0, 0.02)]], 0.01, 0.82, q)
    if dress:
        g.shape(at(blob([(0.06, 0.5), (0.1, 0.4), (0.13, 0.3), (0.23, 0.2), (0.27, 0.0, 1), (0.14, 0.0, 1), (0.12, 0.17), (0.05, 0.3)])), dress, shade=(1, 0, 0.5))
    sleeve(g, at, [(-0.05, 0.46), (0.03, 0.34), (0.17, 0.39)], [0.09, 0.09, 0.055], cloak)
    hand(g, at, 0.19, 0.4, 15)
    hood(g, m, cloak, face)


def worker(g, at, tunic="green", hose="umber", cap="ruby", arms=(), hat=False, hood_color=None, apron=None, stride=0.0, flip_head=False):
    """Someone at work in a short tunic, seen from the side with the head turned away. `arms` as in robed."""
    for i, (x, color) in enumerate(((-0.055 - stride, hose), (0.05 + stride, hose))):
        g.shape(at(limb([(-0.03 + 0.06 * i, 0.42), (x * 0.9, 0.22), (x, 0.03)], [0.095, 0.07, 0.042])), color)
        g.shape(at(blob([(x - 0.03, 0.05), (x + 0.025, 0.05), (x + 0.09, 0.012), (x + 0.085, -0.012), (x - 0.035, -0.012)])), "black", fine=True)
    q = g.shape(at(blob([(-0.03, 0.83), (0.04, 0.83), (0.1, 0.77), (0.1, 0.62), (0.085, 0.53), (0.12, 0.42), (0.14, 0.33, 1), (0.05, 0.315), (-0.12, 0.33, 1), (-0.105, 0.45), (-0.085, 0.55), (-0.105, 0.66), (-0.1, 0.78)])), tunic, cuts=[at([(-1, 0.52), (1, 0.52)])], shade=(-1, 0, 0.6))
    lines(g, at, [[(-0.05, 0.52), (-0.065, 0.42), (-0.07, 0.34)], [(0.0, 0.52), (0.0, 0.42), (-0.01, 0.33)], [(0.045, 0.52), (0.06, 0.43), (0.065, 0.33)], [(-0.05, 0.78), (-0.06, 0.66), (-0.04, 0.56)], [(0.04, 0.78), (0.055, 0.68), (0.04, 0.57)]], 0.01, 0.8, q)
    if apron:
        a = g.shape(at(blob([(0.02, 0.72, 1), (0.085, 0.7, 1), (0.09, 0.54), (0.125, 0.3, 1), (0.02, 0.28, 1), (0.015, 0.54)])), apron)
        lines(g, at, [[(0.05, 0.53), (0.06, 0.4), (0.065, 0.3)]], 0.008, 0.7, a)
    g.shape(at(limb([(-0.09, 0.53), (0.0, 0.52), (0.09, 0.535)], [0.024, 0.024])), "umber", fine=True)
    for points, widths in arms:
        sleeve(g, at, points, widths, tunic, "white")
        d = np.array(points[-1][:2]) - np.array(points[-2][:2])
        e = points[-1][:2] + d / np.linalg.norm(d) * 0.018
        hand(g, at, e[0], e[1], math.degrees(math.atan2(d[1], d[0])))
    m = at.inner(0, 0, flip=flip_head)
    c = g.shape(m(blob([(-0.075, 0.79), (0.0, 0.775), (0.075, 0.79), (0.07, 0.85), (0.03, 0.88), (-0.04, 0.88), (-0.075, 0.84)])), hood_color or cap)
    if hat:
        g.shape(m(blob([(0.05, 0.94), (0.06, 0.88), (0.03, 0.845), (-0.035, 0.85), (-0.06, 0.9), (-0.045, 0.945)])), "brown", fine=True)
        g.shape(m(blob([(-0.13, 0.915), (-0.06, 0.94), (0.0, 0.945), (0.06, 0.94), (0.13, 0.915), (0.05, 0.92), (-0.05, 0.92)])), "umber", fine=True)
        g.shape(m(blob([(-0.06, 0.935), (-0.05, 0.99), (0.0, 1.005), (0.05, 0.99), (0.06, 0.935)])), cap)
    else:
        h = g.shape(m(blob([(-0.01, 0.985), (0.05, 0.96), (0.065, 0.9), (0.04, 0.845), (-0.04, 0.845), (-0.08, 0.88), (-0.13, 0.86), (-0.085, 0.93), (-0.06, 0.97)])), hood_color or cap)
        lines(g, m, [[(0.03, 0.96), (0.02, 0.9), (0.03, 0.85)], [(-0.03, 0.96), (-0.03, 0.9), (-0.05, 0.86)]], 0.007, 0.7, h)


def rower(g, at, color="ruby", cap=None, oar=True, reach=0.0):
    """The upper half of someone in a boat, bent to an oar, seen from behind. 1 is their standing height; [0, 0] is the thwart."""
    q = g.shape(at(blob([(-0.03, 0.42), (0.04, 0.42), (0.11, 0.35), (0.125, 0.2), (0.12, 0.0, 1), (-0.12, 0.0, 1), (-0.125, 0.2), (-0.1, 0.35)])), color, shade=(-1, 0, 0.5))
    lines(g, at, [[(0, 0.4), (0.01, 0.2), (0, 0.02)], [(0.06, 0.36), (0.07, 0.2), (0.06, 0.02)], [(-0.06, 0.36), (-0.07, 0.2), (-0.06, 0.02)]], 0.012, 0.75, q)
    if oar:
        sleeve(g, at, [(0.07, 0.34), (0.16, 0.24), (0.2 + reach, 0.3)], [0.085, 0.08, 0.05], color, None)
    hood(g, at.inner(0, -0.4), cap or color, turned=True)


# --- Things

def oar(g, at, a, b, wide=0.02):
    g.shape(at(limb([a, b], [wide, wide])), "gold", fine=True)
    d = (np.array(b) - a) / np.linalg.norm(np.array(b) - a)
    g.shape(at(limb([tuple(np.array(b) - d * 0.02), tuple(np.array(b) + d * 0.05), tuple(np.array(b) + d * 0.17)], [wide, wide * 3.2, wide * 2.6])), "gold", fine=True)


def lamp(g, at, flame=True, rays=0, ray_color="gold", frame="amber"):
    """A harbor lantern, 1 high, with its ring at the top."""
    if rays:
        for i in range(rays):
            a = 360 * i / rays + 7
            g.shape(at(wedge(0, 0.42, 0.3, 1.0 if i % 2 else 0.78, a - 115 / rays, a + 115 / rays, 3)), ray_color if i % 2 else "straw", fine=True)
    g.shape(at(ring(0, 0.96, 0.075, 0.03)), "gold", fine=True)
    g.shape(at(blob([(-0.3, 0.68, 1), (-0.16, 0.74), (-0.08, 0.88, 1), (0.08, 0.88, 1), (0.16, 0.74), (0.3, 0.68, 1)])), frame)
    body = g.shape(at(rect(-0.24, 0.12, 0.24, 0.68)), "straw" if flame else "ice", cuts=[at([(-0.085, 0), (-0.085, 1)]), at([(0.085, 0), (0.085, 1)])])
    if flame:
        g.shape(at(blob([(0, 0.62), (0.05, 0.5), (0.1, 0.38), (0.07, 0.24), (0, 0.19), (-0.07, 0.24), (-0.1, 0.38), (-0.04, 0.48)])), "gold")
        g.shape(at(blob([(0, 0.46), (0.045, 0.34), (0, 0.23), (-0.045, 0.34)])), "milk", fine=True)
    else:
        g.brush(at(rect(-0.02, 0.12, 0.02, 0.26)), 0.8, body)
        lines(g, at, [[(-0.2, 0.62), (-0.1, 0.5), (-0.16, 0.36)], [(-0.1, 0.5), (-0.02, 0.44)], [(0.18, 0.2), (0.1, 0.33), (0.16, 0.5)], [(0.1, 0.33), (0.02, 0.36)], [(0.2, 0.6), (0.1, 0.56)]], 0.018, 0.5, body)
    g.shape(at(rect(-0.3, 0.02, 0.3, 0.13)), frame)
    for x in (-0.24, 0.24):
        g.shape(at(rect(x - 0.022, 0.12, x + 0.022, 0.69)), frame, fine=True)


def bell(g, at, color="gold", clapper=True, yoke=True):
    """A bell 1 high, hanging from [0, 1]."""
    if yoke:
        g.shape(at(blob([(-0.42, 0.93, 1), (-0.36, 1.06), (0.36, 1.06), (0.42, 0.93, 1), (0.16, 0.94), (-0.16, 0.94)])), "brown")
    if clapper:
        g.shape(at(limb([(0, 0.2), (0.03, -0.05)], [0.05, 0.05])), "umber", fine=True)
        g.shape(at(ellipse(0.035, -0.08, 0.075)), "umber", fine=True)
    body = g.shape(at(blob([(-0.5, 0.0, 1), (-0.36, 0.17), (-0.29, 0.42), (-0.26, 0.68), (-0.15, 0.85), (0, 0.9), (0.15, 0.85), (0.26, 0.68), (0.29, 0.42), (0.36, 0.17), (0.5, 0.0, 1), (0.25, -0.035), (-0.25, -0.035)])), color,
        cuts=[at([(-1, 0.2), (1, 0.2)]), at([(-1, 0.63), (1, 0.63)]), at([(0.03, 0), (0.03, 1)])], shade=(1, 0, 0.75))
    for y in (0.08, 0.24, 0.59, 0.67):
        half = 0.42 - 0.2 * min(1, y * 2)
        lines(g, at, [[(-half - 0.1, y + 0.02), (0, y - 0.015), (half + 0.1, y + 0.02)]], 0.014, 0.75, body)
    for i in range(7):
        g.brush(at(ellipse(-0.21 + 0.07 * i, 0.625, 0.016)), 0.8, body)
    return body


def rope(g, points, wide=0.02, color="straw"):
    q = g.shape(limb(points, [wide, wide], 14), color, fine=True)
    path = bezier_smooth(points, False, 24)
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    for d in np.arange(0, far[-1], wide * 0.8):
        p = np.array([np.interp(d, far, path[:, 0]), np.interp(d, far, path[:, 1])])
        e = np.array([np.interp(d + wide * 0.8, far, path[:, 0]), np.interp(d + wide * 0.8, far, path[:, 1])]) - p
        e /= np.linalg.norm(e) + 1e-9
        n = np.array([-e[1], e[0]]) * wide * 0.5
        g.line([tuple(p - n), tuple(p + n + e * wide * 0.6)], wide * 0.16, 0.75, q, False, False)


def boat(g, at, hull=("brown", "amber", "ruby"), sail=None, mast=True, crew=(), oars=0, furled=False, mark=None):
    """A clinker-built island boat, 1 long, floating with its waterline at y = 0. The bow is to the right."""
    if mast:
        g.shape(at(limb([(0.03, 0.05), (0.03, 0.78)], [0.024, 0.016])), "brown", fine=True)
        lines(g, at, [[(0.03, 0.77), (0.5, 0.2)], [(0.03, 0.77), (-0.46, 0.17)]], 0.007, 0.8)
        if sail:
            s = g.shape(at(blob([(-0.27, 0.7, 1), (0.03, 0.725), (0.33, 0.7, 1), (0.37, 0.5), (0.31, 0.27, 1), (0.05, 0.245), (-0.23, 0.27, 1), (-0.2, 0.5)])), sail[0], cuts=[at([(x, 0), (x + 0.02, 1)]) for x in (-0.17, -0.07, 0.03, 0.13, 0.24)], shade=(-1, -0.3, 0.4))
            if len(sail) > 1:
                for i, x in enumerate((-0.12, 0.08, 0.285)):
                    g.shape(at(limb([(x, 0.71), (x + 0.035, 0.5), (x, 0.258)], [0.1, 0.1])).intersection(s), sail[1])
            if mark:
                mark(g, at.inner(0.05, 0.48, 0.3))
            g.shape(at(limb([(-0.31, 0.7), (0.37, 0.7)], [0.02, 0.02])), "brown", fine=True)
            lines(g, at, [[(-0.2, 0.44), (0.05, 0.41), (0.35, 0.44)]], 0.006, 0.6, s)
        elif furled:
            q = g.shape(at(limb([(-0.28, 0.66), (0.03, 0.685), (0.34, 0.66)], [0.045, 0.06, 0.045])), "white", fine=True)
            for x in np.linspace(-0.22, 0.28, 6):
                lines(g, at, [[(x, 0.7), (x + 0.015, 0.64)]], 0.01, 0.8, q)
    for x, color in crew:
        rower(g, at.inner(x, 0.07, 0.5), color, oar=oars > 0)
    for i in range(oars):
        x = -0.24 + 0.2 * i
        oar(g, at, (x + 0.1, 0.24), (x - 0.02, -0.1), 0.012)
    outline = blob([(-0.5, 0.25, 1), (-0.42, 0.13), (-0.2, 0.09), (0.1, 0.09), (0.36, 0.14), (0.55, 0.3, 1), (0.5, 0.1), (0.38, -0.05), (0.2, -0.11), (-0.2, -0.11), (-0.4, -0.05), (-0.47, 0.08)])
    whole = g.shape(at(outline), hull[0], cuts=[at([(-0.12, 0), (-0.1, 1)]), at([(0.2, 0), (0.24, 1)])])
    def strake(top, low):
        return blob([(-0.6, 0.27 + top), (-0.4, 0.12 + top), (0, 0.075 + top), (0.36, 0.13 + top), (0.6, 0.3 + top), (0.6, 0.3 + low), (0.36, 0.13 + low), (0, 0.075 + low), (-0.4, 0.12 + low), (-0.6, 0.27 + low)]).intersection(outline)
    for i, color in enumerate(hull[1:]):
        g.shape(at(strake(0.02 - 0.075 * i, -0.04 - 0.075 * i)), color, cuts=[at([(-0.02 + 0.1 * i, 0), (0.0 + 0.1 * i, 1)])])
    for t in (-0.02, -0.06, -0.1, -0.14):
        lines(g, at, [[(-0.45, 0.16 + t), (-0.2, 0.09 + t), (0.1, 0.08 + t), (0.36, 0.13 + t), (0.5, 0.22 + t)]], 0.006, 0.8, at(outline))
    for x in np.linspace(-0.36, 0.38, 9):
        g.brush(at(ellipse(x, 0.075 + 0.35 * abs(x) ** 2.2, 0.007)), 0.85, at(outline))


def sea(g, area, y0, y1, rows=5, colors=("deep", "blue", "sea", "sky"), size=0.16, crest="ice", cells=0.16, wild=1.0):
    """Rows of waves, the far ones first."""
    x0, _, x1, _ = area.bounds
    x0, x1 = min(x0, 0) - 0.1, max(x1, g.w) + 0.1
    for i in range(rows):
        t = i / max(rows - 1, 1)
        wide = size * (0.6 + 0.7 * t)
        top = y1 - (y1 - y0) * (i / rows)
        high = wide * 0.2 * wild
        off = (i % 2) * 0.5 + 0.17 * i
        points = []
        n = int((x1 - x0) / wide) + 2
        for j in range(-1, n + 1):
            a = x0 + (j + off) * wide
            points += [(a, top, 1), (a + wide * 0.35, top + high * 0.35), (a + wide * 0.72, top + high)]
            if wild > 0.9:
                points.append((a + wide * 0.92, top + high * 0.75))
        line = bezier_smooth(points, False, 5)
        body = Polygon(np.vstack([line, [(line[-1][0], y0 - 0.2), (line[0][0], y0 - 0.2)]])).buffer(0).intersection(area)
        color = colors[i % len(colors)]
        q = g.shape(body, color, cells, stretch=0.8, mix=(colors[(i + 1) % len(colors)],))
        foam = Polygon(np.vstack([line, (line - [0, 0.012 + 0.012 * t])[::-1]])).buffer(0).intersection(area)
        if crest:
            g.shape(foam, crest, 0.22, fine=True)
        for j in range(-1, n + 1):
            a = x0 + (j + off) * wide
            for d in (0.2, 0.42, 0.64):
                g.line([(a + wide * 0.02, top - wide * d * 0.5), (a + wide * 0.4, top + high * 0.3 - wide * d * 0.62), (a + wide * 0.78, top + high * 0.8 - wide * d * 0.72)], 0.0035 + 0.002 * t, 0.6, q)


def gull(g, at, body="white", tip="smoke", beak="gold", glide=0.0):
    """A sea bird in flight to the right, 1 from wing to wing."""
    far = g.shape(at(blob([(0.02, 0.05), (-0.08, 0.2), (-0.02, 0.4 + glide), (0.1, 0.56 + glide, 1), (0.12, 0.35), (0.14, 0.1)])), tip, cuts=[at([(-1, 0.34), (1, 0.38)])])
    lines(g, at, [[(0.06, 0.14), (0.03, 0.28), (0.09, 0.48)], [(0.1, 0.14), (0.08, 0.28), (0.1, 0.44)]], 0.012, 0.7, far)
    g.shape(at(blob([(-0.42, 0.06, 1), (-0.26, 0.05), (-0.22, -0.03), (-0.4, -0.05, 1), (-0.34, 0.0)])), tip, fine=True)
    g.shape(at(blob([(-0.3, 0.03), (-0.1, 0.09), (0.12, 0.1), (0.26, 0.12), (0.36, 0.09), (0.37, 0.03), (0.28, -0.02), (0.1, -0.07), (-0.1, -0.05)])), body)
    g.shape(at(Polygon([(0.355, 0.09), (0.47, 0.035), (0.365, 0.03)])), beak, fine=True)
    g.brush(at(ellipse(0.31, 0.08, 0.014)), 0.95)
    wing = g.shape(at(blob([(0.12, 0.06), (-0.02, 0.2), (-0.2, 0.32 + glide), (-0.42, 0.36 + glide), (-0.58, 0.3 + glide, 1), (-0.4, 0.2 + glide * 0.6), (-0.22, 0.05), (-0.06, 0.0)])), body, cuts=[at([(-0.36, 0), (-0.3, 1)])])
    g.shape(at(blob([(-0.36, 0.36 + glide), (-0.45, 0.355 + glide), (-0.58, 0.3 + glide, 1), (-0.45, 0.23 + glide), (-0.34, 0.24 + glide)])).intersection(wing), tip)
    lines(g, at, [[(0.04, 0.06), (-0.14, 0.15), (-0.34, 0.27 + glide)], [(0.0, 0.04), (-0.16, 0.1), (-0.32, 0.2 + glide)], [(0.05, 0.11), (-0.1, 0.22), (-0.3, 0.31 + glide)]], 0.012, 0.65, wing)


def seabird(g, at, kind="gannet"):
    """One large standing bird, 1 high, turned to the right."""
    looks = { # back, breast, head, beak, legs, how long the beak is, how thick, neck
        "gannet": ("milk", "white", "straw", "ice", "umber", 0.2, 0.05, 1.0), "puffin": ("night", "milk", "white", "ruby", "amber", 0.13, 0.12, 0.8), "gull": ("smoke", "milk", "milk", "gold", "rose", 0.14, 0.05, 0.9),
        "cormorant": ("moss", "umber", "umber", "gold", "black", 0.19, 0.035, 1.2), "tern": ("ice", "milk", "night", "ruby", "ruby", 0.17, 0.035, 0.85), "eider": ("milk", "night", "leaf", "gold", "amber", 0.13, 0.07, 0.8),
        "heron": ("smoke", "ice", "ice", "gold", "amber", 0.24, 0.035, 1.5), "oystercatcher": ("night", "milk", "night", "ruby", "rose", 0.25, 0.035, 0.85), "razorbill": ("night", "milk", "night", "smoke", "black", 0.13, 0.08, 0.85), "fulmar": ("smoke", "milk", "milk", "straw", "smoke", 0.1, 0.06, 0.8),
    }
    back, breast, head, beak, legs, long, thick, neck = looks[kind]
    top = 0.66 + 0.2 * neck
    for x in (-0.03, 0.07):
        g.shape(at(limb([(x, 0.3), (x + 0.02, 0.15), (x, 0.03)], [0.05, 0.028, 0.028])), legs, fine=True)
        g.shape(at(blob([(x - 0.03, 0.035), (x + 0.03, 0.05), (x + 0.12, 0.0), (x - 0.02, 0.0)])), legs, fine=True)
    g.shape(at(blob([(-0.3, 0.24), (-0.46, 0.13, 1), (-0.4, 0.27), (-0.24, 0.36)])), back)
    body = g.shape(at(blob([(-0.34, 0.24), (-0.1, 0.22), (0.12, 0.27), (0.21, 0.42), (0.2, 0.56), (0.15, top - 0.08), (0.02, top - 0.06), (0.0, 0.62), (-0.12, 0.5), (-0.3, 0.36)])), breast, cuts=[at([(-1, 0.6), (1, 0.56)])])
    lines(g, at, [[(0.16, 0.5), (0.13, 0.42), (0.15, 0.36)], [(0.12, 0.42), (0.09, 0.35), (0.1, 0.3)], [(0.17, 0.42), (0.15, 0.35), (0.12, 0.31)]], 0.01, 0.55, body)
    wing = g.shape(at(blob([(0.08, 0.58), (0.11, 0.42), (0.0, 0.31), (-0.22, 0.24), (-0.44, 0.16, 1), (-0.32, 0.35), (-0.14, 0.52)])), back, cuts=[at([(-0.2, 0), (-0.1, 1)])], shade=(-1, -1, 0.4))
    lines(g, at, [[(0.05, 0.5), (-0.1, 0.38), (-0.36, 0.22)], [(0.07, 0.42), (-0.06, 0.33), (-0.28, 0.23)], [(0.0, 0.53), (-0.14, 0.43), (-0.34, 0.28)], [(0.04, 0.55), (0.06, 0.46), (0.02, 0.38)]], 0.013, 0.7, wing)
    bill = blob([(0.15, top - 0.03 + thick), (0.17 + long * 0.6, top + 0.01 + thick * 0.4), (0.18 + long, top - 0.045, 1), (0.16, top - 0.03 - thick * 0.6)])
    g.shape(at(bill), beak, fine=True)
    if kind == "puffin":
        g.shape(at(limb([(0.2, top + 0.07), (0.235, top - 0.0), (0.21, top - 0.08)], [0.03, 0.035])).intersection(at(bill)), "gold", fine=True)
    g.shape(at(blob([(0.0, top - 0.09), (-0.015, top + 0.02), (0.05, top + 0.085), (0.13, top + 0.07), (0.185, top), (0.16, top - 0.07), (0.08, top - 0.1)])), head)
    if kind in ("tern", "razorbill", "oystercatcher"):
        g.shape(at(blob([(0.02, top - 0.09), (0.06, top - 0.03), (0.17, top - 0.03), (0.16, top - 0.09), (0.08, top - 0.12)])), "white", fine=True) if kind == "tern" else None
    g.shape(at(ellipse(0.108, top + 0.018, 0.016)), "gold" if head in ("night", "umber", "leaf") else "black", fine=True)


def fish(g, at, color="sky", belly="ice"):
    q = g.shape(at(blob([(-0.5, 0.16, 1), (-0.33, 0.02), (-0.1, 0.13), (0.2, 0.12), (0.47, 0.0, 1), (0.2, -0.12), (-0.1, -0.12), (-0.33, -0.02), (-0.5, -0.16, 1), (-0.42, 0)])), color)
    g.shape(at(blob([(-0.32, -0.02), (0.0, 0.0), (0.46, -0.01), (0.2, -0.12), (-0.1, -0.12)])).intersection(q), belly, fine=True)
    g.brush(at(ellipse(0.33, 0.03, 0.022)), 0.9)
    lines(g, at, [[(0.24, 0.1), (0.2, 0.0), (0.24, -0.09)], [(-0.48, 0.1), (-0.36, 0.01)], [(-0.48, -0.1), (-0.36, -0.01)]] + [[(x, 0.07), (x - 0.03, 0.03), (x, -0.01)] for x in np.arange(-0.2, 0.18, 0.07)], 0.016, 0.7, q)


def moon(g, at, color="milk"):
    g.shape(at(ellipse(0, 0, 0.5).difference(ellipse(0.2, 0.08, 0.42))), color)


def sun(g, at, rays=12, colors=("gold", "amber")):
    for i in range(rays):
        a = 360 * i / rays
        g.shape(at(wedge(0, 0, 0.26, 0.5, a - 150 / rays, a + 150 / rays, 3)), colors[i % 2], fine=True)
    q = g.shape(at(ellipse(0, 0, 0.27)), "straw")
    g.brush(at(ring(0, 0, 0.22, 0.02)), 0.6, q)


def tower(g, at, light=True, stone="white", roof="ruby", rays=0):
    """The harbor tower with its lamp room, 1 high."""
    if rays:
        for i in range(rays):
            a = 360 * i / rays + 5
            g.shape(at(wedge(0, 0.74, 0.1, 0.62 if i % 2 else 0.45, a - 100 / rays, a + 100 / rays, 3)), "gold" if i % 2 else "straw", fine=True)
    q = g.shape(at(Polygon([(-0.17, 0), (0.17, 0), (0.125, 0.62), (-0.125, 0.62)])), stone, 0.12 * at.k, stretch=0.6, shade=(1, 0, 0.6))
    for i in range(9):
        y = 0.05 + 0.065 * i
        g.line(at([(-0.18, y), (0.18, y)]), 0.006 * at.k, 0.55, q, False)
        for x in np.arange(-0.18, 0.2, 0.08):
            g.line(at([(x + 0.04 * (i % 2), y), (x + 0.04 * (i % 2), y + 0.065)]), 0.005 * at.k, 0.45, q, False)
    g.brush(at(blob([(-0.045, 0.0, 1), (-0.045, 0.1), (0, 0.15), (0.045, 0.1), (0.045, 0.0, 1)])), 0.9, q)
    g.brush(at(rect(-0.02, 0.33, 0.02, 0.43)), 0.9, q)
    g.shape(at(rect(-0.17, 0.61, 0.17, 0.655)), "gold", fine=True)
    g.shape(at(rect(-0.1, 0.655, 0.1, 0.83)), "straw" if light else "night", cuts=[at([(-0.03, 0), (-0.03, 1)]), at([(0.04, 0), (0.04, 1)])])
    g.shape(at(Polygon([(-0.14, 0.83), (0.14, 0.83), (0, 1.0)])), roof)


def cottage(g, at, wall="milk", roof="amber", lit=True):
    g.shape(at(Polygon([(-0.5, 0), (0.5, 0), (0.5, 0.42), (-0.5, 0.42)])), wall)
    r = g.shape(at(Polygon([(-0.58, 0.4), (0.58, 0.4), (0.42, 0.86), (-0.42, 0.86)])), roof)
    lines(g, at, [[(-0.5, y), (0.5, y)] for y in (0.5, 0.6, 0.7, 0.8)], 0.02, 0.6, r)
    for x in (-0.28, 0.28):
        g.shape(at(rect(x - 0.08, 0.14, x + 0.08, 0.31)), "gold" if lit else "night", fine=True)
    g.shape(at(rect(-0.07, 0, 0.07, 0.29)), "umber", fine=True)


def rocks(g, points, color="stone", cells=0.1):
    q = g.shape(blob(points), color, cells, rough=True, mix=("smoke", "brown"), shade=(1, -1, 0.5))
    return q


def anchor(g, at, color="smoke"):
    g.shape(at(unary_union([limb([(0, 0.1), (0, 0.8)], [0.09, 0.07]), limb([(-0.24, 0.68), (0.24, 0.68)], [0.07, 0.07]), ring(0, 0.88, 0.1, 0.045),
        limb([(-0.36, 0.34), (-0.26, 0.12), (0, 0.04), (0.26, 0.12), (0.36, 0.34)], [0.05, 0.1, 0.05]), Polygon([(-0.46, 0.24), (-0.26, 0.3), (-0.38, 0.44)]), Polygon([(0.46, 0.24), (0.26, 0.3), (0.38, 0.44)])])), color)


def sheep(g, at, wool="milk"):
    for x in (-0.2, -0.1, 0.13, 0.22):
        g.shape(at(limb([(x, 0.28), (x, 0.0)], [0.055, 0.04])), "umber", fine=True)
    q = g.shape(at(unary_union([ellipse(-0.02, 0.42, 0.33, 0.2)] + [ellipse(-0.02 + 0.31 * math.cos(a), 0.42 + 0.18 * math.sin(a), 0.08) for a in np.linspace(0, 2 * math.pi, 13)])), wool)
    for i in range(16):
        x, y = -0.26 + 0.075 * (i % 7) + 0.03 * (i // 7), 0.33 + 0.085 * (i // 7)
        lines(g, at, [[(x, y), (x + 0.025, y + 0.035), (x + 0.05, y)]], 0.012, 0.6, q)
    g.shape(at(blob([(0.3, 0.6), (0.42, 0.62), (0.52, 0.48), (0.46, 0.43), (0.36, 0.47), (0.28, 0.52)])), "umber")


def barley(g, x, y, h, lean=0.0, color="gold"):
    g.shape(limb([(x, y), (x + lean * 0.3 * h, y + h * 0.55), (x + lean * h, y + h)], [0.007, 0.005]), color, fine=True)
    for i in range(5):
        t = 0.68 + 0.075 * i
        cx, cy = x + lean * h * t ** 1.6, y + h * t
        for s in (-1, 1):
            g.shape(ellipse(cx + s * h * 0.035, cy, h * 0.03, h * 0.055, -s * 24, 5), color, fine=True)


def crate(g, at, number="", color="amber"):
    q = g.shape(at(rect(-0.5, 0, 0.5, 0.7)), color, cuts=[at([(-1, 0.24), (1, 0.24)]), at([(-1, 0.47), (1, 0.47)])])
    for x in (-0.43, 0.43):
        g.shape(at(rect(x - 0.07, 0, x + 0.07, 0.7)), "brown", fine=True)
    if number:
        g.words(number, *at([(0, 0.27)])[0], 0.2 * at.k, "serif_bold")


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
