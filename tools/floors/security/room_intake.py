"""Visitor processing, the west wing on storey 0: ticket, form, bags, arch, face,
fingers and badge, with a waiting room and a lost property hatch. It also writes
data/security/intake.json, the things that can be carried and the words on them.
"""
import json
from math import atan2, cos, degrees, radians, sin
from floor_kit import *
from floor_kit import R as REPO
from base import V
from made_things import carton, file_box, made, stored

GREEN = "#5f7d70 r0.45 m0.2"; DEEP = "#2a4a40 r0.4"; CREAM = "#cfc8ae r0.5"; IRON = "security_iron"; BLACK = "#15120f r0.25"
AMBER = "#e0a040 r0.4"; OAK = "#8a6238 r0.45"; DARK = "#3a2a1c r0.45"; PAPER = "#e6dfc8 r0.85"; STEEL = "#9aa39e r0.35 m0.7"; BRASS = "brass"; LINO = "#3f5a50 r0.5"
flat = [90, 0, 0]


# Places on the walls. `out` is from the wall's face to the prop's origin.
def west(id, kind, z, out, **k): return P(id, kind, -19.85 + out, z, 90, **k)
def north(id, kind, x, out, **k): return P(id, kind, x, -14.85 + out, 0, **k)
def south(id, kind, x, out, **k): return P(id, kind, x, 14.85 - out, 180, **k)
def east(id, kind, z, out, **k): return P(id, kind, 19.85 - out, z, -90, **k)
def curve(id, kind, side, out, along=0, **k):
    """Against the back of cell `side`, facing away from the tower. `along` is to the prop's right."""
    a = radians(side * 15); yaw = atan2(cos(a), sin(a)); r = 14.61 + out
    return P(id, kind, r * cos(a) + along * cos(yaw), r * sin(a) - along * sin(yaw), rn(degrees(yaw)), **k)


def thing(title, size, boxes, **k): return {"title": title, "size": size, "boxes": boxes, **k}
def says(text, height, at, color="#20262a", font="sign", turn=None):
    return {"text": text, "height": height, "at": at, "color": color.replace("#", ""), "font": font, **({"turn": turn} if turn else {})}
def save(name, data): (REPO / "data/security").mkdir(exist_ok=True); (REPO / f"data/security/{name}.json").write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n")
def legs(w, d, h, mat=IRON, t=.04): # Round legs on pads, tied by a rail under the top
    q = [p for x in (-1, 1) for z in (-1, 1) for p in (cyl(t, h - .012, x * (w / 2 - t), .012, z * (d / 2 - t), mat), cyl(t * 1.35, .012, x * (w / 2 - t), 0, z * (d / 2 - t), BLACK), cyl(t * 1.3, .02, x * (w / 2 - t), h - .02, z * (d / 2 - t), mat))]
    q += [b(w - 3 * t, .05, t * .45, 0, h - .065, z * (d / 2 - t), mat, .004) for z in (-1, 1)] + [b(t * .45, .05, d - 3 * t, x * (w / 2 - t), h - .065, 0, mat, .004) for x in (-1, 1)]
    if h > .6:
        q += [tube([[x * (w / 2 - t), 0, -(d / 2 - t)], [x * (w / 2 - t), 0, d / 2 - t]], t * .25, mat, 0, .13, 0) for x in (-1, 1)] + [tube([[-(w / 2 - t), 0, 0], [w / 2 - t, 0, 0]], t * .25, mat, 0, .13, 0)]
    return q


# Seven bags and a hat box ------------------------------------------------------
def case(w, h, d, mat, trim, straps=True):
    q = [b(w, h, d, 0, 0, 0, mat, .02), b(w + .004, .012, d + .004, 0, h / 2, 0, trim), tube([[-.06, 0, 0], [-.05, .035, 0], [.05, .035, 0], [.06, 0, 0]], .008, "#2a1a12 r0.5", 0, h - .004, 0)]
    q += [b(.03, .035, .006, x * w * .28, h * .5 - .01, d / 2 + .003, STEEL) for x in (-1, 1)]
    if straps: q += [b(.024, h + .006, d + .006, x * w * .36, -.001, 0, "#4a2c18 r0.6") for x in (-1, 1)]
    return q
def sack(w, h, d, mat, trim):
    return [prism([[-w / 2, 0], [w / 2, 0], [w * .46, h * .7], [w * .36, h], [-w * .36, h], [-w * .46, h * .7]], d, 0, 0, 0, mat), b(w * .74, .014, .03, 0, h - .004, 0, trim), tube([[-.07, 0, 0], [-.055, .06, 0], [.055, .06, 0], [.07, 0, 0]], .009, "#2a1a12 r0.5", 0, h, 0)]
bag = lambda name, size, boxes, line, **k: {"name": name, "size": size, "boxes": boxes, "line": line, **k}
bags = [
    bag("tan suitcase", [.42, .27, .17], case(.42, .27, .17, "#b08a58 r0.6", "#6a4a2a r0.5"), "Shirts, a shoe, a toothbrush and an alarm clock."),
    bag("doctor's bag", [.38, .27, .18], sack(.38, .24, .18, "#1c1714 r0.4", BRASS), "A stethoscope, an apple and seven spoons."),
    bag("long black case", [.44, .16, .16], case(.44, .16, .16, "#1a1c1e r0.45", STEEL, False), "A trumpet and an orange."),
    bag("shopping bag", [.3, .36, .18], [prism([[-.15, 0], [.15, 0], [.135, .29], [-.135, .29]], .17, 0, 0, 0, "#a8482a r0.8"), *[tube([[x - .04, 0, 0], [x - .03, .06, 0], [x + .03, .06, 0], [x + .04, 0, 0]], .006, "#d8c79c r0.7", 0, .285, z) for x, z in ((0, .05), (0, -.05))], b(.18, .05, .002, 0, .12, .087, "#e6dfc8 r0.7")], "A pineapple, a bottle, a fish and six eggs."),
    bag("briefcase", [.42, .3, .11], case(.42, .27, .11, "#4a2c1c r0.4", "#2a1810 r0.5", False), "A sandwich and a set of smaller briefcases."),
    bag("hat box", [.36, .24, .36], [cyl(.35, .17, 0, 0, 0, "#5f8272 r0.6"), cyl(.365, .05, 0, .165, 0, "#e6dfc8 r0.6"), b(.05, .003, .366, 0, .214, 0, "#a8482a r0.6")], "A hat with a feather in it."),
    bag("gray suitcase", [.42, .31, .17], case(.42, .31, .17, "#5a6264 r0.5", "#33393b r0.5"), "A crowbar, bolt cutters and a flashlight.", odd=True),
    bag("carpet bag", [.42, .29, .19], sack(.42, .26, .19, "#7a2f38 r0.95", BRASS) + [b(.36, .012, .194, 0, y, 0, m) for y, m in ((.05, "#d0a050 r0.95"), (.11, "#2f5a4a r0.95"), (.17, "#d0a050 r0.95"))], "Four kitchen knives and a sharpening steel.", odd=True),
]

# Lost property -------------------------------------------------------------------
things = {
    "umbrella": thing("Black umbrella", [.08, .08, .82], [cyl(.055, .56, 0, -.23, .06, "#17191c r0.8", turn=flat), cyl(.012, .82, 0, -.37, 0, STEEL, turn=flat), tube([[0, 0, 0], [0, .03, .03], [0, .06, .02], [0, .065, -.01]], .012, OAK, 0, .035, .36)],
        verb="Shake", lines=["Some dust falls out of it.", "The umbrella is clean now."], sound="rustle", pose=[.22, -.3, -.55, 40, 20, 0]),
    "glove": thing("Left glove", [.11, .03, .22], [b(.09, .022, .11, 0, 0, .03, "#6a2a24 r0.8", .01), *[b(.017, .018, .08, -.032 + i * .021, .001, -.055 - (.008 if i in (1, 2) else 0), "#6a2a24 r0.8", .007) for i in range(4)], b(.018, .018, .055, .055, .001, .02, "#6a2a24 r0.8", .007, [0, -35, 0]), b(.094, .026, .03, 0, -.001, .09, "#d8c79c r0.9", .008)],
        verb="Try it on", lines=["The glove is a little too big."], sound="rustle", metal=False),
    "skate": thing("Roller skate", [.1, .14, .27], [b(.085, .012, .25, 0, .045, 0, STEEL, .004), *[cyl(.045, .02, x, .0125, z, "#c25a2a r0.4", turn=[0, 0, 90]) for x in (-.036, .036) for z in (-.08, .08)], b(.08, .05, .1, 0, .057, .07, "#e6dfc8 r0.6", .02), b(.08, .03, .14, 0, .057, -.05, "#e6dfc8 r0.6", .014)],
        verb="Spin a wheel", lines=["The wheel spins well."], sound="office80_ratchet_tick"),
    "buttons": thing("Jar of buttons", [.11, .15, .11], [lathe([[0, 0], [.05, 0], [.052, .01], [.052, .11], [.042, .12], [.042, .13], [0, .13]], 0, 0, 0, "#cfe0d8 r0.05 a0.3"), *[cyl(.016, .004, .03 * cos(i * 2.4), .006 + i * .0037, .03 * sin(i * 2.4), ["#a8482a r0.4", "#e6dfc8 r0.4", "#2f5a4a r0.4", "#e0a040 r0.4", "#1c1c20 r0.4"][i % 5], turn=[25 * (i % 3), 0, 20 * (i % 2)]) for i in range(24)], cyl(.092, .018, 0, .13, 0, "#a8482a r0.4")],
        verb="Shake", lines=["The jar is about half full of buttons."], sound="clink", metal=False),
    "watch": thing("Pocket watch", [.07, .02, .09], [cyl(.055, .012, 0, 0, 0, BRASS), cyl(.047, .002, 0, .012, 0, "#efe6cc r0.4"), b(.002, .001, .016, 0, .0142, -.008, BLACK), b(.012, .001, .002, .006, .0142, 0, BLACK), cyl(.01, .01, 0, .001, -.032, BRASS)],
        verb="Listen", lines=["The watch is ticking, but it is slow."], sound="clock_tick", metal=True, pose=[.12, -.12, -.3, 50, 0, 0]),
    "bell_jar": thing("Snow globe", [.1, .12, .1], [cyl(.09, .025, 0, 0, 0, DARK), sph(.085, .085, .085, 0, .02, 0, "#d8e8ec r0.03 a0.22"), b(.016, .045, .016, 0, .025, 0, "#39423e r0.5"), b(.017, .003, .017, 0, .048, 0, "#ffc860 g2")],
        verb="Shake", lines=["The snow falls on a small model of a tall building."], sound="ice", metal=False, pose=[.14, -.16, -.32, 0, 0, 0]),
    "kite": thing("Paper kite", [.34, .02, .42], [prism([[0, 0], [.17, .28], [0, .42], [-.17, .28]], .004, 0, .006, .21, "#a8482a r0.9", turn=[-90, 0, 0]) | {"at": [0, -.2, 0]}, cyl(.005, .42, 0, -.2, 0, OAK, turn=flat), cyl(.005, .34, 0, -.16, -.07, OAK, turn=[0, 0, 90])],
        verb="Hold it up", lines=["The kite has a small tear in one corner."], sound="paper_crumple", metal=False),
    "spectacles": thing("Spectacles", [.14, .035, .06], [*[tube([[.026 * cos(i * .7) + x, .017 + .015 * sin(i * .7), 0] for i in range(10)], .0018, BRASS, 0, 0, .02) for x in (-.033, .033)], tube([[-.008, .02, 0], [.008, .02, 0]], .0018, BRASS, 0, 0, .02), *[tube([[0, 0, 0], [0, 0, -.09]], .0018, BRASS, x, .02, .02) for x in (-.06, .06)]],
        verb="Look through", lines=["The lenses are for reading. Things far away look blurred."], sound="clink", metal=True, pose=[.0, -.13, -.28, 0, 180, 0]),
    "candle": thing("Birthday candle", [.03, .09, .03], [cyl(.008, .07, 0, 0, 0, "#e8a8a0 r0.5"), cyl(.002, .012, 0, .07, 0, BLACK)],
        verb="Smell", lines=["The candle smells of vanilla."], metal=False, pose=[.1, -.14, -.3, 0, 0, 0]),
    "lunch": thing("Lunch bag", [.17, .2, .1], [b(.16, .17, .09, 0, 0, 0, "#b08a58 r0.95", .008), b(.165, .035, .05, 0, .165, 0, "#a07a48 r0.95", .008)],
        words=[says("LUNCH", .022, [0, .1, .047], "#25356b", "hand")], verb="Look inside", lines=["There is a boiled egg and a roll in the bag."], sound="paper_crumple", metal=False),
}
shelves = {"lost": {"things": [["intake/umbrella", [-.62, 1.86, -.1], 90], ["intake/skate", [.1, 1.86, -.1], 25], ["intake/kite", [.72, 1.86, -.1], 90],
    ["intake/buttons", [-.9, 1.46, -.12], 0], ["intake/bell_jar", [-.55, 1.46, -.12], 0], ["intake/glove", [-.15, 1.46, -.1], 20], ["intake/spectacles", [.25, 1.46, -.08], -15], ["intake/lunch", [.75, 1.46, -.12], 0],
    ["intake/watch", [-.5, 1.06, -.02], 10], ["intake/candle", [.1, 1.06, -.05], 0]]}}
questions = [
    {"id": "name", "ask": "1. Name", "answers": ["You", "Withheld", "On the list", "See badge", "See attached card"]},
    {"id": "purpose", "ask": "2. Purpose of visit", "answers": ["Looking around", "Delivery", "Meeting", "Repairs"]},
    {"id": "expected", "ask": "3. Are you expected?", "answers": ["Yes", "No", "By the Warden", "By the workshop"]},
    {"id": "before", "ask": "4. Have you been here before?", "answers": ["No", "Once", "Several times", "I work here"]},
    {"id": "company", "ask": "5. Is anyone with you?", "answers": ["No", "One person", "A group"]},
    {"id": "leaving", "ask": "6. When will you leave?", "answers": ["Within the hour", "This afternoon", "By six", "This evening"]},
]
save("intake", {"questions": questions, "bags": bags, "things": things, "shelves": shelves})

# Furniture -----------------------------------------------------------------------
board = [b(2.36, .84, .04, 0, -.4, .0, DEEP, .012), b(2.42, .9, .02, 0, -.43, -.012, IRON), *[cyl(.115, .012, (i - 2.5) * .36, .014, .026, STEEL, turn=flat) for i in range(6)], b(2.1, .006, .004, 0, .26, .021, AMBER), b(2.1, .006, .004, 0, -.2, .021, AMBER)]
serving = [b(1.3, .36, .12, 0, -.18, 0, DEEP, .012), *[b(.52, .27, .004, x, -.135, z, "#0b0f0e r0.3") for x, z in ((.38, .061), (-.38, -.061))], *[cyl(.014, .64, x, .17, 0, IRON) for x in (-.5, .5)]]
ticket = [cyl(.3, .025, 0, 0, 0, IRON), cyl(.06, 1.0, 0, .02, 0, STEEL), hit(.24, 1.35, .2, 0, 0, 0), b(.2, .3, .24, 0, 1.0, .03, "#a8482a r0.3", .05), b(.09, .03, .02, 0, 1.115, .152, BLACK), b(.12, .05, .004, 0, 1.2, .151, CREAM), b(.05, .006, .004, 0, 1.222, .154, DEEP)]
bench = [*[s(2.0, .03, .11, 0, .42, -.17 + i * .125, OAK, .008) for i in range(4)], *[b(2.0, .09, .025, 0, .56 + i * .13, -.25 - i * .02, OAK, .008, [-8, 0, 0]) for i in range(3)], hit(2.0, .45, .05, 0, .45, -.27),
    *[q for x in (-.82, 0, .82) for q in (b(.05, .42, .05, x, 0, .17, IRON), b(.05, .92, .05, x, 0, -.24, IRON), b(.05, .04, .46, x, .385, -.03, IRON))]]
seats3 = [{"at": [x, .455, .0], "size": [.6, .95, .5]} for x in (-.66, 0, .66)]
counter = [s(2.6, 1.0, .6, 0, 0, -.03, GREEN, .01), b(2.6, .08, .54, 0, 0, -.03, BLACK), s(2.7, .035, .72, 0, .995, 0, LINO, .008), b(2.7, .02, .012, 0, 1.0, .36, STEEL),
    *[b(.8, .72, .012, x, .16, .272, DEEP, .004) for x in (-.86, 0, .86)],
    # the wall of pigeonholes behind it
    s(2.6, .98, .02, 0, 1.4, -.345, DARK), *[b(2.6, .022, .26, 0, 1.4 + i * .24, -.21, OAK) for i in range(5)], *[b(.022, .96, .26, -1.29 + i * .369, 1.41, -.21, OAK) for i in range(8)], hit(2.6, 1.0, .26, 0, 1.38, -.21),
    *[b(.25, .03 + .02 * ((i * 7 + j * 3) % 6), .2, -1.106 + i * .369, 1.423 + j * .24, -.2, ["#e6dfc8 r0.9", "#e8b8a8 r0.9", "#d8d090 r0.9", "#b8ccc0 r0.9"][(i * 3 + j) % 4]) for i in range(7) for j in range(4) if (i, j) not in ((4, 2), (2, 3))],
    # stamp tray, ink pad, pen in its cup
    b(.6, .012, .2, .375, 1.03, .06, DARK, .004), cyl(.07, .1, -.72, 1.03, .0, BLACK), *[cyl(.008, .15, -.725 + i * .012, 1.05, 0, m, turn=[6 * i, 0, 8 - 8 * i]) for i, m in enumerate((BLACK, "#a8482a r0.4", "#25356b r0.4"))],
    b(.24, .05, .3, -1.05, 1.03, .05, PAPER, .003), b(.24, .02, .3, -1.05, 1.08, .055, "#e8b8a8 r0.9", .003, [0, 4, 0])]
rack_x = -2.795
xray = [
    # shelves for the bags
    *[s(1.96, .03, .42, rack_x, y, -.02, OAK, .006) for y in (.29, .9)], *[b(.04, 1.32, .04, rack_x + x * .96, 0, z, IRON) for x in (-1, 1) for z in (-.2, .17)], b(1.96, .04, .03, rack_x, 1.27, -.2, IRON), hit(1.96, 1.3, .05, rack_x, 0, -.2), hit(1.96, .28, .42, rack_x, 0, -.02),
    # the belt, end to end
    *[s(1.2, .1, .62, x, .62, 0, IRON, .02) for x in (-1.15, 1.15)], b(3.5, .012, .5, 0, .722, 0, "#121414 r0.9"), *[cyl(.1, .5, x, .625, 0, STEEL, turn=flat) for x in (-1.75, 1.75)],
    *[b(.05, .62, .05, x, 0, z, IRON) for x in (-1.6, 1.6) for z in (-.22, .22)], b(.6, .02, .34, 1.45, .735, 0, "#8a938e r0.4 m0.4", .008),
    # the housing, with lead strips at each mouth
    s(1.1, .66, .78, 0, 0, 0, GREEN, .02), *[s(1.1, .52, .1, 0, .7, z, GREEN, .02) for z in (-.34, .34)], s(1.1, .16, .78, 0, 1.2, 0, GREEN, .02), b(1.12, .04, .8, 0, .66, 0, DEEP, .01),
    *[b(.012, .44 - .012 * (i % 3), .085, x, .755 + .012 * (i % 3), -.235 + i * .094, "#1b1f22 r0.8") for x in (-.53, .53) for i in range(6)],
    b(.5, .1, .02, -.15, .92, .39, CREAM, .004), *[cyl(.03, .02, .2 + i * .07, .95, .4, m, turn=flat) for i, m in enumerate(("#a8482a r0.3", "#e0a040 r0.3", "#3f6b4a r0.3"))],
    # the monitor on top
    b(.3, .08, .3, 0, 1.36, .0, IRON), b(.68, .48, .3, 0, 1.4, -.03, CREAM, .03)]
arch = [*[s(.13, 2.05, .42, x, 0, 0, CREAM, .03) for x in (-.6, .6)], s(1.33, .3, .42, 0, 2.02, 0, CREAM, .03), b(1.2, .24, .012, 0, 2.05, .206, "#0b0f0e r0.3", .004), b(1.0, .012, .6, 0, 0, 0, "#2a2d2c r0.9", .004)]
rope = lambda w: [*[q for x in (-w / 2 + .03, w / 2 - .03) for q in (cyl(.045, .95, x, 0, 0, BRASS), sph(.06, .06, .06, x, .94, 0, BRASS), cyl(.22, .02, x, 0, 0, IRON))], tube([[-w / 2 + .03, .04, 0], [-w / 4, -.05, 0], [0, -.08, 0], [w / 4, -.05, 0], [w / 2 - .03, .04, 0]], .018, "#7a2f24 r0.9", 0, .85, 0), hit(w, 1.0, .06, 0, 0, 0)]
dish = [cyl(.3, .025, 0, 0, 0, IRON), cyl(.05, .88, 0, .02, 0, STEEL), s(.46, .025, .34, 0, .895, 0, DEEP, .008), hit(.3, .9, .3, 0, 0, 0), *[b(.4, .03, .012, 0, .92, z, STEEL) for z in (-.14, .14)], *[b(.012, .03, .28, x, .92, 0, STEEL) for x in (-.2, .2)]]
chart = [b(1.68, 2.33, .02, 0, .01, 0, IRON), b(1.5, .012, .8, 0, 0, .55, "#4a5a54 r0.8", .004), *[q for x, m in ((-.12, 1), (.12, -1)) for q in (sph(.1, .004, .2, x, .011, .62, AMBER), sph(.07, .004, .08, x, .011, .78, AMBER))]]
camera = [*[tube([[0, 1.05, 0], [.42 * sin(radians(a)), .01, .42 * cos(radians(a))]], .016, OAK) for a in (60, 180, 300)], cyl(.12, .06, 0, 1.03, 0, IRON), hit(.44, 1.05, .44, 0, 0, 0), hit(.3, .3, .2, 0, 1.24, -.01),
    b(.34, .3, .22, 0, 1.24, 0, BLACK, .02), b(.35, .02, .23, 0, 1.38, 0, STEEL), b(.2, .06, .12, 0, 1.08, .08, STEEL, .01), b(.14, .012, .05, 0, 1.135, .14, BLACK), cyl(.13, .12, 0, 1.33, -.17, "#23282a r0.4", turn=flat), cyl(.145, .02, 0, 1.38, -.22, STEEL, turn=flat), cyl(.1, .01, 0, 1.385, -.235, "#1c3050 r0.05 m0.4", turn=flat),
    cyl(.05, .035, .19, 1.345, .06, STEEL, turn=[0, 0, 90]), sph(.045, .045, .045, .22, 1.337, .06, "#a8482a r0.3"), b(.24, .06, .01, 0, 1.415, .115, "#0b0f0e r0.3"), cyl(.04, .02, .14, 1.43, .125, AMBER, turn=flat),
    cyl(.03, .3, 0, 1.54, 0, IRON), lathe([[.02, 0], [.06, .02], [.13, .09], [.135, .1], [.125, .1], [.05, .03]], 0, 1.74, -.06, STEEL, turn=[-90, 0, 0]), sph(.07, .07, .07, 0, 1.72, -.08, "#f0f4ff r0.2 g0.5")]
fingers = [s(1.2, .03, .62, 0, .87, 0, OAK, .008), b(1.1, .1, .54, 0, .77, 0, DARK), *legs(1.16, .58, .87, IRON, .05), hit(1.16, .87, .58, 0, 0, 0), b(.24, .012, .18, -.27, .9, .06, "#2b2f31 r0.3", .004), b(.2, .003, .14, -.27, .912, .06, "#08080a r0.15"),
    b(.36, .01, .24, .1, .9, .06, "#2f3a36 r0.7", .004), b(.2, .06, .26, .44, .9, .02, PAPER, .003), cyl(.08, .05, -.5, .9, .12, STEEL), cyl(.07, .02, -.5, .935, .12, "#e6dfc8 r0.9"), cyl(.05, .4, .44, .96, -.2, BRASS), b(.42, .04, .1, .3, 1.35, -.12, DEEP, .02), b(.38, .006, .07, .3, 1.345, -.12, "#ffe2ae g2.4")]
badge = [s(.74, .84, .5, 0, 0, 0, GREEN, .02), b(.7, .06, .46, 0, 0, .0, BLACK), s(.8, .035, .62, 0, .84, .05, STEEL, .01), s(.66, .62, .42, 0, 1.03, -.02, CREAM, .03), *[b(.08, .17, .4, x, .87, -.02, CREAM) for x in (-.29, .29)], b(.5, .17, .02, 0, .87, -.2, BLACK),
    b(.54, .1, .012, 0, 1.41, .19, "#0b0f0e r0.3", .004), b(.56, .13, .004, 0, 1.18, .192, DEEP, .004), *[b(.56, .006, .006, 0, 1.1 - i * .014, .192, BLACK) for i in range(3)], cyl(.09, .04, .345, 1.155, .05, IRON, turn=[0, 0, 90]), b(.28, .006, .18, 0, .874, .24, DEEP, .003)]
badge = [({**q, "at": [q["at"][0], q["at"][1], q["at"][2] + .035]} if q["at"][1] == 1.41 else q) for q in badge]
hatch = [s(2.4, 1.02, .74, 0, 0, .05, GREEN, .01), b(2.3, .08, .7, 0, 0, .04, BLACK), s(2.5, .035, .84, 0, 1.005, .07, OAK, .01), *[s(.12, 1.5, .46, x, 1.04, -.08, GREEN, .01) for x in (-1.16, 1.16)], s(2.44, .36, .5, 0, 2.18, -.06, GREEN, .01), b(2.2, 1.14, .02, 0, 1.04, -.3, DARK),
    *[b(2.2, .02, .34, 0, y, -.14, OAK) for y in (1.44, 1.84)], hit(2.2, 1.14, .1, 0, 1.04, -.28), b(1.9, .02, .01, 0, 2.3, .19, AMBER), *[b(.7, .7, .012, x, .18, .422, DEEP, .004) for x in (-.76, 0, .76)]]
cabinet = [s(.03, 1.33, .58, x, 0, 0, GREEN, .004) for x in (-.23, .23)] + [s(.46, .02, .58, 0, 1.32, 0, GREEN, .004), s(.44, .05, .56, 0, 0, 0, BLACK), s(.46, 1.33, .02, 0, 0, -.28, GREEN), b(.24, .03, .3, .08, 1.341, .02, PAPER, .003), *carton(.22, .13, .17, -.1, 1.341, 0, 8, seed=2)]
table = [s(1.3, .035, .75, 0, .72, 0, DEEP, .01), b(1.32, .02, .77, 0, .728, 0, STEEL), *legs(1.26, .72, .72), hit(1.2, .72, .66, 0, 0, 0)]
chair = [s(.44, .035, .42, 0, .44, 0, "none"), *stored("chair_oak", .44, .92, .46, 0, 0, 0), hit(.42, .4, .03, 0, .48, -.2)]
seat1 = [{"at": [0, .478, 0], "size": [.44, .9, .44]}]
store = [*[s(2.3, .025, .46, 0, y, 0, STEEL) for y in (.12, .72, 1.32, 1.92)], *[b(.04, 2.0, .04, x, 0, z, IRON) for x in (-1.13, 1.13) for z in (-.2, .2)], hit(2.3, 1.95, .46, 0, 0, 0),
    *[q for w, h, d, x, y, z, m, t in ((.5, .34, .36, -.8, .12, 0, "#b08a58 r0.9", 0), (.42, .28, .34, -.2, .12, .02, "#a07a48 r0.9", 4), (.6, .4, .38, .6, .12, 0, "#b08a58 r0.9", -2), (.44, .3, .18, -.82, .72, 0, "#6a2a24 r0.6", 0), (.46, .32, .17, -.3, .72, .04, "#4a5a54 r0.6", 5),
        (.4, .24, .3, .25, .72, 0, "#c9b384 r0.9", 0), (.38, .36, .36, .82, .72, 0, "#a07a48 r0.9", 7), (.5, .3, .34, -.7, 1.32, 0, "#a07a48 r0.9", -3), (.34, .22, .3, -.1, 1.32, .02, "#b08a58 r0.9", 0), (.34, .2, .28, -.1, 1.54, .02, "#c9b384 r0.9", 8), (.52, .34, .36, .66, 1.32, 0, "#b08a58 r0.9", 0), (.5, .2, .34, -.6, 1.92, 0, "#c9b384 r0.9", 2), (.44, .26, .34, .3, 1.92, 0, "#a07a48 r0.9", -4)) for q in ({"#6a2a24": file_box, "#4a5a54": file_box}.get(m[:7], carton)(w, h, d, x, y + .0255, z, t, {"#6a2a24": "rust", "#4a5a54": "gray"}.get(m[:7])))],
    ]
box_ = [b(.3, .34, .16, 0, -.17, .08, "#a8482a r0.35", .015), b(.2, .015, .004, 0, .07, .162, BLACK), b(.22, .07, .003, 0, -.06, .161, CREAM),
    b(.32, .025, .18, 0, .17, .086, "#8a3a22 r0.35", .01), b(.23, .012, .02, 0, .09, .168, "#d9b25a r0.3 m0.8", .004), cyl(.024, .008, 0, -.132, .163, "#d9b25a r0.3 m0.8", turn=flat), b(.004, .012, .002, 0, -.126, .168, BLACK),
    *[cyl(.012, .006, x, y, .161, "chrome", turn=flat) for x in (-.125, .125) for y in (-.155, .14)]]
ash = [cyl(.28, .02, 0, 0, 0, IRON), cyl(.04, .6, 0, .02, 0, STEEL), lathe([[0, 0], [.05, 0], [.12, .05], [.13, .06], [.11, .055], [0, .03]], 0, .6, 0, STEEL), hit(.2, .65, .2, 0, 0, 0)]
# The painted line and the numbers on it, in the room's own coordinates.
def stripe(x0, z0, x1, z1): return b(abs(x1 - x0) + .1, .004, abs(z1 - z0) + .1, (x0 + x1) / 2, .001, (z0 + z1) / 2, AMBER)
line = [stripe(-15.0, 0, -19.0, 0), stripe(-16.0, .1, -16.0, 8.4), stripe(-18.6, 8.4, -16.1, 8.4), stripe(-17.3, -.1, -17.3, -11.0), stripe(-18.8, -8.6, -17.4, -8.6), stripe(-17.2, -9.6, -13.9, -9.6)]
stops = [(-18.6, .0), (-18.3, 8.4), (-18.2, -5.0), (-17.3, -2.9), (-17.6, -11.0), (-18.6, -8.6), (-14.0, -9.6)]
line += [stripe(-18.2, -5.0, -17.4, -5.0)] + [cyl(.46, .004, x, .003, z, DEEP) for x, z in stops] + [cyl(.4, .002, x, .0065, z, CREAM) for x, z in stops]

PROPS = {
    "sec_intake_board": prop(board, script="security/intake/intake"), "sec_intake_serving": prop(serving, script="security/intake/serving"),
    "sec_intake_ticket": prop(ticket, script="security/intake/ticket"), "sec_intake_bench": prop(bench, seats=seats3), "sec_intake_counter": prop(counter, script="security/intake/form"),
    "sec_intake_xray": prop(xray, script="security/intake/xray"), "sec_intake_arch": prop(arch, script="security/intake/arch"), "sec_intake_dish": prop(dish, script="security/intake/dish"),
    "sec_intake_rope_short": prop(rope(.8)), "sec_intake_rope_long": prop(rope(1.2)), "sec_intake_chart": prop(chart, script="security/intake/chart"), "sec_intake_camera": prop(camera, script="security/intake/camera"),
    "sec_intake_fingers": prop(fingers, script="security/intake/fingers"), "sec_intake_badge": prop(badge, script="security/intake/badge"), "sec_intake_hatch": prop(hatch, script="security/intake/hatch"),
    "sec_intake_files": prop(cabinet, script="security/intake/drawers"), "sec_intake_table": prop(table), "sec_intake_chair": prop(chair, seats=seat1), "sec_intake_store": prop(store),
    "sec_intake_suggestions": prop(box_, script="radio/break_look"), "sec_intake_ash": prop(ash), "sec_intake_print": prop([], script="security/intake/print"), "sec_intake_line": prop(line, script="security/intake/line"),
}
sign = lambda n, w=.9: {"plate": n, "measure": w}
poster = lambda n, h=.9: {"poster": n, "measure": h}
doc = lambda text, up=False, **k: {"text": "security_intake/" + text, **({"standing": True, "fixed": True} if up else {}), **k}
SP = "sec_intake_print"
PLACES = [
    P("intake_line", "sec_intake_line", 0, 0),
    west("intake_board", "sec_intake_board", 0, .03, y=2.5), west("intake_sign", SP, 0, 0, y=3.27, **sign(0, 1.7)), west("intake_ticket", "sec_intake_ticket", 0, .22), west("intake_sign_ticket", SP, 0, 0, y=1.74, **sign(1, .8)),
    P("intake_serving", "sec_intake_serving", -17.3, 1.7, 0, y=2.93),
    P("intake_bench_1", "sec_intake_bench", -17.6, 3.5, 180), P("intake_bench_2", "sec_intake_bench", -17.6, 4.9, 180), P("intake_ash", "sec_intake_ash", -18.95, 3.45),
    west("intake_counter", "sec_intake_counter", 8.4, .37), west("intake_sign_form", SP, 8.4, 0, y=2.75, **sign(2, 1.1)),
    west("intake_how", "document", 9.35, .3, y=1.033, **doc("how")),
    west("intake_xray", "sec_intake_xray", -5.0, .5), west("intake_sign_bags", SP, -5.0, 0, y=2.45, **sign(3, 1.0)), west("intake_poster_line", SP, -2.2, 0, y=2.25, **poster(5, .95)),
    P("intake_arch", "sec_intake_arch", -17.3, -4.2), P("intake_rope_west", "sec_intake_rope_short", -18.4, -4.2), P("intake_rope_east", "sec_intake_rope_long", -16.02, -4.2), P("intake_dish", "sec_intake_dish", -16.1, -3.75),
    curve("intake_sign_arch", SP, 13, 0, .2, y=2.05, **sign(4, 1.0)),
    north("intake_chart", "sec_intake_chart", -17.6, .012), P("intake_camera", "sec_intake_camera", -17.6, -12.0, 0), north("intake_sign_face", SP, -17.6, 0, y=2.75, **sign(5, .9)), north("intake_poster_face", SP, -16.1, 0, y=1.7, **poster(1, .95)),
    west("intake_fingers", "sec_intake_fingers", -8.6, .33), west("intake_sign_fingers", SP, -8.6, 0, y=2.05, **sign(6, .9)), west("intake_card_rules", "document", -9.75, .012, y=1.6, **doc("fingers", True)),
    curve("intake_badge", "sec_intake_badge", 14, .28, -.5), curve("intake_sign_badge", SP, 14, 0, -.5, y=2.1, **sign(7, .9)), curve("intake_poster_eye", SP, 14, 0, .85, y=1.75, **poster(0, 1.0)),
    # Further questions, in the north tail
    P("intake_table", "sec_intake_table", -10.3, -13.2, 0), P("intake_chair_1", "sec_intake_chair", -10.3, -13.9, 0), P("intake_chair_2", "sec_intake_chair", -10.3, -12.45, 180),
    P("intake_table_lamp", "desk_lamp", -10.8, -13.3, 20, y=.755), P("intake_questions", "document", -10.2, -13.25, 0, y=.757, **doc("questions")), north("intake_sign_questions", SP, -10.3, 0, y=2.1, **sign(9, 1.0)),
    north("intake_files_1", "sec_intake_files", -13.0, .31, labels="A - F|G - L|M - S|T - Z", lines="The drawer has visitor cards from A to F.|The drawer has visitor cards from G to L.|The drawer has visitor cards from M to S.|The drawer has visitor cards from T to Z."),
    north("intake_files_2", "sec_intake_files", -12.5, .31, labels="1972|1973|1974|OTHER", lines="The drawer has the forms from 1972.|The drawer has the forms from 1973.|The drawer has the forms from this year.|The drawer has rubber bands and paper clips in it."),
    north("intake_plant", "tall_plant", -14.1, .45),
    # Lost property, and the south tail
    south("intake_hatch", "sec_intake_hatch", -16.4, .34), south("intake_sign_lost", SP, -16.4, -.0, y=2.85, **sign(8, 1.2)), south("intake_poster_lost", SP, -14.2, 0, y=1.75, **poster(2, .95)), P("intake_ledger", "document", -15.75, 14.12, 188, y=1.043, **doc("ledger")),
    south("intake_store_1", "sec_intake_store", -11.9, .26), south("intake_store_2", "sec_intake_store", -9.3, .26), P("intake_bench_3", "sec_intake_bench", *[rn(v) for v in ((14.61 + .34) * cos(radians(135)), (14.61 + .34) * sin(radians(135)))], -45),
    curve("intake_poster_phone", SP, 9, 0, 1.2, y=1.8, **poster(7, .9)), curve("intake_notice", "document", 10, .012, -.6, y=1.6, **doc("rules", True)), curve("intake_poster_look", SP, 10, 0, .5, y=1.75, **poster(0, .9)),
    curve("intake_suggestions", "sec_intake_suggestions", 11, 0, -.2, y=1.3, prompt="Read a suggestion", lines="\"Please put more benches by the form desk.\"|\"The pens on the counter are dry.\"|\"Could the clock be moved where we can see it?\"", spot=[0, 0, .1], reach=[.34, .4, .2], noise="page"),
    west("intake_clock", "wall_clock", 5.7, .0, y=2.6), P("intake_plant_2", "tall_plant", -19.35, 12.6), curve("intake_bin", "waste_bin", 11, .2, .9),
]
LIGHTS = [Lt("intake_chart_light", -17.6, -13.0, 3.5, (.4, .2), .9, 4.0, "#f0f4ff"), Lt("intake_hatch_light", -16.4, 13.2, 3.55, (.9, .2), .7, 4.0, "#ffd9a0"),
    Lt("intake_badge_light", -13.7, -8.2, 3.55, (.5, .2), .8, 4.0, "#ffe6bc"), Lt("intake_store_light", -10.8, 13.2, 3.55, (.9, .2), .8, 4.5, "#ffd9a0"), Lt("intake_questions_light", -11.8, -12.6, 3.55, (.9, .2), .5, 4.0, "#ffd9a0")]
VIEWS = [V("intake_door", 47, -14.9, 0, 90), V("intake_wait", 47, -15.3, 5.8, 35), V("intake_form", 47, -16.6, 7.4, 105, -8), V("intake_hatch", 47, -15.2, 10.8, 155, -4), V("intake_south", 47, -14.0, 12.6, -120, -4),
    V("intake_xray", 47, -15.9, -3.0, 70, -10), V("intake_arch", 47, -17.0, -1.2, 5, -6), V("intake_face", 47, -16.4, -10.0, 15, -6), V("intake_fingers", 47, -17.2, -7.6, 105, -14), V("intake_badge", 47, -14.6, -10.6, -145, -8), V("intake_questions", 47, -13.3, -11.4, -55, -10),
    V("intake_use_form", 47, -18.5, 8.4, 90, -40, station="Generated/Props/IntakeCounter/Station", use=True), V("intake_use_xray", 47, -18.2, -5.0, 90, 0, station="Generated/Props/IntakeXray/Station", use=True), V("intake_use_fingers", 47, -18.5, -8.6, 90, -40, station="Generated/Props/IntakeFingers/Station", use=True)]
