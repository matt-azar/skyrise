"""The private salon, with its table for thirteen, and the winter garden behind it."""
from kit import *
from shell import chair, dado

CANE, GREEN_IRON = "subway_rattan", "#1f4a48 r0.45 m0.45"
TOP = 0.765 # The table's cloth.


def up(parts, dy):
    """The same parts, higher."""
    return [{**q, "at": [q["at"][0], rn(q["at"][1] + dy), q["at"][2]]} for q in parts]


def raised(plan, h, x, foot, z, mat):
    """A plan outline in x and z, drawn upward."""
    low, top = min(p[1] for p in plan), max(p[1] for p in plan)
    deep, wide = top - low, 2 * max(abs(p[0]) for p in plan)
    return b(wide, deep, h, x, foot + (h - deep) / 2, z + (low + top) / 2, mat, turn=[90, 0, 0], shape="prism", points=[[rn(p[0]), rn(p[1] - low)] for p in plan])


def ripple(x0, x1, z, n, deep):
    """A row of folds, for cloth that hangs."""
    return [[x0 + (x1 - x0) * i / (n * 4), z + deep * math.sin(i * math.pi / 2)] for i in range(n * 4 + 1)]


# --- The salon


def long_table():
    """The table for thirteen, 4.2 by 1.2, with everything that is laid on it."""
    w, d = 4.2, 1.2
    a, c = w / 2 - 0.02, d / 2 - 0.02
    # The cloth falls in soft folds all the way round.
    edge = ripple(-a + 0.05, a - 0.05, c, 22, 0.011) + [[x, z] for z, x in ripple(c - 0.05, -c + 0.05, a, 6, 0.011)] + [[-x, -z] for x, z in ripple(-a + 0.05, a - 0.05, c, 22, 0.011)] + [[-x, -z] for z, x in ripple(c - 0.05, -c + 0.05, a, 6, 0.011)]
    parts = [raised(edge, 0.7, 0, 0.035, 0, LINEN), b(w, 0.035, d, 0, 0.73, 0, LINEN, r=0.015), hit(w - 0.24, 0.76, d - 0.24, 0, 0, 0)]
    parts += [b(3.4, 0.003, 0.3, 0, 0.7645, 0, VELVET_), b(3.4, 0.0035, 0.012, 0, 0.7645, 0.15, GILT), b(3.4, 0.0035, 0.012, 0, 0.7645, -0.15, GILT)]

    def lay(x, z, facing, full=True):
        """One place, whose guest looks toward -facing: 0 sits to the south, 180 north, 90 west, -90 east."""
        turn = {0: lambda p, q: (p, q), 180: lambda p, q: (-p, -q), 90: lambda p, q: (-q, p), -90: lambda p, q: (q, -p)}[facing]
        out = []
        def at(p, q):
            dx, dz = turn(p, q)
            return x + dx, z + dz
        def bar(bw, h, bd, p, q, y, mat):
            px, pz = at(p, q)
            return b(bw if facing in (0, 180) else bd, h, bd if facing in (0, 180) else bw, px, y, pz, mat)
        px, pz = at(0, -0.24)
        out.append(lathe([[0, 0], [0.1, 0], [0.152, 0.008], [0.155, 0.011], [0.1, 0.006], [0, 0.005]], px, TOP, pz, GILT, sides=22))
        if full:
            out.append(lathe([[0, 0], [0.075, 0], [0.122, 0.014], [0.124, 0.017], [0.078, 0.008], [0, 0.007]], px, TOP + 0.007, pz, CHINA, sides=22))
            out.append(lathe([[0.112, 0.0132], [0.121, 0.0168]], px, TOP + 0.0072, pz, "#1f6468 r0.35", sides=22))
            out.append(lathe([[0, 0], [0.046, 0], [0.05, 0.03], [0.034, 0.085], [0.006, 0.135], [0, 0.136]], px, TOP + 0.014, pz, "#f6f1e6 r0.85", sides=7)) # A napkin, folded like a bud.
            out.append(lathe([[0.05, 0.026], [0.053, 0.032], [0.049, 0.038]], px, TOP + 0.014, pz, GILT, sides=10))
        for i, (p, long, wide_) in enumerate(((-0.185, 0.19, 0.022), (-0.215, 0.17, 0.02))): # Forks: a handle and a head.
            out += [bar(0.007, 0.004, long * 0.66, p, -0.2, TOP, SILVER), bar(wide_, 0.004, long * 0.34, p, -0.2 - long * 0.48, TOP + 0.001, SILVER)]
        for p, long, wide_ in ((0.185, 0.21, 0.015), (0.212, 0.19, 0.013)): # Knives.
            out += [bar(0.01, 0.006, long * 0.42, p, -0.15, TOP, SILVER), bar(wide_, 0.003, long * 0.58, p + 0.002, -0.15 - long * 0.5, TOP + 0.001, SILVER)]
        for p, q, h, r in ((0.13, -0.41, 0.17, 0.036), (0.21, -0.375, 0.14, 0.031)):
            px, pz = at(p, q)
            out.append(lathe([[0, 0], [r * 0.85, 0], [r * 0.86, 0.002], [0.005, 0.008], [0.0035, h * 0.45], [r * 0.6, h * 0.53], [r, h * 0.7], [r * 0.9, h], [r * 0.87, h], [r * 0.95, h * 0.7], [0, h * 0.5]], px, TOP, pz, GLASS, sides=14))
        return out

    for i in range(6):
        x = (i - 2.5) * 0.66
        parts += lay(x, 0.6, 0) + lay(x, -0.6, 180)
    parts += lay(-2.1, 0, 90, False) + lay(2.1, 0, -90, False)
    # The knives crossed on purpose, and the salt within reach of an elbow.
    parts += [b(0.012, 0.004, 0.2, 0.66, TOP + 0.004, 0.02, SILVER, turn=[0, 40, 0]), b(0.012, 0.004, 0.2, 0.66, TOP + 0.007, 0.02, SILVER, turn=[0, -40, 0])]
    for x in (-0.62, 0.38):
        parts += [lathe([[0, 0], [0.024, 0], [0.012, 0.012], [0.03, 0.03], [0.028, 0.033], [0.02, 0.024], [0, 0.022]], x, TOP, 0.05, SILVER, sides=14), lathe([[0, 0.023], [0.022, 0.026], [0.006, 0.036], [0, 0.036]], x, TOP, 0.05, "#fbfaf5 r0.9", sides=12)]
    return prop(parts, merge=True, lods=True, script="restaurant/salon/table")


def candelabrum():
    parts = [lathe([[0, 0], [0.085, 0], [0.09, 0.008], [0.06, 0.022], [0.022, 0.04], [0.013, 0.09], [0.02, 0.13], [0.011, 0.17], [0.012, 0.3], [0.024, 0.34], [0.012, 0.37], [0.012, 0.43], [0.027, 0.455], [0.024, 0.462], [0, 0.462]], 0, 0, 0, GILT, sides=18)]
    for k in range(4):
        cx, cz = math.cos(math.pi / 2 * k), math.sin(math.pi / 2 * k)
        parts += [tube(bend([0.01 * cx, 0.16, 0.01 * cz], [0.09 * cx, 0.13, 0.09 * cz], [0.18 * cx, 0.2, 0.18 * cz], [0.19 * cx, 0.3, 0.19 * cz], [0.2 * cx, 0.365, 0.2 * cz], steps=5), 0.0065, GILT, sides=7),
                  tube(bend([0.1 * cx, 0.14, 0.1 * cz], [0.12 * cx, 0.22, 0.12 * cz], [0.08 * cx, 0.27, 0.08 * cz], [0.07 * cx, 0.23, 0.07 * cz], steps=4), 0.0035, GILT, sides=5),
                  lathe([[0, 0], [0.012, 0.0], [0.014, 0.01], [0.03, 0.02], [0.027, 0.023], [0, 0.022]], 0.2 * cx, 0.36, 0.2 * cz, GILT, sides=14),
                  cyl(0.02, 0.138, 0.2 * cx, 0.38, 0.2 * cz, "#f3ead2 r0.5 g0.12")]
    parts += [cyl(0.02, 0.14, 0, 0.46, 0, "#f3ead2 r0.5 g0.12")]
    return prop(parts, merge=True, lods=True, script="restaurant/salon/candelabrum")


def epergne():
    """Fruit in a gilt lily."""
    parts = [lathe([[0, 0], [0.08, 0], [0.085, 0.01], [0.03, 0.03], [0.018, 0.07], [0.03, 0.1], [0.11, 0.13], [0.17, 0.165], [0.168, 0.172], [0.1, 0.14], [0, 0.125]], 0, 0, 0, GILT, sides=20)]
    for k in range(5):
        t = math.tau * k / 5
        parts.append(sph(0.075, 0.07, 0.075, 0.075 * math.cos(t), 0.14, 0.075 * math.sin(t), ("#c9673a r0.5", "#a83a34 r0.35", "#c98a3e r0.5", "#7d8f3c r0.4", "#a83a34 r0.35")[k], sides=12))
    parts.append(sph(0.08, 0.075, 0.08, 0, 0.19, 0, "#c9673a r0.5", sides=12))
    for k in range(26): # Grapes that hang over the edge.
        t, low = 0.6 + (k * 2.4) % 1.0 * 0.35, k / 26
        parts.append(sph(0.021, 0.022, 0.021, (0.12 + 0.05 * math.sin(k * 1.7)) * math.cos(t) + 0.02 * math.sin(k * 2.1), 0.2 - 0.15 * low, (0.13 + 0.05 * math.sin(k * 1.7)) * math.sin(t) + 0.02 * math.cos(k * 3.1), "#3a2348 r0.3", sides=7))
    return prop(parts, merge=True, lods=True)


def mirror():
    w, h, foot = 1.5, 1.5, 0.95
    parts = up(frame(w, h, WOOD, thick=0.05), foot) + [b(w + 0.06, h + 0.06, 0.03, 0, foot - 0.03, 0.02, WOOD), b(w, h, 0.012, 0, foot, 0.042, MIRROR), b(w + 0.06, 0.03, 0.05, 0, foot - 0.02, 0.04, GILT, r=0.01), b(w + 0.06, 0.03, 0.05, 0, foot + h - 0.01, 0.04, GILT, r=0.01)]
    parts += [b(1.3, 0.035, 0.27, 0, 0.84, 0.155, "marble_green", r=0.012), b(1.2, 0.05, 0.2, 0, 0.79, 0.12, WOOD_, r=0.015), hit(1.3, 0.875, 0.26, 0, 0, 0.15)]
    for i in (-1, 1):
        parts += [tube(bend([i * 0.52, 0.8, 0.22], [i * 0.56, 0.62, 0.24], [i * 0.42, 0.4, 0.14], [i * 0.5, 0.18, 0.1], [i * 0.58, 0.02, 0.18]), 0.022, WOOD_, sides=8),
                  tube(bend([i * 0.5, 0.78, 0.2], [i * 0.3, 0.7, 0.18], [i * 0.12, 0.77, 0.2], [0, 0.72, 0.21]), 0.012, GILT, sides=6)]
    # The dish the ring lies in, and two scent bottles.
    parts += [lathe([[0, 0], [0.03, 0], [0.055, 0.014], [0.057, 0.018], [0.03, 0.006], [0, 0.005]], 0.38, 0.875, 0.13, CHINA, sides=18), lathe([[0.052, 0.0145], [0.0575, 0.0178], [0.055, 0.019]], 0.38, 0.875, 0.13, "#1f6468 r0.35", sides=18),
              lathe([[0, 0], [0.03, 0], [0.036, 0.03], [0.02, 0.07], [0.008, 0.08], [0.008, 0.095], [0.016, 0.105], [0.008, 0.125], [0, 0.127]], -0.42, 0.875, 0.12, "#5f9f9c r0.05 a0.6", sides=14), lathe([[0, 0], [0.024, 0], [0.028, 0.02], [0.012, 0.05], [0.007, 0.056], [0.013, 0.07], [0, 0.082]], -0.34, 0.875, 0.16, "#8a5a7a r0.05 a0.6", sides=14)]
    return prop(parts, merge=True, script="restaurant/salon/mirror")


def drapes(w, h=3.3):
    """Peacock velvet on a gilt rod, held back over an opening w wide, under a valance."""
    parts = [tube([[-w / 2 - 0.34, h, 0.09], [w / 2 + 0.34, h, 0.09]], 0.016, GILT, sides=8)]
    for i in (-1, 1):
        parts.append(sph(0.07, 0.07, 0.07, i * (w / 2 + 0.36), h - 0.035, 0.09, GILT, sides=12))
        x0, x1 = -0.15, 0.17
        plan = ripple(x0, x1, 0.045, 5, 0.026) + [[x1, 0.0], [x0, 0.0]]
        parts.append(raised(plan, h - 0.05, i * (w / 2 + 0.16), 0.02, 0.05, VELVET))
        parts += [b(0.36, 0.05, 0.13, i * (w / 2 + 0.17), 1.05, 0.08, GILT, r=0.02), lathe([[0.004, 0], [0.026, 0.006], [0.02, 0.1], [0.012, 0.12], [0.018, 0.14], [0, 0.15]], i * (w / 2 + 0.02), 0.9, 0.16, GILT, sides=10)]
    # The valance hangs in three swags with a fringe.
    full, swags = w / 2 + 0.33, []
    for k in range(37):
        x = -full + 2 * full * k / 36
        swags.append([x, 0.2 - 0.15 * abs(math.sin(k / 36 * math.pi * 3)) ** 0.7])
    pts = [[-full, 0.42]] + swags + [[full, 0.42]]
    parts.append(prism(pts, 0.03, 0, h - 0.4, 0.13, VELVET))
    parts.append(tube([[x, y - 0.004, 0] for x, y in swags], 0.012, GILT, 0, h - 0.4, 0.14, sides=6))
    return prop(parts, merge=True)


def harp_table():
    parts = [b(1.16, 0.03, 0.46, 0, 0.785, 0, WOOD_, r=0.014), b(0.98, 0.006, 0.34, 0, 0.814, -0.01, VELVET_, r=0.002), b(1.06, 0.07, 0.38, 0, 0.715, 0, WOOD_, r=0.02), hit(1.16, 0.81, 0.46, 0, 0, 0)]
    for i in (-1, 1):
        for j in (-1, 1):
            parts.append(tube(bend([i * 0.47, 0.75, j * 0.15], [i * 0.52, 0.55, j * 0.18], [i * 0.41, 0.28, j * 0.12], [i * 0.5, 0.01, j * 0.19]), 0.018, WOOD_, sides=7))
        parts.append(tube(bend([i * 0.44, 0.7, 0.2], [i * 0.28, 0.63, 0.2], [i * 0.1, 0.7, 0.2], [0, 0.66, 0.2]), 0.009, GILT, sides=6))
    parts.append(tube(bend([-0.43, 0.3, 0], [-0.2, 0.22, 0.05], [0.2, 0.22, -0.05], [0.43, 0.3, 0]), 0.012, WOOD_, sides=6))
    return prop(parts, merge=True, script="restaurant/salon/harp")


def sideboard():
    w = 1.3
    parts = [b(w + 0.06, 0.035, 0.45, 0, 0.845, 0, "marble_green", r=0.012), b(w, 0.19, 0.4, 0, 0.655, 0, WOOD_, r=0.012), b(w, 0.03, 0.38, 0, 0.2, 0, WOOD_, r=0.01), hit(w, 0.86, 0.42, 0, 0, 0)]
    for i in (-1, 1):
        for j in (-1, 1):
            parts.append(tube(bend([i * (w / 2 - 0.05), 0.68, j * 0.15], [i * (w / 2 - 0.01), 0.45, j * 0.18], [i * (w / 2 - 0.07), 0.22, j * 0.14], [i * (w / 2 - 0.02), 0.01, j * 0.18]), 0.024, WOOD_, sides=8))
        parts.append(tube(bend([i * (w / 2 - 0.06), 0.64, 0.19], [i * 0.4, 0.5, 0.19], [i * 0.2, 0.62, 0.19], [0, 0.58, 0.19]), 0.011, GILT, sides=6))
    for k in range(5): # Plates kept warm for guests who never came.
        parts.append(lathe([[0, 0], [0.075, 0], [0.12, 0.012], [0.12, 0.015], [0, 0.01]], -0.35, 0.23 + 0.013 * k, 0, CHINA, sides=20))
    parts += [lathe([[0, 0], [0.09, 0], [0.13, 0.03], [0.14, 0.1], [0.1, 0.16], [0.02, 0.19], [0.03, 0.21], [0, 0.23]], 0.3, 0.23, 0, SILVER, sides=22)]
    return prop(parts, merge=True, script="restaurant/salon/sideboard")


def lustre():
    """A ring of opal lilies over the table."""
    parts = [tube([[0, 0.75, 0], [0, 1.35, 0]], 0.01, GILT, sides=8), lathe([[0, 0], [0.05, 0.01], [0.07, 0.04], [0, 0.05]], 0, 1.31, 0, GILT, sides=14), lathe([[0.002, 0], [0.03, 0.03], [0.05, 0.1], [0.022, 0.2], [0.03, 0.3], [0.015, 0.5], [0.024, 0.7], [0, 0.78]], 0, 0.0, 0, GILT, sides=14),
             tube([[0.42 * math.cos(math.tau * k / 24), 0.4, 0.42 * math.sin(math.tau * k / 24)] for k in range(25)], 0.01, GILT, sides=6)]
    for k in range(8):
        c, s_ = math.cos(math.tau * k / 8), math.sin(math.tau * k / 8)
        r = 0.62 if k % 2 else 0.5
        y = 0.12 if k % 2 else 0.24
        parts += [tube(bend([0.02 * c, 0.62, 0.02 * s_], [0.24 * c, 0.58, 0.24 * s_], [0.42 * c, 0.4, 0.42 * s_], [r * c, 0.42, r * s_], [r * c, y + 0.13, r * s_], steps=5), 0.008, GILT, sides=6),
                  lathe([[0.062, 0.0], [0.034, 0.05], [0.036, 0.085], [0.02, 0.13], [0, 0.135]], r * c, y, r * s_, OPAL, sides=12), lathe([[0, 0.02], [0.03, 0.05]], r * c, y, r * s_, OPAL, sides=10)]
    return prop(parts, merge=True, lods=True)


def cat_corner():
    """The drum the fourteenth guest waits on."""
    return prop([lathe([[0, 0], [0.19, 0], [0.195, 0.015], [0.175, 0.03], [0.17, 0.125], [0.19, 0.14], [0.19, 0.158], [0, 0.16]], 0, 0, 0, WOOD_, sides=24), lathe([[0, 0], [0.165, 0], [0.165, 0.002], [0, 0.002]], 0, 0.159, 0, VELVET_, sides=24), hit(0.34, 0.16, 0.34, 0, 0, 0)], merge=True, script="restaurant/salon/cat")


def fourteenth():
    q = chair()
    # Two cushions, for somebody short.
    q["boxes"] = q["boxes"] + [b(0.4, 0.045, 0.38, 0, 0.455, 0.0, "#4b2440 r0.85", r=0.02)]
    q["script"] = "res://game/props/restaurant/salon/fourteenth.gd"
    return q


def slot():
    f = [b(0.32, 0.26, 0.012, 0, 1.43, 0.0, WOOD_), b(0.19, 0.055, 0.006, 0, 1.5325, 0.0035, "#0a0908 r0.9")]
    for i in (-1, 1):
        f += [b(0.02, 0.28, 0.03, i * 0.15, 1.42, 0.008, GILT, r=0.006), b(0.3, 0.02, 0.03, 0, 1.55 + i * 0.12, 0.008, GILT, r=0.006)]
    return prop(f, merge=True, script="restaurant/salon/slot")


def bell():
    return prop([lathe([[0, 0], [0.05, 0.004], [0.055, 0.014], [0.02, 0.03], [0, 0.03]], 0, 2.4, 0.015, GILT, sides=16, turn=[90, 0, 0]),
        lathe([[0, 0], [0.045, 0], [0.05, 0.01], [0.03, 0.018], [0, 0.018]], 0.24, 1.4, 0.01, GILT, sides=16, turn=[90, 0, 0]), tube(bend([0.24, 1.42, 0.0], [0.24, 1.42, 0.05], [0.24, 1.44, 0.09]), 0.012, GILT, sides=8),
        lathe([[0.012, 0], [0.018, 0.02], [0.04, 0.045], [0.038, 0.047], [0.014, 0.022], [0, 0.01]], 0.24, 1.43, 0.1, GILT, sides=16, turn=[70, 0, 0])], merge=True, script="restaurant/salon/bell")


# --- The winter garden


def tiles(w, h=0.92):
    """Glazed tile for the foot of a garden wall, with a lily every meter."""
    parts = [b(w, h, 0.02, 0, 0, 0, "#2b6a66 r0.18"), b(w, 0.04, 0.035, 0, h, 0.006, "#efe6cf r0.2", r=0.008), b(w, 0.12, 0.03, 0, 0, 0.005, "#1b4346 r0.2", r=0.006), b(w, 0.018, 0.026, 0, h - 0.1, 0.0, "#efe6cf r0.2")]
    n = max(round(w), 1)
    for k in range(n):
        x = (k + 0.5) / n * w - w / 2
        parts.append(tube(bend([x - 0.02, 0.13, 0.012], [x + 0.03, 0.28, 0.012], [x - 0.02, 0.44, 0.012], [x, 0.56, 0.012], steps=4), 0.007, "#8fa65a r0.2", sides=5))
        for i in (-1, 1):
            parts.append(tube(bend([x, 0.2, 0.012], [x + i * 0.12, 0.26, 0.012], [x + i * 0.16, 0.42, 0.012], [x + i * 0.1, 0.5, 0.012], steps=4), 0.006, "#8fa65a r0.2", sides=5))
        for i in range(-2, 3):
            parts.append(b(0.03, 0.12, 0.012, x + i * 0.022, 0.55 - 0.008 * abs(i), 0.012, "#efe6cf r0.2" if i % 2 else "#d8a8a0 r0.2", r=0.005, turn=[0, 0, -20 * i]))
    return prop(parts, merge=True)


def canopy():
    """Iron ribs that rise from the walls to a round skylight of colored glass. It hangs from y = 0 at the floor."""
    parts, R_, y = [], 1.75, 3.6
    ring = lambda r, yy, t, mat: tube([[r * math.cos(math.tau * k / 40), yy, r * math.sin(math.tau * k / 40)] for k in range(41)], t, mat, sides=6)
    parts += [ring(R_, y - 0.03, 0.035, GREEN_IRON), ring(R_ * 0.62, y - 0.005, 0.02, GREEN_IRON), ring(0.32, y - 0.02, 0.025, GILT), cyl(2 * R_ - 0.02, 0.02, 0, y + 0.04, 0, GLASS_ROOF)]
    ends = [(-3.86, 0, 3.4), (3.82, 0, 3.42), (0, -3.86, 2.75), (0, 3.82, 3.42)] + [(i * 3.8, j * 3.8, 2.55) for i in (-1, 1) for j in (-1, 1)]
    ends += [(i * 3.86, j * 1.95, 3.3 if i > 0 else 2.6) for i in (-1, 1) for j in (-1, 1)] + [(i * 1.2, j * 3.84, 3.42 if j > 0 else 2.6) for i in (-1, 1) for j in (-1, 1)]
    for ex, ez, ey in ends:
        d = math.hypot(ex, ez)
        c, s_ = ex / d, ez / d
        parts.append(tube(bend([ex, ey, ez], [ex * 0.96, (ey + y) / 2 + 0.12, ez * 0.96], [c * (R_ + (d - R_) * 0.45), y - 0.02, s_ * (R_ + (d - R_) * 0.45)], [c * R_, y - 0.02, s_ * R_]), 0.026, GREEN_IRON, sides=7))
        parts.append(tube([[c * R_, y - 0.01, s_ * R_], [c * 0.32, y - 0.01, s_ * 0.32]], 0.013, GREEN_IRON, sides=5))
        # A tendril that leaves the rib and curls.
        m = R_ + (d - R_) * 0.62
        parts.append(tube(bend([c * m, y - 0.07, s_ * m], [c * (m - 0.35), y - 0.2, s_ * (m - 0.35)], [c * (m - 0.5), y - 0.34, s_ * (m - 0.5)], [c * (m - 0.38), y - 0.4, s_ * (m - 0.38)], [c * (m - 0.32), y - 0.32, s_ * (m - 0.32)], steps=4), 0.009, GILT, sides=5))
    parts.append(lathe([[0, 0], [0.02, 0.02], [0.05, 0.1], [0.14, 0.17], [0.16, 0.2], [0, 0.2]], 0, y - 0.2, 0, GILT, sides=16))
    return prop(parts, merge=True)


def bud():
    """A hanging lamp like a bud about to open. The origin is its foot."""
    parts = [tube([[0, 0.3, 0], [0, 1.1, 0]], 0.007, GILT, sides=6), lathe([[0, 0], [0.012, 0.0], [0.045, 0.035], [0.075, 0.1], [0.07, 0.16], [0.03, 0.23], [0, 0.25]], 0, 0, 0, OPAL, sides=16)]
    for k in range(6):
        t = math.tau * k / 6
        c, s_ = math.cos(t), math.sin(t)
        parts.append(tube(bend([0.012 * c, 0.3, 0.012 * s_], [0.06 * c, 0.24, 0.06 * s_], [0.088 * c, 0.15, 0.088 * s_], [0.092 * c, 0.07, 0.092 * s_], [0.115 * c, 0.03, 0.115 * s_], steps=4), 0.005, GILT, sides=5))
    return prop(parts, merge=True, lods=True)


def basin():
    parts = [lathe([[0, 0], [1.16, 0], [1.18, 0.05], [1.12, 0.1], [1.1, 0.36], [1.16, 0.42], [1.18, 0.47], [1.14, 0.5], [1.02, 0.5], [1.0, 0.47], [1.0, 0.12], [0, 0.1]], 0, 0, 0, MOSAIC, sides=44), cyl(1.99, 0.01, 0, 0.115, 0, "#174a4c r0.4")]
    for y, r in ((0.12, 1.122), (0.34, 1.108), (0.5, 1.09)):
        parts.append(tube([[r * math.cos(math.tau * k / 44), y, r * math.sin(math.tau * k / 44)] for k in range(45)], 0.014, "#1f6468 r0.2", sides=6))
    for k in range(16):
        t = math.tau * k / 16
        parts.append(sph(0.05, 0.13, 0.05, 1.105 * math.cos(t), 0.165, 1.105 * math.sin(t), "#c79a4e r0.3" if k % 2 else "#1f6468 r0.2", sides=10))
    parts += [lathe([[0, 0], [0.16, 0], [0.17, 0.03], [0.07, 0.1], [0.045, 0.2], [0.06, 0.34], [0.035, 0.45], [0.032, 0.7], [0.05, 0.76], [0.11, 0.83], [0.17, 0.9], [0.165, 0.905], [0.08, 0.86], [0, 0.85]], 0, 0.11, 0, BRONZE, sides=20)]
    for k in range(6): # Leaves climb the stem and open under the cup.
        t = math.tau * k / 6
        c, s_ = math.cos(t), math.sin(t)
        parts.append(tube(bend([0.1 * c, 0.2, 0.1 * s_], [0.06 * c, 0.45, 0.06 * s_], [0.07 * c, 0.75, 0.07 * s_], [0.2 * c, 0.88, 0.2 * s_], [0.24 * c, 0.8, 0.24 * s_], steps=4), 0.011, BRONZE, sides=6))
    parts += [hit(2.3, 0.5, 0.95, 0, 0, 0), hit(0.95, 0.5, 2.3, 0, 0, 0), hit(1.72, 0.5, 1.72, 0, 0, 0), hit(0.2, 1.0, 0.2, 0, 0, 0)]
    return prop(parts, merge=True, script="restaurant/salon/fountain")


def wicker_chair():
    parts = [b(0.56, 0.06, 0.52, 0, 0.36, 0, CANE, r=0.025), b(0.5, 0.07, 0.46, 0, 0.41, 0.01, VELVET_, r=0.032), hit(0.56, 0.46, 0.54, 0, 0, 0), hit(0.58, 0.45, 0.08, 0, 0.44, -0.27)]
    for i in range(6): # The back wraps round into the arms.
        y, out = 0.48 + i * 0.075, 0.012 * i
        front = 0.24 - 0.045 * i if i < 5 else -0.02
        parts.append(tube(bend([-0.3, min(y, 0.7) - 0.03, front], [-0.32, y, -0.05], [-0.2, y + 0.01 * i, -0.27 - out], [0, y + 0.018 * i, -0.31 - out], [0.2, y + 0.01 * i, -0.27 - out], [0.32, y, -0.05], [0.3, min(y, 0.7) - 0.03, front], steps=4), 0.0095 if i < 5 else 0.022, CANE, sides=6))
    for k in range(11):
        t = math.pi * (0.08 + 0.84 * k / 10)
        c, s_ = math.cos(t), math.sin(t)
        parts.append(tube([[0.29 * c, 0.4, -0.24 * s_ - 0.02], [0.32 * c, 0.82 + 0.1 * s_, -0.33 * s_ + 0.0]], 0.0065, CANE, sides=5))
    for i in (-1, 1):
        for j in (-1, 1):
            parts.append(tube(bend([i * 0.24, 0.38, j * 0.21], [i * 0.25, 0.2, j * 0.22], [i * 0.27, 0.0, j * 0.24], steps=4), 0.02, CANE, sides=7))
        parts.append(tube(bend([i * 0.25, 0.1, -0.2], [i * 0.26, 0.3, 0], [i * 0.25, 0.1, 0.2], steps=4), 0.009, CANE, sides=5))
    return prop(parts, merge=True, lods=True, seats=[{"at": [0, 0.48, 0.02], "size": [0.56, 0.95, 0.56]}])


def wicker_table():
    parts = [lathe([[0, 0], [0.33, 0], [0.345, 0.012], [0.33, 0.025], [0, 0.025]], 0, 0.7, 0, "marble_green", sides=28), lathe([[0.3, 0], [0.335, 0.03], [0.33, 0.045], [0, 0.045]], 0, 0.655, 0, CANE, sides=24), hit(0.55, 0.72, 0.55, 0, 0, 0)]
    for k in range(4):
        t = math.tau * k / 4 + math.pi / 4
        c, s_ = math.cos(t), math.sin(t)
        parts.append(tube(bend([0.26 * c, 0.68, 0.26 * s_], [0.2 * c, 0.5, 0.2 * s_], [0.08 * c, 0.34, 0.08 * s_], [0.2 * c, 0.14, 0.2 * s_], [0.27 * c, 0.01, 0.27 * s_]), 0.016, CANE, sides=7))
    parts.append(tube([[0.13 * math.cos(math.tau * k / 20), 0.3, 0.13 * math.sin(math.tau * k / 20)] for k in range(21)], 0.012, CANE, sides=6))
    return prop(parts, merge=True, lods=True)


def coffee_table():
    w, h = 1.25, 0.86
    parts = [b(w, 0.03, 0.46, 0, h - 0.03, 0, "marble_green", r=0.012), b(w - 0.08, 0.06, 0.4, 0, h - 0.09, 0, WOOD_, r=0.02), b(w - 0.2, 0.02, 0.32, 0, 0.22, 0, WOOD_, r=0.008), hit(w, h, 0.46, 0, 0, 0)]
    for i in (-1, 1):
        for j in (-1, 1):
            parts.append(tube(bend([i * (w / 2 - 0.1), h - 0.07, j * 0.15], [i * (w / 2 - 0.05), h * 0.7, j * 0.18], [i * (w / 2 - 0.15), h * 0.35, j * 0.13], [i * (w / 2 - 0.06), 0.01, j * 0.19]), 0.02, WOOD_, sides=7))
        parts.append(tube(bend([i * (w / 2 - 0.14), h - 0.1, 0.2], [i * 0.3, h - 0.2, 0.2], [i * 0.12, h - 0.1, 0.2], [0, h - 0.15, 0.2]), 0.009, GILT, sides=6))
    for k in range(6): # Cups that are not needed yet, on the shelf below.
        parts.append(lathe([[0, 0], [0.02, 0], [0.034, 0.02], [0.0385, 0.05], [0.036, 0.05], [0.03, 0.02], [0, 0.008]], -0.36 + (k % 3) * 0.1, 0.24, -0.06 + (k // 3) * 0.11, CHINA, sides=14))
    parts += [lathe([[0, 0], [0.09, 0], [0.12, 0.05], [0.1, 0.16], [0.05, 0.2], [0.02, 0.22], [0.022, 0.24], [0, 0.245]], 0.25, 0.24, 0, "#1f6468 r0.18", sides=20)]
    return prop(parts, merge=True, script="restaurant/salon/siphon")


def cage():
    """A gilt cage on a stem. Its door, on the front, is made by the script."""
    parts = [lathe([[0, 0], [0.18, 0], [0.19, 0.02], [0.09, 0.06], [0.03, 0.12], [0.022, 0.4], [0.034, 0.5], [0.02, 0.6], [0.024, 0.95], [0.06, 1.0], [0.19, 1.02], [0.205, 1.03], [0.2, 1.06], [0, 1.06]], 0, 0, 0, BRONZE, sides=24), lathe([[0, 0], [0.12, 0], [0.12, 0.05], [0.1, 0.055], [0, 0.055]], 0, 1.055, 0, WOOD_, sides=20)]
    n = 28
    for k in range(n):
        t = math.tau * k / n + math.pi / n
        c, s_ = math.cos(t), math.sin(t)
        gate = s_ > 0 and abs(0.196 * c) < 0.068
        path = [[0.196 * c, 1.06, 0.196 * s_], [0.196 * c, 1.24, 0.196 * s_]] if gate else []
        dome = [[0.196 * math.cos(a) * c, 1.5 + 0.2 * math.sin(a), 0.196 * math.cos(a) * s_] for a in (0, 0.35, 0.7, 1.05, 1.35, 1.52)]
        if gate:
            parts += [tube(path, 0.0022, GILT, sides=4), tube([[0.196 * c, 1.42, 0.196 * s_]] + dome, 0.0022, GILT, sides=4)]
        else:
            parts.append(tube([[0.196 * c, 1.06, 0.196 * s_]] + dome, 0.0022, GILT, sides=4))
    for y in (1.24, 1.42, 1.5):
        parts.append(tube([[0.197 * math.cos(math.tau * k / 36), y, 0.197 * math.sin(math.tau * k / 36)] for k in range(37)], 0.004, GILT, sides=5))
    parts += [lathe([[0, 0], [0.03, 0], [0.034, 0.012], [0.014, 0.03], [0.02, 0.045], [0, 0.056]], 0, 1.695, 0, GILT, sides=14), tube([[-0.19, 1.33, 0], [0.19, 1.33, 0]], 0.0045, WOOD_, sides=6), hit(0.4, 1.72, 0.4, 0, 0, 0)]
    for i in (-1, 1): # Two bronze lilies climb the stem.
        parts.append(tube(bend([i * 0.1, 0.05, 0.02], [i * 0.05, 0.3, 0.05], [-i * 0.045, 0.55, 0.03], [i * 0.05, 0.8, 0.04], [i * 0.15, 0.97, 0.06]), 0.009, BRONZE, sides=6))
    return prop(parts, merge=True, script="restaurant/salon/nightingale")


def orchid_table():
    parts = [b(1.1, 0.025, 0.42, 0, 0.775, 0, "#efe6cf r0.2", r=0.01), b(1.12, 0.03, 0.44, 0, 0.752, 0, GREEN_IRON, r=0.01), b(0.98, 0.012, 0.32, 0, 0.2, 0, GREEN_IRON, r=0.004), hit(1.12, 0.8, 0.44, 0, 0, 0)]
    for i in (-1, 1):
        for j in (-1, 1):
            parts.append(tube(bend([i * 0.48, 0.76, j * 0.16], [i * 0.54, 0.55, j * 0.19], [i * 0.42, 0.26, j * 0.13], [i * 0.5, 0.01, j * 0.18]), 0.014, GREEN_IRON, sides=7))
        parts.append(tube(bend([i * 0.48, 0.72, 0.19], [i * 0.3, 0.55, 0.19], [i * 0.14, 0.68, 0.19], [i * 0.2, 0.74, 0.19], steps=5), 0.008, GREEN_IRON, sides=5))
    for k in range(4):
        parts.append(lathe([[0, 0], [0.04, 0], [0.055, 0.09], [0.058, 0.1], [0.048, 0.1], [0, 0.085]], -0.36 + 0.13 * k, 0.212, 0.02 * (k % 2), ("#a9583a r0.8", "#1f6468 r0.2")[k % 2], sides=16))
    return prop(parts, merge=True, script="restaurant/salon/orchids")


def pedestal():
    parts = [lathe([[0, 0], [0.17, 0], [0.175, 0.03], [0.1, 0.08], [0.06, 0.2], [0.075, 0.36], [0.05, 0.55], [0.07, 0.66], [0.15, 0.71], [0.16, 0.74], [0, 0.745]], 0, 0, 0, "#1f6468 r0.18", sides=22), hit(0.28, 0.745, 0.28, 0, 0, 0)]
    for k in range(4):
        t = math.tau * k / 4
        c, s_ = math.cos(t), math.sin(t)
        parts.append(tube(bend([0.13 * c, 0.06, 0.13 * s_], [0.075 * c, 0.25, 0.075 * s_], [0.09 * c, 0.5, 0.09 * s_], [0.14 * c, 0.7, 0.14 * s_], steps=4), 0.01, GILT, sides=5))
    return prop(parts, merge=True, lods=True)


def palm_tub():
    parts = [lathe([[0, 0], [0.2, 0], [0.22, 0.03], [0.2, 0.06], [0.26, 0.2], [0.29, 0.36], [0.27, 0.44], [0.3, 0.48], [0.305, 0.5], [0.275, 0.5], [0.25, 0.44], [0, 0.46]], 0, 0, 0, "#1f6468 r0.18", sides=26), cyl(0.5, 0.012, 0, 0.455, 0, "#2a1f18 r0.95"), hit(0.5, 0.5, 0.5, 0, 0, 0)]
    for k in range(6):
        t = math.tau * k / 6
        c, s_ = math.cos(t), math.sin(t)
        parts.append(tube(bend([0.21 * c, 0.07, 0.21 * s_], [0.268 * c, 0.2, 0.268 * s_], [0.298 * c, 0.34, 0.298 * s_], [0.285 * c, 0.46, 0.285 * s_], steps=4), 0.009, GILT, sides=5))
    return prop(parts, merge=True, script="restaurant/salon/palm")


def sweets_stand():
    parts = [tube([[0, 0, 0], [0, 0.36, 0]], 0.005, GILT, sides=8), tube([[0.022 * math.cos(math.tau * k / 14), 0.38 + 0.022 * math.sin(math.tau * k / 14), 0] for k in range(15)], 0.003, GILT, sides=5)]
    for y, r in ((0.0, 0.135), (0.13, 0.105), (0.25, 0.07)):
        parts += [lathe([[0, 0], [r * 0.6, 0], [r * 0.95, 0.008], [r, 0.014], [r * 0.93, 0.0125], [0, 0.0105]], 0, y, 0, CHINA, sides=24), lathe([[r * 0.96, 0.0095], [r * 1.01, 0.0138], [r * 0.97, 0.0152]], 0, y, 0, GILT, sides=24)]
    return prop(parts, merge=True, script="restaurant/salon/sweets")


PROPS = {
    "rest_salon_table": long_table(), "rest_salon_candelabrum": candelabrum(), "rest_salon_epergne": epergne(), "rest_salon_mirror": mirror(), "rest_salon_drapes": drapes(2.1), "rest_salon_drapes_small": drapes(1.3, 3.2),
    "rest_salon_harp": harp_table(), "rest_salon_sideboard": sideboard(), "rest_salon_lustre": lustre(), "rest_salon_cat": cat_corner(), "rest_salon_fourteenth": fourteenth(), "rest_salon_slot": slot(), "rest_salon_bell": bell(),
    "rest_salon_cigars": prop([], script="restaurant/salon/cigars"), "rest_salon_fan": prop([], script="restaurant/salon/fan"),
    "rest_salon_dado": dado(1.55), "rest_salon_dado_north": dado(1.94), "rest_salon_dado_short": dado(1.28), "rest_salon_door_frame": prop(frame(1.1, 2.22, thick=0.032), merge=True),
    "rest_salon_tiles": tiles(1.55), "rest_salon_tiles_long": tiles(2.2), "rest_salon_plinth": prop([b(1.94, 0.24, 0.02, 0, 0, 0, "#2b6a66 r0.18"), b(1.94, 0.03, 0.035, 0, 0.24, 0.006, "#efe6cf r0.2", r=0.008), b(1.94, 0.09, 0.03, 0, 0, 0.005, "#1b4346 r0.2", r=0.006)], merge=True),
    "rest_salon_canopy": canopy(), "rest_salon_bud": bud(), "rest_salon_fountain": basin(), "rest_salon_wicker_chair": wicker_chair(), "rest_salon_wicker_table": wicker_table(), "rest_salon_siphon": coffee_table(),
    "rest_salon_cage": cage(), "rest_salon_orchids": orchid_table(), "rest_salon_pedestal": pedestal(), "rest_salon_palm": palm_tub(), "rest_salon_sweets": sweets_stand(),
    "rest_salon_plant": prop([], script="restaurant/salon/plant"),
    "rest_salon_swing": prop([], script="restaurant/salon/swing", seats=[{"at": [-0.3, 0.52, 0.03], "size": [0.55, 0.9, 0.55]}, {"at": [0.3, 0.52, 0.03], "size": [0.55, 0.9, 0.55]}]),
}

TX, TZ = 16.0, 3.35 # The middle of the table.


# The larder's tiles are on the other side of the north wall, so paper is laid over them here.
WALLS = [wall("salon_lining", [12.1, 1.407], [19.85, 1.407], PAPER, thickness=0.014)]


def plant(id, kind, x, z, y=None, glaze="peacock", size=1.0, seed=1, **k):
    return P(id, "rest_salon_plant", x, z, 0, y, species=kind, glaze=glaze, size=size, seed=seed, **k)


def palm(id, x, z, yaw, tall, which):
    return {**P(id, "rest_salon_palm", x, z, yaw), "set": {"tall": tall, "kind": which}}


PLACES = [
    # The salon: the table and who sits at it.
    P("salon_table", "rest_salon_table", TX, TZ), P("salon_candles_west", "rest_salon_candelabrum", TX - 1.32, TZ, 0, TOP), P("salon_candles_east", "rest_salon_candelabrum", TX + 1.32, TZ, 0, TOP), P("salon_epergne", "rest_salon_epergne", TX, TZ, 0, TOP),
    *[P(f"salon_chair_n{i + 1}", "rest_chair", TX + (i - 2.5) * 0.66, TZ - 0.8, 0) for i in range(6)], *[P(f"salon_chair_s{i + 1}", "rest_chair", TX + (i - 2.5) * 0.66, TZ + 0.8, 180) for i in range(6)],
    P("salon_chair_head", "rest_chair", TX - 2.3, TZ, 90), P("salon_fourteenth", "rest_salon_fourteenth", TX + 2.3, TZ, -90), P("salon_cat", "rest_salon_cat", 19.35, 1.95),
    P("salon_lustre", "rest_salon_lustre", TX, TZ, 0, 2.32),
    # Along its walls. The north wall between the small drapes is kept for a print.
    P("salon_mirror", "rest_salon_mirror", 13.72, 6.9, 180), P("salon_harp", "rest_salon_harp", 18.05, 6.56, 180), paper("salon_tunes", 18.56, 6.72, 180, 0.905, "restaurant_salon/tunes", standing=True),
    P("salon_sideboard", "rest_salon_sideboard", 19.6, 6.08, -90), P("salon_cigars", "rest_salon_cigars", 19.6, 6.5, -90, 0.88), P("salon_fan", "rest_salon_fan", 19.62, 5.62, -90, 0.88), plant("salon_lilies", "lily", 19.66, 6.06, 0.88, "gilt", 0.6),
    paper("salon_dinner", TX - 1.98, TZ + 0.36, 72, TOP + 0.001, "restaurant_salon/dinner"),
    P("salon_bell", "rest_salon_bell", 12.1, 2.35, 90), P("salon_slot", "rest_salon_slot", 12.108, 5.05, 90),
    P("salon_drapes_window", "rest_salon_drapes", 19.85, 4.15, -90), P("salon_drapes_north", "rest_salon_drapes_small", 16, 1.414),
    *[P(f"salon_dado_n{i + 1}", "rest_salon_dado_north", 13.07 + 1.94 * i, 1.424) for i in range(4)],
    *[P(f"salon_dado_s{i + 1}", "rest_salon_dado", x, 6.888, 180) for i, x in enumerate((12.885, 14.435, 17.55, 19.1))],
    P("salon_dado_w1", "rest_salon_dado", 12.112, 2.2, 90), P("salon_dado_w2", "rest_salon_dado_short", 12.112, 4.96, 90), P("salon_dado_w3", "rest_salon_dado_short", 12.112, 6.24, 90),
    P("salon_dado_e1", "rest_salon_dado", 19.838, 2.19, -90), P("salon_dado_e2", "rest_salon_dado", 19.838, 6.12, -90),
    P("salon_frame_west", "rest_door_frame", 12.1, 3.7, 90), P("salon_frame_south", "rest_salon_door_frame", 16, 6.9, 180),
    *[P(f"salon_sconce_{i + 1}", "rest_sconce", x, z, yaw, 1.7) for i, (x, z, yaw) in enumerate(((13.4, 1.412, 0), (18.6, 1.412, 0), (15.0, 6.9, 180), (17.0, 6.9, 180), (12.1, 6.2, 90)))],

    # The winter garden.
    P("salon_canopy", "rest_salon_canopy", 16, 11), P("salon_fountain", "rest_salon_fountain", 16, 11), P("salon_frame_garden", "rest_salon_door_frame", 16, 7.1),
    *[P(f"salon_bud_{i + 1}", "rest_salon_bud", 16 + dx * 1.4, 11 + dz * 1.4, 0, 2.5) for i, (dx, dz) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1)))],
    P("salon_siphon", "rest_salon_siphon", 18.0, 7.36), paper("salon_recipe", 17.5, 7.24, 12, 0.945, "restaurant_salon/coffee", standing=True),
    P("salon_orchids", "rest_salon_orchids", 13.05, 7.36), P("salon_cage", "rest_salon_cage", 19.45, 9.8, -90),
    P("salon_swing", "rest_salon_swing", 13.95, 13.35, 135),
    P("salon_wicker_table", "rest_salon_wicker_table", 18.35, 13.35), P("salon_sweets", "rest_salon_sweets", 18.44, 13.42, 0, 0.725), P("salon_wicker_1", "rest_salon_wicker_chair", 17.5, 13.62, 105), P("salon_wicker_2", "rest_salon_wicker_chair", 18.72, 12.5, -20),
    P("salon_garden_place", "rest_dish_stand", 18.18, 13.22, 0, 0.725),
    palm("salon_palm_nw", 12.6, 8.5, 0, 2.4, 0), palm("salon_palm_sw", 12.6, 14.35, 40, 2.4, 1), palm("salon_palm_se", 19.3, 14.3, 80, 2.4, 2), palm("salon_palm_door", 16.0, 14.35, 20, 1.6, 1),
    plant("salon_paradise", "bird_of_paradise", 19.35, 7.75, glaze="plum"), plant("salon_fern_arch", "boston_fern", 12.55, 13.25, glaze="cream"), plant("salon_calathea", "calathea", 19.45, 11.0, glaze="cream"),
    P("salon_pedestal_1", "rest_salon_pedestal", 14.8, 14.55), P("salon_pedestal_2", "rest_salon_pedestal", 17.2, 14.55), P("salon_pedestal_3", "rest_salon_pedestal", 19.5, 12.2),
    plant("salon_fern_1", "boston_fern", 14.8, 14.55, 0.745, "gilt", seed=2), plant("salon_fern_2", "maidenhair", 17.2, 14.55, 0.745, "gilt", 1.1), plant("salon_fern_3", "philodendron", 19.5, 12.2, 0.745, "gilt", 0.8),
    plant("salon_basket_1", "boston_fern", 19.0, 8.7, 3.5, "peacock", 0.9, 3, drop=0.8), plant("salon_basket_2", "pothos", 17.3, 14.0, 3.5, "peacock", 1.0, 1, drop=0.7), plant("salon_basket_3", "boston_fern", 14.6, 7.75, 3.5, "peacock", 0.9, 2, drop=0.75),
    P("salon_vines_1", "greenhouse_vines", 16, 7.24, 0, 3.25, width=1.8, length=0.75), P("salon_vines_2", "greenhouse_vines", 12.24, 13.75, 90, 3.2, width=1.8, length=1.1),
    P("salon_tiles_n1", "rest_salon_tiles", 12.875, 7.112), P("salon_tiles_n2", "rest_salon_tiles", 14.45, 7.112), P("salon_tiles_n3", "rest_salon_tiles", 17.55, 7.112), P("salon_tiles_n4", "rest_salon_tiles", 19.07, 7.112),
    P("salon_tiles_w1", "rest_salon_tiles_long", 12.112, 8.2, 90), P("salon_tiles_w2", "rest_salon_tiles_long", 12.112, 13.75, 90),
    *[P(f"salon_plinth_s{i + 1}", "rest_salon_plinth", 13.07 + 1.94 * i, 14.838, 180) for i in range(4)], *[P(f"salon_plinth_e{i + 1}", "rest_salon_plinth", 19.838, 8.07 + 1.94 * i, -90) for i in range(4)],
    P("salon_sconce_6", "rest_sconce", 17.05, 7.1, 0, 1.75),
]

LIGHTS = [
    glow("salon_glow_west", 14.6, 3.35, 2.45, 0.85, 5), glow("salon_glow_east", 17.4, 3.35, 2.45, 0.85, 5), glow("salon_glow_mirror", 15.0, 6.45, 2.2, 0.6, 4), glow("salon_glow_harp", 17.0, 6.45, 2.2, 0.6, 4), glow("salon_glow_corner", 18.6, 1.85, 2.2, 0.55, 4), glow("salon_glow_north", 13.4, 1.85, 2.2, 0.55, 4),
    glow("salon_dusk", 19.3, 4.15, 2.2, 0.5, 4, DAY),
    *[glow(f"salon_bud_glow_{i + 1}", 16 + dx * 1.4, 11 + dz * 1.4, 2.4, 0.7, 5) for i, (dx, dz) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1)))],
    glow("salon_roof", 16, 11, 3.35, 0.8, 5, "#d8e6c0"), glow("salon_coffee", 17.6, 7.7, 2.3, 0.6, 4), glow("salon_south", 16, 14.3, 2.2, 0.5, 5, DAY), glow("salon_east", 19.2, 11, 2.2, 0.5, 5, DAY),
]

VIEWS = [
    {"name": "table", "at": [12.7, 1.67, 5.6], "yaw": -55, "pitch": -12}, {"name": "back", "at": [19.3, 1.67, 1.9], "yaw": 130, "pitch": -10}, {"name": "north", "at": [15.0, 1.67, 6.2], "yaw": -12, "pitch": -4},
    {"name": "mirror", "at": [13.72, 1.67, 5.5], "yaw": 180, "pitch": 0}, {"name": "sideboard", "at": [18.2, 1.67, 5.3], "yaw": -120, "pitch": -14}, {"name": "cat", "at": [18.3, 1.6, 2.1], "yaw": -82, "pitch": -28}, {"name": "setting", "at": [15.3, 1.5, 4.3], "yaw": -20, "pitch": -40},
    {"name": "harp", "at": [18.05, 1.6, 5.6], "yaw": 180, "pitch": -28, "station": "Generated/Props/SalonHarp/Station", "use": True},
    {"name": "garden", "at": [12.6, 1.67, 11.6], "yaw": -100, "pitch": 0}, {"name": "garden_back", "at": [18.9, 1.67, 14.2], "yaw": 40, "pitch": 2}, {"name": "garden_roof", "at": [14.4, 1.67, 13.0], "yaw": -40, "pitch": 28}, {"name": "garden_north", "at": [16, 1.67, 13.0], "yaw": 0, "pitch": -4},
    {"name": "siphon", "at": [18.0, 1.67, 8.4], "yaw": 0, "pitch": -20, "station": "Generated/Props/SalonSiphon/Station", "use": True}, {"name": "cage", "at": [18.4, 1.67, 9.8], "yaw": -90, "pitch": -8}, {"name": "tea", "at": [16.9, 1.67, 12.3], "yaw": -135, "pitch": -18}, {"name": "basin", "at": [14.6, 1.67, 9.4], "yaw": -140, "pitch": -28}, {"name": "orchids", "at": [13.2, 1.6, 8.6], "yaw": 5, "pitch": -15},
]
