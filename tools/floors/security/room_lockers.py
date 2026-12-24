"""The guards' locker room, northeast on storey 0: lockers, caps and jackets, a
boot polisher, flashlights and keys. It also writes data/security/lockers.json.
"""
from math import cos, pi, sin
from floor_kit import *
from base import V
from room_intake import AMBER, BLACK, BRASS, CREAM, DARK, DEEP, GREEN, IRON, LINO, OAK, PAPER, STEEL, curve, east, flat, legs, north, poster, says, save, sign, thing

RED = "#a8482a r0.35"; NAVY = "#1d2a36 r0.85"; GLASS = "#0c1213 r0.06 m0.85"
doc = lambda text, up=False, **k: {"text": "security_lockers/" + text, **({"standing": True, "fixed": True} if up else {}), **k}
peak = [[rn(sin(-1.25 + i * 2.5 / 12) * .098), rn(cos(-1.25 + i * 2.5 / 12) * .152 - .03)] for i in range(13)] + [[.07, .03], [-.07, .03]]


def cap(title, felt, band, lines):
    boxes = [lathe([[0, 0], [.104, 0], [.106, .004], [.1, .05], [.128, .078], [.124, .088], [.06, .098], [0, .1]], 0, 0, 0, felt), lathe([[.1065, 0], [.108, .003], [.1045, .034], [.102, .036]], 0, .004, 0, band),
        {**prism(peak, .004, 0, 0, 0, BLACK), "at": [0, -.055, .092], "turn": [96, 0, 0]}, b(.036, .042, .004, 0, .034, .107, BRASS, .0015), *[sph(.012, .012, .012, x, .012, .076, BRASS) for x in (-.076, .076)]]
    return thing(title, [.26, .11, .28], boxes, verb="Tip it", lines=lines, sound="rustle", metal=False, pose=[0, .094, .012, 5, 180, 0], put="rustle")
def jacket(title, size, lines):
    sleeve = lambda x: tube([[x * .2, .74, 0], [x * .27, .5, .01], [x * .28, .2, .03]], .055, NAVY)
    boxes = [prism([[-.2, 0], [.2, 0], [.2, .55], [.23, .72], [.08, .8], [-.08, .8], [-.23, .72], [-.2, .55]], .13, 0, 0, 0, NAVY), sleeve(-1), sleeve(1), *[cyl(.018, .006, 0, .16 + i * .13, .068, BRASS, turn=flat) for i in range(5)], *[b(.11, .012, .012, x, .27, .066, "#16202a r0.9") for x in (-.11, .11)],
        b(.06, .06, .003, .1, .53, .066, BRASS, .001), prism([[-.08, .1], [0, 0], [.08, .1]], .012, 0, .69, .064, PAPER), tube([[-.16, 0, 0], [0, .07, 0], [.16, 0, 0]], .007, OAK, 0, .77, 0), tube([[0, 0, 0], [0, .05, 0], [.022, .075, 0], [0, .098, 0], [-.02, .08, 0]], .004, STEEL, 0, .83, 0, 6)]
    return thing(title, [.52, .9, .16], boxes, verb="Try it on", lines=lines, sound="rustle", metal=False, pose=[.12, -.72, -.8, 0, 20, 0])
def key(x): return [cyl(.02, .003, x, 0, 0, BRASS), b(.005, .003, .04, x, 0, .028, BRASS), b(.012, .003, .005, x + .006, 0, .043, BRASS)]
def ring(title, tag, lines): return thing(title, [.07, .03, .1], [tube([[.02 * cos(i * pi / 6), 0, .02 * sin(i * pi / 6)] for i in range(13)], .002, STEEL, 0, .004, -.025, 6), *[{**q, "turn": [0, t, 0]} for t in (-14, 14) for q in key(t * .0009)], b(.03, .003, .036, .0, .006, .012, RED, .001)], words=[says(tag, .014, [0, .0105, .012], "#f2efe4", "sign", [-90, 0, 0])], verb="Jingle", lines=lines, sound="penthouse_study_key", metal=True, put="penthouse_study_key", pose=[.12, -.15, -.32, 40, 0, 0])
lights = {"title": "Flashlight", "size": [.06, .06, .26], "kind": "flashlight", "put": "security_lockers_click", "boxes": [cyl(.036, .17, 0, -.055, .03, "#15171a r0.35 m0.4", turn=flat), cyl(.06, .06, 0, 0, -.09, "#15171a r0.35 m0.4", turn=flat), cyl(.05, .004, 0, .028, -.121, "#cfd6d2 r0.1", turn=flat), b(.012, .006, .026, 0, .047, -.03, "#8c2f22 r0.4")]}

things = {
    "flashlight": lights,
    "cap_day": cap("Guard's cap", "#1d2a36 r0.85", "#e0a040 r0.6", ["You salute. Somewhere, a screen salutes back.", "It fits. It was already the right size."]),
    "cap_night": cap("Night cap", "#16181c r0.85", "#2a4a40 r0.6", ["The lining is still warm.", "Inside it, in ink: IF FOUND, KEEP WALKING."]),
    "cap_small": cap("Small cap", "#1d2a36 r0.85", "#a8482a r0.6", ["A size too small. Your thoughts are neater.", "It belonged to somebody careful."]),
    "jacket_day": jacket("Day jacket", 0, ["It fits. The name inside is yours, spelled wrong.", "A ticket in the pocket: number 47."]),
    "jacket_night": jacket("Night jacket", 1, ["Heavier than the day one. There is more in the pockets.", "Peppermints. A whistle. A list of doors that were open."]),
    "jacket_spare": jacket("Spare jacket", 2, ["Nobody has worn this. It has elbows anyway.", "It still has the pins in it."]),
    "whistle": thing("Whistle", [.05, .035, .06], [cyl(.028, .02, 0, 0, 0, BRASS, turn=[0, 0, 90]), b(.018, .012, .04, 0, .014, .018, BRASS, .003), tube([[.0, 0, 0], [.004, .008, -.012], [0, .012, -.02]], .002, STEEL, 0, .012, -.01)], verb="Blow", lines=["Sharp. Forty-nine floors of silence, listening.", "Something answered, very low down."], sound="hotel_odd_whistle", metal=True),
    "thermos": thing("Thermos", [.09, .27, .09], [cyl(.08, .2, 0, 0, 0, DEEP), cyl(.083, .02, 0, .16, 0, STEEL), cyl(.07, .06, 0, .2, 0, CREAM)], verb="Drink", lines=["Soup. Still hot. Whose shift was this?", "Hotter."], sound="slurp", metal=True),
    "polish": thing("Tin of polish", [.09, .03, .09], [cyl(.085, .024, 0, 0, 0, BLACK), cyl(.087, .008, 0, .018, 0, RED)], words=[says("BLACK OX", .012, [0, .0275, 0], "#f2efe4", "sign", [-90, 0, 0])], verb="Sniff", lines=["Turpentine and Sunday evenings."], sound="lid"),
    "notebook": thing("Guard's notebook", [.1, .02, .15], [b(.09, .014, .14, 0, 0, 0, BLACK, .003), b(.085, .01, .136, .003, .002, 0, PAPER)], verb="Read", lines=["\"All quiet. All quiet. All quiet. Quieter.\"", "\"Waved at camera 9. It did not wave back. Good.\"", "\"Somebody has my handwriting.\""], sound="page", metal=False),
    "photo": thing("Framed photograph", [.16, .2, .04], [b(.15, .19, .012, 0, 0, 0, OAK, .003, [-8, 0, 0]), b(.12, .16, .002, 0, .015, .007, "#c8b88a r0.5", None, [-8, 0, 0]), b(.12, .05, .002, 0, .016, .0085, "#6a5a3c r0.6", None, [-8, 0, 0]), *[b(.012, .04, .002, -.04 + i * .02, .04, .0095 - .001, "#3a3428 r0.7", None, [-8, 0, 0]) for i in (0, 1, 3, 4)]], verb="Look closer", lines=["The night watch, in a row. There is a gap, as if for one more.", "They are all looking at the gap."], sound="clink", metal=False),
    "orange": thing("Orange", [.08, .08, .08], [sph(.078, .074, .078, 0, 0, 0, "#d87a20 r0.6"), b(.008, .006, .008, 0, .072, 0, "#3f5a2a r0.8")], verb="Peel", gone=True, lines=["It smells of somewhere with weather.", "Sweet.", "The last piece. You kept the seed without meaning to."], sound="bite", metal=False),
    "boots": thing("Pair of boots", [.26, .2, .3], [q for x in (-.065, .065) for q in (b(.09, .015, .27, x, 0, .01, BLACK, .005), b(.085, .06, .25, x, .015, .015, "#1c1815 r0.2", .025), b(.085, .14, .1, x, .055, -.06, "#1c1815 r0.2", .025))], verb="Look", lines=["Shined until they give the light back.", "Laced, from the inside."], sound="thud", metal=False),
    "umbrella": thing("Wet umbrella", [.07, .07, .5], [cyl(.05, .36, 0, -.145, .03, "#2a4a40 r0.7", turn=flat), cyl(.012, .5, 0, -.215, 0, STEEL, turn=flat), cyl(.03, .08, 0, -.005, .22, OAK, turn=flat)], verb="Shake", lines=["Seawater.", "There is sand in it."], sound="rustle"),
    "keys_cells": ring("Ring of cell keys", "1-88", ["Eighty-eight doors. The cells have none. They kept the keys.", "One is warm."]),
    "keys_roof": ring("Roof keys", "ROOF", ["Two keys, for going up and for having been up.", "The tag says: ask the sky first."]),
    "keys_eye": ring("Keys to the Eye", "EYE", ["It is never locked. The keys are for your peace of mind."]),
    "keys_spare": ring("Spare keys", "?", ["Nobody knows. Nobody has found the door.", "The door has been looking too."]),
}
top = 1.58; low = .1
def locker(items, note, **k): return {"things": items, "note": note, **k}
L = "lockers/"
shelves = {
    "okoro": locker([[L + "thermos", [-.08, top, .02], 0], [L + "boots", [0, low, .02], 0]], "A drawing of this building by a child. Every window has a face."),
    "bell": locker([[L + "cap_night", [0, top, -.02], 0], [L + "notebook", [.06, low, .05], 20]], "A calendar with every night crossed out, including tonight."),
    "finch": locker([[L + "photo", [0, top, -.03], 0], [L + "umbrella", [-.1, low, -.02], 0]], "Coat gone, shoes gone. The hanger is still swinging."),
    "marsh": locker([[L + "polish", [.07, top, .05], 0], [L + "boots", [0, low, .02], 0]], "Eleven left shoelaces, coiled and labeled."),
    "dunn": locker([[L + "whistle", [-.06, top, .06], 0], [L + "notebook", [.08, top, .03], -12]], "A mirror, turned to the wall. A note: it blinks."),
    "vance": locker([[L + "cap_small", [0, top, -.02], 0], [L + "orange", [0, low, .02], 0]], "Very tidy. A smell of oranges."),
    "vacant": locker([], "Empty. Someone has polished the inside."),
    "you": locker([[L + "cap_day", [0, top, -.02], 0], [L + "flashlight", [0, low + .02, .03], 90]], "Your size in everything. The dust says it has been waiting."),
    "spare": locker([[L + "thermos", [.08, low, .03], 0]], "Soup thermoses, retired. One is left."),
    "ivy": locker([], "A window. No. It is only very clean.", changing=[[L + "orange", [.02, top, .03], 0], [L + "umbrella", [-.08, top, 0], 60], [L + "notebook", [0, top, .03], 10], [L + "keys_spare", [0, top, .06], 0], [L + "photo", [0, top, -.02], 0]]),
    "caps": {"things": [[L + "cap_day", [-.75, 1.62, .02], 0], [L + "cap_night", [-.3, 1.62, .02], 0], [L + "cap_small", [.15, 1.62, .02], 0], [L + "cap_day", [.6, 1.62, .02], 0], [L + "jacket_day", [-.7, .58, .0], 0], [L + "jacket_night", [-.1, .58, .0], 0], [L + "jacket_spare", [.5, .58, .0], 0]]},
    "lights": {"things": [[L + "flashlight", [(i - 1.5) * .19, .075, .02], 55] for i in range(4)]},
    "boots": {"things": [[L + "boots", [x, y, 0], 0] for y in (.14, .56) for x in (-.72, -.36, 0, .36, .72) if (x, y) != (.36, .56)]},
    "kit": {"things": [[L + "whistle", [-.45, .86, .1], 20], [L + "polish", [-.2, .86, .15], 0], [L + "notebook", [.1, .86, .12], -8], [L + "thermos", [.45, .86, 0], 0]]},
    "keys": {"things": [[L + k, [x, y, -.02], 0] for k, x, y in (("keys_cells", -.12, .36), ("keys_roof", .12, .36), ("keys_eye", -.12, .12), ("keys_spare", .12, .12))], "note": "Forty hooks and four rings. The other hooks are worn too."},
}
save("lockers", {"things": things, "shelves": shelves})

# Furniture -----------------------------------------------------------------------
shell = [s(.012, 1.95, .48, x, .05, 0, GREEN) for x in (-.204, .204)] + [s(.42, .015, .48, 0, 1.985, 0, GREEN), s(.42, .05, .46, 0, .04, 0, GREEN), s(.42, 1.95, .012, 0, .05, -.234, DEEP), s(.4, .012, .42, 0, 1.56, -.01, GREEN), b(.4, .05, .42, 0, 0, 0, BLACK), b(.02, .02, .05, 0, 1.46, -.2, STEEL), s(.42, .06, .02, 0, 1.94, .235, GREEN), hit(.4, 1.9, .06, 0, .05, -.21)]
bench = [s(2.2, .04, .32, 0, .42, 0, OAK, .012), *[q for x in (-.85, .85) for q in (b(.05, .42, .05, x, 0, 0, IRON), b(.05, .03, .3, x, 0, 0, IRON), b(.05, .03, .28, x, .39, 0, IRON))], hit(2.1, .42, .24, 0, 0, 0)]
bench_seats = [{"at": [x, .465, 0], "size": [.6, .8, .4]} for x in (-.7, 0, .7)]
rail = [s(2.3, .03, .3, 0, 1.59, 0, OAK, .008), tube([[-1.05, 0, 0], [1.05, 0, 0]], .014, STEEL, 0, 1.5, 0), *[b(.03, .2, .26, x, 1.4, -.01, IRON) for x in (-1.08, 1.08)], b(2.3, .1, .02, 0, 1.8, -.14, OAK, .005), *[cyl(.018, .1, -.75 + i * .45, 1.79, -.1, BRASS, turn=flat) for i in range(4)], hit(2.3, .1, .3, 0, 1.55, 0)]
mirror = [b(1.06, 1.96, .03, 0, .0, 0, OAK, .008), b(.96, 1.86, .006, 0, .05, .016, GLASS), *[b(.05, .05, .012, x, y, .018, BRASS, .003) for x in (-.46, .46) for y in (.03, 1.88)], b(.96, .012, .008, 0, .9, .018, "#4a5a54 r0.6")][:-1]
polisher = [s(.66, .16, .44, 0, 0, 0, DEEP, .02), b(.68, .025, .46, 0, .15, 0, STEEL, .006), s(.66, .74, .14, 0, .16, -.14, DEEP, .02), b(.6, .3, .012, 0, .5, -.066, CREAM, .004), s(.66, .1, .34, 0, .88, -.04, DEEP, .03), *[b(.03, .12, .12, x, .2, .02, STEEL) for x in (-.3, 0, .3)], tube([[-.28, 0, 0], [.28, 0, 0]], .012, "chrome", 0, .27, .12), b(.22, .02, .01, 0, .6, -.058, AMBER)]
lamps = [s(.8, .035, .3, 0, 0, 0, DEEP, .008), b(.8, .36, .03, 0, 0, -.14, DEEP, .008), *[b(.07, .04, .18, (i - 1.5) * .19, .035, .02, BLACK, .008, [0, 55, 0]) for i in range(4)], *[cyl(.014, .008, (i - 1.5) * .19, .25, -.12, "#7fe0a0 g1.8" if i != 2 else "#e0a040 g1.8", turn=flat) for i in range(4)], *[b(.05, .16, .06, x, -.16, -.1, IRON) for x in (-.34, .34)], b(.5, .05, .004, 0, .29, -.123, CREAM)]
table = [s(1.4, .035, .7, 0, .82, 0, OAK, .01), *legs(1.36, .66, .82), s(1.3, .025, .6, 0, .25, 0, OAK, .006), hit(1.3, .82, .6, 0, 0, 0), b(1.2, .004, .5, 0, .856, 0, "#2a4a40 r0.95"), *[b(.32, .2, .3, x, .275, 0, m, .01) for x, m in ((-.4, "#b08a58 r0.9"), (.05, "#8a9a86 r0.9"))], *[b(.3, .035, .3, .45, .275 + i * .036, 0, m, .01) for i, m in enumerate((NAVY, "#e6dfc8 r0.9", NAVY, NAVY))]]
keybox = [s(.012, .62, .13, x, 0, 0, GREEN) for x in (-.264, .264)] + [s(.54, .012, .13, 0, y, 0, GREEN) for y in (0, .608)] + [s(.54, .62, .01, 0, 0, -.06, CREAM), *[cyl(.008, .03, -.21 + i * .06, .1 + j * .12, -.045, BRASS, turn=flat) for i in range(8) for j in range(5)], *[b(.14, .012, .06, x, y, -.02, DEEP) for x in (-.12, .12) for y in (.108, .348)]]
clock = [s(.36, .46, .24, 0, 0, 0, OAK, .015), cyl(.25, .012, 0, .284, .124, "#efe6cc r0.5", turn=flat), cyl(.27, .008, 0, .286, .12, BRASS, turn=flat), *[b(.008, .022, .002, .1 * sin(i * pi / 6), .279 + .1 * cos(i * pi / 6), .131, BLACK, None, [0, 0, -30 * i]) for i in range(12)], b(.16, .05, .03, 0, .07, .125, BLACK, .006), tube([[0, 0, 0], [.06, -.01, .04], [.06, -.04, .09]], .009, "chrome", .16, .12, .08), sph(.03, .03, .03, .22, .065, .155, RED), s(.2, .4, .05, .42, -.06, 0, OAK, .006), b(.17, .12, .05, .42, -.03, .02, DARK, .004)]
hamper = [lathe([[0, 0], [.22, 0], [.26, .62], [.27, .66], [.25, .66], [.21, .03], [0, .03]], 0, 0, 0, "#a8905c r0.95"), b(.34, .12, .3, 0, .55, 0, "#e6dfc8 r0.95", .05, [0, 20, 6]), b(.2, .08, .2, .08, .62, .06, NAVY, .035, [0, 45, 0]), hit(.44, .62, .44, 0, 0, 0)]
feet = [q for x, m in ((-.12, 1), (.12, -1)) for q in (sph(.1, .004, .2, x, .0, -.02, AMBER), sph(.07, .004, .08, x, .0, .14, AMBER))] + [b(1.0, .003, .05, 0, 0, .28, AMBER)]
# Boots waiting for their guards, with folded towels on top.
rack = [*[s(1.9, .025, .36, 0, y, 0, OAK, .006) for y in (.115, .535, .955)], *[b(.04, 1.4, .04, x, 0, z, IRON) for x in (-.95, .95) for z in (-.16, .16)], hit(1.9, 1.3, .04, 0, 0, -.17), b(1.86, .03, .02, 0, 1.36, -.16, IRON),
    *[b(.34, .045, .28, x, .98 + i * .046, 0, m, .014, [0, (i * 5 + n * 3) % 7 - 3, 0]) for n, (x, c) in enumerate(((-.7, 4), (-.3, 6), (.12, 3), (.68, 5))) for i, m in enumerate(["#e6dfc8 r0.95", "#c9d6cc r0.95", "#e6dfc8 r0.95", "#c8702c r0.95", "#e6dfc8 r0.95", "#c9d6cc r0.95"][:c])]]
S_ = "security/intake/"
PROPS = {
    "sec_lockers_locker": prop(shell, script=S_ + "cabinet"), "sec_lockers_bench": prop(bench, seats=bench_seats), "sec_lockers_rail": prop(rail, script=S_ + "shelf_prop"), "sec_lockers_mirror": prop(mirror, script="radio/break_look"),
    "sec_lockers_polisher": prop(polisher, script="security/lockers/polisher"), "sec_lockers_lights": prop(lamps, script=S_ + "shelf_prop"), "sec_lockers_table": prop(table, script=S_ + "shelf_prop"), "sec_lockers_keys": prop(keybox, script=S_ + "cabinet"),
    "sec_lockers_clock": prop(clock, script="security/lockers/punch_clock"), "sec_lockers_hamper": prop(hamper, script="radio/break_look"), "sec_lockers_feet": prop(feet), "sec_lockers_rack": prop(rack, script=S_ + "shelf_prop"),
}
SP = "sec_intake_print"
row = [("okoro", "OKORO"), ("bell", "BELL"), ("finch", "FINCH"), ("marsh", "MARSH"), ("dunn", "DUNN"), ("vance", "VANCE"), ("vacant", "VACANT"), ("you", "YOU"), ("spare", "SPARE"), ("ivy", "IVY")]
PLACES = [
    P("lockers_sign", SP, 15.9, -4.49, 0, y=2.38, **sign(11, .95)),
    *[east(f"lockers_{id}", "sec_lockers_locker", -5.75 - i * .422, .25, door=[.396, 1.84, .018], at=[0, 1.01, .245], label=name, vents=True, shelf="lockers/" + id, title=f"locker marked {name}", note_at=[0, .9, -.17], material=GREEN if i % 2 == 0 else "#567364 r0.45 m0.2") for i, (id, name) in enumerate(row)],
    P("lockers_bench_1", "sec_lockers_bench", 17.9, -7.65, 90), curve("lockers_bench_2", "sec_lockers_bench", 20, .4), curve("lockers_poster_line", SP, 20, 0, 0, y=1.75, **poster(6, 1.0)),
    north("lockers_mirror", "sec_lockers_mirror", 18.4, .02, y=.25, prompt="Look in the mirror", lines="It is mostly dark in there.|You look well. It is hard to be sure who said so.|Behind you, the lockers. All of them are shut.", spot=[0, .95, .05], reach=[.96, 1.8, .06]), P("lockers_feet", "sec_lockers_feet", 18.4, -13.6, 180, y=.002),
    north("lockers_polisher", "sec_lockers_polisher", 17.0, .24), north("lockers_poster_shine", SP, 17.0, 0, y=1.75, **poster(3, 1.0)), north("lockers_mirror_note", "document", 17.72, .012, y=1.6, **doc("inspection", True)),
    north("lockers_rail", "sec_lockers_rail", 14.6, .17, shelf="lockers/caps"), north("lockers_sign_caps", SP, 14.6, 0, y=2.35, **sign(13, .9)),
    north("lockers_rack", "sec_lockers_rack", 10.9, .21, shelf="lockers/boots"), north("lockers_poster_moon", SP, 9.2, 0, y=1.75, **poster(5, 1.0)),
    curve("lockers_lights", "sec_lockers_lights", 22, .16, 0, y=1.05, shelf="lockers/lights"), curve("lockers_sign_lights", SP, 22, 0, 0, y=1.75, **sign(15, .8)),
    curve("lockers_keys", "sec_lockers_keys", 21, .07, .4, y=1.15, door=[.53, .61, .015], at=[0, .31, .074], title="key cabinet", label="KEYS", shelf="lockers/keys", note_at=[0, .5, -.04], material=GREEN), curve("lockers_sign_keys", SP, 21, 0, .4, y=2.05, **sign(12, .8)), curve("lockers_poster_eye", SP, 21, 0, -.75, y=1.75, **poster(0, 1.0)),
    P("lockers_table", "sec_lockers_table", 14.4, -10.6, 0, shelf="lockers/kit"), P("lockers_log", "document", 14.62, -10.78, 6, y=.862, **doc("log")),
    P("lockers_clock", "sec_lockers_clock", 17.5, -4.83, 180, y=1.2), P("lockers_orders", "document", 18.5, -4.712, 180, y=1.6, **doc("orders", True)), P("lockers_time", "wall_clock", 19.0, -4.7, 180, y=2.6),
    P("lockers_hamper", "sec_lockers_hamper", 19.4, -10.55, 0, prompt="Look in the hamper", lines="Caps, a shirt, one glove.|The other glove is downstairs. It is always the other one.", spot=[0, .62, 0], reach=[.5, .2, .5], noise="rustle"), P("lockers_bin", "waste_bin", 12.9, -14.4),
]
LIGHTS = [Lt("lockers_mirror_light", 18.4, -14.2, 2.75, (.8, .12), .6, 3.5, "#ffe6bc", panel=False), Lt("lockers_table_light", 14.4, -10.6, 3.6, (.4, .4), .6, 4.5, "#ffd9a0"), Lt("lockers_rack_light", 10.4, -13.2, 3.55, (.9, .2), .8, 4.5, "#ffd9a0")]
VIEWS = [V("lockers_door", 47, 15.9, -5.4, -20, -4), V("lockers_row", 47, 17.0, -9.6, -65, -6), V("lockers_north", 47, 16.6, -11.8, -12, -6), V("lockers_caps", 47, 14.6, -12.5, 0, -4), V("lockers_curve", 47, 15.2, -8.6, 75, -8), V("lockers_table", 47, 14.5, -9.4, 5, -24), V("lockers_clock", 47, 17.6, -6.4, 180, -6), V("lockers_tail", 47, 12.8, -12.4, 65, -8), V("lockers_lights", 47, 14.4, -7.6, 75, -14),
    V("lockers_use_polisher", 47, 17.0, -13.6, 0, -40, station="Generated/Props/LockersPolisher/Station", use=True)]
