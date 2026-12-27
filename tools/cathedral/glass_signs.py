"""Christian signs for the cathedral's glass: drawn in pieces as a glazier would cut them, for roundels and the light
table, and as small paint marks for quarries and borders. Each fits a circle of radius 0.42 round [0, 0]."""
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.ttLib import TTFont

from glass_engine import *

_FONTS = {}


def letters(text, height, font="serif_bold", gap=0.0):
    """Words as shapes, with their middle at [0, 0]."""
    if font not in _FONTS:
        f = TTFont(next((ROOT / "art/fonts").glob(font + ".*tf")))
        _FONTS[font] = (f.getGlyphSet(), f.getBestCmap(), f["OS/2"].sCapHeight or 1400)
    glyphs, table, tall = _FONTS[font]
    out, x = Polygon(), 0.0
    for c in text:
        pen = DecomposingRecordingPen(glyphs)
        glyphs[table[ord(c)]].draw(pen)
        path, shape = [], Polygon()
        for what, p in pen.value:
            if what == "moveTo":
                path = [p[0]]
            elif what == "lineTo":
                path.append(p[0])
            elif what == "qCurveTo":
                q = list(p)
                for i in range(len(q) - 1):
                    end = q[i + 1] if i == len(q) - 2 else ((q[i][0] + q[i + 1][0]) / 2, (q[i][1] + q[i + 1][1]) / 2)
                    a = path[-1]
                    path += [tuple((1 - t) ** 2 * a[k] + 2 * t * (1 - t) * q[i][k] + t * t * end[k] for k in (0, 1)) for t in (0.25, 0.5, 0.75, 1)]
            elif what == "curveTo":
                a = path[-1]
                path += [tuple((1 - t) ** 3 * a[k] + 3 * t * (1 - t) ** 2 * p[0][k] + 3 * t * t * (1 - t) * p[1][k] + t ** 3 * p[2][k] for k in (0, 1)) for t in (0.2, 0.4, 0.6, 0.8, 1)]
            elif what in ("closePath", "endPath") and len(path) > 2:
                shape = shape.symmetric_difference(Polygon(path).buffer(0))
        out = out.union(affinity.translate(shape, x, 0))
        x += glyphs[table[ord(c)]].width + gap * tall
    k = height / tall
    x0, y0, x1, y1 = out.bounds
    return affinity.scale(affinity.translate(out, -(x0 + x1) / 2, -(y0 + y1) / 2), k, k, origin=(0, 0))


def patty(size=0.4, wide=0.07, flare=0.17, foot=0.0):
    """A cross whose arms widen toward their ends."""
    arm = Polygon([(-wide, 0), (-flare, size), (flare, size), (wide, 0)])
    return unary_union([affinity.rotate(arm, 90 * i, (0, 0)) for i in range(4)] + [rect(-wide, -wide, wide, wide), affinity.translate(affinity.scale(affinity.rotate(arm, 180, (0, 0)), 1, 1 + foot, origin=(0, 0)), 0, 0)])


def latin(w=0.27, up=0.24, down=0.42, thick=0.1):
    t = thick / 2
    return unary_union([rect(-t, -down, t, up + t * 2), rect(-w, up - thick - 0.02, w, up - 0.02)])


def rays(g, m, n=16, r0=0.1, r1=0.54, colors=("gold", "straw")):
    for i in range(n):
        g.shape(m(wedge(0, 0, r0, r1 if i % 2 else r1 * 0.8, 360 * (i - 0.27) / n, 360 * (i + 0.27) / n, 3)), colors[i % 2], fine=True)


def cross(g, m, color="gold", inner="ruby"):
    q = g.shape(m(patty(0.42)), color, cuts=[m([(-1, -1), (1, 1)]), m([(-1, 1), (1, -1)])])
    g.shape(m(ellipse(0, 0, 0.13)), "milk")
    g.shape(m(ellipse(0, 0, 0.075)), inner, fine=True)
    for i in range(4):
        g.line(m([affinity.rotate(Point(0, y), 90 * i, (0, 0)).coords[0] for y in (0.17, 0.37)]), 0.012 * m.k, 0.7, q, False, False)


def tall_cross(g, m, color="gold", halo=True):
    if halo:
        rays(g, At(m.x, m.y + 0.17 * m.k, m.k), 16, 0.1, 0.4, ("straw", "gold"))
    g.shape(m(latin()), color, cuts=[m([(-1, 0.115), (1, 0.115)]), m([(-1, 0.225), (1, 0.225)]), m([(-1, -0.16), (1, -0.16)])])
    g.line(m([(0, -0.38), (0, 0.32)]), 0.012 * m.k, 0.6, None, False, False)
    g.line(m([(-0.25, 0.17), (0.25, 0.17)]), 0.012 * m.k, 0.6, None, False, False)


def chi_rho(g, m, color="gold", sides=True):
    for s in (-1, 1):
        g.shape(m(limb([(-0.25 * s, 0.2), (0.25 * s, -0.3)], [0.1, 0.075, 0.1])), color)
    g.shape(m(ring(0.075, 0.24, 0.17, 0.085).difference(rect(-1, -1, 0.0, 1))), color)
    g.shape(m(rect(-0.05, -0.42, 0.045, 0.42)), color, cuts=[m([(-1, -0.05), (1, -0.05)])])
    if sides:
        g.shape(m(affinity.translate(letters("A", 0.15), -0.3, -0.03)), "milk", fine=True)
        g.shape(m(affinity.translate(letters("Ω", 0.15, "garamond"), 0.3, -0.03)), "milk", fine=True)


def ihs(g, m, color="gold"):
    word = affinity.translate(letters("IHS", 0.36, gap=0.04), 0, -0.1)
    x0, y0, x1, y1 = word.bounds
    word = affinity.scale(word, min(1, 0.74 / (x1 - x0)), 1, origin=(0, 0))
    g.shape(m(word), color)
    for q in (rect(-0.028, -0.06, 0.028, 0.42), rect(-0.12, 0.24, 0.12, 0.3)):
        g.shape(m(q), "milk", fine=True)
    for x in (-0.1, 0, 0.1): # Three nails, as the sign often has
        g.shape(m(Polygon([(x - 0.028, -0.32), (x + 0.028, -0.32), (x * 0.6 + 0.004, -0.46), (x * 0.6 - 0.004, -0.46)])), "milk", fine=True)


def alpha_omega(g, m, color="gold"):
    g.shape(m(affinity.translate(letters("A", 0.42), -0.21, 0)), color)
    g.shape(m(affinity.translate(affinity.scale(letters("Ω", 0.42, "garamond"), 0.86, 1), 0.22, 0)), color)


def lamb(g, m, flag=True, halo=True):
    """The Lamb of God: standing, looking back, with the banner of the resurrection."""
    if flag:
        g.shape(m(limb([(0.03, -0.42), (0.0, 0.46)], [0.026, 0.026])), "gold", fine=True)
        cloth = g.shape(m(blob([(0.012, 0.42, 1), (0.16, 0.46), (0.34, 0.4), (0.44, 0.44, 1), (0.4, 0.33, 1), (0.44, 0.2, 1), (0.32, 0.17), (0.16, 0.22), (0.014, 0.18, 1)])), "milk")
        g.shape(m(limb([(0.0, 0.31), (0.2, 0.33), (0.45, 0.31)], [0.05, 0.05])).intersection(cloth), "ruby", fine=True)
        g.shape(m(limb([(0.15, 0.1), (0.16, 0.5)], [0.05, 0.05])).intersection(cloth), "ruby", fine=True)
        c = m.inner(0.0, 0.47, 0.13)
        g.shape(c(latin(0.3, 0.3, 0.3, 0.16)), "gold", fine=True)
    for x, lean in ((-0.2, -0.03), (-0.12, 0.05), (0.17, -0.02), (0.25, 0.03)):
        leg = g.shape(m(limb([(x, -0.12), (x + lean * 0.4, -0.27), (x + lean, -0.41)], [0.085, 0.045, 0.045])), "milk", fine=True)
        g.brush(m(ellipse(x + lean, -0.41, 0.04, 0.02)), 0.8, leg)
    body = g.shape(m(blob([(-0.31, 0.02), (-0.22, 0.13), (-0.04, 0.11), (0.14, 0.13), (0.29, 0.09), (0.35, -0.03), (0.3, -0.17), (0.1, -0.2), (-0.1, -0.21), (-0.27, -0.14)])), "milk")
    g.shape(m(blob([(0.33, 0.02), (0.41, -0.04), (0.42, -0.17), (0.37, -0.22), (0.34, -0.12)])), "milk", fine=True) # Tail
    if halo:
        h = At(*m([(-0.25, 0.23)])[0], m.k * 0.19, m.flip)
        disc = g.shape(h(ellipse(0, 0, 1)), "gold")
        for a in (0, 90, 180):
            g.shape(h(wedge(0, 0, 0.1, 0.93, a - 11, a + 11, 4)), "ruby", fine=True)
        for k in range(20):
            g.brush(h(ellipse(0.92 * math.cos(k * math.pi / 10), 0.92 * math.sin(k * math.pi / 10), 0.035)), 0.8, disc)
    neck = g.shape(m(blob([(-0.31, -0.02), (-0.32, 0.12), (-0.28, 0.22), (-0.18, 0.23), (-0.12, 0.1), (-0.1, 0.02)])), "milk")
    head = g.shape(m(blob([(-0.3, 0.3), (-0.22, 0.32), (-0.16, 0.26), (-0.09, 0.2), (-0.075, 0.155), (-0.12, 0.13), (-0.2, 0.16), (-0.28, 0.19), (-0.32, 0.25)])), "milk")
    ear = g.shape(m(blob([(-0.29, 0.27), (-0.37, 0.26), (-0.42, 0.2), (-0.36, 0.2), (-0.29, 0.23)])), "straw", fine=True)
    g.brush(m(ellipse(-0.19, 0.245, 0.02, 0.014)), 0.95, head)
    g.line(m([(-0.085, 0.165), (-0.12, 0.165), (-0.14, 0.18)]), 0.008 * m.k, 0.8, head)
    g.brush(m(ellipse(-0.09, 0.185, 0.01)), 0.9, head)
    for x in np.arange(-0.3, 0.36, 0.062): # Curls of wool
        for y in np.arange(-0.18, 0.2, 0.058):
            c = (x + 0.03 * (int(round(y / 0.058)) % 2), y)
            on = neck if Point(*m([c])[0]).within(neck) else body
            g.line(m([(c[0] - 0.02, c[1]), (c[0] - 0.012, c[1] + 0.018), (c[0] + 0.012, c[1] + 0.016), (c[0] + 0.016, c[1] - 0.002), (c[0], c[1] - 0.004)]), 0.0085 * m.k, 0.62, on)


def dove(g, m, halo=True, glory=True):
    """The Holy Spirit as a dove, coming down."""
    if glory:
        rays(g, m, 20, 0.1, 0.53)
    if halo:
        h = At(*m([(0, -0.19)])[0], m.k * 0.16)
        g.shape(h(ellipse(0, 0, 1)), "gold")
        for a in (-90, 0, 180):
            g.shape(h(wedge(0, 0, 0.1, 0.93, a - 12, a + 12, 4)), "ruby", fine=True)
    for s in (-1, 1):
        w = m.inner(0, 0, 1, s < 0)
        wing = g.shape(w(blob([(0.04, 0.02), (0.14, 0.1), (0.26, 0.24), (0.42, 0.3, 1), (0.42, 0.18), (0.37, 0.05), (0.28, -0.04), (0.17, -0.08), (0.05, -0.08)])), "milk", cuts=[w([(0.0, 0.0), (0.42, 0.17)])])
        for k in range(6):
            t = k / 5
            g.line(w([(0.13 + 0.05 * t, -0.055 + 0.13 * t), (0.27 + 0.07 * t, -0.02 + 0.2 * t), (0.31 + 0.1 * t, 0.0 + 0.27 * t)]), 0.011 * m.k, 0.75, wing)
        for k in range(4):
            g.line(w([(0.08 + 0.028 * k, -0.045 + 0.042 * k), (0.115 + 0.03 * k, -0.03 + 0.043 * k), (0.12 + 0.03 * k, -0.0 + 0.043 * k)]), 0.009 * m.k, 0.6, wing)
    tail = g.shape(m(blob([(-0.045, 0.1), (-0.13, 0.36, 1), (-0.05, 0.4), (0.05, 0.4), (0.13, 0.36, 1), (0.045, 0.1)])), "milk")
    for x in (-0.07, -0.025, 0.025, 0.07):
        g.line(m([(x * 0.4, 0.16), (x, 0.37)]), 0.011 * m.k, 0.7, tail, False, False)
    body = g.shape(m(blob([(0, 0.18), (0.075, 0.08), (0.085, -0.05), (0.055, -0.15), (0.04, -0.23), (0.0, -0.265), (-0.04, -0.23), (-0.055, -0.15), (-0.085, -0.05), (-0.075, 0.08)])), "milk")
    g.shape(m(Polygon([(-0.022, -0.25), (0.022, -0.25), (0, -0.32)])), "amber", fine=True)
    for x in (-0.024, 0.024):
        g.brush(m(ellipse(x, -0.2, 0.01)), 0.95, body)
    for y in np.arange(-0.1, 0.12, 0.04):
        for x in (-0.03, 0.0, 0.03):
            g.line(m([(x - 0.013, y + 0.01), (x, y - 0.005), (x + 0.013, y + 0.01)]), 0.007 * m.k, 0.5, body, True, False)


def pelican(g, m):
    """A pelican feeding her young from her breast, an old sign for Christ."""
    nest = g.shape(m(blob([(-0.4, -0.18), (-0.3, -0.36), (0, -0.43), (0.3, -0.36), (0.4, -0.18), (0, -0.26)])), "brown")
    for i in range(9):
        g.line(m([(-0.36 + 0.08 * i, -0.24 - 0.05 * (i % 2)), (-0.3 + 0.08 * i, -0.33)]), 0.012 * m.k, 0.7, nest)
    for s in (-1, 1):
        w = m.inner(0, 0, 1, s < 0)
        wing = g.shape(w(blob([(0.06, 0.1), (0.2, 0.22), (0.35, 0.42, 1), (0.42, 0.22), (0.4, 0.02), (0.28, -0.12), (0.1, -0.16)])), "milk", cuts=[w([(0.05, 0.0), (0.42, 0.22)])])
        for k in range(6):
            g.line(w([(0.16 + 0.02 * k, -0.08 + 0.045 * k), (0.26 + 0.018 * k, -0.04 + 0.065 * k), (0.31 + 0.013 * k, 0.03 + 0.07 * k)]), 0.011 * m.k, 0.72, wing)
    body = g.shape(m(blob([(-0.1, 0.12), (0.0, 0.18), (0.11, 0.1), (0.15, -0.08), (0.08, -0.25), (-0.08, -0.25), (-0.15, -0.08)])), "milk")
    for y in np.arange(-0.2, 0.06, 0.05):
        for x in (-0.06, 0.0, 0.06):
            g.line(m([(x - 0.018, y + 0.012), (x, y - 0.007), (x + 0.018, y + 0.012)]), 0.008 * m.k, 0.5, body, True, False)
    neck = g.shape(m(limb([(0.03, 0.1), (0.11, 0.24), (0.06, 0.36), (-0.04, 0.33)], [0.12, 0.09, 0.085, 0.09])), "milk")
    g.shape(m(blob([(-0.05, 0.38), (-0.1, 0.32), (-0.045, 0.02, 1), (-0.0, 0.28)])), "gold", fine=True)
    g.brush(m(ellipse(-0.015, 0.34, 0.014)), 0.95, neck)
    for i, (x, y) in enumerate(((-0.045, 0.0), (-0.075, -0.07), (-0.02, -0.08))):
        g.shape(m(blob([(x, y + 0.03), (x + 0.018, y - 0.015), (x, y - 0.03), (x - 0.018, y - 0.015)])), "ruby", fine=True)
    for x in (-0.2, 0.0, 0.2): # Three chicks
        c = g.shape(m(blob([(x - 0.07, -0.24), (x - 0.05, -0.13), (x, -0.08), (x + 0.05, -0.13), (x + 0.07, -0.24)])), "straw", fine=True)
        g.shape(m(Polygon([(x - 0.025, -0.1), (x + 0.025, -0.1), (x - x * 0.1, -0.02)])), "amber", fine=True)
        for s in (-1, 1):
            g.brush(m(ellipse(x + s * 0.022, -0.14, 0.009)), 0.95, c)


def key(g, m, color="gold"):
    """One key, upright, with its bow below and its bit to the right."""
    g.shape(m(rect(-0.032, -0.2, 0.032, 0.42)), color, cuts=[m([(-1, 0.1), (1, 0.1)])])
    bit = rect(0.02, 0.2, 0.2, 0.4).difference(unary_union([rect(0.09, 0.28, 0.13, 0.42), rect(0.12, 0.27, 0.3, 0.325), rect(0.09, 0.18, 0.13, 0.24)]))
    g.shape(m(bit), color)
    for x, y in ((-0.085, -0.27), (0.085, -0.27), (0, -0.37)):
        g.shape(m(ring(x, y, 0.082, 0.042)), color, fine=True)
    g.shape(m(ellipse(0, -0.29, 0.045)), color, fine=True)
    g.shape(m(rect(-0.06, -0.2, 0.06, -0.165)), color, fine=True)


def keys(g, m, colors=("gold", "milk")):
    """The crossed keys of Peter."""
    key(g, m.inner(0, 0, 0.98, True, 42), colors[1])
    key(g, m.inner(0, 0, 0.98, False, -42 + 0), colors[0])
    g.shape(m(ellipse(0, 0, 0.06)), "ruby", fine=True)


def chalice(g, m, host=True):
    if host:
        rays(g, At(m.x, m.y + 0.25 * m.k, m.k), 14, 0.1, 0.27, ("straw", "gold"))
        h = g.shape(m(ellipse(0, 0.25, 0.15)), "milk")
        g.brush(m(affinity.translate(affinity.scale(latin(0.24, 0.2, 0.3, 0.09), 0.3, 0.3, origin=(0, 0)), 0, 0.26)), 0.65, h)
    cup = g.shape(m(blob([(-0.2, 0.12, 1), (-0.19, -0.02), (-0.1, -0.12), (-0.035, -0.15, 1), (0.035, -0.15, 1), (0.1, -0.12), (0.19, -0.02), (0.2, 0.12, 1)])), "gold")
    g.line(m([(-0.19, 0.06), (0, 0.045), (0.19, 0.06)]), 0.012 * m.k, 0.7, cup)
    for x in (-0.11, 0, 0.11):
        g.brush(m(ellipse(x, -0.03, 0.028, 0.045)), 0.55, cup)
    g.shape(m(rect(-0.03, -0.33, 0.03, -0.15)), "gold", fine=True)
    g.shape(m(ellipse(0, -0.23, 0.075, 0.042)), "ruby", fine=True)
    foot = g.shape(m(blob([(-0.03, -0.3, 1), (-0.09, -0.36), (-0.19, -0.4, 1), (-0.19, -0.44, 1), (0.19, -0.44, 1), (0.19, -0.4, 1), (0.09, -0.36), (0.03, -0.3, 1)])), "gold")
    g.line(m([(-0.19, -0.405), (0.19, -0.405)]), 0.012 * m.k, 0.7, foot, False, False)


def thorns(g, m):
    """The crown of thorns round three nails."""
    for k, phase in enumerate((0, 60, 120)):
        pts = [((0.3 + 0.035 * math.sin(math.radians(3 * a + phase * 3))) * math.cos(math.radians(a)), (0.3 + 0.035 * math.sin(math.radians(3 * a + phase * 3))) * math.sin(math.radians(a))) for a in range(0, 361, 15)]
        g.shape(m(LineString(pts).buffer(0.021)), ("leaf", "green", "leaf")[k], fine=True)
    for i in range(16):
        a = 22.5 * i + 6
        way = 1 if i % 2 else -1
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        r = 0.32 if way > 0 else 0.27
        tip = (r + way * 0.11)
        g.shape(m(Polygon([(r * c - 0.02 * s, r * s + 0.02 * c), (r * c + 0.02 * s, r * s - 0.02 * c), (tip * math.cos(math.radians(a + 9)), tip * math.sin(math.radians(a + 9)))])), "straw", fine=True)
    for t in (-28, 0, 28):
        n = m.inner(0, -0.13, 1, False, t)
        g.shape(n(unary_union([Polygon([(-0.022, 0.24), (0.022, 0.24), (0.004, 0.0), (-0.004, 0.0)]), rect(-0.045, 0.24, 0.045, 0.275)])), "milk", fine=True)


def lily(g, m, color="milk"):
    """Mary's lily: a stem with three flowers."""
    g.shape(m(limb([(0.0, -0.46), (0.02, -0.15), (0.0, 0.18)], [0.035, 0.028])), "leaf", fine=True)
    for x, y, t in ((-0.03, -0.3, 58), (0.03, -0.2, -55), (0.0, -0.4, -70), (0.0, -0.36, 74)):
        g.shape(m(affinity.translate(affinity.rotate(blob([(0, 0, 1), (0.045, 0.13), (0, 0.27, 1), (-0.045, 0.13)]), t, (0, 0)), x, y)), "leaf", fine=True)
    for x, y, t, k in ((-0.2, 0.05, 40, 0.82), (0.2, 0.05, -40, 0.82), (0.0, 0.2, 0, 1.0)):
        g.shape(m(limb([(0, -0.12), (x * 0.6, y - 0.1), (x, y)], [0.022, 0.018])), "leaf", fine=True)
        f = m.inner(x, y, k, False, t)
        for a, tone in ((34, "white"), (-34, "white"), (0, color)):
            p = g.shape(f(affinity.rotate(blob([(0, -0.03, 1), (0.062, 0.1), (0.05, 0.18), (0, 0.26, 1), (-0.05, 0.18), (-0.062, 0.1)]), a, (0, 0))), tone, fine=True)
            g.line(f([affinity.rotate(Point(0, q), a, (0, 0)).coords[0] for q in (0.03, 0.2)]), 0.009 * m.k, 0.6, p, True, False)
        for s in (-0.02, 0.02):
            g.shape(f(ellipse(s, 0.06, 0.014, 0.03)), "gold", fine=True)


def anchor_cross(g, m, color="gold"):
    """The anchor of hope, whose stock is a cross."""
    g.shape(m(limb([(-0.33, -0.12), (-0.27, -0.3), (0, -0.42), (0.27, -0.3), (0.33, -0.12)], [0.03, 0.085, 0.1, 0.085, 0.03])), color, cuts=[m([(0, -1), (0, 1)])])
    for s in (-1, 1):
        g.shape(m(Polygon([(s * 0.21, -0.17), (s * 0.43, -0.17), (s * 0.35, 0.02)])), color, fine=True)
    g.shape(m(rect(-0.036, -0.4, 0.036, 0.36)), color, cuts=[m([(-1, 0.0), (1, 0.0)])])
    g.shape(m(rect(-0.24, 0.13, 0.24, 0.205)), color, cuts=[m([(-0.036, -1), (-0.036, 1)]), m([(0.036, -1), (0.036, 1)])])
    g.shape(m(ring(0, 0.39, 0.075, 0.035)), "milk", fine=True)


def burning_bush(g, m):
    """The bush that burned and was not consumed (Exodus 3:2)."""
    for x, y, h, w, c in ((-0.26, -0.12, 0.38, 0.11, "ruby"), (0.26, -0.12, 0.38, 0.11, "ruby"), (-0.14, -0.05, 0.46, 0.12, "amber"), (0.14, -0.05, 0.46, 0.12, "amber"), (0, 0.0, 0.5, 0.14, "gold")):
        g.shape(m(blob([(x, y + h, 1), (x + w * 0.35, y + h * 0.62), (x + w, y + h * 0.28), (x + w * 0.8, y - 0.06), (x, y - 0.12), (x - w * 0.8, y - 0.06), (x - w, y + h * 0.3), (x - w * 0.45, y + h * 0.55)])), c)
    for pts in ([(0, -0.44), (0.01, -0.2), (0.0, 0.16)], [(0.0, -0.3), (-0.13, -0.14), (-0.22, 0.05)], [(0.0, -0.26), (0.13, -0.1), (0.21, 0.08)]):
        g.shape(m(limb(pts, [0.05, 0.022])), "brown", fine=True)
    for x, y, t in ((-0.3, 0.0, 60), (-0.2, 0.12, 10), (-0.13, -0.05, 45), (-0.26, -0.17, 90), (0.3, 0.02, -60), (0.2, 0.15, -10), (0.12, -0.02, -45), (0.25, -0.15, -90), (0.05, 0.12, -30), (-0.05, 0.2, 25), (0.02, 0.29, 0), (-0.12, -0.22, 80), (0.13, -0.24, -80)):
        g.shape(m(affinity.translate(affinity.rotate(ellipse(0, 0, 0.036, 0.075), t, (0, 0)), x, y)), "leaf" if x < 0 else "green", fine=True)
    g.shape(m(blob([(-0.34, -0.4), (-0.12, -0.36), (0.14, -0.37), (0.34, -0.4), (0.2, -0.47), (-0.2, -0.47)])), "moss")


def star_of_bethlehem(g, m, tail=True):
    if tail:
        g.shape(m(Polygon([(-0.05, 0.1), (0.05, 0.1), (0.012, -0.5), (-0.012, -0.5)])), "straw", fine=True)
    for i in range(8):
        a = 45 * i + 90
        r = 0.42 if i % 2 == 0 else 0.25
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        for w, color in ((1, "gold"), (-1, "straw")):
            q = math.radians(a + 22.5 * w)
            g.shape(m(Polygon([(0, 0.1), (r * c, 0.1 + r * s), (0.12 * math.cos(q), 0.1 + 0.12 * math.sin(q))])), color, fine=True)


def three_crowns(g, m):
    for x, y in ((-0.2, -0.2), (0.2, -0.2), (0, 0.14)):
        q = g.shape(m(Polygon([(x - 0.15, y), (x - 0.19, y + 0.2), (x - 0.09, y + 0.1), (x, y + 0.23), (x + 0.09, y + 0.1), (x + 0.19, y + 0.2), (x + 0.15, y)])), "gold")
        g.shape(m(rect(x - 0.15, y - 0.05, x + 0.15, y)), "ruby", fine=True)


def fishes(g, m):
    """The three fish of the great catch."""
    for x in (-0.26, 0, 0.26):
        f = m.inner(x * 0.4, x * 0.55 - 0.04, 0.78, x > 0.1)
        body = g.shape(f(blob([(-0.4, 0.0), (-0.15, 0.12), (0.18, 0.06), (0.3, 0.0), (0.18, -0.07), (-0.15, -0.12)])), "ice")
        g.shape(f(Polygon([(0.26, 0), (0.45, 0.13), (0.41, 0), (0.45, -0.13)])), "sky", fine=True)
        g.brush(f(ellipse(-0.29, 0.02, 0.018)), 0.95, body)
        for k in range(4):
            g.line(f([(-0.12 + 0.09 * k, 0.07), (-0.09 + 0.09 * k, 0), (-0.12 + 0.09 * k, -0.07)]), 0.012 * m.k, 0.6, body)


def crown(g, m):
    q = g.shape(m(Polygon([(-0.32, -0.16), (-0.4, 0.2), (-0.2, 0.02), (0, 0.32), (0.2, 0.02), (0.4, 0.2), (0.32, -0.16)])), "gold")
    g.shape(m(rect(-0.32, -0.27, 0.32, -0.15)), "ruby", cuts=[m([(-0.1, -1), (-0.1, 1)]), m([(0.1, -1), (0.1, 1)])])
    for x, y in ((-0.4, 0.23), (0, 0.36), (0.4, 0.23)):
        g.shape(m(ellipse(x, y, 0.05)), "milk", fine=True)


def tablets(g, m):
    for s in (-1, 1):
        q = g.shape(m(blob([(s * 0.02, -0.32, 1), (s * 0.02, 0.14, 1), (s * 0.1, 0.27), (s * 0.19, 0.3), (s * 0.28, 0.27), (s * 0.36, 0.14, 1), (s * 0.36, -0.32, 1)])), "milk")
        for i, n in enumerate((("I", "II", "III", "IV"), ("V", "VI", "VII", "VIII", "IX", "X"))[s > 0]):
            p = m([(s * 0.19, 0.17 - (0.1 if s < 0 else 0.078) * i - 0.03)])[0]
            g.words(n, p[0], p[1], 0.055 * m.k if s < 0 else 0.045 * m.k)


def flames(g, m):
    dove(g, m.inner(0, 0.12, 0.8), True, True)
    for x in (-0.3, -0.15, 0, 0.15, 0.3):
        y = -0.36 + abs(x) * 0.35
        g.shape(m(blob([(x, y + 0.15, 1), (x + 0.04, y + 0.03), (x, y - 0.04), (x - 0.04, y + 0.03)])), "gold" if x in (0, -0.3, 0.3) else "ruby", fine=True)


def bread(g, m):
    """A basket of loaves and two fish (John 6:9)."""
    for x, y, t in ((-0.2, 0.08, 20), (0.2, 0.08, -20), (0, 0.16, 0), (-0.11, 0.0, 10), (0.12, 0.0, -10)):
        a = m.inner(x, y, 1, turn=t)
        q = g.shape(a(ellipse(0, 0, 0.17, 0.11)), "amber" if y > 0.1 else "gold")
        for k in (-0.07, 0, 0.07):
            g.line(a([(k - 0.02, -0.05), (k + 0.02, 0.05)]), 0.014 * m.k, 0.65, q)
    q = g.shape(m(Polygon([(-0.4, -0.02), (0.4, -0.02), (0.28, -0.3), (-0.28, -0.3)])), "brown", cuts=[m([(-1, -0.16), (1, -0.16)])])
    for i in range(9):
        g.line(m([(-0.36 + 0.09 * i, -0.04), (-0.25 + 0.0625 * i, -0.28)]), 0.012 * m.k, 0.7, q, False, False)
    for f in (False, True):
        c = m.inner(-0.02 if f else 0.02, 0.33 if f else -0.38, 0.62, f)
        body = g.shape(c(blob([(-0.4, 0.0), (-0.15, 0.12), (0.18, 0.06), (0.3, 0.0), (0.18, -0.07), (-0.15, -0.12)])), "ice", fine=True)
        g.shape(c(Polygon([(0.26, 0), (0.45, 0.13), (0.41, 0), (0.45, -0.13)])), "sky", fine=True)
        g.brush(c(ellipse(-0.29, 0.02, 0.018)), 0.95, body)


def tree(g, m):
    """The tree in the garden, with its fruit and the serpent."""
    g.shape(m(limb([(0, -0.44), (0.0, -0.15), (0.0, 0.1)], [0.15, 0.09, 0.08])), "brown")
    for x, y, r in ((-0.22, 0.1, 0.17), (0.22, 0.1, 0.17), (-0.12, 0.27, 0.17), (0.13, 0.27, 0.17), (0, 0.12, 0.16)):
        q = g.shape(m(ellipse(x, y, r)), "leaf" if x <= 0 else "green")
        for k in range(5):
            a = 2 * math.pi * k / 5
            g.brush(m(ellipse(x + r * 0.55 * math.cos(a), y + r * 0.55 * math.sin(a), 0.03, 0.016, math.degrees(a))), 0.55, q)
    for x, y in ((-0.26, 0.06), (0.24, 0.15), (-0.1, 0.32), (0.12, 0.26), (0.0, 0.1)):
        g.shape(m(ellipse(x, y, 0.045)), "ruby", fine=True)
    for i, y in enumerate((-0.33, -0.2, -0.07)):
        g.shape(m(limb([(-0.09, y - 0.035), (0, y), (0.09, y + 0.035)], [0.04, 0.05, 0.04])), "straw", fine=True)
    g.shape(m(blob([(0.07, -0.05), (0.17, 0.0), (0.2, -0.05), (0.12, -0.09)])), "straw", fine=True)


# --- The apostles' own signs

def saltire(g, m):
    for t in (45, -45):
        q = m.inner(0, 0, 1, turn=t)
        g.shape(q(rect(-0.42, -0.065, 0.42, 0.065)), "milk" if t > 0 else "white", cuts=[q([(0, -1), (0, 1)])])


def shell(g, m):
    """The scallop shell of Saint James."""
    for i in range(7):
        a = 90 + (i - 3) * 23
        g.shape(m(affinity.translate(wedge(0, 0, 0.07, 0.62 - 0.018 * abs(i - 3), a - 11.4, a + 11.4, 5), 0, -0.26)), "gold" if i % 2 else "straw")
    g.shape(m(blob([(-0.14, -0.3), (0, -0.2), (0.14, -0.3), (0.08, -0.38), (-0.08, -0.38)])), "gold")


def sword(g, m):
    q = m.inner(0, 0, 1, turn=-32)
    g.shape(q(Polygon([(-0.05, 0.17), (0.05, 0.17), (0.045, -0.36), (0, -0.47), (-0.045, -0.36)])), "ice", cuts=[q([(0, -1), (0, 0.17)])])
    g.shape(q(rect(-0.19, 0.15, 0.19, 0.21)), "gold", fine=True)
    g.shape(q(rect(-0.03, 0.21, 0.03, 0.38)), "ruby", fine=True)
    g.shape(q(ellipse(0, 0.41, 0.05)), "gold", fine=True)


def sword_book(g, m):
    """The sword and the letters of Saint Paul."""
    for s in (-1, 1):
        q = g.shape(m(blob([(0, -0.22, 1), (0, 0.24, 1), (s * 0.2, 0.29), (s * 0.4, 0.24, 1), (s * 0.4, -0.22, 1), (s * 0.2, -0.17)])), "milk")
        for k in range(6):
            g.line(m([(s * 0.06, 0.17 - 0.06 * k), (s * 0.34, 0.18 - 0.06 * k)]), 0.014 * m.k, 0.55, q, False, False)
    sword(g, m)


def spear(g, m):
    """The spear and builder's square of Saint Thomas."""
    q = m.inner(0, 0, 1, turn=-35)
    g.shape(q(rect(-0.022, -0.46, 0.022, 0.24)), "brown", fine=True)
    g.shape(q(Polygon([(0, 0.48), (0.075, 0.3), (0.022, 0.22), (-0.022, 0.22), (-0.075, 0.3)])), "ice")
    g.shape(m(Polygon([(-0.32, -0.3), (0.3, -0.3), (0.3, -0.2), (-0.21, -0.2), (-0.21, 0.32), (-0.32, 0.32)])), "gold", cuts=[m([(-0.32, -0.3), (-0.21, -0.2)])])


def saw(g, m):
    """The saw and book of Saint Simon."""
    q = m.inner(0, 0, 1, turn=-38)
    g.shape(m(rect(-0.26, -0.27, 0.26, 0.3)), "wine")
    g.shape(m(rect(-0.26, -0.27, 0.26, 0.3)).difference(m(rect(-0.21, -0.22, 0.21, 0.25))), "gold", fine=True)
    teeth = [(0.05 + (0.035 if k % 2 else 0), -0.4 + k * 0.05) for k in range(13)]
    g.shape(q(Polygon([(-0.05, -0.4), *teeth, (0.05, 0.24), (-0.05, 0.24)])), "ice")
    g.shape(q(limb([(0, 0.23), (0, 0.42)], [0.09, 0.07])), "amber", fine=True)


def purse(g, m):
    """The money bag and pen of Saint Matthew, who collected taxes."""
    q = g.shape(m(blob([(-0.1, 0.12), (-0.3, -0.1), (-0.28, -0.34), (0, -0.4), (0.28, -0.34), (0.3, -0.1), (0.1, 0.12)])), "amber")
    g.shape(m(blob([(-0.1, 0.17), (-0.2, 0.36), (0, 0.29), (0.2, 0.36), (0.1, 0.17)])), "amber")
    g.shape(m(rect(-0.13, 0.1, 0.13, 0.18)), "ruby", fine=True)
    for x, y in ((-0.12, -0.12), (0.05, -0.07), (0.13, -0.2), (-0.03, -0.25)):
        g.brush(m(ring(x, y, 0.06, 0.016)), 0.8, q)


SIGNS = {"cross": cross, "tall_cross": tall_cross, "chi_rho": chi_rho, "ihs": ihs, "alpha_omega": alpha_omega, "lamb": lamb, "dove": dove, "pelican": pelican, "keys": keys, "chalice": chalice, "thorns": thorns, "lily": lily,
    "anchor": anchor_cross, "bush": burning_bush, "star": star_of_bethlehem, "crowns": three_crowns, "fish": fishes, "loaves": bread, "tree": tree, "saltire": saltire, "shell": shell, "sword_book": sword_book, "spear": spear, "saw": saw, "purse": purse, "crown": crown, "tablets": tablets, "flames": flames}


# --- Small marks in brown paint and yellow stain, for quarries and borders: f(g, at, on)

def small_cross(g, at, on=None): g.brush(at(patty(0.36, 0.05, 0.14)), 0.8, on)


def small_fleur(g, at, on=None):
    g.brush(at(blob([(0, 0.44, 1), (0.1, 0.2), (0.05, -0.08), (-0.05, -0.08), (-0.1, 0.2)])), 0.75, on)
    for s in (-1, 1):
        g.brush(at(limb([(s * 0.05, -0.06), (s * 0.18, 0.12), (s * 0.3, 0.16), (s * 0.33, 0.02)], [0.05, 0.1, 0.08, 0.03])), 0.75, on)
        g.brush(at(limb([(s * 0.03, -0.12), (s * 0.14, -0.26), (s * 0.24, -0.26)], [0.05, 0.07, 0.03])), 0.75, on)
    g.brush(at(rect(-0.2, -0.13, 0.2, -0.07)), 0.85, on)
    g.brush(at(blob([(0.05, -0.12), (0, -0.4, 1), (-0.05, -0.12)])), 0.75, on)


def small_star(g, at, on=None): g.brush(at(star(0, 0, 0.36, 8, 0.4)), 0.75, on)
def small_fish(g, at, on=None): # The ichthys
    for s in (-1, 1):
        g.line(at([(-0.42, 0), (-0.12, s * 0.2), (0.2, s * 0.06), (0.42, -s * 0.18)]), 0.055 * at.k, 0.85, on, False)
def small_grapes(g, at, on=None):
    for i, n in enumerate((4, 3, 2, 1)):
        for k in range(n):
            g.brush(at(ellipse((k - (n - 1) / 2) * 0.16, 0.12 - 0.14 * i, 0.075)), 0.7, on)
    g.line(at([(0, 0.16), (0.04, 0.36), (0.16, 0.4)]), 0.04 * at.k, 0.8, on)
    g.brush(at(ellipse(-0.18, 0.3, 0.16, 0.08, 30)), 0.65, on)
def small_wheat(g, at, on=None):
    g.line(at([(0, -0.46), (0, 0.3)]), 0.035 * at.k, 0.8, on, True, False)
    for i in range(4):
        for s in (-1, 1):
            g.brush(at(ellipse(s * 0.09, -0.02 + 0.11 * i, 0.045, 0.09, -s * 32)), 0.72, on)
    g.brush(at(ellipse(0, 0.42, 0.045, 0.09)), 0.72, on)
def small_dove(g, at, on=None):
    g.brush(at(blob([(-0.44, 0.1, 1), (-0.3, 0.13), (-0.2, 0.06), (0.0, 0.02), (0.2, -0.05), (0.42, 0.0, 1), (0.26, -0.16), (0.0, -0.2), (-0.22, -0.1), (-0.32, 0.02)])), 0.72, on)
    g.brush(at(blob([(-0.08, -0.02), (0.02, 0.24), (0.24, 0.4, 1), (0.2, 0.14), (0.12, -0.04)])), 0.72, on)
def small_quatrefoil(g, at, on=None):
    for k in range(4):
        a = math.radians(45 + 90 * k)
        g.brush(at(ring(0.17 * math.cos(a), 0.17 * math.sin(a), 0.17, 0.05)), 0.8, on)
    g.brush(at(ellipse(0, 0, 0.08)), 0.8, on)


MARKS = (small_cross, small_fleur, small_star, small_grapes, small_wheat, small_dove, small_quatrefoil, small_fish)


if __name__ == "__main__": # A sheet of all of them, to look at.
    import sys
    n = len(SIGNS)
    g = Glass(5 * 0.5, 5 * 0.5, 420, lead=0.0065)
    for i, (name, f) in enumerate(SIGNS.items()):
        x, y = 0.25 + i % 5 * 0.5, 2.25 - i // 5 * 0.5
        disc = g.shape(ellipse(x, y, 0.22), ("deep", "ruby", "blue", "green")[i % 4], 0.09)
        whole, g.clip = g.clip, disc
        f(g, At(x, y, 0.41))
        g.clip = whole
    for i, f in enumerate(MARKS):
        q = g.shape(rect(0.05 + i * 0.3, 0.1, 0.32 + i * 0.3, 0.37), "milk")
        f(g, At(0.185 + i * 0.3, 0.235, 0.2), q)
    g.finish().save(sys.argv[1])
