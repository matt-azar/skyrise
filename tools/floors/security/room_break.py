"""The guards' break room, southeast on storey 0: a kitchen counter, vending
machines, the rota, checkers and a sofa. It also writes data/security/break.json.
"""
from floor_kit import *
from base import V
from room_intake import AMBER, BLACK, BRASS, CREAM, DARK, DEEP, GREEN, IRON, LINO, OAK, PAPER, STEEL, curve, east, flat, legs, poster, says, save, sign, south, thing

RED = "#a8482a r0.35"; ENAMEL = "#e6e2d2 r0.25"; ORANGE = "#c8702c r0.5"
doc = lambda text, up=False, **k: {"text": "security_break/" + text, **({"standing": True} if up else {}), **k}


# Things to eat, drink and hold -------------------------------------------------
def packet(title, word, paint, ink, lines, w=.11, h=.15, **k):
    return thing(title, [w, h, .035], [b(w, h - .02, .03, 0, .01, 0, paint, .012), b(w, .012, .006, 0, 0, 0, paint), b(w, .012, .006, 0, h - .012, 0, paint), b(w * .8, h * .3, .001, 0, h * .36, .0155, ink)],
        words=[says(word, min(.024, w * 1.35 / len(word)), [0, h * .51, .0175], paint.split()[0])], verb="Eat", gone=True, lines=lines, sound="crunch", metal=False, put="security_break_flick", **k)
def can(title, word, paint, ink, lines):
    return thing(title, [.066, .12, .066], [cyl(.064, .112, 0, .004, 0, paint), cyl(.056, .12, 0, 0, 0, "#b8c0c2 r0.3 m0.8"), cyl(.0645, .02, 0, .05, 0, ink)],
        words=[says(word, .013, [0, .06, .034], paint.split()[0])], verb="Drink", gone=True, lines=lines, sound="slurp", metal=True, put="security_break_flick")
def mug(mark, color): return {"title": f"Mug marked {mark}", "size": [.1, .1, .09], "boxes": [], "kind": "mug", "mark": mark, "color": color, "put": "clink"}
things = {
    "crackers": packet("Captain's Crackers", "CAPTAIN'S", "#c8702c r0.5", "#f2e6c8 r0.6", ["Salt.", "More salt.", "The captain on the packet has turned around."]),
    "nuts": packet("Patrol Nuts", "PATROL", "#2a4a40 r0.5", "#e0a040 r0.6", ["Peanuts, mostly.", "One of these is a pebble. It has been painted.", "Gone. You feel watched over."]),
    "chocolate": packet("Halfmoon bar", "HALFMOON", "#2a2140 r0.4", "#e8d8a8 r0.6", ["Dark on one side.", "Dark on both sides now."], w=.07, h=.17),
    "gum": packet("Long Watch gum", "LONG", "#e6dfc8 r0.5", "#a8482a r0.6", ["Mint. It is meant to last four hours.", "Three hours and fifty-two minutes, to be exact."], w=.06, h=.12),
    "pretzels": packet("Knots", "KNOTS", "#a8482a r0.5", "#f2e6c8 r0.6", ["A knot.", "Another knot.", "That last one was tied by hand."]),
    "sandwich": thing("Egg sandwich", [.14, .07, .11], [prism([[-.065, 0], [.065, 0], [.065, .06]], .1, 0, .002, 0, "#e8d8b0 r0.9"), prism([[-.05, .004], [.066, .004], [.066, .03]], .102, 0, .012, 0, "#e8c040 r0.7"), b(.09, .025, .001, .02, .012, .0525, PAPER)],
        words=[says("TUESDAY", .012, [.022, .025, .054], "#a8482a", "typed")], verb="Eat", gone=True, lines=["Egg. It says Tuesday, but not which.", "It gets better toward the middle.", "It was the right Tuesday."], sound="bite", metal=False),
    "cola": can("Nightjar Cola", "NIGHTJAR", "#7a2418 r0.3", "#e8d8a8 r0.4", ["Cold, sweet, and slightly late.", "It hums a little.", "Empty. It still hums."]),
    "orange": can("Orange, Mostly", "ORANGE", "#d87828 r0.3", "#f2e6c8 r0.4", ["Mostly.", "This is the rest of it."]),
    "tonic": can("Clear", "CLEAR", "#9ab8b0 r0.3", "#f2f2e8 r0.4", ["Water, with an opinion.", "It has changed its mind."]),
    "coffee_can": can("Cold Coffee", "COLD COFFEE", "#3a2418 r0.3", "#d8b878 r0.4", ["You will be awake for this.", "And for some time after."]),
    "tepid": can("Tepid", "TEPID", "#8a8a78 r0.3", "#e0dcc8 r0.4", ["Exactly as sold.", "Still exactly."]),
    "plain": can("Can with no label", "", "#b8c0c2 r0.3 m0.8", "#b8c0c2 r0.3 m0.8", ["Soup.", "Somebody's soup."]),
    "mug_pruitt": mug("WARDEN", "#1f3a34"), "mug_okoro": mug("OKORO", "#c8702c"), "mug_ivy": mug("IVY", "#f2efe4"), "mug_bell": mug("BELL", "#7a2418"), "mug_nights": mug("NIGHTS", "#26304a"),
    "stew": thing("Tub marked OKORO", [.17, .09, .13], [b(.17, .075, .13, 0, 0, 0, "#c8702c r0.35", .015), b(.175, .015, .135, 0, .075, 0, ENAMEL, .006), b(.11, .032, .001, 0, .022, .0655, PAPER)],
        words=[says("OKORO", .02, [0, .038, .067], "#25356b", "hand")], verb="Eat", gone=True, lines=["Pepper stew. Okoro will know.", "Okoro knows.", "There is a camera in this refrigerator. It looked up."], sound="bite", metal=False),
    "cake": thing("Slice of cake", [.12, .09, .09], [cyl(.13, .006, 0, 0, 0, ENAMEL), prism([[-.05, 0], [.05, 0], [.05, .06], [-.05, .06]], .06, 0, .006, 0, "#5a3018 r0.8"), b(.102, .012, .062, 0, .064, 0, "#f2e6d8 r0.6", .004), sph(.018, .018, .018, .02, .076, 0, "#a8202a r0.3")],
        verb="Eat", gone=True, lines=["Somebody left. This was for them.", "The frosting says GOOD and then stops.", "Whoever it was, they are still on the rota."], sound="bite", metal=False),
    "milk": thing("Bottle of milk", [.08, .22, .08], [lathe([[0, 0], [.036, 0], [.036, .12], [.018, .17], [.018, .2], [0, .2]], 0, 0, 0, "#f2f0e8 r0.15"), cyl(.042, .012, 0, .198, 0, "#7a98b8 r0.3 m0.6")], verb="Sniff", lines=["Fine.", "Still fine. The date on it is next year."], sound="glug", metal=False),
    "lunch_ivy": thing("Bag marked IVY", [.15, .2, .09], [b(.14, .17, .08, 0, 0, 0, "#b08a58 r0.95", .008), b(.145, .03, .045, 0, .165, 0, "#a07a48 r0.95", .008)],
        words=[says("IVY", .04, [0, .1, .042], "#7a2a22", "hand")], verb="Look inside", lines=["An orange, still warm from somewhere sunny.", "Two oranges."], sound="paper_crumple", metal=False),
    "sugar": thing("Box of sugar", [.1, .15, .06], [b(.09, .14, .055, 0, 0, 0, "#7a98b8 r0.8"), b(.092, .05, .057, 0, .05, 0, PAPER)], words=[says("SUGAR", .022, [0, .075, .03])], verb="Take a cube", lines=["One.", "Two.", "The Warden takes four. It is in the minutes."], sound="crunch", metal=False),
    "biscuits": thing("Biscuit tin", [.2, .09, .2], [cyl(.19, .075, 0, 0, 0, DEEP), cyl(.196, .02, 0, .068, 0, AMBER), cyl(.1, .001, 0, .088, 0, ENAMEL)], verb="Open", lines=["Buttons and thread. It is always buttons and thread.", "One biscuit, under the thread."], sound="lid"),
    "aid": thing("First aid tin", [.2, .07, .14], [b(.19, .065, .13, 0, 0, 0, ENAMEL, .01), b(.05, .001, .016, 0, .0655, 0, RED), b(.016, .0012, .05, 0, .0655, 0, RED)], verb="Open", lines=["One bandage and a list of who had the others.", "Your name is on the list, lower down, in pencil."], sound="lid"),
}
shelves = {
    "mugs": {"things": [["break/" + m, [(i - 2) * .16, .02, .01], 0] for i, m in enumerate(("mug_pruitt", "mug_okoro", "mug_bell", "mug_nights", "mug_ivy"))]},
    "fridge": {"things": [["break/milk", [-.2, 1.24, .02], 0], ["break/stew", [.1, 1.24, .02], 0], ["break/cake", [-.12, .88, .02], 0], ["break/lunch_ivy", [.16, .88, 0], 0], ["break/plain", [-.2, .5, 0], 0]], "note": "A shelf for each watch. The third is colder than the others.", "changing": None},
    "cupboard_a": {"things": [["break/sugar", [-.22, .04, .02], 0], ["break/biscuits", [.12, .04, 0], 0]], "note": "Tea, more tea, and a jar of string."},
    "cupboard_b": {"things": [["break/aid", [-.12, .04, .0], 0]], "note": "Forty paper filters, counted. There is a tally."},
    "low": {"things": [], "note": "Bleach, a sponge, and a bucket with the building's name on it."},
    "low_b": {"things": [], "note": "A spare kettle, in pieces. Each piece has an evidence tag."},
}
del shelves["fridge"]["changing"]
machines = {"snacks": {"name": "NIGHT BITES", "ink": "f2e6c8", "font": "round", "across": 3, "goods": ["break/" + g for g in ("crackers", "nuts", "pretzels", "chocolate", "sandwich", "gum", "crackers", "pretzels", "nuts")]},
    "drinks": {"name": "COLDER", "ink": "f2f2e8", "font": "round", "across": 4, "goods": ["break/" + g for g in ("cola", "orange", "tonic", "tepid", "cola", "coffee_can", "tonic", "orange", "coffee_can", "cola", "plain", "tepid")]}}
save("break", {"things": things, "shelves": shelves, "machines": machines})


# Furniture -----------------------------------------------------------------------
def vending(paint, trim, rows, across):
    return [s(.98, 1.98, .04, 0, .04, -.36, paint), *[s(.08, 1.98, .72, x, .04, 0, paint, .012) for x in (-.45, .45)], s(.82, .24, .7, 0, 1.78, 0, paint, .012), s(.82, .1, .7, 0, .04, 0, paint), s(.82, .16, .66, 0, .5, 0, paint, .01), b(.96, .05, .68, 0, 0, 0, BLACK),
        b(.82, 1.1, .01, 0, .66, -.33, "#fff0d0 r0.8 g0.35"), b(.82, .008, .5, 0, .335, .08, BLACK), b(.82, .2, .02, 0, .3, -.18, BLACK), *[b(.82, .012, .42, 0, 1.55 - r * .3, .05, STEEL) for r in range(rows)], *[b(.82, .035, .006, 0, 1.52 - r * .3, .262, trim) for r in range(rows)],
        *[b(.05, .022, .002, (c - (across - 1) / 2) * .74 / across, 1.527 - r * .3, .266, ENAMEL) for r in range(rows) for c in range(across)],
        b(.82, 1.12, .006, 0, .66, .33, "#d8ece8 r0.05 a0.1"), hit(.82, 1.12, .02, 0, .66, .34), b(.8, .16, .008, 0, 1.82, .351, BLACK, .003), b(.82, .012, .02, 0, .655, .335, "chrome"),
        b(.7, .05, .01, 0, .54, .333, ENAMEL), hit(.82, .2, .4, 0, .14, -.1)]
TOP = .93; SX = -.6 # The counter's height and where its sink is.
W = 4.2
counter = [s(W / 2 + SX - .28, .04, .64, -(W / 2 - (W / 2 + SX - .28) / 2), TOP - .04, 0, LINO, .006), s(W / 2 - SX - .28, .04, .64, W / 2 - (W / 2 - SX - .28) / 2, TOP - .04, 0, LINO, .006), s(.56, .04, .12, SX, TOP - .04, .26, LINO), s(.56, .04, .14, SX, TOP - .04, -.25, LINO),
    b(.56, .012, .4, SX, TOP - .2, 0, STEEL), *[b(.012, .19, .4, SX + x, TOP - .2, 0, STEEL) for x in (-.275, .275)], *[b(.56, .19, .012, SX, TOP - .2, z, STEEL) for z in (-.185, .2)], cyl(.05, .004, SX, TOP - .187, 0, BLACK), hit(.56, .1, .4, SX, TOP - .22, 0),
    b(W, .025, .012, 0, TOP - .033, .322, STEEL), b(W, .5, .015, 0, TOP, -.31, "#c9d6cc r0.3"), *[b(W, .004, .003, 0, TOP + .125 * i, -.302, "#8fa398 r0.6") for i in range(1, 4)], *[b(.004, .5, .003, -W / 2 + i * .15, TOP, -.302, "#8fa398 r0.6") for i in range(1, 28)],
    # fronts that don't open: under the sink, and the ends
    s(.9, .82, .04, SX, .07, .26, GREEN, .006), b(W, .07, .5, 0, 0, -.02, BLACK), *[s(.03, .82, .56, x, .07, -.02, GREEN) for x in (-W / 2 + .015, W / 2 - .015)], b(.2, .012, .02, SX, .76, .29, "chrome", .004), s(.62, .82, .04, 1.77, .07, .26, GREEN, .006), b(.02, .2, .02, 1.55, .5, .29, "chrome", .004),
    # strips between the fronts
    *[b(w, .82, .02, x, .07, .262, GREEN) for x, w in ((-1.105, .13), (-.095, .13), (.505, .06), (1.435, .06), (-2.055, .04))]]
def cupboard(w, h, d, front=.0): return [s(.02, h, d, x * (w / 2 - .01), 0, 0, GREEN) for x in (-1, 1)] + [s(w, .02, d, 0, y, 0, GREEN) for y in (0, h - .02)] + [s(w, h, .015, 0, 0, -d / 2 + .008, DEEP)] + [hit(w - .04, h - .04, .04, 0, .02, -d / 2 + .04)]
fridge = [s(.04, 1.6, .62, x, .1, -.03, ENAMEL, .01) for x in (-.36, .36)] + [s(.76, .04, .62, 0, 1.68, -.03, ENAMEL, .01), s(.76, .05, .62, 0, .1, -.03, ENAMEL, .01), s(.7, 1.56, .02, 0, .13, -.33, "#f2f0e8 r0.4"), s(.7, .1, .56, 0, 0, -.04, BLACK),
    *[s(.68, .012, .5, 0, y, -.05, "#c8d0cc r0.3") for y in (.48, .86, 1.22)], b(.3, .03, .02, 0, 1.63, -.2, "#fff2d0 g2.5"), s(.62, .2, .4, 0, .16, -.05, "#d4dcd6 r0.2"), *[sph(.07, .07, .07, x, .36, 0, m) for x, m in ((-.1, "#a8202a r0.4"), (0, "#8a9a3a r0.4"), (.09, "#d8903a r0.4"))]]
coffee = [hit(.26, .42, .3, 0, 0, -.02), b(.26, .05, .32, 0, 0, 0, BLACK, .012), cyl(.13, .008, 0, .048, .045, STEEL), b(.26, .4, .1, 0, .03, -.11, DEEP, .015), b(.26, .13, .28, 0, .27, -.02, DEEP, .02), b(.22, .07, .008, 0, .295, .118, ENAMEL, .003), lathe([[.02, 0], [.05, .04], [.055, .06], [0, .06]], 0, .215, .045, BLACK), b(.2, .012, .2, 0, .4, -.02, "chrome", .005), b(.03, .016, .012, .05, .322, .124, BLACK, .004)]
micro = [s(.5, .02, .36, 0, 0, 0, CREAM, .006), s(.5, .02, .36, 0, .28, 0, CREAM, .006), s(.02, .28, .36, -.24, .01, 0, CREAM), s(.12, .28, .36, .19, .01, 0, CREAM, .006), s(.5, .28, .02, 0, .01, -.17, CREAM), b(.34, .24, .3, -.06, .02, -.015, "#d0d4ce r0.5")][:-1] + [b(.34, .005, .3, -.06, .021, 0, "#d0d4ce r0.4"), b(.1, .05, .004, .18, .19, .18, "#0b0f0e r0.2"), b(.07, .06, .008, .18, .06, .181, ENAMEL, .003), *[b(.024, .014, .006, .158 + i * .022 * 2, .15 - j * .02, .181, STEEL) for i in range(2) for j in range(1)]]
radio = [hit(.34, .22, .14, 0, 0, 0), b(.34, .2, .13, 0, .012, 0, OAK, .02), b(.32, .176, .012, 0, .024, .062, CREAM, .004), *[b(.13, .006, .006, -.085, .04 + .016 * i, .069, DARK) for i in range(9)], tube([[-.12, 0, 0], [-.12, .05, 0], [.12, .05, 0], [.12, 0, 0]], .006, BRASS, 0, .2, 0), tube([[0, 0, 0], [.1, .28, 0]], .002, "chrome", .13, .2, -.04, 5), cyl(.03, .012, .04, .066, .068, BLACK, turn=flat)]
kettle = [cyl(.19, .025, 0, 0, 0, BLACK), b(.1, .02, .05, 0, .004, .09, BLACK, .006), tube([[0, .01, -.08], [0, .01, -.16], [.05, .1, -.28]], .005, BLACK), b(.09, .12, .09, .2, 0, -.05, RED, .012), b(.092, .02, .092, .2, .12, -.05, BRASS, .006), b(.06, .04, .001, .2, .04, -.0045, PAPER)]
mugshelf = [b(.86, .02, .13, 0, 0, 0, OAK, .005), *[b(.02, .05, .11, x, -.05, -.005, BRASS) for x in (-.36, .36)]]
table = [cyl(1.1, .035, 0, .72, 0, DEEP, solid=False), cyl(1.12, .02, 0, .728, 0, STEEL), cyl(.09, .7, 0, .03, 0, IRON), cyl(.6, .03, 0, 0, 0, IRON), hit(.8, .75, .8, 0, 0, 0), cyl(.06, .08, .08, .755, .05, ENAMEL), cyl(.045, .1, -.06, .755, .02, "#e8d8b0 r0.4"), b(.12, .05, .06, .02, .755, -.12, STEEL, .01), b(.1, .07, .04, .02, .76, -.12, PAPER)]
chair = [s(.42, .04, .42, 0, .43, 0, ORANGE, .018), b(.42, .24, .03, 0, .64, -.2, ORANGE, .014, [-8, 0, 0]), tube([[-.18, 0, .18], [-.18, .43, .15], [.18, .43, .15], [.18, 0, .18]], .012, "chrome"), tube([[-.18, 0, -.2], [-.18, .43, -.16], [-.18, .86, -.215]], .012, "chrome"), tube([[.18, 0, -.2], [.18, .43, -.16], [.18, .86, -.215]], .012, "chrome"), hit(.4, .42, .04, 0, .47, -.21)]
sofa = [s(2.0, .2, .8, 0, .12, 0, DARK, .02), *[s(.62, .15, .66, x, .31, .06, "#7a2f24 r0.45", .04) for x in (-.63, 0, .63)], *[b(.62, .46, .16, x, .42, -.29, "#7a2f24 r0.45", .05, [-9, 0, 0]) for x in (-.63, 0, .63)], *[s(.13, .5, .8, x, .12, 0, "#6a281e r0.45", .04) for x in (-1.01, 1.01)], hit(2.0, .8, .1, 0, .1, -.36), *[cyl(.04, .12, x, 0, z, IRON) for x in (-.9, .9) for z in (-.3, .3)], b(.14, .003, .05, .6, .462, .1, "#b8b0a0 r0.6", None, [0, 25, 0])]
low = [s(1.0, .03, .5, 0, .38, 0, OAK, .01), *legs(.96, .46, .38, IRON, .035), hit(.96, .38, .46, 0, 0, 0), cyl(.15, .025, .3, .41, .05, "#5a3018 r0.2"), b(.2, .012, .27, -.2, .41, 0, "#2a4a40 r0.6", None, [0, 12, 0]), b(.2, .01, .27, -.19, .422, .01, RED, None, [0, -6, 0])]
game = [s(.75, .03, .75, 0, .69, 0, OAK, .01), cyl(.08, .68, 0, .02, 0, IRON), cyl(.5, .025, 0, 0, 0, IRON), hit(.5, .7, .5, 0, 0, 0)]
squares = [b(.5, .036, .5, 0, 0, 0, DARK, .008), b(.46, .004, .46, 0, .036, 0, BRASS), *[b(.054, .004, .054, (c - 3.5) * .055, .039, (r - 3.5) * .055, DARK if (r + c) % 2 else "#e2d8c2 r0.3") for r in range(8) for c in range(8)], hit(.5, .043, .5, 0, 0, 0)]
cork = [b(1.7, 1.1, .02, 0, 0, .0, "#a87c4c r1"), *[b(1.76, .04, .03, 0, y, .004, OAK) for y in (-.03, 1.09)], *[b(.04, 1.14, .03, x, -.03, .004, OAK) for x in (-.86, .86)], *[sph(.018, .018, .014, x, y, .022, m) for x, y, m in ((-.55, .97, RED), (0, 1.0, AMBER), (.52, .97, DEEP), (-.42, .42, AMBER), (.2, .4, RED), (.66, .42, RED))],
    b(.13, .1, .001, .66, .325, .012, "#e8b8a8 r0.9", None, [0, 0, 5]), b(.1, .12, .001, .2, .285, .012, "#d8d090 r0.9", None, [0, 0, -4])]
rota = [b(1.28, .8, .03, 0, -.4, 0, OAK, .006), b(1.22, .74, .02, 0, -.37, .006, IRON)]
def hinge(d, at, title, shelf, **k): return dict(door=d, at=at, title=title, shelf="break/" + shelf, **k)
S_ = "security/intake/"
PROPS = {
    "sec_break_snacks": prop(vending("#7a2f24 r0.4", "#e0a040 r0.4", 3, 3), script="security/break/vending"), "sec_break_drinks": prop(vending("#24506a r0.4", "#c9d6cc r0.4", 3, 4), script="security/break/vending"),
    "sec_break_counter": prop(counter), "sec_break_tap": prop([], script="tap"), "sec_break_fridge": prop(fridge, script=S_ + "cabinet"), "sec_break_low": prop(cupboard(.88, .82, .54), script=S_ + "cabinet"), "sec_break_drawers": prop([s(.02, .8, .54, x, 0, 0, GREEN) for x in (-.25, .25)] + [s(.5, .8, .02, 0, 0, -.26, GREEN), hit(.5, .8, .4, 0, 0, -.1)], script=S_ + "drawers"),
    "sec_break_high": prop(cupboard(.88, .62, .32), script=S_ + "cabinet"), "sec_break_coffee": prop(coffee, script="radio/coffee_maker"), "sec_break_microwave": prop(micro, script="security/break/microwave"), "sec_break_radio": prop(radio, script="security/break/radio"), "sec_break_kettle": prop(kettle, script="security/break/kettle"),
    "sec_break_mugs": prop(mugshelf, script=S_ + "shelf_prop"), "sec_break_table": prop(table), "sec_break_chair": prop(chair, seats=[{"at": [0, .475, .01], "size": [.44, .9, .44]}]), "sec_break_sofa": prop(sofa, seats=[{"at": [x, .465, .1], "size": [.6, .9, .6]} for x in (-.63, 0, .63)]),
    "sec_break_low_table": prop(low), "sec_break_game_table": prop(game), "sec_break_checkers": prop(squares, script="tv_studio/green/checkers"), "sec_break_cork": prop(cork), "sec_break_rota": prop(rota, script="security/break/rota"),
}
SP = "sec_intake_print"; CZ = 8.95
def on_counter(id, kind, x, out=.32, **k): return east(id, kind, CZ + x, out, **k)
PLACES = [
    P("break_sign", SP, 15.9, 4.49, 180, y=2.38, **sign(10, .95)),
    east("break_fridge", "sec_break_fridge", 6.3, .35, **hinge([.74, 1.56, .05], [0, .92, .3], "refrigerator", "fridge", material=ENAMEL, note_at=[0, .9, -.28]) | {"noise": "fridge"}),
    east("break_counter", "sec_break_counter", CZ, .33), on_counter("break_tap", "sec_break_tap", SX, .34, spout=[0, 1.14, -.06], fall=.38),
    on_counter("break_low_1", "sec_break_low", -1.6, .33, y=.07, **hinge([.86, .8, .02], [0, .41, .28], "cupboard", "low", note_at=[0, .4, -.2]) | {"noise": "cupboard"}),
    on_counter("break_low_2", "sec_break_low", .97, .33, y=.07, **hinge([.86, .8, .02], [0, .41, .28], "cupboard", "low_b", note_at=[0, .4, -.2]) | {"noise": "cupboard"}),
    on_counter("break_drawers", "sec_break_drawers", .22, .33, y=.07, count=4, wide=.48, tall=.185, deep=.46, front=.27, bottom=.01, gap=.008, labels="|||", lines="Forks. No knives. There is a form for knives.|Spoons, minus seven.|String, a candle end, and the manual for a machine they don't have.|Takeout menus. All of them are for this building."),
    on_counter("break_high_1", "sec_break_high", -1.5, .165, y=1.5, **hinge([.86, .6, .02], [0, .31, .17], "cupboard", "cupboard_a", note_at=[0, .35, -.12]) | {"noise": "cupboard"}),
    on_counter("break_high_2", "sec_break_high", 1.2, .165, y=1.5, **hinge([.86, .6, .02], [0, .31, .17], "cupboard", "cupboard_b", note_at=[0, .35, -.12]) | {"noise": "cupboard"}),
    on_counter("break_mugs", "sec_break_mugs", -.2, .08, y=1.5, shelf="break/mugs"),
    on_counter("break_kettle", "sec_break_kettle", -1.55, .33, y=TOP), on_counter("break_coffee", "sec_break_coffee", .2, .28, y=TOP), on_counter("break_microwave", "sec_break_microwave", .95, .26, y=TOP), on_counter("break_radio", "sec_break_radio", 1.72, .24, y=TOP),
    south("break_snacks", "sec_break_snacks", 18.6, .39, machine="snacks"), south("break_drinks", "sec_break_drinks", 17.5, .39, machine="drinks"), P("break_bin", "waste_bin", 16.65, 14.55),
    south("break_cork", "sec_break_cork", 15.4, .012, y=1.05), south("break_rota", "sec_break_rota", 13.2, .018, y=1.65), south("break_sign_rota", SP, 13.2, 0, y=2.35, **sign(14, .9)),
    south("break_note_coffee", "document", 15.95, .035, y=1.85, scale=1.35, **doc("coffee", True)), south("break_note_sofa", "document", 15.4, .035, y=1.88, scale=1.35, **doc("sofa", True)), south("break_note_cat", "document", 14.88, .035, y=1.87, scale=1.35, **doc("cat", True)), south("break_note_pool", "document", 15.82, .035, y=1.33, scale=1.35, **doc("pool", True)),
    P("break_table", "sec_break_table", 16.2, 10.4), *[P(f"break_chair_{i + 1}", "sec_break_chair", 16.2 + x, 10.4 + z, yaw) for i, (x, z, yaw) in enumerate(((0, -.78, 0), (0, .78, 180), (-.78, 0, 90), (.78, 0, -90)))], P("break_minutes", "document", 16.45, 10.55, 30, y=.757, **doc("minutes")),
    P("break_game_table", "sec_break_game_table", 9.6, 13.55, 0), P("break_checkers", "sec_break_checkers", 9.6, 13.55, 0, y=.72), P("break_chair_5", "sec_break_chair", 9.6, 14.3, 180), P("break_chair_6", "sec_break_chair", 9.6, 12.8, 0),
    curve("break_sofa", "sec_break_sofa", 3, .42), curve("break_low_table", "sec_break_low_table", 3, 1.35), curve("break_poster_moon", SP, 3, 0, 0, y=1.8, **poster(6, 1.05)), curve("break_poster_cup", SP, 2, 0, -.5, y=1.7, **poster(4, .95)), curve("break_poster_eye", SP, 2, 0, .7, y=1.7, **poster(0, .95)), curve("break_plant", "tall_plant", 2, .4, 1.6),
    P("break_clock", "wall_clock", 18.0, 4.7, 0, y=2.55), curve("break_poster_phone", SP, 4, 0, -.2, y=1.75, **poster(7, .95)),
]
LIGHTS = [Lt("break_counter_light", 19.45, 8.75, 2.6, (.3, 1.6), .6, 3.5, "#ffd9a0", panel=False), Lt("break_sofa_light", 11.6, 11.2, 3.6, (.4, .4), .6, 4.5, "#ffd090"), Lt("break_game_light", 9.6, 13.55, 3.55, (.4, .4), .8, 4.5, "#ffd090")]
VIEWS = [V("break_door", 47, 15.9, 5.4, 200, -4), V("break_counter", 47, 17.2, 8.4, -90, -12), V("break_counter_2", 47, 17.9, 10.8, -60, -14), V("break_vending", 47, 17.6, 12.0, 185, -4), V("break_board", 47, 14.6, 12.3, 180, -2), V("break_sofa", 47, 14.6, 12.3, 60, -10), V("break_game", 47, 11.4, 13.0, 110, -18), V("break_back", 47, 19.2, 13.6, 45, -6),
    V("break_use_checkers", 47, 9.6, 14.6, 0, -40, station="Generated/Props/BreakCheckers/Station", use=True)]
