"""The cellar the elevator opens onto, and the two passages north: vaults, coffins waiting for the wagon, a niche to finish."""
import math

from floor_kit import *
from made_things import stored
from haunted.lab import BRASS, IRON, LAB, PAPER, WARM, WOOD, leg, legs, shelf, table

BRICK, STONE, BOARDS = "haunted_brick", "stone_dark", "haunted_boards"


def ellipse(w, spring, crown, n=16):
    return [[w * math.cos(math.pi * i / n), spring + (crown - spring) * math.sin(math.pi * i / n)] for i in range(n + 1)]


def vault(w, spring, crown, top, long):
    """What fills the space between a round vault and a flat ceiling, along z."""
    curve = ellipse(w, spring, crown)
    return [prism([[-w, top], [-w, spring]] + curve[::-1][1:-1] + [[w, spring], [w, top]], long, 0, 0, 0, BRICK)]


def rib(w, spring, crown, top, deep, drop):
    """An arch that stands out from the vault, on two brick piers with stone caps."""
    inner = w - drop
    curve = ellipse(inner, spring, crown - drop * .6)
    p = [prism([[-w, top], [-w, spring]] + curve[::-1] + [[w, spring], [w, top]], deep, 0, 0, 0, BRICK)]
    for x in (-1, 1):
        at = x * (w - drop / 2)
        p += [s(drop, spring - .1, deep, at, 0, 0, BRICK), b(drop + .08, .1, deep + .08, at - x * .02, spring - .1, 0, STONE, .015), b(drop + .1, .16, deep + .1, at - x * .02, 0, 0, STONE, .015)]
    return p


def coffin(y, half=.33, long=.95, high=.32, x=0, yaw=0, mat=WOOD, lid=True, lined=False):
    """A closed or open coffin lying along x, shoulders toward -x."""
    line = [[-half * .55, 0], [half * .55, 0], [half, long * 1.42], [half * .62, long * 2], [-half * .62, long * 2], [-half, long * 1.42]]
    flat = lambda pts, h, at, m: prism(pts, h, x, at - long + h / 2, 0, m, turn=[90, 0, 90])
    grow = lambda k: [[a * k, long + (c - long) * (1 + (k - 1) * .4)] for a, c in line]
    p = []
    if lid:
        p += [flat(line, high, y, mat), flat(grow(1.08), .022, y + high, mat), flat(grow(.8), .03, y + high + .022, mat)]
    else:
        p += [flat(line, .04, y, mat)]
        pts = [[long - c, a] for a, c in line] # After the turn: x runs against the length.
        for (ax, az), (bx, bz) in zip(pts, pts[1:] + pts[:1]):
            run = math.hypot(bx - ax, bz - az)
            turn = -math.degrees(math.atan2(bz - az, bx - ax))
            p.append(b(run + .02, high, .024, x + (ax + bx) / 2, y, (az + bz) / 2, mat, turn=[0, turn, 0]))
            p.append(b(run - .02, high - .06, .008, x + (ax + bx) / 2 * .96, y + .045, (az + bz) / 2 * .93, "#d8ccb8 r0.95", turn=[0, turn, 0]))
    for k in (-.45, .1, .6): # Handles along the front.
        z = half * .86 if k < 0 else half * (.93 - .28 * k)
        p.append(tube([[k * long - .06, .0, .0], [k * long - .06, -.02, .03], [k * long + .06, -.02, .03], [k * long + .06, 0, 0]], .007, BRASS, x, y + high * .55, z, sides=6))
    return p


def coffins():
    p = []
    for x in (-.7, 0, .7):
        p.append(b(.09, .09, .62, x, 0, 0, BOARDS))
    p += coffin(.09, .34, .97, .34)
    p += [b(.06, .03, .5, x, .485, 0, BOARDS) for x in (-.6, .5)]
    p += coffin(.505, .3, .9, .3, x=.04, mat="#5a4028 r0.6")
    p += [b(.06, .03, .5, x, .85, 0, BOARDS) for x in (-.6, .5)]
    p += coffin(.87, .33, .95, .22, lid=False)
    p += [hit(1.95, 1.09, .7, 0, 0, 0)]
    for x, y, t in ((-.35, .3, "a"), (.4, .68, "b")):
        p += [b(.12, .07, .002, x, y, .36 if t == "a" else .33, PAPER, turn=[0, 0, 5 if t == "a" else -7])]
    return p


def settle():
    """A bench with a high back."""
    p = [b(1.5, .04, .42, 0, .43, .02, WOOD, .01), b(1.5, .72, .03, 0, .46, -.18, WOOD, .008), b(1.56, .06, .06, 0, 1.17, -.18, WOOD, .015), b(1.44, .3, .02, 0, .1, .18, WOOD)]
    for x in (-.75, .75):
        p += [b(.045, .66, .42, x, 0, .02, WOOD, .01), b(.06, .035, .46, x, .66, .03, WOOD, .012), b(.045, .56, .08, x, .64, -.16, WOOD, .01)]
    p += [b(.42, .56, .012, x, .54, -.162, "#3a2414 r0.45", .004) for x in (-.48, 0, .48)]
    return p + [hit(1.56, .47, .44, 0, 0, 0), hit(1.56, 1.2, .08, 0, 0, -.18)]


def rack():
    """What the lanterns hang on. The origin is on the wall."""
    p = [b(1.6, .12, .03, 0, .0, .015, WOOD, .008)]
    for i in range(5):
        p.append(tube([[(i - 2) * .3, .06, .02], [(i - 2) * .3, .05, .1], [(i - 2) * .3, .0, .135], [(i - 2) * .3, .03, .16]], .007, IRON))
    return p


def bench():
    y = .88
    p = [s(2.1, .07, .7, 0, y - .07, 0, BOARDS, .008), b(2.0, .14, .03, 0, y - .21, .3, WOOD), b(1.9, .03, .56, 0, .2, 0, BOARDS)]
    p += [b(.09, y - .07, .09, x, 0, z, WOOD, .008) for x in (-.95, .95) for z in (-.28, .28)] + [hit(2.1, .8, .66, 0, 0, 0)]
    # A coffin lid being nailed, and a board being planed.
    line = [[-.2, 0], [.2, 0], [.3, .7], [.2, 1.0], [-.2, 1.0], [-.3, .7]]
    p += [prism(line, .03, -.28, y - .485, .02, WOOD, turn=[90, 0, 90]), prism([[a * .82, .5 + (c - .5) * .92] for a, c in line], .028, -.28, y - .456, .02, "#4a2c18 r0.45", turn=[90, 0, 90])]
    p += [b(.78, .035, .2, .56, y, 0, "#c89a60 r0.85", .004), b(.03, .05, .22, .96, y, 0, WOOD)]
    p += [b(.1, .1, .1, .94, y - .15, .37, IRON, .01), b(.2, .13, .035, .94, y - .11, .42, IRON, .01), tube([[.94, y - .1, .3], [.94, y - .1, .38]], .014, IRON)]
    # Tools on the wall behind, and tins of nails.
    p += [b(1.9, .6, .02, 0, 1.15, -.33, BOARDS), b(1.9, .04, .05, 0, 1.72, -.32, WOOD, .008)]
    for i in range(4):
        x = -.8 + i * .13
        p += [lathe([[0, 0], [.013, .005], [.015, .06], [.01, .1], [0, .1]], x, 1.52, -.3, WOOD, sides=10), b(.014 + .006 * i, .2, .004, x, 1.33, -.3, "#8a8c8e r0.3 m1")]
    p += [prism([[0, 0], [.42, .05], [.42, .09], [0, .15]], .003, -.2, 1.42, -.305, "#9a9c9e r0.35 m1"), b(.1, .14, .025, -.24, 1.42, -.3, WOOD, .01)]
    p += [tube([[.45, 1.62, 0], [.45, 1.36, 0], [.72, 1.36, 0]], .01, "#9a9c9e r0.35 m1", 0, 0, -.3, sides=4), tube([[.62, 1.68, 0], [.58, 1.5, 0], [.66, 1.5, 0], [.62, 1.68, 0]], .006, IRON, .25, 0, -.3, sides=5)]
    for x, c in ((.72, "#5a6a4a r0.5 m0.4"), (.82, "#6a4a3a r0.5 m0.4"), (.9, "#4a4a5a r0.5 m0.4")):
        p.append(lathe([[0, 0], [.036, 0], [.036, .07], [.038, .075], [.032, .07], [0, .06]], x, y, -.24, c, sides=14))
    p += [b(.6, .22, .3, -.4, .23, 0, "#5a4028 r0.8", .01), b(.3, .16, .3, .3, .23, 0, "#6a5436 r0.8", .01)]
    return p


def niche():
    """The brick frame round a niche. Its origin is on the wall; brick_wall.gd lays the rest."""
    p = [s(.18, 2.0, .42, x, 0, .21, BRICK) for x in (-.58, .58)] + [b(1.34, .5, .42, 0, 1.99, .21, BRICK), b(1.44, .08, .5, 0, 2.47, .23, STONE, .015), b(1.0, 2.0, .02, 0, 0, .01, "#060505 r1"), hit(1.0, 2.0, .3, 0, 0, .2)]
    arch_ = ellipse(.49, 1.78, 1.99, 10)
    p.append(prism([[-.49, 2.0], [-.49, 1.78]] + arch_[::-1][1:-1] + [[.49, 1.78], [.49, 2.0]], .41, 0, 0, .21, BRICK))
    # Inside, if anybody holds a light to it: a chain, a stool and a jester's cap.
    p += [tube([[-.25, 1.35, .05], [-.24, 1.1, .08], [-.22, .9, .06]], .007, IRON, sides=5), b(.2, .3, .14, .15, 0, .12, "#3a2c20 r0.9")]
    p += [lathe([[0, 0], [.09, .0], [.08, .06], [.03, .14], [0, .15]], .15, .3, .13, "#8a2430 r0.95", sides=8), sph(.03, .03, .03, .15, .44, .13, "#c8a050 r0.3 m1", sides=8), sph(.03, .03, .03, .06, .31, .16, "#c8a050 r0.3 m1", sides=8)]
    p += [lathe([[0, 0], [.16, 0], [.18, .16], [.175, .165], [.15, .05], [0, .05]], .3, 0, .72, "#6a6a66 r0.7 m0.3"), lathe([[.16, .09], [0, .1]], .3, .02, .72, "#a8a498 r1")]
    return p


def door():
    """The rat's front door, in the skirting."""
    return [prism([[-.075, 0], [.075, 0], [.075, .1], [.05, .145], [0, .165], [-.05, .145], [-.075, .1]], .012, 0, 0, .002, STONE), b(.12, .012, .05, 0, 0, .03, STONE, .004)]


def barrels(more=()):
    return prop([hit(.7, .87, .7, 0, 0, 0)], models=[model("wine_barrel_01")])


def stone_blank():
    p = [prism([[-.32, 0], [.32, 0], [.32, .75]] + [[.32 * math.cos(math.pi * i / 12), .75 + .22 * math.sin(math.pi * i / 12)] for i in range(1, 12)] + [[-.32, .75]], .14, 0, .1, 0, "#8a8880 r0.9"), s(.8, .1, .3, 0, 0, 0, "#7a786e r0.95", .012), hit(.64, 1.0, .14, 0, .1, 0)]
    p += [b(.52, .02, .006, 0, .82, .072, "#6a685e r0.95"), sph(.16, .06, .02, 0, .87, .07, "#9a988e r0.9"), prism([[0, 0], [.06, .035], [.075, .012], [.045, -.014]], .012, .012, .9, .075, "#9a988e r0.9"), prism([[0, 0], [-.06, .035], [-.075, .012], [-.045, -.014]], .012, -.012, .9, .075, "#9a988e r0.9")]
    p += [b(.03, .16, .03, .47, .0, .16, "#7a7c80 r0.4 m1", .004, turn=[0, 0, 78]), lathe([[0, 0], [.03, 0], [.034, .06], [.012, .07], [.011, .2], [0, .2]], .42, .0, .3, WOOD, sides=12, turn=[0, 0, 84])]
    return p


def stone(kind):
    c = ("#7e7c76 r0.92", "#8c877c r0.92", "#6e7070 r0.92")[kind]
    if kind == 0:
        line = [[-.3, 0], [.3, 0], [.3, .8], [0, 1.0], [-.3, .8]]
    elif kind == 1:
        line = [[-.26, 0], [.26, 0], [.26, .7], [.18, .76], [.12, .9], [-.12, .9], [-.18, .76], [-.26, .7]]
    else:
        line = [[-.34, 0], [.34, 0], [.34, .62]] + [[.34 * math.cos(math.pi * i / 10), .62 + .3 * math.sin(math.pi * i / 10)] for i in range(1, 10)] + [[-.34, .62]]
    wide, high = max(x for x, _ in line), max(y for _, y in line)

    def inner(by, z, mat, r):
        ring = [[x * (1 - by / wide), by + y * (1 - 2 * by / high), z] for x, y in line]
        return tube(ring + [ring[0]], r, mat, sides=5)

    # A moulded edge, a fine line cut inside it, and a rough foot.
    parts = [prism(line, .1, 0, 0, 0, c), inner(.012, .05, c, .014), inner(.05, .05, "#5a584e r0.95", .004), hit(.6, .9, .14, 0, 0, 0)]
    parts += [b(wide * 2 + .08, .09, .17, 0, 0, 0, "#6a665c r0.98", .02)]
    parts += [sph(.05, .03, .04, x * wide, .09, .065, "#4c5a3a r1", sides=7) for x in (-.85, -.6, .7)]
    return parts


def dumbwaiter():
    p = [b(.1, 1.7, .2, x, .72, .08, WOOD, .01) for x in (-.37, .37)] + [b(.92, .12, .24, 0, 2.38, .09, WOOD, .014), b(.92, .07, .28, 0, .73, .1, WOOD, .014), b(.66, 1.6, .02, 0, .78, .0, "#0c0a08 r1"), b(.64, .82, .03, 0, 1.52, .1, WOOD)]
    p += [b(.02, .74, .14, x, .8, .08, "#2a1a10 r0.7") for x in (-.32, .32)] + [b(.5, .06, .012, 0, 2.25, .185, BRASS, .003)]
    p += [tube([[.45, 1.5, .1], [.45, 1.56, .09], [.4, 1.62, .06]], .006, BRASS), tube([[.45, 1.46, .12], [.45, 1.0, .12]], .006, "#8a7450 r0.95"), lathe([[0, 0], [.02, .01], [.024, .05], [.01, .07], [0, .07]], .45, .94, .12, "haunted_velvet_plum", sides=10)]
    return p + [hit(.9, .8, .24, 0, 0, .09), b(.86, .72, .2, 0, 0, .09, WOOD, .008)] + [b(.36, .5, .012, x, .12, .192, "#3a2414 r0.45", .004) for x in (-.2, .2)]


def sign():
    """A painted board with three hands on it."""
    p = [b(1.15, .74, .025, 0, 0, .012, "#1a1210 r0.5", .008), b(1.09, .68, .004, 0, .03, .0262, "#d8c89a r0.8", .002), b(1.05, .64, .004, 0, .05, .0268, "#1a1210 r0.6", .002)]
    for y, way in ((.5, -1), (.29, 1)):
        x = way * .44
        p += [b(.09, .035, .006, x, y, .032, "#d8c89a r0.8", .003), b(.06, .012, .006, x + way * .06, y + .022, .032, "#d8c89a r0.8", .003)] + [b(.04, .01, .008, x - way * .01 + way * k * .002, y - .006 - k * .001 + k * .011, .034, "#b8a87a r0.8", .003) for k in range(3)]
    return p


def desk():
    """A tall desk to stand at, for the delivery ledger."""
    p = legs(.72, .5, .98, r=.032, inset=.05) + [b(.72, .14, .5, 0, .92, 0, WOOD, .01), b(.76, .025, .54, 0, 1.055, 0, WOOD, .008, turn=[12, 0, 0]), b(.74, .03, .02, 0, 1.0, .275, WOOD, .006), b(.76, .03, .12, 0, 1.115, -.21, WOOD, .008), hit(.72, 1.1, .5, 0, 0, 0), b(.6, .025, .36, 0, .3, 0, WOOD, .006)]
    p += [lathe([[0, 0], [.028, 0], [.032, .01], [.026, .035], [.012, .04], [.014, .05], [0, .045]], .28, 1.145, -.21, "#1c2430 r0.1", sides=14), tube([[.28, 1.18, -.21], [.31, 1.27, -.2], [.35, 1.36, -.21]], .004, "#e8e4d8 r0.9", sides=5)]
    return p


def crate(w, h, d, x, z, y=0, yaw=0):
    return stored("crate_pine", w + .02, h, d + .02, x, y, z, yaw) + [hit(w, h, d, x, y, z)]


def crates():
    return crate(.7, .46, .5, 0, 0) + crate(.5, .36, .4, -.1, 0, .46, 9) + crate(.44, .34, .42, .62, .04) + [b(.2, .06, .003, 0, .2, .264, "#a04030 r0.9"), tube([[.5, .36, .1], [.6, .38, .0], [.7, .36, .1], [.6, .37, .18], [.5, .36, .1]], .012, "#a08a5c r1")]


def shovels():
    p = [b(.8, .08, .03, 0, 1.3, .015, WOOD, .008)]
    for i, x in enumerate((-.24, .02, .26)):
        blade = stored("basement_spade", .21, .3, .02, x, 0, .105, kit="basement_spade")
        p += [tube([[x, .28, .1], [x, 1.42, .05]], .014, "#8a6a40 r0.85"), *blade]
        p.append(tube([[x - .05, 1.46, .05], [x + .05, 1.46, .05]], .013, "#8a6a40 r0.85") if i != 1 else sph(.03, .03, .03, x, 1.42, .05, "#8a6a40 r0.85", sides=8))
    return p


PROPS = {
    "haunted_lab_cellar_vault": prop(vault(3.1, 2.25, 2.9, 2.99, 9.72), merge=True),
    "haunted_lab_cellar_cross": prop(vault(2.2, 2.25, 2.9, 2.99, 6.05), merge=True),
    "haunted_lab_cellar_rib": prop(rib(3.02, 2.05, 2.86, 2.99, .42, .3), merge=True),
    "haunted_lab_cellar_passage": prop(vault(1.92, 2.0, 2.7, 2.79, 6.2), merge=True),
    "haunted_lab_cellar_passage_rib": prop(rib(1.92, 1.85, 2.66, 2.79, .36, .22), merge=True),
    "haunted_lab_cellar_coffins": prop(coffins(), script=LAB + "coffins", merge=True),
    "haunted_lab_cellar_settle": prop(settle(), merge=True, seats=[{"at": [-.38, .49, .04], "size": [.7, .7, .44]}, {"at": [.38, .49, .04], "size": [.7, .7, .44]}]),
    "haunted_lab_cellar_lanterns": prop(rack(), script=LAB + "lanterns", merge=True),
    "haunted_lab_cellar_bench": prop(bench(), script=LAB + "workbench", merge=True),
    "haunted_lab_cellar_niche": prop(niche(), script=LAB + "brick_wall", merge=True),
    "haunted_lab_cellar_rat": prop(door(), script=LAB + "rat", merge=True),
    "haunted_lab_cellar_barrel": barrels(),
    "haunted_lab_cellar_blank": prop(stone_blank(), script=LAB + "engraving", merge=True),
    **{f"haunted_lab_cellar_stone_{i + 1}": prop(stone(i), merge=True) for i in range(3)},
    "haunted_lab_cellar_dumbwaiter": prop(dumbwaiter(), script=LAB + "dumbwaiter", merge=True),
    "haunted_lab_cellar_sign": prop(sign(), merge=True),
    "haunted_lab_cellar_desk": prop(desk(), merge=True),
    "haunted_lab_cellar_crates": prop(crates(), merge=True),
    "haunted_lab_cellar_urns": prop(shelf(1.8, (-.028,)), script=LAB + "urns", merge=True),
    "haunted_lab_cellar_shovels": prop(shovels(), merge=True),
}

SIGN = dict(color="d8c89a", face="deco")
CARVED = dict(color="33312c", face="serif_bold")
PLACED = [
    P("lab_cellar_vault_west", "haunted_lab_cellar_vault", -7.08, 4.4, 90),
    P("lab_cellar_vault_east", "haunted_lab_cellar_vault", 7.08, 4.4, 90),
    P("lab_cellar_cross", "haunted_lab_cellar_cross", 0, 4.4, 0),
    *[P(f"lab_cellar_rib_{i + 1}", "haunted_lab_cellar_rib", x, 4.4, 90) for i, x in enumerate((-7.8, -5.1, -2.2, 2.2, 5.1, 7.8))],
    P("lab_cellar_passage_west", "haunted_lab_cellar_passage", -10, -1.85, 0),
    P("lab_cellar_passage_east", "haunted_lab_cellar_passage", 10, -1.85, 0),
    *[P(f"lab_cellar_passage_rib_{i + 1}", "haunted_lab_cellar_passage_rib", x, z) for i, (x, z) in enumerate(((-10, .95), (-10, -4.7), (10, .95), (10, -4.7)))],
    # By the elevator.
    P("lab_cellar_sign", "haunted_lab_cellar_sign", 1.35, 1.38, 0, y=1.45),
    P("lab_cellar_sign_west", "haunted_lab_words", 1.42, 1.412, 0, y=2.015, text="LABORATORY|COLD ROOM", height=.07, **SIGN),
    P("lab_cellar_sign_east", "haunted_lab_words", 1.28, 1.412, 0, y=1.795, text="WINE   FURNACE", height=.07, **SIGN),
    P("lab_cellar_sign_crypt", "haunted_lab_words", 1.35, 1.412, 0, y=1.6, text="CRYPT", height=.07, **SIGN),
    # North wall, west of the elevator.
    P("lab_cellar_coffins", "haunted_lab_cellar_coffins", -3.65, 1.79),
    P("lab_cellar_settle", "haunted_lab_cellar_settle", -6.45, 1.64),
    P("lab_cellar_lanterns", "haunted_lab_cellar_lanterns", -6.45, 1.38, 0, y=1.95),
    # And east of it.
    P("lab_cellar_bench", "haunted_lab_cellar_bench", 3.65, 1.76),
    P("lab_cellar_bench_note", "document", 4.35, 1.62, -15, y=.885, text="haunted_lab/bench_note"),
    P("lab_cellar_desk", "haunted_lab_cellar_desk", 6.9, 1.72),
    P("lab_cellar_ledger", "document", 6.86, 1.76, 0, y=1.09, text="haunted_lab/ledger"),
    P("lab_cellar_ledger_lamp", "haunted_house_candle", 6.63, 1.5, 0, y=1.145),
    P("lab_cellar_shovels", "haunted_lab_cellar_shovels", 5.9, 1.38),
    # South wall.
    P("lab_cellar_niche", "haunted_lab_cellar_niche", -6.45, 7.42, 180),
    P("lab_cellar_hidden_niche", "haunted_lab_words", -8.6, 7.41, 180, y=1.55, text="left unfinished|Oct. 1886", height=.12, color="8affc8", face="hand", hidden=True),
    P("lab_cellar_rat", "haunted_lab_cellar_rat", -9.7, 7.42, 180),
    P("lab_cellar_barrel_1", "haunted_lab_cellar_barrel", -11.45, 6.85, 20),
    P("lab_cellar_barrel_2", "haunted_lab_cellar_barrel", -4.55, 6.95, 0),
    P("lab_cellar_barrel_3", "haunted_lab_cellar_barrel", -3.75, 6.98, 130),
    P("lab_cellar_barrel_candle", "haunted_lab_wine_candle", -3.75, 6.9, 0, y=.87, shines=True),
    P("lab_cellar_urns", "haunted_lab_cellar_urns", 3.65, 7.27, 180, y=1.3),
    P("lab_cellar_crates", "haunted_lab_cellar_crates", 3.4, 7.05, 180),
    P("lab_cellar_barrel_4", "haunted_lab_cellar_barrel", 6.05, 6.95, 60),
    P("lab_cellar_barrel_5", "haunted_lab_cellar_barrel", 6.85, 7.0, 200),
    P("lab_cellar_barrel_6", "haunted_lab_cellar_barrel", 11.45, 6.85, 75),
    P("lab_cellar_stool", "haunted_lab_stool", 8.9, 6.95),
    # The west passage: the mason's seconds.
    P("lab_cellar_blank", "haunted_lab_cellar_blank", -11.6, -1.9, 90),
    P("lab_cellar_stones_note", "document", -11.915, -1.15, 90, y=1.45, text="haunted_lab/stones", standing=True),
    P("lab_cellar_stone_1", "haunted_lab_cellar_stone_1", -11.72, -.3, 90),
    P("lab_cellar_stone_1_words", "haunted_lab_words", -11.655, -.3, 90, y=.55, text="REST|IN|PAECE", height=.12, **CARVED),
    P("lab_cellar_stone_2", "haunted_lab_cellar_stone_2", -11.72, -3.35, 90),
    P("lab_cellar_stone_2_words", "haunted_lab_words", -11.655, -3.35, 90, y=.45, text="BELOVED|HUBAND", height=.082, **CARVED),
    P("lab_cellar_stone_3", "haunted_lab_cellar_stone_3", -8.28, -2.6, -90),
    P("lab_cellar_stone_3_words", "haunted_lab_words", -8.345, -2.6, -90, y=.5, text="AT REST|JUNE 31", height=.075, **CARVED),
    P("lab_cellar_bracket_west", "haunted_house_bracket", -8.08, -.9, -90, y=1.75, shines=True, energy=.7),
    # The east passage: the way to the kitchen, for dinners.
    P("lab_cellar_dumbwaiter", "haunted_lab_cellar_dumbwaiter", 8.08, -1.9, 90),
    P("lab_cellar_dumbwaiter_note", "document", 8.085, -2.75, 90, y=1.5, text="haunted_lab/dumbwaiter", standing=True),
    P("lab_cellar_crates_east", "haunted_lab_cellar_crates", 11.6, -2.9, -90),
    P("lab_cellar_bracket_east", "haunted_house_bracket", 11.92, -.6, -90, y=1.75, shines=True, energy=.7),
    P("lab_cellar_bracket_a", "haunted_house_bracket", -8.7, 7.42, 180, y=1.75),
    P("lab_cellar_bracket_b", "haunted_house_bracket", 1.75, 7.42, 180, y=1.75, shines=True),
    P("lab_cellar_bracket_c", "haunted_house_bracket", 9.9, 7.42, 180, y=1.75),
    P("lab_cellar_web_a", "haunted_lab_web", -11.9, 7.3, 45, y=2.3, size=.7, seed_number=1.0, spider=True),
    P("lab_cellar_web_b", "haunted_lab_web", 8.12, -4.5, 90, y=2.0, size=.55, seed_number=3.0),
    P("lab_cellar_web_c", "haunted_lab_web", 5.35, 1.4, 0, y=2.2, size=.5, seed_number=7.0),
]
LIGHTS = [
    Lt("lab_cellar_light_a", -6.45, 2.0, 1.8, e=.55, r=6, c=WARM, panel=False),
    Lt("lab_cellar_light_b", 1.75, 6.9, 2.0, e=.5, r=6.5, c=WARM, panel=False),
    Lt("lab_cellar_light_c", 9.9, 6.9, 2.0, e=.45, r=6, c=WARM, panel=False),
    Lt("lab_cellar_light_d", -8.7, 6.9, 2.0, e=.45, r=6, c=WARM, panel=False),
    Lt("lab_cellar_light_e", 6.7, 2.0, 1.6, e=.3, r=4.5, c=WARM, panel=False),
    Lt("lab_cellar_light_f", -3.75, 6.6, 1.5, e=.3, r=4.5, c=WARM, panel=False),
    Lt("lab_cellar_light_west", -8.6, -.9, 2.0, e=.45, r=5.5, c=WARM, panel=False),
    Lt("lab_cellar_light_east", 11.4, -.6, 2.0, e=.45, r=5.5, c=WARM, panel=False),
]
VIEWS = [
    {"name": "haunted_lab_cellar", "level": 65, "at": [0.4, 1.67, 4.6], "yaw": 80, "pitch": -4},
    {"name": "haunted_lab_cellar_east", "level": 65, "at": [-0.4, 1.67, 4.6], "yaw": -75, "pitch": -4},
]
