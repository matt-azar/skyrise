"""The still parts of the waterworks and the footings: vaults, portals, quays, bridges,
columns, the chamber, furniture, and the entries of everything that has a script.
basement_deep.py imports it and calls write()."""
import copy
from basement_kit import *

K = {}
IRON, RUST, BRASS = "#2b3131 r0.5 m0.35", "#4a352b r0.8 m0.2", "#7d6a45 r0.38 m0.7"
WOOD, OLDWOOD = "deep_wood_own", "deep_wood"
BRICK, VAULT, STONE, FLAGS, DRY, ROCK, PALE = "deep_brick", "deep_vault", "deep_ashlar", "deep_flags", "deep_dry", "deep_rock", "deep_dressed"
WATERLINE = "#20261f r0.35"


def tag(*v): return "_".join(str(int(round(abs(x) * 100))) + ("n" if x < 0 else "") for x in v)
def add(name, *a, **k):
    K[name] = prop(*a, **k); return name
def ellipse(w, spring, rise, n=14): return [[-w / 2 * math.cos(math.pi * i / n), spring + rise * math.sin(math.pi * i / n)] for i in range(n + 1)]


def barrel(w, spring, rise, long, ribs, mat, foot, rib=0.0):
    """A length of vault along z, with an arch on pillars. rib is how far that stands from the middle."""
    name = f"deep_vault_{tag(w, spring, rise, long, foot)}_{mat[-4:]}{'_r' if ribs else ''}{tag(rib) if ribs and rib else ''}"
    if name in K: return name
    arch = ellipse(w, spring, rise, 16)
    outer = [[p[0] * (1 + .12 / w), p[1] + .06] for p in arch]
    parts = [prism(arch + outer[::-1], long, 0, 0, 0, mat)]
    if ribs:
        t, k = .2, .26
        inner = ellipse(w - 2 * t, spring, rise - t, 16)
        trim = mat if mat == ROCK else BRICK
        parts.append(prism(inner + arch[::-1], .55, 0, 0, rib, trim))
        for s_ in (-1, 1):
            parts += [b(t, spring - foot - .16, .55, s_ * (w / 2 - t / 2), foot, rib, trim), b(t + .07, .16, .67, s_ * (w / 2 - t / 2 - .035), spring - .16, rib, STONE if mat != ROCK else mat)]
    return add(name, parts, merge=True)


def portal(w, h, spring, rise, wet, thick, mat):
    name = f"deep_portal_{tag(w, h, spring, rise, thick)}_{mat[-4:]}{'_w' + str(int(wet)) if wet else ''}"
    if name in K: return name
    foot = -3.0 if wet == 3 else -1.0 if wet else 0
    arch = ellipse(w, spring, rise, 12)
    trim = STONE if mat != STONE else PALE
    ring = [[p[0] * (w + .5) / w, spring + (p[1] - spring) * (rise + .27) / rise] for p in arch]
    hall = [[-w / 2, h], *arch, [w / 2, h]]
    face = ellipse(w - .04, spring, rise - .02, 12)  # The stones stand 2 cm proud of the wall, whose cut end would flicker through them.
    parts = [prism(hall, thick - .01, 0, 0, 0, mat), prism(face + ring[::-1], thick + .12, 0, 0, 0, trim),
             b(.3, .5, thick + .18, 0, spring + rise - .04, 0, trim), hit(w, h - spring - rise, thick, 0, spring + rise, 0)]
    for s_ in (-1, 1):
        parts += [s(.25, spring - foot, thick + .12, s_ * (w / 2 + .105), foot, 0, trim), b(.34, .13, thick + .2, s_ * (w / 2 + .1), spring - .13, 0, trim)]
    return add(name, parts, merge=True)


def shore(w, h, top):
    """A way through rock, held up by timber."""
    name = f"deep_shore_{tag(w, h, top)}"
    if name in K: return name
    return add(name, [s(w + .1, top - h, .2, 0, h, 0, ROCK), s(w + .5, .24, .42, 0, h - .24, 0, OLDWOOD), s(.2, h - .24, .36, -w / 2 - .06, 0, 0, OLDWOOD), s(.2, h - .24, .36, w / 2 + .06, 0, 0, OLDWOOD)], merge=True)


def quay(long):
    """The canal's side under a towpath. The front, at z = 0, faces +Z... the path is behind it."""
    long = round(long, 2); name = f"deep_quay_{tag(long)}"
    if name in K: return name
    return add(name, [s(long + .004, .94, .34, 0, -.95, -.17, BRICK), s(long + .008, .16, .42, 0, -.145, -.17, STONE), b(long, .13, .012, 0, -.47, .004, WATERLINE)], merge=False)


def bridge(span):
    """A humped footbridge along x, over a canal of this width. Boats pass under it."""
    name = f"deep_bridge_{tag(span)}"
    if name in K: return name
    half, top, long, n = span / 2, 1.34, span / 2 + 1.95, 16
    proud = 1 + .0025 / long  # The stone's ends stand a little out of the brick's.
    deck = lambda x: top * (.5 + .5 * math.cos(math.pi * min(1, abs(x) / long))) ** .82
    xs = [-long + 2 * long * i / n for i in range(n + 1)]
    up = [[x, max(.012, deck(x))] for x in xs]
    under = [[x, 1.02 - 1.0 * (1 - math.sqrt(max(0, 1 - (x / (half + .02)) ** 2)))] for x in [half * math.cos(math.pi * i / 12) for i in range(13)]]
    parts = [prism(up + [[long, 0], [half, 0]] + under + [[-half, 0], [-long, 0]], 1.5, 0, 0, 0, BRICK),
             prism([[p[0] * proud, p[1] + .02] for p in up] + [[p[0] * proud, max(0, p[1] - .06)] for p in up[::-1]], 1.604, 0, 0, 0, STONE)]
    for i in range(n):
        (xa, ya), (xb, yb) = up[i], up[i + 1]
        run_, a = math.hypot(xb - xa, yb - ya), math.degrees(math.atan2(yb - ya, xb - xa))
        parts.append(b(run_ + .02, .1, 1.6, (xa + xb) / 2, (ya + yb) / 2 + .02 - .1, 0, "none", solid=True, turn=[0, 0, a]))
    for z in (-.74, .74):
        for h_ in (.55, .95): parts.append(tube([[p[0], p[1] + h_, 0] for p in up[2:-2]], .022, IRON, 0, 0, z, 6))
        for i in range(2, n, 2): parts.append(cyl(.035, .96, up[i][0], up[i][1], z, IRON))
        for i in range(2, n - 2):
            xm = (up[i][0] + up[i + 1][0]) / 2; parts.append(hit(xs[1] - xs[0], 1.0, .05, xm, deck(xm) - .05, z))
    return add(name, parts, merge=True)


def slip(long, wide, drop):
    a = math.degrees(math.atan2(drop, long - .5)); flat = .5; r = math.hypot(drop, long - flat)
    x0, x1 = -long / 2, long / 2 - flat
    solid = b(r, .2, wide, (x0 + x1) / 2 + .1 * math.sin(math.radians(a)), -drop / 2 - .1 - .1 * math.cos(math.radians(a)), 0, "none", solid=True, turn=[0, 0, a])
    shape = prism([[x0, 0], [x1, drop], [long / 2, drop], [long / 2, 0]], wide, 0, -drop, 0, STONE)
    return [shape, solid, s(flat, drop, wide, long / 2 - flat / 2, -drop, 0, STONE), *[b(.05, .03, wide - .2, x0 + (i + .5) * (long - flat) / 7, -drop + (i + .5) * drop / 7, 0, VAULT, turn=[0, 0, a]) for i in range(7)]]


def scripted(name, script, boxes=None, **k): return add("deep_" + name, boxes, script=f"basement/deep/{script}", **k)


# ---- Lamps
add("deep_lamp_wall", [b(.09, .26, .02, 0, -.2, .01, IRON), tube([[0, -.06, .02], [0, -.1, .16], [0, -.02, .27]], .009, IRON, sides=6),
    lathe([[0, 0], [.06, 0], [.075, .03], [.07, .07], [.03, .08]], 0, -.04, .28, BRASS, 12), lathe([[.035, .04], [.052, .09], [.045, .16], [.03, .22]], 0, 0, .28, "#fff0d0 r0.1 a0.22", 12),
    lathe([[0, .05], [.017, .08], [.012, .12], [0, .165]], 0, 0, .28, "#ffb75c r1 g5", 10), lathe([[0, .3], [.09, .27], [.1, .262]], 0, 0, .28, IRON, 12), tube([[0, .28, .28], [0, .3, .1], [0, .05, .02]], .006, IRON, sides=5)], merge=True)
add("deep_lamp_hanging", [lathe([[0, -.09], [.09, -.09], [.11, -.05], [.1, 0], [.04, .012]], 0, 0, 0, BRASS, 14), lathe([[.045, 0], [.07, .07], [.06, .16], [.04, .24]], 0, 0, 0, "#fff0d0 r0.1 a0.22", 14),
    lathe([[0, .02], [.022, .06], [.015, .11], [0, .17]], 0, 0, 0, "#ffb75c r1 g5", 10), lathe([[.02, .4], [.05, .34], [.2, .27], [.21, .262]], 0, 0, 0, IRON, 18),
    tube([[-.11, -.04, 0], [-.13, .15, 0], [-.05, .36, 0]], .006, IRON, sides=5), tube([[.11, -.04, 0], [.13, .15, 0], [.05, .36, 0]], .006, IRON, sides=5), cyl(.014, 4, 0, .4, 0, IRON)], merge=True)
K["deep_lamp_hanging"]["boxes"][-1]["size"][1] = 1.35
K["deep_lamp_long"] = copy.deepcopy(K["deep_lamp_hanging"])  # For the pump hall, whose vault is higher.
K["deep_lamp_long"]["boxes"][-1]["size"][1] = 2.6
for kind in ("deep_lamp_hanging", "deep_lamp_long"): K[kind]["moves"] = True  # Kept out of the bake, or its cap throws a dark smudge on the ceiling.

# ---- Quay and slips
add("deep_quay_beam", [cyl(.2, 2.2, 0, 0, 0, IRON, True), lathe([[.22, 0], [.22, .12], [.13, .2], [.1, .3]], 0, 0, 0, IRON, 16), lathe([[.1, 0], [.14, .1], [.24, .22], [.24, .3]], 0, 1.95, 0, IRON, 16), b(.3, .24, 7.1, 0, 2.24, 0, IRON), b(.42, .05, 7.1, 0, 2.2, 0, IRON), b(.55, .1, 7.1, 0, 2.4, 0, STONE)], merge=True)
add("deep_slip", slip(2.6, 1.2, .95), merge=True); add("deep_slip_deep", slip(4.2, 1.3, 1.6), merge=True)

# ---- The cistern. Heights count from the rims.
POOL = (28, 26.4)
shell = [s(28.8, .4, 27.2, 0, -8.4, 0, VAULT), s(28.8, 7.05, .4, 0, -8, -13.4, VAULT), s(28.8, 7.05, .4, 0, -8, 13.4, VAULT), s(.4, 7.05, 26.4, 14.2, -8, 0, VAULT), s(28.2, .2, 26.6, 0, 5.0, 0, VAULT)]
add("deep_cistern_shell", shell)
# Around the glass, whose middle is 2.5 m below the rims and 8.8 m south of the pool's middle.
add("deep_cistern_port_wall", [s(.4, 7.05, 20.9, 0, -8, -2.75, VAULT), s(.4, 7.05, 3.3, 0, -8, 11.55, VAULT), s(.4, 4.4, 2.2, 0, -8, 8.8, VAULT), s(.4, .45, 2.2, 0, -1.4, 8.8, VAULT)])
add("deep_column", [cyl(.8, 10.2, 0, -8, 0, STONE, True), lathe([[.75, 0], [.75, .5], [.55, .7], [.42, .9]], 0, -8, 0, STONE), lathe([[.4, 0], [.44, .1], [.46, .16], [.62, .42], [.62, .55]], 0, 2.2, 0, STONE), b(1.1, .14, 1.1, 0, 2.72, 0, STONE), lathe([[.42, 0], [.45, .05], [.42, .1]], 0, -.45, 0, WATERLINE)], merge=True)
def pier_arch(long):
    w = long - .8; a = ellipse(w, 2.86, 1.55, 12); outer = [[-long / 2, 2.86], *a, [long / 2, 2.86], [long / 2, 5], [-long / 2, 5]]
    ring = [[p[0] * (w + .4) / w, 2.86 + (p[1] - 2.86) * 1.75 / 1.55] for p in a]
    face = ellipse(w - .005, 2.86, 1.5475, 12)  # 2.5 mm proud of the brick, and the slabs 2 mm longer at each end.
    for q in (face[0], face[-1], ring[0], ring[-1]): q[1] -= .002  # Also underneath, where no column stands.
    return [prism(outer, .56, 0, 0, 0, BRICK), prism(face + ring[::-1], .66, 0, 0, 0, STONE), b(long + .004, .2, 1.1, 0, 4.8, 0, VAULT), b(long + .004, .2, .85, 0, 4.6, 0, VAULT)]
def wall_arch(long):
    """The last arch of a row. It runs on over the rim to a stone in the wall, at its +x end."""
    end = long / 2
    return pier_arch(long) + [b(.42, .42, .62, end - .21, 2.44, 0, STONE), b(.28, .26, .5, end - .14, 2.18, 0, STONE), b(2.0, .11, .56, end - 1.0, 5.0, 0, BRICK)]
add("deep_arch_wall_x", wall_arch(6.52), merge=True); add("deep_arch_wall_z", wall_arch(6.25), merge=True)
add("deep_arch_x", pier_arch(14 / 3), merge=True); add("deep_arch_z", pier_arch(4.4), merge=True)
add("deep_island", [s(3.2, 8.3, 3.2, 0, -8, 0, STONE), b(3.34, .14, 3.34, 0, .17, 0, STONE), s(1.7, .35, 1.7, 0, .3, 0, STONE)], merge=False)
add("deep_porthole", [s(3.0, 1.0, .5, 0, -.02, 0, BRICK), *[s(.75, 1.8, .5, sx * 1.125, .98, 0, BRICK) for sx in (-1, 1)], hit(1.5, 1.8, .1, 0, .98, -.1),
    lathe([[.7, -.1], [.92, -.1], [.92, .1], [.8, .16], [.7, .1]], 0, 1.75, .22, IRON, 28, turn=[90, 0, 0]), *[sph(.09, .09, .06, .81 * math.cos(a), 1.72 + .81 * math.sin(a), .34, BRASS, 8) for a in [math.tau * i / 10 for i in range(10)]],
    prism([[-.8, 0], [.8, 0], [.8, .55], *ellipse(1.42, .8, -.72, 14)[::-1], [-.8, .55]], .06, 0, .98, .2, IRON), prism([[-.8, 0], [.8, 0]][:0] + ellipse(1.42, 0, .72, 14)[::-1] + [[-.8, 0], [-.8, .98], [.8, .98], [.8, 0]], .06, 0, 1.75, .2, IRON),
    s(3.0, .4, .5, 0, 2.6, 0, BRICK), b(1.6, 1.6, .03, 0, .98, .1, "#7fa08c r0.05 a0.12")], script="basement/deep/porthole", merge=True)

# ---- The low arch, 1.55 m over the bed
add("deep_low_arch", [s(3.0, 1.9, 1.2, 0, .6, 0, BRICK), b(3.0, .3, 1.32, 0, .6, 0, STONE), b(.02, .5, .02, 0, 1.2, .7, IRON)], merge=False)

# ---- B9
add("deep_pile", [cyl(.34, 2.9, 0, -.2, 0, OLDWOOD, True), lathe([[.18, 0], [.185, .5], [.175, .62]], 0, -.1, 0, WATERLINE, 12), lathe([[.175, 0], [.19, .02], [.19, .1], [.175, .12]], 0, 2.35, 0, RUST, 14)], merge=True)
add("deep_pile_b", [cyl(.4, 2.9, 0, -.2, 0, OLDWOOD, True), lathe([[.21, 0], [.215, .6], [.205, .7]], 0, -.1, 0, WATERLINE, 12), b(.12, .3, .03, 0, 1.4, .2, OLDWOOD)], merge=True)
add("deep_shoring", [s(.18, 2.1, .18, -1.12, 0, 0, OLDWOOD), s(.18, 2.1, .18, 1.12, 0, 0, OLDWOOD), b(2.5, .2, .22, 0, 2.08, 0, OLDWOOD)], merge=True)
D = -6.0
def tread_shaft():
    top = 2.55
    return [s(9.6, top - D + .3, .5, 7.2, D - .3, 15.753, STONE), s(14.4, top - D + .3, .5, 4.8, D - .3, 18.447, STONE), s(.5, top - D + .3, 4.2, -2.65, D - .3, 16.5, STONE), s(14.6, .3, 4.3, 4.7, top, 16.8, STONE),
            s(.5, 6.6, .5, 2.4, D - .3, 15.75, STONE), s(4.8, top - D - 3.4, .5, 0, D + 3.4, 15.65, STONE),
            *[b(.24, .3, 2.2, 2.9 + i * 2.3, top - .3, 17.1, STONE) for i in range(4)]]
add("deep_shaft", tread_shaft())
def spans(lo, hi, holes):
    out, at = [], lo
    for a, c in holes: out.append((at, a)); at = c
    return out + [(at, hi)]
SOUTH = [(x - 1.8, x + 1.8) for x in (-15.85, -11.75, -7.65)] + [(-2, 2)] + [(x - 1.8, x + 1.8) for x in (7.65, 11.75, 15.85)]
SIDE = [(z - 1.8, z + 1.8) for z in (-1.15, 2.95, 7.05, 11.15)]
def chamber():
    H, o = 4.6, [s(40, .3, 30, 0, -.3, 0, PALE)]
    for x0, x1 in spans(-20, 20, SOUTH): o.append(s(x1 - x0, H, .8, (x0 + x1) / 2, 0, 15, PALE))
    for x0, x1 in SOUTH:
        door_ = x0 == -2; o.append(s(x1 - x0, H - (3.4 if door_ else 3.7), .8, (x0 + x1) / 2, 3.4 if door_ else 3.7, 15, PALE))
        if not door_: o += [s(x1 - x0, .2, .8, (x0 + x1) / 2, 0, 15, PALE), hit(x1 - x0, 3.5, .1, (x0 + x1) / 2, .2, 15.2)]
    for sx in (-1, 1):
        for z0, z1 in spans(-15, 15, SIDE): o.append(s(.8, H, z1 - z0, sx * 20, 0, (z0 + z1) / 2, PALE))
        for z0, z1 in SIDE: o += [s(.8, H - 3.7, z1 - z0, sx * 20, 3.7, (z0 + z1) / 2, PALE), s(.8, .2, z1 - z0, sx * 20, 0, (z0 + z1) / 2, PALE), hit(.1, 3.5, z1 - z0, sx * 20.2, .2, (z0 + z1) / 2)]
    o += [s(40, H, .8, 0, 0, -15, PALE)]
    # The core: a solid block with a hollow where the elevator would stand.
    o += [s(6.8, H, 6.8, sx * 4.6, 0, -2.1, PALE) for sx in (-1, 1)] + [s(2.4, H, 4.2, 0, 0, -3.4, PALE), s(.6, 2.2, .35, -.9, 0, 1.125, PALE), s(.6, 2.2, .35, .9, 0, 1.125, PALE), s(2.4, H - 2.6, 2.6, 0, 2.6, 0, PALE), s(2.4, .4, .35, 0, 2.2, 1.125, PALE)]
    o += [b(1.6, .16, .1, 0, 2.24, 1.34, PALE), b(.16, 2.24, .1, -.72, 0, 1.34, PALE), b(.16, 2.24, .1, .72, 0, 1.34, PALE)]
    # A bench along the north wall.
    return o + [s(17.8, .36, .5, 0, 0, -14.3, PALE), s(18, .085, .64, 0, .355, -14.27, PALE)]
SMOOTH = "deep_smooth"  # What was carved and rubbed down.
def chamber_trim():
    # A plinth, a cornice, and flat pillars between the windows, which the beams rest on.
    o = []; plinth = [[-.05, 0], [.055, 0], [.055, .11], [.03, .15], [.012, .17], [-.05, .17]]
    cornice = [[-.05, 4.02], [.03, 4.02], [.045, 4.08], [.045, 4.14], [.10, 4.20], [.17, 4.27], [.19, 4.33], [.19, 4.42], [.24, 4.46], [.24, 4.58], [-.05, 4.58]]
    def run_(line, a, c, at, yaw):  # Along x where the wall faces north or south, else along z.
        along = (a + c) / 2; o.append(prism(line, c - a, *((along, 0, at) if abs(yaw) == 90 else (at, 0, along)), SMOOTH, turn=[0, yaw, 0]))
    for line in (plinth, cornice):
        for a, c in ((-19.6, -2.05), (2.05, 19.6)) if line is plinth else ((-19.6, 19.6),): run_(line, a, c, 14.6, 90)
        run_(line, -19.6, 19.6, -14.6, -90); run_(line, -14.6, 14.6, -19.6, 0); run_(line, -14.6, 14.6, 19.6, 180)
        for a, c in ((-8.05, -.82), (.82, 8.05)) if line is plinth else ((-8.2, 8.2),): run_(line, a, c, 1.3, -90)
        run_(line, -8.2, 8.2, -5.5, 90); run_(line, -5.6, 1.4, -8, 180); run_(line, -5.6, 1.4, 8, 0)
    def pillar(x, z, across, w=.27):
        """A flat pillar with its foot and head. `across` runs along x."""
        for w_, h, d, y in ((w, 3.7, .16, .34), (w + .07, .12, .22, .22), (w + .03, .06, .19, .335), (w + .05, .07, .20, 3.86), (w + .10, .10, .26, 3.93)): o.append(b(w_ if across else d, h, d if across else w_, x, y, z, SMOOTH))
        o.append(b(w + .1 if across else .24, .21, .24 if across else w + .1, x, .012, z, SMOOTH))
    for sx in (-1, 1):
        for x in (9.7, 13.8): pillar(sx * x, 14.6, True)
        for z in (.9, 5, 9.1): pillar(sx * 19.6, z, False)
        for x in (2.55, 5.25, 7.8): pillar(sx * x, 1.3, True, .34)
    for x0, x1 in SOUTH:  # Frames around the windows and the way in.
        door_ = x0 == -2; h, foot = (3.4, 0) if door_ else (3.5, .2)
        o += [b(.10, h, .06, x, foot, 14.59, SMOOTH) for x in (x0 - .045, x1 + .045)] + [b(x1 - x0 + .19, .12, .08, (x0 + x1) / 2, foot + h - .005, 14.59, SMOOTH)]
    for sx in (-1, 1):
        for z0, z1 in SIDE: o += [b(.06, 3.5, .10, sx * 19.59, .2, z, SMOOTH) for z in (z0 - .045, z1 + .045)] + [b(.08, .12, z1 - z0 + .19, sx * 19.59, 3.695, (z0 + z1) / 2, SMOOTH)]
    return o
def chamber_roof():
    o = [s(40.8, .3, 30.8, 0, 4.6, 0, PALE)] + [b(.6, .35, 30, x, 4.25, 0, SMOOTH) for x in (-13.8, -9.7, 9.7, 13.8)] + [b(40, .352, .6, 0, 4.252, z, SMOOTH) for z in (-10, 5, 9.1)]
    o += [b(.44, .30, 13.2, x, 4.3, 7.95, SMOOTH) for x in (-5.7, -2, 2, 5.7)]
    across, along = [-19.4, -13.8, -9.7, -5.7, -2, 2, 5.7, 9.7, 13.8, 19.4], [1.5, 5, 9.1, 14.4]
    for x0, x1 in zip(across, across[1:]):  # Each field of the ceiling steps up twice.
        for z0, z1 in zip(along, along[1:]):
            x, z, w, d = (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0 - .55, z1 - z0 - .55
            for k, (t, y) in enumerate(((.16, 4.41), (.30, 4.50))): o += [b(w, 4.62 - y, t, x, y, z + e * (d - t) / 2, SMOOTH) for e in (-1, 1)] + [b(t, 4.621 - y, d - .01, x + e * (w - t) / 2, y - .002, z, SMOOTH) for e in (-1, 1)]
    return o
add("deep_hall_shell", chamber(), merge=False, seats=[{"at": [x, .44, -14.2], "yaw": 0, "size": [1.2, 1.0, .8]} for x in (-6, -3, 0, 3, 6)])
add("deep_hall_trim", chamber_trim(), merge=True)
add("deep_hall_roof", chamber_roof(), merge=True)

# ---- Scripted things, whose still parts are often here too
scripted("lock", "lock"); scripted("weir", "weir", [s(3.0, .2, 3.2, 0, -.75, 1.6, "deep_bed"), s(.3, .95, 3.2, -1.647, -.953, 1.597, BRICK), s(.3, .95, 3.2, 1.647, -.953, 1.597, BRICK), s(3.0, 2.6, .3, 0, -3.15, 3.2, BRICK), b(3.0, .14, .5, 0, -.62, 3.2, STONE),
    prism([[-1.5, 2.4 + 2.05], [-1.5, 1.0], *ellipse(3.0, 1.0, .7, 10)[1:-1], [1.5, 1.0], [1.5, 4.45]], .3, 0, 0, 3.2, BRICK),
    *[b(3.0, .05, .05, 0, -.05, .12 + i * .15, IRON) for i in range(10)], *[b(.05, .07, 1.6, x, -.12, .8, IRON) for x in (-1.45, -.5, .5, 1.45)], hit(3.0, .1, 1.6, 0, -.1, .8)], merge=True)
scripted("chamber", "chamber")


def write():
    import basement_deep_things as things
    things.define(globals())
    wprops("deep", K, apart=True)
