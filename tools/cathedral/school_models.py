#!/usr/bin/env python3
"""Carves the sea birds of the north gallery and makes the old instruments in its case.

  python3 tools/cathedral/school_models.py      art/models/cathedral_school/birds.glb and instruments.glb
"""
import math
import sys
from pathlib import Path

import numpy as np
from shapely.geometry import Point, Polygon, box as rect

sys.path.insert(0, str(Path(__file__).resolve().parent))
from mesh import Mesh, write

STONE, WOOD, METAL = "cathedral_carved_loose", "cathedral_oak_loose", "cathedral_iron"


def smooth(rows, steps=5):
    """Points between the rows given, along a curve through them."""
    p = np.array(rows, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, steps, endpoint=False):
            a, b, c, d = p[i - 1:i + 3]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack([out, p[-2]])


def loft(m, rows, material, sides=14, steps=5, x=0.0):
    """A skin over rings along a path in the plane of y and z. Each row is [y, z, half its width, half its height], or with x fifth."""
    rows = [list(r) + [0.0] * (5 - len(r)) for r in rows]
    q = smooth(rows, steps)
    q[:, 2:4] = np.maximum(q[:, 2:4], 0.0006)
    along = np.gradient(q[:, [4, 0, 1]], axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-9
    rings = []
    for r, a in zip(q, along):
        out = np.array([0, a[2], -a[1]])
        out /= np.linalg.norm(out) + 1e-9
        t = np.linspace(0, 2 * math.pi, sides, endpoint=False)
        rings.append(np.array([r[4] + x, r[0], r[1]]) + np.outer(np.cos(t) * r[2], [1, 0, 0]) + np.outer(np.sin(t) * r[3], out))
    rings = [np.repeat(rings[0].mean(0, keepdims=True), sides, 0)] + rings + [np.repeat(rings[-1].mean(0, keepdims=True), sides, 0)]
    m.grid(rings, material, closed=True)
    # Turn it the right way out, whichever way its path ran.
    p, n, uv, t = m.parts[material][-1]
    if np.mean(np.sum((p - p.mean(0)) * n, axis=1)) < 0:
        m.parts[material][-1] = (p, -n, uv, t[:, ::-1])
    return m


def bird(body, wing, eye, legs=0.0, spread=False, bill=None):
    m = Mesh()
    loft(m, [[y + legs, z, a, b] for y, z, a, b in body], STONE, 16)
    if bill:
        loft(m, [[y + legs, z, a, b] for y, z, a, b in bill], STONE, 10)
    for side in (-1, 1):
        if spread: # Held out to dry
            rows = [[y + legs, z, w, h, side * x] for x, y, z, w, h in wing]
            own = Mesh()
            top = np.array([[side * x, y + legs + h, z] for x, y, z, w, h in wing])
            low = np.array([[side * x, y + legs - h * (0.75 + 0.25 * math.cos(i * math.pi)), z + 0.012] for i, (x, y, z, w, h) in enumerate(wing)])
            back = [0, 0, -0.022]
            own.grid([top, low], STONE, flip=side > 0)
            own.grid([top + back, low + back], STONE, flip=side < 0)
            own.grid([top, top + back], STONE, flip=side < 0)
            own.grid([low, low + back], STONE, flip=side > 0)
            m.placed(own)
        else:
            loft(m, [[y + legs, z, w, h, side * x] for x, y, z, w, h in wing], STONE, 10, 4)
        m.lathe([[0.0001, -0.004], [0.006, 0], [0.0001, 0.004]], (side * eye[0], eye[1] + legs, eye[2]), "cathedral_iron", 8)
        if legs:
            loft(m, [[0.0, 0.012, .011, .011, side * .03], [legs + .05, 0.0, .013, .013, side * .035]], STONE, 6, 2)
            loft(m, [[0.006, -.01, .012, .006, side * .03], [0.006, .05, .024, .005, side * .034], [0.005, .06, .02, .003, side * .034]], STONE, 8, 2)
    # The rock it stands on, uneven as if by the sea
    rock = [[0.0001, -.07], [.135, -.07], [.13, -.035], [.115, -.008], [.07, .006], [0.0001, .008]]
    m.lathe(rock, (0, 0, 0), STONE, 9, sharp=60)
    return m


def folded(x, y, z, long, wide, tip):
    """A folded wing from the shoulder back to its tip: `tip` is [y, z]."""
    return [[x * .8, y + wide * .5, z + .02, .006, .02], [x, y, z, .016, wide * .75], [x * .98, y * .6 + tip[0] * .4, z * .6 + tip[1] * .4, .016, wide * .8], [x * .62, y * .25 + tip[0] * .75, z * .25 + tip[1] * .75, .011, wide * .42], [x * .22, tip[0], tip[1], .004, .008]]


BIRDS = {
    "puffin": bird([[.05, -.13, .02, .008], [.07, -.09, .05, .03], [.12, -.03, .078, .075], [.20, .0, .085, .085], [.28, .02, .064, .062], [.335, .035, .053, .052], [.355, .055, .045, .05], [.35, .078, .018, .047], [.342, .105, .012, .036], [.33, .13, .004, .008]],
                   folded(.08, .22, -.01, .2, .055, [.07, -.13]), (.048, .352, .05), .03),
    "gull": bird([[.09, -.27, .012, .006], [.095, -.2, .04, .02], [.10, -.08, .078, .062], [.12, .04, .085, .08], [.17, .115, .058, .058], [.225, .135, .042, .044], [.262, .155, .040, .040], [.262, .185, .024, .024], [.254, .215, .011, .013], [.24, .25, .005, .010]],
                 folded(.08, .135, .03, .3, .05, [.10, -.30]), (.036, .268, .165), .10),
    "cormorant": bird([[.03, -.20, .03, .008], [.05, -.12, .045, .025], [.13, -.04, .07, .065], [.24, .0, .072, .07], [.33, .025, .045, .045], [.40, .012, .028, .028], [.47, .012, .025, .025], [.515, .035, .028, .028], [.52, .07, .018, .018], [.515, .115, .008, .008], [.50, .145, .004, .008]],
                      [[.05, .30, -.01, .02, .05], [.13, .345, -.02, .02, .075], [.20, .375, -.03, .02, .10], [.265, .33, -.035, .02, .12], [.32, .285, -.04, .02, .11], [.355, .25, -.045, .02, .05]], (.026, .522, .045), .03, spread=True),
    "gannet": bird([[.04, -.17, .015, .006], [.07, -.11, .045, .03], [.13, -.04, .074, .07], [.23, .0, .076, .076], [.32, .02, .045, .045], [.41, .025, .032, .032], [.475, .032, .033, .034], [.515, .05, .024, .026], [.56, .075, .011, .012], [.61, .10, .003, .004]],
                   folded(.074, .24, -.005, .3, .05, [.04, -.19]), (.028, .492, .048), .04),
    "tern": bird([[.13, -.30, .003, .003], [.12, -.22, .018, .010], [.105, -.12, .045, .035], [.11, -.02, .058, .052], [.135, .07, .05, .048], [.18, .125, .036, .036], [.215, .15, .034, .034], [.22, .175, .022, .022], [.215, .205, .007, .008], [.20, .25, .002, .003]],
                 folded(.056, .125, .03, .3, .036, [.145, -.33]), (.031, .224, .155), .06),
    "guillemot": bird([[.03, -.09, .02, .008], [.06, -.07, .045, .03], [.13, -.025, .07, .065], [.24, .0, .072, .07], [.34, .015, .048, .048], [.41, .025, .036, .036], [.45, .042, .034, .034], [.452, .068, .018, .018], [.445, .10, .007, .008], [.435, .135, .002, .003]],
                      folded(.072, .25, -.005, .2, .05, [.05, -.10]), (.031, .458, .052), .02),
    "pelican": bird([[.10, -.26, .03, .008], [.10, -.18, .06, .03], [.11, -.06, .10, .085], [.14, .05, .10, .09], [.21, .11, .055, .055], [.30, .10, .032, .034], [.38, .085, .030, .032], [.435, .10, .034, .036], [.44, .135, .026, .028]],
                    folded(.098, .165, .02, .3, .065, [.09, -.25]), (.030, .447, .11), .08,
                    bill=[[.44, .12, .018, .018], [.41, .165, .022, .03], [.355, .20, .024, .036], [.29, .222, .018, .025], [.235, .235, .006, .008]]),
    "eider": bird([[.10, -.21, .01, .006], [.085, -.15, .05, .025], [.075, -.05, .095, .07], [.09, .06, .092, .078], [.15, .12, .055, .055], [.205, .125, .042, .044], [.245, .145, .042, .042], [.235, .185, .026, .026], [.215, .225, .018, .012], [.205, .245, .010, .006]],
                  folded(.088, .10, .03, .2, .05, [.09, -.19]), (.038, .252, .155), .02),
    "petrel": bird([[.07, -.13, .02, .005], [.07, -.09, .028, .015], [.072, -.02, .042, .036], [.085, .04, .040, .036], [.115, .07, .028, .028], [.13, .088, .026, .026], [.127, .108, .012, .013], [.12, .125, .005, .006], [.11, .132, .002, .003]],
                   folded(.042, .085, .01, .15, .024, [.085, -.155]), (.023, .134, .094), .03),
}


def tube(m, path, material, sides=12, steps=6):
    """A pipe along [x, y, z, radius]."""
    q = smooth(path, steps)
    p, r = q[:, :3], q[:, 3]
    along = np.gradient(p, axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    side, rings = np.array([0, 0, 1.0]), []
    for c, a, k in zip(p, along, r):
        side = side - a * side.dot(a)
        side /= np.linalg.norm(side)
        up = np.cross(a, side)
        t = np.linspace(0, 2 * math.pi, sides, endpoint=False)
        rings.append(c + k * (np.outer(np.cos(t), side) + np.outer(np.sin(t), up)))
    rings = [np.repeat(p[:1], sides, 0)] + rings + [np.repeat(p[-1:], sides, 0)]
    m.grid(rings, material, closed=True)
    a, n, uv, t = m.parts[material][-1]
    middle = np.repeat(np.vstack([p[:1], p, p[-1:]]), sides + 1, 0)
    if np.mean(np.sum((a - middle) * n, axis=1)) < 0:
        m.parts[material][-1] = (a, -n, uv, t[:, ::-1])
    return m


def serpent():
    wood, brass = Mesh(), Mesh()
    bends = [[-.02, .80, .013], [.05, .74, .016], [.12, .66, .019], [.10, .56, .022], [.0, .50, .025], [-.10, .44, .028], [-.12, .34, .031], [-.03, .27, .034], [.08, .24, .037], [.145, .15, .041], [.10, .05, .045], [-.02, .03, .049], [-.12, .08, .053], [-.165, .18, .058]]
    tube(wood, [[x, y - .42, 0, r] for x, y, r in bends], WOOD, 14, 7)
    tube(brass, [[-.02, .38, 0, .0145], [-.065, .42, .0, .009], [-.10, .415, .02, .007], [-.125, .39, .035, .006]], METAL, 10)
    brass.lathe([[0.005, 0], [.007, .008], [.015, .022], [.016, .026], [.011, .024]], (-.132, .366, .037), METAL, 14)
    for x, y, r in ((bends[-1][0], bends[-1][1], .0605), (bends[6][0], bends[6][1], .033), (bends[2][0], bends[2][1], .021)):
        tube(brass, [[x - .004, y - .42 - .010, 0, r], [x, y - .42, 0, r], [x + .002, y - .42 + .010, 0, r]], METAL, 14, 2)
    for x, y, r in ((.0, .50, .025), (-.045, .476, .026), (-.09, .449, .027), (.0, .262, .035), (.045, .25, .036), (.088, .235, .038)): # The six holes
        brass.lathe([[.0001, 0], [.008, 0], [.008, .004], [.0001, .004]], (x, y - .42, r), METAL, 10, )
    return wood, brass


def outline(rows, steps=6):
    right = smooth(rows, steps)
    return Polygon(np.vstack([right, right[::-1] * [-1, 1]])).buffer(0)


def viol():
    wood, dark = Mesh(), Mesh()
    body = outline([[.0, -.24], [.07, -.235], [.12, -.19], [.13, -.12], [.105, -.06], [.075, -.02], [.078, .03], [.098, .06], [.095, .11], [.06, .15], [.02, .19], [.0, .20]])
    wood.slab(body.buffer(-.004), .075, WOOD, 0)
    wood.slab(body, .006, WOOD, .040).slab(body, .006, WOOD, -.040)
    wood.slab(rect(-.018, .17, .018, .42), .022, WOOD, .028)
    tube(wood, [[0, .42, .028, .015], [0, .49, .018, .013], [0, .53, -.005, .012], [0, .545, -.03, .016], [0, .53, -.045, .009]], WOOD, 10)
    dark.slab(rect(-.021, .04, .021, .43), .008, METAL, .052) # Fingerboard
    dark.slab(Polygon([[-.012, -.235], [.012, -.235], [.026, -.12], [-.026, -.12]]), .007, METAL, .052)
    wood.slab(outline([[0, 0], [.036, 0], [.034, .012], [.016, .02], [.022, .034], [0, .036]], 3), .006, WOOD, 0, at=(0, -.075, .043), basis=[[1, 0, 0], [0, 0, -1], [0, 1, 0]])
    for side in (-1, 1): # Sound holes, and pegs
        dark.slab(Polygon([[side * .05, -.11], [side * .058, -.11], [side * .052, -.06], [side * .058, -.01], [side * .048, -.012], [side * .043, -.06]]), .002, METAL, .0435)
        for i in range(3):
            dark.slab(rect(-.032 if side < 0 else .008, .455 + i * .022, -.008 if side < 0 else .032, .463 + i * .022), .008, METAL, .018)
    for i in range(6):
        x = (i - 2.5)
        dark.placed(_rod((x * .0072, -.125, .057), (x * .0085, -.073, .080)), (0, 0, 0)).placed(_rod((x * .0085, -.073, .080), (x * .0052, .43, .060)), (0, 0, 0))
    return wood, dark


def _rod(a, b, r=.0007, material=METAL, sides=5):
    m = Mesh()
    return tube(m, [[*a, r], [*[(p + q) / 2 for p, q in zip(a, b)], r], [*b, r]], material, sides, 1)


def bow():
    wood = Mesh()
    tube(wood, [[0, -.31, 0, .005], [0, -.1, .012, .0045], [0, .12, .012, .004], [0, .29, .0, .0035], [0, .31, -.018, .005]], WOOD, 8)
    wood.slab(rect(-.005, -.29, .005, -.24), .022, WOOD, -.012)
    hair = Mesh()
    hair.slab(rect(-.004, -.27, .004, .305), .0015, METAL, -.022)
    return wood, hair


def hurdy():
    wood, dark = Mesh(), Mesh()
    body = outline([[.0, -.22], [.075, -.21], [.115, -.16], [.115, -.10], [.085, -.05], [.088, .0], [.082, .06], [.05, .11], [.0, .12]])
    wood.slab(body.buffer(-.005), .10, WOOD).slab(body, .007, WOOD, .052).slab(body, .007, WOOD, -.052)
    wood.slab(rect(-.032, -.02, .032, .24), .05, WOOD, .081) # The key box
    wood.slab(rect(-.036, -.022, .036, .242), .006, WOOD, .109)
    wood.slab(rect(-.028, .10, .028, .33), .035, WOOD, .03)
    tube(wood, [[0, .32, .03, .02], [0, .36, .02, .018], [0, .385, -.005, .016], [0, .375, -.03, .010]], WOOD, 10)
    for i in range(4):
        for side in (-1, 1):
            dark.slab(rect(side * .038 - .012, .265 + i * .02, side * .038 + .012, .272 + i * .02), .007, METAL, .035)
    cover = Polygon([[.075 * math.cos(t), .085 * math.sin(t)] for t in np.linspace(0, math.pi, 13)] + [[.069 * math.cos(t), .079 * math.sin(t)] for t in np.linspace(math.pi, 0, 13)])
    wood.slab(cover, .034, WOOD, 0, at=(0, -.075, .056), basis=[[1, 0, 0], [0, 0, 1], [0, 1, 0]])
    for x in (-.055, -.028, 0.0, .028, .055): # Strings over the wheel
        dark.placed(_rod((x, -.185, .066), (x * .6, .255, .072)))
    dark.slab(rect(-.05, -.195, .05, -.185), .022, METAL, .062)
    keys = Mesh()
    for i in range(8):
        keys.slab(rect(.034, .005 + i * .028, .062, .019 + i * .028), .013, WOOD, .078)
    crank = Mesh() # Turns about y at the foot of the body
    tube(crank, [[0, .02, 0, .005], [0, -.012, 0, .005], [.012, -.02, 0, .005], [.05, -.022, 0, .005], [.058, -.03, 0, .005], [.06, -.06, 0, .004]], METAL, 8, 3)
    crank.lathe([[.0001, -.085], [.010, -.082], [.013, -.065], [.009, -.045], [.0001, -.043]], (.06, 0, 0), WOOD, 10)
    return wood, dark, keys, crank


if __name__ == "__main__":
    write("birds", BIRDS, bake=3, folder="cathedral_school")
    a, b, c, d = serpent(), viol(), bow(), hurdy()
    nodes = {"serpent": a[0], "serpent_brass": a[1], "viol": b[0], "viol_dark": b[1], "bow": c[0], "bow_hair": c[1], "hurdy": d[0], "hurdy_dark": d[1], "hurdy_keys": d[2], "hurdy_crank": d[3]}
    write("instruments", nodes, bake=3, folder="cathedral_school")
    print({k: m.triangles() for k, m in {**BIRDS, **nodes}.items()})
