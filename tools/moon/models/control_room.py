#!/usr/bin/env python3
"""Sculpts the machines and furniture of the moon base's control room, as art/models/moon_control/*.glb.

  python3 tools/moon/models/control_room.py [NAME...] [--look]     All of them, or some; --look draws each

The working parts (switches that move, needles, reels) are in parts.glb and put on by the scripts in
game/props/moon/control_*.gd, so what stands around them here must keep its place.
"""
import random

from control_parts import *

MADE = {}
PANEL = ((0, .93, -.028), (-41.25, 0, 0)) # As PANEL_AT and PANEL_LEAN in control_deck.gd
TURRET = ((0, 1.194, -.2195), (-8, 0, 0))


def model(make):
    MADE[make.__name__] = make
    return make


def softened(outline, r, steps=4):
    """An outline with its corners rounded. `r` may be a list, one for each corner."""
    made, n = [], len(outline)
    for i, p in enumerate(outline):
        by = r[i] if isinstance(r, (list, tuple)) else r
        a, b = outline[i - 1], outline[(i + 1) % n]
        if by <= 0:
            made.append(p)
            continue
        la, lb = math.dist(p, a), math.dist(p, b)
        by = min(by, la * .45, lb * .45)
        s, e = [(p[0] + (q[0] - p[0]) * by / l, p[1] + (q[1] - p[1]) * by / l) for q, l in ((a, la), (b, lb))]
        for k in range(steps + 1):
            t = k / steps
            made.append(tuple((1 - t) ** 2 * s[j] + 2 * t * (1 - t) * p[j] + t * t * e[j] for j in (0, 1)))
    return made


def side(outline, wide, color, x=0, r=.004):
    """A shape seen from the side, as (z, y), and as wide as said."""
    return cut_out(outline, wide, color, (x, 0, 0), (0, -90, 0), r=r)


def drawer(w, h, color=SAGE, text="", pull="bar", at=(0, 0, 0), kind="plate"):
    """A drawer's front with a pull and a card holder."""
    made = [cut_out(rounded(w, h, .006, steps=2), .018, color, (0, 0, .009), r=.003)]
    if pull == "bar":
        made += put(handle(min(.13, w * .5), .026, .0045), (0, -h * .06 if text else 0, .018))
    elif pull == "cup":
        made += [lathe([(.026, 0), (.026, .004), (.022, .014), (.012, .02), (0, .021)], AL, (0, -h * .1, .018), (90, 0, 0), 20)]
    if text:
        wide = min(w * .6, .11)
        made += put([cut_out(rounded(wide + .01, .026, .002, steps=1), .003, AL, (0, 0, .0015), r=.0008), *words(kind, text, wide, .018, (0, 0, .0034))], (0, h * .29 if h > .13 or pull == "cup" else h * .24, .018))
    return put(made, at)


# --- The parts scripts move

def big_knob(r=.046):
    grip = [(r * (1 if i % 4 < 2 else .94) * math.cos(math.tau * i / 72), r * (1 if i % 4 < 2 else .94) * math.sin(math.tau * i / 72)) for i in range(72)]
    return [lathe([(r * 1.3, 0), (r * 1.3, .003), (r * 1.05, .008)], AL, turn=(90, 0, 0), sides=48), cut_out(grip, .030, CHAR, (0, 0, .023), r=.002), lathe([(r * .78, 0), (r * .76, .001), (r * .30, .001), (r * .28, -.001), (0, -.001)], AL, (0, 0, .0385), (90, 0, 0), 40),
            lathe([(.011, -.004), (.010, -.002), (.004, -.005), (0, -.006)], DEEP, (r * .52, 0, .0405), (90, 0, 0), 20), box((.004, r * .3, .001), (0, r * .78, .038), "moon_enamel #f2f1e8")]


@model
def parts():
    pointer = [cut_out([(-.0009, -.007), (.0009, -.007), (.0005, .0455), (-.0005, .0455)], .0008, BLACK), lathe([(.005, 0), (.005, .003), (.003, .0042), (0, .0042)], BLACK, turn=(90, 0, 0), sides=16)]
    bat = toggle(True)[2:]
    put(bat, (0, 0, -.005), (22, 0, 0))
    dials = {"signal": "SIGNAL:DECIBELS:0,5,10,15,20", "earth": "EARTH:SIGNAL:0,2,4,6,8,10", "kilowatts": "KILOWATTS:ARRAY:0,3,6,9,12", "pressure": "PRESSURE:OUTSIDE  PSI:0,4,8,12,16", "radiation": "RADIATION:REM AN HOUR:0,1,2,3,4,5", "kw": "KW:ARRAY:0,3,6,9,12"}
    nodes = {
        "needle": pointer, "bat": put(bat, (0, 0, 0)), "nut": toggle(True)[:2], "knob": knob(.02), "big_knob": big_knob(), "press": [lathe([(.026, 0), (.026, .004), (.022, .006), (.0215, .003)], AL, turn=(90, 0, 0), sides=28), lathe([(.020, .002), (.020, .013), (.018, .0155), (.010, .0145), (0, .014)], ORANGE, turn=(90, 0, 0), sides=28)],
        "stick_base": [lathe([(.052, 0), (.052, .004), (.046, .007), (.03, .007)], AL, turn=(90, 0, 0), sides=36), *[lathe([(.034 - i * .005, .006 + i * .004), (.036 - i * .005, .008 + i * .004), (.031 - i * .005, .010 + i * .004)], RUBBER, turn=(90, 0, 0), sides=28) for i in range(4)]],
        "stick": [lathe([(0, .02), (.0135, .02), (.0135, .024), (.006, .027)], RUBBER, turn=(90, 0, 0), sides=20),
                  lathe([(.0055, .02), (.0055, .06), (.010, .066), (.0135, .082), (.0125, .097), (.006, .103), (0, .104)], BLACK, turn=(90, 0, 0), sides=20), lathe([(.004, .1035), (.004, .106), (0, .1065)], ORANGE, turn=(90, 0, 0), sides=12)],
        "lever": [cut_out(rounded(.024, .024, .0115, steps=6), .018, CHAR, (0, 0, .009), r=.002), side(softened([(.004, -.006), (.018, -.006), (.024, .075), (.017, .075)], .003), .009, AL), lathe([(.004, .07), (.012, .076), (.0145, .088), (.012, .100), (0, .104)], ORANGE, (0, 0, .02), sides=20)],
        "jewel_off": jewel("a:0", .008), "jewel_on": jewel("a:1", .008), "jewel_green": jewel("g:1", .008), "red_off": jewel("r:0", .010), "red_on": jewel("r:1", .010),
        "scope_glass": [disc((0, 0, 1, 1), .168, bulge=.012, sides=48)],
        "transmit_base": [box((.17, .05, .17), (0, 0, 0), SAGE_D, .014, steps=3), *put(label("TRANSMIT", .015), (0, .0506, .068), (-90, 0, 0)), *put(screws(.15, .15, r=.0045, inset=.004), (0, .05, 0), (-90, 0, 0)), lathe([(.037, .05), (.037, .054), (.032, .057), (.031, .052)], AL, (0, 0, .01), sides=32), *put(hinge(.09, AL), (0, .052, -.052), (-90, 0, 90))],
        "transmit_button": [lathe([(.028, -.01), (.028, .010), (.024, .015), (.012, .0135), (0, .013)], "moon_enamel #c22a1a", sides=32)],
        "transmit_guard": [*[side(softened([(0, 0), (0, .03), (.02, .046), (.09, .046), (.112, .03), (.112, .004), (.10, 0)], .008), .004, ORANGE, s * .044, .001) for s in (-1, 1)], box((.092, .004, .085), (0, .043, .053), ORANGE, .0015, steps=1), box((.092, .036, .004), (0, .004, .110), ORANGE, .0015, (-14, 0, 0), 1), tube([(-.05, .003, .002), (.05, .003, .002)], .005, STEEL, sides=8), box((.05, .008, .02), (0, .004, .118), ORANGE, .003, steps=1)],
        "key": [lathe([(.0075, -.008), (.0075, 0), (.0112, .002), (.0116, .005), (.0105, .0062), (.0095, .0052), (0, .0048)], "moon_enamel #e4e5dc", sides=16)],
        "clip": [box((.012, .05, .006), (0, -.012, .004), OAK, .001, (4, 0, 0), 1), box((.012, .05, .006), (0, -.012, -.004), OAK, .001, (-4, 0, 0), 1), tube([(-.007, .012, 0), (.007, .012, 0)], .003, STEEL, sides=6)],
    }
    for id, kind in dials.items():
        nodes["dial_" + id] = dial_face(kind, .1, needle=False, square=False)
    for i, full in enumerate((.92, .74, .58)): # Seen from the front, a flange, tape and the flange behind.
        r = .13
        nodes["reel_%d" % i] = [lathe([(r, 0), (r, .002), (.03, .002)], AL, turn=(90, 0, 0), sides=40), lathe([(r * full, .002), (r * full, .0135)], "moon_enamel #38261d", turn=(90, 0, 0), sides=40), lathe([(.03, .0135), (r, .0135), (r + .001, .0145), (r, .0155)], AL, turn=(90, 0, 0), sides=40),
                                disc(sheet.rect("reel", str(full), .07, .07), r, (0, 0, .0157), sides=40), lathe([(.024, .0155), (.024, .022), (.02, .026), (.008, .026), (.006, .022), (0, .022)], AL, turn=(90, 0, 0), sides=24), *[box((.004, .012, .004), (.013 * math.cos(a), .013 * math.sin(a), .026), BLACK, turn=(0, 0, math.degrees(a) - 90)) for a in (0, 2.09, 4.19)]]
    finish("parts", nodes, .03, .4)


# --- Consoles

INNER = [(.13, .66), (.13, .757), (-.194, 1.083), (-.206, 1.089), (-.235, 1.302), (-.25, 1.316), (-.40, 1.316), (-.415, 1.30), (-.415, .06), (-.10, .06), (-.10, .66)]
CHEEK = [(.462, .69), (.462, .768), (.14, .797), (-.186, 1.112), (-.214, 1.338), (-.434, 1.338), (-.434, 0), (.135, 0), (.135, .62)]


def shell(wide=1.435, cheeks=True, pedestals=True, name="CONSOLE"):
    """What all consoles share. Its panels are bare."""
    made = [side(INNER, wide, SAGE, r=.002)]
    if cheeks:
        for s in (-1, 1):
            made.append(side(softened(CHEEK, [.02, .02, .03, .03, .02, .02, .012, .012, .05]), .034, W, s * (wide / 2 + .0185), .007))
            made += [t for z, y in ((.38, .728), (.09, .10), (-.38, .10), (-.38, 1.27), (.06, .60)) for t in put(screw(.006), (s * (wide / 2 + .0355), y, z), (0, 90 * s, 0))]
    # The desk: black vinyl let into enamel, with an aluminum nose.
    made += [box((wide, .032, .335), (0, .724, .272), W, .004, steps=1), box((wide - .06, .002, .235), (0, .7555, .300), VINYL_D, .0008, steps=1), side(softened([(.436, .722), (.447, .722), (.452, .74), (.447, .758), (.436, .758)], .004), wide, AL, r=0), box((wide, .05, .02), (0, .675, .12), SAGE_D, .003, steps=1)]
    made += [box((wide, .004, .012), (0, .7565, .135), AL)]
    # Behind: three doors with louvers, and where the cables come in.
    third = wide / 3
    for i in range(3 if pedestals else 1):
        x = (i - 1) * third if pedestals else 0
        w = third - .012 if pedestals else wide - .02
        door = [cut_out(rounded(w, .92, .012, steps=3), .012, W, (0, .60, .006), r=.004), *put(louvers(w * .72, .16, 8, W), (0, .90, .012)), *put(louvers(w * .72, .10, 5, W), (0, .30, .012)), *put(latch(), (w * .40, .62, .012)), *put(hinge(), (-w * .47, .95, .010)), *put(hinge(), (-w * .47, .25, .010)), *put(label(f"{name} {i + 1}" if pedestals else name, .014, kind="plate"), (0, 1.02, .012))]
        made += put(door, (x, 0, -.415), (0, 180, 0))
    made += put([box((wide - .02, .13, .012), (0, 1.09, 0), SAGE_D, .003, steps=1), *put(louvers(wide * .7, .08, 5, SAGE_D), (0, 1.155, .012))], (0, 0, -.415), (0, 180, 0))
    made += put(louvers(wide * .55, .09, 5, SAGE), (0, 1.316, -.325), (-90, 0, 0))
    if pedestals:
        for s in (-1, 1):
            x = s * (wide / 2 - .12)
            made += [box((.235, .60, .23), (x, .06, .0), SAGE_D, .004, steps=1), *put(drawer(.215, .17, SAGE, "SPARES" if s < 0 else "FUSES"), (x, .565, .115)), *put([cut_out(rounded(.215, .38, .006, steps=2), .014, SAGE, (0, 0, .007), r=.003), *put(louvers(.15, .10, 5, SAGE), (0, -.09, .014)), *put(latch(), (-s * .08, .13, .014))], (x, .27, .115)), box((.20, .06, .19), (x, 0, 0), BLACK)]
        made += [box((wide - .48, .42, .008), (0, .16, -.098), SAGE_D, .003, steps=1), *put(louvers(.3, .1, 5, SAGE_D), (0, .30, -.094)), box((wide, .06, .3), (0, 0, -.25), BLACK), tube([(-.48, .13, .06), (.48, .13, .06)], .013, AL, sides=10)] # A bar for the feet
        made += [thing for x in (-.42, -.30, .33) for thing in cable([(x, .74, -.10), (x, .66, -.085), (x + .02, .5, -.08), (x - .03, .2, -.085), (x, .06, -.10)], .007)]
    return made


def turret_row(*groups):
    return put([t for things, x, y in groups for t in put(things, (x, y, 0))], *TURRET)


def slope(*groups):
    return put([t for things, x, y in groups for t in put(things, (x, y, -.004))], *PANEL)


def module(title, w, h, *inside, color=SAGE_D):
    return [*panel(w, h, color), *put(label(title, .013), (0, h / 2 - .0155, .005)), *[t for things, x, y in inside for t in put(things, (x, y, .005))]]


def console_outside():
    made = shell(name="LIGHTS")
    small = lambda kind: jewel(kind, .006)
    made += slope((module("OUTSIDE", .46, .33, *[(small("g:1" if i in (0, 3) else "g:0"), -.16 + i * .064, -.085) for i in range(6)], *[(label(t, .007), -.16 + i * .064, -.105) for i, t in enumerate(("PORCH", "PAD", "PARK", "MAST", "DISH", "TANKS"))], (label("CIRCUITS", .0085), 0, -.135)), -.4, 0),
                  (module("INSIDE", .165, .33, (small("a:1"), -.04, -.085), (small("a:0"), 0, -.085), (small("a:0"), .04, -.085), (label("MAIN  AUX  EMG", .007), 0, -.105)), -.078, 0),
                  (module("CONDITIONS", .66, .33, (label("AT THE MAST", .009), -.14, -.135)), .345, 0))
    made += turret_row((panel(.44, .20) + put(crt("wave", .062), (-.125, 0, .005)) + put(crt("noise", .062), (.055, 0, .005)) + [t for i in range(3) for t in put(knob(.009), (.178, .055 - i * .055, .005))], -.485, 0),
                       (panel(.40, .20) + put(buttons([["w:1:PORCH", "w:1:PAD", "a:1:AIRLOCK", "w:0:TANKS", "g:1:MAST"], ["w:0:PARK", "g:1:PUMPS", "g:1:FANS", "a:0:SMOKE", "r:0:LEAK"], ["g:1:CABIN|AIR", "w:0:NIGHT", "w:1:TUBES", "w:0:LAB", "o:0:HORN"]], .038, .026, .018), (0, -.008, .005)) + put(label("STATION", .010), (0, .086, .005)), -.05, 0),
                       (panel(.46, .20) + [t for i, k in enumerate(("0.45;WATER:POUNDS:0,1,2,3,4", "0.62;OXYGEN:PSI X 100:0,5,10,15,20", "0.38;CABIN:DEGREES F:40,60,80,100")) for t in put(dial_face(k, .115), (-.145 + i * .145, 0, .005))], .39, 0))
    made += [*cup((-.5, .7575, .33), turn=200), *ashtray((-.31, .7575, .36)), *clipboard("form", "WATCH REPORT|10:05  All lamps normal.|9:40  Mast checked.|8:15  Shutters open.|7:30  Relieved Theo.", (.40, .7575, .31), 8), *pencil((.24, .7575, .34), 70), *notebook((.02, .7575, .32), -5, title="LAMPS")]
    return made


def console_radar():
    made = shell(name="RADAR")
    ring = [lathe([(.196, 0), (.196, .008), (.188, .018), (.172, .024), (.166, .020), (.164, .010)], CHAR, turn=(90, 0, 0), sides=56), *[t for i in range(8) for t in put(screw(.0045), (.182 * math.cos(math.pi * i / 4 + .39), .182 * math.sin(math.pi * i / 4 + .39), .0205))]]
    made += slope((panel(.42, .42, SAGE_D) + put(ring, (0, 0, .005)), -.2, 0),
                  (module("SURFACE RADAR", .44, .33), .24, 0),
                  (module("BEACONS", .27, .33, (buttons([["g:1:NORTH", "g:1:EAST"], ["g:1:SOUTH", "g:1:WEST"], ["a:1:HILL", "a:0:CRATER"], ["w:0:TEST", "r:0:FAULT"]], .05, .026, .012), 0, -.012)), -.56, 0),
                  (module("GAIN", .23, .33, (knob(.017, turned_by=40), -.052, .07), (knob(.017, turned_by=-60), .052, .07), (label("NEAR        FAR", .008), 0, .032), (knob(.017, turned_by=10), -.052, -.03), (knob(.017, turned_by=100), .052, -.03), (label("TILT        TUNE", .008), 0, -.068), (toggle(True), -.05, -.105), (toggle(False), 0, -.105), (guard(), .05, -.105)), .592, 0))
    made += turret_row((panel(.43, .20) + put(buttons([["w:1:VOICE 1", "w:0:VOICE 2", "w:1:LOOP", "w:0:LAB"], ["g:1:ROVER", "g:1:LANDER", "w:0:SUITS", "w:0:DISH"], ["a:0:HOLD", "a:1:MONITOR", "r:0:ALL CALL", "o:1:TALK"]], .072, .028, .02), (0, -.008, .005)) + put(label("INTERCOM", .010), (0, .086, .005)), -.475, 0),
                       (panel(.44, .20) + put(window("counter", "22:07:14", .15, .042), (-.105, .032, .005)) + put(window("counter", "102:35:40", .15, .042), (.105, .032, .005)) + put(label("HOUSTON", .010), (-.105, .073, .005)) + put(label("SINCE LAUNCH", .010), (.105, .073, .005)) + put(buttons([["w:0:START", "w:0:STOP", "w:0:RESET", "a:1:RUN"]], .06, .024, .02), (0, -.045, .005)), -.02, 0),
                       (panel(.46, .20) + put(crt("loop", .064), (-.135, 0, .005)) + put(speaker(.17, .1), (.085, .02, .005)) + [t for i in range(4) for t in put(knob(.008), (.03 + i * .037, -.062, .005))], .455, 0))
    made += [*put(headset(), (.42, .7575, .27), (0, 20, 0)), *put(paper("form", "CONTACTS|9:12  Rover, 210 m, returning.|9:26  Rover at the park.|9:31  Six on foot, south.|9:58  Six at Supper Hill.", .21, .28, (0, .0006, 0), (0, .01, 0)), (-.2, .7575, .31), (0, -5, 0)), *pencil((-.03, .7575, .33), 60), *cup((.06, .7575, .23), SAGE, turn=140), *ashtray((-.48, .7575, .33), SAGE, 2)]
    return made


def console_antenna():
    made = shell(name="ANTENNA")
    made += slope((module("DISH", .66, .33, (label("AZIMUTH AND ELEVATION", .0075), .19, .073), (jewel("a:0", .006), .10, -.075), (jewel("a:0", .006), .15, -.075), (jewel("g:1", .006), .20, -.075), (label("LIMIT   BRAKE   DRIVE", .007), .15, -.096)), -.355, 0),
                  (module("SOLAR ARRAY", .66, .33, (jewel("g:1", .006), .20, .045), (jewel("g:1", .006), .20, .01), (jewel("a:0", .006), .20, -.025), (label("WING 1", .0075), .25, .045), (label("WING 2", .0075), .25, .01), (label("BRAKE", .0075), .25, -.025)), .355, 0))
    made += turret_row((panel(.44, .20) + put(crt("pulse", .064), (-.12, 0, .005)) + put(dial_face("0.7;VIDEO:DECIBELS:0,5,10,15,20", .11), (.06, 0, .005)) + put(knob(.011), (.175, .045, .005)) + put(knob(.011), (.175, -.03, .005)) + put(label("GAIN", .008), (.175, .074, .005)) + put(label("TUNE", .008), (.175, -.06, .005)), -.485, 0),
                       (panel(.42, .20) + put(buttons([["w:1:S BAND", "w:0:VHF", "g:1:TV", "w:0:RANGE"], ["g:1:HOUSTON", "w:0:MADRID", "w:0:CANBERRA", "a:1:RELAY"], ["w:0:TEST", "a:0:OFFSET", "r:0:TRANSMIT", "o:1:RECEIVE"]], .068, .028, .02), (0, -.008, .005)) + put(label("CIRCUITS", .010), (0, .086, .005)), -.045, 0),
                       (panel(.46, .20) + put(window("wheels", "160045", .11, .03), (-.13, .045, .005)) + put(label("STATION TIME", .009), (-.13, .076, .005)) + put(words("jacks", "3x7", .20, .13, (0, 0, .0006), .8), (.09, 0, .005)) + put(buttons([["w:0:SET", "w:0:RUN"]], .042, .024, .014), (-.13, -.035, .005))
                        + [t for a, b in (((.03, .031), (.12, -.055)), ((.147, -.012), (.06, -.055))) for t in cable([(a[0], a[1], .006), (a[0], a[1], .035), ((a[0] + b[0]) / 2, min(a[1], b[1]) - .03, .05), (b[0], b[1], .035), (b[0], b[1], .006)], .003, ORANGE)], .455, 0))
    made += [*cup((.56, .7575, .32), SAGE, turn=30), *put(headset(), (.10, .7575, .27), (0, -8, 0)), *clipboard("form", "DISH|173 or 174 degrees|10 degrees up|Best at 9:15 PM", (-.33, .7575, .31), -7), *pencil((-.15, .7575, .36), 15), *notebook((.36, .7575, .33), 6, "moon_enamel #26304a", title="TV RECEPTION")]
    return made


def wedge(angle=14):
    """Fills the gap between two consoles that stand at an angle, narrow at the desk and wide at the back."""
    line = [(.455, .70), (.455, .757), (.13, .785), (-.19, 1.098), (-.218, 1.325), (-.428, 1.325), (-.428, 0), (.13, 0), (.13, .64)]
    line = softened(line, [.015, .015, .03, .03, .02, .02, .01, .01, .05])
    half = lambda z: (.475 - z) * math.tan(math.radians(angle / 2)) + .0005
    dots = [(s * half(z), -z, y) for z, y in line for s in (-1, 1)]
    n = len(line)
    mesh = bpy.data.meshes.new("wedge")
    mesh.from_pydata(dots, [], [(2 * i, 2 * i + 1, 2 * ((i + 1) % n) + 1, 2 * ((i + 1) % n)) for i in range(n)])
    body = sharpen(tidy(kit._add("wedge", mesh, W)), 30)
    top = put(louvers(.10, .09, 5, W), (0, 1.3252, -.33), (-90, 0, 0))
    lamp = put(jewel("g:1", .006), (0, 1.04, -.135), (-44, 0, 0))
    return [body, *top, *lamp, *put([*louvers(.13, .3, 14, W), *put(screws(.16, .8, more=0), (0, 0, 0))], (0, .7, -.428), (0, 180, 0))]


def end_unit(west=True):
    """The narrow units at both ends: a telephone, and books and headsets to hand."""
    made = shell(.46, pedestals=False, name="LINES" if west else "RELAYS")
    made += [box((.46, .60, .22), (0, .06, .01), SAGE_D, .004, steps=1), *put(drawer(.43, .17, SAGE, "PAPER"), (0, .565, .12)), *put(drawer(.43, .36, SAGE, "FORMS"), (0, .28, .12)), box((.44, .06, .4), (0, 0, -.2), BLACK)]
    if west:
        made += slope((panel(.40, .33) + put(rotary(), (.095, .03, .005)) + put(buttons([["w:1:LAB"], ["w:0:GALLEY"], ["w:0:BUNKS"], ["w:0:WORKS"], ["a:0:AIRLOCK"]], .062, .024, .016), (-.12, -.012, .005)) + put(label("TELEPHONE", .011), (0, .1515, .005)), 0, 0))
        made += [*put(handset(), (.08, .7575, .30), (180, 82, 0)), *cable([(.09, .765, .39), (.13, .762, .42), (.19, .762, .36), (.16, .762, .22), (.17, .77, .14)], .004), *notebook((-.12, .7575, .30), 4, "moon_enamel #c2551f", title="NUMBERS")]
        made += turret_row((panel(.42, .20) + put(words("jacks", "4x9", .36, .17, (0, 0, .0006), .75), (0, 0, .005)), 0, 0))
    else:
        made += slope((panel(.40, .33) + put(buttons([["g:1:BUS A", "g:1:BUS B", "g:1:BUS C"], ["g:1:BATT 1", "g:1:BATT 2", "a:0:BATT 3"], ["w:0:TEST", "w:0:RESET", "r:0:TRIP"]], .072, .03, .026), (0, .025, .005)) + put(label("RELAYS", .011), (0, .1515, .005)) + [t for i in range(5) for t in put(guard(), (-.12 + i * .06, -.115, .005))], 0, 0))
        made += [*notebook((-.06, .7575, .30), -4, title="RELAYS"), *cup((.12, .7575, .25), turn=60), *pencil((.10, .7575, .37), 12)]
        made += turret_row((panel(.42, .20) + put(dial_face("0.5;BUS A:VOLTS:0,10,20,30,40", .12), (-.105, 0, .005)) + put(dial_face("0.52;BUS B:VOLTS:0,10,20,30,40", .12), (.09, 0, .005)), 0, 0))
    return made


@model
def consoles():
    finish("consoles", {"outside": console_outside()}, view=((.5, 1.75, 1.6), (0, .85, 0), 34), size=(1400, 1000)) if "--one" in sys.argv else \
        finish("consoles", {"outside": console_outside(), "radar": console_radar(), "antenna": console_antenna(), "wedge": wedge(), "end_west": end_unit(True), "end_east": end_unit(False)})


# --- Seats

@model
def chair():
    """A swivel chair on four casters: steel shell, orange vinyl."""
    base = [lathe([(.026, .06), (.026, .24), (.018, .245), (.018, .40)], AL, sides=20), lathe([(.045, .055), (.045, .075), (.034, .10), (.027, .105)], AL, sides=24), lathe([(.030, .22), (.030, .245), (.02, .25)], CHAR, sides=20)]
    for i in range(4):
        a = math.tau * (i + .5) / 4
        c, sn = math.cos(a), math.sin(a)
        leg = side(softened([(.02, .06), (.02, .108), (.27, .082), (.27, .064)], [0, .008, .01, .004]), .034, AL, r=.006)
        base += put([leg], (0, 0, 0), (0, math.degrees(math.atan2(sn, c)), 0))
        x, z = sn * .262, c * .262
        base += put([box((.012, .03, .02), (0, .036, 0), STEEL, .003, steps=1), *[lathe([(0, -.009), (.021, -.009), (.026, -.006), (.026, .006), (.021, .009), (0, .009)], RUBBER, (s * .012, .026, .012), (0, 0, 90), 20) for s in (-1, 1)], tube([(-.024, .026, .012), (.024, .026, .012)], .005, STEEL, sides=8), box((.034, .012, .036), (0, .044, .004), AL, .005, steps=1)], (x, 0, z), (0, 57 * i + 20, 0))
    top = [cut_out(rounded(.30, .26, .03), .022, STEEL, (0, .405, 0), (-90, 0, 0), r=.004), cut_out(rounded(.47, .455, .10, steps=6), .016, W, (0, .427, 0), (-90, 0, 0), r=.006), cushion(.465, .075, .45, VINYL, (0, .430, 0), puff=.014, r=.034, cuts=15, seams=(-.09, .02, .12)), tube(ring_path(.468, .453, .10, .466), .0042, "moon_vinyl #a8441a", sides=6),
           *put([tube([(0, 0, 0), (.07, .0, 0)], .006, STEEL, sides=8), lathe([(.010, 0), (.012, .012), (.009, .03), (0, .034)], BLACK, (.07, 0, 0), (0, 0, -90), 14)], (.15, .41, .05))]
    spring = [(0, .395, -.06), (0, .392, -.20), (0, .42, -.262), (0, .52, -.272), (0, .74, -.262)]
    top += [tube([(x + s, y, z) for x, y, z in spring], .0085, AL, sides=8, smooth=4) for s in (-.05, .05)]
    pad = [cushion(.43, .058, .335, VINYL, (0, 0, 0), puff=.012, r=.028, cuts=13, cross=(-.11, 0, .11)), tube(ring_path(.433, .338, .09, .026), .004, "moon_vinyl #a8441a", sides=6), cut_out(rounded(.425, .33, .09, steps=6), .014, W, (0, -.002, 0), (-90, 0, 0), r=.006)]
    for thing in pad: # Curved around the sitter
        bend(thing, lambda p: p)
        for dot in thing.data.vertices:
            at = thing.matrix_world @ dot.co
            at.z += .55 * at.x ** 2
            dot.co = thing.matrix_world.inverted() @ at
    top += put(pad, (0, .80, -.246), (83, 0, 0))
    top += put([box((.17, .034, .003), (0, 0, 0), AL, .001, steps=1), *screws(.17, .034, (0, .017, .002), .0028, .006)], (0, .855, -.268), (0, 180, 0))
    finish("chair", {"base": base, "top": top}, view=((.9, 1.25, 1.2), (0, .5, 0), 45), size=(900, 900))


# --- Racks and computers

def unit(kind, h, w=.485):
    """One slide-in unit of a rack, `h` tall, its middle at 0."""
    color = {"jacks": CHAR, "scope": W}.get(kind, SAGE_D if kind in ("meters", "receiver", "lights", "timer") else SAGE)
    made = [cut_out(rounded(w, h - .004, .006, steps=2), .006, color, (0, 0, .003), r=.0015), *screws(w, h - .004, (0, 0, .006), .005, .010)]
    front = lambda things, x=0, y=0: put(things, (x, y, .006))
    if kind not in ("jacks", "vents", "blank"):
        for s in (-1, 1):
            made += put(handle(min(.11, h * .6), .03, .005), (s * (w / 2 - .028), 0, .006), (0, 0, 90))
    if kind == "jacks":
        made += front(words("jacks", "5x14", w - .05, h - .03, (0, 0, .0006), .62))
        rng = random.Random(4)
        for color, i, j, k, l in ((ORANGE, 2, 0, 6, 2), (AL, 9, 1, 11, 3), (ORANGE, 4, 3, 12, 0), ("moon_enamel #e4e5dc", 1, 4, 5, 3), ("moon_enamel #3f5a49", 7, 1, 8, 4)):
            spot = lambda i, j: ((i + .5) / 14 * (w - .05) - (w - .05) / 2, (h - .03) / 2 - (j + .64) / 5 * (h - .03))
            (ax, ay), (bx, by) = spot(i, j), spot(k, l)
            made += front([tube([(ax, ay, 0), (ax, ay, .028)], .0045, BLACK, sides=8), tube([(bx, by, 0), (bx, by, .028)], .0045, BLACK, sides=8), *cable([(ax, ay, .026), (ax, ay - .01, .05), ((ax + bx) / 2, min(ay, by) - rng.uniform(.05, .10), .06), (bx, by - .01, .05), (bx, by, .026)], .0028, color)])
    elif kind == "vents":
        made += front(louvers(w - .09, h * .6, max(3, round(h * .6 / .016)), color))
    elif kind == "meters":
        for i, k in enumerate(("0.6;PLATE:MILLIAMPS:0,20,40,60,80", "0.42;GRID:VOLTS:0,1,2,3,4,5", "0.55;OUTPUT:WATTS:0,5,10,15,20")):
            made += front(dial_face(k, .088), (i - 1) * .118, .004)
    elif kind == "scope":
        made += front(crt("pulse", .058), -.11, 0)
        made += front([t for i in range(2) for j in range(3) for t in put(knob(.010), (.03 + i * .05, .05 - j * .05, 0))]) + front([t for j in range(3) for t in put(toggle(j == 1), (.14, .05 - j * .05, 0))])
        made += front(label("SYNC", .009), .055, h / 2 - .017)
    elif kind == "receiver":
        made += front(window("wheels", "228765", .13, .032), -.06, h * .18) + front(knob(.024, turned_by=30), .10, 0) + front([t for i in range(4) for t in put(knob(.010), (-.13 + i * .045, -h * .24, 0))]) + front(jewel("g:1"), .165, h * .25) + front(label("RECEIVER", .010), -.06, h / 2 - .016)
    elif kind == "lights":
        rng = random.Random(9)
        made += front(buttons([["%s:%d:%s" % (rng.choice("wwga"), rng.random() < .55, "ABCD"[j] + str(i + 1)) for i in range(8)] for j in range(max(1, round(h / .045)))], .032, .024, .012))
    elif kind == "timer":
        made += front(window("counter", "03:22:07:14", .2, .036), -.05, 0) + front([t for i in range(3) for t in put(toggle(i != 1), (.09 + i * .03, .01, 0))]) + front(label("HOLD  RUN  SET", .008), .12, -.02)
    elif kind == "drawer":
        made += front(put(label("SPARE TUBES", .013, kind="plate"), (0, h * .22, 0)))
    elif kind == "speaker":
        made += front(speaker(.2, h * .66), -.05, 0) + front(knob(.014), .11, .02) + front(label("VOLUME", .008), .11, -.012)
    elif kind == "recorder": # Paper creeping out of a chart recorder
        made += front([cut_out(rounded(.28, h * .8, .008, steps=2), .02, AL, (0, 0, .01), r=.003, holes=[rounded(.245, h * .66, .004, steps=1)]), *upright("strip", "A", .24, h * .64, (0, 0, .006)), *[box((.003, .05, .003), (x, h * .06, .012), ORANGE, turn=(0, 0, 14)) for x in (-.05, .04)]]) + front(label("SIGNAL LEVEL", .009), 0, h / 2 - .012)
    return made


def cabinet(units, w=.56, d=.56, tall=2.0, color=W, name=""):
    """A rack in its case. `units` are kinds and heights from the top."""
    front = d / 2
    inside = w - .05
    made = [box((w, .07, d - .04), (0, 0, 0), BLACK), *[side(softened([(-d / 2, .07), (-d / 2, tall), (d / 2, tall), (d / 2, .07)], .018), .024, color, s * (w / 2 - .012), .005) for s in (-1, 1)], box((inside, .03, d - .01), (0, tall - .036, -.002), color, .005, steps=1), box((inside, tall - .10, .01), (0, .07, -d / 2 + .006), color), box((inside, tall - .10, .02), (0, .07, front - .055), DEEP),
            *[box((.022, tall - .11, .012), (s * (inside / 2 - .011), .075, front - .034), STEEL) for s in (-1, 1)], box((inside, .035, .03), (0, .07, front - .035), color, .003, steps=1), *put(louvers(inside * .7, d * .4, 9, color), (0, tall - .005, -.02), (-90, 0, 0))]
    y = tall - .045
    for kind, h in units:
        made += put(unit(kind, h, inside), (0, y - h / 2, front - .028))
        y -= h
    if name:
        made += put(label(name, .022, kind="plate"), (0, tall - .021, front - .0065))
    return made


@model
def racks():
    a = cabinet([("meters", .15), ("receiver", .14), ("receiver", .14), ("timer", .09), ("jacks", .30), ("speaker", .15), ("scope", .18), ("vents", .13), ("lights", .18), ("drawer", .20), ("vents", .22)], name="RECEIVERS")
    b = cabinet([("lights", .20), ("recorder", .22), ("meters", .15), ("scope", .18), ("timer", .09), ("jacks", .30), ("receiver", .14), ("vents", .16), ("drawer", .20), ("vents", .24)], name="TELEMETRY")
    c = cabinet([("meters", .15), ("meters", .15), ("vents", .14), ("lights", .15), ("receiver", .16), ("vents", .14), ("speaker", .15), ("lights", .20), ("vents", .20), ("drawer", .20), ("vents", .24)], name="TRANSMITTER")
    finish("racks", {"receivers": a, "telemetry": b, "transmitter": c}, view=((.5, 1.7, 2.6), (0, 1, 0), 40), size=(900, 1100))


FRONT = .34 # Of the computer's doors


def drive(x):
    """A tape drive: two reels over a pair of vacuum columns. The game puts the reels on."""
    w = .63
    made = [box((w, 1.90, .60), (x, .07, -.02), W, .012), cut_out(rounded(w - .03, .86, .02), .012, CHAR, (x, 1.46, FRONT - .035), r=.003), *put([cut_out(rounded(w - .02, .88, .025), .03, AL, (0, 0, .015), r=.006, holes=[rounded(w - .06, .84, .018)])], (x, 1.46, FRONT - .036))]
    for s in (-1, 1): # What the reels sit on, and columns with a loop of tape in each
        made += [lathe([(.145, 0), (.143, .004), (.02, .004)], BLACK, (x + s * .143, 1.70, FRONT - .029), (90, 0, 0), 36), box((.075, .30, .004), (x + s * .20, 1.07, FRONT - .029), "moon_enamel #3a4240", .002, steps=1), tube([(x + s * .20 - .03, 1.37, FRONT - .02), (x + s * .20 - .03, 1.17 + s * .03, FRONT - .02), (x + s * .20, 1.135 + s * .03, FRONT - .02), (x + s * .20 + .03, 1.17 + s * .03, FRONT - .02), (x + s * .20 + .03, 1.37, FRONT - .02)], .0028, "moon_enamel #4a2f22", sides=6, smooth=3),
                 *[box((.005, .31, .012), (x + s * .20 + k * .041, 1.065, FRONT - .029), AL) for k in (-1, 1)]]
        made += [lathe([(.014, 0), (.014, .02), (.017, .022), (.012, .024), (0, .024)], AL, (x + s * k, y, FRONT - .028), (90, 0, 0), 16) for k, y in ((.07, 1.52), (.115, 1.44))]
    made += [box((.13, .11, .045), (x, 1.33, FRONT - .03), AL, .008), box((.09, .05, .012), (x, 1.36, FRONT + .015), BLACK, .003, steps=1), *put(label("TAPE", .009), (x, 1.345, FRONT + .0156)), box((.05, .008, .03), (x, 1.315, FRONT - .02), ORANGE, .002, steps=1)]
    made += put([*panel(w - .03, .075, SAGE_D), *put(buttons([["g:1:READY", "w:1:LOAD", "w:0:REWIND", "a:0:PROTECT", "w:0:STOP"]], .062, .026, .022), (0, 0, .005))], (x, .975, FRONT - .036))
    made += put([cut_out(rounded(w - .02, .84, .012), .016, SAGE, (0, 0, .008), r=.004), *put(louvers(w * .66, .16, 9, SAGE), (0, .22, .016)), *put(louvers(w * .66, .16, 9, SAGE), (0, -.24, .016)), *put(latch(), (-w * .40, 0, .016)), *put(hinge(), (w * .47, .3, .012)), *put(hinge(), (w * .47, -.3, .012))], (x, .515, FRONT - .036))
    return made


@model
def computer():
    made = [*drive(-.645), *drive(0), box((1.93, .07, .54), (0, 0, -.02), BLACK)]
    x, w = .645, .63
    made += [box((w, 1.90, .60), (x, .07, -.02), W, .012), *put(panel(w - .02, .40, CHAR, .012, .02), (x, 1.66, FRONT - .04)), cut_out(rounded(.55, .27, .012), .016, AL, (x, 1.665, FRONT - .02), r=.004, holes=[rounded(.505, .225, .006)])]
    made += put([*panel(w - .02, .20, SAGE_D, .006, .01), *put(label("STILLWATER COMPUTING MACHINE", .015), (-.06, .075, .006)), *put(buttons([["w:0:LOAD", "w:0:CLEAR", "g:1:RUN"], ["w:0:STEP", "a:0:CHECK", "r:0:HALT"]], .052, .028, .014), (-.09, -.02, .006)), *put(label("PRINT", .014), (.19, .045, .006))], (x, 1.345, FRONT - .036))
    made += put([*panel(w - .02, .26, SAGE, .006, .01), *put([cut_out(rounded(.30, .10, .012), .03, AL, (0, 0, .015), r=.006, holes=[rounded(.23, .022, .004)]), box((.24, .03, .002), (0, -.015, .002), DEEP), side([(0, -.05), (.10, -.075), (.10, -.066), (0, -.04)], .24, AL, r=0), *[box((.003, .03, .10), (s * .121, -.075, .05), AL) for s in (-1, 1)]], (-.045, .02, .006)), *put(label("CARDS", .013), (-.045, .095, .006)), *put(window("wheels", "04127", .08, .024), (.20, .03, .006)), *put(label("COUNT", .009), (.20, .057, .006))], (x, 1.07, FRONT - .036))
    made += put([cut_out(rounded(w - .02, .84, .012), .016, SAGE, (0, 0, .008), r=.004), *put(louvers(w * .66, .30, 16, SAGE), (0, -.16, .016)), *put(latch(), (-w * .40, .1, .016)), *put(label("LOGIC", .02, kind="plate"), (0, .30, .016)), *put(hinge(), (w * .47, .3, .012)), *put(hinge(), (w * .47, -.3, .012))], (x, .515, FRONT - .036))
    made += [cut_out(rounded(1.92, .56, .03), .03, SAGE, (0, 1.985, -.02), (-90, 0, 0), r=.008), *[t for k in (-.645, 0, .645) for t in put(label({-.645: "TAPE 1", 0: "TAPE 2", .645: "PROCESSOR"}[k], .02, kind="plate"), (k, 1.918, FRONT - .035 if k < .6 else FRONT - .0395))]]
    made += [t for k in (-.645, 0, .645) for t in put(louvers(.4, .3, 12, SAGE), (k, 2.0, -.05), (-90, 0, 0))]
    for x, y, h, n in ((-.80, 2.0, .24, 0), (-.63, 2.0, .24, 1)): # Cartons of cards
        made += [box((.155, h - .06, .34), (x, 2.0, .0), "moon_canvas #a08a62", .003, steps=1), box((.162, .06, .347), (x, 2.0 + h - .065, 0), "moon_canvas #8f7a55", .003, steps=1), *upright("typed", "PUNCHED CARDS|2,000", .09, .06, (x, 2.09, .1705), dots=.8)]
    finish("computer", {"body": made}, view=((1.1, 1.75, 2.9), (0, 1.05, 0), 38), size=(1200, 1100))


@model
def printer():
    """A line printer with a window, and folded paper running up through it from a carton."""
    w, d = 1.12, .56
    made = [box((w - .04, .06, d - .06), (0, 0, 0), BLACK), box((w, .66, d), (0, .06, 0), SAGE, .02), side(softened([(-d / 2, .72), (-d / 2, 1.0), (-.10, 1.03), (.10, 1.03), (d / 2, .90), (d / 2, .72)], [0, .02, .05, .05, .04, 0]), w, W, r=.01)]
    made += put([cut_out(rounded(.80, .165, .012), .012, AL, (0, 0, .004), r=.003, holes=[rounded(.76, .125, .006)]), *upright("printout", "R1", .74, .124, (0, 0, .004), dots=.6), box((.76, .010, .012), (0, -.045, .006), STEEL), *[lathe([(.016, 0), (.016, .014), (.010, .018), (0, .018)], BLACK, (s * .365, -.045, .006), (90, 0, 0), 14) for s in (-1, 1)]], (0, .972, .192), (-54, 0, 0))
    made += [put([sheet_], (0, 0, 0))[0] for sheet_ in upright("printout", "R1", .70, .42, (0, 1.19, -.115), (-7, 0, 0), .6)] + [t for t in upright("printout", "R1", .70, .42, (0, 1.19, -.117), (-7, 180, 0), .6)]
    made += put(panel(.98, .20, SAGE_D) + put(buttons([["g:1:READY", "w:0:FORM", "w:0:SPACE", "w:0:RESTORE", "a:0:PAPER", "r:0:STOP"]], .07, .03, .03), (-.14, 0, .005)) + put(label("LINE PRINTER", .017), (.35, .03, .005)) + put(knob(.016), (.35, -.03, .005)), (0, .60, d / 2))
    made += put([cut_out(rounded(1.0, .36, .012), .014, SAGE, (0, 0, .007), r=.004), *put(louvers(.5, .14, 8, SAGE), (0, .05, .014)), *put(latch(), (.44, .1, .014)), *put(latch(), (-.44, .1, .014))], (0, .28, d / 2))
    heap = [box((.70, .012, .26), (.01 * ((i * 7) % 3 - 1), 1.012 + i * .0, -.18), "moon_enamel #ece8d8", .002, steps=1) for i in range(1)]
    finish("printer", {"body": made + heap}, view=((.8, 1.7, 1.7), (0, .6, 0), 36))


# --- The radio desk

def pedestal(w, tall, d, fronts, color=SAGE, x=0, z=0):
    """Drawers under a desk. `fronts` are heights and words from the top."""
    made = [box((w, tall - .06, d - .02), (x, .06, z - .01), color, .004, steps=1), box((w - .03, .06, d - .08), (x, 0, z - .01), BLACK)]
    y = tall - .006
    for h, text in fronts:
        made += put(drawer(w - .012, h - .006, color, text), (x, y - h / 2, z + d / 2 - .02))
        y -= h
    return made


def worktop(w, d, y, top=VINYL_D, z=0, edge=AL):
    return [box((w, .026, d), (0, y - .028, z), W, .006, steps=1), box((w - .012, .002, d - .012), (0, y - .002, z), top, .0008, steps=1), box((w + .006, .02, .008), (0, y - .024, z + d / 2), edge, .003, steps=1)]


@model
def radio():
    f = .17
    top = .74
    made = [*worktop(2.1, .72, top), *pedestal(.44, .712, .68, [(.13, "KEYS"), (.17, "TAPES"), (.34, "LOGS 1966-68")], x=-.81), *pedestal(.44, .712, .68, [(.13, "TOOLS"), (.17, "HEADSETS"), (.34, "MANUALS")], x=.81), box((1.2, .45, .012), (0, .24, -.30), SAGE_D, .003, steps=1), tube([(-.59, .12, .05), (.59, .12, .05)], .013, AL)]
    # The receiver
    made += [box((.96, .462, .34), (-.02, top + .018, -.01), SAGE, .03, steps=3), *[lathe([(0, 0), (.018, 0), (.02, .006), (.014, .018)], RUBBER, (x, top, z), sides=14) for x in (-.40, .36) for z in (-.13, .11)], *put(louvers(.6, .16, 8, SAGE), (-.02, top + .48, -.02), (-90, 0, 0))]
    made += put([cut_out(rounded(.925, .43, .016), .012, W, (0, 0, -.004), r=.003), *screws(.925, .43, (0, 0, .002), .005, .014, more=2)], (-.02, .989, f))
    made += [cut_out(rounded(.615, .325, .018), .016, CHAR, (-.17, 1.01, f + .006), r=.004, holes=[rounded(.575, .285, .010)])]
    made += put([lathe([(.066, 0), (.066, .003), (.055, .006)], AL, turn=(90, 0, 0), sides=40)], (-.17, .845, f + .002))
    made += put(speaker(.17, .125, "#dfe2dc"), (.31, .905, f + .002)) + put(label("STILLWATER RECEIVER NO. 1", .013), (-.17, 1.19, f + .002))
    for i, text in enumerate(("GAIN", "TONE", "WIDTH")):
        made += put(knob(.012, turned_by=60 * i - 50), (.385, 1.125 - i * .055, f + .002))
    made += put(label("GAIN", .008), (.385, 1.147, f + .0026)) + put(label("TONE", .008), (.385, 1.092, f + .0026)) + put(label("WIDTH", .008), (.385, 1.037, f + .0026))
    made += [t for i, on in enumerate((True, False, True, True)) for t in put(toggle(on), (-.42 + i * .035, .845, f + .002))] + put(label("AF  BFO  LIM  AC", .008), (-.367, .815, f + .0026)) + put(jewel("a:1"), (.10, .845, f + .002)) + put(jewel("g:1"), (.065, .845, f + .002))
    for s in (-1, 1):
        made += put(handle(.30, .042, .008), (-.02 + s * .447, .99, f + .001), (0, 0, 90))
    # The tape deck: its reels are the game's
    made += [box((.62, .47, .33), (.76, top + .01, -.015), SAGE, .025, steps=3), *put([cut_out(rounded(.59, .44, .014), .012, STEEL, (0, 0, -.004), r=.003), *screws(.59, .44, (0, 0, .002), .005, .013)], (.76, .985, f - .008))]
    made += put([box((.15, .055, .034), (0, -.02, 0), AL, .008), box((.10, .03, .006), (0, -.012, .032), BLACK, .002, steps=1), *[lathe([(.011, 0), (.011, .024), (.014, .026), (.008, .029), (0, .029)], AL, (s * .125, .01, 0), (90, 0, 0), 14) for s in (-1, 1)]], (.755, .865, f - .006))
    made += put(buttons([["w:0:BACK", "g:1:PLAY", "w:0:FAST", "r:0:RECORD", "w:0:STOP"]], .044, .022, .012), (.70, .795, f - .006)) + put(dial_face("0.6;VU:LEVEL:-20,-10,-5,0,3", .058), (.965, .815, f - .006))
    # What Peg has about her
    made += [*put(headset(), (-.32, .7415, .22), (0, 12, 0)), *cup((.44, .7415, .28), turn=-30), *ashtray((.62, .7415, .27), SAGE, 4), *put(paper("form", "SIGNALS|11   Station loop|27   Dance music, faint|43   Time signal|61   Our tape of the landing|79   The two visitors", .21, .28, (0, .0008, 0), (0, .01, 0)), (.10, .7415, .215), (0, -6, 0)), *pencil((.25, .7415, .26), 72)]
    made += put([lathe([(0, 0), (.055, 0), (.058, .006), (.05, .016), (.014, .022), (.009, .03), (.009, .16)], CHAR, sides=28), *put([lathe([(.012, 0), (.024, .008), (.027, .03), (.027, .055), (.022, .066), (0, .070)], AL, turn=(60, 0, 0), sides=24), *[lathe([(.0275, .02 + i * .012), (.0282, .024 + i * .012), (.0275, .028 + i * .012)], BLACK, turn=(60, 0, 0), sides=24) for i in range(3)]], (0, .16, -.012))], (-.52, .7415, .16))
    made += [tube([(-.5, 1.215, -.12), (-.5, 1.70, -.15)], .003, AL, sides=6), lathe([(0, 0), (.008, .004), (.008, .012), (0, .016)], ORANGE, (-.5, 1.70, -.15), sides=12), lathe([(.018, 0), (.018, .012), (.008, .02)], CHAR, (-.5, 1.205, -.12), sides=16)]
    finish("radio", {"body": made}, view=((.3, 1.75, 1.7), (0, .8, 0), 34), size=(1300, 900))


@model
def shelf():
    """Steel shelves on brackets, for the wall over the radio."""
    w = 1.36
    made = []
    for y in (0, .36):
        made += [box((w, .018, .27), (0, y - .009, 0), SAGE, .004, steps=1), box((w, .03, .006), (0, y - .012, .135), SAGE, .002, steps=1)]
    for s in (-1, 1):
        made += [side(softened([(-.135, -.10), (-.135, .40), (.02, .40), (.13, .10), (.13, -.03), (-.06, -.10)], .02), .006, SAGE_D, s * (w / 2 + .003), .001)]
    row, x = binders(6, 1, deep=.21, tall=.29)
    made += put(row, (-w / 2 + .02, .009, .10))
    for i in range(9): # Tapes in boxes, on edge
        text = "%s:%s" % (("#c2551f", "#e0d8c0", "#8fa392")[i % 3], "TAPE|%d" % (31 + i))
        made += put([box((.026, .185, .185), (0, 0, -.0925), "moon_enamel " + text[:7], .002, steps=1), *upright("binder", text, .024, .18, (0, .0925, .0006))], (-.27 + i * .0285, .009, .09))
    made += [*[lathe([(0, 0), (.09, 0), (.09, .003), (.03, .003), (.03, .010), (.09, .010), (.09, .013), (0, .013)], AL if i % 2 else CHAR, (.12, .009 + i * .0135, .0), sides=32) for i in range(5)], *notebook((.33, .009, .01), 8, "moon_enamel #c2551f"), *notebook((.33, .027, .012), -4, title="CALL SIGNS"), *notebook((.55, .009, .0), 0, "moon_enamel #26304a", w=.2, d=.24, thick=.05)]
    row, x = books(9, 2, seed=6)
    made += put(row, (-w / 2 + .02, .369, .09)) + [box((.012, .16, .12), (-w / 2 + .03 + x, .369, .02), AL, .002, steps=1), box((.30, .15, .22), (.05, .369, 0), "moon_canvas #a08a62", .004, steps=1), *upright("typed", "FUSES 2 AMPERES", .10, .05, (.05, .44, .1108), dots=.8), *headset_stand((.42, .369, 0))]
    finish("shelf", {"body": made}, view=((.4, .7, 1.5), (0, .2, 0), 40))


def headset_stand(at):
    return put([box((.12, .012, .12), (0, 0, 0), CHAR, .004, steps=1), tube([(0, .01, 0), (0, .23, 0), (0, .25, .02), (0, .25, .06)], .006, AL, sides=8, smooth=3), *put(headset(), (0, .258, .075), (78, 0, 0))], at)


# --- Teletype and television

@model
def teletype():
    """Its keys, paper and head are the game's."""
    made = [box((.44, .05, .36), (0, 0, 0), BLACK), side(softened([(-.20, .05), (-.20, .70), (.20, .70), (.24, .66), (.17, .05)], [.01, .01, 0, .02, .02]), .50, SAGE, r=.008), *put([cut_out(rounded(.40, .46, .012), .008, SAGE_D, (0, 0, .004), r=.002), *put(louvers(.28, .12, 7, SAGE_D), (0, -.12, .008)), *put(latch(), (-.15, .16, .008)), *put(label("PAPER", .016, kind="plate"), (.06, .16, .008))], (0, .35, .206), (-6.6, 0, 0))]
    hood = [(-.25, .70), (-.25, .95), (-.235, .985), (-.03, .985), (-.015, .962), (.05, .962), (.055, .945), (.18, .945), (.215, .915), (.235, .79), (.39, .745), (.40, .72), (.38, .70)]
    made += [side(softened(hood, [.01, .03, .015, .01, .004, .004, .006, .02, .02, .02, .012, .01, .01]), .47, W, r=.004), *[side(softened([(-.262, .69), (-.262, .955), (-.24, 1.0), (.06, .975), (.20, .955), (.232, .92), (.25, .81), (.405, .765), (.415, .72), (.40, .69)], [.01, .03, .03, .03, .02, .02, .02, .02, .02, .01]), .026, SAGE, s * .247, .007) for s in (-1, 1)]]
    made += [box((.38, .006, .15), (0, .772, .305), BLACK, .002, (17, 0, 0), 1), lathe([(.045, -.15), (.045, .15)], RUBBER, (0, .945, -.02), (0, 0, 90), 28), *[lathe([(.02, 0), (.048, 0), (.05, .005), (.05, .022), (.046, .026), (.02, .026)], ORANGE, (s * .262, .945, -.02), (0, 0, -90 * s), 28) for s in (-1, 1)], tube([(-.15, .994, .012), (.15, .994, .012)], .004, AL, sides=8)]
    made += [lathe([(.022, -.118), (.105, -.118), (.105, .118), (.022, .118)], "moon_canvas #ece6cc", (0, .985 + .085, -.16), (0, 0, 90), 40), tube([(-.16, 1.07, -.16), (.16, 1.07, -.16)], .012, AL, sides=12), *[side(softened([(-.18, .97), (-.18, 1.09), (-.14, 1.09), (-.12, .97)], .01), .008, STEEL, s * .145, .002) for s in (-1, 1)]]
    made += put([cut_out(rounded(.42, .030, .004, steps=2), .004, BLACK, (0, 0, .002), r=.001), *put(label("STILLWATER - HOUSTON", .017), (-.03, 0, .0042))], (0, .928, .2055), (-41, 0, 0))
    rows = ["1234567890-", "QWERTYUIOP", "ASDFGHJKL;:", "ZXCVBNM,./"]
    for row, letters in enumerate(rows):
        for i, letter in enumerate(letters):
            made += put([quad(sheet.rect("keys", letter, .012, .012), .0115, .0115)], ((i - (len(letters) - 1) / 2) * .031, .79 + (3 - row) * .011 + .0068, .255 + row * .031), (-90, 0, 0))
    made += [box((.18, .012, .020), (0, .786, .382), "moon_enamel #e4e5dc", .005), *cable([(.2, .3, -.20), (.24, .2, -.26), (.2, .03, -.28), (.05, .012, -.30)], .007), *put(plug(), (.2, .3, -.20), (0, 180, 0))]
    finish("teletype", {"body": made}, view=((.7, 1.6, 1.3), (0, .75, 0), 42), size=(900, 1000))


@model
def television():
    """A studio monitor on a trolley, with a video recorder and its tapes below. Origin on the ground."""
    case = [box((.88, .56, .30), (0, .82, -.04), W, .06, steps=4), side(softened([(-.36, .88), (-.36, 1.26), (-.19, 1.34), (-.19, .84)], .03), .62, SAGE, r=.015), cut_out(rounded(.86, .54, .055, steps=5), .05, W, (0, 1.10, .205), r=.012, holes=[rounded(.615, .47, .07, -.09, -.01, 6)])]
    bezel = cut_out(rounded(.635, .49, .075, steps=6), .06, CHAR, (-.09, 1.09, .228), r=.012, holes=[rounded(.552, .412, .055, steps=6)])
    made = [*case, bezel, box((.60, .46, .02), (-.09, .86, .17), DEEP), *put([cut_out(rounded(.165, .47, .012), .006, AL, (0, 0, .003), r=.002), *screws(.165, .47, (0, 0, .006), .0035, .010)], (.31, 1.09, .2285))]
    made += put(speaker(.12, .045, "#c4c9cb"), (.31, .886, .234)) + put(label("PICTURE", .010), (.29, 1.245, .235)) + put(knob(.010), (.345, 1.09, .234)) + put(knob(.010), (.345, 1.02, .234)) + put(label("HOLD", .008), (.345, 1.055, .2346))
    made += [*put(louvers(.5, .16, 9, W), (0, 1.38, -.04), (-90, 0, 0)), *put(louvers(.4, .28, 14, SAGE), (0, 1.08, -.36), (0, 180, 0))]
    made += [lathe([(.05, 0), (.05, .012), (.03, .03), (0, .034)], CHAR, (.18, 1.38, .02), sides=24), *[t for x, z in ((-.12, -.10), (.36, -.02)) for t in (tube([(.18, 1.405, .02), (x, 1.80, z)], .003, AL, sides=6), lathe([(0, 0), (.007, .003), (.007, .012), (0, .015)], AL, (x, 1.797, z), sides=10))]]
    # The trolley
    made += [cut_out(rounded(.86, .54, .05), .022, WALNUT, (0, .806, 0), (-90, 0, 0), r=.004), cut_out(rounded(.80, .50, .05), .02, WALNUT, (0, .28, 0), (-90, 0, 0), r=.004)]
    for s in (-1, 1):
        made += [tube([(s * .40, .055, .23), (s * .40, .74, .23), (s * .40, .79, .19), (s * .40, .79, -.19), (s * .40, .74, -.23), (s * .40, .055, -.23)], .0125, AL, sides=10, smooth=5)]
        for z in (-.23, .23):
            made += [*[lathe([(0, -.008), (.022, -.008), (.028, -.004), (.028, .004), (.022, .008), (0, .008)], RUBBER, (s * .40 + k * .012, .029, z + .01), (0, 0, 90), 20) for k in (-1, 1)], box((.036, .014, .04), (s * .40, .045, z + .003), AL, .005, steps=1)]
    made += [tube([(-.40, .28, .243), (.40, .28, .243)], .006, AL, sides=8), tube([(-.40, .36, .243), (.40, .36, .243)], .006, AL, sides=8)]
    made += [box((.46, .20, .38), (-.14, .295, -.01), SAGE, .02, steps=3), *put([cut_out(rounded(.43, .17, .01), .008, CHAR, (0, 0, .004), r=.002), *put([lathe([(.062, 0), (.062, .004), (0, .004)], AL, turn=(90, 0, 0), sides=32), disc(sheet.rect("reel", "0.74", .07, .07), .062, (0, 0, .0046), sides=32)], (-.12, .012, .008)), *put([lathe([(.062, 0), (.062, .004), (0, .004)], AL, turn=(90, 0, 0), sides=32), disc(sheet.rect("reel", "0.58", .07, .07), .062, (0, 0, .0046), sides=32)], (.015, .012, .008)), *put(buttons([["r:0:RECORD"], ["g:1:PLAY"], ["w:0:STOP"]], .05, .022, .012), (.15, 0, .008))], (-.14, .396, .181))]
    for i in range(6):
        text = ("#e0d8c0:NIGHT|%d", "#c2551f:NIGHT|%d", "#8fa392:NIGHT|%d")[i % 3] % (i + 1)
        made += put([box((.038, .20, .20), (0, 0, -.10), "moon_enamel " + text[:7], .002, steps=1), *upright("binder", text, .034, .19, (0, .10, .0006))], (.145 + i * .041, .291, .14), (0, 0, 0))
    made += cable([(-.2, .95, -.36), (-.24, .9, -.46), (-.2, .3, -.42), (-.1, .08, -.36), (.1, .012, -.42), (.3, .010, -.5)], .008) + put(plug(), (-.2, .95, -.36), (0, 180, 0))
    finish("television", {"body": made}, view=((.7, 1.6, 2.0), (0, .75, 0), 42), size=(1000, 1000))


# --- On the walls

@model
def plot():
    """The frame of the plot board. Origin on the wall, at the middle."""
    rail = [(0, 0), (.038, 0), (.05, .012), (.05, .036), (.036, .05), (0, .05)]
    made = [box((3.80, 2.02, .018), (0, -1.01, .010), SAGE_D)]
    made += [put([side(softened(rail, .006), 3.88, AL, r=0)], (0, y, .002))[0] for y in (-1.045, .985)]
    for x in (-1.92, 1.92, .09):
        w = .05 if abs(x) > 1 else .035
        made.append(box((w, 2.0, .045), (x, -1.0, .002), AL, .006, steps=1))
    made += [t for x in (-1.92, .09, 1.92) for y in (-1.02, -.5, 0, .5, 1.01) for t in put(screw(.006), (x, y, .047 if abs(y) < 1 else .052))]
    # The lamp hood along the top and the tray along the foot
    made += [side(softened([(0, 1.0), (0, 1.075), (.11, 1.095), (.155, 1.06), (.155, 1.03), (.14, 1.03), (.12, 1.05), (.02, 1.04)], .008), 3.6, W, r=.002), tube([(-1.72, 1.045, .085), (1.72, 1.045, .085)], .012, "#fff3d8 r0.6 g1.4", sides=8), side(softened([(0, -1.10), (0, -1.055), (.012, -1.055), (.012, -1.085), (.09, -1.085), (.09, -1.055), (.10, -1.055), (.10, -1.10)], .003), 3.7, AL, r=0)]
    made += [t for i, m in enumerate((ORANGE, "moon_enamel #26304a", CHAR, "moon_enamel #3f5a49")) for t in put([tube([(-.055, 0, 0), (.04, 0, 0)], .008, "moon_enamel #e9ebe5", sides=10), tube([(.04, 0, 0), (.065, 0, 0)], .0085, m, sides=10)], (-1.6 + i * .16, -1.076, .05), (0, 8 * (i % 3) - 6, 0))]
    made += [box((.13, .035, .05), (-.86, -1.085, .05), OAK, .006), box((.13, .012, .05), (-.86, -1.097, .05), "moon_canvas #4a4640", .002, steps=1), *put(jewel("a:1", .008), (1.80, -1.02, .052)), *put(label("SITE PLOT", .024, kind="plate"), (-.87, 1.01, .053))]
    finish("plot", {"body": made}, view=((1.2, .3, 3.6), (0, 0, 0), 30))


@model
def clocks():
    """Three clocks in a case that hangs from the ceiling. Origin at the middle of its back."""
    w, h = 1.72, .40
    made = [box((w, h, .09), (0, -h / 2, .045), W, .03, steps=4), cut_out(rounded(w - .05, h - .05, .03), .006, SAGE_D, (0, 0, .092), r=.002), *screws(w - .05, h - .05, (0, 0, .095), .005, .016, more=2)]
    for i, name in enumerate(("HOUSTON", "GREENWICH", "NEW YORK")):
        x = (i - 1) * .54
        made += [lathe([(.155, 0), (.155, .012), (.148, .020), (.138, .020), (.135, .008)], AL, (x, .025, .094), (90, 0, 0), 48), disc(sheet.rect("clock", "", .14, .14), .1375, (x, .025, .101), sides=48), *put(label(name, .027), (x, -.153, .0953))]
    for s in (-1, 1):
        made += [tube([(s * .6, h / 2, .045), (s * .6, .42, .045)], .011, AL, sides=12), lathe([(.012, .38), (.045, .41), (.045, .42)], AL, (s * .6, 0, .045), sides=20), lathe([(.02, .19), (.02, .21), (.012, .22)], AL, (s * .6, 0, .045), sides=16)]
    finish("clocks", {"body": made}, view=((.4, .2, 1.8), (0, 0, 0), 36))


@model
def board():
    made = [box((1.66, 1.06, .012), (0, -.53, .004), "moon_vinyl #6d5a40")]
    for y in (-.535, .535):
        made.append(box((1.70, .03, .03), (0, y - .015, .001), AL, .006, steps=1))
    for x in (-.835, .835):
        made.append(box((.03, 1.05, .03), (x, -.525, .001), AL, .006, steps=1))
    made += [t for x in (-.835, .835) for y in (-.535, .535) for t in put(screw(.006), (x, y, .031))]
    def pinned(kind, text, w, h, x, y, turn=0, tack=ORANGE):
        return put([*upright(kind, text, w, h, (0, 0, 0)), lathe([(0, 0), (.004, 0), (.007, .004), (.007, .007), (0, .009)], tack, (0, h / 2 - .012, 0), (90, 0, 0), 12)], (x, y, .0175), (0, 0, turn))
    made += pinned("form", "WATCH BILL|8 to 12   Sorrell|12 to 4   Pokorny|4 to 8   Lamb|Relief   Brandywine", .19, .25, .13, .36, 1) + pinned("typed", "FREQUENCIES|LOOP        11|TIME        43|HOUSTON     79||Change only on|written order.", .19, .25, .29, -.22, -2, AL) + pinned("picture", "art/textures/moon_control/earth_1966.jpg:0.1:0:0.9:1", .18, .15, .70, .39, 3)
    finish("board", {"body": made}, view=((.4, .1, 1.8), (0, 0, 0), 36))


# --- Tables and stores

@model
def table():
    """The traverse table: a chart under a lamp, and flat drawers below."""
    w, d, y = 1.70, 1.02, .90
    made = [*worktop(w, d, y, "moon_vinyl #55655a"), box((w - .16, .06, d - .16), (0, 0, 0), BLACK), box((w - .08, .775, d - .08), (0, .06, 0), SAGE_D, .006, steps=1)]
    for back in (0, 180):
        rows = []
        for i in range(6):
            for s in (-1, 1):
                name = ["SHEETS 1-20", "SHEETS 21-40", "TRAVERSE 1967", "TRAVERSE 1968", "TRAVERSE 1969", "PHOTOGRAPHS", "PROFILES", "BLANK PAPER", "HILLS", "THE WELL", "CANYON", "OLD SHEETS"][i * 2 + (s > 0)]
                rows += put(drawer((w - .10) / 2 - .006, .120, SAGE, name, "cup"), (s * (w - .10) / 4, .835 - .0645 - i * .126, 0))
        made += put(rows, (0, 0, (d - .08) / 2 - .012) if back == 0 else (0, 0, -(d - .08) / 2 + .012), (0, back, 0))
    made += put(paper("picture", "art/textures/moon_control/plot.webp", .92, .92, (0, .0010, 0), (0, .01, 0), .48), (-.18, y, .0), (0, 0, 0)) + put(paper("picture", "art/textures/moon_control/lunar_mosaic_1962.jpg:0.35:0.3:0.65:0.65", .36, .36, (0, .0022, 0), (0, .01, 0), .75), (.52, y, -.22), (0, -11, 0))
    # Rolled charts, a rule, dividers, a magnifier
    made += [tube([(.24, y + .022, .43), (.80, y + .022, .37)], .022, "moon_enamel #e6dfc9", sides=16), tube([(.40, y + .022, .411), (.43, y + .022, .408)], .0228, ORANGE, sides=16), box((.46, .004, .036), (-.05, y + .001, .30), OAK, .001, (0, 24, 0), 1), *put([tube([(-.012, .004, 0), (-.05, .004, .12)], .003, STEEL, sides=6), tube([(.012, .004, 0), (.045, .004, .12)], .003, STEEL, sides=6), lathe([(.012, 0), (.014, .004), (.012, .010), (0, .012)], BRASS, (0, 0, -.004), sides=16)], (-.40, y + .001, -.10), (0, -30, 0))]
    made += put([lathe([(.045, 0), (.05, .004), (.05, .014), (.045, .018), (.042, .014), (.042, .004)], CHAR, sides=32), tube([(.05, .009, 0), (.15, .009, 0)], .008, WALNUT, sides=10)], (.10, y + .001, .16), (0, -60, 0))
    made += [*cup((.70, y, .08), turn=100), *notebook((.55, y, .15), 9, "moon_enamel #26304a", title="TRAVERSES"), *pencil((-.28, y + .001, .36), 12, ORANGE), *pencil((.33, y, .24), -35)]
    # A lamp on two arms, clamped at the back
    made += put([box((.05, .07, .05), (0, -.045, .012), CHAR, .006), *[tube([(x, .03, 0), (x, .40, -.02), ], .006, AL, sides=8) for x in (-.012, .012)], *[tube([(x, .40, -.02), (x, .58, .36)], .006, AL, sides=8) for x in (-.012, .012)], *[lathe([(.016, -.022), (.016, .022)], ORANGE, (0, yy, zz), (0, 0, 90), 14) for yy, zz in ((.03, 0), (.40, -.02), (.58, .36))],
                 *put([lathe([(.022, .11), (.03, .10), (.075, .03), (.095, 0), (.092, 0), (.07, .03), (.026, .096)], ORANGE, sides=32), lathe([(0, -.0), (.03, .006), (.034, .03), (0, .06)], "#ffe9c4 r0.6 g1.6", sides=16)], (0, .47, .375), (12, 0, 0))], (-.30, y, -d / 2 + .02), (0, 0, 0))
    finish("table", {"body": made}, view=((1.2, 2.0, 2.1), (0, .6, 0), 36), size=(1300, 950))


@model
def counter():
    """The low cabinets under the ports, with the coffee."""
    w, d, y = 3.0, .44, .82
    made = [*worktop(w, d, y, WALNUT), box((w - .06, .07, d - .08), (0, 0, -.01), BLACK), box((w - .01, .73, d - .02), (0, .07, -.01), SAGE_D, .004, steps=1)]
    names = ["CUPS", "COFFEE", "PAPER", "FORMS", "CABLES", "LAMPS"]
    for i in range(6):
        x = (i - 2.5) * (w - .03) / 6
        made += put([cut_out(rounded((w - .03) / 6 - .008, .70, .010, steps=3), .016, SAGE if i % 3 else W, (0, 0, .008), r=.004), *put(handle(.10, .026, .0045), (.17 if i % 2 == 0 else -.17, .2, .016), (0, 0, 90)), *put(label(names[i], .016, kind="plate"), (0, .28, .016)), *put(hinge(), (-.228 if i % 2 == 0 else .228, .24, .012)), *put(hinge(), (-.228 if i % 2 == 0 else .228, -.24, .012))], (x, .43, d / 2 - .02))
    # A percolator, warm, with its cups on a tray
    pot = [lathe([(0, 0), (.085, 0), (.09, .004), (.092, .02), (.085, .03), (.088, .05), (.078, .26), (.074, .268)], AL, sides=36), lathe([(.077, .266), (.074, .275), (.05, .292), (.02, .298), (0, .298)], AL, sides=36), lathe([(.012, .297), (.013, .31), (.019, .318), (.017, .334), (.008, .34), (0, .34)], "#5c3a1c r0.1 a0.8", sides=20), tube([(.078, .16, 0), (.12, .19, 0), (.145, .245, 0), (.158, .25, 0)], .013, AL, sides=10, smooth=4),
           tube([(-.074, .24, 0), (-.13, .245, 0), (-.145, .2, 0), (-.135, .09, 0), (-.09, .07, 0)], .011, BLACK, sides=10, smooth=5), lathe([(.096, 0), (.098, .012), (.094, .024)], CHAR, sides=36), *put(jewel("a:1", .006), (0, .013, .094))]
    made += put(pot, (-1.05, y, -.02), (0, -35, 0)) + cable([(-1.05, y + .01, -.11), (-1.1, y + .004, -.17), (-1.2, y + .004, -.20)], .004)
    made += put([cut_out(rounded(.44, .28, .03), .004, AL, (0, .003, 0), (-90, 0, 0), r=.001), tube(ring_path(.44, .28, .03, .010), .005, AL, sides=6)], (-.68, y, 0))
    made += [t for i, (x, z, c, full) in enumerate(((-.82, -.06, W, 0), (-.70, -.06, SAGE, 0), (-.80, .06, W, 1), (-.62, .05, W, 0))) for t in cup((x, y + .006, z), c, bool(full), 50 * i)]
    made += [lathe([(0, 0), (.04, 0), (.043, .05), (.04, .085), (.042, .088)], W, (-1.28, y, .02), sides=24), lathe([(.043, .088), (.035, .10), (.008, .104), (.012, .115), (0, .118)], ORANGE, (-1.28, y, .02), sides=24), box((.10, .03, .07), (-.45, y, -.05), "moon_canvas #ece6d2", .004, steps=1)]
    row, x = binders(7, 3, deep=.24, tall=.30, gap=6)
    made += put(row, (.08, y, .10)) + [box((.012, .2, .16), (.07, y, .0), AL, .002, steps=1)]
    made += [box((.38, .10, .27), (.92, y, -.03), W, .008), box((.36, .08, .006), (.92, y + .01, .106), SAGE_D, .003, steps=1), *put(label("OUT", .02, kind="plate"), (.92, y + .05, .1095)), *put(paper("typed", "SUPPLY LIST|Coffee|Fuses|Teletype paper|Film", .2, .27, (0, .0, 0), (0, .01, 0)), (.88, y + .1008, -.02), (0, 6, 0)), *put(paper("form", "WATCH REPORT|10:05  All lamps normal.|9:40  Mast checked.|8:15  Shutters open.|7:30  Relieved Theo.", .2, .27, (0, 0, 0), (0, .01, 0)), (.94, y + .1016, -.03), (0, -9, 0))]
    made += put([box((.20, .085, .19), (0, 0, 0), CHAR, .02, steps=3), *put(rotary(), (0, .088, .035), (-78, 0, 0)), *[box((.02, .03, .05), (s * .06, .082, -.055), CHAR, .006) for s in (-1, 1)], *put(handset(CHAR), (0, .122, -.055), (-90, 0, 0)), *cable([(-.09, .115, -.05), (-.15, .06, -.02), (-.13, .008, .05), (-.16, .006, .10), (-.10, .02, .09)], .004)], (1.27, y, .02), (0, -12, 0))
    finish("counter", {"body": made}, view=((-.2, 1.7, 2.6), (-.1, .7, 0), 36), size=(1500, 800))


@model
def tea_table():
    """A low round table for whoever watches the television."""
    y = .46
    made = [lathe([(0, y - .022), (.28, y - .022), (.30, y - .014), (.30, y - .004), (.296, y), (0, y)], WALNUT, sides=48), lathe([(.2985, y - .02), (.3035, y - .015), (.3035, y - .004), (.2985, y)], AL, sides=48), lathe([(0, 0), (.17, 0), (.175, .006), (.165, .014), (.05, .03), (.022, .05), (.018, .10), (.018, y - .06), (.05, y - .03), (.10, y - .022)], AL, sides=36)]
    made += [*cup((-.12, y, .10), turn=20, saucer=True), *cup((.14, y, .13), SAGE, turn=190), *cup((.05, y, -.15), W, False, 100), *ashtray((-.08, y, -.08), butts=5), *put(paper("form", "TELEVISION|Picture was upside down.|Flip switch on the right.|Best with the dish at 174.", .15, .2, (0, .0008, 0), (0, .01, 0)), (.13, y, -.02), (0, 24, 0))]
    finish("tea_table", {"body": made}, view=((.6, 1.1, .8), (0, .35, 0), 40), size=(900, 800))


@model
def divider():
    """Open shelves that part the television's corner from the desk. Seen from both sides."""
    w, d, tall = 1.92, .32, 1.16
    made = [tube([(x, 0, z), (x, tall + .04, z)], .012, AL, sides=10) for x in (-w / 2, 0, w / 2) for z in (-d / 2 + .02, d / 2 - .02)]
    made += [lathe([(0, 0), (.022, 0), (.022, .008), (.013, .012)], RUBBER, (x, 0, z), sides=16) for x in (-w / 2, 0, w / 2) for z in (-d / 2 + .02, d / 2 - .02)]
    levels = (.12, .47, .82, tall)
    for y in levels:
        made += [box((w, .018, d), (0, y - .018, 0), WALNUT if y == tall else SAGE, .004, steps=1), *[box((w, .035, .004), (0, y - .028, s * d / 2), SAGE_D if y < tall else AL, .0015, steps=1) for s in (-1, 1)]]
    row, x = binders(8, 0, tall=.29)
    made += put(row, (-w / 2 + .03, levels[2], .13))
    row, x2 = books(10, 0, seed=8)
    made += put(row, (.03, levels[2], .11)) + put(books(6, 5, seed=2)[0], (.48, levels[1], .11))
    made += put(binders(6, 4, tall=.29)[0], (w / 2 - .40, levels[1], -.13), (0, 180, 0))
    for i, x in enumerate((-.80, -.56, -.32)): # Spare units, and cartons
        made += [box((.21, .15, .26), (x, levels[1], 0), (SAGE_D, CHAR, SAGE_D)[i], .006), *[t for s in (0, 180) for t in put([*put(jewel("g:0", .006), (-.07, .04, 0)), *put(knob(.014), (0, 0, 0)), *put(label(("AMPLIFIER", "CONVERTER", "AMPLIFIER")[i], .010), (0, .05, .0006)), *put(handle(.07, .02, .004), (.08, 0, 0), (0, 0, 90))], (x, levels[1] + .075, .13 if s == 0 else -.13), (0, s, 0))]]
    made += [t for i, (x, h) in enumerate(((-.76, .24), (-.44, .20), (.22, .26), (.60, .22))) for t in (box((.27, h, .25), (x, levels[0], 0), "moon_canvas #a08a62", .004, steps=1), box((.274, .012, .254), (x, levels[0] + h - .05, 0), "moon_canvas #8a7450"), *[q for s in (0, 180) for q in put(upright("typed", ("TUBES", "TAPE", "PAPER", "CABLE")[i], .10, .05, (0, 0, .1258), dots=.8), (x, levels[0] + h * .4, 0), (0, s, 0))])]
    # On top: a plant pot would need light, so a radio's battery lamp, a globe of the Earth and a stack of magazines are kept here.
    made += [*notebook((-.70, tall, .02), 8, "moon_enamel #26304a", w=.22, d=.28, thick=.012), *notebook((-.70, tall + .013, .02), -6, "moon_enamel #c2551f", w=.22, d=.28, thick=.010), *notebook((-.70, tall + .024, .02), 3, W, w=.22, d=.28, thick=.012), *headset_stand((-.28, tall, 0)), *headset_stand((-.08, tall, .02)), *cup((.32, tall, .05), turn=80), *clipboard("form", "HEADSETS|1  Sorrell|2  Brandywine|3  Lamb|4  Spare", (.66, tall, 0), 80)]
    finish("divider", {"body": made}, view=((.9, 1.7, 2.2), (0, .6, 0), 36), size=(1300, 900))


@model
def tray():
    """The cable tray overhead, 10.4 m long along x, and its cables. Origin at the ceiling above its middle."""
    n, y = 10.4, -.36
    made = [box((n, .05, .004), (0, y, s * .13), AL) for s in (-1, 1)] + [tube([(-n / 2 + .15 + i * .3, y + .008, -.13), (-n / 2 + .15 + i * .3, y + .008, .13)], .006, AL, sides=6) for i in range(35)]
    for x in (-4.6, -2.3, 0, 2.3, 4.6):
        made += [tube([(x, y + .02, s * .14), (x, 0, s * .14)], .005, STEEL, sides=6) for s in (-1, 1)] + [box((.05, .008, .33), (x, y - .009, 0), STEEL)]
    rng = random.Random(2)
    for i, (r, c) in enumerate(((.013, RUBBER), (.010, "moon_vinyl #a8441a"), (.012, RUBBER), (.009, "moon_vinyl #8fa392"), (.013, RUBBER), (.008, "moon_vinyl #dfe2dc"), (.011, RUBBER))):
        z = -.10 + i * .034
        made += cable([(-n / 2 + k * n / 16, y + .016 + r + rng.uniform(0, .004), z + rng.uniform(-.007, .007)) for k in range(17)], r, c, smooth=2, sides=6)
        for s, x, over in ((-1, 5.50, .12), (1, 5.50, -.325)): # Down onto the racks at both ends
            made += cable([(s * n / 2, y + .016 + r, z), (s * (n / 2 + .10), y + .01 + r, z + over * .2), (s * x, y - .12, over * .8 + z * .7), (s * x, -.905, over + z * .6)], r, c, smooth=5, sides=6)
    for x in (-.85, .85): # And to the consoles
        made += [tube([(x, y - .005, -.09), (x, -1.58, -.09)], .022, AL, sides=14), lathe([(.024, -1.575), (.045, -1.572), (.045, -1.562), (.024, -1.55)], AL, (x, 0, -.09), sides=20), lathe([(.024, y - .07), (.034, y - .066), (.034, y - .03), (.024, y - .026)], CHAR, (x, 0, -.09), sides=20)]
    finish("tray", {"body": made})


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if not a.startswith("-")] or list(MADE)
    for name in names:
        begin()
        MADE[name]()
    sheet.write()
