"""The old operating theater of 1889: a steep horseshoe of standings round a pit, under
a dome of painted glass. See docs/hospital.md.

Plan: the horseshoe opens north. Its arms' centers are at x = CX -+ ARM, z = CZ, the pit's
edge is PIT_R from them and the rows stand ROW deep and RISE high, down to the pit 1.35 m
below the gallery. All of it is one still prop, `theater_standings`, whose origin is on the
pit's floor. The scripts know these numbers too: see theater_standings.gd and theater_house.gd.
Ids on the floor start with `theater_`. Pictures come from tools/hospital/theater_art.py.
"""
import math

from hospital_kit import *

CX, CZ, ARM = -13.5, -13.32, 0.7
PIT_R, ROW, ROWS, RISE = 2.7, 0.75, 3, 0.3375
DEPTH = 1.35
NORTH = -14.85 - CZ # The brick, from the horseshoe's middle.
AISLE, AISLE_WIDE = 45.0, 1.12
GLASS_Z = -11.9 # The middle of the painted glass.
DARK = "#2a1710 r0.5"
POLISHED = "#3c2616 r0.2" # Rails, by a hundred years of sleeves.
WORN = "#6d4a2e r0.4"
GILT = "#c9973a r0.35 m0.75"
SLATE = "#2c3034 r0.75"
CARD = "#e8dfc6 r0.95"
KINDS, PROPS, LIGHTS, VIEWS = {}, [], [], []


def add(name, *a, **k): KINDS["hospital_theater_" + name] = prop(*a, **k)


def ground(z):
    return -DEPTH * min(max((-6.8 - z) / 3.8, 0), 1)


def T(id, kind, x, z, yaw=0, h=None, /, **k):
    """`h` counts from the gallery's floor, not from the ground below."""
    PROPS.append(P("theater_" + id, kind if kind.startswith("hospital_") else "hospital_theater_" + kind, x, z, yaw, None if h is None else h - ground(z)))
    if k:
        PROPS[-1]["set"] = k


# --- The horseshoe

def on(r, a, side=None):
    """A point `r` from the arms' centers, `a` degrees round from south toward east."""
    side = side if side is not None else (1 if a > 0 else -1 if a < 0 else 0)
    return [side * ARM + r * math.sin(math.radians(a)), r * math.cos(math.radians(a))]


def curve(r, a0, a1, arms=True):
    """The horseshoe's line at one radius from angle a0 to a1, with its straight parts."""
    out = []
    if a0 <= -90 and arms:
        out.append([-ARM - r, NORTH])
    steps = lambda x, y: [x + (y - x) * i / max(1, round(abs(y - x) / 4.5)) for i in range(max(1, round(abs(y - x) / 4.5)) + 1)]
    if a0 < 0:
        out += [on(r, a, -1) for a in steps(max(a0, -90), min(a1, 0))]
    if a1 > 0:
        out += [on(r, a, 1) for a in steps(max(a0, 0), min(a1, 90))]
    if a1 >= 90 and arms:
        out.append([ARM + r, NORTH])
    return out


def flat(points, top, thick, mat):
    """An outline on the plan, laid flat with its upper face at `top`."""
    return b(2 * max(abs(p[0]) for p in points), 0.01, thick, 0, top - thick / 2 - 0.005, 0.005, mat, turn=[90, 0, 0], shape="prism", points=[[rn(p[0]), rn(p[1])] for p in points])


def gap_angle(r, wide=AISLE_WIDE):
    return math.degrees(math.asin(wide / 2 / r))


def sections(r):
    """The three stretches between the aisles, as angles."""
    g = gap_angle(r)
    return [(-90, -AISLE - g), (-AISLE + g, AISLE - g), (AISLE + g, 90)]


def band(r0, r1, top, thick, mat, part=None):
    out = []
    for i in (range(3) if part is None else [part]):
        a0, a1 = sections(r0)[i]
        c0, c1 = sections(r1)[i]
        out.append(flat(curve(r0, a0, a1) + curve(r1, c0, c1)[::-1], top, thick, mat))
    return out


def solid(r, a0, a1, low, high, thick, step=11.0):
    """Unseen boxes along the horseshoe's line."""
    out = []
    n = max(1, round((a1 - a0) / step))
    for i in range(n):
        p, q = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n
        m = (p + q) / 2
        x, z = on(r * math.cos(math.radians((q - p) / 2)) if thick < .2 else r, m, 1 if m > 0.01 else -1 if m < -0.01 else 0)
        long = 2 * (r + thick / 2) * math.tan(math.radians((q - p) / 2)) + 0.03
        out.append(b(long, high - low, thick, x, low, z, "none", turn=[0, m, 0], solid=True))
    if a0 <= -90 or a1 >= 90:
        s = -1 if a0 <= -90 else 1
        out.append(b(thick, high - low, -NORTH, s * (ARM + r), low, NORTH / 2, "none", solid=True))
    if a0 < 0 < a1: # The short straight in the middle.
        out.append(b(2 * ARM, high - low, thick, 0, low, r, "none", solid=True))
    return out


def along(r, a0, a1, gap):
    """Places at even steps on the line: x, z and the angle that faces outward."""
    line = curve(r, a0, a1)
    lengths = [math.dist(p, q) for p, q in zip(line, line[1:])]
    total, n = sum(lengths), max(1, round(sum(lengths) / gap))
    out = []
    for i in range(n + 1):
        d = total * i / n
        for (p, q), l in zip(zip(line, line[1:]), lengths):
            if d <= l + 1e-6:
                x, z = p[0] + (q[0] - p[0]) * d / l, p[1] + (q[1] - p[1]) * d / l
                out.append((x, z, math.degrees(math.atan2(-(q[1] - p[1]), q[0] - p[0]))))
                break
            d -= l
    return out


def rail(r, base, high=1.0, panel=False):
    """A leaning rail on iron posts, at the front of a row whose floor is at `base`."""
    out = []
    for i, (a0, a1) in enumerate(sections(r)):
        c0, c1 = sections(r + .05)[i]
        d0, d1 = sections(r - .045)[i]
        out.append(flat(curve(r - .045, d0, d1) + curve(r + .045, c0, c1)[::-1], base + high, .042, POLISHED))
        bead = [[p[0], base + high - .024, p[1]] for p in curve(r - .045, d0, d1)]
        out.append(tube(bead, .024, POLISHED, sides=8))
        if panel:
            continue
        out.append(tube([[p[0], base + .52, p[1]] for p in curve(r, a0, a1)], .011, IRON, sides=6))
        out.append(tube([[p[0], base + .2, p[1]] for p in curve(r, a0, a1)], .009, IRON, sides=6))
        for x, z, turn in along(r, a0, a1, .62):
            out.append(lathe([[0, 0], [.034, 0], [.034, .02], [.018, .045], [.014, .3], [.024, .33], [.014, .36], [.013, .5], [.022, .52], [.013, .54], [.013, high - .1], [.03, high - .05], [.03, high - .04], [0, high - .04]], x, base, z, IRON, 7))
    return out


def ends(r, base, high):
    """A turned oak post on both sides of each aisle."""
    out = []
    for s in (-1, 1):
        for e in (-1, 1):
            x, z = on(r, s * (AISLE + e * gap_angle(r, AISLE_WIDE + .10)), s)
            out += [b(.085, high - .02, .085, x, base, z, OAK, turn=[0, s * AISLE, 0]), b(.115, .04, .115, x, base + high - .02, z, POLISHED, r=.01, turn=[0, s * AISLE, 0]),
                    b(.105, .09, .105, x, base, z, DARK, turn=[0, s * AISLE, 0]), sph(.105, .10, .105, x, base + high + .01, z, POLISHED, 14)]
    return out


def standings():
    out = []
    # The rows, each a floor of boards with a worn edge.
    for k in range(1, ROWS + 1):
        r0, r1, top = PIT_R + ROW * (k - 1), PIT_R + ROW * k, RISE * k
        out += band(r0, r1 + (.02 if k < ROWS else .02), top, RISE + .03, OAK)
        out += band(r0 - .012, r0 + .05, top + .006, .03, WORN)
        for a0, a1 in sections(r0):
            out += solid((r0 + r1) / 2, a0, a1, top - .3, top, ROW + .02)
            out += solid(r0 + (.0 if k > 1 else -.0), a0, a1, top - .1, top + 1.0, .09)
        if k > 1:
            out += rail(r0, top)
        out += ends(r0, top - .34, 1.36)
    # The wall round the pit: panels under the first row's rail.
    out += band(PIT_R - .04, PIT_R + .03, RISE + .985, RISE + .985, OAK)
    out += rail(PIT_R, RISE, 1.02, panel=True)
    out += band(PIT_R - .065, PIT_R - .03, .16, .16, DARK) + band(PIT_R - .06, PIT_R - .03, RISE + .98, .09, DARK)
    for a0, a1 in sections(PIT_R):
        spots = along(PIT_R - .045, a0, a1, .58)
        for (x, z, t), (x2, z2, t2) in zip(spots, spots[1:]):
            mx, mz, m = (x + x2) / 2, (z + z2) / 2, math.degrees(math.atan2(-(z2 - z), x2 - x))
            wide = math.dist((x, z), (x2, z2))
            nx, nz = math.sin(math.radians(m)), math.cos(math.radians(m))
            out += [b(wide - .13, .74, .012, mx - nx * .006, .36, mz - nz * .006, DARK, turn=[0, m, 0]), b(wide - .19, .68, .022, mx - nx * .006, .39, mz - nz * .006, OAK, r=.008, turn=[0, m, 0])]
        for x, z, t in spots[1:-1]:
            out += [b(.075, 1.13, .03, x, .16, z, OAK, turn=[0, t, 0])]
    # The gallery: boards out to the brick, and its rail.
    edge = PIT_R + ROW * ROWS
    top = DEPTH + .003
    west, east, south = -19.85 - CX, -7.15 - CX, -6.6 - CZ
    notch = PIT_R + ROW * ROWS + .1875
    for s in (-1, 1):
        g0, g1 = gap_angle(edge), gap_angle(notch)
        inner = curve(edge, 0, AISLE - g0) + [on(notch, AISLE - g1, 1), on(notch, AISLE + g1, 1)] + curve(edge, AISLE + g0, 90)
        inner[0] = [0, edge]
        outer = [[east, NORTH], [east, south], [0, south]]
        shape = inner + outer
        out.append(flat([[s * p[0], p[1]] for p in shape], top, .05, OAK))
    out += band(edge - .012, edge + .05, DEPTH + .008, .03, WORN) + band(edge - .002, edge + .03, DEPTH, RISE + .1, DARK)
    out += rail(edge, DEPTH) + ends(edge, DEPTH - .34, 1.36)
    ramp_end = edge + ROW / 2
    for a0, a1 in sections(edge):
        out += solid(edge, a0, a1, DEPTH - .1, DEPTH + 1.0, .09)
    for i in range(18): # The gallery's floor, past the rail.
        a = -90 + 5 + i * 10
        beside = abs(abs(a) - AISLE)
        near = ramp_end if beside < 16 else edge
        if 6 < beside < 16: # Beside the steps, but not over them.
            m = math.copysign(AISLE + math.copysign(11.2, abs(a) - AISLE), a)
            x, z = on((edge + ramp_end) / 2, m)
            out.append(b(.7, .1, ramp_end - edge + .06, x, DEPTH - .1, z, "none", turn=[0, m, 0], solid=True))
        far = min(abs(6.35 - ARM) / max(abs(math.sin(math.radians(a))), .01), 6.9 / max(math.cos(math.radians(a)), .01)) + .35
        if far > near:
            x, z = on((near + far) / 2, a)
            out.append(b(2 * far * math.tan(math.radians(5)) + .05, .1, far - near, x, DEPTH - .1, z, "none", turn=[0, a, 0], solid=True))
    out += [b(2 * ARM, .1, 6.9 - edge, 0, DEPTH - .1, (edge + 6.9) / 2, "none", solid=True)]
    out += [b(6.35 - ARM - edge, .1, -NORTH, s * (6.35 + ARM + edge) / 2, DEPTH - .1, NORTH / 2, "none", solid=True) for s in (-1, 1)]
    # Two flights of steps. The unseen ramp passes the middle of every row at its height.
    start, slope = PIT_R + ROW / 2 - ROW, RISE / ROW
    for s in (-1, 1):
        for m in range(1, 9):
            r, high = start + ROW / 2 * m, RISE / 2 * m
            x, z = on(r, s * AISLE, s)
            x2, z2 = on(r - ROW / 4 + .02, s * AISLE, s)
            out += [b(AISLE_WIDE, high + .02, ROW / 2 + .004, x, -.02, z, OAK, turn=[0, s * AISLE, 0]), b(AISLE_WIDE - .01, .012, .045, x2, high - .004, z2, BRASS, turn=[0, s * AISLE, 0])]
        r, tilt = start + ROW * (ROWS + 1) / 2, math.degrees(math.atan(slope))
        long, thick = ROW * (ROWS + 1) / math.cos(math.radians(tilt)), .2
        cr, cy = r + math.sin(math.radians(tilt)) * thick / 2, DEPTH / 2 - math.cos(math.radians(tilt)) * thick / 2
        x, z = on(cr, s * AISLE, s)
        out.append(b(AISLE_WIDE + .06, thick, long, x, cy - thick / 2, z, "none", turn=[-tilt, s * AISLE, 0], solid=True))
    # Four iron columns that seem to carry the glass.
    for x, z, base in ((-2.55, 4.72, DEPTH), (2.55, 4.72, DEPTH), (-5.98, -.7, DEPTH), (5.98, -.7, DEPTH)):
        high = 3.5 + DEPTH - base
        out += [lathe([[0, 0], [.13, 0], [.13, .05], [.10, .09], [.085, .12], [.075, .3], [.062, .32], [.052, 1.0], [.07, 1.03], [.052, 1.06], [.046, high - .62], [.07, high - .58], [.055, high - .55], [.09, high - .36], [.15, high - .27], [.15, high - .22], [0, high - .22]], x, base, z, IRON, 16), hit(.18, high, .18, x, base, z)]
        for i in range(8):
            a = i * 45 + 22.5
            out.append(b(.055, .17, .018, x + .088 * math.sin(math.radians(a)), base + high - .56, z + .088 * math.cos(math.radians(a)), GILT if i % 2 else IRON, r=.006, turn=[22, a, 0]))
        out.append(b(.24, .22, .24, x, base + high - .22, z, IRON, r=.01))
    return out


add("standings", standings(), script="hospital/theater_standings", lods=True)
T("standings", "standings", CX, CZ)

# --- The ceiling: an iron ring, ribs and the glass itself

R = 2.75
ribs = [lathe([[R - .02, -.17], [R + .12, -.17], [R + .15, -.14], [R + .15, 0], [R + .19, .0], [R - .02, .0]], 0, 3.5, 0, IRON, 72), lathe([[R - .035, -.185], [R + .02, -.185], [R + .02, -.13], [R - .035, -.13], [R - .035, -.185]], 0, 3.5, 0, GILT, 72)]
for i in range(16):
    a = i * 22.5 + 11.25
    dx, dz = math.sin(math.radians(a)), math.cos(math.radians(a))
    far = min(abs((-19.85 - CX if dx < 0 else -7.15 - CX) / (dx or 1e-9)), abs((-14.85 - GLASS_Z if dz < 0 else -3.15 - GLASS_Z) / (dz or 1e-9)))
    if far - R > .25:
        m = (far + R + .12) / 2
        ribs += [b(.10, .035, far - R - .12, dx * m, 3.38, dz * m, IRON, turn=[0, a, 0]), b(.03, .12, far - R - .12, dx * m, 3.38, dz * m, IRON, turn=[0, a, 0])]
        ribs.append(b(.16, .16, .03, dx * (far - .02), 3.3, dz * (far - .02), IRON, turn=[0, a, 0]))
for i in range(48):
    a = i * 7.5
    ribs.append(sph(.028, .028, .028, (R + .152) * math.sin(math.radians(a)), 3.42, (R + .152) * math.cos(math.radians(a)), IRON, 6))
# What the gasolier hangs from.
ribs += [b(2 * math.sqrt(R * R - 1.21), .05, .04, 0, 3.34, -1.1, IRON)]
add("ceiling", [{**q, "at": [q["at"][0], rn(q["at"][1]), q["at"][2]]} for q in ribs])
T("house", "house", CX, GLASS_Z, 0, 0)
add("house", [], script="hospital/theater_house")
T("ceiling", "ceiling", CX, GLASS_Z, 0, 0)
# Old plaster under the building's own ceiling, cut round the glass.
rim = [[(R + .1) * math.sin(math.pi * i / 32), (R + .1) * math.cos(math.pi * i / 32)] for i in range(33)]
S_, N_ = -3.15 - GLASS_Z, -14.85 - GLASS_Z
add("plaster", [flat([[0, S_], *[[side * x, z] for x, z in rim], [0, N_], [side * 6.35, N_], [side * 6.35, S_]], 0, .02, "#75664f r0.95") for side in (-1, 1)])
T("plaster", "plaster", CX, GLASS_Z, 0, 3.49)
LIGHTS += [Lt("theater_dusk", CX, GLASS_Z, 3.2, (2.4, 2.4), 1.5, 9, "#a8b6e6", panel=False), Lt("theater_dusk_south", CX, -9.4, 3.2, (1.4, .8), .7, 8, "#c8a8a0", panel=False)]

# --- Round the walls: a painted band with the motto

def frieze(name, long):
    add(name, [b(long, .46, .03, 0, 0, .015, "#1b2036 r0.6"), b(long, .035, .07, 0, .46, .035, DARK), b(long, .035, .07, 0, -.035, .035, DARK),
               b(long, .012, .012, 0, .425, .035, GILT), b(long, .012, .012, 0, .023, .035, GILT)])


frieze("frieze_long", 12.7)
frieze("frieze_side", 11.7)
MOTTO = 2.52
for id, kind, x, z, yaw in (("north", "long", CX, -14.85, 0), ("south", "long", CX, -3.15, 180), ("west", "side", -19.85, -9, 90), ("east", "side", -7.15, -9, -90)):
    T("frieze_" + id, "frieze_" + kind, x, z, yaw, MOTTO)
add("letters", [], script="raised_letters")
gold = {"material": "#e0ab45 r0.3 m0.7 g0.12", "font": "serif_bold", "depth": .02, "spacing": .06}
T("motto_latin", "letters", CX, -14.81, 0, MOTTO + .235, text="SOMNVM · REDDERE · MITISSIMA · MEDICINA · EST", height=.24, **gold)
T("motto_english", "letters", CX, -3.19, 180, MOTTO + .235, text="TO GIVE BACK SLEEP IS THE GENTLEST MEDICINE", height=.23, **gold)
T("motto_west", "letters", -19.81, -9, 90, MOTTO + .235, text="JOSIAH · HALE · 1838 – 1888", height=.21, **gold)
T("motto_east", "letters", -7.19, -9, -90, MOTTO + .235, text="ANNO · MDCCCLXXXIX", height=.21, **gold)

# --- Gas

add("bracket", [lathe([[0, 0], [.055, 0], [.05, .012], [.03, .02], [0, .024]], 0, -.012, .012, BRASS, 16, turn=FLAT),
                tube([[0, 0, .02], [0, -.03, .1], [0, -.02, .2], [0, .03, .27], [0, .1, .3], [0, .2, .3]], .009, BRASS), tube([[0, -.03, .1], [0, .05, .14], [0, .07, .09], [0, .03, .07]], .006, BRASS),
                lathe([[.012, 0], [.03, .012], [.014, .03], [.009, .06], [0, .062]], 0, .17, .3, BRASS, 12), b(.05, .012, .006, .03, .05, .275, BRASS, r=.002), sph(.02, .02, .02, .058, .046, .275, BRASS, 8),
                lathe([[.045, 0], [.05, .004], [.082, .05], [.098, .11], [.094, .11], [.078, .052], [.046, .008]], 0, .19, .3, "#e8f0ff r0.1 a0.22", 20)], script="hospital/theater_gas")
ring = [lathe([[.44, 0], [.475, .0], [.48, .02], [.46, .035], [.44, .02], [.44, 0]], 0, .06, 0, BRASS, 36), cyl(.02, 1.35, 0, .25, 0, BRASS), lathe([[0, 0], [.03, .01], [.07, .05], [.075, .1], [.04, .15], [.025, .25], [.05, .28], [.02, .32], [0, .33]], 0, -.05, 0, BRASS, 20),
        lathe([[0, 0], [.02, .015], [.012, .05], [0, .055]], 0, -.1, 0, BRASS, 12)]
for i in range(6):
    a = i * math.pi / 3
    sx, sz = math.sin(a), math.cos(a)
    ring += [tube([[0, .1, 0], [sx * .2, .02, sz * .2], [sx * .38, .03, sz * .38], [sx * .46, .1, sz * .46], [sx * .46, .2, sz * .46]], .009, BRASS), lathe([[.012, 0], [.028, .01], [.012, .03], [.009, .055], [0, .057]], sx * .46, .175, sz * .46, BRASS, 10),
             lathe([[.043, 0], [.048, .004], [.078, .05], [.092, .1], [.088, .1], [.074, .052], [.044, .008]], sx * .46, .19, sz * .46, "#e8f0ff r0.1 a0.2", 18), tube([[sx * .455, .08, sz * .455], [sx * .2, .5, sz * .2], [0, .95, 0]], .005, BRASS, sides=5)]
add("gasolier", ring, script="hospital/theater_gas")
add("wheel", [cyl(.2, .025, 0, 0, 0, IRON), lathe([[.05, 0], [.035, .06], [.026, .1], [.024, .86], [.036, .9], [.03, .96], [0, .97]], 0, .02, 0, BRASS, 14), hit(.14, 1.05, .14, 0, 0, 0), tube([[0, .06, -.03], [0, .06, -.25]], .016, IRON),
              b(.13, .05, .004, 0, .74, .03, ENAMEL, r=.002)], script="hospital/theater_gas")
add("hanging", [cyl(.1, .03, 0, .82, 0, BRASS), cyl(.016, .62, 0, .22, 0, BRASS), lathe([[0, 0], [.05, 0], [.055, .03], [.03, .06], [0, .07]], 0, .15, 0, BRASS, 16), lathe([[.0, 0], [.07, .015], [.125, .08], [.14, .15], [.12, .23], [.075, .28], [.07, .28], [.114, .226], [.133, .15], [.119, .084], [.068, .022], [0, .008]], 0, -.12, 0, "#ffd9a0 r0.3 g0.55 a0.6", 24),
                lathe([[.13, 0], [.145, 0], [.15, .012], [.13, .016]], 0, .03, 0, BRASS, 24)], script="hospital/theater_gas")
T("gasolier", "gasolier", CX, GLASS_Z - 1.1, 0, 1.75, kind="gasolier")
T("wheel", "wheel", -14.72, -11.02, 180, kind="wheel")
for id, x, z, yaw in (("nw", -16.4, -14.85, 0), ("ne", -10.6, -14.85, 0), ("w", -19.85, -9.75, 90), ("e", -7.15, -8.0, -90), ("s", -13.62, -3.15, 180), ("se", -9.2, -3.15, 180)):
    T("bracket_" + id, "bracket", x, z, yaw, 1.72)
for id, x in (("w", -17.4), ("e", -10.0)):
    T("globe_" + id, "hanging", x, -5.4, 0, 2.65, kind="globe")
    LIGHTS.append(Lt("theater_globe_" + id, x, -5.4, 2.45, (.3, .3), 1.0, 6.5, WARM, panel=False))
LIGHTS.append(Lt("theater_table_light", CX, -12.6, 1.3, (.7, .7), .55, 6, WARM, panel=False))

# --- The pit

add("lantern", [ # The light goes toward -Z.
    b(.58, .045, .52, 0, .98, .02, OAK, r=.01), b(.5, .1, .44, 0, .88, .02, OAK), b(.2, .06, .01, 0, .9, .245, DARK, r=.003), sph(.022, .022, .022, 0, .93, .256, BRASS, 10), b(.44, .02, .36, 0, .24, .02, OAK),
    *[lathe([[0, 0], [.02, 0], [.026, .05], [.018, .1], [.024, .3], [.03, .5], [.022, .8], [.03, .88], [0, .88]], sx * .21, 0, .02 + sz * .18, DARK, 10) for sx in (-1, 1) for sz in (-1, 1)],
    hit(.56, 1.0, .5, 0, 0, .02), hit(.34, .6, .42, 0, 1.02, .04),
    b(.36, .03, .52, 0, 1.025, .0, "#4a2a18 r0.35", r=.006), b(.29, .36, .3, 0, 1.17, .07, "#2b3038 r0.35 m0.6", r=.008), b(.31, .02, .32, 0, 1.15, .07, BRASS), b(.31, .02, .32, 0, 1.52, .07, BRASS), b(.2, .045, .2, 0, 1.105, .07, "#2b3038 r0.4 m0.6"),
    *[cyl(.024, .1, sx * .11, 1.05, .07 + sz * .11, BRASS) for sx in (-1, 1) for sz in (-1, 1)],
    lathe([[.0, 0], [.085, 0], [.08, .05], [.055, .1], [.055, .24], [.05, .24], [0, .1]], 0, 1.54, .05, "#2b3038 r0.4 m0.6", 20), lathe([[.05, 0], [.075, .0], [.08, .01], [.05, .05], [0, .07]], 0, 1.81, .05, "#2b3038 r0.4 m0.6", 20), *[b(.006, .05, .006, .053 * math.sin(a), 1.77, .05 + .053 * math.cos(a), BRASS) for a in (0, 2.1, 4.2)],
    cyl(.13, .1, 0, 1.30, -.14, BRASS, turn=FLAT), cyl(.115, .06, 0, 1.32, -.2, BRASS, turn=FLAT), b(.18, .17, .012, 0, 1.265, -.226, BRASS, r=.004), b(.18, .17, .012, 0, 1.265, -.264, BRASS, r=.004), b(.012, .03, .34, -.075, 1.055, -.3, BRASS), b(.012, .03, .34, .075, 1.055, -.3, BRASS), b(.16, .03, .02, 0, 1.055, -.46, BRASS), b(.02, .24, .02, 0, 1.07, -.3, BRASS), b(.02, .19, .02, 0, 1.07, -.55, BRASS),
    b(.004, .16, .14, .147, 1.26, .07, BRASS, r=.0015), b(.004, .012, .05, .152, 1.44, .07, BRASS), # Its little door, with a ruby pane
    b(.012, .2, .02, -.15, 1.24, .12, BRASS), tube([[-.15, 1.2, .16], [-.22, 1.12, .2], [-.26, .9, .22], [-.3, .3, .2], [-.36, .04, .1], [-.7, .02, .25]], .011, "#5a1a14 r0.7"), tube([[-.15, 1.2, .1], [-.24, 1.1, .1], [-.3, .8, .08], [-.33, .3, .0], [-.42, .03, -.05], [-.75, .02, .12]], .011, "#1c1a19 r0.7"),
    b(.028, .02, .012, -.158, 1.22, .165, BRASS, r=.003), b(.028, .02, .012, -.158, 1.22, .105, BRASS, r=.003),
    # The box the plates live in, on the shelf
    b(.34, .02, .17, 0, .26, .03, DARK), b(.34, .11, .012, 0, .27, .115, DARK), b(.34, .11, .012, 0, .27, -.055, DARK), b(.012, .11, .17, -.17, .27, .03, DARK), b(.012, .11, .17, .17, .27, .03, DARK), *[b(.008, .1, .14, -.14 + i * .031, .29, .03, ["#b9c8d0 r0.1", CARD, "#8a5a34 r0.5"][i % 3]) for i in range(10)],
], script="hospital/theater_lantern")
T("lantern", "lantern", CX, -11.8)
add("screen", [cyl(.07, 2.66, 0, -1.33, .045, DARK, turn=[0, 0, 90]), b(.03, .12, .1, -1.38, -.06, .05, BRASS, r=.006), b(.03, .12, .1, 1.38, -.06, .05, BRASS, r=.006), b(2.86, .05, .13, 0, .05, .065, OAK, r=.01)], script="hospital/theater_screen")
T("screen", "screen", CX, -14.85, 0, 2.02)

add("phonograph", [ # On its own cabinet, with the cylinders on a shelf inside
    s(.46, .05, .42, 0, 0, 0, DARK), *[b(.05, .8, .05, sx * .2, .05, sz * .18, OAK) for sx in (-1, 1) for sz in (-1, 1)], b(.46, .03, .42, 0, .52, 0, OAK), b(.46, .32, .02, 0, .52, -.2, OAK), hit(.46, .9, .42, 0, 0, 0),
    b(.48, .04, .44, 0, .85, 0, OAK, r=.008), b(.46, .4, .42, 0, .05, 0, OAK), b(.38, .3, .01, 0, .1, .212, DARK), b(.34, .26, .014, 0, .12, .213, OAK, r=.004),
    b(.36, .14, .24, 0, .89, .02, "#6a3d1e r0.3", r=.008), b(.38, .02, .26, 0, .89, .02, DARK, r=.005), b(.37, .015, .25, 0, 1.03, .02, DARK, r=.004), b(.2, .035, .003, 0, .945, .142, GILT, r=.001),
    b(.02, .05, .03, -.085, 1.04, .03, BRASS, r=.004), b(.02, .05, .03, .115, 1.04, .03, BRASS, r=.004), cyl(.012, .24, .02, .98, .075, STEEL, turn=[0, 0, 90]),
    tube([[-.1, 1.04, -.1], [-.1, 1.34, -.13], [-.08, 1.46, -.08], [-.04, 1.44, .0]], .006, IRON), # A crane for the horn
    lathe([[.012, 0], [.018, .1], [.03, .22], [.052, .32], [.09, .4], [.145, .45], [.19, .47], [.195, .465], [.147, .443], [.093, .392], [.055, .312], [.033, .21], [.0, .1]], .02, 1.0, .3, "#b58a3e r0.2 m0.9", 28, turn=[58, 0, 0]), tube([[.02, 1.13, .03], [.02, 1.14, .08], [.02, 1.13, .13]], .012, BRASS),
], script="hospital/theater_phonograph")
T("phonograph", "phonograph", -16.45, -12.75, 90)

table = [b(1.95, .07, .62, 0, .74, 0, "#8a6a48 r0.7", r=.012), hit(1.95, .1, .62, 0, .71, 0), hit(1.8, .7, .3, 0, 0, 0), *[b(.09, .74, .09, sx * .86, 0, sz * .23, "#7a5a3c r0.75", r=.01) for sx in (-1, 1) for sz in (-1, 1)], b(1.66, .1, .03, 0, .62, .24, "#7a5a3c r0.75"), b(1.66, .1, .03, 0, .62, -.24, "#7a5a3c r0.75"),
         b(.03, .1, .43, .86, .62, 0, "#7a5a3c r0.75"), b(.03, .1, .43, -.86, .62, 0, "#7a5a3c r0.75"), b(1.66, .05, .05, 0, .3, 0, "#7a5a3c r0.75"), b(.05, .05, .43, .86, .3, 0, "#7a5a3c r0.75"), b(.05, .05, .43, -.86, .3, 0, "#7a5a3c r0.75"),
         b(.34, .09, .3, -.72, .81, 0, "#c9b88e r0.95", r=.04), b(.52, .02, .5, .55, .81, 0, LINEN, r=.008), b(.5, .02, .48, .55, .828, .005, "#d8d4c4 r0.95", r=.008), *[b(.004, .001, .6, -.4 + i * .17, .8105, 0, "#5a4028 r0.9") for i in range(6)]]
add("table", table, script="hospital/theater_table")
T("table", "table", CX, -13.02)

add("washstand", [
    s(.62, .05, .46, 0, .74, 0, OAK, r=.01), *[lathe([[0, 0], [.024, 0], [.028, .06], [.018, .12], [.026, .35], [.03, .6], [.024, .74], [0, .74]], sx * .25, 0, sz * .17, DARK, 10) for sx in (-1, 1) for sz in (-1, 1)], b(.56, .025, .4, 0, .2, 0, OAK), b(.62, .3, .02, 0, .79, -.22, OAK, r=.006),
    hit(.62, .8, .46, 0, 0, 0), tube([[-.36, .5, -.14], [-.36, .5, .14]], .01, BRASS), tube([[-.29, .5, -.14], [-.36, .5, -.14]], .008, BRASS), tube([[-.29, .5, .14], [-.36, .5, .14]], .008, BRASS), b(.012, .42, .2, -.373, .1, 0, LINEN, r=.004), b(.012, .3, .2, -.347, .21, 0, LINEN, r=.004), b(.014, .03, .2, -.373, .15, 0, "#17307f r0.9"),
    lathe([[0, 0], [.09, 0], [.1, .012], [.15, .06], [.185, .115], [.21, .125], [.207, .131], [.178, .121], [.142, .066], [.09, .02], [0, .018]], .08, .79, .02, "#ece9de r0.12", 32), lathe([[.1775, .12], [.1835, .117], [.1855, .121], [.178, .125]], .08, .79, .02, COBALT, 32),
    lathe([[0, 0], [.10, 0], [.11, .02], [.12, .2], [.128, .24], [.122, .24], [.11, .02], [0, .012]], -.1, .225, 0, ENAMEL_WORN, 20), tube([[-.222, .44, 0], [-.19, .56, 0], [-.1, .6, 0], [-.01, .56, 0], [.022, .44, 0]], .004, IRON),
    lathe([[0, 0], [.045, 0], [.05, .012], [.045, .02], [0, .02]], -.22, .79, .12, "#ece9de r0.15", 16), b(.055, .022, .035, -.22, .806, .12, "#c8a86a r0.4", r=.01),
], script="hospital/theater_wash")
T("washstand", "washstand", -15.65, -14.5, 0)

add("board", [ # A slate on an easel
    b(.045, 1.95, .03, -.52, 0, .0, OAK, turn=[-6, 0, -5]), b(.045, 1.95, .03, .52, 0, .0, OAK, turn=[-6, 0, 5]), b(.04, 1.8, .03, 0, 0, -.42, OAK, turn=[14, 0, 0]), b(1.24, .05, .09, 0, .66, .07, OAK, r=.008), b(.9, .04, .03, 0, 1.76, -.07, OAK),
    b(1.3, .9, .035, 0, .7, .03, DARK, turn=[-6, 0, 0]), hit(1.2, 1.7, .3, 0, 0, -.05), cyl(.014, .08, -.35, .715, .1, "#f0ece0 r0.9", turn=[0, 0, 90]), cyl(.014, .05, -.24, .715, .105, "#e0b8a8 r0.9", turn=[0, 0, 86]), b(.14, .045, .06, .38, .71, .09, "#8a7a60 r0.95", r=.015),
], script="hospital/theater_board")
T("board", "board", -11.42, -14.3, -14)

ribs_y = [b(.03, 1.98, .03, sx * .37, .16, sz * .3, OAK) for sx in (-1, 1) for sz in (-1, 1)]
add("bones", [s(.8, .16, .66, 0, 0, 0, OAK, r=.01), *ribs_y, b(.8, .1, .66, 0, 2.1, 0, OAK, r=.01), b(.7, .03, .56, 0, 2.2, 0, DARK, r=.008), b(.71, 1.94, .008, 0, .16, -.3, "#241510 r0.8"), b(.006, 1.94, .57, -.37, .16, 0, GLASS), b(.006, 1.94, .57, .37, .16, 0, GLASS), hit(.8, 2.2, .06, 0, 0, -.3), hit(.05, 2.2, .66, -.38, 0, 0), hit(.05, 2.2, .66, .38, 0, 0), hit(.7, 1.9, .3, 0, .1, -.1),
             b(.36, .06, .006, 0, .05, .332, GILT, r=.002), tube([[0, .16, -.2], [0, 1.72, -.2], [0, 1.78, -.17], [0, 1.77, -.06], [0, 1.72, -.02]], .009, IRON)], script="hospital/theater_bones")
T("bones", "bones", -10.55, -13.35, -90)

add("coat", [b(.7, .1, .025, 0, 0, .0125, OAK, r=.006), *[tube([[x, .05, .02], [x, .04, .08], [x, .07, .1]], .007, BRASS) for x in (-.25, 0, .25)], *[sph(.02, .02, .02, x, .066, .1, BRASS, 8) for x in (-.25, 0, .25)]], script="hospital/theater_coat")
T("coat", "coat", -16.5, -14.85, 0, .42)

models_table = [s(1.72, .05, .5, 0, .8, 0, OAK, r=.01), *[lathe([[0, 0], [.03, 0], [.035, .08], [.022, .15], [.032, .45], [.036, .68], [.03, .8], [0, .8]], sx * .76, 0, sz * .17, DARK, 12) for sx in (-1, 1) for sz in (-1, 1)], b(1.6, .1, .4, 0, .7, 0, OAK), hit(1.72, .85, .5, 0, 0, 0), b(1.5, .03, .36, 0, .2, 0, OAK),
                *[b(w, h, .26, x, .23, 0, m, r=.006) for w, h, x, m in ((.34, .24, -.5, "#5a4632 r0.8"), (.3, .2, -.12, "#4a5a78 r0.8"), (.4, .28, .36, "#6a3a2a r0.8"))], *[b(.14, .06, .004, x, .3, .133, CARD) for x in (-.5, -.12, .36)]]
add("models_table", models_table)
for kind in ("eye", "flower", "heart"):
    add("model_" + kind, [lathe([[0, 0], [.11, 0], [.115, .012], [.105, .024], [.04, .034], [.018, .06], [.014, .12], [0, .122]], 0, 0, 0, "#2a1710 r0.3", 24)], script="hospital/theater_model")
    T("model_" + kind, "model_" + kind, -19.52, {"flower": -4.15, "eye": -4.72, "heart": -5.29}[kind], 90, .85, what=kind)
T("models_table", "models_table", -19.55, -4.72, 90)
add("tools", [s(.56, .03, .36, 0, .77, 0, OAK, r=.008), tube([[-.24, 0, .15], [.24, .77, -.15]], .014, DARK), tube([[.24, 0, .15], [-.24, .77, -.15]], .014, DARK), tube([[-.24, 0, -.15], [.24, .77, .15]], .014, DARK), tube([[.24, 0, -.15], [-.24, .77, .15]], .014, DARK), hit(.54, .8, .34, 0, 0, 0),
              b(.48, .11, .27, 0, .8, 0, "#4a1e10 r0.2", r=.006), b(.444, .004, .234, 0, .9075, 0, "#2a0c20 r0.95"), b(.06, .03, .006, 0, .872, .136, BRASS, r=.002), *[b(.03, .115, .03, sx * .228, .798, sz * .123, BRASS, r=.004) for sx in (-1, 1) for sz in (-1, 1)]], script="hospital/theater_tools")
T("tools", "tools", -16.6, -13.72, 90)

# --- The gallery: a small museum

SHELVES = (.7, 1.12, 1.54)


def cabinet(things):
    out = [s(1.3, .08, .42, 0, 0, -.01, DARK), s(1.26, .58, .4, 0, .08, -.01, OAK), *[b(.53, .42, .012, sx * .3, .16, .192, DARK) for sx in (-1, 1)], *[b(.47, .36, .02, sx * .3, .19, .192, OAK, r=.007) for sx in (-1, 1)],
           s(1.3, .04, .43, 0, .66, -.005, POLISHED, r=.006), b(1.26, 1.34, .02, 0, .68, -.2, "#2e3c5c r0.95"), s(.05, 1.34, .4, -.605, .68, -.01, OAK), s(.05, 1.34, .4, .605, .68, -.01, OAK), s(1.26, .15, .4, 0, 2.0, -.01, OAK), b(1.36, .045, .46, 0, 2.15, 0, DARK, r=.01), b(1.3, .03, .43, 0, 2.195, 0, OAK, r=.01),
           hit(1.2, 1.3, .1, 0, .7, .0)]
    out += [b(1.17, .014, .32, 0, y - .014, -.03, "glass" if i else OAK) for i, y in enumerate(SHELVES)]
    return out + things


def stethoscope(x, y, z, tall, wide, mat):
    return lathe([[0, 0], [wide, 0], [wide, .008], [.012, .045], [.0085, .06], [.0085, tall - .03], [.012, tall - .02], [wide * 1.15, tall - .012], [wide * 1.15, tall], [0, tall]], x, y, z, mat, 16)


CEDAR, BOX_WOOD, TIN = "#7a3a1e r0.45", "#c8a058 r0.4", "#8a8880 r0.35 m0.7"
S0, S1, S2 = SHELVES
KEYS = [tube([[.17 + i * .035, S1 + .17, -.12], [.17 + i * .035 + (i - 1.5) * .012, S1 + .075, -.1]], .0035, BRASS, sides=6) for i in range(4)] + [b(.018, .014, .004, .179 + i * .035 + (i - 1.5) * .012, S1 + .072, -.1, BRASS) for i in range(4)]
add("case_listening", cabinet([
    lathe([[.0, 0], [.012, 0], [.014, .1], [.022, .17], [.05, .23], [.075, .25], [.072, .25], [.048, .235], [.018, .172], [0, .02]], -.42, S2 + .03, -.06, TIN, 20, turn=[0, 0, 62]), lathe([[0, 0], [.009, 0], [.011, .05], [.03, .1], [.052, .115], [.049, .115], [.028, .104], [0, .02]], -.24, S2, -.11, "#1c1a19 r0.3", 18),
    tube([[-.02, S2 + .02, -.08], [.06, S2 + .02, .0], [.16, S2 + .02, -.1], [.27, S2 + .02, -.02], [.36, S2 + .02, -.09]], .011, "#6a2a1a r0.9"), lathe([[.0, 0], [.03, 0], [.033, .01], [.01, .05], [0, .05]], -.03, S2, -.09, "#1c1a19 r0.3", 14), lathe([[0, 0], [.012, 0], [.009, .04], [0, .05]], .37, S2, -.09, BOX_WOOD, 12),
    stethoscope(-.5, S1, -.08, .18, .022, CEDAR), stethoscope(-.38, S1, -.09, .22, .019, BOX_WOOD), stethoscope(-.27, S1, -.07, .16, .024, "#3a1e14 r0.4"), stethoscope(-.17, S1, -.1, .19, .02, CEDAR),
    cyl(.05, .012, .32, S1 + .05, -.07, "#c9973a r0.2 m0.9", turn=FLAT), cyl(.043, .004, .32, S1 + .0535, -.062, "#f2eee0 r0.4", turn=FLAT), b(.002, .018, .002, .32, S1 + .056, -.058, IRON), b(.013, .002, .002, .326, S1 + .056, -.058, IRON), b(.012, .1, .03, .32, S1, -.095, DARK, r=.003), tube([[.32, S1 + .085, -.07], [.36, S1 + .06, -.06], [.42, S1 + .006, -.05], [.46, S1 + .006, -.09], [.41, S1 + .006, -.12]], .0022, BRASS),
    b(.016, .012, .2, -.12, S0 + .005, -.08, BOX_WOOD, r=.004, turn=[0, 70, 0]), b(.03, .022, .06, -.215, S0, -.114, "#1c1a19 r0.6", r=.008, turn=[0, -20, 0]), lathe([[0, 0], [.042, 0], [.044, .01], [.03, .04], [.022, .055], [.01, .06], [.008, .075], [.014, .09], [.01, .13], [0, .14]], .4, S0, -.09, BRASS, 18),
    b(.16, .03, .11, .16, S0, -.09, "#4a2a18 r0.5", r=.004, turn=[0, 8, 0]), b(.155, .02, .1, .16, S0 + .03, -.09, "#17307f r0.6", r=.003, turn=[0, -5, 0]),
]), script="hospital/theater_case")


def spectacles(x, y, z, color, turn):
    a = math.radians(turn)
    def r(px, pz): return [x + px * math.cos(a) + pz * math.sin(a), z - px * math.sin(a) + pz * math.cos(a)]
    out = []
    for e in (-1, 1):
        cx, cz = r(e * .031, 0)
        out += [lathe([[.019, -.0015], [.022, 0], [.019, .0015]], cx, y + .022, cz, color, 16, turn=[90, 0, 0]), tube([[r(e * .052, 0)[0], y + .024, r(e * .052, 0)[1]], [r(e * .055, -.06)[0], y + .02, r(e * .055, -.06)[1]], [r(e * .054, -.1)[0], y + .004, r(e * .054, -.1)[1]]], .0015, color, sides=5)]
    return out + [tube([[r(-.011, 0)[0], y + .026, r(-.011, 0)[1]], [r(0, .001)[0], y + .031, r(0, .001)[1]], [r(.011, 0)[0], y + .026, r(.011, 0)[1]]], .0015, color, sides=5)]


pairs = [q for i in range(8) for q in spectacles(-.5 + (i % 4) * .125 + (.03 if i > 3 else 0), S2, .02 - .13 * (i // 4), [BRASS, "#2a2422 r0.4", STEEL, "#6a3a1a r0.35"][(i * 3) % 4], (i * 37) % 24 - 12)]
add("case_looking", cabinet([
    *pairs, lathe([[.05, -.005], [.058, 0], [.05, .005]], .36, S2 + .095, -.08, BRASS, 24, turn=[90, 0, 0]), cyl(.1, .005, .36, S2 + .0925, -.08, "#c8d8e0 r0.03 a0.3", turn=FLAT), lathe([[0, 0], [.012, .0], [.014, .02], [.007, .04], [0, .042]], .36, S2, -.08, DARK, 12),
    lathe([[0, 0], [.055, 0], [.06, .01], [.075, .06], [.078, .12], [.06, .165], [.055, .17], [.062, .178], [0, .178]], -.36, S1, -.07, "#ece9de r0.15", 26), lathe([[.0765, .05], [.079, .06], [.081, .115], [.0785, .125]], -.36, S1, -.07, COBALT, 26), lathe([[0, .0], [.066, 0], [.066, .012], [.02, .04], [.012, .05], [.016, .062], [0, .07]], -.36, S1 + .178, -.07, "#ece9de r0.15", 22), *[sph(.006, .006, .006, -.36 + .03 * math.cos(i * 1.05), S1 + .2, -.07 + .03 * math.sin(i * 1.05), IRON, 6) for i in range(6)],
    lathe([[0, 0], [.03, 0], [.045, .03], [.05, .06], [.046, .062], [.0, .055]], .12, S1, -.07, "#ece9de r0.12", 22), tube([[.165, S1 + .03, -.07], [.2, S1 + .05, -.07], [.215, S1 + .075, -.07]], .009, "#ece9de r0.12"), tube([[.08, S1 + .05, -.07], [.06, S1 + .055, -.07], [.055, S1 + .035, -.07], [.075, S1 + .018, -.07]], .005, "#ece9de r0.12"), b(.08, .006, .03, .11, S1 + .058, -.05, "#ece9de r0.12", r=.002),
    b(.24, .025, .15, .43, S1, -.08, "#6a2e18 r0.3", r=.005), *[tube([[.33 + i * .017, S1 + .03, -.14], [.33 + i * .017, S1 + .03, -.03]], .0055, BRASS, sides=6) for i in range(12)], b(.23, .025, .05, .43, S1 + .04, -.07, "#6a2e18 r0.3", r=.006, turn=[0, 4, 0]),
    b(.32, .02, .04, -.3, S0, -.08, "#3a2418 r0.5", r=.004), tube([[-.42, S0 + .026, -.08], [-.19, S0 + .026, -.08]], .005, "#e0e8ec r0.05 a0.6", sides=8), sph(.022, .015, .015, -.44, S0 + .019, -.08, "#b8bcc0 r0.1 m0.9", 10), tube([[-.42, S0 + .026, -.08], [-.31, S0 + .026, -.08]], .002, "#b8bcc0 r0.1 m0.9", sides=5),
    b(.34, .012, .07, .3, S0 + .02, -.13, BOX_WOOD, r=.004, turn=[0, 6, 0]), b(.34, .012, .07, .29, S0 + .004, -.12, BOX_WOOD, r=.004, turn=[0, -4, 0]), b(.18, .01, .05, .34, S0, -.03, "#d8b878 r0.5", r=.003, turn=[0, 10, 0]), *[tube([[.31, S0 + .012, -.03], [.32, S0 + .012, -.042], [.345, S0 + .012, -.044], [.36, S0 + .012, -.052], [.365, S0 + .012, -.042], [.352, S0 + .012, -.036], [.352, S0 + .012, -.02]], .0014, "#5a3a24 r0.8", sides=5)],
]), script="hospital/theater_case")
add("case_sleeping", cabinet([
    b(.3, .02, .16, -.32, S2, -.08, "#5a2614 r0.35", r=.005), sph(.13, .13, .13, -.37, S2 + .02, -.08, "#cfe0e8 r0.03 a0.4", 20), sph(.075, .055, .075, -.37, S2 + .03, -.08, "#c8a868 r1", 12), lathe([[.0, 0], [.02, 0], [.022, .02], [.014, .03], [0, .032]], -.37, S2 + .142, -.08, BRASS, 14), tube([[-.31, S2 + .1, -.08], [-.27, S2 + .13, -.07], [-.23, S2 + .13, -.05], [-.21, S2 + .1, -.03], [-.215, S2 + .06, -.02]], .009, "#1c1a19 r0.6"), lathe([[.0, 0], [.012, 0], [.02, .02], [.042, .045], [.038, .046], [0, .01]], -.215, S2 + .02, -.02, BRASS, 16),
    lathe([[0, 0], [.05, 0], [.052, .012], [.02, .02], [.018, .05], [0, .05]], .3, S2, -.08, "#ece9de r0.15", 18), lathe([[.022, 0], [.04, .03], [.045, .07], [.035, .11], [.02, .13], [.018, .13], [.033, .108], [.043, .07], [.038, .032], [.02, .003]], .3, S2 + .05, -.08, "#fff0d0 r0.3 g0.5 a0.7", 18), cyl(.016, .05, .3, S2 + .05, -.08, "#f0ead8 r0.6"),
    lathe([[0, 0], [.055, 0], [.06, .008], [.062, .2], [.05, .235], [.0, .24]], -.36, S1 + .062, -.08, "#b88a50 r0.3", 22, turn=[0, 0, 90]), lathe([[.0615, .0], [.063, .005], [.063, .06], [.0615, .065]], -.31, S1 + .062, -.08, "#e0d0a8 r0.3", 22, turn=[0, 0, 90]), lathe([[0, 0], [.013, 0], [.013, .02], [.008, .028], [0, .03]], -.36, S1 + .118, -.08, DARK, 10),
    b(.22, .02, .02, .22, S1 + .19, -.14, DARK, r=.004), b(.02, .2, .02, .12, S1, -.14, DARK, r=.004), b(.02, .2, .02, .32, S1, -.14, DARK, r=.004), lathe([[.05, -.003], [.055, 0], [.05, .003]], .222, S1 + .14, -.125, BRASS, 24, turn=[80, 0, 0]), *KEYS,
    b(.34, .09, .24, -.3, S0, -.08, "#e6ddc4 r1", r=.044), *[b(.004, .002, .2, -.3 + i * .05, S0 + .0895, -.08, "#17307f r1") for i in range(-2, 3)],
    *[q for i in (0, 1) for q in (b(.075, .016, .2, .3 + i * .1, S0, -.07, "#5a5a62 r1", r=.007, turn=[0, 6 - i * 12, 0]), sph(.08, .06, .11, .3 + i * .1, S0 + .006, -.02, "#5a5a62 r1", 12))],
]), script="hospital/theater_case")
T("case_listening", "case_listening", -12.0, -3.38, 180, holds="listening", title="LISTENING")
T("case_looking", "case_looking", -7.38, -9.4, -90, holds="looking", title="LOOKING")
T("case_sleeping", "case_sleeping", -19.62, -8.5, 90, holds="sleeping", title="SLEEPING")

add("chest", [s(.96, .09, .4, 0, 0, 0, DARK), s(.94, .56, .38, 0, .09, 0, OAK), *[b(.42, .44, .012, sx * .225, .15, .186, DARK) for sx in (-1, 1)], *[b(.36, .38, .02, sx * .225, .18, .186, OAK, r=.007) for sx in (-1, 1)], s(1.0, .035, .43, 0, .65, .01, POLISHED, r=.008),
              hit(.94, .8, .36, 0, .68, -.02), b(.94, .8, .02, 0, .68, -.18, OAK), b(.035, .8, .39, -.4525, .68, 0, OAK), b(.035, .8, .39, .4525, .68, 0, OAK), *[b(.022, .8, .37, x, .68, 0, DARK) for x in (-.142, .142)], *[b(.88, .018, .37, 0, 1.36 - .0935 - .009 - i * .187 + .187, 0, DARK) for i in range(5)], b(1.0, .05, .44, 0, 1.47, .005, OAK, r=.012),
              *[q for i, (x, h, d) in enumerate(((-.34, .2, .1), (-.2, .15, .08), (-.08, .24, .11), (.08, .17, .09), (.22, .21, .1), (.35, .14, .08))) for q in (lathe([[0, 0], [d / 2, 0], [d / 2 + .003, .008], [d / 2 + .003, h * .68], [d / 3, h * .8], [d / 3, h * .86], [d / 2.5, h * .88], [0, h * .88]], x, 1.52, -.02, ["#1b3fb0 r0.08 a0.8", "#ece9de r0.15", "#1b3fb0 r0.08 a0.8", "#6a4010 r0.1 a0.85"][i % 4], 18), lathe([[0, 0], [d / 5, 0], [d / 3.4, .02], [d / 5, .045], [0, .05]], x, 1.52 + h * .88, -.02, "#c8d0d8 r0.1 a0.7" if i % 4 != 1 else "#ece9de r0.15", 12), b(d * .7, h * .28, .004, x, 1.52 + h * .22, -.02 + d / 2 + .002, CARD))]], script="hospital/theater_chest")
T("chest", "chest", -19.63, -6.65, 90)

add("portrait", [b(1.06, 1.25, .02, 0, -.625, .012, "#3a2408 r0.6"), *[b(1.1, .11, .05, 0, s_ * .575 - .055, .03, GILT, r=.02) for s_ in (-1, 1)], *[b(.11, 1.26, .05, s_ * .485, -.63, .03, GILT, r=.02) for s_ in (-1, 1)],
                 *[b(.9, .018, .06, 0, s_ * .522 - .009, .03, "#e0b45a r0.25 m0.85", r=.006) for s_ in (-1, 1)], *[b(.018, 1.06, .06, s_ * .433, -.53, .03, "#e0b45a r0.25 m0.85", r=.006) for s_ in (-1, 1)], *[lathe([[0, 0], [.05, .004], [.06, .012], [.04, .02], [.02, .03], [0, .032]], sx * .485, sz * .575 - .016, .06, "#e0b45a r0.25 m0.85", 12, turn=FLAT) for sx in (-1, 1) for sz in (-1, 1)],
                 b(.5, .06, .012, 0, -.62, .058, "#c9973a r0.3 m0.8", r=.004)], script="hospital/theater_portrait")
T("portrait", "portrait", -17.35, -3.15, 180, 1.62)

add("book", [b(.62, .035, .46, 0, 1.07, 0, OAK, r=.008, turn=[24, 0, 0]), b(.62, .04, .025, 0, .985, .215, OAK, r=.006), lathe([[0, 0], [.2, 0], [.21, .03], [.12, .06], [.05, .1], [.04, .2], [.055, .3], [.035, .5], [.05, .8], [.07, .95], [.09, 1.02], [0, 1.04]], 0, 0, 0, OAK, 18), hit(.36, 1.0, .36, 0, 0, 0),
             b(.54, .02, .38, 0, 1.095, 0, "#17307f r0.7", r=.004, turn=[24, 0, 0]), b(.262, .014, .355, -.133, 1.109, .003, CARD, r=.005, turn=[24, 0, 1.6]), b(.262, .014, .355, .133, 1.109, .003, CARD, r=.005, turn=[24, 0, -1.6]),
             cyl(.05, .04, .27, 1.15, -.16, "#1b2036 r0.1"), tube([[.27, 1.18, -.16], [.3, 1.3, -.19], [.33, 1.38, -.2]], .004, "#e8dcc0 r0.8")], script="hospital/theater_book")
T("book", "book", -15.95, -4.15, -135)

add("donate", [s(.5, .06, .38, 0, 0, 0, DARK), s(.44, .84, .32, 0, .06, 0, OAK), b(.36, .66, .012, 0, .14, .16, DARK), b(.3, .6, .02, 0, .17, .16, OAK, r=.007), s(.5, .1, .38, 0, .9, 0, POLISHED, r=.01), b(.16, .045, .006, 0, .97, .144, CARD), hit(.42, .5, .3, 0, 1.0, 0),
               b(.4, .012, .28, 0, 1.0, 0, "#17307f r0.8"), *[b(.018, .45, .018, sx * .2, 1.0, sz * .14, BRASS) for sx in (-1, 1) for sz in (-1, 1)], b(.42, .05, .3, 0, 1.45, 0, OAK, r=.008), *[b(.385, .44, .003, 0, 1.005, sz * .142, GLASS) for sz in (-1, 1)], b(.003, .44, .265, -.202, 1.005, 0, GLASS), b(.003, .44, .265, .202, 1.005, 0, GLASS), b(.05, .008, .012, .15, 1.5, .1, BRASS), b(.004, .004, .02, .15, 1.504, .1, IRON),
               # The little bed, and the rails the coin runs down
               b(.2, .012, .09, .005, 1.135, 0, "#ece9de r0.3", r=.004), b(.19, .02, .08, .005, 1.147, 0, "#e9e5d8 r1", r=.009), b(.045, .02, .07, -.075, 1.158, 0, "#ffffff r1", r=.009), b(.1, .012, .085, .05, 1.163, 0, "#17307f r0.9", r=.005), *[tube([[x, 1.09, z], [x, 1.09 + h, z]], .003, BRASS, sides=6) for x, h in ((-.097, .16), (.107, .11)) for z in (-.043, .043)], tube([[-.097, 1.25, -.043], [-.097, 1.262, 0], [-.097, 1.25, .043]], .003, BRASS, sides=6), tube([[.107, 1.2, -.043], [.107, 1.21, 0], [.107, 1.2, .043]], .003, BRASS, sides=6),
               tube([[-.16, 1.01, -.03], [-.16, 1.25, -.03], [-.15, 1.28, -.03], [-.135, 1.275, -.03]], .003, BRASS, sides=6), tube([[.17, 1.345, .1], [-.14, 1.305, .1]], .0025, BRASS, sides=5), tube([[-.15, 1.275, .1], [.14, 1.235, .1]], .0025, BRASS, sides=5), b(.39, .43, .004, 0, 1.01, -.136, "#26407a r0.9"), *[sph(.008, .008, .004, x, y, -.132, "#ffe08a r0.4 g0.6", 6) for x, y in ((-.12, 1.36), (-.03, 1.4), (.06, 1.34), (.13, 1.39), (.02, 1.3), (-.16, 1.3))]], script="hospital/theater_donate")
T("donate", "donate", -13.2, -3.45, 180)

lattice = []
for k in range(4):
    y0 = .93 + k * .115
    lattice += [b(.4, .008, .4, .5, y0 + .107, 0, "#5a5f66 r0.4 m0.6")] + [b(.01, .115, .01, .5 + sx * .19, y0, sz * .19, "#5a5f66 r0.4 m0.6") for sx in (-1, 0, 1) for sz in (-1, 0, 1) if sx or sz]
add("moving", [s(1.86, .05, .66, 0, .84, 0, OAK, r=.01), *[lathe([[0, 0], [.03, 0], [.036, .08], [.022, .15], [.034, .45], [.038, .7], [.03, .84], [0, .84]], sx * .82, 0, sz * .24, DARK, 12) for sx in (-1, 1) for sz in (-1, 1)], b(1.74, .12, .55, 0, .72, 0, OAK), hit(1.86, .88, .66, 0, 0, 0),
               b(1.76, .04, .58, 0, .89, 0, DARK, r=.006), b(.5, .012, .5, -.56, .92, 0, "#8a8478 r0.95"), b(.12, .014, .56, -.24, .92, 0, "#4a4844 r0.95"), b(.42, .012, .42, 0.02, .92, -.03, "#a08a60 r1"), b(.24, .045, .006, 0, .93, .298, CARD), *[b(.006, .03, .006, -.75 + i * .1, .93, .26, IRON) for i in range(5)], b(.42, .004, .004, -.55, .955, .26, IRON),
               *[q for x, z in ((-.77, -.2), (-.33, .2)) for q in (tube([[x, .93, z], [x, 1.0, z]], .005, "#5a4028 r0.9", sides=5), sph(.08, .09, .08, x, .98, z, "#5a7040 r1", 10))], *lattice, b(.5, .012, .5, .5, .92, 0, "#6a6e74 r0.8"), *[hit(.36, .5, .4, .5, .93, 0)],
               b(.17, .03, .06, -.12, .94, .19, "#7a2418 r0.6", r=.005), *[cyl(.034, .008, -.17 + i * .1, .934, .19 + sz * .033, IRON, turn=FLAT) for i in range(2) for sz in (-1, 1)]], script="hospital/theater_moving")
T("moving", "moving", -10.0, -3.52, 180)

add("rope", [cyl(.1, .02, 0, 0, 0, BRASS), lathe([[.012, 0], [.03, .01], [.034, .03], [.02, .05], [0, .052]], 0, -.05, 0, BRASS, 14)], script="hospital/theater_rope")
T("rope", "rope", -19.35, -11.2, 0, 3.46)
add("bench", [s(1.5, .045, .4, 0, .42, 0, OAK, r=.012), *[prism([[-.17, 0], [-.1, 0], [-.06, .06], [.06, .06], [.1, 0], [.17, 0], [.15, .42], [-.15, .42]], .045, x, 0, 0, DARK, turn=[0, 90, 0]) for x in (-.6, .6)], b(1.2, .08, .03, 0, .28, 0, DARK), hit(1.3, .4, .3, 0, 0, 0)], seats=[seat(-.4, .465, 0, w=.6, d=.6), seat(.4, .465, 0, w=.6, d=.6)])
for id, x in (("west", -15.4), ("east", -11.6)):
    T("bench_" + id, "bench", x, -6.75, 180)
T("sign_south", "hospital_sign", -15, -3.15, 180, 2.32, text="NIGHT ROOM", height=.075)
T("sign_east", "hospital_sign", -7.15, -6, -90, 2.32, text="SURGERY", height=.075)
T("speaker", "hospital_speaker", -11.0, -3.15, 180, 2.32)
T("clock", "hospital_clock", -7.15, -7.05, -90, 2.1)
add("program", [b(.3, .012, .22, 0, 0, 0, BRASS, r=.004)])
for id, x, z, yaw, h, text in (("program", -12.85, -10.665, 180, .118, "program"), ("notice", -14.05, -3.17, 180, 1.45, "notice"), ("move", -10.0, -3.17, 180, 2.02, "moved")):
    PROPS.append(P("theater_paper_" + id, "document", x, z, yaw, h - ground(z), text="hospital_theater/" + text, **({} if id == "program" else {"standing": True})))

def used(name, node):
    return {**view(name, -14, -9, 0), "station": f"Generated/Props/{node}/Station", "use": True}


VIEWS += [
    view("theater_door", -15, -3.9, -20, -8), view("theater_row", -11.2, -8.9, 25, -14, y=1.2), view("theater_up", -13.5, -10.9, 0, 58, y=.3), view("theater_pit_back", -13.5, -14.4, 180, 12, y=.32),
    view("theater_museum", -12.8, -7.4, 160, -4), view("theater_case", -12.0, -4.6, 180, -8), view("theater_phonograph", -15.3, -12.4, 78, -14, y=.32),
    used("theater_lantern_used", "TheaterLantern"), used("theater_model_used", "TheaterModelFlower"), used("theater_moving_used", "TheaterMoving"),
    {**used("theater_plate", "TheaterLantern"), "call": ["show_off", 2, False]}, {**used("theater_moon", "TheaterLantern"), "call": ["show_off", 5, True]}, view("theater_lit", -15, -3.9, -20, -8), view("theater_lit_pit", -11.3, -14.4, 155, 8, y=.32),
]
