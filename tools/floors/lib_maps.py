"""Dr. Halloran's map room on level 29: x -8..8, z -15..-5, five windows north over the city.

The door to the stacks is at x -8, z -8 and the one to the rare books at x 8, z -8. The walk
between them, z -8.7 to -7.3, stays clear. The city table is in the middle of the north part.
"""
import math

from lib_kit import *

DARK = OAK_DARK
TURNED = [[0, 0], [.05, 0], [.055, .03], [.04, .06], [.032, .1], [.048, .16], [.052, .3], [.044, .46], [.03, .54], [.045, .58], [.05, .62], [.05, .7]]


def leg(x, z, high, thick=1.0, mat=OAK):
    k = high / .7
    return lathe([[p[0] * thick, p[1] * k] for p in TURNED] + [[0, high]], x, 0, z, mat, sides=16)


def lamp(x, y, z, turn=0, arm=.3):
    """A desk lamp with a lapis glass shade, bent over its work."""
    a = math.radians(turn)
    at = lambda r, h: [x + r * math.sin(a), y + h, z + r * math.cos(a)]
    X, Y, Z = at(arm, .36)
    return [lathe([[0, 0], [.075, 0], [.08, .01], [.05, .022], [.018, .035], [.014, .06], [0, .06]], x, y, z, GILT, sides=20),
            tube([at(0, .05), at(0, .3), at(.05, .42), at(arm * .6, .47), at(arm - .02, .43), at(arm, .36)], .0075, GILT),
            lathe([[.115, 0], [.118, .004], [.1, .05], [.06, .085], [.025, .1], [.02, .12], [0, .122]], X, Y - .08, Z, LAMP_GLASS, sides=22), sph(.06, .06, .06, X, Y - .065, Z, GLOW, 12)]


PROPS = {}

# The city table
top, w, d = .86, 4.34, 2.52
q = [hit(w, top, d, 0, 0, 0), b(w, .05, d, 0, top - .05, 0, OAK, r=.015), b(w - .16, .004, d - .16, 0, top - .0035, 0, LEATHER), b(w - .2, .16, d - .2, 0, top - .21, 0, DARK, r=.006), b(w - .1, .02, d - .1, 0, top - .068, 0, OAK, r=.008)]
q += [leg(x, z, top - .2, 1.35) for x in (-1.95, 0, 1.95) for z in (-1.05, 1.05)]
q += [b(3.9, .05, .07, 0, .1, z, OAK, r=.01) for z in (-1.05, 1.05)] + [b(.07, .05, 2.1, x, .1, 0, OAK, r=.01) for x in (-1.95, 0, 1.95)]
q += [b(4.06, .009, .012, 0, top, s_ * 1.145, BRASS) for s_ in (-1, 1)] + [b(.012, .009, 2.3, s_ * 2.024, top, 0, BRASS) for s_ in (-1, 1)] # A fillet that keeps the sheets square
q += [b(.52, .06, .2, 0, top - .06, d / 2 + .06, OAK, r=.02), b(.36, .1, .14, 0, top - .16, d / 2 + .03, DARK, r=.03), hit(.52, .2, .2, 0, top - .16, d / 2 + .06)] # The shelf under the dial
for x in (-1.3, 1.3):
    q += [b(.7, .1, .012, x, top - .19, s_ * (d / 2 - .096), OAK, r=.004) for s_ in (-1, 1)] + [sph(.028, .028, .028, x, top - .14, s_ * (d / 2 - .08), BRASS, 12) for s_ in (-1, 1)]
q += [lathe([[0, 0], [.045, 0], [.048, .006], [.03, .012], [.03, .04], [.012, .046], [0, .047]], x, top, z, BRASS, sides=20) for x, z in ((-2.09, -1.19), (2.09, -1.19), (-2.09, 1.19), (2.09, 1.19))] # Weights
PROPS["lib_maps_city_table"] = prop(q, script="lib/maps_table")

# Two lamps over it on one iron arm from the ceiling
q = [lathe([[0, 0], [.02, 0], [.03, .02], [.09, .05], [.1, .07], [0, .07]], 0, 1.98, 0, IRON), tube([[0, .02, 0], [0, 1.99, 0]], .014, IRON), tube([[-1.1, .06, 0], [-1.05, .02, 0], [1.05, .02, 0], [1.1, .06, 0]], .013, IRON), sph(.06, .06, .06, 0, -.01, 0, BRASS, 14)]
for x in (-1.05, 1.05):
    q += [tube([[x, .02, 0], [x, -.16, 0]], .008, BRASS), lathe([[.24, 0], [.245, .006], [.235, .03], [.19, .085], [.11, .125], [.045, .14], [.035, .175], [.02, .19], [0, .19]], x, -.34, 0, LAMP_GLASS, sides=30), sph(.1, .1, .1, x, -.32, 0, GLOW, 14),
          tube([[x * .55, .02, 0], [x * .75, .2, 0], [x * .5, .34, 0], [0, .42, 0]], .007, IRON)]
PROPS["lib_maps_hung_lamps"] = prop(q)

# A plan chest: six drawers of 0.118 from 0.13 up. The drawers are in maps_chest.gd.
q = [hit(1.7, .9, 1.02, 0, 0, 0), b(1.72, .1, 1.04, 0, 0, 0, DARK, r=.01), b(1.62, .74, .02, 0, .1, -.49, DARK), b(1.72, .035, 1.08, 0, .85, 0, OAK, r=.012), b(1.58, .004, .94, 0, .8835, 0, LEATHER), b(1.66, .02, 1.05, 0, .832, 0, DARK, r=.006)]
q += [b(.055, .74, 1.0, s_ * .81, .1, 0, OAK, r=.004) for s_ in (-1, 1)] + [b(1.58, .012, .04, 0, .118 + i * .118, .47, DARK) for i in range(7)] + [b(1.58, .72, .01, 0, .12, .44, "#17110c r0.9")]
q += [b(.07, .05, .07, x, .82, z, BRASS, r=.006) for x in (-.83, .83) for z in (-.5, .5)]
PROPS["lib_maps_chest"] = prop(q, script="lib/maps_chest")


# Rolled sheets, books and a loupe for the chests' tops
def rolls(*items):
    out = []
    for x, z, long, turn, thick, color in items:
        out += [cyl(thick, long, x, thick / 2 - long / 2, z, color, turn=[90, turn, 0]), cyl(thick * .7, long + .004, x, thick / 2 - long / 2 - .002, z, "#c4b48c r0.95", turn=[90, turn, 0]), cyl(thick + .004, .025, x, thick / 2 - .0125, z, "#22355c r0.7", turn=[90, turn, 0])]
    return out
PROPS["lib_maps_rolls"] = prop(rolls((-.1, -.2, .9, 84, .07, PAPER), (-.05, -.1, .8, 93, .055, CARD), (.02, -.15, .7, 88, .05, PAPER)))
q = [lathe([[0, 0], [.17, 0], [.18, .02], [.17, .05], [.15, .06], [.15, .3], [.165, .32], [.185, .33], [.19, .5], [.18, .52], [.17, .5], [.165, .1], [0, .1]], 0, 0, 0, OAK, sides=24, solid=True), *[lathe([[.182, 0], [.19, .004], [.19, .02], [.182, .024]], 0, y, 0, BRASS, sides=24) for y in (.12, .44)]]
for i, (x, z, high, thick, tilt) in enumerate(((-.07, -.05, .98, .05, 3), (.05, -.07, .84, .06, -4), (.08, .04, 1.05, .045, -5), (-.04, .07, .9, .055, 4), (0, 0, .78, .04, 1))):
    q += [cyl(thick, high, x, .1, z, (PAPER, CARD, CREAM)[i % 3], turn=[tilt * .6, 0, tilt]), ]
PROPS["lib_maps_roll_stand"] = prop(q)


# The globes' stands. The ball turns in maps_globe.gd.
def stand(radius, middle):
    ring = radius + .125
    out = [hit(ring * 2, middle + .06, ring * 1.1, 0, 0, 0), hit(ring * 1.1, middle + .06, ring * 2, 0, 0, 0)]
    out += [lathe([[ring - .085, 0], [ring, 0], [ring + .012, .012], [ring + .012, .03], [ring, .042], [ring - .085, .042]], 0, middle - .021, 0, OAK, sides=48), lathe([[ring - .083, 0], [ring - .012, 0], [ring - .012, .003], [ring - .083, .003]], 0, middle + .0205, 0, "#d8c89c r0.6", sides=48)]
    out += [b(.004 if i % 3 else .007, .001, .03 if i % 3 else .055, (ring - .045) * math.sin(a), middle + .0238, (ring - .045) * math.cos(a), "#33291f r0.8", turn=[0, math.degrees(a), 0]) for i in range(36) for a in [i * math.tau / 36]]
    for i in range(4):
        a = math.radians(45 + 90 * i)
        x, z = (ring - .04) * math.sin(a), (ring - .04) * math.cos(a)
        out += [leg(x, z, middle - .02, 1.1), b(.05, .045, (ring - .04) * 2, 0, .16, 0, OAK, r=.01, turn=[0, 45 + 90 * i, 0]) if i < 2 else sph(.07, .07, .07, x, 0, z, DARK, 14)]
    out += [lathe([[0, 0], [.07, 0], [.075, .02], [.04, .05], [.03, .1], [.05, .14], [.05, .16], [0, .16]], 0, .18, 0, BRASS), tube([[0, .32, 0], [0, middle - radius - .02, 0]], .02, BRASS)]
    return out
PROPS["lib_maps_globe"] = prop(stand(.55, .98), script="lib/maps_globe")
PROPS["lib_maps_star_globe"] = prop(stand(.36, 1.0), script="lib/maps_globe")


# Tables under the windows
def table(w, d, h, thick=.8, leather=True):
    return [hit(w, h, d, 0, 0, 0), b(w, .035, d, 0, h - .035, 0, OAK, r=.012), *([b(w - .08, .003, d - .08, 0, h - .001, 0, LEATHER)] if leather else []), b(w - .1, .09, d - .1, 0, h - .125, 0, DARK, r=.004), *[leg(x * (w / 2 - .07), z * (d / 2 - .07), h - .1, thick) for x in (-1, 1) for z in (-1, 1)],
            *[b(.04, .035, d - .14, x * (w / 2 - .07), .12, 0, OAK, r=.008) for x in (-1, 1)], b(w - .14, .035, .04, 0, .12, 0, OAK, r=.008)]
PROPS["lib_maps_pantograph"] = prop(table(1.0, .68, .78, leather=False) + lamp(-.4, .78, -.27, 35, .2), script="lib/maps_pantograph")
q = table(1.05, .6, .78) + lamp(-.42, .78, -.2, 80, .24)
q += [lathe([[0, 0], [.1, 0], [.105, .012], [.07, .03], [.025, .05], [.018, .1], [.03, .13], [.018, .16], [.016, .3], [.022, .31], [0, .31]], 0, .78, -.06, OAK, sides=24), b(.02, .016, .44, 0, 1.09, -.12, OAK, r=.004), b(.19, .012, .012, 0, 1.105, -.31, BRASS), *[tube([[x, 1.1, -.305], [x, 1.2, -.305]], .0025, BRASS, sides=6) for x in (-.092, .092)]]
q += [prism([[-.1, 0], [.1, 0], [.108, .05], [.08, .085], [.02, .085], [0, .06], [-.02, .085], [-.08, .085], [-.108, .05]], .015, 0, 1.12, .075, OAK), b(.19, .1, .006, 0, 1.105, .045, DARK), b(.2, .012, .13, 0, 1.105, .1, OAK, r=.004), b(.008, .1, .12, 0, 1.105, -.02, DARK)]
q += [b(.012, .1, .14, x, 1.11, .12, OAK, r=.004, turn=[0, x * 60, 0]) for x in (-.1, .1)] + [cyl(.055, .006, x, 1.155, .04, "#bcd0da r0.08 m0.6", turn=[90, 0, 0]) for x in (-.045, .045)]
q += [b(.24, .1, .015, .4, .78, z, OAK, r=.004) for z in (-.09, .13)] + [b(.015, .1, .22, .4 + x, .78, .02, OAK, r=.004) for x in (-.12, .12)] + [b(.2, .088, .003, .4, .79, -.06 + i * .012, ("#c9a04a r0.9", "#b8bcc0 r0.9", "#d89a7c r0.9", "#8f9a90 r0.9")[i % 4], turn=[-8, 0, 0]) for i in range(13)]
PROPS["lib_maps_stereoscope"] = prop(q, script="lib/maps_stereo")

q = [hit(1.3, .98, .85, 0, 0, 0), b(1.3, .03, .92, 0, .935, -.02, OAK, r=.008, turn=[17.2, 0, 0]), b(1.2, .02, .03, 0, .82, .42, DARK, r=.004)]
for x in (-.5, .5):
    q += [b(.07, .06, .8, x, 0, 0, OAK, r=.015), b(.06, .8, .09, x, .05, 0, OAK, r=.008), b(.03, .3, .03, x, .72, -.2, BRASS, turn=[-24, 0, 0]), cyl(.09, .03, x + (.045 if x > 0 else -.045), .8, 0, BRASS, turn=[0, 0, 90])]
q += [b(1.0, .05, .05, 0, .3, 0, OAK, r=.01), b(1.0, .04, .3, 0, .42, -.02, OAK, r=.01), *[lathe([[0, 0], [.022, 0], [.024, .02], [.018, .045], [.014, .05], [0, .05]], x, .46, -.05, c, sides=14) for x, c in ((-.3, "#16181c r0.2"), (-.22, "#5b7f93 r0.25"), (-.14, "#8d3324 r0.25"))]]
q += [b(.05, .035, .05, .1 + i * .075, .46, 0, WOOD_FLAT, r=.006) for i in range(5)] + [lathe([[0, 0], [.011, 0], [.013, .02], [.008, .03], [.012, .055], [0, .062]], .1 + i * .075, .495, 0, WOOD_DARK, sides=12) for i in range(5)]
PROPS["lib_maps_drafting_table"] = prop(q + lamp(.52, .99, -.38, 230, .26), script="lib/maps_draft")

q = [hit(.36, 1.2, .36, 0, 0, 0)]
for i in range(3):
    a = math.radians(60 + 120 * i)
    q.append(tube([[.04 * math.sin(a), 1.1, .04 * math.cos(a)], [.28 * math.sin(a), 0, .28 * math.cos(a)]], .015, OAK))
q += [lathe([[0, 0], [.05, 0], [.06, .02], [.05, .05], [.025, .07], [.02, .2], [.03, .22], [0, .22]], 0, 1.08, 0, BRASS), tube([[.012, 1.3, -.05], [.012, 1.34, -.05]], .01, BRASS)]
arc = [[0, .19 * -math.sin(math.radians(t)) , .19 * math.cos(math.radians(t))] for t in range(50, 131, 8)]
q += [tube([[.0, 1.5 + p[1], -.05 + p[2]] for p in arc], .008, BRASS), *[tube([[0, 1.5, -.05], [0, 1.5 + arc[i][1], -.05 + arc[i][2]]], .005, BRASS) for i in (0, 5, 10)], cyl(.03, .16, -.02, 1.44, .02, BRASS, turn=[90, 0, 0]), cyl(.034, .02, -.02, 1.51, .1, "#1c1712 r0.5", turn=[90, 0, 0]), b(.04, .05, .004, -.01, 1.48, -.13, "#aebfcc r0.08 m0.9")]
PROPS["lib_maps_sextant"] = prop(q, script="lib/maps_sextant")

# Things on walls
PROPS["lib_maps_barometer"] = prop([hit(.4, .98, .06, 0, -.49, .03)], script="lib/maps_glass")
PROPS["lib_maps_frame"] = prop([], script="lib/maps_frame")
PROPS["lib_maps_own_frame"] = prop([], script="lib/maps_own_frame")
PROPS["lib_maps_plan"] = prop([], script="lib/maps_plan")
PROPS["lib_maps_rollers"] = prop([b(3.16, .17, .14, 0, 3.05, .08, OAK, r=.02), b(3.2, .03, .17, 0, 3.22, .085, DARK, r=.008), b(3.0, .012, .05, 0, 3.044, .085, "#17110c r0.9"), *[b(.04, .22, .16, x, 3.03, .08, BRASS, r=.006) for x in (-1.56, -.5, .5, 1.56)]], script="lib/maps_rollers")

# Seats
q = [hit(.42, .62, .42, 0, 0, 0), cyl(.38, .035, 0, .6, 0, OAK), lathe([[0, 0], [.165, 0], [.178, .015], [.17, .035], [.1, .045], [0, .046]], 0, .632, 0, LEATHER, sides=24)]
q += [tube([[.1 * math.sin(a), .6, .1 * math.cos(a)], [.19 * math.sin(a), 0, .19 * math.cos(a)]], .016, OAK) for a in (math.radians(45 + 90 * i) for i in range(4))] + [tube([[.155 * math.sin(math.radians(i * 15)), .24, .155 * math.cos(math.radians(i * 15))] for i in range(25)], .008, BRASS)]
PROPS["lib_maps_stool"] = prop(q, seats=[{"at": [0, .68, 0], "size": [.44, .8, .44]}])
q = [hit(.78, .46, .8, 0, 0, 0), hit(.78, 1.08, .18, 0, 0, -.32), b(.56, .14, .6, 0, .3, .07, LEATHER, r=.05), b(.72, .16, .72, 0, .15, 0, LEATHER, r=.03), b(.7, .76, .15, 0, .33, -.31, LEATHER, r=.06, turn=[-9, 0, 0]), *[b(.13, .42, .66, s_ * .345, .18, .02, LEATHER, r=.055) for s_ in (-1, 1)], *[sph(.018, .018, .01, x, y, -.226 - (y - .5) * .02, BRASS, 8) for x in (-.18, 0, .18) for y in (.6, .78)]]
q += [lathe([[0, 0], [.022, 0], [.026, .03], [.034, .1], [.036, .15], [0, .15]], x * .29, 0, z * .29, DARK, sides=12) for x in (-1, 1) for z in (-1, 1)]
PROPS["lib_maps_armchair"] = prop(q, seats=[{"at": [0, .45, .08], "size": [.7, 1.1, .7]}])
q = [hit(.5, .6, .5, 0, 0, 0), cyl(.52, .03, 0, .57, 0, OAK), lathe([[0, 0], [.18, 0], [.19, .03], [.06, .07], [.035, .12], [.05, .25], [.03, .4], [.06, .55], [.1, .57], [0, .57]], 0, 0, 0, OAK, sides=20)] + lamp(.0, .6, -.12, 0, .16)
q += [b(.2, .03, .27, -.12, .6, .08, LAPIS, r=.004, turn=[0, 14, 0]), b(.19, .024, .26, -.12, .603, .083, PAPER, turn=[0, 14, 0])]
PROPS["lib_maps_side_table"] = prop(q)
PROPS["lib_maps_case"] = case(4, 9, rail_at=2.6)


def place():
    south, north = -5.16, -14.84
    props = on(HIGH,
        P("maps_city_table", "lib_maps_city_table", 0, -11.3), P("maps_hung_lamps", "lib_maps_hung_lamps", 0, -11.3, y=2.1),
        P("maps_chest_west", "lib_maps_chest", -7.3, -12.2, 90, chest="west", number=1), P("maps_chest_east", "lib_maps_chest", 7.3, -12.2, 270, chest="east", number=7),
        P("maps_rolls_west", "lib_maps_rolls", -7.5, -12.0, 90, y=.888), P("maps_rolls_east", "lib_maps_rolls", 7.5, -12.4, 270, y=.888),
        P("maps_roll_stand_1", "lib_maps_roll_stand", -7.45, -10.85), P("maps_roll_stand_2", "lib_maps_roll_stand", 7.45, -10.85, 70), P("maps_roll_stand_3", "lib_maps_roll_stand", 7.45, -13.7, 160),
        P("maps_globe", "lib_maps_globe", 4.75, -10.5, which="earth", radius=.55, height=.98), P("maps_star_globe", "lib_maps_star_globe", -5.3, -13.75, which="stars", radius=.36, height=1.0),
        P("maps_sextant", "lib_maps_sextant", 0, -14.35), P("maps_pantograph", "lib_maps_pantograph", -2.6, -14.4), P("maps_stereoscope", "lib_maps_stereoscope", 2.6, -14.42),
        P("maps_drafting_table", "lib_maps_drafting_table", 5.2, -13.95), P("maps_stool_1", "lib_maps_stool", 5.15, -13.15, 180), P("maps_stool_2", "lib_maps_stool", 2.6, -13.72, 180), P("maps_stool_3", "lib_maps_stool", -2.6, -13.7, 180),
        P("maps_barometer", "lib_maps_barometer", 1.3, north, y=1.62), P("maps_armchair", "lib_maps_armchair", -5.1, -10.9, 120), P("maps_side_table", "lib_maps_side_table", -5.15, -10.1),
        P("maps_case_1", "lib_maps_case", -4.35, south - .18, 180, bays=4, shelves=9, case_id="maps_case_1", number=71, high_every=3), P("maps_ladder", "lib_core_ladder", -4.35, south - .18, 180, reach=1.9, start=-1.2),
        P("maps_rollers", "lib_maps_rollers", .3, south, 180), P("maps_plan", "lib_maps_plan", 3.9, south, 180, y=1.72), P("maps_own_frame", "lib_maps_own_frame", 6.45, south, 180, y=1.62),
        P("maps_frame_gores", "lib_maps_frame", -7.84, -12.2, 90, y=2.1, sheet="gores", width=1.8), P("maps_frame_cook", "lib_maps_frame", 7.84, -12.2, 270, y=2.2, sheet="viele", width=1.7), P("maps_frame_castello", "lib_maps_frame", 7.84, -6.15, 270, y=1.66, sheet="castello", width=.9),
        P("maps_sign", "document", -7.84, -9.15, 90, y=1.55, text="lib_maps/room", standing=True, fixed=True),
        P("maps_note_streets", "document", 7.15, -11.6, 262, y=.888, text="lib_maps/streets"), P("maps_note_pym", "document", -7.05, -11.75, 84, y=.888, text="lib_maps/pym"),
        P("maps_note_globe", "document", 5.0, -9.86, 12, y=1.002, text="lib_maps/globe"), P("maps_note_stereo", "document", 2.42, -14.2, 6, y=.783, text="lib_maps/stereo"),
    )
    lights = on(HIGH,
        glow("maps_table_lamp", -1.05, -11.3, 1.76, 1.5, 4.5, rep=(2, 1, 2.1, 1)), glow("maps_draft_lamp", 5.4, -13.9, 1.3, .5, 2.6), glow("maps_stereo_lamp", 2.4, -14.5, 1.15, .4, 2.4), glow("maps_trace_lamp", -2.9, -14.5, 1.15, .4, 2.4),
        glow("maps_chair_lamp", -5.15, -10.0, 1.0, .5, 2.6), glow("maps_south_lamp", -4.3, -6.6, 3.7, .8, 5, rep=(3, 1, 4.3, 1)),
    )
    return {"props": props, "lights": lights}


VIEWS = [
    {"name": "room", "level": 29, "at": [-6.6, 1.67, -7.4], "yaw": 312, "pitch": -8}, {"name": "room_east", "level": 29, "at": [6.9, 1.67, -7.6], "yaw": 52, "pitch": -8},
    {"name": "table", "level": 29, "at": [0.6, 1.67, -9.4], "yaw": 10, "pitch": -38}, {"name": "south", "level": 29, "at": [1.2, 1.67, -9.0], "yaw": 180, "pitch": 2},
    {"name": "south_west", "level": 29, "at": [-1.5, 1.67, -8.6], "yaw": 125, "pitch": 2}, {"name": "plan", "level": 29, "at": [4.4, 1.67, -7.0], "yaw": 182, "pitch": 0},
    {"name": "chest", "level": 29, "at": [5.4, 1.67, -11.4], "yaw": 292, "pitch": -18}, {"name": "globe", "level": 29, "at": [4.7, 1.6, -8.9], "yaw": 0, "pitch": -18},
    {"name": "windows", "level": 29, "at": [3.3, 1.67, -12.7], "yaw": 330, "pitch": -14}, {"name": "north_west", "level": 29, "at": [-3.2, 1.67, -12.5], "yaw": 45, "pitch": -14},
    *[{"name": "sextant_" + name, "level": 29, "at": [0, 1.67, -13.4], "yaw": 0, "pitch": 0, "fov": 26, "station": "Generated/Props/MapsSextant/Station", "use": True, "call": ["restore", [arc, light, way]]}
      for name, arc, light, way in (("start", 20.0, -1, 0.0), ("star", 38.0, 0, -24.0), ("star_lined", 40.7625, 0, -28.9), ("roof", 0.0, 1, 50.0))],
]
