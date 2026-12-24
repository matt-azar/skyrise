"""The cathedral's roof walk on 78, and the attic over the vault, the transept's attic and the masons' lodge on 79.

Scripts are game/props/cathedral/roof_*.gd, models come from tools/cathedral/roof_models.py and roof_beasts.py,
the player's drawings from tools/cathedral/roof_reliefs.py, and sounds from tools/audio/cathedral_roof.py.
The crane's script knows where its hook, landing and slots are, counted from the wheel, so if CRANE moves so do they.
"""
from cathedral_kit import *

CRANE = (12.4, 5.3)
LANE = 6.35 # The attic's middle, under the ridge
TRUSSES = [-16.65, -13.3, -9.5, -5.7, -1.9, 1.9, 5.7, 9.5, 15.3]
CUT = ["I", "II", "III", "IIII", "V", "VI", "VI", "VIII", "VIIII"] # The carpenters' own count. There are two sixes.
POST = 4.85 # z of the attic's north posts
PLANK, OLD = "#8d6f4a r0.85", "#7a5d3c r0.85"
STRAW = "#c4a45c r0.95"


def K(id, kind, x, z, yaw=0, y=None, storey=ROOF, **k):
    return {**P(f"roof_{id}", f"cathedral_roof_{kind}", x, z, yaw, y, **k), "storey": storey}


def scripted(name, boxes=None, **k):
    return prop(boxes, script=f"cathedral/roof_{name}", **k)


def legs(w, d, h, mat=OAK_LOOSE, t=.07, solid=False):
    return [b(t, h, t, x*(w-t)/2, 0, z*(d-t)/2, mat, solid=solid) for x in (-1, 1) for z in (-1, 1)]


def table(w, d, h, mat=OAK_LOOSE):
    return [s(w, .05, d, 0, h-.05, 0, mat, r=.012), *legs(w-.08, d-.08, h-.05, mat), b(w-.14, .08, .025, 0, h-.13, d/2-.07, mat), b(w-.14, .08, .025, 0, h-.13, -d/2+.07, mat), b(w-.16, .05, .04, 0, .12, 0, mat), hit(w-.1, h, d-.1, 0, 0, 0)]


def stool(h=.46):
    legs_ = [tube([[x*.17, 0, z*.17], [x*.1, h-.04, z*.1]], .016, OAK_LOOSE, sides=7) for x in (-1, 1) for z in (-1, 1)]
    return prop([lathe([[0, 0], [.17, 0], [.18, .012], [.175, .035], [0, .03]], 0, h-.035, 0, OAK_LOOSE, 18), *legs_, hit(.3, h-.04, .3, 0, 0, 0)], seats=[{"at": [0, h, 0], "size": [.5, .8, .5]}], merge=True)


def bench():
    end = lambda x: [prism([[-.19, 0], [.19, 0], [.15, .1], [.12, .2], [.17, .37], [-.17, .37], [-.12, .2], [-.15, .1]], .11, x, 0, 0, CARVED, turn=[0, 90, 0])]
    return prop([s(1.7, .08, .42, 0, .37, 0, CARVED, r=.02), b(1.6, .03, .36, 0, .345, 0, CARVED), *end(-.6), *end(.6), hit(1.4, .36, .3, 0, 0, 0)],
        seats=[{"at": [x, .45, .02], "size": [.7, .9, .55]} for x in (-.42, .42)], merge=True)


def spout():
    q = [b(.34, .24, .2, 0, 2.18, .11, LEAD), b(.42, .05, .28, 0, 2.4, .13, LEAD), b(.24, .1, .15, 0, 2.08, .09, LEAD), cyl(.11, 1.6, 0, 2.44, .08, LEAD), b(.2, .04, .05, 0, 3.1, .05, LEAD), b(.2, .04, .05, 0, 3.7, .05, LEAD)]
    # The pump: a lead cistern's neck with an iron spout, and its pipe up to the hopper.
    x = .82
    q += [b(.24, .1, .24, x, 0, .24, CARVED), cyl(.13, .8, x, .1, .24, IRON), cyl(.17, .04, x, .3, .24, IRON), cyl(.17, .04, x, .86, .24, IRON), cyl(.1, .16, x, .9, .24, IRON), tube([[x, .6, .3], [x, .62, .42], [x, .56, .46]], .022, IRON), b(.03, .14, .05, x, .92, .3, IRON)]
    q += [tube([[x, .5, .16], [x, .55, .06], [x, 2.2, .05], [x-.1, 2.36, .06], [.16, 2.36, .1]], .02, LEAD), hit(.24, 1.1, .24, x, 0, .24), hit(.86, .42, .68, 0, 0, .5)]
    return scripted("spout", q, models=[cut("roof_trough", 0, 0, .0)])


def vane():
    q = [lathe([[.3, 0], [.3, .1], [.24, .16], [.2, .22], [0, .22]], 0, 0, 0, CARVED, 8), cyl(.07, 4.1, 0, .2, 0, IRON), b(.2, .3, .22, 0, .84, .06, IRON, r=.02), lathe([[0, 0], [.09, 0], [.1, .03], [.05, .08], [0, .08]], 0, 1.16, 0, IRON, 16)]
    for x, z, w in ((0, -1, "N"), (1, 0, "E"), (0, 1, "S"), (-1, 0, "W")):
        q.append(tube([[0, 3.35, 0], [x*.36, 3.35, z*.36]], .009, IRON, sides=6))
    q += [tube([[.0, 3.2, 0], [.1*x, 3.28, .1*z], [.22*x, 3.35, .22*z]], .006, IRON, sides=5) for x, z in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    return scripted("vane", q+[hit(.4, 2, .4, 0, 0, 0)])


def crane():
    q = []
    for z in (-1.47, 1.47): # The wheel's two trestles
        q += [b(.15, 2.64, .13, x, -.02, z, OAK, turn=[0, 0, t]) for x, t in ((-.62, -28), (.62, 28))]
        q += [b(3.1, .16, .2, 0, 0, z, OAK), b(1.3, .14, .16, 0, 1.12, z, OAK), b(.34, .22, .17, 0, 2.27, z, OAK), b(.2, .06, .18, 0, 2.52, z, IRON), hit(3.0, 1.2, .2, 0, 0, z)]
    q += [b(.14, .12, 2.9, x, .0, 0, OAK) for x in (-1.45, 1.45)]
    q += [hit(4.1, 4.3, 1.24, 0, .1, 0), b(.05, .3, .04, .26, 2.52, 1.4, IRON, turn=[0, 0, 40])]
    # The traveler beam over the well, on the arcade plates, and the strap that holds the first sheave.
    q += [b(.16, .2, 7.3, -6.1, 3.45, 2.2, OAK), b(.09, .5, .03, -2.9, 2.9, 1.07, IRON), b(.09, .5, .03, -2.9, 2.9, .93, IRON), b(.3, .03, .2, -2.9, 3.17, 1.0, IRON)]
    # Boards laid in the vault's pocket, for the loads to stand on.
    q += [b(1.15, .04, .2, -6.1, -1.36, .72+.22*i, PLANK) for i in range(4)] + [b(.1, .1, .95, x, -1.46, 1.05, OLD) for x in (-6.5, -5.7)]
    return scripted("crane", q, models=[])


def eye():
    q = [b(.62, .012, .05, 0, 0, z, OAK) for z in (-.29, .29)] + [b(.05, .012, .6, x, 0, 0, OAK) for x in (-.29, .29)] + [b(.5, .004, .48, 0, .002, 0, "#0d0b0a r1")]
    q += [lathe([[0, .01], [.06, 0], [.12, .04], [.15, .1], [.143, .1], [.11, .045], [0, .02]], .72, 0, .5, "#7a5a3a r0.6", 20)]
    q += [b(.03, .003, .045, .72+.055*math.sin(i*2.4)*(i % 3)/2, .03+.004*(i % 5), .5+.055*math.cos(i*2.4)*(i % 4)/3, "#5f78d8 r0.8", turn=[12*(i % 3), 50*i, 9*(i % 4)]) for i in range(16)]
    return scripted("eye", q)


def bosses():
    """Five bosses on two baulks, tipped toward whoever comes from the stairs, and a tag on each."""
    q = [s(4.0, .14, .14, 0, 0, z, OLD) for z in (-.2, .24)] + [b(4.0, .42, .07, 0, .12, -.27, OLD)]
    names = ["leaf", "wave", "boat", "bird", "blank"]
    for i in range(5):
        x = -1.56+.78*i
        q += [b(.08, .05, .001, x+.2, .2, .37, PAPER, turn=[-12, 0, 4]), tube([[x+.2, .245, .368], [x+.19, .3, .33]], .0015, IRON, sides=4)]
    return prop(q+[hit(4.0, .6, .5, 0, 0, 0)], models=[cut(f"roof_boss_{n}", rn(-1.56+.78*i), .37, -.0, turn=[42, 0, [6, -4, 2, -8, 0][i]]) for i, n in enumerate(names)], merge=True)


def tie_bars():
    q = [cyl(.05, 5.5, 0, -.22-2.75, 0, IRON, turn=[90, 0, 0])] + [b(.16, .16, .03, 0, -.3, z, IRON, turn=[0, 0, 45]) for z in (-2.66, 2.66, -.9, .9)]
    return prop(q, merge=True)


def scaffold():
    q = []
    for x in (-1.5, 0, 1.5):
        for z in (-.95, .95):
            high = 3.0 if z > 0 or x else 2.0
            q += [cyl(.09, high, x, 0, z, PALEOAK), cyl(.105, .05, x, 1.86, z, ROPEY), cyl(.105, .05, x, 1.0, z, ROPEY)]
    q += [b(3.3, .08, .08, 0, 1.84, z, PALEOAK) for z in (-.95, .95)] + [b(.08, .08, 2.1, x, 1.77, 0, PALEOAK) for x in (-1.5, 0, 1.5)]
    q += [b(3.26, .05, .27, 0, 1.95, -.84+.28*i, PLANK) for i in range(7)] + [hit(3.3, .1, 2.0, 0, 1.9, 0)]
    q += [b(1.5, .05, .05, x, y, .95, PALEOAK) for x, y in ((.78, 2.5), (.78, 2.95))] + [b(.62, .05, .05, -1.2, y, .95, PALEOAK) for y in (2.5, 2.95)]
    q += [b(.05, .05, 1.9, x, y, 0, PALEOAK) for x in (-1.5, 1.5) for y in (2.5, 2.95)]
    q += [hit(1.6, 1.05, .08, .75, 2.0, .95), hit(.66, 1.05, .08, -1.2, 2.0, .95), hit(.08, 1.05, 1.9, -1.55, 2.0, 0), hit(.08, 1.05, 1.9, 1.55, 2.0, 0)]
    q += [b(.05, 2.6, .05, x, -.18, -.99, PALEOAK, turn=[0, 0, t]) for x, t in ((-.75, 38), (.75, -38))]
    q += [hit(.12, 1.9, .12, x, 0, z) for x in (-1.5, 0, 1.5) for z in (-.95, .95)]
    return prop(q, merge=True)


ROPEY = "#8f7a55 r0.95"


def ladder():
    long, lean = 3.05, -11
    m = math.radians(-lean)
    at = lambda t, x=0: [rn(x), rn(t*math.cos(m)), rn(.18-t*math.sin(m))]
    q = [tube([at(0, x), at(long, x)], .026, PALEOAK, sides=8) for x in (-.22, .22)] + [tube([at(.28+.29*i, -.22), at(.28+.29*i, .22)], .015, PALEOAK, sides=6) for i in range(9)]
    return scripted("ladder", q, merge=True)


def owl_box():
    q = [b(.5, .5, .02, 0, 0, -.18, OLD), b(.02, .5, .38, -.24, 0, 0, OLD), b(.02, .5, .38, .24, 0, 0, OLD), b(.5, .02, .4, 0, 0, 0, OLD), b(.58, .025, .5, 0, .5, .02, OLD, turn=[7, 0, 0]), b(.3, .025, .1, 0, -.02, .25, OLD)]
    q += [b(.18, .006, .01, .1*math.sin(i*2.1), .025+.002*i, .06*math.cos(i*1.7), STRAW, turn=[0, i*53, 0]) for i in range(14)]
    return scripted("owl", q)


def crate_box(x, y, z, w=.8, h=.56, d=.6, no=None):
    e = .035
    q = [b(w-.05, h-.04, d-.05, x, y+.02, z, PLANK)]
    q += [b(.075, h, .02, x+sx*(w/2-.05), y, z+sz*(d/2-.012), OLD) for sx in (-1, 1) for sz in (-1, 1)] + [b(w, .075, .018, x, y+yy, z+sz*(d/2-.015), OLD) for yy in (0, h-.075) for sz in (-1, 1)]
    q += [b(.02, h, .075, x+sx*(w/2-.012), y, z+sz*(d/2-.05), OLD) for sx in (-1, 1) for sz in (-1, 1)] + [b(w, .02, .09, x, y+h-.015, z+zz, OLD) for zz in (-d/2+.05, d/2-.05)]
    return q


def crates():
    q = [*crate_box(0, 0, 0), *crate_box(.9, 0, .06), *crate_box(.42, .57, -.02), *crate_box(-.94, 0, -.03, .82), *crate_box(-1.9, 0, .02, .86, .7)]
    return scripted("marks", q+[hit(2.7, .56, .6, 0, 0, 0), hit(.8, .6, .6, .42, .56, 0), hit(.86, .7, .6, -1.9, 0, 0)], merge=True)


def open_crate():
    w, h, d = .78, .54, .58
    q = [b(w, .02, d, 0, 0, 0, PLANK), *[b(w, h, .02, 0, 0, z*(d/2-.01), PLANK) for z in (-1, 1)], *[b(.02, h, d, x*(w/2-.01), 0, 0, PLANK) for x in (-1, 1)]]
    q += [b(.075, h, .016, sx*(w/2-.05), 0, sz*(d/2+.006), OLD) for sx in (-1, 1) for sz in (-1, 1)] + [b(w-.04, .2, d-.04, 0, .1, 0, "#a98a48 r0.95")]
    return scripted("crate", q+[hit(w, h, d, 0, 0, 0)])


def nowhere():
    q = [b(.13, 2.16, .24, x, 0, .08, OAK) for x in (-.555, .555)] + [b(1.24, .15, .26, 0, 2.08, .08, OAK), b(1.32, .05, .3, 0, 2.22, .09, OAK), b(1.0, .03, .2, 0, 0, .08, CARVED)]
    return scripted("nowhere", q)


def centering(half=1.1, rise=1.7):
    """The timber form an arch is built on, leaning on a wall."""
    q = []
    for z in (0, .42):
        c = (rise*rise-half*half)/(2*half); r = half+c; last = math.atan2(rise, c)
        for sx in (-1, 1):
            for i in range(6):
                a0, a1 = last*i/6, last*(i+1)/6
                pts = [[sx*(r*math.cos(a)-c), .12+r*math.sin(a)] for a in (a0, a1)]+[[sx*((r-.15)*math.cos(a)-c), .12+(r-.15)*math.sin(a)] for a in (a1, a0)]
                q.append(prism(pts, .045, 0, 0, z, PALEOAK))
        q += [b(2*half, .14, .05, 0, 0, z, PALEOAK), b(.1, rise-.1, .05, 0, .1, z, PALEOAK), b(.08, 1.15, .05, -.42, .12, z, PALEOAK, turn=[0, 0, -28]), b(.08, 1.15, .05, .42, .12, z, PALEOAK, turn=[0, 0, 28])]
    c = (rise*rise-half*half)/(2*half); r = half+c; last = math.atan2(rise, c)
    for sx in (-1, 1): # Laggings
        for i in range(11):
            a = last*(i+.5)/11
            q.append(b(.12, .025, .5, sx*(r*math.cos(a)-c), .12+r*math.sin(a)-.0, .21, PLANK, turn=[0, 0, sx*(math.degrees(a)-90)]))
    return prop(q+[hit(2*half, 1.7, .5, 0, 0, .21)], merge=True)


def planks():
    q = [b(2.6-.13*(i % 3), .045, .2, .05*(i % 4)-.06, .1+.047*(i//4), -.33+.22*(i % 4), [PLANK, OLD, PALEOAK][(i*7) % 3], turn=[0, (i*5) % 3-1, 0]) for i in range(20)]
    q += [b(.1, .1, .9, x, 0, 0, OLD) for x in (-.9, .9)] + [hit(2.6, .35, .9, 0, 0, 0)]
    return prop(q, merge=True)


def bucket(x, z, full=None):
    q = [lathe([[0, 0], [.11, 0], [.14, .24], [.146, .245], [.146, .255], [.133, .255], [.105, .015], [0, .015]], x, 0, z, "#8b8d8a r0.5 m0.6", 20), tube([[x-.14, .24, z], [x-.12, .13, z+.13], [x+.12, .13, z+.13], [x+.14, .24, z]], .004, IRON, sides=5)]
    return q+([lathe([[.128, 0], [0, .03]], x, .19, z, full, 16)] if full else [])


def yard():
    """What stands about where people work: buckets, a broom, a coil of rope."""
    q = [*bucket(0, 0, "#cfc7b2 r0.95"), *bucket(.34, .1), tube([[-.42, 0, -.02], [-.3, 1.4, -.26]], .012, PALEOAK), lathe([[0, 0], [.07, 0], [.05, .2], [.015, .3], [0, .3]], -.44, 0, 0, STRAW, 10)]
    q += [tube([[.75+(.19-.008*k)*math.cos(a*math.tau/14), .02+.03*k, .1+(.19-.008*k)*math.sin(a*math.tau/14)] for a in range(15)], .016, ROPEY, sides=6) for k in range(5)]
    return prop(q, merge=True)


def banker():
    top = .62
    q = [b(.96, .09, .62, 0, top-.09, 0, OAK_LOOSE, r=.01), *[b(.14, top-.09, .14, x, 0, z, OAK_LOOSE) for x in (-.36, .36) for z in (-.2, .2)], b(.8, .1, .06, 0, .14, -.2, OAK_LOOSE), b(.8, .1, .06, 0, .14, .2, OAK_LOOSE)]
    q += [b(.52, .03, .3, 0, top, .0, "#6d5a3c r0.95"), b(.09, .5, .06, 0, top, -.23, OAK_LOOSE, turn=[-14, 0, 0]), hit(.96, top, .62, 0, 0, 0), hit(.46, .42, .2, 0, top, -.06)]
    # The heap of fresh blocks beside it.
    q += [b(.44, .2, .44, .94, 0, -.05, CARVED_LOOSE, r=.012), b(.43, .2, .43, 1.0, .205, 0, CARVED_LOOSE, r=.012, turn=[0, 12, 0]), b(.42, .2, .42, .95, .41, -.04, CARVED_LOOSE, r=.012, turn=[0, -7, 0]), hit(.55, .62, .5, .97, 0, -.02)]
    q += chips(1.7, 1.2, 40, 0, .75)
    return scripted("banker", q, merge=True)


def chips(w, d, n, x=0, z=0):
    return [b(.012+.02*((i*7) % 5)/5, .006+.006*(i % 3), .012+.014*((i*3) % 4)/4, x+w*(((i*37) % 101)/101-.5), 0, z+d*(((i*61) % 97)/97-.5), ["#d8cdb4 r0.95", "#c4b89c r0.95"][i % 2], turn=[0, 41*i, 0]) for i in range(n)]


def old_banker():
    """Osric's own, with a boss nobody has cut yet, a square and a pencil."""
    q = [s(1.3, .1, .7, 0, .52, 0, OAK_LOOSE, r=.01), *[b(.16, .52, .16, x, 0, z, OAK_LOOSE) for x in (-.5, .5) for z in (-.22, .22)], hit(1.3, .52, .7, 0, 0, 0), hit(.7, .3, .6, -.2, .62, 0)]
    q += [b(.3, .004, .03, .42, .62, .1, STEEL_), b(.03, .004, .2, .285, .62, .185, STEEL_), tube([[.3, .626, -.1], [.47, .626, -.06]], .004, "#7d1d2a r0.5", sides=6), *chips(1.6, 1.0, 26, 0, .7)]
    return prop(q, models=[cut("roof_boss_blank", -.2, .62, 0)], merge=True)


STEEL_ = "#8b9298 r0.35 m0.85"


def rack():
    q = [s(1.75, .1, .05, 0, 1.52, .03, OAK_LOOSE), b(1.75, .06, .08, 0, 1.1, .04, OAK_LOOSE), b(1.8, .9, .02, 0, .95, .01, PALEOAK), b(1.86, .05, .14, 0, 1.85, .06, OAK_LOOSE)]
    q += [cyl(.012, .1, x, 1.5, .08, IRON, turn=[80, 0, 0]) for x in (-.685, -.555, -.465, -.335)]
    return scripted("tools", q, merge=True)


def grindstone():
    q = [b(.07, .06, 1.1, x, .56, 0, OAK_LOOSE) for x in (-.2, .2)] + [b(.07, .62, .07, x, 0, z, OAK_LOOSE, turn=[t, 0, 0]) for x in (-.2, .2) for z, t in ((-.42, 7), (.42, -7))]
    q += [b(.08, .16, .1, x, .62, 0, OAK_LOOSE) for x in (-.2, .2)] + [b(.36, .05, .07, 0, .2, z, OAK_LOOSE) for z in (-.44, .44)]
    q += [b(.24, .1, .5, 0, .4, 0, "#6f7a80 r0.4 m0.5"), b(.2, .01, .46, 0, .49, 0, "#3f4a50 r0.1"), b(.12, .02, .2, .24, .63, .1, OAK_LOOSE), hit(.5, .9, 1.0, 0, 0, 0)]
    return scripted("grindstone", q, merge=True)


def tracing():
    q = [b(3.5, .012, 2.8, 0, 0, 0, "cathedral_roof_chalk")] + [b(3.62, .02, .06, 0, 0, z, OAK) for z in (-1.43, 1.43)] + [b(.06, .02, 2.8, x, 0, 0, OAK) for x in (-1.78, 1.78)]
    q += [b(3.7, .04, .07, 0, .22, -1.62, OAK_LOOSE), b(3.7, .05, .03, 0, 1.0, -1.655, OAK_LOOSE)]
    return scripted("tracing", q)


def profiles():
    """Zinc templates for moldings, on nails."""
    shapes = [[[0, 0], [.3, 0], [.3, .08], [.24, .12], [.26, .18], [.2, .24], [.12, .22], [.1, .3], [.04, .33], [0, .33]], [[0, 0], [.22, 0], [.26, .06], [.2, .1], [.24, .17], [.17, .21], [.19, .3], [.1, .4], [0, .42]],
        [[0, 0], [.34, 0], [.34, .05], [.27, .06], [.2, .1], [.16, .17], [.15, .26], [.09, .27], [.08, .36], [0, .36]], [[-.15, 0], [.15, 0], [.12, .08], [.17, .16], [.06, .2], [.03, .34], [-.03, .34], [-.06, .2], [-.17, .16], [-.12, .08]]]
    q = [b(2.5, .07, .03, 0, y, .015, OAK_LOOSE) for y in (1.25, 1.95)]
    for i in range(7):
        x, y = -1.05+.35*i if i < 7 else 0, 1.0+.72*(i % 2)
        q += [prism([[p*(1 if i % 3 else -1), h] for p, h in shapes[i % 4]], .004, x, y-.12, .036, "cathedral_roof_zinc"), cyl(.01, .03, x+(.05 if i % 3 else -.05), y+.13, .04, IRON, turn=[90, 0, 0])]
    return prop(q, merge=True)


def desk():
    q = table(1.5, .7, .76)
    q += [b(1.0, .02, .5, -.1, .79, -.03, OAK_LOOSE, turn=[7, 0, 0]), b(.72, .003, .42, -.12, .815, -.03, PAPER, turn=[7, 0, 0])]
    # The drawing of the niche, with its right side blank.
    ink = "#3a2c20 r0.95"
    q += [b(.004, .001, .2, x, .8185, .0, ink, turn=[7, 0, 0]) for x in (-.3, -.2)] + [b(.004, .001, .13, -.275, .8245, -.115, ink, turn=[7, -25, 0]), b(.1, .001, .004, -.25, .806, .1, ink, turn=[7, 0, 0])]
    q += [cyl(.07, .1, .6, .76, -.2, BRONZE), *[tube([[.6, .84, -.2], [.6+.03*math.sin(i*2), .98, -.2+.03*math.cos(i*2)]], .004, c, sides=6) for i, c in enumerate(("#7d1d2a r0.5", "#1f3f94 r0.5", PALEOAK, PALEOAK))]]
    return prop(q, merge=True)


def chair():
    q = [s(.44, .04, .42, 0, .43, 0, OAK_LOOSE, r=.012), *legs(.42, .4, .43, t=.045), b(.045, .5, .045, -.19, .45, -.19, OAK_LOOSE, turn=[-5, 0, 0]), b(.045, .5, .045, .19, .45, -.19, OAK_LOOSE, turn=[-5, 0, 0])]
    q += [b(.38, .09, .025, 0, y, z, OAK_LOOSE, turn=[-5, 0, 0]) for y, z in ((.62, -.205), (.82, -.222))] + [b(.4, .035, .38, 0, .465, .01, COBALT_LOOSE, r=.015), b(.36, .03, .03, 0, .2, .17, OAK_LOOSE)]
    return prop(q, seats=[{"at": [0, .5, .02], "size": [.5, .95, .5]}], merge=True)


def tea_table(): return scripted("tea", table(.8, .5, .74), merge=True)


def trunk():
    q = [s(.95, .42, .5, 0, .04, 0, "#3d4a3a r0.8", r=.015), b(.97, .05, .52, 0, .42, 0, "#33402f r0.8", r=.015), *[b(.05, .45, .53, x, .035, 0, LEATHER) for x in (-.3, .3)], b(.09, .1, .02, 0, .32, .255, BRASS), *[b(.9, .04, .05, 0, 0, z, OAK_LOOSE) for z in (-.18, .18)]]
    return scripted("radio", q, merge=True)


def chess_table(): return scripted("chess", [lathe([[0, 0], [.2, 0], [.21, .03], [.06, .08], [.04, .2], [.05, .5], [.12, .66], [0, .66]], 0, 0, 0, OAK_LOOSE, 18), s(.66, .04, .66, 0, .66, 0, OAK_LOOSE, r=.012), hit(.5, .66, .5, 0, 0, 0)], merge=True)


def shelf():
    q = [b(.03, 1.5, .26, x, 0, 0, OAK_LOOSE) for x in (-.55, .55)] + [b(1.1, .03, .26, 0, y, 0, OAK_LOOSE) for y in (.08, .5, .92, 1.34)] + [b(1.1, 1.5, .015, 0, 0, -.13, OAK_LOOSE), hit(1.13, 1.5, .28, 0, 0, 0)]
    x, colors = -.5, ["#1f3f94 r0.8", "#4a2c1e r0.8", "#7d1d2a r0.8", "#2c5c46 r0.8", "#8a6a45 r0.8", "#25272a r0.8"]
    for i in range(34):
        row = i//13
        if i % 13 == 0: x = -.5
        w = .025+.012*((i*5) % 4)
        q.append(b(w-.003, .2+.03*((i*7) % 4), .15+.01*((i*3) % 4), x+w/2, .53+.42*row if row < 2 else .11, 0, colors[(i*5) % 6])); x += w+.004
    q += [lathe([[0, 0], [.05, 0], [.055, .02], [.05, .12], [.04, .14], [.04, .15], [0, .15]], .36, 1.37, 0, "#1f3f94 r0.35", 16), b(.2, .1, .14, -.32, 1.37, 0, "#b9ab8b r0.9"), lathe([[0, 0], [.04, 0], [.04, .09], [0, .09]], .02, 1.37, 0, "#7d1d2a r0.6", 14)]
    return prop(q, merge=True)


def horse():
    """A shaving horse, for making pegs, and the pegs."""
    q = [s(1.5, .07, .28, 0, .42, 0, PALEOAK, r=.02), *[tube([[x, 0, z*1.7], [x*.86, .44, z]], .025, PALEOAK, sides=7) for x in (-.62, .62) for z in (-.09, .09)], b(.55, .04, .2, .38, .6, 0, PALEOAK, turn=[0, 0, 12]), b(.05, .16, .16, .2, .47, 0, PALEOAK), b(.07, .72, .04, .5, .14, .13, PALEOAK, turn=[0, 0, -8]), b(.07, .72, .04, .5, .14, -.13, PALEOAK, turn=[0, 0, -8]), b(.08, .07, .3, .555, .78, 0, PALEOAK), hit(.7, .42, .26, .3, 0, 0)]
    q += [b(.025, .025, .22, .35+.04*(i % 7), .0+.026*(i//7), .42+.02*(i % 3), "#c9b48c r0.8", turn=[0, 7*(i % 5), 0]) for i in range(20)]
    q += [b(.05, .004, .02, -.3+.9*((i*31) % 47)/47, 0, .2+.4*((i*17) % 29)/29, "#d8c49a r0.9", turn=[20*(i % 3), 47*i, 0]) for i in range(30)]
    return prop(q, seats=[{"at": [-.42, .5, 0], "yaw": 90, "size": [.5, .9, .5]}], merge=True)


def lodge_beams():
    q = [b(.3, .34, 9.7, 0, 4.96, 0, OAK)] + [b(.2, 1.5, .18, 0, 3.72, z*4.24, OAK, turn=[-z*45, 0, 0]) for z in (-1, 1)] + [b(.2, 1.46, .2, 0, 3.5, z*4.76, OAK) for z in (-1, 1)] + [b(.3, .22, .26, 0, 3.3, z*4.74, CARVED) for z in (-1, 1)]
    return prop(q, merge=True)


def works():
    """A pinnacle on its sledge, waiting for a dry week, and dressed stones on battens."""
    q = [s(2.1, .1, .1, 0, .06, z, OLD, r=.02) for z in (-.24, .24)] + [b(.12, .06, .62, x, .16, 0, OLD) for x in (-.8, -.2, .5)] + [cyl(.05, .66, x, .0, 0, PALEOAK, turn=[90, 0, 0]) for x in (-.9, .1, .9)]
    q += [b(.8, .4, .4, -.6, .22, 0, CARVED_LOOSE, r=.012), b(.07, .5, .5, -.18, .17, 0, CARVED_LOOSE, r=.012), b(.05, .46, .46, -1.0, .19, 0, CARVED_LOOSE, r=.012)]
    q += [lathe([[.23, 0], [.2, .1], [.03, 1.05], [.05, 1.07], [.075, 1.12], [.05, 1.17], [0, 1.19]], .42, -.175, 0, CARVED_LOOSE, 4, turn=[0, 45, -90])]
    q += [tube([[x, .14, -.29], [x, .5, -.24], [x, .66, 0], [x, .5, .24], [x, .14, .29]], .012, ROPEY, sides=6) for x in (-.75, -.42)]
    for i in range(7): # The pile of dressed stones
        row, k = divmod(i, 3) if i < 6 else (2, 0)
        q.append(b(.52, .28, .36, 1.75+.58*k+(.29 if row == 2 else 0)+.03*row, .07+.31*row, .02*((i*3) % 4), CARVED_LOOSE, r=.01, turn=[0, (i*5) % 7-3, 0]))
    q += [b(1.8, .06, .07, 2.33, 0, z, OLD) for z in (-.12, .14)] + [b(1.7, .03, .05, 2.33, .345+.31*j, z, PLANK) for j in range(2) for z in (-.1, .12)]
    return prop(q+[hit(2.0, .62, .6, 0, 0, 0), hit(1.75, .66, .4, 2.33, 0, .02)], merge=True)


def ribs():
    """Boards sawn to the curve of ribs, leaning on a wall."""
    def bow(r, sweep, wide):
        n = 9
        outer = [[r*math.sin(sweep*(i/n-.5)), r*math.cos(sweep*(i/n-.5))] for i in range(n+1)]
        inner = [[(r-wide)*math.sin(sweep*(i/n-.5)), (r-wide)*math.cos(sweep*(i/n-.5))] for i in range(n, -1, -1)]
        low = min(p[1] for p in inner)
        return [[rn(x), rn(y-low)] for x, y in outer+inner]
    q = [prism(bow(rr, a, w), .018, x, .01, .05+.022*i, m, turn=[-5, 0, 0]) for i, (x, rr, a, w, m) in enumerate(((-1.05, .95, 2.0, .2, PLANK), (.25, 1.3, 1.5, .16, PALEOAK), (1.35, .8, 2.1, .18, OLD)))]
    q += [prism([[-.34, 0], [.34, 0], [0, 1.28]], .016, .72, .01, .14, PALEOAK, turn=[-6, 0, 0])]
    return prop(q, merge=True)


def hung_lantern(up):
    return scripted("lantern", [cyl(.012, up, 0, 0, 0, ROPEY), b(.06, .03, .06, 0, up-.03, 0, IRON)])


BEASTS = ["gull", "mason", "angler", "crab", "octopus", "walrus", "catfish"]
PROPS = {
    **{f"cathedral_roof_beast_{n}": scripted("beast", [hit(.34, .4, .22, 0, 0, 0)]) for n in BEASTS},
    "cathedral_roof_bench": bench(), "cathedral_roof_spout": spout(), "cathedral_roof_vane": vane(), "cathedral_roof_niche": scripted("niche", [], models=[cut("roof_niche")]),
    "cathedral_roof_kite": scripted("kite"), "cathedral_roof_telescope": scripted("telescope", [hit(.26, 1.3, .26, 0, 0, 0)]), "cathedral_roof_shoes": scripted("shoes"), "cathedral_roof_gull": scripted("gull"),
    "cathedral_roof_wind": scripted("wind"), "cathedral_roof_roll": prop([cyl(.05, 2.7, 0, -1.352, 0, LEAD, turn=[90, 0, 0])]), "cathedral_roof_gutter": prop([b(39.4, .035, .05, 0, 0, z, LEAD) for z in (-.09, .09)]+[b(39.4, .012, .14, 0, 0, 0, "#39414a r0.25 m0.4")]),
    "cathedral_roof_timbers": prop([], models=[cut("roof_roof")]), "cathedral_roof_timbers_transept": prop([], models=[cut("roof_roof_transept")]),
    "cathedral_roof_truss": prop([hit(.28, 3.2, .28, 0, 0, POST-LANE), hit(.28, 3.2, .28, 0, 0, 11.12-LANE)], models=[cut("roof_truss")]), "cathedral_roof_truss_transept": prop([hit(.28, 3.2, .28, 0, 0, z) for z in (-5.62, 5.62)], models=[cut("roof_truss_transept")]),
    "cathedral_roof_tie_bars": tie_bars(), "cathedral_roof_crane": crane(), "cathedral_roof_eye": eye(), "cathedral_roof_bosses": bosses(), "cathedral_roof_bats": scripted("bats"), "cathedral_roof_peg": scripted("peg"), "cathedral_roof_marks": scripted("marks"),
    "cathedral_roof_lantern": hung_lantern(.8), "cathedral_roof_lantern_long": hung_lantern(2.5), "cathedral_roof_hammock": scripted("hammock", [cyl(.022, .22, x, 1.36, 0, ROPEY, turn=[0, 0, 80]) for x in (-1.46, 1.46)]),
    "cathedral_roof_trunk": trunk(), "cathedral_roof_chess": chess_table(), "cathedral_roof_stool": stool(), "cathedral_roof_shelf": shelf(), "cathedral_roof_tea": tea_table(), "cathedral_roof_horse": horse(), "cathedral_roof_chair": chair(),
    "cathedral_roof_rug": prop([b(2.6, .012, 1.8, 0, 0, 0, "#2b4a96 r0.95"), *[b(2.4-.0, .002, .05, 0, .012, z, "#c79a45 r0.95") for z in (-.78, .78)], *[b(.05, .002, 1.6, x, .012, 0, "#c79a45 r0.95") for x in (-1.18, 1.18)]], merge=True),
    "cathedral_roof_scaffold": scaffold(), "cathedral_roof_ladder": ladder(), "cathedral_roof_owl": owl_box(), "cathedral_roof_hoist": scripted("hoist"), "cathedral_roof_crates": crates(), "cathedral_roof_crate": open_crate(), "cathedral_roof_nowhere": nowhere(),
    "cathedral_roof_centering": centering(), "cathedral_roof_planks": planks(), "cathedral_roof_yard": yard(),
    "cathedral_roof_banker": banker(), "cathedral_roof_old_banker": old_banker(), "cathedral_roof_rack": rack(), "cathedral_roof_grindstone": grindstone(), "cathedral_roof_tracing": tracing(), "cathedral_roof_profiles": profiles(), "cathedral_roof_desk": desk(), "cathedral_roof_beam": lodge_beams(), "cathedral_roof_works": works(), "cathedral_roof_ribs": ribs(),
}


def roof_walk():
    u = CLERESTORY
    beast = lambda id, x, turn, lines, **k: K(id, f"beast_{id}", x, 14.87, 180+turn, 1.2, u, beast=id, lines=lines, **k)
    a = [beast("angler", -15.0, -12, ["Somebody keeps its lamp lit. Nobody has said who.", "It is smiling. That is only the shape of it."]), beast("mason", -11.4, 14, ["The mason with the toothache. He has had it since 1390.", "The cloth is damp. It is the weather. It is probably the weather."]),
         beast("gull", -7.6, -8, ["It is made of stone, and it is not speaking to you.", "You have been forgiven, or else it has forgotten.", "It would like it known that it was here first."], sulks=True), beast("crab", 0.0, 10, ["The crab has been asked to mind a boat. It is taking this seriously.", "The boat is empty. It is holding it up very carefully all the same."]),
         beast("octopus", 3.3, -14, ["The octopus is still on the same page.", "One arm is keeping the place."]), beast("walrus", 7.6, 6, ["Asleep. You find you are whispering.", "It has snored a small hollow in the parapet."]), beast("catfish", 18.0, 18, ["A catfish. The mason was told to carve one, and did not like to ask.", "It would purr, if it were a cat all the way down."])]
    a += [K("bench_west", "bench", -7.6, 11.98, 0, None, u), K("bench_middle", "bench", 3.8, 11.98, 0, None, u), K("bench_east", "bench", 18.2, 11.98, 0, None, u)]
    a += [K("spout", "spout", -13.3, 11.66, 0, None, u), K("niche", "niche", -1.9, 11.67, 0, None, u), K("vane", "vane", -18.3, 14.15, 180, None, u), K("telescope", "telescope", -3.8, 14.25, 180, None, u), K("kite", "kite", 5.7, 14.92, 0, None, u), K("shoes", "shoes", -9.5, 13.35, 0, None, u)]
    a += [K("live_gull_1", "gull", -5.0, 14.9, 160, 1.2, u, sidles=[.35, 0, 0]), K("live_gull_2", "gull", 1.35, 14.9, 40, 1.2, u, sidles=[-.3, 0, 0]), K("live_gull_3", "gull", 8.4, 14.2, 120, None, u, sidles=[.5, 0, .2]), K("live_gull_4", "gull", -16.0, 14.9, 200, 1.2, u, sidles=[-.3, 0, 0])]
    a += [K("wind", "wind", 0, 13.2, 0, None, u, spots=[[-13, 2.4, .6], [0, 2.6, .6], [13, 2.4, .6]])]
    a += [K(f"roll_{i}", "roll", x, 13.2, 0, .004, u) for i, x in enumerate((-16.65, -5.7, -1.9, 1.9, 5.7, 19.0))] + [K("gutter", "gutter", 0, 14.68, 0, .002, u), K("yard_walk", "yard", -14.6, 12.05, 0, None, u)]
    a += [paper("roof_notice", 9.5, 11.69, 0, 1.55, "cathedral_roof/roof", u, standing=True), carve("roof_motto", 1.9, 11.66, 0, 1.75, "MIND THE EDGE", .07, u, spacing=.1)]
    return a


def attic():
    a = [K("timbers", "timbers", 0, LANE)] + [K(f"truss_{i}", "truss", x, LANE) for i, x in enumerate(TRUSSES)] + [K(f"tie_{i}", "tie_bars", x, MIDDLE) for i, x in enumerate(TRUSSES[2:8])]
    # Marks on the north faces of the posts, for whoever comes from the stairs.
    a += [K("marks", "marks", 0, POST, marks=[[n, .13, rn(x), 1.72, -.1255, 0, 180, 0] for n, x in zip(CUT, TRUSSES)])]
    a += [K("crane", "crane", *CRANE), K("eye", "eye", -3.8, MIDDLE), K("bosses", "bosses", -3.8, 4.62, 180), K("peg", "peg", 1.9, POST, 180), K("bats_west", "bats", -7.6, POST, 0, 3.24), K("bats_east", "bats", 17.6, POST, 0, 3.24, count=5, spread=.6)]
    a += [K(f"lantern_{i}", "lantern", x, 3.6, 0, 2.4) for i, x in enumerate((-9.5, 5.7, 15.3))] + [K("lantern_den", "lantern", -16.65, 8.2, 0, 2.4, real=True)]
    a += [K("hammock", "hammock", -14.975, POST), K("rug", "rug", -17.6, 8.5), K("trunk", "trunk", -19.35, 6.2, 90, high=.47), K("den_tea", "tea", -19.4, 7.9, 90), K("shelf", "shelf", -19.62, 9.7, 90), K("chess", "chess", -17.6, 10.2, high=.7), K("stool_1", "stool", -17.6, 9.35), K("stool_2", "stool", -18.4, 10.3)]
    a += [paper("roof_den_note", -19.3, 6.62, 75, .478, "cathedral_roof/den", ROOF), paper("roof_chess_card", -17.37, 10.43, 20, .705, "cathedral_roof/chess", ROOF), paper("roof_bosses_list", -1.55, 4.72, 180, 1.5, "cathedral_roof/bosses", ROOF, standing=True)]
    a += [paper("roof_eye_note", -4.5, 7.75, 20, .004, "cathedral_roof/eye", ROOF), paper("roof_wheel_card", 10.93, 6.87, 0, 1.18, "cathedral_roof/wheel", ROOF, standing=True)]
    a += [K("horse", "horse", 18.2, 9.4, 200), K("planks_east", "planks", 17.9, 6.6, 90), K("yard_east", "yard", 16.4, 10.5), K("wind_attic", "wind", 0, LANE, spots=[[-10, 3.8, 0], [10, 3.8, 0]], noise="loop_cathedral_roof_attic", loudness=-12.0, extent=[20.5, 4.0, 5.5])]
    return a


def transept_attic():
    a = [K("timbers_transept", "timbers_transept", 14, -6.85, 90)] + [K(f"truss_transept_{i}", "truss_transept", 14, z, 90) for i, z in enumerate((-11.02, -7.04, -3.06))]
    a += [K("scaffold", "scaffold", 17.7, -13.65), K("ladder", "ladder", 17.0, -12.36), K("owl", "owl", 18.55, -14.62, 0, 3.12), K("hoist", "hoist", 14, -7.04)]
    a += [K("crates", "crates", 8.75, -4.3, 90, marks=[["2,204", .1, 0, .28, .3, 0, 0, 0], ["2,205", .1, .9, .28, .36, 0, 0, 0], ["9,411", .1, .42, .86, .28, 0, 0, 180], ["40", .16, -.94, .28, .275, 0, 0, 0], ["SUND", .13, -1.9, .3, .325, 0, 0, 0]]), K("crate", "crate", 10.9, -1.9, 70), K("nowhere", "nowhere", 19.83, -2.0, -90)]
    a += [K("centering", "centering", 19.5, -7.9, -90), K("planks", "planks", 11.4, -14.2), K("yard_store", "yard", 13.6, -14.3), K("lantern_store", "lantern", 12.0, -3.06, 0, 2.4), paper("roof_scaffold_tag", 17.7, -12.58, 0, 1.5, "cathedral_roof/scaffold", ROOF, standing=True)]
    return a


def lodge():
    a = [K(f"beam_{i}", "beam", x, -10) for i, x in enumerate((-6, -2, 2, 6))]
    a += [K("banker", "banker", -1.6, -14.2), K("old_banker", "old_banker", -4.4, -14.2), K("rack", "rack", 1.7, -14.83), K("grindstone", "grindstone", 4.3, -13.7), K("tracing", "tracing", 0, -6.8, 180), K("profiles", "profiles", -7.88, -13.0, 90)]
    a += [K("desk", "desk", -5.8, -5.55, 180), K("desk_chair", "chair", -5.8, -6.3, 0), K("lodge_tea", "tea", 5.9, -5.45, 180), K("lodge_stool_1", "stool", 5.0, -5.7), K("lodge_stool_2", "stool", 6.8, -5.75), K("lodge_yard", "yard", 6.1, -14.4), K("works", "works", 1.6, -10.4, -12), K("ribs", "ribs", 7.88, -12.3, -90)]
    a += [K("lodge_lantern", "lantern_long", -2, -12.9, 0, 2.45, real=True), K("lodge_lantern_2", "lantern_long", 6, -6.6, 0, 2.45)]
    a += [paper("roof_osric_1", -5.45, -5.7, 170, .765, "cathedral_roof/osric_1", ROOF), paper("roof_osric_2", -6.42, -5.75, 200, .765, "cathedral_roof/osric_2", ROOF), paper("roof_osric_3", -.86, -14.03, 12, .626, "cathedral_roof/osric_3", ROOF) , paper("roof_tracing_card", 2.35, -5.13, 180, 1.45, "cathedral_roof/tracing", ROOF, standing=True)]
    return a


def place():
    lights = [glow(f"roof_attic_{i}", x, 3.9, 2.6, 1.1, 8, storey=ROOF) for i, x in enumerate((-9.5, 5.7, 15.3))] + [glow("roof_den", -17.2, 8.0, 2.2, 1.2, 7, storey=ROOF), glow("roof_south_day", -7.6, 10.7, 2.0, .5, 7, DUSK, ROOF, rep=(4, 1, 7.6, 0))]
    lights += [glow("roof_store", 12.4, -4.4, 2.6, 1.1, 8, storey=ROOF), glow("roof_store_day", 17.4, -12.0, 3.2, .8, 8, DUSK, ROOF), glow("roof_lodge_bench", -2, -12.4, 2.5, 1.4, 8, storey=ROOF), glow("roof_lodge_grind", 4.4, -12.0, 2.9, 1.0, 7, storey=ROOF), glow("roof_lodge_tea", 5.6, -7.0, 2.5, 1.0, 7, storey=ROOF), glow("roof_lodge_desk", -5.2, -7.0, 2.5, 1.0, 7, storey=ROOF)]
    lights += [glow("roof_pocket", -7.6, MIDDLE, -.05, .35, 4, storey=ROOF, rep=(4, 1, 5.7, 0)), glow("roof_angler", -15.0, 14.5, 1.75, .35, 3, storey=CLERESTORY)]
    return {"props": roof_walk()+attic()+transept_attic()+lodge(), "lights": lights}


view = lambda name, level, x, z, yaw, pitch=0, y=1.67, **k: {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
station = lambda name, level, x, z, node: view(name, level, x, z, 0, station=f"Generated/Props/{node}/Station", use=True)
VIEWS = [view("walk", 78, -18.9, 12.6, 262, 2), view("beasts", 78, -12.6, 13.2, 215, -6), view("gull", 78, -7.2, 13.6, 165, -8), view("niche", 78, -2.6, 13.9, 14, 0), view("spout", 78, -11.9, 13.3, 40, -4), view("kite", 78, 3.6, 12.6, 222, 24), view("shoes", 78, -9.5, 14.4, 0, -48),
    view("attic", 79, 0, 2.3, 118, 6), view("crane", 79, 6.4, 9.9, 312, 6), view("bosses", 79, -3.9, 2.6, 176, -20), view("den", 79, -12.0, 9.6, 72, -8), view("store", 79, 10.4, .6, 330, 6), view("lodge", 79, 7.2, -8.0, 62, -6), view("lodge_desk", 79, 3.6, -12.4, 130, -8),
    station("carving", 79, -1.6, -13, "RoofBanker"), station("tracing", 79, 0, -8, "RoofTracing"), station("wheel", 79, 12.4, 7.2, "RoofCrane"), station("peephole", 79, -3.8, 8.6, "RoofEye"), station("chess", 79, -17.6, 9.3, "RoofChess")]
