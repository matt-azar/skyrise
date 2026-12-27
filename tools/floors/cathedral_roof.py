"""The cathedral's roof walk on 78, and the attic over the vault, the transept's attic and the masons' lodge on 79.

Scripts are game/props/cathedral/roof_*.gd, models come from tools/cathedral/roof_models.py, the statues and casts from
roof_finds.py, the player's drawings from roof_reliefs.py, the banners and drawings on the walls from roof_pictures.py,
and sounds from tools/audio/cathedral_roof.py.
The crane's script knows where its hook, landing and slots are, counted from the wheel, so if CRANE moves so do they.
"""
import json

from cathedral_kit import *

CRANE = (12.4, 5.3)
LANE = 6.35 # The attic's middle, under the ridge
TRUSSES = [-16.65, -13.3, -9.5, -5.7, -1.9, 1.9, 5.7, 9.5, 15.3]
CUT = ["I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "VIIII"] # As carpenters cut them
POST = 4.85 # z of the attic's north posts
ROOT_ = Path(__file__).resolve().parents[2]
PLANK, OLD = "cathedral_roof_deal", "cathedral_roof_deal_old"
PALEOAK = PLANK # Sawn deal, with its grain. The kit's is plain paint, which looks flat at this size.
STRAW = "#c4a45c r0.95"


def K(id, kind, x, z, yaw=0, y=None, storey=ROOF, **k):
    return {**P(f"roof_{id}", f"cathedral_roof_{kind}", x, z, yaw, y, **k), "storey": storey}


def scripted(name, boxes=None, **k):
    return prop(boxes, script=f"cathedral/roof_{name}", **k)


SIZES = {}
def scan(kit, name, x=0, y=0, z=0, yaw=0, k=1.0, turn=None):
    """One scan from tools/cathedral/roof_finds.py among a prop's boxes: `kit` is "saints", "casts" or "store"."""
    file = f"art/models/cathedral_roof_{kit}/cathedral_roof_{kit}.gltf"
    if kit not in SIZES:
        data = json.loads((ROOT_ / file).read_text())
        SIZES[kit] = {m["name"]: [b - a for a, b in zip(q["min"], q["max"])] for m in data["meshes"] for q in [data["accessors"][m["primitives"][0]["attributes"]["POSITION"]]]}
    w, h, d = SIZES[kit][name]
    return b(rn(w*k), rn(h*k), rn(d*k), x, y, z, "none", turn=turn or ([0, yaw, 0] if yaw else None), solid=False, shape="model", scene=f"res://{file}", only=name)


def legs(w, d, h, mat=OAK_LOOSE, t=.07, solid=False):
    return [b(t, h, t, x*(w-t)/2, 0, z*(d-t)/2, mat, solid=solid) for x in (-1, 1) for z in (-1, 1)]


def table(w, d, h, mat=OAK_LOOSE):
    return [s(w, .05, d, 0, h-.05, 0, mat, r=.012), *legs(w-.08, d-.08, h-.05, mat), b(w-.14, .08, .025, 0, h-.13, d/2-.07, mat), b(w-.14, .08, .025, 0, h-.13, -d/2+.07, mat), b(w-.16, .05, .04, 0, .12, 0, mat), hit(w-.1, h, d-.1, 0, 0, 0)]


def stool(h=.46):
    return prop([hit(.3, h-.04, .3, 0, 0, 0)], models=[made_of("stool_plain", scale=rn(h / .478))], seats=[{"at": [0, h, 0], "size": [.5, .8, .5]}], merge=True)


def bench():
    end = lambda x: [prism([[-.19, 0], [.19, 0], [.15, .1], [.12, .2], [.17, .37], [-.17, .37], [-.12, .2], [-.15, .1]], .11, x, 0, 0, CARVED, turn=[0, 90, 0])]
    return prop([s(1.7, .08, .42, 0, .37, 0, CARVED, r=.02), b(1.6, .03, .36, 0, .345, 0, CARVED), *end(-.6), *end(.6), hit(1.4, .36, .3, 0, 0, 0)],
        seats=[{"at": [x, .45, .02], "size": [.7, .9, .55]} for x in (-.42, .42)], merge=True)


def spout():
    q = [b(.34, .24, .2, 0, 2.18, .11, LEAD), b(.42, .05, .28, 0, 2.4, .13, LEAD), b(.24, .1, .15, 0, 2.08, .09, LEAD), cyl(.11, 1.6, 0, 2.44, .08, LEAD), b(.2, .04, .05, 0, 3.1, .05, LEAD), b(.2, .04, .05, 0, 3.7, .05, LEAD)]
    # The lion's stone, in a frame, and the lead pipe in its mouth.
    q += [s(.74, .7, .09, 0, 1.2, .045, CARVED, r=.015), s(.84, .08, .2, 0, 1.12, .1, CARVED, r=.02), s(.84, .07, .2, 0, 1.9, .1, CARVED, r=.02), cyl(.13, .12, 0, 1.96, .09, LEAD), tube([[0, 1.55, .19], [0, 1.555, .3], [0, 1.545, .37]], .024, LEAD)]
    # The pump: a lead cistern's neck with an iron spout, and its pipe up to the hopper.
    x = .82
    q += [b(.24, .1, .24, x, 0, .24, CARVED), cyl(.13, .8, x, .1, .24, IRON), cyl(.17, .04, x, .3, .24, IRON), cyl(.17, .04, x, .86, .24, IRON), cyl(.1, .16, x, .9, .24, IRON), tube([[x, .6, .3], [x, .62, .42], [x, .56, .46]], .022, IRON), b(.03, .14, .05, x, .92, .3, IRON)]
    q += [tube([[x, .5, .16], [x, .55, .06], [x, 2.2, .05], [x-.1, 2.36, .06], [.16, 2.36, .1]], .02, LEAD), hit(.24, 1.1, .24, x, 0, .24), hit(.86, .42, .68, 0, 0, .5)]
    return scripted("spout", q, models=[cut("roof_trough", 0, 0, .0)])


def vane():
    q = [lathe([[.3, 0], [.3, .1], [.24, .16], [.2, .22], [0, .22]], 0, 0, 0, CARVED, 8), lathe([[.05, .2], [.036, .9], [.03, 3.3], [0, 3.3]], 0, 0, 0, IRON, 12), b(.2, .2, .2, 0, .22, .1, IRON, r=.02), lathe([[0, 0], [.09, 0], [.1, .03], [.05, .08], [0, .08]], 0, 1.1, 0, IRON, 16), lathe([[0, 0], [.06, .02], [.07, .06], [.04, .1], [0, .1]], 0, 2.5, 0, "#c79a45 r0.3 m0.9", 16)]
    for x, z, w, yaw in ((0, -1, "N", 0), (1, 0, "E", 90), (0, 1, "S", 0), (-1, 0, "W", 90)): # Arms with a small cross at each end
        q += [tube([[0, 2.86, 0], [x*.42, 2.86, z*.42]], .009, IRON, sides=6), b(.02, .13, .02, x*.42, 2.8, z*.42, "#c79a45 r0.3 m0.9"), b(.09, .02, .019, x*.42, 2.87, z*.42, "#c79a45 r0.3 m0.9", turn=[0, yaw, 0])]
    q += [tube([[.0, 2.6, 0], [.12*x, 2.68, .12*z], [.26*x, 2.86, .26*z]], .006, IRON, sides=5) for x, z in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    return scripted("vane", q+[hit(.4, 2, .4, 0, 0, 0)])


def cross():
    return prop([hit(1.44, .5, 1.44, 0, 0, 0), hit(.4, 2.4, .4, 0, .5, 0)], models=[cut("roof_cross")])


def saint(name, high=.72):
    """A statue on a pedestal against the wall."""
    w, d = .66, .56
    q = [s(w, .12, d, 0, 0, 0, CARVED, r=.012), s(w-.07, .05, d-.07, 0, .12, 0, CARVED, r=.015), b(w-.14, high-.33, d-.13, 0, .16, 0, CARVED), s(w-.08, .05, d-.08, 0, high-.17, 0, CARVED, r=.015), s(w, .12, d, 0, high-.12, 0, CARVED, r=.012)]
    return prop(q+[scan("saints", name, 0, high, 0), hit(w, 1.9, d, 0, 0, 0)], merge=True)


def guard(name, w, d, z=0):
    """A carved figure on the parapet, on a plinth of its own."""
    under = [s(w-.12, .07, d-.12, 0, -.07, 0, CARVED, r=.012)] # A step below, because it is deeper than the parapet.
    return prop(under+[s(w, .1, d, 0, 0, 0, CARVED, r=.015), s(w-.07, .04, d-.05, 0, .1, 0, CARVED, r=.012), scan("saints", name, 0, .135, z), hit(w-.1, .9, .3, 0, 0, 0)], merge=True)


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
    q += [b(.03, .003, .045, .72+.055*math.sin(i*2.4)*(i % 3)/2, .03+.004*(i % 5), .5+.055*math.cos(i*2.4)*(i % 4)/3, "#b3202c r0.8", turn=[12*(i % 3), 50*i, 9*(i % 4)]) for i in range(16)]
    return scripted("eye", q)


def bosses():
    """Five bosses on two baulks, tipped toward whoever comes from the elevator, and a tag on each."""
    q = [s(4.0, .14, .14, 0, 0, z, OLD) for z in (-.2, .24)] + [b(4.0, .42, .07, 0, .12, -.27, OLD)]
    names = ["cross", "lamb", "dove", "lily", "blank"]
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
    # What the roof's repair needs: new oak, a sack of nails, a level and a roll of lead.
    q += [b(1.5, .07, .11, .55, 2.0+.075*i, -.7+.03*i, PALEOAK, turn=[0, 2*i-2, 0]) for i in range(3)] + [cyl(.17, .5, 1.1, 2.085, .35, LEAD, turn=[90, 0, 25]), b(.6, .06, .03, .1, 2.0, .6, "#7a5d3c r0.6"), b(.08, .012, .032, .1, 2.052, .6, BRASS)]
    return prop(q, merge=True)


ROPEY = "#8f7a55 r0.95"


def ladder():
    long, lean = 3.05, -11
    m = math.radians(-lean)
    at = lambda t, x=0: [rn(x), rn(t*math.cos(m)), rn(.18-t*math.sin(m))]
    q = [tube([at(0, x), at(long, x)], .026, PALEOAK, sides=8) for x in (-.22, .22)] + [tube([at(.28+.29*i, -.22), at(.28+.29*i, .22)], .015, PALEOAK, sides=6) for i in range(9)]
    return scripted("ladder", q, merge=True)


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
    """Boards stacked to dry, five courses on battens with laths between them."""
    q = [b(.1, .1, .96, x, 0, 0, OLD) for x in (-.9, 0, .9)]
    for row in range(5):
        y = .1+.07*row
        q += [b(2.62-.06*((row*3+i*5) % 4), .042, .2, .03*((row+i*2) % 3)-.03, y, -.345+.23*i, [PLANK, OLD, PALEOAK][(row*4+i*7) % 3]) for i in range(4)]
        if row < 4:
            q += [b(.045, .028, .9, x, y+.042, 0, PALEOAK) for x in (-.9, 0, .9)]
    return prop(q+[hit(2.6, .45, .92, 0, 0, 0)], merge=True)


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
    return [b(.012+.02*((i*7) % 5)/5, .006+.006*(i % 3), .012+.014*((i*3) % 4)/4, x+w*((i*.7548777) % 1-.5)*(.45+.55*((i*.31) % 1)), 0, z+d*((i*.5698403) % 1-.5)*(.45+.55*((i*.47) % 1)), ["#d8cdb4 r0.95", "#c4b89c r0.95"][i % 2], turn=[0, 41*i, 0]) for i in range(n)]


def old_banker():
    """The second bench, with a boss that has only its dome, a square and a pencil."""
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
    # The drawing of the niche
    ink = "#3a2c20 r0.95"
    q += [b(.004, .001, .2, x, .8185, .0, ink, turn=[7, 0, 0]) for x in (-.3, -.2)] + [b(.004, .001, .13, -.275, .8245, -.115, ink, turn=[7, -25, 0]), b(.1, .001, .004, -.25, .806, .1, ink, turn=[7, 0, 0])]
    q += [cyl(.07, .1, .6, .76, -.2, BRONZE), *[tube([[.6, .84, -.2], [.6+.03*math.sin(i*2), .98, -.2+.03*math.cos(i*2)]], .004, c, sides=6) for i, c in enumerate(("#7d1d2a r0.5", "#1f3f94 r0.5", PALEOAK, PALEOAK))]]
    return prop(q, merge=True)


def chair():
    return prop([hit(.42, .44, .4, 0, 0, 0), hit(.42, .5, .06, 0, .44, -.2)], models=[made_of("chair_oak")], seats=[{"at": [0, .5, .02], "size": [.5, .95, .5]}], merge=True)


def tea_table(): return scripted("tea", table(.8, .5, .74), merge=True)


def trunk():
    q = [s(.95, .42, .5, 0, .04, 0, "#3d4a3a r0.8", r=.015), b(.97, .05, .52, 0, .42, 0, "#33402f r0.8", r=.015), *[b(.05, .45, .53, x, .035, 0, LEATHER) for x in (-.3, .3)], b(.09, .1, .02, 0, .32, .255, BRASS), *[b(.9, .04, .05, 0, 0, z, OAK_LOOSE) for z in (-.18, .18)]]
    return scripted("radio", q, merge=True)


def chess_table(): return scripted("chess", [lathe([[0, 0], [.2, 0], [.21, .03], [.06, .08], [.04, .2], [.05, .5], [.12, .66], [0, .66]], 0, 0, 0, OAK_LOOSE, 18), s(.66, .04, .66, 0, .66, 0, OAK_LOOSE, r=.012), hit(.5, .66, .5, 0, 0, 0)], merge=True)


def shelf():
    q = [b(.03, 1.5, .26, x, 0, 0, OAK_LOOSE) for x in (-.55, .55)] + [b(1.1, .03, .26, 0, y, 0, OAK_LOOSE) for y in (.08, .5, .92, 1.34)] + [b(1.1, 1.5, .015, 0, 0, -.13, OAK_LOOSE), hit(1.13, 1.5, .28, 0, 0, 0)]
    q += standing(["Blue", "Brown", "Red", "Ochre", "Plum", "Sage", "Oxblood", "Blue", "Red", "Sage", "Ochre"], -.5, .95, .02) + [closed("Green", .24, .95, .0, 97), closed("Ochre", .24, .985, .0, 84)]
    q += standing(["Sage", "Ochre", "Plum", "Green", "Blue", "Red", "Sage", "Brown", "Plum", "Blue"], -.1, .53, .02) + standing(["Plum", "Red", "Blue", "Ochre", "Brown", "Sage", "Red"], -.5, .11, .02) + [closed("Brown", -.34, .53, .0, 92), closed("Red", -.34, .573, .0, 80)]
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


def cast_shelves():
    """The masons' plaster casts, on three steps, with the largest at the back."""
    q = []
    for i, (h, z) in enumerate(((.5, .55), (.86, .1), (1.22, -.35))):
        q += [s(4.2, .045, .46, 0, h-.045, z, OAK_LOOSE, r=.01), b(4.16, h-.05, .03, 0, 0, z+.19, PALEOAK), b(4.2, .06, .035, 0, h-.11, z+.205, OAK_LOOSE)]
    q += [b(.035, h, .46, x, 0, z, OAK_LOOSE) for x in (-2.08, 2.08) for h, z in ((.45, .55), (.81, .1), (1.17, -.35))]
    q += [scan("casts", "capital_tall", -1.65, 1.22, -.35, 0, 1.15), scan("casts", "madonna", -.8, 1.22, -.42, 0, .95), scan("casts", "head_john", .1, 1.22, -.42, 0, 1.15), scan("casts", "leaves", .95, 1.22, -.5, 0, 1.0, turn=[-8, 0, 0]), scan("casts", "capital_tall", 1.7, 1.22, -.35, 50, 1.0)]
    q += [scan("casts", "capital_rose", -1.72, .86, .1, 90), scan("casts", "capital_heart", -1.08, .86, .1, 90), scan("casts", "capital_knot", -.4, .86, .1, 0), scan("casts", "capital_rose", .32, .86, .1, 90, .9), scan("saints", "lion", 1.0, .86, .08, -10, .62), scan("casts", "capital_heart", 1.66, .86, .1, 90, .95)]
    q += [scan("casts", "putto", -1.35, .5, .56, 0, 1.0), scan("casts", "capital_knot", .75, .5, .56, 0, .8), scan("casts", "capital_rose", 1.6, .5, .56, 90, .75)]
    q += [b(.16, .05, .003, x, h-.09, z+.226, PAPER) for x, h, z in ((-1.65, 1.22, -.35), (-.8, 1.22, -.35), (.1, 1.22, -.35), (.95, 1.22, -.35), (1.7, 1.22, -.35), (-1.72, .86, .1), (-1.08, .86, .1), (-.4, .86, .1), (.32, .86, .1), (1.0, .86, .1), (1.66, .86, .1), (-1.35, .5, .55), (.75, .5, .55), (1.6, .5, .55))]
    return prop(q+[hit(4.2, .5, 1.36, 0, 0, .1), hit(4.2, .36, .9, 0, .5, -.12), hit(4.2, .9, .46, 0, .86, -.35)], merge=True)


def cast_figure(name, high, w=.6):
    q = [s(w, .1, w-.06, 0, 0, 0, OAK_LOOSE, r=.01), b(w-.08, high-.16, w-.14, 0, .1, 0, OAK_LOOSE), s(w, .06, w-.06, 0, high-.06, 0, OAK_LOOSE, r=.01)]
    return prop(q+[scan("casts", name, 0, high, 0), hit(w, 1.6, w-.06, 0, 0, 0)], merge=True)


def cast_cross():
    """The head of an old market cross, in plaster, on a bracket."""
    return prop([s(.8, .06, .4, 0, 0, .2, OAK_LOOSE, r=.01), *[prism([[0, 0], [.32, 0], [0, -.32]], .05, x, 0, 0, OAK_LOOSE, turn=[0, -90, 0]) for x in (-.28, .28)], scan("casts", "cross_head", 0, .06, .22), hit(.8, 1.0, .4, 0, 0, .2)], merge=True)


def copy_bench():
    """A capital being copied: the plaster on the left, the new stone on the right with its lower half still square."""
    q = table(1.5, .66, .62)
    q += [scan("casts", "capital_tall", -.36, .62, 0, 0, 1.1), s(.44, .22, .44, .36, .62, 0, CARVED_LOOSE, r=.01), scan("casts", "capital_tall", .36, .64, 0, 0, 1.08), *chips(1.7, 1.1, 46, 0, .5)]
    q += [tube([[-.05, .627, .2], [.0, .627, .02], [.05, .627, .2]], .005, STEEL_, sides=6), b(.03, .004, .26, .02, .622, -.12, STEEL_), b(.2, .004, .03, .105, .6225, -.235, STEEL_)]
    return prop(q+[hit(1.2, .5, .5, 0, .62, 0)], merge=True)


def blocks():
    """New stone on battens, sorted by size."""
    q = [b(.09, .08, .56, x, 0, 0, OLD) for x in (-.85, -.28, .28, .85)]
    for row, (n, w, h) in enumerate(((4, .48, .3), (4, .48, .24), (3, .48, .24))):
        y = .08+(0, .325, .59)[row]
        q += [s(w, h, .46, (i-(n-1)/2)*.51, y, .012*((i+row) % 3), CARVED_LOOSE, r=.01) for i in range(n)]
        if row < 2:
            q += [b(.05, .024, .46, x, y+h, 0, PLANK) for x in (-.85, -.3, .3, .85)]
    q += [b(.12, .07, .002, -.76+.51*i, .19, .249, PAPER) for i in range(4)]
    return prop(q+[hit(2.04, .9, .5, 0, 0, 0)], merge=True)


def store_shelf(kind):
    """Shelves for what comes out once a year. Boxes, with a card on each, and the larger things between them."""
    w, d = 1.7, .52
    q = [b(.045, 2.05, d, x, 0, 0, OAK_LOOSE) for x in (-w/2, w/2)] + [s(w, .035, d, 0, y, 0, OAK_LOOSE, r=.006) for y in (.14, .72, 1.3, 1.9)] + [b(w, 1.9, .015, 0, .12, -d/2+.01, PALEOAK), b(w+.1, .12, .03, 0, 1.94, d/2+.005, OAK_LOOSE), hit(w, 2.05, d, 0, 0, 0)]
    def box_(x, y, bw, bh, color, lid=True):
        made = [s(bw, bh, .4, x, y, .02, color, r=.006), b(.13, .07, .002, x, y+bh*.36, .222, PAPER), b(.09, .006, .001, x, y+bh*.36+.045, .2235, "#3a2c20 r0.95"), b(.07, .006, .001, x, y+bh*.36+.025, .2235, "#3a2c20 r0.95")]
        return made+([s(bw+.02, .035, .42, x, y+bh-.012, .02, color, r=.006)] if lid else [])
    GRAY, BUFF, WINE, NAVY = "#6b6f6a r0.9", "#a5906a r0.9", "#64202a r0.85", "#2b3a5e r0.85"
    if kind == "christmas":
        q += [*box_(-.52, .175, .5, .34, NAVY), *box_(.12, .175, .62, .28, BUFF), *box_(.62, .175, .3, .36, GRAY), *box_(-.4, .755, .7, .3, WINE), *box_(.4, .755, .7, .36, NAVY)]
        q += [scan("store", "candlestick", x, 1.335, .02, 8*i, 1.0) for i, x in enumerate((-.55, 0, .55))]
    elif kind == "easter":
        q += [*box_(-.45, .175, .62, .36, WINE), *box_(.34, .175, .8, .3, BUFF), *box_(-.5, .755, .5, .34, GRAY), *box_(.1, .755, .56, .3, WINE), *box_(.62, .755, .32, .38, BUFF)]
        q += [lathe([[0, 0], [.045, 0], [.045, .5], [.02, .505], [0, .505]], -.62+.13*i, 1.335, .02, WAX, 16) for i in range(4)] + [*box_(.2, 1.335, .5, .3, NAVY), *box_(.62, 1.335, .26, .36, WINE)]
    else:
        q += [*box_(-.4, .175, .74, .32, BUFF), *box_(.42, .175, .68, .32, GRAY), *box_(.45, .755, .62, .28, BUFF)]
        q += [tube([[-.8, y, z], [.8, y, z]], .05, c, sides=14) for y, z, c in ((1.385, -.1, "#4e2a62 r0.9"), (1.385, .02, "#7d1d2a r0.9"), (1.385, .14, "#c9bfa4 r0.9"), (1.47, -.04, "#2c5c46 r0.9"), (1.47, .08, "#4e2a62 r0.9"))]
        q += [lathe([[0, 0], [.13, 0], [.16, .02], [.05, .05], [.035, .2], [.05, .24], [.1, .27], [0, .27]], -.6+.3*i, .755, .02, BRASS, 18) for i in range(2)]
    return prop(q, merge=True)


def palm_donkey():
    """The figure for the Palm Sunday procession: Christ on the donkey, on its low cart."""
    q = [s(1.0, .09, 1.7, 0, .16, 0, OAK_LOOSE, r=.012), *[b(.07, .1, 1.5, x, .07, 0, OAK_LOOSE) for x in (-.36, .36)], *[tube([[x-.02, .13, z], [x+.02, .13, z]], .13, OAK_LOOSE, sides=20) for x in (-.46, .46) for z in (-.55, .55)], *[tube([[x-.026, .13, z], [x+.026, .13, z]], .03, IRON, sides=10) for x in (-.46, .46) for z in (-.55, .55)]]
    q += [tube([[0, .2, .8], [0, .16, 1.0], [0, .05, 1.35]], .022, OAK_LOOSE), tube([[-.16, .05, 1.35], [.16, .05, 1.35]], .02, OAK_LOOSE)]
    return prop(q+[hit(1.0, 1.7, 1.7, 0, 0, 0)], models=[model("cathedral_roof_palmesel", 0, .25, 0)], merge=True)


def figure(name, high, w=.5):
    q = [s(w, .08, w, 0, 0, 0, OAK_LOOSE, r=.01), b(w-.08, high-.12, w-.08, 0, .08, 0, OAK_LOOSE), s(w, .05, w, 0, high-.05, 0, OAK_LOOSE, r=.01)]
    return prop(q+[scan("store", name, 0, high, 0, 0, 1.15), hit(w, 1.6, w, 0, 0, 0)], merge=True)


def repair_bench():
    """Saint Nicholas, off his shelf for new paint, with the pots and brushes beside him."""
    q = table(1.7, .7, .78)
    q += [b(1.1, .012, .5, -.05, .78, 0, LINEN), s(.34, .06, .34, -.2, .79, -.03, OAK_LOOSE, r=.008), scan("store", "nicholas", -.2, .85, -.03, 12, .92)]
    for i, c in enumerate(("#8f1f26 r0.4", "#d8cdb0 r0.5", "#c79a45 r0.35 m0.7", "#33506b r0.4")):
        x = .3+.12*i
        q += [lathe([[0, 0], [.04, 0], [.042, .07], [.036, .072], [.036, .06], [0, .06]], x, .792, .12-.05*(i % 2), "#c9c3b4 r0.5", 14), lathe([[.036, 0], [0, .001]], x, .853, .12-.05*(i % 2), c, 14)]
    q += [lathe([[0, 0], [.05, 0], [.055, .1], [.05, .1], [.046, .01], [0, .01]], .62, .792, -.18, "#5e4a2e r0.6", 14), *[tube([[.62, .8, -.18], [.62+.05*math.sin(i*1.9), 1.03, -.18+.05*math.cos(i*1.9)]], .004, PALEOAK, sides=6) for i in range(5)]]
    q += [tube([[.25, .8, -.12], [.45, .8, -.2]], .004, PALEOAK, sides=6), hit(.4, .9, .4, -.2, .78, 0)]
    return prop(q, merge=True)


def tresor():
    return prop([scan("store", "chest", 0, 0, 0, 0, 1.25), hit(1.15, .6, .8, 0, 0, 0)], merge=True)


def float_stand():
    """The painted shrine that is carried in processions, on its stand with the carrying poles."""
    q = [b(.06, .72, .06, x, 0, z, OAK_LOOSE) for x in (-.4, .4) for z in (-.22, .22)] + [s(1.0, .05, .56, 0, .72, 0, OAK_LOOSE, r=.01), b(.8, .05, .04, 0, .3, .22, OAK_LOOSE), b(.8, .05, .04, 0, .3, -.22, OAK_LOOSE)] + [tube([[-1.0, .69, z], [1.0, .69, z]], .025, PALEOAK, sides=10) for z in (-.17, .17)]
    return prop(q+[scan("store", "float", 0, .77, 0, 0, 1.15), hit(1.0, 1.7, .5, 0, 0, 0)], merge=True)


def cross_stand():
    """Processional crosses and lanterns upright in a rack."""
    q = [s(1.7, .1, .36, 0, 0, 0, OAK_LOOSE, r=.01), *[b(.06, 1.0, .3, x, .1, 0, OAK_LOOSE) for x in (-.8, .8)], s(1.7, .05, .32, 0, 1.05, 0, OAK_LOOSE, r=.01), hit(1.7, 1.1, .34, 0, 0, 0)]
    for i in range(5):
        x, top, gold = -.6+.3*i, 2.25+.06*((i*2) % 3), GILT if i % 2 == 0 else BRASS
        q += [lathe([[0, 0], [.016, 0], [.015, top-.1], [0, top-.1]], x, .1, 0, OAK_LOOSE, 10), lathe([[0, 0], [.03, .015], [.036, .05], [.03, .085], [0, .1]], x, top-.04, 0, gold, 14)]
        if i in (0, 2, 4):
            y = top+.27
            q += [b(.028, .42, .014, x, y-.21, 0, gold), b(.3, .028, .0145, x, y+.02, 0, gold)]
            q += [lathe([[0, -.009], [.028, -.009], [.034, 0], [.028, .009], [0, .009]], x+a, y+.034+c, 0, gold, 12, turn=[90, 0, 0]) for a, c in ((-.16, 0), (.16, 0), (0, .185))] + [lathe([[0, -.008], [.05, -.008], [.056, 0], [.05, .008], [0, .008]], x, y+.034, 0, gold, 18, turn=[90, 0, 0])]
        else:
            q += [lathe([[0, .06], [.055, .06], [.06, .075], [.02, .08], [0, .08]], x, top, 0, gold, 6), *[b(.006, .2, .006, x+.05*math.cos(k*math.tau/6), top+.075, .05*math.sin(k*math.tau/6), gold) for k in range(6)], lathe([[.066, .275], [.05, .3], [.012, .36], [.012, .39], [0, .4]], x, top, 0, gold, 6), lathe([[0, 0], [.012, 0], [.012, .11], [0, .11]], x, top+.08, 0, WAX, 10), lathe([[.048, .08], [.048, .27]], x, top, 0, "#b9c4bd r0.1 a0.25", 6)]
    return prop(q, merge=True)


def stores():
    """Rolls of lead sheet on a cradle, for the roof."""
    q = [b(1.5, .08, .08, 0, 0, z, OLD) for z in (-.3, .3)] + [b(.08, .14, .8, x, .0, 0, OLD) for x in (-.72, .72)]
    for i, (y, z) in enumerate(((.22, -.27), (.22, .0), (.22, .27), (.455, -.135), (.455, .135))):
        q += [cyl(.26, 1.24, 0, y-.62, z, LEAD, turn=[0, 0, 90]), *[lathe([[r, -.622], [r+.012, -.622], [r+.012, .622], [r, .622]], 0, y, z, "#2f343b r0.6 m0.4", 18, turn=[0, 0, 90]) for r in (.03, .075)]]
    return prop(q+[hit(1.5, .6, .8, 0, 0, 0)], merge=True)


def hung_lantern(up):
    return scripted("lantern", [cyl(.012, up, 0, 0, 0, ROPEY), b(.06, .03, .06, 0, up-.03, 0, IRON)])


PROPS = {
    **{f"cathedral_roof_saint_{n}": saint(n) for n in ("peter", "paul", "bishop", "benedict")}, "cathedral_roof_cross": cross(),
    "cathedral_roof_guard_angel": guard("angel", .8, .52, .02), "cathedral_roof_guard_lion": guard("lion", .74, .6), "cathedral_roof_guard_lion_old": guard("lion_old", .4, .84),
    "cathedral_roof_banner": scripted("sheet"), "cathedral_roof_drawing": scripted("sheet"), "cathedral_roof_cross_stand": cross_stand(), "cathedral_roof_lead": stores(),
    "cathedral_roof_casts": cast_shelves(), "cathedral_roof_cast_lady": cast_figure("lady", .3, .72), "cathedral_roof_cast_david": cast_figure("david", .5), "cathedral_roof_cast_cross": cast_cross(), "cathedral_roof_copy_bench": copy_bench(), "cathedral_roof_blocks": blocks(),
    **{f"cathedral_roof_store_{n}": store_shelf(n) for n in ("christmas", "easter", "cloth")}, "cathedral_roof_palm_donkey": palm_donkey(), "cathedral_roof_figure_risen": figure("risen", .55), "cathedral_roof_figure_sorrows": figure("sorrows", .55),
    "cathedral_roof_repair": repair_bench(), "cathedral_roof_chest": tresor(), "cathedral_roof_float": float_stand(),
    "cathedral_roof_bench": bench(), "cathedral_roof_spout": spout(), "cathedral_roof_vane": vane(), "cathedral_roof_niche": scripted("niche", [], models=[cut("roof_niche")]),
    "cathedral_roof_telescope": scripted("telescope", [hit(.26, 1.3, .26, 0, 0, 0)]), "cathedral_roof_shoes": scripted("shoes"),
    "cathedral_roof_wind": scripted("wind"), "cathedral_roof_roll": prop([cyl(.05, 2.7, 0, -1.352, 0, LEAD, turn=[90, 0, 0])]), "cathedral_roof_gutter": prop([b(39.4, .035, .05, 0, 0, z, LEAD) for z in (-.09, .09)]+[b(39.4, .012, .14, 0, 0, 0, "#39414a r0.25 m0.4")]),
    "cathedral_roof_timbers": prop([], models=[cut("roof_roof")]), "cathedral_roof_timbers_transept": prop([], models=[cut("roof_roof_transept")]),
    "cathedral_roof_truss": prop([hit(.28, 3.2, .28, 0, 0, POST-LANE), hit(.28, 3.2, .28, 0, 0, 11.12-LANE)], models=[cut("roof_truss")]), "cathedral_roof_truss_transept": prop([hit(.28, 3.2, .28, 0, 0, z) for z in (-5.62, 5.62)], models=[cut("roof_truss_transept")]),
    "cathedral_roof_tie_bars": tie_bars(), "cathedral_roof_crane": crane(), "cathedral_roof_eye": eye(), "cathedral_roof_bosses": bosses(), "cathedral_roof_peg": scripted("peg"), "cathedral_roof_marks": scripted("marks"),
    "cathedral_roof_lantern": hung_lantern(.8), "cathedral_roof_lantern_long": hung_lantern(2.5),
    "cathedral_roof_trunk": trunk(), "cathedral_roof_chess": chess_table(), "cathedral_roof_stool": stool(), "cathedral_roof_shelf": shelf(), "cathedral_roof_tea": tea_table(), "cathedral_roof_horse": horse(), "cathedral_roof_chair": chair(),
    "cathedral_roof_rug": prop([b(2.6, .012, 1.8, 0, 0, 0, "#2b4a96 r0.95"), *[b(2.4-.0, .002, .05, 0, .012, z, "#c79a45 r0.95") for z in (-.78, .78)], *[b(.05, .002, 1.6, x, .012, 0, "#c79a45 r0.95") for x in (-1.18, 1.18)]], merge=True),
    "cathedral_roof_scaffold": scaffold(), "cathedral_roof_ladder": ladder(), "cathedral_roof_hoist": scripted("hoist"),
    "cathedral_roof_centering": centering(), "cathedral_roof_planks": planks(), "cathedral_roof_yard": yard(),
    "cathedral_roof_banker": banker(), "cathedral_roof_old_banker": old_banker(), "cathedral_roof_rack": rack(), "cathedral_roof_grindstone": grindstone(), "cathedral_roof_tracing": tracing(), "cathedral_roof_profiles": profiles(), "cathedral_roof_desk": desk(), "cathedral_roof_beam": lodge_beams(), "cathedral_roof_works": works(), "cathedral_roof_ribs": ribs(),
}


def roof_walk():
    """The south walk. The niche at x = -1.9 is its middle: saints stand on both sides of it, and figures on the parapet face them."""
    u = CLERESTORY
    a = [K("cross", "cross", -18.75, 13.2, 90, None, u)]
    for id, x, name in (("bishop", -9.5, "SAINT ULRICH"), ("peter", -5.7, "SAINT PETER"), ("paul", 1.9, "SAINT PAUL"), ("benedict", 5.7, "SAINT BENEDICT")):
        a += [K(f"saint_{id}", f"saint_{id}", x, 11.96, 0, None, u), carve(f"roof_name_{id}", x, 12.176, 0, .37, name, .042, u, spacing=.045 if len(name) < 13 else .036, depth=.003)]
    a += [K("angel_west", "guard_angel", -7.6, 14.87, 180, 1.2, u), K("angel_east", "guard_angel", 3.8, 14.87, 180, 1.2, u), K("lion_west", "guard_lion", -11.4, 14.87, 180, 1.2, u), K("lion_east", "guard_lion", 7.6, 14.87, 180, 1.2, u)]
    a += [K("lion_far_west", "guard_lion_old", -15.0, 14.87, 90, 1.2, u), K("lion_far_east", "guard_lion_old", 17.5, 14.87, 90, 1.2, u)]
    a += [K("bench_west", "bench", -7.6, 11.98, 0, None, u), K("bench_middle", "bench", 3.8, 11.98, 0, None, u), K("bench_east", "bench", 18.0, 11.98, 0, None, u)]
    a += [K("spout", "spout", -13.3, 11.66, 0, None, u), K("niche", "niche", -1.9, 11.67, 0, None, u), K("vane", "vane", 18.9, 13.9, 180, None, u), K("telescope", "telescope", 0.0, 14.25, 180, None, u), K("shoes", "shoes", -11.4, 13.35, 0, None, u)]
    a += [K("wind", "wind", 0, 13.2, 0, None, u, spots=[[-13, 2.4, .6], [0, 2.6, .6], [13, 2.4, .6]])]
    a += [K(f"roll_{i}", "roll", x, 13.2, 0, .004, u) for i, x in enumerate((-16.65, -5.7, -1.9, 1.9, 5.7, 19.0))] + [K("gutter", "gutter", 0, 14.68, 0, .002, u), K("yard_walk", "yard", -15.3, 12.05, 0, None, u)]
    a += [paper("roof_notice", 9.5, 11.69, 0, 1.55, "cathedral_roof/roof", u, standing=True)]
    return a


def attic():
    a = [K("timbers", "timbers", 0, LANE)] + [K(f"truss_{i}", "truss", x, LANE) for i, x in enumerate(TRUSSES)] + [K(f"tie_{i}", "tie_bars", x, MIDDLE) for i, x in enumerate(TRUSSES[2:8])]
    # Marks on the north faces of the posts, for whoever comes from the stairs.
    a += [K("marks", "marks", 0, POST, marks=[[n, .13, rn(x), 1.72, -.1255, 0, 180, 0] for n, x in zip(CUT, TRUSSES)])]
    a += [K("crane", "crane", *CRANE), K("eye", "eye", -3.8, MIDDLE), K("bosses", "bosses", -3.8, 4.62, 180), K("peg", "peg", 1.9, POST, 180)]
    a += [K(f"lantern_{i}", "lantern", x, 3.6, 0, 2.4) for i, x in enumerate((-9.5, 5.7, 15.3))] + [K("lantern_den", "lantern", -16.65, 8.2, 0, 2.4, real=True)]
    # Along the north wall: the banners between the stairs and the elevator, crosses and lead east of it.
    a += [K(f"banner_{i}", "banner", rn(-7.5+1.05*i), 1.62, 0, which=i) for i in range(5)] + [K("cross_stand", "cross_stand", 3.6, 1.62), K("lead", "lead", 5.9, 1.95), K("planks_north", "planks", 8.6, 1.95), K("planks_west", "planks", -18.9, 3.2, 90)]
    # The masons' corner, for their breaks.
    a += [K("rug", "rug", -17.6, 8.5), K("trunk", "trunk", -19.35, 6.2, 90, high=.47), K("den_tea", "tea", -19.4, 7.9, 90), K("shelf", "shelf", -19.62, 9.7, 90), K("chess", "chess", -17.6, 10.2, high=.7), K("stool_1", "stool", -17.6, 9.35), K("stool_2", "stool", -18.4, 10.3), K("stool_3", "stool", -18.55, 7.75), K("den_chair", "chair", -18.3, 6.5, 20)]
    a += [paper("roof_den_note", -19.3, 6.62, 75, .478, "cathedral_roof/den", ROOF), paper("roof_chess_card", -17.37, 10.43, 20, .705, "cathedral_roof/chess", ROOF), paper("roof_bosses_list", -1.9, 4.72, 180, 1.5, "cathedral_roof/bosses", ROOF, standing=True)]
    a += [paper("roof_eye_note", -4.5, 7.75, 20, .004, "cathedral_roof/eye", ROOF), paper("roof_wheel_card", 10.93, 6.87, 0, 1.18, "cathedral_roof/wheel", ROOF, standing=True)]
    a += [K("horse", "horse", 18.2, 9.4, 200), K("planks_east", "planks", 17.9, 6.6, 90), K("yard_east", "yard", 16.4, 10.5), K("wind_attic", "wind", 0, LANE, spots=[[-10, 3.8, 0], [10, 3.8, 0]], noise="loop_cathedral_roof_attic", loudness=-12.0, extent=[20.5, 4.0, 5.5])]
    return a


def transept_attic():
    """The store: what comes out for Christmas, Holy Week and Easter, with the Palm Sunday figure at the head of the room."""
    a = [K("timbers_transept", "timbers_transept", 14, -6.85, 90)] + [K(f"truss_transept_{i}", "truss_transept", 14, z, 90) for i, z in enumerate((-11.02, -7.04, -3.06))]
    a += [K("palm_donkey", "palm_donkey", 13.6, -13.1), K("banner_palm", "banner", 13.6, -14.75, which=5, pole=3.05, width=.95, height=1.9), K("figure_sorrows", "figure_sorrows", 12.2, -14.3), K("figure_risen", "figure_risen", 15.0, -14.3)]
    a += [K("store_christmas", "store_christmas", 8.36, -13.9, 90), K("store_easter", "store_easter", 8.36, -12.1, 90), K("store_cloth", "store_cloth", 19.6, -1.5, -90), K("chest", "chest", 10.6, -14.35), K("float", "float", 19.4, -9.3, -90), K("repair", "repair", 19.3, -5.0, -90), K("repair_stool", "stool", 18.5, -4.7)]
    a += [K("store_marks", "marks", 0, 0, marks=[["CHRISTMAS", .075, 8.6415, 1.965, -13.9, 0, 90, 0], ["HOLY WEEK AND EASTER", .06, 8.6415, 1.97, -12.1, 0, 90, 0], ["ALTAR CLOTHS", .075, 19.3185, 1.965, -1.5, 0, -90, 0]], paint="#dccfae r0.8")]
    a += [K("scaffold", "scaffold", 17.9, -13.65), K("ladder", "ladder", 17.2, -12.36), K("hoist", "hoist", 11.2, -7.04), K("works", "works", 9.0, -3.3, 90)]
    a += [K("centering", "centering", 19.41, -7.35, -90), K("yard_store", "yard", 17.6, -.4), K("lantern_store", "lantern", 12.0, -3.06, 0, 2.4), paper("roof_scaffold_tag", 17.9, -12.645, 0, 1.5, "cathedral_roof/scaffold", ROOF, standing=True), paper("roof_nicholas_note", 19.2, -4.45, -80, .785, "cathedral_roof/nicholas", ROOF), paper("roof_palm_card", 13.6, -12.24, 0, .24, "cathedral_roof/palm", ROOF)]
    return a


def lodge():
    """The masons' lodge: benches along the north light, the tracing floor and desk to the south, and the casts in the southeast."""
    a = [K(f"beam_{i}", "beam", x, -10) for i, x in enumerate((-6, -2, 2, 6))]
    a += [K("banker", "banker", -1.6, -14.2), K("old_banker", "old_banker", -3.6, -12.3), K("rack", "rack", 1.7, -14.83), K("grindstone", "grindstone", 3.9, -13.7), K("tracing", "tracing", -.7, -6.8, 180), K("profiles", "profiles", -7.88, -13.0, 90), K("blocks", "blocks", 6.5, -14.4), K("copy_bench", "copy_bench", 2.6, -11.7, 90)]
    a += [K("desk", "desk", -5.6, -5.55, 180), K("desk_chair", "chair", -5.6, -6.3, 0), K("lodge_shelf", "shelf", -7.72, -7.3, 90), K("lodge_yard", "yard", -7.0, -14.4), K("ribs", "ribs", 7.88, -12.3, -90)]
    a += [K("casts", "casts", 5.0, -5.62, 180), K("cast_lady", "cast_lady", 7.45, -7.3, -90), K("cast_david", "cast_david", 2.45, -5.45, 180), K("cast_cross", "cast_cross", 7.86, -10.75, -90, 1.5)]
    a += [K("drawing_rose", "drawing", -6.35, -5.12, 180, 1.35, picture="drawings", which=0, down=1, width=.7, height=.98, cloth=False, pole=0.0), K("drawing_arches", "drawing", 1.35, -5.12, 180, 1.35, picture="drawings", which=1, down=1, width=.7, height=.98, cloth=False, pole=0.0), K("drawing_pier", "drawing", -5.5, -5.12, 180, 1.35, picture="drawings", which=2, down=1, width=.7, height=.98, cloth=False, pole=0.0)]
    a += [K("lodge_lantern", "lantern_long", -2, -12.9, 0, 2.45, real=True), K("lodge_lantern_2", "lantern_long", 6, -7.2, 0, 2.45)]
    a += [paper("roof_osric_1", -5.25, -5.7, 170, .765, "cathedral_roof/osric_1", ROOF), paper("roof_osric_2", -6.22, -5.75, 200, .765, "cathedral_roof/osric_2", ROOF), paper("roof_osric_3", -.86, -14.03, 12, .626, "cathedral_roof/osric_3", ROOF), paper("roof_tracing_card", 1.42, -5.25, 180, 1.0, "cathedral_roof/tracing", ROOF, standing=True)]
    return a


def place():
    lights = [glow(f"roof_attic_{i}", x, 3.9, 2.6, 1.1, 8, storey=ROOF) for i, x in enumerate((-9.5, 5.7, 15.3))] + [glow("roof_den", -17.2, 8.0, 2.2, 1.2, 7, storey=ROOF), glow("roof_south_day", -7.6, 10.7, 2.0, .5, 7, DUSK, ROOF, rep=(4, 1, 7.6, 0)), glow("roof_banners", -5.4, 3.0, 2.6, .9, 6, storey=ROOF)]
    lights += [glow("roof_store", 12.4, -4.4, 2.6, 1.1, 8, storey=ROOF), glow("roof_store_day", 17.4, -12.0, 3.2, .8, 8, DUSK, ROOF), glow("roof_palm", 13.4, -11.2, 3.0, 1.3, 7, storey=ROOF), glow("roof_store_shelves", 10.2, -12.4, 2.7, .8, 6, storey=ROOF), glow("roof_repair", 18.2, -5.0, 2.4, .8, 6, storey=ROOF)]
    lights += [glow("roof_lodge_bench", -2, -12.4, 2.5, 1.4, 8, storey=ROOF), glow("roof_lodge_grind", 4.4, -12.0, 2.9, 1.0, 7, storey=ROOF), glow("roof_lodge_casts", 5.0, -7.4, 2.6, 1.4, 7, storey=ROOF), glow("roof_lodge_desk", -5.2, -7.0, 2.5, 1.0, 7, storey=ROOF), glow("roof_lodge_tracing", -.7, -7.6, 3.0, .9, 7, storey=ROOF)]
    lights += [glow("roof_pocket", -7.6, MIDDLE, -.05, .35, 4, storey=ROOF, rep=(4, 1, 5.7, 0))]
    return {"props": roof_walk()+attic()+transept_attic()+lodge(), "lights": lights}


view = lambda name, level, x, z, yaw, pitch=0, y=1.67, **k: {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
station = lambda name, level, x, z, node: view(name, level, x, z, 0, station=f"Generated/Props/{node}/Station", use=True)
VIEWS = [view("walk", 78, 8.6, 13.6, 80, 0), view("cross", 78, -14.8, 13.4, 88, 6), view("saints", 78, 0.3, 13.1, 66, 0), view("angel", 78, -6.5, 13.6, 139, -4), view("lion", 78, -10.4, 13.6, 142, -4), view("spout", 78, -12.0, 13.4, 40, -4), view("vane", 78, 16.9, 12.4, 235, 20), view("shoes", 78, -11.4, 14.4, 0, -48),
    view("attic", 79, 0, 2.3, 118, 6), view("banners", 79, -2.6, 4.0, 62, 0), view("crane", 79, 6.4, 9.9, 312, 6), view("bosses", 79, -3.9, 2.6, 176, -20), view("den", 79, -14.6, 6.6, 118, -10), view("store", 79, 14.4, .4, 2, 0), view("palm", 79, 14.9, -10.0, 22, -4), view("shelves", 79, 11.2, -11.4, 62, -8), view("repair", 79, 17.0, -4.2, 282, -10),
    view("lodge", 79, 7.2, -8.8, 72, -4), view("benches", 79, .4, -10.6, 24, -10), view("casts", 79, 3.9, -8.6, 206, -10), view("lodge_desk", 79, -3.4, -8.4, 142, -8), view("blocks", 79, 2.8, -10.2, 318, -8),
    station("carving", 79, -1.6, -13, "RoofBanker"), station("tracing", 79, -.7, -8, "RoofTracing"), station("wheel", 79, 12.4, 7.2, "RoofCrane"), station("peephole", 79, -3.8, 8.6, "RoofEye"), station("chess", 79, -17.6, 9.3, "RoofChess")]
