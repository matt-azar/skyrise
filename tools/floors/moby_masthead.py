"""The gallery and the sail loft on level 56, and everything there is to do up the Pequod's masts.

Scripts are game/props/moby/masthead_*.gd. The climb counts from the mainmast's foot on the deck, and so
do the corpusants and the ship's flags, so they move with nothing: if the mainmast moves, change
CLIMB here, MAST in masthead_corpusants.gd and SHIP_HEAD in masthead_flags.gd.
"""
from moby_kit import *

WALL, RAIL = 1.4, 3.55 # The gallery's wall and the edge
CLIMB = (0.6, 9.4) # The mainmast
FELT, GREEN = "#1c1a18 r0.95", "#3c5143 r0.75"


def bench(w=1.5, back=True):
    """A ship's settle: two worn planks on cut ends, a stretcher wedged through them, and a back of old boat's strakes."""
    end = [[-.17, 0], [-.09, 0], [-.05, .09], [.05, .09], [.09, 0], [.17, 0], [.155, .4], [-.155, .4]]
    q = [b(w, .04, .175, .004 * (i * 2 - 1), .4, .02 - .09 + .18 * i, "moby_wharf_loose", r=.008) for i in (0, 1)] + [hit(w, .44, .36, 0, 0, .02)]
    for x in (-w/2+.16, w/2-.16):
        q += [prism(end, .045, x, 0, .02, BEAM, turn=[0, 90, 0]), *[cyl(.018, .004, x, .439, .02 + z, IRON) for z in (-.12, -.06, .06, .12)]]
    q += [b(w-.18, .075, .028, 0, .2, .02, BEAM, r=.006), *[b(.02, .11, .045, sx * (w/2-.115), .18, .02, OAK) for sx in (-1, 1)]]
    if back:
        lean = dict(turn=[-9, 0, 0])
        q += [b(w - .02 * i, .115, .022, .006 * i, .56 + .128 * i, -.178 - .02 * i, "moby_siding_loose", r=.006, **lean) for i in range(3)]
        q += [b(.055, .6, .035, x, .38, -.2, BEAM, r=.006, **lean) for x in (-w/2+.2, w/2-.2)] + [b(w + .02, .03, .05, 0, .945, -.238, BEAM, r=.01, **lean)]
    n = 2 if w < 1.8 else 3
    return prop(q, seats=[{"at": [rn((i-(n-1)/2)*w/n), .44, .06], "size": [.6, .75, .5]} for i in range(n)])


def ring(r, y, x=0, z=0, rad=.012, mat=ROPE, turns=1):
    n = 14*turns
    return tube([[x+r*math.cos(i*math.tau/14), y+i/n*rad*1.7*turns, z+r*math.sin(i*math.tau/14)] for i in range(n+1)], rad, mat, sides=6)


def casks():
    """A cask on end with a coil on it, and one on its side with a wedge."""
    side = lambda r, h: [[0, 0], [r*.84, 0], [r*.93, h*.2], [r, h*.42], [r, h*.58], [r*.93, h*.8], [r*.84, h], [r*.79, h], [r*.79, h-.03], [0, h-.03]]
    hoops = lambda r, h: [([[r*k, 0], [r*k+.006, .002], [r*k+.006, .036], [r*k, .038]], h*y) for k, y in ((.88, .07), (.955, .22), (.955, .735), (.88, .885))]
    q = [lathe(side(.3, .82), -.3, 0, 0, "#6a4e38 r0.8", 20), *[lathe(p, -.3, y, 0, IRON, 20) for p, y in hoops(.3, .82)]]
    q += [ring(.17-.02*k, .8+.004*k, x=-.3, rad=.011, turns=3) for k in range(4)]
    q += [lathe(side(.24, .66), .3, .24, -.33, "#5f4531 r0.8", 20, turn=[90, 0, 0])]
    q[-1]["at"] = [.3, -.09, 0] # Turned about its middle.
    for p, y in hoops(.24, .66):
        o = lathe(p, .3, 0, 0, IRON, 20, turn=[90, 0, 0]); o["at"] = [.3, rn(.24-.019), rn(y+.019-.33)]; q.append(o)
    q += [b(.12, .06, .1, x, 0, .1, OAK, turn=[0, 0, t]) for x, t in ((.14, -20), (.46, 20))]
    return prop(q+[hit(.6, .82, .6, -.3, 0, 0), hit(.48, .48, .66, .3, 0, 0)], merge=True)


def lantern(out=.34):
    y = -.38 # From a bracket on the wall, by the bracket's foot.
    q = [b(.07, .3, .03, 0, -.15, .015, IRON), tube([[0, .1, .03], [0, .13, .2], [0, .1, out]], .012, IRON, sides=6), tube([[0, -.1, .03], [0, .0, .13], [0, .115, .22]], .009, IRON, sides=6),
         tube([[0, .1, out], [0, .02, out]], .006, IRON, sides=5)]
    q += [lathe([[0, 0], [.085, 0], [.085, .02], [.06, .035], [0, .035]], 0, y, out, IRON, 12), lathe([[0, 0], [.055, .02], [.062, .1], [.05, .19], [0, .2]], 0, y+.035, out, "#ffc27a g1.5", 12),
          lathe([[.075, 0], [.08, .02], [.035, .1], [.03, .13], [0, .14]], 0, y+.235, out, IRON, 12)]
    q += [b(.007, .22, .007, math.cos(a)*.07, y+.02, out+math.sin(a)*.07, IRON) for a in (math.pi/4, 3*math.pi/4, 5*math.pi/4, 7*math.pi/4)]
    return prop(q)


def bracket():
    """A beam over the gallery, for hanging blocks and lanterns from."""
    return prop([b(.16, .2, 2.5, 0, 4.72, 1.25, "moby_beam_loose"), b(.16, 1.0, .12, 0, 3.75, .06, "moby_beam_loose"),
                 b(.1, 1.3, .12, 0, 3.75, .62, "moby_beam_loose", turn=[45, 0, 0]), b(.18, .05, .02, 0, 4.66, 2.44, IRON)], merge=True)


def anchor():
    q = [b(.09, 1.9, .09, 0, .1, 0, IRON), b(1.1, .1, .1, 0, 1.75, 0, OAK, turn=[0, 90, 0]), ring(.1, 0, rad=.018, mat=IRON)]
    q[-1]["at"] = [0, 2.08, 0]; q[-1]["turn"] = [90, 0, 0]
    arm = [[-.62, .5, 0], [-.45, .2, 0], [-.2, .08, 0], [0, .05, 0], [.2, .08, 0], [.45, .2, 0], [.62, .5, 0]]
    q += [tube(arm, .05, IRON), *[prism([[-.13, 0], [.13, 0], [0, .24]], .03, x, .36, 0, IRON, turn=[0, 0, t]) for x, t in ((-.56, 32), (.56, -32))], hit(1.2, 1.6, .3, 0, 0, 0)]
    return prop(q)


def rods():
    """Lightning rods, "to be dropped over in time": points, links and a stand to keep them in."""
    q = [b(.9, .06, .3, 0, 0, .02, OAK), b(.9, .05, .05, 0, 1.25, -.05, OAK), *[b(.05, 1.3, .05, x, 0, -.05, OAK) for x in (-.42, .42)], hit(.9, 1.3, .3, 0, 0, .02)]
    for i in range(5):
        x, long = -.3+i*.15, 2.3+.22*(i*3 % 4)
        q += [cyl(.018, long, x, .06, .015, "#5d6163 r0.4 m0.8", turn=[-3, 0, 0]), lathe([[0, 0], [.014, 0], [.012, .05], [.001, .16], [0, .16]], x, long+.05, -.115-.012*(long-2.3)*4, "#a8743c r0.35 m0.9", 8, turn=[-3, 0, 0])]
    for i in range(16): # Links, hung in a swag from corner to corner.
        t = i/15*2-1
        q.append(tube([[.016*math.cos(k*math.tau/8), .03*math.sin(k*math.tau/8), 0] for k in range(9)], .005, IRON, x=t*.4, y=.86+.3*t*t, z=.06, sides=5) | {"turn": [0, 90*(i % 2), math.degrees(math.atan(1.4*t))+90]})
    return prop(q)


def bench_body():
    q = [s(1.75, .06, .42, 0, .37, 0, OAK), *[b(.07, .37, .34, x, 0, 0, OAK) for x in (-.72, .3, .8)], b(1.5, .06, .04, 0, .17, 0, OAK)]
    # The tool end: a tray with holes for fids, a ball of twine, beeswax and a shut knife.
    q += [b(.5, .03, .4, .6, .43, 0, PINE), *[b(.5, .05, .015, .6, .45, z, OAK) for z in (-.2, .2)], b(.015, .05, .4, .355, .45, 0, OAK), b(.015, .05, .4, .845, .45, 0, OAK)]
    q += [lathe([[0, 0], [.02, 0], [.014, .16], [.002, .24], [0, .24]], x, .46, -.13, m, 10) for x, m in ((.45, BONE), (.55, "#3b2a1c r0.6"), (.64, OAK))]
    q += [lathe([[0, 0], [.03, .004], [.045, .035], [.03, .066], [0, .07]], .76, .46, -.08, "#c9bd9c r0.95", 14), b(.07, .03, .05, .5, .46, .06, "#b98e3e r0.5", r=.01, turn=[0, 20, 0]), b(.12, .018, .024, .68, .46, .1, "#3b2a1c r0.6", r=.006, turn=[0, -25, 0])]
    # The trestle that the sail lies on. The top is TABLE in the script.
    q += [s(.92, .028, .47, -.3, .572, .505, PINE), *[b(.045, .6, .045, x, 0, z, OAK, turn=[t, 0, 0]) for x in (-.66, .06) for z, t in ((.4, 7), (.61, -7))], *[b(.05, .06, .42, x, .512, .505, OAK) for x in (-.66, .06)], b(.72, .05, .025, -.3, .2, .505, OAK)]
    # Sit here.
    q += [b(.5, .035, .36, -.3, .43, 0, "#6e2a22 r0.97", r=.015)]
    return prop(q, script="moby/masthead_bench", merge=True)


def knot_board():
    q = [b(1.86, 1.36, .03, 0, .94, .015, PINE), *[b(1.96, .06, .05, 0, y, .025, OAK) for y in (.89, 2.29)], *[b(.06, 1.46, .05, x, .89, .025, OAK) for x in (-.95, .95)], b(.2, .34, .025, 1.14, 1.47, .0125, PINE)]
    q += [b(.012, 1.3, .012, x, .97, .035, OAK) for x in (-.28, .28)] + [b(1.8, .012, .012, 0, 1.62-.006, .035, OAK)]
    return prop(q, script="moby/masthead_knots", merge=True)


def flag_locker():
    """Pigeonholes, one for each letter, with a corner of its flag showing."""
    q = [s(1.7, .06, .3, 0, 0, .15, OAK), b(1.7, .035, .32, 0, .84, .16, OAK), b(1.66, .8, .015, 0, .05, .01, OAK)]
    q += [b(.025 if i % 9 else .04, .8, .28, -.83+i*1.66/9, .05, .15, OAK) for i in range(10)] + [b(1.66, .02, .28, 0, .05+k*.265, .15, OAK) for k in range(1, 3)]
    tones = ["#8a2f27 r0.95", "#d9d2bf r0.95", "#2f4668 r0.95", "#b8923c r0.95"]
    for i in range(27):
        x, y = -.83+(i % 9+.5)*1.66/9, .06+(i//9)*.265
        q += [b(.12, .07+.02*(i % 3), .2, x, y+.02, .14, tones[i % 4], r=.025, turn=[0, 0, i*37 % 9-4]), b(.1, .045, .2, x+.01, y+.1, .15, tones[(i*3+1) % 4], r=.02, turn=[0, 0, i*23 % 11-5])]
    return prop(q, script="moby/masthead_flags", merge=True)


def vane_stand():
    q = [cyl(.03, 1.58, 0, .06, 0, IRON), b(.5, .05, .08, 0, 0, 0, OAK), b(.08, .05, .5, 0, .01, 0, OAK), lathe([[0, 0], [.05, 0], [.03, .06], [0, .07]], 0, .05, 0, IRON, 12), hit(.3, 1.4, .3, 0, 0, 0)]
    q += [b(.42, .012, .012, 0, 1.24, 0, IRON), b(.012, .012, .42, 0, 1.24, 0, IRON), sph(.06, .06, .06, 0, 1.36, 0, "#8f7440 r0.5 m0.7")]
    return prop(q, script="moby/masthead_vane", merge=True)


def kite():
    q = [prism([[0, -.62], [.42, .16], [0, .5], [-.42, .16]], .006, 0, 0, 0, "#b8ab8b r0.95"), prism([[0, -.62], [.42, .16], [0, .16]], .012, 0, 0, 0, RED), prism([[0, .16], [0, .5], [-.42, .16]], .012, 0, 0, 0, RED), b(.014, 1.12, .012, 0, -.62, -.01, PINE), b(.84, .014, .012, 0, .155, -.01, PINE)]
    q[0]["size"][1] = q[1]["size"][1] = .62
    tail = [[.05*math.sin(i*1.1), -.62-i*.14, .03*math.cos(i*.9)] for i in range(10)]
    q += [tube(tail, .004, ROPE, sides=5)] + [b(.13, .05, .008, *[tail[i][0], tail[i][1]-.02, tail[i][2]], [RED, "#c9bd9c r0.95"][i % 2], turn=[0, 0, i*41 % 50-25]) for i in range(2, 10, 2)]
    return prop(q, merge=True)


def hawk_feather():
    """Nailed up beside the hat: one long feather, barred, "archangelic shrieks" not included."""
    vane = [[-.002, 0], [.03, .05], [.036, .2], [.026, .32], [.004, .37], [-.014, .32], [-.018, .2], [-.014, .06]]
    q = [prism(vane, .003, 0, 0, .012, "#5c4531 r0.9")] + [b(.046, .012, .0045, .008, .08+i*.055, .012, "#2b2018 r0.9", turn=[0, 0, 24]) for i in range(5)]
    q += [tube([[0, -.07, .013], [.002, .1, .015], [.004, .36, .014]], .0022, BONE, sides=5), lathe([[0, 0], [.009, 0], [.006, .006], [0, .008]], 0, .0, .0, IRON, 8, turn=[90, 0, 0])]
    q[-1]["at"] = [0, .02, .018]
    return prop(q, merge=True)


def sawhorse_spar():
    """A topgallant yard, half scraped, on two trestles."""
    q = [cyl(.13, 3.3, 0, .72-1.65, 0, "#8d7350 r0.8", turn=[0, 0, 90]), hit(3.3, .82, .4, 0, 0, 0)]
    q[0]["at"][1] = .7-1.65+.07
    for x in (-1.1, 1.1):
        q += [b(.08, .07, .6, x, .63, 0, OAK), *[b(.06, .68, .05, x, 0, z*.24, OAK, turn=[z*12, 0, 0]) for z in (-1, 1)], b(.05, .05, .42, x, .24, 0, OAK)]
    q += [cyl(.142, .05, x, .7+.07-.025, 0, IRON, turn=[0, 0, 90]) for x in (-1.5, 1.5)]
    q += [b(.05+.03*(i % 3), .006, .03, -.7+i*.13, .002, .12*math.sin(i*2.1), "#c0a578 r0.9", turn=[0, i*67, 0]) for i in range(12)]
    return prop(q, merge=True)


PROPS = {
    "moby_masthead_rigging": prop(script="moby/masthead_climb"),
    "moby_masthead_corpusants": prop(script="moby/masthead_corpusants"),
    "moby_masthead_halyards": prop(script="moby/masthead_halyards"),
    "moby_masthead_flags": flag_locker(),
    "moby_masthead_hat": prop([b(.14, .3, .025, 0, -.1, .0125, OAK), cyl(.026, .12, 0, .1, .07, OAK, turn=[75, 0, 0])], script="moby/masthead_hat", merge=True),
    "moby_masthead_lean": prop(script="moby/masthead_lean"),
    "moby_masthead_tally": prop(script="moby/masthead_tally"),
    "moby_masthead_paper": prop(script="moby/masthead_paper"),
    "moby_masthead_feather": hawk_feather(),
    "moby_masthead_settle": bench(1.5), "moby_masthead_bracket": bracket(), "moby_masthead_lantern": lantern(), "moby_masthead_anchor": anchor(),
    "moby_masthead_barrels": casks(),
    "moby_masthead_crate": prop([hit(.9, .45, .55, 0, 0, 0)], [model("wooden_crate_02", 0, .01, 0)]),
    "moby_masthead_stool": prop([], [model("wooden_stool_01")], seats=[{"at": [0, .42, 0], "size": [.45, .6, .45]}]),
    "moby_masthead_coil": prop([ring(.24-.022*k, .012+.004*k, rad=.012, turns=3) for k in range(6)], merge=True),
    "moby_masthead_rods": rods(),
    "moby_masthead_bench": bench_body(),
    "moby_masthead_knots": knot_board(),
    "moby_masthead_berth": prop(script="moby/masthead_berth"),
    "moby_masthead_telescope": prop(script="moby/masthead_telescope"),
    "moby_masthead_nest": prop(script="moby/masthead_nest"),
    "moby_masthead_vane": vane_stand(),
    "moby_masthead_tackle": prop(script="moby/masthead_tackle"),
    "moby_masthead_stove": prop(script="moby/masthead_stove"),
    "moby_masthead_locker": prop(script="moby/masthead_locker"),
    "moby_masthead_bolts": prop(script="moby/masthead_bolts"),
    "moby_masthead_hung": prop(script="moby/masthead_hung"),
    "moby_masthead_kite": kite(), "moby_masthead_spar": sawhorse_spar(),
    "moby_masthead_tie": prop([b(11.8, .2, .18, 0, 0, 0, "moby_beam_loose"), b(.18, .72, .16, 0, .2, 0, "moby_beam_loose"), *[b(1.5, .14, .12, x, .15, 0, "moby_beam_loose", turn=[0, 0, t]) for x, t in ((-5.2, -40), (5.2, 40))]], merge=True),
}


def place():
    m = lambda id, kind, x, z, yaw=0, y=None, **k: P("masthead_"+id, "moby_masthead_"+kind, x, z, yaw, y, **k)
    doc = lambda id, text, x, z, yaw=0, y=1.5, **k: P("masthead_"+id, "document", x, z, yaw, y, text="moby_masthead/"+text, **k)
    up = {"standing": True, "fixed": True}
    gallery = [
        *[m(f"bench_{i}", "settle", x, 1.66) for i, x in enumerate((-16.1, -11.9, 5.6))],
        m("hat", "hat", 2.6, WALL, y=1.65), m("feather", "feather", 2.98, WALL, y=1.62), doc("hat_card", "hat", 2.6, WALL+.02, y=1.32, **up),
        m("halyards", "halyards", 3.4, 3.43), m("corpusants", "corpusants", -2.6, 3.42), m("tally", "tally", -2.9, WALL, y=1.55),
        doc("orders", "orders", -1.9, WALL+.02, **up), doc("tides", "tides", -5.4, WALL+.02, **up),
        m("print_stowing", "paper", -4.35, WALL, y=1.68, picture="stowing", height=.62), m("print_breeze", "paper", -6.75, WALL, y=1.68, picture="breeze", height=.62),
        m("print_bells", "paper", 4.3, WALL, y=1.72, picture="eight_bells", height=.56), m("print_master", "paper", 7.2, WALL, y=1.72, picture="three_master", height=.56),
        m("print_yard", "paper", -11.9, WALL, y=1.72, picture="shipyard", height=.56),
        m("flags", "flags", 15.6, WALL), m("flag_board", "paper", 17.7, WALL, y=1.6, picture="flag_board", height=.66, framed=False),
        *[m(f"lean_{i}", "lean", x, 3.55) for i, x in enumerate((-12, 6.4))],
        *[m(f"lantern_{i}", "lantern", x, WALL, y=2.45) for i, x in enumerate((-18.4, -13.2, -7.9, -3.6, 1.6, 6.4, 12.9, 18.8))],
        *[m(f"bracket_{i}", "bracket", x, WALL) for i, x in enumerate((-18.0, -14.6, -7.2, -2.0, 3.4, 8.6, 13.6))],
        m("barrels", "barrels", -19.1, 1.95, 90), m("anchor", "anchor", 19.35, 2.5, 90), m("coil_1", "coil", -18.0, 1.85), m("coil_2", "coil", 19.4, 1.75), m("crate", "crate", 13.2, 1.75),
    ]
    loft = [
        m("sail", "berth", 15.0, -8.6, hammock=False), m("bench", "bench", 15.2, -4.9, 180), m("knots", "knots", 13.35, 1.2, 180), m("hammock", "berth", 17.9, .15),
        m("stove", "stove", 19.4, -5.55, 270), m("stool", "stool", 18.3, -4.6, 30), m("green_locker", "locker", 19.62, -8.15, 270), m("bolts", "bolts", 8.43, -11.6, 90),
        m("telescope", "telescope", 12.7, -14.1), m("nest", "nest", 18.1, -13.1), m("vane", "vane", 15.3, -14.1), m("rods", "rods", 8.85, -14.62), m("tackle", "tackle", 13.9, -11.9),
        m("curtain", "hung", 12.0, -11.0, 90, way="curtain", width=2.6, length=3.75, up=4.3), m("slung", "hung", 16.6, -6.6, 90, way="slung", width=3.2, length=6.0, up=3.95),
        m("sail_plan", "paper", 8.1, -8.4, 90, y=1.65, picture="sail_plan", height=.85, framed=False), doc("canvas", "canvas", 8.12, -7.45, 90, standing=True),
        doc("nest_notice", "nest", 19.83, -10.75, 270, y=1.5, **up),
        *[m(f"tie_{i}", "tie", 14, z, y=4.35) for i, z in enumerate((-12.9, -9.3, -5.6, -1.9))],
        m("kite_1", "kite", 13.4, -3.4, 35, y=3.6), m("kite_2", "kite", 18.6, -9.9, -60, y=3.7),
        m("spar", "spar", 14.4, -1.9), m("barrels_2", "barrels", 11.5, -14.4), m("coil_3", "coil", 16.6, -11.0), m("coil_4", "coil", 12.4, -5.6), m("crate_2", "crate", 19.4, -9.75, 90), m("stool_2", "stool", 12.45, .2, 10),
    ]
    g = lambda id, x, z, y, e=.8, r=5.5, c=OIL: Lt("masthead_"+id, x, z, y, (.2, .2), e, r, c, panel=False)
    glow = [g(f"gallery_{i}", x, 1.95, 2.35, .6, 4.6) for i, x in enumerate((-18.4, -13.2, -7.9, -3.6, 1.6, 6.4, 12.9, 18.8))]
    glow += [g("loft_1", 13.4, -.7, 3.0, .9, 6), g("loft_2", 15.0, -4.6, 3.1, 1.0, 6.5), g("loft_3", 10.2, -11.4, 3.2, .9, 6.5), g("loft_5", 13.4, -9.6, 3.3, .6, 5.5), g("loft_4", 17.4, -11.6, 3.2, .7, 6), g("loft_dusk", 14.0, -14.0, 2.6, .3, 6, DUSK), g("loft_dusk_east", 19.2, -8.6, 2.4, .25, 5.5, DUSK)]
    return {"props": on(WHARF, P("masthead_rigging", "moby_masthead_rigging", *CLIMB)) + on(ALOFT, *gallery, *loft), "lights": on(ALOFT, *glow)}


def V(name, x, z, yaw, pitch=0, y=1.67, level=56, **k): return {"name": name, "level": level, "at": [x, y, z], "yaw": yaw, "pitch": pitch, **k}
def use(name, node, path="Station", **k): return {"name": name, "level": 56, "at": [0, 1.67, 2.4], "yaw": 180, "pitch": 0, "station": f"Generated/Props/Masthead{node}/{path}", "use": True, **k}


VIEWS = [
    V("gallery", -9.5, 2.6, 262, -4), V("gallery_east", 8.5, 2.7, 270, -4), V("wall_west", -4.2, 3.2, 0), V("wall_east", 4.4, 3.2, 0), V("wall_far", 15.8, 3.3, 0), V("wall_inn", -14, 3.3, 0),
    V("loft", 11.2, .6, 330, -4), V("loft_north", 19.2, -1.2, 40, -4), V("loft_south", 12.6, -13.6, 205, -6), V("loft_east", 11.0, -8.0, 272, -8), V("nest", 15.8, -11.4, 318, 0), V("bolts", 10.9, -9.4, 60, -6),
    V("rods", 10.6, -12.2, 36, -12), V("nest_near", 16.7, -11.7, 315, 8), V("bench_near", 13.6, -2.9, 322, -22), V("bench_side", 17.2, -4.2, 62, -20), V("stove", 17.5, -4.2, 306, -14), V("hats", 2.9, 2.6, 10, 0), V("hammock", 16.6, -2.0, 205, -8), V("board", 13.35, -.7, 180, -2),
    V("deck", -1.0, 11.6, 25, 22, 1.67, 55), V("plank", .6, 3.0, 180, -2), V("top", .6, 8.7, 200, 10, 2.05), V("sails", -14, 3.0, 230, 12),
    use("bench", "Bench"), use("knots", "Knots"), use("flags", "Flags"), use("halyards", "Halyards"), use("links", "Corpusants"), use("nest_in", "Nest", "Perch"), use("hammock_in", "Hammock", "Sling/Berth"), use("lean", "Lean1", "Perch"),
    use("glass", "Telescope"), # Last, because its eyepiece stays on the screen.
]
