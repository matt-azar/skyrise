"""The still parts of what stands in the machine halls. basement_plant.py lays them out.
Moving and usable parts come from game/props/basement/plant/."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from basement_kit import *

GREEN, CREAM, BLACK, RED = "#1d4537 r0.32", "#d6c9a2 r0.45", "#151716 r0.42", "#8a2d1c r0.55"
BRASS, STEEL, DULL, WOOD = "#b8893e r0.28 m0.85", "#a5a9a8 r0.3 m0.8", "#54585a r0.5 m0.6", "#5b3a22 r0.6"
FACE, GLOW, COPPER, ASH = "#efe6cc r0.5", "#ffd79a r0.4 g2.2", "#9a5a35 r0.35 m0.7", "#6e6a62 r0.9"
SCRIPT = "basement/plant/"


def rod(axis, dia, length, x, y, z, mat, solid=False):
    """A cylinder lying along x or z, or upright along y, by its middle."""
    return cyl(dia, length, x, y - length / 2, z, mat, solid=solid, turn={"x": [0, 0, 90], "z": [90, 0, 0], "y": None}[axis])


def spin(points, axis, x, y, z, mat, sides=32):
    """A lathe shape lying along x or z. Its foot is at the given point, growing toward + on that axis."""
    h = max(p[1] for p in points)
    c = {"x": (x + h / 2, y, z), "z": (x, y, z + h / 2), "y": (x, y + h / 2, z)}[axis]
    return lathe(points, c[0], c[1] - h / 2, c[2], mat, sides=sides, turn={"x": [0, 0, -90], "z": [90, 0, 0], "y": None}[axis])


def heads(cx, cy, z, r, count, size=.05, mat=DULL, start=0):
    """Rivet or bolt heads in a ring facing +Z."""
    return [rod("z", size, .03, cx + r * math.cos(math.tau * i / count + start), cy + r * math.sin(math.tau * i / count + start), z, mat) for i in range(count)]


def pipe(points, dia, mat, bands=None):
    """A pipe with flanges where it bends and at its ends."""
    out = [tube(points, dia / 2, mat, sides=12)]
    for i, p in enumerate(points):
        q = points[i + 1] if i + 1 < len(points) else points[i - 1]
        way = max(range(3), key=lambda k: abs(q[k] - p[k]))
        sign = 1 if q[way] > p[way] else -1
        c = list(p)
        c[way] += sign * (dia * .8 if 0 < i < len(points) - 1 else .04)
        out.append(rod("xyz"[way], dia * 1.45, .07, *c, bands or mat))
    return out


def wheel(x, y, z, dia, mat, axis="z"):
    """A handwheel."""
    n = 16
    ring = [[math.cos(math.tau * i / n) * dia / 2, math.sin(math.tau * i / n) * dia / 2] for i in range(n + 1)]
    put = {"z": lambda a, c: [x + a, y + c, z], "x": lambda a, c: [x, y + a, z + c], "y": lambda a, c: [x + a, y, z + c]}[axis]
    out = [tube([put(*p) for p in ring], .014, mat, sides=6)]
    return out + [tube([put(math.cos(a) * dia / 2, math.sin(a) * dia / 2), put(-math.cos(a) * dia / 2, -math.sin(a) * dia / 2)], .01, mat, sides=5) for a in (0, math.tau / 6, math.tau / 3)]


def dial(x, y, z, r, tilt=0.6):
    """A gauge that never changes, facing +Z."""
    a = tilt
    return [rod("z", r * 2.3, .05, x, y, z, BRASS), rod("z", r * 2, .012, x, y, z + .028, FACE),
            b(r * .06, r * .8, .004, x + math.sin(a) * r * .3, y + math.cos(a) * r * .3 - r * .4, z + .037, "#7c1c12 r0.5", turn=[0, 0, -math.degrees(a)])]


def lamp_shade(stem):
    return prop([lathe([[.03, .3], [.05, .3], [.09, .2], [.24, .1], [.29, 0], [.275, 0], [.22, .085], [.07, .18], [.03, .2]], 0, 0, 0, GREEN),
                 cyl(.07, .1, 0, .28, 0, BRASS), cyl(.03, stem, 0, .36, 0, BLACK), cyl(.16, .04, 0, .33 + stem, 0, BLACK)], merge=True)


def books(count, wide, y, z, deep=.2, seed=0):
    out, x, i = [], -wide / 2, seed
    colors = ["#3d2a20 r0.7", "#1f3a30 r0.7", "#5a1f18 r0.7", "#22303f r0.7", "#8a7a55 r0.8"]
    while x < wide / 2 - .06 and count > 0:
        i += 1; count -= 1
        w = .035 + (i * 7 % 5) * .008
        out.append(b(w - .003, .24 + (i * 5 % 4) * .02, deep, x + w / 2, y, z, colors[i * 3 % 5]))
        x += w + (.05 if i % 9 == 0 else 0)
    return out


P1 = {}
# --- The building itself
P1["plant_lamp"] = lamp_shade(.36)
P1["plant_lamp_long"] = lamp_shade(1.6)
P1["plant_sconce"] = prop([prism([[-.1, 0], [.1, 0], [.16, .5], [.08, .62], [-.08, .62], [-.16, .5]], .04, 0, 0, .02, BRASS),
                           b(.16, .4, .09, 0, .1, .07, GLOW, r=.02), *[b(.012, .46, .02, x, .07, .12, BRASS) for x in (-.07, 0, .07)], b(.2, .03, .13, 0, .06, .07, BRASS), b(.2, .03, .13, 0, .5, .07, BRASS)], merge=True)


def pilaster(h, w=.7):
    out = [s(w, h, .3, 0, 0, .1, "plant_cream"), b(w + .16, .5, .42, 0, 0, .1, "marble_black"), b(w + .1, .06, .38, 0, .5, .1, BRASS)]
    out += [b(.07, h - 2.6, .05, x, 1.0, .27, GREEN) for x in (-.2, 0, .2)]
    for i, k in enumerate((0, .1, .2)):
        out.append(b(w + .1 + k * 2, .22, .38 + k * 2, 0, h - .72 + i * .22, .1 + k, [CREAM, GREEN, CREAM][i]))
    return prop([*out, prism([[-.1, 0], [.02, .5], [-.03, .5], [.1, 1.1], [0, .62], [.05, .62]], .04, 0, h - 1.9, .3, BRASS)], merge=True)


P1["plant_pilaster"] = pilaster(12)
P1["plant_pilaster_low"] = pilaster(3.75, .5)
P1["plant_column"] = prop([s(.42, 3.75, .42, 0, 0, 0, "none"), b(.4, 3.75, .06, 0, 0, .17, "plant_enamel"), b(.4, 3.75, .06, 0, 0, -.17, "plant_enamel"), b(.06, 3.75, .3, 0, 0, 0, "plant_enamel"),
                           s(.62, .12, .62, 0, 0, 0, DULL), b(.62, .1, .62, 0, 3.6, 0, DULL), *[b(.05, .08, .4, x, 0.4 + i * .5, 0, GREEN) for i in range(6) for x in (-.17, .17)]], merge=True)
P1["plant_rail_beam"] = prop([b(6.4, .08, .4, 0, 0, 0, "plant_iron"), b(6.4, .5, .05, 0, .06, 0, "plant_iron"), b(6.4, .08, .4, 0, .54, 0, "plant_iron"), b(6.4, .08, .08, 0, .62, 0, STEEL),
                              prism([[-.15, .0], [.15, 0], [.15, .7], [-.15, .7]], .5, -3.1, -.7, 0, "plant_iron"), *[b(.03, .44, .3, x, .08, 0, "plant_iron") for x in (-2, -1, 0, 1, 2)]], merge=True)
P1["plant_truss"] = prop([b(.16, .14, 21.6, 0, 1.1, 0, "plant_iron"), b(.16, .14, 21.6, 0, 0, 0, "plant_iron"),
                          *[b(.07, 1.75, .07, 0, -.26, -10 + i * 1.45 + .5, "plant_iron", turn=[50 if i % 2 else -50, 0, 0]) for i in range(14)]], merge=True)
P1["plant_mural"] = prop([b(7.4, 2.5, .06, 0, 0, .03, GREEN), b(7.6, .07, .1, 0, 0, .05, BRASS), b(7.6, .07, .1, 0, 2.45, .05, BRASS),
                          rod("z", 1.7, .06, 0, 1.25, .08, BRASS), rod("z", 1.5, .07, 0, 1.25, .085, BLACK),
                          prism([[-.18, -.55], [.12, .02], [-.04, .02], [.2, .6], [-.16, -.08], [.02, -.08]], .06, 0, 1.25, .13, GLOW),
                          *[prism([[0, -.03], [2.5, -.02 + k * .42], [2.5, .05 + k * .42], [0, .03]], .03, side * .9 if side > 0 else -.9, 1.25, .08, BRASS, turn=None if side > 0 else [0, 180, 0]) for side in (1, -1) for k in (-2, -1, 0, 1, 2)]], merge=True)

# --- Pipes. Runs are 4 m long along x, for hanging under a ceiling at 3.75
P1["plant_pipes"] = prop([rod("x", .34, 4, 0, 3.3, -.3, CREAM), rod("x", .24, 4, 0, 3.38, .1, "#7a2a1c r0.45"), rod("x", .16, 4, 0, 3.42, .38, GREEN), rod("x", .1, 4, 0, 3.45, .56, COPPER),
                          *[rod("x", d * 1.4, .08, x, y, z, DULL) for x in (-1.96, 1.96) for d, y, z in ((.34, 3.3, -.3), (.24, 3.38, .1), (.16, 3.42, .38))],
                          b(.06, .05, 1.2, 0, 3.08, .1, BLACK), *[cyl(.025, .65, 0, 3.1, z, BLACK) for z in (-.48, .66)]], merge=True)
P1["plant_pipes_wall"] = prop([rod("x", d, 4, 0, y, .22, m) for d, y, m in ((.3, 2.55, CREAM), (.2, 2.2, RED), (.14, 1.95, GREEN), (.09, 1.78, COPPER))]
                              + [b(.07, 1.1, .05, x, 1.65, .03, BLACK) for x in (-1, 1)] + [rod("x", d * 1.4, .07, 1.9, y, .22, DULL) for d, y in ((.3, 2.55), (.2, 2.2), (.14, 1.95))], merge=True)
P1["plant_main"] = prop([rod("x", .9, 6, 0, 0, 0, CREAM), *[rod("x", 1.16, .09, x, 0, 0, DULL) for x in (-2.95, 2.95)], *[rod("x", .93, .06, x, 0, 0, BRASS) for x in (-1, 1)],
                         *[b(.07, .06, 1.2, x, -.52, 0, BLACK) for x in (-2, 2)], *[cyl(.03, 2, x, -.5, z, BLACK) for x in (-2, 2) for z in (-.56, .56)]], merge=True)
P1["plant_riser"] = prop([s(1.5, 3.75, .5, 0, 0, .25, "none"), *[q for x, d, m in ((-.5, .4, CREAM), (0, .26, RED), (.42, .3, GREEN)) for q in (cyl(d, 3.75, x, 0, .3, m), cyl(d * 1.4, .08, x, 1.1, .3, DULL), cyl(d * 1.4, .08, x, 2.9, .3, DULL))],
                          rod("z", .05, .3, 0, 1.5, .42, BRASS), cyl(.3, .3, 0, 1.35, .3, GREEN), *dial(.42, 1.75, .5, .09), b(1.5, .06, .05, 0, 2.2, .08, BLACK)], script=SCRIPT + "stopcock", merge=True)
P1["plant_big_elbow"] = prop([s(1, 1.2, 1, 0, 0, 0, "none"), cyl(.8, 3.75, 0, 0, 0, GREEN), cyl(1.1, .1, 0, .9, 0, DULL), cyl(1.1, .1, 0, 1.02, 0, DULL), cyl(1.1, .12, 0, 0, 0, DULL),
                              cyl(1.1, .1, 0, 3.2, 0, DULL), rod("z", .07, .5, 0, 1.6, .52, STEEL), cyl(.95, .7, 0, 1.25, 0, GREEN)], script=SCRIPT + "stopcock", merge=True)

# --- Boiler hall
R0 = 2.05
P1["plant_boiler"] = prop([
    rod("z", R0 * 2, 6.6, 0, 2.5, -3.4, "plant_iron"), s(4.2, 4.6, 6.6, 0, 0, -3.4, "none"), b(4.5, 1.5, 6.6, 0, 0, -3.4, "basement_brick"), b(4.56, .1, 6.66, 0, 1.5, -3.4, DULL),
    rod("z", R0 * 2 + .24, .16, 0, 2.5, -.08, "plant_enamel"), rod("z", R0 * 2 + .24, .12, 0, 2.5, -6.6, "plant_iron"), *heads(0, 2.5, .02, R0 + .02, 40, .055), *heads(0, 2.5, .02, 1.62, 28, .05),
    *[q for x in (-.82, .82) for q in (b(1.02, .84, .2, x, 1.18, .08, DULL), b(.76, .58, .02, x, 1.31, .181, "#0c0b0a r1"), b(.9, .5, .08, x, .42, .04, "plant_iron"), b(.7, .06, .04, x, .7, .1, STEEL))],
    b(1.3, .5, .06, 0, 2.62, .03, BRASS, r=.02), b(1.2, .4, .07, 0, 2.67, .035, BLACK),
    *[q for x in (-.95, 0, .95) for q in (b(.8, .72, .07, x, 3.38 + (.12 if x == 0 else 0), .03, "plant_enamel", r=.03), b(.5, .05, .04, x, 3.7 + (.12 if x == 0 else 0), .09, STEEL))],
    # Water glass and its cocks
    rod("y", .05, .62, 1.52, 2.45, .16, "#9fc4bd r0.1 a0.6"), rod("y", .03, .34, 1.52, 2.31, .16, "#3d6f73 r0.2"), rod("z", .07, .16, 1.52, 2.8, .1, BRASS), rod("z", .07, .16, 1.52, 2.1, .1, BRASS),
    # Dome, safety valve and the pipe up to the main
    cyl(1.0, .7, 0, 4.35, -2.6, "plant_iron"), sph(1.0, .5, 1.0, 0, 4.8, -2.6, "plant_iron"), *pipe([[0, 5.2, -2.6], [0, 6.6, -2.6], [0, 6.6, -4.4]], .34, CREAM, DULL),
    cyl(.16, .5, .6, 4.45, -1.5, BRASS), cyl(.24, .1, .6, 4.7, -1.5, BRASS), b(.05, .05, .8, .6, 4.86, -1.2, STEEL),
    b(2.4, .9, 1.1, 0, 4.2, -5.6, "plant_iron"), *pipe([[0, 5, -5.6], [0, 6.2, -5.6]], 1.1, "plant_iron", DULL)], script=SCRIPT + "boiler", merge=True)
P1["plant_flue"] = prop([b(1.5, 1.5, 6.4, 0, 0, 0, "plant_iron"), *[b(1.62, 1.62, .1, 0, -.06, z, DULL) for z in (-3.1, -1, 1, 3.1)]], merge=True)
P1["plant_ash_cart"] = prop([s(.9, .5, 1.3, 0, .42, 0, "plant_iron"), b(.8, .04, 1.2, 0, .9, 0, ASH), *[sph(.3, .14, .35, x, .88, z, ASH, sides=8) for x, z in ((.1, .2), (-.2, -.3), (.2, -.2))],
                             *[rod("x", .4, .06, x, .22, z, BLACK) for x in (-.36, .36) for z in (-.4, .4)], tube([[-.35, .7, .65], [-.35, 1.0, 1.0], [.35, 1.0, 1.0], [.35, .7, .65]], .018, STEEL)], merge=True)
P1["plant_draft_fan"] = prop([s(1.6, 2.2, 1.5, 0, 0, 0, "none"), b(1.8, .3, 1.9, 0, 0, 0, "basement_concrete"), rod("z", 1.8, .7, 0, 1.25, -.1, "plant_enamel"), rod("z", 1.0, .1, 0, 1.25, .3, BLACK), rod("z", 1.96, .06, 0, 1.25, .22, DULL),
                              rod("z", 1.96, .06, 0, 1.25, -.42, DULL), b(.8, 1.6, .66, .5, 1.7, -.1, "plant_enamel"), b(.96, .08, .82, .5, 3.25, -.1, DULL), b(.5, .5, .5, -.0, .3, .75, BLACK), rod("z", .5, .6, 0, .9, .75, GREEN)],
                             script=SCRIPT + "hum", merge=True)
P1["plant_stoker_bench"] = prop([s(1.7, .06, .4, 0, .42, 0, WOOD), b(1.7, .3, .04, 0, .6, -.2, WOOD), *[b(.05, .9 if z < 0 else .42, .05, x, 0, z, BLACK) for x in (-.75, .75) for z in (-.2, .16)]],
                                seats=[{"at": [x, .48, .02], "size": [.55, .95, .5]} for x in (-.55, 0, .55)])
P1["plant_barrow"] = prop([prism([[-.45, .1], [.4, .3], [.5, .62], [-.62, .62]], .56, 0, .22, 0, "plant_iron"), rod("z", .36, .06, .58, .18, 0, BLACK), *[tube([[.6, .2, z * .5], [-.4, .36, z], [-1.0, .56, z]], .018, WOOD) for z in (-.26, .26)],
                           *[b(.04, .34, .04, -.35, 0, z, BLACK) for z in (-.22, .22)], s(1.0, .7, .55, 0, 0, 0, "none"), sph(.8, .3, .5, -.02, .68, 0, "plant_coal", sides=10)], merge=True)
P1["plant_rake_rack"] = prop([b(1.8, .1, .05, 0, 1.75, .03, WOOD), b(1.8, .1, .05, 0, .5, .03, WOOD), *[q for i, x in enumerate((-.7, -.35, .35)) for q in (cyl(.03, 2.3, x, .05, .11, STEEL), b(.3, .12, .02, x, .03, .13, DULL) if i % 2 else b(.05, .25, .1, x, 0, .13, DULL))]], merge=True)

# --- Generator hall
P1["plant_engine"] = prop([
    s(9.6, .34, 4.8, 2.1, 0, -.9, "marble_black"), b(9.7, .05, 4.9, 2.1, .34, -.9, BRASS), b(9.3, .04, 4.5, 2.1, .37, -.9, "plant_checker"),
    # Bearings, either side of the wheel
    *[q for z in (.62, -.62, -2.5) for q in (prism([[-.7, 0], [.7, 0], [.34, 2.2], [-.34, 2.2]], .36, 0, .4, z, "plant_enamel"), rod("z", .66, .44, 0, 2.75, z, "plant_enamel"), rod("z", .5, .5, 0, 2.75, z, BRASS), b(.12, .16, .12, 0, 3.05, z, BRASS))],
    # Frame and cylinder, along +X
    prism([[.3, 0], [6.6, 0], [6.6, 1.25], [5.0, 1.25], [4.3, 1.9], [2.6, 1.9], [1.7, .7], [.3, .5]], .8, 0, .4, .95, "plant_enamel"),
    b(2.1, .1, .5, 3.35, 2.32, .95, STEEL), b(2.1, .1, .5, 3.35, 3.0, .95, STEEL), *[b(.1, .7, .5, x, 2.36, .95, GREEN) for x in (2.36, 4.36)],
    rod("x", 1.36, 1.8, 5.75, 2.75, .95, "plant_enamel"), rod("x", 1.56, .16, 4.86, 2.75, .95, STEEL), rod("x", 1.56, .16, 6.64, 2.75, .95, STEEL), rod("x", .9, .12, 6.76, 2.75, .95, STEEL),
    *[rod("x", 1.4, .05, x, 2.75, .95, BRASS) for x in (5.25, 5.75, 6.25)], b(1.7, .5, .7, 5.75, 3.4, .95, "plant_enamel"), rod("x", .3, 2.0, 5.75, 3.9, .95, STEEL),
    *pipe([[5.75, 3.7, .6], [5.75, 4.6, .6], [5.75, 4.6, -2.4], [5.75, .4, -2.4]], .36, CREAM, BRASS),
    # The generator's ring
    spin([[1.62, 0], [2.05, 0], [2.15, .12], [2.15, 1.0], [2.05, 1.12], [1.62, 1.12], [1.62, 0]], "z", 0, 2.75, -2.12, "plant_enamel", 48),
    *[rod("z", .1, 1.2, math.cos(a) * 1.9, 2.75 + math.sin(a) * 1.9, -1.56, BRASS) for a in [math.tau * i / 16 for i in range(16)]],
    prism([[-1.9, 0], [1.9, 0], [1.5, 1.0], [.9, .75], [-.9, .75], [-1.5, 1.0]], 1.0, 0, .4, -1.56, "plant_enamel"),
    # Gauge post at the steam chest
    cyl(.07, 1.3, 4.9, .4, 1.6, BRASS), b(.7, .5, .06, 4.9, 1.6, 1.6, "marble_black", r=.02),
    hit(1.6, 2.4, 3.6, 0, .4, -.9), hit(5.4, 3.4, 1.4, 4.2, .4, .95), hit(5.2, 4, 1.2, 0, .5, 0), hit(4.4, 4.4, 1.2, 0, .4, -1.6)], script=SCRIPT + "engine", merge=True)
P1["plant_turbine"] = prop([
    s(9.4, .34, 3.0, 0, 0, 0, "marble_black"), b(9.5, .05, 3.1, 0, .34, 0, BRASS), s(9, 2.0, 1.9, 0, .4, 0, "none"),
    spin([[.3, 0], [.62, 0], [.7, .3], [.7, .7], [.92, .8], [.92, 1.5], [1.18, 1.65], [1.18, 2.9], [1.0, 3.05], [.4, 3.1]], "x", -4.4, 1.7, 0, "plant_enamel", 40),
    *[rod("x", d, .1, x, 1.7, 0, BRASS) for d, x in ((1.5, -3.9), (1.94, -3.2), (2.46, -2.6), (2.46, -1.6))], b(3.0, .12, 2.4, -2.9, 1.64, 0, STEEL), b(2.8, 1.2, 1.6, -2.9, .4, 0, "plant_enamel"),
    spin([[.3, 0], [1.05, 0], [1.2, .15], [1.2, 3.3], [1.05, 3.45], [.3, 3.45]], "x", .3, 1.7, 0, "plant_cream", 40), *[rod("x", 2.46, .12, x, 1.7, 0, GREEN) for x in (.7, 1.3, 1.9, 2.5, 3.1)], b(3.4, 1.2, 1.8, 2.0, .4, 0, "plant_enamel"),
    rod("x", .9, .6, 4.1, 1.7, 0, BRASS), rod("x", .4, .5, 4.6, 1.7, 0, GREEN), *[b(.5, .9, .7, x, .4, 0, GREEN) for x in (-.8, .1, 4.4)],
    *pipe([[-3.4, 2.4, -.5], [-3.4, 3.2, -.5], [-3.4, 3.2, -1.8], [-3.4, 0, -1.8]], .4, CREAM, BRASS), b(1.6, .34, .03, 2, 1.55, 1.22, BRASS), b(1.5, .26, .035, 2, 1.59, 1.22, BLACK)], script=SCRIPT + "turbine", merge=True)
P1["plant_clock"] = prop([rod("z", 2.3, .14, 0, 0, .07, "plant_enamel"), rod("z", 2.1, .1, 0, 0, .11, BRASS), rod("z", 1.96, .1, 0, 0, .13, "#fff0cc r0.4 g0.7"),
                          *[b(.05 if i % 3 else .1, .22, .02, math.sin(math.tau * i / 12) * .82, math.cos(math.tau * i / 12) * .82 - .11, .19, BLACK, turn=[0, 0, -30 * i]) for i in range(12)],
                          *[prism([[0, -.06], [1.5, -.02], [1.5, .02], [0, .06]], .05, x, y, .05, BRASS, turn=[0, 0 if x > 0 else 180, 0]) for x in (1.15, -1.15) for y in (-.3, 0, .3)]], script=SCRIPT + "clock", merge=True)


def board(panels):
    """A marble switchboard on an iron frame, `panels` meters wide."""
    out = [b(panels + .3, .3, .5, 0, 0, 0, "marble_black"), s(panels + .2, 2.9, .3, 0, 0, -.1, "none"), b(panels + .3, .3, .3, 0, 2.62, -.06, GREEN), b(panels + .5, .08, .4, 0, 2.92, -.04, BRASS), b(panels + .3, .06, .34, 0, 2.58, -.05, BRASS)]
    for i in range(panels):
        x = i - (panels - 1) / 2
        out += [b(.985, 2.26, .06, x, .32, .02, "plant_marble"), *[rod("z", .035, .02, x + dx, y, .06, BRASS) for dx in (-.45, .45) for y in (.4, 1.5, 2.5)]]
    return out


def knife(x, y, up=True):
    """A small switch that nobody needs to touch."""
    return [b(.2, .3, .02, x, y, .06, "#2a2c2b r0.4"), *[b(.03, .06, .06, x + dx, y + dy, .08, COPPER) for dx in (-.05, .05) for dy in (.02, .2)], *[b(.018, .24, .025, x + dx, y + .02 + (0 if up else -.0), .12, COPPER) for dx in (-.05, .05)], rod("y", .035, .14, x, y + .3, .13, BLACK)]


P1["plant_switchboard"] = prop([*board(9), *[q for x in (-4, -3, 3, 4) for q in (*dial(x - .22, 2.2, .07, .16, -.7 + x * .13), *dial(x + .22, 2.2, .07, .16, .2 + x * .1))],
                                *[q for x in (-4, -3, -2) for q in (b(.5, .02, .14, x, .95, .1, BRASS), *[cyl(.03, .1, x + dx, 1.0, .12, BRASS) for dx in (-.18, .18)])],
                                # The desk in front, where the starting is done
                                s(2.6, .86, .6, 0, 0, 1.25, "none"), b(2.6, .82, .55, 0, 0, 1.25, "plant_enamel"), b(2.7, .05, .7, 0, .82, 1.25, "marble_black"), b(2.72, .03, .72, 0, .81, 1.25, BRASS)], script=SCRIPT + "switchboard", merge=True)
P1["plant_crane_stand"] = prop([s(.5, 1.0, .34, 0, 0, 0, "plant_enamel"), b(.54, .04, .38, 0, 1.0, 0, BRASS), b(.7, .06, .5, 0, 0, 0, "marble_black"), *[q for x in (-.13, .13) for q in (cyl(.02, .2, x, 1.04, .02, STEEL), sph(.055, .055, .055, x, 1.22, .02, BLACK, sides=10))]], script=SCRIPT + "crane", merge=True)
P1["plant_mark"] = prop([q for q in (b(1.7, .006, .08, 0, 0, .81, "#c9a227 r0.7"), b(1.7, .006, .08, 0, 0, -.81, "#c9a227 r0.7"), b(.08, .006, 1.54, .81, 0, 0, "#c9a227 r0.7"), b(.08, .006, 1.54, -.81, 0, 0, "#c9a227 r0.7"))])

# --- Pumps and cold water
P1["plant_feed_pump"] = prop([s(2.6, 1.3, 1.0, 0, 0, 0, "none"), b(2.9, .25, 1.2, 0, 0, 0, "basement_concrete"), *[q for z in (-.26, .26) for q in (rod("x", .46, .8, -.85, .85, z, "plant_enamel"), rod("x", .54, .08, -.45, .85, z, STEEL), rod("x", .42, .7, .85, .8, z, "plant_red"), rod("x", .5, .08, .5, .8, z, STEEL))],
                              b(.9, .3, .9, -.85, .25, 0, "plant_enamel"), b(.9, .35, .9, .85, .25, 0, "plant_red"), b(.7, .3, .9, -.85, 1.05, 0, "plant_enamel"), b(.7, .25, .9, .85, 1.0, 0, "plant_red"), cyl(.4, .5, .85, 1.25, 0, "plant_red"), sph(.4, .3, .4, .85, 1.62, 0, "plant_red"),
                              *pipe([[-.85, 1.3, 0], [-.85, 3.75, 0]], .14, CREAM, DULL), *pipe([[1.15, 1.1, .1], [1.75, 1.1, .1], [1.75, 3.75, .1]], .2, GREEN, DULL), *dial(-.85, 1.55, .5, .09), rod("z", .03, .5, -.85, 1.55, .25, BRASS)], script=SCRIPT + "pump", merge=True)
P1["plant_pump"] = prop([s(2.2, 1.3, .9, 0, 0, 0, "none"), b(2.4, .3, 1.1, 0, 0, 0, "basement_concrete"), b(2.1, .1, .8, 0, .3, 0, DULL), rod("x", .74, .9, -.55, .85, 0, "plant_enamel"), *[rod("x", .78, .04, x, .85, 0, GREEN) for x in (-.85, -.7, -.55, -.4, -.25)], rod("x", .5, .1, -1.05, .85, 0, BLACK),
                         rod("x", .95, .36, .72, .9, 0, "#2f5a78 r0.4"), rod("x", .6, .16, .98, .9, 0, DULL), b(.5, .3, .4, .72, .35, 0, "#2f5a78 r0.4"),
                         *pipe([[1.0, .9, 0], [1.5, .9, 0], [1.5, 3.75, 0]], .32, "#2f5a78 r0.4", DULL), *pipe([[.72, 1.2, -.2], [.72, 3.75, -.2]], .28, "#5d8ba0 r0.4", DULL), *wheel(.72, 2.1, .2, .34, "#7a1d14 r0.4"), rod("z", .05, .3, .72, 2.1, .05, STEEL)], script=SCRIPT + "hum", merge=True)
P1["plant_chiller"] = prop([s(3.0, 3.1, 7.0, 0, 0, 0, "none"), *[b(2.8, .5, .6, 0, 0, z, "basement_concrete") for z in (-2.4, 2.4)], rod("z", 1.5, 6.4, -.7, 1.3, 0, "plant_plate"), rod("z", 1.3, 6.4, .8, 1.2, 0, "#2f5a78 r0.45"),
                            *[q for z in (-3.25, 3.25) for q in (rod("z", 1.74, .16, -.7, 1.3, z, DULL), rod("z", 1.54, .16, .8, 1.2, z, DULL))], *heads(-.7, 1.3, 3.36, .8, 18, .06, BRASS), *heads(.8, 1.2, 3.36, .7, 16, .06, BRASS),
                            rod("z", 1.4, 1.6, .1, 2.6, -.9, "plant_enamel"), rod("z", 1.6, .12, .1, 2.6, -.1, BRASS), rod("z", 1.1, .7, .1, 2.6, .3, "plant_enamel"), rod("z", 1.5, 1.3, .1, 2.6, 1.8, "plant_enamel"), *[rod("z", 1.56, .05, .1, 2.6, 1.3 + i * .25, GREEN) for i in range(5)],
                            *pipe([[-.7, 2.0, -2.6], [-.7, 3.75, -2.6]], .4, "#5d8ba0 r0.4", DULL), *pipe([[.8, 1.8, 2.8], [.8, 3.4, 2.8]], .4, "#2f5a78 r0.4", DULL), b(.7, .5, .05, -.7, 1.5, 3.36, BRASS, r=.02), b(.62, .42, .06, -.7, 1.54, 3.36, BLACK)], script=SCRIPT + "hum", merge=True)
P1["plant_tank"] = prop([s(2.2, 3.0, 2.2, 0, 0, 0, "none"), cyl(2.3, .3, 0, 0, 0, "basement_concrete"), cyl(2.1, 2.6, 0, .3, 0, "plant_plate"), sph(2.1, .8, 2.1, 0, 2.5, 0, "plant_plate"), *[cyl(2.16, .08, 0, y, 0, DULL) for y in (.5, 1.6, 2.7)],
                         rod("y", .05, 1.6, 0, 1.6, 1.16, "#9fc4bd r0.1 a0.6"), rod("y", .032, .9, 0, 1.25, 1.16, "#3d6f73 r0.2"), *[rod("z", .06, .14, 0, y, 1.1, BRASS) for y in (.85, 2.35)]], merge=True)

# --- Elevator machines, workshop, stores
P1["plant_hoist"] = prop([s(2.0, 1.9, 2.6, 0, 0, 0, "none"), b(2.2, .3, 3.0, 0, 0, 0, "basement_concrete"), b(2.0, .12, 2.7, 0, .3, 0, "plant_enamel"), *[prism([[-.45, 0], [.45, 0], [.2, .95], [-.2, .95]], .16, x, .42, .4, "plant_enamel", turn=[0, 90, 0]) for x in (-.62, .62)],
                          *[rod("x", .36, .2, x, 1.35, .4, BRASS) for x in (-.62, .62)], rod("x", .9, 1.1, 0, 1.0, -.8, "plant_enamel"), *[rod("x", .94, .04, x, 1.0, -.8, GREEN) for x in (-.4, -.2, 0, .2, .4)], b(1.2, .2, .8, 0, .42, -.8, GREEN),
                          rod("x", .7, .14, .82, 1.0, -.8, DULL), b(.5, .36, .04, 0, .5, 1.4, BRASS), b(.45, .3, .05, 0, .53, 1.4, BLACK), b(.1, 1.0, .1, -.95, .3, 1.35, BLACK)], script=SCRIPT + "hoist", merge=True)
P1["plant_workbench"] = prop([s(2.4, .08, .8, 0, .84, 0, WOOD), b(2.4, .12, .06, 0, .74, .36, WOOD), *[s(.1, .84, .1, x, 0, z, "plant_enamel") for x in (-1.1, 1.1) for z in (-.32, .32)], b(2.2, .05, .6, 0, .2, 0, WOOD), b(.5, .2, .5, .6, .62, .05, "plant_enamel"), b(.14, .03, .03, .6, .7, .32, BRASS),
                              b(.4, .2, .3, -.6, .25, 0, "plant_red"), cyl(.22, .26, .1, .25, .05, DULL)], merge=True)
P1["plant_tag_bench"] = prop([dict(q) for q in P1["plant_workbench"]["boxes"]], script=SCRIPT + "tags", merge=True)
P1["plant_grinder"] = prop([s(.5, .9, .4, 0, 0, 0, "plant_enamel"), b(.7, .06, .5, 0, 0, 0, DULL), rod("x", .26, .5, 0, 1.08, 0, "plant_enamel"), *[b(.12, .05, .2, x, .92, .22, STEEL) for x in (-.38, .38)], *[rod("x", .36, .1, x, 1.1, -.03, GREEN) for x in (-.38, .38)], b(.2, .16, .2, 0, .88, 0, GREEN)], script=SCRIPT + "grinder", merge=True)
P1["plant_drill"] = prop([s(.6, .1, .8, 0, 0, 0, DULL), s(.18, 2.1, .18, 0, .1, -.25, "none"), cyl(.16, 2.0, 0, .1, -.25, STEEL), s(.5, .06, .5, 0, .92, .05, STEEL), b(.2, .14, .3, 0, .82, -.12, GREEN), b(.26, .34, .62, 0, 1.75, -.05, "plant_enamel", r=.05), cyl(.34, .2, 0, 2.08, .1, GREEN), cyl(.3, .16, 0, 2.08, -.3, DULL)], script=SCRIPT + "drill", merge=True)
P1["plant_lathe"] = prop([s(3.0, 1.1, .7, 0, 0, 0, "none"), *[b(.5, .7, .6, x, 0, 0, "plant_enamel") for x in (-1.15, 1.15)], b(3.0, .14, .44, 0, .7, 0, STEEL), *[b(3.0, .05, .06, 0, .84, z, STEEL) for z in (-.14, .14)], b(.7, .5, .5, -1.1, .84, 0, "plant_enamel", r=.04), rod("x", .34, .12, -.68, 1.12, 0, STEEL),
                          b(.4, .1, .5, .1, .88, 0, GREEN), b(.1, .12, .1, .1, .98, .1, STEEL), b(.3, .36, .3, 1.0, .88, 0, "plant_enamel"), rod("x", .06, .4, .75, 1.12, 0, STEEL), *wheel(.1, .85, .36, .22, STEEL), *wheel(1.22, 1.12, 0, .22, STEEL, "x"), rod("x", .08, .95, .1, 1.12, 0, BRASS)], script=SCRIPT + "lathe", merge=True)
P1["plant_toolboard"] = prop([b(2.4, 1.2, .03, 0, 0, .015, "#30473c r0.7"), b(2.5, .05, .06, 0, 1.2, .03, WOOD), b(2.5, .05, .06, 0, -.05, .03, WOOD),
                              *[q for i in range(7) for q in (b(.03, .3 + i * .05, .015, -1.05 + i * .13, .75 - i * .05, .045, STEEL), rod("z", .075 + i * .005, .015, -1.05 + i * .13, .74 - i * .05, .045, STEEL), rod("z", .075 + i * .005, .015, -1.05 + i * .13, 1.06, .045, STEEL))],
                              *[q for i in range(4) for q in (cyl(.03, .3, .05 + i * .16, .45, .05, WOOD), b(.13, .05 + i * .01, .05, .05 + i * .16, .75, .05, DULL))], *[q for i in range(3) for q in (cyl(.04, .14, .75 + i * .15, .9, .05, RED), cyl(.012, .25, .75 + i * .15, .65, .05, STEEL))],
                              prism([[0, 0], [.7, .03], [.7, .1], [0, .16]], .01, .3, .12, .05, STEEL), b(.14, .16, .03, .26, .12, .05, WOOD)], merge=True)
P1["plant_line_shaft"] = prop([*[q for x in (-6, -2, 2, 6) for q in (b(.12, .75, .12, x, -.05, 0, GREEN), b(.24, .22, .2, x, -.12, 0, "plant_enamel"), b(.4, .04, .3, x, .68, 0, GREEN))]], script=SCRIPT + "line_shaft", merge=True)
P1["plant_shelves"] = prop([s(2.0, 2.2, .5, 0, 0, 0, "none"), *[b(.05, 2.2, .05, x, 0, z, "plant_enamel") for x in (-.98, .98) for z in (-.22, .22)], *[b(2.0, .03, .5, 0, y, 0, "plant_plate") for y in (.15, .7, 1.25, 1.8)],
                            b(.5, .34, .36, -.65, .18, 0, "#6b4a2c r0.8"), b(.4, .24, .36, 0, .18, 0, "plant_red"), rod("x", .3, .3, .6, .34, 0, DULL), *[rod("z", .3, .08, -.75 + i * .1, .89, 0, STEEL) for i in range(4)], b(.5, .3, .34, .1, .73, 0, "#7d6038 r0.8"), b(.34, .22, .3, .7, .73, 0, BLACK),
                            *[cyl(.16, .22, -.8 + i * .2, 1.28, .05, [GREEN, RED, BLACK, "#8a7a45 r0.6"][i % 4]) for i in range(5)], b(.6, .28, .32, .6, 1.28, 0, "#6b4a2c r0.8"), b(.9, .16, .3, -.4, 1.83, 0, "#8d8364 r0.9"), rod("z", .34, .1, .55, 2.0, 0, COPPER), rod("z", .24, .1, .8, 1.95, 0, COPPER)], merge=True)
P1["plant_crate"] = prop([s(1.0, .8, .8, 0, 0, 0, "#6f5230 r0.85"), *[b(1.04, .1, .84, 0, y, 0, "#584022 r0.85") for y in (0, .35, .7)], *[b(.1, .8, .86, x, 0, 0, "#584022 r0.85") for x in (-.44, .44)]], merge=True)
P1["plant_drum"] = prop([s(.58, .88, .58, 0, 0, 0, "none"), cyl(.58, .88, 0, 0, 0, "#23382f r0.45 m0.2"), *[cyl(.61, .03, 0, y, 0, DULL) for y in (0, .28, .57, .85)], cyl(.06, .02, .16, .88, 0, BRASS)])
P1["plant_battery"] = prop([s(3.0, 1.55, .62, 0, 0, 0, "none"), *[b(3.0, .06, .5, 0, y, 0, WOOD) for y in (.3, 1.0)], *[b(.08, 1.0, .5, x, 0, 0, WOOD) for x in (-1.46, -.5, .5, 1.46)],
                            *[q for y in (.36, 1.06) for i in range(9) for x in [-1.32 + i * .33] for q in (b(.28, .42, .38, x, y, 0, "#8fb8a6 r0.08 a0.28"), b(.25, .27, .34, x, y + .02, 0, "#4f7f74 r0.1 a0.5"), *[b(.012, .3, .3, x + d, y + .03, 0, "#3c3833 r0.7") for d in (-.08, -.03, .03, .08)], cyl(.035, .1, x - .07, y + .38, 0, DULL), cyl(.035, .1, x + .07, y + .38, 0, "#8c3a22 r0.5"))],
                            *[rod("x", .02, 2.8, 0, y, z, COPPER) for y in (.84, 1.54) for z in (.06, -.06)]], merge=True)

# --- Rooms for people
P1["plant_lockers"] = prop([s(2.4, 1.9, .5, 0, .1, 0, "none"), b(2.4, .1, .46, 0, 0, 0, BLACK), b(2.4, 1.86, .02, 0, .1, -.24, GREEN), *[b(.02, 1.86, .5, -1.19 + i * .397, .1, 0, GREEN) for i in range(7)], b(2.42, .04, .52, 0, 1.94, 0, GREEN), b(2.4, .02, .48, 0, 1.6, 0, GREEN)], script=SCRIPT + "lockers", merge=True)
P1["plant_bench"] = prop([s(1.8, .05, .36, 0, .42, 0, WOOD), *[b(.06, .42, .3, x, 0, 0, BLACK) for x in (-.75, .75)], b(1.5, .05, .05, 0, .2, 0, BLACK)], seats=[{"at": [x, .47, 0], "size": [.58, .95, .45]} for x in (-.58, 0, .58)])
P1["plant_chair"] = prop([s(.42, .04, .42, 0, .44, 0, WOOD), *[b(.04, .44, .04, x, 0, .18, WOOD) for x in (-.18, .18)], *[b(.04, .95, .04, x, 0, -.19, WOOD) for x in (-.18, .18)], b(.36, .08, .025, 0, .82, -.19, WOOD), b(.36, .06, .025, 0, .64, -.19, WOOD), *[b(.02, .02, .34, x, .2, 0, WOOD) for x in (-.18, .18)]], seats=[{"at": [0, .48, 0], "size": [.5, 1.0, .5]}], merge=True)
P1["plant_swivel_chair"] = prop([b(.48, .07, .46, 0, .43, 0, "#3a2016 r0.45", r=.025), s(.46, .44, .44, 0, 0, 0, "none"), cyl(.05, .32, 0, .12, 0, STEEL), *[b(.5, .05, .06, 0, .06, 0, BLACK, turn=[0, a, 0]) for a in (0, 90)], *[sph(.06, .06, .06, x, 0, z, BLACK, sides=8) for x, z in ((.24, 0), (-.24, 0), (0, .24), (0, -.24))],
                                 b(.44, .34, .05, 0, .62, -.22, "#3a2016 r0.45", r=.02), *[b(.04, .24, .03, x, .46, -.24, STEEL) for x in (-.12, .12)]], seats=[{"at": [0, .5, 0], "size": [.55, 1.0, .55]}], merge=True)
P1["plant_table"] = prop([s(2.2, .05, .9, 0, .72, 0, "plant_enamel"), b(2.24, .02, .94, 0, .745, 0, "#a88a5c r0.6"), *[s(.07, .72, .07, x, 0, z, BLACK) for x in (-1.0, 1.0) for z in (-.36, .36)]], merge=True)
P1["plant_small_table"] = prop([s(.8, .04, .8, 0, .7, 0, WOOD), cyl(.08, .7, 0, 0, 0, BLACK), cyl(.5, .04, 0, 0, 0, BLACK)])
P1["plant_mess_things"] = prop([*[q for x, z in ((-.7, .2), (.1, -.25), (.75, .22)) for q in (cyl(.24, .015, x, .765, z, "#e6e2d4 r0.3"), cyl(.075, .09, x + .2, .765, z - .05, "#e6e2d4 r0.3"))], cyl(.07, .13, 0, .765, .05, "#8d2a1c r0.4"), cyl(.05, .12, -.15, .765, .0, "#d8cfb4 r0.4"),
                                b(.3, .004, .4, -.35, .766, -.2, "#ddd5c0 r0.9", turn=[0, 20, 0])], merge=True)
P1["plant_icebox"] = prop([s(.8, 1.5, .6, 0, 0, 0, WOOD), b(.84, .05, .64, 0, 1.5, 0, WOOD)], script=SCRIPT + "cupboard", merge=True)
P1["plant_counter"] = prop([s(2.4, .86, .6, 0, 0, 0, "plant_enamel"), b(2.46, .04, .66, 0, .86, 0, "#e3dfd2 r0.3"), b(2.46, .5, .03, 0, .9, -.31, "#e3dfd2 r0.3"), b(.6, .012, .4, -.5, .9, .02, "#b9b5a8 r0.25"), b(.54, .004, .34, -.5, .912, .02, "#3b3d3a r0.3"), cyl(.05, .005, -.5, .915, .02, STEEL)], script=SCRIPT + "cupboard", merge=True)
P1["plant_bunk"] = prop([*[s(.05, 1.75, .05, x, 0, z, "plant_enamel") for x in (-1.0, 1.0) for z in (-.42, .42)], *[q for y in (.4, 1.3) for q in (s(2.0, .06, .84, 0, y, 0, "plant_enamel"), b(1.94, .12, .8, 0, y + .06, 0, "#cfc7b0 r0.9", r=.04), b(1.3, .05, .84, .3, y + .16, 0, "#4a4a3c r0.95", r=.02), b(.36, .1, .56, -.76, y + .17, 0, "#ddd6c2 r0.9", r=.045))],
                         *[b(2.0, .03, .03, 0, y, z, GREEN) for y in (1.7,) for z in (-.42, .42)]], script=SCRIPT + "bunk", seats=[{"at": [.3, .62, .2], "size": [1.2, 1.1, .5]}], merge=True)
P1["plant_footlocker"] = prop([s(.8, .4, .44, 0, 0, 0, "#3c4a35 r0.7"), *[b(.03, .4, .46, x, 0, 0, BRASS) for x in (-.3, .3)], b(.1, .08, .02, 0, .28, .225, BRASS)], script=SCRIPT + "cupboard")
P1["plant_desk"] = prop([s(1.8, .05, .9, 0, .74, 0, WOOD), *[s(.44, .72, .82, x, .02, 0, WOOD) for x in (-.65, .65)], *[q for x in (-.65, .65) for y in (.08,) for q in (b(.38, .19, .02, x, y, .415, "#6d482a r0.5"), b(.1, .02, .02, x, y + .09, .43, BRASS))], b(.7, .006, .5, 0, .79, .1, "#24382e r0.8"), b(.24, .08, .32, -.6, .79, -.1, "#8d8364 r0.9"), cyl(.08, .1, .3, .79, -.3, BRASS)], script=SCRIPT + "cupboard", merge=True)
P1["plant_drafting"] = prop([b(1.7, .04, 1.1, 0, .98, 0, "#a88a5c r0.6", turn=[18, 0, 0]), s(1.6, .9, .7, 0, 0, 0, "none"), *[b(.07, .95, .07, x, 0, z, BLACK) for x in (-.7, .7) for z in (-.25, .25)], b(1.7, .05, .05, 0, .84, .54, WOOD), b(1.4, .02, .04, 0, 1.02, .1, STEEL, turn=[18, 0, 0])], merge=True)
P1["plant_plan_chest"] = prop([s(1.3, .9, .9, 0, 0, 0, WOOD), *[q for i in (0, 2, 4, 6) for q in (b(1.2, .1, .02, 0, .06 + i * .118, .455, "#6d482a r0.5"), *[b(.1, .02, .02, x, .1 + i * .118, .47, BRASS) for x in (-.35, .35)])], *[rod("x", .06, .9, 0, .93, z, "#dcd6c4 r0.9") for z in (-.2, -.1, .05)]], script=SCRIPT + "cupboard", merge=True)
P1["plant_bookcase"] = prop([s(1.4, 2.1, .34, 0, 0, 0, "none"), b(1.4, 2.1, .03, 0, 0, -.155, WOOD), *[b(.04, 2.1, .34, x, 0, 0, WOOD) for x in (-.68, .68)], *[b(1.36, .03, .32, 0, y, 0, WOOD) for y in (.06, .5, .94, 1.38, 1.82)], b(1.46, .06, .38, 0, 2.08, 0, WOOD), *[q for i, y in enumerate((.09, .53, .97, 1.41)) for q in books(26 - i * 3, 1.3, y, 0, seed=i * 5)]], merge=True)
P1["plant_rug"] = prop([b(3.0, .012, 2.0, 0, 0, 0, "#4c1f1a r0.95"), b(2.7, .014, 1.7, 0, 0, 0, "#1c342b r0.95"), b(2.5, .016, 1.5, 0, 0, 0, "#6e2b20 r0.95"), b(.9, .018, .9, 0, 0, 0, "#b08a4c r0.95", turn=[0, 45, 0]), b(.7, .02, .7, 0, 0, 0, "#1c342b r0.95", turn=[0, 45, 0])], merge=True)
P1["plant_console"] = prop([s(3.0, .8, .6, 0, 0, 0, "plant_enamel"), prism([[-.3, 0], [.34, 0], [.34, .06], [-.3, .3]], 3.0, 0, .8, 0, "plant_enamel", turn=[0, -90, 0]), b(3.06, .03, .66, 0, .79, 0, BRASS), b(3.1, .1, .5, 0, 0, 0, BLACK)], script=SCRIPT + "console", merge=True)
P1["plant_fire_buckets"] = prop([b(1.3, .1, .04, 0, 1.2, .02, "#7a1d14 r0.5"), *[q for x in (-.42, 0, .42) for q in (lathe([[.1, 0], [.14, .26], [.13, .26], [.09, .02], [0, .02]], x, .82, .17, "#9a2015 r0.4", sides=16), tube([[x - .13, 1.06, .17], [x, 1.2, .1], [x + .13, 1.06, .17]], .006, STEEL), cyl(.24, .02, x, 1.02, .17, "#a08c62 r1"))]], merge=True)
P1["plant_guard"] = prop([hit(2.0, 1.0, .08, 0, 0, 0), *[cyl(.045, 1.0, x, 0, 0, BRASS) for x in (-.97, .97)], *[rod("x", .035, 2, 0, y, 0, BRASS) for y in (.5, .97)], *[sph(.08, .08, .08, x, .98, 0, BRASS, sides=10) for x in (-.97, .97)]], merge=True)
P1["plant_vitrine"] = prop([s(1.2, .8, .6, 0, 0, 0, WOOD), b(1.24, .04, .64, 0, .8, 0, BRASS), b(1.16, .5, .56, 0, .84, 0, "#bcd0cc r0.05 a0.12"), b(.5, .06, .24, 0, .86, 0, GREEN), rod("x", .13, .24, .2, 1.04, 0, GREEN), *[b(.03, .16, .03, -.25, .9, z, BRASS) for z in (0, .1)], rod("z", .02, .14, -.25, 1.04, .05, STEEL)], script=SCRIPT + "model", merge=True)

# --- Fuller rooms
def inlay(points, x, z, y, yaw, mat):
    """A flat cut-out lying on the floor, turned about its own origin."""
    h, a = max(p[1] for p in points), math.radians(yaw)
    return prism(points, .004, x - math.sin(a) * h / 2, y - h / 2, z - math.cos(a) * h / 2, mat, turn=[-90, yaw, 0])


P1["plant_medallion"] = prop([cyl(5.6, .006, 0, 0, 0, BRASS), cyl(5.45, .008, 0, 0, 0, "marble_black"), cyl(4.6, .01, 0, 0, 0, BRASS), cyl(4.5, .012, 0, 0, 0, "plant_marble"),
                              *[inlay([[0, 0], [.2, .7], [0, 2.15 if i % 2 == 0 else 1.6], [-.2, .7]], 0, 0, .013 + i % 2 * .002, i * 22.5, GREEN if i % 2 == 0 else BRASS) for i in range(16)],
                              cyl(1.3, .018, 0, 0, 0, BRASS), cyl(1.2, .02, 0, 0, 0, "marble_black"), inlay([[-.18, 0], [.12, .52], [-.04, .52], [.2, 1.0], [-.16, .44], [.02, .44]], 0, .5, .022, 0, BRASS)], merge=True)
P1["plant_stove"] = prop([s(.9, .06, .9, 0, 0, 0, BLACK), s(.55, 1.1, .55, 0, .06, 0, "none"), lathe([[0, .1], [.2, .1], [.22, .2], [.16, .3], [.2, .42], [.29, .6], [.27, .85], [.2, .95], [.22, 1.0], [.22, 1.04], [0, 1.06]], 0, 0, 0, "plant_iron", sides=20),
                          *[b(.05, .16, .05, x, .04, z, BLACK) for x in (-.16, .16) for z in (-.16, .16)], cyl(.14, 2.6, 0, 1.0, -.08, "plant_iron"), *[cyl(.17, .04, 0, y, -.08, BLACK) for y in (1.5, 2.4)], cyl(.2, .16, .12, 1.05, .08, "#24465c r0.25"), rod("x", .02, .2, .12, 1.24, .08, BLACK)], script=SCRIPT + "cupboard", merge=True)
P1["plant_files"] = prop([s(.5, 1.32, .6, 0, 0, 0, GREEN), b(.52, .03, .62, 0, 1.32, 0, BRASS)], script=SCRIPT + "cupboard", merge=True)
P1["plant_coats"] = prop([b(2.6, .14, .03, 0, 1.68, .02, WOOD), *[rod("z", .02, .1, -1.1 + i * .44, 1.74, .08, BRASS) for i in range(6)],
                          *[q for i, m in ((0, "#3a3a30 r0.95"), (1, "#26303c r0.95"), (3, "#4a3524 r0.95"), (5, "#2d3a30 r0.95")) for q in (lathe([[.04, 1.72], [.16, 1.62], [.19, 1.3], [.22, .72], [0, .72]], -1.1 + i * .44, 0, .1, m, sides=10), sph(.24, .1, .28, -1.1 + i * .44, 1.8, .14, m, sides=12))],
                          *[q for i in range(4) for q in (b(.1, .26, .1, -1.1 + i * .5 + (i % 2) * .1, 0, .14, BLACK), b(.1, .09, .26, -1.1 + i * .5 + (i % 2) * .1, 0, .22, BLACK), b(.1, .26, .1, -.97 + i * .5 + (i % 2) * .1, 0, .14, BLACK), b(.1, .09, .26, -.97 + i * .5 + (i % 2) * .1, 0, .22, BLACK))]], merge=True)
P1["plant_forge"] = prop([s(1.7, .84, 1.2, 0, 0, 0, "basement_brick"), b(1.8, .06, 1.3, 0, .82, 0, DULL), b(1.0, .02, .76, 0, .875, 0, BLACK), *[b(.05, .9, .05, x, .86, -.55, BLACK) for x in (-.8, .8)],
                          lathe([[.95, 1.75], [.98, 1.75], [.98, 1.85], [.22, 2.7], [.18, 2.7], [.9, 1.85]], 0, 0, 0, "plant_iron", sides=4, turn=[0, 45, 0]), cyl(.42, 1.1, 0, 2.65, 0, "plant_iron"),
                          s(.34, .5, .34, 1.45, 0, 1.0, "#4a3220 r0.9"), b(.42, .08, .22, 1.45, .5, 1.0, BLACK), b(.16, .14, .14, 1.45, .56, 1.0, BLACK), b(.62, .16, .16, 1.45, .69, 1.0, DULL), lathe([[.08, 0], [.03, .22], [0, .26]], 1.89, .64, 1.0, DULL, sides=12, turn=[0, 0, -90]),
                          prism([[-.4, -.02], [.3, -.16], [.3, .16], [-.4, .02]], .5, -.85, .95, -.1, "#3a2016 r0.7", turn=[0, 90, 0]), b(.06, 1.35, .06, -.85, 0, .35, BLACK), cyl(.5, .5, 1.45, 0, -.1, DULL), cyl(.45, .02, 1.45, .46, -.1, "#1c2a2c r0.05")], script=SCRIPT + "forge", merge=True)
P1["plant_spares"] = prop([s(2.6, .08, 1.3, 0, .74, 0, "plant_plate"), *[s(.14, .74, .14, x, 0, z, "plant_enamel") for x in (-1.15, 1.15) for z in (-.5, .5)], b(2.4, .05, 1.1, 0, .18, 0, "plant_plate"),
                           cyl(.7, .1, -.75, .82, .05, DULL), *[b(.09, .1, .09, -.75 + math.cos(i * math.tau / 18) * .37, .82, .05 + math.sin(i * math.tau / 18) * .37, DULL, turn=[0, -i * 20, 0]) for i in range(18)], cyl(.2, .16, -.75, .82, .05, BRASS),
                           rod("x", .1, 1.1, .55, .9, -.25, STEEL), rod("z", .3, .14, .02, .9, -.25, BRASS), rod("z", .22, .14, 1.08, .9, -.25, BRASS), cyl(.3, .24, .3, .82, .35, STEEL), *[cyl(.31, .015, .3, y, .35, BLACK) for y in (.88, .93, .98)], cyl(.24, .05, .85, .82, .3, BRASS), cyl(.18, .05, 1.1, .82, .42, BRASS),
                           b(.7, .3, .5, -.6, .23, 0, "#6b4a2c r0.8"), rod("x", .34, .6, .4, .4, .1, DULL), b(.5, .002, .36, .55, .822, .0, "#dbe3e6 r0.9", turn=[0, 12, 0])], merge=True)
P1["plant_wheel_rack"] = prop([s(3.0, .1, .7, 0, 0, 0, BLACK), *[b(.07, 1.1, .07, x, .1, z, BLACK) for x in (-1.45, 0, 1.45) for z in (-.3, .3)], s(3.0, 1.2, .6, 0, 0, 0, "none"),
                               *[q for i, (x, d) in enumerate(((-1.1, 1.5), (-.7, 1.2), (-.35, 1.35), (.35, 1.0), (.75, 1.5), (1.15, .9))) for q in (rod("x", d, .06, x, d / 2 + .1, 0, ["#8a2d1c r0.55", GREEN, DULL][i % 3]), rod("x", d * .82, .065, x, d / 2 + .1, 0, BLACK), rod("x", .2, .12, x, d / 2 + .1, 0, BRASS), *[b(.075, d * .84, .07, x, .1 + d * .08, 0, ["#8a2d1c r0.55", GREEN, DULL][i % 3], turn=[a, 0, 0]) for a in (0, 60, 120)])]], merge=True)


# --- Things that live in their scripts
for kind, boxes in {
    "works": [], "sign": [], "gauge_wall": [], "organ": [], "whistle": [], "listening_pipe": [], "tubes": [], "phone": [], "recorder": [], "punch_clock": [], "coal_heap": [], "shovels": [], "chess": [], "coffee": [],
    "unknown": [], "oil_can": [], "cards": [], "autostart": [], "poster": []}.items():
    P1["plant_" + kind] = prop(boxes, script=SCRIPT + kind)
P1["plant_tap"] = {"boxes": [], "script": "res://game/props/tap.gd"}
P1["plant_old_chair"] = P1["plant_chair"] | {"boxes": [{**q, "material": "#2d2119 r0.9"} if q["material"] == WOOD else q for q in P1["plant_chair"]["boxes"]]}


def write():
    wprops("plant", P1)
