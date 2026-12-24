"""The showroom of Merrow & Daughter: coffins to try, and everything that goes with them."""
import math

from floor_kit import *
from haunted.trade import BLACK, BRASS, CARD, DARK, GILT, GREEN, INK, IRON, PLUM, SILVER, STONE, WARM, WOOD, bracket, folds, note, pic, rug, turned

S = "haunted_trade_shop_"
SCRIPT = "haunted/trade/"


def chair():
    """A side chair with a round velvet seat."""
    parts = [s(.44, .05, .42, 0, .42, 0, WOOD, r=.02), b(.4, .05, .38, 0, .455, 0, PLUM, r=.024)]
    for way in (-1, 1):
        parts += [turned(.42, .028, WOOD, way * .18, 0, .17), tube([[way * .17, 0, -.26], [way * .18, .25, -.2], [way * .185, .45, -.19], [way * .19, .75, -.22], [way * .13, .97, -.27], [0, 1.02, -.28]], .017, WOOD)]
        parts += [tube([[way * .18, .2, .17], [way * .18, .2, -.2]], .01, WOOD), tube([[way * .1, .47, -.19], [way * .12, .66, -.2], [way * .03, .78, -.22], [way * .07, .94, -.25]], .012, WOOD)]
    parts += [b(.34, .05, .025, 0, .74, -.225, WOOD, r=.01), tube([[-.18, .2, 0], [.18, .2, 0]], .01, WOOD), s(.36, .5, .03, 0, .47, -.22, "none")]
    return prop(parts, merge=True, seats=[{"at": [0, .505, .02], "size": [.44, 1.0, .44]}])


def casket(long, wide, h, upright=False):
    """Only what is solid. The script builds the coffin from data/haunted_trade.json."""
    return prop([hit(wide, 2.05, h, 0, 0, h / 2) if upright else hit(wide, h, long, 0, 0, 0)], script=SCRIPT + "casket")


def price_stand():
    parts = [lathe([[0, 0], [.13, 0], [.13, .015], [.05, .03], [.02, .06], [.011, .1], [.011, 1.0], [0, 1.0]], 0, 0, 0, BRASS, sides=16)]
    parts += [b(.32, .25, .012, 0, .98, .0, BRASS, turn=[-28, 0, 0], r=.004), b(.3, .23, .004, 0, .99, .009, CARD, turn=[-28, 0, 0])]
    return prop(parts, script=SCRIPT + "price", merge=True)


def counter():
    """The clerk's side is -Z. 2.4 m long."""
    parts = [s(2.4, .92, .5, 0, 0, 0, WOOD), b(2.52, .045, .64, 0, .92, .02, WOOD, r=.016), b(2.44, .1, .54, 0, 0, 0, DARK), b(2.44, .05, .54, 0, .84, 0, WOOD, r=.01)]
    for i in range(4):
        x = -.9 + i * .6
        parts += [b(.5, .62, .02, x, .16, .255, WOOD, r=.008), b(.38, .5, .03, x, .22, .255, WOOD, r=.012), b(.05, .74, .035, x - .3, .1, .25, WOOD)]
    parts += [b(.05, .74, .035, 1.18, .1, .25, WOOD), b(2.3, .012, .5, 0, .955, .02, GREEN)]
    return prop(parts, merge=True)


def desk_things():
    """A lamp, an inkstand and a bell."""
    parts = [lathe([[0, 0], [.09, 0], [.09, .012], [.03, .03], [.012, .06], [.012, .3], [0, .3]], 0, 0, 0, BRASS), lathe([[.03, .13], [.05, .12], [.12, .0], [.115, .0], [.04, .115], [.03, .125]], 0, .3, 0, "#1f4a38 r0.25"), sph(.05, .06, .05, 0, .32, 0, "#ffd79a g2.2")]
    parts += [b(.26, .02, .14, .36, 0, .02, WOOD, r=.006), lathe([[0, 0], [.03, 0], [.03, .035], [.015, .04], [.015, .05], [0, .05]], .3, .02, .02, "#20262c r0.15"), lathe([[0, 0], [.03, 0], [.03, .035], [.015, .04], [.015, .05], [0, .05]], .42, .02, .02, "#5a1520 r0.15"), tube([[.3, .05, .02], [.34, .17, -.02], [.37, .24, -.05]], .003, "#d8d0c0 r0.9"), prism([[0, 0], [.02, .05], [.015, .13], [0, .16], [-.012, .1], [-.01, .04]], .003, .355, .15, -.04, "#1c1a1c r0.9", turn=[20, 20, -15])]
    return prop(parts, merge=True)


def price_board():
    return prop([b(1.5, .95, .03, 0, -.475, .015, WOOD, r=.008), b(1.4, .85, .01, 0, -.425, .03, "#15181a r0.9")], script=SCRIPT + "words")


def sample_board():
    """Woods, handles and linings to choose from. The samples are the script's."""
    parts = [tube([[way * .62, 0, .16], [way * .55, 1.75, -.06]], .02, WOOD) for way in (-1, 1)] + [tube([[way * .5, 0, -.34], [way * .5, 1.55, -.06]], .018, WOOD) for way in (-1, 1)]
    parts += [s(1.34, 1.1, .035, 0, .68, 0, WOOD, turn=[-7, 0, 0], r=.01), b(1.24, 1.0, .02, 0, .73, .014, BLACK, turn=[-7, 0, 0]), b(1.3, .03, .09, 0, .67, .09, WOOD, r=.008), s(1.2, .66, .4, 0, 0, -.06, "none"),
              prism([[-.67, 0], [.67, 0], [.5, .08], [.15, .11], [0, .2], [-.15, .11], [-.5, .08]], .04, 0, 1.77, -.07, WOOD)]
    return prop(parts, script=SCRIPT + "sample_board", merge=True)


def measure():
    """A height gauge the shape of the thing it is for. It stands against a wall."""
    shape = [[-.19, 0], [.19, 0], [.33, 1.42], [.2, 2.16], [-.2, 2.16], [-.33, 1.42]]
    parts = [b(.8, .06, .52, 0, 0, .28, WOOD, r=.012), prism(shape, .04, 0, .06, .04, WOOD), prism([[x * .9, y * .975 + .02] for x, y in shape], .02, 0, .06, .062, "#e0d4b6 r0.8"), b(.05, 2.06, .03, .0, .1, .08, BRASS)]
    for i in range(13, 84): # Inches from the platform, up to 6 ft 11.
        y = .06 + i * .0254
        wide = .1 if i % 12 == 0 else .06 if i % 6 == 0 else .03
        parts.append(b(wide, .003, .004, -.03 - wide / 2, y, .073, INK))
    return prop(parts, script=SCRIPT + "measure", merge=True)


def headstone(kind):
    w = .56
    if kind == "arch":
        top = [[w / 2 * math.cos(a), .72 + .28 * math.sin(a)] for a in [math.pi * i / 14 for i in range(15)]]
    elif kind == "gothic":
        top = [[.28, .7], [.24, .84], [.14, .97], [0, 1.08], [-.14, .97], [-.24, .84], [-.28, .7]]
    else:
        top = [[.28, .74], [.28, .8], [.2, .8], [.16, .88], [.06, .93], [0, 1.0], [-.06, .93], [-.16, .88], [-.2, .8], [-.28, .8], [-.28, .74]]
    mat = {"arch": "#b9b6ad r0.75", "gothic": "#8f9391 r0.8", "square": "#5f6464 r0.35"}[kind]
    parts = [prism([[-w / 2, 0], [w / 2, 0]] + top, .11, 0, .14, 0, mat), s(.74, .14, .3, 0, 0, 0, STONE, r=.012), hit(.56, .95, .12, 0, .14, 0)]
    if kind == "gothic": # A lily cut in the top.
        parts += [prism([[0, 0], [way * .02, .05], [way * .06, .08], [way * .03, .02]], .012, 0, .98, .056, mat) for way in (-1, 1)] + [prism([[-.012, 0], [.012, 0], [.018, .06], [0, .1], [-.018, .06]], .014, 0, .98, .056, mat)]
    return prop(parts, script=SCRIPT + "headstone", merge=True)


def press():
    """A small iron card press on a table. The worker stands at +Z."""
    parts = [b(.96, .04, .56, 0, .74, 0, WOOD, r=.012), b(.86, .09, .46, 0, .65, 0, WOOD), s(.9, .74, .5, 0, 0, 0, "none")] + [turned(.65, .04, WOOD, x, 0, z) for x in (-.4, .4) for z in (-.2, .2)]
    parts += [b(.42, .05, .36, -.12, .78, 0, IRON, r=.012), b(.3, .03, .24, -.12, .83, .02, IRON, r=.006)]
    for way in (-1, 1):
        parts.append(tube([[-.12 + way * .19, .8, -.1], [-.12 + way * .2, 1.0, -.11], [-.12 + way * .14, 1.16, -.1], [-.12, 1.2, -.1]], .024, IRON))
    parts += [lathe([[0, 0], [.03, 0], [.035, .03], [.02, .05], [.02, .13], [.03, .15], [0, .16]], -.12, 1.17, -.1, BRASS)]
    parts += [b(.24, .1, .18, .33, .78, -.12, WOOD, r=.005), b(.13, .05, .09, .33, .88, -.12, CARD), b(.13, .003, .09, .33, .93, -.12, "#121012 r0.8"), b(.11, .004, .07, .33, .931, -.12, CARD)]
    parts += [lathe([[0, 0], [.045, 0], [.05, .02], [.05, .07], [.045, .075], [0, .075]], .32, .78, .12, "#101012 r0.2"), b(.36, .012, .1, -.12, .78, .22, WOOD)]
    parts += [b(.3, .28, .012, .3, 1.05, -.25, CARD), b(.3, .3, .008, .3, 1.04, -.258, "#121012 r0.8")]
    return prop(parts, script=SCRIPT + "press", merge=True)


def mourning_form():
    """A dressmaker's form in full mourning, with a hat that can be borrowed."""
    dress = [[0, .16], [.42, .16], [.43, .2], [.38, .45], [.3, .75], [.2, .98], [.125, 1.08], [.12, 1.12], [.165, 1.26], [.185, 1.36], [.16, 1.45], [.08, 1.5], [.055, 1.53], [.055, 1.6], [0, 1.6]]
    parts = [lathe(dress, 0, 0, 0, BLACK, sides=28), lathe([[0, 0], [.2, 0], [.2, .02], [.05, .05], [.02, .1], [.02, .2], [0, .2]], 0, 0, 0, WOOD), s(.5, 1.6, .5, 0, 0, 0, "none")]
    for i in range(18): # Flounces and a train.
        a = math.tau * i / 18
        parts.append(sph(.16, .1, .06, .4 * math.sin(a), .15, .4 * math.cos(a), BLACK, sides=8) | {"turn": [0, rn(math.degrees(a)), 0]})
        parts.append(sph(.11, .06, .04, .315 * math.sin(a), .68, .315 * math.cos(a), "#0c0b0d r0.6", sides=6) | {"turn": [0, rn(math.degrees(a)), 0]})
    for way in (-1, 1):
        parts.append(tube([[way * .15, 1.38, 0], [way * .24, 1.2, .02], [way * .22, 1.0, .1], [way * .06, .98, .2]], .05, BLACK))
        parts.append(sph(.13, .15, .13, way * .17, 1.31, 0, BLACK, sides=12))
    parts += [sph(.02, .02, .012, 0, 1.06 + i * .055, .135 + (.04 * math.sin(min(1, i / 5) * 1.5)), "#050505 r0.1", sides=8) for i in range(8)]
    parts += [lathe([[.06, 0], [.075, .01], [.07, .045], [.055, .05]], 0, 1.5, 0, "#d9d2c2 r0.9"), sph(.05, .06, .02, 0, 1.5, .075, GILT, sides=12)]
    return prop(parts, script=SCRIPT + "mourning", merge=True)


def urn_cabinet():
    parts = [s(.04, .8, .38, x, 0, -.01, WOOD) for x in (-.73, .73)] + [b(.03, .7, .34, 0, .1, -.02, WOOD), s(1.5, .8, .03, 0, 0, -.185, WOOD), s(1.46, .1, .36, 0, .0, 0, WOOD), b(1.46, .04, .02, 0, .76, .185, WOOD), hit(1.4, .7, .3, 0, .1, -.03)]
    parts += [b(1.56, .04, .46, 0, .8, 0, WOOD, r=.014), b(1.56, .08, .44, 0, 0, 0, DARK), s(1.5, 1.35, .03, 0, .84, -.185, WOOD)]
    parts += [b(1.44, .03, .28, 0, y, -.04, WOOD, r=.006) for y in (1.36, 1.84)] + [s(.04, 1.35, .3, x, .84, -.05, WOOD) for x in (-.73, .73)] + [b(1.62, .07, .42, 0, 2.18, -.02, WOOD, r=.02)]
    return prop(parts, script=SCRIPT + "urns", merge=True)


def card_rack():
    parts = [b(.78, .5, .02, 0, -.25, .01, WOOD, r=.008), b(.86, .05, .05, 0, .25, .02, WOOD, r=.012)]
    for y in (-.21, .04):
        parts += [b(.74, .012, .07, 0, y, .045, WOOD), b(.74, .035, .008, 0, y, .08, BRASS)]
    return prop(parts, merge=True)


def pin_cushion_table():
    """A little table with what the bereaved need."""
    parts = [lathe([[0, 0], [.27, 0], [.28, .012], [.27, .025], [0, .025]], 0, .68, 0, WOOD), turned(.6, .05, WOOD, 0, .09), s(.3, .68, .3, 0, 0, 0, "none")]
    parts += [tube([[0, .16, 0], [.14 * math.sin(a), .1, .14 * math.cos(a)], [.22 * math.sin(a), 0, .22 * math.cos(a)]], .018, WOOD) for a in [math.tau * i / 3 for i in range(3)]]
    parts += [lathe([[0, 0], [.03, 0], [.012, .03], [.012, .09], [.03, .12], [.034, .2], [.03, .2], [0, .13]], -.1, .705, .02, "#c6d4d6 r0.05 a0.35"), lathe([[0, 0], [.05, 0], [.06, .1], [.02, .17], [.02, .24], [.026, .25], [0, .25]], -.02, .705, -.12, "#7c3a20 r0.05 a0.6")]
    parts += [folds(.16, .015, .1, .705, .05, "#e9e4d8 r0.95", 3, .05, 4), b(.14, .012, .14, .1, .705, .05, "#e9e4d8 r0.95")]
    return prop(parts, merge=True)


def dais():
    return prop([s(2.5, .12, 1.2, 0, 0, 0, WOOD, r=.015), b(2.42, .02, 1.12, 0, .12, 0, GREEN)], merge=True)


PROPS = {
    S + "chair": chair(), S + "casket": casket(2.0, .72, .95), S + "casket_wide": casket(2.05, 1.16, .95), S + "casket_upright": casket(2.0, .74, .42, True), S + "bees": prop([hit(.74, 2.05, .42, 0, 0, .21)], script=SCRIPT + "bees"),
    S + "price": price_stand(), S + "counter": counter(), S + "desk_things": desk_things(), S + "price_board": price_board(), S + "sample_board": sample_board(), S + "measure": measure(),
    S + "stone_arch": headstone("arch"), S + "stone_gothic": headstone("gothic"), S + "stone_square": headstone("square"), S + "press": press(), S + "form": mourning_form(), S + "urns": urn_cabinet(),
    S + "card_rack": card_rack(), S + "table": pin_cushion_table(), S + "dais": dais(),
    S + "till": prop([hit(.46, .5, .36, 0, 0, 0)], script=SCRIPT + "till"), S + "phone": prop([], script=SCRIPT + "phone"),
    S + "rug": rug(3.6, 2.6, GREEN, "#2a1a20 r0.95"), S + "sign": prop([b(1.3, .34, .03, 0, -.17, .015, "#17100e r0.35", r=.01), b(1.24, .28, .006, 0, -.14, .03, "#17100e r0.35")], script=SCRIPT + "words"),
    S + "chandelier": prop([cyl(.02, .1, 0, 3.4, 0, IRON), sph(.08, .14, .08, 0, 2.76, 0, "#ffb060 g3.0")], models=[model("lantern_chandelier_01", 0, 3.42, 0, scale=1.1)]),
}

R = "trade_shop_"
SHOWN = ("commuter", "in_laws", "second_opinion", "modern", "alderman")
AT = (-18.75, -16.75, -14.6, -12.55, -10.45)
PLACED = on(1,
    *[P(R + id, S + ("casket_wide" if id == "in_laws" else "casket"), x, -13.55, 0, model=id) for id, x in zip(SHOWN, AT)],
    *[P(R + "price_" + id, S + "price", x + (.0 if id != "commuter" else .1), -12.25, 0, model=id) for id, x in zip(SHOWN, AT)],
    P(R + "yours", S + "casket", -14.1, -9.35, 90, y=.12, model="yours"), P(R + "dais", S + "dais", -14.1, -9.35),
    P(R + "samples", S + "sample_board", -11.55, -9.5, -68), P(R + "price_yours", S + "price", -14.9, -8.4, 0, model="yours"),
    P(R + "ivy", S + "casket_upright", -19.83, -11.5, 90, model="ivy", upright=True), P(R + "price_ivy", S + "price", -19.1, -10.85, 60, model="ivy"),
    P(R + "bees", S + "bees", -19.83, -8.55, 90, model="bees", upright=True), P(R + "price_bees", S + "price", -19.15, -7.85, 70, model="bees"),
    P(R + "measure", S + "measure", -19.84, -7.05, 90),
    P(R + "counter", S + "counter", -15.2, -6.85, 180), P(R + "till", S + "till", -14.5, -6.85, 0, y=.967), P(R + "phone", S + "phone", -16.15, -6.8, 0, y=.967), P(R + "desk_things", S + "desk_things", -15.2, -6.98, 180, y=.967),
    note(R + "ledger", -15.45, -6.72, .969, "ledger"), note(R + "catalog", -15.9, -7.0, .969, "catalog", 170),
    P(R + "board", S + "price_board", -15.2, -5.08, 180, y=1.95, title="MERROW & DAUGHTER", text="Coffins, from          $18\nHearse and one horse     $9\nHearse and Bishop        $10\nBell, tolled, per year   5¢\nWeeping                  Extra", height=.075, font="typed", color="d9d3c0"),
    P(R + "clerk", S + "chair", -14.7, -5.75, 200),
    P(R + "rack", S + "card_rack", -13.0, -5.08, 180, y=1.6),
    *[note(R + f"card_{i + 1}", -13.24 + (i % 3) * .235 + (i // 3) * .11, -5.17, 1.462 + (.25 if i < 3 else 0) - .0, f"card_{i + 1}", 180, standing=True) for i in range(5)],
    P(R + "press", S + "press", -11.95, -5.45, 180),
    P(R + "stone_1", S + "stone_gothic", -10.75, -5.42, 180, text="MRS. HALE\n1812 to 1889\n1889 to 1890", small="Third time paid"),
    P(R + "stone_2", S + "stone_arch", -9.85, -5.42, 180, yours=True), P(R + "stone_3", S + "stone_square", -8.95, -5.42, 180, text="SAMPLE\nONLY", small="No one is under here"),
    P(R + "urns", S + "urns", -8.3, -11.35, -90), P(R + "form", S + "form", -8.95, -13.9, -60),
    P(R + "chair_1", S + "chair", -17.3, -9.9, 80), P(R + "chair_2", S + "chair", -17.4, -8.5, 100), P(R + "table", S + "table", -17.5, -9.2),
    P(R + "rug_1", S + "rug", -14.2, -9.35), P(R + "lights", S + "chandelier", -14.1, -9.8),
    *[P(R + f"curtains_{i}", "haunted_trade_curtains_plum", x, -14.85) for i, x in enumerate((-18, -14, -10))], P(R + "curtains_w", "haunted_trade_curtains_plum", -19.85, -10, 90),
    pic(R + "spectacles", -16.0, -14.8, 0, 1.75, "trade_spectacles", .62, .78, "A SATISFIED CUSTOMER"),
    pic(R + "couple", -12.0, -14.8, 0, 1.75, "trade_couple", .5, .583, "THE IN-LAWS"),
    pic(R + "sampler", -8.12, -7.0 + .75, -90, 1.7, "trade_sampler_pair", .54, .5, crooked=-2.0),
    P(R + "sign", S + "sign", -8.12, -11.35, -90, y=2.62, text="THE SMALLER SIZE", height=.12, font="deco", color="c9a45c"),
    P(R + "sign_door", S + "sign", -17.0, -5.08, 180, y=2.2, text="NO RUNNING", height=.12, font="deco", color="c9a45c"),
    P(R + "bracket_1", "haunted_house_bracket", -8.09, -9.75, -90, y=1.75, shines=True, energy=.7),
    P(R + "bracket_2", "haunted_house_bracket", -14.0, -5.08, 180, y=1.9, shines=True, energy=.7), bracket(R + "bracket_3", -19.84, -13.6, 90),
    P(R + "hidden_ivy", "haunted_trade_words", -19.84, -12.55, 90, y=1.95, text="not yet", height=.13, font="hand", color="9fe8c8", veiled=True),
    P(R + "web", "haunted_trade_cobweb", -19.82, -14.8, y=3.35, scale=1.5),
)
LIGHTS = on(1, Lt(R + "l_1", -14.1, -9.8, 2.5, e=.55, r=7, c=WARM, panel=False), Lt(R + "l_2", -8.6, -9.75, 1.95, e=.35, r=5, c=WARM, panel=False), Lt(R + "l_3", -14.0, -5.6, 2.1, e=.4, r=5, c=WARM, panel=False),
    Lt(R + "l_4", -19.4, -13.6, 1.95, e=.35, r=5, c=WARM, panel=False), Lt(R + "l_lamp", -15.2, -7.0, 1.35, e=.25, r=3, c="#ffd79a", panel=False))
VIEWS = [{"name": "haunted_showroom", "level": 66, "at": [-9.0, 1.67, -8.0], "yaw": 72, "pitch": -8, "fov": 80}]
