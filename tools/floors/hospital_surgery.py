"""The operating room of 1951, Dr. Ruth Amsel's: a scrub side to the south, a glazed
partition, and the operating side with the great lamp, two tables and Mr. Pemberton.

Numbers that the scripts in game/props/hospital/surgery_*.gd share are marked "script".
"""
from hospital_kit import *

HOLLOW = "#3a0f14 r0.98"  # Velvet inside Mr. Pemberton
MAPLE, MAPLE_DARK = "#a9672e r0.24", "#6e3c18 r0.28"
GOLD = "#c79a48 r0.28 m0.75"
CHROME = "#c6cacb r0.24 m0.7"
CLOTH, CANVAS = "#1d3a94 r0.95", "#cdb88c r0.95"
SPLIT = -9.0  # Where the partition stands
MID = -1.5  # Its doorway, and the lamp above
KINDS = {}


def add(kind, boxes, script=None, **more):
    KINDS["hospital_surgery_" + kind] = prop(boxes, script=script and "hospital/surgery_" + script, **more)


def flat(points, low, high, mat, solid=False):
    """An outline seen from above, as [x, z], between two heights."""
    near, far = min(p[1] for p in points), max(p[1] for p in points)
    deep = far - near
    return prism([[p[0], p[1] - near] for p in points], high - low, 0, (low + high) / 2 - deep / 2, (near + far) / 2, mat, turn=[90, 0, 0], solid=solid)


def hoop(r, thick, y, mat, n=28, stretch=1.0):
    return tube([[r * math.cos(math.tau * i / n), y, r * stretch * math.sin(math.tau * i / n)] for i in range(n + 1)], thick, mat, sides=6)


def upright_hoop(r, thick, x, y, z, mat, n=24):
    return tube([[r * math.cos(math.tau * i / n), r + r * math.sin(math.tau * i / n), 0] for i in range(n + 1)], thick, mat, x=x, y=y - r, z=z, sides=6)


def caster(x, z, r=.045):
    return [cyl(r * 2, .024, x, r - .012, z, RUBBER, turn=[90, 0, 0]), b(.03, .05, .05, x, r + .01, z, CHROME, r=.006)]


def legs(w, d, h, mat=CHROME, wheels=True, r=.013):
    out = []
    for x in (-w / 2, w / 2):
        for z in (-d / 2, d / 2):
            out.append(tube([[x, .08 if wheels else 0, z], [x, h, z]], r, mat))
            out += caster(x, z) if wheels else [cyl(.034, .02, x, 0, z, RUBBER)]
    return out


# The room itself

def lining():
    """Tile over the old theater's brick, so this side belongs to 1951. Its door is at z -6."""
    x = 0
    return [b(.03, H, 8.36, x, 0, -.76, WALL_TALL), b(.03, H, .42, x, 0, 4.74, WALL_TALL), b(.03, H - 2.24, 1.2, x, 2.24, 4.0, WALL_TALL),
            b(.05, 2.24, .05, .012, 0, 3.445, ENAMEL), b(.05, 2.24, .05, .012, 0, 4.555, ENAMEL), b(.05, .06, 1.16, .012, 2.2, 4.0, ENAMEL)]


def partition():
    """Tile to 1 m, glass to 2.4. The origin is under the middle of the doorway."""
    q = []
    for side, wide in ((-1, 4.52), (1, 4.6)):
        x = side * (.82 + wide / 2)
        q += [s(wide, 1.0, .15, x, 0, 0, TILE), b(wide, .035, .19, x, 1.0, 0, ENAMEL, r=.008), b(wide + .004, .1, .156, x, .0, 0, COBALT), b(wide + .004, .1, .156, x, .9, 0, COBALT)]
        q += [s(wide, 1.36, .012, x, 1.035, 0, "glass"), b(wide, .07, .07, x, 2.36, 0, ENAMEL, r=.008)]
        n = 4
        q += [b(.045, 1.33, .06, side * (.82 + wide * i / n), 1.035, 0, ENAMEL, r=.006) for i in range(1, n)]
        q += [s(.1, 2.43, .17, side * .8, 0, 0, ENAMEL, r=.012), b(.06, 2.4, .09, side * (.82 + wide - .03), 0, 0, ENAMEL)]
    q += [b(1.74, .09, .19, 0, 2.43, 0, ENAMEL, r=.012), b(.68, .24, .13, 0, 2.5, 0, CHROME, r=.02)]
    # On the operating side: the lamp's switch, and Dr. Amsel's loudspeaker (script)
    q += [b(.09, .13, .012, -.8, 1.26, -.09, CHROME, r=.004), b(.02, .035, .03, -.8, 1.3, -.1, COBALT, r=.004)]
    q += [b(.24, .25, .06, -1.25, 1.29, -.06, ENAMEL, r=.02), cyl(.16, .012, -1.25, 1.42, -.092, "#6e6a5e r0.8", turn=FLAT), b(.05, .022, .02, -1.25, 1.315, -.093, COBALT, r=.004)]
    q += [upright_hoop(r, .003, -1.25, 1.426, -.1, CHROME) for r in (.03, .055, .078)]
    return q


def flush_globe():
    return [cyl(.4, .035, 0, -.035, 0, CHROME), sph(.46, .26, .46, 0, -.25, 0, OPAL), cyl(.05, .02, 0, -.262, 0, CHROME)]


def radiator():
    q = [s(1.5, .62, .13, 0, .1, 0, "none")]
    for i in range(20):
        q.append(b(.058, .6, .12, -.7125 + i * .075, .12, 0, ENAMEL_WORN, r=.026))
    for x in (-.7, .7):
        q.append(cyl(.03, .12, x, 0, 0, ENAMEL_WORN))
    q += [tube([[.77, .2, 0], [.84, .2, 0], [.84, 0, 0]], .014, CHROME), cyl(.05, .035, .84, .22, 0, COBALT), b(1.62, .035, .2, 0, .76, -.01, ENAMEL, r=.01)]
    return q


# The scrub side

def scrub_sink():
    """A trough 2.7 m long with its rim at .92 (script). Three bays at x -.88, 0 and .88."""
    w, d = 2.7, .58
    q = [b(w, .09, .05, 0, .84, d / 2 - .025, ENAMEL, r=.022), b(w, .02, d - .06, 0, .66, 0, "#dcd8cb r0.25"), b(w, .28, .02, 0, .64, d / 2 - .035, ENAMEL, r=.008), b(w, .28, .02, 0, .64, -d / 2 + .03, ENAMEL)]
    q += [b(.03, .3, d, x, .63, 0, ENAMEL, r=.012) for x in (-w / 2 + .015, w / 2 - .015)]
    q += [hit(w, .92, d, 0, 0, 0)]
    q += [b(w, .62, .03, 0, .9, -d / 2 + .016, ENAMEL, r=.01), b(w, .03, .1, 0, 1.5, -d / 2 + .05, ENAMEL, r=.012), b(w - .01, .02, .005, 0, 1.4, -d / 2 + .033, COBALT)]
    for x in (-.88, 0, .88):
        q += [cyl(.07, .006, x, .679, .0, CHROME), cyl(.05, .003, x, .684, 0, "#3a3c3d r0.6 m0.4"), tube([[x, .64, 0], [x, .42, 0], [x, .36, -.05], [x, .4, -.12], [x, .4, -.28]], .02, CHROME)]
        q += [b(.1, .035, .06, x + .24, .915, .24, ENAMEL, r=.012)]  # Brush rests
    q += [tube([[-w / 2 + .1, .22, -.26], [w / 2 - .1, .22, -.26]], .016, CHROME)]
    q += [b(.05, .64, .05, x, 0, z, ENAMEL, r=.01) for x in (-1.25, -.44, .44, 1.25) for z in (-.22, .2)]
    q += [b(.11, .09, .005, x, 1.42 - .13, -d / 2 + .035, PAPER) for x in (-1.17, 1.17)]
    q += [b(.2, .02, .14, -.44, 1.197, -.2, ENAMEL, r=.006), cyl(.016, .1, -.44, 1.14, -.24, CHROME)]  # The sandglass's shelf
    return q


def gown_cupboard():
    q = [s(1.5, .1, .5, 0, 0, 0, ENAMEL, r=.012), s(1.5, 2.02, .03, 0, 0, -.235, BIRCH), b(1.54, .05, .54, 0, 2.02, 0, ENAMEL, r=.012), b(1.5, .015, .3, 0, 1.86, -.08, BIRCH)]
    q += [s(.035, 1.95, .5, x, .08, 0, ENAMEL, r=.008) for x in (-.735, .735)] + [b(.025, 1.72, .46, .04, .1, -.01, ENAMEL)]
    q += [s(.68, .022, .42, .39, y, -.01, BIRCH) for y in (.45, .84, 1.21)]
    q += [tube([[-.71, 1.75, 0], [.04, 1.75, 0]], .013, CHROME)]
    for i in range(4):  # Folded towels, and drums below
        q.append(b(.28, .055, .3, .21, .862 + i * .058, .0, CLOTH if i % 2 else LINEN, r=.02))
    q += [b(.27, .05, .29, .56, .862 + i * .053, .0, LINEN if i % 2 else CLOTH, r=.018) for i in range(3)]
    q += [cyl(.26, .2, x, .472, 0, CHROME) for x in (.22, .56)] + [cyl(.268, .02, x, .66, 0, CHROME) for x in (.22, .56)]
    q += [b(.3, .1, .2, .22, .1, .03, COBALT, r=.03), b(.3, .1, .2, .56, .1, .03, COBALT, r=.03)]  # Clogs' box
    q += [b(.14, .11, .24, .43, 1.875, -.06, ENAMEL, r=.02), b(.24, .16, .26, -.3, 1.875, -.06, ENAMEL, r=.02), b(.243, .02, .263, -.3, 1.94, -.06, COBALT)]
    q += [b(.55, .1, .36, -.35, .1, .02, BIRCH, r=.01)]
    return q


def sterilizer():
    """A drum .62 across, its middle at 1.08, its door at z .4 (script)."""
    q = [hit(.74, 1.5, .84, 0, 0, 0)]
    q += [lathe([[0, 0], [.2, .01], [.3, .05], [.318, .1], [.318, .72], [.33, .73], [.33, .78], [.3, .78], [.29, .76], [.29, .2], [0, .19]], 0, 1.08 - .39, 0, CHROME, sides=40, turn=FLAT)]
    q += [upright_hoop(.322, .009, 0, 1.08, z, GOLD) for z in (-.28, .05)]
    q += [cyl(.045, .8, x, 0, z, ENAMEL) for x in (-.26, .26) for z in (-.27, .27)] + [cyl(.09, .02, x, 0, z, ENAMEL) for x in (-.26, .26) for z in (-.27, .27)]
    q += [b(.6, .03, .62, 0, .3, 0, ENAMEL, r=.012), b(.46, .24, .42, 0, .33, 0, COBALT, r=.03), b(.3, .03, .01, 0, .46, .213, "#ff9a3a r0.4 g1.6")]
    q += [cyl(.17, .05, .16, 1.62 - .025, .175, CHROME, turn=FLAT), cyl(.145, .008, .16, 1.616, .206, "#f2eee0 r0.5", turn=FLAT), tube([[.16, 1.38, .12], [.16, 1.62, .12], [.16, 1.62, .16]], .014, GOLD)]
    q += [b(.004, .018, .002, .16 + math.sin(math.radians(a)) * .058, 1.611 + math.cos(math.radians(a)) * .058, .212, IRON, turn=[0, 0, -a]) for a in range(-120, 121, 30)]
    q += [tube([[-.16, 1.38, .1], [-.16, 1.58, .1]], .014, GOLD), cyl(.05, .04, -.16, 1.55, .1, GOLD), tube([[0, 1.38, -.2], [0, 1.9, -.2], [0, 1.96, -.26], [0, 1.96, -.42]], .03, ENAMEL)]
    q += [b(.2, .05, .004, 0, .74, .325, ENAMEL, r=.0015)]
    return q


def lost_drawers():
    """Dr. Amsel's card drawers with a sloping top. Drawers are the script's."""
    q = [s(.96, .06, .44, 0, 0, 0, BIRCH, r=.01), s(.96, .56, .4, 0, .06, 0, BIRCH, r=.008), hit(.94, .4, .38, 0, .6, -.01), b(.96, .39, .02, 0, .59, -.2, BIRCH)]
    q += [b(.03, .39, .4, x, .59, 0, BIRCH) for x in (-.465, .465)] + [b(.02, .36, .38, x, .61, 0, BIRCH) for x in (-.145, .145)] + [b(.93, .018, .38, 0, y, 0, BIRCH) for y in (.592, .771, .95)]
    q += [b(1.0, .035, .5, 0, .975, .01, BIRCH, r=.01), b(.4, .008, .3, 0, 1.008, 0, OXBLOOD, r=.003)]
    q += [b(.44, .5, .015, x, .09, .203, BIRCH, r=.005) for x in (-.235, .235)] + [sph(.026, .026, .026, x, .36, .215, GOLD) for x in (-.05, .05)]
    q += [cyl(.11, .012, .34, 1.01, -.06, GOLD), tube([[.34, 1.02, -.06], [.34, 1.3, -.06], [.31, 1.36, -.02], [.24, 1.38, .02]], .008, GOLD), lathe([[.085, 0], [.09, .006], [.05, .07], [.02, .09], [0, .092]], .22, 1.3, .03, COBALT), sph(.06, .05, .06, .22, 1.305, .03, OPAL)]
    q += [b(.2, .012, .15, -.32, 1.01, -.02, PAPER, r=.003), cyl(.05, .05, -.1, 1.01, -.12, COBALT_GLASS), b(.006, .16, .006, -.1, 1.03, -.12, MAPLE_DARK, turn=[12, 0, 16])]
    return q


def stretcher():
    """Along x, head at -x. Wheels are the script's."""
    q = [hit(1.96, .8, .58, 0, 0, 0)]
    q += [tube([[-.98, .7, z], [.98, .7, z]], .018, CHROME) for z in (-.28, .28)] + [tube([[x, .7, -.28], [x, .7, .28]], .018, CHROME) for x in (-.98, .98)]
    for x in (-.78, .78):
        q += [tube([[x, .2, z], [x, .7, z]], .015, CHROME) for z in (-.24, .24)] + [tube([[x, .26, -.24], [x, .26, .24]], .012, CHROME)]
    q += [tube([[-.78, .26, z], [.78, .26, z]], .012, CHROME) for z in (-.24, .24)] + [b(1.5, .012, .46, 0, .27, 0, CHROME)]
    q += [b(1.92, .085, .56, 0, .715, 0, LINEN, r=.035), b(.36, .09, .42, -.74, .79, 0, LINEN, r=.04)]
    q += [b(.11, .1, .6, .02 + i * .11, .708, 0, CLOTH if i in (1, 7) else "#e2dcc8 r0.95", r=.018) for i in range(9)]
    for x in (-1.03, 1.03):
        q.append(tube([[x * .955, .72, -.25], [x, .82, -.25], [x, .86, -.2], [x, .86, .2], [x, .82, .25], [x * .955, .72, .25]], .013, CHROME))
    q += [b(.3, .16, .3, -.4, .283, 0, ENAMEL, r=.03), b(.26, .1, .3, .3, .283, 0, CLOTH, r=.04)]
    return q


def bench():
    q = [s(1.0, .05, .34, 0, .42, 0, BIRCH, r=.016)] + [tube([[x, 0, -.13], [x, .42, -.1], [x, .42, .1], [x, 0, .13]], .014, CHROME) for x in (-.42, .42)] + [tube([[-.42, .13, 0], [.42, .13, 0]], .011, CHROME)]
    for x in (-.26, -.13, .2, .33):  # Somebody's clogs
        q += [b(.09, .035, .26, x, 0, .04, MAPLE_DARK, r=.015), b(.092, .06, .14, x, .03, .1, ENAMEL if x < 0 else COBALT, r=.028)]
    return q


def hamper():
    q = [hit(.5, .8, .5, 0, 0, 0), hoop(.23, .012, .84, CHROME), hoop(.2, .01, .12, CHROME), lathe([[0, .14], [.18, .14], [.215, .3], [.225, .6], [.235, .82], [.21, .82], [.19, .66], [0, .62]], 0, 0, 0, CANVAS, sides=26)]
    q += [tube([[.23 * math.cos(a), .84, .23 * math.sin(a)], [.21 * math.cos(a), .05, .21 * math.sin(a)]], .01, CHROME) for a in (.6, 2.2, 3.8, 5.3)]
    q += [b(.26, .08, .2, -.03, .64, .02, CLOTH, r=.035, turn=[8, 24, 5]), b(.22, .07, .22, .06, .69, -.04, LINEN, r=.03, turn=[-6, 50, 0])]
    return q


# The operating side

def table_base():
    """The pillar and foot of the operating table. All that moves is the script's."""
    q = [b(.56, .07, 1.1, 0, 0, 0, ENAMEL, r=.03), b(.36, .18, .62, 0, .06, 0, ENAMEL, r=.05), cyl(.24, .3, 0, .2, 0, ENAMEL), cyl(.26, .025, 0, .48, 0, CHROME), hit(.6, .78, 1.75, 0, 0, 0), b(.2, .15, .2, 0, .5, .3, ENAMEL, r=.03)]
    q += [cyl(.03, .03, .2, .075, .5, CHROME), b(.12, .02, .07, .2, .1, .56, RUBBER, r=.008)]
    return q


def pemberton():
    """Mr. Pemberton on his teaching table, head at -z. Doors, head, tie and what is in him are the script's."""
    q = [b(.5, .07, 1.0, 0, 0, 0, ENAMEL, r=.03), b(.3, .2, .5, 0, .06, 0, ENAMEL, r=.05), cyl(.2, .5, 0, .25, 0, CHROME), hit(.66, .86, 1.98, 0, 0, 0), hit(.44, .22, .7, 0, .9, -.1), hit(.2, .18, .3, 0, .9, -.62)]
    q += [b(.68, .035, 2.0, 0, .79, 0, CHROME, r=.012), b(.66, .07, 1.98, 0, .825, 0, LEATHER, r=.03), b(.62, .012, 1.94, 0, .89, 0, LINEN, r=.005), b(.42, .08, .26, 0, .895, -.74, LINEN, r=.036)]
    for side in (-1, 1):
        q.append(tube([[side * .36, .8, -.9], [side * .36, .8, .9]], .011, CHROME))
    # A maple case with openings in its chest. Outline as [half width, z].
    shape = [(.1, -.445), (.2, -.415), (.232, -.35), (.222, -.2), (.189, -.02), (.187, .1), (.205, .24)]

    def at(z):
        for (x0, z0), (x1, z1) in zip(shape, shape[1:]):
            if z0 <= z <= z1:
                return x0 + (x1 - x0) * (z - z0) / (z1 - z0)

    whole = [[x, z] for x, z in shape] + [[-x, z] for x, z in shape[::-1]]
    q.append(flat(whole, .902, 1.0, MAPLE))
    n, f = -.36, -.02  # The openings run from here to here
    up = [p for p in shape if p[1] < n] + [(at(n), n)]
    q.append(flat([[x, z] for x, z in up] + [[-x, z] for x, z in up[::-1]], 1.0, 1.12, MAPLE))
    low = [(at(f), f)] + [p for p in shape if p[1] > f]
    q.append(flat([[x, z] for x, z in low] + [[-x, z] for x, z in low[::-1]], 1.0, 1.118, MAPLE))
    for side in (-1, 1):
        edge = [(at(n), n)] + [p for p in shape if n < p[1] < f] + [(at(f), f)]
        q.append(flat([[side * x, z] for x, z in edge] + [[side * .167, f], [side * .167, n]], 1.0, 1.12, MAPLE))
        q.append(tube([[side * x, 1.119, z] for x, z in shape], .006, GOLD, sides=6))
        q.append(tube([[side * x, .905, z] for x, z in shape], .006, GOLD, sides=6))
    q += [b(.018, .12, .16, 0, 1.0, -.28, MAPLE_DARK), b(.335, .12, .018, 0, 1.0, -.19, MAPLE_DARK)]
    q += [b(.332, .004, .16, 0, 1.0, -.28, HOLLOW), b(.332, .004, .162, 0, 1.0, -.1, HOLLOW)]
    # Canvas over his belly, tacked down with brass
    belly = [(at(.012), .012), (at(.1), .1), (at(.19), .19)]
    q.append(flat([[x - .012, z] for x, z in belly] + [[-x + .012, z] for x, z in belly[::-1]], 1.117, 1.122, CANVAS))
    q += [cyl(.011, .003, side * (at(z) - .02), 1.1215, z, GOLD) for side in (-1, 1) for z in (.02, .055, .09, .125, .16, .185)]
    q += [b(.36, .02, .036, 0, 1.112, .212, OXBLOOD, r=.004), b(.04, .008, .04, 0, 1.13, .212, GOLD, r=.003)]  # A belt
    # The collar with the throat's door: inside .11 by .1, floor 1.02
    q += [cyl(.13, .13, 0, .9, -.495, MAPLE), b(.13, .02, .12, 0, 1.0, -.495, MAPLE_DARK), b(.108, .003, .098, 0, 1.0185, -.495, HOLLOW)]
    q += [b(.011, .08, .122, side * .061, 1.015, -.495, MAPLE) for side in (-1, 1)] + [b(.132, .08, .011, 0, 1.015, -.495 + side * .056, MAPLE) for side in (-1, 1)]
    q += [b(.1, .1, .09, 0, .93, -.58, MAPLE, r=.03)]
    # Arms and legs, turned like good furniture, with brass at the joints
    for side in (-1, 1):
        q += [sph(.09, .09, .09, side * .262, .955, -.35, GOLD), sph(.068, .068, .068, side * .285, .925, -.08, GOLD), sph(.046, .046, .046, side * .285, .918, .16, GOLD)]
        q += [lathe([[.02, 0], [.034, .03], [.04, .09], [.03, .19], [.024, .23]], side * .273, .938 - .115, -.215, MAPLE, sides=18, turn=[90, 0, 0])]
        q += [lathe([[.018, 0], [.03, .03], [.033, .07], [.022, .17], [.018, .2]], side * .285, .92 - .1, .04, MAPLE, sides=18, turn=[90, 0, 0])]
        q += [b(.062, .026, .075, side * .283, .906, .21, MAPLE, r=.011)] + [b(.012, .015, .062 - abs(i - 1.3) * .008, side * .283 - .0245 + i * .016, .908, .27, MAPLE, r=.006) for i in range(4)] + [b(.014, .016, .05, side * .247, .908, .215, MAPLE, r=.006, turn=[0, side * 24, 0])]
        x = side * .11
        q += [sph(.12, .12, .12, x, .9, .28, GOLD), lathe([[.034, 0], [.056, .04], [.06, .1], [.046, .19]], x, .955 - .095, .4, MAPLE, sides=20, turn=[90, 0, 0])]
        q += [lathe([[.026, 0], [.05, .06], [.052, .1], [.034, .24], [.03, .28]], x, .945 - .14, .79, MAPLE, sides=20, turn=[90, 0, 0])]
        q += [sph(.075, .075, .075, x, .905, .93, GOLD)]
        sock = CLOTH if side < 0 else "#6a1f18 r0.95"
        q += [b(.082, .165, .075, x, .9, .955, sock, r=.034), b(.084, .02, .078, x, .95, .955, LINEN, r=.009)]
    q += [sph(.115, .115, .115, -.11, .892, .55, GOLD), cyl(.05, .13, -.11, .885, .55, CHROME, turn=[0, 0, 90])]
    # The left knee has a door of its own: inside .13 by .12, floor .97
    x, z = .11, .58
    q += [b(.152, .07, .142, x, .897, z, MAPLE_DARK, r=.01), b(.128, .003, .118, x, .967, z, HOLLOW)]
    q += [b(.011, .095, .142, x + s_ * .0705, .967, z, MAPLE) for s_ in (-1, 1)] + [b(.152, .095, .011, x, .967, z + s_ * .0655, MAPLE) for s_ in (-1, 1)]
    # A tray on an arm over his feet, for what is found (script)
    q += [b(.42, .012, .3, .5, 1.035, .84, CHROME, r=.005), tube([[.3, 1.05, .7], [.7, 1.05, .7], [.7, 1.05, .98], [.3, 1.05, .98], [.3, 1.05, .7]], .006, CHROME), b(.36, .004, .24, .5, 1.046, .84, CLOTH, r=.0015)]
    q += [tube([[.6, .1, .84], [.6, 1.03, .84]], .014, CHROME), tube([[.6, .1, .84], [.76, .06, .84]], .014, CHROME), tube([[.6, .1, .84], [.5, .06, .68]], .014, CHROME), tube([[.6, .1, .84], [.5, .06, 1.0]], .014, CHROME), hit(.36, 1.04, .3, .54, 0, .84)]
    q += caster(.76, .84, .03) + caster(.5, .68, .03) + caster(.5, 1.0, .03)
    # A brass plate at the foot of the table
    q += [b(.34, .09, .008, 0, .74, 1.004, GOLD, r=.003)]
    return q


def gas_machine():
    q = [hit(.72, 1.0, .5, 0, 0, 0), hit(.5, .7, .3, 0, 1.0, .0)] + legs(.6, .42, .92)
    q += [b(.68, .035, .5, 0, .9, 0, CHROME, r=.012), b(.62, .02, .44, 0, .16, 0, CHROME, r=.008), b(.6, .24, .42, 0, .62, 0, ENAMEL, r=.02), b(.56, .1, .01, 0, .69, .214, COBALT, r=.004), sph(.024, .024, .024, 0, .73, .225, CHROME)]
    q += [b(.46, .76, .3, 0, .935, .02, ENAMEL, r=.035), b(.4, .37, .006, 0, 1.07, .168, "#dfe6e4 r0.3", r=.002)]
    for i, mat in enumerate((COBALT, LINEN, "#8a6ab0 r0.3")):
        x = -.13 + i * .13
        q += [cyl(.036, .33, x, 1.1, .186, "#dcecf2 r0.03 a0.3"), cyl(.044, .014, x, 1.092, .186, CHROME), cyl(.044, .014, x, 1.425, .186, CHROME)]
        q += [b(.022 if j % 2 else .034, .0018, .001, x + .036, 1.13 + j * .036, .172, IRON) for j in range(9)]
    q += [cyl(.18, .03, 0, 1.505, .16, CHROME, turn=FLAT), cyl(.155, .008, 0, 1.516, .175, "#f2eee0 r0.5", turn=FLAT)]
    q += [b(.003, .014, .002, math.sin(math.radians(a)) * .062, 1.513 + math.cos(math.radians(a)) * .062, .18, IRON, turn=[0, 0, -a]) for a in range(-110, 111, 22)]
    # Cylinders at the back, a bottle of water, and hoses for the bag and the mask
    for x, mat in ((-.19, COBALT), (0, LINEN), (.19, "#8a6ab0 r0.35")):
        q += [lathe([[0, 0], [.065, .004], [.072, .02], [.072, .6], [.055, .67], [.025, .7], [.025, .74], [0, .74]], x, .18, -.27, mat), cyl(.04, .07, x, .92, -.27, GOLD)]
    q += [cyl(.09, .13, .27, .935, .12, "#cfe4ee r0.03 a0.35"), cyl(.086, .09, .27, .94, .12, "#7fb0cc r0.05 a0.4"), cyl(.094, .018, .27, 1.06, .12, CHROME)]
    q += [tube([[-.23, 1.02, .16], [-.3, 1.04, .16], [-.34, 1.0, .16], [-.34, .93, .16]], .016, RUBBER), tube([[.23, 1.3, .1], [.36, 1.34, .12], [.4, 1.28, .14], [.4, 1.17, .1]], .017, RUBBER, sides=10), tube([[.4, 1.2, .1], [.4, 1.2, .14]], .02, CHROME), tube([[.34, .92, .1], [.4, 1.0, .1], [.4, 1.2, .1]], .008, CHROME)]
    q += [b(.44, .01, .28, 0, 1.695, .02, CHROME, r=.004), cyl(.09, .11, -.1, 1.705, .02, COBALT_GLASS), cyl(.07, .09, .02, 1.705, .06, COBALT_GLASS), b(.14, .06, .1, .13, 1.705, .02, LINEN, r=.02)]
    return q


def record_table():
    """Teaching record to the left, instruments on a cobalt towel, Dr. Amsel's box behind."""
    q = [s(1.62, .04, .58, 0, .9, 0, CHROME, r=.012), hit(1.6, .9, .54, 0, 0, 0), b(1.5, .02, .46, 0, .3, 0, CHROME, r=.006)] + legs(1.5, .46, .9)
    q += [b(1.02, .008, .5, .24, .94, .03, CLOTH, r=.003), b(1.0, .16, .012, .24, .79, .285, CLOTH, r=.004)]
    q += [b(1.02, .01, .02, .24, .941, z, LINEN, r=.002) for z in (-.19, .25)]
    # Record player
    q += [b(.44, .05, .42, -.58, .938, 0, OXBLOOD, r=.02), cyl(.28, .012, -.58, .972, 0, CHROME), b(.44, .3, .02, -.58, .97, -.225, OXBLOOD, r=.01, turn=[-14, 0, 0]), sph(.02, .02, .02, -.42, .975, .16, CHROME), sph(.02, .02, .02, -.46, .975, .16, CHROME)]
    # Her loudspeaker cabinet and the cradle in front of it (script)
    q += [s(.72, .78, .14, .24, 1.1, -.27, ENAMEL, r=.03), cyl(.3, .012, .24, 1.41 + .1, -.196, "#6e6a5e r0.8", turn=FLAT), b(.36, .06, .004, .24, 1.69 - .02, -.198, PAPER)]
    q += [upright_hoop(r, .004, .24, 1.516, -.19, CHROME) for r in (.05, .1, .15)]
    q += [b(.3, .016, .13, .24, 1.17, -.18, CHROME, r=.006), b(.26, .006, .1, .24, 1.186, -.18, CLOTH, r=.002)] + [b(.3, .03, .008, .24, 1.17, -.18 + z, CHROME, r=.003) for z in (-.064, .064)]
    q += [b(.04, .16, .04, x, .94, -.27, CHROME) for x in (-.05, .53)]
    # Below: a drum, a basin and folded linen
    q += [cyl(.27, .2, -.5, .32, 0, CHROME), cyl(.278, .02, -.5, .5, 0, CHROME), lathe([[0, 0], [.1, .0], [.17, .1], [.185, .11], [.17, .115], [.1, .02], [0, .02]], 0, .32, 0, ENAMEL)] + [b(.34, .05, .3, .48, .32 + i * .052, 0, CLOTH if i % 2 else LINEN, r=.02) for i in range(4)]
    return q


def cabinet():
    """Shelves at 1.56, 1.27 and .98, doors at z .155 (script), and drawers' worth of linen below."""
    q = [s(1.06, .08, .34, 0, 0, 0, COBALT, r=.01), s(1.06, .76, .32, 0, .08, 0, ENAMEL, r=.012), b(1.1, .03, .36, 0, .85, 0, ENAMEL, r=.01), b(1.1, .06, .36, 0, 1.82, 0, ENAMEL, r=.016)]
    q += [s(1.04, .97, .02, 0, .87, -.15, "#d9e2e6 r0.4"), s(.025, .97, .3, -.52, .87, 0, ENAMEL), s(.025, .97, .3, .52, .87, 0, ENAMEL)]
    q += [b(1.0, .01, .27, 0, y, -.005, "#dcecf2 r0.05 a0.45") for y in (1.55, 1.26)] + [b(1.0, .006, .008, 0, y + .002, .13, CHROME) for y in (1.55, 1.26)] + [b(1.0, .01, .28, 0, .97, -.005, "#dcecf2 r0.05 a0.45")]
    q += [b(.95, .02, .006, 0, 1.79, .1, OPAL)]
    for x in (-.255, .255):
        q += [b(.49, .7, .014, x, .11, .165, ENAMEL, r=.005), b(.13, .012, .02, x, .66, .185, CHROME, r=.004), b(.44, .012, .004, x, .73, .174, COBALT)]
    q += [b(.2, .1, .2, -.3, 1.88, 0, ENAMEL, r=.02), cyl(.2, .14, .1, 1.88, 0, CHROME), cyl(.206, .016, .1, 2.01, 0, CHROME), cyl(.14, .1, .36, 1.88, 0, COBALT_GLASS)]
    return q


def swab_board():
    q = [b(1.24, .72, .02, 0, -.3, .008, "#23282b r0.85"), b(1.28, .035, .035, 0, .405, .014, BIRCH, r=.006), b(1.28, .035, .035, 0, -.32, .014, BIRCH, r=.006), b(.035, .76, .035, -.625, -.32, .014, BIRCH, r=.006), b(.035, .76, .035, .625, -.32, .014, BIRCH, r=.006)]
    q += [b(.8, .012, .05, 0, -.3, .04, BIRCH, r=.004), b(.05, .01, .01, .2, -.288, .045, PAPER), b(.05, .01, .01, .27, -.288, .04, CLOTH), b(.11, .03, .045, -.25, -.288, .042, MAPLE_DARK, r=.006)]
    q += [b(1.06, .03, .02, 0, -.44, .012, ENAMEL, r=.005)] + [tube([[-.45 + i * .1, .0, 0], [-.45 + i * .1, -.03, .05], [-.45 + i * .1, .0, .07]], .003, CHROME, y=-.44, z=.01) for i in range(0)]
    q += [b(.004, .004, .06, -.45 + i * .1, -.468, .045, CHROME) for i in range(10)]
    q += [b(.2, .012, .18, .62, -.55, .1, ENAMEL, r=.004), b(.02, .1, .1, .62, -.64, .05, CHROME), cyl(.14, .17, .62, -.538, .11, "#dcecf2 r0.03 a0.3"), cyl(.15, .02, .62, -.368, .11, CHROME)]
    q += [sph(.05, .036, .05, .62 + .036 * math.cos(i * 2.2), -.535 + .024 * (i // 2.5), .11 + .034 * math.sin(i * 2.2), LINEN, sides=9) for i in range(11)]
    return q


def clocks():
    q = [b(1.34, .62, .03, 0, -.33, .012, ENAMEL, r=.02), b(1.3, .012, .004, 0, -.2, .0275, COBALT)]
    for x in (-.42, 0, .42):
        q += [cyl(.36, .034, x, .043, .03, CHROME, turn=FLAT), cyl(.325, .006, x, .057, .0465, "#f2eee0 r0.5", turn=FLAT), cyl(.05, .012, x - .07, -.256, .034, CHROME, turn=FLAT)]
    return q


def viewer():
    q = [b(1.0, .68, .07, 0, -.36, .035, ENAMEL, r=.02), b(.98, .012, .02, 0, .3, .07, COBALT), b(.04, .56, .02, 0, -.28, .078, ENAMEL, r=.004)]
    q += [b(.44, .018, .02, x, .27, .085, CHROME, r=.004) for x in (-.24, .24)] + [b(.44, .012, .026, x, -.282, .085, CHROME, r=.003) for x in (-.24, .24)] + [b(.05, .035, .02, 0, -.362, .072, COBALT, r=.006)]
    return q


def stool():
    q = [cyl(.34, .045, 0, .56, 0, LEATHER), cyl(.352, .018, 0, .55, 0, CHROME), cyl(.04, .4, 0, .16, 0, CHROME), hoop(.2, .009, .2, CHROME), hit(.34, .56, .34, 0, 0, 0)]
    for i in range(5):
        a = math.tau * i / 5
        q += [tube([[0, .17, 0], [.13 * math.cos(a), .13, .13 * math.sin(a)], [.22 * math.cos(a), .07, .22 * math.sin(a)]], .013, CHROME)] + caster(.22 * math.cos(a), .22 * math.sin(a), .032)
    return q


def bucket():
    q = [hoop(.17, .012, .09, CHROME), lathe([[0, 0], [.11, 0], [.12, .012], [.152, .22], [.162, .226], [.152, .232], [.112, .02], [0, .018]], 0, .1, 0, ENAMEL), lathe([[.153, .218], [.1635, .226], [.153, .234]], 0, .1, 0, COBALT)]
    for i in range(4):
        a = math.tau * i / 4 + .4
        q += caster(.17 * math.cos(a), .17 * math.sin(a), .03)
    return q


def basins():
    """Two enamel basins on a double stand."""
    q = [hit(.86, .86, .36, 0, 0, 0)]
    for x in (-.21, .21):
        q += [lathe([[0, 0], [.09, 0], [.165, .1], [.19, .112], [.165, .118], [.088, .014], [0, .012]], x, .76, 0, ENAMEL, sides=30), lathe([[.178, .1], [.193, .112], [.178, .12]], x, .76, 0, COBALT, sides=30), hoop(.0, .001, .1, CHROME) if False else cyl(.29, .003, x, .83, 0, "#a9c8d8 r0.05 a0.6")]
        q += [tube([[x + .15 * math.cos(math.tau * i / 22), .8, .15 * math.sin(math.tau * i / 22)] for i in range(23)], .008, CHROME)]
    q += [tube([[x, .08, z], [x, .8, z * .9]], .012, CHROME) for x in (-.36, .36) for z in (-.14, .14)] + [tube([[-.36, .25, 0], [.36, .25, 0]], .01, CHROME), tube([[-.36, .8, .126], [-.36, .8, -.126]], .01, CHROME), tube([[.36, .8, .126], [.36, .8, -.126]], .01, CHROME)]
    for x in (-.36, .36):
        q += caster(x, .14, .035) + caster(x, -.14, .035)
    q += [b(.5, .012, .24, 0, .26, 0, CHROME, r=.004), b(.24, .05, .2, -.08, .272, 0, CLOTH, r=.02)]
    return q


add("lining", lining(), merge=False)
add("partition", partition(), "screen", merge=False)
add("globe", flush_globe(), lods=True)
add("radiator", radiator())
add("scrub_sink", scrub_sink(), "scrub")
add("gown_cupboard", gown_cupboard(), "gowns")
add("sterilizer", sterilizer(), "sterilizer")
add("lost_drawers", lost_drawers(), "lost")
add("stretcher", stretcher(), "stretcher", seats=[seat(-.05, .81, 0, w=1.5, d=.6, yaw=0)])
add("bench", bench(), seats=[seat(-.24, .47, 0, w=.46, d=.4), seat(.24, .47, 0, w=.46, d=.4)])
add("hamper", hamper())
add("table", table_base(), "table")
add("pemberton", pemberton(), "pemberton", lods=True)
add("lamp", [], "lamp")
add("gas_machine", gas_machine(), "gas", lods=True)
add("record_table", record_table(), "tray")
add("cabinet", cabinet(), "cabinet")
add("swab_board", swab_board(), "swabs")
add("clocks", clocks(), "clocks")
add("viewer", viewer(), "viewer")
add("stool", stool(), lods=True, seats=[seat(0, .605, 0, w=.42, d=.42)])
add("bucket", bucket(), "bucket")
add("basins", basins(), lods=True)
add("butterfly", [], "butterfly")

K = "hospital_surgery_"
SOUTH, NORTH, WEST, EAST = -5.1, -14.85, -6.87, 3.9  # Wall faces
PROPS = [
    P("surgery_lining", K + "lining", WEST - .015, -10),
    P("surgery_screen", K + "partition", MID, SPLIT),
    # The scrub side
    P("surgery_scrub", K + "scrub_sink", -2.3, SOUTH - .3, 180),
    P("surgery_gowns", K + "gown_cupboard", .3, SOUTH - .26, 180),
    P("surgery_bench", K + "bench", 1.95, SOUTH - .24, 180),
    P("surgery_hamper", K + "hamper", -4.05, SOUTH - .32, 180),
    P("surgery_sterilizer", K + "sterilizer", WEST + .5, -8.15, 90),
    P("surgery_lost", K + "lost_drawers", -4.4, SPLIT + .33),
    P("surgery_stretcher", K + "stretcher", .7, SPLIT + .45),
    P("surgery_clock_scrub", "hospital_clock", -2.3, SOUTH, 180, y=2.6),
    P("surgery_speaker", "hospital_speaker", 1.95, SOUTH, 180, y=2.9),
    P("surgery_sign_theater", "hospital_sign", WEST, -6.0, 90, y=2.48, text="THEATER 1889"),
    P("surgery_sign_passage", "hospital_sign", EAST, -7.0, -90, y=2.42, text="WAY OUT"),
    # The operating side
    P("surgery_lamp", K + "lamp", MID, -12),
    P("surgery_pemberton", K + "pemberton", -3.3, -12),
    P("surgery_table", K + "table", .3, -12),
    P("surgery_gas", K + "gas_machine", MID, -13.75),
    P("surgery_tray", K + "record_table", EAST - .36, -11.75, -90),
    P("surgery_clocks", K + "clocks", EAST, -13.5, -90, y=1.78),
    P("surgery_swabs", K + "swab_board", EAST, -9.95, -90, y=1.62),
    P("surgery_viewer", K + "viewer", WEST, -9.85, 90, y=1.6),
    P("surgery_cabinet_a", K + "cabinet", WEST + .19, -11.3, 90, holds="retractor,towel_clip,needle_holder,mallet,forceps,scissors,mirror,clamp,kidney"),
    P("surgery_cabinet_b", K + "cabinet", WEST + .19, -12.7, 90, holds="fork,funnel,hammer,calipers,syringe,shoehorn,corkscrew,candle,spoon"),
    P("surgery_basins", K + "basins", -4.9, SPLIT - .4),
    P("surgery_stool_1", K + "stool", -2.35, -11.35),
    P("surgery_stool_2", K + "stool", 1.35, -12.7),
    P("surgery_stool_3", K + "stool", -5.55, -14.1),
    P("surgery_bucket", K + "bucket", -.75, -11.2),
    P("surgery_butterfly", K + "butterfly", MID, -12),
    P("surgery_clock", "hospital_clock", EAST, -11.75, -90, y=2.6),
    P("surgery_speaker_operating", "hospital_speaker", 3.3, NORTH, 0, y=2.9),
]
PROPS += [P(f"surgery_radiator_{i + 1}", K + "radiator", x, NORTH + .12) for i, x in enumerate((-4.8, -1.5, 1.8))]
GLOBES = [(-4.6, -7.1), (.9, -7.1), (-5.35, -12.0), (2.35, -12.0), (-1.5, -14.35)]
PROPS += [P(f"surgery_globe_{i + 1}", K + "globe", x, z, y=H) for i, (x, z) in enumerate(GLOBES)]
LIGHTS = [Lt(f"surgery_light_{i + 1}", x, z, H - .3, (.4, .4), e, r, WARM, panel=False) for i, ((x, z), e, r) in enumerate(zip(GLOBES, (1.6, 1.6, 1.9, 1.9, 1.1), (7, 7, 7.5, 7.5, 6)))]


def use(name, prop_id, stationed="Station", call=None):
    node = "Surgery" + "".join(w.capitalize() for w in prop_id.split("_"))
    return view("surgery_" + name, 0, -7, 0, 0, station=f"Generated/Props/{node}/{stationed}", use=True, **({"call": call} if call else {}))


VIEWS = [
    view("surgery_scrub", 3.3, -7.2, 95, -8), view("surgery_scrub_west", -1.0, -7.4, 65, -12), view("surgery_operating", MID, -9.3, 0, -14), view("surgery_from_north", 3.2, -14.2, 135, -14),
    view("surgery_from_west", -6.2, -14.2, 215, -14), view("surgery_pemberton", -2.15, -11.2, 62, -28, y=1.75), view("surgery_face", -3.0, -12.2, 30, -50, y=1.75), view("surgery_lamp", -1.2, -10.4, 40, 14, y=1.5),
    view("surgery_gas", MID, -12.55, 0, -18), view("surgery_tray", 2.2, -11.6, -90, -22), view("surgery_cabinets", -4.9, -12.0, 90, -12), view("surgery_board", 2.4, -10.1, -90, -6), view("surgery_clocks", 2.5, -13.5, -90, 0),
    view("surgery_viewer", -5.8, -9.9, 90, 0), view("surgery_sink", -2.3, -6.7, 180, -24), view("surgery_gowns", .4, -6.9, 180, -14), view("surgery_sterilizer", -5.2, -7.9, 100, -16), view("surgery_lost", -4.4, -7.5, 0, -24),
    view("surgery_table", 1.7, -10.7, 40, -28), view("surgery_lying", .3, -12.78, 180, 62, y=1.05),
    use("op_throat", "pemberton", "Throat", ["pose_for_picture", "throat", .55]), use("op_heart", "pemberton", "Heart", ["pose_for_picture", "heart", 0]),
    use("op_lungs", "pemberton", "Lungs", ["pose_for_picture", "lungs", .7]), use("op_stomach", "pemberton", "Stomach", ["pose_for_picture", "stomach", .3]),
    use("op_bag", "pemberton", "Stomach", ["pose_for_picture", "stomach", 1.5]), use("op_knee", "pemberton", "Knee", ["pose_for_picture", "knee", .4]), use("op_close", "pemberton", "Close", ["pose_for_picture", "close", 0]),
    use("use_tray", "tray"), use("use_scrub", "scrub"), use("use_lost", "lost", call=["read", 1, 2]), use("use_lamp", "lamp"),
]
